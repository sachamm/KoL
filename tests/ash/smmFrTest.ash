// Offline tests for scripts/fr.ash.
import <fr.ash>

int checks;
int failures;
void check(boolean ok, string what) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL: " + what, "red");
	}
}

void main() {
	check(frShouldExitSameChoice(true, 1282, 1282), "staying in Out of Range (choice 1282) after key unlock triggers walk-away exit");
	check(!frShouldExitSameChoice(false, 1282, 1282), "completed choice does not submit an extra walk-away option");
	check(!frShouldExitSameChoice(true, 1282, 1283), "transitioning to a different follow-up choice does not auto-leave");
	check(!frShouldExitSameChoice(true, 0, 0), "unknown choice id (0) does not auto-leave");
	check(!frShouldExitSameChoice(true, -1, -1), "negative choice id does not auto-leave");
	location cyrkle = $location[The Faerie Cyrkle];
	check(frFightHpFloor(cyrkle, 1317) == 1317, "quadfaerie fights start on full HP even after a loss");
	check(frFightHpFloor($location[The Putrid Swamp], 850) == 850, "swamp fights still start on full HP");
	check(frFightHpFloor($location[The Mystic Wood], 850) == 0, "the wood still uses the usual estimate");
	check(frFightTryLimit(cyrkle, 5) == 10, "four losses in eight visits still leave room for the fifth win");
	check(frFightTryLimit(cyrkle, 1) == 6 && frFightTryLimit(cyrkle, 0) == 0, "a resume budgets only the remaining wins plus bounded retries");
	check(frFightTryLimit($location[The Putrid Swamp], 5) == 8, "other zones keep the original retry allowance");
	int [monster] killed;
	killed[$monster[fantasy forest faerie]] = 5;
	check(!frCyrkleFightsComplete(killed), "the preceding wood fights do not count as quadfaerie wins");
	killed[$monster[quadfaerie]] = 4;
	check(!frCyrkleFightsComplete(killed) && !frZoneFinished(cyrkle, "", killed), "a short grind returns false without aborting or authorizing the reward");
	killed[$monster[quadfaerie]] = 5;
	check(frCyrkleFightsComplete(killed) && !frZoneFinished(cyrkle, "The Faerie Cyrkle,", killed), "the fifth win still needs the final choice");
	check(frZoneFinished(cyrkle, "The Mystic Wood,", killed), "five wins and a consumed choice confirm a completed zone");
	if (my_adventures() == 0 && get_property("_frMonstersKilled") == "") {
		string done = get_property("_fantasyRealmDone");
		check(!grindFRZone(cyrkle, 2) && get_property("_fantasyRealmDone") == done, "an unfunded visit returns to the caller without marking the route done");
	}
	smmDTestMode = true;
	smmDTestBeatenUp = 3;
	smmDTestHealingState.walrus = false;
	check(!frCyrkleRecovered(), "an unavailable cure stops the route without another fight or a hard abort");
	smmDTestBeatenUp = 0;
	check(frCyrkleRecovered(), "a healthy character can continue without a cure");
	smmDTestMode = false;
	check(kFRSwampResWeight >= 100 && frSwampMaxString().starts_with("-ml, 100 stench res, ") && frSwampMaxString().contains_text("equip fantasyrealm g. e. m."), "the swamp dressup weighs stench resistance well above mainstat");
	check(frRetryEmptyVisit(1), "the first visit with neither a fight nor a choice is retried");
	check(!frRetryEmptyVisit(2), "a second empty visit in a row still stops the grind");
	check(!frRetryEmptyVisit(0), "no empty visit, no retry");
	check(frKeyObtainable(1, 0), "a key in hand allows a key route");
	check(frKeyObtainable(0, 10), "10 Rubees buy a key");
	check(!frKeyObtainable(0, 9), "no key and 9 Rubees skips key routes");
	check(gkFRKeyRoutes contains $item[Dragonscale breastplate], "the Dragonscale route needs a key");
	check(!(gkFRKeyRoutes contains $item[Rubee&trade;]), "the Rubee route opens the Foreboding Cave without a key");
	check(!frKeyAlreadyUsed("The Old Rubee Mine", "The Bandit Crossroads,The Towering Mountains,"), "the mine unlock still needs a key");
	check(frKeyAlreadyUsed("The Old Rubee Mine", "The Bandit Crossroads,The Old Rubee Mine,"), "a resumed run after the mine unlock needs no second key");
	check(!frKeyAlreadyUsed("", "The Bandit Crossroads,The Old Rubee Mine,"), "a route that names no area always fetches a key");
	string [int] offered = {1: "unlock The Old Rubee Mine", 11: "leave"};
	check(frChoiceOffered(1, offered), "an offered end choice is submitted");
	check(!frChoiceOffered(2, offered), "an end choice the game does not offer stops before submitting");
	if (failures == 0) print("PASS smmFrTest: " + checks + " checks");
	else print("FAILED smmFrTest: " + failures + " of " + checks);
}
