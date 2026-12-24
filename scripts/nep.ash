script "nep";
notify TQuilla;
since r26718;

import <smmAutomation.ash>;

string __nep_version = "0.1";

/**
Grind Neverending Party

"nep help" in the CLI for help

@author Sacha Mallais (TQuilla #2771003)
*/

int kTurnsPerNC = 8;
string kNEPQuestString = "Party Fair";
string kNEPAmpUp = "woots";
string kNEPClearGuests = "partiers";
string kNEPSnack = "food";
string kNEPBooze = "booze";
string kNEPPayTheDJ = "dj";
string kNEPCleanUp = "trash";



void printHelp() {
	print_html("<h2>nep</h2>");
	print_html("<br>Grind Neverending Party (NEP).</br>");
	print_html("<h3>Commands:</h3>");
	print_html("<br/><strong style=\"color:blue;\">party</strong>: get the quest (if needed) and do it");
	print_html("<br/><span style=\"color:blue;\">prep</span>: dress and buff for normal NEP");
	print_html("<br/><span style=\"color:blue;\">prephard</span>: dress and buff for hardcore NEP");
}



// The option to leave one of the party's choices (1324 to 1328) by when the
// planned one was not offered: the lowest one the game does offer, -1 when
// none is. In the four rooms (1325 to 1328) options 1 and 2 are a heal, stats
// or a buff and need no item (KoLmafia r29462, ChoiceAdventures). 1324 picks
// the room, so leaving it opens a room that is left in turn; its option 5
// starts a fight and is never taken as an exit (#381, #455).
int nepChoiceExitOption(int choice, boolean [int] offered) {
	if (choice < 1324 || choice > 1328) return -1;
	int pick = -1;
	foreach option in offered {
		if (option <= 0 || (choice == 1324 && option == 5)) continue;
		if (pick < 0 || option < pick) pick = option;
	}
	return pick;
}

int nepBasementExitOption(boolean [int] offered) {
	return nepChoiceExitOption(1328, offered);
}

// Leaves an open party choice by an offered option instead of leaving the
// character inside it: on 2026-12-19 the run stopped in Basement Urges and the
// rest of the day was lost.
void nepLeaveOpenChoice() {
	for tries from 1 to 2 {
		if (!handling_choice()) return;
		int choice = last_choice();
		boolean [int] offered;
		foreach option in available_choice_options() offered[option] = true;
		int pick = nepChoiceExitOption(choice, offered);
		if (pick < 0) return;
		print("Neverending Party: leaving choice " + choice + " by option " + pick + " (the planned option was not offered)", "orange");
		run_choice(pick);
	}
}

// The party offers its quest (choice 1322) on the first visit of the day.
// KoLmafia sets _questPartyFair to "unstarted" at rollover and to "" once the
// offer is declined (choice 1322/2); after that every visit is a fight or
// choice 1324 and no quest comes, so asking again only spends party
// encounters, paid ones once the free turns are gone (#455). Two visits allow
// for a wandering monster taking the first.
int kNEPQuestOfferVisits = 2;
boolean nepMayAskForQuest(string questName, string questStep, int visits) {
	return questName == "" && questStep != "finished" && questStep != "" && visits < kNEPQuestOfferVisits;
}

// returns the quest we're on, getting the quest if we're not on it already
// returns the empty string when the quest is finished, was declined or was not offered
// NOTE we're locked into normal vs hard the first time we go to the zone
string nepGetQuest(boolean partyHard) {
	string questString = "_questPartyFairQuest".get_property();
	int visits = 0;

	while (nepMayAskForQuest(questString, "_questPartyFair".get_property(), visits)) {
		visits += 1;
		if (partyHard)
			equip($item[PARTY HARD T-shirt], $slot[shirt]);
		else
			equip($item[none], $slot[shirt]);

		string pageString = advURLWithWanderingMonsterRedirect($location[The Neverending Party]);
// 		string pageString = advURL($location[The Neverending Party]);
		if (handling_choice()) {
			if (last_choice() != 1322) {
				// not the quest offer: its option 1 is something else
				print("Neverending Party: choice " + last_choice() + " is not the quest offer; not answering it as one", "orange");
				nepLeaveOpenChoice();
				break;
			}
			run_choice(1);

			clear_quest_log_cache();
			print_quest(kNEPQuestString);
			questString = "_questPartyFairQuest".get_property();
		} else // we redirected
			run_turn();
	}
	if (questString == "" && "_questPartyFair".get_property() != "finished")
		print("Neverending Party: no quest today (it was declined, or was not offered in " + visits + " visits)", "orange");

	print_quest(kNEPQuestString);
	return questString;
}



