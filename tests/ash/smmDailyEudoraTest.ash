// The correspondent task (issue #578): reading the options page, the default,
// the delivery from inventory counts, the override's one delivery, the late
// switch and the monthly check, against a stand-in for the game.
//
// The fixtures are written by hand around the structure of the pages saved on
// 2026-12-24 (the options form and Apron message list) and 2026-12-27 (a
// New-You Club message, including VIP milestone bonus tables). All names,
// numbers and texts in them are made up.
import <smmDailyTasks.ash>

int checks;
int failures;
void check(boolean ok, string what) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + what, "red"); } }

string option(int id, string label, boolean selected) {
	return "<option " + (selected ? "selected='selected' " : "") + "value=\"" + id + "\">" + label + "</option>";
}
string page(int active) {
	return "<div class=\"opt select\" id=\"opt_whichpenpal\"><input type=\"hidden\" name=\"actions[]\" value=\"whichpenpal\" /><label for=\"whichpenpal\">Choose your Active Correspondent</label>"
		+ "<select name=\"whichpenpal\"><option " + (active == 0 ? "selected='selected' " : "") + "value=\"0\">-- Select Correspondent --</option>" + option(4, "New-You Club", active == 4)
		+ option(5, "Our Daily Candles", active == 5) + option(6, "Black &amp; White Apron", active == 6) + "</select></div>";
}
string vipText(int points, int next) {
	return "You should focus on being <b>energetic</b> today. You currently have " + points + " VIP membership points.<br>You&#39;ll reach the next VIP level at " + next + " points!";
}

// One row of the message list, with its values escaped as the game does.
string row(string fromid, string sender, int sent, string text) {
	string escaped = text.replace_string("\\", "\\\\").replace_string("\"", "\\\"").replace_string("/", "\\/");
	return "{\"id\":\"1001\",\"type\":\"normal\",\"fromid\":\"" + fromid + "\",\"azunixtime\":\"" + sent + "\",\"message\":\"" + escaped
		+ "\",\"fromname\":\"" + sender + "\",\"localtime\":\"01\\/02\\/26 03:04:05 PM\"}";
}
string attachment(int id, string name) {
	return "<center><table class=\"item\" style=\"float: none\" rel=\"id=" + id + "&s=0&q=0&d=0&g=0&t=1&n=1&m=0&p=0&u=u\"><tr><td><img src=\"https://example.invalid/box.gif\" alt=\"" + name + "\" title=\"" + name
		+ "\" class=hand onClick='descitem(1)' ></td><td valign=center class=effect>You acquire an item: <b>" + name + "</b></td></tr></table></center>";
}
string skillTable(string name) {
	return "<center><table><tr><td><img src=\"https://example.invalid/skill.gif\"></td><td valign=center class=effect>You acquire a skill: <b>" + name + "</b></td></tr></table></center>";
}
int noon(string today) { return date_to_timestamp("yyyyMMddZ", today + "-0700") / 1000 + 43200; } // noon in Arizona
string kitName = "Black and White Apron Meal Kit";
string apronSender = "Black &amp; White Apron";
string newYouSender = "The New-You Club";
string apronRow(string today) { return row("-1", apronSender, noon(today), "Made-up words about a meal." + attachment($item[Black and White Apron Meal Kit].to_int(), kitName)); }
string newYouRow(string today, string text) { return row("-1", newYouSender, noon(today), text); }
string newYouRow(string text) { return newYouRow("20261225", text); }

string fxToday;
int fxActive;
string fxPage;        // "" = the ordinary page for fxActive
boolean fxNoPage;
boolean fxRefuse;     // the game does not take a switch
boolean fxNoQuests;
string fxMail;
string [int] fxSwitches;
string [int] fxCalls;
string fxIo(string op, string arg) {
	fxCalls[count(fxCalls)] = op;
	switch (op) {
		case "today": return fxToday;
		case "options": return fxNoPage ? "" : fxPage != "" ? fxPage : page(fxActive);
		case "active": return fxActive == 0 ? "None" : kSmmDEMafiaNames[fxActive];
		case "kmail": return fxMail;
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
	fxMail = "[]";
	day("20261225");
}

item kit = $item[Black and White Apron Meal Kit];
item collecting = $item[Daily Affirmation: Always be Collecting];
item winlose = $item[Daily Affirmation: Think Win-Lose];
item cookie = $item[Affirmation Cookie];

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
	v = smmDEVipFrom("You currently have 31 VIP membership points.  You'll reach the next VIP level at 60 points!");
	check(v.points == 31 && v.next == 60, "double-spaced VIP sentence: " + v.points + "/" + v.next);
	check(smmDEVipFrom("You currently have 1 VIP membership point. You'll reach the next VIP level at 7 points!").points == 1, "one point");
	v = smmDEVipFrom(vipText(35, 60) + " older: " + vipText(33, 60) + vipText(36, 60));
	check(v.points == 36, "the largest total is the latest");
	foreach text in $strings[, You have 14 VIP points, You currently have many VIP membership points] check(smmDEVipFrom(text).points == -1, "not recognised: " + text);
	check(smmDEVipFrom(vipText(40, 30)).points == -1, "a next level below the total is refused");
	check(smmDERedact("pwd=0123456789abcdef0123456789abcdef&x", "") == "pwd=REDACTED&x", "password hashes never reach a saved page");
}

