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

 // --- Paid forced-NC carrier valuation and turns.paid gating (#276) ---------
 check(forcedNcPaidTurnsPerForce("") == kForcedNcPaidTurns && forcedNcPaidTurnsPerForce("2") == 2 && forcedNcPaidTurnsPerForce("25") == 20, "paid turns per force defaults to 3 and clamps to [1, 20]");
 check(forcedNcPaidTurnsPerForce("0") == kForcedNcPaidTurns && forcedNcPaidTurnsPerForce("-2") == kForcedNcPaidTurns && forcedNcPaidTurnsPerForce("3a") == kForcedNcPaidTurns, "invalid paid turns per force falls back to default");
 check(forcedNcSignedNumber("1500") && forcedNcSignedNumber(" -1500.5 ") && forcedNcSignedNumber("0") && !forcedNcSignedNumber("15k") && !forcedNcSignedNumber("-1000000001"), "signed numeric parser accepts bounded signed decimals only");

 int now = 1800000000;
 string freshAt = (now - 100).to_string();
 string staleAt = (now - 31 * 86400).to_string();
 string futureAt = (now + 100).to_string();

 // Unmeasured net value after _shadowAffinityToday: forceValue - paidTurns * turnValue
 check(forcedNcPaidCarrierNetValue(true, 15000.0, 3, 4500.0, "", "", "", now, 30) == 1500.0, "unmeasured paid carrier net value subtracts 3 paid turns at 4500");
 check(forcedNcPaidCarrierNetValue(true, 15000.0, 3, 5000.0, "", "", "", now, 30) == 0.0, "unmeasured paid carrier breaks even at 5000/turn");
 check(forcedNcPaidCarrierNetValue(true, 12000.0, 3, 4500.0, "", "", "", now, 30) == -1500.0, "unmeasured paid carrier is negative when forceValue < paidTurns * turnValue");
 check(forcedNcPaidCarrierNetValue(true, 15000.0, 0, 4500.0, "", "", "", now, 30) < 0.0, "non-positive paidTurns fails closed");

 // Measured smm.forcedNC.<source>.paid.* profile overrides formula when fresh
 check(forcedNcPaidCarrierNetValue(true, 12000.0, 3, 5000.0, "2500", freshAt, "measured paid rift", now, 30) == 2500.0, "fresh measured positive paid profile overrides formula");
 check(forcedNcPaidCarrierNetValue(true, 15000.0, 3, 4500.0, "-1200", freshAt, "measured paid rift", now, 30) == -1200.0, "fresh measured negative paid profile overrides formula");
 check(forcedNcPaidCarrierNetValue(true, 15000.0, 3, 4500.0, "-1200", staleAt, "stale paid rift", now, 30) == 1500.0, "stale measured paid profile falls back to formula");
 check(forcedNcPaidCarrierNetValue(true, 15000.0, 3, 4500.0, "-1200", futureAt, "future paid rift", now, 30) == 1500.0, "future measured paid profile falls back to formula");
 check(forcedNcPaidCarrierNetValue(true, 15000.0, 3, 4500.0, "-1200", freshAt, "   ", now, 30) == 1500.0, "blank-evidence measured paid profile falls back to formula");

 // forcedNcPaidFightAllowed decision gates
 check(forcedNcPaidFightAllowed("", 10, 10, 14, 10, true, 15000.0, 3, 4500.0, "", "", "", now, 30), "net-positive paid carrier allowed with adventures and turns.paid budget");
 check(!forcedNcPaidFightAllowed("false", 10, 10, 14, 10, false, 15000.0, 3, 4500.0, "", "", "", now, 30), "smm.forcedNC.paidTurns=false refuses even before first Shadow Affinity");
 check(!forcedNcPaidFightAllowed("", 10, 15, 14, 10, true, 15000.0, 3, 4500.0, "", "", "", now, 30), "overdrunk character refuses paid carrier");
 check(!forcedNcPaidFightAllowed("", 2, 10, 14, 10, true, 15000.0, 3, 4500.0, "", "", "", now, 30), "fewer adventures than paidTurns refuses paid carrier");
 check(!forcedNcPaidFightAllowed("", 10, 10, 14, 2, true, 15000.0, 3, 4500.0, "", "", "", now, 30), "resource planner turns.paid below paidTurns refuses paid carrier");
 check(!forcedNcPaidFightAllowed("", 10, 10, 14, 0, false, 15000.0, 3, 4500.0, "", "", "", now, 30), "turns.paid gate still applies before first Shadow Affinity");

 // After _shadowAffinityToday: no free Rift fights are assumed
 check(!forcedNcPaidFightAllowed("", 10, 10, 14, 10, true, 15000.0, 3, 5000.0, "", "", "", now, 30), "after Shadow Affinity, break-even unmeasured paid carrier is refused");
 check(!forcedNcPaidFightAllowed("", 10, 10, 14, 10, true, 12000.0, 3, 4500.0, "", "", "", now, 30), "after Shadow Affinity, net-negative unmeasured paid carrier is refused");
 check(forcedNcPaidFightAllowed("", 10, 10, 14, 10, true, 12000.0, 3, 5000.0, "2500", freshAt, "measured paid rift", now, 30), "after Shadow Affinity, fresh positive measured paid profile authorizes paid carrier");
 check(!forcedNcPaidFightAllowed("", 10, 10, 14, 10, true, 15000.0, 3, 4500.0, "0", freshAt, "measured paid rift", now, 30), "after Shadow Affinity, fresh zero measured paid profile refuses paid carrier");
 check(!forcedNcPaidFightAllowed("", 10, 10, 14, 10, true, 15000.0, 3, 4500.0, "-500", freshAt, "measured paid rift", now, 30), "after Shadow Affinity, fresh negative measured paid profile refuses paid carrier");

 // Before _shadowAffinityToday (e.g. carried-over Rufus quest): first Rufus quest unlocks 11 free Rift fights
 check(forcedNcPaidFightAllowed("", 10, 10, 14, 10, false, 12000.0, 3, 5000.0, "", "", "", now, 30), "unmeasured carryover quest before Shadow Affinity is allowed when budgeted");
 check(!forcedNcPaidFightAllowed("", 10, 10, 14, 10, false, 12000.0, 3, 5000.0, "-500", freshAt, "measured paid rift", now, 30), "fresh negative measured paid profile still refuses even before Shadow Affinity");

 // Logged-out live wrappers fail closed (0 adventures / 0 turns.paid)
 fresh();
 check(!forcedNcPaidFightAllowed() && !forcedNcPaidFightAllowed("_spikolodonSpikeUses") && !forcedNcPaidFightAllowed("_mcHugeLargeAvalancheUses"), "logged-out paid carrier wrappers refuse before spending turns");

 // Clara's bell pool entry is guarded on available_amount() > 0 (unowned while logged out)
 check(!smmDTPoolOwned(smmDTParsePool("Clara's bell (forces a noncombat)|_claraBellUsed|1|item:Clara's bell|force")), "unowned Clara's bell is gated by available_amount() > 0");

 // --- Yachtzee-first forced-NC & Fishy routing (#337) -----------------------
 check(smmDLYachtzeeActiveFishy(5, true) == 4 && smmDLYachtzeeActiveFishy(5, false) == 5 && smmDLYachtzeeActiveFishy(0, true) == 0,
  "pending sword.seed deducts 1 turn from active Fishy without going negative");
 check(smmDLYachtzeeActiveTurns(16, true) == 15 && smmDLYachtzeeActiveTurns(16, false) == 16 && smmDLYachtzeeActiveTurns(0, true) == 0
  && smmDLYachtzeeTurnBudget(smmDLYachtzeeActiveTurns(16, true), 10, 0, 0, false, false, false) == 5,
  "pending sword.seed reserves 1 adventure before Yachtzee turn-budget evaluation");
 check(smmDLYachtzeeBreatheTurns(false, smmDLYachtzeeActiveTurns(6, true)) == 5
  && smmDLYachtzeeBreatheTurns(true, smmDLYachtzeeActiveTurns(0, true)) == 10000,
  "pending sword.seed deducts 1 turn from temporary breathing effects while leaving player gear unchanged");
 // Regression: diet funding must be evaluated AFTER proposed ticket spend so a 200k ticket
 // cannot qualify on pre-purchase Meat (210k) and then leave post-purchase Meat (10k) unable
 // to fund diet turns.
 check(!smmDLYachtzeeDietFunded(false, 1000000, 0, 210000, 200000)
  && !smmDLYachtzeeDietFunded(false, 1000000, 0, 10000, 0)
  && smmDLYachtzeeDietFunded(false, 1000000, 0, 260000, 200000)
  && smmDLYachtzeeDietFunded(false, 1000000, 0, 60000, 0),
  "Yachtzee diet funding deducts planned ticket spend so pre- and post-purchase evaluations agree");
 int postTicketTurns = smmDLYachtzeeTurnBudget(5, 10, 15, 14, false, true, smmDLYachtzeeDietFunded(false, 1000000, 0, 210000, 200000));
 SmmDLYachtzeePlan underfundedAfterTicket = smmDLYachtzeeEvaluate(true, true, true, false, false, 10, 0, 20, postTicketTurns, 10000, 0, true, 500000, 200000.0, 200000.0, 400000, 50000.0, 20000.0);
 check(postTicketTurns == 0 && !underfundedAfterTicket.active,
  "210k Meat with 200k ticket does not credit pending diet turns and declines Yachtzee access");
 check(smmDLYachtzeeFishyTurns(5, true, false, "ice", false) == 45, "Fishy turns combine active (5) + fishy pipe (10) + Skate Park ice (30)");
 check(smmDLYachtzeeFishyTurns(5, true, true, "war", false) == 5, "used fishy pipe and non-ice Skate Park add 0 Fishy turns");
 check(smmDLYachtzeeFishyTurns(0, true, false, "ice", true) == 10, "used Skate Park buff adds 0 Fishy turns while unused pipe adds 10");
 check(smmDLYachtzeeForces(5, 3, 6, 3, 1) == 18, "Yachtzee forces sum spikes + Avalanches + Fiesta Exits + Tuba + Clara's bell");

 // Charter/already-open access activates Yachtzee with 0 ticket cost
 SmmDLYachtzeePlan yCharter = smmDLYachtzeeEvaluate(true, true, false, true, false, 14, 20, 0, 0, 0, 300000, 45000, 15000);
 check(yCharter.active && !yCharter.needTicket && yCharter.usable == 14 && yCharter.netGain == 420000.0,
  "permanent charter activates Yachtzee with 0 ticket cost even if yachtzee.access task is off");

 // Profitable mall ticket within Pricegun cap and hard cap activates Yachtzee
 SmmDLYachtzeePlan yBuy = smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 0, 210000, 200000, 300000, 45000, 15000);
 check(yBuy.active && yBuy.needTicket && yBuy.usable == 14 && yBuy.ticketCost == 210000.0 && yBuy.netGain == 210000.0,
  "profitable ticket under Pricegun +10% and hard cap activates Yachtzee");

 // Owned spare ticket prices at average opportunity cost and activates when net positive
 SmmDLYachtzeePlan yOwned = smmDLYachtzeeEvaluate(true, true, true, false, false, 10, 10, 4, 250000, 200000, 300000, 45000, 15000);
 check(yOwned.active && yOwned.needTicket && yOwned.ticketCost == 200000.0 && yOwned.netGain == 100000.0,
  "owned spare ticket activates Yachtzee when gain exceeds average opportunity cost");

 // Too few forces/Fishy to cover ticket falls back to Shadow Rift
 SmmDLYachtzeePlan yUnprof = smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 5, 0, 200000, 200000, 300000, 45000, 15000);
 check(!yUnprof.active && yUnprof.reason.contains_text("does not cover"),
  "5 Fishy turns (150k gain) cannot justify a 200k ticket -> falls back to Shadow Rift");

 // Overpriced ticket (above smmPriceCap or hard cap or unknown average) falls back cleanly
 check(!smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 0, 230000, 200000, 300000, 45000, 15000).active,
  "ticket above Pricegun average + 10% (230k > 220k) falls back to Shadow Rift");
 check(!smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 0, 310000, 310000, 300000, 45000, 15000).active,
  "ticket above hard cap (310k > 300k) falls back to Shadow Rift");
 check(!smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 0, 200000, 0, 300000, 45000, 15000).active,
  "unknown ticket average refuses mall purchase and falls back to Shadow Rift");
 check(!smmDLYachtzeeEvaluate(false, true, true, true, false, 14, 15, 0, 0, 0, 300000, 45000, 15000).active,
  "smm.daily.yachtzee=false disables Yachtzee cleanly");
 check(!smmDLYachtzeeEvaluate(true, false, true, true, false, 14, 15, 0, 0, 0, 300000, 45000, 15000).active,
  "garbo off disables Yachtzee cleanly");
 check(!smmDLYachtzeeEvaluate(true, true, false, false, false, 14, 15, 4, 200000, 200000, 300000, 45000, 15000).active,
  "closed beach with yachtzee.access off falls back to Shadow Rift");

 // Fishy preservation gate for Phase 3 fishing
 check(smmDLYachtzeeReservesFishy(true, 14, 10), "preserves yesterday's Fishy when pipe/skate Fishy (10) < forces (14)");
 check(!smmDLYachtzeeReservesFishy(true, 14, 40), "allows Phase 3 fishing when pipe+skate Fishy (40) already covers all 14 forces");
 check(!smmDLYachtzeeReservesFishy(false, 14, 0), "inactive Yachtzee never blocks Phase 3 fishing");

 // Stage 5 task ordering: yachtzee.access runs BEFORE forced.nc so forced.nc only
 // defers once Spring Break Beach is confirmed open; failed/fenced access falls back to Shadow Rift.
 check(smmDTaskIndex["yachtzee.access"] < smmDTaskIndex["forced.nc"]
  && smmDTaskIndex["forced.nc"] < smmDTaskIndex["garbo"]
  && smmDTasks[smmDTaskIndex["yachtzee.access"]].mode_plan == "on"
  && smmDTasks[smmDTaskIndex["yachtzee.access"]].mode_legacy == "off",
  "yachtzee.access runs in Phase 5 before forced.nc and garbo (plan=on, legacy=off)");
 check(smmDLYachtzeeDeferForcedNc(true, true) && !smmDLYachtzeeDeferForcedNc(true, false) && !smmDLYachtzeeDeferForcedNc(false, true),
  "forced.nc defers to Yachtzee only when Spring Break Beach is actually open (failed/fenced ticket keeps Shadow Rift fallback)");

 // Purchase cap never exceeds projected Yachtzee gain over Shadow Rift even when Pricegun +10% is higher
 check(smmDLYachtzeeTicketBuyCap(200000, 300000, 7, 45000, 15000) == 209999,
  "ticket buy cap clamps strictly below projected gain (7 * 30k = 210k -> 209,999, not Pricegun cap 220k)");
 check(smmDLYachtzeeTicketBuyCap(200000, 300000, 14, 45000, 15000) == 220000,
  "when projected gain (420k) exceeds Pricegun cap (220k), Pricegun cap governs");
 check(smmDLYachtzeeTicketBuyCap(290000, 300000, 14, 45000, 15000) == 300000,
  "when Pricegun cap (319k) exceeds hard cap (300k), hard cap governs");
 check(!smmDLYachtzeeEvaluate(true, true, true, false, false, 7, 7, 0, 210000, 200000, 300000, 45000, 15000).active,
  "break-even ticket price (210k == 210k gain) is refused");
 // Underwater access and remaining adventure budget bound ticket profitability
 check(!smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 14, false, 0, 200000, 200000, 300000, 45000, 15000).active,
  "without underwater breathing, Yachtzee refuses ticket purchase");
 check(!smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 5, true, 0, 200000, 200000, 300000, 45000, 15000).active,
  "with only 5 remaining adventures (225k vs 210k rift + 200k ticket), Yachtzee refuses ticket purchase");
 SmmDLYachtzeePlan yBound = smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 10, true, 0, 200000, 200000, 300000, 45000, 15000);
 check(yBound.active && yBound.usable == 10 && yBound.netGain == 40000.0,
  "remaining adventure budget (10) bounds usable Yachtzee forces and accounts for full 14-force Rift baseline (450k - 210k - 200k = 40k)");

 // Partial-capacity routing: 1 Fishy turn cannot defer all 14 forced noncombats even with a permanent charter
 SmmDLYachtzeePlan yPartial = smmDLYachtzeeEvaluate(true, true, false, true, false, 14, 1, 14, 14, 0, true, -1, 0, 0, 300000, 45000, 15000);
 check(!yPartial.active && yPartial.reason.contains_text("does not beat Shadow Rift"),
  "1 Fishy turn (45k) cannot justify deferring 14 forced noncombats (210k Shadow Rift baseline)");
 check(smmDLYachtzeeTicketBuyCap(200000, 300000, 10, 14, 45000, 15000) == 220000,
  "partial-capacity ticket cap with 10/14 forces (240k gain) is governed by Pricegun cap (220k)");
 check(smmDLYachtzeeTicketBuyCap(200000, 300000, 8, 14, 45000, 15000) == 149999,
  "partial-capacity ticket cap with 8/14 forces (360k - 210k = 150k gain) clamps strictly below 150k (149,999)");

 // Temporary underwater breathing exhaustion & familiar-only gear exclusion (das boot)
 check(!(kSmmDLPlayerBreatheGear contains $item[das boot]),
  "das boot (familiar underwater gear) is excluded from player underwater breathing gear");
 check(smmDLYachtzeeBreatheTurns(false, 1) == 1 && smmDLYachtzeeBreatheTurns(false, 0) == 0 && smmDLYachtzeeBreatheTurns(true, 0) >= 1000,
  "player breathing turns reflect exact temporary effect duration when no player breathing gear is owned");
 SmmDLYachtzeePlan yLowBreathe = smmDLYachtzeeEvaluate(true, true, true, false, false, 10, 10, 10, 1, 0, true, -1, 200000, 200000, 300000, 45000, 15000);
 check(!yLowBreathe.active && yLowBreathe.usable == 1,
  "1 turn of temporary underwater breathing bounds usable forces to 1 and refuses 200k ticket");

 // Shared spending allowance gates Yachtzee eligibility consistently across Phase 3 fishing and Phase 5 access
 SmmDLYachtzeePlan yLowBudget = smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 14, 14, 0, true, 150000, 200000, 200000, 300000, 45000, 15000);
 check(!yLowBudget.active && yLowBudget.reason.contains_text("shared spending allowance"),
  "insufficient shared spending allowance (150k < 200k ticket) with 0 owned spares evaluates Yachtzee inactive");
 check(smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 14, 14, 0, true, 200000, 200000, 200000, 300000, 45000, 15000).active,
  "sufficient shared spending allowance (200k == 200k ticket) activates Yachtzee");
 check(smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 14, 14, 1, true, 0, 200000, 200000, 300000, 45000, 15000).active,
  "0 shared spending allowance still allows Yachtzee when an owned spare ticket is available");

 // Explicit owned-ticket source selection works without autoSatisfyWithCloset/autoSatisfyWithStorage
 check(smmDTYachtzeeTicketSource(1, 0, 0, false) == "inventory", "owned ticket in inventory uses inventory");
 check(smmDTYachtzeeTicketSource(0, 1, 0, false) == "closet", "owned ticket in closet selects explicit take_closet()");
 check(smmDTYachtzeeTicketSource(0, 0, 1, true) == "storage", "owned ticket in storage selects explicit take_storage() when can_interact()");
 check(smmDTYachtzeeTicketSource(0, 0, 1, false) == "", "owned ticket in storage is refused when !can_interact()");

 // Pending diet turn estimate before diet.pregarbo (PR #338 review)
 check(smmDLYachtzeeTurnBudget(5, 10, 15, 19, false, true, true) == 131,
  "low pre-diet adventures (5) with open stomach/liver (15+19) and funded pending diet yield conservative turn budget (131)");
 check(smmDLYachtzeeTurnBudget(5, 10, 15, 19, false, true, false) == 0,
  "unfunded pending diet adds 0 turns and cannot authorize a ticket on low pre-diet adventures");
 check(smmDLYachtzeeTurnBudget(5, 10, 15, 19, false, false, true) == 0,
  "without pending diet, low adventures clamp strictly to max(0, adv - leaveTurns)");
 check(smmDLYachtzeeTurnBudget(5, 10, 0, 0, false, true, true) == 0,
  "full organs with pending diet add 0 pending turns and clamp strictly to my_adventures");
 check(smmDLYachtzeeTurnBudget(50, 10, 15, 19, true, true, true) == 0,
  "overdrunk character always has 0 Yachtzee turn budget");
 SmmDLYachtzeePlan yPreDiet = smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15,
  smmDLYachtzeeTurnBudget(5, 10, 15, 19, false, true, true), true, 0, true, 200000, 200000, 300000, 45000, 15000);
 check(yPreDiet.active && yPreDiet.usable == 14 && yPreDiet.netGain == 220000.0,
  "funded pending diet capacity keeps Yachtzee active even when pre-diet adventures are low");

 // Combat-dependent forces (Spikes + Avalanches) require setup fights (conservatively 2 turns each)
 check(smmDLYachtzeeUsableForTurns(0, 8, 8) == 4 && smmDLYachtzeeUsableForTurns(6, 8, 22) == 14,
  "8 combat-dependent forces fit only 4 setup+Yachtzee pairs in 8 turns; 6 direct + 8 combat fit in 22 turns");
 SmmDLYachtzeePlan yCombatTight = smmDLYachtzeeEvaluate(true, true, true, false, false, 0, 8, 10, 8, 10, 0, true, -1, 200000, 200000, 300000, 45000, 15000);
 check(!yCombatTight.active && yCombatTight.usable == 4,
  "8 combat-dependent forces with only 8 turns fit 4 pairs (180k vs 120k Rift + 200k ticket) and refuse ticket");
 SmmDLYachtzeePlan yCombatFishy = smmDLYachtzeeEvaluate(true, true, true, false, false, 0, 8, 8, 16, 10000, 0, true, -1, 200000, 200000, 300000, 45000, 15000);
 check(!yCombatFishy.active && yCombatFishy.usable == 4,
  "8 combat-dependent forces with 8 Fishy turns and 16 adventures fit 4 pairs and refuse 200k ticket");
 SmmDLYachtzeePlan yCombatBreathe = smmDLYachtzeeEvaluate(true, true, true, false, false, 0, 8, 20, 16, 8, 0, true, -1, 200000, 200000, 300000, 45000, 15000);
 check(!yCombatBreathe.active && yCombatBreathe.usable == 4,
  "8 combat-dependent forces with 8 temporary breathing turns and 16 adventures fit 4 pairs and refuse 200k ticket");
 // Fishy reservation accounts for 2-turn combat-force Fishy cost (setup fight + Yachtzee)
 check(smmDLYachtzeeReservesFishy(true, 0, 8, 8, 10),
  "8 combat forces (16 Fishy needed) with only 10 pipe Fishy must preserve yesterday's active Fishy");
 check(smmDLYachtzeeReservesFishy(true, 2, 8, 10, 10),
  "2 direct + 8 combat forces (18 Fishy needed) with 10 pipe Fishy must preserve yesterday's active Fishy");
 check(!smmDLYachtzeeReservesFishy(true, 0, 8, 8, 16),
  "8 combat forces covered by 16 other Fishy turns allow Phase 3 fishing");

 // Buy fence disables closed-beach ticket purchase when 0 spares are owned, but still allows owned spares and charters
 SmmDLYachtzeePlan yFenced = smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 14, true, 0, false, 200000, 200000, 300000, 45000, 15000);
 check(!yFenced.active && yFenced.reason.contains_text("no-buy fence"),
  "buy fence with 0 spare tickets evaluates Yachtzee inactive so fishing and yachtzee.access stay consistent");
 check(smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 14, true, 2, false, 200000, 200000, 300000, 45000, 15000).active,
  "buy fence still allows Yachtzee when spare tickets are owned");
 check(smmDLYachtzeeEvaluate(true, true, false, true, false, 14, 15, 14, true, 0, false, 0, 0, 300000, 45000, 15000).active,
  "buy fence still allows Yachtzee with a permanent charter");

 // Dry-mode garbo is not pending and must not activate Yachtzee
 fresh();
 smmDSet("smm.daily.mode", "plan");
 smmDSet("smm.daily.task.garbo", "dry");
 check(smmDTaskWanted("garbo") && !smmDGarboPending(),
  "garbo=dry is wanted but not pending");
 SmmDLYachtzeePlan yDryGarbo = smmDLYachtzeePlanNow();
 check(!yDryGarbo.active && yDryGarbo.reason.contains_text("not pending"),
  "garbo=dry evaluates Yachtzee inactive so tickets are never bought and forced.nc is never deferred");

 // Structural checks: guarded ticket buy, explicit closet/storage withdrawal, and TakerSpace choice check
 string tasksSrc = file_to_buffer("scripts/smmDailyTasks.ash").to_string();
 check(contains_text(tasksSrc, "smmSpendGuardedBuy(1, ticket, buyCap, \"Spring Break Beach ticket for Yachtzee\")"),
  "yachtzee.access buys one-day tickets through smmSpendGuardedBuy so the shared half-net spending cap applies");
 check(contains_text(tasksSrc, "take_closet(1, ticket)") && contains_text(tasksSrc, "take_storage(1, ticket)"),
  "yachtzee.access explicitly withdraws owned tickets via take_closet()/take_storage() instead of auto-retrieve");
 string workshedSrc = file_to_buffer("scripts/smmWorksheds.ash").to_string();
 check(contains_text(workshedSrc, "return !handling_choice() && get_property(\"_takerSpaceSuppliesDelivered\").to_boolean();"),
  "smmWorkshedCollectTakerSpace verifies !handling_choice() before returning true");

 if (failures == 0) print("PASS smmDailyForcesTest: " + checks + " checks");
 else print("FAILED smmDailyForcesTest: " + failures + " of " + checks);
}
