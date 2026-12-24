'use strict';
// Offline tests for tools/crimbo-replay.cjs (#393, council plan 5.2 and
// Acceptance 3/4). Run: node --test tests/crimbo-replay-tests.cjs
// SMM_REPLAY_UPDATE=1 rewrites tests/fixtures/crimbo-replay/join-golden.txt.

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const r = require('../tools/crimbo-replay.cjs');

function withCli(fn) {
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'crimbo-replay-'));
    const lines = [];
    const write = process.stdout.write;
    const err = process.stderr.write;
    process.stdout.write = s => { lines.push(String(s)); return true; };
    process.stderr.write = s => { lines.push('ERR ' + String(s)); return true; };
    try { return fn(tmp, lines); }
    finally { process.stdout.write = write; process.stderr.write = err; fs.rmSync(tmp, { recursive: true, force: true }); }
}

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
    for (const t of turns) {
        assert.match(t.epoch, /^\d{8}:\d+:1$/);
        assert.deepEqual([t.room, t.monster, t.meat, t.familiar, t.itemDrop, t.hpBefore, t.hpAfter], ['', '', 0, '', '', '', '']);
    }
    assert.equal(map.size, 574);
});

test('P(e) comes from the ASH replay golden for all six elements', () => {
    assert.deepEqual(Object.keys(prices).sort(), [...r.ELEMENTS].sort());
    for (const e of r.ELEMENTS) assert.ok(prices[e] > 0, e + ' has a price');
});

test('the Node pile model matches the ASH model on every ranked pile (parity)', () => {
    const piles = golden.filter(f => f[0] === 'pile');
    const declared = Number(golden.find(f => f[0] === 'piles')[1]);
    assert.equal(piles.length, declared, 'golden covers every declared pile');
    for (const f of piles) {
        const [, pos, , type, gems] = f;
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
        row('d', 'pile', '10,10', 'hot', 'Hell ruby:50'),
        row('d', 'vein', '1,1', '', 'Hell amethyst:4'),
        row('d', 'skip', '600,-1', 'physical', '', { outcome: 'resistance_short', poiType: 'trial' }),
        row('d', 'skip', '5,5', 'hot', ''),
    ];
    const o = r.optimumFor(day, p, { floor: 4500 });
    assert.deepEqual([o.turns, o.candidates, o.realised, o.optimum, o.belowFloor, o.pass], [2, 3, 50400, 188000, 1, false]);
    const lean = r.optimumFor(day.slice(0, 2), p, { floor: 4500 });
    assert.deepEqual([lean.optimum, lean.ratio, lean.pass], [54500, 0.92, true]);
    assert.equal(r.optimumFor(day, p, { floor: 4500, museumValue: 130000 }).pass, true);
    const giants = [row('d', 'pile', '1,2', 'hot', 'Hell ruby:700'), row('d', 'pile', '2,1', 'hot', 'Hell ruby:700')];
    const g2 = r.optimumFor(giants, p, { floor: 0 });
    assert.deepEqual([g2.optimumLabTurns, g2.pass], [1, null]);
    assert.match(g2.error, /multiple Giant Veins collected/);
});

test('Acceptance 4 on 20 Dec: taken rows only, no resistance_short telemetry yet', () => {
    const d20 = turns.filter(t => t.day === '20261220');
    const o = r.optimumFor(d20, prices, { floor: 5175, map });
    assert.deepEqual([o.turns, o.realised, o.optimum, o.optimumLabTurns, o.belowFloor, o.ratio, o.pass],
        [447, 8613669, 8934655, 308, 139, 0.96, true]);
});

test('review fixes: thresholds on totals, prices, duplicates and mixed drops', () => {
    const near = [row('d', 'vein', '1,-1', '', 'Hell ruby:896')];
    const p = { hot: 1 };
    const lean = r.optimumFor(near, p, { floor: 1000 });
    assert.deepEqual([lean.optimum, lean.ratio, lean.pass], [1000, 0.9, false]);
    assert.equal(r.optimumFor([row('d', 'vein', '1,-1', '', 'Hell ruby:900')], p, { floor: 1000 }).pass, true);
    assert.equal(r.pileGems('-870,0', 870), 100);
    assert.equal(r.joinDays([row('d', 'pile', '-870,0', 'hot', 'Hell ruby:90')], null)[0].pileWithin10, true);
    assert.equal(r.joinDays([row('d', 'pile', '-870,0', 'hot', 'Hell ruby:89')], null)[0].pileWithin10, false);
    const missing = r.optimumFor([row('d', 'pile', '1,-1', 'hot', 'Hell ruby:50'), row('d', 'vein', '2,-2', '', 'Hell diamond:4')], { hot: 1000 }, { floor: 0 });
    assert.deepEqual([missing.turns, missing.pass, missing.error], [2, null, 'no price for physical']);
    const twice = r.optimumFor([row('d', 'skip', '600,-1', 'hot', '', { outcome: 'resistance_short' }),
        row('d', 'pile', '600,-1', 'hot', 'Hell ruby:70')], { hot: 1000 }, { floor: 0 });
    assert.deepEqual([twice.candidates, twice.optimum], [1, 70000]);
    const pr = { hot: 1000, physical: 2000 };
    assert.equal(r.optimumFor([row('d', 'vein', '1,1', '', 'Hell ruby:1,Hell diamond:3')], pr, { floor: 0 }).realised, 7000);
    assert.equal(r.optimumFor([row('d', 'vein', '1,1', '', 'Hell diamond:3,Hell ruby:1')], pr, { floor: 0 }).realised, 7000);
});

test('plan 5.2: yield = 2 x requirement against the distance model', () => {
    const obs = JSON.parse(read('requirements.json')).observations;
    const rows = r.requirementCheck(obs, map);
    assert.equal(rows.length, 7);
    for (const x of rows) assert.equal(x.twiceNeed, 102);
    assert.deepEqual(rows.map(x => x.diff), [-12, -13, -14, -15, -16, -17, -18]);
});

test('confirmed_dead: 127 zero-turn piles, negative potion test, day 3 visits none', () => {
    const raw = JSON.parse(read('confirmed-dead-3day.json'));
    const split = s => { const [pos, element] = s.split(' '); return { pos, element }; };
    assert.equal(raw.positionsFrom, 'smm-replay-turns.txt skip rows');
    const positions = turns.filter(t => t.kind === 'skip').map(t => ({ pos: t.pos, element: t.element }));
    const fx = { positions, control: raw.control.map(split), expect: raw.expect };
    assert.deepEqual([fx.positions.length, fx.control.length], [127, 16]);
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
    assert.equal(day3.length - day3.filter(p => posSet.has(p.pos)).length, fx.expect.day3VisitsOfControl);
    for (const p of fx.positions) assert.equal(dead.get(p.pos), 'negative potion test');
    const strong = visits.map(x => (fx.control.some(c => c.pos === x.pos) ? { ...x, have: 55 } : x));
    const dead55 = r.confirmedDead(strong, tests);
    for (const p of fx.control) assert.equal(dead55.has(p.pos), false);
    assert.equal(r.planVisits(fx.control, dead55).length, fx.control.length);
});

