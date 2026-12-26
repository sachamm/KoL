// The Asdon Martin's evening load (workshed plan 3.1, 4.1 and 9, follow-up 4,
// issue #612), behind the hook the visit scheduler (#611) left in
// smmWorksheds.ash.
//
// A visit installs the Asdon for one night, burns base booze already held as
// fuel, and buys several days of Driving Observantly (+50% Meat, +50% items),
// which outlasts the swap back to the train set. 37 fuel is one drive of 30
// turns, and a bottle of base booze gives 3 fuel.
//
// The loader never buys fuel, never takes copies from the closet or Hagnk's
// and never aborts: any refusal stops it with a reason, and the visit goes on
// to its return. It burns only a kind Sacha has released with
// smm.IR.museumSpend.<item id> = true: the train's bottles first, then rum.
// It begins with one drive, and reads the gauge and the effect after every
// request.
//
// Everything that touches the game goes through smmALIo(), which the tests
// replace (smmALTestIo).

import <smmDailyCore.ash>
import <smmWorksheds.ash>
import <smmDailyMetrics.ash>
import <smmDailyCrimboLabyrinth.ash>

boolean smmALSettings =
	smmDDeclare("asdonLoadTurns", "3000", "turns of Driving Observantly one Asdon visit adds (30 to 6000), or what the fuel held covers (workshed plan 4.1)")
	&& smmDDeclare("asdonForecast", "auto", "are the coming days Barf Mountain days, so that an Asdon load pays? auto (not while Crimbo labyrinth days remain, garbo is off or runs nobarf, or under 20% of the turns since the last load were at Barf), barf (yes) or hold (no load, for example before an ascension)");

int kSmmALDriveFuel = 37;
int kSmmALDriveTurns = 30;
int kSmmALBottleFuel = 3;       // inebriety.txt: 3 adventures for each base booze
int kSmmALDueBelow = 2200;      // a load is due under this many turns (4.1)
int kSmmALMinimumTurns = 1200;  // and only when the stock covers this many
int kSmmALBatchDrives = 10;     // drives between two readings, after the first
int kSmmALStopSeconds = 300;    // no request this close to rollover
int kSmmALBottleValue = 35;     // autosell of each base booze
int kSmmALCashPerTurn = 103;    // 125 Meat on 450 tourist fights in 544 turns (3.1)

string kSmmALGoalProp = "smm.asdon.loadGoal";       // "<game day>|<turns the load runs to>"
string kSmmALRefusedProp = "smm.asdon.loadRefused"; // "<game day>|<why>": no load is due until it is cleared
string kSmmALLastProp = "smm.asdon.lastLoad";       // "<game day>|<turns added>|<bottles burned>|<turns left>"

// The kinds a load may burn, in order: what the train brings, then rum. Vodka
// is not here, because it sells.
item [int] kSmmALKinds = { 0: $item[bottle of gin], 1: $item[boxed wine], 2: $item[bottle of whiskey], 3: $item[bottle of tequila], 4: $item[bottle of rum] };

string smmALTestIo; // tests only: string fn(string op, string arg)

int smmALOtherDriveTurns() {
	int most = 0;
	foreach e in $effects[Driving Obnoxiously, Driving Stealthily, Driving Wastefully, Driving Safely, Driving Recklessly, Driving Quickly, Driving Intimidatingly, Driving Waterproofly]
		most = max(most, have_effect(e));
	return most;
}

string smmALIo(string op, string arg) {
	if (smmALTestIo != "") return call string smmALTestIo(op, arg);
	switch (op) {
		case "installed": return (get_workshed() == $item[Asdon Martin keyfob (on ring)]).to_string();
		case "busy": return (current_round() > 0 || handling_choice()).to_string();
		case "today": return smmGameDate();
		case "seconds": return smmDSecondsToRollover().to_string();
		case "get": return get_property(arg);
		case "set": {
			int at = index_of(arg, "=");
			set_property(substring(arg, 0, at), substring(arg, at + 1));
			return "true";
		}
		case "turns": return have_effect($effect[Driving Observantly]).to_string();
		case "other": return smmALOtherDriveTurns().to_string();
		case "bonus": return meat_drop_modifier().to_string();
		case "spent": return my_meat() + ":" + total_turns_played() + ":" + my_adventures();
		case "held": return item_amount(arg.to_int().to_item()).to_string();
		case "gauge": {
			buffer page = visit_url("campground.php?action=workshed");
			return get_fuel().to_string();
		}
		// KoLmafia's command would fetch missing bottles, by purchase too, so it
		// is sent only for bottles in the inventory.
		case "burn": {
			string [int] part = split_string(arg, ":");
			item it = part[0].to_int().to_item();
			if (part[1].to_int() < 1 || item_amount(it) < part[1].to_int()) return "false";
			boolean sent = cli_execute("asdonmartin fuel " + part[1] + " " + it);
			return sent.to_string();
		}
		case "drive": {
			boolean sent = cli_execute("asdonmartin drive observantly " + arg);
			return sent.to_string();
		}
		case "say": print("smmAsdon: " + arg, "orange"); return "true";
	}
	abort("smmALIo: unknown operation " + op);
	return "";
}
int smmALIoInt(string op, string arg) { return smmALIo(op, arg).to_int(); }

