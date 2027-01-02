// smmDaily: today's code, one task at a time. See docs/daily-script.md.
//
// Each function here is a block lifted from dailyGrind() in
// smmUnrestricted.ash, unchanged in what it does, so that the engine can
// order, skip, time and journal the pieces. Nothing new is decided here. The
// legacy profile runs these; the plan profile runs smmDailyNew.ash, which
// calls a block from here directly where the block already is the whole task.
//
// A "Ready" function answers "" when the task can run now, else the reason.

import <smmUnrestricted.ash>
import <smmDailyGate.ash>
import <smmGarden.ash>

int smmDLMaxPerTurnCost() {
	return my_class() == $class[seal clubber] ? 0 : 100; // Batter Up! is a beast
}

// dailyGrindMayRun prints its own reason (switched off, over the paid-turn
// budget, or under the turn value on its logged history).
string smmDLControls(string grind) {
	return dailyGrindMayRun(grind) ? "" : "held back by the dailyGrind controls (smm.dailyGrind." + grind + ", see the line above)";
}

// ---------------------------------------------------------------------------
// Breakfast and the free work

void smmDLStore() {
	stockStore(gkStoreHeartbeat);
}

boolean smmDLSecondBreakfastDone() {
	return get_property(gkSecondBreakfastDoneKey).to_boolean();
}

void smmDLSecondBreakfast() {
	secondBreakfast(endGameTurnsSpent());
	burnHP();
	burnMP();
}

// The route returns early, with work left, when a worker ends in a fight, a
// choice or Beaten Up, or when smm.IR.maxActions is reached. dailyGrind()
// simply called it again on the next run. Here the route counts as done only
// when it came back clean, so an interrupted one is picked up again.
boolean smmDLRouteCameBackClean() {
    if (get_property("smm.IR.clubPendingReview")!="" && get_property("clubEmNextWeekMonster")!="") return false;
	if (handling_choice() || current_round() > 0 || have_effect($effect[Beaten Up]) > 0) return false;
	string cap = get_property("smm.IR.maxActions");
	if (cap == "") return true;
	matcher summary = create_matcher("SUMMARY\\tactions=([0-9]+)", file_to_buffer("smm-iotm-route-last.txt").to_string());
	return find(summary) && group(summary, 1).to_int() < max(1, cap.to_int());
}

void smmDLRoute(boolean free_only, string key) {
	set_property(key, "");
	smmIRDailyRoute(free_only, true);
	if (smmDLRouteCameBackClean()) set_property(key, "true");
	else print("smmDaily: the IoTM route stopped with work left; the next smmdaily run picks it up.", "orange");
    if (get_property("smm.IR.clubPendingReview")!="" && get_property("clubEmNextWeekMonster")!="") smmDTaskProblem="an interrupted club copy still needs its landing confirmed";
}

// The paid passes plant tall grass first, after the day's harvest (garden.md 5.1).
void smmDLRouteAll() {
	smmGardenEnsureGrass();
	smmDLRoute(false, "_smm.daily.routeClean.all");
}

void smmDLRoutePaid() {
	smmGardenEnsureGrass();
	// Stage 3 never seeds, including when the Phase 5 task is dry or done.
	boolean prevSkip = smmIRSkipSwordSeed;
	boolean prevReserve = smmIRReserveSwordSeed;
	smmIRSkipSwordSeed = true;
	smmIRReserveSwordSeed = smmDTaskPending("sword.seed");
	try {
		smmDLRoute(false, "_smm.daily.routeClean.all");
	} finally {
		smmIRSkipSwordSeed = prevSkip;
		smmIRReserveSwordSeed = prevReserve;
	}
}

void smmDLRouteFree() {
	smmDLRoute(true, "_smm.daily.routeClean.free");
}

// A whole-route pass covers the free actions too.
boolean smmDLRouteDone() {
	return get_property("_smm.daily.routeClean.all") == "true" || get_property("_smm.daily.routeClean.free") == "true";
}

boolean smmDLRoutePaidDone() {
	return get_property("_smm.daily.routeClean.all") == "true";
}

void smmDLDeeds() {
	dailyDeedsAdv(); // 0 adv
}

// ---------------------------------------------------------------------------
// The grinds, in dailyGrind's order

// ---------------------------------------------------------------------------
// Yachtzee-first forced-NC and Fishy routing (shared by fishing, forced.nc,
// yachtzee.access and garbo). When Spring Break Beach + Fishy make garbo's
// built-in Yachtzee profitable over Shadow Rift, keep Fishy and all forced
// noncombats for garbo; otherwise fall back cleanly to Shadow Rift.

boolean smmDLYachtzeeSettings =
	smmDDeclare("yachtzee", "true", "route forced noncombats to garbo's Yachtzee when Spring Break Beach + Fishy beat Shadow Rift")
	&& smmDDeclare("yachtzeeValue", "45000", "conservative expected net Meat per Yachtzee forced noncombat")
	&& smmDDeclare("yachtzeeTicketCap", "300000", "maximum Meat to pay for a one-day ticket to Spring Break Beach for Yachtzee");

int smmDLCinchRestore(int restNumber) {
	return max(5, min(30, 50 - restNumber * 5));
}

int smmDLFiestaExitsLeft(int cinchUsed, int cinchoRests, int restsLeft) {
	int cinch = max(0, 100 - cinchUsed);
	for i from 0 upto restsLeft - 1
		cinch += smmDLCinchRestore(cinchoRests + i);
	return cinch / 60;
}

int smmDLYachtzeeFishyTurns(int activeFishy, boolean hasFishyPipe, boolean pipeUsed, string skateStatus, boolean skateBuff1Used) {
	int turns = max(0, activeFishy);
	if (hasFishyPipe && !pipeUsed) turns += 10;
	if (skateStatus == "ice" && !skateBuff1Used) turns += 30;
	return turns;
}

int smmDLYachtzeeForces(int spikesLeft, int avalanchesLeft, int fiestaExitsLeft, int tubaLeft, int claraLeft) {
	return max(0, spikesLeft) + max(0, avalanchesLeft) + max(0, fiestaExitsLeft) + max(0, tubaLeft) + max(0, claraLeft);
}

// Conservative turn-bounded force capacity: direct forces (Cincho, Tuba, Clara)
// cost 1 turn each, while combat-dependent forces (Spikes, Avalanches) require a
// setup fight before Yachtzee (conservatively 2 turns each if free fights are gone).
int smmDLYachtzeeUsableForTurns(int directForces, int combatForces, int turnBudget) {
	int turns = max(0, turnBudget);
	int directUsed = min(max(0, directForces), turns);
	int remTurns = max(0, turns - directUsed);
	int combatUsed = min(max(0, combatForces), remTurns / 2);
	return directUsed + combatUsed;
}

record SmmDLYachtzeePlan {
	boolean active;
	int forces;
	int fishy;
	int usable;
	boolean needTicket;
	float ticketCost;
	float netGain;
	string reason;
};

int smmDLYachtzeeTicketBuyCap(float average, int hardCap, int usableForces, int totalForces, float yachtzeeValue, float riftValue) {
	if (average <= 0.0 || hardCap <= 0 || usableForces <= 0) return 0;
	int deferredForces = max(usableForces, totalForces);
	float gain = usableForces * yachtzeeValue - deferredForces * max(0.0, riftValue);
	int profitCap = ceil(gain) - 1;
	if (profitCap <= 0) return 0;
	return max(0, min(min(smmPriceCap(average), hardCap), profitCap));
}

int smmDLYachtzeeTicketBuyCap(float average, int hardCap, int usableForces, float yachtzeeValue, float riftValue) {
	return smmDLYachtzeeTicketBuyCap(average, hardCap, usableForces, usableForces, yachtzeeValue, riftValue);
}

