// smmDaily: reclaiming expiring daily resources on garbo nobarf days (#729).
//
// On normal Barf days, garbo spends the free Pill Keeper pill, Apriling band
// saxophone charges, Voting Booth free fights, and Clan Photo Booth Sheriff
// free kills (Assert Your Authority) + effects. On garbo nobarf days (Crimbo
// labyrinth, Crimbo map hold, explicit nobarf in smm.daily.garboArgs, or
// Halloween-first), garbo skips Barf Mountain and leaves those expiring daily
// counters unused. This module coordinates reclaiming them cleanly while
// avoiding double-claiming on normal Barf days.

import <smmDailyCore.ash>
import <smmPlannerGate.ash>

int kSmmDNBAssertLimit = 3;
int kSmmDNBPhotoEffectLimit = 3;
int kSmmDNBVoteFreeLimit = 3;

// ---------------------------------------------------------------------------
// 0. nobarf day detection (pure + hook)

boolean smmDNBIsNoBarfDay(boolean labyrinthDay, boolean mapHold, boolean argsNoBarf, boolean halloweenFirst) {
	return labyrinthDay || mapHold || argsNoBarf || halloweenFirst;
}

string smmDNBNoBarfReason(boolean labyrinthDay, boolean mapHold, boolean argsNoBarf, boolean halloweenFirst) {
	if (labyrinthDay) return "Crimbo labyrinth day";
	if (mapHold) return "Crimbo labyrinth map hold";
	if (argsNoBarf) return "nobarf in smm.daily.garboArgs";
	if (halloweenFirst) return "Halloween-first trick-or-treating day";
	return "";
}

string smmDNBNoBarfFn = "";

boolean smmDNBSetNoBarfFn(string fn) {
	smmDNBNoBarfFn = fn;
	return true;
}

string smmDNBNoBarfWhyNow() {
	if (smmDNBNoBarfFn != "") return smmDCallString(smmDNBNoBarfFn);
	return "";
}

boolean smmDNBIsNoBarfNow() {
	return smmDNBNoBarfWhyNow() != "";
}

// ---------------------------------------------------------------------------
// 1. Eight Days a Week Pill Keeper (_freePillKeeperUsed)

// Returns "noncombat" (Sneakisol), "semirare" (Lucky!), or "".
// On normal Barf days (!noBarf), returns "" so garbo keeps its own choice.
string smmDNBPillKeeperChoice(boolean noBarf, boolean owned, boolean freeUsed, boolean canRiftForce,
		float forceValue, boolean hasLuckyEffect, boolean canSpendLucky, float luckyNetValue,
		boolean noncombatForcerPending, boolean plannerAllows) {
	if (!noBarf || !owned || freeUsed || !plannerAllows || noncombatForcerPending || hasLuckyEffect) return "";
	float ncScore = (canRiftForce && forceValue > 0.0) ? forceValue : 0.0;
	float luckyScore = (canSpendLucky && luckyNetValue > 0.0) ? luckyNetValue : 0.0;
	if (ncScore <= 0.0 && luckyScore <= 0.0) return "";
	return ncScore >= luckyScore ? "noncombat" : "semirare";
}

// Extra forced-noncombat charges available on nobarf days (tuba + free Pill Keeper).
int smmDNBExtraForcedNoncombatsLeft(boolean noBarf, boolean hasPayPhone, boolean hasTuba, int tubaUses,
		boolean hasPillKeeper, boolean freePillUsed) {
	if (!noBarf || !hasPayPhone) return 0;
	int left = 0;
	if (hasTuba) left += max(0, 3 - max(0, tubaUses));
	if (hasPillKeeper && !freePillUsed) left += 1;
	return left;
}

int smmDNBExtraForcedNoncombatsLeft() {
	return smmDNBExtraForcedNoncombatsLeft(
		smmDNBIsNoBarfNow(),
		available_amount($item[closed-circuit pay phone]) > 0,
		available_amount($item[Apriling band tuba]) > 0,
		get_property("_aprilBandTubaUses").to_int(),
		available_amount($item[Eight Days a Week Pill Keeper]) > 0,
		get_property("_freePillKeeperUsed").to_boolean());
}

