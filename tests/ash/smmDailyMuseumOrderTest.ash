import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }
SmmSpendGap gap(item it, int quantity, int estimate, int limit, boolean ten) {
 SmmSpendGap g;
 g.it = it; g.quantity = quantity; g.estimate = estimate; g.limit = limit; g.toTen = ten;
 return g;
}
void main() {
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
 // Mall listing supply pre-check (whole-gap partial-fill guard)
 string mallOut = "Searching for \"seal tooth\"...\n"
  + "Search results:\n"
  + "giant seal tooth (500 @ 100): Wrong Item Shop\n"
  + "seal tooth (1,000 limit 5 @ 450): Limited Shop\n"
  + "seal tooth (4 @ 400): Cheap Shop\n"
  + "seal tooth (20 @ 600): Too Expensive Shop\n"
  + "Requests complete.\n";
 SmmMallSupply partial = smmSpendParseMallSupply($item[seal tooth], 10, 500, mallOut);
 check(partial.known && partial.listings == 3, "exact item listings are parsed and substring names ignored");
 check(partial.available == 9 && partial.totalCost == 4 * 400 + 5 * 450, "daily-limited listings cap supply and sort cheapest-first");
 check(smmSpendWholeGapBlocked(partial, 10), "insufficient supply under ceiling blocks partial whole-gap buy");
 check(!smmSpendWholeGapBlocked(partial, 9), "exact available supply allows whole-gap buy");
 SmmMallSupply capped = smmSpendParseMallSupply($item[seal tooth], 6, 500, mallOut);
 check(capped.available == 9 && capped.totalCost == 4 * 400 + 2 * 450, "totalCost prices only the wanted copies from cheapest stores");
 SmmMallSupply overpriced = smmSpendParseMallSupply($item[seal tooth], 1, 350, mallOut);
 check(overpriced.known && overpriced.available == 0 && smmSpendWholeGapBlocked(overpriced, 1), "listings only above ceiling mark search known with zero supply");
 SmmMallSupply unlimited = smmSpendParseMallSupply($item[seal tooth], 25, 500, "seal tooth (5 @ 100): A\nseal tooth (unlimited @ 200 Meat): NPC\n");
 check(unlimited.known && unlimited.available == 25 && unlimited.totalCost == 5 * 100 + 20 * 200 && !smmSpendWholeGapBlocked(unlimited, 25), "unlimited listing fills remaining gap and accepts Meat suffix");
 SmmMallSupply unknownQty = smmSpendParseMallSupply($item[seal tooth], 5, 500, "seal tooth (unknown @ 100): Mystery\n");
 check(unknownQty.known && unknownQty.available == 0 && smmSpendWholeGapBlocked(unknownQty, 5), "unknown stock is not counted as confirmed supply");
 SmmMallSupply noResults = smmSpendParseMallSupply($item[seal tooth], 5, 500, "Searching for \"seal tooth\"...\n\nRequests complete.\n");
 check(!noResults.known && !smmSpendWholeGapBlocked(noResults, 5), "empty or failed search stays unknown rather than inventing zero supply");
 SmmMallSupply offline = smmSpendCheckMallSupply($item[seal tooth], 5, 500);
 check(!offline.known && offline.listings == 0, "logged-out supply check returns unknown without querying");
 if (failures == 0) print("PASS smmDailyMuseumOrderTest: " + checks + " checks");
 else print("FAILED smmDailyMuseumOrderTest: " + failures + " of " + checks);
}
