// The Asdon load (issue #612, workshed plan follow-up 4) against a stand-in for
// the game: when it is due, which bottles it burns, the first small drive, the
// batches, and a soft stop on every refusal.
import <smmDailyTasks.ash>

int checks;
int failures;
void check(boolean ok, string what) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + what, "red"); } }

item gin = $item[bottle of gin];
item vodka = $item[bottle of vodka];
item tequila = $item[bottle of tequila];
item rum = $item[bottle of rum];

boolean fxInstalled;
boolean fxBusy;
int fxSeconds;
int fxTurns;
int fxOther;
int fxGauge;
int fxPerBottle;
int fxMeat;
int fxBonus;
int fxBonusRise;
boolean fxBurnRefused;
int fxBurnCost;
int fxDrivesWork; // drives the game accepts before it refuses
string [string] fxProps;
int [int] fxHeld;
string [int] fxCalls;

string fxIo(string op, string arg) {
	if (op == "burn" || op == "drive") fxCalls[count(fxCalls)] = op + ":" + arg;
	switch (op) {
		case "installed": return fxInstalled.to_string();
		case "busy": return fxBusy.to_string();
		case "today": return "20270105";
		case "seconds": return fxSeconds.to_string();
		case "get": return (fxProps contains arg) ? fxProps[arg] : "";
		case "set": { int at = index_of(arg, "="); fxProps[substring(arg, 0, at)] = substring(arg, at + 1); return "true"; }
		case "turns": return fxTurns.to_string();
		case "other": return fxOther.to_string();
		case "bonus": return fxBonus.to_string();
		case "spent": return fxMeat.to_string();
		case "held": return ((fxHeld contains arg.to_int()) ? fxHeld[arg.to_int()] : 0).to_string();
		case "gauge": return fxGauge.to_string();
		case "burn": {
			string [int] part = split_string(arg, ":");
			if (fxBurnRefused) return "false";
			fxHeld[part[0].to_int()] -= part[1].to_int();
			fxGauge += fxPerBottle * part[1].to_int();
			fxMeat -= fxBurnCost;
			return "true";
		}
		case "drive": {
			int drives = arg.to_int();
			if (drives > fxDrivesWork || fxGauge < 37 * drives) return "true"; // KoLmafia prints and goes on
			fxDrivesWork -= drives;
			if (fxTurns == 0) fxBonus += fxBonusRise;
			fxGauge -= 37 * drives; fxTurns += 30 * drives;
			return "true";
		}
		case "say": return "true";
	}
	abort("fxIo: unknown operation " + op);
	return "";
}

int calls(string prefix) { int n = 0; foreach i, c in fxCalls if (c.starts_with(prefix)) n += 1; return n; }
void fresh() {
	clear(fxProps); clear(fxHeld); clear(fxCalls);
	fxInstalled = true; fxBusy = false; fxSeconds = 3600; fxTurns = 0; fxOther = 0; fxGauge = 0; fxPerBottle = 3;
	fxMeat = 1000; fxBonus = 500; fxBonusRise = 50; fxBurnRefused = false; fxBurnCost = 0; fxDrivesWork = 100000;
	fxHeld[rum.to_int()] = 70248;
	fxProps["smm.IR.museumSpend." + rum.to_int()] = "true";
	SmmALResult none; smmALLast = none;
}

