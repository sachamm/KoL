#!/usr/bin/env node
'use strict';

/**
 * What ends garbo's Shadow Rift visits each day (#606). Read-only: it reads
 * KoLmafia session logs and prints; it never talks to the game.
 *
 * garbo steals shadow bricks from shadow slabs, then escapes for free. One
 * visit is all such fights of one garbo run. A visit can end because no steal
 * is left, because no free escape is left, or because garbo stopped inside a
 * fight. The counters KoLmafia writes to the log say which.
 *
 * Usage:
 *   node tools/rift-visits.cjs --dir <sessions folder> --from <YYYYMMDD> --to <YYYYMMDD> [--player <name>] [--json]
 *   node tools/rift-visits.cjs <session log>... [--json]
 *
 * The logs need KoLmafia's preference change lines ("Preference x changed
 * from a to b"); a day without them is reported as unreadable, not guessed.
 */

const fs = require('node:fs');
const path = require('node:path');
const readline = require('node:readline');

const BOSSES = new Set(['shadow cauldron', 'shadow matrix', 'shadow orrery', 'shadow scythe', 'shadow spire', 'shadow tongue']);
const STEAL_LIMIT = 11; // data/dailylimits.txt: _xoHugsUsed and _batWingsSwoopUsed
const LATTE_THROWS = 4; // the full mug plus three refills

// garbo's free escapes that this account owns, with the uses left. Spring Away
// has no counter: garbo always takes it first, so once a visit has ended it was
// either just cast (30 turns of Everything Looks Green) or already on cooldown.
const ESCAPES = [
  { name: 'Spring Away', cast: 'SPRING AWAY', left: () => 0 },
  { name: 'Snokebomb', cast: 'SNOKEBOMB', left: p => 3 - num(p._snokebombUsed) },
  { name: 'Feel Hatred', cast: 'FEEL HATRED', left: p => 3 - num(p._feelHatredUsed) },
  { name: 'KGB dart', cast: 'KGB TRANQUILIZER DART', left: p => 3 - num(p._kgbTranquilizerDartUses) },
  { name: 'latte throw', cast: 'THROW LATTE ON OPPONENT', left: p => (p._latteBanishUsed === 'true' ? 0 : 1) },
  { name: 'Reflex Hammer', cast: 'REFLEX HAMMER', left: p => 3 - num(p._reflexHammerUsed) },
  { name: 'middle finger ring', cast: 'SHOW THEM YOUR RING', left: p => (p._mafiaMiddleFingerRingUsed === 'true' ? 0 : 1) },
  { name: 'familiar scrapbook', cast: 'SHOW YOUR BORING FAMILIAR PICTURES', left: p => Math.floor(num(p.scrapbookCharges) / 100) },
];

const TRACKED = new Set([
  '_xoHugsUsed', '_batWingsSwoopUsed', '_fireExtinguisherCharge', '_mildEvilPerpetrated', '_shadowRiftCombats',
  '_snokebombUsed', '_feelHatredUsed', '_kgbTranquilizerDartUses', '_latteBanishUsed', '_latteRefillsUsed',
  '_reflexHammerUsed', '_mafiaMiddleFingerRingUsed', 'scrapbookCharges', 'customCombatScript',
]);

const END_TEXT = {
  escapes: 'no free escape left',
  steals: 'no steal left',
  stopped: 'garbo stopped inside a fight',
  other: 'something else: steals and escapes were both left',
};

function num(value) {
  const n = Number(value);
  return Number.isFinite(n) ? n : 0;
}

function stealsLeft(p) {
  const left = {
    hugs: Math.max(0, STEAL_LIMIT - num(p._xoHugsUsed)),
    swoops: Math.max(0, STEAL_LIMIT - num(p._batWingsSwoopUsed)),
    vortex: Math.floor(num(p._fireExtinguisherCharge ?? 100) / 10),
    evil: Math.max(0, 3 - num(p._mildEvilPerpetrated)),
  };
  left.any = left.hugs + left.swoops + left.vortex + left.evil > 0;
  return left;
}

