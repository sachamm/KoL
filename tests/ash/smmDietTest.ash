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
boolean testS2SkipPay; int testS2ExtraGain;
string spS2(string r,boolean on){smmDietParseStorePrices(r,on);return "";}
SmmDietStage2Result pS2(DietPlan p,DietSettings s,string e){return smmDietStage2Preflight(p,s,e,false,"spareCustom");}
int stage2SimStoreBuy(item it,int q){testS2BuyCalls[it]+=1;int n=(testS2FillLimit contains it)?min(q,testS2FillLimit[it]):q;if (n<=0) return 0;int g=n+testS2ExtraGain;smmDietStage2TestTotal[it]+=g;smmDietStage2TestInv[it]+=g;smmDietStage2TestAvail[it]+=g;testCustomSpares[it.name]+=g;if (it==testS2InterruptOn){smmDietStage2TestInterrupted=true;testS2InterruptOn=$item[none];} return n;}
void clrS2Store(){clear(smmDietStage2TestProps);clear(testCustomSpares);clear(testS2BuyCalls);}
void s2Set(item it,int t,int iv,int av){smmDietStage2TestTotal[it]=t;smmDietStage2TestInv[it]=iv;smmDietStage2TestAvail[it]=av;}
string vptS2(DietPlan p,DietSettings s,int m){return smmDietVerifyPlanTerminal(p,s,kSmmDietLastPhase,m,true,"spareCustom",m,3,true);}

