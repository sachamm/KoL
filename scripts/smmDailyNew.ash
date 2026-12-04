// smmDaily: new implementations of the tasks that used to wrap dailyGrind().
// See docs/daily-script.md.
//
// The plan profile runs these; the legacy profile keeps the blocks in
// smmDailyLegacy.ash, so either can be chosen per task with
// smm.daily.task.<id> = on | legacy. What each one adds over the old block:
//
// - a done-test that reads the game state the worker spends, so a grind that
//   stops early stays open (and is retried up to smm.daily.maxAttempts)
//   instead of being marked done whatever came back;
// - dailyGrindEnd() is told whether the grind finished, so its value-per-turn
//   history no longer counts a stopped grind as a finished one;
// - an unfinished grind is reported, never aborted on by this file.
//
// None of this has run in the game yet.

import <smmDailyLegacy.ash>

// ---------------------------------------------------------------------------
// The shared grind runner

string smmDNWorker; // the void fn() smmDNGrind calls

// Run one grind between dailyGrindBegin and dailyGrindEnd, recording whether
// its done-test holds afterwards.
void smmDNGrind(string grind, string worker, string done_fn) {
	dailyGrindBegin(grind);
	smmDNWorker = worker;
	call void smmDNWorker();
	boolean done = done_fn == "" || smmDCallBool(done_fn);
	dailyGrindEnd(grind, done);
	if (!done) print("smmDaily: " + grind + " stopped before its daily resource was spent; the task stays open.", "orange");
}

// ---------------------------------------------------------------------------
// Pure done-tests, kept apart from the game reads so they can be tested offline

boolean smmDNChampagneSpent(int charge, boolean toteChanged) { return charge <= 0 && toteChanged; }
boolean smmDNPartyDone(int freeTurns, string quest) { return freeTurns >= 10 || quest == "finished"; }
boolean smmDNSpacegateDone(string turnsLeft) { return turnsLeft != "" && turnsLeft.to_int() <= 0; }
boolean smmDNFishingDone(int fishy, int breathe, string seaChoice) { return fishy <= 1 || breathe <= 0 || seaChoice == "false"; }
boolean smmDNScienceDone(boolean horrorKnown, boolean horror, boolean tentacle) { return (!horrorKnown || horror) && tentacle; }

// ---------------------------------------------------------------------------
// Phase 0 and 1: the store, second breakfast, the drippy organ items

void smmDNStore() { stockStore(gkStoreHeartbeat); }

void smmDNSecondBreakfast() {
	secondBreakfast(endGameTurnsSpent());
	burnHP();
	burnMP();
	if (!smmDLSecondBreakfastDone()) print("smmDaily: second breakfast returned without finishing; the task stays open.", "orange");
}

boolean smmDNDripPrepDone() { return !dripConsumePending(); }

void smmDNDripPrep() {
	dripConsume();
	if (!smmDNDripPrepDone()) print("smmDaily: the drippy nugget or wine is still unused (no organ space?); the task stays open.", "orange");
}

// ---------------------------------------------------------------------------
// Phase 3: the grinds

boolean smmDNFishingDone() {
	return smmDNFishingDone(have_effect($effect[Fishy]), breatheWaterTurns(), get_property("_smm.DoSeaQuest"));
}
void smmDNFishingWorker() {
	smmDLNoteFishy();
	dailyFishingGrind(endGameTurnsSpent(), smmDLMaxPerTurnCost());
}
void smmDNFishing() { smmDNGrind("fishing", "smmDNFishingWorker", "smmDNFishingDone"); }

boolean smmDNBountyDone() { return get_property("_smm.BountyCheckDone").to_boolean(); }
void smmDNBounty() {
	doBounty();
	if (!smmDNBountyDone()) print("smmDaily: the bounty check did not finish; the task stays open.", "orange");
}

// The run stops here when smm.dailyGrind.useBanishers or highItem says so.
void smmDNHold() { smmDStopRun = smmDLHoldNow(); }

