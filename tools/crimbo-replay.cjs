#!/usr/bin/env node
'use strict';
// Crimbo 2026 replay join (#393, plan 5.2/5.3, Acceptance 3/4), offline only.
//   node tools/crimbo-replay.cjs join    --turns FILE [--map FILE] [--fields a,b] [--player ID] [--day YYYYMMDD] [--json]
//   node tools/crimbo-replay.cjs optimum --turns FILE --prices FILE --floor N [--map FILE] [--fields a,b] [--museum N] [--day YYYYMMDD] [--json]
// A turns file with telemetry columns (22 Dec 2026 on) needs --fields need,yieldHalf,outcome.

const fs = require('fs');

const ELEMENTS = ['physical', 'hot', 'cold', 'stench', 'spooky', 'sleaze'];
const GEM_ELEMENT = {
    'Hell diamond': 'physical', 'Hell ruby': 'hot', 'Hell sapphire': 'cold',
    'Hell emerald': 'stench', 'Hell hematite': 'spooky', 'Hell amethyst': 'sleaze',
};
const PILE_CAP = 102;
const GIANT_VEIN_GEMS = 620;     // smmDCLGiantVeinGems (plan v5 2.1: the mean of the takes on record)
const VEIN_GEMS_ASSUMED = 4.0;   // kSmmDCSVeinGems: what the run values a vein at when the row names no yieldHalf
const VEIN_GEMS_OBSERVED = 4.0;  // plan 2.4
const DEAD_HAVE = 51;            // plan 2.1/2.3: a test counts only at >= 51 resistance
const TURN_FIELDS = ['kind', 'pos', 'room', 'element', 'monster', 'items', 'meat', 'familiar', 'itemDrop',
    'hpBefore', 'hpAfter', 'distance', 'poiType', 'elemRes', 'freeKillSource', 'expectedEV', 'realizedValue'];

// ---------------------------------------------------------------------------
// Readers

function parseItems(text) {
    const out = {};
    for (const raw of String(text || '').split(',')) {
        const part = raw.trim();
        if (!part) continue;
        const i = part.lastIndexOf(':');
        const name = i > 0 ? part.slice(0, i).trim() : '';
        const qtyStr = i > 0 ? part.slice(i + 1).trim() : '';
        const qty = /^\d+$/.test(qtyStr) ? Number(qtyStr) : NaN;
        if (!name || !Number.isFinite(qty) || qty <= 0) {
            throw new Error('malformed item entry ' + JSON.stringify(part));
        }
        out[name] = (out[name] || 0) + qty;
    }
    return out;
}

// smm-crimbo26-turns.txt: "epoch|turnsPlayed|pos" TAB the SmmDCLTurn fields
// in order; fields appended later (lane B telemetry) are kept in `extra`, and
// by name when extraNames (the CLI's --fields) names them.
const RESERVED = new Set(['key', 'epoch', 'day', 'player', 'turnsPlayed', 'extra', 'itemMap', 'visit', 'action', 'legacy']);
const WRITER_FIELDS = ['need', 'yieldHalf', 'outcome', 'tool', 'seenAge'];
const PILE_OUTCOMES = new Set(['collected', 'resistance_short', 'confirmed_spent', 'unsafe', 'unknown']);
// 'dead' is the confirmed_dead marker smmDCLDeadTransition writes (key ending "|dead"): no visit, no turn.
const TURN_KINDS = new Set(['fight', 'freekill', 'vein', 'pile', 'mound', 'tower', 'tub', 'sober', 'skip', 'dead', 'banish', 'failed']);
function parseTurns(text, extraNames = []) {
    const seenNames = new Set();
    for (const name of extraNames) {
        if (RESERVED.has(name) || TURN_FIELDS.includes(name)) throw new Error('--fields cannot name ' + name + ': the row already has it');
        if (seenNames.has(name)) throw new Error('--fields has duplicate name ' + name);
        seenNames.add(name);
    }
    const rows = [];
    const seen = new Set();
    for (const line of String(text).replace(/^\uFEFF/, '').split(/\r?\n/)) {
        if (!line.trim()) continue;
        const f = line.split('\t');
        const key = f[0];
        const parts = key.split('|');
        if (f.length < 2 || parts.length < 3 || !/^\d{8}(:|$)/.test(parts[0]) || !/^\d+$/.test(parts[1]) || !TURN_KINDS.has(f[1])) {
            throw new Error('malformed turns line: ' + JSON.stringify(line.slice(0, 60)));
        }
        // epoch = date:ascensions:player id
        if (seen.has(key)) throw new Error('duplicate turns key ' + key);
        seen.add(key);
        const row = { key, epoch: parts[0], day: parts[0].slice(0, 8), player: parts[0].split(':')[2] || '', turnsPlayed: Number(parts[1]) };
        TURN_FIELDS.forEach((name, i) => { row[name] = f[i + 1] === undefined ? '' : f[i + 1]; });
        row.extra = f.slice(TURN_FIELDS.length + 1);
        extraNames.forEach((name, i) => { if (row.extra[i] !== undefined) row[name] = row.extra[i]; });
        const terminal = (row.kind === 'dead' && row.outcome === 'dead')
            || (row.kind === 'banish' && row.outcome === 'banished')
            || (row.outcome === 'failed' && !['dead', 'pile', 'vein', 'skip'].includes(row.kind));
        if (row.outcome && ((!PILE_OUTCOMES.has(row.outcome) && !terminal)
            || (row.kind === 'banish' && row.outcome !== 'banished')
            || (row.kind === 'failed' && row.outcome !== 'failed'))) {
            throw new Error('invalid outcome ' + JSON.stringify(row.outcome) + ' at ' + key);
        }
        if (row.kind === 'dead' && row.outcome !== undefined && row.outcome !== '' && row.outcome !== 'dead') {
            throw new Error('a dead marker carries outcome ' + JSON.stringify(row.outcome) + ' at ' + key);
        }
        if (extraNames.includes('outcome')) {
            row.extra.forEach((v, i) => {
                if (extraNames[i] !== 'outcome' && PILE_OUTCOMES.has(v)) {
                    throw new Error('ambiguous --fields mapping: outcome ' + JSON.stringify(v) + ' in column ' + (extraNames[i] || (i + 1)) + ' at ' + key);
                }
            });
        }
        row.hasUnmappedTelemetry = row.outcome === undefined && row.extra.some(v => v.trim() !== '');
        // The key's position may carry a suffix: "|N" (N >= 2) for a second or
        // later visit keyed in the same turn (smmDCLFreeKeyFrom: a shortfall and
        // its boosted retry), "|dead" on a confirmed_dead marker.
        let keyPos = parts.slice(2).join('|');
        row.visit = 1;
        const suffix = /^(.*)\|(dead|[2-9]|[1-9]\d+)$/.exec(keyPos);
        if (suffix) {
            if ((suffix[2] === 'dead') !== (row.kind === 'dead')) throw new Error('key suffix ' + JSON.stringify('|' + suffix[2]) + ' on a ' + row.kind + ' row at ' + key);
            if (suffix[2] !== 'dead') row.visit = Number(suffix[2]);
            keyPos = suffix[1];
        }
        if (row.pos && row.pos !== keyPos) throw new Error('conflicting pos ' + JSON.stringify(row.pos) + ' vs key ' + JSON.stringify(keyPos));
        row.pos = keyPos;
        if ((row.kind === 'pile' || row.kind === 'vein' || row.kind === 'skip' || row.kind === 'dead') && !posXY(row.pos)) {
            throw new Error('invalid coordinates ' + JSON.stringify(row.pos) + ' at ' + key);
        }
        // a dead marker's items column is its reason in words, not items
        row.itemMap = row.kind === 'dead' ? {} : parseItems(row.items);
        if ((row.kind === 'pile' || row.kind === 'vein') && gemsOf(row) <= 0) {
            throw new Error('incomplete collection row at ' + key);
        }
        row.meat = Number(row.meat) || 0;
        row.distance = Number(row.distance) || 0;
        row.elemRes = row.elemRes === '' ? null : Number(row.elemRes);
        row.expectedEV = Number(row.expectedEV) || 0;
        // Keep the exact bytes after the key for an optional action-ledger
        // comparison. Numeric conversion would hide differences such as 0/0.0.
        Object.defineProperty(row, 'legacy', { value: line.slice(key.length + 1) });
        rows.push(row);
    }
    return rows;
}

