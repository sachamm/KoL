'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const replay = require('../tools/crimbo-replay.cjs');

// Synthetic KoLmafia map_to_file shapes. No private identifiers or captures.
const epoch = '20261227:1:1';
test('#750: the ASH writer preserves three free wins at the same turn and position', () => {
    const wire = require('./fixtures/crimbo-replay/ash-writer-v1.json');
    const rows = replay.parseTurns(wire.turns.join('\n'), replay.WRITER_FIELDS);
    const linked = replay.attachActions(rows, wire.actions.join('\n'));
    const [result] = replay.joinDays(linked);
    const { roomReport } = require('../tools/crimbo-shadow.cjs');
    const free = roomReport(linked, '20261227', false, true);
    assert.deepEqual([free.observed, free.missingMetadata, free.scored], [3, 3, 0]);
    assert.equal(roomReport(linked, '20261227', false, false).missingMetadata, 0);
    const e = result.evidence;
    assert.deepEqual([e.matched, e.observedTurns, e.freeWins, e.freeDiamonds], [3, 0, 3, 1]);
});

function fixture() {
    const turns = [], actions = [];
    let turn = 0;
    function visit(kind, pos, spent, items = '', outcome = 'collected', options = {}) {
        const before = turn;
        turn += spent;
        const key = [epoch, turn, pos].join('|') + (options.suffix || '');
        const fields = [kind, pos, '', 'physical', '', items, 0, 'none', 0, 100, 100,
            '0.0', options.poi || '', 50, options.banisher || '', '0.0', '0.0', 0, '0.0', outcome, '', ''];
        turns.push([key, ...fields].join('\t'));
        actions.push([epoch + '|' + (actions.length + 1), 1, 'complete', key, 'crimbo.labyrinth', options.banisher ? 'fight' : kind,
            pos, before, 600 - before, spent, options.adv ?? spent, '', 0, 0, options.price ?? 1000,
            'model', 0, 4500, ...fields].join('\t'));
    }
    function join(selected = actions) {
        const rows = replay.parseTurns(turns.join('\n'), replay.WRITER_FIELDS);
        return replay.joinDays(replay.attachActions(rows, selected.join('\n')))[0];
    }
    return { turns, actions, visit, join };
}

test('#750: December 27 scale, paid and free diamonds, same-turn collision suffixes', () => {
    const f = fixture();
    for (let i = 1; i <= 346; i++) f.visit('pile', i + ',1', 1, 'Hell ruby:' + (i <= 169 ? 72 : 70));
    f.visit('pile', '-1,1', 1, 'Hell diamond:300', 'collected', { poi: 'gembonanza' });
    for (let i = 1; i <= 142; i++) f.visit('vein', i + ',2', 1, 'Hell diamond:' + (i <= 82 ? 5 : 4));
    for (let i = 1; i <= 9; i++) f.visit('skip', i + ',3', 0, '', 'resistance_short');
    for (let i = 1; i <= 6; i++) f.visit('tub', i + ',4', 0, '', 'unknown');
    assert.equal(f.turns.length, 504);
    f.visit('freekill', '1,5', 0);
    f.visit('freekill', '1,5', 0, 'Hell diamond:1', 'collected', { suffix: '|2' });
    f.visit('freekill', '1,5', 0, '', 'collected', { suffix: '|3' });
    const d = f.join();
    assert.deepEqual([d.turns, d.fights, d.pileGems, d.giant.gems, d.veins.gems, d.veins.modelAssumed],
        [489, 0, 24558, 300, 650, 568]);
    assert.deepEqual([d.evidence.matched, d.evidence.paidDiamonds, d.evidence.freeDiamonds,
        d.evidence.freeWins, d.evidence.unknownOutcomes, d.pileWithin10], [507, 950, 1, 3, 6, null]);
    assert.deepEqual(f.join([...f.actions].reverse()), d);
});

test('#750: setup, failed banish, free win on normal path, and adventure gains', () => {
    const f = fixture();
    f.visit('tub', '1,1', 1);
    f.visit('banish', '2,1', 0, '', 'banished');
    f.visit('fight', '2,1', 1, 'Hell diamond:1', 'collected', { adv: -1 });
    f.visit('fight', '2,1', 0, 'Hell diamond:1', 'collected', { suffix: '|2' });
    f.visit('failed', '3,1', 1, '', 'failed', { price: -1, banisher: 'Snokebomb' });
    const d = f.join();
    assert.deepEqual([d.turns, d.fights, d.evidence.setupTurns, d.evidence.banishes, d.evidence.failed,
        d.evidence.freeWins, d.evidence.adventuresSpent, d.evidence.missingCosts], [3, 1, 1, 1, 1, 1, 1, 1]);
    const partial = f.join(f.actions.slice(1));
    assert.equal(partial.evidence.unobserved, 1);
    assert.equal(partial.staleUnder10, null);
});

