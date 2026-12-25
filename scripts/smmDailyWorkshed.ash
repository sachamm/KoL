// smmdaily's side of the workshed visit scheduler (workshed plan 4.1 to 4.3
// and 9, follow-up 3, issue #611). The visit itself (the safe return, the
// install, the harvests, the ledger and the stop rule) is in smmWorksheds.ash,
// which smmUnrestricted.ash shares. This file adds:
//
// - the return at the start of every run (the run-start hook), so
//   `smmdaily run garbo` puts the keeper back too; the stage 3 workshed task
//   stays as the backstop;
// - the evening install (task workshed.visit, closing phase), once the
//   nightcap is in and goodnight has finished or failed;
// - the warning before garbo when the keeper is not installed, which records
//   a lost day for the stop rule when a scheduled visitor was not returned.
//
// smm.daily.workshedVisit ships off: the visits by hand of the plan's section
// 1 come first and settle its untested rules. report prints the evening's
// visitor and changes nothing; act installs it.

import <smmDailyCore.ash>
import <smmWorksheds.ash>

boolean smmDWVSettings =
	smmDDeclare("workshedVisit", "off", "workshed visits (workshed plan 4.1): off, report (prints the evening's visitor; changes nothing) or act (installs it after goodnight and takes its first harvest; the next run's start puts the keeper back). The return at run start does not depend on this")
	&& smmDDeclare("workshedVisitor", "auto", "act and report: auto (the plan's order: the Asdon when its load is due, then the cabinet, then the TakerSpace, then the better measured one) or one owned workshed to visit with")
	&& smmDDeclare("workshedSurplus", "off", "cabinet and TakerSpace goods the Museum pause keeps out of the case (workshed plan 6.2, #613): off, report (prints what would be listed) or act (lists it in our shop, at most a week of our share of sales; the case keeps its copies)")
	&& smmDDeclare("workshedVisitStopCleared", "", "the game day (yyyyMMdd) on which the cause of the last lost visit day was fixed: lost days up to it no longer count for the stop rule (4.2)");

string smmDWVModeFrom(string raw) {
	string clean = smmWorkshedTrim(raw).to_lower_case();
	if (clean == "act" || clean == "off" || clean == "report") return clean;
	return clean == "" ? "off" : "report"; // a typo is report, never act
}
string smmDWVMode() { return smmDWVModeFrom(smmDSetting("workshedVisit")); }

// The workshed task's mode also governs the return at run start: off and dry
// (the task's own mode or a dry run) leave the installed workshed alone.
boolean smmDWVWorkshedTaskOn() {
	if (!(smmDTaskIndex contains "workshed")) return !smmDIsDryRun();
	string mode = smmDMode(smmDTasks[smmDTaskIndex["workshed"]]);
	return mode != "off" && mode != "dry";
}
// Logged out in the offline tests, unless a test stands in for the game.
boolean smmDWVLive() { return !smmDTestMode || smmWorkshedTestIo != ""; }

// The run-start return (4.1): before the first task of any run. A failure is
// a warning and a ledger note, never an abort; the stage 3 task reports a
// return that is still missing.
void smmDWVRunStart() {
	if (!smmDWVLive() || !smmDWVWorkshedTaskOn()) return;
	string result = smmWorkshedReturn("run start");
	if (result == "") return;
	smmDLog("workshed", "NOTE", "run-start return: " + result);
}

// The warning before garbo (4.3).
void smmDWVBeforeGarbo(string task) {
	if (!smmDWVLive()) return;
	string warn = smmWorkshedBeforeGarbo();
	if (warn != "") smmDLog(task, "NOTE", "workshed: " + warn);
}

// A visit installed today whose evening step has not finished (a run stopped
// between the install and the harvest or load).
boolean smmDWVNeedsFinishFrom(SmmWorkshedOpen o, string today) {
	return o.visitor > 0 && o.day == today && o.step != "harvested";
}
boolean smmDWVVisitedTodayFrom(SmmWorkshedOpen o, string today) {
	return o.visitor > 0 && o.day == today && o.step == "harvested";
}

// The surplus of visit goods (#613): the spending step never lists an item
// whose pause holds, so this does.
string smmDWVSurplusMode() { return smmDWVModeFrom(smmDSetting("workshedSurplus")); }
string smmDWVSurplusReady() { return smmDWVSurplusMode() == "off" ? "smm.daily.workshedSurplus is off" : ""; }
void smmDWVSurplus() { int listed = smmWorkshedListSurplus(smmDWVSurplusMode() == "act" && !smmDIsDryRun()); }

