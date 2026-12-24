// Offline tests for the smmDaily engine. Run by tests/smmdaily-tests.sh in a
// logged-out KoLmafia: nothing here needs the game.

import <smmDailyCore.ash>

int checks;
int failures;

void check(boolean ok, string what) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL: " + what, "red");
	}
}

void same(string got, string want, string what) {
	// ASH's == is case-sensitive in r29462 (checked 2026-12-10); this also shows both strings on failure
	check(length(got) == length(want) && got.index_of(want) == 0, what + ": got '" + got + "', want '" + want + "'");
}

// --- stub tasks ------------------------------------------------------------

int [string] ran;
boolean neverDone;
string notReady;
string stopAfter;
boolean critFail;
boolean garboFail;
boolean garboFenceFail;
boolean leaveEncounter;

void stubA() { ran["a"] += 1; if (leaveEncounter) smmDTestInEncounter = true; }
void stubB() { ran["b"] += 1; }
void stubC() { ran["c"] += 1; }
boolean stubCDone() { return !neverDone && ran["c"] > 0; }
void stubP1Bad() { ran["p1bad"] += 1; boolean unused = smmDCommandResult("phase1 fixture", false); }
void stubCrit() { ran["crit"] += 1; if (critFail) { boolean unused = smmDCommandResult("critical fixture", false); } }
void stubD() { ran["d"] += 1; }
string stubDReady() { return notReady; }
void stubE() { ran["e"] += 1; if (stopAfter != "") smmDStopRun = stopAfter; }
void stubM() { ran["m"] += 1; }
void stubGarbo() {
	ran["garbo"] += 1;
	if (garboFail) {
		boolean unused = smmDCommandResult("garbo fixture", false);
		smmDStopRun = "garbo did not finish; smmdaily run starts it again"; // as smmDTGarboRun does
	}
	if (garboFenceFail) smmDStopRun = "fenced items remain unreconciled; resolve them before continuing";
}
void stubR() { ran["r"] += 1; }
boolean closeFail;
void stubClose() { ran["close"] += 1; if (closeFail) { boolean unused = smmDCommandResult("close fixture", false); } }
void stubCloseAfter() { ran["closeafter"] += 1; }
void stubCritShort() { ran["critshort"] += 1; }
boolean stubNeverDone() { return false; }
boolean stubAlready() { return true; }
void stubF() { ran["f"] += 1; }
void stubCommandFailure() { ran["bad"] += 1; boolean unused = smmDCommandResult("fixture command", false); }
void stubFreeNew() { ran["g.new"] += 1; }
void stubPaidOld() { ran["g.old"] += 1; }
string buyingSeen;
boolean ownFenceExternalSeen;
boolean otherFenceExternalSeen;
boolean anyFenceExternalSeen;
void stubNoBuy() {
 ran["nb"] += 1;
 buyingSeen = smmDGet("autoSatisfyWithMall") + "," + smmDGet("autoSatisfyWithNPCs") + "," + smmDGet("autoSatisfyWithCoinmasters") + "," + smmDGet("autoBuyPriceLimit");
 ownFenceExternalSeen = smmDBuyFenceExternalFor("t.nb");
 otherFenceExternalSeen = smmDBuyFenceExternalFor("other.task");
 anyFenceExternalSeen = smmDBuyFenceExternalFor("");
}

void addStub(int phase, string id, string ready_fn, string done_fn, string do_fn, string legacy_fn, string flags, string mode_legacy, string mode_plan) {
	SmmDTask t = smmDNewTask(id, phase, "stub " + id);
	t.ready_fn = ready_fn;
	t.done_fn = done_fn;
	t.do_fn = do_fn;
	t.legacy_fn = legacy_fn;
	t.spends_turns = flags.contains_text("turns");
	t.on_is_free = flags.contains_text("on-free");
	t.museum = flags.contains_text("museum");
	t.repeatable = flags.contains_text("repeat");
	t.nobuy = flags.contains_text("nobuy");
	t.critical = flags.contains_text("critical");
	t.mode_legacy = mode_legacy;
	t.mode_plan = mode_plan;
	smmDRegister(t);
}

// A new day on the runner machine, nothing done, empty journal.
void fresh() {
	clear(smmDTestProps);
	clear(ran);
	clear(smmDJournal);
	smmDJournalLoaded = true;
	smmDJournalWrite();
	smmDForceDry = false;
 smmDTestRejectJournalWrite = false;
	smmDTestPreflightProblem = "";
	smmDTestInEncounter = false;
	neverDone = false;
	notReady = "";
	stopAfter = "";
	critFail = false;
	closeFail = false;
	garboFail = false;
	garboFenceFail = false;
	leaveEncounter = false;
	smmDSet("smm.daily.profile", "legacy"); // fixtures explicitly exercise the legacy modes
	smmDSet("smm.daily.runner", "true");
	smmDSet("smm.daily.garboLeaveTurns", "-1"); // logged out there are 0 adventures; don't let that block turn tasks
}

int journalCount(string task, string event) {
	int n = 0;
	foreach seq, line in smmDJournal if (line.task == task && line.event == event) n += 1;
	return n;
}

void testSettings() {
	fresh();
	same(smmDSetting("museumTurns"), "100", "default setting");
	smmDSet("smm.daily.museumTurns", "40");
	check(smmDSettingInt("museumTurns") == 40, "explicit setting wins");
	smmDSet("smm.daily.museumTurns", "1OO");
	check(smmDSettingInt("museumTurns") == 100, "a setting that is not a whole number falls back to its declared default");
	smmDSet("smm.daily.museumTurns", "99999999999999999999");
	check(smmDSettingInt("museumTurns") == 100, "a number too large for an int falls back to its default");
	smmDSet("smm.daily.museumTurns", "40");
	smmDSet("smm.daily.dryRun", "True");
	check(smmDSettingBool("dryRun"), "a capitalised True still reads as true");
	smmDSet("smm.daily.dryRun", "yes please");
	check(!smmDSettingBool("dryRun"), "a value that is not true or false falls back to the default");
	smmDSet("smm.daily.dryRun", "false");
	check(!smmDSettingBool("dryRun"), "boolean default");
	check(smmDSettingBool("garboAutoConfirm"), "approved unattended garbo defaults are enabled by default");
	smmDSet("smm.daily.garboAutoConfirm", "false");
	check(!smmDSettingBool("garboAutoConfirm"), "an explicit interactive override remains available");
	check(smmDSettingBool("garboNoDiet"), "D2 single diet owner: garboNoDiet is enabled by default");
	smmDSet("smm.daily.garboNoDiet", "false");
	check(!smmDSettingBool("garboNoDiet"), "an explicit garboNoDiet=false override remains available");
	same(smmDSetting("noSuchSetting"), "", "unknown setting is empty");
	foreach name, s in smmDSettings check(s.about != "", "setting " + name + " has a description");
}

