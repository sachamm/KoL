// Crimbo 2026 event over (#393, council plan 5.4b): scaffolding.
//
// When the event ends the map feed comes back empty (or the labyrinth
// location is gone). The day must then be an ordinary one: no labyrinth day,
// garbo without nobarf, no curve for the diet, and ask.crimbo has nothing to
// wait for. Built on the current pure functions; lane B's turn split adds
// its own cases here.
//
// Still to come (needs an input the functions do not take yet): with
// yesterday's map ok but A Demonic Store inaccessible, garbo runs without
// nobarf. smmDCLabyrinthDayFrom has no store argument today; asked in #390.
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

void main() {
	smmDTestMode = true;
	clear(smmDTestProps);
	string savedEpoch = smmDTestEpoch;
	smmDTestEpoch = "20261231:231:1";
	try {
		// No map rows: nothing to rank.
		SmmDCLMapRow [string] none;
		float [string] pe = { "physical": 1710.0, "hot": 648.0, "cold": 481.0, "stench": 405.0, "spooky": 538.0, "sleaze": 280.0 };
		SmmDCLPile [int] piles = smmDCLPilesFrom(none, false, pe);
		check(count(piles) == 0, "no map rows, no piles");
		int targets = count(piles);

		// No labyrinth day, whichever way the event ended.
		check(!smmDCLabyrinthDayFrom(true, true, true, "true", "", targets), "the map came back empty: no labyrinth day");
		check(!smmDCLabyrinthDayFrom(true, false, true, "true", "", 5), "the location is gone: no labyrinth day");
		check(!smmDCLabyrinthDayFrom(true, false, true, "", "", 0), "no answer to the trial question either");

		// garbo runs without nobarf.
		boolean noBarf = smmDCLabyrinthDayFrom(true, true, true, "true", "", targets);
		check(smmDTGarboArgsWithNoBarf("", noBarf) == "", "garbo gets no nobarf");
		check(smmDTGarboArgsWithNoBarf("nodiet", noBarf) == "nodiet", "nor beside other garbo args");

		// No curve, so the diet values turns at the ordinary turn value only.
		check(smmDCLBuildCurveStringFrom(piles, 5175.0, 0.25, 50) == "", "no curve for today");
		check(smmDCLTomorrowCurveFrom(piles, 5175.0, 50) == "", "no curve for tomorrow");
		check(smmDCLSecondGiantVeinCurveFrom(piles, 5175.0, 0.25, 50) == "", "no second Giant Vein curve");
		check(smmDCDietValuationArgsFrom(noBarf, false, true, 4500, "", "", "", 0, 0.0, 0, -1, 0.0, -1, -1, 0.0) == "",
			"no labyrinth day: the diet gets no Crimbo valuation args");
		check(smmDCDietValuationArgsFrom(noBarf, true, true, 4500, "", "", "", 0, 0.0, 0, -1, 0.0, -1, -1, 0.0) == "",
			"nor at the finish");

		// ask.crimbo does not wait: with the map tried today and empty (or the
		// location gone, as on CI's KoLmafia), the labyrinth question is not asked.
		smmDSet("_smm.crimbo.mapAttemptEpoch", smmDEpoch());
		clear(smmDCLMapCache);
		smmDCLMapLoaded = true;
		check(!smmDCLWanted(), "the labyrinth is not wanted after an empty map today");
		check(!smmDCAskTrial(), "so ask.crimbo does not ask about labyrinth turns");
		check(!smmDCAskGrimoireFrom("", true, true, 0), "and has no grimoire to ask about with none unread");
	} finally {
		clear(smmDCLMapCache);
		smmDCLMapLoaded = false;
		smmDTestEpoch = savedEpoch;
		clear(smmDTestProps);
		smmDTestMode = false;
	}
	if (failures == 0) print("PASS smmDailyCrimboEventOverTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboEventOverTest: " + failures + " of " + checks);
}
