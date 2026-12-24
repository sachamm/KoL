import <smmDailyTasks.ash>
int checks;
int failures;
int casts;
boolean result;
boolean completed;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }
boolean breakfastFixture() { casts += 1; smmDSet("breakfastCompleted", completed); return result; }
void fresh() {
 clear(smmDTestProps);
 smmDSet("smm.daily.active", smmDEpoch());
 smmDTTestBreakfast = "breakfastFixture";
 smmDTaskProblem = ""; casts = 0; result = true; completed = true;
}
void main() {
 smmDTestMode = true;
 fresh(); smmDSet("breakfastCompleted", "true"); smmDTBreakfast();
 check(casts == 0, "ordinary already-completed breakfast is not repeated");
 fresh(); smmDSet("breakfastCompleted", "true"); smmDSet("_smm.daily.breakfastDeferred", "true"); smmDTBreakfast();
 check(casts == 1, "deferred login breakfast runs despite yesterday's complete marker");
 check(smmDGet("_smm.daily.breakfastDeferred") == "false" && smmDTaskProblem == "", "successful native confirmation clears the deferral");
 smmDTBreakfast(); check(casts == 1, "confirmed deferred breakfast does not dispatch twice");
 fresh(); smmDSet("breakfastCompleted", "false"); smmDTBreakfast();
 check(casts == 1 && smmDTaskProblem == "", "unfinished ordinary breakfast is repaired");
 fresh(); result = false; smmDSet("_smm.daily.breakfastDeferred", "true"); smmDTBreakfast();
 check(casts == 1 && smmDTaskProblem == "" && smmDGet("_smm.daily.breakfastDeferred") == "true", "false command result retains deferral and is a shortfall, not a task problem (#419)");
 check(!smmDTBreakfastConfirmed(), "and breakfast stays unconfirmed");
 fresh(); completed = false; smmDSet("_smm.daily.breakfastDeferred", "true"); smmDTBreakfast();
 check(casts == 1 && smmDTaskProblem == "" && smmDGet("_smm.daily.breakfastDeferred") == "true", "incomplete summons cannot clear deferral after a true command result, and are a shortfall (#419)");
 result = true; completed = true; smmDTaskProblem = ""; smmDTBreakfast();
 check(casts == 2 && smmDTaskProblem == "" && smmDGet("_smm.daily.breakfastDeferred") == "false", "explicit retry can confirm and settle breakfast");
 // a failed command that still set breakfastCompleted, with no deferral before it (pre-review P2)
 fresh(); result = false; completed = true; smmDSet("breakfastCompleted", "false"); smmDTBreakfast();
 check(casts == 1 && smmDTaskProblem == "" && smmDGet("_smm.daily.breakfastDeferred") == "true" && !smmDTBreakfastConfirmed(),
  "a false command result stays unconfirmed even when breakfastCompleted was set");
 smmDSet(kSmmDTBootstrapRanKey, smmDEpoch());
 check(!smmDTBootstrapDone(), "so mp.bootstrap stays open after it ran");
 result = true; smmDTBreakfast();
 check(casts == 2 && smmDTBreakfastConfirmed() && smmDTBootstrapDone(), "and a later confirmed breakfast settles it");
 fresh(); smmDTaskProblem = "an earlier problem"; result = false; smmDSet("breakfastCompleted", "false"); smmDTBreakfast();
 check(smmDTaskProblem == "an earlier problem", "an unconfirmed breakfast neither adds a problem nor hides an earlier one");

 // #419: mp.bootstrap is critical, but an unconfirmed breakfast is a shortfall: its done
 // test stays false, so the task stays open and costs no attempt.
 SmmDTask boot = smmDTasks[smmDTaskIndex["mp.bootstrap"]];
 check(smmDIsCriticalTask(boot) && boot.done_fn == "smmDTBootstrapDone", "mp.bootstrap stays critical and has a done test");
 fresh(); smmDSet("breakfastCompleted", "true");
 check(!smmDTBootstrapDone(), "before it runs today, mp.bootstrap is not done, even with breakfast confirmed: the MP restore still runs");
 smmDSet(kSmmDTBootstrapRanKey, smmDEpoch());
 check(smmDTBootstrapDone(), "after it ran with breakfast confirmed, it is done");
 smmDSet("_smm.daily.breakfastDeferred", "true");
 check(!smmDTBootstrapDone(), "an unconfirmed (deferred) breakfast keeps it open");
 smmDSet("_smm.daily.breakfastDeferred", "false"); smmDSet("breakfastCompleted", "false");
 check(!smmDTBootstrapDone(), "an unfinished breakfast keeps it open");
 smmDSet("breakfastCompleted", "true"); smmDSet(kSmmDTBootstrapRanKey, "19990101:0:0");
 check(!smmDTBootstrapDone(), "a run marker from another day does not count");

 if (failures == 0) print("PASS smmDailyBreakfastTest: " + checks + " checks");
 else print("FAILED smmDailyBreakfastTest: " + failures + " of " + checks);
}