function escapesLeft(p) {
  const left = {};
  for (const escape of ESCAPES) {
    const n = Math.max(0, escape.left(p));
    if (n > 0) left[escape.name] = n;
  }
  return left;
}

/** A line-by-line reader of one day's log. */
class DayReader {
  constructor(date) {
    this.date = date;
    this.prefs = {};
    this.visits = [];
    this.run = null; // the garbo run under way
    this.fight = null;
    this.otherRiftFights = 0;
    this.latte = { thrown: 0, refills: 0, refilledUnthrown: 0 };
    this.sawRift = false;
    this.sawCounter = false;
  }

  garboOn() {
    const script = this.prefs.customCombatScript;
    return script === undefined ? null : script === 'garbo' || script === 'grimoire_macro';
  }

  endFight() {
    const fight = this.fight;
    this.fight = null;
    if (!fight || !fight.fought) return;
    if (!fight.garbo) return;
    if (fight.won) { // Shadow Affinity or a wanderer, not a steal and escape
      this.otherRiftFights += 1;
      return;
    }
    if (!this.run) this.run = { fights: [] };
    fight.steals = stealsLeft(this.prefs);
    fight.escapesLeft = escapesLeft(this.prefs);
    this.run.fights.push(fight);
  }

  endRun() {
    this.endFight();
    const run = this.run;
    this.run = null;
    if (!run || run.fights.length === 0) return;
    const last = run.fights[run.fights.length - 1];
    let end = 'other';
    if (last.stopped) end = 'stopped';
    else if (!last.steals.any) end = 'steals';
    else if (Object.keys(last.escapesLeft).length === 0) end = 'escapes';
    this.visits.push({
      end,
      fights: run.fights.length,
      slabs: run.fights.filter(f => f.monster === 'shadow slab').length,
      bosses: run.fights.filter(f => BOSSES.has(f.monster)).length,
      bricks: run.fights.reduce((sum, f) => sum + f.bricks, 0),
      turns: run.fights.filter(f => !f.free).length,
      escapes: tally(run.fights.map(f => f.escape ?? 'unrecognized')),
      lastMonster: last.monster,
      hugsLeft: last.steals.hugs,
      swoopsLeft: last.steals.swoops,
      escapesLeft: last.escapesLeft,
    });
  }

  preference(name, value) {
    if (name === '_shadowRiftCombats') this.sawCounter = true;
    if (name === '_latteRefillsUsed' && num(value) > num(this.prefs._latteRefillsUsed)) {
      this.latte.refills += 1;
      if (this.prefs._latteBanishUsed !== 'true') this.latte.refilledUnthrown += 1;
    }
    // the fight belongs to the script it was fought under
    if (name === 'customCombatScript') this.endFight();
    this.prefs[name] = value;
    if (name === 'customCombatScript' && !this.garboOn()) this.endRun();
  }

  line(line) {
    if (line.startsWith('Preference ')) {
      const m = /^Preference (\S+) changed from .*? to (.*)$/.exec(line);
      if (m && TRACKED.has(m[1])) this.preference(m[1], m[2]);
      return;
    }
    if (line.startsWith('[')) {
      const m = /^\[\d+\] (.+)$/.exec(line);
      if (!m) return;
      this.endFight();
      const entrance = /^Shadow Rift \((.+)\)$/.exec(m[1]);
      if (!entrance) return;
      this.fight = {
        // garbo never uses the 8-Bit entrance, which is the one our scripts use
        garbo: entrance[1] !== 'The 8-Bit Realm' && this.garboOn() !== false,
        monster: '', fought: false, won: false, stopped: false, free: false, escape: null, bricks: 0,
      };
      return;
    }
    if (/^> smmDaily garbo (BEGIN|END) /.test(line)) {
      this.endRun();
      return;
    }
    const cast = /^Round \d+: .+? casts (.+?)!+$/.exec(line);
    if (cast && cast[1] === 'THROW LATTE ON OPPONENT') this.latte.thrown += 1;
    const fight = this.fight;
    if (!fight) return;
    if (cast) {
      const escape = ESCAPES.find(e => e.cast === cast[1]);
      if (escape) fight.escape = escape.name;
    } else if (line.startsWith('Encounter: ')) {
      if (fight.monster === '') fight.monster = line.slice(11).trim();
    } else if (line.startsWith('You acquire an item: shadow brick')) {
      const m = /\((\d+)\)$/.exec(line);
      fight.bricks += m ? Number(m[1]) : 1;
    } else if (line.startsWith('This combat did not cost a turn')) {
      fight.free = true;
    } else if (line.startsWith('> In fight, trying to get away before cleanup')) {
      fight.stopped = true;
    }
    if (line.startsWith('Round ')) {
      fight.fought = true;
      this.sawRift = true;
      if (line.endsWith(' wins the fight!')) fight.won = true;
    }
  }