int stage2SimBuy(int qty, item it, int cap) {
	testS2BuyCalls[it] += 1;
	int unit = testS2UnitPrice contains it ? testS2UnitPrice[it] : cap;
	if (unit <= 0 || unit > cap) return 0;
	int canBuy = (testS2FillLimit contains it) ? min(qty, testS2FillLimit[it]) : qty;
	if (canBuy <= 0) return 0;
	int affordable = smmDietStage2TestMeat / unit;
	int filled = min(canBuy, affordable);
	if (filled <= 0) return 0;
	if (!testS2SkipPay) smmDietStage2TestMeat -= filled * unit;
	int gain = filled + testS2ExtraGain;
	smmDietStage2TestTotal[it] += gain; smmDietStage2TestInv[it] += gain; smmDietStage2TestAvail[it] += gain;
	testCustomSpares[it.name] += gain;
	if (it == testS2InterruptOn) { smmDietStage2TestInterrupted = true; testS2InterruptOn = $item[none]; }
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
	int [int] credits; int sealId = to_int($item[seal tooth]);
	string pRec = "20261219:1:1|" + sealId + "|5|2|1|100000|40000|30000|7000";
	SmmDietPendingReconcile rB = smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 7, 88000, 1, 40000, 30000);
	SmmDietPendingReconcile rA = smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 7, 88000, 3, 52000, 42000);
	check(rB.error == "" && rB.targetCredit == 3 && rB.targetSpent == 52000 && rB.targetBought == 42000
		&& rA.error == "" && rA.targetCredit == 3 && rA.targetSpent == 52000 && rA.targetBought == 42000, "pendingBuy idempotent before/after write");
	check(smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 7, 100000, 1, 40000, 30000).error == "pending_buy_reconcile"
		&& smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 5, 95000, 1, 40000, 30000).error == "pending_buy_reconcile"
		&& smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 7, 80000, 1, 40000, 30000).error == "pending_buy_reconcile"
		&& smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 7, 88000, 2, 52000, 42000).error == "pending_buy_reconcile"
		&& smmDietReconcilePendingBuyState(pRec, "20261219:1:1", 5, 100000, 1, 40000, 30000).error == "", "pendingBuy rejects contradictory/tampered deltas");
	string p0 = "20261219:1:1|" + sealId + "|5|2|0|50000|0|0|1000";
	check(smmDietReconcilePendingBuyFrom(p0, "20261219:1:1", 7, credits) == "" && credits[sealId] == 2
		&& smmDietReconcilePendingBuyFrom("20261219:1:1|" + sealId + "|5|2|2|50000|0|0|1000", "20261219:1:1", 5, credits) == "" && credits[sealId] == 2
		&& smmDietReconcilePendingBuyFrom(p0, "20261219:1:1", 4, credits) == "pending_buy_reconcile"
		&& smmDietReconcilePendingBuyFrom(p0, "20261219:1:1", 9, credits) == "pending_buy_reconcile"
		&& smmDietReconcilePendingBuyFrom("20261218:1:1|" + sealId + "|5|2|0|50000|0|0|1000", "20261219:1:1", 1, credits) == "", "pendingBuy wrapper bounds & stale epoch");
	check(smmDietMuseumExecuteBlock("pending_buy_reconcile", true) == "pending_buy_reconcile" && smmDietMuseumExecuteBlock("museum_credit_mismatch", true) == "museum_credit_mismatch"
		&& smmDietMuseumExecuteBlock("pending_buy_reconcile", false) == "" && smmDietMuseumExecuteBlock("", true) == "", "Museum errors block executing modes only");
	check(smmDietReconciledFreshCredit(2, 7, 5) == 2 && smmDietReconciledFreshCredit(2, 6, 5) == -1 && smmDietReconciledFreshCredit(2, 4, 5) == -1 && smmDietReconciledFreshCredit(0, 5, 5) == 0
		&& smmDietNextPreReserve(false, 0, 0, 5) == 5 && smmDietNextPreReserve(true, 5, 2, 8) == 5 && smmDietNextPreReserve(true, 5, 0, 8) == 8, "fresh credit & new-cycle pre-reserve refresh");
	check(smmDietProjectedRolloverLoss(10, 37.0, 0.0, 5, true, 173) <= 0 && smmDietProjectedRolloverLoss(10, 37.0, 0.0, 5, false, 173) > 0 && smmDietProjectedRolloverLoss(0, 27.0, 0.0, 5, false, 173) <= 0, "post-spend-down rollover check");

	clear(dietConsumables); DietItem spDrink = toy("Bee's Knees", 10, "booze", 0, 2, 0, 500); spDrink.speakeasy = 500; smmDietAdd(spDrink);
	DietPlan spPlan = new DietPlan(); spPlan.rows[0] = toyRow("Bee's Knees"); spPlan.rows[0].spec = 0; dtoSpecs[0] = new DietSpec(); dtoSpecs[0].item = spDrink; spPlan.parts[0, 1] = 2; spPlan.parts[0, 3] = 2;
	check(smmDietVerifySpeakeasyFrom(spPlan, 4, 3, true, 5000.0) == "speakeasy_limit" && smmDietVerifySpeakeasyFrom(spPlan, 4, 4, false, 5000.0) == "speakeasy_inaccessible"
		&& smmDietVerifySpeakeasyFrom(spPlan, 4, 4, true, 1500.0) == "speakeasy_meat" && smmDietVerifySpeakeasyFrom(spPlan, 4, 4, true, 2000.0) == "", "aggregate Speakeasy checks");
	check(smmDietVerifyCashAndBudget(1500.0, 1000.0, 1000000.0) == "insufficient_meat" && smmDietVerifyCashAndBudget(1500.0, 100000.0, 1000.0) == "over_budget" && smmDietVerifyCashAndBudget(1500.0, 1500.0, 1500.0) == "", "cash and budget checks");
	DietPlan spSingle = new DietPlan(); spSingle.rows[0] = toyRow("Bee's Knees"); spSingle.rows[0].spec = 0; spSingle.parts[0, 1] = 1;
	float spRoom = smmDietSpeakeasyCashRoom(1000.0, 1000000.0, 900.0);
	check(spRoom < 101.0 && smmDietVerifySpeakeasyFrom(spSingle, 4, 3, true, spRoom) == "speakeasy_meat", "Speakeasy deducts mall cost");

	clear(dietConsumables); smmDietAdd(toy("seal tooth", 10, "food", 1, 0, 0, 1000)); smmDietAdd(toy("pocket wish", 0, "", 0, 0, 0, 50000)); smmDietAdd(toy("fortune cookie", 1, "food", 1, 0, 0, 40));
	DietPlan nbPlan = new DietPlan(); nbPlan.rows[0] = toyRow("seal tooth"); dtoNote(nbPlan.rows[0], "effect", "wish for", "Refined Palate", false); nbPlan.parts[0, 1] = 3; nbPlan.parts[0, 3] = 2; nbPlan.rows[1] = toyRow("fortune cookie"); nbPlan.parts[1, 3] = 2;
	int [item] needNone = smmDietTerminalNeedBuy(nbPlan, 4, "spareNone"); int [item] needNpc = smmDietTerminalNeedNpc(nbPlan, 4, "spareNone"); int [item] needFour = smmDietTerminalNeedBuy(nbPlan, 4, "spareFourEach");
	check(needNone[$item[seal tooth]] == 5 && needNone[$item[pocket wish]] == 1 && !(needNone contains $item[fortune cookie]) && needNpc[$item[fortune cookie]] == 2 && needFour[$item[seal tooth]] == 1 && !(needFour contains $item[pocket wish]), "needBuy/needNpc expansion & spares");
	check(smmDietVerifyCashAndBudget(1080.0, 1050.0, 1000000.0) == "insufficient_meat", "mixed mall+NPC cash shortfall");
	clear(smmPGResponses); smmPGFileLoaded = true; smmPGLoadedDay = smmPGDay(); DietSettings termSettings = toySettings(4500);
	check(smmDietVerifyPlanTerminal(nbPlan, termSettings, 1, 1000000.0, true, "spareNone").starts_with("unverified_price:") && smmDietUncachedFinishItems(nbPlan, "spareNone") == 1, "cacheOnly rejects uncached; counts 1 uncached late item");
	smmPGResponses[to_int($item[seal tooth])] = "{\"itemId\":" + to_int($item[seal tooth]) + ",\"value\":{\"__decimal__\":\"1000\"}}";
	check(smmDietUncachedFinishItems(nbPlan, "spareNone") == 0, "cached item excluded from uncached finish count");
	clear(smmPGResponses);

	// Dec 27. A quote available at selection can disappear before execution.
	// Exercise the terminal guard with each named drink and no live price calls.
	foreach drinkName in $strings[gunner's daughter, improved martini] {
		clear(dietConsumables);
		DietItem testDrink = toy(drinkName, 10, "booze", 0, 1, 0, 1000);
		smmDietAdd(testDrink);
		DietPlan drinkPlan;
		drinkPlan.rows[0] = toyRow(drinkName);
		drinkPlan.rows[0].spec = 0;
		dtoSpecs[0] = new DietSpec();
		dtoSpecs[0].item = testDrink;
		drinkPlan.parts[0, 3] = 1;
		int drinkId = drinkName.to_item().to_int();
		smmPGResponses[drinkId] = "{\"itemId\":" + drinkId + ",\"value\":{\"__decimal__\":\"1000\"}}";
		check(drinkId > 0 && smmDietUncachedFinishItems(drinkPlan, "spareNone") == 0, "selection has a cached quote for " + drinkName);
		remove smmPGResponses[drinkId];
		check(smmDietUncachedFinishItems(drinkPlan, "spareNone") == 1
			&& smmDietVerifyPlanTerminal(drinkPlan, termSettings, 4, 5000.0, true, "spareNone", 5000.0, 0, false) == "unverified_price:" + drinkName,
			"terminal quote loss blocks an unpriced purchase of " + drinkName);
		check(smmDietVerifyPlanTerminal(drinkPlan, termSettings, 4, 0.0, true, "spareFourEach", 0.0, 0, false) == ""
			&& count(smmDietTerminalNeedBuy(drinkPlan, 4, "spareFourEach")) == 0, "owned spare requires neither spending nor a new quote: " + drinkName);
	}

	// fillBase & throttled/fallback whole-day runs preserve default 10-request finish reserve
	boolean prevPgFix = smmPGFixtureMode; string prevPgDate = smmPGDateOverride; int prevPgToday = smmPGRequestsToday;
	string [string] prevPgProps; foreach k, v in smmPGTestProps prevPgProps[k] = v;
	smmPGFixtureMode = true; smmPGDateOverride = "20261220"; smmPGRequestsToday = 0; clear(smmPGTestProps); clear(smmPGResponses); clear(smmPGFailed);
	smmPGFileLoaded = true; smmPGLoadedDay = "20261220"; clear(dietConsumables);
	smmDietAdd(toy("seal tooth", 10, "food", 5, 0, 0, 1000)); smmDietAdd(toy("fine drink", 12, "booze", 0, 2, 0, 2000));
	smmDietAdd(toy("Knob Goblin seltzer", 12, "booze", 0, 2, 0, 2000)); smmDietAdd(toy("fortune cookie", 2, "food", 1, 0, 0, 40));
	foreach cmd in $strings[execute fillBase yes, turngen fillBase sweat yes] {
		string [string] o = smmDietParseArgs(cmd);
		DietSettings sf = toySettings(4500); sf.organs = dtoSize(17, 16, 0); sf.base = dtoSize(15, 14, 0); sf.stooper = true;
		if (smmDietOpt(o, "fillBase") && !smmDietOpt(o, "finish")) smmDietApplyFillBase(sf);
		check(!smmDietMaybeUpdateFinishReserve(smmDietPlanDay(sf, false), sf, false, true, true, false, "", false, false, "spareNone")
			&& smmPGFinishReserveFrom(smmPGTestProps[kSmmPGFinishReserveKey], "20261220") == 10, cmd + " preserves default 10 finish reserve");
	}
	check(!smmPGAdmitFrom("normal", 487, 0, 0, smmPGFinishReserveFrom(smmPGTestProps[kSmmPGFinishReserveKey], "20261220"), 3, false, false, 500), "normal stops at 487 under preserved 10 reserve");
	DietSettings sWhole = toySettings(4500); sWhole.organs = dtoSize(15, 16, 0); sWhole.base = dtoSize(10, 14, 0); sWhole.stooper = true;
	DietPlan pWhole = new DietPlan();
	pWhole.rows[0] = toyRow("seal tooth"); pWhole.parts[0, 3] = 1;
	pWhole.rows[1] = toyRow("Knob Goblin seltzer"); pWhole.parts[1, 3] = 1;
	pWhole.rows[2] = toyRow("Cloaca-Cola"); pWhole.parts[2, 4] = 1;
	smmDietAdd(toy("Cloaca-Cola", 10, "booze", 0, 2, 0, 2000));
	smmPGTestProps[kSmmPGRequestsKey] = "487";
	check(!smmDietMaybeUpdateFinishReserve(pWhole, sWhole, false, true, true, false, "", false, false, "spareNone")
		&& smmPGFinishReserveFrom(smmPGTestProps[kSmmPGFinishReserveKey], "20261220") == 10, "throttled normal tier (487/500) preserves 10 reserve");
	smmPGTestProps[kSmmPGRequestsKey] = "100";
	check(!smmDietMaybeUpdateFinishReserve(pWhole, sWhole, false, true, false, false, "", false, false, "spareNone")
		&& !smmDietMaybeUpdateFinishReserve(pWhole, sWhole, false, true, true, true, "", false, false, "spareNone")
		&& !smmDietMaybeUpdateFinishReserve(pWhole, sWhole, false, true, true, false, "over_budget", false, false, "spareNone")
		&& !smmDietMaybeUpdateFinishReserve(pWhole, sWhole, false, true, true, false, "", true, false, "spareNone")
		&& !smmDietMaybeUpdateFinishReserve(pWhole, sWhole, false, true, true, false, "", false, true, "spareNone")
		&& smmPGFinishReserveFrom(smmPGTestProps[kSmmPGFinishReserveKey], "20261220") == 10, "noRefresh/fallback/error/over/ownedOnly preserve 10 reserve");
	check(smmDietMaybeUpdateFinishReserve(pWhole, sWhole, false, true, true, false, "", false, false, "spareNone")
		&& smmPGFinishReserveFrom(smmPGTestProps[kSmmPGFinishReserveKey], "20261220") == 3
		&& !smmDietMaybeUpdateFinishReserve(pWhole, sWhole, true, true, true, false, "", false, false, "spareNone")
		&& !smmDietMaybeUpdateFinishReserve(pWhole, sWhole, false, false, true, false, "", false, false, "spareNone"), "clean whole-day updates reserve to 3; finish/read-only skip");
	smmPGFixtureMode = prevPgFix; smmPGDateOverride = prevPgDate; smmPGRequestsToday = prevPgToday; clear(smmPGTestProps); foreach k, v in prevPgProps smmPGTestProps[k] = v; clear(smmPGResponses); clear(smmPGFailed);

	// Terminal affordability includes direct cash costs (sausage + Mayoflex) without double-counting when Mayo Clinic npc_price==1000
	clear(dietConsumables);
	DietItem cSaus = toy("magical sausage", 1, "simple", 0, 0, 0, 1332); cSaus.owned = true; cSaus.eat = true; smmDietAdd(cSaus);
	DietItem cMayo = toy("Mayoflex", 0, "", 0, 0, 0, 1000); smmDietAdd(cMayo);
	DietItem cCook = toy("fortune cookie", 1, "food", 1, 0, 0, 40); smmDietAdd(cCook);
	DietItem cSp = toy("Bee's Knees", 10, "booze", 0, 2, 0, 500); cSp.speakeasy = 500; smmDietAdd(cSp);
	DietPlan cPlan = new DietPlan();
	cPlan.rows[0] = toyRow("magical sausage"); cPlan.rows[0].spec = dtoNewSpec(cSaus); cPlan.parts[0, 2] = 2;
	cPlan.rows[1] = toyRow("fortune cookie"); cPlan.rows[1].spec = dtoNewSpec(cCook); dtoNote(cPlan.rows[1], "item", "using", "Mayoflex", true); cPlan.parts[1, 1] = 1;
	cPlan.rows[2] = toyRow("Bee's Knees"); cPlan.rows[2].spec = dtoNewSpec(cSp); cPlan.parts[2, 3] = 1;
	boolean prevMayoS2 = smmDietStage2TestMode; smmDietStage2TestMode = true; clear(smmDietStage2TestNpc);
	smmDietStage2TestNpc[$item[Mayoflex]] = 1000; smmDietStage2TestNpc[$item[fortune cookie]] = 40;
	int [item] cNeedNpc = smmDietTerminalNeedNpc(cPlan, 4, "spareNone");
	check(!(cNeedNpc contains $item[Mayoflex]) && cNeedNpc[$item[fortune cookie]] == 1, "Mayoflex excluded from needNpc even with npc_price==1000");
	near(smmDietTerminalDirectCashCost(cPlan, 4, "spareNone"), 3664.0, "directCash sums sausage (2664) + Mayoflex (1000)");
	clear(testCustomSpares); testCustomSpares["Mayoflex"] = 1;
	near(smmDietTerminalDirectCashCost(cPlan, 4, "spareCustom"), 2664.0, "directCash subtracts owned Mayoflex spares");
	clear(testCustomSpares);
	check(smmDietVerifyPlanTerminal(cPlan, termSettings, 4, 1000000.0, true, "spareNone", 3700.0, 3, true) == "insufficient_meat"
		&& smmDietVerifyPlanTerminal(cPlan, termSettings, 4, 3700.0, true, "spareNone", 1000000.0, 3, true) == "over_budget"
		&& smmDietVerifyPlanTerminal(cPlan, termSettings, 4, 1000000.0, true, "spareNone", 4000.0, 3, true) == "speakeasy_meat"
		&& smmDietVerifyPlanTerminal(cPlan, termSettings, 4, 4204.0, true, "spareNone", 4204.0, 3, true) == "",
		"terminal check enforces NPC + sausage + Mayoflex + Speakeasy once (4204, no double-count)");
	smmDietStage2TestMode = prevMayoS2; clear(smmDietStage2TestNpc);

	// Capacity-lock cleanup guard armed before smmDietWearLateGear()
	check(smmDietShouldKeepCapacityGear(true, true, false) && smmDietShouldKeepCapacityGear(true, false, false)
		&& smmDietShouldKeepCapacityGear(false, true, false) && !smmDietShouldKeepCapacityGear(true, true, true)
		&& !smmDietShouldKeepCapacityGear(false, false, false), "smmDietShouldKeepCapacityGear keeps gear while wore/locked until overdrunk");
	string dietCodeAll = dietStripLineComments(file_to_buffer("scripts/smmDiet.ash").to_string());
	string execBody = dietExtractFunctionBody(dietCodeAll, "void smmDietExecute(DietPlan plan, DietSettings settings, int lastPhase)");
	string mainBody = dietExtractFunctionBody(dietCodeAll, "void smmDietMainBody(string [string] opts)");
	int worePos = index_of(execBody, "wore = true;"); int lockPos = index_of(execBody, "set_property(kSmmDietCapacityLockKey"); int wearPos = index_of(execBody, "smmDietWearLateGear(");
	check(worePos > 0 && lockPos > 0 && wearPos > 0 && worePos < wearPos && lockPos < wearPos && contains_text(execBody, "smmDietShouldKeepCapacityGear("),
		"smmDietExecute arms wore + capacityLock before smmDietWearLateGear() and checks smmDietShouldKeepCapacityGear in finally");
	check(contains_text(mainBody, "smmDietMaybeUpdateFinishReserve(") && !contains_text(mainBody, "smmPricegunSetFinishReserve("),
		"smmDietMainBody updates finish reserve only via smmDietMaybeUpdateFinishReserve()");

	// Shared owned-candy shortage validation across direct + synthesis & multi-synthesis entries
	clear(dietConsumables);
	DietItem oPec = toy("Crimbo candied pecan", 8, "food", 1, 0, 0, 900); oPec.owned = true; oPec.limit = 2;
	DietItem oS1 = toySynthItem("peppermint sprout", "Crimbo candied pecan", 600, 900, true, true, 3);
	DietItem oS2 = toySynthItem("peppermint sprout", "Crimbo candied pecan", 600, 900, true, true, 3); oS2.name = "Synthesis: Learning";
	smmDietAdd(oPec); smmDietAdd(oS1); smmDietAdd(oS2);
	DietPlan pShared = new DietPlan();
	pShared.rows[0] = toyRow("Crimbo candied pecan"); pShared.rows[0].spec = dtoNewSpec(oPec); pShared.parts[0, 1] = 2;
	pShared.rows[1] = toyRow(kSmmDietSynthGreedName); pShared.rows[1].spec = dtoNewSpec(oS1); pShared.parts[1, 1] = 2;
	DietPlan pTwoS = new DietPlan();
	pTwoS.rows[0] = toyRow(kSmmDietSynthGreedName); pTwoS.rows[0].spec = dtoNewSpec(oS1); pTwoS.parts[0, 1] = 2;
	pTwoS.rows[1] = toyRow("Synthesis: Learning"); pTwoS.rows[1].spec = dtoNewSpec(oS2); pTwoS.parts[1, 3] = 2;
	clear(testCustomSpares); testCustomSpares["Crimbo candied pecan"] = 3; testCustomSpares["peppermint sprout"] = 5;
	check(smmDietVerifyOwnedSpares(pShared, termSettings, 4, "spareCustom") == "owned_shortage:Crimbo candied pecan"
		&& smmDietVerifyPlanTerminal(pShared, termSettings, 4, 1000000.0, true, "spareCustom", 1000000.0, 3, true) == "owned_shortage:Crimbo candied pecan"
		&& smmDietVerifyOwnedSpares(pTwoS, termSettings, 4, "spareCustom") == "owned_shortage:Crimbo candied pecan",
		"shared owned-candy shortage (3 < 4) fails closed");
	testCustomSpares["Crimbo candied pecan"] = 4;
	check(smmDietVerifyOwnedSpares(pShared, termSettings, 4, "spareCustom") == "" && smmDietVerifyOwnedSpares(pTwoS, termSettings, 4, "spareCustom") == ""
		&& smmDietVerifyPlanTerminal(pShared, termSettings, 4, 1000000.0, true, "spareCustom", 1000000.0, 3, true) == "", "exact 4 shared spares pass");
	clear(dietConsumables); DietItem oSame = toySynthItem("peppermint sprout", "peppermint sprout", 600, 600, true, true, 2); smmDietAdd(oSame);
	DietPlan pSame = new DietPlan(); pSame.rows[0] = toyRow(kSmmDietSynthGreedName); pSame.rows[0].spec = dtoNewSpec(oSame); pSame.parts[0, 1] = 2;
	testCustomSpares["peppermint sprout"] = 3; check(smmDietVerifyOwnedSpares(pSame, termSettings, 4, "spareCustom") == "owned_shortage:peppermint sprout", "same-candy 3<4 fails");
	testCustomSpares["peppermint sprout"] = 4; check(smmDietVerifyOwnedSpares(pSame, termSettings, 4, "spareCustom") == "", "same-candy 4==4 passes");
	clear(testCustomSpares);

	// Stage 2 budget accounting (no double-count) & behavioral partial-fill / interruption / restart seam
	near(smmDietBudgetLeftFrom(80000.0, 500000, 450000), 30000.0, "50k spend leaves 30k of 80k room (no double-count)");
	near(smmDietBudgetLeftFrom(80000.0, 500000, 425000), 5000.0, "second 25k spend leaves 5k");
	near(smmDietBudgetLeftFrom(kSmmDietHuge, 500000, 400000), kSmmDietHuge, "unbounded stays unbounded");
	boolean prevS2 = smmDietStage2TestMode; float prevRoom = smmDietBudgetRoom; int prevStart = smmDietMeatAtStart;
	boolean prevMK = smmDietMuseumKnown; SmmDietSpare [item] prevMS; foreach k, v in smmDietMuseumSpare prevMS[k] = v;
	item itA = $item[seal tooth]; item itB = $item[Knob Goblin seltzer]; item itNpc = $item[fortune cookie]; string ep = "20261220:1:1";
	clear(dietConsumables);
	DietItem diA = toy(itA.name, 10, "food", 1, 0, 0, 10000); DietItem diB = toy(itB.name, 10, "booze", 0, 1, 0, 10000); DietItem diNpc = toy(itNpc.name, 1, "food", 1, 0, 0, 40);
	smmDietAdd(diA); smmDietAdd(diB); smmDietAdd(diNpc);
	DietPlan s2Plan = new DietPlan();
	s2Plan.rows[0] = toyRow(itA.name); s2Plan.rows[0].spec = dtoNewSpec(diA); s2Plan.parts[0, 1] = 2;
	s2Plan.rows[1] = toyRow(itB.name); s2Plan.rows[1].spec = dtoNewSpec(diB); s2Plan.parts[1, 3] = 2;
	s2Plan.rows[2] = toyRow(itNpc.name); s2Plan.rows[2].spec = dtoNewSpec(diNpc); s2Plan.parts[2, 3] = 1;
	smmDietStage2TestMode = true; smmDietStage2TestBuyFn = "stage2SimBuy"; smmDietMuseumKnown = true;
	clear(smmDietMuseumSpare); clear(smmDietStage2TestProps); clear(smmDietStage2TestTotal); clear(smmDietStage2TestInv);
	clear(smmDietStage2TestAvail); clear(smmDietStage2TestReserved); clear(smmDietStage2TestAvg); clear(smmDietStage2TestMall);
	clear(smmDietStage2TestNpc); clear(testCustomSpares); clear(testS2FillLimit); clear(testS2UnitPrice); clear(testS2BuyCalls);
	smmDietStage2TestAvg[itA] = 10000.0; smmDietStage2TestMall[itA] = 10000; smmDietStage2TestAvg[itB] = 10000.0; smmDietStage2TestMall[itB] = 10000; smmDietStage2TestNpc[itNpc] = 40;
	smmDietStage2TestReserved[itA] = 5; smmDietStage2TestTotal[itA] = 5; smmDietStage2TestAvail[itA] = 5;
	smmDietStage2TestReserved[itB] = 3; smmDietStage2TestTotal[itB] = 3; smmDietStage2TestAvail[itB] = 3;
	smmDietStage2TestSpLeft = 3; smmDietStage2TestSpAccess = true;
	smmDietStage2TestMeat = 100000; smmDietMeatAtStart = 100000; smmDietBudgetRoom = 50000.0;
	testS2UnitPrice[itA] = 10000; testS2FillLimit[itA] = 2; testS2UnitPrice[itB] = 10000; testS2FillLimit[itB] = 1; testS2UnitPrice[itNpc] = 40; testS2FillLimit[itNpc] = 1;
	SmmDietStage2Result rPart = smmDietStage2Preflight(s2Plan, termSettings, ep, false, "spareCustom");
	check(!rPart.readyToConsume && rPart.error == "preflight_acquire_failed:" + itB.name && rPart.shortItem == itB && rPart.recordedSpent == 30000
		&& smmDietStage2TestProps[kSmmDietPendingBuyKey] == "" && smmDietS2FreshCredit(ep, itA) == 2 && smmDietS2FreshCredit(ep, itB) == 1 && testS2BuyCalls[itNpc] == 0,
		"Stage 2 partial fill blocks consumption, persists partial credits, clears pendingBuy, skips NPC");
	testS2FillLimit[itB] = 1; testS2InterruptOn = itB; smmDietMeatAtStart = smmDietStage2TestMeat; smmDietBudgetRoom = 20000.0;
	SmmDietStage2Result rInt = smmDietStage2Preflight(s2Plan, termSettings, ep, false, "spareCustom");
	check(!rInt.readyToConsume && rInt.error == "interrupted:" + itB.name && smmDietStage2TestProps[kSmmDietPendingBuyKey] != "", "interruption leaves pendingBuy intact");
	SmmDietPendingReconcile rec = smmDietReconcilePendingBuyState(smmDietStage2TestProps[kSmmDietPendingBuyKey], ep, smmDietStage2TestTotal[itB], smmDietStage2TestMeat,
		smmDietS2FreshCredit(ep, itB), smmDietStage2TestProps["_smm.diet.spent"].to_int(), smmDietStage2TestProps["_smm.diet.bought"].to_int());
	check(rec.error == "" && rec.targetCredit == 2 && rec.targetSpent == 40000 && rec.targetBought == 40000, "restart reconciles interrupted delta");
	smmDietS2SetFreshCredit(ep, itB, rec.targetCredit); smmDietStage2TestProps["_smm.diet.spent"] = to_string(rec.targetSpent);
	smmDietStage2TestProps["_smm.diet.bought"] = to_string(rec.targetBought); smmDietStage2TestProps[kSmmDietPendingBuyKey] = "";
	int cA = testS2BuyCalls[itA]; int cB = testS2BuyCalls[itB]; smmDietMeatAtStart = smmDietStage2TestMeat; smmDietBudgetRoom = 10000.0;
	SmmDietStage2Result rOk = smmDietStage2Preflight(s2Plan, termSettings, ep, false, "spareCustom");
	check(rOk.readyToConsume && rOk.error == "" && rOk.recordedSpent == 40 && testS2BuyCalls[itA] == cA && testS2BuyCalls[itB] == cB && testS2BuyCalls[itNpc] == 1,
		"post-reconcile restart buys only NPC with zero double-buy and unlocks consumption");
	// Caller-owned stage2.recordedSpent updates immediately after buy #1 before buy #2 interrupts
	clear(testCustomSpares); clear(smmDietStage2TestProps); clear(testS2BuyCalls);
	smmDietStage2TestMeat = 100000; smmDietMeatAtStart = 100000; smmDietBudgetRoom = 50000.0;
	smmDietStage2TestTotal[itA] = 5; smmDietStage2TestInv[itA] = 0; smmDietStage2TestAvail[itA] = 5;
	smmDietStage2TestTotal[itB] = 3; smmDietStage2TestInv[itB] = 0; smmDietStage2TestAvail[itB] = 3;
	testS2FillLimit[itA] = 2; testS2FillLimit[itB] = 2; testS2InterruptOn = itB;
	SmmDietStage2Result rAbort = new SmmDietStage2Result();
	smmDietStage2Preflight(s2Plan, termSettings, ep, false, "spareCustom", rAbort);
	check(!rAbort.readyToConsume && rAbort.recordedSpent == 20000 && (100000 - smmDietStage2TestMeat) - rAbort.recordedSpent == 20000,
		"caller-owned recordedSpent tracks buy #1 before buy #2 abort (no double-count in finally)");
	// Mixed-source shared ingredient: mall + NPC maps snapshotted before buying so mall buy never masks NPC need
	clear(dietConsumables); clear(testCustomSpares); clear(smmDietStage2TestProps); clear(testS2BuyCalls);
	DietItem mCook = toy(itNpc.name, 1, "food", 1, 0, 0, 10); // planned 10 < npc 40 -> mall branch
	DietItem sMix = toySynthItem(itA.name, itNpc.name, 100, 40, true, false, 1); // synthPriceB 40 >= npc 40 -> NPC branch
	smmDietAdd(mCook); smmDietAdd(sMix);
	DietPlan mixPlan = new DietPlan();
	mixPlan.rows[0] = toyRow(itNpc.name); mixPlan.rows[0].spec = dtoNewSpec(mCook); mixPlan.parts[0, 1] = 1;
	mixPlan.rows[1] = toyRow(kSmmDietSynthGreedName); mixPlan.rows[1].spec = dtoNewSpec(sMix); mixPlan.parts[1, 3] = 1;
	testCustomSpares[itA.name] = 1; smmDietStage2TestAvg[itNpc] = 40.0; smmDietStage2TestMall[itNpc] = 10; smmDietStage2TestNpc[itNpc] = 40;
	smmDietStage2TestReserved[itNpc] = 0; smmDietStage2TestTotal[itNpc] = 0; smmDietStage2TestInv[itNpc] = 0; smmDietStage2TestAvail[itNpc] = 0;
	smmDietStage2TestMeat = 10000; smmDietMeatAtStart = 10000; smmDietBudgetRoom = 10000.0;
	testS2UnitPrice[itNpc] = 10; testS2FillLimit[itNpc] = 5; testS2InterruptOn = $item[none];
	SmmDietStage2Result rMix = smmDietStage2Preflight(mixPlan, termSettings, ep, false, "spareCustom");
	check(rMix.readyToConsume && testS2BuyCalls[itNpc] == 2 && smmDietStage2TestTotal[itNpc] == 2,
		"pre-purchase snapshot buys both mall and NPC allocations of a mixed-source shared ingredient");
	// Live Stage 2 purchase consistency: missing payment or unexpected extra gain retains pendingBuy & credits nothing
	clear(testCustomSpares); clear(smmDietStage2TestProps); testCustomSpares[itA.name] = 1;
	smmDietStage2TestTotal[itNpc] = 0; smmDietStage2TestInv[itNpc] = 0; smmDietStage2TestAvail[itNpc] = 0;
	testS2SkipPay = true; testS2ExtraGain = 0;
	SmmDietStage2Result rNoPay = smmDietStage2Preflight(mixPlan, termSettings, ep, false, "spareCustom");
	check(!rNoPay.readyToConsume && rNoPay.error == "pending_buy_reconcile:" + itNpc.name && smmDietStage2TestProps[kSmmDietPendingBuyKey] != "" && smmDietS2FreshCredit(ep, itNpc) == 0,
		"live buy with missing payment fails pending_buy_reconcile, retains pendingBuy, credits 0");
	clear(testCustomSpares); clear(smmDietStage2TestProps); testCustomSpares[itA.name] = 1;
	smmDietStage2TestTotal[itNpc] = 0; smmDietStage2TestInv[itNpc] = 0; smmDietStage2TestAvail[itNpc] = 0;
	testS2SkipPay = false; testS2ExtraGain = 2;
	SmmDietStage2Result rExtra = smmDietStage2Preflight(mixPlan, termSettings, ep, false, "spareCustom");
	check(!rExtra.readyToConsume && rExtra.error == "pending_buy_reconcile:" + itNpc.name && smmDietStage2TestProps[kSmmDietPendingBuyKey] != "" && smmDietS2FreshCredit(ep, itNpc) == 0,
		"live buy with unexpected extra holdings fails pending_buy_reconcile, retains pendingBuy, credits 0");
	testS2SkipPay = false; testS2ExtraGain = 0;
	// Cash-only fenced plans (sausage/Mayo direct cash or Speakeasy) fail closed in Stage 2 before consumption
	clear(dietConsumables); DietItem fSaus = toy("magical sausage", 1, "simple", 0, 0, 0, 1332); fSaus.owned = true; fSaus.eat = true; smmDietAdd(fSaus);
	DietPlan fSausPlan = new DietPlan(); fSausPlan.rows[0] = toyRow("magical sausage"); fSausPlan.rows[0].spec = dtoNewSpec(fSaus); fSausPlan.parts[0, 2] = 1;
	SmmDietStage2Result rFenceCash = smmDietStage2Preflight(fSausPlan, termSettings, ep, true, "spareNone");
	clear(dietConsumables); DietItem fSp = toy("Bee's Knees", 10, "booze", 0, 2, 0, 500); fSp.speakeasy = 500; smmDietAdd(fSp);
	DietPlan fSpPlan = new DietPlan(); fSpPlan.rows[0] = toyRow("Bee's Knees"); fSpPlan.rows[0].spec = dtoNewSpec(fSp); fSpPlan.parts[0, 3] = 1;
	SmmDietStage2Result rFenceSp = smmDietStage2Preflight(fSpPlan, termSettings, ep, true, "spareNone");
	check(!rFenceCash.readyToConsume && rFenceCash.error == "buy_fence_active:direct_cash"
		&& !rFenceSp.readyToConsume && rFenceSp.error == "buy_fence_active:speakeasy", "fenced direct-cash & Speakeasy plans fail closed in Stage 2");
	smmDietStage2TestMode = prevS2; smmDietBudgetRoom = prevRoom; smmDietMeatAtStart = prevStart; smmDietMuseumKnown = prevMK;
	clear(smmDietMuseumSpare); foreach k, v in prevMS smmDietMuseumSpare[k] = v;
	clear(testCustomSpares); clear(testS2FillLimit); clear(testS2UnitPrice); clear(testS2BuyCalls); clear(smmDietStage2TestProps);

	// PR 2 Workstream D.1: effectvalue=N anchors non-drop modifiers independently from advValue; meatdrop=0 overrides smm.MeatDropValue while preserving itemdrop
	string [string] effOpts = smmDietParseArgs("value=13000 effectvalue=4500 meatdrop=0");
	float [string] effRates = smmDietEffectRates(effOpts, 13000.0);
	check(!(effRates contains "Meat Drop") && smmDietAbs(effRates["Familiar Weight"] - 0.005 * 4500.0) < 0.01, "effectvalue anchors FamWt");
	string [string] effDefOpts = smmDietParseArgs("value=13000");
	float [string] effDefRates = smmDietEffectRates(effDefOpts, 13000.0);
	check(smmDietAbs(effDefRates["Familiar Weight"] - 0.005 * 13000.0) < 0.01, "default advValue scaling");
	SmmDietCurveSeg [int] cSegs = smmDietParseCurve("8000:10,12000:5", 0.0);
	check(count(cSegs) == 2 && cSegs[0].rate == 12000.0 && cSegs[1].rate == 8000.0, "parseCurve sorts desc");
	near(smmDietCurveIntegral(cSegs, 17.0, 4500.0), 5.0 * 12000.0 + 10.0 * 8000.0 + 2.0 * 4500.0, "curve integral + tail");
	SmmDietCurveSeg [int] hSegs = smmDietParseCurve("8000:10,12000:5", 10000.0);
	check(hSegs[0].rate == 12000.0 && hSegs[1].rate == 10000.0, "hallowFloor floors curve");
	clear(dietConsumables);
	clear(smmPGResponses);
	smmPGFileLoaded = true;
	smmPGLoadedDay = smmPGDay();
	item slWine = $item[mulled berry wine];
	item slA = $item[seal tooth];
	item slB = $item[spices];
	smmDietAdd(toy(slWine.name, 20, "booze", 0, 4, 0, 20000));
	smmDietAdd(toy(slA.name, 5, "food", 1, 0, 0, 1000));
	smmDietAdd(toy(slB.name, 10, "food", 1, 0, 0, 1000));
	DietPlan slPlan = new DietPlan();
	slPlan.rows[0] = toyRow(slA.name); slPlan.rows[0].value = 5000.0; slPlan.parts[0, 1] = 1;
	slPlan.rows[1] = toyRow(slB.name); slPlan.rows[1].value = 50000.0; slPlan.parts[1, 1] = 1;
	slPlan.rows[2] = toyRow(slWine.name); slPlan.rows[2].value = 1000.0; slPlan.rows[2].isNightcap = true; slPlan.parts[2, 4] = 1;
	item [int] sl = smmDietSelectShortlist(slPlan, 2, "spareNone");
	check(count(sl) == 2 && sl[0] == slWine && sl[1] == slB, "shortlist prioritizes nightcap");

	// Grid solver core checks
	SmmDietCurveSeg [int] richCurve = smmDietParseCurve("14000:100,9000:50", 0.0);
	SmmDietGridCandidate [int] gc1;
	gc1[0] = new SmmDietGridCandidate("B0", 4500.0, 20.0, 30.0, 50000.0, 0.0, 0.0, true);
	gc1[1] = new SmmDietGridCandidate("C4500", 4500.0, 75.0, 30.0, 220000.0, 0.0, 0.0, true);
	gc1[2] = new SmmDietGridCandidate("C13000", 13000.0, 120.0, 30.0, 250000.0, 0.0, 0.0, false);
	check(smmDietPickGridWinner(gc1, richCurve, 10.0, 4500.0, false, 0.0) == 1, "C4500 beats B0; invalid C13000 rejected");
	SmmDietCurveSeg [int] tightCurve = smmDietParseCurve("12000:30", 0.0);
	SmmDietGridCandidate [int] gcNight;
	gcNight[0] = new SmmDietGridCandidate("B0", 4500.0, 10.0, 30.0, 20000.0, 0.0, 0.0, true);
	gcNight[1] = new SmmDietGridCandidate("C4500", 4500.0, 20.0, 30.0, 100000.0, 0.0, 0.0, true);
	check(smmDietPickGridWinner(gcNight, tightCurve, 10.0, 4500.0, false, 0.0) == 1, "nightcap does not displace today curve");
	SmmDietGridCandidate [int] gcDisp;
	gcDisp[0] = new SmmDietGridCandidate("B0", 4500.0, 10.0, 30.0, 20000.0, 0.0, 0.0, true);
	gcDisp[1] = new SmmDietGridCandidate("C4500", 4500.0, 20.0, 30.0, 100000.0, 0.0, 50000.0, true);
	check(smmDietPickGridWinner(gcDisp, tightCurve, 10.0, 4500.0, false, 0.0) == 0, "displaced effect benefit reverses winner");
	SmmDietCurveSeg [int] deadCurve = smmDietParseCurve("4500:5", 0.0);
	SmmDietGridCandidate [int] gcLose;
	gcLose[0] = new SmmDietGridCandidate("B0", 4500.0, 20.0, 30.0, 50000.0, 0.0, 0.0, true);
	gcLose[1] = new SmmDietGridCandidate("C6500", 6500.0, 30.0, 30.0, 120000.0, 0.0, 0.0, true);
	check(smmDietPickGridWinner(gcLose, deadCurve, 10.0, 4500.0, false, 0.0) == 0, "negative C_k loses to B0");
	SmmDietGridCandidate [int] gcTieA;
	gcTieA[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 30.0, 0.0, 0.0, 0.0, true);
	gcTieA[1] = new SmmDietGridCandidate("C6500", 6500.0, 10.0, 30.0, 50000.0, 0.0, 0.0, true);
	gcTieA[2] = new SmmDietGridCandidate("C4500", 4500.0, 10.0, 30.0, 40000.0, 10000.0, 0.0, true);
	check(gcTieA[smmDietPickGridWinner(gcTieA, richCurve, 0.0, 4500.0, false, 0.0)].label == "C4500", "tie-break prefers lower grossCash");

	// Joint-vapor flip fixtures
	SmmDietCurveSeg [int] jv18 = smmDietParseCurve("11000:77.5,7800:5.0,5800:10.0", 0.0);
	SmmDietGridCandidate [int] gJv18;
	gJv18[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 30.0, 0.0, 0.0, 0.0, true);
	gJv18[1] = new SmmDietGridCandidate("C4500", 4500.0, 77.5, 30.0, 186000.0, 61000.0, 0.0, true);
	gJv18[2] = new SmmDietGridCandidate("C6500", 6500.0, 92.5, 30.0, 277000.0, 61000.0, 0.0, true);
	check(gJv18[smmDietPickGridWinner(gJv18, jv18, 0.0, 4500.0, false, 28743.0)].label == "C6500"
		&& gJv18[smmDietPickGridWinner(gJv18, jv18, 0.0, 4500.0, true, 28743.0)].label == "C4500", "joint-vapor 18spl flip");
	SmmDietCurveSeg [int] jv15 = smmDietParseCurve("10500:70.0,7800:5.0,5800:10.0", 0.0);
	SmmDietGridCandidate [int] gJv15;
	gJv15[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 30.0, 0.0, 0.0, 0.0, true);
	gJv15[1] = new SmmDietGridCandidate("C4500", 4500.0, 70.0, 30.0, 174000.0, 62000.0, 0.0, true);
	gJv15[2] = new SmmDietGridCandidate("C6500", 6500.0, 85.0, 30.0, 265000.0, 62000.0, 0.0, true);
	check(gJv15[smmDietPickGridWinner(gJv15, jv15, 0.0, 4500.0, false, 28743.0)].label == "C6500"
		&& gJv15[smmDietPickGridWinner(gJv15, jv15, 0.0, 4500.0, true, 28743.0)].label == "C4500", "joint-vapor 15spl flip");
	SmmDietGridCandidate [int] gcDef;
	gcDef[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 30.0, 0.0, 0.0, 0.0, true);
	gcDef[1] = new SmmDietGridCandidate("C6500", 6500.0, 20.0, 30.0, 140000.0, 0.0, 0.0, true);
	check(smmDietPickGridWinner(gcDef, tightCurve, -20.0, 4500.0, false, 0.0) == 0, "reserve deficit prices at fallback");
	SmmDietCurveSeg [int] defCurve = smmDietParseCurve("12000:10", 0.0);
	near(smmDietCurveSegmentGain(defCurve, -20.0, 5.0, 4500.0), 5.0 * 4500.0, "deficit segment uses fallback");
	near(smmDietCurveSegmentGain(defCurve, -3.0, 5.0, 4500.0), 3.0 * 4500.0 + 2.0 * 12000.0, "partial deficit split");
	SmmDietGridCandidate [int] gcDefVap;
	gcDefVap[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 0.0, 0.0, 0.0, 0.0, true);
	gcDefVap[1] = new SmmDietGridCandidate("C6500", 6500.0, 25.0, 0.0, 160000.0, 0.0, 0.0, true);
	near(smmDietGridIncrementalNet(gcDefVap[1], gcDefVap[0], defCurve, -20.0, 4500.0, true, 30000.0), 20000.0, "deficit vapor +20k");
	check(smmDietPickGridWinner(gcDefVap, defCurve, -20.0, 4500.0, true, 30000.0) == 1, "deficit vapor selects winner");
	string [string] fbOpts = smmDietParseArgs("execute fillBase curve=12000:10");
	string [string] prevOpts = smmDietShortlistPreviewOpts(fbOpts, 4500.0);
	check(smmDietOpt(fbOpts, "fillBase") && !smmDietOpt(prevOpts, "fillBase")
		&& prevOpts["value"] == "13000" && prevOpts["effectvalue"] == "4500" && prevOpts["meatdrop"] == "0", "shortlist preview strips fillBase");
	float [string] noRates;
	DietItem cmItem = toy("clovermint", 0, "spleen", 0, 0, 1, 5000); cmItem.bonusvalue = 15000.0;
	DietItem llItem = toy("Lucky Lindy", 1, "booze", 0, 1, 0, 500);
	dtoSpecs[0] = new DietSpec(); dtoSpecs[0].item = cmItem;
	dtoSpecs[1] = new DietSpec(); dtoSpecs[1].item = llItem; dtoSpecs[1].opts["fortune"] = true; dtoSpecs[1].fortuneValue = 2000.0;
	DietPlan cmPlan = new DietPlan(); cmPlan.rows[0] = toyRow("clovermint"); cmPlan.rows[0].spec = 0; cmPlan.parts[0, 1] = 1;
	DietPlan llPlan = new DietPlan(); llPlan.rows[0] = toyRow("Lucky Lindy"); llPlan.rows[0].spec = 1; llPlan.parts[0, 1] = 1;
	near(smmDietPlanNonAdvBenefit(cmPlan, kSmmDietLastPhase, noRates, 0.0, 15000.0, 4500.0), 15000.0, "clovermint bonusvalue");
	near(smmDietPlanNonAdvBenefit(llPlan, kSmmDietLastPhase, noRates, 0.0, 15000.0, 4500.0), 10500.0, "fortune drink consistent rate");
	SmmDietGridCandidate [int] gcRoll;
	gcRoll[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 20.0, 0.0, 0.0, 0.0, true);
	gcRoll[1] = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 30.0, 80000.0, 0.0, 0.0, true);
	check(smmDietPickGridWinner(gcRoll, tightCurve, 0.0, 4500.0, false, 0.0, false) == 0
		&& smmDietPickGridWinner(gcRoll, tightCurve, 0.0, 4500.0, false, 0.0, true) == 1, "rolloverUsesCurve toggles nightcap curve");
	SmmDietCurveSeg [int] hTodaySegs = smmDietParseCurve("12000:5,8000:10", 10000.0);
	SmmDietCurveSeg [int] hRollSegs = smmDietParseCurve("12000:5,8000:10", 0.0);
	SmmDietGridCandidate [int] gcHallow;
	gcHallow[0] = new SmmDietGridCandidate("B0", 10000.0, 0.0, 5.0, 0.0, 0.0, 0.0, true);
	gcHallow[1] = new SmmDietGridCandidate("C10000", 10000.0, 0.0, 15.0, 90000.0, 0.0, 0.0, true);
	near(smmDietGridIncrementalNet(gcHallow[1], gcHallow[0], hTodaySegs, hRollSegs, 0.0, 10000.0, 4500.0, false, false, 0.0, false), -45000.0, "Halloween no-curve rollover isolation");
	near(smmDietGridIncrementalNet(gcHallow[1], gcHallow[0], hTodaySegs, hRollSegs, 0.0, 10000.0, 4500.0, false, false, 0.0, true), -10000.0, "Halloween curve rollover isolation");
	check(!smmDietCandidateVaporEligible(false, 21, -1.0, 0.0, 10.0, 0.0)
		&& smmDietCandidateVaporEligible(false, 21, -1.0, 0.0, 21.0, 50000.0)
		&& smmDietCandidateVaporEligible(false, -1, 10000.0, 0.0, 10.0, 10000.0)
		&& !smmDietCandidateVaporEligible(false, -1, 10000.0, 0.0, 10.0, 20000.0)
		&& smmDietCandidateVaporEligible(true, -1, -1.0, 0.0, 0.0, 999999.0), "per-candidate vapor eligibility");
	SmmDietCurveSeg [int] vFlipCurve = smmDietParseCurve("12000:50", 0.0);
	SmmDietGridCandidate [int] gcMallFlip;
	gcMallFlip[0] = new SmmDietGridCandidate("B0", 4500.0, 10.0, 0.0, 5000.0, 0.0, 0.0, true);
	gcMallFlip[1] = new SmmDietGridCandidate("C6500", 6500.0, 12.0, 0.0, 20000.0, 0.0, 0.0, true);
	boolean [int] mallFlipVap = {0: smmDietCandidateVaporEligible(false, -1, 10000.0, 0.0, 10.0, 5000.0), 1: smmDietCandidateVaporEligible(false, -1, 10000.0, 0.0, 12.0, 20000.0)};
	check(mallFlipVap[0] && !mallFlipVap[1] && smmDietPickGridWinner(gcMallFlip, vFlipCurve, vFlipCurve, 0.0, 4500.0, 4500.0, mallFlipVap, 20000.0, false) == 0, "mall headroom vapor flip");
	SmmDietGridCandidate [int] gcRubyFlip;
	gcRubyFlip[0] = new SmmDietGridCandidate("B0", 4500.0, 10.0, 0.0, 0.0, 0.0, 0.0, true);
	gcRubyFlip[1] = new SmmDietGridCandidate("C6500", 6500.0, 25.0, 0.0, 200000.0, 0.0, 0.0, true);
	boolean [int] rubyFlipVap = {0: smmDietCandidateVaporEligible(false, 21, -1.0, 0.0, 10.0, 0.0), 1: smmDietCandidateVaporEligible(false, 21, -1.0, 0.0, 25.0, 200000.0)};
	check(!rubyFlipVap[0] && rubyFlipVap[1] && smmDietPickGridWinner(gcRubyFlip, vFlipCurve, vFlipCurve, 0.0, 4500.0, 4500.0, rubyFlipVap, 20000.0, false) == 1, "hot-pile reachability vapor flip");
	near(smmDietCandidateVaporOpp(25000.0, 21, 50000.0, 22, -1.0, 0.0, 0.0, 10.0, 0.0), 25000.0, "owned vapor 25k");
	near(smmDietCandidateVaporOpp(0.0, 21, 50000.0, 22, 10000.0, 20000.0, 0.0, 10.0, 5000.0), 20000.0, "mall vapor 20k");
	near(smmDietCandidateVaporOpp(0.0, 21, 50000.0, 30, 10000.0, 20000.0, 0.0, 25.0, 20000.0), 50000.0, "ruby fallback 50k");
	near(smmDietCandidateVaporOpp(0.0, 21, 50000.0, 22, -1.0, 0.0, 0.0, 21.0, 0.0), 50000.0, "ruby turn 21 < cap 22");
	near(smmDietCandidateVaporOpp(0.0, 21, 50000.0, 22, -1.0, 0.0, 0.0, 25.0, 0.0), 0.0, "ruby cap 22 exceeded");
	near(smmDietCandidateVaporOpp(0.0, 21, 50000.0, 22, -1.0, 0.0, 0.0, 22.0, 0.0), 0.0, "ruby cap 22 boundary");
	near(smmDietCandidateVaporOpp(0.0, 21, 50000.0, 22, 10000.0, 20000.0, 0.0, 10.0, 20000.0), 0.0, "unreachable vapor 0");
	DietSettings rBaseSet = toySettings(4500); rBaseSet.rolloverGain = 45; rBaseSet.overdrunkTurns = 5;
	DietPlan rBasePlan = new DietPlan(); rBasePlan.held = 12; rBasePlan.stopAt = 0;
	near(smmDietRolloverBaseTurns(rBasePlan, rBaseSet, true), 40.0, "rolloverBase 40");
	rBasePlan.stopAt = 10;
	near(smmDietRolloverBaseTurns(rBasePlan, rBaseSet, true), 50.0, "rolloverBase 50 with retained");
	SmmDietCurveSeg [int] rbCurve = smmDietParseCurve("12000:10", 0.0);
	SmmDietGridCandidate [int] gcRb;
	gcRb[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 5.0, 0.0, 0.0, 0.0, true);
	gcRb[1] = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 15.0, 60000.0, 0.0, 0.0, true);
	near(smmDietGridIncrementalNet(gcRb[1], gcRb[0], rbCurve, rbCurve, 0.0, 40.0, 4500.0, 4500.0, 0.0, 0.0, true), -15000.0, "rolloverBase 40 consumes 12k:10");
	float [int] noVapOpps;
	check(smmDietPickGridWinner(gcRb, rbCurve, rbCurve, 0.0, 40.0, 4500.0, 4500.0, noVapOpps, true) == 0, "rolloverBase keeps B0");
	DietSettings spSet = toySettings(4500); spSet.rolloverGain = 40; spSet.overdrunkTurns = 0;
	DietPlan spB0 = new DietPlan(); spB0.held = 100; spB0.stopAt = 90;
	DietPlan spCk = new DietPlan(); spCk.held = 100; spCk.stopAt = 70;
	near(smmDietRolloverBaseTurns(spB0, spSet, true), 130.0, "B0 rollBase 130");
	near(smmDietFinishSpendDownTurns(spB0, true), 10.0, "B0 spendDown 10");
	near(smmDietRolloverBaseTurns(spCk, spSet, true), 110.0, "Ck rollBase 110");
	near(smmDietFinishSpendDownTurns(spCk, true), 30.0, "Ck spendDown 30");
	near(smmDietFinishSpendDownTurns(spCk, false), 0.0, "non-finish spendDown 0");
	SmmDietCurveSeg [int] capCurve = smmDietParseCurve("12000:200", 0.0);
	SmmDietCurveSeg [int] bigTomorrowCurve = smmDietParseCurve("12000:250", 0.0);
	SmmDietCurveSeg [int] noTodayCurve;
	SmmDietCurveSeg [int] liveTodayCurve = smmDietParseCurve("12000:30", 0.0);
	SmmDietCurveSeg [int] partTodayCurve = smmDietParseCurve("12000:15", 0.0);
	SmmDietGridCandidate [int] gcCap;
	gcCap[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 70.0, 0.0, 0.0, 0.0, true, smmDietRolloverBaseTurns(spB0, spSet, true), smmDietFinishSpendDownTurns(spB0, true));
	gcCap[1] = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 90.0, 160000.0, 0.0, 0.0, true, smmDietRolloverBaseTurns(spCk, spSet, true), smmDietFinishSpendDownTurns(spCk, true));
	near(smmDietGridIncrementalNet(gcCap[1], gcCap[0], noTodayCurve, capCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true), -70000.0, "exhausted today -70k");
	check(smmDietPickGridWinner(gcCap, noTodayCurve, capCurve, 0.0, 0.0, 4500.0, 4500.0, noVapOpps, true) == 0, "exhausted today B0 wins");
	near(smmDietGridIncrementalNet(gcCap[1], gcCap[0], liveTodayCurve, liveTodayCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true), -70000.0, "shared finite map -70k");
	near(smmDietGridIncrementalNet(gcCap[1], gcCap[0], liveTodayCurve, bigTomorrowCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true), 80000.0, "abundant map +80k");
	check(smmDietPickGridWinner(gcCap, liveTodayCurve, bigTomorrowCurve, 0.0, 0.0, 4500.0, 4500.0, noVapOpps, true) == 1, "abundant map C6500 wins");
	near(smmDietGridIncrementalNet(gcCap[1], gcCap[0], partTodayCurve, bigTomorrowCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true), -32500.0, "partial today -32.5k");
	SmmDietCurveSeg [int] gvTomorrow = smmDietParseCurve("1500000:0.75,12000:30", 0.0);
	SmmDietCurveSeg [int] gvDepleted = smmDietCurveDeplete(gvTomorrow, liveTodayCurve, 20.0);
	check(count(gvDepleted) == 2 && gvDepleted[0].rate == 1500000.0 && gvDepleted[0].turns == 0.75 && gvDepleted[1].turns == 10.0, "deplete preserves tomorrow Giant Vein");
	near(smmDietGridIncrementalNet(gcCap[1], gcCap[0], liveTodayCurve, gvTomorrow, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true), -70000.0, "ordinary depletion keeps GV intact");
	// Two unmined Giant Veins: mining GV1 promotes GV2, but mining a higher ordinary pile before GV1 (gv1Before=0.75) does NOT!
	SmmDietCurveSeg [int] gv2Prom = smmDietCurveDeplete(gvTomorrow, gvTomorrow, 1.0, new SmmDietCurveSeg(1400000.0, 0.75), 0.0);
	SmmDietCurveSeg [int] ordAboveGv = smmDietParseCurve("2000000:0.75,1500000:0.75,12000:30", 0.0);
	SmmDietCurveSeg [int] noPrematureGv2 = smmDietCurveDeplete(ordAboveGv, ordAboveGv, 0.75, new SmmDietCurveSeg(1400000.0, 0.75), 0.75);
	check(count(gv2Prom) >= 2 && gv2Prom[0].rate == 1400000.0 && gv2Prom[0].turns == 0.75
		&& count(noPrematureGv2) == 2 && noPrematureGv2[0].rate == 1500000.0 && noPrematureGv2[1].rate == 12000.0, "gv2 promotion gated by gv1Before");
	SmmDietGridCandidate gvB0 = new SmmDietGridCandidate("B0", 4500.0, 0.0, 70.0, 0.0, 0.0, 0.0, true, 130.0, 0.0);
	SmmDietGridCandidate gvCk = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 71.0, 100000.0, 0.0, 0.0, true, 129.0, 1.0);
	near(smmDietGridIncrementalNet(gvCk, gvB0, gvTomorrow, gvTomorrow, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true, 0.0, new SmmDietCurveSeg(1400000.0, 0.75), 0.0),
		0.75 * 1400000.0 + 0.25 * 4500.0 - 100000.0, "2-GV promotion credits GV2");
	// Signed rolloverBase when overdrunkTurns > rolloverGain + retained (40 - 60 = -20):
	// B0(70)->50 vs Ck(90)->70 against 12000:70 credits +20*12k=+240k (-160k = +80k), NOT +90k (-70k).
	DietSettings odSet = toySettings(4500); odSet.rolloverGain = 40; odSet.overdrunkTurns = 60;
	DietPlan odPlan = new DietPlan(); odPlan.held = 0; odPlan.stopAt = 0;
	near(smmDietRolloverBaseTurns(odPlan, odSet, true), -20.0, "signed finish rolloverBase -20");
	near(smmDietRolloverBaseTurns(odPlan, odSet, false), 0.0, "non-finish rolloverBase clamps at 0");
	SmmDietCurveSeg [int] odCurve = smmDietParseCurve("12000:70", 0.0);
	SmmDietGridCandidate odB0 = new SmmDietGridCandidate("B0", 4500.0, 0.0, 70.0, 0.0, 0.0, 0.0, true, -20.0, 0.0);
	SmmDietGridCandidate odCk = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 90.0, 160000.0, 0.0, 0.0, true, -20.0, 0.0);
	near(smmDietGridIncrementalNet(odCk, odB0, noTodayCurve, odCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true), 80000.0, "signed rolloverBase +80k");
	// Pre-rollover clamping: 40 rollover, 60 overdrunk, 0 retained, 30 nightcap -> max(0,30-60)+40 = 40 (never eats rollover grant)
	near(smmDietRolloverTotalTurns(-60.0, 30.0, 40.0), 40.0, "pre-rollover clamped before rolloverGrant");
	SmmDietGridCandidate odLowB0 = new SmmDietGridCandidate("B0", 4500.0, 0.0, 30.0, 0.0, 0.0, 0.0, true, -60.0, 0.0, 0.0, 40.0);
	SmmDietGridCandidate odLowCk = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 70.0, 80000.0, 0.0, 0.0, true, -60.0, 0.0, 0.0, 40.0);
	near(smmDietGridIncrementalNet(odLowCk, odLowB0, noTodayCurve, odCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true), 40000.0, "40..50 on 12k:70 (+120k - 80k = +40k)");
	// Post-labyrinth useplanstop=1: non-Halloween (+240k-160k=+80k) vs Halloween (+200k-160k=+40k)
	SmmDietGridCandidate psB0 = new SmmDietGridCandidate("B0", 4500.0, smmDietPostLabTodayTurns(100.0, 20.0, 90), 70.0, 0.0, 0.0, 0.0, true, smmDietPostLabRetained(100.0, 20.0, 90), 0.0, 0.0, 40.0);
	SmmDietGridCandidate psCk = new SmmDietGridCandidate("C6500", 6500.0, smmDietPostLabTodayTurns(100.0, 20.0, 70), 90.0, 160000.0, 0.0, 0.0, true, smmDietPostLabRetained(100.0, 20.0, 70), 0.0, 0.0, 40.0);
	near(smmDietGridIncrementalNet(psCk, psB0, vFlipCurve, vFlipCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, false), 80000.0, "post-lab stopAt 90 vs 70 (+80k)");
	SmmDietGridCandidate pshB0 = new SmmDietGridCandidate("B0", 4500.0, smmDietPostLabTodayTurns(100.0, 20.0, 90, 10000.0, -1), 70.0, 0.0, 0.0, 0.0, true, smmDietPostLabRetained(100.0, 20.0, 90, 10000.0, -1), 0.0, smmDietPostLabHallowTurns(100.0, 20.0, 90, 10000.0, -1), 40.0);
	SmmDietGridCandidate pshCk = new SmmDietGridCandidate("C6500", 6500.0, smmDietPostLabTodayTurns(100.0, 20.0, 70, 10000.0, -1), 90.0, 160000.0, 0.0, 0.0, true, smmDietPostLabRetained(100.0, 20.0, 70, 10000.0, -1), 0.0, smmDietPostLabHallowTurns(100.0, 20.0, 70, 10000.0, -1), 40.0);
	near(smmDietGridIncrementalNet(pshCk, pshB0, vFlipCurve, vFlipCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, false, 10000.0, new SmmDietCurveSeg(0.0, 0.0), 0.0), 40000.0, "post-lab Halloween blocks (+40k)");
	SmmDietSpendDown hSdUp = smmDietFinishSpendDown(100, 94, true, 10000.0, -1);
	check(hSdUp.retained == 90 && hSdUp.hallowTurns == 10 && hSdUp.labTurns == 0, "Halloween round-up 10 adv, 90 retained");
	SmmDietSpendDown hSdCap = smmDietFinishSpendDown(100, 94, true, 10000.0, 1);
	check(hSdCap.retained == 94 && hSdCap.hallowTurns == 5 && hSdCap.labTurns == 1, "Halloween maxBlocks=1");
	SmmDietSpendDown hSdLow = smmDietFinishSpendDown(4, 1, true, 10000.0, -1);
	check(hSdLow.retained == 1 && hSdLow.hallowTurns == 0 && hSdLow.labTurns == 3, "Halloween held<5 -> 3 lab");
	SmmDietGridCandidate hRoundB0 = new SmmDietGridCandidate("B0", 4500.0, 0.0, 60.0, 0.0, 0.0, 0.0, true, 140.0, 0.0, 0.0);
	SmmDietGridCandidate hRoundCk = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 66.0, 50000.0, 0.0, 0.0, true, 130.0, 0.0, 10.0);
	near(smmDietGridIncrementalNet(hRoundCk, hRoundB0, liveTodayCurve, liveTodayCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true, 10000.0, new SmmDietCurveSeg(0.0, 0.0), 0.0), 32000.0, "Halloween round-up +32k");
	SmmDietGridCandidate hUnbB0 = new SmmDietGridCandidate("B0", 4500.0, 0.0, 70.0, 0.0, 0.0, 0.0, true, 130.0, 0.0, 10.0);
	SmmDietGridCandidate hUnbCk = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 90.0, 160000.0, 0.0, 0.0, true, 110.0, 0.0, 30.0);
	near(smmDietGridIncrementalNet(hUnbCk, hUnbB0, liveTodayCurve, liveTodayCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true, 10000.0, new SmmDietCurveSeg(0.0, 0.0), 0.0), 40000.0, "Halloween unbounded +40k");
	SmmDietGridCandidate hCapB0 = new SmmDietGridCandidate("B0", 4500.0, 0.0, 70.0, 0.0, 0.0, 0.0, true, 130.0, 5.0, 5.0);
	SmmDietGridCandidate hCapCk = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 90.0, 160000.0, 0.0, 0.0, true, 110.0, 25.0, 5.0);
	near(smmDietGridIncrementalNet(hCapCk, hCapB0, liveTodayCurve, liveTodayCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true, 10000.0, new SmmDietCurveSeg(0.0, 0.0), 0.0), -70000.0, "Halloween capped -70k");
	// Straddle case (80 held): B0 retains 80 (190 tomorrow, 0 spendDown), C_k retains 70 (200 tomorrow, 10 spendDown):
	spB0.held = 80; spCk.held = 80;
	SmmDietGridCandidate [int] gcStraddle;
	gcStraddle[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 70.0, 0.0, 0.0, 0.0, true,
		smmDietRolloverBaseTurns(spB0, spSet, true), smmDietFinishSpendDownTurns(spB0, true));
	gcStraddle[1] = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 90.0, 160000.0, 0.0, 0.0, true,
		smmDietRolloverBaseTurns(spCk, spSet, true), smmDietFinishSpendDownTurns(spCk, true));
	near(smmDietGridIncrementalNet(gcStraddle[1], gcStraddle[0], noTodayCurve, capCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true), 5000.0, "straddle 80 held -> +5k");
	check(smmDietPickGridWinner(gcStraddle, noTodayCurve, capCurve, 0.0, 0.0, 4500.0, 4500.0, noVapOpps, true) == 1, "straddle picks C6500");
	SmmDietGridCandidate [int] gcZeroRb;
	gcZeroRb[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 70.0, 0.0, 0.0, 0.0, true, 10.0, 0.0);
	gcZeroRb[1] = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 80.0, 50000.0, 0.0, 0.0, true, 0.0, 10.0);
	near(smmDietGridIncrementalNet(gcZeroRb[1], gcZeroRb[0], noTodayCurve, capCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true), -5000.0, "zero rolloverBase -> -5k");
	near(smmDietCandidateVaporOpp(0.0, -1, 0.0, -1, 10000.0, 20000.0, 0.0, 10.0, 30000.0), 0.0, "30k cash > 10k headroom");
	near(smmDietCandidateVaporOpp(0.0, -1, 0.0, -1, 10000.0, 20000.0, 0.0, 10.0, 10000.0), 20000.0, "10k cash <= 10k headroom");
	near(smmDietCandidateVaporOpp(0.0, 0, 15000.0, 50, -1.0, 0.0, -5.0, 0.0, 0.0), 0.0, "deep deficit blocks rubies retry");
	near(smmDietCandidateVaporOpp(0.0, 0, 15000.0, 50, -1.0, 0.0, -3.0, 0.0, 0.0), 15000.0, "partial deficit allows rubies retry");
	check(smmDietPass1Eligible(true, "smmDietRefreshPlanPrices", "")
		&& !smmDietPass1Eligible(false, "smmDietRefreshPlanPrices", "")
		&& !smmDietPass1Eligible(true, "", "")
		&& !smmDietPass1Eligible(true, "smmDietRefreshPlanPrices", "err")
		&& contains_text(mainBody, "smmDietPass1Eligible(executing,"),
		"Pass 1 prefetch runs for all executing modes including turngen/turngen fillBase");
	check(smmDietPass1ShortlistLimit(false, 5, 5) == kSmmDietPass1Max
		&& smmDietPass1ShortlistLimit(true, 10, 0) == 10
		&& smmDietPass1ShortlistLimit(true, 5, 0) == 5
		&& smmDietPass1ShortlistLimit(true, 5, 3) == 2
		&& smmDietPass1ShortlistLimit(true, 5, 5) == 0
		&& smmDietPass1ShortlistLimit(true, 5, 8) == 0
		&& smmDietPass1ShortlistLimit(false, 10, 0, 345) == kSmmDietPass1Max
		&& smmDietPass1ShortlistLimit(false, 10, 0, 7) == 7
		&& smmDietPass1ShortlistLimit(false, 10, 0, 0) == 0
		&& smmDietPass1ShortlistLimit(true, 10, 0, 297) == kSmmDietPass1Max
		&& smmDietPass1ShortlistLimit(true, 10, 0, 7) == 7
		&& smmDietPass1ShortlistLimit(true, 10, 0, 0) == 0,
		"Pass-1 shortlist limit scales above 8 and respects admissible headroom");

	// #714: Crimbo curve mode prefetches >8 uncached diet items including turngen boosters,
	// skips fixed-cap milk of magnesium, and grid live refresh respects daily cap & finish/audit reserves.
	{
		boolean p714Fix = smmPGFixtureMode; string p714Date = smmPGDateOverride; int p714Today = smmPGRequestsToday;
		string p714Ctx = smmPricegunContext();
		string [string] p714Props; foreach k, v in smmPGTestProps p714Props[k] = v;
		string [item] p714FixMap; foreach k, v in smmPGFixture p714FixMap[k] = v;
		smmPGFixtureMode = true; smmPGDateOverride = "20261226"; smmPGRequestsToday = 142;
		clear(smmPGTestProps); clear(smmPGResponses); clear(smmPGFailed); clear(smmPGFixture); clear(smmDietAverageCache);
		smmPGFileLoaded = true; smmPGLoadedDay = "20261226";
		smmPGTestProps[kSmmPGRequestsKey] = "142";
		smmPGTestProps[kSmmPGFinishReserveKey] = "20261226|10";
		smmPGTestProps[kSmmPGAuditReserveSettingKey] = "3";
		smmPricegunSetContext("normal");
		clear(dietConsumables);
		item [int] boosterItems = {
			0: $item[mulled berry wine],
			1: $item[toasted brie],
			2: $item[fudge spork],
			3: $item[mini kiwi aioli],
			4: $item[essential tofu],
			5: $item[spice melange],
			6: $item[cuppa Sobrie tea],
			7: $item[cuppa Voraci tea],
			8: $item[extra time],
			9: $item[chocolate turtle totem],
			10: $item[resolution: be more adventurous],
			11: $item[seal tooth],
			12: $item[milk of magnesium]
		};
		DietPlan p714Plan = new DietPlan();
		foreach bi, bit in boosterItems {
			smmDietAdd(toy(bit.name, 5, "food", 1, 0, 0, 5000));
			p714Plan.rows[bi] = toyRow(bit.name);
			p714Plan.rows[bi].value = to_float(10000 - bi * 500);
			if (bi == 0) { p714Plan.rows[bi].isNightcap = true; p714Plan.parts[bi, 4] = 1; }
			else { p714Plan.parts[bi, 1] = 1; }
			smmPGFixture[bit] = "{\"itemId\":" + to_int(bit) + ",\"value\":{\"__decimal__\":\"5000\"},\"sales\":[{}],\"history\":[{\"volume\":10}]}";
		}
		int p714Lim = smmDietPass1ShortlistLimit(false, 10, 0, smmPGAdmitRemainingNow("normal"));
		item [int] p714Short = smmDietSelectShortlist(p714Plan, p714Lim, "spareNone");
		boolean hasBrie = false; boolean hasSpork = false; boolean hasAioli = false; boolean hasSobrie = false; boolean hasMilk = false;
		foreach si, sit in p714Short {
			if (sit == $item[toasted brie]) hasBrie = true;
			if (sit == $item[fudge spork]) hasSpork = true;
			if (sit == $item[mini kiwi aioli]) hasAioli = true;
			if (sit == $item[cuppa Sobrie tea]) hasSobrie = true;
			if (sit == $item[milk of magnesium]) hasMilk = true;
		}
		check(p714Lim == kSmmDietPass1Max && count(p714Short) == 12 && p714Short[0] == $item[mulled berry wine]
			&& hasBrie && hasSpork && hasAioli && hasSobrie && !hasMilk,
			"#714 shortlist selects all 12 uncached diet items + boosters (>8), nightcap first, skipping fixed-cap milk of magnesium");

		// Grid refresh callback fetches uncached items up to normal reserve floor (487/500 = 500 - 10 finish - 3 audit)
		smmPGRequestsToday = 484; smmPGTestProps[kSmmPGRequestsKey] = "484";
		check(!smmPGAdmitNow("normal"), "active craft reserve denies diet at 484");
		smmPricegunMarkCraftTerminal();
		smmDietGridLiveCap = p714Lim; smmDietGridLiveBaseReqs = 484; smmDietGridLiveSpareFn = "spareNone";
		try {
			smmDietRefreshPlanPricesGrid(p714Plan);
		} finally { smmDietGridLiveCap = 0; smmDietGridLiveSpareFn = "smmDietSpareLive"; }
		check(smmPGRequestsToday == 487 && !smmPGAdmitNow("normal") && smmPGAdmitNow("finish")
			&& smmPricegunCachedResponse($item[mulled berry wine]) != "",
			"#714 grid live refresh stops at normal reserve floor (487/500), preserving finish (10) and audit (3) reserves");

		// Finish tier can use reserved headroom up to 497/500, preserving audit (3) reserve
		smmPricegunSetContext("finish");
		int finLim = smmDietPass1ShortlistLimit(true, 10, 0, smmPGAdmitRemainingNow("finish"));
		smmDietGridLiveCap = finLim; smmDietGridLiveBaseReqs = smmPGRequestsToday; smmDietGridLiveSpareFn = "spareNone";
		try {
			smmDietRefreshPlanPricesGrid(p714Plan);
		} finally { smmDietGridLiveCap = 0; smmDietGridLiveSpareFn = "smmDietSpareLive"; }
		check(finLim == 10 && smmPGRequestsToday == 496 && smmPGAdmitRemainingNow("finish") == 1 && smmPGAdmitNow("audit")
			&& smmPricegunCachedResponse($item[toasted brie]) != "" && smmPricegunCachedResponse($item[cuppa Sobrie tea]) != "",
			"#714 finish tier fetches remaining 9 uncached boosters within finish reserve while preserving audit reserve");

		// Zero live cap makes 0 requests
		clear(smmPGResponses); smmPGRequestsToday = 142; smmPGTestProps[kSmmPGRequestsKey] = "142";
		smmPricegunSetContext("normal");
		smmDietGridLiveCap = 0; smmDietGridLiveBaseReqs = 142; smmDietGridLiveSpareFn = "spareNone";
		smmDietRefreshPlanPricesGrid(p714Plan);
		check(smmPGRequestsToday == 142, "#714 grid refresh with cap=0 makes zero live Pricegun requests");

		smmPGFixtureMode = p714Fix; smmPGDateOverride = p714Date; smmPGRequestsToday = p714Today;
		smmPricegunSetContext(p714Ctx);
		clear(smmPGTestProps); foreach k, v in p714Props smmPGTestProps[k] = v;
		clear(smmPGFixture); foreach k, v in p714FixMap smmPGFixture[k] = v;
		clear(smmPGResponses); clear(smmPGFailed); clear(smmDietAverageCache);
	}
	string [string] intOpts = smmDietParseArgs("execute fillBase curve=12000:10 availturns=0 basevalue=4500 vaporopp=20000 vaporrubyturns=8 vaporrubyopp=50000 vaporrubycap=12 vapormallheadroom=30000 vapormallopp=20000");
	SmmDietCurveArgs intCa = smmDietParseCurveArgs(intOpts, false);
	check(intCa.baseVal == 4500.0 && intCa.vaporRubyTurns == 8 && intCa.vaporRubyOpp == 50000.0
		&& intCa.vaporRubyCapRem == 12 && intCa.vaporMallHeadroom == 30000.0 && intCa.vaporMallOpp == 20000.0
		&& smmDietParseCurveArgs(smmDietParseArgs("availturns=-20 useplanstop=1"), false).availTurns == -20.0
		&& smmDietParseCurveArgs(smmDietParseArgs("useplanstop=1"), false).usePlanStop,
		"parse curve/vapor/signed availturns/useplanstop");
	clear(dietConsumables);
	DietItem intCheap = toy("Bee's Knees", 2, "booze", 0, 1, 0, 1000); intCheap.speakeasy = 1000;
	DietItem intRich = toy("Sockdollager", 10, "booze", 0, 1, 0, 50000); intRich.speakeasy = 50000;
	smmDietAdd(intCheap);
	smmDietAdd(intRich);
	SmmDietCurveSeg [int] intSegs = smmDietParseCurve(intOpts["curve"], intCa.hallowFloor);
	SmmDietGridCandidate [int] intCands;
	DietPlan [int] intPlans;
	SmmDietFit [int] intFits;
	string [int] intErrs;
	DietItem [int, int] intCons;
	DietSpec [int, int] intSpecs;
	float [int] intVapOpps;
	float [int] intVs = {0: 4500.0, 1: 13000.0};
	string [int] intLabels = {0: "B0", 1: "C13000"};
	for (int ig = 0; ig < 2; ig++) {
		DietSettings igS = toySettings(intVs[ig]);
		igS.organs = dtoSize(0, 1, 0); igS.base = dtoSize(0, 1, 0); igS.overdrinkCandidates = false; igS.fillBase = true;
		igS.ode = false; igS.speakeasy = true; igS.speakeasyLeft = 3;
		DietPlan igP = smmDietPlanDay(igS, false);
		SmmDietFit igF = smmDietFitPlan(igP, igS, false, 100000.0, "smmDietRefreshPlanPricesCacheOnly", "spareNone");
		igP = igF.plan;
		string igE = smmDietVerifyPlanTerminal(igP, igS, 1, 100000.0, true, "spareNone", 200000.0, 3, true);
		float igToday = smmDietPlanTodayTurns(igP);
		float igAll = smmDietPlanTotalTurns(igP, kSmmDietLastPhase);
		float igRoll = max(0.0, max(0.0, igAll - igToday) - smmDietPlanOverflowTurns(igP, max(0.0, igAll - igToday)));
		float igCash = smmDietPlanPurchaseCost(smmDietPlanUnitsForPhase(igP, kSmmDietLastPhase), dietConsumables, "spareNone");
		float igOwn = max(0.0, smmDietPlanTotalCost(igP, kSmmDietLastPhase) - igCash);
		intCands[ig] = new SmmDietGridCandidate(intLabels[ig], intVs[ig], igToday, igRoll, igCash, igOwn, 0.0, smmDietGridCandidateValid(false, igP.hasOverdrink, igF.over, igE, 0));
		intPlans[ig] = igP; intFits[ig] = igF; intErrs[ig] = igE;
		foreach ci, ce in dietConsumables intCons[ig, ci] = ce;
		foreach si, sp in dtoSpecs intSpecs[ig, si] = sp;
		intVapOpps[ig] = smmDietCandidateVaporOpp(intCa.vaporReadyOpp, intCa.vaporRubyTurns, intCa.vaporRubyOpp, intCa.vaporRubyCapRem, intCa.vaporMallHeadroom, intCa.vaporMallOpp, intCa.availTurns, igToday, igCash);
	}
	int intWin = smmDietPickGridWinner(intCands, intSegs, intSegs, intCa.availTurns, 0.0, 4500.0, 4500.0, intVapOpps, false);
	clear(dietConsumables); foreach ci, ce in intCons[intWin] dietConsumables[ci] = ce;
	clear(dtoSpecs); foreach si, sp in intSpecs[intWin] dtoSpecs[si] = sp; dtoSpecCount = count(dtoSpecs);
	string winE = smmDietGridExecutionError(intWin, intErrs[intWin]);
	DietPlan splitCashP = new DietPlan();
	splitCashP.rows[0] = toyRow("Bee's Knees"); splitCashP.parts[0, 1] = 1;
	splitCashP.rows[1] = toyRow("Sockdollager"); splitCashP.parts[1, 4] = 1;
	float splitFullCash = smmDietPlanPurchaseCost(smmDietPlanUnitsForPhase(splitCashP, kSmmDietLastPhase), dietConsumables, "spareNone");
	check(intWin == 1 && intVapOpps[0] == 20000.0 && intVapOpps[1] == 50000.0 && smmDietRowSpec(intPlans[intWin].rows[0]).item.name == "Sockdollager"
		&& splitFullCash == 51000.0 && smmDietCandidateVaporOpp(0.0, -1, 0.0, -1, 10000.0, 20000.0, 0.0, 2.0, splitFullCash) == 0.0
		&& smmDietExecuteBlockReason(false, true, true, "", true, intWin, winE, intFits[intWin].over) == "",
		"grid integration restores winner state");
	DietPlan finSplitPlan = new DietPlan();
	finSplitPlan.roll = 1;
	finSplitPlan.rows[0] = toyRow("seal tooth"); finSplitPlan.rows[0].turns = 10.0; finSplitPlan.parts[0, 1] = 1;
	finSplitPlan.rows[1] = toyRow("spices"); finSplitPlan.rows[1].turns = 5.0; finSplitPlan.parts[1, 4] = 1;
	float finToday = smmDietPlanTodayTurns(finSplitPlan);
	float finRoll = max(0.0, smmDietPlanTotalTurns(finSplitPlan, kSmmDietLastPhase) - finToday);
	near(finToday, 0.0, "roll=1 today 0");
	near(finRoll, 15.0, "roll=1 rollover 15");
	finSplitPlan.roll = 3;
	near(smmDietPlanTodayTurns(finSplitPlan), 10.0, "roll=3 today 10");
	SmmDietCurveSeg [int] finCurve = smmDietParseCurve("12000:10", 0.0);
	SmmDietGridCandidate [int] gcFinRoll;
	gcFinRoll[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 0.0, 0.0, 0.0, 0.0, true);
	gcFinRoll[1] = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 10.0, 80000.0, 0.0, 0.0, true);
	near(smmDietGridIncrementalNet(gcFinRoll[1], gcFinRoll[0], finCurve, finCurve, 20.0, 4500.0, 4500.0, 0.0, 0.0, true), 40000.0, "finish phase-1 enters tomorrow curve (+40k)");
	DietSettings sinkSet = toySettings(4500);
	sinkSet.hasSink = true; sinkSet.sinkValue = 1500.0;
	DietPlan sinkPlan = new DietPlan(); sinkPlan.overflow = 10;
	float sTurns = smmDietPlanSinkTurns(sinkPlan, sinkSet, 30.0);
	float sBen = smmDietPlanSinkBenefit(sTurns, sinkSet);
	near(sTurns, 10.0, "sink overflow 10");
	near(sBen, 15000.0, "sink benefit 15k");
	SmmDietGridCandidate [int] gcSink;
	gcSink[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 20.0, 0.0, 0.0, 0.0, true);
	gcSink[1] = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 30.0 - sTurns, 30000.0, 0.0, 0.0 - sBen, true);
	near(smmDietGridIncrementalNet(gcSink[1], gcSink[0], finCurve, finCurve, 0.0, 4500.0, 4500.0, 0.0, 0.0, false), -15000.0, "sink overflow net -15k");
	check(smmDietPickGridWinner(gcSink, finCurve, 0.0, 4500.0, false, 0.0, false) == 0, "sink overflow keeps B0");
	DietSettings noSinkSet = toySettings(4500);
	noSinkSet.hasSink = false; noSinkSet.sinkValue = 0.0;
	DietPlan wastePlan = new DietPlan(); wastePlan.overflow = 15;
	float wOver = smmDietPlanOverflowTurns(wastePlan, 55.0);
	float wSink = smmDietPlanSinkTurns(wastePlan, noSinkSet, 55.0);
	near(wOver, 15.0, "wasted overflow 15");
	near(wSink, 0.0, "no-sink overflow 0");
	SmmDietGridCandidate [int] gcWaste;
	gcWaste[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 40.0, 0.0, 0.0, 0.0, true, 160.0, 0.0);
	gcWaste[1] = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 55.0 - wOver, 25000.0, 0.0, 0.0 - smmDietPlanSinkBenefit(wSink, noSinkSet), true, 160.0, 0.0);
	near(smmDietGridIncrementalNet(gcWaste[1], gcWaste[0], capCurve, capCurve, 0.0, 0.0, 4500.0, 4500.0, 0.0, 0.0, true), -25000.0, "wasted overflow net -25k");
	check(smmDietPickGridWinner(gcWaste, capCurve, capCurve, 0.0, 0.0, 4500.0, 4500.0, noVapOpps, true) == 0, "wasted overflow keeps B0");
	check(!smmDietGridCandidateValid(true, true, false, "", 5)
		&& smmDietGridCandidateValid(true, true, false, "", 0)
		&& smmDietGridCandidateValid(false, false, false, "", 5),
		"finish rejects postSpendRolloverLoss > 0");
	check(!smmDietGridCandidateValid(true, false, false, "")
		&& smmDietGridCandidateValid(true, true, false, "")
		&& smmDietGridCandidateValid(false, false, false, "")
		&& !smmDietGridCandidateValid(true, true, true, "")
		&& !smmDietGridCandidateValid(true, true, false, "unverified_price:x"),
		"finish rejects no-overdrink");
	SmmDietGridCandidate [int] gcMixFin;
	gcMixFin[0] = new SmmDietGridCandidate("B0", 4500.0, 0.0, 20.0, 0.0, 0.0, 0.0, smmDietGridCandidateValid(true, false, false, ""));
	gcMixFin[1] = new SmmDietGridCandidate("C6500", 6500.0, 0.0, 25.0, 100000.0, 0.0, 0.0, smmDietGridCandidateValid(true, true, false, ""));
	check(smmDietPickGridWinner(gcMixFin, tightCurve, 0.0, 4500.0, false, 0.0, false) == 1, "mixed-validity skips invalid B0");
	SmmDietGridCandidate [int] gcAllBad;
	gcAllBad[0] = new SmmDietGridCandidate("B0", 4500.0, 10.0, 30.0, 0.0, 0.0, 0.0, false);
	gcAllBad[1] = new SmmDietGridCandidate("C4500", 4500.0, 20.0, 30.0, 0.0, 0.0, 0.0, false);
	int badWin = smmDietPickGridWinner(gcAllBad, tightCurve, 0.0, 4500.0, false, 0.0);
	check(badWin == -1
		&& smmDietGridExecutionError(badWin, "") == "grid_no_valid_candidate"
		&& smmDietGridExecutionError(badWin, "unverified_price:x") == "unverified_price:x"
		&& smmDietExecuteBlockReason(false, true, true, "", true, badWin, "", false) == "grid_no_valid_candidate"
		&& smmDietExecuteBlockReason(true, true, true, "", true, badWin, "", false) == "grid_no_valid_candidate"
		&& smmDietExecuteBlockReason(false, false, true, "", true, badWin, "", false) == ""
		&& smmDietExecuteBlockReason(false, true, true, "", true, 0, "", false) == "",
		"all-invalid grid blocks execution");
	boolean prevP1Fix = smmPGFixtureMode; string prevP1Date = smmPGDateOverride;
	string [string] prevP1Props; foreach k, v in smmPGTestProps prevP1Props[k] = v;
	smmPGFixtureMode = true; smmPGDateOverride = "20261220";
	smmPGTestProps[kSmmPGRequestsKey] = "100"; smmPGTestProps[kSmmPGFinishReserveKey] = "20261220|7";
	clear(dietConsumables); clear(dtoSpecs); dtoSpecCount = 0;
	smmDietAdd(toy("bottle of gin", 5, "booze", 0, 1, 0, 1000));
	smmDietAdd(toy("bottle of vodka", 5, "booze", 0, 1, 0, 1000));
	smmDietAdd(toy("bottle of rum", 5, "booze", 0, 1, 0, 1000));
	DietPlan pass1ResPlan = new DietPlan();
	pass1ResPlan.rows[0] = toyRow("bottle of gin"); pass1ResPlan.parts[0, 4] = 1;
	pass1ResPlan.rows[1] = toyRow("bottle of vodka"); pass1ResPlan.parts[1, 4] = 1;
	pass1ResPlan.rows[2] = toyRow("bottle of rum"); pass1ResPlan.parts[2, 4] = 1;
	boolean [item] p1Set = smmDietUncachedFinishItemSet(pass1ResPlan, "spareNone");
	string [string] bpOpts = smmDietBasePreviewOpts(fbOpts, 4500.0);
	clear(dietConsumables); clear(dtoSpecs); dtoSpecCount = 0;
	smmDietAdd(toy("bottle of tequila", 5, "booze", 0, 1, 0, 1000));
	DietPlan bpPlan = new DietPlan(); bpPlan.rows[0] = toyRow("bottle of tequila"); bpPlan.parts[0, 4] = 1;
	foreach bit in smmDietUncachedFinishItemSet(bpPlan, "spareNone") p1Set[bit] = true;
	int p1Count = count(p1Set);
	clear(dietConsumables); clear(dtoSpecs); dtoSpecCount = 0; smmDietAdd(intCheap);
	string badExecBlock = smmDietExecuteBlockReason(false, true, true, "", true, badWin, "", false);
	boolean badUpdated = smmDietMaybeUpdateFinishReserveCount(p1Count, false, false, badExecBlock == "", true, false, smmDietGridExecutionError(badWin, ""), false, false);
	int afterBadFinRes = smmPGFinishReserveFrom(smmPGTestProps[kSmmPGFinishReserveKey], "20261220");
	boolean okUpdated = smmDietMaybeUpdateFinishReserveCount(p1Count, false, false, true, true, false, "", false, false);
	int afterOkFinRes = smmPGFinishReserveFrom(smmPGTestProps[kSmmPGFinishReserveKey], "20261220");
	smmPGFixtureMode = prevP1Fix; smmPGDateOverride = prevP1Date;
	clear(smmPGTestProps); foreach k, v in prevP1Props smmPGTestProps[k] = v;
	check(p1Count == 4 && !smmDietOpt(bpOpts, "fillBase") && bpOpts["value"] == "4500"
		&& !badUpdated && afterBadFinRes == 7 && okUpdated && afterOkFinRes == 4
		&& contains_text(mainBody, "smmDietBasePreviewOpts") && contains_text(mainBody, "smmDietPlanDay(basePrevS, finish)"),
		"Pass 1 unions vMax+baseVal Phase 4 items and prefetches B0 at finish");
	DietSpec [int, int] retSpecs; DietPlan [int] retPlans;
	DietSettings b0S = toySettings(4500.0); b0S.organs = dtoSize(0, 1, 0); b0S.base = dtoSize(0, 1, 0); b0S.overdrinkCandidates = false; b0S.fillBase = true; b0S.ode = false; b0S.speakeasy = true; b0S.speakeasyLeft = 3;
	clear(dietConsumables); smmDietAdd(intCheap); retPlans[0] = smmDietPlanDay(b0S, false);
	foreach si, sp in dtoSpecs retSpecs[0, si] = sp;
	clear(dietConsumables); smmDietAdd(intRich); retPlans[1] = smmDietPlanDay(b0S, false);
	foreach si, sp in dtoSpecs retSpecs[1, si] = sp;
	clear(dtoSpecs); foreach si, sp in retSpecs[0] dtoSpecs[si] = sp; dtoSpecCount = count(dtoSpecs);
	check(count(retPlans[0].rows) > 0 && smmDietRowSpec(retPlans[0].rows[0]).item.name == "Bee's Knees"
		&& contains_text(mainBody, "candSpecs[buildIdx]") && contains_text(mainBody, "candPlans[buildIdx]") && !contains_text(mainBody, "winOpts"),
		"restoring candSpecs preserves B0 row.spec");
}

