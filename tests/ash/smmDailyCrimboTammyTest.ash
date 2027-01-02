// The daily Tammy visit, the chrysalis guard and the tiny-plastic hold (Crimbo
// 2026 plan v5 3.4, issue #525). The visit runs against a stand-in for the game
// (smmDCTTestIo), so nothing here sends a request.
//
// The Tammy text below is the KoL wiki's Tammy (2026) page (revision 791727,
// 2026-12-15), cut down; no page has been saved from this account. The
// chrysalis line is the wiki's Abuela's Gleaming Crystalline Chrysalis (2026)
// text with X and Y filled in.
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

string tammyPage(string line) {
	return "<html><head><title>Crimbo Island</title></head><body><centeR><table width=95%><tr><td><b>Tammy</b></td></tr><tr><td>"
		+ line + "</td></tr></table><a href=\"place.php?whichplace=crimbo26\">Back to Crimbo Island</a></centeR></body></html>";
}
string kIdle = "Tammy is busy polishing Abuela Crimbo&apos;s chrystallis.";
string kChrysalis = "The chrysalis calls out to your shards of Helletite (all 1 of them) and they merge with it -- you have contributed 1 so far.";

// The stand-in for the game.
string fxPage;
int fxShardsBefore;
int fxShardsAfter;
boolean fxVisited;
boolean fxFight;
boolean fxChoice;
boolean fxLeaveOk;
string [int] fxCalls;
string fxTammyIo(string op) {
	fxCalls[count(fxCalls)] = op;
	switch (op) {
		case "today": return "20261228";
		case "shards": return (fxVisited ? fxShardsAfter : fxShardsBefore).to_string();
		case "visit": fxVisited = true; return fxPage;
		case "fight": return fxFight.to_string();
		case "choice": return fxChoice.to_string();
		case "leave": return fxLeaveOk.to_string();
	}
	abort("fxTammyIo: unknown operation " + op);
	return "";
}
boolean fxCalled(string op) { foreach i, c in fxCalls if (c == op) return true; return false; }
boolean fxNoted(string text) { foreach i, n in smmDCTTestNotes if (n.contains_text(text)) return true; return false; }

void fxNewDay(string epoch) {
	smmDTestEpoch = epoch;
	smmDTestProps["smm.daily.crimboEventEnd"] = "20991231";
	smmDCTTestStoreAccessible = 1;
	clear(fxCalls);
	clear(smmDCTTestNotes);
	smmDTaskProblem = "";
	fxPage = tammyPage(kIdle);
	fxShardsBefore = 1;
	fxShardsAfter = 1;
	fxVisited = false;
	fxFight = false;
	fxChoice = false;
	fxLeaveOk = true;
}

