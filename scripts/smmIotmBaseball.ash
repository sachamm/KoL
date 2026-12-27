// Baseball Diamond lineup recruitment riding on already-scheduled IoTM route
// combats (#726). Mirrors smmIotmHead.ash and smmIotmBat.ash: never spends
// extra turns, prioritizes Curveball/Scorcher targets in the final 3-4 lineup
// slots, respects smmCodpiece.ash, and skips fights where accessory
// displacement loses more than the amortized inning EV.
import <smmIotmRouteCore.ash>

int smmIRBaseballQueuePriority;
int smmIRBaseballQueueOther;

boolean smmIRBaseballCarrier(SmmIRWork work) {
	boolean compatible = work.kind == "locket" || work.kind == "more.leaves.fight"
		|| work.kind == "peridot.target" || work.kind == "farm"
		|| work.kind == "collection.farm" || work.kind == "acorn.block"
		|| work.kind == "cupid.collect" || work.kind == "sword.seed"
		|| work.kind == "ember.hulk";
	if (!compatible) return false;
	if (work.foe != $monster[none]) return !work.foe.boss;
	if (work.zone != $location[none]) return work.zone.combat_percent > 0;
	return false;
}

float smmIRBaseballTargetScore(monster foe) {
	if (!smmBaseballIsCurveballEligible(foe)) return 0.0;
	return smmIRLoot(foe, item_drop_modifier(), false)
		+ meat_drop(foe) * max(0.0, 1.0 + meat_drop_modifier() / 100.0);
}

float smmIRBaseballWorkTargetScore(SmmIRWork work) {
	if (work.foe != $monster[none]) return smmIRBaseballTargetScore(work.foe);
	if (work.zone == $location[none] || work.zone.combat_percent <= 0) return 0.0;
	float score = 0.0;
	foreach foe, rate in appearance_rates(work.zone)
		if (foe != $monster[none] && rate > 0 && smmBaseballIsCurveballEligible(foe))
			score += rate / 100.0 * smmIRBaseballTargetScore(foe);
	return score;
}

boolean smmIRBaseballWorkIsPriority(SmmIRWork work) {
	float floor = max(1.0, smmIRSetting("baseballTargetMinValue", kSmmBaseballDefaultTargetFloor));
	if (work.foe != $monster[none])
		return smmBaseballIsPriorityTarget(work.foe, smmIRBaseballTargetScore(work.foe), floor);
	return smmIRBaseballWorkTargetScore(work) >= floor;
}

boolean smmIRBaseballMultiTurn(SmmIRWork work) {
	return work.kind == "farm" || work.kind == "acorn.block" || work.kind == "cupid.collect";
}

item [slot] smmIRBaseballSaveAcc() {
	item [slot] saved;
	foreach s in $slots[acc1, acc2, acc3] saved[s] = equipped_item(s);
	return saved;
}

void smmIRBaseballRestoreAcc(item [slot] saved) {
	if (handling_choice() || current_round() > 0) return;
	foreach s in $slots[acc1, acc2, acc3]
		if (equipped_item(s) != saved[s]) equip(s, saved[s]);
}

item smmIRBaseballRequiredAccessory(SmmIRWork work) {
	if (work.kind == "peridot.target") return $item[Peridot of Peril];
	if (work.product != $item[none] && to_slot(work.product) == $slot[acc1]) return work.product;
	return $item[none];
}

// Resolve the effective loot monster for item-drop displacement pricing:
// when a compatible combat uses Sword of S Words with an active replacement
// target and kills remaining (matching smmIRFamiliarBonus), item drops come
// from the replacement target while Meat still comes from the encountered foe.
monster smmIRBaseballLootMonsterFor(monster foe, familiar fam, string workKind, monster swordTarget, int swordKills) {
	if (foe == $monster[none]) return $monster[none];
	if (workKind != "sword.seed" && fam == $familiar[Sword of S Words]
		&& swordTarget != $monster[none] && swordTarget.copyable
		&& foe.copyable && !foe.boss && swordKills < 100)
		return swordTarget;
	return foe;
}

