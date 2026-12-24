// The Crimbo 2026 replay harness (#393, council plan 5.2): a frozen map
// sample, the turns rows and Pricegun answers go through the labyrinth's pure
// functions, and every decision is printed as a "REPLAY" line.
// tests/smmdaily-tests.sh compares those lines with
// tests/fixtures/crimbo-replay/golden.txt (SMM_REPLAY_UPDATE=1 rewrites it).
// The fixtures are 20 Dec 2026 (447 labyrinth turns, 127 zero-turn piles),
// and 23 Dec 2026 for the post-pile "pp" lines at the end (replayPostPile);
// see tests/fixtures/crimbo-replay/README.md.
//
// The "floor" line is today's max(crimboStopValue, 4,500), the floor with the
// turn split off. Lane B's P(e), O, X and turn-split functions (#392, #395)
// have their own lines after the pages: shadow*, veinvalues, ranked, split*,
// turns, extras and ticket.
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

boolean [string] kReplayElems = $strings[physical, hot, cold, stench, spooky, sleaze];

// One P(e) case over the day's piles: how many are priced, their total and
// per-element value, and the five best in rank order.
void outShadow(string tag, SmmDCLPile [int] sh) {
	float total = 0.0;
	int priced = 0;
	float [string] byElem;
	foreach i, p in sh {
		if (p.value < 0.0) continue;
		priced += 1;
		total += p.value;
		byElem[p.element] += p.value;
	}
	out("shadow|" + tag + "|priced|" + priced + "|of|" + count(sh) + "|total|" + fmt(total));
	foreach elem in kReplayElems if (byElem contains elem) out("shadowelem|" + tag + "|" + elem + "|" + fmt(byElem[elem]));
	foreach i, p in sh {
		if (i >= 5) break;
		out("shadowtop|" + tag + "|" + i + "|" + p.pos + "|" + p.element + "|" + (p.giant ? "giant" : "pile") + "|" + fmt(p.value));
	}
}

// One turn split: k, O, the objective, X (one more turn) and X5 (five more,
// a fifth each), the ties at O, the floor it sets and the state string the
// labyrinth stores (parsed back).
void outSplit(string tag, float [int] ranked, int turns, float voa, float extras, float ticket) {
	SmmDCSplit s = smmDCSTurnSplitFrom(ranked, turns, voa, extras, ticket);
	float x = smmDCSExtraValueFrom(ranked, turns, voa, extras, ticket, 1);
	float x5 = smmDCSExtraValueFrom(ranked, turns, voa, extras, ticket, 5);
	int ties = smmDCSTiesFrom(ranked, s.k, s.outside);
	out("split|" + tag + "|T|" + s.turns + "|k|" + s.k + "|garbo|" + (s.turns - s.k) + "|O|" + fmt(s.outside) + "|objective|" + fmt(s.objective)
		+ "|X|" + fmt(x) + "|X5|" + fmt(x5) + "|ties|" + ties + "|garboProfitable|" + smmDCSGarboProfitableFrom(s.turns - s.k, s));
	out("splitfloor|" + tag + "|" + fmt(smmDCSFloorFrom(true, true, s.outside, "", 0, round(voa)))
		+ "|override6000|" + fmt(smmDCSFloorFrom(true, true, s.outside, "6000", 0, round(voa)))
		+ "|overrides|" + smmDCSFloorOverrideFrom(true, true, s.outside, "6000", round(voa)));
	string state = smmDCSFormatSplit("20261220:1:1", "labyrinth", s, x, x5, 0, ties);
	SmmDCSplitState st = smmDCSParseSplitFrom(state, "20261220:1:1");
	out("splitstate|" + tag + "|" + state + "|ok|" + st.ok + "|k|" + st.k + "|O|" + fmt(st.outside));
}

