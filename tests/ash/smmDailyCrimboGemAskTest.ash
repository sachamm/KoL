// Crimbo plan v5 (#469), issue #472: 3.3's gem ask from a mall search made at
// that store run, and 3.2's conversion cap. Every case is a pure function of
// its inputs: logged out, no search and no listing is made.
import <smmDailyDecisions.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }
boolean near(float a, float b) { return a - b < 0.001 && b - a < 0.001; }

// FIXTURE r29462: `searchmall` output in the summary format KoLmafia r29462
// prints (the same lines as the parser's fixture in smmDailyMuseumOrderTest).
// The live jar is r29555, whose output has not been saved yet: replace these
// built strings with the outputs of the owner's gCLI trial
// (`searchmall "<gem>" with limit 100`) once they exist.
string mall(string gem, string tiers) {
	buffer out;
	out.append("Searching for \"" + gem + "\"...\nSearch results:\n");
	foreach i, tier in split_string(tiers, ";") out.append("  " + tier + " meat\n");
	out.append("Requests complete.\n");
	return out.to_string();
}

SmmDCMarket market(float lastDay, float median) {
	SmmDCMarket m;
	m.lastDay = lastDay;
	m.median = median;
	return m;
}

void main() {
	smmDTestMode = true;
	clear(smmDTestProps);
	smmDTestEpoch = "20261224:232:1";

	// --- the tiers and the depth read (smmSpend.ash) ---------------------------
	string ruby = mall("Hell ruby", "1 @ 100;4 @ 750;30,000 @ 1,474;12,500 @ 1,480");
	SmmMallListing [int] tiers = smmSpendParseMallTiers(ruby);
	check(count(tiers) == 4 && tiers[0].price == 100 && tiers[0].quantity == 1 && tiers[2].price == 1474 && tiers[2].quantity == 30000,
		"the r29462 summary lines are read as tiers, commas and all");
	SmmMallListing [int] unsorted = smmSpendParseMallTiers("  10 @ 600 meat\r\n  5 @ 400 Meat\n3 @ 500 meat\nseal tooth (4 @ 400): Shop\n  0 @ 9 meat\n");
	check(count(unsorted) == 3 && unsorted[0].price == 400 && unsorted[1].price == 500 && unsorted[2].price == 600,
		"tiers come back cheapest first; other lines and empty tiers are left out");
	check(count(smmSpendParseMallTiers("")) == 0 && count(smmSpendParseMallTiers("Searching for \"Hell ruby\"...\n\nRequests complete.\n")) == 0,
		"an empty or failed search has no tiers");
	check(smmSpendMallDepthPriceFrom(tiers, 2000, 0, 0) == 1474 && smmSpendMallDepthPriceFrom(tiers, 5, 0, 0) == 750
		&& smmSpendMallDepthPriceFrom(tiers, 6, 0, 0) == 1474 && smmSpendMallDepthPriceFrom(tiers, 1, 0, 0) == 100,
		"the depth price is the lowest tier at which the cumulative quantity reaches the depth");
	check(smmSpendMallDepthPriceFrom(tiers, 30005, 0, 0) == 1474 && smmSpendMallDepthPriceFrom(tiers, 30006, 0, 0) == 1480
		&& smmSpendMallDepthPriceFrom(tiers, 42505, 0, 0) == 1480 && smmSpendMallDepthPriceFrom(tiers, 42506, 0, 0) == 0,
		"quantity short of the depth is no price, not the highest tier");
	check(smmSpendMallDepthPriceFrom(tiers, 0, 0, 0) == 0 && smmSpendMallDepthPriceFrom(smmSpendParseMallTiers(""), 200, 0, 0) == 0, "no depth or no tiers: no price");
	check(smmSpendSearchMallOutput($item[seal tooth]) == "" && smmSpendMallDepthPrice($item[seal tooth], 200, 0, 0) == 0
		&& smmSpendSearchMallOutput($item[none]) == "", "logged out no search is sent and there is no price");

	// --- 3.3's listed cases ----------------------------------------------------
	// day average 1,400, median 874, tier 1,420 -> ask 1,419 (today's rule: 1,278)
	string bulk1420 = mall("Hell ruby", "30,000 @ 1,420;9,000 @ 1,450");
	check(smmDCGemStoreAskFrom(true, market(1400, 874), 1420, bulk1420, 2000, 0, 0) == 1419, "day average 1,400, median 874, tier 1,420: ask 1,419");
	// setting false -> today's ask
	check(smmDCGemStoreAskFrom(false, market(1400, 874), 1420, bulk1420, 2000, 0, 0) == 1278 && smmDCRollingAskFrom(market(1400, 874), 1420) == 1278,
		"smm.daily.crimboGemAskMall false: today's ask, 1,278");
	check(smmDCGemStoreAskFrom(false, market(1400, 874), 1420, "", 2000, 0, 0) == 1278 && smmDCGemStoreAskFrom(false, market(1400, 874), 0, bulk1420, 2000, 0, 0) == 0
		&& smmDCGemStoreAskFrom(false, market(1400, 600), 1420, bulk1420, 2000, 0, 0) == 0,
		"setting false reads no search: KoLmafia's mall price and the old half-price guard decide");
	check(smmDCGemAskMallOn() && smmDSetting("crimboGemAskMall") == "true", "the gem ask ships on");
	smmDSet("smm.daily.crimboGemAskMall", "false");
	check(!smmDCGemAskMallOn(), "smm.daily.crimboGemAskMall = false switches it off");
	smmDSet("smm.daily.crimboGemAskMall", "");

	// day average 1,639, tier 1,170 -> ask 1,169 the same night, and a lot in the shop at 1,639 is repriced
	string bulk1170 = mall("Hell sapphire", "7,366 @ 1,639;40,000 @ 1,170;2,000 @ 1,200");
	SmmDCGemAsk falling = smmDCGemAskFrom(1639, bulk1170, 2000, 1639, 7366);
	check(falling.ask == 1169 && falling.searched == 1170 && falling.block == "" && smmDCGemRepriceFrom(falling.ask, 7366, 1639),
		"day average 1,639, tier 1,170: ask 1,169 the same night, the lot at 1,639 repriced");

	// mall - 1 under half the day average -> nothing listed, one alert
	SmmDCGemAsk half = smmDCGemAskFrom(3000, bulk1420, 2000, 0, 0);
	check(half.ask == 0 && half.searched == 1420 && half.block.contains_text("under half the day average") && !half.parked,
		"mall - 1 under half the day average: nothing listed");
	check(smmDCGemAskFrom(2838, bulk1420, 2000, 0, 0).ask == 1419 && smmDCGemAskFrom(2839, bulk1420, 2000, 0, 0).ask == 0, "exactly half the day average still lists");
	// no day average, or no price from the search -> nothing listed or repriced, one alert
	SmmDCGemAsk noAverage = smmDCGemAskFrom(0, bulk1420, 2000, 1500, 300);
	SmmDCGemAsk noPrice = smmDCGemAskFrom(1400, "", 2000, 1500, 300);
	check(noAverage.ask == 0 && noAverage.block == "no day average" && !smmDCGemRepriceFrom(noAverage.ask, 300, 1500), "no day average: nothing listed or repriced");
	check(noPrice.ask == 0 && noPrice.searched == 0 && noPrice.block.contains_text("no price from the search") && !smmDCGemRepriceFrom(noPrice.ask, 300, 1500),
		"no price from the search: nothing listed or repriced");
	// five one-a-buyer lots at 750 under a bulk tier of 1,474 -> ask 1,473
	check(smmDCGemAskFrom(1362, mall("Hell ruby", "5 @ 750;30,000 @ 1,474"), 2000, 0, 0).ask == 1473, "five one-a-buyer lots at 750 under a bulk tier of 1,474: ask 1,473");
	// 1,300 emeralds at 400 under a bulk tier of 500 -> ask 499; 2,500 at 400 under 500 -> ask 399
	check(smmDCGemAskFrom(490, mall("Hell emerald", "1,300 @ 400;25,000 @ 500"), 2000, 0, 0).ask == 499, "1,300 emeralds at 400 under a bulk tier of 500: ask 499");
	check(smmDCGemAskFrom(490, mall("Hell emerald", "2,500 @ 400;25,000 @ 500"), 2000, 0, 0).ask == 399, "2,500 at 400 under 500: ask 399");
	// diamond with 150 at 1,400 and 120 at 1,450 -> ask 1,449
	SmmDCGemAsk diamond = smmDCGemAskFrom(1570, mall("Hell diamond", "150 @ 1,400;120 @ 1,450;5,000 @ 1,690"), 200, 0, 0);
	check(diamond.ask == 1449 && diamond.tier200 == 1450 && diamond.tier2000 == 1690 && diamond.depth == 200,
		"diamond with 150 at 1,400 and 120 at 1,450: ask 1,449, both tiers kept for the line");
	// fewer units returned than the depth -> nothing listed or repriced, one alert
	SmmDCGemAsk shortRead = smmDCGemAskFrom(490, mall("Hell emerald", "1,300 @ 400;699 @ 500"), 2000, 0, 0);
	check(shortRead.ask == 0 && shortRead.searched == 0 && shortRead.tier200 == 400 && shortRead.tier2000 == 0
		&& shortRead.block.contains_text("1999 units returned") && shortRead.block.contains_text("2000"),
		"fewer units returned than the depth: nothing listed or repriced: " + shortRead.block);
	// one alert a store run, naming every gem; none when nothing is blocked
	string [int] blocked;
	check(smmDCGemAskAlertFrom(blocked) == "", "nothing blocked: no alert");
	blocked[0] = "Hell ruby (" + half.block + ")";
	blocked[1] = "Hell emerald (" + shortRead.block + ")";
	blocked[2] = "Hell sapphire (" + noAverage.block + ")";
	string alert = smmDCGemAskAlertFrom(blocked);
	check(alert.starts_with("ALERT gem ask: ") && alert.contains_text("Hell ruby") && alert.contains_text("Hell emerald") && alert.contains_text("Hell sapphire (no day average)")
		&& !alert.contains_text("\n"), "one alert names every gem with nothing listed: " + alert);

	// two store runs in one session with the bulk tier moved from 1,420 to 1,300 -> asks 1,419 and 1,299, the lot repriced
	SmmDCGemAsk firstRun = smmDCGemAskFrom(1400, mall("Hell ruby", "30,000 @ 1,420"), 2000, 0, 0);
	SmmDCGemAsk secondRun = smmDCGemAskFrom(1400, mall("Hell ruby", "28,000 @ 1,300;3,100 @ 1,419;30,000 @ 1,420"), 2000, firstRun.ask, 3100);
	check(firstRun.ask == 1419 && secondRun.ask == 1299 && smmDCGemRepriceFrom(secondRun.ask, 3100, firstRun.ask),
		"two store runs, bulk tier 1,420 then 1,300: asks 1,419 and 1,299, the lot repriced");
	// own lot of 5,000 at 1,300 under others' bulk tier at 1,420 -> repriced to 1,419
	SmmDCGemAsk ownUnder = smmDCGemAskFrom(1400, mall("Hell ruby", "5,000 @ 1,300;30,000 @ 1,420"), 2000, 1300, 5000);
	check(ownUnder.ask == 1419 && smmDCGemRepriceFrom(ownUnder.ask, 5000, 1300), "own lot of 5,000 at 1,300 under others' bulk at 1,420: repriced up to 1,419");
	// own lot at 1,419 under that tier -> left at 1,419, the night's gems added at 1,419
	SmmDCGemAsk ownAtAsk = smmDCGemAskFrom(1400, mall("Hell ruby", "5,000 @ 1,419;30,000 @ 1,420"), 2000, 1419, 5000);
	check(ownAtAsk.ask == 1419 && !smmDCGemRepriceFrom(ownAtAsk.ask, 5000, 1419), "own lot at 1,419 under that tier: left, the night's gems join it at 1,419");
	check(smmDCGemAskFrom(1400, mall("Hell ruby", "500 @ 1,415;5,000 @ 1,419;30,000 @ 1,420"), 2000, 1419, 5000).ask == 1419
		&& smmDCGemAskFrom(1400, mall("Hell ruby", "2,500 @ 1,300;5,000 @ 1,419;30,000 @ 1,420"), 2000, 1419, 5000).ask == 1299,
		"500 undercutting the own lot are one buyer's purchase; 2,500 are supply");
	check(smmDCGemAskFrom(1400, mall("Hell ruby", "7,000 @ 1,419;30,000 @ 1,420"), 2000, 1419, 5000).ask == 1418,
		"others matching the own price with 2,000 or more: 1 lower");
	// shop copy says 5,000 at 1,300 and the search shows 800 at 1,300 -> that tier counts 0, not -4,200
	string partSold = mall("Hell ruby", "800 @ 1,300;1,500 @ 1,410;30,000 @ 1,420");
	SmmDCGemAsk stale = smmDCGemAskFrom(1400, partSold, 2000, 1300, 5000);
	SmmDCGemAsk absent = smmDCGemAskFrom(1400, mall("Hell ruby", "1,500 @ 1,410;30,000 @ 1,420"), 2000, 0, 0);
	check(stale.ask == 1419 && stale.ask == absent.ask && stale.tier200 == 1410,
		"shop copy 5,000 at 1,300, search 800 at 1,300: the tier counts 0, not -4,200, and the ask is as if the lot were not there");
	SmmMallListing [int] partTiers = smmSpendParseMallTiers(partSold);
	check(smmSpendMallDepthPriceFrom(partTiers, 1500, 1300, 5000) == 1410 && smmSpendMallDepthPriceFrom(partTiers, 1501, 1300, 5000) == 1420
		&& smmSpendMallDepthPriceFrom(partTiers, 800, 1300, 300) == 1410 && smmSpendMallDepthPriceFrom(partTiers, 500, 1300, 300) == 1300,
		"the own lot leaves only its own tier, and no more than it holds; no other tier is touched");
	check(smmDCGemOwnQtyFrom(5000, 0) == 5000 && smmDCGemOwnQtyFrom(5000, 3) == 3 && smmDCGemOwnQtyFrom(2, 3) == 2 && smmDCGemOwnQtyFrom(0, 3) == 0 && smmDCGemOwnQtyFrom(-4, 0) == 0,
		"the own lot counts as the search counts it: its stock, or its per-buyer limit when smaller");
	check(smmDCGemAskFrom(1400, mall("Hell ruby", "5 @ 1,300;30,000 @ 1,420"), 2000, 1300, smmDCGemOwnQtyFrom(5000, 3)).ask == 1419,
		"a limited own lot leaves its tier by its limit");

	// a hand-listed lot -> repriced and added to (the #370 skip is lifted for the six gems)
	check(smmDCStoreOwnLotFrom(false, true, 4240) && smmDCGemRepriceFrom(1419, 4240, 1639), "a hand-listed gem lot is repriced and added to");
	check(!smmDCStoreOwnLotFrom(false, false, 4240) && smmDCStoreOwnLotFrom(true, false, 4240) && !smmDCStoreOwnLotFrom(false, true, 0),
		"with the setting false, or for another item, only a lot the run made is its own");
	// a lot at 999,999,999 or at 999,999,999,999 -> untouched, one line saying parked; a lot at 999,999 -> repriced
	foreach parkedAt in $ints[1000000, 999999999, 999999999999] {
		SmmDCGemAsk parked = smmDCGemAskFrom(1400, bulk1420, 2000, parkedAt, 4240);
		parked.lot = 4240;
		string parkedLine = smmDCGemAskLineFrom("Hell ruby", parked);
		check(parked.parked && parked.ask == 0 && !smmDCGemRepriceFrom(parked.ask, 4240, parkedAt) && parkedLine.contains_text("parked") && !parkedLine.contains_text("\n"),
			"a lot at " + parkedAt + " is left, and its one line says parked: " + parkedLine);
	}
	check(smmDCGemAskFrom(1400, bulk1420, 2000, 999999999, 4240).block == "parked", "a parked lot is not one for the alert: its block is only 'parked'");
	SmmDCGemAsk nearParked = smmDCGemAskFrom(1400, mall("Hell ruby", "4,240 @ 999,999;30,000 @ 1,420"), 2000, 999999, 4240);
	check(!nearParked.parked && nearParked.ask == 1419 && smmDCGemRepriceFrom(nearParked.ask, 4240, 999999), "a lot at 999,999 is repriced");
	check(!smmDCGemAskFrom(1400, bulk1420, 2000, 999999999, 0).parked, "no lot in the shop: nothing is parked");

	// --- the journal line, the depths and the live readers, logged out ---------
	SmmDCGemAsk logged = smmDCGemAskFrom(1362.4, mall("Hell ruby", "5 @ 750;300 @ 1,470;30,000 @ 1,474"), 2000, 1480, 4240);
	logged.lot = 4240;
	logged.cachedBefore = 1500;
	logged.cachedAge = 0.2083;
	logged.fifthAfter = 750;
	string line = smmDCGemAskLineFrom("Hell ruby", logged);
	check(line == "gem ask Hell ruby: ask 1473, searched 1474 (depth 2000), 200-unit tier 1470, 2000-unit tier 1474, cached 1500 (0.21 days old), fifth unit after 750, day average 1362, lot 4240 at 1480",
		"one line a gem with every field 3.3 lists: " + line);
	SmmDCGemAsk bare = smmDCGemAskFrom(0, "", 200, 0, 0);
	string bareLine = smmDCGemAskLineFrom("Hell diamond", bare);
	check(bareLine.starts_with("gem ask Hell diamond: ask none, searched none (depth 200), 200-unit tier none, 2000-unit tier none, cached none, fifth unit after none, day average none, lot 0; nothing listed or repriced: no price from the search"),
		"a line with nothing known says so: " + bareLine);
	smmDCItemTestOverride["hell diamond"] = $item[twinkly wad];
	smmDCItemTestOverride["hell ruby"] = $item[hot wad];
	check(smmDCGemAskDepth($item[twinkly wad]) == 200 && smmDCGemAskDepth($item[hot wad]) == 2000 && smmDCGemAskDepth($item[none]) == 2000,
		"depth 200 for the diamond, 2,000 for the pile gems");
	check(count(smmDCGemAsksNow("crimbo.store")) == 0 && smmDGet(kSmmDCGemAskKey + $item[hot wad].to_int()) == "", "logged out the store reads no shop, makes no search and writes no line");
	string prevTier = smmPricegunSetContext("cacheonly");
	SmmDCGemAsk offline = smmDCGemAskSearchNow($item[hot wad]);
	smmPricegunSetContext(prevTier);
	check(offline.ask == 0 && offline.searched == 0 && offline.lot == 0 && offline.depth == 2000 && offline.block != "", "logged out one gem's read has no price and no ask: " + offline.block);
	smmDCStoreGemNow("crimbo.store", $item[hot wad], "Hell ruby", 0, 0);
	check(smmDGet("_smm.daily.crimboListed." + $item[hot wad].to_int()) == "" && smmDGet("smm.daily.crimboManagedShop") == "", "an ask of 0 lists and manages nothing");
	clear(smmDCItemTestOverride);

	// smmdaily decisions prints the store step's last ask with its time and makes no search
	check(smmDDecGemAskPlan(120, "").contains_text("crimbo.store has made no mall search today"), "decisions: no store run yet today");
	string decided = smmDDecGemAskPlan(120, "21:14:03|1473|" + line);
	check(decided.starts_with("120 at 1473 (crimbo.store's last ask, at 21:14:03") && decided.contains_text(line), "decisions: the last ask and its time: " + decided);
	check(smmDDecGemAskPlan(120, "21:14:03|0|" + bareLine).starts_with("nothing (crimbo.store's last ask, at 21:14:03"), "decisions: a gem with no ask lists nothing");
	check(smmDDecGemAskPlan(0, "21:14:03|1473|" + line).starts_with("nothing (crimbo.store's last ask, at 21:14:03"), "decisions: nothing to list reads nothing, not 0 at the ask");

	// --- 3.2: the conversion cap -----------------------------------------------
	check(smmDCSalesCap(56, true) == 14 && smmDCSalesCap(228, true) == 57 && smmDCSalesCap(6, true) == 1 && smmDCSalesCap(0, true) == 1,
		"store-made rows: a quarter of the volume, no longer at most 3");
	check(smmDCSalesCap(56, true) == smmDCSalesCap(56, false) && smmDCSalesCap(2, true, true) == 1 && smmDCSalesCap(2, false, true) == 5,
		"the early-liquidity floor still leaves store-made rows out");
	check(smmDCOldSalesShareFrom(57, 0, 0) == 3 && smmDCOldSalesShareFrom(2, 0, 0) == 2 && smmDCOldSalesShareFrom(57, 2, 0) == 1 && smmDCOldSalesShareFrom(57, 9, 0) == 0
		&& smmDCOldSalesShareFrom(57, 3, 3) == 3 && smmDCOldSalesShareFrom(57, 5, 3) == 1 && smmDCOldSalesShareFrom(-1, -2, -3) == 0,
		"the sale copies the limit of 3 allowed: 3 less unsold stock not made today");
	check(smmDCArbitrageOk(0.7 * 3000, 3000, 1, 0.7 * 1360, 1360) && !smmDCArbitrageOk(0.7 * 1500, 1500, 1, 0.7 * 1360, 1360),
		"a 1-gem copy beyond them passes the margin test only when the item is worth about 1.64 x its gem");
	int [string] vol;
	vol["20261220"] = 154; vol["20261221"] = 376; vol["20261222"] = 154;
	check(near(smmDCThreeDayVolumeFrom(vol, "20261223"), 228.0) && smmDCSalesCap(smmDCCapVolumeFrom(smmDCThreeDayVolumeFrom(vol, "20261223"), 154, true), true) == 57,
		"the mean of the three whole days: 228 a day, a cap of 57 (yesterday alone gave 38)");
	vol["20261223"] = 12;
	check(near(smmDCThreeDayVolumeFrom(vol, "20261223"), 228.0), "today's part-day bucket is not one of the three");
	vol["20261219"] = 9000;
	check(near(smmDCThreeDayVolumeFrom(vol, "20261223"), 228.0), "a fourth day back is not counted");
	clear(vol); vol["20261222"] = 376;
	check(near(smmDCThreeDayVolumeFrom(vol, "20261223"), 376.0), "an item one day old: that day, not a third of it");
	vol["20261221"] = 154;
	check(near(smmDCThreeDayVolumeFrom(vol, "20261223"), 265.0), "two days old: the mean of two");
	clear(vol); vol["20261220"] = 90; vol["20261222"] = 30;
	check(near(smmDCThreeDayVolumeFrom(vol, "20261223"), 40.0), "a day without sales inside the span counts 0");
	clear(vol); vol["20261219"] = 30; vol["20261220"] = 60; vol["20261221"] = 90;
	check(near(smmDCThreeDayVolumeFrom(vol, "20261223"), 60.0) && near(smmDCThreeDayVolumeFrom(vol, ""), 60.0) && near(smmDCThreeDayVolumeFrom(vol, "20270102"), 60.0),
		"the span ends at the newest whole day on record, also across a year end or without a date");
	clear(vol); vol["20261223"] = 40;
	check(smmDCThreeDayVolumeFrom(vol, "20261223") == 0 && smmDCNewestWholeDayFrom(vol, "20261223") == 0 && smmDCCapVolumeFrom(0, 40, false) == 40
		&& smmDCCapVolumeFrom(228.7, 40, true) == 228 && smmDCCapVolumeFrom(0, -3, false) == 0,
		"no whole day yet: the newest bucket alone, as before");
	clear(vol); vol["20261220"] = 0; vol["20261221"] = 0; vol["20261222"] = 0; vol["20261223"] = 400;
	check(smmDCThreeDayVolumeFrom(vol, "20261223") == 0 && smmDCNewestWholeDayFrom(vol, "20261223") > 0 && smmDCCapVolumeFrom(0, 400, true) == 0
		&& smmDCSalesCap(smmDCCapVolumeFrom(smmDCThreeDayVolumeFrom(vol, "20261223"), 400, true), true) == 1,
		"zero-volume whole days and 400 sold so far today: the mean of 0 stands, a cap of 1, not 100 (#495)");
	clear(vol); vol["bad"] = 7;
	check(smmDCThreeDayVolumeFrom(vol, "20261223") == 0, "an unreadable date is no day");
	SmmDCMarket parsed = smmDCParseMarket("{\"history\":[{\"date\":\"2026-12-20T00:00:00.000Z\",\"volume\":154,\"price\":{\"__decimal__\":\"24000\"}},"
		+ "{\"date\":\"2026-12-22T00:00:00.000Z\",\"volume\":154,\"price\":{\"__decimal__\":\"24500\"}},"
		+ "{\"date\":\"2026-12-21T00:00:00.000Z\",\"volume\":376,\"price\":{\"__decimal__\":\"23000\"}},"
		+ "{\"date\":\"2026-12-23T00:00:00.000Z\",\"volume\":12,\"price\":{\"__decimal__\":\"25000\"}}]}", 1, "20261223");
	check(near(parsed.threeDayVolume, 228.0) && parsed.lastDayVolume == 12 && parsed.wholeDay, "the market read carries the 3-day mean beside the newest bucket");
	parsed = smmDCParseMarket("{\"history\":[{\"date\":\"2026-12-21T00:00:00.000Z\",\"volume\":0,\"price\":{\"__decimal__\":\"24000\"}},"
		+ "{\"date\":\"2026-12-22T00:00:00.000Z\",\"volume\":0,\"price\":{\"__decimal__\":\"24500\"}},"
		+ "{\"date\":\"2026-12-23T00:00:00.000Z\",\"volume\":400,\"price\":{\"__decimal__\":\"25000\"}}]}", 1, "20261223");
	check(parsed.wholeDay && parsed.threeDayVolume == 0 && parsed.lastDayVolume == 400
		&& smmDCSalesCap(smmDCCapVolumeFrom(parsed.threeDayVolume, parsed.lastDayVolume, parsed.wholeDay), true) == 1,
		"the market read keeps a zero-volume whole-day history apart from none (#495)");
	parsed = smmDCParseMarket("{\"history\":[{\"date\":\"2026-12-23T00:00:00.000Z\",\"volume\":40,\"price\":{\"__decimal__\":\"25000\"}}]}", 1, "20261223");
	check(!parsed.wholeDay && smmDCCapVolumeFrom(parsed.threeDayVolume, parsed.lastDayVolume, parsed.wholeDay) == 40,
		"the market read of an item first sold today has no whole day");

	// --- #773: a spend-down does not search again a gem searched minutes earlier ---
	int now = 1798500000000;
	int minute = 60000;
	string ep = smmDEpoch();
	float [string] prev = smmDCLPeAsksFrom(ep + "|physical=1110,hot=997,cold=0", ep);
	float [string] at;
	smmDCLPeStamp(at, "physical", 1111, now - 9 * minute);
	smmDCLPeStamp(at, "hot", 998, now - 11 * minute);
	smmDCLPeStamp(at, "cold", 500, now - minute);
	smmDCLPeStamp(at, "stench", 700, now - minute);
	check(at["physical"] == (now - 9 * minute).to_float() && count(at) == 4, "a search that priced the gem records its time");
	smmDCLPeStamp(at, "hot", 0, now); smmDCLPeStamp(at, "spooky", 0, now);
	check(at["hot"] == (now - 11 * minute).to_float() && !(at contains "spooky"), "a search with no price is not a fresh search");
	string atRaw = smmDCLPeFormatFrom(ep, at);
	float [string] atRead = smmDCLPeAsksFrom(atRaw, ep);
	check(count(atRead) == 4 && atRead["physical"] == at["physical"] && atRead["cold"] == at["cold"], "the times round-trip to the millisecond: " + atRaw);
	check(count(smmDCLPeAsksFrom(atRaw, "20261225:232:1")) == 0 && count(smmDCLPeAsksFrom("", ep)) == 0, "another game day's times, or none, make nothing fresh");
	check(smmDCLPeFreshFrom(prev, at, "physical", now), "searched 9 minutes ago: fresh");
	check(!smmDCLPeFreshFrom(prev, at, "hot", now), "searched 11 minutes ago: stale");
	check(smmDCLPeFreshFrom(prev, at, "cold", now), "a fresh search 3.3 would list nothing from is not repeated either");
	check(!smmDCLPeFreshFrom(prev, at, "stench", now), "a time without an ask is not fresh");
	check(!smmDCLPeFreshFrom(prev, at, "sleaze", now), "a gem never searched is not fresh");
	check(smmDCLPeFreshFrom(prev, at, "physical", now + minute - 1) && !smmDCLPeFreshFrom(prev, at, "physical", now + minute), "exactly 10 minutes old is stale");
	check(!smmDCLPeFreshFrom(prev, at, "physical", now - 10 * minute), "a time in the future (a clock set back) is not fresh");
	float [string] store;
	boolean [string] due = smmDCLPeToSearchFrom(true, store, prev, at, now);
	check(count(due) == 4 && !(due contains "physical") && !(due contains "cold") && due["hot"] && due["stench"], "a bounded run skips the fresh gems and searches the stale and unsearched ones");
	store["hot"] = 1289.0;
	due = smmDCLPeToSearchFrom(true, store, prev, at, now);
	check(count(due) == 3 && !(due contains "hot"), "a newer store ask spares the stale gem its search");
	check(count(smmDCLPeToSearchFrom(false, store, prev, at, now)) == 6, "an unbounded run searches all six, fresh or not");
	check(smmDCLPeSourceFrom(true, prev, "physical", kSmmDCLPeFresh) == kSmmDCLPeFresh && smmDCLPeSourceFrom(true, prev, "cold", kSmmDCLPeFresh).contains_text("3.3 would list nothing"),
		"the journal says a fresh ask was kept, not searched");
	// The run itself, offline: the store's newer ask wins over a fresh search; a fresh gem without one keeps its ask.
	string savedJournal = smmDJournalOverride;
	smmDJournalOverride = "smm-daily-crimbo-gem-ask-test.txt";
	clear(smmDJournal); smmDJournalLoaded = true; smmDJournalEpoch = ep;
	SmmDLine asksLine; asksLine.epoch = ep; asksLine.at = "18:20:12"; asksLine.note = kSmmDCLPeLine + "physical 1110 searched; hot 997 searched";
	SmmDLine storeLine; storeLine.epoch = ep; storeLine.at = "18:25:00"; storeLine.note = "gem ask Hell diamond: ask 1289, searched 1290 (depth 200)";
	smmDJournal[1] = asksLine; smmDJournal[2] = storeLine;
	smmDCItemTestOverride["hell diamond"] = $item[seal tooth];
	smmDSet(kSmmDCGemAskKey + $item[seal tooth].to_int(), "18:25:00|1289|" + storeLine.note);
	smmDSet(kSmmDCLPeAskKey, ep + "|physical=1110,hot=997");
	clear(at); smmDCLPeStamp(at, "physical", 1111, now_to_int()); smmDCLPeStamp(at, "hot", 998, now_to_int());
	string stamped = smmDCLPeFormatFrom(ep, at);
	smmDSet(kSmmDCLPeSearchedAtKey, stamped);
	foreach elem in $strings[cold, stench, spooky, sleaze] smmDCLGemValues[elem] = 100.0; // today's rule, offline
	smmDCLPeSearchNow("garbo.final", true);
	check(smmDCLPeAsksNow()["physical"] == 1289.0 && smmDCLPeAsksNow()["hot"] == 997.0, "the store's newer ask overrides a fresh search; the other fresh ask stands");
	check(smmDJournal[3].note.contains_text("physical 1289 " + kSmmDCLPeStore) && smmDJournal[3].note.contains_text("hot 997 " + kSmmDCLPeFresh), "and the journal says so: " + smmDJournal[3].note);
	check(smmDGet(kSmmDCLPeSearchedAtKey) == stamped, "a run that searched nothing leaves the search times alone");
	clear(smmDCLGemValues); clear(smmDCItemTestOverride); clear(smmDTestProps); clear(smmDJournal);
	map_to_file(smmDJournal, smmDJournalOverride);
	smmDJournalLoaded = false; smmDJournalEpoch = ""; smmDJournalOverride = savedJournal;

	smmDTestMode = false;
	if (failures == 0) print("PASS smmDailyCrimboGemAskTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboGemAskTest: " + failures + " of " + checks);
}
