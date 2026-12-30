// smmDaily: the correspondent (Eudora) slot. Reads which correspondents are
// owned and which is active, sets the default of the slot plan, and records
// what each day's delivery was. Plan: docs/slot-plans/correspondence.md
// (sections 4, 5 and 10, follow-up 1; issue #578). Guide: docs/daily-script.md,
// "Correspondent".
//
// One setting, smm.daily.eudora:
//   off     nothing is read
//   report  (default) reads, records and prints what it would do; no request
//           that changes anything is sent
//   act     also switches the correspondent
//
// What the parsing rests on:
// - The options page (account.php?tab=correspondence), saved from this account on
//   2026-12-24: one select named whichpenpal, option 0 for none and 1 to 6 for the
//   owned correspondents, the current one marked selected. smmDEOptionsFrom
//   refuses anything else, and a page that disagrees with KoLmafia's own reading
//   of the setting; the page is kept.
// - The message list (api.php?what=kmail), verified from 19 Black and White
//   Apron deliveries (saved 2026-12-24) and a New-You Club delivery (saved
//   2026-12-27, including a VIP milestone block with Affirmation Cookie and
//   skill tables alongside the Daily Affirmation item table). The messages.php
//   inbox page leaves correspondence out, so it is not read. kSmmDESenders
//   lists the senders whose item is read. Any other correspondent's item comes
//   from the change in inventory until its first message, kept in KoLmafia's
//   data folder, has been read.
// - The New-You VIP total sentence wording was verified from the 2026-12-27
//   capture (matching the KoL wiki's wording).
// - The day's New-You quest comes from KoLmafia's own quest log preferences.
//
// Everything that touches the game goes through smmDEIo(), smmDECountNow() and
// smmDEPrice(), which the tests replace, so all of it is tested offline.

import <smmDailyCore.ash>
import <smmPricegun.ash>
import <smmIotmItems.ash>

boolean smmDESettings =
	smmDDeclare("eudora", "report", "the correspondent (Eudora) slot: off, report (reads, records and prints what it would do; changes nothing) or act (also switches). Move to act after one report matches the game's Options page")
	&& smmDDeclare("eudoraOverride", "", "act only: a correspondent for one delivery (penpal, game, xi, newyou, candle or apron); it is set at the next run and cleared at the run after that");

int kSmmDEXi = 3;
int kSmmDENewYou = 4;
int kSmmDECandles = 5;
int kSmmDEXiDeliveries = 25;    // section 5: the Xi stint
int kSmmDEMessageTries = 7;     // days a message list that is not understood, or does not name the correspondent, is kept
// KoLmafia's keywords (the eudora command) and names, by option number.
string [int] kSmmDEKeys = {1: "penpal", 2: "game", 3: "xi", 4: "newyou", 5: "candle", 6: "apron"};
string [int] kSmmDENames = {1: "My Own Pen Pal kit", 2: "GameInformPowerDailyPro", 3: "Xi Receiver Unit", 4: "New-You Club", 5: "Our Daily Candles", 6: "Black and White Apron"};
// What eudora() returns.
string [int] kSmmDEMafiaNames = {1: "Penpal", 2: "GameInformPowerDailyPro Magazine", 3: "Xi Receiver Unit", 4: "New-You Club", 5: "Our Daily Candles", 6: "Black & White Apron"};
// The sender of each correspondent whose message format is known, as the message list spells it.
string [int] kSmmDESenders = {4: "The New-You Club", 6: "Black &amp; White Apron"};
// A text that names the correspondent, for knowing that a saved message list holds its message.
string [int] kSmmDEMessageWords = {1: "pen pal", 2: "gameinform", 3: "planet xi", 4: "new-you", 5: "daily candles", 6: "white apron"};

string kSmmDESetKey = "smm.daily.eudoraSet";                // id|date of the last switch, until the next run confirms it
string kSmmDEOverrideStateKey = "smm.daily.eudoraOverrideState"; // id|date|pending or applied
string kSmmDELateKey = "_smm.daily.eudoraLate";             // the epoch in which eudora.late still has a switch to make
string kSmmDESeenKey = "_smm.daily.eudoraSeen";             // the epoch whose delivery is on record: only then may a run save new counts
string kSmmDEMonthKey = "smm.daily.eudoraMonth";            // yyyyMM of the last monthly price check
string kSmmDEOptionsKey = "smm.daily.eudoraOptionsSaved";   // the date the first options page was kept
string kSmmDEPointsKey = "smm.eudora.newYouPoints";         // New-You VIP points, read by completion.read (#581)

string smmDEName(int id) { return (kSmmDENames contains id) ? kSmmDENames[id] : id == 0 ? "none" : "number " + id; }
string smmDEModeFrom(string setting) {
	string mode = setting.to_lower_case();
	return mode == "off" || mode == "act" ? mode : "report"; // a typo never acts
}
string smmDEMode() { return smmDEModeFrom(smmDSetting("eudora")); }

// A keyword or an option number; 0 when it is neither.
int smmDEIdFrom(string text) {
	string want = replace_all(create_matcher("\\s+", text.to_lower_case()), "");
	foreach id, key in kSmmDEKeys if (want == key || want == id.to_string()) return id;
	return 0;
}
int smmDEIdFromMafia(string name) {
	foreach id, known in kSmmDEMafiaNames if (name == known) return id;
	return 0;
}

