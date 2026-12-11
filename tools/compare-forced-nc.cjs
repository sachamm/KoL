#!/usr/bin/env node
'use strict';

/**
 * Offline forced-noncombat measurement validator and Rift comparator.
 *
 * Validates observed full-chain measurement records against the Shadow Rift
 * baseline for each independent forced-NC profile (Fiesta Exits and the six
 * Spikolodon spikes / McHugeLarge Avalanche carrier profiles) without
 * fabricating any live game measurements.
 *
 * Usage:
 *   node tools/compare-forced-nc.cjs <measurements.json> [--now <unix-sec>] [--max-age-days <N>] [--max-skew-days <N>] [--json] [--tsv <profile>]
 *   node tools/compare-forced-nc.cjs --validate-tsv <values.txt> [--now <unix-sec>] [--max-age-days <N>] [--json]
 */

const fs = require('node:fs');

const SECONDS_PER_DAY = 86400;
const MAX_VALUE_MEAT = 1000000000;
const DEFAULT_MAX_AGE_DAYS = 30;
const MAX_AGE_CAP_DAYS = 365;
const DEFAULT_MAX_SKEW_DAYS = 7;
const IDENTIFIER_RE = /^[A-Za-z0-9._-]+$/;
const TSV_DELIMITER_RE = /[\t\r\n]/;

const PROFILES = Object.freeze({
  fiesta: {
    id: 'fiesta',
    prefix: 'smm.forcedNC.',
    source: 'fiesta',
    carrierKind: 'fiesta',
    requiresCarrierKey: false,
    requiresPaidTurnCost: false,
  },
  'spikes.free': {
    id: 'spikes.free',
    prefix: 'smm.forcedNC.spikes.free.',
    source: 'spikes',
    carrierKind: 'free',
    requiresCarrierKey: true,
    requiresPaidTurnCost: false,
  },
  'spikes.kill': {
    id: 'spikes.kill',
    prefix: 'smm.forcedNC.spikes.kill.',
    source: 'spikes',
    carrierKind: 'kill',
    requiresCarrierKey: false,
    requiresPaidTurnCost: false,
  },
  'spikes.paid': {
    id: 'spikes.paid',
    prefix: 'smm.forcedNC.spikes.paid.',
    source: 'spikes',
    carrierKind: 'paid',
    requiresCarrierKey: false,
    requiresPaidTurnCost: true,
  },
  'avalanche.free': {
    id: 'avalanche.free',
    prefix: 'smm.forcedNC.avalanche.free.',
    source: 'avalanche',
    carrierKind: 'free',
    requiresCarrierKey: true,
    requiresPaidTurnCost: false,
  },
  'avalanche.kill': {
    id: 'avalanche.kill',
    prefix: 'smm.forcedNC.avalanche.kill.',
    source: 'avalanche',
    carrierKind: 'kill',
    requiresCarrierKey: false,
    requiresPaidTurnCost: false,
  },
  'avalanche.paid': {
    id: 'avalanche.paid',
    prefix: 'smm.forcedNC.avalanche.paid.',
    source: 'avalanche',
    carrierKind: 'paid',
    requiresCarrierKey: false,
    requiresPaidTurnCost: true,
  },
});

function trimString(value) {
  return typeof value === 'string' ? value.trim() : '';
}

function hasTsvDelimiter(value) {
  return typeof value === 'string' && TSV_DELIMITER_RE.test(value);
}

function normalizeValuesFilePath(raw) {
  if (typeof raw !== 'string' || hasTsvDelimiter(raw)) return '';
  const clean = raw.trim().toLowerCase().replace(/\\/g, '/');
  if (clean === '') return '';
  const stack = [];
  for (const part of clean.split('/')) {
    if (part === '' || part === '.') continue;
    if (part === '..') {
      if (stack.length === 0) return '';
      stack.pop();
      continue;
    }
    stack.push(part);
  }
  if (stack.length === 0) return '';
  const normalized = stack[0] === 'data' && stack.length > 1 ? stack.slice(1) : stack;
  return normalized.join('/');
}

