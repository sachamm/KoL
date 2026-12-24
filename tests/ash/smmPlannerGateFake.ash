// Fake game actions for the planner-gate call sites tests/smmdaily-tests.sh
// extracts from the production scripts (#556). Nothing here logs in, casts,
// fights, uses an item or sends a request: each action is written to gateLog.
import <smmDailyTasks.ash>

string gateLog; // the actions a call site took, one per line
string [string] gatePrefs;
int gateCasts; // casts that got past the planner to the cast adapter
boolean gateLive; // the daily pools are known
int gateMp = 5000; // MP on hand
int gateEffectTurns; // turns of any effect the character has
boolean gateBeaten;
PriorityRecord gateSneak;
int gateBuffTurns = -1; // turns the last cli_execute_if_needed was asked for

boolean gateAborted; // an abort cannot be caught, so a fake one ends the log instead
void gateNote(string what) { if (!gateAborted) gateLog += what + "\n"; }
void gateAbort(string why) { gateNote("aborted " + why); gateAborted = true; }
void gateAssert(boolean ok, string why) { if (!ok) gateAbort(why); }
string gateProperty(string name) { return gatePrefs contains name ? gatePrefs[name] : get_property(name); }
boolean gateCli(string command) { gateNote("cli " + command); return true; }
boolean gateCliIfNeeded(string command, effect e, int turns) { gateBuffTurns = turns; if (turns > gateEffectTurns) gateNote("cli " + command); return true; }
string gateVisit(string url) {
	gateNote("visit " + url);
	if (gateLive && url.contains_text("whichitem=9104")) // the Time-Spinner: one minute a Way Back in Time fight
		gatePrefs["_timeSpinnerMinutesUsed"] = (gatePrefs["_timeSpinnerMinutesUsed"].to_int() + 1).to_string();
	return "fight.php";
}
// The live pools: unknown logged out, or counted from the fixture's preferences.
SmmRPResource [string] gateResources() {
	if (!gateLive) return smmRPLiveResources();
	SmmRPResource [string] pools;
	void add(string id, string used, int limit) { pools[id] = new SmmRPResource(id, limit - gatePrefs[used].to_int(), true, ""); }
	add("time.minutes", "_timeSpinnerMinutesUsed", 10);
	add("genie.wishes", "_genieWishesUsed", 3);
	add("monkey.wishes", "_monkeyPawWishesUsed", 5);
	add("mp.nuns", "nunsVisits", 3);
	add("rest.free", "timesRested", 3);
	add("camera.copies", "_backUpUses", 11);
	return pools;
}
string gateVisit(string url, boolean post) { return gateVisit(url); }
string gateVisit(string url, boolean post, boolean encoded) { return gateVisit(url); }
string gateCombat(string macro) { gateNote("combat " + macro); return ""; }
string gateCombat() { gateNote("combat"); return ""; }
boolean gateCast(skill sk) { gateCasts += 1; return false; } // smmRPCastAdapter: refuses after counting
boolean gateUse(int quantity, item it) {
	gateNote("use " + it);
	return true;
}
boolean gateUse(item it, int quantity) { return gateUse(quantity, it); }
boolean gateThrow(item it) { gateNote("throw " + it); return true; }

int gateEffect(effect e) { return e == $effect[Beaten Up] ? (gateBeaten ? 1 : 0) : gateEffectTurns; }
boolean gateHaveSkill(skill sk) { return true; }
void gateMood() { gateNote("bounded mood"); }
boolean gateTrue() { return true; }
boolean gateTrue(string a) { return true; }
boolean gateTrue(int a) { return true; }
boolean gateTrue(item a) { return true; }
boolean gateTrue(monster a) { return true; }
boolean gateTrue(string a, boolean b) { return true; }
boolean gateFalse() { return false; }
boolean gateFalse(string a) { return false; }
int gateZero() { return 0; }
int gateOne() { return 1; }
int gateOne(item it) { return 1; }
int gateFull() { return 5000; }
int gateRests() { return 3; }
float gateGem(string gem) { return 0.0; }
void gateNothing() {}
void gateNothing(int a) {}
void gateNothing(monster a) {}
void gateNothing(string a) {}
void gateNothing(boolean a) {}
void gateNothing(skill a, int b) {}
void gateNothing(item a, int b) {}
void gateNothing(item a, int b, int c) {}
void gateDress(location l, string a, string b, string c) {}
void gateDress(string a) {}
boolean gateHp(string elem, int maxHp, int curHp, int hotMax, int hotStart, int hpFloor, boolean full) { return true; }
string gateLoop(monster foe) { return "ordinary fight"; }
PriorityRecord gateSneakChoice(int maxCost) { return gateSneak; }
PrioritySkillRecord gateKill() { PrioritySkillRecord r; r.theSkill = $skill[Shattering Punch]; r.usesAvailable = 3; return r; }
int gatePrice = 100;
int gatePrice(item it) { return gatePrice; }
boolean gateSpare = true; // a copy outside the Museum reserve
boolean gateReady(int quantity, item it, boolean spent) { return gateSpare; }
float gateAverage(item it) { return 100.0; }
void gateStop(string why, boolean problem) { gateNote("stop " + why); }
SmmNRBatch gatePlan(int wanted, int budget, int base, int resale, boolean fiveFinger, boolean canJelly, int cash, int value) {
	SmmNRBatch none;
	gateNote("plan jelly=" + canJelly);
	return none;
}
boolean gateEquip(slot s, item it) { return true; }
boolean gateArrived(int before, int after) { return true; }
float gateWorth(item it, int quantity) { return 100.0; }
int gateNone(item it) { return 0; }