// ---------------------------------------------------------------------------
// The game, or a test's stand-in for it

string smmDETestIo;              // tests only: string fn(string op, string arg)
int [int] smmDETestCounts;       // tests only: item id -> copies owned
float [int] smmDETestPrices;     // tests only: item id -> average sale price; absent = not answered
string [int] smmDETestNotes;     // tests only: what was said, in order
string [string] smmDETestSaved;  // tests only: raw pages, by file name

string smmDEIo(string op, string arg) {
	if (smmDTestMode) {
		if (smmDETestIo == "") abort("smmDEIo: a test called '" + op + "' with no stand-in");
		return call string smmDETestIo(op, arg);
	}
	switch (op) {
		case "today": return smmGameDate();
		case "options": return visit_url("account.php?tab=correspondence");
		case "active": return eudora();
		case "kmail": return visit_url("api.php?what=kmail&count=100&for=smmdaily");
		case "quests": { boolean ok = cli_execute("refresh quests"); return ok.to_string(); }
		case "switch": { // KoLmafia reads the setting back from the game: true is a confirmed switch
			if (smmDEMode() != "act") abort("smmDaily: the correspondent may only be switched with smm.daily.eudora = act");
			boolean ok = eudora(arg);
			return ok.to_string();
		}
	}
	abort("smmDEIo: unknown operation " + op);
	return "";
}

int smmDECountNow(item it) {
	if (smmDTestMode) return smmDETestCounts[it.to_int()];
	return item_amount(it) + equipped_amount(it) + closet_amount(it) + storage_amount(it) + display_amount(it);
}

// The average sale price; 0 when there is none, -1 when Pricegun has not answered today.
float smmDEPrice(item it) {
	if (smmDTestMode) return (smmDETestPrices contains it.to_int()) ? smmDETestPrices[it.to_int()] : -1.0;
	if (!it.tradeable) return 0;
	string answer = smmPricegunResponse(it);
	return smmPricegunAnswered(it) ? smmPricegunParseAverage(answer, it.to_int()) : -1.0;
}

void smmDESay(string text, string color) {
	print("smmDaily: correspondent: " + text, color);
	if (smmDTestMode) smmDETestNotes[count(smmDETestNotes)] = text;
	else smmDLog("eudora", "NOTE", text);
}
void smmDESay(string text) { smmDESay(text, "blue"); }
void smmDEAlert(string text) {
	print("SMM_DAILY_ALERT eudora: " + text, "red");
	smmDESay(text, "red");
}

string smmDERedact(string page, string sessionHash) {
	string out = page;
	if (length(sessionHash) >= 8) out = replace_string(out, sessionHash, "REDACTED").to_string();
	return replace_all(create_matcher("(?i)(?<![0-9a-f])[0-9a-f]{32}(?![0-9a-f])", out), "REDACTED");
}

// Keeps a raw page in KoLmafia's data folder, never in the repository.
boolean smmDESavePage(string file, string page) {
	if (smmDTestMode) { smmDETestSaved[file] = smmDERedact(page, ""); return true; }
	buffer b;
	b.append(smmDERedact(page, my_hash()));
	if (buffer_to_file(b, file)) return true;
	smmDESay("could not write data/" + file, "orange");
	return false;
}

string smmDEFile(string kind) { return "smm-eudora-" + kind + "-" + (smmDTestMode ? "test" : my_id().to_string()) + ".txt"; }

int smmDEDaysBetween(string first, string last) {
	if (!create_matcher("^[0-9]{8}$", first).find() || !create_matcher("^[0-9]{8}$", last).find()) return -1;
	return round((date_to_timestamp("yyyyMMdd", last) - date_to_timestamp("yyyyMMdd", first)) / 86400000.0);
}

// ---------------------------------------------------------------------------
// The options page

record SmmDEOptions {
	boolean [int] listed; // owned correspondents, by option number
	string [int] label;   // the page's own words for each
	int active;           // 0 = none
	string problem;       // "" when the page was understood
};

SmmDEOptions smmDEOptionsFrom(string page) {
	SmmDEOptions o;
	matcher sel = create_matcher("(?is)<select\\b[^>]*\\bname\\s*=\\s*[\"']?whichpenpal\\b[^>]*>(.*?)</select>", page);
	if (!sel.find()) { o.problem = page == "" ? "the options page did not load" : "the options page has no list called whichpenpal"; return o; }
	string body = sel.group(1);
	if (sel.find()) { o.problem = "the options page has more than one list called whichpenpal"; return o; }
	int selected = 0;
	matcher opt = create_matcher("(?is)<option\\b([^>]*)>([^<]*)", body);
	while (opt.find()) {
		string attributes = opt.group(1);
		matcher value = create_matcher("(?i)\\bvalue\\s*=\\s*[\"']?([0-9]{1,4})(?![0-9])", attributes);
		if (!value.find()) { o.problem = "an option without a number"; return o; }
		int id = value.group(1).to_int();
		if (id != 0 && !(kSmmDEKeys contains id)) { o.problem = "an unknown option, number " + id; return o; }
		if (o.label contains id) { o.problem = "option " + id + " is listed twice"; return o; }
		o.label[id] = replace_all(create_matcher("^\\s+|\\s+$", opt.group(2)), "");
		if (id != 0) o.listed[id] = true;
		if (create_matcher("(?i)\\bselected\\b", attributes).find()) { selected += 1; o.active = id; }
	}
	if (count(o.listed) == 0) o.problem = "the list is empty";
	else if (selected != 1) o.problem = selected + " options are marked as the current one";
	return o;
}

