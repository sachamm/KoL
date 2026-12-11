// Offline tests for audit value calibration, pool value bounds, and guarded
// marginal resource deltas. Runs logged out in KoLmafia.

import <smmDailyTasks.ash>

int checks;
int failures;

void check(boolean ok, string what) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL smmAuditCalibrationTest: " + what, "red");
	}
}

void testPoolValueGuards() {
	check(smmDTPoolProblem(smmDTParsePool("ok|_x|3||1000")) == "", "non-negative integer pool value is valid");
	check(smmDTPoolProblem(smmDTParsePool("ok|_x|3||force")) == "", "force pool value is valid");
	check(smmDTPoolProblem(smmDTParsePool("ok|_x|3||force/60")) == "", "positive force/N divisor is valid");
	check(smmDTPoolProblem(smmDTParsePool("bad|_x|3||force/0")) != "", "force/0 is rejected");
	check(smmDTPoolProblem(smmDTParsePool("bad|_x|3||force/-5")) != "", "negative force/N divisor is rejected");
	check(smmDTPoolProblem(smmDTParsePool("bad|_x|3||force/abc")) != "", "non-numeric force/N divisor is rejected");
	check(smmDTPoolProblem(smmDTParsePool("bad|_x|3||-100")) != "", "negative integer pool value is rejected");
	check(smmDTPoolProblem(smmDTParsePool("bad|_x|3||1000000001")) != "", "out-of-bounds integer pool value is rejected");

	float [item] price = {$item[pocket wish]: 48000.0, $item[11-leaf clover]: 0.0, $item[seal tooth]: -5.0};
	check(smmDTPoolUnitValue(smmDTParsePool("w|_genieWishesUsed|3|item:genie bottle|price:pocket wish"), 15000.0, price) == 48000.0, "positive quoted item price is returned");
	check(smmDTPoolUnitValue(smmDTParsePool("c|_cloversPurchased|3||price:11-leaf clover"), 15000.0, price) < 0.0, "zero item quote stays unvalued instead of 0 Meat");
	check(smmDTPoolUnitValue(smmDTParsePool("t|_x|3||price:seal tooth"), 15000.0, price) < 0.0, "negative item quote stays unvalued");
	check(smmDTPoolUnitValue(smmDTParsePool("m|_x|3||price:spices"), 15000.0, price) < 0.0, "missing item quote key stays unvalued instead of 0 Meat");
	check(smmDTPoolUnitValue(smmDTParsePool("f|_x|5||force"), 0.0, price) < 0.0, "zero Rift benchmark keeps force pools unvalued");
	check(smmDTPoolUnitValue(smmDTParsePool("f|_x|5||force"), -1000.0, price) < 0.0, "negative Rift benchmark keeps force pools unvalued");
	check(smmDTPoolUnitValue(smmDTParsePool("f|_x|100||force/60"), 0.0, price) < 0.0, "zero Rift benchmark keeps force/60 unvalued");
	check(smmDTPoolUnitValue(smmDTParsePool("f|_x|5||force"), 2000000000.0, price) < 0.0, "out-of-bounds Rift benchmark stays unvalued");
}

