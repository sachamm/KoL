// Offline tests for plan v5 1.12 (a)(b)(c)(e)(f) and 1.15's crimboLastCallMin
// (issue #523): last call, garbo's soft rollover stop, the finish after last
// call or a failed garbo.final, the labyrinth after a critical exhaustion and
// the ticket guard. Fixture clock and adventures; nothing reaches the game.

import <smmDailyTasks.ash>
import <smmRufusFake.ash>

int checks;
int failures;
void check(boolean ok, string what) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + what, "red"); } }
void same(string got, string want, string what) {
	check(length(got) == length(want) && got.index_of(want) == 0, what + ": got '" + got + "', want '" + want + "'");
}
int journalCount(string task, string event, string text) {
	int n = 0;
	foreach seq, line in smmDJournal if (line.task == task && line.event == event && line.note.contains_text(text)) n += 1;
	return n;
}
// the journal sequence of the first line for task/event, 0 when none
int journalSeq(string task, string event) {
	foreach seq, line in smmDJournal if (line.task == task && line.event == event) return seq;
	return 0;
}
string bodyOf(string src, string signature) {
	int at = src.index_of(signature);
	if (at < 0) return "";
	int eol = src.index_of("\n", at);
	if (eol > at && src.substring(at, eol).ends_with("}")) return src.substring(at, eol); // a one-line function
	int end = src.index_of("\n}", at);
	return end < 0 ? "" : src.substring(at, end + 2);
}

void freshProps() {
	clear(smmDTestProps);
	clear(smmDJournal);
	smmDJournalLoaded = true;
	smmDJournalWrite();
	smmDTestSecondsToRollover = -1;
	smmDTTestLabyrinthDay = false;
	smmDTaskProblem = "";
	smmDStopRun = "";
	smmDFinishOnly = false;
	smmDTeardownOnly = false;
	smmDSet("smm.daily.runner", "true");
}

// --- pure helpers -----------------------------------------------------------

void testHelpers() {
	// (a) the one reader: last call replaces rolloverBufferMin on a labyrinth day, never shorter
	check(smmDRolloverBufferMinFrom(10, 25, true) == 25, "a labyrinth day's cutoff is crimboLastCallMin");
	check(smmDRolloverBufferMinFrom(10, 25, false) == 10, "any other day keeps rolloverBufferMin");
	check(smmDRolloverBufferMinFrom(10, 0, true) == 10, "crimboLastCallMin = 0 restores rolloverBufferMin (1.15)");
	check(smmDRolloverBufferMinFrom(30, 25, true) == 30, "last call never shortens a longer rolloverBufferMin");
	// n = min(adventures - stop point, floor((seconds to last call - 200) / 9.2))
	check(smmDTLastCallTurnsFrom(144, 100, 6 * 60 - 25 * 60) < 1, "6 minutes before rollover there is no garbo turn before a 25-minute last call");
	check(smmDTLastCallTurnsFrom(144, 100, 300) == 10, "300 seconds to last call: (300 - 200) / 9.2 = 10 turns");
	check(smmDTLastCallTurnsFrom(144, 100, 3600) == 44, "with time to spare: every turn over the stop point, no more");
	check(smmDTLastCallTurnsFrom(100, 100, 3600) == 0, "at the stop point: no turn");
	check(smmDTLastCallTurnsFrom(144, 100, 200) == 0 && smmDTLastCallTurnsFrom(144, 100, 209) == 0 && smmDTLastCallTurnsFrom(144, 100, 210) == 1,
		"the first turn needs 200 seconds of setup and 9.2 seconds");
	check(smmDTLastCallGarboBufferFrom(25) == 20 && smmDTLastCallGarboBufferFrom(5) == 0 && smmDTLastCallGarboBufferFrom(0) == 0,
		"garbo_rolloverBuffer for the call is crimboLastCallMin - 5");
	same(smmDTGarboTurnsCommand(10, "", true), "garbo 10 nodiet", "last call runs garbo <n> nodiet");
	same(smmDTGarboTurnsCommand(3, "nodiet", true), "garbo 3 nodiet", "nodiet is not doubled");
	same(smmDTGarboTurnsCommand(0, "", false), "garbo 1", "never garbo 0, which means no limit");
	// (b) garbo's own rollover stop
	check(smmDTGarboEepFrom(false, 296, 5), "an unfinished garbo 296 seconds before rollover stopped at its own 5-minute guard (2026-12-22)");
	check(smmDTGarboEepFrom(false, 1190, 20), "and at the last-call guard of 20 minutes");
	check(!smmDTGarboEepFrom(true, 100, 5), "a garbo that finished did not stop early");
	check(!smmDTGarboEepFrom(false, 3600, 5), "an unfinished garbo an hour before rollover failed");
	check(smmDTGarboOwnBufferMin("") == 5 && smmDTGarboOwnBufferMin("20") == 20 && smmDTGarboOwnBufferMin("x") == 5, "garbo's own buffer defaults to 5 minutes");
	// (f) the ticket guard: run, anyway or skip
	same(smmDTTicketGuardFrom(false, false, 10, 40, false, false, false), "skip", "10 turns without access that do not reach the stop point: no garbo, no ticket");
	same(smmDTTicketGuardFrom(false, false, 10, 40, false, true, true), "skip", "10 turns the spend-down can take: left to it");
	same(smmDTTicketGuardFrom(false, false, 10, 40, false, false, true), "anyway", "10 turns the spend-down cannot take that reach the stop point: garbo anyway for the nightcap");
	same(smmDTTicketGuardFrom(true, false, 10, 40, false, false, false), "run", "with Dinsey access there is no ticket to buy");
	same(smmDTTicketGuardFrom(false, true, 10, 40, false, false, false), "run", "a nobarf call buys no ticket");
	same(smmDTTicketGuardFrom(false, false, 10, 40, true, false, false), "run", "the split priced the ticket in");
	same(smmDTTicketGuardFrom(false, false, 40, 40, false, false, false), "run", "40 turns pay for the ticket");
	same(smmDTTicketGuardFrom(false, false, 10, 0, false, false, false), "run", "crimboGarboMinTurns = 0 turns the guard off");
	check(smmDTSinkTurnsFrom("garbo nodiet turns=17") == 17 && smmDTSinkTurnsFrom("garbo") == 0, "the excess burn's turn count is read from its command");
	// (c), (e)
	check(smmDTFinishGoesOnFrom("garbo.final", false, true) && smmDTFinishGoesOnFrom("diet.finish", false, true), "a garbo.final or diet.finish failure goes on to the finish on a labyrinth day");
	check(!smmDTFinishGoesOnFrom("garbo", false, true), "a first garbo failure still stops the run (the runner resumes it)");
	check(!smmDTFinishGoesOnFrom("garbo.final", false, false), "and no failure goes on outside a labyrinth day");
	foreach id in $strings[mp.bootstrap, diet, garbo, garbo.final] check(smmDTFinishGoesOnFrom(id, true, true), id + " exhausted keeps the labyrinth and the finish");
	foreach id in $strings[day.open, diet.turngen, diet.finish, forced.nc, breakfast.second] check(!smmDTFinishGoesOnFrom(id, true, true), id + " exhausted is teardown as before");
	check(!smmDTFinishGoesOnFrom("garbo", true, false), "outside a labyrinth day an exhaustion is teardown");
	check(smmDTCrimboGarboWaitLiftedFrom(true, false) && smmDTCrimboGarboWaitLiftedFrom(false, true) && !smmDTCrimboGarboWaitLiftedFrom(false, false),
		"the labyrinth stops waiting for garbo once garbo is marked failed, or this run skipped it");
	same(smmDTCrimboReadyFrom("garbo has not finished today", true, false, "on", ""), "", "garbo failed: the labyrinth is ready");
	same(smmDTCrimboReadyFrom("garbo has not finished today", false, false, "on", ""), "garbo has not finished today", "garbo pending: the labyrinth waits");
	same(smmDTRolloverOutfitReadyFrom(true,false,"false"),"","redress even after goodnight");
    check(smmDTRolloverOutfitReadyFrom(true,true,"false")!="","fence outranks redress");
    same(smmDTRolloverOutfitReadyFrom(false, false), "", "no goodnight yet: the outfit goes on");
	check(smmDTRolloverOutfitReadyFrom(true, false) != "", "goodnight dressed for rollover itself");
	check(smmDTRolloverOutfitReadyFrom(false, true) != "", "no gear change while fenced items are out");
}

// --- the real task table and the reader ---------------------------------------

