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
//   list:  "listed ...", "repriced ..." (except a verified same-stock gem reprice)
//   spend: "used ... chicken vapor", "deferred rubies retry used ...",
//          "bought ...", "read ..." (a grimoire copy), or Meat on hand +
//          closet + storage lower at the run's END than at its BEGIN.
// The labyrinth's own turns ("took ...", "mined ...") are not spending in this
// sense: a second pass resumes the turns the first one left.
// A later run is judged whenever it is a true rerun: the run before it ended,
// and (for crimbo.store, which is repeatable and lists stock) no turn was
// played and no sellable store stock was made by crimbo.shop.close in between.
// Non-store Crimbo tasks (crimbo.vapor, crimbo.grimoires, crimbo.shop.early,
// crimbo.shop.close) are once-a-day: intervening turns from garbo, the
// labyrinth or garbo.final never exempt a second run on Pass 2. A judged rerun
// with no END is a finding of its own ("incomplete"): its Meat cannot be
// compared, so the audit never calls it clean.
//
//   node tools/crimbo-rerun-check.cjs JOURNAL... [--json]
// Exit 0: no rerun did anything; 1: findings; 2: usage, or an unreadable or
// malformed journal.

const fs = require('node:fs');

const ACTIONS = [
    ['craft', /^(made|crafted) /],
    ['list', /^(listed|repriced) /],
    ['spend', /^(used .*chicken vapor|deferred rubies retry used|bought |read )/],
];

const INT = /^-?\d+$/;
const EVENTS = new Set(['BEGIN', 'END', 'SKIP', 'DRY', 'DONE', 'FAIL', 'STOP', 'NOTE', 'GAP', 'RETRY']); // SmmDLine.event + smmDRetry
// Throws on a line that is not a journal line: a malformed journal must not
// pass the audit by being skipped.
function parseJournal(text) {
    const lines = [];
    let n = 0;
    for (const raw of String(text).split(/\r?\n/)) {
        n += 1;
        if (!raw.trim()) continue;
        const f = raw.split('\t');
        const bad = f.length < 9 || !/^\d+$/.test(f[0]) || ![f[5], f[6], f[7], f[8]].every(v => INT.test(v)) || !f[1] || !f[3] || !EVENTS.has(f[4])
            || (f[4] === 'NOTE' && !f.slice(9).join('\t').trim()); // a NOTE without its text has lost its evidence
        if (bad) {
            throw new Error('line ' + n + ' is not a journal line: ' + JSON.stringify(raw.slice(0, 80)));
        }
        lines.push({
            seq: Number(f[0]), epoch: f[1], at: f[2], task: f[3], event: f[4],
            turns: Number(f[5]), adventures: Number(f[6]), meat: Number(f[7]), mp: Number(f[8]),
            note: f.slice(9).join('\t').trim(),
        });
    }
    return lines;
}

// Lines from several files (the live journal repeats its archive): one per
// epoch and seq. Two different lines under one epoch and seq are an error:
// neither may silently erase the other's evidence.
function mergeJournals(texts) {
    const bySeq = new Map();
    texts.forEach((text, i) => {
        const parsed = parseJournal(text);
        if (parsed.length === 0) throw new Error('journal ' + (i + 1) + ' has no journal lines');
        for (const line of parsed) {
            const key = line.epoch + '|' + line.seq;
            const had = bySeq.get(key);
            if (had && JSON.stringify(had) !== JSON.stringify(line)) throw new Error('conflicting journal lines for ' + key);
            bySeq.set(key, line);
        }
    });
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
        let run = open.get(key);
        if (!run && line.task === 'crimbo.vapor' && line.event === 'NOTE' && /^deferred rubies retry /.test(line.note)) {
            run = open.get(line.epoch + '|crimbo.labyrinth');
        }
        if (!run) continue;
        if (line.event === 'END') { run.end = line; open.delete(key); continue; }
        run.notes.push(line);
    }
    return runs;
}

// Stock crimbo.store lists: sellable items made by crimbo.shop / crimbo.shop.close
// ("made ...", excluding Museum copies). Personal gear from crimbo.shop.early
// ("crafted familiar shackle ...") and other tasks' crafts are never store stock.
// Only crimbo.store is repeatable across turns/stock; other crimbo.* tasks are
// once-a-day and are judged regardless of intervening turns.
const STOCK = /^made /;
const STOCK_MAKERS = /^crimbo\.shop(\.close)?$/;
const MUSEUM_CRAFT = / for Museum /; // kept for the Display Case, never listed
const STOCK_USERS = new Set(['crimbo.store']);

