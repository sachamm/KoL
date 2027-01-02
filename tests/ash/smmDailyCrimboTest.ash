import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

int testGrimoireRunnerCalls;
boolean testGrimoireFenceActiveInTask;
boolean testGrimoireAutoBuyOffInTask;
boolean testGrimoireExternalFenceInTask;
string testGrimoireBlockInTask;
boolean testGrimoireActionableInTask;
boolean testGrimoireOtherTaskFencedInTask;
string testGrimoireProbeReady() { return ""; }
boolean testGrimoireProbeDone() { return false; }
void testGrimoireProbeRun() {
	testGrimoireRunnerCalls += 1;
	testGrimoireFenceActiveInTask = smmDGet("smm.daily.buyFence") != "";
	testGrimoireAutoBuyOffInTask = smmDGet("autoSatisfyWithMall") == "false" && smmDGet("autoBuyPriceLimit") == "-1";
	testGrimoireExternalFenceInTask = smmDCGluttonyBuyFenced();
	testGrimoireBlockInTask = smmDCGluttonyBuyBlockNow(true);
	testGrimoireActionableInTask = smmDCGluttonyBuyActionable(true);
	testGrimoireOtherTaskFencedInTask = smmDBuyFenceExternalFor("other.task");
}

// The labyrinth's reserve from the production calculation (#401 P3): a fixture
// task table with stub ready tests, read through smmDTDeferredProtectedTurns,
// the hook smmDLeaveTurnsNow calls on every labyrinth turn.
boolean fxFishReady = true;
string fxReady() { return ""; }
string fxNotReady() { return "not today"; }
string fxFishReadyFn() { return fxFishReady ? "" : "no Fishy"; }
void fxNoop() {}
void testProtectedIntegrated() {
	SmmDTask [int] savedTasks;
	int [string] savedIndex;
	foreach k, v in smmDTasks savedTasks[k] = v;
	foreach k, v in smmDTaskIndex savedIndex[k] = v;
	clear(smmDTasks);
	clear(smmDTaskIndex);
	try {
		clear(smmDTestProps);
		smmDTAdd(3, "fx.museumA", "Museum grind", "fxReady", "", "fxNoop", "", "turns museum need=9", "on", "on");
		smmDTAdd(3, "fx.museumB", "Museum grind not ready", "fxNotReady", "", "fxNoop", "", "turns museum need=20", "on", "on");
		smmDTAdd(3, "fishing", "sea grind on yesterday's Fishy (never deferred)", "fxReady", "", "fxNoop", "", "turns need=20", "on", "on");
		smmDTAdd(3, "fx.grind", "non-Museum grind", "fxFishReadyFn", "", "fxNoop", "", "turns need=20", "on", "on");
		smmDTAdd(3, "fx.bounty", "no turns", "fxReady", "", "fxNoop", "", "need=50", "on", "on");
		smmDTAdd(4, "fx.completion", "completion fights", "fxReady", "", "fxNoop", "", "turns", "on", "on");
		smmDTAdd(5, "garbo", "garbo", "fxReady", "", "fxNoop", "", "turns", "on", "on");
		smmDTAdd(5, "crimbo.labyrinth", "labyrinth", "fxReady", "", "fxNoop", "", "turns", "on", "on");
		smmDSet("smm.daily.crimboFirst", "true");
		smmDSet("smm.daily.museumTurns", "100");
		smmDSet("smm.daily.completionTurns", "100");
		smmDSet(kSmmCTurnsKey, "30");
		smmDSet("smm.daily.garboLeaveTurns", "10");
		smmDSet(kSmmDCTrialKey, "true");
		smmDTProtectedCache = -1;
		smmDTTestTurnsPlayed = 0;
		smmDTTestAdventures = 100;
		check(smmDTMuseumTurnsRemainingNow() == 9, "integrated: the ready Museum grind's need is committed");
		check(smmDTOtherDeferredTurnsNow() == 20 + 70, "integrated: the deferred non-Museum grind's need and completion budget left are protected, and fishing is excluded");
		check(smmDTProtectedTurnsNow() == 9 + 90 + 0 + 10, "integrated: Museum, other moved tasks, no garbo keep with crimboFirst, garboLeaveTurns");
		smmDTTestLabyrinthKnown = false;
		if (smmDCLLocation() == $location[none])
			check(smmDTDeferredProtectedTurns() == 0 && smmDLeaveTurnsNow() == 10, "integrated: a KoLmafia without the labyrinth has no Crimbo order");
		smmDTTestLabyrinthKnown = true;
		{
			check(smmDTCrimboOrderDay(), "integrated: the fixture day is a Crimbo order day");
			check(smmDTDeferredAfter("fishing") == "" && smmDTDeferredAfter("fx.grind") == kSmmDTCrimboAnchor, "integrated: fishing stays ahead of the labyrinth while other grinds move behind it");
			check(smmDLeaveTurnsNow() == 109, "integrated: the labyrinth leaves the moved tasks' turns");
			smmDSet(kSmmCTurnsKey, "100");
			check(smmDLeaveTurnsNow() == 39, "integrated: a spent completion budget is no longer protected (cache follows completion turns)");
			smmDSet("_smm.daily.museumTurnsUsed", "95");
			check(smmDTMuseumTurnsRemainingNow() == 5 && smmDTMuseumProtectedTurnsNow() == 9 && smmDLeaveTurnsNow() == 9 + 20 + 10,
				"integrated: a ready Museum grind still keeps its full admission need while Museum budget remains (#406 P2)");
			// Readiness changes are picked up once a turn is played or an
			// adventure spent (each counter on its own), with no manual reset.
			fxFishReady = false;
			check(smmDLeaveTurnsNow() == 39, "integrated: within a turn the reserve is reused");
			smmDTTestTurnsPlayed += 1;
			check(smmDLeaveTurnsNow() == 19, "integrated: a grind that stops being ready protects nothing once a turn is played");
			fxFishReady = true;
			smmDTTestAdventures -= 1;
			check(smmDLeaveTurnsNow() == 39, "integrated: a grind that becomes ready is protected once an adventure is spent");
			smmDSet("_smm.daily.museumTurnsUsed", "100");
			check(smmDTMuseumProtectedTurnsNow() == 0 && smmDLeaveTurnsNow() == 20 + 10,
				"integrated: once museumTurns is exhausted, Museum grinds protect nothing");
			smmDSet("_smm.daily.museumTurnsUsed", "95");
			smmDSet("smm.daily.task.fx.grind", "off");
			smmDTTestTurnsPlayed += 1;
			check(smmDLeaveTurnsNow() == 19, "integrated: a grind switched off protects nothing");
			smmDSet("smm.daily.task.fx.grind", "");
			smmDSet("smm.daily.crimboFirst", "false");
			smmDTTestTurnsPlayed += 1;
			check(!smmDTCrimboOrderDay() && smmDTDeferredAfter("fx.grind") == "" && smmDLeaveTurnsNow() == 10,
				"integrated: without crimboFirst no task moves and the labyrinth leaves garboLeaveTurns");
			// Split review P2: a labyrinth stop after the move ends the order, but a
			// task already moved and still pending keeps its turns, for the
			// labyrinth's reserve and for garbo.
			smmDSet("smm.daily.crimboFirst", "true");
			smmDSet(kSmmDCLStopKey, "the labyrinth log could not be written");
			smmDSet(kSmmDDeferredKey, "fx.grind");
			smmDTTestTurnsPlayed += 1;
			check(!smmDTCrimboOrderDay() && smmDTProtectingDeferred() && smmDLeaveTurnsNow() == 39,
				"integrated: a task already moved keeps its turns once the order has ended");
			check(smmDTGarboLeaveFrom(10, smmDTProtectingDeferred(), false, smmDTProtectedTurnsNow()) == 39,
				"integrated: and garbo without nobarf leaves them");
			smmDSet(kSmmDDeferredKey, "fx.gone");
			smmDTTestTurnsPlayed += 1;
			check(!smmDTProtectingDeferred() && smmDLeaveTurnsNow() == 10, "integrated: a recorded id no task has protects nothing");
		}
	} finally {
		clear(smmDTasks);
		clear(smmDTaskIndex);
		foreach k, v in savedTasks smmDTasks[k] = v;
		foreach k, v in savedIndex smmDTaskIndex[k] = v;
		smmDTProtectedCache = -1;
		smmDTTestTurnsPlayed = -1;
		smmDTTestAdventures = -1;
		smmDTTestLabyrinthKnown = false;
		clear(smmDTestProps);
	}
}

// A ready grind with no declared need still needs one adventure above
// garboLeaveTurns to pass the engine's turn gate, so the labyrinth must not
// spend down to exactly garboLeaveTurns (split review P2).
void testZeroNeedIntegrated() {
	SmmDTask [int] savedTasks;
	int [string] savedIndex;
	foreach k, v in smmDTasks savedTasks[k] = v;
	foreach k, v in smmDTaskIndex savedIndex[k] = v;
	clear(smmDTasks);
	clear(smmDTaskIndex);
	try {
		clear(smmDTestProps);
		smmDTAdd(3, "fx.zero", "grind without a declared need", "fxReady", "", "fxNoop", "", "turns", "on", "on");
		smmDTAdd(5, "garbo", "garbo", "fxReady", "", "fxNoop", "", "turns", "on", "on");
		smmDTAdd(5, "crimbo.labyrinth", "labyrinth", "fxReady", "", "fxNoop", "", "turns", "on", "on");
		smmDSet("smm.daily.crimboFirst", "true");
		smmDSet("smm.daily.garboLeaveTurns", "10");
		smmDSet(kSmmDCTrialKey, "true");
		smmDTProtectedCache = -1;
		smmDTTestTurnsPlayed = 0;
		smmDTTestAdventures = 100;
		smmDTTestLabyrinthKnown = true;
		check(smmDTOtherDeferredTurnsNow() == 1 && smmDLeaveTurnsNow() == 11,
			"integrated: a ready grind with no declared need keeps one adventure above garboLeaveTurns");
	} finally {
		clear(smmDTasks);
		clear(smmDTaskIndex);
		foreach k, v in savedTasks smmDTasks[k] = v;
		foreach k, v in savedIndex smmDTaskIndex[k] = v;
		smmDTProtectedCache = -1;
		smmDTTestTurnsPlayed = -1;
		smmDTTestAdventures = -1;
		smmDTTestLabyrinthKnown = false;
		clear(smmDTestProps);
	}
}

string [int] fxDietCmds;
string [int] fxDietReplies;
boolean fxDietFinishMode;
boolean fxDietCommandHook(string command) {
	int idx = count(fxDietCmds);
	fxDietCmds[idx] = command;
	string tok = smmDGet(fxDietFinishMode ? "_smm.diet.finishToken" : "_smm.diet.runToken");
	smmDSet(fxDietFinishMode ? "_smm.diet.finishStatus" : "_smm.diet.runStatus", tok + "|" + ((fxDietReplies contains idx) ? fxDietReplies[idx] : "ok"));
	return true;
}
void runDietFallbackCase(boolean finish, string secondReply, string wantProblem, string label) {
	clear(fxDietCmds); clear(fxDietReplies);
	fxDietFinishMode = finish;
	fxDietReplies[0] = "failed:grid_no_valid_candidate"; fxDietReplies[1] = secondReply;
	smmDTaskProblem = ""; smmDStopRun = "";
	if (finish) smmDTDietFinish(); else smmDTDietRunEarly("diet", "execute fillBase");
	check(count(fxDietCmds) == 2 && contains_text(fxDietCmds[0], "curve=") && contains_text(fxDietCmds[0], "budget=")
		&& !contains_text(fxDietCmds[1], "curve=") && contains_text(fxDietCmds[1], "budget="),
		label + ": one retry drops curve= and keeps budget= (n=" + count(fxDietCmds) + ")");
	check(smmDTaskProblem == wantProblem, label + ": problem '" + smmDTaskProblem + "' == '" + wantProblem + "'");
}
void testDietGridFallbackExecuted() {
	boolean savedTest = smmDTestMode; string savedHook = smmDTestCommandHook; boolean savedActive = smmDTTestActiveDietDay; string savedValArgs = smmDTTestDietValArgs;
	try {
		smmDTestMode = true; smmDTestCommandHook = "fxDietCommandHook";
		smmDTTestActiveDietDay = true; smmDTTestDietValArgs = " curve=1:5000";
		runDietFallbackCase(false, "ok", "", "early diet fallback ok");
		runDietFallbackCase(false, "failed:over_budget", "diet failed (over_budget)", "early diet fallback failure");
		runDietFallbackCase(true, "ok", smmDTOverdrunk() ? "" : "diet.finish reported ok without overdrinking", "diet.finish fallback ok");
		runDietFallbackCase(true, "failed:over_budget", "diet.finish failed (over_budget)", "diet.finish fallback failure");
	} finally {
		smmDTestMode = savedTest; smmDTestCommandHook = savedHook; smmDTTestActiveDietDay = savedActive; smmDTTestDietValArgs = savedValArgs;
		smmDTaskProblem = ""; smmDStopRun = "";
	}
}

// Plan v5 2.7 (#516): diet.finish asks once more with lastcall when rollover is too close.
int runLastCallCase(string firstReply, string secondReply, boolean switchOn, int secondsLeft) {
	clear(fxDietCmds); clear(fxDietReplies);
	fxDietFinishMode = true;
	fxDietReplies[0] = firstReply; fxDietReplies[1] = secondReply;
	smmDSet("smm.daily.crimboLastCallNightcap", switchOn ? "true" : "false");
	smmDSet("smm.daily.rolloverBufferMin", "10");
	smmDTestSecondsToRollover = secondsLeft;
	smmDTTestAdventures = 30;
	smmDSet("_smm.diet.stopAt", "10"); // held above the stop point, whatever the live session holds
	smmDTaskProblem = ""; smmDStopRun = "";
	smmDTDietFinish();
	return count(fxDietCmds);
}
void testLastCallFinish() {
	boolean savedTest = smmDTestMode; string savedHook = smmDTestCommandHook; boolean savedActive = smmDTTestActiveDietDay;
	string savedValArgs = smmDTTestDietValArgs; string savedTail = smmDTTestTailXArg;
	try {
		smmDTestMode = true; smmDTestCommandHook = "fxDietCommandHook";
		smmDTTestActiveDietDay = true; smmDTTestDietValArgs = ""; smmDTTestTailXArg = " tailx=6400";
		string okProblem = smmDTOverdrunk() ? "" : "diet.finish reported ok without overdrinking";
		// last call: the finish is asked again with the word and overdrunk=0, and drinks when it can
		int n = runLastCallCase("need_spend_down", "ok", true, 60);
		check(n == 2 && !contains_text(fxDietCmds[0], "lastcall") && contains_text(fxDietCmds[1], "finish pgtier=finish lastcall overdrunk=0"),
			"last call: the finish is asked once more with lastcall overdrunk=0 (n=" + n + ")");
		check(smmDTaskProblem == okProblem, "last call, room for the nightcap: the finish drinks it ('" + smmDTaskProblem + "')");
		check(contains_text(fxDietCmds[0], " tailx=6400") && contains_text(fxDietCmds[1], " tailx=6400"), "every diet call on a Crimbo day carries tailx");
		// #542: inside the rollover buffer no turn fits, so the burn may take none
		check(contains_text(fxDietCmds[1], "lastcall overdrunk=0 burnturns=0"), "#542 the last-call finish knows no overdrunk turn fits before rollover: " + fxDietCmds[1]);
		// #542: a last-call finish always drinks; asking for a spend-down again is a fault
		n = runLastCallCase("need_spend_down", "need_spend_down", true, 60);
		check(n == 2 && smmDTaskProblem.contains_text("asked to spend down after last call"), "#542 a last call that answers need_spend_down is a problem (n=" + n + ", '" + smmDTaskProblem + "')");
		// a failure of the last-call finish is reported like any finish failure
		n = runLastCallCase("need_spend_down", "failed:over_budget", true, 60);
		check(n == 2 && smmDTaskProblem == "diet.finish failed (over_budget)", "a failed last-call finish is a problem as before");
		// off-setting: the day ends without the nightcap, as before
		n = runLastCallCase("need_spend_down", "ok", false, 60);
		check(n == 1 && smmDTaskProblem == "", "crimboLastCallNightcap=false: left for the next run as before (n=" + n + ")");
		// a plain finish that drinks needs no second call
		n = runLastCallCase("ok", "ok", true, 60);
		check(n == 1 && !contains_text(fxDietCmds[0], "lastcall"), "the nightcap at the stop point needs no last-call word");
		check(smmDTFinishPart(false) == "finish pgtier=finish" && smmDTFinishPartFrom(true, -1) == "finish pgtier=finish lastcall overdrunk=0", "the finish's words");
		smmDSet("smm.daily.crimboLastCallNightcap", "");
		check(smmDTLastCallNightcapOn(), "crimboLastCallNightcap ships on (plan 1.15)");
	} finally {
		smmDTestMode = savedTest; smmDTestCommandHook = savedHook; smmDTTestActiveDietDay = savedActive;
		smmDTTestDietValArgs = savedValArgs; smmDTTestTailXArg = savedTail;
		smmDTestSecondsToRollover = -1; smmDTTestAdventures = -1;
		smmDTaskProblem = ""; smmDStopRun = "";
		clear(smmDTestProps);
	}
	// 1.12(f)'s case as the split sees it: 10 turns are under the ticket, 25 are not
	SmmDCSplit tk; tk.voa = 4500; tk.extras = 40000; tk.ticket = 149000;
	check(!smmDCSGarboProfitableFrom(10, tk) && smmDCSGarboProfitableFrom(25, tk), "10 held: no garbo call and no ticket; 25 held: garbo runs, then the nightcap");
	// X for the melange rule: the vein pass's best value, up to 36 hours old
	int t0 = 1800000000;
	check(smmDCLTailXFormat(t0, 6412.4) == t0 + "|6412", "tail X is stored with the time it was read");
	check(smmDCLTailXFrom(t0 + "|6412", t0 + 3600) == 6412 && smmDCLTailXFrom(t0 + "|6412", t0 + 36 * 3600) == 6412, "a value up to 36 hours old is used");
	check(smmDCLTailXFrom(t0 + "|6412", t0 + 36 * 3600 + 1) == 0 && smmDCLTailXFrom(t0 + "|6412", t0 - 1) == 0, "an older or future value is not");
	check(smmDCLTailXFrom("", t0) == 0 && smmDCLTailXFrom("x|5", t0) == 0 && smmDCLTailXFrom(t0 + "|-5", t0) == 0 && smmDCLTailXFrom(t0 + "|5|6", t0) == 0,
		"no value or a bad one gives tailx=0 (no melange bought)");
	float [string] bx; string [int] bv; bv[0] = "1,2"; bv[1] = "3,4";
	check(smmDCLBestTailXFrom(bv, bx) == -1.0, "no priced vein leaves X as it was");
	bx["1,2"] = 4800.0; bx["3,4"] = 5200.0; bx["9,9"] = 9000.0; check(smmDCLBestTailXFrom(bv, bx) == 5200.0, "X is this pass's best priced vein, under the floor too (a stale entry is not counted)");
	clear(bx); bx["1,2"] = -300.0; check(smmDCLBestTailXFrom(bv, bx) == 0.0, "a day where no vein pays records X=0, so a stale X is overwritten");
}