// --- code review council fixes, 2026-12-23 (#434 to #438) -----------------

int councilSpec(DietItem it, int f, int d, int s, float adv) {
	int id = dtoNewSpec(it);
	dtoSpecs[id].hasSize = true; dtoSpecs[id].size = dtoSize(f, d, s); dtoSpecs[id].adv = adv;
	return id;
}

DietRow councilRow(string name, int spec, float turns, float value) {
	DietRow r = toyRow(name); r.spec = spec; r.turns = turns; r.value = value;
	return r;
}

void testCouncilFixes() {
	// #434: a planned purchase the live lookup cannot price leaves the plan
	check(smmDietLostPriceRule(false, false, 3000, false, true, true, 0) == "drop", "#434 no seller, nothing spare: dropped, not kept at a stale price");
	check(smmDietLostPriceRule(false, false, 0, false, true, true, 0) == "keep" && smmDietLostPriceRule(false, false, 1000, true, true, false, 0) == "keep",
		"#434 skill-made rows and the Mayo Clinic's rows were never market-priced: kept");
	check(smmDietLostPriceRule(true, true, 3000, false, true, true, 2) == "owned", "#434 no seller but 2 spares: only those are used");
	check(smmDietLostPriceRule(true, true, 3000, false, true, false, 2) == "drop", "#434 a helper with no seller is left out (helpers are bought or left out)");
	check(smmDietLostPriceRule(true, false, 3000, false, true, true, 0) == "" && smmDietLostPriceRule(true, true, 3000, false, false, true, 2) == "",
		"#434 a live market price, or an untradeable owned-only item: the normal price rule");
	string refreshBody = dietExtractFunctionBody(dietStripLineComments(file_to_buffer("scripts/smmDiet.ash").to_string()), "boolean smmDietRefreshPlanPrices(DietPlan plan)");
	check(contains_text(refreshBody, "smmDietLostPriceRule(") && !contains_text(refreshBody, "if (!live.ok) continue;"),
		"#434 the price refresh no longer skips an entry whose lookup failed");

	// #435: a short fill at finish is recorded, and the plan is made again without buying it
	boolean prevS2 = smmDietStage2TestMode; smmDietStage2TestMode = true;
	clear(smmDietStage2TestProps); clear(smmDietShort); clear(smmDietPriceCache);
	string ep = "20261223:1:1"; item wine = $item[Knob Goblin seltzer]; item cookie = $item[fortune cookie];
	check(smmDietNoteShort(wine, ep) && !smmDietNoteShort(wine, ep) && (smmDietShort contains wine), "#435 a short item is recorded once; a rerun makes progress only on a new one");
	clear(smmDietShort); smmDietLoadShort(ep);
	check((smmDietShort contains wine) && count(smmDietShort) == 1, "#435 the short list survives into the next run of the day");
	clear(smmDietShort); smmDietLoadShort("20261224:1:1");
	check(count(smmDietShort) == 0, "#435 the short list is for one game day");
	check(smmDietShouldReplanShort(true, 0) && smmDietShouldReplanShort(true, kSmmDietShortReplans - 1)
		&& !smmDietShouldReplanShort(true, kSmmDietShortReplans) && !smmDietShouldReplanShort(false, 0), "#435 a bounded number of new plans, only after a new short item");
	if (npc_price(cookie) > 0) {
		clear(smmDietPriceCache); boolean okBefore = smmDietPriceOf(cookie, false).ok;
		smmDietShort[cookie] = true; clear(smmDietPriceCache);
		check(okBefore && !smmDietPriceOf(cookie, false).ok, "#435 a short item has no store price for the rest of the day (only spare copies)");
	}
	smmDietParseStorePrices(to_int(wine) + ":5000:3:0", true); smmDietShort[wine] = true; clear(smmDietPriceCache);
	SmmDietPrice storeShort = smmDietPriceOf(wine, false);
	check(!storeShort.ok || storeShort.owned, "#435 a store-made item that came up short is not planned as buyable again");
	smmDietParseStorePrices("", false);
	clear(smmDietShort); clear(smmDietPriceCache); clear(smmDietStage2TestProps); smmDietStage2TestMode = prevS2;
	string execAll = dietStripLineComments(file_to_buffer("scripts/smmDiet.ash").to_string());
	string execBody = dietExtractFunctionBody(execAll, "void smmDietExecute(DietPlan plan, DietSettings settings, int lastPhase)");
	string mainFn = dietExtractFunctionBody(execAll, "void smmDietMain(string args)");
	check(contains_text(execBody, "smmDietNoteShort(stage2.shortItem") && contains_text(mainFn, "smmDietShouldReplanShort("),
		"#435 the finish records the short item and the command plans again");

	// #436: Special Seasoning the plan did not buy for a food is closeted first
	check(smmDietSeasoningToFence(true, false, 7) == 7 && smmDietSeasoningToFence(true, true, 7) == 0 && smmDietSeasoningToFence(false, false, 7) == 0,
		"#436 every copy is closeted before a food the plan has no seasoning for, none for booze or a seasoned food");
	boolean prevSeason = smmDietSeasoningTestMode; smmDietSeasoningTestMode = true;
	smmDietSeasoningTestInv = 7; smmDietSeasoningTestCloset = 2; smmDietSeasoningTestStuck = false; smmDietSeasoningFenced = 0;
	check(smmDietFenceSeasoning(true, false) == "" && smmDietSeasoningTestInv == 0 && smmDietSeasoningTestCloset == 9 && smmDietSeasoningFenced == 7, "#436 7 copies closeted before eating");
	check(smmDietFenceSeasoning(true, false) == "" && smmDietSeasoningFenced == 7, "#436 a second food closets nothing more");
	smmDietRestoreSeasoning();
	check(smmDietSeasoningTestInv == 7 && smmDietSeasoningTestCloset == 2 && smmDietSeasoningFenced == 0, "#436 only the copies this run closeted come back");
	smmDietSeasoningTestStuck = true;
	string stuck = smmDietFenceSeasoning(true, false);
	check(stuck != "" && smmDietSkippable(stuck, false) && !smmDietSkippable(stuck, true), "#436 a closet failure skips that food instead of eating reserved copies");
	smmDietSeasoningTestMode = prevSeason; smmDietSeasoningTestStuck = false; smmDietSeasoningFenced = 0;
	check(contains_text(execBody, "smmDietRestoreSeasoning();"), "#436 smmDietExecute restores closeted seasoning in its finally");
	smmDietSeasoningTestMode = true; smmDietSeasoningTestInv = 3; smmDietSeasoningTestCloset = 0; smmDietSeasoningFenced = 0;
	smmDietFenceSeasoning(true, false); smmDietRestoreSeasoning();
	check(smmDietSeasoningTestInv == 3 && smmDietSeasoningFenced == 0, "#436 a seasoned food gets the closeted copies back before acquiring one");
	smmDietSeasoningTestMode = prevSeason; smmDietSeasoningFenced = 0;

	// #437: sausages only from spare casings, valued; crafts only from spare inputs
	check(smmDietSausagesToMake(23, 0, 10, 4) == 4 && smmDietSausagesToMake(23, 20, 10, 10) == 3 && smmDietSausagesToMake(23, 0, 10, 0) == 0,
		"#437 sausages are ground only from spare casings");
	near(smmDietSausagePrice(666, 3, 1000, 3), 1222, "#437 a sausage's price includes its casing's sale value");
	near(smmDietSausagePrice(666, 3, 0, 3), 222, "#437 casings worth nothing: the grinder's Meat only");
	near(smmDietSausageCasingShare(3, 1000, 4), 750, "#437 casing value spread over all planned sausages");
	DietItem saus = smmDietNewItem("magical sausage"); saus.price = 1222; float prevCasing = smmDietSausageCasingValue;
	smmDietSausageCasingValue = 1000; near(smmDietCashPrice(saus), 222, "#437 the casing value is not Meat paid");
	smmDietSausageCasingValue = 1222; near(smmDietCashPrice(saus), 0, "#437 a sausage costing only its casing pays no Meat");
	smmDietSausageCasingValue = prevCasing;
	int [item] ings; ings[$item[seal tooth]] = 1; ings[$item[fortune cookie]] = 2;
	clear(testCustomSpares); testCustomSpares["seal tooth"] = 3; testCustomSpares["fortune cookie"] = 6;
	check(smmDietCraftInputsSpare(ings, 3, "spareCustom") && !smmDietCraftInputsSpare(ings, 4, "spareCustom"), "#437 a craft needs every ingredient in spare copies");
	testCustomSpares["fortune cookie"] = 5;
	check(!smmDietCraftInputsSpare(ings, 3, "spareCustom"), "#437 one ingredient short of spare copies refuses the craft");
	int [item] noIngs;
	check(!smmDietCraftInputsSpare(noIngs, 1, "spareCustom"), "#437 no known recipe: no owned craft");
	clear(testCustomSpares);
	float [item] vals; vals[$item[seal tooth]] = 100; vals[$item[fortune cookie]] = 50;
	near(smmDietCraftInputsValue(ings, 2, vals), 400, "#437 inputs valued at what they could be sold for");
	check(smmDietFallbackGuard("owned-craft", false, 0, 1000, 1) == "" && smmDietFallbackGuard("owned-craft", true, 1000, 1000, 1) == "owned-craft"
		&& smmDietFallbackGuard("owned-craft", true, 1400, 1000, 1) == "", "#437 owned craft refused when an input is reserved or worth more than the planned buy");
	check(smmDietFallbackGuard("sausage", false, 0, 0, 1) == "" && smmDietFallbackGuard("sausage", true, 0, 0, 1) == "sausage"
		&& smmDietFallbackGuard("npc", false, 0, 0, 1) == "npc" && smmDietFallbackGuard("mayo", false, 0, 0, 1) == "mayo", "#437 grinding needs spare casings; store fallbacks unchanged");
	string acquireBody = dietExtractFunctionBody(execAll, "boolean smmDietAcquire(string name, int n, float plannedOverride)");
	check(contains_text(acquireBody, "smmDietFallbackGuardNow(mode, name, missing)"), "#437 smmDietAcquire checks the fallback's inputs before retrieving");

	// #438.1: a helper that only adds adventures cannot cost its food or drink
	check(smmDietHelperOptional("munchies pill") && smmDietHelperOptional("Special Seasoning") && !smmDietHelperOptional("Mayodiol") && !smmDietHelperOptional("dieting pill"),
		"#438 only capacity-changing helpers are required");
	string consumeBody = dietExtractFunctionBody(execAll, "string smmDietConsumeUnit(SmmDietStep step, string [int] log)");
	check(contains_text(consumeBody, "smmDietHelperOptional(n.itemName)"), "#438 an unobtainable optional helper warns and goes on");
	check(index_of(consumeBody, "smmDietRestoreSeasoning()") > 0 && index_of(consumeBody, "smmDietRestoreSeasoning()") < index_of(consumeBody, "smmDietAcquire(n.itemName, 1)"), "#436 the seasoning helper is restored before it is acquired");
	// #438.2: Lucky! does not stack
	check(smmDietLuckyWanted(false, 0, false) == 1 && smmDietLuckyWanted(false, 0, true) == 0 && smmDietLuckyWanted(true, 3, false) == 3
		&& smmDietLuckyWanted(true, 3, true) == 0 && smmDietLuckyWanted(true, -2, false) == 0, "#438 one Lucky Lindy by default, none while Lucky! is active");

	// #438.3: Three Sheets' +10 held against the cap when no turn follows finish
	clear(dietConsumables);
	DietItem sheets = toy("Three Sheets to the Wind", 6, "booze", 0, 3, 0, 14000); sheets.bonusadv = 10; sheets.limit = 1; smmDietAdd(sheets);
	dietSemirareValue = 30000;
	DietSettings sSink = toySettings(4500); sSink.organs = dtoSize(0, 3, 0); sSink.base = dtoSize(0, 3, 0); sSink.overdrinkCandidates = false; sSink.ode = false;
	sSink.rolloverGain = 40; sSink.overdrunkTurns = 0; sSink.hasSink = true; sSink.sinkName = "overdrunk adventures"; sSink.sinkValue = 3000;
	DietPlan pFin = smmDietPlanDay(sSink, true);
	check(count(pFin.rows) == 1 && pFin.effectHeld == 10 && pFin.stopAt == 200 - 40 - 6 - 10,
		"#438 finish with a sink but no later turn: the effect's +10 lowers the stop point (" + pFin.stopAt + ", held " + pFin.effectHeld + ")");
	check(smmDietRolloverEffectUncounted(pFin, sSink), "#438 the surviving effect is recognised");
	sSink.overdrunkTurns = 5;
	DietPlan pFinOver = smmDietPlanDay(sSink, true);
	check(pFinOver.effectHeld == 0 && !smmDietRolloverEffectUncounted(pFinOver, sSink), "#438 overdrunk turns end the effect: nothing held");
	sSink.overdrunkTurns = 0; sSink.rolloverGain = 190;
	DietPlan pFinCap = smmDietPlanDay(sSink, true);
	check(count(pFinCap.rows) == 0 && !(sSink.excluded contains "Three Sheets to the Wind"), "#438 no room for the +10 under the cap: Three Sheets is not planned");
	DietPlan pEarly = smmDietPlanDay(sSink, false);
	check(pEarly.effectHeld == 0, "#438 drunk early in the day, the effect is spent before finish");
	check(smmDietCanHoldRolloverEffect(false, 10) && !smmDietCanHoldRolloverEffect(false, 9) && !smmDietCanHoldRolloverEffect(true, 50), "#438 the +10 is held only where it fits");

	// #438.4: the overdrink must exceed the liver the plan leaves free
	check(smmDietOverdrinkTooSmall(2, 3) && smmDietOverdrinkTooSmall(3, 3) && !smmDietOverdrinkTooSmall(4, 3) && !smmDietOverdrinkTooSmall(1, 0) && !smmDietOverdrinkTooSmall(1, -1),
		"#438 an overdrink no larger than the free liver only fills it");
	clear(dietConsumables);
	DietItem fill = toy("plain drink", 6, "booze", 0, 3, 0, 1000); DietItem small = toy("small cap", 20, "booze", 0, 2, 0, 1000); DietItem big = toy("big cap", 10, "booze", 0, 4, 0, 1000);
	smmDietAdd(fill); smmDietAdd(small); smmDietAdd(big);
	DietResult res = new DietResult();
	res.rows[0] = councilRow("plain drink", councilSpec(fill, 0, 3, 0, 6), 6, 26000);
	res.overdrinks[0] = councilRow("small cap", councilSpec(small, 0, 2, 0, 20), 20, 89000);
	res.overdrinks[1] = councilRow("big cap", councilSpec(big, 0, 4, 0, 10), 10, 44000);
	DietSettings sLiver = toySettings(4500); sLiver.organs = dtoSize(0, 6, 0); sLiver.base = dtoSize(0, 6, 0);
	DietPlan pLiver = smmDietLatePlan(res, sLiver, true, true, 0);
	check(pLiver.hasOverdrink && pLiver.overdrink.name == "big cap" && smmDietLiverLeft(pLiver, sLiver) == 3,
		"#438 with 3 liver left the 2-drunk drink cannot overdrink: the 4-drunk one is picked (" + pLiver.overdrink.name + ")");
	sLiver.organs = dtoSize(0, 3, 0); sLiver.base = dtoSize(0, 3, 0);
	DietPlan pFull = smmDietLatePlan(res, sLiver, true, true, 0);
	check(pFull.hasOverdrink && pFull.overdrink.name == "small cap", "#438 a full liver: the best overdrink is still picked");

	// #438.5: Museum states clear themselves instead of blocking the day
	string pBad = ep + "|" + to_int($item[seal tooth]) + "|5|2|1|100000|40000|30000|7000";
	SmmDietPendingReconcile fb = smmDietPendingBuyFallback(pBad, ep, 92000, 3, 40000, 30000);
	check(fb.itemId == to_int($item[seal tooth]) && fb.targetCredit == 1 && fb.targetSpent == 48000 && fb.targetBought == 38000,
		"#438 a contradictory pending buy clears: no new credit, Meat lost charged to the budget");
	SmmDietPendingReconcile fbCap = smmDietPendingBuyFallback(pBad, ep, 10000, 1, 40000, 30000);
	check(fbCap.targetSpent == 54000 && fbCap.targetCredit == 1, "#438 the charge never passes the purchase's own ceiling (2 x 7000)");
	SmmDietPendingReconcile fbJunk = smmDietPendingBuyFallback(ep + "|" + to_int($item[seal tooth]) + "|x", ep, 10000, 4, 40000, 30000);
	check(fbJunk.itemId == to_int($item[seal tooth]) && fbJunk.targetCredit == 0 && fbJunk.targetSpent == 40000, "#438 a damaged record drops its credit and charges nothing");
	check(smmDietPendingBuyFallback(pBad, "20261224:1:1", 10000, 4, 1, 2).itemId == 0, "#438 another day's record is ignored");
	check(smmDietLoweredFreshCredit(3, 6, true, 5) == 1 && smmDietLoweredFreshCredit(3, 4, true, 5) == 0 && smmDietLoweredFreshCredit(3, 9, true, 5) == 3
		&& smmDietLoweredFreshCredit(3, 9, false, 0) == 0, "#438 a fresh credit falls to the copies still owned above the reserve, never rises");
	string reconBody = dietExtractFunctionBody(execAll, "string smmDietReconcilePersistedMuseumState()");
	check(!contains_text(reconBody, "museum_credit_mismatch") && contains_text(reconBody, "smmDietPendingBuyFallback("), "#438 reconciliation no longer blocks the day");
	clear(dietConsumables);
}

