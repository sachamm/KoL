import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }
SmmSpendGap gap(item it, int quantity, int estimate, int limit, boolean ten) {
 SmmSpendGap g;
 g.it = it; g.quantity = quantity; g.estimate = estimate; g.limit = limit; g.toTen = ten;
 return g;
}
void testCraftTransfers() {
 item it=$item[gimlet];
 string key=smmCraftMuseumKey(it);
 string history="smm.IR.lastMuseumDeposit";
 string [string] state;
 smmCraftFileOverride="test-ordinary-"+now_to_int();
 smmCraftFixturePrefs[key]="5";
 check(!smmMuseumFinishDeposit(state,"",it,5,true,0,3,5,2) && smmCraftFixturePrefs[key]=="2" &&
    smmCraftFixturePrefs[history]==it.to_int()+":3;","partial confirmed transfer releases only moved copies");
 check(smmMuseumFinishDeposit(state,"",it,2,false,3,5,2,0) && smmCraftFixturePrefs[key]=="0" &&
    smmCraftFixturePrefs[history]==it.to_int()+":3;"+it.to_int()+":2;","false submission with confirmed movement is booked");
 foreach routeName in $strings[standalone,daily] {
    smmCraftFileOverride="test-deposit-"+routeName+"-"+now_to_int()+"-"+random(1000000);
    clear(state); clear(smmCraftFixturePrefs);
    state["epoch"]=smmDEpoch();
    string origin=routeName=="daily" ? smmDEpoch()+"/close.spend/9" : "";
    if (origin!="") state["candidate"]=origin;
    smmCraftFixturePrefs[key]="5"; smmCraftFixturePrefs[smmCraftHoldKey(it)]="5";
    string id=smmMuseumBeginDeposit(state,it,2,origin);
    state[id+".inventory"]="5";
    check(id!="" && smmCraftSave(state) && smmCraftRead(state) && smmCraftBlocked(state),"deposit intent blocks at crash "+routeName);
    check(smmMuseumFinishDeposit(state,id,it,2,true,0,2,5,3) && smmCraftRead(state) &&
        smmMuseumBookDeposit(state,id,it,2) && smmCraftFixturePrefs[key]=="3" &&
        smmCraftFixturePrefs[smmCraftHoldKey(it)]=="3" && smmCraftFixturePrefs[history]==it.to_int()+":2;","idempotent hold and history "+routeName);
    check(!smmCraftBlocked(state) && state["candidate"]==origin && smmCraftReplay(state,true),"startup has no synthetic checkpoint "+routeName);
 }
 smmCraftFileOverride=""; clear(smmCraftFixturePrefs);
}