// #750. The companion is a snapshot, not an append-only list of transitions.
// Each complete action must name one exact legacy row, even for multiple
// visits on one turn. Evidence tools never finish, retry, or repair a request.
function attachActions(rows, text, { day, player, through } = {}) {
    onePlayer(rows);
    const byKey = new Map(rows.map(row => [row.key, row]));
    const actions = new Map();
    const ids = new Set();
    const headers = [];
    const owner = player || rows[0]?.player;
    for (const line of String(text).replace(/^\uFEFF/, '').split(/\r?\n/)) {
        if (!line.trim()) continue;
        const fields = line.split('\t');
        const [id, version, state, key, phase, source, pos, turnBefore, advBefore, turns, adventures,
            effect, durationBefore, durationAfter, unitPrice, model, expected, alternative] = fields;
        const match = /^((\d{8}):\d+:(\d+))\|([1-9]\d*)$/.exec(id);
        if (!match || version !== '1' || !['intent', 'result', 'complete'].includes(state)) throw new Error('invalid action header');
        if (owner && match[3] !== owner) continue;
        // A later header can reveal a missing last visit at rollover.
        // Only selected action bodies are eligible to join or score.
        headers.push({ id, day: match[2], seq: +match[4], key });
        if ((day && match[2] !== day) || (through && match[2] > through)) continue;
        if (ids.has(id)) throw new Error('duplicate action id ' + id);
        ids.add(id);
        if (state !== 'complete') throw new Error('unresolved action ' + id + ' (' + state + ')');
        const natural = s => /^\d+$/.test(s) && Number.isSafeInteger(+s);
        const amount = s => /^-?\d+(?:\.\d+)?(?:[Ee][+-]?\d+)?$/.test(s) && Number.isFinite(+s);
        if (fields.length !== 18 + TURN_FIELDS.length + WRITER_FIELDS.length || !source || !phase || !posXY(pos)
            || ![match[4], turnBefore, advBefore, turns, durationBefore, durationAfter].every(natural)
            || !/^-?\d+$/.test(adventures) || !Number.isSafeInteger(+adventures)
            || ![unitPrice, expected, alternative].every(amount)) throw new Error('malformed action ' + id);
        if (actions.has(key)) throw new Error('two actions for legacy key ' + key);
        const row = byKey.get(key);
        if (!row || row.epoch !== match[1] || row.pos !== pos || row.turnsPlayed !== +turnBefore + +turns
            || fields[19] !== pos || row.legacy !== fields.slice(18).join('\t') || row.kind === 'dead')
            throw new Error('unmatched action ' + id);
        if (['fight', 'freekill'].includes(row.kind) && ['confirmed_spent', 'resistance_short'].includes(row.outcome))
            throw new Error('invalid combat outcome at ' + key);
        actions.set(key, { id, phase, source, turns: +turns, adventures: +adventures, effect,
            durationBefore: +durationBefore, durationAfter: +durationAfter,
            unitPrice: +unitPrice, model, expected: +expected, alternative: +alternative });
    }
    if (!actions.size) throw new Error('no matching actions');
    // A day-filtered extract can start above one. Internal gaps invalidate
    // both bordering days even when both surviving ledgers match exactly.
    headers.sort((a, b) => a.seq - b.seq);
    for (let i = 1; i < headers.length; i++) {
        const before = headers[i - 1], after = headers[i];
        if (after.seq === before.seq + 1 && after.day >= before.day) continue;
        for (const header of [before, after]) {
            const action = actions.get(header.key);
            if (action && action.id === header.id) action.sequenceGap = true;
        }
    }
    return rows.map(row => ({ ...row, action: actions.get(row.key) || null }));
}

