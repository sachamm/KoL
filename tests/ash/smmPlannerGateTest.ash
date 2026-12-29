// Every call site routed through the planner in #556: another owner's hold
// refuses it before the action, and without one the action is the same as
// before. The call sites are the production ones (tests/smmdaily-tests.sh
// extracts them); smmPlannerGateFake.ash records the actions they take.
// Logged out, every live pool is unknown, so a hold of one unit refuses all.
import <smmPlannerGateUnderTest.ash>

int checks;
int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }

void hold(string entry) {
	gatePrefs["smmPlanner.reservations"] = entry;
	gatePrefs["smmPlanner.reservationEpoch"] = smmRPEpoch();
}

void runSite(string site) {
	switch (site) {
		case "prank": gt_timespinner_prank("nobody"); return;
		case "wayback": gt_burnTimeSpinnerWayBackInTime(); return;
		case "farfuture": gt_farFuture(); return;
		case "genie": gt_burnGenieWishes($item[none], "pony"); return;
		case "freeuse": gt_burnFreeUseItems(); return;
		case "nuns": gt_burnNuns(); return;
		case "rests": gt_burnFreeRests(); return;
		case "freemp": gt_burnFreeMP(); return;
		case "slime": gt_prepForSlimeTube(40, false, true); return;
		case "latte": gt_lastLatte(); return;
		case "meatwish": gt_meatWish(100); return;
		case "itemwish": gt_itemWish(100); return;
		case "sneak": gt_sneakNextTurn(1000000); return;
		case "rocket": gateNote(gt_startFight($monster[swarm of scarab beatles])); return;
		case "seal": gt_grindSeal($item[figurine of an ancient seal]); return;
		case "kills": gt_burnInstaKills(); return;
		case "turn": gateNote(gt_runTurn("fight.php", "skill Shattering Punch;")); return;
		case "camera": gateNote("copies " + gt_grindBackupCamera($location[Noob Cave], 1, $monster[none], false)); return;
		case "labcure": gt_freeKillCure(); return;
		case "towercure": gateNote("cured " + gt_towerCure()); return;
		case "towerprep": gateNote("prep " + gt_smmDGTPrep("physical")); return;
		case "labfight": gateNote("fight " + gt_smmDCLFight(new SmmDCLRoom("1,1", "Test Room", "physical"), smmDCLMacro())); return;
		case "labmood": gateNote("mood " + gt_smmSpendMood()); return;
		case "house": gt_houseMood(); return;
		case "jellyquote": gateNote("usable " + gt_smmSpendNPCQuote().usable); return;
		case "jellybuy": {
			SmmSpendNPCOffer offer;
			boolean bought = gt_smmSpendNPCBuy(offer, $item[none], false, true, 0, 0);
			return;
		}
		case "crafting": gt_setupCrafting(); return;
		case "waterbed": gt_waterbed(); return;
	}
	abort("smmPlannerGateTest: no call site " + site);
}

// The actions a call site takes under a hold ("" for none).
string actions(string site, string held) {
	gateLog = "";
	gateCasts = 0;
	gateAborted = false;
	hold(held);
	runSite(site);
	hold("");
	gateAborted = false;
	if (gateCasts > 0) gateNote("casts " + gateCasts);
	return gateLog;
}

int times(string text, string part) {
	int found;
	int at = text.index_of(part);
	while (at >= 0) {
		found += 1;
		at = text.index_of(part, at + part.length());
	}
	return found;
}

// Any reservation swaps the native mood for the bounded one; nothing else may differ.
string nativeMood(string log) { return log.replace_string("bounded mood", "cli mood execute"); }

