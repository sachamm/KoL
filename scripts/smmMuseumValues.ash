import <smmIotmRouteCore.ash>

record SmmMVQuote { boolean known; float value; float sale; float replacement; float utility; string reason; };

SmmMVQuote smmMVCombine(boolean rankKnown,int rankAge,int maxAge,int missing,float sale,float replacement,boolean explicitRankWeight,float utility) {
 SmmMVQuote result;
 if (!rankKnown || rankAge<0 || maxAge<0 || rankAge>maxAge || sale<0 || replacement<0 || utility<0) { result.reason="unknown or stale valuation inputs"; return result; }
 result.sale=sale; result.replacement=missing>0 ? replacement : 0;
 result.utility=explicitRankWeight && missing>0 ? utility : 0;
 if (missing>0 && replacement<=0 && result.utility<=0) { result.reason="a needed copy has no known replacement price or explicit rank weight"; return result; }
 result.value=max(sale,result.replacement)+result.utility;
 if (result.value>1000000000.0) { result.reason="valuation exceeds the supported bound"; return result; }
 result.known=true; result.reason="one-copy marginal snapshot; sale, retained value and rank utility are separate";
 return result;
}

SmmMVQuote smmMVQuote(item it,int maxAge) {
 SmmMVQuote unknown; unknown.reason="no fresh cached Museum evidence";
 if (!smmMuseumDisplayable(it) || !smmMuseumStored(it) || smmMuseumAgeDays(it)>maxAge || smmMuseumAgeDays(it)<0) return unknown;
 SmmMuseumEntry entry=smmMuseumEntry(it);
 if (entry.checked<=0 || entry.checked>smmMuseumNow() || entry.mine!=smmMuseumDisplay(it)) return unknown;
 SmmMuseumGoal goal=smmMuseumGoal(it);
 if (!goal.known) return unknown;
 float sale=smmIRSurplusValue(it,1); float replacement;
 string explicit=get_property("smm.IR.museumCopyValue."+it.to_int());
 if (explicit!="") replacement=max(0,explicit.to_float());
 else if (it.tradeable && smmIRMarkets[it].valid) replacement=min(smmIRReplacementPrices[it],smmPriceCap(smmIRMarkets[it].price));
 return smmMVCombine(goal.known,smmMuseumAgeDays(it),maxAge,smmMuseumMissing(it,goal),sale,replacement,
     get_property("smm.IR.museumRankValue")!="",smmMuseumProgress(it,1));
}

string smmMVJson(SmmMVQuote [item] quotes) {
 string result="{"; boolean any;
 foreach it, quote in quotes if (it!=$item[none] && quote.known && quote.value>=0 && quote.value<=1000000000.0) {
  result+=(any ? "," : "")+"\""+it.to_int()+"\":"+quote.value; any=true;
 }
 return result+"}";
}

void smmMVExport(boolean [item] requested,string output) {
 if (my_id()<1 || !smmMuseumEnabled()) abort("Museum value export requires an active character and collection policy.");
 if (!create_matcher("^smm-[A-Za-z0-9_.-]+\\.json$",output).find() || output.contains_text("..")) abort("Use a new smm-*.json preview filename without directories.");
 if (file_to_buffer(output).length()>0 || file_to_buffer(output+".tsv").length()>0) abort("Preview already exists; preserve it and choose a new filename.");
 int age=get_property("smm.IR.valueExportMaxRankAgeDays")=="" ? 7 : get_property("smm.IR.valueExportMaxRankAgeDays").to_int();
 if (age<0 || age>30) abort("Value export rank age must be from 0 to 30 days.");
 SmmMVQuote [item] quotes; int known;
 buffer evidence;
 evidence.append("item\tknown\tvalue\tsale\treplacement\trank_utility\tobserved\tcontext\treason\n");
 string context=my_id()+":"+my_ascensions()+":"+my_turncount()+":"+my_adventures();
 foreach it, include in requested if (include && it!=$item[none]) {
  SmmMVQuote quote=smmMVQuote(it,age); quotes[it]=quote;
  if (quote.known) known+=1;
  evidence.append(it.to_int()+"\t"+quote.known+"\t"+quote.value+"\t"+quote.sale+"\t"+quote.replacement+"\t"+quote.utility+"\t"+now_to_int()/1000+"\t"+context+"\t"+quote.reason+"\n");
 }
 if (known<1) abort("No requested item has a complete fresh marginal valuation; no preview written.");
 if (!evidence.buffer_to_file(output+".tsv")) abort("Could not write the valuation evidence; JSON not written.");
 buffer json; json.append(smmMVJson(quotes));
 if (!json.buffer_to_file(output)) abort("Could not write the JSON preview; evidence retained.");
 print("Wrote "+known+" marginal values to data/"+output+" and its evidence TSV. Review both before installing values as garbo_item_values.json; values change as stock, ranks and liquidity change.","blue");
}

// Offline calibration helpers: pure functions that derive implied Meat-per-Museum-place
// bounds (c*) and realised-sales liquidation deltas without mutating account settings.
record SmmMVPlaceGap {
 boolean valid;
 int quantity;
 int unitPrice;
 float points;
};

