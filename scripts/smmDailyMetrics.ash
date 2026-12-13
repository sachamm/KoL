// Daily metrics ledger (docs/maximize-daily-goals-plan.md §5.3).
//
// Writes one row per game-day epoch to data/smm-daily-metrics-v1-<playerid>.txt
// using atomic dual-file (-backup.txt) persistence with read-back validation.
// Imports only smmDailyCore.ash so there are zero import cycles with
// smmSpend.ash, smmDailyGate.ash, or smmDailyTasks.ash.

import <smmDailyCore.ash>

int kSmmMetricsSchemaVersion = 1;
string kSmmMetricsSeal = "complete-v1";

record SmmDailyMetricsRow {
	// Status
	int schemaVersion;
	string epoch;
	int runCount;
	string runResult;        // "COMPLETE" or "INCOMPLETE"
	string quarantinedTasks; // comma-separated non-critical failed task ids
	string failedTasks;      // comma-separated all failed or errored task ids
	// Turns
	int turnsTotal;
	int turnsMuseum;
	int turnsCompletion;
	int turnsForcedNC;
	int turnsGarbo;
	int turnsOverdrunk;
	// Cash & D4 Spend
	int startMeat;
	int endMeat;
	int netMeat;
	int shopReceipts;
	int garboSpend;
	int dietBought;
	int dietNonMall;
	int nonGarboOperating;
	int collectionSpent;
	int allowanceRemaining;
	// Calibration Signals
	int garboTotalMeatPerTurn;
	int barfRawMeatPerTurn;
	int barfTurns;
	int swordKills;
	int saberUses;
	int forcedNCUsed;
	int riftYieldEst;
	int heartstoneLetters;
	int leprecondoPieces;
	int locketNew;
	int museumDeltaCopies;
	int museumVerifiedRanks;
	int cStarPlacePrice;
	// Integrity sentinel (last column detects truncated writes)
	string seal;
};

record SmmMetricsBarfStats {
	int barfTurns;
	int barfMeat;
	int barfRawMeatPerTurn;
};

record SmmMetricsLoadResult {
	boolean ok;
	boolean recoveredFromBackup;
	string problem;
	SmmDailyMetricsRow [string] rows;
};

// Offline test seams (never persisted)
string smmMetricsFileOverride;
boolean smmMetricsTestRejectBackupWrite;
boolean smmMetricsTestRejectPrimaryWrite;

string smmMetricsFile() {
	if (smmMetricsFileOverride != "") return smmMetricsFileOverride;
	return "smm-daily-metrics-v1-" + my_id() + ".txt";
}

string smmMetricsBackupFile() {
	return smmMetricsFile().replace_string(".txt", "-backup.txt");
}

string smmMetricsSanitizeField(string text) {
	return text.replace_string("\t", " ").replace_string("\r", "").replace_string("\n", " ").to_string();
}

int smmMetricsNonEmptyLines(string fileName) {
	string raw = file_to_buffer(fileName).to_string();
	if (raw == "") return 0;
	int lines = 0;
	foreach i, line in raw.split_string("\n") {
		if (line.replace_string("\r", "").to_string() != "") lines += 1;
	}
	return lines;
}

boolean smmMetricsRowValid(string key, SmmDailyMetricsRow row) {
	if (key == "" || row.epoch != key) return false;
	if (row.schemaVersion != kSmmMetricsSchemaVersion) return false;
	if (row.runCount < 1) return false;
	if (row.runResult != "COMPLETE" && row.runResult != "INCOMPLETE") return false;
	if (row.seal != kSmmMetricsSeal) return false;
	return true;
}

boolean smmMetricsMapValid(SmmDailyMetricsRow [string] rows, string fileName) {
	int lines = smmMetricsNonEmptyLines(fileName);
	if (lines == 0) return false;
	if (count(rows) != lines) return false;
	foreach key, row in rows {
		if (!smmMetricsRowValid(key, row)) return false;
	}
	return true;
}

int smmMetricsRunCountSum(SmmDailyMetricsRow [string] rows) {
	int total = 0;
	foreach key, row in rows total += row.runCount;
	return total;
}

boolean smmMetricsIsNewer(SmmDailyMetricsRow [string] candidate, SmmDailyMetricsRow [string] other) {
	if (count(candidate) != count(other)) return count(candidate) > count(other);
	return smmMetricsRunCountSum(candidate) > smmMetricsRunCountSum(other);
}