test('#766: a free-kill room that spends a turn is a paid victory, refunded adventure or not', () => {
    for (const [spent, adv, freeWins, fights, freeDiamonds] of [[0, 0, 1, 0, 1], [1, 0, 0, 1, 0], [1, 1, 0, 1, 0]]) {
        const f = fixture();
        f.visit('freekill', '-578,-593', spent, 'Hell diamond:1', 'collected', { adv });
        const d = f.join();
        assert.deepEqual([d.turns, d.fights, d.evidence.freeWins, d.evidence.freeDiamonds, d.evidence.paidDiamonds, d.evidence.adventuresSpent],
            [spent, fights, freeWins, freeDiamonds, 1 - freeDiamonds, adv], spent + ' turns, ' + adv + ' adventures');
    }
});

test('#750: incomplete, corrupt and conflicting actions never establish a comparison', () => {
    const f = fixture();
    f.visit('vein', '1,2', 1, 'Hell diamond:4');
    const [row] = f.actions;
    for (const state of ['intent', 'result']) assert.throws(() => f.join([row.replace('complete', state)]), /unresolved/);
    assert.throws(() => f.join([row, row]), /duplicate action/);
    assert.throws(() => f.join([row, row.replace('|1\t1\tcomplete', '|2\t1\tcomplete')]), /two actions/);
    assert.throws(() => f.join([row.replace('diamond:4', 'diamond:5')]), /unmatched/);
    assert.throws(() => f.join([row.replace('|1|1,2', '|1|1,2|2')]), /unmatched/);
    assert.throws(() => f.join([row.slice(0, -1)]), /malformed/);
    assert.throws(() => f.join([row.replace('\t600\t1', '\t600\t-1')]), /malformed/);
    assert.throws(() => f.join([]), /no matching/);
});

test('#750: only days before the verified first action train as legacy history', t => {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'crimbo-training-'));
    t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
    const turns = path.join(dir, 'turns.txt'), actions = path.join(dir, 'actions.txt');
    const f = fixture();
    f.visit('vein', '1,1', 1, 'Hell diamond:4');
    const prior = Array.from({ length: 30 }, (_, i) =>
        f.turns[0].replace('20261227', '20261226').replaceAll('1,1', (i + 1) + ',2'));
    fs.writeFileSync(turns, [...prior, ...f.turns].join('\n'));
    fs.writeFileSync(actions, f.actions[0]);
    const { report } = require('../tools/crimbo-shadow.cjs');
    const args = { day: '20261227', turns };
    assert.equal(report(args).veins[0].training, 30);
    assert.deepEqual(report({ ...args, actions }).veins, report(args).veins);
    fs.writeFileSync(actions, f.actions[0].replace(epoch + '|1', epoch + '|2'));
    assert.equal(report({ ...args, actions }).veins[0].training, 0);
    for (const outcome of ['confirmed_spent', 'resistance_short']) {
        const bad = fixture();
        bad.visit('fight', '1,1', 0, '', outcome);
        assert.throws(() => bad.join(), /combat outcome/);
    }
});

test('#750: day selection preserves a gap at rollover without rejecting a standalone extract', () => {
    const f = fixture();
    f.visit('fight', '1,2', 1);
    const past = f.actions[0].replaceAll('20261227', '20261226').replace('20261226:1:1|1', '20261226:1:1|10');
    const now = f.actions[0].replace(epoch + '|1', epoch + '|12');
    const text = [past, now].join('\n');
    const parse = lines => replay.parseTurns(lines.join('\n'), replay.WRITER_FIELDS);
    const all = replay.attachActions(parse([f.turns[0].replace('20261227', '20261226'), ...f.turns]), text);
    const filtered = input => replay.joinDays(replay.attachActions(parse(f.turns), input, { day: '20261227' }))[0];
    assert.equal(filtered(text).staleUnder10, null);
    assert.deepEqual(filtered(text), replay.joinDays(all)[1]);
    assert.equal(filtered(now).staleUnder10, true);
});