// Each later run of a Crimbo task in its epoch: judged (a true rerun) or why not.
function laterRuns(lines) {
    const out = [];
    const prev = new Map();
    const stockSeqs = new Map(); // epoch -> seqs of NOTEs that made sellable store stock
    for (const l of lines) {
        if (l.event !== 'NOTE' || !STOCK_MAKERS.test(l.task) || !STOCK.test(l.note) || MUSEUM_CRAFT.test(l.note)) continue;
        if (!stockSeqs.has(l.epoch)) stockSeqs.set(l.epoch, []);
        stockSeqs.get(l.epoch).push(l);
    }
    for (const run of crimboRuns(lines)) {
        const key = run.epoch + '|' + run.task;
        const before = prev.get(key);
        prev.set(key, run);
        if (!before) continue;
        run.n = (before.n || 1) + 1;
        let why = '';
        if (!before.end) why = 'the run before it did not end';
        else if (STOCK_USERS.has(run.task)) {
            if (run.begin.turns !== before.end.turns) {
                why = (run.begin.turns - before.end.turns) + ' turns played since the run before it';
            } else {
                const made = (stockSeqs.get(run.epoch) || []).find(l => l.seq > before.end.seq && l.seq < run.begin.seq);
                if (made) why = 'new stock since the run before it (' + made.task + ': ' + made.note.slice(0, 60) + ')';
            }
        }
        out.push({ run, why });
    }
    return out;
}

// Missing journal evidence: sequence gaps, GAP records, orphaned crimbo.* END
// lines, and orphaned crimbo.* action NOTEs (made, listed, used, bought ...)
// without an open BEGIN (except crimbo.vapor's deferred rubies retry logged
// during crimbo.labyrinth). These are reported as incomplete evidence so
// missing lines can never produce a falsely clean audit. Other orphaned NOTEs
// are not: the labyrinth logs its progress under crimbo.labyrinth from inside
// other tasks (ask.crimbo's "shared pile list", garbo.final's vein pass
// "took ..."/"mined ...", the "Crimbo day order" right after its END: 10, 1,531
// and 181 such lines on 21-23 Dec), and a turn taken is not spending.
function isAction(note) {
    return ACTIONS.some(([, re]) => re.test(note));
}
function evidenceFindings(lines) {
    const findings = [];
    const open = new Map(); // epoch|task -> true
    const lastSeq = new Map(); // epoch -> previous seq
    for (const line of lines) {
        const prev = lastSeq.get(line.epoch);
        if (prev === undefined) {
            if (line.seq > 1) {
                findings.push({
                    epoch: line.epoch, task: 'journal', run: 0, kind: 'incomplete', seq: 1,
                    note: 'missing journal seq ' + (line.seq > 2 ? '1..' + (line.seq - 1) : '1') + ' before seq ' + line.seq,
                });
            }
        } else if (line.seq > prev + 1) {
            findings.push({
                epoch: line.epoch, task: 'journal', run: 0, kind: 'incomplete', seq: prev + 1,
                note: 'missing journal seq ' + (prev + 1) + (line.seq - 1 > prev + 1 ? '..' + (line.seq - 1) : '') + ' before seq ' + line.seq,
            });
        }
        lastSeq.set(line.epoch, line.seq);
        if (line.event === 'GAP') {
            findings.push({
                epoch: line.epoch, task: line.task, run: 0, kind: 'incomplete', seq: line.seq,
                note: 'journal GAP: ' + (line.note || 'missing lines'),
            });
            continue;
        }
        if (!/^crimbo\./.test(line.task)) continue;
        const key = line.epoch + '|' + line.task;
        if (line.event === 'BEGIN') { open.set(key, true); continue; }
        if (line.event === 'END') {
            if (!open.has(key)) {
                findings.push({
                    epoch: line.epoch, task: line.task, run: 0, kind: 'incomplete', seq: line.seq,
                    note: 'orphaned END with no open BEGIN' + (line.note ? ': ' + line.note : ''),
                });
            } else open.delete(key);
            continue;
        }
        if (line.event === 'NOTE' && !open.has(key) && isAction(line.note)) {
            const deferredVapor = line.task === 'crimbo.vapor'
                && /^deferred rubies retry /.test(line.note)
                && open.has(line.epoch + '|crimbo.labyrinth');
            if (!deferredVapor) {
                findings.push({
                    epoch: line.epoch, task: line.task, run: 0, kind: 'incomplete', seq: line.seq,
                    note: 'orphaned NOTE with no open BEGIN: ' + line.note,
                });
            }
        }
    }
    return findings;
}

