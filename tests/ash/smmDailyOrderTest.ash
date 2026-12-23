// Offline tests for the Crimbo-day task order and the soft failures of plan
// 1.4 and the journal retries of plan 1.2 (issue #391). Stub tasks on the
// engine only; run by tests/smmdaily-tests.sh in a logged-out KoLmafia.

import <smmDailyCore.ash>

int checks;
int failures;
void check(boolean ok, string what) {
	checks += 1;
	if (!ok) { failures += 1; print("FAIL: " + what, "red"); }
}
void same(string got, string want, string what) {
	check(length(got) == length(want) && got.index_of(want) == 0, what + ": got '" + got + "', want '" + want + "'");
}

string order;      // the tasks in the order they ran
boolean crimboDay; // the stub hook's answer
string stopAfter;  // a task that ends the run after itself
int protectedTurns;

void note(string id) { order += (order == "" ? "" : " ") + id; if (stopAfter == id) smmDStopRun = "stub stop"; }
void stubOpen() { note("open"); }
void stubFree() { note("free"); }
int openChoice;               // a choice the grind stub leaves open (plan 1.5)
string [int] openOptions;
void stubGrind() {
	note("grind");
	if (openChoice > 0) { smmDTestInEncounter = true; smmDTestChoice = openChoice; smmDTestChoiceOptions = openOptions; }
}
void stubComp() { note("comp"); }
void stubForced() { note("forced"); }
void stubGarbo() { note("garbo"); }
void stubLab() { note("lab"); }
void stubFinal() { note("final"); }
void stubClose() { note("close"); }

// As smmDTDeferredAfter: turn-spending phase 3 and 4 tasks go behind the labyrinth.
string stubDeferredAfter(string id) {
	SmmDTask t = smmDTasks[smmDTaskIndex[id]];
	return crimboDay && (t.phase == 3 || t.phase == 4) && t.spends_turns ? "crimbo.labyrinth" : "";
}
int stubProtected() { return crimboDay ? protectedTurns : 0; }

void addStub(int phase, string id, string fn, boolean turns) {
	SmmDTask t = smmDNewTask(id, phase, "stub " + id);
	t.do_fn = fn;
	t.spends_turns = turns;
	t.mode_legacy = "on";
	t.mode_plan = "on";
	smmDRegister(t);
}

void fresh() {
	clear(smmDTestProps);
	clear(smmDJournal);
	smmDJournalLoaded = true;
	smmDTestJournalRejects = 0;
	smmDJournalWrite();
	smmDForceDry = false;
	order = "";
	stopAfter = "";
	smmDSet("smm.daily.runner", "true");
	smmDSet("smm.daily.garboLeaveTurns", "-1"); // logged out there are 0 adventures
}

void testOrder() {
	fresh();
	crimboDay = false;
	smmDRun("");
	same(order, "open free grind comp forced garbo lab final close", "an ordinary day keeps the registered order");

	fresh();
	crimboDay = true;
	smmDRun("");
	same(order, "open free forced garbo lab grind comp final close", "a Crimbo day runs the turn-spending grinds and completion tasks right after the labyrinth");
	int notes = 0;
	foreach seq, line in smmDJournal if (line.task == "crimbo.labyrinth" && line.event == "NOTE" && line.note.contains_text("grind, t.comp")) notes += 1;
	check(notes == 1, "the journal records once which tasks run after the labyrinth");
	check(smmDGet(kSmmDDeferredKey) == "t.grind,t.comp", "the moved tasks are recorded for the day: got " + smmDGet(kSmmDDeferredKey));
	smmDRecordDeferred("t.grind");
	check(smmDGet(kSmmDDeferredKey) == "t.grind,t.comp", "a task is recorded once");

	fresh();
	crimboDay = true;
	smmDRun("grinds");
	same(order, "free grind", "a phase run that leaves out the labyrinth keeps the grinds in place");

	fresh();
	crimboDay = true;
	stopAfter = "lab";
	smmDRun("");
	same(order, "open free forced garbo lab", "a stop at the labyrinth leaves the moved tasks for the next run");

	fresh();
	crimboDay = true;
	stopAfter = "grind";
	smmDRun("");
	same(order, "open free forced garbo lab grind", "a stop in a moved task ends the run there");

	fresh();
	crimboDay = true;
	smmDForceDry = true;
	smmDRun("");
	same(order, "", "a dry run acts on nothing");
	check(smmDGet(kSmmDDeferredKey) == "", "a dry run records no move");
	smmDForceDry = false;
}