void testModes() {
	fresh();
	SmmDTask b = smmDTasks[smmDTaskIndex["t.b"]];
	same(smmDConfiguredMode(b), "legacy", "legacy profile default");
	smmDSet("smm.daily.profile", "plan");
	same(smmDConfiguredMode(b), "off", "plan profile default");
	smmDSet("smm.daily.task.t.b", "on");
	same(smmDConfiguredMode(b), "on", "explicit task mode wins");
	smmDSet("smm.daily.task.t.b", "sometimes");
	same(smmDConfiguredMode(b), "off", "an invalid task mode is ignored");
	smmDSet("smm.daily.profile", "legacy");
	smmDSet("smm.daily.task.t.b", "");

	same(smmDMode(b), "legacy", "runner runs for real");
	smmDSet("smm.daily.runner", "false");
	same(smmDMode(b), "dry", "not the runner: dry");
	smmDSet("smm.daily.runner", "true");
	smmDSet("smm.daily.dryRun", "true");
	same(smmDMode(b), "dry", "smm.daily.dryRun: dry");
	smmDSet("smm.daily.task.t.b", "off");
	same(smmDMode(b), "off", "off stays off in a dry run");

	SmmDTask a = smmDTasks[smmDTaskIndex["t.a"]];
	same(smmDFunctionFor(a, "on"), "stubA", "on runs the new function");
	same(smmDFunctionFor(a, "legacy"), "stubA", "legacy falls back to the new function when there is no old one");
	same(smmDFunctionFor(b, "on"), "stubB", "on falls back to the old function when there is no new one");
	same(smmDFunctionFor(b, "dry"), "", "dry runs nothing");
}

void testRunOnceAndResume() {
	fresh();
	smmDRun("");
	check(ran["a"] == 1, "a ran");
	check(ran["b"] == 1, "b ran (legacy)");
	check(ran["c"] == 1, "c ran");
	check(ran["d"] == 1, "d ran");
	check(ran["e"] == 1, "e ran");
	check(ran["r"] == 1, "repeatable ran");
	check(ran["f"] == 0, "a task the game says is done does not run");
	check(journalCount("t.f", "DONE") == 1, "and is journaled as DONE");
	check(journalCount("t.a", "BEGIN") == 1 && journalCount("t.a", "END") == 1, "a has BEGIN and END");
	same(smmDJournalOpenTask(), "", "no task left open");
	same(smmDGet("smm.daily.active"), "", "run lock released");

	smmDRun("");
	check(ran["a"] == 1 && ran["b"] == 1 && ran["c"] == 1 && ran["e"] == 1, "finished tasks do not run again");
	check(ran["r"] == 2, "a repeatable task runs on every run");
	check(journalCount("t.f", "DONE") == 1, "DONE is journaled once");
}

void testNotReadyAndOff() {
	fresh();
	notReady = "not today";
	smmDSet("smm.daily.task.t.b", "off");
	smmDRun("");
	check(ran["d"] == 0, "a task that is not ready does not run");
	check(journalCount("t.d", "SKIP") == 1, "and is journaled as SKIP");
	check(ran["b"] == 0 && journalCount("t.b", "BEGIN") == 0, "an off task leaves no trace");
	notReady = "";
	smmDRun("");
	check(ran["d"] == 1, "it runs once it is ready");
}

void testAttempts() {
	fresh();
	neverDone = true;
	smmDRun("t.c");
 check(smmDCompletionProblem().contains_text("unfinished task t.c"), "a returned task with a false postcondition prevents complete-day reporting");
	same(smmDGet("_smm.daily.failed.t.c"), "", "first unfinished attempt does not mark failed yet");
	same(smmDGet("_smm.daily.haltKind"), "", "non-critical unfinished task sets no haltKind");
	smmDRun("t.c");
	check(ran["c"] == 2, "a task whose done-test stays false is tried twice");
	check(journalCount("t.c", "FAIL") == 1, "it is journaled as FAIL immediately once maxAttempts is reached");
	same(smmDGet("_smm.daily.failed.t.c"), smmDEpoch(), "and marked failed for today without needing a third run");
	smmDRun("t.c");
	check(ran["c"] == 2, "and not a third time");
	check(journalCount("t.c", "FAIL") == 1, "FAIL is journaled once");
	smmDRun("");
	check(ran["c"] == 2 && ran["a"] == 1 && ran["e"] == 1, "a failed task blocks only itself");
	check(smmDTaskStatus(smmDTasks[smmDTaskIndex["t.c"]]).starts_with("FAILED"), "status says FAILED");
	// what 'smmdaily retry' does
	smmDRetry("t.c");
	neverDone = false;
	ran["c"] = 0;
	smmDRun("t.c");
	check(ran["c"] == 1, "retry lets it run again");
	check(smmDTaskDone(smmDTasks[smmDTaskIndex["t.c"]]), "and finish");
 same(smmDGet("_smm.daily.error.t.c"), "", "successful retry clears the postcondition error");
}

void testStops() {
	fresh();
	smmDSet("smm.daily.halt", "t.a");
	smmDRun("");
	check(ran["a"] == 1 && ran["b"] == 0, "smm.daily.halt stops after the named task");
	same(smmDGet("smm.daily.halt"), "", "and clears itself");
	check(journalCount("t.a", "STOP") == 1, "the halt is journaled");
	same(smmDGet("_smm.daily.haltKind"), "HALT", "smm.daily.halt classifies haltKind as HALT");

	stopAfter = "stub asked to stop";
	smmDRun("");
	check(ran["e"] == 1 && ran["r"] == 0, "a task can stop the run after itself");
	check(journalCount("t.e", "STOP") == 1, "the stop is journaled");
	same(smmDGet("_smm.daily.haltKind"), "TASK_STOP", "a task's own stop is TASK_STOP, not an operator HALT");
	same(smmDGet("smm.daily.active"), "", "run lock released after a stop");

	stopAfter = "";
	smmDRun("t.r");
	same(smmDGet("_smm.daily.haltKind"), "", "a subsequent non-dry run clears _smm.daily.haltKind");
}