// Usable nobarf Shadow Rift forces remaining for Rufus boss-quest forecasting
// (forcedNcRiftForceComing): counts remaining tuba charges and free Pill Keeper
// Sneakisol only when they will actually be aimed at the Shadow Rift.
int smmDNBUsableRiftForces(boolean noBarf, boolean sober, boolean hasLuckyEffect,
		boolean hasPayPhone, float riftValue, boolean hasTuba, int tubaUses, string pillKeeperChoice) {
	if (!noBarf || !sober || hasLuckyEffect || !hasPayPhone || riftValue <= 0.0) return 0;
	int left = 0;
	if (hasTuba) left += max(0, 3 - max(0, tubaUses));
	if (pillKeeperChoice == "noncombat") left += 1;
	return left;
}

// Apriling band tuba and saxophone are equippable off-hand items; inventory.php?action=aprilplay
// requires the instrument in inventory (item_amount > 0).
boolean smmDNBAprilingPlayNeedsUnequip(int invCount, int eqCount) {
	return invCount <= 0 && eqCount > 0;
}

boolean smmDNBUnequipToInventory(item it) {
	if (item_amount(it) > 0) return true;
	if (equipped_amount(it) <= 0) return false;
	foreach sl in $slots[hat, back, shirt, weapon, off-hand, pants, acc1, acc2, acc3, familiar] {
		if (equipped_item(sl) == it) equip(sl, $item[none]);
	}
	return item_amount(it) > 0;
}

// ---------------------------------------------------------------------------
// 2. Apriling Band instrument choice (_aprilBandInstruments, 0..2)

// Returns up to remainingSlots instrument CLI names ("piccolo", "tuba", "drum", "sax") to acquire.
// - On normal Barf days (!noBarf): preserves existing Barf order (sax, piccolo if Yeti wants, drum).
// - On nobarf days (noBarf): coordinates with #728 (yetiWantsPiccolo) and ranks tuba (3 forced NCs),
//   piccolo (+120 fxp), drum (3 free fights), and sax (3 Lucky! charges only when net-positive and
//   spendable) so an unused saxophone is never picked ahead of tuba/piccolo/drum.
string [int] smmDNBAprilingPicks(boolean noBarf, boolean helmetOwned, int instrumentsUsed,
		boolean hasSax, boolean hasPiccolo, boolean hasTuba, boolean hasDrum,
		boolean yetiWantsPiccolo, float yetiPiccoloValue,
		boolean canRiftForce, float forceValue,
		float drumTotalValue,
		boolean canSpendLucky, float luckyNetValue) {
	string [int] picks;
	if (!helmetOwned) return picks;
	int slots = max(0, 2 - max(0, instrumentsUsed));
	if (slots <= 0) return picks;

	if (!noBarf) {
		if (!hasSax && slots > 0) { picks[count(picks)] = "sax"; slots -= 1; }
		if (yetiWantsPiccolo && !hasPiccolo && slots > 0) { picks[count(picks)] = "piccolo"; slots -= 1; }
		if (!hasDrum && slots > 0) { picks[count(picks)] = "drum"; slots -= 1; }
		return picks;
	}

	string [int] names;
	float [int] scores;
	int [int] order;

	if (yetiWantsPiccolo && !hasPiccolo) {
		int idx = count(names);
		names[idx] = "piccolo";
		scores[idx] = yetiPiccoloValue > 0.0 ? yetiPiccoloValue : 40000.0;
		order[idx] = 0;
	}
	if (!hasTuba && canRiftForce && forceValue > 0.0) {
		int idx = count(names);
		names[idx] = "tuba";
		scores[idx] = 3.0 * forceValue;
		order[idx] = 1;
	}
	if (!hasDrum && drumTotalValue > 0.0) {
		int idx = count(names);
		names[idx] = "drum";
		scores[idx] = drumTotalValue;
		order[idx] = 2;
	}
	if (!hasSax && canSpendLucky && luckyNetValue > 0.0) {
		int idx = count(names);
		names[idx] = "sax";
		scores[idx] = 3.0 * luckyNetValue;
		order[idx] = 3;
	}

	boolean [int] used;
	for s from 1 upto slots {
		int best = -1;
		foreach i, name in names {
			if (used contains i) continue;
			if (best < 0 || scores[i] > scores[best] || (scores[i] == scores[best] && order[i] < order[best]))
				best = i;
		}
		if (best < 0) break;
		used[best] = true;
		picks[count(picks)] = names[best];
	}
	return picks;
}

