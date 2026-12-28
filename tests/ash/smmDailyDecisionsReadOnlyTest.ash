// 'smmdaily decisions' is read-only (#401 P3, #408 P2). Every preference is
// snapshotted before and after the real command (plus an unseen-item Museum
// cache-only check covering the store and vapor paths, which a pre-Crimbo
// KoLmafia's missing items do not reach); tests/smmdaily-tests.sh runs this alone in its
// own KoLmafia and lists every file written after the marker this writes
// (data/zz_decisions_ro_marker.txt). Logged out: no game action.

import <smmDailyDecisions.ash>

string [string] smmRoSnapshot() {
	string [string] snap;
	foreach name in get_all_properties("", true) snap["global " + name] = get_property(name, true);
	foreach name in get_all_properties("", false) snap["user " + name] = get_property(name, false);
	return snap;
}

void main() {
	smmDFCDigestFileOverride = "zz_decisions_craft_fixture.txt";
	SmmDFCQuote [int] digest;
	digest[0].epoch = smmDEpoch();
	digest[0].playerClass = my_class().to_string();
	digest[0].mixes = 3;
	digest[$item[gimlet].to_int()].epoch = smmDEpoch();
	digest[$item[gimlet].to_int()].mode = kSmmDFCModeMixing;
	int today = now_to_int() / 86400000;
	int id = $item[gimlet].to_int();
	digest[id].day = today;
	digest[id].band = 2;
	digest[id].cost = 1000;
	digest[id].cash = 700;
	smmDFCTestHistorical[$item[gimlet]] = 5000;
	string history;
	for (int d = 2; d <= 5; d++)
		history += (d > 2 ? "," : "") + '{"date":"' + timestamp_to_date((today - d) * 86400000 + 43200000, "yyyy-MM-dd") + 'T00:00:00Z","volume":40}';
	digest[id].response = '{"itemId":' + id + ',"value":5000,"sales":[{"unitPrice":{"__decimal__":"5000"}}],"history":[' + history + ']}';
	if (!smmDFCMarket(digest[id], $item[gimlet], today).valid) abort("invalid market fixture");
	if (!map_to_file(digest, smmDFCDigestFile())) abort("could not seed craft digest");
	string [string] before = smmRoSnapshot();
	string [int] marker;
	marker[0] = "decisions read-only marker";
	if (!map_to_file(marker, "zz_decisions_ro_marker.txt")) abort("could not write the marker file");
	wait(1); // a later write has a later modification time than the marker
	boolean ran = cli_execute("smmdaily decisions");
	// Exercise the populated path too. The CLI uses a separate ASH runtime.
	int requests = smmPGRequests;
	int writes = smmPGWrites + smmDFCDigestWrites;
	int samples = smmDFCSamples;
	SmmDFCScreen [int] rows = smmDDecFreeCrafts();
	SmmDFCModel ranked = smmDFCModelFrom(rows, smmDFCReplayPools(digest[0]), 0, 2, false);
	if (count(rows) != 1 || rows[0].product != $item[gimlet] || rows[0].net != 4000
			|| round(ranked.net) != 6857) abort("expected gimlet at 4000/craft and 6857/day");
	if (rows[0].cash != 700) abort("ingredient cash must reach the plans screen (#760)");
	ran = ran && requests == smmPGRequests && writes == smmPGWrites + smmDFCDigestWrites && samples == smmDFCSamples;
	// Also exercise the Museum cache-only guard on real displayable items known
	// to r29462 and later that have no stored Museum ranking: neither the store path nor
	// the vapor-cost path may trigger smmMuseumLookup or mutate prefs/cache.
	boolean museumOk = true;
	string prevTier = smmPricegunSetContext("cacheonly");
	boolean prevMuseum = smmMuseumSetCacheOnly(true);
	boolean prevReadOnly = smmDSetReadOnly(true);
	boolean prevSpendReadOnly = smmSpendSetReadOnly(true);
	boolean savedOpTestMode = smmSpendOperatingTestMode;
	int savedOpPlayer = smmSpendOperatingTestPlayer;
	boolean savedOpHasLog = smmSpendOperatingTestHasLog;
	string savedOpLog = smmSpendOperatingTestLog;
	boolean savedOpVerified = smmSpendOperatingVerified;
	try {
		item uncachedA = $item[seal tooth];
		item uncachedB = $item[helmet turtle];
		remove smmMuseumGoals[uncachedA];
		remove smmMuseumGoals[uncachedB];
		SmmMuseumGoal g = smmMuseumGoal(uncachedA);
		int spare = smmDCSpareGemsAboveReserve(uncachedA);
		float [string] costs = smmDDecVaporCosts(uncachedA, uncachedB);
		if (g.known || spare != 0 || (smmMuseumGoals contains uncachedA) || (smmMuseumGoals contains uncachedB)
				|| costs["owned"] >= 0 || costs["rubies"] >= 0) {
			museumOk = false;
			print("MUSEUM CACHE-ONLY FAILED: known=" + g.known + " spare=" + spare
				+ " cachedA=" + (smmMuseumGoals contains uncachedA) + " cachedB=" + (smmMuseumGoals contains uncachedB)
				+ " owned=" + costs["owned"] + " rubies=" + costs["rubies"], "red");
		}
		// Exercise read-only spending budget preview with an unbooked purchase log (#408 P2)
		clear(smmSpendOperatingTestProperties);
		smmSpendOperatingTestMode = true;
		smmSpendOperatingTestPlayer = 123;
		smmSpendOperatingTestHasLog = true;
		smmSpendOperatingTestLog = "buy 1 seal tooth for 500 each from 99 on 20261222\n";
		smmSpendOperatingTestProperties[kSmmSpendStartKey] = "1000";
		smmSpendOperatingVerified = false;
		int roBudget = smmSpendBudget();
		if (roBudget < 0 || smmSpendOperatingVerified || (smmSpendOperatingTestProperties contains kSmmSpendOperatingKey)
				|| (smmSpendOperatingTestProperties contains kSmmSpendGarboKey)) {
			museumOk = false;
			print("SPEND READONLY FAILED: budget=" + roBudget + " verified=" + smmSpendOperatingVerified, "red");
		}
		if (smmDDecStorePlan(5, 2, false, 1000, 1000) != "nothing (unmanaged shop listing)"
				|| smmDDecStorePlan(5, 2, true, 1000, 1000) != "5 at 1000"
				|| smmDDecStorePlan(5, 0, false, 1000, 1000) != "5 at 1000"
				|| !smmDReadOnly
				|| !smmSpendReadOnly
				|| smmDailyGingerbreadShouldFetch("", smmDReadOnly, "20261222:1:123")
				|| !smmDailyGingerbreadShouldFetch("", false, "20261222:1:123")) {
			museumOk = false;
			print("STORE PREVIEW / READONLY FAILED", "red");
		}
	} finally {
		smmSpendOperatingTestMode = savedOpTestMode;
		smmSpendOperatingTestPlayer = savedOpPlayer;
		smmSpendOperatingTestHasLog = savedOpHasLog;
		smmSpendOperatingTestLog = savedOpLog;
		smmSpendOperatingVerified = savedOpVerified;
		clear(smmSpendOperatingTestProperties);
		smmSpendSetReadOnly(prevSpendReadOnly);
		smmDSetReadOnly(prevReadOnly);
		smmMuseumSetCacheOnly(prevMuseum);
		smmPricegunSetContext(prevTier);
	}
	string [string] after = smmRoSnapshot();
	int changed = 0;
	foreach name, value in before {
		if (!(after contains name)) { changed += 1; print("CHANGED: " + name + " was removed", "red"); }
		else if (after[name] != value) { changed += 1; print("CHANGED: " + name, "red"); }
	}
	foreach name in after if (!(before contains name)) { changed += 1; print("CHANGED: " + name + " was added", "red"); }
	if (ran && museumOk && changed == 0) print("PASS smmDailyDecisionsReadOnlyTest: " + count(before) + " preferences unchanged");
	else print("FAILED smmDailyDecisionsReadOnlyTest: command " + (ran ? "ran" : "failed") + ", museumOk=" + museumOk + ", " + changed + " preferences changed", "red");
}
