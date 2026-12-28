// smmDaily: Monorail Breakfast Counter daily muffin automation (#724).
//
// Collects yesterday's ordered muffin (when muffinOnOrder is a muffin and
// _muffinOrderedToday is false), pulls 1 earthenware muffin tin from Hagnk's
// storage when inventory lacks one (never touching Display Case copies,
// obeying smm.dcAllowRemoval = false), and orders today's best muffin for
// 100 Meat / 0 turns (respecting Museum value, smmSpendBudget() shared daily
// allowance, Meat reserves, and buy fence; confirmed 100 Meat orders are
// booked on the shared spend ledger).
//
// All game interactions go through smmDMMIo(), which offline tests replace
// with a stand-in.

import <smmDailyGate.ash>

boolean smmDMMSettings =
	smmDDeclare("muffin", "auto", "Monorail Breakfast Counter muffin choice: auto (best Museum/market value), blueberry muffin, bran muffin, chocolate chip muffin, or off");

string kSmmDMMUrl = "place.php?whichplace=monorail&action=monorail_downtown";
int kSmmDMMOrderCost = 100;
item kSmmDMMTin = $item[earthenware muffin tin];
string kSmmDMMCollectedKey = "_smm.daily.muffinCollected";
string kSmmDMMSkippedKey = "_smm.daily.muffinSkipped";
string kSmmDMMNotReadyKey = "_smm.daily.muffinNotReady";

// Priority tie-break order in aftercore: +60% Meat Drop, +30% Meat / +20% Item, +40% Item Drop.
item [int] kSmmDMMMuffins = {
	0: $item[blueberry muffin],
	1: $item[chocolate chip muffin],
	2: $item[bran muffin],
};

// ---------------------------------------------------------------------------
// Pure decision and parsing helpers (tested offline)

string smmDMMNormalize(string raw) {
	return replace_all(create_matcher("^\\s+|\\s+$", raw), "").to_lower_case();
}

item smmDMMParseMuffin(string raw) {
	string s = smmDMMNormalize(raw);
	if (s == "blueberry muffin" || s == "blueberry") return $item[blueberry muffin];
	if (s == "bran muffin" || s == "bran") return $item[bran muffin];
	if (s == "chocolate chip muffin" || s == "chocolate chip") return $item[chocolate chip muffin];
	return $item[none];
}

boolean smmDMMIsTinOnOrder(string onOrder) {
	return smmDMMNormalize(onOrder) == "earthenware muffin tin";
}

boolean smmDMMOrderCleared(string onOrder) {
	string s = smmDMMNormalize(onOrder);
	return s == "" || s == "none";
}

boolean smmDMMIsCollectibleMuffin(string onOrder) {
	return smmDMMParseMuffin(onOrder) != $item[none];
}

boolean smmDMMNeedsCollectFrom(boolean orderedToday, string onOrder, string collectedEpoch, string currentEpoch) {
	return !orderedToday && smmDMMIsCollectibleMuffin(onOrder) && collectedEpoch != currentEpoch;
}

boolean smmDMMAffordsOrderFrom(int myMeat, int meatReserve) {
	int reserve = max(0, meatReserve);
	return myMeat >= kSmmDMMOrderCost && (myMeat - kSmmDMMOrderCost) >= reserve;
}

boolean smmDMMBudgetAllowsOrderFrom(int spendBudget) {
	return spendBudget >= kSmmDMMOrderCost;
}

// Pull 1 earthenware muffin tin from Hagnk's storage only when inventory has
// none and storage has at least one in aftercore, and ordering is affordable
// within both Meat reserves and the shared daily spending allowance. Never
// touches Display Case copies (obeying smm.dcAllowRemoval = false).
boolean smmDMMShouldPullTinFrom(
		int invTin,
		int storageTin,
		boolean canInteract,
		boolean orderedToday,
		string onOrder,
		int myMeat,
		int meatReserve,
		int spendBudget,
		boolean buyFenced) {
	if (orderedToday || smmDMMIsTinOnOrder(onOrder) || !smmDMMOrderCleared(onOrder) || buyFenced) return false;
	if (invTin > 0 || storageTin < 1 || !canInteract) return false;
	return smmDMMAffordsOrderFrom(myMeat, meatReserve) && smmDMMBudgetAllowsOrderFrom(spendBudget);
}