// The page, checked against KoLmafia's own reading of the setting.
SmmDEOptions smmDEOptionsNow() {
	string page = smmDEIo("options", "");
	SmmDEOptions o = smmDEOptionsFrom(page);
	if (o.problem != "") clear(o.listed); // never a partial list
	int mafia = smmDEIdFromMafia(smmDEIo("active", ""));
	if (o.problem == "" && mafia != o.active)
		o.problem = "the options page says " + smmDEName(o.active) + " and KoLmafia says " + smmDEName(mafia);
	if (o.problem != "") o.active = mafia; // KoLmafia's reading still names the day's delivery; nothing is switched on it
	string today = smmDEIo("today", "");
	if (o.problem != "" || smmDGet(kSmmDEOptionsKey) == "") {
		boolean saved = smmDESavePage("smm-eudora-options-" + today + ".txt", page);
		if (saved && o.problem == "") smmDSet(kSmmDEOptionsKey, today);
	}
	return o;
}

// The default of section 5. Xi first only while a printer recipe is missing and
// its 25 deliveries are not used up; 0 when nothing is listed.
int smmDEDefaultFrom(boolean [int] listed, int recipesMissing, int xiDeliveries) {
	if ((listed contains kSmmDEXi) && recipesMissing > 0 && xiDeliveries < kSmmDEXiDeliveries) return kSmmDEXi;
	int [int] order = {0: kSmmDENewYou, 1: 1, 2: kSmmDECandles, 3: 2, 4: 6, 5: kSmmDEXi};
	foreach i, id in order if (listed contains id) return id;
	return 0;
}

// The seven 5D printer recipes (items 7752 to 7758), as KoLmafia records them.
int smmDERecipesMissing() {
	int missing = 0;
	for id from 7752 to 7758 if (smmDGet("unknownRecipe" + id) != "false") missing += 1;
	return missing;
}

// ---------------------------------------------------------------------------
// What each correspondent delivers

item [int] smmDEPremiumCandles() {
	item [int] out = {0: $item[Smoldering Clover&trade; candle], 1: $item[Salsa Caliente&trade; candle], 2: $item[Scent of a Human&trade; candle],
		3: $item[Napalm In The Morning&trade; candle], 4: $item[The Beast Within&trade; candle]};
	return out;
}
item [int] smmDEBasicCandles() {
	item [int] out = {0: $item[rainbow glitter candle], 1: $item[votive of confidence], 2: $item[ear candle], 3: $item[natural magick candle], 4: $item[banana candle]};
	return out;
}

// The tradeable items of a delivery. The equipment candle is left out: it
// vanishes at rollover. Pen Pal's 22 items come from the shared catalogue.
item [int] smmDEItems(int id) {
	item [int] out;
	switch (id) {
		case 1: foreach i, it in iotmItems()[$item[My Own Pen Pal kit]] out[count(out)] = it; break;
		case 2: out[0] = $item[GameInformPowerDailyPro magazine]; break;
		case 3: out[0] = $item[transmission from planet Xi]; break;
		case 4:
			foreach it in $items[Daily Affirmation: Always be Collecting, Daily Affirmation: Think Win-Lose, Daily Affirmation: Be Superficially interested,
				Daily Affirmation: Adapt to Change Eventually, Daily Affirmation: Be a Mind Master, Daily Affirmation: Work For Hours a Week,
				Daily Affirmation: Keep Free Hate in your Heart] out[count(out)] = it;
			break;
		case 5:
			foreach i, it in smmDEPremiumCandles() out[count(out)] = it;
			foreach i, it in smmDEBasicCandles() out[count(out)] = it;
			break;
		case 6: out[0] = $item[Black and White Apron Meal Kit]; break;
	}
	return out;
}
int smmDEItemsPerDelivery(int id) { return id == kSmmDECandles ? 3 : 1; }

// Item counts, by item id. Key 0 holds the game day they were saved on.
int [int] smmDECounts(string today) {
	int [int] out;
	out[0] = today.to_int();
	foreach id in kSmmDEKeys foreach i, it in smmDEItems(id) out[it.to_int()] = smmDECountNow(it);
	return out;
}

record SmmDEGain {
	int by;       // the correspondent the new items fit; 0 when unknown
	string items; // "id:copies,id:copies"
	string how;
};