// Pay the DJ: none of the Meat is kept, a free fight gives at most 1,000 of
// it, and the quest ends the party once paid. Dressing for Meat from the start
// paid the DJ in 6 free fights on 2026-12-01 and lost the other 4. Dress for
// items instead, and for Meat only once the free fights left (all but the one
// in hand at the cap) could not pay what is still owed.
int kNEPFreeFightMeatCap = 1000;
string nepDJSelector(int meatOwed, int freeTurnsUsed, int freeTurns) {
	int freeLeft = max(0, freeTurns - freeTurnsUsed);
	return meatOwed > kNEPFreeFightMeatCap * max(0, freeLeft - 1) ? "meat" : "item";
}

// After the free fights, a paid turn only pays the DJ (no Meat is kept), so
// keep going only when one more fight finishes the quest and earns the favor.
boolean nepDJKeepGoing(int meatOwed, int freeTurnsUsed, int freeTurns) {
	return freeTurnsUsed < freeTurns || meatOwed <= kNEPFreeFightMeatCap;
}



// Clean the place up ends the party once the trash is gone. On 2026-12-07
// 1,216 trash went at 180-196 a fight dressed for Meat and the quest ended on
// free fight 7 of 10, losing 3. On 2026-12-11 1,240 trash still ended on free
// fight 7 with "50 meat, -25 item drop" because 50 meat outweighed -25 item
// drop on mixed gear (ring of the Skeleton Lord +25% item) and
// maximizerStringForDressup forced cursed magnifying glass (+13% item, blocking
// -item off-hands). KoL wiki (The Neverending Party Planner): about 47 a fight
// at +0% item, one more per ~+3% item, capped near 200; familiar item drops do
// not count. Pace to the free fights left: minimize +item (and exclude forced
// +item off-hands) while the last fight's rate would clear the trash before the
// last free fight, and return to plain Meat once it would not.
string kNEPTrashLastCleanedKey = "_smm.nep.trashLastCleaned";
int kNEPTrashFloor = 47;
string kNEPTrashFast = "50 meat";
string kNEPTrashSlow = "1 meat, -50 item drop";
string nepTrashSelector(int remaining, int freeTurnsUsed, int freeTurns, int lastCleaned) {
	int freeLeft = freeTurns - freeTurnsUsed;
	if (freeLeft <= 1 || remaining <= 0) return kNEPTrashFast;
	int rate = lastCleaned > 0 ? lastCleaned : 200;
	int fightsAtRate = (remaining + rate - 1) / rate;
	return fightsAtRate < freeLeft ? kNEPTrashSlow : kNEPTrashFast;
}

// Exclude cursed magnifying glass (+13% item, which maximizerStringForDressup
// otherwise forces via !wantsToNotEquip) during slow trash fights. This pauses
// its void-fight counter for those fights in exchange for freeing the off-hand
// for -item gear such as cursed arcane orb (-50% item).
string nepTrashAdditionalMax(string selector, string additional) {
	if (selector != kNEPTrashSlow) return additional;
	return maxStringAppend(additional, "-equip cursed magnifying glass");
}

// After the free fights a paid fight only cleans; keep going only when one
// more fight finishes the quest and earns the favor.
boolean nepTrashKeepGoing(int remaining, int freeTurnsUsed, int freeTurns, int lastCleaned) {
	return freeTurnsUsed < freeTurns || remaining <= max(lastCleaned, kNEPTrashFloor);
}

// Checked before every dispatch, so a resumed run with the free fights gone
// spends no paid encounter on trash it cannot finish (review of PR #205).
boolean nepTrashMayDispatch(boolean paceTrash, string questStep, int remaining, int freeTurnsUsed, int freeTurns, int lastCleaned) {
	return !paceTrash || questStep != "step1" || nepTrashKeepGoing(remaining, freeTurnsUsed, freeTurns, lastCleaned);
}

// Amp up the party (#455). The hype starts at 10 megawoots and the quest is
// ready at 100; the next visit then ends the party, free turns and all. The
// kit in the basement and the dress upstairs add 20 each at the noncombat,
// which takes a free encounter without a fight (KoLmafia r29462, ChoiceControl
// 1322, 1324, 1325 and 1328). A fight won adds megawoots too, more with the
// cosmetic football on. KoLmafia does not know how many and re-reads the quest
// log after every party fight, so _questPartyFairProgress is current. On
// 2026-12-19 (#381) the football took the party to 94 by the noncombat and the
// kit was sent for with free fights still left.
// Pace it like the DJ's Meat: fight without the football while football
// fights alone, from the next fight on, would still reach 100 by the last free
// fight. lastGain is what the last football fight added today; while none
// has been seen it is 0 and the football goes on, which measures it.
string kNEPWootsLastGainKey = "_smm.nep.wootsLastGain";
int kNEPWootsGoal = 100;
int kNEPWootsBoost = 20;
boolean nepWootsHold(int woots, int freeTurnsUsed, int freeTurns, int lastGain) {
	int freeLeft = freeTurns - freeTurnsUsed;
	int remaining = kNEPWootsGoal - woots;
	if (lastGain <= 0 || freeLeft <= 1 || remaining <= 0) return false;
	return remaining <= lastGain * (freeLeft - 1);
}

