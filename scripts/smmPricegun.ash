// Pricegun (pricegun.loathers.net) answers, shared by the diet, the spender
// and the free-crafting valuer. Pricegun is a volunteer site (Sacha's rule,
// 2026-11-30: few requests, throttled, cached; daily cap raised to 500 on
// 2026-12-20 with dynamic finish/audit reserve floors), so each item is asked
// about at most once a KoL day across every script:
// - answers, and items Pricegun could not answer, are kept in memory and in
//   one file (smm-pricegun.txt) that holds only the current game day;
// - live requests are spaced at least a second apart across the scripts of a
//   KoLmafia session, and KoLmafia does not retry them (smmExternalVisit);
// - no more than kSmmPGDailyRequests live requests a day (_smm.pricegun.requests,
//   shared by the scripts of a session; another KoLmafia process keeps its own);
// - a day file cut short by a killed writer is left alone once
//   (_smm.pricegun.tornSeen remembers it) and repaired by the next flush of
//   any script of the session;
// - an empty or non-JSON reply is a failure: it is remembered in memory only,
//   never saved, and after three in a row the runtime stops asking.
import <smmResourcePlanner.ash> // smmGameDate()
import <smmExternal.ash> // smmExternalVisit

string [int] smmPGResponses;   // item id -> answer; "" when Pricegun had none
int smmPGUnsaved;              // answers not yet written to the file
boolean smmPGFileLoaded;
int smmPGWrites; // attempted preference and cache writes, observable by offline tests
int smmPGRequests;             // live requests sent by this runtime, all days (tests read it)
int smmPGRequestsToday;        // live requests sent by this runtime this KoL day
int smmPGFailuresInARow;
string kSmmPGLastKey = "_smm.pricegun.last"; // now_to_int() of the last live request
string kSmmPGRequestsKey = "_smm.pricegun.requests"; // live requests today, this session's scripts
string kSmmPGTornSeenKey = "_smm.pricegun.tornSeen"; // the cut day file a flush already left alone (any script)
string kSmmPGCraftReleasedKey = "_smm.pricegun.craftReleased";
string kSmmPGCraftUsedKey = "_smm.pricegun.craftUsed";
string kSmmPGNormalUsedKey = "_smm.pricegun.normalUsed"; // day|count
string kSmmPGFinishUsedKey = "_smm.pricegun.finishUsed"; // day|count
string kSmmPGAuditUsedKey = "_smm.pricegun.auditUsed"; // day|count
string kSmmPGFinishReserveKey = "_smm.pricegun.finishReserve"; // day|count (default 10 before Pass 1)
string kSmmPGFinishReleasedKey = "_smm.pricegun.finishReleased"; // day when diet.finish became terminal
string kSmmPGAuditDoneKey = "_smm.pricegun.auditDone"; // day when close.report's smmDPriceCheck completed
string kSmmPGAuditReserveSettingKey = "smm.daily.pricegunAuditReserve";
int kSmmPGDailyRequests = 500;
int kSmmPGFinishMaxReserve = 10;
int kSmmPGAuditDefaultReserve = 10;
string smmPGLoadedDay;         // the KoL day smmPGResponses belongs to
boolean [int] smmPGFailed;     // items whose request failed this run (not saved)
string smmPGContext = "normal"; // active tier: normal | craft | finish | audit | cacheonly
boolean smmPGLastDenied;        // true when last lookup returned "" due to cacheonly or tier/limit denial

// Test seam: in fixture mode answers come from smmPGFixture and no request
// leaves the computer.
boolean smmPGFixtureMode;
string [item] smmPGFixture;
string smmPGFileOverride;
string smmPGDateOverride;
string [string] smmPGTestProps; // fixture mode: preferences, since logged out none are stored

