import <smmDailyTasks.ash>
int checks; int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL outcomes: " + why); } }
void manualBooking() {
 int oldOffset=smmSpendLogOffset; int oldPurchases=smmSpendLogPurchases;
 boolean oldVerified=smmSpendOperatingVerified;
 try {
  smmSpendOperatingTestMode=true; smmSpendOperatingTestPlayer=123; smmSpendOperatingTestHasLog=true;
  clear(smmSpendOperatingTestProperties);
  smmSpendOperatingTestProperties[kSmmSpendStartKey]="1000";
  smmSpendOperatingTestProperties[kSmmSpendSpentKey]="20";
  smmSpendOperatingTestProperties[kSmmSpendOperatingKey]="0";
  smmSpendOperatingTestProperties[kSmmSpendLogAdjustmentKey]="0";
  smmSpendOperatingTestProperties["_smm.diet.bought"]="30";
  smmSpendOperatingTestProperties["smm.daily.active"]="";
  smmSpendLogOffset=0; smmSpendLogPurchases=0;
  smmSpendOperatingTestLog="buy 2 seal tooth for 100 each from shop #42 on 20261127\n";
  smmSpendRefreshOperating();
  check(smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int()==150 && smmSpendOperatingVerified,"standalone manual context books other purchases after own/diet charges");
  smmSpendRefreshOperating();
  check(smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int()==150,"unchanged log cannot charge the purchases twice");
  smmSpendOperatingTestLog+="buy 1 spices for 50 each from shop #43 on 20261127\n";
  smmSpendRefreshOperating();
  check(smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int()==200,"later manual purchases reduce the next standalone allowance");
  check(smmSpendAllowance(1000,20,smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int(),30,0.5)==250,"updated operating spend enters the actual shared-cap arithmetic");
  smmSpendOperatingTestLog=""; smmSpendRefreshOperating();
  check(smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int()==200,"truncated log cannot release already booked commitments");
  smmSpendOperatingTestPlayer=0; smmSpendOperatingTestLog="buy 9 spices for 100 each from shop #43 on 20261127\n";
  smmSpendRefreshOperating();
  check(smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int()==200 && !smmSpendOperatingVerified,"logged-out context cannot book or authorize allowance");
  smmSpendOperatingTestPlayer=123; smmSpendOperatingTestProperties[kSmmSpendStartKey]=""; smmSpendRefreshOperating();
  check(smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int()==200 && !smmSpendOperatingVerified,"missing opening ledger cannot authorize allowance");
  smmSpendOperatingTestProperties[kSmmSpendStartKey]="1000"; smmSpendOperatingTestHasLog=false; smmSpendRefreshOperating();
  check(smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int()==200 && !smmSpendOperatingVerified,"missing session log preserves commitments but withholds allowance");
 } finally {
  clear(smmSpendOperatingTestProperties);
  smmSpendOperatingTestMode=false; smmSpendOperatingTestPlayer=0; smmSpendOperatingTestHasLog=true; smmSpendOperatingTestLog="";
  smmSpendLogOffset=oldOffset; smmSpendLogPurchases=oldPurchases; smmSpendOperatingVerified=oldVerified;
 }
}
string gnOutcomeNewFailure;
boolean gnOutcomeSawCleared;
int gnOutcomeCalls;
void gnOutcomeGoodNightFixture(boolean legacyClose) {
 gnOutcomeCalls += 1;
 gnOutcomeSawCleared = forcedNcFailure == "";
 boolean unused = smmGoodNightRecordDress(true);
 if (gnOutcomeNewFailure != "") forcedNcFailure = gnOutcomeNewFailure;
}
void gnOutcomeBeforeOverdrunkFixture() {
 gnOutcomeCalls += 1;
 gnOutcomeSawCleared = forcedNcFailure == "";
 if (gnOutcomeNewFailure != "") forcedNcFailure = gnOutcomeNewFailure;
}
void gnOutcomeForcedNcFixture() {
 gnOutcomeCalls += 1;
 gnOutcomeSawCleared = forcedNcFailure == "";
 if (gnOutcomeNewFailure != "") forcedNcFailure = gnOutcomeNewFailure;
}
void gnOutcomeGoodNightTask() { smmDLGoodNight(false); }
void forcedNcBoundaryTests() {
 string stale = "spikolodon spikes was not confirmed (counter 4 -> 4, expected +1); inspect any pending force before retrying";
 try {
  smmDTestMode = true;
  clear(smmDTestProps); clear(smmDJournal);
  smmDJournalLoaded = true; smmDJournalOverride = "smm-test-outcomes-forcednc.txt";
  smmDSet("smm.daily.active", smmDEpoch()); smmDSet("smm.daily.runner", "true");
  smmDLTestGoodNightAction = "gnOutcomeGoodNightFixture";
  smmDLTestBeforeOverdrunkAction = "gnOutcomeBeforeOverdrunkFixture";
  smmDLTestForcedNcAction = "gnOutcomeForcedNcFixture";

  // Stale forcedNcFailure left by nightcap.before must not leak into goodnight (#818).
  forcedNcFailure = stale; smmDTaskProblem = ""; gnOutcomeNewFailure = ""; gnOutcomeCalls = 0; gnOutcomeSawCleared = false;
  SmmDTask gn = smmDNewTask("goodnight", 6, "synthetic goodnight");
  gn.do_fn = "gnOutcomeGoodNightTask"; gn.mode_plan = "on"; gn.critical = true;
  smmDRunTask(gn);
  check(gnOutcomeCalls == 1 && gnOutcomeSawCleared && forcedNcFailure == "", "smmDLGoodNight clears stale forcedNcFailure before running good_night");
  check(smmDGet(kSmmGoodNightDressedKey) == "true" && smmDGet("_smm.daily.done.goodnight") == smmDEpoch() && smmDGet("_smm.daily.error.goodnight") == "",
   "goodnight finishes cleanly and records rollover dressup despite earlier stale forcedNcFailure");

  // A new forcedNcFailure set during good_night is still captured as goodnight's problem.
  clear(smmDTestProps); clear(smmDJournal);
  smmDSet("smm.daily.active", smmDEpoch()); smmDSet("smm.daily.runner", "true");
  forcedNcFailure = stale; smmDTaskProblem = ""; gnOutcomeNewFailure = "fresh goodnight forced-NC error"; gnOutcomeCalls = 0; gnOutcomeSawCleared = false;
  smmDLGoodNight(false);
  check(gnOutcomeCalls == 1 && gnOutcomeSawCleared && smmDTaskProblem == "fresh goodnight forced-NC error",
   "smmDLGoodNight still captures a new forcedNcFailure raised inside good_night");

  // smmDLBeforeOverdrunk clears stale forcedNcFailure before invoking beforeOverdrunkGoodNight.
  forcedNcFailure = stale; smmDTaskProblem = ""; gnOutcomeNewFailure = ""; gnOutcomeCalls = 0; gnOutcomeSawCleared = false;
  smmDLBeforeOverdrunk();
  check(gnOutcomeCalls == 1 && gnOutcomeSawCleared && forcedNcFailure == "" && smmDTaskProblem == "",
   "smmDLBeforeOverdrunk clears stale forcedNcFailure and does not inherit it");
  forcedNcFailure = stale; smmDTaskProblem = ""; gnOutcomeNewFailure = "fresh nightcap.before failure"; gnOutcomeCalls = 0; gnOutcomeSawCleared = false;
  smmDLBeforeOverdrunk();
  check(gnOutcomeCalls == 1 && gnOutcomeSawCleared && smmDTaskProblem == "fresh nightcap.before failure",
   "smmDLBeforeOverdrunk still captures a new forcedNcFailure");

  // smmDLForcedNoncombats clears stale forcedNcFailure before invoking grindRufusAndTheShadowRiftsForFree.
  forcedNcFailure = stale; smmDTaskProblem = ""; gnOutcomeNewFailure = ""; gnOutcomeCalls = 0; gnOutcomeSawCleared = false;
  smmDLForcedNoncombats();
  check(gnOutcomeCalls == 1 && gnOutcomeSawCleared && forcedNcFailure == "" && smmDTaskProblem == "",
   "smmDLForcedNoncombats clears stale forcedNcFailure and does not inherit it");
  forcedNcFailure = stale; smmDTaskProblem = ""; gnOutcomeNewFailure = "fresh forced.nc failure"; gnOutcomeCalls = 0; gnOutcomeSawCleared = false;
  smmDLForcedNoncombats();
  check(gnOutcomeCalls == 1 && gnOutcomeSawCleared && smmDTaskProblem == "fresh forced.nc failure",
   "smmDLForcedNoncombats still captures a new forcedNcFailure");
 } finally {
  smmDLTestGoodNightAction = "";
  smmDLTestBeforeOverdrunkAction = "";
  smmDLTestForcedNcAction = "";
  forcedNcFailure = "";
  smmDTaskProblem = "";
  smmDTestMode = false;
  clear(smmDTestProps); clear(smmDJournal);
 }
}
void main() {
 manualBooking();
 forcedNcBoundaryTests();
 check(smmDailyVerifiedRank(true,100,100,25,25,1)==1,"fresh matching first place");
 check(smmDailyVerifiedRank(true,101,100,25,25,10)==10,"fresh matching top ten");
 check(smmDailyVerifiedRank(false,101,100,25,25,1)==0,"failed refresh cannot use old row");
 check(smmDailyVerifiedRank(true,99,100,25,25,1)==0,"old timestamp cannot verify current place");
 check(smmDailyVerifiedRank(true,101,100,25,24,1)==0,"fresh page with delayed case count is unverified");
 check(smmDailyVerifiedRank(true,101,100,25,25,0)==0,"absent player row is unverified");
 check(smmDailyVerifiedRank(true,101,100,0,0,1)==0,"empty case does not establish a place");
 check(smmDailyCraftMethod("Cooking",3,0,0),"ordinary cooking needs no paid turn");
 check(smmDailyCraftMethod("Mixing",3,0,0),"ordinary mixing needs no paid turn");
 check(smmDailyCraftMethod("Cooking (fancy)",2,2,0),"free cooking covers the requested batch");
 check(!smmDailyCraftMethod("Cooking (fancy)",3,2,100),"mixes cannot fund cooking");
 check(smmDailyCraftMethod("Mixing (fancy)",2,0,2),"free mixing covers the requested batch");
 check(!smmDailyCraftMethod("Mixing (fancy)",3,100,2),"cooks cannot fund mixing");
 check(!smmDailyCraftMethod("Coin Master purchase",1,100,100),"unpriced currency conversion held");
 check(!smmDailyCraftMethod("Meatpasting",1,100,100),"unmodeled paste fee held");
 check(!smmDailyCraftMethod("Cooking, unknown requirement",1,100,100),"changed method metadata held");
 check(!smmDailyCraftMethod("Cooking",0,100,100),"invalid batch held");
 item worthless=$item[worthless trinket];
 check(!worthless.tradeable && dailyGrindItemValueFrom(false,999999999999,999999999999,autosell_price(worthless))==autosell_price(worthless),"untradeable sentinel cannot become proceeds");
 check(smmDailyLiquidValue(5,1000,2,999999999999,0)==0,"saturated backlog has no nominal quote premium");
 check(smmDailySourceUnavailable(false,0,10),"absent source needs no preparation");
 check(smmDailySourceUnavailable(true,10,10),"exhausted spinner needs no preparation");
 check(smmDailySourceUnavailable(true,11,10),"over-limit spinner cannot become available");
 check(!smmDailySourceUnavailable(true,9,10),"remaining spinner minute can still fund a historical fight");
 check(smmDailySourceUnavailable(true,3,3),"exhausted locket needs no preparation");
 check(!smmDailySourceUnavailable(true,2,3),"remaining locket charge retains preparation");
 check(!smmDailySourceUnavailable(true,0,0),"unknown limit is not claimed exhausted");
 check(!smmDailySourceUnavailable(true,-1,10),"negative counter is not claimed exhausted");
 check(smmDailyDaycareBudget(0,0,20)==0,"unpriced paid Daycare investment is opt-in");
 check(smmDailyDaycareBudget(-1,0,20)==0,"negative Daycare allocation cannot spend turns");
 check(smmDailyDaycareBudget(100,0,20)==3,"explicit Daycare investment retains the original three-turn ceiling");
 check(smmDailyDaycareBudget(3,2,20)==1,"earlier observed paid use reduces the day's remaining allocation");
 check(smmDailyDaycareBudget(3,0,2)==2,"allocation cannot exceed available adventures");
 check(smmDailyDaycareBudget(3,4,20)==0,"already-exceeded allocation cannot authorize another use");
 print((failures==0 ? "PASS" : "FAILED") + " smmDailyOutcomesTest: " + checks + " checks");
}