// The kit or the dress is worth its free encounter only when football fights
// alone would fall short and the 20 megawoots close the gap.
boolean nepWootsWantsBoost(int woots, int freeTurnsUsed, int freeTurns, int lastGain) {
	int freeLeft = freeTurns - freeTurnsUsed;
	int remaining = kNEPWootsGoal - woots;
	if (lastGain <= 0 || freeLeft < 1 || remaining <= 0) return false;
	return remaining > lastGain * freeLeft && remaining <= kNEPWootsBoost + lastGain * (freeLeft - 1);
}

// What a fight says about the football: its megawoots, when the football was
// on and neither a kit nor a dress was used; 0 otherwise.
int nepWootsFootballGain(boolean footballOn, boolean boostUsed, int wootsBefore, int wootsAfter) {
	if (!footballOn || boostUsed || wootsAfter <= wootsBefore) return 0;
	return wootsAfter - wootsBefore;
}

// Checked before every dispatch, as for the trash: after the free fights a
// paid fight is worth it only when it finishes the quest. At step2 the party
// is at 100 and the All Done visit still runs.
boolean nepWootsMayDispatch(boolean paceWoots, string questStep, int woots, int freeTurnsUsed, int freeTurns, int lastGain) {
	if (!paceWoots || questStep != "step1" || freeTurnsUsed < freeTurns) return true;
	return lastGain > 0 && kNEPWootsGoal - woots <= lastGain;
}

void nepDressup(boolean partyHard) {
	string partyQuest = "_questPartyFairQuest".get_property();

	// BASE OUTFIT
	string selectorString = "item";
	string famSelectorString = "item";
	string additionalString = "-equip pantogram pants, -equip mafia thumb ring, -equip Kramco Sausage-o-Matic&trade;, -equip June Cleaver, -equip Everfull Dart Holster"; // we're assuming we never need more than then 10 free quests to complete the quest (needs the Jurassic Parka)
	if (partyHard)
		additionalString += ", equip PARTY HARD T-shirt";

	// quest-specific tweaks to outfit and choices
	switch (partyQuest) {
	    case "":
		    print("no quest");
			break;

		case kNEPClearGuests:
			if (have_item($item[intimidating chainsaw])) {
				additionalString = maxStringAppend(additionalString, "equip intimidating chainsaw");
			}
			break;

		case kNEPCleanUp:
			// only need 450-500% +item to max out gains
			if (partyHard) {
				selectorString = "meat";
				famSelectorString = "default";
			} else {
				// normal mode finishes early: pace +item to the free fights left
				selectorString = nepTrashSelector("_questPartyFairProgress".get_property().to_int(),
					"_neverendingPartyFreeTurns".get_property().to_int(), 10,
					kNEPTrashLastCleanedKey.get_property().to_int());
				additionalString = nepTrashAdditionalMax(selectorString, additionalString);
				famSelectorString = "meat";
			}
			break;

		case kNEPSnack:
		case kNEPBooze:
			break;

		case kNEPAmpUp:
			// normal mode finishes early with the football on: pace it to the free fights left
			if (!partyHard && nepWootsHold("_questPartyFairProgress".get_property().to_int(),
					"_neverendingPartyFreeTurns".get_property().to_int(), 10,
					kNEPWootsLastGainKey.get_property().to_int()))
				additionalString = maxStringAppend(additionalString, "-equip cosmetic football");
			else
				additionalString = maxStringAppend(additionalString, "equip cosmetic football");
			break;

		case kNEPPayTheDJ:
			selectorString = nepDJSelector("_questPartyFairProgress".get_property().to_int(), "_neverendingPartyFreeTurns".get_property().to_int(), 10);
			additionalString = maxStringAppend(additionalString, "mox 300 min");
			break;

		default:
			abort("unknown NEP quest");
	}

	automate_dressup($location[The Neverending Party], selectorString, famSelectorString, additionalString);
}


// Tracks NEP's own changes to choiceAdventure1324..1328 in smm.nep.savedChoices
// as "n=orig>written|..." (persistent across rollover like the choices themselves).
// Only choices NEP wrote — and whose current value still matches what NEP wrote —
// are restored, so external edits are preserved (#381, #406 P2).
string kNEPSavedChoicesKey = "smm.nep.savedChoices";

record NepChoiceBackup {
	boolean valid;
	string [int] orig;
	string [int] written;
};

