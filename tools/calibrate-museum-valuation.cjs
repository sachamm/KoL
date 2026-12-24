#!/usr/bin/env node
'use strict';

/**
 * Offline Museum valuation and realised-sales liquidation calibration helper.
 *
 * Read-only analysis tool: ingests exported KoLmafia shop logs (or normalized
 * smm-income-opening-*.txt files), Pricegun/market snapshots, and Museum rank
 * gap snapshots to compute:
 *   1. Calibrated liquidation factors (realised market share, realised/quoted
 *      price ratio, zero-turnover diagnostics, and capacity/value deltas vs the
 *      current smmDailyLiquidCapacity / smmDailyLiquidValue parameters).
 *   2. Implied Meat-per-Museum-place (c*) prefix bounds and frontier percentiles
 *      from observed buyable Museum gaps.
 *
 * Never logs in, never mutates KoLmafia preferences, never writes
 * garbo_item_values.json, and never invents ungrounded rank weights or overrides.
 *
 * Usage:
 *   node tools/calibrate-museum-valuation.cjs \
 *     [--sales <shop-log-or-income-opening-or-json>] \
 *     [--no-sales-in-window] \
 *     [--days <explicit-observed-days>] \
 *     [--from <YYYY-MM-DD> --to <YYYY-MM-DD>] \
 *     [--market <market-snapshot.json-or-tsv>] \
 *     [--gaps <museum-gaps.json-or-tsv>] \
 *     [--budget <daily-collection-budget-meat>] \
 *     [--horizon <liquidation-days:7>] \
 *     [--share <current-market-share:0.15>] \
 *     [--max-rank-age <days:7>] \
 *     [--min-sales <copies:5>] \
 *     [--json]
 */

const fs = require('node:fs');

const MAX_BOUND = 1000000000;
const POLICY_MAX_HORIZON_DAYS = 30;
const POLICY_MAX_MARKET_SHARE = 0.25;
const POLICY_DEFAULT_MARKET_SHARE = 0.15; // kSmmEconMarketShare in scripts/smmDailyPolicy.ash
const SPIKE_MAX_DAY_SHARE = 0.8;
const MIN_ACTIVE_DAYS = 3;

const SHOP_LINE_RE =
  /^(?:[0-9]+:\s*)?([0-9]{2})\/([0-9]{2})\/([0-9]{2})\s+([0-9]{2}):([0-9]{2}):([0-9]{2})\s+.+?\s+bought\s+([0-9,]+)\s+\((.+)\)\s+for\s+([0-9,]+)\s+Meat\.?\s*$/;

function clamp(value, lo, hi) {
  return Math.min(hi, Math.max(lo, value));
}

function normalizeItemKey(name) {
  return String(name || '').trim().toLowerCase();
}

function isMissingField(value) {
  return value === undefined || value === null || (typeof value === 'string' && value.trim() === '');
}

function isValidCalendarDate(year2, month, day, hour, minute, second) {
  if (month < 1 || month > 12 || day < 1 || day > 31) return false;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59 || second < 0 || second > 59) return false;
  const monthDays = [0, 31, year2 % 4 === 0 ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  return day <= monthDays[month];
}

