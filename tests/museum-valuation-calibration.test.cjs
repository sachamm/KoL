'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const test = require('node:test');

const cal = require('../tools/calibrate-museum-valuation.cjs');

test('parseShopLogLine parses valid KoLmafia shop receipts and omits buyer names', () => {
  const rec = cal.parseShopLogLine('12: 12/08/26 14:22:05 SomeBuyer bought 1,250 (bowl of scorpions) for 575,000 Meat.');
  assert.equal(rec.valid, true);
  assert.equal(rec.dateKey, '2026-12-08');
  assert.equal(rec.item, 'bowl of scorpions');
  assert.equal(rec.quantity, 1250);
  assert.equal(rec.meat, 575000);
  assert.equal(rec.unitPrice, 460);
  assert.equal(Object.hasOwn(rec, 'buyer'), false);
  assert.equal(JSON.stringify(rec).includes('SomeBuyer'), false);
});

test('parseShopLogLine rejects invalid dates and zero values', () => {
  assert.equal(cal.parseShopLogLine('02/29/26 10:00:00 Buyer bought 1 (seal tooth) for 100 Meat.').valid, false);
  assert.equal(cal.parseShopLogLine('13/01/26 10:00:00 Buyer bought 1 (seal tooth) for 100 Meat.').valid, false);
  assert.equal(cal.parseShopLogLine('12/01/26 25:00:00 Buyer bought 1 (seal tooth) for 100 Meat.').valid, false);
  assert.equal(cal.parseShopLogLine('12/01/26 10:00:00 Buyer bought 0 (seal tooth) for 100 Meat.').valid, false);
  assert.equal(cal.parseShopLogLine('12/01/26 10:00:00 Buyer bought 1 (seal tooth) for 0 Meat.').valid, false);
  assert.equal(cal.parseShopLogLine('unparseable garbage line').valid, false);
});

test('parseSalesText parses sealed smm-income-opening maps and rejects unreliable/unparsed/mismatched snapshots', () => {
  const validOpening = [
    'meta:epoch\t20261208:1:2771003',
    'meta:shopReliable\ttrue',
    'meta:shopRows\t3',
    'meta:shopUnknown\t0',
    'sale:261205120000|5|bowl+of+scorpions|2300\t2',
    'sale:261208130000|1|bowl+of+scorpions|460\t1',
    'zz:seal\tcomplete-v1',
  ].join('\n');
  const parsed = cal.parseSalesText(validOpening);
  assert.equal(parsed.format, 'smm-income-opening');
  assert.equal(parsed.reliable, true);
  assert.equal(parsed.parsedRows, 2);
  assert.equal(parsed.unparsedRows, 0);
  assert.equal(parsed.totalReceipts, 3);
  assert.equal(parsed.totalUnits, 11);
  assert.equal(parsed.totalMeat, 5060);
  assert.equal(parsed.items['bowl of scorpions'].unitsSold, 11);
  assert.equal(parsed.items['bowl of scorpions'].unitPrice, 460);

  const unreliable = [
    'meta:shopReliable\tfalse',
    'meta:shopRows\t0',
    'meta:shopUnknown\t0',
    'zz:seal\tcomplete-v1',
  ].join('\n');
  const parsedUnreliable = cal.parseSalesText(unreliable);
  assert.equal(parsedUnreliable.reliable, false);
  assert.match(parsedUnreliable.reliabilityReason, /shopReliable/);

  const withUnknown = [
    'meta:shopReliable\ttrue',
    'meta:shopRows\t3',
    'meta:shopUnknown\t3',
    'zz:seal\tcomplete-v1',
  ].join('\n');
  const parsedUnknown = cal.parseSalesText(withUnknown);
  assert.equal(parsedUnknown.reliable, false);
  assert.equal(parsedUnknown.unparsedRows, 3);

  const rowCountMismatch = [
    'meta:shopReliable\ttrue',
    'meta:shopRows\t10',
    'meta:shopUnknown\t0',
    'zz:seal\tcomplete-v1',
  ].join('\n');
  const parsedMismatch = cal.parseSalesText(rowCountMismatch);
  assert.equal(parsedMismatch.reliable, false);
  assert.match(parsedMismatch.reliabilityReason, /meta:shopRows=10/);

  const unsealed = ['meta:shopReliable\ttrue', 'meta:shopRows\t1', 'sale:261208130000|1|seal+tooth|100\t1'].join('\n');
  assert.equal(cal.parseSalesText(unsealed).reliable, false);
});

