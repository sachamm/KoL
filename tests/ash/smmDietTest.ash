// Offline tests for diet.ash (smmDiet.ash and smmDietOptimizer.ash): its
// spending rules (nothing bought above its average sale price, and the diet's
// own daily budget), planning under a budget, and the adventure bounds the
// stop point is built on. Run by tests/smmdaily-tests.sh in a logged-out
// KoLmafia. (They were tests/diet-spending.cjs and
// tests/nightcap-adventure-bounds.cjs for diet.js.)

import <smmDiet.ash>

int checks;
int failures;

void check(boolean ok, string what) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL: " + what, "red");
	}
}

void near(float got, float want, string what) {
	check(got - want < 0.0001 && want - got < 0.0001, what + ": got " + got + ", want " + want);
}

// --- the average sale price, as Pricegun gives it ---------------------------

string melange(string value, string sales, string history, int id) {
	return "{\"itemId\":" + id + ",\"sales\":" + sales + ",\"history\":" + history + ",\"value\":" + value + "}";
}

void testAverage() {
	string sales = "[{\"unitPrice\":215000}]";
	string history = "[{\"volume\":12}]";
	string dec = "{\"__decimal__\":\"216771.5\"}";
	near(smmDietParseAverage(melange(dec, sales, history, 1633), 1633), 216771.5, "a decimal value");
	near(smmDietParseAverage(melange("216771.5", sales, history, 1633), 1633), 216771.5, "a plain number");
	near(smmDietParseAverage(melange(dec, sales, history, 1633), 1634), 0, "another item's answer is unknown");
	near(smmDietParseAverage(melange(dec, "[]", history, 1633), 1633), 0, "no sales on record is unknown");
	near(smmDietParseAverage(melange(dec, sales, "[]", 1633), 1633), 0, "no history is unknown");
	near(smmDietParseAverage(melange("{\"__decimal__\":\"0\"}", sales, history, 1633), 1633), 0, "a zero value is unknown");
	near(smmDietParseAverage(melange("null", sales, history, 1633), 1633), 0, "a missing value is unknown");
	near(smmDietParseAverage("", 1633), 0, "no answer is unknown");
	near(smmDietParseAverage("<html>502 Bad Gateway</html>", 1633), 0, "an error page is unknown");
	near(smmDietParseAverage("null", 1633), 0, "null is unknown");
}

// --- the rule: the purchase of 2026-11-24 (326,000 against 216,771) ----------

void testRule() {
	check(smmDietAverageRule(326000, 216771.5, 0) == "drop", "above the average and none owned: left out");
	check(smmDietAverageRule(326000, 216771.5, 2) == "owned", "above the average with spare copies: only those");
	check(smmDietAverageRule(216771, 216771.5, 0) == "buy", "at the average: bought");
	check(smmDietAverageRule(150000, 216771.5, 0) == "buy", "under the average: bought");
	check(smmDietAverageRule(238448, 216771.5, 0) == "buy", "at the average plus 10%: bought");
	check(smmDietAverageRule(238449, 216771.5, 0) == "drop", "one Meat over the average plus 10%: left out");
	check(smmDietAverageRule(326000, 0, 0) == "drop", "unknown average: no unverified mall purchase");
}

// --- the most acquire may pay per copy ---------------------------------------

void testBuyCap() {
	float none = kSmmDietHuge;
	check(smmDietBuyCap(200000, 216771.5, none, 0) == 238448, "the slack on the plan never passes the average plus 10%");
	check(smmDietBuyCap(100000, 216771.5, none, 0) == 130000, "under the average the plan and its slack decide");
	check(smmDietBuyCap(326000, 216771.5, none, 0) == 238448, "a plan above the cap is still capped");
	check(smmDietBuyCap(1000, 0, none, 0) == 0, "unknown average: no purchase allowance");
	check(smmDietBuyCap(0, 216771.5, none, 0) == 0, "an unplanned item is not bought");
	check(smmDietBuyCap(100000, 216771.5, none, 2) == 130000, "no budget to mind: unchanged");
	check(smmDietBuyCap(100000, 216771.5, 150000, 2) == 75000, "two copies share the Meat left in the budget");
	check(smmDietBuyCap(100000, 216771.5, 500000, 2) == 130000, "plenty left: the plan and its slack decide");
	check(smmDietBuyCap(100000, 200000, 99, 1) == 99, "a price that rose past the budget is not paid");
	check(smmDietBuyCap(100000, 216771.5, 0, 1) == 0, "nothing left: nothing bought");
	check(smmDietBuyCap(100000, 216771.5, -500, 1) == 0, "an overspent budget buys nothing");
	check(smmDietCanAfford(500, 500) && !smmDietCanAfford(500, 499) && !smmDietCanAfford(1, 0) && smmDietCanAfford(1, kSmmDietHuge),
		"a store purchase or a speakeasy drink needs its price left in the budget");
	check(smmDietCanAfford(0, 0) && smmDietCanAfford(0, -100), "what costs nothing is allowed on a spent budget");
	check(smmDietSausageCost(3, 0, 0) == 666, "three sausages: 111 + 222 + 333");
	check(smmDietSausageCost(3, 5, 0) == 2331, "later sausages cost more");
	check(smmDietSausageCost(3, 0, 1000) == 0, "Meat already in the grinder pays for them");
	check(smmDietSausageCost(3, 0, 600) == 66, "or for part of them");
	check(smmDietSausageCost(0, 7, 0) == 0, "none to make costs nothing");
	check(smmDietFreeSausages(23, 0, 111) == 1, "the grinder's Meat covers the first sausage");
	check(smmDietFreeSausages(23, 0, 333) == 2, "or the first two");
	check(smmDietFreeSausages(23, 0, 0) == 0, "an empty grinder covers none");
	check(smmDietFreeSausages(2, 0, 100000) == 2, "never more than can be made");
}

// --- spare copies, as a test's own functions (called by name) ----------------

int spareNone(string name) { return 0; }
int spareTwoPlainFood(string name) { return name == "plain food" ? 2 : 0; }
int spareTwoFineFood(string name) { return name == "fine food" ? 2 : 0; }
int spareFourEach(string name) { return 4; }
int spareAll(string name) { return 23; }
int spareThreeSynth(string name) { return name == "peppermint sprout" || name == "Crimbo candied pecan" ? 3 : 0; }
int spareFiveSameSynth(string name) { return name == "peppermint sprout" ? 5 : 0; }
int [string] testCustomSpares;
int spareCustom(string name) { return testCustomSpares[name]; }
float [item] testLiveOwnedPrices;
float liveOwnedCustom(item it) { return testLiveOwnedPrices contains it ? testLiveOwnedPrices[it] : 0.0; }
boolean refreshUnverifiedSynth(DietPlan plan) { smmDietSynthVerifiedPair = ""; return true; }

// Simulated Stage 2 purchase callback for behavioral preflight testing.
int [item] testS2FillLimit;
int [item] testS2UnitPrice;
item testS2InterruptOn = $item[none];
int [item] testS2BuyCalls;
int stage2SimBuy(int qty, item it, int cap) {
	testS2BuyCalls[it] += 1;
	int unit = testS2UnitPrice contains it ? testS2UnitPrice[it] : cap;
	if (unit <= 0 || unit > cap) return 0;
	int canBuy = (testS2FillLimit contains it) ? min(qty, testS2FillLimit[it]) : qty;
	if (canBuy <= 0) return 0;
	int affordable = smmDietStage2TestMeat / unit;
	int filled = min(canBuy, affordable);
	if (filled <= 0) return 0;
	smmDietStage2TestMeat -= filled * unit;
	smmDietStage2TestTotal[it] += filled;
	smmDietStage2TestInv[it] += filled;
	smmDietStage2TestAvail[it] += filled;
	testCustomSpares[it.name] += filled;
	if (it == testS2InterruptOn) {
		smmDietStage2TestInterrupted = true;
		testS2InterruptOn = $item[none];
	}
	return filled;
}

// with nothing left in the budget, sausages are limited to the free ones
string grind(int free) {
	DietItem [int] list;
	DietItem e = smmDietNewItem("magical sausage");
	e.type = "simple";
	e.price = 1332;
	e.owned = true;
	e.limit = 23;
	e.free = free;
	list[0] = e;
	smmDietRestrictToOwned(list, "spareNone");
	string out = "";
	foreach i, x in list out += x.limit + "@" + to_int(x.price) + " ";
	return out;
}

void testRestrict() {
	check(grind(1) == "1@1 ", "one the grinder already paid for stays in a zero-budget plan");
	check(grind(5) == "5@1 ", "as do sausages already made");
	check(grind(0) == "", "with none free, sausages leave the plan");
}

// --- planning under a budget -------------------------------------------------

DietSettings toySettings(float value) {
	DietSettings s = new DietSettings();
	s.advValue = value;
	s.classid = 1;
	s.overdrinkCandidates = true;
	s.rolloverGain = 40;
	s.workshed = "none";
	s.organs = dtoSize(15, 14, 15);
	s.base = dtoSize(15, 14, 15);
	s.ode = true;
	return s;
}

DietItem toy(string name, float adv, string type, int f, int d, int sp, float price) {
	DietItem e = smmDietNewItem(name);
	e.advmin = adv;
	e.advmax = adv;
	e.type = type;
	if (type != "") {
		e.hasSize = true;
		e.size = dtoSize(f, d, sp);
	}
	e.price = price;
	return e;
}

void market() {
	clear(dietConsumables);
	smmDietAdd(toy("fine food", 30, "food", 5, 0, 0, 60000));
	smmDietAdd(toy("plain food", 20, "food", 5, 0, 0, 10000));
	smmDietAdd(toy("fine drink", 12, "booze", 0, 2, 0, 20000));
	smmDietAdd(toy("plain drink", 8, "booze", 0, 2, 0, 3000));
	smmDietAdd(toy("spleen thing", 5, "spleen", 0, 0, 3, 4000));
	DietItem melange = toy("spice melange", 0, "extender", -3, -3, 0, 200000);
	melange.limit = 1;
	smmDietAdd(melange);
}

record ToyFit {
	float value;
	float toBuy;
	boolean over;
	boolean ownedOnly;
	int [string] units;
};

ToyFit toyFit(DietSettings s, float room, string refreshFn, string spareFn) {
	SmmDietFit fit = smmDietFitPlan(smmDietPlanDay(s, false), s, false, room, refreshFn, spareFn);
	ToyFit t = new ToyFit();
	t.value = s.advValue;
	t.toBuy = fit.toBuy;
	t.over = fit.over;
	t.ownedOnly = fit.ownedOnly;
	t.units = smmDietPlanUnits(fit.plan);
	return t;
}

ToyFit fitMarket(float room, string refreshFn, string spareFn) {
	market();
	dietSemirareValue = 30000;
	return toyFit(toySettings(5000), room, refreshFn, spareFn);
}

string unitList(int [string] units) {
	string out = "";
	foreach name, n in units if (n != 0) out += name + "=" + n + " ";
	return out;
}

boolean meltdown;
boolean dropMelange(DietPlan plan) {
	if (meltdown) return false;
	foreach c, e in dietConsumables if (e.name == "spice melange") remove dietConsumables[c];
	meltdown = true;
	return true;
}

void testBudget() {
	ToyFit free = fitMarket(kSmmDietHuge, "", "spareNone");
	check(free.value == 5000, "with room to spare an adventure keeps its value");
	check(!free.over, "and the plan is within budget");
	check(free.units["fine food"] > 0 && free.toBuy > 100000, "the unconstrained toy day buys the fine food: " + unitList(free.units));
	market();
	near(smmDietPlanPurchaseCost(free.units, dietConsumables, "spareNone"), free.toBuy, "the cost is the units at their prices");

	ToyFit tight = fitMarket(free.toBuy - 1, "", "spareNone");
	check(tight.value < 5000, "over budget, the plan values an adventure lower");
	check(tight.toBuy <= free.toBuy - 1 && !tight.over, "and then fits the budget");
	check(tight.toBuy > 0 && !tight.ownedOnly, "a tight budget still buys the cheap adventures");

	// no room at all: only what is owned, at the full value of an adventure
	foreach room in $floats[0, -50000] {
		ToyFit broke = fitMarket(room, "", "spareTwoPlainFood");
		check(broke.toBuy == 0, "no budget left: nothing is bought");
		check(!broke.over, "and that plan is allowed");
		check(broke.ownedOnly, "it is made from owned copies only");
		check(broke.value == 5000, "at the full value of an adventure");
		check(unitList(broke.units) == "plain food=2 ", "it uses the spare copies and nothing else: " + unitList(broke.units));
	}
	// a budget too small for any purchase worth making ends the same way
	ToyFit crumbs = fitMarket(100, "", "spareTwoPlainFood");
	check(crumbs.toBuy == 0 && !crumbs.over && crumbs.ownedOnly && crumbs.value == 5000, "a budget nothing fits in buys nothing");

	// spare copies owned are not purchases
	ToyFit owned = fitMarket(kSmmDietHuge, "", "spareTwoFineFood");
	near(owned.toBuy, free.toBuy - 2 * 60000, "copies already owned cost nothing");
	DietItem [int] mixed;
	mixed[0] = toy("a", 0, "", 0, 0, 0, 100);
	mixed[1] = toy("b", 0, "", 0, 0, 0, 100);
	mixed[1].owned = true;
	mixed[2] = toy("c", 0, "", 0, 0, 0, 100);
	mixed[2].speakeasy = 1;
	mixed[3] = toy("d", 0, "", 0, 0, 0, 100);
	int [string] abc = {"a": 3, "b": 3, "c": 3};
	near(smmDietPlanPurchaseCost(abc, mixed, "spareNone"), 303, "owned-only entries cost nothing, nor unplanned ones; a speakeasy drink costs its own price");
}

// every paid resource is in the estimate, not only store purchases
DietRow toyRow(string name) {
	DietRow r = new DietRow();
	r.name = name;
	r.amount = 1;
	return r;
}

void testPaidUnits() {
	DietPlan paid = new DietPlan();
	paid.rows[0] = toyRow("Ancestral Recall");
	paid.rows[1] = toyRow("wine");
	dtoNote(paid.rows[1], "effect", "wish for", "Refined Palate", false);
	paid.rows[2] = toyRow("other wine");
	dtoNote(paid.rows[2], "effect", "wish for", "Refined Palate", false);
	paid.rows[3] = toyRow("salad");
	dtoNote(paid.rows[3], "item", "using", "fork", true);
	paid.parts[0, 2] = 10;
	paid.parts[1, 1] = 2;
	paid.parts[2, 3] = 3;
	paid.parts[3, 1] = 1;
	paid.parts[3, 3] = 1;
	int [string] u = smmDietPlanUnits(paid);
	check(unitList(u) == "blue mana=10 fork=2 other wine=3 pocket wish=1 salad=2 wine=2 ",
		"Ancestral Recall uses blue mana, and one wish serves every drink it helps: " + unitList(u));

	DietItem [int] paidFor;
	paidFor[0] = toy("blue mana", 0, "", 0, 0, 0, 10000);
	paidFor[1] = toy("Lucky Lindy", 0, "booze", 0, 1, 0, 0);
	paidFor[1].speakeasy = 500;
	paidFor[2] = toy("magical sausage", 1, "simple", 0, 0, 0, 1332);
	paidFor[2].owned = true;
	paidFor[3] = toy("pocket wish", 0, "", 0, 0, 0, 50000);
	int [string] mana = {"blue mana": 10};
	near(smmDietPlanPurchaseCost(mana, paidFor, "spareNone"), 100000, "the mana behind Ancestral Recall is a purchase");
	near(smmDietPlanPurchaseCost(mana, paidFor, "spareFourEach"), 60000, "less the mana already owned");
	int [string] lindy = {"Lucky Lindy": 3};
	near(smmDietPlanPurchaseCost(lindy, paidFor, "spareNone"), 1500, "speakeasy drinks cost Meat");
	int [string] sausages = {"magical sausage": 23};
	near(smmDietPlanPurchaseCost(sausages, paidFor, "spareAll"), 23 * 1332, "so does grinding sausages");
	int [string] wish = {"pocket wish": 1};
	near(smmDietPlanPurchaseCost(wish, paidFor, "spareNone"), 50000, "and a wish");
}

// with nothing left, the optimizer is not offered them either
ToyFit fitPaid(float room) {
	market();
	smmDietAdd(toy("blue mana", 0, "", 0, 0, 0, 10000));
	DietItem lindy = toy("Lucky Lindy", 6, "booze", 0, 1, 0, 0);
	lindy.speakeasy = 500;
	smmDietAdd(lindy);
	dietSemirareValue = 30000;
	DietSettings s = toySettings(5000);
	s.speakeasy = true;
	s.speakeasyLeft = 3;
	s.recall = true;
	s.recallLeft = 10;
	return toyFit(s, room, "", "spareNone");
}

void testPaidPlans() {
	ToyFit rich = fitPaid(kSmmDietHuge);
	check(rich.units["blue mana"] == 10 && rich.units["Lucky Lindy"] > 0, "with room, the toy day casts Ancestral Recall and drinks at the speakeasy: " + unitList(rich.units));
	foreach room in $floats[0, 1] {
		ToyFit poor = fitPaid(room);
		check(poor.toBuy == 0 && poor.units["blue mana"] == 0 && poor.units["Lucky Lindy"] == 0,
			"a budget of " + room + " pays for no mana and no speakeasy drink: " + unitList(poor.units));
	}

	// a refresh that takes an overpriced item off the list re-plans without
	// it, and that alone does not lower the value of an adventure
	meltdown = false;
	ToyFit capped = fitMarket(kSmmDietHuge, "dropMelange", "spareNone");
	check(capped.value == 5000, "a price change is not a budget squeeze");
	check(capped.units["spice melange"] == 0, "the dropped item is out of the plan");
}

// --- adventure bounds and the rollover cap -------------------------------------
// (the stop point is planned on the top of each adventure range)