function isFiniteNonNegative(value) {
  return typeof value === 'number' && Number.isFinite(value) && value >= 0;
}

function isPositiveInteger(value) {
  return typeof value === 'number' && Number.isInteger(value) && value > 0;
}

function roundMeat(value) {
  return Math.round(value * 100) / 100;
}

function normalizeLimits(options = {}) {
  const now = options.now !== undefined ? options.now : Math.floor(Date.now() / 1000);
  const rawAge = options.maxAgeDays !== undefined ? options.maxAgeDays : DEFAULT_MAX_AGE_DAYS;
  const maxAgeDays = isPositiveInteger(rawAge) ? Math.min(MAX_AGE_CAP_DAYS, rawAge) : 0;
  const rawSkew = options.maxSkewDays !== undefined ? options.maxSkewDays : Math.min(maxAgeDays, DEFAULT_MAX_SKEW_DAYS);
  const maxSkewDays = maxAgeDays > 0 && isPositiveInteger(rawSkew) ? Math.min(maxAgeDays, rawSkew) : 0;
  return { now, maxAgeDays, maxSkewDays };
}

function checkFreshness(measuredAt, now, maxAgeDays, evidence, label) {
  const issues = [];
  if (!isPositiveInteger(now)) {
    issues.push(`${label}: invalid comparison timestamp 'now'`);
  }
  if (!isPositiveInteger(maxAgeDays)) {
    issues.push(`${label}: invalid maxAgeDays`);
  }
  if (!isPositiveInteger(measuredAt)) {
    issues.push(`${label}: measuredAt must be a positive integer Unix timestamp in seconds`);
  } else if (isPositiveInteger(now)) {
    if (measuredAt > now) {
      issues.push(`${label}: measuredAt (${measuredAt}) is in the future relative to now (${now})`);
    } else if (isPositiveInteger(maxAgeDays)) {
      const ageSeconds = now - measuredAt;
      const maxSeconds = Math.min(MAX_AGE_CAP_DAYS, maxAgeDays) * SECONDS_PER_DAY;
      if (ageSeconds > maxSeconds) {
        const ageDays = roundMeat(ageSeconds / SECONDS_PER_DAY);
        issues.push(`${label}: stale measurement (${ageDays}d old > ${maxAgeDays}d limit)`);
      }
    }
  }
  if (trimString(evidence) === '') {
    issues.push(`${label}: evidence reference is required`);
  } else if (hasTsvDelimiter(evidence)) {
    issues.push(`${label}: evidence reference must not contain tabs or newlines`);
  }
  return issues;
}

function evaluateComponents(record, profileDef, label) {
  const issues = [];
  if (!record || typeof record !== 'object') {
    return { netValue: null, issues: [`${label}: measurement object is missing`] };
  }
  if (!isPositiveInteger(record.sampleCount)) {
    issues.push(`${label}: sampleCount must be a positive integer`);
  }
  const c = record.components;
  if (!c || typeof c !== 'object') {
    issues.push(`${label}: full-chain components breakdown is required`);
    return { netValue: null, issues };
  }
  const requiredFields = ['grossRewardMeat', 'setupCostMeat', 'carrierTurnCostMeat', 'failedAttemptRiskMeat'];
  for (const field of requiredFields) {
    if (!isFiniteNonNegative(c[field])) {
      issues.push(`${label}: components.${field} must be a finite number >= 0`);
    }
  }
  const otherCost = c.otherCostMeat === undefined ? 0 : c.otherCostMeat;
  if (!isFiniteNonNegative(otherCost)) {
    issues.push(`${label}: components.otherCostMeat must be a finite number >= 0`);
  }
  if (profileDef.requiresPaidTurnCost && isFiniteNonNegative(c.carrierTurnCostMeat) && c.carrierTurnCostMeat <= 0) {
    issues.push(`${label}: paid-carrier profile must include a positive carrierTurnCostMeat`);
  }
  if (issues.length > 0) {
    return { netValue: null, issues };
  }

  const netValue = roundMeat(
    c.grossRewardMeat - c.setupCostMeat - c.carrierTurnCostMeat - c.failedAttemptRiskMeat - otherCost
  );

  if (record.reportedNetValue !== undefined) {
    if (typeof record.reportedNetValue !== 'number' || !Number.isFinite(record.reportedNetValue)) {
      issues.push(`${label}: reportedNetValue must be a finite number when provided`);
    } else if (Math.abs(record.reportedNetValue - netValue) > 0.01) {
      issues.push(
        `${label}: reportedNetValue (${record.reportedNetValue}) does not match computed full-chain netValue (${netValue})`
      );
    }
  }
  if (netValue < 0 || netValue > MAX_VALUE_MEAT) {
    issues.push(`${label}: computed netValue (${netValue}) is outside [0, ${MAX_VALUE_MEAT}]`);
  }
  return { netValue, issues };
}

