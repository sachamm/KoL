// Guard towers and their drops (Crimbo 2026 plan v5 2.6 and rule 5.4,
// decision D5, issue #515): the winnability rule, the purchase rule, the
// protection from sell paths, and whole crimbo.tower and crimbo.towerbuy runs
// against a stand-in for the game (smmDCTTestIo), so nothing here sends a
// request, fights or buys.
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

// --- the stand-in -------------------------------------------------------------
string [int] fxCalls;
string fxGuard;      // the "guard" answer
string fxRef;        // the "ref" answer
int fxMaxHp;
int fxMaxHpAfterPrep; // 0: unchanged by the fight outfit
boolean fxPrepped;
string [string] fxPrepByElem; // per-element prep answer, when set
int fxAdventures;
string fxPrep;       // "" = ready
string fxFight;      // outcome|monster|items
boolean fxBeatenUp;
boolean fxCured;
string fxMap;        // "true" when today's map is live
int [string] fxHeld;
boolean [string] fxKnown;
float fxAverage;
int fxMall;
int fxBudget;
boolean fxFenced;
int fxMeat;
int fxBuyGets;
int fxBuyCost;

boolean fxCalled(string prefix) {
	foreach i, c in fxCalls if (c.starts_with(prefix)) return true;
	return false;
}
boolean fxNoted(string part) {
	foreach i, n in smmDCTTestNotes if (n.contains_text(part)) return true;
	return false;
}

string fxIo(string op, string arg) {
	fxCalls[count(fxCalls)] = op + ":" + arg;
	switch (op) {
		case "today": return "20261224";
		case "adventures": return fxAdventures.to_string();
		case "maxhp": return (fxPrepped && fxMaxHpAfterPrep > 0 ? fxMaxHpAfterPrep : fxMaxHp).to_string();
		case "map": return fxMap;
		case "guard": return fxGuard;
		case "ref": return fxRef;
		case "checkpoint": return "true";
		case "restore": return "true";
		case "prep": fxPrepped = true; return (fxPrepByElem contains arg) ? fxPrepByElem[arg] : fxPrep;
		case "fight": return fxFight;
		case "beatenup": return fxBeatenUp.to_string();
		case "cure": return fxCured.to_string();
		case "known": return (fxKnown contains arg).to_string();
		case "held": return fxHeld[arg].to_string();
		case "tradeable": return "true";
		case "mall": return fxMall.to_string();
		case "average": return fxAverage.to_string();
		case "budget": return fxBudget.to_string();
		case "fenced": return fxFenced.to_string();
		case "meat": return fxMeat.to_string();
		case "buy":
			fxMeat -= fxBuyCost;
			return fxBuyGets.to_string();
	}
	abort("fxIo: unexpected " + op);
	return "";
}

SmmDCTStats stats(string name, int hp, int atk, int def, int init, int dmg, string attrs) {
	SmmDCTStats s;
	s.known = true;
	s.name = name;
	s.hp = hp; s.atk = atk; s.def = def; s.init = init; s.dmg = dmg; s.attrs = attrs;
	return s;
}
SmmDCLMapRow towerRow(string title, string elem) {
	return new SmmDCLMapRow(1, 0, 0, 100.0, elem, "abc", "The Abc Def Ghi", "guardtower", title, false, false, false);
}
void fxReset() {
	clear(fxCalls);
	clear(smmDCTTestNotes);
	clear(smmDTestProps);
	clear(fxHeld);
	clear(fxKnown);
	clear(fxPrepByElem);
	fxMaxHpAfterPrep = 0; fxPrepped = false;
	smmDTaskProblem = "";
	// the 1-Horned Demon and the labyrinth's monsters are all Scale: 0 in r29555: the same numbers
	fxGuard = smmDCTFormatStats(stats("1-Horned Demon", 900, 800, 800, -10000, 300, "Scale: 0 Init: -10000 P: demon"));
	fxRef = smmDCTFormatStats(stats("the labyrinth's monsters", 900, 800, 800, 10000, 300, ""));
	fxMaxHp = 12000; fxAdventures = 20; fxPrep = ""; fxFight = "won|1-Horned Demon|demonhorn cap:1";
	fxBeatenUp = false; fxCured = true; fxMap = "true";
	fxKnown["demonhorn cap"] = true; fxKnown["double-ended trumpet"] = true;
	fxAverage = 12000000.0; fxMall = 11000000; fxBudget = 30000000; fxFenced = false; fxMeat = 50000000; fxBuyGets = 1; fxBuyCost = 11000000;
	smmDCLMapLoaded = true;
	clear(smmDCLMapCache);
	smmDCLMapCache["-300,120"] = towerRow("One More Tower", "physical");
}

