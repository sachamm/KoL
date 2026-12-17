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

	// the grimoire gate: never read without today's yes
	check(smmDCGrimoiresReadyFrom(false, "Grimoire of Wrath", "Grimoire of Wrath") != "", "the setting off: never");
	check(smmDCGrimoiresReadyFrom(true, "", "Grimoire of Wrath") == "no unread spare sin grimoire", "no candidate: nothing to read");
	check(smmDCGrimoiresReadyFrom(true, "Grimoire of Wrath", "") != "", "not asked: not read");
	check(smmDCGrimoiresReadyFrom(true, "Grimoire of Wrath", "false") != "", "answered no: not read");
	check(smmDCGrimoiresReadyFrom(true, "Grimoire of Wrath", "Grimoire of Wrath") == "", "answered yes: read");
	check(smmDCGrimoiresReadyFrom(true, "Grimoire of Gluttony", "Grimoire of Wrath") != "" && smmDCGrimoiresReadyFrom(true, "Grimoire of Wrath", "true") != "", "a yes covers only the book it named");
	check(smmDCGrimoiresDone(), "offline there is nothing to read, so the task is done");

	// the market rule: 0.7 x min(last-day average, median of 20); the pickaxe 0.9 x last day
	string key = "{\"value\":{\"__decimal__\":\"88488.13\"},\"volume\":202,\"date\":\"2026-12-16T15:44:56.761Z\",\"itemId\":12476,\"name\":\"old infernal key\","
		+ "\"sales\":[{\"id\":3,\"date\":\"2026-12-16T15:41:31.000Z\",\"unitPrice\":{\"__decimal__\":\"33933\"},\"quantity\":11},"
		+ "{\"id\":2,\"date\":\"2026-12-16T15:41:29.000Z\",\"unitPrice\":{\"__decimal__\":\"30000\"},\"quantity\":2},"
		+ "{\"id\":1,\"date\":\"2026-12-16T15:41:29.000Z\",\"unitPrice\":{\"__decimal__\":\"40000\"},\"quantity\":1}],"
		+ "\"history\":[{\"itemId\":12476,\"date\":\"2026-12-16T00:00:00.000Z\",\"volume\":68,\"price\":{\"__decimal__\":\"40538.75\"}},"
		+ "{\"itemId\":12476,\"date\":\"2026-12-15T00:00:00.000Z\",\"volume\":134,\"price\":{\"__decimal__\":\"99779.92\"}}]}";
	SmmDCMarket m = smmDCParseMarket(key, 12476);
	check(m.lastDay == 40538.75 && m.lastDayVolume == 68, "the newest daily bucket is the last day, whatever the order: " + m.lastDay + " / " + m.lastDayVolume);
	check(m.median == 33933, "the median of the last sales: " + m.median);
	check(m.overall > 88488 && m.overall < 88489, "Pricegun's own value is kept: " + m.overall);
	check(smmDCRuleValue(m, false).to_int() == 23753, "0.7 x the lower of 40,538.75 and 33,933: " + smmDCRuleValue(m, false));
	check(smmDCRuleValue(m, true).to_int() == 36484, "the pickaxe: 0.9 x the last day: " + smmDCRuleValue(m, true));
	SmmDCMarket thin;
	thin.overall = 2285;
	thin.median = 2799;
	check(smmDCRuleValue(thin, false).to_int() == 1599, "no daily bucket: the all-history average stands in (diamond 1,600)");
	SmmDCMarket nothing;
	check(smmDCRuleValue(nothing, false) == 0 && smmDCListPrice(nothing, 0) == 0, "nothing known: no value, no listing");
	check(smmDCListPrice(m, 0) == 33933, "the listing price is the lower of the last day and the median");
	check(smmDCListPrice(m, 40000) == 40000, "never under the first listing day's valuation");
	check(smmDCListPrice(nothing, 40000) == 0, "no price today: no listing, whatever the floor");
	check(smmDCPriceBlock(100, 2250) != "" && smmDCPriceBlock(1124, 2250) != "", "a price under half the mall price is refused (#362)");
	check(smmDCPriceBlock(1125, 2250) == "" && smmDCPriceBlock(2899, 2486) == "", "a price at or above half the mall price may list");
	check(smmDCPriceBlock(1125, 2251) != "" && smmDCPriceBlock(1126, 2251) == "", "odd mall price: half is not rounded down");
	check(smmDCPriceBlock(2899, 0) != "" && smmDCPriceBlock(2899, -1) != "", "no mall price: nothing listed");
	check(smmMarketAsk(2000, 2486) == 2486 && smmMarketAsk(2899, 2486) == 2899, "the ask is never under the mall price (#364)");
	check(smmMarketAsk(2899, 0) == 0 && smmMarketAsk(2899, -1) == 0 && smmMarketAsk(0, 2486) == 0, "no mall price or no own price: no ask");
	float [int] odd = {0: 5.0, 1: 1.0, 2: 3.0};
	float [int] even = {0: 4.0, 1: 1.0, 2: 3.0, 3: 2.0};
	float [int] empty;
	check(smmDCMedian(odd) == 3 && smmDCMedian(even) == 2.5 && smmDCMedian(empty) == 0, "medians");
	check(smmDCSalesCap(68, false) == 17 && smmDCSalesCap(48, false) == 12 && smmDCSalesCap(1, false) == 1 && smmDCSalesCap(0, false) == 1, "a quarter of the last day, at least 1");
	check(smmDCSalesCap(56, true) == 3 && smmDCSalesCap(6, true) == 1, "store-made items at most 3");
	check(smmDCMakeToday(2, 3, 0) == 5 && smmDCMakeToday(0, 3, 2) == 1 && smmDCMakeToday(0, 1, 4) == 0, "store items to make: Museum gap plus the cap, less what was made");
	check(smmDCListToday(10, 4, 1, 0) == 3 && smmDCListToday(2, 4, 0, 0) == 2 && smmDCListToday(5, 4, 9, 0) == 0, "listing: spare copies up to the day's cap");
	check(smmDCListToday(10, 4, 0, 3) == 1 && smmDCListToday(10, 4, 0, 6) == 0, "unsold shop stock counts against the cap");
	string [string] rows = smmDCOneGemRows();
	check(count(rows) == 6 && rows["slimy hand"] == "Hell amethyst" && rows["cursed top"] == "Hell hematite", "the six 1-gem rows");
	boolean [string] handSold = smmDCHandSold();
	check((handSold contains "Crimbonium pickaxe") && (handSold contains "shard of Helletite") && !(handSold contains "old infernal key"), "pickaxes and shards are never listed by the script");
	boolean allNames = count(smmDCItemNames()) >= 60;
	foreach i, name in smmDCItemNames() if (name == "") allNames = false;
	check(allNames, "the Crimbo item list");

	// the labyrinth: coordinates
	SmmDCLRoom [int] rooms = smmDCLParseRooms("272,-331|The Quiet Sacrifice Museum|physical; 50,-223 | The Pyroclastic Quicklime Quarry | Hot;bad|The X Y Z;1,2|Barf Mountain;3,4|The Two Words;5,6|The A B Library;7,8|The A B Library|;9,9|The A B Library|cold");
	check(count(rooms) == 2, "good room entries only: " + count(rooms));
	check(rooms[1].pos == "50,-223" && rooms[1].name == "The Pyroclastic Quicklime Quarry" && rooms[1].element == "hot", "spaces trimmed, the element lower case");
	check(count(smmDCLParseRooms("1,1|The A B Library;1,2|The A B Library|")) == 0, "a room without an element is dropped");
	check(count(smmDCLParseRooms("1,1|The Two Words|physical")) == 0 && count(smmDCLWords("The A  B")) == 0, "a room name needs three words");
	check(smmDCGarboExtra(0, 50, 300, 10, 75) == 50 && smmDCGarboExtra(215, 50, 300, 10, 75) == 215 && smmDCGarboExtra(0, 50, 100, 10, 75) == 15,
		"Halloween and the labyrinth together never take garbo under its share");
	check(smmDCLParseRooms(smmDCLFormatRooms(rooms)).count() == 2 && smmDCLFormatRooms(rooms).contains_text("50,-223|The Pyroclastic Quicklime Quarry|hot"), "rooms round-trip");
	string [int] veins = smmDCLParseVeins("272,-331; 269,-332;x");
	check(count(veins) == 2 && veins[1] == "269,-332" && smmDCLFormatVeins(veins) == "272,-331;269,-332", "veins");
	check(smmDCLPlace("The Vexatious Prison Igloo") == "Igloo" && smmDCLPlace("Barf Mountain") == "", "the place word is the last of three");
	check(smmDCLGemMonsters("The Quiet Torture Undercroft") == 3 && smmDCLGemMonsters("The Bestial Sacrifice Quarry") == 1 && smmDCLGemMonsters("The Grody Horror Museum") == 0, "T, Q and U monsters");
	check(smmDCLElementOk("physical") && smmDCLElementOk("hot") && !smmDCLElementOk("cold") && !smmDCLElementOk("sleaze"), "physical and hot rooms only");

	// the room model
	check(smmDCLRate(1, 4) == 0.1875 && smmDCLRate(0, 0) == 2.0 / 12.0, "rate = (drops + 2) / (fights + 12)");
	check(smmDCLPickaxeTerm(0, 0, 2600000).to_int() == 6117, "the pickaxe prior: 1 in 425 at 2.6M: " + smmDCLPickaxeTerm(0, 0, 2600000));
	check(smmDCLPickaxeTerm(0, 770, 2600000).to_int() == 2175, "770 dry fights bring it to about 2,175");
	float nursery = smmDCLRoomValue(0.1875, 45421, 0, 1600, 0, 0);
	check(nursery.to_int() == 8516, "Nursery on its item alone: " + nursery);
	check(smmDCLRoomValue(0, 0, 1, 1600, 0, 0).to_int() == 261 && smmDCLRoomValue(0, 0, 1, 2650, 0, 0).to_int() == 432, "a T/Q/U monster adds about 260 (diamond) or 430 (ruby)");
	check(smmDCLRoomValue(0.1, 10000, 0, 0, 500, 1000) == 500, "the heal cost comes off");
	check(smmDCLRoomCap(0, 12, 0.1875) == 64 && smmDCLRoomCap(2, 12, 0.1875) == 74 && smmDCLRoomCap(1, 1, 0) == 0, "rotation cap: (Museum gap + sales cap) / rate");

	// garbo's leave and the day's budget
	check(smmDCGarboLeave(true, true, false, 3, 300, 10, 75, 0, 50) == 50, "the day's cap");
	check(smmDCGarboLeave(true, true, false, 3, 300, 10, 75, 20, 50) == 30, "less what a rerun already spent");
	check(smmDCGarboLeave(true, true, false, 3, 100, 10, 75, 0, 50) == 15, "garbo keeps its 75 and garboLeaveTurns");
	check(smmDCGarboLeave(true, true, false, 3, 60, 10, 75, 0, 50) == 0, "never negative");
	check(smmDCGarboLeave(false, true, false, 3, 300, 10, 75, 0, 50) == 0 && smmDCGarboLeave(true, false, false, 3, 300, 10, 75, 0, 50) == 0
		&& smmDCGarboLeave(true, true, true, 3, 300, 10, 75, 0, 50) == 0 && smmDCGarboLeave(true, true, false, 0, 300, 10, 75, 0, 50) == 0,
		"nothing left when the task is not pending, the answer was no, it stopped, or there are no coordinates");
	check(smmDCLBudget(50, 50, 0, 60, 10, 0) == 50 && smmDCLBudget(50, 50, 45, 60, 10, 0) == 5 && smmDCLBudget(50, 50, 0, 30, 10, 0) == 20 && smmDCLBudget(0, 50, 0, 60, 10, 0) == 0,
		"the budget: what garbo left, the cap, the adventures over garboLeaveTurns");
	check(smmDCLBudget(15, 50, 10, 50, 10, 0) == 5 && smmDCLBudget(15, 50, 25, 50, 10, 10) == 0 && smmDCLBudget(15, 50, 12, 50, 10, 10) == 13,
		"a partial reservation shrinks as it is spent, even with adventures to spare");
	check(smmDCLBlock(false, "true", "", 1, 0, 5) != "", "an old KoLmafia: no turns");
	check(smmDCLBlock(true, "", "", 1, 0, 5) != "" && smmDCLBlock(true, "false", "", 1, 0, 5) != "", "no yes from ask.crimbo: no turns");
	check(smmDCLBlock(true, "true", "HP", 1, 0, 5).contains_text("stopped"), "a stop lasts the day");
	check(smmDCLBlock(true, "true", "", 0, 0, 5) != "" && smmDCLBlock(true, "true", "", 1, 0, 0) != "", "no coordinates or no budget: no turns");
	check(smmDCLBlock(true, "true", "", 0, 2, 5) == "", "veins alone are enough");

	// the macro and the fight page
	string macro = smmDCLDefaultMacro();
	check(!macro.contains_text("Cannelloni Cocoon") && macro.contains_text("Saucegeyser"), "the default macro kills and casts no noncombat heal");
	check(smmDCLMacroOk(macro), "and has no abort line and throws nothing");
	check(!smmDCLMacroOk("abort hppercentbelow 20;attack;") && !smmDCLMacroOk("use Hell nostril;attack;") && !smmDCLMacroOk("attack;item cursed top;"), "an abort or an item in a custom macro is refused");
	check(!smmDCLMacroOk("attack\nuse Hell nostril") && !smmDCLMacroOk("attack\r\n  item cursed top") && smmDCLMacroOk("attack\nskill Saucegeyser"), "commands on separate lines are checked too");
	check(smmDCLWon("<!--WINWINWIN-->") && !smmDCLWon("You lose."), "a won fight");
	int [string] got = smmDCLAcquired("You acquire an item: <b>Crimbonium pickaxe</b></td>You acquire Hell diamond (3)<br>You acquire an item: <b>inflammable leaf</b> (2)<");
	check(got["Crimbonium pickaxe"] == 1 && got["Hell diamond"] == 3 && got["inflammable leaf"] == 2, "acquired items: " + smmDCLAcquiredText(got));
	got = smmDCLAcquired("You acquire an effect: <b>Hot Hands</b> (5)<br>You acquire an intrinsic: <b>Thing</b><br>You acquire <b>3 seal teeth</b><br>You acquire <b>4 Hell gizmos</b></td>");
	check(count(got) == 2 && got["seal tooth"] == 3 && got["Hell gizmos"] == 4, "effects are not items; KoL's plurals count: " + smmDCLAcquiredText(got));
	check(smmDCLLocation() == $location[none], "the pinned KoLmafia has no labyrinth location");
	check(smmDCLReady() != "" && smmDCGarboLeave() == 0, "offline: no labyrinth turns, garbo leaves nothing extra");
	check(smmDGet(kSmmDCLLeaveKey) == "" && !smmDCLDone(), "no coordinates: no reservation saved and the labyrinth stays pending for a rerun");
	smmDTestMode = true;
	smmDSet(kSmmDCLLeaveKey, "2");
	smmDSet(kSmmDCLLeaveSpentKey, "0");
	smmDSet(kSmmDCLTurnsKey, "2");
	check(smmDCLDone(), "a used-up reservation is done even with no coordinates left (veins all mined)");
	smmDSet(kSmmDCLLeaveKey, "");
	smmDSet(kSmmDCLLeaveSpentKey, "");
	smmDSet(kSmmDCLTurnsKey, "");
	smmDTestMode = false;
	SmmDCLPlace [string] places = smmDCLPlaces();
	check(count(places) == 26 && places["Nursery"].item == "accursed fruit" && places["Quarry"].fights == 59 && places["Quarry"].drops == 7, "data/smm-crimbo26-rooms.txt: 26 place words with the 16 Dec prior");

	// healing never rests: free rests are for Cinch
	check(smmSpendWithoutRests("rest at your campground;Cannelloni Cocoon;rest at the chateau;forest juice;") == "Cannelloni Cocoon;forest juice", "rests leave the recovery list, nothing else does: " + smmSpendWithoutRests("rest at your campground;Cannelloni Cocoon;rest at the chateau;forest juice;"));
	check(smmSpendWithoutRests("") == "", "an empty list stays empty");

	// the tasks
	check(smmDTasks[smmDTaskIndex["ask.crimbo"]].phase == 0, "ask.crimbo asks at the start");
	check(smmDTaskIndex["crimbo.shop"] == smmDTaskIndex["crimbo.grimoires"] + 1, "crimbo.shop after the grimoires");
	check(smmDTaskIndex["crimbo.labyrinth"] == smmDTaskIndex["garbo"] + 1 && smmDTaskIndex["halloween"] == smmDTaskIndex["crimbo.labyrinth"] + 1, "crimbo.labyrinth right after garbo, before halloween");
	check(smmDSpendsTurns(smmDTasks[smmDTaskIndex["crimbo.labyrinth"]]), "and it spends turns");
	check(smmDTaskIndex["close.store"] == smmDTaskIndex["crimbo.store"] + 1, "crimbo.store right before close.store");
	foreach i, id in split_string("ask.crimbo,crimbo.shop,crimbo.labyrinth,crimbo.store", ",") {
		SmmDTask t = smmDTasks[smmDTaskIndex[id]];
		check(t.mode_plan == "on" && t.mode_legacy == "off", id + ": on in the plan profile only");
	}
	check(smmDSettingInt("crimboTurns") == 50 && smmDSettingInt("crimboGarboTurns") == 75 && smmDSettingInt("crimboStopValue") == 5175 && smmDSettingInt("crimboHpFloor") == 1600, "the plan's numbers are the defaults");
	check(smmDCAskReady() != "", "offline: nothing to ask");
	if (failures == 0) print("PASS smmDailyCrimboTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboTest: " + failures + " of " + checks);
}
