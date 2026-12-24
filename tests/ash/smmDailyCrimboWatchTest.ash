// Plan v5 P1 (#469, #471), the second part: the Giant Vein's first-seen file,
// newest-then-farthest order and remembered misses (2.1), the zero-turn ceiling
// and no same-day retry of an unknown position (1.13), the feed share (1.14),
// the vein tool (2.3) and guard towers standing (2.6).
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

SmmDCLMapRow giant(float distance, string elem) {
	return new SmmDCLMapRow(1, 0, 0, distance, elem, "abc", "The Abc", "gembonanza", "A Giant Vein of Gems", false, false, false);
}
SmmDCLMapRow tower(string title, boolean spent, boolean fallen, boolean used) {
	return new SmmDCLMapRow(1, 0, 0, 100.0, "cold", "abc", "The Abc Def Ghi", "guardtower", title, spent, fallen, used);
}
string order(SmmDCLPile [int] piles) {
	buffer b;
	foreach i, p in piles { if (length(b) > 0) b.append(" "); b.append(p.pos); }
	return b.to_string();
}

void main() {
	smmDTestMode = true;
	clear(smmDTestProps);
	smmDCPLoaded = true;
	clear(smmDCPList);
	string today = smmGameDate();
	string yesterday = smmDCLDayBefore(today);
	string older = smmDCLDayBefore(yesterday);

	check(smmDSettingInt("crimboZeroTurnCap") == 50 && smmDSettingBool("crimboVeinTool") && smmDSettingBool("crimboGiantNewest"), "the 1.13, 2.3 and 2.1 settings ship on");
	check(smmDCLDayBefore("20261223") == "20261222" && smmDCLDayBefore("20270101") == "20261231" && smmDCLDayBefore("") == "", "the game day before");
	check(smmDCLDayAgeFrom("20261222", "20261223") == 1 && smmDCLDayAgeFrom("20261223", "20261223") == 0 && smmDCLDayAgeFrom("", "20261223") == -1, "a stamp's age in days");

	// --- 2.1: newest stamp first, farthest first within a stamp, then the rest farthest first
	SmmDCLMapRow [string] rows;
	rows["10,0"] = giant(10.0, "physical");    // today, near
	rows["0,500"] = giant(500.0, "physical");  // today, farther
	rows["900,0"] = giant(900.0, "physical");  // yesterday
	rows["0,950"] = giant(950.0, "physical");  // older
	rows["940,0"] = giant(940.0, "physical");  // never stamped
	rows["0,-20"] = giant(20.0, "hot");        // a cheaper gem, today
	clear(smmDCLGiantSeenMap);
	smmDCLGiantSeenLoaded = true;
	smmDCLGiantSeenMap["10,0"] = new SmmDCLGiantSeen(today, "", false);
	smmDCLGiantSeenMap["0,500"] = new SmmDCLGiantSeen(today, "", false);
	smmDCLGiantSeenMap["900,0"] = new SmmDCLGiantSeen(yesterday, "", false);
	smmDCLGiantSeenMap["0,950"] = new SmmDCLGiantSeen(older, "", false);
	smmDCLGiantSeenMap["0,-20"] = new SmmDCLGiantSeen(today, "", false);
	float [string] gemValues = { "physical": 1425.0, "hot": 1360.0 };
	string got = order(smmDCLPilesFrom(rows, false, gemValues));
	check(got == "0,500 10,0 900,0 0,950 940,0 0,-20", "dearest gem first; today's newest, farthest first; then yesterday's; then the rest farthest first (got " + got + ")");
	smmDTestProps["smm.daily.crimboGiantNewest"] = "false";
	got = order(smmDCLPilesFrom(rows, false, gemValues));
	check(got.starts_with("10,0 0,500 900,0 940,0 0,950 "), "crimboGiantNewest = false: nearest first, stamps ignored (got " + got + ")");
	remove smmDTestProps["smm.daily.crimboGiantNewest"];

	// --- 2.1: the seen file's upkeep, seeding, remembered misses and spentshared
	SmmDCLGiantSeen [string] seen;
	check(smmDCLSeedGiantSeenFrom(seen, rows, today) == 6 && seen["10,0"].day == yesterday && !seen["10,0"].missed, "no file: every Giant Vein in the map on disk is seeded as seen the day before");
	check(smmDCLSeedGiantSeenFrom(seen, rows, today) == 0, "a seen file already there is not seeded again");
	SmmDCLMapRow [string] next;
	next["10,0"] = giant(10.0, "physical");                 // unchanged: keeps yesterday's stamp
	next["0,500"] = giant(500.0, "hot");                    // its row changed: stamped again
	next["900,0"] = giant(900.0, "physical"); next["900,0"].spent = true; // spent: forgotten
	next["0,950"] = new SmmDCLMapRow(1, 0, 0, 950.0, "physical", "abc", "The Abc", "vein", "A Gem Vein", false, false, false); // no longer a Giant Vein
	next["5,5"] = giant(7.1, "physical");                   // new
	seen["10,0"].missed = true;
	check(smmDCLUpdateGiantSeenFrom(seen, next, today), "the seen file changed");
	check(seen["10,0"].day == yesterday && seen["10,0"].missed && seen["0,500"].day == today && !(seen contains "900,0") && !(seen contains "0,950") && seen["5,5"].day == today && (seen contains "940,0"),
		"unchanged rows keep their stamp and miss; a changed row is stamped today and its miss forgotten; spent or replaced rows are dropped; rows not in this load are kept");
	check(!smmDCLUpdateGiantSeenFrom(seen, next, today), "a second identical load changes nothing");
	boolean [string] shared = { "5,5": true };
	check(smmDCLGiantExcludeFrom(next, seen, shared, false) == 1 && next["10,0"].spent && !next["5,5"].spent, "a Giant Vein found empty is left out on later loads (the persistent used list)");
	check(smmDCLGiantExcludeFrom(next, seen, shared, true) == 1 && next["5,5"].spent, "with spentshared trusted its Giant Veins are left out too");
	check(smmDCLSharedTrustFrom(3, 0, false) && !smmDCLSharedTrustFrom(3, 1, false) && !smmDCLSharedTrustFrom(3, 0, true) && !smmDCLSharedTrustFrom(0, 0, false),
		"spentshared is trusted only after a night whose misses were all in it and whose take was not");

	// --- 2.1: a visit's bookkeeping is for Giant Veins only (PR #504 review)
	clear(smmDCLGiantSeenMap);
	smmDCLGiantSeenLoaded = true;
	clear(smmDCLSpentShared);
	smmDCLSpentShared["7,7"] = true;
	smmDCLSpentSharedLoaded = true;
	remove smmDTestProps[kSmmDCLSharedTrustKey];
	smmDCLRunReset();
	SmmDCLPile gemPile = new SmmDCLPile("7,7", "hot", 9.9, false, 100.0, 5.0);
	string note = smmDCLGiantBookkeep(gemPile, true, false, false, false); // crimboGiantNewest on, nothing taken, no turn
	check(note == "" && count(smmDCLGiantSeenMap) == 0 && smmDCLGiantMissIn == 0 && smmDCLGiantMissOut == 0,
		"a gem pile left untaken is not written to the seen file and counts no Giant Vein miss");
	smmDCLGiantMissIn = 2;
	note = smmDCLGiantBookkeep(new SmmDCLPile("8,8", "hot", 9.9, false, 100.0, 5.0), true, false, true, true);
	check(note == "" && count(smmDCLGiantSeenMap) == 0 && smmDCLGiantMissIn == 2 && smmDCLGiantMissOut == 0 && smmDGet(kSmmDCLSharedTrustKey) == "",
		"a gem pile taken outside spentshared does not make spentshared trusted");
	smmDCLRunReset();
	SmmDCLPile giantIn = new SmmDCLPile("7,7", "physical", 9.9, true, 5000.0, 0.0);
	check(smmDCLGiantBookkeep(giantIn, true, true, false, false) == "" && count(smmDCLGiantSeenMap) == 0, "a Giant Vein the outfit fell short at is not a miss");
	note = smmDCLGiantBookkeep(giantIn, true, false, false, false);
	check(note.contains_text("in spentshared: yes") && smmDCLGiantMissIn == 1 && smmDCLGiantMissOut == 0 && smmDCLGiantSeenMap["7,7"].missed,
		"a Giant Vein miss in spentshared is counted and remembered");
	note = smmDCLGiantBookkeep(new SmmDCLPile("8,8", "physical", 9.9, true, 5000.0, 0.0), true, false, true, true);
	check(note.contains_text("in spentshared: no") && smmDGet(kSmmDCLSharedTrustKey) == today && !(smmDCLGiantSeenMap contains "8,8"),
		"a Giant Vein take outside spentshared after a night of misses in it makes spentshared trusted");
	remove smmDTestProps[kSmmDCLSharedTrustKey];
	clear(smmDCLSpentShared);
	smmDCLSpentSharedLoaded = false;
	smmDCLRunReset();

	// --- 1.13: the zero-turn ceiling
	check(!smmDCLZeroCapTripFrom(50, 49, 49) && smmDCLZeroCapTripFrom(50, 50, 50) && smmDCLZeroCapTripFrom(50, 3, 150) && !smmDCLZeroCapTripFrom(0, 500, 500), "50 in a row or 150 in a run; 0 = no ceiling");
	smmDCLRunReset();
	int visits = 0;
	while (smmDGet(kSmmDCLStopKey) == "" && visits < 500) { visits += 1; smmDCLNoteVisitTurns(false); }
	check(visits == 50 && smmDGet(kSmmDCLStopKey).contains_text("zero-turn ceiling"), "a feed that marks nothing spent ends pile visiting after 50 visits (got " + visits + ")");
	remove smmDTestProps[kSmmDCLStopKey];
	smmDCLRunReset();
	visits = 0;
	while (smmDGet(kSmmDCLStopKey) == "" && visits < 500) { visits += 1; smmDCLNoteVisitTurns(visits % 40 == 0); }
	check(visits == 153 && smmDCLZeroRun == 150, "turns spent reset the run of zero-turn visits; 150 in a run still end it (got " + visits + ")");
	remove smmDTestProps[kSmmDCLStopKey];
	smmDTestProps[kSmmDCLStopKey] = "an earlier stop";
	smmDCLRunReset();
	boolean tripped = false;
	for k from 1 to 60 tripped = smmDCLNoteVisitTurns(false);
	check(tripped && smmDGet(kSmmDCLStopKey) == "an earlier stop", "once stopped, more zero-turn visits neither stop again nor replace the reason");
	remove smmDTestProps[kSmmDCLStopKey];
	smmDTestProps["smm.daily.crimboZeroTurnCap"] = "0";
	smmDCLRunReset();
	for n from 1 to 300 smmDCLNoteVisitTurns(false);
	check(smmDGet(kSmmDCLStopKey) == "", "crimboZeroTurnCap = 0: no ceiling");
	check(smmDCLUnknownRetryEligible(new SmmDCLUnknownEntry(1, 0), 5), "crimboZeroTurnCap = 0: an unknown position is retried once on a newer map, as before");
	remove smmDTestProps["smm.daily.crimboZeroTurnCap"];
	check(!smmDCLUnknownRetryEligible(new SmmDCLUnknownEntry(1, 0), 5), "an unknown position is not retried the same game day");

	// --- 1.13: smm.crimbo.unknownSeen is written once per run
	remove smmDTestProps[kSmmDCLUnknownSeenKey];
	smmDCLUnknownSeenHold();
	smmDCLNoteUnknownSeen("40,40", "hot", 6.0);
	smmDCLNoteUnknownSeen("41,41", "hot", 6.0);
	check(smmDGet(kSmmDCLUnknownSeenKey) == "" && count(smmDCLUnknownSeenNow()) == 2, "held: the run reads its own notes and writes nothing yet");
	smmDCLUnknownSeenFlush();
	check(smmDGet(kSmmDCLUnknownSeenKey).contains_text("40,40") && smmDGet(kSmmDCLUnknownSeenKey).contains_text("41,41") && !smmDCLSeenHeld, "flushed once when the run ends");
	smmDTestProps["smm.daily.crimboZeroTurnCap"] = "0";
	smmDCLUnknownSeenHold();
	check(!smmDCLSeenHeld, "crimboZeroTurnCap = 0: written on every note, as before");
	remove smmDTestProps["smm.daily.crimboZeroTurnCap"];

	// --- 1.14: the feed's share of this character's used positions
	check(smmDCLFeedSharePctFrom(100, 0) == 100 && smmDCLFeedSharePctFrom(100, 100) == 0 && smmDCLFeedSharePctFrom(200, 50) == 75 && smmDCLFeedSharePctFrom(19, 0) == -1, "the share the feed marks spent");
	check(smmDCLFeedShareLowFrom(85, "96") && !smmDCLFeedShareLowFrom(86, "96") && !smmDCLFeedShareLowFrom(0, "") && !smmDCLFeedShareLowFrom(-1, "96"), "an alert under the first night's share less 10 points");
	remove smmDTestProps[kSmmDCLFeedShareBaseKey];
	smmDCLFeedShareCheck(100, 4);
	check(smmDGet(kSmmDCLFeedShareBaseKey) == "96" && smmDGet("_smm.crimbo.feedShareLogged") == "", "the first night records the baseline and does not alert");
	smmDCLFeedShareCheck(100, 100);
	check(smmDGet("_smm.crimbo.feedShareLogged") == "", "only the day's first map load (the whole-map fetch) is checked");
	remove smmDTestProps["_smm.crimbo.feedShareChecked"]; // the next game day
	smmDCLFeedShareCheck(100, 100);
	check(smmDGet("_smm.crimbo.feedShareLogged") == smmDEpoch(), "a feed that marks none of them spent alerts (22 Dec)");

	// --- 2.3: the vein tool
	item digpick = "Mer-kin digpick".to_item();
	item mattock7 = "7-Foot Dwarven mattock".to_item();
	item cyber = "cyber-mattock".to_item();
	item war = "dwarvish war mattock".to_item();
	check(digpick != $item[none] && mattock7 != $item[none] && cyber != $item[none] && war != $item[none], "the four vein tools are known items");
	boolean [item] two = { war: true, cyber: true };
	boolean [item] all = { war: true, cyber: true, mattock7: true, digpick: true };
	boolean [item] none;
	check(smmDCLVeinToolFrom(two) == cyber && smmDCLVeinToolFrom(all) == digpick && smmDCLVeinToolFrom(none) == $item[none], "the first owned tool in the plan's order: Mer-kin digpick, 7-Foot Dwarven mattock, cyber-mattock, dwarvish war mattock");
	smmDTestProps["smm.daily.crimboVeinTool"] = "false";
	check(smmDCLVeinPrep() == "", "crimboVeinTool = false: veins are mined as dressed");
	remove smmDTestProps["smm.daily.crimboVeinTool"];

	// --- 2.6: guard towers standing
	SmmDCLMapRow [string] tmap;
	tmap["-520,406"] = tower("Twoer", false, false, false);
	tmap["1,1"] = tower("Fallen", false, true, false);
	tmap["2,2"] = tower("Fought", false, false, true);
	tmap["3,3"] = tower("Spent", true, false, false);
	tmap["4,4"] = tower("", false, false, false);
	tmap["5,5"] = giant(7.1, "physical");
	string [int] standing = smmDCLStandingTowersFrom(tmap);
	check(count(standing) == 2 && standing[0] == "The Abc Def Ghi at 4,4" && standing[1] == "Twoer at -520,406",
		"only towers not fallen, not fought and not spent stand; a tower with no title is named by its room");
	SmmDCLMapRow [string] empty;
	check(count(smmDCLStandingTowersFrom(empty)) == 0, "no map, no tower");

	clear(smmDCLGiantSeenMap);
	smmDCLGiantSeenLoaded = false;
	smmDCPLoaded = false;
	smmDTestMode = false;
	if (failures == 0) print("PASS smmDailyCrimboWatchTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboWatchTest: " + failures + " of " + checks);
}
