// The correspondent task (issue #578): reading the options page, the default,
// the delivery from inventory counts, the override's one delivery, the late
// switch and the monthly check, against a stand-in for the game.
//
// The page fixtures are made up from what KoLmafia, autoscend and greenbox
// match (a select called whichpenpal, options 1 to 6, one selected). The
// message text is the KoL wiki's template. Neither has been saved from this
// account yet, so these tests prove the rules, not the page formats.
import <smmDailyTasks.ash>

int checks;
int failures;
void check(boolean ok, string what) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + what, "red"); } }

string option(int id, string label, boolean selected) {
	return "<option " + (selected ? "selected='selected' " : "") + "value=\"" + id + "\">" + label + "</option>";
}
string page(int active) {
	return "<html><b>Eudora</b> Choose your Active Correspondent <select name=\"whichpenpal\">" + option(4, "New-You Club", active == 4)
		+ option(5, "Our Daily Candles", active == 5) + option(6, "Black &amp; White Apron", active == 6) + "</select></html>";
}
string vipText(int points, int next) {
	return "You should focus on being <b>energetic</b> today. You currently have " + points + " VIP membership points.<br>You&#39;ll reach the next VIP level at " + next + " points!";
}

string fxToday;
int fxActive;
string fxPage;        // "" = the ordinary page for fxActive
boolean fxNoPage;
boolean fxRefuse;     // the game does not take a switch
boolean fxNoQuests;
string fxInbox;
string [int] fxSwitches;
string [int] fxCalls;
string fxIo(string op, string arg) {
	fxCalls[count(fxCalls)] = op;
	switch (op) {
		case "today": return fxToday;
		case "options": return fxNoPage ? "" : fxPage != "" ? fxPage : page(fxActive);
		case "active": return fxActive == 0 ? "None" : kSmmDEMafiaNames[fxActive];
		case "inbox": return fxInbox;
		case "kmail": return "[]";
		case "quests": return (!fxNoQuests).to_string();
		case "switch":
			fxSwitches[count(fxSwitches)] = arg;
			if (fxRefuse) return "false";
			fxActive = smmDEIdFrom(arg);
			return "true";
	}
	abort("fxIo: unknown operation " + op);
	return "";
}
boolean called(string op) { foreach i, c in fxCalls if (c == op) return true; return false; }
boolean said(string text) { foreach i, n in smmDETestNotes if (n.contains_text(text)) return true; return false; }
string allSaid() { string out = ""; foreach i, n in smmDETestNotes out += n + " / "; return out; }

void day(string today) {
	fxToday = today;
	smmDTestEpoch = today + ":1:1";
	foreach name in smmDTestProps if (name.starts_with("_")) smmDTestProps[name] = ""; // rollover
	clear(fxCalls); clear(fxSwitches); clear(smmDETestNotes);
	fxPage = ""; fxNoPage = false; fxRefuse = false; fxNoQuests = false;
}
void quest(int done, int wanted) {
	smmDTestProps["_newYouQuestSkill"] = "Saucestorm";
	smmDTestProps["_newYouQuestMonster"] = "fluffy bunny";
	smmDTestProps["_newYouQuestSharpensDone"] = done;
	smmDTestProps["_newYouQuestSharpensToDo"] = wanted;
}
void fresh(string mode, int active) {
	clear(smmDTestProps);
	clear(smmDETestCounts);
	clear(smmDETestSaved);
	SmmDEDay [string] none; int [int] noCounts;
	map_to_file(none, smmDEFile("days"));
	map_to_file(noCounts, smmDEFile("counts"));
	smmDTestProps["smm.daily.eudora"] = mode;
	fxActive = active;
	fxInbox = "Messages: Inbox";
	day("20261225");
}

item kit = $item[Black and White Apron Meal Kit];
item collecting = $item[Daily Affirmation: Always be Collecting];
item winlose = $item[Daily Affirmation: Think Win-Lose];

void testSettings() {
	check(smmDEModeFrom("") == "report" && smmDEModeFrom("ACT") == "act" && smmDEModeFrom("off") == "off" && smmDEModeFrom("actt") == "report", "a typo is report, never act");
	check(smmDSettings["eudora"].fallback == "report", "it ships in report");
	check(smmDEIdFrom("New You") == 4 && smmDEIdFrom("5") == 5 && smmDEIdFrom("candles") == 0 && smmDEIdFrom("") == 0 && smmDEIdFrom("7") == 0, "override names");
	foreach id, key in kSmmDEKeys check(smmDEIdFrom(key) == id && smmDEIdFromMafia(kSmmDEMafiaNames[id]) == id, "names of " + id);
	check(smmDEDaysBetween("20261231", "20270101") == 1 && smmDEDaysBetween("x", "20270101") == -1 && smmDEDaysBetween("20270313", "20270315") == 2, "days between");
}