// The delivery, from the counts a run saved at its end and those of today.
// More copies than the days can have brought means something else added them
// (a purchase, a mall store withdrawal): then the delivery stays unknown.
SmmDEGain smmDEGainFrom(int [int] before, int [int] now, int active, int days) {
	SmmDEGain g;
	if (!(before contains 0)) { g.how = "no item counts from an earlier run"; return g; }
	if (days <= 0) { g.how = "the saved item counts are not from an earlier day"; return g; }
	string [int] fits;
	string seen = "";
	foreach id in kSmmDEKeys {
		int total = 0;
		string items = "";
		boolean known = true;
		foreach i, it in smmDEItems(id) {
			int n = it.to_int();
			if (!(before contains n)) { known = false; break; } // cut file, or an item added to the list since
			int gained = now[n] - before[n];
			if (gained <= 0) continue;
			total += gained;
			items += (items == "" ? "" : ",") + n + ":" + gained;
		}
		if (!known || total == 0) continue;
		seen += (seen == "" ? "" : ", ") + smmDEName(id) + " +" + total;
		if (total <= smmDEItemsPerDelivery(id) * days) fits[id] = items;
	}
	if (fits contains active) { g.by = active; g.items = fits[active]; g.how = "inventory change"; }
	else if (count(fits) == 1) foreach id, items in fits { g.by = id; g.items = items; g.how = "inventory change; not from the correspondent active now"; }
	else g.how = seen == "" ? "no delivered item seen in the inventory change" : "the inventory change does not fit one delivery a day (" + seen + ")";
	return g;
}

string smmDEItemsText(string items) {
	string out = "";
	matcher one = create_matcher("([0-9]+):([0-9]+)", items);
	while (one.find()) out += (out == "" ? "" : ", ") + one.group(2) + " " + one.group(1).to_int().to_item();
	return out;
}

// ---------------------------------------------------------------------------
// The record: one line a game day

record SmmDEDay {
	int active;   // the setting when the run read it
	int by;       // whose delivery it was, 0 = unknown
	string items; // see SmmDEGain
	string how;
	int days;     // game days it covers: 1 from a message, else those since the saved counts
	string vip;   // "points/next", "-" when not read
	string quest;
};

SmmDEDay [string] smmDELoadDays() {
	SmmDEDay [string] days;
	file_to_map(smmDEFile("days"), days);
	return days;
}

int smmDEDeliveriesFrom(SmmDEDay [string] days, int id) {
	int n = 0;
	foreach date, d in days if (d.by == id) n += max(1, d.days);
	return n;
}

// ---------------------------------------------------------------------------
// The messages and the quest

record SmmDEMail {
	string sender;
	int sent;     // unix time, seconds
	string text;  // HTML
};
record SmmDEMailbox {
	SmmDEMail [int] mails; // only those the game sent
	string problem;        // "" when the list was understood
};

// The messages the game itself sent (sender id -1), from api.php?what=kmail: a
// list of flat objects. Every quote inside a value is escaped, so nothing a
// player writes can end a value or start a row. A list that is cut off or built
// any other way is refused whole.
SmmDEMailbox smmDEMailboxFrom(string page) {
	SmmDEMailbox box;
	if (page == "") { box.problem = "the message list did not load"; return box; }
	string value = "(\"(?:[^\"\\\\]|\\\\.)*+\"|-?[0-9]+|null)";
	string pair = "\"[a-z]+\":" + value;
	string row = "\\{" + pair + "(?:," + pair + ")*+\\}";
	if (!create_matcher("^\\[(?:" + row + "(?:," + row + ")*+)?\\]\\s*$", page).find()) { box.problem = "the message list has an unknown structure"; return box; }
	string [int, string] rows;
	int n = -1;
	matcher part = create_matcher("\\{|\"([a-z]+)\":" + value, page);
	while (part.find()) {
		if (part.group(0) == "{") { n += 1; continue; }
		string text = part.group(2);
		if (text.starts_with("\"")) text = text.substring(1, length(text) - 1);
		rows[n, part.group(1)] = create_matcher("\\\\([\"/])", text).replace_all("$1");
	}
	foreach i in rows {
		foreach key in $strings[fromid, type, azunixtime, message, fromname] if (!(rows[i] contains key)) { box.problem = "a message without " + key; clear(box.mails); return box; }
		if (rows[i, "fromid"] != "-1" || rows[i, "type"] != "normal") continue;
		box.mails[count(box.mails)] = new SmmDEMail(rows[i, "fromname"], rows[i, "azunixtime"].to_int(), rows[i, "message"]);
	}
	return box;
}

// Whether a message was sent on this game day. A game day ends at rollover, 20:30
// in Arizona (UTC-7 all year), so it runs from midnight to midnight at UTC-3:30.
boolean smmDESentOn(int sent, string today) {
	if (!create_matcher("^[0-9]{8}$", today).find()) return false;
	int start = date_to_timestamp("yyyyMMddZ", today + "-0330") / 1000;
	return sent >= start && sent < start + 86400;
}

record SmmDEDelivery {
	int by;         // 0 = no message of today that can be read
	string items;   // see SmmDEGain
	string problem; // a message of today from a known sender that was not understood
};

