// Offline regression tests for Time-Spinner Way Back in Time bounded MP loadout,
// skip-reason diagnostics, and late-retry rollover outfit restoration (#793).
// Logged out; nothing reaches the game.
import <smmDailyTasks.ash>

int checks;
int failures;
void check(boolean ok, string why) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL: " + why, "red");
	}
}
void same(string got, string want, string what) {
	check(length(got) == length(want) && got.index_of(want) == 0, what + ": got '" + got + "', want '" + want + "'");
}

// --- fixture state -----------------------------------------------------------

string [int] dressHistory;
int dressPassMaxMP1;
int dressPassMaxMP2;
int ownedMPRestoreCap;
int ownedMPBudget;
int ownedMPCalls;
int prepareCalls;
int prepareHealCost;
int fightCalls;
int fightLimit; // < 0 means unlimited
int prepCalls;
string markerDuringPrep;
string markerDuringAction;
int fallbackDressCalls;
boolean fallbackDressResult;
boolean failSnapshotEquip;
boolean codpieceTouched;
int faxCalls;
int locketCalls;

// Tracks whether a slot is a codpiece gem slot.
boolean isCodpieceSlot(slot s) {
	foreach cs in $slots[codpiece1, codpiece2, codpiece3, codpiece4, codpiece5]
		if (s == cs) return true;
	return false;
}

void fxDressWayBack(string maxStr) {
	int idx = count(dressHistory);
	dressHistory[idx] = maxStr;
	if (idx == 0) smmTimeSpinnerTestMaxMP = dressPassMaxMP1;
	else smmTimeSpinnerTestMaxMP = dressPassMaxMP2;
	if (smmTimeSpinnerTestMP > smmTimeSpinnerTestMaxMP)
		smmTimeSpinnerTestMP = smmTimeSpinnerTestMaxMP;
	// Also dirty gear/familiar so rollover guard restoration is exercised.
	smmDLTestFamiliar = $familiar[Left-Hand Man];
	smmDLTestEquipped[$slot[familiar]] = $item[familiar scrapbook];
	smmDLTestEquipped[$slot[weapon]] = $item[June cleaver];
	smmDLTestEquipped[$slot[off-hand]] = $item[none];
	smmDLTestEquipped[$slot[acc1]] = $item[time-twitching toolbelt];
	smmDLTestEquipped[$slot[acc2]] = $item[counterclockwise watch];
}

void fxOwnedMP(int target) {
	ownedMPCalls += 1;
	int capped = min(target, smmTimeSpinnerTestMaxMP);
	if (ownedMPRestoreCap >= 0) capped = min(capped, ownedMPRestoreCap);
	if (smmTimeSpinnerTestMP >= capped) return;
	int need = capped - smmTimeSpinnerTestMP;
	int gain = ownedMPBudget < 0 ? need : min(need, ownedMPBudget);
	if (ownedMPBudget >= 0) ownedMPBudget -= gain;
	smmTimeSpinnerTestMP += gain;
}

void fxPrepare(monster foe) {
	prepareCalls += 1;
	markerDuringAction = smmDGet(kSmmGoodNightDressedKey);
	if (smmTimeSpinnerTestHP < smmTimeSpinnerTestMaxHP) {
		int cost = prepareHealCost >= 0 ? prepareHealCost : timeSpinnerHealMP();
		smmTimeSpinnerTestMP = max(0, smmTimeSpinnerTestMP - cost);
		smmTimeSpinnerTestHP = smmTimeSpinnerTestMaxHP;
	}
}

void fxFight() {
	fightCalls += 1;
	markerDuringAction = smmDGet(kSmmGoodNightDressedKey);
	if (fightLimit >= 0 && fightCalls > fightLimit) return;
	int used = smmDGet("_timeSpinnerMinutesUsed").to_int();
	smmDSet("_timeSpinnerMinutesUsed", (used + 1).to_string());
	smmDLTestAdventures = max(0, smmDLTestAdventures - 1);
	// Leave character slightly hurt and lower MP for next fight.
	smmTimeSpinnerTestHP = max(1, smmTimeSpinnerTestMaxHP - 50);
	smmTimeSpinnerTestMP = max(0, smmTimeSpinnerTestMP - 30);
}