function validateCarrierKey(carrierKey, label) {
  const clean = trimString(carrierKey);
  if (clean === '' || clean === '|0|0|0') {
    return `${label}: free-carrier profile requires a non-empty carrierKey (not '|0|0|0')`;
  }
  return null;
}

function compareProfile(entry, options = {}) {
  const { now, maxAgeDays, maxSkewDays } = normalizeLimits(options);
  const profileIssues = [];
  const profileId = entry && typeof entry.profile === 'string' ? trimString(entry.profile) : '';
  const profileDef = PROFILES[profileId] || null;

  if (!profileDef) {
    return {
      profile: profileId || '<missing>',
      prefix: null,
      valid: false,
      decision: 'retain-rift',
      winner: null,
      baseline: null,
      candidates: [],
      issues: [`unsupported profile '${profileId}'`],
    };
  }

  const profileCarrierKey = trimString(entry.carrierKey);
  if (profileDef.requiresCarrierKey) {
    const err = validateCarrierKey(profileCarrierKey, profileId);
    if (err) profileIssues.push(err);
  }
  if (!isPositiveInteger(maxSkewDays)) {
    profileIssues.push(`${profileId}: invalid maxSkewDays`);
  }

  const baselineRecord = entry.baseline;
  const baselineIssues = [];
  let baselineNetValue = null;
  let baselineMeasuredAt = null;
  let baselineEvidence = '';

  const rawValuesFile = entry.valuesFile;
  const normalizedValuesFile =
    rawValuesFile !== undefined && rawValuesFile !== null && trimString(rawValuesFile) !== ''
      ? normalizeValuesFilePath(rawValuesFile)
      : null;
  if (rawValuesFile !== undefined && rawValuesFile !== null && trimString(rawValuesFile) !== '' && !normalizedValuesFile) {
    profileIssues.push(`${profileId}: valuesFile '${rawValuesFile}' is invalid or escapes the data directory`);
  }

  if (!baselineRecord || typeof baselineRecord !== 'object') {
    baselineIssues.push('baseline: Shadow Rift baseline measurement is missing');
  } else {
    baselineMeasuredAt = baselineRecord.measuredAt;
    baselineEvidence = trimString(baselineRecord.evidence);
    baselineIssues.push(...checkFreshness(baselineMeasuredAt, now, maxAgeDays, baselineRecord.evidence, 'baseline'));
    const comp = evaluateComponents(baselineRecord, profileDef, 'baseline');
    baselineNetValue = comp.netValue;
    baselineIssues.push(...comp.issues);
    if (profileDef.requiresCarrierKey && baselineRecord.carrierKey !== undefined) {
      if (trimString(baselineRecord.carrierKey) !== profileCarrierKey) {
        baselineIssues.push('baseline: carrierKey does not match profile carrierKey');
      }
    }
  }

  const baselineValid = baselineIssues.length === 0 && baselineNetValue !== null;
  const seenIds = new Set();
  const rawCandidates = Array.isArray(entry.candidates) ? entry.candidates : [];
  const candidateResults = [];

  for (let i = 0; i < rawCandidates.length; i += 1) {
    const cand = rawCandidates[i];
    const label = cand && trimString(cand.id) ? `candidate[${trimString(cand.id)}]` : `candidate[${i}]`;
    const issues = [];

    if (!cand || typeof cand !== 'object') {
      candidateResults.push({
        id: null,
        eligible: false,
        beatsRift: false,
        netValue: null,
        deltaVsRift: null,
        issues: [`${label}: candidate must be an object`],
      });
      continue;
    }

    const id = trimString(cand.id);
    if (!IDENTIFIER_RE.test(id)) {
      issues.push(`${label}: id must match ${IDENTIFIER_RE}`);
    } else if (seenIds.has(id)) {
      issues.push(`${label}: duplicate candidate id '${id}'`);
    } else {
      seenIds.add(id);
    }

    const location = trimString(cand.location);
    if (location === '' || location.toLowerCase() === 'none') {
      issues.push(`${label}: location is required`);
    } else if (hasTsvDelimiter(cand.location)) {
      issues.push(`${label}: location must not contain tabs or newlines`);
    }
    if (!isPositiveInteger(cand.choice)) {
      issues.push(`${label}: choice must be an integer >= 1`);
    }
    if (!isPositiveInteger(cand.option)) {
      issues.push(`${label}: option must be an integer >= 1`);
    }
    if (!isPositiveInteger(cand.perDay) || cand.perDay > 100) {
      issues.push(`${label}: perDay must be an integer between 1 and 100`);
    }

    const evidence = trimString(cand.evidence);
    issues.push(...checkFreshness(cand.measuredAt, now, maxAgeDays, cand.evidence, label));

    if (profileDef.requiresCarrierKey) {
      const candKey = cand.carrierKey !== undefined ? trimString(cand.carrierKey) : profileCarrierKey;
      if (candKey !== profileCarrierKey) {
        issues.push(`${label}: carrierKey does not match profile carrierKey`);
      }
    }

    const comp = evaluateComponents(cand, profileDef, label);
    issues.push(...comp.issues);

    if (isPositiveInteger(cand.measuredAt) && isPositiveInteger(baselineMeasuredAt) && isPositiveInteger(maxSkewDays)) {
      const skewSeconds = Math.abs(cand.measuredAt - baselineMeasuredAt);
      const allowedSkewSeconds = Math.min(maxAgeDays, maxSkewDays) * SECONDS_PER_DAY;
      if (skewSeconds > allowedSkewSeconds) {
        const skewDays = roundMeat(skewSeconds / SECONDS_PER_DAY);
        issues.push(`${label}: measurement skew vs Rift baseline (${skewDays}d) exceeds ${maxSkewDays}d limit`);
      }
    }

    const deltaVsRift =
      comp.netValue !== null && baselineNetValue !== null ? roundMeat(comp.netValue - baselineNetValue) : null;
    const eligible = profileIssues.length === 0 && baselineValid && issues.length === 0;
    const beatsRift = eligible && deltaVsRift !== null && deltaVsRift > 0;

    candidateResults.push({
      id: id || null,
      location: location || null,
      choice: cand.choice,
      option: cand.option,
      perDay: cand.perDay,
      measuredAt: cand.measuredAt,
      evidence,
      sampleCount: cand.sampleCount,
      netValue: comp.netValue,
      deltaVsRift,
      eligible,
      beatsRift,
      issues,
    });
  }

  let winner = null;
  if (profileIssues.length === 0 && baselineValid) {
    const beating = candidateResults.filter(c => c.beatsRift);
    beating.sort((a, b) => {
      if (b.netValue !== a.netValue) return b.netValue - a.netValue;
      return a.id.localeCompare(b.id);
    });
    if (beating.length > 0) {
      winner = {
        id: beating[0].id,
        netValue: beating[0].netValue,
        deltaVsRift: beating[0].deltaVsRift,
      };
    }
  }

  const allIssues = [...profileIssues, ...baselineIssues];
  return {
    profile: profileDef.id,
    prefix: profileDef.prefix,
    carrierKey: profileDef.requiresCarrierKey ? profileCarrierKey || null : null,
    valuesFile: trimString(entry.valuesFile) || null,
    normalizedValuesFile,
    valid: allIssues.length === 0,
    decision: winner ? 'override' : 'retain-rift',
    winner,
    baseline: {
      valid: baselineValid,
      netValue: baselineNetValue,
      measuredAt: baselineMeasuredAt,
      evidence: baselineEvidence || null,
      issues: baselineIssues,
    },
    candidates: candidateResults,
    issues: allIssues,
  };
}

