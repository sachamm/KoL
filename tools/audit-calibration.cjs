#!/usr/bin/env node
'use strict';

// Read-only offline audit value calibration, stale/missing measurement
// diagnostics, and parameter sensitivity checks.
// Never logs in, never mutates KoLmafia preferences, and never fabricates
// live section 7 measurements.

const fs = require('node:fs');

const MAX_BOUND = 1_000_000_000;
const MAX_AGE_DAYS_LIMIT = 365;
const SOURCE_ID_RE = /^[A-Za-z0-9._:-]+$/;

function isFiniteNonNegative(value) {
  return typeof value === 'number' && Number.isFinite(value) && value >= 0 && value <= MAX_BOUND;
}

// Signed: for the sensitivity terms only. A modeled or observed audit value is
// never negative; scripts/smmAuditCalibration.ash (smmAuditCalibrate) rejects one.
function isFiniteBounded(value) {
  return typeof value === 'number' && Number.isFinite(value) && value >= -MAX_BOUND && value <= MAX_BOUND;
}

function parseTimestampSeconds(value) {
  if (typeof value === 'number' && Number.isFinite(value) && Number.isInteger(value) && value > 0) {
    return value;
  }
  if (typeof value === 'string' && value.trim() !== '') {
    const trimmed = value.trim();
    if (/^[0-9]+$/.test(trimmed)) {
      const asInt = Number(trimmed);
      return Number.isSafeInteger(asInt) && asInt > 0 ? asInt : null;
    }
    const ms = Date.parse(trimmed);
    if (Number.isFinite(ms) && ms > 0) {
      return Math.floor(ms / 1000);
    }
  }
  return null;
}

function isMeasurementFresh(measuredAt, nowSeconds, maxAgeDays, evidence) {
  const ts = parseTimestampSeconds(measuredAt);
  if (ts === null) return { fresh: false, reason: 'missing or malformed measurement timestamp' };
  if (!Number.isFinite(nowSeconds) || nowSeconds <= 0) {
    return { fresh: false, reason: 'invalid reference timestamp' };
  }
  if (!Number.isInteger(maxAgeDays) || maxAgeDays < 1 || maxAgeDays > MAX_AGE_DAYS_LIMIT) {
    return { fresh: false, reason: 'maxAgeDays must be an integer between 1 and 365' };
  }
  if (typeof evidence !== 'string' || evidence.trim() === '') {
    return { fresh: false, reason: 'missing measurement evidence reference' };
  }
  if (ts > nowSeconds) {
    return { fresh: false, reason: 'measurement timestamp is in the future' };
  }
  const ageSeconds = nowSeconds - ts;
  if (ageSeconds > maxAgeDays * 86400) {
    return { fresh: false, ageDays: ageSeconds / 86400, reason: `measurement is stale (${(ageSeconds / 86400).toFixed(1)}d > ${maxAgeDays}d)` };
  }
  return { fresh: true, ageDays: ageSeconds / 86400, reason: '' };
}

