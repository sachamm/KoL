// Offline only: when the Neverending Party snack and booze quests hand in.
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
	check(!nepDelayTurnIn(5, 10), "sixth free turn: 4 lost against 4 paid, hand in");
	check(!nepDelayTurnIn(9, 10), "last free turn: nothing lost, hand in");
	check(!nepDelayTurnIn(12, 10), "free turns already gone: hand in");
	if (failures == 0) print("PASS smmNepTest: " + checks + " checks");
	else print("FAILED smmNepTest: " + failures + " of " + checks);
}
