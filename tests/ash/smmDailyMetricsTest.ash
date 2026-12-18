// Offline unit tests for scripts/smmDailyMetrics.ash. Runs logged out in KoLmafia.

import <smmDailyMetrics.ash>

int checks;
int failures;

void check(boolean ok, string what) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL smmDailyMetricsTest: " + what, "red");
	}
}

boolean approxEqual(float a, float b, float eps) {
	float diff = a - b;
	if (diff < 0.0) diff = -diff;
	return diff <= eps;
}

void clearFile(string fileName) {
	buffer empty;
	buffer_to_file(empty, fileName);
}

void resetFixture(string name) {
	smmDailyMetricsFileOverride = name;
	smmDailyMetricsTestRejectWrite = false;
	smmDailyMetricsTestRejectPrimaryWrite = false;
	clearFile(smmDailyMetricsFile(42));
	clearFile(smmDailyMetricsBackupFile(42));
}

SmmDailyMetricsRow sampleRow(string epoch, string result, int endMeat) {
	SmmDailyMetricsRow r;
	r.schemaVersion = 1;
	r.epoch = epoch;
	r.runResult = result;
	r.quarantinedTasks = "bounty";
	r.failedTasks = "";
	r.turnsTotal = 310;
	r.turnsMuseum = 40;
	r.turnsCompletion = 12;
	r.turnsForcedNC = 5;
	r.turnsGarbo = 240;
	r.turnsOverdrunk = 13;
	r.startMeat = 1000000;
	r.endMeat = endMeat;
	r.netMeat = endMeat - 1000000;
	r.shopReceipts = 150000;
	r.garboSpend = 320000;
	r.dietBought = 45000;
	r.dietNonMall = 12000;
	r.nonGarboOperating = 8000;
	r.collectionSpent = 400000;
	r.allowanceRemaining = 25000;
	r.garboTotalMeatPerTurn = 5125.5;
	r.barfRawMeatPerTurn = 4592.25;
	r.barfTurns = 220;
	r.swordKills = 100;
	r.saberUses = 5;
	r.forcedNCUsed = 14;
	r.riftYieldEst = 15500;
	r.heartstoneLetters = 2;
	r.leprecondoPieces = 1;
	r.locketNew = 3;
	r.museumDeltaCopies = 19;
	r.museumVerifiedRanks = 4;
	r.cStarPlacePrice = 62000;
	return r;
}

void testFilenames() {
	smmDailyMetricsFileOverride = "";
	check(smmDailyMetricsFile(123456) == "smm-daily-metrics-v1-123456.txt",
		"versioned primary filename includes -v1- and playerId");
	check(smmDailyMetricsBackupFile(123456) == "smm-daily-metrics-v1-123456-backup.txt",
		"versioned backup filename includes -v1- and -backup.txt");

	smmDailyMetricsFileOverride = "smm-daily-test-metrics-override.txt";
	check(smmDailyMetricsFile(123456) == "smm-daily-test-metrics-override.txt",
		"override replaces primary filename");
	check(smmDailyMetricsBackupFile(123456) == "smm-daily-test-metrics-override-backup.txt",
		"override derives matching -backup.txt filename");

	smmDailyMetricsFileOverride = "smm-daily-test-metrics-nosuffix";
	check(smmDailyMetricsBackupFile(123456) == "smm-daily-test-metrics-nosuffix-backup.txt",
		"override without .txt suffix still derives -backup.txt");
	smmDailyMetricsFileOverride = "";
}

