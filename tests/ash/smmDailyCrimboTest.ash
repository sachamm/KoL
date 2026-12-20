import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

int testGrimoireRunnerCalls;
boolean testGrimoireFenceActiveInTask;
boolean testGrimoireAutoBuyOffInTask;
boolean testGrimoireExternalFenceInTask;
string testGrimoireBlockInTask;
boolean testGrimoireActionableInTask;
boolean testGrimoireOtherTaskFencedInTask;
string testGrimoireProbeReady() { return ""; }
boolean testGrimoireProbeDone() { return false; }
void testGrimoireProbeRun() {
	testGrimoireRunnerCalls += 1;
	testGrimoireFenceActiveInTask = smmDGet("smm.daily.buyFence") != "";
	testGrimoireAutoBuyOffInTask = smmDGet("autoSatisfyWithMall") == "false" && smmDGet("autoBuyPriceLimit") == "-1";
	testGrimoireExternalFenceInTask = smmDCGluttonyBuyFenced();
	testGrimoireBlockInTask = smmDCGluttonyBuyBlockNow(true);
	testGrimoireActionableInTask = smmDCGluttonyBuyActionable(true);
	testGrimoireOtherTaskFencedInTask = smmDBuyFenceExternalFor("other.task");
}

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
	check(smmDCGrimoireBlock(true, false, 1, 0) == "", "copy #1 is read for its non-negotiable skill even with 0 spare (#370)");
	check(smmDCGrimoireBlock(true, false, 2, 1) == "", "a spare copy is also read");
	check(smmDCGrimoireApproved("Grimoire of Wrath", "Grimoire of Wrath|Grimoire of Gluttony")
		&& smmDCGrimoireApproved("Grimoire of Gluttony", "Grimoire of Wrath|Grimoire of Gluttony")
		&& !smmDCGrimoireApproved("Grimoire of Sloth", "Grimoire of Wrath|Grimoire of Gluttony")
		&& !smmDCGrimoireApproved("Grimoire of Wrath", "true"), "multi-book '|' approval matches exact book names only");
	check(smmDCGrimoireMaxDeposit("Grimoire of Wrath", false, 1) == 0
		&& smmDCGrimoireMaxDeposit("Grimoire of Wrath", false, 2) == 1
		&& smmDCGrimoireMaxDeposit("Grimoire of Wrath", true, 2) == 2
		&& smmDCGrimoireMaxDeposit("old infernal key", false, 2) == 2, "unread grimoire deposit capped at owned-1 even with multiple copies");

	// exact names only: the pinned pre-Crimbo KoLmafia knows none of these, and
	// a fuzzy match must not stand in for them
	check(smmDCItem("chicken vapor") == $item[none] && smmDCItem("Hell ruby") == $item[none], "Crimbo 2026 items are unknown to the pinned KoLmafia");
	foreach name, skillName in books
		check(smmDCItem(name) == $item[none] && smmDCSkill(skillName) == $skill[none], name + " and " + skillName + " match nothing older");
	check(smmDCItem("seal-clubbing club") == $item[seal-clubbing club], "a known name still resolves");
	check(smmDCItem("seal-clubbing") == $item[none], "a partial name does not");
	check(smmDCVaporReady() != "" && smmDCGrimoiresReady() != "", "offline both tasks say why they wait");

	// the tasks: grimoires before diet (phase 1), vapor + shop.early in phase 2, freekills in phase 5
	SmmDTask vapor = smmDTasks[smmDTaskIndex["crimbo.vapor"]];
	SmmDTask grimoires = smmDTasks[smmDTaskIndex["crimbo.grimoires"]];
	check(grimoires.phase == 1 && smmDTaskIndex["crimbo.grimoires"] == smmDTaskIndex["diet"] - 1, "crimbo.grimoires runs in phase 1 right before diet (#370)");
	check(vapor.phase == 2 && smmDTaskIndex["crimbo.vapor"] == smmDTaskIndex["deeds"] + 1, "crimbo.vapor runs right after the deeds, before garbo");
	check(!smmDSpendsTurns(vapor) && !smmDSpendsTurns(grimoires), "neither spends turns");
	check(vapor.mode_plan == "on" && vapor.mode_legacy == "off" && grimoires.mode_plan == "on" && grimoires.mode_legacy == "off", "on in the plan profile only");
	check(smmDSettingBool("crimboVapor") && smmDSettingBool("crimboGrimoires"), "both settings default to true");

	// the grimoire gate: never read without today's yes
	check(smmDCGrimoiresReadyFrom(false, "Grimoire of Wrath", "Grimoire of Wrath") != "", "the setting off: never");
	check(smmDCGrimoiresReadyFrom(true, "", "Grimoire of Wrath") == "no unread sin grimoire", "no candidate: nothing to read");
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
	check(smmMarketAsk(2000, 2486) == 2238 && smmMarketAsk(2899, 2486) == 2899 && smmMarketAsk(2238, 2486) == 2238 && smmMarketAsk(2300, 2486) == 2300 && smmMarketAsk(2237, 2486) == 2238, "the ask is never more than 10% under the mall price (#364)");
	check(smmMarketAsk(1, 2500) == 2250 && smmMarketAsk(1, 10) == 9 && smmMarketAsk(1, 11) == 10, "90% of the mall price, rounded up");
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
	boolean [string] handSold = smmDCHandSold(false);
	check((handSold contains "Crimbonium pickaxe") && (handSold contains "shard of Helletite") && (handSold contains "Grimoire of Gluttony") && (handSold contains "Grimoire of Wrath (used)") && !(handSold contains "old infernal key"), "all 7 grimoires/(used), shards, and opt-out pickaxes are hand-sold");
	boolean [string] handSoldSellPick = smmDCHandSold(true);
	check(!(handSoldSellPick contains "Crimbonium pickaxe") && (handSoldSellPick contains "Grimoire of Wrath"), "crimboSellPickaxe allows auto-listing spare pickaxes while keeping grimoires hand-sold");
	check(smmDCPickaxeListOk(true, 2000000) && !smmDCPickaxeListOk(true, 1999999) && !smmDCPickaxeListOk(false, 3000000), "pickaxe auto-list requires >= 2M mall price");
	check(smmDCRuleValueWithMall(m, false, 20000).to_int() == 14000 && smmDCRuleValueWithMall(nothing, false, 999999999) == 0 && smmDCRuleValueWithMall(nothing, true, 999999999) == 0, "stale-market guard caps downward only and never invents a price without Pricegun data");
	check(smmDCSalesCap(2, false, true) == 5 && smmDCSalesCap(4, false, true) == 5 && smmDCSalesCap(19, false, true) == 5 && smmDCSalesCap(24, false, true) == 6 && smmDCSalesCap(2, true, true) == 1 && smmDCSalesCap(2, false, false) == 1, "early liquidity cap is monotonic (at least 5/day on drops, capped at 3 on store-made)");
	check(smmDCArbitrageOk(500000, 500000, 100, 2000, 2000) && !smmDCArbitrageOk(220000, 220000, 100, 2000, 2000)
		&& !smmDCArbitrageOk(500000, 0, 100, 2000, 2000) && !smmDCArbitrageOk(500000, 500000, 100, 2000, 0), "100-gem arbitrage requires 15% margin and live mall quotes on both sides");
	check(smmDCEarlyLiquidityDateOk("20261215") && smmDCEarlyLiquidityDateOk("20261219") && !smmDCEarlyLiquidityDateOk("20261220") && !smmDCEarlyLiquidityDateOk("20261214"), "early liquidity cap limited to Days 1-5 (Dec 15-19)");
	check(smmDCCraftBeatsMall(100, 2000, 250000) && !smmDCCraftBeatsMall(100, 2000, 150000) && !smmDCCraftBeatsMall(100, 2000, 0) && !smmDCCraftBeatsMall(100, 2000, -1), "utility craft vs mall argmin requires positive live quote");
	check(smmDCEffectiveTurnValueFrom(4500, false, 47500) == 4500 && smmDCEffectiveTurnValueFrom(4500, true, 47500) == 9500, "marginal V_turn uses valueOfAdventure (not crimboStopValue) and raises to Halloween block/5");
	check(smmDCVaporStockpileWorth(1800, 4500) && !smmDCVaporStockpileWorth(2000, 4500), "late-event vapor stockpile threshold");
	check(smmSpendCollectionBudgetFrom(5000000, 120000000, 100000000) == 5000000 && smmSpendCollectionBudgetFrom(5000000, 90000000, 100000000) == 0 && smmSpendCollectionBudgetFrom(5000000, 102000000, 100000000) == 2000000, "smmSpendCollectionBudget scopes meatReserve to close.spend");
	boolean allNames = count(smmDCItemNames()) >= 75;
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

	// the room model & v3 EV / safety helpers
	check(smmDCLRate(1, 4) == 0.1875 && smmDCLRate(0, 0) == 2.0 / 12.0, "rate = (drops + 2) / (fights + 12)");
	check(smmDCLPickaxeTerm(0, 0, 2600000).to_int() == 1300, "conservative Beta(1,2000) pickaxe prior: " + smmDCLPickaxeTerm(0, 0, 2600000));
	check(smmDCLPickaxeTerm(5, 0, 2600000).to_int() == 2500, "pickaxe EV capped at 2,500 until 1,000 fights");
	check(smmDCLElementGem("cold") == "Hell sapphire" && smmDCLElementGem("sleaze") == "Hell amethyst", "all 6 element -> gem mappings");
	check(smmDCLTubResists("stench") == "hot|spooky" && smmDCLTubResists("cold") == "stench|sleaze", "5-tub off-element pairing table");
	check(smmDCLNeedsFullHp("physical", "aqm") && smmDCLNeedsFullHp("physical", "nzm") && !smmDCLNeedsFullHp("physical", "tqu") && smmDCLNeedsFullHp("hot", "tqu"), "full HP required for A/N (Init:10000) and elemental rooms");
	check(!smmDCLHpSafe("hot", 2000, 2000, 10000, 3200, 1600, true) && smmDCLHpSafe("hot", 10000, 10000, 10000, 3200, 1600, true) && smmDCLHpSafe("physical", 2000, 2000, 10000, 3200, 1600, true) && !smmDCLHpSafe("physical", 2000, 1900, 10000, 3200, 1600, true), "low-maxHP hot rooms rejected; A/N physical rooms require full HP");
	check(smmDCLVeinValue(5.0, 2000.0) == 10000.0 && smmDCLPileValue(8.0, 2000.0, 500.0, 0.0) == 15500.0, "vein & pile EV");
	check(smmDCLPileRequiredRes(45.0, 0) == 3 && smmDCLPileRequiredRes(46.0, 0) == 3 && smmDCLPileRequiredRes(846.0, 0) == 43 && smmDCLPileRequiredRes(45.0, 7) == 7, "pile required res = ceil(d/20) or page override");
	check(smmDCLMoundValue(6000.0, 200.0, false) == 6000.0 && smmDCLMoundValue(6000.0, 200.0, true) == 18000.0, "mound EV with/without meat scaling");
	check(smmDCLSoberValue(4.0, 2500.0, 3000.0) == 7000.0, "sober demon EV");
	check(smmDCLLocketRoomScore("ttq", "t") == 2.0 / 3.0 && smmDCLLocketRoomScore("abc", "ab") == 2.0 / 3.0 && smmDCLLocketRoomScore("xyz", "ab") == 0.0, "locket room score weights repeated letters by 1/3 per slot");
	check(smmDCLFreeKillWorth(true, 1000.0, 4592.0, false, 0) && smmDCLFreeKillWorth(true, 1000.0, 4592.0, true, 4000) && !smmDCLFreeKillWorth(true, 1000.0, 4592.0, true, 5000) && smmDCLFreeKillWorth(true, 7000.0, 4592.0, true, 5000) && !smmDCLFreeKillWorth(true, 4800.0, 4592.0, true, 5000) && !smmDCLFreeKillWorth(true, 1000.0, 4592.0, true, 0), "locket free-kill & brick gate allows profitable self-funding bricks and requires positive quote");
	check(!smmDCLFreeKillWorth(false, 4000.0, 4592.0, false, 0) && smmDCLFreeKillWorth(false, 6000.0, 4592.0, false, 0) && !smmDCLFreeKillWorth(false, 6000.0, 4592.0, true, 6500) && !smmDCLFreeKillWorth(false, 6000.0, 4592.0, true, 0), "post-locket free-kill & brick gate vs garbo baseline");
	check(smmDCLLogTurn("20261217:1:123|99|1,2") == 99 && smmDCLLogTurn("20261217:1:123|119|1,2") == 119 && smmDCLLogTurn("20261217:1:123|99|1,2") < smmDCLLogTurn("20261217:1:123|100|1,2"), "numeric turn extraction sorts 99 before 100");
	check(!smmDCLYieldDriftTripped(19, 10000.0, 100000.0) && smmDCLYieldDriftTripped(20, 59000.0, 100000.0) && !smmDCLYieldDriftTripped(20, 60000.0, 100000.0), "20-fight yield drift circuit breaker");
	check(smmDCLFreeKillMacroOk("use replica bat-oomerang;attack;") && smmDCLFreeKillMacroOk("use shadow brick;attack;") && !smmDCLFreeKillMacroOk("use Hell nostril;attack;") && !smmDCLFreeKillMacroOk("abort;use shadow brick;"), "free-kill macro allowlists only bat-oomerang and shadow brick");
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
	smmDCLMapLoaded = true;
	clear(smmDCLMapCache);
	smmDCLMapCache["10,0"] = new SmmDCLMapRow(1, 10, 0, 10.0, "physical", "qsm", "The Quiet Sacrifice Museum", "", "", false, false, false);
	smmDCLMapCache["20,0"] = new SmmDCLMapRow(2, 20, 0, 20.0, "physical", "qsm", "The Quiet Sacrifice Museum", "vein", "Giant Vein", false, false, false);
	smmDCLMapCache["30,0"] = new SmmDCLMapRow(3, 30, 0, 30.0, "physical", "qsm", "The Quiet Sacrifice Museum", "", "Mystery Shrine", false, false, false);
	SmmDCLRoom [int] execRooms = smmDCLExecutableRooms();
	string [int] execVeins = smmDCLExecutableVeins();
	check(count(execRooms) == 1 && execRooms[0].pos == "10,0", "smmDCLExecutableRooms excludes POI rooms (poiKey or poiTitle)");
	check(count(execVeins) == 1 && execVeins[0] == "20,0", "smmDCLExecutableVeins picks unspent vein POIs");
	// Populated live map with only a spent vein and no eligible combat rooms is strictly authoritative
	clear(smmDCLMapCache);
	smmDCLMapCache["40,0"] = new SmmDCLMapRow(4, 40, 0, 40.0, "physical", "qsm", "The Quiet Sacrifice Museum", "vein", "Giant Vein", true, false, false);
	smmDSet("smm.daily.crimboVeins", "99,99");
	smmDSet("smm.daily.crimboRooms", "98,98|The Quiet Sacrifice Museum|physical");
	check(smmDCLHasLiveMap() && count(smmDCLExecutableVeins()) == 0 && count(smmDCLExecutableRooms()) == 0, "populated live map with only spent veins is authoritative and does not fall back to manual coords");
	// Empty live map and fully-invalidated live map remain authoritative and do not fall back to manual prefs
	clear(smmDCLMapCache);
	check(smmDCLHasLiveMap() && count(smmDCLExecutableVeins()) == 0 && count(smmDCLExecutableRooms()) == 0, "empty live map stays authoritative and does not reactivate manual coords");
	smmDCLMapCache["41,0"] = new SmmDCLMapRow(5, 41, 0, 41.0, "physical", "qsm", "The Quiet Sacrifice Museum", "", "", false, false, false);
	smmDCLInvalidatePos("41,0");
	check(smmDCLHasLiveMap() && count(smmDCLExecutableRooms()) == 0, "invalidating last live room stays authoritative and does not reactivate manual coords");
	// Failed refresh after invalidation: manual fallback still excludes invalidated coordinates
	smmDCLInvalidatePos("98,98");
	smmDCLInvalidatePos("99,99");
	smmDCLMapLoaded = false;
	check(!smmDCLHasLiveMap() && count(smmDCLExecutableRooms()) == 0 && count(smmDCLExecutableVeins()) == 0, "manual fallback filters out epoch-scoped invalidated coords after a failed live refresh");
	smmDCLMapLoaded = true;
	smmDSet(kSmmDCLInvalidKey, "");
	// gem piles and the Giant Vein (#374)
	check(smmDCLPileElement("A Pile of Hot Gems") == "hot" && smmDCLPileElement("A Pile of Sleaze Gems") == "sleaze" && smmDCLPileElement("A Gem Vein") == "", "pile element from its title");
	check(smmDCLPileGems(880) == 101.0 && smmDCLPileGems("500,500", 707.1) == 101.0 && smmDCLPileGems("500,-500", 707.1) == 81.0 && smmDCLPileGems(2000) == 102.0 && smmDCLPileGems(-5) == 0.0, "pile gems: quadrant-calibrated rounded yield, at most 102");
	check(smmDCLGiantVeinGems() == 700.0, "Giant Vein constant prior is 700 gems");
	SmmDCLMapRow [string] pileRows;
	pileRows["800,0"] = new SmmDCLMapRow(6, 800, 0, 800.0, "hot", "abc", "The Abc", "trial", "A Pile of Hot Gems", false, false, false);
	pileRows["100,0"] = new SmmDCLMapRow(7, 100, 0, 100.0, "cold", "abc", "The Abc", "trial", "A Pile of Cold Gems", false, false, false);
	pileRows["900,0"] = new SmmDCLMapRow(8, 900, 0, 900.0, "hot", "abc", "The Abc", "trial", "A Pile of Hot Gems", true, false, false);
	pileRows["850,0"] = new SmmDCLMapRow(9, 850, 0, 850.0, "sleaze", "abc", "The Abc", "gembonanza", "A Giant Vein of Gems", false, false, false);
	pileRows["860,0"] = new SmmDCLMapRow(10, 860, 0, 860.0, "sleaze", "abc", "The Abc", "gembonanza", "A Giant Vein of Gems", false, false, false);
	pileRows["50,0"] = new SmmDCLMapRow(11, 50, 0, 50.0, "physical", "abc", "The Abc", "vein", "A Gem Vein", false, false, false);
	pileRows["70,0"] = new SmmDCLMapRow(12, 70, 0, 70.0, "hot", "abc", "The Abc", "trial", "A Strange Trial", false, false, false);
	pileRows["75,0"] = new SmmDCLMapRow(13, 75, 0, 75.0, "", "abc", "The Abc", "gembonanza", "A Giant Vein of Gems", false, false, false);
	float [string] gemValues = { "hot": 1500.0, "cold": 1700.0, "sleaze": 3000.0 };
	SmmDCLPile [int] piles = smmDCLPilesFrom(pileRows, false, gemValues);
	check(count(piles) == 4 && piles[0].giant && piles[3].pos == "100,0" && piles[2].pos == "800,0" && piles[2].element == "hot", "piles: unspent only, worth-most first, veins left out");
	check(smmDCLWorthPiles(piles, 22500) == 2, "a Giant Vein counts once; a near pile under the turn value does not count");
	check(count(smmDCLPilesFrom(pileRows, true, gemValues)) == 2, "the Giant Vein is skipped once tried today");
	check(smmDCLPileNeed("You.re going to need some hot protection to pick them up. (requires 43 hot resistance)") == 43 && smmDCLPileNeed("A Gem Vein") == 0, "a pile page names its resistance requirement");
	check(smmDCLCap(50, 30, 120) == 200 && smmDCLCap(50, 0, -3) == 50, "the day's cap is crimboTurns plus pile turns spent plus piles still worth a turn");
	check(smmDCLOtherBudget(100, 50, 120, 10) == 0 && smmDCLOtherBudget(100, 50, 5, 10) == 50 && smmDCLOtherBudget(100, 50, 80, 60) == 30 && smmDCLOtherBudget(10, 50, 0, 0) == 10 && smmDCLOtherBudget(100, 0, 40, 40) == 0, "veins and rooms never spend more than crimboTurns of their own");
	SmmDCLRoom [int] dupRooms;
	dupRooms[0] = new SmmDCLRoom("10,0", "The Quiet Sacrifice Nursery", "physical");
	dupRooms[1] = new SmmDCLRoom("11,0", "The Ancient Blood Nursery", "physical");
	dupRooms[2] = new SmmDCLRoom("12,0", "The Quiet Sacrifice Museum", "physical");
	float [int] dupVals = {0: 8000.0, 1: 7500.0, 2: 3000.0};
	int [string] dupCaps = {"Nursery": 10, "Museum": 20};
	int [string] dupFights = {"Nursery": 5, "Museum": 0};
	check(smmDCLUsefulRoomTurns(dupRooms, dupVals, dupCaps, dupFights, 5175) == 5, "smmDCLUsefulRoomTurns deduplicates remaining cap per place word and skips rooms under stopFloor");
	smmDSet("smm.daily.crimboVeins", "");
	smmDSet("smm.daily.crimboRooms", "");
	clear(smmDCLMapCache);
	smmDCLMapLoaded = false;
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
	check(smmDCLPlaceKey("Xylophone-store") == "Xylophone-Store" && smmDCLPlaceKey("Xylophone-Store") == "Xylophone-Store", "place lookup canonicalizes hyphenated capitalization");

	// healing never rests: free rests are for Cinch
	check(smmSpendWithoutRests("rest at your campground;Cannelloni Cocoon;rest at the chateau;forest juice;") == "Cannelloni Cocoon;forest juice", "rests leave the recovery list, nothing else does: " + smmSpendWithoutRests("rest at your campground;Cannelloni Cocoon;rest at the chateau;forest juice;"));
	check(smmSpendWithoutRests("") == "", "an empty list stays empty");

	// the tasks
	check(smmDTasks[smmDTaskIndex["ask.crimbo"]].phase == 0, "ask.crimbo asks at the start");
	check(smmDTaskIndex["crimbo.shop.early"] == smmDTaskIndex["crimbo.vapor"] + 1, "crimbo.shop.early after crimbo.vapor");
	check(smmDTaskIndex["crimbo.freekills"] == smmDTaskIndex["diet.pregarbo"] + 1 && smmDTaskIndex["garbo"] == smmDTaskIndex["crimbo.freekills"] + 1, "crimbo.freekills after diet.pregarbo, before garbo");
	check(smmDTaskIndex["crimbo.labyrinth"] == smmDTaskIndex["garbo"] + 1 && smmDTaskIndex["halloween"] == smmDTaskIndex["crimbo.labyrinth"] + 1, "crimbo.labyrinth right after garbo, before halloween");
	check(smmDSpendsTurns(smmDTasks[smmDTaskIndex["crimbo.labyrinth"]]), "and it spends turns");
	check(smmDTaskIndex["crimbo.store"] == smmDTaskIndex["crimbo.shop.close"] + 1 && smmDTaskIndex["close.store"] == smmDTaskIndex["crimbo.store"] + 1, "crimbo.shop.close -> crimbo.store -> close.store");
	foreach i, id in split_string("ask.crimbo,crimbo.grimoires,crimbo.vapor,crimbo.shop.early,crimbo.freekills,crimbo.labyrinth,crimbo.shop.close,crimbo.store", ",") {
		SmmDTask t = smmDTasks[smmDTaskIndex[id]];
		check(t.mode_plan == "on" && t.mode_legacy == "off", id + ": on in the plan profile only");
	}
	check(smmDSettingInt("crimboTurns") == 50 && smmDSettingInt("crimboGarboTurns") == 75 && smmDSettingInt("crimboStopValue") == 5175 && smmDSettingInt("crimboHpFloor") == 1600, "the plan's numbers are the defaults");
	// #379: Crimbo-first is the default; the labyrinth's cap is lifted and garbo keeps nothing
	check(smmDSettingBool("crimboFirst"), "crimboFirst is on by default (Sacha, 2026-12-19)");
	check(smmDCTurns() == kSmmDCFirstTurns && smmDCGarboKeep() == 0, "crimboFirst: no labyrinth cap of its own, garbo keeps no turns");
	check(smmDCTurnsFrom(false, 50) == 50 && smmDCGarboKeepFrom(false, 75) == 75, "crimboFirst off: crimboTurns and crimboGarboTurns as set");
	check(smmDCGarboLeave(true, true, false, 3, 391, 1, smmDCGarboKeepFrom(true, 75), 0, smmDCLCap(smmDCTurnsFrom(true, 50), 0, 380)) == 390, "crimboFirst: garbo leaves every turn but garboLeaveTurns");
	check(smmDTGarboArgsWithNoBarf("", true) == "nobarf" && smmDTGarboArgsWithNoBarf("nodiet", true) == "nodiet nobarf", "Crimbo-first garbo gets nobarf");
	check(smmDTGarboArgsWithNoBarf("NoBarf", true) == "NoBarf" && smmDTGarboArgsWithNoBarf("x", false) == "x", "never twice, and only on a labyrinth day");
	check(smmDCLabyrinthDayFrom(true, true, true, "true", "", 5), "labyrinth day: nobarf whatever the pre-garbo adventure count");
	check(!smmDCLabyrinthDayFrom(false, true, true, "true", "", 5) && !smmDCLabyrinthDayFrom(true, true, true, "", "", 5)
		&& !smmDCLabyrinthDayFrom(true, true, true, "true", "lost a fight", 5) && !smmDCLabyrinthDayFrom(true, true, true, "true", "", 0)
		&& !smmDCLabyrinthDayFrom(true, true, false, "true", "", 5) && !smmDCLabyrinthDayFrom(true, false, true, "true", "", 5),
		"no nobarf when crimboFirst is off, no yes, stopped, nothing to do, task done or zone unknown");
	smmDSet(kSmmDCLLeaveKey, "3");
	check(smmDCLLeaveNow() == smmDCLCapNow(), "crimboFirst: the labyrinth is not capped to garbo's pre-run snapshot");
	smmDSet(kSmmDCLLeaveKey, "");
	check(smmDCAskReady() != "", "offline: nothing to ask");
	// completion.fax honors crimbo.freekills task mode and map status, and high crimboStopValue does not inflate smmDCEffectiveTurnValue
	smmDTestMode = true;
	clear(smmDTestProps);
	smmDSet("smm.daily.profile", "plan");
	smmDSet("smm.daily.task.crimbo.freekills", "");
	smmDSet("smm.daily.crimboStopValue", "50000");
	smmDSet("_smm.crimbo.mapEpoch", smmDEpoch());
	smmDSet("_smm.crimbo.mapStatus", "ok");
	check(smmDCEffectiveTurnValue() < 50000, "high crimboStopValue does not inflate crimbo.vapor marginal turn value");
	check(smmCCrimboSweepActive(), "smmCCrimboSweepActive is true when task is on and map is ok");
	smmDSet("smm.daily.task.crimbo.freekills", "off");
	check(!smmCCrimboSweepActive(), "smmCCrimboSweepActive is false when crimbo.freekills task mode is off");
	smmDSet("smm.daily.task.crimbo.freekills", "dry");
	check(!smmCCrimboSweepActive(), "smmCCrimboSweepActive is false when crimbo.freekills task mode is dry");
	SmmCCrimboMapRow [string] cRows;
	cRows["10,0"] = new SmmCCrimboMapRow(1, 10, 0, 10.0, "physical", "qsm", "The Quiet Sacrifice Museum", "", "", false, false, false);
	cRows["20,0"] = new SmmCCrimboMapRow(2, 20, 0, 20.0, "cold", "xyz", "The Xenial Yoke Ziggurat", "", "", false, false, false);
	cRows["30,0"] = new SmmCCrimboMapRow(3, 30, 0, 30.0, "physical", "abc", "The Ancient Blood Casino", "vein", "Giant Vein", false, false, false);
	boolean [string] cLetters = smmCCrimboMapLetters(cRows, "physical|hot", "", smmDEpoch());
	check((cLetters contains "q") && (cLetters contains "s") && (cLetters contains "m") && !(cLetters contains "x") && !(cLetters contains "a"), "completion.fax reachability only includes letters from executable allowed-element rooms");
	boolean [string] cLettersInv = smmCCrimboMapLetters(cRows, "physical|hot", smmDEpoch() + "|10,0", smmDEpoch());
	check(!(cLettersInv contains "q") && !(cLettersInv contains "s") && !(cLettersInv contains "m"), "completion.fax reachability excludes rooms invalidated in _smm.crimbo.mapInvalid");
	smmDSet("_smm.crimbo.noElementalEpoch", smmDEpoch());
	check(smmCCrimboAllowedElements() == "physical" && smmDCLElementOk("physical") && !smmDCLElementOk("hot"), "persisted _smm.crimbo.noElementalEpoch restricts both completion.fax and labyrinth element checks to physical");
	smmDSet("smm.daily.crimboElementalRooms", "hot");
	check(smmCCrimboAllowedElements() == "" && count(smmCCrimboMapLetters(cRows, smmCCrimboAllowedElements(), "", smmDEpoch())) == 0, "hot-only config intersected with noElemental produces empty allowed set");
	smmDSet("smm.daily.crimboElementalRooms", "");
	smmDSet("_smm.crimbo.noElementalEpoch", "");
	boolean allCrimboBlocked = true;
	foreach i, cname in smmDCItemNames()
		if (!smmSpendCrimboSellBlockedFrom(cname)) allCrimboBlocked = false;
	check(allCrimboBlocked && smmSpendCrimboSellBlockedFrom("grimoire of wrath") && !smmSpendCrimboSellBlockedFrom("seal tooth"), "portfolio sales exclude every item in smmDCItemNames() case-insensitively");
	smmDTaskProblem = "";
	smmDCLFkStop("open fight", true);
	check(smmDTaskProblem == "crimbo.freekills: open fight", "smmDCLFkStop(problem=true) sets smmDTaskProblem so smmDaily halts before garbo");
	smmDTaskProblem = "";
	smmDSet(kSmmDCLFkStopKey, "");
	smmDCLMapCache["55,0"] = new SmmDCLMapRow(5, 55, 0, 55.0, "physical", "qsm", "The Quiet Sacrifice Museum", "", "", false, false, false);
	smmDCLInvalidatePos("55,0");
	smmDCLMapCache["55,0"] = new SmmDCLMapRow(5, 55, 0, 55.0, "physical", "qsm", "The Quiet Sacrifice Museum", "", "", false, false, false);
	smmDCLApplyInvalidations();
	check(!(smmDCLMapCache contains "55,0"), "epoch-scoped map invalidations survive cache reloads");
	check(smmDCLYieldDriftTripped(20, 5999.0 * 20, 10000.0 * 20) && !smmDCLYieldDriftTripped(20, 6000.0 * 20, 10000.0 * 20), "drift breaker boundary on gross (pre-heal) EV basis");
	check(!smmDCLFreeKillMacro("Shattering Punch").contains_text("Saucegeyser") && !smmDCLFreeKillMacro("shadow brick").contains_text("attack"), "free-kill macros never fall through to paid damage macros");
	smmDSet("smm.daily.task.crimbo.shop", "off");
	check(smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.shop.early"]]) == "off" && smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.shop.close"]]) == "off", "legacy smm.daily.task.crimbo.shop=off opt-out carries over to split shop tasks");
	smmDSet("smm.daily.task.crimbo.shop.early", "on");
	check(smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.shop.early"]]) == "on" && smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.shop.close"]]) == "off", "explicit split task mode overrides legacy crimbo.shop fallback");

	// PR 1a Workstream A.1: brace-depth sales parser, bait-robust weighted median,
	// and complete golden store/shop isolation.
	string reorderedSales = "{\"itemId\":1,\"value\":{\"__decimal__\":\"3000\"},\"history\":[{\"date\":\"2026-12-19\",\"volume\":5661,\"price\":{\"__decimal__\":\"3120\"}}],\"sales\":["
		+ "{\"quantity\":1,\"buyer\":\"a\\\"b\\\\c\",\"unitPrice\":{\"__decimal__\":\"100\"}},"
		+ "{\"unitPrice\":{\"__decimal__\":\"100\"},\"quantity\":1},"
		+ "{\"quantity\":618,\"unitPrice\":{\"__decimal__\":\"3330\"}},"
		+ "{\"quantity\":100,\"unitPrice\":{\"__decimal__\":\"3330\"}},"
		+ "{\"quantity\":4926,\"unitPrice\":{\"__decimal__\":\"3111\"}},"
		+ "{\"quantity\":0,\"unitPrice\":{\"__decimal__\":\"9999\"}}"
		+ "]}";
	SmmDCSale [int] parsedDiamond = smmDCParseSales(reorderedSales);
	check(count(parsedDiamond) == 5 && parsedDiamond[0].qty == 1 && parsedDiamond[4].price == 3111.0 && parsedDiamond[4].qty == 4926, "smmDCParseSales handles reordered keys, escaped quotes, nested __decimal__, and skips qty=0");
	check(smmDCBaitRobustMedian(parsedDiamond, 3120.0, 10) == 3111.0, "Hell diamond bait-robust weighted median = 3,111");
	// Golden store isolation: SmmDCMarket.median stays unweighted (100/100/3111/3330/3330 -> 3111 here; test 17x1@100 + 3 real where unweighted=100!)
	SmmDCSale [int] diamond17;
	for (int k = 0; k < 17; k++) diamond17[count(diamond17)] = new SmmDCSale(100.0, 1);
	diamond17[count(diamond17)] = new SmmDCSale(3330.0, 618);
	diamond17[count(diamond17)] = new SmmDCSale(3330.0, 100);
	diamond17[count(diamond17)] = new SmmDCSale(3111.0, 4926);
	check(smmDCBaitRobustMedian(diamond17, 3120.0, 10) == 3111.0, "Hell diamond with 17x1@100 bait -> 3,111");
	SmmDCSale [int] pudding17;
	for (int k = 0; k < 17; k++) pudding17[count(pudding17)] = new SmmDCSale(111.0, 1);
	pudding17[count(pudding17)] = new SmmDCSale(87995.0, 2);
	pudding17[count(pudding17)] = new SmmDCSale(94888.0, 1);
	pudding17[count(pudding17)] = new SmmDCSale(95000.0, 5);
	check(smmDCBaitRobustMedian(pudding17, 94000.0, 50) == 95000.0, "Lilith's pudding with 17x1@111 bait -> 95,000");
	SmmDCSale [int] milk17;
	for (int k = 0; k < 17; k++) milk17[count(milk17)] = new SmmDCSale(100.0, 1);
	milk17[count(milk17)] = new SmmDCSale(420.0, 2);
	milk17[count(milk17)] = new SmmDCSale(500.0, 2);
	milk17[count(milk17)] = new SmmDCSale(420.0, 2);
	check(smmDCBaitRobustMedian(milk17, 302.75, 36) == 420.0, "milk of magnesium with 17x1@100 bait -> 420");
	SmmDCSale [int] allBait;
	allBait[0] = new SmmDCSale(100.0, 1); allBait[1] = new SmmDCSale(100.0, 1);
	check(smmDCBaitRobustMedian(allBait, 3000.0, 10) == 0.0, "all-bait sales returns 0.0 so caller falls back to refPrice");
	check(smmDCBaitRobustMedian(milk17, 0.0, 36) == 100.0, "refPrice == 0 uses plain quantity-weighted median");
	SmmDCSale [int] qty2Bait;
	qty2Bait[0] = new SmmDCSale(100.0, 2); qty2Bait[1] = new SmmDCSale(5000.0, 1);
	check(smmDCBaitRobustMedian(qty2Bait, 5000.0, 10) == 100.0, "qty == 2 low sale is never falsely filtered as single-unit bait");
	// Golden store/shop isolation: identical bait JSON keeps SmmDCMarket.median & smmDCListPrice untouched while labyrinth valuation uses 3,111!
	buffer baitJsonBuf;
	baitJsonBuf.append("{\"itemId\":999,\"value\":{\"__decimal__\":\"3100\"},\"history\":[{\"date\":\"2026-12-19\",\"volume\":5661,\"price\":{\"__decimal__\":\"3120\"}}],\"sales\":[");
	for (int k = 0; k < 17; k++) baitJsonBuf.append("{\"unitPrice\":{\"__decimal__\":\"100\"},\"quantity\":1},");
	baitJsonBuf.append("{\"unitPrice\":{\"__decimal__\":\"3330\"},\"quantity\":618},{\"unitPrice\":{\"__decimal__\":\"3330\"},\"quantity\":100},{\"unitPrice\":{\"__decimal__\":\"3111\"},\"quantity\":4926}]}");
	string baitJson = baitJsonBuf.to_string();
	SmmDCMarket goldenMkt = smmDCParseMarket(baitJson, 999);
	check(goldenMkt.median == 100.0 && smmDCListPrice(goldenMkt, 0) == 100 && smmDCRuleValueWithMall(goldenMkt, false, 3150) == 70.0,
		"golden store isolation: smmDCParseMarket/smmDCListPrice/smmDCRuleValueWithMall remain bit-for-bit unchanged");
	check(round(smmDCLabyrinthRuleValue(baitJson, 999, 10, 3150)) == 2178,
		"labyrinth-only valuation recovers 0.7 * 3111 = 2177.7 while store pricing is untouched");
	check(smmDCLabyrinthRuleValue(baitJson, 998, 10, 3150) == 0.0,
		"smmDCLabyrinthRuleValue rejects mismatched itemId response before parsing sales");

	// PR 1a Workstream B.1/B.2: 5-state pile classification, reversible deferral,
	// mapUnknown retry-after-mapRev, and post-garbo deferred/unknown-only termination.
	check(smmDCLClassifyPile("ok", true, 1652, "1=Pick them Up", 0, 10.0, 50, 0, false, 3000, 1600) == "collected", "classify collected requires verified acquiredCount > 0");
	check(smmDCLClassifyPile("(requires 43 hot resistance)", false, 0, "", 43, 38.0, 0, 0, false, 3000, 1600) == "resistance_short", "classify resistance_short unconditionally even when opened=false");
	check(smmDCLClassifyPile("(requires 43 hot resistance)", true, 1652, "2=Leave", 43, 45.0, 0, 0, false, 3000, 1600) == "resistance_short", "classify resistance_short when choice 1652 omits Pick them Up");
	check(smmDCLClassifyPile("", false, 0, "", 0, 30.0, 0, 0, false, 3000, 1600) == "unknown", "empty page classifies as unknown (not confirmed_spent)");
	check(smmDCLClassifyPile("(requires 43 hot resistance)", false, 0, "", 43, 38.0, 0, 1, false, 3000, 1600) == "unsafe", "open combat takes soft-stop precedence over resistance_short");
	check(smmDCLClassifyPile("(requires 43 hot resistance)", false, 0, "", 43, 38.0, 0, 0, true, 3000, 1600) == "unsafe", "Beaten Up takes soft-stop precedence over resistance_short");
	check(smmDCLClassifyPile("", false, 0, "", 0, 30.0, 0, 0, false, 1000, 1600) == "unsafe", "HP below hpFloor classifies as unsafe");
	check(!smmDCLConfirmedSpentPage("anything"), "confirmed_spent matcher stays false until Day-1 fingerprints define positive text");

	// mapDeferred & mapUnknown shared filter + 1-retry-after-mapRev + deferred-only termination
	smmDTestMode = true;
	clear(smmDTestProps);
	smmDSet(kSmmDCTrialKey, "true");
	smmDSet(kSmmDCLMapRevEpochKey, smmDEpoch());
	smmDSet(kSmmDCLMapRevKey, "1");
	smmDCLMapLoaded = true;
	clear(smmDCLMapCache);
	smmDCLMapCache["800,0"] = new SmmDCLMapRow(1, 800, 0, 800.0, "hot", "abc", "The Abc", "trial", "A Pile of Hot Gems", false, false, false);
	smmDCLMapCache["810,0"] = new SmmDCLMapRow(2, 810, 0, 810.0, "hot", "abc", "The Abc", "trial", "A Pile of Hot Gems", false, false, false);
	smmDCLDeferPos("800,0", "43");
	smmDCLMarkUnknown("810,0", 1, 0);
	SmmDCLPile [int] exclPiles = smmDCLPilesFrom(smmDCLMapCache, true, gemValues, smmDCLInvalidSet(), smmDCLDeferredMap(), smmDCLUnknownMap(), smmDCLMapRevNow());
	check(count(exclPiles) == 0, "deferred and same-rev unknown positions excluded from executable piles");
	// Unchanged mapRev (failed refresh) keeps 810,0 excluded
	check(smmDCLPosExcluded("810,0", smmDCLInvalidSet(), smmDCLDeferredMap(), smmDCLUnknownMap(), 1), "unchanged mapRev keeps unknown excluded");
	// Fresh map write advances mapRev 1 -> 2: 810,0 becomes eligible for its single retry
	smmDSet(kSmmDCLMapRevKey, "2");
	check(!smmDCLPosExcluded("810,0", smmDCLInvalidSet(), smmDCLDeferredMap(), smmDCLUnknownMap(), 2), "advancing mapRev allows one retry of unknown position");
	// Marking retried BEFORE visiting sets retryCount=1; rev 3 must NOT retry again!
	smmDCLMarkUnknownRetried("810,0");
	smmDSet(kSmmDCLMapRevKey, "3");
	check(smmDCLPosExcluded("810,0", smmDCLInvalidSet(), smmDCLDeferredMap(), smmDCLUnknownMap(), 3), "after 1 retry, further mapRev advances never retry again");
	// Post-garbo with live map and only deferred/unknown targets left: smmDCLDone() returns true!
	smmDCLGemValues["hot"] = 1500.0;
	smmDCLPileTurnsCache = -1;
	smmDSet("_smm.daily.done.garbo", smmDEpoch());
	check(smmDCLMapTargetCount() == 0 && smmDCLDone(), "post-garbo live map with only deferred/unknown targets completes cleanly");
	// Capacity lock & finish-status protocol unit checks
	check(smmDCapacityLockedFrom(smmDEpoch(), smmDEpoch(), 20, 20) && !smmDCapacityLockedFrom(smmDEpoch(), smmDEpoch(), 21, 20), "capacity lock holds at equality (<= limit) and clears once strictly overdrunk");
	check(smmDCapacityLockAllowsTask("diet.finish") && smmDCapacityLockAllowsTask("close.report") && !smmDCapacityLockAllowsTask("goodnight") && !smmDCapacityLockAllowsTask("crimbo.labyrinth"), "capacity lock blocks outfit-changing workers while permitting diet.finish and close.report");
	check(smmDTDietFinishSpendDownBlocked(true) != "" && smmDTDietFinishSpendDownBlocked(false) == "", "diet.finish blocks nested Halloween/Garbo spend-down when capacity lock is active");
	check(smmDTParseFinishStatus("tok1|ok", "tok1") == "ok" && smmDTParseFinishStatus("tok1|need_spend_down", "tok1") == "need_spend_down"
		&& smmDTParseFinishStatus("tok1|failed:no_overdrink", "tok1") == "failed:no_overdrink"
		&& smmDTParseFinishStatus("tok0|ok", "tok1").starts_with("failed:")
		&& smmDTParseFinishStatus("", "tok1").starts_with("failed:")
		&& smmDTParseFinishStatus("tok1|garbage", "tok1").starts_with("failed:"),
		"smmDTParseFinishStatus accepts valid matched statuses and fails closed on stale/missing/malformed tokens");
	// Early diet (execute / turngen) status propagation prevents silent scheduler continuation
	check(smmDTParseDietRunStatus("tok1|ok", "tok1") == "ok"
		&& smmDTParseDietRunStatus("tok1|failed:unverified_price:seal tooth", "tok1") == "failed:unverified_price:seal tooth"
		&& smmDTParseDietRunStatus("tok1|failed:pending_buy_reconcile", "tok1") == "failed:pending_buy_reconcile"
		&& smmDTParseDietRunStatus("tok0|ok", "tok1") == "failed:stale_or_mismatched_token"
		&& smmDTParseDietRunStatus("", "tok1") == "failed:missing_status"
		&& smmDTParseDietRunStatus("tok1|need_spend_down", "tok1") == "failed:malformed_status",
		"smmDTParseDietRunStatus validates early diet run status and fails closed on missing/stale/malformed tokens");
	check(smmDTDietEarlyProblem("diet", "ok") == ""
		&& smmDTDietEarlyProblem("diet", "failed:pending_buy_reconcile") == "diet failed (pending_buy_reconcile)"
		&& smmDTDietEarlyProblem("diet.turngen", "failed:over_budget") == "diet.turngen failed (over_budget)",
		"smmDTDietEarlyProblem maps rejected early diet status to non-empty smmDTaskProblem");
	// Verify early diet failure switches scheduler into teardown-only mode so downstream tasks do not run
	SmmDTask mockDietTask; mockDietTask.id = "diet"; mockDietTask.critical = true;
	SmmDTask mockGarboTask; mockGarboTask.id = "garbo"; mockGarboTask.critical = true;
	check(smmDIsCriticalTask(mockDietTask) && !smmDIsTeardownTask(mockGarboTask),
		"critical diet task failure stops downstream garbo execution once attempts exhaust");
	string tasksSrc = file_to_buffer("scripts/smmDailyTasks.ash").to_string();
	check(contains_text(tasksSrc, "smmDTDietRunEarly(\"diet\", \"execute fillBase\")")
		&& contains_text(tasksSrc, "smmDTDietRunEarly(\"diet.pregarbo\", \"turngen fillBase sweat\")")
		&& contains_text(tasksSrc, "smmDTDietRunEarly(\"diet.turngen\", \"turngen sweat\")"),
		"all three early diet tasks propagate explicit run status into smmDTaskProblem via smmDTDietRunEarly()");
	// Same-day capability-improvement recovery for deferred piles, Feel Peaceful single-pile retry, and unknown retry gating
	string resDef = smmDCLFormatResDefer("hot", 43, 38, 6);
	check(smmDCLDeferredNeed(resDef) == 43 && smmDCLDeferredNeed("43") == 43, "smmDCLDeferredNeed parses structured and legacy deferral strings");
	check(smmDCLDeferredStillActive(resDef, 12, 6, 0), "unchanged buffs/checkpoint gear keep resistance-deferred pile excluded");
	check(smmDCLDeferredStillActive(resDef, 12, 7, 0), "partial +1 res buff (38+1 < 43) keeps pile excluded");
	check(!smmDCLDeferredStillActive(resDef, 12, 11, 0), "+5 res buff (38+5 >= 43) re-enables deferred pile same day");
	check(!smmDCLDeferredStillActive(resDef, 43, 6, 0), "direct gear resistance reaching need (43 > 38) re-enables deferred pile same day");
	string shortDef = smmDCLFormatShortDefer("sleaze", 40, 4);
	check(smmDCLDeferredStillActive(shortDef, 12, 4, 0) && !smmDCLDeferredStillActive(shortDef, 12, 6, 0), "distance-short deferred pile stays excluded until resistance buff/gear improves");
	int hpCapBase = smmDCLHpCapabilityFrom(100, 100, 200);
	string hpDef = smmDCLFormatHpDefer(2000, 1500, hpCapBase);
	check(smmDCLDeferredStillActive(hpDef, 0, 0, hpCapBase, 2000)
		&& !smmDCLDeferredStillActive(hpDef, 0, 0, smmDCLHpCapabilityFrom(100, 300, 200), 2000)
		&& !smmDCLDeferredStillActive(hpDef, 0, 0, smmDCLHpCapabilityFrom(105, 100, 200), 2000)
		&& !smmDCLDeferredStillActive(hpDef, 0, 0, smmDCLHpCapabilityFrom(100, 100, 500), 2000)
		&& !smmDCLDeferredStillActive(hpDef, 0, 0, hpCapBase, 1500)
		&& !smmDCLDeferredStillActive(hpDef, 0, 0, hpCapBase, 0),
		"HP-deferred pile stays excluded across checkpoint restore and re-enables on buff, base Muscle, new HP gear, or lowered/disabled crimboHpFloor");
	// Clearing deferred/unknown maps to empty still resets smmDCLPileTurnsCache to -1
	smmDCLDeferPos("821,0", resDef);
	smmDCLPileTurnsCache = 7;
	smmDCLClearDeferred("821,0");
	check(smmDCLPileTurnsCache == -1, "clearing the last deferred entry resets smmDCLPileTurnsCache");
	smmDCLMarkUnknown("822,0", 1, 0);
	smmDCLPileTurnsCache = 5;
	smmDCLClearUnknown("822,0");
	check(smmDCLPileTurnsCache == -1, "clearing the last unknown entry resets smmDCLPileTurnsCache");
	// Structural contracts for round-2 review fixes (familiar restore before veins/fights,
	// looted-pile invalidation even on low HP, Feel Peaceful rest check, and smmIRSaleValue skipMemo)
	string labSrc = file_to_buffer("scripts/smmDailyCrimboLabyrinth.ash").to_string();
	int pileLoopEnd = index_of(labSrc, "smmDCLPileTurnsCache = -1; // recount once");
	int veinsStart = index_of(labSrc, "string [int] veins = smmDCLExecutableVeins();");
	int restoreMid = index_of(labSrc, "smmDCLRestoreFamiliar(prevFam, prevFamEq)", pileLoopEnd);
	check(pileLoopEnd > 0 && veinsStart > pileLoopEnd && restoreMid > pileLoopEnd && restoreMid < veinsStart,
		"smmDCLabyrinth restores pre-labyrinth familiar/equipment between gem piles and veins/fights");
	int fpCast = index_of(labSrc, "boolean castOk = smmDCLCastFeelPeaceful();");
	int fpInc = index_of(labSrc, "if (smmDCLFeelPeacefulIncreased(", fpCast);
	int fpRest = index_of(labSrc, "smmDCLCheckNoRestSpent(\"Feel Peaceful\")", fpCast);
	check(fpCast > 0 && fpInc > fpCast && fpRest > fpCast && fpRest < fpInc,
		"smmDCLabyrinth checks smmDCLCheckNoRestSpent immediately after smmDCLCastFeelPeaceful()");
	check(contains_text(labSrc, "boolean looted = picked && acquiredCount > 0;")
		&& contains_text(labSrc, "if (looted || outcome == \"collected\" || outcome == \"confirmed_spent\")"),
		"smmDCLPickPileOutcome invalidates looted piles even when elemental damage drops HP below hpFloor");
	string routeCoreSrc = file_to_buffer("scripts/smmIotmRouteCore.ash").to_string();
	int saleValPos = index_of(routeCoreSrc, "float smmIRSaleValue(item it)");
	int marketPos = index_of(routeCoreSrc, "SmmNRMarket smmIRMarket(item it)", saleValPos);
	string saleValBody = saleValPos >= 0 && marketPos > saleValPos ? substring(routeCoreSrc, saleValPos, marketPos) : "";
	check(contains_text(saleValBody, "if (smmPricegunSkipMemo()) return value;"),
		"smmIRSaleValue guards memoization with smmPricegunSkipMemo()");
	// State transition: unknown -> refreshed retry -> resistance_short clears unknown -> improved res makes pile executable!
	smmDCLMarkUnknown("820,0", 1, 0);
	smmDCLMarkUnknownRetried("820,0");
	smmDCLClearUnknown("820,0");
	smmDCLDeferPos("820,0", resDef);
	check(!(smmDCLUnknownMap() contains "820,0") && (smmDCLDeferredMap() contains "820,0")
		&& !smmDCLDeferredStillActive(smmDCLDeferredMap()["820,0"], 12, 11, 0, 2000),
		"resistance_short clears obsolete exhausted unknown record so improved resistance re-enables the pile");
	// Global dry run must NEVER release the live Pricegun finish reserve!
	smmDSet(kSmmDPGFinishReleasedKey, "");
	smmDSet("smm.daily.runner", "true");
	smmDSet("smm.daily.dryRun", "false");
	boolean prevDry = smmDForceDry;
	smmDForceDry = true;
	smmDReleaseFinishReserveIfReal("diet.finish", smmDEpoch());
	check(smmDGet(kSmmDPGFinishReleasedKey) == "", "global dry run leaves _smm.pricegun.finishReleased untouched");
	smmDForceDry = false;
	smmDReleaseFinishReserveIfReal("diet.finish", smmDEpoch());
	check(smmDGet(kSmmDPGFinishReleasedKey) == smmDEpoch(), "real run releases finish reserve when diet.finish is terminal/disabled");
	smmDForceDry = prevDry;
	check(smmDCLCanRetryWithFeelPeaceful("resistance_short", false, 1, 5, 43, 42)
		&& smmDCLCanRetryWithFeelPeaceful("resistance_short", false, 1, 5, 43, 41)
		&& !smmDCLCanRetryWithFeelPeaceful("resistance_short", false, 1, 5, 43, 40)
		&& !smmDCLCanRetryWithFeelPeaceful("resistance_short", false, 0, 5, 43, 42)
		&& !smmDCLCanRetryWithFeelPeaceful("resistance_short", true, 1, 5, 43, 42),
		"Feel Peaceful retry preserves pre-attempt single-pile budget and bounds gap to 1..2 on non-giant piles");
	check(smmDCLFeelPeacefulIncreased(true, 41, 43) && !smmDCLFeelPeacefulIncreased(true, 41, 41) && !smmDCLFeelPeacefulIncreased(false, 41, 43),
		"Feel Peaceful retry requires both a fresh cast and an actual resistance increase");
	SmmDCLUnknownEntry unkReady = new SmmDCLUnknownEntry(1, 0);
	check(!smmDCLShouldConsumeUnknownRetry(true, unkReady, 2, false) && smmDCLShouldConsumeUnknownRetry(true, unkReady, 2, true),
		"failed pre-visit checks (e.g., HP recovery) never consume the single unknown-pile retry");
	clear(smmDCLGemValues);
	// PR 3: crimboOvenMax default 0 (off) and Grimoire of Gluttony 1,000-amethyst eligibility gate
	check(smmDSettingInt("crimboOvenMax") == 0, "smm.daily.crimboOvenMax defaults to 0 (off)");
	check(smmDCGluttonyBuyEligible(true, false, 0, 1000, 775.0, 1000000), "Gluttony buy eligible when skill unknown, 0 held, >= 1,000 spare amethysts, and 1000*val <= mall");
	check(!smmDCGluttonyBuyEligible(true, false, 0, 1200, 775.0, 0) && !smmDCGluttonyBuyEligible(true, false, 0, 1200, 775.0, -1), "Gluttony buy refuses when mall quote is unavailable (<= 0)");
	check(!smmDCGluttonyBuyEligible(false, false, 0, 1000, 775.0, 1000000), "Gluttony buy refuses when KoLmafia does not know item/skill");
	check(!smmDCGluttonyBuyEligible(true, true, 0, 1000, 775.0, 1000000), "Gluttony buy refuses when Gluttony Enthusiast is already known");
	check(!smmDCGluttonyBuyEligible(true, false, 1, 1000, 775.0, 1000000), "Gluttony buy refuses when copy #1 is already available (in inventory/storage/closet)");
	check(!smmDCGluttonyBuyEligible(true, false, 999, 999, 775.0, 1000000) && !smmDCGluttonyBuyEligible(true, false, 0, 999, 775.0, 1000000), "Gluttony buy refuses under 1,000 spare amethysts above Museum/gem reserve");
	check(!smmDCGluttonyBuyEligible(true, false, 0, 1000, 1001.0, 1000000), "Gluttony buy refuses when 1,000 amethysts cost more than mall");
	check(!smmDCGluttonyBuyEligible(true, false, 0, 1000, 0.0, 1000000), "Gluttony buy refuses without positive amethyst valuation");
	// Stored copies with auto-retrieval disabled (available_amount == 0) still block purchase
	check(smmDCOwnedReadableCopiesFrom(0, 1, 0, 0) == 1 && smmDCOwnedReadableCopiesFrom(0, 0, 1, 0) == 1 && smmDCOwnedReadableCopiesFrom(0, 0, 0, 0) == 0,
		"smmDCOwnedReadableCopiesFrom detects closet and storage copies even when available_amount is 0");
	check(!smmDCGluttonyBuyEligible(true, false, smmDCOwnedReadableCopiesFrom(0, 1, 0, 0), 1200, 775.0, 1000000),
		"closeted unread copy blocks Gluttony buy even with retrieval disabled");
	// Recipe currency & exact 1,000-amethyst cost verification
	int [item] exactRecipe = {$item[seal tooth]: 1000};
	int [item] wrongPrice = {$item[seal tooth]: 1500};
	int [item] wrongCurrency = {$item[spices]: 1000};
	int [item] multiCurrency = {$item[seal tooth]: 1000, $item[spices]: 1};
	int [item] emptyRecipe;
	check(smmDCGluttonyRecipeMatches(exactRecipe, $item[seal tooth], 1000), "exact single-currency 1,000 recipe passes");
	check(!smmDCGluttonyRecipeMatches(wrongPrice, $item[seal tooth], 1000), "changed price (1,500) fails closed");
	check(!smmDCGluttonyRecipeMatches(wrongCurrency, $item[seal tooth], 1000), "unexpected currency fails closed");
	check(!smmDCGluttonyRecipeMatches(multiCurrency, $item[seal tooth], 1000) && !smmDCGluttonyRecipeMatches(emptyRecipe, $item[seal tooth], 1000), "multi-currency or unknown recipe fails closed");
	check(smmDCGluttonyPurchaseVerified(true, 0, 1, 1500, 500) && !smmDCGluttonyPurchaseVerified(true, 0, 1, 1500, 499) && !smmDCGluttonyPurchaseVerified(true, 0, 1, 1500, 501),
		"post-purchase verification requires exact +1 book and exact 1,000-amethyst spend");
	check(!smmDCShouldReadAfterGluttonyBuy(true, false) && smmDCShouldReadAfterGluttonyBuy(true, true) && smmDCShouldReadAfterGluttonyBuy(false, false),
		"failed Gluttony purchase verification halts before irreversible book consumption");
	// Blocked purchase lifecycle under buy fence / dry run: reading another book does NOT prematurely mark crimbo.grimoires done
	check(smmDCGluttonyBuyBlockFrom(true, true, false).contains_text("buy fence")
		&& smmDCGluttonyBuyBlockFrom(true, false, true).contains_text("dry run")
		&& smmDCGluttonyBuyBlockFrom(true, false, false) == ""
		&& smmDCGluttonyBuyBlockFrom(false, true, true) == "",
		"blocked Gluttony purchase reports explicit fence/dry-run reason cleanly");
	check(!smmDCGrimoiresDoneFrom(1, true) && !smmDCGrimoiresDoneFrom(0, true) && smmDCGrimoiresDoneFrom(0, false),
		"outstanding approved Gluttony purchase keeps task incomplete after reading another book so it retries once fence/dry-run clears");
	check(smmDCGluttonyMallText(1000000) == "mall 1000000" && smmDCGluttonyMallText(0) == "mall unavailable" && smmDCGluttonyMallText(-1) == "mall unavailable",
		"Gluttony prompt formats non-positive mall prices as unavailable");

	// Regression: normal smmdaily runner installs nobuy fence for crimbo.grimoires, yet allows its approved Gluttony coinmaster craft while blocking external fences
	int gIdx = smmDTaskIndex["crimbo.grimoires"];
	string savedReadyFn = smmDTasks[gIdx].ready_fn;
	string savedDoneFn = smmDTasks[gIdx].done_fn;
	string savedDoFn = smmDTasks[gIdx].do_fn;
	string savedJournal = smmDJournalOverride;
	string savedEpoch = smmDTestEpoch;
	string savedPreflight = smmDTestPreflightProblem;
	string savedHookStart = smmDHookRunStart;
	string savedHookEnd = smmDHookRunEnd;
	string savedHookBefore = smmDHookBeforeTask;
	string savedHookInt = smmDHookInterrupted;
	try {
		smmDJournalOverride = "smm-daily-crimbo-test.txt";
		smmDTestEpoch = "20991220:0:999";
		smmDTestPreflightProblem = "";
		smmDHookRunStart = "";
		smmDHookRunEnd = "";
		smmDHookBeforeTask = "";
		smmDHookInterrupted = "";
		smmDJournalLoaded = false;
		smmDJournalEpoch = "";
		clear(smmDJournal);
		map_to_file(smmDJournal, smmDJournalOverride);
		map_to_file(smmDJournal, smmDJournalArchiveFile(smmDTestEpoch));
		clear(smmDTestProps);
		smmDSet("smm.daily.profile", "plan");
		smmDSet("smm.daily.runner", "true");
		smmDSet("smm.daily.dryRun", "false");
		smmDSet("autoSatisfyWithMall", "true");
		smmDSet("autoSatisfyWithNPCs", "true");
		smmDSet("autoSatisfyWithCoinmasters", "true");
		smmDSet("autoBuyPriceLimit", "20000");
		smmDTasks[gIdx].ready_fn = "testGrimoireProbeReady";
		smmDTasks[gIdx].done_fn = "testGrimoireProbeDone";
		smmDTasks[gIdx].do_fn = "testGrimoireProbeRun";
		testGrimoireRunnerCalls = 0;
		smmDRun("crimbo.grimoires");
		check(smmDTasks[gIdx].nobuy && testGrimoireRunnerCalls == 1, "crimbo.grimoires retains nobuy and executes under normal smmdaily runner");
		check(testGrimoireFenceActiveInTask && testGrimoireAutoBuyOffInTask && testGrimoireOtherTaskFencedInTask,
			"normal runner keeps Meat auto-buy and generic buyFence active inside crimbo.grimoires");
		check(!testGrimoireExternalFenceInTask && testGrimoireBlockInTask == "" && testGrimoireActionableInTask,
			"approved Gluttony coinmaster purchase is not blocked by crimbo.grimoires's own runner nobuy fence");
		check(smmDGet("smm.daily.buyFence") == "" && smmDBuyFenceTask == "", "runner clears buy fence after crimbo.grimoires finishes");

		// External buy fence set before task invocation still blocks Gluttony purchase and is preserved
		smmDSet("smm.daily.buyFence", "external-fence");
		testGrimoireRunnerCalls = 0;
		smmDRunTask(smmDTasks[gIdx]);
		check(testGrimoireRunnerCalls == 1 && testGrimoireExternalFenceInTask && testGrimoireBlockInTask.contains_text("buy fence") && !testGrimoireActionableInTask,
			"external buy fence still blocks Gluttony purchase inside crimbo.grimoires");
		check(smmDGet("smm.daily.buyFence") == "external-fence", "external buy fence is preserved after task returns");
		smmDSet("smm.daily.buyFence", "");
	} finally {
		clear(smmDJournal);
		map_to_file(smmDJournal, smmDJournalOverride);
		map_to_file(smmDJournal, smmDJournalArchiveFile(smmDTestEpoch));
		smmDTasks[gIdx].ready_fn = savedReadyFn;
		smmDTasks[gIdx].done_fn = savedDoneFn;
		smmDTasks[gIdx].do_fn = savedDoFn;
		smmDJournalOverride = savedJournal;
		smmDTestEpoch = savedEpoch;
		smmDTestPreflightProblem = savedPreflight;
		smmDHookRunStart = savedHookStart;
		smmDHookRunEnd = savedHookEnd;
		smmDHookBeforeTask = savedHookBefore;
		smmDHookInterrupted = savedHookInt;
		smmDJournalLoaded = false;
		smmDJournalEpoch = "";
		smmDBuyFenceTask = "";
	}
	check(smmDTasks[gIdx].ready_fn == "smmDCGrimoiresReady" && smmDTasks[gIdx].done_fn == "smmDCGrimoiresDone" && smmDTasks[gIdx].do_fn == "smmDCReadGrimoires",
		"runner fixture restores crimbo.grimoires callback fields cleanly");

	// Post-failure state persistence & later-drop grimoire prompting (separate purchase-derived read approval)
	clear(smmDTestProps);
	smmDSet("smm.daily.profile", "plan");
	smmDSet(kSmmDCBuyGluttonyKey, "true");
	smmDSet(kSmmDCGrimoiresOkKey, "");
	check(smmDCAskGrimoireFrom(smmDGet(kSmmDCGrimoiresOkKey), true, true, 1),
		"approving Gluttony buy does not populate _smm.daily.crimboGrimoiresOk, so later unread grimoire drops still prompt");
	check(!smmDCSettleGluttonyPurchase(false), "failed purchase verification settles false");
	check(smmDGet(kSmmDCBuyGluttonyKey) == "false" && smmDGet(kSmmDCGrimoiresOkKey) == ""
		&& !smmDCGrimoireReadApproved("Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey))
		&& smmDCGrimoiresReadyFrom(true, "Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey)) != "",
		"failed Gluttony verification revokes buy approval (no retry) and never auto-approves reading on subsequent same-day runs");
	check(smmDCAskGrimoireFrom(smmDGet(kSmmDCGrimoiresOkKey), true, true, 1),
		"after a failed Gluttony craft, unread copies still require explicit ask.crimbo approval");
	// Verified purchase followed by a different unread grimoire drop later that day still prompts for the new drop
	smmDSet(kSmmDCBuyGluttonyKey, "true");
	smmDSet(kSmmDCGrimoiresOkKey, "");
	check(smmDCSettleGluttonyPurchase(true) && smmDGet(kSmmDCBuyGluttonyKey) == "verified" && smmDGet(kSmmDCGrimoiresOkKey) == "",
		"verified Gluttony purchase records purchase-derived approval separately without populating _smm.daily.crimboGrimoiresOk");
	check(smmDCGrimoireReadApproved("Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey))
		&& !smmDCGrimoireReadApproved("Grimoire of Wrath", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey)),
		"verified Gluttony purchase authorizes reading only Grimoire of Gluttony");
	string [int] laterDrops = {0: "Grimoire of Gluttony", 1: "Grimoire of Wrath"};
	string [int] askLater = smmDCGrimoiresToAskFrom(laterDrops, smmDGet(kSmmDCBuyGluttonyKey));
	check(count(askLater) == 1 && askLater[0] == "Grimoire of Wrath"
		&& smmDCAskGrimoireFrom(smmDGet(kSmmDCGrimoiresOkKey), true, true, count(askLater)),
		"after a verified Gluttony purchase, a different unread grimoire dropped later that day still triggers ask.crimbo prompting (while verified Gluttony is not re-asked)");
	string [int] gluttonyOnly = {0: "Grimoire of Gluttony"};
	check(count(smmDCGrimoiresToAskFrom(gluttonyOnly, "verified")) == 0 && count(smmDCGrimoiresToAskFrom(gluttonyOnly, "false")) == 1,
		"verified Gluttony copy is not re-asked on retry, whereas an unverified copy still asks");
	// Verified purchase preserves existing ordinary approvals and respects prior "false" refusal of other books
	smmDSet(kSmmDCBuyGluttonyKey, "true");
	smmDSet(kSmmDCGrimoiresOkKey, "Grimoire of Wrath");
	check(smmDCSettleGluttonyPurchase(true) && smmDGet(kSmmDCBuyGluttonyKey) == "verified"
		&& smmDCGrimoireReadApproved("Grimoire of Wrath", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey))
		&& smmDCGrimoireReadApproved("Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey)),
		"verified Gluttony purchase authorizes both Gluttony and previously approved other grimoires");
	smmDSet(kSmmDCBuyGluttonyKey, "true");
	smmDSet(kSmmDCGrimoiresOkKey, "false");
	check(smmDCSettleGluttonyPurchase(true) && smmDGet(kSmmDCGrimoiresOkKey) == "false"
		&& smmDCGrimoireReadApproved("Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey))
		&& !smmDCGrimoireReadApproved("Grimoire of Wrath", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey)),
		"verified Gluttony purchase after declining other grimoires authorizes only Grimoire of Gluttony");
	smmDSet(kSmmDCBuyGluttonyKey, "true");
	smmDSet(kSmmDCGrimoiresOkKey, "Grimoire of Wrath");
	check(!smmDCSettleGluttonyPurchase(false) && smmDGet(kSmmDCBuyGluttonyKey) == "false"
		&& smmDGet(kSmmDCGrimoiresOkKey) == "Grimoire of Wrath"
		&& !smmDCGrimoireReadApproved("Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey)),
		"failed Gluttony purchase revokes buy approval without disturbing already-approved other grimoires");
	// Interrupted purchase (abort during buy() before settlement): pre-buy clear prevents retry and never grants read approval
	smmDSet(kSmmDCBuyGluttonyKey, "true");
	smmDSet(kSmmDCGrimoiresOkKey, "");
	smmDCBeginGluttonyPurchase();
	check(smmDGet(kSmmDCBuyGluttonyKey) == "false" && smmDGet(kSmmDCGrimoiresOkKey) == ""
		&& !smmDCGrimoireReadApproved("Grimoire of Gluttony", smmDGet(kSmmDCGrimoiresOkKey), smmDGet(kSmmDCBuyGluttonyKey))
		&& !smmDCGluttonyBuyApproved(),
		"pre-buy approval consumption ensures an interrupted/aborted buy() never retries or auto-reads Gluttony");
	clear(smmDTestProps);
	smmDTestMode = false;
	if (failures == 0) print("PASS smmDailyCrimboTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboTest: " + failures + " of " + checks);
}
