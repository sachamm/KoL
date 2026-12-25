#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync, spawnSync } = require('node:child_process');
const test = require('node:test');

const { readFile, readLines, format, parseArgs, findLogs, datesBetween } = require('../tools/rift-visits.cjs');

const TOOL = path.join(__dirname, '..', 'tools', 'rift-visits.cjs');
// December 14, 2026, cut to the lines the tool reads, with the player renamed.
const FIXTURE = path.join(__dirname, 'fixtures', 'rift-visits', 'Tester_20261214.txt');

const GARBO = ['Preference customCombatScript changed from unrestricted to garbo'];
const DONE = ['Preference customCombatScript changed from garbo to unrestricted'];
const pref = (name, value) => `Preference ${name} changed from 0 to ${value}`;
let combats = 0;
function fight(monster, casts, extra = [], where = 'The Ancient Buried Pyramid') {
  return [`[100] Shadow Rift (${where})`, `Encounter: ${monster}`, pref('_shadowRiftCombats', ++combats),
    'Round 0: Tester wins initiative!', ...casts.map((c, i) => `Round ${i}: Tester casts ${c}!`), ...extra];
}
const FREE = 'This combat did not cost a turn';

test('reads what ended each visit of a real day', async () => {
  const day = await readFile(FIXTURE);
  assert.equal(day.date, '20261214');
  assert.deepEqual(day.visits.map(v => [v.end, v.fights, v.hugsLeft, v.swoopsLeft]), [
    ['stopped', 12, 7, 7],
    ['stopped', 1, 7, 7],
    ['escapes', 4, 5, 5],
    ['escapes', 1, 5, 5],
  ]);
  assert.deepEqual(day.visits[0].escapesLeft, { 'Reflex Hammer': 3, 'middle finger ring': 1 });
  assert.equal(day.visits[0].lastMonster, 'shadow orrery');
  assert.deepEqual([day.fights, day.slabs, day.bosses, day.bricks, day.turns], [18, 6, 3, 25, 2]);
  assert.deepEqual([day.hugsUnused, day.swoopsUnused, day.latteThrown, day.latteUnused], [5, 5, 2, 2]);
  assert.deepEqual([day.latteRefills, day.latteRefilledUnthrown], [3, 2]);
  assert.equal(day.otherRiftFights, 4); // the wanderers garbo won at another entrance
});

test('the fixture names no player', () => {
  assert.doesNotMatch(fs.readFileSync(FIXTURE, 'utf8'), /Round \d+: (?!Tester )/);
});

test('a visit that runs out of steals is not blamed on escapes', () => {
  const day = readLines('d', [...GARBO, pref('_xoHugsUsed', 11), pref('_batWingsSwoopUsed', 11), pref('_fireExtinguisherCharge', 0),
    pref('_mildEvilPerpetrated', 3), ...fight('shadow slab', ['HUGS AND KISSES!', 'SNOKEBOMB'], [FREE]), ...DONE]);
  assert.equal(day.visits[0].end, 'steals');
});

test('steals and escapes both left is reported as something else, with what was left', () => {
  const day = readLines('d', [...GARBO, ...fight('shadow bat', ['SNOKEBOMB'], [pref('_snokebombUsed', 1), FREE]), ...DONE]);
  assert.equal(day.visits[0].end, 'other');
  assert.equal(day.visits[0].escapesLeft.Snokebomb, 2);
  assert.match(format([day], []), /something else/);
});

test('charges and a refilled latte count as escapes left', () => {
  const day = readLines('d', [...GARBO, pref('scrapbookCharges', 250), 'Preference _latteBanishUsed changed from false to true',
    'Preference _latteRefillsUsed changed from 0 to 1', 'Preference _latteBanishUsed changed from true to false',
    ...fight('shadow bat', ['SPRING AWAY'], [FREE]), ...DONE]);
  assert.equal(day.visits[0].escapesLeft['familiar scrapbook'], 2);
  assert.equal(day.visits[0].escapesLeft['latte throw'], 1);
  assert.equal(day.latteRefilledUnthrown, 0);
});

