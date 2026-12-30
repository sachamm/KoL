// smmMeasureClub: casts Club 'Em Back in Time or Across the Battlefield and
// records what each cast returned (#155, #173). The supervised command
// (`measure backtime run`, `measure across run`) and the IoTM route's
// measured club action share this code, so a routine use is measured the same
// way as the first one.
//
// - Back in Time makes a fight free and destroys its Meat and items. It is
//   cast at The Dire Warren: one harmless monster, and no wanderers.
// - Across kills the monster, keeps its loot, then opens choice 1589
//   ("Clubbed 'Em Into..."), which offers the zone's monsters by ID and rolls
//   the chosen one's items. The carrier fight costs its turn.
import <smmIotmSea.ash>
import <smmIotmPeridot.ash>
import <smmMeasure.ash>

int kSmmClubChoice = 1589;
int kSmmClubDaily = 5;
int kSmmClubMeatCap = 1000; // nothing here spends Meat: losing this much means something is wrong

skill smmClubSkill(string kind) { return kind == "club.across" ? to_skill(7582) : kind == "club.backtime" ? to_skill(7584) : $skill[none]; }
string smmClubCounter(string kind) { return kind == "club.across" ? "_clubEmBattlefieldUsed" : "_clubEmTimeUsed"; }
location smmClubZone(string kind) { return kind == "club.across" ? $location[Barf Mountain] : $location[The Dire Warren]; }
int smmClubLeft(string kind) { return max(0, kSmmClubDaily - get_property(smmClubCounter(kind)).to_int()); }

// ---------------------------------------------------------------------------
// The Across menu

// The option number of the form that offers this monster, or 0.
int smmClubOption(string page, monster foe) {
	if (foe.to_int() < 1) return 0;
	matcher forms = create_matcher("(?is)<form\\b.*?</form>", page);
	while (forms.find()) {
		string form = forms.group(0);
		if (smmIRHidden(form, "victim").to_int() == foe.to_int()) return smmIRHidden(form, "option").to_int();
	}
	return 0;
}

boolean [monster] smmClubOffered(string page) {
	boolean [monster] offered;
	matcher forms = create_matcher("(?is)<form\\b.*?</form>", page);
	while (forms.find()) {
		monster foe = smmIRHidden(forms.group(0), "victim").to_int().to_monster();
		if (foe != $monster[none] && smmClubOption(page, foe) > 0) offered[foe] = true;
	}
	return offered;
}

// What one roll of a monster's items should sell for at the given item drop:
// an estimate from the listed drop rates, used only to pick a target.
float smmClubRoll(monster foe, float itemDrop) {
	float total;
	foreach i, drop in item_drops_array(foe) {
		if (drop.type != "" && drop.type != "n" && drop.type != "f") continue; // pickpocket-only, conditional and the like
		float chance = drop.type == "f" ? drop.rate : drop.rate * (1.0 + itemDrop / 100.0);
		total += max(0.0, min(1.0, chance / 100.0)) * smmMeasurePrice(drop.drop);
	}
	return total;
}

// The best roll among the offered monsters; ties go to the lowest ID.
monster smmClubBest(boolean [monster] offered, float itemDrop) {
	monster best; float value = -1;
	foreach foe in offered {
		float roll = smmClubRoll(foe, itemDrop);
		if (roll > value) { best = foe; value = roll; }
	}
	return best;
}

// The monster to choose: the one asked for or nobody; the best roll when none was asked for.
monster smmClubTarget(boolean [monster] offered, monster wanted, float itemDrop) {
	if (wanted == $monster[none]) return smmClubBest(offered, itemDrop);
	return offered contains wanted ? wanted : $monster[none];
}