void testSanitize() {
	check(smmDailyMetricsSanitize("") == "", "sanitize keeps empty string empty");
	check(smmDailyMetricsSanitize("clean value") == "clean value", "sanitize keeps clean strings unchanged");
	check(smmDailyMetricsSanitize("a\tb\rc\nd\r\ne") == "a b c d  e",
		"sanitize replaces tabs, CR, and LF with spaces");

	resetFixture("smm-daily-test-metrics-sanitize.txt");
	SmmDailyMetricsRow dirty = sampleRow("2026-12-11:5:42", "COMPLETE\twith\r\nbreaks", 2200000);
	dirty.quarantinedTasks = "nep\tpirate";
	dirty.failedTasks = "line1\nline2\rline3";
	check(smmDailyMetricsUpsert(dirty, 42), "upsert with TSV delimiters in string fields succeeds");

	SmmDailyMetricsRow [string] loaded = smmDailyMetricsLoad(42);
	check(count(loaded) == 1, "sanitized ledger loads cleanly without shifting TSV columns");
	check(loaded["2026-12-11:5:42"].runResult == "COMPLETE with  breaks",
		"runResult tabs/CR/LF are sanitized before writing");
	check(loaded["2026-12-11:5:42"].quarantinedTasks == "nep pirate",
		"quarantinedTasks tabs are sanitized before writing");
	check(loaded["2026-12-11:5:42"].failedTasks == "line1 line2 line3",
		"failedTasks CR/LF are sanitized before writing");
	check(loaded["2026-12-11:5:42"].cStarPlacePrice == 62000,
		"trailing numeric column stays intact after string sanitization");
	resetFixture("smm-daily-test-metrics-sanitize.txt");
}

void testUpsertAndMultiDayRetention() {
	resetFixture("smm-daily-test-metrics-upsert.txt");

	// Empty initial ledger loads cleanly with zero rows.
	SmmDailyMetricsRow [string] initial = smmDailyMetricsLoad(42);
	check(count(initial) == 0, "empty ledger loads as zero rows");

	// Day 1 first upsert (even if schemaVersion left 0, normalized to 1).
	SmmDailyMetricsRow day1 = sampleRow("2026-12-11:5:42", "COMPLETE", 2100000);
	day1.schemaVersion = 0;
	check(smmDailyMetricsUpsert(day1, 42), "first upsert for day 1 succeeds");
	SmmDailyMetricsRow [string] after1 = smmDailyMetricsLoad(42);
	check(count(after1) == 1, "day 1 ledger has 1 row");
	check(after1["2026-12-11:5:42"].schemaVersion == 1, "schemaVersion normalizes to 1");
	check(after1["2026-12-11:5:42"].runCount == 1, "first upsert sets runCount = 1");
	check(after1["2026-12-11:5:42"].endMeat == 2100000, "first upsert persists endMeat");
	check(approxEqual(after1["2026-12-11:5:42"].barfRawMeatPerTurn, 4592.25, 0.001),
		"first upsert persists float barfRawMeatPerTurn");

	// Idempotent rerun on same epoch increments runCount 1 -> 2 -> 3 without duplicating rows.
	SmmDailyMetricsRow day1Rerun = sampleRow("2026-12-11:5:42", "COMPLETE", 2150000);
	check(smmDailyMetricsUpsert(day1Rerun, 42), "second upsert for day 1 succeeds");
	SmmDailyMetricsRow [string] after2 = smmDailyMetricsLoad(42);
	check(count(after2) == 1, "same-epoch upsert does not duplicate keys");
	check(after2["2026-12-11:5:42"].runCount == 2, "second same-epoch upsert increments runCount to 2");
	check(after2["2026-12-11:5:42"].endMeat == 2150000, "second same-epoch upsert updates row values");

	check(smmDailyMetricsUpsert(day1Rerun, 42), "third upsert for day 1 succeeds");
	SmmDailyMetricsRow [string] after3 = smmDailyMetricsLoad(42);
	check(count(after3) == 1 && after3["2026-12-11:5:42"].runCount == 3,
		"third same-epoch upsert increments runCount to 3");

	// Day 2 upsert preserves Day 1 and starts Day 2 at runCount = 1.
	SmmDailyMetricsRow day2 = sampleRow("2026-12-12:5:42", "INCOMPLETE", 1900000);
	day2.turnsGarbo = 180;
	day2.cStarPlacePrice = 75000;
	check(smmDailyMetricsUpsert(day2, 42), "day 2 upsert succeeds");
	SmmDailyMetricsRow [string] both = smmDailyMetricsLoad(42);
	check(count(both) == 2, "multi-day ledger retains both epochs");
	check(both["2026-12-11:5:42"].runCount == 3 && both["2026-12-11:5:42"].endMeat == 2150000,
		"day 1 row is preserved intact after day 2 upsert");
	check(both["2026-12-12:5:42"].runCount == 1 && both["2026-12-12:5:42"].turnsGarbo == 180
		&& both["2026-12-12:5:42"].cStarPlacePrice == 75000,
		"day 2 row starts at runCount 1 with its own fields");

	resetFixture("smm-daily-test-metrics-upsert.txt");
}