// smm-crimbo26-map-<id>.txt: pos TAB the SmmDCLMapRow fields. Trailing
// default fields may be left out (file_to_map fills them), as in the fixtures.
function parseMap(text) {
    const map = new Map();
    for (const line of String(text).replace(/^\uFEFF/, '').split(/\r?\n/)) {
        const f = line.split('\t');
        if (f.length < 9 || !f[0]) continue;
        while (f.length < 13) f.push('');
        map.set(f[0], {
            pos: f[0], index: Number(f[1]), x: Number(f[2]), y: Number(f[3]), distance: Number(f[4]),
            element: f[5], letters: f[6], name: f[7], poiKey: f[8], poiTitle: f[9],
            spent: f[10] === 'true', towerOpen: f[11] === 'true', towerUsed: f[12] === 'true',
        });
    }
    return map;
}

// "element<TAB>value" lines, or replay golden lines "pe<TAB>element<TAB>value".
function parsePrices(text) {
    const prices = {};
    for (const line of String(text).replace(/^\uFEFF/, '').split(/\r?\n/)) {
        const f = line.trim().split('\t');
        const [elem, value] = f[0] === 'pe' ? [f[1], f[2]] : [f[0], f[1]];
        if (!ELEMENTS.includes(elem)) continue;
        const raw = value === undefined ? '' : value.trim();
        if (!/^\d+(\.\d{1,4})?$/.test(raw)) throw new Error('invalid price for ' + elem + ': ' + JSON.stringify(value));
        prices[elem] = Number(raw);
    }
    return prices;
}

// ---------------------------------------------------------------------------
// The models (ports of the ASH functions; the replay golden pins parity)

function posXY(pos) {
    const m = /^(-?\d+),(-?\d+)$/.exec(String(pos));
    return m ? { x: Number(m[1]), y: Number(m[2]) } : null;
}
function distanceOf(pos) {
    const p = posXY(pos);
    return p ? Math.round(Math.hypot(p.x, p.y) * 100) / 100 : 0;
}
// ASH round(): half away from zero for the non-negative values used here.
function ashRound(v) { return Math.floor(v + 0.5); }
// smmDCLPileGems(pos, distance): ++ quadrant min(102, round(0.137 d + 4)), else min(102, round(0.115 d)).
function pileGems(pos, distance) {
    const d = Math.max(0, Number(distance) || 0);
    const p = posXY(pos);
    const raw = p && p.x > 0 && p.y > 0 ? 0.137 * d + 4.0 : 0.115 * d;
    return Math.min(PILE_CAP, ashRound(raw));
}

function gemsOf(row) {
    let n = 0;
    for (const [name, qty] of Object.entries(row.itemMap || {})) if (GEM_ELEMENT[name]) n += qty;
    return n;
}
function gemElementOf(row) {
    for (const name of Object.keys(row.itemMap || {})) if (GEM_ELEMENT[name]) return GEM_ELEMENT[name];
    return row.element || '';
}

function parsePoiType(raw) {
    const s = String(raw || '').trim().toLowerCase();
    if (s === 'gembonanza' || s === 'giant' || s === 'giant_vein' || s === 'giant vein') return 'giant';
    if (s === 'trial' || s === 'pile' || s === 'gem_pile' || s === 'gem pile') return 'pile';
    if (s === 'vein') return 'vein';
    return '';
}

// A vein with nothing to mine is written as a skip with poiType vein and
// outcome unknown (smmDCLMine): a vein skip, whatever the outcome column says
// about piles. Only the row's own poiType counts; a pile outcome that is
// definite (collected, resistance_short, confirmed_spent, unsafe) still conflicts.
function failedVein(row) {
    return row.kind === 'skip' && parsePoiType(row.poiType) === 'vein' && (!row.outcome || row.outcome === 'unknown');
}

function poiConflict(row, map) {
    const fromRow = parsePoiType(row.poiType);
    const mapRow = map && map.get(row.pos);
    const fromMap = mapRow ? parsePoiType(mapRow.poiKey) : '';
    if (fromRow && fromMap && fromRow !== fromMap) return true;
    if ((row.kind === 'pile' || (row.kind === 'skip' && PILE_OUTCOMES.has(row.outcome))) && !failedVein(row) && (fromRow === 'vein' || fromMap === 'vein')) return true;
    if (row.kind === 'vein' && (fromRow === 'pile' || fromRow === 'giant' || fromMap === 'pile' || fromMap === 'giant')) return true;
    return false;
}

function pileTitleElement(title) {
    const m = /\bPile of (Hot|Cold|Stench|Spooky|Sleaze|Physical) Gems\b/i.exec(String(title || ''));
    return m ? m[1].toLowerCase() : '';
}

function poiKindOf(row, map) {
    const fromRow = parsePoiType(row.poiType);
    const mapRow = map && map.get(row.pos);
    const fromMap = mapRow ? parsePoiType(mapRow.poiKey) : '';
    if (fromRow && fromMap && fromRow !== fromMap) return '';
    return fromRow || fromMap;
}

function rowClass(row, map) {
    if (row.kind === 'vein') return 'vein';
    if (row.kind === 'skip') {
        const pk = poiKindOf(row, map);
        if (!poiConflict(row, map) && (pk === 'vein' || (!pk && !PILE_OUTCOMES.has(row.outcome) && !row.element))) return 'veinskip';
        return 'skip';
    }
    if (row.kind === 'pile') {
        const pk = poiKindOf(row, map);
        if (pk === 'giant') return 'giant';
        if (pk === 'pile') return 'pile';
        return gemsOf(row) > PILE_CAP ? 'giant' : 'pile';
    }
    return 'other';
}

function outcomeConflict(row) {
    if (!row.outcome) return false;
    if (row.kind === 'pile' || row.kind === 'vein') return row.outcome !== 'collected';
    if (row.kind === 'skip') return row.outcome === 'collected';
    return false;
}

function outcomeOf(row, map) {
    if (row.outcome) {
        if (!PILE_OUTCOMES.has(row.outcome)) throw new Error('invalid outcome ' + JSON.stringify(row.outcome));
        return row.outcome;
    }
    const c = rowClass(row, map);
    if (c === 'pile' || c === 'giant') return 'collected';
    if (c === 'skip') return 'unknown';
    return '';
}

function distanceFor(row, map) {
    const mapRow = map && map.get(row.pos);
    if (mapRow && mapRow.distance > 0) return mapRow.distance;
    return distanceOf(row.pos) || (row.distance > 0 ? row.distance : 0);
}