// --- plan v5 2.7 with D8 (#516) ---------------------------------------------

void d8Market(float melangePrice) {
	clear(dietConsumables);
	smmDietAdd(toy("food1", 6, "food", 1, 0, 0, 1000));
	smmDietAdd(toy("drink1", 6, "booze", 0, 1, 0, 1000));
	DietItem m = toy("spice melange", 0, "extender", -3, -3, 0, melangePrice);
	m.limit = 1;
	smmDietAdd(m);
}
int spareOneMelange(string name) { return name == "spice melange" ? 1 : 0; }
// Melange units a toy day plans at 7,000 Meat an adventure with tailx=x (-1: none).
int melangeUnits(float melangePrice, float x, string spareFn) {
	d8Market(melangePrice);
	smmDietTailX = x;
	smmDietMelangeSpareFn = spareFn;
	smmDietMelangeNoted = "";
	DietSettings s = toySettings(7000);
	int n = -1;
	try { n = smmDietPlanUnits(smmDietPlanDay(s, false))["spice melange"]; }
	finally { smmDietTailX = -1.0; smmDietMelangeSpareFn = ""; }
	check(!(s.excluded contains "spice melange"), "the melange rule leaves no exclusion behind");
	return n;
}

// --- #542: always nightcap, the wineglass slot, the excess burn ------------------

