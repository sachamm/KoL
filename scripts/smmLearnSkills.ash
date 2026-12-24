// smmLearnSkills: learn the missing skills Sacha approved on 2026-12-24 (#567).
// See "Learning them" in docs/missing-skills.md.
//
//   smmLearnSkills             preview the approved group; changes nothing
//   smmLearnSkills run         learn the approved group
//   smmLearnSkills later       preview the later group: the grimoires and SLEEP(5)
//   smmLearnSkills later run   learn the later group, once the Crimbo close is on
//   smmLearnSkills reset       forget an unconfirmed step, after checking it by hand
//
// Manual only: no smmdaily task runs this file.
//
// Each row is checked just before it is acted on. A skill already known is left
// alone. A copy held in inventory, Hagnk's, the closet or our own shop is read
// first; otherwise the cheaper of the mall and the Dedigitizer is used, within
// the row's ceiling and the group's total ceiling. The Display Case is never
// touched, and at most one copy of a book is ever read.
//
// Every step that can lose something (buying, crafting, reading) is recorded in
// smm.learnSkills.pending first and cleared once its result is confirmed. An
// unconfirmed step stops this run and every later one, so a failure is never
// answered with a second purchase.

import <smmSpend.ash>
import <smmDailyCrimboCloseRules.ash>

string kSmmLPendingKey = "smm.learnSkills.pending"; // "<step>|<item ID>|<copies before>|<game day>"
string kSmmLSpentPrefix = "smm.learnSkills.spent."; // + group: Meat spent so far, kept across runs

item kSmmLOne = to_item(11788);  // the item named "1"
item kSmmLZero = to_item(11789); // the item named "0"

record SmmLRow {
	string group;      // "now" or "later"
	skill teaches;     // $skill[none] for the tanktop, which is only owned
	item book;
	int ceiling;       // most to pay for it, bought or crafted; 0: only a held copy is read
	item schematic;    // the Dedigitizer's schematic, $item[none] when it can't be crafted
	int ones;
	int zeroes;
	skill needs;       // must be known, or learned earlier in the same run
	boolean atClose;   // only once the Crimbo close is on
};

SmmLRow [int] smmLRows;

void smmLAdd(string group, skill teaches, item book, int ceiling, item schematic, int ones, int zeroes, skill needs, boolean atClose) {
	SmmLRow row;
	row.group = group;
	row.teaches = teaches;
	row.book = book;
	row.ceiling = ceiling;
	row.schematic = schematic;
	row.ones = ones;
	row.zeroes = zeroes;
	row.needs = needs;
	row.atClose = atClose;
	smmLRows[count(smmLRows)] = row;
}
void smmLAdd(string group, skill teaches, item book, int ceiling) {
	smmLAdd(group, teaches, book, ceiling, $item[none], 0, 0, $skill[none], false);
}