void testStock() {
	check(smmALBurnableFrom(true, "true", "", 100) == 100, "released rum is all fuel");
	check(smmALBurnableFrom(true, "", "", 100) == 0 && smmALBurnableFrom(true, "false", "0", 100) == 0, "unreleased rum is never burned");
	check(smmALBurnableFrom(false, "true", "", 100) == 0, "another kind needs its keep count");
	check(smmALBurnableFrom(false, "true", "60", 100) == 40 && smmALBurnableFrom(false, "true", "200", 100) == 0, "only the bottles above the keep count burn");
	check(smmALBurnableFrom(true, "true", "25k", 100) == 0 && smmALBurnableFrom(true, "true", "-5", 100) == 0, "a mistyped keep count burns nothing");
	boolean sells = false;
	foreach i, it in kSmmALKinds if (it == vodka) sells = true;
	check(!sells && kSmmALKinds[count(kSmmALKinds) - 1] == rum, "vodka is not fuel, and rum comes last");
	check(smmALTurnsFromFuel(36) == 0 && smmALTurnsFromFuel(37) == 30 && smmALTurnsFromFuel(1480) == 1200, "37 fuel is 30 turns");
	check(smmALBottlesFor(37) == 13 && smmALBottlesFor(0) == 0 && smmALBottlesFor(-5) == 0, "13 bottles make one drive");
	check(smmALLoadTurnsFrom("3000") == 3000 && smmALLoadTurnsFrom("x") == 3000 && smmALLoadTurnsFrom("90000") == 6000 && smmALLoadTurnsFrom("0") == 30, "load size bounds");
}

void testDue() {
	SmmALForecast f = new SmmALForecast("auto", "on", false, false, 0, 0, 0);
	check(smmALForecastFrom(f) == "", "ordinary days are Barf days");
	f.mining = true;
	check(smmALForecastFrom(f).contains_text("labyrinth"), "no load for mining days");
	f.setting = " Barf "; check(smmALForecastFrom(f) == "", "Sacha's barf overrides the forecast");
	f.setting = "hold"; f.mining = false; check(smmALForecastFrom(f).contains_text("hold"), "hold stops loads");
	f.setting = "brf"; check(smmALForecastFrom(f) != "", "a typo is no load");
	f.setting = "auto"; f.noBarf = true; check(smmALForecastFrom(f).contains_text("nobarf"), "nobarf is no Barf day");
	f.noBarf = false; f.garboMode = "off"; check(smmALForecastFrom(f).contains_text("garbo"), "nor is a day without garbo");
	f.garboMode = "on"; f.days = 3; f.turns = 1000; f.barfTurns = 199;
	check(smmALForecastFrom(f).contains_text("19%"), "under 20% of the turns at Barf: no reload");
	f.barfTurns = 200; check(smmALForecastFrom(f) == "", "20% is enough");
	f.barfTurns = 0; f.days = 2; check(smmALForecastFrom(f) == "", "two days are too few to judge");

	check(smmALDueFrom("", 2199, 0, "", 494) == "", "due under 2,200 turns with fuel for 1,200");
	check(smmALDueFrom("", 2200, 0, "", 5000).contains_text("2200 turns"), "not due at 2,200");
	check(smmALDueFrom("", 0, 0, "", 493).contains_text("493 bottles"), "not due when the stock covers less than 1,200 turns");
	check(smmALDueFrom("20270104|x", 0, 0, "", 5000).contains_text(kSmmALRefusedProp), "not due after a refusal until it is cleared");
	check(smmALDueFrom("", 0, 12, "", 5000).contains_text("another driving style"), "not due while another driving style is active");
	fresh(); fxOther = 12;
	check(smmALDue().contains_text("another driving style"), "read from the game before the change is spent");
	check(smmALDueFrom("", 0, 0, "mining", 5000) == "mining", "not due before other days");
	fresh();
	smmDTestProps["smm.daily.asdonForecast"] = "barf";
	check(smmWorkshedIo("asdon", "due") == "", "the scheduler's hook answers due");
	smmDTestProps["smm.daily.asdonForecast"] = "";
	fresh(); clear(fxProps);
	smmDTestProps["smm.daily.asdonForecast"] = "barf";
	check(smmWorkshedIo("asdon", "due").contains_text("museumSpend.787"), "and names the setting that releases rum");
	smmDTestProps["smm.daily.asdonForecast"] = "";
	check(count(fxCalls) == 0, "asking burns and drives nothing");
}

