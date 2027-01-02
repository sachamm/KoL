// Offline tests for #715: Elemental Tubs & Helletype Terminal, distance-scaled
// room EV, pickaxe pity counter, 1-banish 2-letter room scoring, passive Hell
// combat outfit, free-kill routing, and overdrunk excess Hell routing.
import <smmDailyTasks.ash>

int checks;
int failures;
void check(boolean ok, string why) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL: " + why);
	}
}

string [int] fxSinkCalls;
int [string] fxSinkBurn;
boolean fxSinkRunner(string name, string command) {
	fxSinkCalls[count(fxSinkCalls)] = name + "|" + command;
	if (!(fxSinkBurn contains name)) return false;
	int take = fxSinkBurn[name];
	if (take <= 0) return false;
	gOverdrunkTestAdventures = max(0, gOverdrunkTestAdventures - take);
	return true;
}

void testTubsAndHelletype() {
	// 1. Pairing & effect name tables
	check(smmDCLTubEffectName("sleaze") == "Waters of Cocytus"
		&& smmDCLTubEffectName("hot") == "Waters of Acheron"
		&& smmDCLTubEffectName("stench") == "Waters of Pyriphlegethon"
		&& smmDCLTubEffectName("cold") == "Waters of Lethe"
		&& smmDCLTubEffectName("spooky") == "Waters of Styx",
		"5-tub Waters of * effect names");
	check(smmDCLTubCovers("sleaze", "stench") && smmDCLTubCovers("sleaze", "hot") && !smmDCLTubCovers("sleaze", "cold"),
		"Sleaze Tub covers stench and hot only");
	check(smmDCLTubCovers("cold", "stench") && smmDCLTubCovers("cold", "sleaze") && !smmDCLTubCovers("cold", "hot"),
		"Cold Tub covers stench and sleaze only");
	check(smmDCLTubTitleElement("A Sleaze Tub") == "sleaze" && smmDCLTubTitleElement("A Pile of Hot Gems") == "",
		"tub title element parser");
	check(smmDCLTubEstResist(0.0) == 6 && smmDCLTubEstResist(770.0) == 22 && smmDCLTubEstResist(875.0) == 25 && smmDCLTubEstResist(950.0) == 25,
		"tub resistance scales monotonically from +6 to +25 on outer rim");

	SmmDCLMapRow [string] rows;
	rows["-600,600"] = new SmmDCLMapRow(1, -600, 600, 848.5, "sleaze", "abc", "The A B C", "hottub", "A Sleaze Tub", false, false, false);
	rows["100,100"] = new SmmDCLMapRow(2, 100, 100, 141.4, "cold", "abc", "The A B C", "hottub", "A Cold Tub", false, false, false);
	rows["-620,610"] = new SmmDCLMapRow(3, -620, 610, 870.0, "stench", "abc", "", "trial", "A Pile of Stench Gems", false, false, false);
	rows["-610,605"] = new SmmDCLMapRow(4, -610, 605, 859.0, "stench", "abc", "", "trial", "A Pile of Stench Gems", false, false, false);
	SmmDCLPile [int] piles;
	piles[0] = new SmmDCLPile("-620,610", "stench", 870.0, false, 38000.0, 102.0);
	piles[1] = new SmmDCLPile("-610,605", "stench", 859.0, false, 36000.0, 102.0);
	int [string] needs = { "-620,610": 51, "-610,605": 51 };
	int [string] res = { "stench": 45, "sleaze": 50 };
	boolean [string] invalid;
	boolean [string] blocked;
	SmmDCLTubPlan plan = smmDCLChooseTubFrom(rows, piles, needs, res, 0, 5000.0, 10, invalid, blocked, true, true, 0.0);
	check(plan.pos == "-600,600" && plan.effectName == "Waters of Cocytus" && !plan.isHelletype
		&& plan.unlockedPiles == 2 && plan.estBonus == 24 && round(plan.netGain) == 59000,
		"prefer stronger bath for tied gain, both stench piles net 59k");
	check(smmDCLChooseTubFrom(rows, piles, needs, res, 0, 5000.0, 1, invalid, blocked, true, true, 0.0).pos == "",
		"budget must cover setup and at least one pile");
	blocked["Waters of Cocytus"] = true;
	check(smmDCLChooseTubFrom(rows, piles, needs, res, 0, 5000.0, 10, invalid, blocked, true, false, 0.0).pos == "100,100",
		"skip pre-existing Waters and use different bath");
	clear(blocked);
	invalid["-620,610"] = true;
	rows["-610,605"].spent = true;
	check(smmDCLChooseTubFrom(rows, piles, needs, res, 0, 5000.0, 10, invalid, blocked, true, false, 0.0).pos == "",
		"spent and invalidated piles must not count");
	clear(invalid);
	rows["-610,605"].spent = false;
	check(smmDCLChooseTubFrom(rows, piles, needs, res, 0, 5000.0, 10, invalid, blocked, false, true, 0.0).pos == "",
		"no terminal without mapped unlocked POI");
	rows["-9,0"] = new SmmDCLMapRow(5, -9, 0, 9.0, "physical", "abc", "", "helletype", "The Helletype Terminal", false, false, false);
	rows["20,30"] = new SmmDCLMapRow(6, 20, 30, 36.0, "sleaze", "abc", "", "trial", "A Pile of Sleaze Gems", false, false, false);
	piles[2] = new SmmDCLPile("20,30", "sleaze", 36.0, false, 42000.0, 102.0);
	needs["20,30"] = 51;
	piles[3] = piles[2];
	plan = smmDCLChooseTubFrom(rows, piles, needs, res, 0, 5000.0, 5, invalid, blocked, false, true, 5000.0);
	check(plan.isHelletype && plan.helletypeCmd == "CRYOQUENCH" && plan.effectName == "Cool Puzz" && plan.unlockedPiles == 3
		&& round(plan.netGain) == 91000, "CRYOQUENCH covers two elements once each with an extra 5k option reserve");
	check(smmDCLHelletypeCovers("BOO", "cold") && smmDCLHelletypeCovers("BOO", "sleaze")
		&& smmDCLHelletypeCovers("PYROTECHNY", "cold") && smmDCLHelletypeCovers("PYROTECHNY", "spooky")
		&& !smmDCLHelletypeCovers("RANDOM", "hot") && !smmDCLHelletypeCovers("CRYOQUENCH", "hot"), "terminal pairs only");
	needs["-620,610"] = 56;
	check(smmDCLChooseTubFrom(rows, piles, needs, res, 2, 5000.0, 5, invalid, blocked, false, true, 0.0).unlockedPiles == 2,
		"available free resistance stacks with terminal in the report");
	needs["-620,610"] = 51;
	blocked["Cool Puzz"] = true;
	check(smmDCLChooseTubFrom(rows, piles, needs, res, 2, 5000.0, 5, invalid, blocked, false, true, 0.0).pos == "",
		"unsupported effect and free +2 to meet 51 make terminal unnecessary");
	clear(blocked);
	rows["-9,0"].spent = true;
	check(smmDCLChooseTubFrom(rows, piles, needs, res, 0, 5000.0, 5, invalid, blocked, false, true, 0.0).pos == "",
		"spent terminal has no value");
	rows["-9,0"].spent = false;
	check(smmDCLChooseTubFrom(rows, piles, needs, res, 2, 5000.0, 2, invalid, blocked, true, true, 0.0).pos == "",
		"two turns displace an accessible 42k pile, so 38k after setup loses");
	check(smmDCLChooseTubFrom(rows, piles, needs, res, 0, 21000.0, 2, invalid, blocked, true, true, 0.0).pos == "",
		"gain must strictly exceed two displaced turns");
	check(smmDCLTerminalHeld("20261227:213:77", "20261227", "77") && smmDCLTerminalHeld("20261227:77", "20261227", "77")
		&& !smmDCLTerminalHeld("20261226:213:77", "20261227", "77") && !smmDCLTerminalHeld("20261227:213:88", "20261227", "77")
		&& smmDCLTerminalHeld("uncertain", "20261227", "77"), "ascension-independent day, old marker, other player, unknown");
	string form = "<form action=\"choice.php\" method=\"post\"><input type=\"hidden\" name=\"whichchoice\" value=\"1646\">"
		+ "<input type=\"hidden\" name=\"option\" value=\"7\"><input type=\"submit\" value=\"Why not! (1 Adventure)\"></form>";
	SmmDCLMapRow tub = rows["-600,600"];
	check(smmDCLSetupOptionFrom(tub, "-600,600", 1646, tub.poiTitle, form, "", true, false) == 7, "exact 1646 tub fixture, arbitrary option");
	check(smmDCLSetupOptionFrom(tub, "-600,600", 1646, "A Meat Mound", form, "", true, false) == 0
		&& smmDCLSetupOptionFrom(tub, "-600,600", 1646, tub.poiTitle, form + form, "", true, false) == 0
		&& smmDCLSetupOptionFrom(tub, "-600,600", 1646, tub.poiTitle, form.replace_string("submit\"", "submit\" disabled"), "", true, false) == 0
		&& smmDCLSetupOptionFrom(tub, "-600,601", 1646, tub.poiTitle, form, "", true, false) == 0
		&& smmDCLSetupOptionFrom(tub, "-600,600", 1646, tub.poiTitle, form, "", false, false) == 0
		&& smmDCLSetupOptionFrom(tub, "-600,600", 1646, tub.poiTitle, form, "", true, true) == 0,
		"reject shared-ID mound, ambiguity, disabled, sibling, stale and automatic choices");
	string tf = form.replace_string("1646", "1661").replace_string("Why not!", "Press Enter")
		.replace_string("<input type=\"submit\"", "<input type=\"text\" name=\"example\"><input type=\"submit\"");
	SmmDCLMapRow t = rows["-9,0"];
	check(smmDCLSetupOptionFrom(t, "-9,0", 1661, t.poiTitle, tf, "example", true, false) == 7
		&& smmDCLSetupOptionFrom(t, "-9,0", 1661, t.poiTitle, tf, "", true, false) == 0
		&& smmDCLSetupOptionFrom(t, "-9,0", 1661, t.poiTitle, tf, "word", true, false) == 0,
		"terminal requires independently established matching field");
	// All six short-pile branches have a single report-only endpoint.
	string src = file_to_buffer("scripts/smmDailyCrimboLabyrinth.ash").to_string();
	string hook = src.substring(src.index_of("void smmDCLReportShortPile("), src.index_of("void smmDCLRunCore("));
	check(!hook.contains_text("visit_url(") && !hook.contains_text("run_choice(") && !hook.contains_text("cli_execute(")
		&& !src.contains_text("smmDCLVisitTub(") && !src.contains_text("url_encode(plan.helletypeCmd)")
		&& count(split_string(src, "smmDCLReportShortPile\\(task,")) == 7, "zero setup request sites for normal, split and overdrunk paths");
}

