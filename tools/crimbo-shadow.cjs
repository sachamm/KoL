#!/usr/bin/env node
'use strict';

// Offline #750 diagnostics. No network, game state writes or activation.
const fs = require('node:fs');
const { parseArgs } = require('node:util');
const r = require('./crimbo-replay.cjs');

function gameDay(day) {
    if (typeof day !== 'string' || !/^\d{8}$/.test(day)) return false;
    const date = new Date(Date.UTC(+day.slice(0, 4), +day.slice(4, 6) - 1, +day.slice(6)));
    return date.toISOString().slice(0, 10).replaceAll('-', '') === day;
}
function coords(pos) {
    const [x, y] = String(pos).split(',').map(Number);
    if (pos !== x + ',' + y || ![x, y].every(v => Number.isInteger(v) && Math.abs(v) <= 666))
        throw new Error('invalid position ' + pos);
    return { x, y, pos };
}
function mean(values) {
    return values.length ? values.reduce((a, b) => a + b, 0) / values.length : null;
}

function parsePileCache(text) {
    const points = new Map();
    let day, count;
    for (const line of text.replace(/^\uFEFF/, '').split(/\r?\n/)) {
        if (!line.trim()) continue;
        const [pos, element, need, ...extra] = line.split('\t');
        if (extra.length || !/^[1-9]\d*$/.test(need)) throw new Error('invalid pile cache row');
        if (pos === '@capture') {
            if (day || !/^\d{8} (?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d$/.test(element)) throw new Error('invalid capture');
            day = element.slice(0, 8);
            count = +need;
        } else {
            if (points.has(pos) || !r.ELEMENTS.slice(1).includes(element) || +need > 999) throw new Error('invalid pile ' + pos);
            points.set(pos, { ...coords(pos), element, need: +need });
        }
    }
    if (!gameDay(day) || points.size !== count) throw new Error('missing date or incomplete pile cache');
    return { day, points };
}

// Exclude the entire 50x50 block in the within-snapshot check. During
// next-day evaluation only unseen positions are eligible. Keep file-order
// ties stable even if the snapshot's order differs from the original feed.
function pileErrors(train, test, spatial) {
    let n = 0, skipped = 0, error = 0, baseline = 0, worst = 0;
    for (const p of test.values()) {
        if (!spatial && train.has(p.pos)) continue;
        const nearest = [];
        for (const q of train.values()) {
            if (spatial && Math.floor(p.x / 50) === Math.floor(q.x / 50) && Math.floor(p.y / 50) === Math.floor(q.y / 50)) continue;
            const d = (p.x - q.x) ** 2 + (p.y - q.y) ** 2;
            if (nearest.length === 5 && nearest[4].d <= d) continue;
            let i = nearest.length;
            while (i > 0 && nearest[i - 1].d > d) i--;
            nearest.splice(i, 0, { d, need: q.need });
            if (nearest.length > 5) nearest.pop();
        }
        if (nearest.length < 5) { skipped++; continue; }
        const prediction = nearest.map(q => q.need).sort((a, b) => a - b)[2];
        const miss = Math.abs(p.need - prediction);
        worst = Math.max(worst, miss);
        error += miss;
        baseline += Math.abs(p.need - Math.ceil(Math.hypot(p.x, p.y) / 20));
        n++;
    }
    return { n, skipped, distanceMAE: n ? baseline / n : null, neighborMAE: n ? error / n : null, worstMiss: n ? worst : null };
}

function pileReport(cache, next, day) {
    if (cache.day >= day || (next && next.day !== day)) throw new Error('expected an earlier training snapshot and a holdout dated ' + day);
    return { trainingDay: cache.day, spatial: pileErrors(cache.points, cache.points, true),
        unseen: next ? pileErrors(cache.points, next.points, false) : null };
}

// Linked observations need explicit success. Older ledgers predate outcomes.
function collected(row) {
    return row.action !== null && (row.outcome === 'collected' || (!row.action && !row.outcome));
}

// The older writer also used blank tool for days before tool tracking.
function veinReport(rows, day) {
    const tools = new Map();
    for (const row of rows) {
        if (row.kind !== 'vein' || !collected(row) || row.day > day || (row.poiType && row.poiType !== 'vein')) continue;
        const name = row.tool || '(none or unrecorded)';
        if (!tools.has(name)) tools.set(name, { past: [], held: [] });
        tools.get(name)[row.day < day ? 'past' : 'held'].push(r.gemsOf(row));
    }
    return [...tools].map(([tool, { past, held }]) => {
        const avg = mean(past);
        const eligible = past.length >= 30 && tool !== '(none or unrecorded)';
        const error = value => mean(held.map(gems => Math.abs(gems - value)));
        return { tool, training: past.length, trainingMean: avg, heldOut: held.length, heldOutMean: mean(held),
            fixedFourMAE: error(4), toolMeanMAE: eligible ? error(avg) : null };
    });
}

function gemRate(distance) {
    return distance <= 750 ? 0.49 + distance / 750 * 0.46 : Math.min(0.98, 0.95 + (distance - 750) * 0.0003);
}

// Condition on observed T/Q/U exposure, never infer a banish benefit.
// Score only rooms absent from training, and show the sheet's disputed
// (504,-578) both included and excluded. Keep free wins separate.
function roomReport(rows, day, excludeAnomaly, free) {
    const training = new Map();
    const seen = new Set();
    const baseline = [], candidate = [];
    let observed = 0, missingMetadata = 0, eligible = 0, unseen = 0;
    for (const row of r.chrono(rows)) {
        if (row.day > day || !['fight', 'freekill', 'banish', 'failed'].includes(row.kind)) continue;
        // A prior visit disqualifies the location even if the fight type or
        // outcome differed. Never train or score an unmatched companion row.
        if (row.day < day) seen.add(row.pos);
        if (!['fight', 'freekill'].includes(row.kind) || !collected(row)
            || (excludeAnomaly && row.pos === '504,-578')) continue;
        const isFree = row.action ? row.action.turns === 0 : row.kind === 'freekill';
        if (isFree !== free) continue;
        if (row.day === day) observed++;
        if (!row.monster?.trim() || !row.room?.trim()) {
            if (row.day === day) missingMetadata++;
            continue;
        }
        const { x, y } = coords(row.pos);
        const d = Math.hypot(x, y);
        const band = Math.floor(d / 100);
        const words = row.room.match(/^The (\S+) (\S+) (\S+)$/);
        if (!words || !/^[tqu]/i.test(row.monster) || !words.slice(1).some(w => w[0].toLowerCase() === row.monster[0].toLowerCase())) continue;
        const hit = Number(r.gemsOf(row) > 0);
        if (row.day < day) {
            if (!training.has(band)) training.set(band, { n: 0, hits: 0 });
            const group = training.get(band);
            group.n++;
            group.hits += hit;
            continue;
        }
        eligible++;
        if (seen.has(row.pos)) continue;
        unseen++;
        const past = training.get(band);
        if (!past || past.n < 30) continue;
        baseline.push((gemRate(d) - hit) ** 2);
        candidate.push((past.hits / past.n - hit) ** 2);
    }
    return { free, excludeAnomaly, observed, missingMetadata, eligible, unseen, scored: candidate.length,
        distanceBrier: mean(baseline), empiricalBandBrier: mean(candidate) };
}

function decision(quotes, day, price, dropsAtStart) {
    const nonnegative = v => Number.isFinite(v) && v >= 0;
    if (quotes.day !== day || quotes.fresh !== true || !(quotes.bestVein > 0)
        || ![quotes.bestVein, quotes.bestPile, quotes.marginalGarbo].every(nonnegative)
        || !Array.isArray(quotes.rooms)) throw new Error('missing or stale decision inputs');
    const q7 = quotes.q7;
    if (q7 && (q7.fights !== 10 || !Number.isInteger(q7.bones) || q7.bones < 0 || q7.bones > 10)) throw new Error('invalid Q7 evidence');
    const alternatives = Math.max(quotes.bestVein, quotes.bestPile, quotes.marginalGarbo);
    const rooms = quotes.rooms.filter(room => room.safe === true && room.executable === true).map(room => {
        const { x, y } = coords(room.pos);
        if (![room.ordinary, room.gemPrice, room.heal, room.banishCost].every(nonnegative)
            || ![0, 1, 2, 3].includes(room.gemLetters)) throw new Error('invalid room at ' + room.pos);
        // The Q7 sample is conditional on fighting a Skeleton.
        const exposure = room.skeletonProbability ?? 0;
        if (!nonnegative(exposure) || exposure > 1) throw new Error('invalid Skeleton exposure');
        const noPickaxe = room.ordinary + room.gemPrice * room.gemLetters / 3 * gemRate(Math.hypot(x, y))
            - room.heal - room.banishCost;
        return { pos: room.pos, noPickaxe, versusBest: noPickaxe - alternatives,
            withFallback: price == null ? null : noPickaxe + Math.min(4500, price / 500),
            withPity: price == null || dropsAtStart == null ? null : noPickaxe + price / (300 + 20 * dropsAtStart),
            withQ7: q7 ? noPickaxe + exposure * 3000 * q7.bones / q7.fights : null };
    }).sort((a, b) => b.noPickaxe - a.noPickaxe || a.pos.localeCompare(b.pos));
    // #526 is a trigger to consider a report, never permission to act.
    const lowVein = quotes.bestVein < 6000;
    const boneLead = Boolean(q7?.bones && rooms.some(room => room.withQ7 > room.noPickaxe && room.withQ7 > quotes.bestVein + 1000));
    return { alternatives, rooms, lowVein, boneLead, december28Review: day === '20261228' && (lowVein || boneLead) };
}

function report(args) {
    const read = path => fs.readFileSync(path, 'utf8');
    const day = args.day;
    if (!gameDay(day) || !args.turns) throw new Error('supply --turns FILE and --day YYYYMMDD');
    for (const file of ['actions', 'piles', 'next-piles', 'quotes']) {
        if (args[file] !== undefined && (typeof args[file] !== 'string' || !args[file].trim()))
            throw new Error('expected file for --' + file);
    }
    if (args['next-piles'] && !args.piles) throw new Error('--next-piles requires --piles');
    const rows = r.parseTurns(read(args.turns), r.WRITER_FIELDS).filter(row => row.day <= day);
    if (rows.some(row => !gameDay(row.day)) || !rows.some(row => row.day === day)) throw new Error('invalid or absent holdout day');
    const observed = args.actions ? r.attachActions(rows, read(args.actions), { through: day }) : rows;
    // A verified first action establishes the start of companion coverage.
    // Earlier days remain usable for training only. Never infer a start from
    // a partial file, or count missing actions within the coverage window.
    const firstDay = observed.find(row => row.action?.id.endsWith('|1'))?.day;
    const samples = firstDay ? observed.map(row =>
        row.day < firstDay && row.action === null ? { ...row, action: undefined } : row) : observed;
    const joined = r.joinDays(observed);
    const evidence = joined.at(-1).evidence;
    if (evidence) {
        const seq = observed.filter(row => row.action).map(row => Number(row.action.id.split('|')[1]))
            .sort((a, b) => a - b);
        evidence.contiguous = !evidence.sequenceGap && seq.length > 0 && seq.every((n, i) => n === i + 1);
    }
    const result = {
        day, reportOnly: true, combatCosts: args.actions ? 'observed' : 'inferred', holdoutEvidence: evidence ?? null,
        veins: veinReport(samples, day),
        rooms: [false, true].flatMap(free => [false, true].map(exclude => roomReport(samples, day, exclude, free))),
    };
    if (args.piles) result.piles = pileReport(parsePileCache(read(args.piles)),
        args['next-piles'] ? parsePileCache(read(args['next-piles'])) : null, day);
    if (args.quotes) {
        const price = args['pickaxe-price'];
        const anchor = args['drops-at-start'];
        for (const option of [price, anchor]) {
            if (option !== undefined && (!/^\d+$/.test(option) || !Number.isSafeInteger(+option))) throw new Error('invalid pickaxe price or count');
        }
        const verified = evidence?.contiguous && !evidence.unobserved && !evidence.unknownOutcomes && !evidence.failed;
        const later = observed.filter(row => row.day === day && ['freekill', 'fight'].includes(row.kind)
            && row.outcome === 'collected').reduce((sum, row) => sum + (row.itemMap['Crimbonium pickaxe'] || 0), 0);
        result.decision = decision(JSON.parse(read(args.quotes)), day, price == null ? null : +price,
            verified && anchor !== undefined ? +anchor + later : null);
    }
    return result;
}

module.exports = { report, parsePileCache, pileReport, veinReport, roomReport, decision };

if (require.main === module) {
    try {
        const flags = ['turns', 'day', 'actions', 'piles', 'next-piles', 'quotes', 'pickaxe-price', 'drops-at-start'];
        const options = Object.fromEntries(flags.map(k => [k, { type: 'string' }]));
        process.stdout.write(JSON.stringify(report(parseArgs({ options }).values), null, 2) + '\n');
    } catch (e) {
        process.stderr.write(e.message + '\n');
        process.exitCode = 2;
    }
}