// Today's delivery from its message: exactly one message of a known sender, with
// exactly one delivered item, whose number, name and correspondent agree.
// New-You Club VIP milestone messages can also include an Affirmation Cookie
// item table and non-item tables (such as a skill table) alongside the Daily
// Affirmation item table.
SmmDEDelivery smmDEDeliveryFrom(SmmDEMail [int] mails, string today) {
	SmmDEDelivery d;
	foreach i, mail in mails {
		if (!smmDESentOn(mail.sent, today)) continue;
		int source = 0;
		foreach id, sender in kSmmDESenders if (mail.sender == sender) source = id;
		if (source == 0) continue;
		if (d.by != 0) { d.by = 0; d.items = ""; d.problem = "more than one delivery message today"; return d; }
		matcher attached = create_matcher("(?s)<table class=\"item\"[^>]*? rel=\"id=([0-9]{1,6})&(?:[^\"]*&)?n=1(?:&[^\"]*)?\"[^>]*>(?:(?!</?table\\b).)*?You acquire an item: <b>([^<]+)</b>(?:(?!</?table\\b).)*?</table>", mail.text);
		string name = smmDEName(source);
		if (source != kSmmDENewYou) {
			if (count(split_string(mail.text, "<table")) != 2 || !attached.find()) { d.problem = "the message from " + name + " does not show one attached item"; return d; }
			item it = attached.group(1).to_int().to_item();
			boolean expected = false;
			foreach j, known in smmDEItems(source) if (known == it) expected = true;
			if (!expected || it.name != attached.group(2)) { d.problem = "the message from " + name + " shows an item it is not known to send"; return d; }
			d.by = source;
			d.items = it.to_int() + ":1";
			continue;
		}
		int itemTables = 0;
		matcher itemTag = create_matcher("(?i)<table\\b[^>]*\\bclass\\s*=\\s*[\"']?item(?=[\\s\"'>]|$)", mail.text);
		while (itemTag.find()) itemTables += 1;
		int parsedTables = 0;
		int found = 0;
		item delivered = $item[none];
		while (attached.find()) {
			parsedTables += 1;
			item it = attached.group(1).to_int().to_item();
			if (it == $item[none] || it.name != attached.group(2)) { d.problem = "the message from " + name + " shows an item it is not known to send"; return d; }
			if (it == $item[Affirmation Cookie]) continue;
			boolean expected = false;
			foreach j, known in smmDEItems(source) if (known == it) expected = true;
			if (!expected) { d.problem = "the message from " + name + " shows an item it is not known to send"; return d; }
			found += 1;
			delivered = it;
		}
		if (parsedTables != itemTables || found != 1) { d.problem = "the message from " + name + " does not show one attached item"; return d; }
		d.by = source;
		d.items = delivered.to_int() + ":1";
	}
	return d;
}

string smmDEPlainText(string page) {
	string text = create_matcher("<[^>]*>", page).replace_all(" ");
	text = create_matcher("\\\\?'|&#0*39;|&apos;|&rsquo;|\\\\u2019|\u2019", text).replace_all("'");
	text = create_matcher("&nbsp;|\\\\[rnt]|\\s", text).replace_all(" ");
	return create_matcher(" +", text).replace_all(" ");
}

record SmmDEVip {
	int points; // -1 when no sentence was recognised
	int next;
};

// The VIP total, verified from the 2026-12-27 New-You Club capture (matching
// the wiki's wording): "You currently have X VIP membership points. You'll
// reach the next VIP level at Y points!". Older messages stay in the list:
// points only ever rise, so the largest total is the latest. Any other wording
// gives no answer.
SmmDEVip smmDEVipFrom(string page) {
	SmmDEVip v;
	v.points = -1;
	matcher m = create_matcher("(?i)You currently have ([0-9][0-9,]{0,6}) VIP membership points? ?\\. You'll reach the next VIP level at ([0-9][0-9,]{0,6}) points?!", smmDEPlainText(page));
	while (m.find()) {
		int points = m.group(1).replace_string(",", "").to_string().to_int();
		int next = m.group(2).replace_string(",", "").to_string().to_int();
		if (next > points && points > v.points) { v.points = points; v.next = next; }
	}
	return v;
}

record SmmDEMessage {
	SmmDEDelivery delivery;
	SmmDEVip vip;
};

// Reads the message list (expected: whose message today's should be): today's delivery, and for New-You its total, only from
// messages the game sent. The raw list is kept while the first message of this
// correspondent is still wanted, and when something in it was not understood. It
// can hold other players' messages: it stays in KoLmafia's data folder.
SmmDEMessage smmDEReadMessage(int expected, string today) {
	SmmDEMessage m;
	m.vip.points = -1;
	string page = smmDEIo("kmail", "");
	SmmDEMailbox box = smmDEMailboxFrom(page);
	m.delivery = smmDEDeliveryFrom(box.mails, today);
	if (box.problem != "") m.delivery.problem = box.problem;
	int id = m.delivery.by > 0 ? m.delivery.by : expected;
	string text = "";
	foreach i, mail in box.mails text += mail.sender + " " + mail.text + " ";
	if (id == kSmmDENewYou) m.vip = smmDEVipFrom(text);
	if (id == 0) return m;

	string savedKey = "smm.daily.eudoraRaw." + id;
	string triesKey = "smm.daily.eudoraRawTries." + id;
	boolean understood = m.delivery.problem == "";
	if ((understood && smmDGet(savedKey) != "") || smmDGet(triesKey).to_int() >= kSmmDEMessageTries) return m;
	string file = "smm-eudora-message-" + kSmmDEKeys[id] + "-" + today + "-api.txt";
	if (!smmDESavePage(file, page)) return m;
	if (understood && text.to_lower_case().contains_text(kSmmDEMessageWords[id])) {
		smmDSet(savedKey, today);
		smmDESay("kept the first message list that names " + smmDEName(id) + ": data/" + file
			+ ((kSmmDESenders contains id) ? "" : " (#578: its item is read once the parser knows this message)"));
	} else {
		smmDSet(triesKey, smmDGet(triesKey).to_int() + 1);
		smmDESay((understood ? "no message names " + smmDEName(id) : m.delivery.problem) + "; kept the message list as data/" + file, "orange");
	}
	return m;
}