function compareBundle(bundle, options = {}) {
  const entries = Array.isArray(bundle)
    ? bundle
    : bundle && Array.isArray(bundle.profiles)
      ? bundle.profiles
      : [bundle];

  const results = entries.map(entry => compareProfile(entry, options));

  // Cross-profile valuesFile isolation check: normalize separators, relative
  // segments and leading data/ so aliases like 'fiesta.txt', './fiesta.txt',
  // 'data\\fiesta.txt' and 'sub/../fiesta.txt' cannot bypass isolation.
  const fileOwners = new Map();
  const profileKeys = new Map();
  for (const res of results) {
    const pKey = res.carrierKey ? `${res.profile}:${res.carrierKey}` : res.profile;
    if (!profileKeys.has(pKey)) profileKeys.set(pKey, [res]);
    else profileKeys.get(pKey).push(res);

    if (!res.normalizedValuesFile) continue;
    if (!fileOwners.has(res.normalizedValuesFile)) {
      fileOwners.set(res.normalizedValuesFile, [res.profile]);
    } else {
      fileOwners.get(res.normalizedValuesFile).push(res.profile);
    }
  }
  for (const [pKey, group] of profileKeys.entries()) {
    if (group.length > 1) {
      for (const res of group) {
        res.issues.push(`${res.profile}: duplicate profile entry '${pKey}' in bundle`);
        res.valid = false;
        res.decision = 'retain-rift';
        res.winner = null;
        for (const cand of res.candidates) {
          cand.eligible = false;
          cand.beatsRift = false;
        }
      }
    }
  }
  for (const res of results) {
    if (!res.normalizedValuesFile) continue;
    const owners = fileOwners.get(res.normalizedValuesFile) || [];
    if (owners.length > 1) {
      const msg = `${res.profile}: valuesFile '${res.valuesFile}' (normalized '${res.normalizedValuesFile}') is shared across profiles (${owners.join(', ')}); each profile must keep isolated evidence`;
      res.issues.push(msg);
      res.valid = false;
      res.decision = 'retain-rift';
      res.winner = null;
      for (const cand of res.candidates) {
        cand.eligible = false;
        cand.beatsRift = false;
      }
    }
  }

  return {
    limits: normalizeLimits(options),
    profiles: results,
  };
}