// Ceilings: the finished item's average sale price in docs/missing-skills.md
// plus 10%. Wrath and everything over 9M are left out on purpose.
boolean smmLFillRows() {
	// decision 1
	smmLAdd("now", $skill[OVERCLOCK(10)], $item[OVERCLOCK(10) rom chip], 114400, $item[dedigitizer schematic: OVERCLOCK(10) rom chip], 256, 64, $skill[none], false);
	smmLAdd("now", $skill[none], $item[zero-trust tanktop], 28600, $item[dedigitizer schematic: zero-trust tanktop], 32, 32, $skill[OVERCLOCK(10)], false);
	// decision 3
	smmLAdd("now", $skill[Steely-Eyed Squint], $item[The Western Look], 4070000);
	// decision 4: held copies only
	smmLAdd("now", $skill[Mudbath], $item[Travels with Jerry], 0);
	smmLAdd("now", $skill[Maximum Chill], $item[Maxing, Relaxing], 0);
	smmLAdd("now", $skill[Creepy Lullaby], $item[Asleep in the Cemetery], 0);
	smmLAdd("now", $skill[Inappropriate Backrub], $item[Sensual Massage for Creeps], 0);
	smmLAdd("now", $skill[Garbage Nova], $item[Trash, a Memoir], 0);
	// decision 7: held copies only
	smmLAdd("now", $skill[Only Dogs Love a Drunken Sailor], $item[Shanty: Only Dogs Love a Drunken Sailor], 0);
	smmLAdd("now", $skill[Let's Beat Up This Drunken Sailor], $item[Shanty: Let's Beat Up This Drunken Sailor], 0);
	smmLAdd("now", $skill[Look At That Drunken Sailor Dance], $item[Shanty: Look At That Drunken Sailor Dance], 0);
	smmLAdd("now", $skill[I'm Smarter Than a Drunken Sailor], $item[Shanty: I'm Smarter Than a Drunken Sailor], 0);
	// decision 5
	smmLAdd("now", $skill[Shivering Monkey Technique], to_item(8704), 28600); // training scroll
	smmLAdd("now", $skill[Wassail], $item[The Joy of Wassailing], 55000);
	smmLAdd("now", $skill[STATS+++], $item[STATS+++ rom chip], 158400, $item[dedigitizer schematic: STATS+++ rom chip], 256, 64, $skill[none], false);
	smmLAdd("now", $skill[Pinch Ghost], $item[Ghost Pinching Quarterly], 234300);
	smmLAdd("now", $skill[Dinsey Operations Expert], $item[Dinsey Maintenance Manual], 238700);
	smmLAdd("now", $skill[Pyromania], $item[Psycho From The Heat], 240900);
	smmLAdd("now", $skill[Olfactory Burnout], $item[Scratch-and-Sniff Guide to Dinseylandfill], 266200);
	// decisions 2 and 6: Sloth before SLEEP(5), which is worth nothing without it
	smmLAdd("later", $skill[Sloth Enthusiast], $item[Grimoire of Sloth], 434500, $item[none], 0, 0, $skill[none], true);
	smmLAdd("later", $skill[SLEEP(5)], $item[SLEEP(5) rom chip], 125400, $item[dedigitizer schematic: SLEEP(5) rom chip], 256, 64, $skill[Sloth Enthusiast], false);
	smmLAdd("later", $skill[Pride Enthusiast], $item[Grimoire of Pride], 350900, $item[none], 0, 0, $skill[none], true);
	smmLAdd("later", $skill[Gluttony Enthusiast], $item[Grimoire of Gluttony], 390500, $item[none], 0, 0, $skill[none], true);
	smmLAdd("later", $skill[Envy Enthusiast], $item[Grimoire of Envy], 404800, $item[none], 0, 0, $skill[none], true);
	smmLAdd("later", $skill[Lust Enthusiast], $item[Grimoire of Lust], 563200, $item[none], 0, 0, $skill[none], true);
	smmLAdd("later", $skill[Greed Enthusiast], $item[Grimoire of Greed], 1718200, $item[none], 0, 0, $skill[none], true);
	return true;
}
boolean smmLFilled = smmLFillRows();

// Both ceilings are the group's planned cost (4.9M and 3.6M) plus 10%, and
// cover every run of the group together, not each run.
int smmLTotalCeiling(string group) { return group == "later" ? 4000000 : 5400000; }

// Books that must never be used here, whatever a row says: read or unread, The
// Art of Slapfighting and A Crimbo Carol, Ch. 5 wait for the right class.
boolean smmLNever(item it) {
	return $items[The Art of Slapfighting, The Art of Slapfighting (used), A Crimbo Carol\, Ch. 5, A Crimbo Carol\, Ch. 5 (used), Grimoire of Wrath, Grimoire of Wrath (used)] contains it;
}

// ---------------------------------------------------------------------------
// The game, or the fixture of tests/ash/smmLearnSkillsTest.ash. A production
// caller never sets smmLTestMode.

boolean smmLTestMode = false;
string [string] smmLTestProps;
boolean [skill] smmLTestKnown;
int [string, item] smmLTestHeld;             // [place, item]
SmmMallListing [item] [int] smmLTestMall;
int smmLTestMeat;
boolean smmLTestShopOpen = true;
string smmLTestFault;                        // "buy.lost", "buy.none", "craft.lost", "read.lost" or "read.nothing"
string smmLTestBlock;                        // a reason to refuse every purchase
string [int] smmLTestActions;                // what the run did, in order

void smmLTestDid(string what) { smmLTestActions[count(smmLTestActions)] = what; }

