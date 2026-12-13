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

// Unbuyable displayable items produced in the Drip (plus any explicit smm.dailyGrind.target.drip).
boolean [item] kSmmDNDripMuseumItems = $items[
	Drip harness,
	Driplet,
	drippy snail shell,
	The Eye of the Thing in the Basement,
	drippy shield,
	The Fingernail of the Thing in the Basement,
	lustrous drippy orb,
	gory drippy orb,
	annealed drippy orb,
	drippy diadem
];

// Pure gate: consume drippy nugget / wine (5 fullness + 5 liver) only while an
// unbuyable Drip Museum rank gap remains and stored drippyJuice does not already
// cover the Drip's expected turns.
boolean smmDNDripPrepNeeded(int drippyJuice, int turnsNeeded, boolean dripRankGapActive) {
	return dripRankGapActive && turnsNeeded > 0 && drippyJuice < turnsNeeded;
}

// True when at least one unbuyable Drip Museum target still has a stored rank
// shortfall. Readiness never fetches missing rankings online.
boolean smmDNDripRankGapActive() {
	if (dailyGrindCollectionNeeded("drip")) return true;
	foreach it in kSmmDNDripMuseumItems {
		if (it == $item[none] || it.tradeable || !is_displayable(it)) continue;
		if (!smmTGIsTarget(it) || !smmMuseumStored(it)) continue;
		SmmMuseumGoal goal = smmMuseumGoal(it);
		if (goal.known && smmMuseumMissing(it, goal) > 0) return true;
	}
	return false;
}

string smmDNDripPrepReady() {
	string why = smmDLDripPrepReady();
	if (why != "") return why;
	int juice = get_property("drippyJuice").to_int();
	int needed = dailyGrindCollectionTurns("drip");
	boolean rankGap = smmDNDripRankGapActive();
	if (!smmDNDripPrepNeeded(juice, needed, rankGap)) {
		if (!rankGap) return "no unbuyable Drip Museum rank gap remains";
		return "drippyJuice (" + juice + ") already covers the Drip (" + needed + " turns)";
	}
	return "";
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

// The run stops here when smm.dailyGrind.useBanishers or highItem says so.
void smmDNHold() { smmDStopRun = smmDLHoldNow(); }

boolean smmDNScienceDone() {
	return smmDNScienceDone(have_skill($skill[Evoke Eldritch Horror]), get_property("_eldritchHorrorEvoked").to_boolean(),
		get_property("_eldritchTentacleFought").to_boolean());
}

void smmDNPregrind() {
	// Visit your Favorite Bird (50 MP, once/day) before spending up to 315 MP on 6 Seek out a Bird casts.
	if (have_skill($skill[Visit your Favorite Bird]) && get_property("yourFavoriteBird") != ""
		&& !get_property("_favoriteBirdVisited").to_boolean()
		&& !smmCast($skill[Visit your Favorite Bird], 1))
		print("smmDaily: could not cast Visit your Favorite Bird; continuing", "orange");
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

boolean smmDNSpacegateDone() { return smmDNSpacegateDone(get_property("_spacegateTurnsLeft")); }

// Gingerbread City: when the sprinkles leaderboard looks winnable the city is
// left for 'gbc win' by hand, which counts as decided for today.
string kSmmDNGingerbreadKey = "_smm.daily.gingerbread";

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
