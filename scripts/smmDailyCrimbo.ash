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
//   Everything Looks Red). A spare copy is read for the skill (completionism);
//   the other six sin books' names are not known yet.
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

boolean smmDCSettings =
	smmDDeclare("crimboVapor", "true", "during and after Crimbo 2026, get and use one chicken vapor a day (+5 adventures) when it costs less than 5 x valueOfAdventure")
	&& smmDDeclare("crimboGrimoires", "true", "read an owned spare Crimbo 2026 sin grimoire (Grimoire of Wrath) whose skill is not known yet");

string kSmmDCVaporKey = "_smm.daily.crimboVapor";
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

string smmDCGrimoiresReady() {
	if (!smmDSettingBool("crimboGrimoires")) return "smm.daily.crimboGrimoires is false";
	string [string] books = smmDCGrimoires();
	foreach name, skillName in books {
		item book = smmDCItem(name);
		skill sk = smmDCSkill(skillName);
		boolean known = book != $item[none] && sk != $skill[none];
		if (smmDCGrimoireBlock(known, known && have_skill(sk), known ? item_amount(book) : 0,
				known && item_amount(book) > 0 ? smmMuseumSpareCopies(book) : 0) == "")
			return "";
	}
	return "no unread spare sin grimoire";
}

boolean smmDCGrimoiresDone() { return smmDCGrimoiresReady() == "no unread spare sin grimoire"; }

void smmDCReadGrimoires() {
	string [string] books = smmDCGrimoires();
	foreach name, skillName in books {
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