// Answers the menu that follows an Across kill. Returns the problem, "" when
// the menu was answered. A menu without `wanted` is left open. So is an unknown
// one, and a copy of it is kept, without the session hash.
string smmClubChoose(monster wanted, monster [int] chosen) {
	string page;
	if (choice_follows_fight() || handling_choice()) page = smmIRVisit("choice.php");
	if (!handling_choice()) return "no menu followed the kill";
	boolean [monster] offered = smmClubOffered(page);
	if (last_choice() != kSmmClubChoice || count(offered) == 0) {
		buffer copy;
		copy.append(replace_all(create_matcher("[0-9a-f]{32}", page), ""));
		buffer_to_file(copy, "smm-measure-menu.html");
		return "choice " + last_choice() + " is open and is not the menu expected (" + kSmmClubChoice + "); its page is in data/smm-measure-menu.html";
	}
	monster target = smmClubTarget(offered, wanted, item_drop_modifier());
	if (target == $monster[none]) return "the menu does not offer " + wanted;
	run_choice(smmClubOption(page, target), "victim=" + target.to_int());
	chosen[0] = target;
	return handling_choice() ? "choice " + last_choice() + " stayed open after choosing " + target : "";
}

// ---------------------------------------------------------------------------
// The outfit
//
// Much of what a cast returns comes from the familiar and the gear, so each
// row keeps them, and the route wears the same set again. A setup is
// "familiar,hat,...,familiar item|item drop|Meat drop"; the part before the
// first bar is the gear. Accessories are listed by id: their slots do not matter.

slot [int] kSmmClubSlots = {$slot[hat], $slot[weapon], $slot[off-hand], $slot[shirt], $slot[pants], $slot[back], $slot[acc1], $slot[acc2], $slot[acc3], $slot[familiar]};

string smmClubGearNow() {
	string gear = my_familiar().to_int();
	int [int] accessories;
	foreach sl in $slots[acc1, acc2, acc3] accessories[count(accessories)] = equipped_item(sl).to_int();
	sort accessories by value;
	int next;
	foreach i, sl in kSmmClubSlots {
		if ($slots[acc1, acc2, acc3] contains sl) { gear += "," + accessories[next]; next += 1; }
		else gear += "," + equipped_item(sl).to_int();
	}
	return gear;
}
string smmClubSetupNow() { return smmClubGearNow() + "|" + round(item_drop_modifier()) + "|" + round(meat_drop_modifier()); }
string smmClubGear(string setup) { return setup.contains_text("|") ? setup.substring(0, setup.index_of("|")) : setup; }

// The casts made in one set of gear.
SmmMeasureUse [string] smmClubRows(SmmMeasureUse [string] rows, string kind, string gear) {
	SmmMeasureUse [string] same;
	foreach key, use in rows if (use.kind == kind && gear != "" && smmClubGear(use.setup) == gear) same[key] = use;
	return same;
}

boolean smmClubCanWear(string gear) {
	string [int] ids = gear.split_string(",");
	if (count(ids) != count(kSmmClubSlots) + 1) return false;
	familiar companion = ids[0].to_int().to_familiar();
	if (companion != $familiar[none] && !have_familiar(companion)) return false;
	int [item] needed;
	foreach i, id in ids if (i > 0 && id.to_int() > 0) needed[id.to_int().to_item()] += 1;
	foreach it, copies in needed if (available_amount(it) < copies || (it.to_slot() != $slot[familiar] && !can_equip(it))) return false;
	return true;
}

// The accessory slots to change, and to what, so that `wanted` ends up worn.
// What is already on stays in its slot.
item [slot] smmClubAccessorySwaps(item [slot] worn, item [int] wanted) {
	int [item] missing;
	foreach i, it in wanted if (it != $item[none]) missing[it] += 1;
	boolean [slot] open;
	foreach sl in $slots[acc1, acc2, acc3] {
		if (missing[worn[sl]] > 0) missing[worn[sl]] -= 1;
		else open[sl] = true;
	}
	item [slot] swaps;
	foreach sl in open {
		item next = $item[none];
		foreach it, copies in missing if (next == $item[none] && copies > 0) next = it;
		if (next != $item[none]) missing[next] -= 1;
		if (worn[sl] != next) swaps[sl] = next;
	}
	return swaps;
}

boolean smmClubPut(slot sl, item it) {
	if (equipped_item(sl) == it) return true;
	return (it == $item[none] || smmIROwnedRetrieve(1, it)) && equip(sl, it);
}

