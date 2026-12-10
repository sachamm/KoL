// Pricegun (pricegun.loathers.net) answers, shared by the diet, the spender
// and the free-crafting valuer. Pricegun is a volunteer site (Sacha's rule,
// 2026-11-30: few requests, throttled, cached), so each item is asked about
// at most once a KoL day across every script:
// - answers, and items Pricegun could not answer, are kept in memory and in
//   one file (smm-pricegun.txt) that holds only the current game day;
// - live requests are spaced at least a second apart across the scripts of a
//   KoLmafia session, and KoLmafia does not retry them (smmExternalVisit);
// - no more than kSmmPGDailyRequests live requests a day (_smm.pricegun.requests,
//   shared by the scripts of a session; another KoLmafia process keeps its own);
// - an empty or non-JSON reply is a failure: it is remembered in memory only,
//   never saved, and after three in a row the runtime stops asking.
import <smmResourcePlanner.ash> // smmGameDate()
import <smmExternal.ash> // smmExternalVisit

string [int] smmPGResponses;   // item id -> answer; "" when Pricegun had none
int smmPGUnsaved;              // answers not yet written to the file
boolean smmPGFileLoaded;
int smmPGRequests;             // live requests sent by this runtime, all days (tests read it)
int smmPGRequestsToday;        // live requests sent by this runtime this KoL day
int smmPGFailuresInARow;
string kSmmPGLastKey = "_smm.pricegun.last"; // now_to_int() of the last live request
string kSmmPGRequestsKey = "_smm.pricegun.requests"; // live requests today, this session's scripts
int kSmmPGDailyRequests = 200;
string smmPGLoadedDay;         // the KoL day smmPGResponses belongs to
boolean [int] smmPGFailed;     // items whose request failed this run (not saved)

// Test seam: in fixture mode answers come from smmPGFixture and no request
// leaves the computer.
boolean smmPGFixtureMode;
string [item] smmPGFixture;
string smmPGFileOverride;
string smmPGDateOverride;
string [string] smmPGTestProps; // fixture mode: preferences, since logged out none are stored

string smmPGProp(string key) { return smmPGFixtureMode ? smmPGTestProps[key] : get_property(key); }
void smmPGSetProp(string key, string value) {
	if (smmPGFixtureMode) smmPGTestProps[key] = value;
	else set_property(key, value);
}

string smmPGFile() { return smmPGFileOverride != "" ? smmPGFileOverride : "smm-pricegun.txt"; }
string smmPGDay() { return smmPGDateOverride != "" ? smmPGDateOverride : smmGameDate(); }

// Only answers that name the item count; anything else is "no answer".
boolean smmPGUsable(int id, string response) {
	matcher identity = create_matcher("\"itemId\"\\s*:\\s*([0-9]+)", response);
	return identity.find() && identity.group(1).to_int() == id;
}

// Key 0 holds "<day>:<entries>". KoLmafia writes a data file in place (no
// temporary file), so a read can catch another process's write half done:
// the entry count proves the file is whole.
string smmPGHeader(string day, int entries) { return day + ":" + entries; }

// Today's saved answers, checked again on the way in. A file from another
// day, or one whose entry count does not match its header, gives nothing.
string [int] smmPGReadFile() {
	string [int] saved; string [int] today;
	if (!file_to_map(smmPGFile(), saved) || saved[0] != smmPGHeader(smmPGDay(), count(saved) - 1)) return today;
	foreach id, response in saved
		if (id > 0 && (response == "" || smmPGUsable(id, response))) today[id] = response;
	return today;
}

void smmPGLoad() {
	string day = smmPGDay();
	if (smmPGFileLoaded && smmPGLoadedDay == day) return;
	if (smmPGLoadedDay != day) { // a new KoL day: yesterday's answers are stale
		clear(smmPGResponses); clear(smmPGFailed);
		smmPGUnsaved = 0; smmPGFailuresInARow = 0; smmPGRequestsToday = 0;
	}
	smmPGFileLoaded = true;
	smmPGLoadedDay = day;
	foreach id, response in smmPGReadFile()
		if (!(smmPGResponses contains id)) smmPGResponses[id] = response;
}

// Merges with what other runtimes saved since this one read the file, so no
// answer is lost. A file from an earlier day is replaced, not kept.
void smmPricegunFlush() {
	if (smmPGUnsaved == 0 || smmPGLoadedDay != smmPGDay()) return;
	string [int] merged = smmPGReadFile();
	// Another runtime's real answer wins over this one's empty one.
	foreach id, response in smmPGResponses
		if (response != "" || !(merged contains id)) merged[id] = response;
	remove merged[0];
	merged[0] = smmPGHeader(smmPGDay(), count(merged));
	if (map_to_file(merged, smmPGFile())) smmPGUnsaved = 0;
	else print("Pricegun: could not save today's answers; other scripts will ask again.", "orange");
}