string smmDMMOrderBlockFrom(
		boolean orderedToday,
		string onOrder,
		int invTin,
		int myMeat,
		int meatReserve,
		int spendBudget,
		boolean buyFenced,
		boolean inBadMoon,
		boolean inFight,
		boolean inChoice,
		string setting) {
	if (smmDMMNormalize(setting) == "off") return "smm.daily.muffin is off";
	if (inBadMoon) return "no Breakfast Counter in Bad Moon";
	if (inFight) return "cannot visit Breakfast Counter during combat";
	if (inChoice) return "cannot visit Breakfast Counter during an open choice";
	if (orderedToday) return "today's muffin is already ordered";
	if (smmDMMIsTinOnOrder(onOrder)) return "muffinOnOrder is earthenware muffin tin (tin waiting at counter)";
	if (!smmDMMOrderCleared(onOrder)) return "an uncollected muffin is still on order (" + onOrder + ")";
	if (invTin < 1) return "no earthenware muffin tin in inventory (Display Case copies are never touched)";
	if (buyFenced) return "no-buy fence is active";
	if (myMeat < kSmmDMMOrderCost) return "insufficient Meat (" + myMeat + " < " + kSmmDMMOrderCost + ")";
	if (!smmDMMAffordsOrderFrom(myMeat, meatReserve)) return "Meat reserve (" + max(0, meatReserve) + ") leaves too little Meat for 100 Meat muffin order";
	if (!smmDMMBudgetAllowsOrderFrom(spendBudget)) return "insufficient daily spending allowance (" + spendBudget + " < " + kSmmDMMOrderCost + ")";
	return "";
}

boolean smmDMMOrderWorthItFrom(float value, int museumMissing) {
	if (museumMissing > 0) return true;
	if (value <= 0.0) return true; // unknown market quote: 1-fullness awesome food + 25t buff exceeds 100 Meat
	return value >= kSmmDMMOrderCost;
}

item smmDMMChooseMuffinFrom(string setting, float [item] values, int [item] museumMissing) {
	string s = smmDMMNormalize(setting);
	if (s == "off") return $item[none];
	if (s != "" && s != "auto") {
		item explicit = smmDMMParseMuffin(s);
		if (explicit != $item[none]) return explicit;
	}
	item best = $item[none];
	float bestVal = -1.0;
	int bestMiss = -1;
	foreach i, candidate in kSmmDMMMuffins {
		float v = (values contains candidate) ? max(0.0, values[candidate]) : 0.0;
		int miss = (museumMissing contains candidate) ? max(0, museumMissing[candidate]) : 0;
		if (!smmDMMOrderWorthItFrom(v, miss)) continue;
		boolean better = false;
		if (best == $item[none]) better = true;
		else if (v > bestVal + 0.0001) better = true;
		else if (v >= bestVal - 0.0001 && miss > bestMiss) better = true;
		if (better) {
			best = candidate;
			bestVal = v;
			bestMiss = miss;
		}
	}
	return best;
}

int smmDMMFindChoiceOption(string [int] options, string needle) {
	string target = needle.to_lower_case();
	foreach opt, text in options {
		if (text.to_lower_case().contains_text(target)) return opt;
	}
	return 0;
}

boolean smmDMMPageNotReady(string page) {
	return page.to_lower_case().contains_text("not yet ready");
}

string [int] smmDMMParseChoiceMap(string encoded) {
	string [int] out;
	if (encoded == "") return out;
	foreach i, part in split_string(encoded, "\\|") {
		int eq = part.index_of("=");
		if (eq <= 0) continue;
		string key = part.substring(0, eq);
		if (!is_integer(key)) continue;
		out[key.to_int()] = part.substring(eq + 1);
	}
	return out;
}