void bounds(DietItem it, boolean [string] opts, float average, float maximum, string what) {
	float mean = dtoCalculateAdventures(it, opts, false);
	float top = dtoCalculateAdventures(it, opts, true);
	near(mean, average, what + ": average");
	near(top, maximum, what + ": maximum");
	int spec = dtoNewSpec(it);
	dtoSpecs[spec].adv = mean;
	dtoSpecs[spec].hasAdvmax = true;
	dtoSpecs[spec].advmax = top;
	DietRow row = toyRow(it.name);
	row.spec = spec;
	float spread = smmDietHalfRange(row);
	int stop = floor(200 - 40 - mean - spread + kDietEpsilon);
	check(stop + top + 40 <= 200, what + ": the maximum roll fits under the rollover cap");
}

DietItem ranged(string name, string type, string itemClass, int f, int d) {
	DietItem e = toy(name, 10, type, f, d, 0, 1);
	e.advmax = 14;
	e.itemClass = itemClass;
	return e;
}

void testBounds() {
	dtoS = toySettings(5000);
	dtoS.classid = 1;
	bounds(ranged("beer", "booze", "beer", 0, 1), $strings[frosty mug], 18.8, 22, "a beer in a frosty mug");
	bounds(ranged("salad", "food", "salad", 1, 0), $strings[salad fork], 18.2, 21, "a salad with the fork");
	bounds(ranged("wine", "booze", "wine", 0, 1), $strings[brie, frosty mug], 19.4, 23, "a wine with brie in a frosty mug");
	dtoS.ring = true;
	bounds(ranged("wine", "booze", "wine", 0, 1), $strings[brie, frosty mug], 21.6, 25, "and with the pinky ring");
	dtoS.ring = false;
	dtoS.ode = false;
	bounds(ranged("beer", "booze", "beer", 0, 1), $strings[frosty mug], 17.8, 21, "without Ode to Booze, a drink gives its drunkenness less");
}

// --- the phases ----------------------------------------------------------------

void testPhases() {
	// The toy day: what is planned for the base organs is phase 1, and a
	// drink is picked for phase 4.
	market();
	dietSemirareValue = 30000;
	DietSettings s = toySettings(5000);
	s.base = dtoSize(10, 14, 15);  // 5 fullness only with the organ gear
	DietPlan plan = smmDietPlanDay(s, false);
	int early = 0;
	int late = 0;
	foreach i, r in plan.rows {
		if (r.isNightcap) continue;
		int [int] sz = smmDietUnitSize(r);
		early += sz[0] * plan.parts[i, 1];
		late += sz[0] * plan.parts[i, 3];
	}
	check(early <= 10 + 3, "phase 1 fits the base stomach (with the melange's 3): " + early);
	check(late > 0, "the food that needs the gear's space waits for phase 3: " + late);
	check(plan.hasOverdrink && plan.parts[count(plan.rows) - 1, 4] == 1, "one overdrink in phase 4");
	check(plan.stopAt >= 0, "a stop point: " + plan.stopAt);
}

// --- options -------------------------------------------------------------------

void testArgs() {
	string [string] o = smmDietParseArgs("finish yes value=4500 exclude=a b|c noRefresh");
	check(o["finish"] == "true" && o["yes"] == "true" && o["value"] == "4500" && o["noRefresh"] == "true", "the options");
	check(o["exclude"] == "a b|c", "an item name can hold spaces: " + o["exclude"]);
	check(smmDietParseArgs("nightcap") contains "finish", "nightcap is finish");
	check(smmDietBudget(smmDietParseArgs("budget=1234")) == 1234, "budget=N");
	string [string] pre = smmDietParseArgs("turngen fillBase sweat yes");
	check(pre["turngen"] == "true" && pre["fillBase"] == "true" && pre["sweat"] == "true" && pre["yes"] == "true", "fillBase and sweat parse as standalone options");
	check(smmDietShouldCastSweat(smmDietParseArgs("finish yes")), "finish casts ready sweat");
	check(smmDietShouldCastSweat(smmDietParseArgs("turngen sweat yes")), "sweat option enables ready sweat casts before finish");
	check(!smmDietShouldCastSweat(smmDietParseArgs("execute yes")) && !smmDietShouldCastSweat(smmDietParseArgs("turngen yes")), "plain execute/turngen leaves sweat alone");
	check(!smmDietShouldCastSweat(smmDietParseArgs("turngen sweat organs=5,5,5")), "explicit organs override suppresses sweat casts");
}

void testGarboCoordination() {
	// Scenario: base organs 15/19/15, gear+Stooper add +2/+2/+0 -> 17/21/15.
	// With 4-fullness food and Three Sheets (3 liver, rollover bonus), an
	// uncoordinated whole-day split leaves empty base slots that garbo fills.
	clear(dietConsumables);
	smmDietAdd(toy("big food", 24, "food", 4, 0, 0, 10000));
	smmDietAdd(toy("small food", 6, "food", 1, 0, 0, 2000));
	smmDietAdd(toy("fine drink", 12, "booze", 0, 2, 0, 5000));
	smmDietAdd(toy("small drink", 6, "booze", 0, 1, 0, 2500));
	DietItem sheets = toy("Three Sheets to the Wind", 12, "booze", 0, 3, 0, 15000);
	sheets.bonusadv = 10;
	sheets.limit = 1;
	smmDietAdd(sheets);
	smmDietAdd(toy("spleen thing", 5, "spleen", 0, 0, 3, 4000));
	DietItem tofu = toy("essential tofu", 5, "simple", 0, 0, 0, 5000);
	tofu.limit = 1;
	smmDietAdd(tofu);
	DietItem sausage = toy("magical sausage", 1, "simple", 0, 0, 0, 500);
	sausage.owned = true;
	sausage.eat = true;
	sausage.limit = 5;
	smmDietAdd(sausage);
	dietSemirareValue = 30000;

	DietSettings full = toySettings(4500);
	full.organs = dtoSize(17, 21, 15);
	full.base = dtoSize(15, 19, 15);
	full.stooper = true;
	full.gear[0] = smmDietGear("angelbone chopsticks", "acc1", smmDietCapacityGear["angelbone chopsticks"], false);
	DietPlan wholePlan = smmDietPlanDay(full, false);
	int wholeP1Food = 0;
	int wholeP1Booze = 0;
	foreach i, r in wholePlan.rows {
		if (r.isNightcap) continue;
		int [int] sz = smmDietUnitSize(r);
		wholeP1Food += sz[0] * wholePlan.parts[i, 1];
		wholeP1Booze += sz[1] * wholePlan.parts[i, 1];
	}
	check(wholeP1Booze < 19, "without fillBase, Three Sheets (3 liver) exceeds +2 extra liver and leaves base liver open: " + wholeP1Booze);

	// With fillBase: gear/Stooper/overdrink/Three Sheets are deferred to finish,
	// so phase 1 fills 100% of base organs and phase 2 collects turngen (tofu, sausages).
	DietSettings baseOnly = toySettings(4500);
	baseOnly.organs = dtoSize(17, 21, 15);
	baseOnly.base = dtoSize(15, 19, 15);
	baseOnly.stooper = true;
	baseOnly.gear[0] = smmDietGear("angelbone chopsticks", "acc1", smmDietCapacityGear["angelbone chopsticks"], false);
	smmDietApplyFillBase(baseOnly);
	check(baseOnly.fillBase && !baseOnly.stooper && count(baseOnly.gear) == 0 && !baseOnly.overdrinkCandidates,
		"fillBase clears capacity gear, Stooper and overdrink candidates");
	check(baseOnly.organs[0] == 15 && baseOnly.organs[1] == 19 && baseOnly.organs[2] == 15,
		"fillBase plans for base organs only");
	check(baseOnly.excluded["Three Sheets to the Wind"], "fillBase defers rollover-only Three Sheets to the Wind to finish");

	// Simulate smmDietBuildConsumables exclusion of Three Sheets to the Wind.
	foreach c, e in dietConsumables if (baseOnly.excluded[e.name]) remove dietConsumables[c];
	DietPlan prePlan = smmDietPlanDay(baseOnly, false);
	int p1Food = 0;
	int p1Booze = 0;
	int p1Spleen = 0;
	int p2Units = 0;
	int p3Units = 0;
	foreach i, r in prePlan.rows {
		int [int] sz = smmDietUnitSize(r);
		p1Food += sz[0] * prePlan.parts[i, 1];
		p1Booze += sz[1] * prePlan.parts[i, 1];
		p1Spleen += sz[2] * prePlan.parts[i, 1];
		p2Units += prePlan.parts[i, 2];
		p3Units += prePlan.parts[i, 3];
	}
	check(p1Food == 15 && p1Booze == 19 && p1Spleen == 15,
		"fillBase fills 100% of base organs before garbo: " + p1Food + "/" + p1Booze + "/" + p1Spleen);
	check(p3Units == 0 && !prePlan.hasOverdrink, "fillBase leaves nothing in phases 3-4");
	check(p2Units == 6, "phase 2 collects tofu and all 5 sausages for pre-garbo turngen: " + p2Units);
}

// Regression ideas retained from the superseded independent JS planner.
void testChocolateStock() {
	clear(dietConsumables);
	DietSettings s=toySettings(1000);
	s.organs=dtoSize(0,0,0); s.base=dtoSize(0,0,0);
	s.overdrinkCandidates=false;
	s.chocCigar=1; s.chocVita=2; s.chocSculpture=3;
	DietItem fancy=toy("fancy chocolate",0,"",0,0,0,1);
	fancy.limit=1; fancy.owned=true;
	smmDietAdd(fancy);
	smmDietAdd(toy("chocolate seal-clubbing club",0,"",0,0,0,1));
	smmDietAdd(toy("chocolate cigar",0,"",0,0,0,1));
	smmDietAdd(toy("vitachoconutriment capsule",0,"",0,0,0,1));
	smmDietAdd(toy("fancy chocolate sculpture",0,"",0,0,0,1));
	DietResult result=smmDietOptimize(s);
	int [string] units;
	float turns;
	foreach i, row in result.rows { units[row.name]+=row.amount; turns+=row.turns; }
	check(units["fancy chocolate"]==1 && units["chocolate seal-clubbing club"]==2,"finite fancy stock and class chocolates share the daily pool");
	check(units["chocolate cigar"]==2 && units["vitachoconutriment capsule"]==1 && units["fancy chocolate sculpture"]==0,"independent chocolate counters retain their own remaining tiers");
	near(turns,13,"limited mixed chocolate stock has only its real marginal turns");
	check(dietConsumables[0].limit==1,"planning does not consume the caller's stock bound");
	clear(dietConsumables); smmDietAdd(fancy);
	result=smmDietOptimize(s);
	check(count(result.rows)==1 && result.rows[0].amount==1 && result.rows[0].turns==5,"one spare chocolate cannot become three servings");
	result=smmDietOptimize(s);
	check(count(result.rows)==1 && result.rows[0].amount==1,"replanning starts with a fresh per-plan stock count");
	clear(dietConsumables);
	smmDietAdd(toy("chocolate turtle totem",0,"",0,0,0,1));
	result=smmDietOptimize(s);
	check(count(result.rows)==1 && result.rows[0].amount==2 && result.rows[0].turns==3,"other-class chocolates retain their two profitable tiers");
	s.chocFancy=3;
	check(count(smmDietOptimize(s).rows)==0,"an exhausted shared chocolate counter produces no serving");
}

void testReservations() {
	DietSpec spec; spec.hasSize=true; spec.size=dtoSize(2,1,0);
	int id=count(dtoSpecs); dtoSpecs[id]=spec;
	DietRow row; row.name="reservation fixture"; row.spec=id;
	check(smmDietResourceCosts(row)["organ.stomach"]==2 && smmDietResourceCosts(row)["organ.liver"]==1,"diet units declare all positive modeled organ costs");
	row.mime=true;
	check(smmDietResourceCosts(row)["organ.liver"]==0,"the shotglass's genuinely free liver unit is retained in the diet model");
	SmmRPResource [string] pools;
	SmmRPReservation [int] holds;
	holds[0]=new SmmRPReservation("organ.stomach","other.task",1);
	holds[1]=new SmmRPReservation("organ.liver","other.task",1);
	check(!smmDietResourcesReady(row,"diet.fixture",pools,holds),"unknown logged-out space cannot breach another task's hold");
	pools["organ.stomach"]=new SmmRPResource("stomach",3,true,"");
	check(smmDietResourcesReady(row,"diet.fixture",pools,holds),"a shotglass unit fits exactly above the stomach hold without touching held liver space");
	row.mime=false;
	check(!smmDietResourcesReady(row,"diet.fixture",pools,holds),"a normal drink cannot use the held liver capacity");
	row.isNightcap=true; spec.size=dtoSize(0,0,0); dtoSpecs[id]=spec;
	check(!smmDietResourcesReady(row,"diet.fixture",pools,holds),"overdrinking cannot invalidate a liver hold even with a nominally zero-size row");
	row.isNightcap=false;
	check(smmDietResourcesReady(row,"diet.fixture",pools,holds),"organ-free turn generation remains eligible");
	clear(holds); row.isNightcap=true;
	check(smmDietResourcesReady(row,"diet.fixture",pools,holds),"without other owners' holds the native nightcap policy is preserved");
 row.name=$item[magical sausage].name; row.isNightcap=false;
 pools["food.sausage"]=new SmmRPResource("daily sausage capacity",2,true,"");
 holds[0]=new SmmRPReservation("food.sausage","recovery",2);
 check(smmDietResourceCosts(row)["food.sausage"]==1 && smmDietResourceCosts(row)["organ.stomach"]==0,"a zero-fullness diet sausage still declares its daily use");
 check(!smmDietResourcesReady(row,"diet.fixture",pools,holds),"diet refuses a sausage when all remaining daily uses belong to recovery");
 pools["food.sausage"].remaining=3;
 check(smmDietResourcesReady(row,"diet.fixture",pools,holds),"diet may consume the unreserved sausage use");
 check(smmDietResourcesReady(row,"recovery",pools,holds),"the recovery owner may spend its own daily sausage hold");
	remove dtoSpecs[id];
}

void testReservedOrgans() {
	SmmRPReservation [int] entries;
	entries[0] = new SmmRPReservation("organ.liver", "quest", 2);
	entries[1] = new SmmRPReservation("organ.spleen", "diet", 5);
	entries[2] = new SmmRPReservation("organ.stomach", "route", 20);
	entries[3] = new SmmRPReservation("mp.current", "quest", 100);
	int [int] reserved = smmDietReservedOrgans(entries);
	check(reserved[0] == 20 && reserved[1] == 2 && reserved[2] == 0, "other owners' organ holds count, the diet's own does not");
	int [int] left = smmDietLessReserved(dtoSize(15, 19, 4), reserved);
	check(left[0] == 0 && left[1] == 17 && left[2] == 4, "reserved space is taken off, never below zero");
	SmmRPReservation [int] none;
	int [int] all = smmDietLessReserved(dtoSize(15, 19, 4), smmDietReservedOrgans(none));
	check(all[0] == 15 && all[1] == 19 && all[2] == 4, "no holds: the whole organ is the diet's");
}

