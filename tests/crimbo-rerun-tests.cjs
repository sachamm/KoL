'use strict';
// Offline tests for tools/crimbo-rerun-check.cjs (#393, council plan 5.4c).
// Run: node --test tests/crimbo-rerun-tests.cjs

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const c = require('../tools/crimbo-rerun-check.cjs');

const E = '20261222:1:1';
let seq = 0;
// One journal line: seq epoch at task event turns adventures meat mp note.
function line(task, event, turns, meat, note = '', epoch = E) {
    seq += 1;
    return [seq, epoch, '12:00:00', task, event, turns, 100, meat, 50, note].join('\t');
}

test('#750: same-stock reprice requires a fresh matching quote in this pass', () => {
    const quote = 'gem ask Hell diamond: ask 1868, searched 1869 (depth 200), 200-unit tier 1869, 2000-unit tier 1870, cached 1725 (0 days old), fifth unit after 1725, day average 1637, lot 650 at 1869';
    const action = 'repriced 650 Hell diamond in shop to 1868';
    function check(notes, before = []) {
        seq = 0;
        const store = (event, note) => line('crimbo.store', event, 10, 500, note);
        const pass = ns => [store('BEGIN'), ...ns.map(n => store('NOTE', n)), store('END')];
        const reprices = [];
        const findings = c.rerunFindings(c.parseJournal([...pass(before), ...pass(notes)].join('\n')), reprices);
        return [findings.map(f => f.kind), reprices.map(r => r.note)];
    }
    assert.deepEqual(check([quote, action]), [[], [action]]);
    assert.deepEqual(check([action], [quote]), [['list'], []]);
    assert.deepEqual(check([quote, action, quote, action]), [['list'], [action]]);
    assert.deepEqual(check([quote, action, 'listed 1 Hell diamond at 1868']), [['list'], [action]]);
    for (const invalid of [
        quote.replace('650', '649'), quote.replace('ask 1868', 'ask 1867'),
        quote.replace('depth 200', 'depth 2000'), quote.replace('tier 1869', 'tier 1922'),
        quote.replace('at 1869', 'at 1000000'), quote.replace('at 1869', 'at 1868'),
        quote.replace('1637', '4000'), quote + '; nothing listed or repriced: blocked',
        quote.replace('diamond', 'sapphire'),
    ]) assert.deepEqual(check([invalid, action]), [['list'], []], invalid);
});