// Expected Meat + Item Drop loss from replacing oldAcc with Baseball Diamond
// for a single combat of work (multi-turn workers re-evaluate before each combat).
float smmIRBaseballDisplacementLossFor(SmmIRWork work, item oldAcc, monster swordTarget, int swordKills) {
	if (oldAcc == $item[none] || oldAcc == $item[Baseball Diamond]) return 0.0;
	float lostMeatPct = max(0.0, numeric_modifier(oldAcc, "Meat Drop") - numeric_modifier($item[Baseball Diamond], "Meat Drop"));
	float lostItemPct = max(0.0, numeric_modifier(oldAcc, "Item Drop") - numeric_modifier($item[Baseball Diamond], "Item Drop"));
	if (lostMeatPct <= 0 && lostItemPct <= 0) return 0.0;
	int turns = smmIRBaseballMultiTurn(work) ? 1 : max(1, work.allowed_turns);
	familiar fam = work.companion != $familiar[none] ? work.companion : my_familiar();
	if (work.foe != $monster[none]) {
		monster lootFoe = smmIRBaseballLootMonsterFor(work.foe, fam, work.kind, swordTarget, swordKills);
		float meatLoss = meat_drop(work.foe) * lostMeatPct / 100.0;
		float itemLoss = lostItemPct > 0
			? max(0.0, smmIRLoot(lootFoe, item_drop_modifier(), false) - smmIRLoot(lootFoe, item_drop_modifier() - lostItemPct, false))
			: 0.0;
		return (meatLoss + itemLoss) * turns;
	}
	if (work.zone != $location[none]) {
		float perTurn = 0.0;
		foreach foe, rate in appearance_rates(work.zone) if (foe != $monster[none] && rate > 0) {
			monster lootFoe = smmIRBaseballLootMonsterFor(foe, fam, work.kind, swordTarget, swordKills);
			float meatLoss = meat_drop(foe) * lostMeatPct / 100.0;
			float itemLoss = lostItemPct > 0
				? max(0.0, smmIRLoot(lootFoe, item_drop_modifier(), false) - smmIRLoot(lootFoe, item_drop_modifier() - lostItemPct, false))
				: 0.0;
			perTurn += rate / 100.0 * (meatLoss + itemLoss);
		}
		return perTurn * turns;
	}
	return 0.0;
}

float smmIRBaseballDisplacementLoss(SmmIRWork work, item oldAcc) {
	return smmIRBaseballDisplacementLossFor(work, oldAcc,
		to_monster(get_property("swordOfSWordsMonster")),
		get_property("_swordOfSWordsKills").to_int());
}

slot smmIRBaseballTargetSlot(SmmIRWork work, item [slot] wornAcc, int teamCount, int innings) {
	float [slot] slotLoss;
	foreach s in $slots[acc1, acc2, acc3]
		slotLoss[s] = smmIRBaseballDisplacementLoss(work, wornAcc[s]);
	float inningEV = max(0.0, smmIRSetting("baseballInningEV", kSmmBaseballDefaultInningEV));
	float budget = smmBaseballSlotBudget(teamCount, innings, inningEV);
	return smmBaseballBestSlot(wornAcc, slotLoss, budget, smmIRBaseballRequiredAccessory(work));
}

void smmIRBaseballPlanQueueFor(int [string] queue, item [slot] wornAcc, int teamCount, int innings) {
	smmIRBaseballQueuePriority = 0;
	smmIRBaseballQueueOther = 0;
	foreach id, quantity in queue {
		if (quantity < 1 || !(smmIRWorkers contains id)) continue;
		SmmIRWork w = smmIRWorkers[id];
		if (!smmIRBaseballCarrier(w)) continue;
		if (smmIRBaseballTargetSlot(w, wornAcc, teamCount, innings) == $slot[none]) continue;
		if (smmIRBaseballWorkIsPriority(w)) smmIRBaseballQueuePriority += quantity;
		else smmIRBaseballQueueOther += quantity;
	}
}

