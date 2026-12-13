// Offline tests for scripts/smmConfirm.ash, duplicate-import compilation across
// callers, and headless fallback behavior.
import <smmConfirm.ash>
import <smmAutomation.ash>
import <smmDiet.ash>
import <smmRecovery.ash>
import <smmUnrestricted.ash>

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
	check(is_headless(), "offline test runtime runs headless");
	check(smmConfirm("headless true default", true), "headless smmConfirm returns true when defaultAnswer is true");
	check(!smmConfirm("headless false default", false), "headless smmConfirm returns false when defaultAnswer is false");
	check(dailyGrindConfirm("unsetConfirmTest", "unset preset true default", true), "unset dailyGrindConfirm falls through to headless smmConfirm true default");
	check(!dailyGrindConfirm("unsetConfirmTest", "unset preset false default", false), "unset dailyGrindConfirm falls through to headless smmConfirm false default");
	if (failures == 0) print("PASS smmConfirmTest: " + checks + " checks");
	else print("FAILED smmConfirmTest: " + failures + " of " + checks);
}