string smmPGProp(string key) { return smmPGFixtureMode ? smmPGTestProps[key] : get_property(key); }
void smmPGSetProp(string key, string value) {
	smmPGWrites += 1;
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

// KoLmafia writes a data file in place (no temporary file), so a read can
// catch another process's write half done. Key 0 and the highest key both hold
// "v2:<day>:<entries>"; keys are written in ascending order, so the trailer is
// the last line, and a file cut anywhere (even inside its last answer) fails.
int kSmmPGTrailerKey = 2147483647;
string smmPGHeader(string day, int entries) { return "v2:" + day + ":" + entries; }
boolean smmPGFileTorn;           // the last read found today's file cut short
string smmPGTornSignature;       // that file's header and line count

// Writes the day's answers with their header and trailer.
boolean smmPGWriteFile(string [int] answers, string day) {
	remove answers[0]; remove answers[kSmmPGTrailerKey];
	string header = smmPGHeader(day, count(answers));
	answers[0] = header; answers[kSmmPGTrailerKey] = header;
	return map_to_file(answers, smmPGFile());
}

// Today's saved answers, checked again on the way in. A file from another
// day gives nothing. Today's file cut short (smmPGFileTorn) gives its whole
// answers: every line but the last, which may be the cut one (file_to_map
// skips a line cut inside its key, so the highest key is that last line).
string [int] smmPGReadFile() {
	string [int] saved; string [int] today;
	smmPGFileTorn = false;
	if (!file_to_map(smmPGFile(), saved)) return today;
	string header = smmPGHeader(smmPGDay(), count(saved) - 2);
	int last = kSmmPGTrailerKey; // no answer is suspect in a whole file
	if (saved[0] != header || saved[kSmmPGTrailerKey] != header) {
		smmPGFileTorn = saved[0].starts_with("v2:" + smmPGDay() + ":");
		if (!smmPGFileTorn) return today;
		smmPGTornSignature = saved[0] + "|" + count(saved);
		// A trailer line cut inside its value still came after every answer.
		// One cut inside its key is skipped, and then the last (whole) answer
		// is dropped too: at most one extra request.
		if (!(saved contains kSmmPGTrailerKey)) {
			last = 0;
			foreach id in saved if (id > last) last = id;
		}
	}
	foreach id, response in saved
		if (id > 0 && id != last && id != kSmmPGTrailerKey && (response == "" || smmPGUsable(id, response))) today[id] = response;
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
	// Today's file cut short: another runtime may be writing it, so leave it
	// and save at the next flush. KoLmafia serves a re-read from its cache
	// while the file's modified time is unchanged, so the same cut copy at a
	// later flush means its writer is gone, or finished within the same
	// timestamp: either way write its whole answers with this runtime's, which
	// also refreshes every reader's cache.
	// The cut copy seen is kept in a preference, so a later script's single
	// flush can repair it too.
	if (smmPGFileTorn && smmPGTornSignature != smmPGProp(kSmmPGTornSeenKey)) { smmPGSetProp(kSmmPGTornSeenKey, smmPGTornSignature); return; }
	// Another runtime's real answer wins over this one's empty one.
	foreach id, response in smmPGResponses
		if (response != "" || !(merged contains id)) merged[id] = response;
	smmPGWrites += 1;
	if (smmPGWriteFile(merged, smmPGDay())) {
		smmPGUnsaved = 0;
		if (smmPGFileTorn) smmPGSetProp(kSmmPGTornSeenKey, ""); // repaired: a later cut copy starts afresh
	}
	else print("Pricegun: could not save today's answers; other scripts will ask again.", "orange");
}

string smmPricegunContext() { return smmPGContext; }
string smmPricegunSetContext(string tier) {
	string prev = smmPGContext;
	smmPGContext = (tier == "craft" || tier == "normal" || tier == "finish" || tier == "audit" || tier == "cacheonly") ? tier : "normal";
	return prev;
}
boolean smmPricegunLastThrottled() { return smmPGLastDenied; }
boolean smmPricegunSkipMemo() { return smmPGLastDenied || smmPGContext == "cacheonly"; }
boolean smmPGDayMatches(string prefix, string day) { return prefix == day || prefix.starts_with(day + ":"); }
int smmPGParseDayCount(string raw, string day, int fallback) {
	if (raw == "") return fallback;
	string [int] p = split_string(raw, "\\|");
	return (count(p) >= 2 && smmPGDayMatches(p[0], day) && p[1].is_integer()) ? max(0, p[1].to_int()) : fallback;
}
int smmPGTierUsedToday(string key) { return smmPGParseDayCount(smmPGProp(key), smmPGDay(), 0); }
void smmPGBumpTierUsed(string tier) {
	string key = tier == "craft" ? kSmmPGCraftUsedKey : tier == "finish" ? kSmmPGFinishUsedKey : (tier == "audit" ? kSmmPGAuditUsedKey : kSmmPGNormalUsedKey);
	string day = smmPGDay();
	smmPGSetProp(key, day + "|" + (smmPGParseDayCount(smmPGProp(key), day, 0) + 1));
}
int smmPGFinishReserveFrom(string raw, string day) { return min(kSmmPGFinishMaxReserve, max(0, smmPGParseDayCount(raw, day, kSmmPGFinishMaxReserve))); }
int smmPGAuditReserveFrom(string raw) { return (raw == "" || !raw.is_integer()) ? kSmmPGAuditDefaultReserve : max(0, raw.to_int()); }
void smmPricegunSetFinishReserve(int uncached) { smmPGSetProp(kSmmPGFinishReserveKey, smmPGDay() + "|" + max(2, min(kSmmPGFinishMaxReserve, uncached))); }
void smmPricegunMarkFinishTerminal() { smmPGSetProp(kSmmPGFinishReleasedKey, smmPGDay()); }
void smmPricegunMarkAuditTerminal() { smmPGSetProp(kSmmPGAuditDoneKey, smmPGDay()); }
boolean smmPGFinishTerminalNow() { return smmPGDayMatches(smmPGProp(kSmmPGFinishReleasedKey), smmPGDay()); }
boolean smmPGAuditTerminalNow() { return smmPGDayMatches(smmPGProp(kSmmPGAuditDoneKey), smmPGDay()); }

int smmPGCraftReserveFrom(string retire, string mode) {
	return retire == "true" || mode == "act" ? 60 : 30;
}
void smmPricegunMarkCraftTerminal() { smmPGSetProp(kSmmPGCraftReleasedKey, smmPGDay()); }
boolean smmPGCraftTerminalNow() {
	string task = smmPGProp("smm.daily.task.free.crafts");
	return task == "off" || task == "dry" || smmPGProp("smm.daily.freeCrafts") == "off"
		|| smmPGDayMatches(smmPGProp(kSmmPGCraftReleasedKey), smmPGDay());
}

int smmPGAdmitRemainingFrom(string tier, int totalUsed, int finishUsed, int auditUsed,
		int finishReserve, int auditReserve, boolean finishTerminal, boolean auditTerminal, int craftUsed, int craftReserve, boolean craftTerminal, int dailyLimit) {
	if (tier == "cacheonly") return 0;
	int used = max(0, totalUsed);
	if (used >= dailyLimit) return 0;
	int finishHeld = finishTerminal ? 0 : max(0, max(0, finishReserve) - max(0, finishUsed));
	int auditHeld = auditTerminal ? 0 : max(0, max(0, auditReserve) - max(0, auditUsed));
	if (tier != "normal" && tier != "craft" && tier != "finish" && tier != "audit") return 0;
	int craftHeld = craftTerminal ? 0 : max(0, craftReserve - max(0, craftUsed));
	return max(0, dailyLimit - used - (tier == "finish" ? 0 : finishHeld)
		- (tier == "audit" ? 0 : auditHeld) - (tier == "craft" ? 0 : craftHeld));
}

int smmPGAdmitRemainingFrom(string tier, int totalUsed, int finishUsed, int auditUsed,
		int finishReserve, int auditReserve, boolean finishTerminal, boolean auditTerminal, int dailyLimit) {
	return smmPGAdmitRemainingFrom(tier, totalUsed, finishUsed, auditUsed, finishReserve, auditReserve, finishTerminal, auditTerminal, 0, 0, true, dailyLimit);
}

int smmPGAdmitRemainingNow(string tier) {
	string day = smmPGDay();
	return smmPGAdmitRemainingFrom(tier, max(smmPGProp(kSmmPGRequestsKey).to_int(), smmPGRequestsToday),
		smmPGTierUsedToday(kSmmPGFinishUsedKey), smmPGTierUsedToday(kSmmPGAuditUsedKey),
		smmPGFinishReserveFrom(smmPGProp(kSmmPGFinishReserveKey), day),
		smmPGAuditReserveFrom(smmPGProp(kSmmPGAuditReserveSettingKey)),
		smmPGFinishTerminalNow(), smmPGAuditTerminalNow(), smmPGTierUsedToday(kSmmPGCraftUsedKey),
		smmPGCraftReserveFrom(smmPGProp("smm.daily.retireLegacyFreeCrafting"), smmPGProp("smm.daily.freeCrafts")),
		smmPGCraftTerminalNow(), kSmmPGDailyRequests);
}

boolean smmPGAdmitFrom(string tier, int totalUsed, int finishUsed, int auditUsed,
		int finishReserve, int auditReserve, boolean finishTerminal, boolean auditTerminal, int craftUsed, int craftReserve, boolean craftTerminal, int dailyLimit) {
	return smmPGAdmitRemainingFrom(tier, totalUsed, finishUsed, auditUsed, finishReserve, auditReserve, finishTerminal, auditTerminal,
		craftUsed, craftReserve, craftTerminal, dailyLimit) > 0;
}

boolean smmPGAdmitFrom(string tier, int totalUsed, int finishUsed, int auditUsed,
		int finishReserve, int auditReserve, boolean finishTerminal, boolean auditTerminal, int dailyLimit) {
	return smmPGAdmitRemainingFrom(tier, totalUsed, finishUsed, auditUsed,
		finishReserve, auditReserve, finishTerminal, auditTerminal, dailyLimit) > 0;
}

boolean smmPGAdmitNow(string tier) { return smmPGAdmitRemainingNow(tier) > 0; }

// One live request, spaced and never retried by KoLmafia (smmExternalVisit).
string smmPGFetch(item it) {
	smmPGRequests += 1; smmPGRequestsToday += 1;
	smmPGSetProp(kSmmPGRequestsKey, (smmPGProp(kSmmPGRequestsKey).to_int() + 1).to_string());
	smmPGBumpTierUsed(smmPGContext);
	if (smmPGFixtureMode) return smmPGFixture[it];
	return smmExternalVisit("https://pricegun.loathers.net/api/" + it.to_int(), kSmmPGLastKey);
}

void smmPGMergeDisk() {
	foreach savedId, savedResponse in smmPGReadFile()
		if (!(smmPGResponses contains savedId)) smmPGResponses[savedId] = savedResponse;
}

string smmPricegunCachedResponse(item it) {
	smmPGLastDenied = false;
	if (it == $item[none] || !it.tradeable) return "";
	int id = it.to_int();
	smmPGLoad();
	if (smmPGResponses contains id) return smmPGResponses[id];
	smmPGMergeDisk();
	if (smmPGResponses contains id) return smmPGResponses[id];
	smmPGLastDenied = true;
	return "";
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
	smmPGLastDenied = false;
	if (it == $item[none] || !it.tradeable) return "";
	int id = it.to_int();
	smmPGLoad();
	if (smmPGResponses contains id) return smmPGResponses[id];
	if (smmPGFailed contains id) return "";
	// Another runtime (a diet or garbo call inside this run) may have saved it
	// since this one read the file: look again before asking the site.
	// The whole re-read joins memory, so later misses it answers need no read.
	smmPGMergeDisk();
	if (smmPGResponses contains id) return smmPGResponses[id];
	// Tier/cacheonly admission check precedes smmPGFetch() and the failure
	// breaker so policy denials never populate smmPGFailed or trip the breaker.
	if (!smmPGAdmitNow(smmPGContext)) { smmPGLastDenied = true; return ""; }
	if (smmPricegunDown()) { smmPGLastDenied = true; return ""; } // tomorrow may answer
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

// The asking price for a mall listing: never more than 10% under the market,
// KoLmafia's mall_price (issues #364 and #372). 0, so nothing is listed, when no mall price or
// no price of the caller's own is known.
int smmMarketAsk(int price, int mallPrice) {
	if (price <= 0 || mallPrice <= 0) return 0;
	return max(price, (mallPrice * 9 + 9) / 10); // 90% of the market, rounded up
}
