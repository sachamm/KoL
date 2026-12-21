// Offline only: when the Neverending Party snack and booze quests hand in, and how the DJ quest dresses.
import <nep.ash>

int checks;
int failures;
void check(boolean ok, string what) {
	checks += 1;
	if (!ok) { failures += 1; print("FAIL: " + what, "red"); }
}

void main() {
	// With 8 turns between noncombats, turning in at free turn p+1 loses 9-p
	// free turns; waiting costs max(0, p-1) paid turns to the next one.
	check(nepDelayTurnIn(0, 10), "first free turn: wait, 9 free turns would be lost");
	check(nepDelayTurnIn(2, 10), "2026-11-30 case (third free turn): wait, 7 would be lost");
	check(nepDelayTurnIn(4, 10), "fifth free turn: 5 lost against 3 paid, wait");
	check(nepDelayTurnIn(5, 10), "sixth free encounter preserves the remaining free allowance rather than trading it for a hand-in");
	check(nepDelayTurnIn(8, 10), "December 5 booze case: handing in at eight used would close the party at nine");
	check(!nepDelayTurnIn(9, 10), "last free turn: nothing lost, hand in");
	check(!nepDelayTurnIn(12, 10), "free turns already gone: hand in");
	check(nepItemQuestHasFreeTurn("booze",9,10) && nepItemQuestHasFreeTurn("food",9,10),"snack and booze routes may use the tenth free encounter");
	check(!nepItemQuestHasFreeTurn("booze",10,10) && !nepItemQuestHasFreeTurn("food",10,10),"item quests stop before a paid encounter when the later hand-in is unavailable");
	check(nepItemQuestHasFreeTurn("dj",10,10),"DJ stopping policy remains separate from item hand-ins");
	// Pay the DJ: dress for items until the free fights left could not pay.
	check(nepDJSelector(5000, 0, 10) == "item", "a fresh DJ quest dresses for items");
	check(nepDJSelector(3500, 6, 10) == "meat", "3,500 owed with 4 free fights left: dress for Meat");
	check(nepDJSelector(2000, 7, 10) == "item", "2,000 owed with 3 left fits: stay on items");
	check(nepDJSelector(10000, 0, 10) == "meat", "hard mode needs the cap every fight");
	check(nepDJSelector(500, 10, 10) == "meat", "free fights gone: Meat finishes fastest");
	// Amp up (#381): the basement lights only with the kit; an unoffered option is left by the lowest offered one.
	check(nepAmpUpUsesBasement(1), "with an electronics kit the party goes to the basement");
	check(!nepAmpUpUsesBasement(0), "without an electronics kit the party fights instead");
	boolean [int] offered = {1: true, 3: true, 2: true};
	check(nepBasementExitOption(offered) == 1, "Basement Urges is left by the lowest offered option");
	boolean [int] none;
	check(nepBasementExitOption(none) == -1, "no offered option leaves nothing to pick");
	check(nepDJKeepGoing(4000, 9, 10), "a free fight is left: keep going");
	check(nepDJKeepGoing(800, 10, 10), "one paid fight finishes the quest: keep going");
	check(!nepDJKeepGoing(2500, 10, 10), "several paid fights to pay the DJ: stop");
	// Clean the place up: pace +item so the trash lasts the free fights.
	check(nepTrashSelector(1216, 0, 10, 0) == kNEPTrashSlow, "fresh trash quest at the ~200 cap would finish in 7: slow down");
	check(nepTrashSelector(1020, 1, 10, 196) == kNEPTrashSlow, "2026-12-07 after fight 1: 1,020 at 196 is 6 fights for 9 left");
	check(nepTrashSelector(900, 2, 10, 110) == kNEPTrashFast, "900 at 110 is 9 fights for 8 left: drop the penalty");
	check(nepTrashSelector(150, 9, 10, 120) == kNEPTrashFast, "last free fight: no reason to slow down");
	check(nepTrashSelector(0, 5, 10, 120) == kNEPTrashFast, "no trash left: plain Meat");
	check(nepTrashKeepGoing(500, 9, 10, 120), "a free fight is left: keep going");
	check(nepTrashKeepGoing(100, 10, 10, 120), "one paid fight finishes the quest: keep going");
	check(!nepTrashKeepGoing(400, 10, 10, 120), "several paid fights to finish: stop");
	check(nepTrashKeepGoing(40, 10, 10, 0), "unknown rate: the 47-a-fight floor still finishes 40");
	check(!nepTrashMayDispatch(true, "step1", 500, 10, 10, 120), "resumed with the free fights gone and 500 trash left: no encounter is dispatched");
	check(nepTrashMayDispatch(true, "step1", 100, 10, 10, 120), "resumed with one paid fight to finish: dispatch it");
	check(nepTrashMayDispatch(true, "step1", 500, 9, 10, 120), "a free fight is left: dispatch");
	check(nepTrashMayDispatch(false, "step1", 500, 10, 10, 120), "hard mode and other quests keep their own rules");
	check(nepTrashMayDispatch(true, "step2", 0, 10, 10, 120), "trash cleared: the All Done visit still runs");
	check(kNEPTrashSlow == "1 meat, -50 item drop", "slow trash selector prioritizes shedding +item over +meat on mixed gear");
	check(nepTrashAdditionalMax(kNEPTrashSlow, "-equip June Cleaver").contains_text("-equip cursed magnifying glass"), "slow trash mode excludes forced cursed magnifying glass (+13% item)");
	check(!nepTrashAdditionalMax(kNEPTrashFast, "-equip June Cleaver").contains_text("-equip cursed magnifying glass"), "fast trash mode keeps normal off-hand rules");
	string slowMax = maxStringAppend(kNEPTrashSlow, nepTrashAdditionalMax(kNEPTrashSlow, "-equip June Cleaver"));
	check(wantsToNotEquip(slowMax, $item[cursed magnifying glass]), "maximizerStringForDressup's wantsToNotEquip guard suppresses forced cursed magnifying glass in slow trash mode");
	check(!wantsToNotEquip(maxStringAppend(kNEPTrashFast, nepTrashAdditionalMax(kNEPTrashFast, "-equip June Cleaver")), $item[cursed magnifying glass]), "fast trash mode does not exclude cursed magnifying glass");
	// The grind's finally block restores Sacha's choice settings (#381 review).
	// Logged out KoLmafia keeps no choiceAdventure settings, so the plan is checked.
	string [int] before = {1328: "2"};
	string [int] back = nepChoicesToRestore(before);
	check(back[1328] == "2", "a choice Sacha had set (1328=2) is put back after the grind");
	check(back[1324] == "" && back[1325] == "" && back[1326] == "" && back[1327] == "", "choices that were unset before the grind are removed again");
	check(count(back) == 5, "all five party choices (1324 to 1328) are restored");
	check(count(nepSaveChoices()) == 5, "all five party choices are saved before the grind");
	if (failures == 0) print("PASS smmNepTest: " + checks + " checks");
	else print("FAILED smmNepTest: " + failures + " of " + checks);
}