void testThreeSheetsRolloverBonus() {
	// 1. Helper gating: Wetted Whistle (+10 rollover adv, 1 turn) survives only
	// when no turns follow finish (overdrunkTurns == 0 && !hasSink) and rollover
	// has room under the 200-adventure cap.
	DietSettings allow = toySettings(4500);
	allow.rolloverGain = 40;
	allow.overdrunkTurns = 0;
	allow.hasSink = false;
	check(smmDietAllowRolloverEffectBonus(allow), "no overdrunk turns, no sink, under cap: rollover effect bonus allowed");

	DietSettings withOverdrunk = toySettings(4500);
	withOverdrunk.rolloverGain = 40;
	withOverdrunk.overdrunkTurns = 5;
	withOverdrunk.hasSink = false;
	check(!smmDietAllowRolloverEffectBonus(withOverdrunk), "overdrunkTurns > 0: rollover effect bonus disallowed");

	DietSettings withSink = toySettings(4500);
	withSink.rolloverGain = 40;
	withSink.overdrunkTurns = 0;
	withSink.hasSink = true;
	withSink.sinkName = "overdrunk adventures";
	withSink.sinkValue = 3000;
	check(!smmDietAllowRolloverEffectBonus(withSink), "hasSink = true: rollover effect bonus disallowed");

	DietSettings nearCap = toySettings(4500);
	nearCap.rolloverGain = 195;
	nearCap.overdrunkTurns = 0;
	nearCap.hasSink = false;
	check(!smmDietAllowRolloverEffectBonus(nearCap), "rolloverGain = 195 (under 10 room): rollover effect bonus disallowed");

	DietSettings atCap = toySettings(4500);
	atCap.rolloverGain = 200;
	atCap.overdrunkTurns = 0;
	atCap.hasSink = false;
	check(!smmDietAllowRolloverEffectBonus(atCap), "rolloverGain = 200: rollover effect bonus disallowed");

	DietSettings exactRoom = toySettings(4500);
	exactRoom.rolloverGain = 190;
	exactRoom.overdrunkTurns = 0;
	exactRoom.hasSink = false;
	check(smmDietAllowRolloverEffectBonus(exactRoom), "rolloverGain = 190 (exactly 10 room): helper allows bonus before cap trim");

	// 2. smmDietBuildConsumables sets bonusadv = 10 only when allowed, and 0
	// otherwise (while preserving the 3-arg backward-compatible overload).
	boolean [string] noneExcluded;
	float [string] noRates;
	SmmDietPrice seeded = new SmmDietPrice();
	seeded.ok = true;
	seeded.price = 14000;
	clear(smmDietPriceCache);
	smmDietPriceCache[$item[Three Sheets to the Wind]] = seeded;
	smmDietBuildConsumables(noneExcluded, 0, noRates, false);
	boolean foundOff = false;
	foreach c, e in dietConsumables {
		if (e.name == $item[Three Sheets to the Wind].name) {
			foundOff = true;
			near(e.bonusadv, 0, "smmDietBuildConsumables(..., false) sets Three Sheets bonusadv to 0");
			check(e.limit == 0, "Three Sheets has no artificial limit = 1 when rollover bonus is disabled");
		}
	}
	check(foundOff, "Three Sheets present when building consumables with bonus disabled");

	smmDietPriceCache[$item[Three Sheets to the Wind]] = seeded;
	smmDietBuildConsumables(noneExcluded, 0, noRates, true);
	boolean foundOn = false;
	foreach c, e in dietConsumables {
		if (e.name == $item[Three Sheets to the Wind].name) {
			foundOn = true;
			near(e.bonusadv, 10, "smmDietBuildConsumables(..., true) sets Three Sheets bonusadv to 10");
			check(e.limit == 1, "Three Sheets keeps limit = 1 when rollover bonus is credited");
		}
	}
	check(foundOn, "Three Sheets present when building consumables with bonus enabled");

	smmDietPriceCache[$item[Three Sheets to the Wind]] = seeded;
	smmDietBuildConsumables(noneExcluded, 0, noRates);
	boolean foundCompat = false;
	foreach c, e in dietConsumables {
		if (e.name == $item[Three Sheets to the Wind].name) {
			foundCompat = true;
			near(e.bonusadv, 10, "3-arg smmDietBuildConsumables overload retains backward-compatible bonusadv = 10");
		}
	}
	check(foundCompat, "Three Sheets present with 3-arg overload");
	clear(smmDietPriceCache);

	// 3. End-to-end planning with Three Sheets (3 drunk, 6 base adv, 14,000 meat)
	// vs plain drink (3 drunk, 10 adv, 5,000 meat) at 4,500 meat/adv:
	// - with +10 bonus: Three Sheets = 16 adv (58,000 value) beats plain drink (40,000)
	// - without bonus:  Three Sheets = 6 adv (13,000 value) loses to plain drink (40,000)
	clear(dietConsumables);
	DietItem sheets = toy("Three Sheets to the Wind", 6, "booze", 0, 3, 0, 14000);
	sheets.bonusadv = 10;
	sheets.limit = 1;
	smmDietAdd(sheets);
	smmDietAdd(toy("plain drink", 10, "booze", 0, 3, 0, 5000));
	dietSemirareValue = 30000;

	// Case A: overdrunkTurns == 0 && !hasSink -> Three Sheets gets +10 and goes to phase 3
	DietSettings sClean = toySettings(4500);
	sClean.organs = dtoSize(0, 6, 0);
	sClean.base = dtoSize(0, 6, 0);
	sClean.overdrinkCandidates = false;
	sClean.ode = false;
	sClean.rolloverGain = 40;
	sClean.overdrunkTurns = 0;
	sClean.hasSink = false;
	DietPlan pClean = smmDietPlanDay(sClean, false);
	int [string] uClean = smmDietPlanUnits(pClean);
	check(uClean["Three Sheets to the Wind"] == 1 && uClean["plain drink"] == 1,
		"with overdrunkTurns == 0 && !hasSink, Three Sheets wins one 3-drunk slot: " + unitList(uClean));
	boolean cleanInP3 = false;
	float cleanTurns = 0;
	foreach i, r in pClean.rows {
		if (r.name == "Three Sheets to the Wind") {
			cleanInP3 = pClean.parts[i, 3] == 1 && pClean.parts[i, 1] == 0;
			cleanTurns = r.turns;
		}
	}
	check(cleanInP3, "with bonus credited, Three Sheets is placed in phase 3");
	near(cleanTurns, 16, "with overdrunkTurns == 0 && !hasSink, Three Sheets gets 6 base + 10 bonus turns");
	check(pClean.stopAt == 144, "stopAt reserves room for Three Sheets's 16 rollover turns (200 - 40 - 16 = 144): " + pClean.stopAt);

	// Case B: overdrunkTurns > 0 -> Three Sheets gets bonusadv = 0 and loses to plain drink
	DietSettings sOver = toySettings(4500);
	sOver.organs = dtoSize(0, 6, 0);
	sOver.base = dtoSize(0, 6, 0);
	sOver.overdrinkCandidates = false;
	sOver.ode = false;
	sOver.rolloverGain = 40;
	sOver.overdrunkTurns = 5;
	sOver.hasSink = false;
	DietPlan pOver = smmDietPlanDay(sOver, false);
	int [string] uOver = smmDietPlanUnits(pOver);
	check(uOver["Three Sheets to the Wind"] == 0 && uOver["plain drink"] == 2,
		"with overdrunkTurns > 0, Three Sheets loses its phantom +10 and plain drink fills all 6 liver: " + unitList(uOver));
	near(dietConsumables[0].bonusadv, 10, "planning does not mutate caller's dietConsumables bonusadv");

	// Case C: hasSink = true -> Three Sheets gets bonusadv = 0 and loses to plain drink
	DietSettings sSink = toySettings(4500);
	sSink.organs = dtoSize(0, 6, 0);
	sSink.base = dtoSize(0, 6, 0);
	sSink.overdrinkCandidates = false;
	sSink.ode = false;
	sSink.rolloverGain = 40;
	sSink.overdrunkTurns = 0;
	sSink.hasSink = true;
	sSink.sinkName = "overdrunk adventures";
	sSink.sinkValue = 3000;
	DietPlan pSink = smmDietPlanDay(sSink, false);
	int [string] uSink = smmDietPlanUnits(pSink);
	check(uSink["Three Sheets to the Wind"] == 0 && uSink["plain drink"] == 2,
		"with hasSink = true, Three Sheets loses its phantom +10 and plain drink fills all 6 liver: " + unitList(uSink));

	// Case D: sole booze check -> valued strictly at base 6 turns and placed in phase 1
	// when overdrunkTurns > 0 or hasSink = true (not forced into phase 3).
	clear(dietConsumables);
	DietItem sole = toy("Three Sheets to the Wind", 6, "booze", 0, 3, 0, 14000);
	sole.bonusadv = 10;
	sole.limit = 1;
	smmDietAdd(sole);

	sOver.organs = dtoSize(0, 3, 0);
	sOver.base = dtoSize(0, 3, 0);
	DietPlan pSoleOver = smmDietPlanDay(sOver, false);
	check(count(pSoleOver.rows) == 1, "sole Three Sheets planned when overdrunkTurns > 0");
	near(pSoleOver.rows[0].turns, 6, "with overdrunkTurns > 0, Three Sheets is valued at base 6 turns only");
	near(pSoleOver.rows[0].value, 6 * 4500 - 14000, "with overdrunkTurns > 0, Three Sheets value reflects base turns only");
	check(pSoleOver.parts[0, 1] == 1 && pSoleOver.parts[0, 3] == 0,
		"with bonusadv == 0 (overdrunkTurns > 0), Three Sheets stays in phase 1 instead of phase 3");

	sSink.organs = dtoSize(0, 3, 0);
	sSink.base = dtoSize(0, 3, 0);
	DietPlan pSoleSink = smmDietPlanDay(sSink, false);
	check(count(pSoleSink.rows) == 1, "sole Three Sheets planned when hasSink = true");
	near(pSoleSink.rows[0].turns, 6, "with hasSink = true, Three Sheets is valued at base 6 turns only");
	near(pSoleSink.rows[0].value, 6 * 4500 - 14000, "with hasSink = true, Three Sheets value reflects base turns only");
	check(pSoleSink.parts[0, 1] == 1 && pSoleSink.parts[0, 3] == 0,
		"with bonusadv == 0 (hasSink = true), Three Sheets stays in phase 1 instead of phase 3");

	// Case E: rollover cap clamping when overdrunkTurns == 0 && !hasSink.
	// E1: rolloverGain = 195 leaves only 5 room (< 10). With no turns after finish
	// Wetted Whistle would still add its 10 at rollover and pass the cap, so
	// Three Sheets is not planned at all (Codex review on PR #288).
	DietSettings sCapLowRoom = toySettings(4500);
	sCapLowRoom.organs = dtoSize(0, 3, 0);
	sCapLowRoom.base = dtoSize(0, 3, 0);
	sCapLowRoom.overdrinkCandidates = false;
	sCapLowRoom.ode = false;
	sCapLowRoom.rolloverGain = 195;
	sCapLowRoom.overdrunkTurns = 0;
	sCapLowRoom.hasSink = false;
	check(smmDietExcludeRolloverEffectItem(sCapLowRoom), "rolloverGain = 195, no later turns: the rollover effect item is excluded");
	check(!smmDietExcludeRolloverEffectItem(sOver) && !smmDietExcludeRolloverEffectItem(sSink) && !smmDietExcludeRolloverEffectItem(sClean),
		"later turns remove the effect, and a fitting effect is credited: neither excludes the item");
	DietPlan pCapLowRoom = smmDietPlanDay(sCapLowRoom, false);
	check(count(pCapLowRoom.rows) == 0, "sole Three Sheets is not planned at rolloverGain = 195: " + count(pCapLowRoom.rows));
	check(!(sCapLowRoom.excluded contains "Three Sheets to the Wind"), "the temporary exclusion is removed after planning");
	near(dietConsumables[0].bonusadv, 10, "near-cap planning restores the caller's bonusadv");

	// E1b: the reported case: a finish plan with 8 adventures of room before the cap
	// (rolloverGain = 192) must not keep Three Sheets, even when its base 6
	// adventures fit and it beats the only other drink (an overpriced one).
	smmDietAdd(toy("plain drink", 10, "booze", 0, 3, 0, 60000));
	DietSettings sFinishNearCap = toySettings(4500);
	sFinishNearCap.organs = dtoSize(0, 3, 0);
	sFinishNearCap.base = dtoSize(0, 3, 0);
	sFinishNearCap.overdrinkCandidates = false;
	sFinishNearCap.ode = false;
	sFinishNearCap.rolloverGain = 192;
	sFinishNearCap.overdrunkTurns = 0;
	sFinishNearCap.hasSink = false;
	DietPlan pFinishNearCap = smmDietPlanDay(sFinishNearCap, true);
	int [string] uFinishNearCap = smmDietPlanUnits(pFinishNearCap);
	check(uFinishNearCap["Three Sheets to the Wind"] == 0,
		"finish at rolloverGain = 192 never keeps Three Sheets, whose Wetted Whistle would pass the cap: " + unitList(uFinishNearCap));
	remove dietConsumables[1];

	// E2: rolloverGain = 185 leaves 15 room (>= 10), but Three Sheets (6 + 10 = 16)
	// exceeds 15, so smmDietPlanDay trims it rather than crediting turns past 200.
	DietSettings sCapTrim = toySettings(4500);
	sCapTrim.organs = dtoSize(0, 3, 0);
	sCapTrim.base = dtoSize(0, 3, 0);
	sCapTrim.overdrinkCandidates = false;
	sCapTrim.ode = false;
	sCapTrim.rolloverGain = 185;
	sCapTrim.overdrunkTurns = 0;
	sCapTrim.hasSink = false;
	DietPlan pCapTrim = smmDietPlanDay(sCapTrim, false);
	check(pCapTrim.trimmed && pCapTrim.dropped["Three Sheets to the Wind"] == 1 && pCapTrim.late == 0 && pCapTrim.stopAt == 0,
		"at rolloverGain = 185 (15 room < 16 total), smmDietPlanDay trims Three Sheets so nothing passes the 200 cap");
}

string dietStripLineComments(string src) {
	string [int] lines = split_string(src, "\r?\n");
	buffer out;
	foreach i, line in lines {
		int pos = index_of(line, "//");
		if (pos >= 0) out.append(substring(line, 0, pos));
		else out.append(line);
		out.append("\n");
	}
	return out.to_string();
}

string dietExtractFunctionBody(string src, string signature) {
	int start = index_of(src, signature);
	if (start < 0) return "";
	int brace = index_of(src, "{", start);
	if (brace < 0) return "";
	int depth = 0;
	for (int i = brace; i < length(src); i++) {
		string ch = substring(src, i, i + 1);
		if (ch == "{") depth += 1;
		else if (ch == "}") {
			depth -= 1;
			if (depth == 0) return substring(src, brace, i + 1);
		}
	}
	return "";
}

void testPocketWish() {
	// Pure wish text formatting (choice 1267 expects "to be <effect>").
	check(smmDietPocketWishText("Refined Palate") == "to be Refined Palate",
		"pocket wish text prefixes Refined Palate with 'to be '");
	check(smmDietPocketWishText("Salty Mouth") == "to be Salty Mouth",
		"pocket wish text prefixes Salty Mouth with 'to be '");
	check(smmDietPocketWishText("Got Milk") == "to be Got Milk",
		"pocket wish text prefixes Got Milk with 'to be '");
	check(smmDietPocketWishText("Ol' Scratch's Salad") == "to be Ol' Scratch's Salad",
		"pocket wish text preserves punctuation and apostrophes");
	check(smmDietPocketWishText("Fish & Chips") == "to be Fish & Chips",
		"pocket wish text preserves ampersands");
	check(smmDietPocketWishText("  Refined Palate \t ") == "to be Refined Palate",
		"pocket wish text trims surrounding spaces and tabs");
	check(smmDietPocketWishText("") == "" && smmDietPocketWishText("  \t  ") == "",
		"blank effect names produce empty pocket wish text");

	// Direct inv_use and choice 1267 URLs target pocket wish (9537), never genie bottle (9529).
	check(to_int($item[pocket wish]) == 9537, "pocket wish item ID is 9537");
	check(smmDietPocketWishUseUrl() == "inv_use.php?pwd&which=3&whichitem=9537",
		"pocket wish use URL targets item 9537 directly: " + smmDietPocketWishUseUrl());
	check(smmDietPocketWishChoiceUrl("Refined Palate") == "choice.php?pwd&whichchoice=1267&option=1&wish=to+be+Refined+Palate",
		"choice 1267 URL encodes Refined Palate: " + smmDietPocketWishChoiceUrl("Refined Palate"));
	check(smmDietPocketWishChoiceUrl("Salty Mouth") == "choice.php?pwd&whichchoice=1267&option=1&wish=to+be+Salty+Mouth",
		"choice 1267 URL encodes Salty Mouth: " + smmDietPocketWishChoiceUrl("Salty Mouth"));
	check(smmDietPocketWishChoiceUrl("Got Milk") == "choice.php?pwd&whichchoice=1267&option=1&wish=to+be+Got+Milk",
		"choice 1267 URL encodes Got Milk: " + smmDietPocketWishChoiceUrl("Got Milk"));
	check(smmDietPocketWishChoiceUrl("Fish & Chips") == "choice.php?pwd&whichchoice=1267&option=1&wish=to+be+Fish+%26+Chips",
		"choice 1267 URL percent-encodes ampersands so form fields cannot split: " + smmDietPocketWishChoiceUrl("Fish & Chips"));
	check(smmDietPocketWishChoiceUrl("Can't Stop") == "choice.php?pwd&whichchoice=1267&option=1&wish=to+be+Can%27t+Stop",
		"choice 1267 URL encodes apostrophes cleanly: " + smmDietPocketWishChoiceUrl("Can't Stop"));
	check(smmDietPocketWishChoiceUrl("") == "" && smmDietPocketWishChoiceUrl("   ") == "",
		"blank effect names produce empty choice 1267 URL");

	// Choice 1267 page check distinguishes pocket wish from genie bottle.
	check(smmDietIsPocketWishChoicePage("<p>You are using a pocket wish!</p>"),
		"pocket wish choice HTML is accepted");
	check(!smmDietIsPocketWishChoicePage("<p>You have 3 wishes left today.</p>"),
		"genie bottle 3-wish HTML is rejected");
	check(!smmDietIsPocketWishChoicePage("<p>You have 1 wish left today.</p>"),
		"genie bottle 1-wish HTML is rejected");
	check(!smmDietIsPocketWishChoicePage("") && !smmDietIsPocketWishChoicePage("<p>Some other choice</p>"),
		"empty or unrelated choice HTML is rejected");

	// Logged-out guardrails: no pocket wish in inventory refuses without network calls or budget loss.
	check(!smmDietUsePocketWish($effect[none]), "smmDietUsePocketWish refuses $effect[none]");
	check(!smmDietUsePocketWish($effect[Refined Palate]), "smmDietUsePocketWish refuses when logged out with no pocket wish");
	check(!smmDietEnsureEffect("not a real effect"), "smmDietEnsureEffect refuses unknown effect names");
	clear(smmDietWishBudget);
	smmDietWishBudget["Refined Palate"] = 1;
	check(!smmDietEnsureEffect("Refined Palate"), "smmDietEnsureEffect fails cleanly logged out when pocket wish cannot be acquired");
	check(smmDietWishBudget["Refined Palate"] == 1, "failed pocket wish acquisition leaves wish budget intact");
	clear(smmDietWishBudget);

	// Pricing / purchase-cost alignment: each distinct wished effect counts 1 pocket wish at full mall cost.
	DietPlan twoWishes = new DietPlan();
	twoWishes.rows[0] = toyRow("wine A");
	dtoNote(twoWishes.rows[0], "effect", "wish for", "Refined Palate", false);
	twoWishes.rows[1] = toyRow("wine B");
	dtoNote(twoWishes.rows[1], "effect", "wish for", "Refined Palate", false);
	twoWishes.rows[2] = toyRow("beer A");
	dtoNote(twoWishes.rows[2], "effect", "wish for", "Salty Mouth", false);
	twoWishes.parts[0, 1] = 2;
	twoWishes.parts[1, 3] = 1;
	twoWishes.parts[2, 1] = 3;
	int [string] wishUnits = smmDietPlanUnits(twoWishes);
	check(wishUnits["pocket wish"] == 2, "two distinct wished effects budget exactly 2 pocket wishes: " + wishUnits["pocket wish"]);
	DietItem [int] wishMarket;
	wishMarket[0] = toy("pocket wish", 0, "", 0, 0, 0, 50000);
	near(smmDietPlanPurchaseCost(wishUnits, wishMarket, "spareNone"), 100000,
		"plan purchase cost prices both pocket wishes at full mall opportunity cost");
	near(smmDietPlanPurchaseCost(wishUnits, wishMarket, "spareFourEach"), 0,
		"owned spare pocket wishes reduce cash purchase cost 1:1");

	// Structural contract on scripts/smmDiet.ash (#275): never call cli_execute("genie ...").
	string src = file_to_buffer("scripts/smmDiet.ash").to_string();
	string code = dietStripLineComments(src);
	check(code != "", "scripts/smmDiet.ash is readable for structural checks");
	check(!contains_text(code, "genie effect"), "scripts/smmDiet.ash never invokes 'genie effect'");
	check(!contains_text(code, "cli_execute(\"genie"), "scripts/smmDiet.ash never invokes cli_execute(\"genie ...\")");
	check(!contains_text(code, "_genieWishesUsed"), "scripts/smmDiet.ash never consumes or touches genie bottle wish counters");

	string ensureBody = dietExtractFunctionBody(code, "boolean smmDietEnsureEffect(string effectName)");
	check(ensureBody != "", "smmDietEnsureEffect() body extracted from scripts/smmDiet.ash");
	check(contains_text(ensureBody, "smmDietAcquire(\"pocket wish\", 1)"),
		"smmDietEnsureEffect() acquires 1 pocket wish before wishing");
	check(contains_text(ensureBody, "smmDietUsePocketWish(eff)"),
		"smmDietEnsureEffect() delegates to smmDietUsePocketWish(eff)");
	check(!contains_text(ensureBody, "cli_execute("),
		"smmDietEnsureEffect() does not call cli_execute()");

	string useBody = dietExtractFunctionBody(code, "boolean smmDietUsePocketWish(effect eff)");
	check(useBody != "", "smmDietUsePocketWish() body extracted from scripts/smmDiet.ash");
	check(contains_text(useBody, "$item[pocket wish]"),
		"smmDietUsePocketWish() checks $item[pocket wish] directly");
	check(contains_text(useBody, "smmDietPocketWishUseUrl()"),
		"smmDietUsePocketWish() opens the pocket wish via smmDietPocketWishUseUrl()");
	check(contains_text(useBody, "handling_choice()") && contains_text(useBody, "last_choice() != kSmmDietPocketWishChoice"),
		"smmDietUsePocketWish() verifies choice 1267 opened before submitting");
	check(contains_text(useBody, "smmDietIsPocketWishChoicePage("),
		"smmDietUsePocketWish() confirms the choice page is a pocket wish");
	check(contains_text(useBody, "smmDietPocketWishChoiceUrl("),
		"smmDietUsePocketWish() submits choice 1267 via smmDietPocketWishChoiceUrl()");
	check(contains_text(useBody, "smmDietLeavePocketWishChoice()"),
		"smmDietUsePocketWish() cleans up choice 1267 if still open");
}

