// smmDailyMetrics: versioned atomic daily metrics ledger (schema v1).
// See docs/maximize-daily-goals-plan.md (§5.3).
//
// Zero-import pure leaf module: owns the versioned TSV schema, atomic dual-file
// (-backup.txt + primary) load/upsert with corruption recovery, TSV delimiter
// sanitization, and pure session-log Barf Mountain / garbo calibration math.

int kSmmDailyMetricsSchemaVersion = 1;
// 1 map key (epoch) + 35 record fields = 36 tab-separated columns (35 tabs).
int kSmmDailyMetricsTabCount = 35;

string smmDailyMetricsFileOverride; // offline tests only
boolean smmDailyMetricsTestRejectWrite; // offline tests only
boolean smmDailyMetricsTestRejectPrimaryWrite; // offline tests only

record SmmDailyMetricsRow {
	// Status
	int schemaVersion;
	string epoch;
	int runCount;
	string runResult;
	string quarantinedTasks;
	string failedTasks;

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

	// Calibration
	float garboTotalMeatPerTurn;
	float barfRawMeatPerTurn;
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
};

record SmmBarfSample {
	int turns;
	int rawMeat;
	float rawMeatPerTurn;
};

// ---------------------------------------------------------------------------
// Versioned filenames

string smmDailyMetricsFile(int playerId) {
	if (smmDailyMetricsFileOverride != "") return smmDailyMetricsFileOverride;
	return "smm-daily-metrics-v1-" + playerId + ".txt";
}

string smmDailyMetricsFile() {
	return smmDailyMetricsFile(my_id().to_int());
}

string smmDailyMetricsBackupFile(int playerId) {
	string fileName = smmDailyMetricsFile(playerId);
	if (fileName.ends_with(".txt")) return fileName.substring(0, length(fileName) - 4) + "-backup.txt";
	return fileName + "-backup.txt";
}

string smmDailyMetricsBackupFile() {
	return smmDailyMetricsBackupFile(my_id().to_int());
}

// ---------------------------------------------------------------------------
// TSV sanitization, copying & validation

string smmDailyMetricsSanitize(string text) {
	if (text == "") return "";
	string clean = text.replace_string("\t", " ");
	clean = clean.replace_string("\r", " ");
	clean = clean.replace_string("\n", " ");
	return clean;
}

SmmDailyMetricsRow smmDailyMetricsCopy(SmmDailyMetricsRow src) {
	SmmDailyMetricsRow copy;
	copy.schemaVersion = src.schemaVersion;
	copy.epoch = src.epoch;
	copy.runCount = src.runCount;
	copy.runResult = src.runResult;
	copy.quarantinedTasks = src.quarantinedTasks;
	copy.failedTasks = src.failedTasks;

	copy.turnsTotal = src.turnsTotal;
	copy.turnsMuseum = src.turnsMuseum;
	copy.turnsCompletion = src.turnsCompletion;
	copy.turnsForcedNC = src.turnsForcedNC;
	copy.turnsGarbo = src.turnsGarbo;
	copy.turnsOverdrunk = src.turnsOverdrunk;

	copy.startMeat = src.startMeat;
	copy.endMeat = src.endMeat;
	copy.netMeat = src.netMeat;
	copy.shopReceipts = src.shopReceipts;
	copy.garboSpend = src.garboSpend;
	copy.dietBought = src.dietBought;
	copy.dietNonMall = src.dietNonMall;
	copy.nonGarboOperating = src.nonGarboOperating;
	copy.collectionSpent = src.collectionSpent;
	copy.allowanceRemaining = src.allowanceRemaining;

	copy.garboTotalMeatPerTurn = src.garboTotalMeatPerTurn;
	copy.barfRawMeatPerTurn = src.barfRawMeatPerTurn;
	copy.barfTurns = src.barfTurns;
	copy.swordKills = src.swordKills;
	copy.saberUses = src.saberUses;
	copy.forcedNCUsed = src.forcedNCUsed;
	copy.riftYieldEst = src.riftYieldEst;
	copy.heartstoneLetters = src.heartstoneLetters;
	copy.leprecondoPieces = src.leprecondoPieces;
	copy.locketNew = src.locketNew;
	copy.museumDeltaCopies = src.museumDeltaCopies;
	copy.museumVerifiedRanks = src.museumVerifiedRanks;
	copy.cStarPlacePrice = src.cStarPlacePrice;
	return copy;
}

SmmDailyMetricsRow smmDailyMetricsSanitizeRow(SmmDailyMetricsRow src) {
	SmmDailyMetricsRow clean = smmDailyMetricsCopy(src);
	clean.epoch = smmDailyMetricsSanitize(clean.epoch);
	clean.runResult = smmDailyMetricsSanitize(clean.runResult);
	clean.quarantinedTasks = smmDailyMetricsSanitize(clean.quarantinedTasks);
	clean.failedTasks = smmDailyMetricsSanitize(clean.failedTasks);
	return clean;
}

