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
 *   2. Implied Meat-per-Museum-place (c*) bounds and frontier percentiles from
 *      observed buyable Museum gaps.
 *
 * Never logs in, never mutates KoLmafia preferences, never writes
 * garbo_item_values.json, and never invents ungrounded rank weights or overrides.
 *
 * Usage:
 *   node tools/calibrate-museum-valuation.cjs \
 *     [--sales <shop-log-or-income-opening-or-json>] \
 *     [--days <observed-days>] \
 *     [--market <market-snapshot.json-or-tsv>] \
 *     [--gaps <museum-gaps.json-or-tsv>] \
 *     [--budget <daily-collection-budget-meat>] \
 *     [--horizon <liquidation-days:7>] \
 *     [--share <current-market-share:0.10>] \
 *     [--max-rank-age <days:7>] \
 *     [--min-sales <copies:5>] \
 *     [--json]
 */

const fs = require('node:fs');

const MAX_BOUND = 1000000000;
const POLICY_MAX_HORIZON_DAYS = 30;
const POLICY_MAX_MARKET_SHARE = 0.25;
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

function isValidCalendarDate(year2, month, day, hour, minute, second) {
  if (month < 1 || month > 12 || day < 1 || day > 31) return false;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59 || second < 0 || second > 59) return false;
  const monthDays = [0, 31, year2 % 4 === 0 ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  return day <= monthDays[month];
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
 */
function parseIncomeOpeningLine(line) {
  const trimmed = String(line || '').replace(/\r$/, '');
  if (!trimmed.startsWith('sale:')) return null;
  const tabIdx = trimmed.indexOf('\t');
  if (tabIdx < 0) return { valid: false };
  const payload = trimmed.slice(5, tabIdx);
  const copies = Number.parseInt(trimmed.slice(tabIdx + 1).trim(), 10);
  const parts = payload.split('|');
  if (parts.length !== 4 || !Number.isInteger(copies) || copies <= 0) return { valid: false };
  const [stamp, qtyStr, encodedItem, meatStr] = parts;
  if (!/^[0-9]{12}$/.test(stamp)) return { valid: false };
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

function aggregateSalesRecords(records) {
  const byItem = new Map();
  const allDates = new Set();
  let totalReceipts = 0;
  let totalUnits = 0;
  let totalMeat = 0;

  for (const rec of records) {
    const key = normalizeItemKey(rec.item);
    const copies = rec.copies || 1;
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
    const startMs = Date.parse(`${sortedDates[0]}T00:00:00Z`);
    const endMs = Date.parse(`${sortedDates[sortedDates.length - 1]}T00:00:00Z`);
    observedSpanDays = Math.floor((endMs - startMs) / 86400000) + 1;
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
    distinctDates: sortedDates.length,
    minDate: sortedDates[0] || null,
    maxDate: sortedDates[sortedDates.length - 1] || null,
    observedSpanDays,
  };
}

function parseSalesText(text) {
  const trimmed = String(text || '').trim();
  if (!trimmed) {
    return {
      format: 'empty',
      parsedRows: 0,
      unparsedRows: 0,
      ...aggregateSalesRecords([]),
    };
  }

  if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
    const parsed = JSON.parse(trimmed);
    const list = Array.isArray(parsed) ? parsed : Array.isArray(parsed.sales) ? parsed.sales : [];
    const records = [];
    let unparsedRows = 0;
    for (const row of list) {
      const item = String(row?.item ?? '').trim();
      const quantity = Number(row?.quantity ?? row?.unitsSold);
      const meat = Number(row?.meat);
      if (!item || !Number.isFinite(quantity) || quantity <= 0 || !Number.isFinite(meat) || meat <= 0) {
        unparsedRows += 1;
        continue;
      }
      records.push({
        item,
        quantity,
        meat,
        copies: Number.isInteger(row?.receipts) && row.receipts > 0 ? row.receipts : 1,
        dateKey: typeof row?.date === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(row.date) ? row.date : null,
      });
    }
    return {
      format: 'json',
      parsedRows: records.length,
      unparsedRows,
      ...aggregateSalesRecords(records),
    };
  }

  const lines = trimmed.split(/\r?\n/);
  const isIncomeOpening = lines.some((l) => l.startsWith('zz:seal\t') || l.startsWith('sale:'));
  const records = [];
  let unparsedRows = 0;

  if (isIncomeOpening) {
    for (const line of lines) {
      if (!line.trim() || line.startsWith('meta:') || line.startsWith('zz:')) continue;
      const parsed = parseIncomeOpeningLine(line);
      if (!parsed || !parsed.valid) {
        unparsedRows += 1;
      } else {
        records.push(parsed);
      }
    }
    return {
      format: 'smm-income-opening',
      parsedRows: records.length,
      unparsedRows,
      ...aggregateSalesRecords(records),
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
    parsedRows: records.length,
    unparsedRows,
    ...aggregateSalesRecords(records),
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
  const minSales = Number.isInteger(options.minSales) && options.minSales > 0 ? options.minSales : 5;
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
  for (const raw of rawRows) {
    const item = String(raw?.item ?? '').trim();
    const volume14 = Number(raw?.volume14);
    const activeDays = raw?.activeDays === '' || raw?.activeDays === undefined ? MIN_ACTIVE_DAYS : Number(raw.activeDays);
    const maxDayShare = raw?.maxDayShare === '' || raw?.maxDayShare === undefined ? 0 : Number(raw.maxDayShare);
    const quotedPrice = Number(raw?.quotedPrice);
    const autosell = raw?.autosell === '' || raw?.autosell === undefined ? 0 : Number(raw.autosell);
    const existingStock = raw?.existingStock === '' || raw?.existingStock === undefined ? 0 : Number(raw.existingStock);

    if (!item || !Number.isFinite(volume14) || !Number.isFinite(quotedPrice)) {
      rejectedRows.push({ item: item || '(missing)', reason: 'malformed_row' });
      continue;
    }
    if (quotedPrice <= 0 || quotedPrice > MAX_BOUND) {
      rejectedRows.push({ item, reason: 'invalid_price' });
      continue;
    }
    if (volume14 < minSales) {
      rejectedRows.push({ item, reason: 'insufficient_volume' });
      continue;
    }
    if (!Number.isFinite(activeDays) || activeDays < MIN_ACTIVE_DAYS) {
      rejectedRows.push({ item, reason: 'insufficient_active_days' });
      continue;
    }
    if (!Number.isFinite(maxDayShare) || maxDayShare < 0 || maxDayShare > SPIKE_MAX_DAY_SHARE) {
      rejectedRows.push({ item, reason: 'single_day_spike' });
      continue;
    }
    validRows.push({
      item,
      key: normalizeItemKey(item),
      volume14: Math.floor(volume14),
      activeDays: Math.floor(activeDays),
      maxDayShare,
      quotedPrice,
      autosell: Math.max(0, Number.isFinite(autosell) ? autosell : 0),
      existingStock: Math.max(0, Number.isFinite(existingStock) ? Math.floor(existingStock) : 0),
    });
  }

  return { validRows, rejectedRows };
}

function parseMuseumGaps(text, options = {}) {
  const maxRankAgeDays = clamp(
    options.maxRankAgeDays === undefined ? 7 : Number(options.maxRankAgeDays),
    0,
    POLICY_MAX_HORIZON_DAYS
  );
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
  for (const raw of rawRows) {
    const item = String(raw?.item ?? '').trim();
    const quantity = Number(raw?.quantity);
    const unitPrice = Number(raw?.unitPrice);
    const points = raw?.points === '' || raw?.points === undefined ? 0.5 : Number(raw.points);
    const rankAgeDays = raw?.rankAgeDays === '' || raw?.rankAgeDays === undefined ? 0 : Number(raw.rankAgeDays);

    if (!item) {
      rejectedGaps.push({ item: '(missing)', reason: 'missing_item' });
      continue;
    }
    if (!Number.isFinite(rankAgeDays) || rankAgeDays < 0 || rankAgeDays > maxRankAgeDays) {
      rejectedGaps.push({ item, reason: 'stale_or_invalid_rank_age' });
      continue;
    }
    if (!Number.isFinite(quantity) || quantity <= 0 || quantity > MAX_BOUND) {
      rejectedGaps.push({ item, reason: 'invalid_quantity' });
      continue;
    }
    if (!Number.isFinite(unitPrice) || unitPrice <= 0 || unitPrice > MAX_BOUND) {
      rejectedGaps.push({ item, reason: 'invalid_price' });
      continue;
    }
    if (!Number.isFinite(points) || points <= 0 || points > 1.0) {
      rejectedGaps.push({ item, reason: 'invalid_points' });
      continue;
    }
    const totalCost = quantity * unitPrice;
    const pricePerPoint = totalCost / points;
    validGaps.push({
      item,
      quantity: Math.floor(quantity),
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
function smmLiquidUnitValue(average, volume14, surplus) {
  if (!(average > 0)) return 0;
  const q = (0.2 * Math.max(0, volume14)) / 14.0;
  const horizon = 180.0 * q;
  const l = surplus <= horizon ? 1.0 : surplus <= 0 ? 1.0 : horizon / surplus;
  return 0.9 * average * l;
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
  const horizonDays = clamp(
    options.horizonDays === undefined ? 7 : Number(options.horizonDays),
    0,
    POLICY_MAX_HORIZON_DAYS
  );
  const currentShare = clamp(
    options.currentShare === undefined ? 0.1 : Number(options.currentShare),
    0,
    POLICY_MAX_MARKET_SHARE
  );
  const observedDays =
    options.observedDays !== undefined && options.observedDays !== null
      ? Number(options.observedDays)
      : salesSummary?.observedSpanDays || 0;

  if (!Number.isFinite(observedDays) || observedDays <= 0) {
    return {
      valid: false,
      reason: 'positive observation window (--days or dated shop receipts) is required',
      items: [],
      rejectedMarketRows: marketParsed?.rejectedRows || [],
      summary: null,
    };
  }

  const validMarket = marketParsed?.validRows || [];
  if (validMarket.length === 0) {
    return {
      valid: false,
      reason: 'no valid market demand rows supplied',
      items: [],
      rejectedMarketRows: marketParsed?.rejectedRows || [],
      summary: null,
    };
  }

  const salesItems = salesSummary?.items || {};
  const calibratedItems = [];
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

  const sortedShares = [...shares].sort((a, b) => a - b);
  const sortedPriceRatios = [...priceRatios].sort((a, b) => a - b);
  const volumeWeightedShare = sumMarketDaily > 0 ? clamp(sumRealisedDaily / sumMarketDaily, 0, 1) : 0;
  const clampedVolumeWeightedShare = clamp(volumeWeightedShare, 0, POLICY_MAX_MARKET_SHARE);
  const q1Share = quantile(sortedShares, 0.25);
  const medianShare = quantile(sortedShares, 0.5);
  const q3Share = quantile(sortedShares, 0.75);

  return {
    valid: true,
    reason: 'calibrated liquidation factors from observed sales and valid market demand',
    parameters: {
      observedDays,
      horizonDays,
      currentShare,
    },
    items: calibratedItems,
    rejectedMarketRows: marketParsed?.rejectedRows || [],
    summary: {
      itemCount: calibratedItems.length,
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
  const upperFence = validGaps.length >= 4 && iqr > 0 ? q3 + 1.5 * iqr : null;
  const outliers = upperFence !== null ? validGaps.filter((g) => g.pricePerPoint > upperFence) : [];

  let budgetAllocation = null;
  if (hasBudget) {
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
      } else if (nextUnaffordablePlacePrice === 0) {
        nextUnaffordablePlacePrice = g.pricePerPoint;
      }
    }

    budgetAllocation = {
      budget,
      gapsFunded,
      spent,
      remainingBudget: remaining,
      marginalPlacePrice,
      impliedMilestoneValue: marginalPlacePrice / 2.0,
      nextUnaffordablePlacePrice,
      fundedItems,
    };
  }

  return {
    known: true,
    reason: hasBudget
      ? 'computed c* bracket from whole-gap allocation under supplied budget'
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
        `   Valid market items: ${s.itemCount} (${s.itemsWithSales} with sales, ${s.zeroTurnoverItems} zero-turnover stocked, ${liq.rejectedMarketRows.length} rejected market rows)`
      );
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
          `   Budget ${b.budget} Meat -> ${b.gapsFunded} whole gap(s) funded (spent ${b.spent}, left ${b.remainingBudget})`
        );
        lines.push(
          `   Implied c* bracket: [${Math.round(b.marginalPlacePrice)}, ${b.nextUnaffordablePlacePrice > 0 ? Math.round(b.nextUnaffordablePlacePrice) : 'unbounded'}] Meat/point (milestone c*/2 = ${Math.round(b.impliedMilestoneValue)})`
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

function parseCliArgs(argv) {
  const args = {};
  for (let i = 0; i < argv.length; i += 1) {
    const token = argv[i];
    if (token === '--json') {
      args.json = true;
    } else if (token === '--help' || token === '-h') {
      args.help = true;
    } else if (token.startsWith('--') && i + 1 < argv.length) {
      args[token.slice(2)] = argv[i + 1];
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
        'Usage: node tools/calibrate-museum-valuation.cjs [--sales <file>] [--days <n>] [--market <file>] [--gaps <file>] [--budget <meat>] [--horizon <days>] [--share <0..0.25>] [--max-rank-age <days>] [--min-sales <n>] [--json]',
    };
  }

  const report = {
    sales: null,
    liquidation: null,
    placePrice: null,
  };

  if (args.sales) {
    report.sales = parseSalesText(fs.readFileSync(args.sales, 'utf8'));
  }

  if (args.market) {
    const minSales = args['min-sales'] !== undefined ? Number(args['min-sales']) : 5;
    const marketParsed = parseMarketSnapshot(fs.readFileSync(args.market, 'utf8'), { minSales });
    report.liquidation = calibrateLiquidation(report.sales, marketParsed, {
      observedDays: args.days !== undefined ? Number(args.days) : undefined,
      horizonDays: args.horizon !== undefined ? Number(args.horizon) : 7,
      currentShare: args.share !== undefined ? Number(args.share) : 0.1,
    });
  }

  if (args.gaps) {
    const maxRankAgeDays = args['max-rank-age'] !== undefined ? Number(args['max-rank-age']) : 7;
    const gapsParsed = parseMuseumGaps(fs.readFileSync(args.gaps, 'utf8'), { maxRankAgeDays });
    report.placePrice = calibratePlacePrice(gapsParsed, {
      budget: args.budget !== undefined ? Number(args.budget) : undefined,
    });
  }

  return {
    exitCode: 0,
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