function parseIsoDate(raw, flagName) {
  const value = String(raw || '').trim();
  const match = /^([0-9]{4})-([0-9]{2})-([0-9]{2})$/.exec(value);
  if (!match) throw new Error(`Option --${flagName} must be a valid YYYY-MM-DD date (got "${raw}")`);
  const year = Number.parseInt(match[1], 10);
  const month = Number.parseInt(match[2], 10);
  const day = Number.parseInt(match[3], 10);
  const isLeap = (year % 4 === 0 && year % 100 !== 0) || year % 400 === 0;
  const monthDays = [0, 31, isLeap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  if (month < 1 || month > 12 || day < 1 || day > monthDays[month]) {
    throw new Error(`Option --${flagName} must be a valid calendar date (got "${raw}")`);
  }
  return value;
}

function parseOptionalIsoDate(raw) {
  if (raw === undefined || raw === null) return { ok: true, dateKey: null };
  if (typeof raw !== 'string') return { ok: false, dateKey: null };
  const value = raw.trim();
  if (!value) return { ok: true, dateKey: null };
  try {
    return { ok: true, dateKey: parseIsoDate(value, 'date') };
  } catch {
    return { ok: false, dateKey: null };
  }
}

function inclusiveDateSpanDays(fromDate, toDate) {
  const startMs = Date.parse(`${fromDate}T00:00:00Z`);
  const endMs = Date.parse(`${toDate}T00:00:00Z`);
  return Math.floor((endMs - startMs) / 86400000) + 1;
}

/**
 * Parse a single KoLmafia shop log line (matching scripts/smmDailyIncome.ash).
 * Deliberately drops buyer names.
 */
function parseShopLogLine(line) {
  const match = SHOP_LINE_RE.exec(String(line || '').replace(/\r$/, ''));
  if (!match) return { valid: false };
  const month = Number.parseInt(match[1], 10);
  const day = Number.parseInt(match[2], 10);
  const year2 = Number.parseInt(match[3], 10);
  const hour = Number.parseInt(match[4], 10);
  const minute = Number.parseInt(match[5], 10);
  const second = Number.parseInt(match[6], 10);
  if (!isValidCalendarDate(year2, month, day, hour, minute, second)) return { valid: false };
  const quantity = Number.parseInt(match[7].replace(/,/g, ''), 10);
  const item = match[8].trim();
  const meat = Number.parseInt(match[9].replace(/,/g, ''), 10);
  if (!item || !Number.isFinite(quantity) || quantity <= 0 || !Number.isFinite(meat) || meat <= 0) {
    return { valid: false };
  }
  const dateKey = `20${match[3]}-${match[1]}-${match[2]}`;
  const stamp = `${match[3]}${match[1]}${match[2]}${match[4]}${match[5]}${match[6]}`;
  return {
    valid: true,
    dateKey,
    stamp,
    item,
    quantity,
    meat,
    unitPrice: meat / quantity,
  };
}

/**
 * Parse normalized smm-income-opening-*.txt lines:
 *   sale:<YYMMDDHHMMSS>|<qty>|<url_encoded_item>|<meat>\t<copies>
 * Note: <qty> and <meat> are per-receipt values and are multiplied by <copies>
 * (duplicate identical receipts).
 */
function parseIncomeOpeningLine(line) {
  const trimmed = String(line || '').replace(/\r$/, '');
  if (!trimmed.startsWith('sale:')) return null;
  const tabIdx = trimmed.indexOf('\t');
  if (tabIdx < 0) return { valid: false };
  const payload = trimmed.slice(5, tabIdx);
  const copiesStr = trimmed.slice(tabIdx + 1).trim();
  if (!/^[1-9][0-9]*$/.test(copiesStr)) return { valid: false };
  const copies = Number.parseInt(copiesStr, 10);
  const parts = payload.split('|');
  if (parts.length !== 4 || !Number.isInteger(copies) || copies <= 0) return { valid: false };
  const [stamp, qtyStr, encodedItem, meatStr] = parts;
  if (!/^[0-9]{12}$/.test(stamp) || !/^[1-9][0-9]*$/.test(qtyStr) || !/^[1-9][0-9]*$/.test(meatStr)) {
    return { valid: false };
  }
  const year2 = Number.parseInt(stamp.slice(0, 2), 10);
  const month = Number.parseInt(stamp.slice(2, 4), 10);
  const day = Number.parseInt(stamp.slice(4, 6), 10);
  const hour = Number.parseInt(stamp.slice(6, 8), 10);
  const minute = Number.parseInt(stamp.slice(8, 10), 10);
  const second = Number.parseInt(stamp.slice(10, 12), 10);
  if (!isValidCalendarDate(year2, month, day, hour, minute, second)) return { valid: false };
  const quantity = Number.parseInt(qtyStr, 10);
  const meat = Number.parseInt(meatStr, 10);
  let item;
  try {
    item = decodeURIComponent(encodedItem.replace(/\+/g, ' ')).trim();
  } catch {
    return { valid: false };
  }
  if (!item || !Number.isFinite(quantity) || quantity <= 0 || !Number.isFinite(meat) || meat <= 0) {
    return { valid: false };
  }
  return {
    valid: true,
    copies,
    dateKey: `20${stamp.slice(0, 2)}-${stamp.slice(2, 4)}-${stamp.slice(4, 6)}`,
    stamp,
    item,
    quantity: quantity * copies,
    meat: meat * copies,
    unitPrice: meat / quantity,
  };
}

function aggregateSalesRecords(records, windowFilter = null) {
  const byItem = new Map();
  const allDates = new Set();
  let totalReceipts = 0;
  let totalUnits = 0;
  let totalMeat = 0;
  let filteredOutRows = 0;
  let undatedRows = 0;

  for (const rec of records) {
    const copies = rec.copies || 1;
    if (!rec.dateKey) {
      undatedRows += copies;
      if (windowFilter) {
        continue;
      }
    } else if (windowFilter && (rec.dateKey < windowFilter.from || rec.dateKey > windowFilter.to)) {
      filteredOutRows += copies;
      continue;
    }

    const key = normalizeItemKey(rec.item);
    let bucket = byItem.get(key);
    if (!bucket) {
      bucket = {
        item: rec.item,
        unitsSold: 0,
        meat: 0,
        receipts: 0,
        dates: new Set(),
      };
      byItem.set(key, bucket);
    }
    bucket.unitsSold += rec.quantity;
    bucket.meat += rec.meat;
    bucket.receipts += copies;
    if (rec.dateKey) {
      bucket.dates.add(rec.dateKey);
      allDates.add(rec.dateKey);
    }
    totalReceipts += copies;
    totalUnits += rec.quantity;
    totalMeat += rec.meat;
  }

  const sortedDates = [...allDates].sort();
  let observedSpanDays = 0;
  if (sortedDates.length >= 1) {
    observedSpanDays = inclusiveDateSpanDays(sortedDates[0], sortedDates[sortedDates.length - 1]);
  }

  const items = {};
  for (const [key, bucket] of byItem.entries()) {
    items[key] = {
      item: bucket.item,
      unitsSold: bucket.unitsSold,
      meat: bucket.meat,
      receipts: bucket.receipts,
      activeDates: bucket.dates.size,
      unitPrice: bucket.unitsSold > 0 ? bucket.meat / bucket.unitsSold : 0,
    };
  }

  return {
    items,
    totalReceipts,
    totalUnits,
    totalMeat,
    filteredOutRows,
    undatedRows,
    distinctDates: sortedDates.length,
    minDate: sortedDates[0] || null,
    maxDate: sortedDates[sortedDates.length - 1] || null,
    observedSpanDays,
  };
}

/**
 * Parse realised sales from JSON, smm-income-opening-*.txt, or raw KoLmafia shop logs.
 *
 * Quantity conventions:
 * - JSON rows: `quantity` (or `unitsSold`) and `meat` are total figures for the row;
 *   optional `receipts` records receipt count without multiplying `quantity`.
 * - smm-income-opening-*.txt: `sale:<stamp>|<qty>|<item>|<meat>\t<copies>` stores
 *   per-receipt `qty` and `meat`, multiplied by `copies`.
 * - Raw shop log: each line is one receipt.
 *
 * Optional `options`: `{ from: 'YYYY-MM-DD', to: 'YYYY-MM-DD' }` filters dated
 * receipts inclusively to that window. `{ noSales: true }` (the CLI's
 * `--no-sales-in-window`) states that an empty text means nothing sold; without
 * it an empty text is unreliable, because a zero-byte or failed export looks the
 * same. A sealed smm-income-opening file or a JSON `[]` with no sales needs no flag.
 */
function parseSalesText(text, options = {}) {
  let windowFilter = null;
  if (options.from !== undefined || options.to !== undefined) {
    if (!options.from || !options.to) {
      throw new Error('Both --from and --to must be provided together');
    }
    const from = parseIsoDate(options.from, 'from');
    const to = parseIsoDate(options.to, 'to');
    if (from > to) {
      throw new Error(`Date window is inverted: --from (${from}) is after --to (${to})`);
    }
    windowFilter = { from, to };
  }

  const trimmed = String(text || '').trim();
  if (!trimmed) {
    const declaredEmpty = options.noSales === true;
    return {
      format: 'empty',
      reliable: declaredEmpty,
      reliabilityReason: declaredEmpty
        ? null
        : 'sales file is empty, which a failed or truncated export also produces; pass --no-sales-in-window if nothing sold in the window',
      parsedRows: 0,
      unparsedRows: 0,
      windowFilter,
      ...aggregateSalesRecords([], windowFilter),
    };
  }

  if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
    const parsed = JSON.parse(trimmed);
    const list = Array.isArray(parsed) ? parsed : Array.isArray(parsed?.sales) ? parsed.sales : null;
    if (list === null) {
      return {
        format: 'json',
        reliable: false,
        reliabilityReason: 'unrecognized JSON sales structure; expected an array or { "sales": [...] }',
        parsedRows: 0,
        unparsedRows: 1,
        windowFilter,
        ...aggregateSalesRecords([], windowFilter),
      };
    }
    const records = [];
    let unparsedRows = 0;
    for (const row of list) {
      const item = String(row?.item ?? '').trim();
      const quantity = Number(row?.quantity ?? row?.unitsSold);
      const meat = Number(row?.meat);
      if (!item || !Number.isInteger(quantity) || quantity <= 0 || !Number.isFinite(meat) || meat <= 0) {
        unparsedRows += 1;
        continue;
      }
      const dateParsed = parseOptionalIsoDate(row?.date);
      if (!dateParsed.ok) {
        unparsedRows += 1;
        continue;
      }
      records.push({
        item,
        quantity,
        meat,
        copies: Number.isInteger(row?.receipts) && row.receipts > 0 ? row.receipts : 1,
        dateKey: dateParsed.dateKey,
      });
    }
    const aggregated = aggregateSalesRecords(records, windowFilter);
    const reasons = [];
    if (unparsedRows > 0) reasons.push(`${unparsedRows} malformed JSON sales row(s)`);
    if (windowFilter && aggregated.undatedRows > 0) {
      reasons.push(`${aggregated.undatedRows} undated JSON sales row(s) cannot be attributed to [${windowFilter.from}, ${windowFilter.to}]`);
    }
    return {
      format: 'json',
      reliable: reasons.length === 0,
      reliabilityReason: reasons.length > 0 ? reasons.join('; ') : null,
      parsedRows: records.length,
      unparsedRows,
      windowFilter,
      ...aggregated,
    };
  }

  const lines = trimmed.split(/\r?\n/);
  const isIncomeOpening = lines.some(
    (l) => l.startsWith('zz:seal\t') || l.startsWith('sale:') || l.startsWith('meta:shopReliable\t')
  );
  const records = [];
  let unparsedRows = 0;

  if (isIncomeOpening) {
    const meta = {};
    let seal = null;
    for (const line of lines) {
      if (!line.trim()) continue;
      if (line.startsWith('meta:')) {
        const tabIdx = line.indexOf('\t');
        if (tabIdx > 0) meta[line.slice(5, tabIdx)] = line.slice(tabIdx + 1).trim();
        else unparsedRows += 1;
        continue;
      }
      if (line.startsWith('zz:seal\t')) {
        seal = line.slice('zz:seal\t'.length).trim();
        continue;
      }
      if (line.startsWith('zz:')) continue;
      const parsed = parseIncomeOpeningLine(line);
      if (parsed === null) {
        // Non-sale keys in smm-income-opening (e.g., opening inventory, Meat, stock) are skipped.
        continue;
      }
      if (!parsed.valid) {
        unparsedRows += 1;
      } else {
        records.push(parsed);
      }
    }

    const reasons = [];
    if (seal !== 'complete-v1') {
      reasons.push('missing or invalid zz:seal complete-v1 marker');
    }
    if (meta.shopReliable === undefined) {
      reasons.push('missing meta:shopReliable flag');
    } else if (meta.shopReliable === 'false') {
      reasons.push('meta:shopReliable is false');
    } else if (meta.shopReliable !== 'true') {
      reasons.push('invalid meta:shopReliable value');
    }
    let metaUnknown = 0;
    if (meta.shopUnknown === undefined) {
      reasons.push('missing meta:shopUnknown count');
    } else if (!/^[0-9]+$/.test(meta.shopUnknown)) {
      reasons.push('invalid meta:shopUnknown value');
    } else {
      metaUnknown = Number.parseInt(meta.shopUnknown, 10);
      if (metaUnknown > 0) {
        unparsedRows += metaUnknown;
        reasons.push(`meta:shopUnknown=${metaUnknown}`);
      }
    }
    const parsedReceiptCopies = records.reduce((sum, r) => sum + (r.copies || 1), 0);
    if (meta.shopRows === undefined) {
      reasons.push('missing meta:shopRows receipt count');
    } else if (!/^[0-9]+$/.test(meta.shopRows)) {
      reasons.push('invalid meta:shopRows value');
    } else {
      const expectedRows = Number.parseInt(meta.shopRows, 10);
      if (parsedReceiptCopies + metaUnknown !== expectedRows) {
        reasons.push(
          `meta:shopRows=${expectedRows} does not match parsed receipts (${parsedReceiptCopies + metaUnknown})`
        );
      }
    }
    if (unparsedRows > 0 && metaUnknown === 0) {
      reasons.push(`${unparsedRows} unparsed sale row(s)`);
    }

    return {
      format: 'smm-income-opening',
      reliable: reasons.length === 0,
      reliabilityReason: reasons.length > 0 ? reasons.join('; ') : null,
      parsedRows: records.length,
      unparsedRows,
      windowFilter,
      ...aggregateSalesRecords(records, windowFilter),
    };
  }

  for (const line of lines) {
    if (!line.trim()) continue;
    const parsed = parseShopLogLine(line);
    if (!parsed.valid) {
      unparsedRows += 1;
    } else {
      records.push(parsed);
    }
  }
  return {
    format: 'shop-log',
    reliable: unparsedRows === 0,
    reliabilityReason: unparsedRows > 0 ? `${unparsedRows} unparsed shop-log line(s)` : null,
    parsedRows: records.length,
    unparsedRows,
    windowFilter,
    ...aggregateSalesRecords(records, windowFilter),
  };
}

