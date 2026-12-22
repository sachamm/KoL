// Expected abort: a task aborts inside a known choice and leaving that choice
// during the run's cleanup aborts too. The run-end hook still runs and the
// active marker is still cleared (plan 1.5, #391).
import <smmDailyCore.ash>

void stubChoiceAbort() {
 print("CHOICE_CLEANUP_ACTIVE_DURING [" + smmDGet("smm.daily.active") + "]");
 smmDTestInEncounter = true;
 smmDTestChoice = 1328;
 clear(smmDTestChoiceOptions);
 smmDTestChoiceOptions[2] = "speakers";
 smmDTestLeaveAborts = true;
 abort("choice-cleanup fixture: task aborted inside a choice");
}
void stubChoiceRunEnd() { print("CHOICE_CLEANUP_RUNEND"); }

void main() {
 smmDTestMode = true;
 smmDJournalOverride = "smm-daily-test-choicecleanup.txt";
 clear(smmDTestProps);
 smmDJournalLoaded = true;
 smmDJournalWrite();
 smmDSet("smm.daily.profile", "legacy");
 smmDSet("smm.daily.runner", "true");
 SmmDTask t = smmDNewTask("t.choiceabort", 0, "aborts inside a choice");
 t.do_fn = "stubChoiceAbort";
 t.mode_legacy = "on";
 t.mode_plan = "on";
 smmDRegister(t);
 smmDHookRunEnd = "stubChoiceRunEnd";
 try {
  smmDRun("");
 } finally {
  print("CHOICE_CLEANUP_ACTIVE [" + smmDGet("smm.daily.active") + "]");
  print("CHOICE_CLEANUP_EPOCH [" + smmDRunEpoch + "]");
 }
}
