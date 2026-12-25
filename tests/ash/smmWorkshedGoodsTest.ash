// Cabinet and TakerSpace visits (workshed plan follow-up 5, issue #613): the
// 700,000 rule, the value of one more copy, the craft plan, the cabinet's
// offers and probes, section 2's untested rules, section 9's comparison and
// the surplus listing. Pure rules only; the harvests run against a stand-in
// for the game in smmDailyWorkshedTest.
import <smmWorkshedGoods.ash>

int checks;
int failures;
void check(boolean ok, string what) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + what, "red"); } }

SmmWorkshedMarket market(int display, int stock, int tenth, int firstMinimum, float average, int quote, float capacity) {
	SmmWorkshedMarket m;
	m.ranked = true; m.display = display; m.stock = stock; m.tenth = tenth; m.firstMinimum = firstMinimum;
	m.average = average; m.quote = quote; m.capacity = capacity; m.autosell = 10;
	return m;
}

void testRule() {
	SmmWorkshedMarket m = market(0, 2, 2, 25, 149469, 149469, 2);
	check(round(smmWorkshedMilestoneCost(2, 2, m)) == 269044, "held copies cost what they would sell for: " + smmWorkshedMilestoneCost(2, 2, m));
	SmmWorkshedVerdict v = smmWorkshedVerdictFrom(m);
	check(v.level == "tenth" && v.keep == 2 && v.need == 0, "the two anti-freeze creams hold the top ten; first place fails (snapshot)");
	check(smmWorkshedSurplusFrom(m, v) == 0, "so neither is surplus");
	m = market(51, 0, 40, 112, 10836, 11880, 30);
	v = smmWorkshedVerdictFrom(m);
	check(v.level == "tenth", "61 anchor bombs at the quote are over 700,000");
	m.started = true;
	v = smmWorkshedVerdictFrom(m);
	check(v.level == "first" && v.need == 61 && round(v.cost) == 724680, "but a started item stays in under 840,000: " + v.cost);
	check(smmWorkshedStartedFrom("", 11706) && !smmWorkshedStartedFrom("", 10829) && smmWorkshedStartedFrom(" 1, 10829 ", 10829) && !smmWorkshedStartedFrom("10829", 11706), "the anchor bomb is started by default; a setting replaces the list");
	m = market(0, 0, 100, 500, 10000, 50000, 5);
	v = smmWorkshedVerdictFrom(m);
	check(v.level == "sell" && v.keep == 0 && round(v.cost) == 1100000, "a top ten over the line is sold, priced no higher than the ceiling: " + v.cost);
	m = market(0, 791, 10000, 50000, 1700, 1700, 200);
	check(smmWorkshedVerdictFrom(m).level == "sell" && smmWorkshedSurplusFrom(m, smmWorkshedVerdictFrom(m)) == 791, "all of it is surplus");
	m = market(182, 133, 40, 172, 45837, 50000, 100);
	v = smmWorkshedVerdictFrom(m);
	check(v.level == "done" && v.need == 0 && smmWorkshedSurplusFrom(m, v) == 133, "Breathitin past first place is all surplus");
	m = market(0, 5, 4, 8, 1000, 1000, 10);
	v = smmWorkshedVerdictFrom(m);
	check(v.level == "first" && v.keep == 8 && v.need == 3 && smmWorkshedSurplusFrom(m, v) == 0, "a cheap first place is wanted after the top ten");
	m = market(0, 0, 9, 3, 1000, 1000, 10);
	check(smmWorkshedVerdictFrom(m).level == "first" && smmWorkshedVerdictFrom(m).keep == 3, "first place can take fewer copies than the stored tenth");
	m = market(0, 0, 10, 700000, 1, 1, 0);
	check(smmWorkshedVerdictFrom(m).level != "sell", "a cheap top ten passes");
	m.ranked = false;
	check(smmWorkshedVerdictFrom(m).level == "unknown", "no ranking, no verdict");
	m = market(0, 0, 10, 20, 0, 1000, 0);
	check(smmWorkshedVerdictFrom(m).level == "unknown", "no sales, no verdict");
}