test('confirmed_dead: unknown on 3 days at have >= 51, positives and map changes', () => {
    const v = (day, have, outcome = 'unknown', pos = '1,1') => ({ day, pos, element: 'hot', outcome, have });
    assert.equal(r.confirmedDead([v('a', 51), v('b', 60), v('c', 55)]).get('1,1'), 'unknown on 3 days at have >= 51');
    assert.equal(r.confirmedDead([v('a', 51), v('b', 60)]).size, 0);
    assert.equal(r.confirmedDead([v('a', 51), v('b', 60), v('c', 50)]).size, 0);
    assert.equal(r.confirmedDead([v('a', 51), v('a', 52), v('b', 60)]).size, 0);
    assert.equal(r.confirmedDead([v('a', 51), v('b', 60), v('c', 55), v('d', 55, 'collected')]).size, 0);
    assert.equal(r.confirmedDead([v('a', 51), v('b', 60), v('c', 55)], [], ['1,1']).size, 0);
    const positive = [{ day: 'b', element: 'hot', have: 60, revisits: [{ pos: '2,2', collected: true }] }];
    assert.equal(r.confirmedDead([v('a', 51), v('b', 60), v('c', 55)], positive).size, 0);
    const neg = day => [{ day, element: 'hot', have: 60, revisits: [{ pos: '9,9', collected: false }] }];
    assert.equal(r.confirmedDead([v('c', 30)], neg('b')).size, 0);
    assert.equal(r.confirmedDead([v('a', 30)], neg('b')).get('1,1'), 'negative potion test');
    assert.equal(r.confirmedDead([v('a', 30)], [{ day: 'b', element: 'hot', have: 60, revisits: [] }]).size, 0);
    assert.equal(r.confirmedDead([v('a', 30)], [{ day: 'b', element: 'hot', have: 60 }]).size, 0);
    assert.equal(r.confirmedDead([v('a', 51), v('b', 60), v('c', 55, 'collected'), v('d', 55)]).size, 0);
    assert.equal(r.confirmedDead([v('a', 30), v('b', 0, 'collected'), v('c', 30)], neg('a')).size, 0);
    assert.equal(r.confirmedDead([v('b', 30)], [...neg('a'), ...neg('c')]).get('1,1'), 'negative potion test');
    const pos = day => [{ day, element: 'hot', have: 60, revisits: [{ pos: '9,9', collected: true }] }];
    assert.equal(r.confirmedDead([v('b', 30)], [...neg('c'), ...pos('d')]).size, 0);
    assert.equal(r.confirmedDead([v('b', 30)], [...pos('a'), ...neg('c')]).get('1,1'), 'negative potion test');
});

test('the CLI prints the join and the optimum', () => withCli((_tmp, lines) => {
    assert.equal(r.main(['join', '--turns', path.join(DIR, 'smm-replay-turns.txt'), '--map', path.join(DIR, 'smm-replay-map.txt')]), 0);
    assert.equal(r.main(['optimum', '--turns', path.join(DIR, 'smm-replay-turns.txt'), '--prices', path.join(DIR, 'golden.txt'), '--day', '20261220', '--floor', '5175']), 0);
    const out = lines.join('');
    assert.match(out, /^day\tturns\tpiles\tpileGems/m);
    assert.match(out, /^20261220\t447\t284\t17022\t15329\t1\.11\tno\t127\t/m);
    assert.match(out, /^day\tturns\trealised\toptimum\tratio\tpass/m);
    assert.match(out, /^20261220\t447\t\d+\t\d+\t0\.\d+\t(true|false)\t\d+\t\d+$/m);
}));

test('the CLI reads named telemetry columns and refuses missing prices', () => withCli((tmp, lines) => {
    const tf = path.join(tmp, 'turns.txt');
    fs.writeFileSync(tf, [
        '20261222:1:1|1|600,-1\tskip\t600,-1\t\thot' + '\t'.repeat(9) + 'trial' + '\t'.repeat(5) + 'resistance_short\t51',
        '20261222:1:1|2|1,-1\tpile\t1,-1\t\thot\t\tHell ruby:50' + '\t'.repeat(11) + '\tcollected\t0',
    ].join('\n') + '\n');
    const rows = r.parseTurns(fs.readFileSync(tf, 'utf8'), ['outcome', 'need']);
    assert.equal(rows[0].outcome, 'resistance_short');
    assert.equal(rows[0].need, '51');
    const pf = path.join(tmp, 'prices.txt');
    fs.writeFileSync(pf, 'hot\t1000\n');
    assert.equal(r.main(['join', '--turns', tf, '--fields', 'outcome,need']), 0);
    assert.equal(r.main(['optimum', '--turns', tf, '--fields', 'outcome,need', '--prices', pf, '--floor', '0']), 0);
    fs.writeFileSync(pf, 'cold\t1\n');
    assert.equal(r.main(['optimum', '--turns', tf, '--fields', 'outcome,need', '--prices', pf, '--floor', '0']), 2);
    const out = lines.join('');
    assert.match(out, /collected:1,resistance_short:1/, 'the join counts the named outcome column');
    assert.match(out, /^20261222\t1\t50000\t\d+\t/m);
    assert.match(out, /ERR 20261222: no price for hot/);
}));

test('review round 2: full-precision P(e), one player, a positive test resets, a valid floor', () => {
    assert.ok(!Number.isInteger(prices.hot));
    const eight = r.optimumFor([row('d', 'vein', '1,-1', '', 'Hell ruby:8')], { hot: 647.5 }, { floor: 5760 });
    assert.deepEqual([eight.realised, eight.pass], [5180, false]);
    assert.equal(r.optimumFor([row('d', 'vein', '1,-1', '', 'Hell ruby:8')], { hot: 648 }, { floor: 5760 }).pass, true);
    const two = [row('d', 'vein', '1,-1', '', 'Hell ruby:4', { player: '1' }), row('d', 'vein', '1,-1', '', 'Hell ruby:4', { player: '2' })];
    assert.throws(() => r.joinDays(two, null), /several players \(1, 2\)/);
    assert.throws(() => r.optimumFor(two, { hot: 1 }, {}), /--player/);
    const v = (day, have) => ({ day, pos: '1,1', element: 'hot', outcome: 'unknown', have });
    const positive = [{ day: 'b', element: 'hot', have: 60, revisits: [{ pos: '2,2', collected: true }] }];
    assert.equal(r.confirmedDead([v('a', 30), v('c', 55), v('d', 55), v('e', 55)], positive).get('1,1'), 'unknown on 3 days at have >= 51');
    assert.equal(r.confirmedDead([v('a', 55), v('b', 55), v('c', 55), v('d', 55)], positive).size, 0);
    const negE = [{ day: 'e', element: 'hot', have: 60, revisits: [{ pos: '9,9', collected: false }] }];
    assert.equal(r.confirmedDead([v('a', 30), v('c', 30)], [...positive, ...negE]).get('1,1'), 'negative potion test');
    assert.throws(() => r.optimumFor([], {}, { floor: '5,175' }), /floor must be a number/);
    assert.throws(() => r.optimumFor([], {}, { floor: -1 }), /floor must be a number/);
    for (const bad of ['', ' ', null, false, true, NaN]) assert.throws(() => r.floorOf(bad), /floor must be a number/);
    assert.deepEqual([r.floorOf(undefined), r.floorOf('5175.5')], [0, 5175.5]);
    assert.throws(() => r.parseTurns('', ['player']), /cannot name player/);
    assert.throws(() => r.parseTurns('', ['element']), /cannot name element/);
    const mixed = r.parseTurns('20261222:1:1|1|1,-1\tvein\t1,-1\t\t\t\tHell ruby:4\n20261222:1|1|1,-1\tvein\t1,-1\t\t\t\tHell ruby:4\n');
    assert.deepEqual(r.playersOf(mixed), ['(none)', '1']);
    assert.throws(() => r.joinDays(mixed, null), /several players/);
    const later = [row('d', 'skip', '5,-5', 'cold', '', { outcome: 'resistance_short' }), row('d', 'pile', '5,-5', 'cold', 'Hell ruby:50')];
    assert.deepEqual(r.candidatesFor(later, { hot: 1 }, null).missing, []);
});

test('the CLI refuses mixed players unless one is picked, and a bad floor', () => withCli((tmp, lines) => {
    const tf = path.join(tmp, 'turns.txt');
    fs.writeFileSync(tf, '20261222:1:1|1|1,-1\tvein\t1,-1\t\t\t\tHell ruby:4\n20261222:1:2|1|1,-1\tvein\t1,-1\t\t\t\tHell ruby:4\n');
    const pf = path.join(tmp, 'prices.txt');
    fs.writeFileSync(pf, 'hot\t1000\n');
    assert.deepEqual([
        r.main(['join', '--turns', tf]),
        r.main(['optimum', '--turns', tf, '--player', '2', '--prices', pf, '--floor', '100']),
        r.main(['optimum', '--turns', tf, '--player', '2', '--prices', pf, '--floor', '5,175']),
        r.main(['optimum', '--turns', tf, '--player', '2', '--prices', pf, '--floor']),
    ], [2, 0, 2, 2]);
    const out = lines.join('');
    assert.match(out, /ERR turns from several players \(1, 2\)/);
    assert.match(out, /^20261222\t1\t4000\t4000\t1\ttrue\t/m);
    assert.match(out, /ERR --floor needs a number >= 0 \(no separators\), not "5,175"/);
    assert.match(out, /ERR --floor needs a value/);
}));

