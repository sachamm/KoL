// Unit tests for scripts/smmPickaxeLedger.ash and the shared shop-log helpers
// in scripts/smmDailyIncome.ash (Crimbo v6 PR 4a, issue #708).
// Pure offline tests: zero network requests, zero preference writes.

import <smmPickaxeLedger.ash>
import <smmDailyIncome.ash>

int checks;
int failures;
void check(boolean ok, string why) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL: " + why);
	}
}

string pgJson(string [int] entries) {
	buffer out;
	out.append("{\"history\":[");
	foreach i, e in entries {
		if (i > 0) out.append(",");
		out.append(e);
	}
	out.append("]}");
	return out.to_string();
}

string pgDay(string date, int vol, string price) {
	return "{\"date\":\"" + date + "T00:00:00.000Z\",\"volume\":" + vol + ",\"price\":{\"__decimal__\":\"" + price + "\"}}";
}

string demonicRow(int rowId, string outName, string gemName, string gemDescId, string cost, string extraAttrs, string extraCells) {
	return "<tr rel=\"12415\"><td valign=center></td>"
		+ "<td><img src=\"itemimages/pickaxe.gif\" onClick='javascript:descitem(777001)'></td>"
		+ "<td valign=center><a onClick='javascript:descitem(777001)'><b>" + outName + "</b>&nbsp;&nbsp;</a></td>"
		+ "<td><img src=\"itemimages/gem.gif\" onClick='javascript:descitem(" + gemDescId + ")' alt=\"" + gemName + "\" title=\"" + gemName + "\"></td>"
		+ "<td><b>" + cost + "</b>&nbsp;&nbsp;</td>"
		+ extraCells
		+ "<td valign=center><input class=\"button\" type=button " + extraAttrs
		+ " rel='shop.php?whichshop=crimbo26&action=buyitem&quantity=1&whichrow=" + rowId + "&pwd=0123456789abcdef' value='Buy'></td></tr>";
}

SmmPXGemEligInput baseElig() {
	SmmPXGemEligInput inp;
	inp.shopWhy = "";
	inp.ladderMode = "act";
	inp.gemMode = "act";
	inp.reportPreview = false;
	inp.externalBuyFence = false;
	inp.dryRun = false;
	inp.pending = "";
	inp.stopWhy = "";
	inp.lotsValid = true;
	inp.madeValid = true;
	inp.eventEnded = false;
	inp.validEventEnd = true;
	inp.daysLeft = 10;
	inp.closeOn = false;
	inp.closingNotice = false;
	inp.carried = 0;
	inp.shopRefreshed = true;
	inp.rowVerified = true;
	inp.marketOk = true;
	inp.effectiveDailyCap = 2;
	inp.madeTotal = 0;
	inp.currentUnsold = 3;
	inp.maxStock = 10;
	return inp;
}