void testWiring() {
	foreach id in $strings[close.outfit, crimbo.shop.close, crimbo.store]
		check(smmDIsTeardownTask(smmDTasks[smmDTaskIndex[id]]), id + " is a teardown task (1.12 c)");
	check(smmDCapacityLockAllowsTask("close.outfit"), "the outfit step is allowed under the capacity lock");
	SmmDTask outfit = smmDTasks[smmDTaskIndex["close.outfit"]];
	check(outfit.phase == 7 && outfit.repeatable && outfit.nobuy && !smmDSpendsTurns(outfit) && !smmDIsCriticalTask(outfit),
		"close.outfit: close phase, every run, never buys, spends no turn, not critical");
	check(smmDTaskIndex["close.unfence"] < smmDTaskIndex["close.outfit"] && smmDTaskIndex["close.outfit"] < smmDTaskIndex["crimbo.shop.close"]
		&& smmDTaskIndex["crimbo.shop.close"] < smmDTaskIndex["crimbo.store"] && smmDTaskIndex["close.outfit"] < smmDTaskIndex["close.spend"],
		"the outfit goes on after unfencing and before any closing buy, then the gem shop and the store");
	same(outfit.mode_plan + "/" + outfit.mode_legacy, "on/on", "close.outfit ships on");
	same(smmDHookFinishGoesOn, "smmDTFinishGoesOn", "the task files answer which failures go on to the finish");
	same(smmDSetting("crimboLastCallMin"), "25", "crimboLastCallMin ships at 25");
	same(smmDSetting("crimboGarboMinTurns"), "40", "crimboGarboMinTurns ships at 40");

	freshProps();
	check(!smmDLabyrinthDayMarked() && smmDRolloverBufferMinNow() == 10, "before the labyrinth day is marked the cutoff is rolloverBufferMin");
	smmDMarkLabyrinthDay();
	check(smmDLabyrinthDayMarked() && smmDLastCallOn() && smmDRolloverBufferMinNow() == 25, "once marked, last call is 25 minutes");
	smmDTestSecondsToRollover = 1800;
	check(smmDSecondsToCutoff() == 300, "30 minutes before rollover there are 300 seconds to last call");
	smmDSet("smm.daily.crimboLastCallMin", "0");
	check(!smmDLastCallOn() && smmDRolloverBufferMinNow() == 10, "crimboLastCallMin = 0: the old cutoff");
	smmDSet("smm.daily.crimboLastCallMin", "");
	smmDSet(kSmmDLabyrinthDayKey, "19991231:0:0");
	check(!smmDLabyrinthDayMarked(), "yesterday's mark does not count");
	smmDReadOnly = true;
	smmDMarkLabyrinthDay();
	smmDReadOnly = false;
	check(!smmDLabyrinthDayMarked(), "a read-only probe (smmdaily decisions) never marks the day");

	// every site reads the one reader
	foreach f in $strings[smmDailyCore.ash, smmDailyCrimbo.ash, smmDailyCrimboLabyrinth.ash, smmDailyHalloween.ash, smmDailyLegacy.ash, smmDailyTasks.ash] {
		string src = file_to_buffer("scripts/" + f).to_string();
		int direct = count(split_string(src, "smmDSettingInt\\(\"rolloverBufferMin\"\\)")) - 1;
		check(direct == (f == "smmDailyCore.ash" ? 1 : 0), f + " reads rolloverBufferMin only through smmDRolloverBufferMinNow (" + direct + " direct reads)");
	}
	string tasks = file_to_buffer("scripts/smmDailyTasks.ash").to_string();
	string fin = bodyOf(tasks, "void smmDTGarboFinal()");
	check(fin.contains_text("smmDTFinishGarboRun(\"garbo.final\"") && !fin.contains_text("smmDTGarboRun("), "garbo.final runs garbo through the last-call and ticket-guard call only");
	string diet = bodyOf(tasks, "void smmDTDietFinish()");
	check(diet.contains_text("smmDTFinishGarboRun(\"diet.finish\"") && !diet.contains_text("smmDTGarboRun(") && diet.contains_text("smmDTGarboFinalFailedToday()"),
		"diet.finish's own garbo goes through the same call, and none after a failed garbo.final");
	// turns over the stop point that diet.finish's garbo call leaves go to plan 2.7's last-call finish (#516)
	check(diet.contains_text("(!finGarboRan || smmDTFinishCutByLastCall) && smmDTAdventuresNow() > stopAt") && diet.contains_text("smmDTFinishShortfallEnds("),
		"diet.finish hands the turns its garbo call leaves (not called, soft stop, cut at last call) to the last-call finish");
	freshProps();
	smmDSet("smm.daily.crimboLastCallNightcap", "true");
	check(!smmDTFinishShortfallEnds(34) && journalCount("diet.finish", "NOTE", "34 adventures over the stop point: last call, the nightcap") == 1,
		"with crimboLastCallNightcap on, the shortfall asks the last-call finish");
	smmDSet("smm.daily.crimboLastCallNightcap", "false");
	check(smmDTFinishShortfallEnds(34) && journalCount("diet.finish", "NOTE", "34 adventures over the stop point: no nightcap this run") == 1,
		"with it off, the turns wait and the run has no nightcap");
	freshProps();
	check(bodyOf(tasks, "void smmDTGarbo()").contains_text("smmDMarkLabyrinthDay()") && bodyOf(tasks, "void smmDTCrimboLabyrinth()").contains_text("smmDMarkLabyrinthDay()"),
		"garbo's nobarf start and the labyrinth mark the labyrinth day");
}

// --- the garbo runner: soft Eep, the garbo buffer, the finish -----------------

string hookCommand;
int hookRuns;
boolean hookFinishes;
int hookSecondsAfter; // the fixture clock when garbo returns, -1 to leave it
string hookBufferSeen;
string hookRufus; // the Rufus quest garbo meets
boolean garboHook(string command) {
	hookRuns += 1;
	hookRufus = rufusCallTestAction == "" ? "" : rufusProperty("questRufus") + ":" + rufusProperty("rufusQuestType");
	hookCommand = command;
	hookBufferSeen = smmDGet("garbo_rolloverBuffer");
	if (hookSecondsAfter >= 0) smmDTestSecondsToRollover = hookSecondsAfter;
	return hookFinishes;
}
void runnerFixture() {
	freshProps();
	smmSpendOperatingTestMode = true;
	clear(smmSpendOperatingTestProperties);
	smmSpendOperatingTestLog = "";
	smmDFenceTestMode = true;
	smmDFenceFileOverride = "smm-daily-test-safefinish-fence.txt";
	SmmDFenceState empty;
	empty.player = my_id().to_int();
	smmDFenceSave(empty);
	smmDFenceLoaded = false;
	smmDSet("smm.daily.garboFence", "false");
	smmDTestCommandHook = "garboHook";
	hookCommand = "";
	hookRuns = 0;
	hookFinishes = true;
	hookSecondsAfter = -1;
	hookBufferSeen = "";
	smmDTestSecondsToRollover = 3600;
}