void testMailbox() {
	string player = row("4242", "Example Player", noon("20261225"), "He said \"},{\"fromid\":\"-1\" / \\ " + attachment($item[Black and White Apron Meal Kit].to_int(), kitName));
	string board = row("-1", "Example Board", noon("20261225"), "Dear Player,<br>a prize" + attachment(kit.to_int(), kitName) + attachment(kit.to_int(), kitName));
	SmmDEMailbox box = smmDEMailboxFrom("[" + apronRow("20261225") + "," + player + "," + board + "," + apronRow("20261224") + "]");
	check(box.problem == "" && count(box.mails) == 3, "the game's messages, not a player's: " + box.problem + " " + count(box.mails));
	check(box.mails[0].sender == apronSender && box.mails[0].text.contains_text("<b>" + kitName + "</b>") && box.mails[0].sent == noon("20261225"), "values are unescaped");
	SmmDEDelivery d = smmDEDeliveryFrom(box.mails, "20261225");
	check(d.by == 6 && d.items == kit.to_int() + ":1" && d.problem == "", "one kit from the Apron today: " + d.problem);
	check(smmDEDeliveryFrom(box.mails, "20261226").by == 0, "yesterday's message is not today's delivery");
	check(smmDEMailboxFrom("[]").problem == "" && smmDEMailboxFrom("").problem != "", "an empty list is fine, an empty page is not");
	string whole = "[" + apronRow("20261225") + "]";
	foreach text in $strings[<html>login</html>, null, {}] check(smmDEMailboxFrom(text).problem != "", "refused: " + text);
	check(smmDEMailboxFrom(whole.substring(0, length(whole) - 40)).problem != "" && smmDEMailboxFrom(whole.substring(0, length(whole) - 1)).problem != "", "a list that is cut off is refused");
	check(smmDEMailboxFrom("[{\"id\":\"1\",\"fromid\":\"-1\"}]").problem == "a message without type", "a missing field is refused");
	box = smmDEMailboxFrom("[" + row("4242", apronSender, noon("20261225"), attachment(kit.to_int(), kitName)) + "]");
	check(box.problem == "" && count(box.mails) == 0, "a player with the Apron's name is still a player");
	string long = "";
	for i from 1 to 3000 long += "a\"/";
	check(count(smmDEMailboxFrom("[" + row("-1", "Example Board", 1, long) + "," + apronRow("20261225") + "]").mails) == 2, "long messages");

	// the game day runs from 20:30 to 20:30 in Arizona
	int start = noon("20261225") - 43200 - 12600;
	check(smmDESentOn(start, "20261225") && !smmDESentOn(start - 1, "20261225") && smmDESentOn(start - 1, "20261224"), "a game day starts at rollover");
	check(smmDESentOn(start + 86399, "20261225") && !smmDESentOn(start + 86400, "20261225") && !smmDESentOn(start, "x"), "and ends at the next");

	string [string] bad = {
		"two messages today": apronRow("20261225") + "," + apronRow("20261225"),
		"no attachment": row("-1", apronSender, noon("20261225"), "words"),
		"two attachments": row("-1", apronSender, noon("20261225"), attachment(kit.to_int(), kitName) + attachment(kit.to_int(), kitName)),
		"apron extra table": row("-1", apronSender, noon("20261225"), skillTable("Example Skill") + attachment(kit.to_int(), kitName)),
		"another item": row("-1", apronSender, noon("20261225"), attachment(collecting.to_int(), collecting.name)),
		"name and number disagree": row("-1", apronSender, noon("20261225"), attachment(kit.to_int(), "seal tooth")),
		"several copies": row("-1", apronSender, noon("20261225"), attachment(kit.to_int(), kitName).replace_string("&n=1&", "&n=11&"))
	};
	foreach what, rows in bad {
		d = smmDEDeliveryFrom(smmDEMailboxFrom("[" + rows + "]").mails, "20261225");
		check(d.by == 0 && d.items == "" && d.problem != "", "refused: " + what);
	}
	d = smmDEDeliveryFrom(smmDEMailboxFrom("[" + row("-1", "Our Daily Candles", noon("20261225"), "words" + attachment($item[ear candle].to_int(), "ear candle")) + "]").mails, "20261225");
	check(d.by == 0 && d.problem == "", "a sender whose messages have not been read yet gives no item");

	// New-You Club: ordinary single-table delivery and VIP milestone multi-table delivery
	d = smmDEDeliveryFrom(smmDEMailboxFrom("[" + newYouRow("20261225", "Made-up affirmation words." + attachment(collecting.to_int(), collecting.name)) + "]").mails, "20261225");
	check(d.by == 4 && d.items == collecting.to_int() + ":1" && d.problem == "", "ordinary New-You delivery: " + d.problem);
	string milestoneHtml = "Made-up words. You currently have 31 VIP membership points.  You'll reach the next VIP level at 60 points!"
		+ "<div style=\"border: 1px solid black\">" + attachment(cookie.to_int(), cookie.name) + skillTable("Incredible Self-Esteem") + "</div>"
		+ attachment(winlose.to_int(), winlose.name);
	box = smmDEMailboxFrom("[" + newYouRow("20261225", milestoneHtml) + "]");
	d = smmDEDeliveryFrom(box.mails, "20261225");
	check(d.by == 4 && d.items == winlose.to_int() + ":1" && d.problem == "", "New-You VIP milestone delivery: " + d.problem);
	SmmDEVip mv = smmDEVipFrom(box.mails[0].text);
	check(mv.points == 31 && mv.next == 60, "New-You VIP milestone points: " + mv.points + "/" + mv.next);

	string malformedItem = "<table class=\"item\"><tr><td>broken item table</td></tr></table>";
	string [string] badNewYou = {
		"cookie only (0 affirmations)": newYouRow("20261225", "<div style=\"border: 1px solid black\">" + attachment(cookie.to_int(), cookie.name) + "</div>"),
		"skill table only (0 affirmations)": newYouRow("20261225", "<div style=\"border: 1px solid black\">" + skillTable("Incredible Self-Esteem") + "</div>"),
		"two affirmations": newYouRow("20261225", attachment(collecting.to_int(), collecting.name) + attachment(winlose.to_int(), winlose.name)),
		"unknown non-cookie item": newYouRow("20261225", attachment(kit.to_int(), kitName)),
		"unknown item alongside affirmation": newYouRow("20261225", attachment(kit.to_int(), kitName) + attachment(collecting.to_int(), collecting.name)),
		"affirmation id/name mismatch": newYouRow("20261225", attachment(collecting.to_int(), "seal tooth")),
		"cookie id/name mismatch": newYouRow("20261225", attachment(cookie.to_int(), "seal tooth") + attachment(collecting.to_int(), collecting.name)),
		"malformed item table alone": newYouRow("20261225", malformedItem),
		"malformed item table alongside affirmation": newYouRow("20261225", malformedItem + attachment(collecting.to_int(), collecting.name)),
		"cookie with n=2 alongside affirmation": newYouRow("20261225", attachment(cookie.to_int(), cookie.name).replace_string("&n=1&", "&n=2&") + attachment(collecting.to_int(), collecting.name)),
		"two New-You messages today": newYouRow("20261225", attachment(collecting.to_int(), collecting.name)) + "," + newYouRow("20261225", attachment(winlose.to_int(), winlose.name))
	};
	foreach what, rows in badNewYou {
		d = smmDEDeliveryFrom(smmDEMailboxFrom("[" + rows + "]").mails, "20261225");
		check(d.by == 0 && d.items == "" && d.problem != "", "refused New-You (" + what + "): " + d.by + " " + d.problem);
	}
}

