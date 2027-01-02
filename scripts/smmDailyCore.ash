// smmDaily: the engine. See docs/daily-script.md and docs/daily-script-plan.md.
//
// This file imports only KoLUtils' smmResourcePlanner.ash (no game actions,
// for smmGameDate) and touches no game state beyond reading the
// character's status, so it can be tested in a logged-out KoLmafia
// (tests/ash/). Everything that spends, casts or adventures lives in the task
// files, which the engine calls by name.
//
// A day is a list of tasks in a fixed order. Each task has a mode:
//   off     never runs
//   dry     prints what it would do
//   legacy  runs today's code (the block lifted from dailyGrind)
//   on      runs the new implementation, where there is one
// A task's mode is smm.daily.task.<id> when that is set, else the default of
// the active profile (smm.daily.profile = legacy | plan).

import <smmResourcePlanner.ash>

// ---------------------------------------------------------------------------
// Property seam: tests read and write a map instead of real preferences.

boolean smmDTestMode;
string [string] smmDTestProps;
string smmDTestEpoch; // tests only: simulate rollover without a live account
string smmDRunEpoch;

string smmDGet(string name) {
	if (smmDTestMode) return (smmDTestProps contains name) ? smmDTestProps[name] : "";
	return get_property(name);
}

// smmDCombatPrepare's mark when a pre-fight heal fell short (turns|location|
// target|HP|MP). Set in smmDailyGate.ash; cleared when a task starts and read
// by smmDCloseInterrupted (issue #378).
string kSmmDHealShortKey = "_smm.daily.healShort";
// Critical tasks a heal shortfall fails for the day instead of exhausting it:
// forced.nc's heal check stopped the whole day on 2026-12-19 (#378, plan 1.4),
// and garbo runs fine without its forced noncombats. forced.nc is no longer
// critical at all (#419), so every failure of it is soft; it stays listed so
// the heal-short rule holds if it is ever made critical again.
boolean [string] kSmmDHealSoftCriticalIds = $strings[forced.nc];
string kSmmDHealShortProblem = "pre-fight heal fell short";
boolean smmDHealSoftFailure(string taskId, string error) {
	return (kSmmDHealSoftCriticalIds contains taskId) && error.starts_with(kSmmDHealShortProblem);
}
void smmDSet(string name, string value) {
	if (smmDTestMode) smmDTestProps[name] = value;
	else set_property(name, value);
}

string kSmmDHaltKindKey = "_smm.daily.haltKind";

int smmDHaltRank(string kind) {
	if (kind == "IO") return 6; // KoLmafia cannot write a data file: nothing can be recorded, so nothing may act
	if (kind == "INVARIANT") return 5;
	if (kind == "HALT") return 4; // an operator's smm.daily.halt outranks a failure: nothing automatic follows it
	if (kind == "CRITICAL_EXHAUSTED") return 3;
	if (kind == "TASK_ABORT") return 2;
	if (kind == "TASK_STOP") return 1;
	return 0;
}

// "" clears; otherwise the most serious kind of the run is kept, so a
// teardown task after CRITICAL_EXHAUSTED cannot turn it into a resumable one.
void smmDSetHaltKind(string kind) {
	string current = smmDGet(kSmmDHaltKindKey);
	if (kind != "" && smmDHaltRank(current) >= smmDHaltRank(kind)) return;
	smmDSet(kSmmDHaltKindKey, kind);
	if (kind != "") print("SMM_DAILY_HALT_" + kind, kind == "IO" || kind == "INVARIANT" || kind == "CRITICAL_EXHAUSTED" ? "red" : "orange");
}

// A journal that cannot be read or written is an invariant breach: classify it
// before aborting, so the runner neither resumes nor changes gear afterwards.
// Unlike preflight, an invariant abort records its kind even in a dry run: a broken
// journal or fence is real state, and the runner clears the kind at login.
void smmDJournalAbort(string message) {
	smmDSetHaltKind("INVARIANT");
	abort(message);
}

// A data file KoLmafia refused to write, after the retries (plan 1.2, #391).
// ASH cannot see KoLmafia's root, so the line names the file under data/;
// the runner adds the canonical path and KoLmafia's "Local Directory".
void smmDJournalIoAbort(string file, string message) {
	smmDSetHaltKind("IO");
	print("SMM_DAILY_HALT_IO file=data/" + file + " (KoLmafia's data directory under the Local Directory it printed at startup)", "red");
	abort(message);
}

// ---------------------------------------------------------------------------
// Settings: each one declared once, read as smm.daily.<name>.

record SmmDSetting {
	string fallback;
	string about;
};
SmmDSetting [string] smmDSettings;

boolean smmDDeclare(string name, string fallback, string about) {
	SmmDSetting s;
	s.fallback = fallback;
	s.about = about;
	smmDSettings[name] = s;
	return true;
}

string smmDSetting(string name) {
	string explicit = smmDGet("smm.daily." + name);
	if (explicit != "") return explicit;
	return (smmDSettings contains name) ? smmDSettings[name].fallback : "";
}

// A setting that is not a whole number (a typo such as "1OO") falls back to
// its declared default instead of to_int()'s silent partial parse.
int smmDSettingInt(string name) {
	string value = smmDSetting(name);
	// is_integer accepts digits beyond a 64-bit int, which to_int reads as 0.
	if (value == "" || (is_integer(value) && length(value) < 19)) return value.to_int();
	string fallback = (smmDSettings contains name) ? smmDSettings[name].fallback : "";
	print("smmDaily: smm.daily." + name + " = \"" + value + "\" is not a whole number; using " + (fallback == "" ? "0" : fallback) + ".", "orange");
	return is_integer(fallback) ? fallback.to_int() : 0;
}
// ASH's == is case-sensitive, so "True" is read as true too; anything other
// than true or false falls back to the declared default with a warning.
boolean smmDSettingBool(string name) {
	string value = smmDSetting(name).to_lower_case();
	if (value == "true" || value == "false" || value == "") return value == "true";
	string fallback = (smmDSettings contains name) ? smmDSettings[name].fallback.to_lower_case() : "false";
	print("smmDaily: smm.daily." + name + " = \"" + smmDSetting(name) + "\" is not true or false; using " + fallback + ".", "orange");
	return fallback == "true";
}

boolean smmDCoreSettings =
	smmDDeclare("profile", "plan", "legacy = today's code in the new order; plan = the plan's target (garbo as the Meat engine, Oasis and sandworms off)")
	&& smmDDeclare("runner", "false", "true on the one machine that runs the day; anywhere else 'run' is a dry run. Never put this in smm-prefs.txt")
	&& smmDDeclare("dryRun", "false", "true makes every 'run' a dry run")
	&& smmDDeclare("ccs", "unrestricted", "the custom combat script every task starts with; a garbo run that stops early can leave its own (grimoire_macro) behind")
	&& smmDDeclare("museumTurns", "100", "most paid turns a day for the Museum grinds (beer lens, ghost costume, Spacegate, FantasyRealm, PirateRealm, Daily Dungeon, Drip, Gingerbread)")
	&& smmDDeclare("garboLeaveTurns", "10", "adventures garbo leaves unspent (garbo -N); also what a paid task must leave")
	&& smmDDeclare("garboArgs", "", "extra garbo arguments; ascend, workshed= and quick are refused")
	&& smmDDeclare("garboReserveTurns", "30", "adventures a Museum grind must leave for garbo, on top of garboLeaveTurns, while the garbo task is on")
	&& smmDDeclare("mpFloor", "2000", "MP to restore to after breakfast, from free sources only")
	&& smmDDeclare("combatMpBudget", "5000", "unused since 2026-12-03: overdrunk fights use owned MP restorers only and buy none")
	&& smmDDeclare("accessTolerancePercent", "0", "how much further above its average sale price a purchase of the day's ticket to Dinseylandfill may be before the closing price audit reports it, in percent, 0 to 10, on top of the 10% every buy may pay. garbo buys the ticket at its own limit and is not held by this. 0 keeps the general price cap")
	&& smmDDeclare("mpLow", "400", "no task starts under this much MP while a free restore is left")
	&& smmDDeclare("healRounds", "5", "rounds of the worst expected hit of a zone's monsters to heal for before a fight, on top of the combat script's HP abort line")
	&& smmDDeclare("rolloverBufferMin", "10", "no turn-spending task starts this close to rollover")
	&& smmDDeclare("crimboLastCallMin", "25", "plan v5 1.12(a) last call: on a labyrinth day the sober cutoff, in minutes before rollover, in place of rolloverBufferMin (never shorter) at every site that reads it; garbo.final and diet.finish run garbo for a turn count that ends by it, under garbo_rolloverBuffer = this - 5. 0 = rolloverBufferMin and garbo -<stop point> as before")
	&& smmDDeclare("crimboGarboMinTurns", "40", "plan v5 1.12(f) ticket guard: without Dinsey access no garbo call without nobarf (garbo.final, diet.finish's garbo, the overdrunk burn's garbo sink) is launched for fewer turns unless the turn split priced the ticket; garbo.final and diet.finish still run when the call reaches the stop point and the spend-down cannot take the turns. 0 = no guard")
	&& smmDDeclare("garboFence", "true", "true closets smm.daily.fenceItems (plus Cincho de Mayo while Fiesta Exits remain) while garbo runs (D1a); false leaves garbo every item")
	&& smmDDeclare("fenceItems", "inflammable leaf|drum machine", "base items closeted while garbo runs, separated by | (D1a drops Special Seasoning under garbo nodiet; Cincho de Mayo is added dynamically while Fiesta Exits remain)")
	&& smmDDeclare("garboValueItems", "", "items written to garbo's price overrides (data/garbo_item_values.json) before garbo runs, separated by |. Bare item names use their liquid value (0.9 x average sale price, cut by how long the surplus takes to sell); explicit item=value entries (including 0, e.g. knucklebone=500|LED block) set a fixed Meat override directly. Empty writes {}, so garbo uses its own prices")
	&& smmDDeclare("garboAutoConfirm", "true", "use garbo's documented default answers while smmdaily runs it (Sacha approved 2026-12-03); false retains interactive questions")
	&& smmDDeclare("garboNoDiet", "true", "inject nodiet into garbo, garbo.final and diet.finish spend-downs so diet.ash is the single diet owner (D2); false lets garbo manage diet")
	&& smmDDeclare("meatReserve", "0", "Meat left on hand by four Crimbo readers: crimbo.vapor's mall buy cap, the labyrinth's vapor mall headroom, the Crimbo-day diet budget cap and the pickaxe ladder (with smm.spend.meatReserve, the larger). Separate from smm.spend.meatReserve, which only the Display Case portfolio uses")
	&& smmDDeclare("maxAttempts", "2", "times a task may start in one day before it is marked failed")
	&& smmDDeclare("museumVerifyLookups", "10", "fresh Museum requests for changed case items at close, bounded to 20; unmatched or unqueried rows remain unverified")
	&& smmDDeclare("daycarePaidTurns", "0", "opt-in paid Daycare investment; maximum 3 smmdaily turns a day, default 0 retains the free first scavenge without assuming a profitable stat return")
	&& smmDDeclare("halt", "", "set before a run: stop after this task, then clear this setting");