// No garbo start meets a boss quest that could have been avoided (#604).
void testRufusBeforeGarbo() {
	try {
		foreach task in $strings[garbo, garbo.final, diet.finish] {
			runnerFixture();
			rufusFakeStart("unstarted", "");
			check(smmDTGarboRunFor(task, "garbo 40 nodiet", false), task + ": garbo ran");
			same(hookRufus, "started:artifact", task + ": garbo starts with an artifact quest");
			check(journalCount(task, "NOTE", "Rufus quest for garbo: artifact (shadow bucket), started") == 1, task + ": the journal says which quest");
		}
		runnerFixture();
		smmDLExcessTask = "goodnight.adv.excess";
		smmDSet("_stenchAirportToday", "true");
		rufusFakeStart("unstarted", "");
		check(smmDTOverdrunkSinkRun("Drunkula's wineglass (garbo)", "garbo nodiet turns=10") && hookRufus == "started:artifact", "the overdrunk garbo sink too");
		smmDLExcessTask = "";

		runnerFixture();
		rufusFakeStart("step1", "entity");
		check(smmDTGarboRunFor("garbo", "garbo 40 nodiet", false) && rufusFakeCalls == 1, "a beaten boss is handed in once before garbo");
		same(hookRufus, "unstarted:", "no new quest is taken while the lodestone is held");
		check(rufusHave($item[Rufus's shadow lodestone]) && rufusQuestChoice() == 2, "garbo gets the lodestone, and later quests are artifact quests");

		runnerFixture();
		rufusFakeStart("started", "entity");
		check(smmDTGarboRunFor("garbo", "garbo 40 nodiet", false) && rufusFakeCalls == 0, "an unbeaten boss does not keep garbo from starting");
		check(journalCount("garbo", "NOTE", "boss quest is still active and cannot be dropped, garbo may meet the boss: entity (shadow spire), started") == 1, "but it is journaled");

		runnerFixture();
		rufusFakeStart("step1", "entity");
		rufusFakeNoLodestone = true;
		check(smmDTGarboRunFor("garbo", "garbo 40 nodiet", false) && hookRuns == 1, "a hand-in that fails does not keep garbo from starting");
		check(journalCount("garbo", "NOTE", "was not handed in, garbo can do it") == 1 && smmDStopRun == "" && smmDTaskProblem == "", "it is journaled and is no problem of the task");
		check(journalCount("garbo", "NOTE", "nothing happens") == 0 && rufusQuestChoice() == 2, "without Rufus's page, and the next quest is no boss");

		runnerFixture();
		rufusFakeStart("unstarted", "");
		remove rufusTestState["closed-circuit pay phone"];
		check(smmDTGarboRunFor("garbo", "garbo 40 nodiet", false) && rufusFakeCalls == 0 && journalCount("garbo", "NOTE", "Rufus") == 0, "without the pay phone garbo just starts");
	} finally { rufusFakeEnd(); }
}

void testRunner() {
	// (b) a soft end on every garbo call
	runnerFixture();
	hookFinishes = false;
	hookSecondsAfter = 296;
	boolean done = smmDTGarboRunFor("garbo.final", "garbo -100 nodiet", false);
	check(!done && hookRuns == 1, "garbo ran and returned unfinished");
	check(smmDStopRun == "" && smmDTaskProblem == "", "garbo's own rollover stop is no stop and no problem (1.12 b)");
	check(journalCount("garbo.final", "NOTE", "Eep!") == 1 && smmDGet(kSmmDTGarboFinalFailedKey) == "", "the journal says so, and garbo.final is not recorded as failed");

	runnerFixture();
	hookFinishes = false;
	smmDTGarboRun("garbo", "garbo -10 nobarf");
	check(smmDStopRun.contains_text("garbo did not finish") && smmDTaskProblem.contains_text("command failed"), "an hour before rollover an unfinished garbo still fails and stops the run");

	runnerFixture();
	hookFinishes = false;
	smmDTGarboRun("garbo.final", "garbo -100 nodiet");
	check(smmDStopRun.contains_text("garbo did not finish") && smmDGet(kSmmDTGarboFinalFailedKey) == smmDEpoch(), "outside a labyrinth day a failed garbo.final stops the run as before, and is recorded");

	// (c) on a labyrinth day a failed garbo.final goes on to the finish
	runnerFixture();
	smmDMarkLabyrinthDay();
	hookFinishes = false;
	smmDTGarboRun("garbo.final", "garbo 40 nodiet");
	check(smmDStopRun == "" && smmDTaskProblem.contains_text("command failed"), "a labyrinth day's failed garbo.final records its problem but does not stop the run");
	check(smmDTGarboFinalFailedToday() && journalCount("garbo.final", "NOTE", "goes on to the finish") == 1, "and the finish knows garbo.final failed");
	hookFinishes = true;
	smmDTaskProblem = "";
	smmDTGarboRun("garbo.final", "garbo 40 nodiet");
	check(!smmDTGarboFinalFailedToday(), "a resumed garbo.final that finishes clears it, so diet.finish may spend down again");

	// (a) last call: garbo <n> under garbo_rolloverBuffer = crimboLastCallMin - 5, restored after
	runnerFixture();
	smmDMarkLabyrinthDay();
	smmDSet("_stenchAirportToday", "true");
	smmDSet("garbo_rolloverBuffer", "5");
	smmDTestSecondsToRollover = 1800; // 300 seconds to last call: 10 turns
	check(smmDTFinishGarboRunAt("garbo.final", 144, 100, "", false), "last call: garbo ran");
	same(hookCommand, "garbo 10 nodiet", "garbo.final runs garbo for the 10 turns before last call");
	same(hookBufferSeen, "20", "garbo's own rollover stop is crimboLastCallMin - 5 during the call");
	same(smmDGet("garbo_rolloverBuffer"), "5", "and garbo_rolloverBuffer is restored after");
	same(smmDGet(kSmmDGarboRolloverKey), "", "no saved record is left behind");
	check(smmDTFinishCutByLastCall, "a count last call cut short is recorded as cut");

	runnerFixture();
	smmDMarkLabyrinthDay();
	smmDSet("_stenchAirportToday", "true");
	smmDTestSecondsToRollover = 4 * 3600; // hours before last call: the whole count
	check(smmDTFinishGarboRunAt("diet.finish", 144, 100, "", false), "a last-call day hours before the cutoff: garbo ran");
	same(hookCommand, "garbo 44 nodiet", "for every turn over the stop point");
	check(!smmDTFinishCutByLastCall, "a full count is not a last-call cut, so turns it gains are spent down again");

	runnerFixture();
	smmDMarkLabyrinthDay();
	smmDSet("_stenchAirportToday", "true");
	smmDTestSecondsToRollover = 1800;
	hookFinishes = false;
	hookSecondsAfter = 1190; // garbo stopped at its 20-minute guard
	check(!smmDTFinishGarboRunAt("diet.finish", 144, 100, "", false), "diet.finish's last-call garbo stopped at its own guard");
	check(smmDStopRun == "" && smmDTaskProblem == "", "a soft end at the raised guard too");
	same(smmDGet("garbo_rolloverBuffer"), "", "an unset garbo_rolloverBuffer is unset again after the call");

	runnerFixture();
	smmDMarkLabyrinthDay();
	smmDTestSecondsToRollover = 6 * 60;
	check(!smmDTFinishGarboRunAt("garbo.final", 144, 100, "", false) && hookRuns == 0, "6 minutes before rollover garbo is not called");
	check(journalCount("garbo.final", "NOTE", "garbo is not called") == 1, "the journal says why");

	runnerFixture();
	smmDSet("smm.daily.crimboLastCallMin", "0");
	smmDMarkLabyrinthDay();
	smmDSet("_stenchAirportToday", "true");
	smmDTestSecondsToRollover = 1800;
	check(smmDTFinishGarboRunAt("garbo.final", 144, 100, "", false), "crimboLastCallMin = 0: garbo runs");
	same(hookCommand, "garbo -100 nodiet", "as before, down to the stop point (1.15)");
	same(hookBufferSeen, "", "with garbo's rollover stop untouched");

	// (f) the ticket guard on garbo.final and diet.finish
	runnerFixture();
	smmDMarkLabyrinthDay();
	smmDTestSecondsToRollover = 1800; // 10 of 44 turns before last call
	check(!smmDTFinishGarboRunAt("garbo.final", 144, 100, "", false) && hookRuns == 0, "10 turns left without Dinsey access: no garbo call, no ticket");
	check(journalCount("garbo.final", "NOTE", "ticket guard") == 1, "the guard is journaled");

	runnerFixture();
	check(smmDTFinishGarboRunAt("garbo.final", 110, 100, "", false) && hookRuns == 1, "10 turns that reach the stop point the spend-down could not take: garbo anyway");
	same(hookCommand, "garbo -100 nodiet", "down to the stop point");
	check(journalCount("garbo.final", "NOTE", "garbo runs anyway") == 1, "and the journal says why");

	runnerFixture();
	smmDMarkLabyrinthDay();
	smmDTestSecondsToRollover = 4 * 3600;
	check(smmDTFinishGarboRunAt("garbo.final", 110, 100, "", true) && hookRuns == 1, "a count the split chose with the ticket priced in runs");
	runnerFixture();
	smmDMarkLabyrinthDay();
	smmDTestSecondsToRollover = 1800; // last call cuts the split's 44 turns to 10
	check(!smmDTFinishGarboRunAt("garbo.final", 144, 100, "", true) && hookRuns == 0, "a split-priced count that last call cuts short is not priced: no garbo, no ticket (pre-review P2)");

	// a longer rolloverBufferMin sets the cutoff, and garbo's own stop follows it
	runnerFixture();
	smmDMarkLabyrinthDay();
	smmDSet("smm.daily.rolloverBufferMin", "30");
	smmDSet("_stenchAirportToday", "true");
	smmDTestSecondsToRollover = 4 * 3600;
	check(smmDTFinishGarboRunAt("garbo.final", 144, 100, "", false), "garbo ran");
	same(hookBufferSeen, "25", "garbo_rolloverBuffer is the cutoff in force less 5 (pre-review P3)");

	// a garbo.final that finishes clears an earlier failure of the day
	runnerFixture();
	smmDMarkLabyrinthDay();
	smmDSet(kSmmDTGarboFinalFailedKey, smmDEpoch());
	check(smmDTGarboFinalFailedToday(), "an earlier garbo.final failure of the day stands until one finishes");
	smmDTGarboRunFor("garbo.final", "garbo 40 nodiet", false, 0);
	check(!smmDTGarboFinalFailedToday(), "and a garbo.final that finishes clears it");

	runnerFixture();
	smmDMarkLabyrinthDay();
	smmDTestSecondsToRollover = 4 * 3600;
	check(smmDTFinishGarboRunAt("diet.finish", 150, 100, "", false) && hookRuns == 1, "40 or more turns run without access");
	same(hookCommand, "garbo 50 nodiet", "for every turn over the stop point when there is time");
}

// --- the overdrunk burn ----------------------------------------------------------

void testBurn() {
	runnerFixture();
	smmDLExcessTask = "goodnight.adv.excess";
	check(!smmDTOverdrunkSinkRun("Drunkula's wineglass (garbo)", "garbo nodiet turns=10") && hookRuns == 0, "10 excess turns without Dinsey access: no garbo call, no ticket");
	check(journalCount("goodnight.adv.excess", "NOTE", "10 adventures over the rollover cap go to the next sink that needs no ticket, or lapse") == 1,
		"#542 the journal says the turns go to the next sink that needs no ticket");

	runnerFixture();
	smmDLExcessTask = "goodnight.adv.excess";
	smmDSet("_stenchAirportToday", "true");
	check(smmDTOverdrunkSinkRun("Drunkula's wineglass (garbo)", "garbo nodiet turns=10") && hookRuns == 1, "with access the burn runs");

	runnerFixture();
	smmDLExcessTask = "goodnight.adv.excess";
	check(smmDTOverdrunkSinkRun("Drunkula's wineglass (garbo)", "garbo nodiet turns=45") && hookRuns == 1, "45 excess turns pay for the ticket");

	runnerFixture();
	smmDLExcessTask = "goodnight";
	smmDMarkLabyrinthDay();
	smmDSet("_stenchAirportToday", "true");
	smmDTestSecondsToRollover = 20 * 60;
	check(!smmDTOverdrunkSinkRun("Drunkula's wineglass (garbo)", "garbo nodiet turns=45") && hookRuns == 0, "no garbo sink starts inside last call");
	check(!smmDTOverdrunkSinkRun("Beach Comb", "ash print(\"UNSAFE_SINK_INSIDE_LAST_CALL\")"), "nor any other sink");
	smmDLExcessTask = "";
}

// --- #542: the excess burn after an always-drunk nightcap ----------------------

string [int] fxSinkCmds;
// The garbo sink goes through the real smmDTOverdrunkSinkRun (fence, last
// call, ticket guard, the runner's command hook); the Beach Comb is simulated.
boolean fxSinkRunner(string name, string command) {
	fxSinkCmds[count(fxSinkCmds)] = command;
	if (smmDTIsGarboSinkCommand(command)) {
		boolean ran = smmDTOverdrunkSinkRun(name, command);
		if (ran) gOverdrunkTestAdventures -= smmDTSinkTurnsFrom(command);
		return ran;
	}
	if (command.starts_with("combo ")) { gOverdrunkTestAdventures -= command.substring(6).to_int(); return true; }
	return false;
}
OverdrunkSink [int] fxSinks(int wine, int comb) {
	OverdrunkSink [int] sinks;
	sinks[0] = new OverdrunkSink("Drunkula's wineglass (garbo)", wine, "garbo nodiet turns=%d");
	sinks[1] = new OverdrunkSink("Beach Comb", comb, "combo %d");
	return sinks;
}
void testExcessBurn() {
	string savedRunner = gOverdrunkSinkRunner;
	try {
		gOverdrunkSinkRunner = "fxSinkRunner";
		// the no-Dinsey short burn: the ticket guard skips garbo, the Beach Comb takes the turns
		runnerFixture();
		smmDLExcessTask = "goodnight.adv.excess";
		clear(fxSinkCmds);
		gOverdrunkTestAdventures = 100;
		int left = burnOverdrunkExcessFrom(12, fxSinks(4500, 1000), -1, 0);
		check(hookRuns == 0 && count(fxSinkCmds) == 2 && fxSinkCmds[1] == "combo 12" && left == 0 && gOverdrunkTestAdventures == 88,
			"#542 12 excess without Dinsey access: no garbo ticket, the Beach Comb (no ticket) burns all 12 (left " + left + ")");
		check(gOverdrunkLapseWhy == "", "#542 nothing lapses");
		// the time-limited burn: 5 turns fit before the cutoff, garbo with the wineglass takes them, 7 lapse
		runnerFixture();
		smmDLExcessTask = "goodnight.adv.excess";
		smmDSet("_stenchAirportToday", "true");
		clear(fxSinkCmds);
		gOverdrunkTestAdventures = 100;
		left = burnOverdrunkExcessFrom(12, fxSinks(4500, 1000), 5, 0);
		check(hookRuns == 1 && hookCommand.contains_text("turns=5") && left == 7 && gOverdrunkTestAdventures == 95,
			"#542 a partial burn: garbo for the 5 turns before the cutoff, 7 lapse (" + hookCommand + ", left " + left + ")");
		check(gOverdrunkLapseWhy.contains_text("time to the cutoff leaves room for only 5"), "#542 and why: " + gOverdrunkLapseWhy);
		// no sink with a positive value: all lapse, and why
		clear(fxSinkCmds);
		left = burnOverdrunkExcessFrom(12, fxSinks(0, 0), -1, 0);
		check(left == 12 && count(fxSinkCmds) == 0 && gOverdrunkLapseWhy.contains_text("no sink with a positive value"), "#542 no sink: 12 lapse (" + gOverdrunkLapseWhy + ")");
		check(burnOverdrunkExcessFrom(0, fxSinks(4500, 1000), -1, 0) == 0 && burnOverdrunkExcessFrom(-4, fxSinks(4500, 1000), 3, 0) == 0, "#542 no excess, no burn");
	} finally {
		gOverdrunkSinkRunner = savedRunner;
		gOverdrunkTestAdventures = -1;
		smmDLExcessTask = "";
	}
	// the turns the burn may spend
	check(smmDBurnTurnsFrom(-1, true) == 0 && smmDBurnTurnsFrom(-60, false) == 0, "#542 inside the cutoff no sink starts (1.12 b)");
	check(smmDBurnTurnsFrom(300, true) == 10 && smmDBurnTurnsFrom(150, true) == 0 && smmDBurnTurnsFrom(2100, true) == 206, "#542 on a last-call day, (seconds - 200) / 9.2 turns");
	check(smmDBurnTurnsFrom(300, false) == -1, "#542 otherwise no limit (garbo stops at its own rollover buffer)");
	string legacy = file_to_buffer("scripts/smmDailyLegacy.ash").to_string();
	string burn = bodyOf(legacy, "void smmDLBurnExcess(string task)");
	check(burn.contains_text("gOverdrunkBurnMax = smmDBurnTurnsNow()") && burn.contains_text("adventures over the rollover cap lapse: ") && burn.contains_text("gOverdrunkBurnMax = -1") && !burn.contains_text("finally"),
		"#542 goodnight.adv.excess and goodnight burn within the time left and journal what lapses");
	check(bodyOf(legacy, "void smmDLGoodNightExcess()").contains_text("smmDLBurnExcess(\"goodnight.adv.excess\")") && bodyOf(legacy, "void smmDLGoodNight(boolean legacyClose)").contains_text("smmDLBurnExcess(\"goodnight\")"),
		"#542 both burns go through it");
	check(smmDTExcessTooLateFrom(12).contains_text("12 adventures over the rollover cap lapse") && smmDTExcessTooLateFrom(0) == "too close to rollover to spend turns",
		"#542 goodnight.adv.excess inside the buffer says how many lapse");
	check(smmDTasks[smmDTaskIndex["goodnight.adv.excess"]].ready_fn == "smmDTExcessReady", "#542 goodnight.adv.excess uses that readiness");

	// diet.finish: every exit that cannot spend down sober asks the last-call finish
	check(smmDTFinishPartFrom(true, 12) == "finish pgtier=finish lastcall overdrunk=0 burnturns=12" && smmDTFinishPartFrom(true, -1) == "finish pgtier=finish lastcall overdrunk=0"
		&& smmDTFinishPartFrom(false, 12) == "finish pgtier=finish", "#542 the last-call finish's words carry the burn's limit");
	freshProps();
	smmDSet("smm.daily.crimboLastCallNightcap", "true");
	check(smmDTLastCallInstead("x over") && journalCount("diet.finish", "NOTE", "x over: last call, the nightcap with them held; what passes 200 is burned overdrunk") == 1,
		"#542 crimboLastCallNightcap on: the last-call finish");
	smmDSet("smm.daily.crimboLastCallNightcap", "false");
	check(!smmDTLastCallInstead("y over") && journalCount("diet.finish", "NOTE", "y over: no nightcap this run") == 1, "#542 off: the day ends without it, as before plan 2.7");
	freshProps();
	string tasks = file_to_buffer("scripts/smmDailyTasks.ash").to_string();
	string diet = bodyOf(tasks, "void smmDTDietFinish()");
	string [int] exits = {"but rollover is too close", "labyrinth spend-down reached rollover buffer", "turns < ticket; no garbo", "garbo.final failed today", "but garbo is not ready", "the spend-down did not settle"};
	foreach i, exitText in exits {
		int at = diet.index_of(exitText);
		int callAt = at < 0 ? -1 : diet.last_index_of("smmDTLastCallInstead(", at);
		check(at > 0 && callAt > 0 && at - callAt < 200 && diet.substring(at, diet.index_of("\n", at)).contains_text("lastCall = true; continue;"),
			"#542 diet.finish: '" + exitText + "' asks the last-call finish");
	}
	check(!diet.contains_text("198") && !diet.contains_text("the nightcap waits for the stop point"), "#542 no 198 test and no waiting exit left");
	check(diet.contains_text("asked to spend down after last call"), "#542 a last call that still asks for a spend-down is a fault");
}

// --- the engine: a labyrinth day's finish with stub tasks -----------------------

string order;
boolean fxOverdrunkNow;
int fxAdventures;
int fxStopAt;
boolean fxGarboFails;
boolean fxDietFails;
boolean fxFinalFails;
void note(string id) { order += (order == "" ? "" : " ") + id; }
void fxDiet() {
	note("diet");
	if (fxDietFails) smmDTaskProblem = smmDTDietEarlyProblem("diet", "failed:unverified_price:gunner's daughter");
}
void fxGarbo() { note("garbo"); if (fxGarboFails) { smmDTaskProblem = "command failed: garbo"; smmDStopRun = "garbo did not finish; smmdaily run starts it again"; } }
void fxGrind() { note("grind"); }
string fxLabReady() {
	return smmDTCrimboReadyFrom(smmDTAfterGarboReady(), smmDGet("_smm.daily.failed.garbo") == smmDEpoch(), smmDFinishOnly, "on", "");
}
int fxClockAfterLab; // the fixture clock once the labyrinth is done, -1 to leave it
void fxLab() { note("lab"); if (fxClockAfterLab >= 0) smmDTestSecondsToRollover = fxClockAfterLab; }
string fxAfterGarbo() { return smmDTAfterGarboReady(); }
void fxFinal() {
	note("final");
	if (fxFinalFails) smmDTGarboRun("garbo.final", "garbo -" + fxStopAt + " nodiet"); // through the real runner (hookFinishes = false)
	else fxAdventures = fxStopAt;
}
boolean fxOverdrunk() { return fxOverdrunkNow; }
void fxDietFinish() {
	if (fxAdventures <= fxStopAt) { note("nightcap"); fxOverdrunkNow = true; }
	else note("no-nightcap");
}
string fxOverdrunkReady() { return fxOverdrunkNow ? "" : "the nightcap is not in yet"; }
void fxGoodnight() { note("goodnight"); }
void fxOutfit() { note("outfit"); }
void fxShop() { note("shop"); }
void fxStore() { note("store"); }
// plan v5 1.12(d) (#524): the store pass after the labyrinth, with its real readiness rule
string fxStoreLabReady() { return smmDTStoreAfterLabReadyFrom("", smmDLabyrinthDayMarked(), smmDTaskPending("crimbo.labyrinth")); }
void fxStoreLab() { note("storelab"); }
void fxNoop() {}

void stubTable() {
	clear(smmDTasks);
	clear(smmDTaskIndex);
	smmDTAdd(1, "diet", "stub diet", "", "", "fxDiet", "", "", "on", "on");
	smmDTAdd(3, "t.grind", "stub grind", "", "", "fxGrind", "", "turns", "on", "on");
	smmDTAdd(5, "garbo", "stub garbo", "", "", "fxGarbo", "", "turns", "on", "on");
	smmDTAdd(5, "crimbo.labyrinth", "stub labyrinth", "fxLabReady", "", "fxLab", "", "turns", "on", "on");
	smmDTAdd(5, "crimbo.store.lab", "stub store pass", "fxStoreLabReady", "", "fxStoreLab", "", "nobuy", "on", "on");
	smmDTAdd(6, "garbo.final", "stub garbo.final", "fxAfterGarbo", "", "fxFinal", "", "turns", "on", "on");
	smmDTAdd(6, "diet.finish", "stub diet.finish", "fxAfterGarbo", "fxOverdrunk", "fxDietFinish", "", "", "on", "on");
	smmDTAdd(6, "goodnight", "stub goodnight", "fxOverdrunkReady", "", "fxGoodnight", "", "", "on", "on");
	smmDTAdd(7, "close.unfence", "stub", "", "", "fxNoop", "", "repeat nobuy", "on", "on");
	smmDTAdd(7, "close.outfit", "the real readiness", "smmDTRolloverOutfitReady", "", "fxOutfit", "", "repeat nobuy", "on", "on");
	smmDTAdd(7, "close.book", "stub", "", "", "fxNoop", "", "repeat nobuy", "on", "on");
	smmDTAdd(7, "crimbo.shop.close", "stub", "", "", "fxShop", "", "", "on", "on");
	smmDTAdd(7, "crimbo.store", "stub", "", "", "fxStore", "", "repeat nobuy", "on", "on");
	smmDTAdd(7, "close.report", "stub", "", "", "fxNoop", "", "repeat nobuy", "on", "on");
}
void freshDay() {
	runnerFixture();
	smmDJournalOverride = "smm-daily-test-safefinish.txt";
	smmDSet("smm.daily.garboLeaveTurns", "-1"); // logged out there are 0 adventures
	order = "";
	fxOverdrunkNow = false;
	fxAdventures = 144;
	fxStopAt = 100;
	fxGarboFails = false;
	fxDietFails = false;
	fxFinalFails = false;
	fxClockAfterLab = -1;
}

void testEngine() {
	// 1.12's test 1: garbo.final cut with 6 minutes left and 44 adventures over the stop point
	freshDay();
	smmDMarkLabyrinthDay();
	fxClockAfterLab = 6 * 60; // the labyrinth ran long
	smmDRun("");
	same(order, "diet grind garbo lab storelab no-nightcap outfit shop store", "6 minutes left, 44 over the stop point: no nightcap, outfit on, then the gem shop and the store");
	check(journalCount("garbo.final", "SKIP", "too close to rollover") == 1 && journalCount("crimbo.store", "END", "") == 1, "garbo.final is cut by last call; crimbo.store END");

	// last call at work: 15 minutes before rollover is inside it, outside the old 10-minute buffer
	freshDay();
	smmDMarkLabyrinthDay();
	fxClockAfterLab = 15 * 60;
	smmDRun("");
	check(!order.contains_text("final") && journalCount("garbo.final", "SKIP", "too close to rollover") == 1, "15 minutes before rollover garbo.final is inside last call");
	freshDay();
	smmDMarkLabyrinthDay();
	smmDSet("smm.daily.crimboLastCallMin", "0");
	fxClockAfterLab = 15 * 60;
	smmDRun("");
	same(order, "diet grind garbo lab storelab final nightcap goodnight shop store", "crimboLastCallMin = 0: the old 10-minute cutoff (1.15)");

	// 1.12's test 2: the same at the stop point: nightcap, the outfit (goodnight's) and the store
	freshDay();
	smmDMarkLabyrinthDay();
	fxClockAfterLab = 6 * 60;
	fxAdventures = 100;
	smmDRun("");
	same(order, "diet grind garbo lab storelab nightcap goodnight shop store", "at the stop point: the nightcap, goodnight (which dresses for rollover), the gem shop and the store");
	check(journalCount("close.outfit", "SKIP", "goodnight has dressed for rollover") == 1 && journalCount("crimbo.store", "END", "") == 1, "close.outfit leaves it to goodnight; crimbo.store END");

	// the outfit step under the diet's capacity lock
	freshDay();
	smmDMarkLabyrinthDay();
	smmDTestSecondsToRollover = 6 * 60;
	smmDSet(kSmmDCapacityLockKey, smmDEpoch());
	smmDRun("");
	check(order.contains_text("outfit shop store") && !order.contains_text("garbo"), "under the capacity lock the outfit still goes on, before the shop and the store");
	check(journalCount("garbo", "SKIP", "Stooper lock") == 1, "while the lock holds other tasks back");

	// 1.12's test 3: garbo failing twice, then crimbo.labyrinth BEGIN follows
	freshDay();
	smmDTTestLabyrinthDay = true; // garbo's stub does not mark the day; the labyrinth says it is one
	fxGarboFails = true;
	smmDRun("");
	same(order, "diet grind garbo", "garbo's first failure stops the run for the runner's resume");
	same(smmDGet(kSmmDHaltKindKey), "TASK_ABORT", "as TASK_ABORT");
	order = "";
	smmDRun("");
	same(order, "garbo lab storelab outfit shop store", "the second failure exhausts garbo; the labyrinth, the outfit, the shop and the store still run");
	int failAt = 0;
	foreach seq, line in smmDJournal if (line.task == "garbo" && line.event == "FAIL") failAt = seq;
	int labAt = 0;
	foreach seq, line in smmDJournal if (line.task == "crimbo.labyrinth" && line.event == "BEGIN" && seq > failAt) labAt = seq;
	check(failAt > 0 && labAt > failAt, "crimbo.labyrinth BEGIN follows garbo's FAIL");
	same(smmDGet(kSmmDHaltKindKey), "CRITICAL_EXHAUSTED", "the day is still CRITICAL_EXHAUSTED");
	check(smmDLabyrinthDayMarked(), "and marked a labyrinth day, so last call holds for the rest of it");
	check(journalCount("garbo.final", "SKIP", "garbo has not finished") == 1, "garbo.final still waits for garbo");

	// outside a labyrinth day the old teardown, now with the outfit, the shop and the store
	freshDay();
	fxGarboFails = true;
	smmDRun("");
	order = "";
	smmDRun("");
	same(order, "garbo outfit shop store", "outside a labyrinth day garbo's exhaustion skips to teardown, which now dresses, makes gem rows and lists");

	// (e): the diet exhausted before garbo on a labyrinth day
	freshDay();
	smmDTTestLabyrinthDay = true;
	fxDietFails = true;
	smmDRun("");
	order = "";
	smmDRun("");
	same(order, "diet lab storelab outfit shop store", "a diet exhausted before garbo still lets the labyrinth spend what is there");
	check(journalCount("diet", "END", "unverified_price:gunner's daughter") == 2
		&& journalCount("diet", "FAIL", "") == 1
		&& journalCount("diet.finish", "SKIP", "garbo has not finished") == 1
		&& journalCount("close.report", "END", "") == 1,
		"two quote failures preserve the guarded nightcap decision and the final report");
	check(!smmDTDietGridFallbackFrom("failed:unverified_price:improved martini", "execute curve=1"),
		"an unverified pregarbo drink never triggers a second execution through grid fallback");

	// (c): garbo.final fails on a labyrinth day; the finish goes on in the same run
	freshDay();
	smmDMarkLabyrinthDay();
	fxFinalFails = true;
	hookFinishes = false;
	smmDRun("");
	same(order, "diet grind garbo lab storelab final no-nightcap outfit shop store", "a failed garbo.final goes on to diet.finish, the outfit, the shop and the store");
	same(smmDGet(kSmmDHaltKindKey), "TASK_ABORT", "TASK_ABORT lets the runner's resume try garbo.final again");
	check(journalCount("garbo.final", "END", "the run goes on to the finish") == 1, "garbo.final's END says the run went on");
	freshDay();
	fxFinalFails = true;
	hookFinishes = false;
	smmDRun("");
	same(order, "diet grind garbo lab final", "outside a labyrinth day a failed garbo.final still stops the run");

	// 1.12(d) (#524): the store pass runs once, right after the labyrinth, and the close's shop and store run again
	freshDay();
	smmDMarkLabyrinthDay();
	smmDRun("");
	same(order, "diet grind garbo lab storelab final nightcap goodnight shop store", "on a labyrinth day crimbo.store.lab follows crimbo.labyrinth; the close's crimbo.shop.close and crimbo.store still run");
	check(journalSeq("crimbo.store.lab", "BEGIN") > journalSeq("crimbo.labyrinth", "END") && journalSeq("crimbo.store.lab", "BEGIN") < journalSeq("garbo.final", "BEGIN"),
		"crimbo.store.lab BEGIN comes after crimbo.labyrinth END and before garbo.final");
	order = "";
	smmDRun("");
	same(order, "store", "a later run the same day does not run the store pass again (only the repeating crimbo.store)");
	freshDay();
	smmDSet("smm.daily.task.crimbo.labyrinth", "off"); // a day without the labyrinth
	smmDRun("");
	check(!order.contains_text("storelab") && journalCount("crimbo.store.lab", "SKIP", "not a labyrinth day") == 1, "outside a labyrinth day the store pass waits: " + order);
}

int dressAttempts;
boolean testCraftDress() {
    dressAttempts+=1;
    smmDSet(kSmmDRolloverDressedKey,(dressAttempts>=3).to_string());
    return dressAttempts>=3;
}

SmmDFCInigoDemand testInigoDemand() {
    return new SmmDFCInigoDemand($item[gimlet],kSmmDFCModeMixing,1);
}

void testCraftMPLease() {
    freshProps();
    smmCraftFileOverride="test-inigo-"+now_to_int()+"-"+random(999999);
    smmRPLedgerTestMode=true;
    smmSpendTestMode=true;
    smmSpendTestDryRun=false;
    smmRPLedgerTestText="mp.current,other,7";
    smmDSet("smm.daily.freeCrafts","act");
    check(gGoodNightMPReserveHook=="smmDFCReserveMP" && smmDSetting("freeCraftsInigos")=="off",
        "goodnight wired but Inigo off by default");
    check(!smmDFCAcquireMP(25),"subsetting must opt in");
    smmDSet("smm.daily.freeCraftsInigos","act");
    smmDFCTestPoolsOverride=true;
    smmDFCTestInigoCost=25;
    smmDFCInigoDemandHook="testInigoDemand";
    smmDFCTestPools.rapid=1;
    call void gGoodNightMPReserveHook();
    check(!gDFCAcquiredMPReserve,"no advisory hold when a passive charge covers demand");
    smmDFCTestPools.rapid=0;
    call void gGoodNightMPReserveHook();
    check(gDFCAcquiredMPReserve && smmDFCMPHeld(smmRPReservations())==25,"durable goodnight acquisition");
    smmDFCReleaseMPReserve();
    check(!gDFCAcquiredMPReserve && smmRPLedgerTestText=="mp.current,other,7","release only our MP");
    check(smmDFCAcquireMP(25),"acquire before crash");
    gDFCAcquiredMPReserve=false;
    string prior=smmRPLedgerTestText;
    int writes=smmDFCPlannerWrites;
    for i from 1 to 3 {
        smmDSet("smm.daily.freeCrafts",i==1 ? "report" : "act");
        smmSpendTestDryRun=i==2;
        smmDForceDry=i==3;
        check(!smmDFCInigoEnabled(),"master or dry veto "+i);
        smmDFCReserveMP();
        smmDFCRecoverPending();
        smmDFCReleaseMPReserve();
        check(smmDFCPlannerWrites==writes && smmRPLedgerTestText==prior,"zero planner writes "+i);
    }
    smmDForceDry=false;
    check(!smmDFCRecoverPending() && !smmDFCRecoverPending() && smmDFCPlannerWrites==writes+1 &&
        smmRPLedgerTestText=="mp.current,other,7","authorized restart clears once");
    smmRPLedgerTestText=prior;
    check(!smmDFCRecoverPending() && !smmDFCAcquireMP(25) && smmDFCPlannerWrites==writes+1 &&
        smmRPLedgerTestText==prior,"never adopt an unleased reservation");
    string [string] state;
    check(smmCraftRead(state),"read retired lease");
    state["mpReserveOwned"]="true"; state["mpEpoch"]=smmDEpoch(); state["mpUnits"]="24";
    check(smmCraftSave(state) && !smmDFCRestoreMP(state) && smmRPLedgerTestText==prior,
        "changed reservation needs reconciliation");
    state["epoch"]="yesterday"; state["mpEpoch"]="yesterday";
    check(smmCraftSave(state) && smmDFCRestoreMP(state) && smmRPLedgerTestText==prior &&
        smmDFCPlannerWrites==writes+1,"rollover cannot clear today's hold");
    smmRPLedgerTestMode=false;
    smmDFCTestPoolsOverride=false;
    smmDFCTestInigoCost=0;
    smmDFCInigoDemandHook="";
    smmRPLedgerTestText="";
    smmSpendTestMode=false;
    smmCraftFileOverride="";
    freshProps();
}

void testCraftStartup() {
    freshProps();
    smmCraftFileOverride="test-recovery-"+now_to_int()+"-"+random(999999);
    smmDFCHookRedress="testCraftDress";
    smmDSet("smm.daily.freeCrafts","act");
    smmDLog("close.spend","BEGIN","test");
    int begin=smmDJournalOpenSeq();
    string origin=smmDEpoch()+"/close.spend/"+begin;
    string [string] state;
    state["epoch"]=smmDEpoch(); state["candidate"]=origin;
    state["checkpointPending"]=origin; state["remaining"]="false";
    state["lastSeq"]="1"; state["op.1.origin"]=origin;
    state["op.1.status"]="filled"; state["op.1.outfit"]="before";
    check(smmCraftSave(state),"fixture persisted before startup");
    check(smmDFCRecoverPending() && smmDGet(kSmmDHaltKindKey)=="TASK_ABORT" && smmDStopRun=="","drift stops before ordinary work");
    smmDSet(kSmmDRolloverDressedKey,"true");
    smmDStopRun="workshed intervention";
    check(smmDFCRecoverPending() && dressAttempts==0 && smmDStopRun=="workshed intervention","preserve workshed stop");
    smmDStopRun="";
    smmDSet("smm.daily.task.close.outfit","off");
    check(smmDFCRecoverPending() && dressAttempts==0,"disabled outfit leaves obligation");
    smmDSet("smm.daily.task.close.outfit","on");
    for i from 1 upto 2 {
        check(smmDFCRecoverPending() && smmCraftRead(state) && state["redress"]==origin && dressAttempts==i,"repeated dressing failure "+i);
        smmDSet(kSmmDRolloverDressedKey,"true");
    }
    check(smmDFCRecoverPending() && dressAttempts==3 && smmCraftRead(state) && state["redress"]=="" && state["candidate"]=="","successful recovery retires only this attempt");
    check(!smmDFCRecoverPending() && journalCount("close.spend","NOTE","craft recovery settled")==1,"next startup cannot duplicate NOTE");
    smmDRecoverState();
    same(smmDGet("_smm.daily.error.close.spend"),"","no resurrected error");
    smmDLog("close.spend","BEGIN","next");
    state["candidate"]=smmDEpoch()+"/close.spend/"+smmDJournalOpenSeq();
    smmDCheckpoint("close.spend","END","finished",1,false,false,0,"");
    check(smmCraftSave(state),"normal checkpoint");
    smmDFCNormalEnd("close.spend");
    check(!smmDFCRecoverPending() && journalCount("close.spend","NOTE","craft recovery settled")==1,"normal END needs no clearing NOTE");
    check(smmCraftRead(state),"reload retired generation");
    smmDLog("close.spend","BEGIN","older");
    string older=smmDEpoch()+"/close.spend/"+smmDJournalOpenSeq();
    state["candidate"]=older; state["redress"]=older;
    state["checkpointPending"]=older; state["remaining"]="false";
    state["op.1.origin"]=older;
    check(smmCraftSave(state),"older redress recorded");
    smmDCheckpoint("close.spend","END","older interrupted",1,false,false,0,smmDFCRedressError);
    smmDLog("close.spend","BEGIN","newer");
    smmDCheckpoint("close.spend","END","newer failure",2,false,false,0,"unrelated");
    int beforeDress=dressAttempts;
    check(smmDFCRecoverPending() && dressAttempts==beforeDress && smmCraftRead(state) && state["closed."+older]=="archive" &&
        smmDGet("_smm.daily.error.close.spend")=="unrelated","superseded attempt never changes gear or clears later error");
    smmDFCHookRedress=""; smmCraftFileOverride=""; smmSpendAbortPortfolio=false;
    freshProps();
    smmCraftFileOverride="test-final-deposit-"+now_to_int()+"-"+random(999999);
    clear(state);
    clear(smmCraftFixturePrefs);
    state["epoch"]=smmDEpoch();
    smmDLog("close.spend","BEGIN","deposit test");
    string depositOrigin=smmDEpoch()+"/close.spend/"+smmDJournalOpenSeq();
    for step from 1 upto 2 {
        string id=smmMuseumBeginDeposit(state,$item[gimlet],1,depositOrigin);
        state[id+".inventory"]="1";
        check(id!="" && smmCraftSave(state) && smmMuseumFinishDeposit(state,id,$item[gimlet],1,true,0,1,1,0,step==2),
            "confirmed Daily deposit "+step);
        check(smmCraftRead(state) && smmDFCChildrenComplete(state,depositOrigin)==(step==2),"only final deposit completes work");
    }
    // Simulate termination after settlement and before the ordinary END.
    clear(smmDJournal); smmDJournalLoaded=false;
    check(smmDFCRecoverPending() && !smmDFCRecoverPending() && smmCraftRead(state) && state["candidate"]=="" &&
        journalCount("close.spend","NOTE","craft recovery settled")==1 && smmDGet("_smm.daily.error.close.spend")=="",
        "final deposit recovers exactly once before END");
    smmCraftFileOverride=""; clear(smmCraftFixturePrefs);
    freshProps();
}

boolean spendHook(string command) {
	if (command.starts_with("garbo ")) {
		hookRuns += 1;
		same(command, "garbo " + smmDTTestAdventures + " nodiet", "only the requested count runs");
		smmDTTestAdventures = hookRuns == 1 ? 23 : hookRuns == 2 ? 1 : 0;
		smmDSet("_garboCompleted", "yes");
	} else {
		boolean drink = smmDTTestAdventures == 0;
		check((smmDGet("_smm.daily.done.garbo.final") == smmDEpoch()) == drink, "only the settled spend-down counts before drinking");
		smmDTTestOverdrunk = drink;
		smmDSet("_smm.diet.finishStatus", smmDGet("_smm.diet.finishToken") + (drink ? "|ok" : "|need_spend_down"));
	}
	return true;
}

string cutoffCase;
boolean cutoffHook(string command) {
	check(!smmDTTestOverdrunk, "no command after drinking");
	if (command.starts_with("garbo ")) {
		hookRuns += 1;
		same(command, hookRuns == 1 ? "garbo 184 nodiet" : "garbo 88 nodiet", "only turns before cutoff");
		smmDTTestAdventures = hookRuns == 1 ? 158 : 73;
		smmDSet("_garboCompleted", "yes");
		return cutoffCase != "worker failure" || hookRuns != 1;
	}
	boolean drink = command.contains_text(" lastcall");
	check(smmDGet("_smm.daily.done.garbo.final") == "", "no early correction before confirmed nightcap");
	if (drink && cutoffCase == "interrupted") { smmDStopRun = "interrupted"; return true; }
	smmDTTestOverdrunk = drink;
	smmDSet("_smm.diet.finishStatus", smmDGet("_smm.diet.finishToken") + (drink ? "|ok" : "|need_spend_down"));
	if (drink) smmDTTestAdventures = 100;
	if (drink && cutoffCase == "stale") smmDSet("_smm.diet.finishStatus", "old|ok");
	if (drink && cutoffCase == "encounter") smmDTestInEncounter = true;
	return true;
}

void testCutoff() {
	foreach scenario in $strings[success, disabled, worker failure, interrupted, no time, stale, encounter] {
		runnerFixture();
		cutoffCase = scenario;
		smmDTTestOverdrunk = false;
		smmDTTestSpendDownEligible = "false";
		smmDTestCommandHook = "cutoffHook";
		smmDMarkLabyrinthDay();
		smmDSet("_stenchAirportToday", "true");
		smmDSet("smm.daily.crimboTurnSplit", "false");
		smmDSet("smm.daily.crimboLastCallNightcap", (scenario != "disabled").to_string());
		smmDSet("valueOfAdventure", "5000");
		smmDSet("_smm.diet.stopAt", "0");
		smmDTestSecondsToRollover = 3395;
		smmDTTestAdventures = 336;
		smmDRunTask(smmDTasks[smmDTaskIndex["garbo.final"]]);
		check(smmDCompletionProblem().contains_text("garbo.final"), scenario + ": still pending at 158");
		smmDJournalLoaded = false;
		smmDRecoverState();
		smmDTestSecondsToRollover = scenario == "no time" ? 1600 : 2510;
		smmDRunTask(smmDTasks[smmDTaskIndex["diet.finish"]]);
		smmDTestInEncounter = false;
		if (scenario == "success" || scenario == "no time") {
			int calls = scenario == "success" ? 2 : 1;
			check(hookRuns == calls && smmDTTestOverdrunk && smmDCompletionProblem() == "", scenario + ": confirmed nightcap");
			check(journalCount("garbo.final", "DONE", "accepted last call with " + (calls == 2 ? 73 : 158) + " adventures held") == 1, "reports sober remainder");
			smmDTTestAdventures = 56;
			smmDSet("_smm.daily.done.garbo.final", "");
			smmDJournalLoaded = false;
			smmDRecoverState();
			smmDRunTask(smmDTasks[smmDTaskIndex["garbo.final"]]);
			check(hookRuns == calls && smmDCompletionProblem() == "" && smmDJournalOpenTask() == "", "close resumes without spending");
		} else {
			check(smmDCompletionProblem().contains_text("garbo.final") && journalCount("garbo.final", "DONE", "") == 0,
				scenario + ": no last-call correction");
		}
	}
}

void testFinalSpendDown() {
	runnerFixture();
	clear(smmDTasks);
	clear(smmDTaskIndex);
	smmDTAdd(6, "garbo.final", "final", "", "smmDTGarboFinalDone", "smmDTGarboFinal", "", "", "on", "on");
	smmDTAdd(6, "diet.finish", "finish", "", "smmDTOverdrunk", "smmDTDietFinish", "", "", "on", "on");
	smmDTestCommandHook = "spendHook";
	smmDMarkLabyrinthDay();
	smmDSet("_stenchAirportToday", "true");
	smmDSet("smm.daily.crimboTurnSplit", "false");
	smmDSet("valueOfAdventure", "5000");
	smmDSet("_smm.diet.stopAt", "0");
	smmDTestSecondsToRollover = 14400;
	smmDTTestSpendDownEligible = "false";
	smmDTTestAdventures = 267;
	smmDRunTask(smmDTasks[smmDTaskIndex["garbo.final"]]);
	string error = "_smm.daily.error.garbo.final";
	same(smmDGet(error), smmDTGarboShortfallPrefix() + "0", "23 left is still incomplete");
	check(smmDCompletionProblem().contains_text("garbo.final") && smmDGet("_smm.daily.tries.garbo.final") == "0", "shortfall costs no attempt");
	smmDSet(error, "");
	smmDJournalLoaded = false;
	smmDRecoverState();
	same(smmDGet(error), smmDTGarboShortfallPrefix() + "0", "reload restores the outstanding stop");
	smmDRunTask(smmDTasks[smmDTaskIndex["diet.finish"]]);
	check(hookRuns == 3 && smmDTTestOverdrunk && smmDCompletionProblem() == "", "267, 23, 1 then nightcap closes cleanly");
	check(journalCount("garbo.final", "DONE", "diet.finish") == 1, "exactly one durable correction");
	smmDSet(error, "stale");
	smmDSet("_smm.daily.done.garbo.final", "");
	smmDJournalLoaded = false;
	smmDRecoverState();
	smmDRunTask(smmDTasks[smmDTaskIndex["garbo.final"]]);
	check(smmDCompletionProblem() == "" && hookRuns == 3 && smmDJournalOpenTask() == "", "replay skips final without another call");

	runnerFixture();
	smmDTTestOverdrunk = false;
	smmDTTestAdventures = 2;
	string pending = smmDTGarboShortfallPrefix() + "2";
	smmDCheckpoint("garbo.final", "END", "short", 1, false, false, 7, pending);
	smmDCheckpoint("diet.finish", "BEGIN", "finish", 1, false, false, 7, "");
	smmDTReconcileGarboFinal(2);
	check(smmDGet(error) == pending, "no native completion");
	smmDSet("_garboCompleted", "yes");
	smmDTReconcileGarboFinal(1);
	smmDTTestAdventures = 3;
	smmDTReconcileGarboFinal(3);
	check(smmDGet(error) == pending, "both the old and new stops must be met");
	smmDTTestAdventures = 1;
	foreach problem in $strings[interrupted, postcondition remains false, command failed, old day] {
		smmDSet(error, problem == "old day" ? pending.replace_string(smmDEpoch(), "yesterday").to_string() : problem);
		smmDTReconcileGarboFinal(2);
		check(smmDGet("_smm.daily.done.garbo.final") == "", "keeps " + problem);
	}
	smmDSet(error, pending);
	foreach guard in $strings[encounter, drunk, fence, failure, stop, problem] {
		smmDTestInEncounter = guard == "encounter";
		smmDTTestOverdrunk = guard == "drunk";
		smmDSet(kSmmDFencedKey, guard == "fence" ? "1:1" : "");
		smmDSet(kSmmDTGarboFinalFailedKey, guard == "failure" ? smmDEpoch() : "");
		smmDStopRun = guard == "stop" ? "halt" : "";
		smmDTaskProblem = guard == "problem" ? "command failed" : "";
		smmDTReconcileGarboFinal(2);
		check(smmDGet(error) == pending, "keeps shortfall with " + guard);
	}
	smmDTaskProblem = "";
	smmDSet("_smm.daily.error.other", "unrelated");
	smmDTReconcileGarboFinal(2);
	smmDJournalLoaded = false;
	smmDRecoverState();
	check(smmDJournalOpenTask() == "diet.finish" && smmDGet(error) == "" && smmDGet("_smm.daily.error.other") == "unrelated", "crash before drinking leaves finish open and other errors intact");
	check(smmDGet("_smm.daily.tries.garbo.final") == "1" && smmDMuseumTurnsUsed() == 7, "attempt and Museum counters survive");
	smmDCloseInterrupted();
	check(smmDCompletionProblem().contains_text("diet.finish") && smmDGet(error) == "", "interruption charged only to finish");
	testCutoff();
	smmDTTestAdventures = -1;
	smmDTTestSpendDownEligible = "";
}

void main() {
	smmDTestMode = true;
	smmDJournalOverride = "smm-daily-test-safefinish.txt";
	testHelpers();
	testWiring();
	testCraftMPLease();
	testCraftStartup();
	string hookBefore = smmDTestCommandHook;
	try {
		testRunner();
		testRufusBeforeGarbo();
		testBurn();
		testExcessBurn();
	} finally {
		smmDTestCommandHook = hookBefore;
		smmSpendOperatingTestMode = false;
		smmDFenceTestMode = false;
	}
	SmmDTask [int] savedTasks;
	int [string] savedIndex;
	foreach k, v in smmDTasks savedTasks[k] = v;
	foreach k, v in smmDTaskIndex savedIndex[k] = v;
	string [string] hooks = {
		"deferred": smmDHookDeferredAfter, "protected": smmDHookProtectedTurns, "start": smmDHookRunStart,
		"end": smmDHookRunEnd, "interrupted": smmDHookInterrupted, "before": smmDHookBeforeTask
	};
	try {
		smmDHookDeferredAfter = ""; smmDHookProtectedTurns = ""; smmDHookRunStart = "";
		smmDHookRunEnd = ""; smmDHookInterrupted = ""; smmDHookBeforeTask = "";
		stubTable();
		testEngine();
		testFinalSpendDown();
	} finally {
		clear(smmDTasks);
		clear(smmDTaskIndex);
		foreach k, v in savedTasks smmDTasks[k] = v;
		foreach k, v in savedIndex smmDTaskIndex[k] = v;
		smmDHookDeferredAfter = hooks["deferred"]; smmDHookProtectedTurns = hooks["protected"]; smmDHookRunStart = hooks["start"];
		smmDHookRunEnd = hooks["end"]; smmDHookInterrupted = hooks["interrupted"]; smmDHookBeforeTask = hooks["before"];
		smmDTestCommandHook = hookBefore;
		smmSpendOperatingTestMode = false;
		smmDFenceTestMode = false;
		freshProps(); // leave an empty test journal behind
	}
	if (failures == 0) print("PASS smmDailySafeFinishTest: " + checks + " checks");
	else print("FAILED smmDailySafeFinishTest: " + failures + " of " + checks + " checks", "red");
}
