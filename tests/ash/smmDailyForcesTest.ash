import <smmDailyTasks.ash>
int checks;
int failures;
int launches;
int targets;
int delta;
boolean skillOk;
boolean sawFlag;
string fixtureKey;
string fixturePref;
string declineMode;
string refreshMode;
int rejectedLaunches;
int cureCasts;
boolean cureOk;
boolean cureClears;
int postLaunchBeatenUp;
boolean cureFixture() {
 cureCasts += 1;
 smmDTestHealingState.mp -= smmDTestHealingState.walrusCost;
 if (!cureOk) return false;
 if (cureClears) smmDTestBeatenUp = 0;
 return true;
}
void beatenUpAfterLaunchFixture() {
 launches += 1;
 sawFlag = smmDGet(fixtureKey) == "true";
 smmDSet(fixturePref, smmDGet(fixturePref).to_int() + delta);
 smmDTestBeatenUp = postLaunchBeatenUp;
}
void declineBeatenUpFixture() {
 launches += 1;
 smmAdventureUnavailableReason = "fixture summon declined";
 smmDTestBeatenUp = postLaunchBeatenUp;
}
string declinedAdventureFixture() { smmAdventureUnavailableReason = "fixture summon declined"; return ""; }
void declineFixture() {
 launches += 1;
 if (forcedNcTestCarrier.funcString == "accepted") { smmDSet(fixturePref, smmDGet(fixturePref).to_int() + 1); return; }
 rejectedLaunches += 1;
 smmAdventureUnavailableReason = "fixture summon declined";
 if (declineMode == "claimed") smmDSet(fixtureKey, "false");
 if (declineMode == "encounter") smmDSet("lastEncounter", "new fight");
 if (declineMode == "pending") smmDSet("noncombatForcers", "ski avalanche");
 if (declineMode == "delta") smmDSet(fixturePref, smmDGet(fixturePref).to_int() + delta);
}
boolean refreshFixture() {
 if (refreshMode == "counter") smmDSet(fixturePref, "9");
 if (refreshMode == "encounter") smmDSet("lastEncounter", "changed during refresh");
 if (refreshMode == "pending") smmDSet("noncombatForcers", "ski avalanche");
 return refreshMode != "failed";
}
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }
void launchFixture() {
 launches += 1;
 sawFlag = smmDGet(fixtureKey) == "true";
 smmDSet(fixturePref, smmDGet(fixturePref).to_int() + delta);
}
void pendingFixture() {
 launches += 1;
 smmDSet(fixturePref, smmDGet(fixturePref).to_int() + 1);
 smmDSet("noncombatForcers", "spikolodon|" + smmDGet("noncombatForcers"));
}
boolean fiestaFixture() { launches += 1; smmDSet("_cinchUsed", smmDGet("_cinchUsed").to_int() + delta); return skillOk; }
void fresh() {
 clear(smmDTestProps); clear(smmDJournal);
 smmDJournalLoaded = true; smmDJournalOverride = "smm-test-forced-launch.txt";
 smmDHookBeforeTask = "";
 smmDSet("smm.daily.active", smmDEpoch()); smmDSet("smm.daily.runner", "true");
 fixtureKey = kSpikolodonNextCombatKey; fixturePref = "_spikolodonSpikeUses";
 forcedNcTestLaunch = "launchFixture"; forcedNcTestFiesta = "fiestaFixture";
 forcedNcFailure = ""; launches = 0; targets = 0; sawFlag = false; delta = 1; skillOk = true;
 clear(forcedNcRejectedFree); clear(forcedNcTestFreeData);
 forcedNcTestRefresh = ""; declineMode = ""; refreshMode = ""; rejectedLaunches = 0;
 smmDTestBeatenUp = 0; smmDTestCureBeatenUpAction = "cureFixture";
 smmDTestHealingState.walrus = true; smmDTestHealingState.walrusCost = 10; smmDTestHealingState.mp = 50;
 cureCasts = 0; cureOk = true; cureClears = true; postLaunchBeatenUp = 0;
}
void selectFixture() {
 while (forcedNcFreeCount() > 0) {
  AdventureRecord ar = forcedNcChooseFree();
  if (!forcedNcTryLaunch(fixtureKey, "fixture spike", fixturePref, "free", ar)) {
   if (forcedNcCarrierUnavailable) continue;
   return;
  }
  targets += 1;
  return;
 }
}
void workerFixture() {
 AdventureRecord ar;
 if (!forcedNcTryLaunch(fixtureKey, "fixture spike", fixturePref, "free", ar)) { smmDTaskProblem = forcedNcFailure; return; }
 targets += 1;
}
void main() {
 smmIRMarketTestMode=true;
 float normal=smmSkateboardLoot($monster[swarm of scarab beatles],10000,false,false);
 float duplicated=smmSkateboardLoot($monster[swarm of scarab beatles],10000,true,false);
 check(normal>0 && duplicated>normal && duplicated<=2*normal,"McTwist duplicates item quantities even after ordinary drop chances are capped");
 check(smmSkateboardLoot($monster[swarm of scarab beatles],-1000,false,false)==0,"negative modifiers cannot become a positive unforced loot forecast");
 monster [int] skateTargets; skateTargets[0]=$monster[swarm of scarab beatles];
 check(smmScarabAdventure(skateTargets,100,"",false)=="","the skateboard carrier refuses before any outfit or adventure while logged out");
 smmIRMarketTestMode=false;
 smmDTestMode = true;
 string [int] carriers = { "free", "kill", "paid" };
 foreach i, kind in carriers {
  foreach source in $strings[spike,avalanche] {
   fresh();
   if (source == "avalanche") { fixtureKey = kAvalancheNextCombatKey; fixturePref = "_mcHugeLargeAvalancheUses"; }
   smmDSet(fixturePref, "2");
   AdventureRecord ar;
   check(forcedNcTryLaunch(fixtureKey, source, fixturePref, kind, ar), kind + " " + source + " confirms one actual use");
   check(launches == 1 && sawFlag && smmDGet(fixtureKey) == "false", kind + " owns and clears its consult flag");
   check(smmDGet(fixturePref) == "3" && forcedNcFailure == "", kind + " keeps observed usage and no failure");
  }
 }
 foreach amount in $ints[-1,0,2] {
  fresh(); delta = amount; smmDSet(fixturePref, "2"); AdventureRecord ar;
  check(!forcedNcTryLaunch(fixtureKey, "fixture spike", fixturePref, "free", ar), "unconfirmed or unexpected counter delta " + amount + " stops");
  check(launches == 1 && smmDGet(fixtureKey) == "false" && forcedNcFailure != "", "failure retains observed count and clears flag without another carrier");
 }
 fresh(); delta = 60; smmDSet("_cinchUsed", "40");
 check(forcedNcFiesta() && launches == 1 && smmDGet("_cinchUsed") == "100", "Fiesta needs a confirmed 60 Cinch use");
 foreach amount in $ints[0,59,61] {
  fresh(); delta = amount;
  check(!forcedNcFiesta() && forcedNcFailure != "", "Fiesta rejects unexpected Cinch delta " + amount);
 }
 fresh(); delta = 60; skillOk = false;
 check(!forcedNcFiesta() && forcedNcFailure != "", "false skill result remains unconfirmed even when state changed");
 fresh(); delta = 0;
 SmmDTask t = smmDNewTask("force.fixture", 5, "synthetic launch then target");
 t.do_fn = "workerFixture"; t.mode_plan = "on"; t.critical = true;
 smmDRunTask(t);
 check(targets == 0 && launches == 1, "failed launch never dispatches its target adventure");
 check(smmDGet("_smm.daily.done.force.fixture") == "" && smmDGet("_smm.daily.error.force.fixture") != "", "failed launch leaves the daily task unfinished");
 check(smmDStopRun != "", "failure stops dependent daily work");
 fresh(); smmDRunTask(t);
 check(targets == 1 && launches == 1 && smmDGet("_smm.daily.done.force.fixture") == smmDEpoch(), "confirmed cast can dispatch one target and complete");
 check(smmAdventureLimitReply("Summon limit exceeded.") && smmAdventureLimitReply("Summon limit exceeded"), "known native summon-limit replies are explicit declines");
 check(!smmAdventureLimitReply("") && !smmAdventureLimitReply("network failure") && !smmAdventureLimitReply("User abort"), "unknown failures do not authorize reselection");
 // 2026-12-10: Cat Day opened a fight KoLmafia did not record; mark it as KoLmafia would.
 check(smmAugustCountAfterCast(8, 10, false, 4) == 5 && !smmAugustCastIsToday(8, 10, false), "another day's August skill counts toward the five");
 check(smmAugustCountAfterCast(10, 10, false, 4) == 4 && smmAugustCastIsToday(10, 10, false), "today's August skill uses the free today cast, not the five");
 check(smmAugustCountAfterCast(10, 10, true, 4) == 5 && !smmAugustCastIsToday(10, 10, true), "today's skill after the free today cast counts toward the five");
 fresh(); AdventureRecord declined; declined.funcString = "declinedAdventureFixture";
 check(!anyAdventure(declined), "declined provider returns before native combat runner or postAdventure");
 fresh(); forcedNcTestLaunch = "declineFixture";
 AdventureRecord bad; bad.funcString = "declined"; AdventureRecord good; good.funcString = "accepted";
 forcedNcTestFreeData[0] = bad; forcedNcTestFreeData[1] = good;
 selectFixture();
 check(launches == 2 && rejectedLaunches == 1 && targets == 1, "one rejected source is skipped before exactly one confirmed target");
 check(forcedNcFreeCount() == 1 && forcedNcChooseFree().funcString == "accepted" && forcedNcFailure == "", "rejected carrier remains excluded for this run");
 check(smmDGet(fixturePref) == "1" && smmDGet(fixtureKey) == "false", "reselection keeps observed usage and clears its queue");
 fresh(); forcedNcTestLaunch = "declineFixture"; forcedNcTestFreeData[0] = bad; selectFixture();
 check(launches == 1 && targets == 0 && forcedNcFreeCount() == 0 && forcedNcFailure == "", "exhausted rejected pool does not repeat or dispatch a target");
 foreach mode in $strings[claimed,encounter,pending] {
  fresh(); forcedNcTestLaunch = "declineFixture"; declineMode = mode;
  check(!forcedNcTryLaunch(fixtureKey, "fixture spike", fixturePref, "free", bad) && !forcedNcCarrierUnavailable && forcedNcFailure != "", mode + " prevents no-fight reselection");
 }
 fresh(); forcedNcTestLaunch = "declineFixture"; smmDSet("noncombatForcers", "ski avalanche");
 check(!forcedNcTryLaunch(fixtureKey, "fixture spike", fixturePref, "free", bad) && !forcedNcCarrierUnavailable, "a preexisting pending force is not classified as unavailable");
 fresh(); forcedNcTestLaunch = "declineFixture";
 check(!forcedNcTryLaunch(fixtureKey, "fixture spike", fixturePref, "paid", bad) && !forcedNcCarrierUnavailable, "paid carriers cannot use the free-carrier exception");
 foreach amount in $ints[-1,2] {
  fresh(); forcedNcTestLaunch = "declineFixture"; declineMode = "delta"; delta = amount;
  check(!forcedNcTryLaunch(fixtureKey, "fixture spike", fixturePref, "free", bad) && !forcedNcCarrierUnavailable && forcedNcFailure != "", "unexpected counter change still holds: " + amount);
 }
 fresh(); forcedNcTestLaunch = "declineFixture"; declineMode = "delta";
 check(forcedNcTryLaunch(fixtureKey, "fixture spike", fixturePref, "free", bad) && !forcedNcCarrierUnavailable && count(forcedNcRejectedFree) == 0, "confirmed one-use delta is never discarded as unavailable");
 foreach mode in $strings[failed,counter,encounter,pending] {
  fresh(); forcedNcTestLaunch = "declineFixture"; forcedNcTestRefresh = "refreshFixture"; refreshMode = mode;
  check(!forcedNcTryLaunch(fixtureKey, "fixture spike", fixturePref, "free", bad) && !forcedNcCarrierUnavailable && forcedNcFailure != "", "refresh " + mode + " holds instead of reselecting");
 }
 // the force a launch added is remembered so its target turn is not redirected
 check(forcedNcNewForcer("stench jelly", "spikolodon|stench jelly") == "spikolodon", "the added forcer is found among older ones");
 check(forcedNcNewForcer("", "ski avalanche") == "ski avalanche", "a first forcer is found");
 check(forcedNcNewForcer("stench jelly", "stench jelly") == "", "no new forcer gives nothing");
 fresh(); forcedNcTestLaunch = "launchFixture"; delta = 1; smmDSet("noncombatForcers", "stench jelly");
 forcedNcTestLaunch = "pendingFixture";
 check(forcedNcTryLaunch(fixtureKey, "fixture spike", fixturePref, "free", bad) && smmDGet(kForcedNcPendingKey) == "spikolodon", "a confirmed spike marks its force pending");

 // --- Beaten Up MP-only cure and pre-carrier refusal guards (#160) ----------
 fresh();
 check(smmDCureBeatenUp() && cureCasts == 0 && smmDCureBeatenUpReason() == "", "with no Beaten Up, smmDCureBeatenUp succeeds without casting");
 fresh(); smmDTestBeatenUp = 5; smmDTestHealingState.mp = 20;
 check(smmDCureBeatenUp() && cureCasts == 1 && smmDTestBeatenUp == 0 && smmDTestHealingState.mp == 10, "curable Beaten Up casts Tongue of the Walrus once using MP on hand");
 fresh(); smmDTestBeatenUp = 5; smmDTestHealingState.mp = 9;
 check(!smmDCureBeatenUp() && cureCasts == 0 && smmDTestBeatenUp == 5 && smmDCureBeatenUpReason().contains_text("insufficient MP"), "low MP refuses without casting or buying MP");
 fresh(); smmDTestBeatenUp = 5; smmDTestHealingState.walrus = false;
 check(!smmDCureBeatenUp() && cureCasts == 0 && smmDTestBeatenUp == 5 && smmDCureBeatenUpReason().contains_text("not owned"), "unowned Tongue of the Walrus refuses without casting");
 fresh(); smmDTestBeatenUp = 5; smmDTestHealingState.walrusCost = -1;
 check(!smmDCureBeatenUp() && cureCasts == 0 && smmDTestBeatenUp == 5 && smmDCureBeatenUpReason().contains_text("invalid MP cost"), "invalid MP cost refuses without casting");
 fresh(); smmDTestBeatenUp = 5; cureOk = false;
 check(!smmDCureBeatenUp() && cureCasts == 1 && smmDTestBeatenUp == 5 && smmDCureBeatenUpReason().contains_text("failed"), "failed Walrus cast keeps Beaten Up and reports failure");
 fresh(); smmDTestBeatenUp = 5; cureClears = false;
 check(!smmDCureBeatenUp() && cureCasts == 1 && smmDTestBeatenUp == 5 && smmDCureBeatenUpReason().contains_text("did not clear"), "Walrus cast that does not clear Beaten Up reports failure");

 // Curable Beaten Up before every combat carrier (free, kill, paid) for spikes and Avalanche
 foreach i, kind in carriers {
  foreach source in $strings[spike,avalanche] {
   fresh();
   if (source == "avalanche") { fixtureKey = kAvalancheNextCombatKey; fixturePref = "_mcHugeLargeAvalancheUses"; }
   smmDSet(fixturePref, "1");
   smmDTestBeatenUp = 4; smmDTestHealingState.mp = 25;
   AdventureRecord ar;
   check(forcedNcTryLaunch(fixtureKey, source, fixturePref, kind, ar), kind + " " + source + " cures Beaten Up via MP-only Walrus and proceeds");
   check(cureCasts == 1 && smmDTestBeatenUp == 0 && smmDTestHealingState.mp == 15, kind + " " + source + " spent only Walrus MP to clear Beaten Up");
   check(launches == 1 && sawFlag && smmDGet(fixtureKey) == "false" && smmDGet(fixturePref) == "2" && forcedNcFailure == "", kind + " " + source + " launched cleanly after cure");
  }
 }

 // Curable Beaten Up before Fiesta Exit
 fresh(); delta = 60; smmDSet("_cinchUsed", "40");
 smmDTestBeatenUp = 3; smmDTestHealingState.mp = 15;
 check(forcedNcFiesta() && cureCasts == 1 && smmDTestBeatenUp == 0 && smmDTestHealingState.mp == 5, "Fiesta Exit cures Beaten Up via MP-only Walrus before casting");
 check(launches == 1 && smmDGet("_cinchUsed") == "100" && forcedNcFailure == "", "Fiesta Exit proceeds cleanly after cure");

 // Incurable Beaten Up (low MP, unowned skill, cure fails) refuses every combat carrier without spending anything
 foreach mode in $strings[lowmp,noskill,castfail] {
  foreach i, kind in carriers {
   foreach source in $strings[spike,avalanche] {
    fresh();
    if (source == "avalanche") { fixtureKey = kAvalancheNextCombatKey; fixturePref = "_mcHugeLargeAvalancheUses"; }
    smmDSet(fixturePref, "2");
    smmDSet(fixtureKey, "false");
    smmDTestBeatenUp = 5;
    if (mode == "lowmp") smmDTestHealingState.mp = 5;
    else if (mode == "noskill") smmDTestHealingState.walrus = false;
    else cureOk = false;
    AdventureRecord ar;
    check(!forcedNcTryLaunch(fixtureKey, source, fixturePref, kind, ar), kind + " " + source + " refuses when Beaten Up is incurable (" + mode + ")");
    check(launches == 0 && !forcedNcCarrierUnavailable && smmDGet(fixturePref) == "2" && smmDGet(fixtureKey) == "false", kind + " " + source + " spends nothing and leaves consult flag clean (" + mode + ")");
    check(forcedNcFailure.contains_text("[beaten-up-refusal]") && forcedNcFailure.contains_text("nothing was spent"), kind + " " + source + " logs structured refusal receipt (" + mode + ")");
   }
  }
  // Incurable Beaten Up refuses Fiesta Exit without spending Cinch
  fresh(); delta = 60; smmDSet("_cinchUsed", "40");
  smmDTestBeatenUp = 5;
  if (mode == "lowmp") smmDTestHealingState.mp = 5;
  else if (mode == "noskill") smmDTestHealingState.walrus = false;
  else cureOk = false;
  check(!forcedNcFiesta() && launches == 0 && smmDGet("_cinchUsed") == "40", "Fiesta Exit refuses without spending Cinch when Beaten Up is incurable (" + mode + ")");
  check(forcedNcFailure.contains_text("[beaten-up-refusal]") && forcedNcFailure.contains_text("nothing was spent"), "Fiesta Exit logs structured refusal receipt (" + mode + ")");
 }

 // Daily task wrapper stops cleanly on incurable Beaten Up refusal
 fresh(); smmDTestBeatenUp = 5; smmDTestHealingState.mp = 0;
 smmDSet(fixturePref, "1");
 smmDRunTask(t);
 check(launches == 0 && targets == 0 && smmDGet(fixturePref) == "1", "daily task refusal launches no carrier and dispatches no target");
 check(smmDGet("_smm.daily.done.force.fixture") == "" && smmDGet("_smm.daily.error.force.fixture").contains_text("[beaten-up-refusal]") && smmDStopRun != "", "daily task records structured refusal error and stops dependent work");

 // Post-carrier Beaten Up (lost carrier fight) still fails and blocks reselection
 fresh(); forcedNcTestLaunch = "beatenUpAfterLaunchFixture"; postLaunchBeatenUp = 3;
 smmDSet(fixturePref, "1"); AdventureRecord postAr;
 check(!forcedNcTryLaunch(fixtureKey, "fixture spike", fixturePref, "free", postAr) && launches == 1 && smmDGet(fixtureKey) == "false" && forcedNcFailure != "", "Beaten Up acquired during the carrier fight fails instead of dispatching a target");
 fresh(); forcedNcTestLaunch = "declineBeatenUpFixture"; postLaunchBeatenUp = 3;
 check(!forcedNcTryLaunch(fixtureKey, "fixture spike", fixturePref, "free", bad) && !forcedNcCarrierUnavailable && forcedNcFailure != "", "Beaten Up after a declined carrier blocks free-carrier reselection");

 if (failures == 0) print("PASS smmDailyForcesTest: " + checks + " checks");
 else print("FAILED smmDailyForcesTest: " + failures + " of " + checks);
}
