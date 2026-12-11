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

test('parseSalesText parses smm-income-opening maps with duplicate receipt counts', () => {
  const opening = [
    'meta:epoch\t20261208:1:2771003',
    'sale:261205120000|5|bowl+of+scorpions|2300\t2',
    'sale:261208130000|1|bowl+of+scorpions|460\t1',
    'sale:badline\t1',
    'zz:seal\tcomplete-v1',
  ].join('\n');
  const parsed = cal.parseSalesText(opening);
  assert.equal(parsed.format, 'smm-income-opening');
  assert.equal(parsed.parsedRows, 2);
  assert.equal(parsed.unparsedRows, 1);
  assert.equal(parsed.totalReceipts, 3);
  assert.equal(parsed.totalUnits, 11);
  assert.equal(parsed.totalMeat, 5060);
  assert.equal(parsed.observedSpanDays, 4);
  assert.equal(parsed.items['bowl of scorpions'].unitsSold, 11);
  assert.equal(parsed.items['bowl of scorpions'].unitPrice, 460);
});

test('parseMarketSnapshot enforces minSales, activeDays, and 80% single-day spike filter', () => {
  const tsv = [
    'item\tvolume14\tactiveDays\tmaxDayShare\tquotedPrice\tautosell\texistingStock',
    'good item\t1400\t10\t0.25\t1000\t50\t10',
    'low vol\t4\t4\t0.25\t1000\t50\t0',
    'few days\t100\t2\t0.50\t1000\t50\t0',
    'spike item\t500\t5\t0.85\t1000\t50\t0',
    'bad price\t100\t5\t0.20\t0\t50\t0',
  ].join('\n');
  const parsed = cal.parseMarketSnapshot(tsv, { minSales: 5 });
  assert.equal(parsed.validRows.length, 1);
  assert.equal(parsed.validRows[0].item, 'good item');
  assert.deepEqual(
    parsed.rejectedRows.map((r) => [r.item, r.reason]),
    [
      ['low vol', 'insufficient_volume'],
      ['few days', 'insufficient_active_days'],
      ['spike item', 'single_day_spike'],
      ['bad price', 'invalid_price'],
    ]
  );
});

test('liquidation policy helpers match scripts/smmDailyPolicy.ash parity', () => {
  assert.equal(cal.smmDailyLiquidCapacity(1400, 7, 0.1), 70);
  assert.equal(cal.smmDailyLiquidCapacity(1400, 60, 0.9), 750); // clamped to 30d and 0.25
  assert.equal(cal.smmDailyLiquidValue(3, 68, 70, 800, 50), 1650);
  assert.equal(cal.smmDailyLiquidValue(10, 70000, 70, 800, 50), 500);
  assert.equal(Math.round(cal.smmLiquidUnitValue(1000, 140, 100)), 900);
  assert.equal(Math.round(cal.smmLiquidUnitValue(1000, 140, 720)), 450);
});

test('calibrateLiquidation reports zero-turnover, policy-clamped share, and price outliers without mutating settings', () => {
  const sales = cal.parseSalesText(
    JSON.stringify([
      { item: 'steady item', quantity: 70, meat: 63000, date: '2026-12-08' },
      { item: 'fast item', quantity: 350, meat: 140000, date: '2026-12-08' },
    ])
  );
  const market = cal.parseMarketSnapshot(
    JSON.stringify([
      { item: 'steady item', volume14: 1400, activeDays: 12, maxDayShare: 0.15, quotedPrice: 1000, autosell: 50, existingStock: 5 },
      { item: 'fast item', volume14: 1400, activeDays: 14, maxDayShare: 0.12, quotedPrice: 1000, autosell: 50, existingStock: 0 },
      { item: 'bowl of scorpions', volume14: 1400, activeDays: 14, maxDayShare: 0.10, quotedPrice: 460, autosell: 0, existingStock: 6943 },
    ])
  );
  const result = cal.calibrateLiquidation(sales, market, { observedDays: 7, horizonDays: 7, currentShare: 0.1 });
  assert.equal(result.valid, true);
  assert.equal(result.summary.itemCount, 3);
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

test('calibrateLiquidation refuses missing observation window or empty market data', () => {
  const emptySales = cal.parseSalesText('');
  const market = cal.parseMarketSnapshot(JSON.stringify([{ item: 'a', volume14: 100, activeDays: 5, maxDayShare: 0.2, quotedPrice: 100 }]));
  assert.equal(cal.calibrateLiquidation(emptySales, market, {}).valid, false);
  assert.equal(cal.calibrateLiquidation(emptySales, { validRows: [], rejectedRows: [] }, { observedDays: 7 }).valid, false);
});

test('calibratePlacePrice validates rank age, detects outliers, and brackets c* under budget', () => {
  const gapsText = [
    'item\tquantity\tunitPrice\tpoints\trankAgeDays',
    'cheap ten\t10\t5000\t0.5\t2',
    'mid full\t20\t10000\t1.0\t3',
    'next ten\t5\t30000\t0.5\t1',
    'mid high\t10\t20000\t0.5\t4',
    'extreme outlier\t100\t50000\t0.5\t0',
    'stale gap\t1\t100\t0.5\t12',
    'zero qty\t0\t100\t0.5\t0',
  ].join('\n');
  const parsed = cal.parseMuseumGaps(gapsText, { maxRankAgeDays: 7 });
  assert.equal(parsed.validGaps.length, 5);
  assert.equal(parsed.rejectedGaps.length, 2);

  // Without budget: frontier percentiles only, no invented c*
  const noBudget = cal.calibratePlacePrice(parsed);
  assert.equal(noBudget.known, true);
  assert.equal(noBudget.budgetAllocation, null);
  assert.equal(noBudget.frontier.min, 100000);
  assert.equal(noBudget.frontier.median, 300000);
  assert.equal(noBudget.outliers.length, 1);
  assert.equal(noBudget.outliers[0].item, 'extreme outlier');

  // With budget: whole-gap allocation matches smmMVCalibratePlacePrice
  const budgeted = cal.calibratePlacePrice(parsed, { budget: 260000 });
  assert.equal(budgeted.known, true);
  assert.equal(budgeted.budgetAllocation.gapsFunded, 2);
  assert.equal(budgeted.budgetAllocation.spent, 250000);
  assert.equal(budgeted.budgetAllocation.remainingBudget, 10000);
  assert.equal(budgeted.budgetAllocation.marginalPlacePrice, 200000);
  assert.equal(budgeted.budgetAllocation.impliedMilestoneValue, 100000);
  assert.equal(budgeted.budgetAllocation.nextUnaffordablePlacePrice, 300000);

  // Negative budget refused
  assert.equal(cal.calibratePlacePrice(parsed, { budget: -100 }).known, false);
});

test('runCli executes end-to-end in read-only mode for text and JSON reports', () => {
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

    const textRes = cal.runCli(['--sales', salesFile, '--market', marketFile, '--gaps', gapsFile, '--budget', '50000']);
    assert.equal(textRes.exitCode, 0);
    assert.match(textRes.output, /Realised-Sales Liquidation Calibration/);
    assert.match(textRes.output, /Museum Place Price \(c\*\) Calibration/);
    assert.match(textRes.output, /Read-only offline report/);

    const jsonRes = cal.runCli(['--sales', salesFile, '--market', marketFile, '--gaps', gapsFile, '--budget', '50000', '--json']);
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