void fxPrep() {
	prepCalls += 1;
	markerDuringPrep = smmDGet(kSmmGoodNightDressedKey);
	smmDLTestFamiliar = $familiar[Jill-of-All-Trades];
	smmDLTestEquipped[$slot[familiar]] = $item[LED candle];
	smmDLTestEquipped[$slot[hat]] = $item[crumpled felt fedora];
	smmDLTestEquipped[$slot[weapon]] = $item[fourth of may cosplay saber];
	smmDLTestEquipped[$slot[off-hand]] = $item[Drunkula's wineglass];
	smmDLTestEquipped[$slot[acc1]] = $item[time-twitching toolbelt];
	smmDLTestEquipped[$slot[acc2]] = $item[counterclockwise watch];
}

boolean fxUseFamiliar(familiar f) {
	smmDLTestFamiliar = f;
	return true;
}

boolean fxEquip(slot s, item it) {
	if (isCodpieceSlot(s)) codpieceTouched = true;
	if (failSnapshotEquip && s == $slot[hat] && it != $item[none]) return false;
	smmDLTestEquipped[s] = it;
	return true;
}

boolean fxFallbackDress() {
	fallbackDressCalls += 1;
	if (fallbackDressResult) {
		smmDLTestFamiliar = $familiar[Trick-or-Treating Tot];
		smmDLTestEquipped[$slot[familiar]] = $item[li'l unicorn costume];
		smmDLTestEquipped[$slot[hat]] = $item[crown of thrones];
	}
	return smmGoodNightRecordDress(fallbackDressResult);
}

void fxFaxAction() {
	faxCalls += 1;
	markerDuringAction = smmDGet(kSmmGoodNightDressedKey);
	smmDLTestFaxUsed = true;
	smmDLTestAdventures = max(0, smmDLTestAdventures - 1);
}

void fxLocketAction() {
	locketCalls += 1;
	markerDuringAction = smmDGet(kSmmGoodNightDressedKey);
	smmDLTestLocketFought = 3;
	smmDLTestAdventures = max(0, smmDLTestAdventures - 1);
}

void setRolloverOutfit() {
	clear(smmDLTestEquipped);
	smmDLTestFamiliar = $familiar[Trick-or-Treating Tot];
	smmDLTestEquipped[$slot[hat]] = $item[crown of thrones];
	smmDLTestEquipped[$slot[weapon]] = $item[sword behind inappropriate prepositions];
	smmDLTestEquipped[$slot[off-hand]] = $item[familiar scrapbook];
	smmDLTestEquipped[$slot[back]] = $item[vampyric cloake];
	smmDLTestEquipped[$slot[shirt]] = $item[jurassic parka];
	smmDLTestEquipped[$slot[pants]] = $item[pantogram pants];
	smmDLTestEquipped[$slot[acc1]] = $item[counterclockwise watch];
	smmDLTestEquipped[$slot[acc2]] = $item[time-twitching toolbelt];
	smmDLTestEquipped[$slot[acc3]] = $item[solid shifting time weirdness];
	smmDLTestEquipped[$slot[familiar]] = $item[li'l unicorn costume];
	// Simulated codpiece gems that must never be touched.
	smmDLTestEquipped[$slot[codpiece1]] = $item[massive gemstone];
	smmDLTestEquipped[$slot[codpiece2]] = $item[massive gemstone];
}

void resetFixture() {
	clear(smmDTestProps);
	clear(dressHistory);
	smmDTestMode = true;
	smmDTestEpoch = "20261231:0:0";
	smmDTaskProblem = "";
	smmDTaskShortfall = "";
	smmDStopRun = "";
	smmTimeSpinnerSkipReason = "";
	smmTimeSpinnerSkipMaxMP = 0;

	smmTimeSpinnerTestMode = true;
	smmTimeSpinnerTestMaxMP = 668;
	smmTimeSpinnerTestMP = 171;
	smmTimeSpinnerTestHP = 80;
	smmTimeSpinnerTestMaxHP = 200;
	smmTimeSpinnerTestSauceCost = 6;
	smmTimeSpinnerTestHealMP = 20;
	smmTimeSpinnerTestHasCocoon = true;
	smmTimeSpinnerTestDressAction = "fxDressWayBack";
	smmTimeSpinnerTestOwnedMPAction = "fxOwnedMP";
	smmTimeSpinnerTestPrepareAction = "fxPrepare";
	smmTimeSpinnerTestFightAction = "fxFight";

	smmDLOverdrunkTestMode = true;
	smmDLTestRound = 0;
	smmDLTestInChoice = false;
	smmDLTestAdventures = 10;
	smmDLTestHasSpinner = true;
	smmDLTestHasLocket = true;
	smmDLTestLocketFought = 2;
	smmDLTestHasFax = true;
	smmDLTestFaxUsed = false;
	smmDLTestPrepAction = "fxPrep";
	smmDLTestUseFamiliarAction = "fxUseFamiliar";
	smmDLTestEquipAction = "fxEquip";
	smmDLTestFallbackDressAction = "fxFallbackDress";
	smmDLTestFaxAction = "fxFaxAction";
	smmDLTestLocketAction = "fxLocketAction";

	dressPassMaxMP1 = 118;
	dressPassMaxMP2 = 118;
	ownedMPRestoreCap = -1;
	ownedMPBudget = -1;
	ownedMPCalls = 0;
	prepareCalls = 0;
	prepareHealCost = -1;
	fightCalls = 0;
	fightLimit = -1;
	prepCalls = 0;
	markerDuringPrep = "";
	markerDuringAction = "";
	fallbackDressCalls = 0;
	fallbackDressResult = true;
	failSnapshotEquip = false;
	codpieceTouched = false;
	faxCalls = 0;
	locketCalls = 0;

	smmDSet("_timeSpinnerMinutesUsed", "8");
	setRolloverOutfit();
}

// --- 1. pure helpers & KoLmafia maximizer validation -------------------------

void testPureHelpers() {
	check(timeSpinnerWayBackMinMaxMP(6, 20) == 110, "15x Saucestorm (6) + 20 Cocoon requires 110 max MP");
	check(timeSpinnerWayBackMinMaxMP(6, 0) == 90, "without Cocoon, 15x Saucestorm requires 90 max MP");
	check(timeSpinnerWayBackMinMaxMP(8, 20) == 140, "higher Saucestorm cost scales min max MP");
	check(timeSpinnerWayBackMinMaxMP(0, -5) == 15, "clamps non-positive sauce cost to 1 and negative heal MP to 0");

	same(timeSpinnerWayBackMaxString(110),
		"-mys, -mus, -mox, -ml, 5 mp, 110 max, -equip wristwatch of the white knight",
		"default bounded Way Back max string uses 5 mp, 110 max");
	same(timeSpinnerWayBackMaxString(110, 15),
		"-mys, -mus, -mox, -ml, 15 mp, 110 max, -equip wristwatch of the white knight",
		"escalated bounded Way Back max string uses 15 mp, 110 max");
	check(timeSpinnerFightMPGoal(6, 20, 104) == -1, "104 max MP with 20 MP Cocoon fails goal check");
	check(timeSpinnerFightMPGoal(6, 20, 110) == 90, "110 max MP with 20 MP Cocoon meets 15x Saucestorm goal");

	// KoLmafia parses our exact maximizer strings cleanly and never fails when unreachable.
	check(maximize("0.1 hp, " + timeSpinnerWayBackMaxString(110), true),
		"KoLmafia parses default bounded Way Back maximizer string without failing");
	check(maximize("0.1 hp, " + timeSpinnerWayBackMaxString(110, 15), true),
		"KoLmafia parses escalated bounded Way Back maximizer string without failing");

	// Shortfall formatting.
	same(smmDLSpinnerShortfallFrom("", 104, 8), "", "no skip reason yields empty shortfall");
	same(smmDLSpinnerShortfallFrom("low_capacity", 104, 10), "", "10/10 used yields empty shortfall");
	string sfCap = smmDLSpinnerShortfallFrom("low_capacity", 104, 8);
	check(sfCap.contains_text("low_capacity") && sfCap.contains_text("104") && sfCap.contains_text("8/10"),
		"low_capacity shortfall names reason, max MP, and minutes: " + sfCap);
	string sfMp = smmDLSpinnerShortfallFrom("low_mp", 120, 9);
	check(sfMp.contains_text("low_mp") && sfMp.contains_text("120") && sfMp.contains_text("9/10"),
		"low_mp shortfall names reason, max MP, and minutes: " + sfMp);
	string sfHeal = smmDLSpinnerShortfallFrom("low_mp_after_heal", 115, 8);
	check(sfHeal.contains_text("low_mp_after_heal") && sfHeal.contains_text("115") && sfHeal.contains_text("8/10"),
		"low_mp_after_heal shortfall names reason, max MP, and minutes: " + sfHeal);

	// Late-retry detection.
	check(!smmDLOverdrunkHadRolloverFrom("", "", "20261231:0:0"), "fresh run before goodnight has no rollover state");
	check(!smmDLOverdrunkHadRolloverFrom("false", "", "20261231:0:0"), "false marker without goodnight has no rollover state");
	check(smmDLOverdrunkHadRolloverFrom("true", "", "20261231:0:0"), "rolloverDressed=true triggers rollover guard");
	check(smmDLOverdrunkHadRolloverFrom("", "20261231:0:0", "20261231:0:0"), "done.goodnight==epoch triggers rollover guard");
	check(smmDLOverdrunkHadRolloverFrom("false", "20261231:0:0", "20261231:0:0"), "failed prior restore after goodnight still triggers rollover guard");
	check(!smmDLOverdrunkHadRolloverFrom("", "20261230:0:0", "20261231:0:0"), "yesterday's goodnight does not trigger rollover guard");

	// Structural safety: snapshot restore must never call unequipAll or iterate $slots[].
	string legacySrc = file_to_buffer("scripts/smmDailyLegacy.ash").to_string();
	int start = legacySrc.index_of("boolean smmDLRestoreOutfitSnapshot(");
	int end = start >= 0 ? legacySrc.index_of("\n}", start) : -1;
	string restoreBody = (start >= 0 && end > start) ? legacySrc.substring(start, end + 2) : "";
	check(restoreBody != "" && !restoreBody.contains_text("unequipAll") && !restoreBody.contains_text("$slots[]")
		&& restoreBody.contains_text("kSmmDLRolloverBodySlots"),
		"smmDLRestoreOutfitSnapshot uses explicit body slots only (never unequipAll or $slots[])");
}

// --- 2. bounded loadout, escalation, and skip diagnostics --------------------

void testWayBackLoadoutAndSkips() {
	// A. Base bounded pass already meets >= 110 MP -> no escalation, 8 -> 9 -> 10.
	resetFixture();
	dressPassMaxMP1 = 118;
	smmDLGoodNightSpinner();
	check(count(dressHistory) == 1 && dressHistory[0] == timeSpinnerWayBackMaxString(110),
		"first pass meeting >= 110 max MP does not escalate");
	check(fightCalls == 2 && smmDGet("_timeSpinnerMinutesUsed") == "10" && smmDLTestAdventures == 8,
		"8/10 advances 8 -> 9 -> 10 and spends 2 adventures");
	check(smmTimeSpinnerSkipReason == "" && smmDTaskShortfall == "" && smmDLSpinnerUnavailable(true, 10),
		"successful spend clears skip reason and shortfall and marks spinner done");

	// B. 104 max MP on first pass -> escalates once with 15 mp, 110 max -> reaches 114 -> 8 -> 9 -> 10.
	resetFixture();
	dressPassMaxMP1 = 104;
	dressPassMaxMP2 = 114;
	smmDLGoodNightSpinner();
	check(count(dressHistory) == 2, "104 max MP after first pass triggers exactly one escalation pass");
	same(dressHistory[0], timeSpinnerWayBackMaxString(110), "pass 1 uses 5 mp, 110 max");
	same(dressHistory[1], timeSpinnerWayBackMaxString(110, 15), "pass 2 escalates to 15 mp, 110 max");
	check(fightCalls == 2 && smmDGet("_timeSpinnerMinutesUsed") == "10" && smmDLTestAdventures == 8,
		"escalated outfit completes both remaining Way Back fights (8 -> 9 -> 10)");
	check(smmTimeSpinnerSkipReason == "" && smmDTaskShortfall == "",
		"escalated success leaves no skip reason or shortfall");

	// C. Genuine insufficient capacity: even after escalation, still 104 max MP -> clean skip + shortfall.
	resetFixture();
	dressPassMaxMP1 = 104;
	dressPassMaxMP2 = 104;
	smmDLGoodNightSpinner();
	check(count(dressHistory) == 2 && fightCalls == 0 && smmDLTestAdventures == 10,
		"genuinely unreachable 104 max MP skips cleanly with zero fights and zero adventures spent");
	same(smmTimeSpinnerSkipReason, "low_capacity", "records low_capacity skip reason");
	check(smmTimeSpinnerSkipMaxMP == 104, "records 104 max MP for low_capacity");
	check(smmDTaskShortfall.contains_text("low_capacity") && smmDTaskShortfall.contains_text("104") && smmDTaskShortfall.contains_text("8/10"),
		"sets diagnostic shortfall on low_capacity: " + smmDTaskShortfall);
	check(!smmDLSpinnerUnavailable(true, smmDGet("_timeSpinnerMinutesUsed").to_int()),
		"done check stays honest (false) at 8/10 minutes");

	// D. Exhausted owned MP restorers before heal -> low_mp skip + shortfall.
	resetFixture();
	dressPassMaxMP1 = 120;
	smmTimeSpinnerTestMP = 40;
	ownedMPRestoreCap = 70; // below 90 goal
	smmDLGoodNightSpinner();
	check(fightCalls == 0 && ownedMPCalls == 1 && prepareCalls == 0,
		"exhausted owned MP restorers stop before healing or fighting");
	same(smmTimeSpinnerSkipReason, "low_mp", "records low_mp skip reason");
	check(smmDTaskShortfall.contains_text("low_mp") && smmDTaskShortfall.contains_text("120") && smmDTaskShortfall.contains_text("8/10"),
		"sets diagnostic shortfall on low_mp: " + smmDTaskShortfall);
	check(!smmDLSpinnerUnavailable(true, smmDGet("_timeSpinnerMinutesUsed").to_int()),
		"done check stays honest (false) on exhausted owned restorers");

	// E. Exhausted owned MP restorers after pre-fight heal -> low_mp_after_heal skip + shortfall.
	resetFixture();
	dressPassMaxMP1 = 120;
	smmTimeSpinnerTestMP = 100;
	ownedMPBudget = 0; // owned restorers cannot add any MP
	prepareHealCost = 20; // drops MP from 100 -> 80 (< 90 goal)
	smmDLGoodNightSpinner();
	check(fightCalls == 0 && prepareCalls == 1 && ownedMPCalls == 2,
		"post-heal MP drop retries owned restorers once then skips cleanly");
	same(smmTimeSpinnerSkipReason, "low_mp_after_heal", "records low_mp_after_heal skip reason");
	check(smmDTaskShortfall.contains_text("low_mp_after_heal") && smmDTaskShortfall.contains_text("120") && smmDTaskShortfall.contains_text("8/10"),
		"sets diagnostic shortfall on low_mp_after_heal: " + smmDTaskShortfall);

	// F. Partial spend (8 -> 9) followed by exhausted owned restorers -> reports 9/10.
	resetFixture();
	dressPassMaxMP1 = 120;
	smmTimeSpinnerTestMP = 120;
	ownedMPBudget = 0;
	prepareHealCost = 20;
	// Fight 1: 120 - 20 (heal) = 100 >= 90 -> wins (8->9), leaves 70 MP (< 90) and 0 budget -> Fight 2 skips low_mp.
	smmDLGoodNightSpinner();
	check(fightCalls == 1 && smmDGet("_timeSpinnerMinutesUsed") == "9",
		"partial spend completes fight 1 (8 -> 9) then skips fight 2");
	same(smmTimeSpinnerSkipReason, "low_mp", "records low_mp on fight 2");
	check(smmDTaskShortfall.contains_text("9/10"), "shortfall reflects updated 9/10 minutes: " + smmDTaskShortfall);
}

// --- 3. rollover outfit snapshot & restoration on late retries ---------------

void testRolloverGuard() {
	// G. Normal sequential run before goodnight (hadRollover == false): no snapshot/restore.
	resetFixture();
	smmDLGoodNightSpinner();
	check(smmDGet(kSmmGoodNightDressedKey) == "" && fallbackDressCalls == 0 && smmDTaskProblem == "",
		"before goodnight, rollover marker is untouched and no restore runs");
	check(smmDLTestFamiliar == $familiar[Left-Hand Man],
		"before goodnight, combat outfit remains on until goodnight runs");

	// H. Late retry after goodnight: clears marker before swap, restores exact snapshot (not maximize), preserves codpiece.
	resetFixture();
	smmDSet(kSmmGoodNightDressedKey, "true");
	smmDSet("_smm.daily.done.goodnight", smmDEpoch());
	SmmDLOutfitSnapshot beforeSnap = smmDLSnapshotOutfit();
	smmDLGoodNightSpinner();
	same(markerDuringPrep, "false", "rollover marker is cleared to false BEFORE smmDLOverdrunkPrep()");
	same(markerDuringAction, "false", "rollover marker stays false during combat/action");
	check(smmDLOutfitMatchesSnapshot(beforeSnap), "exact rollover familiar + all 10 slots restored after late retry");
	check(!codpieceTouched && smmDLTestEquipped[$slot[codpiece1]] == $item[massive gemstone]
		&& smmDLTestEquipped[$slot[codpiece2]] == $item[massive gemstone],
		"Eternity Codpiece gem slots are never touched during snapshot restore");
	check(fallbackDressCalls == 0, "exact snapshot restore avoids falling back to fresh maximize (+124 preserved over +122)");
	same(smmDGet(kSmmGoodNightDressedKey), "true", "rollover marker restored to true after exact snapshot verification");
	check(smmDTaskProblem == "" && smmDGet("_timeSpinnerMinutesUsed") == "10",
		"late retry completes cleanly with no task problem");
	check(smmDTRolloverOutfitReadyFrom(true, false, smmDGet(kSmmGoodNightDressedKey)) != "",
		"close.outfit stays skipped once exact rollover snapshot is restored");

	// I. Late retry that skips on genuine low_capacity STILL restores rollover outfit and reports combat max MP (104).
	resetFixture();
	smmDSet(kSmmGoodNightDressedKey, "true");
	smmDSet("_smm.daily.done.goodnight", smmDEpoch());
	beforeSnap = smmDLSnapshotOutfit();
	dressPassMaxMP1 = 104;
	dressPassMaxMP2 = 104;
	smmDLGoodNightSpinner();
	check(smmDLOutfitMatchesSnapshot(beforeSnap) && smmDGet(kSmmGoodNightDressedKey) == "true",
		"skipped late retry still restores exact rollover snapshot and marker");
	check(smmDTaskShortfall.contains_text("low_capacity") && smmDTaskShortfall.contains_text("104"),
		"shortfall keeps combat outfit's 104 max MP even after rollover restore: " + smmDTaskShortfall);

	// J1. Failed snapshot restore -> fallback smmGoodNightDressRollover() succeeds.
	resetFixture();
	smmDSet(kSmmGoodNightDressedKey, "true");
	failSnapshotEquip = true;
	fallbackDressResult = true;
	smmDLGoodNightSpinner();
	check(fallbackDressCalls == 1 && smmDGet(kSmmGoodNightDressedKey) == "true" && smmDTaskProblem == "",
		"failed snapshot restore falls back to smmGoodNightDressRollover() and succeeds");

	// J2. Failed snapshot restore AND failed fallback -> marker stays false, close.outfit unlocks, task problem set.
	resetFixture();
	smmDSet(kSmmGoodNightDressedKey, "true");
	smmDSet("_smm.daily.done.goodnight", smmDEpoch());
	failSnapshotEquip = true;
	fallbackDressResult = false;
	smmDLGoodNightSpinner();
	check(fallbackDressCalls == 1 && smmDGet(kSmmGoodNightDressedKey) == "false" && smmDTaskProblem != "",
		"failed snapshot and fallback leave marker false and set smmDTaskProblem");
	same(smmDTRolloverOutfitReadyFrom(true, false, smmDGet(kSmmGoodNightDressedKey)), "",
		"marker=false unlocks close.outfit after goodnight");

	// K. Second retry after prior failed restore (rolloverDressed=false, done.goodnight=epoch): skips untrusted snapshot, calls fallback directly.
	resetFixture();
	smmDSet(kSmmGoodNightDressedKey, "false");
	smmDSet("_smm.daily.done.goodnight", smmDEpoch());
	smmDLTestFamiliar = $familiar[Jill-of-All-Trades];
	fallbackDressResult = true;
	smmDLGoodNightSpinner();
	check(fallbackDressCalls == 1 && smmDLTestFamiliar == $familiar[Trick-or-Treating Tot]
		&& smmDGet(kSmmGoodNightDressedKey) == "true",
		"second retry with rolloverDressed=false does not snapshot combat gear as rollover; uses fallback dressup");

	// K2. Empty rollover marker with done.goodnight=epoch must NOT trust/promote arbitrary gear to true; calls fallback directly.
	resetFixture();
	smmDSet(kSmmGoodNightDressedKey, "");
	smmDSet("_smm.daily.done.goodnight", smmDEpoch());
	smmDLTestFamiliar = $familiar[Jill-of-All-Trades];
	fallbackDressResult = false;
	smmDLGoodNightSpinner();
	check(fallbackDressCalls == 1 && smmDGet(kSmmGoodNightDressedKey) == "false" && smmDTaskProblem != "",
		"empty rollover marker with done.goodnight=epoch never promotes unknown gear to true; failed fallback leaves marker false");
	same(smmDTRolloverOutfitReadyFrom(true, false, smmDGet(kSmmGoodNightDressedKey)), "",
		"empty-marker failed fallback keeps close.outfit unlocked");

	resetFixture();
	smmDSet(kSmmGoodNightDressedKey, "");
	smmDSet("_smm.daily.done.goodnight", smmDEpoch());
	smmDLTestFamiliar = $familiar[Jill-of-All-Trades];
	fallbackDressResult = true;
	smmDLGoodNightSpinner();
	check(fallbackDressCalls == 1 && smmDLTestFamiliar == $familiar[Trick-or-Treating Tot]
		&& smmDGet(kSmmGoodNightDressedKey) == "true" && smmDTaskProblem == "",
		"empty rollover marker with done.goodnight=epoch dresses via fallback rollover dressup");

	// L1. Unsafe exit: open combat round -> no gear change, marker stays false, problem recorded.
	resetFixture();
	smmDSet(kSmmGoodNightDressedKey, "true");
	smmDLTestRound = 2;
	smmDLGoodNightSpinner();
	check(smmDLTestFamiliar == $familiar[Left-Hand Man] && fallbackDressCalls == 0
		&& smmDGet(kSmmGoodNightDressedKey) == "false" && smmDTaskProblem != "",
		"open combat blocks rollover restore and leaves marker false");

	// L2. Unsafe exit: open choice -> no gear change, marker stays false.
	resetFixture();
	smmDSet(kSmmGoodNightDressedKey, "true");
	smmDLTestInChoice = true;
	smmDLGoodNightSpinner();
	check(smmDLTestFamiliar == $familiar[Left-Hand Man] && fallbackDressCalls == 0
		&& smmDGet(kSmmGoodNightDressedKey) == "false" && smmDTaskProblem != "",
		"open choice blocks rollover restore and leaves marker false");

	// L3. Unsafe exit: fenced items -> no gear change, marker stays false.
	resetFixture();
	smmDSet(kSmmGoodNightDressedKey, "true");
	smmDSet(kSmmDFencedKey, "inflammable leaf");
	smmDLGoodNightSpinner();
	check(smmDLTestFamiliar == $familiar[Left-Hand Man] && fallbackDressCalls == 0
		&& smmDGet(kSmmGoodNightDressedKey) == "false" && smmDTaskProblem != "",
		"active garbo fence blocks rollover restore and leaves marker false");

	// M. Symmetric rollover guard on goodnight.adv.fax and goodnight.adv.locket.
	resetFixture();
	smmDSet(kSmmGoodNightDressedKey, "true");
	beforeSnap = smmDLSnapshotOutfit();
	smmDLGoodNightFax();
	check(faxCalls == 1 && markerDuringPrep == "false" && markerDuringAction == "false"
		&& smmDLOutfitMatchesSnapshot(beforeSnap) && smmDGet(kSmmGoodNightDressedKey) == "true" && fallbackDressCalls == 0,
		"goodnight.adv.fax uses the same rollover snapshot & restoration guard");

	resetFixture();
	smmDSet(kSmmGoodNightDressedKey, "true");
	beforeSnap = smmDLSnapshotOutfit();
	smmDLGoodNightLocket();
	check(locketCalls == 1 && markerDuringPrep == "false" && markerDuringAction == "false"
		&& smmDLOutfitMatchesSnapshot(beforeSnap) && smmDGet(kSmmGoodNightDressedKey) == "true" && fallbackDressCalls == 0,
		"goodnight.adv.locket uses the same rollover snapshot & restoration guard");

	// Already-done spinner returns before touching rollover marker or outfit.
	resetFixture();
	smmDSet(kSmmGoodNightDressedKey, "true");
	smmDSet("_timeSpinnerMinutesUsed", "10");
	beforeSnap = smmDLSnapshotOutfit();
	smmDLGoodNightSpinner();
	check(prepCalls == 0 && fightCalls == 0 && smmDLOutfitMatchesSnapshot(beforeSnap)
		&& smmDGet(kSmmGoodNightDressedKey) == "true",
		"already-complete spinner does not touch rollover outfit or marker");
}

// --- 4. full engine late-resume simulation -----------------------------------

string engineOrder;
int engineBuys;
int engineGoodNightRuns;
int engineCloseOutfitRuns;

boolean fxEngineSpinnerDone() {
	return smmDLSpinnerUnavailable(smmDLTestHasSpinner, smmDGet("_timeSpinnerMinutesUsed").to_int());
}
void fxEngineSpinner() {
	engineOrder += (engineOrder == "" ? "" : " ") + "goodnight.adv.spinner";
	smmDLGoodNightSpinner();
}
void fxEngineGoodNight() {
	engineGoodNightRuns += 1;
	engineOrder += (engineOrder == "" ? "" : " ") + "goodnight";
}
void fxEngineBuyTask() {
	engineBuys += 1;
	engineOrder += (engineOrder == "" ? "" : " ") + "diet.finish";
}
void fxEngineCloseOutfit() {
	engineCloseOutfitRuns += 1;
	engineOrder += (engineOrder == "" ? "" : " ") + "close.outfit";
	boolean unused = smmGoodNightRecordDress(true);
}
void fxEngineCloseBook() {
	engineOrder += (engineOrder == "" ? "" : " ") + "close.book";
}
void fxEngineCloseReport() {
	engineOrder += (engineOrder == "" ? "" : " ") + "close.report";
}

void setupEngineTable() {
	clear(smmDTasks);
	clear(smmDTaskIndex);
	smmDTAdd(6, "diet.finish", "stub nightcap drink", "", "", "fxEngineBuyTask", "", "", "on", "on");
	smmDTAdd(6, "goodnight.adv.spinner", "real spinner", "", "fxEngineSpinnerDone", "fxEngineSpinner", "", "", "on", "on");
	smmDTAdd(6, "goodnight", "stub goodnight", "", "", "fxEngineGoodNight", "", "", "on", "on");
	smmDTAdd(7, "close.outfit", "real rollover outfit readiness", "smmDTRolloverOutfitReady", "", "fxEngineCloseOutfit", "", "repeat nobuy", "on", "on");
	smmDTAdd(7, "close.book", "stub book", "", "", "fxEngineCloseBook", "", "repeat nobuy", "on", "on");
	smmDTAdd(7, "close.report", "stub report", "", "", "fxEngineCloseReport", "", "repeat nobuy", "on", "on");
}

void testEngineLateResume() {
	// Case 1: Late resume after goodnight succeeds, restores exact rollover outfit, skips close.outfit, repeats zero nightcap/purchase tasks.
	resetFixture();
	clear(smmDJournal);
	smmDJournalLoaded = true;
	smmDJournalOverride = "smm-test-timespinner-resume.txt";
	smmDJournalWrite();
	smmDSet("smm.daily.runner", "true");
	smmDSet("_smm.daily.done.diet.finish", smmDEpoch());
	smmDSet("_smm.daily.done.goodnight", smmDEpoch());
	smmDSet(kSmmGoodNightDressedKey, "true");
	dressPassMaxMP1 = 104;
	dressPassMaxMP2 = 116;
	SmmDLOutfitSnapshot beforeSnap = smmDLSnapshotOutfit();
	engineOrder = "";
	engineBuys = 0;
	engineGoodNightRuns = 0;
	engineCloseOutfitRuns = 0;

	setupEngineTable();
	smmDRun("");

	same(engineOrder, "goodnight.adv.spinner close.book close.report",
		"late resume runs spinner + book + report only, skipping already-done nightcap and close.outfit");
	check(engineBuys == 0 && engineGoodNightRuns == 0 && engineCloseOutfitRuns == 0,
		"late resume repeats zero purchases, zero goodnight actions, and zero close.outfit redress");
	check(smmDGet("_smm.daily.done.goodnight.adv.spinner") == smmDEpoch()
		&& smmDGet("_timeSpinnerMinutesUsed") == "10"
		&& smmDLOutfitMatchesSnapshot(beforeSnap)
		&& smmDGet(kSmmGoodNightDressedKey) == "true",
		"late resume marks spinner DONE at 10/10 and preserves the exact rollover outfit");

	// Case 2: Late resume where rollover restore fails -> unlocks close.outfit in the same run.
	resetFixture();
	clear(smmDJournal);
	smmDJournalLoaded = true;
	smmDJournalOverride = "smm-test-timespinner-resume-fail.txt";
	smmDJournalWrite();
	smmDSet("smm.daily.runner", "true");
	smmDSet("_smm.daily.done.diet.finish", smmDEpoch());
	smmDSet("_smm.daily.done.goodnight", smmDEpoch());
	smmDSet(kSmmGoodNightDressedKey, "true");
	failSnapshotEquip = true;
	fallbackDressResult = false;
	engineOrder = "";
	engineBuys = 0;
	engineGoodNightRuns = 0;
	engineCloseOutfitRuns = 0;

	setupEngineTable();
	smmDRun("");

	same(engineOrder, "goodnight.adv.spinner close.outfit close.book close.report",
		"failed rollover restore unlocks close.outfit on late resume");
	check(engineBuys == 0 && engineGoodNightRuns == 0 && engineCloseOutfitRuns == 1,
		"close.outfit runs once to recover rollover gear without repeating nightcap or purchases");

	// Case 3: Genuine insufficient capacity through smmDRun records diagnostic shortfall (not generic postcondition text) and stays open.
	resetFixture();
	clear(smmDJournal);
	smmDJournalLoaded = true;
	smmDJournalOverride = "smm-test-timespinner-shortfall.txt";
	smmDJournalWrite();
	smmDSet("smm.daily.runner", "true");
	smmDSet("_smm.daily.done.diet.finish", smmDEpoch());
	smmDSet("_smm.daily.done.goodnight", smmDEpoch());
	smmDSet(kSmmGoodNightDressedKey, "true");
	dressPassMaxMP1 = 104;
	dressPassMaxMP2 = 104;
	beforeSnap = smmDLSnapshotOutfit();
	engineOrder = "";
	engineBuys = 0;
	engineGoodNightRuns = 0;
	engineCloseOutfitRuns = 0;

	setupEngineTable();
	smmDRun("");

	string err = smmDGet("_smm.daily.error.goodnight.adv.spinner");
	check(smmDGet("_smm.daily.done.goodnight.adv.spinner") == "",
		"genuine low_capacity keeps goodnight.adv.spinner honestly unfinished");
	check(err.contains_text("low_capacity") && err.contains_text("104") && err.contains_text("8/10"),
		"engine records diagnostic shortfall instead of generic postcondition text: " + err);
	check(smmDLOutfitMatchesSnapshot(beforeSnap) && smmDGet(kSmmGoodNightDressedKey) == "true" && engineCloseOutfitRuns == 0,
		"shortfall late resume still restores exact rollover outfit and leaves close.outfit skipped");
}

void main() {
	try {
		testPureHelpers();
		testWayBackLoadoutAndSkips();
		testRolloverGuard();
		testEngineLateResume();
	} finally {
		smmTimeSpinnerTestMode = false;
		smmDLOverdrunkTestMode = false;
		smmDTestMode = false;
	}
	if (failures == 0) print("PASS smmTimeSpinnerTest: " + checks + " checks");
	else abort("FAILED smmTimeSpinnerTest: " + failures + " of " + checks);
}