// --- the fuel held --------------------------------------------------------------

// Bottles of one kind a load may burn: none unless the kind is released, and
// never the smm.asdon.keep.<item id> bottles. Rum is the plan's fuel, so blank
// keeps none of it back; for any other kind blank keeps every bottle, because
// those piles are placed or sold and only the train's later bottles are fuel.
int smmALBurnableFrom(boolean isRum, string released, string keepRaw, int held) {
	if (released != "true" || held < 1) return 0;
	string clean = smmWorkshedTrim(keepRaw);
	if (clean == "") return isRum ? held : 0;
	if (!is_integer(clean) || clean.to_int() < 0) return 0; // a typo burns nothing
	return max(0, held - clean.to_int());
}
int smmALBurnable(item it) {
	int id = it.to_int();
	return smmALBurnableFrom(it == $item[bottle of rum], smmALIo("get", "smm.IR.museumSpend." + id), smmALIo("get", "smm.asdon.keep." + id), smmALIoInt("held", id.to_string()));
}
int smmALBottles() {
	int total = 0;
	foreach i, it in kSmmALKinds total += smmALBurnable(it);
	return total;
}
int smmALTurnsFromFuel(int fuel) { return max(0, fuel) / kSmmALDriveFuel * kSmmALDriveTurns; }
int smmALBottlesFor(int fuel) { return fuel < 1 ? 0 : (fuel + kSmmALBottleFuel - 1) / kSmmALBottleFuel; }

int smmALLoadTurnsFrom(string raw) {
	string clean = smmWorkshedTrim(raw);
	return is_integer(clean) ? min(6000, max(kSmmALDriveTurns, clean.to_int())) : 3000;
}

// --- is a load due? -------------------------------------------------------------

record SmmALForecast {
	string setting;      // smm.daily.asdonForecast
	string garboMode;    // the garbo task's mode
	boolean noBarf;      // nobarf in smm.daily.garboArgs
	boolean mining;      // Crimbo labyrinth days remain
	int days;            // days recorded since the last load
	int turns;           // their turns
	int barfTurns;       // and those at Barf Mountain
};

// "" when the coming days are expected to be Barf days, else why not. With
// fuel from stock a load loses money under about 10% and is refused under 20%.
string smmALForecastFrom(SmmALForecast f) {
	string clean = smmWorkshedTrim(f.setting).to_lower_case();
	if (clean == "barf") return "";
	if (clean != "auto" && clean != "") return "smm.daily.asdonForecast is " + clean;
	if (f.garboMode == "off" || f.garboMode == "dry") return "the garbo task is " + f.garboMode + ", so no Barf Mountain days are expected";
	if (f.noBarf) return "smm.daily.garboArgs has nobarf";
	if (f.mining) return "Crimbo labyrinth days remain (on the last evening before ordinary days, set smm.daily.asdonForecast = barf)";
	if (f.days >= 3 && f.turns > 0 && f.barfTurns * 5 < f.turns)
		return "only " + to_int(100.0 * f.barfTurns / f.turns) + "% of the turns since the last load were at Barf Mountain";
	return "";
}

SmmALForecast smmALForecastNow() {
	SmmALForecast f;
	f.setting = smmDSetting("asdonForecast");
	f.garboMode = (smmDTaskIndex contains "garbo") ? smmDConfiguredMode(smmDTasks[smmDTaskIndex["garbo"]]) : "";
	f.noBarf = smmDCSHasNoBarfFrom(smmDSetting("garboArgs"));
	string lab = (smmDTaskIndex contains "crimbo.labyrinth") ? smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.labyrinth"]]) : "off";
	f.mining = smmDSettingBool("crimboFirst") && lab != "off" && lab != "dry" && smmDCLEventDayNow()
		&& !smmDCEventEnded() && !smmDCCPhaseNow().finalOn;
	string last = smmALIo("get", kSmmALLastProp);
	string since = last == "" ? "" : split_string(last, "\\|")[0];
	if (since != "") foreach epoch, row in smmDailyMetricsLoad() {
		if (row.turnsTotal < 1 || split_string(epoch, ":")[0] <= since) continue;
		f.days += 1; f.turns += row.turnsTotal; f.barfTurns += row.barfTurns;
	}
	return f;
}

