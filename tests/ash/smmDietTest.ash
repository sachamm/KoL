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

void testSynthesisGreedAndTurngen() {
	// --- Sweet Synthesis: Greed helpers ---
	check(smmDietSynthesisGreedEnabled("") && smmDietSynthesisGreedEnabled("true") && smmDietSynthesisGreedEnabled(" TRUE "),
		"Synthesis: Greed is enabled by default and for true");
	check(!smmDietSynthesisGreedEnabled("false") && !smmDietSynthesisGreedEnabled(" FALSE "),
		"Synthesis: Greed can be disabled via setting");
	check(smmDietSynthesisGreedCasts(450, 0, 15) == 15, "450 target turns with 0 active -> 15 casts");
	check(smmDietSynthesisGreedCasts(450, 120, 15) == 11, "450 target turns with 120 active -> 11 casts");
	check(smmDietSynthesisGreedCasts(450, 450, 15) == 0 && smmDietSynthesisGreedCasts(450, 500, 15) == 0,
		"already at or above target turns -> 0 casts");
	check(smmDietSynthesisGreedCasts(450, 0, 10) == 10 && smmDietSynthesisGreedCasts(0, 0, 15) == 0,
		"maxCasts and zero target clamp Greed casts");
	check(smmDietSynthesisGreedCasts(450, 90, 5, 3) == 2 && smmDietSynthesisGreedCasts(450, 90, 5, 5) == 0,
		"daily Synthesis: Greed cast counter subtracts completed casts across replans");

	// Pick cheapest valid Synthesis: Greed complex-candy pair from real KoLmafia candies
	item [int] realComplex;
	foreach it in $items[] {
		if (it.candy_type == "complex" && count(realComplex) < 30) realComplex[count(realComplex)] = it;
	}
	item greedA = $item[none];
	item greedB = $item[none];
	for (int i = 0; i < count(realComplex) && greedA == $item[none]; i++) {
		for (int j = i; j < count(realComplex); j++) {
			if (sweet_synthesis_result(realComplex[i], realComplex[j]) == $effect[Synthesis: Greed]) {
				greedA = realComplex[i];
				greedB = realComplex[j];
				break;
			}
		}
	}
	check(greedA != $item[none] && greedB != $item[none], "found a valid real complex-candy pair for Synthesis: Greed");
	item [int] pickList = {greedA, greedB};
	float [item] pickPrices;
	pickPrices[greedA] = 500.0;
	pickPrices[greedB] = 800.0;
	boolean [item] pickOwned;
	int [item] pickSpares;
	SmmDietSynthPair picked = smmDietPickSynthesisPair(pickList, pickPrices, pickOwned, pickSpares, $effect[Synthesis: Greed]);
	check(picked.ok && sweet_synthesis_result(picked.a, picked.b) == $effect[Synthesis: Greed],
		"smmDietPickSynthesisPair finds valid Synthesis: Greed pair");
	// Owned-only pair with insufficient spares is rejected
	pickOwned[greedA] = true;
	pickSpares[greedA] = greedA == greedB ? 1 : 0;
	SmmDietSynthPair rejected = smmDietPickSynthesisPair(pickList, pickPrices, pickOwned, pickSpares, $effect[Synthesis: Greed]);
	check(!rejected.ok, "owned-only synthesis candy without enough spares is rejected");
	pickSpares[greedA] = greedA == greedB ? 4 : 2;
	SmmDietSynthPair bounded = smmDietPickSynthesisPair(pickList, pickPrices, pickOwned, pickSpares, $effect[Synthesis: Greed]);
	check(bounded.ok && bounded.limit == 2, "owned-only synthesis candy bounds cast limit to spare pairs: " + bounded.limit);

	// Scarce cheapest owned pair (1 cast) must not crowd out an abundant buyable pair (15 casts)
	item altA = $item[none];
	item altB = $item[none];
	for (int i = 0; i < count(realComplex) && altA == $item[none]; i++) {
		if (realComplex[i] == greedA || realComplex[i] == greedB) continue;
		for (int j = i; j < count(realComplex); j++) {
			if (realComplex[j] == greedA || realComplex[j] == greedB) continue;
			if (sweet_synthesis_result(realComplex[i], realComplex[j]) == $effect[Synthesis: Greed]) {
				altA = realComplex[i];
				altB = realComplex[j];
				break;
			}
		}
	}
	check(altA != $item[none] && altB != $item[none], "found a disjoint second complex-candy pair for Synthesis: Greed");
	item [int] multiList = {greedA, greedB, altA, altB};
	float [item] multiPrices;
	multiPrices[greedA] = 5.0; multiPrices[greedB] = 5.0;
	multiPrices[altA] = 1000.0; multiPrices[altB] = 1000.0;
	boolean [item] multiOwned;
	multiOwned[greedA] = true; multiOwned[greedB] = true;
	int [item] multiSpares;
	multiSpares[greedA] = greedA == greedB ? 2 : 1; // only 1 cast possible for scarce pair
	multiSpares[greedB] = greedA == greedB ? 2 : 1;
	SmmDietSynthPair abundant = smmDietPickSynthesisPair(multiList, multiPrices, multiOwned, multiSpares, $effect[Synthesis: Greed], 15, 27000.0);
	check(abundant.ok && abundant.a == altA && abundant.b == altB && abundant.limit == 0,
		"abundant buyable pair (15 casts) beats 1-cast scarce owned pair on total net value");

	// Bounding by feasible spleen cast capacity (spleenRoom=1, mojoLeft=0 -> 1 cast):
	// the cheaper 1-cast owned pair (10 Meat) must beat the 2,000-Meat buyable pair
	// instead of being crowded out by 15 infeasible target casts.
	check(smmDietMaxSynthSpleenCasts(1, 0) == 1 && smmDietMaxSynthSpleenCasts(1, 3) == 4
		&& smmDietMaxSynthSpleenCasts(0, 0) == 0 && smmDietMaxSynthSpleenCasts(-1, 0) == 0,
		"smmDietMaxSynthSpleenCasts bounds casts by spleen room plus usable mojo filters");
	int boundedWant = min(15, smmDietMaxSynthSpleenCasts(1, 0));
	SmmDietSynthPair boundedPick = smmDietPickSynthesisPair(multiList, multiPrices, multiOwned, multiSpares, $effect[Synthesis: Greed], boundedWant, 27000.0);
	check(boundedPick.ok && boundedPick.a == greedA && boundedPick.b == greedB && boundedPick.limit == 1,
		"bounded to 1 feasible spleen cast, cheaper 1-cast owned pair beats 2,000-Meat buyable pair");

	// Full selection-to-restriction sequence: when zero-budget mode runs after an abundant
	// buyable pair won initial selection, smmDietRestrictToOwned repicks the owned pair
	// instead of discarding Synthesis: Greed, while preserving verified opportunity prices.
	clear(smmDietPriceCache);
	SmmDietPrice pCheapA = new SmmDietPrice(); pCheapA.ok = true; pCheapA.price = 500.0;
	SmmDietPrice pCheapB = new SmmDietPrice(); pCheapB.ok = true; pCheapB.price = 600.0;
	smmDietPriceCache[greedA] = pCheapA;
	smmDietPriceCache[greedB] = pCheapB;
	clear(testCustomSpares);
	testCustomSpares[greedA.name] = greedA == greedB ? 4 : 2;
	testCustomSpares[greedB.name] = greedA == greedB ? 4 : 2;
	DietItem [int] restrictSeq;
	DietItem seqSynth = smmDietNewItem(kSmmDietSynthGreedName);
	seqSynth.type = "spleen";
	seqSynth.effectValue = 27000;
	seqSynth.effectvalue = 27000;
	smmDietApplySynthPair(seqSynth, abundant, 15);
	restrictSeq[0] = seqSynth;
	smmDietRestrictToOwned(restrictSeq, "spareCustom");
	check(count(restrictSeq) == 1 && restrictSeq[0].owned && restrictSeq[0].synthOwnedA && restrictSeq[0].synthOwnedB
		&& restrictSeq[0].limit == 2
		&& ((restrictSeq[0].synthA == greedA.name && restrictSeq[0].synthB == greedB.name)
			|| (restrictSeq[0].synthA == greedB.name && restrictSeq[0].synthB == greedA.name)),
		"zero-budget restrict repicks feasible owned pair (2 casts) after buyable pair won initial selection");

	// When zero-budget restriction shrinks feasible spleen capacity (0 owned mojo filters,
	// spleenRoom=1), even an already-owned 4-cast pair @ 2,000 Meat is re-scored at 1 cast
	// so a cheaper 1-cast owned pair @ 1,100 Meat wins; 0 spleen + 0 owned mojo drops synth.
	SmmDietPrice pAltRestrictA = new SmmDietPrice(); pAltRestrictA.ok = true; pAltRestrictA.price = 1000.0;
	SmmDietPrice pAltRestrictB = new SmmDietPrice(); pAltRestrictB.ok = true; pAltRestrictB.price = 1000.0;
	smmDietPriceCache[altA] = pAltRestrictA;
	smmDietPriceCache[altB] = pAltRestrictB;
	testCustomSpares[greedA.name] = greedA == greedB ? 2 : 1;
	testCustomSpares[greedB.name] = greedA == greedB ? 2 : 1;
	testCustomSpares[altA.name] = altA == altB ? 8 : 4;
	testCustomSpares[altB.name] = altA == altB ? 8 : 4;
	DietItem [int] capShrinkSeq;
	DietItem capShrinkSynth = smmDietNewItem(kSmmDietSynthGreedName);
	capShrinkSynth.type = "spleen";
	capShrinkSynth.effectValue = 27000;
	capShrinkSynth.effectvalue = 27000;
	smmDietApplySynthPair(capShrinkSynth, abundant, 4);
	capShrinkSynth.owned = true;
	capShrinkSynth.synthOwnedA = true;
	capShrinkSynth.synthOwnedB = true;
	capShrinkSeq[0] = capShrinkSynth;
	int prevBaseCasts = smmDietSynthBaseCasts;
	int prevSpleenRoom = smmDietSynthSpleenRoom;
	smmDietSynthBaseCasts = 4;
	smmDietSynthSpleenRoom = 1;
	smmDietRestrictToOwned(capShrinkSeq, "spareCustom");
	check(count(capShrinkSeq) == 1 && capShrinkSeq[0].limit == 1
		&& ((capShrinkSeq[0].synthA == greedA.name && capShrinkSeq[0].synthB == greedB.name)
			|| (capShrinkSeq[0].synthA == greedB.name && capShrinkSeq[0].synthB == greedA.name)),
		"zero-budget restrict with spleenRoom=1 and 0 owned mojo filters re-scores to cheaper 1-cast owned pair");
	smmDietSynthSpleenRoom = 0;
	// With an owned extra-greasy slider (-5 spleen) in consumables and 0 spleenRoom / 0 mojo,
	// Synthesis: Greed is retained (not dropped) using the food cleaner's recovered spleen capacity.
	DietItem [int] sliderCleanSeq;
	DietItem sliderItem = toy("extra-greasy slider", 27.5, "food", 5, 0, -5, 20000);
	sliderItem.limit = 1;
	DietItem pickleItem = toy("jar of fermented pickle juice", 27.5, "booze", 0, 5, -5, 25000);
	pickleItem.limit = 1;
	DietItem mojoItem = toy("mojo filter", 0, "extender", 0, 0, -1, 8000);
	mojoItem.limit = 3;
	DietItem priceyMojo = toy("mojo filter", 0, "extender", 0, 0, -1, 30000);
	priceyMojo.limit = 3;
	DietItem [int] cleanCheckList = {sliderItem, pickleItem, mojoItem};
	check(smmDietSpleenCleanerCapacity(cleanCheckList, 27000.0) == 13,
		"smmDietSpleenCleanerCapacity combines slider (-5), pickle juice (-5), and affordable mojo filters (-3)");
	DietItem [int] priceyCleanList = {sliderItem, priceyMojo};
	check(smmDietSpleenCleanerCapacity(priceyCleanList, 27000.0) == 5,
		"smmDietSpleenCleanerCapacity keeps food cleaners (-5) while skipping unaffordable extenders (>= effectVal)");
	testCustomSpares["extra-greasy slider"] = 1;
	DietItem sliderSynth = smmDietNewItem(kSmmDietSynthGreedName);
	sliderSynth.type = "spleen";
	sliderSynth.effectValue = 27000;
	sliderSynth.effectvalue = 27000;
	smmDietApplySynthPair(sliderSynth, abundant, 4);
	sliderCleanSeq[0] = sliderItem;
	sliderCleanSeq[1] = sliderSynth;
	smmDietRestrictToOwned(sliderCleanSeq, "spareCustom");
	check(count(sliderCleanSeq) == 2 && sliderCleanSeq[1].limit == 4,
		"zero-budget restrict with spleenRoom=0 retains Synthesis: Greed via owned extra-greasy slider (-5 spleen)");
	testCustomSpares["extra-greasy slider"] = 0;
	smmDietRestrictToOwned(capShrinkSeq, "spareCustom");
	check(count(capShrinkSeq) == 0, "zero-budget restrict removes Synthesis: Greed when spleenRoom=0 and 0 owned spleen cleaners");
	smmDietSynthBaseCasts = prevBaseCasts;
	smmDietSynthSpleenRoom = prevSpleenRoom;

	// High-market-value / low-autosell owned candy must preserve its opportunity price
	// and never get burned when a cheaper owned pair exists (or when cost >= valuePerCast).
	SmmDietPrice pExpensive = new SmmDietPrice(); pExpensive.ok = true; pExpensive.price = 50000.0;
	SmmDietPrice pAltA = new SmmDietPrice(); pAltA.ok = true; pAltA.price = 1000.0;
	SmmDietPrice pAltB = new SmmDietPrice(); pAltB.ok = true; pAltB.price = 1000.0;
	smmDietPriceCache[greedA] = pExpensive;
	smmDietPriceCache[altA] = pAltA;
	smmDietPriceCache[altB] = pAltB;
	testCustomSpares[greedA.name] = 10;
	testCustomSpares[greedB.name] = 10;
	testCustomSpares[altA.name] = altA == altB ? 4 : 2;
	testCustomSpares[altB.name] = altA == altB ? 4 : 2;
	boolean [string] noExcl;
	SmmDietSynthPair oppPick = smmDietFindOwnedSynthesisPair($effect[Synthesis: Greed], noExcl, 10, 27000.0, "spareCustom");
	check(oppPick.ok && ((oppPick.a == altA && oppPick.b == altB) || (oppPick.a == altB && oppPick.b == altA)),
		"owned synthesis fallback preserves opportunity price and chooses cheaper alt pair over 50k candy");
	testCustomSpares[altA.name] = 0;
	testCustomSpares[altB.name] = 0;
	SmmDietSynthPair oppReject = smmDietFindOwnedSynthesisPair($effect[Synthesis: Greed], noExcl, 10, 27000.0, "spareCustom");
	check(!oppReject.ok, "owned synthesis fallback refuses to burn 50k candy for a 27k Synthesis: Greed cast");

	// Regression: owned-only fallback live-refreshes selected tradeable candies before accepting
	// their opportunity cost so a stale 500-Meat historical candy whose live price is 50k is not burned.
	SmmDietPrice pStaleA = new SmmDietPrice(); pStaleA.ok = true; pStaleA.price = 500.0;
	SmmDietPrice pStaleB = new SmmDietPrice(); pStaleB.ok = true; pStaleB.price = 500.0;
	smmDietPriceCache[greedA] = pStaleA;
	smmDietPriceCache[greedB] = pStaleB;
	smmDietPriceCache[altA] = pAltA;
	smmDietPriceCache[altB] = pAltB;
	testCustomSpares[greedA.name] = greedA == greedB ? 10 : 5;
	testCustomSpares[greedB.name] = greedA == greedB ? 10 : 5;
	testCustomSpares[altA.name] = altA == altB ? 10 : 5;
	testCustomSpares[altB.name] = altA == altB ? 10 : 5;
	clear(testLiveOwnedPrices);
	testLiveOwnedPrices[greedA] = 50000.0;
	testLiveOwnedPrices[greedB] = 500.0;
	testLiveOwnedPrices[altA] = 1000.0;
	testLiveOwnedPrices[altB] = 1000.0;
	SmmDietSynthPair liveVerified = smmDietFindOwnedSynthesisPair($effect[Synthesis: Greed], noExcl, 5, 27000.0, "spareCustom", "liveOwnedCustom");
	check(liveVerified.ok && ((liveVerified.a == altA && liveVerified.b == altB) || (liveVerified.a == altB && liveVerified.b == altA)),
		"owned-only fallback live-refreshes stale 500-Meat tradeable candy (50k live) and switches to verified 2k pair");
	testLiveOwnedPrices[altA] = 50000.0;
	DietItem [int] staleRestrict;
	DietItem staleSynth = smmDietNewItem(kSmmDietSynthGreedName);
	staleSynth.type = "spleen";
	staleSynth.effectValue = 27000;
	staleSynth.effectvalue = 27000;
	smmDietApplySynthPair(staleSynth, abundant, 5);
	staleRestrict[0] = staleSynth;
	smmDietRestrictToOwned(staleRestrict, "spareCustom", "liveOwnedCustom");
	check(count(staleRestrict) == 0,
		"owned-only fallback drops Synthesis: Greed when all owned tradeable pairs exceed effectValue after live refresh");
	clear(testLiveOwnedPrices);

	// Unpriced tradeable complex candy must return 0.0 opportunity price and be skipped
	// rather than falling back to autosell value and getting burned in Sweet Synthesis.
	item tradeableUnpriced = $item[none];
	item untradeableComplex = $item[none];
	foreach it in $items[] {
		if (it.candy_type != "complex") continue;
		if (tradeableUnpriced == $item[none] && is_tradeable(it) && npc_price(it) <= 0 && historical_price(it) <= 0) tradeableUnpriced = it;
		if (untradeableComplex == $item[none] && !is_tradeable(it)) untradeableComplex = it;
	}
	if (tradeableUnpriced == $item[none] && is_tradeable(greedA) && npc_price(greedA) <= 0) tradeableUnpriced = greedA;
	check(tradeableUnpriced != $item[none], "found a tradeable complex candy for unpriced opportunity-cost check");
	SmmDietPrice unpricedCache = new SmmDietPrice();
	unpricedCache.ok = false;
	smmDietPriceCache[tradeableUnpriced] = unpricedCache;
	near(smmDietOwnedCandyOpportunityPrice(tradeableUnpriced), 0.0,
		"unpriced tradeable complex candy returns 0.0 instead of autosell fallback");
	// Also test when smmDietPriceOf returned owned=true (liquid/autosell fallback) for a tradeable candy
	SmmDietPrice ownedFallbackCache = new SmmDietPrice();
	ownedFallbackCache.ok = true;
	ownedFallbackCache.owned = true;
	ownedFallbackCache.price = 5.0;
	smmDietPriceCache[tradeableUnpriced] = ownedFallbackCache;
	near(smmDietOwnedCandyOpportunityPrice(tradeableUnpriced), 0.0,
		"tradeable complex candy with owned-only autosell fallback returns 0.0 and is skipped");
	// Confirm smmDietFindOwnedSynthesisPair skips it even if it has abundant spares
	clear(testCustomSpares);
	testCustomSpares[tradeableUnpriced.name] = 20;
	SmmDietSynthPair skipUnpriced = smmDietFindOwnedSynthesisPair($effect[Synthesis: Greed], noExcl, 10, 27000.0, "spareCustom");
	check(!skipUnpriced.ok, "owned synthesis fallback skips unpriced tradeable complex candy even with 20 spares");
	if (untradeableComplex != $item[none]) {
		check(smmDietOwnedCandyOpportunityPrice(untradeableComplex) >= 1.0,
			"untradeable complex candy still uses positive liquid/autosell opportunity price");
	}

	// Budget fallback and live price refresh retain owned spare copies of typeless turngen items (extra time, clock)
	testCustomSpares["extra time"] = 2;
	DietItem [int] turngenRestrict;
	turngenRestrict[0] = toy("extra time", 0, "", 0, 0, 0, 6000);
	check(smmDietUsesOwnedSpares(turngenRestrict[0]) && smmDietUsesOwnedSpares(toy("clock", 0, "", 0, 0, 0, 4000))
		&& !smmDietUsesOwnedSpares(toy("whet stone", 0, "", 0, 0, 0, 2000)),
		"extra time and clock count owned spares in both live refresh and zero-budget restriction, while helpers stay bought");
	smmDietRestrictToOwned(turngenRestrict, "spareCustom");
	check(count(turngenRestrict) == 1 && turngenRestrict[0].owned && turngenRestrict[0].limit == 2,
		"zero-budget restrict retains already-owned extra time spares (limit 2) instead of dropping typeless turngen");
	clear(testCustomSpares);
	clear(smmDietPriceCache);

	// Mixed ownership purchase cost: synthOwnedA=true charges only buyable synthB (and vice versa)
	DietItem [int] mixedSynth;
	DietItem ms = smmDietNewItem(kSmmDietSynthGreedName);
	ms.type = "spleen";
	ms.synthA = "peppermint sprout";
	ms.synthB = "Crimbo candied pecan";
	ms.synthPriceA = 600;
	ms.synthPriceB = 900;
	ms.synthOwnedA = true;
	ms.synthOwnedB = false;
	ms.price = 1500;
	mixedSynth[0] = ms;
	int [string] threeGreed = {kSmmDietSynthGreedName: 3};
	near(smmDietPlanPurchaseCost(threeGreed, mixedSynth, "spareNone"), 2700.0,
		"mixed owned-A / buyable-B synthesis charges only buyable synthB (3 * 900)");
	ms.synthOwnedA = false;
	ms.synthOwnedB = true;
	mixedSynth[0] = ms;
	near(smmDietPlanPurchaseCost(threeGreed, mixedSynth, "spareNone"), 1800.0,
		"mixed buyable-A / owned-B synthesis charges only buyable synthA (3 * 600)");

	// End-to-end diet optimization with Synthesis: Greed vs spleen turngen
	clear(dietConsumables);
	DietItem synth = smmDietNewItem(kSmmDietSynthGreedName);
	synth.type = "spleen";
	synth.hasSize = true;
	synth.size = dtoSize(0, 0, 1);
	synth.effectName = kSmmDietSynthGreedName;
	synth.effectTurns = 30;
	synth.effectValue = 27000;
	synth.effectvalue = 27000;
	synth.price = 1500;
	synth.synthA = "peppermint sprout";
	synth.synthB = "Crimbo candied pecan";
	synth.synthPriceA = 600;
	synth.synthPriceB = 900;
	synth.limit = 10;
	smmDietAdd(synth);
	smmDietAdd(toy("spleen thing", 5, "spleen", 0, 0, 3, 4000));
	dietSemirareValue = 30000;

	DietSettings sSynth = toySettings(4500);
	sSynth.organs = dtoSize(0, 0, 15);
	sSynth.base = dtoSize(0, 0, 13); // 2 extra spleen from gear in phase 3
	sSynth.overdrinkCandidates = false;
	DietPlan pSynth = smmDietPlanDay(sSynth, false);
	int [string] uSynth = smmDietPlanUnits(pSynth);
	check(uSynth[kSmmDietSynthGreedName] == 10, "optimizer selects all 10 Synthesis: Greed casts over lower-ROI spleen turngen: " + uSynth[kSmmDietSynthGreedName]);
	boolean synthAllPhase1 = false;
	foreach i, r in pSynth.rows {
		if (r.name == kSmmDietSynthGreedName) {
			synthAllPhase1 = pSynth.parts[i, 1] == 10 && pSynth.parts[i, 3] == 0;
		}
	}
	check(synthAllPhase1, "Synthesis: Greed stays in phase 1 even when phase 3 gear adds spleen capacity");

	// Full-capacity overflow regression: 15 Synthesis: Greed casts with 13 base / 15 gear spleen
	// must put exactly 13 in phase 1 and move the 2 gear-dependent casts to phase 3.
	dietConsumables[0].limit = 15;
	DietPlan pSynthFull = smmDietPlanDay(sSynth, false);
	int synthP1 = 0;
	int synthP3 = 0;
	foreach i, r in pSynthFull.rows {
		if (r.name == kSmmDietSynthGreedName) {
			synthP1 += pSynthFull.parts[i, 1];
			synthP3 += pSynthFull.parts[i, 3];
		}
	}
	check(synthP1 == 13 && synthP3 == 2,
		"full-capacity Synthesis: Greed fills base spleen (13) in phase 1 and moves overflow (2) to phase 3: " + synthP1 + "/" + synthP3);
	dietConsumables[0].limit = 10;
	near(smmDietPlannedPrice("peppermint sprout"), 600.0, "smmDietPlannedPrice resolves synthA candy price");
	near(smmDietPlannedPrice("Crimbo candied pecan"), 900.0, "smmDietPlannedPrice resolves synthB candy price");

	// Regression: candy appearing earlier in dietConsumables (as a food/chocolate) with a stale price
	// gets synced when Synthesis: Greed refreshes so smmDietPlannedPrice never returns a stale ceiling,
	// and syncing a >2% increase onto a buyable synth leg signals the price-jump repick.
	clear(dietConsumables);
	smmDietAdd(toy("Crimbo candied pecan", 1, "food", 1, 0, 0, 100)); // earlier index, stale price 100
	smmDietAdd(synth); // later index, synthB = "Crimbo candied pecan" @ 900
	boolean smallSync = smmDietSyncCandyPrice("Crimbo candied pecan", 900.0);
	check(!smallSync, "smmDietSyncCandyPrice does not flag a jump when synth leg price is unchanged (900 -> 900)");
	near(smmDietPlannedPrice("Crimbo candied pecan"), 900.0,
		"smmDietSyncCandyPrice updates earlier direct candy entry so smmDietPlannedPrice returns refreshed price (900, not stale 100)");
	near(dietConsumables[0].price, 900.0, "earlier direct consumable entry holds synced live price");
	boolean bigSync = smmDietSyncCandyPrice("Crimbo candied pecan", 15000.0);
	check(bigSync && dietConsumables[1].synthPriceB == 15000.0,
		"smmDietSyncCandyPrice returns true when a shared direct candy refresh jumps a buyable synth leg >2%");
	synth.synthPriceB = 900.0;
	synth.price = 1500.0;
	clear(dietConsumables);
	smmDietAdd(synth);
	smmDietAdd(toy("spleen thing", 5, "spleen", 0, 0, 3, 4000));

	// Unpriced tradeable chocolates/turngen must never be admitted as owned=true at autosell;
	// untradeable chocolates (LOV Extraterrestrial Chocolate) still enter as owned-only.
	check(smmDietAllowOwnedHelper($item[LOV Extraterrestrial Chocolate], true)
		&& !smmDietAllowOwnedHelper($item[extra time], true)
		&& !smmDietAllowOwnedHelper($item[clock], true)
		&& !smmDietAllowOwnedHelper($item[fancy chocolate], true)
		&& smmDietAllowOwnedHelper($item[extra time], false),
		"smmDietAllowOwnedHelper admits untradeable owned chocolates while rejecting unpriced tradeable chocolates/turngen");

	// Regression: live refresh flipping a previously buyable synthesis candy to owned-only
	// rejects unpriced tradeable candies (never burns at autosell), while untradeable candies
	// clamp cap to spares (or drop when spares are insufficient), and enforces Pricegun cap.
	SmmDietSynthCandyUpdate flipTradeable = smmDietEvalSynthCandyRefresh(false, true, true, 50.0, true, 0, 0.0, 3, false);
	check(flipTradeable.drop && !flipTradeable.flippedOwned,
		"out-of-stock tradeable synth candy falling back to liveOwned autosell drops for repick");
	SmmDietSynthCandyUpdate flipDiff = smmDietEvalSynthCandyRefresh(false, true, true, 50.0, false, 0, 0.0, 3, false);
	check(!flipDiff.drop && flipDiff.flippedOwned && flipDiff.cap == 3,
		"untradeable synth candy flipping to live owned-only caps casts to spares (3)");
	SmmDietSynthCandyUpdate flipSame = smmDietEvalSynthCandyRefresh(false, true, true, 50.0, false, 0, 0.0, 5, true);
	check(!flipSame.drop && flipSame.flippedOwned && flipSame.cap == 2,
		"same-candy untradeable pair flipping to live owned-only caps casts to floor(5/2) = 2");
	SmmDietSynthCandyUpdate flipDry = smmDietEvalSynthCandyRefresh(false, true, true, 50.0, false, 0, 0.0, 1, true);
	check(flipDry.drop, "same-candy untradeable pair flipping to owned-only with only 1 spare drops");
	SmmDietSynthCandyUpdate capDrop = smmDietEvalSynthCandyRefresh(false, true, false, 1500.0, true, 0, 1000.0, 0, false);
	check(capDrop.drop, "buyable synth candy above Pricegun +10% with 0 spares drops");
	SmmDietSynthCandyUpdate capOwned = smmDietEvalSynthCandyRefresh(false, true, false, 1500.0, true, 0, 1000.0, 4, false);
	check(!capOwned.drop && capOwned.flippedOwned && capOwned.cap == 4 && capOwned.price == 1000.0,
		"buyable synth candy above Pricegun +10% with 4 spares flips to owned-only at floor(avg)");
	SmmDietSynthCandyUpdate capBuy = smmDietEvalSynthCandyRefresh(false, true, false, 1050.0, true, 0, 1000.0, 0, false);
	check(!capBuy.drop && !capBuy.flippedOwned, "buyable synth candy within Pricegun +10% stays buyable");

	// Regression: smmDietApplySynthPair resets all pair fields when switching to a fallback pair
	DietItem repickItem = smmDietNewItem(kSmmDietSynthGreedName);
	repickItem.owned = true;
	repickItem.synthOwnedA = true;
	repickItem.synthOwnedB = true;
	SmmDietSynthPair fallbackPair = new SmmDietSynthPair();
	fallbackPair.ok = true; fallbackPair.a = altA; fallbackPair.b = altB;
	fallbackPair.priceA = 1000.0; fallbackPair.priceB = 1200.0;
	fallbackPair.owned = false; fallbackPair.ownedA = false; fallbackPair.ownedB = false; fallbackPair.limit = 0;
	smmDietApplySynthPair(repickItem, fallbackPair, 12);
	check(repickItem.synthA == altA.name && repickItem.synthB == altB.name && !repickItem.owned
		&& !repickItem.synthOwnedA && !repickItem.synthOwnedB && repickItem.limit == 12 && repickItem.price == 2200.0,
		"smmDietApplySynthPair cleanly replaces rejected synthesis pair and resets ownership/limits");

	// Regression: shared complex candy consumed both directly and in Synthesis: Greed must not double-subtract spares
	DietItem [int] sharedList;
	sharedList[0] = toy("Crimbo candied pecan", 1, "food", 1, 0, 0, 900);
	sharedList[1] = synth;
	int [string] sharedUnits = {"Crimbo candied pecan": 2, kSmmDietSynthGreedName: 3};
	near(smmDietPlanPurchaseCost(sharedUnits, sharedList, "spareThreeSynth"), 1800.0,
		"candy consumed both directly (2) and in Synthesis: Greed (3) shares its 3 spares once -> buys 2 remaining (1800)");

	// Regression: owned-only synthesis candy shared with direct consumption cannot allocate
	// the same 3 spares twice (mixed-ownership, identical-candy, and end-to-end smmDietFitPlan).
	DietItem [int] ownedSharedList;
	DietItem directPecan = toy("Crimbo candied pecan", 8, "food", 1, 0, 0, 900);
	directPecan.owned = true;
	directPecan.limit = 2;
	DietItem ownedSynthB = smmDietNewItem(kSmmDietSynthGreedName);
	ownedSynthB.type = "spleen";
	ownedSynthB.hasSize = true;
	ownedSynthB.size = dtoSize(0, 0, 1);
	ownedSynthB.effectName = kSmmDietSynthGreedName;
	ownedSynthB.effectTurns = 30;
	ownedSynthB.effectValue = 27000;
	ownedSynthB.effectvalue = 27000;
	ownedSynthB.price = 1500;
	ownedSynthB.synthA = "peppermint sprout";
	ownedSynthB.synthB = "Crimbo candied pecan";
	ownedSynthB.synthPriceA = 600;
	ownedSynthB.synthPriceB = 900;
	ownedSynthB.synthOwnedA = false;
	ownedSynthB.synthOwnedB = true;
	ownedSynthB.limit = 3;
	ownedSharedList[0] = directPecan;
	ownedSharedList[1] = ownedSynthB;
	// First verify repicking an uncontended alternative pair when one exists (preserves all 3 casts)
	clear(smmDietPriceCache);
	SmmDietPrice pRepickA = new SmmDietPrice(); pRepickA.ok = true; pRepickA.price = 700.0;
	SmmDietPrice pRepickB = new SmmDietPrice(); pRepickB.ok = true; pRepickB.price = 800.0;
	smmDietPriceCache[altA] = pRepickA;
	smmDietPriceCache[altB] = pRepickB;
	clear(testCustomSpares);
	testCustomSpares["Crimbo candied pecan"] = 3;
	testCustomSpares["peppermint sprout"] = 3;
	testCustomSpares[altA.name] = altA == altB ? 6 : 3;
	testCustomSpares[altB.name] = altA == altB ? 6 : 3;
	boolean [string] prevSynthExcl;
	foreach exK, exV in smmDietSynthExcluded prevSynthExcl[exK] = exV;
	int prevRepicks = smmDietSynthRepicks;
	clear(smmDietSynthExcluded);
	smmDietSynthRepicks = 0;
	DietItem [int] repickSharedList;
	repickSharedList[0] = directPecan;
	DietItem repickSynth = smmDietNewItem(kSmmDietSynthGreedName);
	repickSynth.type = "spleen";
	repickSynth.hasSize = true;
	repickSynth.size = dtoSize(0, 0, 1);
	repickSynth.effectName = kSmmDietSynthGreedName;
	repickSynth.effectTurns = 30;
	repickSynth.effectValue = 27000;
	repickSynth.effectvalue = 27000;
	repickSynth.price = 1500;
	repickSynth.synthA = "peppermint sprout";
	repickSynth.synthB = "Crimbo candied pecan";
	repickSynth.synthPriceA = 600;
	repickSynth.synthPriceB = 900;
	repickSynth.synthOwnedA = false;
	repickSynth.synthOwnedB = true;
	repickSynth.limit = 3;
	repickSharedList[1] = repickSynth;
	check(smmDietResolveSharedOwnedShortage(sharedUnits, repickSharedList, "spareCustom", true, "", true)
		&& count(repickSharedList) == 2 && repickSharedList[1].limit == 3
		&& ((repickSharedList[1].synthA == altA.name && repickSharedList[1].synthB == altB.name)
			|| (repickSharedList[1].synthA == altB.name && repickSharedList[1].synthB == altA.name)),
		"shared candy shortage repicks an uncontended alternative pair to preserve all 3 casts");
	// When no alternative exists (allowRepick=false or no uncontended candidates), tightens limit to 1
	clear(testCustomSpares);
	clear(smmDietPriceCache);
	clear(smmDietSynthExcluded);
	foreach exK, exV in prevSynthExcl smmDietSynthExcluded[exK] = exV;
	smmDietSynthRepicks = prevRepicks;
	check(smmDietResolveSharedOwnedShortage(sharedUnits, ownedSharedList, "spareThreeSynth", true, "", true)
		&& count(ownedSharedList) == 2 && ownedSharedList[1].limit == 1,
		"mixed-ownership shared candy shortage (2 direct + 3 owned synth > 3 spares) tightens synth limit to 1 when no uncontended pair exists");

	// Regression: Sweet Synthesis inventory/reserve readiness with freshly bought candies,
	// closet/storage spares, and Museum-reserved copies (no snapshot zero-spare false rejection).
	check(smmDietSynthUnreserved(1, 0) == 1 && smmDietSynthCandyReady(1, smmDietSynthUnreserved(1, 0), 1),
		"freshly bought candy (0 planned spares -> 1 available, 0 reserve) is ready");
	check(smmDietSynthUnreserved(2, 1) == 1 && smmDietSynthCandyReady(1, smmDietSynthUnreserved(2, 1), 1),
		"1 bought candy in inventory + 1 Museum reserve in closet/storage (2 available, 1 reserve) is ready");
	check(smmDietSynthCandyReady(2, smmDietSynthUnreserved(2, 0), 2), "same-candy pair with 2 in inventory and 0 reserve is ready");
	check(!smmDietSynthCandyReady(0, smmDietSynthUnreserved(2, 0), 1), "spares sitting only in closet/storage (0 in inventory) are not ready until pulled");
	check(!smmDietSynthCandyReady(1, smmDietSynthUnreserved(1, 1), 1), "1 Museum-reserved copy in inventory with 0 unreserved copies is refused");
	check(smmDietSynthPullAmount(0, 2, 1) == 1 && smmDietSynthPullAmount(1, 2, 2) == 1,
		"pull helper computes exact shortfall when unreserved copies cover need");
	check(smmDietSynthPullAmount(1, 1, 1) == 0 && smmDietSynthPullAmount(0, 0, 1) == 0,
		"pull helper pulls 0 when inventory is already ready or unreserved copies are insufficient");

	// Regression: Museum spare snapshot decrements after confirmed synthesis/consumption so
	// Cast 2 cannot treat Cast 1's already-consumed spare as still spare and erode Museum reserves.
	check(smmDietSpareAfterUse(1, 1) == 0 && smmDietSpareAfterUse(1, 2) == 0 && smmDietSpareAfterUse(3, 1) == 2,
		"smmDietSpareAfterUse decrements spares cleanly without going negative");
	boolean prevMuseumKnown = smmDietMuseumKnown;
	SmmDietSpare [item] prevMuseumSpare;
	foreach k, v in smmDietMuseumSpare prevMuseumSpare[k] = v;
	smmDietMuseumKnown = true;
	SmmDietSpare oneSpare = new SmmDietSpare();
	oneSpare.spare = 1;
	oneSpare.liquid = 50;
	smmDietMuseumSpare[greedA] = oneSpare;
	// Cast 1: 11 owned (10 Museum-reserved + 1 spare) consumes 1 spare -> snapshot drops 1 -> 0
	smmDietConsumeSpareSnapshot(greedA, min(1, smmDietMuseumSpare[greedA].spare));
	check(smmDietMuseumSpare[greedA].spare == 0,
		"confirmed Cast 1 decrements planning-time spare snapshot from 1 to 0");
	// Cast 2: 10 owned remain, 0 spare left -> all 10 are reserved (0 unreserved until freshly bought)
	int cast2Reserved = 10 - min(10, smmDietMuseumSpare[greedA].spare);
	check(cast2Reserved == 10 && smmDietSynthUnreserved(10, cast2Reserved) == 0
		&& !smmDietSynthCandyReady(10, smmDietSynthUnreserved(10, cast2Reserved), 1)
		&& smmDietSynthCandyReady(11, smmDietSynthUnreserved(11, cast2Reserved), 1),
		"Cast 2 preserves all 10 Museum-reserved copies and requires a fresh purchase before casting");
	// Regression: unconsumed purchase is measured by total owned copies (inv+closet+storage)
	// so closet/storage pulls yield 0 newly acquired copies while real purchases credit spares
	// centrally inside smmDietAcquire(), and confirmed casts decrement spares by need directly.
	check(smmDietNewlyAcquiredCopies(11, 11) == 0 && smmDietNewlyAcquiredCopies(11, 12) == 1 && smmDietNewlyAcquiredCopies(11, 10) == 0,
		"smmDietNewlyAcquiredCopies treats closet/storage pulls (unchanged total owned) as 0 and real buys (+1 total) as 1");
	remove smmDietMuseumSpare[greedA];
	smmDietCreditSpareSnapshot(greedA, 1);
	check((smmDietMuseumSpare contains greedA) && smmDietMuseumSpare[greedA].spare == 1,
		"smmDietCreditSpareSnapshot credits a freshly purchased candy even when initial spare snapshot was empty");
	smmDietConsumeSpareSnapshot(greedA, 1);
	check(smmDietMuseumSpare[greedA].spare == 0,
		"consuming the credited spare returns the spare snapshot to 0");
	smmDietMuseumKnown = prevMuseumKnown;
	clear(smmDietMuseumSpare);
	foreach k, v in prevMuseumSpare smmDietMuseumSpare[k] = v;
	string dietCode = dietStripLineComments(file_to_buffer("scripts/smmDiet.ash").to_string());
	string acquireBody = dietExtractFunctionBody(dietCode, "boolean smmDietAcquire(string name, int n, float plannedOverride)");
	string consumeBody = dietExtractFunctionBody(dietCode, "string smmDietConsumeUnit(SmmDietStep step, string [int] log)");
	check(contains_text(acquireBody, "smmDietTotalOwnedCopies(it)")
		&& contains_text(acquireBody, "smmDietCreditSpareSnapshot(it, gained)"),
		"smmDietAcquire credits newly acquired copies from total owned delta (inv+closet+storage)");
	check(contains_text(consumeBody, "smmDietConsumeSpareSnapshot(ca, needA)")
		&& contains_text(consumeBody, "smmDietConsumeSpareSnapshot(cb, needB)"),
		"smmDietConsumeUnit decrements spare snapshot by needA/needB on confirmed synthesis cast");

	// Regression: when both synthesis legs flip owned in one refresh pass, only the
	// scarce bottleneck leg (< wantCasts) is excluded, never an abundant leg.
	boolean [string] scarceB = smmDietScarceFlippedCandies("abundant candy", true, 20, "scarce candy", true, 1, 15);
	check(!(scarceB contains "abundant candy") && (scarceB contains "scarce candy"),
		"dual owned-flip excludes only the scarce bottleneck leg (cap 1 < 15), not the abundant leg (cap 20)");
	boolean [string] scarceBoth = smmDietScarceFlippedCandies("candy A", true, 2, "candy B", true, 3, 15);
	check((scarceBoth contains "candy A") && (scarceBoth contains "candy B"),
		"when both flipped legs are below wantCasts, both scarce legs are excluded");
	boolean [string] scarceNone = smmDietScarceFlippedCandies("candy A", true, 15, "candy B", true, 15, 15);
	check(count(scarceNone) == 0, "when both flipped legs cover wantCasts, neither is excluded");

	// Regression: owned synthesis pair comparison prefers higher capped net value (and cheaper tie)
	check(smmDietOwnedPairBetter(15, 2000.0, 15, 500.0, 15, 27000.0),
		"when both owned pairs satisfy wantCasts, cheaper opportunity-cost pair wins");
	check(!smmDietOwnedPairBetter(15, 500.0, 20, 2000.0, 15, 27000.0),
		"extra raw spares above wantCasts (20 vs 15) do not justify switching to a pricier pair");
	check(smmDietOwnedPairBetter(1, 500.0, 15, 2000.0, 15, 27000.0),
		"abundant pair (15 casts) beats scarce 1-cast pair on total net value");

	// Regression: stale historical price jumping to a high live price (even within Pricegun cap)
	// repicks a cheaper alternative pair instead of overpaying or dropping Synthesis: Greed.
	clear(smmDietPriceCache);
	SmmDietPrice pJumpA = new SmmDietPrice(); pJumpA.ok = true; pJumpA.price = 19500.0;
	SmmDietPrice pJumpB = new SmmDietPrice(); pJumpB.ok = true; pJumpB.price = 500.0;
	SmmDietPrice pCheapAltA = new SmmDietPrice(); pCheapAltA.ok = true; pCheapAltA.price = 800.0;
	SmmDietPrice pCheapAltB = new SmmDietPrice(); pCheapAltB.ok = true; pCheapAltB.price = 900.0;
	smmDietPriceCache[greedA] = pJumpA;
	smmDietPriceCache[greedB] = pJumpB;
	smmDietPriceCache[altA] = pCheapAltA;
	smmDietPriceCache[altB] = pCheapAltB;
	boolean [string] onlyFourExcl;
	foreach it in $items[] {
		if (it.candy_type == "complex" && it != greedA && it != greedB && it != altA && it != altB) onlyFourExcl[it.name] = true;
	}
	SmmDietSynthPair jumpRepick = smmDietBetterLiveSynthPair(greedA, greedB, 15, 20000.0, 15, 27000.0, onlyFourExcl);
	check(jumpRepick.ok && ((jumpRepick.a == altA && jumpRepick.b == altB) || (jumpRepick.a == altB && jumpRepick.b == altA)),
		"stale candy jumping to 20k live price repicks cheaper 1,700-Meat alternative pair");
	pJumpA.price = 29500.0;
	smmDietPriceCache[greedA] = pJumpA;
	SmmDietSynthPair overValRepick = smmDietBetterLiveSynthPair(greedA, greedB, 15, 30000.0, 15, 27000.0, onlyFourExcl);
	check(overValRepick.ok && ((overValRepick.a == altA && overValRepick.b == altB) || (overValRepick.a == altB && overValRepick.b == altA)),
		"stale candy jumping above effectValue (30k >= 27k) repicks profitable 1,700-Meat alternative pair");
	pCheapAltA.price = 25000.0;
	smmDietPriceCache[altA] = pCheapAltA;
	SmmDietSynthPair noBetterAlt = smmDietBetterLiveSynthPair(greedA, greedB, 15, 20000.0, 15, 27000.0, onlyFourExcl);
	check(!noBetterAlt.ok, "when no cheaper pair exists after live price increase, keeps current pair without churning");
	clear(smmDietPriceCache);

	// Same check via smmDietFitPlan end-to-end: when no alternative pair exists, replans strictly within the 3 shared spares
	clear(dietConsumables);
	smmDietAdd(directPecan);
	DietItem ownedSynthFit = smmDietNewItem(kSmmDietSynthGreedName);
	ownedSynthFit.type = "spleen";
	ownedSynthFit.hasSize = true;
	ownedSynthFit.size = dtoSize(0, 0, 1);
	ownedSynthFit.effectName = kSmmDietSynthGreedName;
	ownedSynthFit.effectTurns = 30;
	ownedSynthFit.effectValue = 27000;
	ownedSynthFit.effectvalue = 27000;
	ownedSynthFit.price = 1500;
	ownedSynthFit.synthA = "peppermint sprout";
	ownedSynthFit.synthB = "Crimbo candied pecan";
	ownedSynthFit.synthPriceA = 600;
	ownedSynthFit.synthPriceB = 900;
	ownedSynthFit.synthOwnedA = false;
	ownedSynthFit.synthOwnedB = true;
	ownedSynthFit.limit = 3;
	smmDietAdd(ownedSynthFit);
	DietSettings sShared = toySettings(4500);
	sShared.organs = dtoSize(2, 0, 3);
	sShared.base = dtoSize(2, 0, 3);
	sShared.overdrinkCandidates = false;
	clear(smmDietSynthExcluded);
	foreach it in $items[] if (it.candy_type == "complex") smmDietSynthExcluded[it.name] = true;
	SmmDietFit fitShared = smmDietFitPlan(smmDietPlanDay(sShared, false), sShared, false, kSmmDietHuge, "", "spareThreeSynth");
	clear(smmDietSynthExcluded);
	int [string] uSharedFit = smmDietPlanUnits(fitShared.plan);
	check(uSharedFit["Crimbo candied pecan"] + uSharedFit[kSmmDietSynthGreedName] <= 3
		&& uSharedFit["Crimbo candied pecan"] == 2 && uSharedFit[kSmmDietSynthGreedName] == 1,
		"smmDietFitPlan resolves shared owned-only candy shortage to feasible 2 direct + 1 synth <= 3 spares");

	// Identical-candy pair (2 per cast) with 3 spares and 2 direct -> (3-2)/2 = 0 casts -> drops synth
	DietItem [int] ownedSameList;
	DietItem directSprout = toy("peppermint sprout", 8, "food", 1, 0, 0, 600);
	directSprout.owned = true;
	directSprout.limit = 2;
	DietItem ownedSameSynth = smmDietNewItem(kSmmDietSynthGreedName);
	ownedSameSynth.type = "spleen";
	ownedSameSynth.synthA = "peppermint sprout";
	ownedSameSynth.synthB = "peppermint sprout";
	ownedSameSynth.synthPriceA = 600;
	ownedSameSynth.synthPriceB = 600;
	ownedSameSynth.owned = true;
	ownedSameSynth.synthOwnedA = true;
	ownedSameSynth.synthOwnedB = true;
	ownedSameSynth.limit = 2;
	ownedSameList[0] = directSprout;
	ownedSameList[1] = ownedSameSynth;
	int [string] sameShortageUnits = {"peppermint sprout": 2, kSmmDietSynthGreedName: 2};
	check(smmDietResolveSharedOwnedShortage(sameShortageUnits, ownedSameList, "spareThreeSynth")
		&& count(ownedSameList) == 1,
		"identical-candy owned-only shortage (2 direct + 2x2 synth > 3 spares -> 0 remaining pairs) removes infeasible synth");

	// Restore dietConsumables for following assertions
	clear(dietConsumables);
	smmDietAdd(synth);
	smmDietAdd(toy("spleen thing", 5, "spleen", 0, 0, 3, 4000));
	// Purchase cost subtracts owned spare copies of both candies
	int [string] tenGreed = {kSmmDietSynthGreedName: 10};
	near(smmDietPlanPurchaseCost(tenGreed, dietConsumables, "spareNone"), 15000.0, "Synthesis: Greed purchase cost with 0 spares is 10 * (600 + 900)");
	near(smmDietPlanPurchaseCost(tenGreed, dietConsumables, "spareThreeSynth"), 10500.0, "Synthesis: Greed purchase cost subtracts 3 spare pairs -> 7 * 1500");
	// Identical candy pair (a == b) requires 2 candies per cast
	DietItem [int] sameSynthList;
	DietItem sameSynth = smmDietNewItem(kSmmDietSynthGreedName);
	sameSynth.type = "spleen";
	sameSynth.synthA = "peppermint sprout";
	sameSynth.synthB = "peppermint sprout";
	sameSynth.synthPriceA = 500;
	sameSynth.synthPriceB = 500;
	sameSynth.price = 1000;
	sameSynth.limit = 10;
	sameSynthList[0] = sameSynth;
	int [string] fourGreed = {kSmmDietSynthGreedName: 4};
	near(smmDietPlanPurchaseCost(fourGreed, sameSynthList, "spareFiveSameSynth"), 1500.0, "same-candy pair with 5 spares buys 3 remaining candies (8 - 5 = 3 * 500)");
	smmDietRestrictToOwned(sameSynthList, "spareFiveSameSynth");
	check(count(sameSynthList) == 1 && sameSynthList[0].limit == 2 && sameSynthList[0].owned, "zero-budget restrict caps same-candy Synthesis: Greed to floor(5/2) = 2 casts");
	DietItem [int] zeroSynthList;
	DietItem zeroSynth = smmDietNewItem(kSmmDietSynthGreedName);
	zeroSynth.type = "spleen";
	zeroSynth.synthA = "peppermint sprout";
	zeroSynth.synthB = "peppermint sprout";
	zeroSynth.synthPriceA = 500;
	zeroSynth.synthPriceB = 500;
	zeroSynth.price = 1000;
	zeroSynth.limit = 10;
	zeroSynthList[0] = zeroSynth;
	smmDietRestrictToOwned(zeroSynthList, "spareNone");
	check(count(zeroSynthList) == 0, "zero-budget restrict removes Synthesis: Greed when no spare candy pairs exist");

	// --- Diminishing-return turngen: extra time, clock, LOV Extraterrestrial Chocolate ---
	clear(dietConsumables);
	DietSettings sTurn = toySettings(5000);
	sTurn.organs = dtoSize(0, 0, 0);
	sTurn.base = dtoSize(0, 0, 0);
	sTurn.overdrinkCandidates = false;
	sTurn.extraTimeUsed = 0;
	sTurn.clocksUsed = 0;
	sTurn.chocLove = 0;
	smmDietAdd(toy("extra time", 0, "", 0, 0, 0, 6000)); // 5*5000=25k (yes), 3*5000=15k (yes), 1*5000=5k (no)
	smmDietAdd(toy("clock", 0, "", 0, 0, 0, 4000));      // 3*5000=15k (yes), 2*5000=10k (yes)
	DietItem love = toy("LOV Extraterrestrial Chocolate", 0, "", 0, 0, 0, 5);
	love.owned = true;
	love.limit = 2; // only 2 spare copies owned -> caps 3/2/1 tiers to 2 uses (5 turns)
	smmDietAdd(love);
	DietResult rTurn = smmDietOptimize(sTurn);
	int [string] uTurn;
	float turnSum = 0;
	foreach i, row in rTurn.rows { uTurn[row.name] += row.amount; turnSum += row.turns; }
	check(uTurn["extra time"] == 2, "extra time takes only the 2 profitable tiers (5 and 3 adv) at 6,000 Meat: " + uTurn["extra time"]);
	check(uTurn["clock"] == 2, "clock takes both profitable tiers (3 and 2 adv): " + uTurn["clock"]);
	check(uTurn["LOV Extraterrestrial Chocolate"] == 2, "LOV Extraterrestrial Chocolate is bounded by owned spare copies (2): " + uTurn["LOV Extraterrestrial Chocolate"]);
	near(turnSum, 18.0, "extra time (8) + clock (5) + 2x LOV chocolate (5) = 18 turns");
	sTurn.extraTimeUsed = 1;
	sTurn.clocksUsed = 1;
	sTurn.chocLove = 2;
	DietResult rTurnUsed = smmDietOptimize(sTurn);
	int [string] uTurnUsed;
	foreach i, row in rTurnUsed.rows uTurnUsed[row.name] += row.amount;
	check(uTurnUsed["extra time"] == 1 && uTurnUsed["clock"] == 1 && uTurnUsed["LOV Extraterrestrial Chocolate"] == 1,
		"daily counters skip already-used tiers for extra time, clock and LOV chocolate");

	// --- Food helpers: whet stone (+1 adv) and mini kiwi aioli (+1 adv/fullness) ---
	dtoS = toySettings(5000);
	dtoS.classid = 2;
	bounds(ranged("big meal", "food", "", 5, 0), $strings[whet stone, mini kiwi aioli, special seasoning], 19.0, 21.0,
		"5-fullness food with whet stone (+1), mini kiwi aioli (+5), and Special Seasoning (+1)");
	clear(dietConsumables);
	smmDietAdd(toy("big meal", 20, "food", 5, 0, 0, 10000));
	smmDietAdd(toy("tiny snack", 4, "food", 1, 0, 0, 2000));
	smmDietAdd(toy("whet stone", 0, "", 0, 0, 0, 2000));       // < 5,000 -> used on all food
	smmDietAdd(toy("mini kiwi aioli", 0, "", 0, 0, 0, 10000)); // > 1*5,000 (skip on 1-full), < 5*5,000 (use on 5-full)
	DietSettings sHelp = toySettings(5000);
	sHelp.organs = dtoSize(5, 0, 0);
	sHelp.base = dtoSize(5, 0, 0);
	sHelp.overdrinkCandidates = false;
	DietPlan pBig = smmDietPlanDay(sHelp, false);
	int [string] uBig = smmDietPlanUnits(pBig);
	check(uBig["big meal"] == 1 && uBig["whet stone"] == 1 && uBig["mini kiwi aioli"] == 1,
		"5-fullness food equips both whet stone and mini kiwi aioli when profitable: " + unitList(uBig));
	sHelp.organs = dtoSize(1, 0, 0);
	sHelp.base = dtoSize(1, 0, 0);
	DietPlan pTiny = smmDietPlanDay(sHelp, false);
	int [string] uTiny = smmDietPlanUnits(pTiny);
	check(uTiny["tiny snack"] == 1 && uTiny["whet stone"] == 1 && uTiny["mini kiwi aioli"] == 0,
		"1-fullness food uses whet stone (2k < 5k) but skips overpriced mini kiwi aioli (10k > 5k): " + unitList(uTiny));

	// --- Aug. 16th: Roller Coaster Day! (-1 fullness skill extender) ---
	check(smmDietAug16Available(true, false, 4, false, 1), "Aug. 16th available with skill, <5 casts, and planner allowance");
	check(!smmDietAug16Available(true, false, 5, false, 1), "Aug. 16th unavailable at 5 casts on other calendar days");
	check(smmDietAug16Available(true, false, 5, true, 1), "Aug. 16th stays available on August 16 even at 5 casts");
	check(!smmDietAug16Available(true, true, 0, true, 1) && !smmDietAug16Available(false, false, 0, true, 1) && !smmDietAug16Available(true, false, 0, true, 0),
		"Aug. 16th respects already-cast flag, skill ownership, and planner allowance");
	clear(dietConsumables);
	smmDietAdd(toy("small food", 6, "food", 1, 0, 0, 2000));
	DietItem aug16 = smmDietNewItem(kSmmDietAug16Name);
	aug16.type = "extender";
	aug16.hasSize = true;
	aug16.size = dtoSize(-1, 0, 0);
	aug16.limit = 1;
	aug16.price = 1;
	aug16.owned = true;
	smmDietAdd(aug16);
	DietSettings sAug = toySettings(5000);
	sAug.organs = dtoSize(1, 0, 0);
	sAug.base = dtoSize(1, 0, 0);
	sAug.overdrinkCandidates = false;
	DietPlan pAug = smmDietPlanDay(sAug, false);
	int [string] uAug = smmDietPlanUnits(pAug);
	check(uAug["small food"] == 2 && uAug[kSmmDietAug16Name] == 0,
		"Aug. 16th extends stomach by 1 for a second food without appearing as a purchasable item: " + unitList(uAug));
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