void testPage() {
	SmmDEOptions o = smmDEOptionsFrom(page(6));
	check(o.problem == "" && o.active == 6 && count(o.listed) == 3 && (o.listed contains 4) && !(o.listed contains 3), "the ordinary page: " + o.problem);
	check(o.label[4] == "New-You Club", "the page's own label is kept");
	o = smmDEOptionsFrom("<select id=x name='whichpenpal'><option value=4 selected>N</option><option value='0'>None</option></select>");
	check(o.problem == "" && o.active == 4 && count(o.listed) == 1, "other quoting, and a None option: " + o.problem);
	string [string] bad = {
		"": "did not load",
		"<select name=\"whichgarden\"></select>": "no list",
		"<select name=\"whichpenpal\"></select>": "empty",
		"<select name=\"whichpenpal\">" + option(7, "New", true) + "</select>": "unknown option",
		"<select name=\"whichpenpal\">" + option(4, "a", false) + "</select>": "0 options",
		"<select name=\"whichpenpal\">" + option(4, "a", true) + option(5, "b", true) + "</select>": "2 options",
		"<select name=\"whichpenpal\">" + option(4, "a", true) + option(4, "b", false) + "</select>": "twice",
		"<select name=\"whichpenpal\"><option>x</option></select>": "without a number"
	};
	foreach text, why in bad check(smmDEOptionsFrom(text).problem.contains_text(why), "refused (" + why + "): " + smmDEOptionsFrom(text).problem);
	check(smmDEOptionsFrom(page(4) + page(5)).problem != "", "two lists are refused");
}

void testDefault() {
	check(smmDEDefaultFrom($ints[4, 5, 6], 7, 0) == 4, "New-You when listed");
	check(smmDEDefaultFrom($ints[1, 5, 6], 7, 0) == 1, "Pen Pal without New-You");
	check(smmDEDefaultFrom($ints[2, 5, 6], 7, 0) == 5, "Candles without both");
	check(smmDEDefaultFrom($ints[2, 6], 7, 0) == 2, "GameInform over the Apron");
	check(smmDEDefaultFrom($ints[6], 7, 0) == 6, "the Apron alone");
	check(smmDEDefaultFrom($ints[3, 4], 7, 24) == 3 && smmDEDefaultFrom($ints[3, 4], 7, 25) == 4 && smmDEDefaultFrom($ints[3, 4], 0, 0) == 4, "Xi for 25 deliveries, while recipes are missing");
	boolean [int] none;
	check(smmDEDefaultFrom(none, 7, 0) == 0, "nothing listed, no default");
}

void testGain() {
	clear(smmDETestCounts);
	smmDETestCounts[kit.to_int()] = 954;
	int [int] before = smmDECounts("20261224");
	smmDETestCounts[kit.to_int()] = 955;
	SmmDEGain g = smmDEGainFrom(before, smmDECounts("20261225"), 6, 1);
	check(g.by == 6 && g.items == kit.to_int() + ":1", "one kit more is the Apron's delivery");
	g = smmDEGainFrom(before, smmDECounts("20261225"), 4, 1);
	check(g.by == 6 && g.how.contains_text("not from the correspondent active"), "a switch by hand since: still the Apron's");
	smmDETestCounts[kit.to_int()] = 960;
	check(smmDEGainFrom(before, smmDECounts("20261225"), 6, 1).by == 0, "six kits in a day were bought, not delivered");
	check(smmDEGainFrom(before, smmDECounts("20261230"), 6, 6).by == 6, "but they fit six days");
	check(smmDEGainFrom(before, smmDECounts("20261224"), 6, 0).by == 0, "the same day's counts say nothing");
	int [int] empty;
	check(smmDEGainFrom(empty, before, 6, 1).by == 0, "no earlier counts");
	remove before[kit.to_int()];
	check(smmDEGainFrom(before, smmDECounts("20261225"), 6, 1).by == 0, "an item missing from the saved counts is not a gain");
	smmDETestCounts[collecting.to_int()] = 1; smmDETestCounts[$item[ear candle].to_int()] = 1;
	check(smmDEGainFrom(before, smmDECounts("20261225"), 6, 1).by == 0, "two correspondents fit and neither is active: unknown");
	clear(smmDETestCounts);
	before = smmDECounts("20261224");
	foreach it in $items[ear candle, banana candle, Salsa Caliente&trade; candle] smmDETestCounts[it.to_int()] = 1;
	g = smmDEGainFrom(before, smmDECounts("20261225"), 5, 1);
	check(g.by == 5 && g.items.split_string(",").count() == 3, "three candles are one delivery: " + g.items);
}

