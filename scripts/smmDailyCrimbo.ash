// smmDaily during Crimbo 2026 (Crimbo Island, the Endless Hell Labyrinth).
// See docs/daily-script.md.
//
// What is known on 2026-12-16 (event day 2; wiki, forum thread 256172,
// KoLmafia r29526 data, Tquilla's session log):
// - The labyrinth (crimbo26.php) is a JavaScript map: a turn there is
//   crimbo26.php?action=adventure&pos=X,Y on a room the player picks from
//   compressed map chunks. KoLmafia has no support for it yet and nobody has
//   published drop rates, gems a turn or Meat a turn, so this task spends no
//   turns there.
// - A Demonic Store (shop crimbo26) sells chicken vapor for 10 Hell rubies:
//   +5 adventures, once a day (KoLmafia: _chickenVaporUsed). It is worth
//   5 x valueOfAdventure, so the task gets one the cheapest way (an owned
//   spare copy, 10 owned spare rubies, or the mall at the price cap) when that
//   costs less, and uses it.
// - Grimoire of Wrath teaches Wrath Enthusiast (an instakill that gives
//   Everything Looks Red). A copy above the Museum target sells for tens of
//   millions, so a spare copy is read only when ask.crimbo got a yes today
//   (_smm.daily.crimboGrimoiresOk); the default answer is no.
// - Shards of Helletite are untradeable Museum items that merge into Abuela's
//   chrysalis when you visit it (place.php?whichplace=crimbo26&action=
//   crimbo26_chrysalis1). Nothing here goes there.
//
// The item names are looked up at run time: the KoLmafia that the offline
// tests use predates Crimbo 2026.

import <smmUtils.ash>
import <smmValue.ash>
import <smmDailyCore.ash>
import <smmSpend.ash>
import <smmMuseumPolicy.ash>
import <smmPricegun.ash>
import <smmConfirm.ash>

boolean smmDCSettings =
	smmDDeclare("crimboVapor", "true", "during and after Crimbo 2026, get and use one chicken vapor a day (+5 adventures) when it costs less than 5 x valueOfAdventure")
	&& smmDDeclare("crimboGrimoires", "true", "ask at the start of the run (default no) whether to read an owned spare Crimbo 2026 sin grimoire (Grimoire of Wrath); false never asks or reads")
	&& smmDDeclare("crimboShop", "true", "Crimbo 2026: buy the 1-gem items at A Demonic Store with spare gems (missing gems from the mall at the price cap), and chicken vapor with spare rubies, within the daily sales caps")
	&& smmDDeclare("crimboStore", "true", "Crimbo 2026: put Crimbo items in the Display Case up to the Museum target and list spare copies in the store within the daily sales caps");

string kSmmDCVaporKey = "_smm.daily.crimboVapor";
string kSmmDCGrimoiresOkKey = "_smm.daily.crimboGrimoiresOk";
string kSmmDCAskedKey = "_smm.daily.crimboAsked";
string kSmmDCTrialKey = "_smm.daily.crimboTrial";
int kSmmDCVaporAdventures = 5;
int kSmmDCRubiesPerVapor = 10;

// ---------------------------------------------------------------------------
// Pure parts, tested offline

// The cheapest way to a chicken vapor, "" when none costs less than the
// adventures it gives. costs: way -> Meat, a negative cost is a way that is
// not available.
string smmDCVaporWay(float [string] costs, int turnValue) {
	float worth = kSmmDCVaporAdventures * max(0, turnValue);
	string best = "";
	float bestCost = worth;
	// a fixed order, so a tie keeps what is owned before buying
	foreach i, way in split_string("owned,rubies,mall", ",") {
		if (!(costs contains way)) continue;
		float cost = costs[way];
		if (cost < 0 || cost >= bestCost) continue;
		best = way;
		bestCost = cost;
	}
	return best;
}

