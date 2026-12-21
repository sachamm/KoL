'use strict';
// Offline tests for tools/crimbo-replay.cjs (#393, council plan 5.2 and
// Acceptance 3/4). Run: node --test tests/crimbo-replay-tests.cjs
// SMM_REPLAY_UPDATE=1 rewrites tests/fixtures/crimbo-replay/join-golden.txt.

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const r = require('../tools/crimbo-replay.cjs');

const DIR = path.join(__dirname, 'fixtures', 'crimbo-replay');
const read = name => fs.readFileSync(path.join(DIR, name), 'utf8');
const turns = r.parseTurns(read('smm-replay-turns.txt'));
const map = r.parseMap(read('smm-replay-map.txt'));
const golden = read('golden.txt').split(/\r?\n/).filter(l => l && !l.startsWith('#')).map(l => l.split('\t'));
const prices = r.parsePrices(read('golden.txt'));

function row(day, kind, pos, element, items, extra = {}) {
    return { day, kind, pos, element, itemMap: r.parseItems(items), distance: 0, ...extra };
}

test('the fixtures are 20 Dec, anonymised', () => {
    const days = [...new Set(turns.map(t => t.day))].sort();
    assert.deepEqual(days, ['20261220']);
    for (const t of turns) assert.match(t.epoch, /^\d{8}:\d+:1$/, 'the player id is replaced by 1');
    assert.equal(map.size, 574, 'one map row for every position visited on 20 Dec');
});

test('P(e) comes from the ASH replay golden for all six elements', () => {
    assert.deepEqual(Object.keys(prices).sort(), [...r.ELEMENTS].sort());
    for (const e of r.ELEMENTS) assert.ok(prices[e] > 0, e + ' has a price');
});

test('the Node pile model matches the ASH model on every ranked pile (parity)', () => {
    const piles = golden.filter(f => f[0] === 'pile');
    assert.ok(piles.length > 100, 'the golden ranks the day\'s piles');
    for (const f of piles) {
        const [, , pos, , type, gems] = f;
        const expected = type === 'giant' ? r.GIANT_VEIN_GEMS : r.pileGems(pos, map.get(pos).distance);
        assert.equal(expected, Number(gems), pos);
    }
});

test('pileGems: quadrant-calibrated, rounded, capped at 102', () => {
    assert.equal(r.pileGems('880,0', 880), 101);
    assert.equal(r.pileGems('500,500', 707.1), 101);
    assert.equal(r.pileGems('500,-500', 707.1), 81);
    assert.equal(r.pileGems('2000,0', 2000), 102);
    assert.equal(r.pileGems('-5,0', -5), 0);
    assert.equal(r.distanceOf('434,-646'), 778.25);
});

test('the join reports realised against modelled gems per day (golden)', () => {
    const days = r.joinDays(turns, map);
    const d20 = days.find(d => d.day === '20261220');
    assert.equal(d20.turns, 447, '20 Dec: 447 labyrinth turns');
    assert.equal(d20.skips, 127, '20 Dec: 127 zero-turn pile visits');
    assert.equal(d20.veins.count, 162);
    assert.equal(d20.giant.count, 1);
    for (const d of days) assert.equal(d.staleUnder10, false, d.day + ': stale visits are over the Acceptance 3 limit');
    const text = r.formatJoin(days);
    const file = path.join(DIR, 'join-golden.txt');
    if (process.env.SMM_REPLAY_UPDATE === '1') fs.writeFileSync(file, text + '\n');
    assert.equal(text + '\n', fs.readFileSync(file, 'utf8').replace(/\r\n/g, '\n'));
});

test('a Giant Vein is told apart by its map row or a yield above a pile', () => {
    const noMap = row('d', 'pile', '1,1', 'hot', 'Hell ruby:600');
    assert.equal(r.rowClass(noMap, null), 'giant');
    assert.equal(r.rowClass(row('d', 'pile', '465,-630', 'hot', 'Hell ruby:90'), map), 'giant');
    assert.equal(r.rowClass(row('d', 'pile', '1,1', 'hot', 'Hell ruby:90'), null), 'pile');
    assert.equal(r.outcomeOf(row('d', 'skip', '1,1', 'hot', '')), 'unknown');
    assert.equal(r.outcomeOf(row('d', 'skip', '1,1', 'hot', '', { outcome: 'resistance_short' })), 'resistance_short');
});

test('Acceptance 4: greedy optimum over the available positions at the realised turn count', () => {
    const p = { hot: 1000, physical: 2000, sleaze: 100 };
    const day = [
        row('d', 'pile', '10,10', 'hot', 'Hell ruby:50'),          // 50k taken
        row('d', 'vein', '1,1', '', 'Hell amethyst:4'),            // 400, under O, taken
        row('d', 'skip', '600,-1', 'physical', '', { outcome: 'resistance_short' }), // 69 x 2k = 138k missed
        row('d', 'skip', '5,5', 'hot', ''),                        // unknown: offered nothing
    ];
    const o = r.optimumFor(day, p, { floor: 4500 });
    assert.equal(o.turns, 2);
    assert.equal(o.candidates, 3);
    assert.equal(o.realised, 50400);
    assert.equal(o.optimum, 138000 + 50000, 'the two turns go to the resistance_short pile and the hot pile');
    assert.equal(o.belowFloor, 1);
    assert.equal(o.pass, false);
    const lean = r.optimumFor(day.slice(0, 2), p, { floor: 4500 });
    assert.equal(lean.optimum, 50000 + 4500, 'a turn with no candidate above O is worth O');
    assert.equal(lean.ratio, 0.92);
    assert.equal(lean.pass, true);
    const museum = r.optimumFor(day, p, { floor: 4500, museumValue: 130000 });
    assert.equal(museum.pass, true, 'Museum value counts in the realised side');
    const giants = [row('d', 'pile', '1,2', 'hot', 'Hell ruby:700'), row('d', 'pile', '2,1', 'hot', 'Hell ruby:700')];
    assert.equal(r.optimumFor(giants, p, { floor: 0 }).optimumLabTurns, 1, 'a Giant Vein counts once a day');
});