// Read-only: garbageChampagneCharge() can fold the tote.
boolean smmDNChampagneDone() {
	return smmDNChampagneSpent(get_property("garbageChampagneCharge").to_int(), get_property("_garbageItemChanged").to_boolean());
}
void smmDNChampagne() {
	smmDLChampagne();
	if (!smmDNChampagneDone()) print("smmDaily: the champagne bottle still has charge; the task stays open.", "orange");
}

boolean smmDNScienceDone() {
	return smmDNScienceDone(have_skill($skill[Evoke Eldritch Horror]), get_property("_eldritchHorrorEvoked").to_boolean(),
		get_property("_eldritchTentacleFought").to_boolean());
}
void smmDNScienceWorker() { grindScience(true); }
void smmDNScience() { smmDNGrind("science", "smmDNScienceWorker", "smmDNScienceDone"); }

boolean smmDNNepDone() {
	return smmDNPartyDone(get_property("_neverendingPartyFreeTurns").to_int(), get_property("_questPartyFair"));
}
void smmDNNep() {
	boolean unused = smmDCommand("nep prep; nep party;");
	if (smmDTaskProblem == "" && !smmDNNepDone()) print("smmDaily: Neverending Party free turns are left; the task stays open.", "orange");
}

void smmDNPregrind() {
	int birds = 6 - get_property("_birdsSoughtToday").to_int();
	if (have_skill($skill[seek out a bird]) && birds > 0 && !use_skill($skill[seek out a bird], birds))
		print("smmDaily: only " + get_property("_birdsSoughtToday") + " of 6 birds sought; continuing", "orange");
	maximizeForItemDrop(1, $location[none]);
	if (get_property("smm.dailyGrind.incomeReport") == "true") {
		currentIncome();
		incomeCalculator();
	}
	set_property("_smm.LandPreGrindDone", "true");
}

// The Oasis grind decides for itself whether farming pays today (and keeps
// banishers for the beer lens and ghost costume grinds), so done is its flag.
void smmDNOasis() { smmDLOasis(); }

boolean smmDNBeerLensDone() { return get_property("_beerLensDrops").to_int() >= 3; }
void smmDNBeerLensWorker() { grindBeerLens(smmDLMaxPerTurnCost()); }
void smmDNBeerLens() { smmDNGrind("beerLens", "smmDNBeerLensWorker", "smmDNBeerLensDone"); }