NepChoiceBackup nepParseChoiceBackup(string encoded) {
	NepChoiceBackup b;
	b.valid = true;
	if (encoded == "") return b;
	if (starts_with(encoded, "|") || ends_with(encoded, "|")) { b.valid = false; return b; }
	foreach _, part in split_string(encoded, "\\|") {
		int eq = index_of(part, "=");
		int gt = eq > 0 ? index_of(part, ">", eq + 1) : -1;
		if (eq <= 0 || gt <= eq) { b.valid = false; return b; }
		string nStr = substring(part, 0, eq);
		if (!is_integer(nStr)) { b.valid = false; return b; }
		int n = nStr.to_int();
		string orig = substring(part, eq + 1, gt);
		string wr = substring(part, gt + 1);
		if (n < 1324 || n > 1328 || (b.orig contains n) || wr == ""
				|| contains_text(orig, "=") || contains_text(orig, ">") || contains_text(orig, "|")
				|| contains_text(wr, "=") || contains_text(wr, ">") || contains_text(wr, "|")) {
			b.valid = false;
			return b;
		}
		b.orig[n] = orig;
		b.written[n] = wr;
	}
	return b;
}

string nepEncodeChoiceBackup(NepChoiceBackup b) {
	string out = "";
	for n from 1324 to 1328 {
		if (!(b.orig contains n)) continue;
		out += (out == "" ? "" : "|") + n + "=" + b.orig[n] + ">" + b.written[n];
	}
	return out;
}

boolean nepChoiceValueSafe(string v) {
	return !contains_text(v, "|") && !contains_text(v, "=") && !contains_text(v, ">");
}

boolean nepCanWriteChoice(string existing, string curr, string val) {
	return val != "" && nepChoiceValueSafe(curr) && nepChoiceValueSafe(val) && nepParseChoiceBackup(existing).valid;
}

string nepRecordChoiceWrite(string existing, int n, string curr, string val) {
	if (!nepCanWriteChoice(existing, curr, val)) return existing;
	NepChoiceBackup b = nepParseChoiceBackup(existing);
	if (!(b.orig contains n) || curr != b.written[n]) b.orig[n] = curr;
	b.written[n] = val;
	return nepEncodeChoiceBackup(b);
}

string [int] nepPlanChoiceRestore(NepChoiceBackup b, string [int] current) {
	string [int] plan;
	if (!b.valid) return plan;
	foreach n, orig in b.orig {
		string curr = current contains n ? current[n] : "";
		if (curr == b.written[n]) plan[n] = orig;
	}
	return plan;
}

string [int] nepSaveChoices() {
	string [int] saved;
	for n from 1324 to 1328 saved[n] = get_property("choiceAdventure" + n);
	return saved;
}

void nepSetChoice(int n, string val) {
	string existing = get_property(kNEPSavedChoicesKey);
	string curr = get_property("choiceAdventure" + n);
	if (!nepCanWriteChoice(existing, curr, val))
		abort("Neverending Party: refusing to change choiceAdventure" + n + " because " + kNEPSavedChoicesKey + " or current value is invalid");
	string next = nepRecordChoiceWrite(existing, n, curr, val);
	if (next != existing) set_property(kNEPSavedChoicesKey, next);
	set_property("choiceAdventure" + n, val);
}

void nepRestoreSavedChoices() {
	string encoded = get_property(kNEPSavedChoicesKey);
	if (encoded == "") return;
	NepChoiceBackup b = nepParseChoiceBackup(encoded);
	if (!b.valid) {
		print("Neverending Party: ignoring malformed " + kNEPSavedChoicesKey + " backup (" + encoded + "); leaving choice settings alone", "orange");
		return;
	}
	foreach n, was in nepPlanChoiceRestore(b, nepSaveChoices()) {
		if (was == "") remove_property("choiceAdventure" + n);
		else set_property("choiceAdventure" + n, was);
	}
	remove_property(kNEPSavedChoicesKey);
}


// An item-gated party option is offered only with its item in inventory: the
// kit for the basement lights (#381), the dress for the lamp and the gas can
// for the trash (#455). Setting such an option without the item stops the
// adventure on "Choice option is not available".
boolean nepItemOptionOffered(int itemsHeld) {
	return itemsHeld > 0;
}

