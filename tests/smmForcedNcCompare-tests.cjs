'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
const test = require('node:test');

const {
  PROFILES,
  normalizeValuesFilePath,
  compareBundle,
  compareProfile,
  parseValuesTsv,
  formatValuesTsv,
  formatTextReport,
} = require('../tools/compare-forced-nc.cjs');

const NOW = 1800000000;
const DAY = 86400;

function makeRecord(overrides = {}) {
  return {
    measuredAt: NOW - 3600,
    evidence: 'observed-log-2026-12-11',
    sampleCount: 5,
    components: {
      grossRewardMeat: 16000,
      setupCostMeat: 500,
      carrierTurnCostMeat: 0,
      failedAttemptRiskMeat: 500,
      ...(overrides.components || {}),
    },
    ...overrides,
    components: {
      grossRewardMeat: 16000,
      setupCostMeat: 500,
      carrierTurnCostMeat: 0,
      failedAttemptRiskMeat: 500,
      ...(overrides.components || {}),
    },
  };
}

function makeCandidate(id, overrides = {}) {
  return makeRecord({
    id,
    location: 'The Haunted Billiards Room',
    choice: 875,
    option: 1,
    perDay: 1,
    ...overrides,
  });
}

test('covers all 7 independent forced-NC profiles with exact preference prefixes', () => {
  assert.deepEqual(Object.keys(PROFILES).sort(), [
    'avalanche.free',
    'avalanche.kill',
    'avalanche.paid',
    'fiesta',
    'spikes.free',
    'spikes.kill',
    'spikes.paid',
  ]);
  assert.equal(PROFILES.fiesta.prefix, 'smm.forcedNC.');
  assert.equal(PROFILES['spikes.free'].prefix, 'smm.forcedNC.spikes.free.');
  assert.equal(PROFILES['avalanche.paid'].prefix, 'smm.forcedNC.avalanche.paid.');
});

test('selects best valid candidate strictly beating Rift and reports exact net deltas', () => {
  const res = compareProfile(
    {
      profile: 'fiesta',
      valuesFile: 'fiesta-values.txt',
      baseline: makeRecord({
        components: { grossRewardMeat: 16000, setupCostMeat: 500, carrierTurnCostMeat: 0, failedAttemptRiskMeat: 500 },
      }),
      candidates: [
        makeCandidate('lower_target', {
          components: { grossRewardMeat: 15500, setupCostMeat: 300, carrierTurnCostMeat: 0, failedAttemptRiskMeat: 200 },
        }),
        makeCandidate('best_target', {
          location: 'The Haunted Bathroom',
          choice: 105,
          option: 1,
          perDay: 2,
          reportedNetValue: 18250,
          components: { grossRewardMeat: 19000, setupCostMeat: 500, carrierTurnCostMeat: 0, failedAttemptRiskMeat: 250 },
        }),
      ],
    },
    { now: NOW }
  );

  assert.equal(res.valid, true);
  assert.equal(res.baseline.netValue, 15000);
  assert.equal(res.decision, 'override');
  assert.deepEqual(res.winner, { id: 'best_target', netValue: 18250, deltaVsRift: 3250 });
  assert.equal(res.candidates[0].deltaVsRift, 0);
  assert.equal(res.candidates[0].beatsRift, false);
  assert.equal(res.candidates[1].deltaVsRift, 3250);
  assert.equal(res.candidates[1].beatsRift, true);
});