void testLeaveTurns() {
	fresh();
	smmDSet("smm.daily.garboLeaveTurns", "10");
	crimboDay = false;
	protectedTurns = 37;
	check(smmDLeaveTurnsNow() == 10, "on an ordinary day the labyrinth leaves garboLeaveTurns");
	crimboDay = true;
	check(smmDLeaveTurnsNow() == 37, "on a Crimbo day it leaves the protected turns of the moved tasks");
	protectedTurns = 4;
	check(smmDLeaveTurnsNow() == 10, "never fewer than garboLeaveTurns");
	string hook = smmDHookProtectedTurns;
	smmDHookProtectedTurns = "";
	check(smmDLeaveTurnsNow() == 10, "without the hook garboLeaveTurns alone");
	smmDHookProtectedTurns = hook;
}

// #378: a heal shortfall in forced.nc (critical) fails that task for the day
// and the run goes on; it does not exhaust the day.
void testHealSoftCritical() {
	fresh();
	crimboDay = false;
	SmmDLine begin = smmDLog("forced.nc", "BEGIN", smmDCheckpointNote("on", 1, false, false, 0, ""));
	smmDApplyCheckpoint(begin);
	smmDSet(kSmmDHealShortKey, total_turns_played() + "|Shadow Rift|62925|33585|1");
	smmDRun("");
	same(smmDGet("_smm.daily.failed.forced.nc"), smmDEpoch(), "a heal shortfall in forced.nc fails it for today");
	check(smmDGet("_smm.daily.error.forced.nc").starts_with(kSmmDHealShortProblem), "the failure names the heal shortfall");
	same(order, "open free grind comp garbo lab final close", "the rest of the day runs without forced.nc");
	same(smmDGet(kSmmDHaltKindKey), "", "no halt kind: nothing is exhausted");
	check(smmDHealSoftFailure("forced.nc", kSmmDHealShortProblem + " (x)"), "forced.nc's heal failure is soft");
	check(!smmDHealSoftFailure("garbo", kSmmDHealShortProblem + " (x)"), "other critical tasks keep the hard failure");
	check(!smmDHealSoftFailure("forced.nc", "interrupted; outcome unconfirmed"), "other forced.nc failures stay hard");
}

void testJournalRetry() {
	fresh();
	SmmDLine [int] lines;
	lines[1] = smmDLineNow("t", "NOTE", "retry fixture");
	smmDTestJournalRejects = 2;
	check(smmDJournalSave(lines, "smm-daily-test-order-retry.txt"), "a journal write refused twice succeeds on the third attempt");
	check(smmDJournalWriteTries == 3, "three attempts were made");
	smmDTestJournalRejects = 3;
	check(!smmDJournalSave(lines, "smm-daily-test-order-retry.txt"), "three refusals fail the write");
	check(smmDJournalWriteTries == kSmmDJournalWriteAttempts && kSmmDJournalWriteAttempts == 3, "and stop after three attempts");
	smmDTestJournalRejects = 0;
	check(smmDHaltRank("IO") > smmDHaltRank("INVARIANT"), "an IO halt outranks every other halt");
}

string takenText() { string s = ""; foreach i, o in smmDTestChoiceTaken s += (s == "" ? "" : " ") + o; return s; }

void freshChoice(int choice, string [int] options) {
	fresh();
	crimboDay = false;
	openChoice = choice;
	clear(openOptions);
	foreach o, text in options openOptions[o] = text;
	clear(smmDTestChoiceTaken);
	smmDTestInEncounter = false;
}