// ---------------------------------------------------------------------------
// Game IO seam (replaced by a stand-in in offline tests)

string smmDMMTestIo;
string [int] smmDMMTestNotes;

float smmDMMLiveValue(item it) {
	if (it == $item[none]) return 0.0;
	float sale = smmItemLiquidValue(it);
	if (sale <= 0.0) {
		float avg = smmSpendAveragePrice(it);
		if (avg > 0.0) sale = avg;
		else if (it.tradeable && mall_price(it) > 0) sale = mall_price(it);
	}
	float replacement = it.tradeable ? smmItemValue(it) : 0.0;
	if (replacement <= 0.0) replacement = sale;
	return smmMuseumMoney(it, 1, sale, replacement);
}

int smmDMMLiveMuseumMissing(item it) {
	if (it == $item[none] || !smmMuseumEnabled() || !is_displayable(it)) return 0;
	return smmMuseumMissing(it, smmMuseumGoal(it));
}

string smmDMMIo(string op, string arg) {
	if (smmDTestMode) {
		if (smmDMMTestIo == "") abort("smmDMMIo: test called '" + op + "' with no stand-in");
		return call string smmDMMTestIo(op, arg);
	}
	switch (op) {
	case "bad_moon": return in_bad_moon().to_string();
	case "can_interact": return can_interact().to_string();
	case "fight": return (current_round() > 0).to_string();
	case "choice": return handling_choice().to_string();
	case "meat": return my_meat().to_string();
	case "spend_budget": return smmSpendBudget().to_string();
	case "inv": {
		item it = arg.to_item();
		return (it == $item[none] ? 0 : item_amount(it)).to_string();
	}
	case "storage": {
		item it = arg.to_item();
		return (it == $item[none] ? 0 : storage_amount(it)).to_string();
	}
	case "take_storage": {
		item it = arg.to_item();
		if (it != kSmmDMMTin) return "false";
		return take_storage(1, it).to_string();
	}
	case "visit": {
		if (arg != kSmmDMMUrl) abort("smmDMMIo: unexpected URL " + arg);
		return visit_url(kSmmDMMUrl);
	}
	case "run_choice": return run_choice(arg.to_int());
	case "leave": return smmDLeaveKnownChoice("monorail.muffin").to_string();
	case "value": return smmDMMLiveValue(arg.to_item()).to_string();
	case "museum_missing": return smmDMMLiveMuseumMissing(arg.to_item()).to_string();
	}
	abort("smmDMMIo: unknown operation " + op);
	return "";
}

string [int] smmDMMChoiceOptions() {
	if (smmDTestMode) return smmDMMParseChoiceMap(smmDMMIo("choices", ""));
	return available_choice_options();
}

void smmDMMNote(string taskId, string text) {
	if (smmDTestMode) {
		smmDMMTestNotes[count(smmDMMTestNotes)] = taskId + ": " + text;
		return;
	}
	smmDLog(taskId, "NOTE", text);
}

// Book a confirmed choice-adventure muffin purchase on the shared spend ledger.
// Choice purchases do not emit session-log `buy ...` lines, so _smm.spend.spent
// increases by cost while _smm.spend.logAdjustment decreases by cost so
// smmSpendLoggedSpentFrom() does not offset unrelated session-log buys.
void smmDMMBookOrderCost(int cost) {
	if (cost <= 0) return;
	if (!smmDTestMode) { smmSpendBookShared(cost,-cost); return; }
	smmDSet(kSmmSpendSpentKey, (smmDGet(kSmmSpendSpentKey).to_int() + cost).to_string());
	smmDSet(kSmmSpendLogAdjustmentKey, (smmDGet(kSmmSpendLogAdjustmentKey).to_int() - cost).to_string());
}