function parseValuesTsv(text, options = {}) {
  const { now, maxAgeDays } = normalizeLimits(options);
  const lines = String(text || '').split(/\r?\n/);
  const rows = [];
  const errors = [];
  const seenIds = new Set();

  for (let i = 0; i < lines.length; i += 1) {
    const raw = lines[i];
    if (raw.trim() === '' || raw.trim().startsWith('#')) continue;
    const cols = raw.split('\t');
    const lineNo = i + 1;
    if (cols.length !== 8) {
      errors.push(`line ${lineNo}: expected 8 tab-separated columns, found ${cols.length}`);
      continue;
    }
    const [idRaw, locRaw, choiceRaw, optionRaw, perDayRaw, netRaw, measuredRaw, evidenceRaw] = cols;
    const id = idRaw.trim();
    const location = locRaw.trim();
    const evidence = evidenceRaw.trim();
    const rowIssues = [];

    if (!IDENTIFIER_RE.test(id)) rowIssues.push(`invalid identifier '${id}'`);
    else if (seenIds.has(id)) rowIssues.push(`duplicate identifier '${id}'`);
    else seenIds.add(id);

    if (location === '' || location.toLowerCase() === 'none') rowIssues.push('missing location');
    const choice = /^[0-9]+$/.test(choiceRaw.trim()) ? Number(choiceRaw.trim()) : 0;
    const option = /^[0-9]+$/.test(optionRaw.trim()) ? Number(optionRaw.trim()) : 0;
    const perDay = /^[0-9]+$/.test(perDayRaw.trim()) ? Number(perDayRaw.trim()) : 0;
    const netValue = /^[0-9]+(?:\.[0-9]+)?$/.test(netRaw.trim()) ? Number(netRaw.trim()) : NaN;
    const measuredAt = /^[0-9]+$/.test(measuredRaw.trim()) ? Number(measuredRaw.trim()) : 0;

    if (choice < 1) rowIssues.push(`invalid choice '${choiceRaw}'`);
    if (option < 1) rowIssues.push(`invalid option '${optionRaw}'`);
    if (perDay < 1 || perDay > 100) rowIssues.push(`invalid per_day '${perDayRaw}'`);
    if (!Number.isFinite(netValue) || netValue < 0 || netValue > MAX_VALUE_MEAT) {
      rowIssues.push(`invalid net_value '${netRaw}'`);
    }
    rowIssues.push(...checkFreshness(measuredAt, now, maxAgeDays, evidence, `line ${lineNo}`));

    if (rowIssues.length > 0) {
      errors.push(`line ${lineNo} (${id || '<blank>'}): ${rowIssues.join('; ')}`);
    }
    rows.push({
      line: lineNo,
      id,
      location,
      choice,
      option,
      perDay,
      netValue: Number.isFinite(netValue) ? netValue : null,
      measuredAt,
      evidence,
      valid: rowIssues.length === 0,
      issues: rowIssues,
    });
  }

  return {
    valid: errors.length === 0 && rows.length > 0,
    rows,
    errors,
  };
}