void testMessageDelivery() {
	fresh("report", 6);
	fxMail = "[" + apronRow("20261225") + "]";
	smmDERun();
	SmmDEDay d = smmDELoadDays()["20261225"];
	check(d.by == 6 && d.items == kit.to_int() + ":1" && d.how == "message" && d.days == 1, "the first day needs no earlier counts: " + d.how);
	smmDESaveCounts();
	day("20261228");
	smmDETestCounts[kit.to_int()] = 50; // bought
	fxMail = "[" + apronRow("20261228") + "," + apronRow("20261225") + "]";
	smmDERun();
	d = smmDELoadDays()["20261228"];
	check(d.items == kit.to_int() + ":1" && d.how == "message" && d.days == 1, "the message beats the inventory, and covers its own day");
	smmDESaveCounts();
	day("20261229");
	smmDETestCounts[kit.to_int()] = 51;
	fxMail = "<html>";
	smmDERun();
	d = smmDELoadDays()["20261229"];
	check(d.by == 6 && d.how == "inventory change; the message list has an unknown structure", "a refused list falls back to the inventory: " + d.how);
	check(smmDETestSaved contains "smm-eudora-message-apron-20261229-api.txt", "and is kept, although a first one was");
	day("20261230");
	fxActive = 4; // switched by hand after the delivery
	fxMail = "[" + apronRow("20261230") + "]";
	smmDERun();
	check(smmDELoadDays()["20261230"].by == 6, "the sender decides, not the setting");

	fresh("report", 4);
	fxMail = "[" + newYouRow("20261225", "Made-up words." + attachment(collecting.to_int(), collecting.name)) + "]";
	smmDERun();
	d = smmDELoadDays()["20261225"];
	check(d.by == 4 && d.items == collecting.to_int() + ":1" && d.how == "message" && d.days == 1, "ordinary New-You message delivery: " + d.how);
	smmDESaveCounts();
	day("20261226");
	fxMail = "[" + newYouRow("20261226", "You currently have 31 VIP membership points.  You'll reach the next VIP level at 60 points!<div style=\"border: 1px solid black\">"
		+ attachment(cookie.to_int(), cookie.name) + skillTable("Incredible Self-Esteem") + "</div>" + attachment(winlose.to_int(), winlose.name)) + "]";
	smmDERun();
	d = smmDELoadDays()["20261226"];
	check(d.by == 4 && d.items == winlose.to_int() + ":1" && d.how == "message" && d.days == 1 && d.vip == "31/60", "New-You VIP milestone message delivery: " + d.how + " " + d.vip);

	fresh("report", 4);
	smmDERun(); smmDESaveCounts();
	day("20261226");
	smmDETestCounts[collecting.to_int()] = 1;
	fxActive = 5; // switched by hand after New-You's delivery
	fxMail = "[" + newYouRow("20261226", vipText(31, 60) + attachment(collecting.to_int(), collecting.name)) + "]";
	smmDERun();
	d = smmDELoadDays()["20261226"];
	check(d.by == 4 && d.items == collecting.to_int() + ":1" && d.how == "message" && d.vip == "31/60" && smmDGet("smm.daily.eudoraRaw.4") == "20261226", "New-You's first message is read and kept after a switch away: " + d.how + " " + d.vip);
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
	check(count(smmDETestSaved) == 2 && smmDGet(kSmmDEOptionsKey) == "20261225", "the options page and the message list are kept once");
	check(smmDGet("smm.daily.eudoraRawTries.6") == "1" && smmDGet("smm.daily.eudoraRaw.6") == "", "a list that does not name the Apron leaves the first message wanted");
	day("20261226");
	fxMail = "[" + row("4242", "Example Player", noon("20261226"), "I like the White Apron") + "]";
	smmDERun();
	check(smmDGet("smm.daily.eudoraRaw.6") == "", "nor does a player who names it");
	day("20261227");
	fxMail = "[" + apronRow("20261227") + "]";
	smmDERun();
	check(smmDGet("smm.daily.eudoraRaw.6") == "20261227" && (smmDETestSaved contains "smm-eudora-message-apron-20261227-api.txt"), "the first message is kept");
	int kept = count(smmDETestSaved);
	day("20261228");
	fxMail = "[" + apronRow("20261228") + "]";
	smmDERun();
	check(count(smmDETestSaved) == kept, "after that no list is kept");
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
	fxMail = "[" + newYouRow(vipText(31, 60)) + "," + row("4242", "Example Player", noon("20261226"), vipText(99, 120)) + "]";
	quest(0, 5);
	smmDERun();
	check(said("confirmed: New-You Club, set on 20261225"), "the next run confirms it: " + allSaid());
	check(smmDGet(kSmmDEPointsKey) == "31", "the VIP total is stored for completion.read, and a player quoting one is not");
	check(smmDELoadDays()["20261226"].by == 4 && smmDELoadDays()["20261226"].quest == "Saucestorm against fluffy bunny, 0 of 5", "delivery and quest are on record");
	check(count(fxSwitches) == 0, "New-You stays");
	day("20261227");
	fxMail = "[" + newYouRow(vipText(14, 21)) + "]";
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
	testMailbox();
	testMessageDelivery();
	testReport();
	testDelivery();
	testAct();
	testOverride();
	testMonth();
	testRegistered();
	if (failures == 0) print("PASS smmDailyEudoraTest: " + checks + " checks");
	else print("FAILED smmDailyEudoraTest: " + failures + " of " + checks);
}