test('parseMarketSnapshot requires demand-quality evidence and enforces minSales, activeDays, and spike filter', () => {
  const tsv = [
    'item\tvolume14\tactiveDays\tmaxDayShare\tquotedPrice\tautosell\texistingStock',
    'good item\t1400\t10\t0.25\t1000\t50\t10',
    'GOOD ITEM\t1400\t10\t0.25\t1000\t50\t10',
    'low vol\t4\t4\t0.25\t1000\t50\t0',
    'few days\t100\t2\t0.50\t1000\t50\t0',
    'spike item\t500\t5\t0.85\t1000\t50\t0',
    'bad price\t100\t5\t0.20\t0\t50\t0',
    'missing days\t100\t\t0.20\t500\t50\t0',
    'missing spike\t100\t5\t\t500\t50\t0',
  ].join('\n');
  const parsed = cal.parseMarketSnapshot(tsv, { minSales: 5 });
  assert.equal(parsed.validRows.length, 1);
  assert.equal(parsed.validRows[0].item, 'good item');
  assert.deepEqual(
    parsed.rejectedRows.map((r) => [r.item, r.reason]),
    [
      ['GOOD ITEM', 'duplicate_item'],
      ['low vol', 'insufficient_volume'],
      ['few days', 'insufficient_active_days'],
      ['spike item', 'single_day_spike'],
      ['bad price', 'invalid_price'],
      ['missing days', 'missing_active_days'],
      ['missing spike', 'missing_spike_data'],
    ]
  );

  // JSON omitting activeDays or maxDayShare must also be rejected
  const jsonParsed = cal.parseMarketSnapshot(JSON.stringify([{ item: 'unverified', volume14: 100, quotedPrice: 500 }]));
  assert.equal(jsonParsed.validRows.length, 0);
  assert.equal(jsonParsed.rejectedRows[0].reason, 'missing_active_days');
});

test('liquidation policy helpers match scripts/smmDailyPolicy.ash parity', () => {
  assert.equal(cal.smmDailyLiquidCapacity(1400, 7, 0.1), 70);
  assert.equal(cal.smmDailyLiquidCapacity(1400, 60, 0.9), 750); // clamped to 30d and 0.25
  assert.equal(cal.smmDailyLiquidValue(3, 68, 70, 800, 50), 1650);
  assert.equal(cal.smmDailyLiquidValue(10, 70000, 70, 800, 50), 500);
  assert.equal(Math.round(cal.smmLiquidUnitValue(1000, 2, 100, 5)), 900);
  assert.equal(Math.round(cal.smmLiquidUnitValue(1000, 2, 720, 5)), 450);
  assert.equal(cal.smmLiquidUnitValue(1000, 0, 0, 5), 5);
});