// Two overdrinks: big (20 adventures for 10,000) and small (8 for 2,000), at
// 5,000 an adventure, over an empty liver.
DietResult nightcapMarket() {
	clear(dietConsumables);
	DietItem big = toy("big wine", 20, "booze", 0, 5, 0, 10000);
	DietItem small = toy("small wine", 8, "booze", 0, 1, 0, 2000);
	smmDietAdd(big); smmDietAdd(small);
	DietResult res = new DietResult();
	res.overdrinks[0] = councilRow("big wine", councilSpec(big, 0, 5, 0, 20), 20, 20 * 5000 - 10000);
	res.overdrinks[1] = councilRow("small wine", councilSpec(small, 0, 1, 0, 8), 8, 8 * 5000 - 2000);
	return res;
}
DietSettings nightcapSettings(boolean hasSink, int sinkValue) {
	DietSettings s = toySettings(5000);
	s.organs = dtoSize(0, 0, 0); s.base = dtoSize(0, 0, 0);
	s.hasSink = hasSink; s.sinkName = kSmmDietWineSinkName; s.sinkValue = sinkValue;
	s.alwaysNightcap = true;
	return s;
}
// The wineglass sink's value from overdrunkSinks-like rows: gross 4,500 less slotCost.
int wineSinkValue(int slotCost) {
	OverdrunkSink [int] sinks;
	sinks[0] = new OverdrunkSink(kSmmDietWineSinkName, 4500, "garbo nodiet turns=%d");
	sinks[1] = new OverdrunkSink("Beach Comb", 1000, "combo %d");
	OverdrunkSink [int] c = smmDietCorrectSinks(sinks, 4500, false, slotCost);
	foreach i, sk in c if (sk.name == kSmmDietWineSinkName) return sk.value;
	return -1;
}