// ---------------------------------------------------------------------------
// 3. Voting Booth free fights (_voteFreeFights, 3/day)

boolean smmDNBShouldClaimVoteFreeFight(boolean noBarf, boolean voteDue, int voteFreeFights,
		int adventures, boolean overdrunk, boolean inFight, boolean inChoice,
		boolean beatenUp, boolean noncombatForcerPending, boolean hasLuckyEffect) {
	return noBarf && voteDue && voteFreeFights >= 0 && voteFreeFights < kSmmDNBVoteFreeLimit
		&& adventures > 0 && !overdrunk && !inFight && !inChoice
		&& !beatenUp && !noncombatForcerPending && !hasLuckyEffect;
}

string smmDNBVoteFightFn = "";

boolean smmDNBSetVoteFightFn(string fn) {
	smmDNBVoteFightFn = fn;
	return true;
}

boolean smmDNBMaybeClaimVoteFreeFight(string caller) {
	if (smmDNBVoteFightFn == "" || !smmDNBIsNoBarfNow()) return false;
	return call boolean smmDNBVoteFightFn(caller);
}

// ---------------------------------------------------------------------------
// 4. Clan Photo Booth: Assert Your Authority (3/day free kills) + 3rd effect

boolean smmDNBHasPhotoBooth() {
	return available_amount($item[Clan VIP Lounge key]) > 0
		&& get_clan_lounge()[$item[photo booth sized crate]] > 0;
}

int smmDNBAssertRemaining(boolean hasPistol, boolean hasBadge, boolean hasMoustache, int castUsed) {
	if (!hasPistol || !hasBadge || !hasMoustache) return 0;
	return max(0, kSmmDNBAssertLimit - max(0, castUsed));
}

boolean smmDNBAssertAvailable(boolean hasPistol, boolean hasBadge, boolean hasMoustache, int castUsed) {
	return smmDNBAssertRemaining(hasPistol, hasBadge, hasMoustache, castUsed) > 0;
}

boolean smmDNBAssertReady(boolean wornPistol, boolean wornBadge, boolean wornMoustache, int castUsed, boolean hasSkill) {
	return wornPistol && wornBadge && wornMoustache && max(0, castUsed) < kSmmDNBAssertLimit && hasSkill;
}

// Missing Sheriff props to claim on nobarf days only when remaining daily prop
// slots can complete the full 3-piece Sheriff set.
item [int] smmDNBNeededSheriffProps(boolean noBarf, boolean hasPhotoBooth, int propsUsed, int assertUsed,
		boolean hasPistol, boolean hasBadge, boolean hasMoustache) {
	item [int] missing;
	if (!noBarf || !hasPhotoBooth || assertUsed >= kSmmDNBAssertLimit) return missing;
	if (!hasPistol) missing[count(missing)] = $item[Sheriff pistol];
	if (!hasBadge) missing[count(missing)] = $item[Sheriff badge];
	if (!hasMoustache) missing[count(missing)] = $item[Sheriff moustache];
	int propsLeft = max(0, 3 - max(0, propsUsed));
	if (count(missing) == 0 || count(missing) > propsLeft) clear(missing);
	return missing;
}

