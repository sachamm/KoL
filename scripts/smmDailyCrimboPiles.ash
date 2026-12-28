// Community pile requirements (#411, #750). Only a complete, checked snapshot
// joined to the current map can defer a pile. The original two-column cache
// has no element or capture date and is retained for yield estimates only.
import <smmUtils.ash>
import <smmDailyCore.ash>
import <smmExternal.ash>

string kSmmDCPUrl = "https://crimbo26.lib.co.nz/piles.json";
string kSmmDCPFile = "smm-crimbo26-piles-v2.txt";
string kSmmDCPLegacyFile = "smm-crimbo26-piles.txt";
string kSmmDCPDayKey = "_smm.crimbo.pileListDay";
string kSmmDCPLastKey = "_smm.crimbo.pileListLast";

record SmmDCPPileEntry { string element; int need; };
SmmDCPPileEntry [string] smmDCPFeed;
int [string] smmDCPLegacy;
int [string] smmDCPList; // authoritative needs for mapped piles only
int [string] smmDCPHints; // legacy and stale yields, never used as requirements
string smmDCPCaptured;
boolean smmDCPLoaded;

boolean smmDCPValidPosition(string pos) {
	matcher xy = create_matcher("^(-?[0-9]{1,3}),(-?[0-9]{1,3})$", pos);
	return xy.find() && xy.group(1).to_int() >= -666 && xy.group(1).to_int() <= 666
		&& xy.group(2).to_int() >= -666 && xy.group(2).to_int() <= 666;
}

boolean smmDCPValidEntry(string pos, SmmDCPPileEntry p) {
	return smmDCPValidPosition(pos) && p.need > 0 && p.need <= 999
		&& create_matcher("^(hot|cold|stench|spooky|sleaze)$", p.element).find();
}

// Parse the closed wire schema. Anchor each member and delimiter, including
// the trailing envelope, so a partial/HTML response cannot replace good data.
SmmDCPPileEntry [string] smmDCPParse(string json) {
	SmmDCPPileEntry [string] out;
	SmmDCPPileEntry [string] bad;
	matcher head = create_matcher("^\\s*\\{\\s*\"piles\"\\s*:\\s*\\[\\s*", json);
	matcher tail = create_matcher("\\]\\s*\\}\\s*$", json);
	if (!head.find() || !tail.find() || tail.start() <= head.end()) return bad;
	string body = replace_all(create_matcher("\\s+$", json.substring(head.end(), tail.start())), "");
	if (!body.starts_with("{") || !body.ends_with("}") || length(body) < 3 || create_matcher("\\{\\s*\\}", body).find()) return bad;
	foreach i, row in split_string(body.substring(1, length(body) - 1), "\\}\\s*,\\s*\\{") {
		string [string] fields;
		if (create_matcher(",\\s*$", row).find()) return bad;
		foreach j, member in split_string(row, ",") {
			matcher field = create_matcher("^\\s*\"(x|y|resist|element)\"\\s*:\\s*(\"[a-z]+\"|-?(?:0|[1-9][0-9]{0,2}))\\s*$", member);
			if (!field.find()) return bad;
			string key = field.group(1);
			string raw = field.group(2);
			if ((fields contains key) || ((key == "element") != raw.starts_with("\""))) return bad;
			fields[key] = raw.replace_string("\"", "");
		}
		if (count(fields) != 4) return bad;
		string pos = fields["x"].to_int() + "," + fields["y"].to_int();
		SmmDCPPileEntry p = new SmmDCPPileEntry(fields["element"], fields["resist"].to_int());
		if (!smmDCPValidEntry(pos, p)) return bad;
		if ((out contains pos) && (out[pos].element != p.element || out[pos].need != p.need)) return bad;
		out[pos] = p;
	}
	return out;
}

boolean smmDCPAccept(int fresh, int kept) {
	return fresh > 0 && fresh * 10 >= kept * 9;
}

