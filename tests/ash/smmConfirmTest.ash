// Offline tests for scripts/smmConfirm.ash and headless confirmation safety.
import <smmConfirm.ash>
import <smmAutomation.ash>
import <smmDiet.ash>
import <smmRecovery.ash>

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
	check(smmConfirm("adventure in FantasyRealm with less than 30 adv?", true), "headless smmConfirm returns true default without blocking");
	check(!smmConfirm("proceed under the following circumstances?", false), "headless smmConfirm returns false default without blocking");
	check(!smmConfirm("Should we delete property 'example'?", false), "destructive confirmation defaults to false headless");
	if (failures == 0) print("PASS smmConfirmTest: " + checks + " checks");
	else print("FAILED smmConfirmTest: " + failures + " of " + checks);
}