// Puts the recorded gear on, from what is owned. The caller restores the old outfit.
boolean smmClubWear(string gear) {
	if (!smmClubCanWear(gear)) return false;
	string [int] ids = gear.split_string(",");
	familiar companion = ids[0].to_int().to_familiar();
	item [slot] target; item [int] accessories; item [slot] worn; boolean [item] needed;
	foreach i, sl in kSmmClubSlots {
		item it = ids[i + 1].to_int().to_item();
		if (it != $item[none]) needed[it] = true;
		if ($slots[acc1, acc2, acc3] contains sl) { accessories[count(accessories)] = it; worn[sl] = equipped_item(sl); }
		else target[sl] = it;
	}
	// Free what has to move to another slot, or off the familiar that leaves.
	foreach sl, it in target {
		if ((needed contains equipped_item(sl)) && (equipped_item(sl) != it || (sl == $slot[familiar] && my_familiar() != companion))) equip(sl, $item[none]);
	}
	if (my_familiar() != companion) use_familiar(companion);
	foreach sl, it in target smmClubPut(sl, it);
	foreach sl, it in smmClubAccessorySwaps(worn, accessories) smmClubPut(sl, it);
	return smmClubGearNow() == gear;
}

// Whether the bonuses are within 10% of the mean of the casts recent enough to count.
boolean smmClubBonusesHold(SmmMeasureUse [string] rows, int now, int ageDays, float itemDrop, float meatDrop) {
	int n; float items; float meat;
	foreach key, use in rows {
		string [int] parts = use.setup.split_string("\\|");
		if (now - use.at > ageDays * 86400 || count(parts) != 3) continue;
		n += 1; items += parts[1].to_float(); meat += parts[2].to_float();
	}
	if (n < 1) return false;
	items /= n; meat /= n;
	return itemDrop >= items - max(items, -items) * 0.1 && meatDrop >= meat - max(meat, -meat) * 0.1;
}

// ---------------------------------------------------------------------------
// One cast

boolean smmClubOpen() { return current_round() > 0 || handling_choice() || choice_follows_fight() || in_multi_fight(); }

// The casts of `wanted` that the day, other tasks' reservations and, for
// Across, the adventures left allow.
int smmClubAllowed(string kind, int wanted) {
	int casts = min(wanted, smmClubLeft(kind));
	if (casts > 0) casts = min(casts, smmRPAllowedSkillUses(smmClubSkill(kind), casts));
	return max(0, kind == "club.across" ? min(casts, my_adventures()) : casts);
}

// Why this monster should not be clubbed; "" when it is fine.
string smmClubFoeProblem(monster foe, boolean [monster] here) {
	if (foe == $monster[none]) return "an unknown monster";
	if (!(here contains foe)) return "a wanderer";
	if (foe.boss || !foe.copyable || foe.attributes.contains_text("NOINSTAKILL") || (gkNoInstaKillMonsters contains foe)) return "immune to instant kills";
	return "";
}

// What changed over one cast. Items can go down as well as up; effects count
// only what was gained.
SmmMeasureUse smmClubReceipt(int [item] bagBefore, int [item] bagAfter, int [effect] buffsBefore, int [effect] buffsAfter) {
	SmmMeasureUse use;
	int [int] items; int [int] effects;
	foreach it, quantity in bagAfter if (quantity != bagBefore[it]) items[it.to_int()] = quantity - bagBefore[it];
	foreach it, quantity in bagBefore if (!(bagAfter contains it)) items[it.to_int()] = -quantity;
	foreach buff, turns in buffsAfter if (turns > buffsBefore[buff]) effects[buff.to_int()] = turns - buffsBefore[buff];
	use.items = smmMeasurePack(items);
	use.effects = smmMeasurePack(effects);
	return use;
}

