// Baseball Diamond lineup recruitment riding on already-scheduled IoTM route
// combats (#726). Mirrors smmIotmHead.ash and smmIotmBat.ash: never spends
// extra turns, prioritizes Curveball/Scorcher targets in the final 3-4 lineup
// slots, respects smmCodpiece.ash, and skips fights where off-hand displacement
// loses more than the amortized inning EV. The Diamond is an off-hand (#767).
import <smmIotmRouteCore.ash>
import <smmIotmHead.ash>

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

// The gear Baseball Diamond recruitment depends on: the off-hand it replaces and
// the weapon that may leave no hand for it. (The multi-turn workers in other
// files call these two by their "Acc" names, from when the Diamond was taken
// for an accessory.)
item [slot] smmIRBaseballSaveAcc() {
	item [slot] saved;
	foreach s in $slots[weapon, off-hand] saved[s] = equipped_item(s);
	return saved;
}

boolean smmIRBaseballEquipOffhand(item it) {
	boolean equipped = equip($slot[off-hand], it);
	return equipped && equipped_item($slot[off-hand]) == it;
}

// Put the prior off-hand back. worn is what the off-hand holds now; equipper
// names the function that changes it (the offline tests pass their own). A
// refusal is only a warning: smmIRExecute restores the saved outfit after the
// worker and stops the route if that fails too.
boolean smmIRBaseballRestoreOffhand(item prior, item worn, string equipper) {
	if (worn == prior) return true;
	if (call boolean equipper(prior)) return true;
	print("IoTM route: could not put " + prior + " back in the off-hand after Baseball Diamond recruitment.", "orange");
	return false;
}

void smmIRBaseballRestoreAcc(item [slot] saved) {
	if (handling_choice() || current_round() > 0) return;
	boolean restored = smmIRBaseballRestoreOffhand(saved[$slot[off-hand]], equipped_item($slot[off-hand]), "smmIRBaseballEquipOffhand");
}

// Swap the Diamond in for prior. If that fails, put prior back, so the fight
// that follows never runs with a stripped off-hand.
boolean smmIRBaseballWear(item prior, string equipper) {
	if (call boolean equipper($item[Baseball Diamond])) return true;
	boolean restored = smmIRBaseballRestoreOffhand(prior, $item[Baseball Diamond], equipper);
	return false;
}

void smmIRBaseballTakeOff() {
	if (!smmIRBaseballEquipOffhand($item[none]))
		print("IoTM route: could not take Baseball Diamond off for a fight its lineup should skip.", "orange");
}

// An off-hand the work itself is about must stay on.
item smmIRBaseballRequiredOffhand(SmmIRWork work, item [slot] worn) {
	return worn[$slot[off-hand]] == work.product ? work.product : $item[none];
}

// The weapon the work will fight with: acorn.block equips the two-handed
// acorndion only at dispatch, after the queue is planned.
item smmIRBaseballWorkWeapon(SmmIRWork work, item [slot] worn) {
	return work.kind == "acorn.block" ? $item[legendary acorndion] : worn[$slot[weapon]];
}

