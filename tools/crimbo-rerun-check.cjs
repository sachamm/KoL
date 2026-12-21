#!/usr/bin/env node
'use strict';
// Crimbo rerun idempotence against the journal (#393, council plan 5.4c).
//
// A Crimbo task run a second time in one epoch must spend, list and craft
// nothing. This reads smmDaily journals (smm-daily-<id>.txt and its per-epoch
// archives smm-daily-<id>-<epoch>.txt: "seq TAB epoch TAB at TAB task TAB
// event TAB turns TAB adventures TAB meat TAB mp TAB note") and, for every
// crimbo.* task that has more than one BEGIN in an epoch, reports what each
// later run did:
//   craft: "made ...", "crafted ..."
//   list:  "listed ...", "repriced ..."
//   spend: "used ... chicken vapor", "deferred rubies retry used ...",
//          "bought ...", "read ..." (a grimoire copy), or Meat on hand +
//          closet + storage lower at the run's END than at its BEGIN.
// The labyrinth's own turns ("took ...", "mined ...") are not spending in this
// sense: a second pass resumes the turns the first one left.
// A later run is judged only when it is a true rerun: the run before it
// ended, and no turn was played between that END and this BEGIN. Several
// tasks run more than once a day by design (crimbo.store lists again after
// the labyrinth and garbo.final bring new gems), and new stock is no rerun.
//
//   node tools/crimbo-rerun-check.cjs JOURNAL... [--json]
// Exit 0: no second run did anything; 1: findings; 2: usage or unreadable input.

const fs = require('node:fs');

const ACTIONS = [
    ['craft', /^(made|crafted) /],
    ['list', /^(listed|repriced) /],
    ['spend', /^(used .*chicken vapor|deferred rubies retry used|bought |read )/],
];

function parseJournal(text) {
    const lines = [];
    for (const raw of String(text).split(/\r?\n/)) {
        if (!raw.trim()) continue;
        const f = raw.split('\t');
        if (f.length < 9 || !/^\d+$/.test(f[0])) continue;
        lines.push({
            seq: Number(f[0]), epoch: f[1], at: f[2], task: f[3], event: f[4],
            turns: Number(f[5]), adventures: Number(f[6]), meat: Number(f[7]), mp: Number(f[8]),
            note: f.slice(9).join('\t'),
        });
    }
    return lines;
}

// Lines from several files (the live journal repeats its archive): one per
// epoch and seq.
function mergeJournals(texts) {
    const bySeq = new Map();
    for (const text of texts) for (const line of parseJournal(text)) bySeq.set(line.epoch + '|' + line.seq, line);
    return [...bySeq.values()].sort((a, b) => a.epoch.localeCompare(b.epoch) || a.seq - b.seq);
}

// The runs of each crimbo.* task per epoch: BEGIN to its END (or the next
// BEGIN of the same task, or the epoch's last line, for an interrupted run).
function crimboRuns(lines) {
    const runs = [];
    const open = new Map(); // epoch|task -> run
    for (const line of lines) {
        if (!/^crimbo\./.test(line.task)) continue;
        const key = line.epoch + '|' + line.task;
        if (line.event === 'BEGIN') {
            const run = { epoch: line.epoch, task: line.task, begin: line, end: null, notes: [] };
            runs.push(run);
            open.set(key, run);
            continue;
        }
        const run = open.get(key);
        if (!run) continue;
        if (line.event === 'END') { run.end = line; open.delete(key); continue; }
        run.notes.push(line);
    }
    return runs;
}

// Each later run of a Crimbo task in its epoch: judged (a true rerun) or why not.
function laterRuns(lines) {
    const out = [];
    const prev = new Map();
    for (const run of crimboRuns(lines)) {
        const key = run.epoch + '|' + run.task;
        const before = prev.get(key);
        prev.set(key, run);
        if (!before) continue;
        run.n = (before.n || 1) + 1;
        let why = '';
        if (!before.end) why = 'the run before it did not end';
        else if (run.begin.turns !== before.end.turns) why = (run.begin.turns - before.end.turns) + ' turns played since the run before it';
        out.push({ run, why });
    }
    return out;
}

function rerunFindings(lines) {
    const findings = [];
    for (const { run, why } of laterRuns(lines)) {
        if (why) continue;
        const n = run.n;
        for (const note of run.notes) {
            if (note.event !== 'NOTE') continue;
            for (const [kind, re] of ACTIONS) {
                if (re.test(note.note)) { findings.push({ epoch: run.epoch, task: run.task, run: n, kind, seq: note.seq, note: note.note }); break; }
            }
        }
        if (run.end && run.end.meat < run.begin.meat) {
            findings.push({ epoch: run.epoch, task: run.task, run: n, kind: 'spend', seq: run.end.seq,
                note: 'Meat ' + run.begin.meat + ' -> ' + run.end.meat + ' (' + (run.end.meat - run.begin.meat) + ')' });
        }
    }
    return findings;
}

// Per epoch: the later runs judged as true reruns, and those left unjudged.
function rerunEpochs(lines) {
    const out = new Map();
    for (const { run, why } of laterRuns(lines)) {
        if (!out.has(run.epoch)) out.set(run.epoch, { judged: [], unjudged: [] });
        if (why) out.get(run.epoch).unjudged.push(run.task + ' run ' + run.n + ': ' + why);
        else out.get(run.epoch).judged.push(run.task + ' run ' + run.n);
    }
    return out;
}

function main(argv) {
    const files = argv.filter(a => !a.startsWith('--'));
    const json = argv.includes('--json');
    if (files.length === 0) {
        process.stderr.write('usage: crimbo-rerun-check.cjs JOURNAL... [--json]\n');
        return 2;
    }
    let texts;
    try { texts = files.map(f => fs.readFileSync(f, 'utf8')); }
    catch (e) { process.stderr.write(String(e.message) + '\n'); return 2; }
    const lines = mergeJournals(texts);
    const findings = rerunFindings(lines);
    const epochs = rerunEpochs(lines);
    if (json) process.stdout.write(JSON.stringify({ rerunEpochs: Object.fromEntries(epochs), findings }, null, 2) + '\n');
    else {
        if (epochs.size === 0) process.stdout.write('no Crimbo task ran twice in one epoch\n');
        let judged = 0;
        for (const [epoch, e] of epochs) {
            judged += e.judged.length;
            process.stdout.write(epoch + ': ' + e.judged.length + ' rerun(s) judged' + (e.judged.length ? ' (' + e.judged.join(', ') + ')' : '') + '\n');
            for (const u of e.unjudged) process.stdout.write(epoch + ': not a rerun: ' + u + '\n');
        }
        for (const f of findings) process.stdout.write([f.epoch, f.task, 'run ' + f.run, f.kind, f.seq, f.note].join('\t') + '\n');
        if (judged > 0 && findings.length === 0) process.stdout.write('ok: the reruns spent, listed and crafted nothing\n');
    }
    return findings.length > 0 ? 1 : 0;
}

module.exports = { ACTIONS, parseJournal, mergeJournals, crimboRuns, laterRuns, rerunFindings, rerunEpochs, main };

if (require.main === module) process.exitCode = main(process.argv.slice(2));
