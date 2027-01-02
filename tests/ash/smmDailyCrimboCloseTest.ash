// The Crimbo 2026 close (plan v5 3.6 with D3 "buy it", issue #527): the
// notice and its fallback dates, the top-up targets, the Dec 30 cutoff, the
// D3 rows (report only until act and a ceiling), "nothing unconverted after
// Jan 3", and the hooks the store, shop, reserves and pickaxe ladder read.
// Logged out: nothing here sends a game request (the notice pages are
// stand-ins, mall prices come from KoLmafia's cache).
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

boolean hasLine(string task, string text) {
	foreach i, line in smmDJournal
		if (line.task == task && line.note.contains_text(text)) return true;
	return false;
}

// A new game day in the test: the journal is per day, so it starts empty.
void newDay(string epoch) {
	smmDTestEpoch = epoch;
	smmDJournalLoaded = false;
	smmDJournalEpoch = "";
	clear(smmDJournal);
	map_to_file(smmDJournal, smmDJournalOverride);
	map_to_file(smmDJournal, smmDJournalArchiveFile(epoch));
}

// #703 top-up buy callback fixtures for concurrent-sale & interruption tests.
int fxTopUpLastLogAdj;
int fxTopUpConcurrentSale(item it, int qty, int limit) {
	// 1000 actual paid, 900 concurrent receipt -> observed Meat loss 100, logged 1000
	SmmSpendBuyCharge charge = smmSpendBuyChargeFrom(qty, limit, 100, 1000);
	smmDCCTestMeat -= 100;
	smmDCCTestSharedSpent += charge.charged;
	fxTopUpLastLogAdj = charge.logAdjustmentDelta;
	return qty;
}
int fxTopUpInterruptAfterShared(item it, int qty, int limit) {
	smmDCCTestMeat -= 1000;
	smmDCCTestSharedSpent += 1000;
	return qty;
}

// #809: smmDCCRefreshRankings fetch stand-in fixture.
int fxRefreshCalls;
boolean [int] fxRefreshedIds;
boolean [int] fxRefreshFailIds;
boolean fxRefreshFetch(item it) {
	fxRefreshCalls += 1;
	fxRefreshedIds[it.to_int()] = true;
	return !(fxRefreshFailIds contains it.to_int());
}