// Why a cast cannot start now; "" when it can.
string smmClubProblem(string kind, location zone) {
	item club = $item[legendary seal-clubbing club];
	skill sk = smmClubSkill(kind);
	if (my_id().to_int() < 1) return "log in first";
	if (sk == $skill[none] || zone == $location[none]) return "unknown skill or zone";
	if (smmClubOpen()) return "finish the open fight or choice first";
	if (available_amount(club) < 1 || !can_equip(club)) return "the legendary seal-clubbing club is not at hand or cannot be worn";
	if (smmClubLeft(kind) < 1) return "all " + kSmmClubDaily + " casts are used today";
	if (my_inebriety() > inebriety_limit()) return "too drunk to adventure";
	if (my_adventures() < 1) return "no adventures left (a free fight needs one too)";
	if (have_effect($effect[Beaten Up]) > 0) return "Beaten Up";
	if (have_effect($effect[Lucky!]) > 0) return "Lucky! would be spent on this fight";
	if (get_property("noncombatForcers") != "") return "a forced noncombat is waiting";
	// Only Barf Mountain can meet a waiting copy; The Dire Warren has no wanderers.
	if (get_property("clubEmNextWeekMonster") != "" && (kind == "club.across" || get_property("smm.IR.clubPendingReview") != "")) return "a Next Week copy still has to be resolved";
	if (my_familiar() == $familiar[Sword of S Words]) return "the Sword of S Words would replace the monster's loot";
	if (!smmDailyHpHealthy(my_hp(), my_maxhp())) return "HP is under " + smmDailyHealthyHpFloor(my_maxhp());
	if (smmIRMPAvailable() < mp_cost(sk)) return "not enough MP above the reserve";
	if (smmRPAllowedSkillUses(sk, 1) < 1) return "the casts are reserved for another task";
	if (!can_adventure(zone) || !smmIRWaterReady(zone)) return zone + " is not open to you now";
	return "";
}

record SmmClubCast {
	boolean used;   // the daily use was spent
	string problem; // why to stop; "" to go on
};

SmmClubCast smmClubCastOnce(string kind, location zone, monster wanted, string source) {
	SmmClubCast result;
	skill sk = smmClubSkill(kind);
	int used = get_property(smmClubCounter(kind)).to_int();
	int turns = my_turncount(); int meat = my_meat(); int mp = mp_cost(sk);
	int [item] bag = get_inventory(); int [effect] buffs = my_effects(); string setup = smmClubSetupNow();
	// Straight to the zone: adv1 would run the pre-adventure script and automate choices.
	smmIRVisit("adventure.php?snarfblat=" + zone.to_int());
	// Whatever these two give is not part of the cast: come back with a clean start.
	if (handling_choice() && last_choice() == 1562 && smmMobiusHandle()) return result;
	if (handling_choice() && last_choice() == 1557) { // Peridot of Peril: "I choose peace"
		run_choice(2, false);
		if (current_round() < 1 && !handling_choice()) return result;
	}
	if (handling_choice()) {
		int choice = last_choice();
		if (smmIRChoiceConfigured(choice, get_property("choiceAdventure" + choice))) {
			run_choice(-1);
			if (current_round() > 0) run_combat();
		}
		if (smmClubOpen()) result.problem = "choice " + choice + " is open and has no setting to answer it";
		return result;
	}
	if (current_round() < 1) { result.problem = "no fight started in " + zone; return result; }

	monster foe = last_monster();
	string unfit = smmClubFoeProblem(foe, get_location_monsters(zone));
	if (unfit != "") {
		print("measure: met " + foe + " (" + unfit + "); fighting it normally, without the skill.", "orange");
		run_combat();
		if (smmClubOpen()) result.problem = "the fight with " + foe + " did not finish";
		return result;
	}
	string page = executeScript("skill " + sk.to_int() + ";");
	result.used = get_property(smmClubCounter(kind)).to_int() == used + 1;
	boolean won = isWinPage(page) && current_round() == 0;
	if (current_round() > 0) run_combat(); // never leave the fight open
	if (!result.used || !won) { result.problem = sk + " did not end the fight with " + foe + " as a win"; return result; }

	monster [int] chosen;
	if (kind == "club.across") result.problem = smmClubChoose(wanted, chosen);
	if (result.problem != "") return result;
	if (smmClubOpen()) { result.problem = "another encounter followed"; return result; }

	SmmMeasureUse use = smmClubReceipt(bag, get_inventory(), buffs, my_effects());
	use.kind = kind; use.option = (kind == "club.across" ? chosen[0] : foe).to_string(); use.place = zone;
	use.day = smmGameDate(); use.at = now_to_int() / 1000;
	use.turns = max(0, my_turncount() - turns); use.meat = my_meat() - meat; use.mp = mp; use.source = source; use.setup = setup;
	SmmMeasureUse [string] fresh;
	fresh[kind + "." + use.day + "." + my_ascensions() + "." + (used + 1)] = use;
	print("measure: " + sk + " on " + foe + (kind == "club.across" ? ", then " + chosen[0] : "") + ": " + use.turns + " turns, " + use.meat + " Meat, items worth "
		+ round(smmMeasureUseValue(use, 0) - use.meat) + " Meat.", "blue");
	if (smmMeasureAdd(fresh, use.at) != 1) result.problem = "the receipt could not be saved";
	else if (have_effect($effect[Beaten Up]) > 0) result.problem = "Beaten Up";
	else if (kind == "club.backtime" && use.turns > 0) result.problem = "the free fight used a turn";
	return result;
}