void main() {
 testCraftTransfers();
 string spendSource=file_to_buffer("scripts/smmSpend.ash").to_string();
 int startPortfolio=spendSource.index_of("void smmSpendPortfolio()");
 string bodyPortfolio=spendSource.substring(startPortfolio);
 check(bodyPortfolio.index_of("call boolean smmSpendCraftDiscoverHook")>=0 && bodyPortfolio.index_of("call boolean smmSpendCraftDiscoverHook")<bodyPortfolio.index_of("!it.tradeable"),"discover crafts before tradeability and budget filters");
 check(bodyPortfolio.index_of("if (choice.craft)")>=0 && bodyPortfolio.index_of("if (choice.craft)")<bodyPortfolio.index_of("choice.limit<=0"),"dispatch zero-cash before buy limits");
 check(bodyPortfolio.contains_text("smmPortfolioPlan(offers,smmSpendCollectionBudget(),craftCtx)") && bodyPortfolio.contains_text("smmPortfolioPlan(offers,smmSpendCollectionBudget())"),"daily and standalone paths");
 SmmSpendGap [int] candidates;
 candidates[0] = gap($item[seal tooth], 10, 10, 100, true);
 candidates[1] = gap($item[helmet turtle], 2, 4000, 10, true);
 candidates[2] = gap($item[spices], 1, 1, 1, false);
 candidates[3] = gap($item[meat paste], 1, 0, 0, true);
 candidates[4] = gap($item[meat stack], 2000000000, 4000000000000, 2000, true);
 SmmSpendGap [int] discovery = smmSpendRankOrder(candidates, false);
 check(count(discovery) == 5 && discovery[0].it == $item[meat paste], "absent historical price does not discard a rank gap");
 check(discovery[1].it == $item[seal tooth] && discovery[2].it == $item[helmet turtle], "historical prices only seed discovery");
 check(discovery[4].it == $item[spices], "even a huge top-ten estimate stays in its priority tier");
 SmmSpendGap [int] quoted = smmSpendRankOrder(candidates, true);
 check(count(quoted) == 4, "unverified zero-price gap cannot authorize a purchase");
 check(quoted[0].it == $item[helmet turtle] && quoted[0].estimate == 20, "verified total cost reverses stale historical order");
 check(quoted[1].it == $item[seal tooth] && quoted[1].estimate == 1000, "quantity multiplies the verified per-copy ceiling");
 check(quoted[2].it == $item[meat stack] && quoted[3].it == $item[spices], "rank tiers do not rely on a fixed numeric offset");
 check(candidates[1].estimate == 4000, "quote ordering leaves discovery evidence intact");
 check(smmSpendRankAffordable(quoted[0], 20), "exact whole-gap budget is allowed");
 check(!smmSpendRankAffordable(quoted[0], 19), "one Meat short cannot authorize a partial gap");
 check(smmSpendRankAffordable(quoted[0], 70), "high historical estimate does not exclude an affordable current quote");
 check(!smmSpendRankAffordable(quoted[0], -1), "negative allowance buys nothing");
 check(!smmSpendRankAffordable(candidates[3], 1000), "unknown ceiling is never affordable");
 SmmSpendGap empty = gap($item[seal tooth], 0, 0, 1, true);
 check(!smmSpendRankAffordable(empty, 1000), "a closed gap is not a purchase");
 int remaining = 70;
 int completed;
 foreach i, g in quoted if (smmSpendRankAffordable(g, remaining)) { remaining -= g.quantity * g.limit; completed += 1; }
 check(completed == 2 && remaining == 49, "quoted order can complete the affordable top-ten gap before a first-place gap");
 SmmSpendGap later = gap($item[seal tooth], 2, 1, 30, true);
 check(smmSpendRankAffordable(later, 70) && !smmSpendRankAffordable(later, 50), "budget changes require whole-gap revalidation before buying");
 SmmSpendGap [int] scan = smmSpendRankScan(discovery, discovery[1].it.to_int());
 check(count(scan) == 5 && scan[0].it == discovery[2].it && scan[4].it == discovery[1].it, "bounded discovery resumes after its last examined item and wraps");
 boolean [item] seen;
 foreach i, g in scan seen[g.it] = true;
 check(count(seen) == 5, "rotation loses or duplicates no candidate");
 scan = smmSpendRankScan(discovery, discovery[4].it.to_int());
 check(scan[0].it == discovery[0].it, "last-item cursor wraps to the first candidate");
 scan = smmSpendRankScan(discovery, 99999999);
 check(scan[0].it == discovery[0].it, "removed cursor item restarts discovery safely");
 clear(candidates);
 quoted = smmSpendRankOrder(candidates, true);
 scan = smmSpendRankScan(candidates, 1);
 check(count(quoted) == 0 && count(scan) == 0, "empty candidate sets remain empty");
 SmmPortfolioOffer [int] offers;
 SmmPortfolioOffer sale;
 sale.it=$item[seal tooth]; sale.quantity=10; sale.limit=10; sale.discount=0.5; sale.toTen=true;
 offers[0]=sale;
 SmmPortfolioOffer better;
 better.it=$item[helmet turtle]; better.quantity=2; better.limit=20; better.discount=0.8; better.toTen=true;
 offers[1]=better;
 SmmPortfolioOffer sell;
 sell.it=$item[spices]; sell.sell=true; sell.quantity=100; sell.limit=1000;
 offers[2]=sell;
 SmmPortfolioOffer [int] plan=smmPortfolioPlan(offers,50);
 check(count(plan)==3 && plan[0].sell && plan[1].it==better.it && plan[2].quantity==1,"sale discounts compete across items within one budget");
 check(sale.quantity==10 && better.quantity==2,"allocation does not mutate quote evidence");
 plan=smmPortfolioPlan(offers,0);
 check(count(plan)==1 && plan[0].sell,"unsold listings never fund purchases");
 sale.whole=true; sale.discount=0; better.whole=true; better.discount=0;
 plan=smmPortfolioPlan(offers,99);
 check(count(plan)==2 && plan[1].it==better.it,"whole gaps use verified total cost and do not allocate partial gaps");
 check(smmPortfolioSurplus(20,2,3,10,18,25,true)==3,"surplus preserves first-place and operating stock");
 check(smmPortfolioSurplus(20,2,3,10,18,1,false)==0,"unknown rank cannot authorize liquidation");
 check(smmPortfolioSurplus(20,2,19,100,18,25,true)==0,"earmarked holdings remain protected");
 check(smmPortfolioSurplus(20,2,3,100,18,25,true)==15,"surplus is bounded by available inventory");
 // #425: buy-map stock is not listed as surplus and bought back the next run.
 check(smmSpendBuyMapKeep($item[hacked gibson])==100 && smmSpendBuyMapKeep($item[drum machine])==200 && smmSpendBuyMapKeep($item[seal tooth])==0 && smmSpendBuyMapKeep($item[none])==0,
  "the buy map's keep quantity is known for the items Pass 1 buys and zero for the rest");
 check(smmSpendBuyMapRowBuys(true,true,1000,100) && !smmSpendBuyMapRowBuys(false,true,1000,100) && !smmSpendBuyMapRowBuys(true,false,1000,100)
  && !smmSpendBuyMapRowBuys(true,true,0,100) && !smmSpendBuyMapRowBuys(true,true,1000,0), "only a tradeable item with a worth and a quantity is a buy-map row");
 check(smmSpendBuyMapWanted(100,5,0)==95 && smmSpendBuyMapWanted(100,120,0)==0, "Pass 1 buys the shortfall against copies on hand");
 check(smmSpendBuyMapWanted(100,5,95)==0 && smmSpendBuyMapWanted(100,5,300)==0 && smmSpendBuyMapWanted(100,5,40)==55 && smmSpendBuyMapWanted(100,-3,-4)==100,
  "copies listed in our own shop count as held, so a listed copy is not bought again");
 check(smmSpendSaleKeepFrom(1,100)==100 && smmSpendSaleKeepFrom(26,10)==26 && smmSpendSaleKeepFrom(-1,-1)==0, "the surplus listing keeps the larger of the operating keep and the buy-map quantity");
 check(smmSpendSaleKeep($item[hacked gibson])>=100 && smmSpendSaleKeep($item[seal tooth])==smmMuseumKeep($item[seal tooth]), "a buy-map item keeps its buy-map quantity out of the surplus listing; other items keep their operating keep");
 check(smmPortfolioSurplus(100,1,0,300,99,300,true)==99 && smmPortfolioSurplus(100,smmSpendSaleKeepFrom(1,100),0,300,99,300,true)==0,
  "at first place the 100 copies Pass 1 keeps are not listed (the operating keep alone listed 99)");
 check(smmPortfolioSurplus(140,smmSpendSaleKeepFrom(1,100),0,300,smmSpendSaleStockFrom(139,1,100),300,true)==40, "copies above the buy-map quantity are still surplus");
 check(smmSpendSaleStockFrom(139,1,100)==40 && smmSpendSaleStockFrom(139,26,10)==139 && smmSpendSaleStockFrom(50,1,100)==0, "buy-map copies above the operating keep leave the Museum stock");
 check(smmPortfolioSurplus(140,100,0,250,smmSpendSaleStockFrom(139,1,100),300,true)==0,
  "short of first place, copies held for the buy map do not also count toward the Display Case (owned 390 < first 300 + keep 100)");
 check(smmPortfolioSurplus(160,100,0,250,smmSpendSaleStockFrom(159,1,100),300,true)==10, "only copies beyond both first place and the buy-map keep are listed");
 // Mall price-summary pre-check (whole-gap partial-fill guard, KoLmafia r29462 `searchmall` format)
 string mallOut = "Searching for \"seal tooth\"...\n"
  + "Search results:\n"
  + "  4 @ 400 meat\n"
  + "  5 @ 450 meat\n"
  + "  20 @ 600 meat\n"
  + "Requests complete.\n";
 SmmMallSupply partial = smmSpendParseMallSupply($item[seal tooth], 10, 500, mallOut);
 check(partial.known && partial.complete && partial.listings == 3, "exact KoLmafia searchmall summary rows are parsed and marked complete");
 check(partial.available == 9 && partial.totalCost == 4 * 400 + 5 * 450, "summary rows sum supply under ceiling and price cheapest-first");
 check(smmSpendWholeGapBlocked(partial, 10), "confirmed insufficient supply under ceiling blocks partial whole-gap buy");
 check(!smmSpendWholeGapBlocked(partial, 9), "exact available supply allows whole-gap buy");
 SmmMallSupply capped = smmSpendParseMallSupply($item[seal tooth], 6, 500, mallOut);
 check(capped.available == 9 && capped.totalCost == 4 * 400 + 2 * 450, "totalCost prices only the wanted copies from cheapest tiers");
 SmmMallSupply overpriced = smmSpendParseMallSupply($item[seal tooth], 1, 350, mallOut);
 check(overpriced.known && overpriced.complete && overpriced.available == 0 && smmSpendWholeGapBlocked(overpriced, 1), "tiers only above ceiling mark search known and complete with zero supply");
 SmmMallSupply highPrice = smmSpendParseMallSupply($item[seal tooth], 2, 4995000000, "  1 @ 4,995,000,000 meat\n");
 check(highPrice.known && highPrice.complete && highPrice.available == 1 && highPrice.totalCost == 4995000000 && smmSpendWholeGapBlocked(highPrice, 2), "comma-formatted large prices parse accurately and block short supply");
 SmmMallSupply npcStock = smmSpendParseMallSupply($item[seal tooth], 25, 500, "  5 @ 100 meat\n  16,777,215 @ 200 meat\n");
 check(npcStock.known && npcStock.available == 16777220 && npcStock.totalCost == 5 * 100 + 20 * 200 && !smmSpendWholeGapBlocked(npcStock, 25), "NPC MAX_QUANTITY summary fills remaining gap without blocking");
 SmmMallSupply maybeTruncated = smmSpendParseMallSupply($item[seal tooth], 150, 500, "  100 @ 400 meat\n", 100);
 check(maybeTruncated.known && !maybeTruncated.complete && maybeTruncated.available == 100 && smmSpendWholeGapBlocked(maybeTruncated, 150), "a bounded sample that shows too few copies is not marked complete, and the unknown rest buys nothing (#546)");
 SmmMallSupply truncatedPastMax = smmSpendParseMallSupply($item[seal tooth], 150, 500, "  100 @ 400 meat\n  10 @ 600 meat\n", 100);
 check(truncatedPastMax.known && truncatedPastMax.complete && truncatedPastMax.available == 100 && smmSpendWholeGapBlocked(truncatedPastMax, 150), "observing a Mall tier above ceiling on a non-NPC item proves sample exhausted listings under ceiling");
 SmmMallSupply npcAboveCeiling = smmSpendParseMallSupply($item[soda water], 150, 500, "  100 @ 400 meat\n  16,777,215 @ 600 meat\n", 100);
 check(npcAboveCeiling.known && !npcAboveCeiling.complete && npcAboveCeiling.available == 100 && smmSpendWholeGapBlocked(npcAboveCeiling, 150), "injected NPC tier above ceiling does not mark a truncated Mall sample complete; the gap still waits");
 SmmMallSupply npcLimitedAboveCeiling = smmSpendParseMallSupply($item[soda water], 150, 500, "  100 @ 400 meat\n  10 @ 600 meat\n", 100);
 check(npcLimitedAboveCeiling.known && !npcLimitedAboveCeiling.complete && npcLimitedAboveCeiling.available == 100 && smmSpendWholeGapBlocked(npcLimitedAboveCeiling, 150), "above-ceiling tier on an NPC-sold item stays incomplete when total hits sample limit");
 SmmMallSupply maxQtyAboveCeiling = smmSpendParseMallSupply($item[seal tooth], 150, 500, "  100 @ 400 meat\n  16,777,215 @ 600 meat\n", 100);
 check(maxQtyAboveCeiling.known && !maxQtyAboveCeiling.complete && maxQtyAboveCeiling.available == 100 && smmSpendWholeGapBlocked(maxQtyAboveCeiling, 150), "MAX_QUANTITY tier above ceiling does not prove bounded Mall cutoff");
 SmmMallSupply wrongFormat = smmSpendParseMallSupply($item[seal tooth], 5, 500, "seal tooth (4 @ 400): Shop\n");
 check(!wrongFormat.known && !wrongFormat.complete && smmSpendWholeGapBlocked(wrongFormat, 5), "non-summary listing format is not misparsed as searchmall output");
 SmmMallSupply noResults = smmSpendParseMallSupply($item[seal tooth], 5, 500, "Searching for \"seal tooth\"...\n\nRequests complete.\n");
 check(!noResults.known && !noResults.complete && smmSpendWholeGapBlocked(noResults, 5), "empty or failed search stays unknown rather than inventing zero supply");
 SmmMallSupply offline = smmSpendCheckMallSupply($item[seal tooth], 5, 500);
 check(!offline.known && !offline.complete && offline.listings == 0, "logged-out supply check returns unknown without querying");
 if (failures == 0) print("PASS smmDailyMuseumOrderTest: " + checks + " checks");
 else print("FAILED smmDailyMuseumOrderTest: " + failures + " of " + checks);
}