void testDryRun() {
	fresh();
	smmDSet("smm.daily.runner", "false");
	smmDRun("");
	check(count(ran) == 0, "a dry run runs nothing");
	check(count(smmDJournal) == 0, "and writes nothing to the journal");
	same(smmDGet("_smm.daily.done.t.a"), "", "and marks nothing done");
	same(smmDGet("_smm.daily.tries.t.a"), "", "and counts no attempt");

	fresh();
	smmDForceDry = true;
	smmDRun("");
	check(count(ran) == 0, "'dry' on the runner machine runs nothing");
	smmDForceDry = false;

	fresh();
	smmDSet("smm.daily.task.t.a", "dry");
	smmDRun("");
	check(ran["a"] == 0 && ran["b"] == 1, "a task set to dry is skipped in a real run");
	check(!smmDTaskDone(smmDTasks[smmDTaskIndex["t.a"]]), "and is not marked done");
}

void testSelectors() {
	fresh();
	smmDRun("t.d");
	check(ran["d"] == 1 && count(ran) == 1, "a task id runs that task only");
	fresh();
	smmDRun("breakfast");
	check(ran["b"] == 1 && ran["c"] == 1 && count(ran) == 2, "a phase name runs that phase only");
	fresh();
	smmDRun("no.such.thing");
	check(count(ran) == 0, "an unknown selector runs nothing");
	check(smmDKnownSelector("") && smmDKnownSelector("close") && smmDKnownSelector("t.a") && !smmDKnownSelector("clos"), "selector lookup");
 check(smmDKnownSelector("goodnight.adv"), "the old nightcap group is accepted before child selection");
}

void testTurnLimits() {
	fresh();
	smmDSet("smm.daily.museumTurns", "50");
	smmDSet("_smm.daily.museumTurnsUsed", "50");
	smmDRun("");
	check(ran["m"] == 0, "a Museum grind does not start once the cap is used");
	check(ran["e"] == 1, "other turn tasks still run");
	SmmDTask swordExempt = smmDNewTask("sword.seed", 5, "exempt phase-5 paid turn");
	swordExempt.spends_turns = true;
	swordExempt.need = 1;
	swordExempt.museum = false;
	same(smmDEngineBlock(swordExempt), "", "a phase-5 non-museum task like sword.seed is exempt from museumTurns");

	fresh();
	smmDSet("smm.daily.task.garbo", "on");
	check(smmDGarboPending(), "garbo is pending when its task is on");
	smmDRun("grinds");
	check(ran["m"] == 0, "a Museum grind leaves the garbo reserve alone");
	check(ran["e"] == 1, "the reserve binds Museum grinds only");
	smmDSet("smm.daily.garboReserveTurns", "-1");
	smmDRun("grinds");
	check(ran["m"] == 1, "with no reserve the grind runs");

	fresh();
	check(!smmDGarboPending(), "garbo set to dry is not pending");
	smmDRun("grinds");
	check(ran["m"] == 1, "no reserve is held while garbo is not going to run");

	fresh();
	smmDSet("smm.daily.garboLeaveTurns", "10");
	smmDRun("");
	check(ran["e"] == 0 && ran["m"] == 0, "turn tasks do not start with too few adventures");
	check(ran["a"] == 1 && ran["r"] == 1, "tasks that spend no turns still run");
	check(ran["g.old"] == 0 && ran["g.new"] == 0, "a task whose legacy code spends turns is held back too");
	check(smmDSpendsTurns(smmDTasks[smmDTaskIndex["t.g"]]), "it spends turns in legacy mode");

	fresh();
	smmDSet("smm.daily.garboLeaveTurns", "10");
	smmDSet("smm.daily.profile", "plan");
	check(!smmDSpendsTurns(smmDTasks[smmDTaskIndex["t.g"]]), "its new implementation spends none");
	smmDRun("free");
	check(ran["g.new"] == 1 && ran["g.old"] == 0, "so that one still runs with too few adventures");
}

void testRanOutOfAdventures() {
	fresh();
	SmmDTask grind = smmDTasks[smmDTaskIndex["t.e"]];
	check(smmDSpendsTurns(grind) && grind.done_fn == "", "t.e is a turn grind with no done-test");
	check(smmDRanOutOfAdventures(grind, 11, 0), "a grind that used turns and has none left stays open");
	check(!smmDRanOutOfAdventures(grind, 11, 3), "a grind that came back with adventures left is finished");
	check(!smmDRanOutOfAdventures(grind, 0, 0), "a grind that used no turns is finished");
	check(!smmDRanOutOfAdventures(smmDTasks[smmDTaskIndex["t.a"]], 5, 0), "a task that spends no turns is finished");
	check(!smmDRanOutOfAdventures(smmDTasks[smmDTaskIndex["t.c"]], 5, 0), "a task with its own done-test is judged by that");
}

int stubNeed() { return 12; }

void testAdventuresNeeded() {
	fresh();
	SmmDTask grind = smmDTasks[smmDTaskIndex["t.e"]];
	check(smmDAdventuresNeeded(grind) == 0, "a grind with no minimum needs none");
	grind.need = 30;
	check(smmDAdventuresNeeded(grind) == 30, "a grind's minimum is what it takes to finish");
	smmDSet("smm.daily.garboLeaveTurns", "10");
	check(smmDAdventuresNeeded(grind) == 40, "plus the adventures held back");
	check(smmDEngineBlock(grind) != "", "it does not start without them");
	grind.need_fn = "stubNeed";
	check(smmDAdventuresNeeded(grind) == 22, "a need function replaces the fixed number");
	grind.need = 0;
	grind.need_fn = "";
	SmmDTask freeTask = smmDTasks[smmDTaskIndex["t.a"]];
	freeTask.need = 30;
	check(smmDAdventuresNeeded(freeTask) == 0, "a task that spends no turns needs none");
	freeTask.need = 0;
}