void testRoomEvPityAndBanish() {
	// 1. Distance-scaled gem drop rate
	check(smmDCLGemDropRate(0.0) == 0.49, "distance 0 keeps 0.49 cold-start rate");
	float spadedDist = smmDCLPosDistance("435,-589");
	float spadedRate = smmDCLGemDropRate(spadedDist);
	check(spadedDist > 732.0 && spadedDist < 733.0 && spadedRate > 0.93 && spadedRate < 0.955,
		"spaded (435,-589) distance ~732.2 has conservative gem rate ~0.94 (got " + spadedRate + ")");
	check(smmDCLGemDropRate(750.0) == 0.95 && smmDCLGemDropRate(850.0) == 0.98 && smmDCLGemDropRate(1200.0) == 0.98,
		"gem drop rate reaches 0.95 at dist 750 and caps conservatively at 0.98 at dist >= 850");

	// 2. Pickaxe pity counter EV: 300 + 20 * n
	check(round(smmDCLPickaxePityTerm(0, 2400000.0)) == 8000, "pity n=0: 2.4M / 300 = 8,000");
	check(round(smmDCLPickaxePityTerm(1, 1880000.0)) == 5875, "pity n=1: 1.88M / 320 = 5,875");
	check(round(smmDCLPickaxePityTerm(1, 1392000.0)) == 4350, "pity n=1: 1.392M / 320 = 4,350");
	check(round(smmDCLPickaxePityTerm(5, 2000000.0)) == 5000, "pity n=5: 2.0M / 400 = 5,000");
	check(round(smmDCLPickaxePityTerm(-1, 3000000.0)) == 4500 && round(smmDCLPickaxePityTerm(-1, 1500000.0)) == 3000,
		"unknown n < 0 uses safe fallback divisor 500 capped at 4,500");

	// 2b. Default crimboPickaxesDropped=-1 keeps partial logs on unknown fallback; explicit >=0 uses max(baseline, logged)
	string savedPickCfg = smmDGet("smm.daily.crimboPickaxesDropped");
	int savedAllFights = smmDCLAllFights;
	int savedPickaxes = smmDCLPickaxes;
	try {
		smmDCLAllFights = 425;
		smmDCLPickaxes = 1;
		smmDSet("smm.daily.crimboPickaxesDropped", "-1");
		check(smmDCLPickaxesDroppedNow() == -1,
			"default crimboPickaxesDropped=-1 stays on unknown fallback even with partial post-trial logs");
		smmDSet("smm.daily.crimboPickaxesDropped", "0");
		check(smmDCLPickaxesDroppedNow() == 1,
			"explicit baseline 0 combines with logged drops via max(0, 1) = 1");
		smmDSet("smm.daily.crimboPickaxesDropped", "3");
		check(smmDCLPickaxesDroppedNow() == 3,
			"explicit baseline 3 overrides smaller logged count");
	} finally {
		smmDSet("smm.daily.crimboPickaxesDropped", savedPickCfg);
		smmDCLAllFights = savedAllFights;
		smmDCLPickaxes = savedPickaxes;
	}

	// 3. 2-letter banish room detection & scoring
	check(smmDCLNonGemLetter("The Tortured Quiet Windmill") == "w"
		&& smmDCLNonGemLetter("The Unruly Sacrifice Quarry") == "s"
		&& smmDCLNonGemLetter("The Quiet Torture Undercroft") == ""
		&& smmDCLNonGemLetter("The Bestial Sacrifice Quarry") == "",
		"smmDCLNonGemLetter identifies the single non-T/Q/U letter in 2-T/Q/U rooms only");
	float dWind = smmDCLPosDistance("-570,555");
	float gNoBan = smmDCLRoomExpectedGems(2, dWind, false);
	float gBan = smmDCLRoomExpectedGems(2, dWind, true);
	check(gBan > gNoBan * 1.49 && gBan < gNoBan * 1.51, "1-banish on a 2-T/Q/U room lifts gem expectation by 1.5x (2/3 -> 100%)");

	float pickaxeEv = smmDCLPickaxePityTerm(1, 1600000.0); // 5,000
	float evWindBan = smmDCLRoomValue(0.15, 26000.0, 2, 2000.0, pickaxeEv, 0.0, dWind, true, 0.0);
	float evWindNoBan = smmDCLRoomValue(0.15, 26000.0, 2, 2000.0, pickaxeEv, 0.0, dWind, false, 0.0);
	check(evWindBan > evWindNoBan + 600.0 && evWindBan > 10000.0,
		"far 2-T/Q/U Physical Windmill with 1-banish beats unbanished and easily beats garbo baseline (EV=" + round(evWindBan) + ")");
	check(smmDCLFreeKillWorth(false, evWindBan, 4592.0, false, 0),
		"post-locket free kills route to Hell when improved EV beats garbo baseline");

	// 4. Bounded banisher selection priority
	check(smmDCLNextBanisher(true, 0, true, 0, true, 0, 5, 1000, 12000.0, 0, 5) == "Feel Hatred",
		"banisher priority 1: Feel Hatred");
	check(smmDCLNextBanisher(true, 3, true, 1, true, 0, 5, 1000, 12000.0, 1, 5) == "Snokebomb",
		"banisher priority 2: Snokebomb");
	check(smmDCLNextBanisher(true, 3, true, 3, true, 2, 5, 1000, 12000.0, 2, 5) == "Reflex Hammer",
		"banisher priority 3: Reflex Hammer");
	check(smmDCLNextBanisher(false, 0, false, 0, false, 0, 2, 5000, 12000.0, 3, 5) == "pamphlet of banishing",
		"banisher priority 4: spare pamphlet of banishing when expectedGain > price");
	check(smmDCLNextBanisher(false, 0, false, 0, false, 0, 2, 15000, 12000.0, 3, 5) == "",
		"skips pamphlet of banishing when price >= expectedGain");
	check(smmDCLNextBanisher(true, 0, true, 0, true, 0, 5, 1000, 12000.0, 5, 5) == "",
		"daily banish cap stops further banishes");
	check(smmDCLNextBanisher(true, 0, true, 0, true, 0, 5, 0, 0.0, 0, 5) == "",
		"never spends a free banisher when expectedGain <= 0");

	// 5. Pamphlet horizon bounded by remaining room cap, authorized budget, and banish duration
	check(smmDCLBanishHorizon(3, 50, 20) == 3 && smmDCLBanishHorizon(50, 4, 20) == 4
		&& smmDCLBanishHorizon(50, 50, 20) == 20 && smmDCLBanishHorizon(0, 50, 20) == 0,
		"smmDCLBanishHorizon bounds amortization by min(roomRemCap, budgetLeft, banishDuration)");
	float smallHorizonGain = (1.0 / 3.0) * smmDCLGemDropRate(800.0) * 2000.0 * smmDCLBanishHorizon(3, 50, 20);
	check(smmDCLNextBanisher(false, 0, false, 0, false, 0, 2, 5000, smallHorizonGain, 0, 5) == "",
		"skips pamphlet when remaining 3-fight horizon gain (" + round(smallHorizonGain) + ") < 5,000 pamphlet price");
	// Authorized combat budget override bounds horizon even when room has >= 20 fights left
	int savedBudOv = smmDCLCombatBudgetOverride;
	string savedCapProp = smmDGet("_smm.daily.crimboRoomCap.Windmill");
	try {
		smmDSet("_smm.daily.crimboRoomCap.Windmill", "25");
		smmDCLCombatBudgetOverride = 2;
		SmmDCLRoom windRm = new SmmDCLRoom("-570,555", "The Tortured Quiet Windmill", "physical");
		check(smmDCLBanishHorizonNow(windRm) == 2,
			"authorized combat budget override (2) bounds banish horizon even with 25 room cap");
	} finally {
		smmDCLCombatBudgetOverride = savedBudOv;
		smmDSet("_smm.daily.crimboRoomCap.Windmill", savedCapProp);
	}

	// 5b. Nonrecursive banish budget fallback (PRRT_kwDOGsSmvs7JRQjU):
	// never recurses through smmDCLPileTurnsNow / smmDCLExecutablePiles when
	// smmDCLPileTurnsCache == -1, turn split is on, crimboApprovedSinks is nonempty,
	// and both an executable pile and an unbanished 2-T/Q/U room exist.
	check(smmDCLNonRecursiveOtherBudgetFrom(50, 20, 10, 100, 10) == 40
		&& smmDCLNonRecursiveOtherBudgetFrom(100000, 5, 5, 15, 10) == 5
		&& smmDCLNonRecursiveOtherBudgetFrom(50, 60, 0, 100, 10) == 0,
		"smmDCLNonRecursiveOtherBudgetFrom bounds combat budget without reading pile supply");
	string savedSplit = smmDGet("smm.daily." + kSmmDCSwitchTurnSplit);
	string savedSinks = smmDGet("smm.daily.crimboApprovedSinks");
	string savedMapEpoch = smmDGet("_smm.crimbo.mapEpoch");
	string savedMapStatus = smmDGet("_smm.crimbo.mapStatus");
	int savedPileCache = smmDCLPileTurnsCache;
	boolean savedMapLoaded = smmDCLMapLoaded;
	boolean savedTestMode = smmDTestMode;
	SmmDCLMapRow [string] savedMap;
	foreach k, v in smmDCLMapCache savedMap[k] = v;
	float [string] savedGemVals;
	foreach k, v in smmDCLGemValues savedGemVals[k] = v;
	try {
		smmDCLMapLoaded = true;
		clear(smmDCLMapCache);
		smmDCLMapCache["-620,610"] = new SmmDCLMapRow(1, -620, 610, 870.0, "hot", "abc", "The A B C", "trial", "A Pile of Hot Gems", false, false, false);
		smmDCLMapCache["-570,555"] = new SmmDCLMapRow(2, -570, 555, 795.6, "physical", "tqw", "The Tortured Quiet Windmill", "", "", false, false, false);
		smmDCLGemValues["hot"] = 2000.0;
		smmDCLGemValues["physical"] = 2000.0;
		smmDSet("smm.daily." + kSmmDCSwitchTurnSplit, "true");
		smmDSet("smm.daily.crimboApprovedSinks", "Hell ruby:charred marionette:100:300:resale");
		smmDSet("_smm.crimbo.mapEpoch", smmDEpoch());
		smmDSet("_smm.crimbo.mapStatus", "ok");
		smmDCLPileTurnsCache = -1;
		smmDCLCombatBudgetOverride = -1;
		SmmDCLRoom windRm2 = new SmmDCLRoom("-570,555", "The Tortured Quiet Windmill", "physical");
		// Call smmDCLBanishHorizonNow with smmDTestMode=false to exercise the nonrecursive fallback directly
		smmDTestMode = false;
		int hNonRec = smmDCLBanishHorizonNow(windRm2);
		smmDTestMode = true;
		SmmDCLPile [int] execPiles = smmDCLExecutablePiles();
		check(hNonRec >= 0 && smmDCLPileTurnsCache == -1 && count(execPiles) == 1,
			"nonrecursive banish budget fallback never touches smmDCLPileTurnsCache or recurses through smmDCLExecutablePiles");
	} finally {
		smmDTestMode = savedTestMode;
		smmDCLMapLoaded = savedMapLoaded;
		smmDSet("smm.daily." + kSmmDCSwitchTurnSplit, savedSplit);
		smmDSet("smm.daily.crimboApprovedSinks", savedSinks);
		smmDSet("_smm.crimbo.mapEpoch", savedMapEpoch);
		smmDSet("_smm.crimbo.mapStatus", savedMapStatus);
		smmDCLPileTurnsCache = savedPileCache;
		clear(smmDCLMapCache);
		foreach k, v in savedMap smmDCLMapCache[k] = v;
		clear(smmDCLGemValues);
		foreach k, v in savedGemVals smmDCLGemValues[k] = v;
	}

	// 6. Banish macro guards pamphlet of banishing with hascombatitem, and free-kill scoring excludes hypothetical banishes
	check(smmDCLBanishMacro("pamphlet of banishing") == "if hascombatitem pamphlet of banishing;use pamphlet of banishing;endif;",
		"pamphlet of banishing macro checks hascombatitem before throwing");
	check(!smmDCLUseBanishForScoring(2, false, false, true)
		&& smmDCLUseBanishForScoring(2, true, false, false)
		&& smmDCLUseBanishForScoring(2, false, true, true)
		&& !smmDCLUseBanishForScoring(3, false, true, true),
		"free-kill scoring (allowNewBanish=false) credits only already-active banishes, never hypothetical ones");
}