string smmDWVRunDay() { return smmDRunEpoch == "" ? "" : split_string(smmDRunEpoch, ":")[0]; }

// Once the nightcap is in and goodnight has finished or failed for the day
// (goodnight still fights after dressing for rollover).
string smmDWVNightReadyFrom(boolean overdrunk, boolean goodnightOn, boolean goodnightDoneOrFailed) {
	if (!overdrunk) return "the nightcap is not in yet";
	if (goodnightOn && !goodnightDoneOrFailed) return "goodnight has not finished today";
	return "";
}
string smmDWVNightReady() {
	boolean goodnightOn = (smmDTaskIndex contains "goodnight") && smmDConfiguredMode(smmDTasks[smmDTaskIndex["goodnight"]]) != "off";
	string epoch = smmDEpoch();
	boolean ended = smmDGet("_smm.daily.done.goodnight") == epoch || smmDGet("_smm.daily.failed.goodnight") == epoch;
	return smmDWVNightReadyFrom(my_inebriety() > inebriety_limit(), goodnightOn, ended);
}

string smmDWVReadyFrom(string mode, string nightWhy, boolean finishing, string gateWhy, string runDay, string today, int secondsLeft, boolean inEncounter) {
	if (mode == "off") return "smm.daily.workshedVisit is off";
	if (nightWhy != "") return nightWhy;
	if (finishing) {
		// the same time checks as the install; the change is already spent
		if (runDay == "" || runDay != today) return "the game day is not the one the run began on";
		if (secondsLeft < kSmmWorkshedMarginSeconds) return "less than 15 minutes to rollover";
		if (inEncounter) return "a fight or a choice is open";
		return "";
	}
	return gateWhy;
}

string smmDWVReady() {
	string mode = smmDWVMode();
	if (mode == "off") return "smm.daily.workshedVisit is off";
	if (!smmDWVLive()) return "the game is not available";
	string today = smmWorkshedIo("today", "");
	boolean finishing = smmDWVNeedsFinishFrom(smmWorkshedOpenNow(), today);
	// no new visitor without a way back: the return is the workshed task's
	if (!finishing && smmDTaskIndex contains "workshed") {
		string back = smmDConfiguredMode(smmDTasks[smmDTaskIndex["workshed"]]);
		if (back == "off" || back == "dry") return "the workshed task is " + back + ", so nothing would put the keeper back";
	}
	boolean encounter = smmWorkshedIo("fight", "") == "true" || smmWorkshedIo("choice", "").to_int() != 0;
	int seconds = smmDSecondsToRollover();
	string gate = smmWorkshedEveningGateFrom(smmWorkshedIo("used", "") == "true", smmWorkshedInstalled(), smmWorkshedKeeper(),
		smmDWVRunDay(), today, seconds, encounter);
	return smmDWVReadyFrom(mode, smmDWVNightReady(), finishing, gate, smmDWVRunDay(), today, seconds, encounter);
}

// Tonight's visit is in. The task itself repeats and is held by its readiness
// (the change is used), so a report or an evening with no visitor is no failure.
boolean smmDWVDone() {
	return smmDWVLive() && smmDWVVisitedTodayFrom(smmWorkshedOpenNow(), smmWorkshedIo("today", ""));
}

void smmDWV() {
	string today = smmWorkshedIo("today", "");
	if (smmDWVNeedsFinishFrom(smmWorkshedOpenNow(), today)) {
		if (smmDWVMode() != "act") { smmDLog("workshed.visit", "NOTE", "an interrupted visit waits for smm.daily.workshedVisit = act"); return; }
		smmDLog("workshed.visit", "NOTE", "finishing today's interrupted visit: " + smmWorkshedVisitFinish("workshed.visit"));
		return;
	}
	item keeper = smmWorkshedKeeper();
	SmmWorkshedChoiceOf pick = smmWorkshedPickVisitor(keeper, smmDSetting("workshedVisitor"), smmDSetting("workshedVisitStopCleared"));
	if (pick.visitor == $item[none]) {
		smmDLog("workshed.visit", "NOTE", "no visit tonight: " + pick.why);
		return;
	}
	if (smmDWVMode() != "act") {
		smmDLog("workshed.visit", "NOTE", "report: tonight's visitor would be " + pick.visitor + " (" + pick.why + "); set smm.daily.workshedVisit = act to install it");
		return;
	}
	string result = smmWorkshedVisitInstall(pick.visitor, "workshed.visit");
	smmDLog("workshed.visit", "NOTE", pick.visitor + " (" + pick.why + "): " + result);
}