DietItem toySynthItem(string a, string b, float pa, float pb, boolean ownA, boolean ownB, int lim) {
	DietItem e = smmDietNewItem(kSmmDietSynthGreedName);
	e.type = "spleen"; e.hasSize = true; e.size = dtoSize(0, 0, 1);
	e.effectName = kSmmDietSynthGreedName; e.effectTurns = 30;
	e.effectValue = 27000; e.effectvalue = 27000;
	e.synthA = a; e.synthB = b; e.synthPriceA = pa; e.synthPriceB = pb;
	e.synthOwnedA = ownA; e.synthOwnedB = ownB; e.owned = ownA && ownB;
	e.price = max(1.0, pa + pb); e.limit = lim;
	return e;
}

SmmDietPrice toyPrice(float p, boolean owned) {
	SmmDietPrice pr = new SmmDietPrice(); pr.ok = p > 0.0; pr.price = p; pr.owned = owned;
	return pr;
}

boolean pairIs(string sa, string sb, item a, item b) {
	return (sa == a.name && sb == b.name) || (sa == b.name && sb == a.name);
}

void testSynthesisGreedAndTurngen() {
	check(smmDietSynthesisGreedEnabled("") && smmDietSynthesisGreedEnabled("true") && smmDietSynthesisGreedEnabled(" TRUE "), "Greed enabled by default/true");
	check(!smmDietSynthesisGreedEnabled("false") && !smmDietSynthesisGreedEnabled(" FALSE "), "Greed disabled via false");
	check(smmDietSynthesisGreedCasts(450, 0, 15) == 15, "450 target / 0 active -> 15 casts");
	check(smmDietSynthesisGreedCasts(450, 120, 15) == 11, "450 target / 120 active -> 11 casts");
	check(smmDietSynthesisGreedCasts(450, 450, 15) == 0 && smmDietSynthesisGreedCasts(450, 500, 15) == 0, "at/above target -> 0 casts");
	check(smmDietSynthesisGreedCasts(450, 0, 10) == 10 && smmDietSynthesisGreedCasts(0, 0, 15) == 0, "maxCasts/zero target clamp");
	check(smmDietSynthesisGreedCasts(450, 90, 5, 3) == 2 && smmDietSynthesisGreedCasts(450, 90, 5, 5) == 0, "daily cast counter subtracts completed casts");

	item [int] realComplex;
	foreach it in $items[] if (it.candy_type == "complex" && count(realComplex) < 30) realComplex[count(realComplex)] = it;
	item greedA = $item[none]; item greedB = $item[none];
	for (int i = 0; i < count(realComplex) && greedA == $item[none]; i++)
		for (int j = i; j < count(realComplex); j++)
			if (sweet_synthesis_result(realComplex[i], realComplex[j]) == $effect[Synthesis: Greed]) { greedA = realComplex[i]; greedB = realComplex[j]; break; }
	check(greedA != $item[none] && greedB != $item[none], "found real Greed complex-candy pair");
	item [int] pickList = {greedA, greedB};
	float [item] pickPrices = {greedA: 500.0, greedB: 800.0};
	boolean [item] pickOwned; int [item] pickSpares;
	SmmDietSynthPair picked = smmDietPickSynthesisPair(pickList, pickPrices, pickOwned, pickSpares, $effect[Synthesis: Greed]);
	check(picked.ok && sweet_synthesis_result(picked.a, picked.b) == $effect[Synthesis: Greed], "smmDietPickSynthesisPair finds valid pair");
	pickOwned[greedA] = true; pickSpares[greedA] = greedA == greedB ? 1 : 0;
	check(!smmDietPickSynthesisPair(pickList, pickPrices, pickOwned, pickSpares, $effect[Synthesis: Greed]).ok, "owned-only insufficient spares rejected");
	pickSpares[greedA] = greedA == greedB ? 4 : 2;
	SmmDietSynthPair bounded = smmDietPickSynthesisPair(pickList, pickPrices, pickOwned, pickSpares, $effect[Synthesis: Greed]);
	check(bounded.ok && bounded.limit == 2, "owned-only bounds cast limit: " + bounded.limit);

	item altA = $item[none]; item altB = $item[none];
	for (int i = 0; i < count(realComplex) && altA == $item[none]; i++) {
		if (realComplex[i] == greedA || realComplex[i] == greedB) continue;
		for (int j = i; j < count(realComplex); j++) {
			if (realComplex[j] == greedA || realComplex[j] == greedB) continue;
			if (sweet_synthesis_result(realComplex[i], realComplex[j]) == $effect[Synthesis: Greed]) { altA = realComplex[i]; altB = realComplex[j]; break; }
		}
	}
	check(altA != $item[none] && altB != $item[none], "found disjoint second Greed pair");
	item [int] multiList = {greedA, greedB, altA, altB};
	float [item] multiPrices = {greedA: 5.0, greedB: 5.0, altA: 1000.0, altB: 1000.0};
	boolean [item] multiOwned = {greedA: true, greedB: true};
	int [item] multiSpares = {greedA: greedA == greedB ? 2 : 1, greedB: greedA == greedB ? 2 : 1};
	SmmDietSynthPair abundant = smmDietPickSynthesisPair(multiList, multiPrices, multiOwned, multiSpares, $effect[Synthesis: Greed], 15, 27000.0);
	check(abundant.ok && abundant.a == altA && abundant.b == altB && abundant.limit == 0, "abundant buyable pair beats 1-cast scarce owned pair");

	// Pareto pruning preserves partial-abundance candies (e.g. 7th candy with 14 spares after 6 1-spare candies)
	item [int] sameBucket;
	foreach it in $items[] {
		if (it.candy_type == "complex" && sweet_synthesis_result(greedA, it) == $effect[Synthesis: Greed] && count(sameBucket) < 7)
			sameBucket[count(sameBucket)] = it;
	}
	check(count(sameBucket) == 7, "found 7 complex candies in one synthesis compatibility class");
	boolean [item] pruneOwned; int [item] pruneSpares;
	for (int k = 0; k < 6; k++) { pruneOwned[sameBucket[k]] = true; pruneSpares[sameBucket[k]] = 1; }
	pruneOwned[sameBucket[6]] = true; pruneSpares[sameBucket[6]] = 14;
	item [int] pruned = smmDietPruneSynthCandidates(sameBucket, pruneOwned, pruneSpares, 15);
	boolean keptPartial = false;
	foreach idx, it in pruned if (it == sameBucket[6]) keptPartial = true;
	check(keptPartial, "Pareto candidate pruning retains 14-spare partial-abundance candy after 6 1-spare candies");

	check(smmDietMaxSynthSpleenCasts(1, 0) == 1 && smmDietMaxSynthSpleenCasts(1, 3) == 4
		&& smmDietMaxSynthSpleenCasts(0, 0) == 0 && smmDietMaxSynthSpleenCasts(-1, 0) == 0, "smmDietMaxSynthSpleenCasts bounds by spleen + cleaners");
	SmmDietSynthPair boundedPick = smmDietPickSynthesisPair(multiList, multiPrices, multiOwned, multiSpares, $effect[Synthesis: Greed], min(15, smmDietMaxSynthSpleenCasts(1, 0)), 27000.0);
	check(boundedPick.ok && boundedPick.a == greedA && boundedPick.b == greedB && boundedPick.limit == 1, "bounded to 1 spleen, cheaper 1-cast owned pair wins");

	clear(smmDietPriceCache);
	smmDietPriceCache[greedA] = toyPrice(500.0, false); smmDietPriceCache[greedB] = toyPrice(600.0, false);
	clear(testCustomSpares);
	testCustomSpares[greedA.name] = greedA == greedB ? 4 : 2; testCustomSpares[greedB.name] = greedA == greedB ? 4 : 2;
	DietItem [int] restrictSeq;
	DietItem seqSynth = toySynthItem("", "", 0, 0, false, false, 15);
	smmDietApplySynthPair(seqSynth, abundant, 15);
	restrictSeq[0] = seqSynth;
	smmDietRestrictToOwned(restrictSeq, "spareCustom");
	check(count(restrictSeq) == 1 && restrictSeq[0].owned && restrictSeq[0].synthOwnedA && restrictSeq[0].synthOwnedB
		&& restrictSeq[0].limit == 2 && pairIs(restrictSeq[0].synthA, restrictSeq[0].synthB, greedA, greedB),
		"zero-budget restrict repicks feasible owned pair (2 casts)");

	smmDietPriceCache[altA] = toyPrice(1000.0, false); smmDietPriceCache[altB] = toyPrice(1000.0, false);
	testCustomSpares[greedA.name] = greedA == greedB ? 2 : 1; testCustomSpares[greedB.name] = greedA == greedB ? 2 : 1;
	testCustomSpares[altA.name] = altA == altB ? 8 : 4; testCustomSpares[altB.name] = altA == altB ? 8 : 4;
	DietItem [int] capShrinkSeq;
	DietItem capShrinkSynth = toySynthItem("", "", 0, 0, false, false, 4);
	smmDietApplySynthPair(capShrinkSynth, abundant, 4);
	capShrinkSynth.owned = true; capShrinkSynth.synthOwnedA = true; capShrinkSynth.synthOwnedB = true;
	capShrinkSeq[0] = capShrinkSynth;
	int prevBaseCasts = smmDietSynthBaseCasts; int prevSpleenRoom = smmDietSynthSpleenRoom;
	smmDietSynthBaseCasts = 4; smmDietSynthSpleenRoom = 1;
	smmDietRestrictToOwned(capShrinkSeq, "spareCustom");
	check(count(capShrinkSeq) == 1 && capShrinkSeq[0].limit == 1 && pairIs(capShrinkSeq[0].synthA, capShrinkSeq[0].synthB, greedA, greedB),
		"zero-budget restrict with spleenRoom=1 re-scores to cheaper 1-cast owned pair");
	smmDietSynthSpleenRoom = 0;
	DietItem sliderItem = toy("extra-greasy slider", 27.5, "food", 5, 0, -5, 20000); sliderItem.limit = 1;
	DietItem pickleItem = toy("jar of fermented pickle juice", 27.5, "booze", 0, 5, -5, 25000); pickleItem.limit = 1;
	DietItem mojoItem = toy("mojo filter", 0, "extender", 0, 0, -1, 8000); mojoItem.limit = 3;
	DietItem priceyMojo = toy("mojo filter", 0, "extender", 0, 0, -1, 30000); priceyMojo.limit = 3;
	DietItem [int] cleanCheckList = {sliderItem, pickleItem, mojoItem};
	check(smmDietSpleenCleanerCapacity(cleanCheckList, 27000.0) == 13, "cleaner capacity combines slider, pickle juice, and affordable mojo");
	check(smmDietSpleenCleanerCapacity(cleanCheckList, 27000.0, 0, 0) == 3
		&& smmDietSpleenCleanerCapacity(cleanCheckList, 27000.0, 5, 0) == 8,
		"cleaner capacity bounds food/booze cleaners by available stomach and liver room");
	DietItem [int] priceyCleanList = {sliderItem, priceyMojo};
	check(smmDietSpleenCleanerCapacity(priceyCleanList, 27000.0) == 5, "cleaner capacity keeps food cleaners while skipping pricey extenders");
	testCustomSpares["extra-greasy slider"] = 1;
	DietItem [int] oneSlider = {sliderItem};
	check(smmDietOwnedSpleenCleanerCapacity(oneSlider, "spareCustom", 0, 0) == 0
		&& smmDietOwnedSpleenCleanerCapacity(oneSlider, "spareCustom", 5, 0) == 5,
		"owned spleen cleaner capacity bounds food cleaners to available stomach room");
	DietItem sliderSynth = toySynthItem("", "", 0, 0, false, false, 4);
	smmDietApplySynthPair(sliderSynth, abundant, 4);
	DietItem [int] sliderCleanSeq = {sliderItem, sliderSynth};
	smmDietRestrictToOwned(sliderCleanSeq, "spareCustom");
	check(count(sliderCleanSeq) == 2 && sliderCleanSeq[1].limit == 4, "spleenRoom=0 retains Greed via owned extra-greasy slider");
	testCustomSpares["extra-greasy slider"] = 0;
	smmDietRestrictToOwned(capShrinkSeq, "spareCustom");
	check(count(capShrinkSeq) == 0, "spleenRoom=0 with 0 owned cleaners removes Greed");
	smmDietSynthBaseCasts = prevBaseCasts; smmDietSynthSpleenRoom = prevSpleenRoom;

	smmDietPriceCache[greedA] = toyPrice(50000.0, false);
	smmDietPriceCache[altA] = toyPrice(1000.0, false); smmDietPriceCache[altB] = toyPrice(1000.0, false);
	testCustomSpares[greedA.name] = 10; testCustomSpares[greedB.name] = 10;
	testCustomSpares[altA.name] = altA == altB ? 4 : 2; testCustomSpares[altB.name] = altA == altB ? 4 : 2;
	boolean [string] noExcl;
	SmmDietSynthPair oppPick = smmDietFindOwnedSynthesisPair($effect[Synthesis: Greed], noExcl, 10, 27000.0, "spareCustom");
	check(oppPick.ok && pairIs(oppPick.a.name, oppPick.b.name, altA, altB), "owned fallback chooses cheaper pair over 50k candy");
	testCustomSpares[altA.name] = 0; testCustomSpares[altB.name] = 0;
	check(!smmDietFindOwnedSynthesisPair($effect[Synthesis: Greed], noExcl, 10, 27000.0, "spareCustom").ok, "owned fallback refuses 50k candy");

	// Live refresh in owned-only fallback rejects stale historical 500-Meat tradeable candy (50k live)
	smmDietPriceCache[greedA] = toyPrice(500.0, false); smmDietPriceCache[greedB] = toyPrice(500.0, false);
	testCustomSpares[greedA.name] = greedA == greedB ? 10 : 5; testCustomSpares[greedB.name] = greedA == greedB ? 10 : 5;
	testCustomSpares[altA.name] = altA == altB ? 10 : 5; testCustomSpares[altB.name] = altA == altB ? 10 : 5;
	clear(testLiveOwnedPrices);
	testLiveOwnedPrices[greedA] = 50000.0; testLiveOwnedPrices[greedB] = 500.0;
	testLiveOwnedPrices[altA] = 1000.0; testLiveOwnedPrices[altB] = 1000.0;
	SmmDietSynthPair liveVerified = smmDietFindOwnedSynthesisPair($effect[Synthesis: Greed], noExcl, 5, 27000.0, "spareCustom", "liveOwnedCustom");
	check(liveVerified.ok && pairIs(liveVerified.a.name, liveVerified.b.name, altA, altB), "owned fallback live-refreshes stale 500-Meat candy (50k live)");
	testLiveOwnedPrices[altA] = 50000.0;
	DietItem staleSynth = toySynthItem("", "", 0, 0, false, false, 5);
	smmDietApplySynthPair(staleSynth, abundant, 5);
	DietItem [int] staleRestrict = {staleSynth};
	smmDietRestrictToOwned(staleRestrict, "spareCustom", "liveOwnedCustom");
	check(count(staleRestrict) == 0, "owned fallback drops Greed when all tradeable pairs exceed effectValue live");
	// Live move within 2% (26,800 -> 27,200) still updates valuation and fails 27,000 profitability cap
	clear(smmDietPriceCache); clear(testCustomSpares); clear(testLiveOwnedPrices);
	smmDietPriceCache[greedA] = toyPrice(13400.0, false); smmDietPriceCache[greedB] = toyPrice(13400.0, false);
	testCustomSpares[greedA.name] = greedA == greedB ? 10 : 5; testCustomSpares[greedB.name] = greedA == greedB ? 10 : 5;
	testLiveOwnedPrices[greedA] = 13600.0; testLiveOwnedPrices[greedB] = 13600.0;
	check(!smmDietFindOwnedSynthesisPair($effect[Synthesis: Greed], noExcl, 5, 27000.0, "spareCustom", "liveOwnedCustom").ok, "sub-2% live increase crossing threshold rejects owned pair");
	// 3 abundant tradeable candies in one compatibility class: first 2 spike live (100/200 -> 50k), 3rd stays 300
	item [int] threeSame;
	foreach it in $items[] {
		if (it.candy_type == "complex" && it != greedB && is_tradeable(it)
			&& sweet_synthesis_result(it, greedB) == $effect[Synthesis: Greed] && count(threeSame) < 3)
			threeSame[count(threeSame)] = it;
	}
	if (count(threeSame) == 3) {
		clear(smmDietPriceCache); clear(testCustomSpares); clear(testLiveOwnedPrices);
		smmDietPriceCache[greedB] = toyPrice(500.0, false); testCustomSpares[greedB.name] = 5; testLiveOwnedPrices[greedB] = 500.0;
		smmDietPriceCache[threeSame[0]] = toyPrice(100.0, false); testCustomSpares[threeSame[0].name] = 5; testLiveOwnedPrices[threeSame[0]] = 50000.0;
		smmDietPriceCache[threeSame[1]] = toyPrice(200.0, false); testCustomSpares[threeSame[1].name] = 5; testLiveOwnedPrices[threeSame[1]] = 50000.0;
		smmDietPriceCache[threeSame[2]] = toyPrice(300.0, false); testCustomSpares[threeSame[2].name] = 5; testLiveOwnedPrices[threeSame[2]] = 300.0;
		SmmDietSynthPair repruned = smmDietFindOwnedSynthesisPair($effect[Synthesis: Greed], noExcl, 5, 27000.0, "spareCustom", "liveOwnedCustom");
		check(repruned.ok && (repruned.a == threeSame[2] || repruned.b == threeSame[2]), "re-pruning after live jump recovers 3rd same-class candy");
	}
	clear(testLiveOwnedPrices); clear(testCustomSpares); clear(smmDietPriceCache);

	// Unpriced tradeable complex candy returns 0.0 and is skipped; untradeable still uses liquid/autosell
	item tradeableUnpriced = $item[none]; item untradeableComplex = $item[none];
	foreach it in $items[] {
		if (it.candy_type != "complex") continue;
		if (tradeableUnpriced == $item[none] && is_tradeable(it) && npc_price(it) <= 0 && historical_price(it) <= 0) tradeableUnpriced = it;
		if (untradeableComplex == $item[none] && !is_tradeable(it)) untradeableComplex = it;
	}
	if (tradeableUnpriced == $item[none] && is_tradeable(greedA) && npc_price(greedA) <= 0) tradeableUnpriced = greedA;
	check(tradeableUnpriced != $item[none], "found tradeable complex candy for unpriced check");
	smmDietPriceCache[tradeableUnpriced] = toyPrice(0.0, false);
	near(smmDietOwnedCandyOpportunityPrice(tradeableUnpriced), 0.0, "unpriced tradeable candy returns 0.0");
	smmDietPriceCache[tradeableUnpriced] = toyPrice(5.0, true);
	near(smmDietOwnedCandyOpportunityPrice(tradeableUnpriced), 0.0, "tradeable candy with owned-only autosell fallback returns 0.0");
	clear(testCustomSpares); testCustomSpares[tradeableUnpriced.name] = 20;
	check(!smmDietFindOwnedSynthesisPair($effect[Synthesis: Greed], noExcl, 10, 27000.0, "spareCustom").ok, "owned fallback skips unpriced tradeable candy");
	if (untradeableComplex != $item[none])
		check(smmDietOwnedCandyOpportunityPrice(untradeableComplex) >= 1.0, "untradeable candy uses positive liquid/autosell value");

	testCustomSpares["extra time"] = 2;
	DietItem [int] turngenRestrict = {toy("extra time", 0, "", 0, 0, 0, 6000)};
	check(smmDietUsesOwnedSpares(turngenRestrict[0]) && smmDietUsesOwnedSpares(toy("clock", 0, "", 0, 0, 0, 4000))
		&& !smmDietUsesOwnedSpares(toy("whet stone", 0, "", 0, 0, 0, 2000)), "extra time/clock use owned spares; helpers stay bought");
	smmDietRestrictToOwned(turngenRestrict, "spareCustom");
	check(count(turngenRestrict) == 1 && turngenRestrict[0].owned && turngenRestrict[0].limit == 2, "zero-budget retains owned extra time");
	clear(testCustomSpares); clear(smmDietPriceCache);

	DietItem ms = toySynthItem("peppermint sprout", "Crimbo candied pecan", 600, 900, true, false, 10);
	DietItem [int] mixedSynth = {ms};
	int [string] threeGreed = {kSmmDietSynthGreedName: 3};
	near(smmDietPlanPurchaseCost(threeGreed, mixedSynth, "spareNone"), 2700.0, "mixed owned-A charges buyable synthB");
	ms.synthOwnedA = false; ms.synthOwnedB = true; mixedSynth[0] = ms;
	near(smmDietPlanPurchaseCost(threeGreed, mixedSynth, "spareNone"), 1800.0, "mixed owned-B charges buyable synthA");

	clear(dietConsumables);
	DietItem synth = toySynthItem("peppermint sprout", "Crimbo candied pecan", 600, 900, false, false, 10);
	smmDietAdd(synth); smmDietAdd(toy("spleen thing", 5, "spleen", 0, 0, 3, 4000));
	dietSemirareValue = 30000;
	DietSettings sSynth = toySettings(4500);
	sSynth.organs = dtoSize(0, 0, 15); sSynth.base = dtoSize(0, 0, 13); sSynth.overdrinkCandidates = false;
	DietPlan pSynth = smmDietPlanDay(sSynth, false);
	int [string] uSynth = smmDietPlanUnits(pSynth);
	check(uSynth[kSmmDietSynthGreedName] == 10, "optimizer selects all 10 Greed casts: " + uSynth[kSmmDietSynthGreedName]);
	boolean synthAllPhase1 = false;
	foreach i, r in pSynth.rows if (r.name == kSmmDietSynthGreedName) synthAllPhase1 = pSynth.parts[i, 1] == 10 && pSynth.parts[i, 3] == 0;
	check(synthAllPhase1, "Greed stays in phase 1 despite phase 3 spleen gear");

	dietConsumables[0].limit = 15;
	DietPlan pSynthFull = smmDietPlanDay(sSynth, false);
	int synthP1 = 0; int synthP3 = 0;
	foreach i, r in pSynthFull.rows if (r.name == kSmmDietSynthGreedName) { synthP1 += pSynthFull.parts[i, 1]; synthP3 += pSynthFull.parts[i, 3]; }
	check(synthP1 == 13 && synthP3 == 2, "full-capacity Greed splits 13/2 across phase 1/3: " + synthP1 + "/" + synthP3);
	dietConsumables[0].limit = 10;
	near(smmDietPlannedPrice("peppermint sprout"), 600.0, "smmDietPlannedPrice resolves synthA");
	near(smmDietPlannedPrice("Crimbo candied pecan"), 900.0, "smmDietPlannedPrice resolves synthB");

	clear(dietConsumables);
	smmDietAdd(toy("Crimbo candied pecan", 1, "food", 1, 0, 0, 100)); smmDietAdd(synth);
	check(!smmDietSyncCandyPrice("Crimbo candied pecan", 900.0), "unchanged synth leg sync does not flag jump");
	near(smmDietPlannedPrice("Crimbo candied pecan"), 900.0, "synced earlier direct candy price = 900");
	near(dietConsumables[0].price, 900.0, "earlier direct entry holds synced price");
	check(smmDietSyncCandyPrice("Crimbo candied pecan", 15000.0) && dietConsumables[1].synthPriceB == 15000.0, "shared candy jump >2% signals repick");
	synth.synthPriceB = 900.0; synth.price = 1500.0;
	clear(dietConsumables); smmDietAdd(synth); smmDietAdd(toy("spleen thing", 5, "spleen", 0, 0, 3, 4000));

	check(smmDietAllowOwnedHelper($item[LOV Extraterrestrial Chocolate], true)
		&& !smmDietAllowOwnedHelper($item[extra time], true) && !smmDietAllowOwnedHelper($item[clock], true)
		&& !smmDietAllowOwnedHelper($item[fancy chocolate], true) && smmDietAllowOwnedHelper($item[extra time], false),
		"smmDietAllowOwnedHelper admits untradeable chocolates only");

	SmmDietSynthCandyUpdate flipTradeable = smmDietEvalSynthCandyRefresh(false, true, true, 50.0, true, 0, 0.0, 3, false);
	check(flipTradeable.drop && !flipTradeable.flippedOwned, "out-of-stock tradeable liveOwned drops for repick");
	SmmDietSynthCandyUpdate flipDiff = smmDietEvalSynthCandyRefresh(false, true, true, 50.0, false, 0, 0.0, 3, false);
	check(!flipDiff.drop && flipDiff.flippedOwned && flipDiff.cap == 3, "untradeable liveOwned caps to spares (3)");
	SmmDietSynthCandyUpdate flipSame = smmDietEvalSynthCandyRefresh(false, true, true, 50.0, false, 0, 0.0, 5, true);
	check(!flipSame.drop && flipSame.flippedOwned && flipSame.cap == 2, "same-candy untradeable liveOwned caps to floor(5/2)");
	check(smmDietEvalSynthCandyRefresh(false, true, true, 50.0, false, 0, 0.0, 1, true).drop, "same-candy liveOwned with 1 spare drops");
	check(smmDietEvalSynthCandyRefresh(false, true, false, 1500.0, true, 0, 1000.0, 0, false).drop, "above Pricegun +10% with 0 spares drops");
	SmmDietSynthCandyUpdate capOwned = smmDietEvalSynthCandyRefresh(false, true, false, 1500.0, true, 0, 1000.0, 4, false);
	check(!capOwned.drop && capOwned.flippedOwned && capOwned.cap == 4 && capOwned.price == 1500.0, "above Pricegun +10% with 4 spares flips owned at live price");
	SmmDietSynthCandyUpdate spikeOwned = smmDietEvalSynthCandyRefresh(false, true, false, 50000.0, true, 0, 1000.0, 4, false);
	check(!spikeOwned.drop && spikeOwned.flippedOwned && spikeOwned.price == 50000.0, "50k live spike with 1k avg keeps 50k opportunity cost");
	SmmDietSynthCandyUpdate capBuy = smmDietEvalSynthCandyRefresh(false, true, false, 1050.0, true, 0, 1000.0, 0, false);
	check(!capBuy.drop && !capBuy.flippedOwned, "within Pricegun +10% stays buyable");

	DietItem repickItem = toySynthItem("", "", 0, 0, true, true, 1);
	SmmDietSynthPair fallbackPair = new SmmDietSynthPair();
	fallbackPair.ok = true; fallbackPair.a = altA; fallbackPair.b = altB; fallbackPair.priceA = 1000.0; fallbackPair.priceB = 1200.0;
	smmDietApplySynthPair(repickItem, fallbackPair, 12);
	check(repickItem.synthA == altA.name && repickItem.synthB == altB.name && !repickItem.owned
		&& !repickItem.synthOwnedA && !repickItem.synthOwnedB && repickItem.limit == 12 && repickItem.price == 2200.0, "smmDietApplySynthPair resets fields");

	DietItem [int] sharedList = {toy("Crimbo candied pecan", 1, "food", 1, 0, 0, 900), synth};
	int [string] sharedUnits = {"Crimbo candied pecan": 2, kSmmDietSynthGreedName: 3};
	near(smmDietPlanPurchaseCost(sharedUnits, sharedList, "spareThreeSynth"), 1800.0, "shared direct+synth spares counted once");

	DietItem directPecan = toy("Crimbo candied pecan", 8, "food", 1, 0, 0, 900); directPecan.owned = true; directPecan.limit = 2;
	DietItem [int] ownedSharedList = {directPecan, toySynthItem("peppermint sprout", "Crimbo candied pecan", 600, 900, false, true, 3)};
	clear(smmDietPriceCache);
	smmDietPriceCache[altA] = toyPrice(700.0, false); smmDietPriceCache[altB] = toyPrice(800.0, false);
	clear(testCustomSpares);
	testCustomSpares["Crimbo candied pecan"] = 3; testCustomSpares["peppermint sprout"] = 3;
	testCustomSpares[altA.name] = altA == altB ? 6 : 3; testCustomSpares[altB.name] = altA == altB ? 6 : 3;
	boolean [string] prevSynthExcl; foreach exK, exV in smmDietSynthExcluded prevSynthExcl[exK] = exV;
	int prevRepicks = smmDietSynthRepicks; clear(smmDietSynthExcluded); smmDietSynthRepicks = 0;
	DietItem [int] repickSharedList = {directPecan, toySynthItem("peppermint sprout", "Crimbo candied pecan", 600, 900, false, true, 3)};
	check(smmDietResolveSharedOwnedShortage(sharedUnits, repickSharedList, "spareCustom", true, "", true)
		&& count(repickSharedList) == 2 && repickSharedList[1].limit == 3 && pairIs(repickSharedList[1].synthA, repickSharedList[1].synthB, altA, altB),
		"shared shortage repicks uncontended pair preserving 3 casts");
	clear(testCustomSpares); clear(smmDietPriceCache); clear(smmDietSynthExcluded);
	foreach exK, exV in prevSynthExcl smmDietSynthExcluded[exK] = exV; smmDietSynthRepicks = prevRepicks;
	check(smmDietResolveSharedOwnedShortage(sharedUnits, ownedSharedList, "spareThreeSynth", true, "", true)
		&& count(ownedSharedList) == 2 && ownedSharedList[1].limit == 1, "shared shortage tightens to 1 when no alt exists");

	// Inventory/reserve readiness & spare snapshot accounting
	check(smmDietSynthUnreserved(1, 0) == 1 && smmDietSynthCandyReady(1, smmDietSynthUnreserved(1, 0), 1), "freshly bought candy ready");
	check(smmDietSynthUnreserved(2, 1) == 1 && smmDietSynthCandyReady(1, smmDietSynthUnreserved(2, 1), 1), "1 bought + 1 Museum reserve ready");
	check(smmDietSynthCandyReady(2, smmDietSynthUnreserved(2, 0), 2), "same-candy 2 inv / 0 reserve ready");
	check(!smmDietSynthCandyReady(0, smmDietSynthUnreserved(2, 0), 1), "0 in inventory not ready until pulled");
	check(!smmDietSynthCandyReady(1, smmDietSynthUnreserved(1, 1), 1), "Museum-reserved copy refused");
	check(smmDietSynthPullAmount(0, 2, 1) == 1 && smmDietSynthPullAmount(1, 2, 2) == 1, "pull helper shortfall");
	check(smmDietSynthPullAmount(1, 1, 1) == 0 && smmDietSynthPullAmount(0, 0, 1) == 0, "pull helper 0 when ready/insufficient");
	check(smmDietSpareAfterUse(1, 1) == 0 && smmDietSpareAfterUse(1, 2) == 0 && smmDietSpareAfterUse(3, 1) == 2, "smmDietSpareAfterUse clamps at 0");
	boolean prevMuseumKnown = smmDietMuseumKnown; SmmDietSpare [item] prevMuseumSpare;
	foreach k, v in smmDietMuseumSpare prevMuseumSpare[k] = v;
	smmDietMuseumKnown = true;
	SmmDietSpare oneSpare = new SmmDietSpare(); oneSpare.spare = 1; oneSpare.liquid = 50; smmDietMuseumSpare[greedA] = oneSpare;
	smmDietConsumeSpareSnapshot(greedA, min(1, smmDietMuseumSpare[greedA].spare));
	check(smmDietMuseumSpare[greedA].spare == 0, "Cast 1 decrements spare snapshot 1 -> 0");
	int cast2Reserved = 10 - min(10, smmDietMuseumSpare[greedA].spare);
	check(cast2Reserved == 10 && smmDietSynthUnreserved(10, cast2Reserved) == 0
		&& !smmDietSynthCandyReady(10, smmDietSynthUnreserved(10, cast2Reserved), 1)
		&& smmDietSynthCandyReady(11, smmDietSynthUnreserved(11, cast2Reserved), 1), "Cast 2 preserves 10 Museum copies");
	check(smmDietNewlyAcquiredCopies(11, 11) == 0 && smmDietNewlyAcquiredCopies(11, 12) == 1 && smmDietNewlyAcquiredCopies(11, 10) == 0, "total owned delta distinguishes pulls vs buys");
	remove smmDietMuseumSpare[greedA]; smmDietCreditSpareSnapshot(greedA, 1);
	check((smmDietMuseumSpare contains greedA) && smmDietMuseumSpare[greedA].spare == 1, "smmDietCreditSpareSnapshot credits new buys");
	smmDietConsumeSpareSnapshot(greedA, 1);
	check(smmDietMuseumSpare[greedA].spare == 0, "consuming credited spare returns to 0");
	smmDietMuseumKnown = prevMuseumKnown; clear(smmDietMuseumSpare); foreach k, v in prevMuseumSpare smmDietMuseumSpare[k] = v;
	string dietCode = dietStripLineComments(file_to_buffer("scripts/smmDiet.ash").to_string());
	string acquireBody = dietExtractFunctionBody(dietCode, "boolean smmDietAcquire(string name, int n, float plannedOverride)");
	string consumeBody = dietExtractFunctionBody(dietCode, "string smmDietConsumeUnit(SmmDietStep step, string [int] log)");
	check(contains_text(acquireBody, "smmDietTotalOwnedCopies(it)") && contains_text(acquireBody, "smmDietCreditSpareSnapshot(it, gained)"), "smmDietAcquire credits total-owned delta");
	check(contains_text(consumeBody, "smmDietConsumeSpareSnapshot(ca, needA)") && contains_text(consumeBody, "smmDietConsumeSpareSnapshot(cb, needB)"), "smmDietConsumeUnit decrements synth spares");

	boolean [string] scarceB = smmDietScarceFlippedCandies("abundant candy", true, 20, "scarce candy", true, 1, 15);
	check(!(scarceB contains "abundant candy") && (scarceB contains "scarce candy"), "dual flip excludes scarce leg only");
	boolean [string] scarceBoth = smmDietScarceFlippedCandies("candy A", true, 2, "candy B", true, 3, 15);
	check((scarceBoth contains "candy A") && (scarceBoth contains "candy B"), "both scarce legs excluded");
	check(count(smmDietScarceFlippedCandies("candy A", true, 15, "candy B", true, 15, 15)) == 0, "abundant legs not excluded");

	check(smmDietOwnedPairBetter(15, 2000.0, 15, 500.0, 15, 27000.0), "cheaper tie-break wins");
	check(!smmDietOwnedPairBetter(15, 500.0, 20, 2000.0, 15, 27000.0), "extra raw spares above wantCasts ignored");
	check(smmDietOwnedPairBetter(1, 500.0, 15, 2000.0, 15, 27000.0), "abundant pair beats scarce 1-cast pair");

	clear(smmDietPriceCache);
	smmDietPriceCache[greedA] = toyPrice(19500.0, false); smmDietPriceCache[greedB] = toyPrice(500.0, false);
	smmDietPriceCache[altA] = toyPrice(800.0, false); smmDietPriceCache[altB] = toyPrice(900.0, false);
	boolean [string] onlyFourExcl;
	foreach it in $items[] if (it.candy_type == "complex" && it != greedA && it != greedB && it != altA && it != altB) onlyFourExcl[it.name] = true;
	SmmDietSynthPair jumpRepick = smmDietBetterLiveSynthPair(greedA, greedB, 15, 20000.0, 15, 27000.0, onlyFourExcl);
	check(jumpRepick.ok && pairIs(jumpRepick.a.name, jumpRepick.b.name, altA, altB), "20k live jump repicks cheaper pair");
	smmDietPriceCache[greedA] = toyPrice(29500.0, false);
	SmmDietSynthPair overValRepick = smmDietBetterLiveSynthPair(greedA, greedB, 15, 30000.0, 15, 27000.0, onlyFourExcl);
	check(overValRepick.ok && pairIs(overValRepick.a.name, overValRepick.b.name, altA, altB), "30k >= effectValue repicks profitable pair");
	smmDietPriceCache[altA] = toyPrice(25000.0, false);
	check(!smmDietBetterLiveSynthPair(greedA, greedB, 15, 20000.0, 15, 27000.0, onlyFourExcl).ok, "no cheaper pair keeps current without churning");
	clear(smmDietPriceCache);

	clear(dietConsumables); smmDietAdd(directPecan); smmDietAdd(toySynthItem("peppermint sprout", "Crimbo candied pecan", 600, 900, false, true, 3));
	DietSettings sShared = toySettings(4500); sShared.organs = dtoSize(2, 0, 3); sShared.base = dtoSize(2, 0, 3); sShared.overdrinkCandidates = false;
	clear(smmDietSynthExcluded); foreach it in $items[] if (it.candy_type == "complex") smmDietSynthExcluded[it.name] = true;
	SmmDietFit fitShared = smmDietFitPlan(smmDietPlanDay(sShared, false), sShared, false, kSmmDietHuge, "", "spareThreeSynth");
	clear(smmDietSynthExcluded);
	int [string] uSharedFit = smmDietPlanUnits(fitShared.plan);
	check(uSharedFit["Crimbo candied pecan"] + uSharedFit[kSmmDietSynthGreedName] <= 3 && uSharedFit["Crimbo candied pecan"] == 2 && uSharedFit[kSmmDietSynthGreedName] == 1,
		"smmDietFitPlan resolves shared shortage to 2 direct + 1 synth");

	DietItem directSprout = toy("peppermint sprout", 8, "food", 1, 0, 0, 600); directSprout.owned = true; directSprout.limit = 2;
	DietItem [int] ownedSameList = {directSprout, toySynthItem("peppermint sprout", "peppermint sprout", 600, 600, true, true, 2)};
	int [string] sameShortageUnits = {"peppermint sprout": 2, kSmmDietSynthGreedName: 2};
	check(smmDietResolveSharedOwnedShortage(sameShortageUnits, ownedSameList, "spareThreeSynth") && count(ownedSameList) == 1, "identical-candy shortage drops infeasible synth");

	clear(dietConsumables); smmDietAdd(synth); smmDietAdd(toy("spleen thing", 5, "spleen", 0, 0, 3, 4000));
	int [string] tenGreed = {kSmmDietSynthGreedName: 10};
	near(smmDietPlanPurchaseCost(tenGreed, dietConsumables, "spareNone"), 15000.0, "0 spares cost = 15000");
	near(smmDietPlanPurchaseCost(tenGreed, dietConsumables, "spareThreeSynth"), 10500.0, "3 spare pairs cost = 10500");
	DietItem [int] sameSynthList = {toySynthItem("peppermint sprout", "peppermint sprout", 500, 500, false, false, 10)};
	int [string] fourGreed = {kSmmDietSynthGreedName: 4};
	near(smmDietPlanPurchaseCost(fourGreed, sameSynthList, "spareFiveSameSynth"), 1500.0, "same-candy 5 spares buys 3");
	smmDietRestrictToOwned(sameSynthList, "spareFiveSameSynth");
	check(count(sameSynthList) == 1 && sameSynthList[0].limit == 2 && sameSynthList[0].owned, "same-candy restrict caps to floor(5/2) = 2");
	DietItem [int] zeroSynthList = {toySynthItem("peppermint sprout", "peppermint sprout", 500, 500, false, false, 10)};
	smmDietRestrictToOwned(zeroSynthList, "spareNone");
	check(count(zeroSynthList) == 0, "zero spares removes Greed");

	// Partial budget (28k for 15x 2k Greed casts, 0 spares) caps to 14 casts instead of dropping all 15
	clear(dietConsumables);
	smmDietAdd(toySynthItem("peppermint sprout", "Crimbo candied pecan", 1000, 1000, false, false, 15));
	DietSettings sPart = toySettings(4500); sPart.organs = dtoSize(0, 0, 15); sPart.base = dtoSize(0, 0, 15); sPart.overdrinkCandidates = false;
	SmmDietFit fitPart = smmDietFitPlan(smmDietPlanDay(sPart, false), sPart, false, 28000.0, "", "spareNone");
	int [string] uPart = smmDietPlanUnits(fitPart.plan);
	check(!fitPart.over && !fitPart.ownedOnly && uPart[kSmmDietSynthGreedName] == 14 && fitPart.toBuy == 28000.0, "partial budget keeps 14/15 Greed casts");
	// Unaffordable single 2k Greed cast with 1k food and 1.5k room drops Greed (cand=0) and keeps the food
	clear(dietConsumables);
	smmDietAdd(toy("plain food", 1, "food", 1, 0, 0, 1000));
	smmDietAdd(toySynthItem("peppermint sprout", "Crimbo candied pecan", 1000, 1000, false, false, 1));
	DietSettings sDrop0 = toySettings(4500); sDrop0.organs = dtoSize(1, 0, 1); sDrop0.base = dtoSize(1, 0, 1); sDrop0.overdrinkCandidates = false;
	SmmDietFit fitDrop0 = smmDietFitPlan(smmDietPlanDay(sDrop0, false), sDrop0, false, 1500.0, "", "spareNone");
	int [string] uDrop0 = smmDietPlanUnits(fitDrop0.plan);
	check(!fitDrop0.over && !fitDrop0.ownedOnly && uDrop0["plain food"] == 1 && uDrop0[kSmmDietSynthGreedName] == 0 && fitDrop0.toBuy == 1000.0, "unaffordable 1x Greed drops to 0 and keeps affordable food");
	// Terminal pass limit drops unverified tradeable synthesis rather than returning stale pair
	clear(dietConsumables);
	smmDietAdd(toy("plain food", 4, "food", 1, 0, 0, 1000));
	smmDietAdd(toySynthItem("peppermint sprout", "Crimbo candied pecan", 1000, 1000, false, false, 1));
	smmDietSynthVerifiedPair = "";
	SmmDietFit fitUnver = smmDietFitPlan(smmDietPlanDay(sDrop0, false), sDrop0, false, 10000.0, "refreshUnverifiedSynth", "spareNone");
	int [string] uUnver = smmDietPlanUnits(fitUnver.plan);
	check(uUnver["plain food"] == 1 && uUnver[kSmmDietSynthGreedName] == 0, "terminal refresh pass drops unverified tradeable Greed");

	clear(dietConsumables);
	DietSettings sTurn = toySettings(5000);
	sTurn.organs = dtoSize(0, 0, 0); sTurn.base = dtoSize(0, 0, 0); sTurn.overdrinkCandidates = false;
	sTurn.extraTimeUsed = 0; sTurn.clocksUsed = 0; sTurn.chocLove = 0;
	smmDietAdd(toy("extra time", 0, "", 0, 0, 0, 6000));
	smmDietAdd(toy("clock", 0, "", 0, 0, 0, 4000));
	DietItem love = toy("LOV Extraterrestrial Chocolate", 0, "", 0, 0, 0, 5); love.owned = true; love.limit = 2;
	smmDietAdd(love);
	DietResult rTurn = smmDietOptimize(sTurn);
	int [string] uTurn; float turnSum = 0;
	foreach i, row in rTurn.rows { uTurn[row.name] += row.amount; turnSum += row.turns; }
	check(uTurn["extra time"] == 2, "extra time takes 2 profitable tiers: " + uTurn["extra time"]);
	check(uTurn["clock"] == 2, "clock takes 2 profitable tiers: " + uTurn["clock"]);
	check(uTurn["LOV Extraterrestrial Chocolate"] == 2, "LOV chocolate bounded by 2 spares: " + uTurn["LOV Extraterrestrial Chocolate"]);
	near(turnSum, 18.0, "extra time + clock + LOV = 18 turns");
	sTurn.extraTimeUsed = 1; sTurn.clocksUsed = 1; sTurn.chocLove = 2;
	DietResult rTurnUsed = smmDietOptimize(sTurn); int [string] uTurnUsed;
	foreach i, row in rTurnUsed.rows uTurnUsed[row.name] += row.amount;
	check(uTurnUsed["extra time"] == 1 && uTurnUsed["clock"] == 1 && uTurnUsed["LOV Extraterrestrial Chocolate"] == 1, "daily counters skip used turngen tiers");

	dtoS = toySettings(5000); dtoS.classid = 2;
	bounds(ranged("big meal", "food", "", 5, 0), $strings[whet stone, mini kiwi aioli, special seasoning], 19.0, 21.0, "5-full food with whet stone + kiwi aioli + seasoning");
	clear(dietConsumables);
	smmDietAdd(toy("big meal", 20, "food", 5, 0, 0, 10000)); smmDietAdd(toy("tiny snack", 4, "food", 1, 0, 0, 2000));
	smmDietAdd(toy("whet stone", 0, "", 0, 0, 0, 2000)); smmDietAdd(toy("mini kiwi aioli", 0, "", 0, 0, 0, 10000));
	DietSettings sHelp = toySettings(5000); sHelp.organs = dtoSize(5, 0, 0); sHelp.base = dtoSize(5, 0, 0); sHelp.overdrinkCandidates = false;
	int [string] uBig = smmDietPlanUnits(smmDietPlanDay(sHelp, false));
	check(uBig["big meal"] == 1 && uBig["whet stone"] == 1 && uBig["mini kiwi aioli"] == 1, "5-full uses whet stone + kiwi aioli: " + unitList(uBig));
	sHelp.organs = dtoSize(1, 0, 0); sHelp.base = dtoSize(1, 0, 0);
	int [string] uTiny = smmDietPlanUnits(smmDietPlanDay(sHelp, false));
	check(uTiny["tiny snack"] == 1 && uTiny["whet stone"] == 1 && uTiny["mini kiwi aioli"] == 0, "1-full uses whet stone, skips kiwi aioli: " + unitList(uTiny));

	check(smmDietAug16Available(true, false, 4, false, 1), "Aug. 16th available <5 casts");
	check(!smmDietAug16Available(true, false, 5, false, 1), "Aug. 16th unavailable at 5 casts off-day");
	check(smmDietAug16Available(true, false, 5, true, 1), "Aug. 16th available on Aug 16 at 5 casts");
	check(!smmDietAug16Available(true, true, 0, true, 1) && !smmDietAug16Available(false, false, 0, true, 1) && !smmDietAug16Available(true, false, 0, true, 0), "Aug. 16th respects flags/skill/allowance");
	clear(dietConsumables); smmDietAdd(toy("small food", 6, "food", 1, 0, 0, 2000));
	DietItem aug16 = smmDietNewItem(kSmmDietAug16Name);
	aug16.type = "extender"; aug16.hasSize = true; aug16.size = dtoSize(-1, 0, 0); aug16.limit = 1; aug16.price = 1; aug16.owned = true;
	smmDietAdd(aug16);
	DietSettings sAug = toySettings(5000); sAug.organs = dtoSize(1, 0, 0); sAug.base = dtoSize(1, 0, 0); sAug.overdrinkCandidates = false;
	int [string] uAug = smmDietPlanUnits(smmDietPlanDay(sAug, false));
	check(uAug["small food"] == 2 && uAug[kSmmDietAug16Name] == 0, "Aug. 16th extends stomach by 1 without buying: " + unitList(uAug));
}

