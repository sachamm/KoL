// A yes/no question. It waits a minute for an answer, then takes the default
// (Sacha, 2026-12-11: every question waits a minute). Only a headless KoLmafia
// takes the default at once: its console prompt ignores the timeout and would
// hold the run.
boolean smmConfirm(string prompt, boolean defaultAnswer) {
	if (is_headless()) {
		print(prompt + " -- " + defaultAnswer + " (headless: the default answer)", "blue");
		return defaultAnswer;
	}
	return user_confirm(prompt, 60000, defaultAnswer);
}
