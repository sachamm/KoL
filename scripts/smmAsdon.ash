// The Asdon load by hand (issue #612; docs/daily-script.md, "The Asdon load").
//
//   smmAsdon status   what a load would do now; changes nothing
//   smmAsdon first    one drive: 13 bottles at most, the gauge and the effect read
//   smmAsdon load     the whole load (smm.daily.asdonLoadTurns); each call adds it again
//
// Install the Asdon Martin first; this script never changes the workshed. It
// never buys, and stops with a reason instead of aborting.
import <smmDailyTasks.ash>

void main(string command) {
	string what = smmWorkshedTrim(command).to_lower_case();
	if (what == "first" || what == "load") {
		SmmALResult r = smmALLoad(what == "first" ? kSmmALDriveTurns : smmALLoadTurnsFrom(smmDSetting("asdonLoadTurns")), true);
		print("smmAsdon " + what + ": " + smmALText(r), "blue");
		if (r.problem != "") print("smmAsdon stopped: " + r.problem, "red");
		return;
	}
	if (what != "status") { print("smmAsdon status | first | load", "red"); return; }
	string due = smmALDue();
	print("smmAsdon: a load is " + (due == "" ? "due" : "not due: " + due), "blue");
	foreach i, it in kSmmALKinds
		print("  " + it + ": " + item_amount(it) + " held, " + smmALBurnable(it) + " may be burned");
	print("  " + smmALBottles() + " bottles cover " + smmALTurnsFromFuel(smmALBottles() * kSmmALBottleFuel) + " turns; "
		+ have_effect($effect[Driving Observantly]) + " turns are left; workshed: " + get_workshed());
}