// Kill switches (plan 1.7, #391): every new acting Crimbo path is behind a
// boolean setting smm.daily.<switchName>, on only when it reads exactly
// "true". A new path ships off; the supervised day of plan 0.5 switches it on.
// The paths merged with #385-387 (spend-down, grid, deferred vapor) were
// already on by default, so their declared default stays true: setting
// "false" (or anything but "true") turns them off.
string [int] kSmmDSwitches = {
	1: "crimboSpendDown", 2: "crimboGrid", 3: "crimboVaporDeferred", 4: "crimboResistBoost",
	5: "crimboTurnSplit", 6: "crimboDietGems", 7: "crimboStorePricing", 8: "crimboArbitrage"
};
boolean smmDSwitchSettings =
	smmDDeclare("crimboSpendDown", "true", "kill switch (plan 1.7): diet.finish spends down in the Crimbo labyrinth before garbo; merged with #385-387, on by default")
	&& smmDDeclare("crimboGrid", "true", "kill switch (plan 1.7): the diet values turns with the Crimbo curve grid; off plans with the single turn value. Merged with #385-387, on by default")
	&& smmDDeclare("crimboVaporDeferred", "true", "kill switch (plan 1.7): a chicken vapor not worth buying early is retried once with rubies after the labyrinth; merged with #385-387, on by default")
	&& smmDDeclare("crimboResistBoost", "false", "kill switch (plan 1.7, plan 2.2): buy resistance for hot labyrinth rooms; off until its supervised day")
	&& smmDDeclare("crimboTurnSplit", "false", "kill switch (plan 1.7): split the day's turns between the labyrinth and garbo by marginal value; off until its supervised day")
	&& smmDDeclare("crimboDietGems", "false", "kill switch (plan 1.7): source diet items with Hell gems; off until its supervised day")
	&& smmDDeclare("crimboStorePricing", "false", "kill switch (plan 1.7): reprice listed Crimbo items automatically; off until its supervised day")
	&& smmDDeclare("crimboArbitrage", "false", "kill switch (plan 1.7): buy Crimbo items to resell; off until its supervised day");

// On only when the setting (or its declared default) is exactly "true".
boolean smmDSwitchOn(string name) {
	return smmDSetting(name) == "true";
}

boolean smmDForceDry; // the 'dry' command
boolean smmDReadOnly; // set by 'decisions' so readiness probes never fetch or mutate prefs
boolean smmDSetReadOnly(boolean on) {
	boolean prev = smmDReadOnly;
	smmDReadOnly = on;
	return prev;
}

boolean smmDIsDryRun() {
	return smmDForceDry || smmDSettingBool("dryRun") || !smmDSettingBool("runner");
}

// ---------------------------------------------------------------------------
// Day key. smmGameDate() dates the KoL day, so a run that crosses this
// computer's midnight keeps one key until the next rollover; the resource
// planner keys on the same date.

string smmDEpoch() {
	if (smmDTestMode && smmDTestEpoch != "") return smmDTestEpoch;
	return smmGameDate() + ":" + my_ascensions() + ":" + my_id();
}

boolean smmDGarboRanTodayFrom(string completed, string doneMarker, string epoch) {
	return completed != "" || (epoch != "" && doneMarker == epoch);
}

boolean smmDGarboRanToday() {
	return smmDGarboRanTodayFrom(smmDGet("_garboCompleted"), smmDGet("_smm.daily.done.garbo"), smmDEpoch());
}

string smmDSpendReadyFrom(boolean garboDone, string garboMode, string override) {
	if (garboDone || garboMode == "off" || garboMode == "dry" || override == "true") return "";
	return "garbo has not finished today: its buys come out of the same allowance (smmdaily retry garbo, or smm.daily.spendBeforeGarbo=true)";
}

string smmDSpendReady() {
	return smmDSpendReadyFrom(smmDGarboRanToday(), smmDGet("smm.daily.task.garbo"), smmDGet("smm.daily.spendBeforeGarbo"));
}

string smmDailyOutfitKey() {
	buffer key;
	key.append(my_familiar().to_string());
	foreach sl in $slots[hat, weapon, off-hand, back, shirt, pants, acc1, acc2, acc3, familiar] {
		key.append("|");
		key.append(equipped_item(sl).to_string());
	}
	return key.to_string();
}

string kSmmGoodNightDressedKey = "_smm.daily.rolloverDressed";
string kSmmDRolloverDressedKey = kSmmGoodNightDressedKey;

boolean smmDFCSettingsCore =
	smmDDeclare("freeCrafts", "report", "off or report (act is locked to reporting)")
	&& smmDDeclare("freeCraftsMuseum", "report", "off or report, Museum execution requires separate authorization")
    && smmDDeclare("freeCraftsSellBelowFirst", "false", "proposed crafted-copy exception, disabled")
    && smmDDeclare("freeCraftsMaxDailyCash", "250000", "separate proposed daily craft cash ceiling")
    && smmDDeclare("freeCraftsUntradeableBudget", "0", "proposed untradeable craft ceiling")
    && smmDDeclare("retireLegacyFreeCrafting", "false", "skip the old plan goodnight free-crafting burn");

string smmDFCNormalizeMode(string raw) {
	string s = replace_all(create_matcher("^\\s+|\\s+$", raw), "").to_lower_case();
	return s == "off" || s == "act" ? s : "report";
}

boolean smmDFCRetiresLegacyBurnFrom(string fcMode, string retireSetting) {
	return retireSetting == "true" || fcMode == "act";
}

boolean smmDFCRetiresLegacyBurn() {
	return smmDFCRetiresLegacyBurnFrom(smmDFCNormalizeMode(smmDSetting("freeCrafts")), smmDSetting("retireLegacyFreeCrafting"));
}

void smmDRequireEpoch(string expected) {
	if (expected != "" && expected != smmDEpoch()) {
		if (!smmDIsDryRun()) smmDSetHaltKind("INVARIANT");
		abort("smmDaily: game day changed; no further task action or completion checkpoint is authorized. Inspect the interrupted run. If no smmdaily run is still running, use 'smmdaily reset' to clear its stale run lock before manual adventuring, or 'smmdaily run' to start today's run.");
	}
}

// Separate pre-adventure invocations cannot see the engine's local variables.
// A fresh engine run deliberately claims today's epoch; a stale active marker
// must never authorize another adventure or recovery on a newly reset day.
void smmDRequireActiveDay() {
	smmDRequireEpoch(smmDRunEpoch != "" ? smmDRunEpoch : smmDGet("smm.daily.active"));
}

// ---------------------------------------------------------------------------
// Journal: one line per event, appended and written at once. The intent
// (BEGIN) is on disk before the task runs, so an interrupted task shows as a
// BEGIN with no END. The spending totals do not live here: they are in the
// _smm.spend.* preferences, so a lost journal never reads as "nothing spent".

record SmmDLine {
	string epoch;
	string at;
	string task;
	string event;   // BEGIN END SKIP DRY DONE FAIL STOP NOTE GAP
	int turns;      // total_turns_played()
	int adventures; // my_adventures()
	int meat;       // Meat on hand, in the closet and in storage
	int mp;
	string note;
};
SmmDLine [int] smmDJournal;
boolean smmDJournalLoaded;
string smmDJournalEpoch;
string smmDJournalOverride; // tests
boolean smmDTestRejectJournalWrite; // tests: prove no action follows failed intent persistence

string smmDJournalFile() {
	if (smmDJournalOverride != "") return smmDJournalOverride;
	return "smm-daily-" + my_id() + ".txt";
}

int smmDJournalNext() {
	int last = 0;
	foreach seq in smmDJournal if (seq > last) last = seq;
	return last + 1;
}

string smmDJournalArchiveFile(string epoch) {
 if (!create_matcher("^[0-9-]+:[0-9-]+:[0-9-]+$", epoch).find()) smmDJournalAbort("smmDaily: invalid journal epoch");
 return smmDJournalFile().replace_string(".txt", "-" + epoch.replace_string(":", "-") + ".txt");
}

// Journal writes get kSmmDJournalWriteAttempts tries about a second apart
// (plan 1.2, #391): a file briefly held by a backup or a scanner is not a
// lost day. A refusal that outlasts them (on 2026-12-21 KoLmafia refused a new
// file "not within KoLmafia's directories") is SMM_DAILY_HALT_IO.
int kSmmDJournalWriteAttempts = 3;
int smmDTestJournalRejects;   // tests: refuse this many writes, then accept
int smmDJournalWriteTries;    // tests: attempts made by the last save

boolean smmDJournalSaveOnce(SmmDLine [int] lines, string file) {
 if (smmDTestMode && smmDTestRejectJournalWrite) return false;
 if (smmDTestMode && smmDTestJournalRejects > 0) {
  smmDTestJournalRejects -= 1;
  return false;
 }
 return map_to_file(lines, file);
}

boolean smmDJournalSave(SmmDLine [int] lines, string file) {
 smmDJournalWriteTries = 0;
 for attempt from 1 to kSmmDJournalWriteAttempts {
  smmDJournalWriteTries = attempt;
  if (smmDJournalSaveOnce(lines, file)) return true;
  if (attempt < kSmmDJournalWriteAttempts) {
   print("smmDaily: could not write data/" + file + " (attempt " + attempt + " of " + kSmmDJournalWriteAttempts + "); trying again.", "orange");
   if (!smmDTestMode) waitq(1);
  }
 }
 return false;
}