function parseTsvObjects(text) {
  const lines = String(text || '')
    .split(/\r?\n/)
    .map((l) => l.replace(/\r$/, ''))
    .filter((l) => l.trim() && !l.trim().startsWith('#'));
  if (lines.length === 0) return [];
  const headers = lines[0].split('\t').map((h) => h.trim());
  const rows = [];
  for (let i = 1; i < lines.length; i += 1) {
    const cols = lines[i].split('\t');
    const obj = {};
    for (let j = 0; j < headers.length; j += 1) {
      obj[headers[j]] = cols[j] !== undefined ? cols[j].trim() : '';
    }
    rows.push(obj);
  }
  return rows;
}

function parseMarketSnapshot(text, options = {}) {
  const minSales =
    options.minSales === undefined ? 5 : Number(options.minSales);
  if (!Number.isInteger(minSales) || minSales <= 0) {
    throw new Error('minSales must be a positive integer');
  }
  const trimmed = String(text || '').trim();
  if (!trimmed) return { validRows: [], rejectedRows: [] };

  let rawRows;
  if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
    const parsed = JSON.parse(trimmed);
    if (Array.isArray(parsed)) {
      rawRows = parsed;
    } else if (Array.isArray(parsed.items)) {
      rawRows = parsed.items;
    } else {
      rawRows = Object.entries(parsed).map(([item, row]) => ({ item, ...row }));
    }
  } else {
    rawRows = parseTsvObjects(trimmed);
  }

  const validRows = [];
  const rejectedRows = [];
  const seenKeys = new Set();
  for (const raw of rawRows) {
    const item = String(raw?.item ?? '').trim();
    if (!item || isMissingField(raw?.volume14) || isMissingField(raw?.quotedPrice)) {
      rejectedRows.push({ item: item || '(missing)', reason: 'malformed_row' });
      continue;
    }
    const key = normalizeItemKey(item);
    if (seenKeys.has(key)) {
      rejectedRows.push({ item, reason: 'duplicate_item' });
      continue;
    }
    seenKeys.add(key);
    const volume14 = Number(raw.volume14);
    const quotedPrice = Number(raw.quotedPrice);
    if (!Number.isFinite(volume14) || !Number.isInteger(volume14) || volume14 < 0) {
      rejectedRows.push({ item, reason: 'invalid_volume' });
      continue;
    }
    if (!Number.isFinite(quotedPrice) || quotedPrice <= 0 || quotedPrice > MAX_BOUND) {
      rejectedRows.push({ item, reason: 'invalid_price' });
      continue;
    }
    if (volume14 < minSales) {
      rejectedRows.push({ item, reason: 'insufficient_volume' });
      continue;
    }
    if (isMissingField(raw?.activeDays)) {
      rejectedRows.push({ item, reason: 'missing_active_days' });
      continue;
    }
    const activeDays = Number(raw.activeDays);
    if (!Number.isInteger(activeDays) || activeDays < MIN_ACTIVE_DAYS || activeDays > 14) {
      rejectedRows.push({ item, reason: 'insufficient_active_days' });
      continue;
    }
    if (isMissingField(raw?.maxDayShare)) {
      rejectedRows.push({ item, reason: 'missing_spike_data' });
      continue;
    }
    const maxDayShare = Number(raw.maxDayShare);
    if (!Number.isFinite(maxDayShare) || maxDayShare < 0 || maxDayShare > SPIKE_MAX_DAY_SHARE) {
      rejectedRows.push({ item, reason: 'single_day_spike' });
      continue;
    }
    const autosell = isMissingField(raw?.autosell) ? 0 : Number(raw.autosell);
    if (!Number.isFinite(autosell) || autosell < 0) {
      rejectedRows.push({ item, reason: 'invalid_autosell' });
      continue;
    }
    const existingStock = isMissingField(raw?.existingStock) ? 0 : Number(raw.existingStock);
    if (!Number.isInteger(existingStock) || existingStock < 0) {
      rejectedRows.push({ item, reason: 'invalid_stock' });
      continue;
    }

    validRows.push({
      item,
      key,
      volume14,
      activeDays,
      maxDayShare,
      quotedPrice,
      autosell,
      existingStock,
    });
  }

  return { validRows, rejectedRows };
}