test('tie or below-Rift candidate retains the established Rift route', () => {
  const res = compareProfile(
    {
      profile: 'fiesta',
      baseline: makeRecord({
        components: { grossRewardMeat: 15500, setupCostMeat: 500, carrierTurnCostMeat: 0, failedAttemptRiskMeat: 0 },
      }),
      candidates: [
        makeCandidate('tie_target', {
          components: { grossRewardMeat: 15200, setupCostMeat: 200, carrierTurnCostMeat: 0, failedAttemptRiskMeat: 0 },
        }),
        makeCandidate('worse_target', {
          components: { grossRewardMeat: 14000, setupCostMeat: 200, carrierTurnCostMeat: 0, failedAttemptRiskMeat: 0 },
        }),
      ],
    },
    { now: NOW }
  );

  assert.equal(res.valid, true);
  assert.equal(res.decision, 'retain-rift');
  assert.equal(res.winner, null);
  assert.equal(res.candidates[0].deltaVsRift, 0);
  assert.equal(res.candidates[0].beatsRift, false);
  assert.equal(res.candidates[1].deltaVsRift, -1200);
  assert.equal(res.candidates[1].beatsRift, false);
});

test('rejects stale measurements, future timestamps, and excessive baseline-to-candidate skew', () => {
  const stale = compareProfile(
    {
      profile: 'fiesta',
      baseline: makeRecord({ measuredAt: NOW - 31 * DAY }),
      candidates: [makeCandidate('fresh_cand', { components: { grossRewardMeat: 25000 } })],
    },
    { now: NOW, maxAgeDays: 30 }
  );
  assert.equal(stale.valid, false);
  assert.equal(stale.decision, 'retain-rift');
  assert.match(stale.issues.join(' '), /stale measurement/);

  const future = compareProfile(
    {
      profile: 'fiesta',
      baseline: makeRecord(),
      candidates: [makeCandidate('future_cand', { measuredAt: NOW + 10, components: { grossRewardMeat: 25000 } })],
    },
    { now: NOW }
  );
  assert.equal(future.decision, 'retain-rift');
  assert.equal(future.candidates[0].eligible, false);
  assert.match(future.candidates[0].issues.join(' '), /future/);

  const skewed = compareProfile(
    {
      profile: 'fiesta',
      baseline: makeRecord({ measuredAt: NOW - 15 * DAY }),
      candidates: [makeCandidate('skewed_cand', { measuredAt: NOW - 1 * DAY, components: { grossRewardMeat: 25000 } })],
    },
    { now: NOW, maxAgeDays: 30, maxSkewDays: 7 }
  );
  assert.equal(skewed.valid, true);
  assert.equal(skewed.decision, 'retain-rift');
  assert.equal(skewed.candidates[0].eligible, false);
  assert.match(skewed.candidates[0].issues.join(' '), /skew/);
});

test('rejects incomplete evidence, whitespace evidence, missing components, and reportedNetValue mismatches', () => {
  const res = compareProfile(
    {
      profile: 'spikes.kill',
      baseline: makeRecord({
        components: { grossRewardMeat: 15000, setupCostMeat: 500, carrierTurnCostMeat: 1500, failedAttemptRiskMeat: 0 },
      }),
      candidates: [
        makeCandidate('blank_evidence', { evidence: '   \t ', components: { grossRewardMeat: 22000 } }),
        makeCandidate('no_samples', { sampleCount: 0, components: { grossRewardMeat: 22000 } }),
        makeCandidate('bad_math', {
          reportedNetValue: 25000,
          components: { grossRewardMeat: 22000, setupCostMeat: 500, carrierTurnCostMeat: 1500, failedAttemptRiskMeat: 0 },
        }),
        makeCandidate('missing_cost', {
          components: { grossRewardMeat: 22000, setupCostMeat: 500, carrierTurnCostMeat: undefined, failedAttemptRiskMeat: 0 },
        }),
      ],
    },
    { now: NOW }
  );

  assert.equal(res.decision, 'retain-rift');
  for (const cand of res.candidates) {
    assert.equal(cand.eligible, false);
    assert.ok(cand.issues.length > 0);
  }
  assert.match(res.candidates[0].issues.join(' '), /evidence/);
  assert.match(res.candidates[1].issues.join(' '), /sampleCount/);
  assert.match(res.candidates[2].issues.join(' '), /reportedNetValue/);
  assert.match(res.candidates[3].issues.join(' '), /carrierTurnCostMeat/);
});