void smmDMMExitChoice() {
	for (int step = 0; step < 3; step += 1) {
		if (smmDMMIo("choice", "") != "true") return;
		string [int] opts = smmDMMChoiceOptions();
		int back = smmDMMFindChoiceOption(opts, "back to the platform");
		if (back > 0) {
			smmDMMIo("run_choice", back.to_string());
			continue;
		}
		int leave = smmDMMFindChoiceOption(opts, "nevermind");
		if (leave > 0) {
			smmDMMIo("run_choice", leave.to_string());
			continue;
		}
		break;
	}
	if (smmDMMIo("choice", "") == "true") smmDMMIo("leave", "");
}

// ---------------------------------------------------------------------------
// Execution

record SmmDMMResult {
	boolean pulledTin;
	boolean collected;
	item collectedItem;
	boolean ordered;
	item orderedItem;
	boolean alreadyOrdered;
	string note;
	string problem;
};

int smmDMMMeatReserve() {
	return max(smmDSettingInt("meatReserve"), smmSpendMeatReserve());
}

// Evaluate which muffin to order today, or $item[none] if none clears 100 Meat.
item smmDMMSelectEligibleMuffin(string taskId, string setting, string epoch) {
	float [item] values;
	int [item] missing;
	foreach i, candidate in kSmmDMMMuffins {
		values[candidate] = smmDMMIo("value", candidate.to_string()).to_float();
		missing[candidate] = smmDMMIo("museum_missing", candidate.to_string()).to_int();
	}
	item chosen = smmDMMChooseMuffinFrom(setting, values, missing);
	if (chosen == $item[none] || !smmDMMOrderWorthItFrom(values[chosen], missing[chosen])) {
		smmDSet(kSmmDMMSkippedKey, epoch);
		smmDMMNote(taskId, "best muffin (" + chosen + ") does not clear 100 Meat order cost; skipping order today");
		return $item[none];
	}
	return chosen;
}

// Place an order while already at the Breakfast Counter choice.
boolean smmDMMPlaceOrderAtCounter(string taskId, item chosen, int meatReserve, SmmDMMResult res) {
	boolean stillOrdered = smmDGet("_muffinOrderedToday") == "true";
	string currentOrder = smmDGet("muffinOnOrder");
	int currentTin = smmDMMIo("inv", kSmmDMMTin.to_string()).to_int();
	int currentMeat = smmDMMIo("meat", "").to_int();
	int currentBudget = smmDMMIo("spend_budget", "").to_int();
	boolean buyFenced = smmDGet(kSmmDBuyFenceKey) != "";
	if (stillOrdered || !smmDMMOrderCleared(currentOrder) || currentTin < 1 || buyFenced
			|| !smmDMMAffordsOrderFrom(currentMeat, meatReserve)
			|| !smmDMMBudgetAllowsOrderFrom(currentBudget)
			|| smmDMMIo("choice", "") != "true") {
		return false;
	}
	int orderOpt = smmDMMFindChoiceOption(smmDMMChoiceOptions(), "order a " + chosen.to_string().to_lower_case());
	if (orderOpt <= 0) {
		res.note = "Breakfast Counter did not offer option to order " + chosen;
		smmDMMNote(taskId, res.note);
		return false;
	}
	smmDMMIo("run_choice", orderOpt.to_string());
	int tinAfter = smmDMMIo("inv", kSmmDMMTin.to_string()).to_int();
	boolean confirmed = smmDGet("_muffinOrderedToday") == "true"
		|| tinAfter < currentTin
		|| smmDMMNormalize(smmDGet("muffinOnOrder")) == chosen.to_string().to_lower_case();
	if (confirmed) {
		res.ordered = true;
		res.orderedItem = chosen;
		if (smmDGet("_muffinOrderedToday") != "true") smmDSet("_muffinOrderedToday", "true");
		if (smmDMMOrderCleared(smmDGet("muffinOnOrder"))) smmDSet("muffinOnOrder", chosen.to_string());
		smmDMMBookOrderCost(kSmmDMMOrderCost);
		smmDMMNote(taskId, "ordered " + chosen + " for 100 Meat");
		return true;
	}
	res.note = "Breakfast Counter did not confirm order of " + chosen;
	smmDMMNote(taskId, res.note);
	return false;
}