function parseMuseumGaps(text, options = {}) {
  const maxRankAgeRaw = options.maxRankAgeDays === undefined ? 7 : Number(options.maxRankAgeDays);
  if (!Number.isFinite(maxRankAgeRaw) || maxRankAgeRaw < 0 || maxRankAgeRaw > POLICY_MAX_HORIZON_DAYS) {
    throw new Error(`maxRankAgeDays must be a finite number in [0, ${POLICY_MAX_HORIZON_DAYS}]`);
  }
  const maxRankAgeDays = maxRankAgeRaw;
  const trimmed = String(text || '').trim();
  if (!trimmed) return { validGaps: [], rejectedGaps: [] };

  let rawRows;
  if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
    const parsed = JSON.parse(trimmed);
    rawRows = Array.isArray(parsed) ? parsed : Array.isArray(parsed.gaps) ? parsed.gaps : [];
  } else {
    rawRows = parseTsvObjects(trimmed);
  }

  const validGaps = [];
  const rejectedGaps = [];
  const seenKeys = new Set();
  for (const raw of rawRows) {
    const item = String(raw?.item ?? '').trim();
    if (!item) {
      rejectedGaps.push({ item: '(missing)', reason: 'missing_item' });
      continue;
    }
    const key = normalizeItemKey(item);
    if (seenKeys.has(key)) {
      rejectedGaps.push({ item, reason: 'duplicate_item' });
      continue;
    }
    seenKeys.add(key);
    if (isMissingField(raw?.rankAgeDays)) {
      rejectedGaps.push({ item, reason: 'missing_rank_age' });
      continue;
    }
    const rankAgeDays = Number(raw.rankAgeDays);
    if (!Number.isFinite(rankAgeDays) || rankAgeDays < 0 || rankAgeDays > maxRankAgeDays) {
      rejectedGaps.push({ item, reason: 'stale_or_invalid_rank_age' });
      continue;
    }
    const quantity = Number(raw?.quantity);
    if (!Number.isInteger(quantity) || quantity <= 0 || quantity > MAX_BOUND) {
      rejectedGaps.push({ item, reason: 'invalid_quantity' });
      continue;
    }
    const unitPrice = Number(raw?.unitPrice);
    if (!Number.isFinite(unitPrice) || unitPrice <= 0 || unitPrice > MAX_BOUND) {
      rejectedGaps.push({ item, reason: 'invalid_price' });
      continue;
    }
    if (isMissingField(raw?.points)) {
      rejectedGaps.push({ item, reason: 'missing_points' });
      continue;
    }
    const points = Number(raw.points);
    if (!Number.isFinite(points) || points <= 0 || points > 1.0) {
      rejectedGaps.push({ item, reason: 'invalid_points' });
      continue;
    }
    const totalCost = quantity * unitPrice;
    const pricePerPoint = totalCost / points;
    validGaps.push({
      item,
      quantity,
      unitPrice,
      points,
      rankAgeDays,
      totalCost,
      pricePerPoint,
    });
  }

  return { validGaps, rejectedGaps };
}

