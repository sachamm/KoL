// Plan v5 P1 (#469, #471): the tail after the piles. The Giant Vein's value,
// order and miss limit (2.1), and veins by value with a floor while the turn
// split is off (2.2).
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

SmmDCLMapRow giantRow(float distance, string elem) {
	return new SmmDCLMapRow(1, 0, 0, distance, elem, "abc", "The Abc", "gembonanza", "A Giant Vein of Gems", false, false, false);
}
SmmDCLMapRow pileRow(float distance, string elem, string title) {
	return new SmmDCLMapRow(1, 0, 0, distance, elem, "abc", "The Abc", "trial", title, false, false, false);
}
string order(SmmDCLPile [int] piles) {
	buffer b;
	foreach i, p in piles { if (length(b) > 0) b.append(" "); b.append(p.pos); }
	return b.to_string();
}

// The run's Giant Vein loop on its pure parts: candidates in list order, each
// visit either a take, the bonanza-used page, or an empty coordinate (no
// choice, no turn), until the day's tries are done. Returns the visits made.
string [int] visited;
string tookAt;
int replay(boolean newRule, SmmDCLPile [int] piles, boolean [string] takeAt, boolean [string] usedAt) {
	clear(visited);
	tookAt = "";
	int misses = 0;
	boolean done = false;
	foreach i, p in piles {
		if (!p.giant || done) continue;
		visited[count(visited)] = p.pos;
		boolean took = takeAt contains p.pos;
		boolean used = usedAt contains p.pos; // the choice opens, with the bonanza-used text and nothing to take
		boolean tried = smmDCLGiantTriedFrom(newRule, took, took || used, took, newRule && used);
		if (took) tookAt = p.pos;
		if (!tried) misses += 1;
		done = smmDCLGiantDoneFrom(newRule, tried, misses);
	}
	return count(visited);
}