function day() {
    seq = 0;
    return [
        line('crimbo.store', 'BEGIN', 1000, 5000000, 'on'),
        line('crimbo.store', 'NOTE', 1000, 5000000, 'listed 3 smoldering fireball at 9500'),
        line('crimbo.store', 'END', 1000, 5000000, 'turns 0, Meat +0'),
        line('crimbo.labyrinth', 'BEGIN', 1000, 5000000, 'on'),
        line('crimbo.labyrinth', 'NOTE', 1000, 5000000, 'took the hot gem pile at 1,-1 (distance 1): Hell ruby:2'),
        line('crimbo.labyrinth', 'END', 1400, 5010000, 'turns 400'),
        // new gems since: a planned second store run, not a rerun
        line('crimbo.store', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.store', 'NOTE', 1400, 5010000, 'listed 5532 Hell ruby at 1150'),
        line('crimbo.store', 'END', 1400, 5010000, 'turns 0, Meat +0'),
        // the second pass, no turn played: a true rerun
        line('crimbo.store', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.store', 'NOTE', 1400, 5010000, 'did not list/reprice absent turkey at 122: 122 is under half the mall price'),
        line('crimbo.store', 'END', 1400, 5010000, 'turns 0, Meat +0'),
        line('crimbo.shop.close', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.shop.close', 'NOTE', 1400, 5010000, 'made 1 snow devil for arbitrage from 100 spare Hell sapphire'),
        line('crimbo.shop.close', 'END', 1400, 5010000, 'turns 0, Meat +0'),
        line('crimbo.shop.close', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.shop.close', 'END', 1400, 5010000, 'turns 0, Meat +0'),
        line('garbo', 'BEGIN', 1400, 5010000, 'on'),
        line('garbo', 'NOTE', 1400, 5010000, 'bought 1 one-day ticket'),
        line('garbo', 'END', 1400, 5010000, 'turns 0'),
    ];
}

test('a planned second run after new stock is not judged; a clean rerun is', () => {
    const lines = c.parseJournal(day().join('\n'));
    assert.equal(lines.length, 20);
    assert.deepEqual(c.rerunFindings(lines), []);
    const e = c.rerunEpochs(lines).get(E);
    assert.deepEqual(e.judged, ['crimbo.store run 3', 'crimbo.shop.close run 2']);
    assert.deepEqual(e.unjudged, ['crimbo.store run 2: 400 turns played since the run before it']);
});

test('a rerun that lists, crafts, spends or loses Meat is reported', () => {
    const base = day();
    seq = base.length;
    const lines = c.parseJournal([
        ...base,
        // run 4 lists what crimbo.shop.close made since run 3 (new stock); run 5 reruns it
        line('crimbo.store', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.store', 'NOTE', 1400, 5010000, 'listed 1 snow devil at 50000'),
        line('crimbo.store', 'END', 1400, 5010000),
        line('crimbo.store', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.store', 'NOTE', 1400, 5010000, 'repriced 4014 Hell hematite in shop to 2000'),
        line('crimbo.store', 'END', 1400, 5010000),
        line('crimbo.shop.close', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.shop.close', 'NOTE', 1400, 5010000, 'made 2 bottle of Lacryma Diaboli from 10 Hell emerald'),
        line('crimbo.shop.close', 'END', 1400, 5010000),
        line('crimbo.vapor', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.vapor', 'END', 1400, 5010000),
        line('crimbo.vapor', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.vapor', 'NOTE', 1400, 4987000, 'used chicken vapor (mall): 5 adventures'),
        line('crimbo.vapor', 'END', 1400, 4987000),
        line('crimbo.grimoires', 'BEGIN', 1400, 4987000, 'on'),
        line('crimbo.grimoires', 'END', 1400, 4987000),
        line('crimbo.grimoires', 'BEGIN', 1400, 4987000, 'on'),
        line('crimbo.grimoires', 'END', 1400, 4980000),
    ].join('\n'));
    const got = c.rerunFindings(lines).map(f => [f.task, f.run, f.kind]);
    assert.deepEqual(got, [
        ['crimbo.store', 5, 'list'],
        ['crimbo.shop.close', 3, 'craft'],
        ['crimbo.vapor', 2, 'spend'],
        ['crimbo.vapor', 2, 'spend'], // the Meat drop too
        ['crimbo.grimoires', 2, 'spend'],
    ]);
    assert.match(c.rerunFindings(lines).find(f => f.task === 'crimbo.grimoires').note, /Meat 4987000 -> 4980000 \(-7000\)/);
});

test('an interrupted run and another epoch are not judged; journals merge by epoch and seq', () => {
    seq = 0;
    const a = [
        line('crimbo.shop.close', 'BEGIN', 10, 100, 'on'),
        line('crimbo.shop.close', 'NOTE', 10, 100, 'made 1 snow devil for Museum from 100 spare Hell sapphire'),
        // no END: the session died
        line('crimbo.shop.close', 'BEGIN', 10, 100, 'on'),
        line('crimbo.shop.close', 'NOTE', 10, 100, 'made 1 snow devil for Museum from 100 spare Hell sapphire'),
        line('crimbo.shop.close', 'END', 10, 100),
    ];
    seq = 0;
    const b = [line('crimbo.shop.close', 'BEGIN', 10, 100, 'on', '20261223:1:1'), line('crimbo.shop.close', 'END', 10, 100, '', '20261223:1:1')];
    const lines = c.mergeJournals([a.join('\n'), a.join('\n'), b.join('\r\n')]);
    assert.equal(lines.length, 7, 'the live journal repeats its archive: one line per epoch and seq');
    assert.deepEqual(c.rerunFindings(lines), []);
    assert.deepEqual(c.rerunEpochs(lines).get(E).unjudged, ['crimbo.shop.close run 2: the run before it did not end']);
    assert.equal(c.rerunEpochs(lines).has('20261223:1:1'), false);
});

test('the CLI exits 1 on findings, 0 when clean, 2 on usage', () => {
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'crimbo-rerun-'));
    const out = [];
    const write = process.stdout.write;
    const err = process.stderr.write;
    try {
        const clean = path.join(tmp, 'clean.txt');
        fs.writeFileSync(clean, day().join('\n') + '\n');
        const bad = path.join(tmp, 'bad.txt');
        const base = day();
        seq = base.length;
        fs.writeFileSync(bad, [...base, line('crimbo.store', 'BEGIN', 1400, 5010000), line('crimbo.store', 'END', 1400, 5010000),
            line('crimbo.store', 'BEGIN', 1400, 5010000), line('crimbo.store', 'NOTE', 1400, 5010000, 'listed 1 x at 1'),
            line('crimbo.store', 'END', 1400, 5010000)].join('\n'));
        const junk = path.join(tmp, 'junk.txt');
        fs.writeFileSync(junk, 'not a journal\n');
        const empty = path.join(tmp, 'empty.txt');
        fs.writeFileSync(empty, '\n');
        process.stdout.write = s => { out.push(String(s)); return true; };
        process.stderr.write = s => { out.push('ERR ' + String(s)); return true; };
        const rc = [c.main([clean]), c.main([bad]), c.main([]), c.main([path.join(tmp, 'missing.txt')]), c.main([junk]), c.main([empty])];
        process.stdout.write = write;
        process.stderr.write = err;
        assert.deepEqual(rc, [0, 1, 2, 2, 2, 2]);
        const text = out.join('');
        assert.match(text, /20261222:1:1: 2 rerun\(s\) judged \(crimbo\.store run 3, crimbo\.shop\.close run 2\)/);
        assert.match(text, /not a rerun: crimbo\.store run 2: 400 turns played since the run before it/);
        assert.match(text, /ok: the reruns spent, listed and crafted nothing/);
        assert.match(text, /20261222:1:1\tcrimbo\.store\trun 5\tlist\t\d+\tlisted 1 x at 1/);
        assert.match(text, /ERR line 1 is not a journal line/);
        assert.match(text, /ERR journal 1 has no journal lines/);
        assert.match(text, /ERR usage:/);
    } finally {
        process.stdout.write = write;
        process.stderr.write = err;
        fs.rmSync(tmp, { recursive: true, force: true });
    }
});

test('review: new stock at the same turn count, an incomplete rerun, a malformed line', () => {
    const base = day();
    seq = base.length;
    const lines = c.parseJournal([
        ...base,
        line('crimbo.store', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.store', 'END', 1400, 5010000),
        line('crimbo.shop.close', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.shop.close', 'NOTE', 1400, 5010000, 'made 2 bottle of Lacryma Diaboli from 10 Hell emerald'),
        line('crimbo.shop.close', 'END', 1400, 5010000),
        line('crimbo.store', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.store', 'NOTE', 1400, 5010000, 'listed 2 bottle of Lacryma Diaboli at 29997'),
        line('crimbo.store', 'END', 1400, 5010000),
        line('crimbo.store', 'BEGIN', 1400, 5010000, 'on'), // the session died
    ].join('\n'));
    const e = c.rerunEpochs(lines).get(E);
    assert.ok(e.unjudged.some(u => /^crimbo\.store run 5: new stock since the run before it \(crimbo\.shop\.close: made 2 bottle/.test(u)), e.unjudged.join(' | '));
    assert.deepEqual(c.rerunFindings(lines).map(f => [f.task, f.run, f.kind]), [
        ['crimbo.shop.close', 3, 'craft'],
        ['crimbo.store', 6, 'incomplete'],
    ]);
    assert.throws(() => c.parseJournal('1\t' + E + '\t12:00:00\tcrimbo.store\tEND\t1\t2\tlots\t4\tnote'), /line 1 is not a journal line/);
});

test('review 2: an unrelated craft exempts only the store; conflicting journals are refused', () => {
    seq = 0;
    const lines = c.parseJournal([
        line('crimbo.vapor', 'BEGIN', 10, 1000, 'on'),
        line('crimbo.vapor', 'END', 10, 1000),
        line('crimbo.shop.close', 'BEGIN', 10, 1000, 'on'),
        line('crimbo.shop.close', 'NOTE', 10, 1000, 'made 1 snow devil for Museum from 100 spare Hell sapphire'),
        line('crimbo.shop.close', 'END', 10, 1000),
        line('crimbo.vapor', 'BEGIN', 10, 1000, 'on'),
        line('crimbo.vapor', 'NOTE', 10, 900, 'used chicken vapor (mall): 5 adventures'),
        line('crimbo.vapor', 'END', 10, 900),
    ].join('\n'));
    assert.deepEqual(c.rerunFindings(lines).map(f => [f.task, f.run, f.kind]), [['crimbo.vapor', 2, 'spend'], ['crimbo.vapor', 2, 'spend']]);

    seq = 0;
    const a = [line('crimbo.store', 'BEGIN', 10, 1000, 'on'), line('crimbo.store', 'NOTE', 10, 1000, 'listed 1 x at 1')].join('\n');
    seq = 0;
    const b = [line('crimbo.store', 'BEGIN', 10, 1000, 'on'), line('crimbo.store', 'END', 10, 1000)].join('\n');
    assert.throws(() => c.mergeJournals([a, b]), /conflicting journal lines for 20261222:1:1\|2/);
    assert.throws(() => c.mergeJournals([b, a]), /conflicting journal lines/);
    assert.equal(c.mergeJournals([a, a]).length, 2, 'identical copies merge');
});

test('agent review: only the shop makes store stock; a NOTE without text and an empty file are errors', () => {
    const base = day();
    seq = base.length;
    const lines = c.parseJournal([
        ...base,
        line('crimbo.store', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.store', 'END', 1400, 5010000),
        line('diet', 'NOTE', 1400, 5010000, 'made 1 fortune cookie'),
        line('crimbo.store', 'BEGIN', 1400, 5010000, 'on'),
        line('crimbo.store', 'NOTE', 1400, 5010000, 'listed 1 Hell ruby at 1150'),
        line('crimbo.store', 'END', 1400, 5009900),
    ].join('\n'));
    assert.deepEqual(c.rerunFindings(lines).filter(f => f.task === 'crimbo.store').map(f => [f.run, f.kind]), [[5, 'list'], [5, 'spend']]);

    seq = 0;
    assert.throws(() => c.parseJournal(line('crimbo.store', 'NOTE', 1, 1, '')), /not a journal line/);
    seq = 0;
    const good = [line('crimbo.store', 'BEGIN', 1, 1, 'on'), line('crimbo.store', 'END', 1, 1)].join('\n');
    assert.throws(() => c.mergeJournals([good, '\n']), /journal 2 has no journal lines/);
});

test('pre-review 2: a Museum craft is no store stock; an unknown event is an error', () => {
    seq = 0;
    const lines = c.parseJournal([
        line('crimbo.store', 'BEGIN', 10, 1000, 'on'),
        line('crimbo.store', 'END', 10, 1000),
        line('crimbo.shop.close', 'BEGIN', 10, 1000, 'on'),
        line('crimbo.shop.close', 'NOTE', 10, 1000, 'made 1 snow devil for Museum from 100 spare Hell sapphire'),
        line('crimbo.shop.close', 'END', 10, 1000),
        line('crimbo.store', 'BEGIN', 10, 1000, 'on'),
        line('crimbo.store', 'NOTE', 10, 1000, 'repriced 4014 Hell hematite in shop to 2000'),
        line('crimbo.store', 'END', 10, 1000),
    ].join('\n'));
    assert.deepEqual(c.rerunFindings(lines).map(f => [f.task, f.run, f.kind]), [['crimbo.store', 2, 'list']]);
    seq = 0;
    assert.throws(() => c.parseJournal(line('crimbo.store', 'NOTE ', 1, 1, 'listed 1 x at 1')), /not a journal line/);
});

test('agent review 2: RETRY checkpoints, Pass 2 after intervening turns, personal shackle craft, unknown CLI flags', () => {
    // Pass 1 (early tasks -> garbo/labyrinth turns -> close tasks -> garbo.final turns)
    // followed by Pass 2 reruns: intervening turns must not exempt non-store tasks,
    // and RETRY checkpoints from smmdaily retry must parse cleanly.
    seq = 0;
    const pass1And2 = c.parseJournal([
        line('diet', 'RETRY', 1000, 5000000, 'retry requested; engine-v1 0|false|false|0|'),
        line('crimbo.grimoires', 'BEGIN', 1000, 5000000, 'on'),
        line('crimbo.grimoires', 'END', 1000, 5000000),
        line('crimbo.vapor', 'BEGIN', 1000, 5000000, 'on'),
        line('crimbo.vapor', 'NOTE', 1000, 5000000, 'used chicken vapor (owned): 5 adventures'),
        line('crimbo.vapor', 'END', 1000, 5000000),
        line('crimbo.shop.early', 'BEGIN', 1000, 5000000, 'on'),
        line('crimbo.shop.early', 'END', 1000, 5000000),
        line('garbo', 'BEGIN', 1000, 5000000, 'on'),
        line('garbo', 'END', 1050, 5200000),
        line('crimbo.labyrinth', 'BEGIN', 1050, 5200000, 'on'),
        line('crimbo.labyrinth', 'END', 1400, 5210000),
        line('crimbo.shop.close', 'BEGIN', 1400, 5210000, 'on'),
        line('crimbo.shop.close', 'NOTE', 1400, 5210000, 'made 1 snow devil for arbitrage from 100 spare Hell sapphire'),
        line('crimbo.shop.close', 'END', 1400, 5210000),
        line('crimbo.store', 'BEGIN', 1400, 5210000, 'on'),
        line('crimbo.store', 'NOTE', 1400, 5210000, 'listed 1 snow devil at 50000'),
        line('crimbo.store', 'END', 1400, 5210000),
        line('garbo.final', 'BEGIN', 1400, 5210000, 'on'),
        line('garbo.final', 'END', 1453, 5300000),
        // Pass 2 at turn 1453: every once-a-day Crimbo task must still be audited
        line('crimbo.grimoires', 'BEGIN', 1453, 5300000, 'on'),
        line('crimbo.grimoires', 'NOTE', 1453, 5300000, 'read Grimoire of Wrath: learned Wrath Enthusiast'),
        line('crimbo.grimoires', 'END', 1453, 5300000),
        line('crimbo.vapor', 'BEGIN', 1453, 5300000, 'on'),
        line('crimbo.vapor', 'NOTE', 1453, 5290000, 'used chicken vapor (mall): 5 adventures'),
        line('crimbo.vapor', 'END', 1453, 5290000),
        line('crimbo.shop.early', 'BEGIN', 1453, 5290000, 'on'),
        line('crimbo.shop.early', 'NOTE', 1453, 5290000, 'crafted familiar shackle from 100 spare Hell diamonds'),
        line('crimbo.shop.early', 'END', 1453, 5290000),
        line('crimbo.shop.close', 'BEGIN', 1453, 5290000, 'on'),
        line('crimbo.shop.close', 'NOTE', 1453, 5290000, 'made 2 bottle of Lacryma Diaboli from 10 Hell emerald'),
        line('crimbo.shop.close', 'END', 1453, 5290000),
        // crimbo.store after garbo.final's 53 turns is still unjudged; a third run at 1453 is judged
        line('crimbo.store', 'BEGIN', 1453, 5290000, 'on'),
        line('crimbo.store', 'NOTE', 1453, 5290000, 'listed 2 bottle of Lacryma Diaboli at 29997'),
        line('crimbo.store', 'END', 1453, 5290000),
        line('crimbo.store', 'BEGIN', 1453, 5290000, 'on'),
        line('crimbo.store', 'END', 1453, 5290000),
    ].join('\n'));
    assert.deepEqual(c.rerunFindings(pass1And2).map(f => [f.task, f.run, f.kind]), [
        ['crimbo.grimoires', 2, 'spend'],
        ['crimbo.vapor', 2, 'spend'],
        ['crimbo.vapor', 2, 'spend'],
        ['crimbo.shop.early', 2, 'craft'],
        ['crimbo.shop.close', 2, 'craft'],
    ]);
    const ep = c.rerunEpochs(pass1And2).get(E);
    assert.deepEqual(ep.unjudged, ['crimbo.store run 2: 53 turns played since the run before it']);

    // Personal familiar shackle craft in crimbo.shop.early does not exempt a subsequent crimbo.store rerun.
    seq = 0;
    const shackle = c.parseJournal([
        line('crimbo.store', 'BEGIN', 10, 1000, 'on'),
        line('crimbo.store', 'END', 10, 1000),
        line('crimbo.shop.early', 'BEGIN', 10, 1000, 'on'),
        line('crimbo.shop.early', 'NOTE', 10, 1000, 'crafted familiar shackle from 100 spare Hell diamonds'),
        line('crimbo.shop.early', 'END', 10, 1000),
        line('crimbo.store', 'BEGIN', 10, 1000, 'on'),
        line('crimbo.store', 'NOTE', 10, 1000, 'listed 1 Hell ruby at 1000'),
        line('crimbo.store', 'END', 10, 1000),
    ].join('\n'));
    assert.deepEqual(c.rerunFindings(shackle).map(f => [f.task, f.run, f.kind]), [['crimbo.store', 2, 'list']]);

    // Unknown CLI flags exit with code 2.
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'crimbo-rerun-'));
    const errs = [];
    const errW = process.stderr.write;
    try {
        const jf = path.join(tmp, 'j.txt');
        fs.writeFileSync(jf, day().join('\n') + '\n');
        process.stderr.write = s => { errs.push(String(s)); return true; };
        const rc = c.main([jf, '--bogus']);
        process.stderr.write = errW;
        assert.equal(rc, 2);
        assert.match(errs.join(''), /unknown option --bogus/);
    } finally {
        process.stderr.write = errW;
        fs.rmSync(tmp, { recursive: true, force: true });
    }
});

test('pre-review: orphaned Crimbo records and sequence gaps fail as incomplete evidence', () => {
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'crimbo-rerun-'));
    const out = [];
    const write = process.stdout.write;
    const err = process.stderr.write;
    try {
        // Case 1: lost BEGIN for crimbo.store run 2, leaving orphaned NOTE listed + END
        seq = 0;
        const orphanFile = path.join(tmp, 'orphan.txt');
        const l1 = line('crimbo.store', 'BEGIN', 100, 1000, 'on');
        const l2 = line('crimbo.store', 'END', 100, 1000);
        seq += 1; // dropped BEGIN at seq 3
        const l4 = line('crimbo.store', 'NOTE', 100, 1000, 'listed 1 Hell ruby at 1000');
        const l5 = line('crimbo.store', 'END', 100, 1000);
        fs.writeFileSync(orphanFile, [l1, l2, l4, l5].join('\n') + '\n');

        // Case 2: missing action line (seq gap) between a judged rerun's BEGIN and END
        seq = 0;
        const gapFile = path.join(tmp, 'gap.txt');
        const g1 = line('crimbo.shop.close', 'BEGIN', 100, 1000, 'on');
        const g2 = line('crimbo.shop.close', 'END', 100, 1000);
        const g3 = line('crimbo.shop.close', 'BEGIN', 100, 1000, 'on');
        seq += 1; // dropped NOTE at seq 4
        const g5 = line('crimbo.shop.close', 'END', 100, 1000);
        fs.writeFileSync(gapFile, [g1, g2, g3, g5].join('\n') + '\n');

        // Case 3: legitimate deferred rubies retry NOTE logged inside crimbo.labyrinth is not orphaned
        seq = 0;
        const deferredFile = path.join(tmp, 'deferred.txt');
        fs.writeFileSync(deferredFile, [
            line('crimbo.vapor', 'BEGIN', 100, 1000, 'on'),
            line('crimbo.vapor', 'END', 100, 1000),
            line('crimbo.labyrinth', 'BEGIN', 100, 1000, 'on'),
            line('crimbo.vapor', 'NOTE', 120, 1000, 'deferred rubies retry used chicken vapor: +5 adventures'),
            line('crimbo.labyrinth', 'END', 150, 1000),
        ].join('\n') + '\n');

        process.stdout.write = s => { out.push(String(s)); return true; };
        process.stderr.write = s => { out.push('ERR ' + String(s)); return true; };
        const rc = [c.main([orphanFile]), c.main([gapFile]), c.main([deferredFile])];
        process.stdout.write = write;
        process.stderr.write = err;
        assert.deepEqual(rc, [1, 1, 0]);
        const text = out.join('');
        assert.match(text, /missing journal seq 3 before seq 4/);
        assert.match(text, /orphaned NOTE with no open BEGIN: listed 1 Hell ruby at 1000/);
        assert.match(text, /orphaned END with no open BEGIN/);
        assert.match(text, /missing journal seq 4 before seq 5/);
        assert.doesNotMatch(text, /ok: the reruns spent, listed and crafted nothing/);
    } finally {
        process.stdout.write = write;
        process.stderr.write = err;
        fs.rmSync(tmp, { recursive: true, force: true });
    }
});

test('pre-review 2: deferred vapor in a second labyrinth run and whitespace-padded action notes are caught', () => {
    // A second crimbo.labyrinth run that consumes deferred vapor (unchanged Meat) must be flagged.
    seq = 0;
    const labRerun = c.parseJournal([
        line('crimbo.vapor', 'BEGIN', 100, 1000, 'on'),
        line('crimbo.vapor', 'END', 100, 1000),
        line('crimbo.labyrinth', 'BEGIN', 100, 1000, 'on'),
        line('crimbo.labyrinth', 'END', 150, 1000),
        line('crimbo.labyrinth', 'BEGIN', 150, 1000, 'on'),
        line('crimbo.vapor', 'NOTE', 150, 1000, 'deferred rubies retry used chicken vapor: +5 adventures'),
        line('crimbo.labyrinth', 'END', 155, 1000),
    ].join('\n'));
    assert.deepEqual(c.rerunFindings(labRerun).map(f => [f.task, f.run, f.kind]), [['crimbo.labyrinth', 2, 'spend']]);

    // Leading spaces or an extra tab before an action verb must still be classified.
    seq = 0;
    const padded = c.parseJournal([
        line('crimbo.store', 'BEGIN', 100, 1000, 'on'),
        line('crimbo.store', 'END', 100, 1000),
        line('crimbo.store', 'BEGIN', 100, 1000, 'on'),
        line('crimbo.store', 'NOTE', 100, 1000, '  listed 1 Hell ruby at 1000'),
        line('crimbo.store', 'NOTE', 100, 1000, '\trepriced 2 Hell ruby in shop to 999'),
        line('crimbo.store', 'END', 100, 1000),
    ].join('\n'));
    assert.deepEqual(c.rerunFindings(padded).map(f => [f.task, f.run, f.kind]), [
        ['crimbo.store', 2, 'list'],
        ['crimbo.store', 2, 'list'],
    ]);
});

test('#393: labyrinth progress NOTEs logged from inside other tasks are not missing evidence', () => {
    // The shapes of the 23 Dec journal: ask.crimbo reads the shared pile list,
    // the labyrinth's END is followed by its day-order NOTE, and garbo.final's
    // vein pass logs its turns under crimbo.labyrinth.
    seq = 0;
    const real = c.parseJournal([
        line('ask.crimbo', 'BEGIN', 100, 1000, 'on'),
        line('crimbo.labyrinth', 'NOTE', 100, 1000, 'shared pile list: 2311 piles'),
        line('ask.crimbo', 'END', 100, 1000),
        line('crimbo.labyrinth', 'BEGIN', 100, 1000, 'on'),
        line('crimbo.labyrinth', 'NOTE', 120, 1000, 'took the hot gem pile at 482,450 (distance 662): Hell ruby:102'),
        line('crimbo.labyrinth', 'END', 544, 9000, 'turns 444, Meat +7903'),
        line('crimbo.labyrinth', 'NOTE', 544, 9000, 'Crimbo day order: now running champagne, science, nep'),
        line('garbo.final', 'BEGIN', 544, 9000, 'on'),
        line('crimbo.labyrinth', 'NOTE', 545, 9000, 'took the hot gem pile at 348,30 (distance 349): Hell ruby:60'),
        line('crimbo.labyrinth', 'NOTE', 546, 9000, 'mined the vein at -139,-168: Hell diamond:3'),
        line('garbo.final', 'END', 723, 9000, 'turns 179'),
    ].join('\n'));
    assert.deepEqual(c.rerunFindings(real), []);
    // An orphaned action NOTE is still missing evidence wherever it is logged.
    seq = 0;
    const action = c.parseJournal([
        line('garbo.final', 'BEGIN', 100, 1000, 'on'),
        line('crimbo.store', 'NOTE', 100, 1000, 'listed 1 Hell ruby at 1000'),
        line('crimbo.vapor', 'NOTE', 100, 1000, 'used 1 chicken vapor'),
        line('garbo.final', 'END', 100, 1000),
    ].join('\n'));
    assert.deepEqual(c.rerunFindings(action).map(f => [f.task, f.kind]), [['crimbo.store', 'incomplete'], ['crimbo.vapor', 'incomplete']]);
});