test('calibrateLiquidation excludes unstocked items, reports unmatched sales, and flags zero-turnover and outliers', () => {
  const sales = cal.parseSalesText(
    JSON.stringify([
      { item: 'steady item', quantity: 70, meat: 63000, date: '2026-12-08' },
      { item: 'fast item', quantity: 350, meat: 140000, date: '2026-12-08' },
      { item: 'untracked item', quantity: 2, meat: 5000, date: '2026-12-08' },
    ])
  );
  const market = cal.parseMarketSnapshot(
    JSON.stringify([
      { item: 'steady item', volume14: 1400, activeDays: 12, maxDayShare: 0.15, quotedPrice: 1000, autosell: 50, existingStock: 5 },
      { item: 'fast item', volume14: 1400, activeDays: 14, maxDayShare: 0.12, quotedPrice: 1000, autosell: 50, existingStock: 0 },
      { item: 'bowl of scorpions', volume14: 1400, activeDays: 14, maxDayShare: 0.10, quotedPrice: 460, autosell: 0, existingStock: 6943 },
      { item: 'unstocked candidate', volume14: 1400, activeDays: 14, maxDayShare: 0.10, quotedPrice: 900, autosell: 0, existingStock: 0 },
    ])
  );
  const result = cal.calibrateLiquidation(sales, market, { observedDays: 7, horizonDays: 7, currentShare: 0.1 });
  assert.equal(result.valid, true);
  assert.equal(result.summary.itemCount, 3);
  assert.equal(result.summary.unstockedExcludedItems, 1);
  assert.equal(result.unstockedMarketRows[0].item, 'unstocked candidate');
  assert.equal(result.summary.unmatchedSalesItems, 1);
  assert.equal(result.summary.unmatchedSalesMeat, 5000);
  assert.equal(result.summary.itemsWithSales, 2);
  assert.equal(result.summary.zeroTurnoverItems, 1);
  assert.equal(result.summary.priceOutliers, 1);

  const byName = Object.fromEntries(result.items.map((r) => [r.item, r]));
  assert.equal(byName['steady item'].capacityDelta, 0);
  assert.equal(Math.round(byName['steady item'].priceRatio * 100), 90);
  assert.equal(byName['steady item'].priceOutlier, false);

  assert.equal(byName['fast item'].clampedShare, 0.25);
  assert.equal(byName['fast item'].calibratedCapacity, 175);
  assert.equal(byName['fast item'].priceOutlier, true); // 400 / 1000 = 0.40 < 0.5

  assert.equal(byName['bowl of scorpions'].zeroTurnover, true);
  assert.equal(byName['bowl of scorpions'].calibratedCapacity, 0);
  assert.equal(byName['bowl of scorpions'].capacityDelta, -70);
});

test('calibrateLiquidation rejects missing sales, unreliable sales, missing --days, and all-unstocked markets', () => {
  const market = cal.parseMarketSnapshot(
    JSON.stringify([{ item: 'a', volume14: 100, activeDays: 5, maxDayShare: 0.2, quotedPrice: 100, existingStock: 10 }])
  );
  // Missing sales summary (--market without --sales)
  assert.equal(cal.calibrateLiquidation(null, market, { observedDays: 7 }).valid, false);

  // Dated sales without explicit --days must NOT infer window from receipt span
  const datedSales = cal.parseSalesText('12/01/26 09:00:00 Alice bought 10 (a) for 1,000 Meat.');
  assert.equal(cal.calibrateLiquidation(datedSales, market, {}).valid, false);

  // Unreliable smm-income-opening snapshot
  const unreliableSales = cal.parseSalesText('meta:shopReliable\tfalse\nzz:seal\tcomplete-v1\n');
  assert.equal(cal.calibrateLiquidation(unreliableSales, market, { observedDays: 7 }).valid, false);

  // Unrecognized JSON sales object structure (not array or { sales: [...] })
  const badJsonSales = cal.parseSalesText(JSON.stringify({ item: 'a', quantity: 70, meat: 63000 }));
  assert.equal(badJsonSales.reliable, false);
  assert.equal(cal.calibrateLiquidation(badJsonSales, market, { observedDays: 7 }).valid, false);
  // Explicitly empty JSON array remains valid zero-sales input for stocked market
  const emptyArraySales = cal.parseSalesText('[]');
  assert.equal(emptyArraySales.reliable, true);
  assert.equal(cal.calibrateLiquidation(emptyArraySales, market, { observedDays: 7 }).valid, true);

  // All-unstocked market with declared-empty sales
  const emptySales = cal.parseSalesText('', { noSales: true });
  assert.equal(emptySales.reliable, true);
  const unstockedMarket = cal.parseMarketSnapshot(
    JSON.stringify([{ item: 'a', volume14: 100, activeDays: 5, maxDayShare: 0.2, quotedPrice: 100, existingStock: 0 }])
  );
  assert.equal(cal.calibrateLiquidation(emptySales, unstockedMarket, { observedDays: 7 }).valid, false);

  // Cumulative log whose receipt span exceeds declared --days must be rejected
  const wideSpanSales = cal.parseSalesText(
    [
      '11/01/26 09:00:00 Alice bought 10 (a) for 1,000 Meat.',
      '12/10/26 09:00:00 Bob bought 10 (a) for 1,000 Meat.',
    ].join('\n')
  );
  const spanTooWide = cal.calibrateLiquidation(wideSpanSales, market, { observedDays: 7 });
  assert.equal(spanTooWide.valid, false);
  assert.match(spanTooWide.reason, /exceeds declared observation window/);

  // Filtering the same cumulative log with --from/--to isolates the 7-day window cleanly
  const windowedSales = cal.parseSalesText(
    [
      '11/01/26 09:00:00 Alice bought 10 (a) for 1,000 Meat.',
      '12/05/26 09:00:00 Bob bought 5 (a) for 500 Meat.',
    ].join('\n'),
    { from: '2026-12-01', to: '2026-12-07' }
  );
  assert.equal(windowedSales.filteredOutRows, 1);
  assert.equal(windowedSales.totalUnits, 5);
  assert.equal(cal.calibrateLiquidation(windowedSales, market, { observedDays: 7 }).valid, true);
});