SmmDMMResult smmDMMExecute(string taskId, boolean allowCollect) {
	SmmDMMResult res;
	string setting = smmDSetting("muffin");
	if (smmDMMNormalize(setting) == "off") {
		res.note = "smm.daily.muffin is off";
		smmDMMNote(taskId, res.note);
		return res;
	}
	if (smmDMMIo("bad_moon", "") == "true") {
		res.note = "no Breakfast Counter in Bad Moon";
		smmDMMNote(taskId, res.note);
		return res;
	}
	if (smmDMMIo("fight", "") == "true") {
		res.problem = "cannot visit Breakfast Counter during combat";
		smmDTaskProblem = res.problem;
		smmDMMNote(taskId, res.problem);
		return res;
	}
	if (smmDMMIo("choice", "") == "true") {
		res.problem = "cannot visit Breakfast Counter during an open choice";
		smmDTaskProblem = res.problem;
		smmDMMNote(taskId, res.problem);
		return res;
	}

	boolean orderedToday = smmDGet("_muffinOrderedToday") == "true";
	string onOrder = smmDGet("muffinOnOrder");
	string epoch = smmDEpoch();
	string collectedEpoch = smmDGet(kSmmDMMCollectedKey);

	if (orderedToday) {
		res.alreadyOrdered = true;
		res.note = "today's muffin is already ordered (" + onOrder + ")";
		smmDMMNote(taskId, res.note);
		return res;
	}
	if (smmDGet(kSmmDMMNotReadyKey) == epoch) {
		res.alreadyOrdered = true;
		res.note = "Breakfast Counter already reported muffin not yet ready today";
		smmDMMNote(taskId, res.note);
		return res;
	}
	if (smmDMMIsTinOnOrder(onOrder)) {
		res.note = "muffinOnOrder is earthenware muffin tin; skipping collect/order";
		smmDMMNote(taskId, res.note);
		return res;
	}

	boolean needCollect = allowCollect && smmDMMNeedsCollectFrom(orderedToday, onOrder, collectedEpoch, epoch);
	int meatReserve = smmDMMMeatReserve();
	item preChosen = $item[none];
	boolean preEvaluated = false;

	// Phase A: Collect yesterday's muffin first, BEFORE any Hagnk's storage pull.
	// If inventory already holds a tin and ordering is eligible, we can order in
	// the same visit; if a storage pull is needed, we exit cleanly first and pull
	// in Phase B only after collection is verified.
	if (needCollect) {
		int invTinBefore = smmDMMIo("inv", kSmmDMMTin.to_string()).to_int();
		int myMeatBefore = smmDMMIo("meat", "").to_int();
		int budgetBefore = smmDMMIo("spend_budget", "").to_int();
		boolean buyFencedBefore = smmDGet(kSmmDBuyFenceKey) != "";
		if (invTinBefore > 0 && smmDGet(kSmmDMMSkippedKey) != epoch && !buyFencedBefore
				&& smmDMMAffordsOrderFrom(myMeatBefore, meatReserve)
				&& smmDMMBudgetAllowsOrderFrom(budgetBefore)) {
			preChosen = smmDMMSelectEligibleMuffin(taskId, setting, epoch);
			preEvaluated = true;
		}
		try {
			smmDMMIo("visit", kSmmDMMUrl);
			if (smmDMMIo("fight", "") == "true") {
				res.problem = "unexpected combat at Monorail Downtown Station";
				smmDTaskProblem = res.problem;
				smmDMMNote(taskId, res.problem);
				return res;
			}
			if (smmDMMIo("choice", "") != "true") {
				res.note = "Monorail Downtown Station did not open a choice";
				smmDMMNote(taskId, res.note);
				return res;
			}
			int counterOpt = smmDMMFindChoiceOption(smmDMMChoiceOptions(), "breakfast counter");
			if (counterOpt <= 0) {
				res.note = "Breakfast Counter option not available";
				smmDMMNote(taskId, res.note);
				return res;
			}
			item orderedItem = smmDMMParseMuffin(onOrder);
			int beforeMuffin = smmDMMIo("inv", orderedItem.to_string()).to_int();
			string counterPage = smmDMMIo("run_choice", counterOpt.to_string());
			if (smmDMMIo("fight", "") == "true") {
				res.problem = "unexpected combat at Breakfast Counter";
				smmDTaskProblem = res.problem;
				smmDMMNote(taskId, res.problem);
				return res;
			}
			if (smmDMMPageNotReady(counterPage)) {
				smmDSet(kSmmDMMNotReadyKey, epoch);
				res.alreadyOrdered = true;
				res.note = "Breakfast Counter reports muffin is not yet ready";
				smmDMMNote(taskId, res.note);
				return res;
			}
			int afterMuffin = smmDMMIo("inv", orderedItem.to_string()).to_int();
			string afterOrder = smmDGet("muffinOnOrder");
			if (afterMuffin > beforeMuffin) {
				res.collected = true;
				res.collectedItem = orderedItem;
				smmDSet(kSmmDMMCollectedKey, epoch);
				if (!smmDMMOrderCleared(afterOrder)) smmDSet("muffinOnOrder", "none");
				smmDMMNote(taskId, "collected yesterday's " + orderedItem);
			} else if (smmDMMOrderCleared(afterOrder)) {
				res.collected = true;
				res.collectedItem = orderedItem;
				smmDSet(kSmmDMMCollectedKey, epoch);
				smmDMMNote(taskId, "Breakfast Counter cleared muffinOnOrder for " + orderedItem);
			} else {
				res.note = "Breakfast Counter did not confirm receipt of " + orderedItem + " (muffinOnOrder=" + afterOrder + ")";
				smmDMMNote(taskId, res.note);
				return res;
			}
			if (preChosen != $item[none]) {
				smmDMMPlaceOrderAtCounter(taskId, preChosen, meatReserve, res);
			}
		} finally {
			smmDMMExitChoice();
		}
		if (res.ordered) return res;
	}

	// Phase B: Pull 1 tin from Hagnk's storage (if needed and eligible) and order
	// today's best muffin. Collection is already verified or not needed here.
	orderedToday = smmDGet("_muffinOrderedToday") == "true";
	onOrder = smmDGet("muffinOnOrder");
	if (orderedToday || smmDGet(kSmmDMMNotReadyKey) == epoch || smmDGet(kSmmDMMSkippedKey) == epoch) return res;
	if (!smmDMMOrderCleared(onOrder)) return res;

	boolean canInteract = smmDMMIo("can_interact", "") == "true";
	int invTin = smmDMMIo("inv", kSmmDMMTin.to_string()).to_int();
	int storageTin = smmDMMIo("storage", kSmmDMMTin.to_string()).to_int();
	int myMeat = smmDMMIo("meat", "").to_int();
	int spendBudget = smmDMMIo("spend_budget", "").to_int();
	boolean buyFenced = smmDGet(kSmmDBuyFenceKey) != "";
	boolean hasTinOrStorage = invTin > 0 || (canInteract && storageTin > 0);

	if (!hasTinOrStorage || buyFenced || !smmDMMAffordsOrderFrom(myMeat, meatReserve) || !smmDMMBudgetAllowsOrderFrom(spendBudget)) {
		if (!res.collected) {
			res.note = smmDMMOrderBlockFrom(orderedToday, onOrder, invTin, myMeat, meatReserve, spendBudget, buyFenced, false, false, false, setting);
			if (res.note == "") res.note = "nothing to collect or order";
			smmDMMNote(taskId, res.note);
		}
		return res;
	}

	item chosen = preEvaluated ? preChosen : smmDMMSelectEligibleMuffin(taskId, setting, epoch);
	if (chosen == $item[none]) {
		if (!res.collected) res.note = "best muffin does not clear 100 Meat order cost";
		return res;
	}

	if (smmDMMShouldPullTinFrom(invTin, storageTin, canInteract, orderedToday, onOrder, myMeat, meatReserve, spendBudget, buyFenced)) {
		boolean took = smmDMMIo("take_storage", kSmmDMMTin.to_string()) == "true";
		invTin = smmDMMIo("inv", kSmmDMMTin.to_string()).to_int();
		if (took && invTin > 0) {
			res.pulledTin = true;
			smmDMMNote(taskId, "pulled 1 earthenware muffin tin from Hagnk's storage");
		} else {
			smmDMMNote(taskId, "could not pull earthenware muffin tin from Hagnk's storage");
			return res;
		}
	}
	if (invTin < 1) return res;

	try {
		smmDMMIo("visit", kSmmDMMUrl);
		if (smmDMMIo("fight", "") == "true") {
			res.problem = "unexpected combat at Monorail Downtown Station";
			smmDTaskProblem = res.problem;
			smmDMMNote(taskId, res.problem);
			return res;
		}
		if (smmDMMIo("choice", "") != "true") {
			res.note = "Monorail Downtown Station did not open a choice";
			smmDMMNote(taskId, res.note);
			return res;
		}
		int counterOpt = smmDMMFindChoiceOption(smmDMMChoiceOptions(), "breakfast counter");
		if (counterOpt <= 0) {
			res.note = "Breakfast Counter option not available";
			smmDMMNote(taskId, res.note);
			return res;
		}
		string counterPage = smmDMMIo("run_choice", counterOpt.to_string());
		if (smmDMMIo("fight", "") == "true") {
			res.problem = "unexpected combat at Breakfast Counter";
			smmDTaskProblem = res.problem;
			smmDMMNote(taskId, res.problem);
			return res;
		}
		if (smmDMMPageNotReady(counterPage)) {
			smmDSet(kSmmDMMNotReadyKey, epoch);
			res.alreadyOrdered = true;
			res.note = "Breakfast Counter reports muffin is not yet ready";
			smmDMMNote(taskId, res.note);
			return res;
		}
		smmDMMPlaceOrderAtCounter(taskId, chosen, meatReserve, res);
	} finally {
		smmDMMExitChoice();
	}
	return res;
}

