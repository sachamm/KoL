// Expected abort: an operator halt on a task that aborts outright is recorded
// as HALT, so the runner's bounded resume leaves the account stopped.
import <smmDailyCore.ash>

void stubHaltAbort() { abort("halt-abort fixture"); }
void stubHaltAfter() { print("UNSAFE_TASK_EXECUTED"); }

void main() {
 smmDTestMode = true;
 smmDJournalOverride = "smm-daily-test-haltabort.txt";
 clear(smmDTestProps);
 smmDJournalLoaded = true;
 smmDJournalWrite();
 smmDSet("smm.daily.profile", "legacy");
 smmDSet("smm.daily.runner", "true");
 SmmDTask t = smmDNewTask("t.haltabort", 0, "aborts");
 t.do_fn = "stubHaltAbort";
 t.mode_legacy = "on";
 t.mode_plan = "on";
 smmDRegister(t);
 SmmDTask after = smmDNewTask("t.haltafter", 1, "must not run");
 after.do_fn = "stubHaltAfter";
 after.mode_legacy = "on";
 after.mode_plan = "on";
 smmDRegister(after);
 smmDSet("smm.daily.halt", "t.haltabort");
 try {
  smmDRun("");
 } finally {
  print("HALT_ABORT_KIND " + smmDGet("_smm.daily.haltKind"));
  print("HALT_ABORT_SETTING [" + smmDGet("smm.daily.halt") + "]");
 }
}
