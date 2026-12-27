// Baseball Diamond (2026-04 IoTM, #726): pure lineup parsing, Curveball /
// Scorcher slot ordering, accessory displacement guards, and Eternity Codpiece
// safety shared by the IoTM route and smmAutomation dressup.
import <smmCodpiece.ash>

int kSmmBaseballTeamSize = 9;
// Slots 0..4 (batters #1-#5) accept filler combats; slots 5..8 (batters #6-#9,
// the final 4 slots) are prioritized for Non-Euclidean Curveball and
// Schenectady Scorcher targets.
int kSmmBaseballLateSlotStart = 5;
int kSmmBaseballMaxInnings = 3;
int kSmmBaseballDefaultInningEV = 2000;
int kSmmBaseballDefaultTargetFloor = 500;

// Parse KoLmafia's comma-separated baseballTeam monster IDs or names, ignoring
// empty or invalid entries (split_string("", ",") returns a single empty token).
monster [int] smmBaseballParseTeam(string raw) {
	monster [int] team;
	if (raw == "") return team;
	foreach i, token in split_string(raw, ",") {
		string clean = replace_all(create_matcher("^\\s+|\\s+$", token), "");
		if (clean == "") continue;
		monster m = $monster[none];
		if (create_matcher("^-?[0-9]+$", clean).find()) {
			int id = clean.to_int();
			if (id > 0) m = to_monster(id);
		} else {
			monster named = to_monster(clean);
			if (named != $monster[none] && named.name.to_lower_case() == clean.to_lower_case())
				m = named;
		}
		if (m != $monster[none]) team[count(team)] = m;
	}
	return team;
}

int smmBaseballTeamCount(string raw) {
	return count(smmBaseballParseTeam(raw));
}

// True when the Baseball Diamond is outside The Eternity Codpiece and can be
// worn as an accessory. Never pulls or conflicts with codpiece gem rules.
boolean smmBaseballDiamondWearable() {
	return smmWearableAmount($item[Baseball Diamond]) > 0 && can_equip($item[Baseball Diamond]);
}

boolean smmBaseballNeedsRecruit(string rawTeam, int inningsPlayed, int wearable, boolean canEquip) {
	return inningsPlayed < kSmmBaseballMaxInnings
		&& smmBaseballTeamCount(rawTeam) < kSmmBaseballTeamSize
		&& wearable > 0
		&& canEquip;
}

// Curveball (3 free copies) and Scorcher (all drops) only pay off on copyable
// non-boss monsters.
boolean smmBaseballIsCurveballEligible(monster foe) {
	return foe != $monster[none] && !foe.boss && foe.copyable;
}

boolean smmBaseballIsPriorityTarget(monster foe, float score, float floor) {
	return smmBaseballIsCurveballEligible(foe) && score >= max(1.0, floor);
}

// Decide whether to recruit the current combat into the Baseball Diamond
// lineup. Reserves the final 3-4 slots (indices 5..8) for Curveball/Scorcher
// priority targets when enough priority targets remain in the scheduled queue,
// while falling back to available compatible combats rather than stalling < 9.
boolean smmBaseballShouldRecruitSlot(int teamCount, boolean isPriority, int priorityRemaining, int otherEligibleRemaining) {
	if (teamCount >= kSmmBaseballTeamSize) return false;
	int slotsLeft = kSmmBaseballTeamSize - teamCount;
	int lateSlots = kSmmBaseballTeamSize - kSmmBaseballLateSlotStart;
	int reservedLate = min(slotsLeft, min(lateSlots, max(0, priorityRemaining)));
	if (isPriority) {
		if (teamCount >= kSmmBaseballLateSlotStart) return true;
		// In early slots (#1-#5), skip a priority target whenever enough other
		// eligible combats remain to complete the 9-monster lineup, avoiding
		// unnecessary displacement on a high-value fight that cannot land in
		// the Curveball/Scorcher slots (#6-#9).
		if (otherEligibleRemaining >= slotsLeft) return false;
		return true;
	}
	// Non-priority filler: hold off once all remaining slots are reserved for
	// upcoming Curveball/Scorcher priority targets.
	return slotsLeft > reservedLate;
}