function evaluateEntry(entry, options) {
  const nowSeconds = options.nowSeconds;
  const maxAgeDays = options.maxAgeDays;
  const minSamples = options.minSamples;
  const driftThresholdPct = options.driftThresholdPct;

  const source = entry && typeof entry.source === 'string' ? entry.source.trim() : '';
  if (!source || !SOURCE_ID_RE.test(source)) {
    return {
      source: source || '(invalid)',
      comparable: false,
      status: 'invalid-source',
      delta: null,
      relativeDelta: null,
      ratio: null,
      drifted: false,
      reason: 'source identifier is empty or malformed',
    };
  }

  if (entry.bounded === true || entry.pruned === true || entry.modeledKnown === false) {
    return {
      source,
      comparable: false,
      status: 'unknown-model',
      delta: null,
      relativeDelta: null,
      ratio: null,
      drifted: false,
      reason: entry.bounded || entry.pruned
        ? 'modeled comparison is bounded or pruned; stays unknown'
        : 'modeled audit value is unknown',
    };
  }

  if (!isFiniteNonNegative(entry.modeled)) {
    return {
      source,
      comparable: false,
      status: 'out-of-bounds',
      delta: null,
      relativeDelta: null,
      ratio: null,
      drifted: false,
      reason: 'modeled value is missing, non-finite, negative, or outside supported bounds',
    };
  }

  if (entry.observedKnown === false || entry.observed === null || entry.observed === undefined) {
    return {
      source,
      comparable: false,
      status: 'missing-measurement',
      delta: null,
      relativeDelta: null,
      ratio: null,
      drifted: false,
      reason: 'observed measurement is absent; awaits section 7 evidence',
    };
  }

  if (!isFiniteNonNegative(entry.observed)) {
    return {
      source,
      comparable: false,
      status: 'out-of-bounds',
      delta: null,
      relativeDelta: null,
      ratio: null,
      drifted: false,
      reason: 'observed value is non-finite, negative, or outside supported bounds',
    };
  }

  const samples = entry.samples;
  if (!Number.isInteger(samples) || samples < minSamples) {
    return {
      source,
      comparable: false,
      status: 'insufficient-samples',
      delta: null,
      relativeDelta: null,
      ratio: null,
      drifted: false,
      reason: `sample count (${samples ?? 'missing'}) is below minimum (${minSamples})`,
    };
  }

  const freshness = isMeasurementFresh(entry.measuredAt, nowSeconds, maxAgeDays, entry.evidence);
  if (!freshness.fresh) {
    return {
      source,
      comparable: false,
      status: 'stale-or-unverified',
      delta: null,
      relativeDelta: null,
      ratio: null,
      drifted: false,
      reason: freshness.reason,
    };
  }

  const delta = entry.observed - entry.modeled;
  const ratio = entry.modeled !== 0 ? entry.observed / entry.modeled : (entry.observed === 0 ? 1 : null);
  const relativeDelta = entry.modeled !== 0 ? delta / Math.abs(entry.modeled) : (entry.observed === 0 ? 0 : null);
  const drifted = relativeDelta === null
    ? entry.observed !== 0
    : Math.abs(relativeDelta) * 100 > driftThresholdPct;

  return {
    source,
    comparable: true,
    status: drifted ? 'drift-warning' : 'calibrated',
    modeled: entry.modeled,
    observed: entry.observed,
    delta,
    relativeDelta,
    ratio,
    ageDays: freshness.ageDays,
    samples,
    evidence: entry.evidence.trim(),
    drifted,
    reason: drifted
      ? `observed differs from modeled by ${(relativeDelta === null ? 100 : Math.abs(relativeDelta) * 100).toFixed(1)}% (threshold ${driftThresholdPct}%)`
      : 'observed measurement within calibration tolerance',
  };
}

function evaluateSensitivity(action, turnValues, riftValues) {
  const id = action && typeof action.id === 'string' ? action.id.trim() : '';
  if (!id || !SOURCE_ID_RE.test(id)) {
    return { id: id || '(invalid)', known: false, signFlip: false, points: [], reason: 'invalid action id' };
  }
  if (action.bounded === true || action.pruned === true || action.valued === false) {
    return {
      id,
      known: false,
      signFlip: false,
      points: [],
      reason: action.bounded || action.pruned ? 'bounded or pruned model stays unknown' : 'action is unvalued',
    };
  }
  const directMeat = action.directMeat ?? 0;
  const lootValue = action.lootValue ?? 0;
  const avoidedCost = action.avoidedCost ?? 0;
  const inputCost = action.inputCost ?? 0;
  const displacedValue = action.displacedValue ?? 0;
  const futureCost = action.futureCost ?? 0;
  const adventureDelta = action.adventureDelta ?? 0;
  const forceUnits = action.forceUnits ?? 0;
  const liquidationHaircut = action.liquidationHaircut ?? 1;

  const numericInputs = [
    directMeat, lootValue, avoidedCost, inputCost, displacedValue, futureCost, adventureDelta, forceUnits,
  ];
  if (!numericInputs.every(isFiniteBounded) || typeof liquidationHaircut !== 'number' || !Number.isFinite(liquidationHaircut) || liquidationHaircut < 0 || liquidationHaircut > 1) {
    return { id, known: false, signFlip: false, points: [], reason: 'invalid or out-of-bounds sensitivity parameters' };
  }

  const turns = Array.isArray(turnValues) && turnValues.length > 0 ? turnValues : [4500];
  const rifts = Array.isArray(riftValues) && riftValues.length > 0 ? riftValues : [15000];
  const points = [];
  let minNet = Infinity;
  let maxNet = -Infinity;
  let hasPositive = false;
  let hasNegative = false;

  for (const tv of turns) {
    if (!isFiniteNonNegative(tv)) continue;
    for (const rv of rifts) {
      if (!isFiniteNonNegative(rv)) continue;
      const net = directMeat + (lootValue * liquidationHaircut) + avoidedCost
        + (adventureDelta * tv) + (forceUnits * rv)
        - inputCost - displacedValue - futureCost;
      points.push({ turnValue: tv, riftValue: rv, net });
      if (net < minNet) minNet = net;
      if (net > maxNet) maxNet = net;
      if (net > 0) hasPositive = true;
      if (net < 0) hasNegative = true;
    }
  }

  if (points.length === 0) {
    return { id, known: false, signFlip: false, points: [], reason: 'no valid sensitivity grid points' };
  }

  return {
    id,
    known: true,
    minNet,
    maxNet,
    spread: maxNet - minNet,
    signFlip: hasPositive && hasNegative,
    points,
    reason: hasPositive && hasNegative ? 'net value changes sign across parameter grid' : 'sign stable across parameter grid',
  };
}