// Why no vapor today, "" when one should be used.
string smmDCVaporBlock(boolean known, boolean on, boolean used, boolean usedHere) {
	if (!known) return "this KoLmafia does not know chicken vapor (update it)";
	if (!on) return "smm.daily.crimboVapor is false";
	if (used || usedHere) return "chicken vapor already used today";
	return "";
}

// Sin grimoire -> the skill it teaches. Only Wrath is known (2026-12-16);
// the others' names are guesses and are skipped until KoLmafia knows them.
string [string] smmDCGrimoires() {
	string [string] books;
	foreach i, sin in split_string("Wrath,Greed,Lust,Pride,Sloth,Envy,Gluttony", ",")
		books["Grimoire of " + sin] = sin + " Enthusiast";
	return books;
}

// Why a grimoire is not read, "" when it is.
string smmDCGrimoireBlock(boolean known, boolean haveSkill, int owned, int spare) {
	if (!known) return "not known to this KoLmafia";
	if (haveSkill) return "skill already known";
	if (owned <= 0) return "none owned";
	if (spare <= 0) return "every copy is kept for the Museum";
	return "";
}

// ---------------------------------------------------------------------------
// The game reads

// Exact names only: to_item and to_skill match fuzzily, and some of these
// names are guesses or newer than the KoLmafia that runs them.
item smmDCItem(string name) {
	item it = name.to_item();
	return it != $item[none] && it.name.to_lower_case() == name.to_lower_case() ? it : $item[none];
}
skill smmDCSkill(string name) {
	skill sk = name.to_skill();
	return sk != $skill[none] && sk.name.to_lower_case() == name.to_lower_case() ? sk : $skill[none];
}

int smmDCTurnValue() {
	int voa = get_property("valueOfAdventure").to_int();
	return voa > 0 ? voa : kTurnValue;
}

// A Demonic Store's rows today (one request, only when it is needed).
boolean smmDCShopSellsVapor() {
	string page = visit_url("shop.php?whichshop=crimbo26");
	return page.contains_text("chicken vapor");
}

float [string] smmDCVaporCosts(item vapor, item ruby) {
	float [string] costs;
	// spare copies count only in inventory: the shop and use() take them from there
	costs["owned"] = item_amount(vapor) > 0 && smmMuseumSpareCopies(vapor) > 0 ? smmMuseumOwnedValue(vapor, 1) : -1;
	costs["rubies"] = (ruby != $item[none] && item_amount(ruby) >= kSmmDCRubiesPerVapor && smmMuseumSpareCopies(ruby) >= kSmmDCRubiesPerVapor)
		? smmMuseumOwnedValue(ruby, kSmmDCRubiesPerVapor) : -1;
	float average = smmSpendAveragePrice(vapor);
	costs["mall"] = average > 0 ? smmPriceCap(average) : -1;
	return costs;
}

string smmDCVaporReady() {
	item vapor = smmDCItem("chicken vapor");
	return smmDCVaporBlock(vapor != $item[none], smmDSettingBool("crimboVapor"),
		get_property("_chickenVaporUsed") == "true", smmDGet(kSmmDCVaporKey) == smmDEpoch());
}

boolean smmDCVaporDone() { return get_property("_chickenVaporUsed") == "true" || smmDGet(kSmmDCVaporKey) == smmDEpoch(); }

// One way to a usable copy: true when there is one in inventory that this
// way may use (a spare copy, or one it just bought).
boolean smmDCVaporAcquire(string way, item vapor) {
	if (way == "owned") return item_amount(vapor) > 0;
	int before = item_amount(vapor);
	if (way == "rubies") {
		if (!smmDCShopSellsVapor()) return false;
		coinmaster store = "A Demonic Store".to_coinmaster();
		return store != $coinmaster[none] && buy(store, 1, vapor) && item_amount(vapor) > before;
	}
	if (way == "mall") return smmSpendGuardedBuy(1, vapor, 0, "chicken vapor: +5 adventures") > 0 && item_amount(vapor) > before;
	return false;
}