test('calibratePlacePrice requires rank age, integer quantity, detects outliers, and preserves non-inverted prefix bracket', () => {
  const gapsText = [
    'item\tquantity\tunitPrice\tpoints\trankAgeDays',
    'cheap ten\t10\t5000\t0.5\t2',
    'mid full\t20\t10000\t1.0\t3',
    'next ten\t5\t30000\t0.5\t1',
    'mid high\t10\t20000\t0.5\t4',
    'extreme outlier\t100\t50000\t0.5\t0',
    'stale gap\t1\t100\t0.5\t12',
    'missing age\t1\t100\t0.5\t',
    'fractional qty\t1.5\t100\t0.5\t1',
    'zero qty\t0\t100\t0.5\t0',
  ].join('\n');
  const parsed = cal.parseMuseumGaps(gapsText, { maxRankAgeDays: 7 });
  assert.equal(parsed.validGaps.length, 5);
  assert.equal(parsed.rejectedGaps.length, 4);
  assert.deepEqual(
    parsed.rejectedGaps.map((r) => [r.item, r.reason]),
    [
      ['stale gap', 'stale_or_invalid_rank_age'],
      ['missing age', 'missing_rank_age'],
      ['fractional qty', 'invalid_quantity'],
      ['zero qty', 'invalid_quantity'],
    ]
  );

  // Without budget: frontier percentiles only, no invented c*
  const noBudget = cal.calibratePlacePrice(parsed);
  assert.equal(noBudget.known, true);
  assert.equal(noBudget.budgetAllocation, null);
  assert.equal(noBudget.frontier.min, 100000);
  assert.equal(noBudget.frontier.median, 300000);
  assert.equal(noBudget.outliers.length, 1);
  assert.equal(noBudget.outliers[0].item, 'extreme outlier');

  // With budget: strict prefix allocation
  const budgeted = cal.calibratePlacePrice(parsed, { budget: 260000 });
  assert.equal(budgeted.known, true);
  assert.equal(budgeted.budgetAllocation.gapsFunded, 2);
  assert.equal(budgeted.budgetAllocation.spent, 250000);
  assert.equal(budgeted.budgetAllocation.remainingBudget, 10000);
  assert.equal(budgeted.budgetAllocation.marginalPlacePrice, 200000);
  assert.equal(budgeted.budgetAllocation.impliedHalfPointMilestoneValue, 100000);
  assert.equal(budgeted.budgetAllocation.nextUnaffordablePlacePrice, 300000);

  // Non-inverted bracket invariant: skipping a 200k (200k/pt) gap must NOT fund a 150k (300k/pt) gap
  const prefixTest = cal.parseMuseumGaps(
    JSON.stringify([
      { item: 'big cheap', quantity: 200, unitPrice: 1000, points: 1.0, rankAgeDays: 1 },
      { item: 'small pricier', quantity: 150, unitPrice: 1000, points: 0.5, rankAgeDays: 1 },
    ])
  );
  const nonInverted = cal.calibratePlacePrice(prefixTest, { budget: 150000 });
  assert.equal(nonInverted.budgetAllocation.gapsFunded, 0);
  assert.equal(nonInverted.budgetAllocation.marginalPlacePrice, 0);
  assert.equal(nonInverted.budgetAllocation.nextUnaffordablePlacePrice, 200000);

  // Negative budget refused
  assert.equal(cal.calibratePlacePrice(parsed, { budget: -100 }).known, false);
});