// `want` is taken `n` times without a hold, and never under one.
void checkSite(string site, string pool, string want, int n) {
	string free = actions(site, "");
	check(times(free, want) == n, site + ": without a hold \"" + want + "\" happens " + n + " times, got: " + free);
	check(nativeMood(actions(site, pool + ",legacy,1")) == free, site + ": the caller's own hold changes nothing");
	// (the guard may add a separator to a macro it lets through)
	if (!want.starts_with("combat ")) check(nativeMood(actions(site, "bat.swoop,quest,1")) == free, site + ": a hold on another pool changes nothing");
	string held = actions(site, pool + ",quest,5000");
	check(times(held, want) == 0, site + ": another owner's " + pool + " refuses it, got: " + held);
}

void testGates() {
	hold("");
	check(gt_smmGateUses("genie.wishes", 3) == 3 && gt_smmGateUses("genie.wishes", 0) == 0 && gt_smmGateUses("genie.wishes", -2) == 0, "no hold: every use asked for, and none for a non-positive ask");
	check(gt_smmGateBuffTurns("monkey.wishes", 100, 10, 30) == 100 && gt_smmGateBuffTurns("monkey.wishes", 10, 40, 30) == 10, "no hold: the turns asked for");
	string macro = "if hasskill 7449;skill 7449;endif;";
	check(gt_smmGateMacro(macro) == macro && gt_smmGateFightProblem(macro, 1000000) == "", "no hold: the macro is untouched and MP is not checked");

	hold("genie.wishes,quest,1");
	check(gt_smmGateUses("genie.wishes", 3) == 0 && gt_smmGateUses("mp.nuns", 3) == 3, "a hold limits its own pool only");
	check(!gt_smmGateMay("genie.wishes", "a test") && gt_smmGateMay("mp.nuns", "a test"), "smmGateMay follows smmGateUses");
	gatePrefs["smmPlanner.owner"] = "quest";
	check(gt_smmGateUses("genie.wishes", 3) == 3, "the owner of the hold may spend it");
	gatePrefs["smmPlanner.owner"] = "";
	gatePrefs["smmPlanner.reservationEpoch"] = "20000101:0";
	check(gt_smmGateUses("genie.wishes", 3) == 3, "a hold of another day does not count");
	hold("monkey.wishes,quest,1");
	check(gt_smmGateBuffTurns("monkey.wishes", 100, 10, 30) == 10, "a hold leaves the turns already active");

	SmmRPResource [string] pools;
	pools["genie.wishes"] = new SmmRPResource("wishes", 3, true, "");
	SmmRPReservation [int] one;
	one[0] = new SmmRPReservation("genie.wishes", "quest", 1);
	int [string] cost;
	cost["genie.wishes"] = 1;
	check(smmRPAllowedUses(3, cost, "legacy", pools, one) == 2, "a hold on one of three wishes leaves two");

	// MP: the guard goes before each cast, and the fight is refused up front
	hold("mp.current,quest,50");
	string guarded = gt_smmGateMacro(macro);
	check(guarded.contains_text("abort mpbelow " + (50 + mp_cost($skill[none] == "7449".to_skill() ? $skill[none] : "7449".to_skill()))) || mp_cost("7449".to_skill()) == 0, "a held MP floor precedes the cast: " + guarded);
	check("7449".to_skill() != $skill[none] && !guarded.starts_with(gt_kSmmGateRefusal), "a skill named by number is recognized");
	check(gt_smmGateMacro("consult_function") == "consult_function", "text without a semicolon names a function and is untouched");
	gateMp = 60;
	check(gt_smmGateFightProblem("attack;", 0) == "" && gt_smmGateFightProblem("attack;", 10) == "" && gt_smmGateFightProblem("attack;", 11) != "", "a fight may use the MP above the hold and no more");
	gateMp = 50;
	check(gt_smmGateFightProblem("skill Saucegeyser;", 0) != "", "the macro's own casts count as MP needed");
	gateMp = 5000;
	hold("shattering.kills,quest,1");
	check(gt_smmGateMacro("skill Shattering Punch;").starts_with(gt_kSmmGateRefusal) && gt_smmGateFightProblem("skill Shattering Punch;", 0).starts_with("Resource planner:"), "a held daily skill refuses the macro");
	gateLog = "";
	string page = gt_smmGateRunCombat("skill Shattering Punch;");
	check(gateLog.starts_with("aborted abort Resource planner:") && !gateLog.contains_text("combat"), "a refused macro is never submitted");
	gateAborted = false;

	hold("organ.spleen,quest,3");
	gatePrefs["_freePillKeeperUsed"] = "";
	check(!gt_smmGateCommand("chew stench jelly") && !gt_smmGateCommand("chew 1 stench jelly"), "a held spleen refuses a sneak jelly, with or without a count");
	check(gt_smmGateCommand("pillkeeper noncombat"), "the day's free pill costs no spleen");
	gatePrefs["_freePillKeeperUsed"] = "true";
	check(!gt_smmGateCommand("pillkeeper noncombat"), "a held spleen refuses a paid pill");
	check(gt_smmGateCommand("aprilband play tuba") && gt_smmGateCommand("cast Cincho: Fiesta Exit") && gt_smmGateCommand(""), "commands that use no spleen pass");
	hold("cinch.points,quest,60");
	check(!gt_smmGateCommand("cast Cincho: Fiesta Exit") && !gt_smmGateCommand("cast 1 Cincho: Fiesta Exit") && gt_smmGateCommand("chew stench jelly"), "held Cinch refuses Fiesta Exit only");
	hold("");
	check(gt_smmGateCommand("cast Cincho: Fiesta Exit") && gt_smmGateCommand("chew stench jelly") && gt_smmGateCommand("pillkeeper noncombat"), "no hold: every sneak command passes");
}