// Plan 1.5 (#391): known choices are walked away from; others still stop.
void testOpenChoice() {
	check(smmDSafeExitChoice(1328) && smmDSafeExitChoice(1646) && smmDSafeExitChoice(1659), "1328 and 1646-1659 have safe exits");
	check(smmDSafeExitChoice(1324) && smmDSafeExitChoice(1325) && smmDSafeExitChoice(1326) && smmDSafeExitChoice(1327), "the party's room choice and the other three rooms have safe exits (#455)");
	check(!smmDSafeExitChoice(1322) && !smmDSafeExitChoice(1323) && !smmDSafeExitChoice(1329), "the party's quest offer and All Done are not left");
	check(!smmDSafeExitChoice(1645) && !smmDSafeExitChoice(1660) && !smmDSafeExitChoice(1463), "other choices have none");
	check(smmDSafeExitOption(1652, string [int] {1: "Pick them Up", 2: "Walk away"}) == 2, "a labyrinth choice is left by its walk-away option");
	check(smmDSafeExitOption(1652, string [int] {1: "Leave an offering", 2: "Walk away"}) == 2, "misleading lower-numbered 'Leave an offering' is skipped in favor of 'Walk away' (#409 P2)");
	check(smmDSafeExitOption(1652, string [int] {1: "Leave the group and go alone", 2: "Walk away from the shrine and take the loot", 3: "Walk away"}) == 3, "compound action labels containing leave/walk away are skipped for the genuine exit");
	check(smmDSafeExitOption(1647, string [int] {1: "Leave 100 Meat", 2: "Leave the vein alone"}) == 2, "'Leave the vein alone' is accepted while 'Leave 100 Meat' is rejected");
	check(smmDSafeExitOption(1650, string [int] {1: "Leave an offering", 2: "Cancel the ritual"}) == -1, "action labels containing leave/cancel without a verified exit label have no safe exit");
	foreach label in $strings[Leave, Leave., Leave it alone, Leave them alone, Leave the vein alone, Walk away, Back away, Back away slowly, Go back, Never mind, Nevermind, Cancel]
		check(smmDSafeExitOption(1652, string [int] {1: label}) == 1, "verified exit label accepted: " + label);
	check(smmDSafeExitOption(1650, string [int] {1: "Fight the thing"}) == -1, "a labyrinth choice with no leaving option has no safe exit");
	check(smmDSafeExitOption(1328, string [int] {4: "lights", 2: "speakers", 3: "x"}) == 2, "Basement Urges is left by the lowest offered option");
	check(smmDSafeExitOption(1325, string [int] {5: "lamp", 2: "read", 1: "nap"}) == 1, "the bedroom is left by the lowest offered option (#455)");
	check(smmDSafeExitOption(1324, string [int] {5: "Pick a fight", 3: "back yard", 2: "kitchen"}) == 2, "the party's room choice is left through a room");
	check(smmDSafeExitOption(1324, string [int] {5: "Pick a fight"}) == -1, "and never by starting a fight");
	check(smmDSafeExitOption(1234, string [int] {1: "Leave"}) == -1, "an unknown choice is never left, even by a Leave option");

	freshChoice(1652, string [int] {1: "Pick them Up", 2: "Walk away"});
	smmDRun("");
	same(order, "open free grind comp forced garbo lab final close", "a known choice left open by a task is walked away from and the day goes on");
	same(takenText(), "2", "it was left by the walk-away option");
	same(smmDGet(kSmmDHaltKindKey), "", "no halt");

	freshChoice(1234, string [int] {1: "Leave", 2: "Stay"});
	smmDRun("");
	same(order, "open free grind", "an unknown choice still stops the run after the task");
	same(smmDGet(kSmmDHaltKindKey), "INVARIANT", "as an invariant");
	same(takenText(), "", "and no option is taken");

	freshChoice(0, string [int] {});
	smmDTestInEncounter = true;
	smmDTestChoice = 1647;
	clear(smmDTestChoiceOptions);
	smmDTestChoiceOptions[1] = "Mine the Vein";
	smmDTestChoiceOptions[3] = "Leave the vein alone";
	smmDRun("");
	same(order, "open free grind comp forced garbo lab final close", "a known choice open at the start is left before the run begins");
	same(takenText(), "3", "by its leaving option, not by mining");
	freshChoice(0, string [int] {});
	smmDTestInEncounter = true;
	smmDTestChoice = 1328;
	clear(smmDTestChoiceOptions);
	smmDTestChoiceOptions[2] = "speakers";
	smmDTestPreflightProblem = "smmDaily is for unrestricted aftercore, out of Ronin";
	smmDRun("");
	same(takenText(), "", "a run the preflight refuses leaves even a known choice alone");
	same(order, "", "and runs nothing");
	smmDTestPreflightProblem = "";
	smmDTestInEncounter = false;
	openChoice = 0;

	string [int] none = smmDCapacityLockLinesFrom(false, "", 5, 15, "", "Stooper");
	check(count(none) == 0, "status says nothing about the capacity lock when it is not active");
	string [int] lines = smmDCapacityLockLinesFrom(true, "20261221:3:2771003", 15, 15, "tuxedo shirt", "Stooper");
	check(count(lines) == 3 && lines[0].contains_text("_smm.diet.capacityLock") && lines[1].contains_text("tuxedo shirt")
		&& lines[2].contains_text("smmdaily run diet.finish"), "an active capacity lock shows the lock, the worn gear and the recovery command");
}

void main() {
	smmDTestMode = true;
	smmDJournalOverride = "smm-daily-test-order.txt";
	addStub(0, "t.open", "stubOpen", false);
	addStub(3, "t.free", "stubFree", false);
	addStub(3, "t.grind", "stubGrind", true);
	addStub(4, "t.comp", "stubComp", true);
	addStub(5, "forced.nc", "stubForced", true);
	addStub(5, "garbo", "stubGarbo", true);
	addStub(5, "crimbo.labyrinth", "stubLab", true);
	addStub(6, "t.final", "stubFinal", true);
	addStub(7, "close.report", "stubClose", false);
	smmDHookDeferredAfter = "stubDeferredAfter";
	smmDHookProtectedTurns = "stubProtected";
	testOrder();
	testLeaveTurns();
	testHealSoftCritical();
	testJournalRetry();
	testOpenChoice();
	fresh(); // leave an empty test journal behind
	if (failures == 0) print("PASS smmDailyOrderTest: " + checks + " checks");
	else print("FAILED smmDailyOrderTest: " + failures + " of " + checks + " checks", "red");
}