/**
 * Exact parity with scripts/smmDailyPolicy.ash::smmDailyLiquidCapacity
 */
function smmDailyLiquidCapacity(marketVolume14Days, horizonDays, share) {
  const vol = Math.max(0, Number(marketVolume14Days) || 0);
  const horizon = clamp(Number(horizonDays) || 0, 0, POLICY_MAX_HORIZON_DAYS);
  const boundedShare = clamp(Number(share) || 0, 0, POLICY_MAX_MARKET_SHARE);
  return Math.max(0, Math.floor(Math.min(MAX_BOUND, (vol / 14.0) * horizon * boundedShare)));
}

/**
 * Exact parity with scripts/smmDailyPolicy.ash::smmDailyLiquidValue
 */
function smmDailyLiquidValue(quantity, existingStock, capacity, salePrice, autosell) {
  const q = Math.max(0, Math.floor(Number(quantity) || 0));
  const stock = Math.max(0, Math.floor(Number(existingStock) || 0));
  const cap = Math.max(0, Math.floor(Number(capacity) || 0));
  const auto = Math.max(0, Number(autosell) || 0);
  const sale = Math.max(0, Number(salePrice) || 0);
  const liquid = Math.min(q, Math.max(0, cap - stock));
  return Math.floor(Math.min(MAX_BOUND, q * auto + liquid * Math.max(0, sale - auto)));
}

/**
 * Exact parity with scripts/smmDailyPolicy.ash::smmLiquidUnitValue
 */
function smmLiquidUnitValue(average, qDaily, surplus, autosell) {
  if (!(average > 0)) return 0;
  const horizon = 180.0 * Math.max(0, qDaily);
  const l = horizon <= 0 ? 0.0 : surplus <= horizon ? 1.0 : horizon / surplus;
  return Math.max(Math.max(0, autosell), 0.9 * average * l);
}

function quantile(sortedValues, p) {
  if (sortedValues.length === 0) return null;
  if (sortedValues.length === 1) return sortedValues[0];
  const idx = (sortedValues.length - 1) * p;
  const lo = Math.floor(idx);
  const hi = Math.ceil(idx);
  if (lo === hi) return sortedValues[lo];
  return sortedValues[lo] + (sortedValues[hi] - sortedValues[lo]) * (idx - lo);
}