void testJournal() {
	fresh();
	smmDLog("x", "BEGIN", "one\twith a tab");
	smmDLog("x", "END", "two");
	smmDLog("y", "BEGIN", "three");
	same(smmDJournalOpenTask(), "y", "a BEGIN with no END is the open task");
	same(smmDGet("_smm.daily.journalLines"), "3", "the line count is kept in a preference");

	// read back from disk
	clear(smmDJournal);
	smmDJournalLoaded = false;
	smmDJournalLoad();
	check(count(smmDJournal) == 3, "the journal reads back");
	same(smmDJournal[1].note, "one\twith a tab", "notes survive the round trip");
	same(smmDJournalOpenTask(), "y", "the open task survives the round trip");

	// lines lost: the count in preferences is ahead of the file
	SmmDLine [int] cut;
	cut[1] = smmDJournal[1];
	map_to_file(cut, smmDJournalFile());
 clear(smmDJournal);
 smmDJournalLoaded = false;
 smmDJournalLoad();
 check(count(smmDJournal) == 3, "dated archive recovers a truncated compatibility journal");
 check(journalCount("journal", "GAP") == 0, "successful archive recovery is not a lost journal");
 map_to_file(cut, smmDJournalFile());
 map_to_file(cut, smmDJournalArchiveFile(smmDEpoch()));
 clear(smmDJournal);
 smmDJournalLoaded = false;
 smmDJournalLoad();
 check(journalCount("journal", "GAP") == 1, "missing lines are recorded as a GAP");
	check(count(smmDJournal) == 2, "the surviving line is kept");

	// an earlier day's lines move out of today's journal
	SmmDLine [int] mixed;
	SmmDLine old = smmDLineNow("z", "END", "yesterday");
	old.epoch = "20000101:0:0";
	mixed[1] = old;
	mixed[2] = smmDLineNow("x", "BEGIN", "today");
 SmmDLine [int] noCurrentArchive;
 map_to_file(noCurrentArchive, smmDJournalArchiveFile(smmDEpoch()));
	map_to_file(mixed, smmDJournalFile());
	smmDSet("_smm.daily.journalLines", "1");
	clear(smmDJournal);
	smmDJournalLoaded = false;
	smmDJournalLoad();
	check(count(smmDJournal) == 1 && smmDJournal[2].task == "x", "only today's lines are loaded");
	SmmDLine [int] previous;
	file_to_map("smm-daily-test-prev.txt", previous);
 check(count(previous) == 1 && previous[1].task == "z", "earlier lines are kept in the -prev file");
 SmmDLine [int] dated;
 file_to_map(smmDJournalArchiveFile(old.epoch), dated);
 check(count(dated) == 1 && dated[1].task == "z", "older epochs also retain independent dated evidence");

	// an interrupted task is closed by the next run, then runs again
	fresh();
	smmDLog("t.a", "BEGIN", "on");
	smmDSet("_smm.daily.tries.t.a", "1");
	smmDRun("t.a");
	check(ran["a"] == 1 && smmDTaskDone(smmDTasks[smmDTaskIndex["t.a"]]), "a task interrupted once runs again and finishes");
	check(journalCount("t.a", "BEGIN") == 2 && journalCount("t.a", "END") == 2, "the interrupted BEGIN gets its END");
	same(smmDJournalOpenTask(), "", "nothing is left open");
	check(smmDJournalOpenSeq() == 0, "no open line");
	// #378: an interrupted task with a heal-short mark is failed for today, once, and the mark is cleared
	fresh();
	smmDLog("t.a", "BEGIN", "on");
	smmDSet(kSmmDHealShortKey, total_turns_played() + "|The Daily Dungeon|62925|40966|1");
	smmDCloseInterrupted();
	same(smmDGet("_smm.daily.failed.t.a"), smmDEpoch(), "heal-short interrupted task is failed for today");
	check(journalCount("t.a", "END") == 1 && journalCount("t.a", "FAIL") == 1, "one END and one FAIL");
	same(smmDGet(kSmmDHealShortKey), "", "the mark is cleared");
	fresh();
	smmDLog("t.a", "BEGIN", "on");
	smmDCloseInterrupted();
	same(smmDGet("_smm.daily.failed.t.a"), "", "without a mark an interrupted task is not failed");
	fresh();
	smmDSet(kSmmDHealShortKey, "0|x|1|1|1");
	smmDCloseInterrupted();
	same(smmDGet(kSmmDHealShortKey), "", "a mark with no open task is cleared");
}

void testCommandFailure() {
 fresh();
 smmDSet("smm.daily.task.t.bad", "on");
 smmDRun("t.bad");
 check(ran["bad"] == 1, "failed command was attempted once");
 check(!smmDTaskDone(smmDTasks[smmDTaskIndex["t.bad"]]), "failed CLI command cannot be marked done");
 check(smmDGet("_smm.daily.error.t.bad") != "", "failure reason persists for the close report");
 same(smmDStopRun, "", "non-critical command failure does not stop the run");
 same(smmDGet("_smm.daily.haltKind"), "", "non-critical command failure leaves haltKind empty");
 smmDRun("t.bad");
 check(ran["bad"] == 2, "non-critical failed command is retried up to maxAttempts");
 same(smmDGet("_smm.daily.failed.t.bad"), smmDEpoch(), "non-critical command failure marks failed on maxAttempts");
 check(journalCount("t.bad", "FAIL") == 1, "non-critical command failure journals FAIL on maxAttempts");
 same(smmDStopRun, "", "marking a non-critical task failed still does not stop the run");
}

