// The shared gem pile list and the used-position rule (#411).
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

SmmDCLTurn turn(string kind, string pos, int elemRes, string outcome) {
	SmmDCLTurn t;
	t.kind = kind;
	t.pos = pos;
	t.elemRes = elemRes;
	t.outcome = outcome;
	return t;
}
SmmDCLMapRow row(string pos, float distance, string poiKey, string title) {
	return new SmmDCLMapRow(1, 0, 0, distance, "hot", "abc", "The Abc", poiKey, title, false, false, false);
}

// A point-of-interest row with the fields smmDCLNewTurn, smmDCLMine and the pile visit set.
SmmDCLTurn poi(string kind, string pos, string elem, string items, float distance, string poiType, int elemRes, float ev, int need, float yieldHalf, string outcome) {
	SmmDCLTurn t;
	t.kind = kind; t.pos = pos; t.element = elem; t.items = items; t.familiar = "none"; t.hpBefore = 1000; t.hpAfter = 1000;
	t.distance = distance; t.poiType = poiType; t.elemRes = elemRes; t.expectedEV = ev; t.need = need; t.yieldHalf = yieldHalf; t.outcome = outcome;
	return t;
}

void main() {
	smmDTestMode = true;
	clear(smmDTestProps);

	// reading the list
	int [string] got = smmDCPParse("{\"piles\":[{\"x\":-637,\"y\":-603,\"element\":\"sleaze\",\"resist\":48}, {\"resist\": 5, \"y\": 7, \"x\": 0},"
		+ "{\"x\":1.5,\"y\":2,\"resist\":9},{\"x\":1,\"y\":2},{\"x\":3,\"y\":4,\"resist\":0},{\"x\":3,\"y\":4,\"resist\":null}]}");
	check(count(got) == 2 && got["-637,-603"] == 48 && got["0,7"] == 5, "whole entries in any key order; broken ones left out");
	check(count(smmDCPParse("<html>502 Bad Gateway</html>")) == 0 && count(smmDCPParse("")) == 0, "an error page holds no piles");
	check(smmDCPAccept(2153, 0) && smmDCPAccept(2100, 2153) && !smmDCPAccept(900, 2153) && !smmDCPAccept(0, 0), "a short or empty reply never replaces the kept list");

	// exact yield and need
	smmDCPLoaded = true;
	clear(smmDCPList);
	smmDCPList["800,0"] = 31;
	smmDCPList["100,0"] = 51;
	check(smmDCPNeed("800,0") == 31 && smmDCPNeed("1,1") == 0, "need by position, 0 when unlisted");
	check(smmDCLPileGems("800,0", 800.0) == 62.0 && smmDCLPileGems("100,0", 100.0) == 102.0, "a listed pile pays twice its need, whatever its distance");
	check(smmDCLPileGems("0,800", 800.0) == 92.0, "an unlisted pile keeps the distance estimate");
	SmmDCLMapRow [string] rows;
	rows["800,0"] = row("800,0", 800.0, "trial", "A Pile of Hot Gems");
	rows["100,0"] = row("100,0", 100.0, "trial", "A Pile of Hot Gems");
	rows["0,300"] = row("0,300", 300.0, "trial", "A Pile of Hot Gems");
	float [string] gemValues = { "hot": 1000.0 };
	SmmDCLPile [int] piles = smmDCLPilesFrom(rows, true, gemValues);
	check(count(piles) == 3 && piles[0].pos == "100,0" && piles[0].gems == 102.0 && piles[1].pos == "800,0" && piles[2].pos == "0,300", "piles rank by listed gems, not distance");

	// no visit when the listed need is out of reach
	check(smmDCLListedShort(51, 48, true) && smmDCLListedShort(51, 50, false), "short of the listed need: no visit");
	check(!smmDCLListedShort(51, 49, true), "1 or 2 short is visited while Feel Peaceful is left");
	check(!smmDCLListedShort(51, 51, false) && !smmDCLListedShort(0, 0, false), "enough resistance, or an unlisted pile, is visited");

	// used piles and veins
	string p = "20261222:231:77|";
	SmmDCLTurn [string] log;
	log[p + "1|10,0"] = turn("pile", "10,0", 40, "");
	log[p + "2|20,0"] = turn("vein", "20,0", 0, "collected");
	log[p + "3|800,0"] = turn("skip", "800,0", 31, "unknown");
	log[p + "4|100,0"] = turn("skip", "100,0", 50, "unknown");
	log[p + "5|100,0"] = turn("skip", "100,0", 50, "resistance_short");
	log[p + "6|0,300"] = turn("skip", "0,300", 60, "unknown");
	log[p + "7|0,300"] = turn("skip", "0,300", 60, "unknown");
	log["20261222:231:88|8|30,0"] = turn("pile", "30,0", 40, "");
	boolean [string] used = smmDCLUsedFrom(log, "77");
	check(count(used) == 2 && (used contains "10,0") && (used contains "20,0"), "collected and mined are used; one empty visit, a shortfall, an unlisted pile and another character are not");
	log[p + "9|800,0"] = turn("skip", "800,0", 31, "");
	used = smmDCLUsedFrom(log, "77");
	check(count(used) == 3 && (used contains "800,0"), "a listed pile empty twice at enough resistance is used");
	boolean [string] emptyTwice = { "stale": true };
	check(count(smmDCLUsedFrom(log, "77", emptyTwice)) == 3 && count(emptyTwice) == 1 && (emptyTwice contains "800,0"),
		"the three-argument form lists only the positions used because they gave nothing twice, not the taken ones (#471, the feed share)");
	rows["20,0"] = row("20,0", 20.0, "vein", "A Gem Vein");
	rows["10,0"] = row("10,0", 10.0, "", "");
	check(smmDCLMarkUsed(rows, used) == 2 && rows["800,0"].spent && rows["20,0"].spent && !rows["10,0"].spent && !rows["100,0"].spent, "used points of interest are marked spent; a plain room is not");
	check(smmDCLMarkUsed(rows, used) == 0 && count(smmDCLPilesFrom(rows, true, gemValues)) == 2, "marked once, and gone from the piles");

	// #431: tests/fixtures/crimbo-replay/smm-replay-writer-turns.txt is the turns file as the
	// labyrinth writes it today (the row shapes of smmDCLMine, the pile visit and its retry key,
	// and smmDCLDeadTransition). tools/crimbo-replay.cjs is tested on it, so it has to stay
	// exactly what map_to_file makes of these SmmDCLTurn rows.
	string we = "20261222:1:1|";
	SmmDCLTurn [string] writer;
	writer[we + "100|70,80"] = poi("skip", "70,80", "cold", "", 106.3, "pile", 52, 9500.0, 0, 9.5, "unknown");
	writer[we + "101|55,-30"] = poi("pile", "55,-30", "stench", "Hell emerald:60", 62.65, "pile", 40, 30000.0, 30, 30.0, "collected");
	string retryBase = we + "102|50,60";
	writer[smmDCLFreeKeyFrom(writer, retryBase)] = poi("skip", "50,60", "hot", "", 78.1, "pile", 48, 138720.0, 51, 51.0, "resistance_short");
	writer[smmDCLFreeKeyFrom(writer, retryBase)] = poi("pile", "50,60", "hot", "Hell ruby:102", 78.1, "pile", 51, 138720.0, 51, 51.0, "collected");
	writer[we + "103|30,40"] = poi("skip", "30,40", "physical", "", 50.0, "vein", 0, 6280.0, 0, kSmmDCSVeinGems / 2.0, "unknown");
	writer[we + "104|31,41"] = poi("vein", "31,41", "physical", "Hell diamond:4", 51.4, "vein", 0, 6280.0, 0, kSmmDCSVeinGems / 2.0, "collected");
	SmmDCLTurn deadRow;
	deadRow.kind = "dead"; deadRow.pos = "70,80"; deadRow.element = "cold"; deadRow.elemRes = 52; deadRow.outcome = "dead"; deadRow.items = "3 days unknown at 51+ resistance";
	writer[we + "104|70,80|dead"] = deadRow;
	// 350 = half the 700-gem Giant Vein prior when the fixture was written; a literal so a later prior change (#471) keeps this a format check
	writer[we + "105|-400,300"] = poi("pile", "-400,300", "physical", "Hell diamond:700", 500.0, "giant", 0, 1099000.0, 0, 350.0, "collected");
	writer[we + "106|600,-320"] = poi("pile", "600,-320", "sleaze", "Hell amethyst:86", 680.0, "pile", 45, 43000.0, 43, 43.0, "collected");
	check((writer contains (retryBase + "|2")) && smmDCLFreeKeyFrom(writer, retryBase) == retryBase + "|3", "a second visit keyed in one turn gets |2, the next |3");
	check(map_to_file(writer, "smm-replay-writer-check.txt"), "the writer rows can be written");
	string writerMade = file_to_buffer("smm-replay-writer-check.txt").to_string().replace_string("\r", "");
	string writerKept = file_to_buffer("smm-replay-writer-turns.txt").to_string().replace_string("\r", "");
	check(writerKept != "" && writerMade == writerKept, "smm-replay-writer-turns.txt is what map_to_file makes of today's row shapes (regenerate it from data/smm-replay-writer-check.txt)");
	if (writerMade != writerKept) foreach i, wl in split_string(writerMade, "\n") print("WRITER " + wl.replace_string("\t", "<TAB>"));

	clear(smmDCPList);
	smmDCPLoaded = false;
	smmDTestMode = false;
	if (failures == 0) print("PASS smmDailyCrimboPilesTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboPilesTest: " + failures + " of " + checks);
}