  finish() {
    this.endRun();
    const escapes = {};
    for (const visit of this.visits) for (const [name, n] of Object.entries(visit.escapes)) escapes[name] = (escapes[name] ?? 0) + n;
    return {
      date: this.date,
      readable: !this.sawRift || this.sawCounter,
      visits: this.visits,
      fights: sum(this.visits, 'fights'),
      slabs: sum(this.visits, 'slabs'),
      bosses: sum(this.visits, 'bosses'),
      bricks: sum(this.visits, 'bricks'),
      turns: sum(this.visits, 'turns'),
      escapes,
      otherRiftFights: this.otherRiftFights,
      hugsUnused: stealsLeft(this.prefs).hugs,
      swoopsUnused: stealsLeft(this.prefs).swoops,
      latteThrown: this.latte.thrown,
      latteUnused: Math.max(0, LATTE_THROWS - this.latte.thrown),
      latteRefills: this.latte.refills,
      latteRefilledUnthrown: this.latte.refilledUnthrown,
      riftCombats: num(this.prefs._shadowRiftCombats),
    };
  }
}

function tally(names) {
  const counts = {};
  for (const name of names) counts[name] = (counts[name] ?? 0) + 1;
  return counts;
}

function sum(rows, key) {
  return rows.reduce((total, row) => total + row[key], 0);
}

function readLines(date, lines) {
  const day = new DayReader(date);
  for (const line of lines) day.line(line);
  return day.finish();
}

async function readFile(file) {
  const m = /_(\d{8})\.txt$/.exec(path.basename(file));
  const day = new DayReader(m ? m[1] : path.basename(file));
  const lines = readline.createInterface({ input: fs.createReadStream(file), crlfDelay: Infinity });
  for await (const line of lines) day.line(line);
  return day.finish();
}

function listCounts(counts) {
  const parts = Object.entries(counts).sort((a, b) => b[1] - a[1]).map(([name, n]) => `${name} ${n}`);
  return parts.length > 0 ? parts.join(', ') : 'none';
}