void smmDJournalSaveOrHalt(SmmDLine [int] lines, string file, string message) {
 if (!smmDJournalSave(lines, file)) smmDJournalIoAbort(file, message);
}

void smmDJournalWrite() {
 smmDRequireEpoch(smmDRunEpoch);
 smmDRequireEpoch(smmDJournalEpoch);
 // Archive first: a truncated compatibility file can be recovered next run.
 string message = "smmDaily: could not write the journal; no further task is authorized";
 smmDJournalSaveOrHalt(smmDJournal, smmDJournalArchiveFile(smmDEpoch()), message);
 smmDJournalSaveOrHalt(smmDJournal, smmDJournalFile(), message);
}

SmmDLine smmDLineNow(string task, string event, string note) {
	SmmDLine line;
	line.epoch = smmDEpoch();
	line.at = now_to_string("HH:mm:ss");
	line.task = task;
	line.event = event;
	line.turns = total_turns_played();
	line.adventures = my_adventures();
	line.meat = my_meat() + my_closet_meat() + my_storage_meat();
	line.mp = my_mp();
	line.note = note;
	return line;
}

// Loads today's lines. Lines from an earlier day move to a "-prev" file. If
// fewer lines come back than this day has written (the file was lost, or cut
// short), a GAP line records it instead of the day silently starting again.
void smmDJournalLoad() {
	smmDRequireEpoch(smmDRunEpoch);
	if (smmDJournalLoaded) {
		if (smmDJournalEpoch == "") smmDJournalEpoch = smmDEpoch();
		smmDRequireEpoch(smmDJournalEpoch);
		return;
	}
	smmDJournalEpoch = smmDEpoch();
	smmDJournalLoaded = true;
	SmmDLine [int] stored;
	file_to_map(smmDJournalFile(), stored);
	SmmDLine [int] earlier;
	string epoch = smmDEpoch();
	clear(smmDJournal);
	foreach seq, line in stored {
		if (line.epoch == epoch) smmDJournal[seq] = line;
		else earlier[seq] = line;
	}
 if (count(earlier) > 0) {
  boolean [string] epochs;
  foreach seq, line in earlier epochs[line.epoch] = true;
  foreach oldEpoch in epochs {
   SmmDLine [int] archive;
   file_to_map(smmDJournalArchiveFile(oldEpoch), archive);
   foreach seq, line in earlier if (line.epoch == oldEpoch) archive[seq] = line;
   smmDJournalSaveOrHalt(archive, smmDJournalArchiveFile(oldEpoch), "smmDaily: could not archive the earlier journal");
  }
  smmDJournalSaveOrHalt(earlier, smmDJournalFile().replace_string(".txt", "-prev.txt"), "smmDaily: could not preserve the previous journal");
 }
 SmmDLine [int] recovered;
 file_to_map(smmDJournalArchiveFile(epoch), recovered);
 foreach seq, line in recovered if (line.epoch == epoch) smmDJournal[seq] = line;
	int written = smmDGet("_smm.daily.journalLines").to_int();
	if (count(smmDJournal) < written) {
		smmDJournal[max(written, smmDJournalNext())] = smmDLineNow("journal", "GAP",
			"expected " + written + " lines for today, found " + count(smmDJournal) + "; spending totals are kept in preferences and are unaffected");
		print("smmDaily: today's journal is missing lines (found " + count(smmDJournal) + " of " + written + ").", "orange");
	}
	if (count(earlier) > 0 || count(smmDJournal) != count(stored)) smmDJournalWrite();
}

SmmDLine smmDLog(string task, string event, string note) {
	smmDJournalLoad();
	SmmDLine line = smmDLineNow(task, event, note);
	smmDJournal[smmDJournalNext()] = line;
	smmDJournalWrite();
	smmDSet("_smm.daily.journalLines", count(smmDJournal));
	return line;
}

// The journal line of the last BEGIN that has no END after it, 0 when every
// task that began also ended.
int smmDJournalOpenSeq() {
	smmDJournalLoad();
	int open = 0;
	foreach seq, line in smmDJournal {
		if (line.event == "BEGIN") open = seq;
		else if (line.event == "END" && open > 0 && line.task == smmDJournal[open].task) open = 0;
	}
	return open;
}

string smmDJournalOpenTask() {
	int open = smmDJournalOpenSeq();
	return open > 0 ? smmDJournal[open].task : "";
}

// Journal checkpoints are the authority after a process crash. Preferences
// are a cache: they may not have reached disk after the durable END did.
// Keep the existing record columns readable by older journal tools.
string smmDCheckpointNote(string note, int tries, boolean done, boolean failed, int museum, string error) {
 return note + "; engine-v1 " + tries + "|" + done + "|" + failed + "|" + museum + "|" + url_encode(error);
}

void smmDApplyCheckpoint(SmmDLine line) {
 smmDRequireEpoch(line.epoch);
 matcher state = create_matcher("; engine-v1 ([0-9]+)\\|(true|false)\\|(true|false)\\|([0-9]+)\\|([^\\r\\n]*)$", line.note);
 if (!state.find()) return; // pre-checkpoint journals keep their existing preferences
 smmDSet("_smm.daily.tries." + line.task, state.group(1));
 smmDSet("_smm.daily.done." + line.task, state.group(2) == "true" ? line.epoch : "");
 smmDSet("_smm.daily.failed." + line.task, state.group(3) == "true" ? line.epoch : "");
 smmDSet("_smm.daily.museumTurnsUsed", state.group(4));
 smmDSet("_smm.daily.error." + line.task, url_decode(state.group(5)));
}

void smmDRecoverState() {
 smmDJournalLoad();
 foreach seq, line in smmDJournal {
  if (line.event == "GAP") {
   smmDSetHaltKind("INVARIANT");
   abort("smmDaily: journal gap requires reconciliation from a backup before more tasks may run");
  }
  smmDApplyCheckpoint(line);
 }
}

void smmDCheckpoint(string task, string event, string note, int tries, boolean done, boolean failed, int museum, string error) {
 SmmDLine saved = smmDLog(task, event, smmDCheckpointNote(note, tries, done, failed, museum, error));
 smmDApplyCheckpoint(saved); // only after both journal copies are durable
}

void smmDRetry(string task) {
 smmDRecoverState();
 smmDCheckpoint(task, "RETRY", "retry requested", 0, false, false, smmDGet("_smm.daily.museumTurnsUsed").to_int(), "");
}

// ---------------------------------------------------------------------------
// Tasks

record SmmDTask {
	string id;
	int phase;
	string about;
	string ready_fn;    // string fn(): "" when it can run now, else why not
	string done_fn;     // boolean fn(): the game says it is done. "" = the engine's own flag only
	string do_fn;       // void fn(): the new implementation. "" = none yet
	string legacy_fn;   // void fn(): today's code. "" = none
	boolean spends_turns;
	boolean on_is_free; // the new implementation spends no turns, though the legacy one does
	int need;           // adventures the grind takes to finish; it does not start with fewer. 0 = no minimum
	string need_fn;     // int f(): the same, worked out from the game state, used in place of need
	boolean museum;     // counts against smm.daily.museumTurns
	boolean repeatable; // runs on every 'run' (bookkeeping), never marked done
	boolean nobuy;      // never buys: KoLmafia's automatic buying is off while it runs
	boolean critical;   // core path task: failure stops the run and exhausts after kSmmDCriticalMaxAttempts
	string mode_legacy; // default mode in the legacy profile
	string mode_plan;   // default mode in the plan profile
};
SmmDTask [int] smmDTasks;
int [string] smmDTaskIndex;

int kSmmDCriticalMaxAttempts = 2;
// Only tasks whose failure makes later work unsafe are critical (#419, Sacha's
// decision of 2026-12-23). forced.nc and breakfast.second are ordinary tasks:
// garbo needs neither, so two failures skip only that task for the day.
// mp.bootstrap stays critical, but a breakfast summon it cannot confirm is a
// shortfall (it stays open and costs no attempt), not a failure.
boolean [string] kSmmDCriticalTaskIds = $strings[day.open, mp.bootstrap, diet, garbo, diet.turngen, garbo.final, diet.finish, goodnight, close.unfence, close.book, close.report];

boolean smmDIsCriticalTask(SmmDTask t) {
	return t.critical || (kSmmDCriticalTaskIds contains t.id);
}

// Rollover preparation, unfencing and the closing books still run after a
// critical task is exhausted: the run skips to them instead of stopping. None
// of them spends the day: goodnight is ready only once the character is
// already overdrunk (smmDTOverdrunkReady), so it never drinks the nightcap.
// A failing teardown task blocks only itself and never stops the others.
// Plan v5 1.12(c) (#523): the rollover outfit (close.outfit), crimbo.shop.close
// and crimbo.store join them, so a cut day still dresses for rollover, makes its
// gem rows and lists its gems (2026-12-22 skipped all three).
boolean [string] kSmmDTeardownTaskIds = $strings[goodnight, close.unfence, close.outfit, garden.close, close.book, crimbo.shop.close, crimbo.store, close.report];
boolean smmDTeardownOnly; // set for the rest of a run once a critical task is exhausted
// Plan v5 1.12(e) (#523): on a labyrinth day the exhaustion of a critical task
// before the labyrinth (or of garbo.final) keeps crimbo.labyrinth and the
// finish (every nightcap and close task) as well as the teardown tasks.
boolean smmDFinishOnly;
// boolean fn(string id, boolean exhausted), set by the task files: whether a
// failure of the task (exhausted: its last attempt) lets the run go on to the
// finish instead of stopping it or skipping to teardown.
string smmDHookFinishGoesOn;
boolean smmDFinishGoesOn(string id, boolean exhausted) {
	return smmDHookFinishGoesOn != "" && call boolean smmDHookFinishGoesOn(id, exhausted);
}

