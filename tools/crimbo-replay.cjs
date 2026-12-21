#!/usr/bin/env node
'use strict';
// Crimbo 2026 replay join (#393, council plan 5.2, 5.3 and Acceptance 3/4).
//
// Reads the labyrinth turns file (smm-crimbo26-turns.txt), optionally the map
// cache (smm-crimbo26-map-<id>.txt) and a gem price table, and reports per day:
//   - realised against modelled gems (piles; the Giant Vein and veins apart),
//   - zero-turn stale visits and pile outcome counts,
//   - the Acceptance 4 optimum: the greedy O/P(e) ranking over the positions
//     actually available that day, at the day's realised labyrinth turn count.
// It also holds the reference rule for `confirmed_dead` (plan 2.3) so the
// 3-day fixture can be replayed before the ASH implementation lands.
//
// Offline only: it reads files and prints. Usage:
//   node tools/crimbo-replay.cjs join    --turns FILE [--map FILE] [--fields a,b] [--json]
//   node tools/crimbo-replay.cjs optimum --turns FILE --prices FILE [--floor N] [--day YYYYMMDD] [--json]
// A price file is "element<TAB>value" lines (or the replay golden's "pe" lines).
// --fields names the telemetry columns appended after realizedValue, in order
// (for example outcome,need,have,task); the join reads "outcome" when named.

const fs = require('fs');

const ELEMENTS = ['physical', 'hot', 'cold', 'stench', 'spooky', 'sleaze'];
const GEM_ELEMENT = {
    'Hell diamond': 'physical', 'Hell ruby': 'hot', 'Hell sapphire': 'cold',
    'Hell emerald': 'stench', 'Hell hematite': 'spooky', 'Hell amethyst': 'sleaze',
};
const PILE_CAP = 102;
const GIANT_VEIN_GEMS = 700;     // smmDCLGiantVeinGems
const VEIN_GEMS_ASSUMED = 3.0;   // smmDailyCrimboLabyrinth.ash vein value today
const VEIN_GEMS_OBSERVED = 4.0;  // plan 2.4
const DEAD_HAVE = 51;            // plan 2.1/2.3: a test counts only at >= 51 resistance
const TURN_FIELDS = ['kind', 'pos', 'room', 'element', 'monster', 'items', 'meat', 'familiar', 'itemDrop',
    'hpBefore', 'hpAfter', 'distance', 'poiType', 'elemRes', 'freeKillSource', 'expectedEV', 'realizedValue'];

// ---------------------------------------------------------------------------
// Readers

function parseItems(text) {
    const out = {};
    for (const part of String(text || '').split(',')) {
        const i = part.lastIndexOf(':');
        if (i <= 0) continue;
        const qty = Number(part.slice(i + 1));
        if (Number.isFinite(qty)) out[part.slice(0, i)] = (out[part.slice(0, i)] || 0) + qty;
    }
    return out;
}

// smm-crimbo26-turns.txt: "epoch|turnsPlayed|pos" TAB the SmmDCLTurn fields
// in order; fields appended later (lane B telemetry) are kept in `extra`, and
// by name when extraNames (the CLI's --fields) names them.
function parseTurns(text, extraNames = []) {
    const rows = [];
    for (const line of String(text).split(/\r?\n/)) {
        if (!line.trim()) continue;
        const f = line.split('\t');
        const key = f[0];
        const parts = key.split('|');
        if (parts.length < 3) continue;
        const row = { key, epoch: parts[0], day: parts[0].slice(0, 8), turnsPlayed: Number(parts[1]) };
        TURN_FIELDS.forEach((name, i) => { row[name] = f[i + 1] === undefined ? '' : f[i + 1]; });
        row.extra = f.slice(TURN_FIELDS.length + 1);
        extraNames.forEach((name, i) => { if (row.extra[i] !== undefined) row[name] = row.extra[i]; });
        row.itemMap = parseItems(row.items);
        row.meat = Number(row.meat) || 0;
        row.distance = Number(row.distance) || 0;
        row.elemRes = row.elemRes === '' ? null : Number(row.elemRes);
        row.expectedEV = Number(row.expectedEV) || 0;
        rows.push(row);
    }
    return rows;
}

