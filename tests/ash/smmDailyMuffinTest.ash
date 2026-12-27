// Offline fixture tests for Monorail Breakfast Counter daily muffin automation (#724).
import <smmDailyTasks.ash>

int checks;
int failures;
void check(boolean ok, string why) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL: " + why);
	}
}
void same(string got, string want, string why) {
	check(got == want, why + " (got '" + got + "', want '" + want + "')");
}

// Stand-in game state for smmDMMTestIo
boolean fxBadMoon;
boolean fxCanInteract;
boolean fxInFight;
boolean fxInChoice;
string fxStage; // "", "platform", "counter"
int fxMeat;
int fxSpendBudget;
int [item] fxInv;
int [item] fxStorage;
int [item] fxDisplay;
float [item] fxValue;
int [item] fxMissing;
boolean fxGiveMuffinOnEnter;
boolean fxMafiaClearsOrderOnCollect;
boolean fxPageNotReady;
boolean fxOrderWorks;
boolean fxMafiaUpdatesPrefOnOrder;
int fxVisits;
int fxPulls;
int fxChoicesRun;
int fxDisplayTouches;
string [int] fxLog;

void fxReset(string epoch) {
	smmDTestMode = true;
	smmDTestEpoch = epoch;
	clear(smmDTestProps);
	clear(smmDMMTestNotes);
	smmDTaskProblem = "";
	smmDMMTestIo = "fxMuffinIo";

	fxBadMoon = false;
	fxCanInteract = true;
	fxInFight = false;
	fxInChoice = false;
	fxStage = "";
	fxMeat = 5000;
	fxSpendBudget = 5000;
	clear(fxInv);
	clear(fxStorage);
	clear(fxDisplay);
	clear(fxValue);
	clear(fxMissing);

	fxValue[$item[blueberry muffin]] = 2000.0;
	fxValue[$item[chocolate chip muffin]] = 1800.0;
	fxValue[$item[bran muffin]] = 1500.0;

	fxGiveMuffinOnEnter = true;
	fxMafiaClearsOrderOnCollect = true;
	fxPageNotReady = false;
	fxOrderWorks = true;
	fxMafiaUpdatesPrefOnOrder = true;

	fxVisits = 0;
	fxPulls = 0;
	fxChoicesRun = 0;
	fxDisplayTouches = 0;
	clear(fxLog);

	smmDSet("muffinOnOrder", "none");
	smmDSet("_muffinOrderedToday", "false");
	smmDSet("smm.dcAllowRemoval", "false");
}

