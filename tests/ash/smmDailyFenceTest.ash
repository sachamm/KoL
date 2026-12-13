// Persistent transfers with fake game quantities; no server requests.
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string reason) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + reason, "red"); } }

void freshFence() {
 clear(smmDTestProps);
 clear(smmDFenceTestInventory);
 clear(smmDFenceTestCloset);
 smmDTestMode = true;
 smmDFenceTestMode = true;
 smmDFenceTestFill = -1;
 smmDFenceTestMoves = 0;
 smmDFenceTestRejectWrite = false;
 smmDFenceFileOverride = "smm-daily-test-fence.txt";
 SmmDFenceState empty;
 empty.player = my_id().to_int();
 smmDFenceSave(empty);
 smmDFenceLoaded = false;
 smmDSet("smm.daily.fenceItems", "drum machine");
}

void forgetFenceCache() {
 smmDFenceLoaded = false;
 SmmDFenceState empty;
 smmDFenceCurrent = empty;
 smmDSet(kSmmDFencedKey, "");
}

void main() {
 item it = $item[drum machine];
 check(smmDFenceObserved(1, 10, 10, 4, 0, 14) == 10, "confirmed incoming copies conserve inventory plus closet");
 check(smmDFenceObserved(-1, 10, 4, 10, 14, 0) == 10, "confirmed returns conserve inventory plus closet");
 check(smmDFenceObserved(1, 10, 10, 4, 7, 7) == 3, "partial transfer counts only moved copies");
 check(smmDFenceObserved(1, 10, 10, 4, 10, 4) == 0, "no movement is distinguishable from success");
 check(smmDFenceObserved(1, 10, 10, 4, 0, 15) == -1, "unrelated closet gains are ambiguous");
 check(smmDFenceObserved(-1, 10, 4, 10, 15, 0) == -1, "unrelated inventory gains are ambiguous");
 check(!smmDFenceRecordValid("garbage") && !smmDFenceRecordValid(it.to_int()+":0"), "corrupt ledger records cannot migrate silently");

 freshFence();
 smmDFenceTestInventory[it] = 10;
 smmDFenceTestCloset[it] = 4;
 smmDFence();
 check(smmDFenceTestInventory[it] == 0 && smmDFenceTestCloset[it] == 14, "fencing transfers all copies using fake game state");
 check(smmDParseFenced(smmDFenceCurrent.fenced)[it] == 10, "fence owns only moved copies, not original closet stock");
 forgetFenceCache();
 smmDUnfence();
 check(smmDFenceTestInventory[it] == 10 && smmDFenceTestCloset[it] == 4, "lost preference cache does not lose fenced copies or take original stock");
 check(smmDFenceCurrent.fenced == "", "confirmed return settles the persistent ledger");

 // Crash after server movement, before its local settlement.
 freshFence();
 smmDFenceTestInventory[it] = 10;
 smmDFenceTestCloset[it] = 4;
 smmDFenceIntent(1, it, 10);
 boolean moved = smmDFenceMove(1, it, 10);
 forgetFenceCache();
 smmDFenceLoad();
 check(smmDFenceCurrent.direction == 1 && smmDFenceCurrent.requested == 10, "pending intent survives a crash and lost preferences");
 smmDUnfence();
 check(smmDFenceTestInventory[it] == 10 && smmDFenceTestCloset[it] == 4 && smmDFenceCurrent.fenced == "", "explicit recovery reconciles the pending put, then returns exactly its copies");

 // Crash after a return, before recording it. Do not return a second batch.
 freshFence();
 smmDFenceTestInventory[it] = 10;
 smmDFenceTestCloset[it] = 4;
 smmDFence();
 smmDFenceIntent(-1, it, 10);
 moved = smmDFenceMove(-1, it, 10);
 forgetFenceCache();
 int movesBefore = smmDFenceTestMoves;
 smmDUnfence();
 check(smmDFenceTestMoves == movesBefore && smmDFenceTestCloset[it] == 4, "recovering an already completed return never takes original closet stock");

 freshFence();
 smmDFenceTestInventory[it] = 10;
 smmDFenceIntent(1, it, 10);
 smmDFenceTestFill = 3;
 moved = smmDFenceMove(1, it, 10);
 forgetFenceCache();
 smmDFenceLoad();
 check(smmDFenceSettle() == 3 && smmDParseFenced(smmDFenceCurrent.fenced)[it] == 3, "a partial put after a crash owns only the conserved observed copies");
 smmDFenceTestFill = -1;
 smmDFenceTestCloset[it] = 2; // one recorded copy is missing
 smmDUnfence();
 check(smmDParseFenced(smmDFenceCurrent.fenced)[it] == 1, "missing fenced stock remains recorded after available copies return");

 // A truncated mirror cannot erase a newer valid checkpoint.
 SmmDFenceState [int] cut;
 map_to_file(cut, smmDFenceFile());
 forgetFenceCache();
 smmDFenceLoad();
 check(smmDParseFenced(smmDFenceCurrent.fenced)[it] == 1, "complete backup recovers a truncated primary fence record");
 SmmDFenceState corrupt = smmDFenceCopy(smmDFenceCurrent);
 corrupt.seal = "";
 check(!smmDFenceStateValid(corrupt), "missing final seal detects a partial record");
 corrupt = smmDFenceCopy(smmDFenceCurrent);
 corrupt.player += 1;
 check(!smmDFenceStateValid(corrupt), "another player's fence file cannot authorize a move");

 freshFence();
 smmDFenceTestInventory[it] = 10;
 smmDFenceIntent(1, it, 10); // crash before server request
 forgetFenceCache();
 smmDUnfence();
 check(smmDFenceTestInventory[it] == 10 && smmDFenceTestMoves == 0 && smmDFenceCurrent.fenced == "", "pending no-op does not manufacture or move copies on recovery");

 freshFence();
 SmmDFenceState [int] missing;
 map_to_file(missing, smmDFenceFile());
 map_to_file(missing, smmDFenceBackupFile());
 smmDSet(kSmmDFencedKey, it.to_int() + ":2");
 smmDFenceLoaded = false;
 smmDFenceTestCloset[it] = 7;
 smmDUnfence();
 check(smmDFenceTestInventory[it] == 2 && smmDFenceTestCloset[it] == 5, "legacy preferences migrate without claiming original closet copies");

 freshFence();
 smmDFenceTestInventory[it] = 10;
 smmDFenceTestCloset[it] = 4;
 smmDFence();
 smmDFenceIntent(-1, it, 10);
 SmmDFenceState [int] pendingCopy;
 pendingCopy[1] = smmDFenceCopy(smmDFenceCurrent);
 moved = smmDFenceMove(-1, it, 10);
 smmDFenceSettle();
 map_to_file(pendingCopy, smmDFenceFile()); // crash before replacing the older primary
 forgetFenceCache();
 movesBefore = smmDFenceTestMoves;
 smmDUnfence();
 check(smmDFenceTestMoves == movesBefore && smmDFenceTestCloset[it] == 4, "newer settled backup wins over an older pending primary without a duplicate return");

 freshFence();
 smmDFenceLoad();
 SmmDFenceState missingReturn = smmDFenceCopy(smmDFenceCurrent);
 missingReturn.fenced = it.to_int() + ":2";
 smmDFenceSave(missingReturn);
 smmDSet(kSmmDFencedKey, ""); // a lost/edited compatibility cache is not proof
 check(!smmDTUnfenceDone(), "unfence completion reads persistent ownership rather than the preference cache");
 smmDJournalOverride = "smm-daily-test-fence-worker.txt";
 smmDJournalLoaded = true;
 smmDHookBeforeTask = "";
 smmDSet("smm.daily.runner", "true");
 smmDRunTask(smmDTasks[smmDTaskIndex["close.unfence"]]);
 check(smmDStopRun != "" && smmDGet("_smm.daily.error.close.unfence") != "", "missing stock stops the close worker before any collection-spending task");
 check(smmDFenceTestMoves == 0, "missing stock cannot manufacture a return request");

 // D1a default fence list and conditional Cincho de Mayo fencing.
 freshFence();
 remove smmDTestProps["smm.daily.fenceItems"];
 check(smmDSettingBool("garboFence"), "D1a enables smm.daily.garboFence by default");
 check(smmDSetting("fenceItems") == "inflammable leaf|drum machine", "D1a default fenceItems is inflammable leaf|drum machine");
 item leaf = $item[inflammable leaf];
 item seasoning = $item[Special Seasoning];
 item cincho = $item[Cincho de Mayo];
 smmDFenceTestInventory[leaf] = 25;
 smmDFenceTestInventory[it] = 3;
 smmDFenceTestInventory[seasoning] = 2;
 smmDFenceTestInventory[cincho] = 1;
 smmDSet("_cinchUsed", "0");
 check(smmDTFiestaExitsLeft() > 0, "unused Cinch leaves Fiesta Exits available");
 smmDFence(smmDTFiestaExitsLeft() > 0);
 check(smmDFenceTestInventory[leaf] == 0 && smmDFenceTestCloset[leaf] == 25, "D1a fences inflammable leaf");
 check(smmDFenceTestInventory[it] == 0 && smmDFenceTestCloset[it] == 3, "D1a fences drum machine");
 check(smmDFenceTestInventory[seasoning] == 2 && smmDFenceTestCloset[seasoning] == 0, "D1a leaves Special Seasoning unfenced under garbo nodiet");
 check(smmDFenceTestInventory[cincho] == 0 && smmDFenceTestCloset[cincho] == 1, "D1a dynamically fences Cincho de Mayo when Fiesta Exits remain");
 smmDUnfence();
 check(smmDFenceTestInventory[leaf] == 25 && smmDFenceTestInventory[it] == 3 && smmDFenceTestInventory[cincho] == 1 && smmDFenceCurrent.fenced == "",
  "unfencing returns inflammable leaf, drum machine, and Cincho de Mayo");

 // When Fiesta Exits are exhausted, Cincho de Mayo stays unfenced so garbo can monetize leftover Cinch.
 smmDSet("_cinchUsed", "50");
 check(smmDTFiestaExitsLeft() == 0, "50 Cinch used with no free rests leaves 0 Fiesta Exits");
 smmDFence(smmDTFiestaExitsLeft() > 0);
 check(smmDFenceTestInventory[leaf] == 0 && smmDFenceTestInventory[it] == 0, "inflammable leaf and drum machine still fence when Fiesta Exits are done");
 check(smmDFenceTestInventory[cincho] == 1 && smmDFenceTestCloset[cincho] == 0, "Cincho de Mayo stays unfenced when smmDTFiestaExitsLeft() == 0");
 check(smmDFenceTestInventory[seasoning] == 2 && smmDFenceTestCloset[seasoning] == 0, "Special Seasoning stays unfenced");
 smmDUnfence();
 check(smmDFenceCurrent.fenced == "", "unfencing settles the ledger after conditional Cincho exclusion");

 // Clean settled fence (direction == 0) auto-unfences on smmDRun() startup after smmDPreflight() and before day.open,
 // and restores smm.daily.garboFencePrefs persisted across a mid-garbo crash.
 freshFence();
 remove smmDTestProps["smm.daily.fenceItems"];
 smmDFenceTestInventory[leaf] = 12;
 smmDFenceTestInventory[it] = 2;
 smmDSet("autoSatisfyWithCloset", "true");
 smmDSet("garbo_autoUserConfirm", "false");
 smmDGarboFencePrefsOn(true);
 smmDFence(false);
 forgetFenceCache();
 smmDJournalOverride = "smm-daily-test-fence-startup.txt";
 clear(smmDJournal);
 smmDJournalLoaded = true;
 smmDJournalWrite();
 smmDSet("smm.daily.runner", "true");
 smmDSet("smm.daily.task.day.open", "off"); // prove auto-unfence runs before day.open, not inside a task
 smmDTestPreflightProblem = "";
 smmDRun("day.open");
 check(smmDFenceTestInventory[leaf] == 12 && smmDFenceTestCloset[leaf] == 0, "smmDRun startup auto-unfences settled inflammable leaf before day.open");
 check(smmDFenceTestInventory[it] == 2 && smmDFenceTestCloset[it] == 0, "smmDRun startup auto-unfences settled drum machine before day.open");
 check(smmDFenceCurrent.direction == 0 && smmDFenceCurrent.fenced == "" && smmDGet(kSmmDFencedKey) == "", "startup auto-unfence settles fence record and compatibility cache");
 check(smmDGet("autoSatisfyWithCloset") == "true" && smmDGet("garbo_autoUserConfirm") == "false" && smmDGet("smm.daily.garboFencePrefs") == "",
  "smmDRun startup restores borrowed garboFencePrefs after a forced kill");

 // Preflight failure (e.g. open combat/choice) blocks startup auto-unfence.
 freshFence();
 smmDFenceTestInventory[it] = 4;
 smmDFence(false);
 forgetFenceCache();
 int preflightMovesBefore = smmDFenceTestMoves;
 smmDJournalOverride = "smm-daily-test-fence-preflight.txt";
 clear(smmDJournal);
 smmDJournalLoaded = true;
 smmDJournalWrite();
 smmDSet("smm.daily.runner", "true");
 smmDTestPreflightProblem = "finish the current fight or choice first";
 smmDRun("day.open");
 check(smmDFenceTestMoves == preflightMovesBefore && smmDFenceTestCloset[it] == 4, "failed smmDPreflight prevents startup auto-unfence");
 check(smmDGet("_smm.daily.haltKind") == "INVARIANT", "failed smmDPreflight still records INVARIANT");
 smmDTestPreflightProblem = "";

 freshFence();
 if (failures == 0) print("PASS smmDailyFenceTest: " + checks + " checks");
 else print("FAILED smmDailyFenceTest: " + failures + " of " + checks + " checks", "red");
}