void smmDCVapor() {
	string task = "crimbo.vapor";
	item vapor = smmDCItem("chicken vapor");
	item ruby = smmDCItem("Hell ruby");
	float [string] costs = smmDCVaporCosts(vapor, ruby);
	int worth = kSmmDCVaporAdventures * smmDCTurnValue();
	string way = smmDCVaporWay(costs, smmDCTurnValue());
	if (way == "") {
		smmDLog(task, "NOTE", "no chicken vapor today: owned " + costs["owned"].to_int() + ", 10 rubies " + costs["rubies"].to_int()
			+ ", mall cap " + costs["mall"].to_int() + " (-1 is none), against " + worth + " for 5 adventures");
		smmDSet(kSmmDCVaporKey, smmDEpoch());
		return;
	}
	// try the ways cheapest first; a way that fails is dropped and the next one tried
	string source = "";
	while (way != "") {
		if (smmDCVaporAcquire(way, vapor)) { source = way; break; }
		smmDLog(task, "NOTE", "chicken vapor by " + way + " failed");
		remove costs[way];
		way = smmDCVaporWay(costs, smmDCTurnValue());
	}
	// decided for today either way: a rerun must not buy another one
	smmDSet(kSmmDCVaporKey, smmDEpoch());
	if (source == "") {
		smmDLog(task, "NOTE", "no chicken vapor to use: every way failed");
		return;
	}
	int adventures = my_adventures();
	boolean used = use(1, vapor);
	int gained = my_adventures() - adventures;
	smmDLog(task, "NOTE", (used ? "used" : "could not use") + " chicken vapor (" + source + "): " + gained + " adventures");
	if (!used) smmDTaskProblem = "using chicken vapor (" + source + ") failed";
}

// A sin grimoire that could be read now (known, skill unknown, a spare copy
// in inventory), "" when none.
string smmDCGrimoireToRead() {
	string [string] books = smmDCGrimoires();
	foreach name, skillName in books {
		item book = smmDCItem(name);
		skill sk = smmDCSkill(skillName);
		boolean known = book != $item[none] && sk != $skill[none];
		if (smmDCGrimoireBlock(known, known && have_skill(sk), known ? item_amount(book) : 0,
				known && item_amount(book) > 0 ? smmMuseumSpareCopies(book) : 0) == "")
			return name;
	}
	return "";
}

// Why no grimoire is read, "" when one is. A copy sells for tens of millions,
// so reading needs today's yes from ask.crimbo, which names the one book.
string smmDCGrimoiresReadyFrom(boolean on, string candidate, string ok) {
	if (!on) return "smm.daily.crimboGrimoires is false";
	if (candidate == "") return "no unread spare sin grimoire";
	if (ok != candidate) return "not allowed today: ask.crimbo got no yes for reading " + candidate;
	return "";
}

string smmDCGrimoiresReady() {
	if (!smmDSettingBool("crimboGrimoires")) return smmDCGrimoiresReadyFrom(false, "", "");
	return smmDCGrimoiresReadyFrom(true, smmDCGrimoireToRead(), smmDGet(kSmmDCGrimoiresOkKey));
}

boolean smmDCGrimoiresDone() { return smmDCGrimoireToRead() == ""; }

void smmDCReadGrimoires() {
	string approved = smmDGet(kSmmDCGrimoiresOkKey);
	string [string] books = smmDCGrimoires();
	foreach name, skillName in books {
		if (name != approved) continue; // ask.crimbo's yes names one book; the ready check says why
		item book = smmDCItem(name);
		skill sk = smmDCSkill(skillName);
		boolean known = book != $item[none] && sk != $skill[none];
		if (smmDCGrimoireBlock(known, known && have_skill(sk), known ? item_amount(book) : 0,
				known && item_amount(book) > 0 ? smmMuseumSpareCopies(book) : 0) != "")
			continue;
		boolean used = use(1, book);
		smmDLog("crimbo.grimoires", "NOTE", "read " + name + ": " + (have_skill(sk) ? "learned " : "did not learn ") + skillName);
		if (!used || !have_skill(sk)) smmDTaskProblem = "reading " + name + " did not teach " + skillName;
	}
}

