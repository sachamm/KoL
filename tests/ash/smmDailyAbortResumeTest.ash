// Expected aborts (plan 1.4, issue #391): a task worker that calls abort()
// takes the whole smmdaily run down with it - KoLmafia propagates an ASH
// abort through every caller, and ASH has no catch. What keeps the day is
// (a) the order: on a Crimbo day the grinds run after the labyrinth, so the
// labyrinth has already run, and (b) the runner's bounded resume: each
// 'smmdaily run' after an abort closes the interrupted task, and once it has
// used smm.daily.maxAttempts it is marked FAIL and the run goes on.
//
// Steps 1-3: a deferred grind aborts after the labyrinth has run.
// Steps 11-13: the labyrinth itself aborts twice; on the third run it is marked
// FAIL and the grind deferred behind it runs in its place.
//
// tests/smmdaily-tests.sh runs each three-step scenario in one KoLmafia, as
// the runner's resume commands do. The test preferences live in a data file
// between steps, since each step is a new script invocation.

import <smmDailyCore.ash>

void note(string id) { smmDSet("_test.order", smmDGet("_test.order") + (smmDGet("_test.order") == "" ? "" : " ") + id); }
void stubFirst() { note("first"); }
void stubLab() { note("lab"); }
void stubLabAbort() { note("lab"); abort("ABORT_RESUME_FIXTURE_ABORT"); }
void stubAbort() { note("abort"); abort("ABORT_RESUME_FIXTURE_ABORT"); }
void stubGrind() { note("grind"); }
void stubAfter() { note("after"); }

string stubDeferredAfter(string id) {
	SmmDTask t = smmDTasks[smmDTaskIndex[id]];
	return (t.phase == 3 || t.phase == 4) && t.spends_turns ? "crimbo.labyrinth" : "";
}

void addStub(int phase, string id, string fn, boolean turns) {
	SmmDTask t = smmDNewTask(id, phase, "stub " + id);
	t.do_fn = fn;
	t.spends_turns = turns;
	t.mode_legacy = "on";
	t.mode_plan = "on";
	smmDRegister(t);
}

void main(int step) {
	boolean labAborts = step > 10;
	string watched = labAborts ? "crimbo.labyrinth" : "t.abort";
	string propsFile = "smm-daily-test-abortresume" + (labAborts ? "-lab" : "") + "-props.txt";
	smmDTestMode = true;
	smmDJournalOverride = "smm-daily-test-abortresume" + (labAborts ? "-lab" : "") + ".txt";
	clear(smmDTestProps);
	if (step % 10 == 1) {
		SmmDLine [int] empty;
		map_to_file(empty, smmDJournalOverride);
		map_to_file(empty, smmDJournalArchiveFile(smmDEpoch()));
		smmDSet("smm.daily.runner", "true");
		smmDSet("smm.daily.garboLeaveTurns", "-1");
	} else file_to_map(propsFile, smmDTestProps);
	addStub(0, "t.first", "stubFirst", false);
	if (labAborts) addStub(3, "t.grind", "stubGrind", true);
	else addStub(3, "t.abort", "stubAbort", true);
	addStub(5, "crimbo.labyrinth", labAborts ? "stubLabAbort" : "stubLab", true);
	addStub(6, "t.after", "stubAfter", false);
	smmDHookDeferredAfter = "stubDeferredAfter";
	try {
		smmDRun("");
	} finally {
		map_to_file(smmDTestProps, propsFile);
		print("ABORT_RESUME_" + step + " order=[" + smmDGet("_test.order") + "] tries=" + smmDGet("_smm.daily.tries." + watched)
			+ " failed=" + (smmDGet("_smm.daily.failed." + watched) == smmDEpoch()) + " halt=[" + smmDGet(kSmmDHaltKindKey) + "]");
	}
}