test('enforces paid-carrier turn cost and free-carrier carrierKey matching', () => {
  const paidMissingTurnCost = compareProfile(
    {
      profile: 'spikes.paid',
      baseline: makeRecord({
        components: { grossRewardMeat: 15000, setupCostMeat: 0, carrierTurnCostMeat: 4500, failedAttemptRiskMeat: 0 },
      }),
      candidates: [
        makeCandidate('free_looking_paid', {
          components: { grossRewardMeat: 18000, setupCostMeat: 0, carrierTurnCostMeat: 0, failedAttemptRiskMeat: 0 },
        }),
      ],
    },
    { now: NOW }
  );
  assert.equal(paidMissingTurnCost.decision, 'retain-rift');
  assert.match(paidMissingTurnCost.candidates[0].issues.join(' '), /paid-carrier profile must include a positive carrierTurnCostMeat/);

  const paidValid = compareProfile(
    {
      profile: 'avalanche.paid',
      baseline: makeRecord({
        components: { grossRewardMeat: 15500, setupCostMeat: 500, carrierTurnCostMeat: 4500, failedAttemptRiskMeat: 0 },
      }),
      candidates: [
        makeCandidate('paid_winner', {
          components: { grossRewardMeat: 19000, setupCostMeat: 500, carrierTurnCostMeat: 4500, failedAttemptRiskMeat: 200 },
        }),
      ],
    },
    { now: NOW }
  );
  assert.equal(paidValid.decision, 'override');
  assert.deepEqual(paidValid.winner, { id: 'paid_winner', netValue: 13800, deltaVsRift: 3300 });

  const freeEmptyKey = compareProfile(
    {
      profile: 'spikes.free',
      carrierKey: '|0|0|0',
      baseline: makeRecord(),
      candidates: [makeCandidate('cand_a', { components: { grossRewardMeat: 25000 } })],
    },
    { now: NOW }
  );
  assert.equal(freeEmptyKey.valid, false);
  assert.equal(freeEmptyKey.decision, 'retain-rift');
  assert.match(freeEmptyKey.issues.join(' '), /carrierKey/);

  const freeMismatch = compareProfile(
    {
      profile: 'avalanche.free',
      carrierKey: 'freeFunc|12|0|0',
      baseline: makeRecord({ carrierKey: 'freeFunc|12|0|0' }),
      candidates: [makeCandidate('cand_a', { carrierKey: 'otherFunc|12|0|0', components: { grossRewardMeat: 25000 } })],
    },
    { now: NOW }
  );
  assert.equal(freeMismatch.decision, 'retain-rift');
  assert.match(freeMismatch.candidates[0].issues.join(' '), /carrierKey does not match/);
});

test('blocks cross-profile valuesFile reuse and duplicate candidate IDs', () => {
  const bundleReport = compareBundle(
    {
      profiles: [
        {
          profile: 'fiesta',
          valuesFile: 'shared-values.txt',
          baseline: makeRecord(),
          candidates: [makeCandidate('win_a', { components: { grossRewardMeat: 25000 } })],
        },
        {
          profile: 'spikes.kill',
          valuesFile: 'SHARED-VALUES.TXT',
          baseline: makeRecord(),
          candidates: [makeCandidate('win_b', { components: { grossRewardMeat: 25000 } })],
        },
      ],
    },
    { now: NOW }
  );

  for (const p of bundleReport.profiles) {
    assert.equal(p.valid, false);
    assert.equal(p.decision, 'retain-rift');
    assert.equal(p.winner, null);
    assert.match(p.issues.join(' '), /shared across profiles/);
  }

  const dup = compareProfile(
    {
      profile: 'fiesta',
      baseline: makeRecord(),
      candidates: [
        makeCandidate('same_id', { components: { grossRewardMeat: 20000 } }),
        makeCandidate('same_id', { components: { grossRewardMeat: 25000 } }),
      ],
    },
    { now: NOW }
  );
  assert.equal(dup.candidates[0].eligible, true);
  assert.equal(dup.candidates[1].eligible, false);
  assert.match(dup.candidates[1].issues.join(' '), /duplicate candidate id/);
});

