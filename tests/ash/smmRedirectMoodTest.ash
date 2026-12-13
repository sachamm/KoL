// The harness extracts the actual production helpers into this import.
import <smmRedirectMoodUnderTest.ash>

int checks;
int failures;
void check(boolean ok, string why) {
	checks += 1;
	if (!ok) { failures += 1; print("FAIL: " + why); }
}
void main(string arg) {
	fixtureMood = "grind";
	saveRedirectMood();
	fixtureMood = "cleaver";
	saveRedirectMood();
	fixtureMood = "vote";
	check(fixtureBackup == "grind", "consecutive redirects preserve the original mood");
	if (arg == "abort") {
		try { abort("REDIRECT_MOOD_EXPECTED_ABORT"); }
		finally {
			restoreRedirectMood();
			print("REDIRECT_MOOD_ABORT_RESTORED " + (fixtureMood == "grind" && !fixtureHasBackup));
		}
		return;
	}
	restoreRedirectMood();
	check(fixtureMood == "grind", "the last redirect restores without another adventure");
	check(!fixtureHasBackup, "restoration removes saved state");
	fixtureMood = "later";
	restoreRedirectMood();
	check(fixtureMood == "later", "cleanup without a redirect leaves the caller's mood");
	fixtureMood = "";
	saveRedirectMood();
	fixtureMood = "redirect";
	saveRedirectMood();
	restoreRedirectMood();
	check(fixtureMood == "" && !fixtureHasBackup, "an empty original mood is preserved");
	fixtureMood = "next-grind";
	saveRedirectMood();
	fixtureMood = "next-redirect";
	restoreRedirectMood();
	check(fixtureMood == "next-grind", "a later redirect captures a fresh original mood");
	if (failures == 0) print("PASS smmRedirectMoodTest: " + checks + " checks");
	else print("FAILED smmRedirectMoodTest: " + failures + " of " + checks);
}