record SmmMVPlaceBounds {
 boolean known;
 int validGaps;
 int rejectedGaps;
 int gapsFunded;
 float marginalPlacePrice;
 float nextUnaffordablePlacePrice;
 float minPlacePrice;
 float maxPlacePrice;
 string reason;
};

SmmMVPlaceBounds smmMVCalibratePlacePrice(SmmMVPlaceGap [int] gaps, int budget) {
 SmmMVPlaceBounds result;
 if (budget < 0) {
  result.reason = "negative budget cannot calibrate Museum place price";
  return result;
 }
 SmmMVPlaceGap [int] clean;
 foreach i, g in gaps {
  if (!g.valid || g.quantity <= 0 || g.unitPrice <= 0 || g.points <= 0.0 || g.points > 1.0 || g.quantity > 1000000000 || g.unitPrice > 1000000000) {
   result.rejectedGaps += 1;
   continue;
  }
  clean[count(clean)] = g;
 }
 result.validGaps = count(clean);
 if (result.validGaps == 0) {
  result.reason = "no valid buyable Museum gaps supplied";
  return result;
 }
 sort clean by (value.quantity * 1.0 * value.unitPrice) / value.points;
 // Record full observed frontier bounds across all valid gaps, then perform
 // strict prefix allocation so marginalPlacePrice <= nextUnaffordablePlacePrice
 // is never inverted by skipping a larger, cheaper-per-point gap.
 foreach i, g in clean {
  float pricePerPoint = (g.quantity * 1.0 * g.unitPrice) / g.points;
  if (i == 0) result.minPlacePrice = pricePerPoint;
  result.maxPlacePrice = pricePerPoint;
 }
 int remaining = budget;
 foreach i, g in clean {
  int totalCost = g.quantity * g.unitPrice;
  float pricePerPoint = (totalCost * 1.0) / g.points;
  if (totalCost <= remaining) {
   remaining -= totalCost;
   result.gapsFunded += 1;
   result.marginalPlacePrice = pricePerPoint;
  } else {
   result.nextUnaffordablePlacePrice = pricePerPoint;
   break;
  }
 }
 result.known = true;
 if (result.gapsFunded == 0) result.reason = "budget funds no whole gap; nextUnaffordablePlacePrice is the lower frontier";
 else if (result.nextUnaffordablePlacePrice <= 0.0) result.reason = "budget funds all supplied gaps; marginalPlacePrice is the upper observed bound";
 else result.reason = "calibrated c* prefix bracket [marginalPlacePrice, nextUnaffordablePlacePrice] from supplied gaps";
 return result;
}

record SmmMVLiquidCalibration {
 boolean valid;
 float marketDailyRate;
 float realisedDailyRate;
 float realisedShare;
 float clampedShare;
 float realisedUnitPrice;
 float priceRatio;
 int modeledCapacity;
 int calibratedCapacity;
 int capacityDelta;
 float shareDelta;
 string reason;
};

SmmMVLiquidCalibration smmMVCalibrateLiquidation(int observedUnitsSold, int observedMeat, int observedDays, int marketVolume14Days, int quotedPrice, int currentHorizonDays, float currentShare) {
 SmmMVLiquidCalibration result;
 if (observedDays <= 0 || marketVolume14Days <= 0 || quotedPrice <= 0 || observedUnitsSold < 0 || observedMeat < 0) {
  result.reason = "invalid or missing liquidation calibration inputs";
  return result;
 }
 if (observedUnitsSold > 0 && observedMeat <= 0) {
  result.reason = "positive realised sales require positive realised Meat proceeds";
  return result;
 }
 if (observedUnitsSold == 0 && observedMeat > 0) {
  result.reason = "positive Meat proceeds require positive realised units sold";
  return result;
 }
 result.marketDailyRate = marketVolume14Days / 14.0;
 result.realisedDailyRate = observedUnitsSold / (observedDays * 1.0);
 result.realisedShare = min(1.0, max(0.0, result.realisedDailyRate / result.marketDailyRate));
 result.clampedShare = min(0.25, max(0.0, result.realisedShare));
 if (observedUnitsSold > 0) {
  result.realisedUnitPrice = observedMeat / (observedUnitsSold * 1.0);
  result.priceRatio = result.realisedUnitPrice / (quotedPrice * 1.0);
 }
 float boundedCurrentShare = min(0.25, max(0.0, currentShare));
 result.modeledCapacity = smmDailyLiquidCapacity(marketVolume14Days, currentHorizonDays, boundedCurrentShare);
 result.calibratedCapacity = smmDailyLiquidCapacity(marketVolume14Days, currentHorizonDays, result.clampedShare);
 result.capacityDelta = result.calibratedCapacity - result.modeledCapacity;
 result.shareDelta = result.clampedShare - boundedCurrentShare;
 result.valid = true;
 if (observedUnitsSold == 0) result.reason = "zero realised turnover in observation window; calibrated share is 0";
 else if (result.realisedShare > 0.25) result.reason = "realised share exceeds policy ceiling; clamped to 0.25";
 else result.reason = "calibrated liquidation share and price ratio from realised sales";
 return result;
}