// Accessories whose special procs, zone access, or gem slots must never be
// displaced for Baseball Diamond recruitment.
boolean smmBaseballProtectedAccessory(item acc) {
	if (acc == $item[none]) return false;
	boolean [item] protectedAcc = $items[
		The Eternity Codpiece,
		mafia thumb ring,
		lucky gold ring,
		Mr. Cheeng's spectacles,
		Mr. Screege's spectacles,
		Everfull Dart Holster,
		&quot;I Voted!&quot; sticker,
		Heartstone,
		Peridot of Peril,
		blood cubic zirconia,
		combat lover's locket,
		continuum transfunctioner,
		Talisman o' Namsilat,
		Lil' Doctor&trade; bag,
		backup camera,
		Spring Shoes,
		McHugeLarge left ski
	];
	return protectedAcc contains acc;
}

// Amortized EV budget per remaining recruitment slot across remaining daily innings.
float smmBaseballSlotBudget(int teamCount, int inningsPlayed, float inningEV) {
	if (inningsPlayed >= kSmmBaseballMaxInnings || teamCount >= kSmmBaseballTeamSize || inningEV <= 0) return 0.0;
	int remainingInnings = kSmmBaseballMaxInnings - inningsPlayed;
	int remainingSlots = kSmmBaseballTeamSize - teamCount;
	return (remainingInnings * inningEV) / remainingSlots;
}

// Pick the lowest-loss accessory slot to equip Baseball Diamond into, or
// $slot[none] if every slot is protected or loses at least budget Meat.
// When requiredAcc is not yet worn, reserve an open or lowest-loss
// non-protected slot for requiredAcc first so queue planning and preparation
// never assume both accessories can occupy the same last free slot.
slot smmBaseballBestSlot(item [slot] wornAcc, float [slot] slotLoss, float budget, item requiredAcc) {
	if (budget <= 0) return $slot[none];
	item [slot] simWorn;
	foreach s in $slots[acc1, acc2, acc3] simWorn[s] = wornAcc[s];
	if (requiredAcc != $item[none] && requiredAcc != $item[Baseball Diamond]) {
		boolean hasRequired = false;
		foreach s in $slots[acc1, acc2, acc3]
			if (simWorn[s] == requiredAcc) hasRequired = true;
		if (!hasRequired) {
			slot reqSlot = $slot[none];
			foreach s in $slots[acc1, acc2, acc3]
				if (simWorn[s] == $item[none]) { reqSlot = s; break; }
			if (reqSlot == $slot[none]) {
				float reqLoss = -1.0;
				foreach s in $slots[acc1, acc2, acc3] {
					item acc = simWorn[s];
					if (smmBaseballProtectedAccessory(acc)) continue;
					float loss = max(0.0, slotLoss[s]);
					if (reqSlot == $slot[none] || loss < reqLoss) {
						reqSlot = s;
						reqLoss = loss;
					}
				}
			}
			if (reqSlot == $slot[none]) return $slot[none];
			simWorn[reqSlot] = requiredAcc;
		}
	}
	foreach s in $slots[acc1, acc2, acc3]
		if (simWorn[s] == $item[Baseball Diamond]) return s;
	foreach s in $slots[acc1, acc2, acc3]
		if (simWorn[s] == $item[none]) return s;
	slot best = $slot[none];
	float bestLoss = budget;
	foreach s in $slots[acc1, acc2, acc3] {
		item acc = simWorn[s];
		if (acc == requiredAcc || smmBaseballProtectedAccessory(acc)) continue;
		float loss = max(0.0, slotLoss[s]);
		if (loss < bestLoss) {
			best = s;
			bestLoss = loss;
		}
	}
	return best;
}

// Guard for smmAutomation.ash maximizerStringForDressup: only ride on
// compatible non-high-displacement combats with an open accessory slot, and
// require a Curveball/Scorcher target once in the final 4 slots.
boolean smmBaseballDressupAllowed(string selector, string maxString, location advLocation, int teamCount, int inningsPlayed,
	int wearable, boolean canEquip, boolean zoneHasPriorityTarget) {
	if (inningsPlayed >= kSmmBaseballMaxInnings || teamCount >= kSmmBaseballTeamSize || wearable < 1 || !canEquip) return false;
	string lowSel = selector.to_lower_case();
	string lowMax = maxString.to_lower_case();
	if (lowSel.contains_text("-combat") || lowSel.contains_text("noncombat")
		|| lowMax.contains_text("-combat") || lowMax.contains_text("clownosity")
		|| lowMax.contains_text("equip baseball diamond")) return false;
	if (advLocation != $location[none] && advLocation.combat_percent <= 0) return false;
	// Avoid displacing high-EV meat/item farming accessories in dressup outfits.
	if (lowSel.contains_text("meat") || lowSel.contains_text("item")) return false;
	if (teamCount >= kSmmBaseballLateSlotStart && !zoneHasPriorityTarget) return false;
	return true;
}