test('our own Rift fights, noncombats and won fights are not visits', () => {
  const day = readLines('d', [
    ...fight('shadow spire', ['SAUCEGEYSER'], ['Round 2: Tester wins the fight!', FREE], 'The 8-Bit Realm'),
    'Preference customCombatScript changed from garbo to unrestricted',
    ...fight('shadow slab', ['SNOKEBOMB'], [FREE]), // not under garbo's combat script
    ...GARBO,
    '[100] Shadow Rift (The Ancient Buried Pyramid)', 'Encounter: The Shadow Labyrinth',
    ...fight('shadow cow', ['SPIT JURASSIC ACID'], ['Round 2: Tester wins the fight!', FREE], 'Mt. McLargeHuge'),
    ...DONE]);
  assert.equal(day.visits.length, 0);
  assert.equal(day.otherRiftFights, 1);
});

test('a fight that costs a turn is counted, and one with an unlisted escape is kept', () => {
  const day = readLines('d', [...GARBO, ...fight('shadow bat', ['BOWL A CURVEBALL']), ...DONE]);
  assert.equal(day.turns, 1);
  assert.deepEqual(day.visits[0].escapes, { unrecognized: 1 });
});

test('a log without preference lines is unreadable, not guessed', () => {
  const lines = fight('shadow slab', ['SNOKEBOMB'], [FREE]).filter(l => !l.startsWith('Preference'));
  const day = readLines('d', lines);
  assert.equal(day.readable, false);
  assert.match(format([day], []), /unreadable/);
});

test('a garbo run already under way when the log starts is its own visit', () => {
  const day = readLines('d', [
    ...fight('shadow spire', ['REFLEX HAMMER'], ['> In fight, trying to get away before cleanup...']), ...DONE,
    ...GARBO, ...fight('shadow bat', ['SNOKEBOMB'], [FREE]), ...DONE]);
  assert.deepEqual(day.visits.map(v => [v.end, v.fights]), [['stopped', 1], ['other', 1]]);
});

test('a day with only a Rift noncombat has no visit and is readable', () => {
  const day = readLines('d', ['[100] Shadow Rift (The 8-Bit Realm)', 'Encounter: Like a Loded Stone', '[100] Noob Cave']);
  assert.equal(day.readable, true);
  assert.match(format([day], []), /no garbo Rift visit/);
});

test('arguments are checked', () => {
  assert.throws(() => parseArgs([]), /--dir with --from and --to/);
  assert.throws(() => parseArgs(['--dir', 'x', '--from', '20270231', '--to', '20270301']), /--from must be a date/);
  assert.throws(() => parseArgs(['--dir', 'x', '--from', '20270115', '--to', '20270111']), /after/);
  assert.throws(() => parseArgs(['--dir']), /needs a value/);
  assert.throws(() => parseArgs(['--what']), /unknown option/);
  assert.throws(() => parseArgs(['a.txt', '--from', '20270111']), /not both/);
  assert.deepEqual(datesBetween('20261230', '20270102'), ['20261230', '20261231', '20270101', '20270102']);
});

test('a folder is read by date, says which days have no log, and asks which player', t => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'rift-visits-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  fs.copyFileSync(FIXTURE, path.join(dir, 'Tester_20261214.txt'));
  fs.writeFileSync(path.join(dir, 'Tester_20261215.txt.older'), '');
  const args = parseArgs(['--dir', dir, '--from', '20261213', '--to', '20261215']);
  assert.deepEqual(findLogs(args).missing, ['20261213', '20261215']);
  const out = execFileSync(process.execPath, [TOOL, '--dir', dir, '--from', '20261213', '--to', '20261215'], { encoding: 'utf8' });
  assert.match(out, /No session log for: 20261213, 20261215/);
  assert.match(out, /2 ended: no free escape left/);
  assert.match(out, /2 ended: garbo stopped inside a fight/);
  fs.writeFileSync(path.join(dir, 'Other_20261215.txt'), '');
  const two = spawnSync(process.execPath, [TOOL, '--dir', dir, '--from', '20261213', '--to', '20261215'], { encoding: 'utf8' });
  assert.equal(two.status, 2);
  assert.match(two.stderr, /--player/);
  assert.equal(findLogs({ ...args, player: 'tester' }).files.length, 1);
});
