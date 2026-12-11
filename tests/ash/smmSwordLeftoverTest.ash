import <smmUnrestricted.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }
void main() {
 check(smmSwordReplacementWins(99, true, 1, 26000.0, 1500.0), "the last kill goes to a fight whose replacement loot is worth more");
 check(!smmSwordReplacementWins(100, true, 1, 26000.0, 1500.0), "no Sword once it has made 100 kills");
 check(!smmSwordReplacementWins(99, false, 1, 26000.0, 1500.0), "no Sword without a copied monster");
 check(!smmSwordReplacementWins(99, true, 0, 26000.0, 1500.0), "no Sword when the planner reserves its last replacement");
 check(!smmSwordReplacementWins(99, true, 1, 1500.0, 1500.0), "the outfit's familiar keeps a fight the Sword does not beat");
 check(smmSwordReplacementWins(0, true, 3, 900.0, 800.0), "any kill count under 100 can use the Sword");
 // Logged out nobody owns the Sword, so the live check refuses before valuing anything.
 check(!smmSwordBeatsFamiliar($monster[garbage tourist], $familiar[none], $item[none]), "an unowned Sword never wins");
 check(!smmSwordBeatsFamiliar($monster[none], $familiar[none], $item[none]), "no target, no Sword");
 if (failures == 0) print("PASS smmSwordLeftoverTest: " + checks + " checks");
 else print("FAILED smmSwordLeftoverTest: " + failures + " of " + checks);
}