void testVip() {
	SmmDEVip v = smmDEVipFrom(vipText(14, 21));
	check(v.points == 14 && v.next == 21, "the wiki's sentence: " + v.points + "/" + v.next);
	check(smmDEVipFrom("You currently have 1 VIP membership point. You'll reach the next VIP level at 7 points!").points == 1, "one point");
	v = smmDEVipFrom(vipText(35, 60) + " older: " + vipText(33, 60) + vipText(36, 60));
	check(v.points == 36, "the largest total is the latest");
	foreach text in $strings[, You have 14 VIP points, You currently have many VIP membership points] check(smmDEVipFrom(text).points == -1, "not recognised: " + text);
	check(smmDEVipFrom(vipText(40, 30)).points == -1, "a next level below the total is refused");
	check(smmDERedact("pwd=0123456789abcdef0123456789abcdef&x", "") == "pwd=REDACTED&x", "password hashes never reach a saved page");
}

void testReport() {
	fresh("report", 6);
	smmDTestProps["smm.daily.eudoraOverride"] = "candle";
	smmDERun();
	check(count(fxSwitches) == 0 && !called("switch") && fxActive == 6, "report sends no switch");
	check(said("would switch Black and White Apron -> New-You Club"), "report says what it would do: " + allSaid());
	check(said("4 New-You Club ('New-You Club')"), "and lists the page for the comparison");
	check(smmDTestProps["smm.daily.eudoraOverride"] == "candle" && smmDGet(kSmmDEOverrideStateKey) == "", "an override waits for act");
	check(smmDELateReady() != "", "report never has a late switch");
	check(count(smmDETestSaved) == 3 && smmDGet(kSmmDEOptionsKey) == "20261225", "the options page and the inbox are kept once");
	check(smmDGet("smm.daily.eudoraRawTries.6") == "1" && smmDGet("smm.daily.eudoraRaw.6") == "", "an inbox that does not name the Apron leaves the first message wanted");
	day("20261226");
	fxInbox = "From The Black and White Apron";
	smmDERun();
	check(smmDGet("smm.daily.eudoraRaw.6") == "20261226" && (smmDETestSaved contains "smm-eudora-message-apron-20261226-inbox.txt"), "the first message is kept");
	day("20261227");
	smmDERun();
	check(!called("inbox"), "after that the inbox is left alone");
	fresh("off", 6);
	check(smmDEReady() != "" && smmDELateReady() != "", "off: neither task is ready");
	smmDESaveCounts();
	check(count(fxCalls) == 0, "off: nothing is read");
}

void testDelivery() {
	fresh("report", 6);
	smmDETestCounts[kit.to_int()] = 954;
	smmDESaveCounts();
	int [int] saved;
	file_to_map(smmDEFile("counts"), saved);
	check(count(saved) == 0, "no counts are saved before the day's delivery is on record");
	smmDERun();
	check(said("no item counts from an earlier run"), "the first day has nothing to compare with");
	smmDESaveCounts();
	day("20261226");
	smmDETestCounts[kit.to_int()] = 955;
	smmDERun();
	SmmDEDay [string] days = smmDELoadDays();
	check(count(days) == 2 && days["20261226"].by == 6 && days["20261226"].days == 1 && days["20261226"].items == kit.to_int() + ":1", "the delivery is on record");
	smmDESaveCounts();
	smmDETestCounts[kit.to_int()] = 960; // bought later in the day
	clear(smmDETestNotes);
	smmDERun(); // smmdaily retry eudora
	days = smmDELoadDays();
	check(days["20261226"].items == kit.to_int() + ":1" && !said("delivery:"), "a second run the same day keeps the record");
	smmDTestEpoch = "20261226:2:1"; // ascended the same day
	smmDTestProps[kSmmDESeenKey] = "";
	smmDERun();
	check(smmDELoadDays()["20261226"].items == kit.to_int() + ":1" && smmDGet(kSmmDESeenKey) == "20261226:2:1", "nor does an ascension overwrite it");
}