boolean smmDIsTeardownTask(SmmDTask t) {
	return kSmmDTeardownTaskIds contains t.id;
}
// crimbo.store.lab (1.12 d, #524) is the labyrinth's own store pass.
boolean smmDIsFinishTask(SmmDTask t) { return t.id == "crimbo.labyrinth" || t.id == "crimbo.store.lab" || t.phase >= 6; }
// The task may run in a run that has skipped to teardown (or to the finish).
boolean smmDRunsAfterExhaustion(SmmDTask t) {
	return smmDIsTeardownTask(t) || (smmDFinishOnly && smmDIsFinishTask(t));
}

int smmDTaskMaxAttempts(SmmDTask t) {
	return smmDIsCriticalTask(t) ? kSmmDCriticalMaxAttempts : smmDSettingInt("maxAttempts");
}

boolean smmDIsFenceProblem(string text) {
	return text.contains_text("fenced items remain unreconciled")
		|| text.contains_text("pending fence transfer")
		|| text.contains_text("ambiguous pending fence")
		|| text.contains_text("unreadable fence records")
		|| text.contains_text("conflicting fence records")
		|| text.contains_text("invalid legacy fence record");
}

// The day's ticket to Dinseylandfill opens the Barf Mountain turns garbo farms,
// and the mall's lowest listing often sits a little over the average of recent
// sales. In the closing price audit (smmDPriceCheck) its ceiling average is
// raised by smm.daily.accessTolerancePercent (0 to 10; the default 0 changes
// nothing) before the general price cap (smmPriceCap, the average plus 10%)
// applies. Every other item keeps the plain average.
float smmDAccessCeiling(float average, int tolerancePercent) {
	return average > 0 ? average * (100 + min(10, max(0, tolerancePercent))) / 100.0 : 0.0;
}

float smmDCeilingAverage(item it, float average) {
	if (it != $item[one-day ticket to Dinseylandfill]) return average;
	return smmDAccessCeiling(average, smmDSettingInt("accessTolerancePercent"));
}

string [int] smmDPhaseNames = {0: "preflight", 1: "breakfast", 2: "free", 3: "grinds", 4: "completion", 5: "garbo", 6: "nightcap", 7: "close"};
// From this phase on, tasks spend the adventures held back for the end of the
// day: garbo, then the nightcap.
int kSmmDPhaseGarbo = 5;

SmmDTask smmDNewTask(string id, int phase, string about) {
	SmmDTask t;
	t.id = id;
	t.phase = phase;
	t.about = about;
	t.mode_legacy = "legacy";
	t.mode_plan = "legacy";
	return t;
}

void smmDRegister(SmmDTask t) {
	if (smmDTaskIndex contains t.id) abort("smmDaily: task " + t.id + " is registered twice");
	int at = count(smmDTasks);
	if (at > 0 && smmDTasks[at - 1].phase > t.phase) abort("smmDaily: task " + t.id + " is registered out of phase order");
	smmDTasks[at] = t;
	smmDTaskIndex[t.id] = at;
}

boolean smmDValidMode(string mode) {
	return mode == "off" || mode == "dry" || mode == "legacy" || mode == "on";
}

// The task's own mode, before a dry run is applied.
string smmDConfiguredMode(SmmDTask t) {
	string explicit = smmDGet("smm.daily.task." + t.id);
	if (smmDValidMode(explicit)) return explicit;
	if (t.id == "crimbo.shop.early" || t.id == "crimbo.shop.close") {
		string legacyShop = smmDGet("smm.daily.task.crimbo.shop");
		if (smmDValidMode(legacyShop)) return legacyShop;
	}
	return smmDSetting("profile") == "plan" ? t.mode_plan : t.mode_legacy;
}

string smmDMode(SmmDTask t) {
	string mode = smmDConfiguredMode(t);
	if (mode != "off" && smmDIsDryRun()) return "dry";
	return mode;
}

// The function a mode runs. "on" with no new implementation falls back to the
// legacy one, and the reverse, so a mode never silently does nothing.
string smmDFunctionFor(SmmDTask t, string mode) {
	if (mode == "on") return t.do_fn != "" ? t.do_fn : t.legacy_fn;
	if (mode == "legacy") return t.legacy_fn != "" ? t.legacy_fn : t.do_fn;
	return "";
}

boolean smmDTaskDone(SmmDTask t) {
	if (t.repeatable) return false;
	return smmDGet("_smm.daily.done." + t.id) == smmDEpoch();
}

// The task is switched on and has not finished or failed today.
boolean smmDTaskWanted(string id) {
	if (!(smmDTaskIndex contains id)) return false;
	SmmDTask t = smmDTasks[smmDTaskIndex[id]];
	return smmDConfiguredMode(t) != "off" && !smmDTaskDone(t) && smmDGet("_smm.daily.failed." + id) != smmDEpoch();
}

// Reserve resources only for tasks that will actually run.
boolean smmDTaskPending(string id) {
	if (!smmDTaskWanted(id)) return false;
	string mode = smmDConfiguredMode(smmDTasks[smmDTaskIndex[id]]);
	return mode == "on" || mode == "legacy";
}

boolean smmDGarboPending() { return smmDTaskPending("garbo"); }

int smmDMuseumTurnsUsed() { return smmDGet("_smm.daily.museumTurnsUsed").to_int(); }

int smmDTestSecondsToRollover = -1; // tests only: stands in for the clock when >= 0
int smmDSecondsToRollover() {
	if (smmDTestMode && smmDTestSecondsToRollover >= 0) return smmDTestSecondsToRollover;
	int at = rollover();
	if (at <= 0) return 86400; // unknown (logged out): don't block on it
	return at - (now_to_int() / 1000);
}

// Plan v5 1.12(a), last call (#523). A labyrinth day is marked once garbo runs
// nobarf for the labyrinth, the labyrinth task starts, or a critical task's
// exhaustion keeps the labyrinth and the finish (1.12 e). From then on the
// sober cutoff is smm.daily.crimboLastCallMin (25) minutes before rollover in
// place of rolloverBufferMin, never shorter, at every site: they all read
// smmDRolloverBufferMinNow. crimboLastCallMin = 0 restores rolloverBufferMin.
string kSmmDLabyrinthDayKey = "_smm.daily.labyrinthDay";
boolean smmDLabyrinthDayMarked() { string e = smmDEpoch(); return e != "" && smmDGet(kSmmDLabyrinthDayKey) == e; }
void smmDMarkLabyrinthDay() { if (!smmDReadOnly && !smmDLabyrinthDayMarked()) smmDSet(kSmmDLabyrinthDayKey, smmDEpoch()); }
int smmDRolloverBufferMinFrom(int bufferMin, int lastCallMin, boolean labyrinthDay) {
	return labyrinthDay && lastCallMin > 0 ? max(max(0, bufferMin), lastCallMin) : bufferMin;
}
boolean smmDLastCallOn() { return smmDSettingInt("crimboLastCallMin") > 0 && smmDLabyrinthDayMarked(); }
int smmDRolloverBufferMinNow() {
	return smmDRolloverBufferMinFrom(smmDSettingInt("rolloverBufferMin"), smmDSettingInt("crimboLastCallMin"), smmDLabyrinthDayMarked());
}
// Seconds left before the cutoff (last call on a labyrinth day); negative once inside it.
int smmDSecondsToCutoff() { return smmDSecondsToRollover() - smmDRolloverBufferMinNow() * 60; }
// Plan v5 1.12(a): a garbo call takes 200 seconds to set up and 9.2 seconds a turn.
int kSmmDTGarboSetupSeconds = 200;
float kSmmDTGarboTurnSeconds = 9.2;
// #542: overdrunk turns the excess burn may spend: none inside the cutoff
// (1.12 b), on a last-call day those that fit before it at 1.12(a)'s rate, and
// otherwise no limit (-1: garbo stops at its own rollover buffer).
int smmDBurnTurnsFrom(int secondsToCutoff, boolean lastCallOn) {
	if (secondsToCutoff < 0) return 0;
	if (!lastCallOn) return -1;
	return max(0, floor((secondsToCutoff - kSmmDTGarboSetupSeconds) / kSmmDTGarboTurnSeconds));
}
int smmDBurnTurnsNow() { return smmDBurnTurnsFrom(smmDSecondsToCutoff(), smmDLastCallOn()); }

// Whether the implementation this task is set to run spends turns.
boolean smmDSpendsTurns(SmmDTask t) {
	if (!t.spends_turns) return false;
	return !(t.on_is_free && t.do_fn != "" && smmDConfiguredMode(t) == "on");
}

// Adventures a turn grind must have before it starts: what it takes to finish,
// on top of the turns held back. Today's grinds stop with an error when the
// adventures run out halfway, so one that cannot finish is not started.
int smmDCallInt(string fn) { return call int fn(); }

// Crimbo-day order (plan 1.4, #391). The task files may move a task to run
// right after a later "anchor" task: smmDHookDeferredAfter is a
// string fn(string id) that returns the anchor's id, or "" to keep the task
// in its place. smmDHookProtectedTurns is an int fn(): the adventures the
// anchor leaves for the tasks moved behind it (0 = none beyond the usual).
string smmDHookDeferredAfter;
string smmDHookProtectedTurns;

// The tasks a run moved behind their anchor today, comma-separated. A stop that
// ends the Crimbo order after they were passed over does not bring them back to
// their places, so the task files keep protecting their turns while any of them
// is still pending (split review P2).
string kSmmDDeferredKey = "_smm.daily.deferredTasks";
void smmDRecordDeferred(string id) {
	string list = smmDGet(kSmmDDeferredKey);
	foreach i, seen in split_string(list, ",") if (seen == id) return;
	smmDSet(kSmmDDeferredKey, list == "" ? id : list + "," + id);
}

// Adventures a turn spender before garbo.final leaves unspent: garboLeaveTurns,
// raised to what the tasks moved behind the labyrinth need.
int smmDLeaveTurnsNow() {
	int leave = max(0, smmDSettingInt("garboLeaveTurns"));
	if (smmDHookProtectedTurns == "") return leave;
	return max(leave, smmDCallInt(smmDHookProtectedTurns));
}

int smmDTaskNeed(SmmDTask t) {
	if (!smmDSpendsTurns(t)) return 0;
	return max(0, t.need_fn != "" ? smmDCallInt(t.need_fn) : t.need);
}

