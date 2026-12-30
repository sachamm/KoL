// smmDaily: daily Museum ranking refresh for active event items (#785).
// Runs in Phase 0 after crimbo.notice and before store.open so downstream
// tasks see fresh Museum top-10 and #1 thresholds without folding non-selling
// event items into smmSpendCrimboItemNames().

import <smmDailyCore.ash>
import <smmMuseumPolicy.ash>
import <smmDailyCrimbo.ash>

string kSmmDEMDoneKey = "_smm.daily.eventMuseumRefresh";
string kSmmDEMCheckedKey = "_smm.daily.eventMuseumChecked";
int kSmmDEMOutageCutoff = 5;
int kSmmDEMProbeItemId = 2; // seal tooth: permanent base item for outage vs unknown-item probe

// Offline test seams (read only when smmDTestMode is true).
item [int] smmDEMTestItems;
boolean smmDEMTestItemsOverride;
boolean smmDEMTestLoggedIn;
string smmDEMTestFetch; // boolean fn(item it)
string smmDEMTestProbe; // boolean fn()

// ---------------------------------------------------------------------------
// Pure helpers

item [int] smmDEMFilterDisplayable(item [int] raw) {
	item [int] out;
	boolean [int] seen;
	foreach i, it in raw {
		if (it == $item[none] || !is_displayable(it)) continue;
		int id = it.to_int();
		if (seen contains id) continue;
		seen[id] = true;
		out[count(out)] = it;
	}
	return out;
}

boolean [int] smmDEMCheckedSetFrom(string stored, string epoch) {
	boolean [int] out;
	if (stored == "" || epoch == "") return out;
	string prefix = epoch + "|";
	if (!stored.starts_with(prefix)) return out;
	string rest = stored.substring(length(prefix));
	if (rest == "") return out;
	foreach i, raw in split_string(rest, ",") {
		if (raw == "" || !is_integer(raw) || length(raw) >= 19) continue;
		int id = raw.to_int();
		if (id > 0) out[id] = true;
	}
	return out;
}

string smmDEMFormatChecked(string epoch, boolean [int] checked) {
	if (epoch == "" || count(checked) == 0) return "";
	int [int] ids;
	foreach id in checked if (id > 0) ids[count(ids)] = id;
	if (count(ids) == 0) return "";
	sort ids by value;
	buffer out;
	out.append(epoch);
	out.append("|");
	foreach i, id in ids {
		if (i > 0) out.append(",");
		out.append(id);
	}
	return out.to_string();
}

string smmDEMReadyFrom(boolean museumEnabled, boolean loggedIn, int itemCount, boolean doneToday) {
	if (!museumEnabled) return "Museum tracking is disabled (smm.IR.museum is false)";
	if (!loggedIn) return "logged out";
	if (doneToday) return "active-event Museum rankings already refreshed today";
	if (itemCount <= 0) return "no active event items to refresh";
	return "";
}

string smmDEMSummaryFrom(int refreshed, int skipped, int failed, int total, boolean stoppedEarly, string stopReason) {
	int remaining = max(0, total - refreshed - skipped - failed);
	string s = "event.museum: refreshed " + refreshed + ", skipped " + skipped + ", failed " + failed + " of " + total + " items";
	if (stoppedEarly) {
		s += ", remaining " + remaining;
		if (stopReason != "") s += "; " + stopReason;
		s += "; will resume on next run";
	}
	return s;
}

// ---------------------------------------------------------------------------
// Active-event registry and live/test adapters

// Event-agnostic active-event registry. Future events plug in here.
item [int] smmEventMuseumItems() {
	if (smmDTestMode && smmDEMTestItemsOverride) return smmDEMFilterDisplayable(smmDEMTestItems);
	item [int] items;
	foreach i, it in smmDCEventMuseumItems() items[count(items)] = it;
	return smmDEMFilterDisplayable(items);
}

boolean smmDEMMuseumEnabled() {
	if (smmDTestMode && (smmDTestProps contains "smm.IR.museum"))
		return smmDTestProps["smm.IR.museum"] != "false";
	return smmMuseumEnabled();
}