test('agent review: spent shortfall, unsafe visits, failed veins', () => {
    const short = row('d', 'skip', '600,-1', 'hot', '', { outcome: 'resistance_short' });
    const spent = row('d', 'skip', '600,-1', 'hot', '', { outcome: 'confirmed_spent' });
    const took = row('d', 'pile', '1,-1', 'hot', 'Hell ruby:50');
    const o = r.optimumFor([took, short, spent], { hot: 1000 }, { floor: 0 });
    assert.deepEqual([o.candidates, o.pass], [1, true]);
    const v = (day, outcome = 'unknown') => ({ day, pos: '1,1', element: 'hot', outcome, have: 55 });
    assert.equal(r.confirmedDead([v('18'), v('19'), v('20', 'unsafe'), v('21')]).get('1,1'), 'unknown on 3 days at have >= 51');
    assert.equal(r.confirmedDead([v('18'), v('19', 'unsafe'), v('20', 'unsafe')]).size, 0);
    assert.equal(r.confirmedDead([v('18'), v('19'), v('20', 'confirmed_spent'), v('21')]).size, 0);
    const failedVein = { day: 'd', kind: 'skip', pos: '-1,-2', element: '', itemMap: {}, distance: 0 };
    assert.equal(r.rowClass(failedVein, null), 'veinskip');
    const mapped = new Map([['5,5', { poiKey: 'vein', distance: 7.07 }]]);
    assert.equal(r.rowClass({ ...failedVein, pos: '5,5', element: 'hot' }, mapped), 'veinskip');
    const j = r.joinDays([failedVein, row('d', 'skip', '600,-1', 'hot', '')], null)[0];
    assert.deepEqual([j.skips, j.veinSkips, j.pileVisits, j.outcomes], [1, 1, 1, { unknown: 1 }]);
});

test('pre-review: missed Giant Vein, exact 90%, --name=value, unknown options, join --day', () => {
    const gv = new Map([['465,-630', { poiKey: 'gembonanza', distance: 777.2 }]]);
    const missed = row('d', 'skip', '465,-630', 'hot', '', { outcome: 'resistance_short' });
    const c1 = r.candidatesFor([row('d', 'vein', '1,-1', '', 'Hell ruby:4'), missed], { hot: 10 }, gv).cands.find(c => !c.taken);
    assert.deepEqual([c1.kind, c1.gems, c1.value], ['giant', 620, 6200]);
    const withGiant = [row('d', 'pile', '465,-630', 'hot', 'Hell ruby:600'), row('d', 'vein', '1,-1', '', 'Hell ruby:4'), { ...missed, pos: '9,-9' }];
    const gv2 = new Map([...gv, ['9,-9', { poiKey: 'gembonanza', distance: 12.7 }]]);
    assert.equal(r.optimumFor(withGiant, { hot: 10 }, { floor: 0, map: gv2 }).optimum, 6240);
    assert.equal(r.optimumFor([row('d', 'vein', '1,-1', '', 'Hell emerald:18')], { stench: 405.356 }, { floor: 8107.12 }).pass, true);
    assert.equal(r.optimumFor([row('d', 'vein', '1,-1', '', 'Hell emerald:18')], { stench: 405.355 }, { floor: 8107.12 }).pass, false);
    assert.deepEqual(r.optimumFor(turns, prices, { floor: 5175, map }).belowFloorByKind, { pile: 24, vein: 115 });
    withCli((tmp, lines) => {
        const tf = path.join(tmp, 't.txt');
        fs.writeFileSync(tf, '20261221:1:1|1|1,-1\tvein\t1,-1\t\t\t\tHell ruby:4\n20261222:1:1|1|1,-1\tvein\t1,-1\t\t\t\tHell ruby:4\n');
        const pf = path.join(tmp, 'p.txt');
        fs.writeFileSync(pf, 'hot\t1000\n');
        assert.deepEqual([
            r.main(['optimum', '--turns', tf, '--prices', pf, '--floor=8000', '--day=20261222']),
            r.main(['optimum', '--turns', tf, '--prices', pf, '--flor', '8000']),
            r.main(['join', '--turns', tf, '--day', '20261221']),
            r.main(['join', '--turns', tf, '--day', 'yesterday']),
        ], [0, 2, 0, 2]);
        const out = lines.join('');
        assert.match(out, /^20261222\t1\t4000\t8000\t0\.5\tfalse\t/m);
        assert.doesNotMatch(out, /^20261221\t1\t4000\t8000/m);
        assert.match(out, /ERR unknown option --flor/);
        assert.match(out, /^20261221\t1\t/m);
        assert.doesNotMatch(out, /^20261222\t1\t0\t/m);
        assert.match(out, /ERR --day needs YYYYMMDD/);
    });
});

test('pre-review 2: chrono rows, exact 90%, --museum, dup keys, CLI file errors', () => {
    const turnRow = (n, kind, pos, el, items, extra = {}) => ({ ...row('d', kind, pos, el, items, extra), turnsPlayed: n });
    const rows = [
        turnRow(100, 'skip', '600,-1', 'hot', '', { outcome: 'confirmed_spent' }),
        turnRow(99, 'skip', '600,-1', 'hot', '', { outcome: 'resistance_short' }),
        turnRow(98, 'pile', '1,-1', 'hot', 'Hell ruby:50'),
    ];
    assert.equal(r.candidatesFor(rows, { hot: 1000 }, null).cands.length, 1);
    assert.equal(r.candidatesFor([...rows].reverse(), { hot: 1000 }, null).cands.length, 1);
    assert.equal(r.optimumFor([row('d', 'vein', '1,-1', '', 'Hell diamond:3')], { physical: 1552.4999 }, { floor: 5175 }).pass, false);
    assert.equal(r.optimumFor([row('d', 'vein', '1,-1', '', 'Hell diamond:3')], { physical: 1552.5 }, { floor: 5175 }).pass, true);
    assert.equal(r.optimumFor([row('d', 'vein', '1,-1', '', 'Hell diamond:3')], { physical: 1552.5001 }, { floor: 5175 }).pass, true);
    assert.throws(() => r.parseTurns('20261222:1:1|1|1,-1\tvein\t1,-1\t\t\t\tHell ruby:4\n20261222:1:1|1|1,-1\tvein\t1,-1\t\t\t\tHell ruby:4\n'), /duplicate turns key/);
    withCli((tmp, lines) => {
        const tf = path.join(tmp, 't.txt');
        fs.writeFileSync(tf, '20261222:1:1|1|1,-1\tvein\t1,-1\t\t\t\tHell ruby:4\n');
        const pf = path.join(tmp, 'p.txt');
        fs.writeFileSync(pf, 'hot\t1000\n');
        assert.deepEqual([
            r.main(['optimum', '--turns', tf, '--prices', pf, '--floor', '8000']),
            r.main(['optimum', '--turns', tf, '--prices', pf, '--floor', '8000', '--museum', '4000', '--day', '20261222']),
            r.main(['optimum', '--turns', tf, '--prices', path.join(tmp, 'none.txt'), '--floor', '8000']),
            r.main(['join', '--turns', tf, '--map', path.join(tmp, 'none.txt')]),
            r.main(['join', '--turns', tf, '--fields']),
        ], [0, 0, 2, 2, 2]);
        const out = lines.join('');
        assert.match(out, /^20261222\t1\t4000\t8000\t0\.5\tfalse\t/m);
        assert.match(out, /^20261222\t1\t8000\t8000\t1\ttrue\t/m);
        assert.match(out, /ERR ENOENT/);
        assert.match(out, /ERR --fields needs a value/);
    });
});

