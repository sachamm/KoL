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
	check(smmDCLGiantExcludeFrom(next, seen, shared, false, today) == 1 && next["10,0"].spent && !next["5,5"].spent, "a Giant Vein found empty is left out on later loads (the persistent used list)");
	check(smmDCLGiantExcludeFrom(next, seen, shared, true, today) == 1 && next["5,5"].spent, "with spentshared trusted its Giant Veins are left out too");

	// --- #504 review follow-ups: two misses, prune, seeding once, spentshared staleness
	SmmDCLGiantSeen [string] ms;
	smmDCLGiantNoteMissFrom(ms, "1,1", "s", yesterday);
	check(ms["1,1"].misses == 1 && !ms["1,1"].missed && ms["1,1"].missDay == yesterday, "one miss is counted, not yet permanent");
	check(smmDCLGiantMissExcludedFrom(ms["1,1"], yesterday) && !smmDCLGiantMissExcludedFrom(ms["1,1"], today), "one miss leaves the row out for the rest of that game day only");
	smmDCLGiantNoteMissFrom(ms, "1,1", "s", yesterday);
	check(ms["1,1"].misses == 1 && !ms["1,1"].missed, "a second miss the same game day is not a second miss");
	smmDCLGiantNoteMissFrom(ms, "1,1", "s", today);
	check(ms["1,1"].misses == 2 && ms["1,1"].missed && smmDCLGiantMissExcludedFrom(ms["1,1"], smmDCLDayBefore("20991231")), "a miss on a second day makes it permanent");
	SmmDCLGiantSeen [string] legacy;
	legacy["2,2"] = new SmmDCLGiantSeen(older, "s", true); // a row written before the two-miss rule
	legacy["3,3"] = new SmmDCLGiantSeen(older, "s", true, 2, older, false);
	smmDCLGiantSeenNormalizeFrom(legacy);
	check(legacy["2,2"].misses == 1 && !legacy["2,2"].missed && !smmDCLGiantMissExcludedFrom(legacy["2,2"], today) && legacy["3,3"].missed,
		"an old remembered miss counts as one: tried again, and a second miss keeps it out; a two-miss row stays out");
	SmmDCLMapRow [string] whole;
	whole["10,0"] = giant(10.0, "physical");
	whole["0,500"] = new SmmDCLMapRow(1, 0, 0, 500.0, "physical", "abc", "The Abc", "", "", false, false, false);
	SmmDCLGiantSeen [string] pr;
	pr["10,0"] = new SmmDCLGiantSeen(today, "s");
	pr["0,500"] = new SmmDCLGiantSeen(today, "s");
	pr["77,77"] = new SmmDCLGiantSeen(older, "s");
	SmmDCLMapRow [string] noRows;
	check(smmDCLPruneGiantSeenFrom(pr, noRows) == 0 && count(pr) == 3, "an empty map (a failed read) prunes nothing");
	check(smmDCLPruneGiantSeenFrom(pr, whole) == 1 && !(pr contains "77,77") && (pr contains "0,500"), "a position gone from the map leaves the seen file; one still on the map stays");
	remove smmDTestProps[kSmmDCLGiantSeededKey];
	smmDCLGiantSeedPending = false;
	SmmDCLGiantSeen [string] sd;
	check(smmDCLGiantSeedStep(sd, rows, today) == 6 && smmDGet(kSmmDCLGiantSeededKey) == today && !smmDCLGiantSeedPending, "the first seeding stamps the map on disk and is recorded");
	clear(sd);
	check(smmDCLGiantSeedStep(sd, rows, today) == 0 && count(sd) == 0, "a seen file that has since emptied is not seeded again");
	remove smmDTestProps[kSmmDCLGiantSeededKey];
	SmmDCLMapRow [string] noDisk;
	check(smmDCLGiantSeedStep(sd, noDisk, today) == 0 && smmDCLGiantSeedPending && smmDGet(kSmmDCLGiantSeededKey) == "", "no map on disk: the first fetch is stamped instead");
	check(smmDCLGiantStampDayFrom(true, today) == yesterday && smmDCLGiantStampDayFrom(false, today) == today, "a pending seed stamps the first fetch as seen the day before");
	check(!smmDCLGiantSeedPendingFrom(true, 0) && smmDCLGiantSeedPendingFrom(true, 20000) && !smmDCLGiantSeedPendingFrom(false, 20000), "an empty first read leaves the seed pending for the next map");
	smmDCLGiantSeedPending = false;
	sd["4,4"] = new SmmDCLGiantSeen(older, "s");
	check(smmDCLGiantSeedStep(sd, rows, today) == 0 && count(sd) == 1 && smmDGet(kSmmDCLGiantSeededKey) == today, "a seen file from before the marker is kept and marks seeding done");
	remove smmDTestProps[kSmmDCLGiantSeededKey];
	SmmDCLGiantSeen [string] st;
	SmmDCLMapRow [string] sm;
	sm["6,6"] = giant(6.0, "physical");
	sm["8,8"] = giant(8.0, "physical");
	boolean [string] sh = { "6,6": true, "8,8": true }; // this load's spentshared
	boolean [string] shBefore = { "6,6": true };         // the load before: 6,6 was already listed
	smmDCLUpdateGiantSeenFrom(st, sm, today, sh, shBefore);
	check(st["6,6"].sharedStale && !st["8,8"].sharedStale, "a vein at a position listed on the load before is a respawn (stale); one listed only from its first load is not (agy pre-review)");
	check(smmDCLGiantExcludeFrom(sm, st, sh, true, today) == 1 && !sm["6,6"].spent && sm["8,8"].spent,
		"trusted spentshared leaves out a new vein others emptied before this character saw it, not a respawn");
	sm["8,8"].spent = false;
	boolean [string] shNone;
	check(!smmDCLUpdateGiantSeenFrom(st, sm, today, shNone, sh) && st["6,6"].sharedStale, "an empty list (a missing file or an answer without it) clears no stale mark (#528 review)");
	boolean [string] shOther = { "9,9": true };
	check(smmDCLUpdateGiantSeenFrom(st, sm, today, shOther, sh) && !st["6,6"].sharedStale, "the stale mark clears once a load shows the position out of the list");
	boolean [string] sh6 = { "6,6": true };
	check(smmDCLGiantExcludeFrom(sm, st, sh6, true, today) == 1 && sm["6,6"].spent, "a listing that comes after that leaves the vein out");
	SmmDCLGiantSeen [string] st2;
	SmmDCLMapRow [string] sm2;
	sm2["6,6"] = giant(6.0, "physical");
	smmDCLUpdateGiantSeenFrom(st2, sm2, today, shNone, shBefore);
	check(!st2["6,6"].sharedStale, "listed on the load before but out of the list when the vein appears: not stale");
	check(smmDCLGiantExcludeFrom(sm2, st2, sh6, true, today) == 1 && sm2["6,6"].spent, "so a later listing (others emptied it) leaves it out");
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
	check(note.contains_text("in spentshared: yes") && smmDCLGiantMissIn == 1 && smmDCLGiantMissOut == 0 && smmDCLGiantSeenMap["7,7"].misses == 1 && smmDCLGiantSeenMap["7,7"].missDay == today && !smmDCLGiantSeenMap["7,7"].missed,
		"a Giant Vein miss in spentshared is counted and remembered for today (permanent after a second day's)");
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
	check(smmDCLFeedShareLowFrom(85, "96") && !smmDCLFeedShareLowFrom(86, "96") && !smmDCLFeedShareLowFrom(-1, "96") && !smmDCLFeedShareLowFrom(50, ""), "an alert under the baseline less 10 points");
	check(smmDCLFeedShareLowFrom(0, "") && smmDCLFeedShareLowFrom(9, "") && !smmDCLFeedShareLowFrom(10, "") && smmDCLFeedShareLowFrom(5, "3"), "an alert under 10% whatever the baseline (#504 review: a first night already broken)");
	check(smmDCLFeedShareBaseNextFrom(96, "") == "96" && smmDCLFeedShareBaseNextFrom(40, "96") == "96" && smmDCLFeedShareBaseNextFrom(98, "96") == "98" && smmDCLFeedShareBaseNextFrom(-1, "96") == "96" && smmDCLFeedShareBaseNextFrom(90, "2") == "90",
		"the baseline is the first night's share, raised by any higher night's");
	SmmDCLMapRow [string] fm;
	boolean [string] fu;
	boolean [string] fe;
	for n from 1 to 30 { string p = n + ",9"; fm[p] = giant(n.to_float(), "physical"); fm[p].poiKey = "vein"; fu[p] = true; if (n <= 3) fm[p].spent = false; else fm[p].spent = true; }
	for n from 31 to 40 { string p = n + ",9"; fm[p] = giant(n.to_float(), "physical"); fm[p].poiKey = "trial"; fu[p] = true; fe[p] = true; }
	SmmDCLFeedShare fs = smmDCLFeedShareFrom(fm, fu, fe);
	check(fs.inMap == 30 && fs.stillOpen == 3 && smmDCLFeedSharePctFrom(fs.inMap, fs.stillOpen) == 90, "a pile that gave nothing twice is left out of the feed share: 27 of 30 taken, not 27 of 40 (got " + fs.inMap + "/" + fs.stillOpen + ")");
	remove smmDTestProps[kSmmDCLFeedShareBaseKey];
	smmDCLFeedShareCheck(100, 4);
	check(smmDGet(kSmmDCLFeedShareBaseKey) == "96" && smmDGet("_smm.crimbo.feedShareLogged") == "", "the first night records the baseline and does not alert");
	smmDCLFeedShareCheck(100, 100);
	check(smmDGet("_smm.crimbo.feedShareLogged") == "", "only the day's first map load (the whole-map fetch) is checked");
	remove smmDTestProps["_smm.crimbo.feedShareChecked"]; // another game day
	smmDCLFeedShareCheck(100, 2);
	check(smmDGet(kSmmDCLFeedShareBaseKey) == "98" && smmDGet("_smm.crimbo.feedShareLogged") == "", "a better night raises the baseline");
	remove smmDTestProps["_smm.crimbo.feedShareChecked"]; // the next game day
	smmDCLFeedShareCheck(100, 100);
	check(smmDGet("_smm.crimbo.feedShareLogged") == smmDEpoch(), "a feed that marks none of them spent alerts (22 Dec)");
	// A first night with the feed already broken (pre-review P3): it alerts at once, and a later good
	// night raises the baseline.
	remove smmDTestProps[kSmmDCLFeedShareBaseKey];
	remove smmDTestProps["_smm.crimbo.feedShareChecked"];
	remove smmDTestProps["_smm.crimbo.feedShareLogged"];
	smmDCLFeedShareCheck(100, 98);
	check(smmDGet(kSmmDCLFeedShareBaseKey) == "2" && smmDGet("_smm.crimbo.feedShareLogged") == smmDEpoch(), "a broken first night (2%) records 2 and alerts: under 10%");
	remove smmDTestProps["_smm.crimbo.feedShareChecked"];
	remove smmDTestProps["_smm.crimbo.feedShareLogged"];
	smmDCLFeedShareCheck(100, 5);
	check(smmDGet(kSmmDCLFeedShareBaseKey) == "95" && smmDGet("_smm.crimbo.feedShareLogged") == "", "the next good night (95%) raises the baseline and does not alert");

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
	check(smmDCLVeinPrep() == "" && !smmDCLVeinPrepBlocked, "crimboVeinTool = false: veins are mined as dressed");
	remove smmDTestProps["smm.daily.crimboVeinTool"];
	check(smmDCLChiselBlocksVeinFrom(true, 1) && !smmDCLChiselBlocksVeinFrom(true, 0) && !smmDCLChiselBlocksVeinFrom(false, 1),
		"a chisel still held or worn after the closet step blocks the vein (#504 review); with crimboVeinTool off it does not");
	check(smmDCLVeinPrep() == "" && !smmDCLVeinPrepBlocked, "offline, no tool and no chisel: nothing wielded, nothing blocked");

	// --- 2.2: the floor is held only by a vein of this pass (#504 review)
	string [int] pass = { 0: "1,1", 1: "2,2" };
	float [string] rv = { "1,1": 6000.0, "2,2": 5000.0, "9,9": 100.0 }; // 9,9: a vein mined in an earlier pass
	check(!smmDCLVeinFloorHeldFrom(pass, rv, 4500.0), "a stale entry under the floor from an earlier pass does not hold the floor");
	rv["2,2"] = 4000.0;
	check(smmDCLVeinFloorHeldFrom(pass, rv, 4500.0), "a vein of this pass under the floor holds it");
	string [int] unpriced = { 0: "3,3" };
	check(!smmDCLVeinFloorHeldFrom(unpriced, rv, 4500.0), "an unpriced vein is only left out, it does not hold the floor");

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