// One live request, spaced and never retried by KoLmafia (smmExternalVisit).
string smmPGFetch(item it) {
	smmPGRequests += 1; smmPGRequestsToday += 1;
	smmPGSetProp(kSmmPGRequestsKey, (smmPGProp(kSmmPGRequestsKey).to_int() + 1).to_string());
	if (smmPGFixtureMode) return smmPGFixture[it];
	return smmExternalVisit("https://pricegun.loathers.net/api/" + it.to_int(), kSmmPGLastKey);
}

// Whether Pricegun answered for the item today (an answer may still hold no
// sales). False after a failure, the daily ceiling or the site being down.
boolean smmPricegunAnswered(item it) {
	return smmPGResponses contains it.to_int();
}

// No more live requests this run: the site failed three times in a row or
// today's share of requests is spent.
boolean smmPricegunDown() {
	return smmPGFailuresInARow >= 3
		|| max(smmPGProp(kSmmPGRequestsKey).to_int(), smmPGRequestsToday) >= kSmmPGDailyRequests;
}

// A reply that is JSON at all: Pricegun answered, even if it knows nothing
// about the item. Anything else (empty, an HTML error page) is a failure.
boolean smmPGAnswered(string response) {
	return create_matcher("^\\s*(\\{|\\[|null\\s*$)", response).find();
}

// Pricegun's JSON answer for the item, or "" when it has none.
string smmPricegunResponse(item it) {
	if (it == $item[none] || !it.tradeable) return "";
	int id = it.to_int();
	smmPGLoad();
	if (smmPGResponses contains id) return smmPGResponses[id];
	if (smmPGFailed contains id) return "";
	// Another runtime (a diet or garbo call inside this run) may have saved it
	// since this one read the file: look again before asking the site.
	// The whole re-read joins memory, so later misses it answers need no read.
	foreach savedId, savedResponse in smmPGReadFile()
		if (!(smmPGResponses contains savedId)) smmPGResponses[savedId] = savedResponse;
	if (smmPGResponses contains id) return smmPGResponses[id];
	if (smmPricegunDown()) return ""; // tomorrow may answer
	// The cache file is tab-separated, one entry a line: JSON needs neither.
	string response = replace_all(create_matcher("[\\t\\r\\n]+", smmPGFetch(it)), " ");
	if (!smmPGAnswered(response)) { // site trouble: not an answer about the item
		smmPGFailuresInARow += 1;
		smmPGFailed[id] = true;
		return "";
	}
	smmPGFailuresInARow = 0;
	smmPGResponses[id] = smmPGUsable(id, response) ? response : "";
	smmPGUnsaved += 1;
	if (smmPGUnsaved >= 10) smmPricegunFlush();
	return smmPGResponses[id];
}

// The average sale price in an answer: Pricegun's time-weighted value of
// completed sales. It counts only with at least one sale and one history entry
// for this item; anything missing or malformed is unknown (0).
float smmPricegunParseAverage(string text, int id) {
	if (!smmPGUsable(id, text)) return 0;
	if (!create_matcher("\"sales\"\\s*:\\s*\\[\\s*\\{", text).find()) return 0;
	if (!create_matcher("\"history\"\\s*:\\s*\\[\\s*\\{", text).find()) return 0;
	matcher dec = create_matcher("\"value\"\\s*:\\s*\\{\\s*\"__decimal__\"\\s*:\\s*\"(-?[0-9]+(?:\\.[0-9]+)?)\"", text);
	if (dec.find()) return max(0.0, dec.group(1).to_float());
	matcher num = create_matcher("\"value\"\\s*:\\s*(-?[0-9]+(?:\\.[0-9]+)?)\\s*[,}]", text);
	if (num.find()) return max(0.0, num.group(1).to_float());
	return 0;
}

// Copies sold over the answer's history. 0 when there is none.
int smmPricegunParseVolume(string text) {
	int units = 0;
	matcher history = create_matcher("(?s)\"history\"\\s*:\\s*\\[(.*?)\\]", text);
	if (!find(history)) return 0;
	matcher volumes = create_matcher("\"volume\"\\s*:\\s*([0-9]+)", group(history, 1));
	while (find(volumes)) units += to_int(group(volumes, 1));
	return units;
}
