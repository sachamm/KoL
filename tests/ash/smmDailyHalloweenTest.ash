import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }
boolean near(float a, float b) { return a - b < 0.01 && b - a < 0.01; }
void main() {
	// garbo's and freecandy's model, with 2026-12-16 prices: Ceramic Suit, Tot
	float ceramic = smmDHBlockValue(5000, true, 100000, 4650);
	check(near(ceramic, 47720), "a Ceramic Suit block with the Tot is 3 x 5,000 x 1.6 + 100,000 / 5 + 0.8 x 4,650");
	check(near(smmDHBlockValue(5000, false, 100000, 4650), 35000), "without the Tot there is no doubling and no Prunets");
	check(near(smmDHBlockValue(0, true, 0, 0), 0), "nothing to sell is worth nothing");

	check(smmDHBlock(false, 40, "Ceramic Suit", ceramic, 4500) == "not Halloween today", "nothing happens on other days");
	check(smmDHBlock(true, 0, "Ceramic Suit", ceramic, 4500) != "", "0 blocks turns it off");
	check(smmDHBlock(true, 40, "", ceramic, 4500) != "", "no outfit, no trick-or-treating");
	check(smmDHBlock(true, 40, "Ceramic Suit", ceramic, 4500) == "", "a block worth more than five turns is done");
	check(smmDHBlock(true, 40, "Ceramic Suit", 22500, 4500) != "", "a block worth exactly five turns is not");
	check(smmDHBlock(true, 40, "Ceramic Suit", 22500, 4000) == "", "the comparison follows the turn value");

	// garbo keeps 75 turns (and garboLeaveTurns 10), the rest go to blocks
	check(smmDHGarboLeave(true, "", 1000, 600, 10, 75) == 515, "garbo leaves all but its own turns and garboLeaveTurns");
	check(smmDHGarboLeave(true, "", 40, 600, 10, 75) == 200, "the block cap limits what garbo leaves");
	check(smmDHGarboLeave(true, "", 1000, 60, 10, 75) == 0, "a short day leaves garbo every adventure");
	check(smmDHGarboLeave(false, "", 1000, 600, 10, 75) == 0, "a halloween task that is off or done leaves garbo every adventure");
	check(smmDHGarboLeave(true, "not Halloween today", 1000, 600, 10, 75) == 0, "other days leave garbo every adventure");
	check(smmDHGarboLeave(true, "", -3, 600, 10, 75) == 0, "a negative setting leaves nothing");
	check(smmDHGarboLeave(true, "", 1000, 600, 10, -5) == 590, "a negative garbo share counts as 0");

	check(smmDHSpendDownBlocks(120, 100) == 4, "spend-down reaches the stop point exactly");
	check(smmDHSpendDownBlocks(103, 100) == 1, "or goes up to 4 under it, never stays over");
	check(smmDHSpendDownBlocks(100, 100) == 0 && smmDHSpendDownBlocks(50, 100) == 0, "at or under the stop point: nothing");
	check(smmDHSpendDownBlocks(7, -3) == 1, "a negative stop point is 0, and 7 adventures pay for 1 block");
	check(smmDHSpendDownBlocks(3, 0) == 0, "under 5 adventures buy no block: garbo spends them");
	check(smmDHSpendDownBlocks(12, 0) == 2, "a low stop point: the blocks the adventures pay for, the rest to garbo");

	check(smmDHDietArgs("", 47720, true, true) == " value=9544 sinkvalue=9544", "the diet and the nightcap plan with a block's value per adventure");
	check(smmDHDietArgs("not Halloween today", 47720, true, true) == "", "other days the diet keeps its own value");
	check(smmDHDietArgs("", 47720, false, true) == " sinkvalue=9544", "halloween off (or legacy): the day keeps its value, the leftover pass still sets the sink");
	check(smmDHDietArgs("", 47720, true, false) == " value=9544", "leftover pass off: the nightcap keeps the usual sink");
	check(smmDHDietArgs("", 47720, false, false) == "", "both off: nothing changes");
	check(smmDTDietCommand("finish" + smmDHDietArgs("", 47720, true, true)) == "call diet.ash finish value=9544 sinkvalue=9544 yes", "diet.ash gets them before yes");

	// the task modes gate the diet value and the spend-downs (configured mode, not pending)
	smmDTestMode = true;
	smmDSet("smm.daily.profile", "plan");
	check(smmDHDayOn() && smmDHSinkOn(), "plan profile: both on");
	smmDSet("smm.daily.task.halloween", "dry");
	check(!smmDHDayOn(), "halloween dry: no Halloween diet value or spend-down");
	smmDSet("smm.daily.task.halloween", "off");
	check(!smmDHDayOn(), "halloween off: none either");
	smmDSet("smm.daily.task.halloween", "");
	smmDSet("smm.daily.halloweenLeftover", "false");
	check(!smmDHSinkOn(), "halloweenLeftover false: no Halloween sink value");
	smmDSet("smm.daily.halloweenLeftover", "");
	smmDSet("smm.daily.profile", "legacy");
	check(!smmDHDayOn() && !smmDHSinkOn(), "legacy profile: both off");
	smmDSet("smm.daily.profile", "");
	smmDTestMode = false;

	check(smmDHLeftoverBlocks(0) == 0 && smmDHLeftoverBlocks(4) == 0, "fewer than 5 adventures buy no block");
	check(smmDHLeftoverBlocks(23) == 4, "leftover adventures buy whole blocks");
	check(smmDHLeftoverBlocks(-5) == 0, "a negative count buys nothing");

	check(smmDHFreecandyCommand(12, "Ceramic Suit") == "freecandy 12 treatOutfit=\"Ceramic Suit\"", "freecandy is told the outfit the block was valued in");
	check(smmDHFreecandyCommand(3, "") == "freecandy 3", "no outfit: freecandy picks its own");

	int [int] houses = smmDHTreatHouses("LDLlSdDLLddL");
	check(count(houses) == 6 && houses[0] == 0 && houses[2] == 4 && houses[5] == 11, "lit and star houses still unvisited are treated, dark and visited ones are not");
	check(count(smmDHTreatHouses("")) == 0 && count(smmDHTreatHouses("ldsDDd")) == 0, "an empty or treated block has nothing left");

	check(smmDTHalloweenReadyFrom("garbo has not finished today", "on", "") != "", "halloween waits for garbo");
	check(smmDTHalloweenReadyFrom("garbo has not finished today", "dry", "") != "", "and for a garbo left dry to run by hand");
	check(smmDTHalloweenReadyFrom("garbo has not finished today", "off", "") == "", "garbo off for the day: nothing to wait for");
	check(smmDTHalloweenReadyFrom("", "on", "not Halloween today") == "not Halloween today", "after garbo its own check decides");

	SmmDTask garbo = smmDTasks[smmDTaskIndex["garbo"]];
	SmmDTask halloween = smmDTasks[smmDTaskIndex["halloween"]];
	SmmDTask leftover = smmDTasks[smmDTaskIndex["halloween.leftover"]];
	check(halloween.phase == 5 && smmDTaskIndex["halloween"] == smmDTaskIndex["garbo"] + 2 && smmDTaskIndex["crimbo.labyrinth"] == smmDTaskIndex["garbo"] + 1, "the halloween task runs right after garbo and the labyrinth, which spends only the turns garbo left for it");
	check(smmDSpendsTurns(halloween) && halloween.done_fn == "smmDHDone", "it spends turns and has its own done-test");
	check(halloween.mode_plan == "on" && halloween.mode_legacy == "off", "on in the plan profile only");
	check(leftover.phase == 6 && smmDTaskIndex["halloween.leftover"] == smmDTaskIndex["goodnight.adv.excess"] - 1, "the leftover pass runs just before the excess sink");
	check(smmDTaskIndex["halloween.leftover"] > smmDTaskIndex["goodnight.adv.daycare"] && smmDTaskIndex["halloween.leftover"] > smmDTaskIndex["goodnight.adv.locket"], "after the fixed overdrunk fights");
	check(!smmDSpendsTurns(leftover), "the leftover pass is overdrunk, like the other good-night turns");
	check(smmDSettingInt("halloweenBlocks") == 1000 && smmDSettingInt("halloweenGarboTurns") == 75 && smmDSettingBool("halloweenLeftover"), "defaults: 1,000 blocks, garbo keeps 75, leftover on");
	check(garbo.phase == 5, "garbo is still phase 5");
	// PR 2: Dec 16 Porktober 8 overlap retains Halloween sinkvalue= alongside Crimbo hallowfloor=
	string hArgs = smmDHDietArgs("", 50000.0, true, true);
	string cArgs = smmDCDietValuationArgsFrom(true, false, false, 4500, "12000:5,8000:10", 50, 28743.0, 10000);
	check(hArgs.contains_text("sinkvalue=10000") && cArgs.contains_text("hallowfloor=10000") && !cArgs.contains_text("sinkvalue="),
		"Halloween+Crimbo overlap retains Halloween sinkvalue= and passes hallowfloor=10000 to floor Crimbo curve");
	if (failures == 0) print("PASS smmDailyHalloweenTest: " + checks + " checks");
	else print("FAILED smmDailyHalloweenTest: " + failures + " of " + checks);
}