boolean smmDailyMetricsIsBlank(string text) {
	return text == "" || create_matcher("^[ \\t\\r\\n]*$", text).find();
}

boolean smmDailyMetricsRowValid(string key, SmmDailyMetricsRow row) {
	if (key == "" || row.epoch == "" || key != row.epoch) return false;
	if (smmDailyMetricsIsBlank(row.epoch)) return false;
	if (row.schemaVersion != kSmmDailyMetricsSchemaVersion) return false;
	if (row.runCount < 1) return false;
	return true;
}

// Strict structural + schema validation before trusting file_to_map(): catches
// truncated TSV rows (including mid-value truncation missing the terminating
// newline), wrong column counts, empty trailing columns, and wrong
// schemaVersion values that file_to_map() would otherwise silently default-fill.
boolean smmDailyMetricsReadFile(string fileName, SmmDailyMetricsRow [string] out) {
	clear(out);
	string raw = file_to_buffer(fileName).to_string();
	if (raw == "" || !raw.ends_with("\n")) return false;
	int expectedRows = 0;
	foreach i, line in raw.split_string("\n") {
		if (line.ends_with("\r")) line = line.substring(0, length(line) - 1);
		if (line == "") continue;
		int tabs = length(line) - length(line.replace_string("\t", ""));
		if (tabs != kSmmDailyMetricsTabCount) return false;
		if (!create_matcher("\\t-?[0-9]+$", line).find()) return false;
		expectedRows += 1;
	}
	if (expectedRows == 0) return false;
	if (!file_to_map(fileName, out) || count(out) != expectedRows) {
		clear(out);
		return false;
	}
	foreach key, row in out {
		if (!smmDailyMetricsRowValid(key, row)) {
			clear(out);
			return false;
		}
	}
	return true;
}

int smmDailyMetricsTotalRuns(SmmDailyMetricsRow [string] rows) {
	int total = 0;
	foreach key, row in rows total += row.runCount;
	return total;
}

boolean smmDailyMetricsBackupNewer(
		boolean primaryOk, SmmDailyMetricsRow [string] primary,
		boolean backupOk, SmmDailyMetricsRow [string] backup) {
	if (!backupOk) return false;
	if (!primaryOk) return true;
	return count(backup) > count(primary)
		|| (count(backup) == count(primary) && smmDailyMetricsTotalRuns(backup) > smmDailyMetricsTotalRuns(primary));
}

boolean smmDailyMetricsWriteAndVerify(SmmDailyMetricsRow [string] ledger, string fileName, boolean rejectWrite) {
	if (rejectWrite) return false;
	if (!map_to_file(ledger, fileName)) return false;
	SmmDailyMetricsRow [string] verified;
	if (!smmDailyMetricsReadFile(fileName, verified) || count(verified) != count(ledger)) return false;
	return true;
}

// ---------------------------------------------------------------------------
// Atomic dual-file load & idempotent epoch upsert

SmmDailyMetricsRow [string] smmDailyMetricsLoad(int playerId) {
	SmmDailyMetricsRow [string] primary;
	SmmDailyMetricsRow [string] backup;
	boolean primaryOk = smmDailyMetricsReadFile(smmDailyMetricsFile(playerId), primary);
	boolean backupOk = smmDailyMetricsReadFile(smmDailyMetricsBackupFile(playerId), backup);
	if (smmDailyMetricsBackupNewer(primaryOk, primary, backupOk, backup)) return backup;
	if (primaryOk) return primary;
	SmmDailyMetricsRow [string] empty;
	return empty;
}

SmmDailyMetricsRow [string] smmDailyMetricsLoad() {
	return smmDailyMetricsLoad(my_id().to_int());
}