// ---------------------------------------------------------------------------
// Market rules (the council plan, 2026-12-16; docs/daily-script.md)
//
// Prices halved from 15 to 16 Dec, so during the event an item is worth
// 0.7 x the lower of Pricegun's last-day average (its all-history average
// when it has no daily bucket) and the median of its last 20 sales. The
// pickaxe is liquid and steady: 0.9 x its last-day average. A day's sales of
// one item are capped at a quarter of the market's last day (at least 1);
// items made at A Demonic Store at 3 more.

record SmmDCMarket {
	float lastDay;      // the newest daily bucket's average price, 0 when none
	int lastDayVolume;  // copies sold in that bucket
	float median;       // median unit price of the last 20 sales, 0 when none
	float overall;      // Pricegun's time-weighted value, 0 when none
};

float smmDCMedian(float [int] prices) {
	int n = count(prices);
	if (n == 0) return 0;
	sort prices by value;
	return n % 2 == 1 ? prices[n / 2] : (prices[n / 2 - 1] + prices[n / 2]) / 2.0;
}

SmmDCMarket smmDCParseMarket(string text, int id) {
	SmmDCMarket market;
	market.overall = smmPricegunParseAverage(text, id);
	matcher history = create_matcher("\"history\"\\s*:\\s*\\[([^\\]]*)\\]", text);
	if (history.find()) {
		matcher day = create_matcher("\"date\"\\s*:\\s*\"([^\"]+)\"[^{}]*?\"volume\"\\s*:\\s*([0-9]+)[^{}]*?\"price\"\\s*:\\s*\\{\\s*\"__decimal__\"\\s*:\\s*\"([0-9.]+)\"", history.group(1));
		string newest = "";
		while (day.find()) {
			if (day.group(1) <= newest) continue;
			newest = day.group(1);
			market.lastDayVolume = day.group(2).to_int();
			market.lastDay = day.group(3).to_float();
		}
	}
	matcher sales = create_matcher("\"sales\"\\s*:\\s*\\[([^\\]]*)\\]", text);
	if (sales.find()) {
		float [int] prices;
		matcher unit = create_matcher("\"unitPrice\"\\s*:\\s*\\{\\s*\"__decimal__\"\\s*:\\s*\"([0-9.]+)\"", sales.group(1));
		while (unit.find() && count(prices) < 20) prices[count(prices)] = unit.group(1).to_float();
		market.median = smmDCMedian(prices);
	}
	return market;
}

// The plan's valuation rule. 0 when nothing is known.
float smmDCRuleValue(SmmDCMarket market, boolean pickaxe) {
	float day = market.lastDay > 0 ? market.lastDay : market.overall;
	if (pickaxe) return 0.9 * day;
	float low = day;
	if (market.median > 0 && (low <= 0 || market.median < low)) low = market.median;
	return 0.7 * max(0.0, low);
}

// The asking price of a spare copy: the lower of the last-day average and
// the median, never under the valuation of the day it was first listed.
int smmDCListPrice(SmmDCMarket market, int floor) {
	float day = market.lastDay > 0 ? market.lastDay : market.overall;
	float low = day;
	if (market.median > 0 && (low <= 0 || market.median < low)) low = market.median;
	if (low <= 0) return 0; // no market price today: list nothing rather than at an old floor
	return max(max(0, floor), low.to_int());
}

int smmDCSalesCap(int lastDayVolume, boolean storeMade) {
	int cap = max(1, lastDayVolume / 4);
	return storeMade ? min(3, cap) : cap;
}

// A Demonic Store's 1-gem rows (KoLmafia shoprows): item -> the gem it costs.
string [string] smmDCOneGemRows() {
	string [string] rows;
	rows["torment jacks"] = "Hell diamond";
	rows["smoldering fireball"] = "Hell ruby";
	rows["ice-cold bath bomb"] = "Hell sapphire";
	rows["can of Stinky String"] = "Hell emerald";
	rows["cursed top"] = "Hell hematite";
	rows["slimy hand"] = "Hell amethyst";
	return rows;
}