SmmMetricsLoadResult smmMetricsLoad() {
	SmmMetricsLoadResult result;
	string primaryPath = smmMetricsFile();
	string backupPath = smmMetricsBackupFile();
	boolean primaryNonEmpty = smmMetricsNonEmptyLines(primaryPath) > 0;
	boolean backupNonEmpty = smmMetricsNonEmptyLines(backupPath) > 0;
	SmmDailyMetricsRow [string] primary;
	SmmDailyMetricsRow [string] backup;
	if (primaryNonEmpty) file_to_map(primaryPath, primary);
	if (backupNonEmpty) file_to_map(backupPath, backup);
	boolean validPrimary = primaryNonEmpty && smmMetricsMapValid(primary, primaryPath);
	boolean validBackup = backupNonEmpty && smmMetricsMapValid(backup, backupPath);

	if (validPrimary && validBackup) {
		if (smmMetricsIsNewer(backup, primary)) {
			result.ok = true;
			result.recoveredFromBackup = true;
			result.rows = backup;
			return result;
		}
		result.ok = true;
		result.rows = primary;
		return result;
	}
	if (validPrimary) {
		result.ok = true;
		result.rows = primary;
		return result;
	}
	if (validBackup) {
		result.ok = true;
		result.recoveredFromBackup = true;
		result.rows = backup;
		return result;
	}
	if (!primaryNonEmpty && !backupNonEmpty) {
		result.ok = true;
		return result;
	}
	result.ok = false;
	result.problem = "both primary and backup metrics ledger files are unreadable";
	return result;
}

boolean smmMetricsSaveMap(SmmDailyMetricsRow [string] rows) {
	string primaryPath = smmMetricsFile();
	string backupPath = smmMetricsBackupFile();
	if (smmMetricsTestRejectBackupWrite || !map_to_file(rows, backupPath)) return false;
	SmmDailyMetricsRow [string] checkBackup;
	file_to_map(backupPath, checkBackup);
	if (!smmMetricsMapValid(checkBackup, backupPath)) return false;

	if (smmMetricsTestRejectPrimaryWrite || !map_to_file(rows, primaryPath)) return false;
	SmmDailyMetricsRow [string] checkPrimary;
	file_to_map(primaryPath, checkPrimary);
	if (!smmMetricsMapValid(checkPrimary, primaryPath)) return false;
	return true;
}

boolean smmMetricsUpsert(SmmDailyMetricsRow row) {
	if (row.epoch == "") return false;
	SmmMetricsLoadResult loaded = smmMetricsLoad();
	if (!loaded.ok) {
		print("smmDaily: metrics ledger load failed: " + loaded.problem, "orange");
		return false;
	}
	row.schemaVersion = kSmmMetricsSchemaVersion;
	row.epoch = smmMetricsSanitizeField(row.epoch);
	row.runResult = row.runResult == "COMPLETE" ? "COMPLETE" : "INCOMPLETE";
	row.quarantinedTasks = smmMetricsSanitizeField(row.quarantinedTasks);
	row.failedTasks = smmMetricsSanitizeField(row.failedTasks);
	row.runCount = (loaded.rows contains row.epoch) ? max(0, loaded.rows[row.epoch].runCount) + 1 : 1;
	row.seal = kSmmMetricsSeal;
	if (!smmMetricsRowValid(row.epoch, row)) return false;
	loaded.rows[row.epoch] = row;
	return smmMetricsSaveMap(loaded.rows);
}

// ---------------------------------------------------------------------------
// Calibration & journal helpers

boolean smmMetricsIsBarfTourist(string encounter) {
	string low = encounter.to_lower_case();
	return low == "angry tourist" || low == "garbage tourist" || low == "horrible tourist family";
}

