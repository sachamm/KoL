import <smmDailyTasks.ash>
import <smmRufusFake.ash>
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
string missedForcerToken;
void missedCounterFixture() {
 launches += 1;
 sawFlag = smmDGet(fixtureKey) == "true";
 if (missedForcerToken != "") {
  string cur = smmDGet("noncombatForcers");
  smmDSet("noncombatForcers", cur == "" ? missedForcerToken : (missedForcerToken + "|" + cur));
 }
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
 forcedNcTestRefresh = ""; forcedNcTestAnapests = -1; missedForcerToken = "";
 declineMode = ""; refreshMode = ""; rejectedLaunches = 0;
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
// Garbo must not be handed a Rufus boss (#604).
void rufusQuestTests() {
 // Is another force coming that will beat a boss taken now?
 // (adventures, spikes, avalanches, free fights, free kills, paid spikes, paid Avalanches, Fiesta Exits, exits for targets)
 check(forcedNcRiftForceComing(50, 1, 0, 1, 0, false, false, 0, 0), "a spike with a free fight to carry it is a force to come");
 check(forcedNcRiftForceComing(50, 0, 1, 0, 1, false, false, 0, 0), "an Avalanche with a free kill to carry it is a force to come");
 check(forcedNcRiftForceComing(50, 2, 0, 0, 0, true, false, 0, 0) && forcedNcRiftForceComing(50, 0, 2, 0, 0, false, true, 0, 0), "an allowed paid fight carries a force too");
 check(forcedNcRiftForceComing(50, 0, 0, 0, 0, false, false, 1, 0), "a Fiesta Exit needs no carrier");
 check(!forcedNcRiftForceComing(50, 0, 0, 5, 5, false, false, 0, 0), "free fights without a force left are no force");
 check(!forcedNcRiftForceComing(50, 5, 3, 0, 0, false, false, 0, 0), "spikes and Avalanches left with nothing to carry them do not count");
 check(!forcedNcRiftForceComing(50, 5, 0, 0, 0, false, true, 0, 0), "a paid fight allowed for the other source does not carry a spike");
 check(!forcedNcRiftForceComing(50, 0, 0, 0, 0, false, false, 2, 2) && forcedNcRiftForceComing(50, 0, 0, 0, 0, false, false, 3, 2), "Fiesta Exits that go to better targets do not count");
 check(!forcedNcRiftForceComing(0, 5, 3, 5, 5, true, true, 7, 0), "no force is used without an adventure");
 check(!forcedNcRiftForceComing(), "logged out, no force is coming");

 check(forcedNcFiestaExits(100, 0, 0, 0) == 1 && forcedNcFiestaExits(59, 0, 0, 0) == 0, "one exit takes 60 cinch");
 check(forcedNcFiestaExits(40, 0, 1, 0) == 1 && forcedNcFiestaExits(40, 0, 1, 7) == 0, "a free rest restores 30 cinch at first and less later");
 check(forcedNcFiestaExits(100, 40, 0, 0) == 1 && forcedNcFiestaExits(100, 41, 9, 0) == 0, "cinch the planner holds for others is not spent");
 check(forcedNcFiestaExits(10, 30, 2, 0) == 0 && forcedNcFiestaExits(10, 30, 3, 0) == 1, "rests refill the held cinch before they pay for an exit");
 check(forcedNcFiestaExits(85, 30, 3, 4) == 1, "a rest stops at 100 cinch");
 foreach rests in $ints[0, 1, 5, 17, 31] foreach used in $ints[0, 40, 100]
  check(forcedNcFiestaExits(100 - used, 0, rests, 0) == smmDLFiestaExitsLeft(used, 0, rests), "with nothing held the count is the journal's: " + rests + " rests, " + used + " cinch used");

 // The quest the Rift helper takes next
 fresh();
 try {
  forcedNcTestRiftForce = "true";
  rufusFakeStart("unstarted", "");
  grindRufusAndTheShadowRiftsForFreeHelper();
  check(rufusFakeCalls == 1 && rufusFakeChoice == 1 && rufusBossActive(), "with a force to come the helper takes a boss quest");
  grindRufusAndTheShadowRiftsForFreeHelper();
  check(rufusFakeCalls == 1, "and leaves an active quest alone");
  rufusFakeStart("started", "artifact");
  grindRufusAndTheShadowRiftsForFreeHelper();
  check(rufusFakeCalls == 0 && rufusQuestStage() == 0, "an artifact quest left from yesterday stays for the first force");

  forcedNcTestRiftForce = "false";
  rufusFakeStart("unstarted", "");
  grindRufusAndTheShadowRiftsForFreeHelper();
  check(rufusFakeCalls == 1 && rufusFakeChoice == 2 && !rufusBossActive(), "after the last force the helper takes an artifact quest");
  check(rufusQuestStage() == 0, "which is started, as the routine's asserts need");
  rufusTestState["questRufus"] = "unstarted"; rufusTestState["rufusQuestType"] = "";
  rufusFakeChoice = 0;
  takeRufusQuestIfNone();
  check(rufusFakeChoice == 2 && rufusQuestStage() == 0 && !rufusBossActive(), "and postAdventure takes no boss quest later that day");
  rufusFakeStart("started", "entity");
  grindRufusAndTheShadowRiftsForFreeHelper();
  check(rufusFakeCalls == 0 && rufusQuestChoice() == 2, "a boss that no force will beat stays, but the quest after it is an artifact quest");
  // a new force appears later the same day: the boss is worth taking again
  forcedNcTestRiftForce = "true";
  rufusTestState["questRufus"] = "unstarted"; rufusTestState["rufusQuestType"] = "";
  grindRufusAndTheShadowRiftsForFreeHelper();
  check(rufusFakeChoice == 1, "with a force to come again the helper takes a boss quest again");
 } finally { forcedNcTestRiftForce = ""; rufusFakeEnd(); }

 // rufus.quest: only on a day garbo starts before forced.nc has beaten the boss
 check(smmDTRufusQuestReadyFrom(true, 8, false) != "", "on an ordinary day forced.nc beats the morning's boss");
 check(smmDTRufusQuestReadyFrom(true, 8, true) == "", "forces kept for garbo's Yachtzee beat no boss before garbo");
 check(smmDTRufusQuestReadyFrom(false, 8, false) == "" && smmDTRufusQuestReadyFrom(true, 0, false) == "", "nor does a forced.nc that is off, done or out of forces");
 SmmDTask quest = smmDTasks[smmDTaskIndex["rufus.quest"]];
 check(quest.mode_plan == "on" && quest.mode_legacy == "off" && smmDTaskIndex["rufus.quest"] < smmDTaskIndex["breakfast.second"], "rufus.quest runs before the day's first adventure");
}
int skelFamCalls;
int skelRestCalls;
boolean skelSwitchOk;
boolean skelRestOk;
string skelFault;
item skelAutoGearOnRestore = $item[none];
familiar skelLastSwitched;
string skelScriptDuringAction;
string skelEvents;

boolean skelUseFamFixture(familiar f) {
 skelFamCalls += 1;
 skelLastSwitched = f;
 skelScriptDuringAction = smmSkeletonRestGetFamScript();
 skelEvents += (skelEvents == "" ? "" : ",") + "fam:" + f.to_string();
 if (!skelSwitchOk) return false;
 smmSkeletonRestTestCurrentFam = f;
 smmSkeletonRestTestCurrentGear = (f == $familiar[Robortender] ? skelAutoGearOnRestore : $item[none]);
 return true;
}

boolean skelEquipGearFixture(item gear) {
 skelEvents += (skelEvents == "" ? "" : ",") + "gear:" + gear.to_string();
 smmSkeletonRestTestCurrentGear = gear;
 return true;
}

boolean skelRunFixture(string cmd) {
 skelRestCalls += 1;
 skelEvents += (skelEvents == "" ? "" : ",") + "run:" + cmd;
 if (!skelRestOk) return false;
 if (cmd == "camp rest free campground") smmSkeletonRestTestRests += 1;
 if (skelFault != "free") smmCinchRecoveryTestState.free -= 1;
 if (skelFault != "cinch") smmCinchRecoveryTestState.cinch += 30;
 if (skelFault == "hold") smmCinchRecoveryTestState.allowed = 0;
 if (skelFault == "turn") smmCinchRecoveryTestState.turns += 1;
 if (skelFault == "adventure") smmCinchRecoveryTestState.adventures -= 1;
 if (skelFault == "meat") smmCinchRecoveryTestState.meat -= 1;
 if (skelFault == "epoch") smmCinchRecoveryTestState.epoch = "tomorrow";
 if (skelFault == "unequip") smmCinchRecoveryTestState.equipped = false;
 if (skelFault == "inactive") smmCinchRecoveryTestState.active = false;
 return true;
}

boolean skelDefaultRestFixture() {
 return skelRunFixture("rest free");
}

void resetSkeletonFixtures() {
 skelFault = "";
 smmSkeletonRestTestCampground = true;
 smmCinchRecoveryTestAction = "skelDefaultRestFixture";
 skelFamCalls = 0; skelRestCalls = 0;
 skelSwitchOk = true; skelRestOk = true;
 skelAutoGearOnRestore = $item[none];
 skelLastSwitched = $familiar[none];
 skelScriptDuringAction = "unset";
 skelEvents = "";
 smmSkeletonRestTestMode = true;
 smmSkeletonRestTestHasSkeleton = true;
 smmSkeletonRestTestRests = 0;
 smmSkeletonRestTestCurrentFam = $familiar[Robortender];
 smmSkeletonRestTestCurrentGear = $item[tiny stillsuit];
 smmSkeletonRestTestFamScript = "fixtureFamScript";
 smmSkeletonRestTestInEncounter = false;
 smmSkeletonRestUseFamiliarAction = "skelUseFamFixture";
 smmSkeletonRestEquipGearAction = "skelEquipGearFixture";
 smmSkeletonRestRunAction = "skelRunFixture";
 smmCinchRecoveryTestMode = true;
 smmCinchRecoveryTestState = new SmmCinchRecoveryState(30, 5, 1, 0, true, true, 1000, 100, 100, "20261227:231");
}

void skeletonRestTests() {
 check(smmShouldEquipSkeletonForRest(true, 0, $familiar[Robortender]), "equip Skeleton when owned, < 5 rests, different familiar");
 check(smmShouldEquipSkeletonForRest(true, 4, $familiar[Robortender]), "equip Skeleton on the 5th rest");
 check(!smmShouldEquipSkeletonForRest(true, 5, $familiar[Robortender]), "do not equip Skeleton once 5 rest knucklebones are claimed");
 check(!smmShouldEquipSkeletonForRest(false, 0, $familiar[Robortender]), "do not equip Skeleton when unowned");
 check(!smmShouldEquipSkeletonForRest(true, 0, $familiar[Skeleton of Crimbo Past]), "do not re-equip Skeleton when already active");

 check(smmCinchNeedsFreeRest(30, 0, 60, 5), "cinch 30 needs free rest for 60");
 check(!smmCinchNeedsFreeRest(60, 0, 60, 5), "cinch 60 does not need free rest for 60");
 check(!smmCinchNeedsFreeRest(30, 0, 60, 0), "no free rests left means no rest swap");
 check(!smmCinchNeedsFreeRest(30, 50, 60, 5), "held + minCinch > 100 cannot be satisfied by resting");

 try {
  // camp rest switches to Skeleton, clears familiarScript during switch/rest, restores familiar, gear, and script in finally
  resetSkeletonFixtures();
  check(smmCampRestWithSkeleton(), "camp rest succeeds with Skeleton switch");
  check(skelEvents == "fam:Skeleton of Crimbo Past,run:camp rest free campground,fam:Robortender,gear:tiny stillsuit", "camp rest event order: " + skelEvents);
  check(skelScriptDuringAction == "" && smmSkeletonRestGetFamScript() == "fixtureFamScript", "familiarScript cleared during switch and restored after");
  check(smmSkeletonRestTestCurrentFam == $familiar[Robortender] && smmSkeletonRestTestCurrentGear == $item[tiny stillsuit], "previous familiar and gear restored after camp rest");

  // camp rest still restores familiar, gear, and script when rest returns false
  resetSkeletonFixtures();
  skelRestOk = false;
  check(!smmCampRestWithSkeleton(), "camp rest returns false when rest fails");
  check(smmSkeletonRestTestCurrentFam == $familiar[Robortender] && smmSkeletonRestTestCurrentGear == $item[tiny stillsuit] && smmSkeletonRestGetFamScript() == "fixtureFamScript",
   "previous familiar, gear, and familiarScript restored even when rest fails");

  // camp rest falls back gracefully if switching to Skeleton fails
  resetSkeletonFixtures();
  skelSwitchOk = false;
  check(smmCampRestWithSkeleton(), "camp rest still runs when Skeleton switch fails");
  check(skelEvents == "fam:Skeleton of Crimbo Past,run:camp rest free", "failed switch still runs rest without bogus restore: " + skelEvents);
  check(smmSkeletonRestTestCurrentGear == $item[tiny stillsuit] && smmSkeletonRestGetFamScript() == "fixtureFamScript", "gear and familiarScript restored after failed switch");

  // no switch when 5 rest knucklebones already taken or inside encounter
  resetSkeletonFixtures();
  smmSkeletonRestTestRests = 5;
  check(smmCampRestWithSkeleton() && skelEvents == "run:camp rest free", "use default free rest after the fifth knucklebone");
  resetSkeletonFixtures();
  smmSkeletonRestTestCampground = false;
  check(smmCampRestWithSkeleton() && skelEvents == "run:camp rest free", "unavailable campground leaves rest location to Mafia");
  resetSkeletonFixtures();
  smmSkeletonRestTestCampground = false;
  check(forcedNcReadyCinch(60) && skelEvents == "run:rest free", "no campground delegates to verified KoLUtils recovery");
  resetSkeletonFixtures();
  smmSkeletonRestTestCurrentFam = $familiar[Skeleton of Crimbo Past];
  check(smmCampRestWithSkeleton() && skelEvents == "run:camp rest free campground", "already active Skeleton still needs campground");
  resetSkeletonFixtures();
  smmSkeletonRestTestInEncounter = true;
  check(!smmCampRestWithSkeleton() && !forcedNcReadyCinch(60) && skelEvents == "", "no rest in combat or choice");

  // forcedNcReadyCinch skips switching when Cinch is already sufficient
  resetSkeletonFixtures();
  smmCinchRecoveryTestState.cinch = 80;
  check(forcedNcReadyCinch(60) && skelFamCalls == 0 && skelRestCalls == 0, "forcedNcReadyCinch skips familiar swap when cinch >= 60");

  // forcedNcReadyCinch switches to Skeleton and restores when a rest is needed
  resetSkeletonFixtures();
  smmCinchRecoveryTestState.cinch = 30;
  check(forcedNcReadyCinch(60), "forcedNcReadyCinch succeeds when rest needed");
  check(skelEvents == "fam:Skeleton of Crimbo Past,run:camp rest free campground,fam:Robortender,gear:tiny stillsuit", "forcedNcReadyCinch event order: " + skelEvents);
  check(smmSkeletonRestTestCurrentFam == $familiar[Robortender] && smmSkeletonRestTestCurrentGear == $item[tiny stillsuit] && smmSkeletonRestGetFamScript() == "fixtureFamScript",
   "forcedNcReadyCinch restores familiar, gear, and familiarScript");

  // forcedNcReadyCinch skips switching when no free rests remain
  resetSkeletonFixtures();
  smmCinchRecoveryTestState.free = 0;
  check(!smmCampRestWithSkeleton() && !forcedNcReadyCinch(60) && skelEvents == "", "never spend a paid rest");
  resetSkeletonFixtures();
  smmCinchRecoveryTestState.allowed = 0;
  check(!smmCampRestWithSkeleton() && !forcedNcReadyCinch(60) && skelEvents == "", "respect free rest holds before switching");
  resetSkeletonFixtures();
  smmCinchRecoveryTestState.held = 10;
  smmSkeletonRestTestRests = 4;
  check(forcedNcReadyCinch(60) && skelEvents == "fam:Skeleton of Crimbo Past,run:camp rest free campground,fam:Robortender,gear:tiny stillsuit,run:rest free",
   "held Cinch requires a second rest, back to ordinary recovery after knucklebone five: " + skelEvents);
  resetSkeletonFixtures();
  smmCinchRecoveryTestState.cinch = 0;
  check(forcedNcReadyCinch(60) && skelRestCalls == 2 && smmSkeletonRestTestRests == 2, "each needed rest goes to the campground");
  foreach fault in $strings[cinch,free,hold,turn,adventure,meat,epoch,unequip,inactive] {
   resetSkeletonFixtures();
   smmCinchRecoveryTestState.cinch = 0;
   skelFault = fault;
   check(!forcedNcReadyCinch(60) && skelRestCalls == 1 && smmSkeletonRestTestCurrentFam == $familiar[Robortender]
    && smmSkeletonRestTestCurrentGear == $item[tiny stillsuit] && smmSkeletonRestGetFamScript() == "fixtureFamScript",
    "Cinch recovery stops after one rest and restores everything on " + fault);
  }

  // forcedNcReadyCinch restores familiar, gear, and script even when readyCinch fails
  resetSkeletonFixtures();
  skelRestOk = false;
  check(!forcedNcReadyCinch(60), "forcedNcReadyCinch propagates false");
  check(smmSkeletonRestTestCurrentFam == $familiar[Robortender] && smmSkeletonRestTestCurrentGear == $item[tiny stillsuit] && smmSkeletonRestGetFamScript() == "fixtureFamScript",
   "forcedNcReadyCinch restores familiar, gear, and familiarScript on failure");

  // starting with no active familiar restores $familiar[none] without equipping gear
  resetSkeletonFixtures();
  smmSkeletonRestTestCurrentFam = $familiar[none];
  smmSkeletonRestTestCurrentGear = $item[none];
  check(smmCampRestWithSkeleton(), "camp rest succeeds starting with no familiar");
  check(skelEvents == "fam:Skeleton of Crimbo Past,run:camp rest free campground,fam:none" && smmSkeletonRestTestCurrentFam == $familiar[none] && smmSkeletonRestTestCurrentGear == $item[none],
   "camp rest restores $familiar[none] without gear equip: " + skelEvents);

  resetSkeletonFixtures();
  smmSkeletonRestTestCurrentFam = $familiar[none];
  smmSkeletonRestTestCurrentGear = $item[none];
  smmCinchRecoveryTestState.cinch = 30;
  check(forcedNcReadyCinch(60), "forcedNcReadyCinch succeeds starting with no familiar");
  check(skelEvents == "fam:Skeleton of Crimbo Past,run:camp rest free campground,fam:none" && smmSkeletonRestTestCurrentFam == $familiar[none] && smmSkeletonRestTestCurrentGear == $item[none],
   "forcedNcReadyCinch restores $familiar[none] without gear equip: " + skelEvents);

  // starting unequipped still unequips auto-transferred gear when switching back
  resetSkeletonFixtures();
  smmSkeletonRestTestCurrentGear = $item[none];
  skelAutoGearOnRestore = $item[tiny stillsuit];
  check(smmCampRestWithSkeleton(), "camp rest succeeds when unequipped familiar receives auto-transferred gear");
  check(skelEvents == "fam:Skeleton of Crimbo Past,run:camp rest free campground,fam:Robortender,gear:none" && smmSkeletonRestTestCurrentGear == $item[none],
   "camp rest clears auto-transferred gear on restore: " + skelEvents);

  resetSkeletonFixtures();
  smmSkeletonRestTestCurrentGear = $item[none];
  skelAutoGearOnRestore = $item[tiny stillsuit];
  smmCinchRecoveryTestState.cinch = 30;
  check(forcedNcReadyCinch(60), "forcedNcReadyCinch succeeds when unequipped familiar receives auto-transferred gear");
  check(skelEvents == "fam:Skeleton of Crimbo Past,run:camp rest free campground,fam:Robortender,gear:none" && smmSkeletonRestTestCurrentGear == $item[none],
   "forcedNcReadyCinch clears auto-transferred gear on restore: " + skelEvents);
 } finally {
  smmSkeletonRestTestMode = false;
  smmSkeletonRestTestCurrentFam = $familiar[none];
  smmSkeletonRestTestCurrentGear = $item[none];
  smmSkeletonRestTestFamScript = "";
  smmSkeletonRestUseFamiliarAction = "";
  smmSkeletonRestEquipGearAction = "";
  smmSkeletonRestRunAction = "";
  smmCinchRecoveryTestMode = false;
  smmCinchRecoveryTestAction = "";
 }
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

 // --- Reconcile noncombatForcers on KoLmafia counter miss & Anapests guard (#818) ---
 check(forcedNcExpectedForcer("_spikolodonSpikeUses") == "spikolodon", "spikolodon uses pref maps to spikolodon");
 check(forcedNcExpectedForcer("_mcHugeLargeAvalancheUses") == "ski avalanche", "avalanche uses pref maps to ski avalanche");
 check(forcedNcExpectedForcer("_cinchUsed") == "" && forcedNcExpectedForcer("") == "" && forcedNcExpectedForcer("other") == "", "unrelated prefs map to empty expected forcer");

 check(forcedNcReconcileMissedCounter("_spikolodonSpikeUses", 0, 0, "", "spikolodon"), "reconciles 0->0 spikolodon when noncombatForcers newly adds spikolodon");
 check(forcedNcReconcileMissedCounter("_spikolodonSpikeUses", 0, 0, "stench jelly", "stench jelly|spikolodon"), "reconciles 0->0 spikolodon alongside an existing forcer");
 check(forcedNcReconcileMissedCounter("_mcHugeLargeAvalancheUses", 1, 1, "", "ski avalanche"), "reconciles 1->1 avalanche when noncombatForcers newly adds ski avalanche");
 check(!forcedNcReconcileMissedCounter("_spikolodonSpikeUses", 4, 4, "", ""), "genuine 4->4 miss without new forcer does not reconcile");
 check(!forcedNcReconcileMissedCounter("_spikolodonSpikeUses", 0, 0, "spikolodon", "spikolodon"), "already-present spikolodon forcer does not reconcile");
 check(!forcedNcReconcileMissedCounter("_spikolodonSpikeUses", 0, 0, "", "ski avalanche"), "wrong newly added forcer does not reconcile spikolodon");
 check(!forcedNcReconcileMissedCounter("_mcHugeLargeAvalancheUses", 0, 0, "", "spikolodon"), "wrong newly added forcer does not reconcile avalanche");
 check(!forcedNcReconcileMissedCounter("_spikolodonSpikeUses", 0, 0, "", "stench jelly"), "unrelated forcer does not reconcile spikolodon");
 check(!forcedNcReconcileMissedCounter("_cinchUsed", 0, 0, "", "cincho exit"), "unknown pref never reconciles");
 check(!forcedNcReconcileMissedCounter("_spikolodonSpikeUses", 0, 1, "", "spikolodon"), "normal +1 delta does not trigger missed-counter reconciliation");
 check(!forcedNcReconcileMissedCounter("_spikolodonSpikeUses", 0, 2, "", "spikolodon") && !forcedNcReconcileMissedCounter("_spikolodonSpikeUses", 2, 1, "", "spikolodon"), "unexpected non-zero delta does not reconcile");

 // forcedNcTryLaunch reconciles 0->0 when noncombatForcers adds spikolodon across carriers
 foreach i, kind in carriers {
  fresh(); forcedNcTestLaunch = "missedCounterFixture"; missedForcerToken = "spikolodon";
  smmDSet(fixturePref, "0");
  AdventureRecord ar;
  check(forcedNcTryLaunch(fixtureKey, "spikolodon spikes", fixturePref, kind, ar), kind + " spikolodon reconciles 0->0 when noncombatForcers adds spikolodon");
  check(launches == 1 && sawFlag && smmDGet(fixtureKey) == "false", kind + " reconciled launch owns and clears its consult flag");
  check(smmDGet(fixturePref) == "1" && smmDGet(kForcedNcPendingKey) == "spikolodon" && forcedNcFailure == "", kind + " reconciliation updates _spikolodonSpikeUses to 1 and marks pending");
 }

 // forcedNcTryLaunch reconciles 1->1 for McHugeLarge Avalanche when noncombatForcers adds ski avalanche
 fresh(); fixtureKey = kAvalancheNextCombatKey; fixturePref = "_mcHugeLargeAvalancheUses";
 forcedNcTestLaunch = "missedCounterFixture"; missedForcerToken = "ski avalanche";
 smmDSet(fixturePref, "1");
 AdventureRecord avAr;
 check(forcedNcTryLaunch(fixtureKey, "McHugeLarge Avalanche", fixturePref, "free", avAr), "avalanche reconciles 1->1 when noncombatForcers adds ski avalanche");
 check(smmDGet(fixturePref) == "2" && smmDGet(kForcedNcPendingKey) == "ski avalanche" && forcedNcFailure == "", "avalanche reconciliation updates counter to 2 and marks pending");

 // forcedNcTryLaunch still fails closed on genuine 4->4 miss (no new expected forcer)
 fresh(); forcedNcTestLaunch = "missedCounterFixture"; missedForcerToken = "";
 smmDSet(fixturePref, "4");
 AdventureRecord missAr;
 check(!forcedNcTryLaunch(fixtureKey, "spikolodon spikes", fixturePref, "free", missAr), "genuine 4->4 miss without new forcer fails closed");
 check(smmDGet(fixturePref) == "4" && smmDGet(kForcedNcPendingKey) == "" && forcedNcFailure.contains_text("counter 4 -> 4"), "4->4 miss leaves counter at 4, leaves pending empty, and records failure");

 // Pre-existing spikolodon in noncombatForcers cannot reconcile a 4->4 miss
 fresh(); forcedNcTestLaunch = "missedCounterFixture"; missedForcerToken = "";
 smmDSet(fixturePref, "4"); smmDSet("noncombatForcers", "spikolodon");
 check(!forcedNcTryLaunch(fixtureKey, "spikolodon spikes", fixturePref, "free", missAr), "unchanged spikolodon in noncombatForcers fails closed on 4->4");
 check(smmDGet(fixturePref) == "4" && forcedNcFailure != "", "pre-existing forcer does not increment counter");

 // Unrelated newly added forcer cannot reconcile a 4->4 miss
 fresh(); forcedNcTestLaunch = "missedCounterFixture"; missedForcerToken = "stench jelly";
 smmDSet(fixturePref, "4");
 check(!forcedNcTryLaunch(fixtureKey, "spikolodon spikes", fixturePref, "free", missAr), "unrelated newly added forcer fails closed on 4->4");
 check(smmDGet(fixturePref) == "4" && smmDGet(kForcedNcPendingKey) == "" && forcedNcFailure != "", "unrelated forcer leaves counter and pending untouched");

 // Just the Best Anapests refuses every combat carrier before spending MP or launching
 foreach i, kind in carriers {
  foreach source in $strings[spike,avalanche] {
   fresh();
   if (source == "avalanche") { fixtureKey = kAvalancheNextCombatKey; fixturePref = "_mcHugeLargeAvalancheUses"; }
   smmDSet(fixturePref, "1"); smmDSet(fixtureKey, "false");
   forcedNcTestAnapests = 5;
   smmDTestBeatenUp = 3; // also verify Anapests refuses before spending Walrus MP
   AdventureRecord anAr;
   check(!forcedNcTryLaunch(fixtureKey, source, fixturePref, kind, anAr), kind + " " + source + " refuses when Just the Best Anapests is active");
   check(launches == 0 && cureCasts == 0 && !forcedNcCarrierUnavailable && smmDGet(fixturePref) == "1" && smmDGet(fixtureKey) == "false", kind + " " + source + " spends nothing under Anapests");
   check(forcedNcFailure.contains_text("[anapests-refusal]") && forcedNcFailure.contains_text("Just the Best Anapests") && forcedNcFailure.contains_text("nothing was spent"), kind + " " + source + " records structured Anapests refusal");
  }
 }
 fresh(); forcedNcTestAnapests = 0; smmDSet(fixturePref, "1"); AdventureRecord okAnAr;
 check(forcedNcTryLaunch(fixtureKey, "spikolodon spikes", fixturePref, "free", okAnAr) && launches == 1 && smmDGet(fixturePref) == "2" && forcedNcFailure == "", "0 turns of Anapests allows normal launch");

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

 // --- A later task used up what a stopped forced.nc left (#636) -------------
 fresh();
 smmDCheckpoint("forced.nc", "END", "fixture stop", 1, false, false, 0, "McHugeLarge Avalanche was not confirmed");
 smmDLSettleForcedNc(false);
 check(smmDGet("_smm.daily.error.forced.nc") != "" && smmDGet("_smm.daily.done.forced.nc") == "", "forced.nc stays open while a force is left");
 forcedNcFailure = "fixture failure"; smmDLSettleForcedNc(true);
 check(smmDGet("_smm.daily.error.forced.nc") != "", "a later failure does not settle forced.nc");
 forcedNcFailure = ""; smmDLSettleForcedNc(true);
 check(smmDGet("_smm.daily.error.forced.nc") == "" && smmDGet("_smm.daily.done.forced.nc") == smmDEpoch(), "forced.nc is done once a later task has used every force");
 smmDRecoverState();
 check(smmDGet("_smm.daily.error.forced.nc") == "" && smmDGet("_smm.daily.done.forced.nc") == smmDEpoch(), "the settled state survives a journal recovery");
 check(!smmDLForcedNcSettled("", "", true), "a forced.nc with no error is left alone");

 // --- Paid forced-NC carrier valuation and turns.paid gating (#276) ---------
 check(forcedNcPaidTurnsPerForce("") == kForcedNcPaidTurns && forcedNcPaidTurnsPerForce("2") == 2 && forcedNcPaidTurnsPerForce("25") == 20, "paid turns per force defaults to kForcedNcPaidTurns and clamps to [1, 20]");
 check(kForcedNcPaidTurns == 1, "a paid force costs only the carrier fight by default (the forced boss and lodestone are free)");
 check(forcedNcPaidCarrierNetValue(true, 15000.0, kForcedNcPaidTurns, 4500.0, "", "", "", 1800000000, 30) == 10500.0, "default unmeasured paid force nets the Rift value less one 4500 turn");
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
 check(!forcedNcPaidFightAllowed("", 1, 10, 14, 10, true, 15000.0, 1, 4500.0, "", "", "", now, 30), "one adventure left refuses a 1-turn paid carrier: the free boss and lodestone need an adventure to enter the Rift");
 check(forcedNcPaidFightAllowed("", 2, 10, 14, 10, true, 15000.0, 1, 4500.0, "", "", "", now, 30), "two adventures left allow a 1-turn paid carrier");
 check(!forcedNcPaidFightAllowed("", 3, 10, 14, 10, true, 15000.0, 3, 4500.0, "", "", "", now, 30), "adventures equal to paidTurns refuse a paid carrier");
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
 check(smmDLYachtzeeActiveFishy(5, true) == 4 && smmDLYachtzeeActiveFishy(5, false) == 5 && smmDLYachtzeeActiveFishy(0, true) == 0, "pending sword.seed deducts 1 Fishy");
 check(smmDLYachtzeeInterveningTurns(60, 30, 15, true) == 46 && smmDLYachtzeeActiveFishy(20, smmDLYachtzeeInterveningTurns(60, 30, 15, true)) == 0
  && smmDLYachtzeeActiveFishy(20, smmDLYachtzeeInterveningTurns(0, 30, 5, true)) == 14, "intervening Phase 3/4/sword turns drain active Fishy before Phase 5");
 check(smmDLYachtzeeTaskRunnable(true, false, "", "") && !smmDLYachtzeeTaskRunnable(false, false, "", "")
  && !smmDLYachtzeeTaskRunnable(true, true, "", "") && !smmDLYachtzeeTaskRunnable(true, false, "skip", "")
  && !smmDLYachtzeeTaskRunnable(true, false, "", "blocked"), "intervening turns exclude done and skipped tasks");
 fresh();
 check(smmDLYachtzeeInterveningTurnsNow(5) == 0 && smmDLYachtzeeInterveningTurnsNow(3) == 0, "Phase 5 ignores Phase 3/4 and skipped tasks add 0 intervening turns");
 check(smmDLYachtzeeActiveTurns(16, true) == 15 && smmDLYachtzeeActiveTurns(16, false) == 16 && smmDLYachtzeeActiveTurns(0, true) == 0
  && smmDLYachtzeeTurnBudget(smmDLYachtzeeActiveTurns(16, true), 10, false) == 5, "pending sword.seed deducts 1 turn");
 check(smmDLYachtzeeBreatheTurns(false, smmDLYachtzeeActiveTurns(6, true)) == 5 && smmDLYachtzeeBreatheTurns(true, smmDLYachtzeeActiveTurns(0, true)) == 10000, "pending sword.seed deducts 1 temp breathe turn");
 check(smmDLYachtzeeFishyTurns(5, true, false, "ice", false) == 45, "Fishy combines active+pipe+skate");
 check(smmDLYachtzeeFishyTurns(5, true, true, "war", false) == 5, "used pipe/non-ice skate add 0 Fishy");
 check(smmDLYachtzeeFishyTurns(0, true, false, "ice", true) == 10, "used skate adds 0, unused pipe adds 10");
 check(smmDLYachtzeeForces(5, 3, 6, 3, 1) == 18, "forces sum spikes+Avalanches+Fiesta+Tuba+Clara");

 SmmDLYachtzeePlan yCharter = smmDLYachtzeeEvaluate(true, true, false, true, false, 14, 20, 0, 0, 0, 300000, 45000, 15000);
 check(yCharter.active && !yCharter.needTicket && yCharter.usable == 14 && yCharter.netGain == 420000.0, "charter activates Yachtzee at 0 cost");
 SmmDLYachtzeePlan yBuy = smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 0, 210000, 200000, 300000, 45000, 15000);
 check(yBuy.active && yBuy.needTicket && yBuy.usable == 14 && yBuy.ticketCost == 210000.0 && yBuy.netGain == 210000.0, "profitable ticket activates Yachtzee");
 SmmDLYachtzeePlan yOwned = smmDLYachtzeeEvaluate(true, true, true, false, false, 10, 10, 4, 250000, 200000, 300000, 45000, 15000);
 check(yOwned.active && yOwned.needTicket && yOwned.ticketCost == 200000.0 && yOwned.netGain == 100000.0, "owned spare ticket activates Yachtzee");
 SmmDLYachtzeePlan yUnprof = smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 5, 0, 200000, 200000, 300000, 45000, 15000);
 check(!yUnprof.active && yUnprof.reason.contains_text("does not cover"), "5 Fishy cannot justify 200k ticket");
 check(!smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 0, 230000, 200000, 300000, 45000, 15000).active, "ticket > Pricegun +10% refuses");
 check(!smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 0, 310000, 310000, 300000, 45000, 15000).active, "ticket > hard cap refuses");
 check(!smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 0, 200000, 0, 300000, 45000, 15000).active, "unknown ticket avg refuses");
 check(!smmDLYachtzeeEvaluate(false, true, true, true, false, 14, 15, 0, 0, 0, 300000, 45000, 15000).active, "yachtzee=false disables");
 check(!smmDLYachtzeeEvaluate(true, false, true, true, false, 14, 15, 0, 0, 0, 300000, 45000, 15000).active, "garbo off disables");
 check(!smmDLYachtzeeEvaluate(true, true, false, false, false, 14, 15, 4, 200000, 200000, 300000, 45000, 15000).active, "closed beach with access off refuses");

 check(smmDLYachtzeeReservesFishy(true, 14, 10), "reserves Fishy when other Fishy < forces");
 check(!smmDLYachtzeeReservesFishy(true, 14, 40), "allows fishing when other Fishy covers forces");
 check(!smmDLYachtzeeReservesFishy(false, 14, 0), "inactive Yachtzee never blocks fishing");
 check(smmDTaskIndex["yachtzee.access"] < smmDTaskIndex["forced.nc"] && smmDTaskIndex["forced.nc"] < smmDTaskIndex["garbo"]
  && smmDTasks[smmDTaskIndex["yachtzee.access"]].mode_plan == "on" && smmDTasks[smmDTaskIndex["yachtzee.access"]].mode_legacy == "off", "yachtzee.access precedes forced.nc and garbo");
 check(smmDLYachtzeeDeferForcedNc(true, true) && !smmDLYachtzeeDeferForcedNc(true, false) && !smmDLYachtzeeDeferForcedNc(false, true), "forced.nc defers only when beach open");
 // #174: a Crimbo labyrinth day (garbo nobarf) bought tickets on Dec 22-23 for a Yachtzee garbo never ran.
 SmmDLYachtzeePlan yLab = smmDLYachtzeeNobarfGate(smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 0, 210000, 200000, 300000, 45000, 15000), kSmmDLYachtzeeLabyrinthWhy);
 check(!yLab.active && yLab.reason == "Crimbo labyrinth day: garbo runs nobarf, so its Yachtzee never runs" && !smmDLYachtzeeDeferForcedNc(yLab.active, true)
  && smmDTYachtzeeReservedCostFrom(false, "", 0, yLab.active, yLab.needTicket, yLab.ticketCost) == 0, "labyrinth day: no ticket, no reserve, forced.nc not deferred");
 SmmDLYachtzeePlan yNoLab = smmDLYachtzeeNobarfGate(smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 0, 210000, 200000, 300000, 45000, 15000), "");
 check(yNoLab.active && yNoLab.netGain == 210000.0, "ordinary day keeps the Yachtzee plan");
 SmmDLYachtzeePlan yOffLab = smmDLYachtzeeNobarfGate(smmDLYachtzeeEvaluate(false, true, true, true, false, 14, 15, 0, 0, 0, 300000, 45000, 15000), kSmmDLYachtzeeLabyrinthWhy);
 check(!yOffLab.active && yOffLab.reason == "smm.daily.yachtzee is false", "labyrinth gate keeps an inactive plan's own reason");
 // The live hook, one check for every way garbo runs nobarf (#174, #177)
 check(smmDLYachtzeeNobarfFn == "smmDTYachtzeeNobarfWhy", "smmDailyTasks.ash names the nobarf test");
 string savedGarboArgs = smmDGet("smm.daily.garboArgs"); string savedNoDiet = smmDGet("smm.daily.garboNoDiet"); string savedLabDay = smmDGet(kSmmDLabyrinthDayKey);
 smmDSet("smm.daily.garboArgs", ""); smmDSet("smm.daily.garboNoDiet", "true"); smmDSet(kSmmDLabyrinthDayKey, "");
 SmmDLYachtzeePlan yBarf = smmDLYachtzeeNobarfGate(smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 0, 210000, 200000, 300000, 45000, 15000), smmDLYachtzeeNobarfWhyNow());
 check(yBarf.active && yBarf.needTicket && yBarf.ticketCost == 210000.0, "ordinary Barf day with garboNoDiet=true keeps the Yachtzee plan");
 smmDSet("smm.daily.garboArgs", "nodiet");
 check(smmDLYachtzeeNobarfWhyNow() == "", "nodiet in garboArgs keeps the Yachtzee plan");
 smmDSet("smm.daily.garboArgs", "nobarf");
 check(smmDLYachtzeeNobarfWhyNow() == kSmmDLYachtzeeArgsWhy, "nobarf in garboArgs turns Yachtzee off");
 smmDTTestYachtzeeLabyrinthDay = true;
 check(smmDLYachtzeeNobarfWhyNow() == kSmmDLYachtzeeLabyrinthWhy, "a labyrinth day turns Yachtzee off, with #174's skip line");
 smmDTTestYachtzeeLabyrinthDay = false; smmDTTestYachtzeeMapHold = true; smmDSet("smm.daily.garboArgs", "");
 check(smmDLYachtzeeNobarfWhyNow() == kSmmDLYachtzeeLabyrinthWhy, "the map down on a labyrinth day turns Yachtzee off");
 smmDTTestYachtzeeMapHold = false; smmDSet(kSmmDLabyrinthDayKey, smmDEpoch());
 check(smmDLYachtzeeNobarfWhyNow() == (smmDEpoch() == "" ? "" : kSmmDLYachtzeeLabyrinthWhy), "the day's mark turns Yachtzee off");
 smmDSet("smm.daily.garboArgs", savedGarboArgs); smmDSet("smm.daily.garboNoDiet", savedNoDiet); smmDSet(kSmmDLabyrinthDayKey, savedLabDay);
 check(!yLab.needTicket && yLab.ticketCost == 0.0 && yLab.netGain == 0.0, "labyrinth gate clears the ticket and gain");

 check(smmDLYachtzeeTicketBuyCap(200000, 300000, 7, 45000, 15000) == 209999, "buy cap clamps strictly below projected gain");
 check(smmDLYachtzeeTicketBuyCap(200000, 300000, 14, 45000, 15000) == 220000, "Pricegun cap governs when gain higher");
 check(smmDLYachtzeeTicketBuyCap(290000, 300000, 14, 45000, 15000) == 300000, "hard cap governs when Pricegun higher");
 check(!smmDLYachtzeeEvaluate(true, true, true, false, false, 7, 7, 0, 210000, 200000, 300000, 45000, 15000).active, "break-even ticket refused");
 check(!smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 14, false, 0, 200000, 200000, 300000, 45000, 15000).active, "no breathing refuses ticket");
 check(!smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 5, true, 0, 200000, 200000, 300000, 45000, 15000).active, "5 turns refuses ticket");
 SmmDLYachtzeePlan yBound = smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 10, true, 0, 200000, 200000, 300000, 45000, 15000);
 check(yBound.active && yBound.usable == 10 && yBound.netGain == 40000.0, "10-turn budget bounds usable forces against 14-force Rift baseline");

 SmmDLYachtzeePlan yPartial = smmDLYachtzeeEvaluate(true, true, false, true, false, 14, 1, 14, 14, 0, true, -1, 0, 0, 300000, 45000, 15000);
 check(!yPartial.active && yPartial.reason.contains_text("does not beat Shadow Rift"), "1 Fishy cannot defer 14 forces");
 check(smmDLYachtzeeTicketBuyCap(200000, 300000, 10, 14, 45000, 15000) == 220000, "10/14 partial cap uses Pricegun cap");
 check(smmDLYachtzeeTicketBuyCap(200000, 300000, 8, 14, 45000, 15000) == 149999, "8/14 partial cap clamps below 150k");

 check(!(kSmmDLPlayerBreatheGear contains $item[das boot]), "das boot excluded from player breathing gear");
 check(smmDLYachtzeeBreatheTurns(false, 1) == 1 && smmDLYachtzeeBreatheTurns(false, 0) == 0 && smmDLYachtzeeBreatheTurns(true, 0) >= 1000, "temp breathing duration vs gear");
 SmmDLYachtzeePlan yLowBreathe = smmDLYachtzeeEvaluate(true, true, true, false, false, 10, 10, 10, 1, 0, true, -1, 200000, 200000, 300000, 45000, 15000);
 check(!yLowBreathe.active && yLowBreathe.usable == 1, "1 breathing turn refuses 200k ticket");

 SmmDLYachtzeePlan yLowBudget = smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 14, 14, 0, true, 150000, 200000, 200000, 300000, 45000, 15000);
 check(!yLowBudget.active && yLowBudget.reason.contains_text("shared spending allowance"), "low spend budget declines Yachtzee");
 check(smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 14, 14, 0, true, 200000, 200000, 200000, 300000, 45000, 15000).active, "exact spend budget activates");
 check(smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, 14, 14, 1, true, 0, 200000, 200000, 300000, 45000, 15000).active, "0 budget still allows owned spare ticket");

 check(smmDTYachtzeeTicketSource(1, 0, 0, false) == "inventory", "ticket source inventory");
 check(smmDTYachtzeeTicketSource(0, 1, 0, false) == "closet", "ticket source closet");
 check(smmDTYachtzeeTicketSource(0, 0, 1, true) == "storage", "ticket source storage when can_interact");
 check(smmDTYachtzeeTicketSource(0, 0, 1, false) == "", "ticket source storage refused when !can_interact");

 check(smmDLYachtzeeTurnBudget(5, 10, false) == 0 && smmDLYachtzeeTurnBudget(24, 10, false) == 14 && smmDLYachtzeeTurnBudget(50, 10, true) == 0, "turn budget uses actual sober adventures");
 check(!smmDLYachtzeeEvaluate(true, true, true, false, false, 14, 15, smmDLYachtzeeTurnBudget(5, 10, false), true, 0, true, 200000, 200000, 300000, 45000, 15000).active, "low actual adventures defer ticket purchase");

 check(smmDLYachtzeeUsableForTurns(0, 8, 8) == 4 && smmDLYachtzeeUsableForTurns(6, 8, 22) == 14, "combat forces require 2 turns each");
 SmmDLYachtzeePlan yCombatTight = smmDLYachtzeeEvaluate(true, true, true, false, false, 0, 8, 10, 8, 10, 0, true, -1, 200000, 200000, 300000, 45000, 15000);
 check(!yCombatTight.active && yCombatTight.usable == 4, "8 combat forces in 8 turns fit 4 pairs");
 SmmDLYachtzeePlan yCombatFishy = smmDLYachtzeeEvaluate(true, true, true, false, false, 0, 8, 8, 16, 10000, 0, true, -1, 200000, 200000, 300000, 45000, 15000);
 check(!yCombatFishy.active && yCombatFishy.usable == 4, "8 combat forces in 8 Fishy fit 4 pairs");
 SmmDLYachtzeePlan yCombatBreathe = smmDLYachtzeeEvaluate(true, true, true, false, false, 0, 8, 20, 16, 8, 0, true, -1, 200000, 200000, 300000, 45000, 15000);
 check(!yCombatBreathe.active && yCombatBreathe.usable == 4, "8 combat forces in 8 breathe fit 4 pairs");
 check(smmDLYachtzeeReservesFishy(true, 0, 8, 8, 10), "8 combat forces reserve Fishy with 10 pipe Fishy");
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

 // #177: the shared setting is false. No ticket, no reserve, and forced.nc is not deferred even with the beach open.
 fresh();
 smmDSet("smm.daily.mode", "plan");
 smmDSet("smm.daily.yachtzee", "false");
 check(!smmDLYachtzeePlanNow().active && !smmDLYachtzeePlanNow(3).active && smmDTYachtzeeAccessReady() == "smm.daily.yachtzee is false"
  && smmDTYachtzeeReservedCost() == 0, "yachtzee=false: yachtzee.access skips with that reason and reserves nothing");
 smmDSet("_sleazeAirportToday", "true");
 check(smmDTYachtzeeAccessDone() && !smmDLYachtzeeDeferForcedNc(smmDLYachtzeePlanNow().active, smmDTYachtzeeAccessDone()),
  "yachtzee=false: forced.nc goes to the Shadow Rift even with Spring Break Beach open");

 // Structural checks: guarded ticket buy, explicit closet/storage withdrawal, and TakerSpace choice check
 string tasksSrc = file_to_buffer("scripts/smmDailyTasks.ash").to_string();
 check(contains_text(tasksSrc, "smmSpendGuardedBuy(1, ticket, buyCap, \"Spring Break Beach ticket for Yachtzee\")"),
  "yachtzee.access buys one-day tickets through smmSpendGuardedBuy so the shared half-net spending cap applies");
 check(contains_text(tasksSrc, "take_closet(1, ticket)") && contains_text(tasksSrc, "take_storage(1, ticket)"),
  "yachtzee.access explicitly withdraws owned tickets via take_closet()/take_storage() instead of auto-retrieve");
 string workshedSrc = file_to_buffer("scripts/smmWorksheds.ash").to_string();
 check(contains_text(workshedSrc, "return !handling_choice() && get_property(\"_takerSpaceSuppliesDelivered\").to_boolean();"),
  "smmWorkshedCollectTakerSpace verifies !handling_choice() before returning true");

 rufusQuestTests();
 skeletonRestTests();

 if (failures == 0) print("PASS smmDailyForcesTest: " + checks + " checks");
 else print("FAILED smmDailyForcesTest: " + failures + " of " + checks);
}