string fxMuffinIo(string op, string arg) {
	fxLog[count(fxLog)] = op + ":" + arg;
	switch (op) {
	case "bad_moon": return fxBadMoon.to_string();
	case "can_interact": return fxCanInteract.to_string();
	case "fight": return fxInFight.to_string();
	case "choice": return fxInChoice.to_string();
	case "meat": return fxMeat.to_string();
	case "spend_budget": return fxSpendBudget.to_string();
	case "inv": return fxInv[arg.to_item()].to_string();
	case "storage": return fxStorage[arg.to_item()].to_string();
	case "take_storage": {
		item it = arg.to_item();
		fxPulls += 1;
		if (it != $item[earthenware muffin tin] || fxStorage[it] < 1) return "false";
		fxStorage[it] -= 1;
		fxInv[it] += 1;
		return "true";
	}
	case "visit": {
		fxVisits += 1;
		fxInChoice = true;
		fxStage = "platform";
		return "<html>On a Downtown Train</html>";
	}
	case "choices": {
		if (!fxInChoice) return "";
		if (fxStage == "platform") return "7=Visit the Breakfast Counter|8=Nevermind";
		if (fxStage == "counter") {
			if (fxInv[$item[earthenware muffin tin]] > 0 && smmDGet("_muffinOrderedToday") != "true" && smmDMMOrderCleared(smmDGet("muffinOnOrder")))
				return "1=Back to the Platform!|2=Order a bran muffin|3=Order a blueberry muffin|4=Order a chocolate chip muffin";
			return "1=Back to the Platform!";
		}
		return "";
	}
	case "run_choice": {
		int opt = arg.to_int();
		fxChoicesRun += 1;
		if (fxStage == "platform") {
			if (opt == 7) {
				fxStage = "counter";
				if (fxPageNotReady)
					return "<html>Looks like your order for a blueberry muffin is not yet ready!</html>";
				item pending = smmDMMParseMuffin(smmDGet("muffinOnOrder"));
				if (pending != $item[none] && smmDGet("_muffinOrderedToday") != "true") {
					if (fxGiveMuffinOnEnter) fxInv[pending] += 1;
					if (fxMafiaClearsOrderOnCollect) smmDSet("muffinOnOrder", "none");
				}
				return "<html>Breakfast Counter</html>";
			}
			if (opt == 8) {
				fxStage = "";
				fxInChoice = false;
				return "<html>Downtown Station</html>";
			}
		} else if (fxStage == "counter") {
			if (opt == 1) {
				fxStage = "platform";
				return "<html>On a Downtown Train</html>";
			}
			item ordered = $item[none];
			if (opt == 2) ordered = $item[bran muffin];
			else if (opt == 3) ordered = $item[blueberry muffin];
			else if (opt == 4) ordered = $item[chocolate chip muffin];
			if (ordered != $item[none] && fxOrderWorks && fxInv[$item[earthenware muffin tin]] > 0 && fxMeat >= 100) {
				fxInv[$item[earthenware muffin tin]] -= 1;
				fxMeat -= 100;
				if (fxMafiaUpdatesPrefOnOrder) {
					smmDSet("_muffinOrderedToday", "true");
					smmDSet("muffinOnOrder", ordered.to_string());
				}
				return "<html>You order a " + ordered + " for tomorrow.</html>";
			}
		}
		return "";
	}
	case "leave": {
		fxInChoice = false;
		fxStage = "";
		return "true";
	}
	case "value": return fxValue[arg.to_item()].to_string();
	case "museum_missing": return fxMissing[arg.to_item()].to_string();
	}
	abort("fxMuffinIo: unknown op " + op);
	return "";
}