void nepPrep(boolean partyHard) {
	nepGetQuest(partyHard);

	string partyQuest = "_questPartyFairQuest".get_property();
	// no quest (declined, or not offered): stop before buffing for a party with nothing to do
	if (partyQuest == "")
		abort("Neverending Party: there is no quest to prepare for");

	// do this first for the Hatter buff; normal trash wants less +item, not more
	if (partyHard || partyQuest != kNEPCleanUp)
		buffForItemDrop(1, $location[The Neverending Party], true);
	buffForMeatDrop(1, true);

	nepDressup(partyHard);

	// quest-specific tweaks to choices
	switch (partyQuest) {
		case kNEPClearGuests:
// 			set_property("choiceAdventure1324", "4"); // basement
// 			set_property("choiceAdventure1328", "3"); // intimidating chainsaw
			nepSetChoice(1324, "5"); // fight
			break;

		case kNEPCleanUp:
			if (partyHard && last_choice() != 1326) {
				fullAcquire($item[gas can]);
				if (nepItemOptionOffered(item_amount($item[gas can]))) {
					nepSetChoice(1324, "2"); // kitchen
					nepSetChoice(1326, "5"); // Burn some trash
				} else {
					print("Neverending Party: no gas can to burn the trash with; fighting instead", "orange");
					nepSetChoice(1324, "5"); // fight
				}
			} else {
				nepSetChoice(1324, "5"); // fight
			}
			break;

		case kNEPSnack:
			nepSetChoice(1324, "2"); // kitchen
			nepSetChoice(1326, "3"); // talk to geraldine
			break;

		case kNEPBooze:
			nepSetChoice(1324, "3"); // back yard
			nepSetChoice(1327, "3"); // talk to gerald
			break;

		case kNEPAmpUp:
			// normal mode paces the megawoots: nepQuestAutomation sends for the
			// kit or the dress only when the fights would fall short
			if (partyHard) fullAcquire($item[very small red dress]);
			if (partyHard && nepItemOptionOffered(item_amount($item[very small red dress]))) {
				nepSetChoice(1324, "1"); // upstairs
				nepSetChoice(1325, "5"); // toss red dress on the lamp
			} else {
				if (partyHard) print("Neverending Party: no very small red dress for the lamp; fighting instead", "orange");
				nepSetChoice(1324, "5"); // fight
			}
			break;

		case kNEPPayTheDJ:
			nepSetChoice(1324, "1"); // upstairs
			nepSetChoice(1325, "4"); // crack the safe
			break;

		default:
			abort("unknown NEP quest");
	}
}



// The snack and booze quests end at a noncombat. If it comes while free turns
// are left, turning in loses the rest of them; fighting there instead means
// the next noncombat may come after the free turns. Preserve all free
// encounters; do not buy paid turns merely to reach the later hand-in.
boolean nepDelayTurnIn(int freeTurnsUsed, int freeTurns) {
	return freeTurnsUsed < 0 || freeTurns < 1 || freeTurnsUsed + 1 < freeTurns;
}

boolean nepItemQuestHasFreeTurn(string quest,int used,int limit) {
 return (quest!=kNEPSnack && quest!=kNEPBooze) || (used>=0 && limit>0 && used<limit);
}

// KoLmafia counts party encounters down to the next noncombat in
// encountersUntilNEPChoice: 7 when the quest is taken and at each noncombat,
// one less for each party fight (r29462, ChoiceControl 1322 and 1324,
// FightRequest). At 0 the next party encounter is the noncombat. Anything
// else, an unreadable value included, is not due.
boolean nepNoncombatDue(string encountersUntilChoice) {
	return is_integer(encountersUntilChoice) && encountersUntilChoice.to_int() <= 0;
}

// The snack and booze hand-in happens only at a noncombat on the last free
// encounter. Buying the items earlier bought them on days the hand-in never
// came: the noncombat is the eighth encounter and the next is seven fights
// later, so two booze days on 2026-12-08 kept their 10 drinks (#454, #158).
boolean nepHandInNow(int freeTurnsUsed, int freeTurns, boolean noncombatDue) {
	return noncombatDue && !nepDelayTurnIn(freeTurnsUsed, freeTurns);
}

// Hand in only with all the items in inventory: option 4 is not offered
// without them. A refused or short buy means fighting, not an abort that loses
// the free fights left (#454; a refused acquire was seen on 2026-12-19, #381).
boolean nepHandInReady(boolean handInNow, int needed, int held) {
	return handInNow && needed > 0 && held >= needed;
}

// Amp up the party: Basement Urges (1328) offers option 4, "modify the living
// room lights", only with an electronics kit in inventory (issue #381).
boolean nepAmpUpUsesBasement(int kitsHeld) {
	return kitsHeld > 0;
}