// A telemetry column as a number; NaN when the row does not have it.
function numField(v) {
    if (typeof v === 'number') return Number.isFinite(v) ? v : NaN;
    return typeof v === 'string' && /^\d+(\.\d+)?$/.test(v.trim()) ? Number(v) : NaN;
}
// The gems the run modelled for a pile: 2 x the row's yieldHalf when it has
// one (the run ranks a pile on the shared list by 2 x its listed resistance,
// #411, and writes half of what it modelled), else the distance model, which
// is all the run had before the telemetry columns.
function modelledFromRow(row) { return numField(row.yieldHalf) > 0; }
function pileModelFor(row, map) {
    return modelledFromRow(row) ? 2 * numField(row.yieldHalf) : pileGems(row.pos, distanceFor(row, map));
}
// The gems a pile left for want of resistance would have paid: exactly twice
// the resistance its page asked for, when the row names it.
function pileOfferFor(row, map) {
    const need = numField(row.need);
    return need > 0 ? 2 * need : pileModelFor(row, map);
}

// ---------------------------------------------------------------------------
// The join: realised against modelled gems per day (plan 5.2; Acceptance 3)

function round2(v) { return Math.round(v * 100) / 100; }

// One player's rows: positions, the Giant Vein and the turn count are each
// player's own, so a day mixing players is refused (pick one: --player).
// A row whose epoch names no player counts as one more player ("(none)"):
// it cannot hide among another player's rows. Rows built without a player
// field (programmatic inputs) are taken as one player.
function playersOf(rows) {
    return [...new Set(rows.filter(r => r.player !== undefined).map(r => r.player === '' ? '(none)' : r.player))].sort();
}
function onePlayer(rows) {
    const players = playersOf(rows);
    if (players.length > 1) throw new Error('turns from several players (' + players.join(', ') + '): pick one with --player');
}

function turnOrderOf(row) {
    if (Number.isFinite(row.turnsPlayed)) return row.turnsPlayed;
    if (Number.isFinite(row.turn)) return row.turn;
    return null;
}

function seqOf(row) {
    if (row.seq === undefined || row.seq === null || row.seq === '') return null;
    const n = Number(row.seq);
    return Number.isFinite(n) ? n : null;
}

function checkTelemetry(rows) {
    if (rows.some(r => r.hasUnmappedTelemetry)) throw new Error('appended telemetry present without --fields naming outcome');
}

// Rows in the order they happened: by date, then numeric turn (date-only
// records sort after timed ones on the same day), then seq, then file order.
function chrono(rows) {
    return rows.map((row, i) => ({ row, i })).sort((a, b) => {
        const d = String(a.row.day || '').localeCompare(String(b.row.day || ''));
        if (d !== 0) return d;
        const ta = turnOrderOf(a.row);
        const tb = turnOrderOf(b.row);
        if (ta !== null && tb !== null && ta !== tb) return ta - tb;
        if (ta === null && tb !== null) return 1;
        if (ta !== null && tb === null) return -1;
        const sa = seqOf(a.row);
        const sb = seqOf(b.row);
        if (sa !== null && sb !== null && sa !== sb) return sa - sb;
        if (sa === null && sb !== null) return 1;
        if (sa !== null && sb === null) return -1;
        // one position keyed twice in a turn: base, |2, |3, ... (the file sorts |10 before |2).
        // Ordered on (day, turn, seq, visit, file order) so the comparator stays transitive.
        const va = a.row.visit > 0 ? a.row.visit : 1;
        const vb = b.row.visit > 0 ? b.row.visit : 1;
        if (va !== vb) return va - vb;
        return a.i - b.i;
    }).map(x => x.row);
}

