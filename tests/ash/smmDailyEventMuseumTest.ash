// Offline tests for daily active-event Museum ranking refresh (event.museum, #785).
// Logged out: no network requests, no real preferences written.

import <smmDailyTasks.ash>

int checks;
int failures;
void check(boolean ok, string why) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL: " + why, "red");
	}
}
void same(string got, string want, string why) {
	check(length(got) == length(want) && got.index_of(want) == 0, why + ": got '" + got + "', want '" + want + "'");
}

boolean hasLine(string task, string text) {
	foreach i, line in smmDJournal
		if (line.task == task && line.note.contains_text(text)) return true;
	return false;
}

void newDay(string epoch) {
	smmDTestEpoch = epoch;
	// Clear only the journal line counter (as rollover does); callers that test
	// epoch scoping intentionally keep kSmmDEMDoneKey and kSmmDEMCheckedKey.
	remove smmDTestProps["_smm.daily.journalLines"];
	smmDJournalLoaded = false;
	smmDJournalEpoch = "";
	clear(smmDJournal);
	map_to_file(smmDJournal, smmDJournalOverride);
	map_to_file(smmDJournal, smmDJournalArchiveFile(epoch));
}

// Fetch/probe fixture state.
int fxFetchCount;
string fxFetchedIds;
boolean [int] fxFailIds;
boolean fxFailAll;
int fxProbeCount;
boolean fxProbeResult;

boolean fxFetch(item it) {
	fxFetchCount += 1;
	fxFetchedIds += (fxFetchedIds == "" ? "" : ",") + it.to_int();
	if (fxFailAll || (fxFailIds contains it.to_int())) return false;
	return true;
}

boolean fxProbe() {
	fxProbeCount += 1;
	return fxProbeResult;
}

void resetFx() {
	fxFetchCount = 0;
	fxFetchedIds = "";
	clear(fxFailIds);
	fxFailAll = false;
	fxProbeCount = 0;
	fxProbeResult = false;
	smmDTaskProblem = "";
}

void setItems(item [int] items) {
	clear(smmDEMTestItems);
	foreach i, it in items smmDEMTestItems[i] = it;
	smmDEMTestItemsOverride = true;
}

boolean listContainsItem(item [int] items, item want) {
	foreach i, it in items if (it == want) return true;
	return false;
}

boolean listContainsName(string [int] names, string want) {
	string target = want.to_lower_case();
	foreach i, nm in names if (nm.to_lower_case() == target) return true;
	return false;
}

