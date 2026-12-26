// Workshed visits by hand (workshed plan 2, 3.2, 6.2 and 9; issue #613).
//
//   workshed                    the untested rules, the next cabinet probe and
//                               the comparison of the two visitors
//   workshed offers             reads the installed cabinet's five offers, with
//                               the stat buffs, the fights and the damage that
//                               decide them, and records them; takes nothing
//   workshed damage <type>      notes the damage your last fight dealt you
//                               (physical, hot, cold, stench, spooky, sleaze);
//                               the next fight voids the note
//   workshed cost <Meat> <why>  charges the latest visit with a cost of its own
//                               (buffs, a paid fight); a negative number corrects
//   workshed surplus            prints the visit goods that would be listed
//   workshed surplus list       lists them in our shop
//
// It installs nothing, crafts nothing, buys nothing and spends no turn.
import <smmWorksheds.ash>

void smmWorkshedStatus() {
	SmmWorkshedReading [int] rows = smmWorkshedReadings();
	print("Untested rules (workshed plan, section 2):", "blue");
	foreach i, r in smmWorkshedRulesFrom(rows) print("- " + r.name + ": " + r.verdict + " (" + r.why + ")");
	print("Next cabinet probe: " + smmCabinetNextProbe(rows), "blue");
	print("Cabinet or TakerSpace: " + smmWorkshedCompare(), "blue");
}

void smmWorkshedOffers() {
	if (get_workshed() != $item[cold medicine cabinet]) { print("The cold medicine cabinet is not installed.", "red"); return; }
	if (current_round() > 0 || !smmWorkshedLeaveChoice()) { print("A fight or a choice is open.", "red"); return; }
	string state = smmWorkshedCabinetLook();
	boolean left = smmWorkshedLeaveChoice();
	string offers = smmWorkshedField(state, "offers");
	if (offers == "") print("No offers were shown (KoLmafia counts a consult as " + (smmWorkshedField(state, "ready") == "true" ? "due" : "not due yet") + ").", "orange");
	else foreach i, id in split_string(offers, ",")
		print("- " + id.to_int().to_item() + (id.to_int() < 10819 ? " (gone at rollover)" : ": " + split_string(smmWorkshedWorthNow(id.to_int().to_item()), "\\|")[0] + " Meat a copy"));
	print("Stat buffs: " + smmWorkshedField(state, "mus") + " muscle, " + smmWorkshedField(state, "mys") + " mysticality, " + smmWorkshedField(state, "mox") + " moxie; "
		+ smmCabinetWineAdvice(smmWorkshedField(state, "mus").to_int(), smmWorkshedField(state, "mys").to_int(), smmWorkshedField(state, "mox").to_int()));
	print("Last fights KoLmafia saw: " + smmWorkshedField(state, "env") + "; damage noted: " + (smmWorkshedField(state, "damage") == "" ? "none" : smmWorkshedField(state, "damage")));
	SmmWorkshedReading r;
	r.day = smmGameDate(); r.visitor = $item[cold medicine cabinet].to_int(); r.half = "hand";
	r.turns = total_turns_played(); r.drunk = my_inebriety() > inebriety_limit(); r.state = state;
	print(smmWorkshedReadingAdd(r) ? "Recorded; nothing was taken." : "The readings file could not be written.", "blue");
	if (!left) print("The cabinet's choice is still open.", "orange");
}

void smmWorkshedNoteCost(string arg) {
	matcher m = create_matcher("^(-?[0-9]+)\\s+([^;=|\\t\\r\\n]+)$", arg);
	if (!m.find()) { print("Use: workshed cost <Meat> <why>", "red"); return; }
	SmmWorkshedVisit last; int at = -1;
	foreach i, v in smmWorkshedLedger() if (i > at && v.status != "lost") { at = i; last = v; }
	if (at < 0) { print("The visit ledger has no visit to charge.", "red"); return; }
	SmmWorkshedReading r;
	r.day = last.day; r.visitor = last.visitor; r.half = "cost"; r.turns = total_turns_played();
	r.state = "meat=" + m.group(1) + ";why=" + m.group(2);
	if (smmWorkshedReadingAdd(r)) print("Charged " + m.group(1) + " Meat to the " + last.visitor.to_item() + " visit of " + last.day + ".", "blue");
	else print("The readings file could not be written.", "red");
}

void main(string command) {
	string clean = smmWorkshedTrim(command);
	int space = index_of(clean, " ");
	string verb = (space < 0 ? clean : substring(clean, 0, space)).to_lower_case();
	string arg = space < 0 ? "" : smmWorkshedTrim(substring(clean, space + 1));
	switch (verb) {
		case "": case "status": smmWorkshedStatus(); return;
		case "offers": smmWorkshedOffers(); return;
		case "damage": {
			string type = arg.to_lower_case();
			string fight = get_property("_lastCombatStarted");
			if (!(kSmmCabinetDamageTypes contains type) || fight == "" || current_round() > 0) { print("Use after a fight: workshed damage physical, hot, cold, stench, spooky or sleaze", "red"); return; }
			set_property(kSmmCabinetDamageProp, type + "|" + fight);
			print("Noted " + type + " damage for the fight of " + fight + ". Another fight voids it.", "blue");
			return;
		}
		case "cost": smmWorkshedNoteCost(arg); return;
		case "surplus": {
			if (arg != "" && arg != "list") { print("Use: workshed surplus, or workshed surplus list", "red"); return; }
			int listed = smmWorkshedListSurplus(arg == "list");
			return;
		}
	}
	print("Unknown command '" + verb + "'. See the top of scripts/workshed.ash.", "red");
}