function joinDays(rows, map) {
    onePlayer(rows);
    checkTelemetry(rows);
    rows = chrono(rows);
    const days = new Map();
    const takenByDay = new Set();
    for (const row of rows) {
        if (poiConflict(row, map)) throw new Error('conflicting POI metadata at ' + row.pos + ' on ' + row.day);
        if (outcomeConflict(row)) throw new Error('conflicting kind/outcome (' + row.kind + '/' + row.outcome + ') at ' + row.pos + ' on ' + row.day);
        if (!days.has(row.day)) {
            days.set(row.day, {
                day: row.day, turns: 0, fights: 0, pileVisits: 0, piles: 0, skips: 0, veinSkips: 0, dead: 0, outcomes: {},
                pileGems: 0, pileModel: 0, pileModelFromRow: 0, giant: { count: 0, gems: 0, model: 0 },
                veins: { count: 0, gems: 0, modelAssumed: 0, modelObserved: 0 },
            });
        }
        const d = days.get(row.day);
        const c = rowClass(row, map);
        const assumed = ['pile', 'giant', 'vein'].includes(c) || row.kind === 'fight' ? 1 : 0;
        const paid = row.action ? row.action.turns : assumed;
        d.turns += paid;
        if (row.action !== undefined && row.kind !== 'dead') {
            const evidence = d.evidence ??= { matched: 0, unobserved: 0, unknownOutcomes: 0, failed: 0,
                observedTurns: 0, adventuresSpent: 0, freeWins: 0, freeDiamonds: 0, paidDiamonds: 0,
                banishes: 0, setupTurns: 0, missingCosts: 0 };
            if (!row.action) evidence.unobserved++;
            else {
                evidence.matched++;
                if (row.action.sequenceGap) evidence.sequenceGap = true;
                evidence.observedTurns += paid;
                evidence.adventuresSpent += row.action.adventures;
                const diamonds = row.itemMap['Hell diamond'] || 0;
                if (paid) evidence.paidDiamonds += diamonds;
                else evidence.freeDiamonds += diamonds;
                if (row.kind === 'failed' || row.outcome === 'failed') evidence.failed++;
                else if (!row.outcome || ['unknown', 'unsafe'].includes(row.outcome)) evidence.unknownOutcomes++;
                else if (row.kind === 'banish') evidence.banishes++;
                else if (['fight', 'freekill'].includes(row.kind) && row.outcome === 'collected' && !paid) evidence.freeWins++;
                if (row.kind === 'tub') evidence.setupTurns += paid;
                if ([row.action.unitPrice, row.action.expected, row.action.alternative].some(v => v < 0)) evidence.missingCosts++;
            }
        }
        if (c === 'pile' || c === 'giant' || c === 'vein') {
            const dk = row.day + '|' + row.pos;
            if (takenByDay.has(dk)) throw new Error('duplicate collection at ' + row.pos + ' on ' + row.day);
            takenByDay.add(dk);
        }
        if (c === 'pile' || c === 'giant' || c === 'skip') {
            d.pileVisits += 1;
            const o = outcomeOf(row, map);
            d.outcomes[o] = (d.outcomes[o] || 0) + 1;
        }
        if (c === 'pile') {
            d.piles += 1;
            d.pileGems += gemsOf(row);
            d.pileModel += pileModelFor(row, map);
            if (modelledFromRow(row)) d.pileModelFromRow += 1; // the rest: the distance model
        } else if (c === 'giant') {
            d.giant.count += 1;
            d.giant.gems += gemsOf(row);
            d.giant.model += GIANT_VEIN_GEMS;
        } else if (c === 'vein') {
            d.veins.count += 1;
            d.veins.gems += gemsOf(row);
            d.veins.modelAssumed += modelledFromRow(row) ? 2 * numField(row.yieldHalf) : VEIN_GEMS_ASSUMED;
            d.veins.modelObserved += VEIN_GEMS_OBSERVED;
        } else if (c === 'veinskip') {
            d.veinSkips += 1; // a stale vein: no pile outcome
        } else if (c === 'skip') {
            d.skips += 1;
        } else if (['fight', 'freekill'].includes(row.kind) && paid) {
            d.fights += 1;
        } else if (row.kind === 'dead') {
            d.dead += 1; // a marker: no visit, no turn
        }
    }
    const out = [];
    for (const d of [...days.values()].sort((a, b) => a.day.localeCompare(b.day))) {
        d.pileRatio = d.pileModel > 0 ? round2(d.pileGems / d.pileModel) : null; // display only
        // judged on the totals (integers), not the rounded ratio
        d.pileWithin10 = d.pileModel > 0 && 10 * Math.abs(d.pileGems - d.pileModel) <= d.pileModel;
        d.veins.perVein = d.veins.count > 0 ? round2(d.veins.gems / d.veins.count) : null;
        d.staleUnder10 = d.skips + d.veinSkips < 10;
        if (d.evidence && (d.evidence.sequenceGap || d.evidence.unobserved || d.evidence.unknownOutcomes || d.evidence.failed)) {
            d.pileWithin10 = d.staleUnder10 = null;
        }
        out.push(d);
    }
    return out;
}

// Plan 5.2: "yield = 2 x requirement" against the distance model. Each
// observation is a pile whose page named its requirement. Uses map precision
// (or exact coordinate distance) for the model, keeping journal distance for provenance.
function requirementCheck(observations, map = null) {
    return observations.map(o => {
        const mapRow = map && map.get(o.pos);
        const dist = (mapRow && mapRow.distance > 0) ? mapRow.distance : (distanceOf(o.pos) || o.distance);
        const model = pileGems(o.pos, dist);
        return { pos: o.pos, element: o.element, need: o.need, model, twiceNeed: 2 * o.need, diff: model - 2 * o.need };
    });
}

// ---------------------------------------------------------------------------
// Acceptance 4: the replay-harness optimum

// A row's gems at P(e), each gem at its own element's price. missing names
// the elements without a price.
// Values are kept in fixed point too (ten-thousandths of a Meat, the price
// files' precision), so the 90% test is exact.
const SCALE = 10000;
function scaled(v) {
    if (typeof v === 'string') {
        const m = /^(\d+)(?:\.(\d{1,4}))?$/.exec(v.trim());
        if (!m) throw new Error('value exceeds 4 decimal places: ' + v);
        return Number(m[1]) * SCALE + Number((m[2] || '').padEnd(4, '0'));
    }
    if (typeof v !== 'number' || !Number.isFinite(v) || v < 0) throw new Error('invalid numeric value: ' + v);
    const s = v * SCALE;
    const r = Math.round(s);
    if (Math.abs(s - r) > Math.max(1e-6, Math.abs(s) * 1e-12)) throw new Error('value exceeds 4 decimal places: ' + v);
    return r;
}
function valueOf(row, prices, missing) {
    return valueScaledOf(row, prices, missing) / SCALE;
}
function valueScaledOf(row, prices, missing) {
    let value = 0;
    for (const [name, qty] of Object.entries(row.itemMap || {})) {
        const elem = GEM_ELEMENT[name];
        if (!elem) continue;
        if (!(prices[elem] >= 0)) { missing.add(elem); continue; }
        value += qty * scaled(prices[elem]);
    }
    return value;
}