record SmmDEQuest {
	boolean read;
	boolean open;
	string text;
};

// The day's New-You quest from KoLmafia's preferences, after loading the quest
// log (KoLmafia empties them when the log has no such quest).
SmmDEQuest smmDEQuestNow() {
	SmmDEQuest q;
	if (smmDEIo("quests", "") != "true") { q.text = "the quest log could not be read"; return q; }
	q.read = true;
	string cast = smmDGet("_newYouQuestSkill");
	string foe = smmDGet("_newYouQuestMonster");
	int done = smmDGet("_newYouQuestSharpensDone").to_int();
	int wanted = smmDGet("_newYouQuestSharpensToDo").to_int();
	if (cast == "" || foe == "") { q.text = "no quest"; return q; }
	q.open = smmDGet("_newYouQuestCompleted") != "true" && done < wanted;
	q.text = cast + " against " + foe + ", " + done + " of " + wanted;
	return q;
}

// ---------------------------------------------------------------------------
// The one-delivery override (act only)

record SmmDEOverride {
	int target;   // 0 = use the default
	boolean clear;
	string state; // the new state, "" when cleared or unset
	string say;
};

// Set in advance, applied today, and cleared at the next day's run: the delivery
// of the rollover in between was its one delivery. An override that was not
// applied the day it was first seen is dropped, never applied a day late.
SmmDEOverride smmDEOverrideFrom(string setting, string state, string today, boolean [int] listed, int active) {
	SmmDEOverride o;
	if (setting == "") return o;
	int id = smmDEIdFrom(setting);
	o.clear = true; // unless today still has work for it
	if (id == 0) { o.say = "override '" + setting + "' names no correspondent; cleared"; return o; }
	string [int] part = split_string(state, "\\|");
	boolean known = count(part) == 3 && part[0] == id.to_string();
	if (known && part[1] != today) {
		if (part[2] != "applied") o.say = "the override " + smmDEName(id) + " of " + part[1] + " was missed (that run never made the switch); cleared, not applied late";
		else if (active == id) o.say = "the override " + smmDEName(id) + " of " + part[1] + " held over rollover and had its delivery; cleared";
		else o.say = "the override " + smmDEName(id) + " of " + part[1] + " was changed by hand before today (" + smmDEName(active) + " is active); cleared";
		return o;
	}
	if (!(listed contains id)) { o.say = "override " + smmDEName(id) + " is not on the options page; cleared"; return o; }
	o.clear = false;
	o.target = id;
	o.state = known ? state : id + "|" + today + "|pending";
	return o;
}

// ---------------------------------------------------------------------------
// Deciding and switching

void smmDEMarkApplied(int id, string today) {
	smmDSet(kSmmDELateKey, "");
	if (smmDGet("smm.daily.eudoraOverride") != "") smmDSet(kSmmDEOverrideStateKey, id + "|" + today + "|applied");
}

