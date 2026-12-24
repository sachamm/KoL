// Reservation gates for game actions KoLUtils has no guarded call for: raw
// combat macros started with run_combat, and daily pools spent through gCLI
// commands or page visits (#556). Only another owner's current-epoch hold
// (resources reserve <pool> <owner> <units>) refuses anything. Without one,
// every function here returns what the caller asked for, unchanged.
//
// Skills go through smmCast / smmRPUseSkill and items through museumSafeUse
// and its siblings, all in smmUtils.ash. Docs: docs/resource-planner.md.
import <smmUtils.ash>

// How many of `wanted` uses, each costing `cost` units of the planner pool,
// may be spent without touching another owner's hold.
int smmGateUses(string pool, int wanted, int cost) {
	if (wanted < 1) return 0;
	if (get_property("smmPlanner.reservations") == "") return wanted;
	int [string] costs;
	costs[pool] = cost;
	return smmRPAllowedUses(wanted, costs);
}
int smmGateUses(string pool, int wanted) { return smmGateUses(pool, wanted, 1); }

// True when units of the pool may be spent now; otherwise says what was left.
boolean smmGateMay(string pool, int units, string what) {
	if (smmGateUses(pool, 1, units) > 0) return true;
	print("Resource planner: not spending " + units + " " + pool + " on " + what + "; it is held for other work (resources status).", "orange");
	return false;
}
boolean smmGateMay(string pool, string what) { return smmGateMay(pool, 1, what); }

// The turns of a buff a caller may ask for when each use of the pool gives
// perUse turns. `turns` unchanged when no hold cuts into the uses needed.
int smmGateBuffTurns(string pool, int turns, int active, int perUse) {
	if (turns <= active || perUse < 1) return turns;
	int needed = (turns - active + perUse - 1) / perUse;
	int allowed = smmGateUses(pool, needed);
	return allowed >= needed ? turns : active + allowed * perUse;
}

// Whether a one-off gCLI command respects the holds on what it spends. Knows
// the commands chooseSneakSkill returns; anything else has no mapped pool.
boolean smmGateCommand(string command) {
	matcher m = create_matcher("(?i)^\\s*(cast|chew|pillkeeper)\\s+(?:([0-9]+)\\s+)?(.+?)\\s*$", command);
	if (!m.find()) return true;
	int times = m.group(2) == "" ? 1 : m.group(2).to_int();
	string what = m.group(3);
	switch (m.group(1).to_lower_case()) {
		case "cast": {
			skill sk = what.to_skill();
			return sk == $skill[none] || smmRPAllowedSkillUses(sk, times) >= times;
		}
		case "chew": {
			item it = what.to_item();
			return it == $item[none] || smmRPMayConsume(times, it);
		}
	}
	// The Eight Days a Week Pill Keeper: the day's first pill is free, others cost 3 spleen
	return !get_property("_freePillKeeperUsed").to_boolean() || smmGateUses("organ.spleen", 1, 3) > 0;
}

// While anything is reserved, the mood runs through moodExecute, whose casts
// keep to MP on hand and the holds; the native "mood execute" checks neither.
// False, with nothing done, when there is no reservation.
boolean smmGateMood() {
	if (count(smmRPReservations()) < 1) return false;
	moodExecute();
	return true;
}

// The macro with the planner's guard on every cast (see smmRPGuardMacro), or a
// text starting kSmmGateRefusal when it would spend something held.
// run_combat takes a string without a ";" as a function name, so that is left
// alone. The Museum guard of executeScript is not applied: these callers check
// the items of their macros themselves.
string kSmmGateRefusal = "abort Resource planner:";

string smmGateMacro(string macro) {
	if (get_property("smmPlanner.reservations") == "" || !macro.contains_text(";")) return macro;
	return smmRPGuardMacro(macro, smmRPOwner(), smmRPLiveResources(), smmRPReservations());
}

// Why a fight with this macro should not be started, "" when it may be. Checked
// before the page visit that starts it: a refusal inside the fight leaves the
// fight open. mpNeed is the MP the macro's casts take in
// all; at least one cast of each listed skill is counted.
string smmGateFightProblem(string macro, int mpNeed) {
	if (get_property("smmPlanner.reservations") == "") return "";
	string guarded = smmGateMacro(macro);
	if (guarded.starts_with(kSmmGateRefusal))
		return guarded.substring("abort ".length()).replace_string(";", "");
	int held = burnMPHeldForOthers();
	mpNeed = max(mpNeed, smmListedSkillMPCost(macro));
	if (held > 0 && mpNeed > 0 && my_mp() - held < mpNeed)
		return "Resource planner: " + my_mp() + " MP, of which " + held + " is held for other work, and the fight needs " + mpNeed;
	return "";
}

// run_combat for macro text, with the guard. Aborts on a refusal, as
// executeScript does; callers use smmGateFightProblem to avoid getting there.
string smmGateRunCombat(string macro) {
	string guarded = smmGateMacro(macro);
	if (guarded.starts_with(kSmmGateRefusal)) abort(guarded);
	return run_combat(guarded);
}
