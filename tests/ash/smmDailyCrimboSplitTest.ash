// Offline tests for #390/#392 PR-B1: turn split, O, X, P(e), veins, floor, potion test, store rows, vapor rubies.
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }
boolean near(float a, float b) { return a - b < 0.5 && b - a < 0.5; }
boolean nearRate(float a, float b) { return a - b < 0.001 && b - a < 0.001; }

void main() {
	// Turn split definitions
	float [int] v4;
	v4[0] = 50000; v4[1] = 6000; v4[2] = 4000; v4[3] = 3000;
	SmmDCSplit noAccess = smmDCSTurnSplitFrom(v4, 4, 4500, 40000, 120000);
	check(noAccess.k == 4, "noAccess k=4");
	check(noAccess.turns - noAccess.k == 0, "noAccess garbo turns=0");
	check(near(noAccess.objective, 63000), "noAccess obj=63k");
	check(near(noAccess.outside, 3000), "noAccess O=3k");
	SmmDCSplit access = smmDCSTurnSplitFrom(v4, 4, 4500, 40000, smmDCSTicketFrom(false, true, 120000));
	check(access.k == 2, "access k=2");
	check(near(access.outside, 6000), "access O=6k");
	check(near(access.objective, 105000), "access obj=105k");
	check(smmDCSTicketFrom(true, false, 120000) == 0 && smmDCSTicketFrom(false, false, 120000) == 120000, "ticket access");
	float [int] v4r;
	v4r[0] = 3000; v4r[1] = 50000; v4r[2] = 4000; v4r[3] = 6000;
	check(smmDCSTurnSplitFrom(v4r, 4, 4500, 40000, 0).k == 2, "unsorted split");
	float [int] low; low[0] = 1000;
	SmmDCSplit garboOnly = smmDCSTurnSplitFrom(low, 3, 4500, 40000, 0);
	check(garboOnly.k == 0 && near(garboOnly.outside, 4500), "k=0 O=VOA");
	float [int] none;
	check(smmDCSTurnSplitFrom(none, 0, 4500, 40000, 120000).k == 0 && smmDCSTurnSplitFrom(none, 0, -5, 0, 0).outside >= 0, "T=0");
	check(smmDCSGarboValueFrom(0, 4500, 40000, 120000) == 0, "G(0)=0");
	check(near(smmDCSGarboValueFrom(2, 4500, 40000, 120000), -71000), "G(2)");
	check(smmDCSTurnSplitFrom(v4, 2, 0, 0, 0).k == 2 && smmDCSTurnSplitFrom(v4, 9, 0, 0, 0).k == 4, "k<=min(T,n)");
	float [int] sparse; sparse[0] = 50000; sparse[1] = 3000; sparse[2] = 3000;
	SmmDCSplit spS = smmDCSTurnSplitFrom(sparse, 10, 4500, 40000, 120000);
	check(spS.k == 3 && near(spS.objective, 56000) && near(smmDCSExtraValueFrom(sparse, 10, 4500, 40000, 120000, 5), 0.0)
		&& !smmDCSGarboProfitableFrom(7, spS) && smmDCSGarboProfitableFrom(20, spS), "count(ranked)<T with ticket>extras: k=3, X5=0, profitable guard");
	check(!smmDCSNeedsLabyrinthSolveFrom(smmDCSParseSplitFrom(smmDCSFormatSplit("e", "labyrinth", spS, 0, 0, 0), "e"))
		&& smmDCSNeedsLabyrinthSolveFrom(smmDCSParseSplitFrom(smmDCSFormatSplit("e", "final", spS, 0, 0, 0), "e"))
		&& smmDCSNeedsLabyrinthSolveFrom(smmDCSParseSplitFrom(smmDCSFormatSplit("e", "finish", spS, 0, 0, 0), "e")), "labyrinth re-solves after final/finish");

	// O and X
	float [int] v3;
	v3[0] = 50000; v3[1] = 20000; v3[2] = 6000;
	SmmDCSplit all3 = smmDCSTurnSplitFrom(v3, 5, 4500, 0, 0);
	check(all3.k == 3, "all3 k=3");
	string [int] three; three[0] = "1,1"; three[1] = "2,2"; three[2] = "3,3";
	check(count(smmDCSRankVeinsFrom(three, v3, 4500, false)) == 3, "rankVeins all3");
	check(near(smmDCSExtraValueFrom(v3, 2, 4500, 40000, 120000, 1), 6000), "X=6k");
	check(near(smmDCSExtraValueFrom(v4, 4, 4500, 40000, 0, 1), 4500), "X=4.5k");
	check(near(smmDCSExtraValueFrom(v4, 4, 4500, 40000, 0, 5), 4500), "X5 access=4.5k");
	check(near(smmDCSExtraValueFrom(v3, 0, 4500, 0, 0, 5), (50000 + 20000 + 6000 + 2 * 4500) / 5.0), "X5 T=0");
	check(smmDCSExtraValueFrom(v3, 2, 0, 0, 0, 0) >= 0, "X>=0 step0");

	// T, extras, barf baseline
	check(smmDCSTurnsFrom(120, 30, 10, true) == 80 && smmDCSTurnsFrom(20, 30, 10, true) == 0 && smmDCSTurnsFrom(120, 30, 10, false) == 0, "T sober");
	check(smmDCSExtrasFrom(40000, true, true, 0, 0) == 40000, "extras after nobarf");
	check(smmDCSExtrasFrom(40000, true, true, 0, 25) == 0, "extras 0 after paid garbo");
	check(smmDCSExtrasFrom(40000, false, false, 0, 0) == 0, "extras 0 no garbo.final");
	check(smmDCSExtrasFrom(40000, true, false, 0, 99) == 40000, "extras no base");
	check(smmDTGarboHasNoBarf("nobarf") && smmDTGarboHasNoBarf("ascend NOBARF") && !smmDTGarboHasNoBarf("ascend"), "garboHasNoBarf");
	string wb = smmDCSWorkerBaseBeforeBarfFrom("", "e:1:1", 0);
	check(wb == "e:1:1|0" && smmDCSWorkerBaseBeforeBarfFrom(wb, "e:1:1", 50) == "e:1:1|0"
		&& smmDCSWorkerBaseBeforeBarfFrom(wb, "e:2:1", 5) == "e:2:1|5", "workerBase before barf");
	check(smmDCSExtrasFrom(40000, true, true, 0, 40) == 0 && smmDCSExtrasFrom(40000, true, true, 0, 0) == 40000, "crimboFirst=false paid garbo clears extras");

	// 2.6 stop & budget
	check(smmDCSLabyrinthStopFrom(100, 20, 30) == 70 && smmDCSLabyrinthStopFrom(100, 20, 80) == 20 && smmDCSLabyrinthStopFrom(100, 20, 500) == 20, "labStop");
	check(smmDCSBudgetLeftFrom(30, 5, 5) == 30 && smmDCSBudgetLeftFrom(30, 5, 25) == 10 && smmDCSBudgetLeftFrom(30, 5, 50) == 0, "budgetLeft");

	// 2.5 floor & crimboStopValue
	check(smmDCSFloorFrom(false, true, 3000, "", 5175, 4500) == 5175, "floor off");
	check(smmDCSFloorFrom(true, true, 3000, "", 5175, 4500) == 3000, "floor O");
	check(smmDCSFloorFrom(true, false, 0, "", 5175, 4500) == 4500, "floor unsolved");
	check(smmDCSFloorFrom(true, true, 3000, "6000", 5175, 4500) == 6000 && smmDCSFloorOverrideFrom(true, true, 3000, "6000", 4500), "floor override");
	check(smmDCSFloorFrom(true, true, 8000, "6000", 5175, 4500) == 8000 && !smmDCSFloorOverrideFrom(true, true, 8000, "6000", 4500), "floor below O");
	check(smmDCSFloorFrom(true, true, 3000, "abc", 5175, 4500) == 3000, "floor non-int");
	check(near(smmDCSTargetFloorFrom(true, false, 4500, 4500, ""), 0.01) && near(smmDCSTargetFloorFrom(true, false, 4500, 4500, "3000"), 3000)
		&& near(smmDCSTargetFloorFrom(true, true, 6000, 4500, ""), 4500) && near(smmDCSTargetFloorFrom(false, false, 5175, 5175, ""), 5175), "targetFloor");

	// Stored split
	SmmDCSplit fmt = smmDCSTurnSplitFrom(v4, 4, 4500, 40000, 0);
	string raw = smmDCSFormatSplit("20261221:1:1", "labyrinth", fmt, 4500, 4500, 7);
	SmmDCSplitState st = smmDCSParseSplitFrom(raw, "20261221:1:1");
	check(st.ok && st.phase == "labyrinth" && st.turns == 4 && st.k == 2 && near(st.outside, 6000) && near(st.x5, 4500) && st.spentAtSolve == 7, "split round-trip");
	check(!smmDCSParseSplitFrom(raw, "20261222:1:1").ok, "split wrong epoch");
	float [int] frac; frac[0] = 9000.4; frac[1] = 6000.8;
	SmmDCSplit fracS = smmDCSTurnSplitFrom(frac, 2, 4500, 0, 0);
	SmmDCSplitState fracSt = smmDCSParseSplitFrom(smmDCSFormatSplit("20261221:1:1", "labyrinth", fracS, 0, 0, 0), "20261221:1:1");
	float fracFloor = smmDCSFloorFrom(true, fracSt.ok, fracSt.outside, "", 5175, 4500);
	check(fracS.k == 2 && fracSt.ok && 6000.8 >= fracFloor && ceil(fracFloor) <= 6000.8, "frac O");
	check(!smmDCSParseSplitFrom("20261221:1:1|labyrinth|4|9|1|1|1|1|1|1|1", "20261221:1:1").ok, "k>T");
	check(!smmDCSParseSplitFrom("garbage", "20261221:1:1").ok && !smmDCSParseSplitFrom("", "20261221:1:1").ok, "bad split");

	// P(e) part (a)
	check(smmDCSGemHaircutFrom(0, 10, 0.10, 0.30) == 0 && smmDCSGemHaircutFrom(10, 10, 0.10, 0.30) == 0, "hc 0");
	check(near(smmDCSGemHaircutFrom(20, 10, 0.10, 0.30) * 100, 10), "hc 10%");
	check(near(smmDCSGemHaircutFrom(100, 10, 0.10, 0.30) * 100, 30), "hc cap 30%");
	check(near(smmDCSGemHaircutFrom(5, 0, 0.10, 0.30) * 100, 30), "hc unmeasured");
	SmmDCSGemShop [int] shop = smmDCSParseGemShopFrom("");
	smmDCSNoteGemShopFrom(shop, 7, 100, 0, 10);
	check(smmDCSOwnSalesFrom(shop, 7) == 0 && shop[7].sales == -1, "shop first");
	smmDCSNoteGemShopFrom(shop, 7, 100, 10, 12);
	check(shop[7].shopAfter == 12 && shop[7].sales == -1, "shop same day");
	smmDCSNoteGemShopFrom(shop, 7, 101, 5, 15);
	check(smmDCSOwnSalesFrom(shop, 7) == 7, "shop +1d");
	smmDCSNoteGemShopFrom(shop, 7, 103, 9, 9);
	check(smmDCSOwnSalesFrom(shop, 7) == 3, "shop +2d");
	smmDCSNoteGemShopFrom(shop, 8, 103, 0, 0);
	smmDCSNoteGemShopFrom(shop, 8, 104, 0, 0);
	check(shop[8].sales == -1, "shop empty");
	SmmDCSGemShop [int] shopBack = smmDCSParseGemShopFrom(smmDCSFormatGemShop(shop) + ";junk;1:2:x:4");
	check(count(shopBack) == 2 && shopBack[7].sales == 3 && shopBack[7].day == 103 && shopBack[8].sales == -1, "shop round-trip");
	check(near(smmDCSGemHaircutFrom(40, smmDCSOwnSalesFrom(shopBack, 99), 0.10, 0.30) * 100, 30), "shop unmeasured cap");
	check(near(smmDCSGemAskFrom(2500, 2221, 2400, 0), 2221), "ask min");
	check(near(smmDCSGemAskFrom(0, 2221, 0, 0.10), 1998.9), "ask haircut");
	check(smmDCSGemAskFrom(0, 0, 0, 0) == 0, "ask 0");

	// P(e) part (c)
	check(smmDCSGemShadowPriceFrom(1500, 41, 2221) == 2221 && smmDCSGemShadowPriceFrom(1500, 0, 2221) == 1500, "shadow P(e)");
	check(near(smmDCSGemBatchValueFrom(700, 41, 2221, 1500), 41 * 2221 + 659 * 1500.0), "batch giant");
	check(near(smmDCSGemBatchValueFrom(4, 0, 2221, 1500), 6000) && near(smmDCSGemBatchValueFrom(4, 10, 1000, 1500), 6000), "batch no prem");

	// 2.4 veins & ranking
	string [int] veinElems;
	veinElems[0] = "sleaze"; veinElems[1] = "physical"; veinElems[2] = "physical"; veinElems[3] = ""; veinElems[4] = "stench";
	float [string] ask; ask["sleaze"] = 375; ask["physical"] = 2221; ask["stench"] = 1300;
	int [string] need; need["physical"] = 6;
	float [string] repl; repl["physical"] = 2500;
	float [int] vv = smmDCSVeinValuesFrom(veinElems, ask, need, repl);
	check(near(vv[0], 1500), "vein 4x");
	check(near(vv[1], 4 * 2500), "vein museum 4");
	check(near(vv[2], 2 * 2500 + 2 * 2221), "vein museum 2+2");
	check(vv[3] < 0, "vein unknown");
	string [int] veinPos; veinPos[0] = "a"; veinPos[1] = "b"; veinPos[2] = "c"; veinPos[3] = "manual"; veinPos[4] = "e";
	string [int] rankedVeins = smmDCSRankVeinsFrom(veinPos, vv, 4500, true);
	check(count(rankedVeins) == 4 && rankedVeins[0] == "b" && rankedVeins[1] == "c" && rankedVeins[2] == "e" && rankedVeins[3] == "manual", "rankVeins keepUnk");
	string [int] splitVeins = smmDCSRankVeinsFrom(veinPos, vv, 4500, false);
	check(count(splitVeins) == 3 && splitVeins[2] == "e", "rankVeins dropUnk");

	float [int] pv; boolean [int] pg;
	pv[0] = 900000; pg[0] = true; pv[1] = 800000; pg[1] = true; pv[2] = 12000; pg[2] = false;
	float [int] rv; int [int] rc; rv[0] = 5000; rc[0] = 3;
	float [int] rankedAll = smmDCSRankedFrom(pv, pg, vv, rv, rc, 6, 100);
	check(count(rankedAll) == 6 && rankedAll[0] == 900000 && rankedAll[1] == 12000, "ranked 1 giant");
	float [int] rankedAllBig = smmDCSRankedFrom(pv, pg, vv, rv, rc, 100, 100);
	check(count(rankedAllBig) == 2 + 4 + 3, "ranked count");
	float [int] mixP; boolean [int] mixG; float [int] mixV; float [int] mixR; int [int] mixC;
	mixP[0] = 8000; mixG[0] = false; mixV[0] = 10000; mixV[1] = 9000;
	float [int] mixed = smmDCSRankedFrom(mixP, mixG, mixV, mixR, mixC, 2, 1);
	SmmDCSplit mixS = smmDCSTurnSplitFrom(mixed, 2, 4500, 0, 0);
	check(count(mixed) == 2 && mixed[0] == 10000 && mixed[1] == 8000 && mixS.k == 2 && near(mixS.outside, 8000), "non-pile cap");
	check(count(smmDCSRankedFrom(mixP, mixG, mixV, rv, rc, 10, 0)) == 1, "otherCap=0");
	float [int] thV; float [int] thR; int [int] thC; thV[0] = 9000; thR[0] = 50000; thC[0] = 3;
	check(near(smmDCSOtherThresholdFrom(thV, thR, thC, 1), 50000), "otherThr 1");
	check(near(smmDCSOtherThresholdFrom(thV, thR, thC, 4), 0), "otherThr unbound");
	check(smmDCSOtherThresholdFrom(thV, thR, thC, 0) > 100000000.0, "otherThr 0");
	thV[1] = 60000;
	check(near(smmDCSOtherThresholdFrom(thV, thR, thC, 2), 50000), "otherThr 2");
	float [int] ov; ov[0] = 20000; ov[1] = 9000; ov[2] = 9000; ov[3] = 9000; ov[4] = 9000; ov[5] = 9000; ov[6] = -500;
	float [int] ovAt = smmDCSRankedAtLeastFrom(ov, smmDCSExplicitMinFrom("10000"));
	check(count(ovAt) == 1 && near(smmDCSExtraValueFrom(ovAt, 1, 4500, 0, 0, 5), 4500), "explicitMin X5");
	check(count(smmDCSRankedAtLeastFrom(ov, smmDCSExplicitMinFrom(""))) == 6 && smmDCSExplicitMinFrom("x") == 0, "explicitMin blank");

	SmmDCLPile [int] piles;
	piles[0] = new SmmDCLPile("10,10", "physical", 100.0, false, 0.0, 11.0);
	piles[1] = new SmmDCLPile("50,50", "physical", 70.0, true, 0.0, 700.0);
	piles[2] = new SmmDCLPile("20,20", "hot", 150.0, false, 0.0, 17.0);
	float [string] pAsk; pAsk["physical"] = 1500; pAsk["hot"] = 400;
	int [string] pNeed; pNeed["physical"] = 41;
	float [string] pRepl; pRepl["physical"] = 2221;
	SmmDCLPile [int] shadow = smmDCLPilesAtShadowPriceFrom(piles, pAsk, pNeed, pRepl);
	check(shadow[0].giant && near(shadow[0].value, 41 * 2221 + 659 * 1500.0), "shadow giant");
	check(near(shadow[1].value, 11 * 1500.0) && near(shadow[2].value, 17 * 400.0), "shadow rest");

	// 2.5 vapor X5
	check(near(smmDCLVaporNext5From(true, true, 4500, 99999), 22500) && near(smmDCLVaporNext5From(false, true, 4500, 99999), 99999)
		&& near(smmDCLVaporNext5From(true, false, 4500, 99999), 99999), "vaporNext5");

	// 2.1 potion test
	check(smmDCSResistPotion("sleaze") == "sinful perfume" && smmDCSResistPotion("stench") == "ultraconcentrated patchouli oil"
		&& smmDCSResistPotion("spooky") == "twice-burned ashes" && smmDCSResistPotion("hot") == "ice cube from Hell"
		&& smmDCSResistPotion("cold") == "charred bunting" && smmDCSResistPotion("physical") == "", "potions");
	check(!smmDCSPotionTestDueFrom(1, 1) && smmDCSPotionTestDueFrom(2, 0) && smmDCSPotionTestDueFrom(1, 2), "potion due");
	check(smmDCSPotionVerdictFrom(3, 1, 40) == "confirmed", "verdict confirmed");
	check(smmDCSPotionVerdictFrom(3, 0, 51) == "negative", "verdict negative");
	check(smmDCSPotionVerdictFrom(3, 0, 50) == "inconclusive" && smmDCSPotionVerdictFrom(0, 0, 99) == "inconclusive", "verdict inconclusive");
	check(smmDCSShortNeedFrom(102) == 51 && smmDCSShortNeedFrom(40) == 20 && smmDCSShortNeedFrom(0) == 1, "shortNeed");
	check(smmDCSPotionAffordableFrom(30000, 60000, 100000) && !smmDCSPotionAffordableFrom(50000, 60000, 100000) && !smmDCSPotionAffordableFrom(0, 0, 100000), "potion cap");
	SmmDCSUnknownSeen [string] seen;
	smmDCSNoteUnknownFrom(seen, "5,6", "hot", "2026-12-20", 80);
	smmDCSNoteUnknownFrom(seen, "5,6", "hot", "2026-12-20", 80);
	check(seen["5,6"].days == 1, "unk same day");
	smmDCSNoteUnknownFrom(seen, "5,6", "hot", "2026-12-21", 82);
	check(seen["5,6"].days == 2 && seen["5,6"].yield == 82, "unk new day");
	seen["5,6"].status = "short:41";
	smmDCSNoteUnknownFrom(seen, "7,8", "cold", "2026-12-21", 60);
	SmmDCSUnknownSeen [string] back = smmDCSParseUnknownSeenFrom(smmDCSFormatUnknownSeen(seen));
	check(count(back) == 2 && back["5,6"].status == "short:41" && smmDCSSeenShortNeedFrom(back["5,6"].status) == 41 && back["7,8"].element == "cold", "unk round-trip");
	smmDCSNoteUnknownFrom(seen, "9,9", "cold", "2026-12-19", 60);
	smmDCSPruneUnknownSeenFrom(seen, "2026-12-21", 2);
	check(count(seen) == 2 && !(seen contains "9,9"), "prune single");
	SmmDCSUnknownSeen [string] many;
	many["a"] = new SmmDCSUnknownSeen("cold", 3, "2026-12-10", 0, "");
	many["b"] = new SmmDCSUnknownSeen("cold", 2, "2026-12-15", 0, "neg");
	many["c"] = new SmmDCSUnknownSeen("cold", 2, "2026-12-21", 0, "");
	smmDCSPruneUnknownSeenFrom(many, "2026-12-21", 2);
	check(count(many) == 2 && !(many contains "a") && (many contains "c"), "prune oldest");

	// 3.1 & 3.4
	check(smmDCSDietStoreEntryFrom(10001, 10, 1000.0, 29997, 35, 12) == "10001:10000:3:12", "storeEntry ok");
	check(smmDCSDietStoreEntryFrom(10001, 10, 3500.0, 29997, 35, 0) == "", "storeEntry mall cheaper");
	check(smmDCSDietStoreEntryFrom(10001, 10, 1000.0, 29997, 9, 0) == "", "storeEntry <10");
	check(smmDCSDietStoreEntryFrom(10001, 10, 1000.0, 0, 10, -3) == "10001:10000:1:0", "storeEntry no mall");
	check(smmDCSDietStoreEntryFrom(10001, 10, 0.0, 29997, 50, 0) == "", "storeEntry unpriced");
	check(smmDCSGemsForMarketFrom(25, true, true, 10) == 15 && smmDCSGemsForMarketFrom(8, true, true, 10) == 0
		&& smmDCSGemsForMarketFrom(25, true, false, 10) == 25 && smmDCSGemsForMarketFrom(25, false, true, 10) == 25, "vapor rubies hold");

	// Review regressions
	check(smmDCSDietStoreEntryFrom(10001, 5, 1000.0, 29997, 35, 0) == "", "only 10-gem");
	float [int] tieRanked; tieRanked[0] = 50000; tieRanked[1] = 9000.4; tieRanked[2] = 9000;
	check(smmDCSTiesFrom(tieRanked, 2, 9000.4) == 1 && smmDCSTiesFrom(tieRanked, 3, 9000) == 2, "tiesFrom");
	SmmDCSplit tieS = smmDCSTurnSplitFrom(tieRanked, 2, 4500, 0, 0);
	SmmDCSplitState tieSt = smmDCSParseSplitFrom(smmDCSFormatSplit("e", "labyrinth", tieS, 0, 0, 0, 1), "e");
	check(tieSt.ok && tieSt.ties == 1, "stored ties");
	check(smmDCSParseSplitFrom(smmDCSFormatSplit("e", "labyrinth", tieS, 0, 0, 0), "e").ties == -1, "no ties");
	float [int] tVeins; tVeins[0] = 9000; tVeins[1] = 9000;
	float [int] tRooms; tRooms[0] = 50000; int [int] tCaps; tCaps[0] = 1;
	float tThr = smmDCSOtherThresholdFrom(tVeins, tRooms, tCaps, 2);
	check(near(tThr, 9000) && smmDCSVeinSlotsFrom(tVeins, tRooms, tCaps, 2, tThr) == 1, "veinSlots tied");
	check(smmDCSVeinSlotsFrom(tVeins, tRooms, tCaps, 5, smmDCSOtherThresholdFrom(tVeins, tRooms, tCaps, 5)) == 1000000, "veinSlots unbound");
	check(smmDCSGarboDoneFrom(13, 13) && smmDCSGarboDoneFrom(12, 13) && !smmDCSGarboDoneFrom(14, 13), "garboDone");
	SmmDCSUnknownSeen [string] shortSeen;
	smmDCSNoteShortFrom(shortSeen, "3,4", "hot", "20261221", 40, 30);
	check((shortSeen contains "3,4") && shortSeen["3,4"].status == "short:30" && smmDCSSeenShortNeedFrom(shortSeen["3,4"].status) == 30, "noteShort");
	smmDCSNoteShortFrom(shortSeen, "3,4", "hot", "20261221", 40, 0);
	check(!(shortSeen contains "3,4"), "noteShort 0");
	check(smmDCSTiesUsedFrom("e|labyrinth|7|2", "e|labyrinth|7") == 2 && smmDCSTiesUsedFrom("e|final|9|2", "e|labyrinth|7") == 0 && smmDCSTiesUsedFrom("", "e|labyrinth|7") == 0, "tiesUsed");
	int [int] prog = smmDCSPotionProgressFrom("started:2:1:47");
	check(prog[0] == 2 && prog[1] == 1 && prog[2] == 47, "potionProg");
	prog = smmDCSPotionProgressFrom("started");
	check(prog[0] == 0 && prog[1] == 0 && prog[2] == 0, "potionProg bare");

	float [string] hc; hc["hot"] = 0.3; hc["cold"] = 0.0; hc["sleaze"] = 0.125;
	float qh = smmDCSGemHaircutFrom(10, 6, 0.10, 0.30);
	hc["spooky"] = qh;
	string hcRaw = smmDCSFormatHaircutsFrom("e:1:1|labyrinth|4", hc);
	float [string] hcBack = smmDCSParseHaircutsFrom(hcRaw, "e:1:1|labyrinth|4");
	check(count(hcBack) == 4 && nearRate(hcBack["hot"], 0.3) && nearRate(hcBack["cold"], 0.0) && nearRate(hcBack["sleaze"], 0.125)
		&& hcBack["spooky"] == qh
		&& smmDCSGemAskFrom(1500, 1500, 1500, qh) * 4.0 == smmDCSGemAskFrom(1500, 1500, 1500, hcBack["spooky"]) * 4.0, "haircuts exact");
	check(count(smmDCSParseHaircutsFrom(hcRaw, "e:1:1|final|9")) == 0, "haircuts new solve");

	float [int] pCands; pCands[0] = 10000; pCands[1] = 9500;
	float [int] pOther; pOther[0] = 50000;
	check(smmDCSPotionAdmitCountFrom(pCands, pOther, 3, 1, 9000, 1, 0) == 0, "admit room");
	check(smmDCSPotionAdmitCountFrom(pCands, pOther, 3, 2, 9000, 1, 0) == 1, "admit 1+room");
	float [int] pTieCands; pTieCands[0] = 9000; pTieCands[1] = 9000;
	float [int] pNoOther;
	check(smmDCSPotionAdmitCountFrom(pTieCands, pNoOther, 3, 5, 9000, 1, 1) == 0, "admit tie full");
	check(smmDCSPotionAdmitCountFrom(pTieCands, pNoOther, 3, 5, 9000, 1, 0) == 1, "admit tie 1");
	check(smmDCSPotionShouldFinishFrom(1, 1, 2, 0), "finish confirmed");
	check(smmDCSPotionShouldFinishFrom(1, 0, 0, 0), "finish exhausted");
	check(!smmDCSPotionShouldFinishFrom(1, 0, 2, 0), "pause 0 budget");
	check(!smmDCSPotionShouldFinishFrom(0, 0, 2, 0), "finish 0 rev");

	SmmDCSUnknownSeen [string] baseSeen;
	smmDCSNoteShortFrom(baseSeen, "4,5", "hot", "20261221", 80, 50, 40, 45);
	check(smmDCSSeenShortNeedFrom(baseSeen["4,5"].status) == 50 && smmDCSSeenShortHasBaseFrom(baseSeen["4,5"].status)
		&& smmDCSSeenShortHaveFrom(baseSeen["4,5"].status) == 40 && smmDCSSeenShortCapFrom(baseSeen["4,5"].status) == 45, "short base");
	check(smmDCLShortRestoreReasonFrom("hot", baseSeen["4,5"].status, 51, 45) == "", "restore sufficient");
	check(smmDCLShortRestoreReasonFrom("hot", baseSeen["4,5"].status, 40, 55) == "", "restore upgraded");
	check(smmDCLShortRestoreReasonFrom("hot", baseSeen["4,5"].status, 40, 45) == "res;hot;50;40;45", "restore unchanged");
	check(smmDCLShortRestoreReasonFrom("hot", "short:50", 51, 51) == "", "restore legacy");
	SmmDCLMapRow [string] liveCheckRows;
	liveCheckRows["1,1"] = new SmmDCLMapRow(1, 1, 1, 10.0, "hot", "", "", "trial", "Pile of Hot Gems", false, false, false);
	liveCheckRows["1,2"] = new SmmDCLMapRow(2, 1, 2, 10.0, "cold", "", "", "trial", "Pile of Cold Gems", false, false, false);
	liveCheckRows["1,3"] = new SmmDCLMapRow(3, 1, 3, 10.0, "hot", "", "", "trial", "Pile of Hot Gems", true, false, false);
	check(smmDCLRowMatchesPile(liveCheckRows, "1,1", "hot") && !smmDCLRowMatchesPile(liveCheckRows, "1,2", "hot")
		&& !smmDCLRowMatchesPile(liveCheckRows, "1,3", "hot") && !smmDCLRowMatchesPile(liveCheckRows, "9,9", "hot"), "rowMatchesPile");
	string triedRaw = smmDCSPotionTriedAddFrom("", "e:1:1", "cold", "3,4", 51, "unknown");
	triedRaw = smmDCSPotionTriedAddFrom(triedRaw, "e:1:1", "cold", "5,6", 51, "collected");
	triedRaw = smmDCSPotionTriedAddFrom(triedRaw, "e:1:1", "hot", "7,8", 40, "resistance_short");
	SmmDCSPotionTry [string] tried = smmDCSPotionTriedFrom(triedRaw, "e:1:1", "cold");
	check(count(tried) == 2 && tried["3,4"].have == 51 && tried["3,4"].outcome == "unknown" && tried["5,6"].outcome == "collected", "potionTried");
	int [int] triedP = smmDCSPotionProgressFromTried(tried);
	check(triedP[0] == 2 && triedP[1] == 1 && triedP[2] == 51, "progressFromTried");

	string [int] zpVeins; zpVeins[0] = "hot";
	float [string] zpAsk; zpAsk["hot"] = 0.0; int [string] zpNeed; float [string] zpRepl;
	float [int] zpVals = smmDCSVeinValuesFrom(zpVeins, zpAsk, zpNeed, zpRepl);
	float [int] zpEmptyP; boolean [int] zpEmptyG; float [int] zpEmptyR; int [int] zpEmptyC;
	float [int] zpRanked = smmDCSRankedFrom(zpEmptyP, zpEmptyG, zpVals, zpEmptyR, zpEmptyC, 5, 5);
	check(zpVals[0] < 0.0 && count(zpRanked) == 0 && smmDCSTurnSplitFrom(zpRanked, 4, 4500, 40000, 120000).k == 0, "unpriced vein");

	// Joint Museum allocation
	SmmDCLPile [int] rmEmptyP; string [int] noVeinsRm; float [string] noAskRm; float [string] noReplRm;
	int [string] rmInitNeed; rmInitNeed["hot"] = 4;
	SmmDCLRoomCand [int] rCands;
	rCands[0] = new SmmDCLRoomCand("hall", "cold", 6000.0, 1.0, 500.0, 500.0);
	rCands[1] = new SmmDCLRoomCand("hall", "hot", 5000.0, 1.0, 1000.0, 3000.0);
	int [string] rPlaceRem; rPlaceRem["hall"] = 5;
	float [int] rAllocPV; boolean [int] rAllocPG; float [int] rAllocVV; float [int] rAllocVals; int [int] rAllocCaps;
	smmDCLJointMuseumAllocateFrom(rmEmptyP, noVeinsRm, noAskRm, rmInitNeed, noReplRm, rCands, rPlaceRem, true, 0.0, -1, rAllocPV, rAllocPG, rAllocVV, rAllocVals, rAllocCaps);
	check(count(rAllocVals) == 2 && near(rAllocVals[0], 7000.0) && rAllocCaps[0] == 4 && near(rAllocVals[1], 6000.0) && rAllocCaps[1] == 1, "joint room switch");
	SmmDCLRoomCand [int] rFracCands; rFracCands[0] = new SmmDCLRoomCand("hall", "hot", 4000.0, 3 * 0.49 / 3.0, 1000.0, 5000.0);
	int [string] rFracRem; rFracRem["hall"] = 10; int [string] rFracNeed; rFracNeed["hot"] = 3;
	float [int] rFracPV; boolean [int] rFracPG; float [int] rFracVV; float [int] rFracVals; int [int] rFracCaps;
	smmDCLJointMuseumAllocateFrom(rmEmptyP, noVeinsRm, noAskRm, rFracNeed, noReplRm, rFracCands, rFracRem, true, 0.0, -1, rFracPV, rFracPG, rFracVV, rFracVals, rFracCaps);
	check(count(rFracVals) == 3 && rFracCaps[0] == 6 && near(rFracVals[0], 4000.0 + 0.49 * 4000.0)
		&& rFracCaps[1] == 1 && near(rFracVals[1], 4000.0 + (3.0 - 6 * 0.49) * 4000.0)
		&& rFracCaps[2] == 3 && near(rFracVals[2], 4000.0), "joint frac 0.49");
	SmmDCLPile [int] jmNoPiles; string [int] jmVeins; jmVeins[0] = "hot";
	float [string] jmAsk; jmAsk["hot"] = 700.0; int [string] jmNeed; jmNeed["hot"] = 4; float [string] jmRepl; jmRepl["hot"] = 1000.0;
	SmmDCLRoomCand [int] jmRooms; jmRooms[0] = new SmmDCLRoomCand("hall", "hot", 4500.0, 0.49, 700.0, 1000.0);
	int [string] jmPlaceRem; jmPlaceRem["hall"] = 1;
	float [int] jmPV; boolean [int] jmPG; float [int] jmVV; float [int] jmRV; int [int] jmRC;
	smmDCLJointMuseumAllocateFrom(jmNoPiles, jmVeins, jmAsk, jmNeed, jmRepl, jmRooms, jmPlaceRem, true, 0.0, -1, jmPV, jmPG, jmVV, jmRV, jmRC);
	float [int] jmRanked = smmDCSRankedFrom(jmPV, jmPG, jmVV, jmRV, jmRC, 2, 2);
	check(count(jmRV) == 1 && near(jmRV[0], 4647.0) && count(jmVV) == 1 && near(jmVV[0], 2800.0 + 3.51 * 300.0)
		&& smmDCSTurnSplitFrom(jmRanked, 1, 4600.0, 0.0, 0.0).k == 1, "joint room>vein");
	SmmDCLPile [int] ocPiles; ocPiles[0] = new SmmDCLPile("3,3", "hot", 5, false, 0, 4);
	float [int] ocPV; boolean [int] ocPG; float [int] ocVV; float [int] ocRV; int [int] ocRC;
	smmDCLJointMuseumAllocateFrom(ocPiles, jmVeins, jmAsk, jmNeed, jmRepl, jmRooms, jmPlaceRem, true, 0.0, 0, ocPV, ocPG, ocVV, ocRV, ocRC);
	check(count(ocPV) == 1 && near(ocPV[0], 4000.0) && count(ocRV) == 0 && ocVV[0] < 0.0
		&& smmDCSTurnSplitFrom(smmDCSRankedFrom(ocPV, ocPG, ocVV, ocRV, ocRC, 2, 0), 1, 3900.0, 0.0, 0.0).k == 1, "joint otherCap=0");
	float [string] rtRepl; rtRepl["hot"] = 1150.0;
	SmmDCLRoomCand [int] rtRooms; rtRooms[0] = new SmmDCLRoomCand("hall", "hot", 4500.0, 0.49, 700.0, 1150.0);
	float [int] rtPV; boolean [int] rtPG; float [int] rtVV; float [int] rtRV; int [int] rtRC;
	smmDCLJointMuseumAllocateFrom(jmNoPiles, jmVeins, jmAsk, jmNeed, rtRepl, rtRooms, jmPlaceRem, true, 0.0, 1, rtPV, rtPG, rtVV, rtRV, rtRC);
	check(count(rtRV) == 1 && near(rtRV[0], 4720.5) && rtVV[0] < 0.0, "joint otherCap=1");
	// Shared place cap + competing vein
	float [string] spAsk; spAsk["hot"] = 1000.0; int [string] spNeed; spNeed["hot"] = 1; float [string] spRepl; spRepl["hot"] = 2000.0;
	SmmDCLRoomCand [int] spRooms;
	spRooms[0] = new SmmDCLRoomCand("hall", "hot", 4600.0, 0.49, 1000.0, 2000.0);
	spRooms[1] = new SmmDCLRoomCand("hall", "cold", 4950.0, 0.0, 0.0, 0.0);
	float [int] spPV; boolean [int] spPG; float [int] spVV; float [int] spRV; int [int] spRC; float [int] spByIdx;
	smmDCLJointMuseumAllocateFrom(jmNoPiles, jmVeins, spAsk, spNeed, spRepl, spRooms, jmPlaceRem, true, 0.0, 2, spPV, spPG, spVV, spRV, spRC, spByIdx, 4700.0, true);
	float [int] spRSw = smmDCSRankedFrom(spPV, spPG, spVV, spRV, spRC, 6, 2);
	float [int] nsPV; boolean [int] nsPG; float [int] nsVV; float [int] nsRV; int [int] nsRC; float [int] nsByIdx;
	smmDCLJointMuseumAllocateFrom(jmNoPiles, jmVeins, spAsk, spNeed, spRepl, spRooms, jmPlaceRem, true, 0.0, 2, nsPV, nsPG, nsVV, nsRV, nsRC, nsByIdx, 4700.0, false);
	float [int] spRNo = smmDCSRankedFrom(nsPV, nsPG, nsVV, nsRV, nsRC, 6, 2);
	SmmDCSplit spSplit = smmDCSBestSplitPairFrom(spRNo, spRSw, 2, 4700.0, 0.0, 0.0);
	SmmDCSplit spSplit1 = smmDCSBestSplitPairFrom(spRNo, spRSw, 1, 4700.0, 350.0, 0.0);
	check(near(spVV[0], 5000.0) && count(spRV) == 1 && near(spRV[0], 4950.0) && spSplit.k == 2 && near(spSplit.objective, 9950.0)
		&& spSplit1.k == 1 && near(spSplit1.objective, 5090.0), "joint shared-place 2-turn 9950 & 1-turn 5090");
	SmmDCLPile [int] unpP; unpP[0] = new SmmDCLPile("7,7", "hot", 5, false, 0, 10);
	float [string] zeroAsk; zeroAsk["hot"] = 0.0; int [string] zeroNeed; float [string] zeroRepl;
	SmmDCLPile [int] unpShadow = smmDCLPilesAtShadowPriceFrom(unpP, zeroAsk, zeroNeed, zeroRepl);
	float [int] unpPV; boolean [int] unpPG; float [int] unpVV; float [int] unpRV; int [int] unpRC;
	SmmDCLRoomCand [int] noRCands; int [string] noPRem; string [int] noJVeins;
	smmDCLJointMuseumAllocateFrom(unpP, noJVeins, zeroAsk, zeroNeed, zeroRepl, noRCands, noPRem, true, 0.0, -1, unpPV, unpPG, unpVV, unpRV, unpRC);
	check(unpShadow[0].value < 0.0 && count(unpPV) == 0
		&& smmDCSTurnSplitFrom(smmDCSRankedAtLeastFrom(smmDCSRankedFrom(unpPV, unpPG, unpVV, unpRV, unpRC, 5, 5), 0.0), 1, 4500.0, 40000.0, 120000.0).k == 0, "unpriced pile");
	float [int] pt3Vals; pt3Vals[0] = 9000; pt3Vals[1] = 8000; pt3Vals[2] = 7000; float [int] ptNoOther;
	int ptAdmit1 = smmDCSPotionAdmitCountFrom(pt3Vals, ptNoOther, 3, 1, 5000, -1, 0);
	check(ptAdmit1 == 1 && !smmDCSPotionShouldFinishFrom(1, 0, count(pt3Vals) - ptAdmit1, 0)
		&& smmDCSPotionShouldFinishFrom(1, 1, count(pt3Vals) - ptAdmit1, 0), "potion 1-turn resume");
	SmmDCLPile [int] jpIn;
	jpIn[0] = new SmmDCLPile("1,1", "hot", 5, false, 0, 4);
	jpIn[1] = new SmmDCLPile("2,2", "cold", 5, false, 0, 9);
	float [string] jpAsk; jpAsk["hot"] = 700.0; jpAsk["cold"] = 500.0;
	SmmDCLPile [int] jpOut = smmDCLJointPilesFrom(jpIn, noJVeins, jpAsk, jmNeed, rtRepl, rtRooms, jmPlaceRem, true, 1);
	check(count(jpOut) == 2 && jpOut[0].pos == "2,2" && near(jpOut[0].value, 4500.0)
		&& jpOut[1].pos == "1,1" && near(jpOut[1].value, 4379.5), "joint runtime piles");
	float [int] unsortTies; unsortTies[0] = 5000; unsortTies[1] = 20000; unsortTies[2] = 5000;
	check(smmDCSTiesFrom(unsortTies, 2, 5000.0) == 1, "tiesFrom unsorted");
	check(count(smmDCSPotionTriedFrom(triedRaw, "e:2:1", "cold")) == 0 && count(smmDCSPotionTriedFrom(smmDCSPotionTriedAddFrom(triedRaw, "e:2:1", "cold", "1,1", 51, "x"), "e:2:1", "cold")) == 1, "tried new day");
	SmmDCSUnknownSeen [string] reSeen;
	smmDCSNoteUnknownFrom(reSeen, "9,9", "cold", "20261220", 40);
	reSeen["9,9"].status = "neg";
	smmDCSNoteUnknownFrom(reSeen, "9,9", "hot", "20261221", 40);
	check(reSeen["9,9"].element == "hot" && reSeen["9,9"].days == 1 && reSeen["9,9"].status == "", "reSeen elem change");

	// Kill switches
	check(smmDCSwitchOnFrom("true") && !smmDCSwitchOnFrom("") && !smmDCSwitchOnFrom("True") && !smmDCSwitchOnFrom("false"), "switchOn");
	smmDTestMode = true;
	clear(smmDTestProps);
	check(!smmDCLSplitOn() && !smmDCLSwitch(kSmmDCSwitchDietGems) && !smmDCLSwitch(kSmmDCSwitchResistBoost)
		&& !smmDCLSwitch(kSmmDCSwitchStorePricing) && !smmDCLSwitch(kSmmDCSwitchArbitrage), "switches off");
	check(!smmDCHoldVaporRubies(), "vapor rubies off");
	smmDTestProps["smm.daily.crimboStopValue"] = "";
	check(smmDCLFloorNow() == max(5175, smmDCEffectiveTurnValue()), "floor switch off");
	smmDTestProps["smm.daily." + kSmmDCSwitchTurnSplit] = "true";
	smmDTestProps[kSmmDCLSplitKey] = smmDCSFormatSplit(smmDEpoch(), "labyrinth", smmDCSTurnSplitFrom(v4, 4, 4500, 40000, 0), 4500, 4500, 0);
	check(smmDCLSplitOn() && smmDCLSplitStateNow().ok && near(smmDCLFloorNow(), 6000) && near(smmDCLDietFloorNow(), smmDCEffectiveTurnValue().to_float()), "floor O live, diet floor unconstrained");
	smmDTestProps["smm.daily." + kSmmDCSwitchStorePricing] = "true";
	smmDTestProps["smm.daily.crimboVapor"] = "true";
	check(smmDCHoldVaporRubies(), "vapor rubies on");
	clear(smmDTestProps);
	smmDTestMode = false;

	if (failures == 0) print("PASS smmDailyCrimboSplitTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboSplitTest: " + failures + " of " + checks);
}