// late: the second chance after the completion phase, where an open New-You
// quest no longer waits.
void smmDEStep(SmmDEOptions o, SmmDEQuest quest, int defaultId, boolean late) {
	string mode = smmDEMode();
	string today = smmDEIo("today", "");
	if (o.problem != "") {
		string text = "the options page was not understood (" + o.problem + "); nothing is switched. The page is kept in data/smm-eudora-options-" + today + ".txt";
		if (mode != "act") { smmDESay(text, "orange"); return; }
		// seen today: an override that stays unapplied must read as missed tomorrow, not as new
		int waiting = smmDEIdFrom(smmDGet("smm.daily.eudoraOverride"));
		if (waiting > 0 && !smmDGet(kSmmDEOverrideStateKey).starts_with(waiting + "|")) smmDSet(kSmmDEOverrideStateKey, waiting + "|" + today + "|pending");
		if (late) { smmDSet(kSmmDELateKey, ""); smmDEAlert(text); return; }
		smmDSet(kSmmDELateKey, smmDEpoch());
		smmDESay(text + "; eudora.late reads it again", "orange");
		return;
	}
	int target = defaultId;
	string why = "the slot plan's default";
	string setting = smmDGet("smm.daily.eudoraOverride");
	if (mode != "act") {
		if (setting != "") smmDESay("smm.daily.eudoraOverride = " + setting + " waits: only act applies or clears it", "orange");
	} else {
		SmmDEOverride over = smmDEOverrideFrom(setting, smmDGet(kSmmDEOverrideStateKey), today, o.listed, o.active);
		if (over.say != "") smmDESay(over.say, "orange");
		if (over.clear) smmDSet("smm.daily.eudoraOverride", "");
		smmDSet(kSmmDEOverrideStateKey, over.state);
		if (over.target > 0) { target = over.target; why = "the override for one delivery"; }
	}
	if (target == 0) return;
	if (target == o.active) {
		if (mode == "act") smmDEMarkApplied(target, today);
		smmDESay(smmDEName(target) + " stays active (" + why + ")");
		return;
	}
	string change = smmDEName(o.active) + " -> " + smmDEName(target) + " (" + why + ")";
	boolean waits = !late && o.active == kSmmDENewYou && (quest.open || !quest.read);
	if (mode != "act") {
		smmDESay("report: would switch " + change + (waits ? ", after the completion phase, because a New-You quest is open" : "")
			+ ". If the Options page agrees with the list above: set smm.daily.eudora = act", "orange");
		return;
	}
	if (waits) {
		smmDSet(kSmmDELateKey, smmDEpoch());
		smmDESay("will switch " + change + " after the completion phase: today's New-You quest comes first (" + quest.text + ")");
		return;
	}
	smmDRequireActiveDay();
	boolean ok = smmDEIo("switch", kSmmDEKeys[target]) == "true" && smmDEIdFromMafia(smmDEIo("active", "")) == target;
	if (ok) {
		smmDSet(kSmmDESetKey, target + "|" + today);
		smmDEMarkApplied(target, today);
		smmDESay("switched " + change + "; the next delivery comes from it", "green");
	} else if (late) {
		smmDSet(kSmmDELateKey, "");
		smmDEAlert("the game did not confirm the switch " + change);
	} else {
		smmDSet(kSmmDELateKey, smmDEpoch());
		smmDESay("the game did not confirm the switch " + change + "; eudora.late tries once more", "orange");
	}
}

// ---------------------------------------------------------------------------
// The monthly price check (section 5): printed, never acted on

float smmDEMean(item [int] items, float [int] price) {
	if (count(items) == 0) return -1;
	float total = 0;
	foreach i, it in items {
		if (!(price contains it.to_int()) || price[it.to_int()] <= 0) return -1;
		total += price[it.to_int()];
	}
	return total / count(items);
}

// Meat a day at the given averages, every outcome equally likely; -1 when an item has no price.
float smmDEExpected(int id, float [int] price) {
	if (id != kSmmDECandles) return smmDEMean(smmDEItems(id), price);
	float premium = smmDEMean(smmDEPremiumCandles(), price);
	float basic = smmDEMean(smmDEBasicCandles(), price);
	return premium < 0 || basic < 0 ? -1.0 : premium + 2 * basic;
}

string [int] smmDEMonthLines(boolean [int] listed, float [int] price, SmmDEDay [string] days, string today, int current) {
	string [int] out;
	float [int] worth;
	foreach id in listed {
		worth[id] = smmDEExpected(id, price);
		int covered = 0;
		float got = 0;
		boolean priced = true;
		foreach date, d in days {
			int age = smmDEDaysBetween(date, today);
			if (d.by != id || age < 0 || age >= 30) continue;
			covered += max(1, d.days);
			matcher one = create_matcher("([0-9]+):([0-9]+)", d.items);
			while (one.find()) {
				int n = one.group(1).to_int();
				if (!(price contains n) || price[n] <= 0) priced = false;
				else got += price[n] * one.group(2).to_int();
			}
		}
		out[count(out)] = smmDEName(id) + ": " + (worth[id] < 0 ? "not every item has a price" : round(worth[id]) + " Meat a day at today's averages")
			+ "; last 30 days: " + (covered == 0 ? "no recorded delivery" : priced ? round(got / covered) + " a day over " + covered + " day(s)" : covered + " day(s), not all priced");
	}
	int best = 0;
	foreach id, value in worth if (id != current && value > 0 && (best == 0 || value > worth[best])) best = id;
	if (!(worth contains current) || worth[current] <= 0 || best == 0) out[count(out)] = "no comparison possible this month";
	else if (worth[best] >= worth[current] * 1.2)
		out[count(out)] = smmDEName(best) + " is worth " + round(100 * worth[best] / worth[current] - 100) + "% more than " + smmDEName(current) + ": over the plan's 20% line. Sacha decides; nothing is switched on prices";
	else out[count(out)] = "no other owned correspondent is worth 20% more than " + smmDEName(current) + ": stay";
	return out;
}

void smmDEMonth(SmmDEOptions o, SmmDEDay [string] days, string today, int current) {
	string month = today.substring(0, 6);
	if (o.problem != "" || current == 0 || smmDGet(kSmmDEMonthKey) == month) return;
	float [int] price;
	boolean answered = true;
	foreach id in o.listed foreach i, it in smmDEItems(id) {
		float average = smmDEPrice(it);
		if (average < 0) answered = false;
		else price[it.to_int()] = average;
	}
	smmDESay("monthly price check" + (answered ? "" : " (Pricegun did not answer for every item; it runs again tomorrow)"));
	foreach i, line in smmDEMonthLines(o.listed, price, days, today, current) smmDESay(line, "black");
	if (answered) smmDSet(kSmmDEMonthKey, month);
}