void nepQuestAutomation() {
	boolean partyHard = "_partyHard".get_property().to_boolean();
	string partyQuest = "_questPartyFairQuest".get_property();
	int partyTurn = "_neverendingPartyFreeTurns".get_property().to_int();
	string tweakString;

	int neededNEPChoices; // number of choices we need to complete the quest

	switch (partyQuest) {
		case kNEPClearGuests:
			// even with all this crap, it takes many turns
// 			if (have_item($item[intimidating chainsaw]))
// 				tweakString = maxStringAppend(tweakString, "equip intimidating chainsaw");
//
// 			neededNEPChoices = 2;
// 			if (partyTurn >= 2 && partyTurn <= 3) {
// 				fullAcquire($item[jam band bootleg]);
// 				set_property("choiceAdventure1324", "1"); // upstairs
// 				set_property("choiceAdventure1325", "3"); // jam band bootleg
// 				neededNEPChoices = 1;
// 			} else if (partyTurn >= 4 && partyTurn <= 6) {
// 				fullAcquire($item[Purple Beast energy drink]);
// 				set_property("choiceAdventure1324", "3"); // back yard
// 				set_property("choiceAdventure1327", "5"); // Purple Beast energy drink
// 				neededNEPChoices = 0;
// 			} else {
// 				neededNEPChoices = 0;
// 				set_property("choiceAdventure1324", "5"); // fight
// 			}

			break;

		case kNEPCleanUp:
			if (partyHard) { // we want to get the choice ASAP to clear as much as possible
				neededNEPChoices = 2;
			}
			break;

		case kNEPSnack:
		case kNEPBooze:
			// figure out which booze/food
			if (questStage("_questPartyFair") >= 1) {
				// Handing the items over ends the party for the day, free turns
				// and all. Fight at the noncombat until the last free encounter,
				// and buy the items only when the hand-in is the next encounter.
				boolean handInNow = nepHandInNow(partyTurn, 10, nepNoncombatDue(get_property("encountersUntilNEPChoice")));
				int amountNeeded = 0;
				item itemNeeded = $item[none];
				if (handInNow) {
					int [int] progress_split;
					foreach key, v in get_property("_questPartyFairProgress").split_string(" ") {
						if (v == "") continue;
						progress_split.arrayAppend(v.to_int());
					}
					if (count(progress_split) >= 2) {
						amountNeeded = progress_split[0];
						itemNeeded = progress_split[1].to_item();
					}
					if (itemNeeded == $item[none] || amountNeeded < 1) {
						amountNeeded = 0;
						print("Neverending Party: could not read the snack or drink to hand in from \"" + get_property("_questPartyFairProgress") + "\"; fighting instead", "orange");
					} else {
						print("acquiring " + amountNeeded + " " + itemNeeded + "@ " + mall_price(itemNeeded) + " for the Neverending Party");
						fullAcquire(itemNeeded, amountNeeded);
						if (item_amount(itemNeeded) < amountNeeded)
							print("Neverending Party: could not acquire " + amountNeeded + " of " + itemNeeded + " (" + item_amount(itemNeeded) + " held); fighting instead of handing in", "orange");
					}
				}

				if (nepHandInReady(handInNow, amountNeeded, itemNeeded == $item[none] ? 0 : item_amount(itemNeeded))) {
					nepSetChoice(1326, "4"); // return the food to Geraldine
					nepSetChoice(1327, "4"); // return the booze to Gerald
					nepSetChoice(1324, partyQuest == kNEPSnack ? "2" : "3"); // kitchen or back yard
				} else
					nepSetChoice(1324, "5"); // fight
			}
			break;

		case kNEPAmpUp:
			neededNEPChoices = 0;
			if (!partyHard) {
				// Normal mode paces the megawoots to the free fights (#455): the
				// kit, or a dress already held, only when the fights would fall
				// short, and the kit is bought only when the noncombat is next.
				boolean boost = nepWootsWantsBoost("_questPartyFairProgress".get_property().to_int(), partyTurn, 10,
					kNEPWootsLastGainKey.get_property().to_int());
				if (boost && nepNoncombatDue(get_property("encountersUntilNEPChoice")))
					fullAcquire($item[electronics kit]);
				if (boost && nepAmpUpUsesBasement(item_amount($item[electronics kit]))) {
					nepSetChoice(1324, "4"); // basement
					nepSetChoice(1328, "4"); // modify living room lights
				} else if (boost && nepItemOptionOffered(item_amount($item[very small red dress]))) {
					nepSetChoice(1324, "1"); // upstairs
					nepSetChoice(1325, "5"); // toss red dress on the lamp
				} else
					nepSetChoice(1324, "5"); // fight
			} else if (partyTurn >= 2) {
				fullAcquire($item[electronics kit]);
				// Basement Urges offers "modify the living room lights" only with
				// the kit in inventory; without it option 4 is missing and the
				// choice stays open (issue #381, 2026-12-19). Fight instead.
				if (nepAmpUpUsesBasement(item_amount($item[electronics kit]))) {
					nepSetChoice(1324, "4"); // basement
					nepSetChoice(1328, "4"); // modify living room lights
				} else {
					print("Neverending Party: no electronics kit for the basement lights; fighting instead", "orange");
					nepSetChoice(1324, "5"); // fight
				}
			}
			break;

		case kNEPPayTheDJ:
			neededNEPChoices = 0;
			if (partyTurn >= 1) {
				nepSetChoice(1324, "5"); // fight
			}
			break;

		default:
			abort("unknown NEP quest");
	}

	print("want " + neededNEPChoices + " more choices", "green");
	boolean canGetFreeChoice = ((partyTurn + (2 * max(0, neededNEPChoices - 1))) + ("encountersUntilNEPChoice".get_property().to_int())) < 10;
	int futureChoices = neededNEPChoices - (canGetFreeChoice ? 1 : 0);
	if (futureChoices > 0) {
		tweakString = maxStringAppend(tweakString, "equip Jurassic Parka");
		set_property(kSpikolodonNextCombatKey, "true");
	}

	dressup(tweakString);
	setParkaMode("spikolodon"); // dressup is changing the parka mode
}