void testWorth() {
	SmmWorkshedMarket m = market(5, 48, 5, 5000, 9800, 9900, 300);
	SmmWorkshedVerdict v = smmWorkshedVerdictFrom(m);
	check(v.level == "tenth" && smmWorkshedWantedFrom(m, v) == 252, "copies past the top ten count while they sell within 30 days");
	check(round(smmWorkshedCopyValueFrom(m, 252)) == 8820, "at recent sales less 10%");
	m.stock = 200; m.inShop = 100;
	check(smmWorkshedWantedFrom(m, v) == 0 && smmWorkshedCopyValueFrom(m, 0) == 10, "past that, autosell; listed copies count as held");
	m = market(0, 0, 2, 900, 149469, 149469, 1.3);
	check(smmWorkshedWantedFrom(m, smmWorkshedVerdictFrom(m)) == 3, "a passing gap of two, and one a month sold");
	SmmWorkshedMarket none; none.autosell = 7;
	check(smmWorkshedCopyValueFrom(none, 5) == 7, "without sales, autosell");
}

void testCraft() {
	item bomb = $item[anchor bomb]; item tamale = $item[cursed Aztec tamale]; item harpoon = $item[harpoon];
	item gold = $item[tankard of spiced Goldschlepper]; item curse = $item[pirrrate's currrse];
	string [item] recipes = smmTakerRecipesNow();
	check((recipes contains bomb) && !(recipes contains $item[deft pirate hook]) && !(recipes contains $item[jolly roger tattoo kit]), "gear that melts at rollover and the tattoo kit are never made");
	float [item] worth; int [item] cap;
	worth[bomb] = 9750; worth[tamale] = 400; worth[harpoon] = 700; worth[gold] = 900; worth[curse] = 500;
	foreach it in worth cap[it] = 9;
	int [item] plan = smmTakerPlan("3,3,3,3,1,1", recipes, worth, cap);
	check(plan[bomb] == 1 && plan[harpoon] == 1 && plan[gold] == 0 && plan[curse] == 1 && plan[tamale] == 0, "one delivery: the bomb first, then what is left");
	cap[bomb] = 0;
	plan = smmTakerPlan("3,3,3,3,1,1", recipes, worth, cap);
	check(!(plan contains bomb) && plan[gold] == 1 && plan[tamale] == 1, "a product nobody wants more of is not made");
	cap[bomb] = 9; worth[gold] = 6000; worth[bomb] = 10000;
	plan = smmTakerPlan("0,4,3,1,0,2", recipes, worth, cap);
	check(plan[bomb] == 1 && plan[gold] == 1, "gold is shared between the two");
	worth[bomb] = 10000; worth[gold] = 0; worth[curse] = 6000; worth[tamale] = 0; worth[harpoon] = 6000;
	plan = smmTakerPlan("2,2,3,2,0,1", recipes, worth, cap);
	check(plan[bomb] == 0 && plan[curse] == 1 && plan[harpoon] == 1, "two cheaper products beat the dearest one");
	check(count(smmTakerPlan("0,0,0,0,0,0", recipes, worth, cap)) == 0, "nothing from nothing");
	foreach it in recipes { worth[it] = 100 + it.to_int() % 7; cap[it] = 1000; }
	worth[bomb] = 10000;
	plan = smmTakerPlan("40,40,1824,40,12,12", recipes, worth, cap);
	check(plan[bomb] == 12 && smmTakerNodes <= kSmmTakerMaxNodes + 1000, "a large stock stays bounded, bombs first: " + smmTakerNodes);
}

void testCabinet() {
	float [int] worth; worth[10829] = 8820; worth[10833] = 134522; worth[10819] = 900;
	check(smmCabinetBestFrom("10816,10819,10829,10833", worth) == "10833", "the offer worth most");
	check(smmCabinetBestFrom("10816,10820,10828", worth) == "10820", "a real product before equipment when none has a price");
	check(smmCabinetBestFrom("", worth) == "", "nothing offered");
	check(smmCabinetProduct(10816) && smmCabinetProduct(10838) && !smmCabinetProduct(10815) && !smmCabinetProduct(0), "only the cabinet's products are offers");
	check(smmCabinetDamageFrom("cold|20261225", "20261225") == "cold" && smmCabinetDamageFrom("cold|20261225", "20261226") == ""
		&& smmCabinetDamageFrom("", "20261226") == "" && smmCabinetDamageFrom("cold|", "") == "", "a later fight voids the damage note");
	check(smmCabinetWineAdvice(5, 5, 0).contains_text("6 or more") && smmCabinetWineAdvice(40, 37, 2).contains_text("raise the lower by 3") && smmCabinetWineAdvice(8, 2, 8).contains_text("should be offered"), "the wine tie");

	SmmWorkshedReading [int] rows;
	check(smmCabinetNextProbe(rows).starts_with("read all five"), "read first");
	rows[0] = new SmmWorkshedReading("20261227", 10815, "evening", 1000, true, "ready=true;offers=10829,10824;mus=9;mys=4;mox=1;damage=", "10829");
	check(smmCabinetNextProbe(rows).contains_text("cold damage"), "then cold damage");
	rows[1] = new SmmWorkshedReading("20261228", 10815, "hand", 1001, true, "ready=true;offers=10833,10824;mus=9;mys=4;mox=1;damage=cold", "");
	check(smmCabinetNextProbe(rows).contains_text("tie the two"), "then the wine");
	rows[2] = new SmmWorkshedReading("20261229", 10815, "evening", 1001, true, "ready=true;offers=10829,10838;mus=9;mys=9;mox=1;damage=", "10838");
	check(smmCabinetNextProbe(rows).contains_text("Breathitin"), "Breathitin last");
	rows[3] = new SmmWorkshedReading("20261230", 10815, "evening", 1001, true, "ready=true;offers=10830", "10830");
	check(smmCabinetNextProbe(rows).contains_text("gave the cream: true; the tie gave the wine: true"), "all read");
}

SmmWorkshedReading cabinetRow(string day, string half, int turns, string offers, string taken) {
	return new SmmWorkshedReading(day, 10815, half, turns, half == "evening", "ready=true;offers=" + offers, taken);
}
SmmWorkshedReading takerRow(string day, string half, string before, string delivered, string left, string taken) {
	return new SmmWorkshedReading(day, 11687, half, 1000, half == "evening", "before=" + before + ";collected=true;delivered=" + delivered + ";left=" + left, taken);
}

void testRules() {
	SmmWorkshedReading [int] rows;
	foreach i, r in smmWorkshedRulesFrom(rows) check(r.verdict == "untested", "no evidence, no claim: " + r.name);
	rows[0] = cabinetRow("20261227", "evening", 1000, "10829", "10829");
	SmmWorkshedRule [int] rules = smmWorkshedRulesFrom(rows);
	check(rules[1].verdict == "yes" && rules[3].verdict == "untested", "an evening consult shows that consulting works after the nightcap");
	rows[1] = cabinetRow("20261228", "morning", 1000, "10829", "10829");
	check(smmWorkshedRulesFrom(rows)[3].verdict == "yes", "a consult the next morning, no turn later: the wait is cleared at rollover");
	rows[1] = cabinetRow("20261228", "morning", 1005, "", "");
	check(smmWorkshedRulesFrom(rows)[3].verdict == "no", "none could be taken: it is not");
	rows[1] = cabinetRow("20261228", "morning", 1020, "10829", "10829");
	check(smmWorkshedRulesFrom(rows)[3].verdict == "untested", "after 20 turns it says nothing");

	clear(rows);
	rows[0] = takerRow("20261227", "evening", "0,1,0,0,0,0", "3,4,3,3,1,1", "1,0,0,0,1,0", "11706:1");
	rules = smmWorkshedRulesFrom(rows);
	check(rules[0].verdict == "yes" && rules[2].verdict == "yes" && rules[4].verdict == "untested", "a late delivery and a craft after the nightcap");
	rows[0] = takerRow("20261227", "evening", "0,1,0,0,0,0", "0,1,0,0,0,0", "0,1,0,0,0,0", "");
	check(smmWorkshedRulesFrom(rows)[0].verdict == "no", "KoLmafia's delivered flag without supplies is no delivery");
	rows[0] = takerRow("20261227", "evening", "3,3,3,3,1,1", "3,3,3,3,1,1", "3,3,3,3,1,1", "");
	check(smmWorkshedRulesFrom(rows)[0].verdict == "untested", "one delivery's worth before and after cannot be told apart");
	rows[0] = takerRow("20261228", "morning", "0,0,0,0,0,0", "3,3,3,3,1,1", "3,0,0,2,1,0", "11706:1");
	rows[1] = takerRow("20261230", "evening", "3,0,0,2,1,0", "6,3,3,5,2,1", "0,0,0,0,0,0", "11706:1");
	check(smmWorkshedRulesFrom(rows)[4].verdict == "yes", "supplies left at the return are there at the next visit");
	rows[1] = takerRow("20261230", "evening", "3,0,0,2,1,0", "3,3,3,3,1,1", "0,0,0,0,0,0", "11706:1");
	rules = smmWorkshedRulesFrom(rows);
	check(rules[4].verdict == "no" && rules[0].verdict == "yes", "exactly one delivery there: the old supplies were lost, the new ones came");
}

void testCompare() {
	check(smmWorkshedNetFrom(20000, 1000, 1010, 600) == 16950 && smmWorkshedNetFrom(20000, 1000, -1, 0) == 20000, "net of missed train fights and noted costs");
	check(smmWorkshedCompareFrom(0, 0, 0, 0).contains_text("neither") && smmWorkshedCompareFrom(1, 0, 90000, 0).contains_text("TakerSpace is not measured")
		&& smmWorkshedCompareFrom(0, 3, 0, 22000).contains_text("cabinet is not measured"), "no winner before both are measured");
	check(smmWorkshedCompareFrom(1, 1, 18000, 22000).starts_with("undecided: the TakerSpace leads") && smmWorkshedCompareFrom(1, 1, 18000, 22000).contains_text("2 more times"), "then the better one twice more");
	check(smmWorkshedCompareFrom(1, 2, 18000, 22000).contains_text("1 more time") && smmWorkshedCompareFrom(3, 1, 18000, 22000).starts_with("undecided"), "it is the leader's visits that count");
	check(smmWorkshedCompareFrom(1, 3, 18000, 22000).starts_with("decided: the TakerSpace") && smmWorkshedCompareFrom(3, 1, 30000, 22000).starts_with("decided: the cold medicine cabinet"), "and then it is the default");
	check(smmWorkshedCompareFrom(3, 3, 20000, 20000).starts_with("undecided"), "a tie is no decision");
}

void testSurplus() {
	check(smmWorkshedListQuantityFrom("tenth", true, 48, 5.0, 0, 150) == 35, "a week of our share of sales");
	check(smmWorkshedListQuantityFrom("tenth", true, 48, 5.0, 30, 150) == 5 && smmWorkshedListQuantityFrom("sell", true, 48, 5.0, 40, 150) == 0, "counting what is listed");
	check(smmWorkshedListQuantityFrom("tenth", false, 48, 5.0, 0, 150) == 0, "goods whose pause does not hold are the spending step's");
	check(smmWorkshedListQuantityFrom("first", true, 48, 5.0, 0, 150) == 0 && smmWorkshedListQuantityFrom("unknown", true, 48, 5.0, 0, 150) == 0, "nothing the rule still wants");
	check(smmWorkshedListQuantityFrom("tenth", true, 3, 0, 0, 1.3) == 1 && smmWorkshedListQuantityFrom("tenth", true, 3, 0, 1, 1.3) == 0 && smmWorkshedListQuantityFrom("tenth", true, 3, 0, 0, 0.4) == 0, "a thin market: one at a time");
	check(smmWorkshedSpareFrom(1, 0, 0, 0, 1, 0) == 1 && smmWorkshedSpareFrom(12, 0, 0, 0, 12, 5) == 7 && smmWorkshedSpareFrom(12, 3, 0, 5, 9, 5) == 9 && smmWorkshedSpareFrom(4, 0, 0, 7, 4, 0) == 4,
		"nothing kept for an empty case, else the case's count and the operating keep");
	boolean [item] goods = smmWorkshedGoods();
	check((goods contains $item[Extrovermectin]) && (goods contains $item[Doc's Special Reserve Wine]) && (goods contains $item[harpoon])
		&& !(goods contains $item[packaged luxury garment]) && !(goods contains $item[golden pet rock]) && !(goods contains $item[ice crown]), "the goods listed here");
	foreach it in goods check(it.tradeable, it + " can be sold");
}

void main() {
	testRule();
	testWorth();
	testCraft();
	testCabinet();
	testRules();
	testCompare();
	testSurplus();
	string src = file_to_buffer("scripts/workshed.ash").to_string() + file_to_buffer("scripts/smmWorkshedGoods.ash").to_string();
	check(!src.contains_text("adv1(") && !src.contains_text("buy(") && !src.contains_text("abort("), "nothing here fights, buys or aborts");
	if (failures == 0) print("PASS smmWorkshedGoodsTest: " + checks + " checks");
	else print("FAILED smmWorkshedGoodsTest: " + failures + " of " + checks);
}