test('#750: a later header exposes a missing final visit without leaking future drops', t => {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'crimbo-boundary-'));
    t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
    const turns = path.join(dir, 'turns.txt'), actions = path.join(dir, 'actions.txt');
    const quotes = path.join(dir, 'quotes.json');
    const day = '20261227';
    fs.writeFileSync(quotes, JSON.stringify({ day, fresh: true, bestVein: 6500, bestPile: 5000, marginalGarbo: 4500,
        rooms: [{ pos: '10,1', safe: true, executable: true, ordinary: 1000, gemPrice: 500, gemLetters: 0, heal: 0, banishCost: 0 }] }));
    const f = fixture();
    for (let n = 1; n <= 10; n++) f.visit('fight', n + ',1', 1);
    const tomorrow = line => line.replaceAll(day, '20261228');
    const next = fixture();
    next.visit('fight', '11,1', 1, 'Crimbonium pickaxe:1');
    const all = [...f.turns, tomorrow(next.turns[0])].join('\n');
    fs.writeFileSync(turns, all);
    const sample = seq => {
        const line = tomorrow(next.actions[0]).replace('20261228:1:1|1', '20261228:1:1|' + seq);
        const wire = [...f.actions, line].join('\n');
        fs.writeFileSync(actions, wire);
        const rows = replay.parseTurns(all, replay.WRITER_FIELDS);
        const [full] = replay.joinDays(replay.attachActions(rows, wire));
        const result = require('../tools/crimbo-shadow.cjs').report({ day, turns, actions, quotes,
            'pickaxe-price': '1500000', 'drops-at-start': '0' });
        assert.equal(result.holdoutEvidence.matched, 10);
        assert.equal(result.holdoutEvidence.sequenceGap, full.evidence.sequenceGap);
        return [result.holdoutEvidence.contiguous, result.decision.rooms[0].withPity];
    };
    assert.deepEqual(sample(11), [true, 6000]);
    assert.deepEqual(sample(12), [false, null]);
});

test('#750: actions CLI joins only the requested day, shadow updates a verified combat baseline', t => {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'crimbo-actions-'));
    t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
    const f = fixture();
    f.visit('freekill', '2,1', 0, 'Crimbonium pickaxe:1');
    const turns = path.join(dir, 'turns.txt');
    const actions = path.join(dir, 'actions.txt');
    fs.writeFileSync(turns, f.turns.join('\n'));
    fs.writeFileSync(actions, f.actions.join('\n') + '\n20261228:1:1|2\t1\tintent');
    const args = ['--turns', turns, '--actions', actions, '--day', '20261227'];
    const run = (script, ...flags) => spawnSync(process.execPath, [require.resolve('../tools/' + script), ...flags], { encoding: 'utf8' });
    const result = run('crimbo-replay.cjs', 'join', ...args);
    assert.equal(result.status, 0, result.stderr);
    assert.equal(JSON.parse(result.stdout)[0].evidence.freeWins, 1);
    const rejected = run('crimbo-replay.cjs', 'optimum', ...args, '--floor', '4500');
    assert.equal(rejected.status, 2);
    assert.match(rejected.stderr, /--actions requires join/);
    assert.throws(() => require('../tools/crimbo-shadow.cjs').report({ turns, day: '20261227', actions: '' }), /file for --actions/);
    const quotes = path.join(dir, 'quotes.json');
    fs.writeFileSync(quotes, JSON.stringify({ day: '20261227', fresh: true, bestVein: 6500, bestPile: 5000, marginalGarbo: 4500,
        rooms: [{ pos: '10,1', safe: true, executable: true, ordinary: 1000, gemPrice: 500, gemLetters: 0, heal: 0, banishCost: 0 }] }));
    const shadow = run('crimbo-shadow.cjs', ...args, '--quotes', quotes, '--pickaxe-price', '1600000', '--drops-at-start', '0');
    assert.equal(shadow.status, 0, shadow.stderr);
    assert.equal(JSON.parse(shadow.stdout).decision.rooms[0].withPity, 6000); // 1000 + 1.6M / (300 + 20)
    f.visit('fight', '2,2', 1, 'Crimbonium pickaxe:1');
    f.visit('fight', '2,3', 1);
    fs.writeFileSync(turns, [f.turns[0], f.turns[2]].join('\n'));
    fs.writeFileSync(actions, [f.actions[0], f.actions[2]].join('\n'));
    const [partial] = JSON.parse(run('crimbo-replay.cjs', 'join', ...args).stdout);
    assert.deepEqual([partial.evidence.sequenceGap, partial.staleUnder10, partial.pileWithin10], [true, null, null]);
    const gap = run('crimbo-shadow.cjs', ...args, '--quotes', quotes, '--pickaxe-price', '1600000', '--drops-at-start', '0');
    assert.equal(gap.status, 0, gap.stderr);
    const report = JSON.parse(gap.stdout);
    assert.equal(report.holdoutEvidence.contiguous, false);
    assert.equal(report.decision.rooms[0].withPity, null);
});
