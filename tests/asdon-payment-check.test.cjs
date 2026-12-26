'use strict';
const assert = require('node:assert/strict');
const test = require('node:test');
const { readLines, judge, format } = require('../tools/asdon-payment-check.cjs');

const fight = (bonus, active, meat, { foe = 'garbage tourist', mark = true, zone = 'Barf Mountain' } = {}) => [
  ...(mark ? [`smmAsdon bonus ${bonus} observantly ${active}`] : []),
  '', `[100] ${zone}`, `Encounter: ${foe}`, 'Round 0: Tester wins initiative!',
  'You gain 1,716 Meat.', 'Round 1: Tester wins the fight!',
  `You gain ${meat.toLocaleString('en-US')} Meat`, 'After Battle: You gain 9 Meat',
];
// base Meat spread evenly over 200 to 300
const sample = (n, bonus, active, paidBonus) => Array.from({ length: n }, (_, i) =>
  fight(bonus, active, Math.floor((200 + 100 * ((i * 37) % n) / (n - 1)) * (1 + paidBonus / 100)))).flat();

test('reads the tourist drop after the win, not the train Meat', () => {
  const [f, ...rest] = readLines(fight(300, 12, 1200));
  assert.equal(rest.length, 0);
  assert.deepEqual(f, { active: true, bonus: 300, base: 300 });
});

test('leaves out unmarked fights, other monsters and zones, and the 1,000 limit', () => {
  const lines = [
    ...fight(300, 0, 999),
    ...fight(300, 0, 900, { mark: false }), // a mark serves one adventure
    ...fight(300, 0, 1000),
    ...fight(300, 0, 900, { foe: 'Knob Goblin Embezzler' }),
    ...fight(300, 0, 900, { zone: 'Noob Cave' }),
  ];
  assert.equal(readLines(lines).length, 1);
});

test('tells a paid effect from an unpaid one', () => {
  const off = sample(60, 200, 0, 200);
  assert.equal(judge(readLines([...off, ...sample(60, 250, 30, 250)])).verdict, 'paid');
  const unpaid = judge(readLines([...off, ...sample(60, 250, 30, 200)]));
  assert.equal(unpaid.verdict, 'not paid');
  assert.match(format(unpaid), /an unpaid effect would show 14\.3%/);
});

test('is undecided on a small sample or a high bonus', () => {
  assert.equal(judge(readLines(sample(20, 200, 0, 200))).verdict, 'undecided');
  assert.equal(judge(readLines([...sample(5, 200, 0, 200), ...sample(5, 250, 30, 250)])).verdict, 'undecided');
  const high = judge(readLines([...sample(60, 1700, 0, 1700), ...sample(60, 1750, 30, 1750)]));
  assert.equal(high.verdict, 'undecided');
  assert.match(high.why, /needs about \d+ fights each way/);
});
