// Offline tests for scripts/smmMeasureClub.ash (#155, #173): the Across menu,
// the carrier rules, the receipt, and the refusals. Nothing here adventures.
// The menu markup follows KoLmafia's MAPPED_MONSTER_PATTERN for choice 1589.
import <smmIotmRoute.ash>

int checks; int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL smmMeasureClubTest: " + why, "red"); } }

string menuForm(monster foe, string option) {
	return "<form action=\"choice.php\" method=\"post\"><input type=\"hidden\" name=\"pwd\" value=\"0123456789abcdef0123456789abcdef\" />"
		+ "<input type=\"hidden\" name=\"whichchoice\" value=\"1589\" />" + (option == "" ? "" : "<input type=\"hidden\" name=\"option\" value=\"" + option + "\" />")
		+ "<input type=\"hidden\" name=\"victim\" value=\"" + foe.to_int() + "\" /> <input type=\"submit\" class=\"button\" value=\"some monster\" /></form>";
}

string kGear = "0,0,11792,0,0,0,0,0,0,0,0";

SmmMeasureUse cast(int at, int meat, int turns) {
	SmmMeasureUse use;
	use.kind = "club.backtime"; use.option = "fluffy bunny"; use.place = $location[The Dire Warren]; use.day = "20261224";
	use.at = at; use.meat = meat; use.turns = turns; use.source = "fixture"; use.setup = kGear + "|100|500";
	return use;
}