void testSites() {
	gatePrefs["_timeSpinnerMinutesUsed"] = "8";
	checkSite("prank", "time.minutes", "cli timespinner prank", 1);
	checkSite("wayback", "time.minutes", "visit /inv_use.php?which=3&pwd&whichitem=9104", 2);
	gatePrefs["_timeSpinnerReplicatorUsed"] = "false";
	checkSite("farfuture", "time.minutes", "cli FarFuture food", 1);

	gatePrefs["_genieWishesUsed"] = "0";
	checkSite("genie", "genie.wishes", "cli genie item pony", 3);
	gatePrefs["_monkeyPawWishesUsed"] = "5";
	checkSite("freeuse", "genie.wishes", "cli genie item pony", 3);
	gatePrefs["_genieWishesUsed"] = "3";
	gatePrefs["_monkeyPawWishesUsed"] = "0";
	checkSite("freeuse", "monkey.wishes", "cli monkeypaw effect Frosty", 1);
	checkSite("meatwish", "monkey.wishes", "cli monkeypaw effect Frosty", 1);
	checkSite("itemwish", "monkey.wishes", "cli monkeypaw effect Frosty", 1);
	string free = actions("meatwish", "");
	check(gateBuffTurns == 100, "the Frosty request keeps its turns without a hold, got " + gateBuffTurns);

	gatePrefs["nunsVisits"] = "1";
	gatePrefs["sidequestNunsCompleted"] = "fratboy";
	gatePrefs["timesRested"] = "1";
	gatePrefs["_eternalCarBatteryUsed"] = "true";
	checkSite("nuns", "mp.nuns", "cli nuns", 2);
	checkSite("rests", "rest.free", "cli camp rest", 2);
	checkSite("freemp", "mp.nuns", "cli nuns", 2);
	checkSite("freemp", "rest.free", "cli camp rest", 2);

	checkSite("slime", "organ.spleen", "cli synthesize Synthesis: Strong", 1);
	checkSite("latte", "latte.refills", "cli latte refill", 1);
	gateSneak = new PriorityRecord("cast Cincho: Fiesta Exit", "", "");
	checkSite("sneak", "cinch.points", "cli cast Cincho: Fiesta Exit", 1);
	gateSneak = new PriorityRecord("chew stench jelly", "", "");
	checkSite("sneak", "organ.spleen", "cli chew stench jelly", 1);

	checkSite("rocket", "color.yellow", "throw yellow rocket", 1);
	check(actions("rocket", "color.yellow,quest,1").contains_text("ordinary fight"), "with yellow held the beetles get the ordinary fight");
	check(actions("camera", "camera.copies,quest,1") == "copies 0\n", "held camera copies end the camera pass with no fight");
	check(actions("camera", "") == "copies 1\n" && gt_smmBackupCopiesFree() == 11, "without a hold the camera pass goes on to its target check with every copy");

	// raw macros: the text sent without a hold is the text the site wrote
	checkSite("seal", "mp.current", "combat skill Lunging Thrust-Smack;\n", 1);
	check(actions("seal", "mp.current,quest,5000") == "", "a refused seal fight is not started");
	gatePrice = 0;
	check(actions("seal", "").contains_text("combat"), "a figurine no shop sells is used when one is spare");
	gateSpare = false;
	check(actions("seal", "") == "", "a reserved figurine no shop sells starts no fight");
	gatePrice = 100;
	check(actions("seal", "").contains_text("combat"), "a shop figurine is not held back");
	gateSpare = true;
	checkSite("kills", "shattering.kills", "combat pickpocket; pickpocket; skill Shattering Punch\n", 1);
	check(!actions("kills", "shattering.kills,quest,1").contains_text("visit"), "a refused free kill leaves the drum machine unused");
	checkSite("turn", "shattering.kills", "combat skill Shattering Punch;\n", 1);
	gatePrefs["timesRested"] = smmDGet("_smm.daily.crimboRested");
	checkSite("labfight", "mp.current", "combat " + smmDCLDefaultMacro() + "\n", 1);
	string refused = actions("labfight", "mp.current,quest,5000");
	check(refused.contains_text("stop Resource planner:") && !refused.contains_text("visit"), "a refused Labyrinth fight stops softly before the room, got: " + refused);
	check(actions("towerprep", "").contains_text("prep \n"), "without a hold the tower prep passes, got: " + actions("towerprep", ""));
	check(actions("towerprep", "mp.current,quest,5000").contains_text("prep Resource planner:"), "held MP stops the tower fight at its prep");
	check(gt_smmDCLFreeKillHeld("Shattering Punch", "skill Shattering Punch;") == false, "no hold: a Crimbo free kill is not skipped");
	hold("shattering.kills,quest,1");
	check(gt_smmDCLFreeKillHeld("Shattering Punch", smmDCLFreeKillMacro("Shattering Punch")), "a held free kill is skipped before the room");
	check(!gt_smmDCLFreeKillHeld("shadow brick", smmDCLFreeKillMacro("shadow brick")), "a free kill from another pool is not");
	hold("heart.kill,quest,1");
	check(gt_smmDCLFreeKillHeld("Heartstone: BOOM", "if hasskill 7586;skill 7586;endif;"), "a macro that would spend a held Heartstone: BOOM is refused");
	check(!gt_smmDCLFreeKillHeld("Shattering Punch", smmDCLFreeKillMacro("Shattering Punch")), "holding heart.kill does not block Shattering Punch");
	hold("");

	// Tongue of the Walrus
	gateBeaten = true;
	checkSite("labcure", "mp.current", "casts 1", 1);
	checkSite("towercure", "mp.current", "casts 1", 1);
	checkSite("towerprep", "mp.current", "casts 1", 1);
	gateBeaten = false;
	gateCasts = 0;
	check(!gt_smmTryBuffCast($skill[incredible self-esteem]) && gateCasts == 1, "no hold: incredible self-esteem reaches the cast");
	hold("mp.current,quest,5000");
	gateCasts = 0;
	check(!gt_smmTryBuffCast($skill[incredible self-esteem]) && gateCasts == 0, "held MP refuses incredible self-esteem");
	hold("");

	// moods: the native mood runs only while nothing is reserved
	checkSite("labmood", "mp.current", "cli mood execute", 1);
	checkSite("house", "mp.current", "cli mood execute", 1);
	check(actions("house", "") == "cli mood execute\ncli burn extra\n" && actions("house", "mp.current,quest,5000") == "bounded mood\n", "held MP also stops \"burn extra\"");

	// items
	checkSite("jellyquote", "organ.spleen", "usable true", 1);
	checkSite("jellybuy", "organ.spleen", "plan jelly=true", 1);
	gatePrefs["hasRange"] = "false";
	gatePrefs["hasCocktailKit"] = "false";
	check(actions("crafting", "") == "use " + $item[Dramatic&trade; range] + "\nuse " + $item[Queue Du Coq cocktailcrafting kit] + "\n", "the range and kit go through museumSafeUse, got: " + actions("crafting", ""));
	check(actions("waterbed", "") == "use saltwaterbed\n", "the saltwaterbed goes through museumSafeUse");
}