void testPureHelpers() {
	check(smmDMMParseMuffin("blueberry muffin") == $item[blueberry muffin], "parse blueberry muffin");
	check(smmDMMParseMuffin("  Bran Muffin ") == $item[bran muffin], "parse bran muffin case-insensitively");
	check(smmDMMParseMuffin("chocolate chip muffin") == $item[chocolate chip muffin], "parse chocolate chip muffin");
	check(smmDMMParseMuffin("none") == $item[none], "none is not a muffin");
	check(smmDMMParseMuffin("earthenware muffin tin") == $item[none], "tin is not a collectible muffin");

	check(smmDMMIsTinOnOrder("earthenware muffin tin"), "recognizes tin on order");
	check(!smmDMMIsTinOnOrder("blueberry muffin"), "blueberry muffin is not tin on order");
	check(smmDMMOrderCleared("none") && smmDMMOrderCleared(""), "none and empty count as cleared");
	check(!smmDMMOrderCleared("bran muffin"), "bran muffin is not cleared");

	check(smmDMMNeedsCollectFrom(false, "bran muffin", "", "20261228"), "collects yesterday's muffin");
	check(!smmDMMNeedsCollectFrom(true, "bran muffin", "", "20261228"), "does not collect when already ordered today");
	check(!smmDMMNeedsCollectFrom(false, "earthenware muffin tin", "", "20261228"), "does not treat tin as yesterday's muffin");
	check(!smmDMMNeedsCollectFrom(false, "none", "", "20261228"), "does not collect when none on order");
	check(!smmDMMNeedsCollectFrom(false, "bran muffin", "20261228", "20261228"), "does not double-collect in same epoch");

	check(smmDMMShouldPullTinFrom(0, 1, true, false, "none", 500, 0, 500, false), "pulls tin from storage when inv=0, storage=1");
	check(!smmDMMShouldPullTinFrom(1, 1, true, false, "none", 500, 0, 500, false), "no pull when inv already has tin");
	check(!smmDMMShouldPullTinFrom(0, 0, true, false, "none", 500, 0, 500, false), "no pull when storage is empty");
	check(!smmDMMShouldPullTinFrom(0, 1, false, false, "none", 500, 0, 500, false), "no pull when cannot interact");
	check(!smmDMMShouldPullTinFrom(0, 1, true, true, "blueberry muffin", 500, 0, 500, false), "no pull when already ordered today");
	check(!smmDMMShouldPullTinFrom(0, 1, true, false, "earthenware muffin tin", 500, 0, 500, false), "no pull when tin is on order");
	check(!smmDMMShouldPullTinFrom(0, 1, true, false, "bran muffin", 500, 0, 500, false), "no pull while yesterday's muffin is still uncollected");
	check(!smmDMMShouldPullTinFrom(0, 1, true, false, "none", 50, 0, 500, false), "no pull when Meat < 100");
	check(!smmDMMShouldPullTinFrom(0, 1, true, false, "none", 150, 100, 500, false), "no pull when Meat reserve blocks order");
	check(!smmDMMShouldPullTinFrom(0, 1, true, false, "none", 500, 0, 99, false), "no pull when daily spending allowance < 100");
	check(!smmDMMShouldPullTinFrom(0, 1, true, false, "none", 500, 0, 500, true), "no pull under buy fence");

	float [item] vals;
	int [item] miss;
	vals[$item[blueberry muffin]] = 2000.0;
	vals[$item[chocolate chip muffin]] = 2500.0;
	vals[$item[bran muffin]] = 1800.0;
	check(smmDMMChooseMuffinFrom("auto", vals, miss) == $item[chocolate chip muffin], "auto picks highest value muffin");
	check(smmDMMChooseMuffinFrom("bran muffin", vals, miss) == $item[bran muffin], "explicit override picks requested muffin");
	check(smmDMMChooseMuffinFrom("off", vals, miss) == $item[none], "off returns none");

	clear(vals);
	miss[$item[bran muffin]] = 5;
	check(smmDMMChooseMuffinFrom("auto", vals, miss) == $item[bran muffin], "museum gap breaks ties when prices equal/unknown");
	clear(miss);
	check(smmDMMChooseMuffinFrom("auto", vals, miss) == $item[blueberry muffin], "default aftercore tie-break picks blueberry muffin");

	check(smmDMMOrderWorthItFrom(200.0, 0), "200 Meat muffin clears 100 Meat cost");
	check(!smmDMMOrderWorthItFrom(50.0, 0), "50 Meat muffin with no Museum need is skipped");
	check(smmDMMOrderWorthItFrom(50.0, 3), "Museum need still justifies 100 Meat order");
	check(smmDMMOrderWorthItFrom(0.0, 0), "unknown price still orders in aftercore");

	// Mixed eligibility: 90 Meat without Museum deficit is ineligible, so auto picks 50 Meat Museum muffin.
	clear(vals);
	clear(miss);
	vals[$item[blueberry muffin]] = 90.0;
	vals[$item[chocolate chip muffin]] = 80.0;
	vals[$item[bran muffin]] = 50.0;
	miss[$item[bran muffin]] = 3;
	check(smmDMMChooseMuffinFrom("auto", vals, miss) == $item[bran muffin], "auto filters ineligible sub-100 Meat muffins before picking eligible Museum muffin");
	check(smmDMMChooseMuffinFrom("blueberry muffin", vals, miss) == $item[blueberry muffin], "explicit override still returns requested muffin for worth-it gate");
	clear(miss);
	check(smmDMMChooseMuffinFrom("auto", vals, miss) == $item[none], "auto returns none when all priced muffins are below 100 Meat with no Museum need");
}