void testLoad() {
	fresh();
	SmmALResult r = smmALLoad(3000, false);
	check(r.problem == "" && r.turnsAdded == 3000 && fxTurns == 3000, "a load reaches its goal: " + r.problem + " " + r.turnsAdded);
	check(fxCalls[0] == "burn:787:13" && fxCalls[1] == "drive:1", "it starts with 13 bottles and one drive");
	check(r.bottles == 70248 - fxHeld[rum.to_int()] && r.bottles >= 1234 && r.bottles <= 1236, "about 1,234 bottles: " + r.bottles);
	check(calls("drive") == 11 && fxMeat == 1000, "then batches of ten drives, with no Meat spent");
	check(fxProps[kSmmALLastProp].starts_with("20270105|3000|") && !(fxProps contains kSmmALRefusedProp), "the load is recorded");
	check(smmALHook("result").contains_text("|+3000 turns") && r.note.contains_text("+50"), "and described for the ledger");
	check(smmALValueFrom(3000, 1234) == 309000 - 43190, "valued at 103 Meat a turn less the bottles' autosell");

	// the same evening again: the goal is reached
	clear(fxCalls);
	check(smmALLoad(3000, false).problem == "" && count(fxCalls) == 0, "a finished load is not doubled");
	check(smmALHook("result") == "", "and adds nothing to the ledger");
	r = smmALLoad(30, true);
	check(r.turnsAdded == 30, "by hand, a new load may follow");
	fresh(); fxTurns = 330; fxProps[kSmmALGoalProp] = "20270105|3000";
	r = smmALLoad(30, true);
	check(r.turnsAdded == 30 && r.bottles == 13 && fxProps[kSmmALGoalProp] == "20270105|3000", "one drive by hand is one drive, whatever an interrupted visit left");
	fresh(); smmALLoad(30, true);
	check(smmALLoad(3000, false).turnsAdded == 3000, "and a visit after it still loads in full");

	// interrupted after 330 turns: only the rest is loaded
	fresh(); fxTurns = 330; fxBonus = 550;
	fxProps[kSmmALGoalProp] = "20270105|3000";
	r = smmALLoad(3000, false);
	check(fxTurns == 3000 && r.turnsAdded == 2670, "an interrupted load is finished, not doubled");
	fresh(); fxProps[kSmmALGoalProp] = "20270104|3000"; fxTurns = 600;
	check(smmALLoad(300, false).turnsAdded == 300, "yesterday's goal is ignored");

	// kinds in order, above their keep counts, never vodka
	fresh();
	fxHeld[gin.to_int()] = 105; fxHeld[tequila.to_int()] = 50; fxHeld[vodka.to_int()] = 500;
	foreach it in $items[bottle of gin, bottle of tequila, bottle of vodka] fxProps["smm.IR.museumSpend." + it.to_int()] = "true";
	fxProps["smm.asdon.keep." + gin.to_int()] = "100";
	r = smmALLoad(300, false);
	check(fxCalls[0] == "burn:237:5" && fxCalls[1] == "burn:787:8", "the train's bottles first, then rum");
	check(fxHeld[gin.to_int()] == 100 && fxHeld[tequila.to_int()] == 50 && fxHeld[vodka.to_int()] == 500, "kept piles and vodka stay");

	// fuel already in the tank is used first
	fresh(); fxGauge = 100;
	r = smmALLoad(60, false);
	check(r.turnsAdded == 60 && r.bottles == 0, "a full tank needs no bottles");

	// the stock runs out: a smaller load, no problem
	fresh(); fxHeld[rum.to_int()] = 500;
	r = smmALLoad(3000, false);
	check(r.problem == "" && r.turnsAdded == 1200 && r.note.contains_text("ran out"), "the load adds what the stock covers: " + r.turnsAdded);
	check(fxHeld[rum.to_int()] >= 5 && fxGauge < 3, "bottles that cannot complete a drive stay: " + fxHeld[rum.to_int()]);
	fresh(); fxHeld[rum.to_int()] = 12;
	r = smmALLoad(30, false);
	check(r.problem.contains_text("one drive") && !r.refused && count(fxCalls) == 0 && fxHeld[rum.to_int()] == 12, "too little for one drive burns nothing");

	// a little under 3 fuel a bottle is topped up
	fresh(); fxPerBottle = 2;
	r = smmALLoad(300, false);
	check(r.problem == "" && r.turnsAdded == 300, "a weaker fuel is topped up");
}