int smmDAdventuresNeeded(SmmDTask t) {
	int need = smmDTaskNeed(t);
	return need == 0 ? 0 : need + max(0, smmDSettingInt("garboLeaveTurns"));
}

// Why the engine itself won't start this task now, "" when it may.
string smmDEngineBlock(SmmDTask t) {
	if (!smmDSpendsTurns(t)) return "";
	if (my_inebriety() > inebriety_limit()) return "overdrunk";
	if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) return "too close to rollover";
	if (t.phase < kSmmDPhaseGarbo && my_adventures() <= smmDSettingInt("garboLeaveTurns"))
		return "only " + my_adventures() + " adventures left (" + smmDSettingInt("garboLeaveTurns") + " are held back)";
	if (t.phase < kSmmDPhaseGarbo && my_adventures() < smmDAdventuresNeeded(t))
		return "it takes about " + smmDTaskNeed(t) + " adventures and only " + my_adventures() + " are left (" + max(0, smmDSettingInt("garboLeaveTurns")) + " are held back). Eat and drink, then smmdaily run again";
	if (t.museum && smmDMuseumTurnsUsed() >= smmDSettingInt("museumTurns"))
		return "the Museum grinds have used " + smmDMuseumTurnsUsed() + " of " + smmDSettingInt("museumTurns") + " paid turns";
	int reserve = smmDSettingInt("garboReserveTurns") + smmDSettingInt("garboLeaveTurns");
	if (t.museum && smmDGarboPending() && my_adventures() <= reserve)
		return my_adventures() + " adventures left, and " + reserve + " are kept for garbo and the end of the day";
	return "";
}

// A grind with no done-test of its own that used turns and came back with no
// adventures left stopped because the turns ran out, not because the work was
// finished. It stays open, so a later run with more adventures carries on.
boolean smmDRanOutOfAdventures(SmmDTask t, int turnsUsed, int adventuresLeft) {
	return t.done_fn == "" && !t.repeatable && smmDSpendsTurns(t) && turnsUsed > 0 && adventuresLeft <= 0;
}

// 'call' takes a plain variable, not a record field, hence these.
boolean smmDCallBool(string fn) { return call boolean fn(); }
string smmDCallString(string fn) { return call string fn(); }

// One line on where a task stands, for 'plan' and 'status'.
string smmDTaskStatus(SmmDTask t) {
	string mode = smmDConfiguredMode(t);
	if (mode == "off") return "off";
	if (smmDTaskDone(t)) return "done";
	if (t.done_fn != "" && smmDCallBool(t.done_fn)) return "done (game state)";
	if (smmDGet("_smm.daily.failed." + t.id) == smmDEpoch()) return "FAILED today (smmdaily retry " + t.id + ")";
	string why = t.ready_fn == "" ? "" : smmDCallString(t.ready_fn);
	if (why != "") return "not now: " + why;
	why = smmDEngineBlock(t);
	if (why != "") return "not now: " + why;
	return mode == "dry" ? "would run (dry)" : "will run (" + mode + ")";
}

// ---------------------------------------------------------------------------
// The run

string smmDTaskProblem;       // explicit command failure; never recorded as task completion
string smmDTaskShortfall;     // optional detail for a false done-test, never a command failure
boolean smmDCommandResult(string command, boolean ok) {
 if (!ok) smmDTaskProblem = "command failed: " + command;
 return ok;
}
string smmDTestCommandHook;   // tests only: boolean fn(string command)
boolean smmDCommand(string command) {
	if (smmDTestMode && smmDTestCommandHook != "")
		return smmDCommandResult(command, call boolean smmDTestCommandHook(command));
	return smmDCommandResult(command, cli_execute(command));
}

string smmDStopRun;           // a task sets this to end the run after itself
string smmDHookBeforeTask;    // void fn(string id): set by the gate (MP floor)
string smmDHookCraftEnd;
string smmDHookCraftRecovery; // true consumes this invocation before any ordinary run-start writes
string smmDHookRunStart;      // void fn(): set by the task files (prompt presets)
string smmDHookRunEnd;        // void fn()
string smmDHookInterrupted;   // void fn(string task, int beginTurns, int nowTurns): reconcile interrupted task counters

string smmDTestPreflightProblem; // tests only
boolean smmDTestInEncounter;     // tests only

boolean smmDInEncounter() {
	if (smmDTestMode) return smmDTestInEncounter;
	return current_round() > 0 || handling_choice();
}

// Plan 1.5 (#391): never leave the account in a choice smmdaily knows how to
// walk away from. 1324-1328 are the Neverending Party's noncombat and its four
// rooms (#381, #455), left by the lowest option offered: in a room that is a
// heal, stats or a buff, and 1324 opens a room that is left in turn, never by
// its option 5, which starts a fight. 1646-1659 are the Crimbo 2026
// labyrinth's points of interest, left only by an anchored allowlist of
// verified exit labels (never an unanchored "leave" that could match "Leave an
// offering", #409 P2). Any other choice, and every fight, still stops the run
// for Sacha.
boolean smmDPartyChoice(int choice) { return choice >= 1324 && choice <= 1328; }
boolean smmDSafeExitChoice(int choice) { return smmDPartyChoice(choice) || (choice >= 1646 && choice <= 1659); }
boolean smmDSafeExitLabel(string text) {
	string clean = create_matcher("^\\s+|\\s+$", text).replace_all("");
	return create_matcher("(?i)^(leave|leave it alone|leave them alone|leave the (vein|pile|gems|shrine|altar|room|area) alone|walk away|back away|back away slowly|go back|never ?mind|cancel)[.!]?$", clean).find();
}
int smmDSafeExitOption(int choice, string [int] options) {
	if (!smmDSafeExitChoice(choice)) return -1;
	int pick = -1;
	foreach option, text in options {
		if (option <= 0) continue;
		boolean leaves = smmDPartyChoice(choice) ? !(choice == 1324 && option == 5) : smmDSafeExitLabel(text);
		if (leaves && (pick < 0 || option < pick)) pick = option;
	}
	return pick;
}

// Workshed plan 4.1 (#611): the workshed choices, the cabinet (1455), train
// set (1485) and TakerSpace (1537), have no exit option; they are left by
// loading the main page, and only when the game allows walking away
// (can_walk_from_choice). smmWorksheds.ash keeps the same list.
boolean smmDWalkAwayChoice(int choice) { return choice == 1455 || choice == 1485 || choice == 1537 || choice == 1643; }

int smmDTestChoice;                   // tests only: the open choice
string [int] smmDTestChoiceOptions;   // tests only: its options
int [int] smmDTestChoiceTaken;        // tests only: options taken, in order
boolean smmDTestLeaveAborts;          // tests only: leaving the choice aborts
boolean smmDTestCanWalk = true;       // tests only: the game allows walking away from the choice

// Leaves an open known choice (up to three in a row, a labyrinth exit can open
// another); true when no fight or choice is open afterwards.
boolean smmDLeaveKnownChoice(string where) {
	for tries from 1 to 3 {
		if (smmDTestMode) {
			if (!smmDTestInEncounter) return true;
			if (smmDTestLeaveAborts) abort("choice-cleanup fixture: leaving the choice aborted");
			if (smmDWalkAwayChoice(smmDTestChoice)) {
				if (!smmDTestCanWalk) return false;
				smmDTestChoiceTaken[count(smmDTestChoiceTaken)] = 0; // 0: the main page
				smmDTestInEncounter = false;
				smmDLog(where, "NOTE", "walked away from choice " + smmDTestChoice + " (workshed plan 4.1)");
				continue;
			}
			int opt = smmDSafeExitOption(smmDTestChoice, smmDTestChoiceOptions);
			if (opt < 0) return false;
			smmDTestChoiceTaken[count(smmDTestChoiceTaken)] = opt;
			smmDTestInEncounter = false;
			smmDLog(where, "NOTE", "left choice " + smmDTestChoice + " by option " + opt + " (plan 1.5)");
			continue;
		}
		if (current_round() > 0) return false;
		if (!handling_choice()) return true;
		int choice = last_choice();
		if (smmDWalkAwayChoice(choice)) {
			if (!can_walk_from_choice()) return false;
			print("smmDaily: walking away from choice " + choice + " so the account is not left inside it.", "orange");
			visit_url("main.php");
			smmDLog(where, "NOTE", "walked away from choice " + choice + " (workshed plan 4.1)");
			continue;
		}
		int opt = smmDSafeExitOption(choice, available_choice_options());
		if (opt < 0) return false;
		print("smmDaily: leaving choice " + choice + " by option " + opt + " so the account is not left inside it.", "orange");
		string page = run_choice(opt);
		smmDLog(where, "NOTE", "left choice " + choice + " by option " + opt + " (plan 1.5)");
	}
	return !smmDInEncounter();
}

string smmDPreflight() {
	if (smmDTestMode) return smmDTestPreflightProblem;
	if (current_round() > 0 || handling_choice()) return "finish the current fight or choice first";
	if (!can_interact() || my_path() != $path[none]) return "smmDaily is for unrestricted aftercore, out of Ronin";
	return "";
}
// The preflight without the encounter check: a known choice is left only when
// the run would otherwise be allowed to start (plan 1.5, pre-review).
string smmDPreflightOutsideEncounter() {
	if (smmDTestMode) return smmDTestPreflightProblem;
	if (!can_interact() || my_path() != $path[none]) return "smmDaily is for unrestricted aftercore, out of Ronin";
	return "";
}

// selector: "" for everything, a phase name, or a task id.
boolean smmDSelected(SmmDTask t, string selector) {
	return selector == "" || selector == t.id || selector == smmDPhaseNames[t.phase]
  || (selector == "goodnight.adv" && t.id.starts_with("goodnight.adv."));
}

boolean smmDKnownSelector(string selector) {
	if (selector == "goodnight.adv") return true;
	if (selector == "" || (smmDTaskIndex contains selector)) return true;
	foreach i, name in smmDPhaseNames if (name == selector) return true;
	return false;
}