test('formats eligible rows as KoLmafia TSV and validates TSV schema strictly', () => {
  const res = compareProfile(
    {
      profile: 'fiesta',
      valuesFile: 'fiesta-values.txt',
      baseline: makeRecord({
        components: { grossRewardMeat: 15000, setupCostMeat: 0, carrierTurnCostMeat: 0, failedAttemptRiskMeat: 0 },
      }),
      candidates: [
        makeCandidate('billiards', {
          location: 'The Haunted Billiards Room',
          choice: 875,
          option: 1,
          perDay: 1,
          components: { grossRewardMeat: 19500, setupCostMeat: 500, carrierTurnCostMeat: 0, failedAttemptRiskMeat: 0 },
        }),
      ],
    },
    { now: NOW }
  );

  const tsv = formatValuesTsv(res);
  assert.equal(
    tsv,
    `billiards\tThe Haunted Billiards Room\t875\t1\t1\t19000\t${NOW - 3600}\tobserved-log-2026-12-11`
  );

  const parsed = parseValuesTsv(tsv, { now: NOW, maxAgeDays: 30 });
  assert.equal(parsed.valid, true);
  assert.equal(parsed.rows.length, 1);
  assert.equal(parsed.rows[0].netValue, 19000);

  const badTsv = parseValuesTsv(
    `bad id\tThe Haunted Billiards Room\t0\t1\t101\t-5\t${NOW + 50}\t   `,
    { now: NOW, maxAgeDays: 30 }
  );
  assert.equal(badTsv.valid, false);
  assert.equal(badTsv.errors.length, 1);
  assert.match(badTsv.errors[0], /invalid identifier/);
  assert.match(badTsv.errors[0], /invalid choice/);
  assert.match(badTsv.errors[0], /invalid per_day/);
  assert.match(badTsv.errors[0], /invalid net_value/);
  assert.match(badTsv.errors[0], /future/);
  assert.match(badTsv.errors[0], /evidence/);
});

test('CLI smoke test reports readable summary and JSON without fabricating data', () => {
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'forced-nc-test-'));
  try {
    const inputPath = path.join(tmpDir, 'sample.json');
    fs.writeFileSync(
      inputPath,
      JSON.stringify({
        profiles: [
          {
            profile: 'fiesta',
            valuesFile: 'fiesta-only.txt',
            baseline: makeRecord({
              components: { grossRewardMeat: 15500, setupCostMeat: 500, carrierTurnCostMeat: 0, failedAttemptRiskMeat: 0 },
            }),
            candidates: [
              makeCandidate('billiards', {
                components: { grossRewardMeat: 18500, setupCostMeat: 500, carrierTurnCostMeat: 0, failedAttemptRiskMeat: 0 },
              }),
            ],
          },
        ],
      }),
      'utf8'
    );

    const toolPath = path.join(__dirname, '../tools/compare-forced-nc.cjs');
    const jsonOut = execFileSync(process.execPath, [toolPath, inputPath, '--now', String(NOW), '--json'], {
      encoding: 'utf8',
    });
    const parsed = JSON.parse(jsonOut);
    assert.equal(parsed.profiles[0].decision, 'override');
    assert.equal(parsed.profiles[0].winner.deltaVsRift, 3000);

    const textOut = formatTextReport(parsed);
    assert.match(textOut, /Decision: OVERRIDE -> billiards \(\+3000 Meat vs Rift\)/);
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
});