void main() {
	boolean savedTestMode = smmDTestMode;
	string savedEpoch = smmDTestEpoch;
	string savedJournal = smmDJournalOverride;
	boolean savedForceDry = smmDForceDry;
	boolean savedReadOnly = smmDReadOnly;
	boolean savedItemsOverride = smmDEMTestItemsOverride;
	boolean savedLoggedIn = smmDEMTestLoggedIn;
	string savedFetch = smmDEMTestFetch;
	string savedProbe = smmDEMTestProbe;
	SmmMuseumGoal [item] savedGoals;
	foreach k, v in smmMuseumGoals savedGoals[k] = v;

	smmDTestMode = true;
	smmDJournalOverride = "smm-daily-event-museum-test.txt";
	smmDEMTestFetch = "fxFetch";
	smmDEMTestProbe = "";
	smmDEMTestLoggedIn = true;
	smmDForceDry = false;
	smmDReadOnly = false;

	try {
		// 1. Task registration and Phase 0 ordering
		check(smmDTaskIndex contains "event.museum", "event.museum is registered");
		SmmDTask t = smmDTasks[smmDTaskIndex["event.museum"]];
		check(t.phase == 0, "event.museum is in Phase 0");
		check(smmDTaskIndex["ask.fax"] < smmDTaskIndex["crimbo.notice"], "ask.fax stays before crimbo.notice");
		check(smmDTaskIndex["ask.crimbo"] < smmDTaskIndex["crimbo.notice"], "ask.crimbo stays before crimbo.notice");
		check(smmDTaskIndex["event.museum"] == smmDTaskIndex["crimbo.notice"] + 1, "event.museum sits right after crimbo.notice");
		check(smmDTaskIndex["event.museum"] < smmDTaskIndex["store.open"], "event.museum runs before store.open");
		check(t.nobuy && t.repeatable && !t.spends_turns && !smmDIsCriticalTask(t), "event.museum is nobuy, repeatable, free, and non-critical");
		check(t.done_fn == "" && t.ready_fn == "smmDTEventMuseumReady" && t.do_fn == "smmDTEventMuseum", "event.museum callbacks");
		same(t.mode_legacy, "off", "event.museum mode_legacy is off");
		same(t.mode_plan, "on", "event.museum mode_plan is on");
		check(smmDCapacityLockAllowsTask("event.museum"), "event.museum is allowed under the capacity lock");

		// 2. Active vs ended event readiness (explicit crimboEventEnd so tests never rot)
		clear(smmDTestProps);
		smmDEMTestItemsOverride = false;
		smmDSet("smm.daily.runner", "true");
		smmDSet("smm.daily.crimboEventEnd", "20991231");
		newDay("20261229:231:1");
		item [int] activeItems = smmEventMuseumItems();
		check(count(activeItems) > 0, "active Crimbo 2026 event returns displayable items: " + count(activeItems));
		same(smmDTEventMuseumReady(), "", "ready when event active, logged in, Museum enabled, not yet refreshed today");

		smmDSet("smm.daily.crimboEventEnd", "20200101");
		check(count(smmEventMuseumItems()) == 0, "ended event (date) returns empty item list");
		check(smmDTEventMuseumReady().contains_text("no active event items"), "ended event (date) is not ready");

		smmDSet("smm.daily.crimboEventEnd", "20991231");
		smmDSet(kSmmDCStoreClosedKey, "20270108");
		check(count(smmEventMuseumItems()) == 0, "ended event (store closed) returns empty item list");
		check(smmDTEventMuseumReady().contains_text("no active event items"), "ended event (store closed) is not ready");
		smmDSet(kSmmDCStoreClosedKey, "");

		smmDSet("smm.IR.museum", "false");
		check(smmDTEventMuseumReady().contains_text("disabled"), "Museum disabled is not ready");
		remove smmDTestProps["smm.IR.museum"];

		smmDEMTestLoggedIn = false;
		same(smmDTEventMuseumReady(), "logged out", "logged out is not ready");
		smmDEMTestLoggedIn = true;

		// 3. Full Crimbo 2026 item union & separation from smmSpendCrimboItemNames()
		string [int] sellNames = smmSpendCrimboItemNames();
		check(count(sellNames) == 105, "smmSpendCrimboItemNames() keeps its 105 selling-scope items: " + count(sellNames));
		boolean sellHasPlastic = false;
		foreach i, nm in sellNames if (nm.to_lower_case().contains_text("tiny plastic")) sellHasPlastic = true;
		check(!sellHasPlastic, "smmSpendCrimboItemNames() contains no tiny plastics");
		foreach i, nm in smmDCAdventItemNames() {
			check(!listContainsName(sellNames, nm), "smmSpendCrimboItemNames() excludes Advent item: " + nm);
		}
		check(count(smmDCAdventItemNames()) == 4, "exactly 4 Advent Calendar items registered");

		string [int] refreshNames = smmDCEventMuseumNames();
		boolean [string] seenNames;
		boolean dupName = false;
		foreach i, nm in refreshNames {
			string k = nm.to_lower_case();
			if (seenNames contains k) dupName = true;
			seenNames[k] = true;
		}
		check(!dupName, "smmDCEventMuseumNames() has no duplicate names");
		foreach i, nm in sellNames
			check(listContainsName(refreshNames, nm), "union includes selling item: " + nm);
		foreach i, nm in smmDCAdventItemNames()
			check(listContainsName(refreshNames, nm), "union includes Advent item: " + nm);
		foreach i, nm in split_string("tiny plastic Demon Torturer,tiny plastic Damned Soul,tiny plastic Hole to Hell,tiny plastic Helletite chrysalis,tiny plastic demonic Abuela", ",") {
			item tp = smmDCItem(nm);
			if (tp != $item[none]) {
				check(listContainsName(refreshNames, nm), "union includes Crimbo 2026 tiny plastic: " + nm);
				if (is_displayable(tp)) check(listContainsItem(activeItems, tp), "activeItems includes displayable tiny plastic: " + nm);
			}
		}
		check(!listContainsName(refreshNames, "tiny plastic seal clubber"), "union excludes older non-Crimbo-2026 tiny plastic");
		foreach i, nm in smmDCAdventItemNames() {
			item adv = smmDCItem(nm);
			if (adv != $item[none] && smmMuseumDisplayable(adv))
				check(listContainsItem(activeItems, adv), "activeItems includes permanent displayable Advent item: " + nm);
			if (adv != $item[none] && smmMuseumItemExpiring(adv))
				check(!listContainsItem(activeItems, adv), "activeItems excludes expiring Advent item: " + nm);
		}
		boolean allDisplayable = true;
		boolean [int] seenIds;
		boolean dupId = false;
		foreach i, it in activeItems {
			if (!smmMuseumDisplayable(it)) allDisplayable = false;
			if (seenIds contains it.to_int()) dupId = true;
			seenIds[it.to_int()] = true;
		}
		check(allDisplayable && !dupId, "every active event Museum item is permanent, displayable, and unique");

		// 4. smmMuseumDisplayable filtering (excludes quest/rollover/perishable) & test seam override
		item [int] rawMix;
		rawMix[0] = $item[seal tooth];
		rawMix[1] = $item[none];
		rawMix[2] = $item[Spooky Temple map]; // quest item: not displayable
		rawMix[3] = $item[seal tooth];        // duplicate
		rawMix[4] = $item[hermit permit];
		item sweater = "eye-crossing Crimbo sweater".to_item();
		if (sweater != $item[none]) rawMix[5] = sweater; // perishable Crimbo item: excluded (#824)
		item [int] filtered = smmDEMFilterDisplayable(rawMix);
		check(count(filtered) == 2 && filtered[0] == $item[seal tooth] && filtered[1] == $item[hermit permit],
			"smmDEMFilterDisplayable keeps only unique permanent displayable items");
		setItems(rawMix);
		item [int] overridden = smmEventMuseumItems();
		check(count(overridden) == 2 && overridden[0] == $item[seal tooth] && overridden[1] == $item[hermit permit],
			"smmEventMuseumItems() filters overridden test items through smmMuseumDisplayable");

		// 5. Once-per-epoch idempotency
		clear(smmDTestProps);
		smmDSet("smm.daily.runner", "true");
		newDay("20261230:231:1");
		item [int] three = {0: $item[seal tooth], 1: $item[hermit permit], 2: $item[helmet turtle]};
		setItems(three);
		resetFx();
		smmDRun("event.museum");
		check(fxFetchCount == 3, "first run fetches all 3 items: " + fxFetchCount);
		same(smmDGet(kSmmDEMDoneKey), smmDEpoch(), "done key set to epoch after full pass");
		check(smmDTaskProblem == "", "no task problem on clean pass");
		check(hasLine("event.museum", "refreshed 3, skipped 0, failed 0 of 3 items"), "NOTE summary logs refreshed/skipped/failed");
		check(smmDTEventMuseumReady().contains_text("already refreshed today"), "ready reports already refreshed today");

		resetFx();
		smmDRun("event.museum");
		smmDTEventMuseum();
		check(fxFetchCount == 0, "second run same epoch makes zero fetches");

		// 6. Mid-pass same-day resume vs next-day rollover full refresh
		clear(smmDTestProps);
		smmDSet("smm.daily.runner", "true");
		newDay("20261231:231:1");
		item [int] four = {0: $item[seal tooth], 1: $item[hermit permit], 2: $item[helmet turtle], 3: $item[spices]};
		setItems(four);
		boolean [int] seedChecked;
		seedChecked[$item[seal tooth].to_int()] = true;
		seedChecked[$item[hermit permit].to_int()] = true;
		smmDSet(kSmmDEMCheckedKey, smmDEMFormatChecked(smmDEpoch(), seedChecked));
		resetFx();
		smmDRun("event.museum");
		check(fxFetchCount == 2, "mid-pass resume fetches only the 2 remaining items: " + fxFetchCount);
		same(fxFetchedIds, $item[helmet turtle].to_int() + "," + $item[spices].to_int(), "resume skips already-checked IDs");
		check(hasLine("event.museum", "refreshed 2, skipped 2, failed 0 of 4 items"), "resume summary counts skipped items");
		same(smmDGet(kSmmDEMDoneKey), smmDEpoch(), "resume marks epoch complete once remaining items finish");

		// Rollover: advance epoch WITHOUT clearing smmDTestProps
		newDay("20270101:231:1");
		same(smmDTEventMuseumReady(), "", "after rollover, epoch-scoped gate makes event.museum ready again");
		check(count(smmDEMCheckedSetFrom(smmDGet(kSmmDEMCheckedKey), smmDEpoch())) == 0, "prior epoch checked IDs are ignored after rollover");
		resetFx();
		smmDRun("event.museum");
		check(fxFetchCount == 4, "after rollover, all 4 items are refreshed again: " + fxFetchCount);
		check(hasLine("event.museum", "refreshed 4, skipped 0, failed 0 of 4 items"), "next-day summary has skipped 0");

		// Pure parser edge cases
		check(count(smmDEMCheckedSetFrom("20270101:231:1|10,bad,-5,0,20,", "20270101:231:1")) == 2, "checked parser ignores malformed/non-positive entries");
		check(smmDEMFormatChecked("", seedChecked) == "", "empty epoch formats empty checked string");
		boolean [int] emptyChecked;
		check(smmDEMFormatChecked("20270101:231:1", emptyChecked) == "", "empty checked set formats empty string");

		// 7. smmMuseumGoals invalidation on success; untouched on failure
		clear(smmDTestProps);
		smmDSet("smm.daily.runner", "true");
		newDay("20270102:231:1");
		setItems(three);
		SmmMuseumGoal stale;
		stale.known = true;
		stale.first = 999;
		smmMuseumGoals[$item[seal tooth]] = stale;
		smmMuseumGoals[$item[hermit permit]] = stale;
		resetFx();
		fxFailIds[$item[hermit permit].to_int()] = true;
		smmDTEventMuseum();
		check(!(smmMuseumGoals contains $item[seal tooth]), "successful fetch invalidates smmMuseumGoals entry");
		check((smmMuseumGoals contains $item[hermit permit]) && smmMuseumGoals[$item[hermit permit]].first == 999,
			"failed fetch leaves smmMuseumGoals entry untouched");
		same(smmDGet(kSmmDEMDoneKey), smmDEpoch(), "single non-outage failure still finishes pass");
		check(!hasLine("event.museum", "stopped early") && hasLine("event.museum", "refreshed 2, skipped 0, failed 1 of 3 items"),
			"single failure logs refreshed/failed summary without stopping early");

		// 8a. Consecutive-failure soft stop on outage (does not mark day complete; resumes later)
		clear(smmDTestProps);
		smmDSet("smm.daily.runner", "true");
		newDay("20270103:231:1");
		item [int] eight = {
			0: $item[seal tooth], 1: $item[hermit permit], 2: $item[helmet turtle], 3: $item[spices],
			4: $item[meat paste], 5: $item[disco ball], 6: $item[mariachi hat], 7: $item[turtle totem]
		};
		setItems(eight);
		resetFx();
		for i from 2 to 7 fxFailIds[eight[i].to_int()] = true;
		smmDEMTestProbe = ""; // outage: probe returns false
		smmDRun("event.museum");
		check(fxFetchCount == 7, "outage stops after 2 successes + 5 consecutive failures (7 total): " + fxFetchCount);
		check(smmDTaskProblem == "", "outage stop is soft (no task problem or abort)");
		same(smmDGet(kSmmDEMDoneKey), "", "outage stop does NOT mark day complete");
		same(smmDGet("_smm.daily.failed.event.museum"), "", "outage stop does NOT mark task failed");
		same(smmDGet("_smm.daily.error.event.museum"), "", "outage stop leaves no completion error");
		boolean [int] afterOutage = smmDEMCheckedSetFrom(smmDGet(kSmmDEMCheckedKey), smmDEpoch());
		check(count(afterOutage) == 2 && (afterOutage contains eight[0].to_int()) && (afterOutage contains eight[1].to_int()),
			"checked set retains only the 2 succeeded items after outage");
		check(hasLine("event.museum", "refreshed 2, skipped 0, failed 5 of 8 items, remaining 1") && hasLine("event.museum", "stopped early"),
			"outage summary reports stopped early and remaining count");

		// Rerun same day after outage clears: skips first 2, finishes remaining 6
		resetFx();
		smmDRun("event.museum");
		check(fxFetchCount == 6, "post-outage rerun fetches only remaining 6 items: " + fxFetchCount);
		check(hasLine("event.museum", "refreshed 6, skipped 2, failed 0 of 8 items"), "post-outage rerun summary");
		same(smmDGet(kSmmDEMDoneKey), smmDEpoch(), "post-outage rerun marks day complete");

		// 8b. Small-tail total outage (failed < 5, refreshed == 0, probe false)
		clear(smmDTestProps);
		smmDSet("smm.daily.runner", "true");
		newDay("20270104:231:1");
		item [int] two = {0: $item[seal tooth], 1: $item[hermit permit]};
		setItems(two);
		resetFx();
		fxFailAll = true;
		smmDEMTestProbe = "";
		smmDRun("event.museum");
		check(fxFetchCount == 2, "small list attempts both items before post-loop probe");
		same(smmDGet(kSmmDEMDoneKey), "", "small-tail total outage does NOT mark day complete");
		check(hasLine("event.museum", "stopped early"), "small-tail outage summary notes early stop");

		// 8c. Clustered unknown items when Museum is UP (probe returns true)
		clear(smmDTestProps);
		smmDSet("smm.daily.runner", "true");
		newDay("20270105:231:1");
		setItems(eight);
		resetFx();
		for i from 0 to 5 fxFailIds[eight[i].to_int()] = true; // 6 clustered unknown items
		smmDEMTestProbe = "fxProbe";
		fxProbeResult = true;
		smmDRun("event.museum");
		check(fxProbeCount == 1, "liveness probe ran once at 5 consecutive failures: " + fxProbeCount);
		check(fxFetchCount == 8, "clustered unknown items do NOT trip outage stop when Museum is up: " + fxFetchCount);
		same(smmDGet(kSmmDEMDoneKey), smmDEpoch(), "pass completes normally when Museum is up despite clustered unknown items");
		check(!hasLine("event.museum", "stopped early") && hasLine("event.museum", "refreshed 2, skipped 0, failed 6 of 8 items"),
			"clustered-unknown summary records failures without early stop");

		// 9. Zero network calls in dry, readOnly, logged out, and disabled modes
		clear(smmDTestProps);
		smmDSet("smm.daily.runner", "true");
		newDay("20270106:231:1");
		setItems(three);
		smmDForceDry = true;
		resetFx();
		smmDRun("event.museum");
		check(fxFetchCount == 0 && fxProbeCount == 0 && smmDGet(kSmmDEMDoneKey) == "" && smmDGet(kSmmDEMCheckedKey) == "",
			"dry mode makes zero fetches and writes no prefs");
		smmDForceDry = false;

		smmDReadOnly = true;
		resetFx();
		smmDTEventMuseum();
		check(fxFetchCount == 0 && fxProbeCount == 0 && smmDGet(kSmmDEMDoneKey) == "" && smmDGet(kSmmDEMCheckedKey) == "",
			"readOnly mode makes zero fetches and writes no prefs");
		smmDReadOnly = false;

		smmDEMTestLoggedIn = false;
		resetFx();
		smmDRun("event.museum");
		smmDTEventMuseum();
		check(fxFetchCount == 0 && fxProbeCount == 0 && smmDGet(kSmmDEMDoneKey) == "" && smmDGet(kSmmDEMCheckedKey) == "",
			"logged out makes zero fetches and writes no prefs");
		smmDEMTestLoggedIn = true;

		smmDSet("smm.IR.museum", "false");
		resetFx();
		smmDRun("event.museum");
		smmDTEventMuseum();
		check(fxFetchCount == 0 && fxProbeCount == 0 && smmDGet(kSmmDEMDoneKey) == "" && smmDGet(kSmmDEMCheckedKey) == "",
			"smm.IR.museum=false makes zero fetches and writes no prefs");

		// 10. Source invariants
		string eventSrc = file_to_buffer("scripts/smmDailyEventMuseum.ash").to_string();
		check(eventSrc.contains_text("smmMuseumFetch(it)") && eventSrc.contains_text("smmDRequireEpoch(epoch)"),
			"smmDailyEventMuseum.ash uses smmMuseumFetch and smmDRequireEpoch");
		string closeSrc = file_to_buffer("scripts/smmDailyCrimboClose.ash").to_string();
		check(closeSrc.contains_text("void smmDCCRefreshRankings(") && closeSrc.contains_text("smmDCCRefreshRankings(task)"),
			"smmDailyCrimboClose.ash keeps smmDCCRefreshRankings() for close-day top-ups");
	} finally {
		smmDEMTestItemsOverride = savedItemsOverride;
		clear(smmDEMTestItems);
		smmDEMTestLoggedIn = savedLoggedIn;
		smmDEMTestFetch = savedFetch;
		smmDEMTestProbe = savedProbe;
		smmDForceDry = savedForceDry;
		smmDReadOnly = savedReadOnly;
		smmDJournalOverride = savedJournal;
		smmDJournalLoaded = false;
		smmDJournalEpoch = "";
		clear(smmDJournal);
		clear(smmMuseumGoals);
		foreach k, v in savedGoals smmMuseumGoals[k] = v;
		clear(smmDTestProps);
		smmDTestEpoch = savedEpoch;
		smmDTestMode = savedTestMode;
	}

	if (failures == 0) print("PASS smmDailyEventMuseumTest: " + checks + " checks");
	else print("FAILED smmDailyEventMuseumTest: " + failures + " of " + checks + " checks", "red");
}