void testReoptimizedMarginalsAndGuards() {
	SmmRPResource [string] pools;
	pools["carrier.free"] = new SmmRPResource("Free carriers", 2, true, "");
	pools["sword.loot"] = new SmmRPResource("Sword replacements", 1, true, "");

	SmmRPAction [string] actions;
	actions["a.best"] = smmRPNewAction("Joint action", 1, 100);
	actions["a.best"].costs["carrier.free"] = 2;
	actions["a.best"].costs["sword.loot"] = 1;
	actions["b.sword"] = smmRPNewAction("Single carrier with sword", 1, 70);
	actions["b.sword"].costs["carrier.free"] = 1;
	actions["b.sword"].costs["sword.loot"] = 1;
	actions["c.alt"] = smmRPNewAction("Alternative single carrier", 1, 50);
	actions["c.alt"].costs["carrier.free"] = 1;

	SmmRPReservation [int] reservations;
	SmmRPContext context = new SmmRPContext("audit.test", 4500, false, 0, 2000);
	SmmRPMarginal [string] marginals = smmRPMarginals(actions, pools, reservations, context);

	// Baseline picks b.sword (70) + c.alt (50) = 120.
	// Removing 1 carrier.free leaves 1 carrier -> picks b.sword (70) -> loss = 50.
	// Removing 1 sword.loot leaves 0 sword -> picks c.alt (50) -> loss = 70.
	check(marginals["carrier.free"].known && marginals["carrier.free"].economic == 50.0 && marginals["carrier.free"].objective == 50.0,
		"reoptimized marginal delta for carrier.free is 50 Meat");
	check(marginals["sword.loot"].known && marginals["sword.loot"].economic == 70.0 && marginals["sword.loot"].objective == 70.0,
		"reoptimized marginal delta for sword.loot is 70 Meat");

	// Guard passes complete optimal unpruned quote, but forces pruned or non-optimal quotes to unknown.
	SmmRPMarginal okQuote = smmAuditGuardMarginal(marginals["carrier.free"], false, true, true);
	check(okQuote.known && okQuote.economic == 50.0 && okQuote.objective == 50.0, "complete optimal unpruned quote stays known");

	SmmRPMarginal prunedQuote = smmAuditGuardMarginal(marginals["carrier.free"], true, true, true);
	check(!prunedQuote.known && prunedQuote.reason.contains_text("pruned"), "pruned route candidate set forces marginal delta to unknown");

	SmmRPMarginal boundedQuote = smmAuditGuardMarginal(marginals["carrier.free"], false, true, false);
	check(!boundedQuote.known && boundedQuote.reason.contains_text("optimum"), "non-optimal route baseline forces marginal delta to unknown");

	SmmRPMarginal huge;
	huge.known = true; huge.economic = 2000000000.0; huge.objective = 2000000000.0;
	check(!smmAuditGuardMarginal(huge, false, true, true).known, "out-of-bounds marginal delta is rejected");

	// Collection trade-off: removing capacity lowers objective while avoiding an economic loss.
	SmmRPResource [string] collPools;
	collPools["turns.paid"] = new SmmRPResource("Paid turns", 1, true, "");
	SmmRPAction [string] collActions;
	collActions["museum.grind"] = smmRPNewAction("Unbuyable Museum copy", 1, -400);
	collActions["museum.grind"].costs["turns.paid"] = 1;
	collActions["museum.grind"].goal = "dc.test";
	collActions["museum.grind"].missing = 1;
	collActions["museum.grind"].collection_value = 1000;
	SmmRPContext collCtx = new SmmRPContext("audit.test", 4500, true, 500, 2000);
	SmmRPMarginal [string] collMarginals = smmRPMarginals(collActions, collPools, reservations, collCtx);
	check(collMarginals["turns.paid"].known && collMarginals["turns.paid"].economic == -400.0 && collMarginals["turns.paid"].objective == 600.0,
		"economic and collection objective deltas remain separate when collection loss is funded");

	// Incomplete competing action keeps marginal unknown.
	actions["d.unvalued"] = smmRPNewAction("Unmeasured competing use", 1, 0);
	actions["d.unvalued"].valued = false;
	actions["d.unvalued"].costs["carrier.free"] = 1;
	SmmRPMarginal [string] incomplete = smmRPMarginals(actions, pools, reservations, context);
	check(!incomplete["carrier.free"].known, "unvalued competing action keeps pool marginal unknown");

	// Other-owner reservation consuming all units keeps marginal unknown.
	SmmRPReservation [int] held;
	held[0] = new SmmRPReservation("sword.loot", "other.owner", 1);
	SmmRPMarginal [string] heldMarginals = smmRPMarginals(actions, pools, held, context);
	check(!heldMarginals["sword.loot"].known, "fully reserved pool has no unreserved unit to value");
}

