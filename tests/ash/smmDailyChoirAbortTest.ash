// Expected aborts (#647): with Hell's Bell Choir installed and its demon bells
// on, neither garbo (scenario garbo) nor the IoTM route (route) starts.
import <smmDailyTasks.ash>

string abortIo(string op, string arg) {
	if (op == "workshed") return $item[Hell's Bell Choir].to_int().to_string();
	if (op == "get" && arg == kSmmChoirBellsProp) return "1001011";
	return "";
}

void main(string scenario) {
	smmDTestMode = true;
	smmDJournalOverride = "smm-daily-test-choirabort.txt";
	clear(smmDTestProps);
	smmDJournalLoaded = true;
	smmDJournalWrite();
	smmWorkshedTestIo = "abortIo";
	smmChoirTestState = "true|1001011|||20261225";
	try {
		if (scenario == "garbo") {
			boolean started = smmDTGarboRunFor("garbo", "ash print(\"UNSAFE_CHOIR_START\")", false, 0);
		} else {
			SmmRPPlan plan; plan.valid = true;
			smmIRRunPlan(plan);
		}
		print("UNSAFE_CHOIR_RETURNED");
	} finally {
		print("CHOIR_ABORT_KIND " + scenario + " [" + smmDGet("_smm.daily.haltKind") + "]");
	}
}