test('agent review 2: confirmedDead chrono order; missed Giant Vein poiType or map', () => {
    const mkLine = (day, turn, elemRes, outcome) =>
        `${day}:1:1|${turn}|1,1\tskip\t1,1\t\thot` + '\t'.repeat(10) + `${elemRes}` + '\t'.repeat(4) + outcome;
    const lexReset = r.parseTurns([
        mkLine('20261218', 100, 55, 'resistance_short'),
        mkLine('20261218', 99, 55, 'unknown'),
        mkLine('20261219', 10, 55, 'unknown'),
        mkLine('20261220', 10, 55, 'unknown'),
    ].join('\n'), ['outcome']);
    assert.equal(r.confirmedDead(lexReset).size, 0);

    const lexDead = r.parseTurns([
        mkLine('20261218', 100, 55, 'unknown'),
        mkLine('20261218', 99, 55, 'resistance_short'),
        mkLine('20261219', 10, 55, 'unknown'),
        mkLine('20261220', 10, 55, 'unknown'),
    ].join('\n'), ['outcome']);
    assert.equal(r.confirmedDead(lexDead).get('1,1'), 'unknown on 3 days at have >= 51');

    const taken = row('20261220', 'pile', '550,-643', 'hot', 'Hell ruby:86');
    const gvWithPoi = row('20261220', 'skip', '465,-630', 'hot', '', { outcome: 'resistance_short', poiType: 'gembonanza' });
    const oPoi = r.optimumFor([taken, gvWithPoi], { hot: 1000 }, { floor: 0 });
    assert.deepEqual([oPoi.realised, oPoi.optimum, oPoi.pass], [86000, 620000, false]);

    const gvNoPoi = row('20261220', 'skip', '465,-630', 'hot', '', { outcome: 'resistance_short' });
    const oAmb = r.optimumFor([taken, gvNoPoi], { hot: 1000 }, { floor: 0 });
    assert.equal(oAmb.pass, null);
    assert.match(oAmb.error, /cannot tell pile from Giant Vein without --map or poiType at 465,-630/);

    const conflict = r.optimumFor([taken, { ...gvNoPoi, poiType: 'trial' }], { hot: 1000 }, { floor: 0, map });
    assert.equal(conflict.pass, null);
    assert.match(conflict.error, /465,-630/);

    withCli((tmp, lines) => {
        const tf = path.join(tmp, 't.txt');
        fs.writeFileSync(tf, [
            '20261220:1:1|1|550,-643\tpile\t550,-643\t\thot\t\tHell ruby:86' + '\t'.repeat(12) + 'collected',
            '20261220:1:1|2|465,-630\tskip\t465,-630\t\thot' + '\t'.repeat(14) + 'resistance_short',
        ].join('\n') + '\n');
        const pf = path.join(tmp, 'p.txt');
        fs.writeFileSync(pf, 'hot\t1000\n');
        assert.equal(r.main(['optimum', '--turns', tf, '--fields', 'outcome', '--prices', pf, '--floor', '0']), 2);
        assert.match(lines.join(''), /cannot tell pile from Giant Vein without --map or poiType at 465,-630/);
    });
});

test('pre-review 3: vein POI conflicts, mixed-player confirmedDead, duplicate collections, historical reset, spaced items', () => {
    const taken = row('20261220', 'pile', '550,-643', 'hot', 'Hell ruby:86');
    const veinMap = new Map([['465,-630', { poiKey: 'vein', distance: 777.2 }]]);
    const gvConflict = r.optimumFor([taken, row('20261220', 'skip', '465,-630', 'hot', '', { outcome: 'resistance_short', poiType: 'gembonanza' })],
        { hot: 1000 }, { floor: 0, map: veinMap });
    assert.equal(gvConflict.pass, null);
    assert.match(gvConflict.error, /465,-630/);
    const revConflict = r.optimumFor([taken, row('20261220', 'skip', '465,-630', 'hot', '', { outcome: 'resistance_short', poiType: 'vein' })],
        { hot: 1000 }, { floor: 0, map });
    assert.equal(revConflict.pass, null);
    assert.match(revConflict.error, /465,-630/);

    const p1 = { day: '20261218', pos: '1,1', element: 'hot', outcome: 'unknown', have: 55, player: '1' };
    const p2 = { day: '20261219', pos: '1,1', element: 'hot', outcome: 'unknown', have: 55, player: '2' };
    assert.throws(() => r.confirmedDead([p1, p2]), /several players/);
    assert.throws(() => r.confirmedDead([p1], [{ day: '20261219', element: 'hot', have: 60, player: '2', revisits: [{ pos: '1,1', collected: false }] }]), /several players/);

    const dup = r.optimumFor([
        { ...row('d', 'pile', '1,-1', 'hot', 'Hell ruby:50'), turnsPlayed: 1 },
        { ...row('d', 'pile', '1,-1', 'hot', 'Hell ruby:50'), turnsPlayed: 2 },
    ], { hot: 1000 }, { floor: 0 });
    assert.equal(dup.pass, null);
    assert.match(dup.error, /duplicate collection at 1,-1/);

    const hist = r.parseTurns([
        '20261218:1:1|1|1,1\tskip\t1,1\t\thot' + '\t'.repeat(10) + '55',
        '20261219:1:1|1|1,1\tskip\t1,1\t\thot' + '\t'.repeat(10) + '55',
        '20261220:1:1|1|1,1\tpile\t1,1\t\thot\t\tHell ruby:50',
        '20261221:1:1|1|1,1\tskip\t1,1\t\thot' + '\t'.repeat(10) + '55',
    ].join('\n'));
    assert.equal(r.confirmedDead(hist).size, 0);
    assert.equal(r.confirmedDead(hist.filter(x => x.kind === 'skip')).get('1,1'), 'unknown on 3 days at have >= 51');

    assert.deepEqual(r.parseItems('Hell ruby:1, Hell diamond:3'), { 'Hell ruby': 1, 'Hell diamond': 3 });
    assert.equal(r.optimumFor([row('d', 'vein', '1,1', '', 'Hell ruby:1, Hell diamond:3')], { hot: 1000, physical: 2000 }, { floor: 0 }).realised, 7000);
});

test('pre-review 4: unmapped telemetry, empty-element pile, test turn order, join validation, stray args', () => {
    const taken = row('20261220', 'pile', '550,-643', 'hot', 'Hell ruby:86');
    const emptyElGv = row('20261220', 'skip', '465,-630', '', '', { outcome: 'resistance_short', poiType: 'gembonanza' });
    assert.equal(r.rowClass(emptyElGv, map), 'skip');
    const rec = r.optimumFor([taken, emptyElGv], { hot: 1000 }, { floor: 0, map });
    assert.deepEqual([rec.optimum, rec.pass], [620000, false]);
    const noEl = r.optimumFor([taken, emptyElGv], { hot: 1000 }, { floor: 0 });
    assert.equal(noEl.pass, null);
    assert.match(noEl.error, /no element for missed pile at 465,-630/);

    const sameNeg = [
        { day: '20261220', pos: '1,1', element: 'hot', outcome: 'resistance_short', have: 55, turnsPlayed: 11 },
        { day: '20261220', pos: '1,1', element: 'hot', outcome: 'unknown', have: 55, turnsPlayed: 12 },
    ];
    assert.equal(r.confirmedDead(sameNeg, [{ day: '20261220', turn: 10, element: 'hot', have: 60, revisits: [{ pos: '9,9', collected: false }] }]).size, 0);
    const samePos = [
        { day: '20261220', pos: '1,1', element: 'hot', outcome: 'unknown', have: 55, turnsPlayed: 12 },
        { day: '20261221', pos: '1,1', element: 'hot', outcome: 'unknown', have: 55, turnsPlayed: 10 },
        { day: '20261222', pos: '1,1', element: 'hot', outcome: 'unknown', have: 55, turnsPlayed: 10 },
    ];
    assert.equal(r.confirmedDead(samePos, [{ day: '20261220', turn: 10, element: 'hot', have: 60, revisits: [{ pos: '9,9', collected: true }] }]).get('1,1'), 'unknown on 3 days at have >= 51');

    assert.throws(() => r.joinDays([
        { ...row('20261220', 'pile', '1,-1', 'hot', 'Hell ruby:50'), turnsPlayed: 1 },
        { ...row('20261220', 'pile', '1,-1', 'hot', 'Hell ruby:50'), turnsPlayed: 2 },
    ], null), /duplicate collection at 1,-1/);
    assert.throws(() => r.joinDays([row('20261220', 'pile', '465,-630', 'hot', 'Hell ruby:50', { poiType: 'trial' })], map), /conflicting POI metadata at 465,-630/);

    withCli((tmp, lines) => {
        const tf = path.join(tmp, 't.txt');
        fs.writeFileSync(tf, [
            '20261220:1:1|1|550,-643\tpile\t550,-643\t\thot\t\tHell ruby:86' + '\t'.repeat(12) + 'collected',
            '20261220:1:1|2|465,-630\tskip\t465,-630\t\thot' + '\t'.repeat(9) + 'gembonanza' + '\t'.repeat(5) + 'resistance_short',
        ].join('\n') + '\n');
        const pf = path.join(tmp, 'p.txt');
        fs.writeFileSync(pf, 'hot\t1000\n');
        assert.deepEqual([
            r.main(['optimum', '--turns', tf, '--prices', pf, '--floor', '0']),
            r.main(['optimum', '--turns', tf, '--fields', 'outcom', '--prices', pf, '--floor', '0']),
            r.main(['optimum', '--turns', tf, '--fields', 'outcome', '--prices', pf, '-floor', '8000']),
        ], [2, 2, 2]);
        const msg = lines.join('');
        assert.match(msg, /appended telemetry present without --fields naming outcome/);
        assert.match(msg, /unexpected argument -floor/);
    });
});