void testPassiveOutfitAndFreeKills() {
	// 1. Familiar selection
	check(smmDCLPickCombatFamiliar(true, true, true) == "Reagnimated Gnome", "prefers Gnome + kgnee over Riftlet");
	check(smmDCLPickCombatFamiliar(true, false, true) == "Temporal Riftlet", "prefers Riftlet over bare Gnome");
	check(smmDCLPickCombatFamiliar(true, false, false) == "Reagnimated Gnome", "uses bare Gnome when no Riftlet");
	check(smmDCLPickCombatFamiliar(false, false, false) == "", "returns empty when neither passive familiar owned");

	// 2. Paid Hell fight passive spec (redReady=true -> weighted bonus < 1000; never item drop or hard +equip on optional passives)
	string paidSpec = smmDCLCombatMaxSpec("physical", false, false, "", false,
		true, true, true, true, true, true, true, true, true, true, false);
	check(paidSpec.starts_with("familiar weight") && !paidSpec.contains_text("item drop"),
		"Hell combat dresses for familiar weight, never item drop");
	check(paidSpec.contains_text("500 bonus mafia thumb ring")
		&& paidSpec.contains_text("450 bonus Everfull Dart Holster")
		&& paidSpec.contains_text("350 bonus Lucky Gold Ring")
		&& paidSpec.contains_text("300 bonus Pantsgiving")
		&& paidSpec.contains_text("250 bonus Designer Sweatpants")
		&& paidSpec.contains_text("250 bonus Buddy Bjorn")
		&& paidSpec.contains_text("250 bonus Crown of Thrones")
		&& paidSpec.contains_text("220 bonus Mr. Cheeng's spectacles")
		&& paidSpec.contains_text("180 bonus Mr. Screege's spectacles")
		&& !paidSpec.contains_text("+equip")
		&& paidSpec.contains_text("-equip familiar shackle"),
		"paid Hell spec uses weighted bonus (<1000) for all optional passives and respects shackle safety");

	// 3. Elemental room: 1000 <elem> resistance 3 max outranks all weighted passive bonuses; ELR drops Dart Holster
	string redSpec = smmDCLCombatMaxSpec("hot", false, false, "", true,
		true, false, true, true, false, true, true, true, false, false, false);
	check(!redSpec.contains_text("Everfull Dart Holster")
		&& redSpec.contains_text("220 bonus Mr. Cheeng's spectacles")
		&& redSpec.contains_text("250 bonus Designer Sweatpants")
		&& redSpec.contains_text("1000 hot resistance 3 max")
		&& !redSpec.contains_text("+equip")
		&& !redSpec.contains_text("-equip familiar shackle"),
		"elemental room keeps 1000 hot resistance 3 max ahead of weighted bonuses (no hard +equip) and drops Dart Holster when ELR active");

	// 4. Free-kill with locket + Chest X-Ray uses hard +equip ONLY for mandatory slots, weighted bonus for passives
	string fkSpec = smmDCLCombatMaxSpec("physical", true, true, "Chest X-Ray", false,
		true, true, false, true, true, true, true, true, true, true, false);
	check(fkSpec.contains_text("+equip combat lover's locket")
		&& fkSpec.contains_text("+equip Lil' Doctor&trade; bag")
		&& fkSpec.contains_text("500 bonus mafia thumb ring")
		&& fkSpec.contains_text("450 bonus Everfull Dart Holster")
		&& !fkSpec.contains_text("+equip mafia thumb ring")
		&& !fkSpec.contains_text("+equip Pantsgiving")
		&& fkSpec.contains_text("-equip Kramco Sausage-o-Matic&trade;"),
		"free-kill spec keeps hard +equip for locket & doctor bag, weighted bonus for passives, and excludes wanderers");

	// 5. Overdrunk wineglass spec keeps hard +equip for Drunkula's wineglass
	string wineSpec = smmDCLCombatMaxSpec("physical", false, false, "", true,
		true, true, false, false, false, true, true, false, false, false, true);
	check(wineSpec.contains_text("+equip Drunkula's wineglass") && !wineSpec.contains_text("+equip mafia thumb ring"),
		"overdrunk combat spec hard-equips Drunkula's wineglass and uses bonus for passives");

	// 5b. Reflex Hammer hard-equips Lil' Doctor bag and lockGnomeKgnee uses 500 bonus kgnee
	string reflexSpec = smmDCLCombatMaxSpec("hot", false, false, "Reflex Hammer", true,
		true, true, false, true, true, true, true, true, true, true, false, true);
	check(reflexSpec.contains_text("+equip Lil' Doctor&trade; bag")
		&& reflexSpec.contains_text("1000 hot resistance 3 max")
		&& reflexSpec.contains_text("500 bonus gnomish housemaid's kgnee")
		&& !reflexSpec.contains_text("+equip gnomish housemaid's kgnee")
		&& reflexSpec.contains_text("500 bonus mafia thumb ring"),
		"Reflex Hammer hard-equips Lil' Doctor bag while kgnee and passives use weighted bonus < 1000");

	// 5c. Bat Wings free flaps (#725): weighted 600 bonus on paid combats (above Buddy Bjorn 250, below elemental res 1000), excluded on free kills
	string batPaidSpec = smmDCLCombatMaxSpec("hot", false, false, "", true,
		true, true, true, true, true, true, true, true, true, true, false, true, true);
	check(batPaidSpec.contains_text("600 bonus bat wings")
		&& batPaidSpec.contains_text("1000 hot resistance 3 max")
		&& batPaidSpec.contains_text("250 bonus Buddy Bjorn")
		&& !batPaidSpec.contains_text("+equip bat wings"),
		"paid Hell combat adds 600 bonus bat wings (beating Buddy Bjorn 250 while yielding to 1000 elemental resistance)");
	string batDoneSpec = smmDCLCombatMaxSpec("physical", false, false, "", true,
		true, true, true, true, true, true, true, true, true, true, false, false, false);
	check(!batDoneSpec.contains_text("bat wings"),
		"paid Hell combat omits bat wings once flaps are exhausted or wings unavailable");
	string batFkSpec = smmDCLCombatMaxSpec("physical", true, true, "Chest X-Ray", false,
		true, true, false, true, true, true, true, true, true, true, false, false, true);
	check(!batFkSpec.contains_text("bat wings"),
		"free-kill Hell combat never requests bat wings bonus");

	// 5d. Pegasus Petasus (#816 / #822): weighted 480 bonus on paid combats (above Crown of Thrones 250, below elemental res 1000), excluded on free kills
	string petPaidSpec = smmDCLCombatMaxSpec("hot", false, false, "", true,
		true, true, true, true, true, true, true, true, true, true, false, true, true, true);
	check(petPaidSpec.contains_text("480 bonus pegasus petasus")
		&& petPaidSpec.contains_text("1000 hot resistance 3 max")
		&& petPaidSpec.contains_text("250 bonus Crown of Thrones")
		&& !petPaidSpec.contains_text("+equip pegasus petasus"),
		"#822 paid Hell combat adds 480 bonus pegasus petasus (beating Crown of Thrones 250 while yielding to 1000 elemental resistance)");
	string petFkSpec = smmDCLCombatMaxSpec("physical", true, true, "Chest X-Ray", false,
		true, true, false, true, true, true, true, true, true, true, false, false, true, true);
	check(!petFkSpec.contains_text("pegasus petasus"),
		"#822 free-kill Hell combat never requests pegasus petasus bonus");

	// 6. Bullseye is excluded from crimbo.freekills (can miss -> stranded combat) and used only in paid combat with fallback macro
	check(smmDCLNextFreeKill(false, 10000.0, 4592.0) != "Darts: Aim for the Bullseye",
		"smmDCLNextFreeKill never selects Darts: Aim for the Bullseye");
	string fightSrc = file_to_buffer("scripts/smmDailyCrimboLabyrinth.ash").to_string();
	check(!fightSrc.contains_text("skipped contains \"Darts: Aim for the Bullseye\"")
		&& fightSrc.contains_text("fightMacro = \"if hasskill \" + bullseye.to_int() + \";skill \" + bullseye.to_int() + \";endif;\" + fightMacro;"),
		"Bullseye is restricted to paid combat with the normal killing macro as fallback");

	// 7. Heartstone: BOOM costs its turn (#766), so crimbo.freekills never picks, arms or dresses for it
	check(!fightSrc.contains_text("\"Heartstone: BOOM\""), "no labyrinth code routes Heartstone: BOOM as a free kill");
	check(smmDCLNextFreeKill(true, 10000.0, 4592.0) != "Heartstone: BOOM" && smmDCLNextFreeKill(false, 10000.0, 4592.0) != "Heartstone: BOOM",
		"smmDCLNextFreeKill never selects Heartstone: BOOM");
	check(!smmDCLFreeKillMacro("Heartstone: BOOM").contains_text("7586") && !smmDCLFreeKillReadyNow("Heartstone: BOOM"),
		"there is no Heartstone: BOOM free-kill macro, and it is never ready");
	check(!smmDCLCombatMaxSpec("hot", true, true, "Heartstone: BOOM", false,
		true, true, false, true, true, true, true, true, true, true, false).contains_text("+equip Heartstone"),
		"the free-kill outfit does not force the Heartstone on");
	// (turns, adventures) of a finished room: free, paid with the thumb ring's refund, paid
	check(!smmDCLFreeKillPaidFrom(0, 0) && smmDCLFreeKillPaidFrom(1, 0) && smmDCLFreeKillPaidFrom(1, 1) && smmDCLFreeKillPaidFrom(0, 1),
		"a room is free only when neither turns nor adventures moved");
	check(!smmDCLFreeKillPaidFrom(0, -1), "adventures gained in a zero-turn win do not make it paid");
	check(smmDCLRoomLootEvFrom(6000.0, 1500.0, 0.0) == 4500.0 && smmDCLRoomLootEvFrom(6000.0, 1500.0, 200.0) == 4700.0 && smmDCLRoomLootEvFrom(1000.0, 1500.0, 0.0) == 0.0,
		"the room's modelled loot takes the pickaxe chance and heal cost back out of the EV that chose it");
	string freeLine = smmDCLFreeKillLineFrom(false, 0, 0, "Shattering Punch", "Unwashed Soul", "-578,-593", "The Gazebo", 6000.0, 4500.0, 1200.0);
	string paidLine = smmDCLFreeKillLineFrom(true, 1, 0, "Shattering Punch", "Unwashed Soul", "-578,-593", "The Gazebo", 6000.0, 4500.0, 1200.0);
	check(freeLine == "free kill (Shattering Punch) vs Unwashed Soul at -578,-593 (The Gazebo); chosen at EV 6000, Meat and items 1200 against 4500 modelled", freeLine);
	check(paidLine.starts_with("paid victory (Shattering Punch, 1 turns, 0 adventures) vs ") && !paidLine.contains_text("free kill"), paidLine);
	int paidAt = fightSrc.index_of("if (fkPaid) {");
	check(paidAt > 0 && fightSrc.substring(paidAt, paidAt + 400).contains_text("unexpected paid turn spent during free kill")
		&& fightSrc.substring(paidAt, paidAt + 400).contains_text("break;") && fightSrc.index_of("kills += 1;", paidAt) > paidAt,
		"an unexpected paid turn still stops crimbo.freekills at once, before it counts as a kill");
	string punchMacro = smmDCLFreeKillMacro("Shattering Punch");
	string steal = "if hasskill 7585;skill 7585;endif;";
	check(smmDCLFreeKillCombatMacro(punchMacro, steal, true) == steal + punchMacro
		&& smmDCLFreeKillCombatMacro(punchMacro, steal, false) == punchMacro
		&& smmDCLFreeKillCombatMacro(punchMacro, "", true) == punchMacro,
		"crimbo.freekills prepends Steal Monster's Heart only in safe physical rooms");
}