void testNightcapPreflightAndMuseumCredits() {
	// Pre-buy pending purchase reconciliation: idempotent across crash BOTH
	// before and after freshCredits / spend recording, and rejects contradictory
	// quantity/payment evidence (unrelated Meat change or credit without payment).
	int [int] credits;
	int sealId = to_int($item[seal tooth]);
	string pRec = "20261219:1:1|" + sealId + "|5|2|1|100000|40000|30000|7000";
	// Boundary 1: crash immediately after buy() BEFORE freshCredits or _smm.diet.spent/bought update
	SmmDietPendingReconcile rBefore = smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 7, 88000, 1, 40000, 30000);
	check(rBefore.error == "" && rBefore.targetCredit == 3 && rBefore.targetSpent == 52000 && rBefore.targetBought == 42000,
		"pendingBuy crash before credit/spend write promotes exact delta (+2 copies, +12k spent/bought)");
	// Boundary 2: crash AFTER freshCredits and _smm.diet.spent/bought were already written, BEFORE pendingBuy cleared
	SmmDietPendingReconcile rAfter = smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 7, 88000, 3, 52000, 42000);
	check(rAfter.error == "" && rAfter.targetCredit == 3 && rAfter.targetSpent == 52000 && rAfter.targetBought == 42000,
		"pendingBuy crash after credit/spend write is strictly idempotent (zero double-credit or double-spend)");
	// Contradictory deltas fail closed (preserving pending record)
	check(smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 7, 100000, 1, 40000, 30000).error == "pending_buy_reconcile",
		"pendingBuy rejects holdings gain with unchanged Meat (credit without payment)");
	check(smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 5, 95000, 1, 40000, 30000).error == "pending_buy_reconcile",
		"pendingBuy rejects unchanged holdings with decreased Meat (unrelated Meat loss)");
	check(smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 7, 80000, 1, 40000, 30000).error == "pending_buy_reconcile",
		"pendingBuy rejects Meat drop exceeding delta * unitCap (20k > 2*7k)");
	check(smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 5, 100000, 1, 40000, 30000).error == "",
		"pendingBuy with 0 holdings delta and 0 Meat delta reconciles cleanly");
	// Boundary 3: unexpected external credit tamper fails closed
	SmmDietPendingReconcile rTamper = smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 7, 88000, 2, 52000, 42000);
	check(rTamper.error == "pending_buy_reconcile", "pendingBuy fails closed when persisted credit matches neither prev nor target");

	// Wrapper compatibility & bounds checks
	string p0 = "20261219:1:1|" + sealId + "|5|2|0|50000|0|0|1000";
	check(smmDietReconcilePendingBuyFrom(p0, "20261219:1:1", 7, credits) == "" && credits[sealId] == 2,
		"pendingBuy promotes exact verified purchase delta into freshCredits on restart");
	check(smmDietReconcilePendingBuyFrom("20261219:1:1|" + sealId + "|5|2|2|50000|0|0|1000", "20261219:1:1", 5, credits) == "" && credits[sealId] == 2,
		"pendingBuy with 0 delta adds no spurious credit");
	check(smmDietReconcilePendingBuyFrom(p0, "20261219:1:1", 4, credits) == "pending_buy_reconcile",
		"pendingBuy fails closed when holdings dropped below pre-buy count");
	check(smmDietReconcilePendingBuyFrom(p0, "20261219:1:1", 9, credits) == "pending_buy_reconcile",
		"pendingBuy fails closed when holdings exceed pre-buy + reqQty");
	check(smmDietReconcilePendingBuyFrom("20261218:1:1|" + sealId + "|5|2|0|50000|0|0|1000", "20261219:1:1", 1, credits) == "",
		"stale-epoch pendingBuy is ignored cleanly");
	// Reconciliation failure blocks ALL executing modes (execute/turngen/finish), while planning stays allowed
	check(smmDietMuseumExecuteBlock("pending_buy_reconcile", true) == "pending_buy_reconcile"
		&& smmDietMuseumExecuteBlock("museum_credit_mismatch", true) == "museum_credit_mismatch"
		&& smmDietMuseumExecuteBlock("pending_buy_reconcile", false) == ""
		&& smmDietMuseumExecuteBlock("", true) == "",
		"Museum reconciliation errors block every executing diet mode (execute/turngen/finish) while keeping planning open");

	// Persisted fresh-copy Museum credit reconciliation (never consumes original reserved stock)
	check(smmDietReconciledFreshCredit(2, 7, 5) == 2, "fresh credit 2 with 7 owned and 5 reserved stays usable without touching reserved 5");
	check(smmDietReconciledFreshCredit(2, 6, 5) == -1, "fresh credit 2 with only 1 copy above reserved 5 fails closed");
	check(smmDietReconciledFreshCredit(2, 4, 5) == -1, "holdings below pre-purchase Museum reserve fail closed");
	check(smmDietReconciledFreshCredit(0, 5, 5) == 0, "zero fresh credit stays zero");

	// Post-spend-down rollover loss check (allows need_spend_down when held > stopAt)
	check(smmDietProjectedRolloverLoss(10, 37.0, 0.0, 5, true, 173) <= 0, "sink-present plan has zero rollover loss");
	check(smmDietProjectedRolloverLoss(10, 37.0, 0.0, 5, false, 173) > 0, "excessive post-spend-down without sink detects rollover loss");
	check(smmDietProjectedRolloverLoss(0, 27.0, 0.0, 5, false, 173) <= 0, "trimmed post-spend-down fits inside 200 cap");

	// Aggregate Speakeasy verification
	clear(dietConsumables);
	DietItem spDrink = toy("Bee's Knees", 10, "booze", 0, 2, 0, 500);
	spDrink.speakeasy = 500;
	smmDietAdd(spDrink);
	DietPlan spPlan = new DietPlan();
	spPlan.rows[0] = toyRow("Bee's Knees");
	spPlan.rows[0].spec = 0;
	dtoSpecs[0] = new DietSpec();
	dtoSpecs[0].item = spDrink;
	spPlan.parts[0, 1] = 2;
	spPlan.parts[0, 3] = 2;
	check(smmDietVerifySpeakeasyFrom(spPlan, 4, 3, true, 5000.0) == "speakeasy_limit", "aggregate Phase 1-4 Speakeasy drinks > remaining uses fails closed");
	check(smmDietVerifySpeakeasyFrom(spPlan, 4, 4, false, 5000.0) == "speakeasy_inaccessible", "inaccessible Speakeasy fails closed");
	check(smmDietVerifySpeakeasyFrom(spPlan, 4, 4, true, 1500.0) == "speakeasy_meat", "insufficient Meat for aggregate Speakeasy cost fails closed");
	check(smmDietVerifySpeakeasyFrom(spPlan, 4, 4, true, 2000.0) == "", "accessible Speakeasy within uses and Meat passes");
	// Cash-limited Speakeasy & zero-Speakeasy mall+NPC affordability checks
	check(smmDietVerifyCashAndBudget(1500.0, 1000.0, 1000000.0) == "insufficient_meat",
		"terminal preflight rejects 1,500 purchase with 1,000 Meat on hand even with 1M budget and zero Speakeasy drinks");
	check(smmDietVerifyCashAndBudget(1500.0, 100000.0, 1000.0) == "over_budget" && smmDietVerifyCashAndBudget(1500.0, 1500.0, 1500.0) == "",
		"smmDietVerifyCashAndBudget enforces both budget room and on-hand cash");
	DietPlan spSingle = new DietPlan();
	spSingle.rows[0] = toyRow("Bee's Knees");
	spSingle.rows[0].spec = 0;
	spSingle.parts[0, 1] = 1;
	float spRoom = smmDietSpeakeasyCashRoom(1000.0, 1000000.0, 900.0);
	check(spRoom < 101.0 && smmDietVerifySpeakeasyFrom(spSingle, 4, 3, true, spRoom) == "speakeasy_meat",
		"Speakeasy preflight deducts planned mall cost from both my_meat() and budget room");

	// Quantity-aware terminal needBuy + NPC dependency expansion (shared items + helpers + wishes)
	clear(dietConsumables);
	smmDietAdd(toy("seal tooth", 10, "food", 1, 0, 0, 1000));
	smmDietAdd(toy("pocket wish", 0, "", 0, 0, 0, 50000));
	smmDietAdd(toy("fortune cookie", 1, "food", 1, 0, 0, 40)); // NPC-priced item
	DietPlan nbPlan = new DietPlan();
	nbPlan.rows[0] = toyRow("seal tooth");
	dtoNote(nbPlan.rows[0], "effect", "wish for", "Refined Palate", false);
	nbPlan.parts[0, 1] = 3;
	nbPlan.parts[0, 3] = 2;
	nbPlan.rows[1] = toyRow("fortune cookie");
	nbPlan.parts[1, 3] = 2;
	int [item] needNone = smmDietTerminalNeedBuy(nbPlan, 4, "spareNone");
	int [item] needNpc = smmDietTerminalNeedNpc(nbPlan, 4, "spareNone");
	check(needNone[$item[seal tooth]] == 5 && needNone[$item[pocket wish]] == 1 && !(needNone contains $item[fortune cookie]),
		"smmDietTerminalNeedBuy sums Phase 1+3 mall quantities and excludes NPC-priced dependencies");
	check(needNpc[$item[fortune cookie]] == 2,
		"smmDietTerminalNeedNpc tracks unowned NPC dependencies separately for combined preflight cash/acquisition");
	// Mixed mall (1000) + NPC (80) combined cash check rejects 1050 Meat even though mall alone (1000) fits
	check(smmDietVerifyCashAndBudget(1000.0 + 2 * 40.0, 1050.0, 1000000.0) == "insufficient_meat",
		"mixed mall + NPC dependency cash check catches combined shortfall before consumption");
	int [item] needFour = smmDietTerminalNeedBuy(nbPlan, 4, "spareFourEach");
	check(needFour[$item[seal tooth]] == 1 && !(needFour contains $item[pocket wish]),
		"smmDietTerminalNeedBuy subtracts exact owned spares");
	// Terminal verification in execute/turngen (Phase 1/2) catches unverified cacheOnly items
	clear(smmPGResponses);
	smmPGFileLoaded = true;
	smmPGLoadedDay = smmPGDay();
	DietSettings termSettings = toySettings(4500);
	check(smmDietVerifyPlanTerminal(nbPlan, termSettings, 1, 1000000.0, true, "spareNone").starts_with("unverified_price:"),
		"Phase 1 cacheOnly terminal verification rejects uncached purchase");
	// Uncached Phase 3-4 count for finish reserve excludes already-cached items
	check(smmDietUncachedFinishItems(nbPlan, "spareNone") == 1,
		"smmDietUncachedFinishItems counts uncached Phase 3-4 purchased items (seal tooth)");
	smmPGResponses[to_int($item[seal tooth])] = "{\"itemId\":" + to_int($item[seal tooth]) + ",\"value\":{\"__decimal__\":\"1000\"}}";
	check(smmDietUncachedFinishItems(nbPlan, "spareNone") == 0,
		"smmDietUncachedFinishItems excludes already-cached Phase 3-4 items");
	clear(smmPGResponses);

	// Finding 1 regression: early execute fillBase and turngen fillBase sweat omit
	// phases 3-4 and must preserve the default 10-request Pricegun finish reserve
	// until a whole-day plan (without fillBase) actually models phases 3-4.
	boolean prevPgFixture = smmPGFixtureMode;
	string prevPgDate = smmPGDateOverride;
	string [string] prevPgProps;
	foreach k, v in smmPGTestProps prevPgProps[k] = v;
	smmPGFixtureMode = true;
	smmPGDateOverride = "20261220";
	clear(smmPGTestProps);
	clear(smmPGResponses);
	smmPGFileLoaded = true;
	smmPGLoadedDay = "20261220";
	clear(dietConsumables);
	smmDietAdd(toy("seal tooth", 10, "food", 5, 0, 0, 1000));
	smmDietAdd(toy("fine drink", 12, "booze", 0, 2, 0, 2000));
	smmDietAdd(toy("Knob Goblin seltzer", 12, "booze", 0, 2, 0, 2000));
	smmDietAdd(toy("fortune cookie", 2, "food", 1, 0, 0, 40));
	// Step 1: execute fillBase (no phases 3-4) -> must NOT overwrite default 10 reserve
	string [string] optsExecFill = smmDietParseArgs("execute fillBase yes");
	DietSettings sExecFill = toySettings(4500);
	sExecFill.organs = dtoSize(17, 16, 0);
	sExecFill.base = dtoSize(15, 14, 0);
	sExecFill.stooper = true;
	sExecFill.gear[0] = smmDietGear("angelbone chopsticks", "acc1", smmDietCapacityGear["angelbone chopsticks"], false);
	if (smmDietOpt(optsExecFill, "fillBase") && !smmDietOpt(optsExecFill, "finish")) smmDietApplyFillBase(sExecFill);
	DietPlan pExecFill = smmDietPlanDay(sExecFill, false);
	check(!smmDietMaybeUpdateFinishReserve(pExecFill, sExecFill, false, true, "spareNone"),
		"execute fillBase skips updating Pricegun finish reserve");
	check(smmPGFinishReserveFrom(smmPGTestProps[kSmmPGFinishReserveKey], "20261220") == 10,
		"execute fillBase preserves default 10-request Pricegun finish reserve");
	// Step 2: turngen fillBase sweat (still no phases 3-4) -> still preserves default 10
	string [string] optsTurnFill = smmDietParseArgs("turngen fillBase sweat yes");
	DietSettings sTurnFill = toySettings(4500);
	sTurnFill.organs = dtoSize(17, 16, 0);
	sTurnFill.base = dtoSize(15, 14, 0);
	sTurnFill.stooper = true;
	if (smmDietOpt(optsTurnFill, "fillBase") && !smmDietOpt(optsTurnFill, "finish")) smmDietApplyFillBase(sTurnFill);
	DietPlan pTurnFill = smmDietPlanDay(sTurnFill, false);
	check(!smmDietMaybeUpdateFinishReserve(pTurnFill, sTurnFill, false, true, "spareNone"),
		"turngen fillBase sweat skips updating Pricegun finish reserve");
	check(smmPGFinishReserveFrom(smmPGTestProps[kSmmPGFinishReserveKey], "20261220") == 10,
		"turngen fillBase sweat preserves default 10-request Pricegun finish reserve");
	check(!smmPGAdmitFrom("normal", 487, 0, 0, smmPGFinishReserveFrom(smmPGTestProps[kSmmPGFinishReserveKey], "20261220"), 3, false, false, 500),
		"normal traffic still stops at 487 while full 10-request finish reserve is preserved across fillBase calls");
	// Step 3: whole-day turngen sweat (no fillBase) -> models phases 3-4 and updates reserve
	DietSettings sWholeDay = toySettings(4500);
	sWholeDay.organs = dtoSize(15, 16, 0);
	sWholeDay.base = dtoSize(10, 14, 0);
	sWholeDay.stooper = true;
	DietPlan pWholeDay = new DietPlan();
	pWholeDay.rows[0] = toyRow("seal tooth"); pWholeDay.parts[0, 3] = 1;
	pWholeDay.rows[1] = toyRow("Knob Goblin seltzer"); pWholeDay.parts[1, 3] = 1;
	pWholeDay.rows[2] = toyRow("Cloaca-Cola"); pWholeDay.parts[2, 4] = 1;
	smmDietAdd(toy("Cloaca-Cola", 10, "booze", 0, 2, 0, 2000));
	check(smmDietMaybeUpdateFinishReserve(pWholeDay, sWholeDay, false, true, "spareNone"),
		"whole-day turngen sweat (without fillBase) updates Pricegun finish reserve");
	check(smmPGFinishReserveFrom(smmPGTestProps[kSmmPGFinishReserveKey], "20261220") == 3,
		"whole-day plan sets finish reserve to exact 3 uncached Phase 3-4 items");
	check(!smmDietMaybeUpdateFinishReserve(pWholeDay, sWholeDay, true, true, "spareNone")
		&& !smmDietMaybeUpdateFinishReserve(pWholeDay, sWholeDay, false, false, "spareNone"),
		"finish and read-only planning do not overwrite finish reserve");
	smmPGFixtureMode = prevPgFixture;
	smmPGDateOverride = prevPgDate;
	clear(smmPGTestProps);
	foreach k, v in prevPgProps smmPGTestProps[k] = v;
	clear(smmPGResponses);

	// Finding 2 regression: terminal affordability includes non-Speakeasy direct
	// cash costs (sausage grinder Meat fees, Mayoflex / Mayodiol) alongside mall,
	// NPC, and Speakeasy costs when checking my_meat(), budget room, and Speakeasy room.
	clear(dietConsumables);
	DietItem cashSausage = toy("magical sausage", 1, "simple", 0, 0, 0, 1332);
	cashSausage.owned = true;
	cashSausage.eat = true;
	smmDietAdd(cashSausage);
	DietItem cashMayo = toy("Mayoflex", 0, "", 0, 0, 0, 1000);
	smmDietAdd(cashMayo);
	DietItem cashCookie = toy("fortune cookie", 1, "food", 1, 0, 0, 40);
	smmDietAdd(cashCookie);
	DietItem cashSp = toy("Bee's Knees", 10, "booze", 0, 2, 0, 500);
	cashSp.speakeasy = 500;
	smmDietAdd(cashSp);
	DietPlan cashPlan = new DietPlan();
	cashPlan.rows[0] = toyRow("magical sausage");
	cashPlan.rows[0].spec = dtoNewSpec(cashSausage);
	cashPlan.parts[0, 2] = 2; // 2 * 1332 = 2664 Meat grinder fee
	cashPlan.rows[1] = toyRow("fortune cookie");
	cashPlan.rows[1].spec = dtoNewSpec(cashCookie);
	dtoNote(cashPlan.rows[1], "item", "using", "Mayoflex", true);
	cashPlan.parts[1, 1] = 1; // 40 NPC + 1000 Mayoflex
	cashPlan.rows[2] = toyRow("Bee's Knees");
	cashPlan.rows[2].spec = dtoNewSpec(cashSp);
	cashPlan.parts[2, 3] = 1; // 500 Speakeasy
	// Combined non-Speakeasy cost: 40 (NPC) + 2664 (sausages) + 1000 (Mayoflex) = 3704; plus 500 Speakeasy = 4204
	near(smmDietTerminalDirectCashCost(cashPlan, 4, "spareNone"), 3664.0,
		"smmDietTerminalDirectCashCost sums sausage grinder fees (2664) and unowned Mayoflex (1000)");
	clear(testCustomSpares);
	testCustomSpares["Mayoflex"] = 1;
	near(smmDietTerminalDirectCashCost(cashPlan, 4, "spareCustom"), 2664.0,
		"smmDietTerminalDirectCashCost subtracts owned Mayoflex spares while retaining sausage grinder fees");
	clear(testCustomSpares);
	check(smmDietVerifyPlanTerminal(cashPlan, termSettings, 4, 1000000.0, true, "spareNone", 3700.0, 3, true) == "insufficient_meat",
		"terminal verification rejects Meat below NPC + sausage + Mayoflex total (3700 < 3704)");
	check(smmDietVerifyPlanTerminal(cashPlan, termSettings, 4, 3700.0, true, "spareNone", 1000000.0, 3, true) == "over_budget",
		"terminal verification rejects budget room below NPC + sausage + Mayoflex total (3700 < 3704)");
	check(smmDietVerifyPlanTerminal(cashPlan, termSettings, 4, 1000000.0, true, "spareNone", 4000.0, 3, true) == "speakeasy_meat",
		"terminal verification deducts sausage + Mayoflex direct cash from Speakeasy room (4000 - 3704 < 500)");
	check(smmDietVerifyPlanTerminal(cashPlan, termSettings, 4, 4204.0, true, "spareNone", 4204.0, 3, true) == "",
		"terminal verification passes when Meat and budget cover NPC + sausage + Mayoflex + Speakeasy (4204)");

	// Finding 3 regression: capacity-lock cleanup guard is armed BEFORE
	// smmDietWearLateGear() so an abort during partial gear swaps keeps gear on
	// and never restores checkpoint while leaving _smm.diet.capacityLock active.
	check(smmDietShouldKeepCapacityGear(true, true, false),
		"interrupted late-gear transition (wore=true, lockActive=true, !overdrunk) keeps gear on");
	check(smmDietShouldKeepCapacityGear(true, false, false),
		"wore=true without overdrink keeps gear on");
	check(smmDietShouldKeepCapacityGear(false, true, false),
		"active same-day capacity lock without overdrink keeps gear on");
	check(!smmDietShouldKeepCapacityGear(true, true, true),
		"verified overdrink releases capacity gear for checkpoint restore");
	check(!smmDietShouldKeepCapacityGear(false, false, false),
		"preflight failure before gear transition restores checkpoint normally");
	string dietCodeAll = dietStripLineComments(file_to_buffer("scripts/smmDiet.ash").to_string());
	string execBody = dietExtractFunctionBody(dietCodeAll, "void smmDietExecute(DietPlan plan, DietSettings settings, int lastPhase)");
	string mainBody = dietExtractFunctionBody(dietCodeAll, "void smmDietMainBody(string [string] opts)");
	int worePos = index_of(execBody, "wore = true;");
	int lockPos = index_of(execBody, "set_property(kSmmDietCapacityLockKey");
	int wearPos = index_of(execBody, "smmDietWearLateGear(");
	check(worePos > 0 && lockPos > 0 && wearPos > 0 && worePos < wearPos && lockPos < wearPos,
		"smmDietExecute arms both wore and capacityLock BEFORE calling smmDietWearLateGear()");
	check(contains_text(execBody, "smmDietShouldKeepCapacityGear("),
		"smmDietExecute finally block delegates keepGear policy to smmDietShouldKeepCapacityGear()");
	check(contains_text(mainBody, "smmDietMaybeUpdateFinishReserve(") && !contains_text(mainBody, "smmPricegunSetFinishReserve("),
		"smmDietMainBody updates finish reserve strictly through smmDietMaybeUpdateFinishReserve()");

	// Finding 4 regression: owned-only spare allocation validates every required
	// owned copy (including shared owned candies across synthesis/direct entries)
	// and fails closed instead of silently discarding short smmDietTakeSpare() counts.
	clear(dietConsumables);
	DietItem ownDirectPecan = toy("Crimbo candied pecan", 8, "food", 1, 0, 0, 900);
	ownDirectPecan.owned = true;
	ownDirectPecan.limit = 2;
	DietItem ownSynthGreed = toySynthItem("peppermint sprout", "Crimbo candied pecan", 600, 900, true, true, 3);
	DietItem ownSynthAlt = toySynthItem("peppermint sprout", "Crimbo candied pecan", 600, 900, true, true, 3);
	ownSynthAlt.name = "Synthesis: Learning";
	smmDietAdd(ownDirectPecan);
	smmDietAdd(ownSynthGreed);
	smmDietAdd(ownSynthAlt);
	DietPlan sharedShortPlan = new DietPlan();
	sharedShortPlan.rows[0] = toyRow("Crimbo candied pecan");
	sharedShortPlan.rows[0].spec = dtoNewSpec(ownDirectPecan);
	sharedShortPlan.parts[0, 1] = 2;
	sharedShortPlan.rows[1] = toyRow(kSmmDietSynthGreedName);
	sharedShortPlan.rows[1].spec = dtoNewSpec(ownSynthGreed);
	sharedShortPlan.parts[1, 1] = 2;
	clear(testCustomSpares);
	testCustomSpares["Crimbo candied pecan"] = 3; // needs 2 direct + 2 synth = 4
	testCustomSpares["peppermint sprout"] = 5;
	check(smmDietVerifyOwnedSpares(sharedShortPlan, termSettings, 4, "spareCustom") == "owned_shortage:Crimbo candied pecan",
		"direct + synthesis sharing insufficient owned candy (3 < 4) fails closed with owned_shortage");
	check(smmDietVerifyPlanTerminal(sharedShortPlan, termSettings, 4, 1000000.0, true, "spareCustom", 1000000.0, 3, true) == "owned_shortage:Crimbo candied pecan",
		"smmDietVerifyPlanTerminal rejects direct + synthesis shared owned candy shortage");
	// Two synthesis entries sharing insufficient owned candy (2 + 2 = 4 vs 3 spares)
	DietPlan twoSynthPlan = new DietPlan();
	twoSynthPlan.rows[0] = toyRow(kSmmDietSynthGreedName);
	twoSynthPlan.rows[0].spec = dtoNewSpec(ownSynthGreed);
	twoSynthPlan.parts[0, 1] = 2;
	twoSynthPlan.rows[1] = toyRow("Synthesis: Learning");
	twoSynthPlan.rows[1].spec = dtoNewSpec(ownSynthAlt);
	twoSynthPlan.parts[1, 3] = 2;
	check(smmDietVerifyOwnedSpares(twoSynthPlan, termSettings, 4, "spareCustom") == "owned_shortage:Crimbo candied pecan",
		"two synthesis entries sharing insufficient owned candy (3 < 4) fail closed with owned_shortage");
	// Sufficient spares (4 pecan, 5 sprout) pass cleanly
	testCustomSpares["Crimbo candied pecan"] = 4;
	check(smmDietVerifyOwnedSpares(sharedShortPlan, termSettings, 4, "spareCustom") == ""
		&& smmDietVerifyOwnedSpares(twoSynthPlan, termSettings, 4, "spareCustom") == ""
		&& smmDietVerifyPlanTerminal(sharedShortPlan, termSettings, 4, 1000000.0, true, "spareCustom", 1000000.0, 3, true) == "",
		"sufficient shared owned candy spares (4 == 4) pass terminal owned verification");
	// Same-candy synthesis (2*n = 4 vs 3 spares) fails closed
	clear(dietConsumables);
	DietItem sameCandyItem = toySynthItem("peppermint sprout", "peppermint sprout", 600, 600, true, true, 2);
	smmDietAdd(sameCandyItem);
	DietPlan sameCandyPlan = new DietPlan();
	sameCandyPlan.rows[0] = toyRow(kSmmDietSynthGreedName);
	sameCandyPlan.rows[0].spec = dtoNewSpec(sameCandyItem);
	sameCandyPlan.parts[0, 1] = 2;
	testCustomSpares["peppermint sprout"] = 3;
	check(smmDietVerifyOwnedSpares(sameCandyPlan, termSettings, 4, "spareCustom") == "owned_shortage:peppermint sprout",
		"same-candy owned synthesis (2*2 = 4 vs 3 spares) fails closed");
	testCustomSpares["peppermint sprout"] = 4;
	check(smmDietVerifyOwnedSpares(sameCandyPlan, termSettings, 4, "spareCustom") == "",
		"same-candy owned synthesis with exact 4 spares passes");
	clear(testCustomSpares);

	// Stage 2 multi-item budget accounting: smmDietBudgetLeftFrom() deducts
	// (meatAtStart - currentMeat) from the fixed pre-execution budgetRoom snapshot
	// without re-reading _smm.diet.spent, so multi-item Stage 2 purchases exceeding
	// half the remaining budget are counted once, never double-counted.
	near(smmDietBudgetLeftFrom(80000.0, 500000, 500000), 80000.0, "before Stage 2 buys, full budgetRoom remains");
	near(smmDietBudgetLeftFrom(80000.0, 500000, 450000), 30000.0, "after 50k Stage 2 purchase (>50% of 80k room), exact 30k remains (no double-count)");
	near(smmDietBudgetLeftFrom(80000.0, 500000, 425000), 5000.0, "after second 25k Stage 2 purchase, exact 5k remains for NPC/directCash/Speakeasy");
	near(smmDietBudgetLeftFrom(kSmmDietHuge, 500000, 400000), kSmmDietHuge, "unbounded budget stays unbounded");

	// Behavioral Stage 2 purchase seam: partial fulfillment, interruption +
	// pendingBuy credit restoration on restart, multi-item budget tracking, and
	// prevention of premature consumption.
	boolean prevS2Mode = smmDietStage2TestMode;
	float prevBudgetRoom = smmDietBudgetRoom;
	int prevMeatStart = smmDietMeatAtStart;
	boolean prevMusKnown = smmDietMuseumKnown;
	SmmDietSpare [item] prevMusSpare;
	foreach k, v in smmDietMuseumSpare prevMusSpare[k] = v;

	item itA = $item[seal tooth];
	item itB = $item[Knob Goblin seltzer];
	item itNpc = $item[fortune cookie];
	string s2Epoch = "20261220:1:1";
	clear(dietConsumables);
	DietItem diA = toy(itA.name, 10, "food", 1, 0, 0, 10000);
	DietItem diB = toy(itB.name, 10, "booze", 0, 1, 0, 10000);
	DietItem diNpc = toy(itNpc.name, 1, "food", 1, 0, 0, 40);
	smmDietAdd(diA); smmDietAdd(diB); smmDietAdd(diNpc);
	DietPlan s2Plan = new DietPlan();
	s2Plan.rows[0] = toyRow(itA.name); s2Plan.rows[0].spec = dtoNewSpec(diA); s2Plan.parts[0, 1] = 2;
	s2Plan.rows[1] = toyRow(itB.name); s2Plan.rows[1].spec = dtoNewSpec(diB); s2Plan.parts[1, 3] = 2;
	s2Plan.rows[2] = toyRow(itNpc.name); s2Plan.rows[2].spec = dtoNewSpec(diNpc); s2Plan.parts[2, 3] = 1;

	smmDietStage2TestMode = true;
	smmDietStage2TestBuyFn = "stage2SimBuy";
	smmDietMuseumKnown = true;
	clear(smmDietMuseumSpare);
	clear(smmDietStage2TestProps);
	clear(smmDietStage2TestTotal); clear(smmDietStage2TestInv); clear(smmDietStage2TestAvail); clear(smmDietStage2TestReserved);
	clear(smmDietStage2TestAvg); clear(smmDietStage2TestMall); clear(smmDietStage2TestNpc);
	clear(testCustomSpares); clear(testS2FillLimit); clear(testS2UnitPrice); clear(testS2BuyCalls);
	smmDietStage2TestAvg[itA] = 10000.0; smmDietStage2TestMall[itA] = 10000;
	smmDietStage2TestAvg[itB] = 10000.0; smmDietStage2TestMall[itB] = 10000;
	smmDietStage2TestNpc[itNpc] = 40;
	smmDietStage2TestReserved[itA] = 5; smmDietStage2TestTotal[itA] = 5; smmDietStage2TestAvail[itA] = 5;
	smmDietStage2TestReserved[itB] = 3; smmDietStage2TestTotal[itB] = 3; smmDietStage2TestAvail[itB] = 3;
	smmDietStage2TestSpLeft = 3; smmDietStage2TestSpAccess = true;

	// Case 1: Partial fulfillment on item B (1 of 2) after item A succeeds (2 of 2) ->
	// readyToConsume == false (no premature consumption!), item A & partial item B
	// fresh credits persisted, pendingBuy cleared, and NPC never attempted.
	smmDietStage2TestMeat = 100000;
	smmDietMeatAtStart = 100000;
	smmDietBudgetRoom = 50000.0; // >50% spent across item A (20k) + item B (10k)
	testS2UnitPrice[itA] = 10000; testS2FillLimit[itA] = 2;
	testS2UnitPrice[itB] = 10000; testS2FillLimit[itB] = 1; // short fill!
	testS2UnitPrice[itNpc] = 40; testS2FillLimit[itNpc] = 1;
	testS2InterruptOn = $item[none];
	SmmDietStage2Result rPartial = smmDietStage2Preflight(s2Plan, termSettings, s2Epoch, false, "spareCustom");
	check(!rPartial.readyToConsume && rPartial.error == "preflight_acquire_failed:" + itB.name,
		"Stage 2 partial fulfillment blocks consumption with preflight_acquire_failed: " + rPartial.error);
	check(rPartial.recordedSpent == 30000 && smmDietStage2TestProps[kSmmDietPendingBuyKey] == ""
		&& smmDietS2FreshCredit(s2Epoch, itA) == 2 && smmDietS2FreshCredit(s2Epoch, itB) == 1
		&& testS2BuyCalls[itNpc] == 0,
		"Stage 2 partial failure records exact spend/credits, clears pendingBuy, and skips later NPC buys");

	// Case 2: Mid-buy interruption on item B's remaining 1 copy -> pendingBuy stays
	// persisted with pre-buy state; restart reconciles exact delta into freshCredits
	// & spend, then retries Stage 2 cleanly (buys only NPC, zero double-buy of A/B)
	// and sets readyToConsume = true!
	testS2FillLimit[itB] = 1;
	testS2InterruptOn = itB;
	smmDietMeatAtStart = smmDietStage2TestMeat; // 70,000 remaining
	smmDietBudgetRoom = 20000.0; // 50k - 30k = 20k left (10k item B + 40 NPC fits)
	SmmDietStage2Result rInt = smmDietStage2Preflight(s2Plan, termSettings, s2Epoch, false, "spareCustom");
	check(!rInt.readyToConsume && rInt.error == "interrupted:" + itB.name
		&& smmDietStage2TestProps[kSmmDietPendingBuyKey] != "",
		"Stage 2 interruption stops before consumption and leaves pendingBuy record intact");
	// Simulate restart reconciliation of pendingBuy
	SmmDietPendingReconcile rec = smmDietReconcilePendingBuyState(
		smmDietStage2TestProps[kSmmDietPendingBuyKey], s2Epoch,
		smmDietStage2TestTotal[itB], smmDietStage2TestMeat,
		smmDietS2FreshCredit(s2Epoch, itB),
		smmDietStage2TestProps["_smm.diet.spent"].to_int(),
		smmDietStage2TestProps["_smm.diet.bought"].to_int());
	check(rec.error == "" && rec.targetCredit == 2 && rec.targetSpent == 40000 && rec.targetBought == 40000,
		"restart reconciliation promotes interrupted item B delta (credit 1->2, spent 30k->40k)");
	smmDietS2SetFreshCredit(s2Epoch, itB, rec.targetCredit);
	smmDietStage2TestProps["_smm.diet.spent"] = to_string(rec.targetSpent);
	smmDietStage2TestProps["_smm.diet.bought"] = to_string(rec.targetBought);
	smmDietStage2TestProps[kSmmDietPendingBuyKey] = "";
	// Restart Stage 2: A (2/2) and B (2/2) are now credited spares; only NPC (40) is bought!
	int callsABefore = testS2BuyCalls[itA];
	int callsBBefore = testS2BuyCalls[itB];
	smmDietMeatAtStart = smmDietStage2TestMeat; // 60,000 remaining
	smmDietBudgetRoom = 10000.0; // 50k - 40k = 10k left
	SmmDietStage2Result rRestart = smmDietStage2Preflight(s2Plan, termSettings, s2Epoch, false, "spareCustom");
	check(rRestart.readyToConsume && rRestart.error == "" && rRestart.recordedSpent == 40
		&& testS2BuyCalls[itA] == callsABefore && testS2BuyCalls[itB] == callsBBefore
		&& testS2BuyCalls[itNpc] == 1,
		"post-reconciliation Stage 2 restart buys only missing NPC item with zero double-buy and unlocks consumption");

	smmDietStage2TestMode = prevS2Mode;
	smmDietBudgetRoom = prevBudgetRoom;
	smmDietMeatAtStart = prevMeatStart;
	smmDietMuseumKnown = prevMusKnown;
	clear(smmDietMuseumSpare); foreach k, v in prevMusSpare smmDietMuseumSpare[k] = v;
	clear(testCustomSpares); clear(testS2FillLimit); clear(testS2UnitPrice); clear(testS2BuyCalls);
	clear(smmDietStage2TestProps);
}

