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
	// #766: a bounded run takes the store's newer asks. 28 Dec: the labyrinth searched the diamond
	// at 1,110 (18:20), the store at 1,289 (18:42), and garbo.final ranked its veins at 1,110 (18:47).
	string savedJournal = smmDJournalOverride; string savedEpoch = smmDTestEpoch; string savedRun = smmDRunEpoch;
	smmDJournalOverride = "smm-daily-crimbo-tail-test.txt";
	smmDTestEpoch = "20261228:231:1"; smmDRunEpoch = "";
	string day = smmDEpoch();
	string storeKey = "_smm.daily.crimboGemAsk.";
	smmDCItemTestOverride["hell diamond"] = $item[seal tooth];
	smmDCItemTestOverride["hell ruby"] = $item[turtle totem];
	string diamondKey = storeKey + $item[seal tooth].to_int();
	string rubyKey = storeKey + $item[turtle totem].to_int();
	string storeLine(string gem, string ask, string searched, string end) {
		return "gem ask " + gem + ": ask " + ask + ", searched " + searched + " (depth 200), 200-unit tier " + searched + ", 2000-unit tier " + searched
			+ ", cached 1111 (0.02 days old), fifth unit after " + searched + ", day average 1109, lot 649 at 1868" + end;
	}
	SmmDLine journalLine(string epoch, string at, string text) { SmmDLine l; l.epoch = epoch; l.at = at; l.task = "t"; l.event = "NOTE"; l.note = text; return l; }
	void morning(int diamond) { // the labyrinth's own search
		clear(smmDJournal); smmDJournalLoaded = true; smmDJournalEpoch = day;
		smmDJournal[1] = journalLine(day, "18:20:12", kSmmDCLPeLine + "physical " + diamond + " searched; hot 997 searched");
		smmDTestProps["_smm.daily.crimboPeAsk"] = day + "|physical=" + diamond + ",hot=997";
		remove smmDTestProps[diamondKey]; remove smmDTestProps[rubyKey];
	}
	void store(int seq, string epoch, string key, string at, string ask, string text) {
		smmDJournal[seq] = journalLine(epoch, at, text);
		smmDTestProps[key] = at + "|" + (ask == "none" ? "0" : ask) + "|" + text;
	}
	string up = storeLine("Hell diamond", "1289", "1290", "");
	morning(1110);
	smmDCLPeSearchNow("garbo.final", true);
	check(smmDCLGemRawAskNow("physical") == 1110.0 && count(smmDJournal) == 1, "no store run since: the day's ask stands offline, and nothing is logged");
	store(2, day, diamondKey, "18:42:45", "1289", up);
	smmDCLPeSearchNow("crimbo.labyrinth");
	check(smmDCLGemRawAskNow("physical") == 1110.0, "an unbounded run searches for itself and does not take the store's ask");
	smmDCLPeSearchNow("garbo.final", true);
	check(smmDCLGemRawAskNow("physical") == 1289.0 && smmDCLGemRawAskNow("hot") == 997.0, "1,110 -> 1,289: the newer store ask is taken; a gem without one keeps the day's (got " + smmDCLGemRawAskNow("physical") + ")");
	check(smmDJournal[3].note.starts_with(kSmmDCLPeLine + "physical 1289 " + kSmmDCLPeStore) && smmDJournal[3].note.contains_text("hot 997 " + kSmmDCLPeKept), "the journal says where each came from: " + smmDJournal[3].note);
	smmDCLPeSearchNow("diet.finish", true);
	check(count(smmDJournal) == 3 && smmDCLGemRawAskNow("physical") == 1289.0, "the same quote is not taken twice");
	store(4, day, diamondKey, "18:55:00", "640", storeLine("Hell diamond", "640", "641", ""));
	smmDCLPeSearchNow("diet.finish", true);
	check(smmDCLGemRawAskNow("physical") == 640.0, "a price collapse is taken as well: the newest ask, not the highest");
	// the store's own line, written and set as smmDCStoreSnapshotNow does, through the journal file and back
	morning(1110);
	SmmDCGemAsk live; live.ask = 1289; live.searched = 1290; live.depth = 200; live.tier200 = 1290; live.tier2000 = 1290; live.cachedBefore = 1111;
	live.cachedAge = 0.02; live.fifthAfter = 1290; live.dayAverage = 1109.4; live.lot = 649; live.ownPrice = 1868; live.ownQty = 100;
	string liveText = smmDCGemAskLineFrom("Hell diamond", live);
	SmmDLine liveLine = smmDLog("crimbo.store.lab", "NOTE", liveText);
	smmDSet(kSmmDCGemAskKey + $item[seal tooth].to_int(), liveLine.at + "|" + live.ask + "|" + liveText);
	smmDJournalLoaded = false;
	smmDCLPeSearchNow("garbo.final", true);
	check(smmDCLGemRawAskNow("physical") == 1289.0, "a quote from the store's own writer is read back after the journal reloads: " + liveText);
	// older than the labyrinth's own search
	morning(1110);
	store(0, day, diamondKey, "18:10:00", "1289", up);
	smmDCLPeSearchNow("garbo.final", true);
	check(smmDCLGemRawAskNow("physical") == 1110.0, "a store ask from before the labyrinth's search is not newer");
	// another game day's quote, and one the journal does not show
	morning(1110);
	store(2, "20261227:231:1", diamondKey, "18:42:45", "1289", up);
	smmDCLPeSearchNow("garbo.final", true);
	check(smmDCLGemRawAskNow("physical") == 1110.0, "a stale epoch's quote is ignored");
	morning(1110);
	smmDTestProps[diamondKey] = "18:42:45|1289|" + up;
	smmDCLPeSearchNow("garbo.final", true);
	check(smmDCLGemRawAskNow("physical") == 1110.0, "a quote with no journal line this game day is not verified, so not taken");
	// blocked and unavailable searches
	morning(1110);
	store(2, day, diamondKey, "18:42:45", "none", storeLine("Hell diamond", "none", "none", "; nothing listed or repriced: no price from the search (12 units returned, own lot included; the depth is 200)"));
	smmDCLPeSearchNow("garbo.final", true);
	check(smmDCLGemRawAskNow("physical") == 1110.0, "a store search with no price keeps the day's ask");
	store(3, day, diamondKey, "18:43:00", "none", storeLine("Hell diamond", "none", "none", "; parked: priced at 1000000 or more, so the lot is left and no search was made"));
	smmDCLPeSearchNow("garbo.final", true);
	check(smmDCLGemRawAskNow("physical") == 1110.0, "a parked lot is no quote");
	store(4, day, diamondKey, "18:44:00", "none", storeLine("Hell diamond", "none", "500", "; nothing listed or repriced: mall - 1 (499) is under half the day average of 1109"));
	smmDCLPeSearchNow("garbo.final", true);
	check(smmDCLGemRawAskNow("physical") == 1425.0, "a priced gem 3.3 would not list falls back to today's rule, never to 0 or the old ask");
	morning(1110);
	store(2, day, diamondKey, "18:42:45", "1289", up);
	smmDTestProps["smm.daily.crimboGemAskMall"] = "false";
	smmDCLPeSearchNow("garbo.final", true);
	remove smmDTestProps["smm.daily.crimboGemAskMall"];
	check(smmDCLGemRawAskNow("physical") == 1110.0, "crimboGemAskMall = false takes no store ask");
	check(smmDCLStoreQuoteFrom("", smmDJournal, day).seq == 0 && smmDCLStoreQuoteFrom("18:42:45|1289", smmDJournal, day).seq == 0
		&& smmDCLStoreQuoteFrom("18:42:45|1289|" + up, smmDJournal, "").seq == 0 && smmDCLStoreQuoteFrom("18:42:45|1289|" + up, smmDJournal, day).searched == 1290, "a malformed quote is no quote");
	string tailSrc = file_to_buffer("scripts/smmDailyCrimboLabyrinth.ash").to_string();
	int coreAt = tailSrc.index_of("void smmDCLRunCore(");
	int searchAt = tailSrc.index_of("smmDCLPeSearchNow(task, bounded);", coreAt);
	check(coreAt > 0 && searchAt > coreAt && searchAt < tailSrc.index_of("while (noProg<10){", coreAt)
		&& tailSrc.index_of("smmDCLPeSearchNow(", searchAt + 10) < 0, "a run refreshes once, before its first ranking, not once a pass or a turn");
	clear(smmDCItemTestOverride);
	clear(smmDJournal);
	map_to_file(smmDJournal, smmDJournalOverride);
	smmDJournalLoaded = false; smmDJournalEpoch = "";
	smmDJournalOverride = savedJournal; smmDTestEpoch = savedEpoch; smmDRunEpoch = savedRun;
	remove smmDTestProps[diamondKey]; remove smmDTestProps["_smm.daily.crimboPeAsk"];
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
