// smmDaily during Crimbo 2026: the daily Tammy visit, the chrysalis guard and
// the tiny-plastic hold (council plan v5 3.4, issue #525). See
// docs/daily-script.md, "Crimbo 2026".
//
// What a visit is, from the evidence on 2026-12-23:
// - Tammy is place.php?whichplace=crimbo26&action=crimbo26_tammy. This
//   account visited her on Dec 16 (the labyrinth would not open until it had)
//   and on Dec 17; neither session log has an item, Meat, effect or turn line
//   after the request. The KoL wiki's Tammy (2026) page has only dialogue: a
//   first-visit recap, then one of four idle lines. So a visit is free and
//   cannot fight: rule 5.4's report-only night does not apply, and the task is
//   on in the plan profile.
// - Abuela's chrysalis is a different action (crimbo26_chrysalis1) and takes
//   every shard of Helletite held when visited. Decision D6 (digging) is
//   deferred, so nothing here or anywhere else requests it: the one request
//   this file sends must be the Tammy URL, and smmDCTRequestAllowed refuses
//   anything with "chrysalis" in it.
// - The story ends on Dec 25-26 and nobody knows yet what Tammy does then. The
//   visit counts the shards held before and after and reads the page; a lost
//   shard, chrysalis text, a fight or a choice stops every later visit
//   (smm.crimbo.tammyStop) with an alert, until Sacha clears it.
//
// Everything that touches the game goes through smmDCTIo(), which the tests
// replace with a stand-in, so the visit is tested offline.

import <smmDailyCrimbo.ash>

boolean smmDCTSettings =
	smmDDeclare("crimboTammy", "true", "Crimbo 2026 (plan v5 3.4): visit Tammy on Crimbo Island once a day (free, no turns, no fight); never visits Abuela's chrysalis. false stops crimbo.tammy");

string kSmmDCTUrl = "place.php?whichplace=crimbo26&action=crimbo26_tammy";
string kSmmDCTVisitKey = "_smm.daily.crimboTammy";   // epoch|outcome|what she said (cleared at rollover)
string kSmmDCTStopKey = "smm.crimbo.tammyStop";      // game date|why: set by a visit that went wrong, kept until cleared by hand
int kSmmDCTSaidChars = 240;

// ---------------------------------------------------------------------------
// The chrysalis guard

// True for any request that could reach Abuela's chrysalis (D6 is deferred).
boolean smmDCTChrysalisRequest(string url) {
	return url.to_lower_case().contains_text("chrysalis");
}

// True for any request that could reach Abuela Crimbo (#703: fought by hand).
boolean smmDCTAbuelaRequest(string url) {
	return url.to_lower_case().contains_text("abuela");
}

// The only request crimbo.tammy sends, spelt out here so an edit to
// kSmmDCTUrl cannot widen it.
boolean smmDCTRequestAllowed(string url) {
	return url == "place.php?whichplace=crimbo26&action=crimbo26_tammy" && !smmDCTChrysalisRequest(url) && !smmDCTAbuelaRequest(url);
}

// ---------------------------------------------------------------------------
// Reading the page

// The page as plain text: tags and entities dropped, whitespace collapsed.
string smmDCTPlainText(string page) {
	string text = create_matcher("<[^>]*>", page).replace_all(" ");
	text = create_matcher("&[A-Za-z]+;|&#[0-9]+;", text).replace_all(" ");
	text = create_matcher("\\s+", text).replace_all(" ");
	return create_matcher("^ | $", text).replace_all("");
}

// What Tammy said: the plain text from her first mention, up to n characters,
// with no | (the record's separator).
string smmDCTSaidFrom(string page, int n) {
	string text = smmDCTPlainText(page);
	int at = text.index_of("Tammy");
	if (at < 0) return "";
	text = text.substring(at);
	if (length(text) > n) text = text.substring(0, n);
	return text.replace_string("|", "/").to_string();
}

// The text the chrysalis shows when it takes shards (KoL wiki, Abuela's
// Gleaming Crystalline Chrysalis (2026)): "The chrysalis calls out to your
// shards of Helletite (all X of them) and they merge with it".
boolean smmDCTChrysalisTextFrom(string page) {
	string text = smmDCTPlainText(page).to_lower_case();
	return text.contains_text("calls out to your shards") || text.contains_text("they merge with it");
}

record SmmDCTVisit {
	string outcome; // visited, no Tammy, no page, or stopped
	string said;
	string stop;    // why later visits stop; "" when they go on
};

// The judgement of one visit, from what the game showed.
SmmDCTVisit smmDCTJudgeFrom(string page, int shardsBefore, int shardsAfter, boolean inFight, boolean inChoice) {
	SmmDCTVisit v;
	v.said = smmDCTSaidFrom(page, kSmmDCTSaidChars);
	if (shardsAfter < shardsBefore) v.stop = "the visit took " + (shardsBefore - shardsAfter) + " shard(s) of Helletite (" + shardsBefore + " -> " + shardsAfter + ")";
	else if (smmDCTChrysalisTextFrom(page)) v.stop = "the page reads like Abuela's chrysalis";
	else if (inFight) v.stop = "a fight opened";
	else if (inChoice) v.stop = "a choice opened";
	if (v.stop != "") v.outcome = "stopped";
	else if (page == "") v.outcome = "no page";
	else if (v.said == "") v.outcome = "no Tammy"; // in the page's text, not only in a tag
	else v.outcome = "visited";
	return v;
}

// ---------------------------------------------------------------------------
// The game, or a test's stand-in for it