// Copies of a store item to make today: the Museum still needs `gap`, and the
// sales cap allows `cap` a day, less what was already made today.
int smmDCMakeToday(int gap, int cap, int madeToday) {
	return max(0, max(0, gap) + max(0, cap) - max(0, madeToday));
}

// Crimbo 2026 items for the Display Case and the store. sell=false: kept in
// the case and sold by hand above the target (rare or untradeable).
boolean [string] smmDCHandSold() {
	return $strings[Crimbonium pickaxe, Grimoire of Wrath, infernal jigsaw puzzle piece, Helletite ring, Helletite earrings, Helletite choker, shard of Helletite];
}
string [int] smmDCItemNames() {
	string [int] names;
	foreach i, name in split_string("Crimbonium pickaxe,Hell diamond,Hell ruby,Hell sapphire,Hell emerald,Hell hematite,Hell amethyst,"
		+ "torment jacks,deviled ham,smoldering fireball,chicken vapor,ice-cold bath bomb,bloodsicle,can of Stinky String,bottle of Lacryma Diaboli,"
		+ "cursed top,absent turkey,slimy hand,virgin sex on the beach,shard of Helletite,Hell nostril,sinful perfume,abandoned beer,rickety shackles,"
		+ "desk flask,model fortress,charred bunting,stophenge,ice cube from Hell,delousing powder,Hell newspaper,pamphlet of banishing,old infernal key,"
		+ "accursed fruit,unused birthday cupcake,warm toilet hooch,infernal chisel,tortured egg,infernal lightning rod,slightly-burned popcorn,"
		+ "twice-burned ashes,old infernal lockbox,accursed flour,infernal xylophone mallet,ultraconcentrated patchouli oil,blood of the damned,"
		+ "Hellforged belt buckle,Hellflame belt buckle,Hellfrost belt buckle,Hellbarf belt buckle,Hellscream belt buckle,Hellsmut belt buckle,"
		+ "Grimoire of Wrath,Lilith's pudding,infernal jigsaw puzzle piece,single pomegranate seed,shot of pomegranate schnapps,"
		+ "Helletite ring,Helletite earrings,Helletite choker", ",")
		names[count(names)] = name;
	return names;
}

// ---------------------------------------------------------------------------
// Market reads

SmmDCMarket [item] smmDCMarkets;
SmmDCMarket smmDCMarket(item it) {
	if (!(smmDCMarkets contains it)) smmDCMarkets[it] = smmDCParseMarket(smmPricegunResponse(it), it.to_int());
	return smmDCMarkets[it];
}
float smmDCValue(item it) {
	if (it == $item[none] || !it.tradeable) return 0;
	return smmDCRuleValue(smmDCMarket(it), it.name == "Crimbonium pickaxe");
}
int smmDCCap(item it, boolean storeMade) { return smmDCSalesCap(smmDCMarket(it).lastDayVolume, storeMade); }

// Copies the Museum still needs held (case plus inventory short of the
// target); 3 copies for an item with no ranking snapshot yet.
int smmDCMuseumGap(item it) {
	if (!smmMuseumEnabled() || !is_displayable(it)) return 0;
	SmmMuseumGoal goal = smmMuseumGoal(it);
	int target = goal.known ? goal.first : 3;
	if (goal.known) return smmMuseumMissing(it, goal); // counts closet and storage copies too
	return max(0, target - smmMuseumDisplay(it) - smmMuseumStock(it));
}

// ---------------------------------------------------------------------------
// crimbo.shop