test('agent review 3: bare resistance_short, swapped/dup --fields, join/dead telemetry guard, mixed test order', () => {
    const taken = row('20261220', 'pile', '550,-643', 'hot', 'Hell ruby:86');
    const bare = row('20261220', 'skip', '465,-630', '', '', { outcome: 'resistance_short' });
    assert.equal(r.rowClass(bare, null), 'skip');
    const ob = r.optimumFor([taken, bare], { hot: 1000 }, { floor: 0 });
    assert.equal(ob.pass, null);
    assert.match(ob.error, /no element for missed pile at 465,-630/);
    assert.match(ob.error, /465,-630/);

    const extLine = '20261220:1:1|1|465,-630\tskip\t465,-630\t\thot' + '\t'.repeat(14) + 'resistance_short\t51\n';
    assert.throws(() => r.parseTurns(extLine, ['need', 'outcome']), /invalid outcome "51"/);
    assert.throws(() => r.parseTurns(extLine, ['outcome', 'outcome']), /duplicate name outcome/);
    const unmapped = r.parseTurns(extLine);
    assert.throws(() => r.joinDays(unmapped, null), /appended telemetry present/);
    assert.throws(() => r.confirmedDead(unmapped), /appended telemetry present/);

    const visits = [
        { day: '20261220', pos: '1,1', element: 'hot', outcome: 'unknown', have: 55, turnsPlayed: 12 },
        { day: '20261221', pos: '1,1', element: 'hot', outcome: 'unknown', have: 55, turnsPlayed: 10 },
        { day: '20261222', pos: '1,1', element: 'hot', outcome: 'unknown', have: 55, turnsPlayed: 10 },
    ];
    const tTimed = { day: '20261220', turn: 10, element: 'hot', have: 60, revisits: [{ pos: '9,9', collected: true }] };
    const tDate = { day: '20261220', element: 'hot', have: 60, revisits: [{ pos: '9,9', collected: true }] };
    assert.equal(r.confirmedDead(visits, [tTimed, tDate]).size, 0);
    assert.equal(r.confirmedDead(visits, [tDate, tTimed]).size, 0);

    // Misordered --fields with blank mapped outcome and outcome value in another column is rejected
    const blankMap = '20261220:1:1|1|465,-630\tskip\t465,-630\t\thot' + '\t'.repeat(14) + 'resistance_short\t\t51\n';
    assert.throws(() => r.parseTurns(blankMap, ['task', 'outcome', 'need']), /ambiguous --fields mapping/);

    // Explicit pile outcome contradicting vein metadata from either map or poiType independently
    const veinMap = new Map([['465,-630', { poiKey: 'vein', distance: 777.2 }]]);
    const shortNoPoi = row('20261220', 'skip', '465,-630', 'hot', '', { outcome: 'resistance_short' });
    assert.equal(r.optimumFor([taken, shortNoPoi], { hot: 1000 }, { floor: 0, map: veinMap }).pass, null);
    assert.throws(() => r.joinDays([shortNoPoi], veinMap), /conflicting POI metadata/);
    const shortVeinPoi = row('20261220', 'skip', '465,-630', 'hot', '', { outcome: 'resistance_short', poiType: 'vein' });
    assert.equal(r.optimumFor([taken, shortVeinPoi], { hot: 1000 }, { floor: 0 }).pass, null);
    assert.throws(() => r.joinDays([shortVeinPoi], null), /conflicting POI metadata/);

    // Missed ordinary pile with blank element recovers element from map poiTitle
    const stenchPile = row('20261220', 'skip', '498,377', '', '', { outcome: 'resistance_short' });
    const os = r.optimumFor([row('20261220', 'vein', '1,-1', '', 'Hell ruby:1'), stenchPile], { hot: 100, stench: 1000 }, { floor: 0, map });
    assert.equal(os.optimum, 90000);
    assert.equal(os.pass, false);

    withCli((tmp, lines) => {
        const tf = path.join(tmp, 't.txt');
        fs.writeFileSync(tf, '20261220:1:1|1|1,-1\tvein\t1,-1\t\t\t\tHell ruby:4\n');
        const empty = path.join(tmp, 'empty.txt');
        fs.writeFileSync(empty, '\n');
        const bad = path.join(tmp, 'bad.txt');
        fs.writeFileSync(bad, 'not a turns line\n');
        assert.deepEqual([
            r.main(['join', '--turns', tf, '--day', '20261299']),
            r.main(['join', '--turns', tf, '--player', '999']),
            r.main(['join', '--turns', empty]),
            r.main(['join', '--turns', bad]),
        ], [2, 2, 2, 2]);
        const msg = lines.join('');
        assert.match(msg, /ERR no turns for day 20261299/);
        assert.match(msg, /ERR no turns for player 999/);
        assert.match(msg, /ERR turns file has no rows/);
        assert.match(msg, /ERR malformed turns line/);
    });

    // Same-turn negative potion test tie: conservative unless seq-ordered or explicitly retested
    const vSame = { day: '20261220', pos: '2,2', element: 'hot', outcome: 'unknown', have: 55, turnsPlayed: 10 };
    const negSame = { day: '20261220', turn: 10, element: 'hot', have: 60, revisits: [{ pos: '9,9', collected: false }] };
    assert.equal(r.confirmedDead([vSame], [negSame]).size, 0);
    assert.equal(r.confirmedDead([vSame], [{ ...negSame, revisits: [{ pos: '2,2', collected: false }] }]).get('2,2'), 'negative potion test');
    assert.equal(r.confirmedDead([{ ...vSame, seq: 1 }], [{ ...negSame, seq: 2 }]).get('2,2'), 'negative potion test');
    assert.equal(r.confirmedDead([{ ...vSame, seq: 3 }], [{ ...negSame, seq: 2 }]).size, 0);

    // Malformed gem entry rejected; symmetric vein-vs-pile POI conflict rejected
    assert.throws(() => r.parseItems('Hell diamond'), /malformed item entry/);
    assert.throws(() => r.parseTurns('20261220:1:1|1|1,-1\tvein\t1,-1\t\t\t\tHell diamond\n'), /malformed item entry/);
    const veinOnPile = row('20261220', 'vein', '498,377', '', 'Hell emerald:4');
    assert.equal(r.optimumFor([veinOnPile], { stench: 1000 }, { floor: 0, map }).pass, null);
    assert.throws(() => r.joinDays([veinOnPile], map), /conflicting POI metadata/);

    // Parsed string seq ordering for both negative and positive same-turn tests
    const seqRows = r.parseTurns([
        '20261220:1:1|10|2,2\tskip\t2,2\t\thot' + '\t'.repeat(10) + '55' + '\t'.repeat(4) + 'unknown\t1',
        '20261221:1:1|10|2,2\tskip\t2,2\t\thot' + '\t'.repeat(10) + '55' + '\t'.repeat(4) + 'unknown\t1',
        '20261222:1:1|10|2,2\tskip\t2,2\t\thot' + '\t'.repeat(10) + '55' + '\t'.repeat(4) + 'unknown\t1',
    ].join('\n'), ['outcome', 'seq']);
    assert.equal(r.confirmedDead([seqRows[0]], [{ ...negSame, seq: '2' }]).get('2,2'), 'negative potion test');
    assert.equal(r.confirmedDead([seqRows[0]], [{ ...negSame, seq: '0' }]).size, 0);
    const posSame = { day: '20261220', turn: 10, element: 'hot', have: 60, revisits: [{ pos: '9,9', collected: true }] };
    assert.equal(r.confirmedDead(seqRows, [{ ...posSame, seq: '0' }]).get('2,2'), 'unknown on 3 days at have >= 51');
    assert.equal(r.confirmedDead(seqRows, [{ ...posSame, seq: '2' }]).size, 0);

    // Contradictory kind/outcome rejected by joinDays, optimumFor and confirmedDead; explicit pile keeps pile class
    const badPair = row('20261220', 'pile', '550,-643', 'hot', 'Hell ruby:86', { outcome: 'resistance_short' });
    assert.equal(r.optimumFor([badPair], { hot: 1000 }, { floor: 0 }).pass, null);
    assert.throws(() => r.joinDays([badPair], null), /conflicting kind\/outcome/);
    assert.throws(() => r.confirmedDead([badPair]), /conflicting kind\/outcome/);
    assert.equal(r.rowClass(row('20261220', 'pile', '498,377', 'stench', 'Hell emerald:150'), map), 'pile');

    // Truncated turns line, pile title vs room element precedence, >4-decimal precision guard
    assert.throws(() => r.parseTurns('20261220:1:1|1|1,-1\tvein\t1,-1\t\t\t\tHell ruby:4\n20261220:1:1|2|-1,-2\n'), /malformed turns line/);
    const roomVsPile = new Map([['498,377', { poiKey: 'trial', poiTitle: 'Pile of Stench Gems', element: 'sleaze', distance: 624.61 }]]);
    const oTitle = r.optimumFor([row('20261220', 'vein', '1,-1', '', 'Hell ruby:1'),
        row('20261220', 'skip', '498,377', '', '', { outcome: 'resistance_short' })],
        { hot: 100, sleaze: 100, stench: 1000 }, { floor: 0, map: roomVsPile });
    assert.deepEqual([oTitle.optimum, oTitle.pass], [90000, false]);
    assert.throws(() => r.optimumFor([row('d', 'vein', '1,-1', '', 'Hell diamond:3')], { physical: 1552.49999 }, { floor: 5175 }), /exceeds 4 decimal places/);

    // Truncated collection after kind, revisit missing boolean collected, large decimal museum amount
    assert.throws(() => r.parseTurns('20261220:1:1|1|1,-1\tvein\n'), /incomplete collection row/);
    assert.equal(r.optimumFor([row('d', 'pile', '1,-1', 'hot', 'Hell ruby:86'), row('d', 'vein', '2,-2', '', '')], { hot: 647.5 }, { floor: 5175 }).pass, null);
    assert.equal(r.confirmedDead([vSame], [{ ...negSame, turn: 11, revisits: [{ pos: '9,9' }] }]).size, 0);
    assert.equal(r.optimumFor([row('d', 'vein', '1,-1', '', 'Hell ruby:1')], { hot: 100 }, { floor: 0, museumValue: '1500000.11' }).realised, 1500100);

    // UTF-8 BOM stripped in turns/map/prices; bad epoch rejected; equal-seq tie falls back to revisits
    const bomRows = r.parseTurns('\uFEFF20261220:1:1|1|465,-630\tskip\t465,-630\t\thot' + '\t'.repeat(14) + 'resistance_short\n', ['outcome']);
    assert.equal(bomRows[0].day, '20261220');
    assert.equal(r.parseMap('\uFEFF465,-630\t\t\t\t777.2\thot\t\t\tgembonanza\n').get('465,-630').poiKey, 'gembonanza');
    assert.equal(r.parsePrices('\uFEFFhot\t1000\n').hot, 1000);
    assert.throws(() => r.parseTurns('bad-epoch|1|1,-1\tvein\t1,-1\t\t\t\tHell ruby:4\n'), /malformed turns line/);
    assert.equal(r.confirmedDead([{ ...vSame, seq: 2 }], [{ ...negSame, seq: 2 }]).size, 0);
    assert.equal(r.confirmedDead([{ ...vSame, seq: 2 }], [{ ...negSame, seq: 2, revisits: [{ pos: '2,2', collected: false }] }]).get('2,2'), 'negative potion test');

    // Conflicting/invalid pos in turns; mixed-seq same-turn positive tests are order-independent
    assert.throws(() => r.parseTurns('20261220:1:1|1|600,-1\tskip\t1,1\t\thot\n'), /conflicting pos/);
    assert.throws(() => r.parseTurns('20261220:1:1|1|bad\tskip\tbad\t\thot\n'), /invalid coordinates/);
    const pSeq0 = { ...posSame, seq: '0' };
    assert.equal(r.confirmedDead(seqRows, [pSeq0, posSame]).size, 0);
    assert.equal(r.confirmedDead(seqRows, [posSame, pSeq0]).size, 0);

    // Blank price field rejected; --json does not swallow following positional args
    assert.throws(() => r.parsePrices('cold\t\t20261220\n'), /invalid price for cold/);
    withCli((tmp, lines) => {
        const tf = path.join(tmp, 't.txt');
        fs.writeFileSync(tf, '20261220:1:1|1|1,-1\tvein\t1,-1\t\t\t\tHell ruby:4\n');
        const pf = path.join(tmp, 'p.txt');
        fs.writeFileSync(pf, 'hot\t1000\ncold\t\t20261220\n');
        assert.equal(r.main(['optimum', '--turns', tf, '--prices', pf, '--floor', '0']), 2);
        fs.writeFileSync(pf, 'hot\t1000\n');
        assert.equal(r.main(['optimum', '--turns', tf, '--prices', pf, '--json', '-floor=5175']), 2);
        assert.match(lines.join(''), /ERR invalid price for cold/);
        assert.match(lines.join(''), /ERR unexpected argument -floor=5175/);
    });

    // confirmedDead recovers element across visits/map, leaves blank/conflicting unresolved, rejects vein POI conflict
    const blankLast = [
        { day: 'a', pos: '1,1', element: 'hot', outcome: 'unknown', have: 55 },
        { day: 'b', pos: '1,1', element: 'hot', outcome: 'unknown', have: 55 },
        { day: 'c', pos: '1,1', element: '', outcome: 'unknown', have: 55 },
    ];
    assert.equal(r.confirmedDead(blankLast, [{ day: 'b', element: 'hot', have: 60, revisits: [{ pos: '2,2', collected: true }] }]).size, 0);
    assert.equal(r.confirmedDead(blankLast.map(x => ({ ...x, element: '' }))).size, 0);
    // a vein with nothing to mine (skip, poiType vein, outcome unknown: what smmDCLMine writes) is no pile visit (#431)
    assert.equal(r.confirmedDead(['a', 'b', 'c'].map(d => row(d, 'skip', '1,1', 'hot', '', { outcome: 'unknown', poiType: 'vein', have: 55 }))).size, 0);
    assert.throws(() => r.confirmedDead([row('a', 'skip', '1,1', 'hot', '', { outcome: 'resistance_short', poiType: 'vein', have: 55 })]), /conflicting POI metadata/);

    // Paid fight makes optimum unjudged while freekill does not; map-vs-visit element conflict stays unresolved
    const p6k = row('d', 'pile', '1,-1', 'hot', 'Hell ruby:6');
    const oFight = r.optimumFor([p6k, row('d', 'fight', '2,-2', 'hot', '')], { hot: 1000 }, { floor: 5175 });
    assert.deepEqual([oFight.turns, oFight.pass], [2, null]);
    assert.match(oFight.error, /paid fight/);
    assert.equal(r.optimumFor([p6k, row('d', 'freekill', '2,-2', 'hot', '')], { hot: 1000 }, { floor: 5175 }).pass, true);
    const badMapEl = [{ day: 'a', pos: '498,377', element: 'hot', outcome: 'unknown', have: 55 }];
    assert.equal(r.confirmedDead(badMapEl, [{ day: 'a', element: 'hot', have: 60, revisits: [{ pos: '9,9', collected: false }] }], [], map).size, 0);

    // distanceFor prefers map/coord precision over truncated turn distance; joinDays counts paid fights not freekills
    const sap = row('20261220', 'pile', '1,-1', 'cold', 'Hell sapphire:68');
    const truncStench = row('20261220', 'skip', '498,377', 'stench', '', { outcome: 'resistance_short', distance: 624 });
    const oDist = r.optimumFor([sap, truncStench], prices, { floor: 0, map });
    assert.equal(oDist.pass, false);
    const jf = r.joinDays([p6k, row('d', 'fight', '2,-2', 'hot', ''), row('d', 'freekill', '3,-3', 'hot', '')], null)[0];
    assert.deepEqual([jf.turns, jf.fights], [2, 1]);
});