function calibrateLiquidation(salesSummary, marketParsed, options = {}) {
  const rejectedMarketRows = marketParsed?.rejectedRows || [];
  if (!salesSummary) {
    return {
      valid: false,
      reason: 'sales evidence (--sales) is required for liquidation calibration',
      items: [],
      unstockedMarketRows: [],
      rejectedMarketRows,
      summary: null,
    };
  }
  if (salesSummary.reliable === false || (salesSummary.unparsedRows || 0) > 0) {
    return {
      valid: false,
      reason: `sales evidence is unreliable or incomplete (${salesSummary.reliabilityReason || `${salesSummary.unparsedRows} unparsed row(s)`}); cannot attribute turnover`,
      items: [],
      unstockedMarketRows: [],
      rejectedMarketRows,
      summary: null,
    };
  }

  const observedDays =
    options.observedDays !== undefined && options.observedDays !== null ? Number(options.observedDays) : NaN;
  if (!Number.isFinite(observedDays) || observedDays <= 0) {
    return {
      valid: false,
      reason: 'explicit positive observation window (--days or --from/--to) is required; receipt date span alone omits zero-sale days',
      items: [],
      unstockedMarketRows: [],
      rejectedMarketRows,
      summary: null,
    };
  }
  if ((salesSummary.observedSpanDays || 0) > observedDays) {
    return {
      valid: false,
      reason: `sales receipt span (${salesSummary.observedSpanDays}d from ${salesSummary.minDate} to ${salesSummary.maxDate}) exceeds declared observation window (${observedDays}d); pass --from/--to or trim the export to the window`,
      items: [],
      unstockedMarketRows: [],
      rejectedMarketRows,
      summary: null,
    };
  }

  const horizonRaw = options.horizonDays === undefined ? 7 : Number(options.horizonDays);
  const shareRaw = options.currentShare === undefined ? POLICY_DEFAULT_MARKET_SHARE : Number(options.currentShare);
  if (!Number.isFinite(horizonRaw) || horizonRaw < 0 || horizonRaw > POLICY_MAX_HORIZON_DAYS) {
    return {
      valid: false,
      reason: `horizonDays must be a finite number in [0, ${POLICY_MAX_HORIZON_DAYS}]`,
      items: [],
      unstockedMarketRows: [],
      rejectedMarketRows,
      summary: null,
    };
  }
  if (!Number.isFinite(shareRaw) || shareRaw < 0 || shareRaw > POLICY_MAX_MARKET_SHARE) {
    return {
      valid: false,
      reason: `currentShare must be a finite number in [0, ${POLICY_MAX_MARKET_SHARE}]`,
      items: [],
      unstockedMarketRows: [],
      rejectedMarketRows,
      summary: null,
    };
  }
  const horizonDays = horizonRaw;
  const currentShare = shareRaw;

  const validMarket = marketParsed?.validRows || [];
  if (validMarket.length === 0) {
    return {
      valid: false,
      reason: 'no valid market demand rows supplied',
      items: [],
      unstockedMarketRows: [],
      rejectedMarketRows,
      summary: null,
    };
  }

  const salesItems = salesSummary.items || {};
  const matchedSaleKeys = new Set();
  const calibratedItems = [];
  const unstockedMarketRows = [];
  const shares = [];
  const priceRatios = [];
  let sumRealisedDaily = 0;
  let sumMarketDaily = 0;
  let totalModeledCapacity = 0;
  let totalCalibratedCapacity = 0;
  let itemsWithSales = 0;
  let zeroTurnoverItems = 0;
  let priceOutliers = 0;

  for (const row of validMarket) {
    const sale = salesItems[row.key] || { unitsSold: 0, meat: 0, receipts: 0 };
    if (salesItems[row.key]) matchedSaleKeys.add(row.key);

    // Supply-censored item: neither held in non-DC stock nor sold during the window.
    // Exclude from realised-share statistics so unstocked candidates do not deflate share toward 0.
    if (row.existingStock === 0 && sale.unitsSold === 0) {
      unstockedMarketRows.push({
        item: row.item,
        volume14: row.volume14,
        quotedPrice: row.quotedPrice,
        reason: 'unstocked_no_sales',
      });
      continue;
    }

    const marketDailyRate = row.volume14 / 14.0;
    const realisedDailyRate = sale.unitsSold / observedDays;
    const realisedShare = clamp(realisedDailyRate / marketDailyRate, 0, 1);
    const clampedShare = clamp(realisedShare, 0, POLICY_MAX_MARKET_SHARE);
    const realisedUnitPrice = sale.unitsSold > 0 ? sale.meat / sale.unitsSold : null;
    const priceRatio = realisedUnitPrice !== null ? realisedUnitPrice / row.quotedPrice : null;
    const priceOutlier = priceRatio !== null && (priceRatio < 0.5 || priceRatio > 1.5);
    const zeroTurnover = row.existingStock > 0 && sale.unitsSold === 0;

    const modeledCapacity = smmDailyLiquidCapacity(row.volume14, horizonDays, currentShare);
    const calibratedCapacity = smmDailyLiquidCapacity(row.volume14, horizonDays, clampedShare);
    const modeledNextCopyValue = smmDailyLiquidValue(
      1,
      row.existingStock,
      modeledCapacity,
      Math.floor(row.quotedPrice),
      row.autosell
    );
    const calibratedUnitPrice =
      realisedUnitPrice !== null ? Math.floor(Math.min(row.quotedPrice, realisedUnitPrice)) : Math.floor(row.quotedPrice);
    const calibratedNextCopyValue = smmDailyLiquidValue(
      1,
      row.existingStock,
      calibratedCapacity,
      calibratedUnitPrice,
      row.autosell
    );

    shares.push(realisedShare);
    sumRealisedDaily += realisedDailyRate;
    sumMarketDaily += marketDailyRate;
    totalModeledCapacity += modeledCapacity;
    totalCalibratedCapacity += calibratedCapacity;
    if (sale.unitsSold > 0) {
      itemsWithSales += 1;
      priceRatios.push(priceRatio);
    }
    if (zeroTurnover) zeroTurnoverItems += 1;
    if (priceOutlier) priceOutliers += 1;

    calibratedItems.push({
      item: row.item,
      volume14: row.volume14,
      quotedPrice: row.quotedPrice,
      autosell: row.autosell,
      existingStock: row.existingStock,
      observedUnitsSold: sale.unitsSold,
      observedMeat: sale.meat,
      marketDailyRate,
      realisedDailyRate,
      realisedShare,
      clampedShare,
      realisedUnitPrice,
      priceRatio,
      priceOutlier,
      zeroTurnover,
      modeledCapacity,
      calibratedCapacity,
      capacityDelta: calibratedCapacity - modeledCapacity,
      modeledNextCopyValue,
      calibratedNextCopyValue,
      nextCopyValueDelta: calibratedNextCopyValue - modeledNextCopyValue,
    });
  }

  let unmatchedSalesItems = 0;
  let unmatchedSalesMeat = 0;
  for (const [key, sale] of Object.entries(salesItems)) {
    if (!matchedSaleKeys.has(key)) {
      unmatchedSalesItems += 1;
      unmatchedSalesMeat += sale.meat;
    }
  }

  if (calibratedItems.length === 0) {
    return {
      valid: false,
      reason: 'no stocked or sold market items to calibrate realised share',
      items: [],
      unstockedMarketRows,
      rejectedMarketRows,
      summary: null,
    };
  }

  const sortedShares = [...shares].sort((a, b) => a - b);
  const sortedPriceRatios = [...priceRatios].sort((a, b) => a - b);
  const volumeWeightedShare = sumMarketDaily > 0 ? clamp(sumRealisedDaily / sumMarketDaily, 0, 1) : 0;
  const clampedVolumeWeightedShare = clamp(volumeWeightedShare, 0, POLICY_MAX_MARKET_SHARE);
  const q1Share = quantile(sortedShares, 0.25);
  const medianShare = quantile(sortedShares, 0.5);
  const q3Share = quantile(sortedShares, 0.75);

  return {
    valid: true,
    reason: 'calibrated liquidation factors from observed sales and stocked/sold valid market items',
    parameters: {
      observedDays,
      horizonDays,
      currentShare,
    },
    items: calibratedItems,
    unstockedMarketRows,
    rejectedMarketRows,
    summary: {
      itemCount: calibratedItems.length,
      unstockedExcludedItems: unstockedMarketRows.length,
      unmatchedSalesItems,
      unmatchedSalesMeat,
      itemsWithSales,
      zeroTurnoverItems,
      priceOutliers,
      volumeWeightedShare,
      clampedVolumeWeightedShare,
      shareDeltaFromCurrent: clampedVolumeWeightedShare - currentShare,
      medianRealisedShare: medianShare,
      iqrRealisedShare: q3Share - q1Share,
      medianPriceRatio: quantile(sortedPriceRatios, 0.5),
      totalModeledCapacity,
      totalCalibratedCapacity,
      totalCapacityDelta: totalCalibratedCapacity - totalModeledCapacity,
    },
  };
}