// Candidates offered: collected rows + uncollected resistance_short piles/Giant Vein.
function candidatesFor(dayRows, prices, map) {
    onePlayer(dayRows);
    const missing = new Set();
    const missingElement = new Set();
    const ambiguous = new Set();
    const duplicatePos = new Set();
    const badOutcome = new Set();
    let paidFights = 0;
    let unmappedTelemetry = false;
    const taken = [];
    const takenPos = new Set();
    const short = new Map();
    for (const row of chrono(dayRows)) {
        if (row.hasUnmappedTelemetry) unmappedTelemetry = true;
        if (outcomeConflict(row)) { badOutcome.add(row.pos); continue; }
        if (poiConflict(row, map)) { ambiguous.add(row.pos); continue; }
        if (row.kind === 'fight') { paidFights += 1; continue; }
        const c = rowClass(row, map);
        if (c === 'pile' || c === 'giant' || c === 'vein') {
            if (gemsOf(row) <= 0) { badOutcome.add(row.pos); continue; }
            if (takenPos.has(row.pos)) { duplicatePos.add(row.pos); continue; }
            takenPos.add(row.pos);
            const valueI = valueScaledOf(row, prices, missing);
            taken.push({ pos: row.pos, kind: c, outcome: outcomeOf(row, map), element: gemElementOf(row), gems: gemsOf(row),
                value: valueI / SCALE, valueI, taken: true });
        } else if (c === 'skip') {
            const o = outcomeOf(row, map);
            if (o === 'resistance_short') short.set(row.pos, row);
            else if (o === 'confirmed_spent') short.delete(row.pos); // exhausted since: no longer on offer
        }
    }
    // A position collected later offers only what was collected; its earlier
    // skip is neither a candidate nor a price it needs.
    const modelled = [];
    for (const [pos, row] of short) {
        if (takenPos.has(pos)) continue;
        const mapRow = map && map.get(pos);
        const poiKind = poiKindOf(row, map);
        if (poiKind !== 'giant' && poiKind !== 'pile') {
            ambiguous.add(pos);
            const fallbackElem = row.element || (mapRow && (pileTitleElement(mapRow.poiTitle) || mapRow.element)) || '';
            if (!fallbackElem) missingElement.add(pos);
            else if (!(prices[fallbackElem] >= 0)) missing.add(fallbackElem);
            continue;
        }
        const giant = poiKind === 'giant';
        const mapElem = mapRow ? (giant ? mapRow.element : pileTitleElement(mapRow.poiTitle)) : '';
        if (row.element && mapElem && row.element !== mapElem) { ambiguous.add(pos); continue; }
        const elem = row.element || mapElem || '';
        if (!elem) { missingElement.add(pos); continue; }
        if (!(prices[elem] >= 0)) { missing.add(elem); continue; }
        // A missed Giant Vein offers the Giant Vein's yield and counts against
        // the one-a-day limit like a collected one.
        const gems = giant ? GIANT_VEIN_GEMS : pileOfferFor(row, map);
        const valueI = gems * scaled(prices[elem]);
        modelled.push({ pos, kind: giant ? 'giant' : 'skip', outcome: 'resistance_short', element: elem, gems, value: valueI / SCALE, valueI, taken: false });
    }
    return {
        cands: [...taken, ...modelled], turns: taken.length + paidFights,
        missing: [...missing].sort(), missingElement: [...missingElement].sort(),
        ambiguous: [...ambiguous].sort(), duplicates: [...duplicatePos].sort(),
        badOutcome: [...badOutcome].sort(), paidFights, unmappedTelemetry,
    };
}

// Greedy optimum over the day's labyrinth turns; unused turns earn floor O.
function floorOf(v) {
    if (v === undefined) return 0;
    if (typeof v === 'number' && Number.isFinite(v) && v >= 0) return v;
    if (typeof v === 'string' && /^\d+(\.\d+)?$/.test(v)) return Number(v);
    throw new Error('floor must be a number >= 0, not ' + JSON.stringify(v));
}
function optimumFor(dayRows, prices, opts = {}) {
    const floor = floorOf(opts.floor);
    const museum = opts.museumValue === undefined ? 0 : floorOf(opts.museumValue);
    const map = opts.map;
    const { cands, turns, missing, missingElement, ambiguous, duplicates, badOutcome, paidFights, unmappedTelemetry } = candidatesFor(dayRows, prices, map);
    const taken = cands.filter(c => c.taken);
    const floorI = scaled(opts.floor === undefined ? 0 : opts.floor);
    const realisedI = taken.reduce((s, c) => s + c.valueI, 0) + scaled(opts.museumValue === undefined ? 0 : opts.museumValue);
    const ranked = cands.filter(c => c.valueI >= floorI).sort((a, b) => b.valueI - a.valueI || a.pos.localeCompare(b.pos));
    let optimumI = 0; let inLab = 0; let giant = false;
    for (const c of ranked) {
        if (inLab >= turns) break;
        if (c.kind === 'giant') { if (giant) continue; giant = true; }
        optimumI += c.valueI; inLab += 1;
    }
    optimumI += (turns - inLab) * floorI;
    const realised = realisedI / SCALE;
    const optimum = optimumI / SCALE;
    const errors = [];
    if (dayRows.some(r => r.action !== undefined || ['tub', 'tower', 'banish', 'failed'].includes(r.kind)))
        errors.push('action costs are not modelled by the legacy optimum');
    if (unmappedTelemetry) errors.push('appended telemetry present without --fields naming outcome');
    if (paidFights > 0) errors.push('paid fight rows are not modelled (' + paidFights + ' turns)');
    if (badOutcome.length > 0) errors.push('conflicting kind/outcome at ' + badOutcome.join(', '));
    if (missingElement.length > 0) errors.push('no element for missed pile at ' + missingElement.join(', '));
    if (missing.length > 0) errors.push('no price for ' + missing.join(', '));
    if (ambiguous.length > 0) errors.push('cannot tell pile from Giant Vein without --map or poiType at ' + ambiguous.join(', '));
    if (duplicates.length > 0) errors.push('duplicate collection at ' + duplicates.join(', '));
    const takenGiants = taken.filter(c => c.kind === 'giant').length;
    if (takenGiants > 1) errors.push('multiple Giant Veins collected in one day (' + takenGiants + ')');
    const error = errors.join('; ');
    const judged = !error && optimum > 0;
    return {
        turns, candidates: cands.length, floor, realised: Math.round(realised), optimum: Math.round(optimum),
        optimumLabTurns: inLab,
        perTurnRealised: turns > 0 ? Math.round(realised / turns) : 0,
        perTurnOptimum: turns > 0 ? Math.round(optimum / turns) : 0,
        ratio: judged ? round2(realised / optimum) : null, // display only
        pass: judged ? 10 * realisedI >= 9 * optimumI : null, // exact, in fixed point
        museum,
        belowFloor: taken.filter(c => c.value < floor).length,
        belowFloorByKind: taken.filter(c => c.value < floor).reduce((m, c) => { m[c.kind] = (m[c.kind] || 0) + 1; return m; }, {}),
        error,
    };
}