// Buying off before a task that must never spend Meat. KoLmafia sources a
// missing item, or a restorer its own recovery wants, from NPC stores, the mall
// and coinmasters without asking; with the three autoSatisfy settings false,
// buyScript empty, and autoBuyPriceLimit at -1 (every automated purchase is
// over the limit) that purchase is refused before any Meat moves. Cooperative
// and guarded repository buy() calls also check smm.daily.buyFence. The saved
// values are written to smm.daily.buyFence first, so a window closed mid-task
// is put right at the start of the next run.
string kSmmDBuyFenceKey = "smm.daily.buyFence";
string [int] kSmmDBuyFenceProps = {
 0: "autoSatisfyWithMall", 1: "autoSatisfyWithNPCs", 2: "autoSatisfyWithCoinmasters", 3: "autoBuyPriceLimit", 4: "buyScript"};
string smmDBuyFenceTask; // task id whose own nobuy fence smmDRunTask currently holds

boolean smmDBuyFenceExternalFor(string taskId) {
 return smmDGet(kSmmDBuyFenceKey) != "" && (taskId == "" || smmDBuyFenceTask != taskId);
}

string smmDBuyFenceValue(string prop) {
 if (prop == "autoBuyPriceLimit") return "-1";
 if (prop == "buyScript") return "";
 return "false";
}

void smmDBuyFenceRestore() {
 string saved = smmDGet(kSmmDBuyFenceKey);
 if (saved == "") { smmDBuyFenceTask = ""; return; }
 string [int] values = saved.split_string("\\|");
 foreach i, prop in kSmmDBuyFenceProps {
  // only what is still fenced: a task that set the value itself keeps it
  if (i < count(values) && smmDGet(prop) == smmDBuyFenceValue(prop)) smmDSet(prop, values[i]);
 }
 smmDSet(kSmmDBuyFenceKey, "");
 smmDBuyFenceTask = "";
}

// What a killed run leaves behind that a `finally` would have cleared: the
// no-buy fence, and the marker of the collection grind it died in. Both are
// put right at the start of the next run and by `smmdaily reset` (#420).
//
// The grind marker (_smm.grind.active, set by dailyGrindBegin) makes
// smmDCombatPrepare abort a fight once the grind's funded paid turns are
// used. Left set by a KoLmafia that died inside a grind, it aborted the first
// fight of an unrelated task later that day, naming a grind that was not
// running. No grind is running when a run starts. Only the marker is cleared:
// the grind's reservation and turn limit (_smm.grind.reserved.<name>,
// .start.<name>, .limit.<name> and their startTurns/turnLimit copies) stay, and dailyGrindBegin sets the marker
// again when the grind is retried.
string kSmmDGrindActiveKey = "_smm.grind.active";
void smmDClearStaleGrind() {
	string grind = smmDGet(kSmmDGrindActiveKey);
	if (grind == "") return;
	print("smmDaily: cleared the stale collection-grind marker '" + grind + "' a stopped run left; its paid-turn reservation is kept.", "orange");
	smmDSet(kSmmDGrindActiveKey, "");
}

void smmDResetStaleRunState() {
	smmDBuyFenceRestore();
	smmDClearStaleGrind();
}

void smmDBuyFenceOn() {
 smmDBuyFenceRestore(); // never save fenced values over the real ones
 string saved = "";
 foreach i, prop in kSmmDBuyFenceProps saved += (i == 0 ? "" : "|") + smmDGet(prop);
 smmDSet(kSmmDBuyFenceKey, saved);
 foreach i, prop in kSmmDBuyFenceProps smmDSet(prop, smmDBuyFenceValue(prop));
}

// A critical task is out of attempts for today: skip to teardown.
void smmDCriticalExhausted(SmmDTask t, string why) {
	if (smmDIsTeardownTask(t)) return; // a failed teardown task blocks only itself
	smmDSetHaltKind("CRITICAL_EXHAUSTED");
	// The task's own "start it again" stop would end the run before teardown;
	// an invariant (fence) stop still ends it.
	if (!smmDIsFenceProblem(smmDStopRun)) smmDStopRun = "";
	if (!smmDTeardownOnly) {
		smmDTeardownOnly = true;
		smmDFinishOnly = smmDFinishGoesOn(t.id, true);
		if (smmDFinishOnly) {
			smmDLog(t.id, "STOP", why + "; labyrinth day: skipping to crimbo.labyrinth, the finish and teardown (plan v5 1.12 e)");
			print("smmDaily: " + why + "; on a labyrinth day the labyrinth, the nightcap and the closing tasks still run (smmdaily retry " + t.id + " to try again).", "red");
			return;
		}
		smmDLog(t.id, "STOP", why + "; skipping to teardown");
		print("smmDaily: " + why + "; skipping to rollover preparation and the closing tasks (smmdaily retry " + t.id + " to try again).", "red");
	}
}

string kSmmDCapacityLockKey = "_smm.diet.capacityLock";
string kSmmDPGCraftReleasedKey = "_smm.pricegun.craftReleased";
string kSmmDPGFinishReleasedKey = "_smm.pricegun.finishReleased";
boolean smmDCapacityLockedFrom(string lockVal, string epoch, int drunk, int limit) { return epoch != "" && lockVal == epoch && drunk <= limit; }
boolean smmDCapacityLocked() { return smmDCapacityLockedFrom(smmDGet(kSmmDCapacityLockKey), smmDEpoch(), my_inebriety(), inebriety_limit()); }
// Plan 1.5: what `smmdaily status` says about the diet's liver-capacity lock.
string [int] smmDCapacityLockLinesFrom(boolean locked, string lockVal, int drunk, int limit, string gear, string fam) {
	string [int] out;
	if (!locked) return out;
	out[0] = "Diet capacity lock is active (" + kSmmDCapacityLockKey + " = " + lockVal + "; inebriety " + drunk + "/" + limit
		+ "): the temporary liver-capacity gear stays on and only the diet and closing tasks run.";
	out[1] = "Worn for capacity: " + (gear == "" ? "nothing that raises liver capacity" : gear) + "; familiar " + fam + ".";
	out[2] = "To recover: smmdaily retry diet.finish, then smmdaily run diet.finish (it overdrinks and takes the gear off); "
		+ "or overdrink by hand. The lock ends by itself once inebriety is over the limit.";
	return out;
}
void smmDPrintCapacityLock() {
	string gear = "";
	foreach sl in $slots[hat, back, shirt, weapon, off-hand, pants, acc1, acc2, acc3, familiar] {
		item it = equipped_item(sl);
		if (it != $item[none] && numeric_modifier(it, "Liver Capacity") > 0) gear += (gear == "" ? "" : ", ") + it;
	}
	foreach i, line in smmDCapacityLockLinesFrom(smmDCapacityLocked(), smmDGet(kSmmDCapacityLockKey), my_inebriety(), inebriety_limit(), gear, my_familiar().to_string())
		print(line, i == 0 ? "orange" : "black");
}
// close.outfit too (plan v5 1.12 c): a day cut before the nightcap still dresses for rollover.
// crimbo.store.lab (1.12 d) lists and converts like crimbo.store and crimbo.shop.close.
boolean smmDCapacityLockAllowsTask(string taskId) {
	return $strings[diet.finish, day.open, eudora, eudora.late, ask.fax, ask.crimbo, crimbo.notice, event.museum, store.open, close.unfence, close.outfit, garden.close, close.book, crimbo.store.lab, crimbo.shop.close, crimbo.store, crimbo.close, close.store, close.spend, close.report] contains taskId;
}
void smmDReleaseFinishReserveIfReal(string taskId, string taskEpoch) {
	if (!smmDIsDryRun() && taskId == "free.crafts" && taskEpoch != "") smmDSet(kSmmDPGCraftReleasedKey, taskEpoch);
	if (!smmDIsDryRun() && taskId == "diet.finish" && taskEpoch != "") smmDSet(kSmmDPGFinishReleasedKey, taskEpoch);
}