function calibrateReport(input, opts = {}) {
  if (!input || typeof input !== 'object') {
    throw new Error('Calibration input must be a JSON object.');
  }
  const nowSeconds = opts.nowSeconds !== undefined
    ? opts.nowSeconds
    : (parseTimestampSeconds(input.now) ?? Math.floor(Date.now() / 1000));
  const maxAgeDays = opts.maxAgeDays !== undefined ? opts.maxAgeDays : (input.maxAgeDays ?? 30);
  const minSamples = opts.minSamples !== undefined ? opts.minSamples : (input.minSamples ?? 3);
  const driftThresholdPct = opts.driftThresholdPct !== undefined ? opts.driftThresholdPct : (input.driftThresholdPct ?? 15);

  if (!Number.isInteger(maxAgeDays) || maxAgeDays < 1 || maxAgeDays > MAX_AGE_DAYS_LIMIT) {
    throw new Error('maxAgeDays must be an integer between 1 and 365.');
  }
  if (!Number.isInteger(minSamples) || minSamples < 1) {
    throw new Error('minSamples must be a positive integer.');
  }
  if (typeof driftThresholdPct !== 'number' || !Number.isFinite(driftThresholdPct) || driftThresholdPct < 0) {
    throw new Error('driftThresholdPct must be a non-negative finite number.');
  }

  const rawEntries = Array.isArray(input.entries) ? input.entries : [];
  const entries = rawEntries.map(entry => evaluateEntry(entry, {
    nowSeconds,
    maxAgeDays,
    minSamples,
    driftThresholdPct,
  }));

  const turnValues = opts.turnValues || input.turnValues || [4000, 4500, 5000];
  const riftValues = opts.riftValues || input.riftValues || [15000];
  const rawSensitivity = Array.isArray(input.sensitivity) ? input.sensitivity : [];
  const sensitivity = rawSensitivity.map(action => evaluateSensitivity(action, turnValues, riftValues));

  const counts = {
    total: entries.length,
    comparable: 0,
    calibrated: 0,
    driftWarnings: 0,
    unknownModel: 0,
    missingMeasurement: 0,
    staleOrUnverified: 0,
    insufficientSamples: 0,
    invalidOrOutOfBounds: 0,
  };

  for (const row of entries) {
    if (row.comparable) counts.comparable += 1;
    switch (row.status) {
      case 'calibrated': counts.calibrated += 1; break;
      case 'drift-warning': counts.driftWarnings += 1; break;
      case 'unknown-model': counts.unknownModel += 1; break;
      case 'missing-measurement': counts.missingMeasurement += 1; break;
      case 'stale-or-unverified': counts.staleOrUnverified += 1; break;
      case 'insufficient-samples': counts.insufficientSamples += 1; break;
      default: counts.invalidOrOutOfBounds += 1; break;
    }
  }

  return {
    readOnly: true,
    nowSeconds,
    maxAgeDays,
    minSamples,
    driftThresholdPct,
    counts,
    entries,
    sensitivity,
    signFlips: sensitivity.filter(s => s.known && s.signFlip).map(s => s.id),
  };
}

