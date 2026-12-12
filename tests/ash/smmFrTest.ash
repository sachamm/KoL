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
	check(frRetryEmptyVisit(1), "the first visit with neither a fight nor a choice is retried");
	check(!frRetryEmptyVisit(2), "a second empty visit in a row still stops the grind");
	check(!frRetryEmptyVisit(0), "no empty visit, no retry");
	if (failures == 0) print("PASS smmFrTest: " + checks + " checks");
	else print("FAILED smmFrTest: " + failures + " of " + checks);
}