void smmDRunTask(SmmDTask t) {
	string taskEpoch = smmDEpoch();
	smmDRequireEpoch(smmDRunEpoch);
	string mode = smmDMode(t);
	if (mode == "off") {
		smmDReleaseFinishReserveIfReal(t.id, taskEpoch);
		return;
	}
	if (smmDTaskDone(t)) return;
	if (t.done_fn != "" && smmDCallBool(t.done_fn)) {
		smmDReleaseFinishReserveIfReal(t.id, taskEpoch);
		if (mode != "dry") {
			smmDCheckpoint(t.id, "DONE", "already done (game state)", 0, true, false, smmDMuseumTurnsUsed(), "");
		}
		return;
	}
	if (smmDGet("_smm.daily.failed." + t.id) == smmDEpoch()) {
		smmDReleaseFinishReserveIfReal(t.id, taskEpoch);
		if (smmDIsCriticalTask(t) && !smmDIsTeardownTask(t) && mode != "dry"
				&& !smmDHealSoftFailure(t.id, smmDGet("_smm.daily.error." + t.id))) {
			smmDCriticalExhausted(t, "critical task " + t.id + " failed earlier today");
			return;
		}
		print("smmDaily: " + t.id + " failed earlier today, skipping (smmdaily retry " + t.id + " to try again)", "orange");
		return;
	}
	if (smmDCapacityLocked() && !smmDCapacityLockAllowsTask(t.id)) {
		string lockWhy = "temporary liver-capacity gear / Stooper lock active before overdrink; finish nightcap first";
		print("smmDaily: skipping " + t.id + ": " + lockWhy, "orange");
		if (mode != "dry") smmDLog(t.id, "SKIP", lockWhy);
		return;
	}
	string why = t.ready_fn == "" ? "" : smmDCallString(t.ready_fn);
	if (why == "") why = smmDEngineBlock(t);
	if (why != "") {
		print("smmDaily: skipping " + t.id + ": " + why, "gray");
		if (mode != "dry") smmDLog(t.id, "SKIP", why);
		return;
	}
	if (mode == "dry") {
		smmDReleaseFinishReserveIfReal(t.id, taskEpoch);
		if (smmDIsDryRun() && smmDConfiguredMode(t) == "dry")
			print("smmDaily (dry run): " + t.id + " is set to dry, so a real run would not run it either - " + t.about + ". To have it run: set smm.daily.task." + t.id + " = on", "blue");
		else if (smmDIsDryRun())
			print("smmDaily (dry run): would run " + t.id + " [" + smmDConfiguredMode(t) + "] - " + t.about, "blue");
		else
			print("smmDaily: " + t.id + " is set to dry, so it was not run - " + t.about + ". To run it here: set smm.daily.task." + t.id + " = on", "orange");
		return;
	}
	string fn = smmDFunctionFor(t, mode);
	if (fn == "") {
		smmDLog(t.id, "SKIP", "no implementation for mode " + mode);
		return;
	}
	int tries = smmDGet("_smm.daily.tries." + t.id).to_int();
	int maxAttempts = smmDTaskMaxAttempts(t);
	if (!t.repeatable && tries >= maxAttempts) {
		smmDReleaseFinishReserveIfReal(t.id, taskEpoch);
		smmDCheckpoint(t.id, "FAIL", "started " + tries + " times without finishing", tries, false, true, smmDMuseumTurnsUsed(), smmDGet("_smm.daily.error." + t.id));
		print("smmDaily: " + t.id + " started " + tries + " times without finishing; marked failed for today.", "red");
		if (smmDIsCriticalTask(t)) smmDCriticalExhausted(t, t.id + " exceeded the critical attempt limit");
		return;
	}
	smmDTaskProblem = "";
	smmDTaskShortfall = "";
	if (smmDGet(kSmmDHealShortKey) != "") smmDSet(kSmmDHealShortKey, ""); // only a mark set inside this task counts

	print("smmDaily: " + t.id + " [" + mode + "] - " + t.about, "blue");
	SmmDLine before = smmDLog(t.id, "BEGIN", smmDCheckpointNote(mode + (tries > 0 ? ", attempt " + (tries + 1) : ""), tries + 1, false, false, smmDMuseumTurnsUsed(), ""));
 smmDApplyCheckpoint(before);
 smmDRequireEpoch(taskEpoch);
 if (smmDHookBeforeTask != "") call void smmDHookBeforeTask(t.id);
	smmDRequireEpoch(taskEpoch);
	boolean ownBuyFence = t.nobuy && smmDGet(kSmmDBuyFenceKey) == "";
	string [string] extBuyFenceSaved;
	if (t.nobuy) {
		if (ownBuyFence) {
			smmDBuyFenceOn();
			smmDBuyFenceTask = t.id;
		} else {
			foreach i, prop in kSmmDBuyFenceProps {
				extBuyFenceSaved[prop] = smmDGet(prop);
				smmDSet(prop, smmDBuyFenceValue(prop));
			}
		}
	}
	boolean returned = false;
	try {
		call void fn();
		returned = true;
	} finally {
		if (t.nobuy) {
			if (ownBuyFence) smmDBuyFenceRestore();
			else foreach prop, value in extBuyFenceSaved
				if (smmDGet(prop) == smmDBuyFenceValue(prop)) smmDSet(prop, value);
		}
		if (!returned && smmDSetting("halt") == t.id) {
			// The operator's halt names a task that aborted: record HALT (an invariant
			// still outranks it) so the runner leaves the account stopped, not resumed.
			smmDSet("smm.daily.halt", "");
			smmDSetHaltKind("HALT");
		}
	}
	smmDRequireEpoch(taskEpoch);
	int turns = total_turns_played() - before.turns;
	int meat = my_meat() + my_closet_meat() + my_storage_meat() - before.meat;
	string note = "turns " + turns + ", Meat " + (meat >= 0 ? "+" : "") + meat;
	boolean finished = smmDTaskProblem == "" && (t.done_fn == "" || smmDCallBool(t.done_fn));
	smmDRequireEpoch(taskEpoch);
	if (smmDTaskProblem != "") note += "; " + smmDTaskProblem;
	if (!finished) note += "; done-test still false";
	boolean ranOut = smmDRanOutOfAdventures(t, turns, my_adventures());
	if (ranOut) note += "; out of adventures, so it stays open";
	string outcomeProblem = smmDTaskProblem;
	if (outcomeProblem == "" && !finished) outcomeProblem = smmDTaskShortfall == "" ? "postcondition remains false" : smmDTaskShortfall;
	if (outcomeProblem == "" && ranOut) outcomeProblem = "out of adventures; task remains open";
	int museum = smmDMuseumTurnsUsed() + (t.museum ? max(0, turns) : 0);
	boolean fenceProblem = smmDIsFenceProblem(smmDTaskProblem) || smmDIsFenceProblem(smmDStopRun);
	// A critical task that ends without a problem but with its done-test still
	// false (a diet held back by price limits, a partly unavailable breakfast)
	// is a shortfall, not a failure: it stays open, costs no attempt and does
	// not stop the day. Only problems and hard aborts spend critical attempts.
	boolean criticalShortfall = smmDIsCriticalTask(t) && !t.repeatable && !finished && !ranOut && smmDTaskProblem == "" && !fenceProblem;
	if (criticalShortfall) note += "; stays open (no failure recorded)";
	int nextTries = (ranOut || criticalShortfall) ? tries : (t.repeatable && finished ? 0 : tries + 1);
	boolean markFailed = false;
	if (fenceProblem) {
		smmDSetHaltKind("INVARIANT");
		if (smmDStopRun == "") smmDStopRun = (smmDTaskProblem != "" ? smmDTaskProblem : outcomeProblem) + "; this task remains unfinished";
	}
	boolean exhausted = false;
	if (!t.repeatable && !finished && !ranOut && !criticalShortfall) {
		if (smmDIsCriticalTask(t)) {
			if (nextTries >= kSmmDCriticalMaxAttempts) {
				markFailed = true;
				exhausted = !fenceProblem;
			} else if (!fenceProblem && !smmDTeardownOnly && !smmDIsTeardownTask(t)) {
				smmDSetHaltKind("TASK_ABORT");
				if (smmDFinishGoesOn(t.id, false)) {
					// plan v5 1.12(c): on a labyrinth day the finish still runs; TASK_ABORT lets the runner's resume try the task again
					if (!smmDIsFenceProblem(smmDStopRun)) smmDStopRun = "";
					note += "; labyrinth day: the run goes on to the finish";
				} else if (smmDStopRun == "") smmDStopRun = outcomeProblem + "; this task remains unfinished";
			}
		} else {
			if (nextTries >= smmDSettingInt("maxAttempts")) markFailed = true;
		}
	} else if (t.repeatable && smmDTaskProblem != "" && !fenceProblem) {
		if (smmDIsCriticalTask(t)) {
			if (nextTries >= kSmmDCriticalMaxAttempts) exhausted = true;
			else if (!smmDTeardownOnly && !smmDIsTeardownTask(t)) {
				smmDSetHaltKind("TASK_ABORT");
				if (smmDStopRun == "") smmDStopRun = smmDTaskProblem + "; this task remains unfinished";
			}
		}
	}
	smmDCheckpoint(t.id, "END", note, nextTries, finished && !ranOut && !t.repeatable, markFailed, museum, outcomeProblem);
	if (smmDHookCraftEnd!="" && outcomeProblem=="") call void smmDHookCraftEnd(t.id);
	if (markFailed) {
		smmDCheckpoint(t.id, "FAIL", "started " + nextTries + " times without finishing", nextTries, false, true, museum, outcomeProblem);
		print("smmDaily: " + t.id + " started " + nextTries + " times without finishing; marked failed for today.", "red");
	}
	if (exhausted) smmDCriticalExhausted(t, t.id + " used its " + kSmmDCriticalMaxAttempts + " critical attempts");
}

// A task that began and never ended (an abort, a crash, a closed window) is
// closed here, at the start of the next run. Its turns are still charged: the
// turns played since it began are the most it can have used.
// The heal-short mark belongs to the interrupted task when it was set at or
// after the task began (issue #378). A critical task is never failed this way,
// except those in kSmmDHealSoftCriticalIds: forced.nc's heal check stopped the
// whole day on 2026-12-19, and garbo runs without its forced noncombats.
boolean smmDHealShortFails(string mark, int beganTurns, boolean critical) {
	if (mark == "" || critical) return false;
	string [int] parts = mark.split_string("\\|");
	return count(parts) >= 1 && parts[0].to_int() >= beganTurns;
}

void smmDCloseInterrupted() {
	int open = smmDJournalOpenSeq();
	// a mark with no open task (a manual fight's preAdventure hook) is stale
	if (open == 0) { if (smmDGet(kSmmDHealShortKey) != "") smmDSet(kSmmDHealShortKey, ""); return; }
	SmmDLine begin = smmDJournal[open];
	int nowTurns = total_turns_played();
	int turns = max(0, nowTurns - begin.turns);
	boolean museum = (smmDTaskIndex contains begin.task) && smmDTasks[smmDTaskIndex[begin.task]].museum;
	boolean critical = (smmDTaskIndex contains begin.task) && smmDIsCriticalTask(smmDTasks[smmDTaskIndex[begin.task]])
		&& !(kSmmDHealSoftCriticalIds contains begin.task);
	string healShort = smmDGet(kSmmDHealShortKey);
	boolean failHeal = smmDHealShortFails(healShort, begin.turns, critical);
	if (healShort != "") smmDSet(kSmmDHealShortKey, "");
	if (smmDHookInterrupted != "") call void smmDHookInterrupted(begin.task, begin.turns, nowTurns);
	int tries = smmDGet("_smm.daily.tries." + begin.task).to_int();
	string problem = failHeal ? kSmmDHealShortProblem + " (" + healShort + "); skipped for today" : "interrupted; outcome unconfirmed";
	// computed once: the END checkpoint applies it, so reading it again would count the turns twice
	int museumTotal = smmDMuseumTurnsUsed() + (museum ? turns : 0);
 smmDCheckpoint(begin.task, "END", "interrupted; closed by the next run, " + turns + " turns played since it began",
  tries, false, failHeal, museumTotal, problem);
	print("smmDaily: the last run stopped inside " + begin.task + " (" + turns + " turns played since it began).", "orange");
	if (failHeal) {
		smmDCheckpoint(begin.task, "FAIL", problem, tries, false, true, museumTotal, problem);
		print("smmDaily: " + begin.task + " stopped on a pre-fight heal it could not afford; marked failed for today so the run goes on.", "red");
	}
}