boolean smmDailyMetricsUpsert(SmmDailyMetricsRow row, int playerId) {
	SmmDailyMetricsRow saved = smmDailyMetricsSanitizeRow(row);
	if (smmDailyMetricsIsBlank(saved.epoch)) return false;
	if (saved.schemaVersion == 0) saved.schemaVersion = kSmmDailyMetricsSchemaVersion;
	if (saved.schemaVersion != kSmmDailyMetricsSchemaVersion) return false;

	string primaryPath = smmDailyMetricsFile(playerId);
	string backupPath = smmDailyMetricsBackupFile(playerId);
	SmmDailyMetricsRow [string] primary;
	SmmDailyMetricsRow [string] backup;
	boolean primaryOk = smmDailyMetricsReadFile(primaryPath, primary);
	boolean backupOk = smmDailyMetricsReadFile(backupPath, backup);
	boolean backupNewer = smmDailyMetricsBackupNewer(primaryOk, primary, backupOk, backup);
	SmmDailyMetricsRow [string] ledger;
	if (backupNewer) ledger = backup;
	else if (primaryOk) ledger = primary;

	// Refuse to clobber non-empty unreadable/incompatible files when neither copy is valid.
	if (!primaryOk && !backupOk && (file_to_buffer(primaryPath).length() > 0 || file_to_buffer(backupPath).length() > 0)) {
		print("smmDailyMetrics: refusing to overwrite unreadable or incompatible metrics ledger " + primaryPath, "orange");
		return false;
	}

	if (ledger contains saved.epoch) {
		saved.runCount = max(1, ledger[saved.epoch].runCount) + 1;
	} else {
		saved.runCount = 1;
	}
	ledger[saved.epoch] = saved;

	// Never overwrite the sole valid/newer copy before the other copy is written
	// and read-back validated.
	if (backupNewer) {
		if (!smmDailyMetricsWriteAndVerify(ledger, primaryPath, smmDailyMetricsTestRejectPrimaryWrite)) return false;
		if (!smmDailyMetricsWriteAndVerify(ledger, backupPath, smmDailyMetricsTestRejectWrite)) return false;
		return true;
	}
	if (!smmDailyMetricsWriteAndVerify(ledger, backupPath, smmDailyMetricsTestRejectWrite)) return false;
	if (!smmDailyMetricsWriteAndVerify(ledger, primaryPath, smmDailyMetricsTestRejectPrimaryWrite)) return false;
	return true;
}

boolean smmDailyMetricsUpsert(SmmDailyMetricsRow row) {
	return smmDailyMetricsUpsert(row, my_id().to_int());
}

// ---------------------------------------------------------------------------
// Pure calibration parsers & helpers

// Parses strictly Barf Mountain encounter blocks from a KoLmafia session log:
//   [12345] Barf Mountain
//   ...
//   You gain 4,592 Meat
// Ends each Barf block at the next encounter header (^[N] ...) or blank line,
// counting distinct turn numbers so 0-turn free fights do not inflate paid Barf
// turns (matching tools/measure_turn_value.py). Never counts non-Barf zones or
// post-combat wallet/item Meat gains separated by a blank line.
SmmBarfSample smmDailyMetricsParseBarf(string sessionLog) {
	SmmBarfSample sample;
	if (sessionLog == "") return sample;
	boolean inBarf = false;
	boolean [int] seenTurns;
	foreach i, rawLine in sessionLog.split_string("\n") {
		string line = rawLine.ends_with("\r") ? rawLine.substring(0, length(rawLine) - 1) : rawLine;
		if (create_matcher("^[ \\t]*$", line).find()) {
			inBarf = false;
			continue;
		}
		matcher header = create_matcher("^\\[([0-9]+)\\][ \\t]+(.+?)[ \\t]*$", line);
		if (header.find()) {
			if (group(header, 2) == "Barf Mountain") {
				inBarf = true;
				seenTurns[group(header, 1).to_int()] = true;
			} else {
				inBarf = false;
			}
			continue;
		}
		if (!inBarf) continue;
		matcher gain = create_matcher("^You gain ([0-9,]+) Meat\\.?[ \\t]*$", line);
		if (gain.find()) {
			int amount = group(gain, 1).to_int();
			if (amount > 0) sample.rawMeat += amount;
		}
	}
	sample.turns = count(seenTurns);
	sample.rawMeatPerTurn = sample.turns > 0 ? to_float(sample.rawMeat) / to_float(sample.turns) : 0.0;
	return sample;
}

float smmDailyMetricsGarboMeatPerTurn(int meat, int turns) {
	return turns > 0 ? to_float(meat) / to_float(turns) : 0.0;
}

// Store-excluded raw Meat telemetry across all adventuring encounters in a
// session log. Strictly excludes mall shop receipts, autosell, wallet/item
// Meat gains outside encounter blocks, and Meat transfers.
record SmmRawMeatSummary {
	int totalRawMeat;
	int totalEncounterTurns;
	int barfRawMeat;
	int barfTurns;
	int yachtzeeRawMeat;
	int yachtzeeTurns;
	int embezzlerRawMeat;
	int embezzlerFights;
	float rawMeatPerTurn;
	float barfRawMeatPerTurn;
	float yachtzeeMeatPerTurn;
};