string smmLGet(string name) { return smmLTestMode ? smmLTestProps[name] : get_property(name); }
void smmLSet(string name, string value) {
	if (smmLTestMode) smmLTestProps[name] = value;
	else set_property(name, value);
}
boolean smmLKnown(skill s) { return smmLTestMode ? smmLTestKnown[s] : have_skill(s); }
int smmLMeat() { return smmLTestMode ? smmLTestMeat : my_meat(); }
boolean smmLShopOpen() { return smmLTestMode ? smmLTestShopOpen : is_accessible($coinmaster[The Dedigitizer]); }
string smmLBuyBlock(item it) { return smmLTestMode ? smmLTestBlock : smmSpendBuyBlock(it); }

// The places a copy is taken from, in this order. The Display Case is not one.
string [int] kSmmLPlaces = {0: "inventory", 1: "Hagnk's", 2: "closet", 3: "shop"};
int smmLHeld(string place, item it) {
	if (smmLTestMode) return smmLTestHeld[place, it];
	switch (place) {
		case "inventory": return item_amount(it);
		case "Hagnk's": return storage_amount(it);
		case "closet": return closet_amount(it);
		case "shop": return shop_amount(it);
	}
	return 0;
}
boolean smmLOwned(item it) {
	foreach i, place in kSmmLPlaces if (smmLHeld(place, it) > 0) return true;
	return !smmLTestMode && equipped_amount(it) > 0;
}
int smmLHand(item it) { return smmLHeld("inventory", it); }

boolean smmLTake(string place, item it) {
	if (smmLTestMode) {
		smmLTestDid("take " + place + " " + it.to_int());
		smmLTestHeld[place, it] -= 1;
		smmLTestHeld["inventory", it] += 1;
		return true;
	}
	switch (place) {
		case "Hagnk's": return take_storage(1, it);
		case "closet": return take_closet(1, it);
		case "shop": return take_shop(1, it);
	}
	return false;
}

// Player listings, cheapest first, from a live search. A search that lists
// nothing leaves the item unpriced, and an unpriced item is not bought.
SmmMallListing [int] smmLListings(item it) {
	if (smmLTestMode) return smmLTestMall[it];
	return smmSpendPlayerTiers(smmSpendParseMallTiers(smmSpendSearchMallOutput(it)));
}

void smmLBuyNow(int quantity, item it, int limit) {
	if (smmLTestMode) {
		smmLTestDid("buy " + quantity + " " + it.to_int() + " at " + limit);
		if (smmLTestFault == "buy.none") return;
		smmLTestMeat -= quantity * limit;
		if (smmLTestFault != "buy.lost") smmLTestHeld["inventory", it] += quantity;
		return;
	}
	int bought = buy(quantity, it, limit);
}
void smmLCraftNow(SmmLRow row) {
	if (smmLTestMode) {
		smmLTestDid("craft " + row.book.to_int());
		smmLTestHeld["inventory", row.schematic] -= 1;
		smmLTestHeld["inventory", kSmmLOne] -= row.ones;
		smmLTestHeld["inventory", kSmmLZero] -= row.zeroes;
		if (smmLTestFault != "craft.lost") smmLTestHeld["inventory", row.book] += 1;
		return;
	}
	boolean made = buy($coinmaster[The Dedigitizer], 1, row.book);
}
void smmLReadNow(SmmLRow row) {
	if (smmLTestMode) {
		smmLTestDid("read " + row.book.to_int());
		if (smmLTestFault == "read.nothing") return;
		smmLTestHeld["inventory", row.book] -= 1;
		if (smmLTestFault != "read.lost") smmLTestKnown[row.teaches] = true;
		return;
	}
	boolean used = use(1, row.book);
	// The character sheet settles a result page KoLmafia did not recognise.
	if (!have_skill(row.teaches)) visit_url("charsheet.php");
}

void smmLSay(string text, string color) {
	print(text, color);
	if (!smmLTestMode) logprint("smmLearnSkills: " + text);
}

// ---------------------------------------------------------------------------
// Prices and the choice of route

record SmmLFill {
	boolean enough;
	int total; // Meat for every copy
	int limit; // the dearest copy among them
};
SmmLFill smmLFillFrom(SmmMallListing [int] tiers, int wanted) {
	SmmLFill fill;
	int left = max(0, wanted);
	foreach i, tier in tiers {
		if (left < 1) break;
		int take = min(left, tier.quantity);
		fill.total += take * tier.price;
		fill.limit = max(fill.limit, tier.price);
		left -= take;
	}
	fill.enough = left < 1;
	return fill;
}