// ---------------------------------------------------------------------------
// #431 and #433: the rows the labyrinth writes since 22 Dec 2026.
// smm-replay-writer-turns.txt is map_to_file output of SmmDCLTurn rows in the
// writers' shapes; tests/ash/smmDailyCrimboPilesTest.ash rebuilds it from the
// record and compares, so the columns here are the run's real columns.

const WRITER_FIELDS = ['need', 'yieldHalf', 'outcome', 'tool', 'seenAge'];
const writerText = read('smm-replay-writer-turns.txt');
const writerFile = path.join(DIR, 'smm-replay-writer-turns.txt');

test('#431: a failed vein, a second visit in one turn and a dead marker replay', () => withCli((tmp, lines) => {
    for (const line of writerText.split(/\r?\n/).filter(Boolean)) assert.equal(line.split('\t').length, 23, 'the key and the 22 SmmDCLTurn fields');
    const rows = r.parseTurns(writerText, WRITER_FIELDS);
    const byKey = new Map(rows.map(x => [x.key, x]));
    const retry = byKey.get('20261222:1:1|102|50,60|2');
    assert.deepEqual([retry.kind, retry.pos, retry.visit, retry.outcome], ['pile', '50,60', 2, 'collected']);
    assert.equal(byKey.get('20261222:1:1|102|50,60').visit, 1);
    const dead = byKey.get('20261222:1:1|104|70,80|dead');
    assert.deepEqual([dead.kind, dead.pos, dead.outcome, dead.itemMap, dead.items], ['dead', '70,80', 'dead', {}, '3 days unknown at 51+ resistance']);
    const noVein = byKey.get('20261222:1:1|103|30,40');
    assert.deepEqual([noVein.kind, noVein.poiType, noVein.outcome, r.rowClass(noVein, null), r.poiConflict(noVein, null)], ['skip', 'vein', 'unknown', 'veinskip', false]);

    const [d] = r.joinDays(rows, null);
    assert.deepEqual([d.day, d.turns, d.piles, d.skips, d.veinSkips, d.dead, d.pileVisits, d.giant.gems, d.veins.count, d.veins.gems],
        ['20261222', 5, 3, 2, 1, 1, 6, 700, 1, 4]);
    assert.deepEqual(d.outcomes, { unknown: 1, collected: 4, resistance_short: 1 });

    assert.equal(r.main(['join', '--turns', writerFile, '--fields', WRITER_FIELDS.join(',')]), 0);
    const pf = path.join(tmp, 'p.txt');
    fs.writeFileSync(pf, 'physical\t1570\nhot\t1360\ncold\t500\nstench\t500\nspooky\t500\nsleaze\t500\n');
    assert.equal(r.main(['optimum', '--turns', writerFile, '--fields', WRITER_FIELDS.join(','), '--prices', pf, '--floor', '5175']), 0);
    // without --fields the telemetry columns are refused, never guessed
    assert.equal(r.main(['join', '--turns', writerFile]), 2);
    const out = lines.join('');
    assert.match(out, /^20261222\t5\t3\t248\t248\t1\tyes\t2\t700\t1\t4\t4\tcollected:4,resistance_short:1,unknown:1\t1$/m);
    assert.match(out, /ERR appended telemetry present without --fields naming outcome/);
}));

