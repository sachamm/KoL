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

void same(string got, string want, string what) {
 check(length(got) == length(want) && got.index_of(want) == 0, what + ": got '" + got + "', want '" + want + "'");
}

// --- #416: the overdrunk excess burn's garbo sink ---------------------------
// burnOverdrunkExcess ran every sink with a bare cli_execute. Its garbo sink
// now goes through smmDTGarboRunFor: fenced, under the chosen worker, with the
// protected preferences. The fake command below records what garbo would see.
int sinkRuns;
string sinkCommandSeen;
int sinkInventorySeen;
int sinkClosetSeen;
string sinkClosetPrefSeen;
string sinkUnguardedSeen;
string sinkBuyAdapterSeen;
boolean sinkFinishes;
boolean sinkHook(string command) {
 sinkRuns += 1;
 sinkCommandSeen = command;
 sinkInventorySeen = smmDFenceTestInventory[$item[drum machine]];
 sinkClosetSeen = smmDFenceTestCloset[$item[drum machine]];
 sinkClosetPrefSeen = smmDGet("autoSatisfyWithCloset");
 sinkUnguardedSeen = smmDGet("_smm.daily.garboUnguarded");
 sinkBuyAdapterSeen = smmAcquisitionBuyAdapter;
 return sinkFinishes;
}

void sinkFixture(boolean fenceOn, boolean guarded) {
 freshFence();
 smmSpendOperatingTestMode = true;
 clear(smmSpendOperatingTestProperties);
 smmSpendOperatingTestLog = "";
 smmDJournalOverride = "smm-daily-test-fence-sink.txt";
 clear(smmDJournal);
 smmDJournalLoaded = true;
 smmDJournalWrite();
 smmDSet("smm.daily.garboFence", fenceOn ? "true" : "false");
 smmDSet("smm.daily.garboGuarded", guarded ? "true" : "false");
 smmDSet("autoSatisfyWithCloset", "true");
 smmDSet("_stenchAirportToday", "true"); // Dinsey access: the ticket guard (plan v5 1.12 f, smmDailySafeFinishTest) lets the sink run
 smmDFenceTestInventory[$item[drum machine]] = 10;
 smmDFenceTestCloset[$item[drum machine]] = 4;
 smmDTestCommandHook = "sinkHook";
 smmAcquisitionBuyAdapter = "sinkFixtureBuyAdapter";
 smmDStopRun = "";
 smmDTaskProblem = "";
 sinkRuns = 0;
 sinkCommandSeen = "";
 sinkFinishes = true;
}

int sinkJournalNotes(string task, string text) {
 int n = 0;
 foreach seq, line in smmDJournal if (line.task == task && line.event == "NOTE" && line.note.contains_text(text)) n += 1;
 return n;
}