void testFaultContainment() {
 // 1. Critical task classification: explicit flag and core critical task IDs.
 check(kSmmDCriticalMaxAttempts == 2, "critical task attempt limit allows 1 retry (2 total starts)");
 check(smmDIsCriticalTask(smmDTasks[smmDTaskIndex["t.crit"]]), "explicit t.critical marks a task critical");
 check(smmDIsCriticalTask(smmDTasks[smmDTaskIndex["garbo"]]), "garbo is critical by core task ID");
 foreach id in $strings[day.open, mp.bootstrap, diet, garbo, diet.turngen, garbo.final, diet.finish, goodnight, close.unfence, close.book, close.report] {
  SmmDTask coreTask = smmDNewTask(id, 0, "check " + id);
  check(smmDIsCriticalTask(coreTask), "core task ID " + id + " is critical");
 }
 // #419 (Sacha, 2026-12-23): garbo needs neither, so two failures skip only that task for the day.
 foreach id in $strings[forced.nc, breakfast.second]
  check(!smmDIsCriticalTask(smmDNewTask(id, 0, "check " + id)), id + " is an ordinary task, not critical");
 check(!smmDIsCriticalTask(smmDNewTask("sword.seed", 5, "optional Sword seed")), "sword.seed stays optional");
 check(!smmDIsCriticalTask(smmDNewTask("diet.pregarbo", 5, "optional pre-garbo diet")), "diet.pregarbo stays optional");
 check(!smmDIsCriticalTask(smmDTasks[smmDTaskIndex["t.p1bad"]]), "non-critical phase-1 task is optional");
 check(!smmDIsCriticalTask(smmDTasks[smmDTaskIndex["t.bad"]]), "non-critical task is optional");

 // 2. Issue #269 acceptance: a phase-1 non-critical task failing on every
 // attempt does not block garbo within a single run, and quarantines itself
 // once maxAttempts is reached.
 fresh();
 smmDSet("smm.daily.task.t.p1bad", "on");
 smmDSet("smm.daily.task.garbo", "on");
 smmDRun("");
 check(ran["p1bad"] == 1, "phase-1 failing task attempted once on first run");
 check(ran["garbo"] == 1, "garbo still runs on the first invocation despite phase-1 optional task failure");
 check(smmDGet("_smm.daily.error.t.p1bad") != "", "phase-1 failure error is preserved for reporting");
 same(smmDGet("_smm.daily.failed.t.p1bad"), "", "not yet marked failed after attempt 1 of 2");
 same(smmDGet("_smm.daily.haltKind"), "", "optional task failure leaves haltKind empty");
 smmDRun("");
 check(ran["p1bad"] == 2, "phase-1 failing task attempted a second time");
 same(smmDGet("_smm.daily.failed.t.p1bad"), smmDEpoch(), "phase-1 failing task marked failed at maxAttempts END");
 check(journalCount("t.p1bad", "FAIL") == 1, "phase-1 failing task journals FAIL at maxAttempts");
 check(ran["r"] == 2, "run still reaches later tasks after phase-1 task is quarantined");

 // With maxAttempts=1, phase-1 failure marks failed and reaches garbo in one run.
 fresh();
 smmDSet("smm.daily.maxAttempts", "1");
 smmDSet("smm.daily.task.t.p1bad", "on");
 smmDSet("smm.daily.task.garbo", "on");
 smmDRun("");
 check(ran["p1bad"] == 1 && ran["garbo"] == 1, "with maxAttempts=1, phase-1 failure marks failed and reaches garbo in one run");
 same(smmDGet("_smm.daily.failed.t.p1bad"), smmDEpoch(), "marked failed immediately on attempt 1 when maxAttempts=1");

 // 3. Critical task failure (explicit critical flag): attempt 1 stops with TASK_ABORT
 // (allowing 1 retry), attempt 2 marks failed and sets CRITICAL_EXHAUSTED, and a
 // subsequent run skips to teardown until explicitly retried or done.
 fresh();
 critFail = true;
 smmDSet("smm.daily.task.t.crit", "on");
 smmDSet("smm.daily.task.garbo", "on");
 smmDRun("");
 check(ran["crit"] == 1, "critical task ran once on attempt 1");
 check(ran["garbo"] == 0, "critical task failure stops the run before garbo");
 same(smmDGet("_smm.daily.failed.t.crit"), "", "critical task is not yet failed after attempt 1 of 2");
 same(smmDGet("_smm.daily.haltKind"), "TASK_ABORT", "critical attempt 1 classifies haltKind as TASK_ABORT for bounded retry");
 smmDRun("");
 check(ran["crit"] == 2, "critical task gets its 1 retry on attempt 2");
 check(ran["garbo"] == 0, "second critical failure still stops before garbo");
 same(smmDGet("_smm.daily.failed.t.crit"), smmDEpoch(), "critical task is marked failed after kSmmDCriticalMaxAttempts (2)");
 same(smmDGet("_smm.daily.haltKind"), "CRITICAL_EXHAUSTED", "critical exhaustion classifies haltKind as CRITICAL_EXHAUSTED");
 check(journalCount("t.crit", "FAIL") == 1 && journalCount("t.crit", "STOP") == 2, "critical exhaustion journals FAIL and STOP");
 // Subsequent run must NOT silently skip the already-failed critical task.
 smmDRun("");
 check(ran["crit"] == 2 && ran["garbo"] == 0, "already-failed critical task keeps blocking subsequent runs before garbo");
 same(smmDGet("_smm.daily.haltKind"), "CRITICAL_EXHAUSTED", "already-failed critical task restores CRITICAL_EXHAUSTED on rerun");
 check(ran["close"] == 2 && ran["r"] == 0, "an exhausted critical task skips to teardown: close.book runs on both exhausted runs, t.r does not");
 check(journalCount("t.crit", "STOP") == 3, "each exhausted run journals one skip-to-teardown STOP");
 // Explicit retry unblocks it once fixed.
 critFail = false;
 smmDRetry("t.crit");
 smmDRun("");
 check(ran["crit"] == 3 && ran["garbo"] == 1, "explicit smmdaily retry allows fixed critical task and garbo to finish");

 // 4. Critical task by core ID (garbo) gets 1 retry then stops with CRITICAL_EXHAUSTED.
 fresh();
 garboFail = true;
 smmDSet("smm.daily.task.garbo", "on");
 smmDRun("");
 check(ran["garbo"] == 1 && ran["r"] == 0, "critical garbo failure stops before later tasks on attempt 1");
 same(smmDGet("_smm.daily.haltKind"), "TASK_ABORT", "garbo attempt 1 classifies haltKind as TASK_ABORT");
 smmDRun("");
 check(ran["garbo"] == 2 && ran["r"] == 0, "garbo retries once then skips the non-teardown tasks after it");
 check(ran["close"] == 1, "close.book still runs after garbo is exhausted");
 check(ran["nb"] == 0, "non-teardown repeatable tasks are skipped after exhaustion");
 same(smmDGet("_smm.daily.failed.garbo"), smmDEpoch(), "garbo marked failed after kSmmDCriticalMaxAttempts (2)");
 same(smmDGet("_smm.daily.haltKind"), "CRITICAL_EXHAUSTED", "garbo exhaustion classifies haltKind as CRITICAL_EXHAUSTED");
 // An operator halt on the exhausted task outranks CRITICAL_EXHAUSTED, so the
 // runner's emergency dressup (which skips HALT) leaves the gear alone.
 fresh();
 garboFail = true;
 smmDSet("smm.daily.task.garbo", "on");
 smmDRun("");
 smmDSet("smm.daily.halt", "garbo");
 smmDRun("");
 same(smmDGet("_smm.daily.haltKind"), "HALT", "an operator halt on an exhausted critical task keeps HALT");
 // An operator halt on a critical task's first failure is HALT too, so the
 // runner does not retry it automatically.
 fresh();
 garboFail = true;
 smmDSet("smm.daily.task.garbo", "on");
 smmDSet("smm.daily.halt", "garbo");
 smmDRun("");
 check(ran["garbo"] == 1 && ran["r"] == 0, "operator halt on a first critical failure stops the run");
 same(smmDGet("_smm.daily.haltKind"), "HALT", "an operator halt on a first critical failure is HALT, not TASK_ABORT");
 same(smmDGet("smm.daily.halt"), "", "and the operator halt clears itself");
 // An operator halt naming a task that teardown-only mode skips is consumed
 // today, not carried to a later day.
 fresh();
 garboFail = true;
 smmDSet("smm.daily.task.garbo", "on");
 smmDRun("");
 smmDRun("");
 smmDSet("smm.daily.halt", "t.r");
 smmDRun("");
 check(ran["r"] == 0, "the halted task is still skipped in teardown-only mode");
 same(smmDGet("smm.daily.halt"), "", "an operator halt on a skipped task is consumed");
 same(smmDGet("_smm.daily.haltKind"), "HALT", "an operator halt on a skipped task is HALT");

 // 5. Hard-aborted critical task -> resume -> retried once -> second failure marks
 // CRITICAL_EXHAUSTED and blocks subsequent runs.
 fresh();
 critFail = true;
 smmDSet("smm.daily.task.t.crit", "on");
 smmDSet("smm.daily.task.garbo", "on");
 smmDCheckpoint("t.crit", "BEGIN", "fixture hard abort", 1, false, false, 0, "");
 smmDRun("");
 check(ran["crit"] == 1, "hard-aborted critical task (1 try) is retried once on resume");
 check(ran["garbo"] == 0, "failed critical retry stops before garbo");
 same(smmDGet("_smm.daily.failed.t.crit"), smmDEpoch(), "second critical failure marks task failed");
 same(smmDGet("_smm.daily.haltKind"), "CRITICAL_EXHAUSTED", "critical retry exhaustion sets CRITICAL_EXHAUSTED");
 smmDRun("");
 check(ran["crit"] == 1 && ran["garbo"] == 0, "subsequent run stays blocked by exhausted critical task");
 // Hard-aborted critical task already at kSmmDCriticalMaxAttempts (2) exhausts without re-running.
 fresh();
 smmDSet("smm.daily.task.t.crit", "on");
 smmDSet("smm.daily.task.garbo", "on");
 smmDCheckpoint("t.crit", "BEGIN", "fixture second hard abort", 2, false, false, 0, "");
 smmDRun("");
 check(ran["crit"] == 0 && ran["garbo"] == 0, "critical task hard-aborted at limit exhausts without re-running");
 same(smmDGet("_smm.daily.failed.t.crit"), smmDEpoch(), "critical task hard-aborted at limit is marked failed");
 same(smmDGet("_smm.daily.haltKind"), "CRITICAL_EXHAUSTED", "critical task hard-aborted at limit sets CRITICAL_EXHAUSTED");

 // 5b. A critical task whose done-test stays false without any problem (a
 // diet held back by prices) is a shortfall: it stays open, spends no
 // attempt, and garbo still runs, on every run.
 fresh();
 smmDSet("smm.daily.task.t.critshort", "on");
 smmDSet("smm.daily.task.garbo", "on");
 smmDRun("");
 smmDRun("");
 smmDRun("");
 check(ran["critshort"] == 3 && ran["garbo"] == 1, "a critical shortfall reruns each run and never blocks garbo");
 same(smmDGet("_smm.daily.haltKind"), "", "a critical shortfall sets no halt kind");
 same(smmDGet("_smm.daily.failed.t.critshort"), "", "a critical shortfall is never marked failed");
 check(smmDGet("_smm.daily.tries.t.critshort").to_int() == 0, "a critical shortfall spends no attempt");

 // 5c. A teardown task's first failure blocks only itself: the closing tasks
 // after it still run and nothing is set up for a resume.
 fresh();
 closeFail = true;
 smmDRun("");
 check(ran["close"] == 1 && ran["closeafter"] == 1, "a failing close task does not stop the close tasks after it");
 same(smmDGet("_smm.daily.haltKind"), "", "a teardown failure is not a TASK_ABORT");
 closeFail = false;

 // 6. Invariant stops: preflight, open fight/choice, and unreconciled fence.
 fresh();
 smmDTestPreflightProblem = "finish the current fight or choice first";
 smmDRun("");
 check(count(ran) == 0, "preflight problem prevents any task from running");
 same(smmDGet("_smm.daily.haltKind"), "INVARIANT", "preflight failure classifies haltKind as INVARIANT");

 fresh();
 smmDSet("smm.daily.runner", "false");
 smmDTestPreflightProblem = "finish the current fight or choice first";
 smmDRun("");
 same(smmDGet("_smm.daily.haltKind"), "", "dry run preflight failure does not mutate _smm.daily.haltKind");

 fresh();
 leaveEncounter = true;
 smmDRun("");
 check(ran["a"] == 1 && ran["b"] == 0, "leaving an open fight or choice stops after the offending task");
 same(smmDGet("_smm.daily.haltKind"), "INVARIANT", "open fight/choice classifies haltKind as INVARIANT");
 check(journalCount("t.a", "STOP") == 1, "open fight/choice journals STOP");

 fresh();
 garboFenceFail = true;
 smmDSet("smm.daily.task.garbo", "on");
 smmDRun("");
 check(ran["garbo"] == 1 && ran["r"] == 0, "unreconciled fence stops the run after garbo");
 same(smmDGet("_smm.daily.haltKind"), "INVARIANT", "unreconciled fence classifies haltKind as INVARIANT");

 // 7. Dry run does not clear an existing _smm.daily.haltKind.
 fresh();
 smmDSet("_smm.daily.haltKind", "HALT");
 smmDSet("smm.daily.runner", "false");
 smmDRun("t.a");
 same(smmDGet("_smm.daily.haltKind"), "HALT", "dry run preserves existing _smm.daily.haltKind");
}