SmmDLYachtzeePlan smmDLYachtzeeEvaluate(boolean enabled, boolean garboPending, boolean accessAllowed,
		boolean hasCharter, boolean hasTodayAccess, int directForces, int combatForces, int fishy, int turnBudget, int breatheTurns,
		int ownedSpareTickets, boolean buyAllowed, int spendBudget, float ticketPrice, float ticketAverage, int ticketHardCap,
		float yachtzeeValue, float riftValue) {
	SmmDLYachtzeePlan plan;
	int direct = max(0, directForces);
	int combat = max(0, combatForces);
	plan.forces = direct + combat;
	plan.fishy = max(0, fishy);
	if (!enabled) { plan.reason = "smm.daily.yachtzee is false"; return plan; }
	if (!garboPending) { plan.reason = "garbo task is not pending"; return plan; }
	if (breatheTurns <= 0) { plan.reason = "cannot breathe underwater for Yachtzee"; return plan; }
	if (plan.forces <= 0) { plan.reason = "no forced noncombats left"; return plan; }
	if (plan.fishy <= 0) { plan.reason = "no Fishy turns available for Yachtzee"; return plan; }
	int turnUsable = smmDLYachtzeeUsableForTurns(direct, combat, turnBudget);
	int fishyUsable = smmDLYachtzeeUsableForTurns(direct, combat, plan.fishy);
	int breatheUsable = smmDLYachtzeeUsableForTurns(direct, combat, breatheTurns);
	if (turnUsable <= 0) { plan.reason = "not enough adventures left for Yachtzee"; return plan; }
	if (fishyUsable <= 0) { plan.reason = "not enough Fishy turns left for Yachtzee"; return plan; }
	if (breatheUsable <= 0) { plan.reason = "not enough underwater breathing turns left for Yachtzee"; return plan; }
	plan.usable = min(plan.forces, min(fishyUsable, min(turnUsable, breatheUsable)));
	// Deferring forced.nc surrenders the Shadow Rift baseline on the entire
	// deferred force pool; Yachtzee must beat that full baseline even if only
	// a subset of forces have Fishy / turns / underwater breathing.
	float riftBaseline = plan.forces * max(0.0, riftValue);
	float grossGain = plan.usable * yachtzeeValue - riftBaseline;
	if (grossGain <= 0.0) {
		plan.reason = "Yachtzee gain (" + round(plan.usable * yachtzeeValue) + ") does not beat Shadow Rift (" + round(riftBaseline) + ") across " + plan.forces + " forces";
		return plan;
	}
	if (hasCharter || hasTodayAccess) {
		plan.needTicket = false;
		plan.ticketCost = 0.0;
	} else {
		if (!accessAllowed) { plan.reason = "yachtzee.access task is off and Spring Break Beach is closed"; return plan; }
		plan.needTicket = true;
		if (ownedSpareTickets > 0) {
			float oppCost = ticketAverage > 0.0 ? ticketAverage : ticketPrice;
			if (oppCost <= 0.0) { plan.reason = "Spring Break Beach ticket value is unknown"; return plan; }
			plan.ticketCost = oppCost;
		} else {
			if (!buyAllowed) { plan.reason = "no-buy fence active and no spare Spring Break Beach ticket owned"; return plan; }
			if (ticketPrice <= 0.0 || ticketAverage <= 0.0) { plan.reason = "Spring Break Beach ticket mall price or average is unknown"; return plan; }
			int marketCap = min(smmPriceCap(ticketAverage), ticketHardCap);
			if (marketCap <= 0 || ticketPrice > marketCap) {
				plan.reason = "Spring Break Beach ticket (" + round(ticketPrice) + ") exceeds cap (" + marketCap + ")";
				return plan;
			}
			if (spendBudget >= 0 && ticketPrice > spendBudget) {
				plan.reason = "shared spending allowance (" + spendBudget + ") cannot fund Spring Break Beach ticket (" + round(ticketPrice) + ")";
				return plan;
			}
			plan.ticketCost = ticketPrice;
		}
	}
	plan.netGain = grossGain - plan.ticketCost;
	if (plan.netGain <= 0.0) {
		plan.reason = "Yachtzee gain (" + round(grossGain) + ") does not cover Spring Break Beach ticket (" + round(plan.ticketCost) + ")";
		return plan;
	}
	plan.active = true;
	plan.reason = "Yachtzee active (" + plan.usable + " forces, est +" + round(plan.netGain) + " Meat over Shadow Rift)";
	return plan;
}

SmmDLYachtzeePlan smmDLYachtzeeEvaluate(boolean enabled, boolean garboPending, boolean accessAllowed,
		boolean hasCharter, boolean hasTodayAccess, int forces, int fishy, int turnBudget, int breatheTurns,
		int ownedSpareTickets, boolean buyAllowed, int spendBudget, float ticketPrice, float ticketAverage, int ticketHardCap,
		float yachtzeeValue, float riftValue) {
	return smmDLYachtzeeEvaluate(enabled, garboPending, accessAllowed, hasCharter, hasTodayAccess,
		forces, 0, fishy, turnBudget, breatheTurns, ownedSpareTickets, buyAllowed, spendBudget,
		ticketPrice, ticketAverage, ticketHardCap, yachtzeeValue, riftValue);
}

SmmDLYachtzeePlan smmDLYachtzeeEvaluate(boolean enabled, boolean garboPending, boolean accessAllowed,
		boolean hasCharter, boolean hasTodayAccess, int forces, int fishy, int turnBudget, boolean canBreathe,
		int ownedSpareTickets, boolean buyAllowed, float ticketPrice, float ticketAverage, int ticketHardCap,
		float yachtzeeValue, float riftValue) {
	return smmDLYachtzeeEvaluate(enabled, garboPending, accessAllowed, hasCharter, hasTodayAccess,
		forces, fishy, turnBudget, canBreathe ? max(0, forces) : 0, ownedSpareTickets, buyAllowed, -1,
		ticketPrice, ticketAverage, ticketHardCap, yachtzeeValue, riftValue);
}

SmmDLYachtzeePlan smmDLYachtzeeEvaluate(boolean enabled, boolean garboPending, boolean accessAllowed,
		boolean hasCharter, boolean hasTodayAccess, int forces, int fishy, int turnBudget, boolean canBreathe,
		int ownedSpareTickets, float ticketPrice, float ticketAverage, int ticketHardCap,
		float yachtzeeValue, float riftValue) {
	return smmDLYachtzeeEvaluate(enabled, garboPending, accessAllowed, hasCharter, hasTodayAccess,
		forces, fishy, turnBudget, canBreathe ? max(0, forces) : 0, ownedSpareTickets, true, -1,
		ticketPrice, ticketAverage, ticketHardCap, yachtzeeValue, riftValue);
}

SmmDLYachtzeePlan smmDLYachtzeeEvaluate(boolean enabled, boolean garboPending, boolean accessAllowed,
		boolean hasCharter, boolean hasTodayAccess, int forces, int fishy,
		int ownedSpareTickets, float ticketPrice, float ticketAverage, int ticketHardCap,
		float yachtzeeValue, float riftValue) {
	return smmDLYachtzeeEvaluate(enabled, garboPending, accessAllowed, hasCharter, hasTodayAccess,
		forces, fishy, max(0, forces), max(0, forces), ownedSpareTickets, true, -1,
		ticketPrice, ticketAverage, ticketHardCap, yachtzeeValue, riftValue);
}

// Defer forced.nc only once Spring Break Beach is confirmed open.
boolean smmDLYachtzeeDeferForcedNc(boolean yachtzeeActive, boolean beachOpen) {
	return yachtzeeActive && beachOpen;
}

// Preserve active Fishy when other Fishy sources cannot cover usable Yachtzee forces.
boolean smmDLYachtzeeReservesFishy(boolean yachtzeeActive, int directForces, int combatForces, int usableForces, int otherFishyTurns) {
	return yachtzeeActive && usableForces > 0 && smmDLYachtzeeUsableForTurns(directForces, combatForces, max(0, otherFishyTurns)) < usableForces;
}

boolean smmDLYachtzeeReservesFishy(boolean yachtzeeActive, int forces, int otherFishyTurns) {
	return smmDLYachtzeeReservesFishy(yachtzeeActive, max(0, forces), 0, max(0, forces), otherFishyTurns);
}

int smmDLYachtzeeCombatForcesNow() {
	int spikes = available_amount($item[Jurassic Parka]) > 0 ? max(0, 5 - smmDGet("_spikolodonSpikeUses").to_int()) : 0;
	int avalanches = available_amount($item[McHugeLarge left ski]) > 0 ? max(0, 3 - smmDGet("_mcHugeLargeAvalancheUses").to_int()) : 0;
	return spikes + avalanches;
}

