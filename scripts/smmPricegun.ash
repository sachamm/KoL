// Pricegun (pricegun.loathers.net) answers, shared by the diet, the spender
// and the free-crafting valuer. Pricegun is a volunteer site (Sacha's rule,
// 2026-11-30: few requests, throttled, cached), so each item is asked about
// at most once a KoL day across every script and runtime:
// - answers, and items Pricegun could not answer, are kept in memory and in
//   one file (smm-pricegun.txt) that holds only the current game day;
// - live requests are spaced at least a second apart, across runtimes too;
// - after three failures in a row the runtime stops asking (the site is down).
import <smmResourcePlanner.ash> // smmGameDate()

string [int] smmPGResponses;   // item id -> answer; "" when Pricegun had none
int smmPGUnsaved;              // answers not yet written to the file
boolean smmPGFileLoaded;
int smmPGRequests;             // live requests sent by this runtime
int smmPGFailuresInARow;
string kSmmPGLastKey = "_smm.pricegun.last"; // now_to_int() of the last live request

// Test seam: in fixture mode answers come from smmPGFixture and no request
// leaves the computer.
boolean smmPGFixtureMode;
string [item] smmPGFixture;
string smmPGFileOverride;
string smmPGDateOverride;

string smmPGFile() { return smmPGFileOverride != "" ? smmPGFileOverride : "smm-pricegun.txt"; }
string smmPGDay() { return smmPGDateOverride != "" ? smmPGDateOverride : smmGameDate(); }

// Only answers that name the item count; anything else is "no answer".
boolean smmPGUsable(int id, string response) {
	matcher identity = create_matcher("\"itemId\"\\s*:\\s*([0-9]+)", response);
	return identity.find() && identity.group(1).to_int() == id;
}

// Today's saved answers, checked again on the way in. Key 0 holds the day.
string [int] smmPGReadFile() {
	string [int] saved; string [int] today;
	if (!file_to_map(smmPGFile(), saved) || saved[0] != smmPGDay()) return today;
	foreach id, response in saved
		if (id > 0 && (response == "" || smmPGUsable(id, response))) today[id] = response;
	return today;
}

void smmPGLoad() {
	if (smmPGFileLoaded) return;
	smmPGFileLoaded = true;
	foreach id, response in smmPGReadFile()
		if (!(smmPGResponses contains id)) smmPGResponses[id] = response;
}

// Merges with what other runtimes saved since this one read the file, so no
// answer is lost. A file from an earlier day is replaced, not kept.
void smmPricegunFlush() {
	if (smmPGUnsaved == 0) return;
	string [int] merged = smmPGReadFile();
	foreach id, response in smmPGResponses merged[id] = response;
	merged[0] = smmPGDay();
	if (map_to_file(merged, smmPGFile())) smmPGUnsaved = 0;
	else print("Pricegun: could not save today's answers; other scripts will ask again.", "orange");
}

string smmPGFetch(item it) {
	if (smmPGFixtureMode) { smmPGRequests += 1; return smmPGFixture[it]; }
	int last = get_property(kSmmPGLastKey).to_int();
	if (last > 0 && now_to_int() - last < 1000) waitq(1);
	smmPGRequests += 1;
	string response = visit_url("https://pricegun.loathers.net/api/" + it.to_int(), false, false);
	set_property(kSmmPGLastKey, now_to_int().to_string());
	return response;
}

// Pricegun's JSON answer for the item, or "" when it has none.
string smmPricegunResponse(item it) {
	if (it == $item[none] || !it.tradeable) return "";
	int id = it.to_int();
	smmPGLoad();
	if (smmPGResponses contains id) return smmPGResponses[id];
	if (smmPGFailuresInARow >= 3) return ""; // not remembered: tomorrow may answer
	string response = smmPGFetch(it);
	boolean usable = smmPGUsable(id, response);
	smmPGFailuresInARow = usable ? 0 : smmPGFailuresInARow + 1;
	smmPGResponses[id] = usable ? response : "";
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
