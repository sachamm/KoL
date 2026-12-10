// Pricegun (pricegun.loathers.net) answers, shared by the diet, the spender
// and the free-crafting valuer. Pricegun is a volunteer site (Sacha's rule,
// 2026-11-30: few requests, throttled, cached), so each item is fetched at
// most once a game day across every script and runtime: answers are kept in
// memory and in a day file, and live requests are spaced a second apart.
import <smmResourcePlanner.ash> // smmGameDate()

string [item] smmPGResponses;  // this runtime's answers, "" when unusable
boolean smmPGFileLoaded;
int smmPGRequests;             // live requests sent by this runtime
int smmPGLastRequest;          // now_to_int() of the last live request

// Test seam: in fixture mode answers come from smmPGFixture and no request
// leaves the computer.
boolean smmPGFixtureMode;
string [item] smmPGFixture;
string smmPGFileOverride;

string smmPGFile() {
	return smmPGFileOverride != "" ? smmPGFileOverride : "smm-pricegun-" + smmGameDate() + ".txt";
}

void smmPGLoad() {
	if (smmPGFileLoaded) return;
	smmPGFileLoaded = true;
	string [item] saved;
	if (!file_to_map(smmPGFile(), saved)) return;
	foreach it, encoded in saved
		if (!(smmPGResponses contains it) && encoded != "") smmPGResponses[it] = url_decode(encoded);
}

// Only answers that name the item are kept: an error page is retried
// tomorrow, not trusted today.
boolean smmPGUsable(item it, string response) {
	matcher identity = create_matcher("\"itemId\"\\s*:\\s*([0-9]+)", response);
	return identity.find() && identity.group(1).to_int() == it.to_int();
}

void smmPGSave() {
	string [item] saved;
	foreach it, response in smmPGResponses
		if (smmPGUsable(it, response)) saved[it] = url_encode(response);
	if (count(saved) > 0 && !map_to_file(saved, smmPGFile()))
		print("Pricegun: could not save today's answers; other scripts will ask again.", "orange");
}

string smmPGFetch(item it) {
	if (smmPGFixtureMode) { smmPGRequests += 1; return smmPGFixture[it]; }
	int since = now_to_int() - smmPGLastRequest;
	if (smmPGLastRequest > 0 && since < 1000) waitq(1);
	smmPGRequests += 1;
	string response = visit_url("https://pricegun.loathers.net/api/" + it.to_int(), false, false);
	smmPGLastRequest = now_to_int();
	return response;
}

// Pricegun's JSON answer for the item, or "" when it has none.
string smmPricegunResponse(item it) {
	if (it == $item[none] || !it.tradeable) return "";
	smmPGLoad();
	if (smmPGResponses contains it) return smmPGResponses[it];
	string response = smmPGFetch(it);
	smmPGResponses[it] = smmPGUsable(it, response) ? response : "";
	if (smmPGResponses[it] != "") smmPGSave();
	return smmPGResponses[it];
}