// Finishing the quest ends the party until rollover: on 2026-11-30 the next
// visit returned "Party's Over" with 8 of the 10 free turns unused. Any free
// turns left then are lost, so record that instead of trying to fight them.
void nepFightFreeLeftovers() {
	if (get_property("_questPartyFair") != "finished") return;
	int used = "_neverendingPartyFreeTurns".get_property().to_int();
	if (used >= 10) return;
	set_property("_smm.nep.blocked", "the quest is finished, so the party is over until rollover (" + (10 - used) + " free turns lost)");
	print("Neverending Party: the quest is finished and the party is over until rollover; " + (10 - used) + " free turns are lost", "orange");
}



void grindNeverendingParty() {
	boolean unused;
	string tweakString;
	boolean partyHard = "_partyHard".get_property().to_boolean();
	string partyQuest = "_questPartyFairQuest".get_property();
	string partyQuestStep = "_questPartyFair".get_property();
	int partyTurn = "_neverendingPartyFreeTurns".get_property().to_int();
	// Only the trash quest stores a bare count; booze and snack store "count itemid".
	int partyProgress = partyQuest == kNEPCleanUp ? "_questPartyFairProgress".get_property().to_int() : 0;

	boolean paceTrash = partyQuest == kNEPCleanUp && !partyHard;
	string trashSelector = paceTrash ? nepTrashSelector(partyProgress, partyTurn, 10, kNEPTrashLastCleanedKey.get_property().to_int()) : "";

	// The megawoots are a bare count too; normal mode paces them to the free fights.
	boolean paceWoots = partyQuest == kNEPAmpUp && !partyHard;
	int woots = paceWoots ? "_questPartyFairProgress".get_property().to_int() : 0;
	boolean wootsHold = paceWoots && nepWootsHold(woots, partyTurn, 10, kNEPWootsLastGainKey.get_property().to_int());
	boolean wootsPaidFight = false;

	try {
		while (partyQuestStep != "finished" && nepItemQuestHasFreeTurn(partyQuest,partyTurn,10)) {
			if (!nepTrashMayDispatch(paceTrash, partyQuestStep, partyProgress, partyTurn, 10, kNEPTrashLastCleanedKey.get_property().to_int())) {
				print("Neverending Party: the free fights are used and " + partyProgress + " trash is more than one fight cleans; leaving the quest unfinished", "orange");
				break;
			}
			if (!nepWootsMayDispatch(paceWoots, partyQuestStep, woots, partyTurn, 10, kNEPWootsLastGainKey.get_property().to_int())) {
				print("Neverending Party: the free fights are used and the party is at " + woots + " megawoots, more than one fight from 100; leaving the quest unfinished", "orange");
				break;
			}
			if (paceWoots && partyQuestStep == "step1" && partyTurn >= 10) {
				// one paid fight at most: a fight that adds nothing must not repeat
				if (wootsPaidFight) {
					print("Neverending Party: the paid fight left the party at " + woots + " megawoots; leaving the quest unfinished", "orange");
					break;
				}
				wootsPaidFight = true;
			}
			if (paceWoots) {
				boolean wanted = nepWootsHold(woots, partyTurn, 10, kNEPWootsLastGainKey.get_property().to_int());
				if (wanted != wootsHold) {
					print("Neverending Party: " + woots + " megawoots, " + (10 - partyTurn) + " free fights left; " + (wanted ? "taking the cosmetic football off" : "putting the cosmetic football on"), "blue");
					wootsHold = wanted;
					nepDressup(partyHard);
				}
			}
			if (paceTrash) {
				string wanted = nepTrashSelector(partyProgress, partyTurn, 10, kNEPTrashLastCleanedKey.get_property().to_int());
				if (wanted != trashSelector) {
					print("Neverending Party: " + partyProgress + " trash left, " + (10 - partyTurn) + " free fights left; dressing for " + wanted, "blue");
					nepDressup(partyHard);
					trashSelector = wanted;
				}
			}
			nepQuestAutomation();

			if (kSpikolodonNextCombatKey.get_property().to_boolean() && smmDBeatenUpTurns() > 0 && !smmDCureBeatenUp()) {
				set_property(kSpikolodonNextCombatKey, "false");
				print("Neverending Party [beaten-up-refusal]: spikolodon spikes not launched: Beaten Up (" + smmDBeatenUpTurns() + " turns) could not be cured via MP-only Tongue of the Walrus (" + smmDCureBeatenUpReason() + "); nothing was spent", "red");
				break;
			}

// 			unused = adv1($location[The Neverending Party], to_int(get_property("_neverendingPartyFreeTurns")) < 10 ? 0 : 1, "");
			boolean footballOn = equipped_amount($item[cosmetic football]) > 0;
			int boostsHeld = item_amount($item[electronics kit]) + item_amount($item[very small red dress]);
			redirectAdventure($location[The Neverending Party], 1);
			nepLeaveOpenChoice();

			partyTurn = "_neverendingPartyFreeTurns".get_property().to_int();
			partyQuestStep = get_property("_questPartyFair");
			if (paceWoots) {
				int wootsNow = "_questPartyFairProgress".get_property().to_int();
				int gain = nepWootsFootballGain(footballOn,
					item_amount($item[electronics kit]) + item_amount($item[very small red dress]) < boostsHeld, woots, wootsNow);
				if (gain > 0) set_property(kNEPWootsLastGainKey, gain);
				woots = wootsNow;
			}
			if (paceTrash) {
				int trashLeft = "_questPartyFairProgress".get_property().to_int();
				if (partyQuestStep == "step1" && trashLeft < partyProgress)
					set_property(kNEPTrashLastCleanedKey, partyProgress - trashLeft);
				partyProgress = trashLeft;
			}

			if (partyQuest == kNEPClearGuests && partyTurn >= 10)
				break;
			if (partyQuest == kNEPPayTheDJ && partyQuestStep != "finished"
				&& !nepDJKeepGoing("_questPartyFairProgress".get_property().to_int(), partyTurn, 10)) {
				print("Neverending Party: the free fights are used and the DJ is still owed more than one fight's Meat; leaving the quest unfinished", "orange");
				break;
			}
		}
		nepFightFreeLeftovers();

	} finally {
		set_property(kSpikolodonNextCombatKey, "false");
		nepRestoreSavedChoices();
		// an abort above (a choice option the game did not offer) must not
		// leave the character inside the party's choice for the rest of the day
		nepLeaveOpenChoice();
	}
}