void testAtomicBackupRecoveryAndWriteFailures() {
	resetFixture("smm-daily-test-metrics-recovery.txt");

	check(smmDailyMetricsUpsert(sampleRow("2026-12-11:5:42", "COMPLETE", 2100000), 42), "seed day 1");
	check(smmDailyMetricsUpsert(sampleRow("2026-12-12:5:42", "COMPLETE", 2300000), 42), "seed day 2");

	// 1. Corrupt/truncated primary file recovers from -backup.txt.
	buffer corrupt;
	corrupt.append("2026-12-11:5:42\t1\t2026-12-11:5:42\t1\tTRUNCATED");
	buffer_to_file(corrupt, smmDailyMetricsFile(42));
	SmmDailyMetricsRow [string] recovered = smmDailyMetricsLoad(42);
	check(count(recovered) == 2 && recovered["2026-12-12:5:42"].endMeat == 2300000,
		"corrupt truncated primary recovers full ledger from -backup.txt");

	// 2. Empty (0-byte) primary recovers from -backup.txt.
	clearFile(smmDailyMetricsFile(42));
	recovered = smmDailyMetricsLoad(42);
	check(count(recovered) == 2 && recovered["2026-12-11:5:42"].endMeat == 2100000,
		"empty primary recovers full ledger from -backup.txt");

	// 3. Primary truncated right after final tab (empty last column) recovers from -backup.txt.
	string backupText = file_to_buffer(smmDailyMetricsBackupFile(42)).to_string();
	string [int] lines = backupText.split_string("\n");
	string truncatedLast = replace_string(lines[0], "\t62000", "\t");
	buffer badTail;
	badTail.append(truncatedLast + "\n");
	buffer_to_file(badTail, smmDailyMetricsFile(42));
	recovered = smmDailyMetricsLoad(42);
	check(count(recovered) == 2 && recovered["2026-12-12:5:42"].cStarPlacePrice == 62000,
		"missing trailing integer column triggers recovery from -backup.txt");

	// 4. Subsequent upsert repairs primary from recovered backup state.
	check(smmDailyMetricsUpsert(sampleRow("2026-12-12:5:42", "COMPLETE", 2350000), 42),
		"upsert after primary corruption repairs primary");
	SmmDailyMetricsRow [string] primaryOnly;
	check(smmDailyMetricsReadFile(smmDailyMetricsFile(42), primaryOnly)
		&& count(primaryOnly) == 2 && primaryOnly["2026-12-12:5:42"].runCount == 2,
		"repaired primary is valid and preserves incremented runCount");

	// 5. Write failure returns false without silently dropping/losing prior data.
	smmDailyMetricsTestRejectWrite = true;
	check(!smmDailyMetricsUpsert(sampleRow("2026-12-13:5:42", "COMPLETE", 2400000), 42),
		"rejected write returns false");
	smmDailyMetricsTestRejectWrite = false;
	check(count(smmDailyMetricsLoad(42)) == 2, "rejected write leaves existing ledger intact");

	// 6. Mid-write failure (backup written, primary write fails) returns false and backup wins on load.
	smmDailyMetricsTestRejectPrimaryWrite = true;
	check(!smmDailyMetricsUpsert(sampleRow("2026-12-13:5:42", "COMPLETE", 2500000), 42),
		"primary-only write failure returns false");
	smmDailyMetricsTestRejectPrimaryWrite = false;
	SmmDailyMetricsRow [string] afterPartial = smmDailyMetricsLoad(42);
	check(count(afterPartial) == 3 && afterPartial["2026-12-13:5:42"].endMeat == 2500000,
		"newer backup written before primary failure is recovered on load");

	// 7. When backup is newer (or the sole valid copy), a failed primary repair
	// never overwrites the intact backup copy.
	smmDailyMetricsTestRejectPrimaryWrite = true;
	check(!smmDailyMetricsUpsert(sampleRow("2026-12-14:5:42", "COMPLETE", 2600000), 42),
		"upsert repairs primary first when backup is newer, returning false if primary write fails");
	smmDailyMetricsTestRejectPrimaryWrite = false;
	SmmDailyMetricsRow [string] backupStillIntact;
	check(smmDailyMetricsReadFile(smmDailyMetricsBackupFile(42), backupStillIntact)
		&& count(backupStillIntact) == 3 && backupStillIntact["2026-12-13:5:42"].endMeat == 2500000
		&& !(backupStillIntact contains "2026-12-14:5:42"),
		"failed primary repair leaves sole newer backup untouched");

	// Same check when primary is completely empty and backup is the sole valid copy.
	clearFile(smmDailyMetricsFile(42));
	smmDailyMetricsTestRejectPrimaryWrite = true;
	check(!smmDailyMetricsUpsert(sampleRow("2026-12-14:5:42", "COMPLETE", 2600000), 42),
		"upsert repairs empty primary first before touching sole valid backup");
	smmDailyMetricsTestRejectPrimaryWrite = false;
	check(smmDailyMetricsReadFile(smmDailyMetricsBackupFile(42), backupStillIntact)
		&& count(backupStillIntact) == 3 && !(backupStillIntact contains "2026-12-14:5:42"),
		"failed repair of empty primary preserves sole valid backup copy");

	// Subsequent succeeding upsert repairs primary and updates backup cleanly.
	check(smmDailyMetricsUpsert(sampleRow("2026-12-14:5:42", "COMPLETE", 2600000), 42),
		"upsert after empty primary repairs primary and updates backup");
	SmmDailyMetricsRow [string] primarySynced;
	SmmDailyMetricsRow [string] backupSynced;
	check(smmDailyMetricsReadFile(smmDailyMetricsFile(42), primarySynced) && count(primarySynced) == 4
		&& smmDailyMetricsReadFile(smmDailyMetricsBackupFile(42), backupSynced) && count(backupSynced) == 4,
		"both primary and backup are valid and synced after recovery upsert");

	// 8. Primary truncated mid-value inside final integer (missing trailing newline)
	// is rejected even when row count and runCount tie with backup.
	string fullBackup = file_to_buffer(smmDailyMetricsBackupFile(42)).to_string();
	string withoutTrailingNewline = fullBackup;
	while (withoutTrailingNewline.ends_with("\n") || withoutTrailingNewline.ends_with("\r")) {
		withoutTrailingNewline = withoutTrailingNewline.substring(0, length(withoutTrailingNewline) - 1);
	}
	// Truncate the last two digits of the final integer (62000 -> 620) with no trailing newline.
	string truncatedMidInt = withoutTrailingNewline.substring(0, length(withoutTrailingNewline) - 2);
	buffer midIntBuf;
	midIntBuf.append(truncatedMidInt);
	buffer_to_file(midIntBuf, smmDailyMetricsFile(42));
	SmmDailyMetricsRow [string] badPrimary;
	check(!smmDailyMetricsReadFile(smmDailyMetricsFile(42), badPrimary),
		"primary truncated mid-integer (no trailing newline) is rejected");
	SmmDailyMetricsRow [string] recoveredMidInt = smmDailyMetricsLoad(42);
	check(count(recoveredMidInt) == 4 && recoveredMidInt["2026-12-14:5:42"].cStarPlacePrice == 62000,
		"mid-integer primary truncation recovers intact cStarPlacePrice from backup");

	// 9. Valid primary with fewer rows than backup (last row dropped) recovers from backup.
	string [int] syncedLines = fullBackup.split_string("\n");
	buffer fewerRows;
	fewerRows.append(syncedLines[0] + "\n");
	buffer_to_file(fewerRows, smmDailyMetricsFile(42));
	SmmDailyMetricsRow [string] recoveredFewer = smmDailyMetricsLoad(42);
	check(count(recoveredFewer) == 4,
		"valid primary missing later rows recovers full ledger from backup");

	resetFixture("smm-daily-test-metrics-recovery.txt");
}

