// Logged out. The two files are private to a disposable harness worker.
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean good, string description) {
	checks += 1;
	if (!good) { failures += 1; print("FAIL: " + description); }
}

void main() {
	smmDTestMode = true;
	check(smmDCLVeinReviewFrom("20261228", 5999).contains_text("below 6000")
		&& smmDCLVeinReviewFrom("20261228", 6000).contains_text("require Q7")
		&& smmDCLVeinReviewFrom("20261227", 5500) == ""
		&& smmDCLVeinReviewFrom("20261228", -1) == "", "dated room decision requires a fresh positive quote");
	string epoch = "20261227:1:1";
	string id = epoch + "|1";
	string base = epoch + "|42|-3,5";
	string old = base + "\tfight\t-3,5\n";
	check(smmDCLUniqueTurns(old + base + "|2\tvein\t-3,5") && !smmDCLUniqueTurns(old + old),
		"legacy short rows retain distinct suffixes and reject duplicate keys");
	string file = "smm-action-test.txt";
	string legacy = "smm-turn-test.txt";
	SmmDCLTurn [string] log;
	SmmDCLVisit [string] rows;
	SmmDCLVisit a;
	a.version = 1;
	a.state = "intent";
	a.turnBefore = 42;
	a.advBefore = 100;
	a.phase = "crimbo.freekills";
	a.source = "freekill";
	a.pos = "-3,5";
	a.unitPrice = 1513.75;
	a.model = "free";
	a.expected = -1.0;
	rows[id] = a;
	check(smmDCLPersistActions(file, rows, id), "intent survives write and readback");
	check(smmDCLRecoverFrom(id, a, log) == "uncertain" && !smmDCLCommitResult(file, legacy, rows, id, log), "no automatic retry of intent");
	check(smmDCLRecoverFrom("20261228:1:1|1", a, log) == "uncertain", "uncertainty persists at rollover");
	a.state = "result";
	a.legacyKey = base;
	a.row.kind = "freekill";
	a.row.pos = a.pos;
	a.row.monster = "Torturebot";
	a.row.items = "Hell diamond:1";
	a.row.outcome = "collected";
	a.row.realizedValue = 1513.75;
	rows[id] = a;
	check(smmDCLPersistActions(file, rows, id) && smmDCLRecoverFrom(id, a, log) == "restore", "result saved before turn");
	clear(rows);
	string wire = file_to_buffer(file).to_string();
	string bad = "smm-action-corrupt-test.txt";
	buffer broken;
	broken.append(substring(wire, 0, index_of(wire, "Torturebot") - 3));
	check(buffer_to_file(broken, bad) && !smmDCLReadActions(bad, rows) && count(rows) == 0
		&& count(log) == 0, "result truncated after position cannot restore a blank turn");
	buffer doubled;
	doubled.append(wire + (wire.ends_with("\n") ? "" : "\n") + wire);
	check(buffer_to_file(doubled, bad) && !smmDCLReadActions(bad, rows) && count(rows) == 0,
		"duplicate wire id rejected before map collapse");
	a.row.outcome = "";
	check(smmDCLRecoverFrom(id, a, log) == "corrupt", "result requires a valid outcome");
	a.row.outcome = "collected";
	check(smmDCLReadActions(file, rows) && smmDCLCommitResult(file, legacy, rows, id, log), "interrupted result restores exact turn");
	check(smmDCLRecoverFrom(id, rows[id], log) == "ok" && smmDCLCommitResult(file, legacy, rows, id, log) && count(log) == 1, "idempotent complete");
	rows[id].state = "result";
	check(smmDCLRecoverFrom(id, rows[id], log) == "finish" && smmDCLCommitResult(file, legacy, rows, id, log), "legacy already written");
	// Re-read to avoid sharing ASH record references between the two maps.
	clear(log); file_to_map(legacy, log);
	log[base].items = "Hell diamond:2";
	check(!smmDCLCommitResult(file, legacy, rows, id, log) && log[base].items == "Hell diamond:2", "conflict holds without overwrite");
	clear(log);
	check(smmDCLRecoverFrom(id, rows[id], log) == "missing", "complete action missing its turn");
	check(file_to_map(legacy, log), "read legacy file");
	for n from 2 to 3 {
		string seq = epoch + "|" + n;
		SmmDCLVisit next;
		SmmDCLVisit [string] copy; file_to_map(file, copy); next = copy[id];
		next.state = "result";
		next.legacyKey = smmDCLFreeKeyFrom(log, base);
		next.row.items = "";
		next.row.realizedValue = 0;
		rows[seq] = next;
		check(next.legacyKey == base + "|" + n && smmDCLCommitResult(file, legacy, rows, seq, log), "same key reserved once " + n);
		clear(rows);
		file_to_map(file, rows);
	}
	string sample = "smm-checkpoint-test.txt";
	SmmDCLVisit [string] saved;
	check(map_to_file(rows, sample) && smmDCLBackup(sample) && buffer_to_file(broken, sample)
		&& !smmDCLReadActions(sample, saved) && smmDCLReadActions(sample + ".prev.txt", saved)
		&& count(saved) == 3, "interrupted rewrite retains the complete earlier generation");
	string changed = "smm-edited-turns.txt";
	smmDCLLoadedWire[changed] = "";
	check(map_to_file(log, changed) && !smmDCLPersistTurn(changed, log, base + "|4", a.row)
		&& count(log) == 3, "intervening turn file changes prevent a stale write");
	SmmDCLTurn [string] prefix;
	prefix[base] = log[base];
	remove smmDCLLoadedWire[changed];
	check(smmDCLBackup(changed) && map_to_file(prefix, changed) && !smmDCLHasHistory(changed, prefix)
		&& smmDCLHasHistory(changed, log), "a parseable prefix cannot replace three historical rows after restart");
	int [string] observed;
	rows[epoch + "|4"].state = "intent";
	smmDCLMeasurements("1", rows, log, observed);
	check(count(observed) == 3 && observed[base] == 0, "later intent does not erase confirmed free wins");
	float [string] prices;
	SmmDCPnlLab lab = smmDCPnlLabFrom(log, epoch, prices, 4500.0, observed);
	check(lab.freeKills == 3 && lab.turns == 0 && lab.freeGems["physical"] == 1 && lab.unobserved == 0, "three free wins, one additional diamond");
	SmmDCLTurn other;
	other.kind = "tub";
	log[base+"|4"] = other;
	observed[base+"|4"] = 1;
	other = new SmmDCLTurn(); other.kind = "fight"; other.outcome = "collected";
	log[base+"|5"] = other;
	observed[base+"|5"] = 0;
	other = new SmmDCLTurn(); other.kind = "failed"; other.outcome = "failed";
	log[base+"|6"] = other;
	observed[base+"|6"] = 1;
	lab = smmDCPnlLabFrom(log, epoch, prices, 4500.0, observed);
	check(lab.turns == 2 && lab.setupTurns == 2 && lab.fights == 1 && lab.unresolved == 2, "setup, zero-turn win and failed combat");
	if (failures == 0) print("PASS smmDailyCrimboActionsTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboActionsTest: " + failures + " of " + checks);
}
