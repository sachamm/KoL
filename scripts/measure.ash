// measure: what the measured choosers know, and how to learn the rest (#155).
//   measure            status of every value a chooser needs
//   measure scan [n]   add the last n days' session logs to the ledger (30)
//   measure backtime preview | run [casts]   Club 'Em Back in Time: no turns
//   measure across preview | run [casts]     Club 'Em Across: a turn a cast
// Only the two `run` commands adventure. They take at most the day's five
// casts, spend no Meat, and put the outfit and auto-attack back. See
// docs/measured-values.md.
import <smmIotmRoute.ash>
import <smmMeasure.ash>

void measureLine(string name, SmmMeasureStats stats, int now) {
	if (stats.n == 0) { print(name + ": no uses recorded."); return; }
	print(name + ": " + stats.n + " uses, " + round(stats.mean) + " Meat each (95% range " + round(stats.low) + " to " + round(stats.high)
		+ "), newest " + ((now - stats.newest) / 86400) + " days old. " + (stats.enough ? "Enough." : "Not enough yet."), stats.enough ? "green" : "black");
	if (stats.buffs != "") print("&nbsp;&nbsp;also gave, not valued: " + stats.buffs, "gray");
	if (stats.unpriced != "") print("&nbsp;&nbsp;counted as 0, no price known: " + stats.unpriced, "gray");
}

void measureStatus() {
	int now = now_to_int() / 1000;
	SmmMeasureUse [string] rows = smmMeasureLoad();
	print("Measured uses in data/" + smmMeasureFile() + ": " + count(rows) + ". Rows count for 30 days.", "blue");
	if (smmMeasureDamaged() != "") print("measure: " + smmMeasureDamaged() + " cannot be read. Move it away, then `measure scan` rebuilds what the logs hold.", "orange");
	string [string] names = {"mobius": "M&ouml;bius", "mayam": "Mayam"};
	foreach kind, name in names {
		boolean [string] options;
		foreach key, use in rows if (use.kind == kind) options[use.option] = true;
		if (count(options) == 0) print(name + ": no uses recorded. `measure scan` reads them from past session logs.");
		foreach option in options measureLine(name + ", " + option, smmMeasureStatsFor(rows, kind, option, "", now, 30, 0), now);
	}
	foreach kind in $strings[club.backtime, club.across] {
		boolean [string] gears = smmClubGears(rows, kind);
		if (count(gears) == 0) print(smmClubSkill(kind) + ": never recorded. Next: measure " + kind.substring(5) + " preview");
		foreach gear in gears measureLine(smmClubSkill(kind) + ", with " + gear.split_string(",")[0].to_int().to_familiar() + " and that day's gear", smmMeasureStatsFor(smmClubRows(rows, kind, gear), kind, "", smmClubZone(kind), now, smmIRClubMaxAge(), smmIRTurnValue()), now);
	}
	print("Settled without a measurement (reasons in docs/measured-values.md): workshed, Fiesta Exit, Monodent wave, Monodent lightning, Club 'Em Into Next Week.", "gray");
}

void measureScan(int days) {
	if (my_id().to_int() < 1) abort("Log in first: the logs and the ledger belong to a player.");
	int now = now_to_int() / 1000;
	SmmMeasureUse [string] uses = smmMeasureScan(my_name(), smmGameDate(), days, now);
	int added = smmMeasureAdd(uses, now);
	if (added < 0) abort("The ledger was not changed.");
	print("measure: found " + count(uses) + " uses in " + days + " days of logs, " + added + " of them new.", "blue");
}

// Why a supervised session cannot start; "" when it can.
string measureClubProblem(string kind, location zone) {
	if (get_property("smm.IR.activeEpoch") != "" || get_property("smm.IR.pendingGear") != "" || get_property("smm.IR.savedSettings") != "")
		return "an IoTM route run is active or was interrupted; finish its encounter, then use iotmroute reset";
	return smmClubProblem(kind, zone);
}