// garbo swaps in its own combat script (garbo, then grimoire_macro, a blank
// macro) and puts the old one back when it ends. When garbo stops early the
// blank one stays, and the next fight runs a macro with no actions: KoL
// aborts it ("69 instructions executed without any actions", a fantasy ourk
// on 2026-12-04). Every task starts with the daily combat script.
void smmDRestoreCombatScript() {
	string ccs = smmDSetting("ccs");
	if (ccs == "" || smmDTestMode) return;
	if (get_property("customCombatScript") != ccs) {
		print("smmDaily: combat script was " + get_property("customCombatScript") + ", setting it back to " + ccs, "orange");
		set_property("customCombatScript", ccs);
	}
	if (get_property("battleAction") != "custom combat script") set_property("battleAction", "custom combat script");
}

// The anchor a task is moved behind today, "" to run it in its place. Only a
// later, selected anchor counts, so 'smmdaily run grinds' keeps the old order.
string smmDDeferAnchor(int at, SmmDTask t, string selector) {
	if (smmDHookDeferredAfter == "") return "";
	string anchor = call string smmDHookDeferredAfter(t.id);
	if (anchor == "" || anchor == t.id || !(smmDTaskIndex contains anchor)) return "";
	if (smmDTaskIndex[anchor] <= at) return "";
	if (!smmDSelected(smmDTasks[smmDTaskIndex[anchor]], selector)) return "";
	return anchor;
}

// One task of the run and the checks after it. false ends the run.
boolean smmDRunStep(SmmDTask t, boolean dry, string epoch) {
	if (!dry && smmDTeardownOnly && !smmDRunsAfterExhaustion(t)) {
		print("smmDaily: " + t.id + ": skipped, a critical task is exhausted for today.", "orange");
		if (smmDSetting("halt") == t.id) {
			// Consume the operator halt here, or it would fire on a later day.
			smmDSet("smm.daily.halt", "");
			smmDSetHaltKind("HALT");
			smmDLog(t.id, "STOP", "smm.daily.halt");
			print("smmDaily: stopped at " + t.id + " (smm.daily.halt).", "orange");
			return false;
		}
		return true;
	}
	if (!dry) smmDRestoreCombatScript();
	smmDRunTask(t);
	if (dry) return true;
	if (smmDInEncounter() && !smmDLeaveKnownChoice(t.id)) {
		smmDSetHaltKind("INVARIANT");
		smmDLog(t.id, "STOP", "left in a fight or a choice");
		print("smmDaily: stopped after " + t.id + ": still in a fight or a choice. Resolve it, then smmdaily run.", "red");
		return false;
	}
	if (smmDStopRun != "") {
		if (smmDSetting("halt") == t.id) {
			// The operator asked to stop here too: keep the account stopped for inspection.
			smmDSet("smm.daily.halt", "");
			smmDSetHaltKind("HALT"); // rank-preserving: an invariant stays above it
			smmDLog(t.id, "STOP", "smm.daily.halt");
		}
		if (smmDIsFenceProblem(smmDStopRun)) smmDSetHaltKind("INVARIANT");
		else if (smmDGet(kSmmDHaltKindKey) == "") smmDSetHaltKind("TASK_STOP"); // a task's own stop, not an operator halt
		smmDLog(t.id, "STOP", smmDStopRun);
		print("smmDaily: stopped after " + t.id + ": " + smmDStopRun, "orange");
		return false;
	}
	if (smmDSetting("halt") == t.id) {
		smmDSet("smm.daily.halt", ""); // one stop, not one every day
		smmDSetHaltKind("HALT");
		smmDLog(t.id, "STOP", "smm.daily.halt");
		print("smmDaily: stopped after " + t.id + " (smm.daily.halt).", "orange");
		return false;
	}
	smmDRequireEpoch(epoch);
	return true;
}

void smmDRun(string selector) {
	if (!smmDKnownSelector(selector)) {
		print("smmDaily: no phase or task is called '" + selector + "'. Try smmdaily plan.", "red");
		return;
	}
	if (!smmDIsDryRun() && smmDHookCraftRecovery!="" && call boolean smmDHookCraftRecovery()) return;
	// Plan 1.5: a known choice left open (by manual play or a crash) is walked away from first.
	if (!smmDIsDryRun() && smmDInEncounter() && smmDPreflightOutsideEncounter() == "") smmDLeaveKnownChoice("smmdaily");
	string problem = smmDPreflight();
	if (problem != "") {
		if (!smmDIsDryRun()) smmDSetHaltKind("INVARIANT");
		print("smmDaily: " + problem + ".", "red");
		return;
	}
	boolean dry = smmDIsDryRun();
	if (dry && !smmDForceDry && !smmDSettingBool("dryRun"))
		print("smmDaily: this machine is not the runner, so this is a dry run. To run for real here: set smm.daily.runner = true", "orange");

	string epoch = smmDEpoch();
	smmDRunEpoch = epoch;
	smmDStopRun = "";
	smmDTeardownOnly = false;
	smmDFinishOnly = false;
	try {
	if (!dry) {
		smmDSetHaltKind("");
		smmDRecoverState();
		smmDResetStaleRunState();
		smmDSet("_smm.daily.garboUnguarded", "");
		smmDSet("_smm.daily.complete", "");
		smmDCloseInterrupted();
		if (smmDGet("smm.daily.active") == epoch) print("smmDaily: the last run did not end cleanly.", "orange");
		smmDSet("smm.daily.active", epoch);
	}
		if (!dry && smmDHookRunStart != "") call void smmDHookRunStart();
		smmDRequireEpoch(epoch);
		if (!dry && smmDStopRun != "") {
			// the hook itself stops the run, before any task (#647)
			smmDSetHaltKind("INVARIANT");
			smmDLog("run", "STOP", smmDStopRun);
			print("smmDaily: stopped before the first task: " + smmDStopRun, "red");
			return;
		}
		int [int] deferred;          // task indexes moved behind a later anchor
		string [int] deferredAnchor; // and that anchor's id
		boolean stopped = false;
		foreach i, t in smmDTasks {
			if (stopped) break;
			if (!smmDSelected(t, selector)) continue;
			string anchor = smmDDeferAnchor(i, t, selector);
			if (anchor != "") {
				int at = count(deferred);
				deferred[at] = i;
				deferredAnchor[at] = anchor;
				if (!dry) smmDRecordDeferred(t.id);
				print("smmDaily: " + t.id + " runs after " + anchor + " today (Crimbo day order).", "gray");
				continue;
			}
			if (!smmDRunStep(t, dry, epoch)) break;
			string moved = "";
			foreach at, di in deferred if (deferredAnchor[at] == t.id) moved += (moved == "" ? "" : ", ") + smmDTasks[di].id;
			if (moved == "") continue;
			if (!dry) smmDLog(t.id, "NOTE", "Crimbo day order: now running " + moved);
			foreach at, di in deferred {
				if (deferredAnchor[at] != t.id) continue;
				if (!smmDRunStep(smmDTasks[di], dry, epoch)) { stopped = true; break; }
			}
		}
	} finally {
		try {
			if (!dry) {
				// Plan 1.5: an abort inside a known choice does not leave the account in
				// it. Leaving is a server request that can itself abort, so the run-end
				// hook, the active marker and the run epoch are cleared in nested
				// finally blocks.
				try {
					if (smmDInEncounter() && !smmDLeaveKnownChoice("smmdaily")) print("smmDaily: the run ends inside a fight or a choice it cannot leave; resolve it by hand.", "red");
				} finally {
					try {
						if (smmDHookRunEnd != "") call void smmDHookRunEnd();
					} finally {
						smmDSet("smm.daily.active", "");
					}
				}
			}
		} finally {
			smmDRunEpoch = "";
		}
	}
}

// ---------------------------------------------------------------------------
// Reports

// Completion is an outcome, not merely a return from the command loop.
string smmDCompletionProblem() {
 foreach i, t in smmDTasks {
  if (smmDConfiguredMode(t) == "off") continue;
  if (smmDGet("_smm.daily.failed." + t.id) == smmDEpoch()) return "failed task " + t.id;
  if (smmDGet("_smm.daily.error." + t.id) != "") return "unfinished task " + t.id + ": " + smmDGet("_smm.daily.error." + t.id);
 }
 foreach i, t in smmDTasks {
  if (!t.id.starts_with("goodnight")) continue;
  if (smmDConfiguredMode(t) == "off" || smmDConfiguredMode(t) == "dry") return "end-of-day task disabled: " + t.id;
  if (!smmDTaskDone(t)) return "unfinished end-of-day task " + t.id;
 }
 return "";
}


void smmDPrintTasks(string selector) {
	int phase = -1;
	foreach i, t in smmDTasks {
		if (!smmDSelected(t, selector)) continue;
		if (t.phase != phase) {
			phase = t.phase;
			print("Phase " + phase + ": " + smmDPhaseNames[phase], "blue");
		}
		string status = smmDTaskStatus(t);
		string color = status.starts_with("will run") ? "green" : status.starts_with("would run") ? "olive" : status.starts_with("FAILED") ? "red" : "gray";
		string anchor = smmDDeferAnchor(i, t, selector);
		if (anchor != "") status += " (after " + anchor + " today)";
		print("&nbsp;&nbsp;" + t.id + " [" + smmDConfiguredMode(t) + "] " + status + " - " + t.about, color);
	}
}

void smmDPrintJournal(int last) {
	smmDJournalLoad();
	int skip = last > 0 ? max(0, count(smmDJournal) - last) : 0;
	int at = 0;
	foreach seq, line in smmDJournal {
		at += 1;
		if (at <= skip) continue;
		print(line.at + " " + line.event + " " + line.task + " | turns " + line.turns + ", adv " + line.adventures
			+ ", Meat " + line.meat + ", MP " + line.mp + (line.note != "" ? " | " + line.note : ""));
	}
	if (count(smmDJournal) == 0) print("smmDaily: nothing in today's journal yet.");
}

void smmDPrintSettings() {
	foreach name, s in smmDSettings
		print("smm.daily." + name + " = " + smmDSetting(name) + (smmDGet("smm.daily." + name) == "" ? " (default)" : "") + " - " + s.about);
}
