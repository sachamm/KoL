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

	check(smmDHGarboLeave(true, "", 40) == 200, "garbo leaves 5 adventures a block");
	check(smmDHGarboLeave(false, "", 40) == 0, "a halloween task that is off or done leaves garbo every adventure");
	check(smmDHGarboLeave(true, "not Halloween today", 40) == 0, "other days leave garbo every adventure");
	check(smmDHGarboLeave(true, "", -3) == 0, "a negative setting leaves nothing");

	check(smmDHLeftoverBlocks(0) == 0 && smmDHLeftoverBlocks(4) == 0, "fewer than 5 adventures buy no block");
	check(smmDHLeftoverBlocks(23) == 4, "leftover adventures buy whole blocks");
	check(smmDHLeftoverBlocks(-5) == 0, "a negative count buys nothing");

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
	check(halloween.phase == 5 && smmDTaskIndex["halloween"] == smmDTaskIndex["garbo"] + 1, "the halloween task runs right after garbo");
	check(smmDSpendsTurns(halloween) && halloween.done_fn == "smmDHDone", "it spends turns and has its own done-test");
	check(halloween.mode_plan == "on" && halloween.mode_legacy == "off", "on in the plan profile only");
	check(leftover.phase == 6 && smmDTaskIndex["halloween.leftover"] == smmDTaskIndex["goodnight"] - 1, "the leftover pass runs just before good_night");
	check(!smmDSpendsTurns(leftover), "the leftover pass is overdrunk, like the other good-night turns");
	check(smmDSettingInt("halloweenBlocks") == 100 && smmDSettingBool("halloweenLeftover"), "defaults: 100 blocks, leftover on");
	check(garbo.phase == 5, "garbo is still phase 5");
	if (failures == 0) print("PASS smmDailyHalloweenTest: " + checks + " checks");
	else print("FAILED smmDailyHalloweenTest: " + failures + " of " + checks);
}