function format(days, missing) {
  const out = [];
  const ends = {};
  for (const day of days) {
    if (!day.readable) {
      out.push(`${day.date}: unreadable: Rift fights but no preference change lines in the log`);
      continue;
    }
    if (day.visits.length === 0) {
      out.push(`${day.date}: no garbo Rift visit`);
      continue;
    }
    out.push(`${day.date}: ${day.fights} garbo Rift fights (${day.slabs} slabs, ${day.bosses} bosses), ${day.bricks} bricks, turns lost ${day.turns}`
      + `; unused at the end of the log: hugs ${day.hugsUnused} of ${STEAL_LIMIT}, swoops ${day.swoopsUnused} of ${STEAL_LIMIT}`
      + `, latte throws ${day.latteUnused} of ${LATTE_THROWS} (${day.latteRefilledUnthrown} of ${day.latteRefills} refills taken with the throw unused)`);
    day.visits.forEach((visit, i) => {
      ends[visit.end] = (ends[visit.end] ?? 0) + 1;
      out.push(`  visit ${i + 1}: fights ${visit.fights}, ended: ${END_TEXT[visit.end]}`
        + (visit.end === 'stopped' ? ` (${visit.lastMonster})` : '')
        + `; left: hugs ${visit.hugsLeft}, swoops ${visit.swoopsLeft}, escapes ${listCounts(visit.escapesLeft)}`
        + `; escapes cast: ${listCounts(visit.escapes)}`);
    });
  }
  if (missing.length > 0) out.push(`No session log for: ${missing.join(', ')}`);
  const counted = days.filter(day => day.readable && day.visits.length > 0);
  const n = counted.length;
  if (n > 0) {
    const mean = key => (sum(counted, key) / n).toFixed(1);
    out.push('');
    out.push(`Days with a garbo Rift visit: ${n}; visits: ${Object.values(ends).reduce((a, b) => a + b, 0)}`);
    for (const [end, count] of Object.entries(ends).sort((a, b) => b[1] - a[1])) out.push(`  ${count} ended: ${END_TEXT[end]}`);
    out.push(`A day: ${mean('fights')} fights, ${mean('slabs')} slabs, ${mean('bosses')} bosses, ${mean('bricks')} bricks, turns lost ${mean('turns')}`
      + `; unused: hugs ${mean('hugsUnused')}, swoops ${mean('swoopsUnused')}, latte throws ${mean('latteUnused')}`);
  }
  return out.join('\n');
}

function datesBetween(from, to) {
  const parse = s => Date.UTC(+s.slice(0, 4), +s.slice(4, 6) - 1, +s.slice(6, 8));
  const dates = [];
  for (let t = parse(from); t <= parse(to); t += 86400000) dates.push(new Date(t).toISOString().slice(0, 10).replaceAll('-', ''));
  return dates;
}

function parseArgs(argv) {
  const args = { files: [], json: false };
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--json') args.json = true;
    else if (['--dir', '--from', '--to', '--player'].includes(arg)) {
      if (argv[i + 1] === undefined) throw new Error(`${arg} needs a value`);
      args[arg.slice(2)] = argv[++i];
    } else if (arg.startsWith('--')) throw new Error(`unknown option ${arg}`);
    else args.files.push(arg);
  }
  if (args.files.length > 0 && (args.dir || args.from || args.to || args.player)) throw new Error('give session logs or --dir with its options, not both');
  if (args.files.length === 0) {
    if (!args.dir || !args.from || !args.to) throw new Error('give session logs, or --dir with --from and --to');
    for (const key of ['from', 'to']) {
      const s = args[key];
      if (!/^\d{8}$/.test(s) || !(datesBetween(s, s)[0] === s)) throw new Error(`--${key} must be a date like 20270105`);
    }
    if (args.from > args.to) throw new Error('--from is after --to');
  }
  return args;
}

function findLogs(args) {
  const logs = new Map();
  const players = new Set();
  for (const name of fs.readdirSync(args.dir)) {
    const m = /^(.+)_(\d{8})\.txt$/.exec(name);
    if (!m || (args.player && m[1].toLowerCase() !== args.player.toLowerCase())) continue;
    if (m[2] < args.from || m[2] > args.to) continue;
    players.add(m[1]);
    logs.set(m[2], path.join(args.dir, name));
  }
  if (players.size > 1) throw new Error('the folder has logs of more than one player: add --player <name>');
  const dates = datesBetween(args.from, args.to);
  return { files: dates.filter(d => logs.has(d)).map(d => logs.get(d)), missing: dates.filter(d => !logs.has(d)) };
}

async function main(argv) {
  const args = parseArgs(argv);
  const { files, missing } = args.files.length > 0 ? { files: args.files, missing: [] } : findLogs(args);
  const days = [];
  for (const file of files) days.push(await readFile(file));
  console.log(args.json ? JSON.stringify({ days, missing }, null, 2) : format(days, missing));
}

module.exports = { readLines, readFile, format, parseArgs, findLogs, datesBetween };

if (require.main === module) {
  main(process.argv.slice(2)).catch(error => {
    console.error(`rift-visits: ${error.message}`);
    process.exitCode = 2;
  });
}