record SmmLRoute {
	string way;  // "buy", "craft" or "" when neither will do
	int value;   // what it costs, with materials already held at their mall price
	int cash;    // Meat to spend now
	string why;  // when way is ""
};
// Why a route can't be taken, "" when it can. The ceiling is on value; the
// total ceiling and the Meat on hand are on cash.
string smmLRouteProblem(SmmLRoute route, int ceiling, int groupLeft, int meat) {
	if (route.way == "") return route.why;
	if (route.value > ceiling) return "it costs " + route.value + " Meat, over the ceiling of " + ceiling;
	if (route.cash > groupLeft) return "it needs " + route.cash + " Meat and only " + groupLeft + " is left under the group's total ceiling";
	if (route.cash > meat) return "it needs " + route.cash + " Meat and only " + meat + " is on hand";
	return "";
}
// The cheaper by value of the routes that can be taken.
SmmLRoute smmLRouteFrom(SmmLRoute bought, SmmLRoute crafted, int ceiling, int groupLeft, int meat) {
	string noBuy = smmLRouteProblem(bought, ceiling, groupLeft, meat);
	string noCraft = smmLRouteProblem(crafted, ceiling, groupLeft, meat);
	if (noBuy == "" && (noCraft != "" || bought.value <= crafted.value)) return bought;
	if (noCraft == "") return crafted;
	SmmLRoute none;
	none.why = "not bought: " + noBuy + "; not crafted: " + noCraft;
	return none;
}

record SmmLPart {
	item it;
	int wanted;
};
SmmLPart [int] smmLParts(SmmLRow row) {
	SmmLPart [int] parts;
	parts[0].it = row.schematic; parts[0].wanted = 1; // first: the part most likely to sell out
	parts[1].it = kSmmLOne; parts[1].wanted = row.ones;
	parts[2].it = kSmmLZero; parts[2].wanted = row.zeroes;
	return parts;
}

string smmLRecipeProblem(SmmLRow row) {
	if (smmLTestMode) return "";
	coinmaster shop = $coinmaster[The Dedigitizer];
	if (!sells_item(shop, row.book)) return "KoLmafia does not list it at the Dedigitizer";
	int [item] cost = sell_cost(shop, row.book);
	if (count(cost) != 3 || cost[row.schematic] != 1 || cost[kSmmLOne] != row.ones || cost[kSmmLZero] != row.zeroes)
		return "the Dedigitizer's recipe is not the expected one";
	return "";
}

SmmLRoute smmLBuyRoute(SmmLRow row) {
	SmmLRoute route;
	route.why = smmLBuyBlock(row.book);
	if (route.why != "") return route;
	SmmLFill fill = smmLFillFrom(smmLListings(row.book), 1);
	if (!fill.enough) { route.why = "no mall listing"; return route; }
	route.way = "buy";
	route.value = fill.total;
	route.cash = fill.total;
	return route;
}
SmmLRoute smmLCraftRoute(SmmLRow row) {
	SmmLRoute route;
	if (row.schematic == $item[none]) { route.why = "no recipe"; return route; }
	if (!smmLShopOpen()) { route.why = "the Dedigitizer is not open"; return route; }
	route.why = smmLRecipeProblem(row);
	if (route.why != "") return route;
	foreach i, part in smmLParts(row) {
		int missing = max(0, part.wanted - smmLHand(part.it));
		SmmMallListing [int] tiers = smmLListings(part.it);
		SmmLFill all = smmLFillFrom(tiers, part.wanted);
		SmmLFill short = smmLFillFrom(tiers, missing);
		if (!short.enough) { route.why = "the mall lists fewer than " + missing + " " + part.it.name; return route; }
		if (missing > 0) route.why = smmLBuyBlock(part.it);
		if (route.why != "") return route;
		route.value += all.total; // held copies the mall can't price count as free
		route.cash += short.total;
	}
	route.way = "craft";
	return route;
}

// ---------------------------------------------------------------------------
// Steps, each recorded before and confirmed after

boolean smmLStop; // an unconfirmed step: nothing more is done

void smmLBegin(string step, item it) {
	smmLSet(kSmmLPendingKey, step + "|" + it.to_int() + "|" + smmLHand(it) + "|" + (smmLTestMode ? "test" : smmGameDate()));
}
void smmLConfirmed() { smmLSet(kSmmLPendingKey, ""); }
void smmLUnconfirmed(string what) {
	smmLStop = true;
	smmLSay(what + ". Nothing more is done. Check the inventory and the session log, then use smmLearnSkills reset.", "red");
}

