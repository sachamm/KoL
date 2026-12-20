import <smmDailyBuyGuard.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL guarded buy observation: " + why); } }
void offer(int quantity, int requested, float average, int budget, int wantQty, int wantLimit) {
 SmmGuardOffer got = smmGuardOfferFor(quantity, requested, average, budget);
 checks += 1;
 if (got.quantity != wantQty || got.limit != wantLimit) {
  failures += 1;
  print("FAIL guarded offer " + quantity + "/" + requested + "/" + average + "/" + budget);
 }
}
void main() {
 check(smmSpendAcquisitionEpoch()==smmDEpoch(),"the cooperative buyer uses the engine's character-specific epoch rather than the shorter resource epoch");
 check(smmSpendLibraryBuy(1,$item[seal tooth],100)==0,"a logged-out or inactive policy cannot authorize a native purchase");
 check(!smmSpendLibraryCast($skill[Cannelloni Cocoon]),"a logged-out interpreter cannot authorize a cast or its implicit recovery");
 check(!smmSpendCastNeedsMP(0) && smmSpendCastNeedsMP(50),"zero-MP skills never require MP recovery or held MP while positive-MP skills do");
 // The price cap is the average plus 10% (Sacha, 2026-11-30): 100.9 caps at 110.
 offer(10, 0, 100.9, 1000, 9, 110);
 offer(10, 200, 100.9, 1000, 9, 110);
 offer(10, 80, 100.9, 1000, 10, 80);
 offer(10, 100, 100.9, 250, 2, 100);
 offer(10, 100, 100.9, 99, 0, 100);
 offer(10, 100, 100.9, -1, 0, 100);
 offer(10, 100, 0, 1000, 0, 0);
 offer(10, 100, -2, 1000, 0, 0);
 offer(10, 100, 0.9, 1000, 0, 0);
 offer(0, 100, 100, 1000, 0, 100);
 offer(-1, 100, 100, 1000, 0, 100);
 offer(1, -1, 100, 1000, 1, 110);
 item it = $item[seal tooth];
 clear(smmGuardDeniedBuys);
 check(smmGuardMayTryBuy(it, 100), "a new worker can assess its first offer");
 smmGuardBuyObserved(it, 0, 100);
 check(!smmGuardMayTryBuy(it, 100) && !smmGuardMayTryBuy(it, 50), "a confirmed no-fill excludes the same or lower ceiling");
 check(smmGuardMayTryBuy(it, 101), "a different higher guarded ceiling can be assessed");
 check(smmGuardMayTryBuy($item[seal-clubbing club], 100), "a denial is item-specific");
 smmGuardBuyObserved(it, 0, 200);
 check(!smmGuardMayTryBuy(it, 150) && smmGuardMayTryBuy(it, 201), "the strongest observed denied ceiling is retained");
 smmGuardBuyObserved(it, 1, 150);
 check(smmGuardMayTryBuy(it, 100), "a real later fill replaces stale denial evidence");
 smmGuardBuyObserved(it, 0, 0);
 check(!(smmGuardDeniedBuys contains it) && !smmGuardMayTryBuy(it, 0), "no positive proposal is invented from a zero ceiling");
 smmGuardBuyObserved(it, 0, 200); clear(smmGuardDeniedBuys);
 check(smmGuardMayTryBuy(it, 100), "worker-local reset leaves game counters out of this state");
 // The Dinsey ticket's access tolerance (smm.daily.accessTolerancePercent)
 item dinseyTicket = $item[one-day ticket to Dinseylandfill];
 smmDTestMode = true;
 check(smmGuardBarfHold(false, 0, smmDCeilingAverage(dinseyTicket, 152142.0), 153000, 1000000) == "", "the 10% price cap lets the 2026-11-27 ticket through");
 check(smmGuardBarfHold(false, 0, smmDCeilingAverage(dinseyTicket, 152142.0), 167357, 1000000) != "", "and holds one Meat over the average plus 10%");
 smmDTestProps["smm.daily.accessTolerancePercent"] = "2";
 check(smmGuardBarfHold(false, 0, smmDCeilingAverage(dinseyTicket, 152142.0), 170703, 1000000) == "", "a 2 percent tolerance raises the ceiling further");
 check(smmGuardBarfHold(false, 0, smmDCeilingAverage(dinseyTicket, 152142.0), 170704, 1000000) != "", "and still holds one Meat over the raised ceiling");
 check(smmGuardBarfHold(false, 0, smmDCeilingAverage(dinseyTicket, 152142.0), 153000, 150000) != "", "the shared allowance still has to cover it");
 remove smmDTestProps["smm.daily.accessTolerancePercent"];
 // Copies bought for garbo to consume are not Museum stock (the 2026-11-30 ticket).
 clear(smmGuardReserveBeforeBuy);
 check(smmGuardReserve(dinseyTicket, 1) == 1, "without a guarded buy the Museum reserve stands");
 smmGuardReserveBeforeBuy[dinseyTicket] = 0;
 check(smmGuardReserve(dinseyTicket, 1) == 0, "a ticket bought from no reserved stock may be used");
 smmGuardReserveBeforeBuy[dinseyTicket] = 2;
 check(smmGuardReserve(dinseyTicket, 3) == 2 && smmGuardReserve(dinseyTicket, 1) == 1, "the reserve is frozen at its pre-buy size and never raised");
 clear(smmGuardReserveBeforeBuy);
 // Pre-purchase policy boundaries: direct buy, purchase URL, delegated adapters, craft fees, owned HP recovery.
 check(smmDailyGuardedBuyQuantity(5, 1000, 1000.0, 10000, false) == 5, "direct buy allows full quantity within cap and budget");
 check(smmDailyGuardedBuyQuantity(5, 2000, 1000.0, 2500, false) == 2, "direct buy caps unit price at average+10% (1100) and sizes to shared budget");
 check(smmDailyGuardedBuyQuantity(5, 1000, 1000.0, 999, false) == 0, "direct buy refuses when shared budget cannot cover one copy");
 check(smmDailyGuardedBuyQuantity(5, 1000, 1000.0, 10000, true) == 0, "direct buy refuses under a no-buy task fence");
 check(smmDailyGuardedBuyQuantity(5, 1000, 0.0, 10000, false) == 0, "direct buy refuses without a verified average");
 check(smmDailyGuardedBuyQuantity(0, 1000, 1000.0, 10000, false) == 0, "direct buy refuses nonpositive quantity");
 check(smmDailyPurchaseUrlAllowed(5000, 0, false, true, 5000), "purchase URL allows fixed fee when unowned, unfenced and funded");
 check(!smmDailyPurchaseUrlAllowed(5000, 1, false, true, 50000), "purchase URL skips when item is already owned");
 check(!smmDailyPurchaseUrlAllowed(5000, 0, true, true, 50000), "purchase URL refuses under a no-buy task fence");
 check(!smmDailyPurchaseUrlAllowed(5000, 0, false, true, 4999), "purchase URL refuses when active daily ledger cannot cover fee");
 check(smmDailyPurchaseUrlAllowed(5000, 0, false, false, 0), "standalone purchase URL without active ledger remains allowed when unfenced");
 check(!smmDailyPurchaseUrlAllowed(-1, 0, false, false, 0), "purchase URL refuses negative fee");
 check(smmDailyAttachAdapters(123, "20261211:1:123", "20261211:1:123", "", ""), "delegated interpreter attaches adapters during an active daily run");
 check(smmDailyAttachAdapters(123, "20261211:1:123", "", "true|true|true|20000|", ""), "delegated interpreter attaches adapters under an active buy fence");
 check(smmDailyAttachAdapters(123, "20261211:1:123", "20261211:1:123", "true|true|true|20000|", "20261211:1:123"), "active buy fence takes precedence over stale garboUnguarded marker");
 check(!smmDailyAttachAdapters(123, "20261211:1:123", "20261211:1:123", "", "20261211:1:123"), "unguarded plain garbo keeps cooperative adapters detached");
 check(!smmDailyAttachAdapters(0, "20261211:1:0", "20261211:1:0", "", ""), "logged-out interpreter never attaches adapters");
 check(!smmDailyAttachAdapters(123, "20261211:1:123", "", "", ""), "standalone manual script without active day or fence leaves adapters detached");
 check(smmDailyOwnedCraftAllowed("Cooking", 2, 0, 0, 0, false, 0, false, 0, 0), "fee-free cooking is allowed");
 check(!smmDailyOwnedCraftAllowed("Cooking", 2, 1, 0, 0, false, 0, false, 0, 0), "paid-turn crafting is refused");
 check(!smmDailyOwnedCraftAllowed("Meatsmithing", 1, 0, 0, 0, false, 0, false, 0, 0), "unmodeled fee craft method is refused");
 check(smmDailyOwnedCraftAllowed("Sausage Grinder", 2, 0, 0, 0, false, 0, false, 0, 0), "fully pre-funded zero-fee sausage grinding is allowed");
 check(smmDailyOwnedCraftAllowed("Sausage Grinder", 2, 0, 0, 0, false, 0, true, 0, 0), "fully pre-funded zero-fee sausage grinding stays allowed under a no-buy fence");
 check(smmDailyOwnedCraftAllowed("Sausage Grinder", 2, 0, 0, 0, false, 0, false, 333, 500), "modeled Meat craft fee allowed when unfenced and funded");
 check(!smmDailyOwnedCraftAllowed("Sausage Grinder", 2, 0, 0, 0, false, 0, true, 333, 500), "modeled Meat craft fee refused under a no-buy fence");
 check(!smmDailyOwnedCraftAllowed("Sausage Grinder", 2, 0, 0, 0, false, 0, false, 333, 332), "modeled Meat craft fee refused when budget is short");
 check(smmSpendGuardedBuy(1, $item[seal tooth], 100, "fixture") == 0, "logged-out smmSpendGuardedBuy refuses before native buy");
 // PR 1a: behavioral tests of smmSpendGuardedBuy() dry-run guard and requested<=0 semantics.
 check(smmDailyGuardedBuyQuantity(1, 0, 1000.0, 5000, false) == 1 && smmGuardOfferFor(1, 0, 1000.0, 5000).limit == 1100,
  "existing requested <= 0 shop caller semantics preserve verified price cap (1100)");
 item testIt = $item[seal tooth];
 smmSpendAverages[testIt] = 1000.0;
 smmSpendTestMode = true;
 smmSpendTestDirectBuyCalls = 0;
 smmSpendTestDryRun = true;
 check(smmSpendGuardedBuy(1, testIt, 1000, "dry-run fixture") == 0 && smmSpendTestDirectBuyCalls == 0,
  "smmSpendGuardedBuy blocks native buy() under smmSpendDryRun() when !smmSpendStarted()");
 smmSpendTestDryRun = false;
 check(smmSpendGuardedBuy(1, testIt, 0, "shop-caller requested<=0 fixture") == 1 && smmSpendTestDirectBuyCalls == 1,
  "smmSpendGuardedBuy executes when unfenced and not dry-run, preserving requested <= 0 cap semantics");
 smmSpendTestMode = false;
 remove smmSpendAverages[testIt];
 check(!smmSpendRestoreOwnedHP(10), "logged-out smmSpendRestoreOwnedHP refuses without native recovery");
 if (failures == 0) print("PASS smmDailyBuyGuardTest: " + checks + " checks");
 else print("FAILED smmDailyBuyGuardTest: " + failures + " of " + checks);
}
