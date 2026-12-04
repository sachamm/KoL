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

import <smmDailyRealms.ash>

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
boolean smmDNSpacegateDone(string turnsLeft) { return create_matcher("^0+$",turnsLeft).find(); }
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

// The run stops here when smm.dailyGrind.useBanishers or highItem says so.
void smmDNHold() { smmDStopRun = smmDLHoldNow(); }

// Read-only: garbageChampagneCharge() can fold the tote.
boolean smmDNChampagneDone() {
	return smmDNChampagneSpent(get_property("garbageChampagneCharge").to_int(), get_property("_garbageItemChanged").to_boolean());
}

boolean smmDNScienceDone() {
	return smmDNScienceDone(have_skill($skill[Evoke Eldritch Horror]), get_property("_eldritchHorrorEvoked").to_boolean(),
		get_property("_eldritchTentacleFought").to_boolean());
}
void smmDNScienceWorker() { grindScience(true); }

boolean smmDNNepDone() {
	return smmDNPartyDone(get_property("_neverendingPartyFreeTurns").to_int(), get_property("_questPartyFair"));
}

void smmDNPregrind() {
	int birds = 6 - get_property("_birdsSoughtToday").to_int();
	if (have_skill($skill[seek out a bird]) && birds > 0 && !smmCast($skill[seek out a bird], birds))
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

boolean smmDNGhostCostumeDone() {
	return get_property("_smm.GotGhostCostume").to_boolean() || my_session_items($item[li'l ghost costume]) >= 1;
}
void smmDNGhostCostumeWorker() { grindGhostCostume(); }

boolean smmDNSpacegateDone() { return smmDNSpacegateDone(get_property("_spacegateTurnsLeft")); }
void smmDNSpacegateWorker() {
	try {
		saveAndSetProperty("choiceAdventure1251", "6");
		grindSpacegate(gkSpacegateCoordinates);
	} finally {
		restoreSavedProperty("choiceAdventure1251");
	}
}

// fr.ash's own flag; the old block set it even when 'fr best' did not finish.
boolean smmDNFantasyRealmDone() { return get_property("_fantasyRealmDone").to_boolean(); }

boolean smmDNPirateRealmDone() {
	return get_property("_smm.PirateRealmDone").to_boolean() || my_session_items($item[Red Roger's reliquary]) > 0;
}
void smmDNPirateRealmWorker() { boolean unused = smmDCommand("pr short"); }

boolean smmDNDailyDungeonDone() { return get_property("dailyDungeonDone").to_boolean(); }
void smmDNDailyDungeonWorker() { grindDailyDungeon(); }

boolean smmDNDripDone() { return smmPrismDay() || get_property("drippyJuice").to_int() <= 0; }
void smmDNDripWorker() { grindDrip(); }

// Done once the item is fetched or the whistle question was answered no.
boolean smmDNDolphinDone() {
	return get_property("dolphinItem") == "" || get_property("_smm.ShouldUseDolphinWhistleQueryDone").to_boolean();
}

// Gingerbread City: when the sprinkles leaderboard looks winnable the city is
// left for 'gbc win' by hand, which counts as decided for today.
string kSmmDNGingerbreadKey = "_smm.daily.gingerbread";
boolean smmDNGingerbreadDone() {
	return effectiveGingerbreadCityTurns() >= 20 || get_property(kSmmDNGingerbreadKey) != "";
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