void testPullFromStorageWithoutTouchingDC() {
	fxReset("20261228");
	// Tquilla's exact state: 0 in inventory, 1 in storage, 3 in Display Case.
	fxInv[$item[earthenware muffin tin]] = 0;
	fxStorage[$item[earthenware muffin tin]] = 1;
	fxDisplay[$item[earthenware muffin tin]] = 3;
	fxValue[$item[bran muffin]] = 3200.0;

	same(smmDMMReady(), "", "ready when storage has a tin");
	SmmDMMResult r = smmDMMExecute("monorail.muffin", true);
	check(r.pulledTin, "pulled 1 tin from Hagnk's storage");
	check(r.ordered && r.orderedItem == $item[bran muffin], "ordered highest-value bran muffin");
	check(fxPulls == 1 && fxStorage[$item[earthenware muffin tin]] == 0, "exactly 1 storage pull");
	check(fxDisplay[$item[earthenware muffin tin]] == 3, "Display Case copies untouched");
	check(fxInv[$item[earthenware muffin tin]] == 0, "tin consumed by order");
	check(fxMeat == 4900, "spent 100 Meat");
	same(smmDGet(kSmmSpendSpentKey), "100", "confirmed order books 100 Meat to _smm.spend.spent");
	same(smmDGet(kSmmSpendLogAdjustmentKey), "-100", "confirmed choice order offsets _smm.spend.logAdjustment by -100");
	check(smmSpendLoggedSpentFrom(smmDGet(kSmmSpendSpentKey).to_int(), smmDGet(kSmmSpendLogAdjustmentKey).to_int()) == 0, "choice purchase does not offset unrelated session-log buys");
	same(smmDGet("_muffinOrderedToday"), "true", "_muffinOrderedToday set to true");
	same(smmDGet("muffinOnOrder"), "bran muffin", "muffinOnOrder set to bran muffin");
	check(!fxInChoice, "exited Breakfast Counter choice cleanly");
	check(smmDMMDone(), "monorail.muffin reports done");
	check(smmDMMOrderReady() != "", "monorail.muffin.order skips when already ordered");

	// Rerun idempotence: zero visits, zero pulls, zero Meat spent.
	int prevVisits = fxVisits;
	int prevPulls = fxPulls;
	int prevMeat = fxMeat;
	SmmDMMResult r2 = smmDMMExecute("monorail.muffin", true);
	check(r2.alreadyOrdered && !r2.ordered && !r2.collected && !r2.pulledTin, "rerun reports already ordered");
	check(fxVisits == prevVisits && fxPulls == prevPulls && fxMeat == prevMeat, "rerun performs zero visits/pulls/spend");
}

void testDisplayCaseOnlyNeverTouched() {
	fxReset("20261228");
	fxInv[$item[earthenware muffin tin]] = 0;
	fxStorage[$item[earthenware muffin tin]] = 0;
	fxDisplay[$item[earthenware muffin tin]] = 3;

	check(smmDMMReady().contains_text("Display Case"), "ready refuses when tin is only in Display Case");
	SmmDMMResult r = smmDMMExecute("monorail.muffin", true);
	check(!r.pulledTin && !r.ordered && !r.collected, "does not pull or order from Display Case");
	check(fxVisits == 0 && fxPulls == 0 && fxDisplay[$item[earthenware muffin tin]] == 3, "zero visits and Display Case untouched");
}

void testCollectThenOrderAfterDiet() {
	fxReset("20261229");
	// Day 2: yesterday's blueberry muffin is ready; single working tin is inside the muffin.
	smmDSet("muffinOnOrder", "blueberry muffin");
	smmDSet("_muffinOrderedToday", "false");
	fxInv[$item[earthenware muffin tin]] = 0;
	fxStorage[$item[earthenware muffin tin]] = 0;
	fxDisplay[$item[earthenware muffin tin]] = 3;

	same(smmDMMReady(), "", "monorail.muffin ready to collect yesterday's muffin");
	SmmDMMResult r1 = smmDMMExecute("monorail.muffin", true);
	check(r1.collected && r1.collectedItem == $item[blueberry muffin], "collected yesterday's blueberry muffin");
	check(!r1.ordered && !r1.pulledTin, "did not order yet without tin");
	check(fxInv[$item[blueberry muffin]] == 1, "blueberry muffin received in inventory");
	same(smmDGet("muffinOnOrder"), "none", "muffinOnOrder cleared");
	check(!fxInChoice, "exited choice cleanly after collect");
	check(smmDMMDone(), "monorail.muffin marks done after collecting when waiting for diet to return tin");

	// Before diet eats the muffin, monorail.muffin.order skips cleanly.
	check(smmDMMOrderReady() != "", "monorail.muffin.order waits until tin is in inventory");

	// Simulate diet eating the blueberry muffin and returning the earthenware muffin tin.
	fxInv[$item[blueberry muffin]] -= 1;
	fxInv[$item[earthenware muffin tin]] += 1;
	same(smmDMMOrderReady(), "", "monorail.muffin.order ready once tin is returned");
	SmmDMMResult r2 = smmDMMExecute("monorail.muffin.order", false);
	check(r2.ordered && r2.orderedItem == $item[blueberry muffin], "ordered today's blueberry muffin after diet");
	check(!r2.collected, "order pass does not double-collect");
	check(fxInv[$item[earthenware muffin tin]] == 0 && fxMeat == 4900, "tin and 100 Meat consumed");
	check(!fxInChoice && smmDMMOrderDone(), "exited choice and marked done");
}