void reloadAfterCrash() {
 clear(smmDJournal);
 smmDJournalLoaded = false;
 // Simulate a process crash before preference flushing, not a normal retry.
 foreach key in smmDTestProps if (key.starts_with("_smm.daily.")) remove smmDTestProps[key];
}

void testDurableRecovery() {
 fresh();
 smmDRun("t.a");
 reloadAfterCrash();
 smmDRun("t.a");
 check(ran["a"] == 1, "durable END prevents duplicate work after all daily preferences are lost");
 check(smmDTaskDone(smmDTasks[smmDTaskIndex["t.a"]]), "completion is rebuilt from the journal");
 smmDRetry("t.a");
 reloadAfterCrash();
 smmDRun("t.a");
 check(ran["a"] == 2, "explicit retry remains authorized after losing its preference updates");

 fresh();
 smmDCheckpoint("t.m", "BEGIN", "fixture", 1, false, false, 21, "");
 smmDCheckpoint("t.m", "END", "fixture", 1, true, false, 34, "");
 reloadAfterCrash();
 smmDRecoverState();
 check(smmDMuseumTurnsUsed() == 34, "Museum charges survive missing preferences");
 smmDRecoverState();
 check(smmDMuseumTurnsUsed() == 34, "replaying an END never adds its Museum charge twice");

 fresh();
 smmDCheckpoint("t.c", "BEGIN", "fixture interrupted before END", 2, false, false, 0, "");
 reloadAfterCrash();
 neverDone = true;
 smmDRun("t.c");
 check(ran["c"] == 0 && journalCount("t.c", "FAIL") == 1, "durable BEGIN preserves the attempt ceiling after a crash");
 reloadAfterCrash();
 smmDRecoverState();
 check(smmDGet("_smm.daily.failed.t.c") == smmDEpoch(), "failed state is durable too");

 fresh();
 string error = "command failed: fixture | value % [tab]\tnewline\n";
 smmDCheckpoint("t.bad", "END", "fixture", 1, false, false, 0, error);
 reloadAfterCrash();
 smmDRecoverState();
 same(smmDGet("_smm.daily.error.t.bad"), error, "failure details survive safe journal encoding");
 check(!smmDTaskDone(smmDTasks[smmDTaskIndex["t.bad"]]), "a failed command cannot recover as a successful task");

 fresh();
 smmDCheckpoint("t.a", "END", "fixture", 1, true, false, 10, "");
 reloadAfterCrash();
 smmDSet("smm.daily.runner", "false");
 smmDRun("t.a");
 same(smmDGet("_smm.daily.done.t.a"), "", "dry run does not mutate preferences while inspecting recovery");
}