// confirmed_dead (plan 2.3): unknown after last definitive outcome/positive test,
// covered by a negative potion test (have >= 51) or unknown on 3 days at have >= 51.
const DEFINITIVE = new Set(['collected', 'resistance_short', 'confirmed_spent']);
function haveOf(v) {
    const raw = v.have !== undefined && v.have !== '' ? v.have : v.elemRes;
    return raw === null || raw === undefined || raw === '' ? NaN : Number(raw);
}
// Chronological comparison between a visit and a potion test. When both carry
// a turn counter on the same day, compare turn counters; date-only records fall
// back to treating a same-day test as occurring after same-day visits.
function visitAfterTest(v, t) {
    if (v.day !== t.day) return v.day > t.day;
    const tv = turnOrderOf(v); const tt = turnOrderOf(t);
    if (tv === null || tt === null) return false;
    if (tv !== tt) return tv > tt;
    const sv = seqOf(v); const st = seqOf(t);
    return sv !== null && st !== null && sv > st;
}
function visitCoveredByNegTest(v, t) {
    if (v.day !== t.day) return v.day < t.day;
    const tv = turnOrderOf(v); const tt = turnOrderOf(t);
    if (tv === null || tt === null) return true; // date-only fallback
    if (tv !== tt) return tv < tt;
    const sv = seqOf(v); const st = seqOf(t);
    if (sv !== null && st !== null && sv !== st) return sv < st;
    return (t.revisits || []).some(r => r.pos === v.pos);
}
function testAfterOrAtVisit(t, v) {
    if (t.day !== v.day) return t.day > v.day;
    const tv = turnOrderOf(v); const tt = turnOrderOf(t);
    if (tv === null || tt === null) return true;
    if (tt !== tv) return tt > tv;
    const sv = seqOf(v); const st = seqOf(t);
    return sv === null || st === null || st >= sv;
}
function confirmedDead(visits, tests = [], changed = [], map = null) {
    onePlayer([...visits, ...tests]);
    checkTelemetry(visits);
    for (const v of visits) {
        if (poiConflict(v, map)) throw new Error('conflicting POI metadata at ' + v.pos);
        if (outcomeConflict(v)) throw new Error('conflicting kind/outcome (' + v.kind + '/' + v.outcome + ') at ' + v.pos);
    }
    // a vein with nothing to mine and a dead marker are not pile visits (checked above first)
    visits = visits.filter(v => !failedVein(v) && v.kind !== 'dead');
    const back = new Set(changed);
    const byPos = new Map();
    for (const v of visits) {
        if (!byPos.has(v.pos)) byPos.set(v.pos, []);
        byPos.get(v.pos).push(v);
    }
    const negatives = new Map(); // element -> negative test events
    const positives = new Map(); // element -> positive test events
    for (const t of tests) {
        const revisits = t.revisits || [];
        if (revisits.length === 0) continue; // a test that revisited nothing proves nothing
        const into = revisits.some(r => r.collected === true)
            ? positives
            : (t.have >= DEAD_HAVE && revisits.every(r => r.collected === false) ? negatives : null);
        if (!into) continue;
        if (!into.has(t.element)) into.set(t.element, []);
        into.get(t.element).push(t);
    }
    const dead = new Map();
    for (const [pos, list] of byPos) {
        if (back.has(pos)) continue;
        // shared chronological order: by day, then turnsPlayed/turn, then file order
        const ordered = chrono(list);
        let lastDefinitive = -1;
        ordered.forEach((v, i) => { if (DEFINITIVE.has(outcomeOf(v))) lastDefinitive = i; });
        let open = ordered.slice(lastDefinitive + 1).filter(v => outcomeOf(v, map) === 'unknown');
        if (open.length === 0) continue;
        const mapRow = map && map.get(pos);
        const elems = new Set(open.map(v => v.element).filter(Boolean));
        const mapElem = mapRow ? (mapRow.poiKey === 'gembonanza' ? mapRow.element : pileTitleElement(mapRow.poiTitle)) : '';
        if (mapElem) elems.add(mapElem);
        if (elems.size !== 1) continue;
        const elem = [...elems][0];
        const posTests = (positives.get(elem) || []).filter(t => testAfterOrAtVisit(t, open[0]));
        for (const t of posTests) open = open.filter(v => visitAfterTest(v, t));
        if (open.length === 0) continue;
        if ((negatives.get(elem) || []).some(t => open.some(v => visitCoveredByNegTest(v, t)))) {
            dead.set(pos, 'negative potion test');
            continue;
        }
        const strongDays = new Set(open.filter(v => haveOf(v) >= DEAD_HAVE).map(v => v.day));
        if (strongDays.size >= 3) dead.set(pos, 'unknown on 3 days at have >= 51');
    }
    return dead;
}
// The day's pile visits once confirmed_dead positions are excluded.
function planVisits(positions, dead) {
    return positions.filter(p => !dead.has(typeof p === 'string' ? p : p.pos));
}

// ---------------------------------------------------------------------------
// CLI

const VALUED = ['turns', 'map', 'fields', 'player', 'prices', 'floor', 'museum', 'day', 'actions'];
const OPTIONS = new Set([...VALUED, 'json']);
const VALUED_SET = new Set(VALUED);
// "--name value" or "--name=value"; an unknown option is an error, never
// silently a different calculation.
function args(argv) {
    const out = { _: [] };
    for (let i = 0; i < argv.length; i++) {
        if (argv[i].startsWith('--')) {
            const eq = argv[i].indexOf('=');
            const name = eq > 0 ? argv[i].slice(2, eq) : argv[i].slice(2);
            if (!OPTIONS.has(name)) throw new Error('unknown option --' + name);
            if (!VALUED_SET.has(name)) {
                if (eq > 0) throw new Error('--' + name + ' takes no value');
                out[name] = true;
                continue;
            }
            if (eq > 0) { out[name] = argv[i].slice(eq + 1); continue; }
            const next = argv[i + 1];
            if (next === undefined || next.startsWith('--')) out[name] = true;
            else { out[name] = next; i++; }
        } else out._.push(argv[i]);
    }
    return out;
}

function formatJoin(days) {
    const lines = ['day\tturns\tpiles\tpileGems\tpileModel\tratio\twithin10\tskips\tgiantGems\tveins\tveinGems\tperVein\toutcomes\tveinSkips'];
    for (const d of days) {
        const outcomes = Object.keys(d.outcomes).sort().map(k => k + ':' + d.outcomes[k]).join(',');
        lines.push([d.day, d.turns, d.piles, d.pileGems, d.pileModel, d.pileRatio, d.pileWithin10 ? 'yes' : 'no',
            d.skips, d.giant.gems, d.veins.count, d.veins.gems, d.veins.perVein, outcomes, d.veinSkips].join('\t'));
    }
    return lines.join('\n');
}