void testStalePrefAndUnverifiedCollectSafety() {
	// Case A: Mafia fails to clear muffinOnOrder even though inventory increased.
	fxReset("20261230");
	smmDSet("muffinOnOrder", "chocolate chip muffin");
	fxMafiaClearsOrderOnCollect = false;
	SmmDMMResult r1 = smmDMMExecute("monorail.muffin", true);
	check(r1.collected && fxInv[$item[chocolate chip muffin]] == 1, "verified receipt via inventory delta");
	same(smmDGet("muffinOnOrder"), "none", "cleared stale muffinOnOrder after verified receipt");

	// Case B: Neither inventory increased nor muffinOnOrder cleared -> refuse to claim, pull, or order.
	fxReset("20261231");
	smmDSet("muffinOnOrder", "bran muffin");
	fxStorage[$item[earthenware muffin tin]] = 1;
	fxGiveMuffinOnEnter = false;
	fxMafiaClearsOrderOnCollect = false;
	SmmDMMResult r2 = smmDMMExecute("monorail.muffin", true);
	check(!r2.collected && !r2.ordered && !r2.pulledTin, "unverified receipt does not claim, pull, or order on top");
	check(fxPulls == 0 && fxStorage[$item[earthenware muffin tin]] == 1, "unverified collection performs zero storage pulls");
	check(!fxInChoice, "exited choice cleanly on unverified receipt");

	// Case C: Counter says 'not yet ready' with tin in storage -> zero pulls, epoch-scoped deferral, idempotent rerun.
	fxReset("20270101");
	smmDSet("muffinOnOrder", "blueberry muffin");
	fxStorage[$item[earthenware muffin tin]] = 1;
	fxPageNotReady = true;
	SmmDMMResult r3 = smmDMMExecute("monorail.muffin", true);
	check(r3.alreadyOrdered && !r3.collected && !r3.ordered && !r3.pulledTin, "not-yet-ready response stops without pulling or ordering");
	check(fxPulls == 0 && fxStorage[$item[earthenware muffin tin]] == 1, "not-yet-ready performs zero storage pulls");
	same(smmDGet(kSmmDMMNotReadyKey), "20270101", "records epoch-scoped not-yet-ready deferral");
	check(smmDMMDone() && smmDMMOrderDone(), "not-yet-ready marks both tasks handled for the epoch");
	check(smmDMMReady() != "" && smmDMMOrderReady() != "", "not-yet-ready keeps both readiness hooks deferred");
	check(!fxInChoice, "exited choice cleanly on not-yet-ready");
	int visitsAfterNotReady = fxVisits;
	SmmDMMResult r3Rerun = smmDMMExecute("monorail.muffin", true);
	check(r3Rerun.alreadyOrdered && fxVisits == visitsAfterNotReady && fxPulls == 0, "rerun after not-yet-ready performs zero visits and zero pulls");

	// Next epoch clears the deferral automatically.
	smmDTestEpoch = "20270102";
	fxPageNotReady = false;
	same(smmDMMReady(), "", "new epoch is no longer deferred by yesterday's not-yet-ready");
	SmmDMMResult r4 = smmDMMExecute("monorail.muffin", true);
	check(r4.collected && r4.pulledTin && r4.ordered, "after verified collection, deferred storage pull runs and places today's order");
	check(fxPulls == 1 && fxInv[$item[blueberry muffin]] == 1, "verified collection + deferred pull + order succeeded");
	same(smmDGet(kSmmSpendSpentKey), "100", "deferred pull + order books 100 Meat");
}

