// Offline tests for taking the sausage grinder off a familiar (#506).
import <smmUnrestricted.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }
void main() {
	item grinder = $item[Kramco Sausage-o-Matic&trade;];
	item [familiar] held;
	check(smmDailyGrinderHolder(false, held, grinder) == $familiar[none], "nobody holds it, nothing to take");
	held[$familiar[Mosquito]] = $item[none];
	held[$familiar[Left-Hand Man]] = grinder;
	check(smmDailyGrinderHolder(false, held, grinder) == $familiar[Left-Hand Man], "the Left-Hand Man holding it is found");
	check(smmDailyGrinderHolder(true, held, grinder) == $familiar[none], "a grinder at hand leaves the familiar alone");
	check(smmDailyGrinderHolder(false, held, $item[replica Kramco Sausage-o-Matic&trade;]) == $familiar[none], "a different grinder is not taken");
	check(smmDailyGrinderHolder(false, held, $item[none]) == $familiar[none], "an empty familiar slot is never a match");
	// Logged out there is no grinder, and that is an answer, not an abort.
	check(!smmDailyGrinderAtHand(grinder), "no grinder at hand logged out");
	check(!smmDailyReadyGrinder(), "no grinder to make ready logged out");

	string src = file_to_buffer("scripts/smmUnrestricted.ash").to_string();
	int start = index_of(src, "void burn_sausages(boolean doNotOvereat)");
	string body = start < 0 ? "" : substring(src, start, index_of(src, "\n}", start));
	int ready = index_of(body, "smmDailyReadyGrinder()");
	int make = index_of(body, "madeOk = cli_execute(\"make \"");
	check(ready >= 0 && make > ready, "burn_sausages readies the grinder before making sausages");
	check(contains_text(body, "if (!madeOk && handling_choice()) abort("), "a failed craft stops only when a choice is left open");
	if (failures == 0) print("PASS smmSausageGrinderTest: " + checks + " checks");
	else print("FAILED smmSausageGrinderTest: " + failures + " of " + checks);
}