// ---------------------------------------------------------------------------
// The tasks

string smmDEReady() { return smmDEMode() == "off" ? "smm.daily.eudora is off" : ""; }

int smmDEDefaultNow(SmmDEOptions o, SmmDEDay [string] days) {
	return smmDEDefaultFrom(o.listed, smmDERecipesMissing(), smmDEDeliveriesFrom(days, kSmmDEXi));
}

// Phase 1: read, record, confirm the last switch, then decide.
void smmDERun() {
	string today = smmDEIo("today", "");
	SmmDEOptions o = smmDEOptionsNow();
	SmmDEDay [string] days = smmDELoadDays();

	string listed = "";
	foreach id in o.listed listed += (listed == "" ? "" : ", ") + id + " " + smmDEName(id) + " ('" + o.label[id] + "')";
	smmDESay("active: " + smmDEName(o.active) + "; on the options page: " + (listed == "" ? "not read" : listed));

	SmmDEQuest quest;
	if (o.active == kSmmDENewYou) quest = smmDEQuestNow();

	// the day's delivery, once a day: later runs would compare with today's own counts
	if (days contains today) smmDSet(kSmmDESeenKey, smmDEpoch()); // also after an ascension on the same day
	else {
		int [int] before;
		file_to_map(smmDEFile("counts"), before);
		SmmDEDay d;
		d.active = o.active;
		d.days = (before contains 0) ? max(0, smmDEDaysBetween(before[0].to_string(), today)) : 0;
		SmmDEGain g = smmDEGainFrom(before, smmDECounts(today), o.active, d.days);
		SmmDEMessage message = smmDEReadMessage(g.by > 0 ? g.by : o.active, today); // the setting may have changed since the delivery
		SmmDEVip v = message.vip;
		if (message.delivery.by > 0) { // proof, and of today alone
			g.by = message.delivery.by;
			g.items = message.delivery.items;
			g.how = "message";
			d.days = 1;
		} else if (message.delivery.problem != "") g.how += "; " + message.delivery.problem;
		d.by = g.by;
		d.items = g.items == "" ? "-" : g.items;
		d.how = g.how;
		d.vip = v.points < 0 ? "-" : v.points + "/" + v.next;
		if (v.points > smmDGet(kSmmDEPointsKey).to_int() || (v.points >= 0 && smmDGet(kSmmDEPointsKey) == "")) smmDSet(kSmmDEPointsKey, v.points);
		d.quest = o.active == kSmmDENewYou ? quest.text : "-";
		days[today] = d;
		if (map_to_file(days, smmDEFile("days"))) smmDSet(kSmmDESeenKey, smmDEpoch());
		else smmDESay("could not write data/" + smmDEFile("days"), "orange");
		smmDESay("delivery: " + (d.by == 0 ? "unknown" : smmDEItemsText(d.items) + " from " + smmDEName(d.by)) + " (" + d.how + (d.days > 1 ? ", over " + d.days + " days" : "") + ")");
		if (o.active == kSmmDENewYou) smmDESay("New-You quest: " + d.quest + "; VIP points: "
			+ (v.points < 0 ? "no sentence with the total was recognised" : v.points + ", next level at " + v.next));
	}

	string [int] last = split_string(smmDGet(kSmmDESetKey), "\\|");
	if (count(last) == 2 && last[1] != today) {
		if (last[0] == o.active.to_string()) smmDESay("confirmed: " + smmDEName(o.active) + ", set on " + last[1] + ", is still active", "green");
		else smmDESay(smmDEName(last[0].to_int()) + " was set on " + last[1] + ", but " + smmDEName(o.active) + " is active: changed outside smmdaily", "orange");
		smmDSet(kSmmDESetKey, "");
	}

	int defaultId = smmDEDefaultNow(o, days);
	if (o.listed contains kSmmDEXi) smmDESay("the Xi Receiver Unit is owned: its printer and recipe steps are by hand (docs/slot-plans/correspondence.md, section 5)", "orange");
	smmDEStep(o, quest, defaultId, false);
	smmDEMonth(o, days, today, defaultId);
}

string smmDELateReady() {
	if (smmDEMode() != "act") return "smm.daily.eudora is not act";
	return smmDGet(kSmmDELateKey) == smmDEpoch() ? "" : "no correspondent switch waits";
}

// After the completion phase: a switch away from New-You that waited for the
// day's quest, or one the first task could not make.
void smmDELate() {
	SmmDEQuest none;
	SmmDEOptions o = smmDEOptionsNow();
	smmDEStep(o, none, smmDEDefaultNow(o, smmDELoadDays()), true);
}

// At the end of every real run: the counts tomorrow's delivery is measured
// from. Only once today's delivery is on record, or it would be lost.
void smmDESaveCounts() {
	if (smmDEMode() == "off" || smmDGet(kSmmDESeenKey) != smmDEpoch()) return;
	if (!map_to_file(smmDECounts(smmDEIo("today", "")), smmDEFile("counts")))
		print("smmDaily: could not write data/" + smmDEFile("counts") + "; tomorrow's correspondence item will be unknown", "orange");
}
