import <smmMuseumValues.ash>
int checks; int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 SmmMVQuote quote=smmMVCombine(true,0,7,5,10,100,false,5000);
 check(quote.known && quote.value==100 && quote.utility==0,"needed-copy replacement does not invent a Meat price for rank utility");
 quote=smmMVCombine(true,0,7,5,10,100,true,5000);
 check(quote.value==5100 && quote.sale==10 && quote.replacement==100 && quote.utility==5000,"an explicit rank weight remains visible separately from sale value");
 quote=smmMVCombine(true,0,7,0,10,100,true,5000);
 check(quote.value==10 && quote.utility==0 && quote.replacement==0,"completed collection tiers use the next copy's bounded sale value");
 check(!smmMVCombine(false,0,7,5,10,100,true,5000).known && !smmMVCombine(true,8,7,5,10,100,true,5000).known,"unknown and stale rankings cannot authorize a static override");
 check(!smmMVCombine(true,0,7,5,10,0,false,0).known,"unknown retained-copy value is omitted rather than treated as disposable surplus");
 SmmMVQuote [item] rows; rows[$item[seal tooth]]=smmMVCombine(true,0,7,0,10,0,false,0);
 rows[$item[helmet turtle]]=smmMVCombine(false,0,7,0,100,0,false,0);
 string json=smmMVJson(rows);
 check(json=="{\""+$item[seal tooth].to_int()+"\":10.0}" || json=="{\""+$item[seal tooth].to_int()+"\":10}","garbo JSON uses canonical numeric item keys and omits unknown rows");
 clear(rows);
 check(smmMVJson(rows)=="{}","an empty preview is valid JSON without invented values");

 // Offline Museum place-price (c*) calibration bounds
 SmmMVPlaceGap [int] gaps;
 check(!smmMVCalibratePlacePrice(gaps, 100000).known, "empty gap list produces unknown place-price bounds");
 SmmMVPlaceGap g0; g0.valid = true; g0.quantity = 10; g0.unitPrice = 5000; g0.points = 0.5; // 50k cost, 100k/pt
 SmmMVPlaceGap g1; g1.valid = true; g1.quantity = 20; g1.unitPrice = 10000; g1.points = 1.0; // 200k cost, 200k/pt
 SmmMVPlaceGap g2; g2.valid = true; g2.quantity = 5; g2.unitPrice = 30000; g2.points = 0.5; // 150k cost, 300k/pt
 SmmMVPlaceGap bad; bad.valid = true; bad.quantity = 0; bad.unitPrice = 1000; bad.points = 0.5;
 SmmMVPlaceGap badPts; badPts.valid = true; badPts.quantity = 1; badPts.unitPrice = 1000; badPts.points = 1.5;
 gaps[0] = g2; gaps[1] = bad; gaps[2] = g0; gaps[3] = g1; gaps[4] = badPts;
 check(!smmMVCalibratePlacePrice(gaps, -1).known, "negative budget is rejected");
 SmmMVPlaceBounds bounds = smmMVCalibratePlacePrice(gaps, 260000);
 check(bounds.known && bounds.validGaps == 3 && bounds.rejectedGaps == 2, "calibration filters invalid gaps including points > 1.0 and counts them");
 check(bounds.gapsFunded == 2 && bounds.marginalPlacePrice == 200000.0 && bounds.nextUnaffordablePlacePrice == 300000.0,
     "budget funds cheapest Meat-per-point gaps first and brackets c*");
 check(bounds.minPlacePrice == 100000.0 && bounds.maxPlacePrice == 300000.0, "observed min and max Meat-per-point bounds are recorded");
 // Prefix-allocation invariant: skipping a larger cheap-per-point gap must not fund a pricier-per-point gap and invert the bracket
 SmmMVPlaceGap [int] prefixGaps;
 SmmMVPlaceGap bigCheap; bigCheap.valid = true; bigCheap.quantity = 200; bigCheap.unitPrice = 1000; bigCheap.points = 1.0; // 200k cost, 200k/pt
 SmmMVPlaceGap smallPricier; smallPricier.valid = true; smallPricier.quantity = 150; smallPricier.unitPrice = 1000; smallPricier.points = 0.5; // 150k cost, 300k/pt
 prefixGaps[0] = smallPricier; prefixGaps[1] = bigCheap;
 SmmMVPlaceBounds nonInverted = smmMVCalibratePlacePrice(prefixGaps, 150000);
 check(nonInverted.known && nonInverted.gapsFunded == 0 && nonInverted.marginalPlacePrice == 0.0 && nonInverted.nextUnaffordablePlacePrice == 200000.0 && nonInverted.maxPlacePrice == 300000.0,
     "prefix allocation stops at first unaffordable frontier gap and never produces an inverted c* bracket");
 SmmMVPlaceBounds tight = smmMVCalibratePlacePrice(gaps, 10000);
 check(tight.known && tight.gapsFunded == 0 && tight.marginalPlacePrice == 0.0 && tight.nextUnaffordablePlacePrice == 100000.0,
     "budget below cheapest whole gap reports zero funded and preserves lower frontier");
 SmmMVPlaceBounds ample = smmMVCalibratePlacePrice(gaps, 1000000);
 check(ample.known && ample.gapsFunded == 3 && ample.marginalPlacePrice == 300000.0 && ample.nextUnaffordablePlacePrice == 0.0,
     "budget funding all gaps reports upper observed bound");

 // Offline realised-sales liquidation calibration
 check(!smmMVCalibrateLiquidation(10, 1000, 0, 140, 100, 7, 0.1).valid, "zero observation days is rejected");
 check(!smmMVCalibrateLiquidation(10, 1000, 7, 0, 100, 7, 0.1).valid, "zero market volume is rejected");
 check(!smmMVCalibrateLiquidation(10, 0, 7, 140, 100, 7, 0.1).valid, "positive units with zero Meat is rejected");
 check(!smmMVCalibrateLiquidation(0, 500, 7, 140, 100, 7, 0.1).valid, "zero units with positive Meat is rejected");
 SmmMVLiquidCalibration zeroTurn = smmMVCalibrateLiquidation(0, 0, 7, 1400, 460, 7, 0.1);
 check(zeroTurn.valid && zeroTurn.realisedShare == 0.0 && zeroTurn.clampedShare == 0.0 && zeroTurn.modeledCapacity == 70 && zeroTurn.calibratedCapacity == 0 && zeroTurn.capacityDelta == -70,
     "zero realised turnover calibrates share and capacity to zero without mutating settings");
 SmmMVLiquidCalibration matchShare = smmMVCalibrateLiquidation(70, 63000, 7, 1400, 1000, 7, 0.1);
 check(matchShare.valid && matchShare.realisedShare > 0.099 && matchShare.realisedShare < 0.101 && matchShare.capacityDelta == 0 && matchShare.priceRatio > 0.899 && matchShare.priceRatio < 0.901,
     "realised sales matching 10% share and 90% quoted price produce zero capacity delta");
 SmmMVLiquidCalibration highShare = smmMVCalibrateLiquidation(350, 350000, 7, 1400, 1000, 7, 0.1);
 check(highShare.valid && highShare.realisedShare > 0.49 && highShare.clampedShare == 0.25 && highShare.calibratedCapacity == 175 && highShare.capacityDelta == 105,
     "realised share above 25% is clamped to the policy ceiling");

 if (failures==0) print("PASS smmMuseumValuesTest: "+checks+" checks"); else print("FAILED smmMuseumValuesTest: "+failures+" of "+checks);
}
