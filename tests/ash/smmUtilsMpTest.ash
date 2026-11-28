// Offline tests for burnMP's reserve arithmetic in KoLUtils' smmUtils.ash.
import <smmUtils.ash>

int checks = 0;
int failures = 0;
void check(boolean ok, string what) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL " + what, "red");
	}
}

void main() {
	check(burnMPTarget(-500, 2000) == 500, "a negative amount is the MP to keep");
	check(burnMPTarget(0, 2000) == 0, "zero burns everything");
	check(burnMPTarget(300, 2000) == 1700, "a positive amount is spent from what is held");
	check(burnMPTarget(300, 100) == 0, "never below zero");
	check(burnMPHoldsReserve(-500, 82), "under the reserve nothing is spent, the mood included");
	check(burnMPHoldsReserve(-500, 500), "at the reserve nothing is spent");
	check(!burnMPHoldsReserve(-500, 501), "over the reserve the rest may be spent");
	check(!burnMPHoldsReserve(0, 0) && !burnMPHoldsReserve(300, 100), "without a reserve there is nothing to hold");

	if (failures == 0) print("PASS smmUtilsMpTest: " + checks + " checks", "green");
	else print("FAIL smmUtilsMpTest: " + failures + " of " + checks + " checks failed", "red");
}