int smmDLYachtzeeDirectForcesNow() {
	int fiesta = available_amount($item[Cincho de Mayo]) > 0
		? smmDLFiestaExitsLeft(smmDGet("_cinchUsed").to_int(), smmDGet("_cinchoRests").to_int(), max(0, total_free_rests() - smmDGet("timesRested").to_int()))
		: 0;
	int tuba = available_amount($item[Apriling band tuba]) > 0 ? max(0, 3 - smmDGet("_aprilBandTubaUses").to_int()) : 0;
	int clara = available_amount($item[Clara's bell]) > 0 && smmDGet("_claraBellUsed") != "true" ? 1 : 0;
	return fiesta + tuba + clara;
}

int smmDLYachtzeeForcesNow() {
	return smmDLYachtzeeCombatForcesNow() + smmDLYachtzeeDirectForcesNow();
}

int smmDLYachtzeeOtherFishyNow() {
	return smmDLYachtzeeFishyTurns(0, available_amount($item[fishy pipe]) > 0, smmDGet("_fishyPipeUsed") == "true",
		smmDGet("skateParkStatus"), smmDGet("_skateBuff1") == "true");
}

boolean smmDLYachtzeeTaskRunnable(boolean pending, boolean done, string readyWhy, string engineWhy) {
	return pending && !done && readyWhy == "" && engineWhy == "";
}

boolean smmDLYachtzeeTaskMayRun(SmmDTask t) {
	if (!smmDTaskPending(t.id)) return false;
	boolean done = t.done_fn != "" && smmDCallBool(t.done_fn);
	if (done) return false;
	string readyWhy = t.ready_fn != "" ? smmDCallString(t.ready_fn) : "";
	if (readyWhy != "") return false;
	return smmDLYachtzeeTaskRunnable(true, false, "", smmDEngineBlock(t));
}

boolean smmDLYachtzeeSwordSeedMayRun() {
	return (smmDTaskIndex contains "sword.seed") && smmDLYachtzeeTaskMayRun(smmDTasks[smmDTaskIndex["sword.seed"]]);
}

int smmDLYachtzeeInterveningTurns(int phase3NeedTurns, int museumCap, int completionTurns, boolean swordSeedPending) {
	int p3 = museumCap >= 0 ? min(max(0, phase3NeedTurns), museumCap) : max(0, phase3NeedTurns);
	return p3 + max(0, completionTurns) + (swordSeedPending ? 1 : 0);
}

int smmDLYachtzeeInterveningTurnsNow(int fromPhase) {
	int p3Museum = 0;
	int p3Other = 0;
	boolean anyComp = false;
	if (fromPhase < 5) {
		foreach i, t in smmDTasks {
			if (t.phase < fromPhase || t.phase > 4 || !t.spends_turns || t.id == "fishing") continue;
			if (!smmDLYachtzeeTaskMayRun(t)) continue;
			if (t.phase == 3) {
				int need = t.need;
				if (need <= 0 && t.need_fn != "") need = smmDCallInt(t.need_fn);
				if (t.museum) p3Museum += max(0, need); else p3Other += max(0, need);
			} else if (t.phase == 4) anyComp = true;
		}
	}
	int museumLeft = max(0, smmDSettingInt("museumTurns") - smmDMuseumTurnsUsed());
	int compTurns = anyComp ? max(0, smmDSettingInt("completionTurns")) : 0;
	return smmDLYachtzeeInterveningTurns(p3Museum, museumLeft, compTurns, smmDLYachtzeeSwordSeedMayRun()) + p3Other;
}

int smmDLYachtzeeInterveningTurnsNow() {
	return smmDLYachtzeeInterveningTurnsNow(5);
}

int smmDLYachtzeeActiveFishy(int activeFishy, int interveningTurns) {
	return max(0, max(0, activeFishy) - max(0, interveningTurns));
}

int smmDLYachtzeeActiveFishy(int activeFishy, boolean swordSeedPending) {
	return smmDLYachtzeeActiveFishy(activeFishy, swordSeedPending ? 1 : 0);
}

int smmDLYachtzeeFishyNow(int fromPhase) {
	return smmDLYachtzeeActiveFishy(have_effect($effect[Fishy]), smmDLYachtzeeInterveningTurnsNow(fromPhase)) + smmDLYachtzeeOtherFishyNow();
}

int smmDLYachtzeeFishyNow() {
	return smmDLYachtzeeFishyNow(5);
}

int smmDLYachtzeeSpareTickets() {
	item ticket = $item[one-day ticket to Spring Break Beach];
	int have = item_amount(ticket) + closet_amount(ticket) + (can_interact() ? storage_amount(ticket) : 0);
	if (have <= 0) return 0;
	if (!is_displayable(ticket)) return have;
	return min(have, smmMuseumSpareCopies(ticket));
}

// Player-only underwater breathing gear (excludes familiar equipment like das boot).
boolean [item] kSmmDLPlayerBreatheGear = $items[
	crappy Mer-kin mask, Mer-kin gladiator mask, Mer-kin scholar mask,
	aerated diving helmet, old SCUBA tank, oxygenated eggnog helmet,
	The Crown of Ed the Undying, Elf Guard SCUBA tank, makeshift SCUBA gear
];

int smmDLYachtzeeActiveTurns(int adventures, int interveningTurns) {
	return max(0, max(0, adventures) - max(0, interveningTurns));
}

int smmDLYachtzeeActiveTurns(int adventures, boolean swordSeedPending) {
	return smmDLYachtzeeActiveTurns(adventures, swordSeedPending ? 1 : 0);
}

int smmDLYachtzeeBreatheTurns(boolean hasPlayerEquip, int effectTurns) {
	return hasPlayerEquip ? 10000 : max(0, effectTurns);
}

int smmDLYachtzeeBreatheTurnsNow(int interveningTurns) {
	foreach it in kSmmDLPlayerBreatheGear {
		if (available_amount(it) > 0 && can_equip(it)) return smmDLYachtzeeBreatheTurns(true, 0);
	}
	return smmDLYachtzeeBreatheTurns(false, smmDLYachtzeeActiveTurns(breatheWaterTurns(), interveningTurns));
}

int smmDLYachtzeeBreatheTurnsNow() {
	return smmDLYachtzeeBreatheTurnsNow(smmDLYachtzeeInterveningTurnsNow(5));
}

// Actual available sober turns for Yachtzee (defers ticket purchases until adventures exist).
int smmDLYachtzeeTurnBudget(int adventures, int leaveTurns, boolean overdrunk) {
	return overdrunk ? 0 : max(0, adventures - max(0, leaveTurns));
}

int smmDLYachtzeeTurnBudgetNow(int interveningTurns) {
	int availTurns = smmDLYachtzeeActiveTurns(my_adventures(), interveningTurns);
	return smmDLYachtzeeTurnBudget(availTurns, smmDSettingInt("garboLeaveTurns"), my_inebriety() > inebriety_limit());
}

int smmDLYachtzeeTurnBudgetNow() {
	return smmDLYachtzeeTurnBudgetNow(smmDLYachtzeeInterveningTurnsNow(5));
}

// A garbo that runs nobarf turns Yachtzee off (#174, #177): it never reaches its
// end-of-day non-Barf turns, where its Yachtzee quest lives. On a Crimbo labyrinth
// day the labyrinth split also decides what garbo.final gets. On December 22 and 23
// yachtzee.access bought a ticket (138,998 and 134,000 Meat) and forced.nc
// deferred its forced noncombats, yet garbo met no Yachtzee on either day.
// nodiet does not matter: garbo's Yachtzee quest runs with it.
string kSmmDLYachtzeeLabyrinthWhy = "Crimbo labyrinth day: garbo runs nobarf, so its Yachtzee never runs";
string kSmmDLYachtzeeArgsWhy = "nobarf in smm.daily.garboArgs: garbo runs nobarf, so its Yachtzee never runs";

// nobarfWhy: why the day's garbo runs nobarf, "" when it does not.
SmmDLYachtzeePlan smmDLYachtzeeNobarfGate(SmmDLYachtzeePlan plan, string nobarfWhy) {
	if (!plan.active || nobarfWhy == "") return plan;
	plan.active = false;
	plan.needTicket = false;
	plan.ticketCost = 0.0;
	plan.netGain = 0.0;
	plan.reason = nobarfWhy;
	return plan;
}

// The labyrinth's own tests live in smmDailyCrimboLabyrinth.ash, which this file
// cannot import; smmDailyTasks.ash names a function that asks them here.
string smmDLYachtzeeNobarfFn = "";
boolean smmDLYachtzeeSetNobarfFn(string fn) {
	smmDLYachtzeeNobarfFn = fn;
	return true;
}

string smmDLYachtzeeNobarfWhyNow() {
	if (smmDLabyrinthDayMarked()) return kSmmDLYachtzeeLabyrinthWhy;
	return smmDLYachtzeeNobarfFn == "" ? "" : smmDCallString(smmDLYachtzeeNobarfFn);
}

SmmDLYachtzeePlan smmDLYachtzeePlanNow(int fromPhase) {
	boolean enabled = smmDSettingBool("yachtzee");
	boolean garboPending = smmDGarboPending();
	boolean accessPending = smmDTaskPending("yachtzee.access");
	boolean hasCharter = smmDGet("sleazeAirportAlways") == "true";
	boolean hasToday = smmDGet("_sleazeAirportToday") == "true";
	int directForces = smmDLYachtzeeDirectForcesNow();
	int combatForces = smmDLYachtzeeCombatForcesNow();
	int forces = directForces + combatForces;
	int intervening = smmDLYachtzeeInterveningTurnsNow(fromPhase);
	int fishy = smmDLYachtzeeActiveFishy(have_effect($effect[Fishy]), intervening) + smmDLYachtzeeOtherFishyNow();
	int turnBudget = smmDLYachtzeeTurnBudgetNow(intervening);
	int breatheTurns = smmDLYachtzeeBreatheTurnsNow(intervening);
	int spares = (hasCharter || hasToday) ? 0 : smmDLYachtzeeSpareTickets();
	boolean buyAllowed = can_interact() && smmDGet("smm.daily.buyFence") == "";
	int spendBudget = smmSpendStarted() ? smmSpendBudget() : -1;
	float price = 0.0;
	float avg = 0.0;
	if (enabled && garboPending && breatheTurns > 0 && forces > 0 && fishy > 0 && turnBudget > 0 && !hasCharter && !hasToday && accessPending && (spares > 0 || buyAllowed) && !smmDTestMode) {
		item ticket = $item[one-day ticket to Spring Break Beach];
		price = to_float(mall_price(ticket));
		avg = smmSpendAveragePrice(ticket);
	}
	SmmDLYachtzeePlan plan = smmDLYachtzeeEvaluate(enabled, garboPending, accessPending, hasCharter, hasToday, directForces, combatForces, fishy,
		turnBudget, breatheTurns, spares, buyAllowed, spendBudget, price, avg, smmDSettingInt("yachtzeeTicketCap"), to_float(smmDSettingInt("yachtzeeValue")), forcedNcRiftValue());
	// Asked only of an active plan: the labyrinth's test values the whole map.
	return smmDLYachtzeeNobarfGate(plan, plan.active ? smmDLYachtzeeNobarfWhyNow() : "");
}

SmmDLYachtzeePlan smmDLYachtzeePlanNow() {
	return smmDLYachtzeePlanNow(5);
}

// dailyGrind() decides this first thing, before breakfast and the route can
// spend turns of the Fishy left from yesterday's pipe. The start of every run
// does the same here (smmDLRunStart), so the test below sees the answer.
void smmDLNoteFishy() {
	if (have_effect($effect[Fishy]) >= 8)
		set_property(gDailyFishingGrindKey, "true");
}

string smmDLFishingReady() {
	SmmDLYachtzeePlan yachtzee = smmDLYachtzeePlanNow(3);
	if (smmDLYachtzeeReservesFishy(yachtzee.active, smmDLYachtzeeDirectForcesNow(), smmDLYachtzeeCombatForcesNow(), yachtzee.usable, smmDLYachtzeeOtherFishyNow()))
		return "preserving Fishy turns for garbo Yachtzee (" + yachtzee.reason + ")";
	if (have_effect($effect[Fishy]) >= 8 || get_property(gDailyFishingGrindKey).to_boolean()) return "";
	return "no Fishy left over from yesterday";
}

void smmDLFishing() {
	smmDLNoteFishy();
	dailyFishingGrind(endGameTurnsSpent(), smmDLMaxPerTurnCost()); // 20 turns, burns item buffs
}

void smmDLBounty() {
	doBounty(); // 20 adv, 5 banishers?
}

// garbageChampagneCharge() can fold the garbage tote, so the readiness test
// reads the same two preferences without calling it.
// dailyGrind() stops after the bounty when smm.dailyGrind.useBanishers is
// false, or when smm.dailyGrind.highItem is false and the champagne bottle
// could still be used, so that the banishers and item-drop buffs are kept for
// work done by hand. An unset answer never stops: the engine does not ask.
// Returns why the run should stop here, "" when it should carry on.
string smmDLHoldReason(string useBanishers, string highItem, boolean champagneUsable) {
	if (useBanishers == "false") return "smm.dailyGrind.useBanishers is false: stopped before the banishers are used";
	if (highItem == "false" && champagneUsable) return "smm.dailyGrind.highItem is false: stopped before the high item drop section";
	return "";
}

string smmDLHoldNow() {
	boolean champagneUsable = get_property("garbageChampagneCharge").to_int() > 0 || !get_property("_garbageItemChanged").to_boolean();
	return smmDLHoldReason(get_property("smm.dailyGrind.useBanishers"), get_property("smm.dailyGrind.highItem"), champagneUsable);
}

string smmDLHoldReady() {
	return smmDLHoldNow() != "" ? "" : "neither smm.dailyGrind.useBanishers nor smm.dailyGrind.highItem asks for a stop";
}

void smmDLHold() {
	smmDStopRun = smmDLHoldNow();
}

string smmDLChampagneReady() {
	if (get_property("garbageChampagneCharge").to_int() > 0 || !get_property("_garbageItemChanged").to_boolean()) return "";
	return "the champagne bottle has no charge and the tote was already folded today";
}

void smmDLChampagne() {
	if (garbageChampagneCharge() <= 0) return;
	int [location] endGameTurnsSpent = endGameTurnsSpent();
	burnChampagneBottle( !isRegularClass()
						|| ! (endGameTurnsSpent[$location[Dreadsylvanian Woods]] < 930
							&& endGameTurnsSpent[$location[Dreadsylvanian Village]] < 930
							&& (my_basestat($stat[muscle]) >= 200
								&& my_basestat($stat[mysticality]) >= 200
								&& my_basestat($stat[moxie]) >= 200)) );
}

void smmDLScience() {
	grindScience(true); // useSweetSynthesis?
}

// Finishing the quest ends the party until rollover, even with free turns left.
string smmDLNepReady() {
	return smmDailyNepBlock(get_property("_neverendingPartyFreeTurns").to_int(), get_property("_questPartyFair"));
}

void smmDLNep() {
	boolean unused = cli_execute("nep prep; nep party;"); // Neverending Party -- prep or prephard
}

boolean smmDLPregrindDone() {
	return get_property("_smm.LandPreGrindDone").to_boolean();
}

void smmDLPregrind() {
	int birdsToSeek = 6 - to_int(get_property("_birdsSoughtToday"));
	if (have_skill($skill[seek out a bird]) && birdsToSeek > 0) {
		if (!smmRPUseSkill($skill[seek out a bird], birdsToSeek)) // optional buff, don't stop the run over it
			print("couldn't seek out all " + birdsToSeek + " birds, continuing", "orange");
	}
	maximizeForItemDrop(1, $location[none]);
	// print-only reports that cost a turn of Asdon fuel and two outfit changes: opt in
	if (get_property("smm.dailyGrind.incomeReport") == "true") {
		currentIncome();
		incomeCalculator();
	}
	set_property("_smm.LandPreGrindDone", "true");
}

boolean smmDLBeerLensPending() {
	return smmDTaskWanted("beerLens") && get_property("_beerLensDrops").to_int() < 3 && dailyGrindMayRun("beerLens");
}

boolean smmDLGhostCostumePending() {
	return smmDTaskWanted("ghostCostume") && !to_boolean(get_property("_smm.GotGhostCostume"))
		&& my_session_items($item[li'l ghost costume]) < 1 && dailyGrindMayRun("ghostCostume");
}

boolean smmDLOasisDone() {
	return get_property("_smm.GrindDone").to_boolean();
}

void smmDLOasis() {
	int maxPerTurnCost = smmDLMaxPerTurnCost();
	// keep banishes back only for the banisher grinds still to do today
	int kSaveBanishes = (smmDLBeerLensPending() ? 4 : 0) + (smmDLGhostCostumePending() ? 8 : 0);
	if (banishesAvailable(maxPerTurnCost) > kSaveBanishes && my_adventures() > 10 && dailyGrindMayRun("oasis")) {
		dailyGrindBegin("oasis");
		int perAdventureCost = perAdventureCost($location[The Oasis]);
		int beatleValue = scarabBeatleValue(perAdventureCost);
		int blurValue = monsterCurrentTotalMeatValue($monster[blur], false) - perAdventureCost;
		print("swarm of scarab beatles: " + beatleValue + ", blurs: " + blurValue, "blue");

		if (beatleValue > kTurnValue && beatleValue > blurValue)
			grindScarabBeatles(maxPerTurnCost, true, kSaveBanishes); // maxPerTurnCost, getBlur, banishes to save
		else if (blurValue > kTurnValue)
			grindDrumMachine(maxPerTurnCost, true, kSaveBanishes); // maxPerTurnCost, getBeatlesOnYellowRay, banishesToSave

		dailyGrindEnd("oasis");
	}
	// Set even when no farming happened: this phase saves banishers and may skip
	// farming (or have no banishes available) or leave yellow rays unused.
	set_property("_smm.GrindDone", "true");
}

string smmDLBeerLensReady() {
	if (get_property("_beerLensDrops").to_int() >= 3) return "all 3 beer lenses have dropped";
	return smmDLControls("beerLens");
}

void smmDLBeerLens() {
	dailyGrindBegin("beerLens");
	grindBeerLens(smmDLMaxPerTurnCost()); // 3-5 adv, 4 banishers
	dailyGrindEnd("beerLens");
}

string smmDLGhostCostumeReady() {
	if (to_boolean(get_property("_smm.GotGhostCostume")) || my_session_items($item[li'l ghost costume]) >= 1)
		return "today's li'l ghost costume is in hand";
	return smmDLControls("ghostCostume");
}

void smmDLGhostCostume() {
	dailyGrindBegin("ghostCostume");
	grindGhostCostume(); // 5-11 adv, 9 banishers
	dailyGrindEnd("ghostCostume");
}

string smmDLSpacegateReady() { return smmDLControls("spacegate"); }

void smmDLSpacegate() {
	dailyGrindBegin("spacegate");
	try {
		saveAndSetProperty("choiceAdventure1251", "6");
		grindSpacegate(gkSpacegateCoordinates);
	} finally {
		restoreSavedProperty("choiceAdventure1251");
	}
	dailyGrindEnd("spacegate");
}

// About 6 adventures for each hour left on the G. E. M.: 30 for a fresh visit
// (fr.ash asks before starting one with fewer). None once it is done, when
// all that is left is depositing the reward.
int smmDLFantasyRealmNeed() {
	if (get_property("_fantasyRealmDone").to_boolean()) return 0;
	int hours = get_property("_frHoursLeft").to_int();
	return hours > 0 ? 6 * hours : 30;
}

void smmDLFantasyRealm() {
	boolean unused;
	boolean frAlreadyDone = get_property("_fantasyRealmDone").to_boolean();
	dailyGrindBegin("fantasyRealm");
	if (!frAlreadyDone)
		unused = smmDCommand("fr best");
 if (smmDTaskProblem != "") return;
	item frTargetItem = get_property("_smm.frTarget").to_item();
	// warn instead of stopping: the grinds below still have daily resources to use
	if (frTargetItem == $item[none] && !frAlreadyDone)
		print("fr best didn't record its target in _smm.frTarget, continuing", "red");
	if (frTargetItem != $item[none]) {
		if (my_session_items(frTargetItem) <= 0 && !get_property("_fantasyRealmDone").to_boolean())
			print("didn't get " + frTargetItem + ", continuing", "red");
		unused = cli_execute("dc top10 " + frTargetItem);
	}
	set_property("_fantasyRealmDone", "true");
	dailyGrindEnd("fantasyRealm");
}

string smmDLPirateRealmReady() {
	if (my_session_items($item[Red Roger's reliquary]) > 0) return "Red Roger's reliquary is in hand";
	if (get_property("_smm.PirateRealmDone").to_boolean()) return "PirateRealm is done";
	return smmDLControls("pirateRealm");
}

void smmDLPirateRealm() {
	dailyGrindBegin("pirateRealm");
	boolean unused = smmDCommand("pr short"); // grind PirateRealm
	dailyGrindEnd("pirateRealm");
}

string smmDLDailyDungeonReady() {
	if (get_property("dailyDungeonDone").to_boolean()) return "the Daily Dungeon is done";
	return smmDLControls("dailyDungeon");
}

void smmDLDailyDungeon() {
	dailyGrindBegin("dailyDungeon");
	grindDailyDungeon();
	dailyGrindEnd("dailyDungeon");
}

string smmDLDripReady() { return smmPrismDay() ? "the Drip waits until after prism day" : smmDLControls("drip"); }

void smmDLDrip() {
	dailyGrindBegin("drip");
	grindDrip();
	dailyGrindEnd("drip");
}

// Pure gating predicate for drip.prep: consume drippy nugget / wine only when
// drippyJuice is below the Drip grind's needed turns AND a Drip Museum rank
// gap is active.
string smmDLDripPrepGateReason(int drippyJuice, int needed, boolean dripRankGapActive) {
	if (!dripRankGapActive)
		return "no active Drip Museum rank gap";
	if (needed <= 0)
		return "no Drip turns needed";
	if (drippyJuice >= needed)
		return "already have " + drippyJuice + " drippyJuice (need " + needed + ")";
	return "";
}

// Checks cached Museum standings only (readiness never fetches missing ranks).
// An item with no cached standing counts as a gap, so a cold cache keeps the
// Drip running as it did before this gate (unknown is not "ranked").
boolean smmDLDripRankGapFrom(boolean displayable, boolean cached, boolean goalKnown, int missing) {
	if (!displayable) return false;
	if (!cached || !goalKnown) return true;
	return missing > 0;
}

boolean smmDLDripRankGapForTier(boolean displayable, boolean cached, boolean goalKnown, int missing, string tier) {
	if (!smmDLDripRankGapFrom(displayable, cached, goalKnown, missing)) return false;
	if (cached && goalKnown && tier != "full") return false;
	return true;
}

boolean smmDLDripRankGapActive() {
	boolean [item] candidates;
	item configured = dailyGrindCollectionTarget("drip");
	if (configured != $item[none]) {
		candidates[configured] = true;
	} else if (have_item($item[maple magnet])) {
		candidates[$item[drippy plum(?)]] = true;
		candidates[$item[drippy stake]] = true;
	} else {
		candidates[$item[drippy grub]] = true;
		candidates[$item[drippy candy bar]] = true;
	}
	foreach it in candidates {
		if (!is_displayable(it)) continue;
		if (!smmMuseumStored(it)) return true; // no cached standing counts as a gap
		SmmMuseumGoal goal = smmMuseumGoal(it);
		string tier = goal.known ? smmMuseumProtectionTierFrom(true, smmMuseumDisplay(it), goal.first_minimum, smmMuseumTop1Plus50Target(goal)) : "full";
		if (smmDLDripRankGapForTier(true, true, goal.known, goal.known ? smmMuseumMissing(it, goal) : 0, tier)) return true;
	}
	return false;
}

// The Drip's turns come from the drippy nugget and glass of drippy wine, which
// need organ space, so they go in before the diet fills the organs.
boolean smmDLDripFits(boolean nugget, int stomach, boolean wine, int liver) {
	return (nugget && stomach >= 5) || (wine && liver >= 5);
}

boolean smmDLDripFits() {
	return smmDLDripFits(!get_property("_drippyNuggetUsed").to_boolean() && available_amount($item[drippy nugget]) > 0,
		fullness_limit() - my_fullness(),
		!get_property("_drippyWineUsed").to_boolean() && available_amount($item[glass of drippy wine]) > 0,
		inebriety_limit() - my_inebriety());
}

string smmDLDripPrepReady() {
	if (smmPrismDay()) return "the Drip waits until after prism day";
	if (!smmDTaskPending("drip")) return "the Drip is not pending today";
	if (!smmDLDripFits()) return "no pending drippy consumable fits";
	string controls = smmDLControls("drip");
	if (controls != "") return controls;
	int juice = get_property("drippyJuice").to_int();
	int needed = dailyGrindCollectionTurns("drip");
	// the turn checks first, so the Museum lookup only runs when it decides
	string gate = smmDLDripPrepGateReason(juice, needed, true);
	if (gate != "") return gate;
	return smmDLDripPrepGateReason(juice, needed, smmDLDripRankGapActive());
}

void smmDLDripPrep() {
	dripConsume();
}

string smmDLDolphinReady() {
	return get_property("dolphinItem") != "" ? "" : "no dolphin item is waiting";
}

void smmDLDolphin() {
	grindDolphinItem();
}

string smmDLWorkshedReady() {
	return smmWorkshedReady();
}

// A switch that cannot be confirmed (a short Asdon tank, a TakerSpace
// collection or a closet pull that failed) fails this task and nothing else:
// the installed workshed stays, the task is tried again on the next run, and
// the rest of the day goes on. An assert here aborted the run before the diet
// and garbo (#418).
string kSmmDLWorkshedProblem = "couldn't confirm the preferred owned workshed installation";
void smmDLWorkshed() {
	if (!smmWorkshedSwitch()) smmDTaskProblem = kSmmDLWorkshedProblem;
}

void smmDLGingerbread() {
	int [int, string] leaderboard = gingerbreadLeaderboard();
	boolean winSprinkles = leaderboard.rank1Amount() <= 3000; // we can get to 3000 in 30 turns
	int gbcTurns = effectiveGingerbreadCityTurns();

	if (winSprinkles && gbcTurns == 0) {
		print("We can win the Gingerbread City sprinkles leaderboard, but this should be done manually with 'gbc win'");
		printTop10List(leaderboard);
	} else if (winSprinkles && gbcTurns < 20) {
		print("Gingerbread City is part done (" + gbcTurns + " turns) and the sprinkles leaderboard looked winnable, finish it manually", "orange");
		printTop10List(leaderboard);
	} else if (!winSprinkles && gbcTurns < 20 && dailyGrindMayRun("gingerbread")) {
		if (gbcTurns > 0 || dailyGrindConfirm("gingerbreadItems", "We can't win the Gingerbread City sprinkles leaderboard, should we grind items?", true)) {
			dailyGrindBegin("gingerbread");
			if (!cli_execute("gbc items")) // last grind of the day, report instead of stopping
				print("'gbc items' failed, finish Gingerbread City manually", "red");
			dailyGrindEnd("gingerbread");
		}
	}
}

// ---------------------------------------------------------------------------
// Forced noncombats: spikolodon spikes, McHugeLarge Avalanche and Fiesta
// Exits (with the free rests that refill Cinch), aimed at the Shadow Rift
// choice that finishes a Rufus quest. They run before garbo, which otherwise
// spends the rests and Cinch on Projectile Pinatas (2026-11-24: 31 rests and
// 430 Cinch, no Fiesta Exit).

string smmDLTestForcedNcAction;
void smmDLForcedNoncombats() {
	forcedNcFailure = "";
	if (smmDTestMode && smmDLTestForcedNcAction != "") {
		string act = smmDLTestForcedNcAction;
		call void act();
	} else {
		grindRufusAndTheShadowRiftsForFree();
	}
	if (forcedNcFailure != "") smmDTaskProblem = forcedNcFailure;
}

// ---------------------------------------------------------------------------
// The nightcap, as run by hand until 2026-11-24

// nightcap.before spends the forces an earlier, stopped forced.nc left. When it
// has used up the last one, forced.nc has nothing left to do and its old error
// must not keep the day INCOMPLETE (2026-12-24, #636).
boolean smmDLForcedNcSettled(string earlierError, string failure, boolean nothingLeft) {
	return earlierError != "" && failure == "" && nothingLeft;
}

void smmDLSettleForcedNc(boolean nothingLeft) {
	if (!smmDLForcedNcSettled(smmDGet("_smm.daily.error.forced.nc"), forcedNcFailure, nothingLeft)) return;
	smmDCheckpoint("forced.nc", "DONE", "every force was used by a later task", 0, true, false, smmDMuseumTurnsUsed(), "");
}

string smmDLTestBeforeOverdrunkAction;
void smmDLBeforeOverdrunk() {
	forcedNcFailure = "";
	if (smmDTestMode && smmDLTestBeforeOverdrunkAction != "") {
		string act = smmDLTestBeforeOverdrunkAction;
		call void act();
	} else {
		beforeOverdrunkGoodNight();
	}
	if (forcedNcFailure != "") smmDTaskProblem = forcedNcFailure;
	smmDLSettleForcedNc(forcedNcNothingLeft());
}

// Each overdrunk activity has its own journal entry in smmdaily.
void smmDLOverdrunkPrep() {
 automate_dressup($location[none], "item", "item", "0.1 mp, -equip \"i voted!\" sticker, -equip Kramco Sausage-o-Matic&trade;");
}

// Explicit body slots for rollover outfit snapshot/restoration (#793). Never
// iterate $slots[], which also contains Eternity Codpiece gem slots (#776).
slot [int] kSmmDLRolloverBodySlots = {
	0: $slot[hat],
	1: $slot[weapon],
	2: $slot[off-hand],
	3: $slot[back],
	4: $slot[shirt],
	5: $slot[pants],
	6: $slot[acc1],
	7: $slot[acc2],
	8: $slot[acc3],
};

record SmmDLOutfitSnapshot {
	familiar fam;
	item [slot] gear;
};

// Offline test seam for overdrunk rollover-guard and Time-Spinner task tests (#793).
boolean smmDLOverdrunkTestMode;
familiar smmDLTestFamiliar = $familiar[none];
item [slot] smmDLTestEquipped;
int smmDLTestRound;
boolean smmDLTestInChoice;
int smmDLTestAdventures;
boolean smmDLTestHasSpinner;
boolean smmDLTestHasLocket;
int smmDLTestLocketFought;
boolean smmDLTestHasFax;
boolean smmDLTestFaxUsed;
string smmDLTestPrepAction;
string smmDLTestUseFamiliarAction;
string smmDLTestEquipAction;
string smmDLTestFallbackDressAction;
string smmDLTestFaxAction;
string smmDLTestLocketAction;

familiar smmDLRolloverFamiliarNow() {
	return smmDLOverdrunkTestMode ? smmDLTestFamiliar : my_familiar();
}

item smmDLRolloverEquippedNow(slot s) {
	if (smmDLOverdrunkTestMode) return (smmDLTestEquipped contains s) ? smmDLTestEquipped[s] : $item[none];
	return equipped_item(s);
}

boolean smmDLRolloverUseFamiliar(familiar f) {
	if (smmDLOverdrunkTestMode) {
		if (smmDLTestUseFamiliarAction != "") {
			string act = smmDLTestUseFamiliarAction;
			return call boolean act(f);
		}
		smmDLTestFamiliar = f;
		return true;
	}
	return use_familiar(f);
}

boolean smmDLRolloverEquip(slot s, item it) {
	if (smmDLOverdrunkTestMode) {
		if (smmDLTestEquipAction != "") {
			string act = smmDLTestEquipAction;
			return call boolean act(s, it);
		}
		smmDLTestEquipped[s] = it;
		return true;
	}
	return equip(s, it);
}

boolean smmDLRolloverCanRestoreNow() {
	int round = smmDLOverdrunkTestMode ? smmDLTestRound : current_round();
	boolean inChoice = smmDLOverdrunkTestMode ? smmDLTestInChoice : handling_choice();
	return round == 0 && !inChoice && smmDGet(kSmmDFencedKey) == "";
}

boolean smmDLRolloverFallbackDress() {
	if (smmDLOverdrunkTestMode && smmDLTestFallbackDressAction != "") {
		string act = smmDLTestFallbackDressAction;
		return call boolean act();
	}
	return smmGoodNightDressRollover();
}

SmmDLOutfitSnapshot smmDLSnapshotOutfit() {
	SmmDLOutfitSnapshot snap;
	snap.fam = smmDLRolloverFamiliarNow();
	foreach i, s in kSmmDLRolloverBodySlots
		snap.gear[s] = smmDLRolloverEquippedNow(s);
	snap.gear[$slot[familiar]] = smmDLRolloverEquippedNow($slot[familiar]);
	return snap;
}

boolean smmDLOutfitMatchesSnapshot(SmmDLOutfitSnapshot snap) {
	if (smmDLRolloverFamiliarNow() != snap.fam) return false;
	foreach i, s in kSmmDLRolloverBodySlots
		if (smmDLRolloverEquippedNow(s) != snap.gear[s]) return false;
	if (snap.fam != $familiar[none] && smmDLRolloverEquippedNow($slot[familiar]) != snap.gear[$slot[familiar]]) return false;
	return true;
}

boolean smmDLSnapshotNeedsItem(SmmDLOutfitSnapshot snap, item it) {
	if (it == $item[none]) return false;
	if (snap.gear[$slot[familiar]] == it) return true;
	foreach i, s in kSmmDLRolloverBodySlots
		if (snap.gear[s] == it) return true;
	return false;
}

// Restores the exact saved familiar and explicit body + familiar slots (matching
// smmDailyOutfitKey()) without touching container slots such as codpiece1..5,
// stickers, folders, card sleeve, or enthroned/bjorned slots (#776, #793).
boolean smmDLRestoreOutfitSnapshot(SmmDLOutfitSnapshot snap) {
	boolean unused;
	if (smmDLRolloverFamiliarNow() != snap.fam) {
		item combatFamItem = smmDLRolloverEquippedNow($slot[familiar]);
		if (smmDLSnapshotNeedsItem(snap, combatFamItem))
			unused = smmDLRolloverEquip($slot[familiar], $item[none]);
	}
	// Unequip only mismatched body slots first so swapped accessories, 2-handed
	// weapons, or Left-Hand Man off-hands never block re-equipping into target slots.
	foreach i, s in kSmmDLRolloverBodySlots {
		item cur = smmDLRolloverEquippedNow(s);
		if (cur != $item[none] && cur != snap.gear[s])
			unused = smmDLRolloverEquip(s, $item[none]);
	}
	if (smmDLRolloverFamiliarNow() != snap.fam)
		unused = smmDLRolloverUseFamiliar(snap.fam);
	if (snap.fam != $familiar[none] && smmDLRolloverFamiliarNow() == snap.fam) {
		item wantFamItem = snap.gear[$slot[familiar]];
		if (smmDLRolloverEquippedNow($slot[familiar]) != wantFamItem)
			unused = smmDLRolloverEquip($slot[familiar], wantFamItem);
	}
	foreach i, s in kSmmDLRolloverBodySlots {
		item want = snap.gear[s];
		if (want != $item[none] && smmDLRolloverEquippedNow(s) != want)
			unused = smmDLRolloverEquip(s, want);
	}
	return smmDLOutfitMatchesSnapshot(snap);
}

boolean smmDLOverdrunkHadRolloverFrom(string dressed, string goodnightDone, string epoch) {
	return dressed == "true" || (epoch != "" && goodnightDone == epoch);
}

boolean smmDLOverdrunkHadRollover() {
	return smmDLOverdrunkHadRolloverFrom(smmDGet(kSmmGoodNightDressedKey), smmDGet("_smm.daily.done.goodnight"), smmDEpoch());
}

void smmDLRunOverdrunkWithRolloverGuard(string actionFn) {
	boolean hadRollover = smmDLOverdrunkHadRollover();
	// Only trust the currently worn outfit as a rollover snapshot when the
	// rollover marker explicitly confirms it is dressed ("true"). An empty or
	// "false" marker with done.goodnight == epoch must fall back to
	// smmGoodNightDressRollover() rather than promoting unknown gear to "true".
	boolean trustSnapshot = smmDGet(kSmmGoodNightDressedKey) == "true";
	SmmDLOutfitSnapshot savedOutfit;
	if (hadRollover) {
		if (trustSnapshot) savedOutfit = smmDLSnapshotOutfit();
		// Clear the rollover marker before changing gear so any crash or abort
		// leaves _smm.daily.rolloverDressed == "false", unlocking close.outfit
		// and emergency rollover dressup (#793).
		boolean unused = smmGoodNightRecordDress(false);
	}
	boolean bodyReturned = false;
	try {
		if (smmDLOverdrunkTestMode && smmDLTestPrepAction != "") {
			string prep = smmDLTestPrepAction;
			call void prep();
		} else {
			smmDLOverdrunkPrep();
		}
		call void actionFn();
		bodyReturned = true;
	} finally {
		if (hadRollover) {
			if (!bodyReturned) {
				boolean unused = smmGoodNightRecordDress(false);
			} else if (!smmDLRolloverCanRestoreNow()) {
				print("smmDaily: cannot safely restore rollover outfit after late overdrunk retry (open encounter/choice or fenced items); leaving marker false", "orange");
				boolean unused = smmGoodNightRecordDress(false);
				if (smmDTaskProblem == "") smmDTaskProblem = "could not restore rollover outfit after late overdrunk retry (unsafe state)";
			} else {
				boolean restoredOk = false;
				if (trustSnapshot) restoredOk = smmDLRestoreOutfitSnapshot(savedOutfit);
				if (!restoredOk) {
					if (trustSnapshot)
						print("smmDaily: rollover outfit snapshot did not fully restore; falling back to rollover dressup", "orange");
					restoredOk = smmDLRolloverFallbackDress();
				}
				boolean unused = smmGoodNightRecordDress(restoredOk);
				if (!restoredOk && smmDTaskProblem == "")
					smmDTaskProblem = "could not restore rollover outfit after late overdrunk retry";
			}
		}
	}
}

boolean smmDLSpinnerUnavailable(boolean owned, int minutesUsed) {
	return smmDailySourceUnavailable(owned, minutesUsed, 10);
}

string smmDLSpinnerShortfallFrom(string skipReason, int maxMP, int minutesUsed) {
	if (skipReason == "" || minutesUsed >= 10) return "";
	string detail = skipReason;
	if (skipReason == "low_capacity") detail = "low_capacity (max MP " + maxMP + " too low for Way Back fight)";
	else if (skipReason == "low_mp") detail = "low_mp (owned MP restorers exhausted; max MP " + maxMP + ")";
	else if (skipReason == "low_mp_after_heal") detail = "low_mp_after_heal (insufficient MP after pre-fight heal; max MP " + maxMP + ")";
	return "Time-Spinner skipped: " + detail + " (" + minutesUsed + "/10 minutes used)";
}

void smmDLGoodNightRoute() {
 if (my_adventures() > 0 && smmIREnabled() && !inRonin() && my_path() == $path[none]) smmIRDailyRoute(true, true);
}
void smmDLGoodNightFaxAction() {
 if (smmDLOverdrunkTestMode && smmDLTestFaxAction != "") {
  string act = smmDLTestFaxAction;
  call void act();
  return;
 }
 burnFax(false);
}
void smmDLGoodNightFax() {
 int adv = smmDLOverdrunkTestMode ? smmDLTestAdventures : my_adventures();
 boolean used = smmDLOverdrunkTestMode ? smmDLTestFaxUsed : get_property("_photocopyUsed").to_boolean();
 if (adv <= 0 || used) return;
 boolean hasFax = smmDLOverdrunkTestMode ? smmDLTestHasFax
  : (item_amount($item[photocopied monster]) > 0 || (get_clan_lounge() contains $item[deluxe fax machine]));
 if (!hasFax) return;
 smmDLRunOverdrunkWithRolloverGuard("smmDLGoodNightFaxAction");
}
int smmDLSpinnerMinutesUsedNow() {
	return (smmDLOverdrunkTestMode || smmTimeSpinnerTestMode ? smmDGet("_timeSpinnerMinutesUsed") : get_property("_timeSpinnerMinutesUsed")).to_int();
}

void smmDLGoodNightSpinnerAction() {
	burn_timespinner();
	boolean owned = smmDLOverdrunkTestMode ? smmDLTestHasSpinner : (available_amount($item[Time-Spinner]) > 0);
	int used = smmDLSpinnerMinutesUsedNow();
	if (smmTimeSpinnerSkipReason != "" && !smmDLSpinnerUnavailable(owned, used)) {
		string shortfall = smmDLSpinnerShortfallFrom(smmTimeSpinnerSkipReason, smmTimeSpinnerSkipMaxMP, used);
		if (shortfall != "") smmDTaskShortfall = shortfall;
	}
}
void smmDLGoodNightSpinner() {
	boolean owned = smmDLOverdrunkTestMode ? smmDLTestHasSpinner : (available_amount($item[Time-Spinner]) > 0);
	int used = smmDLSpinnerMinutesUsedNow();
	if (smmDLSpinnerUnavailable(owned, used)) return;
	int adv = smmDLOverdrunkTestMode ? smmDLTestAdventures : my_adventures();
	if (adv <= 0) return;
	smmDLRunOverdrunkWithRolloverGuard("smmDLGoodNightSpinnerAction");
}
void smmDLGoodNightLocketAction() {
 if (smmDLOverdrunkTestMode && smmDLTestLocketAction != "") {
  string act = smmDLTestLocketAction;
  call void act();
  return;
 }
 burnCombatLoversLocket();
}
void smmDLGoodNightLocket() {
 boolean owned = smmDLOverdrunkTestMode ? smmDLTestHasLocket : (available_amount($item[Combat Lover's Locket]) > 0);
 int fought = smmDLOverdrunkTestMode ? smmDLTestLocketFought : cllNumMonstersFought();
 if (smmDailySourceUnavailable(owned, fought, 3)) return;
 int adv = smmDLOverdrunkTestMode ? smmDLTestAdventures : my_adventures();
 if (adv <= 0) return;
 smmDLRunOverdrunkWithRolloverGuard("smmDLGoodNightLocketAction");
}
void smmDLGoodNightDaycare() { smmDailyBudgetedDaycare(); }
// The task whose excess burn is running: the garbo sink's journal notes and
// purchase markers carry it (smmDTOverdrunkSinkRun in smmDailyTasks.ash, #416).
string smmDLExcessTask;
// A garbo sink whose fenced items did not come back stops the run on an
// invariant (smmDTGarboRunFor). Until that is resolved no further sink runs
// and the gear is not changed, as the runner's emergency dress-up also refuses
// while smm.daily.fenced is set.
boolean smmDLExcessFenceBlocked() {
	return smmDIsFenceProblem(smmDStopRun) || get_property(kSmmDFencedKey) != "";
}
// #542: the burn spends only the turns that fit before the cutoff on a
// last-call day (smmDBurnTurnsNow), and the journal records what lapses and why.
void smmDLBurnExcess(string task) {
	smmDLExcessTask = task;
	gOverdrunkBurnMax = smmDBurnTurnsNow();
	burnOverdrunkExcess();
	gOverdrunkBurnMax = -1;
	smmDLExcessTask = "";
	if (gOverdrunkLapsed > 0)
		smmDLog(task, "NOTE", gOverdrunkLapsed + " adventures over the rollover cap lapse: " + gOverdrunkLapseWhy + " (#542)");
}
void smmDLGoodNightExcess() { smmDLBurnExcess("goodnight.adv.excess"); }

void smmDLGoodNightAdv() { smmDLGoodNightRoute(); }

boolean smmDLGoodNightNeedsRedress(int turnsBefore, int turnsAfter, int advBefore, int advAfter, string outfitBefore, string outfitAfter) {
	return turnsAfter > turnsBefore || advAfter < advBefore || outfitAfter != outfitBefore;
}

boolean smmDLGoodNightNeedsRedress(int turnsBefore, int turnsAfter, int advBefore, int advAfter) {
	return smmDLGoodNightNeedsRedress(turnsBefore, turnsAfter, advBefore, advAfter, "", "");
}

string smmDLGoodNightOutfitKey() { return smmDailyOutfitKey(); }

// The last rollover dress-up of the goodnight task decides whether it is done
// (#417): every dress-up records its result (kSmmGoodNightDressedKey), and a
// last one that failed, was skipped or never ran is a task problem. The task
// then stays unfinished, so the next run tries again and the runner's
// emergency dress-up, which waits for _smm.daily.done.goodnight to be empty,
// still runs.
string smmDLGoodNightDressProblem(string recorded) {
	if (recorded == "true") return "";
	return "the last rollover dress-up did not succeed (" + kSmmGoodNightDressedKey + " = '" + recorded + "'); the character may not be dressed for rollover";
}

// good_night's burnFreeTurnGen (chocolates, essential tofu, the Mayam
// calendar, the latte refill) can add adventures after good_night_adv's
// rollover check, so check again. Any excess sink that spends a turn or
// changes gear/familiar (such as garbo or smmHallo) requires re-dressing for
// rollover afterwards so the rollover outfit is always the last outfit change.
string smmDLTestGoodNightAction;
void smmDLGoodNight(boolean legacyClose) {
	forcedNcFailure = "";
	if (smmDTestMode) smmDSet(kSmmGoodNightDressedKey, "");
	else set_property(kSmmGoodNightDressedKey, "");
	if (smmDTestMode && smmDLTestGoodNightAction != "") {
		string act = smmDLTestGoodNightAction;
		call void act(legacyClose);
	} else {
		good_night(legacyClose);
	}
	if (forcedNcFailure != "") { smmDTaskProblem = forcedNcFailure; return; }
	// spending the excess takes turns: not inside the rollover buffer
	if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) {
		print("goodnight: too close to rollover to spend the adventures that would pass the cap", "orange");
	} else {
		int turnsBefore = total_turns_played();
		int advBefore = my_adventures();
		string outfitBefore = smmDLGoodNightOutfitKey();
		smmDLBurnExcess("goodnight");
		if (smmDLGoodNightNeedsRedress(turnsBefore, total_turns_played(), advBefore, my_adventures(), outfitBefore, smmDLGoodNightOutfitKey())) {
			boolean unused;
			if (smmDLExcessFenceBlocked()) {
				print("goodnight: fenced items remain unreconciled after the excess burn, so the gear is left as it is", "red");
				unused = smmGoodNightRecordDress(false);
			} else unused = smmGoodNightDressRollover();
		}
	}
	string dressProblem = smmDTestMode
		? smmDLGoodNightDressProblem(smmDGet(kSmmGoodNightDressedKey))
		: smmDLGoodNightDressProblem(get_property(kSmmGoodNightDressedKey));
	if (dressProblem != "" && smmDTaskProblem == "") smmDTaskProblem = dressProblem;
}

void smmDLGoodNight() { smmDLGoodNight(true); }

// ---------------------------------------------------------------------------
// Close

void smmDLSpend() {
	// up to half of what the day has netted so far: positive-return buys, then Display Case items on sale
	smmSpendRun();
	if (smmSpendAbortPortfolio && smmDTaskProblem=="") smmDTaskProblem="spending requires reconciliation";
}

void smmDLLedger() {
	printEndGameTurnsSpent();
	printDailyGrindLedger();
}

// ---------------------------------------------------------------------------
// The yes/no questions today's code asks are answered ahead of time for the
// length of a run, with the answer each one defaults to. A preference that is
// already set is left alone.

string [string] smmDLPromptAnswers = {
	"sea": "true",
	"stopForBounty": "false",
	"useBanishers": "true",
	"highItem": "true",
	"dolphin": "true",
	"gingerbreadItems": "true",
};
boolean [string] smmDLPromptsSet;

void smmDLRunStart() {
	smmDGarboPrefsRestore();
	smmDFenceAutoRecover();
	smmDLNoteFishy();
	foreach name, answer in smmDLPromptAnswers {
		if (get_property("smm.dailyGrind." + name) != "") continue;
		set_property("smm.dailyGrind." + name, answer);
		smmDLPromptsSet[name] = true;
	}
}

void smmDLRunEnd() {
 set_property("_smm.grind.active", "");
	foreach name in smmDLPromptsSet
		set_property("smm.dailyGrind." + name, "");
	clear(smmDLPromptsSet);
}