function calibratePlacePrice(gapsParsed, options = {}) {
  const validGaps = [...(gapsParsed?.validGaps || [])].sort((a, b) => a.pricePerPoint - b.pricePerPoint);
  const rejectedGaps = gapsParsed?.rejectedGaps || [];
  const hasBudget = options.budget !== undefined && options.budget !== null;
  const budget = hasBudget ? Number(options.budget) : null;

  if (hasBudget && (!Number.isFinite(budget) || budget < 0)) {
    return {
      known: false,
      reason: 'negative or invalid budget cannot calibrate Museum place price',
      validGaps: validGaps.length,
      rejectedGaps,
      frontier: null,
      budgetAllocation: null,
      outliers: [],
    };
  }

  if (validGaps.length === 0) {
    return {
      known: false,
      reason: 'no valid fresh buyable Museum gaps supplied',
      validGaps: 0,
      rejectedGaps,
      frontier: null,
      budgetAllocation: null,
      outliers: [],
    };
  }

  const prices = validGaps.map((g) => g.pricePerPoint);
  const q1 = quantile(prices, 0.25);
  const median = quantile(prices, 0.5);
  const q3 = quantile(prices, 0.75);
  const iqr = q3 - q1;
  const upperFence = validGaps.length >= 4 && iqr >= 0 ? q3 + 1.5 * iqr : null;
  const outliers = upperFence !== null ? validGaps.filter((g) => g.pricePerPoint > upperFence) : [];

  let budgetAllocation = null;
  if (hasBudget) {
    // Strict prefix allocation in ascending pricePerPoint order so
    // marginalPlacePrice <= nextUnaffordablePlacePrice is never inverted.
    let remaining = budget;
    let gapsFunded = 0;
    let spent = 0;
    let marginalPlacePrice = 0;
    let nextUnaffordablePlacePrice = 0;
    const fundedItems = [];

    for (const g of validGaps) {
      if (g.totalCost <= remaining) {
        remaining -= g.totalCost;
        spent += g.totalCost;
        gapsFunded += 1;
        marginalPlacePrice = g.pricePerPoint;
        fundedItems.push(g.item);
      } else {
        nextUnaffordablePlacePrice = g.pricePerPoint;
        break;
      }
    }

    budgetAllocation = {
      budget,
      gapsFunded,
      spent,
      remainingBudget: remaining,
      marginalPlacePrice,
      // Half-point milestone value (c* / 2), matching docs/daily-script-plan.md 4.1
      // and scripts/smmMuseumPolicy.ash::smmMuseumRankValue.
      impliedHalfPointMilestoneValue: marginalPlacePrice / 2.0,
      nextUnaffordablePlacePrice,
      fundedItems,
    };
  }

  return {
    known: true,
    reason: hasBudget
      ? 'computed c* prefix bracket from whole-gap allocation under supplied budget'
      : 'computed Museum gap frontier percentiles without inventing a budget-dependent c*',
    validGaps: validGaps.length,
    rejectedGaps,
    frontier: {
      min: prices[0],
      p25: q1,
      median,
      p75: q3,
      max: prices[prices.length - 1],
      upperOutlierFence: upperFence,
    },
    budgetAllocation,
    outliers: outliers.map((g) => ({ item: g.item, pricePerPoint: g.pricePerPoint, totalCost: g.totalCost })),
  };
}

function formatReport(report) {
  const lines = [];
  lines.push('=== Museum Valuation & Liquidation Calibration (Offline, Read-Only) ===');
  lines.push('');

  if (report.sales && report.sales.reliable === false && !report.liquidation) {
    lines.push(`Sales evidence: UNRELIABLE (${report.sales.reliabilityReason})`);
    lines.push('');
  }

  if (report.liquidation) {
    const liq = report.liquidation;
    lines.push('1. Realised-Sales Liquidation Calibration');
    if (!liq.valid) {
      lines.push(`   Status: INCOMPLETE (${liq.reason})`);
    } else {
      const s = liq.summary;
      lines.push(
        `   Window: ${liq.parameters.observedDays} days | Current policy: horizon=${liq.parameters.horizonDays}d, share=${(liq.parameters.currentShare * 100).toFixed(1)}%`
      );
      lines.push(
        `   Calibrated items: ${s.itemCount} (${s.itemsWithSales} with sales, ${s.zeroTurnoverItems} zero-turnover stocked, ${s.unstockedExcludedItems} unstocked excluded, ${liq.rejectedMarketRows.length} rejected market rows)`
      );
      if (s.unmatchedSalesItems > 0) {
        lines.push(
          `   Unmatched sales (excluded from market comparison): ${s.unmatchedSalesItems} item(s), ${s.unmatchedSalesMeat} Meat`
        );
      }
      lines.push(
        `   Volume-weighted realised share: ${(s.volumeWeightedShare * 100).toFixed(2)}% (policy-clamped: ${(s.clampedVolumeWeightedShare * 100).toFixed(2)}%, delta: ${(s.shareDeltaFromCurrent * 100).toFixed(2)} pp)`
      );
      lines.push(
        `   Median item share: ${(s.medianRealisedShare * 100).toFixed(2)}% (IQR: ${(s.iqrRealisedShare * 100).toFixed(2)} pp)`
      );
      lines.push(
        `   Median realised/quoted price ratio: ${s.medianPriceRatio === null ? 'n/a (no sales)' : s.medianPriceRatio.toFixed(3)} (vs 0.900 in smmLiquidUnitValue; ${s.priceOutliers} outlier(s))`
      );
      lines.push(
        `   Total capacity delta: ${s.totalModeledCapacity} -> ${s.totalCalibratedCapacity} (${s.totalCapacityDelta >= 0 ? '+' : ''}${s.totalCapacityDelta} copies)`
      );
    }
    lines.push('');
  }

  if (report.placePrice) {
    const pp = report.placePrice;
    lines.push('2. Museum Place Price (c*) Calibration');
    if (!pp.known) {
      lines.push(`   Status: INCOMPLETE (${pp.reason})`);
    } else {
      const f = pp.frontier;
      lines.push(`   Valid fresh gaps: ${pp.validGaps} (${pp.rejectedGaps.length} rejected, ${pp.outliers.length} upper-tail outlier(s))`);
      lines.push(
        `   Frontier (Meat/point): min=${Math.round(f.min)}, p25=${Math.round(f.p25)}, median=${Math.round(f.median)}, p75=${Math.round(f.p75)}, max=${Math.round(f.max)}`
      );
      if (pp.budgetAllocation) {
        const b = pp.budgetAllocation;
        lines.push(
          `   Budget ${b.budget} Meat -> ${b.gapsFunded} whole gap(s) funded in frontier prefix order (spent ${b.spent}, left ${b.remainingBudget})`
        );
        lines.push(
          `   Implied c* prefix bracket: [${Math.round(b.marginalPlacePrice)}, ${b.nextUnaffordablePlacePrice > 0 ? Math.round(b.nextUnaffordablePlacePrice) : 'unbounded'}] Meat/point (0.5-pt milestone c*/2 = ${Math.round(b.impliedHalfPointMilestoneValue)})`
        );
      } else {
        lines.push('   No --budget supplied: frontier percentiles reported without inventing a single c*.');
      }
    }
    lines.push('');
  }

  lines.push('Read-only offline report: no KoLmafia preferences or garbo_item_values.json were modified.');
  return lines.join('\n');
}