int smmLSpent(string group) { return max(0, smmLGet(kSmmLSpentPrefix + group).to_int()); }

// Books a purchase the way smmSpendBuy does: as smmSpend's own spending, so the
// day's log reader doesn't count it again as operating spend. The kept closing
// Meat drops too, so a purchase made after the day's close isn't taken out of
// the next day's net; a close later today overwrites it.
void smmLBook(int spent) {
	if (spent <= 0) return;
	smmLSet(kSmmSpendSpentKey, (smmLGet(kSmmSpendSpentKey).to_int() + spent).to_string());
	string close = smmLGet(kSmmSpendCloseKey);
	if (close != "") smmLSet(kSmmSpendCloseKey, (close.to_int() - spent).to_string());
}

// Buys exactly `quantity` or reports why not. The group's total is charged the
// most it can cost first and set right afterwards, so a crash can't free room.
boolean smmLBuy(string group, int quantity, item it, int limit) {
	int before = smmLHand(it);
	int meat = smmLMeat();
	int spentBefore = smmLSpent(group);
	smmLBegin("buy", it);
	smmLSet(kSmmLSpentPrefix + group, (spentBefore + quantity * limit).to_string());
	smmLBuyNow(quantity, it, limit);
	int got = smmLHand(it) - before;
	int spent = max(0, meat - smmLMeat());
	smmLBook(spent);
	smmLSet(kSmmLSpentPrefix + group, (spentBefore + spent).to_string());
	if ((spent > 0) != (got > 0) || got > quantity) {
		smmLUnconfirmed("Buying " + quantity + " " + it.name + " took " + spent + " Meat and gave " + got);
		return false;
	}
	smmLConfirmed();
	if (got > 0) smmLSay("bought " + got + " " + it.name + " for " + spent + " Meat", "blue");
	return got == quantity;
}

boolean smmLCraft(SmmLRow row) {
	int spentBefore = smmLSpent(row.group);
	foreach i, part in smmLParts(row) {
		int missing = part.wanted - smmLHand(part.it);
		if (missing < 1) continue;
		SmmMallListing [int] tiers = smmLListings(part.it);
		SmmLFill fill = smmLFillFrom(tiers, missing);
		int left = smmLTotalCeiling(row.group) - smmLSpent(row.group);
		int cost = smmLSpent(row.group) - spentBefore + fill.total;
		if (!fill.enough || cost > row.ceiling || fill.total > min(left, smmLMeat())) {
			smmLSay("skipped " + row.book.name + ": the price of " + part.it.name + " moved while buying its parts; what was bought is kept for the next run", "orange");
			return false;
		}
		// Each price is its own purchase, so the total can't pass what was quoted
		// even if the cheaper listings sell first.
		foreach j, tier in tiers {
			if (missing < 1) break;
			int take = min(missing, tier.quantity);
			if (take < 1) continue;
			if (!smmLBuy(row.group, take, part.it, tier.price)) {
				if (!smmLStop) smmLSay("skipped " + row.book.name + ": not every " + part.it.name + " could be bought; what was bought is kept for the next run", "orange");
				return false;
			}
			missing -= take;
		}
	}
	int before = smmLHand(row.book);
	int schematics = smmLHand(row.schematic);
	smmLBegin("craft", row.book);
	smmLCraftNow(row);
	if (smmLHand(row.book) == before + 1) {
		smmLConfirmed();
		smmLSay("crafted " + row.book.name, "blue");
		return true;
	}
	if (smmLHand(row.schematic) == schematics && smmLHand(row.book) == before) {
		smmLConfirmed();
		smmLSay("skipped " + row.book.name + ": the Dedigitizer did not make it and took nothing", "orange");
		return false;
	}
	smmLUnconfirmed("Crafting " + row.book.name + " used its parts but no copy arrived");
	return false;
}

boolean smmLRead(SmmLRow row) {
	int before = smmLHand(row.book);
	smmLBegin("read", row.book);
	smmLReadNow(row);
	if (smmLKnown(row.teaches)) {
		smmLConfirmed();
		smmLSay("learned " + row.teaches, "green");
		return true;
	}
	if (smmLHand(row.book) == before) {
		smmLConfirmed();
		smmLSay("skipped " + row.teaches + ": using " + row.book.name + " did nothing; the copy is still held", "orange");
		return false;
	}
	smmLUnconfirmed("Reading " + row.book.name + " used it up, but " + row.teaches + " is not known");
	return false;
}