// Return the accessory slot currently holding Baseball Diamond, or $slot[none].
slot smmBaseballWornSlot(item [slot] wornAcc) {
	foreach s in $slots[acc1, acc2, acc3]
		if (wornAcc[s] == $item[Baseball Diamond]) return s;
	return $slot[none];
}

// When Baseball Diamond is already worn in an accessory slot and innings are
// still unplayed, unequip it for a fight where recruitment is declined so a
// filler combat cannot consume a reserved late slot or shift a ready 9-monster
// lineup before innings run.
boolean smmBaseballShouldUnequipForSkip(int teamCount, int inningsPlayed, boolean diamondWorn, boolean recruitAllowed) {
	return diamondWorn && inningsPlayed < kSmmBaseballMaxInnings && !recruitAllowed;
}

// In smmAutomation dressup, explicitly exclude Baseball Diamond when innings
// remain and recruitment is declined if it is currently worn OR wearable in
// late/full lineup slots (so the maximizer cannot pick it on its own).
boolean smmBaseballShouldExcludeInDressup(int teamCount, int inningsPlayed, boolean diamondWorn, int wearable, boolean recruitAllowed) {
	if (inningsPlayed >= kSmmBaseballMaxInnings || recruitAllowed) return false;
	return diamondWorn || (wearable > 0 && teamCount >= kSmmBaseballLateSlotStart);
}

// Decide how a multi-turn farm combat proceeds after smmIRBaseballPrepareTurn:
// keep the recruited Baseball Diamond only if the actual combat loadout stays
// above the farm profitability floor; otherwise fall back to baseline if
// baseline is profitable, or stop before spending a paid turn below floor.
string smmBaseballFarmTurnAction(boolean recruited, float recruitedIncome, float baselineIncome, float floor) {
	if (recruited) {
		if (recruitedIncome > floor) return "recruited";
		return baselineIncome > floor ? "baseline" : "stop";
	}
	return baselineIncome > floor ? "baseline" : "stop";
}

float smmBaseballTargetMinValue() {
	string raw = get_property("smm.IR.baseballTargetMinValue");
	float parsed = raw == "" ? kSmmBaseballDefaultTargetFloor : raw.to_float();
	return max(1.0, parsed);
}

// Cache-only expected combat yield for Curveball/Scorcher priority scoring
// shared with smmAutomation dressup (never issues live mall queries).
float smmBaseballExpectedDropValue(monster foe, float itemBonus, float meatBonus) {
	if (!smmBaseballIsCurveballEligible(foe)) return 0.0;
	float total = meat_drop(foe) * max(0.0, 1.0 + meatBonus / 100.0);
	foreach i, drop in item_drops_array(foe) {
		if (drop.rate <= 0 || (drop.type != "" && drop.type != "n" && drop.type != "f")) continue;
		float chance = min(1.0, drop.rate * (drop.type == "f" ? 1.0 : max(0.0, 1.0 + itemBonus / 100.0)) / 100.0);
		int unit = autosell_price(drop.drop);
		if (drop.drop.tradeable) unit = max(unit, historical_price(drop.drop));
		total += chance * max(0, unit);
	}
	return total;
}

boolean smmBaseballZoneHasPriorityTarget(location advLocation, float itemBonus, float meatBonus, float floor) {
	if (advLocation == $location[none] || advLocation.combat_percent <= 0) return false;
	float threshold = max(1.0, floor);
	foreach foe, rate in appearance_rates(advLocation)
		if (foe != $monster[none] && rate > 0
			&& smmBaseballExpectedDropValue(foe, itemBonus, meatBonus) >= threshold)
			return true;
	return false;
}
