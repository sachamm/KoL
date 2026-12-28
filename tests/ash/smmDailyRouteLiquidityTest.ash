import <smmIotmRoute.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }
void equal(float got, float want, string why) { check(smmIRSame(got,want),why+": got "+got+", expected "+want); }
void seed(item it, int stock) {
 smmIRPrices[it]=1000; smmIRReplacementPrices[it]=1500;
 SmmNRMarket market; market.valid=true; market.price=800; market.volume=1400; market.activeDays=10;
 smmIRMarkets[it]=market; smmIRTestStock[it]=stock;
 SmmMuseumGoal goal; goal.known=true;
 smmMuseumGoals[it]=goal; smmMuseumKeeps[it]=0;
}
void main() {
 smmIRMarketTestMode=true;
 item it=$item[seal tooth]; int floorValue=max(0,autosell_price(it));
 seed(it,103);
 equal(smmIRSaleCapacity(it),105,"same seven-day, fifteen-percent completed-sale capacity as grind accounting");
 equal(smmIRSurplusValue(it,3),1600+floorValue,"only two new copies get the market premium");
 equal(smmIRRewardValue(it,3),1600+floorValue,"met Museum goal does not add retained value");
 check(smmIRGainRun(it,10)==2,"production batch stops at the market tier boundary");
 equal(smmIRSurplusValue(it,0),0,"zero quantity has no sale value");
 equal(smmIRRewardValue(it,-2),0,"negative reward quantity is not income");
 float input=smmIRInputValue(it,1);
 smmIRTestStock[it]=70000;
 equal(smmIRSurplusValue(it,10),10*floorValue,"large existing stock removes the premium");
 equal(smmIRInputValue(it,1),input,"illiquid outputs never cheapen consumed input opportunity cost");
 equal(smmIRSaleValue(it),1000,"the input quote remains separate from marginal output value");
 SmmMuseumGoal need; need.known=true; need.first=3; need.first_minimum=1; need.tenth=1;
 smmMuseumGoals[it]=need;
 equal(smmIRRewardValue(it,5),4500+2*floorValue,"three retained copies and two surplus copies are not double credited");
 check(smmIRGainRun(it,10)==1,"an earlier rank milestone still bounds batching before the price tier");
 need.first_minimum=3; need.tenth=3; smmMuseumGoals[it]=need;
 check(smmIRGainRun(it,10)==3,"retained-copy tier bounds batching when the milestone matches it");
 SmmMuseumGoal unknown; smmMuseumGoals[it]=unknown;
 equal(smmIRRewardValue(it,5),5*floorValue,"unknown rank gets no invented avoided-purchase credit");
 seed(it,0); smmIRMarkets[it].valid=false;
 equal(smmIRSurplusValue(it,2),2*floorValue,"invalid demand evidence falls back to autosell");
 seed(it,0); smmIRMarkets[it].volume=0;
 equal(smmIRSurplusValue(it,2),2*floorValue,"zero demand has no premium capacity");
 item token=$item[fat loot token];
 seed(token,0); smmIRPrices[token]=2000; smmIRReplacementPrices[token]=3000;
 check(!token.tradeable,"fixture currency is untradeable");
 equal(smmIRSurplusValue(token,2),2*max(0,autosell_price(token)),"unexecuted currency conversion is not sale proceeds");
 smmMuseumGoals[token]=need;
 equal(smmIRRewardValue(token,2),6000,"explicit replacement value can still fund retained untradeable copies");
 equal(smmIRSaleValue(token),2000,"conversion opportunity quote remains available for input costs");
 seed(it,0); smmIRPrices[it]=10000; smmIRReplacementPrices[it]=0; smmIRMarkets[it].price=8000;
 SmmRPResource [string] pools; pools["route.paid"]=new SmmRPResource("one paid turn",1,true,"");
 SmmRPAction [string] candidates;
 candidates["loot"]=smmRPNewAction("produce one copy",1,smmIRRewardValue(it));
 candidates["loot"].adventure_delta=-1; candidates["loot"].costs["route.paid"]=1;
 candidates["cash"]=smmRPNewAction("earn cash",1,6000);
 candidates["cash"].adventure_delta=-1; candidates["cash"].costs["route.paid"]=1;
 SmmRPReservation [int] reservations;
 SmmRPContext context=new SmmRPContext("liquidity.fixture",5000,false,0,20000);
 SmmRPPlan plan=smmRPSolve(candidates,pools,reservations,context);
 check(plan.valid && plan.quantity["loot"]==1 && plan.quantity["cash"]==0,"solver can select profitable liquid production");
 smmIRTestStock[it]=70000;
 candidates["loot"].direct_meat=smmIRRewardValue(it);
 plan=smmRPSolve(candidates,pools,reservations,context);
 check(plan.valid && plan.quantity["loot"]==0 && plan.quantity["cash"]==1,"saturated output changes the actual paid-turn choice");
 string before=smmIRStateSignature(); smmIRTestStock[it]+=1; string after=smmIRStateSignature();
 SmmIRResult result; result.success=true; int [string] queued;
 SmmIRWork own; own.kind="craft"; own.product=it; smmIRWorkers["fixture"]=own;
 check(smmIRMaterialChange("nobody",1,result,before,after,queued)=="unknown action" && !(smmIRWorkers contains "nobody"),"an unknown action replans and is not added to the workers");
 check(before!=after && smmIRMaterialChange("fixture",1,result,before,after,queued)=="","an action's own output does not replan when no later action uses it");
 queued["fixture"]=2;
 check(smmIRMaterialChange("fixture",1,result,before,after,queued).contains_text("stock"),"an action with units still queued replans when its own output's stock changes");
 SmmIRWork elsewhere; elsewhere.kind="craft"; elsewhere.product=$item[ketchup]; smmIRWorkers["fixture"]=elsewhere;
 check(smmIRMaterialChange("fixture",1,result,before,after,queued)=="","an incidental stock change the action does not use does not replan");
 smmIRWorkers["fixture"]=own;
 queued["fixture"]=1;
 check(smmIRMaterialChange("fixture",1,result,before,after,queued)=="","an action's last unit does not replan for its own output");
 remove queued["fixture"];
 SmmIRWork later; later.kind="craft"; later.product=it; smmIRWorkers["later"]=later; queued["later"]=1;
 check(smmIRMaterialChange("fixture",1,result,before,after,queued).contains_text("stock"),"valued stock changes invalidate the queued plan when a later action uses the item");
 queued["later"]=0;
 check(smmIRMaterialChange("fixture",1,result,before,after,queued)=="","a later action that is no longer queued does not count");
 remove smmIRWorkers["later"];
 smmIRMarketTestMode=false; clear(smmIRMarkets); smmIRQuotes=1000000;
 SmmNRMarket capped=smmIRMarket($item[disco ball]);
 check(!capped.valid && smmIRQuotes==1000000,"exhausted quote budget authorizes no HTTP lookup or market premium");
 // Reserve-floor denials never consume smmIRQuotes or sticky-memoize; explicit overrides persist.
 boolean prevPgM = smmPGFixtureMode; string prevPgD = smmPGDateOverride; string prevPgF = smmPGFileOverride; string prevPgC = smmPricegunContext();
 smmPGFixtureMode = true; smmPGDateOverride = "20261220"; smmPGFileOverride = "smm-pricegun-route-test.txt";
 clear(smmPGTestProps); clear(smmPGResponses); clear(smmPGFailed);
 smmPGFileLoaded = true; smmPGLoadedDay = "20261220"; smmPGRequestsToday = 0; smmPGFailuresInARow = 0;
 string [int] emptyPg; map_to_file(emptyPg, smmPGFileOverride);
 smmPGTestProps[kSmmPGRequestsKey] = "487";
 item testBall = $item[disco ball]; clear(smmIRMarkets); remove smmSpendAverages[testBall]; remove smmSpendMarketResponses[testBall];
 int todayDay = now_to_int() / 86400000; buffer histBuf;
 for (int d = 2; d <= 5; d++) {
  if (d > 2) histBuf.append(",");
  histBuf.append("{\"date\":\"" + timestamp_to_date((todayDay - d) * 86400000 + 43200000, "yyyy-MM-dd") + "T00:00:00.000Z\",\"volume\":20,\"value\":5000}");
 }
 smmPGFixture[testBall] = "{\"itemId\":" + testBall.to_int() + ",\"value\":{\"__decimal__\":\"5000\"},\"sales\":[{\"unitPrice\":{\"__decimal__\":\"5000\"},\"quantity\":25}],\"history\":[" + histBuf.to_string() + "]}";
 smmPricegunSetContext("normal"); smmIRQuotes = 0; boolean allDen = true;
 for (int k = 0; k < 200; k++) if (smmIRMarket(testBall).valid) allDen = false;
 check(allDen && smmIRQuotes == 0 && !(smmIRMarkets contains testBall), "200 denied smmIRMarket calls use 0 quotes and skip memo");
 boolean prevPropM = smmIRPropTestMode; smmIRPropTestMode = true; clear(smmIRPrices); clear(smmIRReplacementPrices);
 string ovKey = "smm.IR.museumCopyValue." + testBall.to_int(); smmIRTestProps[ovKey] = "12345";
 smmIRSaleValue(testBall);
 check(smmIRReplacementPrices[testBall] == 12345 && !(smmIRPrices contains testBall), "explicit museumCopyValue override preserved under reserve-floor denial");
 remove smmIRTestProps[ovKey]; smmIRPropTestMode = prevPropM; clear(smmIRPrices); clear(smmIRReplacementPrices);
 smmIRQuotes = 0; smmPricegunMarkFinishTerminal();
 check(!smmPGAdmitNow("normal"), "craft reserve remains after finish releases");
 smmPricegunMarkCraftTerminal();
 SmmNRMarket recM = smmIRMarket(testBall);
 check(recM.valid && recM.price > 0 && smmIRQuotes == 1 && (smmIRMarkets contains testBall), "post-release smmIRMarket fetches once & memoizes");
 map_to_file(emptyPg, smmPGFileOverride); clear(smmPGTestProps); clear(smmPGResponses); clear(smmPGFailed);
 smmPGFixtureMode = prevPgM; smmPGDateOverride = prevPgD; smmPGFileOverride = prevPgF; smmPricegunSetContext(prevPgC);
 clear(smmIRMarkets); remove smmSpendAverages[testBall]; remove smmSpendMarketResponses[testBall];
 check(smmRunReserve($item[gas can])==10 && smmRunReserve($item[shard of double-ice])==4 && smmRunReserve($item[disco ball])==0,
  "run reserves keep the shadow orrery's 10 gas cans and the shards of double-ice");
 check(smmRunReserveBuys($item[gas can]) && !smmRunReserveBuys($item[drum machine]) && smmRunReserve($item[drum machine])==26
  && !smmRunReserveBuys($item[Arr, M80]) && smmRunReserve($item[Arr, M80])==2,
  "garbo's and the diet's items are kept but not bought by reserve.stock");
 check(smmRunReserveBuys($item[carbonated water lily]) && smmRunReserve($item[carbonated water lily])==92,
  "reserve.stock buys carbonated water lilies, the overdrunk MP source (Sacha's card, 2026-12-16)");
 smmRunReserves();
 int rows=0; boolean rowsOk=true;
 foreach mode, it, n in smmRunReserveFileMap { rows+=1; if ((mode!="buy" && mode!="keep") || it==$item[none] || n<1 || (mode=="buy" && !it.tradeable)) rowsOk=false; }
 check(rowsOk && rows==count(smmRunReserves()) && rows>=30, "every run reserve row has a valid mode, a known item, a positive quantity, and buy rows are tradeable");
 check(smmRunReserveInInventory(10,0,true,10) && !smmRunReserveInInventory(0,10,true,10) && !smmRunReserveInInventory(3,2,false,10) && smmRunReserveInInventory(3,0,false,10),
  "reserves count as stocked only in inventory; closeted copies are taken out first");
 check(smmRunReserveShortfall(1,10)==9 && smmRunReserveShortfall(12,10)==0, "reserve stock buys only the shortfall");
 // #335: the Dec 14 quotes (500 and 499) were 7% and 4% over their average-plus-10% limits
 // of 467 and 481 (averages about 425 and 438); reserve.stock still buys them.
 check(smmRunReserveCap(500,425.0,smmRunReserveItemCap($item[gas can]))==850
  && smmRunReserveCap(499,438.0,smmRunReserveItemCap($item[shard of double-ice]))==876,
  "Dec 14 reserve quotes still buy: the cap is twice the average, not the average plus 10%");
 check(smmRunReserveCap(500,425.0,0)>=500 && smmRunReserveCap(499,438.0,1000)>=499,
  "the #335 cases are at or under their reserve caps, so reserve.stock buys them");
 // #424: a spiked mall price no longer raises the cap with it
 check(smmRunReserveCap(50000,500.0,0)==1000 && smmRunReserveCap(50000,500.0,0)<50000,
  "a spiked mall price (50,000 against an average of 500) is refused: the cap stays at twice the average");
 check(smmRunReserveCap(600,250.0,0)==500 && smmRunReserveCap(600,250.0,0)<600,
  "a mall price above twice the average sale price is refused");
 check(smmRunReserveCap(400,1000.0,0)==800, "twice a below-average mall price still caps the buy");
 check(smmRunReserveCap(900,600.0,1000)==1000 && smmRunReserveCap(1001,600.0,1000)==1000,
  "the item cap stays the lowest limit when it is under both doubled prices");
 // #424: no Pricegun average
 check(smmRunReserveCap(500,0.0,0)==0, "with no Pricegun average and no item cap the row is not bought");
 check(smmRunReserveCap(499,0.0,1000)==998 && smmRunReserveCap(1000,0.0,1000)==1000,
  "with no Pricegun average a row with an item cap buys when the mall price is at or under it");
 check(smmRunReserveCap(1001,0.0,1000)==1000 && smmRunReserveCap(1001,0.0,1000)<1001,
  "with no Pricegun average a mall price above the item cap is refused");
 check(smmRunReserveCap(0,500.0,1000)==0 && smmRunReserveCap(-1,500.0,0)==0 && smmRunReserveCap(0,0.0,1000)==0,
  "reserve purchases require a positive current quote");
 check(smmRunReserveCapWhy(500,0.0,0).contains_text("no Pricegun average and no item cap")
  && smmRunReserveCapWhy(1001,0.0,1000).contains_text("item cap 1000")
  && smmRunReserveCapWhy(50000,500.0,0).contains_text("2x average 1000")
  && smmRunReserveCapWhy(1001,600.0,1000).contains_text("and item cap 1000"),
  "a refused reserve row says which limit refused it");
 check(smmRunReserveFromCloset(0,9,10)==9 && smmRunReserveFromCloset(4,9,10)==6 && smmRunReserveFromCloset(12,3,10)==0,
  "closeted copies fill the reserve before anything is bought");
 check(smmRunReserveItemCap($item[shard of double-ice])==1000, "the shard of double-ice keeps its 1,000 Meat cap");
 remove smmMuseumKeeps[$item[gas can]];
 check(smmMuseumKeep($item[gas can])>=10,"gas cans below the orrery stock are never Museum stock");
 // PR 3: troll mall-listing guard for Museum replacement prices (mermaid's purse 666,666 vs verified avg 180)
 check(smmIRReplacementPriceFrom(666666, false, 0, 180.0) == 198, "troll mall quote (666,666) is capped at smmPriceCap(180) = 198 when verified Pricegun avg exists");
 check(smmIRReplacementPriceFrom(666666, true, 5000, 180.0) == 5000, "explicit museumCopyValue override still takes precedence");
 check(smmIRReplacementPriceFrom(1500, false, 0, 0.0) == 1500, "missing Pricegun avg preserves raw quote");
 check(smmIRReplacementPriceFrom(150, false, 0, 180.0) == 150, "cheap mall listing under verified avg keeps lower live quote");
 // Production smmIRResolveReplacementPrice integration across smmIRMarkets, smmPGResponses, uncached, and smm.IR.museumCopyValue.<id>
 item rpIt = $item[seal tooth];
 int rpId = rpIt.to_int();
 string rpDate = now_to_string("yyyy-MM-dd");
 smmPGFileLoaded = true;
 smmPGLoadedDay = smmPGDay();
 clear(smmIRMarkets);
 remove smmPGResponses[rpId];
 check(smmIRResolveReplacementPrice(rpIt, 666666, "") == 666666, "uncached production lookup preserves raw quote without live Pricegun fetch");
 smmPGResponses[rpId] = "{\"itemId\":" + rpId + ",\"value\":{\"__decimal__\":\"180\"},\"sales\":[{\"unitPrice\":{\"__decimal__\":\"180\"},\"quantity\":5}],\"history\":[{\"date\":\"" + rpDate + "\",\"volume\":5,\"price\":{\"__decimal__\":\"180\"}}]}";
 check(smmIRResolveReplacementPrice(rpIt, 666666, "") == 198, "cached smmPGResponses average caps troll mall quote to 198");
 check(smmIRResolveReplacementPrice(rpIt, 666666, "   ") == 198, "whitespace-only override is ignored and falls through to Pricegun cap");
 SmmNRMarket rpMkt; rpMkt.valid = true; rpMkt.price = 200;
 smmIRMarkets[rpIt] = rpMkt;
 check(smmIRResolveReplacementPrice(rpIt, 666666, "") == 220, "valid smmIRMarkets price takes priority over cached smmPGResponses (220)");
 check(smmIRResolveReplacementPrice(rpIt, 666666, "5000") == 5000, "explicit museumCopyValue.<id> override wins over market and Pricegun cap");
 // Two-argument production resolver reads smm.IR.museumCopyValue.<id> (for tradeable and untradeable items)
 string rpPref = "smm.IR.museumCopyValue." + rpId;
 string wrongPref = "smm.iotmRoute.museumCopyValue." + rpId;
 string tokenPref = "smm.IR.museumCopyValue." + token.to_int();
 smmIRPropTestMode = true;
 clear(smmIRTestProps);
 try {
  smmIRTestProps[wrongPref] = "99999";
  check(smmIRResolveReplacementPrice(rpIt, 666666) == 220, "two-argument resolver ignores wrong smm.iotmRoute namespace");
  smmIRTestProps[rpPref] = "5000";
  check(smmIRResolveReplacementPrice(rpIt, 666666) == 5000, "two-argument resolver reads smm.IR.museumCopyValue.<id> for tradeable items");
  smmIRTestProps[rpPref] = "  ";
  check(smmIRResolveReplacementPrice(rpIt, 666666) == 220, "two-argument resolver ignores whitespace-only smm.IR.museumCopyValue.<id>");
  remove smmIRTestProps[rpPref];
  clear(smmIRMarkets);
  smmPGFileLoaded = false;
  check(smmIRResolveReplacementPrice(rpIt, 0) == 0 && !smmPGFileLoaded, "quote <= 0 without override short-circuits before smmPGLoad()");
  smmIRTestProps[tokenPref] = "7500";
  check(smmIRResolveReplacementPrice(token, 0) == 7500, "two-argument resolver honors smm.IR.museumCopyValue.<id> for untradeable items");

  // End-to-end route scoring consumers (smmIRSaleValue, smmIRRewardValue, smmIRInputValue) must also obey the troll-listing guard
  smmIRQuoteTestMode = true;
  clear(smmIRTestQuotes);
  smmIRTestQuotes[rpIt] = 666666;
  smmPGFileLoaded = true;
  smmPGLoadedDay = smmPGDay();
  smmMuseumGoals[rpIt] = need;
  remove smmIRTestProps[rpPref];
  clear(smmIRMarkets);
  clear(smmIRPrices);
  clear(smmIRReplacementPrices);
  smmIRQuotes = 0;
  equal(smmIRSaleValue(rpIt), 198 * 0.8, "smmIRSaleValue caps troll mall quote to 198 before saleDiscount (not 533,333)");
  equal(smmIRReplacementPrices[rpIt], 198, "smmIRSaleValue caches capped replacement price (198)");
  equal(smmIRRewardValue(rpIt, 1), 198, "smmIRRewardValue uses capped price (198) for Museum-needed item under troll mall listing");
  equal(smmIRInputValue(rpIt, 1), 198, "smmIRInputValue uses capped price (198) for Museum-needed item under troll mall listing");

  // With valid smmIRMarkets (price 200 -> cap 220), consumers use 220
  smmIRMarkets[rpIt] = rpMkt;
  clear(smmIRPrices);
  clear(smmIRReplacementPrices);
  smmIRQuotes = 0;
  equal(smmIRRewardValue(rpIt, 1), 220, "smmIRRewardValue uses smmIRMarkets cap (220) over Pricegun");
  equal(smmIRInputValue(rpIt, 1), 220, "smmIRInputValue uses smmIRMarkets cap (220) over Pricegun");

  // With explicit smm.IR.museumCopyValue.<id> override (5000), Museum consumers use 5000 while sale value stays guarded (176)
  smmIRTestProps[rpPref] = "5000";
  clear(smmIRPrices);
  clear(smmIRReplacementPrices);
  smmIRQuotes = 0;
  equal(smmIRSaleValue(rpIt), 220 * 0.8, "explicit Museum override does not inflate resale value");
  equal(smmIRRewardValue(rpIt, 1), 5000, "smmIRRewardValue honors explicit smm.IR.museumCopyValue.<id> override");
  equal(smmIRInputValue(rpIt, 1), 5000, "smmIRInputValue honors explicit smm.IR.museumCopyValue.<id> override");
 } finally {
  clear(smmIRTestQuotes);
  smmIRQuoteTestMode = false;
  clear(smmIRTestProps);
  smmIRPropTestMode = false;
 }
 clear(smmIRMarkets);
 remove smmPGResponses[rpId];
 if (failures==0) print("PASS smmDailyRouteLiquidityTest: "+checks+" checks");
 else print("FAILED smmDailyRouteLiquidityTest: "+failures+" of "+checks);
}
