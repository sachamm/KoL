// Fake game state for the extracted production redirect choice (#562): no user
// prefs, login, outfit change or adventure.
string kSpikolodonNextCombatKey = "_smm.kSpikolodonNextCombat";
string kAvalancheNextCombatKey = "_smm.kAvalancheNextCombat";
string kForcedNcPendingKey = "_smm.forcedNC.pending";
string kRedirectSavedEquipSetKey = "fixture";
boolean [monster] smmDRedirectMonsters;

string [string] fixturePrefs;
boolean fixtureLucky;
boolean fixtureRonin;
boolean fixtureGoblin;
boolean fixtureVote;
int fixturePervert;
location fixtureDressed; // where a redirect dressed for; none without one
string fixtureSelector;

string fixtureProperty(string name) { return fixturePrefs[name]; }
int fixtureEffect(effect e) { return e == $effect[Lucky!] && fixtureLucky ? 1 : 0; }
void fixtureSetLocation(location l) {}

void assert(boolean ok, string why) { if (!ok) abort(why); }
boolean inRonin() { return fixtureRonin; }
boolean isToteSwitchSafe() { return true; }
string maxStringAppend(string base, string more) { return base == "" ? more : base + ", " + more; }
location smmLuckyDestination(location requested) { return $location[The Oasis]; }
boolean sotsRedirectAllowed(location l) { return l != $location[none]; }
location redirectionDelayLocation() { return $location[Noob Cave]; }
float chanceOfSausageGoblinNextTurn() { return fixtureGoblin ? 1.0 : 0.0; }
boolean voteMonsterNext() { return fixtureVote; }
boolean wantVoteMonster() { return fixtureVote; }
string smmVoteRedirectMaxString(string base, int freeFights) { return base; }
float nonCombatChance(location l) { return 0.0; }
int smutOrcPervertProgress() { return fixturePervert; }

void saveRedirectMood() {}
void restoreRedirectMood() {}
void setDefaultMoodForLocation(location l) {}
void backupAutomatedDressup(string key) {}
void restoreAutomatedDressup(string key) {}
void automate_dressup(location l, string selector, string familiarSelector, string maxString) { fixtureDressed = l; fixtureSelector = selector; }
void dressup(string tweak, boolean replaceExisting) {}