void main() {
	smmDTestMode = true;
	clear(smmDTestProps);
	smmDCPLoaded = true;
	clear(smmDCPList);

	// --- 2.1: the Giant Vein's value ---------------------------------------
	check(smmDSettingBool("crimboGiantNewest") && smmDSettingBool("crimboVeinFloor"), "both P1 settings ship on");
	check(smmDCLGiantVeinGemsFrom(true) == 620.0 && smmDCLGiantVeinGemsFrom(false) == 700.0 && smmDCLGiantVeinGems() == 620.0, "a Giant Vein is 620 gems, the mean of the takes on record");
	smmDTestProps["smm.daily.crimboGiantNewest"] = "false";
	check(smmDCLGiantVeinGems() == 700.0, "crimboGiantNewest = false restores the flat 700");
	remove smmDTestProps["smm.daily.crimboGiantNewest"];

	// --- 2.1: order ---------------------------------------------------------
	// The three coordinates of 22 Dec (journal lines 78-80), two far physical
	// veins, a dearer-looking far vein of a cheaper gem, and three piles.
	SmmDCLMapRow [string] rows;
	rows["-3,-3"] = giantRow(4.0, "physical");
	rows["5,-3"] = giantRow(5.0, "physical");
	rows["-1,12"] = giantRow(12.0, "physical");
	rows["400,-450"] = giantRow(602.0, "physical");
	rows["-640,600"] = giantRow(877.0, "physical");
	rows["600,650"] = giantRow(885.0, "hot");
	rows["20,20"] = giantRow(28.0, "hot");
	rows["0,-930"] = pileRow(930.0, "hot", "A Pile of Hot Gems");
	rows["0,-900"] = pileRow(900.0, "hot", "A Pile of Hot Gems");
	rows["0,-100"] = pileRow(100.0, "physical", "A Pile of Physical Gems");
	float [string] gemValues = { "physical": 1425.0, "hot": 1360.0 };
	SmmDCLPile [int] piles = smmDCLPilesFrom(rows, false, gemValues);
	check(order(piles) == "-640,600 400,-450 -1,12 5,-3 -3,-3 600,650 20,20 0,-900 0,-930 0,-100",
		"Giant Veins first, the dearest gem's first, farthest first within a gem; piles after, nearer first at equal value (got " + order(piles) + ")");
	check(piles[0].giant && piles[0].gems == 620.0 && piles[0].value == 620.0 * 1425.0 && piles[5].value == 620.0 * 1360.0, "a Giant Vein is valued at 620 x its gem's price");
	gemValues["hot"] = 1500.0;
	check(order(smmDCLPilesFrom(rows, false, gemValues)).starts_with("600,650 20,20 -640,600 "), "the order follows the price: hot first once the ruby is dearest");
	gemValues["hot"] = 1360.0;
	check(count(smmDCLPilesFrom(rows, true, gemValues)) == 3, "no Giant Vein once today's is tried");
	smmDTestProps["smm.daily.crimboGiantNewest"] = "false";
	SmmDCLPile [int] oldPiles = smmDCLPilesFrom(rows, false, gemValues);
	check(order(oldPiles).starts_with("-3,-3 5,-3 -1,12 400,-450 -640,600 20,20 600,650 0,-900 ") && oldPiles[0].gems == 700.0,
		"crimboGiantNewest = false: nearest first at 700 gems, the three of 22 Dec leading (got " + order(oldPiles) + ")");
	remove smmDTestProps["smm.daily.crimboGiantNewest"];

	// --- 2.1: the miss limit and what ends the day's tries --------------------
	check(smmDCLGiantMissLimitFrom(true) == 150 && smmDCLGiantMissLimitFrom(false) == 3, "150 empty coordinates are allowed, three before");
	check(!smmDCLBonanzaUsedPage("Auto-Sell ('+i.s+' meat):") && !smmDCLBonanzaUsedPage("")
		&& smmDCLBonanzaUsedPage("<p>You already experienced a bonanza today.  Let someone else have a chance.</p>")
		&& smmDCLBonanzaUsedPage("YOU ALREADY EXPERIENCED A BONANZA TODAY"), "the bonanza-used text is read from the page, whatever its case");
	check(smmDCLGiantTriedFrom(true, true, true, true, false) && smmDCLGiantTriedFrom(true, false, false, true, false)
		&& smmDCLGiantTriedFrom(true, false, true, false, true), "new rule: a take, a turn spent and the bonanza-used text each end the tries");
	check(!smmDCLGiantTriedFrom(true, false, false, false, false) && !smmDCLGiantTriedFrom(true, false, true, false, false),
		"new rule: an empty coordinate is a miss, and so is a choice that opens with nothing taken and no bonanza text");
	check(smmDCLGiantTriedFrom(false, false, true, false, false) && !smmDCLGiantTriedFrom(false, false, false, false, true)
		&& smmDCLGiantTriedFrom(false, true, false, false, false), "old rule: any opened choice ends the tries; the text is not read");
	check(!smmDCLGiantDoneFrom(true, false, 3) && !smmDCLGiantDoneFrom(true, false, 149) && smmDCLGiantDoneFrom(true, false, 150)
		&& smmDCLGiantDoneFrom(true, true, 0) && smmDCLGiantDoneFrom(false, false, 3) && !smmDCLGiantDoneFrom(false, false, 2), "done at a try or at the limit");

	// 22 Dec replayed (journal lines 78-80: -3,-3, 5,-3 and -1,12 each
	// "choice=0 opened=false", no turn): the old rule stopped there with no take.
	boolean [string] none;
	boolean [string] takeFar = { "400,-450": true };
	check(replay(false, oldPiles, takeFar, none) == 3 && tookAt == "" && visited[2] == "-1,12", "22 Dec under the old rule: three empty coordinates, then no more tries and no take");
	check(replay(true, oldPiles, takeFar, none) == 4 && visited[3] == "400,-450" && tookAt == "400,-450", "22 Dec under the new miss limit: a fourth attempt, and it takes");
	boolean [string] takeFarthest = { "-640,600": true };
	check(replay(true, piles, takeFarthest, none) == 1 && tookAt == "-640,600", "under the new order the first try is the farthest vein of the dearest gem");
	check(replay(true, piles, takeFar, none) == 2 && tookAt == "400,-450", "an empty farthest vein costs one miss, then the next farthest is taken");
	check(replay(true, piles, none, none) == 7 && tookAt == "", "with every vein empty all seven are visited: the list ends before the limit");
	boolean [string] usedSecond = { "400,-450": true };
	check(replay(true, piles, none, usedSecond) == 2 && tookAt == "", "the bonanza-used page ends the tries at once: today's take was made by hand");
	SmmDCLMapRow [string] many;
	for n from 1 to 200 many[n + ",0"] = giantRow(n.to_float(), "physical");
	SmmDCLPile [int] manyPiles = smmDCLPilesFrom(many, false, gemValues);
	check(replay(true, manyPiles, none, none) == 150 && visited[0] == "200,0" && visited[149] == "51,0", "200 empty veins: 150 visits, farthest first, then no more tries");
	boolean [string] take150 = { "51,0": true };
	check(replay(true, manyPiles, take150, none) == 150 && tookAt == "51,0", "the 150th visit may still take");
	check(replay(false, manyPiles, none, none) == 3, "the old rule gives up after three of them");

	// --- 2.2: veins by value with a floor, the split off ----------------------
	string [int] veins = { 0: "1,1", 1: "2,2", 2: "3,3", 3: "4,4", 4: "5,5", 5: "6,6" };
	string [int] elems = { 0: "cold", 1: "physical", 2: "hot", 3: "", 4: "physical", 5: "spooky" };
	float [string] ask = { "physical": 1425.0, "hot": 1360.0, "cold": 500.0, "spooky": 0.0 };
	float [string] vals;
	float floorValue = 4500.0;
	string [int] rk = smmDCLVeinsByValueFrom(veins, elems, ask, floorValue, vals);
	check(count(rk) == 3 && rk[0] == "2,2" && rk[1] == "5,5" && rk[2] == "3,3", "veins worth-most first: diamond, diamond (map order kept), ruby; the rest left unmined");
	check(vals["2,2"] == 5700.0 && vals["3,3"] == 5440.0 && vals["1,1"] == 2000.0 && !(vals contains "4,4") && !(vals contains "6,6"),
		"a vein is worth 4 gems at its gem's ask; no element or no price means no value");
	boolean under = false;
	foreach i, pos in rk if (!(vals contains pos) || vals[pos] < floorValue) under = true;
	check(!under, "no vein kept is worth less than the floor");
	ask["hot"] = 1125.0;
	check(count(smmDCLVeinsByValueFrom(veins, elems, ask, floorValue, vals)) == 3 && vals["3,3"] == 4500.0, "a vein worth exactly the floor is mined");
	ask["hot"] = 1124.0;
	check(count(smmDCLVeinsByValueFrom(veins, elems, ask, floorValue, vals)) == 2, "one Meat a gem under it is not");
	float [string] cut = { "physical": 0.7 * 1425.0, "hot": 0.7 * 1360.0, "cold": 350.0 };
	check(count(smmDCLVeinsByValueFrom(veins, elems, cut, floorValue, vals)) == 0, "at 0.7 x the price (the old labyrinth value) every vein would fall under 4,500: the floor reads the raw ask");
	float [string] noAsk;
	string [int] noVeins;
	check(count(smmDCLVeinsByValueFrom(veins, elems, noAsk, floorValue, vals)) == 0 && count(smmDCLVeinsByValueFrom(noVeins, elems, ask, floorValue, vals)) == 0, "no prices or no veins: nothing to mine");
	smmDCLGemValues["physical"] = 1425.0;
	check(smmDCLGemRawAskNow("physical") == 1425.0, "the raw ask takes no own-stock haircut");
	remove smmDCLGemValues["physical"];

	// --- Definitions, P(e) (a): the searched ask, with today's rule as fallback
	string ep = smmDEpoch();
	float [string] pe = smmDCLPeAsksFrom(ep + "|physical=1500,hot=0,cold=x,bogus=9", ep);
	check(count(pe) == 2 && pe["physical"] == 1500.0 && pe["hot"] == 0.0, "the day's asks parse; a bad number or an unknown element is dropped");
	check(count(smmDCLPeAsksFrom("1999-01-01:0:0|physical=1500", ep)) == 0 && count(smmDCLPeAsksFrom("", ep)) == 0, "another game day's asks, or none, are no searched ask");
	check(smmDCLPeFormatFrom(ep, pe) == ep + "|physical=1500,hot=0" && smmDCLPeAsksFrom(smmDCLPeFormatFrom(ep, pe), ep)["physical"] == 1500.0, "the asks round-trip");
	float [string] noSearch;
	check(smmDCLPeAskFrom(true, pe, "physical", 1425.0) == 1500.0, "a searched ask is (a)");
	check(smmDCLPeAskFrom(true, noSearch, "physical", 1425.0) == 1425.0, "no searched price: today's value, not 0");
	check(smmDCLPeAskFrom(true, pe, "hot", 1360.0) == 1360.0, "a search 3.3 would list nothing from (ask 0): today's value, not 0");
	check(smmDCLPeAskFrom(false, pe, "physical", 1425.0) == 1425.0, "crimboGemAskMall = false: today's rule");
	check(smmDCLPeSourceFrom(true, pe, "physical", "") == "searched" && smmDCLPeSourceFrom(true, noSearch, "physical", "").contains_text("no search this game day")
		&& smmDCLPeSourceFrom(true, pe, "hot", "no day average").contains_text("3.3 would list nothing: no day average")
		&& smmDCLPeSourceFrom(false, pe, "physical", "").contains_text("crimboGemAskMall is false"), "the journal says where each (a) came from");
	check(smmDCLPeSourceFrom(true, noSearch, "sleaze", "not searched: unknown").contains_text("not searched: unknown"), "a gem the run did not search says why, not \"no search this game day\" (#514 review)");
	check(smmDCLPeSourceFrom(true, pe, "physical", kSmmDCLPeKept) == kSmmDCLPeKept, "a failed search that keeps the day's earlier ask says so, not \"searched\" (#528 review)");
	check(smmDCLPeMergeFrom(pe, "physical", 0, 0) == 1500.0, "a later search that returned no price keeps the day's earlier ask (#514 review)");
	check(smmDCLPeMergeFrom(pe, "physical", 0, 1400) == 0.0, "a later search that priced the gem but would list nothing replaces it with 0");
	check(smmDCLPeMergeFrom(pe, "physical", 1450, 1451) == 1450.0 && smmDCLPeMergeFrom(noSearch, "physical", 0, 0) == 0.0, "a new ask replaces the old; with no earlier ask a failed search stores 0");
	smmDCLGemValues["physical"] = 1425.0; // today's rule, offline
	smmDCLGemValues["hot"] = 1360.0;
	check(smmDCLGemRawAskNow("physical") == 1425.0, "before the labyrinth's search the floor reads today's rule");
	smmDTestProps["_smm.daily.crimboPeAsk"] = ep + "|physical=1500,hot=0";
	check(smmDCLGemRawAskNow("physical") == 1500.0 && smmDCLGemRawAskNow("hot") == 1360.0, "after it the floor reads the searched ask; a gem with none keeps today's");
	smmDTestProps["smm.daily.crimboGemAskMall"] = "false";
	check(smmDCLGemRawAskNow("physical") == 1425.0, "crimboGemAskMall = false: the searched ask is not read");
	remove smmDTestProps["smm.daily.crimboGemAskMall"];
	smmDCLPeSearchNow("crimbo.labyrinth");
	check(smmDTestProps["_smm.daily.crimboPeAsk"] == ep + "|physical=1500,hot=0", "offline nothing is searched and the day's asks are left");
	remove smmDTestProps["_smm.daily.crimboPeAsk"];
	remove smmDCLGemValues["physical"];
	remove smmDCLGemValues["hot"];
	// The Giant Vein at 620 x P(e): giantValues prices Giant Veins, gemValues the piles.
	float [string] giantPe = { "physical": 1500.0 };
	string [string] noDeferred;
	SmmDCLUnknownEntry [string] noUnknowns;
	SmmDCLPile [int] peP = smmDCLPilesFrom(rows, false, gemValues, giantPe, none, noDeferred, noUnknowns, 0);
	float hotGiant = 0.0; float physGiant = 0.0; float physPile = 0.0;
	foreach i, p in peP { if (p.pos == "-640,600") physGiant = p.value; if (p.pos == "600,650") hotGiant = p.value; if (p.pos == "0,-100") physPile = p.value; }
	check(physGiant == 620.0 * 1500.0 && hotGiant == 620.0 * 1360.0, "a Giant Vein is 620 x P(e) where there is one, else 620 x the gem value");
	SmmDCLPile [int] plain = smmDCLPilesFrom(rows, false, gemValues);
	check(plain[9].pos == "0,-100" && physPile == plain[9].value && physPile > 0.0, "a gem pile is still priced at the gem value");

	smmDCPLoaded = false;
	smmDTestMode = false;
	if (failures == 0) print("PASS smmDailyCrimboTailTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboTailTest: " + failures + " of " + checks);
}