// ---------------------------------------------------------------------------
// One row, and a run

string smmLName(SmmLRow row) { return row.teaches == $skill[none] ? row.book.name : row.teaches.to_string(); }
boolean smmLDone(SmmLRow row) { return row.teaches == $skill[none] ? smmLOwned(row.book) : smmLKnown(row.teaches); }

// Why a row may not be acted on, "" when it may. `planned` holds the skills a
// preview expects the same run to have learned by then.
string smmLRowBlock(SmmLRow row, boolean closeOn, boolean [skill] planned) {
	if (smmLNever(row.book)) return "it is on the never-use list";
	if (row.teaches != $skill[none] && row.book.skill != row.teaches) return "KoLmafia says the book teaches something else";
	if (row.teaches != $skill[none] && row.teaches.class != $class[none] && row.teaches.class != my_class())
		return "it is a " + row.teaches.class + " skill";
	if (!smmLTestMode && my_level() < row.book.levelreq) return "the book needs level " + row.book.levelreq;
	if (!smmLTestMode && !is_unrestricted(row.book)) return "the book is restricted on this path";
	if (row.needs != $skill[none] && !smmLKnown(row.needs) && !planned[row.needs]) return "it is no use until " + row.needs + " is known";
	if (row.atClose && !closeOn) return "the Crimbo close has not started";
	return "";
}

// Acts on one row, or only says what a run would do. Returns the Meat a
// preview expects to spend.
int smmLHandle(SmmLRow row, boolean act, boolean closeOn, boolean [skill] planned, int alreadyPlanned) {
	string name = smmLName(row);
	if (smmLDone(row)) {
		print("&nbsp;&nbsp;" + name + ": already " + (row.teaches == $skill[none] ? "held" : "known"), "gray");
		return 0;
	}
	string block = smmLRowBlock(row, closeOn, planned);
	if (block != "") {
		smmLSay("skipped " + name + ": " + block, "orange");
		return 0;
	}
	foreach i, place in kSmmLPlaces {
		if (smmLHeld(place, row.book) < 1) continue;
		if (!act) {
			print("&nbsp;&nbsp;" + name + ": read the " + row.book.name + " held in " + place + " (" + smmLHeld(place, row.book) + " there)", "blue");
			planned[row.teaches] = true;
			return 0;
		}
		if (place != "inventory" && (!smmLTake(place, row.book) || smmLHand(row.book) < 1)) {
			// Not bought instead: a copy is held, wherever it is now.
			smmLSay("skipped " + name + ": the copy in " + place + " could not be taken out", "orange");
			return 0;
		}
		smmLRead(row);
		return 0;
	}
	if (row.ceiling < 1) {
		smmLSay("skipped " + name + ": no copy of " + row.book.name + " is held, and buying one was not approved", "orange");
		return 0;
	}
	int left = smmLTotalCeiling(row.group) - smmLSpent(row.group) - alreadyPlanned;
	SmmLRoute route = smmLRouteFrom(smmLBuyRoute(row), smmLCraftRoute(row), row.ceiling, left, smmLMeat() - alreadyPlanned);
	if (route.way == "") {
		smmLSay("skipped " + name + ": " + route.why, "orange");
		return 0;
	}
	if (!act) {
		print("&nbsp;&nbsp;" + name + ": " + route.way + " " + row.book.name + " for " + to_string(route.cash, "%,d") + " Meat (ceiling " + to_string(row.ceiling, "%,d") + ")", "blue");
		planned[row.teaches] = true;
		return route.cash;
	}
	boolean got = route.way == "craft" ? smmLCraft(row) : smmLBuy(row.group, 1, row.book, route.cash);
	if (smmLStop) return 0;
	if (!got) {
		if (route.way == "buy") smmLSay("skipped " + name + ": the listing was gone", "orange");
		return 0;
	}
	if (row.teaches != $skill[none]) smmLRead(row);
	return 0;
}