test('#431: key suffixes and vein skips fail closed', () => {
    const line = (key, kind, pos, poiType, outcome, items = '') =>
        [key, kind, pos, '', 'hot', '', items, '0', 'none', '0', '1', '1', '1.0', poiType, '55', '', '0.0', '0.0', '0', '1.0', outcome].join('\t') + '\n';
    const parse = text => r.parseTurns(text, WRITER_FIELDS);
    // a suffix belongs to its row kind, starts at 2, and never hides a different position
    assert.throws(() => parse(line('20261222:1:1|5|1,1|dead', 'skip', '1,1', 'pile', 'unknown')), /key suffix "\|dead" on a skip row/);
    assert.throws(() => parse(line('20261222:1:1|5|1,1|2', 'dead', '1,1', '', 'dead')), /key suffix "\|2" on a dead row/);
    assert.throws(() => parse(line('20261222:1:1|5|1,1|1', 'skip', '1,1', 'pile', 'unknown')), /conflicting pos "1,1" vs key "1,1\|1"/);
    assert.throws(() => parse(line('20261222:1:1|5|1,1|2', 'skip', '2,2', 'pile', 'unknown')), /conflicting pos "2,2" vs key "1,1"/);
    assert.throws(() => parse(line('20261222:1:1|5|1,1', 'skip', '1,1', 'pile', 'dead')), /invalid outcome "dead"/);
    assert.equal(parse(line('20261222:1:1|5|1,1', 'dead', '1,1', '', 'dead', 'negative potion test'))[0].pos, '1,1');
    assert.throws(() => parse(line('20261222:1:1|5|1,1', 'dead', '1,1', '', 'collected')), /a dead marker carries outcome "collected"/);
    assert.equal(parse(line('20261222:1:1|5|1,1', 'dead', '1,1', '', ''))[0].kind, 'dead');
    // only the row's own poiType with no definite pile outcome makes a vein skip
    const veinMap = r.parseMap('1,1\t1\t1\t1\t1.41\thot\tabc\tThe Abc\tvein\tA Gem Vein\n');
    const pileMap = r.parseMap('1,1\t1\t1\t1\t1.41\thot\tabc\tThe Abc\ttrial\tA Pile of Hot Gems\n');
    const skip = (poiType, outcome) => row('20261222', 'skip', '1,1', 'hot', '', { poiType, outcome });
    assert.equal(r.joinDays([skip('vein', 'unknown')], veinMap)[0].veinSkips, 1);
    assert.equal(r.joinDays([skip('vein', '')], null)[0].veinSkips, 1);
    assert.throws(() => r.joinDays([skip('vein', 'unknown')], pileMap), /conflicting POI metadata/);
    assert.throws(() => r.joinDays([skip('vein', 'resistance_short')], null), /conflicting POI metadata/);
    assert.throws(() => r.joinDays([skip('', 'unknown')], veinMap), /conflicting POI metadata/);
    // ten visits of one position in a turn: the file sorts |10 before |2, the replay does not
    const many = parse(line('20261222:1:1|5|1,1|10', 'skip', '1,1', 'pile', 'resistance_short') + line('20261222:1:1|5|1,1|2', 'skip', '1,1', 'pile', 'confirmed_spent'));
    assert.deepEqual(r.candidatesFor(many, { hot: 1000 }, null).cands.map(c => [c.pos, c.outcome]), [['1,1', 'resistance_short']]);
    // a dead marker is not one of the three days of unknowns
    const days = ['a', 'b'].map(d => row(d, 'skip', '1,1', 'hot', '', { outcome: 'unknown', poiType: 'pile', have: 55 }));
    assert.equal(r.confirmedDead([...days, row('c', 'dead', '1,1', 'hot', '', { outcome: 'dead', have: 55 })]).size, 0);
});