// The day's target (Museum gap + sales cap) is fixed at the first run, so a
// rerun after an interruption does not count the copies already made twice
// (once as a smaller gap, once as made today).
int smmDCMakeWant(item it, string madeKey) {
	string targetKey = "_smm.daily.crimboMakeTarget." + it.to_int();
	// the sales share is the cap less spare copies already waiting (in the shop or inventory)
	int waiting = shop_amount(it) + max(0, min(item_amount(it), smmMuseumSpareCopies(it)));
	// with no Museum ranking yet nothing is spare to list, so make only the Museum's copies
	int sales = !smmMuseumEnabled() || !is_displayable(it) || smmMuseumGoal(it).known ? max(0, smmDCCap(it, true) - waiting) : 0;
	if (smmDGet(targetKey) == "") smmDSet(targetKey, (max(0, smmDCMuseumGap(it)) + sales + smmDGet(madeKey).to_int()).to_string());
	return smmDCMakeToday(smmDGet(targetKey).to_int(), 0, smmDGet(madeKey).to_int());
}

string kSmmDCShopKey = "_smm.daily.crimboShop";

string smmDCShopReady() {
	if (!smmDSettingBool("crimboShop")) return "smm.daily.crimboShop is false";
	coinmaster store = "A Demonic Store".to_coinmaster();
	if (store == $coinmaster[none] || smmDCItem("Hell ruby") == $item[none]) return "this KoLmafia does not know A Demonic Store (update it)";
	if (!is_accessible(store)) return "A Demonic Store is not open: " + inaccessible_reason(store);
	return "";
}
boolean smmDCShopDone() { return smmDGet(kSmmDCShopKey) == smmDEpoch(); }

// One spare gem in inventory, from the mall at the price cap when none is
// spare and the item is worth more. False when there is none to spend.
boolean smmDCSpareGem(item gem, float worth, string why) {
	if (item_amount(gem) > 0 && smmMuseumSpareCopies(gem) > 0) {
		float value = smmDCValue(gem);
		return value > 0 && value < worth; // an unpriced gem is not spent
	}
	// a bought gem must come out spare, not fill the Museum's reserve
	if (smmMuseumEnabled() && is_displayable(gem)
			&& (!smmMuseumGoal(gem).known || smmMuseumOwnedCopies(gem) + 1 <= smmMuseumReservedCopies(gem, false)))
		return false;
	float average = smmSpendAveragePrice(gem);
	if (average <= 0 || smmPriceCap(average) >= worth) return false;
	return smmSpendGuardedBuy(1, gem, 0, why) > 0 && smmMuseumSpareCopies(gem) > 0;
}

void smmDCShop() {
	string task = "crimbo.shop";
	coinmaster store = "A Demonic Store".to_coinmaster();
	string [string] rows = smmDCOneGemRows();
	foreach name, gemName in rows {
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue; // not on sale today
		string madeKey = "_smm.daily.crimboMade." + it.to_int();
		float worth = smmDCValue(it);
		int want = smmDCMakeWant(it, madeKey);
		int made = 0;
		while (made < want) {
			if (!smmDCSpareGem(gem, worth, name + " at A Demonic Store")) break;
			int before = item_amount(it);
			if (!buy(store, 1, it) || item_amount(it) <= before) {
				smmDLog(task, "NOTE", "A Demonic Store did not sell " + name + " (not on sale today?)");
				break;
			}
			made += 1;
			smmDSet(madeKey, (smmDGet(madeKey).to_int() + 1).to_string());
		}
		if (made > 0) smmDLog(task, "NOTE", "made " + made + " " + name + " (worth " + worth.to_int() + " each) from " + gemName);
	}
	// chicken vapor to sell: 10 spare rubies for a copy worth more
	item vapor = smmDCItem("chicken vapor");
	item ruby = smmDCItem("Hell ruby");
	if (vapor != $item[none] && ruby != $item[none] && sells_item(store, vapor) && smmDCValue(ruby) > 0) {
		string madeKey = "_smm.daily.crimboMade." + vapor.to_int();
		int want = smmDCMakeWant(vapor, madeKey);
		int made = 0;
		while (made < want && smmMuseumSpareCopies(ruby) >= kSmmDCRubiesPerVapor && item_amount(ruby) >= kSmmDCRubiesPerVapor
				&& kSmmDCRubiesPerVapor * smmDCValue(ruby) < smmDCValue(vapor)) {
			int before = item_amount(vapor);
			if (!buy(store, 1, vapor) || item_amount(vapor) <= before) break; // once a day, or not today
			made += 1;
			smmDSet(madeKey, (smmDGet(madeKey).to_int() + 1).to_string());
		}
		if (made > 0) smmDLog(task, "NOTE", "made " + made + " chicken vapor from rubies to sell");
	}
	smmDSet(kSmmDCShopKey, smmDEpoch());
}