function parseNumericOption(raw, flagName, rules = {}) {
  if (raw === undefined) return undefined;
  const trimmed = String(raw).trim();
  if (trimmed === '') throw new Error(`Option --${flagName} requires a numeric value`);
  const num = Number(trimmed);
  if (!Number.isFinite(num)) throw new Error(`Option --${flagName} must be a finite number (got "${raw}")`);
  if (rules.integer && !Number.isInteger(num)) {
    throw new Error(`Option --${flagName} must be an integer (got "${raw}")`);
  }
  if (rules.exclusiveMin !== undefined && !(num > rules.exclusiveMin)) {
    throw new Error(`Option --${flagName} must be > ${rules.exclusiveMin} (got ${num})`);
  }
  if (rules.min !== undefined && num < rules.min) {
    throw new Error(`Option --${flagName} must be >= ${rules.min} (got ${num})`);
  }
  if (rules.max !== undefined && num > rules.max) {
    throw new Error(`Option --${flagName} must be <= ${rules.max} (got ${num})`);
  }
  return num;
}

// Exit codes: 0 every requested section calibrated; 1 usage or a bad argument;
// 2 the report printed but a requested section is INCOMPLETE.
const CLI_EXIT_INCOMPLETE = 2;

const CLI_VALUE_FLAGS = new Set([
  'sales',
  'days',
  'from',
  'to',
  'market',
  'gaps',
  'budget',
  'horizon',
  'share',
  'max-rank-age',
  'min-sales',
]);

function parseCliArgs(argv) {
  const args = {};
  for (let i = 0; i < argv.length; i += 1) {
    const token = argv[i];
    if (token === '--json') {
      args.json = true;
    } else if (token === '--no-sales-in-window') {
      args.noSales = true;
    } else if (token === '--help' || token === '-h') {
      args.help = true;
    } else if (token.startsWith('--')) {
      const name = token.slice(2);
      if (!CLI_VALUE_FLAGS.has(name)) {
        throw new Error(`Unknown option: ${token}`);
      }
      if (i + 1 >= argv.length) {
        throw new Error(`Option ${token} requires a value`);
      }
      args[name] = argv[i + 1];
      i += 1;
    } else {
      throw new Error(`Unexpected argument: ${token}`);
    }
  }
  return args;
}

function runCli(argv) {
  const args = parseCliArgs(argv);
  if (args.help || (!args.sales && !args.market && !args.gaps)) {
    return {
      exitCode: args.help ? 0 : 1,
      output:
        'Usage: node tools/calibrate-museum-valuation.cjs [--sales <file>] [--no-sales-in-window] [--days <n>] [--from <YYYY-MM-DD> --to <YYYY-MM-DD>] [--market <file>] [--gaps <file>] [--budget <meat>] [--horizon <days>] [--share <0..0.25>] [--max-rank-age <days>] [--min-sales <n>] [--json]',
    };
  }

  let days = parseNumericOption(args.days, 'days', { exclusiveMin: 0 });
  let windowFilter = null;
  if (args.from !== undefined || args.to !== undefined) {
    if (!args.from || !args.to) {
      throw new Error('Both --from and --to must be provided together');
    }
    const from = parseIsoDate(args.from, 'from');
    const to = parseIsoDate(args.to, 'to');
    if (from > to) {
      throw new Error(`Date window is inverted: --from (${from}) is after --to (${to})`);
    }
    const spanDays = inclusiveDateSpanDays(from, to);
    if (days !== undefined && days !== spanDays) {
      throw new Error(`Option --days (${days}) conflicts with --from/--to window span (${spanDays} days)`);
    }
    days = spanDays;
    windowFilter = { from, to };
  }

  const budget = parseNumericOption(args.budget, 'budget', { min: 0 });
  const horizon = parseNumericOption(args.horizon, 'horizon', { min: 0, max: POLICY_MAX_HORIZON_DAYS });
  const share = parseNumericOption(args.share, 'share', { min: 0, max: POLICY_MAX_MARKET_SHARE });
  const maxRankAge = parseNumericOption(args['max-rank-age'], 'max-rank-age', { min: 0, max: POLICY_MAX_HORIZON_DAYS });
  const minSales = parseNumericOption(args['min-sales'], 'min-sales', { integer: true, min: 1 });

  const report = {
    sales: null,
    liquidation: null,
    placePrice: null,
  };

  if (args.sales) {
    report.sales = parseSalesText(fs.readFileSync(args.sales, 'utf8'), { ...(windowFilter || {}), noSales: args.noSales === true });
  }
  if (args.noSales && (!report.sales || report.sales.format !== 'empty')) {
    throw new Error('Option --no-sales-in-window applies only to an empty --sales file');
  }

  if (args.market) {
    const marketParsed = parseMarketSnapshot(fs.readFileSync(args.market, 'utf8'), {
      minSales: minSales === undefined ? 5 : minSales,
    });
    report.liquidation = calibrateLiquidation(report.sales, marketParsed, {
      observedDays: days,
      horizonDays: horizon === undefined ? 7 : horizon,
      currentShare: share === undefined ? POLICY_DEFAULT_MARKET_SHARE : share,
    });
  }

  if (args.gaps) {
    const gapsParsed = parseMuseumGaps(fs.readFileSync(args.gaps, 'utf8'), {
      maxRankAgeDays: maxRankAge === undefined ? 7 : maxRankAge,
    });
    report.placePrice = calibratePlacePrice(gapsParsed, {
      budget,
    });
  }

  // A report that could not calibrate what was asked of it must not look like
  // a success to a caller that checks only the exit status.
  const incomplete =
    (report.liquidation !== null && !report.liquidation.valid) ||
    (report.placePrice !== null && !report.placePrice.known) ||
    (report.sales !== null && report.sales.reliable === false);

  return {
    exitCode: incomplete ? CLI_EXIT_INCOMPLETE : 0,
    output: args.json ? JSON.stringify(report, null, 2) : formatReport(report),
  };
}

if (require.main === module) {
  try {
    const { exitCode, output } = runCli(process.argv.slice(2));
    process.stdout.write(`${output}\n`);
    process.exit(exitCode);
  } catch (err) {
    process.stderr.write(`Error: ${err.message}\n`);
    process.exit(1);
  }
}

module.exports = {
  parseShopLogLine,
  parseIncomeOpeningLine,
  parseSalesText,
  parseMarketSnapshot,
  parseMuseumGaps,
  smmDailyLiquidCapacity,
  smmDailyLiquidValue,
  smmLiquidUnitValue,
  calibrateLiquidation,
  calibratePlacePrice,
  formatReport,
  runCli,
};