// Up to `casts` casts, in the present outfit when `gear` is "". Given the gear of
// earlier casts, it wears that and, for Across, wants about the same bonuses as
// those of the last `ageDays` days.
// The caller saves and restores the outfit and auto-attack. Returns why it stopped early, or "" when all were cast.
string smmClubCasts(string kind, int casts, location zone, monster wanted, string gear, int ageDays, string source) {
	int turns = my_turncount(); int meat = my_meat();
	int turnCap = kind == "club.across" ? casts : 0;
	int done; int entries;
	if (gear != "") {
		string early = smmClubProblem(kind, zone);
		if (early != "") return early;
		if (!smmClubWear(gear)) return "the outfit the casts were measured in is not at hand";
		if (kind == "club.across" && !smmClubBonusesHold(smmClubRows(smmMeasureLoad(), kind, gear), now_to_int() / 1000, ageDays, item_drop_modifier(), meat_drop_modifier()))
			return "the item or Meat bonus is well below the measured one";
	}
	while (done < casts) {
		string problem = smmClubProblem(kind, zone);
		if (problem != "") return problem;
		// The skills exist only while the club is in hand.
		if (!smmIREquip($item[legendary seal-clubbing club]) || equipped_item($slot[weapon]) != $item[legendary seal-clubbing club]
			|| !have_skill(smmClubSkill(kind))) return "could not wield the club";
		if (entries >= casts + 2) return "too many other encounters";
		if (turnCap > 0 && my_turncount() - turns >= turnCap) return "the limit of " + turnCap + " turns is reached";
		entries += 1;
		SmmClubCast cast = smmClubCastOnce(kind, zone, wanted, source);
		if (cast.used) done += 1;
		if (cast.problem != "") return cast.problem;
		if (my_turncount() - turns > turnCap) return (my_turncount() - turns) + " turns used, over the limit of " + turnCap;
		if (meat - my_meat() > kSmmClubMeatCap) return "Meat fell by more than " + kSmmClubMeatCap;
	}
	return "";
}

// The mean of recent casts in one set of gear, after turns, when the evidence
// says it is a gain; otherwise 0 and the route leaves the skill alone.
float smmClubForecast(SmmMeasureUse [string] rows, string kind, string gear, int now, int ageDays, float turnValue) {
	SmmMeasureStats stats = smmMeasureStatsFor(smmClubRows(rows, kind, gear), kind, "", smmClubZone(kind).to_string(), now, ageDays, turnValue);
	return stats.enough && stats.low > 0 ? stats.mean : 0.0;
}

// Every set of gear the skill was cast in.
boolean [string] smmClubGears(SmmMeasureUse [string] rows, string kind) {
	boolean [string] gears;
	foreach key, use in rows if (use.kind == kind && use.setup != "") gears[smmClubGear(use.setup)] = true;
	return gears;
}