// A hold on part of a pool leaves the rest, at the cost of each use.
void testPartialHolds() {
	gateLive = true;
	gatePrefs["_timeSpinnerMinutesUsed"] = "6";
	check(times(actions("wayback", "time.minutes,quest,2"), "whichitem=9104") == 2, "4 minutes left with 2 held: 2 Way Back in Time fights of 1 minute");
	check(gatePrefs["_timeSpinnerMinutesUsed"] == "8", "the 2 held minutes are left");
	gatePrefs["_timeSpinnerMinutesUsed"] = "6";
	check(times(actions("wayback", ""), "whichitem=9104") == 4, "without a hold all 4 are fought");
	gatePrefs["_timeSpinnerReplicatorUsed"] = "false";
	gatePrefs["_timeSpinnerMinutesUsed"] = "6";
	check(actions("farfuture", "time.minutes,quest,2").contains_text("FarFuture food"), "the replicator's 2 minutes fit beside 2 held of 4");
	check(actions("farfuture", "time.minutes,quest,3") == "", "but not beside 3 held of 4");
	check(actions("prank", "time.minutes,quest,3") != "" && actions("prank", "time.minutes,quest,4") == "", "a prank needs 1 free minute");

	gatePrefs["_genieWishesUsed"] = "0";
	check(times(actions("genie", "genie.wishes,quest,1"), "cli genie") == 2, "one of 3 wishes held leaves 2");
	gatePrefs["nunsVisits"] = "0";
	check(times(actions("nuns", "mp.nuns,quest,1"), "cli nuns") == 2, "one of 3 nuns visits held leaves 2");
	gatePrefs["timesRested"] = "0";
	check(times(actions("rests", "rest.free,quest,2"), "cli camp rest") == 1, "2 of 3 free rests held leaves 1");
	string log = actions("freemp", "mp.nuns,quest,2;rest.free,quest,1");
	check(times(log, "cli nuns") == 1 && times(log, "cli camp rest") == 2, "each pool keeps its own hold, got: " + log);
	gatePrefs["_monkeyPawWishesUsed"] = "0";
	log = actions("meatwish", "monkey.wishes,quest,4");
	check(gateBuffTurns == 30, "4 of 5 monkey wishes held leaves one wish of Frosty, got " + gateBuffTurns);
	hold("camera.copies,quest,4");
	check(gt_smmBackupCopiesFree() == 7, "4 of 11 camera copies held leaves 7");
	hold("");
	gateLive = false;
}

void main() {
	// The extracted fight ends at the fake combat call, without a result to journal.
	smmDTestMode = true;
	string adapter = smmRPCastAdapter;
	try {
		gatePrefs["smmPlanner.owner"] = "";
		smmRPCastAdapter = "gateCast";
		testGates();
		testSites();
		testPartialHolds();
	} finally {
		smmRPCastAdapter = adapter;
	}
	if (failures > 0) abort("smmPlannerGateTest: " + failures + " of " + checks + " checks failed");
	print("PASS smmPlannerGateTest: " + checks + " checks");
}