void buyingOn() {
 smmDSet("autoSatisfyWithMall", "true");
 smmDSet("autoSatisfyWithNPCs", "true");
 smmDSet("autoSatisfyWithCoinmasters", "true");
 smmDSet("autoBuyPriceLimit", "20000");
}
string buyingNow() {
 return smmDGet("autoSatisfyWithMall") + "," + smmDGet("autoSatisfyWithNPCs") + "," + smmDGet("autoSatisfyWithCoinmasters") + "," + smmDGet("autoBuyPriceLimit");
}

void testNoBuy() {
 fresh();
 buyingOn();
 buyingSeen = "";
 smmDRun("t.nb");
 check(ran["nb"] == 1, "the no-buying task ran");
 same(buyingSeen, "false,false,false,-1", "automatic buying is off while a no-buying task runs");
 check(!ownFenceExternalSeen && otherFenceExternalSeen && anyFenceExternalSeen, "runner nobuy fence is scoped to its owning task while still fencing other tasks and generic checks");
 same(buyingNow(), "true,true,true,20000", "automatic buying is back afterwards");
 same(smmDGet("smm.daily.buyFence"), "", "nothing left to restore");
 same(smmDBuyFenceTask, "", "owning nobuy task marker is cleared afterwards");

 // A pre-existing external buyFence stays external and is not cleared by a nobuy task.
 fresh();
 buyingOn();
 buyingSeen = "";
 smmDSet("smm.daily.buyFence", "external");
 smmDRunTask(smmDTasks[smmDTaskIndex["t.nb"]]);
 check(ran["nb"] == 1, "nobuy task ran under an external buy fence");
 same(buyingSeen, "false,false,false,-1", "automatic buying is still off during the nobuy task under an external fence");
 check(ownFenceExternalSeen && otherFenceExternalSeen && anyFenceExternalSeen, "pre-existing external buy fence still reads as external to the running task");
 same(smmDGet("smm.daily.buyFence"), "external", "pre-existing external buy fence is preserved after the task finishes");
 same(buyingNow(), "true,true,true,20000", "locally fenced auto-buy props are restored without clearing external fence");
 smmDSet("smm.daily.buyFence", "");

 fresh();
 buyingOn();
 buyingSeen = "";
 smmDRun("t.a");
 same(buyingNow(), "true,true,true,20000", "an ordinary task leaves buying alone");

 // A window closed inside the task: the next run puts the settings back.
 fresh();
 smmDSet("autoSatisfyWithMall", "false");
 smmDSet("autoSatisfyWithNPCs", "false");
 smmDSet("autoSatisfyWithCoinmasters", "false");
 smmDSet("autoBuyPriceLimit", "-1");
 smmDSet("buyScript", "existingBuy.ash");
 smmDSet("smm.daily.buyFence", "true|true|false|15000");
 smmDSet("_smm.daily.garboUnguarded", smmDEpoch());
 smmDRun("t.a");
 same(buyingNow(), "true,true,false,15000", "the next run restores buying left off by a crash");
 same(smmDGet("buyScript"), "existingBuy.ash", "legacy 4-field crash record leaves existing buyScript intact");
 same(smmDGet("smm.daily.buyFence"), "", "the crash record is cleared");
 same(smmDGet("_smm.daily.garboUnguarded"), "", "stale unguarded-garbo marker is cleared at run start");

 // Only what is still fenced goes back: a value the task chose itself stays.
 fresh();
 smmDSet("autoSatisfyWithMall", "true");
 smmDSet("autoSatisfyWithNPCs", "false");
 smmDSet("autoSatisfyWithCoinmasters", "false");
 smmDSet("autoBuyPriceLimit", "-1");
 smmDSet("smm.daily.buyFence", "false|true|true|20000");
 smmDBuyFenceRestore();
 same(buyingNow(), "true,true,true,20000", "a setting changed since the fence is left as it is");

 // Fencing twice never saves the fenced values as the real ones.
 fresh();
 buyingOn();
 smmDSet("buyScript", "customBuy.ash");
 smmDBuyFenceOn();
 same(smmDGet("buyScript"), "", "buyScript is cleared while the no-buy fence is active");
 smmDBuyFenceOn();
 smmDBuyFenceRestore();
 same(buyingNow(), "true,true,true,20000", "a second fence keeps the first saved values");
 same(smmDGet("buyScript"), "customBuy.ash", "buyScript is restored after the no-buy fence clears");
}


