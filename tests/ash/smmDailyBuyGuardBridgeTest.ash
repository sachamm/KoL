// The guarded-garbo bridge itself (#466): smmGuardBuy's price cap, shared
// allowance and denial memory, and smmGuardConsume's early answers. Logged out:
// smmGuardTestMode skips the run checks and records buys instead of sending them.
import <smmDailyBuyGuard.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }
void buyIs(int got, int calls, int quantity, int limit, string why) {
 check(got >= 0 && smmGuardTestBuyCalls == calls && (calls == 0 || (smmGuardTestLastQuantity == quantity && smmGuardTestLastLimit == limit)),
  why + ": returned " + got + ", calls " + smmGuardTestBuyCalls + " (want " + calls + "), last " + smmGuardTestLastQuantity + " @ " + smmGuardTestLastLimit
  + " (want " + quantity + " @ " + limit + ")");
}

void main() {
 smmGuardTestMode = true;
 smmDTestMode = true;
 item it = $item[seal tooth];
 smmGuardBeginWorker(); // the run checks are skipped, the worker state is cleared

 // No verified average price: nothing is bought, whatever the allowance.
 smmSpendAverages[it] = 0;
 smmGuardTestBudget = 1000000; smmGuardTestFill = 99;
 check(smmGuardBuy(10, it, 500) == 0, "an unknown average price buys nothing");
 buyIs(0, 0, 0, 0, "and sends no buy");

 // The cap is the average plus 10%: 100.9 caps at 110 Meat a copy.
 smmSpendAverages[it] = 100.9;
 smmGuardTestBudget = 1000; smmGuardTestFill = 99;
 int got = smmGuardBuy(10, it, 0);
 buyIs(got, 1, 9, 110, "requested 0 means the cap; 1000 Meat allows 9 copies at 110");
 check(got == 9, "a full fill returns the copies bought");
 check(smmGuardReserveBeforeBuy contains it, "the Museum reserve is frozen before the first buy of an item");

 got = smmGuardBuy(10, it, 200);
 buyIs(got, 2, 9, 110, "a requested ceiling above the cap is lowered to the cap");
 got = smmGuardBuy(10, it, 80);
 buyIs(got, 3, 10, 80, "a requested ceiling below the cap is kept, and buys more copies");

 smmGuardTestBudget = 250;
 got = smmGuardBuy(10, it, 100);
 buyIs(got, 4, 2, 100, "the shared allowance limits the count: 250 Meat buys 2 at 100");
 smmGuardTestBudget = 99;
 check(smmGuardBuy(10, it, 100) == 0, "an allowance under one copy buys nothing");
 buyIs(0, 4, 2, 100, "and sends no buy");
 smmGuardTestBudget = -50;
 check(smmGuardBuy(10, it, 100) == 0, "a negative allowance buys nothing");
 buyIs(0, 4, 2, 100, "and sends no buy");
 smmGuardTestBudget = 1000;
 check(smmGuardBuy(0, it, 100) == 0 && smmGuardTestBuyCalls == 4, "a zero quantity sends no buy");

 // A no-fill is remembered for that ceiling; a later partial fill returns what
 // was bought and clears that memory.
 check(!(smmGuardDeniedBuys contains it), "no denial is recorded before a no-fill");
 smmGuardTestFill = 0;
 got = smmGuardBuy(10, it, 100);
 check(got == 0 && smmGuardTestBuyCalls == 5 && smmGuardDeniedBuys[it] == 100, "a no-fill records the denied ceiling");
 check(!smmGuardMayTryBuy(it, 100) && smmGuardMayTryBuy(it, 101), "the same ceiling is not retried; a higher one may be");
 // smmGuardBuy honours that memory (#497): the same or a lower ceiling sends no
 // buy, even if the mall would now fill it.
 smmGuardTestFill = 3;
 check(smmGuardBuy(10, it, 100) == 0, "the denied ceiling is not asked again");
 buyIs(0, 5, 10, 100, "and sends no buy");
 check(smmGuardBuy(10, it, 90) == 0, "a lower ceiling than the denied one is not asked either");
 buyIs(0, 5, 10, 100, "and sends no buy");
 check(smmGuardDeniedBuys[it] == 100, "a held retry leaves the denial memory as it was");
 got = smmGuardBuy(10, it, 105);
 buyIs(got, 6, 9, 105, "a higher ceiling is sent as a partial fill (1,000 Meat of allowance asks for 9 at 105)");
 check(got == 3, "a partial fill returns the copies actually bought");
 check(!(smmGuardDeniedBuys contains it) && smmGuardMayTryBuy(it, 100), "a partial fill clears the item's denial memory");

 // The Dinsey ticket's ceiling takes the access tolerance on the average.
 item ticket = $item[one-day ticket to Dinseylandfill];
 smmSpendAverages[ticket] = 100000;
 smmDTestProps["smm.daily.accessTolerancePercent"] = "5";
 smmGuardTestBudget = 10000000; smmGuardTestFill = 1;
 got = smmGuardBuy(1, ticket, 500000);
 buyIs(got, 7, 1, 115500, "the ticket's cap is (average + 5% tolerance) + 10%");
 remove smmDTestProps["smm.daily.accessTolerancePercent"];

 // smmGuardConsume: nothing to protect, nothing to buy.
 int calls = smmGuardTestBuyCalls;
 check(smmGuardConsume(0, it, false, 100), "a zero quantity consumes freely");
 check(smmGuardConsume(1, $item[none], false, 100), "no item consumes freely");
 check(smmGuardConsume(1, $item[Guzzlr tablet], true, 100), "a use that keeps the item consumes freely");
 smmMuseumTestMode = true; smmMuseumTestDisplay[it] = 0; smmMuseumTestHeld[it] = 0;
 check(smmGuardConsume(3, it, false, 100), "no owned copies means no Museum reserve to protect");
 smmMuseumTestMode = false;
 check(smmGuardTestBuyCalls == calls, "none of those sends a buy");
 check(smmGuardConsumptionQuantity(5, $item[Guzzlr tablet], true) == 1 && smmGuardConsumptionQuantity(5, $item[fortune cookie], true) == 5,
  "a reusable use counts once, an ordinary use counts each copy");

 smmGuardTestMode = false;
 smmDTestMode = false;
 remove smmSpendAverages[it]; remove smmSpendAverages[ticket];
 if (failures == 0) print("PASS smmDailyBuyGuardBridgeTest: " + checks + " checks");
 else print("FAILED smmDailyBuyGuardBridgeTest: " + failures + " of " + checks + " checks", "red");
}