test('Acceptance 4 on 20 Dec: taken rows only, no resistance_short telemetry yet', () => {
    const d20 = turns.filter(t => t.day === '20261220');
    const o = r.optimumFor(d20, prices, { floor: 5175, map });
    assert.equal(o.turns, 447);
    assert.ok(o.belowFloor > 0, 'some veins were mined under the floor');
    assert.ok(o.ratio > 0 && o.ratio <= 1);
});

test('plan 5.2: yield = 2 x requirement against the distance model', () => {
    const obs = JSON.parse(read('requirements.json')).observations;
    const rows = r.requirementCheck(obs);
    assert.equal(rows.length, 7);
    for (const x of rows) assert.equal(x.twiceNeed, 102);
    // The model under-predicts these ++ quadrant stench piles: each needed 51
    // resistance (a 102-gem yield) where it predicts 84-89 gems.
    assert.deepEqual(rows.map(x => x.diff), [-13, -13, -15, -15, -16, -17, -18]);
});

test('confirmed_dead: 127 zero-turn piles, a negative potion test, day 3 visits none of them', () => {
    const raw = JSON.parse(read('confirmed-dead-3day.json'));
    const split = s => { const [pos, element] = s.split(' '); return { pos, element }; };
    const fx = { positions: raw.positions.map(split), control: raw.control.map(split), expect: raw.expect };
    assert.equal(fx.positions.length, 127);
    assert.equal(fx.control.length, 16);
    const visits = [];
    for (const day of ['day1', 'day2']) {
        for (const p of fx.positions) visits.push({ day, ...p, outcome: 'unknown', have: 55 });
        for (const p of fx.control) visits.push({ day, ...p, outcome: 'unknown', have: 40 });
    }
    const tests = [...new Set(fx.positions.map(p => p.element))].map(element => ({ day: 'day2', element, have: 60,
        revisits: fx.positions.filter(p => p.element === element).slice(0, 3).map(p => ({ pos: p.pos, collected: false })) }));
    tests.push({ day: 'day2', element: 'cold', have: 40, revisits: fx.control.slice(0, 3).map(p => ({ pos: p.pos, collected: false })) });
    const dead = r.confirmedDead(visits, tests);
    const day3 = r.planVisits([...fx.positions, ...fx.control], dead);
    const posSet = new Set(fx.positions.map(p => p.pos));
    assert.equal(day3.filter(p => posSet.has(p.pos)).length, fx.expect.day3VisitsOfPositions);
    assert.equal(day3.length - day3.filter(p => posSet.has(p.pos)).length, fx.expect.day3VisitsOfControl,
        'a weak test (have 40) leaves its positions unknown, never confirmed_dead');
    for (const p of fx.positions) assert.equal(dead.get(p.pos), 'negative potion test');
});

test('confirmed_dead: unknown on 3 days at have >= 51, positives and map changes', () => {
    const v = (day, have, outcome = 'unknown', pos = '1,1') => ({ day, pos, element: 'hot', outcome, have });
    assert.equal(r.confirmedDead([v('a', 51), v('b', 60), v('c', 55)]).get('1,1'), 'unknown on 3 days at have >= 51');
    assert.equal(r.confirmedDead([v('a', 51), v('b', 60)]).size, 0, 'two days are not enough');
    assert.equal(r.confirmedDead([v('a', 51), v('b', 60), v('c', 50)]).size, 0, 'a day under 51 does not count');
    assert.equal(r.confirmedDead([v('a', 51), v('a', 52), v('b', 60)]).size, 0, 'separate days');
    assert.equal(r.confirmedDead([v('a', 51), v('b', 60), v('c', 55), v('d', 55, 'collected')]).size, 0, 'collected since');
    assert.equal(r.confirmedDead([v('a', 51), v('b', 60), v('c', 55)], [], ['1,1']).size, 0, 'a changed map row comes back');
    const positive = [{ day: 'b', element: 'hot', have: 60, revisits: [{ pos: '2,2', collected: true }] }];
    assert.equal(r.confirmedDead([v('a', 51), v('b', 60), v('c', 55)], positive).size, 0, 'a positive test makes them resistance_short');
    const negLater = [{ day: 'b', element: 'hot', have: 60, revisits: [] }];
    assert.equal(r.confirmedDead([v('c', 30)], negLater).size, 0, 'a test only covers positions unknown by its day');
});

test('the CLI prints the join and the optimum', () => {
    const lines = [];
    const write = process.stdout.write;
    process.stdout.write = s => { lines.push(String(s)); return true; };
    try {
        assert.equal(r.main(['join', '--turns', path.join(DIR, 'smm-replay-turns.txt'), '--map', path.join(DIR, 'smm-replay-map.txt')]), 0);
        assert.equal(r.main(['optimum', '--turns', path.join(DIR, 'smm-replay-turns.txt'), '--prices', path.join(DIR, 'golden.txt'), '--day', '20261220', '--floor', '5175']), 0);
    } finally { process.stdout.write = write; }
    const out = lines.join('');
    assert.match(out, /^day\tturns\tpiles/m);
    assert.match(out, /^20261220\t447\t/m);
});
