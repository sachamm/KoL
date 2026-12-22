// Offline tests for the Crimbo 2026 council plan v4 (#390), lane B PR-B1
// (#392): the Definitions tests as #390 states them (turn split, O, X), P(e)
// parts (a) and (c), vein ranking (2.4), the floor (2.5, the retired
// crimboStopValue), 2.6's labyrinth stop, 2.1's potion test, 3.1's store rows
// and 3.4's vapor rubies.
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }
boolean near(float a, float b) { return a - b < 0.5 && b - a < 0.5; }
boolean nearRate(float a, float b) { return a - b < 0.001 && b - a < 0.001; }

void main() {
	// --- Definitions: the turn split ---------------------------------------
	// T = 4, values [50k, 6k, 4k, 3k], VOA 4.5k, ticket 120k, extras 40k -> k = 4, no ticket
	float [int] v4;
	v4[0] = 50000; v4[1] = 6000; v4[2] = 4000; v4[3] = 3000;
	SmmDCSplit noAccess = smmDCSTurnSplitFrom(v4, 4, 4500, 40000, 120000);
	check(noAccess.k == 4, "T=4 [50k,6k,4k,3k] VOA 4.5k ticket 120k extras 40k: k = 4 (got " + noAccess.k + ")");
	check(noAccess.turns - noAccess.k == 0, "with k = T garbo.final gets no turns, so no ticket is bought");
	check(near(noAccess.objective, 63000), "k = 4 objective is the labyrinth's 63k (got " + noAccess.objective + ")");
	check(near(noAccess.outside, 3000), "O = v_k = 3k");
	// with Dinsey access (ticket 0) -> k = 2
	SmmDCSplit access = smmDCSTurnSplitFrom(v4, 4, 4500, 40000, smmDCSTicketFrom(false, true, 120000));
	check(access.k == 2, "with Dinsey access k = 2 (got " + access.k + ")");
	check(near(access.outside, 6000), "with Dinsey access O = v_2 = 6k");
	check(near(access.objective, 105000), "k = 2 objective: 56k + 2 x 4.5k + 40k = 105k");
	check(smmDCSTicketFrom(true, false, 120000) == 0 && smmDCSTicketFrom(false, false, 120000) == 120000,
		"the ticket counts only without stenchAirportAlways or _stenchAirportToday");
	// input order does not matter: the values are ranked first
	float [int] v4r;
	v4r[0] = 3000; v4r[1] = 50000; v4r[2] = 4000; v4r[3] = 6000;
	check(smmDCSTurnSplitFrom(v4r, 4, 4500, 40000, 0).k == 2, "unsorted values give the same split");
	// k = 0: O is VOA, never below 0
	float [int] low;
	low[0] = 1000;
	SmmDCSplit garboOnly = smmDCSTurnSplitFrom(low, 3, 4500, 40000, 0);
	check(garboOnly.k == 0 && near(garboOnly.outside, 4500), "labyrinth worth less than garbo: k = 0, O = VOA");
	float [int] none;
	check(smmDCSTurnSplitFrom(none, 0, 4500, 40000, 120000).k == 0 && smmDCSTurnSplitFrom(none, 0, -5, 0, 0).outside >= 0,
		"no turns: k = 0, O >= 0");
	check(smmDCSGarboValueFrom(0, 4500, 40000, 120000) == 0, "G(0) = 0");
	check(near(smmDCSGarboValueFrom(2, 4500, 40000, 120000), -71000), "G(2) = 2 x 4.5k + 40k - 120k");
	// k never exceeds T nor the number of actions
	check(smmDCSTurnSplitFrom(v4, 2, 0, 0, 0).k == 2 && smmDCSTurnSplitFrom(v4, 9, 0, 0, 0).k == 4, "k <= min(T, actions)");

	// --- Definitions: O and X ----------------------------------------------
	// ranked [50k, 20k, 6k], O = 4.5k -> all three taken
	float [int] v3;
	v3[0] = 50000; v3[1] = 20000; v3[2] = 6000;
	SmmDCSplit all3 = smmDCSTurnSplitFrom(v3, 5, 4500, 0, 0);
	check(all3.k == 3, "ranked [50k,20k,6k] with garbo at 4.5k a turn: all three taken (k = " + all3.k + ")");
	string [int] three;
	three[0] = "1,1"; three[1] = "2,2"; three[2] = "3,3";
	check(count(smmDCSRankVeinsFrom(three, v3, 4500, false)) == 3, "ranked [50k,20k,6k] at a floor O = 4.5k: all three taken");
	// at budget 2 with ticket 120k and extras 40k, X = 6k
	check(near(smmDCSExtraValueFrom(v3, 2, 4500, 40000, 120000, 1), 6000),
		"at budget 2 with ticket 120k and extras 40k, X = 6k (got " + smmDCSExtraValueFrom(v3, 2, 4500, 40000, 120000, 1) + ")");
	// in the Dinsey-access split test, X = 4.5k
	check(near(smmDCSExtraValueFrom(v4, 4, 4500, 40000, 0, 1), 4500),
		"in the Dinsey-access split test, X = 4.5k (got " + smmDCSExtraValueFrom(v4, 4, 4500, 40000, 0, 1) + ")");
	// chicken vapor: the gain for 5 more turns, divided by 5
	check(near(smmDCSExtraValueFrom(v4, 4, 4500, 40000, 0, 5), 4500), "X5 with Dinsey access is VOA: the 5 turns go to garbo");
	check(near(smmDCSExtraValueFrom(v3, 0, 4500, 0, 0, 5), (50000 + 20000 + 6000 + 2 * 4500) / 5.0), "X5 from T = 0 averages the next 5 turns");
	check(smmDCSExtraValueFrom(v3, 2, 0, 0, 0, 0) >= 0, "X is never negative and a step of 0 counts as 1");

	// T and the extras
	check(smmDCSTurnsFrom(120, 30, 10, true) == 80 && smmDCSTurnsFrom(20, 30, 10, true) == 0 && smmDCSTurnsFrom(120, 30, 10, false) == 0,
		"T = sober turns above stopAt less the protected turns");
	check(smmDCSExtrasFrom(40000, true, true, 0, 0) == 40000, "extras count after the nobarf run");
	check(smmDCSExtrasFrom(40000, true, true, 0, 25) == 0, "extras are 0 once garbo ran again today (worker turns above the base)");
	check(smmDCSExtrasFrom(40000, false, false, 0, 0) == 0, "extras are 0 once garbo.final is no longer to come");
	check(smmDCSExtrasFrom(40000, true, false, 0, 99) == 40000, "no recorded base: the configured extras");

	// 2.6: the labyrinth's stop and budget under the split
	check(smmDCSLabyrinthStopFrom(100, 20, 30) == 70 && smmDCSLabyrinthStopFrom(100, 20, 80) == 20 && smmDCSLabyrinthStopFrom(100, 20, 500) == 20,
		"the labyrinth spends down to adventures - k, never under stopAt");
	check(smmDCSBudgetLeftFrom(30, 5, 5) == 30 && smmDCSBudgetLeftFrom(30, 5, 25) == 10 && smmDCSBudgetLeftFrom(30, 5, 50) == 0,
		"the split's k caps the labyrinth's turns after the solve");

	// --- 2.5: the floor; the retired crimboStopValue -------------------------
	check(smmDCSFloorFrom(false, true, 3000, "", 5175, 4500) == 5175, "switch off: the old max(crimboStopValue, turn value)");
	check(smmDCSFloorFrom(true, true, 3000, "", 5175, 4500) == 3000, "switch on: O, and the default crimboStopValue does not raise it");
	check(smmDCSFloorFrom(true, false, 0, "", 5175, 4500) == 4500, "switch on, split not solved yet: the effective turn value (O at k = 0)");
	check(smmDCSFloorFrom(true, true, 3000, "6000", 5175, 4500) == 6000 && smmDCSFloorOverrideFrom(true, true, 3000, "6000", 4500),
		"an explicit crimboStopValue above O is an override (logged)");
	check(smmDCSFloorFrom(true, true, 8000, "6000", 5175, 4500) == 8000 && !smmDCSFloorOverrideFrom(true, true, 8000, "6000", 4500),
		"an explicit crimboStopValue under O does not lower it");
	check(smmDCSFloorFrom(true, true, 3000, "abc", 5175, 4500) == 3000, "a non-number crimboStopValue is ignored");

	// the stored split
	SmmDCSplit fmt = smmDCSTurnSplitFrom(v4, 4, 4500, 40000, 0);
	string raw = smmDCSFormatSplit("20261221:1:1", "labyrinth", fmt, 4500, 4500, 7);
	SmmDCSplitState st = smmDCSParseSplitFrom(raw, "20261221:1:1");
	check(st.ok && st.phase == "labyrinth" && st.turns == 4 && st.k == 2 && near(st.outside, 6000) && near(st.x5, 4500) && st.spentAtSolve == 7,
		"the day's split round-trips (" + raw + ")");
	check(!smmDCSParseSplitFrom(raw, "20261222:1:1").ok, "yesterday's split is not today's");
	// a fractional O: stored rounded down, so the marginal action still passes ">= floor"
	float [int] frac;
	frac[0] = 9000.4; frac[1] = 6000.8;
	SmmDCSplit fracS = smmDCSTurnSplitFrom(frac, 2, 4500, 0, 0);
	SmmDCSplitState fracSt = smmDCSParseSplitFrom(smmDCSFormatSplit("20261221:1:1", "labyrinth", fracS, 0, 0, 0), "20261221:1:1");
	float fracFloor = smmDCSFloorFrom(true, fracSt.ok, fracSt.outside, "", 5175, 4500);
	check(fracS.k == 2 && fracSt.ok && 6000.8 >= fracFloor && ceil(fracFloor) <= 6000.8,
		"a fractional marginal value (6000.8) passes the stored floor (" + fracFloor + ")");
	check(!smmDCSParseSplitFrom("20261221:1:1|labyrinth|4|9|1|1|1|1|1|1|1", "20261221:1:1").ok, "a split with k > T is refused");
	check(!smmDCSParseSplitFrom("garbage", "20261221:1:1").ok && !smmDCSParseSplitFrom("", "20261221:1:1").ok, "a malformed split is refused");

	// --- P(e) part (a) ------------------------------------------------------
	check(smmDCSGemHaircutFrom(0, 10, 0.10, 0.30) == 0 && smmDCSGemHaircutFrom(10, 10, 0.10, 0.30) == 0, "no haircut within one day of own sales");
	check(near(smmDCSGemHaircutFrom(20, 10, 0.10, 0.30) * 100, 10), "one day beyond: 10%");
	check(near(smmDCSGemHaircutFrom(100, 10, 0.10, 0.30) * 100, 30), "capped at 30%");
	check(near(smmDCSGemHaircutFrom(5, 0, 0.10, 0.30) * 100, 30), "unsold stock with no measured sales takes the cap");
	// own sales, measured by crimbo.store from its own shop (not market volume)
	SmmDCSGemShop [int] shop = smmDCSParseGemShopFrom("");
	smmDCSNoteGemShopFrom(shop, 7, 100, 0, 10);
	check(smmDCSOwnSalesFrom(shop, 7) == 0 && shop[7].sales == -1, "first sight: no sales measured, the haircut takes its cap");
	smmDCSNoteGemShopFrom(shop, 7, 100, 10, 12);
	check(shop[7].shopAfter == 12 && shop[7].sales == -1, "a second run the same day only moves the shop count");
	smmDCSNoteGemShopFrom(shop, 7, 101, 5, 15);
	check(smmDCSOwnSalesFrom(shop, 7) == 7, "a day later: 12 in the shop, 5 left -> 7 sold a day");
	smmDCSNoteGemShopFrom(shop, 7, 103, 9, 9);
	check(smmDCSOwnSalesFrom(shop, 7) == 3, "two days later: 6 sold over 2 days -> 3 a day");
	smmDCSNoteGemShopFrom(shop, 8, 103, 0, 0);
	smmDCSNoteGemShopFrom(shop, 8, 104, 0, 0);
	check(shop[8].sales == -1, "an empty shop measures nothing");
	SmmDCSGemShop [int] shopBack = smmDCSParseGemShopFrom(smmDCSFormatGemShop(shop) + ";junk;1:2:x:4");
	check(count(shopBack) == 2 && shopBack[7].sales == 3 && shopBack[7].day == 103 && shopBack[8].sales == -1, "the gem shop record round-trips; junk is dropped");
	check(near(smmDCSGemHaircutFrom(40, smmDCSOwnSalesFrom(shopBack, 99), 0.10, 0.30) * 100, 30),
		"high market volume never stands in for own sales: unmeasured -> the cap");
	check(near(smmDCSGemAskFrom(2500, 2221, 2400, 0), 2221), "part (a) is the lowest of Pricegun's day, the mall and today's ask");
	check(near(smmDCSGemAskFrom(0, 2221, 0, 0.10), 1998.9), "unknown prices are skipped; the haircut comes off");
	check(smmDCSGemAskFrom(0, 0, 0, 0) == 0, "nothing known: 0");

	// --- P(e) part (c) ------------------------------------------------------
	check(smmDCSGemShadowPriceFrom(1500, 41, 2221) == 2221 && smmDCSGemShadowPriceFrom(1500, 0, 2221) == 1500,
		"the Museum's missing copies are worth their replacement cost; then P(e) falls to (a)");
	check(near(smmDCSGemBatchValueFrom(700, 41, 2221, 1500), 41 * 2221 + 659 * 1500.0),
		"a diamond Giant Vein: 41 missing copies at replacement cost, the rest at (a)");
	check(near(smmDCSGemBatchValueFrom(4, 0, 2221, 1500), 6000) && near(smmDCSGemBatchValueFrom(4, 10, 1000, 1500), 6000),
		"once the Museum is full, or replacement is cheaper, a batch is worth (a)");

	// --- 2.4: veins by value ------------------------------------------------
	string [int] veinElems;
	veinElems[0] = "sleaze"; veinElems[1] = "physical"; veinElems[2] = "physical"; veinElems[3] = ""; veinElems[4] = "stench";
	float [string] ask;
	ask["sleaze"] = 375; ask["physical"] = 2221; ask["stench"] = 1300;
	int [string] need;
	need["physical"] = 6;
	float [string] repl;
	repl["physical"] = 2500;
	float [int] vv = smmDCSVeinValuesFrom(veinElems, ask, need, repl);
	check(near(vv[0], 1500), "a sleaze vein is 4.0 x P(e) = 1.5k (not 3.0 gems)");
	check(near(vv[1], 4 * 2500), "the first diamond vein fills 4 missing Museum copies at replacement cost");
	check(near(vv[2], 2 * 2500 + 2 * 2221), "the second takes the last 2, then (a)");
	check(vv[3] < 0, "a vein of unknown element is unranked");
	string [int] veinPos;
	veinPos[0] = "a"; veinPos[1] = "b"; veinPos[2] = "c"; veinPos[3] = "manual"; veinPos[4] = "e";
	string [int] rankedVeins = smmDCSRankVeinsFrom(veinPos, vv, 4500, true);
	check(count(rankedVeins) == 4 && rankedVeins[0] == "b" && rankedVeins[1] == "c" && rankedVeins[2] == "e" && rankedVeins[3] == "manual",
		"veins best first, only while >= O (the 1.5k sleaze vein is left), unknown element last");
	string [int] splitVeins = smmDCSRankVeinsFrom(veinPos, vv, 4500, false);
	check(count(splitVeins) == 3 && splitVeins[2] == "e", "under the split an unknown-element vein is left out, as in its solve (no turn taken from a valued room)");

	// the ranked list for the split: one Giant Vein, room places for their caps, at most maxTurns
	float [int] pv; boolean [int] pg;
	pv[0] = 900000; pg[0] = true;
	pv[1] = 800000; pg[1] = true;
	pv[2] = 12000; pg[2] = false;
	float [int] rv; int [int] rc;
	rv[0] = 5000; rc[0] = 3;
	float [int] rankedAll = smmDCSRankedFrom(pv, pg, vv, rv, rc, 6, 100);
	check(count(rankedAll) == 6 && rankedAll[0] == 900000 && rankedAll[1] == 12000, "one Giant Vein a day, best first, at most maxTurns");
	float [int] rankedAllBig = smmDCSRankedFrom(pv, pg, vv, rv, rc, 100, 100);
	check(count(rankedAllBig) == 2 + 4 + 3, "piles, ranked veins (unknown element left out) and 3 room fights");
	// veins and rooms share the non-pile budget: 2 turns, 1 non-pile turn left,
	// veins 10k and 9k and a pile 8k -> [10k, 8k], not both veins (O = 8k, not 9k)
	float [int] mixP; boolean [int] mixG; float [int] mixV; float [int] mixR; int [int] mixC;
	mixP[0] = 8000; mixG[0] = false;
	mixV[0] = 10000; mixV[1] = 9000;
	float [int] mixed = smmDCSRankedFrom(mixP, mixG, mixV, mixR, mixC, 2, 1);
	SmmDCSplit mixS = smmDCSTurnSplitFrom(mixed, 2, 4500, 0, 0);
	check(count(mixed) == 2 && mixed[0] == 10000 && mixed[1] == 8000 && mixS.k == 2 && near(mixS.outside, 8000),
		"the non-pile cap: one vein and the pile, O = 8k (the executor can do both)");
	check(count(smmDCSRankedFrom(mixP, mixG, mixV, rv, rc, 10, 0)) == 1, "no non-pile turns left: piles only");
	// the executor's vein threshold: 1 non-pile turn, a 9k vein and a 50k room -> the vein waits for the room
	float [int] thV; float [int] thR; int [int] thC;
	thV[0] = 9000; thR[0] = 50000; thC[0] = 3;
	check(near(smmDCSOtherThresholdFrom(thV, thR, thC, 1), 50000), "one non-pile turn: only the 50k room passes, not the 9k vein");
	check(near(smmDCSOtherThresholdFrom(thV, thR, thC, 4), 0), "enough non-pile turns for all: no threshold");
	check(smmDCSOtherThresholdFrom(thV, thR, thC, 0) > 100000000.0, "no non-pile turn: no vein");
	thV[1] = 60000;
	check(near(smmDCSOtherThresholdFrom(thV, thR, thC, 2), 50000), "two turns: the 60k vein and a 50k room, not the 9k vein");
	// an explicit crimboStopValue: the split, X and X5 count only what the executor takes
	float [int] ov;
	ov[0] = 20000; ov[1] = 9000; ov[2] = 9000; ov[3] = 9000; ov[4] = 9000; ov[5] = 9000; ov[6] = -500;
	float [int] ovAt = smmDCSRankedAtLeastFrom(ov, smmDCSExplicitMinFrom("10000"));
	check(count(ovAt) == 1 && near(smmDCSExtraValueFrom(ovAt, 1, 4500, 0, 0, 5), 4500),
		"crimboStopValue 10k: the five 9k actions are not counted, X5 = 4.5k (not 9k)");
	check(count(smmDCSRankedAtLeastFrom(ov, smmDCSExplicitMinFrom(""))) == 6 && smmDCSExplicitMinFrom("x") == 0,
		"no explicit stop value: only the negative action is left out");

	// shadow-priced piles: the biggest pile of an element takes the Museum's copies
	SmmDCLPile [int] piles;
	piles[0] = new SmmDCLPile("10,10", "physical", 100.0, false, 0.0, 11.0);
	piles[1] = new SmmDCLPile("50,50", "physical", 70.0, true, 0.0, 700.0);
	piles[2] = new SmmDCLPile("20,20", "hot", 150.0, false, 0.0, 17.0);
	float [string] pAsk;
	pAsk["physical"] = 1500; pAsk["hot"] = 400;
	int [string] pNeed;
	pNeed["physical"] = 41;
	float [string] pRepl;
	pRepl["physical"] = 2221;
	SmmDCLPile [int] shadow = smmDCLPilesAtShadowPriceFrom(piles, pAsk, pNeed, pRepl);
	check(shadow[0].giant && near(shadow[0].value, 41 * 2221 + 659 * 1500.0), "the diamond Giant Vein ranks first and closes the Museum gap in one turn");
	check(near(shadow[1].value, 11 * 1500.0) && near(shadow[2].value, 17 * 400.0), "the other piles are worth (a) once the gap is closed");

	// --- 2.5: deferred vapor at X5 -----------------------------------------
	check(near(smmDCLVaporNext5From(true, true, 4500, 99999), 22500) && near(smmDCLVaporNext5From(false, true, 4500, 99999), 99999)
		&& near(smmDCLVaporNext5From(true, false, 4500, 99999), 99999), "deferred vapor is worth 5 x X5 only with the split on and solved");

	// --- 2.1: the potion test ----------------------------------------------
	check(smmDCSResistPotion("sleaze") == "sinful perfume" && smmDCSResistPotion("stench") == "ultraconcentrated patchouli oil"
		&& smmDCSResistPotion("spooky") == "twice-burned ashes" && smmDCSResistPotion("hot") == "ice cube from Hell"
		&& smmDCSResistPotion("cold") == "charred bunting" && smmDCSResistPotion("physical") == "", "the +9 potion for each element");
	check(!smmDCSPotionTestDueFrom(1, 1) && smmDCSPotionTestDueFrom(2, 0) && smmDCSPotionTestDueFrom(1, 2), "due after 2 days or 2 map revisions");
	check(smmDCSPotionVerdictFrom(3, 1, 40) == "confirmed", "any collected revisit confirms");
	check(smmDCSPotionVerdictFrom(3, 0, 51) == "negative", "negative only with resistance >= 51 at the revisit");
	check(smmDCSPotionVerdictFrom(3, 0, 50) == "inconclusive" && smmDCSPotionVerdictFrom(0, 0, 99) == "inconclusive",
		"a weaker test (or none) leaves the positions unknown, never dead");
	check(smmDCSShortNeedFrom(102) == 51 && smmDCSShortNeedFrom(40) == 20 && smmDCSShortNeedFrom(0) == 1, "need = yield / 2, at most 51");
	check(smmDCSPotionAffordableFrom(30000, 60000, 100000) && !smmDCSPotionAffordableFrom(50000, 60000, 100000) && !smmDCSPotionAffordableFrom(0, 0, 100000),
		"the potion fits the day's resistance budget, and an unknown price buys nothing");
	SmmDCSUnknownSeen [string] seen;
	smmDCSNoteUnknownFrom(seen, "5,6", "hot", "2026-12-20", 80);
	smmDCSNoteUnknownFrom(seen, "5,6", "hot", "2026-12-20", 80);
	check(seen["5,6"].days == 1, "a second unknown visit the same day counts once");
	smmDCSNoteUnknownFrom(seen, "5,6", "hot", "2026-12-21", 82);
	check(seen["5,6"].days == 2 && seen["5,6"].yield == 82, "a new day counts");
	seen["5,6"].status = "short:41";
	smmDCSNoteUnknownFrom(seen, "7,8", "cold", "2026-12-21", 60);
	SmmDCSUnknownSeen [string] back = smmDCSParseUnknownSeenFrom(smmDCSFormatUnknownSeen(seen));
	check(count(back) == 2 && back["5,6"].status == "short:41" && smmDCSSeenShortNeedFrom(back["5,6"].status) == 41 && back["7,8"].element == "cold",
		"the across-day record round-trips");
	smmDCSNoteUnknownFrom(seen, "9,9", "cold", "2026-12-19", 60);
	smmDCSPruneUnknownSeenFrom(seen, "2026-12-21", 2);
	check(count(seen) == 2 && !(seen contains "9,9"), "pruning drops old single-day entries first");
	SmmDCSUnknownSeen [string] many;
	many["a"] = new SmmDCSUnknownSeen("cold", 3, "2026-12-10", 0, "");
	many["b"] = new SmmDCSUnknownSeen("cold", 2, "2026-12-15", 0, "neg");
	many["c"] = new SmmDCSUnknownSeen("cold", 2, "2026-12-21", 0, "");
	smmDCSPruneUnknownSeenFrom(many, "2026-12-21", 2);
	check(count(many) == 2 && !(many contains "a") && (many contains "c"), "then the oldest multi-day entries: the bound holds");

	// --- 3.1 and 3.4 --------------------------------------------------------
	check(smmDCSDietStoreEntryFrom(10001, 10, 1000.0, 29997, 35, 12) == "10001:10000:3:12", "Lacryma at 10 emeralds x P(e): 3 copies from 35 spare gems, 12 kept");
	check(smmDCSDietStoreEntryFrom(10001, 10, 3500.0, 29997, 35, 0) == "", "no store row when the mall is cheaper");
	check(smmDCSDietStoreEntryFrom(10001, 10, 1000.0, 29997, 9, 0) == "", "no store row without 10 spare gems");
	check(smmDCSDietStoreEntryFrom(10001, 10, 1000.0, 0, 10, -3) == "10001:10000:1:0", "no mall price: the store row still counts");
	check(smmDCSDietStoreEntryFrom(10001, 10, 0.0, 29997, 50, 0) == "", "an unpriced gem is not spent");
	check(smmDCSGemsForMarketFrom(25, true, true, 10) == 15 && smmDCSGemsForMarketFrom(8, true, true, 10) == 0
		&& smmDCSGemsForMarketFrom(25, true, false, 10) == 25 && smmDCSGemsForMarketFrom(25, false, true, 10) == 25,
		"tomorrow's 10 vapor rubies are never listed or spent; other gems are not held");

	// --- #395 automated review ----------------------------------------------
	check(smmDCSDietStoreEntryFrom(10001, 5, 1000.0, 29997, 35, 0) == "", "only 10-gem recipes are planned (the purchaser buys no other)");
	float [int] tieRanked; tieRanked[0] = 50000; tieRanked[1] = 9000.4; tieRanked[2] = 9000;
	check(smmDCSTiesFrom(tieRanked, 2, 9000.4) == 1 && smmDCSTiesFrom(tieRanked, 3, 9000) == 2,
		"the split counts its selected actions at the cutoff");
	SmmDCSplit tieS = smmDCSTurnSplitFrom(tieRanked, 2, 4500, 0, 0);
	SmmDCSplitState tieSt = smmDCSParseSplitFrom(smmDCSFormatSplit("e", "labyrinth", tieS, 0, 0, 0, 1), "e");
	check(tieSt.ok && tieSt.ties == 1, "the stored split keeps its cutoff ties");
	check(smmDCSParseSplitFrom(smmDCSFormatSplit("e", "labyrinth", tieS, 0, 0, 0), "e").ties == -1, "a split stored without ties limits none");
	float [int] tVeins; tVeins[0] = 9000; tVeins[1] = 9000;
	float [int] tRooms; tRooms[0] = 50000;
	int [int] tCaps; tCaps[0] = 1;
	float tThr = smmDCSOtherThresholdFrom(tVeins, tRooms, tCaps, 2);
	check(near(tThr, 9000) && smmDCSVeinSlotsFrom(tVeins, tRooms, tCaps, 2, tThr) == 1,
		"two 9k veins tied at the threshold take one turn: the 50k room keeps the other");
	check(smmDCSVeinSlotsFrom(tVeins, tRooms, tCaps, 5, smmDCSOtherThresholdFrom(tVeins, tRooms, tCaps, 5)) == 1000000, "no limit while the budget is not binding");
	check(smmDCSGarboDoneFrom(13, 13) && smmDCSGarboDoneFrom(12, 13) && !smmDCSGarboDoneFrom(14, 13),
		"garbo.final runs no garbo at or under the protected stop (every turn to the labyrinth, or T = 0)");
	SmmDCSUnknownSeen [string] shortSeen;
	smmDCSNoteShortFrom(shortSeen, "3,4", "hot", "20261221", 40, 30);
	check((shortSeen contains "3,4") && shortSeen["3,4"].status == "short:30" && smmDCSSeenShortNeedFrom(shortSeen["3,4"].status) == 30,
		"a pile seen resistance_short keeps its need for later days");
	smmDCSNoteShortFrom(shortSeen, "3,4", "hot", "20261221", 40, 0);
	check(!(shortSeen contains "3,4"), "no need read: the record is forgotten, as before");

	check(smmDCSTiesUsedFrom("e|labyrinth|7|2", "e|labyrinth|7") == 2 && smmDCSTiesUsedFrom("e|final|9|2", "e|labyrinth|7") == 0 && smmDCSTiesUsedFrom("", "e|labyrinth|7") == 0,
		"cutoff turns spent are kept across runs of the same solve, and start over with a new one");
	int [int] prog = smmDCSPotionProgressFrom("started:2:1:47");
	check(prog[0] == 2 && prog[1] == 1 && prog[2] == 47, "a resumed potion test keeps its revisits, collections and best resistance");
	prog = smmDCSPotionProgressFrom("started");
	check(prog[0] == 0 && prog[1] == 0 && prog[2] == 0, "an older bare started marker resumes from nothing");

	float [string] hc; hc["hot"] = 0.3; hc["cold"] = 0.0; hc["sleaze"] = 0.125;
	float qh = smmDCSGemHaircutFrom(10, 6, 0.10, 0.30);
	hc["spooky"] = qh;
	string hcRaw = smmDCSFormatHaircutsFrom("e:1:1|labyrinth|4", hc);
	float [string] hcBack = smmDCSParseHaircutsFrom(hcRaw, "e:1:1|labyrinth|4");
	check(count(hcBack) == 4 && nearRate(hcBack["hot"], 0.3) && nearRate(hcBack["cold"], 0.0) && nearRate(hcBack["sleaze"], 0.125)
		&& hcBack["spooky"] == qh
		&& smmDCSGemAskFrom(1500, 1500, 1500, qh) * 4.0 == smmDCSGemAskFrom(1500, 1500, 1500, hcBack["spooky"]) * 4.0,
		"a resumed run gets identical quantized haircuts back so selected veins stay above floor");
	check(count(smmDCSParseHaircutsFrom(hcRaw, "e:1:1|final|9")) == 0, "a new solve does not reuse them");
	// potion revisit admission: never displace a higher-value remaining room/vein or exceed cutoff ties
	float [int] pCands; pCands[0] = 10000; pCands[1] = 9500;
	float [int] pOther; pOther[0] = 50000;
	check(smmDCSPotionAdmitCountFrom(pCands, pOther, 3, 1, 9000, 1, 0) == 0,
		"10k potion revisit does not displace a 50k room with 1 turn left");
	check(smmDCSPotionAdmitCountFrom(pCands, pOther, 3, 2, 9000, 1, 0) == 1,
		"with 2 turns left, 1 revisit fits alongside the 50k room");
	float [int] pTieCands; pTieCands[0] = 9000; pTieCands[1] = 9000;
	float [int] pNoOther;
	check(smmDCSPotionAdmitCountFrom(pTieCands, pNoOther, 3, 5, 9000, 1, 1) == 0,
		"exhausted cutoff ties admit 0 cutoff revisits (no potion bought)");
	check(smmDCSPotionAdmitCountFrom(pTieCands, pNoOther, 3, 5, 9000, 1, 0) == 1,
		"one remaining cutoff tie admits at most one cutoff revisit");
	// potion test completion: finish when confirmed or due positions exhausted even at 0 budget
	check(smmDCSPotionShouldFinishFrom(1, 1, 2, 0), "confirmed revisit finishes immediately even at 0 budget");
	check(smmDCSPotionShouldFinishFrom(1, 0, 0, 0), "exhausting the only due revisit finishes even at 0 budget");
	check(!smmDCSPotionShouldFinishFrom(1, 0, 2, 0), "unconfirmed with due positions left and 0 budget pauses for resume");
	check(!smmDCSPotionShouldFinishFrom(0, 0, 2, 0), "0 revisits does not finish");
	// restored short deferrals: already-sufficient resistance and inter-day capability upgrades release the pile
	SmmDCSUnknownSeen [string] baseSeen;
	smmDCSNoteShortFrom(baseSeen, "4,5", "hot", "20261221", 80, 50, 40, 45);
	check(smmDCSSeenShortNeedFrom(baseSeen["4,5"].status) == 50 && smmDCSSeenShortHasBaseFrom(baseSeen["4,5"].status)
		&& smmDCSSeenShortHaveFrom(baseSeen["4,5"].status) == 40 && smmDCSSeenShortCapFrom(baseSeen["4,5"].status) == 45,
		"short status preserves need and resistance baseline");
	check(smmDCLShortRestoreReasonFrom("hot", baseSeen["4,5"].status, 51, 45) == "",
		"already-sufficient resistance is not deferred when restoring a short record");
	check(smmDCLShortRestoreReasonFrom("hot", baseSeen["4,5"].status, 40, 55) == "",
		"an inter-day capability upgrade releases a restored short record");
	check(smmDCLShortRestoreReasonFrom("hot", baseSeen["4,5"].status, 40, 45) == "res;hot;50;40;45",
		"unchanged insufficient resistance restores the original baseline deferral");
	check(smmDCLShortRestoreReasonFrom("hot", "short:50", 51, 51) == "",
		"legacy short:50 record is not deferred when current resistance is already 51");
	SmmDCLMapRow [string] liveCheckRows;
	liveCheckRows["1,1"] = new SmmDCLMapRow(1, 1, 1, 10.0, "hot", "", "", "trial", "Pile of Hot Gems", false, false, false);
	liveCheckRows["1,2"] = new SmmDCLMapRow(2, 1, 2, 10.0, "cold", "", "", "trial", "Pile of Cold Gems", false, false, false);
	liveCheckRows["1,3"] = new SmmDCLMapRow(3, 1, 3, 10.0, "hot", "", "", "trial", "Pile of Hot Gems", true, false, false);
	check(smmDCLRowMatchesPile(liveCheckRows, "1,1", "hot") && !smmDCLRowMatchesPile(liveCheckRows, "1,2", "hot")
		&& !smmDCLRowMatchesPile(liveCheckRows, "1,3", "hot") && !smmDCLRowMatchesPile(liveCheckRows, "9,9", "hot"),
		"live row validation accepts only an unspent pile of the recorded element");
	string triedRaw = smmDCSPotionTriedAddFrom("", "e:1:1", "cold", "3,4", 51, "unknown");
	triedRaw = smmDCSPotionTriedAddFrom(triedRaw, "e:1:1", "cold", "5,6", 51, "collected");
	triedRaw = smmDCSPotionTriedAddFrom(triedRaw, "e:1:1", "hot", "7,8", 40, "resistance_short");
	SmmDCSPotionTry [string] tried = smmDCSPotionTriedFrom(triedRaw, "e:1:1", "cold");
	check(count(tried) == 2 && tried["3,4"].have == 51 && tried["3,4"].outcome == "unknown" && tried["5,6"].outcome == "collected",
		"a resumed potion test knows which positions it revisited, at what resistance, with what outcome");
	int [int] triedP = smmDCSPotionProgressFromTried(tried);
	check(triedP[0] == 2 && triedP[1] == 1 && triedP[2] == 51,
		"potion progress derived from persisted per-position tries recovers revisits/collected/bestHave across interruption");
	// unpriced vein (ask = 0, no Museum replacement) is unranked (-1) and never selected even with a 120k ticket
	string [int] zpVeins; zpVeins[0] = "hot";
	float [string] zpAsk; zpAsk["hot"] = 0.0;
	int [string] zpNeed; float [string] zpRepl;
	float [int] zpVals = smmDCSVeinValuesFrom(zpVeins, zpAsk, zpNeed, zpRepl);
	float [int] zpEmptyP; boolean [int] zpEmptyG; float [int] zpEmptyR; int [int] zpEmptyC;
	float [int] zpRanked = smmDCSRankedFrom(zpEmptyP, zpEmptyG, zpVals, zpEmptyR, zpEmptyC, 5, 5);
	check(zpVals[0] < 0.0 && count(zpRanked) == 0 && smmDCSTurnSplitFrom(zpRanked, 4, 4500, 40000, 120000).k == 0,
		"an unpriced vein (0 ask, no Museum need) is unranked and never mined even with a 120k Dinsey ticket");
	// below-floor vein does not consume Museum need that a profitable room can use; rooms allocate by marginal Museum value
	SmmDCLPile [int] rmEmptyP;
	string [int] rmVE; rmVE[0] = "hot";
	float [int] rmVV; rmVV[0] = 4000.0; // below explicit floor 10000
	int [string] rmInitNeed; rmInitNeed["hot"] = 4;
	int [string] rmLeft = smmDCLRoomMuseumNeedFrom(rmEmptyP, rmVE, rmVV, rmInitNeed, 10000.0);
	check(rmLeft["hot"] == 4, "below-floor vein does not deduct Museum copies from rooms");
	SmmDCLRoomCand [int] rCands;
	rCands[0] = new SmmDCLRoomCand("hall", "cold", 6000.0, 1.0, 500.0, 500.0);
	rCands[1] = new SmmDCLRoomCand("hall", "hot", 5000.0, 1.0, 1000.0, 3000.0); // 7000 with Museum premium > 6000
	int [string] rPlaceRem; rPlaceRem["hall"] = 5;
	float [int] rAllocVals; int [int] rAllocCaps;
	smmDCLAllocateRoomFightsFrom(rCands, rPlaceRem, rmLeft, true, 0.0, rAllocVals, rAllocCaps);
	check(count(rAllocVals) == 2 && near(rAllocVals[0], 7000.0) && rAllocCaps[0] == 4
		&& near(rAllocVals[1], 6000.0) && rAllocCaps[1] == 1,
		"room allocation picks lower-base room first while its Museum premium makes it best, then switches once filled");
	// expected gems per fight (3 slots * 0.49 / 3.0 = 0.49) supports 6 full premium fights + 1 partial for 3 missing gems
	SmmDCLRoomCand [int] rFracCands;
	rFracCands[0] = new SmmDCLRoomCand("hall", "hot", 4000.0, 3 * 0.49 / 3.0, 1000.0, 5000.0);
	int [string] rFracRem; rFracRem["hall"] = 10;
	int [string] rFracNeed; rFracNeed["hot"] = 3;
	float [int] rFracVals; int [int] rFracCaps;
	smmDCLAllocateRoomFightsFrom(rFracCands, rFracRem, rFracNeed, true, 0.0, rFracVals, rFracCaps);
	check(count(rFracVals) == 3 && rFracCaps[0] == 6 && near(rFracVals[0], 4000.0 + 0.49 * 4000.0)
		&& rFracCaps[1] == 1 && near(rFracVals[1], 4000.0 + (3.0 - 6 * 0.49) * 4000.0)
		&& rFracCaps[2] == 3 && near(rFracVals[2], 4000.0),
		"3-slot room (0.49 expected gems/fight) with 3 missing Museum gems gets 6 full premium fights, 1 partial, and 3 base fights");
	// joint Museum allocation: unselected lower-value vein does not strip a higher-value room's premium
	SmmDCLPile [int] jmNoPiles;
	string [int] jmVeins; jmVeins[0] = "hot";
	float [string] jmAsk; jmAsk["hot"] = 700.0;
	int [string] jmNeed; jmNeed["hot"] = 4;
	float [string] jmRepl; jmRepl["hot"] = 1000.0;
	SmmDCLRoomCand [int] jmRooms;
	jmRooms[0] = new SmmDCLRoomCand("hall", "hot", 4500.0, 0.49, 700.0, 1000.0);
	int [string] jmPlaceRem; jmPlaceRem["hall"] = 1;
	float [int] jmPV; boolean [int] jmPG; float [int] jmVV; float [int] jmRV; int [int] jmRC;
	smmDCLJointMuseumAllocateFrom(jmNoPiles, jmVeins, jmAsk, jmNeed, jmRepl, jmRooms, jmPlaceRem, true, 0.0, jmPV, jmPG, jmVV, jmRV, jmRC);
	float [int] jmRanked = smmDCSRankedFrom(jmPV, jmPG, jmVV, jmRV, jmRC, 2, 2);
	check(count(jmRV) == 1 && near(jmRV[0], 4647.0) && count(jmVV) == 1 && near(jmVV[0], 2800.0 + 3.51 * 300.0)
		&& smmDCSTurnSplitFrom(jmRanked, 1, 4600.0, 0.0, 0.0).k == 1,
		"joint Museum allocation keeps 4647 room premium ahead of 4000 vein so split selects k=1 at VOA 4600 without double-counting");
	// otherCap=0 excludes rooms/veins BEFORE allocating Museum premiums so an executable 4-gem pile keeps full 4000 value
	SmmDCLPile [int] ocPiles; ocPiles[0] = new SmmDCLPile("3,3", "hot", 5, false, 0, 4);
	float [int] ocPV; boolean [int] ocPG; float [int] ocVV; float [int] ocRV; int [int] ocRC;
	smmDCLJointMuseumAllocateFrom(ocPiles, jmVeins, jmAsk, jmNeed, jmRepl, jmRooms, jmPlaceRem, true, 0.0, 0, ocPV, ocPG, ocVV, ocRV, ocRC);
	check(count(ocPV) == 1 && near(ocPV[0], 4000.0) && count(ocRV) == 0 && ocVV[0] < 0.0
		&& smmDCSTurnSplitFrom(smmDCSRankedFrom(ocPV, ocPG, ocVV, ocRV, ocRC, 2, 0), 1, 3900.0, 0.0, 0.0).k == 1,
		"otherCap=0 prevents unavailable rooms/veins from consuming Museum premiums ahead of an executable 4k pile");
	// runtime vein/room comparison with otherCap=1: room (4720.5) beats vein (4379.5 -> excluded), so 0 veins are mined
	float [string] rtRepl; rtRepl["hot"] = 1150.0;
	SmmDCLRoomCand [int] rtRooms; rtRooms[0] = new SmmDCLRoomCand("hall", "hot", 4500.0, 0.49, 700.0, 1150.0);
	float [int] rtPV; boolean [int] rtPG; float [int] rtVV; float [int] rtRV; int [int] rtRC;
	smmDCLJointMuseumAllocateFrom(jmNoPiles, jmVeins, jmAsk, jmNeed, rtRepl, rtRooms, jmPlaceRem, true, 0.0, 1, rtPV, rtPG, rtVV, rtRV, rtRC);
	check(count(rtRV) == 1 && near(rtRV[0], 4720.5) && rtVV[0] < 0.0,
		"with otherCap=1, joint execution-time allocation picks 4720.5 room over 4600 vein and excludes the inferior vein");
	// unpriced pile is excluded (valued -1, not 0) so a 120k Dinsey ticket cannot select it
	SmmDCLPile [int] unpP; unpP[0] = new SmmDCLPile("7,7", "hot", 5, false, 0, 10);
	float [string] zeroAsk; zeroAsk["hot"] = 0.0;
	int [string] zeroNeed; float [string] zeroRepl;
	SmmDCLPile [int] unpShadow = smmDCLPilesAtShadowPriceFrom(unpP, zeroAsk, zeroNeed, zeroRepl);
	float [int] unpPV; boolean [int] unpPG; float [int] unpVV; float [int] unpRV; int [int] unpRC;
	SmmDCLRoomCand [int] noRCands; int [string] noPRem; string [int] noJVeins;
	smmDCLJointMuseumAllocateFrom(unpP, noJVeins, zeroAsk, zeroNeed, zeroRepl, noRCands, noPRem, true, 0.0, unpPV, unpPG, unpVV, unpRV, unpRC);
	check(unpShadow[0].value < 0.0 && count(unpPV) == 0
		&& smmDCSTurnSplitFrom(smmDCSRankedAtLeastFrom(smmDCSRankedFrom(unpPV, unpPG, unpVV, unpRV, unpRC, 5, 5), 0.0), 1, 4500.0, 40000.0, 120000.0).k == 0,
		"unpriced pile is excluded (-1) and never selected even with a 120k Dinsey ticket");
	// potion test admission + completion: 3 due piles with 1 turn left and 1 miss leaves 2 untried due piles, so does not finalize early
	float [int] pt3Vals; pt3Vals[0] = 9000; pt3Vals[1] = 8000; pt3Vals[2] = 7000;
	float [int] ptNoOther;
	int ptAdmit1 = smmDCSPotionAdmitCountFrom(pt3Vals, ptNoOther, 3, 1, 5000, -1, 0);
	check(ptAdmit1 == 1 && !smmDCSPotionShouldFinishFrom(1, 0, count(pt3Vals) - ptAdmit1, 0)
		&& smmDCSPotionShouldFinishFrom(1, 1, count(pt3Vals) - ptAdmit1, 0),
		"with 3 due piles and 1 turn left, a single non-collecting revisit leaves 2 eligible piles and keeps the test open for a later run");
	// joint execution-time pile valuation shares Museum premiums with competing rooms:
	// hot room (4720.5) claims 0.49 gem first, dropping hot 4-gem pile from 4600 to 4379.5 (< 4500 cutoff), so only the 4500 cold pile runs before the room
	SmmDCLPile [int] jpIn;
	jpIn[0] = new SmmDCLPile("1,1", "hot", 5, false, 0, 4);
	jpIn[1] = new SmmDCLPile("2,2", "cold", 5, false, 0, 9);
	float [string] jpAsk; jpAsk["hot"] = 700.0; jpAsk["cold"] = 500.0;
	SmmDCLPile [int] jpOut = smmDCLJointPilesFrom(jpIn, noJVeins, jpAsk, jmNeed, rtRepl, rtRooms, jmPlaceRem, true, 1);
	check(count(jpOut) == 2 && jpOut[0].pos == "2,2" && near(jpOut[0].value, 4500.0)
		&& jpOut[1].pos == "1,1" && near(jpOut[1].value, 4379.5),
		"joint runtime pile valuation drops 4-gem hot pile to 4379.5 behind 4720.5 room so the pile loop preserves the better room's turn");
	// smmDCSTiesFrom handles unsorted ranked input cleanly
	float [int] unsortTies; unsortTies[0] = 5000; unsortTies[1] = 20000; unsortTies[2] = 5000;
	check(smmDCSTiesFrom(unsortTies, 2, 5000.0) == 1, "smmDCSTiesFrom sorts descending before counting cutoff-band turns");
	check(count(smmDCSPotionTriedFrom(triedRaw, "e:2:1", "cold")) == 0 && count(smmDCSPotionTriedFrom(smmDCSPotionTriedAddFrom(triedRaw, "e:2:1", "cold", "1,1", 51, "x"), "e:2:1", "cold")) == 1,
		"the revisits start over each day");
	SmmDCSUnknownSeen [string] reSeen;
	smmDCSNoteUnknownFrom(reSeen, "9,9", "cold", "20261220", 40);
	reSeen["9,9"].status = "neg";
	smmDCSNoteUnknownFrom(reSeen, "9,9", "hot", "20261221", 40);
	check(reSeen["9,9"].element == "hot" && reSeen["9,9"].days == 1 && reSeen["9,9"].status == "", "another element at a coordinate starts its record over");

	// --- kill switches ------------------------------------------------------
	check(smmDCSwitchOnFrom("true") && !smmDCSwitchOnFrom("") && !smmDCSwitchOnFrom("True") && !smmDCSwitchOnFrom("false"),
		"a switch is on only when it is exactly true");
	smmDTestMode = true;
	clear(smmDTestProps);
	check(!smmDCLSplitOn() && !smmDCLSwitch(kSmmDCSwitchDietGems) && !smmDCLSwitch(kSmmDCSwitchResistBoost)
		&& !smmDCLSwitch(kSmmDCSwitchStorePricing) && !smmDCLSwitch(kSmmDCSwitchArbitrage), "every new acting path ships off");
	check(!smmDCHoldVaporRubies(), "the vapor-ruby hold is off by default");
	smmDTestProps["smm.daily.crimboStopValue"] = "";
	check(smmDCLFloorNow() == max(5175, smmDCEffectiveTurnValue()), "with the switch off the floor is unchanged");
	smmDTestProps["smm.daily." + kSmmDCSwitchTurnSplit] = "true";
	smmDTestProps[kSmmDCLSplitKey] = smmDCSFormatSplit(smmDEpoch(), "labyrinth", smmDCSTurnSplitFrom(v4, 4, 4500, 40000, 0), 4500, 4500, 0);
	check(smmDCLSplitOn() && smmDCLSplitStateNow().ok && near(smmDCLFloorNow(), 6000), "switch on with today's split: the floor is O");
	smmDTestProps["smm.daily." + kSmmDCSwitchStorePricing] = "true";
	smmDTestProps["smm.daily.crimboVapor"] = "true";
	check(smmDCHoldVaporRubies(), "crimboStorePricing holds tomorrow's vapor rubies while crimboVapor is on");
	clear(smmDTestProps);
	smmDTestMode = false;

	if (failures == 0) print("PASS smmDailyCrimboSplitTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboSplitTest: " + failures + " of " + checks);
}