function formatValuesTsv(profileResult) {
  if (!profileResult || !profileResult.valid) return '';
  const eligible = profileResult.candidates.filter(c => c.eligible);
  return eligible
    .map(c => {
      const fields = [c.id, c.location, c.choice, c.option, c.perDay, c.netValue, c.measuredAt, c.evidence];
      for (const field of fields) {
        if (hasTsvDelimiter(String(field))) {
          throw new Error(`Refusing to serialize TSV delimiter in candidate '${c.id}'`);
        }
      }
      return fields.join('\t');
    })
    .join('\n');
}

function formatTextReport(report) {
  const lines = [];
  lines.push(
    `Forced-NC comparison (now=${report.limits.now}, maxAgeDays=${report.limits.maxAgeDays}, maxSkewDays=${report.limits.maxSkewDays})`
  );
  for (const p of report.profiles) {
    lines.push('');
    const carrierSuffix = p.carrierKey ? ` [carrierKey=${p.carrierKey}]` : '';
    lines.push(`Profile: ${p.profile} (${p.prefix || 'unknown'})${carrierSuffix}`);
    if (p.baseline) {
      const bStatus = p.baseline.valid ? `valid (${p.baseline.netValue} Meat)` : 'INVALID';
      lines.push(`  Rift baseline: ${bStatus}`);
    }
    for (const issue of p.issues) {
      lines.push(`  ! ${issue}`);
    }
    for (const c of p.candidates) {
      const deltaStr = c.deltaVsRift === null ? 'n/a' : `${c.deltaVsRift >= 0 ? '+' : ''}${c.deltaVsRift}`;
      const status = c.beatsRift ? 'BEATS RIFT' : c.eligible ? 'RETAIN RIFT' : 'REJECTED';
      lines.push(`  - ${c.id || '<invalid>'}: net=${c.netValue ?? 'n/a'} delta=${deltaStr} [${status}]`);
      for (const issue of c.issues) {
        lines.push(`      * ${issue}`);
      }
    }
    if (p.decision === 'override' && p.winner) {
      lines.push(`  Decision: OVERRIDE -> ${p.winner.id} (+${p.winner.deltaVsRift} Meat vs Rift)`);
    } else {
      lines.push('  Decision: RETAIN RIFT');
    }
  }
  return lines.join('\n');
}