// #420: what a KoLmafia that died inside a task leaves behind, with no
// `finally` run: the no-buy fence and the collection-grind marker.
void killedRunFixture() {
	fresh();
	smmDSet("autoSatisfyWithMall", "true");
	smmDSet("autoSatisfyWithNPCs", "true");
	smmDSet("autoSatisfyWithCoinmasters", "true");
	smmDSet("autoBuyPriceLimit", "20000");
	smmDSet("buyScript", "");
	smmDBuyFenceOn(); // as smmDRunTask does before a nobuy task
	smmDSet(kSmmDGrindActiveKey, "fantasyRealm"); // as dailyGrindBegin does
	smmDSet("_smm.grind.reserved.fantasyRealm", "90000");
	smmDSet("_smm.grind.start.fantasyRealm", "100");
	smmDSet("_smm.grind.limit.fantasyRealm", "20");
	smmDSet("_smm.grind.startTurns", "100");
	smmDSet("_smm.grind.turnLimit", "20");
}

void testStaleRunState() {
	killedRunFixture();
	check(smmDGet(kSmmDBuyFenceKey) != "" && smmDGet("autoSatisfyWithMall") == "false" && smmDGet("autoBuyPriceLimit") == "-1",
		"fixture: a killed nobuy task leaves buying fenced off");
	smmDResetStaleRunState(); // what `smmdaily reset` calls
	same(smmDGet(kSmmDBuyFenceKey), "", "reset lifts the no-buy fence a killed run left");
	same(smmDGet("autoSatisfyWithMall") + "," + smmDGet("autoSatisfyWithNPCs") + "," + smmDGet("autoSatisfyWithCoinmasters") + "," + smmDGet("autoBuyPriceLimit"),
		"true,true,true,20000", "and puts the saved buying settings back, so play by hand can buy again");
	same(smmDGet(kSmmDGrindActiveKey), "", "reset clears the stale collection-grind marker");
	same(smmDGet("_smm.grind.reserved.fantasyRealm"), "90000", "but keeps the grind's paid-turn reservation for a retry");
	same(smmDGet("_smm.grind.start.fantasyRealm") + "," + smmDGet("_smm.grind.limit.fantasyRealm") + "," + smmDGet("_smm.grind.startTurns") + "," + smmDGet("_smm.grind.turnLimit"),
		"100,20,100,20", "and its turn limit");
	smmDResetStaleRunState();
	same(smmDGet("autoSatisfyWithMall") + "," + smmDGet("autoBuyPriceLimit"), "true,20000", "a second reset with nothing left changes nothing");
	string resetCase = file_to_buffer("scripts/smmdaily.ash").to_string();
	int resetAt = resetCase.index_of("case \"reset\":");
	int resetEnd = resetAt < 0 ? -1 : resetCase.index_of("break;", resetAt);
	check(resetAt >= 0 && resetEnd > resetAt && resetCase.substring(resetAt, resetEnd).contains_text("smmDResetStaleRunState()"),
		"the smmdaily reset command calls smmDResetStaleRunState, as its messages promise");

	// the start of the next real run does the same before any task
	killedRunFixture();
	smmDRun("t.a");
	check(ran["a"] == 1, "the relaunched run goes on");
	same(smmDGet(kSmmDGrindActiveKey), "", "a run clears the grind marker a killed run left, so smmDCombatPrepare cannot abort an unrelated fight on its old limit");
	same(smmDGet(kSmmDBuyFenceKey), "", "and still lifts the no-buy fence");
	same(smmDGet("_smm.grind.reserved.fantasyRealm"), "90000", "the reservation is still kept");

	// a dry run changes nothing
	killedRunFixture();
	smmDForceDry = true;
	smmDRun("t.a");
	smmDForceDry = false;
	same(smmDGet(kSmmDGrindActiveKey), "fantasyRealm", "a dry run leaves the grind marker alone");
	check(smmDGet(kSmmDBuyFenceKey) != "", "and the no-buy fence record");
}

void main() {
	smmDTestMode = true;
	smmDJournalOverride = "smm-daily-test.txt";

	addStub(0, "t.a", "", "", "stubA", "", "", "on", "on");
	addStub(1, "t.b", "", "", "", "stubB", "", "legacy", "off");
	addStub(1, "t.c", "", "stubCDone", "stubC", "", "", "on", "on");
	addStub(1, "t.p1bad", "", "", "stubP1Bad", "", "", "off", "off");
	addStub(1, "t.crit", "", "", "stubCrit", "", "critical", "off", "off");
	addStub(1, "t.critshort", "", "stubNeverDone", "stubCritShort", "", "critical", "off", "off");
	addStub(2, "t.d", "stubDReady", "", "stubD", "", "", "on", "on");
	addStub(2, "t.f", "", "stubAlready", "stubF", "", "", "on", "on");
	addStub(2, "t.g", "", "", "stubFreeNew", "stubPaidOld", "turns on-free", "legacy", "on");
	addStub(3, "t.m", "", "", "stubM", "", "turns museum", "on", "on");
	addStub(3, "t.e", "", "", "stubE", "", "turns", "on", "on");
	addStub(5, "garbo", "", "", "stubGarbo", "", "turns", "dry", "on");
	addStub(6, "t.r", "", "", "stubR", "", "repeat", "on", "on");
 addStub(6, "t.nb", "", "", "stubNoBuy", "", "repeat nobuy", "on", "on");

 addStub(7, "t.bad", "", "", "stubCommandFailure", "", "", "off", "off");
 addStub(7, "close.book", "", "", "stubClose", "", "repeat nobuy", "on", "on");
 addStub(7, "close.report", "", "", "stubCloseAfter", "", "repeat nobuy", "on", "on");
 smmDSet("smm.daily.task.t.bad", "off");
	testSettings();
	testModes();
	testRunOnceAndResume();
	testNotReadyAndOff();
	testAttempts();
	testStops();
	testDryRun();
	testSelectors();
	testTurnLimits();
	testRanOutOfAdventures();
	testAdventuresNeeded();
	testJournal();
 testCommandFailure();
 testFaultContainment();
 testDurableRecovery();
 testNoBuy();
 testStaleRunState();

 fresh();
 smmDSet("smm.daily.active", "20000101:0:0");
 smmDRun("t.a");
 check(ran["a"] == 1 && smmDTaskDone(smmDTasks[smmDTaskIndex["t.a"]]), "fresh run claims today despite an earlier day's stale active marker");
 same(smmDGet("smm.daily.active"), "", "fresh run clears its active marker on exit");

	fresh(); // leave an empty test journal behind
	if (failures == 0) print("PASS smmDailyCoreTest: " + checks + " checks");
	else print("FAILED smmDailyCoreTest: " + failures + " of " + checks + " checks", "red");
}