void testAct() {
	fresh("act", 6);
	smmDERun();
	check(count(fxSwitches) == 1 && fxSwitches[0] == "newyou" && fxActive == 4, "act switches to the default");
	check(smmDELateReady() != "", "nothing is left for the late task");
	smmDESaveCounts();
	day("20261226");
	smmDETestCounts[collecting.to_int()] = 1;
	fxInbox = "New-You Club " + vipText(31, 60);
	quest(0, 5);
	smmDERun();
	check(said("confirmed: New-You Club, set on 20261225"), "the next run confirms it: " + allSaid());
	check(smmDGet(kSmmDEPointsKey) == "31", "the VIP total is stored for completion.read");
	check(smmDELoadDays()["20261226"].by == 4 && smmDELoadDays()["20261226"].quest == "Saucestorm against fluffy bunny, 0 of 5", "delivery and quest are on record");
	check(count(fxSwitches) == 0, "New-You stays");
	day("20261227");
	fxInbox = vipText(14, 21);
	smmDERun();
	check(smmDGet(kSmmDEPointsKey) == "31", "an older total never lowers it");
	fxActive = 5; // by hand after the run
	day("20261228");
	smmDERun();
	check(fxActive == 4, "a switch typed by hand lasts one delivery");

	// a refused switch: once more after the completion phase, then an alert
	fresh("act", 6);
	fxRefuse = true;
	smmDERun();
	check(count(fxSwitches) == 1 && smmDELateReady() == "" && smmDGet(kSmmDESetKey) == "", "a refused switch waits for the late task");
	smmDELate();
	check(count(fxSwitches) == 2 && smmDELateReady() != "" && said("did not confirm"), "which tries once and gives up");
	check(smmDTaskProblem == "", "neither failure fails the day");

	// a page it does not understand
	fresh("act", 6);
	fxPage = "<select name=\"whichpenpal\">" + option(8, "Something new", true) + "</select>";
	smmDERun();
	check(count(fxSwitches) == 0 && (smmDETestSaved contains "smm-eudora-options-20261225.txt") && smmDGet(kSmmDEOptionsKey) == "", "an unknown page switches nothing and is kept");
	fresh("act", 6);
	fxPage = page(5); // KoLmafia says the Apron
	smmDERun();
	check(count(fxSwitches) == 0 && said("KoLmafia says Black and White Apron"), "a page that disagrees with KoLmafia switches nothing");
	fxPage = "";
	smmDELate();
	check(fxActive == 4, "the late task reads the page again");
}

void testOverride() {
	// away from New-You with a quest open: after the completion phase
	fresh("act", 4);
	smmDTestProps["smm.daily.eudoraOverride"] = "candle";
	quest(2, 5);
	smmDERun();
	check(count(fxSwitches) == 0 && smmDELateReady() == "", "an open quest holds the switch");
	smmDELate();
	check(fxActive == 5 && smmDGet(kSmmDEOverrideStateKey) == "5|20261225|applied", "the late task makes it");
	check(smmDTestProps["smm.daily.eudoraOverride"] == "candle", "the override stays until its delivery");
	day("20261226");
	smmDERun();
	check(smmDTestProps["smm.daily.eudoraOverride"] == "" && smmDGet(kSmmDEOverrideStateKey) == "" && fxActive == 4, "one delivery, then the default again");
	check(said("held over rollover"), "and it says so: " + allSaid());

	// the run stopped before the late task
	fresh("act", 4);
	smmDTestProps["smm.daily.eudoraOverride"] = "candle";
	quest(2, 5);
	smmDERun();
	day("20261226");
	smmDERun();
	check(count(fxSwitches) == 0 && fxActive == 4 && smmDTestProps["smm.daily.eudoraOverride"] == "" && said("was missed"), "a missed override is reported and cleared, never a day late");

	// the page could not be read all day: also missed, not new
	fresh("act", 4);
	smmDTestProps["smm.daily.eudoraOverride"] = "candle";
	fxNoPage = true;
	smmDERun(); smmDELate();
	check(smmDELateReady() != "" && said("not understood"), "the late task reads once more, says so and gives up");
	day("20261226");
	smmDERun();
	check(count(fxSwitches) == 0 && said("was missed"), "an override that met an unreadable page is missed too");

	// quest done, or no quest: at once; an unreadable log counts as open
	fresh("act", 4);
	smmDTestProps["smm.daily.eudoraOverride"] = "candle";
	quest(5, 5);
	smmDERun();
	check(fxActive == 5, "a finished quest does not hold the switch");
	fresh("act", 4);
	smmDTestProps["smm.daily.eudoraOverride"] = "candle";
	fxNoQuests = true;
	smmDERun();
	check(fxActive == 4 && smmDELateReady() == "", "an unreadable quest log does");

	foreach wrong in $strings[xi, nonsense] {
		fresh("act", 4);
		smmDTestProps["smm.daily.eudoraOverride"] = wrong;
		smmDERun();
		check(count(fxSwitches) == 0 && smmDTestProps["smm.daily.eudoraOverride"] == "", "an override not on the page is cleared: " + wrong);
	}
}