// ---------------------------------------------------------------------------
// crimbo.store

string kSmmDCStoreKey = "_smm.daily.crimboStore";

string smmDCStoreReady() {
	if (!smmDSettingBool("crimboStore")) return "smm.daily.crimboStore is false";
	if (smmDCItem("Hell ruby") == $item[none]) return "this KoLmafia does not know the Crimbo 2026 items (update it)";
	return "";
}

// Copies to list today: spare ones in inventory, up to the day's cap, and
// never so many that the shop holds more than a day's sales (unsold copies
// carry over).
int smmDCListToday(int spareInInventory, int cap, int listedToday, int inShop) {
	return max(0, min(min(spareInInventory, cap - max(0, listedToday)), cap - max(0, inShop)));
}

// A sanity check on Pricegun's numbers against KoLmafia's own mall price: a
// price (or a first listing floor) under half the current lowest mall listing
// comes from a burst of mall-minimum sales, not the market (issue #362).
// "" when the price may be used; with no mall price known, nothing is listed.
string smmDCPriceBlock(int price, int mallPrice) {
	if (mallPrice <= 0) return "no mall price";
	if (price * 2 < mallPrice) return price + " is under half the mall price of " + mallPrice;
	return "";
}

void smmDCStore() {
	string task = "crimbo.store";
	boolean [string] handSold = smmDCHandSold();
	boolean [string] storeMade = { "chicken vapor": true };
	foreach row in smmDCOneGemRows() storeMade[row] = true;
	foreach i, name in smmDCItemNames() {
		item it = smmDCItem(name);
		if (it == $item[none] || item_amount(it) == 0) continue;
		int deposit = smmMuseumDepositAmount(it);
		if (deposit > 0 && !smmMuseumDeposit(it, deposit)) smmDLog(task, "NOTE", "could not put " + deposit + " " + name + " in the Display Case");
		if (handSold contains name || !it.tradeable) continue;
		string listedKey = "_smm.daily.crimboListed." + it.to_int();
		int list = smmDCListToday(min(item_amount(it), smmMuseumSpareCopies(it)), smmDCCap(it, storeMade contains name), smmDGet(listedKey).to_int(), shop_amount(it));
		if (list <= 0) continue;
		string floorKey = "smm.daily.crimboListFloor." + it.to_int();
		boolean firstListing = get_property(floorKey) == "";
		int listFloor = firstListing ? smmDCValue(it).to_int() : get_property(floorKey).to_int();
		if (firstListing && listFloor <= 0) continue; // no price yet: the first listing waits for one
		int price = smmDCListPrice(smmDCMarket(it), listFloor);
		if (price <= 0) continue;
		int mallPrice = mall_price(it);
		string block = smmDCPriceBlock(firstListing ? min(price, listFloor) : price, mallPrice);
		if (block != "") {
			smmDLog(task, "NOTE", "did not list " + name + " at " + price + ": " + block);
			continue;
		}
		price = smmMarketAsk(price, mallPrice); // never under the market (#364)
		if (!put_shop(price, 0, list, it)) {
			smmDLog(task, "NOTE", "could not list " + list + " " + name + " at " + price);
			continue;
		}
		if (firstListing) set_property(floorKey, listFloor.to_string()); // kept only once a listing succeeded
		smmDSet(listedKey, (smmDGet(listedKey).to_int() + list).to_string());
		smmDLog(task, "NOTE", "listed " + list + " " + name + " at " + price);
	}
	smmDSet(kSmmDCStoreKey, smmDEpoch());
}