boolean smmDNBClaimSheriffPropsNow() {
	if (my_id() < 1 || current_round() > 0 || handling_choice()) return false;
	item [int] missing = smmDNBNeededSheriffProps(
		smmDNBIsNoBarfNow(),
		smmDNBHasPhotoBooth(),
		get_property("_photoBoothEquipment").to_int(),
		get_property("_assertYourAuthorityCast").to_int(),
		available_amount($item[Sheriff pistol]) > 0,
		available_amount($item[Sheriff badge]) > 0,
		available_amount($item[Sheriff moustache]) > 0);
	if (count(missing) == 0) return false;
	boolean claimedAny = false;
	foreach i, prop in missing {
		if (current_round() > 0 || handling_choice()) break;
		int before = item_amount(prop);
		try { cli_execute("photobooth item " + prop); }
		finally {
			if (handling_choice() && last_choice() == 1535) run_choice(12);
			if (handling_choice() && last_choice() == 1533) run_choice(6);
		}
		if (item_amount(prop) <= before) break;
		claimedAny = true;
	}
	return claimedAny;
}

// Pure chooser for reclaiming remaining Photo Booth effect charges on nobarf days.
// Never counteracts an active opposing +/-combat effect (Wild and Westy! vs Towering Muscles).
string smmDNBPhotoEffectChoice(boolean noBarf, boolean hasPhotoBooth, int effectsUsed,
		int adventures, boolean plannerAllows, string configured, string mood,
		int wildTurns, int towerTurns, int spaceTurns) {
	if (!noBarf || !hasPhotoBooth || effectsUsed < 0 || effectsUsed >= kSmmDNBPhotoEffectLimit
		|| adventures < 1 || !plannerAllows) return "";
	string cfg = configured.to_lower_case();
	if (cfg == "off") return "";
	if (cfg == "wild") return (towerTurns <= 0 && (wildTurns == 0 || wildTurns < adventures)) ? "wild" : "";
	if (cfg == "tower") return (wildTurns <= 0 && (towerTurns == 0 || towerTurns < adventures)) ? "tower" : "";
	if (cfg == "space") return (spaceTurns == 0 || spaceTurns < adventures) ? "space" : "";

	boolean less = mood.to_lower_case().contains_text("-combat");
	boolean more = mood.to_lower_case().contains_text("+combat");
	if (less && !more && towerTurns <= 0 && wildTurns < adventures) return "wild";
	if (more && !less && wildTurns <= 0 && towerTurns < adventures) return "tower";
	if (spaceTurns == 0 || spaceTurns < adventures) return "space";
	if (wildTurns == 0 && towerTurns <= 0 && !more) return "wild";
	if (wildTurns > 0 && towerTurns <= 0 && !more && wildTurns < adventures) return "wild";
	if (towerTurns > 0 && wildTurns <= 0 && !less && towerTurns < adventures) return "tower";
	return "";
}

boolean smmDNBClaimPhotoEffectsNow() {
	if (my_id() < 1 || current_round() > 0 || handling_choice() || !smmDNBIsNoBarfNow()) return false;
	boolean claimedAny = false;
	for step from 1 upto kSmmDNBPhotoEffectLimit {
		if (current_round() > 0 || handling_choice()) break;
		int used = get_property("_photoBoothEffects").to_int();
		if (used >= kSmmDNBPhotoEffectLimit) break;
		boolean allowed = smmGateUses("photo.effects", 1) > 0;
		string cmd = smmDNBPhotoEffectChoice(
			true,
			smmDNBHasPhotoBooth(),
			used,
			my_adventures(),
			allowed,
			get_property("smm.IR.photoEffect"),
			get_property("currentMood"),
			have_effect($effect[Wild and Westy!]),
			have_effect($effect[Towering Muscles]),
			have_effect($effect[Spaced Out]));
		if (cmd == "") break;
		if (!smmGateMay("photo.effects", "nobarf Photo Booth effect (" + cmd + ")")) break;
		try { cli_execute("photobooth effect " + cmd); }
		finally {
			if (handling_choice() && last_choice() == 1534) run_choice(6);
			if (handling_choice() && last_choice() == 1533) run_choice(6);
		}
		if (get_property("_photoBoothEffects").to_int() <= used) break;
		claimedAny = true;
	}
	return claimedAny;
}