// Tests only: the name of a function (string op -> string) that stands in for
// the game. A live run never uses it.
string smmDCTTestIo;
string [int] smmDCTTestNotes;

string smmDCTIo(string op) {
	if (smmDTestMode) {
		if (smmDCTTestIo == "") abort("smmDCTIo: a test called '" + op + "' with no stand-in");
		return call string smmDCTTestIo(op);
	}
	item shard = smmDCItem("shard of Helletite");
	switch (op) {
		case "today": return smmGameDate();
		case "shards": return (shard == $item[none] ? 0 : item_amount(shard)).to_string();
		case "visit": return visit_url(kSmmDCTUrl);
		case "fight": return (current_round() > 0).to_string();
		case "choice": return handling_choice().to_string();
		case "leave": return smmDLeaveKnownChoice("crimbo.tammy").to_string();
	}
	abort("smmDCTIo: unknown operation " + op);
	return "";
}

void smmDCTNote(string text) {
	if (smmDTestMode) { smmDCTTestNotes[count(smmDCTTestNotes)] = text; return; }
	smmDLog("crimbo.tammy", "NOTE", text);
}

// ---------------------------------------------------------------------------
// The task

// Tests only: override A Demonic Store accessibility when smmDTestMode is true.
// -1 = live is_accessible() check; 0 = false; 1 = true.
int smmDCTTestStoreAccessible = -1;

boolean smmDCTStoreAccessibleNow() {
	if (smmDTestMode && smmDCTTestStoreAccessible >= 0) return smmDCTTestStoreAccessible > 0;
	coinmaster store = "A Demonic Store".to_coinmaster();
	return store != $coinmaster[none] && is_accessible(store);
}

string smmDCTReadyFrom(boolean switchOn, boolean known, string storeClosed, boolean eventEnded, boolean storeAccessible, string stop) {
	if (!switchOn) return "smm.daily.crimboTammy is false";
	if (!known) return "this KoLmafia does not know the Crimbo 2026 items (update it)";
	if (storeClosed != "") return "Crimbo 2026 is over (smm.crimbo.storeClosed " + storeClosed + ")";
	if (eventEnded) return "Crimbo 2026 is over (smm.daily.crimboEventEnd)";
	if (!storeAccessible) return "Crimbo Island / A Demonic Store is not accessible";
	if (stop != "") return "a visit went wrong (" + stop + "); clear smm.crimbo.tammyStop by hand once it is understood";
	return "";
}
string smmDCTReady() {
	return smmDCTReadyFrom(smmDSettingBool("crimboTammy"), smmDCItem("shard of Helletite") != $item[none],
		smmDGet(kSmmDCStoreClosedKey), smmDCEventEnded(), smmDCTStoreAccessibleNow(), smmDGet(kSmmDCTStopKey));
}

boolean smmDCTDone() {
	return smmDGet(kSmmDCTVisitKey).index_of(smmDEpoch() + "|") == 0;
}

// One visit to Tammy. Returns the judgement; records it for the day, and a
// stop when the visit went wrong.
SmmDCTVisit smmDCTVisitNow() {
	SmmDCTVisit v;
	if (!smmDCTRequestAllowed(kSmmDCTUrl)) { // a guard against an edit to the URL, not a game state
		v.outcome = "stopped";
		v.stop = "the Tammy request is not the Tammy URL: " + kSmmDCTUrl;
	} else {
		int before = smmDCTIo("shards").to_int();
		string page = smmDCTIo("visit");
		boolean inFight = smmDCTIo("fight") == "true";
		boolean inChoice = !inFight && smmDCTIo("choice") == "true";
		int after = smmDCTIo("shards").to_int();
		v = smmDCTJudgeFrom(page, before, after, inFight, inChoice);
		if (inChoice && smmDCTIo("leave") != "true") v.stop += "; it could not be left by a safe exit";
	}
	smmDSet(kSmmDCTVisitKey, smmDEpoch() + "|" + v.outcome + "|" + v.said);
	if (v.stop != "") {
		smmDSet(kSmmDCTStopKey, smmDCTIo("today") + "|" + v.stop);
		print("SMM_DAILY_ALERT crimbo.tammy: " + v.stop + "; no later visit until smm.crimbo.tammyStop is cleared", "red");
		smmDCTNote("ALERT: " + v.stop + "; no later visit until smm.crimbo.tammyStop is cleared");
		smmDTaskProblem = "crimbo.tammy: " + v.stop;
	} else {
		smmDCTNote("Tammy: " + v.outcome + (v.said != "" ? "; she says: " + v.said : ""));
	}
	return v;
}
void smmDCTRun() { smmDCTVisitNow(); }

// smmdaily decisions: the stored state, read only (no request).
string [int] smmDCTDecisionLines() {
	string [int] lines;
	lines[0] = "crimbo.tammy ready: " + (smmDCTReady() == "" ? "yes" : smmDCTReady()) + "; visited today " + (smmDCTDone() ? "yes" : "no");
	string [int] f = split_string(smmDGet(kSmmDCTVisitKey), "\\|");
	lines[1] = "last visit: " + (count(f) >= 2 && f[0] != "" ? f[1] + " (" + f[0] + ")" + (count(f) >= 3 && f[2] != "" ? "; she said: " + f[2] : "") : "none recorded");
	lines[2] = "stopped: " + (smmDGet(kSmmDCTStopKey) == "" ? "no" : smmDGet(kSmmDCTStopKey)) + "; Abuela's chrysalis is never visited (D6 deferred)";
	return lines;
}