// can we do something with these args?
void verifyArguments(string arguments) {
}


void main(string arguments) {
	print("nep args: " + arguments, "green");
	string [int] argv = split_string(arguments, " ");

	// HELP AND VERSION
	if (count(argv) == 1 && argv[0] == "version") {
		print("nep v" + __nep_version);
		return;
	} else if (count(argv) == 1 && argv[0] == "help") {
		printHelp();
		return;
	}

	verifyArguments(arguments);

	// ALREADY DONE
	string partyQuest = "_questPartyFair".get_property();
	if (get_property("_questPartyFair") == "finished") {
		if (count(argv) == 1 && argv[0] == "party") {
			try {
				if ("_neverendingPartyFreeTurns".get_property().to_int() < 10) {
					nepDressup("_partyHard".get_property().to_boolean());
					nepFightFreeLeftovers();
				}
			} finally {
				nepRestoreSavedChoices();
			}
		}
		print("Neverending Party is over! Exiting...", "green");
		return;
	}

	// PREP COMMANDS
	if (count(argv) == 1 && argv[0] == "dressup") {
		nepDressup(false);
		return;
	} else if (count(argv) == 1 && argv[0] == "dressuphard") {
		nepDressup(true);
		return;
	} else if (count(argv) == 1 && argv[0] == "quest") {
		nepGetQuest(false);
		return;
	} else if (count(argv) == 1 && argv[0] == "questhard") {
		nepGetQuest(true);
		return;
	} else if (count(argv) == 1 && argv[0] == "prep") {
		nepPrep(false);
		return;
	} else if (count(argv) == 1 && argv[0] == "prephard") {
		nepPrep(true);
		return;
	}

	// PARTY DOWN -- will accept the normal quest if we haven't already gotten the hard version with "nep prephard"
	if (count(argv) == 1 && argv[0] == "party") {
		cli_execute("prefref party");

		try {
			nepPrep("_partyHard".get_property().to_boolean()); // defaults to false if we haven't gotten the quest
			grindNeverendingParty();
		} finally {
			nepRestoreSavedChoices();
		}
	}
}
