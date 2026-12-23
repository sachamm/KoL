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
	// NEP tracks its own writes to choiceAdventure1324..1328 (orig>written) in
	// smm.nep.savedChoices (#381, #406 P2): restores pre-prep originals, keeps
	// later external edits, leaves untouched choices alone, and rejects malformed
	// backups without deleting preferences.
	check(!starts_with(kNEPSavedChoicesKey, "_"),
		"saved-choices backup persists across rollover like choiceAdventure1324..1328");
	// 1) nepPrep sets 1324=""->"1", then nepQuestAutomation changes 1324="1"->"4" and 1328="2"->"4"
	string b = nepRecordChoiceWrite("", 1324, "", "1");
	b = nepRecordChoiceWrite(b, 1324, "1", "4");
	b = nepRecordChoiceWrite(b, 1328, "2", "4");
	string [int] cur = {1324: "4", 1328: "4"};
	string [int] plan = nepPlanChoiceRestore(nepParseChoiceBackup(b), cur);
	check(count(plan) == 2 && plan[1324] == "" && plan[1328] == "2",
		"pre-prep originals are restored (unset removed, 1328=2 restored) and untouched choices skipped");
	// 2) External edit after nepPrep: user changed 1328 to "3", so restore preserves "3"
	string [int] edited = {1324: "4", 1328: "3"};
	string [int] planEdited = nepPlanChoiceRestore(nepParseChoiceBackup(b), edited);
	check(count(planEdited) == 1 && planEdited[1324] == "" && !(planEdited contains 1328),
		"an external preference edit after nepPrep is preserved on restore");
	// 3) Next nepPrep after external edit records the user's new value ("3") as the original
	string b2 = nepRecordChoiceWrite(b, 1328, "3", "4");
	string [int] plan2 = nepPlanChoiceRestore(nepParseChoiceBackup(b2), cur);
	check(plan2[1328] == "3", "re-prepping after an external edit preserves the newer user value");
	// 4) Malformed, truncated, or duplicate backups fail closed and block live choice writes
	check(!nepParseChoiceBackup("1324=1|1325=5").valid
		&& !nepParseChoiceBackup("1324=2>").valid
		&& !nepParseChoiceBackup("1324=1>2|1324=2>3").valid
		&& !nepParseChoiceBackup("9999=1>2").valid
		&& !nepParseChoiceBackup("1324=1>2|").valid
		&& !nepCanWriteChoice("1324=1|1325=5", "2", "4")
		&& !nepCanWriteChoice("", "2|3", "4")
		&& !nepCanWriteChoice("", "2", "")
		&& nepCanWriteChoice(b, "4", "5")
		&& count(nepPlanChoiceRestore(nepParseChoiceBackup("1324=1|1325=5"), cur)) == 0
		&& nepRecordChoiceWrite("1324=1|1325=5", 1324, "1", "5") == "1324=1|1325=5",
		"malformed or truncated backups are refused without mutating preferences");
	check(count(nepSaveChoices()) == 5, "all five party choices are readable");
	// #454: the snack and booze items are bought only when the hand-in is the
	// next encounter, and a short buy fights instead of aborting.
	check(nepNoncombatDue("0"), "a counter at 0 means the noncombat is next");
	check(!nepNoncombatDue("4") && !nepNoncombatDue("7"), "2026-12-08 booze day: 4 encounters to the next noncombat at 10 used, so no hand-in is due");
	check(!nepNoncombatDue("") && !nepNoncombatDue("soon"), "an unreadable counter is not due");
	check(!nepHandInNow(7, 10, true), "the noncombat at the eighth encounter: fight, and buy nothing");
	check(!nepHandInNow(9, 10, false), "last free encounter but a fight is next: buy nothing");
	check(nepHandInNow(9, 10, true), "the noncombat on the last free encounter: hand in");
	check(nepHandInReady(true, 10, 10) && nepHandInReady(true, 10, 14), "all the items held: hand in");
	check(!nepHandInReady(true, 10, 9) && !nepHandInReady(true, 20, 10), "a refused or short buy fights instead of handing in");
	check(!nepHandInReady(true, 0, 0), "an unread item fights instead of handing in");
	check(!nepHandInReady(false, 10, 10), "items already held are not handed in early");
	// #455: item-gated options need their item, and every party choice has an exit.
	check(nepItemOptionOffered(1) && !nepItemOptionOffered(0), "the dress and the gas can options are set only with the item held");
	check(nepChoiceExitOption(1325, offered) == 1 && nepChoiceExitOption(1326, offered) == 1
		&& nepChoiceExitOption(1327, offered) == 1 && nepChoiceExitOption(1328, offered) == 1,
		"each room is left by the lowest offered option");
	boolean [int] bedroom = {2: true, 4: true, 5: true};
	check(nepChoiceExitOption(1325, bedroom) == 2, "the bedroom without option 1 is left by option 2");
	boolean [int] pause = {1: true, 2: true, 3: true, 4: true, 5: true};
	check(nepChoiceExitOption(1324, pause) == 1, "the room choice is left through a room");
	boolean [int] fightOnly = {5: true};
	check(nepChoiceExitOption(1324, fightOnly) == -1, "the room choice is never left by starting a fight");
	check(nepChoiceExitOption(1325, fightOnly) == 5, "option 5 of a room is not a fight");
	check(nepChoiceExitOption(1322, pause) == -1 && nepChoiceExitOption(1323, pause) == -1 && nepChoiceExitOption(1329, pause) == -1,
		"the quest offer, All Done and other choices are not party exits");
	check(nepChoiceExitOption(1326, none) == -1, "no offered option leaves nothing to pick");
	// #455: megawoots pacing. The football goes on until a football fight has been measured.
	check(!nepWootsHold(10, 0, 10, 0), "a fresh quest wears the football to measure it");
	check(nepWootsHold(22, 1, 10, 12), "22 megawoots, 9 fights left at 12: 8 football fights still reach 100, hold the football");
	check(!nepWootsHold(22, 3, 10, 12), "22 megawoots, 7 fights left at 12: 6 football fights fall short, football on");
	check(nepWootsHold(94, 7, 10, 12), "2026-12-19 case: 94 megawoots with 3 fights left, hold the football");
	check(!nepWootsHold(94, 9, 10, 12), "last free fight: football on");
	check(!nepWootsHold(100, 5, 10, 12), "the party is at 100: nothing to hold");
	// football first, then held: 12 a fight with the football and 0 without ends on fight 10
	int w = 10;
	int rate = 0;
	int reached = 0;
	for fight from 1 to 10 {
		boolean hold = nepWootsHold(w, fight - 1, 10, rate);
		if (!hold) { w += 12; rate = 12; }
		if (w >= 100 && reached == 0) reached = fight;
	}
	check(reached == 10, "paced at 12 megawoots a football fight, the party reaches 100 on the tenth free fight, not the eighth (got " + reached + ")");
	check(!nepWootsWantsBoost(94, 7, 10, 12), "2026-12-19 case: the kit is not sent for with the fights already enough");
	check(!nepWootsWantsBoost(10, 0, 10, 0), "no kit before a football fight has been measured");
	check(nepWootsWantsBoost(70, 7, 10, 8), "30 short with 3 fights left at 8: the kit plus two fights closes it");
	check(!nepWootsWantsBoost(40, 7, 10, 8), "60 short with 3 fights left at 8: the kit would be spent on a quest that cannot finish");
	check(!nepWootsWantsBoost(100, 7, 10, 8) && !nepWootsWantsBoost(70, 10, 10, 8), "no kit at 100 or after the free fights");
	check(nepWootsFootballGain(true, false, 22, 34) == 12, "a football fight's megawoots are its rate");
	check(nepWootsFootballGain(false, false, 22, 28) == 0, "a fight without the football does not set the rate");
	check(nepWootsFootballGain(true, true, 22, 54) == 0, "the kit's 20 is not a fight's rate");
	check(nepWootsFootballGain(true, false, 100, 0) == 0, "the count cleared by All Done is not a rate");
	check(nepWootsMayDispatch(true, "step1", 40, 9, 10, 12), "a free fight is left: dispatch");
	check(!nepWootsMayDispatch(true, "step1", 40, 10, 10, 12), "free fights gone and 60 megawoots short: no paid fight");
	check(!nepWootsMayDispatch(true, "step1", 94, 10, 10, 0), "free fights gone and no measured rate: no paid fight");
	check(nepWootsMayDispatch(true, "step1", 94, 10, 10, 12), "one paid fight finishes the quest: dispatch it");
	check(nepWootsMayDispatch(true, "step2", 100, 10, 10, 12), "the party is at 100: the All Done visit still runs");
	check(nepWootsMayDispatch(false, "step1", 40, 10, 10, 12), "hard mode and other quests keep their own rules");
	// #455: a declined quest is never asked for again.
	check(nepMayAskForQuest("", "unstarted", 0), "a fresh day asks for the quest");
	check(nepMayAskForQuest("", "unstarted", 1), "a wandering monster on the first visit: ask once more");
	check(!nepMayAskForQuest("", "unstarted", 2), "two visits without an offer: stop asking");
	check(!nepMayAskForQuest("", "", 0), "a declined quest (KoLmafia stores \"\") spends no encounter asking");
	check(!nepMayAskForQuest("", "finished", 0), "a finished quest is not asked for");
	check(!nepMayAskForQuest("woots", "step1", 0), "a quest in hand is not asked for");
	if (failures == 0) print("PASS smmNepTest: " + checks + " checks");
	else print("FAILED smmNepTest: " + failures + " of " + checks);
}
