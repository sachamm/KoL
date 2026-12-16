import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }
void main() {
	// chicken vapor: 5 adventures at 4,500 are worth 22,500
	float [string] costs;
	costs["owned"] = 18000;
	costs["rubies"] = 9000;
	costs["mall"] = 20000;
	check(smmDCVaporWay(costs, 4500) == "rubies", "the cheapest way under 5 turns wins");
	costs["rubies"] = -1;
	check(smmDCVaporWay(costs, 4500) == "owned", "a way that is not available (-1) is skipped");
	costs["owned"] = -1;
	check(smmDCVaporWay(costs, 4500) == "mall", "the mall at the price cap is the last way");
	costs["mall"] = 22500;
	check(smmDCVaporWay(costs, 4500) == "", "a vapor that costs as much as its 5 adventures is not bought");
	check(smmDCVaporWay(costs, 5000) == "mall", "the comparison follows the turn value");
	costs["mall"] = 0;
	check(smmDCVaporWay(costs, 4500) == "mall", "a free way is taken");
	costs["owned"] = 9000;
	costs["rubies"] = 9000;
	costs["mall"] = 9000;
	check(smmDCVaporWay(costs, 4500) == "owned", "a tie keeps the owned copy before the rubies and the mall");
	remove costs["owned"];
	check(smmDCVaporWay(costs, 4500) == "rubies", "and the rubies before the mall");
	float [string] none;
	check(smmDCVaporWay(none, 4500) == "", "no way at all: no vapor");
	check(smmDCVaporWay(costs, -1) == "", "a negative turn value buys nothing");

	check(smmDCVaporBlock(false, true, false, false) != "", "an old KoLmafia that does not know the vapor does nothing");
	check(smmDCVaporBlock(true, false, false, false) != "", "the setting turns it off");
	check(smmDCVaporBlock(true, true, true, false) != "", "KoLmafia's _chickenVaporUsed stops a second use");
	check(smmDCVaporBlock(true, true, false, true) != "", "so does the task's own mark (no vapor today was decided)");
	check(smmDCVaporBlock(true, true, false, false) == "", "otherwise it is ready");

	string [string] books = smmDCGrimoires();
	check(count(books) == 7 && books["Grimoire of Wrath"] == "Wrath Enthusiast", "seven sin grimoires, Wrath teaches Wrath Enthusiast");
	check(smmDCGrimoireBlock(false, false, 1, 1) != "", "a book this KoLmafia does not know is skipped");
	check(smmDCGrimoireBlock(true, true, 1, 1) != "", "a known skill is not read again");
	check(smmDCGrimoireBlock(true, false, 0, 0) != "", "nothing owned, nothing read");
	check(smmDCGrimoireBlock(true, false, 2, 0) != "", "copies the Museum keeps are not read");
	check(smmDCGrimoireBlock(true, false, 2, 1) == "", "a spare copy is read");

	// exact names only: the pinned pre-Crimbo KoLmafia knows none of these, and
	// a fuzzy match must not stand in for them
	check(smmDCItem("chicken vapor") == $item[none] && smmDCItem("Hell ruby") == $item[none], "Crimbo 2026 items are unknown to the pinned KoLmafia");
	foreach name, skillName in books
		check(smmDCItem(name) == $item[none] && smmDCSkill(skillName) == $skill[none], name + " and " + skillName + " match nothing older");
	check(smmDCItem("seal-clubbing club") == $item[seal-clubbing club], "a known name still resolves");
	check(smmDCItem("seal-clubbing") == $item[none], "a partial name does not");
	check(smmDCVaporReady() != "" && smmDCGrimoiresReady() != "", "offline both tasks say why they wait");

	// the tasks: free actions in phase 2, after the deeds, on in the plan profile only
	SmmDTask vapor = smmDTasks[smmDTaskIndex["crimbo.vapor"]];
	SmmDTask grimoires = smmDTasks[smmDTaskIndex["crimbo.grimoires"]];
	check(vapor.phase == 2 && smmDTaskIndex["crimbo.vapor"] == smmDTaskIndex["deeds"] + 1, "crimbo.vapor runs right after the deeds, before garbo");
	check(grimoires.phase == 2 && smmDTaskIndex["crimbo.grimoires"] == smmDTaskIndex["crimbo.vapor"] + 1, "crimbo.grimoires runs after it");
	check(!smmDSpendsTurns(vapor) && !smmDSpendsTurns(grimoires), "neither spends turns");
	check(vapor.mode_plan == "on" && vapor.mode_legacy == "off" && grimoires.mode_plan == "on" && grimoires.mode_legacy == "off", "on in the plan profile only");
	check(smmDSettingBool("crimboVapor") && smmDSettingBool("crimboGrimoires"), "both settings default to true");
	if (failures == 0) print("PASS smmDailyCrimboTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboTest: " + failures + " of " + checks);
}