// Plan v5 5.2 (#393): a post-pile day, 23 Dec 2026, on its own fixtures
// (smm-replay-postpile-*.txt: 623 labyrinth turns, 183 piles, the Giant Vein
// and 439 veins, 1 zero-turn visit). Its lines start "pp": the gem prices, the
// day, the pile ranking and the vein tail the day lived on, their values at
// P(e) part (a), the ranked values, how many sit under the floor and VOA, and
// the split's k, O and X at the day's turns. Returns what failed to load ("" if
// nothing): a fixture that did not load must not pass as a shorter golden.
string replayPostPile(int turnValue) {
	string day = "20261223";
	string [int] pg;
	file_to_map("smm-replay-postpile-pricegun.txt", pg);
	float [string] gemValues;
	foreach id, resp in pg {
		matcher name = create_matcher("\"name\"\\s*:\\s*\"(Hell [a-z]+)\"", resp);
		if (!name.find()) continue;
		string elem = smmDCLGemNameToElement(name.group(1));
		if (elem != "") gemValues[elem] = smmDCLabyrinthRuleValue(resp, id, 0, 0);
	}
	SmmDCLTurn [string] turns;
	file_to_map("smm-replay-postpile-turns.txt", turns);
	int dayTurns = 0;
	int daySkips = 0;
	string [string] veinGem; // the map has no vein elements: the gem each vein gave stands in
	foreach key, t in turns {
		if (!key.starts_with(day)) continue;
		if (t.kind == "pile" || t.kind == "vein") dayTurns += 1;
		else if (t.kind == "skip") daySkips += 1;
		if (t.kind != "vein") continue;
		string [int] got = split_string(t.items, ":");
		string elem = count(got) == 2 ? smmDCLGemNameToElement(got[0]) : "";
		if (elem != "" && t.pos != "") veinGem[t.pos] = elem;
	}
	SmmDCLMapRow [string] rows;
	file_to_map("smm-replay-postpile-map.txt", rows);
	// The counts are the fixtures' own (README); change them with the fixtures.
	string missing = "";
	if (count(gemValues) != 6) missing += " pp-pricegun";
	if (dayTurns != 623 || daySkips != 1) missing += " pp-turns";
	if (count(rows) != 623) missing += " pp-map";
	if (missing != "") return missing;
	smmDCLMapLoaded = true;
	clear(smmDCLMapCache);
	foreach pos, row in rows smmDCLMapCache[pos] = row;

	foreach elem in kReplayElems out("pp|pe|" + elem + "|" + to_string(gemValues[elem], "%.4f"));
	out("pp|day|" + day + "|turns|" + dayTurns + "|skips|" + daySkips);
	out("pp|map|" + count(rows));
	float floorValue = max(smmDSettingInt("crimboStopValue"), turnValue).to_float();
	out("pp|floor|" + fmt(floorValue));
	SmmDCLPile [int] piles = smmDCLPilesFrom(rows, false, gemValues);
	out("pp|piles|" + count(piles) + "|worth|" + smmDCLWorthPiles(piles, floorValue));
	float pileValue = 0.0;
	foreach i, p in piles {
		float gems = p.giant ? smmDCLGiantVeinGems() : smmDCLPileGems(p.pos, p.distance);
		out("pp|pile|" + p.pos + "|" + p.element + "|" + (p.giant ? "giant" : "pile") + "|" + fmt(gems));
		pileValue += p.value;
	}
	out("pp|pilevalue|" + fmt(pileValue));
	string [int] veins = smmDCLExecutableVeins();
	out("pp|veins|" + count(veins));
	foreach i, pos in veins out("pp|vein|" + pos);
	string [int] veinElems = smmDCLVeinElemsFrom(veins);
	foreach i, pos in veins if (veinElems[i] == "" && (veinGem contains pos)) veinElems[i] = veinGem[pos];
	int [string] noNeed;
	float [string] noRepl;
	float [int] veinA = smmDCSVeinValuesFrom(veinElems, gemValues, noNeed, noRepl);
	float veinTotal = 0.0;
	int veinPriced = 0;
	foreach i, v in veinA if (v >= 0.0) { veinTotal += v; veinPriced += 1; }
	out("pp|veinvalues|priced|" + veinPriced + "|of|" + count(veinElems) + "|a|" + fmt(veinTotal));

	float [int] pileVals;
	boolean [int] pileGiant;
	foreach i, p in smmDCLPilesAtShadowPriceFrom(piles, gemValues, noNeed, noRepl)
		if (p.value >= 0.0) { int n = count(pileVals); pileVals[n] = p.value; pileGiant[n] = p.giant; }
	float [int] noRooms;
	int [int] noRoomCaps;
	float [int] ranked = smmDCSRankedAtLeastFrom(smmDCSRankedFrom(pileVals, pileGiant, veinA, noRooms, noRoomCaps, dayTurns, dayTurns), 0.0);
	float rankedSum = 0.0;
	int underFloor = 0;
	int underVoa = 0;
	foreach i, v in ranked {
		rankedSum += v;
		if (v < floorValue) underFloor += 1;
		if (v < turnValue) underVoa += 1;
	}
	int last = count(ranked) - 1;
	out("pp|ranked|" + count(ranked) + "|sum|" + fmt(rankedSum) + "|first|" + fmt(ranked[0]) + "|last|" + fmt(ranked[last]));
	// The tail: the ranked values at each tenth of the day, and the count under the floor and VOA.
	string tail = "pp|tail|underFloor|" + underFloor + "|underVOA|" + underVoa;
	for d from 1 to 9 tail += "|" + d + "0%|" + fmt(ranked[min(last, (count(ranked) * d) / 10)]);
	out(tail);
	float ticket = smmDCSTicketFrom(false, false, 120000);
	float noTicket = smmDCSTicketFrom(true, false, 120000);
	outSplit("ppday", ranked, dayTurns, turnValue, 40000.0, ticket);
	outSplit("ppdayaccess", ranked, dayTurns, turnValue, 40000.0, noTicket);
	outSplit("ppdayextras0", ranked, dayTurns, turnValue, 0.0, ticket);
	// Under the Definitions' G(n) (#526) at r 0.60 and a 149,000 ticket, as the P6 lines above.
	smmDCSGarboNow = smmDCSGarboModelFrom(3000.0, 0.6, 0, 0);
	outSplit("ppp6r0.60", ranked, dayTurns, turnValue, 50000.0, smmDCSTicketFrom(false, false, 149000));
	smmDCSGarboNow = new SmmDCSGarboModel();
	return "";
}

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

	// Lane B's P(e), O, X and turn split (#392, #395) on the same day.
	// P(e) part (a) is the gem rule above. Part (c), a Museum need, and part
	// (b), an approved sink, are made up for the replay: 40 hot gems missing
	// from the Museum at a 1,500 replacement and 20 diamonds at 3,000 (the
	// veins are diamonds); a 3,000-gem sleaze sink worth 400
	// a gem; a stench sink with no capacity left (so stench stays at (a)).
	int [string] noNeed;
	float [string] noRepl;
	int [string] museumNeed = { "hot": 40, "physical": 20 };
	float [string] replacement = { "hot": 1500.0, "physical": 3000.0 };
	int [string] sinkCap = { "sleaze": 3000, "stench": 0 };
	float [string] sinkVal = { "sleaze": 400.0, "stench": 900.0 };
	SmmDCLPile [int] shA = smmDCLPilesAtShadowPriceFrom(piles, gemValues, noNeed, noRepl);
	SmmDCLPile [int] shC = smmDCLPilesAtShadowPriceFrom(piles, gemValues, museumNeed, replacement);
	SmmDCLPile [int] shB = smmDCLPilesAtShadowPriceFrom(piles, gemValues, noNeed, noRepl, sinkCap, sinkVal);
	SmmDCLPile [int] shBC = smmDCLPilesAtShadowPriceFrom(piles, gemValues, museumNeed, replacement, sinkCap, sinkVal);
	outShadow("a", shA);
	outShadow("c", shC);
	outShadow("b", shB);
	outShadow("bc", shBC);
	// Plan test: P(e) falls to (a) once sink capacity is full.
	float stenchA = 0.0;
	float stenchB = 0.0;
	foreach i, p in shA if (p.element == "stench" && p.value > 0.0) stenchA += p.value;
	foreach i, p in shB if (p.element == "stench" && p.value > 0.0) stenchB += p.value;
	out("shadowfull|stench|a|" + fmt(stenchA) + "|b|" + fmt(stenchB) + "|same|" + (fmt(stenchA) == fmt(stenchB)));

	// Veins at P(e): 4 gems each, by the vein's element. The map sample has
	// no vein elements (smmDCLVeinElemsFrom finds none), so the gem each vein
	// gave in the day's turns stands in for it (the row key holds the position).
	string [string] veinGem;
	foreach key, t in turns {
		if (!key.starts_with("20261220") || t.kind != "vein") continue;
		string [int] got = split_string(t.items, ":");
		string elem = count(got) == 2 ? smmDCLGemNameToElement(got[0]) : "";
		string [int] keyParts = split_string(key, "\\|");
		string vpos = t.pos != "" ? t.pos : (count(keyParts) >= 3 ? keyParts[2] : "");
		if (elem != "" && vpos != "") veinGem[vpos] = elem;
	}
	string [int] veinElems = smmDCLVeinElemsFrom(veins);
	int fromMap = 0;
	foreach i, e in veinElems if (e != "") fromMap += 1;
	foreach i, pos in veins if (veinElems[i] == "" && (veinGem contains pos)) veinElems[i] = veinGem[pos];
	float [int] veinA = smmDCSVeinValuesFrom(veinElems, gemValues, noNeed, noRepl);
	float [int] veinC = smmDCSVeinValuesFrom(veinElems, gemValues, museumNeed, replacement);
	float veinTotalA = 0.0;
	float veinTotalC = 0.0;
	int veinPriced = 0;
	foreach i, v in veinA if (v >= 0.0) { veinTotalA += v; veinPriced += 1; }
	foreach i, v in veinC if (v >= 0.0) veinTotalC += v;
	out("veinvalues|fromMap|" + fromMap + "|priced|" + veinPriced + "|of|" + count(veinElems) + "|a|" + fmt(veinTotalA) + "|c|" + fmt(veinTotalC));

	// The ranked action values the split takes: piles at full P(e), one Giant
	// Vein, the veins, capped at the day's turns.
	float [int] pileVals;
	boolean [int] pileGiant;
	foreach i, p in shBC if (p.value >= 0.0) { int n = count(pileVals); pileVals[n] = p.value; pileGiant[n] = p.giant; }
	float [int] noRooms;
	int [int] noRoomCaps;
	float [int] ranked = smmDCSRankedAtLeastFrom(smmDCSRankedFrom(pileVals, pileGiant, veinC, noRooms, noRoomCaps, dayTurns, dayTurns), 0.0);
	float rankedSum = 0.0;
	foreach i, v in ranked rankedSum += v;
	out("ranked|" + count(ranked) + "|sum|" + fmt(rankedSum) + "|first|" + fmt(ranked[0]) + "|last|" + fmt(ranked[count(ranked) - 1]));

	// The split at the day's turn count: VOA 4,500, extras 40,000, a Dinsey
	// ticket at 120,000 without access and free with it, and extras 0 once
	// garbo has already run today.
	float ticket = smmDCSTicketFrom(false, false, 120000);
	float noTicket = smmDCSTicketFrom(true, false, 120000);
	outSplit("day", ranked, dayTurns, turnValue, 40000.0, ticket);
	outSplit("dayaccess", ranked, dayTurns, turnValue, 40000.0, noTicket);
	outSplit("dayextras0", ranked, dayTurns, turnValue, 0.0, ticket);
	outSplit("day50", ranked, 50, turnValue, 40000.0, noTicket);
	// The plan's Definitions cases.
	float [int] defn = { 0: 50000.0, 1: 6000.0, 2: 4000.0, 3: 3000.0 };
	outSplit("defn", defn, 4, 4500.0, 40000.0, 120000.0);
	outSplit("defnaccess", defn, 4, 4500.0, 40000.0, 0.0);
	// [50k, 20k, 6k] over O = 4.5k: all three taken; at a budget of 2 with a
	// 120k ticket and 40k extras, X = 6k.
	float [int] defnX = { 0: 50000.0, 1: 20000.0, 2: 6000.0 };
	outSplit("defnx", defnX, 3, 4500.0, 0.0, 0.0);
	outSplit("defnx2", defnX, 2, 4500.0, 40000.0, 120000.0);

	// The turn count, extras, ticket and spend-down stop that feed it:
	// adventures | stopAt | protected | sober -> T; the labyrinth stop for k.
	string [int] turnCases = { 0: "120|30|10|1", 1: "20|30|10|1", 2: "120|30|10|0", 3: "447|0|0|1" };
	foreach c, raw in turnCases {
		string [int] f = split_string(raw, "\\|");
		int a = f[0].to_int();
		int stopAt = f[1].to_int();
		int prot = f[2].to_int();
		boolean sober = f[3] == "1";
		int t = smmDCSTurnsFrom(a, stopAt, prot, sober);
		int k = smmDCSTurnSplitFrom(ranked, t, turnValue, 40000.0, ticket).k;
		int garboStop = smmDCSGarboStopFrom(stopAt, prot);
		out("turns|" + a + "|" + stopAt + "|" + prot + "|" + sober + "|T|" + t + "|k|" + k
			+ "|garboStop|" + garboStop + "|labyrinthStop|" + smmDCSLabyrinthStopFrom(a, garboStop, k));
	}
	// extras: configured | garbo.final pending | worker base known | base | worker turns
	out("extras|" + fmt(smmDCSExtrasFrom(40000, true, true, 0, 0)) + "|" + fmt(smmDCSExtrasFrom(40000, true, true, 0, 25))
		+ "|" + fmt(smmDCSExtrasFrom(40000, false, false, 0, 0)) + "|" + fmt(smmDCSExtrasFrom(40000, true, false, 0, 99)));
	out("ticket|" + fmt(smmDCSTicketFrom(false, false, 120000)) + "|" + fmt(smmDCSTicketFrom(true, false, 120000))
		+ "|" + fmt(smmDCSTicketFrom(false, true, 120000)) + "|" + (smmDCSTicketFrom(false, false, 0) > 100000000.0 ? "unpriced" : "priced"));

	// Plan v5 2.4 (#526): the Definitions' G(n) at b = 3,000 with extras 50,000 and a 149,000 ticket, for r 0.60
	// (Skeleton of Crimbo Past, Dec 22), 0.09 (Sword of S Words, Dec 19) and 0 (none stored), with 30 bones already
	// dropped; then the day's split under it, against the interim (2.2: every value at or above VOA; 1.12(f): garbo
	// only with 40 turns or Dinsey access). The lines above keep the pre-P6 G (the model unset).
	int [int] gnTurns = { 0: 0, 1: 5, 2: 10, 3: 16, 4: 23, 5: 115, 6: 117, 7: 167, 8: 300 };
	float [int] gnRates = { 0: 0.6, 1: 0.09, 2: 0.0 };
	foreach i, n in gnTurns {
		string line = "gn|" + n;
		foreach j, rate in gnRates line += "|r" + to_string(rate, "%.2f") + "|" + fmt(smmDCSGarboValueFrom(n, 4500.0, 50000.0, 149000.0, 3000.0, rate, smmDCSBoneRoomFrom(30, 0), kSmmDCSExtrasRampTurns));
		out(line);
	}
	float p6Ticket = smmDCSTicketFrom(false, false, 149000);
	foreach j, rate in gnRates {
		string tag = "p6r" + to_string(rate, "%.2f");
		smmDCSGarboNow = smmDCSGarboModelFrom(3000.0, rate, 0, 0);
		outSplit(tag, ranked, dayTurns, turnValue, 50000.0, p6Ticket);
		outSplit(tag + "access", ranked, dayTurns, turnValue, 50000.0, noTicket);
		outSplit(tag + "defn", defn, 4, 4500.0, 50000.0, p6Ticket);
		int k = smmDCSTurnSplitFrom(ranked, dayTurns, turnValue, 50000.0, p6Ticket).k;
		smmDCSGarboNow = new SmmDCSGarboModel();
		int ki = 0;
		foreach x, v in ranked if (v >= turnValue) ki += 1;
		ki = min(dayTurns, ki);
		out("interim|" + tag + "|T|" + dayTurns + "|split|" + k + "|interim|" + ki + "|garbo|" + ((dayTurns - ki) >= 40) + "|same|" + (k == ki));
	}

	string ppMissing = replayPostPile(turnValue);
	if (ppMissing != "") {
		print("SMM_REPLAY_INCOMPLETE:" + ppMissing);
		clear(smmDCLMapCache);
		smmDCLMapLoaded = false;
		clear(smmDTestProps);
		smmDTestMode = false;
		return;
	}

	clear(smmDCLMapCache);
	smmDCLMapLoaded = false;
	clear(smmDTestProps);
	smmDTestMode = false;
	print("SMM_REPLAY_DONE");
}