boolean smmDCPMatches(SmmDCPPileEntry [string] feed, string [string] mapped) {
	int matches = 0;
	foreach pos, elem in mapped if (feed contains pos) {
		if (feed[pos].element != elem) return false;
		matches += 1;
	}
	return matches > 0;
}

// Reject incomplete, corrupt or future-dated snapshots. @capture stores
// local receipt time, not a claimed publication time for the volunteer feed.
boolean smmDCPCacheValid(SmmDCPPileEntry [string] feed, string today) {
	if (!(feed contains "@capture") || feed["@capture"].need != count(feed) - 1) return false;
	string stamp = feed["@capture"].element;
	if (!create_matcher("^[0-9]{8} [0-9]{2}:[0-9]{2}:[0-9]{2}$", stamp).find() || stamp.substring(0, 8).to_int() > today.to_int()) return false;
	foreach pos, p in feed if (pos != "@capture" && !smmDCPValidEntry(pos, p)) return false;
	return count(feed) > 1;
}

void smmDCPLoad() {
	if (smmDCPLoaded) return;
	smmDCPLoaded = true;
	if (smmDTestMode) return;
	file_to_map(kSmmDCPLegacyFile, smmDCPLegacy);
	SmmDCPPileEntry [string] saved;
	if (file_to_map(kSmmDCPFile, saved) && smmDCPCacheValid(saved, smmGameDate())) {
		smmDCPCaptured = saved["@capture"].element;
		remove saved["@capture"];
		smmDCPFeed = saved;
	}
}

void smmDCPBind(string [string] mapped, string today) {
	clear(smmDCPList);
	clear(smmDCPHints);
	foreach pos, elem in mapped {
		if (smmDCPFeed contains pos) {
			SmmDCPPileEntry p = smmDCPFeed[pos];
			if (p.element != elem) continue;
			if (smmDCPCaptured.starts_with(today + " ")) smmDCPList[pos] = p.need;
			else smmDCPHints[pos] = p.need;
		} else if ((smmDCPLegacy contains pos) && smmDCPLegacy[pos] > 0 && smmDCPLegacy[pos] <= 999)
			smmDCPHints[pos] = smmDCPLegacy[pos];
	}
}

// Active refresh and read-only map reload share the same element/position join.
// An empty map never consumes today's single external request.
void smmDCPRefresh(string [string] mapped, boolean allowFetch) {
	string day = smmGameDate();
	smmDCPLoad();
	boolean ask = allowFetch && !smmDReadOnly && !smmDTestMode && count(mapped) > 0 && smmDGet(kSmmDCPDayKey) != day;
	if (ask) {
		smmDSet(kSmmDCPDayKey, day);
		SmmDCPPileEntry [string] fresh = smmDCPParse(smmExternalVisit(kSmmDCPUrl, kSmmDCPLastKey));
		if (smmDCPAccept(count(fresh), max(count(smmDCPFeed), count(smmDCPLegacy))) && smmDCPMatches(fresh, mapped)) {
			smmDCPCaptured = day + " " + now_to_string("HH:mm:ss");
			fresh["@capture"] = new SmmDCPPileEntry(smmDCPCaptured, count(fresh));
			if (!map_to_file(fresh, kSmmDCPFile)) smmDLog("crimbo.labyrinth", "NOTE", "could not save " + kSmmDCPFile);
			remove fresh["@capture"];
			smmDCPFeed = fresh;
		} else smmDLog("crimbo.labyrinth", "NOTE", "shared pile reply rejected, keeping previous estimates");
	}
	smmDCPBind(mapped, day);
	if (ask) smmDLog("crimbo.labyrinth", "NOTE", "shared pile list: " + count(smmDCPFeed)
		+ " entries, received " + (smmDCPCaptured == "" ? "unknown" : smmDCPCaptured)
		+ ", matched " + count(smmDCPList) + "/" + count(mapped) + ", hints " + count(smmDCPHints));
}

int smmDCPNeed(string pos) {
	return (smmDCPList contains pos) ? smmDCPList[pos] : 0;
}