// ---------------------------------------------------------------------------
// Task hooks for smmDailyTasks.ash

string smmDMMReady() {
	if (smmDMMNormalize(smmDSetting("muffin")) == "off") return "smm.daily.muffin is off";
	if (smmDMMIo("bad_moon", "") == "true") return "no Breakfast Counter in Bad Moon";
	if (smmDGet("_muffinOrderedToday") == "true") return "today's muffin is already ordered";
	string epoch = smmDEpoch();
	if (smmDGet(kSmmDMMNotReadyKey) == epoch) return "Breakfast Counter reported muffin not yet ready today";
	string onOrder = smmDGet("muffinOnOrder");
	if (smmDMMIsTinOnOrder(onOrder)) return "muffinOnOrder is earthenware muffin tin (tin waiting at counter)";
	if (smmDMMNeedsCollectFrom(false, onOrder, smmDGet(kSmmDMMCollectedKey), epoch)) return "";
	if (smmDGet(kSmmDMMSkippedKey) == epoch) return "muffin order skipped today (below 100 Meat value)";
	if (smmDGet(kSmmDBuyFenceKey) != "") return "no-buy fence is active";
	int invTin = smmDMMIo("inv", kSmmDMMTin.to_string()).to_int();
	int storageTin = smmDMMIo("storage", kSmmDMMTin.to_string()).to_int();
	boolean canInteract = smmDMMIo("can_interact", "") == "true";
	if (invTin < 1 && !(canInteract && storageTin > 0))
		return "no earthenware muffin tin in inventory or Hagnk's storage (Display Case copies are never touched)";
	int myMeat = smmDMMIo("meat", "").to_int();
	int reserve = smmDMMMeatReserve();
	if (!smmDMMAffordsOrderFrom(myMeat, reserve))
		return "insufficient Meat for 100 Meat muffin order";
	int spendBudget = smmDMMIo("spend_budget", "").to_int();
	if (!smmDMMBudgetAllowsOrderFrom(spendBudget))
		return "insufficient daily spending allowance (" + spendBudget + " < " + kSmmDMMOrderCost + ")";
	return "";
}