string smmALDueFrom(string refused, int turnsLeft, int otherDrive, string forecastWhy, int bottles) {
	if (refused != "") return "the last load was refused (" + refused + "); clear " + kSmmALRefusedProp + " once that is understood";
	if (turnsLeft >= kSmmALDueBelow) return turnsLeft + " turns of Driving Observantly are left";
	if (otherDrive > 0) return "another driving style is active for " + otherDrive + " turns, and driving Observantly would end it";
	if (forecastWhy != "") return forecastWhy;
	int covered = smmALTurnsFromFuel(bottles * kSmmALBottleFuel);
	if (covered < kSmmALMinimumTurns)
		return "the released booze (" + bottles + " bottles) covers " + covered + " turns, under " + kSmmALMinimumTurns
			+ " (smm.IR.museumSpend." + $item[bottle of rum].to_int() + " = true releases rum)";
	return "";
}

string smmALDue() {
	return smmALDueFrom(smmALIo("get", kSmmALRefusedProp), smmALIoInt("turns", ""), smmALIoInt("other", ""), smmALForecastFrom(smmALForecastNow()), smmALBottles());
}

// --- the load ---------------------------------------------------------------------

record SmmALResult {
	string problem;   // "" when the load ran to its goal, or to the end of the fuel held
	boolean refused;  // the game did not do what was asked: no new load until Sacha looks
	int turnsAdded;
	int bottles;
	int turnsLeft;
	string note;
};
SmmALResult smmALLast; // the last load, for the visit ledger

// The turns a visit's load runs to. One interrupted earlier today keeps its
// goal, so it is finished and not doubled.
int smmALGoalFrom(string stored, string today, int turnsNow, int add) {
	string [int] part = split_string(stored, "\\|");
	if (count(part) == 2 && part[0] == today && is_integer(part[1])) return part[1].to_int();
	return turnsNow + add;
}

string smmALStopNow() {
	if (smmALIo("installed", "") != "true") return "the Asdon Martin is not installed";
	if (smmALIo("busy", "") == "true") return "a fight or a choice is open";
	if (smmALIoInt("seconds", "") < kSmmALStopSeconds) return "less than 5 minutes to rollover";
	return "";
}

// Burns up to `want` bottles, kind by kind, checking after each kind that the
// bottles went, the gauge rose, and no Meat or turn was spent. "" or why not.
string smmALBurn(int want, SmmALResult r) {
	foreach i, it in kSmmALKinds {
		int n = min(want, smmALBurnable(it));
		if (n < 1) continue;
		string id = it.to_int().to_string();
		int held = smmALIoInt("held", id);
		int before = smmALIoInt("gauge", "");
		string spent = smmALIo("spent", "");
		string sent = smmALIo("burn", id + ":" + n);
		int gone = max(0, held - smmALIoInt("held", id));
		int gain = smmALIoInt("gauge", "") - before;
		r.bottles += gone;
		if (smmALIo("spent", "") != spent) return "fuelling changed Meat or turns";
		if (gone != n) return "fuelling with " + n + " " + it + " used " + gone;
		if (gain < 2 * n) return n + " " + it + " gave " + gain + " fuel, not about " + kSmmALBottleFuel * n;
		if (sent != "true") return "KoLmafia reported an error while fuelling";
		want -= n;
		if (want < 1) break;
	}
	return "";
}

SmmALResult smmALFinish(SmmALResult r, int start, string problem, boolean refused) {
	r.turnsLeft = smmALIoInt("turns", "");
	r.turnsAdded = max(0, r.turnsLeft - start);
	r.problem = problem;
	r.refused = refused;
	string today = smmALIo("today", "");
	if (refused) smmALIo("set", kSmmALRefusedProp + "=" + today + "|" + problem.replace_string("|", "/"));
	if (r.turnsAdded > 0 || r.bottles > 0)
		smmALIo("set", kSmmALLastProp + "=" + today + "|" + r.turnsAdded + "|" + r.bottles + "|" + r.turnsLeft);
	smmALLast = r;
	return r;
}