void testMonth() {
	fresh("report", 4);
	clear(smmDETestPrices);
	foreach id in $ints[4, 5] foreach i, it in smmDEItems(id) smmDETestPrices[it.to_int()] = id == 4 ? 7000 : 1000;
	smmDERun();
	check(said("Pricegun did not answer for every item") && smmDGet(kSmmDEMonthKey) == "", "without every answer the month stays open");
	smmDETestPrices[kit.to_int()] = 146;
	smmDERun();
	check(smmDGet(kSmmDEMonthKey) == "202612" && said("New-You Club: 7000 Meat a day") && said("Our Daily Candles: 3000 Meat a day") && said("no other owned correspondent is worth 20% more"), "the check: " + allSaid());
	clear(smmDETestNotes);
	smmDERun();
	check(!said("monthly price check"), "once a month");

	float [int] price;
	foreach i, it in smmDEItems(4) price[it.to_int()] = 1000;
	foreach i, it in smmDEItems(5) price[it.to_int()] = 500;
	price[kit.to_int()] = 100;
	SmmDEDay [string] days;
	SmmDEDay a; a.by = 4; a.items = collecting.to_int() + ":1"; a.days = 1;
	SmmDEDay b; b.by = 4; b.items = winlose.to_int() + ":1"; b.days = 3;
	SmmDEDay old; old.by = 4; old.items = winlose.to_int() + ":9"; old.days = 1;
	days["20261224"] = a; days["20261223"] = b; days["20261125"] = old;
	string [int] lines = smmDEMonthLines($ints[4, 5, 6], price, days, "20261225", 4);
	check(lines[0].contains_text("500 a day over 4 day(s)"), "the real mean covers 30 days and every day of a gap: " + lines[0]);
	check(lines[3].contains_text("50% more than New-You Club"), "20% or more is pointed out: " + lines[3]);
}

void testRegistered() {
	SmmDTask early = smmDTasks[smmDTaskIndex["eudora"]];
	SmmDTask late = smmDTasks[smmDTaskIndex["eudora.late"]];
	check(early.phase == 1 && !early.spends_turns && early.nobuy && !smmDIsCriticalTask(early), "eudora: phase 1, free, buys nothing, never critical");
	check(smmDTaskIndex["eudora"] < smmDTaskIndex["reserve.stock"], "before anything buys");
	check(smmDTaskIndex["eudora.late"] > smmDTaskIndex["completion.locket"] && smmDTaskIndex["eudora.late"] > smmDTaskIndex["completion.fax"]
		&& smmDTaskIndex["eudora.late"] > smmDTaskIndex["crimbo.labyrinth"], "eudora.late: after the completion phase, also when it runs behind the labyrinth");
	check(smmDCapacityLockAllowsTask("eudora") && smmDCapacityLockAllowsTask("eudora.late"), "the diet's capacity lock does not hold them back");
	check(smmDHookRunEnd == "smmDTRunEnd", "a run saves its counts at its end");
}

void main() {
	smmDTestMode = true;
	smmDETestIo = "fxIo";
	testSettings();
	testPage();
	testDefault();
	testGain();
	testVip();
	testReport();
	testDelivery();
	testAct();
	testOverride();
	testMonth();
	testRegistered();
	if (failures == 0) print("PASS smmDailyEudoraTest: " + checks + " checks");
	else print("FAILED smmDailyEudoraTest: " + failures + " of " + checks);
}