void testSchemaValidation() {
	SmmDailyMetricsRow valid = sampleRow("2026-12-11:5:42", "COMPLETE", 2000000);
	valid.runCount = 1;
	check(smmDailyMetricsRowValid("2026-12-11:5:42", valid), "schemaVersion 1 row with matching key is valid");

	SmmDailyMetricsRow badVer = smmDailyMetricsCopy(valid);
	badVer.schemaVersion = 2;
	check(!smmDailyMetricsRowValid("2026-12-11:5:42", badVer), "schemaVersion 2 is rejected");

	SmmDailyMetricsRow zeroVer = smmDailyMetricsCopy(valid);
	zeroVer.schemaVersion = 0;
	check(!smmDailyMetricsRowValid("2026-12-11:5:42", zeroVer), "schemaVersion 0 is rejected on read");

	SmmDailyMetricsRow mismatch = smmDailyMetricsCopy(valid);
	mismatch.epoch = "2026-12-12:5:42";
	check(!smmDailyMetricsRowValid("2026-12-11:5:42", mismatch), "key/epoch mismatch is rejected");

	SmmDailyMetricsRow emptyEpoch = smmDailyMetricsCopy(valid);
	emptyEpoch.epoch = "";
	check(!smmDailyMetricsRowValid("", emptyEpoch), "empty epoch is rejected");

	SmmDailyMetricsRow zeroRuns = smmDailyMetricsCopy(valid);
	zeroRuns.runCount = 0;
	check(!smmDailyMetricsRowValid("2026-12-11:5:42", zeroRuns), "runCount 0 is rejected");

	resetFixture("smm-daily-test-metrics-schema.txt");
	// Upsert rejects wrong schemaVersion and blank epoch.
	check(!smmDailyMetricsUpsert(badVer, 42), "upsert rejects schemaVersion != 1");
	check(!smmDailyMetricsUpsert(emptyEpoch, 42), "upsert rejects empty epoch");

	// File on disk with wrong schemaVersion is rejected by load and not clobbered by upsert.
	SmmDailyMetricsRow [string] wrongMap;
	wrongMap["2026-12-11:5:42"] = badVer;
	map_to_file(wrongMap, smmDailyMetricsFile(42));
	map_to_file(wrongMap, smmDailyMetricsBackupFile(42));
	check(count(smmDailyMetricsLoad(42)) == 0, "load rejects files whose schemaVersion != 1");
	check(!smmDailyMetricsUpsert(valid, 42), "upsert refuses to clobber non-empty wrong-schema files");

	// When only primary has wrong schemaVersion and backup has valid v1, backup recovers.
	SmmDailyMetricsRow [string] goodMap;
	goodMap["2026-12-11:5:42"] = valid;
	map_to_file(goodMap, smmDailyMetricsBackupFile(42));
	SmmDailyMetricsRow [string] recovered = smmDailyMetricsLoad(42);
	check(count(recovered) == 1 && recovered["2026-12-11:5:42"].schemaVersion == 1,
		"valid v1 backup recovers when primary has wrong schemaVersion");

	resetFixture("smm-daily-test-metrics-schema.txt");
}