string smmDMMOrderReady() {
	if (smmDMMNormalize(smmDSetting("muffin")) == "off") return "smm.daily.muffin is off";
	if (smmDMMIo("bad_moon", "") == "true") return "no Breakfast Counter in Bad Moon";
	if (smmDGet("_muffinOrderedToday") == "true") return "today's muffin is already ordered";
	string epoch = smmDEpoch();
	if (smmDGet(kSmmDMMNotReadyKey) == epoch) return "Breakfast Counter reported muffin not yet ready today";
	if (smmDGet(kSmmDMMSkippedKey) == epoch) return "muffin order skipped today (below 100 Meat value)";
	if (smmDGet(kSmmDBuyFenceKey) != "") return "no-buy fence is active";
	string onOrder = smmDGet("muffinOnOrder");
	if (smmDMMIsTinOnOrder(onOrder)) return "muffinOnOrder is earthenware muffin tin (tin waiting at counter)";
	if (!smmDMMOrderCleared(onOrder)) return "uncollected muffin still on order (" + onOrder + ")";
	int invTin = smmDMMIo("inv", kSmmDMMTin.to_string()).to_int();
	int storageTin = smmDMMIo("storage", kSmmDMMTin.to_string()).to_int();
	boolean canInteract = smmDMMIo("can_interact", "") == "true";
	if (invTin < 1 && !(canInteract && storageTin > 0))
		return "no earthenware muffin tin in inventory or Hagnk's storage (Display Case copies are never touched)";
	int myMeat = smmDMMIo("meat", "").to_int();
	int reserve = smmDMMMeatReserve();
	if (!smmDMMAffordsOrderFrom(myMeat, reserve))
		return "insufficient Meat for 100 Meat muffin order";
	int spendBudget = smmDMMIo("spend_budget", "").to_int();
	if (!smmDMMBudgetAllowsOrderFrom(spendBudget))
		return "insufficient daily spending allowance (" + spendBudget + " < " + kSmmDMMOrderCost + ")";
	return "";
}