test('plan v5 5.2: the 23 Dec post-pile day replays its P&L line and Acceptance 4', () => {
    // smm-replay-postpile-*.txt (#393): the turns rows keep the columns the join reads
    // (distance, poiType, elemRes, need, yieldHalf, outcome). The 23 Dec close-of-day
    // P&L said: 623 turns (183 piles, 1 Giant Vein, 439 veins), 1 zero-turn pile visit;
    // piles 12970 of 12949 gems (100%); Giant Vein 800; veins 1759 (4.0 a vein).
    const ppTurns = r.parseTurns(read('smm-replay-postpile-turns.txt'), ['need', 'yieldHalf', 'outcome']);
    const ppMap = r.parseMap(read('smm-replay-postpile-map.txt'));
    assert.deepEqual([...new Set(ppTurns.map(t => t.day))], ['20261223']);
    for (const t of ppTurns) assert.match(t.epoch, /^20261223:1:1$/);
    const [d] = r.joinDays(ppTurns, ppMap);
    assert.deepEqual([d.turns, d.piles, d.pileGems, d.pileModel, d.pileModelFromRow, d.pileWithin10, d.skips, d.giant.gems, d.veins.count, d.veins.gems],
        [623, 183, 12970, 12949, 183, true, 1, 800, 439, 1759]);
    assert.equal(d.staleUnder10, true, '1 zero-turn visit: under the Acceptance 3 limit');
    // the one resistance_short visit (the raw page in smm-replay-pages.txt) offered 2 x 51
    const short = ppTurns.filter(t => t.outcome === 'resistance_short');
    assert.deepEqual(short.map(t => [t.pos, r.pileOfferFor(t, ppMap)]), [['255,550', 102]]);
    // Acceptance 4 at the day's P(e) (the golden's "pp pe" lines) and floor 5,175: the
    // optimum keeps the 183 piles and the Giant Vein and leaves the 439 veins under the floor.
    const pe = {};
    for (const g of golden) if (g[0] === 'pp' && g[1] === 'pe') pe[g[2]] = Number(g[3]);
    assert.equal(Object.keys(pe).length, 6);
    const o = r.optimumFor(ppTurns, pe, { floor: 5175, map: ppMap });
    assert.deepEqual([o.turns, o.realised, o.optimum, o.optimumLabTurns, o.belowFloor, o.ratio, o.pass],
        [623, 7401173, 7882787, 184, 439, 0.94, true]);
});

test('#433: piles are judged by what the run modelled, not by distance alone', () => {
    const rows = r.parseTurns(writerText, WRITER_FIELDS);
    const listed = rows.find(x => x.pos === '55,-30');
    // a listed pile 62.65 from the middle: the distance model says 7 gems, the list said 2 x 30
    assert.equal(r.pileGems(listed.pos, r.distanceOf(listed.pos)), 7);
    assert.deepEqual([r.gemsOf(listed), r.pileModelFor(listed, null)], [60, 60]);
    const [d] = r.joinDays(rows, null);
    assert.deepEqual([d.pileGems, d.pileModel, d.pileModelFromRow, d.pileWithin10], [248, 248, 3, true]);
    // rows from before the telemetry columns keep the distance model the run had then
    const old = row('20261220', 'pile', '880,0', 'hot', 'Hell ruby:101');
    assert.deepEqual([r.pileModelFor(old, null), r.joinDays([old], null)[0].pileModelFromRow], [101, 0]);
    assert.equal(r.pileModelFor({ ...old, yieldHalf: '' }, null), 101);
    assert.equal(r.pileModelFor({ ...old, yieldHalf: '0.0' }, null), 101);
    // veins: kSmmDCSVeinGems is 4, and a row's own yieldHalf wins
    assert.equal(r.VEIN_GEMS_ASSUMED, 4);
    assert.equal(d.veins.modelAssumed, 4);
    assert.equal(r.joinDays([row('20261220', 'vein', '1,-1', 'hot', 'Hell ruby:4')], null)[0].veins.modelAssumed, 4);
    assert.equal(r.joinDays([row('20261222', 'vein', '1,-1', 'hot', 'Hell ruby:4', { yieldHalf: '2.5' })], null)[0].veins.modelAssumed, 5);
    // a pile left for want of resistance was worth exactly twice what its page asked for
    const short = row('20261222', 'skip', '600,-1', 'hot', '', { outcome: 'resistance_short', poiType: 'pile', need: '51', yieldHalf: '34.5' });
    assert.deepEqual([r.pileOfferFor(short, null), r.pileOfferFor({ ...short, need: '0' }, null), r.pileOfferFor({ ...short, need: '0', yieldHalf: '' }, null)], [102, 69, 69]);
    assert.equal(r.candidatesFor([short], { hot: 1000 }, null).cands[0].gems, 102);
});

test('#433: the CLI refuses inputs that prove nothing', () => withCli((tmp, lines) => {
    const fields = ['--fields', WRITER_FIELDS.join(',')];
    const empty = path.join(tmp, 'empty.txt');
    fs.writeFileSync(empty, '');
    const json = path.join(tmp, 'map.json');
    fs.writeFileSync(json, JSON.stringify({ rows: { 1: [1, 2, 3] } }));
    const goodMap = path.join(tmp, 'map.txt');
    fs.writeFileSync(goodMap, '55,-30\t1\t55\t-30\t62.65\tstench\tabc\tThe Abc\ttrial\tA Pile of Stench Gems\n');
    const pf = path.join(tmp, 'p.txt');
    fs.writeFileSync(pf, 'physical\t1570\nhot\t1360\ncold\t500\nstench\t500\nspooky\t500\nsleaze\t500\n');
    assert.deepEqual([
        r.main(['join', '--turns', writerFile, ...fields, '--map', empty]),
        r.main(['join', '--turns', writerFile, ...fields, '--map', json]),
        r.main(['join', '--turns', writerFile, ...fields, '--map', goodMap]),
        r.main(['optimum', '--turns', writerFile, ...fields, '--prices', pf, '--map', empty, '--floor', '5175']),
        r.main(['optimum', '--turns', writerFile, ...fields, '--prices', pf]),
        r.main(['optimum', '--turns', writerFile, ...fields, '--prices', pf, '--floor', '0']),
    ], [2, 2, 0, 2, 2, 0]);
    const out = lines.join('');
    assert.equal(out.split('has no map rows').length - 1, 3);
    assert.match(out, /ERR optimum needs --floor/);
}));

test('#431 pre-review: same-turn visits sort transitively; confirmedDead checks rows before dropping vein skips', () => {
    // pos 1,1 keyed |10 and |2 in one turn with another position between them
    const t = (pos, visit) => row('20261222', 'skip', pos, 'hot', '', { turnsPlayed: 5, visit, outcome: 'resistance_short' });
    const order = r.chrono([t('1,1', 10), t('2,2', 1), t('1,1', 2)]).map(x => x.pos + '|' + x.visit);
    assert.ok(order.indexOf('1,1|2') < order.indexOf('1,1|10'), order.join(' '));
    assert.deepEqual(r.chrono([t('1,1', 10), t('2,2', 1), t('1,1', 2)]).map(x => x.visit), [1, 2, 10]);
    // a vein skip at a position the map calls a pile fails closed, as joinDays does
    const veinSkipOnPile = row('20261220', 'skip', '498,377', '', '', { outcome: 'unknown', poiType: 'vein', have: 55 });
    assert.throws(() => r.joinDays([veinSkipOnPile], map), /conflicting POI metadata/);
    assert.throws(() => r.confirmedDead([veinSkipOnPile], [], [], map), /conflicting POI metadata/);
    // --fields cannot name visit, which the key suffix fills
    assert.throws(() => r.parseTurns('', ['visit']), /--fields cannot name visit/);
});