void testBarfParserAndGarboHelper() {
	// Empty & non-Barf logs return zeros.
	SmmBarfSample emptySample = smmDailyMetricsParseBarf("");
	check(emptySample.turns == 0 && emptySample.rawMeat == 0 && emptySample.rawMeatPerTurn == 0.0,
		"empty session log returns 0 turns and 0.0 rawMeatPerTurn");

	string nonBarfLog =
		"[98] The Oasis\n"
		+ "Encounter: blur\n"
		+ "Round 1: Tquilla wins the fight!\n"
		+ "You gain 1,200 Meat.\n\n"
		+ "[99] Shadow Rift (The Misspelled Cemetary)\n"
		+ "Encounter: shadow slab\n"
		+ "You gain 850 Meat\n\n"
		+ "[100] Witchess Set\n"
		+ "Encounter: Witchess Rook\n"
		+ "You gain 2,500 Meat.\n";
	SmmBarfSample nonBarfSample = smmDailyMetricsParseBarf(nonBarfLog);
	check(nonBarfSample.turns == 0 && nonBarfSample.rawMeat == 0 && nonBarfSample.rawMeatPerTurn == 0.0,
		"non-Barf encounters return 0 turns and 0.0 rawMeatPerTurn");

	// Mixed session log separating Barf Mountain from Oasis/Shadow Rift/Witchess,
	// post-combat wallet uses after blank lines, and CLI echoes / garbo totals.
	string mixedLog =
		nonBarfLog + "\n"
		+ "[101] Barf Mountain\n"
		+ "Encounter: garbage tourist\n"
		+ "Round 0: Tquilla wins initiative!\n"
		+ "Round 1: Tquilla wins the fight!\n"
		+ "You gain 4,592 Meat\n"
		+ "You acquire an item: Bag of Park Garbage\n\n"
		+ "use 1 fat wallet\n"
		+ "You gain 5,000 Meat\n\n"
		+ "> You gain 99,999 Meat.\n"
		+ "garboResultsMeat=2500000\n\n"
		+ "[102] Barf Mountain\n"
		+ "Encounter: angry tourist\n"
		+ "Round 1: Tquilla wins the fight!\n"
		+ "You gain 4,408 Meat.\n"
		+ "[103] The Neverending Party\n"
		+ "Encounter: party girl\n"
		+ "You gain 3,000 Meat.\n";
	SmmBarfSample mixedSample = smmDailyMetricsParseBarf(mixedLog);
	check(mixedSample.turns == 2, "Barf parser counts only Barf Mountain encounters (2 turns)");
	check(mixedSample.rawMeat == 9000,
		"Barf parser sums comma-formatted Barf Meat (4592 + 4408 = 9000) and excludes Oasis/Rift/Witchess/NEP/wallet/echo");
	check(approxEqual(mixedSample.rawMeatPerTurn, 4500.0, 0.001),
		"Barf parser computes exact rawMeatPerTurn (9000 / 2 = 4500.0)");

	// CRLF line endings + same-turn free fight deduplication (free fights share turn number).
	string crlfLog =
		"[200] Barf Mountain\r\n"
		+ "Encounter: sausage goblin\r\n"
		+ "You gain 500 Meat\r\n"
		+ "\r\n"
		+ "[200] Barf Mountain\r\n"
		+ "Encounter: garbage tourist\r\n"
		+ "You gain 4,500 Meat.\r\n"
		+ "\r\n"
		+ "[201] Barf Mountain\r\n"
		+ "Encounter: horrible tourist family\r\n"
		+ "You gain 5,000 Meat\r\n";
	SmmBarfSample crlfSample = smmDailyMetricsParseBarf(crlfLog);
	check(crlfSample.turns == 2 && crlfSample.rawMeat == 10000 && approxEqual(crlfSample.rawMeatPerTurn, 5000.0, 0.001),
		"CRLF logs parse cleanly and free fights sharing a turn number do not inflate Barf turns");

	// smmDailyMetricsGarboMeatPerTurn zero-turn safety and division.
	check(smmDailyMetricsGarboMeatPerTurn(500000, 0) == 0.0, "garbo Meat/turn returns 0.0 when turns == 0");
	check(smmDailyMetricsGarboMeatPerTurn(500000, -5) == 0.0, "garbo Meat/turn returns 0.0 when turns < 0");
	check(approxEqual(smmDailyMetricsGarboMeatPerTurn(900000, 200), 4500.0, 0.001),
		"garbo Meat/turn divides Meat by turns accurately");
}