void main() {
 check(smmYetiAffordable(800,400,"adventures") && !smmYetiAffordable(799,400,"adventures"),"Yeti retains the full twenty-pound base XP reserve");
 check(smmYetiAffordable(625,400,"effect") && !smmYetiAffordable(700,500,"effect"),"larger explicit Yeti XP reserves constrain each menu action");
 check(!smmYetiAffordable(10000,0,"unknown") && !smmYetiPrepare("adventures"),"unknown modes and logged-out preparations refuse");
 string menu="<form><input name=whichchoice value=1560><input name=option value=7><input value=\"Make my next drink impossibly cold!\">Costs 400 familiar experience</form>";
 check(smmYetiOption(menu,"adventures")==7,"Yeti choice is identified by label and cost rather than an assumed numeric position");
 check(smmYetiOption(menu.replace_string("400","399"),"adventures")==0 && smmYetiOption(menu+"He's busy with a cooler","adventures")==0,"changed costs and an existing preparation refuse");
 check(smmYetiOption(menu+menu,"adventures")==0 && smmYetiOption(menu.replace_string("1560","1561"),"adventures")==0,"ambiguous or wrong choice menus refuse");
	check(smmDietHelperVerb("fudge spork") == "eat" && smmDietHelperVerb("Ol' Scratch's salad fork") == "eat","food helpers are eaten, not used");
	check(smmDietHelperVerb("Frosty's frosty mug") == "drink" && smmDietHelperVerb("BGE shotglass") == "drink","drink helpers are drunk, not used");
	check(smmDietHelperVerb("munchies pill") == "use" && smmDietHelperVerb("Mayoflex") == "use","other helpers are still used");
	foreach h in smmDietUseBefore check(to_item(h) != $item[none],"helper " + h + " is a known item");
	check(smmDietHelperChangesCapacity("Mayodiol") && !smmDietHelperChangesCapacity("fudge spork") && !smmDietHelperChangesCapacity("Mayoflex"),"only capacity-changing helpers stop the diet when they fail");
	testAverage();
	testRule();
	testBuyCap();
	testRestrict();
	testBudget();
	testPaidUnits();
	testPaidPlans();
	testBounds();
	testPhases();
	testArgs();
	testGarboCoordination();
	testChocolateStock();
	testReservations();
	testReservedOrgans();
	testThreeSheetsRolloverBonus();
	testPocketWish();
	testSynthesisGreedAndTurngen();
	testNightcapPreflightAndMuseumCredits();
	check(smmDietSkippable("cannot get Sacramento wine", false), "2026-12-06: an unbuyable fill drink is skipped, not a stop before the nightcap");
	check(!smmDietSkippable("cannot get mulled berry wine", true), "the nightcap itself still stops the run");
	check(!smmDietSkippable("organ capacity reserved for another task: x", false), "other errors still stop the run");
	check(smmDietUnderdrunkProblem(true, 2, 20, 21) != "", "skipped drinks that leave the nightcap under the limit are reported, not 'Diet done'");
	check(smmDietUnderdrunkProblem(true, 1, 23, 21) == "", "overdrunk after a skip: the finish counts as done");
	check(smmDietUnderdrunkProblem(true, 0, 20, 21) == "", "nothing skipped: the existing under-full nightcap policy is unchanged");
	check(smmDietUnderdrunkProblem(false, 2, 5, 21) == "", "early phases never expect overdrinking");
	check(smmDietFallbackMode("item", 0, 100, 100, 1000, false, "Cooking", 0, 0, 0, false, 0) == "", "zero missing needs no fallback");
	check(smmDietFallbackMode("npc drink", 1, 100, 100, 1000, false, "", 0, 0, 0, false, 0) == "npc", "affordable unfenced NPC item uses npc mode");
	check(smmDietFallbackMode("npc drink", 1, 100, 100, 1000, true, "", 0, 0, 0, false, 0) == "", "no-buy fence blocks NPC fallback purchase");
	check(smmDietFallbackMode("npc drink", 1, 100, 100, 99, false, "", 0, 0, 0, false, 0) == "", "short diet budget blocks NPC fallback purchase");
	check(smmDietFallbackMode("magical sausage", 1, 0, 111, 1000, false, "", 0, 0, 0, false, 0) == "sausage", "affordable unfenced sausage uses sausage mode");
	check(smmDietFallbackMode("magical sausage", 1, 0, 111, 1000, true, "", 0, 0, 0, false, 0) == "", "no-buy fence blocks paid sausage grinding");
	check(smmDietFallbackMode("Mayoflex", 1, 0, 1000, 1000, false, "", 0, 0, 0, false, 0) == "mayo", "affordable unfenced Mayo helper uses mayo mode");
	check(smmDietFallbackMode("Mayoflex", 1, 0, 1000, 1000, true, "", 0, 0, 0, false, 0) == "", "no-buy fence blocks Mayo Clinic purchase");
	check(smmDietFallbackAllowsCoinmasters("mayo"), "Mayo Clinic fallback keeps coinmasters enabled");
	check(!smmDietFallbackAllowsCoinmasters("npc") && !smmDietFallbackAllowsCoinmasters("sausage") && !smmDietFallbackAllowsCoinmasters("owned-craft") && !smmDietFallbackAllowsCoinmasters(""), "non-mayo fallbacks fence coinmasters");
	check(smmDietFallbackMode("homemade dish", 1, 0, 0, 0, true, "Cooking", 0, 0, 0, false, 0) == "owned-craft", "free owned cooking stays allowed even under no-buy fence");
	check(smmDietFallbackMode("fancy dish", 1, 0, 0, 1000, false, "Cooking (fancy)", 0, 0, 0, false, 0) == "", "fancy cooking without free cooks is blocked before retrieve_item");
	check(smmDietFallbackMode("paid craft", 1, 0, 0, 1000, false, "Cooking", 1, 0, 0, false, 0) == "", "paid-turn craft is blocked before retrieve_item");
	check(smmDietFallbackMode("unmodeled fee", 1, 0, 0, 1000, false, "Meatsmithing", 0, 0, 0, false, 0) == "", "unsupported fee craft method is blocked before retrieve_item");
	if (failures == 0) print("PASS smmDietTest: " + checks + " checks");
	else print("FAILED smmDietTest: " + failures + " of " + checks + " checks", "red");
}