function formatTextReport(report) {
  const lines = [];
  lines.push(`Audit calibration report (read-only; maxAge=${report.maxAgeDays}d, minSamples=${report.minSamples}, drift=${report.driftThresholdPct}%)`);
  const c = report.counts;
  lines.push(`Summary: ${c.comparable}/${c.total} comparable (${c.calibrated} calibrated, ${c.driftWarnings} drift warnings); ${c.unknownModel} unknown/bounded models, ${c.missingMeasurement} missing measurements, ${c.staleOrUnverified} stale/unverified, ${c.insufficientSamples} insufficient samples, ${c.invalidOrOutOfBounds} invalid/out-of-bounds.`);
  for (const row of report.entries) {
    if (row.comparable) {
      const sign = row.delta >= 0 ? '+' : '';
      const pct = row.relativeDelta === null ? 'n/a' : `${(row.relativeDelta * 100).toFixed(1)}%`;
      lines.push(`  ${row.source}: [${row.status}] modeled=${row.modeled} observed=${row.observed} delta=${sign}${row.delta.toFixed(1)} (${pct}) samples=${row.samples} evidence=${row.evidence}`);
    } else {
      lines.push(`  ${row.source}: [${row.status}] unknown — ${row.reason}`);
    }
  }
  if (report.sensitivity.length > 0) {
    lines.push('Sensitivity checks:');
    for (const s of report.sensitivity) {
      if (!s.known) {
        lines.push(`  ${s.id}: [unknown] ${s.reason}`);
      } else {
        lines.push(`  ${s.id}: min=${s.minNet.toFixed(1)} max=${s.maxNet.toFixed(1)} spread=${s.spread.toFixed(1)}${s.signFlip ? ' [SIGN FLIP]' : ''}`);
      }
    }
  }
  lines.push('Read-only offline analysis. No account preferences, reservations, or live game state were read or modified.');
  return lines.join('\n');
}

function parseNumberList(raw, flag) {
  const values = raw.split(',').map(part => Number(part.trim()));
  if (values.length === 0 || values.some(v => !isFiniteNonNegative(v))) {
    throw new Error(`${flag} must be a comma-separated list of non-negative numbers.`);
  }
  return values;
}

function parseCliArgs(argv) {
  const opts = { json: false };
  let filePath = null;
  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    if (arg === '--json') {
      opts.json = true;
    } else if (arg === '--now' && i + 1 < argv.length) {
      const ts = parseTimestampSeconds(argv[++i]);
      if (ts === null) throw new Error('--now must be a positive Unix epoch or ISO date.');
      opts.nowSeconds = ts;
    } else if (arg === '--max-age-days' && i + 1 < argv.length) {
      opts.maxAgeDays = Number(argv[++i]);
    } else if (arg === '--min-samples' && i + 1 < argv.length) {
      opts.minSamples = Number(argv[++i]);
    } else if (arg === '--drift-pct' && i + 1 < argv.length) {
      opts.driftThresholdPct = Number(argv[++i]);
    } else if (arg === '--turn-values' && i + 1 < argv.length) {
      opts.turnValues = parseNumberList(argv[++i], '--turn-values');
    } else if (arg === '--rift-values' && i + 1 < argv.length) {
      opts.riftValues = parseNumberList(argv[++i], '--rift-values');
    } else if (!arg.startsWith('-') && !filePath) {
      filePath = arg;
    } else {
      throw new Error(`Unknown or incomplete argument: ${arg}`);
    }
  }
  if (!filePath) {
    throw new Error('Usage: node tools/audit-calibration.cjs <calibration.json> [--now <epoch|iso>] [--max-age-days <n>] [--min-samples <n>] [--drift-pct <n>] [--turn-values <a,b,c>] [--rift-values <a,b>] [--json]');
  }
  return { filePath, opts };
}

function main(argv) {
  const { filePath, opts } = parseCliArgs(argv);
  const raw = fs.readFileSync(filePath, 'utf8');
  const data = JSON.parse(raw);
  const report = calibrateReport(data, opts);
  if (opts.json) {
    process.stdout.write(`${JSON.stringify(report, null, 2)}\n`);
  } else {
    process.stdout.write(`${formatTextReport(report)}\n`);
  }
  return report;
}

if (require.main === module) {
  try {
    main(process.argv.slice(2));
  } catch (err) {
    process.stderr.write(`Error: ${err.message}\n`);
    process.exitCode = 1;
  }
}

module.exports = {
  MAX_BOUND,
  MAX_AGE_DAYS_LIMIT,
  parseTimestampSeconds,
  isMeasurementFresh,
  evaluateEntry,
  evaluateSensitivity,
  calibrateReport,
  formatTextReport,
  parseCliArgs,
};