void main() {
	// chicken vapor: 5 adventures at 4,500 are worth 22,500
	float [string] costs;
	costs["owned"] = 18000;
	costs["rubies"] = 9000;
	costs["mall"] = 20000;
	check(smmDCVaporWay(costs, 4500) == "rubies", "the cheapest way under 5 turns wins");
	costs["rubies"] = -1;
	check(smmDCVaporWay(costs, 4500) == "owned", "a way that is not available (-1) is skipped");
	costs["owned"] = -1;
	check(smmDCVaporWay(costs, 4500) == "mall", "the mall at the price cap is the last way");
	costs["mall"] = 22500;
	check(smmDCVaporWay(costs, 4500) == "", "a vapor that costs as much as its 5 adventures is not bought");
	check(smmDCVaporWay(costs, 5000) == "mall", "the comparison follows the turn value");
	costs["mall"] = 0;
	check(smmDCVaporWay(costs, 4500) == "mall", "a free way is taken");
	costs["owned"] = 9000;
	costs["rubies"] = 9000;
	costs["mall"] = 9000;
	check(smmDCVaporWay(costs, 4500) == "owned", "a tie keeps the owned copy before the rubies and the mall");
	remove costs["owned"];
	check(smmDCVaporWay(costs, 4500) == "rubies", "and the rubies before the mall");
	float [string] none;
	check(smmDCVaporWay(none, 4500) == "", "no way at all: no vapor");
	check(smmDCVaporWay(costs, -1) == "", "a negative turn value buys nothing");

	check(smmDCVaporBlock(false, true, false, false) != "", "an old KoLmafia that does not know the vapor does nothing");
	check(smmDCVaporBlock(true, false, false, false) != "", "the setting turns it off");
	check(smmDCVaporBlock(true, true, true, false) != "", "KoLmafia's _chickenVaporUsed stops a second use");
	check(smmDCVaporBlock(true, true, false, true) != "", "so does the task's own mark (no vapor today was decided)");
	check(smmDCVaporBlock(true, true, false, false) == "", "otherwise it is ready");

	string [string] books = smmDCGrimoires();
	check(count(books) == 7 && books["Grimoire of Wrath"] == "Wrath Enthusiast", "seven sin grimoires, Wrath teaches Wrath Enthusiast");
	check(smmDCGrimoireBlock(false, false, 1, 1) != "", "a book this KoLmafia does not know is skipped");
	check(smmDCGrimoireBlock(true, true, 1, 1) != "", "a known skill is not read again");
	check(smmDCGrimoireBlock(true, false, 0, 0) != "", "nothing owned, nothing read");
	check(smmDCGrimoireBlock(true, false, 1, 0) == "", "copy #1 is read for its non-negotiable skill even with 0 spare (#370)");
	check(smmDCGrimoireBlock(true, false, 2, 1) == "", "a spare copy is also read");
	check(smmDCGrimoireApproved("Grimoire of Wrath", "Grimoire of Wrath|Grimoire of Gluttony")
		&& smmDCGrimoireApproved("Grimoire of Gluttony", "Grimoire of Wrath|Grimoire of Gluttony")
		&& !smmDCGrimoireApproved("Grimoire of Sloth", "Grimoire of Wrath|Grimoire of Gluttony")
		&& !smmDCGrimoireApproved("Grimoire of Wrath", "true"), "multi-book '|' approval matches exact book names only");
	check(smmDCGrimoireMaxDeposit("Grimoire of Wrath", false, 1) == 0
		&& smmDCGrimoireMaxDeposit("Grimoire of Wrath", false, 2) == 1
		&& smmDCGrimoireMaxDeposit("Grimoire of Wrath", true, 2) == 2
		&& smmDCGrimoireMaxDeposit("old infernal key", false, 2) == 2, "unread grimoire deposit capped at owned-1 even with multiple copies");

	// exact names only: the pinned KoLmafia (r29555) knows all of these, and
	// a fuzzy match ("Hell rub" finds Hell ruby) must not stand in for them
	check(smmDCItem("chicken vapor").name == "chicken vapor" && smmDCItem("Hell ruby").name == "Hell ruby"
		&& smmDCItem("chicken vap") == $item[none] && smmDCItem("Hell rub") == $item[none], "Crimbo 2026 items resolve on the pinned KoLmafia, by exact name only");
	foreach name, skillName in books
		check(smmDCItem(name).name == name && smmDCSkill(skillName).name == skillName, name + " and " + skillName + " resolve to themselves");
	check(smmDCItem("seal-clubbing club") == $item[seal-clubbing club], "a known name still resolves");
	check(smmDCItem("seal-clubbing") == $item[none], "a partial name does not");
	check(smmDCVaporReady() == "" && smmDCGrimoiresReady() != "", "offline the known vapor is ready and the grimoires, none held, say why they wait");

	// the tasks: grimoires before diet (phase 1), vapor + shop.early in phase 2, freekills in phase 5
	SmmDTask vapor = smmDTasks[smmDTaskIndex["crimbo.vapor"]];
	SmmDTask grimoires = smmDTasks[smmDTaskIndex["crimbo.grimoires"]];
	check(grimoires.phase == 1 && smmDTaskIndex["crimbo.grimoires"] == smmDTaskIndex["diet"] - 1, "crimbo.grimoires runs in phase 1 right before diet (#370)");
	check(vapor.phase == 2 && smmDTaskIndex["crimbo.vapor"] == smmDTaskIndex["deeds"] + 1, "crimbo.vapor runs right after the deeds, before garbo");
	check(!smmDSpendsTurns(vapor) && !smmDSpendsTurns(grimoires), "neither spends turns");
	check(vapor.mode_plan == "on" && vapor.mode_legacy == "off" && grimoires.mode_plan == "on" && grimoires.mode_legacy == "off", "on in the plan profile only");
	check(smmDSettingBool("crimboVapor") && smmDSettingBool("crimboGrimoires"), "both settings default to true");

	// the grimoire gate: never read without today's yes
	check(smmDCGrimoiresReadyFrom(false, "Grimoire of Wrath", "Grimoire of Wrath") != "", "the setting off: never");
	check(smmDCGrimoiresReadyFrom(true, "", "Grimoire of Wrath") == "no unread sin grimoire", "no candidate: nothing to read");
	check(smmDCGrimoiresReadyFrom(true, "Grimoire of Wrath", "") != "", "not asked: not read");
	check(smmDCGrimoiresReadyFrom(true, "Grimoire of Wrath", "false") != "", "answered no: not read");
	check(smmDCGrimoiresReadyFrom(true, "Grimoire of Wrath", "Grimoire of Wrath") == "", "answered yes: read");
	check(smmDCGrimoiresReadyFrom(true, "Grimoire of Gluttony", "Grimoire of Wrath") != "" && smmDCGrimoiresReadyFrom(true, "Grimoire of Wrath", "true") != "", "a yes covers only the book it named");
	check(smmDCGrimoiresDone(), "offline there is nothing to read, so the task is done");

	// the market rule: 0.7 x min(last-day average, median of 20); the pickaxe 0.9 x last day
	string key = "{\"value\":{\"__decimal__\":\"88488.13\"},\"volume\":202,\"date\":\"2026-12-16T15:44:56.761Z\",\"itemId\":12476,\"name\":\"old infernal key\","
		+ "\"sales\":[{\"id\":3,\"date\":\"2026-12-16T15:41:31.000Z\",\"unitPrice\":{\"__decimal__\":\"33933\"},\"quantity\":11},"
		+ "{\"id\":2,\"date\":\"2026-12-16T15:41:29.000Z\",\"unitPrice\":{\"__decimal__\":\"30000\"},\"quantity\":2},"
		+ "{\"id\":1,\"date\":\"2026-12-16T15:41:29.000Z\",\"unitPrice\":{\"__decimal__\":\"40000\"},\"quantity\":1}],"
		+ "\"history\":[{\"itemId\":12476,\"date\":\"2026-12-16T00:00:00.000Z\",\"volume\":68,\"price\":{\"__decimal__\":\"40538.75\"}},"
		+ "{\"itemId\":12476,\"date\":\"2026-12-15T00:00:00.000Z\",\"volume\":134,\"price\":{\"__decimal__\":\"99779.92\"}}]}";
	SmmDCMarket m = smmDCParseMarket(key, 12476);
	check(m.lastDay == 40538.75 && m.lastDayVolume == 68, "the newest daily bucket is the last day, whatever the order: " + m.lastDay + " / " + m.lastDayVolume);
	check(m.median == 33933, "the median of the last sales: " + m.median);
	check(m.overall > 88488 && m.overall < 88489, "Pricegun's own value is kept: " + m.overall);
	check(smmDCRuleValue(m, false).to_int() == 23753, "0.7 x the lower of 40,538.75 and 33,933: " + smmDCRuleValue(m, false));
	check(smmDCRuleValue(m, true).to_int() == 36484, "the pickaxe: 0.9 x the last day: " + smmDCRuleValue(m, true));
	SmmDCMarket thin;
	thin.overall = 2285;
	thin.median = 2799;
	check(smmDCRuleValue(thin, false).to_int() == 1599, "no daily bucket: the all-history average stands in (diamond 1,600)");
	SmmDCMarket nothing;
	check(smmDCRuleValue(nothing, false) == 0 && smmDCListPrice(nothing, 0) == 0, "nothing known: no value, no listing");
	check(smmDCListPrice(m, 0) == 33933, "the listing price is the lower of the last day and the median");
	check(smmDCListPrice(m, 40000) == 40000, "never under the first listing day's valuation");
	check(smmDCListPrice(nothing, 40000) == 0, "no price today: no listing, whatever the floor");
	check(smmDCPriceBlock(100, 2250) != "" && smmDCPriceBlock(1124, 2250) != "", "a price under half the mall price is refused (#362)");
	check(smmDCPriceBlock(1125, 2250) == "" && smmDCPriceBlock(2899, 2486) == "", "a price at or above half the mall price may list");
	check(smmDCPriceBlock(1125, 2251) != "" && smmDCPriceBlock(1126, 2251) == "", "odd mall price: half is not rounded down");
	check(smmDCPriceBlock(2899, 0) != "" && smmDCPriceBlock(2899, -1) != "", "no mall price: nothing listed");
	check(smmMarketAsk(2000, 2486) == 2238 && smmMarketAsk(2899, 2486) == 2899 && smmMarketAsk(2238, 2486) == 2238 && smmMarketAsk(2300, 2486) == 2300 && smmMarketAsk(2237, 2486) == 2238, "the ask is never more than 10% under the mall price (#364)");
	check(smmMarketAsk(1, 2500) == 2250 && smmMarketAsk(1, 10) == 9 && smmMarketAsk(1, 11) == 10, "90% of the mall price, rounded up");
	check(smmMarketAsk(2899, 0) == 0 && smmMarketAsk(2899, -1) == 0 && smmMarketAsk(0, 2486) == 0, "no mall price or no own price: no ask");
	float [int] odd = {0: 5.0, 1: 1.0, 2: 3.0};
	float [int] even = {0: 4.0, 1: 1.0, 2: 3.0, 3: 2.0};
	float [int] empty;
	check(smmDCMedian(odd) == 3 && smmDCMedian(even) == 2.5 && smmDCMedian(empty) == 0, "medians");
	check(smmDCSalesCap(68, false) == 17 && smmDCSalesCap(48, false) == 12 && smmDCSalesCap(1, false) == 1 && smmDCSalesCap(0, false) == 1, "a quarter of the last day, at least 1");
	check(smmDCSalesCap(56, true) == 14 && smmDCSalesCap(6, true) == 1, "store-made items: a quarter too, no longer at most 3 (plan v5 3.2)");
	check(smmDCMakeToday(2, 3, 0) == 5 && smmDCMakeToday(0, 3, 2) == 1 && smmDCMakeToday(0, 1, 4) == 0, "store items to make: Museum gap plus the cap, less what was made");
	check(smmDCListToday(10, 4, 1, 0) == 3 && smmDCListToday(2, 4, 0, 0) == 2 && smmDCListToday(5, 4, 9, 0) == 0, "listing: spare copies up to the day's cap");
	check(smmDCListToday(10, 4, 0, 3) == 1 && smmDCListToday(10, 4, 0, 6) == 0, "unsold shop stock counts against the cap");
	string [string] rows = smmDCOneGemRows();
	check(count(rows) == 6 && rows["slimy hand"] == "Hell amethyst" && rows["cursed top"] == "Hell hematite", "the six 1-gem rows");
	boolean [string] handSold = smmDCHandSold(false);
	check((handSold contains "Crimbonium pickaxe") && (handSold contains "shard of Helletite") && (handSold contains "Grimoire of Gluttony") && (handSold contains "Grimoire of Wrath (used)") && !(handSold contains "old infernal key"), "all 7 grimoires/(used), shards, and opt-out pickaxes are hand-sold");
	boolean [string] handSoldSellPick = smmDCHandSold(true);
	check(!(handSoldSellPick contains "Crimbonium pickaxe") && (handSoldSellPick contains "Grimoire of Wrath"), "crimboSellPickaxe allows auto-listing spare pickaxes while keeping grimoires hand-sold");
	// plan v5 3.1 (#473): the 2,000,000 list floor is gone; crimboSellPickaxe alone decides (handSold above)
	check(!(smmDCHandSold(true) contains "Crimbonium pickaxe") && (smmDCHandSold(false) contains "Crimbonium pickaxe"), "pickaxe auto-list follows crimboSellPickaxe with no mall-price floor");
	check(smmDCRuleValueWithMall(m, false, 20000).to_int() == 14000 && smmDCRuleValueWithMall(nothing, false, 999999999) == 0 && smmDCRuleValueWithMall(nothing, true, 999999999) == 0, "stale-market guard caps downward only and never invents a price without Pricegun data");
	check(smmDCSalesCap(2, false, true) == 5 && smmDCSalesCap(4, false, true) == 5 && smmDCSalesCap(19, false, true) == 5 && smmDCSalesCap(24, false, true) == 6 && smmDCSalesCap(2, true, true) == 1 && smmDCSalesCap(2, false, false) == 1, "early liquidity cap is monotonic (at least 5/day on drops, capped at 3 on store-made)");
	check(smmDCArbitrageOk(500000, 500000, 100, 2000, 2000) && !smmDCArbitrageOk(220000, 220000, 100, 2000, 2000)
		&& !smmDCArbitrageOk(500000, 0, 100, 2000, 2000) && !smmDCArbitrageOk(500000, 500000, 100, 2000, 0), "100-gem arbitrage requires 15% margin and live mall quotes on both sides");
	check(smmDCEarlyLiquidityDateOk("20261215") && smmDCEarlyLiquidityDateOk("20261219") && !smmDCEarlyLiquidityDateOk("20261220") && !smmDCEarlyLiquidityDateOk("20261214"), "early liquidity cap limited to Days 1-5 (Dec 15-19)");
	check(smmDCCraftBeatsMall(100, 2000, 250000) && !smmDCCraftBeatsMall(100, 2000, 150000) && !smmDCCraftBeatsMall(100, 2000, 0) && !smmDCCraftBeatsMall(100, 2000, -1), "utility craft vs mall argmin requires positive live quote");
	check(smmDCEffectiveTurnValueFrom(4500, false, 47500) == 4500 && smmDCEffectiveTurnValueFrom(4500, true, 47500) == 9500, "marginal V_turn uses valueOfAdventure (not crimboStopValue) and raises to Halloween block/5");
	check(smmDCVaporStockpileWorth(1800, 4500) && !smmDCVaporStockpileWorth(2000, 4500), "late-event vapor stockpile threshold");
	check(smmSpendCollectionBudgetFrom(5000000, 120000000, 100000000) == 5000000 && smmSpendCollectionBudgetFrom(5000000, 90000000, 100000000) == 0 && smmSpendCollectionBudgetFrom(5000000, 102000000, 100000000) == 2000000, "smmSpendCollectionBudget scopes meatReserve to close.spend");
	boolean allNames = count(smmDCItemNames()) >= 75;
	foreach i, name in smmDCItemNames() if (name == "") allNames = false;
	check(allNames, "the Crimbo item list");

	// the labyrinth: coordinates
	SmmDCLRoom [int] rooms = smmDCLParseRooms("272,-331|The Quiet Sacrifice Museum|physical; 50,-223 | The Pyroclastic Quicklime Quarry | Hot;bad|The X Y Z;1,2|Barf Mountain;3,4|The Two Words;5,6|The A B Library;7,8|The A B Library|;9,9|The A B Library|cold");
	check(count(rooms) == 2, "good room entries only: " + count(rooms));
	check(rooms[1].pos == "50,-223" && rooms[1].name == "The Pyroclastic Quicklime Quarry" && rooms[1].element == "hot", "spaces trimmed, the element lower case");
	check(count(smmDCLParseRooms("1,1|The A B Library;1,2|The A B Library|")) == 0, "a room without an element is dropped");
	check(count(smmDCLParseRooms("1,1|The Two Words|physical")) == 0 && count(smmDCLWords("The A  B")) == 0, "a room name needs three words");
	check(smmDCGarboExtra(0, 50, 300, 10, 75) == 50 && smmDCGarboExtra(215, 50, 300, 10, 75) == 215 && smmDCGarboExtra(0, 50, 100, 10, 75) == 15,
		"Halloween and the labyrinth together never take garbo under its share");
	check(smmDCLParseRooms(smmDCLFormatRooms(rooms)).count() == 2 && smmDCLFormatRooms(rooms).contains_text("50,-223|The Pyroclastic Quicklime Quarry|hot"), "rooms round-trip");
	string [int] veins = smmDCLParseVeins("272,-331; 269,-332;x");
	check(count(veins) == 2 && veins[1] == "269,-332" && smmDCLFormatVeins(veins) == "272,-331;269,-332", "veins");
	check(smmDCLPlace("The Vexatious Prison Igloo") == "Igloo" && smmDCLPlace("Barf Mountain") == "", "the place word is the last of three");
	check(smmDCLGemMonsters("The Quiet Torture Undercroft") == 3 && smmDCLGemMonsters("The Bestial Sacrifice Quarry") == 1 && smmDCLGemMonsters("The Grody Horror Museum") == 0, "T, Q and U monsters");
	check(smmDCLElementOk("physical") && smmDCLElementOk("hot") && !smmDCLElementOk("cold") && !smmDCLElementOk("sleaze"), "physical and hot rooms only");

	// the room model & v3 EV / safety helpers
	check(smmDCLRate(1, 4) == 0.1875 && smmDCLRate(0, 0) == 2.0 / 12.0, "rate = (drops + 2) / (fights + 12)");
	check(smmDCLPickaxeTerm(0, 0, 2600000).to_int() == 1300, "conservative Beta(1,2000) pickaxe prior: " + smmDCLPickaxeTerm(0, 0, 2600000));
	check(smmDCLPickaxeTerm(5, 0, 2600000).to_int() == 2500, "pickaxe EV capped at 2,500 until 1,000 fights");
	check(smmDCLElementGem("cold") == "Hell sapphire" && smmDCLElementGem("sleaze") == "Hell amethyst", "all 6 element -> gem mappings");
	check(smmDCLTubResists("stench") == "hot|spooky" && smmDCLTubResists("cold") == "stench|sleaze", "5-tub off-element pairing table");
	check(smmDCLNeedsFullHp("physical", "aqm") && smmDCLNeedsFullHp("physical", "nzm") && !smmDCLNeedsFullHp("physical", "tqu") && smmDCLNeedsFullHp("hot", "tqu"), "full HP required for A/N (Init:10000) and elemental rooms");
	check(!smmDCLHpSafe("hot", 2000, 2000, 10000, 3200, 1600, true) && smmDCLHpSafe("hot", 10000, 10000, 10000, 3200, 1600, true) && smmDCLHpSafe("physical", 2000, 2000, 10000, 3200, 1600, true) && !smmDCLHpSafe("physical", 2000, 1900, 10000, 3200, 1600, true), "low-maxHP hot rooms rejected; small-maxHP A/N physical rooms require full HP");
	check(smmDCLStartHpTarget("hot", 100000, 10000, 3200, 1600, true) == 10000 && smmDCLStartHpTarget("physical", 100000, 10000, 3200, 1600, true) == 6400 && smmDCLStartHpTarget("physical", 100000, 10000, 3200, 1600, false) == 3200 && smmDCLHpSafe("hot", 100000, 10000, 10000, 3200, 1600, true) && !smmDCLHpSafe("hot", 100000, 9999, 10000, 3200, 1600, true) && smmDCLHpSafe("physical", 100000, 6400, 10000, 3200, 1600, true), "Crimbo elemental start target caps at crimboHotMaxHp (10,000) and A/N physical at 6,400 instead of healing to 100,000");
	check(smmDCLVeinValue(5.0, 2000.0) == 10000.0 && smmDCLPileValue(8.0, 2000.0, 500.0, 0.0) == 15500.0, "vein & pile EV");
	check(smmDCLPileRequiredRes(45.0, 0) == 3 && smmDCLPileRequiredRes(46.0, 0) == 3 && smmDCLPileRequiredRes(846.0, 0) == 43 && smmDCLPileRequiredRes(45.0, 7) == 7, "pile required res = ceil(d/20) or page override");
	check(smmDCLMoundValue(6000.0, 200.0, false) == 6000.0 && smmDCLMoundValue(6000.0, 200.0, true) == 18000.0, "mound EV with/without meat scaling");
	check(smmDCLSoberValue(4.0, 2500.0, 3000.0) == 7000.0, "sober demon EV");
	check(smmDCLLocketRoomScore("ttq", "t") == 2.0 / 3.0 && smmDCLLocketRoomScore("abc", "ab") == 2.0 / 3.0 && smmDCLLocketRoomScore("xyz", "ab") == 0.0, "locket room score weights repeated letters by 1/3 per slot");
	check(smmDCLFreeKillWorth(true, 1000.0, 4592.0, false, 0) && smmDCLFreeKillWorth(true, 1000.0, 4592.0, true, 4000) && !smmDCLFreeKillWorth(true, 1000.0, 4592.0, true, 5000) && smmDCLFreeKillWorth(true, 7000.0, 4592.0, true, 5000) && !smmDCLFreeKillWorth(true, 4800.0, 4592.0, true, 5000) && !smmDCLFreeKillWorth(true, 1000.0, 4592.0, true, 0), "locket free-kill & brick gate allows profitable self-funding bricks and requires positive quote");
	check(!smmDCLFreeKillWorth(false, 4000.0, 4592.0, false, 0) && smmDCLFreeKillWorth(false, 6000.0, 4592.0, false, 0) && !smmDCLFreeKillWorth(false, 6000.0, 4592.0, true, 6500) && !smmDCLFreeKillWorth(false, 6000.0, 4592.0, true, 0), "post-locket free-kill & brick gate vs garbo baseline");
	check(smmDCLLogTurn("20261217:1:123|99|1,2") == 99 && smmDCLLogTurn("20261217:1:123|119|1,2") == 119 && smmDCLLogTurn("20261217:1:123|99|1,2") < smmDCLLogTurn("20261217:1:123|100|1,2"), "numeric turn extraction sorts 99 before 100");
	check(!smmDCLYieldDriftTripped(19, 10000.0, 100000.0) && smmDCLYieldDriftTripped(20, 59000.0, 100000.0) && !smmDCLYieldDriftTripped(20, 60000.0, 100000.0), "20-fight yield drift circuit breaker");
	check(smmDCLFreeKillMacroOk("use replica bat-oomerang;attack;") && smmDCLFreeKillMacroOk("use shadow brick;attack;") && !smmDCLFreeKillMacroOk("use Hell nostril;attack;") && !smmDCLFreeKillMacroOk("abort;use shadow brick;"), "free-kill macro allowlists only bat-oomerang and shadow brick");
	float nursery = smmDCLRoomValue(0.1875, 45421, 0, 1600, 0, 0);
	check(nursery.to_int() == 8516, "Nursery on its item alone: " + nursery);
	check(smmDCLRoomValue(0, 0, 1, 1600, 0, 0).to_int() == 261 && smmDCLRoomValue(0, 0, 1, 2650, 0, 0).to_int() == 432, "a T/Q/U monster adds about 260 (diamond) or 430 (ruby)");
	check(smmDCLRoomValue(0.1, 10000, 0, 0, 500, 1000) == 500, "the heal cost comes off");
	check(smmDCLRoomCap(0, 12, 0.1875) == 64 && smmDCLRoomCap(2, 12, 0.1875) == 74 && smmDCLRoomCap(1, 1, 0) == 0, "rotation cap: (Museum gap + sales cap) / rate");

	// garbo's leave and the day's budget
	check(smmDCGarboLeave(true, true, false, 3, 300, 10, 75, 0, 50) == 50, "the day's cap");
	check(smmDCGarboLeave(true, true, false, 3, 300, 10, 75, 20, 50) == 30, "less what a rerun already spent");
	check(smmDCGarboLeave(true, true, false, 3, 100, 10, 75, 0, 50) == 15, "garbo keeps its 75 and garboLeaveTurns");
	check(smmDCGarboLeave(true, true, false, 3, 60, 10, 75, 0, 50) == 0, "never negative");
	check(smmDCGarboLeave(false, true, false, 3, 300, 10, 75, 0, 50) == 0 && smmDCGarboLeave(true, false, false, 3, 300, 10, 75, 0, 50) == 0
		&& smmDCGarboLeave(true, true, true, 3, 300, 10, 75, 0, 50) == 0 && smmDCGarboLeave(true, true, false, 0, 300, 10, 75, 0, 50) == 0,
		"nothing left when the task is not pending, the answer was no, it stopped, or there are no coordinates");
	check(smmDCLBudget(50, 50, 0, 60, 10, 0) == 50 && smmDCLBudget(50, 50, 45, 60, 10, 0) == 5 && smmDCLBudget(50, 50, 0, 30, 10, 0) == 20 && smmDCLBudget(0, 50, 0, 60, 10, 0) == 0,
		"the budget: what garbo left, the cap, the adventures over garboLeaveTurns");
	check(smmDCLBudget(15, 50, 10, 50, 10, 0) == 5 && smmDCLBudget(15, 50, 25, 50, 10, 10) == 0 && smmDCLBudget(15, 50, 12, 50, 10, 10) == 13,
		"a partial reservation shrinks as it is spent, even with adventures to spare");
	check(smmDCLBlock(false, "true", "", 1, 0, 5) != "", "an old KoLmafia: no turns");
	check(smmDCLBlock(true, "", "", 1, 0, 5) != "" && smmDCLBlock(true, "false", "", 1, 0, 5) != "", "no yes from ask.crimbo: no turns");
	check(smmDCLBlock(true, "true", "HP", 1, 0, 5).contains_text("stopped"), "a stop lasts the day");
	check(smmDCLBlock(true, "true", "", 0, 0, 5) != "" && smmDCLBlock(true, "true", "", 1, 0, 0) != "", "no coordinates or no budget: no turns");
	check(smmDCLBlock(true, "true", "", 0, 2, 5) == "", "veins alone are enough");

	// the macro and the fight page
	string macro = smmDCLDefaultMacro();
	check(!macro.contains_text("Cannelloni Cocoon") && macro.contains_text("Saucegeyser"), "the default macro kills and casts no noncombat heal");
	check(smmDCLMacroOk(macro), "and has no abort line and throws nothing");
	check(!smmDCLMacroOk("abort hppercentbelow 20;attack;") && !smmDCLMacroOk("use Hell nostril;attack;") && !smmDCLMacroOk("attack;item cursed top;"), "an abort or an item in a custom macro is refused");
	check(!smmDCLMacroOk("attack\nuse Hell nostril") && !smmDCLMacroOk("attack\r\n  item cursed top") && smmDCLMacroOk("attack\nskill Saucegeyser"), "commands on separate lines are checked too");
	check(smmDCLWon("<!--WINWINWIN-->") && !smmDCLWon("You lose."), "a won fight");
	int [string] got = smmDCLAcquired("You acquire an item: <b>Crimbonium pickaxe</b></td>You acquire Hell diamond (3)<br>You acquire an item: <b>inflammable leaf</b> (2)<");
	check(got["Crimbonium pickaxe"] == 1 && got["Hell diamond"] == 3 && got["inflammable leaf"] == 2, "acquired items: " + smmDCLAcquiredText(got));
	got = smmDCLAcquired("You acquire an effect: <b>Hot Hands</b> (5)<br>You acquire an intrinsic: <b>Thing</b><br>You acquire <b>3 seal teeth</b><br>You acquire <b>4 Hell gizmos</b></td>");
	check(count(got) == 2 && got["seal tooth"] == 3 && got["Hell gizmos"] == 4, "effects are not items; KoL's plurals count: " + smmDCLAcquiredText(got));
	check(smmDCLLocation().to_string() == "Endless Hell Labyrinth", "the pinned KoLmafia knows the labyrinth location");
	check(smmDCLReady() != "" && smmDCGarboLeave() == 0, "offline: no labyrinth turns, garbo leaves nothing extra");
	check(smmDGet(kSmmDCLLeaveKey) == "" && !smmDCLDone(), "no coordinates: no reservation saved and the labyrinth stays pending for a rerun");
	smmDTestMode = true;
	smmDCLMapLoaded = true;
	clear(smmDCLMapCache);
	smmDCLMapCache["10,0"] = new SmmDCLMapRow(1, 10, 0, 10.0, "physical", "qsm", "The Quiet Sacrifice Museum", "", "", false, false, false);
	smmDCLMapCache["20,0"] = new SmmDCLMapRow(2, 20, 0, 20.0, "physical", "qsm", "The Quiet Sacrifice Museum", "vein", "Giant Vein", false, false, false);
	smmDCLMapCache["30,0"] = new SmmDCLMapRow(3, 30, 0, 30.0, "physical", "qsm", "The Quiet Sacrifice Museum", "", "Mystery Shrine", false, false, false);
	SmmDCLRoom [int] execRooms = smmDCLExecutableRooms();
	string [int] execVeins = smmDCLExecutableVeins();
	check(count(execRooms) == 1 && execRooms[0].pos == "10,0", "smmDCLExecutableRooms excludes POI rooms (poiKey or poiTitle)");
	check(count(execVeins) == 1 && execVeins[0] == "20,0", "smmDCLExecutableVeins picks unspent vein POIs");
	// Populated live map with only a spent vein and no eligible combat rooms is strictly authoritative
	clear(smmDCLMapCache);
	smmDCLMapCache["40,0"] = new SmmDCLMapRow(4, 40, 0, 40.0, "physical", "qsm", "The Quiet Sacrifice Museum", "vein", "Giant Vein", true, false, false);
	smmDSet("smm.daily.crimboVeins", "99,99");
	smmDSet("smm.daily.crimboRooms", "98,98|The Quiet Sacrifice Museum|physical");
	check(smmDCLHasLiveMap() && count(smmDCLExecutableVeins()) == 0 && count(smmDCLExecutableRooms()) == 0, "populated live map with only spent veins is authoritative and does not fall back to manual coords");
	// Empty live map and fully-invalidated live map remain authoritative and do not fall back to manual prefs
	clear(smmDCLMapCache);
	check(smmDCLHasLiveMap() && count(smmDCLExecutableVeins()) == 0 && count(smmDCLExecutableRooms()) == 0, "empty live map stays authoritative and does not reactivate manual coords");
	smmDCLMapCache["41,0"] = new SmmDCLMapRow(5, 41, 0, 41.0, "physical", "qsm", "The Quiet Sacrifice Museum", "", "", false, false, false);
	smmDCLInvalidatePos("41,0");
	check(smmDCLHasLiveMap() && count(smmDCLExecutableRooms()) == 0, "invalidating last live room stays authoritative and does not reactivate manual coords");
	// Failed refresh after invalidation: manual fallback still excludes invalidated coordinates
	smmDCLInvalidatePos("98,98");
	smmDCLInvalidatePos("99,99");
	smmDCLMapLoaded = false;
	check(!smmDCLHasLiveMap() && count(smmDCLExecutableRooms()) == 0 && count(smmDCLExecutableVeins()) == 0, "manual fallback filters out epoch-scoped invalidated coords after a failed live refresh");
	smmDCLMapLoaded = true;
	smmDSet(kSmmDCLInvalidKey, "");
	// gem piles and the Giant Vein (#374)
	check(smmDCLPileElement("A Pile of Hot Gems") == "hot" && smmDCLPileElement("A Pile of Sleaze Gems") == "sleaze" && smmDCLPileElement("A Gem Vein") == "", "pile element from its title");
	check(smmDCLPileGems(880) == 101.0 && smmDCLPileGems("500,500", 707.1) == 101.0 && smmDCLPileGems("500,-500", 707.1) == 81.0 && smmDCLPileGems(2000) == 102.0 && smmDCLPileGems(-5) == 0.0, "pile gems: quadrant-calibrated rounded yield, at most 102");
	check(smmDCLGiantVeinGems() == 620.0, "Giant Vein prior is 620 gems (plan v5 2.1)");
	SmmDCLMapRow [string] pileRows;
	pileRows["800,0"] = new SmmDCLMapRow(6, 800, 0, 800.0, "hot", "abc", "The Abc", "trial", "A Pile of Hot Gems", false, false, false);
	pileRows["100,0"] = new SmmDCLMapRow(7, 100, 0, 100.0, "cold", "abc", "The Abc", "trial", "A Pile of Cold Gems", false, false, false);
	pileRows["900,0"] = new SmmDCLMapRow(8, 900, 0, 900.0, "hot", "abc", "The Abc", "trial", "A Pile of Hot Gems", true, false, false);
	pileRows["850,0"] = new SmmDCLMapRow(9, 850, 0, 850.0, "sleaze", "abc", "The Abc", "gembonanza", "A Giant Vein of Gems", false, false, false);
	pileRows["860,0"] = new SmmDCLMapRow(10, 860, 0, 860.0, "sleaze", "abc", "The Abc", "gembonanza", "A Giant Vein of Gems", false, false, false);
	pileRows["50,0"] = new SmmDCLMapRow(11, 50, 0, 50.0, "physical", "abc", "The Abc", "vein", "A Gem Vein", false, false, false);
	pileRows["70,0"] = new SmmDCLMapRow(12, 70, 0, 70.0, "hot", "abc", "The Abc", "trial", "A Strange Trial", false, false, false);
	pileRows["75,0"] = new SmmDCLMapRow(13, 75, 0, 75.0, "", "abc", "The Abc", "gembonanza", "A Giant Vein of Gems", false, false, false);
	float [string] gemValues = { "hot": 1500.0, "cold": 1700.0, "sleaze": 3000.0 };
	SmmDCLPile [int] piles = smmDCLPilesFrom(pileRows, false, gemValues);
	check(count(piles) == 4 && piles[0].giant && piles[3].pos == "100,0" && piles[2].pos == "800,0" && piles[2].element == "hot", "piles: unspent only, worth-most first, veins left out");
	check(smmDCLWorthPiles(piles, 22500) == 2, "a Giant Vein counts once; a near pile under the turn value does not count");
	check(count(smmDCLPilesFrom(pileRows, true, gemValues)) == 2, "the Giant Vein is skipped once tried today");
	check(smmDCLPileNeed("You.re going to need some hot protection to pick them up. (requires 43 hot resistance)") == 43 && smmDCLPileNeed("A Gem Vein") == 0, "a pile page names its resistance requirement");
	check(smmDCLCap(50, 30, 120) == 200 && smmDCLCap(50, 0, -3) == 50, "the day's cap is crimboTurns plus pile turns spent plus piles still worth a turn");
	check(smmDCLOtherBudget(100, 50, 120, 10) == 0 && smmDCLOtherBudget(100, 50, 5, 10) == 50 && smmDCLOtherBudget(100, 50, 80, 60) == 30 && smmDCLOtherBudget(10, 50, 0, 0) == 10 && smmDCLOtherBudget(100, 0, 40, 40) == 0, "veins and rooms never spend more than crimboTurns of their own");
	SmmDCLRoom [int] dupRooms;
	dupRooms[0] = new SmmDCLRoom("10,0", "The Quiet Sacrifice Nursery", "physical");
	dupRooms[1] = new SmmDCLRoom("11,0", "The Ancient Blood Nursery", "physical");
	dupRooms[2] = new SmmDCLRoom("12,0", "The Quiet Sacrifice Museum", "physical");
	float [int] dupVals = {0: 8000.0, 1: 7500.0, 2: 3000.0};
	int [string] dupCaps = {"Nursery": 10, "Museum": 20};
	int [string] dupFights = {"Nursery": 5, "Museum": 0};
	check(smmDCLUsefulRoomTurns(dupRooms, dupVals, dupCaps, dupFights, 5175) == 5, "smmDCLUsefulRoomTurns deduplicates remaining cap per place word and skips rooms under stopFloor");
	smmDSet("smm.daily.crimboVeins", "");
	smmDSet("smm.daily.crimboRooms", "");
	clear(smmDCLMapCache);
	smmDCLMapLoaded = false;
	smmDSet(kSmmDCLLeaveKey, "2");
	smmDSet(kSmmDCLLeaveSpentKey, "0");
	smmDSet(kSmmDCLTurnsKey, "2");
	check(smmDCLDone(), "a used-up reservation is done even with no coordinates left (veins all mined)");
	smmDSet(kSmmDCLLeaveKey, "");
	smmDSet(kSmmDCLLeaveSpentKey, "");
	smmDSet(kSmmDCLTurnsKey, "");
	smmDTestMode = false;
	SmmDCLPlace [string] places = smmDCLPlaces();
	check(count(places) == 26 && places["Nursery"].item == "accursed fruit" && places["Quarry"].fights == 59 && places["Quarry"].drops == 7, "data/smm-crimbo26-rooms.txt: 26 place words with the 16 Dec prior");
	check(smmDCLPlaceKey("Xylophone-store") == "Xylophone-Store" && smmDCLPlaceKey("Xylophone-Store") == "Xylophone-Store", "place lookup canonicalizes hyphenated capitalization");

	// healing never rests: free rests are for Cinch
	check(smmSpendWithoutRests("rest at your campground;Cannelloni Cocoon;rest at the chateau;forest juice;") == "Cannelloni Cocoon;forest juice", "rests leave the recovery list, nothing else does: " + smmSpendWithoutRests("rest at your campground;Cannelloni Cocoon;rest at the chateau;forest juice;"));
	check(smmSpendWithoutRests("") == "", "an empty list stays empty");

	// the tasks
	check(smmDTasks[smmDTaskIndex["ask.crimbo"]].phase == 0, "ask.crimbo asks at the start");
	check(smmDTaskIndex["crimbo.shop.early"] == smmDTaskIndex["crimbo.vapor"] + 1, "crimbo.shop.early after crimbo.vapor");
	check(smmDTaskIndex["crimbo.freekills"] == smmDTaskIndex["diet.pregarbo"] + 1 && smmDTaskIndex["completion.fax"] == smmDTaskIndex["crimbo.freekills"] + 1 && smmDTaskIndex["garbo"] == smmDTaskIndex["completion.fax"] + 1, "crimbo.freekills after diet.pregarbo, then completion.fax (#166), then garbo");
	check(smmDTaskIndex["crimbo.labyrinth"] == smmDTaskIndex["garbo"] + 1 && smmDTaskIndex["halloween"] == smmDTaskIndex["crimbo.labyrinth"] + 1, "crimbo.labyrinth right after garbo, before halloween");
	check(smmDSpendsTurns(smmDTasks[smmDTaskIndex["crimbo.labyrinth"]]), "and it spends turns");
	check(smmDTaskIndex["crimbo.store"] == smmDTaskIndex["crimbo.shop.close"] + 1 && smmDTaskIndex["crimbo.close"] == smmDTaskIndex["crimbo.store"] + 1 && smmDTaskIndex["close.store"] == smmDTaskIndex["crimbo.close"] + 1, "crimbo.shop.close -> crimbo.store -> crimbo.close (#527) -> close.store");
	foreach i, id in split_string("ask.crimbo,crimbo.grimoires,crimbo.vapor,crimbo.shop.early,crimbo.freekills,crimbo.labyrinth,crimbo.shop.close,crimbo.store", ",") {
		SmmDTask t = smmDTasks[smmDTaskIndex[id]];
		check(t.mode_plan == "on" && t.mode_legacy == "off", id + ": on in the plan profile only");
	}
	check(smmDSettingInt("crimboTurns") == 50 && smmDSettingInt("crimboGarboTurns") == 75 && smmDSettingInt("crimboStopValue") == 5175 && smmDSettingInt("crimboHpFloor") == 1600, "the plan's numbers are the defaults");
	// #379: Crimbo-first is the default; the labyrinth's cap is lifted and garbo keeps nothing
	check(smmDSettingBool("crimboFirst"), "crimboFirst is on by default (Sacha, 2026-12-19)");
	check(smmDCTurns() == kSmmDCFirstTurns && smmDCGarboKeep() == 0, "crimboFirst: no labyrinth cap of its own, garbo keeps no turns");
	check(smmDCTurnsFrom(false, 50) == 50 && smmDCGarboKeepFrom(false, 75) == 75, "crimboFirst off: crimboTurns and crimboGarboTurns as set");
	check(smmDCGarboLeave(true, true, false, 3, 391, 1, smmDCGarboKeepFrom(true, 75), 0, smmDCLCap(smmDCTurnsFrom(true, 50), 0, 380)) == 390, "crimboFirst: garbo leaves every turn but garboLeaveTurns");
	check(smmDTGarboArgsWithNoBarf("", true) == "nobarf" && smmDTGarboArgsWithNoBarf("nodiet", true) == "nodiet nobarf", "Crimbo-first garbo gets nobarf");
	check(smmDTGarboArgsWithNoBarf("NoBarf", true) == "NoBarf" && smmDTGarboArgsWithNoBarf("x", false) == "x", "never twice, and only on a labyrinth day");
	check(smmDCLabyrinthDayFrom(true, true, true, "true", "", 5), "labyrinth day: nobarf whatever the pre-garbo adventure count");
	check(!smmDCLabyrinthDayFrom(false, true, true, "true", "", 5) && !smmDCLabyrinthDayFrom(true, true, true, "", "", 5)
		&& !smmDCLabyrinthDayFrom(true, true, true, "true", "lost a fight", 5) && !smmDCLabyrinthDayFrom(true, true, true, "true", "", 0)
		&& !smmDCLabyrinthDayFrom(true, true, false, "true", "", 5) && !smmDCLabyrinthDayFrom(true, false, true, "true", "", 5),
		"no nobarf when crimboFirst is off, no yes, stopped, nothing to do, task done or zone unknown");
	smmDSet(kSmmDCLLeaveKey, "3");
	check(smmDCLLeaveNow() == smmDCLCapNow(), "crimboFirst: the labyrinth is not capped to garbo's pre-run snapshot");
	smmDSet(kSmmDCLLeaveKey, "");
	check(smmDCAskReady() == "" && smmDCAskTrial() && !smmDCAskGrimoire() && !smmDCAskBuyGluttony(), "offline, the labyrinth known: only its turns are left to ask about");
	smmDTestMode = true; // logged out, only test properties can be set
	clear(smmDTestProps);
	smmDSet(kSmmDCTrialKey, "false");
	check(!smmDCAskTrial() && smmDCAskReady() != "", "offline, that answered: nothing to ask");
	// completion.fax honors crimbo.freekills task mode and map status, and high crimboStopValue does not inflate smmDCEffectiveTurnValue
	smmDTestMode = true;
	clear(smmDTestProps);
	smmDSet("smm.daily.profile", "plan");
	smmDSet("smm.daily.task.crimbo.freekills", "");
	smmDSet("smm.daily.crimboStopValue", "50000");
	smmDSet("_smm.crimbo.mapEpoch", smmDEpoch());
	smmDSet("_smm.crimbo.mapStatus", "ok");
	check(smmDCEffectiveTurnValue() < 50000, "high crimboStopValue does not inflate crimbo.vapor marginal turn value");
	check(smmCCrimboSweepActive(), "smmCCrimboSweepActive is true when task is on and map is ok");
	smmDSet("smm.daily.task.crimbo.freekills", "off");
	check(!smmCCrimboSweepActive(), "smmCCrimboSweepActive is false when crimbo.freekills task mode is off");
	smmDSet("smm.daily.task.crimbo.freekills", "dry");
	check(!smmCCrimboSweepActive(), "smmCCrimboSweepActive is false when crimbo.freekills task mode is dry");
	SmmCCrimboMapRow [string] cRows;
	cRows["10,0"] = new SmmCCrimboMapRow(1, 10, 0, 10.0, "physical", "qsm", "The Quiet Sacrifice Museum", "", "", false, false, false);
	cRows["20,0"] = new SmmCCrimboMapRow(2, 20, 0, 20.0, "cold", "xyz", "The Xenial Yoke Ziggurat", "", "", false, false, false);
	cRows["30,0"] = new SmmCCrimboMapRow(3, 30, 0, 30.0, "physical", "abc", "The Ancient Blood Casino", "vein", "Giant Vein", false, false, false);
	boolean [string] cLetters = smmCCrimboMapLetters(cRows, "physical|hot", "", smmDEpoch());
	check((cLetters contains "q") && (cLetters contains "s") && (cLetters contains "m") && !(cLetters contains "x") && !(cLetters contains "a"), "completion.fax reachability only includes letters from executable allowed-element rooms");
	boolean [string] cLettersInv = smmCCrimboMapLetters(cRows, "physical|hot", smmDEpoch() + "|10,0", smmDEpoch());
	check(!(cLettersInv contains "q") && !(cLettersInv contains "s") && !(cLettersInv contains "m"), "completion.fax reachability excludes rooms invalidated in _smm.crimbo.mapInvalid");
	smmDSet("_smm.crimbo.noElementalEpoch", smmDEpoch());
	check(smmCCrimboAllowedElements() == "physical" && smmDCLElementOk("physical") && !smmDCLElementOk("hot"), "persisted _smm.crimbo.noElementalEpoch restricts both completion.fax and labyrinth element checks to physical");
	smmDSet("smm.daily.crimboElementalRooms", "hot");
	check(smmCCrimboAllowedElements() == "" && count(smmCCrimboMapLetters(cRows, smmCCrimboAllowedElements(), "", smmDEpoch())) == 0, "hot-only config intersected with noElemental produces empty allowed set");
	smmDSet("smm.daily.crimboElementalRooms", "");
	smmDSet("_smm.crimbo.noElementalEpoch", "");
	boolean allCrimboBlocked = true;
	foreach i, cname in smmDCItemNames()
		if (!smmSpendCrimboSellBlockedFrom(cname)) allCrimboBlocked = false;
	check(allCrimboBlocked && smmSpendCrimboSellBlockedFrom("grimoire of wrath") && !smmSpendCrimboSellBlockedFrom("seal tooth"), "portfolio sales exclude every item in smmDCItemNames() case-insensitively");
	smmDTaskProblem = "";
	smmDCLFkStop("open fight", true);
	check(smmDTaskProblem == "crimbo.freekills: open fight", "smmDCLFkStop(problem=true) sets smmDTaskProblem so smmDaily halts before garbo");
	smmDTaskProblem = "";
	smmDSet(kSmmDCLFkStopKey, "");
	// #429: a problem stop during the spend-down inside garbo.final or diet.finish is
	// the labyrinth's, not the critical host's, unless a fight or choice is open
	check(smmDCLStopChargesTaskFrom(true, false, false) && smmDCLStopChargesTaskFrom(true, false, true)
		&& !smmDCLStopChargesTaskFrom(true, true, false) && smmDCLStopChargesTaskFrom(true, true, true)
		&& !smmDCLStopChargesTaskFrom(false, false, true) && !smmDCLStopChargesTaskFrom(false, true, true),
		"a problem stop is charged to the running task in crimbo.labyrinth, and inside a host only with an encounter open");
	string savedLabStop = smmDGet(kSmmDCLStopKey); string savedHost = smmDCLHostTask;
	smmDTaskProblem = ""; smmDSet(kSmmDCLStopKey, ""); smmDCLHostTask = "garbo.final";
	smmDCLStop("lost the fight", true);
	check(smmDTaskProblem == "" && smmDGet(kSmmDCLStopKey) == "lost the fight", "hosted problem stop: the stop key ends the labyrinth for today and garbo.final has no problem (got '" + smmDTaskProblem + "')");
	smmDCLHostTask = "diet.finish"; smmDTaskProblem = "diet.finish failed (over_budget)";
	smmDCLStop("HP under the floor", true);
	check(smmDTaskProblem == "diet.finish failed (over_budget)", "hosted problem stop leaves the host's own problem in place");
	smmDCLHostTask = ""; smmDTaskProblem = ""; smmDSet(kSmmDCLStopKey, "");
	smmDCLStop("lost the fight", true);
	check(smmDTaskProblem == "crimbo.labyrinth: lost the fight" && smmDGet(kSmmDCLStopKey) == "lost the fight", "crimbo.labyrinth's own problem stop still marks the task");
	smmDTaskProblem = "";
	smmDCLStop("within rollover buffer", false);
	check(smmDTaskProblem == "", "a plain stop is never a problem");
	smmDTaskProblem = ""; smmDSet(kSmmDCLStopKey, savedLabStop); smmDCLHostTask = savedHost;
	string stopSrc = file_to_buffer("scripts/smmDailyCrimboLabyrinth.ash").to_string();
	int labAt = index_of(stopSrc, "void smmDCLabyrinth() {"); int sdAt = index_of(stopSrc, "boolean smmDCLSpendDown(string task, int stopAt) {"); int sdEnd = index_of(stopSrc, "boolean smmDCLSpendDown(string task, int stopAt, int baseStop) {", sdAt);
	check(labAt > 0 && sdAt > labAt && sdEnd > sdAt && contains_text(substring(stopSrc, sdAt, sdEnd), "smmDCLHostTask = task;")
		&& contains_text(substring(stopSrc, sdAt, sdEnd), "try { smmDCLRunCore(task, true, floorStop); } finally { smmDCLHostTask = prevHost; }")
		&& !contains_text(substring(stopSrc, labAt, sdAt), "smmDCLHostTask")
		&& !contains_text(substring(stopSrc, sdEnd), "smmDCLRunCore(") && contains_text(substring(stopSrc, sdEnd), "try { return smmDCLSpendDown(task, stopAt); }"),
		"only the spend-down names a host, and restores it however the run ends");
	check(contains_text(stopSrc, "boolean encounterOpen = current_round() != 0 || handling_choice() || in_multi_fight() || choice_follows_fight();"),
		"a chained fight or a choice still to come is an open encounter for the host");
	// #432: the unified (turn split + sinks) pile loop keeps the #411 listed-pile guards
	int uniAt = index_of(stopSrc, "\tif (unifiedMode) {"); int uniEnd = index_of(stopSrc, "\n\t} else {", uniAt); int defEnd = index_of(stopSrc, "} // !unifiedMode", uniEnd);
	string uniSrc = uniAt > 0 && uniEnd > uniAt ? substring(stopSrc, uniAt, uniEnd) : "";
	string defSrc = defEnd > uniEnd && uniEnd > 0 ? substring(stopSrc, uniEnd, defEnd) : "";
	string [int] listGuards;
	listGuards[0] = "int listNeed = pile.giant ? 0 : smmDCPNeed(pile.pos);";
	listGuards[1] = "if (listNeed <= 0 && (smmDCLPileShort contains shortKey) && pile.distance >= smmDCLPileShort[shortKey]) {";
	listGuards[2] = "if (smmDCLListedShort(listNeed, dressedRes, smmDCLFeelPeacefulReady())) {";
	listGuards[3] = "batchDeferred[pile.pos] = smmDCLFormatResDefer(pile.element, listNeed, dressedRes, smmDCLResCapabilityScore(pile.element));";
	foreach gi, guard in listGuards
		check(contains_text(uniSrc, guard) && contains_text(defSrc, guard), "both pile loops: " + guard);
	check(index_of(uniSrc, "int dressedRes = ") > index_of(uniSrc, "smmDCLCheckNoRestSpent(\"pile dress\")") && index_of(uniSrc, "smmDCLListedShort(") < index_of(uniSrc, "smmDCLPickPileOutcome("),
		"the unified loop reads the dressed resistance after dressing and defers before any visit");
	// #432: no dead Yachtzee deferral read is left in the free-kill loop
	check(!contains_text(stopSrc, "yachtzeeDefer"), "no read of the never-written _smm.daily.yachtzeeDefer");
	// #432: checkpoint outfit first, then the familiar; a failure marks the task, never the run
	int finAt = index_of(stopSrc, "boolean outfitOk = outfit(\"checkpoint\");"); int famAt = index_of(stopSrc, "boolean restoreOk = smmDCLRestoreFamiliar(prevFam, prevFamEq) && outfitOk;", finAt);
	int finEnd = index_of(stopSrc, "skipped checkpoint/familiar restore", famAt);
	check(finAt > 0 && famAt > finAt && finEnd > famAt && !contains_text(substring(stopSrc, finAt, finEnd), "smmDStopRun")
		&& contains_text(substring(stopSrc, finAt, finEnd), "if (smmDCLStopChargesTaskFrom(true, smmDCLHostTask != \"\", false)) {"),
		"checkpoint restore: outfit first, judged after, never stops the run, charges only an unhosted task");
	// #432: the drift breaker needs two disjoint 20-fight windows short, not one
	check(smmDCLDriftTwoWindowsTripped(5900.0, 10000.0, 5900.0, 10000.0) && !smmDCLDriftTwoWindowsTripped(6000.0, 10000.0, 1000.0, 10000.0)
		&& !smmDCLDriftTwoWindowsTripped(1000.0, 10000.0, 6000.0, 10000.0) && !smmDCLDriftTwoWindowsTripped(1000.0, 0.0, 1000.0, 10000.0),
		"drift breaker trips only when both of the last two disjoint 20-fight windows fall under 60%");
	// smmDCLDriftNow on a seeded log: older window = turns 1-20, newer = 21-40 (sorted numerically)
	SmmDCLTurn [string] savedLog; foreach k, t in smmDCLLog savedLog[k] = t;
	boolean savedLogRead = smmDCLLogRead;
	smmDCLLogRead = true;
	boolean [int] driftCase; // case -> result
	foreach dc in $ints[0, 1, 2, 3] {
		clear(smmDCLLog);
		int n = dc == 3 ? 39 : 40;
		for i from 1 to n {
			SmmDCLTurn f = new SmmDCLTurn(); f.kind = "fight"; f.expectedEV = 10000.0;
			boolean older = i <= 20;
			boolean shortNow = dc == 2 || dc == 3 || (dc == 0 && older) || (dc == 1 && !older);
			f.realizedValue = shortNow ? 1000.0 : 10000.0;
			smmDCLLog["D432|" + i + "|1,1"] = f;
		}
		SmmDCLTurn otherDay = new SmmDCLTurn(); otherDay.kind = "fight"; otherDay.expectedEV = 10000.0; otherDay.realizedValue = 0.0;
		smmDCLLog["D431|5|1,1"] = otherDay; // another epoch never counts
		driftCase[dc] = smmDCLDriftNow("D432");
	}
	clear(smmDCLLog); foreach k, t in savedLog smmDCLLog[k] = t; smmDCLLogRead = savedLogRead;
	check(!driftCase[0] && !driftCase[1] && driftCase[2] && !driftCase[3],
		"smmDCLDriftNow: only the older or only the newer window short does not trip, both do, 39 fights never: " + driftCase[0] + "/" + driftCase[1] + "/" + driftCase[2] + "/" + driftCase[3]);
	check(contains_text(stopSrc, "if (count(keys) < 40) return false;") && contains_text(stopSrc, "return smmDCLDriftTwoWindowsTripped(sumReal[0], sumExp[0], sumReal[1], sumExp[1]);"),
		"smmDCLDriftNow reads the last 40 fights as two windows");
	smmDCLMapCache["55,0"] = new SmmDCLMapRow(5, 55, 0, 55.0, "physical", "qsm", "The Quiet Sacrifice Museum", "", "", false, false, false);
	smmDCLInvalidatePos("55,0");
	smmDCLMapCache["55,0"] = new SmmDCLMapRow(5, 55, 0, 55.0, "physical", "qsm", "The Quiet Sacrifice Museum", "", "", false, false, false);
	smmDCLApplyInvalidations();
	check(!(smmDCLMapCache contains "55,0"), "epoch-scoped map invalidations survive cache reloads");
	check(smmDCLYieldDriftTripped(20, 5999.0 * 20, 10000.0 * 20) && !smmDCLYieldDriftTripped(20, 6000.0 * 20, 10000.0 * 20), "drift breaker boundary on gross (pre-heal) EV basis");
	check(!smmDCLFreeKillMacro("Shattering Punch").contains_text("Saucegeyser") && !smmDCLFreeKillMacro("shadow brick").contains_text("attack"), "free-kill macros never fall through to paid damage macros");
	smmDSet("smm.daily.task.crimbo.shop", "off");
	check(smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.shop.early"]]) == "off" && smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.shop.close"]]) == "off", "legacy smm.daily.task.crimbo.shop=off opt-out carries over to split shop tasks");
	smmDSet("smm.daily.task.crimbo.shop.early", "on");
	check(smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.shop.early"]]) == "on" && smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.shop.close"]]) == "off", "explicit split task mode overrides legacy crimbo.shop fallback");

	// PR 1a: bait-robust sales valuation & store isolation
	string reorderedSales = "{\"itemId\":1,\"value\":{\"__decimal__\":\"3000\"},\"history\":[{\"date\":\"2026-12-19\",\"volume\":5661,\"price\":{\"__decimal__\":\"3120\"}}],\"sales\":["
		+ "{\"quantity\":1,\"buyer\":\"a\\\"b\\\\c\",\"unitPrice\":{\"__decimal__\":\"100\"}},{\"unitPrice\":{\"__decimal__\":\"100\"},\"quantity\":1},"
		+ "{\"quantity\":618,\"unitPrice\":{\"__decimal__\":\"3330\"}},{\"quantity\":100,\"unitPrice\":{\"__decimal__\":\"3330\"}},"
		+ "{\"quantity\":4926,\"unitPrice\":{\"__decimal__\":\"3111\"}},{\"quantity\":0,\"unitPrice\":{\"__decimal__\":\"9999\"}}]}";
	SmmDCSale [int] parsedDiamond = smmDCParseSales(reorderedSales);
	check(count(parsedDiamond) == 5 && parsedDiamond[0].qty == 1 && parsedDiamond[4].price == 3111.0 && parsedDiamond[4].qty == 4926 && smmDCBaitRobustMedian(parsedDiamond, 3120.0, 10) == 3111.0, "smmDCParseSales & diamond median");
	SmmDCSale [int] d17; SmmDCSale [int] p17; SmmDCSale [int] m17;
	for (int k = 0; k < 17; k++) { d17[k] = new SmmDCSale(100.0, 1); p17[k] = new SmmDCSale(111.0, 1); m17[k] = new SmmDCSale(100.0, 1); }
	d17[17] = new SmmDCSale(3330.0, 618); d17[18] = new SmmDCSale(3330.0, 100); d17[19] = new SmmDCSale(3111.0, 4926);
	p17[17] = new SmmDCSale(87995.0, 2); p17[18] = new SmmDCSale(94888.0, 1); p17[19] = new SmmDCSale(95000.0, 5);
	m17[17] = new SmmDCSale(420.0, 2); m17[18] = new SmmDCSale(500.0, 2); m17[19] = new SmmDCSale(420.0, 2);
	SmmDCSale [int] allBait = {new SmmDCSale(100.0, 1), new SmmDCSale(100.0, 1)};
	SmmDCSale [int] qty2Bait = {new SmmDCSale(100.0, 2), new SmmDCSale(5000.0, 1)};
	check(smmDCBaitRobustMedian(d17, 3120.0, 10) == 3111.0 && smmDCBaitRobustMedian(p17, 94000.0, 50) == 95000.0 && smmDCBaitRobustMedian(m17, 302.75, 36) == 420.0
		&& smmDCBaitRobustMedian(allBait, 3000.0, 10) == 0.0 && smmDCBaitRobustMedian(m17, 0.0, 36) == 100.0 && smmDCBaitRobustMedian(qty2Bait, 5000.0, 10) == 100.0, "bait-robust medians & edge cases");
	buffer bBuf; bBuf.append("{\"itemId\":999,\"value\":{\"__decimal__\":\"3100\"},\"history\":[{\"date\":\"2026-12-19\",\"volume\":5661,\"price\":{\"__decimal__\":\"3120\"}}],\"sales\":[");
	for (int k = 0; k < 17; k++) bBuf.append("{\"unitPrice\":{\"__decimal__\":\"100\"},\"quantity\":1},");
	bBuf.append("{\"unitPrice\":{\"__decimal__\":\"3330\"},\"quantity\":618},{\"unitPrice\":{\"__decimal__\":\"3330\"},\"quantity\":100},{\"unitPrice\":{\"__decimal__\":\"3111\"},\"quantity\":4926}]}");
	string baitJson = bBuf.to_string(); SmmDCMarket gMkt = smmDCParseMarket(baitJson, 999);
	check(gMkt.median == 100.0 && smmDCListPrice(gMkt, 0) == 100 && smmDCRuleValueWithMall(gMkt, false, 3150) == 70.0
		&& round(smmDCLabyrinthRuleValue(baitJson, 999, 10, 3150)) == 2178 && smmDCLabyrinthRuleValue(baitJson, 998, 10, 3150) == 0.0, "store isolation, labyrinth valuation & itemId mismatch");

	// PR 1a: 5-state pile classification, reversible deferral, mapUnknown retry-after-mapRev
	check(smmDCLClassifyPile("ok", true, 1652, "1=Pick them Up", 0, 10.0, 50, 0, false, 3000, 1600) == "collected"
		&& smmDCLClassifyPile("(requires 43 hot resistance)", false, 0, "", 43, 38.0, 0, 0, false, 3000, 1600) == "resistance_short"
		&& smmDCLClassifyPile("(requires 43 hot resistance)", true, 1652, "2=Leave", 43, 45.0, 0, 0, false, 3000, 1600) == "resistance_short"
		&& smmDCLClassifyPile("", false, 0, "", 0, 30.0, 0, 0, false, 3000, 1600) == "unknown"
		&& smmDCLClassifyPile("(requires 43 hot resistance)", false, 0, "", 43, 38.0, 0, 1, false, 3000, 1600) == "unsafe"
		&& smmDCLClassifyPile("(requires 43 hot resistance)", false, 0, "", 43, 38.0, 0, 0, true, 3000, 1600) == "unsafe"
		&& smmDCLClassifyPile("", false, 0, "", 0, 30.0, 0, 0, false, 1000, 1600) == "unsafe"
		&& smmDCLClassifyPile("(requires 43 hot resistance)", false, 0, "", 43, 38.0, 0, 0, false, 3000, 1600, true) == "unsafe"
		&& !smmDCLConfirmedSpentPage("anything"), "5-state pile classification (incl. post-leave choice)");
	check(contains_text(smmDCLPileFingerprint("", false, 0, "", 0, 30.0, 860.0, smmDCLPileRequiredRes(860.0, 0)), "need=0 estNeed=43")
		&& !contains_text(smmDCLPileFingerprint("", false, 0, "", 43, 30.0, 860.0, 43), "estNeed="), "fingerprint records estNeed only when page need is unparsed");
	smmDTestMode = true; clear(smmDTestProps); smmDSet(kSmmDCTrialKey, "true"); smmDSet(kSmmDCLMapRevEpochKey, smmDEpoch()); smmDSet(kSmmDCLMapRevKey, "1");
	smmDCLMapLoaded = true; clear(smmDCLMapCache);
	smmDCLMapCache["800,0"] = new SmmDCLMapRow(1, 800, 0, 800.0, "hot", "abc", "The Abc", "trial", "A Pile of Hot Gems", false, false, false);
	smmDCLMapCache["810,0"] = new SmmDCLMapRow(2, 810, 0, 810.0, "hot", "abc", "The Abc", "trial", "A Pile of Hot Gems", false, false, false);
	smmDCLDeferPos("800,0", "43"); smmDCLMarkUnknown("810,0", 1, 0);
	check(count(smmDCLPilesFrom(smmDCLMapCache, true, gemValues, smmDCLInvalidSet(), smmDCLDeferredMap(), smmDCLUnknownMap(), smmDCLMapRevNow())) == 0
		&& smmDCLPosExcluded("810,0", smmDCLInvalidSet(), smmDCLDeferredMap(), smmDCLUnknownMap(), 1), "deferred & same-rev unknown excluded");
	smmDSet(kSmmDCLMapRevKey, "2"); check(smmDCLPosExcluded("810,0", smmDCLInvalidSet(), smmDCLDeferredMap(), smmDCLUnknownMap(), 2), "plan v5 1.13: no same-day retry of an unknown position");
	smmDTestProps["smm.daily.crimboZeroTurnCap"] = "0"; // the old retry rule below
	check(!smmDCLPosExcluded("810,0", smmDCLInvalidSet(), smmDCLDeferredMap(), smmDCLUnknownMap(), 2), "mapRev advance unlocks 1 retry");
	smmDCLMarkUnknownRetried("810,0"); smmDSet(kSmmDCLMapRevKey, "3");
	check(smmDCLPosExcluded("810,0", smmDCLInvalidSet(), smmDCLDeferredMap(), smmDCLUnknownMap(), 3), "after 1 retry unknown stays excluded");
	remove smmDTestProps["smm.daily.crimboZeroTurnCap"];
	smmDCLGemValues["hot"] = 1500.0; smmDCLPileTurnsCache = -1; smmDSet("_smm.daily.done.garbo", smmDEpoch());
	check(smmDCLMapTargetCount() == 0 && smmDCLDone(), "post-garbo deferred/unknown-only terminates cleanly");

	// Capacity lock, finish/early diet status protocols, and scheduler propagation
	check(smmDCapacityLockedFrom(smmDEpoch(), smmDEpoch(), 20, 20) && !smmDCapacityLockedFrom(smmDEpoch(), smmDEpoch(), 21, 20)
		&& smmDCapacityLockAllowsTask("diet.finish") && smmDCapacityLockAllowsTask("close.report") && !smmDCapacityLockAllowsTask("goodnight") && !smmDCapacityLockAllowsTask("crimbo.labyrinth")
		&& smmDTDietFinishSpendDownBlocked(true) != "" && smmDTDietFinishSpendDownBlocked(false) == "", "capacity lock protocol");
	check(smmDTParseFinishStatus("tok1|ok", "tok1") == "ok" && smmDTParseFinishStatus("tok1|need_spend_down", "tok1") == "need_spend_down"
		&& smmDTParseFinishStatus("tok1|failed:no_overdrink", "tok1") == "failed:no_overdrink" && smmDTParseFinishStatus("tok0|ok", "tok1").starts_with("failed:")
		&& smmDTParseFinishStatus("", "tok1").starts_with("failed:") && smmDTParseFinishStatus("tok1|garbage", "tok1").starts_with("failed:"), "finish status protocol");
	check(smmDTParseDietRunStatus("tok1|ok", "tok1") == "ok" && smmDTParseDietRunStatus("tok1|failed:unverified_price:seal tooth", "tok1") == "failed:unverified_price:seal tooth"
		&& smmDTParseDietRunStatus("tok1|failed:pending_buy_reconcile", "tok1") == "failed:pending_buy_reconcile" && smmDTParseDietRunStatus("tok0|ok", "tok1") == "failed:stale_or_mismatched_token"
		&& smmDTParseDietRunStatus("", "tok1") == "failed:missing_status" && smmDTParseDietRunStatus("tok1|need_spend_down", "tok1") == "failed:malformed_status", "early diet run status protocol");
	check(smmDTDietEarlyProblem("diet", "ok") == "" && smmDTDietEarlyProblem("diet", "failed:pending_buy_reconcile") == "diet failed (pending_buy_reconcile)"
		&& smmDTDietEarlyProblem("diet.turngen", "failed:over_budget") == "diet.turngen failed (over_budget)", "early diet failure -> smmDTaskProblem");
	SmmDTask mockDietTask; mockDietTask.id = "diet"; mockDietTask.critical = true; SmmDTask mockGarboTask; mockGarboTask.id = "garbo"; mockGarboTask.critical = true;
	string tasksSrc = file_to_buffer("scripts/smmDailyTasks.ash").to_string();
	check(smmDIsCriticalTask(mockDietTask) && !smmDIsTeardownTask(mockGarboTask)
		&& contains_text(tasksSrc, "smmDTDietRunEarly(\"diet\", \"execute fillBase\")")
		&& contains_text(tasksSrc, "smmDTDietRunEarly(\"diet.pregarbo\", \"turngen fillBase sweat\")")
		&& contains_text(tasksSrc, "smmDTDietRunEarly(\"diet.turngen\", \"turngen sweat\")"), "early diet tasks propagate failures to scheduler");

	// Deferral capability recovery, Feel Peaceful, cache invalidation & structural checks
	string resDef = smmDCLFormatResDefer("hot", 43, 38, smmDCLResCapabilityFrom(6, 20)); string shortDef = smmDCLFormatShortDefer("sleaze", 40, smmDCLResCapabilityFrom(4, 10));
	check(smmDCLDeferredNeed(resDef) == 43 && smmDCLDeferredNeed("43") == 43
		&& smmDCLDeferredStillActive(resDef, 12, smmDCLResCapabilityFrom(6, 20), 0) && smmDCLDeferredStillActive(resDef, 12, smmDCLResCapabilityFrom(7, 20), 0)
		&& !smmDCLDeferredStillActive(resDef, 12, smmDCLResCapabilityFrom(11, 20), 0) && !smmDCLDeferredStillActive(resDef, 12, smmDCLResCapabilityFrom(6, 25), 0)
		&& !smmDCLDeferredStillActive(resDef, 43, smmDCLResCapabilityFrom(6, 20), 0)
		&& smmDCLDeferredStillActive(shortDef, 12, smmDCLResCapabilityFrom(4, 10), 0) && !smmDCLDeferredStillActive(shortDef, 12, smmDCLResCapabilityFrom(4, 12), 0), "res/short deferral recovery on buffs or unequipped gear");
	int hpCapBase = smmDCLHpCapabilityFrom(100, 100, 200); string hpDef = smmDCLFormatHpDefer(2000, 1500, hpCapBase);
	check(smmDCLDeferredStillActive(hpDef, 0, 0, hpCapBase, 2000) && !smmDCLDeferredStillActive(hpDef, 0, 0, smmDCLHpCapabilityFrom(100, 300, 200), 2000)
		&& !smmDCLDeferredStillActive(hpDef, 0, 0, smmDCLHpCapabilityFrom(105, 100, 200), 2000) && !smmDCLDeferredStillActive(hpDef, 0, 0, smmDCLHpCapabilityFrom(100, 100, 500), 2000)
		&& !smmDCLDeferredStillActive(hpDef, 0, 0, hpCapBase, 1500) && !smmDCLDeferredStillActive(hpDef, 0, 0, hpCapBase, 0), "HP deferral recovery on buff/Muscle/gear/floor");
	smmDCLDeferPos("821,0", resDef); smmDCLPileTurnsCache = 7; smmDCLClearDeferred("821,0"); check(smmDCLPileTurnsCache == -1, "clear deferred resets cache");
	smmDCLMarkUnknown("822,0", 1, 0); smmDCLPileTurnsCache = 5; smmDCLClearUnknown("822,0"); check(smmDCLPileTurnsCache == -1, "clear unknown resets cache");
	string [string] batchDef = {"823,0": shortDef, "824,0": shortDef}; smmDCLPileTurnsCache = 4; smmDCLDeferBatch(batchDef);
	check(smmDCLPileTurnsCache == -1 && (smmDCLDeferredMap() contains "823,0") && (smmDCLDeferredMap() contains "824,0"), "smmDCLDeferBatch writes multiple deferrals and resets cache");
	smmDCLClearDeferred("823,0"); smmDCLClearDeferred("824,0");
	string labSrc = file_to_buffer("scripts/smmDailyCrimboLabyrinth.ash").to_string();
	int pEnd = index_of(labSrc, "smmDCLPileTurnsCache = -1; // recount once"); int vStart = index_of(labSrc, "string [int] veins = smmDCLExecutableVeins();"); int rMid = index_of(labSrc, "smmDCLRestoreFamiliar(prevFam, prevFamEq)", pEnd);
	int rStop = index_of(labSrc, "smmDCLStop(\"could not restore pre-labyrinth familiar", rMid);
	int fpCast = index_of(labSrc, "boolean castOk = smmDCLCastFeelPeaceful();"); int fpInc = index_of(labSrc, "if (smmDCLFeelPeacefulIncreased(", fpCast); int fpRest = index_of(labSrc, "smmDCLCheckNoRestSpent(\"Feel Peaceful\")", fpCast);
	string rcSrc = file_to_buffer("scripts/smmIotmRouteCore.ash").to_string(); int svPos = index_of(rcSrc, "float smmIRSaleValue(item it)"); int mkPos = index_of(rcSrc, "SmmNRMarket smmIRMarket(item it)", svPos);
	check(pEnd > 0 && vStart > pEnd && rMid > pEnd && rMid < vStart && rStop > rMid && rStop < vStart && fpCast > 0 && fpInc > fpCast && fpRest > fpCast && fpRest < fpInc
		&& contains_text(labSrc, "return my_familiar() == prevFam") && contains_text(labSrc, "boolean looted = picked && acquiredCount > 0;") && contains_text(labSrc, "if (looted || outcome == \"collected\" || outcome == \"confirmed_spent\")")
		&& svPos >= 0 && mkPos > svPos && contains_text(substring(rcSrc, svPos, mkPos), "if (smmPricegunSkipMemo()) return value;"), "labyrinth & routeCore structural contracts");
	smmDCLMarkUnknown("820,0", 1, 0); smmDCLMarkUnknownRetried("820,0"); smmDCLClearUnknown("820,0"); smmDCLDeferPos("820,0", resDef);
	check(!(smmDCLUnknownMap() contains "820,0") && (smmDCLDeferredMap() contains "820,0") && !smmDCLDeferredStillActive(smmDCLDeferredMap()["820,0"], 12, smmDCLResCapabilityFrom(11, 20), 0, 2000), "resistance_short clears obsolete unknown");
	smmDSet(kSmmDPGFinishReleasedKey, ""); smmDSet("smm.daily.runner", "true"); smmDSet("smm.daily.dryRun", "false"); boolean prevDry = smmDForceDry;
	smmDForceDry = true; smmDReleaseFinishReserveIfReal("diet.finish", smmDEpoch()); check(smmDGet(kSmmDPGFinishReleasedKey) == "", "dry run never releases finish reserve");
	smmDForceDry = false; smmDReleaseFinishReserveIfReal("diet.finish", smmDEpoch()); check(smmDGet(kSmmDPGFinishReleasedKey) == smmDEpoch(), "real run releases finish reserve"); smmDForceDry = prevDry;
	check(smmDCLCanRetryWithFeelPeaceful("resistance_short", false, 1 - 0, 5, 43, 42) && !smmDCLCanRetryWithFeelPeaceful("resistance_short", false, 1 - 1, 5, 43, 42)
		&& smmDCLCanRetryWithFeelPeaceful("resistance_short", false, 2 - 1, 5, 43, 41)
		&& !smmDCLCanRetryWithFeelPeaceful("resistance_short", false, 1, 5, 43, 40) && !smmDCLCanRetryWithFeelPeaceful("resistance_short", false, 0, 5, 43, 42)
		&& !smmDCLCanRetryWithFeelPeaceful("resistance_short", true, 1, 5, 43, 42) && smmDCLFeelPeacefulIncreased(true, 41, 43)
		&& !smmDCLFeelPeacefulIncreased(true, 41, 41) && !smmDCLFeelPeacefulIncreased(false, 41, 43)
		&& contains_text(labSrc, "preAttemptBudget - pileTurnsUsed") && contains_text(labSrc, "smmDCLItemValue("), "Feel Peaceful turn-delta gating & labyrinth item valuation");
	SmmDCLUnknownEntry unkReady = new SmmDCLUnknownEntry(1, 0);
	check(!smmDCLShouldConsumeUnknownRetry(true, unkReady, 2, true), "plan v5 1.13: no unknown retry the same day");
	smmDTestProps["smm.daily.crimboZeroTurnCap"] = "0";
	check(!smmDCLShouldConsumeUnknownRetry(true, unkReady, 2, false) && smmDCLShouldConsumeUnknownRetry(true, unkReady, 2, true), "unknown retry gating");
	remove smmDTestProps["smm.daily.crimboZeroTurnCap"];

	check(smmDCLSpendDownEligibleFrom("on", false, true, "", true, false, true, true, 422, 500), "Phase 6 eligible");
	check(!smmDCLSpendDownEligibleFrom("off", false, true, "", true, false, true, true, 422, 500)
		&& !smmDCLSpendDownEligibleFrom("dry", false, true, "", true, false, true, true, 422, 500)
		&& !smmDCLSpendDownEligibleFrom("on", true, true, "", true, false, true, true, 422, 500)
		&& !smmDCLSpendDownEligibleFrom("on", false, true, "", false, false, true, true, 422, 500)
		&& !smmDCLSpendDownEligibleFrom("on", false, true, "", true, true, true, true, 422, 500)
		&& !smmDCLSpendDownEligibleFrom("on", false, true, "", true, false, true, false, 422, 500)
		&& !smmDCLSpendDownEligibleFrom("on", false, true, "", true, false, true, true, 500, 500), "Phase 6 guards");
	check(smmDCLSpendDownBudget(46, 20, 500, 422) == 26 && smmDCLSpendDownBudget(46, 0, 440, 422) == 18 && smmDCLSpendDownBudget(20, 20, 500, 422) == 0, "Phase 6 budget");
	string vEp = "20261219:231:2771003";
	check(smmDCVaporAttemptBlocked(vEp + "|mall|pending", vEp)
		&& smmDCVaporAttemptBlocked(vEp + "|rubies|ambiguous", vEp)
		&& smmDCVaporAttemptBlocked(vEp + "|mall|ok", vEp)
		&& smmDCVaporAttemptBlocked(vEp + "|mall|bogus", vEp)
		&& smmDCVaporAttemptBlocked(vEp + "|unknown|no_tx", vEp)
		&& smmDCVaporAttemptBlocked(vEp, vEp)
		&& !smmDCVaporAttemptBlocked(vEp + "|rubies|no_tx", vEp)
		&& !smmDCVaporAttemptBlocked(vEp + "|mall|no_tx", vEp)
		&& !smmDCVaporAttemptBlocked("20261218:231:2771003|mall|pending", vEp)
		&& smmDCVaporAttemptBlocked("20261219:231:277100", vEp)
		&& smmDCVaporAttemptBlocked("20261218:231:2771003|mall|pen", vEp)
		&& smmDCVaporAttemptBlocked("20261219", vEp)
		&& smmDCVaporAttemptBlocked("20261219:231", vEp)
		&& smmDCVaporAttemptBlocked("corrupt", vEp), "vapor attempt fail-closed");
	check(smmDCVaporClassifyTx(true, 0, 1, 100, 90, 10, true) == "ok"
		&& smmDCVaporClassifyTx(false, 0, 0, 100, 100, 10, true) == "no_tx"
		&& smmDCVaporClassifyTx(true, 0, 0, 100, 100, 10, true) == "ambiguous"
		&& smmDCVaporClassifyTx(false, 0, 0, 100, 90, 10, true) == "ambiguous"
		&& smmDCVaporClassifyTx(true, 0, 1, 100, 89, 10, true) == "ambiguous"
		&& smmDCVaporClassifyTx(true, 0, 1, 50000, 21257, 28743, false) == "ok"
		&& smmDCVaporClassifyTx(true, 0, 1, 50000, 20000, 28743, false) == "ambiguous", "vapor classify tx");
	// 1.5x worst-case allowance boundary for 28,743 vapor + Yachtzee operating reserve
	check(smmDCVaporMallBuyCap(false, false, true, 43114, 1000000, 50000, 0, 0, 30824.0, 10000) == 28742
		&& smmDCVaporMallBuyCap(false, false, true, 43115, 1000000, 50000, 0, 0, 30824.0, 10000) == 28743
		&& smmDCVaporMallBuyCap(false, false, true, 343114, 1000000, 50000, 300000, 0, 30824.0, 10000) == 28742
		&& smmDCVaporMallBuyCap(false, false, true, 343115, 1000000, 50000, 300000, 0, 30824.0, 10000) == 28743
		&& smmDCVaporMallBuyCap(true, false, true, 1000000, 1000000, 0, 0, 0, 30824.0, 10000) == 0
		&& smmDCVaporMallBuyCap(false, true, true, 1000000, 1000000, 0, 0, 0, 30824.0, 10000) == 0
		&& smmDCVaporMallBuyCap(false, false, false, 1000000, 1000000, 0, 0, 0, 30824.0, 10000) == 0, "vapor mall buy cap");
	check(smmDCVaporWorth(35000.0, 15000.0, 28743.0) && !smmDCVaporWorth(28000.0, 15000.0, 28743.0), "vapor worth max(ruby, mkt)");
	check(smmDCVaporCanStillAcquire(true, "on", false, false, "", "", "", "", vEp, false, true, false)
		&& !smmDCVaporCanStillAcquire(true, "on", false, false, "", vEp, "", "", vEp, false, true, true)
		&& smmDCVaporCanStillAcquire(true, "on", false, false, vEp + "|mall|no_tx", vEp, vEp, "", vEp, false, true, false)
		&& !smmDCVaporCanStillAcquire(true, "on", false, false, vEp + "|mall|no_tx", vEp, vEp, "", vEp, false, true, false, false)
		&& !smmDCVaporCanStillAcquire(true, "on", false, false, vEp + "|rubies|no_tx", vEp, vEp, vEp, vEp, false, true, false)
		&& !smmDCVaporCanStillAcquire(true, "on", false, false, "", "", "", "", vEp, false, false, false), "vapor acquisition gate");
	check(smmDCVaporMallHeadroom(false, false, true, 45000, 1000000, 50000, 0, 0, 20000.0, 10000, 20000) == 10000
		&& smmDCVaporMallHeadroom(false, false, true, 45000, 80000, 50000, 0, 0, 20000.0, 10000, 20000) == 10000
		&& smmDCVaporMallHeadroom(false, false, true, 45000, 75000, 50000, 0, 0, 20000.0, 10000, 20000) == 5000
		&& smmDCVaporMallHeadroom(false, false, true, 29999, 1000000, 50000, 0, 0, 20000.0, 10000, 20000) == -1
		&& smmDCVaporMallHeadroom(true, false, true, 1000000, 1000000, 0, 0, 0, 20000.0, 10000, 20000) == -1, "vapor mall headroom");
	check(smmDCVaporDeferredRetryAllowed(vEp, "", vEp + "|mall|no_tx", vEp, true, "on", false, true, true, true, false, 10)
		&& !smmDCVaporDeferredRetryAllowed(vEp, vEp, "", vEp, true, "on", false, true, true, true, false, 10)
		&& !smmDCVaporDeferredRetryAllowed(vEp, "", vEp + "|mall|pending", vEp, true, "on", false, true, true, true, false, 10)
		&& !smmDCVaporDeferredRetryAllowed(vEp, "", "", vEp, true, "off", false, true, true, true, false, 10)
		&& !smmDCVaporDeferredRetryAllowed(vEp, "", "", vEp, true, "on", true, true, true, true, false, 10)
		&& !smmDCVaporDeferredRetryAllowed(vEp, "", "", vEp, true, "on", false, false, true, true, false, 10)
		&& !smmDCVaporDeferredRetryAllowed(vEp, "", "", vEp, true, "on", false, true, true, true, false, 9), "deferred retry guards");
	check(smmDCShouldDeferVapor(false, true) && !smmDCShouldDeferVapor(true, true) && !smmDCShouldDeferVapor(false, false)
		&& smmDCVaporDeferredRetryAllowed(vEp, "", "", vEp, true, "on", false, true, true, true, false, 15)
		&& smmDCVaporWorth(60000.0, 30000.0, 28743.0), "way==empty defers with >=10 rubies");
	check(!smmDCVaporOwnedExecutable(true, 30000.0, 4500)
		&& smmDCVaporOwnedExecutable(true, 22499.0, 4500)
		&& !smmDCVaporOwnedExecutable(false, 10000.0, 4500), "owned vapor executable gate");
	check(smmDCVaporRubiesExecutable(0, false, 20000.0, 4500, false)
		&& !smmDCVaporRubiesExecutable(0, false, 30000.0, 4500, false)
		&& smmDCVaporRubiesExecutable(0, false, 30000.0, 4500, true)
		&& !smmDCVaporRubiesExecutable(0, true, 20000.0, 4500, false)
		&& smmDCVaporRubiesExecutable(0, true, 20000.0, 4500, true), "rubies vapor executable gate");
	float effRubyCost = smmDCVaporRubyEffectiveCost(15000.0, 28743.0);
	float [string] mktRubyCosts = {"owned": -1.0, "rubies": effRubyCost, "mall": -1.0};
	check(round(effRubyCost) == 28743
		&& smmDCVaporWay(mktRubyCosts, 4500) == ""
		&& !smmDCVaporRubiesExecutable(0, false, effRubyCost, 4500, false)
		&& smmDCVaporRubiesExecutable(0, false, effRubyCost, 4500, true)
		&& !smmDCVaporWorth(22500.0, 15000.0, 28743.0)
		&& smmDCVaporWorth(60000.0, 15000.0, 28743.0), "cheap rubies defer at Barf rate");
	check(smmDSettingInt("crimboMuseumAllowanceFloor") == 0 && !smmDSettingBool("crimboContinuesTomorrow"), "PR 2 defaults");
	check(smmDCDietBudgetCap(1000000, 66175, false, 18000000, 494000000, 1000000, 0, 0) == 66175, "unverified ledger 0 new spend");
	check(smmDCDietBudgetCap(1000000, 66175, true, 0, 494000000, 1000000, 0, 0) == 66175, "zero allowance 0 new spend");
	check(smmDCDietBudgetCap(1000000, 66175, true, 450000, 494000000, 1000000, 150000, 0) == 266175, "1.5x allowance + reservedOp");
	check(smmDCDietBudgetCap(1000000, 66175, true, 18000000, 1200000, 1000000, 100000, 0) == 166175, "cashRoom reserves");
	check(smmDTYachtzeeReservedCostFrom("on", false, false, "", 0, true, true, 300000.2) == 300001
		&& smmDTYachtzeeReservedCostFrom("off", false, false, "", 0, true, true, 300000.0) == 0
		&& smmDTYachtzeeReservedCostFrom("dry", false, false, "", 0, true, true, 300000.0) == 0
		&& smmDTYachtzeeReservedCostFrom("on", true, false, "", 0, true, true, 300000.0) == 0
		&& smmDTYachtzeeReservedCostFrom(true, "", 0, true, true, 300000.0) == 0
		&& smmDTYachtzeeReservedCostFrom(false, "", 1, true, true, 300000.0) == 0
		&& smmDTYachtzeeReservedCostFrom(false, "not ready", 0, true, true, 300000.0) == 0, "Yachtzee ticket reserve");
	check(smmDTMuseumTurnsRemainingFrom(100, 0, false, 0, false) == 0
		&& smmDTMuseumTurnsRemainingFrom(100, 15, false, 0, false) == 0
		&& smmDTMuseumTurnsRemainingFrom(100, 0, true, 24, false) == 24
		&& smmDTMuseumTurnsRemainingFrom(100, 90, true, 24, false) == 10
		&& smmDTMuseumTurnsRemainingFrom(100, 15, true, 24, true) == 85
		&& smmDTMuseumTurnsRemainingFrom(100, 100, true, 24, true) == 0
		&& smmDTMuseumProtectedTurnsFrom(100, 90, true, 15, 15, false) == 15
		&& smmDTMuseumProtectedTurnsFrom(100, 90, true, 24, 15, false) == 24
		&& smmDTMuseumProtectedTurnsFrom(100, 90, true, 40, 15, false) == 24
		&& smmDTMuseumProtectedTurnsFrom(100, 90, true, 15, 15, true) == 24
		&& smmDTMuseumProtectedTurnsFrom(100, 90, true, 0, 0, true) == 10
		&& smmDTMuseumProtectedTurnsFrom(100, 100, true, 15, 15, false) == 0
		&& smmDTDietAvailTurnsFrom(50, true, 30, 10) == 20
		&& smmDTDietAvailTurnsFrom(50, false, 30, 10) == 40
		&& smmDTDietAvailTurnsFrom(20, false, 0, 35) == -15, "Museum reserve & stopAt availTurns");
	string tasksCode = file_to_buffer("scripts/smmDailyTasks.ash").to_string();
	check(contains_text(tasksCode, "labyrinth spend-down reached rollover buffer; skipping garbo fallback"), "rollover buffer recheck");
	check(smmDCDietValuationArgsFrom(false, false, false, 4500, "12000:10", 100, 28743.0, 0) == "", "non-Crimbo empty args");
	check(smmDCDietValuationArgsFrom(true, true, false, 4500, "12000:10", 100, 28743.0, 0) == "", "finish no curve by default");
	check(smmDCDietValuationArgsFrom(true, true, true, 4500, "12000:10", 0, 0.0, 0).contains_text("rollovercurve=1"), "finish rollovercurve=1");
	check(smmDCDietValuationArgsFrom(true, false, false, 4500, "12000:10", -20, 0.0, 0).contains_text("availturns=-20"), "signed availturns=-20");
	string valArgs = smmDCDietValuationArgsFrom(true, false, false, 4500, "12000:10,8000:20", 100, 28743.0, 10000);
	check(valArgs.contains_text("effectvalue=4500") && valArgs.contains_text("meatdrop=0")
		&& valArgs.contains_text("curve=12000:10,8000:20") && valArgs.contains_text("availturns=100")
		&& valArgs.contains_text("vaporopp=28743") && valArgs.contains_text("hallowfloor=10000")
		&& !valArgs.contains_text("sinkvalue=") && !valArgs.contains_text("itemdrop="), "Crimbo valuation args");
	// #796: split Crimbo/Barf days preserve Meat Drop with labyrinth offset and size Synthesis: Greed to offset + Barf turns
	check(smmDCDietCurveTotalTurns("12000:10,8000:20.5") == 31 && smmDCDietCurveTotalTurns("") == 0, "#796 sums curve turn widths");
	check(smmDCDietExpectedBarfTurnsFrom(true, true, 500, 200, 100, 100) == 0
		&& smmDCDietExpectedBarfTurnsFrom(false, true, 500, 240, 100, 240) == 260
		&& smmDCDietExpectedBarfTurnsFrom(false, false, 0, 0, 50, 180, true) == 220
		&& smmDCDietExpectedBarfTurnsFrom(false, false, 0, 0, 250, 180, false) == 70
		&& smmDCDietExpectedBarfTurnsFrom(false, false, 0, 0, 50, 500, true) == 0,
		"#796 computes expected Barf turns on split vs pure Crimbo days (respecting dietPending)");
	check(smmDCDietMeatDropArgFrom(0, 0, 450) == " meatdrop=0"
		&& smmDCDietMeatDropArgFrom(230, 0, 450) == " synthtarget=230"
		&& smmDCDietMeatDropArgFrom(230, 180, 450) == " synthtarget=410 meatoffset=180"
		&& smmDCDietMeatDropArgFrom(230, 450, 450) == " meatdrop=0"
		&& smmDCDietMeatDropArgFrom(600, 0, 450) == " synthtarget=450"
		&& smmDCDietMeatDropArgFrom(10, 0, 450) == " synthtarget=30",
		"#796 omits meatdrop=0, sizes synthtarget, and emits meatoffset when labyrinth turns precede Barf");
	string splitArgs = smmDCDietValuationArgsFrom(true, false, false, 4500, "12000:10,8000:20", "", "", 100, 0.0, 0, -1, 0.0, -1, -1, 0.0, 230, 180);
	check(splitArgs.contains_text("effectvalue=4500") && !splitArgs.contains_text("meatdrop=0")
		&& splitArgs.contains_text("synthtarget=410") && splitArgs.contains_text("meatoffset=180"),
		"#796 split-day valuation args preserve Meat Drop with labyrinth offset");
	string splitFinishArgs = smmDCDietValuationArgsFrom(true, true, true, 4500, "12000:10", "", "", 0, 0.0, 0, -1, 0.0, -1, -1, 0.0, 230, 180);
	check(splitFinishArgs.contains_text("meatdrop=0") && !splitFinishArgs.contains_text("synthtarget=") && !splitFinishArgs.contains_text("meatoffset="),
		"#796 finish rollover valuation still emits meatdrop=0");
	SmmDCLPile [int] cPiles;
	cPiles[0] = new SmmDCLPile("100,100", "hot", 141.0, false, 12100.0);
	cPiles[1] = new SmmDCLPile("110,110", "hot", 155.0, false, 11900.0);
	cPiles[2] = new SmmDCLPile("50,50", "spooky", 70.0, false, 4000.0);
	SmmDCLPile [int] floorPiles;
	floorPiles[0] = new SmmDCLPile("10,10", "hot", 20.0, false, 5200.0);
	check(smmDCLBuildCurveStringFrom(cPiles, 5175.0, 0.25) == "12000:1.5"
		&& smmDCLBuildCurveStringFrom(cPiles, 5175.0, 0.25, 1) == "12000:1.0"
		&& smmDCLBuildCurveStringFrom(cPiles, 5175.0, 0.25, 0) == ""
		&& smmDCLBuildCurveStringFrom(floorPiles, 5175.0, 0.25) == "5175:0.75", "curve bucketing & floor clamp");
	// Multi-bucket rounding cap check: 4 distinct buckets at 0.75 with cap=3 must NEVER exceed 3.0 turns!
	SmmDCLPile [int] mbPiles;
	mbPiles[0] = new SmmDCLPile("1,1", "cold", 100.0, false, 14000.0);
	mbPiles[1] = new SmmDCLPile("2,2", "cold", 100.0, false, 13000.0);
	mbPiles[2] = new SmmDCLPile("3,3", "cold", 100.0, false, 12000.0);
	mbPiles[3] = new SmmDCLPile("4,4", "cold", 100.0, false, 11000.0);
	string mbCurve = smmDCLBuildCurveStringFrom(mbPiles, 5175.0, 0.25, 3);
	float mbSum = 0.0;
	foreach idx, seg in split_string(mbCurve, ",") {
		string [int] kv = split_string(seg, ":");
		if (count(kv) == 2) mbSum += kv[1].to_float();
	}
	check(mbSum > 0.0 && mbSum <= 3.0001, "curve total <= remCap 3");
	check(!smmDCLHasReachableRubies(mbPiles, 0, 5175.0, 10)
		&& smmDCLHasReachableRubies(mbPiles, 10, 5175.0, 10)
		&& smmDCLHasReachableRubies(cPiles, 0, 5175.0, 10),
		"reachable rubies gate");
	check(smmDCAdditionalRubiesNeededFrom(5, 5, 10) == 15
		&& smmDCAdditionalRubiesNeededFrom(0, -3, 5) == 18
		&& smmDCAdditionalRubiesNeededFrom(20, 20, 10) == 0
		&& smmDCAdditionalRubiesNeededFrom(8, 50, 10) == 12,
		"below-reserve/Museum ruby deficit");
	SmmDCLPile [int] smallHotPiles;
	smallHotPiles[0] = new SmmDCLPile("100,0", "hot", 100.0, false, 12000.0);
	smallHotPiles[1] = new SmmDCLPile("101,0", "hot", 100.0, false, 11900.0);
	check(smmDCLFirstReachableHotPileTurnsNeeded(smallHotPiles, 10, 5175.0, 5, true) == 1
		&& smmDCLFirstReachableHotPileTurnsNeeded(smallHotPiles, 15, 5175.0, 5, true) == 2
		&& smmDCLFirstReachableHotPileTurnsNeeded(smallHotPiles, 15, 5175.0, 2, true) == -1,
		"deficit needs 2nd hot pile + capRem>0");
	SmmDCLPile [int] deepHotPiles;
	for (int di = 0; di < 20; di++) deepHotPiles[di] = new SmmDCLPile((di + 1) + ",1", "cold", 500.0, false, 14000.0 - di * 10.0);
	deepHotPiles[20] = new SmmDCLPile("100,100", "hot", 141.0, false, 12000.0);
	check(smmDCLFirstReachableHotPileTurns(deepHotPiles, 0, 5175.0, 50, true) == 21
		&& smmDCLFirstReachableHotPileTurns(deepHotPiles, 0, 5175.0, 22, true) == 21
		&& smmDCLFirstReachableHotPileTurns(deepHotPiles, 0, 5175.0, 21, true) == -1
		&& smmDCLFirstReachableHotPileTurns(deepHotPiles, 0, 5175.0, 20, true) == -1
		&& smmDCLFirstReachableHotPileTurns(deepHotPiles, 0, 5175.0, 50, false) == -1
		&& smmDCLFirstReachableHotPileTurns(deepHotPiles, 10, 5175.0, 50, false) == 0,
		"remCap-1 boundary & unboundedRetryOpen");
	string pathArgs = smmDCDietValuationArgsFrom(true, false, false, 4500, "12000:10", 0, 0.0, 10000, 21, 50000.0, 22, 10000, 20000.0);
	check(pathArgs.contains_text("vaporopp=20000") && pathArgs.contains_text("vaporrubyturns=21")
		&& pathArgs.contains_text("vaporrubyopp=50000") && pathArgs.contains_text("vaporrubycap=22")
		&& pathArgs.contains_text("vapormallheadroom=10000") && pathArgs.contains_text("vapormallopp=20000")
		&& !pathArgs.contains_text("vaporready=1") && pathArgs.contains_text("hallowfloor=10000"),
		"per-source vapor opp serialization");
	string ownedArgs = smmDCDietValuationArgsFrom(true, false, false, 4500, "12000:10", 0, 25000.0, 0, -1, 0.0, -1, -1, 0.0);
	check(ownedArgs.contains_text("vaporopp=25000") && ownedArgs.contains_text("vaporready=1") && ownedArgs.contains_text("vaporreadyopp=25000"),
		"owned vapor emits vaporreadyopp");
	string finHallowArgs = smmDCDietValuationArgsFrom(true, true, true, 4500, "12000:10", "12000:25", "1400000:0.75", 0, 0.0, 10000, -1, 0.0, -1, -1, 0.0);
	check(finHallowArgs.contains_text("rollovercurve=1") && finHallowArgs.contains_text("todaycurve=12000:25")
		&& finHallowArgs.contains_text("gv2=1400000:0.75") && finHallowArgs.contains_text("hallowfloor=10000"),
		"finish emits todaycurve/gv2/hallowfloor");
	SmmDCLPile [int] twoGvs;
	twoGvs[0] = new SmmDCLPile("10,10", "cold", 50.0, false, 2000000.0);
	twoGvs[1] = new SmmDCLPile("50,50", "hot", 70.0, true, 1500000.0);
	twoGvs[2] = new SmmDCLPile("60,60", "hot", 85.0, true, 1400000.0);
	SmmDCLPile [int] oneGv; oneGv[0] = twoGvs[1];
	check(smmDCLSecondGiantVeinCurveFrom(twoGvs, 5175.0, 0.25, 10) == "1400000:0.75:0.75"
		&& smmDCLSecondGiantVeinCurveFrom(oneGv, 5175.0, 0.25, 10) == "",
		"gv2 records gv1Before=0.75");
	check(smmDCLSpendDownBudget(50, 20, 500, 420) == 30 && smmDCLBuildCurveStringFrom(cPiles, 5175.0, 0.25, max(0, 500 - 420)) == "12000:1.5"
		&& smmDCLBudget(10, 500, 420, 50, 0, 410) == 0
		&& smmDCLDietCurveCapFrom(true, 0, 80) == 0 && smmDCLDietCurveCapFrom(false, 0, 80) == 80,
		"exhausted Phase 5 keeps Phase 6 cap");
	check(!smmDCLSpendDownEligibleFrom("on", false, true, "", true, false, true, true, 500, 500)
		&& smmDCLTomorrowValuationEligibleFrom(true, true, "on", true, true, true)
		&& !smmDCLTomorrowValuationEligibleFrom(true, false, "on", true, true, true)
		&& smmDCLTomorrowCurveFrom(cPiles, 5175.0, 50) == "12000:1.5",
		"tomorrow curve ignores today cap exhaustion");
	SmmDCLMapRow [string] giantRows;
	giantRows["50,50"] = new SmmDCLMapRow(1, 50, 50, 70.7, "hot", "gv", "The Gv", "gembonanza", "A Giant Vein", true, false, false);
	giantRows["60,60"] = new SmmDCLMapRow(2, 60, 60, 84.8, "hot", "gv2", "The Gv2", "gembonanza", "A Giant Vein", false, false, false);
	float [string] gvVals = {"hot": 3000.0};
	SmmDCLPile [int] todayAfterGiant = smmDCLPilesFrom(giantRows, true, gvVals);
	SmmDCLPile [int] tomorrowAfterGiant = smmDCLPilesFrom(giantRows, false, gvVals);
	string savedGiant = smmDGet(kSmmDCLGiantKey);
	string savedMapEpoch = smmDGet("_smm.crimbo.mapEpoch");
	string savedMapStatus = smmDGet("_smm.crimbo.mapStatus");
	boolean savedMapLoaded = smmDCLMapLoaded;
	clear(smmDCLMapCache);
	smmDCLMapCache["60,60"] = giantRows["60,60"];
	smmDCLMapLoaded = true;
	smmDSet(kSmmDCLGiantKey, "true");
	smmDSet("_smm.crimbo.mapEpoch", smmDEpoch());
	smmDSet("_smm.crimbo.mapStatus", "ok");
	smmDCLGemValues["hot"] = 3000.0;
	SmmDCLPile [int] cachedToday = smmDCLCachedPilesNow();
	SmmDCLPile [int] cachedTomorrow = smmDCLCachedPilesForDay(false);
	smmDSet(kSmmDCLGiantKey, savedGiant);
	smmDSet("_smm.crimbo.mapEpoch", savedMapEpoch);
	smmDSet("_smm.crimbo.mapStatus", savedMapStatus);
	smmDCLMapLoaded = savedMapLoaded;
	clear(smmDCLMapCache);
	clear(smmDCLGemValues);
	check(count(todayAfterGiant) == 0 && count(tomorrowAfterGiant) == 1 && tomorrowAfterGiant[0].pos == "60,60"
		&& count(cachedToday) == 0 && count(cachedTomorrow) == 1 && cachedTomorrow[0].pos == "60,60"
		&& smmDCLTomorrowCurveFrom(cachedTomorrow, 5175.0, 50) != "",
		"smmDCLCachedPilesForDay(false) restores unspent GV 60,60");
	float [string] shortMap;
	shortMap["hot"] = 140.0;
	check(smmDCLDeferredVaporValue(cPiles, 0, 0, 5175.0, 4500.0) == 0.0
		&& round(smmDCLDeferredVaporValue(cPiles, 0, 1, 5175.0, 4500.0)) == 12100 + 4 * 4500
		&& round(smmDCLDeferredVaporValue(cPiles, 0, 5, 5175.0, 4500.0, shortMap)) == 5 * 4500,
		"deferred vapor respects cap & shortMap");
	float [int] dvVeins = {0: 7000.0, 1: 6500.0};
	float [int] dvRooms = {0: 8000.0, 1: 9500.0, 2: 4000.0};
	int [int] dvCaps = {0: 5, 1: 2, 2: 10};
	SmmDCLPile [int] noPiles;
	float [string] noShort;
	check(round(smmDCLDeferredVaporValueAll(noPiles, 0, dvVeins, 0, dvRooms, dvCaps, 10, 10, 5175.0, 4500.0, noShort)) == 7000 + 6500 + 2 * 9500 + 8000
		&& round(smmDCLDeferredVaporValueAll(noPiles, 0, dvVeins, 2, dvRooms, dvCaps, 10, 10, 5175.0, 4500.0, noShort)) == 2 * 9500 + 3 * 8000
		&& round(smmDCLDeferredVaporValueAll(noPiles, 0, dvVeins, 2, dvRooms, dvCaps, 10, 2, 5175.0, 4500.0, noShort)) == 2 * 9500 + 3 * 4500
		&& round(smmDCLDeferredVaporValueAll(cPiles, 0, dvVeins, 0, dvRooms, dvCaps, 10, 10, 5175.0, 4500.0, noShort)) == 12100 + 11900 + 7000 + 6500 + 9500,
		"deferred vapor values piles/veins/rooms");
	clear(smmDCLMapCache);
	smmDCLMapCache["10,10"] = new SmmDCLMapRow(1, 10, 10, 14.0, "hot", "abc", "The Abc", "vein", "A Gem Vein", false, false, false);
	smmDCLMapCache["20,20"] = new SmmDCLMapRow(2, 20, 20, 28.0, "hot", "abc", "The Abc", "vein", "A Gem Vein", false, false, false);
	smmDCLGemValues["hot"] = 3000.0;
	string [int] twoVeins = {0: "10,10", 1: "20,20"};
	// 4.0 gems a vein (#390 2.4; was 3.0): 4 x 3000.
	check(round(smmDCLDeferredVaporValueNow(noPiles, 0, twoVeins, 1, 10, 10, 5175.0, 4500.0, noShort)) == 12000 + 4 * 4500,
		"deferred vapor slices veins from veinStartIdx");
	string [int] unknownVeins = {0: "99,99"};
	check(round(smmDCLDeferredVaporValueNow(noPiles, 0, unknownVeins, 0, 10, 10, 5175.0, 4500.0, noShort)) == 4 * 4500
		&& round(smmDCLDeferredVaporValueNow(noPiles, 0, unknownVeins, 0, 10, 10, 20000.0, 4500.0, noShort)) == 4 * 4500,
		"unknown veins price at 0.0");
	SmmDCLPile [int] defPiles;
	for (int dpi = 0; dpi < 5; dpi++) defPiles[dpi] = new SmmDCLPile((10 + dpi) + ",10", "hot", 15.0, false, 12000.0);
	int fullDefUsable = smmDCLDeferredVaporUsableTurns(500, 500, 420, 20, 30, 0);
	int exactDefUsable = smmDCLDeferredVaporUsableTurns(500, 500, 420, 25, 30, 0);
	int partDefUsable = smmDCLDeferredVaporUsableTurns(500, 500, 420, 27, 30, 0);
	int zeroDefUsable = smmDCLDeferredVaporUsableTurns(500, 500, 420, 30, 30, 0);
	check(fullDefUsable == 0 && exactDefUsable == 0 && partDefUsable == 2 && zeroDefUsable == 5,
		"deferred vapor usable turns bounded by leaveTurns");
	check(round(smmDCLDeferredVaporValue(defPiles, 0, fullDefUsable, 5175.0, 4500.0, noShort)) == 0
		&& round(smmDCLDeferredVaporValue(defPiles, 0, partDefUsable, 5175.0, 4500.0, noShort)) == 2 * 12000 + 3 * 4500
		&& round(smmDCLDeferredVaporValue(defPiles, 0, zeroDefUsable, 5175.0, 4500.0, noShort)) == 5 * 12000,
		"deferred vapor handles reserve deficits");
	float exhaustBarf = smmDCLDeferredVaporFallbackValue(4500.0);
	float exhaustHallow = smmDCLDeferredVaporFallbackValue(10000.0);
	string labCode = file_to_buffer("scripts/smmDailyCrimboLabyrinth.ash").to_string();
	check(round(exhaustBarf) == 22500 && round(exhaustHallow) == 50000
		&& smmDCVaporWorth(exhaustBarf, 15000.0, 18000.0)
		&& !smmDCVaporWorth(exhaustBarf, 15000.0, 28743.0)
		&& smmDCVaporWorth(exhaustHallow, 15000.0, 28743.0)
		&& contains_text(labCode, "smmDCLTryDeferredVaporOnExhaustion("),
		"target-exhaustion deferred vapor fallback");
	clear(smmDCLMapCache);
	check(smmDCLDietValuationEligibleFrom(true, true)
		&& !smmDCLDietValuationEligibleFrom(true, false)
		&& !smmDCLDietValuationEligibleFrom(false, true),
		"diet valuation eligibility gate");
	smmDSet("smm.daily.crimboFirst", "true");
	smmDSet(kSmmDCTrialKey, "true");
	smmDSet(kSmmDCLStopKey, "the best room is under stop floor");
	check(!smmDCLDietValuationEligible() && smmDCDietValuationArgs("turngen fillBase sweat", 50, 0, 0) == "",
		"soft-stopped labyrinth suppresses Crimbo diet args");
	if (smmDCLLocation() != $location[none])
		check(smmDCLActiveDietDay(), "soft-stopped day keeps active diet budget guard");
	smmDSet(kSmmDCLStopKey, "");
	clear(smmDCLGemValues);
	// #500: meatReserve is declared (default 0, so the vapor, labyrinth and diet caps are unchanged);
	// crimboOvenMax had no reader and is no longer declared. Then the Grimoire of Gluttony gate.
	check(smmDSettings contains "meatReserve" && smmDSettings["meatReserve"].fallback == "0", "smm.daily.meatReserve is declared with default 0");
	check(contains_text(smmDSettings["meatReserve"].about, "smm.spend.meatReserve"), "smm.daily.meatReserve's meaning tells it apart from smm.spend.meatReserve");
	check(!(smmDSettings contains "crimboOvenMax"), "smm.daily.crimboOvenMax is not declared (no task reads it)");
	check(smmDCGluttonyBuyEligible(true, false, 0, 1000, 775.0, 1000000), "Gluttony buy eligible when skill unknown, 0 held, >= 1,000 spare amethysts, and 1000*val <= mall");
	check(!smmDCGluttonyBuyEligible(true, false, 0, 1200, 775.0, 0) && !smmDCGluttonyBuyEligible(true, false, 0, 1200, 775.0, -1), "Gluttony buy refuses when mall quote is unavailable (<= 0)");
	check(!smmDCGluttonyBuyEligible(false, false, 0, 1000, 775.0, 1000000), "Gluttony buy refuses when KoLmafia does not know item/skill");
	check(!smmDCGluttonyBuyEligible(true, true, 0, 1000, 775.0, 1000000), "Gluttony buy refuses when Gluttony Enthusiast is already known");
	check(!smmDCGluttonyBuyEligible(true, false, 1, 1000, 775.0, 1000000), "Gluttony buy refuses when copy #1 is already available (in inventory/storage/closet)");
	check(!smmDCGluttonyBuyEligible(true, false, 999, 999, 775.0, 1000000) && !smmDCGluttonyBuyEligible(true, false, 0, 999, 775.0, 1000000), "Gluttony buy refuses under 1,000 spare amethysts above Museum/gem reserve");
	check(!smmDCGluttonyBuyEligible(true, false, 0, 1000, 1001.0, 1000000), "Gluttony buy refuses when 1,000 amethysts cost more than mall");
	check(!smmDCGluttonyBuyEligible(true, false, 0, 1000, 0.0, 1000000), "Gluttony buy refuses without positive amethyst valuation");
	// Stored copies with auto-retrieval disabled (available_amount == 0) still block purchase
	check(smmDCOwnedReadableCopiesFrom(0, 1, 0, 0) == 1 && smmDCOwnedReadableCopiesFrom(0, 0, 1, 0) == 1 && smmDCOwnedReadableCopiesFrom(0, 0, 0, 0) == 0,
		"smmDCOwnedReadableCopiesFrom detects closet and storage copies even when available_amount is 0");
	check(!smmDCGluttonyBuyEligible(true, false, smmDCOwnedReadableCopiesFrom(0, 1, 0, 0), 1200, 775.0, 1000000),
		"closeted unread copy blocks Gluttony buy even with retrieval disabled");
	// Recipe currency & exact 1,000-amethyst cost verification
	int [item] exactRecipe = {$item[seal tooth]: 1000};
	int [item] wrongPrice = {$item[seal tooth]: 1500};
	int [item] wrongCurrency = {$item[spices]: 1000};
	int [item] multiCurrency = {$item[seal tooth]: 1000, $item[spices]: 1};
	int [item] emptyRecipe;
	check(smmDCGluttonyRecipeMatches(exactRecipe, $item[seal tooth], 1000), "exact single-currency 1,000 recipe passes");
	check(!smmDCGluttonyRecipeMatches(wrongPrice, $item[seal tooth], 1000), "changed price (1,500) fails closed");
	check(!smmDCGluttonyRecipeMatches(wrongCurrency, $item[seal tooth], 1000), "unexpected currency fails closed");
	check(!smmDCGluttonyRecipeMatches(multiCurrency, $item[seal tooth], 1000) && !smmDCGluttonyRecipeMatches(emptyRecipe, $item[seal tooth], 1000), "multi-currency or unknown recipe fails closed");
	check(smmDCGluttonyPurchaseVerified(true, 0, 1, 1500, 500) && !smmDCGluttonyPurchaseVerified(true, 0, 1, 1500, 499) && !smmDCGluttonyPurchaseVerified(true, 0, 1, 1500, 501),
		"post-purchase verification requires exact +1 book and exact 1,000-amethyst spend");
	check(!smmDCShouldReadAfterGluttonyBuy(true, false) && smmDCShouldReadAfterGluttonyBuy(true, true) && smmDCShouldReadAfterGluttonyBuy(false, false),
		"failed Gluttony purchase verification halts before irreversible book consumption");
	// Blocked purchase lifecycle under buy fence / dry run: reading another book does NOT prematurely mark crimbo.grimoires done
	check(smmDCGluttonyBuyBlockFrom(true, true, false).contains_text("buy fence")
		&& smmDCGluttonyBuyBlockFrom(true, false, true).contains_text("dry run")
		&& smmDCGluttonyBuyBlockFrom(true, false, false) == ""
		&& smmDCGluttonyBuyBlockFrom(false, true, true) == "",
		"blocked Gluttony purchase reports explicit fence/dry-run reason cleanly");
	check(!smmDCGrimoiresDoneFrom(1, true) && !smmDCGrimoiresDoneFrom(0, true) && smmDCGrimoiresDoneFrom(0, false),
		"outstanding approved Gluttony purchase keeps task incomplete after reading another book so it retries once fence/dry-run clears");
	check(smmDCGluttonyMallText(1000000) == "mall 1000000" && smmDCGluttonyMallText(0) == "mall unavailable" && smmDCGluttonyMallText(-1) == "mall unavailable",
		"Gluttony prompt formats non-positive mall prices as unavailable");

	// Regression: normal smmdaily runner installs nobuy fence for crimbo.grimoires, yet allows its approved Gluttony coinmaster craft while blocking external fences
	int gIdx = smmDTaskIndex["crimbo.grimoires"];
	string savedReadyFn = smmDTasks[gIdx].ready_fn;
	string savedDoneFn = smmDTasks[gIdx].done_fn;
	string savedDoFn = smmDTasks[gIdx].do_fn;
	string savedJournal = smmDJournalOverride;
	string savedEpoch = smmDTestEpoch;
	string savedPreflight = smmDTestPreflightProblem;
	string savedHookStart = smmDHookRunStart;
	string savedHookEnd = smmDHookRunEnd;
	string savedHookBefore = smmDHookBeforeTask;
	string savedHookInt = smmDHookInterrupted;
	try {
		smmDJournalOverride = "smm-daily-crimbo-test.txt";
		smmDTestEpoch = "20991220:0:999";
		smmDTestPreflightProblem = "";
		smmDHookRunStart = "";
		smmDHookRunEnd = "";
		smmDHookBeforeTask = "";
		smmDHookInterrupted = "";
		smmDJournalLoaded = false;
		smmDJournalEpoch = "";
		clear(smmDJournal);
		map_to_file(smmDJournal, smmDJournalOverride);
		map_to_file(smmDJournal, smmDJournalArchiveFile(smmDTestEpoch));
		clear(smmDTestProps);
		smmDSet("smm.daily.profile", "plan");
		smmDSet("smm.daily.runner", "true");
		smmDSet("smm.daily.dryRun", "false");
		smmDSet("autoSatisfyWithMall", "true");
		smmDSet("autoSatisfyWithNPCs", "true");
		smmDSet("autoSatisfyWithCoinmasters", "true");
		smmDSet("autoBuyPriceLimit", "20000");
		smmDTasks[gIdx].ready_fn = "testGrimoireProbeReady";
		smmDTasks[gIdx].done_fn = "testGrimoireProbeDone";
		smmDTasks[gIdx].do_fn = "testGrimoireProbeRun";
		testGrimoireRunnerCalls = 0;
		smmDRun("crimbo.grimoires");
		check(smmDTasks[gIdx].nobuy && testGrimoireRunnerCalls == 1, "crimbo.grimoires retains nobuy and executes under normal smmdaily runner");
		check(testGrimoireFenceActiveInTask && testGrimoireAutoBuyOffInTask && testGrimoireOtherTaskFencedInTask,
			"normal runner keeps Meat auto-buy and generic buyFence active inside crimbo.grimoires");
		check(!testGrimoireExternalFenceInTask && testGrimoireBlockInTask == "" && testGrimoireActionableInTask,
			"approved Gluttony coinmaster purchase is not blocked by crimbo.grimoires's own runner nobuy fence");
		check(smmDGet("smm.daily.buyFence") == "" && smmDBuyFenceTask == "", "runner clears buy fence after crimbo.grimoires finishes");

		// External buy fence set before task invocation still blocks Gluttony purchase and is preserved
		smmDSet("smm.daily.buyFence", "external-fence");
		testGrimoireRunnerCalls = 0;
		smmDRunTask(smmDTasks[gIdx]);
		check(testGrimoireRunnerCalls == 1 && testGrimoireExternalFenceInTask && testGrimoireBlockInTask.contains_text("buy fence") && !testGrimoireActionableInTask,
			"external buy fence still blocks Gluttony purchase inside crimbo.grimoires");
		check(smmDGet("smm.daily.buyFence") == "external-fence", "external buy fence is preserved after task returns");
		smmDSet("smm.daily.buyFence", "");
	} finally {
		clear(smmDJournal);
		map_to_file(smmDJournal, smmDJournalOverride);
		map_to_file(smmDJournal, smmDJournalArchiveFile(smmDTestEpoch));
		smmDTasks[gIdx].ready_fn = savedReadyFn;
		smmDTasks[gIdx].done_fn = savedDoneFn;
		smmDTasks[gIdx].do_fn = savedDoFn;
		smmDJournalOverride = savedJournal;
		smmDTestEpoch = savedEpoch;
		smmDTestPreflightProblem = savedPreflight;
		smmDHookRunStart = savedHookStart;
		smmDHookRunEnd = savedHookEnd;
		smmDHookBeforeTask = savedHookBefore;
		smmDHookInterrupted = savedHookInt;
		smmDJournalLoaded = false;
		smmDJournalEpoch = "";
		smmDBuyFenceTask = "";
	}
	check(smmDTasks[gIdx].ready_fn == "smmDCGrimoiresReady" && smmDTasks[gIdx].done_fn == "smmDCGrimoiresDone" && smmDTasks[gIdx].do_fn == "smmDCReadGrimoires",
		"runner fixture restores crimbo.grimoires callback fields cleanly");

	// Post-failure state persistence & later-drop grimoire prompting (separate purchase-derived read approval)
	clear(smmDTestProps);
	smmDSet("smm.daily.profile", "plan");
	smmDSet(kSmmDCBuyGluttonyKey, "true");
	smmDSet(kSmmDCGrimoiresOkKey, "");
	check(smmDCAskGrimoireFrom(smmDGet(kSmmDCGrimoiresOkKey), true, true, 1),
		"approving Gluttony buy does not populate _smm.daily.crimboGrimoiresOk, so later unread grimoire drops still prompt");
	check(!smmDCSettleGluttonyPurchase(false), "failed purchase verification settles false");
	check(smmDGet(kSmmDCBuyGluttonyKey) == "false" && smmDGet(kSmmDCGrimoiresOkKey) == ""
		&& !smmDCGrimoireReadApproved("Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey))
		&& smmDCGrimoiresReadyFrom(true, "Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey)) != "",
		"failed Gluttony verification revokes buy approval (no retry) and never auto-approves reading on subsequent same-day runs");
	check(smmDCAskGrimoireFrom(smmDGet(kSmmDCGrimoiresOkKey), true, true, 1),
		"after a failed Gluttony craft, unread copies still require explicit ask.crimbo approval");
	// Verified purchase followed by a different unread grimoire drop later that day still prompts for the new drop
	smmDSet(kSmmDCBuyGluttonyKey, "true");
	smmDSet(kSmmDCGrimoiresOkKey, "");
	check(smmDCSettleGluttonyPurchase(true) && smmDGet(kSmmDCBuyGluttonyKey) == "verified" && smmDGet(kSmmDCGrimoiresOkKey) == "",
		"verified Gluttony purchase records purchase-derived approval separately without populating _smm.daily.crimboGrimoiresOk");
	check(smmDCGrimoireReadApproved("Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey))
		&& !smmDCGrimoireReadApproved("Grimoire of Wrath", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey)),
		"verified Gluttony purchase authorizes reading only Grimoire of Gluttony");
	string [int] laterDrops = {0: "Grimoire of Gluttony", 1: "Grimoire of Wrath"};
	string [int] askLater = smmDCGrimoiresToAskFrom(laterDrops, smmDGet(kSmmDCBuyGluttonyKey));
	check(count(askLater) == 1 && askLater[0] == "Grimoire of Wrath"
		&& smmDCAskGrimoireFrom(smmDGet(kSmmDCGrimoiresOkKey), true, true, count(askLater)),
		"after a verified Gluttony purchase, a different unread grimoire dropped later that day still triggers ask.crimbo prompting (while verified Gluttony is not re-asked)");
	string [int] gluttonyOnly = {0: "Grimoire of Gluttony"};
	check(count(smmDCGrimoiresToAskFrom(gluttonyOnly, "verified")) == 0 && count(smmDCGrimoiresToAskFrom(gluttonyOnly, "false")) == 1,
		"verified Gluttony copy is not re-asked on retry, whereas an unverified copy still asks");
	// Verified purchase preserves existing ordinary approvals and respects prior "false" refusal of other books
	smmDSet(kSmmDCBuyGluttonyKey, "true");
	smmDSet(kSmmDCGrimoiresOkKey, "Grimoire of Wrath");
	check(smmDCSettleGluttonyPurchase(true) && smmDGet(kSmmDCBuyGluttonyKey) == "verified"
		&& smmDCGrimoireReadApproved("Grimoire of Wrath", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey))
		&& smmDCGrimoireReadApproved("Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey)),
		"verified Gluttony purchase authorizes both Gluttony and previously approved other grimoires");
	smmDSet(kSmmDCBuyGluttonyKey, "true");
	smmDSet(kSmmDCGrimoiresOkKey, "false");
	check(smmDCSettleGluttonyPurchase(true) && smmDGet(kSmmDCGrimoiresOkKey) == "false"
		&& smmDCGrimoireReadApproved("Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey))
		&& !smmDCGrimoireReadApproved("Grimoire of Wrath", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey)),
		"verified Gluttony purchase after declining other grimoires authorizes only Grimoire of Gluttony");
	smmDSet(kSmmDCBuyGluttonyKey, "true");
	smmDSet(kSmmDCGrimoiresOkKey, "Grimoire of Wrath");
	check(!smmDCSettleGluttonyPurchase(false) && smmDGet(kSmmDCBuyGluttonyKey) == "false"
		&& smmDGet(kSmmDCGrimoiresOkKey) == "Grimoire of Wrath"
		&& !smmDCGrimoireReadApproved("Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey)),
		"failed Gluttony purchase revokes buy approval without disturbing already-approved other grimoires");
	// Interrupted purchase (abort during buy() before settlement): pre-buy clear prevents retry and never grants read approval
	smmDSet(kSmmDCBuyGluttonyKey, "true");
	smmDSet(kSmmDCGrimoiresOkKey, "");
	smmDCBeginGluttonyPurchase();
	check(smmDGet(kSmmDCBuyGluttonyKey) == "false" && smmDGet(kSmmDCGrimoiresOkKey) == ""
		&& !smmDCGrimoireReadApproved("Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey))
		&& !smmDCGluttonyBuyApproved(),
		"pre-buy approval consumption ensures an interrupted/aborted buy() never retries or auto-reads Gluttony");
	// Vapor costs: live mall dip below dcVal/ownedVal must never buy mall ahead of owned/rubies
	check(smmDCVaporMarketValue(25000.0, 22000) == 22000.0 && smmDCVaporMarketValue(22000.0, 28749) == 28749.0 && smmDCVaporMarketValue(25000.0, 0) == 25000.0,
		"smmDCVaporMarketValue tracks live mall price when >0 and falls back to dcVal offline");
	float [string] vcDip = smmDCVaporCostsFrom(true, 25000.0, true, 18000.0, 25000.0, 22000, 30000);
	check(vcDip["owned"] == 22000.0 && vcDip["rubies"] == 22000.0 && vcDip["mall"] == 22000.0 && smmDCVaporWay(vcDip, 4500) == "owned",
		"live mall dip below dcVal/ownedVal selects owned spare copy ahead of mall");
	float [string] vcRub = smmDCVaporCostsFrom(false, 0.0, true, 18000.0, 25000.0, 22000, 30000);
	check(smmDCVaporWay(vcRub, 4500) == "rubies", "live mall dip without owned selects cheap spare rubies ahead of mall");
	float [string] vcExpRub = smmDCVaporCostsFrom(false, 0.0, true, 30000.0, 25000.0, 22000, 30000);
	check(smmDCVaporWay(vcExpRub, 4500) == "mall", "expensive rubies (30k > 22k live) still allow cheaper mall purchase");
	float [string] vcHigh = smmDCVaporCostsFrom(true, 22000.0, true, 18000.0, 22000.0, 28749, 30000);
	check(smmDCVaporWay(vcHigh, 4500) == "", "high live mall (28749 >= 22500) defers owned/rubies at Barf turn value");
	check(smmDTDietHallowPerAdvFrom(true, "", 22500.0, 4500) == 0 && smmDTDietHallowPerAdvFrom(true, "", 47500.0, 4500) == 9500,
		"hallowPerAdv gates on blockValue/5 > smmDCTurnValue");
	check(smmDTProtectedTurnsFrom(0, 0, 10) == 10 && smmDTProtectedTurnsFrom(20, 0, 10) == 30
		&& smmDTDietAvailTurnsFrom(10, true, smmDTProtectedTurnsFrom(0, 0, 10), 0) == 0,
		"pending labyrinth reserve includes garboLeaveTurns");
	check(smmDTProtectedTurnsFrom(9, 90, 0, 10) == 109 && smmDTProtectedTurnsFrom(9, -5, -1, 10) == 19,
		"the reserve adds the other moved tasks' turns");
	check(smmDTOtherDeferredTurnsFrom(20, true, 100, 30) == 90 && smmDTOtherDeferredTurnsFrom(20, false, 100, 30) == 20
		&& smmDTOtherDeferredTurnsFrom(0, true, 100, 120) == 0, "other moved tasks: grind needs plus the completion budget left when due");
	SmmDCLPile [int] gvOnly; gvOnly[0] = new SmmDCLPile("50,50", "hot", 70.0, true, 150000.0);
	float [int] noDvV; float [int] noDvR; int [int] noDvC;
	check(round(smmDCLDeferredVaporValueAll(gvOnly, 0, noDvV, 0, noDvR, noDvC, 5, 0, 5175.0, 4500.0, noShort, false)) == 150000 + 4 * 4500
		&& round(smmDCLDeferredVaporValueAll(gvOnly, 0, noDvV, 0, noDvR, noDvC, 5, 0, 5175.0, 4500.0, noShort, true)) == 5 * 4500,
		"explicit giantUsed in smmDCLDeferredVaporValueAll");
	check(smmDCLDeferredVaporBootstrapBudgetFrom(0, 5, 10, true) == 5
		&& smmDCLDeferredVaporBootstrapBudgetFrom(0, 0, 10, true) == 0
		&& smmDCLDeferredVaporBootstrapBudgetFrom(0, 5, 0, true) == 0
		&& smmDCLDeferredVaporBootstrapBudgetFrom(0, 5, 10, false) == 0
		&& smmDCLDeferredVaporBootstrapBudgetFrom(3, 5, 10, true) == 0, "zero-budget deferred vapor bootstrap");
	check(!smmDCLDeferredVaporExhaustionAllowed(false, false, smmDCLDeferredVaporUsableTurns(500, 500, 500, 50, 10, 0))
		&& smmDCLDeferredVaporExhaustionAllowed(false, false, smmDCLDeferredVaporUsableTurns(500, 500, 420, 50, 10, 0))
		&& !smmDCLDeferredVaporExhaustionAllowed(true, false, 5)
		&& !smmDCLDeferredVaporExhaustionAllowed(false, true, 5), "exhaustion retry enforces capRem > 0");
	check(smmDTDietUsesPlanStop(false, "turngen") && !smmDTDietUsesPlanStop(true, "turngen")
		&& !smmDTDietUsesPlanStop(false, "turngen fillBase sweat") && !smmDTDietUsesPlanStop(false, "finish"),
		"post-labyrinth non-fillBase uses candidate stopAt");
	// Crimbo-day order (plan 1.4, #391): which real tasks move behind the labyrinth.
	boolean [string] moved;
	foreach i, t in smmDTasks if (smmDTCrimboDeferrable(t.id, t.phase, t.spends_turns)) moved[t.id] = true;
	foreach id in $strings[nep, dailyDungeon, science, beerLens, ghostCostume, spacegate, fantasyRealm, pirateRealm, drip, gingerbread, route.paid, completion.leprecondo, completion.heartstone, completion.locket]
		check(moved contains id, id + " runs after the labyrinth on a Crimbo day");
	foreach id in $strings[fishing, forced.nc, yachtzee.access, sword.seed, diet.pregarbo, crimbo.freekills, garbo, crimbo.labyrinth, bounty, workshed, completion.read, completion.seamaps, diet, route]
		check(!(moved contains id), id + " keeps its place on a Crimbo day");
	check(smmDTCrimboOrderDayFrom(true, true, true, "true", ""), "crimboFirst, labyrinth pending, known, accepted and not stopped: Crimbo day order");
	check(!smmDTCrimboOrderDayFrom(false, true, true, "true", ""), "no Crimbo order without crimboFirst: garbo does not keep the moved tasks' turns");
	// The labyrinth lost its targets before garbo: garbo keeps the moved tasks' turns (#401).
	check(smmDTGarboLeaveFrom(10, true, false, 75) == 75, "Crimbo order without nobarf: garbo leaves the moved tasks' protected turns");
	check(smmDTGarboLeaveFrom(90, true, false, 75) == 90, "never less than garbo's own leave");
	check(smmDTGarboLeaveFrom(10, true, true, 75) == 10, "with nobarf garbo keeps the turns anyway: its leave is unchanged");
	check(smmDTGarboLeaveFrom(10, false, false, 75) == 10, "no Crimbo order: unchanged");
	check(!smmDTCrimboOrderDayFrom(true, false, true, "true", ""), "no Crimbo order when the labyrinth task is off, done or failed");
	check(!smmDTCrimboOrderDayFrom(true, true, false, "true", ""), "no Crimbo order when this KoLmafia has no labyrinth");
	check(!smmDTCrimboOrderDayFrom(true, true, true, "false", ""), "no Crimbo order when Sacha said no labyrinth today");
	check(!smmDTCrimboOrderDayFrom(true, true, true, "true", "every vein is mined"), "no Crimbo order once the labyrinth stopped for the day");
	check(smmDHookDeferredAfter == "smmDTDeferredAfter" && smmDHookProtectedTurns == "smmDTDeferredProtectedTurns", "the task table installs the Crimbo order hooks");
	testProtectedIntegrated();
	testZeroNeedIntegrated();

	// Kill switches (plan 1.7, #391)
	smmDTestMode = true;
	clear(smmDTestProps);
	check(count(kSmmDSwitches) == 8, "eight kill switches");
	foreach i, name in kSmmDSwitches check(smmDSettings contains name, name + " is a declared setting");
	foreach name in $strings[crimboSpendDown, crimboGrid, crimboVaporDeferred]
		check(smmDSwitchOn(name), name + " (merged with #385-387) stays on by default");
	foreach name in $strings[crimboResistBoost, crimboTurnSplit, crimboDietGems, crimboStorePricing, crimboArbitrage]
		check(!smmDSwitchOn(name), name + " ships off");
	smmDTestProps["smm.daily.crimboTurnSplit"] = "true";
	check(smmDSwitchOn("crimboTurnSplit"), "exactly true switches a path on");
	smmDTestProps["smm.daily.crimboTurnSplit"] = "True";
	check(!smmDSwitchOn("crimboTurnSplit"), "anything but exactly true is off");
	smmDTestProps["smm.daily.crimboGrid"] = "false";
	smmDTestProps["smm.daily.crimboSpendDown"] = "false";
	check(smmDCDietValuationArgs("execute", 50, 0, 0) == "" && smmDCDietValuationArgs("finish pgtier=finish", 50, 0, 0) == "",
		"crimboGrid off: the diet gets no Crimbo valuation args");
	check(!smmDCLSpendDownEligible() && !smmDCLDietValuationEligible(), "crimboSpendDown off: no labyrinth spend-down (and so no curve)");
	check(!contains_text(smmDTDietRunFor("execute", false), "curve="), "the plain diet command carries no curve");
	clear(smmDTestProps);

	check(smmDCLRubiesPathOpenFrom(true, 10, true, false, false), "deferred retry on: rubies still to mine can buy the vapor later");
	check(!smmDCLRubiesPathOpenFrom(true, 10, false, false, false), "crimboVaporDeferred off: rubies still to mine are not counted on");
	check(smmDCLRubiesPathOpenFrom(true, 0, false, false, false), "rubies already held still buy the vapor with the switch off");
	check(!smmDCLRubiesPathOpenFrom(false, 0, true, false, true) && !smmDCLRubiesPathOpenFrom(true, 0, true, true, false) && smmDCLRubiesPathOpenFrom(true, 0, true, true, true),
		"no exchange, no path; vapor decided: only an open retry");

	// Grid fallback (plan 1.7): only a grid failure of a curve plan is planned again
	check(smmDTDietGridFallbackFrom("failed:grid_no_valid_candidate", "ash diet.ash execute curve=1:5000"), "a grid failure with a curve falls back");
	check(!smmDTDietGridFallbackFrom("failed:grid_no_valid_candidate", "ash diet.ash execute"), "no curve: nothing to fall back from (no loop)");
	check(!smmDTDietGridFallbackFrom("failed:over_budget", "ash diet.ash execute curve=1:5000"), "another failure is not retried");
	check(!smmDTDietGridFallbackFrom("ok", "ash diet.ash execute curve=1:5000"), "success is not retried");
	testDietGridFallbackExecuted();
	testLastCallFinish();

	// One deferred-vapor reader (plan 5.4a): the four retry paths share it
	check(smmDCVaporDeferredEpochFrom(true, "e1") == "e1" && smmDCVaporDeferredEpochFrom(false, "e1") == "",
		"crimboVaporDeferred off hides a deferral recorded earlier today");
	check(smmDCVaporDeferredPendingFrom("e1", "", "e1", false), "deferred today, not tried, no vapor used: retry open");
	check(!smmDCVaporDeferredPendingFrom("e0", "", "e1", false), "yesterday's deferral is closed");
	check(!smmDCVaporDeferredPendingFrom("e1", "e1", "e1", false), "one retry a day");
	check(!smmDCVaporDeferredPendingFrom("e1", "", "e1", true), "a vapor already used closes it");
	check(!smmDCVaporDeferredPendingFrom("", "", "", false), "no epoch, no retry");
	smmDTestProps[kSmmDCVaporDeferredKey] = smmDEpoch();
	boolean openWithSwitch = smmDCVaporDeferredEpochNow() == smmDEpoch();
	smmDTestProps["smm.daily.crimboVaporDeferred"] = "false";
	check(openWithSwitch && smmDCVaporDeferredEpochNow() == "" && !smmDCVaporDeferredPendingNow(smmDEpoch()),
		"the live reader follows the switch");
	clear(smmDTestProps);

	// Map failure on an event day (plan 1.3), with injected map failures (plan 5.4d)
	check(smmDCLMapTriesFrom(true) == 3 && smmDCLMapTriesFrom(false) == 1, "3 map tries before garbo on an event day, 1 otherwise");
	check(smmDCLMapDownFrom("e1", "e1", false) && !smmDCLMapDownFrom("e1", "e1", true) && !smmDCLMapDownFrom("e0", "e1", false)
		&& !smmDCLMapDownFrom("", "", false), "the map is down only today and only until it loads");
	check(smmDCLMapHoldFrom(true, true, true, "true", "", true), "map down, labyrinth wanted: garbo holds Barf");
	check(!smmDCLMapHoldFrom(true, true, true, "false", "", true) && !smmDCLMapHoldFrom(true, true, true, "true", "stopped", true)
		&& !smmDCLMapHoldFrom(false, true, true, "true", "", true) && !smmDCLMapHoldFrom(true, true, false, "true", "", true)
		&& !smmDCLMapHoldFrom(true, false, true, "true", "", true) && !smmDCLMapHoldFrom(true, true, true, "true", "", false),
		"no hold when the labyrinth is refused, stopped, off, done, unknown, or the map is up");
	string mapTestJournal = smmDJournalOverride;
	string mapTestEpoch = smmDTestEpoch;
	boolean mapTestLoaded = smmDCLMapLoaded;
	try {
		smmDTestMode = true;
		smmDJournalOverride = "smm-daily-crimbo-map-test.txt";
		smmDTestEpoch = "20991221:0:999";
		smmDJournalLoaded = false;
		smmDJournalEpoch = "";
		clear(smmDJournal);
		map_to_file(smmDJournal, smmDJournalOverride);
		map_to_file(smmDJournal, smmDJournalArchiveFile(smmDTestEpoch));
		string ep = smmDTestEpoch;

		// #804: use a nonfaxable sentinel to exercise selection without a bot.
		boolean [monster] faxMissing;
		faxMissing[$monster[none]] = true;
		clear(smmDTestProps);
		smmDCLMapLoaded = false;
		smmDCLTestMapFailures = 0;
		smmDCLTestMapCalls = 0;
		smmDSet("smm.daily.profile", "plan");
		smmDSet("_smm.crimbo.mapEpoch", "yesterday");
		smmDSet("_smm.crimbo.mapStatus", "ok");
		smmCFaxTarget(faxMissing, "ask.fax");
		check(smmDCLTestMapCalls == 0, "outside Crimbo the fax does not request a map");
		smmDSet("_smm.test.crimboEventDay", "true");
		smmDSet("smm.daily.task.crimbo.freekills", "off");
		smmCFaxTarget(faxMissing, "ask.fax");
		check(smmDCLTestMapCalls == 0, "no map for a disabled free-kill sweep");
		smmDSet("smm.daily.task.crimbo.freekills", "on");
		smmCFaxTarget(faxMissing, "ask.fax");
		check(smmDCLTestMapCalls == 1 && smmCCrimboSweepActive(), "the first fax selection loads today's free-kill map before ask.crimbo");
		smmDCLPreGarboMap("ask.crimbo");
		check(smmDCLTestMapCalls == 1, "ask.crimbo reuses the fax map attempt");

		// an event day whose map stays down through 3 tries
		clear(smmDTestProps);
		smmDCLMapLoaded = false;
		smmDTestProps["_smm.test.crimboEventDay"] = "true";
		smmDCLTestMapFailures = 99;
		smmDCLTestMapCalls = 0;
		smmDCLPreGarboMap("ask.crimbo");
		check(smmDCLTestMapCalls == 3 && smmDGet(kSmmDCLMapDownKey) == ep && smmDCLMapDownNow(), "event day: 3 tries, then the map is recorded down");
		smmDCLPreGarboMap("garbo");
		check(smmDCLTestMapCalls == 3, "garbo does not try again after ask.crimbo's tries the same day");
		check(!smmDCLMapRetryOnce("garbo.final", kSmmDCLMapFinalRetryKey) && smmDCLTestMapCalls == 4, "garbo.final tries once more");
		check(!smmDCLMapRetryOnce("garbo.final", kSmmDCLMapFinalRetryKey) && smmDCLTestMapCalls == 4, "and only once");
		check(!smmDCLMapRetryOnce("crimbo.labyrinth", kSmmDCLMapLabRetryKey) && smmDCLTestMapCalls == 5, "crimbo.labyrinth has its own retry");
		check(smmDCLDone(), "a labyrinth whose map retry failed is done for now (no failure): garbo.final spends the turns");
		// Manual targets do not reopen the labyrinth while the map is down (#402).
		smmDTestProps["smm.daily.crimboVeins"] = "10,10;12,14";
		smmDTestProps["smm.daily.crimboRooms"] = "11,11|The Quiet Sacrifice Museum|physical";
		check(smmDCLMapTargetCount() >= 3, "with the map down the configured manual targets count as targets");
		smmDTTestSpendDownEligible = "true";
		check(!smmDTGarboFinalSpendDownNow() && smmDCLTestMapCalls == 5, "garbo.final skips the spend-down while the map stays down, manual targets or not");
		check(!smmDTLabSpendDownNow("diet.finish") && smmDCLTestMapCalls == 5, "diet.finish skips it too, without another retry after garbo.final's");
		check(!smmDCLSpendDownEligible(), "the shared spend-down eligibility refuses a down map");
		check(!smmDTGarboFinalSpendDownFrom(true, true) && smmDTGarboFinalSpendDownFrom(false, true) && !smmDTGarboFinalSpendDownFrom(false, false),
			"spend-down needs the map up and the labyrinth eligible");
		// the map comes back at the labyrinth's retry
		smmDTestProps[kSmmDCLMapLabRetryKey] = "";
		smmDCLTestMapFailures = 0;
		check(smmDCLMapRetryOnce("crimbo.labyrinth", kSmmDCLMapLabRetryKey) && smmDCLTestMapCalls == 6 && !smmDCLMapDownNow(),
			"a map that comes back ends the hold");
		check(!smmDCLMapRetryOnce("garbo.final", kSmmDCLMapFinalRetryKey) && smmDCLTestMapCalls == 6, "no retry once the map is up");
		check(smmDTGarboFinalSpendDownNow(), "once the map is back an eligible labyrinth spends down at garbo.final");
		check(smmDTLabSpendDownNow("diet.finish"), "and at diet.finish");
		smmDTTestSpendDownEligible = "";

		// an event day where the third try loads
		clear(smmDTestProps);
		smmDCLMapLoaded = false;
		smmDTestProps["_smm.test.crimboEventDay"] = "true";
		smmDCLTestMapFailures = 2;
		smmDCLTestMapCalls = 0;
		smmDSet("smm.daily.profile", "plan");
		smmCFaxTarget(faxMissing, "completion.fax");
		check(smmDCLTestMapCalls == 3 && smmDGet(kSmmDCLMapDownKey) == "" && smmDCLHasLiveMap() && smmCCrimboSweepActive(), "standalone fax on an event day: the third try loads the map");

		// not an event day: one try and no hold (yesterday's map alone is not an event day)
		clear(smmDTestProps);
		smmDCLMapLoaded = false;
		smmDCLTestMapFailures = 99;
		smmDCLTestMapCalls = 0;
		smmDCLPreGarboMap("ask.crimbo");
		check(smmDCLTestMapCalls == 1 && smmDGet(kSmmDCLMapDownKey) == "" && !smmDCLMapDownNow(), "no event day: one try, nothing held");

		// #703: shared page redaction, smmDCHandSold, and smmDCSpareGem unstarted-ledger guard
		string rawHtml = "pwd=0123456789abcdef0123456789abcdef&x=mysessionhash";
		check(smmDCRedactPage(rawHtml, "mysessionhash") == "pwd=REDACTED&x=REDACTED" && smmDCLRedactPage(rawHtml, "mysessionhash") == "pwd=REDACTED&x=REDACTED",
			"smmDCRedactPage and delegating smmDCLRedactPage redact session hashes and 32-hex tokens");
		check(!smmDCSpareGem(smmDCItem("Hell ruby"), 100000.0, "unstarted ledger test", true),
			"smmDCSpareGem refuses mall buys when spending ledger has not started");
		string crimboSrc = file_to_buffer("scripts/smmDailyCrimbo.ash").to_string();
		check(crimboSrc.contains_text("if (!mallGems || !smmSpendStarted()) return false;"),
			"smmDCSpareGem enforces smmSpendStarted() before mall buy");
	} finally {
		smmDCLTestMapFailures = -1;
		smmDTTestSpendDownEligible = "";
		smmDCLMapLoaded = mapTestLoaded;
		smmDJournalOverride = mapTestJournal;
		smmDTestEpoch = mapTestEpoch;
		smmDJournalLoaded = false;
		smmDJournalEpoch = "";
		clear(smmDJournal);
		clear(smmDTestProps);
	}
	smmDTestMode = false;
	if (failures == 0) print("PASS smmDailyCrimboTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboTest: " + failures + " of " + checks);
}
