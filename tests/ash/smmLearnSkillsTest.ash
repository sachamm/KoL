// Offline tests for scripts/smmLearnSkills.ash (#567): a small fake game.
import <smmLearnSkills.ash>
import <smmDailyTasks.ash>

int checks = 0;
int failures = 0;
void check(boolean ok, string what) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL " + what, "red");
	}
}

void list(item it, int quantity, int price) {
	SmmMallListing tier;
	tier.quantity = quantity;
	tier.price = price;
	smmLTestMall[it][count(smmLTestMall[it])] = tier;
}
item overclock = $item[OVERCLOCK(10) rom chip];
item schematic = $item[dedigitizer schematic: OVERCLOCK(10) rom chip];

// The plan's prices on 2026-12-24, and the copies held on 2026-12-05.
void fresh() {
	clear(smmLTestProps); clear(smmLTestKnown); clear(smmLTestHeld); clear(smmLTestMall); clear(smmLTestActions);
	smmLTestMode = true;
	smmLTestFault = "";
	smmLTestBlock = "";
	smmLTestShopOpen = true;
	smmLTestMeat = 90000000;
	smmLTestHeld["inventory", kSmmLZero] = 978;
	foreach it in $items[Shanty: Only Dogs Love a Drunken Sailor, Shanty: Let's Beat Up This Drunken Sailor, Shanty: Look At That Drunken Sailor Dance, Shanty: I'm Smarter Than a Drunken Sailor, Asleep in the Cemetery]
		smmLTestHeld["inventory", it] = 1;
	smmLTestHeld["Hagnk's", $item[Travels with Jerry]] = 11;
	smmLTestHeld["Hagnk's", $item[Maxing, Relaxing]] = 17;
	smmLTestHeld["Hagnk's", $item[Asleep in the Cemetery]] = 24;
	smmLTestHeld["Hagnk's", $item[Sensual Massage for Creeps]] = 10;
	smmLTestHeld["Hagnk's", $item[Trash, a Memoir]] = 1;
	smmLTestHeld["display", kSmmLOne] = 1598;
	list(overclock, 1, 104000);
	list(schematic, 1, 55000);
	list(kSmmLOne, 200, 110); list(kSmmLOne, 2000, 123);
	list(kSmmLZero, 5000, 101);
	list($item[zero-trust tanktop], 1, 26000);
	list($item[dedigitizer schematic: zero-trust tanktop], 1, 8500);
	list($item[STATS+++ rom chip], 1, 144000);
	list($item[dedigitizer schematic: STATS+++ rom chip], 1, 89000);
	list($item[SLEEP(5) rom chip], 1, 114000);
	list($item[dedigitizer schematic: SLEEP(5) rom chip], 1, 102000);
	list($item[The Western Look], 2, 3700000);
	list(to_item(8704), 1, 26000);
	list($item[The Joy of Wassailing], 1, 50000);
	list($item[Ghost Pinching Quarterly], 1, 213000);
	list($item[Dinsey Maintenance Manual], 1, 217000);
	list($item[Psycho From The Heat], 1, 219000);
	list($item[Scratch-and-Sniff Guide to Dinseylandfill], 1, 242000);
	list($item[Grimoire of Sloth], 5, 395000);
	list($item[Grimoire of Pride], 5, 319000);
	list($item[Grimoire of Gluttony], 5, 355000);
	list($item[Grimoire of Envy], 5, 368000);
	list($item[Grimoire of Lust], 5, 512000);
	list($item[Grimoire of Greed], 5, 1562000);
}
int did(string what) {
	int n = 0;
	foreach i, action in smmLTestActions if (action.starts_with(what)) n += 1;
	return n;
}
int spent(string group) { return smmLTestProps[kSmmLSpentPrefix + group].to_int(); }
SmmLRow rowOf(item book) {
	SmmLRow none;
	foreach i, row in smmLRows if (row.book == book) return row;
	return none;
}