void smmIRBaseballPlanQueue(int [string] queue) {
	smmIRBaseballQueuePriority = 0;
	smmIRBaseballQueueOther = 0;
	if (get_property("smm.IR.baseballRecruit") == "false") return;
	string rawTeam = get_property("baseballTeam");
	int innings = get_property("_baseballInnings").to_int();
	if (!smmBaseballNeedsRecruit(rawTeam, innings,
		smmWearableAmount($item[Baseball Diamond]), can_equip($item[Baseball Diamond])))
		return;
	item [slot] wornAcc;
	foreach s in $slots[acc1, acc2, acc3] wornAcc[s] = equipped_item(s);
	smmIRBaseballPlanQueueFor(queue, wornAcc, smmBaseballTeamCount(rawTeam), innings);
}

boolean smmIRBaseballPrepare(SmmIRWork work) {
	if (my_id() < 1 || get_property("smm.IR.baseballRecruit") == "false") return false;
	int innings = get_property("_baseballInnings").to_int();
	string rawTeam = get_property("baseballTeam");
	int teamCount = smmBaseballTeamCount(rawTeam);
	item [slot] wornAcc;
	foreach s in $slots[acc1, acc2, acc3] wornAcc[s] = equipped_item(s);
	slot wornAt = smmBaseballWornSlot(wornAcc);
	if (!smmIRBaseballCarrier(work)) {
		// Non-carrier route combats must still protect reserved late slots or
		// a ready 9-monster lineup if Baseball Diamond was already worn.
		if (smmIRMayFight(work) && smmBaseballShouldUnequipForSkip(teamCount, innings, wornAt != $slot[none], false))
			equip(wornAt, $item[none]);
		return false;
	}
	boolean needsRecruit = smmBaseballNeedsRecruit(rawTeam, innings, smmWearableAmount($item[Baseball Diamond]), can_equip($item[Baseball Diamond]));
	boolean isPriority = needsRecruit && smmIRBaseballWorkIsPriority(work);
	int otherEligible = max(0, (smmIRBaseballQueuePriority + smmIRBaseballQueueOther) - 1);
	boolean slotAllowed = needsRecruit && smmBaseballShouldRecruitSlot(teamCount, isPriority, smmIRBaseballQueuePriority, otherEligible);
	if (!slotAllowed) {
		// If Baseball Diamond was already worn entering this fight, temporarily
		// unequip it so a declined filler cannot consume a reserved late slot
		// or shift a ready 9-monster lineup; smmIRExecute restores gear after.
		if (smmBaseballShouldUnequipForSkip(teamCount, innings, wornAt != $slot[none], false))
			equip(wornAt, $item[none]);
		return false;
	}
	slot target = smmIRBaseballTargetSlot(work, wornAcc, teamCount, innings);
	if (target == $slot[none]) return false;
	if (equipped_item(target) == $item[Baseball Diamond]) return true;
	return smmIROwnedRetrieve(1, $item[Baseball Diamond]) && equip(target, $item[Baseball Diamond]);
}

// Re-evaluate Baseball Diamond recruitment before each combat inside a
// multi-turn worker (farm, acorn.block, cupid.collect), restoring from
// baseAcc first so later combats never overwrite reserved or full lineups.
boolean smmIRBaseballPrepareTurn(SmmIRWork work, item [slot] baseAcc) {
	smmIRBaseballRestoreAcc(baseAcc);
	SmmIRWork turnWork = smmIRCopyWork(work);
	turnWork.allowed_turns = 1;
	return smmIRBaseballPrepare(turnWork);
}

// Decrement remaining recruitment queue counts after each encounter in a
// multi-turn worker (including declined encounters) so subsequent turns see
// the actual remaining fight count.
void smmIRBaseballConsumeTurn(SmmIRWork work) {
	if (!smmIRBaseballCarrier(work)) return;
	if (smmIRBaseballWorkIsPriority(work))
		smmIRBaseballQueuePriority = max(0, smmIRBaseballQueuePriority - 1);
	else
		smmIRBaseballQueueOther = max(0, smmIRBaseballQueueOther - 1);
}
