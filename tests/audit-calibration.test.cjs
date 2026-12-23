'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync } = require('node:child_process');

const cal = require('../tools/audit-calibration.cjs');

const NOW = 1_765_400_000; // 2025-12-10T20:53:20Z (deterministic fixture clock)

test('calibrates complete modeled values against fresh observed measurements', () => {
  const report = cal.calibrateReport({
    entries: [
      {
        source: 'forced.nc.rift',
        modeled: 15000,
        modeledKnown: true,
        observed: 15750,
        observedKnown: true,
        samples: 8,
        measuredAt: NOW - 2 * 86400,
        evidence: 'sessions/Tquilla_20261203.txt',
      },
      {
        source: 'turns.paid.barf',
        modeled: 4500,
        modeledKnown: true,
        observed: 4592,
        observedKnown: true,
        samples: 6,
        measuredAt: NOW - 5 * 86400,
        evidence: 'docs/resource-ledger.md#measured-turn-value',
      },
    ],
  }, { nowSeconds: NOW, maxAgeDays: 30, minSamples: 3, driftThresholdPct: 15 });

  assert.equal(report.readOnly, true);
  assert.equal(report.counts.total, 2);
  assert.equal(report.counts.comparable, 2);
  assert.equal(report.counts.calibrated, 2);
  assert.equal(report.counts.driftWarnings, 0);

  const rift = report.entries[0];
  assert.equal(rift.comparable, true);
  assert.equal(rift.status, 'calibrated');
  assert.equal(rift.delta, 750);
  assert.ok(Math.abs(rift.ratio - 1.05) < 1e-9);
  assert.equal(rift.drifted, false);
});

test('flags significant calibration drift without fabricating overrides', () => {
  const report = cal.calibrateReport({
    entries: [
      {
        source: 'forced.nc.rift',
        modeled: 15000,
        observed: 10500,
        samples: 5,
        measuredAt: NOW - 86400,
        evidence: 'sessions/sample.txt',
      },
    ],
  }, { nowSeconds: NOW, maxAgeDays: 30, minSamples: 3, driftThresholdPct: 15 });

  assert.equal(report.counts.comparable, 1);
  assert.equal(report.counts.driftWarnings, 1);
  assert.equal(report.entries[0].status, 'drift-warning');
  assert.equal(report.entries[0].delta, -4500);
  assert.equal(report.entries[0].drifted, true);
});

test('keeps bounded, pruned, and unmodeled comparisons explicitly unknown', () => {
  const report = cal.calibrateReport({
    entries: [
      {
        source: 'pool.bounded',
        modeled: 1200,
        bounded: true,
        observed: 1200,
        samples: 5,
        measuredAt: NOW - 3600,
        evidence: 'fixture',
      },
      {
        source: 'pool.pruned',
        modeled: 800,
        pruned: true,
        observed: 800,
        samples: 5,
        measuredAt: NOW - 3600,
        evidence: 'fixture',
      },
      {
        source: 'pool.unmodeled',
        modeled: 0,
        modeledKnown: false,
        observed: 500,
        samples: 5,
        measuredAt: NOW - 3600,
        evidence: 'fixture',
      },
    ],
  }, { nowSeconds: NOW, maxAgeDays: 30, minSamples: 3 });

  assert.equal(report.counts.comparable, 0);
  assert.equal(report.counts.unknownModel, 3);
  for (const row of report.entries) {
    assert.equal(row.comparable, false);
    assert.equal(row.status, 'unknown-model');
    assert.equal(row.delta, null);
  }
});

test('diagnoses missing, stale, future, unverified, under-sampled, and invalid calibration inputs', () => {
  const report = cal.calibrateReport({
    entries: [
      {
        source: 'pool.missing',
        modeled: 1000,
        observed: null,
        samples: 0,
        measuredAt: null,
        evidence: '',
      },
      {
        source: 'pool.stale',
        modeled: 1000,
        observed: 1050,
        samples: 4,
        measuredAt: NOW - 31 * 86400,
        evidence: 'old-log',
      },
      {
        source: 'pool.future',
        modeled: 1000,
        observed: 1050,
        samples: 4,
        measuredAt: NOW + 60,
        evidence: 'clock-skew',
      },
      {
        source: 'pool.noevidence',
        modeled: 1000,
        observed: 1050,
        samples: 4,
        measuredAt: NOW - 60,
        evidence: '   ',
      },
      {
        source: 'pool.fewsamples',
        modeled: 1000,
        observed: 1050,
        samples: 2,
        measuredAt: NOW - 60,
        evidence: 'short-sample',
      },
      {
        source: 'pool.huge',
        modeled: 1000,
        observed: cal.MAX_BOUND + 1,
        samples: 5,
        measuredAt: NOW - 60,
        evidence: 'overflow',
      },
      {
        source: 'bad source with spaces',
        modeled: 1000,
        observed: 1000,
        samples: 5,
        measuredAt: NOW - 60,
        evidence: 'bad-id',
      },
    ],
  }, { nowSeconds: NOW, maxAgeDays: 30, minSamples: 3 });

  assert.equal(report.counts.comparable, 0);
  assert.equal(report.counts.missingMeasurement, 1);
  assert.equal(report.counts.staleOrUnverified, 3);
  assert.equal(report.counts.insufficientSamples, 1);
  assert.equal(report.counts.invalidOrOutOfBounds, 2);

  const bySource = Object.fromEntries(report.entries.map(e => [e.source, e]));
  assert.equal(bySource['pool.missing'].status, 'missing-measurement');
  assert.equal(bySource['pool.stale'].status, 'stale-or-unverified');
  assert.equal(bySource['pool.future'].status, 'stale-or-unverified');
  assert.equal(bySource['pool.noevidence'].status, 'stale-or-unverified');
  assert.equal(bySource['pool.fewsamples'].status, 'insufficient-samples');
  assert.equal(bySource['pool.huge'].status, 'out-of-bounds');
  assert.equal(bySource['bad source with spaces'].status, 'invalid-source');
});

