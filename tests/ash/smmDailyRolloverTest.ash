// Expected aborts; all workers are synthetic and never contact the game.
import <smmDailyCore.ash>
import <smmUnrestricted.ash>
import <smmDailyLegacy.ash>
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
 string body = gnStripLineComments(gnExtractFunctionBody(src, "void good_night(boolean legacyClose)"));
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

 // Pure helper for post-excess-burn rollover redress detection (#263).
 gnCheck(!smmDLGoodNightNeedsRedress(100, 100, 50, 50), "0 turns spent and unchanged adventures should not require redress");
 gnCheck(!smmDLGoodNightNeedsRedress(100, 100, 50, 55), "0 turns spent and increased adventures should not require redress");
 gnCheck(smmDLGoodNightNeedsRedress(100, 101, 50, 50), "advancing total_turns_played should require redress even if adventures stayed flat");
 gnCheck(smmDLGoodNightNeedsRedress(100, 102, 50, 53), "advancing total_turns_played should require redress even if adventures grew");
 gnCheck(smmDLGoodNightNeedsRedress(100, 100, 50, 49), "dropping my_adventures should require redress even if turns_played stayed flat");
 gnCheck(smmDLGoodNightNeedsRedress(100, 105, 50, 45), "spending turns and dropping adventures should require redress");

 string totOutfit = "Trick-or-Treating Tot|hat|wep|off|back|shirt|pants|a1|a2|a3|li'l unicorn costume";
 string farmOutfit = "Jill-of-All-Trades|hat|wep|Drunkula's wineglass|back|shirt|pants|a1|a2|a3|fam";
 gnCheck(!smmDLGoodNightNeedsRedress(100, 100, 50, 50, totOutfit, totOutfit), "unchanged turns, adventures, and outfit should not require redress");
 gnCheck(smmDLGoodNightNeedsRedress(100, 100, 50, 50, totOutfit, farmOutfit), "changed outfit/familiar should require redress even with 0 turns spent");
 gnCheck(smmDLGoodNightNeedsRedress(100, 100, 50, 48, totOutfit, totOutfit), "Beach Comb adventure spend with unchanged outfit should still trigger redress");

 string outfitKey1 = smmDLGoodNightOutfitKey();
 string outfitKey2 = smmDLGoodNightOutfitKey();
 gnCheck(outfitKey1 == outfitKey2 && count(split_string(outfitKey1, "\\|")) == 11, "smmDLGoodNightOutfitKey should capture familiar plus 10 equipment slots deterministically");

 // Structural contract on smmDLGoodNight() and plan-mode delegation (#263).
 string legacySrc = file_to_buffer("scripts/smmDailyLegacy.ash").to_string();
 string dlBody = gnStripLineComments(gnExtractFunctionBody(legacySrc, "void smmDLGoodNight(boolean legacyClose)"));
 gnCheck(dlBody != "", "smmDLGoodNight() definition should be readable from scripts/smmDailyLegacy.ash");
 gnCheck(!contains_text(dlBody, "finally"), "smmDLGoodNight() must not rely on ASH finally for rollover redress");

 int dlGoodNightPos = index_of(dlBody, "good_night(legacyClose)");
 int dlTurnsBeforePos = index_of(dlBody, "total_turns_played()");
 int dlAdvBeforePos = index_of(dlBody, "my_adventures()");
 int dlOutfitBeforePos = index_of(dlBody, "smmDLGoodNightOutfitKey()");
 int dlBurnPos = index_of(dlBody, "smmDLBurnExcess(\"goodnight\")"); // #542: burnOverdrunkExcess() within the time left
 int dlNeedsRedressPos = index_of(dlBody, "smmDLGoodNightNeedsRedress(");
 int dlRedressPos = index_of(dlBody, "smmGoodNightDressRollover()");
 gnCheck(dlGoodNightPos >= 0 && dlBurnPos > dlGoodNightPos, "smmDLGoodNight() should run burnOverdrunkExcess() after good_night()");
 gnCheck(dlTurnsBeforePos > dlGoodNightPos && dlTurnsBeforePos < dlBurnPos, "smmDLGoodNight() should record total_turns_played() before burnOverdrunkExcess()");
 gnCheck(dlAdvBeforePos > dlGoodNightPos && dlAdvBeforePos < dlBurnPos, "smmDLGoodNight() should record my_adventures() before burnOverdrunkExcess()");
 gnCheck(dlOutfitBeforePos > dlGoodNightPos && dlOutfitBeforePos < dlBurnPos, "smmDLGoodNight() should record smmDLGoodNightOutfitKey() before burnOverdrunkExcess()");
 gnCheck(dlNeedsRedressPos > dlBurnPos, "smmDLGoodNight() should check smmDLGoodNightNeedsRedress() after burnOverdrunkExcess()");
 gnCheck(dlRedressPos > dlNeedsRedressPos, "smmDLGoodNight() should call smmGoodNightDressRollover() after checking smmDLGoodNightNeedsRedress()");

 // #417: a failed last rollover dress-up is a task problem, never a finished goodnight.
 // Logged out, KoLmafia ignores property writes, so the recording is checked in the source.
 gnCheck(smmGoodNightRecordDress(true) && !smmGoodNightRecordDress(false), "recording a rollover dressup should return its result");
 string recordBody = gnStripLineComments(gnExtractFunctionBody(src, "boolean smmGoodNightRecordDress(boolean dressed)"));
 gnCheck(contains_text(recordBody, "set_property(kSmmGoodNightDressedKey, dressed.to_string());"), "every rollover dressup result should be written to " + kSmmGoodNightDressedKey + ", replacing an earlier one");
 gnCheck(smmDLGoodNightDressProblem("true") == "", "a recorded successful last dressup is no problem");
 gnCheck(smmDLGoodNightDressProblem("false") != "", "a recorded failed last dressup is a goodnight problem");
 gnCheck(smmDLGoodNightDressProblem("") != "", "no recorded dressup at all is a goodnight problem too");
 string dressBody = gnStripLineComments(gnExtractFunctionBody(src, "boolean smmGoodNightDressRollover()"));
 gnCheck(dressBody != "", "smmGoodNightDressRollover() definition should be readable from scripts/smmUnrestricted.ash");
 int recordedReturns = count(split_string(dressBody, "return smmGoodNightRecordDress\\(")) - 1;
 int allReturns = count(split_string(dressBody, "return ")) - 1;
 gnCheck(recordedReturns == 2 && allReturns == 2, "every return of smmGoodNightDressRollover() should record its result (skipped for an open encounter, and the maximize result)");
 int dlResetPos = index_of(dlBody, "set_property(kSmmGoodNightDressedKey, \"\")");
 int dlProblemPos = index_of(dlBody, "smmDLGoodNightDressProblem(get_property(kSmmGoodNightDressedKey))");
 gnCheck(dlResetPos >= 0 && dlResetPos < dlGoodNightPos, "smmDLGoodNight() should forget an earlier attempt's dressup result before good_night()");
 gnCheck(dlProblemPos > dlRedressPos, "smmDLGoodNight() should read the last dressup result after its final redress");
 gnCheck(index_of(dlBody, "smmDTaskProblem = dressProblem") > dlProblemPos, "smmDLGoodNight() should turn a failed last dressup into a task problem");
 int dlFenceBlockPos = index_of(dlBody, "smmDLExcessFenceBlocked()");
 gnCheck(dlFenceBlockPos > dlNeedsRedressPos && dlFenceBlockPos < dlRedressPos && index_of(dlBody, "smmGoodNightRecordDress(false)", dlFenceBlockPos) > dlFenceBlockPos,
  "smmDLGoodNight() should leave the gear alone and record a failed dressup while fenced items remain unreconciled after the excess burn");
 int dlBufferReturn = index_of(dlBody, "return;", index_of(dlBody, "smmDRolloverBufferMinNow()"));
 gnCheck(dlBufferReturn < 0, "the rollover-buffer branch of smmDLGoodNight() must not return before the dressup result is checked");
 SmmDTask gnTask = smmDNewTask("goodnight", 6, "fixture");
 gnCheck(smmDIsCriticalTask(gnTask) && smmDIsTeardownTask(gnTask), "goodnight stays a teardown task: its problem blocks only itself, and the closing tasks still run");

 gnCheck(contains_text(legacySrc, "void smmDLGoodNight() { smmDLGoodNight(true); }") && contains_text(src, "void good_night() { good_night(true); }"), "zero-argument calls preserve legacy close");
 gnCheck(contains_text(body, "if (legacyClose) {\n\t\tstockStore(gkStoreHeartbeat);\n\t\tsmmSpendRun();\n\t}"), "legacy alone stocks and spends in goodnight");
 gnCheck(contains_text(body, "if (legacyClose || !smmDFCRetiresLegacyBurn()) burnFreeCrafting();"), "legacy always burns and plan follows retirement");
 gnCheck(!smmDFCRetiresLegacyBurnFrom("report", "false") && smmDFCRetiresLegacyBurnFrom("act", "false") && smmDFCRetiresLegacyBurnFrom("off", "true"), "plan retirement is opt-in or act");
 gnCheck(smmDLGoodNightOutfitKey()==smmDailyOutfitKey(),"recovery compares the same complete outfit");
 gnCheck(smmDailyOutfitKey() == outfitKey1 && kSmmDRolloverDressedKey == kSmmGoodNightDressedKey && kSmmDRolloverDressedKey == "_smm.daily.rolloverDressed", "core and legacy share outfit evidence");
 string newSrc = gnStripLineComments(file_to_buffer("scripts/smmDailyNew.ash").to_string());
 gnCheck(contains_text(newSrc, "void smmDNGoodNight() { smmDLGoodNight(false); }"), "plan-mode smmDNGoodNight() should delegate to smmDLGoodNight()");

 string tasksSrc = gnStripLineComments(file_to_buffer("scripts/smmDailyTasks.ash").to_string());
 gnCheck(contains_text(tasksSrc, "\"goodnight\"") && contains_text(tasksSrc, "\"smmDNGoodNight\", \"smmDLGoodNight\""), "goodnight task should wire both plan and legacy profiles through smmDNGoodNight/smmDLGoodNight");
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