void testExcessSink() {
 item it = $item[drum machine];
 string buyAdapterBefore = smmAcquisitionBuyAdapter;
 string hookBefore = smmDTestCommandHook;
 same(gOverdrunkSinkRunner, "smmDTOverdrunkSinkRun", "smmdaily points the excess burn's sinks at its own runner");
 string excessSrc = file_to_buffer("scripts/smmUnrestricted.ash").to_string();
 int excessAt = excessSrc.index_of("int burnOverdrunkExcessFrom("); // #542: the loop over the sinks
 int excessEnd = excessAt < 0 ? -1 : excessSrc.index_of("\n}", excessAt);
 check(excessAt >= 0 && excessEnd > excessAt && excessSrc.substring(excessAt, excessEnd).contains_text("burnOverdrunkSinkRun(sink.name,")
  && !excessSrc.substring(excessAt, excessEnd).contains_text("cli_execute("), "burnOverdrunkExcess runs every sink through the runner, never a bare cli_execute");
 int wrapAt = excessSrc.index_of("void burnOverdrunkExcess()");
 int wrapEnd = wrapAt < 0 ? -1 : excessSrc.index_of("\n}", wrapAt);
 check(wrapAt >= 0 && wrapEnd > wrapAt && excessSrc.substring(wrapAt, wrapEnd).contains_text("burnOverdrunkExcessFrom(") && !excessSrc.substring(wrapAt, wrapEnd).contains_text("cli_execute("),
  "#542 burnOverdrunkExcess burns through burnOverdrunkExcessFrom only");
 check(smmDTIsGarboSinkCommand("garbo nodiet turns=17") && smmDTIsGarboSinkCommand("garbo") && !smmDTIsGarboSinkCommand("combo 28")
  && !smmDTIsGarboSinkCommand("call smmHallo.ash 3") && !smmDTIsGarboSinkCommand("garbology 5") && !smmDTIsGarboSinkCommand(""),
  "only the garbo sink's command is taken for garbo");
 same(smmDTGarboSinkCommand("smmDailyGarbo", "garbo nodiet turns=17"), "smmDailyGarbo nodiet turns=17", "the guarded worker keeps the sink's own turn count and nodiet");
 same(smmDTGarboSinkCommand("garbo", "garbo nodiet turns=17"), "garbo nodiet turns=17", "plain garbo runs the sink's command as it is");

 // both entry points, with the fence on, guarded and unguarded
 foreach task in $strings[goodnight.adv.excess, goodnight] foreach guarded in $booleans[false, true] {
  string label = task + (guarded ? ", guarded" : ", unguarded") + ": ";
  sinkFixture(true, guarded);
  smmDLExcessTask = task;
  boolean ran = burnOverdrunkSinkRun("Drunkula's wineglass (garbo)", "garbo nodiet turns=17");
  check(ran && sinkRuns == 1, label + "the garbo sink ran once and reported success");
  same(sinkCommandSeen, guarded ? "smmDailyGarbo nodiet turns=17" : "garbo nodiet turns=17", label + "the chosen worker with the explicit overdrunk turn count");
  check(sinkInventorySeen == 0 && sinkClosetSeen == 14, label + "the fenced items are in the closet while garbo runs");
  check(smmDFenceTestInventory[it] == 10 && smmDFenceTestCloset[it] == 4 && smmDFenceCurrent.fenced == "", label + "and exactly those copies come back afterwards");
  same(sinkClosetPrefSeen, "false", label + "closet sourcing is off while garbo runs");
  same(smmDGet("autoSatisfyWithCloset"), "true", label + "and restored afterwards");
  same(sinkUnguardedSeen, guarded ? "" : smmDEpoch(), label + "the unguarded marker is set only for plain garbo");
  same(sinkBuyAdapterSeen, guarded ? "sinkFixtureBuyAdapter" : "", label + "the buy guard stays on for the guarded worker and off for plain garbo");
  same(smmAcquisitionBuyAdapter, "sinkFixtureBuyAdapter", label + "the buy guard is restored afterwards");
  check(sinkJournalNotes(task, "nodiet turns=17; fenced") == 1 && sinkJournalNotes(task, "garbo bought") == 1, label + "the journal carries the garbo start and its purchases under the running task");
  check(smmDStopRun == "" && smmDTaskProblem == "", label + "a finished sink leaves no stop and no problem");
 }

 // a sink that does not finish falls to the next sink: no stop, no task problem
 sinkFixture(true, false);
 smmDLExcessTask = "goodnight";
 sinkFinishes = false;
 smmDTaskProblem = "an earlier problem";
 check(!burnOverdrunkSinkRun("Drunkula's wineglass (garbo)", "garbo nodiet turns=17") && sinkRuns == 1, "an unfinished garbo sink reports failure, so burnOverdrunkExcess tries the next way");
 same(smmDStopRun, "", "an unfinished garbo sink does not stop the run: goodnight still dresses for rollover");
 same(smmDTaskProblem, "an earlier problem", "and neither adds a task problem nor hides an earlier one");
 check(smmDFenceTestInventory[it] == 10 && smmDFenceTestCloset[it] == 4, "the fenced items come back after an unfinished sink too");

 // the day's own garbo tasks keep their stop
 sinkFixture(true, false);
 sinkFinishes = false;
 smmDTGarboRun("garbo.final", "garbo -5 nodiet");
 check(smmDStopRun.contains_text("garbo did not finish") && smmDTaskProblem.contains_text("command failed"), "an unfinished garbo.final still stops the run with its problem recorded");

 // with the fence off (the default) the worker choice and preference protection still apply
 sinkFixture(false, true);
 smmDLExcessTask = "goodnight.adv.excess";
 check(burnOverdrunkSinkRun("Drunkula's wineglass (garbo)", "garbo nodiet turns=9") && sinkInventorySeen == 10, "with smm.daily.garboFence off nothing is closeted");
 same(sinkCommandSeen, "smmDailyGarbo nodiet turns=9", "but the guarded worker is still used");
 same(sinkClosetPrefSeen, "false", "and closet sourcing is still off while it runs");

 // fenced items that did not come back stop every later sink (pre-review P2)
 sinkFixture(true, false);
 smmDStopRun = "fenced items remain unreconciled; resolve them before continuing";
 check(!burnOverdrunkSinkRun("Drunkula's wineglass (garbo)", "garbo nodiet turns=17") && sinkRuns == 0 && smmDFenceTestMoves == 0,
  "an unreconciled fence refuses a further garbo sink");
 check(!burnOverdrunkSinkRun("Beach Comb", "ash print(\"UNSAFE_SINK_AFTER_FENCE\")"), "and any other sink: the Beach Comb is not started");
 check(smmDLExcessFenceBlocked() && smmDStopRun.contains_text("fenced items remain unreconciled"), "the fence stop stays for the engine's invariant halt");
 smmDStopRun = "";

 // every other sink runs as before
 sinkFixture(true, false);
 check(burnOverdrunkSinkRun("Beach Comb", "ash print(\"smmDailyFenceTest: a plain sink command\")") && sinkRuns == 0
  && smmDFenceTestMoves == 0 && sinkJournalNotes("goodnight", "fenced") == 0, "a sink that is not garbo runs its own command: no fence, no garbo worker");
 gOverdrunkSinkRunner = "";
 check(burnOverdrunkSinkRun("Drunkula's wineglass (garbo)", "ash print(\"smmDailyFenceTest: run by hand\")") && sinkRuns == 0, "without smmdaily's runner (good_night by hand) the command is run as it is");
 gOverdrunkSinkRunner = "smmDTOverdrunkSinkRun";

 smmDTestCommandHook = hookBefore;
 smmAcquisitionBuyAdapter = buyAdapterBefore;
 smmSpendOperatingTestMode = false;
 smmDLExcessTask = "";
 smmDStopRun = "";
 smmDTaskProblem = "";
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

 // #427: copies gone from the closet can be written off by the operator.
 int [item] wf; int [item] wc; wf[it] = 3; wf[$item[seal tooth]] = 2; wc[it] = 0; wc[$item[seal tooth]] = 1;
 int [item] gone = smmDFenceWriteOffs(wf, wc);
 check(count(gone) == 1 && gone[it] == 3, "only an item whose closet is empty is written off");
 freshFence();
 smmDFenceTestInventory[it] = 10;
 smmDFence();
 smmDFenceTestCloset[it] = 4; // six fenced copies left the closet by hand
 smmDUnfence();
 check(smmDParseFenced(smmDFenceCurrent.fenced)[it] == 6, "plain unfence keeps the missing copies recorded");
 smmDFenceAcceptMissing();
 check(smmDFenceCurrent.fenced == "" && smmDFenceCurrent.direction == 0 && smmDFenceTestInventory[it] == 4, "accept-missing clears the record after the closet is empty");
 check(smmDParseFenced(smmDGet(kSmmDFenceWrittenOffKey))[it] == 6, "the written-off shortfall is kept");
 forgetFenceCache();
 smmDFenceLoad();
 check(smmDFenceCurrent.fenced == "", "the cleared record is persistent, not only the preference cache");
 check(!smmDFenceAutoRecover(0, false), "the next run starts without a fence abort");
 freshFence();
 smmDFenceTestInventory[it] = 10;
 smmDFence();
 smmDFenceTestCloset[it] = 3; // seven gone in one step
 smmDFenceAcceptMissing();
 check(smmDFenceCurrent.fenced == "" && smmDFenceTestInventory[it] == 3 && smmDParseFenced(smmDGet(kSmmDFenceWrittenOffKey))[it] == 7, "accept-missing returns what the closet holds, then writes off only the rest");
 freshFence();
 smmDFenceTestInventory[it] = 10;
 smmDFence();
 smmDFenceAcceptMissing();
 check(smmDFenceCurrent.fenced == "" && smmDFenceTestInventory[it] == 10 && smmDGet(kSmmDFenceWrittenOffKey) == "", "with nothing missing accept-missing is a plain unfence and writes nothing off");
 freshFence();
 smmDFenceTestInventory[it] = 10;
 smmDFence();
 smmDFenceTestFill = 0; // the closet keeps its copies: the take fails
 smmDFenceAcceptMissing();
 smmDFenceTestFill = -1;
 check(smmDParseFenced(smmDFenceCurrent.fenced)[it] == 10 && smmDGet(kSmmDFenceWrittenOffKey) == "", "copies still in the closet are never written off");

 testExcessSink();

 freshFence();
 if (failures == 0) print("PASS smmDailyFenceTest: " + checks + " checks");
 else print("FAILED smmDailyFenceTest: " + failures + " of " + checks + " checks", "red");
}
