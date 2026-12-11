// Expected aborts; all workers are synthetic and never contact the game.
import <smmDailyCore.ash>
import <smmUnrestricted.ash>
string scenario;
int workers;
int gnChecks;
void changeDay() { smmDTestEpoch = "20000102:0:0"; }
void rolloverStart() { if (scenario == "start") changeDay(); }
void rolloverBefore(string task) { if (scenario == "before") changeDay(); }
void rolloverBody() { workers += 1; if (scenario == "body") changeDay(); }
void unsafeNext() { print("UNSAFE_NEXT_EXECUTED"); }
void gnCheck(boolean ok, string why) {
 gnChecks += 1;
 if (!ok) abort("FAIL good_night rollover: " + why);
}
string gnExtractFunctionBody(string src, string signature) {
 int start = index_of(src, signature);
 if (start < 0) return "";
 int end = index_of(src, "\n}", start);
 if (end < 0) return "";
 return substring(src, start, end + 2);
}
string gnStripLineComments(string body) {
 buffer out;
 foreach idx, rawLine in split_string(body, "\n") {
  int commentPos = index_of(rawLine, "//");
  string code = commentPos >= 0 ? substring(rawLine, 0, commentPos) : rawLine;
  append(out, code);
  append(out, "\n");
 }
 return out.to_string();
}
void checkGoodNightRollover() {
 gnChecks = 0;
 // Pure Bastille warning helper: warns on <= 0 games, empty on > 0, never aborts.
 string warnZero = smmGoodNightBastilleWarning(0);
 string warnNeg = smmGoodNightBastilleWarning(-1);
 gnCheck(warnZero != "" && contains_text(warnZero, "_bastilleGames=0"), "zero Bastille games should return a warning");
 gnCheck(warnNeg != "" && contains_text(warnNeg, "_bastilleGames=-1"), "negative Bastille games should return a warning");
 gnCheck(smmGoodNightBastilleWarning(1) == "", "one Bastille game should produce no warning");
 gnCheck(smmGoodNightBastilleWarning(5) == "", "five Bastille games should produce no warning");

 // Pure rollover dressup guard: allows clean state, refuses open combat or choice.
 gnCheck(smmGoodNightShouldDressRollover(0, false), "clean state (round 0, no choice) should allow rollover dressup");
 gnCheck(!smmGoodNightShouldDressRollover(1, false), "round 1 combat should refuse rollover dressup");
 gnCheck(!smmGoodNightShouldDressRollover(4, false), "mid-combat round should refuse rollover dressup");
 gnCheck(!smmGoodNightShouldDressRollover(-1, false), "non-zero round should refuse rollover dressup");
 gnCheck(!smmGoodNightShouldDressRollover(0, true), "open choice adventure should refuse rollover dressup");
 gnCheck(!smmGoodNightShouldDressRollover(2, true), "combat plus open choice should refuse rollover dressup");

 // Structural contract on good_night() in scripts/smmUnrestricted.ash.
 string src = file_to_buffer("scripts/smmUnrestricted.ash").to_string();
 string body = gnStripLineComments(gnExtractFunctionBody(src, "void good_night()"));
 gnCheck(body != "", "good_night() definition should be readable from scripts/smmUnrestricted.ash");
 gnCheck(!contains_text(body, "assert("), "good_night() must not assert on _bastilleGames or stop before rollover dressup");
 gnCheck(contains_text(body, "smmGoodNightBastilleWarning("), "good_night() should report missing Bastille games via smmGoodNightBastilleWarning()");
 gnCheck(!contains_text(body, "finally"), "good_night() must not rely on ASH finally for rollover dressup");

 int overdrunkPos = index_of(body, "isOverdrunk()");
 int firstDress = index_of(body, "smmGoodNightDressRollover()");
 int secondDress = firstDress >= 0 ? index_of(body, "smmGoodNightDressRollover()", firstDress + 1) : -1;
 gnCheck(overdrunkPos >= 0 && firstDress > overdrunkPos, "good_night() should dress for rollover immediately after checking isOverdrunk()");
 gnCheck(secondDress > firstDress, "good_night() should re-dress for rollover after gear-changing burns");

 string [int] optionalBurns = {
  "basty win",
  "_bastilleGames",
  "stockStore(",
  "smmSpendRun()",
  "useNashCrosbyStill()",
  "burnBuffs()",
  "burnSpleen()",
  "burnFreeUseItems()",
  "burnFreeCombats()",
  "burnInstaKills()",
  "burnFreeMP()",
  "burnFreeCrafting()",
  "burnFreeTurnGen()"
 };
 foreach idx, step in optionalBurns {
  int pos = index_of(body, step);
  gnCheck(pos > firstDress, "early rollover dressup must precede " + step);
 }

 string [int] gearChangingBurns = {
  "burnFreeUseItems()",
  "burnFreeCombats()",
  "burnInstaKills()",
  "burnFreeMP()",
  "burnFreeTurnGen()",
  "latte refill"
 };
 foreach idx, step in gearChangingBurns {
  int pos = index_of(body, step);
  gnCheck(pos >= 0 && secondDress > pos, "final rollover dressup must follow " + step);
 }

 int sausagesPos = index_of(body, "burn_sausages(true)");
 gnCheck(sausagesPos > secondDress, "final rollover dressup must precede burn_sausages(true)");
}
void main(string arg) {
 scenario = arg;
 if (scenario == "goodnight") {
  checkGoodNightRollover();
  print("PASS smmDailyRolloverTest goodnight: " + gnChecks + " checks");
  return;
 }
 if (scenario == "start") checkGoodNightRollover();
 smmDTestMode = true;
 smmDTestEpoch = "20000101:0:0";
 smmDJournalLoaded = true;
 smmDJournalOverride = "smm-test-rollover-" + scenario + ".txt";
 smmDSet("smm.daily.runner", "true");
 // A previous day's crashed marker must not block a deliberate fresh run.
 smmDSet("smm.daily.active", "19991231:0:0");
 smmDHookRunStart = "rolloverStart";
 smmDHookBeforeTask = "rolloverBefore";
 SmmDTask t = smmDNewTask("rollover.fixture", 0, "rollover fixture");
 t.do_fn = "rolloverBody";
 t.mode_plan = "on";
 t.museum = true;
 smmDRegister(t);
 t = smmDNewTask("rollover.next", 0, "must not run after rollover");
 t.do_fn = "unsafeNext";
 t.mode_plan = "on";
 smmDRegister(t);
 try {
  if (scenario == "active") smmDRequireActiveDay();
  if (scenario == "journal") {
   smmDJournalLoad();
   changeDay();
   smmDLog("rollover.fixture", "END", "must not persist in new day");
  }
  if (scenario == "checkpoint") {
   SmmDLine line = smmDLineNow("rollover.fixture", "END", smmDCheckpointNote("old day", 1, true, false, 42, ""));
   changeDay();
   smmDApplyCheckpoint(line);
  }
  smmDRun("");
  print("UNSAFE_NEXT_EXECUTED");
 } finally {
  int ended;
  int wrongDay;
  foreach seq, line in smmDJournal {
   if (line.event == "END") ended += 1;
   if (line.epoch != "20000101:0:0") wrongDay += 1;
  }
  print("ROLLOVER_STATE workers=" + workers + " ended=" + ended + " wrongDay=" + wrongDay
   + " done=" + smmDGet("_smm.daily.done.rollover.fixture") + " museum=" + smmDMuseumTurnsUsed());
 }
}