// Parse Barf Mountain raw Meat/turn strictly from native Barf Mountain tourist
// combats in today's session log. Wandering monsters (Embezzler, sausage
// goblin, vote monsters), noncombats, losses/flees, and other zones are
// excluded. Returns 0 when unavailable (never conflated with garboResultsMeat).
SmmMetricsBarfStats smmMetricsParseBarfLog(string log) {
	SmmMetricsBarfStats stats;
	if (log == "") return stats;
	boolean inBarf = false;
	boolean barfCombat = false;
	boolean barfWon = false;
	int combatMeat = 0;

	foreach i, raw in log.split_string("\n") {
		string line = raw.replace_string("\r", "");
		matcher loc = create_matcher("^\\[[0-9]+\\] (.+?)[ \\t]*$", line);
		if (loc.find()) {
			if (inBarf && barfCombat && barfWon) {
				stats.barfTurns += 1;
				stats.barfMeat += combatMeat;
			}
			inBarf = loc.group(1) == "Barf Mountain";
			barfCombat = false;
			barfWon = false;
			combatMeat = 0;
			continue;
		}
		matcher enc = create_matcher("^Encounter: (.+?)[ \\t]*$", line);
		if (enc.find()) {
			if (inBarf && barfCombat && barfWon) {
				stats.barfTurns += 1;
				stats.barfMeat += combatMeat;
			}
			barfCombat = inBarf && smmMetricsIsBarfTourist(enc.group(1));
			barfWon = false;
			combatMeat = 0;
			continue;
		}
		if (create_matcher("^(?:buy|use|cast|equip|put|send|trade|eat|drink|chew|autosell|sell|create|cook|mix|smith|pull) ", line).find()) {
			if (inBarf && barfCombat && barfWon) {
				stats.barfTurns += 1;
				stats.barfMeat += combatMeat;
			}
			barfCombat = false;
			barfWon = false;
			combatMeat = 0;
			continue;
		}
		if (!inBarf || !barfCombat) continue;
		if (create_matcher("^Round [0-9]+: .+ wins the fight![ \\t]*$", line).find()) {
			barfWon = true;
			continue;
		}
		matcher meat = create_matcher("^You gain ([0-9,]+) Meat\\.?[ \\t]*$", line);
		if (meat.find()) {
			combatMeat += meat.group(1).to_int();
		}
	}
	if (inBarf && barfCombat && barfWon) {
		stats.barfTurns += 1;
		stats.barfMeat += combatMeat;
	}
	if (stats.barfTurns > 0) {
		stats.barfRawMeatPerTurn = round(stats.barfMeat.to_float() / stats.barfTurns.to_float());
	}
	return stats;
}

int smmMetricsJournalTurnsTotal(string epoch, int currentTurns) {
	int first = -1;
	int latest = -1;
	foreach seq, line in smmDJournal {
		if (line.epoch != epoch) continue;
		if (first < 0 || line.turns < first) first = line.turns;
		if (line.turns > latest) latest = line.turns;
	}
	if (first < 0) return 0;
	int endTurns = currentTurns > latest ? currentTurns : latest;
	return max(0, endTurns - first);
}

int smmMetricsJournalTaskTurns(string epoch, string taskId, boolean prefixMatch) {
	int total = 0;
	boolean [string] open;
	int [string] beginTurns;
	foreach seq, line in smmDJournal {
		if (line.epoch != epoch) continue;
		boolean matches = prefixMatch
			? (line.task == taskId || line.task.starts_with(taskId + "."))
			: (line.task == taskId);
		if (!matches) continue;
		if (line.event == "BEGIN") {
			open[line.task] = true;
			beginTurns[line.task] = line.turns;
		} else if (line.event == "END" && open[line.task]) {
			total += max(0, line.turns - beginTurns[line.task]);
			open[line.task] = false;
		}
	}
	return total;
}

int smmMetricsForcedNCUsed() {
	int total = max(0, smmDGet("_spikolodonSpikeUses").to_int())
		+ max(0, smmDGet("_mcHugeLargeAvalancheUses").to_int())
		+ max(0, smmDGet("_aprilBandTubaUses").to_int())
		+ max(0, smmDGet("_alliedRadioDropsUsed").to_int())
		+ max(0, smmDGet("_cinchUsed").to_int()) / 60;
	if (smmDGet("_claraBellUsed").to_boolean()) total += 1;
	if (smmDGet("_freePillKeeperUsed").to_boolean()) total += 1;
	return total;
}

int smmMetricsLeprecondoCount(string discovered) {
	if (discovered == "") return 0;
	int pieces = 0;
	foreach i, part in discovered.split_string(",") {
		string clean = part.replace_string(" ", "");
		if (clean != "" && is_integer(clean) && clean.to_int() > 0) pieces += 1;
	}
	return pieces;
}

int smmMetricsRiftYieldEst() {
	int primary = max(0, smmDGet("smm.forcedNC.riftValue").to_int());
	if (primary > 0) return primary;
	return max(0, smmDGet("smm.forcedNC.shadowValue").to_int());
}

int smmMetricsCStarPlacePrice() {
	int place = max(0, smmDGet("smm.museum.placePrice").to_int());
	if (place > 0) return place;
	return max(0, smmDGet("smm.museum.placePriceEstimate").to_int());
}