// Whether smmIRHeadPrepare will put the shrunken head in the empty off-hand for
// this work, so queue planning leaves out the one fight the Diamond cannot join.
boolean smmIRBaseballHeadClaims(SmmIRWork work, item [slot] worn) {
	if (work.foe == $monster[none] || work.foe != smmIRHeadPreferred || smmIRHeadFailed || !smmIRHeadCarrier(work)
		|| get_property("smm.IR.head") == "false" || get_property("shrunkenHeadZombieHP").to_int() > 0
		|| item_amount($item[shrunken head]) < 1 || !can_equip($item[shrunken head])
		|| worn[$slot[off-hand]] != $item[none] || weapon_hands(worn[$slot[weapon]]) > 1) return false;
	string focus = get_property("smm.IR.headFocus") == "" ? "meat" : get_property("smm.IR.headFocus");
	return smmIRHeadScore(work.foe, focus) >= max(1, smmIRSetting("headMinBonus", 30).to_int());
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

// Expected Meat + Item Drop loss from replacing oldOffhand with Baseball Diamond
// for a single combat of work (multi-turn workers re-evaluate before each combat).
float smmIRBaseballDisplacementLossFor(SmmIRWork work, item oldOffhand, monster swordTarget, int swordKills) {
	if (oldOffhand == $item[none] || oldOffhand == $item[Baseball Diamond]) return 0.0;
	float lostMeatPct = max(0.0, numeric_modifier(oldOffhand, "Meat Drop") - numeric_modifier($item[Baseball Diamond], "Meat Drop"));
	float lostItemPct = max(0.0, numeric_modifier(oldOffhand, "Item Drop") - numeric_modifier($item[Baseball Diamond], "Item Drop"));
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

float smmIRBaseballDisplacementLoss(SmmIRWork work, item oldOffhand) {
	return smmIRBaseballDisplacementLossFor(work, oldOffhand,
		to_monster(get_property("swordOfSWordsMonster")),
		get_property("_swordOfSWordsKills").to_int());
}

slot smmIRBaseballTargetSlot(SmmIRWork work, item [slot] worn, int teamCount, int innings) {
	item [slot] hands;
	hands[$slot[weapon]] = smmIRBaseballWorkWeapon(work, worn);
	hands[$slot[off-hand]] = worn[$slot[off-hand]];
	float inningEV = max(0.0, smmIRSetting("baseballInningEV", kSmmBaseballDefaultInningEV));
	float budget = smmBaseballSlotBudget(teamCount, innings, inningEV);
	return smmBaseballBestSlot(hands, smmIRBaseballDisplacementLoss(work, hands[$slot[off-hand]]), budget,
		smmIRBaseballRequiredOffhand(work, hands));
}

void smmIRBaseballPlanQueueFor(int [string] queue, item [slot] worn, int teamCount, int innings) {
	smmIRBaseballQueuePriority = 0;
	smmIRBaseballQueueOther = 0;
	foreach id, quantity in queue {
		if (quantity < 1 || !(smmIRWorkers contains id)) continue;
		SmmIRWork w = smmIRWorkers[id];
		if (!smmIRBaseballCarrier(w)) continue;
		if (smmIRBaseballTargetSlot(w, worn, teamCount, innings) == $slot[none]) continue;
		// The shrunken head takes the off-hand for one fight only.
		int fights = smmIRBaseballHeadClaims(w, worn) ? quantity - 1 : quantity;
		if (smmIRBaseballWorkIsPriority(w)) smmIRBaseballQueuePriority += fights;
		else smmIRBaseballQueueOther += fights;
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
	smmIRBaseballPlanQueueFor(queue, smmIRBaseballSaveAcc(), smmBaseballTeamCount(rawTeam), innings);
}

boolean smmIRBaseballPrepare(SmmIRWork work) {
	if (my_id() < 1 || get_property("smm.IR.baseballRecruit") == "false") return false;
	int innings = get_property("_baseballInnings").to_int();
	string rawTeam = get_property("baseballTeam");
	int teamCount = smmBaseballTeamCount(rawTeam);
	item [slot] worn = smmIRBaseballSaveAcc();
	boolean diamondWorn = smmBaseballWornSlot(worn) != $slot[none];
	if (!smmIRBaseballCarrier(work)) {
		// Non-carrier route combats must still protect reserved late slots or
		// a ready 9-monster lineup if Baseball Diamond was already worn.
		if (smmIRMayFight(work) && smmBaseballShouldUnequipForSkip(teamCount, innings, diamondWorn, false))
			smmIRBaseballTakeOff();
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
		if (smmBaseballShouldUnequipForSkip(teamCount, innings, diamondWorn, false))
			smmIRBaseballTakeOff();
		return false;
	}
	slot target = smmIRBaseballTargetSlot(work, worn, teamCount, innings);
	if (target == $slot[none]) return false;
	if (diamondWorn) return true;
	return smmIROwnedRetrieve(1, $item[Baseball Diamond]) && smmIRBaseballWear(worn[target], "smmIRBaseballEquipOffhand");
}

// Re-evaluate Baseball Diamond recruitment before each combat inside a
// multi-turn worker (farm, acorn.block, cupid.collect), restoring from
// baseGear first so later combats never overwrite reserved or full lineups.
boolean smmIRBaseballPrepareTurn(SmmIRWork work, item [slot] baseGear) {
	smmIRBaseballRestoreAcc(baseGear);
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
