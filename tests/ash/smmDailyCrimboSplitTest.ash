// Offline tests for #390/#392 PR-B1.
import <smmDailyTasks.ash>
int checks; int failures;
void ck(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }
boolean near(float a, float b) { return a - b < 0.5 && b - a < 0.5; }
boolean nearRate(float a, float b) { return a - b < 0.001 && b - a < 0.001; }
SmmDCSplit ts(float [int] v, int t, float voa, float ex, float tk) { return smmDCSTurnSplitFrom(v, t, voa, ex, tk); }
float ev(float [int] v, int t, float voa, float ex, float tk, int s) { return smmDCSExtraValueFrom(v, t, voa, ex, tk, s); }
float [int] rk(float [int] p, boolean [int] g, float [int] v, float [int] r, int [int] c, int m, int o) { return smmDCSRankedFrom(p, g, v, r, c, m, o); }
SmmDCLRoomCand rc(string p, string e, float b, float gm, float a, float r) { return new SmmDCLRoomCand(p, e, b, gm, a, r); }
SmmDCLPile pl(string p, string e, float d, boolean g, float v, float gm) { return new SmmDCLPile(p, e, d, g, v, gm); }
float hcF(int u, int s) { return smmDCSGemHaircutFrom(u, s, 0.10, 0.30); }
float flF(boolean sp, boolean ok, float o, string r) { return smmDCSFloorFrom(sp, ok, o, r, 5175, 4500); }
string dse(int id, int gc, float gp, int mp, int sp, int kp) { return smmDCSDietStoreEntryFrom(id, gc, gp, mp, sp, kp); }
int pac(float [int] c, float [int] o, int mr, int b, int tf, int tl, int tu) { return smmDCSPotionAdmitCountFrom(c, o, mr, b, tf, tl, tu); }
SmmDCSplitState ps(string r, string e) { return smmDCSParseSplitFrom(r, e); }
string fs(string e, string p, SmmDCSplit s, float x, float x5, int sp) { return smmDCSFormatSplit(e, p, s, x, x5, sp); }
void ngs(SmmDCSGemShop [int] m, int id, int d, int b, int a) { smmDCSNoteGemShopFrom(m, id, d, b, a); }
void nuk(SmmDCSUnknownSeen [string] m, string p, string e, string d, int y) { smmDCSNoteUnknownFrom(m, p, e, d, y); }
string srr(string e, string st, int h, int c) { return smmDCLShortRestoreReasonFrom(e, st, h, c); }
void spP(string k, string v) { smmDTestProps["smm.daily." + k] = v; }
int rtF(int a, int b, int c) { return smmDCSRemTurnsFrom(a, b, c); }
int rt4(int a, int b, int c, int d) { return smmDCSRemTurnsFrom(a, b, c, d); }
string pta(string r, string e, string el, string p, int h, string o) { return smmDCSPotionTriedAddFrom(r, e, el, p, h, o); }
SmmDCSPotionTry [string] ptf(string r, string e, string el) { return smmDCSPotionTriedFrom(r, e, el); }
float tfF(boolean s, boolean b, float m, float v, string o) { return smmDCSTargetFloorFrom(s, b, m, v, o); }
float otF(float [int] v, float [int] r, int [int] c, int n) { return smmDCSOtherThresholdFrom(v, r, c, n); }
string rpF(string e) { return smmDCSResistPotion(e); }
string pvF(int a, int b, int c) { return smmDCSPotionVerdictFrom(a, b, c); }
boolean psf(int a, int b, int c, int d) { return smmDCSPotionShouldFinishFrom(a, b, c, d); }
int ssn(string s) { return smmDCSSeenShortNeedFrom(s); }
boolean ppe(float v, float f) { return smmDCSPotionPileEligibleFrom(v, f); }
boolean dsw(string k) { return smmDCLSwitch(k); }
float [int] gPV; boolean [int] gPG; float [int] gVV; float [int] gRV; int [int] gRC; float [int] gBI;
void runJM(SmmDCLPile [int] p, string [int] v, float [string] a, int [string] n, float [string] r, SmmDCLRoomCand [int] rcs, int [string] pr, int oc, float oref, boolean sw) {
	clear(gPV); clear(gPG); clear(gVV); clear(gRV); clear(gRC); clear(gBI);
	smmDCLJointMuseumAllocateFrom(p, v, a, n, r, rcs, pr, true, 0.0, oc, gPV, gPG, gVV, gRV, gRC, gBI, oref, sw);
}
void main() {
	float [int] v4 = {0: 50000, 1: 6000, 2: 4000, 3: 3000};
	SmmDCSplit na = ts(v4, 4, 4500, 40000, 120000); SmmDCSplit ac = ts(v4, 4, 4500, 40000, smmDCSTicketFrom(false, true, 120000));
	ck(na.k == 4 && na.turns - na.k == 0 && near(na.objective, 63000) && near(na.outside, 3000) && ac.k == 2 && near(ac.outside, 6000) && near(ac.objective, 105000), "naAc");
	ck(smmDCSTicketFrom(true, false, 120000) == 0 && smmDCSTicketFrom(false, false, 120000) == 120000 && smmDCSTicketFrom(false, false, 0) > 100000000.0, "tk");
	float [int] v4r = {0: 3000, 1: 50000, 2: 4000, 3: 6000}; float [int] low = {0: 1000}; float [int] none;
	SmmDCSplit go = ts(low, 3, 4500, 40000, 0);
	ck(ts(v4r, 4, 4500, 40000, 0).k == 2 && go.k == 0 && near(go.outside, 4500) && ts(none, 0, 4500, 40000, 120000).k == 0 && ts(none, 0, -5, 0, 0).outside >= 0
		&& smmDCSGarboValueFrom(0, 4500, 40000, 120000) == 0 && near(smmDCSGarboValueFrom(2, 4500, 40000, 120000), -71000) && ts(v4, 2, 0, 0, 0).k == 2 && ts(v4, 9, 0, 0, 0).k == 4, "edge");
	float [int] sp = {0: 50000, 1: 3000, 2: 3000};
	SmmDCSplit spS = ts(sp, 10, 4500, 40000, 120000);
	ck(spS.k == 3 && near(spS.objective, 56000) && near(ev(sp, 10, 4500, 40000, 120000, 5), 0.0)
		&& !smmDCSGarboProfitableFrom(7, spS) && smmDCSGarboProfitableFrom(20, spS), "sp");
	ck(!smmDCSNeedsLabyrinthSolveFrom(ps(fs("e", "labyrinth", spS, 0, 0, 0), "e"))
		&& smmDCSNeedsLabyrinthSolveFrom(ps(fs("e", "final", spS, 0, 0, 0), "e"))
		&& smmDCSNeedsLabyrinthSolveFrom(ps(fs("e", "finish", spS, 0, 0, 0), "e")), "ph");
	float [int] v3 = {0: 50000, 1: 20000, 2: 6000};
	string [int] three = {0: "1,1", 1: "2,2", 2: "3,3"};
	ck(ts(v3, 5, 4500, 0, 0).k == 3 && count(smmDCSRankVeinsFrom(three, v3, 4500, false)) == 3, "v3");
	ck(near(ev(v3, 2, 4500, 40000, 120000, 1), 6000) && near(ev(v4, 4, 4500, 40000, 0, 1), 4500)
		&& near(ev(v4, 4, 4500, 40000, 0, 5), 4500) && near(ev(v3, 0, 4500, 0, 0, 5), (50000 + 20000 + 6000 + 9000) / 5.0)
		&& ev(v3, 2, 0, 0, 0, 0) >= 0, "X");
	ck(smmDCSTurnsFrom(120, 30, 10, true) == 80 && smmDCSTurnsFrom(20, 30, 10, true) == 0 && smmDCSTurnsFrom(120, 30, 10, false) == 0, "T");
	ck(smmDCSExtrasFrom(40000, true, true, 0, 0) == 40000 && smmDCSExtrasFrom(40000, true, true, 0, 25) == 0
		&& smmDCSExtrasFrom(40000, false, false, 0, 0) == 0 && smmDCSExtrasFrom(40000, true, false, 0, 99) == 40000, "ex");
	ck(smmDTGarboHasNoBarf("nobarf") && smmDTGarboHasNoBarf("ascend NOBARF") && !smmDTGarboHasNoBarf("ascend")
		&& smmDCSOutsideVoaFrom(4500, false) == 0.0 && smmDCSOutsideVoaFrom(4500, true) == 4500.0, "nb");
	ck(smmDCSGarboStopFrom(10, 5) == 15 && smmDCSTurnsFrom(30, 10, 5, true) == 15
		&& smmDTGarboFinalCommand("garbo", smmDCSGarboStopFrom(10, 5), "", true) == "garbo -15 nodiet", "gs");
	string wb = smmDCSWorkerBaseBeforeBarfFrom("", "e:1:1", 0);
	ck(wb == "e:1:1|0" && smmDCSWorkerBaseBeforeBarfFrom(wb, "e:1:1", 50) == "e:1:1|0" && smmDCSWorkerBaseBeforeBarfFrom(wb, "e:2:1", 5) == "e:2:1|5", "wb");
	ck(smmDCSLabyrinthStopFrom(100, 20, 30) == 70 && smmDCSLabyrinthStopFrom(100, 20, 80) == 20 && smmDCSLabyrinthStopFrom(100, 20, 500) == 20, "ls");
	ck(smmDCSBudgetLeftFrom(30, 5, 5) == 30 && smmDCSBudgetLeftFrom(30, 5, 25) == 10 && smmDCSBudgetLeftFrom(30, 5, 50) == 0, "bd");
	ck(flF(false, true, 3000, "") == 5175 && flF(true, true, 3000, "") == 3000 && flF(true, false, 0, "") == 4500
		&& flF(true, true, 3000, "6000") == 6000 && smmDCSFloorOverrideFrom(true, true, 3000, "6000", 4500)
		&& flF(true, true, 8000, "6000") == 8000 && !smmDCSFloorOverrideFrom(true, true, 8000, "6000", 4500) && flF(true, true, 3000, "abc") == 3000, "fl");
	ck(near(tfF(true, false, 4500, 4500, ""), 0.01) && near(tfF(true, false, 4500, 4500, "3000"), 3000)
		&& near(tfF(true, true, 6000, 4500, ""), 4500) && near(tfF(false, false, 5175, 5175, ""), 5175), "tfl");
	smmDTestMode = true; clear(smmDTestProps);
	spP(kSmmDCSwitchTurnSplit, "true"); spP("garboArgs", "nobarf");
	ck(near(smmDCLTargetFloorNow(), 0.01), "nbTfl");
	SmmDCLRoom [int] subR = {0: new SmmDCLRoom("1,1", "The Very Hot Hall", "hot")};
	float [int] subV = {0: 3500.0}; int [string] subC; subC[smmDCLPlaceKey("Hall")] = 3; int [string] subF;
	ck(smmDCLUsefulRoomTurns(subR, subV, subC, subF, ceil(tfF(true, false, 4500, 4500, ""))) == 3, "subRm");
	clear(smmDTestProps); smmDTestMode = false;
	ck(rtF(2, 0, 1) == 1 && rtF(2, 1, 3) == 0 && rt4(2, 0, 2, 5) == 5, "remT");
	float [int] zfR = {0: 6000};
	SmmDCSplit zfS = ts(zfR, rtF(1, 0, 0), 4500, 0, 0);
	SmmDCSplit vpS = ts(v3, rt4(2, 0, 2, 5), 4500, 40000, 120000);
	ck(zfS.k == 1 && near(zfS.outside, 6000) && vpS.k == 3 && near(vpS.outside, 6000), "zfVp");
	ck(smmDCSMapDownSkipGarboFrom(true, 10, 4500, 40000, 120000) && !smmDCSMapDownSkipGarboFrom(true, 20, 4500, 40000, 120000) && !smmDCSMapDownSkipGarboFrom(false, 10, 4500, 40000, 120000), "mdSkip");
	SmmDCSplit zb0 = ts(v3, 0, 4500, 40000, 120000);
	SmmDCSplit zb5 = ts(v3, rt4(0, 0, 0, 5), 4500, 40000, 120000);
	ck(zb0.k == 0 && near(smmDCLVaporNext5From(true, true, ev(v3, 0, 4500, 40000, 120000, 5), 0), 76000) && zb5.k == 3 && count(smmDCSRankVeinsFrom(three, v3, zb5.outside, false)) == 3, "zbV");
	string raw = fs("20261221:1:1", "labyrinth", ts(v4, 4, 4500, 40000, 0), 4500, 4500, 7);
	SmmDCSplitState st = ps(raw, "20261221:1:1");
	ck(st.ok && st.phase == "labyrinth" && st.turns == 4 && st.k == 2 && near(st.outside, 6000) && near(st.x5, 4500) && st.spentAtSolve == 7 && !ps(raw, "20261222:1:1").ok, "rt");
	float [int] frac = {0: 9000.4, 1: 6000.8};
	SmmDCSplit fracS = ts(frac, 2, 4500, 0, 0);
	SmmDCSplitState fracSt = ps(fs("20261221:1:1", "labyrinth", fracS, 0, 0, 0), "20261221:1:1");
	float fracFl = flF(true, fracSt.ok, fracSt.outside, "");
	ck(fracS.k == 2 && fracSt.ok && 6000.8 >= fracFl && ceil(fracFl) <= 6000.8, "frac");
	ck(!ps("20261221:1:1|labyrinth|4|9|1|1|1|1|1|1|1", "20261221:1:1").ok && !ps("garbage", "20261221:1:1").ok && !ps("", "20261221:1:1").ok, "bad");
	ck(hcF(0, 10) == 0 && hcF(10, 10) == 0 && near(hcF(20, 10) * 100, 10) && near(hcF(100, 10) * 100, 30) && near(hcF(5, 0) * 100, 30), "hc");
	SmmDCSGemShop [int] shop = smmDCSParseGemShopFrom("");
	ngs(shop, 7, 100, 0, 10); ck(smmDCSOwnSalesFrom(shop, 7) == 0 && shop[7].sales == -1, "sh1");
	ngs(shop, 7, 100, 10, 12); ck(shop[7].shopAfter == 12 && shop[7].sales == -1, "sh2");
	ngs(shop, 7, 101, 5, 15); ck(smmDCSOwnSalesFrom(shop, 7) == 7, "sh3");
	ngs(shop, 7, 103, 9, 9); ck(smmDCSOwnSalesFrom(shop, 7) == 3, "sh4");
	ngs(shop, 8, 103, 0, 0); ngs(shop, 8, 104, 0, 0); ck(shop[8].sales == -1, "sh5");
	SmmDCSGemShop [int] shopBack = smmDCSParseGemShopFrom(smmDCSFormatGemShop(shop) + ";junk;1:2:x:4");
	ck(count(shopBack) == 2 && shopBack[7].sales == 3 && shopBack[7].day == 103 && shopBack[8].sales == -1 && near(hcF(40, smmDCSOwnSalesFrom(shopBack, 99)) * 100, 30), "shRT");
	ck(near(smmDCSGemAskFrom(2500, 2221, 2400, 0), 2221) && near(smmDCSGemAskFrom(0, 2221, 0, 0.10), 1998.9) && smmDCSGemAskFrom(0, 0, 0, 0) == 0, "ask");
	ck(smmDCSGemShadowPriceFrom(1500, 41, 2221) == 2221 && smmDCSGemShadowPriceFrom(1500, 0, 2221) == 1500, "shP");
	ck(near(smmDCSGemBatchValueFrom(700, 41, 2221, 1500), 41 * 2221 + 659 * 1500.0) && near(smmDCSGemBatchValueFrom(4, 0, 2221, 1500), 6000) && near(smmDCSGemBatchValueFrom(4, 10, 1000, 1500), 6000), "bGV");
	string [int] veinElems = {0: "sleaze", 1: "physical", 2: "physical", 3: "", 4: "stench"};
	float [string] ask = {"sleaze": 375, "physical": 2221, "stench": 1300};
	int [string] need = {"physical": 6}; float [string] repl = {"physical": 2500};
	float [int] vv = smmDCSVeinValuesFrom(veinElems, ask, need, repl);
	ck(near(vv[0], 1500) && near(vv[1], 10000) && near(vv[2], 9442) && vv[3] < 0, "vv");
	string [int] vp = {0: "a", 1: "b", 2: "c", 3: "manual", 4: "e"};
	string [int] rvK = smmDCSRankVeinsFrom(vp, vv, 4500, true); string [int] rvD = smmDCSRankVeinsFrom(vp, vv, 4500, false);
	ck(count(rvK) == 4 && rvK[0] == "b" && rvK[1] == "c" && rvK[2] == "e" && rvK[3] == "manual" && count(rvD) == 3 && rvD[2] == "e", "rv");
	float [int] pv = {0: 900000, 1: 800000, 2: 12000}; boolean [int] pg = {0: true, 1: true, 2: false};
	float [int] rv = {0: 5000}; int [int] rcap = {0: 3};
	float [int] rAll = rk(pv, pg, vv, rv, rcap, 6, 100);
	ck(count(rAll) == 6 && rAll[0] == 900000 && rAll[1] == 12000 && count(rk(pv, pg, vv, rv, rcap, 100, 100)) == 9, "rk");
	float [int] mP = {0: 8000}; boolean [int] mG = {0: false}; float [int] mV = {0: 10000, 1: 9000}; float [int] mR; int [int] mC;
	float [int] mx = rk(mP, mG, mV, mR, mC, 2, 1); SmmDCSplit mxS = ts(mx, 2, 4500, 0, 0);
	ck(count(mx) == 2 && mx[0] == 10000 && mx[1] == 8000 && mxS.k == 2 && near(mxS.outside, 8000) && count(rk(mP, mG, mV, rv, rcap, 10, 0)) == 1, "npc");
	float [int] thV = {0: 9000}; float [int] thR = {0: 50000}; int [int] thC = {0: 3};
	ck(near(otF(thV, thR, thC, 1), 50000) && near(otF(thV, thR, thC, 4), 0) && otF(thV, thR, thC, 0) > 100000000.0, "ot");
	thV[1] = 60000; ck(near(otF(thV, thR, thC, 2), 50000), "ot2");
	float [int] ov = {0: 20000, 1: 9000, 2: 9000, 3: 9000, 4: 9000, 5: 9000, 6: -500};
	float [int] ovAt = smmDCSRankedAtLeastFrom(ov, smmDCSExplicitMinFrom("10000"));
	ck(count(ovAt) == 1 && near(ev(ovAt, 1, 4500, 0, 0, 5), 4500) && count(smmDCSRankedAtLeastFrom(ov, smmDCSExplicitMinFrom(""))) == 6 && smmDCSExplicitMinFrom("x") == 0, "em");
	SmmDCLPile [int] piles = {0: pl("10,10", "physical", 100, false, 0, 11), 1: pl("50,50", "physical", 70, true, 0, 700), 2: pl("20,20", "hot", 150, false, 0, 17)};
	float [string] pAsk = {"physical": 1500, "hot": 400}; int [string] pNeed = {"physical": 41}; float [string] pRepl = {"physical": 2221};
	SmmDCLPile [int] sh = smmDCLPilesAtShadowPriceFrom(piles, pAsk, pNeed, pRepl);
	ck(sh[0].giant && near(sh[0].value, 41 * 2221 + 659 * 1500.0) && near(sh[1].value, 16500) && near(sh[2].value, 6800), "sh");
	ck(near(smmDCLVaporNext5From(true, true, 4500, 99999), 22500) && near(smmDCLVaporNext5From(false, true, 4500, 99999), 99999) && near(smmDCLVaporNext5From(true, false, 4500, 99999), 99999), "v5");
	ck(rpF("sleaze") == "sinful perfume" && rpF("stench") == "ultraconcentrated patchouli oil" && rpF("spooky") == "twice-burned ashes" && rpF("hot") == "ice cube from Hell" && rpF("cold") == "charred bunting" && rpF("physical") == ""
		&& !smmDCSPotionTestDueFrom(1, 1) && smmDCSPotionTestDueFrom(2, 0) && smmDCSPotionTestDueFrom(1, 2)
		&& pvF(3, 1, 40) == "confirmed" && pvF(3, 0, 51) == "negative" && pvF(3, 0, 50) == "inconclusive" && pvF(0, 0, 99) == "inconclusive"
		&& smmDCSShortNeedFrom(102) == 51 && smmDCSShortNeedFrom(40) == 20 && smmDCSShortNeedFrom(0) == 1
		&& smmDCSPotionAffordableFrom(30000, 60000, 100000) && !smmDCSPotionAffordableFrom(50000, 60000, 100000) && !smmDCSPotionAffordableFrom(0, 0, 100000), "potAll");
	SmmDCSUnknownSeen [string] seen;
	nuk(seen, "5,6", "hot", "2026-12-20", 80); nuk(seen, "5,6", "hot", "2026-12-20", 80); ck(seen["5,6"].days == 1, "u1");
	nuk(seen, "5,6", "hot", "2026-12-21", 82); ck(seen["5,6"].days == 2 && seen["5,6"].yield == 82, "u2");
	seen["5,6"].status = "short:41"; nuk(seen, "7,8", "cold", "2026-12-21", 60);
	SmmDCSUnknownSeen [string] back = smmDCSParseUnknownSeenFrom(smmDCSFormatUnknownSeen(seen));
	ck(count(back) == 2 && back["5,6"].status == "short:41" && ssn(back["5,6"].status) == 41 && back["7,8"].element == "cold", "uRT");
	nuk(seen, "9,9", "cold", "2026-12-19", 60); smmDCSPruneUnknownSeenFrom(seen, "2026-12-21", 2); ck(count(seen) == 2 && !(seen contains "9,9"), "pr1");
	SmmDCSUnknownSeen [string] many = {"a": new SmmDCSUnknownSeen("cold", 3, "2026-12-10", 0, ""), "b": new SmmDCSUnknownSeen("cold", 2, "2026-12-15", 0, "neg"), "c": new SmmDCSUnknownSeen("cold", 2, "2026-12-21", 0, "")};
	smmDCSPruneUnknownSeenFrom(many, "2026-12-21", 2); ck(count(many) == 2 && !(many contains "a") && (many contains "c"), "pr2");
	ck(dse(10001, 10, 1000, 29997, 35, 12) == "10001:10000:3:12" && dse(10001, 10, 3500, 29997, 35, 0) == ""
		&& dse(10001, 10, 1000, 29997, 9, 0) == "" && dse(10001, 10, 1000, 0, 10, -3) == "10001:10000:1:0"
		&& dse(10001, 10, 0, 29997, 50, 0) == "" && dse(10001, 5, 1000, 29997, 35, 0) == "", "se");
	ck(smmDCSGemsForMarketFrom(25, true, true, 10) == 15 && smmDCSGemsForMarketFrom(8, true, true, 10) == 0 && smmDCSGemsForMarketFrom(25, true, false, 10) == 25 && smmDCSGemsForMarketFrom(25, false, true, 10) == 25, "vr");
	float [int] tRk = {0: 50000, 1: 9000.4, 2: 9000};
	ck(smmDCSTiesFrom(tRk, 2, 9000.4) == 1 && smmDCSTiesFrom(tRk, 3, 9000) == 2, "tf");
	SmmDCSplit tieS = ts(tRk, 2, 4500, 0, 0);
	ck(ps(smmDCSFormatSplit("e", "labyrinth", tieS, 0, 0, 0, 1), "e").ties == 1 && ps(fs("e", "labyrinth", tieS, 0, 0, 0), "e").ties == -1, "t1");
	float [int] tV = {0: 9000, 1: 9000}; float [int] tR = {0: 50000}; int [int] tC = {0: 1};
	float tThr = otF(tV, tR, tC, 2);
	ck(near(tThr, 9000) && smmDCSVeinSlotsFrom(tV, tR, tC, 2, tThr) == 1 && smmDCSVeinSlotsFrom(tV, tR, tC, 5, otF(tV, tR, tC, 5)) == 1000000, "vs");
	ck(smmDCSGarboDoneFrom(13, 13) && smmDCSGarboDoneFrom(12, 13) && !smmDCSGarboDoneFrom(14, 13), "gd");
	SmmDCSUnknownSeen [string] ss; smmDCSNoteShortFrom(ss, "3,4", "hot", "20261221", 40, 30);
	ck((ss contains "3,4") && ss["3,4"].status == "short:30" && ssn(ss["3,4"].status) == 30, "ns1");
	smmDCSNoteShortFrom(ss, "3,4", "hot", "20261221", 40, 0); ck(!(ss contains "3,4"), "ns0");
	ck(smmDCSTiesUsedFrom("e|labyrinth|7|2", "e|labyrinth|7") == 2 && smmDCSTiesUsedFrom("e|final|9|2", "e|labyrinth|7") == 0 && smmDCSTiesUsedFrom("", "e|labyrinth|7") == 0, "tu");
	int [int] pr1 = smmDCSPotionProgressFrom("started:2:1:47"); int [int] pr0 = smmDCSPotionProgressFrom("started");
	ck(pr1[0] == 2 && pr1[1] == 1 && pr1[2] == 47 && pr0[0] == 0 && pr0[1] == 0 && pr0[2] == 0, "pp");
	float qh = smmDCSGemHaircutFrom(10, 6, 0.10, 0.30);
	float [string] hc = {"hot": 0.3, "cold": 0.0, "sleaze": 0.125, "spooky": qh};
	string hcRaw = smmDCSFormatHaircutsFrom("e:1:1|labyrinth|4", hc);
	float [string] hcB = smmDCSParseHaircutsFrom(hcRaw, "e:1:1|labyrinth|4");
	ck(count(hcB) == 4 && nearRate(hcB["hot"], 0.3) && nearRate(hcB["cold"], 0.0) && nearRate(hcB["sleaze"], 0.125)
		&& hcB["spooky"] == qh && smmDCSGemAskFrom(1500, 1500, 1500, qh) == smmDCSGemAskFrom(1500, 1500, 1500, hcB["spooky"]) && count(smmDCSParseHaircutsFrom(hcRaw, "e:1:1|final|9")) == 0, "hcRT");
	float [int] pC = {0: 10000, 1: 9500}; float [int] pO = {0: 50000}; float [int] pT = {0: 9000, 1: 9000}; float [int] pNoO;
	ck(pac(pC, pO, 3, 1, 9000, 1, 0) == 0 && pac(pC, pO, 3, 2, 9000, 1, 0) == 1 && pac(pT, pNoO, 3, 5, 9000, 1, 1) == 0 && pac(pT, pNoO, 3, 5, 9000, 1, 0) == 1, "ad");
	ck(psf(1, 1, 2, 0) && psf(1, 0, 0, 0) && !psf(1, 0, 2, 0) && !psf(0, 0, 2, 0), "sf");
	SmmDCSUnknownSeen [string] bS; smmDCSNoteShortFrom(bS, "4,5", "hot", "20261221", 80, 50, 40, 45);
	ck(ssn(bS["4,5"].status) == 50 && smmDCSSeenShortHasBaseFrom(bS["4,5"].status) && smmDCSSeenShortHaveFrom(bS["4,5"].status) == 40 && smmDCSSeenShortCapFrom(bS["4,5"].status) == 45, "sb");
	ck(smmDCLShortRestoreReasonFrom("hot", bS["4,5"].status, 51, 45) == "" && srr("hot", bS["4,5"].status, 40, 55) == "" && srr("hot", bS["4,5"].status, 40, 45) == "res;hot;50;40;45" && srr("hot", "short:50", 51, 51) == "", "sr");
	SmmDCLMapRow [string] lcR = {"1,1": new SmmDCLMapRow(1, 1, 1, 10, "hot", "", "", "trial", "Pile of Hot Gems", false, false, false),
		"1,2": new SmmDCLMapRow(2, 1, 2, 10, "cold", "", "", "trial", "Pile of Cold Gems", false, false, false),
		"1,3": new SmmDCLMapRow(3, 1, 3, 10, "hot", "", "", "trial", "Pile of Hot Gems", true, false, false)};
	ck(smmDCLRowMatchesPile(lcR, "1,1", "hot") && !smmDCLRowMatchesPile(lcR, "1,2", "hot") && !smmDCLRowMatchesPile(lcR, "1,3", "hot") && !smmDCLRowMatchesPile(lcR, "9,9", "hot"), "rmp");
	string trR = pta(pta(pta("", "e:1:1", "cold", "3,4", 51, "unknown"), "e:1:1", "cold", "5,6", 51, "collected"), "e:1:1", "hot", "7,8", 40, "resistance_short");
	SmmDCSPotionTry [string] ptM = ptf(trR, "e:1:1", "cold"); int [int] trP = smmDCSPotionProgressFromTried(ptM);
	ck(count(ptM) == 2 && ptM["3,4"].have == 51 && ptM["3,4"].outcome == "unknown" && ptM["5,6"].outcome == "collected" && trP[0] == 2 && trP[1] == 1 && trP[2] == 51, "pt");
	string [int] zpV = {0: "hot"}; float [string] zpA = {"hot": 0.0}; int [string] zpN; float [string] zpR;
	float [int] zpVals = smmDCSVeinValuesFrom(zpV, zpA, zpN, zpR); float [int] zpP; boolean [int] zpG; float [int] zpRm; int [int] zpC;
	ck(zpVals[0] < 0 && count(rk(zpP, zpG, zpVals, zpRm, zpC, 5, 5)) == 0 && ts(rk(zpP, zpG, zpVals, zpRm, zpC, 5, 5), 4, 4500, 40000, 120000).k == 0, "unpV");
	SmmDCLPile [int] noP; string [int] noV; float [string] noA; float [string] noR;
	int [string] nH4 = {"hot": 4}; int [string] h5 = {"hall": 5};
	SmmDCLRoomCand [int] rC1 = {0: rc("hall", "cold", 6000, 1, 500, 500), 1: rc("hall", "hot", 5000, 1, 1000, 3000)};
	runJM(noP, noV, noA, nH4, noR, rC1, h5, -1, 0, true);
	ck(count(gRV) == 2 && near(gRV[0], 7000) && gRC[0] == 4 && near(gRV[1], 6000) && gRC[1] == 1, "jm1");
	SmmDCLRoomCand [int] rC2 = {0: rc("hall", "hot", 4000, 0.49, 1000, 5000)}; int [string] h10 = {"hall": 10}; int [string] nH3 = {"hot": 3};
	runJM(noP, noV, noA, nH3, noR, rC2, h10, -1, 0, true);
	ck(count(gRV) == 3 && gRC[0] == 6 && near(gRV[0], 5960) && gRC[1] == 1 && near(gRV[1], 4000 + (3 - 6 * 0.49) * 4000) && gRC[2] == 3 && near(gRV[2], 4000), "jm2");
	string [int] jV = {0: "hot"}; float [string] jA = {"hot": 700}; float [string] jR = {"hot": 1000}; int [string] h1 = {"hall": 1};
	SmmDCLRoomCand [int] jRm = {0: rc("hall", "hot", 4500, 0.49, 700, 1000)};
	runJM(noP, jV, jA, nH4, jR, jRm, h1, -1, 0, true);
	ck(count(gRV) == 1 && near(gRV[0], 4647) && count(gVV) == 1 && near(gVV[0], 2800 + 3.51 * 300) && ts(rk(gPV, gPG, gVV, gRV, gRC, 2, 2), 1, 4600, 0, 0).k == 1, "jm3");
	SmmDCLPile [int] ocP = {0: pl("3,3", "hot", 5, false, 0, 4)};
	runJM(ocP, jV, jA, nH4, jR, jRm, h1, 0, 0, true);
	ck(count(gPV) == 1 && near(gPV[0], 4000) && count(gRV) == 0 && gVV[0] < 0 && ts(rk(gPV, gPG, gVV, gRV, gRC, 2, 0), 1, 3900, 0, 0).k == 1, "jm4");
	float [string] rtR = {"hot": 1150}; SmmDCLRoomCand [int] rtRm = {0: rc("hall", "hot", 4500, 0.49, 700, 1150)};
	runJM(noP, jV, jA, nH4, rtR, rtRm, h1, 1, 0, true);
	ck(count(gRV) == 1 && near(gRV[0], 4720.5) && gVV[0] < 0, "jm5");
	float [string] sA = {"hot": 1000}; int [string] sN = {"hot": 1}; float [string] sR = {"hot": 2000};
	SmmDCLRoomCand [int] sRm = {0: rc("hall", "hot", 4600, 0.49, 1000, 2000), 1: rc("hall", "cold", 4950, 0, 0, 0)};
	runJM(noP, jV, sA, sN, sR, sRm, h1, 2, 4700, true);
	float sV0 = gVV[0]; int sRCn = count(gRV); float sR0 = gRV[0]; float [int] sSw = rk(gPV, gPG, gVV, gRV, gRC, 6, 2);
	runJM(noP, jV, sA, sN, sR, sRm, h1, 2, 4700, false);
	float [int] sNo = rk(gPV, gPG, gVV, gRV, gRC, 6, 2);
	SmmDCSplit sp2 = smmDCSBestSplitPairFrom(sNo, sSw, 2, 4700, 0, 0); SmmDCSplit sp1 = smmDCSBestSplitPairFrom(sNo, sSw, 1, 4700, 350, 0);
	ck(near(sV0, 5000) && sRCn == 1 && near(sR0, 4950) && sp2.k == 2 && near(sp2.objective, 9950) && sp1.k == 1 && near(sp1.objective, 5090), "jm6");
	sRm[2] = rc("vault", "cold", 4990, 0, 0, 0); int [string] hv1 = {"hall": 1, "vault": 1};
	runJM(noP, jV, sA, sN, sR, sRm, hv1, 2, 4700, true); float [int] s2R = rk(gPV, gPG, gVV, gRV, gRC, 6, 2);
	runJM(noP, jV, sA, sN, sR, sRm, hv1, 2, 4700, false);
	SmmDCSplit s2B = smmDCSBestSplitPairFrom(rk(gPV, gPG, gVV, gRV, gRC, 6, 2), s2R, 2, 4700, 0, 0);
	ck(s2B.k == 2 && near(s2B.objective, 10080) && near(gRV[0], 5090) && near(gRV[1], 4990), "jm7");
	SmmDCLRoomCand [int] msR = {0: rc("hall", "hot", 4600, 0.49, 1000, 2000), 1: rc("hall", "cold", 4950, 0, 0, 0), 2: rc("vault", "hot", 4500, 0.49, 1000, 2000)};
	int [string] msRem = {"hall": 2, "vault": 1};
	runJM(noP, noV, sA, sN, sR, msR, msRem, 3, 4700, true);
	SmmDCSplit msS = ts(rk(gPV, gPG, gVV, gRV, gRC, 3, 3), 3, 4700, 0, 0);
	ck(msS.k == 3 && near(msS.objective, 15030), "jmMultiSwap");
	SmmDCLPile [int] unpP = {0: pl("7,7", "hot", 5, false, 0, 10)}; SmmDCLRoomCand [int] noRC; int [string] noPR;
	runJM(unpP, noV, zpA, zpN, zpR, noRC, noPR, -1, 0, true);
	ck(smmDCLPilesAtShadowPriceFrom(unpP, zpA, zpN, zpR)[0].value < 0 && count(gPV) == 0 && ts(smmDCSRankedAtLeastFrom(rk(gPV, gPG, gVV, gRV, gRC, 5, 5), 0), 1, 4500, 40000, 120000).k == 0, "unpP");
	float [int] pt3 = {0: 9000, 1: 8000, 2: 7000}; int ptA1 = pac(pt3, pNoO, 3, 1, 5000, -1, 0);
	ck(ptA1 == 1 && !psf(1, 0, 2, 0) && psf(1, 1, 2, 0), "pt1");
	SmmDCLPile [int] jpIn = {0: pl("1,1", "hot", 5, false, 0, 4), 1: pl("2,2", "cold", 5, false, 0, 9)};
	float [string] jpA = {"hot": 700, "cold": 500};
	SmmDCLPile [int] jpOut = smmDCLJointPilesFrom(jpIn, noV, jpA, nH4, rtR, rtRm, h1, true, 1, true);
	ck(count(jpOut) == 2 && jpOut[0].pos == "2,2" && near(jpOut[0].value, 4500) && jpOut[1].pos == "1,1" && near(jpOut[1].value, 4379.5), "jp");
	SmmDCLPile [int] jpPot = {0: pl("p,1", "hot", 5, false, 0, 20), 1: pl("o,1", "hot", 5, false, 0, 15)}; int [string] nH10 = {"hot": 10};
	SmmDCLPile [int] jpPO = smmDCLJointPilesFrom(jpPot, noV, sA, nH10, sR, noRC, noPR, true, -1, true);
	ck(count(jpPO) == 2 && jpPO[0].pos == "p,1" && near(jpPO[0].value, 30000) && jpPO[1].pos == "o,1" && near(jpPO[1].value, 15000), "jpPot");
	float [int] pf0 = {0: 20000, 1: 6000}; float [int] pf1 = {0: 6000};
	ck(near(ts(pf0, 1, 4500, 0, 0).outside, 20000) && ts(pf1, rtF(1, 0, 0), 4500, 0, 0).k == 1 && near(ts(pf1, rtF(1, 0, 0), 4500, 0, 0).outside, 6000), "potFailOrd");
	float [int] mpP = {0: 20000}; boolean [int] mpG = {0: false}; float [int] mpV = {0: 5000, 1: 5000, 2: 5000, 3: 5000, 4: 5000};
	float [int] mpRk = rk(mpP, mpG, mpV, mR, mC, 5, 5);
	SmmDCSplit mpS = ts(mpRk, rt4(0, 0, 0, 5), 4500, 0, 0);
	ck(mpS.k == 5 && near(mpS.objective, 40000) && near(mpS.outside, 5000) && near(mpRk[0], 20000), "mixVap");
	ck(!ppe(0, 5175) && !ppe(4000, 5175) && ppe(5175, 5175), "potLegFl");
	string [int] pEl = {0: "hot", 1: "cold"}; float [string] pGn = {"hot": 15000, "cold": 80000}; int [string] pCs = {"hot": 60000, "cold": 60000};
	string [int] pOrd1 = smmDCSPotionOrderFrom(pEl, pGn, pCs, 100000); string [int] pOrd2 = smmDCSPotionOrderFrom(pEl, pGn, pCs, 120000);
	ck(count(pOrd1) == 1 && pOrd1[0] == "cold" && count(pOrd2) == 2 && pOrd2[0] == "cold" && pOrd2[1] == "hot", "potCap");
	float [int] pg2 = {0: 20, 1: 20};
	float hGain = smmDCSPotionElemGainFrom(pg2, 3, true, 500, 10, 2000, 0);
	float [string] pGn2 = {"hot": hGain, "cold": 40000};
	ck(near(hGain, 35000) && smmDCSPotionOrderFrom(pEl, pGn2, pCs, 100000)[0] == "cold", "potNeedDec");
	float [int] vpP = {0: 6000, 1: 6000, 2: 6000, 3: 6000, 4: 6000}; SmmDCSplit vpExp = ts(vpP, rt4(1, 0, 1, 5), 4500, 0, 0);
	float [int] rmDrop = {0: 5150, 1: 5150}; SmmDCSplit rmRef = ts(rmDrop, rtF(3, 0, 1), 4500, 0, 0);
	float [int] rvSw = {0: 5500, 1: 5000}; SmmDCSplit rvS = ts(rvSw, rtF(2, 0, 1), 4500, 0, 0);
	ck(vpExp.k == 5 && near(vpExp.outside, 6000) && rmRef.k == 2 && near(rmRef.outside, 5150) && rvS.k == 1 && near(rvS.outside, 5500), "vapRmVein");
	SmmDCLPile [int] potRmP = {0: pl("5,6", "hot", 5, false, 0, 4)}; SmmDCLRoomCand [int] potRmC = {0: rc("hall", "hot", 7000, 2, 1000, 3000)};
	int [string] nH2 = {"hot": 2}; float [string] r3k = {"hot": 3000};
	runJM(potRmP, noV, sA, nH2, r3k, potRmC, h1, 2, 4500, true);
	ck(near(gRV[0], 11000) && near(gBI[0], 4000) && !ppe(gBI[0], 5000), "potJointRm");
	float [int] ffP = {0: 4000, 1: 4000, 2: 4000, 3: 4000, 4: 4000}; float ffPost = ev(ffP, 0, 4500, 0, 0, 5); ffP[5] = 11000;
	ck(smmDCSRefreshNeededFrom(0, 0, 0, true) && !smmDCSRefreshNeededFrom(0, 0, 0, false) && ffPost < ev(ffP, 0, 4500, 0, 0, 5), "ffX5");
	float [int] uT = {0: 5000, 1: 20000, 2: 5000};
	ck(smmDCSTiesFrom(uT, 2, 5000) == 1 && count(ptf(trR, "e:2:1", "cold")) == 0 && count(ptf(pta(trR, "e:2:1", "cold", "1,1", 51, "x"), "e:2:1", "cold")) == 1, "ut");
	SmmDCSUnknownSeen [string] reS; nuk(reS, "9,9", "cold", "20261220", 40); reS["9,9"].status = "neg"; nuk(reS, "9,9", "hot", "20261221", 40);
	ck(reS["9,9"].element == "hot" && reS["9,9"].days == 1 && reS["9,9"].status == "", "reS");
	ck(smmDCSwitchOnFrom("true") && !smmDCSwitchOnFrom("") && !smmDCSwitchOnFrom("True") && !smmDCSwitchOnFrom("false"), "sw");
	smmDTestMode = true; clear(smmDTestProps);
	ck(!smmDCLSplitOn() && !dsw(kSmmDCSwitchDietGems) && !dsw(kSmmDCSwitchResistBoost) && !dsw(kSmmDCSwitchStorePricing) && !dsw(kSmmDCSwitchArbitrage) && !smmDCHoldVaporRubies(), "sw0");
	spP("crimboStopValue", ""); ck(smmDCLFloorNow() == max(5175, smmDCEffectiveTurnValue()), "flSw0");
	spP(kSmmDCSwitchTurnSplit, "true");
	smmDTestProps[kSmmDCLSplitKey] = fs(smmDEpoch(), "labyrinth", ts(v4, 4, 4500, 40000, 0), 4500, 4500, 0);
	ck(smmDCLSplitOn() && smmDCLSplitStateNow().ok && near(smmDCLFloorNow(), 6000) && near(smmDCLDietFloorNow(), smmDCEffectiveTurnValue().to_float()), "flLive");
	spP(kSmmDCSwitchStorePricing, "true"); spP("crimboVapor", "true"); ck(smmDCHoldVaporRubies(), "vr1");
	spP(kSmmDCSwitchTurnSplit, "false");
	spP(kSmmDCSwitchResistBoost, "true"); smmDCLMapLoaded = true; clear(smmDCLMapCache);
	smmDCLMapCache["5,6"] = new SmmDCLMapRow(1, 5, 6, 10, "hot", "", "", "trial", "Pile of Hot Gems", false, false, false);
	smmDCLGemValues["hot"] = 2000.0; smmDCLTestPotionItem = to_item(2595);
	smmDCLMarkUnknown("5,6", 0, 1); smmDCLNoteUnknownSeen("5,6", "hot", 10); smmDCLPileTurnsCache = -1;
	SmmDCLPile [int] potB = smmDCLExecutablePiles(); SmmDCLPile [int] potW = smmDCLWithPotionDuePilesNow(potB, true);
	ck(count(potB) == 0 && count(potW) == 1 && potW[0].pos == "5,6" && smmDCLMapTargetCount() >= 1, "potRetain");
	smmDCLTestPotionItem = $item[none]; clear(smmDCLGemValues); clear(smmDCLMapCache); smmDCLMapLoaded = false; smmDCLPileTurnsCache = -1;
	clear(smmDTestProps); smmDTestMode = false;
	if (failures == 0) print("PASS smmDailyCrimboSplitTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboSplitTest: " + failures + " of " + checks);
}