// #750. A fresh ask from this store pass can explain one price change only.
// Reconstruct smmDCGemAskFrom's depth, own lot and price checks. Any other
// mutation, parked lot, blocked quote, or missing evidence stays a finding.
function verifiedReprice(run, line, quotes) {
    if (run.task !== 'crimbo.store' || !run.end) return false;
    const action = /^repriced ([1-9]\d*) (Hell (?:diamond|sapphire|ruby|emerald|hematite|amethyst)) in shop to ([1-9]\d*)$/.exec(line.note);
    if (!action) return false;
    const [, count, gem, price] = action;
    const quote = quotes.get(gem);
    quotes.delete(gem);
    if (!quote || quote.turns !== line.turns || quote.seq >= line.seq) return false;
    const m = /^gem ask Hell \w+: ask (\d+), searched (\d+) \(depth (\d+)\), 200-unit tier (\d+|none), 2000-unit tier (\d+|none), cached (?:none|\d+ \(\d+(?:\.\d+)? days old\)), fifth unit after (?:none|\d+), day average (\d+), lot (\d+) at (\d+)(?: \(\d+ a buyer\))?$/.exec(quote.note);
    if (!m) return false;
    const [, ask, searched, depth, tier200, tier2000, average, lot, oldPrice] = m;
    const diamond = gem === 'Hell diamond';
    return [ask, searched, average, lot, oldPrice].every(v => Number.isSafeInteger(+v) && +v > 0)
        && lot === count && price === ask && +oldPrice !== +ask && +oldPrice < 1000000
        && depth === (diamond ? '200' : '2000') && searched === (diamond ? tier200 : tier2000)
        && +ask === +searched - 1 && 2 * +ask >= +average;
}

function rerunFindings(lines, reprices = []) {
    const findings = evidenceFindings(lines);
    for (const { run, why } of laterRuns(lines)) {
        if (why) continue;
        const n = run.n;
        const quotes = new Map();
        const changed = new Set();
        for (const note of run.notes) {
            if (note.event !== 'NOTE') continue;
            const quote = /^gem ask (Hell \w+):/.exec(note.note);
            if (quote) quotes.set(quote[1], note);
            const mutation = /^(?:listed|repriced) \d+ (Hell \w+) /.exec(note.note);
            if (mutation && !changed.has(mutation[1])) {
                changed.add(mutation[1]);
                if (verifiedReprice(run, note, quotes)) {
                    reprices.push({ epoch: run.epoch, task: run.task, run: n, seq: note.seq, note: note.note });
                    continue;
                }
            }
            for (const [kind, re] of ACTIONS) {
                if (re.test(note.note)) { findings.push({ epoch: run.epoch, task: run.task, run: n, kind, seq: note.seq, note: note.note }); break; }
            }
        }
        if (!run.end) {
            findings.push({ epoch: run.epoch, task: run.task, run: n, kind: 'incomplete', seq: run.begin.seq,
                note: 'no END: the rerun was cut short and its Meat cannot be compared' });
        } else if (run.end.meat < run.begin.meat) {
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
    let json = false;
    const files = [];
    for (const arg of argv) {
        if (arg === '--json') json = true;
        else if (arg.startsWith('--')) {
            process.stderr.write('unknown option ' + arg + '\n');
            return 2;
        } else files.push(arg);
    }
    if (files.length === 0) {
        process.stderr.write('usage: crimbo-rerun-check.cjs JOURNAL... [--json]\n');
        return 2;
    }
    let lines;
    try {
        const texts = files.map(f => fs.readFileSync(f, 'utf8'));
        lines = mergeJournals(texts);
    } catch (e) { process.stderr.write(String(e.message) + '\n'); return 2; }
    const reprices = [];
    const findings = rerunFindings(lines, reprices);
    const epochs = rerunEpochs(lines);
    if (json) process.stdout.write(JSON.stringify({ rerunEpochs: Object.fromEntries(epochs), findings, reprices }, null, 2) + '\n');
    else {
        if (epochs.size === 0 && findings.length === 0) process.stdout.write('no Crimbo task ran twice in one epoch\n');
        let judged = 0;
        for (const [epoch, e] of epochs) {
            judged += e.judged.length;
            process.stdout.write(epoch + ': ' + e.judged.length + ' rerun(s) judged' + (e.judged.length ? ' (' + e.judged.join(', ') + ')' : '') + '\n');
            for (const u of e.unjudged) process.stdout.write(epoch + ': not a rerun: ' + u + '\n');
        }
        for (const r of reprices) {
            process.stdout.write([r.epoch, r.task, 'run ' + r.run, 'verified reprice', r.seq, r.note].join('\t') + '\n');
        }
        for (const f of findings) {
            process.stdout.write([f.epoch, f.task, f.run > 0 ? 'run ' + f.run : 'evidence', f.kind, f.seq, f.note].join('\t') + '\n');
        }
        if (judged > 0 && findings.length === 0) process.stdout.write('ok: the reruns spent, listed and crafted nothing\n');
    }
    return findings.length > 0 ? 1 : 0;
}

module.exports = { ACTIONS, parseJournal, mergeJournals, crimboRuns, laterRuns, evidenceFindings, rerunFindings, rerunEpochs, main };

if (require.main === module) process.exitCode = main(process.argv.slice(2));
