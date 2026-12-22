// The close-of-day Crimbo P&L (#393, council plan 5.3): its pure parts.
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

SmmDCLTurn turn(string kind, string pos, string elem, string items) {
	SmmDCLTurn t;
	t.kind = kind;
	t.pos = pos;
	t.element = elem;
	t.items = items;
	return t;
}

SmmDLine note(string task, string text) {
	SmmDLine l;
	l.epoch = "20261220:231:1";
	l.task = task;
	l.event = "NOTE";
	l.note = text;
	return l;
}

void main() {
	string epoch = "20261220:231:1";
	SmmDCLTurn [string] log;
	log[epoch + "|100|446,467"] = turn("pile", "446,467", "hot", "Hell ruby:102");      // ++ quadrant, model 92
	log[epoch + "|101|-58,-634"] = turn("pile", "-58,-634", "spooky", "Hell hematite:66"); // model 73
	log[epoch + "|102|465,-630"] = turn("pile", "465,-630", "hot", "Hell ruby:600");    // the Giant Vein
	log[epoch + "|103|-1,-2"] = turn("vein", "-1,-2", "", "Hell diamond:5");
	log[epoch + "|104|-1,-228"] = turn("vein", "-1,-228", "", "Hell amethyst:3");
	log[epoch + "|104|151,579"] = turn("skip", "151,579", "hot", "");
	log["20261219:231:1|90|1,1"] = turn("pile", "1,1", "hot", "Hell ruby:50");          // another day
	float [string] pe = { "physical": 1710.0, "hot": 648.0, "spooky": 538.0, "sleaze": 280.0 };

	check(smmDCPnlDistance("446,467") == 645.76 && smmDCPnlDistance("3,4") == 5.0 && smmDCPnlDistance("x") == 0.0, "distance from the position, two decimals");
	SmmDCPnlLab lab = smmDCPnlLabFrom(log, epoch, pe, 5175.0);
	check(lab.turns == 5 && lab.piles == 2 && lab.giants == 1 && lab.veins == 2 && lab.skips == 1, "turns by kind, the other day left out: " + lab.turns + "/" + lab.piles + "/" + lab.giants + "/" + lab.veins + "/" + lab.skips);
	check(lab.gems["hot"] == 702 && lab.gems["spooky"] == 66 && lab.gems["physical"] == 5 && lab.gems["sleaze"] == 3, "gems by element");
	check(lab.pileGems == 168 && round(lab.pileModel) == 92 + 73, "pile gems against the model: " + lab.pileGems + " / " + lab.pileModel);
	check(lab.giantGems == 600 && lab.veinGems == 8, "the Giant Vein and veins apart");
	float value = 702 * 648.0 + 66 * 538.0 + 5 * 1710.0 + 3 * 280.0;
	check(lab.value - value < 0.5 && value - lab.value < 0.5, "value at the gem prices: " + lab.value);
	check(lab.belowFloor == 1, "the amethyst vein (840) is the one turn under the floor");

	// garbo's share: raw encounter Meat, items acquired, purchases apart
	string session = " > smmDaily garbo BEGIN 20261220:231:1|garbo|1\n"
		+ "\n[1000] Barf Mountain\nEncounter: garbage tourist\nYou gain 9,000 Meat\nYou acquire an item: FunFunds&trade;\n"
		+ "\n[1001] The Neverending Party\nEncounter: party girl\nYou gain 1,500 Meat\nYou acquire bag of park garbage (2)\n"
		+ "\nbuy 1 one-day ticket to Dinseylandfill for 119,911 each from shop #1 on 20261220\nYou acquire an item: one-day ticket to Dinseylandfill\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo|1\n"
		+ "\n[1002] Barf Mountain\nEncounter: garbage tourist\nYou gain 50,000 Meat\n"  // between segments: not garbo's
		+ "\n > smmDaily garbo BEGIN 20261219:231:1|garbo.final|2\n\n[900] Barf Mountain\nEncounter: x\nYou gain 7 Meat\n\n > smmDaily garbo END 20261219:231:1|garbo.final|2\n"
		+ " > smmDaily garbo BEGIN 20261220:231:1|garbo.final|3\n"
		+ "\n[1003] Barf Mountain\nEncounter: garbage tourist\nYou gain 8,000 Meat\nYou acquire an item: FunFunds&trade;\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo.final|3\n";
	SmmDCPnlGarbo [string] garbo = smmDCPnlGarboFrom(session, epoch);
	check(count(garbo) == 2 && (garbo contains "garbo") && (garbo contains "garbo.final"), "one entry per garbo task of the epoch");
	SmmDCPnlGarbo g = garbo["garbo"];
	check(g.segments == 1 && g.rawMeat == 10500 && g.turns == 2 && g.barfTurns == 1 && g.barfMeat == 9000, "raw Meat over encounter turns: " + g.rawMeat + " / " + g.turns + " / " + g.barfTurns);
	check(g.spent == 119911 && !(g.items contains "one-day ticket to Dinseylandfill"), "a purchase is spend, not a gain");
	check(g.itemCount == 3 && g.items["bag of park garbage"] == 2 && g.items["FunFunds&trade;"] == 1, "session item deltas");
	check(garbo["garbo.final"].rawMeat == 8000 && garbo["garbo.final"].segments == 1, "another epoch's segment and Meat between segments are left out");
	check(count(smmDCPnlGarboFrom("", epoch)) == 0 && count(smmDCPnlGarboFrom(session, "")) == 0, "nothing to read: nothing");

	// Purchases are matched to their delivery; a segment counts only at its END.
	string cut = " > smmDaily garbo BEGIN 20261220:231:1|garbo|10\n"
		+ "\n[2000] Barf Mountain\nEncounter: garbage tourist\nYou gain 5,000 Meat\n"
		+ "\nbuy 2 bag of park garbage for 100 each from shop #1 on 20261220\nYou acquire an item: tiny plastic sword\n"
		+ "\nYou acquire bag of park garbage (3)\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo|10\n"
		+ " > smmDaily garbo BEGIN 20261220:231:1|garbo|11\n"                 // cut short by the next BEGIN
		+ "\n[2001] Barf Mountain\nEncounter: garbage tourist\nYou gain 7,000 Meat\nYou acquire an item: lost item\n"
		+ " > smmDaily garbo BEGIN 20261220:231:1|garbo|12\n"
		+ "\n[2002] Barf Mountain\nEncounter: garbage tourist\nYou gain 1,000 Meat\n"
		+ " > smmDaily garbo END 20261220:231:1|garbo|99\n"                   // not this segment's END
		+ " > smmDaily garbo BEGIN 20261220:231:1|garbo.final|13\n"
		+ "\n[2003] Barf Mountain\nEncounter: garbage tourist\nYou gain 2,000 Meat\n"; // the log ends
	SmmDCPnlGarbo [string] cuts = smmDCPnlGarboFrom(cut, epoch);
	SmmDCPnlGarbo c = cuts["garbo"];
	check(c.segments == 1 && c.rawMeat == 5000 && c.turns == 1 && c.unfinished == 2, "only the ended segment counts: " + c.segments + "/" + c.rawMeat + "/" + c.unfinished);
	check(c.spent == 200 && c.itemCount == 2 && c.items["tiny plastic sword"] == 1 && c.items["bag of park garbage"] == 1 && !(c.items contains "lost item"),
		"the unrelated drop next to a buy is a gain, the 2 bought are not, the third is: " + c.itemCount);
	check(cuts["garbo.final"].segments == 0 && cuts["garbo.final"].rawMeat == 0 && cuts["garbo.final"].unfinished == 1, "a segment the log cuts off is unfinished");
	// Consumed after it was acquired: no gain; a reusable item used from stock
	// costs nothing; another epoch's BEGIN ends an open segment.
	string usedLog = " > smmDaily garbo BEGIN 20261220:231:1|garbo|20\n"
		+ "\n[3000] Barf Mountain\nEncounter: garbage tourist\nYou gain 4,000 Meat\nYou acquire fortune cookie (3)\n"
		+ "\nuse 1 SongBoom&trade; BoomBox\nuse 2 fortune cookie\nYou acquire an item: lucky ticket\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo|20\n"
		+ " > smmDaily garbo BEGIN 20261220:231:1|garbo|21\n"
		+ "\n[3001] Barf Mountain\nEncounter: garbage tourist\nYou gain 6,000 Meat\nYou acquire an item: stray gain\n"
		+ " > smmDaily garbo BEGIN 20261221:231:1|garbo|22\n"
		+ " > smmDaily garbo END 20261221:231:1|garbo|22\n"
		+ " > smmDaily garbo END 20261220:231:1|garbo|21\n";
	SmmDCPnlGarbo used = smmDCPnlGarboFrom(usedLog, epoch)["garbo"];
	check(used.items["fortune cookie"] == 1 && used.items["lucky ticket"] == 1 && used.itemCount == 2 && !(used.items contains "SongBoom&trade; BoomBox"),
		"3 cookies acquired, 2 eaten: 1 gained; the BoomBox is no loss: " + used.itemCount);
	check(used.segments == 1 && used.rawMeat == 4000 && used.unfinished == 1 && !(used.items contains "stray gain"),
		"another epoch's BEGIN ends the open segment: " + used.segments + "/" + used.rawMeat + "/" + used.unfinished);
	string [int] cutLines = smmDCPnlLines(epoch, lab, pe, 5175.0, cuts, pe, 0, 0);
	check(cutLines[3].contains_text("(2 unfinished segments left out)") && cutLines[4].contains_text("(1 unfinished segment left out)"), cutLines[3] + " / " + cutLines[4]);

	// Agent review: a counted "an item:" line, a stray END, other Meat,
	// diet.finish's garbo, and crafts the made counter misses.
	int [string] leaf;
	check(smmDCPnlAcquire("You acquire an item: inflammable leaf (2)", leaf) && leaf["inflammable leaf"] == 2, "a count on an 'an item:' line");
	check(!smmDCPnlAcquire("You acquire an effect: Fishy (10)", leaf) && !smmDCPnlAcquire("You acquire 5 adventures", leaf) && count(leaf) == 1, "effects and plain text are no items");
	string stray = " > smmDaily garbo BEGIN 20261220:231:1|garbo|30\n"
		+ " > smmDaily garbo END 20261220:231:1|garbo|31\n"
		+ "\n[4000] Barf Mountain\nEncounter: garbage tourist\nYou gain 9,999 Meat\nYou acquire an item: unrelated gain\n"
		+ " > smmDaily garbo END 20261220:231:1|garbo|30\n"
		+ " > smmDaily garbo BEGIN 20261220:231:1|diet.finish|40\n"
		+ "\n[4001] Barf Mountain\nEncounter: garbage tourist\nYou gain 3,000 Meat\n"
		+ "\n > smmDaily garbo END 20261220:231:1|diet.finish|40\n";
	SmmDCPnlGarbo [string] strays = smmDCPnlGarboFrom(stray, epoch);
	check(strays["garbo"].unfinished == 1 && strays["garbo"].segments == 0 && strays["garbo"].rawMeat == 0 && strays["garbo"].itemCount == 0,
		"a stray END ends the open segment; what follows is no one's");
	string [int] strayLines = smmDCPnlLines(epoch, lab, pe, 5175.0, strays, pe, 0, 0);
	check(strayLines[4].starts_with("diet.finish: raw Meat 3000 over 1 encounter turns"), "diet.finish's garbo is reported: " + strayLines[4]);
	string garboLine = smmDCPnlLines(epoch, lab, pe, 5175.0, garbo, pe, 0, 0)[3];
	check(garboLine.contains_text("other 1 turns, 1500 Meat"), "other encounter Meat: " + garboLine);
	// A later segment's use takes back an earlier segment's gain; a copier's
	// sheet coming back is no gain.
	string twoSeg = " > smmDaily garbo BEGIN 20261220:231:1|garbo|50\n"
		+ "\n[5000] Barf Mountain\nEncounter: garbage tourist\nYou gain 100 Meat\nYou acquire fortune cookie (3)\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo|50\n"
		+ " > smmDaily garbo BEGIN 20261220:231:1|garbo|51\n"
		+ "\nuse 3 fortune cookie\nuse 2 Mayam Calendar\n"
		+ "\n[5001] Barf Mountain\nEncounter: Spooky Putty monster\nYou gain 100 Meat\nYou acquire an item: Spooky Putty sheet\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo|51\n";
	SmmDCPnlGarbo two = smmDCPnlGarboFrom(twoSeg, epoch)["garbo"];
	check(two.segments == 2 && two.itemCount == 0 && count(two.items) == 0,
		"the cookies the second segment ate are no gain; the putty sheet is a return; the calendar is stock: " + two.itemCount);
	SmmDLine [int] journal;
	journal[1] = note("crimbo.shop.early", "crafted familiar shackle from 100 spare Hell diamonds");
	journal[2] = note("crimbo.shop.close", "made 2 bottle of Lacryma Diaboli from 10 Hell emerald");
	journal[3] = note("crimbo.shop.close", "made 1 snow devil for Museum from 100 spare Hell sapphire");
	journal[4] = note("crimbo.grimoires", "crafted Grimoire of Gluttony copy #1 for 1,000 spare Hell amethysts");
	journal[5] = note("crimbo.store", "listed 2 bottle of Lacryma Diaboli at 29997");
	SmmDLine other = note("crimbo.shop.close", "made 5 x from 10 y");
	other.epoch = "20261219:231:1";
	journal[6] = other;
	check(smmDCPnlMadeFrom(journal, epoch) == 4, "the shop's crafts from the journal, 100-gem ones and the shackle included: " + smmDCPnlMadeFrom(journal, epoch));

	float [string] itemValues = { "FunFunds&trade;": 3000.0 };
	string [int] lines = smmDCPnlLines(epoch, lab, pe, 5175.0, garbo, itemValues, 4, 7);
	check(lines[0] == "Crimbo P&L " + epoch, "a header");
	check(lines[1].contains_text("5 turns (2 piles, 1 Giant Vein, 2 veins), 1 zero-turn pile visits") && lines[1].contains_text("against the floor 5175 (1 turns under it)"), lines[1]);
	check(lines[2].contains_text("piles 168 of 165 gems (102%)") && lines[2].contains_text("Giant Vein 600 (700 modelled)") && lines[2].contains_text("veins 8 (4.0 a vein)"), lines[2]);
	check(lines[3].starts_with("garbo: raw Meat 10500 over 2 encounter turns") && lines[3].contains_text("items 3 worth 3000 (2 unvalued); bought 119911; net -106411"), lines[3]);
	check(lines[4].starts_with("garbo.final: raw Meat 8000"), lines[4]);
	check(lines[5] == "store: made 4 items at A Demonic Store, listed 7 copies", lines[5]);

	// Agent review 2: consuming a bought item must draw from boughtOnHand before farmed gains
	// (within one segment and across segments), trimmed multi-item splits, and post-event report gating.
	string buyUseSame = " > smmDaily garbo BEGIN 20261220:231:1|garbo|60\n"
		+ "\n[6000] Barf Mountain\nEncounter: angry tourist\nYou gain 500 Meat\nYou acquire an item: how to avoid scams\n"
		+ "\nbuy 2 how to avoid scams for 1,000 each from shop #1 on 20261220\nYou acquire how to avoid scams (2)\n"
		+ "\nuse 2 how to avoid scams\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo|60\n";
	SmmDCPnlGarbo bu1 = smmDCPnlGarboFrom(buyUseSame, epoch)["garbo"];
	check(bu1.spent == 2000 && bu1.items["how to avoid scams"] == 1 && bu1.itemCount == 1,
		"within one segment: using 2 bought copies keeps the 1 farmed copy: " + bu1.spent + "/" + bu1.items["how to avoid scams"] + "/" + bu1.itemCount);

	string buyUseAcross = " > smmDaily garbo BEGIN 20261220:231:1|garbo|61\n"
		+ "\n[6001] Barf Mountain\nEncounter: angry tourist\nYou gain 500 Meat\nYou acquire how to avoid scams (2)\n"
		+ "\nbuy 2 how to avoid scams for 1,000 each from shop #1 on 20261220\nYou acquire how to avoid scams (2)\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo|61\n"
		+ " > smmDaily garbo BEGIN 20261220:231:1|garbo|62\n"
		+ "\nuse 3 how to avoid scams\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo|62\n";
	SmmDCPnlGarbo bu2 = smmDCPnlGarboFrom(buyUseAcross, epoch)["garbo"];
	check(bu2.spent == 2000 && bu2.items["how to avoid scams"] == 1 && bu2.itemCount == 1,
		"across segments: using 3 draws the 2 bought first, then 1 of the 2 farmed, leaving 1: " + bu2.spent + "/" + bu2.items["how to avoid scams"] + "/" + bu2.itemCount);

	// Pre-review: seg 1 buys 1, unfinished seg 2 uses 1 (discarded), seg 3 farms 1 and uses 1:
	// seg 3 must draw from seg 1's bought copy so its farmed copy survives.
	string buyThenFarmUse = " > smmDaily garbo BEGIN 20261220:231:1|garbo|63\n"
		+ "\nbuy 1 how to avoid scams for 1,000 each from shop #1 on 20261220\nYou acquire an item: how to avoid scams\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo|63\n"
		+ " > smmDaily garbo BEGIN 20261220:231:1|garbo|64\n"
		+ "\nuse 1 how to avoid scams\n" // unfinished: must not consume seg 1's bought copy
		+ " > smmDaily garbo BEGIN 20261220:231:1|garbo|65\n"
		+ "\n[6002] Barf Mountain\nEncounter: angry tourist\nYou gain 500 Meat\nYou acquire an item: how to avoid scams\n"
		+ "\nuse 1 how to avoid scams\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo|65\n";
	SmmDCPnlGarbo bu3 = smmDCPnlGarboFrom(buyThenFarmUse, epoch)["garbo"];
	check(bu3.spent == 1000 && bu3.items["how to avoid scams"] == 1 && bu3.itemCount == 1 && bu3.unfinished == 1,
		"seg 3 draws from seg 1's bought copy before its own farmed copy; unfinished seg 2 is transactional: " + bu3.spent + "/" + bu3.items["how to avoid scams"] + "/" + bu3.unfinished);

	// Pre-review: failed and partially fulfilled buys charge only delivered units and expire before subsequent drops.
	string failedBuy = " > smmDaily garbo BEGIN 20261220:231:1|garbo|66\n"
		+ "\nbuy 2 how to avoid scams for 1,000 each from shop #1 on 20261220\n" // failed: 0 delivered
		+ "\n[6003] Barf Mountain\nEncounter: angry tourist\nYou gain 500 Meat\nYou acquire an item: how to avoid scams\n"
		+ "\nbuy 3 bag of park garbage for 100 each from shop #1 on 20261220\nYou acquire an item: bag of park garbage\n" // partial: 1 of 3 delivered
		+ "\n[6004] Barf Mountain\nEncounter: garbage tourist\nYou gain 500 Meat\nYou acquire an item: bag of park garbage\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo|66\n";
	SmmDCPnlGarbo fb = smmDCPnlGarboFrom(failedBuy, epoch)["garbo"];
	check(fb.spent == 100 && fb.items["how to avoid scams"] == 1 && fb.items["bag of park garbage"] == 1 && fb.itemCount == 2,
		"unfulfilled buys charge only delivered units and do not swallow later drops: " + fb.spent + "/" + fb.items["how to avoid scams"] + "/" + fb.items["bag of park garbage"]);

	// Pre-review 2: cross-task consumption (garbo -> garbo.final) offsets garbo's gain
	// transactionally on END, while an unfinished consuming segment does not.
	string crossTask = " > smmDaily garbo BEGIN 20261220:231:1|garbo|70\n"
		+ "\n[7000] Barf Mountain\nEncounter: garbage tourist\nYou gain 500 Meat\nYou acquire fortune cookie (2)\n"
		+ "\nbuy 1 how to avoid scams for 1,000 each from shop #1 on 20261220\nYou acquire an item: how to avoid scams\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo|70\n"
		+ " > smmDaily garbo BEGIN 20261220:231:1|garbo.final|71\n"
		+ "\nuse 2 fortune cookie\n" // unfinished: must not erase garbo's cookies
		+ " > smmDaily garbo BEGIN 20261220:231:1|garbo.final|72\n"
		+ "\n[7001] Barf Mountain\nEncounter: angry tourist\nYou gain 500 Meat\nYou acquire an item: how to avoid scams\n"
		+ "\nuse 1 fortune cookie\nuse 1 how to avoid scams\n"
		+ "\n > smmDaily garbo END 20261220:231:1|garbo.final|72\n";
	SmmDCPnlGarbo [string] ct = smmDCPnlGarboFrom(crossTask, epoch);
	check(ct["garbo"].items["fortune cookie"] == 1 && ct["garbo"].itemCount == 1
		&& ct["garbo.final"].items["how to avoid scams"] == 1 && ct["garbo.final"].itemCount == 1
		&& ct["garbo.final"].unfinished == 1,
		"cross-task consumption offsets garbo's cookie and draws garbo's bought scam book transactionally: "
		+ ct["garbo"].itemCount + "/" + ct["garbo.final"].itemCount + "/" + ct["garbo.final"].unfinished);

	SmmDCLTurn [string] spacedLog;
	spacedLog[epoch + "|200|-1,-2"] = turn("vein", "-1,-2", "", "Hell ruby:1, Hell diamond:2");
	SmmDCPnlLab spacedLab = smmDCPnlLabFrom(spacedLog, epoch, pe, 5175.0);
	check(spacedLab.veinGems == 3 && spacedLab.gems["hot"] == 1 && spacedLab.gems["physical"] == 2,
		"spaces after commas in multi-item vein rows are trimmed: " + spacedLab.veinGems);

	check(!smmDCPnlShouldReport(false, false, 0, 0), "ordinary post-event garbo day does not emit Crimbo P&L");
	check(smmDCPnlShouldReport(true, false, 0, 0) && smmDCPnlShouldReport(false, true, 0, 0)
		&& smmDCPnlShouldReport(false, false, 1, 0) && smmDCPnlShouldReport(false, false, 0, 1),
		"labyrinth, live map, shop or store activity reports");

	if (failures == 0) print("PASS smmDailyCrimboPnlTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboPnlTest: " + failures + " of " + checks);
}