string smmMetricsTaskList(string epoch, boolean quarantinedOnly) {
	buffer out;
	foreach i, t in smmDTasks {
		boolean isFailed = smmDGet("_smm.daily.failed." + t.id) == epoch;
		boolean hasError = smmDGet("_smm.daily.error." + t.id) != "";
		boolean include = quarantinedOnly
			? (isFailed && !smmDIsCriticalTask(t))
			: (isFailed || hasError);
		if (!include) continue;
		if (out.length() > 0) out.append(",");
		out.append(t.id);
	}
	return out.to_string();
}

SmmDailyMetricsRow smmMetricsBuild(
		string epoch,
		string runResult,
		int endMeat,
		int shopReceipts,
		int allowanceRemaining,
		int museumDeltaCopies,
		int museumVerifiedRanks,
		string sessionLog,
		int currentTurns) {
	SmmDailyMetricsRow row;
	row.schemaVersion = kSmmMetricsSchemaVersion;
	row.epoch = epoch;
	row.runCount = 1;
	row.runResult = runResult == "COMPLETE" ? "COMPLETE" : "INCOMPLETE";
	row.quarantinedTasks = smmMetricsTaskList(epoch, true);
	row.failedTasks = smmMetricsTaskList(epoch, false);

	// Turns
	row.turnsTotal = smmMetricsJournalTurnsTotal(epoch, currentTurns);
	row.turnsMuseum = max(0, smmDMuseumTurnsUsed());
	row.turnsCompletion = max(0, smmDGet("_smm.completion.turnsUsed").to_int());
	row.turnsForcedNC = smmMetricsJournalTaskTurns(epoch, "forced.nc", false);
	int garboJournalTurns = smmMetricsJournalTaskTurns(epoch, "garbo", false)
		+ smmMetricsJournalTaskTurns(epoch, "garbo.final", false);
	int garboPrefTurns = max(0, smmDGet("garboResultsTurns").to_int());
	row.turnsGarbo = max(garboJournalTurns, garboPrefTurns);
	row.turnsOverdrunk = smmMetricsJournalTaskTurns(epoch, "goodnight.adv", true);

	// Cash & D4 Spend
	string startPref = smmDGet("_smm.spend.startMeat");
	row.startMeat = startPref.to_int();
	row.endMeat = endMeat;
	row.collectionSpent = max(0, smmDGet("_smm.spend.spent").to_int());
	row.netMeat = startPref != "" ? (row.endMeat + row.collectionSpent - row.startMeat) : 0;
	row.shopReceipts = max(0, shopReceipts);
	row.garboSpend = max(0, smmDGet("_smm.spend.garbo").to_int());
	row.dietBought = max(0, smmDGet("_smm.diet.bought").to_int());
	int dietSpent = max(0, smmDGet("_smm.diet.spent").to_int());
	row.dietNonMall = max(0, dietSpent - row.dietBought);
	row.nonGarboOperating = max(0, smmDGet("_smm.spend.operating").to_int());
	row.allowanceRemaining = max(0, allowanceRemaining);

	// Calibration Signals
	int garboMeat = max(0, smmDGet("garboResultsMeat").to_int());
	row.garboTotalMeatPerTurn = garboPrefTurns > 0 ? round(garboMeat.to_float() / garboPrefTurns.to_float()) : 0;
	SmmMetricsBarfStats barf = smmMetricsParseBarfLog(sessionLog);
	row.barfRawMeatPerTurn = barf.barfRawMeatPerTurn;
	row.barfTurns = barf.barfTurns;
	row.swordKills = max(0, smmDGet("_swordOfSWordsKills").to_int());
	row.saberUses = max(0, smmDGet("_saberForceUses").to_int());
	row.forcedNCUsed = smmMetricsForcedNCUsed();
	row.riftYieldEst = smmMetricsRiftYieldEst();
	row.heartstoneLetters = length(smmDGet("heartstoneLetters"));
	row.leprecondoPieces = smmMetricsLeprecondoCount(smmDGet("leprecondoDiscovered"));
	row.locketNew = max(0, smmDGet("_smm.completion.newMonsters").to_int());
	row.museumDeltaCopies = max(0, museumDeltaCopies);
	row.museumVerifiedRanks = max(0, museumVerifiedRanks);
	row.cStarPlacePrice = smmMetricsCStarPlacePrice();
	row.seal = kSmmMetricsSeal;
	return row;
}
