#!/usr/bin/env node
'use strict';
// Does the game pay Driving Observantly's +50% Meat? (issue #612, workshed plan
// section 9.) Reads KoLmafia session logs only; nothing is sent to the game.
//
//   node tools/asdon-payment-check.cjs <session log>...
//
// scripts/smmPreAdventure.ash logs the Meat bonus before each Barf Mountain
// adventure: "smmAsdon bonus 412.5 observantly 30". A tourist's own Meat line
// divided by (1 + bonus) is near 250 with and without the effect when both are
// paid. If the effect is not paid, the fights with it come out low by
// 50 / (100 + bonus). Fights that garbo runs carry no such line, because garbo
// clears KoLmafia's between-battle script, and are not counted. Fights that pay
// exactly 1,000 Meat (the limit after a free kill) are left out.
const fs = require('node:fs');

const MARK = /^(?:> )?smmAsdon bonus (-?[\d.]+) observantly (\d+)\s*$/;

function readLines(lines) {
  const fights = [];
  let mark = null; // the last logged bonus, good for the next adventure only
  let fight = null;
  for (const raw of lines) {
    const line = raw.replace(/\r$/, '');
    const seen = MARK.exec(line);
    if (seen) { mark = { bonus: Number(seen[1]), active: Number(seen[2]) > 0 }; fight = null; continue; }
    const header = /^\[\d+\] (.+?)\s*$/.exec(line);
    if (header) {
      fight = mark && header[1] === 'Barf Mountain' ? { ...mark, tourist: false, won: false } : null;
      mark = null;
      continue;
    }
    if (!fight) continue;
    if (line.startsWith('Encounter: ')) { fight.tourist = /tourist/.test(line); continue; }
    if (/^Round \d+: .* wins the fight!$/.test(line)) { fight.won = true; continue; }
    // The train's Meat comes before the win; the drop is the first plain line after it.
    const gain = /^You gain ([\d,]+) Meat\s*$/.exec(line);
    if (gain && fight.won) {
      const meat = Number(gain[1].replace(/,/g, ''));
      if (fight.tourist && meat !== 1000 && fight.bonus > -100)
        fights.push({ active: fight.active, bonus: fight.bonus, base: meat / (1 + fight.bonus / 100) });
      fight = null;
    }
  }
  return fights;
}

function group(fights) {
  const n = fights.length;
  const mean = n ? fights.reduce((s, f) => s + f.base, 0) / n : 0;
  const variance = n > 1 ? fights.reduce((s, f) => s + (f.base - mean) ** 2, 0) / (n - 1) : 0;
  return { n, mean, error: n ? Math.sqrt(variance / n) : 0 };
}

// "paid" or "not paid" only when the two are at least four standard errors
// apart (so the midpoint is two away) and each side has ten fights.
function judge(fights) {
  const on = fights.filter(f => f.active);
  const off = fights.filter(f => !f.active);
  const a = group(on);
  const b = group(off);
  if (!a.n || !b.n) return { on: a, off: b, verdict: 'undecided', why: 'needs fights both with and without the effect' };
  const gap = 1 - a.mean / b.mean;
  const unpaid = on.reduce((s, f) => s + 50 / (100 + f.bonus), 0) / on.length;
  const error = (a.mean / b.mean) * Math.hypot(a.error / a.mean, b.error / b.mean);
  const result = { on: a, off: b, gap, unpaid, error };
  if (a.n < 10 || b.n < 10) return { ...result, verdict: 'undecided', why: 'needs ten fights each way' };
  if (error * 4 > unpaid) return { ...result, verdict: 'undecided', why: `needs about ${Math.ceil(Math.min(a.n, b.n) * (4 * error / unpaid) ** 2)} fights each way at this bonus` };
  return { ...result, verdict: gap > unpaid / 2 ? 'not paid' : 'paid', why: '' };
}

function format(r) {
  const pct = x => `${(100 * x).toFixed(1)}%`;
  const lines = [
    `with Driving Observantly:    ${r.on.n} tourist fights, base Meat ${r.on.mean.toFixed(1)} +/- ${r.on.error.toFixed(1)}`,
    `without Driving Observantly: ${r.off.n} tourist fights, base Meat ${r.off.mean.toFixed(1)} +/- ${r.off.error.toFixed(1)}`,
  ];
  if (r.gap !== undefined) lines.push(`gap ${pct(r.gap)} +/- ${pct(r.error)}; an unpaid effect would show ${pct(r.unpaid)}`);
  lines.push(`verdict: ${r.verdict}${r.why ? ` (${r.why})` : ''}`);
  return lines.join('\n');
}

module.exports = { readLines, judge, format };

if (require.main === module) {
  const files = process.argv.slice(2);
  if (!files.length) { console.error('usage: node tools/asdon-payment-check.cjs <session log>...'); process.exit(2); }
  const fights = [];
  for (const file of files) for (const f of readLines(fs.readFileSync(file, 'utf8').split('\n'))) fights.push(f);
  console.log(format(judge(fights)));
}