test('computes sensitivity sweeps, detects sign flips, and keeps bounded/unvalued actions unknown', () => {
  const report = cal.calibrateReport({
    entries: [],
    turnValues: [4000, 4500, 5000],
    riftValues: [12000, 15000],
    sensitivity: [
      {
        id: 'paid.borderline',
        directMeat: 0,
        lootValue: 4400,
        liquidationHaircut: 1.0,
        adventureDelta: -1,
      },
      {
        id: 'force.carrier',
        directMeat: 0,
        lootValue: 0,
        forceUnits: 1,
        inputCost: 2000,
      },
      {
        id: 'bounded.route',
        lootValue: 9000,
        bounded: true,
      },
      {
        id: 'unvalued.route',
        lootValue: 9000,
        valued: false,
      },
    ],
  }, { nowSeconds: NOW });

  assert.deepEqual(report.signFlips, ['paid.borderline']);

  const borderline = report.sensitivity[0];
  assert.equal(borderline.known, true);
  assert.equal(borderline.minNet, -600);
  assert.equal(borderline.maxNet, 400);
  assert.equal(borderline.spread, 1000);
  assert.equal(borderline.signFlip, true);

  const carrier = report.sensitivity[1];
  assert.equal(carrier.known, true);
  assert.equal(carrier.minNet, 10000);
  assert.equal(carrier.maxNet, 13000);
  assert.equal(carrier.signFlip, false);

  assert.equal(report.sensitivity[2].known, false);
  assert.equal(report.sensitivity[3].known, false);
});

// scripts/smmAuditCalibration.ash (smmAuditCalibrate) marks a negative modeled
// or observed value out-of-bounds; the offline tool must agree (#465).
test('rejects negative modeled and observed values as out-of-bounds, as the ASH code does', () => {
  const fresh = { samples: 5, measuredAt: NOW - 60, evidence: 'fixture-log' };
  const report = cal.calibrateReport({
    entries: [
      { source: 'pool.negmodel', modeled: -1000, observed: 1000, ...fresh },
      { source: 'pool.negobs', modeled: 1000, observed: -1000, ...fresh },
      { source: 'pool.negboth', modeled: -1000, observed: -1000, ...fresh },
      { source: 'pool.zero', modeled: 0, observed: 0, ...fresh },
    ],
  }, { nowSeconds: NOW, maxAgeDays: 30, minSamples: 3 });

  const bySource = Object.fromEntries(report.entries.map(e => [e.source, e]));
  for (const source of ['pool.negmodel', 'pool.negobs', 'pool.negboth']) {
    assert.equal(bySource[source].status, 'out-of-bounds', source);
    assert.equal(bySource[source].comparable, false, source);
    assert.match(bySource[source].reason, /negative/, source);
  }
  assert.equal(bySource['pool.zero'].status, 'calibrated');
  assert.equal(report.counts.comparable, 1);
  assert.equal(report.counts.calibrated, 1);
  assert.equal(report.counts.driftWarnings, 0);
  assert.equal(report.counts.invalidOrOutOfBounds, 3);

  // The sensitivity terms stay signed: a cost is a negative adventure delta.
  const sens = cal.evaluateSensitivity({ id: 'paid.action', directMeat: 9000, adventureDelta: -1 }, [4500], [15000]);
  assert.equal(sens.known, true);
  assert.equal(sens.minNet, 4500);
});

test('CLI runs read-only on a fixture file and emits valid JSON and text output', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kol-audit-cal-'));
  const fixturePath = path.join(dir, 'calibration.json');
  try {
    fs.writeFileSync(fixturePath, JSON.stringify({
      entries: [
        {
          source: 'forced.nc.rift',
          modeled: 15000,
          observed: 15000,
          samples: 4,
          measuredAt: NOW - 86400,
          evidence: 'fixture-log',
        },
      ],
      sensitivity: [
        { id: 'free.action', directMeat: 1200, adventureDelta: 0 },
      ],
    }), 'utf8');

    const cliPath = path.resolve(__dirname, '../tools/audit-calibration.cjs');
    const jsonOut = execFileSync(process.execPath, [
      cliPath,
      fixturePath,
      '--now', String(NOW),
      '--max-age-days', '14',
      '--min-samples', '3',
      '--json',
    ], { encoding: 'utf8' });
    const parsed = JSON.parse(jsonOut);
    assert.equal(parsed.readOnly, true);
    assert.equal(parsed.counts.calibrated, 1);
    assert.equal(parsed.entries[0].delta, 0);

    const textOut = execFileSync(process.execPath, [
      cliPath,
      fixturePath,
      '--now', String(NOW),
    ], { encoding: 'utf8' });
    assert.match(textOut, /Audit calibration report/);
    assert.match(textOut, /forced\.nc\.rift: \[calibrated\]/);
    assert.match(textOut, /Read-only offline analysis/);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