SmmRawMeatSummary smmDailyMetricsParseRawMeat(string sessionLog) {
	SmmRawMeatSummary s;
	if (sessionLog == "") return s;
	boolean hasHeader = false;
	boolean confirmedEncounter = false;
	int currentTurn = -1;
	int lastTurn = -1;
	int runSegment = 0;
	string currentZone = "";
	boolean inEmbezzler = false;
	boolean inYachtzee = false;
	boolean [string] seenAll;
	boolean [string] seenBarf;
	boolean [string] seenYachtzee;
	foreach i, rawLine in sessionLog.split_string("\n") {
		string line = rawLine.ends_with("\r") ? rawLine.substring(0, length(rawLine) - 1) : rawLine;
		if (line.starts_with("Ascend as a ") || line.starts_with("Beginning New Ascension") || line.starts_with("Welcome to Valhalla!")) {
			runSegment += 1;
			lastTurn = -1;
			hasHeader = false;
			confirmedEncounter = false;
			currentTurn = -1;
			currentZone = "";
			inEmbezzler = false;
			inYachtzee = false;
			continue;
		}
		if (create_matcher("^[ \\t]*$", line).find()) {
			hasHeader = false;
			confirmedEncounter = false;
			currentTurn = -1;
			currentZone = "";
			inEmbezzler = false;
			inYachtzee = false;
			continue;
		}
		matcher header = create_matcher("^\\[([0-9]+)\\][ \\t]+(.+?)[ \\t]*$", line);
		if (header.find()) {
			currentTurn = group(header, 1).to_int();
			if (currentTurn == 1 && lastTurn > 1) runSegment += 1;
			lastTurn = currentTurn;
			currentZone = group(header, 2);
			hasHeader = true;
			confirmedEncounter = false;
			inEmbezzler = false;
			inYachtzee = false;
			continue;
		}
		if (!hasHeader) continue;
		matcher enc = create_matcher("^Encounter:[ \\t]+(.+?)[ \\t]*$", line);
		if (enc.find()) {
			string encName = to_lower_case(group(enc, 1));
			string turnKey = runSegment + ":" + currentTurn;
			inEmbezzler = false;
			inYachtzee = false;
			if (!confirmedEncounter) {
				confirmedEncounter = true;
				seenAll[turnKey] = true;
				if (currentZone == "Barf Mountain") seenBarf[turnKey] = true;
			}
			if (currentZone == "The Sunken Party Yacht" && encName == "yachtzee!") {
				inYachtzee = true;
				seenYachtzee[turnKey] = true;
			}
			if (encName == "knob goblin embezzler") {
				inEmbezzler = true;
				s.embezzlerFights += 1;
			}
			continue;
		}
		if (!confirmedEncounter) continue;
		if (create_matcher("^(use |autosell:|Mall sale:|cast |eat |drink |chew |buy |pull |closet |storage |trade |> )", line).find()) {
			hasHeader = false;
			confirmedEncounter = false;
			currentTurn = -1;
			currentZone = "";
			inEmbezzler = false;
			inYachtzee = false;
			continue;
		}
		matcher gain = create_matcher("^You gain ([0-9,]+) Meat\\.?[ \\t]*$", line);
		if (gain.find()) {
			int amount = group(gain, 1).to_int();
			if (amount > 0) {
				s.totalRawMeat += amount;
				if (currentZone == "Barf Mountain") s.barfRawMeat += amount;
				if (inYachtzee) s.yachtzeeRawMeat += amount;
				if (inEmbezzler) s.embezzlerRawMeat += amount;
			}
		}
	}
	s.totalEncounterTurns = count(seenAll);
	s.barfTurns = count(seenBarf);
	s.yachtzeeTurns = count(seenYachtzee);
	s.rawMeatPerTurn = s.totalEncounterTurns > 0 ? to_float(s.totalRawMeat) / to_float(s.totalEncounterTurns) : 0.0;
	s.barfRawMeatPerTurn = s.barfTurns > 0 ? to_float(s.barfRawMeat) / to_float(s.barfTurns) : 0.0;
	s.yachtzeeMeatPerTurn = s.yachtzeeTurns > 0 ? to_float(s.yachtzeeRawMeat) / to_float(s.yachtzeeTurns) : 0.0;
	return s;
}

string smmDailyMetricsFormatMeatSummary(SmmRawMeatSummary s) {
	string line = "Meat efficiency (store-excluded): " + to_string(s.totalRawMeat, "%,d")
		+ " raw Meat across " + s.totalEncounterTurns + " turns (" + to_string(round(s.rawMeatPerTurn), "%,d") + "/turn)";
	if (s.barfTurns > 0)
		line += "; Barf " + to_string(s.barfRawMeat, "%,d") + " / " + s.barfTurns + " (" + to_string(round(s.barfRawMeatPerTurn), "%,d") + "/turn)";
	if (s.yachtzeeTurns > 0)
		line += "; Yachtzee " + to_string(s.yachtzeeRawMeat, "%,d") + " / " + s.yachtzeeTurns + " (" + to_string(round(s.yachtzeeMeatPerTurn), "%,d") + "/turn)";
	if (s.embezzlerFights > 0)
		line += "; Embezzlers " + to_string(s.embezzlerRawMeat, "%,d") + " / " + s.embezzlerFights;
	return line;
}
