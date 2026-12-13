// Offline tests for scripts/smmDailyMetrics.ash (Phase 1A, §5.3).
// No login, shop, or network calls.
import <smmDailyMetrics.ash>

int checks;
int failures;

void check(boolean ok, string why) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL: " + why, "red");
	}
}

void addJournalLine(string epoch, string task, string event, int turns) {
	SmmDLine line;
	line.epoch = epoch;
	line.at = "12:00:00";
	line.task = task;
	line.event = event;
	line.turns = turns;
	smmDJournal[count(smmDJournal) + 1] = line;
}

void registerFixtureTask(string id, int phase, boolean critical) {
	if (smmDTaskIndex contains id) return;
	SmmDTask t = smmDNewTask(id, phase, "fixture " + id);
	t.critical = critical;
	smmDRegister(t);
}

void main() {
	smmDTestMode = true;
	clear(smmDTestProps);
	clear(smmDJournal);
	smmDJournalLoaded = true;

	// 1. Default versioned filename & backup path
	smmMetricsFileOverride = "";
	check(smmMetricsFile().starts_with("smm-daily-metrics-v1-") && smmMetricsFile().ends_with(".txt"),
		"default metrics filename is versioned v1");
	check(smmMetricsBackupFile() == smmMetricsFile().replace_string(".txt", "-backup.txt"),
		"backup filename uses -backup.txt suffix");

	// 2. Strict Barf Mountain session-log parsing
	SmmMetricsBarfStats emptyBarf = smmMetricsParseBarfLog("");
	check(emptyBarf.barfTurns == 0 && emptyBarf.barfRawMeatPerTurn == 0,
		"empty session log reports 0 barfTurns and 0 barfRawMeatPerTurn");

	string nonBarfLog = "[100] The Neverending Party\n"
		+ "Encounter: jock\n"
		+ "Round 1: Fixture wins the fight!\n"
		+ "You gain 5,000 Meat\n";
	SmmMetricsBarfStats nonBarf = smmMetricsParseBarfLog(nonBarfLog);
	check(nonBarf.barfTurns == 0 && nonBarf.barfRawMeatPerTurn == 0,
		"non-Barf combats yield 0 barfTurns and 0 barfRawMeatPerTurn");

	string mixedLog = ""
		+ "[200] Barf Mountain\n"
		+ "Encounter: garbage tourist\n"
		+ "Round 1: Fixture attacks!\n"
		+ "You gain 100 Meat.\n"
		+ "Round 2: Fixture wins the fight!\n"
		+ "You gain 4,400 Meat\n"
		+ "use 1 fat wallet\n"
		+ "You gain 9,999 Meat\n"
		+ "[201] Barf Mountain\n"
		+ "Encounter: Knob Goblin Embezzler\n"
		+ "Round 1: Fixture wins the fight!\n"
		+ "You gain 25,000 Meat\n"
		+ "[202] Barf Mountain\n"
		+ "Encounter: sausage goblin\n"
		+ "Round 1: Fixture wins the fight!\n"
		+ "You gain 200 Meat\n"
		+ "[202] Barf Mountain\n"
		+ "Encounter: horrible tourist family\n"
		+ "Round 1: Fixture wins the fight!\n"
		+ "You gain 5,100 Meat\r\n"
		+ "[203] Barf Mountain\n"
		+ "Encounter: angry tourist\n"
		+ "Round 1: Fixture loses the fight!\n"
		+ "You gain 50 Meat\n"
		+ "[204] Barf Mountain\n"
		+ "Encounter: Some Noncombat\n"
		+ "You gain 1,000 Meat\n"
		+ "[205] Shadow Rift (The 8-Bit Realm)\n"
		+ "Encounter: shadow slab\n"
		+ "Round 1: Fixture wins the fight!\n"
		+ "You gain 3,000 Meat\n";
	SmmMetricsBarfStats mixed = smmMetricsParseBarfLog(mixedLog);
	check(mixed.barfTurns == 2, "Barf parser counts only won native tourist combats (got " + mixed.barfTurns + ")");
	check(mixed.barfMeat == 9600, "Barf parser sums mid-combat and post-win tourist Meat and excludes post-combat uses (got " + mixed.barfMeat + ")");
	check(mixed.barfRawMeatPerTurn == 4800, "Barf raw Meat/turn averages strictly over native tourist combats (got " + mixed.barfRawMeatPerTurn + ")");

	// 3. Full schema build (pre-D4 missing _smm.spend.garbo defaults safely to 0)
	string epoch1 = "2026-12-13:42:12345";
	registerFixtureTask("cyber.free", 2, false);
	registerFixtureTask("forced.nc", 5, true);
	registerFixtureTask("garbo", 5, true);
	registerFixtureTask("garbo.final", 6, true);
	registerFixtureTask("goodnight.adv.locket", 6, false);

	smmDSet("_smm.daily.failed.cyber.free", epoch1);
	smmDSet("_smm.daily.error.forced.nc", "transient note");
	smmDSet("_smm.daily.museumTurnsUsed", "24");
	smmDSet("_smm.completion.turnsUsed", "12");
	smmDSet("_smm.spend.startMeat", "1000000");
	smmDSet("_smm.spend.spent", "250000");
	smmDSet("_smm.spend.operating", "40000");
	smmDSet("_smm.diet.bought", "80000");
	smmDSet("_smm.diet.spent", "95000");
	// _smm.spend.garbo intentionally unset to verify safe default 0 before D4
	smmDSet("garboResultsMeat", "1500000");
	smmDSet("garboResultsTurns", "200");
	smmDSet("_swordOfSWordsKills", "100");
	smmDSet("_saberForceUses", "5");
	smmDSet("_spikolodonSpikeUses", "5");
	smmDSet("_mcHugeLargeAvalancheUses", "3");
	smmDSet("_cinchUsed", "180");
	smmDSet("_freePillKeeperUsed", "true");
	smmDSet("smm.forcedNC.riftValue", "14500");
	smmDSet("heartstoneLetters", "BOO");
	smmDSet("leprecondoDiscovered", "1,2,7,15");
	smmDSet("_smm.completion.newMonsters", "3");
	smmDSet("smm.museum.placePrice", "320000");

	addJournalLine(epoch1, "day.open", "BEGIN", 1000);
	addJournalLine(epoch1, "forced.nc", "BEGIN", 1040);
	addJournalLine(epoch1, "forced.nc", "END", 1044);
	addJournalLine(epoch1, "garbo", "BEGIN", 1050);
	addJournalLine(epoch1, "garbo", "END", 1240);
	addJournalLine(epoch1, "garbo.final", "BEGIN", 1245);
	addJournalLine(epoch1, "garbo.final", "END", 1260);
	addJournalLine(epoch1, "goodnight.adv.locket", "BEGIN", 1265);
	addJournalLine(epoch1, "goodnight.adv.locket", "END", 1268);

	SmmDailyMetricsRow row1 = smmMetricsBuild(
		epoch1, "INCOMPLETE", 1900000, 125000, 180000, 47, 6, nonBarfLog, 1270);

	check(row1.schemaVersion == 1 && row1.epoch == epoch1 && row1.runCount == 1, "status metadata populated");
	check(row1.runResult == "INCOMPLETE", "runResult reflects INCOMPLETE");
	check(row1.quarantinedTasks == "cyber.free", "quarantinedTasks contains non-critical failed task only (got " + row1.quarantinedTasks + ")");
	check(row1.failedTasks == "cyber.free,forced.nc", "failedTasks contains all failed/errored tasks (got " + row1.failedTasks + ")");
	check(row1.turnsTotal == 270, "turnsTotal tracks delta from first journal turn (got " + row1.turnsTotal + ")");
	check(row1.turnsMuseum == 24 && row1.turnsCompletion == 12, "museum and completion turns populated");
	check(row1.turnsForcedNC == 4 && row1.turnsGarbo == 205 && row1.turnsOverdrunk == 3,
		"journal task turns populated (forced=" + row1.turnsForcedNC + " garbo=" + row1.turnsGarbo + " od=" + row1.turnsOverdrunk + ")");
	check(row1.startMeat == 1000000 && row1.endMeat == 1900000 && row1.netMeat == 1150000,
		"cash start/end/net arithmetic matches smmSpendNet");
	check(row1.shopReceipts == 125000 && row1.garboSpend == 0,
		"shopReceipts populated and unset _smm.spend.garbo defaults safely to 0");
	check(row1.dietBought == 80000 && row1.dietNonMall == 15000 && row1.nonGarboOperating == 40000
		&& row1.collectionSpent == 250000 && row1.allowanceRemaining == 180000,
		"spend breakdown columns populated");
	check(row1.garboTotalMeatPerTurn == 7500 && row1.barfRawMeatPerTurn == 0 && row1.barfTurns == 0,
		"barfRawMeatPerTurn stays 0 when unavailable and never conflates garboTotalMeatPerTurn");
	check(row1.swordKills == 100 && row1.saberUses == 5 && row1.forcedNCUsed == 12,
		"sword, saber, and forcedNCUsed (5+3+3+1=12) populated (got forcedNC=" + row1.forcedNCUsed + ")");
	check(row1.riftYieldEst == 14500 && row1.heartstoneLetters == 3 && row1.leprecondoPieces == 4 && row1.locketNew == 3,
		"rift, heartstone, leprecondo, and locket calibration signals populated");
	check(row1.museumDeltaCopies == 47 && row1.museumVerifiedRanks == 6 && row1.cStarPlacePrice == 320000,
		"museum delta, verified ranks, and c* placePrice populated");

	// 4. Atomic upsert, idempotent same-day rerun (runCount increment), multi-day retention
	smmMetricsFileOverride = "smm-daily-test-metrics-v1.txt";
	// Start from clean files
	string [string] emptyMap;
	map_to_file(emptyMap, smmMetricsFile());
	map_to_file(emptyMap, smmMetricsBackupFile());

	check(smmMetricsUpsert(row1), "first upsert succeeds");
	SmmMetricsLoadResult loaded1 = smmMetricsLoad();
	check(loaded1.ok && !loaded1.recoveredFromBackup && count(loaded1.rows) == 1 && loaded1.rows[epoch1].runCount == 1,
		"first upsert persists one row with runCount=1");

	// Rerun close.report on the same epoch with _smm.spend.garbo set and Barf log present
	smmDSet("_smm.spend.garbo", "62000");
	SmmDailyMetricsRow row1Rerun = smmMetricsBuild(
		epoch1, "COMPLETE", 1950000, 130000, 200000, 50, 8, mixedLog, 1272);
	check(smmMetricsUpsert(row1Rerun), "same-day rerun upsert succeeds");
	SmmMetricsLoadResult loaded2 = smmMetricsLoad();
	check(loaded2.ok && count(loaded2.rows) == 1, "same-day rerun does not duplicate rows");
	check(loaded2.rows[epoch1].runCount == 2 && loaded2.rows[epoch1].runResult == "COMPLETE",
		"same-day rerun increments runCount to 2 and updates runResult");
	check(loaded2.rows[epoch1].garboSpend == 62000 && loaded2.rows[epoch1].barfRawMeatPerTurn == 4800 && loaded2.rows[epoch1].barfTurns == 2,
		"same-day rerun updates garboSpend and Barf raw Meat/turn");

	// Upsert a second epoch
	string epoch2 = "2026-12-14:42:12345";
	SmmDailyMetricsRow row2 = smmMetricsBuild(
		epoch2, "COMPLETE", 2100000, 50000, 100000, 10, 2, mixedLog, 1500);
	check(smmMetricsUpsert(row2), "second epoch upsert succeeds");
	SmmMetricsLoadResult loaded3 = smmMetricsLoad();
	check(loaded3.ok && count(loaded3.rows) == 2 && loaded3.rows[epoch1].runCount == 2 && loaded3.rows[epoch2].runCount == 1,
		"distinct epochs coexist independently");

	// 5. Atomic backup recovery when primary is truncated/corrupted
	string [string] corrupt;
	corrupt["bad"] = "truncated";
	map_to_file(corrupt, smmMetricsFile());
	SmmMetricsLoadResult recovered = smmMetricsLoad();
	check(recovered.ok && recovered.recoveredFromBackup && count(recovered.rows) == 2 && recovered.rows[epoch1].runCount == 2,
		"corrupt primary recovers cleanly from -backup.txt");

	// Next upsert heals primary from backup and increments runCount
	check(smmMetricsUpsert(row2), "upsert after primary corruption heals both files");
	SmmMetricsLoadResult healed = smmMetricsLoad();
	check(healed.ok && !healed.recoveredFromBackup && healed.rows[epoch2].runCount == 2,
		"primary is healed and runCount incremented to 2");

	// 6. Simulated crash after backup write, before primary write (backup is strictly newer)
	smmMetricsTestRejectPrimaryWrite = true;
	check(!smmMetricsUpsert(row2), "primary write failure returns false");
	smmMetricsTestRejectPrimaryWrite = false;
	SmmMetricsLoadResult newerBackup = smmMetricsLoad();
	check(newerBackup.ok && newerBackup.recoveredFromBackup && newerBackup.rows[epoch2].runCount == 3,
		"load prefers newer valid backup when primary lagged behind");

	// 7. Backup write failure returns false without corrupting primary
	smmMetricsTestRejectBackupWrite = true;
	check(!smmMetricsUpsert(row2), "backup write failure returns false");
	smmMetricsTestRejectBackupWrite = false;

	// 8. Both primary and backup corrupt fails closed
	map_to_file(corrupt, smmMetricsFile());
	map_to_file(corrupt, smmMetricsBackupFile());
	SmmMetricsLoadResult bothBad = smmMetricsLoad();
	check(!bothBad.ok && bothBad.problem != "", "double corruption fails closed");
	check(!smmMetricsUpsert(row2), "upsert refuses to overwrite double-corrupted ledger");

	if (failures > 0) abort("FAIL smmDailyMetricsTest: " + failures + " of " + checks + " failed");
	print("PASS smmDailyMetricsTest: " + checks + " checks", "green");
}