void main() {
	// The rows against KoLmafia's data
	int now;
	int later;
	foreach i, row in smmLRows {
		if (row.group == "now") now += 1; else later += 1;
		check(row.book != $item[none] && !smmLNever(row.book), "row " + i + " names a book it may use");
		check(row.teaches == $skill[none] ? row.book == $item[zero-trust tanktop] : row.book.skill == row.teaches && row.teaches.permable, row.book + " teaches " + row.teaches);
		check(row.ceiling <= 0 || row.book.tradeable, row.book + " can be bought");
		if (row.schematic == $item[none]) continue;
		int [item] cost = sell_cost($coinmaster[The Dedigitizer], row.book);
		check(count(cost) == 3 && cost[row.schematic] == 1 && cost[kSmmLOne] == row.ones && cost[kSmmLZero] == row.zeroes, row.book + " has KoLmafia's recipe");
	}
	check(now == 19 && later == 7, "nineteen rows now, seven later");
	check(kSmmLOne.name == "1" && kSmmLZero.name == "0", "the ones and zeroes are the CyberRealm items, not item numbers 1 and 0");
	check(to_item("1") == kSmmLOne && to_item("0") == kSmmLZero, "the day's price audit finds them by name");
	check(smmLNever($item[The Art of Slapfighting]) && smmLNever($item[A Crimbo Carol, Ch. 5]) && smmLNever($item[A Crimbo Carol, Ch. 5 (used)]) && smmLNever($item[Grimoire of Wrath]), "the books that wait, and Wrath, are never used");
	SmmLRow carol;
	carol.book = $item[A Crimbo Carol, Ch. 5];
	carol.teaches = carol.book.skill;
	boolean [skill] none;
	check(smmLRowBlock(carol, true, none) != "", "a row for one of them is refused");
	foreach t in smmDTaskIndex check(!smmDTasks[smmDTaskIndex[t]].do_fn.starts_with("smmL"), "no smmdaily task runs the helper: " + t);

	// The whole approved group
	fresh();
	smmLGo("now", false, false);
	check(count(smmLTestActions) == 0 && count(smmLTestProps) == 0, "a preview does nothing and writes no setting");
	smmLGo("now", true, false);
	foreach i, row in smmLRows if (row.group == "now") check(smmLDone(row), "learned or held: " + smmLName(row));
	check(did("read") == 18 && did("buy 1 8918") == 1, "one book is read for each skill");
	check(did("craft") == 3 && did("buy 1 " + overclock.to_int()) == 0, "the chips and the tanktop are crafted when that is cheaper");
	check(did("buy 200 11788 at 110") == 2 && did("buy 56 11788 at 123") == 2 && did("buy 32 11788 at 110") == 1 && did("buy 64 11789") == 0, "ones are bought and held zeroes are used");
	check(smmLTestHeld["display", kSmmLOne] == 1598 && did("take display") == 0, "the Display Case is untouched");
	check(smmLTestHeld["Hagnk's", $item[Maxing, Relaxing]] == 16 && smmLTestHeld["Hagnk's", $item[Asleep in the Cemetery]] == 24, "at most one copy is taken, and none when one is in hand");
	check(spent("now") == 90000000 - smmLTestMeat && spent("now") > 4500000 && spent("now") <= 5400000, "the Meat spent is measured: " + spent("now"));
	check(smmLTestProps[kSmmSpendSpentKey].to_int() == spent("now"), "it is booked as smmSpend's own buying");
	check(smmLTestProps[kSmmLPendingKey] == "", "no step is left unconfirmed");
	int actions = count(smmLTestActions);
	smmLGo("now", true, false);
	check(count(smmLTestActions) == actions, "a second run does nothing");

	// The day's ledger and the purchase log agree
	SmmDPurchaseBooking booked = smmDBookPurchaseLog("\nbuy 256 1 for 110 each from shop #123 on 20261225\nbuy 1 The Western Look for 3700000 each from shop #5 on 20261225\n", 3728160, 0, 0, 0);
	check(booked.count == 2 && booked.total == 3728160 && booked.operating == 0, "the log reader doesn't count the purchases twice");
	fresh();
	smmLTestProps[kSmmSpendCloseKey] = "600000000";
	smmLBook(1000000);
	check(smmLTestProps[kSmmSpendCloseKey] == "599000000", "a purchase after the close isn't charged to the next day");

	// Prices and ceilings
	fresh();
	clear(smmLTestMall[$item[The Western Look]]);
	list($item[The Western Look], 1, 4070001);
	smmLGo("now", true, false);
	check(!smmLTestKnown[$skill[Steely-Eyed Squint]] && did("buy 1 8918") == 0 && smmLTestKnown[$skill[Pyromania]], "a price over its ceiling is skipped and the rest goes on");
	fresh();
	clear(smmLTestMall[schematic]);
	smmLGo("now", true, false);
	check(did("buy 1 " + overclock.to_int() + " at 104000") == 1, "without a schematic for sale the finished chip is bought");
	fresh();
	smmLTestProps[kSmmLSpentPrefix + "now"] = "5390000";
	smmLGo("now", true, false);
	check(did("buy") == 0 && did("read") == 9, "the total ceiling covers earlier runs, and held books are still read");
	fresh();
	smmLTestMeat = 1000;
	smmLGo("now", true, false);
	check(did("buy") == 0, "nothing is bought without the Meat on hand");
	fresh();
	smmLTestBlock = "Museum pause";
	smmLGo("now", true, false);
	check(did("buy") == 0 && did("read") == 9, "smmSpend's block list is respected");
	fresh();
	smmLTestShopOpen = false;
	smmLGo("now", true, false);
	check(did("craft") == 0 && smmLTestKnown[$skill[OVERCLOCK(10)]], "a closed Dedigitizer leaves the mall");
	fresh();
	clear(smmLTestMall[overclock]); clear(smmLTestMall[schematic]);
	smmLGo("now", true, false);
	check(did("craft " + $item[zero-trust tanktop].to_int()) == 0 && did("buy 1 " + $item[zero-trust tanktop].to_int()) == 0, "the tanktop waits for OVERCLOCK(10)");
	fresh();
	smmLTestHeld["Hagnk's", $item[Travels with Jerry]] = 0;
	list($item[Travels with Jerry], 5, 100);
	smmLGo("now", true, false);
	check(!smmLTestKnown[$skill[Mudbath]] && did("buy 1 " + $item[Travels with Jerry].to_int()) == 0, "a held-only book is never bought");

	// Failures
	fresh();
	smmLTestFault = "buy.none";
	smmLGo("now", true, false);
	check(smmLTestProps[kSmmLPendingKey] == "" && smmLTestMeat == 90000000 && spent("now") == 0, "a listing that is gone costs nothing and leaves nothing open");
	check(did("buy 1 8918") == 1, "and is not tried again in the same run");
	fresh();
	smmLTestKnown[$skill[OVERCLOCK(10)]] = true;
	smmLTestHeld["inventory", $item[zero-trust tanktop]] = 1;
	smmLTestFault = "buy.lost";
	smmLGo("now", true, false);
	check(count(smmLTestActions) == 1 && smmLTestProps[kSmmLPendingKey].starts_with("buy|8918|0|"), "Meat gone without the book stops the run at once");
	smmLTestFault = "";
	smmLGo("now", true, false);
	check(count(smmLTestActions) == 1, "a rerun does not buy it again");
	smmLTestHeld["inventory", $item[The Western Look]] = 1;
	smmLGo("now", false, false);
	check(smmLTestProps[kSmmLPendingKey] != "", "a preview leaves the unconfirmed step recorded");
	smmLGo("now", true, false);
	check(smmLTestKnown[$skill[Steely-Eyed Squint]] && did("buy 1 8918") == 1, "once the book turns up, a rerun reads it");
	fresh();
	smmLTestFault = "craft.lost";
	smmLGo("now", true, false);
	check(did("craft") == 1 && did("read") == 0, "a craft that used its parts and made nothing stops the run");
	smmLGo("now", true, false);
	check(did("craft") == 1, "and is not repeated");
	fresh();
	smmLTestFault = "read.lost";
	smmLGo("now", true, false);
	check(did("read") == 1 && smmLTestProps[kSmmLPendingKey].starts_with("read|"), "a book used up without the skill stops the run");
	smmLTestKnown[$skill[OVERCLOCK(10)]] = true;
	smmLTestFault = "";
	smmLGo("now", true, false);
	check(did("read " + overclock.to_int()) == 1 && smmLTestKnown[$skill[Mudbath]], "if the skill shows up later, a rerun goes on");
	fresh();
	smmLTestFault = "read.nothing";
	smmLGo("now", true, false);
	int bought = did("buy");
	smmLTestFault = "";
	smmLGo("now", true, false);
	check(did("buy 1 8918") == 1 && smmLTestKnown[$skill[Steely-Eyed Squint]], "a read that did nothing keeps the copy, and the rerun reads it without buying");
	fresh();
	SmmLRow chip = rowOf(overclock);
	smmLTestHeld["inventory", schematic] = 1;
	smmLTestHeld["inventory", kSmmLOne] = 100;
	check(smmLCraft(chip) && did("buy") == 1 && did("buy 156 11788 at 110") == 1, "parts left from an earlier run are used, and only the rest is bought");
	fresh();
	smmLTestHeld["inventory", schematic] = 1;
	clear(smmLTestMall[schematic]);
	smmLGo("now", true, false);
	check(did("craft " + overclock.to_int()) == 1 && did("buy 1 " + overclock.to_int()) == 0 && smmLTestKnown[$skill[OVERCLOCK(10)]], "a run with a held schematic crafts even when the mall lists none");
	fresh();
	clear(smmLTestMall[kSmmLOne]);
	list(kSmmLOne, 255, 100); list(kSmmLOne, 1, 300);
	smmLGo("now", true, false);
	check(did("buy 255 11788 at 100") == 2 && did("buy 1 11788 at 300") == 2 && did("craft " + overclock.to_int()) == 1, "each price is its own purchase, so one dear listing doesn't strand the schematic");
	SmmLRoute mall;
	mall.way = "buy"; mall.value = 100; mall.cash = 100;
	SmmLRoute crafted;
	crafted.way = "craft"; crafted.value = 110; crafted.cash = 40;
	check(smmLRouteFrom(mall, crafted, 120, 1000, 1000).way == "buy", "the cheaper route by value is taken");
	check(smmLRouteFrom(mall, crafted, 120, 50, 1000).way == "craft" && smmLRouteFrom(mall, crafted, 120, 1000, 50).way == "craft", "unless only the other one can be paid for");
	check(smmLRouteFrom(mall, crafted, 99, 1000, 1000).way == "", "and neither above the ceiling");
	fresh();
	chip.ceiling = 60000;
	check(!smmLCraft(chip) && did("buy") == 1 && did("craft") == 0, "a craft stops when its parts pass the row's ceiling");

	// The later group
	fresh();
	smmLGo("later", true, false);
	check(count(smmLTestActions) == 0, "before the close neither a grimoire nor SLEEP(5) is bought");
	smmLTestKnown[$skill[Sloth Enthusiast]] = true;
	smmLGo("later", true, false);
	check(count(smmLTestActions) == 2 && smmLTestKnown[$skill[SLEEP(5)]], "SLEEP(5) alone is bought once Sloth is known");
	fresh();
	smmLGo("later", true, true);
	foreach i, row in smmLRows if (row.group == "later") check(smmLDone(row), "learned at the close: " + smmLName(row));
	check(spent("later") == 3625000 && spent("now") == 0, "each group has its own total");
	fresh();
	clear(smmLTestMall[$item[Grimoire of Sloth]]);
	smmLGo("later", true, true);
	check(!smmLTestKnown[$skill[SLEEP(5)]] && smmLTestKnown[$skill[Greed Enthusiast]], "SLEEP(5) is refused when Sloth could not be had");
	fresh();
	smmLGo("later", false, true);
	check(count(smmLTestActions) == 0, "the later preview does nothing either");
	smmLTestMode = false;
	check(smmLStartBlock(false) != "" && smmLStartBlock(true) != "", "logged out, the command refuses");

	if (failures == 0) print("PASS smmLearnSkillsTest: " + checks + " checks", "green");
	else print("FAILED smmLearnSkillsTest: " + failures + " of " + checks, "red");
}