void measureClub(string kind, boolean run, int wanted) {
	location zone = smmClubZone(kind);
	skill sk = smmClubSkill(kind);
	int casts = smmClubAllowed(kind, wanted);
	int cap = kind == "club.across" ? casts : 0;
	string problem = measureClubProblem(kind, zone);
	print(sk + ": " + casts + " casts at " + zone + " with your present familiar and outfit, and the club in place of " + equipped_item($slot[weapon]) + ".", "blue");
	print("Cost: " + (cap == 0 ? "no turns" : "up to " + cap + " turns, whose fights keep their normal loot") + ", no Meat, " + casts * mp_cost(sk) + " MP. It stops at the first thing it does not recognise.");
	if (kind == "club.across") {
		print("Target: the offered monster whose items should sell for the most. Estimates from the listed drop rates at +" + round(item_drop_modifier()) + "% item drop:");
		foreach foe in get_location_monsters(zone) if (!foe.boss) print("&nbsp;&nbsp;" + foe + ": " + round(smmClubRoll(foe, item_drop_modifier())) + " Meat a roll");
	}
	if (!run) {
		if (problem == "") print("Ready. This was only a preview.", "green");
		else print("Not ready: " + problem + ".", "orange");
		return;
	}
	if (problem != "") abort("Not started: " + problem + ".");
	int turns = my_turncount(); int meat = my_meat();
	string stopped = "interrupted"; string gear;
	smmIRStoreGear(smmIRSaveGear());
	set_property("smm.IR.savedSettings", "routeAutoAttack=" + get_auto_attack());
	try {
		smmIRSetAutoAttack(0);
		stopped = smmClubCasts(kind, casts, zone, $monster[none], "", smmIRClubMaxAge(), "measure run");
		if (equipped_item($slot[weapon]) == $item[legendary seal-clubbing club]) gear = smmClubGearNow();
	} finally {
		smmIRAccountTurns(my_turncount() - turns);
		print("Used " + (my_turncount() - turns) + " turns; Meat changed by " + (my_meat() - meat) + "." + (stopped == "" ? "" : " Stopped: " + stopped + "."), stopped == "" ? "green" : "orange");
		// The same recovery as the route: an open encounter keeps the saved outfit for iotmroute reset.
		if (smmClubOpen())
			print("An encounter is still open. Finish it in the browser, then use iotmroute reset to put your outfit and auto-attack back.", "red");
		else {
			smmIRRestoreSettings();
			if (!smmIRRestorePendingGear()) print("Could not put your outfit back; use iotmroute reset.", "red");
		}
	}
	SmmMeasureStats stats = smmMeasureStatsFor(smmClubRows(smmMeasureLoad(), kind, gear), kind, "", zone, now_to_int() / 1000, smmIRClubMaxAge(), smmIRTurnValue());
	measureLine(sk + ", in this gear", stats, now_to_int() / 1000);
	if (!stats.enough) print("Run it again tomorrow, in the same gear, for more casts.");
	else if (stats.low > 0) print("That is a gain, so the IoTM route casts it from now on.", "green");
	else print("That is not a gain, so the IoTM route leaves it alone.");
}

void main(string command) {
	string [int] words = command.to_lower_case().split_string("\\s+");
	try {
		switch (words[0]) {
		case "":
		case "status": measureStatus(); break;
		case "scan": {
			int days = count(words) > 1 ? words[1].to_int() : 30;
			if (days < 1 || days > kSmmMeasureKeepDays) abort("Use measure scan <1-" + kSmmMeasureKeepDays + ">.");
			measureScan(days);
			measureStatus();
			break;
		}
		case "backtime":
		case "across": {
			int casts = count(words) > 2 ? words[2].to_int() : kSmmClubDaily;
			if (count(words) < 2 || count(words) > 3 || !($strings[preview, run] contains words[1]) || casts < 1 || casts > kSmmClubDaily)
				abort("Use measure " + words[0] + " preview | run [1-" + kSmmClubDaily + "].");
			measureClub("club." + words[0], words[1] == "run", casts);
			break;
		}
		default: abort("Use measure status | scan [days] | backtime preview | backtime run [casts] | across preview | across run [casts].");
		}
	} finally { smmPricegunFlush(); }
}