boolean smmDEMLoggedIn() {
	return smmDTestMode ? smmDEMTestLoggedIn : (my_id().to_int() > 0);
}

boolean smmDEventMuseumDone() {
	string epoch = smmDEpoch();
	return epoch != "" && smmDGet(kSmmDEMDoneKey) == epoch;
}

boolean smmDEMFetchOne(item it) {
	if (it == $item[none]) return false;
	if (smmDTestMode) {
		if (smmDEMTestFetch == "") return false;
		return call boolean smmDEMTestFetch(it);
	}
	if (my_id().to_int() <= 0) return false;
	return smmMuseumFetch(it);
}

// Liveness probe to distinguish clustered "Museum :: Unknown item" entries
// (common on day 1 of newly released event items) from a real Museum outage.
// Uses smmMuseumVisit directly so it honors the 1s _smm.museum.last rate limit
// without mutating smmMuseumStore.
boolean smmDEMProbeAlive() {
	if (smmDTestMode) {
		if (smmDEMTestProbe == "") return false;
		return call boolean smmDEMTestProbe();
	}
	if (my_id().to_int() <= 0) return false;
	string page = smmMuseumVisit(kSmmDEMProbeItemId);
	return contains_text(page, "Museum ::") && !contains_text(page, "Museum :: Unknown item");
}

// ---------------------------------------------------------------------------
// Task callbacks

string smmDTEventMuseumReady() {
	return smmDEMReadyFrom(smmDEMMuseumEnabled(), smmDEMLoggedIn(), count(smmEventMuseumItems()), smmDEventMuseumDone());
}

void smmDTEventMuseum() {
	if (smmDIsDryRun() || smmDReadOnly) return;
	if (!smmDEMMuseumEnabled() || !smmDEMLoggedIn()) return;
	string epoch = smmDEpoch();
	if (epoch == "" || smmDGet(kSmmDEMDoneKey) == epoch) return;
	item [int] items = smmEventMuseumItems();
	int total = count(items);
	if (total == 0) return;
	smmDRequireEpoch(epoch);

	boolean [int] checked = smmDEMCheckedSetFrom(smmDGet(kSmmDEMCheckedKey), epoch);
	int refreshed = 0;
	int skipped = 0;
	int failed = 0;
	int failedInARow = 0;
	boolean stoppedEarly = false;
	boolean probedAlive = false;
	string stopReason = "";

	foreach i, it in items {
		if (checked contains it.to_int()) {
			skipped += 1;
			continue;
		}
		smmDRequireEpoch(epoch);
		boolean ok = smmDEMFetchOne(it);
		smmDRequireEpoch(epoch);
		if (ok) {
			remove smmMuseumGoals[it];
			refreshed += 1;
			failedInARow = 0;
			checked[it.to_int()] = true;
			smmDSet(kSmmDEMCheckedKey, smmDEMFormatChecked(epoch, checked));
		} else {
			failed += 1;
			failedInARow += 1;
			if (failedInARow >= kSmmDEMOutageCutoff) {
				smmDRequireEpoch(epoch);
				boolean alive = smmDEMProbeAlive();
				smmDRequireEpoch(epoch);
				if (alive) {
					probedAlive = true;
					failedInARow = 0;
				} else {
					stoppedEarly = true;
					stopReason = "stopped early after " + kSmmDEMOutageCutoff + " consecutive failures (Museum unreachable)";
					break;
				}
			}
		}
	}

	if (!stoppedEarly && refreshed == 0 && failed > 0 && !probedAlive) {
		smmDRequireEpoch(epoch);
		boolean alive = smmDEMProbeAlive();
		smmDRequireEpoch(epoch);
		if (!alive) {
			stoppedEarly = true;
			stopReason = "stopped early (Museum unreachable)";
		}
	}

	if (!stoppedEarly) {
		smmDRequireEpoch(epoch);
		smmDSet(kSmmDEMDoneKey, epoch);
	}

	string summary = smmDEMSummaryFrom(refreshed, skipped, failed, total, stoppedEarly, stopReason);
	smmDLog("event.museum", "NOTE", summary);
	print("smmDaily: " + summary, stoppedEarly ? "orange" : "blue");
}