test('normalizes valuesFile path aliases and rejects escaping paths across profiles', () => {
  assert.equal(normalizeValuesFilePath('fiesta.txt'), 'fiesta.txt');
  assert.equal(normalizeValuesFilePath('./fiesta.txt'), 'fiesta.txt');
  assert.equal(normalizeValuesFilePath('data\\FIESTA.TXT'), 'fiesta.txt');
  assert.equal(normalizeValuesFilePath('sub/../data/./fiesta.txt'), 'fiesta.txt');
  assert.equal(normalizeValuesFilePath('../outside.txt'), '');

  const aliased = compareBundle(
    {
      profiles: [
        {
          profile: 'fiesta',
          valuesFile: 'fiesta.txt',
          baseline: makeRecord(),
          candidates: [makeCandidate('win_a', { components: { grossRewardMeat: 25000 } })],
        },
        {
          profile: 'spikes.kill',
          valuesFile: './fiesta.txt',
          baseline: makeRecord(),
          candidates: [makeCandidate('win_b', { components: { grossRewardMeat: 25000 } })],
        },
        {
          profile: 'avalanche.kill',
          valuesFile: 'data\\sub\\..\\FIESTA.TXT',
          baseline: makeRecord(),
          candidates: [makeCandidate('win_c', { components: { grossRewardMeat: 25000 } })],
        },
      ],
    },
    { now: NOW }
  );
  for (const p of aliased.profiles) {
    assert.equal(p.valid, false);
    assert.equal(p.decision, 'retain-rift');
    assert.equal(p.winner, null);
    assert.match(p.issues.join(' '), /shared across profiles/);
  }

  const escaping = compareProfile(
    {
      profile: 'fiesta',
      valuesFile: '../outside.txt',
      baseline: makeRecord(),
      candidates: [makeCandidate('win_a', { components: { grossRewardMeat: 25000 } })],
    },
    { now: NOW }
  );
  assert.equal(escaping.valid, false);
  assert.equal(escaping.decision, 'retain-rift');
  assert.match(escaping.issues.join(' '), /escapes the data directory/);
});

test('rejects embedded tabs and newlines in evidence and location so TSV export stays valid', () => {
  const res = compareProfile(
    {
      profile: 'fiesta',
      valuesFile: 'fiesta-only.txt',
      baseline: makeRecord(),
      candidates: [
        makeCandidate('nl_evidence', {
          evidence: 'log part one\nlog part two',
          components: { grossRewardMeat: 25000 },
        }),
        makeCandidate('tab_evidence', {
          evidence: 'col1\tcol2',
          components: { grossRewardMeat: 25000 },
        }),
        makeCandidate('tab_location', {
          location: 'The Haunted\tBilliards Room',
          components: { grossRewardMeat: 25000 },
        }),
      ],
    },
    { now: NOW }
  );
  assert.equal(res.decision, 'retain-rift');
  assert.equal(formatValuesTsv(res), '');
  assert.match(res.candidates[0].issues.join(' '), /tabs or newlines/);
  assert.match(res.candidates[1].issues.join(' '), /tabs or newlines/);
  assert.match(res.candidates[2].issues.join(' '), /tabs or newlines/);

  const badBaseline = compareProfile(
    {
      profile: 'fiesta',
      baseline: makeRecord({ evidence: 'rift\r\nlog' }),
      candidates: [makeCandidate('clean_cand', { components: { grossRewardMeat: 25000 } })],
    },
    { now: NOW }
  );
  assert.equal(badBaseline.valid, false);
  assert.equal(badBaseline.decision, 'retain-rift');
  assert.match(badBaseline.issues.join(' '), /tabs or newlines/);
});

test('rejects duplicate profile entries in a bundle', () => {
  const dupBundle = compareBundle(
    {
      profiles: [
        {
          profile: 'fiesta',
          valuesFile: 'fiesta-1.txt',
          baseline: makeRecord(),
          candidates: [makeCandidate('cand_1', { components: { grossRewardMeat: 25000 } })],
        },
        {
          profile: 'fiesta',
          valuesFile: 'fiesta-2.txt',
          baseline: makeRecord(),
          candidates: [makeCandidate('cand_2', { components: { grossRewardMeat: 26000 } })],
        },
      ],
    },
    { now: NOW }
  );
  for (const p of dupBundle.profiles) {
    assert.equal(p.valid, false);
    assert.equal(p.decision, 'retain-rift');
    assert.match(p.issues.join(' '), /duplicate profile entry/);
  }
});