SmmAuditCalibrationEntry makeEntry(string source, float modeled, boolean modeledKnown, float observed, boolean observedKnown, int samples, int measuredAt, string evidence) {
	SmmAuditCalibrationEntry entry;
	entry.source = source;
	entry.modeled = modeled;
	entry.modeled_known = modeledKnown;
	entry.observed = observed;
	entry.observed_known = observedKnown;
	entry.samples = samples;
	entry.measured_at = measuredAt;
	entry.evidence = evidence;
	return entry;
}

void testCalibrationComparison() {
	int now = 1765400000;
	check(smmAuditCalibrationFresh(now - 86400, now, 30, "sessions/log.txt"), "recent measurement with evidence is fresh");
	check(!smmAuditCalibrationFresh(now - 31 * 86400, now, 30, "sessions/log.txt"), "stale measurement is rejected");
	check(!smmAuditCalibrationFresh(now + 10, now, 30, "sessions/log.txt"), "future timestamp is rejected");
	check(!smmAuditCalibrationFresh(now - 60, now, 30, ""), "missing evidence is rejected");
	check(!smmAuditCalibrationFresh(0, now, 30, "sessions/log.txt"), "zero timestamp is rejected");

	SmmAuditCalibrationEntry entry = makeEntry("forced.nc.rift", 15000.0, true, 15750.0, true, 6, now - 2 * 86400, "sessions/Tquilla_20261203.txt");
	SmmAuditCalibrationDelta good = smmAuditCalibrate(entry, now, 30, 3);
	check(good.comparable && good.status == "calibrated" && good.delta == 750.0 && good.ratio == 1.05,
		"fresh complete measurement computes exact calibration delta and ratio");

	SmmAuditCalibrationDelta rMissing = smmAuditCalibrate(makeEntry("forced.nc.rift", 15000.0, true, 15750.0, false, 6, now - 2 * 86400, "sessions/Tquilla_20261203.txt"), now, 30, 3);
	check(!rMissing.comparable && rMissing.status == "missing-measurement", "missing observation stays non-comparable");

	SmmAuditCalibrationDelta rUnknown = smmAuditCalibrate(makeEntry("forced.nc.rift", 15000.0, false, 15750.0, true, 6, now - 2 * 86400, "sessions/Tquilla_20261203.txt"), now, 30, 3);
	check(!rUnknown.comparable && rUnknown.status == "unknown-model", "unknown or bounded model stays non-comparable");

	SmmAuditCalibrationDelta rFew = smmAuditCalibrate(makeEntry("forced.nc.rift", 15000.0, true, 15750.0, true, 2, now - 2 * 86400, "sessions/Tquilla_20261203.txt"), now, 30, 3);
	check(!rFew.comparable && rFew.status == "insufficient-samples", "under-sampled observation is rejected");

	SmmAuditCalibrationDelta rStale = smmAuditCalibrate(makeEntry("forced.nc.rift", 15000.0, true, 15750.0, true, 6, now - 40 * 86400, "sessions/Tquilla_20261203.txt"), now, 30, 3);
	check(!rStale.comparable && rStale.status == "stale-or-unverified", "stale observation is rejected");

	SmmAuditCalibrationDelta rHuge = smmAuditCalibrate(makeEntry("forced.nc.rift", 15000.0, true, 2000000000.0, true, 6, now - 2 * 86400, "sessions/Tquilla_20261203.txt"), now, 30, 3);
	check(!rHuge.comparable && rHuge.status == "out-of-bounds", "out-of-bounds observation is rejected");

	SmmAuditCalibrationDelta rBadId = smmAuditCalibrate(makeEntry("bad source", 15000.0, true, 15750.0, true, 6, now - 2 * 86400, "sessions/Tquilla_20261203.txt"), now, 30, 3);
	check(!rBadId.comparable && rBadId.status == "invalid-source", "malformed source identifier is rejected");
}

void main() {
	testPoolValueGuards();
	testReoptimizedMarginalsAndGuards();
	testCalibrationComparison();
	if (failures == 0) print("PASS smmAuditCalibrationTest: " + checks + " checks");
	else print("FAILED smmAuditCalibrationTest: " + failures + " of " + checks + " checks", "red");
}