void testStoreExcludedRawMeatTelemetry() {
	SmmRawMeatSummary empty = smmDailyMetricsParseRawMeat("");
	check(empty.totalRawMeat == 0 && empty.totalEncounterTurns == 0 && empty.rawMeatPerTurn == 0.0,
		"empty log returns zero store-excluded raw Meat");

	string fullDayLog =
		"[100] Barf Mountain\n"
		+ "Encounter: garbage tourist\n"
		+ "You gain 5,500 Meat\n\n"
		+ "[100] Barf Mountain\n"
		+ "Encounter: sausage goblin\n"
		+ "You gain 500 Meat.\n\n"
		+ "[101] Barf Mountain\n"
		+ "Encounter: angry tourist\n"
		+ "You gain 6,000 Meat\n\n"
		+ "[102] The Sunken Party Yacht\n"
		+ "Encounter: Yachtzee!\n"
		+ "You gain 75,000 Meat.\n\n"
		+ "[106] The Sunken Party Yacht\n"
		+ "Encounter: tipsy pirate\n"
		+ "You gain 1,000 Meat.\n\n"
		+ "[103] Cobb's Knob Treasury\n"
		+ "Encounter: Knob Goblin Embezzler\n"
		+ "You gain 18,000 Meat\n\n"
		+ "[104] Combat Lover's Locket\n"
		+ "Encounter: Knob Goblin Embezzler\n"
		+ "You gain 20,000 Meat\n\n"
		+ "[105] use 1 fat wallet\n"
		+ "You gain 5,000 Meat\n\n"
		+ "autosell: 100 meat stack\n"
		+ "You gain 10,000 Meat\n\n"
		+ "Mall sale: sold 5 Bag of Park Garbage for 500,000 Meat\n"
		+ "You gain 500,000 Meat\n\n"
		+ "> You gain 999,999 Meat.\n"
		+ "use 1 fat wallet\n"
		+ "You gain 4,000 Meat\n\n"
		+ "garboResultsMeat=9999999\n";

	SmmRawMeatSummary s = smmDailyMetricsParseRawMeat(fullDayLog);
	check(s.totalEncounterTurns == 6, "deduplicates same-turn free fight and excludes non-encounter numbered block: 6 distinct turns: " + s.totalEncounterTurns);
	check(s.totalRawMeat == 126000, "sums only confirmed encounter raw Meat (5500+500+6000+75000+1000+18000+20000=126000) and excludes mall/autosell/wallet/echo: " + s.totalRawMeat);
	check(approxEqual(s.rawMeatPerTurn, 21000.0, 0.001), "blended store-excluded raw Meat/turn is 126000 / 6 = 21000.0");
	check(s.barfTurns == 2 && s.barfRawMeat == 12000 && approxEqual(s.barfRawMeatPerTurn, 6000.0, 0.001),
		"Barf breakdown counts 2 turns, 12,000 Meat, 6,000/turn");
	check(s.yachtzeeTurns == 1 && s.yachtzeeRawMeat == 75000 && approxEqual(s.yachtzeeMeatPerTurn, 75000.0, 0.001),
		"Yachtzee breakdown counts only Encounter: Yachtzee! (1 turn, 75,000 Meat), excluding regular tipsy pirate yacht combat");
	check(s.embezzlerFights == 2 && s.embezzlerRawMeat == 38000,
		"Embezzler breakdown counts both Treasury and Locket fights (2 fights, 38,000 Meat)");

	string formatted = smmDailyMetricsFormatMeatSummary(s);
	check(formatted.contains_text("Meat efficiency (store-excluded):") && formatted.contains_text("126,000")
		&& formatted.contains_text("Barf") && formatted.contains_text("Yachtzee") && formatted.contains_text("Embezzlers"),
		"formatted Meat summary includes store-excluded header and zone breakdowns: " + formatted);

	// Multi-ascension same-day log: reused adventure numbers across runs must not merge turns
	string multiRunLog =
		"[1] Barf Mountain\n"
		+ "Encounter: garbage tourist\n"
		+ "You gain 5,000 Meat\n\n"
		+ "Ascend as a Normal Seal Clubber under the Mongoose sign on Day 1\n\n"
		+ "[1] Barf Mountain\n"
		+ "Encounter: angry tourist\n"
		+ "You gain 7,000 Meat\n\n";
	SmmRawMeatSummary multi = smmDailyMetricsParseRawMeat(multiRunLog);
	check(multi.totalEncounterTurns == 2 && multi.barfTurns == 2 && multi.totalRawMeat == 12000 && approxEqual(multi.barfRawMeatPerTurn, 6000.0, 0.001),
		"multi-ascension log keeps reused turn [1] separate across runs (2 turns, 12,000 Meat, 6,000/turn): turns=" + multi.totalEncounterTurns);

	// Adjacent non-encounter action without blank separator must not inherit preceding encounter
	string adjacentLog =
		"[200] Barf Mountain\n"
		+ "Encounter: garbage tourist\n"
		+ "You gain 5,000 Meat\n"
		+ "use 1 fat wallet\n"
		+ "You gain 4,000 Meat\n"
		+ "autosell: 100 meat stack\n"
		+ "You gain 10,000 Meat\n";
	SmmRawMeatSummary adj = smmDailyMetricsParseRawMeat(adjacentLog);
	check(adj.totalEncounterTurns == 1 && adj.barfTurns == 1 && adj.totalRawMeat == 5000 && adj.barfRawMeat == 5000,
		"adjacent use/autosell without blank separator terminates encounter block (5,000 Meat, not 19,000): " + adj.totalRawMeat);
	// Empty quarantinedTasks and failedTasks (common production day) must round-trip cleanly.
	resetFixture("smm-daily-metrics-test-empty-fields.txt");
	SmmDailyMetricsRow cleanDay = sampleRow("20261218:100:42", "COMPLETE", 2000000);
	cleanDay.quarantinedTasks = "";
	cleanDay.failedTasks = "";
	check(smmDailyMetricsUpsert(cleanDay, 42), "upsert succeeds with empty quarantinedTasks and failedTasks");
	SmmDailyMetricsRow [string] loadedClean = smmDailyMetricsLoad(42);
	check((loadedClean contains "20261218:100:42")
		&& loadedClean["20261218:100:42"].quarantinedTasks == ""
		&& loadedClean["20261218:100:42"].failedTasks == ""
		&& loadedClean["20261218:100:42"].cStarPlacePrice == cleanDay.cStarPlacePrice,
		"empty quarantinedTasks/failedTasks round-trip without tab-collapsing");
	resetFixture("smm-daily-metrics-test-empty-fields.txt");
}

void main() {
	testFilenames();
	testSanitize();
	testUpsertAndMultiDayRetention();
	testAtomicBackupRecoveryAndWriteFailures();
	testSchemaValidation();
	testBarfParserAndGarboHelper();
	testStoreExcludedRawMeatTelemetry();
	if (failures == 0) print("PASS smmDailyMetricsTest: " + checks + " checks");
	else print("FAILED smmDailyMetricsTest: " + failures + " of " + checks + " checks", "red");
}