boolean smmDNGhostCostumeDone() {
	return get_property("_smm.GotGhostCostume").to_boolean() || my_session_items($item[li'l ghost costume]) >= 1;
}
void smmDNGhostCostumeWorker() { grindGhostCostume(); }
void smmDNGhostCostume() { smmDNGrind("ghostCostume", "smmDNGhostCostumeWorker", "smmDNGhostCostumeDone"); }

boolean smmDNSpacegateDone() { return smmDNSpacegateDone(get_property("_spacegateTurnsLeft")); }
void smmDNSpacegateWorker() {
	try {
		saveAndSetProperty("choiceAdventure1251", "6");
		grindSpacegate(gkSpacegateCoordinates);
	} finally {
		restoreSavedProperty("choiceAdventure1251");
	}
}
void smmDNSpacegate() { smmDNGrind("spacegate", "smmDNSpacegateWorker", "smmDNSpacegateDone"); }

// fr.ash's own flag; the old block set it even when 'fr best' did not finish.
boolean smmDNFantasyRealmDone() { return get_property("_fantasyRealmDone").to_boolean(); }
void smmDNFantasyRealm() {
	boolean already = smmDNFantasyRealmDone();
	dailyGrindBegin("fantasyRealm");
	if (!already) {
		boolean unused = smmDCommand("fr best");
		if (smmDTaskProblem != "") { dailyGrindEnd("fantasyRealm", false); return; }
	}
	item target = get_property("_smm.frTarget").to_item();
	if (target == $item[none] && !already) print("smmDaily: fr best did not record its target in _smm.frTarget", "orange");
	if (target != $item[none]) {
		if (my_session_items(target) <= 0 && !already) print("smmDaily: no " + target + " from FantasyRealm today", "orange");
		boolean unused = cli_execute("dc top10 " + target);
	}
	dailyGrindEnd("fantasyRealm", smmDNFantasyRealmDone());
	if (!smmDNFantasyRealmDone()) print("smmDaily: FantasyRealm is not finished; the task stays open.", "orange");
}

boolean smmDNPirateRealmDone() {
	return get_property("_smm.PirateRealmDone").to_boolean() || my_session_items($item[Red Roger's reliquary]) > 0;
}
void smmDNPirateRealmWorker() { boolean unused = smmDCommand("pr short"); }
void smmDNPirateRealm() { smmDNGrind("pirateRealm", "smmDNPirateRealmWorker", "smmDNPirateRealmDone"); }

boolean smmDNDailyDungeonDone() { return get_property("dailyDungeonDone").to_boolean(); }
void smmDNDailyDungeonWorker() { grindDailyDungeon(); }
void smmDNDailyDungeon() { smmDNGrind("dailyDungeon", "smmDNDailyDungeonWorker", "smmDNDailyDungeonDone"); }

boolean smmDNDripDone() { return smmPrismDay() || get_property("drippyJuice").to_int() <= 0; }
void smmDNDripWorker() { grindDrip(); }
void smmDNDrip() { smmDNGrind("drip", "smmDNDripWorker", "smmDNDripDone"); }

// Done once the item is fetched or the whistle question was answered no.
boolean smmDNDolphinDone() {
	return get_property("dolphinItem") == "" || get_property("_smm.ShouldUseDolphinWhistleQueryDone").to_boolean();
}
void smmDNDolphin() {
	grindDolphinItem();
	if (!smmDNDolphinDone()) print("smmDaily: the dolphin item is still waiting; the task stays open.", "orange");
}

// Gingerbread City: when the sprinkles leaderboard looks winnable the city is
// left for 'gbc win' by hand, which counts as decided for today.
string kSmmDNGingerbreadKey = "_smm.daily.gingerbread";
boolean smmDNGingerbreadDone() {
	return effectiveGingerbreadCityTurns() >= 20 || get_property(kSmmDNGingerbreadKey) != "";
}
void smmDNGingerbread() {
	int [int, string] leaderboard = gingerbreadLeaderboard();
	boolean winnable = leaderboard.rank1Amount() <= 3000;
	int turns = effectiveGingerbreadCityTurns();
	if (winnable) {
		print("smmDaily: the Gingerbread City sprinkles leaderboard looks winnable (" + turns + " turns in); finish it by hand with 'gbc win'.", "orange");
		printTop10List(leaderboard);
		set_property(kSmmDNGingerbreadKey, "manual");
		return;
	}
	if (turns >= 20 || !dailyGrindMayRun("gingerbread")) return;
	if (turns == 0 && !dailyGrindConfirm("gingerbreadItems", "We can't win the Gingerbread City sprinkles leaderboard, should we grind items?", true)) {
		set_property(kSmmDNGingerbreadKey, "declined");
		return;
	}
	dailyGrindBegin("gingerbread");
	boolean ok = cli_execute("gbc items");
	dailyGrindEnd("gingerbread", ok && effectiveGingerbreadCityTurns() >= 20);
	if (!ok) print("smmDaily: 'gbc items' failed; the task stays open.", "orange");
}

// ---------------------------------------------------------------------------
// Phase 5 and 6: forced noncombats and the nightcap

void smmDNForcedNoncombats() { smmDLForcedNoncombats(); }
void smmDNBeforeOverdrunk() { smmDLBeforeOverdrunk(); }

boolean smmDNFaxDone() {
	return get_property("_photocopyUsed").to_boolean()
		|| (item_amount($item[photocopied monster]) <= 0 && !(get_clan_lounge() contains $item[deluxe fax machine]));
}
void smmDNGoodNightFax() { smmDLGoodNightFax(); }
void smmDNGoodNightSpinner() { smmDLGoodNightSpinner(); }
void smmDNGoodNightLocket() { smmDLGoodNightLocket(); }
void smmDNGoodNightDaycare() { smmDLGoodNightDaycare(); }
void smmDNGoodNightExcess() { smmDLGoodNightExcess(); }
void smmDNGoodNightAdv() { smmDLGoodNightRoute(); }
void smmDNGoodNight() { smmDLGoodNight(); }

// ---------------------------------------------------------------------------
// Phase 7

void smmDNSpend() { smmSpendRun(); }