void testOverdrunkRouting() {
	// 1. Unified tiered sink generation & priority sorting against garbo (4,500) and Beach Comb (1,000):
	// high Crimbo (>=4.5k) -> garbo (4.5k) -> fallback Crimbo (>=1,001) -> Beach Comb (1k).
	OverdrunkSink [int] base;
	base[0] = new OverdrunkSink("Drunkula's wineglass (garbo)", 4500, "garbo nodiet turns=%d");
	base[1] = new OverdrunkSink("Beach Comb", 1000, "combo %d");
	OverdrunkSink [int] crimbo = smmDCLOverdrunkSinksFrom(true, 18000, 8500, true, 4500);
	OverdrunkSink [int] merged = smmMergeOverdrunkSinks(base, crimbo);
	check(count(merged) == 4
		&& merged[0].name == "Crimbo 2026 Labyrinth" && merged[0].value == 18000 && merged[0].how == "smm_crimbo_overdrunk %d 4500"
		&& merged[1].name == "Drunkula's wineglass (garbo)"
		&& merged[2].name == "Crimbo 2026 Labyrinth (fallback)" && merged[2].value == 4499 && merged[2].how == "smm_crimbo_overdrunk %d 1001"
		&& merged[3].name == "Beach Comb",
		"unified Crimbo sink partitions at garbo (4.5k) and falls back above Beach Comb (1k)");

	// 1b. roomVal (8.5k) > bestPoi (7k) > altVal (4.5k): still partitioned at 4.5k so 1.5k POIs never precede garbo
	OverdrunkSink [int] roomHigh = smmMergeOverdrunkSinks(base, smmDCLOverdrunkSinksFrom(true, 7000, 8500, true, 4500));
	check(roomHigh[0].name == "Crimbo 2026 Labyrinth" && roomHigh[0].value == 8500 && roomHigh[0].how == "smm_crimbo_overdrunk %d 4500"
		&& roomHigh[1].name == "Drunkula's wineglass (garbo)"
		&& roomHigh[2].name == "Crimbo 2026 Labyrinth (fallback)" && roomHigh[2].how == "smm_crimbo_overdrunk %d 1001",
		"roomVal > bestPoi > altVal still yields to garbo before spending <4.5k POIs");

	// 1c. Dynamic per-step selector: switches from combat to 8k POI when combat room caps out and drops to 5k
	check(smmDCLOverdrunkNextActionFrom(18000.0, 8500.0, true, 4500.0) == "poi"
		&& smmDCLOverdrunkNextActionFrom(8000.0, 8500.0, true, 4500.0) == "combat"
		&& smmDCLOverdrunkNextActionFrom(8000.0, 5000.0, true, 4500.0) == "poi"
		&& smmDCLOverdrunkNextActionFrom(1500.0, 3000.0, true, 4500.0) == ""
		&& smmDCLOverdrunkNextActionFrom(1500.0, 3000.0, false, 1001.0) == "poi",
		"dynamic overdrunk selector picks higher of POI vs combat on each step and stops below minFloor");

	// 2. Inactive or no wineglass gating
	check(count(smmDCLOverdrunkSinksFrom(false, 18000, 8500, true, 4500)) == 0,
		"inactive Crimbo emits no overdrunk sinks");
	OverdrunkSink [int] noWine = smmDCLOverdrunkSinksFrom(true, 0, 8500, false, 0);
	check(count(noWine) == 0,
		"without Drunkula's wineglass and no POIs no Crimbo sink is offered");

	// 3. End-to-end burnOverdrunkExcessFrom execution order & cutoff preservation
	string savedRunner = gOverdrunkSinkRunner;
	int savedAdv = gOverdrunkTestAdventures;
	try {
		clear(fxSinkCalls);
		clear(fxSinkBurn);
		gOverdrunkSinkRunner = "fxSinkRunner";
		gOverdrunkTestAdventures = 30;
		// High Crimbo takes 8 turns, garbo skipped (ticket guard), fallback Crimbo takes 2, Beach Comb takes 2
		fxSinkBurn["Crimbo 2026 Labyrinth"] = 8;
		fxSinkBurn["Crimbo 2026 Labyrinth (fallback)"] = 2;
		fxSinkBurn["Beach Comb"] = 2;
		int left = burnOverdrunkExcessFrom(12, merged, -1, 0);
		check(left == 0 && count(fxSinkCalls) == 4
			&& fxSinkCalls[0] == "Crimbo 2026 Labyrinth|smm_crimbo_overdrunk 12 4500"
			&& fxSinkCalls[1].starts_with("Drunkula's wineglass (garbo)|")
			&& fxSinkCalls[2] == "Crimbo 2026 Labyrinth (fallback)|smm_crimbo_overdrunk 4 1001"
			&& fxSinkCalls[3] == "Beach Comb|combo 2",
			"excess turns route through Crimbo (>=4.5k) -> skipped garbo -> Crimbo fallback (>=1,001) -> Beach Comb");

		// Cutoff cap preserved
		clear(fxSinkCalls);
		clear(fxSinkBurn);
		gOverdrunkTestAdventures = 30;
		fxSinkBurn["Crimbo 2026 Labyrinth"] = 3;
		fxSinkBurn["Crimbo 2026 Labyrinth (fallback)"] = 2;
		int cutLeft = burnOverdrunkExcessFrom(12, merged, 5, 0);
		check(cutLeft == 7 && fxSinkCalls[0] == "Crimbo 2026 Labyrinth|smm_crimbo_overdrunk 5 4500"
			&& fxSinkCalls[2] == "Crimbo 2026 Labyrinth (fallback)|smm_crimbo_overdrunk 2 1001",
			"burnMax cutoff cap limits Crimbo overdrunk sinks and reports lapsed turns");
	} finally {
		gOverdrunkSinkRunner = savedRunner;
		gOverdrunkTestAdventures = savedAdv;
	}

	// 4. Verify production callback wiring, stop-state gate, per-run reset, and ask-based overdrunk vein valuation
	check(gOverdrunkSinkRunner == "smmDTOverdrunkSinkRun" && gOverdrunkExtraSinksFn == "smmDTOverdrunkExtraSinks",
		"smmDailyTasks registers both gOverdrunkSinkRunner and gOverdrunkExtraSinksFn callbacks");
	check(smmDCLOverdrunkStopAllowsFrom("")
		&& smmDCLOverdrunkStopAllowsFrom("the best room (The A B C) is worth 3000 a fight, under 5175")
		&& smmDCLOverdrunkStopAllowsFrom("no vein is left at or above the turn value; the turns left go to garbo.final")
		&& !smmDCLOverdrunkStopAllowsFrom("HP recovery used a free rest")
		&& !smmDCLOverdrunkStopAllowsFrom("within rollover buffer"),
		"overdrunk routing reconsiders daytime economic stops while preserving safety/rollover stops");
	// 4b. Zero-turn ceiling still propagates when resuming from a permitted economic stop (PRRT_kwDOGsSmvs7JRYM6)
	string savedStop = smmDGet(kSmmDCLStopKey);
	string savedZCap = smmDGet("smm.daily.crimboZeroTurnCap");
	try {
		string econStop = "the best room (The A B C) is worth 3000 a fight, under 5175";
		smmDSet("smm.daily.crimboZeroTurnCap", "2");
		smmDSet(kSmmDCLStopKey, econStop);
		check(smmDCLOverdrunkStopAllowsFrom(smmDGet(kSmmDCLStopKey)), "economic stop permits overdrunk entry");
		// Mirrors smmDCLRunOverdrunkLabyrinth clearing entryStop inside try and restoring only if still empty
		smmDSet(kSmmDCLStopKey, "");
		smmDCLRunReset();
		boolean trip1 = smmDCLNoteVisitTurns(false);
		boolean trip2 = smmDCLNoteVisitTurns(false);
		string afterTrip = smmDGet(kSmmDCLStopKey);
		check(!trip1 && trip2 && afterTrip.contains_text("zero-turn ceiling"),
			"zero-turn ceiling sets kSmmDCLStopKey after resuming from a cleared economic stop");
		if (econStop != "" && smmDGet(kSmmDCLStopKey) == "") smmDSet(kSmmDCLStopKey, econStop);
		check(smmDGet(kSmmDCLStopKey) == afterTrip && !smmDCLOverdrunkStopAllowsFrom(smmDGet(kSmmDCLStopKey)),
			"finally preserves the new zero-turn safety stop instead of restoring the economic stop");
	} finally {
		smmDSet(kSmmDCLStopKey, savedStop);
		smmDSet("smm.daily.crimboZeroTurnCap", savedZCap);
		smmDCLRunReset();
	}
	// 4c. Mixed-element competing POI calculation includes accessible piles of other elements
	SmmDCLPile [int] mixedPiles;
	mixedPiles[0] = new SmmDCLPile("-620,610", "stench", 870.0, false, 12000.0, 102.0);
	mixedPiles[1] = new SmmDCLPile("100,200", "hot", 223.6, false, 8000.0, 40.0);
	int [string] mixedNeeds = { "-620,610": 51, "100,200": 20 };
	int [string] mixedRes = { "stench": 45, "hot": 25 };
	boolean [string] noTried;
	check(smmDCLOverdrunkAltPoiValFrom(mixedPiles, mixedNeeds, mixedRes, "-620,610", noTried, false, -1.0) == 8000.0,
		"smmDCLOverdrunkAltPoiValFrom credits accessible hot piles (need 20 <= res 25) against a short stench pile");
	boolean [string] hotTried = { "100,200": true };
	check(smmDCLOverdrunkAltPoiValFrom(mixedPiles, mixedNeeds, mixedRes, "-620,610", hotTried, false, -1.0) == -1.0,
		"once competing hot pile is tried, altPoiVal drops so the deferred 12k stench pile + tub becomes profitable");
	smmDCLZeroConsec = 49;
	smmDCLZeroRun = 149;
	smmDCLRunReset();
	check(smmDCLZeroConsec == 0 && smmDCLZeroRun == 0,
		"smmDCLRunReset clears zero-turn visit counters before overdrunk burn");
	string labSrc = file_to_buffer("scripts/smmDailyCrimboLabyrinth.ash").to_string();
	int odStart = labSrc.index_of("boolean smmDCLRunOverdrunkLabyrinth(");
	int sinksStart = labSrc.index_of("OverdrunkSink [int] smmDCLOverdrunkSinksNow()");
	check(odStart > 0 && labSrc.substring(odStart, min(length(labSrc), odStart + 1600)).contains_text("smmDCLRunReset();"),
		"smmDCLRunOverdrunkLabyrinth calls smmDCLRunReset() before burning turns");
	check(odStart > 0 && labSrc.substring(odStart, length(labSrc)).contains_text("smmDCLCanRetryWithFeelPeaceful(")
		&& labSrc.substring(odStart, length(labSrc)).contains_text("smmDCLCastFeelPeaceful()"),
		"smmDCLRunOverdrunkLabyrinth retries 1-2 res-short piles with Feel Peaceful");
	check(smmDCLCanRetryWithFeelPeaceful("resistance_short", false, 2, 10, 47, 45)
		&& !smmDCLCanRetryWithFeelPeaceful("resistance_short", false, 2, 10, 48, 45)
		&& !smmDCLCanRetryWithFeelPeaceful("resistance_short", false, 0, 10, 47, 45),
		"Feel Peaceful retry triggers for 1-2 res shortfall with remaining budget, not 3+ or 0 budget");
	check(sinksStart > 0 && labSrc.substring(sinksStart, min(length(labSrc), sinksStart + 1200)).contains_text("smmDCLGemRawAskNow("),
		"smmDCLOverdrunkSinksNow uses smmDCLGemRawAskNow matching the overdrunk vein runner");
}

void main() {
	smmDTestMode = true;
	testTubsAndHelletype();
	testRoomEvPityAndBanish();
	testPassiveOutfitAndFreeKills();
	testOverdrunkRouting();
	if (failures > 0) abort("FAIL smmDailyCrimboUpgradeTest: " + failures + " of " + checks + " checks failed");
	print("PASS smmDailyCrimboUpgradeTest: " + checks + " checks");
}