function parseCliArgs(argv) {
  const opts = {
    inputPath: null,
    validateTsvPath: null,
    tsvProfile: null,
    json: false,
    now: undefined,
    maxAgeDays: undefined,
    maxSkewDays: undefined,
  };
  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    if (arg === '--json') opts.json = true;
    else if (arg === '--now') opts.now = Number(argv[++i]);
    else if (arg === '--max-age-days') opts.maxAgeDays = Number(argv[++i]);
    else if (arg === '--max-skew-days') opts.maxSkewDays = Number(argv[++i]);
    else if (arg === '--tsv') opts.tsvProfile = argv[++i];
    else if (arg === '--validate-tsv') opts.validateTsvPath = argv[++i];
    else if (!arg.startsWith('-') && !opts.inputPath) opts.inputPath = arg;
    else throw new Error(`Unknown or unexpected argument: ${arg}`);
  }
  return opts;
}

function main(argv = process.argv.slice(2)) {
  const opts = parseCliArgs(argv);
  if (opts.validateTsvPath) {
    const raw = fs.readFileSync(opts.validateTsvPath, 'utf8');
    const result = parseValuesTsv(raw, opts);
    if (opts.json) {
      process.stdout.write(`${JSON.stringify(result, null, 2)}\n`);
    } else {
      process.stdout.write(
        result.valid
          ? `VALID TSV: ${result.rows.length} row(s)\n`
          : `INVALID TSV: ${result.errors.join('\n')}\n`
      );
    }
    return result.valid ? 0 : 1;
  }

  if (!opts.inputPath) {
    process.stderr.write(
      'Usage: node tools/compare-forced-nc.cjs <measurements.json> [--now <unix-sec>] [--max-age-days <N>] [--max-skew-days <N>] [--json] [--tsv <profile>]\n'
    );
    return 2;
  }

  const bundle = JSON.parse(fs.readFileSync(opts.inputPath, 'utf8'));
  const report = compareBundle(bundle, opts);

  if (opts.tsvProfile) {
    const target = report.profiles.find(p => p.profile === opts.tsvProfile);
    if (!target) {
      process.stderr.write(`Profile '${opts.tsvProfile}' not found in input.\n`);
      return 1;
    }
    if (!target.valid) {
      process.stderr.write(`Profile '${opts.tsvProfile}' is invalid; refusing to emit TSV.\n`);
      return 1;
    }
    const tsv = formatValuesTsv(target);
    if (tsv) process.stdout.write(`${tsv}\n`);
    return 0;
  }

  if (opts.json) {
    process.stdout.write(`${JSON.stringify(report, null, 2)}\n`);
  } else {
    process.stdout.write(`${formatTextReport(report)}\n`);
  }
  return report.profiles.every(p => p.valid) ? 0 : 1;
}

if (require.main === module) {
  try {
    process.exitCode = main();
  } catch (err) {
    process.stderr.write(`${err.message}\n`);
    process.exitCode = 2;
  }
}

module.exports = {
  PROFILES,
  normalizeValuesFilePath,
  compareBundle,
  compareProfile,
  parseValuesTsv,
  formatValuesTsv,
  formatTextReport,
  main,
};