// smm-crimbo26-map-<id>.txt: pos TAB the SmmDCLMapRow fields.
function parseMap(text) {
    const map = new Map();
    for (const line of String(text).split(/\r?\n/)) {
        const f = line.split('\t');
        if (f.length < 13) continue;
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
    for (const line of String(text).split(/\r?\n/)) {
        const f = line.trim().split('\t');
        const [elem, value] = f[0] === 'pe' ? [f[1], f[2]] : [f[0], f[1]];
        if (ELEMENTS.includes(elem) && Number.isFinite(Number(value))) prices[elem] = Number(value);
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

// What a row was: giant | pile | skip | vein | other. A Giant Vein is known by
// its map row, or (no map) by a yield above a pile's cap.
function rowClass(row, map) {
    const mapRow = map && map.get(row.pos);
    if (row.kind === 'vein') return 'vein';
    if (row.kind === 'skip') return 'skip';
    if (row.kind === 'pile') {
        if ((mapRow && mapRow.poiKey === 'gembonanza') || gemsOf(row) > PILE_CAP) return 'giant';
        return 'pile';
    }
    return 'other';
}

// The pile outcome class of a row: lane B's telemetry field when present,
// else collected for a pile and unknown for a skip (the cause is not logged).
function outcomeOf(row, map) {
    if (row.outcome) return row.outcome;
    const c = rowClass(row, map);
    if (c === 'pile' || c === 'giant') return 'collected';
    if (c === 'skip') return 'unknown';
    return '';
}

function distanceFor(row, map) {
    if (row.distance > 0) return row.distance;
    const mapRow = map && map.get(row.pos);
    return mapRow && mapRow.distance > 0 ? mapRow.distance : distanceOf(row.pos);
}

// ---------------------------------------------------------------------------
// The join: realised against modelled gems per day (plan 5.2; Acceptance 3)

function round2(v) { return Math.round(v * 100) / 100; }

function joinDays(rows, map) {
    const days = new Map();
    for (const row of rows) {
        if (!days.has(row.day)) {
            days.set(row.day, {
                day: row.day, turns: 0, pileVisits: 0, piles: 0, skips: 0, outcomes: {},
                pileGems: 0, pileModel: 0, giant: { count: 0, gems: 0, model: 0 },
                veins: { count: 0, gems: 0, modelAssumed: 0, modelObserved: 0 },
            });
        }
        const d = days.get(row.day);
        const c = rowClass(row, map);
        if (c === 'pile' || c === 'giant' || c === 'skip') {
            d.pileVisits += 1;
            const o = outcomeOf(row, map);
            d.outcomes[o] = (d.outcomes[o] || 0) + 1;
        }
        if (c === 'pile') {
            d.turns += 1; d.piles += 1;
            d.pileGems += gemsOf(row);
            d.pileModel += pileGems(row.pos, distanceFor(row, map));
        } else if (c === 'giant') {
            d.turns += 1; d.giant.count += 1;
            d.giant.gems += gemsOf(row);
            d.giant.model += GIANT_VEIN_GEMS;
        } else if (c === 'vein') {
            d.turns += 1; d.veins.count += 1;
            d.veins.gems += gemsOf(row);
            d.veins.modelAssumed += VEIN_GEMS_ASSUMED;
            d.veins.modelObserved += VEIN_GEMS_OBSERVED;
        } else if (c === 'skip') {
            d.skips += 1;
        }
    }
    const out = [];
    for (const d of [...days.values()].sort((a, b) => a.day.localeCompare(b.day))) {
        d.pileRatio = d.pileModel > 0 ? round2(d.pileGems / d.pileModel) : null; // display only
        // judged on the totals (integers), not the rounded ratio
        d.pileWithin10 = d.pileModel > 0 && 10 * Math.abs(d.pileGems - d.pileModel) <= d.pileModel;
        d.veins.perVein = d.veins.count > 0 ? round2(d.veins.gems / d.veins.count) : null;
        d.staleUnder10 = d.skips < 10;
        out.push(d);
    }
    return out;
}

// Plan 5.2: "yield = 2 x requirement" against the distance model. Each
// observation is a pile whose page named its requirement.
function requirementCheck(observations) {
    return observations.map(o => {
        const model = pileGems(o.pos, o.distance > 0 ? o.distance : distanceOf(o.pos));
        return { pos: o.pos, element: o.element, need: o.need, model, twiceNeed: 2 * o.need, diff: model - 2 * o.need };
    });
}

// ---------------------------------------------------------------------------
// Acceptance 4: the replay-harness optimum

// A row's gems at P(e), each gem at its own element's price. missing names
// the elements without a price.
function valueOf(row, prices, missing) {
    let value = 0;
    for (const [name, qty] of Object.entries(row.itemMap || {})) {
        const elem = GEM_ELEMENT[name];
        if (!elem) continue;
        if (!(prices[elem] >= 0)) { missing.add(elem); continue; }
        value += qty * prices[elem];
    }
    return value;
}

// The candidates a day offered: collected piles, the Giant Vein and veins at
// their realised yield, resistance_short piles at the modelled yield, each at
// P(e); one per position (a position later collected offers only that).
// Unknown and confirmed_spent rows offered nothing. The turn count comes from
// the rows, not from the prices.
function candidatesFor(dayRows, prices, map) {
    const missing = new Set();
    const taken = [];
    const modelled = new Map();
    for (const row of dayRows) {
        const c = rowClass(row, map);
        if (c === 'pile' || c === 'giant' || c === 'vein') {
            taken.push({ pos: row.pos, kind: c, outcome: outcomeOf(row, map), element: gemElementOf(row), gems: gemsOf(row),
                value: valueOf(row, prices, missing), taken: true });
        } else if (c === 'skip' && outcomeOf(row, map) === 'resistance_short') {
            const elem = row.element;
            const gems = pileGems(row.pos, distanceFor(row, map));
            if (!(prices[elem] >= 0)) { missing.add(elem); continue; }
            modelled.set(row.pos, { pos: row.pos, kind: 'skip', outcome: 'resistance_short', element: elem, gems, value: gems * prices[elem], taken: false });
        }
    }
    const takenPos = new Set(taken.map(c => c.pos));
    const cands = [...taken, ...[...modelled.values()].filter(c => !takenPos.has(c.pos))];
    return { cands, turns: taken.length, missing: [...missing].sort() };
}

// Greedy: each of the day's realised labyrinth turns goes to the best
// remaining candidate worth at least the floor O; a turn with no such
// candidate is worth O outside the labyrinth (garbo). A Giant Vein counts
// once a day. Realised = the taken rows at P(e) plus the Museum value.
// A gem without a price makes the day unjudged (error), never a pass.
function optimumFor(dayRows, prices, opts = {}) {
    const floor = Math.max(0, Number(opts.floor) || 0);
    const museum = Number(opts.museumValue) || 0;
    const map = opts.map;
    const { cands, turns, missing } = candidatesFor(dayRows, prices, map);
    const taken = cands.filter(c => c.taken);
    const realised = taken.reduce((s, c) => s + c.value, 0) + museum;
    const ranked = cands.filter(c => c.value >= floor).sort((a, b) => b.value - a.value || a.pos.localeCompare(b.pos));
    let optimum = 0; let inLab = 0; let giant = false;
    for (const c of ranked) {
        if (inLab >= turns) break;
        if (c.kind === 'giant') { if (giant) continue; giant = true; }
        optimum += c.value; inLab += 1;
    }
    optimum += (turns - inLab) * floor;
    const error = missing.length > 0 ? 'no price for ' + missing.join(', ') : '';
    const judged = !error && optimum > 0;
    return {
        turns, candidates: cands.length, floor, realised: Math.round(realised), optimum: Math.round(optimum),
        optimumLabTurns: inLab,
        perTurnRealised: turns > 0 ? Math.round(realised / turns) : 0,
        perTurnOptimum: turns > 0 ? Math.round(optimum / turns) : 0,
        ratio: judged ? round2(realised / optimum) : null, // display only
        pass: judged ? realised >= 0.9 * optimum : null,
        belowFloor: taken.filter(c => c.value < floor).length,
        error,
    };
}

// ---------------------------------------------------------------------------
// confirmed_dead (plan 2.3) - the reference rule for the replay fixture
//
// visits: [{day, pos, element, outcome, have}]; tests: [{day, element, have,
// revisits: [{pos, collected}]}]; changed: positions whose map row the
// update feed changed since (they come back).
// Only the visits after a position's last definitive outcome (collected,
// resistance_short, confirmed_spent) count. A position is confirmed_dead
// when it stays unknown after a negative potion test for its element (at
// least one revisit, have >= 51, nothing collected) that came on or after one
// of those unknown visits, or is unknown on 3 separate days on each of which
// its logged have was >= 51. A weaker test leaves it unknown; a positive test
// on or after its first counted unknown visit makes it resistance_short.
function confirmedDead(visits, tests = [], changed = []) {
    const back = new Set(changed);
    const byPos = new Map();
    for (const v of visits) {
        if (!byPos.has(v.pos)) byPos.set(v.pos, []);
        byPos.get(v.pos).push(v);
    }
    const negatives = new Map(); // element -> negative test days
    const positives = new Map(); // element -> positive test days
    for (const t of tests) {
        const revisits = t.revisits || [];
        if (revisits.length === 0) continue; // a test that revisited nothing proves nothing
        const into = revisits.some(r => r.collected) ? positives : (t.have >= DEAD_HAVE ? negatives : null);
        if (!into) continue;
        if (!into.has(t.element)) into.set(t.element, []);
        into.get(t.element).push(t.day);
    }
    const dead = new Map();
    for (const [pos, list] of byPos) {
        if (back.has(pos)) continue;
        list.sort((a, b) => a.day.localeCompare(b.day));
        let lastDefinitive = -1;
        list.forEach((v, i) => { if (v.outcome !== 'unknown') lastDefinitive = i; });
        const open = list.slice(lastDefinitive + 1);
        if (open.length === 0) continue;
        const elem = open[open.length - 1].element;
        const firstOpen = open[0].day;
        if ((positives.get(elem) || []).some(d => d >= firstOpen)) continue;
        if ((negatives.get(elem) || []).some(d => open.some(v => v.day <= d))) {
            dead.set(pos, 'negative potion test');
            continue;
        }
        const strongDays = new Set(open.filter(v => v.have >= DEAD_HAVE).map(v => v.day));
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

function args(argv) {
    const out = { _: [] };
    for (let i = 0; i < argv.length; i++) {
        if (argv[i].startsWith('--')) {
            const name = argv[i].slice(2);
            const next = argv[i + 1];
            if (next === undefined || next.startsWith('--')) out[name] = true;
            else { out[name] = next; i++; }
        } else out._.push(argv[i]);
    }
    return out;
}

function formatJoin(days) {
    const lines = ['day\tturns\tpiles\tpileGems\tpileModel\tratio\twithin10\tskips\tgiantGems\tveins\tveinGems\tperVein\toutcomes'];
    for (const d of days) {
        const outcomes = Object.keys(d.outcomes).sort().map(k => k + ':' + d.outcomes[k]).join(',');
        lines.push([d.day, d.turns, d.piles, d.pileGems, d.pileModel, d.pileRatio, d.pileWithin10 ? 'yes' : 'no',
            d.skips, d.giant.gems, d.veins.count, d.veins.gems, d.veins.perVein, outcomes].join('\t'));
    }
    return lines.join('\n');
}

function main(argv) {
    const a = args(argv);
    const cmd = a._[0];
    if (!cmd || !a.turns) {
        process.stderr.write('usage: crimbo-replay.cjs join|optimum --turns FILE [--map FILE] [--fields a,b] [--prices FILE] [--floor N] [--day YYYYMMDD] [--json]\n');
        return 2;
    }
    const fields = typeof a.fields === 'string' ? a.fields.split(',').map(x => x.trim()).filter(Boolean) : [];
    const rows = parseTurns(fs.readFileSync(a.turns, 'utf8'), fields);
    const map = a.map ? parseMap(fs.readFileSync(a.map, 'utf8')) : null;
    if (cmd === 'join') {
        const days = joinDays(rows, map);
        process.stdout.write((a.json ? JSON.stringify(days, null, 2) : formatJoin(days)) + '\n');
        return 0;
    }
    if (cmd === 'optimum') {
        if (!a.prices) { process.stderr.write('optimum needs --prices\n'); return 2; }
        const prices = parsePrices(fs.readFileSync(a.prices, 'utf8'));
        const days = [...new Set(rows.map(r => r.day))].sort().filter(d => !a.day || d === a.day);
        const out = days.map(day => ({ day, ...optimumFor(rows.filter(r => r.day === day), prices, { floor: a.floor, map }) }));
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
    ELEMENTS, GEM_ELEMENT, GIANT_VEIN_GEMS, VEIN_GEMS_ASSUMED, VEIN_GEMS_OBSERVED, DEAD_HAVE,
    parseItems, parseTurns, parseMap, parsePrices, distanceOf, pileGems, gemsOf, gemElementOf, valueOf,
    rowClass, outcomeOf, joinDays, formatJoin, requirementCheck, candidatesFor, optimumFor, confirmedDead, planVisits, main,
};

if (require.main === module) process.exitCode = main(process.argv.slice(2));