void testAlwaysNightcap() {
	// the slot correction of the wineglass sink
	OverdrunkSink [int] sinks;
	sinks[0] = new OverdrunkSink(kSmmDietWineSinkName, 4500, "garbo nodiet turns=%d");
	sinks[1] = new OverdrunkSink("Beach Comb", 1000, "combo %d");
	OverdrunkSink [int] c1 = smmDietCorrectSinks(sinks, 4500, false, 600);
	check(c1[0].name == kSmmDietWineSinkName && c1[0].value == 3900 && c1[1].value == 1000, "#542 the wineglass sink is worth a farming turn less its off-hand (4,500 - 600)");
	OverdrunkSink [int] c2 = smmDietCorrectSinks(sinks, 4500, false, 4000);
	check(c2[0].name == "Beach Comb" && c2[1].value == 500, "#542 a dear enough off-hand puts the Beach Comb first");
	OverdrunkSink [int] c3 = smmDietCorrectSinks(sinks, 6000, true, 4000);
	check(c3[0].name == kSmmDietWineSinkName && c3[0].value == 4500, "#542 smm.WineglassTurnValue is your own figure, taken as it is");
	OverdrunkSink [int] c4 = smmDietCorrectSinks(sinks, 4500, false, 9000);
	check(c4[1].value == 0, "#542 the corrected value never goes below 0");
	// KoLUtils#109 hands the sink over net of the off-hand; an older KoLUtils, gross
	OverdrunkSink [int] netSinks;
	netSinks[0] = new OverdrunkSink(kSmmDietWineSinkName, 3800, "garbo nodiet turns=%d");
	netSinks[1] = new OverdrunkSink("Beach Comb", 1000, "combo %d");
	OverdrunkSink [int] c5 = smmDietCorrectSinks(netSinks, 4500, false, 600);
	check(c5[0].name == kSmmDietWineSinkName && c5[0].value == 3900, "#569 a wineglass sink already net of its off-hand (3,800 by KoLUtils' own estimate) is valued afresh at 4,500 - 600, not reduced again");
	OverdrunkSink [int] lowSinks;
	lowSinks[0] = new OverdrunkSink("Beach Comb", 1000, "combo %d");
	lowSinks[1] = new OverdrunkSink(kSmmDietWineSinkName, 500, "garbo nodiet turns=%d");
	OverdrunkSink [int] c6 = smmDietCorrectSinks(lowSinks, 4500, false, 600);
	check(c6[0].name == kSmmDietWineSinkName && c6[0].value == 3900, "#569 and the diet's own slot cost puts it back first, wherever KoLUtils ranked it");
	string [string] wo; wo["wineslot"] = "700";
	check(smmDietWineglassSlotCost(wo, 4500) == 700, "#542 wineslot=N sets the slot cost");
	// (smm.WineglassSlotValue cannot be set logged out: user preferences need a character)
	boolean savedOffTest = smmDietOffhandsTest;
	try {
		string [string] noOpt;
		smmDietOffhandsTest = true; clear(smmDietTestOffhands); smmDietTestOffhands[$item[Half a Purse]] = true; smmDietSlotCostCache = -1;
		float [string] defRates = smmDietEffectRates(noOpt, 4500);
		int fromOwned = smmDietSlotCostFrom(smmDietTestOffhands, defRates);
		check(smmDietWineglassSlotCost(noOpt, 4500) == fromOwned && smmDietSlotCostCache == fromOwned, "#542 no option or preference: the owned off-hands at a 4,500 turn's rates, cached (" + fromOwned + ")");
	} finally {
		smmDietOffhandsTest = savedOffTest; clear(smmDietTestOffhands); smmDietSlotCostCache = -1;
	}
	// the slot cost from owned off-hands: the best one's valued modifiers less the wineglass's own
	float [string] rates; rates["Item Drop"] = 10.0; rates["Meat Drop"] = 5.0; rates["Familiar Weight"] = 20.0;
	boolean [item] offs; offs[$item[carnivorous potted plant]] = true; offs[$item[latte lovers member's mug]] = true;
	float best = max(smmDietOffhandTurnValue($item[carnivorous potted plant], rates), smmDietOffhandTurnValue($item[latte lovers member's mug], rates));
	int want = max(0, round(best - smmDietOffhandTurnValue($item[Drunkula's wineglass], rates)));
	check(smmDietSlotCostFrom(offs, rates) == want, "#542 the slot cost is the best owned off-hand's turn value less the wineglass's (" + want + ")");
	boolean [item] noOffs;
	check(smmDietSlotCostFrom(noOffs, rates) == max(0, round(0 - smmDietOffhandTurnValue($item[Drunkula's wineglass], rates))), "#542 no off-hand owned: nothing displaced");
	float [string] meatOnly; meatOnly["Meat Drop"] = 5.0;
	near(smmDietOffhandTurnValue($item[Half a Purse], meatOnly), numeric_modifier($item[Half a Purse], "Meat Drop") * 5.0, "#542 an off-hand's turn value is its valued modifiers");

	// the fixture where the slot cost flips the choice: room for 8 adventures
	// (the stop point is 0), the rest goes to the wineglass sink
	DietResult res = nightcapMarket();
	DietPlan noSlot = smmDietLatePlan(res, nightcapSettings(true, wineSinkValue(0)), true, false, 8);
	check(noSlot.hasOverdrink && noSlot.overdrink.name == "big wine" && noSlot.overflow == 12 && noSlot.lapse == 0,
		"#542 a wineglass turn worth 4,500: big wine, 12 of its adventures burned overdrunk (" + noSlot.overdrink.name + ", over " + noSlot.overflow + ")");
	DietPlan withSlot = smmDietLatePlan(res, nightcapSettings(true, wineSinkValue(4000)), true, false, 8);
	check(withSlot.hasOverdrink && withSlot.overdrink.name == "small wine" && withSlot.overflow == 0,
		"#542 net of a 4,000 off-hand the wineglass turn is worth 500: small wine, which fits (" + withSlot.overdrink.name + ")");

	// always: a nightcap even when none is worth its overflow, and the most efficient one
	DietSettings none = nightcapSettings(false, 0);
	DietPlan forced = smmDietLatePlan(res, none, true, false, 0);
	check(forced.hasOverdrink && forced.overdrink.name == "small wine" && forced.lapse == 8,
		"#542 no sink and no room: the nightcap is still drunk, the cheapest loss (" + forced.overdrink.name + ", " + forced.lapse + " lapse)");
	none.alwaysNightcap = false;
	check(!smmDietLatePlan(res, none, true, false, 0).hasOverdrink, "without the rule nothing passes the cap: no nightcap (the old behaviour)");

	// the time-limited burn: the sink takes 5 turns, the rest lapses
	DietSettings capped = nightcapSettings(true, 4500); capped.sinkCapped = true; capped.sinkTurns = 5;
	check(smmDietSinkRoom(capped, 0) == 5 && smmDietSinkRoom(capped, -3) == 2 && smmDietSinkRoom(capped, -9) == 0 && smmDietSinkRoom(nightcapSettings(true, 4500), -9) == -1,
		"#542 the sink's room: the turns before the cutoff less those held past the cap");
	DietPlan part = smmDietLatePlan(res, capped, true, false, 0);
	check(part.hasOverdrink && part.overdrink.name == "small wine" && part.overflow == 8 && part.lapse == 3,
		"#542 5 turns before the cutoff: small wine, 5 burned and 3 lapse (" + part.overdrink.name + ", lapse " + part.lapse + ")");
	float sinkTurns = smmDietPlanSinkTurns(part, capped, 8.0);
	near(sinkTurns, 5.0, "#542 only the burned turns earn the sink's value in the grid");

	// end to end through the planner: a last call with 40 held and a gain of 160 has no room
	clear(dietConsumables);
	DietItem bigW = toy("big wine", 20, "booze", 0, 5, 0, 10000);
	DietItem smallW = toy("small wine", 8, "booze", 0, 1, 0, 2000);
	smmDietAdd(bigW); smmDietAdd(smallW);
	DietSettings lcS = nightcapSettings(true, wineSinkValue(0)); lcS.ode = false; lcS.rolloverGain = 160; lcS.overdrunkTurns = 0;
	lcS.lastCall = true; lcS.heldNow = 40;
	DietPlan lcPlan = smmDietPlanDay(lcS, true);
	check(lcPlan.hasOverdrink && lcPlan.overdrink.name == "big wine" && lcPlan.held == 40 && lcPlan.stopAt == 40 && lcPlan.overflow == 20,
		"#542 last call, 40 held, gain 160: big wine, all 20 of it burned with the wineglass (" + lcPlan.overdrink.name + ", over " + lcPlan.overflow + ", held " + lcPlan.held + ")");
	lcS.sinkValue = wineSinkValue(4000);
	DietPlan lcSlot = smmDietPlanDay(lcS, true);
	check(lcSlot.hasOverdrink && lcSlot.overdrink.name == "small wine", "#542 the same last call net of a 4,000 off-hand: small wine (" + lcSlot.overdrink.name + ")");
	lcS.heldNow = 10;
	DietPlan lcRoom = smmDietPlanDay(lcS, true);
	check(lcRoom.hasOverdrink && lcRoom.overdrink.name == "big wine" && lcRoom.overflow == 0, "#542 10 held leave room for all of big wine: no burn");
	// a plain finish (no last call) plans to the stop point and keeps the same rule
	lcS.lastCall = false; lcS.heldNow = 0;
	DietPlan plainPlan = smmDietPlanDay(lcS, true);
	check(plainPlan.hasOverdrink && plainPlan.overdrink.name == "big wine" && plainPlan.stopAt == 200 - 160 - 20, "#542 a plain finish: the stop point, then big wine under the cap");
	lcS.rolloverGain = 195;
	DietPlan plainTrim = smmDietPlanDay(lcS, true);
	check(plainTrim.hasOverdrink && plainTrim.overdrink.name == "small wine" && plainTrim.stopAt == 0,
		"#542 a plain finish whose nightcap passes the cap: the same net-of-slot choice (" + plainTrim.overdrink.name + ")");
	clear(dietConsumables);

	// the last-call note
	DietSettings ns = nightcapSettings(true, 3900); ns.sinkSlotCost = 600; ns.sinkCapped = true; ns.sinkTurns = 10;
	string note = smmDietLastCallNote(60, 160, 8, 8, ns);
	check(contains_text(note, "nightcap is drunk") && contains_text(note, "28 adventures pass 200 (20 held, 8 from the finish)") && contains_text(note, "net of 600")
		&& contains_text(note, "at most 10 before the cutoff") && contains_text(note, "18 lapse"), "#542 the last-call note: " + note);
}

// Preflight of a finish, gain g, with a stop point of 10, phases 3-4 worth 30
// adventures and 5 overdrunk turns (a plain finish's figures).
string preflight(boolean lastCall, int held, int gain) {
	int planned = smmDietFinishSpendDown(held, 10, true, 0.0, -1).retained;
	return smmDietFinishPreflightFrom(lastCall, held, 10, planned, 30.0, 0.0, lastCall ? 0 : 5, false, gain);
}

void testLastCallAndD8() {
	// #542 supersedes 2.7's test (held + gain <= 198): a last call always drinks
	check(preflight(true, 20, 164) == "ok" && preflight(true, 34, 164) == "ok", "last call, gain 164, 20 or 34 held: nightcap");
	check(preflight(true, 35, 164) == "ok" && preflight(true, 44, 164) == "ok" && preflight(true, 120, 164) == "ok",
		"#542 last call, gain 164, 35, 44 or 120 held: still the nightcap (the excess is burned overdrunk)");
	check(preflight(true, 51, 148) == "ok" && preflight(true, 33, 166) == "ok", "#542 whatever the projected gain");
	check(preflight(false, 20, 164) == "need_spend_down", "20 held with time left before last call: spend them sober first");
	check(preflight(true, 10, 164) == "ok", "spend-down unavailable with time left, 10 held: the nightcap with them unspent");
	check(preflight(false, 10, 164) == "ok", "25 held after garbo down to the stop point: the nightcap as today");
	// a plain finish keeps its stop point, and no longer refuses a rollover loss
	check(preflight(false, 44, 164) == "need_spend_down" && preflight(false, 5, 164) == "ok", "a plain finish keeps its stop point");
	check(smmDietFinishPreflightFrom(false, 10, 10, 10, 40.0, 0.0, 0, false, 164) == "ok", "#542 a plain finish drinks even with a projected rollover loss (no sink)");
	check(smmDietFinishPreflightFrom(true, 10, 10, 10, 40.0, 0.0, 0, false, 164) == "ok", "last call accepts the nightcap's own overflow");
	// the word: only with finish; it plans with no overdrunk turns, and keeps the sink (#542)
	string [string] lc = smmDietParseArgs("finish lastcall overdrunk=0 burnturns=12 yes");
	check(smmDietLastCall(lc) && lc["finish"] == "true" && lc["yes"] == "true" && lc["burnturns"] == "12", "finish lastcall parses as finish with the last-call word and burnturns");
	smmDietLastCallOpts(lc);
	check(lc["overdrunk"] == "0" && !(lc contains "sinkvalue"), "#542 last call plans with overdrunk=0 and keeps the sink for the excess");
	string [string] plain = smmDietParseArgs("finish pgtier=finish yes");
	smmDietLastCallOpts(plain);
	check(!smmDietLastCall(plain) && !(plain contains "overdrunk") && !(plain contains "sinkvalue"), "a plain diet.ash finish keeps its options");
	check(!smmDietLastCall(smmDietParseArgs("execute lastcall")), "lastcall means nothing without finish");
	check(smmDietGridRolloverLoss(true, true, 7) == 0 && smmDietGridRolloverLoss(true, false, 7) == 0 && smmDietGridRolloverLoss(false, false, 7) == 0,
		"#542 no grid candidate is refused for a rollover loss");
	SmmDietSpendDown lcSd = smmDietFinishSpendDownFor(true, 40, 10, true, 0.0, -1);
	SmmDietSpendDown plSd = smmDietFinishSpendDownFor(false, 40, 10, true, 0.0, -1);
	check(lcSd.retained == 40 && lcSd.labTurns == 0 && plSd.retained == 10 && plSd.labTurns == 30, "after last call nothing is spent down");

	// D8 stock rows: one copy a day from stock, used before casing
	check(smmDietD8Copies($item[distention pill], 7) == 1 && smmDietD8Copies($item[synthetic dog hair pill], 3) == 1,
		"D8: one distention pill and one synthetic dog hair pill from stock");
	check(smmDietD8Copies($item[spice melange], 1) == 1 && smmDietD8Copies($item[cuppa Sobrie tea], 2) == 1, "D8: an owned spice melange and cuppa Sobrie tea");
	check(smmDietD8Copies($item[distention pill], 0) == 0 && smmDietD8Copies($item[seal tooth], 5) == 0, "D8: none owned, none used; other items keep the Museum rule");
	boolean [string] ext;
	foreach i, x in smmDietExtenders() ext[x.name] = x.left == 1;
	check(ext["distention pill"] && ext["synthetic dog hair pill"] && ext["spice melange"] && ext["cuppa Sobrie tea"], "each D8 item is an extender used at most once a day");

	// milk of magnesium: up to 2,000 Meat whatever the average says
	item milk = $item[milk of magnesium];
	check(smmDietAverageRule(milk, 2000, 500, 0) == "buy" && smmDietAverageRule(milk, 1900, 0, 0) == "buy", "milk of magnesium: bought at up to 2,000, even over the average or with none known");
	check(smmDietAverageRule(milk, 2001, 5000, 0) == "drop" && smmDietAverageRule(milk, 2001, 5000, 2) == "owned", "milk of magnesium over 2,000: not bought, whatever the average");
	check(smmDietAverageRule($item[seal tooth], 1900, 500, 0) == "drop" && smmDietAverageRule($item[seal tooth], 1900, 0, 0) == "drop", "other items keep the average plus 10%");
	float none = kSmmDietHuge;
	check(smmDietBuyCap(milk, 900, 0, none, 0) == 2000 && smmDietBuyCap(milk, 900, 0, 3000, 2) == 1500 && smmDietBuyCap(milk, 900, 0, 0, 1) == 0,
		"milk of magnesium's buy ceiling is 2,000 within the budget");
	check(smmDietBuyCap($item[seal tooth], 200000, 216771.5, none, 0) == smmDietBuyCap(200000, 216771.5, none, 0), "other items keep their buy ceiling");
	check(smmDietItemPriceCap(milk, 100) == 2000 && smmDietItemPriceCap($item[seal tooth], 1000) == 1100, "the price cap by item");

	// spice melange: bought only when X > 5,900 and (price + fill) / adventures < 0.85 X
	check(smmDietMelangeBuyOk(100000, 20, 6000) && !smmDietMelangeBuyOk(103000, 20, 6000), "under 0.85 x X buys, over it does not");
	check(!smmDietMelangeBuyOk(1000, 20, 5900) && smmDietMelangeBuyOk(1000, 20, 5901), "X must be above 5,900");
	check(!smmDietMelangeBuyOk(1000, 0, 7000) && !smmDietMelangeBuyOk(1000, -3, 7000), "no extra adventures, no melange");
	check(melangeUnits(200000, -1.0, "spareNone") == 1, "without tailx the diet's own value decides, as before");
	check(melangeUnits(200000, 7500, "spareNone") == 1, "a costly melange under 0.85 x X is bought");
	check(melangeUnits(200000, 6000, "spareNone") == 0, "the same melange over 0.85 x X is not");
	check(melangeUnits(150000, 5901, "spareNone") == 1 && melangeUnits(150000, 5900, "spareNone") == 0, "a cheap melange still waits for X above 5,900");
	check(melangeUnits(200000, 0, "spareOneMelange") == 1, "an owned melange is used whatever X (D8)");
}

int fitDropRefreshCalls;
boolean refreshDropOneMallDrink(DietPlan plan) {
	fitDropRefreshCalls += 1;
	int [string] units = smmDietPlanUnits(plan);
	boolean dropped = false;
	int [int] keys;
	foreach c in dietConsumables keys[count(keys)] = c;
	for (int k = count(keys) - 1; k >= 0; k--) {
		int c = keys[k];
		DietItem e = dietConsumables[c];
		if (units[e.name] > 0 && !e.owned && e.name.starts_with("mall drink ")) {
			remove dietConsumables[c];
			dropped = true;
		}
	}
	return dropped;
}

int fitPriceBumpCalls;
boolean refreshShrinkLimitAtCap(DietPlan plan) {
	fitPriceBumpCalls += 1;
	if (fitPriceBumpCalls > kSmmDietPlanPasses + 1) {
		foreach c, e in dietConsumables if (e.name == "improved martini") e.limit = 1;
	}
	return true;
}
boolean refreshBumpPriceAtCap(DietPlan plan) {
	fitPriceBumpCalls += 1;
	int [string] units = smmDietPlanUnits(plan);
	if (fitPriceBumpCalls <= kSmmDietPlanPasses + 1) return true;
	foreach c, e in dietConsumables {
		if (units[e.name] > 0 && !e.owned && e.name == "price bump drink") {
			e.price = 50000.0;
			return true;
		}
	}
	return false;
}

void testFitPlanOwnedFallback() {
	// #722: room == 0 with >kSmmDietPlanPasses uncached mall items must restrict to owned immediately
	// without burning refresh passes or leaking an unverified fallback mall item.
	clear(dietConsumables);
	clear(testCustomSpares);
	testCustomSpares["owned drink"] = 2;
	for (int i = 1; i <= kSmmDietPlanPasses + 4; i++) {
		smmDietAdd(toy("mall drink " + i, 30.0 - 0.5 * i, "booze", 0, 1, 0, 1000));
	}
	smmDietAdd(toy("owned drink", 5.0, "booze", 0, 1, 0, 500));
	DietSettings s0 = toySettings(5000);
	s0.organs = dtoSize(0, 2, 0);
	s0.base = dtoSize(0, 2, 0);
	s0.overdrinkCandidates = false;
	s0.fillBase = true;
	s0.ode = false;
	fitDropRefreshCalls = 0;
	SmmDietFit f0 = smmDietFitPlan(smmDietPlanDay(s0, false), s0, false, 0.0, "refreshDropOneMallDrink", "spareCustom");
	int [string] u0 = smmDietPlanUnits(f0.plan);
	check(f0.ownedOnly && !f0.over && f0.toBuy == 0.0 && fitDropRefreshCalls == 0 && unitList(u0) == "owned drink=2 ",
		"room==0 restricts to owned immediately without refresh churn: ownedOnly=" + f0.ownedOnly + " calls=" + fitDropRefreshCalls + " units=" + unitList(u0));

	// #722: room > 0 with >kSmmDietPlanPasses uncached mall items dropped by cacheonly refresh must
	// fall back cleanly to owned-only at pass cap rather than exiting with an unrefreshed mall item.
	clear(dietConsumables);
	for (int i = 1; i <= kSmmDietPlanPasses + 4; i++) {
		smmDietAdd(toy("mall drink " + i, 30.0 - 0.5 * i, "booze", 0, 1, 0, 1000));
	}
	smmDietAdd(toy("owned drink", 5.0, "booze", 0, 1, 0, 500));
	DietSettings s1 = toySettings(5000);
	s1.organs = dtoSize(0, 2, 0);
	s1.base = dtoSize(0, 2, 0);
	s1.overdrinkCandidates = false;
	s1.fillBase = true;
	s1.ode = false;
	fitDropRefreshCalls = 0;
	SmmDietFit f1 = smmDietFitPlan(smmDietPlanDay(s1, false), s1, false, 100000.0, "refreshDropOneMallDrink", "spareCustom");
	int [string] u1 = smmDietPlanUnits(f1.plan);
	check(f1.ownedOnly && !f1.over && f1.toBuy == 0.0 && unitList(u1) == "owned drink=2 ",
		"unconverged cacheonly drops at pass cap fall back to owned-only: ownedOnly=" + f1.ownedOnly + " toBuy=" + f1.toBuy + " units=" + unitList(u1));

	// #722 pre-review P2: price-only refresh at pass cap pushing toBuy > room must recompute toBuy
	// and fall back to owned-only rather than returning a stale under-budget fit.
	clear(dietConsumables);
	smmDietAdd(toy("price bump drink", 20.0, "booze", 0, 1, 0, 1000));
	smmDietAdd(toy("owned drink", 5.0, "booze", 0, 1, 0, 500));
	DietSettings s2 = toySettings(5000);
	s2.organs = dtoSize(0, 2, 0);
	s2.base = dtoSize(0, 2, 0);
	s2.overdrinkCandidates = false;
	s2.fillBase = true;
	s2.ode = false;
	fitPriceBumpCalls = 0;
	SmmDietFit f2 = smmDietFitPlan(smmDietPlanDay(s2, false), s2, false, 5000.0, "refreshBumpPriceAtCap", "spareCustom");
	int [string] u2 = smmDietPlanUnits(f2.plan);
	check(f2.ownedOnly && !f2.over && f2.toBuy == 0.0 && unitList(u2) == "owned drink=2 ",
		"price-only refresh over room at pass cap falls back to owned-only: ownedOnly=" + f2.ownedOnly + " toBuy=" + f2.toBuy + " units=" + unitList(u2));
	// Same number of candidates, same price, but the chosen drink's available
	// quantity shrinks below the plan on the last allowed quote refresh.
	clear(dietConsumables);
	smmDietAdd(toy("improved martini", 20.0, "booze", 0, 1, 0, 1000));
	smmDietAdd(toy("owned drink", 5.0, "booze", 0, 1, 0, 500));
	fitPriceBumpCalls = 0;
	SmmDietFit f3 = smmDietFitPlan(smmDietPlanDay(s2, false), s2, false, 5000.0, "refreshShrinkLimitAtCap", "spareCustom");
	check(fitPriceBumpCalls == kSmmDietPlanPasses + 2 && f3.ownedOnly && !f3.over && f3.toBuy == 0.0
		&& unitList(smmDietPlanUnits(f3.plan)) == "owned drink=2 ", "last-pass limit shrink discards the stale two-drink purchase");
	clear(testCustomSpares);
}

int testGridSeenOffset;
int testGridSeenSynthOverride;
int testGridSeenMeatTurns;
int testGridSeenSynthTarget;
int testGridRefreshCalls;
boolean refreshCaptureSplitGlobals(DietPlan plan) {
	testGridRefreshCalls += 1;
	testGridSeenOffset = smmDietMeatOffsetNow;
	testGridSeenSynthOverride = smmDietSynthTargetOverride;
	testGridSeenMeatTurns = smmDietMeatEffectTurnsNow;
	testGridSeenSynthTarget = smmDietSynthTargetNow();
	return false;
}

void resetStillsuitTestState() {
	smmDietStillsuitTestInv = 0;
	smmDietStillsuitTestEq = 0;
	smmDietStillsuitTestSweat = 300;
	smmDietStillsuitTestInebriety = 5;
	smmDietStillsuitTestActiveFam = $familiar[Leprechaun];
	clear(smmDietStillsuitTestFamEquip);
	smmDietStillsuitTestUnequipFail = false;
	smmDietStillsuitTestRestoreFail = false;
	smmDietStillsuitTestDrinkFail = false;
	smmDietStillsuitTestUnequipCalls = 0;
	smmDietStillsuitTestRestoreCalls = 0;
	smmDietStillsuitTestDrinkCalls = 0;
}

void testStillsuitAndCrimboB0Isolation() {
	// #807 P1: stillsuit holder detection, inventory/active-familiar/terrarium handling, and restore in finally
	item [familiar] emptyFam;
	item [familiar] activeOnly = {$familiar[Leprechaun]: $item[tiny stillsuit]};
	item [familiar] terrariumHeld = {$familiar[Grey Goose]: $item[tiny stillsuit], $familiar[Leprechaun]: $item[amulet coin]};
	check(smmDietStillsuitReadyFrom(1, 0) && smmDietStillsuitReadyFrom(0, 1) && !smmDietStillsuitReadyFrom(0, 0),
		"#807 stillsuit ready requires inventory or active familiar");
	check(smmDietStillsuitHolderFrom(1, 0, $familiar[Leprechaun], terrariumHeld) == $familiar[none]
		&& smmDietStillsuitHolderFrom(0, 1, $familiar[Leprechaun], terrariumHeld) == $familiar[none],
		"#807 ready stillsuit in inventory or active familiar needs no terrarium unequip");
	check(smmDietStillsuitHolderFrom(0, 0, $familiar[Leprechaun], terrariumHeld) == $familiar[Grey Goose],
		"#807 inactive terrarium holder is detected for unequip");
	check(smmDietStillsuitHolderFrom(0, 0, $familiar[Leprechaun], activeOnly) == $familiar[none]
		&& smmDietStillsuitHolderFrom(0, 0, $familiar[Leprechaun], emptyFam) == $familiar[none],
		"#807 active familiar and absent/closet-only stillsuit return no terrarium holder");
	check(smmDietHaveStillsuitFrom(1, 0, $familiar[Leprechaun], emptyFam)
		&& smmDietHaveStillsuitFrom(0, 1, $familiar[Leprechaun], emptyFam)
		&& smmDietHaveStillsuitFrom(0, 0, $familiar[Leprechaun], terrariumHeld)
		&& !smmDietHaveStillsuitFrom(0, 0, $familiar[Leprechaun], emptyFam),
		"#807 smmDietHaveStillsuitFrom counts inventory, active familiar, and terrarium familiars only");

	boolean prevStillTest = smmDietStillsuitTestMode;
	smmDietStillsuitTestMode = true;
	try {
		// Case 1: inactive terrarium familiar holds tiny stillsuit -> unequip, drink, restore to original holder
		resetStillsuitTestState();
		smmDietStillsuitTestFamEquip[$familiar[Grey Goose]] = $item[tiny stillsuit];
		smmDietStillsuitTestFamEquip[$familiar[Leprechaun]] = $item[amulet coin];
		string [int] sLog;
		string err = smmDietDrinkStillsuitDistillate(sLog);
		check(err == "" && smmDietStillsuitTestUnequipCalls == 1 && smmDietStillsuitTestDrinkCalls == 1 && smmDietStillsuitTestRestoreCalls == 1
			&& smmDietStillsuitTestInebriety == 6 && smmDietStillsuitTestSweat == 0
			&& smmDietStillsuitTestInv == 0 && smmDietStillsuitTestFamEquip[$familiar[Grey Goose]] == $item[tiny stillsuit]
			&& smmDietStillsuitTestFamEquip[$familiar[Leprechaun]] == $item[amulet coin]
			&& smmDietStillsuitTestActiveFam == $familiar[Leprechaun] && count(sLog) == 0,
			"#807 terrarium stillsuit unequips, drinks, and restores without disturbing active familiar: err=" + err);

		// Case 2: already in inventory -> drinks directly without touching familiars
		resetStillsuitTestState();
		smmDietStillsuitTestInv = 1;
		clear(sLog);
		err = smmDietDrinkStillsuitDistillate(sLog);
		check(err == "" && smmDietStillsuitTestUnequipCalls == 0 && smmDietStillsuitTestDrinkCalls == 1 && smmDietStillsuitTestRestoreCalls == 0
			&& smmDietStillsuitTestInebriety == 6 && smmDietStillsuitTestInv == 1,
			"#807 inventory stillsuit drinks directly without equip calls");

		// Case 3: already equipped on active familiar -> drinks directly without touching familiars
		resetStillsuitTestState();
		smmDietStillsuitTestEq = 1;
		smmDietStillsuitTestFamEquip[$familiar[Leprechaun]] = $item[tiny stillsuit];
		clear(sLog);
		err = smmDietDrinkStillsuitDistillate(sLog);
		check(err == "" && smmDietStillsuitTestUnequipCalls == 0 && smmDietStillsuitTestDrinkCalls == 1 && smmDietStillsuitTestRestoreCalls == 0
			&& smmDietStillsuitTestInebriety == 6 && smmDietStillsuitTestEq == 1,
			"#807 active-familiar stillsuit drinks directly without unequip/restore");

		// Case 4: unequip fails -> returns error, never invokes drink or restore
		resetStillsuitTestState();
		smmDietStillsuitTestFamEquip[$familiar[Grey Goose]] = $item[tiny stillsuit];
		smmDietStillsuitTestUnequipFail = true;
		clear(sLog);
		err = smmDietDrinkStillsuitDistillate(sLog);
		check(err == "cannot unequip tiny stillsuit from Grey Goose"
			&& smmDietStillsuitTestUnequipCalls == 1 && smmDietStillsuitTestDrinkCalls == 0 && smmDietStillsuitTestRestoreCalls == 0
			&& smmDietStillsuitTestInebriety == 5 && smmDietStillsuitTestFamEquip[$familiar[Grey Goose]] == $item[tiny stillsuit],
			"#807 failed unequip aborts before drinking and preserves holder: err=" + err);

		// Case 5: drink fails after unequip -> finally STILL restores tiny stillsuit to holder
		resetStillsuitTestState();
		smmDietStillsuitTestFamEquip[$familiar[Grey Goose]] = $item[tiny stillsuit];
		smmDietStillsuitTestDrinkFail = true;
		clear(sLog);
		err = smmDietDrinkStillsuitDistillate(sLog);
		check(err == "stillsuit distillate failed"
			&& smmDietStillsuitTestUnequipCalls == 1 && smmDietStillsuitTestDrinkCalls == 1 && smmDietStillsuitTestRestoreCalls == 1
			&& smmDietStillsuitTestInebriety == 5 && smmDietStillsuitTestInv == 0
			&& smmDietStillsuitTestFamEquip[$familiar[Grey Goose]] == $item[tiny stillsuit],
			"#807 failed drink still restores tiny stillsuit in finally: err=" + err);

		// Case 6: restore fails after successful drink -> succeeds with warning, keeps stillsuit safely in inventory
		resetStillsuitTestState();
		smmDietStillsuitTestFamEquip[$familiar[Grey Goose]] = $item[tiny stillsuit];
		smmDietStillsuitTestRestoreFail = true;
		clear(sLog);
		err = smmDietDrinkStillsuitDistillate(sLog);
		check(err == "" && smmDietStillsuitTestInebriety == 6 && smmDietStillsuitTestInv == 1
			&& smmDietStillsuitTestRestoreCalls == 1 && count(sLog) == 1 && contains_text(sLog[0], "could not restore tiny stillsuit"),
			"#807 failed restore after drink logs warning and leaves stillsuit in inventory");

		// Case 7: low sweat or unavailable stillsuit (e.g. closet/storage only) -> refused before any equip/drink
		resetStillsuitTestState();
		smmDietStillsuitTestSweat = 9;
		smmDietStillsuitTestInv = 1;
		clear(sLog);
		check(smmDietDrinkStillsuitDistillate(sLog) == "stillsuit distillate not ready" && smmDietStillsuitTestDrinkCalls == 0,
			"#807 under 10 drams sweat refuses before drinking");
		resetStillsuitTestState();
		clear(sLog);
		check(!smmDietHaveStillsuit() && smmDietDrinkStillsuitDistillate(sLog) == "stillsuit distillate not ready"
			&& smmDietStillsuitTestUnequipCalls == 0 && smmDietStillsuitTestDrinkCalls == 0,
			"#807 absent/unusable stillsuit refuses without equip or drink");
	} finally {
		resetStillsuitTestState();
		smmDietStillsuitTestMode = prevStillTest;
	}

	// #807 P2: Crimbo diet grid B0 isolates split-day meatoffset / synthtarget / meatEffectTurns
	// while preserving them for C* candidates and post-grid scoring.
	{
		int prevMax = smmDietMaxEffectTurnsNow;
		int prevSynth = smmDietSynthTargetOverride;
		int prevMeatTurns = smmDietMeatEffectTurnsNow;
		int prevMeatOff = smmDietMeatOffsetNow;
		SmmDietPrice seeded = new SmmDietPrice();
		seeded.ok = true;
		seeded.price = 500;
		item muffin = $item[blueberry muffin];
		try {
			smmDietMaxEffectTurnsNow = 450;
			smmDietSynthTargetOverride = 120;
			smmDietMeatEffectTurnsNow = 120;
			smmDietMeatOffsetNow = 200;
			string [string] splitOpts = {"organs": "1,0,0", "synthtarget": "120", "meatoffset": "200", "meatdrop": "3.0"};
			string [string] bpSplit = smmDietBasePreviewOpts(splitOpts, 4500.0);
			check(!(bpSplit contains "synthtarget") && !(bpSplit contains "meatoffset") && !(bpSplit contains "meatdrop"),
				"#807 smmDietBasePreviewOpts strips split-day synthtarget/meatoffset/meatdrop");

			clear(smmDietPriceCache);
			smmDietPriceCache[muffin] = seeded;
			testGridRefreshCalls = 0;
			testGridSeenOffset = -1; testGridSeenSynthOverride = -1; testGridSeenMeatTurns = -1; testGridSeenSynthTarget = -1;
			SmmDietGridCandidatePlan b0 = smmDietPlanGridCandidate(0, splitOpts, 4500.0, 4500.0, false, false, false, kSmmDietHuge, "refreshCaptureSplitGlobals", "spareNone");
			int b0MuffinEff = -1;
			foreach ci, ce in dietConsumables if (ce.name == muffin.name) b0MuffinEff = ce.effectValue;
			check(testGridRefreshCalls > 0
				&& testGridSeenOffset == 0 && testGridSeenSynthOverride == 0 && testGridSeenMeatTurns == 0
				&& testGridSeenSynthTarget == kSmmDietSynthTargetTurns,
				"#807 B0 zeroes meatoffset/synthtarget/meatEffectTurns during planning: off=" + testGridSeenOffset + " syn=" + testGridSeenSynthOverride + " mt=" + testGridSeenMeatTurns + " tgt=" + testGridSeenSynthTarget);
			check(smmDietMeatOffsetNow == 200 && smmDietSynthTargetOverride == 120 && smmDietMeatEffectTurnsNow == 120,
				"#807 split-day globals restore immediately after B0 planning");
			// blueberry muffin grants 25t of All Blued Up (+60% Meat Drop plus HP/MP Regen).
			// Compute the non-Meat baseline value separately so assertions pin exact Meat Drop deltas.
			DietItem muffinNoMeat = smmDietNewItem(muffin.name);
			string [string] b0NoMeatOpts = {"value": "4500", "meatdrop": "0"};
			float [string] b0NoMeatRates = smmDietEffectRates(b0NoMeatOpts, 4500.0);
			smmDietEffectOf(muffin, b0NoMeatRates, muffinNoMeat, 450, 1, 0, 0);
			int nonMeatVal = muffinNoMeat.effectValue;
			check(b0MuffinEff == nonMeatVal + round(25.0 * 60.0 * 4.5),
				"#807 B0 values blueberry muffin Meat Drop at full 25 Barf turns (unpenalized by meatoffset=200): got " + b0MuffinEff + " want " + (nonMeatVal + round(25.0 * 60.0 * 4.5)));

			clear(smmDietPriceCache);
			smmDietPriceCache[muffin] = seeded;
			testGridRefreshCalls = 0;
			testGridSeenOffset = -1; testGridSeenSynthOverride = -1; testGridSeenMeatTurns = -1; testGridSeenSynthTarget = -1;
			SmmDietGridCandidatePlan c1 = smmDietPlanGridCandidate(1, splitOpts, 6000.0, 4500.0, false, false, false, kSmmDietHuge, "refreshCaptureSplitGlobals", "spareNone");
			int c1MuffinEff = -1;
			foreach ci, ce in dietConsumables if (ce.name == muffin.name) c1MuffinEff = ce.effectValue;
			check(testGridRefreshCalls > 0
				&& testGridSeenOffset == 200 && testGridSeenSynthOverride == 120 && testGridSeenMeatTurns == 120
				&& testGridSeenSynthTarget == 120,
				"#807 C* candidate keeps split-day meatoffset/synthtarget/meatEffectTurns intact");
			check(c1MuffinEff == nonMeatVal,
				"#807 C* candidate zeroes blueberry muffin Meat Drop when 25 turns expire inside meatoffset=200: got " + c1MuffinEff + " want " + nonMeatVal);

			// Also verify meatEffectTurns cap isolation when meatoffset == 0 and synthtarget == 10.
			smmDietSynthTargetOverride = 10;
			smmDietMeatEffectTurnsNow = 10;
			smmDietMeatOffsetNow = 0;
			string [string] capOpts = {"organs": "1,0,0", "synthtarget": "10", "meatoffset": "0"};
			clear(smmDietPriceCache);
			smmDietPriceCache[muffin] = seeded;
			SmmDietGridCandidatePlan b0Cap = smmDietPlanGridCandidate(0, capOpts, 4500.0, 4500.0, false, false, false, kSmmDietHuge, "", "spareNone");
			int b0CapEff = -1;
			foreach ci, ce in dietConsumables if (ce.name == muffin.name) b0CapEff = ce.effectValue;
			clear(smmDietPriceCache);
			smmDietPriceCache[muffin] = seeded;
			SmmDietGridCandidatePlan c1Cap = smmDietPlanGridCandidate(1, capOpts, 6000.0, 4500.0, false, false, false, kSmmDietHuge, "", "spareNone");
			int c1CapEff = -1;
			foreach ci, ce in dietConsumables if (ce.name == muffin.name) c1CapEff = ce.effectValue;
			check(b0CapEff == nonMeatVal + round(25.0 * 60.0 * 4.5) && c1CapEff == nonMeatVal + round(10.0 * 60.0 * 4.5)
				&& smmDietSynthTargetOverride == 10 && smmDietMeatEffectTurnsNow == 10 && smmDietMeatOffsetNow == 0,
				"#807 B0 ignores split-day meatEffectTurns=10 cap while C* enforces it and globals stay restored: b0=" + b0CapEff + " c1=" + c1CapEff);
		} finally {
			clear(smmDietPriceCache);
			smmDietMaxEffectTurnsNow = prevMax;
			smmDietSynthTargetOverride = prevSynth;
			smmDietMeatEffectTurnsNow = prevMeatTurns;
			smmDietMeatOffsetNow = prevMeatOff;
		}
	}
}

void resetAnapestsTestState() {
	clear(smmDietAnapestsTestTurns);
	clear(smmDietAnapestsTestShruggable);
	clear(smmDietAnapestsTestHasShruggable);
	smmDietAnapestsTestEncounter = false;
	smmDietAnapestsTestDryRun = false;
	smmDietAnapestsTestInv = 0;
	smmDietAnapestsTestAvail = 0;
	smmDietAnapestsTestSpare = 0;
	smmDietAnapestsTestProtectedCureAll = false;
	smmDietAnapestsTestFenced = false;
	smmDietAnapestsTestCanInteract = true;
	smmDietAnapestsTestAvg = 0.0;
	smmDietAnapestsTestMall = 0;
	smmDietAnapestsTestBudgetLeft = kSmmDietHuge;
	smmDietAnapestsTestMeat = 50000;
	smmDietAnapestsTestBuyFail = false;
	smmDietAnapestsTestUneffectFail = false;
	smmDietAnapestsTestUneffectCalls = 0;
	smmDietAnapestsTestRetrieveCalls = 0;
	smmDietAnapestsTestBuyCalls = 0;
	smmDietAnapestsTestLastBuyCap = 0;
	smmDietAnapestsTestBoughtSpend = 0;
}

void testAnapestsAndTextMangling() {
	// Identification of Just the Best Anapests and broader Alters Page Text consumables (#817)
	check(smmDietGrantsAnapests($item[groose grease])
		&& smmDietGrantsAnapests($item[green eggnog])
		&& smmDietGrantsAnapests($item[green hamhock]),
		"#817 smmDietGrantsAnapests detects groose grease, green eggnog, and green hamhock");
	check(!smmDietGrantsAnapests($item[toast])
		&& !smmDietGrantsAnapests($item[Sacramento wine])
		&& !smmDietGrantsAnapests($item[cheezburger])
		&& !smmDietGrantsAnapests($item[none]),
		"#817 smmDietGrantsAnapests rejects non-Anapests items");
	check(smmDietGrantsTextMangling($item[groose grease])
		&& smmDietGrantsTextMangling($item[green eggnog])
		&& smmDietGrantsTextMangling($item[green hamhock])
		&& smmDietGrantsTextMangling($item[cheezburger])
		&& !smmDietGrantsTextMangling($item[toast])
		&& !smmDietGrantsTextMangling($item[Sacramento wine]),
		"#817 smmDietGrantsTextMangling covers all Alters Page Text consumables");

	// KoLmafia confirms Just the Best Anapests is shruggable for free while Yes, Can Haz requires SGEEA
	check(is_shruggable($effect[Just the Best Anapests]) && !is_shruggable($effect[Yes, Can Haz]),
		"#817 Just the Best Anapests is free to shrug; Yes, Can Haz is non-shruggable");
	check(smmDietUneffectCommand($effect[Just the Best Anapests]) == "uneffect [" + to_int($effect[Just the Best Anapests]) + "]"
		&& smmDietUneffectCommand($effect[Yes, Can Haz]) == "uneffect [" + to_int($effect[Yes, Can Haz]) + "]"
		&& !contains_text(smmDietUneffectCommand($effect[Yes, Can Haz]), ",")
		&& smmDietUneffectCommand($effect[none]) == "",
		"#817 diet uneffect command uses unambiguous [effectId] (comma-safe for Yes, Can Haz)");
	check(smmDietTextManglingRemovalCostFrom(true, true, true, 1200) == 0
		&& smmDietTextManglingRemovalCostFrom(true, false, true, 1200) == 1200
		&& smmDietTextManglingRemovalCostFrom(true, false, true, 0) == kSmmDietAnapestsFallbackCost
		&& smmDietTextManglingRemovalCostFrom(true, false, false, 1200) == 0
		&& smmDietTextManglingRemovalCostFrom(false, false, true, 1200) == 0,
		"#817 pure removal cost helper charges SGEEA only for non-shruggable removable text-mangling effects");
	check(smmDietAnapestsRemovalCost($item[groose grease], 1200) == 0
		&& smmDietAnapestsRemovalCost($item[cheezburger], 1200) == 1200
		&& smmDietAnapestsRemovalCost($item[cheezburger], 0) == kSmmDietAnapestsFallbackCost
		&& smmDietAnapestsRemovalCost($item[toast], 1200) == 0,
		"#817 item removal cost is 0 for shruggable Anapests and SGEEA price (or fallback) for non-shruggable cheezburger");

	// Planning / valuation: non-shruggable text-mangling removal cost reduces net value so diet
	// picks it only when it still beats alternatives after paying for SGEEA, and negative bonusvalue
	// still allows phase-3 movement in smmDietSplitPhases.
	{
		clear(dietConsumables);
		DietItem burger = toy("cheezburger", 5, "food", 1, 0, 0, 5000);
		burger.bonusvalue = -to_float(smmDietTextManglingRemovalCost($item[cheezburger], 1200));
		DietItem alt = toy("plain 1-full", 5, "food", 1, 0, 0, 5500);
		smmDietAdd(burger);
		smmDietAdd(alt);
		DietSettings ps = toySettings(5000);
		ps.organs = dtoSize(1, 0, 0);
		ps.base = dtoSize(1, 0, 0);
		ps.overdrinkCandidates = false;
		DietResult r1 = smmDietOptimize(ps);
		check(count(r1.rows) == 1 && r1.rows[0].name == "plain 1-full",
			"#817 non-shruggable text-mangling item loses when itemPrice + SGEEA > alternative");

		// Lower cheezburger price to 4,000 (4,000 + 1,200 = 5,200 < 5,500): now it wins
		dietConsumables[0].price = 4000;
		DietResult r2 = smmDietOptimize(ps);
		check(count(r2.rows) == 1 && r2.rows[0].name == "cheezburger",
			"#817 non-shruggable text-mangling item wins when itemPrice + SGEEA < alternative");

		// Negative bonusvalue must still move to phase 3 when base stomach is smaller than geared stomach
		DietSettings psMove = toySettings(5000);
		psMove.organs = dtoSize(2, 0, 0);
		psMove.base = dtoSize(1, 0, 0);
		psMove.overdrinkCandidates = false;
		DietResult r3 = smmDietOptimize(psMove);
		int [int, int] parts = smmDietSplitPhases(r3.rows, psMove);
		check(count(r3.rows) == 1 && parts[0, 1] == 1 && parts[0, 3] == 1,
			"#817 negative bonusvalue removal penalty does not pin consumable to phase 1");
	}

	// Execution cleanup helper tests (shruggable, owned, retrieve, fenced, dry-run, over-cap, over-budget, affordable buy)
	boolean prevMode = smmDietAnapestsTestMode;
	smmDietAnapestsTestMode = true;
	try {
		// 1. Free shrug of Just the Best Anapests: succeeds even when buy-fenced with 0 SGEEAs and 0 budget
		resetAnapestsTestState();
		smmDietAnapestsTestTurns[$effect[Just the Best Anapests]] = 50;
		smmDietAnapestsTestFenced = true;
		smmDietAnapestsTestBudgetLeft = 0.0;
		smmDietAnapestsTestMeat = 0;
		check(smmDietClearTextManglingEffect($effect[Just the Best Anapests]) == ""
			&& smmDietAnapestsTestTurns[$effect[Just the Best Anapests]] == 0
			&& smmDietAnapestsTestUneffectCalls == 1 && smmDietAnapestsTestBuyCalls == 0,
			"#817 shruggable Just the Best Anapests clears for free even when fenced and with 0 SGEEAs");

		// 2. Non-shruggable with owned spare SGEEA in inventory: uses owned, 0 buys
		resetAnapestsTestState();
		smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] = 50;
		smmDietAnapestsTestInv = 1; smmDietAnapestsTestAvail = 1; smmDietAnapestsTestSpare = 1;
		smmDietAnapestsTestFenced = true;
		check(smmDietClearTextManglingEffect($effect[Yes, Can Haz]) == ""
			&& smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] == 0
			&& smmDietAnapestsTestInv == 0 && smmDietAnapestsTestUneffectCalls == 1 && smmDietAnapestsTestBuyCalls == 0,
			"#817 non-shruggable text-mangling uses owned spare SGEEA with zero buys");

		// 3. Non-shruggable with owned spare SGEEA in closet/storage: owned-only retrieve + uneffect, 0 buys
		resetAnapestsTestState();
		smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] = 50;
		smmDietAnapestsTestInv = 0; smmDietAnapestsTestAvail = 2; smmDietAnapestsTestSpare = 1;
		smmDietAnapestsTestFenced = true;
		check(smmDietClearTextManglingEffect($effect[Yes, Can Haz]) == ""
			&& smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] == 0
			&& smmDietAnapestsTestRetrieveCalls == 1 && smmDietAnapestsTestUneffectCalls == 1 && smmDietAnapestsTestBuyCalls == 0,
			"#817 non-shruggable text-mangling retrieves spare SGEEA without buying");

		// 4. Museum-protected inventory SGEEA (inv=1, spare=0) + buy-fenced: refuses cleanly
		resetAnapestsTestState();
		smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] = 50;
		smmDietAnapestsTestInv = 1; smmDietAnapestsTestAvail = 1; smmDietAnapestsTestSpare = 0;
		smmDietAnapestsTestFenced = true;
		check(smmDietClearTextManglingEffect($effect[Yes, Can Haz]) == "fenced"
			&& smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] == 50
			&& smmDietAnapestsTestBuyCalls == 0 && smmDietAnapestsTestUneffectCalls == 0,
			"#817 buy fence refuses SGEEA purchase and preserves Museum-reserved copy");

		// 5. Dry run refuses even shrugging and buying
		resetAnapestsTestState();
		smmDietAnapestsTestTurns[$effect[Just the Best Anapests]] = 50;
		smmDietAnapestsTestDryRun = true;
		check(smmDietClearTextManglingEffect($effect[Just the Best Anapests]) == "dry_run"
			&& smmDietAnapestsTestUneffectCalls == 0 && smmDietAnapestsTestBuyCalls == 0,
			"#817 dry run never shrugs or buys");

		// 6. Active combat/choice refuses without acting
		resetAnapestsTestState();
		smmDietAnapestsTestTurns[$effect[Just the Best Anapests]] = 50;
		smmDietAnapestsTestEncounter = true;
		check(smmDietClearTextManglingEffect($effect[Just the Best Anapests]) == "encounter"
			&& smmDietAnapestsTestUneffectCalls == 0 && smmDietAnapestsTestBuyCalls == 0,
			"#817 active encounter refuses without shrugging or buying");

		// 7. Intrinsic Alters Page Text (e.g. O Hai! at Integer.MAX_VALUE) refuses without buying
		resetAnapestsTestState();
		smmDietAnapestsTestTurns[$effect[O Hai!]] = 2147483647;
		smmDietAnapestsTestAvg = 1000.0; smmDietAnapestsTestMall = 1000;
		check(smmDietClearTextManglingEffect($effect[O Hai!]) == "unremovable"
			&& smmDietAnapestsTestBuyCalls == 0 && smmDietAnapestsTestUneffectCalls == 0,
			"#817 intrinsic Alters Page Text effect refuses without buying SGEEA");

		// 8. Non-shruggable unowned: unknown average, over price cap, over budget all refuse
		resetAnapestsTestState();
		smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] = 50;
		smmDietAnapestsTestAvg = 0.0; smmDietAnapestsTestMall = 1000;
		check(smmDietClearTextManglingEffect($effect[Yes, Can Haz]) == "unverified" && smmDietAnapestsTestBuyCalls == 0,
			"#817 unverified SGEEA average refuses buy");

		resetAnapestsTestState();
		smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] = 50;
		smmDietAnapestsTestAvg = 1000.0; smmDietAnapestsTestMall = 1101;
		check(smmDietClearTextManglingEffect($effect[Yes, Can Haz]) == "over_cap" && smmDietAnapestsTestBuyCalls == 0,
			"#817 SGEEA above smmPriceCap refuses buy");

		resetAnapestsTestState();
		smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] = 50;
		smmDietAnapestsTestAvg = 1000.0; smmDietAnapestsTestMall = 1000; smmDietAnapestsTestBudgetLeft = 999.0;
		check(smmDietClearTextManglingEffect($effect[Yes, Can Haz]) == "over_budget" && smmDietAnapestsTestBuyCalls == 0,
			"#817 SGEEA above remaining diet budget refuses buy");

		// 9. Non-shruggable unowned + affordable within price cap & budget: buys 1 at capped price, records spend, clears
		resetAnapestsTestState();
		smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] = 50;
		smmDietAnapestsTestAvg = 1000.0; smmDietAnapestsTestMall = 1050; smmDietAnapestsTestBudgetLeft = 1080.0; smmDietAnapestsTestMeat = 5000;
		check(smmDietClearTextManglingEffect($effect[Yes, Can Haz]) == ""
			&& smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] == 0
			&& smmDietAnapestsTestBuyCalls == 1 && smmDietAnapestsTestLastBuyCap == 1080
			&& smmDietAnapestsTestBoughtSpend == 1050 && smmDietAnapestsTestUneffectCalls == 1,
			"#817 affordable non-shruggable text-mangling buys 1 SGEEA within cap/budget, records spend, and clears");

		// 10. Museum-protected ancient cure-all blocks non-shruggable uneffect so it cannot be consumed
		resetAnapestsTestState();
		smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] = 50;
		smmDietAnapestsTestInv = 1; smmDietAnapestsTestAvail = 1; smmDietAnapestsTestSpare = 1;
		smmDietAnapestsTestProtectedCureAll = true;
		check(smmDietClearTextManglingEffect($effect[Yes, Can Haz]) == "cure_all_protected"
			&& smmDietAnapestsTestUneffectCalls == 0 && smmDietAnapestsTestBuyCalls == 0,
			"#817 Museum-protected ancient cure-all blocks non-shruggable uneffect");

		// 11. smmDietClearTextMangling clears both shruggable and non-shruggable active text-mangling effects
		resetAnapestsTestState();
		smmDietAnapestsTestTurns[$effect[Just the Best Anapests]] = 50;
		smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] = 20;
		smmDietAnapestsTestInv = 1; smmDietAnapestsTestAvail = 1; smmDietAnapestsTestSpare = 1;
		smmDietClearTextMangling();
		check(smmDietAnapestsTestTurns[$effect[Just the Best Anapests]] == 0
			&& smmDietAnapestsTestTurns[$effect[Yes, Can Haz]] == 0
			&& smmDietAnapestsTestUneffectCalls == 2 && smmDietAnapestsTestBuyCalls == 0,
			"#817 smmDietClearTextMangling clears all active text-mangling effects");
	} finally {
		resetAnapestsTestState();
		smmDietAnapestsTestMode = prevMode;
	}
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
	testFitPlanOwnedFallback();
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
	testCouncilFixes();
	testLastCallAndD8();
	testAlwaysNightcap();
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
	// #392 3.1
	check(smmDietStoreRowOkFrom("deviled ham",1,10)&&!smmDietStoreRowOkFrom("chicken vapor",1,10)&&!smmDietStoreRowOkFrom("familiar shackle",1,100)&&!smmDietStoreRowOkFrom("torment jacks",1,1)&&!smmDietStoreRowOkFrom("deviled ham",2,10),"sro");
	spS2("1:5000:3:20,x:1:1:0,2:0:4:0,3:9999999999:1:0,4:5000:1,5:5000:1:-1",true);
	check(count(smmDietStorePrice)==1&&smmDietStorePrice[to_item(1)]==5000&&smmDietStoreMax[to_item(1)]==3&&smmDietStoreKeep[to_item(1)]==20,"sp");
	spS2("1:5000:3:20",false);check(count(smmDietStorePrice)==0,"sp0");
	check(smmDietStoreAffordableFrom(35,12,10)==2&&smmDietStoreAffordableFrom(25,20,10)==0&&smmDietStoreAffordableFrom(5,30,10)==0&&smmDietStoreKeepFrom(35,35,0,0)==0&&smmDietStoreKeepFrom(35,20,0,0)==15&&smmDietStoreKeepFrom(35,35,10,0)==10&&smmDietStoreKeepFrom(35,20,5,30)==30,"sak");
	spS2("1:5000:3:0",true);check(smmDietStoreBuy(to_item(1),1)==0&&!smmDietStoreAcquire(to_item(1),99),"soff");
	{
	item sI=$item[seal tooth];string sE="20261221:1:1",sU="store_unavailable:"+sI.name;spS2(sI.to_int()+":5000:2:0",true);clear(dietConsumables);
	DietItem sD=toy(sI.name,10,"food",1,0,0,5000);smmDietAdd(sD);DietPlan sP=new DietPlan();sP.rows[0]=toyRow(sI.name);sP.rows[0].spec=dtoNewSpec(sD);sP.parts[0,3]=2;
	DietSettings sS=new DietSettings();smmDietStage2TestMode=true;smmDietStage2TestStoreBuyFn="stage2SimStoreBuy";
	clrS2Store();clear(smmDietStage2TestStoreAvail);clear(smmDietStage2TestTotal);clear(smmDietStage2TestInv);clear(smmDietStage2TestAvail);clear(smmDietStage2TestReserved);clear(testS2FillLimit);
	smmDietStage2TestStoreAvail[sI]=2;smmDietStage2TestReserved[sI]=4;s2Set(sI,4,4,4);
	smmDietStage2TestMeat=0;smmDietMeatAtStart=0;smmDietBudgetRoom=0.0;smmDietStage2TestSpLeft=3;smmDietStage2TestSpAccess=true;
	smmDietAdd(toy("toast",10,"food",1,0,0,5000));int [string] mU={sI.name:2,"toast":1};near(smmDietPlanPurchaseCost(mU,dietConsumables,"spareNone"),5000,"s0c");
	smmDietRestrictToOwned(dietConsumables,"spareNone");boolean hS=false,hC=false;foreach ci,ce in dietConsumables{if(ce.name==sI.name)hS=true;if(ce.name=="toast")hC=true;}
	check(hS&&!hC&&smmDietStoreUnfencedFrom(true,false)&&!smmDietStoreUnfencedFrom(true,true)&&!smmDietStoreUnfencedFrom(false,false)&&vptS2(sP,sS,0)=="","srm");
	smmDietStage2TestStoreAvail[sI]=1;check(vptS2(sP,sS,0)==sU,"stSh");
	smmDietStage2TestStoreAvail[sI]=2;testS2FillLimit[sI]=2;testS2InterruptOn=sI;
	SmmDietStage2Result rI=pS2(sP,sS,sE);
	SmmDietPendingReconcile rC=smmDietReconcilePendingBuyState(smmDietStage2TestProps[kSmmDietPendingBuyKey],sE,smmDietStage2TestTotal[sI],smmDietStage2TestMeat,smmDietS2FreshCredit(sE,sI),0,0);
	check(!rI.readyToConsume&&rI.error=="interrupted:"+sI.name&&rC.error==""&&rC.targetCredit==2&&rC.targetSpent==0&&rC.targetBought==0,"s2ir");
	clrS2Store();s2Set(sI,4,0,4);testS2FillLimit[sI]=2;testS2InterruptOn=$item[none];
	SmmDietStage2Result rO=pS2(sP,sS,sE);
	check(rO.readyToConsume&&rO.error==""&&rO.recordedSpent==0&&smmDietStage2TestProps[kSmmDietPendingBuyKey]==""&&smmDietS2FreshCredit(sE,sI)==2,"s2ok");
	clear(testCustomSpares);spS2("",true);smmDietParseStoreOnly(sI.to_int().to_string(),true);clear(smmDietPriceCache);
	check(!smmDietPriceOf(sI,true).ok&&vptS2(sP,sS,100000)==sU,"soT");
	clrS2Store();smmDietStage2TestMeat=100000;smmDietMeatAtStart=100000;smmDietBudgetRoom=100000.0;
	SmmDietStage2Result rB=pS2(sP,sS,sE);
	check(!rB.readyToConsume&&rB.error==sU&&testS2BuyCalls[sI]==0&&!smmDietAcquire(sI.name,99,10000),"soS2");
	smmDietStage2TestStoreBuyFn="";clear(smmDietStage2TestStoreAvail);smmDietStage2TestMode=false;
	}
	item gM=$item[meat stack],gT=$item[toast],gR=$item[martini];int [item] gQ={gT:2,gR:2},gP={gT:10,gR:10},gA={gM:30};item [item] gG={gT:gM,gR:gM};
	boolean sg0=!smmDietStoreGroupAffordableFrom(gQ,gG,gP,gA);gA[gM]=40;boolean sg1=smmDietStoreGroupAffordableFrom(gQ,gG,gP,gA);
	DietItem [int] shC={0:toy("toast",12,"food",1,0,0,5000),1:toy("martini",8,"booze",0,1,0,5000)};shC[0].limit=3;shC[1].limit=3;
	int [string] shU={"toast":2,"martini":2};gA[gM]=30;boolean ssc=smmDietResolveSharedStoreShortageFrom(shU,shC,"spareNone",gG,gP,gA)&&shC[0].limit==2&&shC[1].limit==1;
	smmDietParseStorePrices("");
	check(smmDietStoreWantFrom(3,5,2,false)==2&&smmDietStoreWantFrom(3,5,2,true)==0&&smmDietStoreWantFrom(2,5,2,true)==2&&sg0&&sg1&&ssc&&count(smmDietStorePrice)==0&&count(smmDietStoreOnly)==0,"sw");
	// E5-B2 + K6-N2 (PR 4b): pending gem quarantine keeps ok=true and sets avail=0 in smmDietStoreGemInfoNow
	{
		item drink = "virgin sex on the beach".to_item();
		item ame = "Hell amethyst".to_item();
		item sap = "Hell sapphire".to_item();
		if (drink != $item[none] && drink.name == "virgin sex on the beach" && ame != $item[none] && ame.name == "Hell amethyst") {
			smmMuseumTestMode = true;
			try {
				smmMuseumTestSettings[kSmmPXGemPendingKey] = smmPXGemPendingFormat("20261228:1:1", 1798, "Hell amethyst", "amethyst", 660000, 0, 1000, 500000, "", 0, 0, "");
				SmmDietStoreGem blockedInfo = smmDietStoreGemInfoNow(drink, false);
				check(blockedInfo.ok && blockedInfo.gem == ame && blockedInfo.avail == 0,
					"pending Hell amethyst keeps ok=true and sets avail=0 for virgin sex on the beach: ok=" + blockedInfo.ok + " gem=" + blockedInfo.gem + " avail=" + blockedInfo.avail);
				check(smmDietStoreBuyableNow(drink) == 0, "pending Hell amethyst yields 0 buyable virgin sex on the beach");
				smmMuseumTestSettings[kSmmPXGemPendingKey] = smmPXGemPendingFormat("20261228:1:1", 1794, "Hell sapphire", "sapphire", 872000, 0, 1000, 500000, "", 0, 0, "");
				SmmDietStoreGem otherInfo = smmDietStoreGemInfoNow(drink, false);
				check(otherInfo.ok && otherInfo.gem == ame && !smmPXGemPendingBlocksItem(smmMuseumTestedSetting(kSmmPXGemPendingKey), ame.name),
					"pending Hell sapphire does not block Hell amethyst diet items");
				if (sap != $item[none]) check(smmPXGemPendingBlocksItem(smmMuseumTestedSetting(kSmmPXGemPendingKey), sap.name), "pending Hell sapphire blocks Hell sapphire");
			} finally {
				clear(smmMuseumTestSettings);
				smmMuseumTestMode = false;
			}
		}
	}
	// #796: Stage 1 diet optimizations (sausage casing top-1 relax, effect turn capping, Tiny Stillsuit distillate)
	{
		// Sausage casing tiers: below top 1 stays at spare, top 1 relaxes up to daily cap, top 1 + 50% removes cap.
		check(smmDietSausageCasingsUsable(200, 0, 23, "full") == 0
			&& smmDietSausageCasingsUsable(200, 4, 23, "full") == 4
			&& smmDietSausageCasingsUsable(200, 0, 23, "relax") == 23
			&& smmDietSausageCasingsUsable(10, 0, 23, "relax") == 10
			&& smmDietSausageCasingsUsable(200, 0, 23, "remove") == 200,
			"#796 sausage casing relaxation honors full / relax (daily cap) / remove tiers");

		// Effect turn capping: pure-effect copy cap and stackable amortization prevent unbounded phantom turns.
		check(smmDietCappedEffectTurns(50, 0, 450) == 50
			&& smmDietCappedEffectTurns(50, 430, 450) == 20
			&& smmDietCappedEffectTurns(50, 450, 450) == 0
			&& smmDietCappedEffectTurns(50, 500, 0) == 50,
			"#796 single-copy effect turns cap at remaining horizon");
		check(smmDietPureEffectCopyCap(50, 0, 450) == 9
			&& smmDietPureEffectCopyCap(50, 410, 450) == 1
			&& smmDietPureEffectCopyCap(50, 450, 450) == 0
			&& smmDietPureEffectCopyCap(50, 0, 0) == -1,
			"#796 pure-effect copy cap bounds copies to remaining effect horizon");
		near(smmDietAmortizedEffectTurns(50, 0, 450, 19), 450.0 / 19.0, "#796 stackable adventure+effect turns amortize across organ capacity");
		near(smmDietAmortizedEffectTurns(50, 0, 450, 5), 50.0, "#796 small stacks inside horizon keep full turns");
		DietItem uncappedWine = smmDietNewItem("Sacramento wine");
		DietItem cappedWine = smmDietNewItem("Sacramento wine");
		float [string] testRates = {"Item Drop": 0.5};
		check(smmDietEffectOf($item[Sacramento wine], testRates, uncappedWine)
			&& uncappedWine.effectValue == 1250
			&& smmDietEffectOf($item[Sacramento wine], testRates, cappedWine, 450, 19)
			&& cappedWine.effectRawTurns == 50
			&& cappedWine.effectValue < uncappedWine.effectValue
			&& cappedWine.effectValue * 19 <= 450 * 25 + 20,
			"#796 smmDietEffectOf caps stackable Sacramento wine effect value to horizon and preserves effectRawTurns");
		// P2-3: smmDietPlanNonAdvBenefit uses effectRawTurns with cumulative cap (no double-discount on small stacks)
		{
			int prevMax = smmDietMaxEffectTurnsNow;
			int prevMeat = smmDietMeatEffectTurnsNow;
			int prevOff = smmDietMeatOffsetNow;
			smmDietMaxEffectTurnsNow = 450; smmDietMeatEffectTurnsNow = 0; smmDietMeatOffsetNow = 0;
			int wSpec = dtoNewSpec(cappedWine);
			DietPlan wp2 = new DietPlan(); wp2.rows[0] = toyRow("Sacramento wine"); wp2.rows[0].spec = wSpec; wp2.rows[0].amount = 2; wp2.parts[0, 1] = 2;
			near(smmDietPlanNonAdvBenefit(wp2, 4, testRates, 0.0, 0.0, 4500.0), 2500.0, "#796 P2-3 2 wines credit full 100 turns without double-discounting");
			DietPlan wp20 = new DietPlan(); wp20.rows[0] = toyRow("Sacramento wine"); wp20.rows[0].spec = wSpec; wp20.rows[0].amount = 20; wp20.parts[0, 1] = 20;
			near(smmDietPlanNonAdvBenefit(wp20, 4, testRates, 0.0, 0.0, 4500.0), 11250.0, "#796 P2-3 20 wines still cap cumulatively at 450 turns");
			// P2-2 + offset timing: split-day Meat Drop horizon & labyrinth offset exclude turns that expire before Barf starts
			float [string] meatRates = {"Meat Drop": 3.0};
			DietItem meatFull = smmDietNewItem("meat pie");
			check(smmDietEffectiveHorizon(450, 30) == 30 && smmDietEffectiveHorizon(450, 0) == 450 && smmDietEffectiveHorizon(0, 30) == 30,
				"#796 P2-2 smmDietEffectiveHorizon bounds split-day Meat Drop horizon");
			check(smmDietOffsetWindowTurns(50, 0, 180, 410) == 0
				&& smmDietOffsetWindowTurns(250, 0, 180, 410) == 70
				&& smmDietOffsetWindowTurns(420, 0, 180, 410) == 230
				&& smmDietOffsetWindowTurns(50, 180, 180, 410) == 50,
				"#796 split-day meatoffset credits only turns surviving past pending labyrinth turns");
			near(smmDietSynthGreedCastValue(14, 0, 180, 410, 3.0), round(230.0 * 900.0 / 14.0),
				"#796 Synthesis: Greed per-cast value discounts pending labyrinth turns");
			near(smmDietSynthGreedCastValue(6, 0, 200, 410, 3.0), 0.0,
				"#796 Synthesis: Greed casts that expire before Barf starts have 0 value");
			// Codex P2: capping a Greed pair below meatoffset revalues and drops unprofitable casts
			{
				DietItem [int] sc;
				DietItem sg = smmDietNewItem(kSmmDietSynthGreedName);
				sg.synthA = "toast"; sg.synthB = "toast"; sg.limit = 6; sg.price = 1000;
				sg.effectValue = 14786; sg.effectvalue = 14786;
				sc[0] = sg;
				check(smmDietSyncSynthOffsetValue(sc, 3.0, 0, 180, 410) && count(sc) == 0,
					"#796 Codex P2 6 casts with meatoffset=180 expire before Barf and are dropped");
				sg.limit = 10; sg.price = 1000; sg.effectValue = 14786; sg.effectvalue = 14786;
				sc[0] = sg;
				check(smmDietSyncSynthOffsetValue(sc, 3.0, 0, 180, 410) && count(sc) == 1
					&& sc[0].effectValue == round(120.0 * 900.0 / 10.0),
					"#796 Codex P2 10 casts with meatoffset=180 revalue to 120 Barf turns / 10 casts");
			}
			meatFull.effectName = "Polka of Plenty"; meatFull.effectTurns = 50; meatFull.effectRawTurns = 50;
			int mSpec = dtoNewSpec(meatFull);
			DietPlan mp = new DietPlan(); mp.rows[0] = toyRow("meat pie"); mp.rows[0].spec = mSpec; mp.rows[0].amount = 5; mp.parts[0, 1] = 5;
			smmDietMeatEffectTurnsNow = 30; smmDietMeatOffsetNow = 0;
			near(smmDietPlanNonAdvBenefit(mp, 4, meatRates, 0.0, 0.0, 4500.0), 30.0 * numeric_modifier($effect[Polka of Plenty], "Meat Drop") * 3.0,
				"#796 P2-2 split-day Meat Drop benefit caps at 30 Barf turns instead of 250");
			smmDietMeatEffectTurnsNow = 410; smmDietMeatOffsetNow = 200;
			near(smmDietPlanNonAdvBenefit(mp, 4, meatRates, 0.0, 0.0, 4500.0), 50.0 * numeric_modifier($effect[Polka of Plenty], "Meat Drop") * 3.0,
				"#796 split-day Meat Drop benefit with meatoffset=200 credits only the 50 turns past offset (250 - 200)");
			smmDietMaxEffectTurnsNow = prevMax; smmDietMeatEffectTurnsNow = prevMeat; smmDietMeatOffsetNow = prevOff;
		}

		// Tiny Stillsuit distillate: round(sweat^0.4), unboosted 1-drunk booze, 0 cash, skipped by Ode/mime/Yeti/overdrink.
		check(smmDietStillsuitAdventures(9) == 0
			&& smmDietStillsuitAdventures(10) == 3
			&& smmDietStillsuitAdventures(250) == 9
			&& smmDietStillsuitAdventures(450) == 12
			&& smmDietStillsuitAdventures(672) == 14,
			"#796 stillsuit distillate adventure formula matches KoLmafia");
		check(!smmDietStillsuitAvailable(false, 500, 250, true)
			&& !smmDietStillsuitAvailable(true, 200, 250, true)
			&& !smmDietStillsuitAvailable(true, 500, 250, false)
			&& smmDietStillsuitAvailable(true, 450, 250, true),
			"#796 stillsuit availability requires ownership, can_drink, and min sweat");
		clear(dietConsumables);
		DietItem dist = smmDietNewItem(kSmmDietStillsuitName);
		check(smmDietStillsuitEntry(dist, true, 450, 250, true) && dist.noBoost && dist.owned && dist.free == 1 && dist.size[1] == 1 && dist.advmax == 12,
			"#796 stillsuit entry builds 1-drunk unboosted free booze");
		smmDietAdd(dist);
		smmDietAdd(toy("perfect dark and stormy", 6, "booze", 0, 1, 0, 3000));
		DietSettings ss = new DietSettings();
		ss.advValue = 4500; ss.organs = dtoSize(0, 2, 0); ss.base = dtoSize(0, 2, 0);
		ss.ode = true; ss.mime = true; ss.overdrinkCandidates = true;
		DietResult sr = smmDietOptimize(ss);
		boolean sawDist = false; boolean distUnboosted = false; boolean distOverdrink = false;
		foreach ri, r in sr.rows if (r.name == kSmmDietStillsuitName) {
			sawDist = true;
			distUnboosted = !r.mime && smmDietAbs(r.turns - 12.0) < 0.01;
		}
		foreach oi, od in sr.overdrinks if (od.name == kSmmDietStillsuitName) distOverdrink = true;
		check(sawDist && distUnboosted && !distOverdrink,
			"#796 optimizer picks stillsuit distillate unboosted (no Ode/mime) and excludes it from overdrinks");
		DietPlan sp = smmDietLatePlan(sr, ss, false, true, 0.0);
		int [item] needBuyStill = smmDietTerminalNeedBuy(sp, 2, "spareNone");
		check(!(smmDietPlanUnitsForPhase(sp, 2) contains kSmmDietStillsuitName)
			&& smmDietVerifyOwnedSpares(sp, ss, 2, "spareNone") == ""
			&& !(needBuyStill contains $item[none]) && !(needBuyStill contains $item[tiny stillsuit]),
			"#796 stillsuit distillate requires no mall buy or inventory spare");
		SmmDietStep [int] yetiSteps;
		foreach ri, r in sp.rows {
			SmmDietStep ys = new SmmDietStep(); ys.row = r; ys.stage = 1; ys.order = smmDietOrderOf(r);
			yetiSteps[count(yetiSteps)] = ys;
		}
		check(smmDietBestYetiDrink(yetiSteps) != kSmmDietStillsuitName, "#796 Cooler Yeti ignores unboosted stillsuit distillate");
	}
	testStillsuitAndCrimboB0Isolation();
	testAnapestsAndTextMangling();
	// #822: temporary X tattoos guard, Gluttony Enthusiast (+1 fullness on size-5+ food),
	// Cooler Yeti nightcap deferral/doubling, and cuppa Voraci tea in D8 stock.
	{
		check(!smmDietXTattooEligible(0, 0, true, 14) && !smmDietXTattooEligible(1, 0, false, 0)
			&& !smmDietXTattooEligible(0, 10, false, 0) && smmDietXTattooEligible(0, 0, false, 0)
			&& smmDietXTattooEligible(0, 0, true, 0),
			"#822 temporary X tattoos is only eligible on sober non-drinking days without Straight-Edgy");
		check(smmDietD8Copies($item[cuppa Voraci tea], 1) == 1 && smmDietD8Copies($item[cuppa Voraci tea], 3) == 1,
			"#822 cuppa Voraci tea is included in D8 stock (1 owned copy usable)");
		check(smmDietGluttonyAvailableFrom(true, "", "20270102")
			&& !smmDietGluttonyAvailableFrom(true, "20270102", "20270102")
			&& smmDietGluttonyAvailableFrom(true, "20270101", "20270102")
			&& !smmDietGluttonyAvailableFrom(false, "", "20270102")
			&& !smmDietGluttonyAvailableFrom(true, "", ""),
			"#822 Gluttony Enthusiast availability is keyed per calendar day (same-day Leg 2 stays used)");
		// Gluttony Enthusiast DP: 15-fullness stomach fits 1 size-5 food (recovering 1 fullness) + 11 size-1 foods = 16 gross fullness
		clear(dietConsumables);
		smmDietAdd(toy("water log", 32.5, "food", 5, 0, 0, 35000));
		smmDietAdd(toy("jumping horseradish", 5.5, "food", 1, 0, 0, 700));
		DietSettings gs = new DietSettings();
		gs.advValue = 6000; gs.organs = dtoSize(15, 0, 0); gs.base = dtoSize(15, 0, 0); gs.gluttonyMinSize = 5;
		DietResult gr = smmDietOptimize(gs);
		int waterLogs = 0; int horseradishes = 0;
		foreach ri, r in gr.rows {
			if (r.name == "water log") waterLogs += r.amount;
			if (r.name == "jumping horseradish") horseradishes += r.amount;
		}
		check(waterLogs >= 1 && waterLogs * 5 + horseradishes == 16,
			"#822 Gluttony Enthusiast packs 16 gross fullness into 15-capacity stomach (got " + waterLogs + "x5 + " + horseradishes + "x1)");
		int [int, int] gParts = smmDietSplitPhases(gr.rows, gs);
		int p1Full = 0;
		foreach ri, r in gr.rows p1Full += gParts[ri, 1] * smmDietUnitSize(r)[0];
		check(p1Full == 16, "#822 smmDietSplitPhases keeps all 16 Gluttony-refunded gross fullness in phase 1 (got " + p1Full + ")");
		// Cannot eat a size-5 food into 4 remaining fullness even with Gluttony available
		gs.organs = dtoSize(4, 0, 0); gs.base = dtoSize(4, 0, 0);
		DietResult gr4 = smmDietOptimize(gs);
		int wl4 = 0;
		foreach ri, r in gr4.rows if (r.name == "water log") wl4 += r.amount;
		check(wl4 == 0, "#822 Gluttony Enthusiast never schedules a size-5 food into 4 remaining fullness");
		// Cooler Yeti nightcap deferral & selection (including stage-3 non-nightcap exclusion parity)
		check(smmDietShouldDeferYetiToNightcap(false, 8.0, 40.0)
			&& !smmDietShouldDeferYetiToNightcap(true, 8.0, 40.0)
			&& !smmDietShouldDeferYetiToNightcap(false, 40.0, 20.0),
			"#822 Cooler Yeti defers to nightcap on early pass when nightcap base adv exceeds early drink");
		clear(dietConsumables);
		smmDietAdd(toy("Sacramento wine", 8, "booze", 0, 1, 0, 700));
		smmDietAdd(toy("emergency margarita", 40, "booze", 0, 10, 0, 85000));
		DietSettings ys = new DietSettings();
		ys.advValue = 6000; ys.organs = dtoSize(0, 1, 0); ys.base = dtoSize(0, 1, 0);
		ys.ode = true; ys.overdrinkCandidates = true;
		DietResult yr = smmDietOptimize(ys);
		DietPlan yp = smmDietLatePlan(yr, ys, true, true, 0.0);
		SmmDietStep [int] ySteps;
		foreach ri, r in yp.rows {
			SmmDietStep st = new SmmDietStep(); st.row = r; st.stage = r.isNightcap ? 4 : 1; st.order = smmDietOrderOf(r);
			ySteps[count(ySteps)] = st;
		}
		// Inject a stage-3 non-nightcap drink with higher base adv (55) to verify selection skips stage-3 non-nightcap
		DietItem bItem = toy("bucket of wine", 55, "booze", 0, 10, 0, 15000);
		int bSid = dtoNewSpec(bItem);
		DietRow bRow = new DietRow(); bRow.name = "bucket of wine"; bRow.spec = bSid; bRow.amount = 1; bRow.isNightcap = false;
		SmmDietStep s3 = new SmmDietStep(); s3.row = bRow; s3.stage = 3; s3.order = 5;
		ySteps[count(ySteps)] = s3;
		check(smmDietBestYetiDrink(ySteps, true) == "emergency margarita" && smmDietAbs(smmDietBestYetiDrinkAdv(ySteps, true) - 40.0) < 0.01,
			"#822 Cooler Yeti skips stage-3 non-nightcap drink and selects nightcap emergency margarita (+40 base adv)");
		// Early non-target drink before target drink must NOT consume Yeti or block target drink; deferred nightcap blocks effect fallback
		check(smmDietYetiActionFrom("booze", false, 1, false, "Sacramento wine", "emergency margarita", false, false, false, "", 0, 100) == ""
			&& smmDietYetiActionFrom("booze", false, 4, true, "emergency margarita", "emergency margarita", false, false, false, "", 0, 100) == "target"
			&& smmDietYetiActionFrom("booze", false, 4, true, "emergency margarita", "emergency margarita", false, true, false, "", 0, 100) == ""
			&& smmDietYetiActionFrom("booze", false, 1, false, "Sacramento wine", "", true, false, false, "", 0, 100) == ""
			&& smmDietYetiActionFrom("booze", false, 1, false, "Sacramento wine", "", false, false, false, "", 0, 100) == "effect"
			&& smmDietYetiActionFrom("booze", false, 1, false, "Sacramento wine", "", false, false, true, "", 0, 100) == "",
			"#822 Cooler Yeti action guard never lets early non-target drink or deferral shadow target drink");
	}
	if (failures == 0) print("PASS smmDietTest: " + checks + " checks");
	else print("FAILED smmDietTest: " + failures + " of " + checks + " checks", "red");
}