void testMeatAndWrongStateSafety() {
	// Insufficient Meat (< 100)
	fxReset("20261228");
	fxStorage[$item[earthenware muffin tin]] = 1;
	fxMeat = 99;
	check(smmDMMReady().contains_text("insufficient Meat"), "ready blocks when Meat < 100");
	SmmDMMResult r1 = smmDMMExecute("monorail.muffin", true);
	check(!r1.pulledTin && !r1.ordered && fxVisits == 0 && fxPulls == 0, "insufficient Meat performs zero pulls/visits");

	// Meat reserve blocks 100 Meat order
	fxReset("20261228");
	fxInv[$item[earthenware muffin tin]] = 1;
	fxMeat = 150;
	smmDSet("smm.daily.meatReserve", "100");
	check(smmDMMReady().contains_text("insufficient Meat"), "ready respects meatReserve");
	SmmDMMResult r2 = smmDMMExecute("monorail.muffin", true);
	check(!r2.ordered && fxVisits == 0, "meatReserve prevents order and visit");

	// Collection with a spare tin when Meat reserve blocks ordering marks breakfast task done.
	fxReset("20261228");
	smmDSet("muffinOnOrder", "bran muffin");
	fxInv[$item[earthenware muffin tin]] = 1;
	fxMeat = 150;
	smmDSet("smm.daily.meatReserve", "100");
	same(smmDMMReady(), "", "ready allows collecting yesterday's muffin even when reserve blocks ordering");
	SmmDMMResult r2b = smmDMMExecute("monorail.muffin", true);
	check(r2b.collected && !r2b.ordered && fxInv[$item[bran muffin]] == 1, "collects muffin without ordering under Meat reserve");
	check(smmDMMDone(), "breakfast task marks done after verified collection when ordering is blocked by Meat reserve");
	check(smmDMMOrderReady().contains_text("insufficient Meat"), "follow-up order task stays gated until Meat is available");

	// muffinOnOrder == earthenware muffin tin -> wrong-state skip
	fxReset("20261228");
	smmDSet("muffinOnOrder", "earthenware muffin tin");
	fxInv[$item[earthenware muffin tin]] = 1;
	check(smmDMMReady().contains_text("earthenware muffin tin"), "ready skips when muffinOnOrder is tin");
	SmmDMMResult r3 = smmDMMExecute("monorail.muffin", true);
	check(!r3.collected && !r3.ordered && fxVisits == 0, "tin-on-order skips with zero visits");

	// Bad Moon
	fxReset("20261228");
	fxBadMoon = true;
	fxInv[$item[earthenware muffin tin]] = 1;
	check(smmDMMReady().contains_text("Bad Moon"), "ready skips in Bad Moon");
	SmmDMMResult r4 = smmDMMExecute("monorail.muffin", true);
	check(!r4.ordered && fxVisits == 0, "Bad Moon skips with zero visits");

	// Active fight or choice
	fxReset("20261228");
	fxInFight = true;
	fxInv[$item[earthenware muffin tin]] = 1;
	SmmDMMResult r5 = smmDMMExecute("monorail.muffin", true);
	check(r5.problem.contains_text("combat") && fxVisits == 0, "active combat blocks visit");

	fxReset("20261228");
	fxInChoice = true;
	fxInv[$item[earthenware muffin tin]] = 1;
	SmmDMMResult r6 = smmDMMExecute("monorail.muffin", true);
	check(r6.problem.contains_text("choice") && fxVisits == 0, "open choice blocks visit");

	// Valuation rejects every candidate: zero storage pulls, zero visits, cleanly done/skipped.
	fxReset("20261228");
	fxStorage[$item[earthenware muffin tin]] = 1;
	fxValue[$item[blueberry muffin]] = 90.0;
	fxValue[$item[chocolate chip muffin]] = 80.0;
	fxValue[$item[bran muffin]] = 50.0;
	SmmDMMResult r7 = smmDMMExecute("monorail.muffin", true);
	check(!r7.pulledTin && !r7.ordered && fxPulls == 0 && fxVisits == 0, "rejected valuation performs zero storage pulls and zero visits");
	check(smmDMMDone() && smmDMMOrderDone(), "rejected order marks both muffin tasks cleanly done for the epoch");
	check(smmDMMReady() != "" && smmDMMOrderReady() != "", "rejected order marks both readiness hooks skipped");

	// Collect yesterday's muffin with a spare tin while valuation rejects ordering: collects and marks done.
	fxReset("20261229");
	smmDSet("muffinOnOrder", "blueberry muffin");
	fxInv[$item[earthenware muffin tin]] = 1;
	fxValue[$item[blueberry muffin]] = 90.0;
	fxValue[$item[chocolate chip muffin]] = 80.0;
	fxValue[$item[bran muffin]] = 50.0;
	SmmDMMResult r8 = smmDMMExecute("monorail.muffin", true);
	check(r8.collected && !r8.ordered && fxInv[$item[blueberry muffin]] == 1, "collects yesterday's muffin even when ordering is economically rejected");
	check(smmDMMDone() && smmDMMOrderDone(), "marks both tasks done after verified collection and rejected order");

	// Buy-fence readiness consistency: blocks ordering when no collect is needed, still allows collection.
	fxReset("20261230");
	fxInv[$item[earthenware muffin tin]] = 1;
	smmDSet(kSmmDBuyFenceKey, "active");
	check(smmDMMReady().contains_text("no-buy fence") && smmDMMOrderReady().contains_text("no-buy fence"), "buy fence blocks readiness when nothing to collect");
	smmDSet("muffinOnOrder", "bran muffin");
	same(smmDMMReady(), "", "buy fence still allows collecting yesterday's muffin");
	SmmDMMResult r9 = smmDMMExecute("monorail.muffin", true);
	check(r9.collected && !r9.ordered && smmDMMDone(), "collects under buy fence without ordering and marks done");

	// Shared spending allowance (smmSpendBudget) blocks ordering without blocking free collection.
	fxReset("20261231");
	fxStorage[$item[earthenware muffin tin]] = 1;
	fxSpendBudget = 50;
	check(smmDMMReady().contains_text("spending allowance") && smmDMMOrderReady().contains_text("spending allowance"), "readiness hooks respect shared spending allowance");
	SmmDMMResult r10 = smmDMMExecute("monorail.muffin", true);
	check(!r10.pulledTin && !r10.ordered && fxPulls == 0 && fxVisits == 0, "low spending allowance performs zero pulls and zero visits");
	same(smmDGet(kSmmSpendSpentKey), "", "refused order books zero spend");

	smmDSet("muffinOnOrder", "chocolate chip muffin");
	same(smmDMMReady(), "", "low spending allowance still allows free collection of yesterday's muffin");
	SmmDMMResult r11 = smmDMMExecute("monorail.muffin", true);
	check(r11.collected && !r11.pulledTin && !r11.ordered, "collects yesterday's muffin without pulling or ordering when allowance < 100");
	check(fxPulls == 0 && fxInv[$item[chocolate chip muffin]] == 1, "free collection succeeds with zero storage pulls");
	same(smmDGet(kSmmSpendSpentKey), "", "free collection books zero spend");
	check(smmDMMDone(), "breakfast task completes cleanly after free collection when allowance blocks ordering");
}