void main() {
	monster angry = $monster[angry tourist]; monster garbage = $monster[garbage tourist]; monster bunny = $monster[fluffy bunny];
	check(smmClubSkill("club.backtime") == to_skill(7584) && smmClubSkill("club.across") == to_skill(7582) && smmClubSkill("club.nextweek") == $skill[none],
		"only the two measured skills are castable here");
	check($location[The Dire Warren].combat_percent == 100 && !$location[The Dire Warren].wanderers && get_location_monsters($location[The Dire Warren]) contains bunny,
		"the Back in Time zone is all combat, without wanderers");

	string page = menuForm(angry, "1") + "\n" + menuForm(garbage, "1");
	check(smmClubOption(page, angry) == 1 && smmClubOption(page, garbage) == 1 && smmClubOption(page, bunny) == 0 && smmClubOption(page, $monster[none]) == 0,
		"the menu gives the option of an offered monster only");
	boolean [monster] offered = smmClubOffered(page);
	check(count(offered) == 2 && offered contains angry && offered contains garbage, "every offered monster is read by its ID");
	check(count(smmClubOffered(menuForm(angry, ""))) == 0 && count(smmClubOffered("<form><input name=option value=1><input type=submit value=\"angry tourist\"></form>")) == 0
		&& count(smmClubOffered("")) == 0, "a form without an option or a monster ID is not a recognised menu");

	smmMeasureTestMode = true;
	foreach i, drop in item_drops_array(garbage) smmMeasureTestPrices[drop.drop] = 1000;
	float low = smmClubRoll(garbage, 0);
	check(low > 0 && smmClubRoll(garbage, 100) > low && smmClubRoll(angry, 0) < low, "a roll is worth more with more item drop: " + low);
	check(smmClubBest(offered, 0) == garbage, "the best roll is chosen, not the first form");
	check(smmClubTarget(offered, $monster[none], 0) == garbage && smmClubTarget(offered, angry, 0) == angry && smmClubTarget(offered, bunny, 0) == $monster[none],
		"a monster asked for is chosen or nothing is; only an open request takes the best roll");
	check(smmClubRoll(garbage, -300) == 0, "a large item drop penalty is worth nothing, not less");
	boolean [monster] nobody;
	check(smmClubBest(nobody, 0) == $monster[none], "nothing offered, nothing chosen");

	boolean [monster] here = get_location_monsters($location[Barf Mountain]);
	check(smmClubFoeProblem(angry, here) == "" && smmClubFoeProblem(bunny, here) == "a wanderer" && smmClubFoeProblem($monster[none], here) != "",
		"only the zone's own monsters are clubbed");
	monster immune;
	foreach foe in $monsters[] if (!foe.boss && foe.copyable && foe.attributes.contains_text("NOINSTAKILL")) { immune = foe; break; }
	here[immune] = true;
	check(immune != $monster[none] && smmClubFoeProblem(immune, here) == "immune to instant kills", "a monster immune to instant kills is not clubbed");

	int [item] before; int [item] after; int [effect] buffs; int [effect] buffsAfter;
	before[$item[clock]] = 1; before[$item[yam]] = 2; before[$item[seal tooth]] = 1;
	after[$item[clock]] = 3; after[$item[yam]] = 1;
	buffs[$effect[Older than You Look]] = 10; buffsAfter[$effect[Older than You Look]] = 9; buffsAfter[$effect[Vessel of Magic]] = 5;
	SmmMeasureUse use = smmClubReceipt(before, after, buffs, buffsAfter);
	int [int] items; smmMeasureAmounts(use.items, items);
	check(count(items) == 3 && items[$item[clock].to_int()] == 2 && items[$item[yam].to_int()] == -1 && items[$item[seal tooth].to_int()] == -1, "the receipt has gains and losses: " + use.items);
	check(use.effects == $effect[Vessel of Magic].to_int() + "=5", "an effect that ran down is not a reward: " + use.effects);

	int now = 1800000000;
	SmmMeasureUse [string] rows;
	for i from 1 to 4 rows["r" + i] = cast(now - i, 800 + i, 0);
	check(smmClubForecast(rows, "club.backtime", kGear, now, 30, 4500) == 0, "four casts do not start routine use");
	rows["r5"] = cast(now - 5, 805, 0);
	check(smmClubForecast(rows, "club.backtime", kGear, now, 30, 4500) == 803, "five clear gains do: " + smmClubForecast(rows, "club.backtime", kGear, now, 30, 4500));
	check(smmClubForecast(rows, "club.backtime", kGear, now + 31 * 86400, 30, 4500) == 0 && smmClubForecast(rows, "club.across", kGear, now, 30, 4500) == 0, "old casts and the other skill do not");
	string other = "0,0,11792,1,0,0,0,0,0,0,0";
	check(smmClubForecast(rows, "club.backtime", other, now, 30, 4500) == 0 && smmClubForecast(rows, "club.backtime", "", now, 30, 4500) == 0, "casts in one set of gear say nothing about another");
	rows["r5"].setup = other + "|100|500";
	check(smmClubForecast(rows, "club.backtime", kGear, now, 30, 4500) == 0 && count(smmClubGears(rows, "club.backtime")) == 2, "casts in different gear are not added together");
	rows["r5"].setup = kGear + "|100|500";
	check(smmClubBonusesHold(rows, now, 30, 95, 460) && !smmClubBonusesHold(rows, now, 30, 80, 500) && !smmClubBonusesHold(rows, now, 30, 100, 400), "bonuses well below the measured ones do not hold");
	rows["old"] = cast(now - 31 * 86400, 800, 0); rows["old"].setup = kGear + "|0|0";
	rows["r5"].setup = kGear + "|50|250";
	check(!smmClubBonusesHold(rows, now, 30, 50, 250) && smmClubBonusesHold(rows, now, 30, 82, 410), "neither an expired cast nor one weak one lowers the bar: the recent mean sets it");
	check(!smmClubBonusesHold(rows, now + 31 * 86400, 30, 900, 900), "without recent casts there is nothing to hold");
	remove rows["old"]; rows["r5"].setup = kGear + "|100|500";
	for i from 1 to 5 rows["r" + i].turns = 1;
	check(smmClubForecast(rows, "club.backtime", kGear, now, 30, 4500) == 0, "casts that cost more than they return are left alone");

	check(smmClubAllowed("club.backtime", 3) <= 3 && smmClubAllowed("club.backtime", 9) <= 5 && smmClubAllowed("club.across", 5) == 0, "casts stay within the request, the day and, for Across, the adventures left");
	check(smmClubProblem("club.backtime", $location[The Dire Warren]) == "log in first", "logged out, nothing starts");
	check(count(smmClubGearNow().split_string(",")) == 11 && smmClubGear(smmClubSetupNow()) == smmClubGearNow() && smmClubCanWear(smmClubGearNow()), "the gear worn now is recorded in full and can be worn");
	check(!smmClubCanWear(kGear) && !smmClubCanWear("1,2") && !smmClubCanWear(""), "gear that is not owned, or a cut-off record, is refused");
	item a = $item[ring of conflict]; item b = $item[astral mask]; item c = $item[seal tooth]; item nothing = $item[none];
	item [slot] worn = item [slot] {$slot[acc1]: b, $slot[acc2]: a, $slot[acc3]: nothing};
	check(count(smmClubAccessorySwaps(worn, item [int] {nothing, a, b})) == 0, "accessories that only changed places stay where they are");
	item [slot] swaps = smmClubAccessorySwaps(worn, item [int] {a, a, c});
	check(count(swaps) == 2 && !(swaps contains $slot[acc2]) && ((swaps[$slot[acc1]] == a && swaps[$slot[acc3]] == c) || (swaps[$slot[acc1]] == c && swaps[$slot[acc3]] == a)), "only what is missing is put on, copies included");
	swaps = smmClubAccessorySwaps(worn, item [int] {nothing, nothing, a});
	check(count(swaps) == 1 && (swaps contains $slot[acc1]) && swaps[$slot[acc1]] == nothing, "an accessory that was not worn comes off");
	SmmIRWork work; work.kind = "club.measured"; work.counter = "club.backtime"; work.option = 5; work.zone = $location[The Dire Warren];
	check(!smmIRClubDispatch(work), "the route's measured action refuses while logged out");

	if (failures == 0) print("PASS smmMeasureClubTest: " + checks + " checks");
	else print("FAILED smmMeasureClubTest: " + failures + " of " + checks);
}