void main() {
	// -------------------------------------------------------------------------
	// 1. Mode & listing gate (SmmPXGemGate)
	SmmPXGemGate g = smmPXGemGateFrom("off", "off", "");
	check(!g.canCraft && !g.listManaged && !g.ownsListing && !g.reconcileOnly, "gate off/off/empty");
	g = smmPXGemGateFrom("off", "act", "20261227:1000000");
	check(!g.canCraft && !g.listManaged && g.ownsListing && g.reconcileOnly, "gate off/act/lots: cannot craft, reconcileOnly");
	g = smmPXGemGateFrom("report", "act", "");
	check(!g.canCraft && !g.listManaged && g.ownsListing && !g.reconcileOnly, "gate report/act/empty: cannot craft when ladder is report");
	g = smmPXGemGateFrom("act", "report", "");
	check(!g.canCraft && g.listManaged && g.ownsListing && !g.reconcileOnly, "gate act/report: listManaged, cannot craft");
	g = smmPXGemGateFrom("act", "act", "");
	check(g.canCraft && g.listManaged && g.ownsListing && !g.reconcileOnly, "gate act/act: canCraft and listManaged");

	// -------------------------------------------------------------------------
	// 2. Lot parsing, formatting, backward compatibility & strict validation
	SmmPXLot [int] fieldBuilt;
	SmmPXLot rawLot;
	rawLot.day = 20261228;
	rawLot.cost = 900000;
	fieldBuilt[0] = rawLot;
	check(smmPXFormatLots(fieldBuilt) == "20261228:900000", "field-built lot with empty origin/loc formats as legacy day:cost");

	string mixedLotsText = "20261227:1500000|20261228:900000:p:h|20261228:990000:p:l|20261228:1080000:p:i|0:1000000:a:l|20261228:0:g:h:amethyst:660000|20261228:0:g:l:emerald:849000";
	check(smmPXLotsValidFrom(mixedLotsText), "valid mixed legacy+tagged+gem lots pass smmPXLotsValidFrom");
	check(smmPXLotsValidFrom(""), "empty lots string is valid");
	SmmPXLot [int] parsed = smmPXParseLots(mixedLotsText);
	check(count(parsed) == 7 && smmPXFormatLots(parsed) == mixedLotsText, "mixed lots round-trip identically: " + smmPXFormatLots(parsed));
	check(parsed[0].origin == "p" && parsed[0].loc == "" && parsed[5].origin == "g" && parsed[5].loc == "h" && parsed[5].elem == "amethyst" && parsed[5].forgone == 660000, "parsed lot fields accurate");

	string [string] badLots = {
		"gem nonzero cost": "20261228:100:g:h:amethyst:660000",
		"gem unknown elem": "20261228:0:g:h:diamond:660000",
		"gem day 0": "0:0:g:h:amethyst:660000",
		"gem loc i": "20261228:0:g:i:amethyst:660000",
		"paid day 0": "0:900000:p:h",
		"assumed day nonzero": "20261228:1000000:a:l",
		"unknown origin": "20261228:900000:x:h",
		"unknown loc": "20261228:900000:p:z",
		"trailing pipe": "20261228:900000|",
		"double pipe": "20261228:900000||20261228:990000",
		"garbage token": "20261228:900000|bad"
	};
	foreach why, txt in badLots
		check(!smmPXLotsValidFrom(txt), "smmPXLotsValidFrom rejects " + why);

	// -------------------------------------------------------------------------
	// 3. R4-B2 / A4-N2: pre-import legacy loc=="" partitioning + fresh import
	int [int] oneImport = {0: 900000};
	SmmPXBook b = smmPXReconcile(smmPXParseLots("20261227:1500000"), 0, 2, 1, oneImport, 20261228);
	check(b.held == 2 && b.gone == 0 && b.imported == 1 && count(b.lots) == 2 && b.lots[0].loc == "" && b.lots[1].loc == "i",
		"R4-B2 mixed legacy-held + fresh import keeps held=2, gone=0: held=" + b.held + " gone=" + b.gone);

	// Mixed legacy-listed + legacy-held + explicit "h" + fresh import
	b = smmPXReconcile(smmPXParseLots("20261226:1000000|20261227:1100000|20261228:0:g:h:amethyst:660000"), 1, 3, 2, oneImport, 20261228);
	check(b.held == 3 && b.gone == 0 && b.imported == 1 && count(b.lots) == 4,
		"legacy-listed (1) + legacy-held (1) + explicit h (1) + import (1) -> held=3, gone=0");

	// -------------------------------------------------------------------------
	// 4. A5-N1: held-first promotion (inShop=1, have=1 with spare dropped pickaxe)
	b = smmPXReconcile(smmPXParseLots("20261228:900000:p:h"), 1, 1, 1, smmPXParseCosts(""), 20261228);
	check(b.assumed == 0 && b.held == 0 && b.gone == 0 && count(b.lots) == 1 && b.lots[0].loc == "l" && !b.uncertain,
		"A5-N1 (inShop=1, have=1) promotes held lot before adding any assumed lot");

	// Manual partial promotion from mixed-origin held pool sets uncertain=true; full promotion does not
	b = smmPXReconcile(smmPXParseLots("20261228:900000:p:h|20261228:0:g:h:amethyst:660000"), 1, 1, 2, smmPXParseCosts(""), 20261228);
	check(b.assumed == 0 && b.held == 1 && b.uncertain && b.lots[0].loc == "l" && b.lots[1].loc == "h",
		"partial manual promotion from mixed-origin held pool sets uncertain=true");
	b = smmPXReconcile(smmPXParseLots("20261228:900000:p:h|20261228:0:g:h:amethyst:660000"), 2, 0, 2, smmPXParseCosts(""), 20261228);
	check(b.assumed == 0 && b.held == 0 && !b.uncertain && b.lots[0].loc == "l" && b.lots[1].loc == "l",
		"full manual promotion of all held lots has uncertain=false");

	// -------------------------------------------------------------------------
	// 5. Location-aware FIFO: older held paid lot NOT consumed when newer listed gem lot sells
	b = smmPXReconcile(smmPXParseLots("20261227:1500000:p:h|20261228:0:g:l:amethyst:660000"), 0, 1, 1, smmPXParseCosts(""), 20261228);
	check(b.gone == 1 && b.goneGem == 1 && b.gonePaid == 0 && b.goneCost == 0 && b.goneCarriedCost == 0 && b.goneGemForgone == 660000
		&& count(b.lots) == 1 && b.lots[0].origin == "p" && b.lots[0].loc == "h" && b.held == 1,
		"listed gem lot sells first while older held paid lot stays untouched");

	// -------------------------------------------------------------------------
	// 6. Held inventory loss (heldLost) distinct from shop sales (gone)
	b = smmPXReconcile(smmPXParseLots("20261227:1500000:p:h|20261228:900000:p:l"), 1, 0, 1, smmPXParseCosts(""), 20261228);
	check(b.gone == 0 && b.heldLost == 1 && b.heldLostCost == 1500000 && b.goneCarriedCost == 1500000 && b.held == 0 && count(b.lots) == 1,
		"held inventory loss increments heldLost/heldLostCost/goneCarriedCost without incrementing gone");

	// -------------------------------------------------------------------------
	// 7. Listed-only reconciliation during pending quarantine
	b = smmPXReconcileListedOnly(smmPXParseLots("20261227:1500000:p:l|20261228:900000:p:h|20261228:0:g:h:amethyst:660000"), 0, 2, 20261228);
	check(b.gone == 1 && b.gonePaid == 1 && b.goneCarriedCost == 1500000 && b.held == 2 && b.heldLost == 0 && b.assumed == 0 && count(b.lots) == 2,
		"smmPXReconcileListedOnly reconciles listed shop sale without touching held lots");

	// -------------------------------------------------------------------------
	// 8. E4-B3: authorization-preserving smmPXAuthorizedHeldCount & smmPXMarkListed
	SmmPXLot [int] legacyAndGem = smmPXParseLots("20261227:1500000|20261228:0:g:h:amethyst:660000");
	check(smmPXAuthorizedHeldCount(legacyAndGem, 2, 1) == 1, "E4-B3 unlisted=1 with 1 explicit h -> legacy lot NOT authorized (count=1)");
	SmmPXLot [int] marked = smmPXMarkListed(legacyAndGem, 1, 2, 1);
	check(marked[0].loc == "" && marked[1].loc == "l", "E4-B3 smmPXMarkListed marks ONLY the newer h gem lot, never the unauthorized legacy lot");
	// Repeat reconciliation after marking listed: legacy lot stays held & unauthorized
	b = smmPXReconcile(marked, 1, 1, 1, smmPXParseCosts(""), 20261228);
	check(b.held == 1 && b.gone == 0 && smmPXAuthorizedHeldCount(b.lots, b.held, 0) == 0, "E4-B3 unauthorized legacy lot stays unlisted=0 across reconciliation");

	// Legacy lot WITH unlisted=1 (total unlisted=2 alongside 1 explicit h) IS authorized
	check(smmPXAuthorizedHeldCount(legacyAndGem, 2, 2) == 2, "E4-B3 unlisted=2 with 1 explicit h + 1 legacy held -> both authorized");
	marked = smmPXMarkListed(legacyAndGem, 2, 2, 2);
	check(marked[0].loc == "l" && marked[1].loc == "l", "E4-B3 both authorized lots transition to loc=l");

	// Imported "i" lots are NEVER authorized or marked "l"
	SmmPXLot [int] withImport = smmPXParseLots("20261228:900000:p:i|20261228:0:g:h:amethyst:660000");
	check(smmPXAuthorizedHeldCount(withImport, 2, 5) == 1, "imported i lot excluded from smmPXAuthorizedHeldCount");
	marked = smmPXMarkListed(withImport, 2, 2, 5);
	check(marked[0].loc == "i" && marked[1].loc == "l", "smmPXMarkListed never transitions i lot to l");

	// -------------------------------------------------------------------------
	// 9. Verified paid float vs assumed exposure
	SmmPXLot [int] floatLots = smmPXParseLots("0:1000000:a:l|20261227:1500000:p:l|20261228:900000:p:h|20261227:0:g:l:amethyst:660000");
	check(smmPXPaidCostBefore(floatLots, 20261228) == 1500000, "smmPXPaidCostBefore counts only earlier-day paid lots");
	check(smmPXAssumedCostBefore(floatLots) == 1000000, "smmPXAssumedCostBefore isolates assumed day-0 exposure");

	// -------------------------------------------------------------------------
	// 10. Unified 9-field sold fold & smmPXField backward compatibility
	check(smmPXField("1:1900000:1:900000:0", 5) == 0 && smmPXField("1:1900000:1:900000:0", 8) == 0, "smmPXField defaults missing trailing fields to 0");
	SmmPXBook foldBook;
	foldBook.gone = 2;
	foldBook.goneCost = 1500000;
	foldBook.goneAssumed = 0;
	foldBook.goneGem = 1;
	foldBook.goneGemForgone = 660000;
	foldBook.heldLost = 1;
	foldBook.uncertain = false;
	string folded = smmPXSoldFoldFrom("1:1800000:1:900000:0", 2, 3600000, foldBook, true);
	check(folded == "3:5400000:3:2400000:0:1:660000:1:1", "9-field smmPXSoldFoldFrom folds sales, gem departures, heldLost and shopLogUncertain: " + folded);

	// -------------------------------------------------------------------------
	// 11. Shared shop-log helpers in smmDailyIncome.ash
	string [int] shopLog = {
		0: "3: 12/28/26 07:00:00 Buyer B bought 1 (Crimbonium pickaxe) for 1,900,000 Meat.",
		1: "2: 12/28/26 07:00:00 Buyer A bought 1 (Crimbonium pickaxe) for 1,900,000 Meat.",
		2: "1: 12/28/26 06:00:00 Buyer C bought 1 (Crimbonium pickaxe) for 1,850,000 Meat."
	};
	SmmPXShopSales sh = smmPXShopSalesFrom(shopLog, "");
	check(sh.read && sh.units == 0 && sh.lastUnit == 1900000 && smmPXShopSeenFrom(sh, "") == "261228070000:2", "initial shop log look sets watermark without counting prior sales");
	sh = smmPXShopSalesFrom(shopLog, "261228070000:1");
	check(sh.units == 1 && sh.meat == 1900000 && smmPXShopSeenFrom(sh, "261228070000:1") == "261228070000:2", "same-second newer sale counted once");
	string [int] emptyLog;
	sh = smmPXShopSalesFrom(emptyLog, "");
	check(!sh.read && smmPXShopSeenFrom(sh, "") == "", "empty/failed shop log leaves absent watermark unchanged");
	string [int] otherOnly = {0: "1: 12/28/26 06:00:00 Buyer D bought 5 (Hell ruby) for 5,000 Meat."};
	sh = smmPXShopSalesFrom(otherOnly, "");
	check(sh.read && sh.units == 0 && smmPXShopSeenFrom(sh, "") == "0:0", "non-pickaxe sales advance absent watermark to 0:0");

	// -------------------------------------------------------------------------
	// 12. Pending quarantine 12-field format, blocking predicate & K5-N1 rollover recovery
	string prevLots = "20261227:1500000:p:l|20261228:900000:p:h";
	string prevMade = "1|sapphire:0,emerald:0,ruby:0,hematite:0,amethyst:1";
	string pend = smmPXGemPendingFormat("20261228:1:1", 1798, "Hell amethyst", "amethyst", 660000, 1, 2500, 50000000, prevLots, 1, 1, prevMade);
	check(smmPXGemPendingGemFrom(pend) == "Hell amethyst", "smmPXGemPendingGemFrom extracts pending gem");
	check(smmPXGemPendingBlocksItem(pend, "Crimbonium pickaxe") && smmPXGemPendingBlocksItem(pend, "crimbonium pickaxe"), "pending blocks Crimbonium pickaxe");
	check(smmPXGemPendingBlocksItem(pend, "Hell amethyst") && smmPXGemPendingBlocksItem(pend, "hell amethyst"), "pending blocks pending gem");
	check(!smmPXGemPendingBlocksItem(pend, "Hell ruby") && !smmPXGemPendingBlocksItem("", "Crimbonium pickaxe"), "pending does not block unrelated gem or when empty");

	string postLots = prevLots + "|20261228:0:g:h:amethyst:660000";
	string postMade = "2|sapphire:0,emerald:0,ruby:0,hematite:0,amethyst:2";
	// Interruption after lots only
	SmmPXGemPendingReconcile pr = smmPXGemPendingReconcileFrom(pend, "20261228:1:1", postLots, 1, 1, prevMade, 2, 1500);
	check(pr.valid && pr.sameEpoch && pr.status == "partial-commit" && pr.lotsApplied && !pr.heldApplied && pr.targetHeld == 2 && pr.targetUnlisted == 2 && pr.updateMade && pr.targetMade == postMade,
		"reconcile detects partial-commit after lots write");
	// Interruption after all 4 prefs written (before pending clear)
	pr = smmPXGemPendingReconcileFrom(pend, "20261228:1:1", postLots, 2, 2, postMade, 2, 1500);
	check(pr.valid && pr.status == "committed" && pr.lotsApplied && pr.heldApplied && pr.unlistedApplied && pr.madeApplied,
		"reconcile detects fully committed craft before pending clear");
	// Craft succeeded before any pref write
	pr = smmPXGemPendingReconcileFrom(pend, "20261228:1:1", prevLots, 1, 1, prevMade, 2, 1500);
	check(pr.valid && pr.status == "craft-succeeded" && pr.targetLots == postLots && pr.targetMade == postMade,
		"reconcile detects craft-succeeded before pref writes");
	// Same-epoch confirmed no-op
	pr = smmPXGemPendingReconcileFrom(pend, "20261228:1:1", prevLots, 1, 1, prevMade, 1, 2500);
	check(pr.valid && pr.status == "no-op" && pr.targetLots == prevLots && pr.targetHeld == 1 && pr.targetMade == prevMade,
		"reconcile detects same-epoch no-op");
	// Same-epoch unexpected delta (+2 pickaxes)
	pr = smmPXGemPendingReconcileFrom(pend, "20261228:1:1", prevLots, 1, 1, prevMade, 3, 1500);
	check(pr.valid && pr.status == "unexpected-delta" && !pr.updateMade, "reconcile flags unexpected +2 pickaxe delta");
	// K5-N1: after rollover, NEVER restore yesterday's prevMade into today's counter!
	pr = smmPXGemPendingReconcileFrom(pend, "20261229:1:1", prevLots, 1, 1, "", 2, 1500);
	check(pr.valid && !pr.sameEpoch && pr.status == "rollover-unknown" && !pr.updateMade && pr.targetMade == "",
		"K5-N1 rollover recovery never restores yesterday's prevMadeEnc");
	pr = smmPXGemPendingReconcileFrom(pend, "20261229:1:1", postLots, 1, 1, "", 2, 1500);
	check(pr.valid && !pr.sameEpoch && pr.status == "partial-commit" && !pr.updateMade && pr.targetMade == "",
		"K5-N1 rollover partial-commit finishes lots/held/unlisted without overwriting today's made counter");
	// Pre-review P2: smmPXReconcileListedOnly removes a sold listed lot while pending;
	// recovery MUST NOT resurrect the sold listed lot in either craft-succeeded or committed paths!
	SmmPXBook listedClose = smmPXReconcileListedOnly(smmPXParseLots(prevLots), 0, 1, 20261228);
	string afterCloseLots = smmPXFormatLots(listedClose.lots);
	check(afterCloseLots == "20261228:900000:p:h" && listedClose.gone == 1, "listed-only close dropped sold 20261227 listed lot");
	pr = smmPXGemPendingReconcileFrom(pend, "20261228:1:1", afterCloseLots, 1, 1, prevMade, 2, 1500);
	check(pr.valid && pr.status == "craft-succeeded" && !pr.lotsApplied && pr.targetLots == "20261228:900000:p:h|20261228:0:g:h:amethyst:660000",
		"recovery after listed-only close appends gem lot to curLots without resurrecting sold lot: " + pr.targetLots);
	SmmPXBook listedCloseAfterWrite = smmPXReconcileListedOnly(smmPXParseLots(postLots), 0, 2, 20261228);
	string afterClosePostLots = smmPXFormatLots(listedCloseAfterWrite.lots);
	pr = smmPXGemPendingReconcileFrom(pend, "20261228:1:1", afterClosePostLots, 2, 2, postMade, 2, 1500);
	check(pr.valid && pr.status == "committed" && pr.lotsApplied && pr.targetLots == "20261228:900000:p:h|20261228:0:g:h:amethyst:660000",
		"committed recovery after listed-only close preserves curLots without resurrecting sold lot: " + pr.targetLots);
	// Same-day duplicate gem lot token in prevLots does not falsely mark lotsApplied
	string dupPrevLots = "20261228:0:g:h:amethyst:660000";
	string dupPend = smmPXGemPendingFormat("20261228:1:1", 1798, "Hell amethyst", "amethyst", 660000, 1, 2500, 50000000, dupPrevLots, 1, 1, prevMade);
	pr = smmPXGemPendingReconcileFrom(dupPend, "20261228:1:1", dupPrevLots, 1, 1, prevMade, 2, 1500);
	check(pr.valid && pr.status == "craft-succeeded" && !pr.lotsApplied && pr.targetLots == dupPrevLots + "|20261228:0:g:h:amethyst:660000",
		"duplicate same-day gem lot token requires count increase before marking lotsApplied");

	check(!smmPXGemPendingReconcileFrom("bad|record", "20261228:1:1", "", 0, 0, "", 0, 0).valid, "malformed pending fails validation");

	// -------------------------------------------------------------------------
	// 13. Canonical gem-made counter validator
	SmmPXGemMade gm = smmPXParseGemMadeFrom("");
	check(gm.valid && gm.total == 0 && gm.byElem["amethyst"] == 0, "empty made counter is valid zero");
	string inc1 = smmPXGemMadeIncrement("", "amethyst");
	check(inc1 == "1|sapphire:0,emerald:0,ruby:0,hematite:0,amethyst:1", "increment from empty produces canonical format: " + inc1);
	gm = smmPXParseGemMadeFrom(inc1);
	check(gm.valid && gm.total == 1 && gm.byElem["amethyst"] == 1, "canonical counter parses validly");
	check(!smmPXParseGemMadeFrom("2|sapphire:0,emerald:0,ruby:0,hematite:0,amethyst:1").valid, "mismatched total rejected");
	check(!smmPXParseGemMadeFrom("1|sapphire:0,emerald:0,ruby:0,hematite:0,diamond:1").valid, "unknown element rejected");
	check(!smmPXParseGemMadeFrom("garbage").valid, "garbage counter rejected");
	check(smmPXGemMadeIncrement("", "diamond") == "", "increment rejects unknown element");

	// -------------------------------------------------------------------------
	// 14. Pure completed-day date math, smmPXDayAvgFrom & smmPXTrendFrom
	check(smmPXPrevDay(20270101) == 20261231 && smmPXPrevDay(20280301) == 20280229 && smmPXPrevDay(20270301) == 20270228 && smmPXPrevDay(20261201) == 20261130 && smmPXPrevDay(20260230) == 0,
		"smmPXPrevDay handles year, leap-year, month and invalid-date boundaries");
	string [int] hist = {
		0: pgDay("2026-12-28", 50, "2500000.0"),  // today's partial bucket (must be ignored for yesterday!)
		1: pgDay("2026-12-27", 40, "1610000.0"),
		2: pgDay("2026-12-26", 35, "1700000.0"),
		3: pgDay("2026-12-25", 30, "1750000.0"),
		4: pgDay("2026-12-24", 25, "1800000.0")
	};
	string json = pgJson(hist);
	check(smmPXDayAvgFrom(json, 20261227) == 1610000 && smmPXDayAvgFrom(json, 20261226) == 1700000 && smmPXDayAvgFrom(json, 20261223) == 0,
		"smmPXDayAvgFrom reads exact targetDay ignoring today's partial bucket");
	SmmPXTrend tr = smmPXTrendFrom(json, 20261228);
	check(tr.yesterday == 1610000 && tr.prevDay == 1700000 && tr.hasTwoDays && tr.decline > 0.052 && tr.decline < 0.054 && tr.known && tr.steady,
		"smmPXTrendFrom computes exact two-day decline and 4-day trend");

	// Missing yesterday or volume == 0 fails hasTwoDays closed
	string [int] zeroVolHist = {
		0: pgDay("2026-12-28", 50, "2500000.0"),
		1: pgDay("2026-12-27", 0, "1610000.0"),
		2: pgDay("2026-12-26", 35, "1700000.0")
	};
	check(smmPXDayAvgFrom(pgJson(zeroVolHist), 20261227) == 0 && !smmPXTrendFrom(pgJson(zeroVolHist), 20261228).hasTwoDays,
		"zero-volume yesterday returns 0 and hasTwoDays=false");

	// -------------------------------------------------------------------------
	// 15. ShopRow.java row map & parser (1794-1798 only; 1793 & spoofs rejected)
	int [string] rmap = smmPXGemRowMap();
	check(count(rmap) == 5 && rmap["Hell sapphire"] == 1794 && rmap["Hell emerald"] == 1795 && rmap["Hell ruby"] == 1796 && rmap["Hell hematite"] == 1797 && rmap["Hell amethyst"] == 1798 && !(rmap contains "Hell diamond"),
		"smmPXGemRowMap maps exactly 1794-1798 and excludes Hell diamond");

	string validShop = "<table>"
		+ demonicRow(1794, "Crimbonium pickaxe", "Hell sapphire", "1001", "1,000", "", "")
		+ demonicRow(1795, "Crimbonium pickaxe", "Hell emerald", "1002", "1,000", "", "")
		+ demonicRow(1796, "Crimbonium pickaxe", "Hell ruby", "1003", "1,000", "", "")
		+ demonicRow(1797, "Crimbonium pickaxe", "Hell hematite", "1004", "1,000", "", "")
		+ demonicRow(1798, "Crimbonium pickaxe", "Hell amethyst", "1005", "1,000", "", "")
		+ "</table>";
	check(smmPXGemRowOkFrom(validShop, 1794, "Hell sapphire", "1001")
		&& smmPXGemRowOkFrom(validShop, 1795, "Hell emerald", "1002")
		&& smmPXGemRowOkFrom(validShop, 1796, "Hell ruby", "1003")
		&& smmPXGemRowOkFrom(validShop, 1797, "Hell hematite", "1004")
		&& smmPXGemRowOkFrom(validShop, 1798, "Hell amethyst", "1005"),
		"valid ShopRow.java HTML passes for all five rows 1794-1798");

	check(!smmPXGemRowOkFrom("<table>" + demonicRow(1793, "Hell diamond", "shard of Helletite", "1000", "1", "", "") + "</table>", 1793, "Hell diamond", "1000"),
		"ROW1793 is strictly rejected");
	check(!smmPXGemRowOkFrom(validShop, 1798, "Hell ruby", "1003"), "mismatched rowId/gemName rejected");
	check(!smmPXGemRowOkFrom("<table>" + demonicRow(1798, "Crimbonium pickaxe", "Hell amethyst", "1005", "1,000", "", "") + demonicRow(1798, "Crimbonium pickaxe", "Hell amethyst", "1005", "1,000", "", "") + "</table>", 1798, "Hell amethyst", "1005"),
		"duplicate rows rejected");
	check(!smmPXGemRowOkFrom("<table>" + demonicRow(1798, "Crimbonium pickaxe", "Hell amethyst", "1005", "1,000", "disabled", "") + "</table>", 1798, "Hell amethyst", "1005"),
		"disabled row rejected");
	check(!smmPXGemRowOkFrom("<table>" + demonicRow(1798, "Crimbonium pickaxe", "Hell amethyst", "1005", "2,000", "", "") + "</table>", 1798, "Hell amethyst", "1005"),
		"wrong cost (2,000) rejected");
	check(!smmPXGemRowOkFrom("<table>" + demonicRow(1798, "Crimbonium pickaxe", "Hell amethyst", "1005", "1,000", "", "<td><b>500</b></td>") + "</table>", 1798, "Hell amethyst", "1005"),
		"second bold cost rejected");
	check(!smmPXGemRowOkFrom("<table>" + demonicRow(1798, "Crimbonium pickaxe", "Hell amethyst", "1005", "1,000", "", "<td><img onClick='descitem(9999)'></td>") + "</table>", 1798, "Hell amethyst", "1005"),
		"extra second currency descitem rejected");
	check(!smmPXGemRowOkFrom("<table>" + demonicRow(1798, "Crimbonium pickaxe", "Hell ruby", "1003", "1,000", "", "") + "</table>", 1798, "Hell amethyst", "1005"),
		"wrong currency gem in row rejected");
	check(!smmPXGemRowOkFrom("<table>" + demonicRow(1798, "Hell diamond", "Hell amethyst", "1005", "1,000", "", "") + "</table>", 1798, "Hell amethyst", "1005"),
		"wrong output item rejected");
	check(!smmPXGemRowOkFrom("<table>" + demonicRow(17980, "Crimbonium pickaxe", "Hell amethyst", "1005", "1,000", "", "") + "</table>", 1798, "Hell amethyst", "1005"),
		"whichrow prefix collision (17980 vs 1798) rejected");

	// -------------------------------------------------------------------------
	// 16. v5 3.2 profitability (Dec 27 illustrative numbers & decline gate)
	SmmPXTrend flatTrend;
	flatTrend.yesterday = 1610000;
	flatTrend.prevDay = 1610000;
	flatTrend.hasTwoDays = true;
	flatTrend.decline = 0.0;
	flatTrend.known = true;
	flatTrend.steady = true;

	SmmPXGemProfit pAme = smmPXGemProfitFrom(660, 660, 1610001, 1610000, 0, flatTrend);
	SmmPXGemProfit pEme = smmPXGemProfitFrom(849, 849, 1610001, 1610000, 0, flatTrend);
	SmmPXGemProfit pHem = smmPXGemProfitFrom(870, 870, 1610001, 1610000, 0, flatTrend);
	SmmPXGemProfit pSap = smmPXGemProfitFrom(872, 872, 1610001, 1610000, 0, flatTrend);
	SmmPXGemProfit pRub = smmPXGemProfitFrom(1280, 1280, 1610001, 1610000, 0, flatTrend);
	check(pAme.ok && pAme.proceedsP == 1610000 && pAme.netProceeds == 1529500 && pAme.ratio > 2.31, "amethyst passes 1.25x gate");
	check(pEme.ok && pHem.ok && pSap.ok, "emerald, hematite, sapphire pass 1.25x gate");
	check(!pRub.ok && pRub.ratio < 1.25, "ruby (1,280) fails 1.25x gate");
	// Dec 28 Pricegun snapshot, rounded to Meat. The stale headline clears
	// the margin threshold at 1200/gem, the recent quantity-weighted mark doesn't.
	check(smmPXGemProfitFrom(1200, 1200, 1831105, 1610000, 0, flatTrend).ok
		&& !smmPXGemProfitFrom(1200, 1200, 1495450, 1610000, 0, flatTrend).ok
		&& !smmPXGemProfitFrom(1200, 1200, 0, 1831105, 0, flatTrend).ok,
		"neither a stale headline nor an absent live quote authorizes an exchange");

	SmmPXTrend fallingTrend = flatTrend;
	fallingTrend.prevDay = 2000000;
	fallingTrend.decline = 1.0 - 1610000.0 / 2000000.0; // 19.5% decline
	SmmPXGemProfit pFall = smmPXGemProfitFrom(1200, 1200, 1610001, 1610000, 0, fallingTrend); // ratio ~1.2746, adj ~1.026 < 1.10
	check(!pFall.ok && pFall.ratio >= 1.25 && pFall.adjRatio < 1.10, "decline-adjusted gate rejects ratio>=1.25 when adjRatio<1.10");

	SmmPXTrend noTwo = flatTrend;
	noTwo.hasTwoDays = false;
	check(!smmPXGemProfitFrom(660, 660, 1610001, 1610000, 0, noTwo).ok, "missing hasTwoDays fails closed");
	check(!smmPXGemProfitFrom(0, 660, 1610001, 1610000, 0, flatTrend).ok, "zero gemAsk fails closed");
	check(!smmPXGemProfitFrom(660, 0, 1610001, 1610000, 0, flatTrend).ok, "zero gemYesterdayAvg fails closed");

	// -------------------------------------------------------------------------
	// 17. Exact bounded joint allocator (smmPXAllocateGemPlan)
	// Case A: Adversarial 1-gem vs 100-gem + inferior 1-gem rejection
	// Amethyst: q=1500, ask=660. Competing 100-gem row net=200000 (2000/gem, max=4 -> uses 400 gems for 800k).
	// Inferior 1-gem row net=500 (< ask 660, max=500 -> MUST choose c1=0 and sell raw!).
	// Before pickaxe (q=1500): 4x100-gem (800k) + 1100 raw (726k) = 1,526,000.
	// After 1 pickaxe (q=500): 4x100-gem (800k) + 100 raw (66k) = 866,000.
	// Forgone = 660,000; pickaxe net = 1,529,500 -> delta = +869,500 > 0 -> craft 1 pickaxe, 4x100-gem, 0x1-gem, 100 raw!
	int [string] avail; avail["Hell amethyst"] = 1500;
	int [string] asks; asks["Hell amethyst"] = 660;
	SmmPXGemProfit [string] profs; profs["Hell amethyst"] = pAme;
	boolean [string] verified; verified["Hell amethyst"] = true;
	SmmPXCompeteRow [int] rows;
	SmmPXCompeteRow r100; r100.name = "Ame100"; r100.gem = "Hell amethyst"; r100.gemCost = 100; r100.netProceeds = 200000; r100.maxCopies = 4;
	SmmPXCompeteRow r1bad; r1bad.name = "Ame1Bad"; r1bad.gem = "Hell amethyst"; r1bad.gemCost = 1; r1bad.netProceeds = 500; r1bad.maxCopies = 500;
	rows[0] = r100; rows[1] = r1bad;

	SmmPXGemMade unused = smmPXParseGemMadeFrom("");
	SmmPXGemPlan plan = smmPXAllocateGemPlan(avail, asks, profs, verified, rows, unused, 3, 0, 10);
	check(plan.totalPickaxes == 1 && count(plan.steps) == 1 && plan.steps[0].gem == "Hell amethyst" && plan.steps[0].rowId == 1798 && plan.steps[0].forgone == 660000,
		"allocator crafts 1 amethyst pickaxe with exact forgone 660,000");
	check(plan.rowCopies["Ame100"] == 4 && plan.rowCopies["Ame1Bad"] == 0 && plan.rawRemainder["Hell amethyst"] == 100,
		"allocator keeps 4x100-gem, rejects inferior 1-gem (c1=0), leaves 100 raw");

	// Case B: even the conditional multi-color plan spends each color at most once.
	avail["Hell amethyst"] = 2200;
	plan = smmPXAllocateGemPlan(avail, asks, profs, verified, rows, unused, 3, 0, 10);
	check(plan.totalPickaxes == 1 && plan.steps[0].forgone == 660000 && plan.rowCopies["Ame100"] == 4 && plan.rawRemainder["Hell amethyst"] == 800,
		"one amethyst exchange leaves four 100-gem recipes and 800 raw gems");
	SmmPXGemMade spentAme = smmPXParseGemMadeFrom(smmPXGemMadeIncrement("", "amethyst"));
	plan = smmPXAllocateGemPlan(avail, asks, profs, verified, rows, spentAme, 3, 0, 10);
	check(plan.totalPickaxes == 0 && plan.rawRemainder["Hell amethyst"] == 1800, "previously made amethyst cannot be repeated");

	// Case C: Adversarial 1-gem > 100-gem vs pickaxe
	// Amethyst q=1100, ask=660; high-value 1-gem row net=2000 max=1000 (worth 2,000,000 for 1000 gems > pickaxe 1,529,500!)
	SmmPXCompeteRow [int] advRows;
	SmmPXCompeteRow r1hi; r1hi.name = "Ame1Hi"; r1hi.gem = "Hell amethyst"; r1hi.gemCost = 1; r1hi.netProceeds = 2000; r1hi.maxCopies = 1000;
	advRows[0] = r1hi;
	avail["Hell amethyst"] = 1100;
	plan = smmPXAllocateGemPlan(avail, asks, profs, verified, advRows, unused, 3, 0, 10);
	check(plan.totalPickaxes == 0 && plan.rowCopies["Ame1Hi"] == 1000 && plan.rawRemainder["Hell amethyst"] == 100,
		"adversarial high-value 1-gem beats pickaxe (forgone 1,866,000 > 1,529,500 -> 0 pickaxes)");

	// Case D: rowVerified == false yields 0 crafts even on profitable spreads
	boolean [string] unverified; unverified["Hell amethyst"] = false;
	avail["Hell amethyst"] = 2000;
	SmmPXCompeteRow [int] noRows;
	plan = smmPXAllocateGemPlan(avail, asks, profs, unverified, noRows, unused, 3, 0, 10);
	check(plan.totalPickaxes == 0 && plan.rawRemainder["Hell amethyst"] == 2000, "rowVerified=false yields 0 pickaxe crafts");

	// Case E: Partially consumed daily cap & maxStock cap + deterministic tie-break
	int [string] tieAvail; tieAvail["Hell emerald"] = 2000; tieAvail["Hell amethyst"] = 2000;
	int [string] tieAsks; tieAsks["Hell emerald"] = 660; tieAsks["Hell amethyst"] = 660;
	SmmPXGemProfit [string] tieProfs; tieProfs["Hell emerald"] = pAme; tieProfs["Hell amethyst"] = pAme;
	boolean [string] tieVer; tieVer["Hell emerald"] = true; tieVer["Hell amethyst"] = true;
	plan = smmPXAllocateGemPlan(tieAvail, tieAsks, tieProfs, tieVer, noRows, unused, 1, 0, 10);
	check(plan.totalPickaxes == 1 && plan.steps[0].gem == "Hell amethyst", "tie-break prefers amethyst over emerald with daily cap 1");
	plan = smmPXAllocateGemPlan(tieAvail, tieAsks, tieProfs, tieVer, noRows, unused, 5, 9, 10);
	check(plan.totalPickaxes == 1, "maxStock cap (9 of 10) limits plan to 1 pickaxe");

	// Independent oracle. Exhaust all 32 color subsets at each cap. Amethyst
	// gets a competing 100-gem row. The others sell all remaining gems raw.
	int [string] allAsks = {"Hell sapphire": 872, "Hell ruby": 912, "Hell amethyst": 660, "Hell hematite": 870, "Hell emerald": 849};
	int [string] allAvail;
	SmmPXGemProfit [string] allProfits;
	boolean [string] allVerified;
	foreach color, price in allAsks {
		allAvail[color] = 1200;
		allProfits[color] = pAme;
		allVerified[color] = true;
	}
	for (int cap = 0; cap <= 5; cap += 1) {
		int bestValue = 0;
		for (int mask = 0; mask < 32; mask += 1) {
			int bits = mask; int chosen = 0; int sum = 0;
			foreach color, price in allAsks {
				int take = bits % 2;
				bits = bits / 2;
				chosen += take;
				sum += take * 1529500;
				int left = 1200 - 1000 * take;
				int recipes = color == "Hell amethyst" ? min(4, left / 100) : 0;
				sum += recipes * 200000 + (left - recipes * 100) * price;
			}
			if (chosen <= cap) bestValue = max(bestValue, sum);
		}
		plan = smmPXAllocateGemPlan(allAvail, allAsks, allProfits, allVerified, rows, unused, cap, 0, 10);
		int totalValue = plan.totalPickaxes * 1529500 + plan.rowCopies["Ame100"] * 200000;
		foreach color, price in allAsks totalValue += price * plan.rawRemainder[color];
		check(totalValue == bestValue, "joint value matches best feasible color subset at cap " + cap + ": " + totalValue + " vs " + bestValue);
	}

	string dayStart = "\nInitializing session for Player...\nPreference lastCounterDay changed from 1 to 1798428598\n";
	string debit = "Trade 1000 Hell sapphires for 1 Crimbonium pickaxe\n";
	string credit = "You acquire an item: Crimbonium pickaxe\n";
	string sapMade = smmPXGemMadeIncrement("", "sapphire");
	SmmPXGemHistory observed = smmPXGemHistoryFrom("1:20261227", "1:20261227:" + sapMade, sapMade,
		dayStart + debit + credit, "Player", "1798428598");
	check(observed.used.total == 1 && observed.used.byElem["sapphire"] == 1 && observed.block == "",
		"trade plus acquisition overlapping ledger and saved usage counted exactly once");
	observed = smmPXGemHistoryFrom("1:20261227", "", "", dayStart + debit + credit + debit, "Player", "1798428598");
	check(observed.used.total == 1 && observed.block != "", "two trades and one acquisition give one observed use and no further authority");
	observed = smmPXGemHistoryFrom("1:20261227", "1:20261226:" + sapMade, "", dayStart + credit, "Player", "1798428598");
	check(observed.used.total == 0 && observed.block == "", "yesterday's counter and unrelated pickaxe acquisition consume no exchange slot");
	check(smmPXGemHistoryFrom("1:20261227", "", "", dayStart, "Player", "1798428599").block != ""
		&& smmPXGemHistoryFrom("1:20261227", "", "", dayStart, "Other", "1798428598").block != ""
		&& smmPXGemHistoryFrom("1:20261227", "bad", "", dayStart, "Player", "1798428598").block != "",
		"rollover mismatch, wrong player and malformed usage never establish remaining capacity");

	// -------------------------------------------------------------------------
	// 18. Daily volume cap & smmPXGemEligibleFrom (all failure gates)
	check(smmPXGemEffectiveDailyCapFrom(3, 0) == 0 && smmPXGemEffectiveDailyCapFrom(3, 3) == 0 && smmPXGemEffectiveDailyCapFrom(3, 8) == 2 && smmPXGemEffectiveDailyCapFrom(1, 40) == 1,
		"smmPXGemEffectiveDailyCapFrom enforces min(maxPerDay, floor(weekDailyVolume/4)) and fails closed at <=0");

	SmmPXGemEligInput el = baseElig();
	check(smmPXGemEligibleFrom(el) == "", "base eligible input passes");

	el = baseElig(); el.shopWhy = "closed"; check(smmPXGemEligibleFrom(el) != "", "shopWhy blocks");
	el = baseElig(); el.gemMode = "report"; check(smmPXGemEligibleFrom(el) != "", "gemMode=report blocks act");
	el = baseElig(); el.gemMode = "report"; el.ladderMode = "off"; el.reportPreview = true; check(smmPXGemEligibleFrom(el) == "", "reportPreview allows gemMode=report");
	el = baseElig(); el.ladderMode = "report"; check(smmPXGemEligibleFrom(el) != "", "ladderMode!=act blocks act");
	el = baseElig(); el.externalBuyFence = true; check(smmPXGemEligibleFrom(el) != "", "externalBuyFence blocks");
	el = baseElig(); el.dryRun = true; check(smmPXGemEligibleFrom(el) != "", "dryRun blocks act");
	el = baseElig(); el.pending = pend; check(smmPXGemEligibleFrom(el) != "", "pending blocks");
	el = baseElig(); el.stopWhy = "prior error"; check(smmPXGemEligibleFrom(el) != "", "stopWhy blocks");
	el = baseElig(); el.lotsValid = false; check(smmPXGemEligibleFrom(el) != "", "malformed lots blocks");
	el = baseElig(); el.madeValid = false; check(smmPXGemEligibleFrom(el) != "", "malformed made counter blocks");
	el = baseElig(); el.eventEnded = true; check(smmPXGemEligibleFrom(el) != "", "eventEnded blocks");
	el = baseElig(); el.validEventEnd = false; check(smmPXGemEligibleFrom(el) != "", "invalid eventEnd blocks");
	el = baseElig(); el.daysLeft = 1; check(smmPXGemEligibleFrom(el) != "", "daysLeft<=1 blocks");
	el = baseElig(); el.closeOn = true; check(smmPXGemEligibleFrom(el) != "", "closeOn blocks");
	el = baseElig(); el.closingNotice = true; el.carried = 1; check(smmPXGemEligibleFrom(el) != "", "closingNotice+carried blocks");
	el = baseElig(); el.shopRefreshed = false; check(smmPXGemEligibleFrom(el) != "", "shopRefreshed=false blocks");
	el = baseElig(); el.rowVerified = false; check(smmPXGemEligibleFrom(el) != "", "E4-B4 rowVerified=false fails closed");
	el = baseElig(); el.marketOk = false; check(smmPXGemEligibleFrom(el) != "", "parked/blocked market blocks");
	el = baseElig(); el.madeTotal = 2; check(smmPXGemEligibleFrom(el) != "", "daily cap reached blocks");
	el = baseElig(); el.currentUnsold = 10; check(smmPXGemEligibleFrom(el) != "", "maxStock reached blocks");

	if (failures == 0) print("PASS smmPickaxeLedgerTest: " + checks + " checks");
	else print("FAILED smmPickaxeLedgerTest: " + failures + " of " + checks);
}