void testRegistryWiring() {
	check(smmDTaskIndex contains "monorail.muffin", "monorail.muffin is registered");
	check(smmDTaskIndex contains "monorail.muffin.order", "monorail.muffin.order is registered");
	SmmDTask early = smmDTasks[smmDTaskIndex["monorail.muffin"]];
	SmmDTask late = smmDTasks[smmDTaskIndex["monorail.muffin.order"]];
	check(early.phase == 1 && smmDTaskIndex["monorail.muffin"] < smmDTaskIndex["diet"], "monorail.muffin runs in breakfast before diet");
	check(late.phase == 2 && smmDTaskIndex["monorail.muffin.order"] > smmDTaskIndex["diet"], "monorail.muffin.order runs in free phase after diet");
	check(!early.spends_turns && !late.spends_turns, "monorail muffin tasks spend 0 turns");
}

void main() {
	testPureHelpers();
	testPullFromStorageWithoutTouchingDC();
	testDisplayCaseOnlyNeverTouched();
	testCollectThenOrderAfterDiet();
	testStalePrefAndUnverifiedCollectSafety();
	testMeatAndWrongStateSafety();
	testRegistryWiring();

	smmDTestMode = false;
	smmDMMTestIo = "";
	if (failures > 0) abort("FAILED smmDailyMuffinTest: " + failures + " of " + checks + " failed");
	print("PASS smmDailyMuffinTest: " + checks + " checks");
}