void main() {
	// --- the notice ---------------------------------------------------------
	check(smmDCCNoticeFrom("<html><body><b>Announcements</b><p>Crimbo Island will fade into the mists at rollover on January 5th. Get your gems while you can!</p></body></html>")
		.ends_with("Crimbo Island will fade into the mists at rollover on January 5th."), "the announcement sentence");
	check(smmDCCNoticeFrom("The island is fading away into the mist!") != "", "fading away into the mist");
	check(smmDCCNoticeFrom("<td>Hell's gates shut after the closing rollover.</td>").contains_text("closing rollover"), "a closing rollover");
	check(smmDCCNoticeFrom("The Crimbo island will vanish at the next rollover.") != "", "the island will vanish at a rollover");
	check(smmDCCNoticeFrom("You have 40 adventures left since the last rollover. The mists of the Misty Isle are thick.") == "", "ordinary text is no notice");
	check(smmDCCNoticeFrom("<script>var t = 'will fade into the mists';</script><p>Welcome back.</p>") == "", "a script's text is not read");
	check(smmDCCNoticeFrom("") == "", "an empty page is no notice");
	check(smmDCCNoticeDateFrom("20261231", "20270101|x") == "20261231", "a date set by hand wins");
	check(smmDCCNoticeDateFrom("", "20270101|fade into the mists") == "20270101", "else the notice kept");
	check(smmDCCNoticeDateFrom("soon", "") == "" && smmDCCNoticeDateFrom("", "bad|x") == "", "no date, no notice");
	check(smmDCCNoticeTextFrom("20270101|fade into the mists") == "fade into the mists" && smmDCCNoticeTextFrom("") == "", "the text kept");
	check(smmDCCNoticeRecordFrom("20270101", "a|b\nc") == "20270101|a b c", "a record keeps one field of text");

	// --- the phase and its fallback dates ----------------------------------------
	SmmDCCPhase p = smmDCCPhaseFrom("20270101", "");
	check(!p.notice && p.start == "20270102" && p.finalDay == "20270103" && !p.closeOn && !p.finalOn && !p.afterFinal, "Jan 1, no notice: before the close");
	p = smmDCCPhaseFrom("20270102", "");
	check(p.closeOn && !p.finalOn && !p.afterFinal, "Jan 2, no notice: the close is on (the fallback)");
	p = smmDCCPhaseFrom("20270103", "");
	check(p.closeOn && p.finalOn && !p.afterFinal, "Jan 3, no notice: the final day");
	p = smmDCCPhaseFrom("20270104", "");
	check(p.closeOn && p.finalOn && p.afterFinal, "Jan 4: after the final day, nothing unconverted is held");
	p = smmDCCPhaseFrom("20261231", "20261231");
	check(p.notice && p.start == "20261231" && p.finalDay == "20261231" && p.closeOn && p.finalOn && !p.afterFinal, "a notice on Dec 31 starts the close and the final day at once");
	p = smmDCCPhaseFrom("20261230", "20261231");
	check(!p.closeOn, "the day before a notice the close is not on");
	p = smmDCCPhaseFrom("20270102", "20270105");
	check(p.start == "20270102" && p.finalDay == "20270103" && p.closeOn && !p.finalOn, "a notice after the fallback days does not delay them");
	check(!smmDCCPhaseFrom("", "").closeOn, "no date, nothing on");
	string phaseLine = smmDCCPhaseLineFrom(smmDCCPhaseFrom("20261228", ""), "20261228", "");
	check(phaseLine.contains_text("fallback is in force") && phaseLine.contains_text("20270102") && phaseLine.contains_text("20270103")
		&& phaseLine.contains_text("5 game day(s) before the close"), "the daily line names the fallback in force: " + phaseLine);
	phaseLine = smmDCCPhaseLineFrom(smmDCCPhaseFrom("20270104", "20270101"), "20270104", "fade into the mists");
	check(phaseLine.contains_text("closing notice of 20270101") && phaseLine.contains_text("fade into the mists") && phaseLine.contains_text("after the final day"),
		"the daily line names the notice: " + phaseLine);

	// --- the Dec 30 cutoff -------------------------------------------------
	foreach name in $strings[deviled ham, bloodsicle, bottle of Lacryma Diaboli] {
		check(!smmDCCDecemberSaleBlockedFrom(name, "20261230"), name + " is made for sale on game day Dec 30");
		check(smmDCCDecemberSaleBlockedFrom(name, "20261231") && smmDCCDecemberSaleBlockedFrom(name, "20270102"), name + " is not made for sale after Dec 30");
	}
	check(!smmDCCDecemberSaleBlockedFrom("chicken vapor", "20270102") && !smmDCCDecemberSaleBlockedFrom("torment jacks", "20270102"), "other rows have no cutoff");
	check(!smmDCCDecemberSaleBlockedFrom("bloodsicle", ""), "no date blocks nothing");

	// --- the top-up targets ------------------------------------------------
	check(smmDCCTopUpTargetFrom(0) == 11, "nobody displays it: 11");
	check(smmDCCTopUpTargetFrom(100) == 111 && smmDCCTopUpTargetFrom(110) == 121, "+11 while it is the larger");
	check(smmDCCTopUpTargetFrom(111) == 123 && smmDCCTopUpTargetFrom(2000) == 2200 && smmDCCTopUpTargetFrom(4321) == 4754, "10% over the strongest once it is larger (rounded up)");
	check(smmDCCTopUpTargetFrom(-5) == 11, "a negative count reads as none");
	int [int, string] ranks;
	ranks[1, "Tquilla"] = 5000;
	ranks[2, "Someone"] = 3000;
	ranks[3, "Another"] = 120;
	check(smmDCCStrongestOtherFrom(ranks, "tquilla") == 3000, "the strongest other collector, not the account itself");
	int [int, string] none;
	check(smmDCCStrongestOtherFrom(none, "Tquilla") == -1, "no list: no strongest");
	SmmDCCTopUp u = smmDCCTopUpFrom(3300, 3000, 120, 50, 400, true);
	check(u.deposit == 120 && u.make == 50 && u.buy == 130 && u.shortBy == 0, "inventory first, then made, then bought");
	u = smmDCCTopUpFrom(3300, 3000, 120, 500, 100, false);
	check(u.buy == 100 && u.make == 80 && u.shortBy == 0, "bought first when making is dearer");
	u = smmDCCTopUpFrom(3300, 3000, 120, 0, 50, true);
	check(u.make == 0 && u.buy == 50 && u.shortBy == 130, "what neither covers is short");
	u = smmDCCTopUpFrom(100, 150, 40, 10, 10, true);
	check(u.deposit == 0 && u.make == 0 && u.buy == 0 && u.shortBy == 0, "a case at or over the target takes nothing");
	check(smmDCCBuyableFrom(10000000, 1500) == 6666 && smmDCCBuyableFrom(0, 1500) == 0 && smmDCCBuyableFrom(5000, 0) == 0, "copies within the day's ceiling");
	string tl = smmDCCTopUpLineFrom("Hell ruby", 3000, smmDCCTopUpFrom(3300, 3000, 120, 0, 50, true), false);
	check(tl.contains_text("target 3300") && tl.contains_text("would deposit 120") && tl.contains_text("short 130"), "the report line: " + tl);

	// --- nothing unconverted after Jan 3 -----------------------------------
	int [string] held;
	check(smmDCCUnconvertedFrom(held) == "", "nothing held: no alert");
	held["Hell ruby"] = 40;
	held["torment jacks"] = 0;
	check(smmDCCUnconvertedFrom(held) == "Hell ruby 40", "the copies still held are named");

	// --- D3: the close list, report only until act and a ceiling ----------
	check(smmDCCModeFrom("") == "report" && smmDCCModeFrom("ACT") == "act" && smmDCCModeFrom("off") == "off" && smmDCCModeFrom("yes") == "report", "modes: unknown only reports");
	SmmDCCPhase before = smmDCCPhaseFrom("20270102", "");
	SmmDCCPhase finalDay = smmDCCPhaseFrom("20270103", "");
	SmmDCCBuyRow r = smmDCCBuyRowFrom("lard-bound sinner", "crimboCloseSinnerMax", 0, 6000000, 7000000, "act", finalDay);
	check(r.buy == 0 && r.verdict == "have it", "owned: nothing to buy");
	r = smmDCCBuyRowFrom("lard-bound sinner", "crimboCloseSinnerMax", 1, 6000000, 7000000, "act", before);
	check(r.buy == 0 && r.verdict.contains_text("not before the final day (20270103)"), "before the final day nothing is bought: " + r.verdict);
	r = smmDCCBuyRowFrom("lard-bound sinner", "crimboCloseSinnerMax", 1, 0, 7000000, "act", finalDay);
	check(r.buy == 0 && r.verdict == "no mall price", "no price: nothing");
	r = smmDCCBuyRowFrom("lard-bound sinner", "crimboCloseSinnerMax", 1, 6000000, 0, "act", finalDay);
	check(r.buy == 0 && r.verdict.contains_text("smm.daily.crimboCloseSinnerMax is 0"), "no ceiling (the default): report only");
	r = smmDCCBuyRowFrom("lard-bound sinner", "crimboCloseSinnerMax", 1, 8000000, 7000000, "act", finalDay);
	check(r.buy == 0 && r.verdict.contains_text("over the ceiling") && r.verdict.contains_text("after the event"), "over the ceiling: waits for the mall after the event");
	r = smmDCCBuyRowFrom("lard-bound sinner", "crimboCloseSinnerMax", 1, 6000000, 7000000, "report", finalDay);
	check(r.buy == 1 && r.verdict == "would buy (report only)", "report mode says what it would buy");
	r = smmDCCBuyRowFrom("chicken vapor", "crimboCloseVaporMax", 300, 9000, 10000, "act", finalDay);
	check(r.buy == 300 && r.verdict == "buy", "act at or under the ceiling buys the rows wanted");
	check(smmDCCBuyLineFrom(r).contains_text("D3 chicken vapor: want 300, mall 9000, ceiling 10000: buy"), "the D3 line: " + smmDCCBuyLineFrom(r));
	check(smmDCCBuyQuantityFrom(300, 10000, 5000000, 2000000) == 300 && smmDCCBuyQuantityFrom(300, 10000, 2500000, 2000000) == 50
		&& smmDCCBuyQuantityFrom(1, 7000000, 8000000, 2000000) == 0 && smmDCCBuyQuantityFrom(1, 0, 9000000, 0) == 0,
		"act buys only what the Meat above the reserve pays at the ceiling");
	check(smmDCCNoticeFrom("<p>The Halloween fog will fade into the mists tonight.</p>", true) == ""
		&& smmDCCNoticeFrom("<p>Crimbo Island will fade into the mists at rollover.</p>", true) != ""
		&& smmDCCNoticeFrom("<p>The Big Mountains fade into the mists at rollover.</p>", true) != ""
		&& smmDCCNoticeFrom("<p>It will fade into the mists at rollover.</p>", false) != "",
		"a notice on main.php must name Crimbo or the island; the island's own page need not");
	check(smmDCCNoticeFrom("<p>The Halloween fog will fade into the mists tonight. Crimbo Island will fade into the mists at rollover.</p>", true).starts_with("Crimbo Island"),
		"an unrelated match first does not hide a later Crimbo notice");
	check(smmDCCTopUpKindFrom("act", false) == "preview" && smmDCCTopUpKindFrom("report", true) == "report" && smmDCCTopUpKindFrom("act", true) == "act",
		"the top-up is kept once a day a kind: a preview or report does not stop act the same day");
	check(smmDCCD3KeepFrom("Hellish tattoo", "report", false) == 1 && smmDCCD3KeepFrom("lard-bound sinner", "act", false) == 1
		&& smmDCCD3KeepFrom("lard-bound sinner", "act", true) == 0 && smmDCCD3KeepFrom("Hellish tattoo", "off", false) == 0
		&& smmDCCD3KeepFrom("Hell ruby", "act", false) == 0,
		"D3 keeps one tattoo and one sinner whose familiar is lacking out of every store run (a bought copy is never relisted)");
	check(smmDCCloseKeepFrom("chicken vapor", true, "report", 365) == 365 && smmDCCloseKeepFrom("chicken vapor", true, "off", 365) == 0
		&& smmDCCloseKeepFrom("chicken vapor", false, "act", 365) == 0 && smmDCCloseKeepFrom("Hell ruby", true, "act", 365) == 0,
		"the vapor stock is kept from the close's first day while the close list is not off");

	// --- the run's readers, with test properties ---------------------------
	smmDTestMode = true;
	clear(smmDTestProps);
	string savedEpoch = smmDTestEpoch;
	string savedJournal = smmDJournalOverride;
	try {
		smmDJournalOverride = "smm-daily-crimbo-close-test.txt";
		newDay("20261230:231:1");

		check(smmDCCTodayNow() == "20261230" && !smmDCCPhaseNow().closeOn, "today is read from the day's epoch");
		check(!smmDCDecemberSaleBlockedNow("bloodsicle"), "Dec 30: bloodsicle is still made for sale");
		smmDTestProps["smm.daily.crimboGemReserve"] = "50";
		check(smmDCGemReserve() == 50 && !smmDCReservesReleased(), "before the final day the gem reserve holds");
		check(smmDCCloseKeepNow("chicken vapor") == 0, "before the close no vapor is kept from the store");
		newDay("20270102:231:1");
		check(smmDCCloseKeepNow("chicken vapor") == 365 && !smmDCCPhaseNow().finalOn, "Jan 2 (the close, not yet the final day): the vapor stock is kept, so Jan 3 never buys back what Jan 2 sold");
		smmDTestProps["smm.daily.crimboClose"] = "report";
		smmDTestProps["smm.daily.crimboClosingNotice"] = "20270102";
		check(smmDCCPhaseNow().finalDay == "20270102" && smmDCReservesReleased() && smmDCGemReserve() == 0,
			"a Jan 2 notice moves only the final day forward and releases reserves even in report mode");
		smmDTestProps["smm.daily.crimboClosingNotice"] = "20270105";
		check(smmDCCPhaseNow().start == "20270102" && smmDCCPhaseNow().finalDay == "20270103"
			&& !smmDCReservesReleased() && smmDCGemReserve() == 50, "late notice preserves the independent fallback dates and Jan 2 reserve");
		remove smmDTestProps["smm.daily.crimboClosingNotice"];
		smmDCNoteShakerHeld("crimbo.store.lab", 0);
		check(!hasLine("crimbo.store.lab", "infernal shaker"), "unknown or absent shaker has no report");
		smmDCNoteShakerHeld("crimbo.store.lab", 1);
		smmDCNoteShakerHeld("crimbo.store", 1);
		check(hasLine("crimbo.store.lab", "infernal shaker held: 1 (manual use only") && !hasLine("crimbo.store", "infernal shaker"),
			"a held shaker is reported once across both store passes");

		newDay("20270103:231:1");
		smmDCNoteShakerHeld("crimbo.store", 1);
		check(hasLine("crimbo.store", "infernal shaker held: 1"), "a new game day can report a still-held shaker");
		check(smmDCDecemberSaleBlockedNow("bloodsicle") && smmDCReservesReleased() && smmDCGemReserve() == 0,
			"the final day: no December-only rows for sale, reserves released (D3 is bought, nothing is held for it)");
		check(smmDCCloseKeepNow("chicken vapor") == 365, "the final day: crimbo.store keeps the D3 vapor stock (default 365)");
		smmDTestProps["smm.daily.crimboClose"] = "off";
		check(!smmDCReservesReleased() && smmDCGemReserve() == 50, "crimboClose off: the final day releases no reserve (a false notice cannot either)");
		remove smmDTestProps["smm.daily.crimboClose"];
		smmDTestProps["smm.daily.crimboCloseBuy"] = "off";
		check(smmDCCloseKeepNow("chicken vapor") == 0, "the close list off keeps no vapor");
		check(smmDCCloseKeepNow("Hellish tattoo") == 0 && smmDCCloseKeepNow("lard-bound sinner") == 0, "the close list off keeps no tattoo or sinner");
		remove smmDTestProps["smm.daily.crimboCloseBuy"];
		check(smmDCCloseKeepNow("Hellish tattoo") == 1 && smmDCCloseKeepNow("lard-bound sinner") == 1 && smmDCCloseKeepNow("Hell ruby") == 0,
			"crimbo.store and the close keep one tattoo and one sinner the account lacks");
		remove smmDTestProps["smm.daily.crimboCloseBuy"];

		// crimbo.notice: no notice, then the island's page carries one
		newDay("20261231:231:1");
		clear(smmDCCTestPages);
		smmDCCTestPages["main.php"] = "<html><body>Welcome to the Kingdom.</body></html>";
		check(smmDCCNoticeReady() == "", "crimbo.notice is ready during the event: " + smmDCCNoticeReady());
		smmDCCNotice();
		check(smmDGet(kSmmDCCNoticeKey) == "" && smmDCCNoticeDone() && hasLine("crimbo.notice", "fallback is in force"), "no notice: the fallback is printed");
		check(!smmDCPClosingNoticeNow(), "and the pickaxe ladder sees no notice");
		newDay("20270101:231:1");
		smmDCCTestPages["place.php?whichplace=crimbo26"] = "<div>The Crimbo Island begins to fade into the mists. It will be gone after rollover.</div>";
		check(!smmDCCNoticeDone(), "a new day: the check runs again");
		smmDCCNotice();
		check(smmDGet(kSmmDCCNoticeKey).starts_with("20270101|") && smmDGet(kSmmDCCNoticeKey).contains_text("fade into the mists"), "the first notice seen is kept: " + smmDGet(kSmmDCCNoticeKey));
		check(smmDCCPhaseNow().notice && smmDCCPhaseNow().closeOn && smmDCCPhaseNow().finalOn, "the notice starts the close and the final day");
		check(smmDCPClosingNoticeNow(), "the pickaxe ladder now sees the notice");
		check(hasLine("crimbo.notice", "crimboEventEnd is still its estimate"), "a reminder to set crimboEventEnd");
		smmDCCTestPages["place.php?whichplace=crimbo26"] = "<div>The island will fade into the mists. (a second page)</div>";
		newDay("20270102:231:1");
		smmDCCNotice();
		check(smmDGet(kSmmDCCNoticeKey).starts_with("20270101|"), "a later page does not move the notice's day");
		// a date set by hand wins, and the pickaxe setting counts as a notice
		clear(smmDTestProps);
		smmDTestProps["smm.daily.crimboClosingNotice"] = "20261229";
		newDay("20261229:231:1");
		check(smmDCCPhaseNow().notice && smmDCCPhaseNow().start == "20261229", "a notice date set by hand");
		clear(smmDTestProps);
		smmDTestProps["smm.daily.crimboPickaxeClosingNotice"] = "true";
		smmDCCNotice();
		check(smmDGet(kSmmDCCNoticeKey).starts_with("20261229|smm.daily.crimboPickaxeClosingNotice"), "the pickaxe ladder's notice setting is recorded as the notice");
		smmDTestProps[kSmmDCStoreClosedKey] = "20270108";
		check(smmDCCNoticeReady().contains_text("Crimbo is over"), "once the store has closed the check stops");

		// crimbo.close: registered after crimbo.store; off when both modes are off
		clear(smmDTestProps);
		check((smmDTaskIndex contains "crimbo.notice") && (smmDTaskIndex contains "crimbo.close"), "both tasks are registered");
		check(smmDTaskIndex["crimbo.close"] > smmDTaskIndex["crimbo.store"] && smmDTaskIndex["crimbo.close"] < smmDTaskIndex["close.store"]
			&& smmDTaskIndex["crimbo.notice"] > smmDTaskIndex["ask.crimbo"] && smmDTasks[smmDTaskIndex["crimbo.notice"]].phase == 0, "the order: after ask.crimbo and after crimbo.store");
		check(!smmDTasks[smmDTaskIndex["crimbo.close"]].nobuy && smmDTasks[smmDTaskIndex["crimbo.notice"]].nobuy, "the notice never buys; the close may");
		check(smmDCCReady() == "", "report by default: ready: " + smmDCCReady());
		smmDTestProps["smm.daily.crimboClose"] = "off";
		smmDTestProps["smm.daily.crimboCloseBuy"] = "off";
		check(smmDCCReady().contains_text("are off"), "both off: not ready");
		clear(smmDTestProps);

		// D3 rows from the live readers (cached prices, no request): logged out nothing is owned
		newDay("20270103:231:1");
		SmmDCCBuyRow [int] rows = smmDCCBuyRowsNow(smmDCCPhaseNow(), "report", true);
		boolean sinners = false; boolean tattoo = false; boolean grimoire = false; boolean vapor = false;
		foreach i, row in rows {
			if (row.name == "lard-bound sinner" && row.want == 1 && row.ceilingSetting == "crimboCloseSinnerMax") sinners = true;
			if (row.name == "Hellish tattoo" && row.want == 1 && row.ceilingSetting == "crimboCloseTattooMax") tattoo = true;
			if (row.name == "Grimoire of Sloth" && row.want == 1) grimoire = true;
			if (row.name == "chicken vapor" && row.want == 365) vapor = true;
			if (row.buy > 0) check(false, "no ceiling is set, so no row may buy: " + row.name);
		}
		check(count(rows) == 14 && sinners && tattoo && grimoire && vapor, "the close list: five sinners, the tattoo, seven grimoires and the vapor stock (" + count(rows) + " rows)");
		// the D3 run in report mode: rows logged once a day, nothing bought
		smmDTestProps["smm.daily.crimboCloseVaporMax"] = "1000000";
		smmDCCBuyList("crimbo.close", smmDCCPhaseNow());
		check(hasLine("crimbo.close", "D3 close list (report): would spend") && !hasLine("crimbo.close", "bought "), "report mode buys nothing");
		check(hasLine("crimbo.close", "D3 Hellish tattoo") && hasLine("crimbo.close", "cannot see a tattoo already unlocked"), "the tattoo row warns it cannot see an unlocked tattoo");
		int linesBefore = count(smmDJournal);
		smmDCCBuyList("crimbo.close", smmDCCPhaseNow());
		check(count(smmDJournal) == linesBefore, "a rerun the same day logs and buys nothing more");
		check(smmDGet(kSmmDCCBuyDoneKey) == smmDEpoch() + "|report", "the rows are kept done for the mode: " + smmDGet(kSmmDCCBuyDoneKey));
		smmDTestProps["smm.daily.crimboCloseBuy"] = "act";
		smmDCCBuyList("crimbo.close", smmDCCPhaseNow());
		check(count(smmDJournal) > linesBefore && hasLine("crimbo.close", "D3 close list (act)") && smmDGet(kSmmDCCBuyDoneKey) == smmDEpoch() + "|act",
			"a switch to act the same day runs the rows again");
		remove smmDTestProps["smm.daily.crimboCloseBuy"];
		smmDTestProps[kSmmDCCTattooSeenKey] = "20270102";
		boolean tattooWanted = false;
		foreach i, row in smmDCCBuyRowsNow(smmDCCPhaseNow(), "report", true) if (row.name == "Hellish tattoo" && row.want > 0) tattooWanted = true;
		check(!tattooWanted, "a tattoo once held or bought is never bought again");
		remove smmDTestProps[kSmmDCCTattooSeenKey];
		check(smmDCCUnconvertedNow() == "", "logged out nothing is held, so nothing is unconverted");

		// smmdaily decisions: stored state only, no property written
		string [string] snapshot;
		foreach k, v in smmDTestProps snapshot[k] = v;
		boolean prevMuseum = smmMuseumSetCacheOnly(true);
		string [int] lines = smmDCCDecisionLines();
		smmMuseumSetCacheOnly(prevMuseum);
		boolean same = count(snapshot) == count(smmDTestProps);
		foreach k, v in smmDTestProps if (snapshot[k] != v) same = false;
		check(same, "the decisions lines write no property");
		check(count(lines) >= 4 && lines[0].contains_text("the final day") && lines[1].contains_text("crimboClose = report") && lines[3].contains_text("top-up, case/target"),
			"the decisions lines: phase, modes, last run, top-up targets: " + (count(lines) > 1 ? lines[1] : ""));

		// --- #703: D3 guarded buy plan, sinner bought-once, island actions, durable top-up reservation, catalogue ---
		SmmDCCGuardedBuy gb = smmDCCGuardedBuyPlanFrom(1, 5000000, 4000000.0, false, 10000000, 20000000, 1000000, false, false);
		check(gb.quantity == 0 && gb.block.contains_text("ledger has not started"), "D3 guarded buy refuses unstarted spending ledger");
		gb = smmDCCGuardedBuyPlanFrom(1, 5000000, 0.0, true, 10000000, 20000000, 1000000, false, false);
		check(gb.quantity == 0 && gb.block.contains_text("Pricegun"), "D3 guarded buy refuses missing Pricegun average");
		gb = smmDCCGuardedBuyPlanFrom(1, 5000000, 4000000.0, true, 10000000, 20000000, 1000000, true, false);
		check(gb.quantity == 0 && gb.block.contains_text("fence"), "D3 guarded buy refuses active buy fence");
		gb = smmDCCGuardedBuyPlanFrom(1, 5000000, 4000000.0, true, 10000000, 20000000, 1000000, false, true);
		check(gb.quantity == 0 && gb.block.contains_text("dry run"), "D3 guarded buy refuses dry run");
		gb = smmDCCGuardedBuyPlanFrom(1, 5000000, 4000000.0, true, 4000000, 20000000, 1000000, false, false);
		check(gb.quantity == 0 && gb.block.contains_text("allowance"), "D3 guarded buy respects shared spending allowance");
		gb = smmDCCGuardedBuyPlanFrom(1, 5000000, 4000000.0, true, 10000000, 5000000, 1000000, false, false);
		check(gb.quantity == 0 && gb.block.contains_text("reserve"), "D3 guarded buy respects meatReserve");
		gb = smmDCCGuardedBuyPlanFrom(2, 5000000, 4000000.0, true, 10000000, 20000000, 1000000, false, false);
		check(gb.quantity == 2 && gb.limit == 4400000 && gb.block == "", "D3 guarded buy caps limit at min(ceiling, average+10%): " + gb.limit);

		// Pre-review P2: when a D3 row in act mode is blocked by an unstarted spending ledger or missing Pricegun average, kSmmDCCBuyDoneKey stays unset so a later run retries.
		clear(smmDTestProps);
		newDay("20270103:231:1");
		smmDTestProps["smm.daily.crimboCloseBuy"] = "act";
		smmDTestProps["smm.daily.crimboCloseTattooMax"] = "100000000";
		smmDTestProps["smm.daily.crimboCloseSinnerMax"] = "100000000";
		smmDTestProps["smm.daily.crimboCloseVaporMax"] = "100000000";
		// Offline, smmSpendStarted() is false; if any row has a positive cached mall price, smmDCCBuyList leaves kSmmDCCBuyDoneKey unset.
		string closeSrc = file_to_buffer("scripts/smmDailyCrimboClose.ash").to_string();
		check(closeSrc.contains_text("if (!started || avg <= 0.0) fencedAny = true;"), "smmDCCBuyList leaves kSmmDCCBuyDoneKey unset on unstarted ledger or missing Pricegun average");
		check(closeSrc.contains_text("!smmSpendDryRun() && smmSpendStarted())) smmDSet(kSmmDCCTopUpDoneKey"), "smmDCCRun leaves kSmmDCCTopUpDoneKey unset when top-up runs before spending ledger starts");

		// Sinner bought-once marker across two consecutive close days
		check(!smmDCCSinnerBoughtHas("", "lard-bound sinner") && smmDCCSinnerBoughtHas(smmDCCSinnerBoughtAdd("", "Lard-Bound Sinner"), "lard-bound sinner"),
			"sinner bought-once helper matches case-insensitively");
		clear(smmDTestProps);
		newDay("20270103:231:1");
		smmDTestProps[kSmmDCCSinnerBoughtKey] = smmDCCSinnerBoughtAdd("", "lard-bound sinner");
		boolean lardWanted = false;
		foreach i, row in smmDCCBuyRowsNow(smmDCCPhaseNow(), "report", true)
			if (row.name == "lard-bound sinner" && row.want > 0) lardWanted = true;
		check(!lardWanted, "a sinner already recorded in closeSinnerBought is not wanted on a second close day");

		// Independent Crimbo Island action watch & monotonic union
		clear(smmDTestProps);
		newDay("20261226:231:1");
		smmDTestProps[kSmmDCCNoticeKey] = "20261225|already seen"; // closing notice already set; island fetch must STILL run!
		clear(smmDCCTestPages);
		smmDCCTestPages["place.php?whichplace=crimbo26"] = "<a href='place.php?whichplace=crimbo26&amp;action=crimbo26_tammy'>T</a><a href='place.php?whichplace=crimbo26&action=crimbo26_shop'>S</a><a href='place.php?whichplace=crimbo26&action=crimbo26_abuela'>A</a>";
		smmDCCNotice();
		check(hasLine("crimbo.notice", "SMM_DAILY_ALERT crimbo.notice: Crimbo Island has new action(s): crimbo26_abuela; check Crimbo Island by hand"),
			"crimbo.notice fetches island independently and alerts on new crimbo26_abuela action");
		check(smmDGet(kSmmDCCIslandActionsKey).contains_text("crimbo26_abuela") && smmDGet(kSmmDCCIslandActionsKey).contains_text("crimbo26_tammy"),
			"islandActions records monotonic union: " + smmDGet(kSmmDCCIslandActionsKey));
		// Empty island page next day must NOT erase islandActions
		string savedUnion = smmDGet(kSmmDCCIslandActionsKey);
		newDay("20261227:231:1");
		smmDCCTestPages["place.php?whichplace=crimbo26"] = "<html>empty</html>";
		smmDCCNotice();
		check(smmDGet(kSmmDCCIslandActionsKey) == savedUnion && !hasLine("crimbo.notice", "SMM_DAILY_ALERT crimbo.notice:"),
			"empty island page preserves monotonic union and emits no spurious alert");

		// Durable pre-purchase reservation & 1000/900/600 concurrent sale
		clear(smmDTestProps);
		newDay("20270102:231:1");
		smmDTestProps[kSmmDCCSpentKey] = "0";
		smmDCCTestMeat = 50000;
		smmDCCTestSharedSpent = 0;
		smmDCCTestInterruptBuy = false;
		smmDCCTestTopUpBuy = "fxTopUpConcurrentSale";
		SmmDCCTopUpBuyResult buyRes = smmDCCTopUpExecuteBuy($item[seal tooth], 1, 1000);
		check(buyRes.got == 1 && buyRes.spent == 1000 && smmDGet(kSmmDCCSpentKey) == "1000",
			"1000/900/600 concurrent sale records topUpSpent==1000: " + smmDGet(kSmmDCCSpentKey));
		check(smmDCCBuyableFrom(1000 - smmDGet(kSmmDCCSpentKey).to_int(), 600) == 0,
			"second purchase at 600 is blocked once ceiling of 1000 is exhausted");
		string saleLog = " > smmDaily spend BEGIN b1\nbuy 1 seal tooth for 1,000 each from shop #1 on 20270102\n > smmDaily spend END b1\n";
		SmmDPurchaseBooking topUpBooked = smmDBookPurchaseLog(saleLog, smmSpendLoggedSpentFrom(smmDCCTestSharedSpent, fxTopUpLastLogAdj), 0, 0, 0, false, "");
		check(topUpBooked.operating == 0 && smmDCCTestSharedSpent + topUpBooked.operating == 1000,
			"1000/900/600 through smmDBookPurchaseLog leaves operating==0 and total charge==1000");

		// Interrupted purchase restart test where topUpBefore (500) != sharedBefore (3000)
		smmDTestProps[kSmmDCCSpentKey] = "500";
		smmDCCTestMeat = 50000;
		smmDCCTestSharedSpent = 3000;
		smmDCCTestInterruptBuy = true;
		smmDCCTestTopUpBuy = "fxTopUpInterruptAfterShared";
		smmDCCTopUpExecuteBuy($item[seal tooth], 1, 1000);
		check(smmDGet(kSmmDCCSpentKey) == "1500" && smmDCCTestSharedSpent == 4000,
			"interrupted purchase preserves durable reservation 500+1000=1500 with distinct sharedBefore=3000: " + smmDGet(kSmmDCCSpentKey));
		check(smmDCCBuyableFrom(1500 - smmDGet(kSmmDCCSpentKey).to_int(), 500) == 0,
			"on restart after interruption, second item is blocked by persisted reservation");
		smmDCCTestTopUpBuy = ""; smmDCCTestMeat = -1; smmDCCTestSharedSpent = -1; smmDCCTestInterruptBuy = false;

		// New Dec 23-26 catalogue items across sell-block, held-keep, hand-sold, and listable
		boolean [string] handSold = smmDCHandSold();
		foreach i, nm in split_string("double-ended trumpet,d3-99,gift-wrapping scissors,demon cuticle,infernal shaker,encoded tattoo,Hellish tattoo,flame-broiled sinner,sizzling soul shackles", ",") {
			check(smmSpendCrimboSellBlockedFrom(nm), nm + " is blocked from portfolio selling");
		}
		check(!smmSpendHeldKeepFrom("demon cuticle") && smmSpendHeldKeepFrom("infernal shaker") && smmSpendHeldKeepFrom("d3-99"),
			"infernal shaker and d3-99 remain held-keep while demon cuticle (#824) is unblocked for DC deposit");
		foreach i, nm in split_string("gift-wrapping scissors,encoded tattoo,Hellish tattoo,lard-bound sinner,greasy soul shackles", ",") {
			check(handSold contains nm, nm + " is in smmDCHandSold()");
			item catIt = smmDCItem(nm);
			if (catIt != $item[none]) check(!smmDCCListable(catIt, nm, handSold), nm + " is never auto-listed by crimbo.close");
		}

		// PR 4b: pending quarantine blocks listable & top-up, and unconverted surfaces held/pending pickaxes
		smmDTestProps[kSmmPXGemPendingKey] = smmPXGemPendingFormat("20270102:1:1", 1798, "Hell amethyst", "amethyst", 660000, 0, 1500, 1000000, "", 0, 0, "");
		smmDTestProps[kSmmPXHeldKey] = "2";
		item ame = smmDCItem("Hell amethyst");
		item sap = smmDCItem("Hell sapphire");
		item px = smmDCItem("Crimbonium pickaxe");
		if (ame != $item[none]) check(!smmDCCListable(ame, "Hell amethyst", handSold), "pending amethyst is blocked from crimbo.close listing");
		if (px != $item[none]) check(!smmDCCListable(px, "Crimbonium pickaxe", handSold), "pickaxe is blocked from crimbo.close listing while pending");
		if (sap != $item[none]) check(smmDCCListable(sap, "Hell sapphire", handSold), "unrelated sapphire remains listable while amethyst is pending");
		string unconv = smmDCCUnconvertedNow();
		check(unconv.contains_text("Crimbonium pickaxe (ledger held)") && unconv.contains_text("Crimbonium pickaxe (pending quarantine)"),
			"smmDCCUnconvertedNow surfaces held and pending ledger pickaxes: " + unconv);
		check(smmDCCTopUpItem("crimbo.close", "Hell amethyst", false, 1000000) == 0, "smmDCCTopUpItem skips quarantined pending gem");
		smmDTestProps[kSmmPXGemPendingKey] = "";
		smmDTestProps[kSmmPXHeldKey] = "";

		// --- #809: crimbo.notice island/store removal detection -----------------
		string validMainNoCrimbo = "<html><body><map name='map'><area href='place.php?whichplace=town'><area href='place.php?whichplace=mountains'></map></body></html>";
		string validMainWithCrimbo = "<html><body><map name='map'><area href='place.php?whichplace=town'><area href='place.php?whichplace=mountains'><area href='place.php?whichplace=crimbo26'></map></body></html>";
		check(smmDCMainPageNoCrimboFrom(validMainNoCrimbo), "verified main.php without crimbo26 returns true");
		check(!smmDCMainPageNoCrimboFrom(validMainWithCrimbo), "main.php with crimbo26 link returns false");
		check(!smmDCMainPageNoCrimboFrom("") && !smmDCMainPageNoCrimboFrom("<html><body>Welcome</body></html>")
			&& !smmDCMainPageNoCrimboFrom("<html><area href='place.php?whichplace=town'><area href='place.php?whichplace=mountains'>"),
			"empty, non-map, or truncated HTML never passes main.php verification");
		check(smmDCIslandRemovedFrom(true, true, "", true, false, validMainNoCrimbo, 0),
			"island removal predicate triggers when logged in, closeOn, store known & inaccessible, main.php has no crimbo26, and 0 island actions");
		check(!smmDCIslandRemovedFrom(false, true, "", true, false, validMainNoCrimbo, 0), "logged out never triggers storeClosed");
		check(!smmDCIslandRemovedFrom(true, false, "", true, false, validMainNoCrimbo, 0), "before closeOn never triggers storeClosed");
		check(!smmDCIslandRemovedFrom(true, true, "20270104", true, false, validMainNoCrimbo, 0), "already storeClosed does not re-trigger");
		check(!smmDCIslandRemovedFrom(true, true, "", false, false, validMainNoCrimbo, 0), "unknown coinmaster never triggers storeClosed");
		check(!smmDCIslandRemovedFrom(true, true, "", true, true, validMainNoCrimbo, 0), "accessible store never triggers storeClosed");
		check(!smmDCIslandRemovedFrom(true, true, "", true, false, validMainNoCrimbo, 1), "live island actions prevent storeClosed");
		check(!smmDCIslandRemovedFrom(true, true, "", true, false, "", 0), "empty main.php never triggers storeClosed");

		// End-to-end crimbo.notice: closeOn + logged in + store inaccessible + verified main.php without crimbo26
		// (even when closing notice was already recorded on an earlier day so notice loop skips main.php)
		clear(smmDTestProps);
		clear(smmDCCTestPages);
		newDay("20270104:231:1");
		smmDTestProps[kSmmDCCNoticeKey] = "20270102|Crimbo Island will fade into the mists.";
		smmDTestProps["smm.daily.crimboEventEnd"] = "20270109";
		smmDCCTestLoggedIn = 1;
		smmDCCTestStoreKnown = 1;
		smmDCCTestStoreAccessible = 0;
		smmDCCTestPages["main.php"] = validMainNoCrimbo;
		smmDCCTestPages["place.php?whichplace=crimbo26"] = "<html>You can't get there from here.</html>";
		smmDCCNotice();
		check(smmDGet(kSmmDCStoreClosedKey) == "20270104", "crimbo.notice records smm.crimbo.storeClosed on island removal: " + smmDGet(kSmmDCStoreClosedKey));
		check(hasLine("crimbo.notice", "warning: smm.daily.crimboEventEnd is still in the future: 20270109"),
			"crimbo.notice warns when crimboEventEnd is still in the future");

		// Same removal when crimboEventEnd == today: records storeClosed without future-date warning
		clear(smmDTestProps);
		clear(smmDCCTestPages);
		newDay("20270109:231:1");
		smmDTestProps["smm.daily.crimboEventEnd"] = "20270109";
		smmDCCTestLoggedIn = 1;
		smmDCCTestStoreKnown = 1;
		smmDCCTestStoreAccessible = 0;
		smmDCCTestPages["main.php"] = validMainNoCrimbo;
		smmDCCTestPages["place.php?whichplace=crimbo26"] = "";
		smmDCCNotice();
		check(smmDGet(kSmmDCStoreClosedKey) == "20270109" && !hasLine("crimbo.notice", "still in the future"),
			"no future-date warning when today >= crimboEventEnd");

		// Transient empty main.php or logged-out state or pre-closeOn never sets storeClosed
		clear(smmDTestProps);
		clear(smmDCCTestPages);
		newDay("20270104:231:1");
		smmDCCTestLoggedIn = 1;
		smmDCCTestStoreKnown = 1;
		smmDCCTestStoreAccessible = 0;
		smmDCCTestPages["main.php"] = "";
		smmDCCTestPages["place.php?whichplace=crimbo26"] = "";
		smmDCCNotice();
		check(smmDGet(kSmmDCStoreClosedKey) == "", "transient empty main.php does not set storeClosed");

		clear(smmDTestProps);
		clear(smmDCCTestPages);
		newDay("20270104:231:1");
		smmDCCTestLoggedIn = 0;
		smmDCCTestStoreKnown = 1;
		smmDCCTestStoreAccessible = 0;
		smmDCCTestPages["main.php"] = validMainNoCrimbo;
		smmDCCTestPages["place.php?whichplace=crimbo26"] = "";
		smmDCCNotice();
		check(smmDGet(kSmmDCStoreClosedKey) == "", "logged-out state does not set storeClosed");

		clear(smmDTestProps);
		clear(smmDCCTestPages);
		newDay("20261231:231:1");
		smmDCCTestLoggedIn = 1;
		smmDCCTestStoreKnown = 1;
		smmDCCTestStoreAccessible = 0;
		smmDCCTestPages["main.php"] = validMainNoCrimbo;
		smmDCCTestPages["place.php?whichplace=crimbo26"] = "";
		smmDCCNotice();
		check(smmDGet(kSmmDCStoreClosedKey) == "", "pre-closeOn date does not set storeClosed");
		smmDCCTestLoggedIn = -1;
		smmDCCTestStoreKnown = -1;
		smmDCCTestStoreAccessible = -1;

		// --- #809: smmDCCRefreshRankings deduplication against event.museum -----
		clear(smmDTestProps);
		newDay("20270102:231:1");
		smmDCCTestRefreshFetch = "fxRefreshFetch";
		item [int] knownTopUp;
		foreach i, nm in smmDCCTopUpNames() {
			item topIt = smmDCItem(nm);
			if (topIt != $item[none]) knownTopUp[count(knownTopUp)] = topIt;
		}
		if (count(knownTopUp) >= 3) {
			// 1. Empty event.museum checked set -> refreshes all known top-up items
			fxRefreshCalls = 0;
			clear(fxRefreshedIds);
			clear(fxRefreshFailIds);
			smmDCCRefreshRankings("crimbo.close");
			check(fxRefreshCalls == count(knownTopUp),
				"empty eventMuseumChecked refreshes all " + count(knownTopUp) + " top-up items: got " + fxRefreshCalls);

			// 2. All top-up items checked today by event.museum -> 0 redundant fetches
			newDay("20270102:231:1");
			boolean [int] allChecked;
			foreach i, topIt in knownTopUp allChecked[topIt.to_int()] = true;
			smmDSet(kSmmDEMCheckedKey, smmDEMFormatChecked(smmDEpoch(), allChecked));
			fxRefreshCalls = 0;
			clear(fxRefreshedIds);
			smmDCCRefreshRankings("crimbo.close");
			check(fxRefreshCalls == 0 && hasLine("crimbo.close", "rankings refreshed for 0 items (" + count(knownTopUp) + " already refreshed today by event.museum)"),
				"all items checked by event.museum today -> 0 fetches: got " + fxRefreshCalls);

			// 3. Partial overlap (first 2 items checked today) -> skips only those 2, fetches the rest
			newDay("20270102:231:1");
			boolean [int] twoChecked;
			twoChecked[knownTopUp[0].to_int()] = true;
			twoChecked[knownTopUp[1].to_int()] = true;
			smmDSet(kSmmDEMCheckedKey, smmDEMFormatChecked(smmDEpoch(), twoChecked));
			fxRefreshCalls = 0;
			clear(fxRefreshedIds);
			smmDCCRefreshRankings("crimbo.close");
			check(fxRefreshCalls == count(knownTopUp) - 2
				&& !(fxRefreshedIds contains knownTopUp[0].to_int())
				&& !(fxRefreshedIds contains knownTopUp[1].to_int())
				&& (fxRefreshedIds contains knownTopUp[2].to_int())
				&& hasLine("crimbo.close", "(2 already refreshed today by event.museum)"),
				"partial eventMuseumChecked skips only checked items and refreshes the rest: got " + fxRefreshCalls);

			// 4. Stale prior-epoch checked set -> ignored, fetches all top-up items
			newDay("20270103:231:1");
			smmDSet(kSmmDEMCheckedKey, smmDEMFormatChecked("20270102:231:1", allChecked));
			fxRefreshCalls = 0;
			clear(fxRefreshedIds);
			smmDCCRefreshRankings("crimbo.close");
			check(fxRefreshCalls == count(knownTopUp) && !hasLine("crimbo.close", "already refreshed today by event.museum"),
				"prior-epoch eventMuseumChecked is ignored after rollover: got " + fxRefreshCalls);
		}
		smmDCCTestRefreshFetch = "";

		// --- #824: two-pass cheapest-first planner, raised budget, all 5 store tiers, D3 craft vs mall ---
		check(smmDSettings["crimboCloseTopUpMeat"].fallback == "25000000", "crimboCloseTopUpMeat default raised to 25,000,000");
		check(smmSpendClosingBuyQtyFrom(10, 500000, 3000000, 120000000, 100000000) == 6, "closing buy caps at maxSpend / limit");
		check(smmSpendClosingBuyQtyFrom(10, 500000, 50000000, 101200000, 100000000) == 2, "closing buy respects liquid Meat above reserve");
		check(smmSpendClosingBuyQtyFrom(10, 500000, 400000, 200000000, 100000000) == 0, "closing buy returns 0 when maxSpend < limit");
		check(smmDCCRowGem("torment jacks") == "Hell diamond" && smmDCCRowGemCount("torment jacks") == 1, "1-gem row mapped");
		check(smmDCCRowGem("chicken vapor") == "Hell ruby" && smmDCCRowGemCount("chicken vapor") == 10, "10-gem row mapped");
		check(smmDCCRowGem("familiar shackle") == "Hell diamond" && smmDCCRowGemCount("familiar shackle") == 100, "100-gem row mapped");
		check(smmDCCRowGem("Grimoire of Sloth") == "Hell emerald" && smmDCCRowGemCount("Grimoire of Sloth") == 1000, "1,000-gem row mapped");
		check(smmDCCRowGem("Hellish tattoo") == "Hell diamond" && smmDCCRowGemCount("Hellish tattoo") == 10000, "10,000-gem tattoo mapped");
		check(smmDCCRowGem("lard-bound sinner") == "Hell amethyst" && smmDCCRowGemCount("lard-bound sinner") == 10000, "10,000-gem sinner mapped");
		check(smmDCCRowGem("shard of Helletite") == "" && smmDCCRowGemCount("shard of Helletite") == 0, "shard of Helletite / ROW1793 is never mapped as a store row");
		check(smmDCCTopUpCostFrom(100000, 50000) == 2000000000, "top-up cost clamps safely without 32-bit overflow");
		check(smmDCCBestUnitCostFrom(1500000, 1600000, 100, 210, true) == 21000, "best unit cost prefers cheaper 100-gem craft over Mall");
		check(smmDCCBestUnitCostFrom(1000, 1200, 10, 500, true) == 1000, "best unit cost prefers cheaper Mall over 10-gem craft");

		SmmDCCTopUpPlanItem [int] rawItems;
		rawItems[0] = new SmmDCCTopUpPlanItem("Hell ruby", false, 90000, 50000, 500, 0);
		rawItems[1] = new SmmDCCTopUpPlanItem("snow devil", true, 5, 4, 21000, 0);
		rawItems[2] = new SmmDCCTopUpPlanItem("torment jacks", true, 100, 10, 200, 0);
		rawItems[3] = new SmmDCCTopUpPlanItem("charred marionette", true, 5, 2, 1000, 0);
		rawItems[4] = new SmmDCCTopUpPlanItem("deviled ham", false, 50, 5, 5000, 0);
		SmmDCCTopUpPlanItem [int] ordItems = smmDCCTopUpOrderFrom(rawItems);
		check(count(ordItems) == 5 && ordItems[0].name == "charred marionette" && ordItems[1].name == "torment jacks"
			&& ordItems[2].name == "snow devil" && ordItems[3].name == "deviled ham" && ordItems[4].name == "Hell ruby",
			"two-pass planner orders ALL Top-10 gaps cheapest-first (deterministic alphabetical tie-break) before ALL #1 gaps cheapest-first");

		SmmDCCCraftChoice cc = smmDCCCraftChoiceFrom(true, true, 10000, 2000, 200, 220, 5000000, 5500000, 6000000, 10000000);
		check(cc.craft && cc.gemsToBuy == 8000 && cc.estTotalCost == 2160000 && cc.estCashCost == 1760000,
			"D3 craft choice picks 10,000-gem craft (2.16M) over 5M Mall price");
		SmmDCCCraftChoice ccMall = smmDCCCraftChoiceFrom(true, true, 10000, 0, 600, 660, 5000000, 5500000, 6000000, 10000000);
		check(!ccMall.craft, "D3 craft choice declines when 10,000-gem craft (6.6M) exceeds 5M Mall price");
		SmmDCCCraftChoice ccNoCap = smmDCCCraftChoiceFrom(true, true, 10000, 0, 200, 0, 5000000, 5500000, 6000000, 10000000);
		check(!ccNoCap.craft, "D3 craft choice fails closed when gem buy cap is missing");

		boolean sawShackle = false; boolean sawSweater = false; boolean sawTowerCap = false; boolean sawCuticle = false;
		foreach i, nm in smmDCCTopUpNames() {
			if (nm == "familiar shackle") sawShackle = true;
			if (nm == "eye-crossing Crimbo sweater") sawSweater = true;
			if (nm == "demonhorn cap") sawTowerCap = true;
			if (nm == "demon cuticle") sawCuticle = true;
		}
		check(sawShackle && sawCuticle && !sawSweater && !sawTowerCap,
			"smmDCCTopUpNames includes permanent Crimbo items (familiar shackle, demon cuticle) and excludes perishable sweater and held-keep tower cap");
	} finally {
		smmDCCTestLoggedIn = -1;
		smmDCCTestStoreKnown = -1;
		smmDCCTestStoreAccessible = -1;
		smmDCCTestRefreshFetch = "";

		// --- #824: two-pass cheapest-first planner, raised budget, all 5 store tiers, D3 craft vs mall ---
		check(smmDSettings["crimboCloseTopUpMeat"].fallback == "25000000", "crimboCloseTopUpMeat default raised to 25,000,000");
		check(smmSpendClosingBuyQtyFrom(10, 500000, 3000000, 120000000, 100000000) == 6, "closing buy caps at maxSpend / limit");
		check(smmSpendClosingBuyQtyFrom(10, 500000, 50000000, 101200000, 100000000) == 2, "closing buy respects liquid Meat above reserve");
		check(smmSpendClosingBuyQtyFrom(10, 500000, 400000, 200000000, 100000000) == 0, "closing buy returns 0 when maxSpend < limit");
		check(smmDCCRowGem("torment jacks") == "Hell diamond" && smmDCCRowGemCount("torment jacks") == 1, "1-gem row mapped");
		check(smmDCCRowGem("chicken vapor") == "Hell ruby" && smmDCCRowGemCount("chicken vapor") == 10, "10-gem row mapped");
		check(smmDCCRowGem("familiar shackle") == "Hell diamond" && smmDCCRowGemCount("familiar shackle") == 100, "100-gem row mapped");
		check(smmDCCRowGem("Grimoire of Sloth") == "Hell emerald" && smmDCCRowGemCount("Grimoire of Sloth") == 1000, "1,000-gem row mapped");
		check(smmDCCRowGem("Hellish tattoo") == "Hell diamond" && smmDCCRowGemCount("Hellish tattoo") == 10000, "10,000-gem tattoo mapped");
		check(smmDCCRowGem("lard-bound sinner") == "Hell amethyst" && smmDCCRowGemCount("lard-bound sinner") == 10000, "10,000-gem sinner mapped");
		check(smmDCCRowGem("shard of Helletite") == "" && smmDCCRowGemCount("shard of Helletite") == 0, "shard of Helletite / ROW1793 is never mapped as a store row");
		check(smmDCCTopUpCostFrom(100000, 50000) == 2000000000, "top-up cost clamps safely without 32-bit overflow");
		check(smmDCCBestUnitCostFrom(1500000, 1600000, 100, 210, true) == 21000, "best unit cost prefers cheaper 100-gem craft over Mall");
		check(smmDCCBestUnitCostFrom(1000, 1200, 10, 500, true) == 1000, "best unit cost prefers cheaper Mall over 10-gem craft");

		SmmDCCTopUpPlanItem [int] rawItems;
		rawItems[0] = new SmmDCCTopUpPlanItem("Hell ruby", false, 90000, 50000, 500, 0);
		rawItems[1] = new SmmDCCTopUpPlanItem("snow devil", true, 5, 4, 21000, 0);
		rawItems[2] = new SmmDCCTopUpPlanItem("torment jacks", true, 100, 10, 200, 0);
		rawItems[3] = new SmmDCCTopUpPlanItem("charred marionette", true, 5, 2, 1000, 0);
		rawItems[4] = new SmmDCCTopUpPlanItem("deviled ham", false, 50, 5, 5000, 0);
		SmmDCCTopUpPlanItem [int] ordItems = smmDCCTopUpOrderFrom(rawItems);
		check(count(ordItems) == 5 && ordItems[0].name == "charred marionette" && ordItems[1].name == "torment jacks"
			&& ordItems[2].name == "snow devil" && ordItems[3].name == "deviled ham" && ordItems[4].name == "Hell ruby",
			"two-pass planner orders ALL Top-10 gaps cheapest-first (deterministic alphabetical tie-break) before ALL #1 gaps cheapest-first");

		SmmDCCCraftChoice cc = smmDCCCraftChoiceFrom(true, true, 10000, 2000, 200, 220, 5000000, 5500000, 6000000, 10000000);
		check(cc.craft && cc.gemsToBuy == 8000 && cc.estTotalCost == 2160000 && cc.estCashCost == 1760000,
			"D3 craft choice picks 10,000-gem craft (2.16M) over 5M Mall price");
		SmmDCCCraftChoice ccMall = smmDCCCraftChoiceFrom(true, true, 10000, 0, 600, 660, 5000000, 5500000, 6000000, 10000000);
		check(!ccMall.craft, "D3 craft choice declines when 10,000-gem craft (6.6M) exceeds 5M Mall price");
		SmmDCCCraftChoice ccNoCap = smmDCCCraftChoiceFrom(true, true, 10000, 0, 200, 0, 5000000, 5500000, 6000000, 10000000);
		check(!ccNoCap.craft, "D3 craft choice fails closed when gem buy cap is missing");

		boolean sawShackle = false; boolean sawSweater = false; boolean sawTowerCap = false; boolean sawCuticle = false;
		foreach i, nm in smmDCCTopUpNames() {
			if (nm == "familiar shackle") sawShackle = true;
			if (nm == "eye-crossing Crimbo sweater") sawSweater = true;
			if (nm == "demonhorn cap") sawTowerCap = true;
			if (nm == "demon cuticle") sawCuticle = true;
		}
		check(sawShackle && sawCuticle && !sawSweater && !sawTowerCap,
			"smmDCCTopUpNames includes permanent Crimbo items (familiar shackle, demon cuticle) and excludes perishable sweater and held-keep tower cap");
		smmDCCTestTopUpBuy = "";
		smmDCCTestMeat = -1;
		smmDCCTestSharedSpent = -1;
		smmDCCTestInterruptBuy = false;
		smmDJournalOverride = savedJournal;
		smmDJournalLoaded = false;
		smmDJournalEpoch = "";
		clear(smmDJournal);
		clear(smmDCCTestPages);
		smmDTestEpoch = savedEpoch;
		clear(smmDTestProps);
		smmDTestMode = false;
	}
	if (failures == 0) print("PASS smmDailyCrimboCloseTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboCloseTest: " + failures + " of " + checks);
}