function main(argv) {
    let a;
    try { a = args(argv); }
    catch (e) { process.stderr.write(e.message + '\n'); return 2; }
    const cmd = a._[0];
    if (a._.length > 1) {
        process.stderr.write('unexpected argument ' + a._[1] + '\n');
        return 2;
    }
    for (const name of VALUED) {
        if (a[name] === true) { process.stderr.write('--' + name + ' needs a value\n'); return 2; }
    }
    if (!cmd || !a.turns) {
        process.stderr.write('usage: crimbo-replay.cjs join|optimum --turns FILE [--actions FILE (join only)] [--map FILE] [--fields a,b] [--player ID] [--prices FILE] [--floor N (optimum needs it)] [--museum N] [--day YYYYMMDD] [--json]\n');
        return 2;
    }
    const fields = typeof a.fields === 'string' ? a.fields.split(',').map(x => x.trim()).filter(Boolean) : (a.actions ? WRITER_FIELDS : []);
    if (a.actions !== undefined && (!a.actions || cmd !== 'join' || fields.join(',') !== WRITER_FIELDS.join(','))) {
        process.stderr.write('--actions requires join and the standard v7 turn fields\n');
        return 2;
    }
    let rows;
    try { rows = parseTurns(fs.readFileSync(a.turns, 'utf8'), fields); }
    catch (e) { process.stderr.write(e.message + '\n'); return 2; }
    if (rows.length === 0) { process.stderr.write('turns file has no rows\n'); return 2; }
    if (a.player !== undefined) {
        if (typeof a.player !== 'string') { process.stderr.write('--player needs a player id\n'); return 2; }
        rows = rows.filter(r => r.player === a.player);
        if (rows.length === 0) { process.stderr.write('no turns for player ' + a.player + '\n'); return 2; }
    }
    const players = playersOf(rows);
    if (players.length > 1) {
        process.stderr.write('turns from several players (' + players.join(', ') + '): pick one with --player\n');
        return 2;
    }
    if (a.floor !== undefined && (typeof a.floor !== 'string' || !/^\d+(\.\d+)?$/.test(a.floor))) {
        process.stderr.write('--floor needs a number >= 0 (no separators), not ' + JSON.stringify(a.floor) + '\n');
        return 2;
    }
    if (a.museum !== undefined && !/^\d+(\.\d+)?$/.test(a.museum)) {
        process.stderr.write('--museum needs a number >= 0 (no separators), not ' + JSON.stringify(a.museum) + '\n');
        return 2;
    }
    let map = null;
    try { map = a.map ? parseMap(fs.readFileSync(a.map, 'utf8')) : null; }
    catch (e) { process.stderr.write(e.message + '\n'); return 2; }
    // an empty or wrong file would otherwise run as "no map" and prove nothing
    if (map && map.size === 0) { process.stderr.write('--map ' + a.map + ' has no map rows\n'); return 2; }
    if (a.day !== undefined) {
        if (typeof a.day !== 'string' || !/^\d{8}$/.test(a.day)) { process.stderr.write('--day needs YYYYMMDD\n'); return 2; }
        rows = rows.filter(r => r.day === a.day);
        if (rows.length === 0) { process.stderr.write('no turns for day ' + a.day + '\n'); return 2; }
    }
    if (cmd === 'join') {
        let days;
        try {
            if (a.actions) rows = attachActions(rows, fs.readFileSync(a.actions, 'utf8'), a);
            days = joinDays(rows, map);
        }
        catch (e) { process.stderr.write(e.message + '\n'); return 2; }
        process.stdout.write((a.json || a.actions ? JSON.stringify(days, null, 2) : formatJoin(days)) + '\n');
        return 0;
    }
    if (cmd === 'optimum') {
        if (!a.prices) { process.stderr.write('optimum needs --prices\n'); return 2; }
        // at floor 0 every taken turn counts as worth taking, so the ratio is 1 by construction
        if (a.floor === undefined) { process.stderr.write('optimum needs --floor (the day\'s floor; --floor 0 asks for no floor)\n'); return 2; }
        let prices;
        try { prices = parsePrices(fs.readFileSync(a.prices, 'utf8')); }
        catch (e) { process.stderr.write(e.message + '\n'); return 2; }
        const days = [...new Set(rows.map(r => r.day))].sort();
        // the Museum value realised that day (Acceptance 4: realised + Museum value)
        if (a.museum !== undefined && days.length !== 1) { process.stderr.write('--museum is one day\'s value: pick the day with --day\n'); return 2; }
        let out;
        try { out = days.map(day => ({ day, ...optimumFor(rows.filter(r => r.day === day), prices, { floor: a.floor, map, museumValue: a.museum }) })); }
        catch (e) { process.stderr.write(e.message + '\n'); return 2; }
        const bad = out.filter(o => o.error);
        if (bad.length > 0) { for (const o of bad) process.stderr.write(o.day + ': ' + o.error + '\n'); return 2; }
        if (a.json) process.stdout.write(JSON.stringify(out, null, 2) + '\n');
        else {
            process.stdout.write('day\tturns\trealised\toptimum\tratio\tpass\tperTurn\tbelowFloor\n');
            for (const o of out) process.stdout.write([o.day, o.turns, o.realised, o.optimum, o.ratio, o.pass, o.perTurnRealised, o.belowFloor].join('\t') + '\n');
        }
        return 0;
    }
    process.stderr.write('unknown command ' + cmd + '\n');
    return 2;
}

module.exports = {
    WRITER_FIELDS, attachActions,
    ELEMENTS, GEM_ELEMENT, GIANT_VEIN_GEMS, VEIN_GEMS_ASSUMED, VEIN_GEMS_OBSERVED, DEAD_HAVE,
    parseItems, parseTurns, parseMap, parsePrices, distanceOf, pileGems, gemsOf, gemElementOf, valueOf,
    rowClass, outcomeOf, poiConflict, pileModelFor, pileOfferFor, chrono, playersOf, floorOf, joinDays, formatJoin, requirementCheck, candidatesFor, optimumFor, confirmedDead, planVisits, main,
};

if (require.main === module) process.exitCode = main(process.argv.slice(2));
