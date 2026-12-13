// Fake mood API for the extracted production helpers: no user prefs or login.
string fixtureMood;
string fixtureBackup;
boolean fixtureHasBackup;
boolean haveSavedMood() { return fixtureHasBackup; }
void saveMood() { fixtureBackup = fixtureMood; fixtureHasBackup = true; }
void restoreSavedMood() { fixtureMood = fixtureBackup; }
void deleteSavedMood() { fixtureHasBackup = false; fixtureBackup = ""; }