// byHand adds exactly `add` turns, and neither reads nor writes the visit's goal.
SmmALResult smmALLoad(int add, boolean byHand) {
	SmmALResult r;
	int start = smmALIoInt("turns", "");
	int turns = start;
	string stop = smmALStopNow();
	if (stop != "") return smmALFinish(r, start, stop, false);
	if (smmALIoInt("other", "") > 0) return smmALFinish(r, start, "another driving style is active, and driving Observantly would end it", false);
	int goal = start + add;
	if (!byHand) {
		goal = smmALGoalFrom(smmALIo("get", kSmmALGoalProp), smmALIo("today", ""), start, add);
		smmALIo("set", kSmmALGoalProp + "=" + smmALIo("today", "") + "|" + goal);
	}
	boolean proved = false;
	int guard = 0;
	while (turns < goal) {
		guard += 1;
		if (guard > 500) return smmALFinish(r, start, "the load took too many steps", true);
		stop = smmALStopNow();
		if (stop != "") return smmALFinish(r, start, stop, false);
		int drives = proved ? min(kSmmALBatchDrives, (goal - turns + kSmmALDriveTurns - 1) / kSmmALDriveTurns) : 1;
		int gauge = smmALIoInt("gauge", "");
		// Bottles that cannot complete a drive stay in stock.
		drives = min(drives, (gauge + smmALBottles() * kSmmALBottleFuel) / kSmmALDriveFuel);
		if (drives < 1) {
			if (turns == start) return smmALFinish(r, start, "the released booze does not cover one drive", false);
			r.note = "the released booze ran out";
			break;
		}
		int want = smmALBottlesFor(kSmmALDriveFuel * drives - gauge);
		if (want > 0) {
			stop = smmALBurn(want, r);
			if (stop != "") return smmALFinish(r, start, stop, true);
			gauge = smmALIoInt("gauge", "");
		}
		drives = min(drives, gauge / kSmmALDriveFuel);
		if (drives < 1) continue; // a little under 3 fuel a bottle: top it up
		float bonus = smmALIo("bonus", "").to_float();
		string spent = smmALIo("spent", "");
		string sent = smmALIo("drive", drives.to_string());
		int now = smmALIoInt("turns", "");
		if (smmALIo("spent", "") != spent) return smmALFinish(r, start, "driving changed Meat or turns", true);
		if (now < turns + drives * kSmmALDriveTurns)
			return smmALFinish(r, start, drives + " drives added " + (now - turns) + " turns, not " + drives * kSmmALDriveTurns, true);
		if (sent != "true") return smmALFinish(r, start, "KoLmafia reported an error while driving", true);
		// Section 9: is the effect active? This reads KoLmafia's own data, so it
		// shows presence, not payment (tools/asdon-payment-check.cjs).
		if (turns == 0) {
			float rise = smmALIo("bonus", "").to_float() - bonus;
			if (rise < 49 || rise > 51) return smmALFinish(r, start, "the Meat bonus rose by " + rise + ", not 50, with the first drive", true);
			r.note = "Meat bonus +50 seen";
		}
		turns = now;
		proved = true;
	}
	return smmALFinish(r, start, "", false);
}

int smmALValueFrom(int turnsAdded, int bottles) { return kSmmALCashPerTurn * turnsAdded - kSmmALBottleValue * bottles; }
string smmALText(SmmALResult r) {
	return "+" + r.turnsAdded + " turns of Driving Observantly from " + r.bottles + " bottles (" + r.turnsLeft + " turns left)"
		+ (r.note == "" ? "" : "; " + r.note);
}

// The scheduler's hook. "result" gives the ledger "<estimated value>|<text>"
// for the last load, a stopped one included; "" when it did nothing.
string smmALHook(string op) {
	if (op == "due") return smmALDue();
	if (op == "load") return smmALLoad(smmALLoadTurnsFrom(smmDSetting("asdonLoadTurns")), false).problem;
	if (op == "result") {
		if (smmALLast.turnsAdded < 1 && smmALLast.bottles < 1) return "";
		return smmALValueFrom(smmALLast.turnsAdded, smmALLast.bottles) + "|" + smmALText(smmALLast);
	}
	return "unknown Asdon step " + op;
}
boolean smmALSetHook() { smmWorkshedAsdonHook = "smmALHook"; return true; }
boolean smmALHooked = smmALSetHook();
