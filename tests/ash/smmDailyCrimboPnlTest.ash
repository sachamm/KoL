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

SmmDLine jl(string task, string event, int turns, string text) {
	SmmDLine l = note(task, text);
	l.event = event;
	l.turns = turns;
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
	// #691: on Dec 24 most items were made by crimbo.store.lab, which the count left out.
	journal[7] = note("crimbo.store.lab", "made 163 bottle of Lacryma Diaboli from 10 Hell emerald");
	journal[8] = note("crimbo.store.lab", "made 1 Madness Ball for arbitrage from 100 spare Hell hematite");
	journal[9] = note("crimbo.store.lab", "made no chicken vapor for sale: from the close's first day the D3 vapor stock keeps it out of the store");
	journal[10] = note("crimbo.store.lab", "listed 163 bottle of Lacryma Diaboli at 17000");
	check(smmDCPnlMadeFrom(journal, epoch) == 168, "crimbo.store.lab's crafts count too, its listings do not: " + smmDCPnlMadeFrom(journal, epoch));

	float [string] itemValues = { "FunFunds&trade;": 3000.0 };
	string [int] lines = smmDCPnlLines(epoch, lab, pe, 5175.0, garbo, itemValues, 4, 7);
	check(lines[0] == "Crimbo P&L " + epoch, "a header");
	check(lines[1].contains_text("5 turns (2 piles, 1 Giant Vein, 2 veins), 1 zero-turn pile visits") && lines[1].contains_text("against the floor 5175 (1 turns under it)"), lines[1]);
	check(lines[2].contains_text("piles 168 of 165 gems (102%)") && lines[2].contains_text("Giant Vein 600 (620 modelled)") && lines[2].contains_text("veins 8 (4.0 a vein)"), lines[2]);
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

	// #393: KoLmafia writes "buy N X for P each from ..." only for what a mall
	// purchase acquired, and no "You acquire" follows it (23 Dec: 868 buys, none
	// followed by one; garbo's 9 came to 126,420 Meat the report showed as
	// "bought 0"). A buy line is spend in full at once; an echo after it covers
	// at most its own copies, and an encounter ends the echo, so later drops are gains.
	string realBuys = " > smmDaily garbo BEGIN 20261223:231:1|garbo|66\n"
		+ "\n[683] The Neverending Party\nEncounter: party girl\nYou acquire an item: pulled blue taffy\n\n"
		+ "> Trying to acquire 5 pulled blue taffy; max price 9000.\n"
		+ "buy 5 pulled blue taffy for 1590 each from shop #2705901 on 20261223\n"
		+ "Preference _concoctionDatabaseRefreshes changed from 445 to 446\n"
		+ "use 5 pulled blue taffy\n"
		+ "buy 29 drum machine for 3250 each from shop #1733788 on 20261223\n"
		+ "Preference autoBuyPriceLimit changed from 9008 to 20000\n"
		+ "\n[684] Apriling Band Quad Tom\nEncounter: giant sandworm\nYou gain 100 Meat\nYou acquire an item: drum machine\n"
		+ "\nbuy 1 bag of park garbage for 100 each from shop #1 on 20261223\nbuy 2 bag of park garbage for 100 each from shop #2 on 20261223\nYou acquire bag of park garbage (4)\n"
		+ "\n > smmDaily garbo END 20261223:231:1|garbo|66\n";
	SmmDCPnlGarbo fb = smmDCPnlGarboFrom(realBuys, "20261223:231:1")["garbo"];
	check(fb.spent == 5 * 1590 + 29 * 3250 + 300, "buy lines with no delivery line are spend in full: " + fb.spent);
	check(fb.items["pulled blue taffy"] == 1, "using the 5 bought taffies draws on the purchase and keeps the farmed one: " + fb.items["pulled blue taffy"]);
	check(fb.items["drum machine"] == 1 && fb.items["bag of park garbage"] == 1 && fb.itemCount == 3,
		"a drop after the next encounter is a gain; an echo covers only the bought copies (a buy split over two shops included): " + fb.items["drum machine"] + "/" + fb.items["bag of park garbage"] + "/" + fb.itemCount);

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

	// #433: room fights are on the labyrinth side (turns, Meat, items, pickaxes), and a
	// vein with nothing to mine is not a zero-turn pile visit
	SmmDCLTurn [string] roomLog;
	foreach key, t in log roomLog[key] = t;
	SmmDCLTurn fight1 = turn("fight", "10,-12", "physical", "Hell diamond:1,quiet healer's scrubs:1");
	fight1.meat = 1200; fight1.expectedEV = 5400.0; fight1.realizedValue = 9100.0;
	roomLog[epoch + "|105|10,-12"] = fight1;
	SmmDCLTurn fight2 = turn("fight", "10,-12", "physical", "Crimbonium pickaxe:1");
	fight2.meat = -50; fight2.expectedEV = 5400.0; fight2.realizedValue = 0.0;
	roomLog[epoch + "|106|10,-12"] = fight2;
	SmmDCLTurn freeKill = turn("freekill", "10,-12", "physical", "Crimbonium pickaxe:2, Hell ruby:1");
	freeKill.expectedEV = 3000.0; freeKill.realizedValue = 648.0;
	roomLog[epoch + "|106|11,-12"] = freeKill;
	SmmDCLTurn noVein = turn("skip", "30,40", "physical", "");
	noVein.poiType = "vein"; noVein.outcome = "unknown";
	roomLog[epoch + "|107|30,40"] = noVein;
	SmmDCLTurn shortPile = turn("skip", "50,60", "hot", "");
	shortPile.poiType = "pile"; shortPile.outcome = "resistance_short";
	roomLog[epoch + "|107|50,60"] = shortPile;
	SmmDCLTurn dead = turn("dead", "70,80", "cold", "3 days unknown at 51+ resistance");
	roomLog[epoch + "|107|70,80|dead"] = dead;
	SmmDCPnlLab roomLab = smmDCPnlLabFrom(roomLog, epoch, pe, 5175.0);
	check(roomLab.turns == 7 && roomLab.fights == 2 && roomLab.freeKills == 1 && roomLab.piles == 2 && roomLab.veins == 2,
		"room fights are labyrinth turns, a free kill is not: " + roomLab.turns + "/" + roomLab.fights + "/" + roomLab.freeKills);
	check(roomLab.skips == 2 && roomLab.veinSkips == 1, "a vein with nothing to mine is counted apart from zero-turn pile visits, a dead marker not at all: " + roomLab.skips + "/" + roomLab.veinSkips);
	check(roomLab.fightMeat == 1200 && roomLab.fightValue == 9748.0 && roomLab.fightModel == 13800.0 && roomLab.pickaxes == 3,
		"the fights' Meat, realised and modelled value and pickaxes: " + roomLab.fightMeat + "/" + roomLab.fightValue + "/" + roomLab.fightModel + "/" + roomLab.pickaxes);
	check(roomLab.value == lab.value && roomLab.gems["physical"] == lab.gems["physical"] && roomLab.belowFloor == lab.belowFloor && roomLab.pileGems == lab.pileGems,
		"pile and vein figures are unchanged by the fight rows");
	check(smmDCPnlItemCount("Hell ruby:1, Crimbonium pickaxe:2,Crimbonium pickaxe:1", "Crimbonium pickaxe") == 3 && smmDCPnlItemCount("", "Crimbonium pickaxe") == 0
		&& smmDCPnlItemCount("Crimbonium pickaxe handle:4", "Crimbonium pickaxe") == 0, "an item's count in an items column, by exact name");
	SmmDCPnlGarbo [string] noGarbo;
	float [string] roomValues = { "Crimbonium pickaxe": 1900000.0 };
	string [int] roomLines = smmDCPnlLines(epoch, roomLab, pe, 5175.0, noGarbo, roomValues, 0, 0);
	float roomPerTurn = (lab.value + 9748.0 + 3 * 1900000.0) / 7;
	check(roomLines[1].contains_text("7 turns (2 piles, 1 Giant Vein, 2 veins, 2 room fights), 2 zero-turn pile visits, 1 veins with nothing to mine;")
		&& roomLines[1].contains_text("; " + round(roomPerTurn) + " a turn against the floor 5175 (1 pile and vein turns under it)"), roomLines[1]);
	check(roomLines[3] == "rooms: 2 fights and 1 free kills; Meat and items worth 9748 (Meat 1200) against 13800 modelled; 3 Crimbonium pickaxes worth 5700000", roomLines[3]);
	check(count(roomLines) == 5 && roomLines[4].starts_with("store: "), "the rooms line sits after the two labyrinth lines");
	// a day with free kills but no paid room fights still counts their value per turn
	SmmDCLTurn [string] fkOnlyLog;
	foreach key, t in log fkOnlyLog[key] = t;
	fkOnlyLog[epoch + "|106|11,-12"] = freeKill;
	SmmDCPnlLab fkOnlyLab = smmDCPnlLabFrom(fkOnlyLog, epoch, pe, 5175.0);
	string [int] fkOnlyLines = smmDCPnlLines(epoch, fkOnlyLab, pe, 5175.0, noGarbo, roomValues, 0, 0);
	float fkPerTurn = (lab.value + 648.0 + 2 * 1900000.0) / 5;
	check(fkOnlyLab.fights == 0 && fkOnlyLab.freeKills == 1 && fkOnlyLab.turns == 5 && smmDCPnlHasRooms(fkOnlyLab)
		&& fkOnlyLines[1].contains_text("; " + round(fkPerTurn) + " a turn against the floor"), "free kills alone: " + fkOnlyLines[1]);
	// #766: a "free kill" that spent a turn is a paid victory. (turns, adventures) of
	// (0,0), (1,0) with the thumb ring's refund, and (1,1): the turn decides.
	SmmDCLTurn [string] boomLog;
	foreach key, t in log boomLog[key] = t;
	int [string] boomObserved;
	foreach key, t in log boomObserved[key] = t.kind == "skip" ? 0 : 1;
	foreach i, spent in int [int] { 0: 0, 1: 1, 2: 1 } {
		SmmDCLTurn k = turn("freekill", "10,-12", "physical", "Hell diamond:1");
		k.outcome = "collected"; k.expectedEV = 2000.0; k.realizedValue = 1000.0 * (i + 1);
		boomLog[epoch + "|" + (200 + i) + "|10,-12"] = k;
		boomObserved[epoch + "|" + (200 + i) + "|10,-12"] = spent;
	}
	SmmDCPnlLab boomLab = smmDCPnlLabFrom(boomLog, epoch, pe, 5175.0, boomObserved);
	check(boomLab.freeKills == 1 && boomLab.paidKills == 2 && boomLab.fights == 0 && boomLab.turns == lab.turns + 2,
		"free and paid outcomes apart: " + boomLab.freeKills + "/" + boomLab.paidKills + "/" + boomLab.turns);
	check(boomLab.freeGems["physical"] == 1 && boomLab.freeValue == 1000.0 && boomLab.freeModel == 2000.0 && boomLab.fightValue == 6000.0 && boomLab.fightModel == 6000.0,
		"a paid victory's loot is not free loot: " + boomLab.freeGems["physical"] + "/" + boomLab.freeValue + "/" + boomLab.fightValue);
	string [int] boomLines = smmDCPnlLines(epoch, boomLab, pe, 5175.0, noGarbo, roomValues, 0, 0);
	check(boomLines[1].contains_text("2 veins, 2 paid victories), ") && boomLines[1].contains_text(" pile and vein turns under it)"), boomLines[1]);
	check(boomLines[3] == "rooms: 0 fights and 1 free kills, 2 paid victories; Meat and items worth 6000 (Meat 0) against 6000 modelled (without a turn 1000 against 2000, paid 5000 against 4000); 0 Crimbonium pickaxes", boomLines[3]);
	// 28 Dec: four free kills, then one that spent a turn with the adventure refunded
	SmmDCLTurn [string] dayLog; int [string] dayObserved;
	for i from 1 to 5 {
		string key = epoch + "|" + (i < 5 ? 300 : 301) + "|-578,-593" + (i > 1 && i < 5 ? "|" + i : "");
		SmmDCLTurn k = turn("freekill", "-578,-593", "physical", ""); k.outcome = "collected";
		dayLog[key] = k; dayObserved[key] = i < 5 ? 0 : 1;
	}
	SmmDCPnlLab dayLab = smmDCPnlLabFrom(dayLog, epoch, pe, 5175.0, dayObserved);
	check(count(dayLog) == 5 && dayLab.freeKills == 4 && dayLab.paidKills == 1 && dayLab.turns == 1
		&& smmDCPnlLines(epoch, dayLab, pe, 5175.0, noGarbo, roomValues, 0, 0)[3].starts_with("rooms: 0 fights and 4 free kills, 1 paid victory; "),
		"28 Dec reads 4 free kills, 1 paid victory");
	SmmDCLTurn [string] paidOnlyLog; paidOnlyLog[epoch + "|301|-578,-593"] = dayLog[epoch + "|301|-578,-593"];
	check(smmDCPnlHasRooms(smmDCPnlLabFrom(paidOnlyLog, epoch, pe, 5175.0, dayObserved)), "a paid victory alone still gets a rooms line");
	// the per-turn figure prices pickaxes on the gems' 0.7 x basis when a sale value is given; the rooms line keeps the market worth
	float [string] roomSaleValues = { "Crimbonium pickaxe": 1330000.0 };
	string [int] saleRoomLines = smmDCPnlLines(epoch, roomLab, pe, 5175.0, noGarbo, roomValues, roomSaleValues, 0, 0);
	check(saleRoomLines[1].contains_text("; " + round((lab.value + 9748.0 + 3 * 1330000.0) / 7) + " a turn against the floor") && saleRoomLines[3] == roomLines[3],
		"per turn on the sale basis: " + saleRoomLines[1]);
	float [string] noValues;
	check(smmDCPnlLines(epoch, roomLab, pe, 5175.0, noGarbo, noValues, 0, 0)[3].ends_with("; 3 Crimbonium pickaxes (unvalued)"), "a pickaxe without a price is reported as unvalued, never as 0");
	check(count(smmDCPnlLines(epoch, lab, pe, 5175.0, noGarbo, noValues, 0, 0)) == 4 && !smmDCPnlHasRooms(lab) && smmDCPnlHasRooms(roomLab), "no rooms line on a day without room fights");

	// #433: garbo's items also on the gems' 0.7 x basis, never under autosell
	check(smmDCPnlCachedValue(1000, 100, 1.0) == 1000.0 && smmDCPnlCachedValue(1000, 100, kSmmDCPnlSaleBasis) == 700.0
		&& smmDCPnlCachedValue(100, 90, kSmmDCPnlSaleBasis) == 90.0 && smmDCPnlCachedValue(0, 0, 1.0) == 0.0 && smmDCPnlCachedValue(-1, 5, 1.0) == 5.0,
		"an item's cached value on either basis");
	float [string] saleValues = { "FunFunds&trade;": 2100.0 };
	string saleLine = smmDCPnlLines(epoch, lab, pe, 5175.0, garbo, itemValues, saleValues, 4, 7)[3];
	check(saleLine.contains_text("items 3 worth 3000 (2 unvalued); bought 119911; net -106411 (items 2100 and net -107311 on the gems' 0.7 x basis)"), saleLine);
	check(lines[3] == smmDCPnlLines(epoch, lab, pe, 5175.0, garbo, itemValues, noValues, 4, 7)[3] && !lines[3].contains_text("basis"), "without sale-basis values the garbo line is as before");

	check(!smmDCPnlShouldReport(false, false, 0, 0), "ordinary post-event garbo day does not emit Crimbo P&L");
	check(smmDCPnlShouldReport(true, false, 0, 0) && smmDCPnlShouldReport(false, true, 0, 0)
		&& smmDCPnlShouldReport(false, false, 1, 0) && smmDCPnlShouldReport(false, false, 0, 1),
		"labyrinth, live map, shop or store activity reports");

	// --- lane B's telemetry (#392, #395) -----------------------------------
	// gems sold: the shop-log rows new since the opening book, Hell gems only
	string [int] shopOpen = { 0: "1: 12/22/26 11:00:00 Fixture bought 3 (Hell ruby) for 2700 Meat." };
	string [int] shopClose = {
		0: "1: 12/23/26 10:05:00 Fixture bought 1 (Hell ruby) for 900 Meat.",
		1: "2: 12/23/26 10:05:00 Fixture bought 1 (Hell ruby) for 900 Meat.",
		2: "3: 12/23/26 10:00:00 Fixture bought 10 (Hell ruby) for 9000 Meat.",
		3: "4: 12/23/26 09:00:00 Fixture bought 5 (Hell amethyst) for 2000 Meat.",
		4: "5: 12/23/26 08:00:00 Fixture bought 1 (Crimbonium pickaxe) for 2000000 Meat.",
		5: "6: 12/22/26 11:00:00 Fixture bought 3 (Hell ruby) for 2700 Meat." };
	SmmIncomeShopBook bookOpen = smmIncomeShopBookFrom(shopOpen, true);
	SmmIncomeShopBook bookClose = smmIncomeShopBookFrom(shopClose, true);
	SmmDCPnlGemSales sold = smmDCPnlGemSalesFrom(true, bookOpen, bookClose);
	check(sold.known && sold.complete && sold.copies["hot"] == 12 && sold.meat["hot"] == 10800 && sold.copies["sleaze"] == 5 && sold.meat["sleaze"] == 2000
		&& count(sold.copies) == 2, "gems sold since the opening, two identical rows counted twice, the pickaxe and yesterday's row left out");
	string soldLine = smmDCPnlGemSalesLine(sold, pe);
	check(soldLine == "gems sold: hot 12 for 10800 Meat (900 a gem against 648 at (a)), sleaze 5 for 2000 Meat (400 a gem against 280 at (a))", soldLine);
	check(smmDCPnlGemSalesLine(smmDCPnlGemSalesFrom(false, bookOpen, bookClose), pe) == "gems sold: unknown (no usable opening shop book)",
		"no opening book: unknown, never 0");
	SmmIncomeShopBook unreliable = smmIncomeShopBookFrom(shopOpen, false);
	check(!smmDCPnlGemSalesFrom(true, unreliable, bookClose).known, "an unreliable opening book counts nothing");
	// a row older than the opening's newest that the opening did not hold is left out
	string [int] shopOlder = { 0: shopClose[0], 1: shopClose[5], 2: "7: 12/21/26 09:00:00 Fixture bought 4 (Hell emerald) for 1600 Meat." };
	SmmDCPnlGemSales older = smmDCPnlGemSalesFrom(true, bookOpen, smmIncomeShopBookFrom(shopOlder, true));
	check(older.known && !older.complete && older.copies["hot"] == 1 && older.copies["stench"] == 0
		&& smmDCPnlGemSalesLine(older, pe) == "gems sold: hot 1 for 900 Meat (900 a gem against 648 at (a)) (the shop log may be missing rows)",
		"older rows outside the opening boundary: left out and flagged: " + smmDCPnlGemSalesLine(older, pe));
	string [int] noSales;
	check(smmDCPnlGemSalesLine(smmDCPnlGemSalesFrom(true, bookOpen, bookOpen), pe) == "gems sold: none"
		&& smmDCPnlGemSalesFrom(true, smmIncomeShopBookFrom(noSales, true), smmIncomeShopBookFrom(noSales, true)).known, "a day with no sales: none");

	// P(e) at the close: (a) alone, then a Museum need (c) and a sink (b)
	SmmDCPnlPe peA;
	string peLineA = smmDCPnlPeLine(lab, pe, peA);
	check(peLineA == "P(e): the day's gems worth " + round(lab.value) + " at full P(e) against " + round(lab.value)
		+ " at (a); no Museum need or sink capacity left, so P(e) is (a)", peLineA);
	SmmDCPnlPe peBC;
	peBC.need["hot"] = 100;
	peBC.replacement["hot"] = 1500.0;
	peBC.sinkCap["sleaze", 0] = 2;
	peBC.sinkVal["sleaze", 0] = 400.0;
	peBC.sinkCap["stench", 0] = 0;
	peBC.sinkVal["stench", 0] = 900.0;
	string peLineBC = smmDCPnlPeLine(lab, pe, peBC);
	check(peLineBC == "P(e): the day's gems worth " + round(lab.value + 100 * (1500.0 - 648.0) + 2 * (400.0 - 280.0)) + " at full P(e) against "
		+ round(lab.value) + " at (a); hot: Museum needs 100 at 1500 (c); sleaze: sink capacity 2 at 400 (b)", peLineBC);
	check(smmDCPnlSinkCapacity(peBC, "sleaze") == 2 && smmDCPnlSinkCapacity(peBC, "stench") == 0 && smmDCPnlSinkCapacity(peBC, "cold") == 0, "sink capacity by element");
	// plan test: P(e) falls to (a) once sink capacity is full
	SmmDCPnlPe peFull;
	peFull.sinkCap["sleaze", 0] = 0;
	peFull.sinkVal["sleaze", 0] = 400.0;
	check(smmDCPnlFullValue(peFull, "sleaze", 3, 280.0) == 840.0 && smmDCPnlFullValue(peBC, "sleaze", 3, 280.0) == 1080.0
		&& smmDCPnlFullValue(peBC, "hot", 702, 648.0) == 100 * 1500.0 + 602 * 648.0, "full P(e): Museum copies, then sink capacity, then the ask");

	// the garbo.final turn split against what the task realised
	SmmDLine [int] sj;
	sj[1] = jl("crimbo.labyrinth", "NOTE", 990, "labyrinth turns today: 40");
	sj[2] = jl("garbo.final", "BEGIN", 1000, "");
	sj[3] = jl("garbo.final", "NOTE", 1000, "turn split (final): T=30 k=10 O=5200 plan=cautious X=4500 X5=4500 VOA=4500 ticket=0 extras=40000 obj=200000 n=50 top=60000");
	sj[4] = jl("garbo.final", "NOTE", 1006, "labyrinth turns today: 46");
	sj[5] = jl("garbo.final", "NOTE", 1006, "turn split (final): T=24 k=4 O=5300 plan=cautious X=4500 X5=4500 VOA=4500 ticket=0 extras=40000 obj=150000 n=40 top=50000");
	sj[6] = jl("garbo.final", "NOTE", 1010, "labyrinth turns today: 50");
	sj[7] = jl("garbo.final", "NOTE", 1010, "split: garbo.final takes 20 turns");
	sj[8] = jl("garbo.final", "END", 1030, "");
	SmmDLine otherDay = jl("garbo.final", "NOTE", 0, "turn split (final): T=99 k=99 O=1 plan=cautious X=0 X5=0 VOA=1 ticket=0 extras=0 obj=1");
	otherDay.epoch = "20261219:231:1";
	sj[0] = otherDay;
	SmmDCPnlSplit sp = smmDCPnlSplitFrom(sj, epoch, "garbo.final");
	check(sp.solved && sp.solves == 2 && sp.turns == 30 && sp.k == 10 && sp.outside == 5200 && sp.voa == 4500 && sp.ticket == 0 && sp.extras == 40000
		&& sp.objective == 200000, "the first solve of the day is the decision, re-solves counted, another day's ignored");
	check(sp.taskTurns == 30 && sp.labTurns == 10 && sp.outcome == "garbo.final takes 20 turns",
		"task turns from BEGIN to END, spend-down from the labyrinth count's rise: " + sp.taskTurns + "/" + sp.labTurns + "/" + sp.outcome);
	SmmDCPnlGarbo fg;
	fg.turns = 20;
	fg.barfTurns = 18;
	fg.rawMeat = 100000;
	fg.items["FunFunds&trade;"] = 1;
	fg.itemCount = 1;
	fg.spent = 3000;
	float [string] fgSale = { "FunFunds&trade;": 2100.0 };
	check(smmDCPnlGarboNet(fg, itemValues, fgSale) == 99100.0 && smmDCPnlGarboNet(fg, itemValues, noValues) == 100000.0, "garbo's net on the sale basis, else the market");
	string spLine = smmDCPnlSplitLine("garbo.final", sp, true, fg, itemValues, fgSale);
	check(spLine == "garbo.final split: solved T 30, k 10 to the labyrinth and 20 to garbo at O 5200 (VOA 4500, extras 40000 assumed, ticket 0; 1 re-solve)"
		+ "; realised 30 turns in the task: spend-down 10, Barf 18, other garbo 2; garbo's net 99100 against 20 x VOA + extras = 130000, so extras realised 9100"
		+ "; garbo.final takes 20 turns", spLine);
	// without Dinsey access the bought ticket is in garbo's net and in G(n)
	// (fresh records: an ASH record assignment would alias sp and fg)
	SmmDCPnlSplit spT = smmDCPnlSplitFrom(sj, epoch, "garbo.final");
	spT.ticket = 120000;
	SmmDCPnlGarbo fgT;
	fgT.turns = 20;
	fgT.barfTurns = 18;
	fgT.rawMeat = 100000;
	fgT.items["FunFunds&trade;"] = 1;
	fgT.itemCount = 1;
	fgT.spent = 123000;
	string spTLine = smmDCPnlSplitLine("garbo.final", spT, true, fgT, itemValues, fgSale);
	check(spTLine.contains_text("ticket 120000; 1 re-solve)") && spTLine.contains_text("; garbo's net -20900 against 20 x VOA + extras - ticket = 10000, so extras realised 9100;"), spTLine);
	// #526: a split line with 2.4's fields shows the bone term it assumed; under 10 garbo turns e(n) is a share of the extras
	SmmDLine [int] bj;
	bj[1] = jl("garbo.final", "BEGIN", 1000, "");
	bj[2] = jl("garbo.final", "NOTE", 1000, "turn split (final): T=30 k=24 O=6100 plan=cautious X=4500 X5=4500 VOA=4500 ticket=149000 extras=50000 obj=200000 n=50 top=60000"
		+ " supply=0 tail=30 b=3000 r=0.60 (garbo.final 20261222: 24 bones in 40 turns) garbo=6 bones=10800 room=70 familiar=Skeleton of Crimbo Past");
	bj[3] = jl("garbo.final", "END", 1006, "");
	SmmDCPnlSplit bsp = smmDCPnlSplitFrom(bj, epoch, "garbo.final");
	SmmDCPnlGarbo bg;
	bg.turns = 6;
	bg.barfTurns = 6;
	bg.rawMeat = 30000;
	string bLine = smmDCPnlSplitLine("garbo.final", bsp, true, bg, itemValues, noValues);
	check(bsp.bones == 10800 && bsp.rate == "0.60" && sp.bones == -1
		&& bLine.contains_text("ticket 149000, bone term 10800 at r 0.60)")
		&& bLine.contains_text("garbo's net 30000 against 6 x VOA + e(6) 30000 - ticket = -92000, so extras realised 152000"), bLine);
	SmmDCPnlSplit none = smmDCPnlSplitFrom(sj, epoch, "diet.finish");
	check(!none.solved && none.taskTurns == 0 && none.labTurns == 0 && none.outcome == "", "a task with no split NOTEs has none");
	SmmDLine [int] allLab;
	allLab[1] = jl("garbo.final", "BEGIN", 500, "");
	allLab[2] = jl("garbo.final", "NOTE", 500, "turn split (final): T=12 k=12 O=6000 plan=cautious X=0 X5=0 VOA=4500 ticket=1000000000 extras=40000 obj=90000");
	allLab[3] = jl("garbo.final", "NOTE", 512, "labyrinth turns today: 12");
	allLab[4] = jl("garbo.final", "NOTE", 512, "split: all 12 turns to labyrinth (extras 40000)");
	allLab[5] = jl("garbo.final", "END", 512, "");
	SmmDCPnlGarbo noG;
	string allLabLine = smmDCPnlSplitLine("garbo.final", smmDCPnlSplitFrom(allLab, epoch, "garbo.final"), false, noG, itemValues, noValues);
	check(allLabLine == "garbo.final split: solved T 12, k 12 to the labyrinth and 0 to garbo at O 6000 (VOA 4500, extras 40000 assumed, ticket unpriced)"
		+ "; realised 12 turns in the task: spend-down 12, Barf 0, other garbo 0; all 12 turns to labyrinth (extras 40000)", allLabLine);

	// the extended report: P(e) after the labyrinth lines, the splits after garbo, the gems sold last
	SmmDCPnlExtra ex;
	ex.show = true;
	ex.sales = sold;
	ex.pe = peBC;
	ex.splits["garbo.final"] = sp;
	ex.splits["diet.finish"] = none;
	SmmDCPnlGarbo [string] exGarbo;
	exGarbo["garbo.final"] = fg;
	string [int] exLines = smmDCPnlLines(epoch, lab, pe, 5175.0, exGarbo, itemValues, fgSale, 4, 7, ex);
	string [int] plainLines = smmDCPnlLines(epoch, lab, pe, 5175.0, exGarbo, itemValues, fgSale, 4, 7);
	check(count(exLines) == count(plainLines) + 3 && exLines[1] == plainLines[1] && exLines[2] == plainLines[2] && exLines[3] == peLineBC
		&& exLines[4] == plainLines[3] && exLines[5] == spLine && exLines[6] == plainLines[4] && exLines[7] == soldLine,
		"P(e) after the labyrinth lines, the split after garbo, the store and the gems sold last: " + count(exLines));
	SmmDCPnlExtra exRooms;
	exRooms.show = true;
	string [int] exRoomLines = smmDCPnlLines(epoch, roomLab, pe, 5175.0, noGarbo, roomValues, noValues, 0, 0, exRooms);
	check(exRoomLines[3] == roomLines[3] && exRoomLines[4].starts_with("P(e): ") && exRoomLines[count(exRoomLines) - 1] == "gems sold: unknown (no usable opening shop book)",
		"with rooms the P(e) line follows the rooms line (close.report's NOTE keeps lines 1-3)");
	SmmDCPnlExtra exOff;
	string [int] offLines = smmDCPnlLines(epoch, lab, pe, 5175.0, exGarbo, itemValues, fgSale, 4, 7, exOff);
	check(count(offLines) == count(plainLines) && offLines[count(offLines) - 1] == plainLines[count(plainLines) - 1], "an empty extra changes nothing");

	// #576: KoLmafia's cached pickaxe price can be Uncle P's own offer
	check(smmDCPnlMarketFrom("Crimbonium pickaxe", 950000, 1600000) == 1600000 && smmDCPnlMarketFrom("Crimbonium pickaxe", 950000, 0) == 0
		&& smmDCPnlMarketFrom("Hell ruby", 664, 1600000) == 664, "the pickaxe is valued at the players' price searched today or not at all; other items at the cached price");

	// PR 4b: gem-pickaxe P&L integration with zero double-counting
	SmmDLine [int] pxJournal;
	SmmDLine pjl0; pjl0.epoch = epoch; pjl0.event = "NOTE"; pjl0.task = "crimbo.shop.close"; pjl0.note = "made 2 torment jacks (worth 1000 each) from Hell ruby";
	SmmDLine pjl1; pjl1.epoch = epoch; pjl1.event = "NOTE"; pjl1.task = "crimbo.shop.close"; pjl1.note = "made 1 Crimbonium pickaxe from 1000 Hell amethyst (ROW1798, forgone 660000)";
	pxJournal[0] = pjl0;
	pxJournal[1] = pjl1;
	check(smmDCPnlMadeFrom(pxJournal, epoch) == 2, "smmDCPnlMadeFrom excludes gem-pickaxe crafts from store item count: " + smmDCPnlMadeFrom(pxJournal, epoch));
	string gNotePure = smmDCPnlGemPickaxeNoteFrom("1|sapphire:0,emerald:0,ruby:0,hematite:0,amethyst:1", "1:1600000:1:0:0:1:660000:0:0");
	check(gNotePure.contains_text("crafted 1") && gNotePure.contains_text("forgone basis 660000") && gNotePure.contains_text("realised uplift 940000 Meat"),
		"pure gem-pickaxe sale reports incremental uplift without double-counting mined gems: " + gNotePure);
	string gNoteMixed = smmDCPnlGemPickaxeNoteFrom("1|sapphire:0,emerald:0,ruby:0,hematite:0,amethyst:1", "2:3200000:2:900000:0:1:660000:0:0");
	check(gNoteMixed.contains_text("mixed/uncertain pool") && !gNoteMixed.contains_text("realised uplift"),
		"mixed paid+gem pool does not fabricate per-origin uplift: " + gNoteMixed);
	check(smmDCPnlGemPickaxeNoteFrom("", "") == "", "empty gem-pickaxe state emits no note");

	if (failures == 0) print("PASS smmDailyCrimboPnlTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboPnlTest: " + failures + " of " + checks);
}
