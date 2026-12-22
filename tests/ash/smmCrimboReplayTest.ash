// The Crimbo 2026 replay harness (#393, council plan 5.2): a frozen map
// sample, the turns rows and Pricegun answers go through the labyrinth's pure
// functions, and every decision is printed as a "REPLAY" line.
// tests/smmdaily-tests.sh compares those lines with
// tests/fixtures/crimbo-replay/golden.txt (SMM_REPLAY_UPDATE=1 rewrites it).
// The fixtures are 20 Dec 2026 (447 labyrinth turns, 127 zero-turn piles);
// see tests/fixtures/crimbo-replay/README.md.
//
// Lane B's O, X, P(e) and turn-split functions get their own lines here as
// they land; until then the floor is today's max(crimboStopValue, 4,500).
import <smmDailyTasks.ash>

record SmmReplayPage {
	boolean opened;
	int choiceId;
	string opts;
	int have;
	string page;
};

// KoLmafia prints a tab as a space, so fields are "|"-separated; the harness
// turns them into tabs for the golden file.
void out(string line) { print("REPLAY|" + line); }

string fmt(float v) { return round(v).to_string(); }

void main() {
	smmDTestMode = true;
	clear(smmDTestProps);

	// P(e) part (a) as the labyrinth values a gem today: the bait-robust rule on
	// the day's Pricegun answer, with no live mall price (offline).
	string [int] pg;
	file_to_map("smm-replay-pricegun.txt", pg);
	float [string] gemValues;
	foreach id, resp in pg {
		matcher name = create_matcher("\"name\"\\s*:\\s*\"(Hell [a-z]+)\"", resp);
		if (!name.find()) continue;
		string elem = smmDCLGemNameToElement(name.group(1));
		if (elem == "") continue;
		gemValues[elem] = smmDCLabyrinthRuleValue(resp, id, 0, 0);
	}
	// Full precision: the Node optimum reads these, and a rounded price can
	// move a day across the 90% line.
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze]
		out("pe|" + elem + "|" + to_string(gemValues[elem], "%.4f"));

	// The day's realised labyrinth turns (piles collected, the Giant Vein, veins).
	SmmDCLTurn [string] turns;
	file_to_map("smm-replay-turns.txt", turns);
	int dayTurns = 0;
	int daySkips = 0;
	foreach key, t in turns {
		if (!key.starts_with("20261220")) continue;
		if (t.kind == "pile" || t.kind == "vein") dayTurns += 1;
		else if (t.kind == "skip") daySkips += 1;
	}
	out("day|20261220|turns|" + dayTurns + "|skips|" + daySkips);

	// The map at the start of the day: every position visited that day, unspent.
	SmmDCLMapRow [string] rows;
	file_to_map("smm-replay-map.txt", rows);
	smmDCLMapLoaded = true;
	clear(smmDCLMapCache);
	foreach pos, row in rows smmDCLMapCache[pos] = row;
	out("map|" + count(rows));

	int turnValue = 4500; // smm.TurnValue, data/smm-prefs.txt
	float floorValue = max(smmDSettingInt("crimboStopValue"), turnValue).to_float();
	out("floor|" + fmt(floorValue));

	// Pile and Giant Vein ranking, as smmDCLExecutablePiles orders them.
	SmmDCLPile [int] piles = smmDCLPilesFrom(rows, false, gemValues);
	out("piles|" + count(piles) + "|worth|" + smmDCLWorthPiles(piles, floorValue));
	// Each pile's value is its gems at P(e); the total pins the values.
	float pileValue = 0.0;
	foreach i, p in piles {
		float gems = p.giant ? smmDCLGiantVeinGems() : smmDCLPileGems(p.pos, p.distance);
		out("pile|" + p.pos + "|" + p.element + "|" + (p.giant ? "giant" : "pile") + "|" + fmt(gems));
		pileValue += p.value;
	}
	out("pilevalue|" + fmt(pileValue));

	// Veins in the order crimbo.labyrinth mines them today (map-key order, no
	// value check: plan 2.4 changes this).
	string [int] veins = smmDCLExecutableVeins();
	out("veins|" + count(veins));
	foreach i, pos in veins out("vein|" + pos); // in order: the line order is the rank

	// The diet's curves and arguments for the day's cap and tomorrow.
	string curve = smmDCLBuildCurveStringFrom(piles, floorValue, 0.25, dayTurns);
	string tomorrow = smmDCLTomorrowCurveFrom(piles, floorValue, smmDCTurnsFrom(true, 50));
	string gv2 = smmDCLSecondGiantVeinCurveFrom(piles, floorValue, 0.25, dayTurns);
	out("curve|" + dayTurns + "|" + curve);
	out("tomorrow|" + tomorrow);
	out("gv2|" + gv2);
	out("diet|" + smmDCDietValuationArgsFrom(true, false, true, turnValue, curve, "", "", dayTurns, 0.0, 0, -1, 0.0, -1, -1, 0.0));
	out("dietfinish|" + smmDCDietValuationArgsFrom(true, true, true, turnValue, tomorrow, curve, gv2, dayTurns, 0.0, 0, -1, 0.0, -1, -1, 0.0));

	// One page per pile outcome class through the classifier.
	SmmReplayPage [string] pages;
	file_to_map("smm-replay-pages.txt", pages);

	// A fixture that did not load must not pass as a shorter golden (or be
	// written over one in update mode).
	// The counts are the fixtures' own (README); change them with the fixtures.
	string missing = "";
	if (count(gemValues) != 6) missing += " pricegun";
	if (dayTurns != 447 || daySkips != 127) missing += " turns";
	if (count(rows) != 574) missing += " map";
	foreach nm in $strings[collected, resistance_short, unknown]
		if (!(pages contains nm)) missing += " pages:" + nm;
	if (missing != "") {
		print("SMM_REPLAY_INCOMPLETE:" + missing);
		clear(smmDCLMapCache);
		smmDCLMapLoaded = false;
		smmDTestMode = false;
		return;
	}
	foreach name, pg2 in pages {
		int got = 0;
		foreach nm, qty in smmDCLAcquired(pg2.page) got += qty;
		int need = smmDCLPileNeed(pg2.page);
		string outcome = smmDCLClassifyPile(pg2.page, pg2.opened, pg2.choiceId, pg2.opts, need, pg2.have.to_float(),
			got, 0, false, 1000, 0, false);
		out("page|" + name + "|need|" + need + "|acquired|" + got + "|" + outcome);
	}

	clear(smmDCLMapCache);
	smmDCLMapLoaded = false;
	clear(smmDTestProps);
	smmDTestMode = false;
	print("SMM_REPLAY_DONE");
}