void main() {
	// the chrysalis guard
	check(smmDCTRequestAllowed(kSmmDCTUrl), "the Tammy URL is allowed");
	check(kSmmDCTUrl == "place.php?whichplace=crimbo26&action=crimbo26_tammy", "the visit is Tammy's action as the Dec 16-17 session logs show it");
	check(!smmDCTRequestAllowed("place.php?whichplace=crimbo26&action=crimbo26_chrysalis1"), "the chrysalis is never allowed");
	check(!smmDCTRequestAllowed("place.php?whichplace=crimbo26&action=crimbo26_tammy&x=Chrysalis"), "nor anything that names it");
	check(!smmDCTRequestAllowed("place.php?whichplace=crimbo26&action=crimbo26_hole"), "nor any other request");
	check(smmDCTChrysalisRequest("PLACE.PHP?WHICHPLACE=CRIMBO26&ACTION=CRIMBO26_CHRYSALIS1") && !smmDCTChrysalisRequest(kSmmDCTUrl), "the chrysalis test ignores case");
	check(smmDCTAbuelaRequest("place.php?whichplace=crimbo26&action=crimbo26_abuela") && smmDCTAbuelaRequest("ACTION=CRIMBO26_ABUELA") && !smmDCTAbuelaRequest(kSmmDCTUrl), "the Abuela guard matches case-insensitively");
	check(!smmDCTRequestAllowed("place.php?whichplace=crimbo26&action=crimbo26_abuela"), "Abuela Crimbo is never allowed");

	// reading the page
	check(smmDCTSaidFrom(tammyPage(kIdle), 240) == "Tammy Tammy is busy polishing Abuela Crimbo s chrystallis. Back to Crimbo Island", "what she said, as plain text: " + smmDCTSaidFrom(tammyPage(kIdle), 240));
	check(length(smmDCTSaidFrom(tammyPage(kIdle), 10)) == 10 && smmDCTSaidFrom("<p>a | b</p>", 99) == "" && !smmDCTSaidFrom(tammyPage("Tammy | says"), 99).contains_text("|"), "cut to length, empty without Tammy, no | in the record");
	check(smmDCTChrysalisTextFrom(tammyPage(kChrysalis)) && !smmDCTChrysalisTextFrom(tammyPage(kIdle)), "the chrysalis text is recognised; Tammy's is not");

	SmmDCTVisit v = smmDCTJudgeFrom(tammyPage(kIdle), 1, 1, false, false);
	check(v.outcome == "visited" && v.stop == "" && v.said.contains_text("polishing"), "an ordinary visit: visited, nothing stops");
	v = smmDCTJudgeFrom(tammyPage(kIdle), 0, 0, false, false);
	check(v.outcome == "visited" && v.stop == "", "with no shard held, the same");
	v = smmDCTJudgeFrom(tammyPage(kIdle), 1, 0, false, false);
	check(v.outcome == "stopped" && v.stop.contains_text("took 1 shard(s) of Helletite"), "a shard lost stops later visits: " + v.stop);
	v = smmDCTJudgeFrom(tammyPage(kChrysalis), 1, 1, false, false);
	check(v.outcome == "stopped" && v.stop.contains_text("chrysalis"), "the chrysalis text stops them even if the count did not move");
	v = smmDCTJudgeFrom(tammyPage(kIdle), 1, 1, true, false);
	check(v.outcome == "stopped" && v.stop == "a fight opened", "a fight stops them");
	v = smmDCTJudgeFrom(tammyPage(kIdle), 1, 1, false, true);
	check(v.outcome == "stopped" && v.stop == "a choice opened", "a choice stops them");
	check(smmDCTJudgeFrom("", 1, 1, false, false).outcome == "no page" && smmDCTJudgeFrom("<html>Crimbo Island has gone</html>", 1, 1, false, false).outcome == "no Tammy",
		"no page or no Tammy is recorded for the day and stops nothing");
	check(smmDCTJudgeFrom("", 2, 3, false, false).stop == "", "a shard gained is not a loss");
	check(smmDCTJudgeFrom("<html><img alt=\"Tammy\" title=\"Tammy\"></html>", 1, 1, false, false).outcome == "no Tammy", "Tammy only in a tag (the island map) is not a visit");
	check(smmDCTChrysalisTextFrom("The chrysalis <b>calls out</b> to your\nshards of Helletite"), "the chrysalis text is found across tags and line breaks");

	// ready
	check(smmDCTReadyFrom(true, true, "", false, true, "") == "", "on, known, the event running, store accessible, no stop: ready");
	check(smmDCTReadyFrom(false, true, "", false, true, "").contains_text("crimboTammy is false"), "the switch stops it");
	check(smmDCTReadyFrom(true, false, "", false, true, "").contains_text("update it"), "an old KoLmafia stops it");
	check(smmDCTReadyFrom(true, true, "20270106", false, true, "").contains_text("over"), "storeClosed stops it");
	check(smmDCTReadyFrom(true, true, "", true, true, "").contains_text("crimboEventEnd"), "eventEnded stops it (#809)");
	check(smmDCTReadyFrom(true, true, "", false, false, "").contains_text("not accessible"), "inaccessible Demonic Store / island stops it (#809)");
	check(smmDCTReadyFrom(true, true, "", false, true, "20261226|the visit took 1 shard").contains_text("smm.crimbo.tammyStop"), "a recorded stop blocks every later visit");

	// the task
	check(smmDTaskIndex contains "crimbo.tammy", "crimbo.tammy is registered");
	SmmDTask t = smmDTasks[smmDTaskIndex["crimbo.tammy"]];
	check(t.phase == 2 && smmDTaskIndex["crimbo.tammy"] == smmDTaskIndex["crimbo.shop.early"] + 1, "phase 2, right after crimbo.shop.early: before the labyrinth, which needed a Tammy visit on Dec 16");
	check(t.mode_plan == "on" && t.mode_legacy == "off", "on in the plan profile (a free action, so no report-only night under rule 5.4), off in legacy");
	check(t.nobuy && !t.spends_turns && !t.repeatable && !smmDIsCriticalTask(t), "nobuy, no turns, once a day, not critical");
	check(t.ready_fn == "smmDCTReady" && t.done_fn == "smmDCTDone" && t.do_fn == "smmDCTRun", "its functions");
	check(smmDSettings contains "crimboTammy" && smmDSettings["crimboTammy"].fallback == "true", "smm.daily.crimboTammy defaults to true");

	// the visit against the stand-in
	boolean oldTest = smmDTestMode;
	smmDTestMode = true;
	smmDCTTestIo = "fxTammyIo";
	try {
		clear(smmDTestProps);
		fxNewDay("20261228:1:1");
		check(!smmDCTDone(), "not visited yet today");
		v = smmDCTVisitNow();
		check(v.outcome == "visited" && smmDCTDone() && smmDGet(kSmmDCTStopKey) == "" && smmDTaskProblem == "", "an ordinary day: visited once, done, no stop");
		check(smmDGet(kSmmDCTVisitKey).index_of("20261228:1:1|visited|Tammy") == 0, "the day's record holds the outcome and what she said: " + smmDGet(kSmmDCTVisitKey));
		check(count(fxCalls) == 5 && fxCalls[0] == "shards" && fxCalls[1] == "visit" && fxCalls[2] == "fight" && fxCalls[3] == "choice" && fxCalls[4] == "shards",
			"one request, counted on both sides; nothing else is sent");
		check(fxNoted("she says: Tammy"), "the journal line carries what she said");
		check(smmDCTReady() == "" || smmDCTReady().contains_text("update it"), "ready stays open (or the test KoLmafia lacks the shard): " + smmDCTReady());

		fxNewDay("20261229:1:1");
		check(!smmDCTDone(), "a new day is not done");
		fxShardsAfter = 0;
		v = smmDCTVisitNow();
		check(v.outcome == "stopped" && smmDGet(kSmmDCTStopKey).index_of("20261228|the visit took 1 shard") == 0, "a lost shard records the stop: " + smmDGet(kSmmDCTStopKey));
		check(smmDTaskProblem.contains_text("crimbo.tammy: the visit took") && fxNoted("ALERT"), "the task fails with an alert");
		check(smmDCTReady().contains_text("smm.crimbo.tammyStop") || smmDCTReady().contains_text("update it"), "and no later visit is ready");
		check(smmDCTDecisionLines()[2].contains_text("took 1 shard") && smmDCTDecisionLines()[1].contains_text("stopped"), "decisions shows the stop: " + smmDCTDecisionLines()[2]);

		clear(smmDTestProps);
		fxNewDay("20261230:1:1");
		fxChoice = true;
		fxLeaveOk = false;
		v = smmDCTVisitNow();
		check(fxCalled("leave") && v.stop.contains_text("a choice opened") && v.stop.contains_text("safe exit"), "a choice is left by a safe exit only, and a failed exit is said: " + v.stop);

		clear(smmDTestProps);
		fxNewDay("20261231:1:1");
		fxFight = true;
		v = smmDCTVisitNow();
		check(!fxCalled("choice") && !fxCalled("leave") && v.stop == "a fight opened", "a fight is not treated as a choice");

		clear(smmDTestProps);
		fxNewDay("20270101:1:1");
		string [int] lines = smmDCTDecisionLines();
		check(lines[1] == "last visit: none recorded" && lines[2].contains_text("stopped: no") && lines[2].contains_text("never visited"), "decisions with nothing recorded: " + lines[1] + " | " + lines[2]);

		// #809: live smmDCTReady() guards on smmDCEventEnded() and store accessibility (no dead URL / tammyStop)
		clear(smmDTestProps);
		fxNewDay("20270106:1:1");
		smmDTestProps["smm.daily.crimboEventEnd"] = "20200101";
		check(smmDCTReady().contains_text("crimboEventEnd") || smmDCTReady().contains_text("update it"),
			"smmDCTReady() blocks when smmDCEventEnded() is true: " + smmDCTReady());
		smmDTestProps["smm.daily.crimboEventEnd"] = "20991231";
		smmDCTTestStoreAccessible = 0;
		check(smmDCTReady().contains_text("not accessible") || smmDCTReady().contains_text("update it"),
			"smmDCTReady() blocks when A Demonic Store is inaccessible: " + smmDCTReady());
		check(!fxCalled("visit") && smmDGet(kSmmDCTStopKey) == "" && smmDTaskProblem == "",
			"inaccessible island skips cleanly without visiting or tripping tammyStop");
		smmDCTTestStoreAccessible = 1;
		smmDTestProps[kSmmDCStoreClosedKey] = "20270106";
		check(smmDCTReady().contains_text("smm.crimbo.storeClosed 20270106") || smmDCTReady().contains_text("update it"),
			"smmDCTReady() blocks when storeClosed is recorded: " + smmDCTReady());
	} finally {
		smmDCTTestStoreAccessible = -1;
		smmDTestMode = oldTest;
		smmDCTTestIo = "";
		smmDTestEpoch = "";
	}

	// the tiny-plastic hold (plan 3.4): this year's are held out of every sale path
	check(smmSpendCrimboTinyPlasticFrom("tiny plastic Demon Torturer", 12458) && smmSpendCrimboTinyPlasticFrom("tiny plastic Damned Soul", 12459),
		"the two Crimbo 2026 tiny plastics KoLmafia knows are held");
	check(smmSpendCrimboTinyPlasticFrom("Tiny Plastic advent figure", 12600), "a later advent door's tiny plastic is held by its number, whatever its name");
	check(!smmSpendCrimboTinyPlasticFrom("tiny plastic seal clubber", 963) && !smmSpendCrimboTinyPlasticFrom("tiny plastic Hellion", 2931)
		&& !smmSpendCrimboTinyPlasticFrom("tiny plastic skeleton skull", 12145), "class figurines, PirateRealm's Hellion and last year's skeleton are not");
	check(!smmSpendCrimboTinyPlasticFrom("shard of Helletite", 12463) && !smmSpendCrimboTinyPlasticFrom("plastic tiny thing", 12500), "only items named tiny plastic");
	for tpId from 12458 to 12462 {
		item tp = tpId.to_item();
		if (tp != $item[none]) check(smmSpendCrimboSellBlocked(tp), "tiny plastic " + tp + " (" + tpId + ") is blocked from portfolio selling");
	}
	check(!smmSpendCrimboSellBlocked($item[tiny plastic seal clubber]) && !smmSpendCrimboSellBlocked($item[seal tooth]), "nor does the hold reach other items");
	boolean storeListsPlastic = false;
	foreach i, name in smmDCItemNames() if (name.to_lower_case().contains_text("tiny plastic")) storeListsPlastic = true;
	check(!storeListsPlastic, "crimbo.store's item list has no tiny plastic, so it never lists one");

	if (failures == 0) print("PASS smmDailyCrimboTammyTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboTammyTest: " + failures + " of " + checks);
}