boolean smmDMMDone() {
	if (smmDGet("_muffinOrderedToday") == "true") return true;
	string epoch = smmDEpoch();
	if (smmDGet(kSmmDMMNotReadyKey) == epoch) return true;
	string onOrder = smmDGet("muffinOnOrder");
	if (smmDGet(kSmmDMMSkippedKey) == epoch && !smmDMMNeedsCollectFrom(false, onOrder, smmDGet(kSmmDMMCollectedKey), epoch))
		return true;
	// Once yesterday's muffin has been collected today and ordering is currently
	// blocked (no tin yet, Meat/reserve/allowance shortfall, buy fence, etc.),
	// the breakfast task has completed its permitted work; monorail.muffin.order
	// handles any later ordering opportunity after diet.
	if (smmDGet(kSmmDMMCollectedKey) == epoch && smmDMMOrderCleared(onOrder)) {
		if (smmDGet(kSmmDBuyFenceKey) != "" || smmDMMOrderReady() != "") return true;
	}
	return false;
}

void smmDMMRun() {
	smmDMMExecute("monorail.muffin", true);
}

boolean smmDMMOrderDone() {
	string epoch = smmDEpoch();
	return smmDGet("_muffinOrderedToday") == "true"
		|| smmDGet(kSmmDMMSkippedKey) == epoch
		|| smmDGet(kSmmDMMNotReadyKey) == epoch;
}

void smmDMMOrderRun() {
	smmDMMExecute("monorail.muffin.order", false);
}