void refused(string what, string why, int maxBottles) {
	SmmALResult r = smmALLoad(3000, false);
	check(r.problem.contains_text(why) && r.refused, what + " stops the load: " + r.problem);
	check(r.bottles <= maxBottles && fxProps[kSmmALRefusedProp].contains_text(why), what + " is recorded, at a cost of " + r.bottles + " bottles");
	check(smmALDue().contains_text("refused"), what + " leaves no load due");
}

void testRefusals() {
	fresh(); fxBurnRefused = true; refused("a refused fuel request", "used 0", 0);
	check(calls("drive") == 0 && calls("burn") == 1, "and is not tried again");
	fresh(); fxPerBottle = 0; refused("a fuel that gives nothing", "gave 0 fuel", 13);
	fresh(); fxBurnCost = 100; refused("fuelling that costs Meat", "changed Meat", 13);
	fresh(); fxDrivesWork = 0; refused("a refused drive", "added 0 turns", 13);
	fresh(); fxBonusRise = 0; refused("an effect with no bonus", "not 50", 13);
	fresh(); fxDrivesWork = 1; refused("a refused batch", "10 drives added 0", 200);
	check(fxTurns == 30 && smmALHook("result").contains_text("+30 turns"), "and what it added still counts");

	// conditions, not refusals: tomorrow may try again
	fresh(); fxInstalled = false;
	SmmALResult r = smmALLoad(30, false);
	check(r.problem.contains_text("not installed") && !r.refused, "no Asdon, no load");
	fresh(); fxBusy = true; r = smmALLoad(30, false);
	check(r.problem.contains_text("fight or a choice") && !r.refused, "none inside a fight");
	fresh(); fxSeconds = 299; r = smmALLoad(30, false);
	check(r.problem.contains_text("rollover") && !r.refused, "none close to rollover");
	fresh(); fxOther = 10; r = smmALLoad(30, false);
	check(r.problem.contains_text("another driving style") && !r.refused, "another driving style is not ended");
	check(count(fxCalls) == 0 && !(fxProps contains kSmmALRefusedProp), "and nothing is burned");
}

void testSources() {
	string source = file_to_buffer("scripts/smmAsdonLoad.ash").to_string();
	foreach word in $strings[fuelAsdonMartin(, fueled_asdonmartin(, retrieve_item(, take_closet(, take_storage(, mall_price(, fullAcquire(]
		check(!source.contains_text(word), "the loader never calls " + word);
	check(!create_matcher("\\bbuy\\(", source).find(), "the loader never buys");
	int aborts = 0;
	matcher m = create_matcher("abort\\(", source);
	while (m.find()) aborts += 1;
	check(aborts == 1, "its only abort is the stand-in's programming error");
	check(smmDSetting("asdonLoadTurns") == "3000" && smmDSetting("asdonForecast") == "auto" && smmDSetting("workshedVisit") == "off", "defaults: 3,000 turns, and visits stay off");
}

void main() {
	smmDTestMode = true;
	smmALTestIo = "fxIo";
	testStock();
	testDue();
	testLoad();
	testRefusals();
	testSources();
	if (failures == 0) print("PASS smmAsdonLoadTest: " + checks + " checks");
	else print("FAILED smmAsdonLoadTest: " + failures + " of " + checks);
}