// A step an earlier run could not confirm: "" when there is none or it turns
// out to have worked, otherwise what to check. Only a run clears it.
string smmLPendingProblem(boolean act) {
	string pending = smmLGet(kSmmLPendingKey);
	if (pending == "") return "";
	string [int] parts = split_string(pending, "\\|");
	if (count(parts) == 4) {
		item it = to_item(parts[1].to_int());
		boolean worked = parts[0] == "read" ? it.skill != $skill[none] && smmLKnown(it.skill) : smmLHand(it) > parts[2].to_int();
		if (worked) {
			if (act) smmLConfirmed();
			return "";
		}
		return "an earlier run did not confirm this step: " + parts[0] + " " + it.name + " on game day " + parts[3];
	}
	return "smm.learnSkills.pending is unreadable: " + pending;
}

void smmLGo(string group, boolean act, boolean closeOn) {
	smmLStop = false;
	string pending = smmLPendingProblem(act);
	if (pending != "") {
		smmLSay(pending + ". Check the inventory and the session log, then use smmLearnSkills reset.", "red");
		if (act) return;
	}
	int spentBefore = smmLSpent(group);
	int planned;
	int todo;
	boolean [skill] expected;
	foreach i, row in smmLRows {
		if (row.group != group) continue;
		planned += smmLHandle(row, act, closeOn, expected, planned);
		if (smmLStop) break;
	}
	foreach i, row in smmLRows if (row.group == group && !smmLDone(row)) todo += 1;
	string ceiling = to_string(smmLTotalCeiling(group), "%,d");
	if (act) smmLSay("done: spent " + to_string(smmLSpent(group) - spentBefore, "%,d") + " Meat now, " + to_string(smmLSpent(group), "%,d")
		+ " in all runs, of at most " + ceiling + "; " + todo + " left in this group", todo == 0 ? "green" : "blue");
	else print("Preview only, nothing changed. A run would spend about " + to_string(planned, "%,d") + " Meat; " + to_string(spentBefore, "%,d")
		+ " of at most " + ceiling + " is spent already. To do it: smmLearnSkills " + (group == "later" ? "later " : "") + "run", "blue");
}

// ---------------------------------------------------------------------------
// The command

string smmLStartBlock(boolean act) {
	if (my_id().to_int() < 1) return "log in first";
	if (current_round() > 0 || handling_choice()) return "finish the current fight or choice first";
	if (!act) return "";
	if (!can_interact()) return "it only runs in unrestricted aftercore";
	if (get_property("smm.daily.active") != "" || get_property("smm.daily.buyFence") != "" || get_property("smm.daily.fenced") != "")
		return "smmdaily is running or left its locks behind; let it finish first (or see smmdaily reset and unfence)";
	if (smmSpendDryRun()) return "smm.spend.dryRun is true, so nothing may be bought";
	return "";
}

void smmLCommand(string command) {
	command = replace_all(create_matcher("\\s+", replace_all(create_matcher("^\\s+|\\s+$", command.to_lower_case()), "")), " ");
	string group = command.starts_with("later") ? "later" : "now";
	boolean act;
	switch (command) {
		case "": case "preview": case "later": case "later preview": break;
		case "run": case "later run": act = true; break;
		case "reset":
			if (my_id().to_int() < 1) {
				print("smmLearnSkills: log in first.", "red"); // or it would look at the wrong settings
				return;
			}
			print("Forgot the unconfirmed step: " + (get_property(kSmmLPendingKey) == "" ? "there was none" : get_property(kSmmLPendingKey)));
			set_property(kSmmLPendingKey, "");
			return;
		default: abort("Use smmLearnSkills [run] | later [run] | reset");
	}
	string block = smmLStartBlock(act);
	if (block != "") {
		print("smmLearnSkills: " + block + ".", "red");
		return;
	}
	SmmDCCPhase close = smmDCCPhaseFrom(smmGameDate(), smmDCCNoticeDateFrom(get_property("smm.daily.crimboClosingNotice"), get_property(kSmmDCCNoticeKey)));
	if (act) smmSpendDayStart(); // the day's opening Meat is the Meat before these purchases
	print("smmLearnSkills, " + (group == "later" ? "later group (grimoires and SLEEP(5))" : "approved group") + (act ? "" : ", preview") + ":", "blue");
	smmLGo(group, act, close.closeOn);
}

void main(string... words) {
	string command;
	foreach i, word in words command += " " + word;
	smmLCommand(command);
}