void main() {
	// --- pure parts ---------------------------------------------------------------
	check(smmDCTModeFrom("") == "off" && smmDCTModeFrom("REPORT") == "report" && smmDCTModeFrom("act") == "act" && smmDCTModeFrom("yes") == "off", "off / report / act, anything else is off");
	check(smmDSettings["crimboTowerFight"].fallback == "report" && smmDSettings["crimboTowerBuy"].fallback == "report", "plan rule 5.4: both new paths default to report");
	check(smmDSettings["crimboTowerCapCeiling"].fallback == "16000000" && smmDSettings["crimboTowerTrumpetCeiling"].fallback == "9000000", "D5's unit ceilings: 16,000,000 cap, 9,000,000 trumpet");
	string defaultMap = smmDSettings["crimboTowerMonsters"].fallback;
	check(smmDCTGuardNameFrom(defaultMap, "One More Tower") == "1-Horned Demon" && smmDCTGuardNameFrom(defaultMap, "one more tower") == "1-Horned Demon", "the default names the cap's guard (KoL wiki: 1-Horned Demon at One More Tower), any case");
	check(smmDCTGuardNameFrom(defaultMap, "Twoer") == "", "a tower title not listed has no guard");
	check(smmDCTGuardNameFrom(" Twoer = 2-Horned Demon |One More Tower=1-Horned Demon", "twoer") == "2-Horned Demon", "title=monster pairs, | between them, spaces trimmed");
	check(count(smmDCTMonsterMapFrom("junk|=x|y=")) == 0, "malformed pairs are ignored");

	SmmDCTStats guard = stats("1-Horned Demon", 900, 800, 800, -10000, 300, "Scale: 0");
	SmmDCTStats ref = stats("the labyrinth's monsters", 900, 800, 800, 10000, 300, "");
	check(smmDCTWinBlockFrom("One More Tower", guard, ref, 12000, true) == "", "winnable: no stronger than the labyrinth's monsters, and 10 hits fit in max HP");
	SmmDCTStats none;
	check(smmDCTWinBlockFrom("Twoer", none, ref, 12000, true).contains_text("no guard monster is recorded"), "an unlisted title is not fought: " + smmDCTWinBlockFrom("Twoer", none, ref, 12000, true));
	SmmDCTStats unknown;
	unknown.name = "2-Horned Demon";
	check(smmDCTWinBlockFrom("Twoer", unknown, ref, 12000, true).contains_text("unknown to KoLmafia"), "a guard KoLmafia does not know is not fought");
	check(smmDCTWinBlockFrom("T", stats("x", 0, 800, 800, 0, 0, ""), ref, 12000, true).contains_text("no HP or attack"), "a guard with no stats is not fought");
	check(smmDCTWinBlockFrom("T", stats("x", 1900, 800, 800, 0, 300, ""), ref, 12000, true).contains_text("more HP"), "not winnable: more HP than the labyrinth's monsters");
	check(smmDCTWinBlockFrom("T", stats("x", 900, 801, 800, 0, 300, ""), ref, 12000, true).contains_text("attacks harder"), "not winnable: a higher attack");
	check(smmDCTWinBlockFrom("T", stats("x", 900, 800, 900, 0, 300, ""), ref, 12000, true).contains_text("defends better"), "not winnable: a higher defence");
	check(smmDCTWinBlockFrom("T", stats("x", 900, 800, 800, 0, 400, ""), ref, 12000, true).contains_text("hits harder"), "not winnable: a harder hit");
	check(smmDCTWinBlockFrom("T", stats("x", 900, 800, 800, 0, 300, "BOSS NOCOPY"), ref, 12000, true).contains_text("boss"), "not winnable: a boss");
	check(smmDCTWinBlockFrom("T", stats("x", 900, 800, 800, 0, 300, "Phys: 50"), ref, 12000, true).contains_text("resists"), "not winnable: physical resistance");
	check(smmDCTWinBlockFrom("T", stats("x", 900, 800, 800, 0, 300, "Elem: 25"), ref, 12000, true).contains_text("resists"), "not winnable: elemental resistance");
	check(smmDCTWinBlockFrom("T", guard, ref, 2999, true).contains_text("does not take 10"), "not winnable: max HP under 10 of its hits");
	check(smmDCTWinBlockFrom("T", stats("x", 900, 800, 800, 10001, 300, ""), ref, 12000, true).contains_text("acts sooner"), "not winnable: a higher initiative than any labyrinth monster");
	SmmDCTStats harmlessRef = stats("r", 900, 800, 800, 10000, 0, "");
	check(smmDCTWinBlockFrom("T", guard, harmlessRef, 12000, true).contains_text("hits harder"), "a guard that hits when the labyrinth's monsters do not is not fought");
	check(smmDCTWinBlockFrom("T", stats("x", 900, 800, 800, 0, 400, ""), ref, 2999, false) == "", "before the fight outfit is on, damage and max HP do not decide (they are checked after the prep)");
	check(smmDCTWinBlockFrom("T", stats("x", 1900, 800, 800, 0, 300, ""), ref, 12000, false).contains_text("more HP"), "the gear-free part still decides before the prep");
	SmmDCTStats noRef;
	check(smmDCTWinBlockFrom("T", guard, noRef, 12000, true).contains_text("no labyrinth monster"), "no reference, no fight");

	SmmDCTStats [int] mons;
	mons[0] = stats("a", 900, 800, 700, 100, 300, "");
	mons[1] = stats("b", 800, 900, 800, 10000, 250, "");
	SmmDCTStats gone;
	mons[2] = gone;
	SmmDCTStats r = smmDCTReferenceFrom(mons);
	check(r.known && r.hp == 800 && r.atk == 800 && r.def == 700 && r.dmg == 250 && r.init == 10000 && mons[0].name == "a", "the reference is the weakest stats and the highest initiative; the inputs are not changed");
	check(smmDCTParseStats(smmDCTFormatStats(guard)).hp == 900 && smmDCTParseStats(smmDCTFormatStats(guard)).name == "1-Horned Demon", "stats round-trip");

	SmmDCLMapRow [string] rows;
	rows["5,5"] = towerRow("One More Tower", "cold");
	rows["1,1"] = new SmmDCLMapRow(1, 0, 0, 1.0, "hot", "abc", "The Abc", "guardtower", "Fallen", false, true, false);
	rows["2,2"] = new SmmDCLMapRow(1, 0, 0, 1.0, "hot", "abc", "The Abc", "guardtower", "Used", false, false, true);
	rows["3,3"] = new SmmDCLMapRow(1, 0, 0, 1.0, "hot", "abc", "The Abc", "gembonanza", "Vein", false, false, false);
	SmmDCTTower [int] st = smmDCTStandingFrom(rows);
	check(count(st) == 1 && st[0].pos == "5,5" && st[0].title == "One More Tower" && st[0].element == "cold", "2.6's standing rule, with position and element");

	// the purchase rule
	check(smmDCTBuyPlanFrom("double-ended trumpet", false, 0, false, 9000000, 8000000.0, 8000000, 1, false).block.contains_text("does not know"), "an item KoLmafia does not know is not bought");
	check(smmDCTBuyPlanFrom("demonhorn cap", true, 1, false, 16000000, 12000000.0, 11000000, 99999999, false).block.contains_text("already held"), "already held anywhere: nothing to buy");
	check(smmDCTBuyPlanFrom("demonhorn cap", true, 0, true, 16000000, 12000000.0, 11000000, 99999999, false).block.contains_text("bought once already"), "a one-time purchase is never repeated");
	check(smmDCTBuyPlanFrom("demonhorn cap", true, 0, false, 16000000, 20000000.0, 17000000, 99999999, false).block.contains_text("over the limit of 16000000"), "over the ceiling: not bought");
	check(smmDCTBuyPlanFrom("demonhorn cap", true, 0, false, 16000000, 10000000.0, 11500000, 99999999, false).block.contains_text("over the limit of 11000000"), "over average + 10% (under the ceiling): not bought");
	check(smmDCTBuyPlanFrom("demonhorn cap", true, 0, false, 16000000, 0.0, 11000000, 99999999, false).block.contains_text("no verified average"), "no verified average: not bought");
	check(smmDCTBuyPlanFrom("demonhorn cap", true, 0, false, 16000000, 12000000.0, 11000000, 13000000, false).block.contains_text("allowance"), "the shared allowance must cover the limit (13,000,000 < 13,200,000)");
	check(smmDCTBuyPlanFrom("demonhorn cap", true, 0, false, 16000000, 12000000.0, 11000000, 99999999, true).block.contains_text("fence"), "the no-buy fence: not bought");
	SmmDCTBuyPlan ok = smmDCTBuyPlanFrom("demonhorn cap", true, 0, false, 16000000, 12000000.0, 11000000, 99999999, false);
	check(ok.block == "" && ok.limit == 13200000, "under every limit: buy at up to min(ceiling, average + 10%): " + ok.block + " " + ok.limit);
	check(smmDCTBuyPlanFrom("demonhorn cap", true, 0, false, 16000000, 12000000.0, 11000000, -1, false).block == "", "no daily ledger (-1): only the price limits apply");
	check(smmDCTListAdd(smmDCTListAdd("", "-300,120"), "1,2") == "-300,120;1,2" && smmDCTListHas("-300,120;1,2", "1,2") && !smmDCTListHas("-300,120;1,2", "120"), "the tried list keeps whole positions");
	check(smmDCTBoughtFrom("demonhorn cap:11000000:20261224", "Demonhorn cap") && !smmDCTBoughtFrom("demonhorn cap:1:2", "double-ended trumpet"), "the kept purchase record");

	// protection: no sell, listing, repricing or Display Case path takes them
	check(smmSpendHeldKeepFrom("demonhorn cap") && smmSpendHeldKeepFrom("Double-Ended Trumpet") && !smmSpendHeldKeepFrom("Hell ruby"), "the held-keep list: both drops, any case, nothing else");
	check(smmSpendCrimboSellBlockedFrom("double-ended trumpet") && smmSpendCrimboSellBlockedFrom("demonhorn cap"), "the surplus portfolio never offers either for sale");
	// r29555 knows the cap and its guard (data/items.txt 12529, data/monsters.txt 2580)
	check(smmDCItem("demonhorn cap") != $item[none] && smmDCTMonster("1-Horned Demon") != $monster[none], "the pinned jar knows the demonhorn cap and the 1-Horned Demon");
	check(smmDCTMonster("1-Horned") == $monster[none] && smmDCTMonster("") == $monster[none], "a guard name must match a monster exactly");

	boolean oldTest = smmDTestMode;
	try {
		smmDTestMode = true;
		smmDCTTestIo = "fxIo";

		// --- crimbo.tower, report: logs the intent, alerts, never fights ----------
		fxReset();
		check(smmDCTFightReady() == "", "report is on by default");
		smmDCTFightRun();
		check(!fxCalled("fight") && !fxCalled("prep") && !fxCalled("checkpoint"), "report: no fight, no prep, no outfit change");
		check(fxNoted("ALERT: guard tower standing, not fought (report mode, would fight; max HP and expected damage are checked in the fight outfit): One More Tower at -300,120"), "report: the alert names the tower and the intent");
		check(smmDGet(kSmmDCTReportKey).contains_text("would fight (report mode;") && smmDGet(kSmmDCTTriedKey) == "", "report: the journal line, and nothing marked as tried: " + smmDGet(kSmmDCTReportKey));
		string [int] dl = smmDCTDecisionLines();
		boolean saw = false;
		foreach i, l in dl if (l.contains_text("One More Tower at -300,120: would fight with act")) saw = true;
		check(saw && dl[0].contains_text("crimboTowerFight = report"), "smmdaily decisions shows the setting and what it would do");

		// unknown monster: not fought, alert
		fxReset();
		clear(smmDCLMapCache);
		smmDCLMapCache["10,10"] = towerRow("Threer", "physical");
		smmDTestProps["smm.daily.crimboTowerFight"] = "act";
		smmDCTFightRun();
		check(!fxCalled("fight") && fxNoted("ALERT: guard tower standing, not fought: Threer at 10,10: no guard monster is recorded"), "act: an unknown tower is not fought and alerts");
		fxReset();
		smmDTestProps["smm.daily.crimboTowerFight"] = "act";
		smmDTestProps["smm.daily.crimboTowerMonsters"] = "One More Tower=2-Horned Demon";
		SmmDCTStats unknownGuard;
		fxGuard = smmDCTFormatStats(unknownGuard); // KoLmafia does not know it
		smmDCTFightRun();
		check(!fxCalled("fight") && fxNoted("'2-Horned Demon' is unknown to KoLmafia"), "act: a guard unknown to KoLmafia is not fought");

		// not winnable: not fought, alert
		fxReset();
		smmDTestProps["smm.daily.crimboTowerFight"] = "act";
		fxGuard = smmDCTFormatStats(stats("1-Horned Demon", 5000, 800, 800, -10000, 300, ""));
		smmDCTFightRun();
		check(!fxCalled("fight") && fxNoted("not fought: One More Tower at -300,120: 1-Horned Demon has more HP"), "act: a stronger guard is not fought");

		// act, winnable: fought once, recorded
		fxReset();
		smmDTestProps["smm.daily.crimboTowerFight"] = "act";
		smmDCTFightRun();
		check(fxCalled("checkpoint") && fxCalled("prep:physical") && fxCalled("fight:-300,120") && fxCalled("restore"), "act: checkpoint, prep for the room's element, fight, restore");
		check(smmDTasks[smmDTaskIndex["crimbo.tower"]].phase == 6 && smmDTaskIndex["crimbo.tower"] == smmDTaskIndex["diet.turngen"] + 1 && smmDTaskIndex["garbo.final"] == smmDTaskIndex["crimbo.tower"] + 1 && smmDTasks[smmDTaskIndex["crimbo.tower"]].spends_turns, "crimbo.tower runs after diet.turngen made the late turns, before garbo.final");
		check(smmDTaskIndex["crimbo.towerbuy"] == smmDTaskIndex["close.store"] + 1 && smmDTaskIndex["close.spend"] == smmDTaskIndex["crimbo.towerbuy"] + 1, "crimbo.towerbuy runs between close.store and close.spend");
		check(smmDGet(kSmmDCTFightsKey) == "20261224:-300,120:1-Horned Demon:won:demonhorn cap=1" && smmDGet(kSmmDCTTriedKey) == "-300,120", "act: the result and the drop are recorded: " + smmDGet(kSmmDCTFightsKey));
		check(fxNoted("guard tower One More Tower at -300,120: won against 1-Horned Demon; drops: demonhorn cap=1") || fxNoted("drops: demonhorn cap:1"), "act: the journal line");
		clear(fxCalls);
		smmDCTFightRun();
		check(!fxCalled("fight") && smmDGet(kSmmDCTReportKey).contains_text("tried already today"), "a tower is never fought twice a day: " + smmDGet(kSmmDCTReportKey) + " / " + smmDGet(kSmmDCTTriedKey));

		// lost: soft, Beaten Up cured, no task problem
		fxReset();
		smmDTestProps["smm.daily.crimboTowerFight"] = "act";
		fxFight = "lost|1-Horned Demon|"; fxBeatenUp = true;
		smmDCTFightRun();
		check(fxCalled("cure") && smmDTaskProblem == "" && fxNoted("lost against 1-Horned Demon; no drop; Beaten Up cured; the tower is left for Sacha"), "a lost fight is soft: alert, cure, no task problem");
		check(fxCalled("restore"), "the outfit is put back after a loss");

		// the verdict again in the fight outfit: lower max HP there stops the fight
		fxReset();
		smmDTestProps["smm.daily.crimboTowerFight"] = "act";
		fxMaxHpAfterPrep = 2000;
		smmDCTFightRun();
		check(!fxCalled("fight") && fxNoted("not fought: One More Tower at -300,120: maximum HP 2000 does not take 10"), "the rule is checked again after dressing for the fight");

		// two towers: the first not ready, the second still fought; a loss ends the step
		fxReset();
		smmDTestProps["smm.daily.crimboTowerFight"] = "act";
		smmDCLMapCache["-1,5"] = towerRow("One More Tower", "hot");
		fxPrepByElem["hot"] = "maximum HP under the elemental floor";
		smmDCTFightRun();
		check(fxNoted("not fought: One More Tower at -1,5: maximum HP under the elemental floor") && fxCalled("fight:-300,120") && !fxCalled("fight:-1,5"), "a tower not ready is skipped with its alert and the next one is fought: " + smmDGet(kSmmDCTReportKey));
		fxReset();
		smmDTestProps["smm.daily.crimboTowerFight"] = "act";
		smmDCLMapCache["-1,5"] = towerRow("One More Tower", "physical");
		fxFight = "lost|1-Horned Demon|";
		smmDCTFightRun();
		check(fxCalled("fight:-1,5") && !fxCalled("fight:-300,120") && fxNoted("not fought: One More Tower at -300,120: a tower fight was lost earlier in this run"), "after a loss no other tower is fought that day, and the rest are still alerted");

		// a fight left open is the one hard stop
		fxReset();
		smmDTestProps["smm.daily.crimboTowerFight"] = "act";
		fxFight = "open|1-Horned Demon|";
		smmDCTFightRun();
		check(smmDTaskProblem.contains_text("left open"), "a fight left open marks the task failed: " + smmDTaskProblem);
		smmDTaskProblem = "";

		// a choice instead of a fight: left, alert
		fxReset();
		smmDTestProps["smm.daily.crimboTowerFight"] = "act";
		fxFight = "choice||";
		smmDCTFightRun();
		check(smmDTaskProblem == "" && fxNoted("showed a choice, not a fight"), "a choice page is left and alerted, softly");

		// not ready (HP, MP, outfit): not fought, alert
		fxReset();
		smmDTestProps["smm.daily.crimboTowerFight"] = "act";
		fxPrep = "HP 100/12000 is not full";
		smmDCTFightRun();
		check(!fxCalled("fight") && fxNoted("not fought: One More Tower at -300,120: HP 100/12000 is not full"), "a character not ready is not fought");

		// no adventure left; no map
		fxReset();
		smmDTestProps["smm.daily.crimboTowerFight"] = "act";
		fxAdventures = 0;
		smmDCTFightRun();
		check(!fxCalled("fight") && fxNoted("no adventure left"), "no adventure left: not fought, alert");
		fxReset();
		fxAdventures = 0;
		smmDCTFightRun();
		check(smmDGet(kSmmDCTReportKey).contains_text("would fight (report mode;") && smmDGet(kSmmDCTReportKey).contains_text("no adventure left now"), "report: no adventure does not hide the verdict: " + smmDGet(kSmmDCTReportKey));
		fxReset();
		fxMap = "false";
		smmDCTFightRun();
		check(!fxCalled("guard") && smmDGet(kSmmDCTReportKey).contains_text("no live map"), "no live map: nothing checked");
		fxReset();
		smmDTestProps["smm.daily.crimboTowerFight"] = "off";
		check(smmDCTFightReady().contains_text("is off"), "off: the step is not ready");
		smmDCTFightRun();
		check(count(fxCalls) == 0, "off: nothing read");

		// --- crimbo.towerbuy ---------------------------------------------------------
		fxReset();
		check(smmDCTBuyReady() == "", "the purchase defaults to report");
		smmDCTBuyRun();
		check(!fxCalled("buy") && smmDGet(kSmmDCTBuyReportKey).contains_text("demonhorn cap: would buy 1 at up to 13200000 (report mode)"), "report: logs the price it would pay, buys nothing: " + smmDGet(kSmmDCTBuyReportKey));
		check(smmDGet(kSmmDCTBoughtKey) == "", "report: nothing recorded as bought");

		fxReset();
		smmDTestProps["smm.daily.crimboTowerBuy"] = "act";
		fxAverage = 8000000.0; fxMall = 8500000; fxBuyCost = 8500000;
		smmDCTBuyRun();
		check(fxCalled("buy:demonhorn cap|16000000") && fxCalled("buy:double-ended trumpet|9000000"), "act: each buy goes through the guarded buy with its own ceiling");
		check(smmDGet(kSmmDCTBoughtKey) == "demonhorn cap:8500000:20261224|double-ended trumpet:8500000:20261224", "act: each buy is recorded with what it cost: " + smmDGet(kSmmDCTBoughtKey));

		fxReset();
		smmDTestProps["smm.daily.crimboTowerBuy"] = "act";
		fxHeld["demonhorn cap"] = 1; fxHeld["double-ended trumpet"] = 1;
		smmDCTBuyRun();
		check(!fxCalled("buy") && !fxCalled("mall") && !fxCalled("average"), "already held (by hand or by a fight): no price is read and nothing is bought");

		fxReset();
		smmDTestProps["smm.daily.crimboTowerBuy"] = "act";
		fxAverage = 20000000.0; fxMall = 17000000;
		smmDCTBuyRun();
		check(!fxCalled("buy") && smmDGet(kSmmDCTBuyReportKey).contains_text("over the limit"), "over the ceiling: nothing bought");

		fxReset();
		smmDTestProps["smm.daily.crimboTowerBuy"] = "act";
		smmDTestProps[kSmmDCTBoughtKey] = "demonhorn cap:11000000:20261224|double-ended trumpet:8000000:20261224";
		smmDCTBuyRun();
		check(!fxCalled("buy"), "bought once already (and since moved or worn out of sight): never bought again");

		fxReset();
		smmDTestProps["smm.daily.crimboTowerBuy"] = "act";
		fxBuyGets = 0; fxBuyCost = 0;
		smmDCTBuyRun();
		check(smmDGet(kSmmDCTBoughtKey) == "" && fxNoted("did not go through"), "a purchase that does not go through is not recorded, and alerts");

		fxReset();
		remove fxKnown["double-ended trumpet"];
		smmDCTBuyRun();
		check(smmDGet(kSmmDCTBuyReportKey).contains_text("double-ended trumpet: this KoLmafia does not know"), "an item this KoLmafia does not know yet is skipped");
		smmDTestProps["smm.daily.crimboTowerBuy"] = "off";
		check(smmDCTBuyReady().contains_text("is off"), "off: the purchase is not ready");
		dl = smmDCTDecisionLines();
		saw = false;
		foreach i, l in dl if (l.contains_text("crimboTowerBuy = off") && l.contains_text("demonhorn cap 16000000")) saw = true;
		check(saw, "smmdaily decisions shows the purchase switch and the ceilings");
	} finally {
		smmDTestMode = oldTest;
		smmDCTTestIo = "";
		smmDCLMapLoaded = false;
		clear(smmDCLMapCache);
	}

	if (failures == 0) print("PASS smmDailyCrimboTowerTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboTowerTest: " + failures + " of " + checks);
}