test('runCli validates numeric arguments strictly and executes end-to-end in read-only mode', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kol-mv-cal-'));
  try {
    const salesFile = path.join(dir, 'shop.txt');
    const marketFile = path.join(dir, 'market.json');
    const gapsFile = path.join(dir, 'gaps.tsv');
    fs.writeFileSync(
      salesFile,
      [
        '12/01/26 09:00:00 Alice bought 30 (seal tooth) for 27,000 Meat.',
        '12/07/26 18:00:00 Bob bought 40 (seal tooth) for 36,000 Meat.',
      ].join('\n')
    );
    fs.writeFileSync(
      marketFile,
      JSON.stringify([
        { item: 'seal tooth', volume14: 1400, activeDays: 14, maxDayShare: 0.1, quotedPrice: 1000, autosell: 5, existingStock: 10 },
      ])
    );
    fs.writeFileSync(
      gapsFile,
      ['item\tquantity\tunitPrice\tpoints\trankAgeDays', 'seal tooth\t10\t1000\t0.5\t1'].join('\n')
    );

    // Invalid CLI flags and numeric arguments throw instead of being ignored or propagating NaN
    assert.throws(() => cal.runCli(['--gaps', gapsFile, '--budjet', '50000']), /Unknown option/);
    assert.throws(() => cal.runCli(['--gaps', gapsFile, '--max-rank-age', 'abc']), /--max-rank-age/);
    assert.throws(() => cal.runCli(['--market', marketFile, '--sales', salesFile, '--days', '7', '--min-sales', '0']), /--min-sales/);
    assert.throws(() => cal.runCli(['--market', marketFile, '--sales', salesFile, '--days', '7', '--min-sales', '1.5']), /--min-sales/);
    assert.throws(() => cal.runCli(['--market', marketFile, '--sales', salesFile, '--days', '7', '--share', '0.5']), /--share/);
    assert.throws(() => cal.runCli(['--market', marketFile, '--sales', salesFile, '--days', '7', '--horizon', 'abc']), /--horizon/);
    assert.throws(() => cal.runCli(['--market', marketFile, '--sales', salesFile, '--days', '0']), /--days/);
    assert.throws(() => cal.runCli(['--market', marketFile, '--sales', salesFile, '--from', '2026-12-01']), /--from and --to/);
    assert.throws(() => cal.runCli(['--market', marketFile, '--sales', salesFile, '--from', '2026-12-07', '--to', '2026-12-01']), /inverted/);

    // --from/--to derives the 7-day window and filters receipts cleanly
    const fromToRes = cal.runCli([
      '--sales',
      salesFile,
      '--from',
      '2026-12-01',
      '--to',
      '2026-12-07',
      '--market',
      marketFile,
      '--json',
    ]);
    assert.equal(fromToRes.exitCode, 0);
    assert.equal(JSON.parse(fromToRes.output).liquidation.parameters.observedDays, 7);

    const textRes = cal.runCli([
      '--sales',
      salesFile,
      '--days',
      '7',
      '--market',
      marketFile,
      '--gaps',
      gapsFile,
      '--budget',
      '50000',
    ]);
    assert.equal(textRes.exitCode, 0);
    assert.match(textRes.output, /Realised-Sales Liquidation Calibration/);
    assert.match(textRes.output, /Museum Place Price \(c\*\) Calibration/);
    assert.match(textRes.output, /Read-only offline report/);

    const jsonRes = cal.runCli([
      '--sales',
      salesFile,
      '--days',
      '7',
      '--market',
      marketFile,
      '--gaps',
      gapsFile,
      '--budget',
      '50000',
      '--json',
    ]);
    assert.equal(jsonRes.exitCode, 0);
    const parsed = JSON.parse(jsonRes.output);
    assert.equal(parsed.liquidation.valid, true);
    assert.equal(parsed.liquidation.summary.clampedVolumeWeightedShare, 0.1);
    assert.equal(parsed.placePrice.known, true);
    assert.equal(parsed.placePrice.budgetAllocation.marginalPlacePrice, 20000);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test('parseSalesText skips non-sale keys in real smm-income-opening snapshots and validates JSON calendar dates', () => {
  const realOpening = [
    'meta:epoch\t20261211:42',
    'meta:meat\t1500000',
    'meta:shopReliable\ttrue',
    'meta:shopUnknown\t0',
    'meta:shopRows\t2',
    'inv:seal tooth\t10',
    'stock:spices\t25',
    'closet:1\t3',
    'sale:261201120000|5|seal+tooth|5000\t2',
    'zz:seal\tcomplete-v1',
  ].join('\n');
  const parsedOpening = cal.parseSalesText(realOpening);
  assert.equal(parsedOpening.format, 'smm-income-opening');
  assert.equal(parsedOpening.reliable, true);
  assert.equal(parsedOpening.unparsedRows, 0);
  assert.equal(parsedOpening.totalReceipts, 2);
  assert.equal(parsedOpening.items['seal tooth'].unitsSold, 10);

  // Opening snapshots omitting meta:shopReliable or meta:shopUnknown must be rejected as incomplete
  const missingReliable = cal.parseSalesText(
    ['meta:shopUnknown\t0', 'meta:shopRows\t0', 'zz:seal\tcomplete-v1'].join('\n')
  );
  assert.equal(missingReliable.reliable, false);
  assert.match(missingReliable.reliabilityReason, /missing meta:shopReliable/);

  const missingUnknown = cal.parseSalesText(
    ['meta:shopReliable\ttrue', 'meta:shopRows\t0', 'zz:seal\tcomplete-v1'].join('\n')
  );
  assert.equal(missingUnknown.reliable, false);
  assert.match(missingUnknown.reliabilityReason, /missing meta:shopUnknown/);

  // Impossible calendar date in JSON receipt must be rejected as malformed, not silently filtered out
  const badDateJson = JSON.stringify([
    { item: 'seal tooth', quantity: 5, meat: 5000, date: '2026-02-30' },
  ]);
  const parsedBadDate = cal.parseSalesText(badDateJson, { from: '2026-02-01', to: '2026-02-28' });
  assert.equal(parsedBadDate.reliable, false);
  assert.equal(parsedBadDate.unparsedRows, 1);
  assert.equal(parsedBadDate.parsedRows, 0);

  const badMonthJson = JSON.stringify([
    { item: 'seal tooth', quantity: 5, meat: 5000, date: '2026-13-45' },
  ]);
  const parsedBadMonth = cal.parseSalesText(badMonthJson);
  assert.equal(parsedBadMonth.reliable, false);
  assert.equal(parsedBadMonth.unparsedRows, 1);
});

test('calibratePlacePrice preserves upper-tail outlier detection when IQR is zero and rejects duplicate or missing-points gaps', () => {
  const zeroIqrGaps = cal.parseMuseumGaps(
    JSON.stringify([
      { item: 'gap 1', quantity: 1, unitPrice: 100, points: 1.0, rankAgeDays: 1 },
      { item: 'gap 2', quantity: 1, unitPrice: 100, points: 1.0, rankAgeDays: 1 },
      { item: 'gap 3', quantity: 1, unitPrice: 100, points: 1.0, rankAgeDays: 1 },
      { item: 'gap 4', quantity: 1, unitPrice: 100, points: 1.0, rankAgeDays: 1 },
      { item: 'huge outlier', quantity: 1, unitPrice: 1000000, points: 1.0, rankAgeDays: 1 },
      { item: 'gap 1', quantity: 1, unitPrice: 200, points: 1.0, rankAgeDays: 1 },
      { item: 'no points', quantity: 1, unitPrice: 100, rankAgeDays: 1 },
    ])
  );
  assert.equal(zeroIqrGaps.validGaps.length, 5);
  assert.deepEqual(
    zeroIqrGaps.rejectedGaps.map((r) => r.reason),
    ['duplicate_item', 'missing_points']
  );

  const res = cal.calibratePlacePrice(zeroIqrGaps);
  assert.equal(res.known, true);
  assert.equal(res.frontier.p25, 100);
  assert.equal(res.frontier.p75, 100);
  assert.equal(res.frontier.upperOutlierFence, 100);
  assert.equal(res.outliers.length, 1);
  assert.equal(res.outliers[0].item, 'huge outlier');

  // Identical prices with zero IQR produce no false outliers
  const flatGaps = cal.parseMuseumGaps(
    JSON.stringify([
      { item: 'flat 1', quantity: 1, unitPrice: 100, points: 1.0, rankAgeDays: 1 },
      { item: 'flat 2', quantity: 1, unitPrice: 100, points: 1.0, rankAgeDays: 1 },
      { item: 'flat 3', quantity: 1, unitPrice: 100, points: 1.0, rankAgeDays: 1 },
      { item: 'flat 4', quantity: 1, unitPrice: 100, points: 1.0, rankAgeDays: 1 },
    ])
  );
  assert.equal(cal.calibratePlacePrice(flatGaps).outliers.length, 0);
});

test('parseMarketSnapshot flags duplicate items even when the earlier row failed validation', () => {
  const market = cal.parseMarketSnapshot(
    JSON.stringify([
      { item: 'seal tooth', volume14: 100, quotedPrice: -5, activeDays: 7, maxDayShare: 0.2 },
      { item: 'seal tooth', volume14: 100, quotedPrice: 1000, activeDays: 7, maxDayShare: 0.2 },
    ])
  );
  assert.equal(market.validRows.length, 0);
  assert.deepEqual(
    market.rejectedRows.map((r) => r.reason),
    ['invalid_price', 'duplicate_item']
  );
});

// #465: a zero-byte or failed export used to count as reliable evidence of zero
// sales, giving a calibration with a 0% realised share; the CLI also exited 0
// on an INCOMPLETE report.
test('an empty sales file is unreliable unless the caller declares the window had no sales', () => {
  const market = cal.parseMarketSnapshot(
    JSON.stringify([{ item: 'a', volume14: 100, activeDays: 5, maxDayShare: 0.2, quotedPrice: 100, existingStock: 10 }])
  );

  for (const text of ['', '   \n\t\n', undefined, null]) {
    const empty = cal.parseSalesText(text);
    assert.equal(empty.format, 'empty');
    assert.equal(empty.reliable, false);
    assert.match(empty.reliabilityReason, /sales file is empty/);
    const liq = cal.calibrateLiquidation(empty, market, { observedDays: 7 });
    assert.equal(liq.valid, false);
    assert.match(liq.reason, /cannot attribute turnover/);
    assert.equal(liq.summary, null);
  }

  // Only the literal `true` declares it; a window filter alone does not.
  assert.equal(cal.parseSalesText('', { from: '2026-12-01', to: '2026-12-07' }).reliable, false);
  assert.equal(cal.parseSalesText('', { noSales: 'true' }).reliable, false);

  const declared = cal.parseSalesText('', { noSales: true });
  assert.equal(declared.reliable, true);
  assert.equal(declared.reliabilityReason, null);
  const liq = cal.calibrateLiquidation(declared, market, { observedDays: 7 });
  assert.equal(liq.valid, true);
  assert.equal(liq.summary.zeroTurnoverItems, 1);
  assert.equal(liq.summary.volumeWeightedShare, 0);

  // Evidence that says "no sales" in its own format needs no flag.
  assert.equal(cal.parseSalesText('[]').reliable, true);
  const sealed = cal.parseSalesText('meta:shopReliable\ttrue\nmeta:shopUnknown\t0\nmeta:shopRows\t0\nzz:seal\tcomplete-v1\n');
  assert.equal(sealed.format, 'smm-income-opening');
  assert.equal(sealed.reliable, true);
});

test('the CLI exits 2 on an INCOMPLETE report and 0 only when every requested section calibrated', () => {
  const { spawnSync } = require('node:child_process');
  const cli = path.join(__dirname, '..', 'tools', 'calibrate-museum-valuation.cjs');
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kol-mv-cal-'));
  try {
    const emptySales = path.join(dir, 'empty-shop.txt');
    const salesFile = path.join(dir, 'shop.txt');
    const marketFile = path.join(dir, 'market.json');
    const gapsFile = path.join(dir, 'gaps.tsv');
    const noGapsFile = path.join(dir, 'no-gaps.tsv');
    fs.writeFileSync(emptySales, '');
    fs.writeFileSync(salesFile, '12/01/26 09:00:00 Alice bought 30 (seal tooth) for 27,000 Meat.\n');
    fs.writeFileSync(
      marketFile,
      JSON.stringify([
        { item: 'seal tooth', volume14: 1400, activeDays: 14, maxDayShare: 0.1, quotedPrice: 1000, autosell: 5, existingStock: 10 },
      ])
    );
    fs.writeFileSync(gapsFile, ['item\tquantity\tunitPrice\tpoints\trankAgeDays', 'seal tooth\t10\t1000\t0.5\t1'].join('\n'));
    fs.writeFileSync(noGapsFile, 'item\tquantity\tunitPrice\tpoints\trankAgeDays\n');

    // The failure scenario: a zero-byte export.
    const empty = cal.runCli(['--sales', emptySales, '--days', '7', '--market', marketFile, '--json']);
    assert.equal(empty.exitCode, 2);
    const emptyReport = JSON.parse(empty.output);
    assert.equal(emptyReport.sales.reliable, false);
    assert.equal(emptyReport.liquidation.valid, false);
    assert.equal(emptyReport.liquidation.summary, null);
    const emptyText = cal.runCli(['--sales', emptySales, '--days', '7', '--market', marketFile]);
    assert.equal(emptyText.exitCode, 2);
    assert.match(emptyText.output, /Status: INCOMPLETE \(sales evidence is unreliable or incomplete \(sales file is empty/);
    assert.doesNotMatch(emptyText.output, /realised share/);

    // --sales alone still says why it is unreliable.
    const salesOnly = cal.runCli(['--sales', emptySales]);
    assert.equal(salesOnly.exitCode, 2);
    assert.match(salesOnly.output, /Sales evidence: UNRELIABLE \(sales file is empty/);

    // Declared, the same file calibrates as zero turnover.
    const declared = cal.runCli(['--sales', emptySales, '--no-sales-in-window', '--days', '7', '--market', marketFile, '--json']);
    assert.equal(declared.exitCode, 0);
    assert.equal(JSON.parse(declared.output).liquidation.valid, true);
    assert.equal(JSON.parse(declared.output).liquidation.summary.zeroTurnoverItems, 1);

    // The flag contradicts a file that has sales, and means nothing without --sales.
    assert.throws(() => cal.runCli(['--sales', salesFile, '--no-sales-in-window', '--days', '7', '--market', marketFile]), /--no-sales-in-window applies only to an empty --sales file/);
    assert.throws(() => cal.runCli(['--gaps', gapsFile, '--no-sales-in-window']), /--no-sales-in-window/);

    // Other INCOMPLETE reasons exit 2 as well: no window, no sales file, no gaps.
    assert.equal(cal.runCli(['--sales', salesFile, '--market', marketFile]).exitCode, 2);
    assert.equal(cal.runCli(['--market', marketFile, '--days', '7']).exitCode, 2);
    assert.equal(cal.runCli(['--gaps', noGapsFile]).exitCode, 2);
    assert.equal(cal.runCli(['--sales', salesFile, '--days', '7', '--market', marketFile, '--gaps', noGapsFile]).exitCode, 2);
    assert.equal(cal.runCli(['--sales', salesFile, '--days', '7', '--market', marketFile, '--gaps', gapsFile]).exitCode, 0);
    assert.equal(cal.runCli(['--gaps', gapsFile]).exitCode, 0);

    // End to end through the real process: stdout carries the report, the status the verdict.
    const proc = spawnSync(process.execPath, [cli, '--sales', emptySales, '--days', '7', '--market', marketFile], { encoding: 'utf8' });
    assert.equal(proc.status, 2);
    assert.match(proc.stdout, /Status: INCOMPLETE/);
    const okProc = spawnSync(process.execPath, [cli, '--sales', salesFile, '--days', '7', '--market', marketFile], { encoding: 'utf8' });
    assert.equal(okProc.status, 0);
    assert.match(okProc.stdout, /Volume-weighted realised share/);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
