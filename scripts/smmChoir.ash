// Hell's Bell Choir safety checks (workshed plan 4.1, 4.3 and follow-up 9,
// #647). Small, so the pre-adventure script, the IoTM route, the unrestricted
// script and smmdaily can all share them without the workshed scheduler.
//
// The Choir replaces monsters while any of its three demon bells is 1. Left in
// with a bell on it would cost up to 66 tourists in garbo's Barf turns, so
// everything that adventures stops while the Choir is installed and its bells
// are not confirmed silent. Nothing here does anything unless the opened Choir
// is the installed workshed, and nothing here opens, installs or uses the box
// (12396): that is Sacha's decision (#615).
//
// hellsBellChoirBells holds seven binary digits: four left bells, which pick
// the monster replaced, then three demon bells. 000 there is silent.
//
// The one exception is the armed block morning: Sacha arms it with
// `smmdaily choir arm`, and smm.workshed.choirMorning then holds that game
// day (yyyyMMdd).

import <smmResourcePlanner.ash> // smmGameDate

string kSmmChoirBellsProp = "hellsBellChoirBells";
string kSmmChoirUnconfirmedProp = "smm.workshed.choirBellsUnconfirmed"; // true after a silencing that could not be confirmed
string kSmmChoirMorningProp = "smm.workshed.choirMorning";              // the armed block morning's game day
string kSmmChoirDemonsProp = "_hellsBellChoirDemonsDefeated";
location kSmmChoirBlockZone = $location[Noob Cave];                      // the locket block's zone (3.4)
string kSmmChoirArmedText = "Choir block armed for this morning: run the block, or `smmdaily choir disarm` and start again";

string smmChoirTestState; // tests only: "<installed>|<bells>|<unconfirmed>|<morning>|<today>"

boolean smmChoirBellsValid(string bells) { return create_matcher("\\A[01]{7}\\z", bells).find(); }

// The demon bells are confirmed silent. A set unconfirmed mark, or anything
// but seven binary digits, counts as not silent.
boolean smmChoirSilentFrom(string bells, string unconfirmed) {
	if (unconfirmed != "" && unconfirmed != "false") return false;
	return smmChoirBellsValid(bells) && substring(bells, 4) == "000";
}

// Armed: the block's morning is today. Pending: and no demon was fought yet.
boolean smmChoirArmedFrom(string morning, string today) { return today != "" && morning == today; }
boolean smmChoirPendingFrom(string morning, string today, string demonsDefeated) {
	return smmChoirArmedFrom(morning, today) && demonsDefeated.to_int() == 0;
}

// Why nothing may adventure now; "" when it may.
string smmChoirProblemFrom(boolean installed, string bells, string unconfirmed) {
	if (!installed || smmChoirSilentFrom(bells, unconfirmed)) return "";
	return "Hell's Bell Choir is installed and its demon bells are not confirmed silent (" + (bells == "" ? "not read" : bells)
		+ (smmChoirBellsValid(bells) && unconfirmed != "" && unconfirmed != "false" ? ", unconfirmed" : "")
		+ "): put the train set back, or run `hellsbells none`, leave the choice, check the bells and clear " + kSmmChoirUnconfirmedProp + " if it is set (a smmdaily run does all of that itself)";
}

// The same for one adventure: on the armed morning the block's zone is allowed.
string smmChoirAdventureFrom(boolean installed, string bells, string unconfirmed, string morning, string today, location next) {
	string problem = smmChoirProblemFrom(installed, bells, unconfirmed);
	if (problem == "" || (smmChoirArmedFrom(morning, today) && next == kSmmChoirBlockZone)) return "";
	return problem;
}

string [int] smmChoirState() {
	if (smmChoirTestState != "") return split_string(smmChoirTestState, "\\|");
	boolean installed = get_workshed() == $item[Hell's Bell Choir];
	string [int] out;
	out[0] = installed.to_string();
	out[1] = installed ? get_property(kSmmChoirBellsProp) : "";
	out[2] = installed ? get_property(kSmmChoirUnconfirmedProp) : "";
	out[3] = installed ? get_property(kSmmChoirMorningProp) : "";
	out[4] = installed ? smmGameDate() : "";
	return out;
}
string smmChoirProblem() {
	string [int] s = smmChoirState();
	return smmChoirProblemFrom(s[0] == "true", s[1], s[2]);
}
string smmChoirAdventureProblem(location next) {
	string [int] s = smmChoirState();
	return smmChoirAdventureFrom(s[0] == "true", s[1], s[2], s[3], s[4], next);
}

// The next game day after a yyyyMMdd one; "" for anything else.
string smmChoirNextDay(string day) {
	if (length(day) != 8 || !is_integer(day)) return "";
	int y = substring(day, 0, 4).to_int(); int m = substring(day, 4, 6).to_int(); int d = substring(day, 6, 8).to_int();
	if (m < 1 || m > 12 || d < 1 || y < 1000) return "";
	int [int] days = {1: 31, 2: 28, 3: 31, 4: 30, 5: 31, 6: 30, 7: 31, 8: 31, 9: 30, 10: 31, 11: 30, 12: 31};
	if (y % 4 == 0 && (y % 100 != 0 || y % 400 == 0)) days[2] = 29;
	if (d > days[m]) return "";
	d += 1;
	if (d > days[m]) { d = 1; m += 1; }
	if (m > 12) { m = 1; y += 1; }
	return (y * 10000 + m * 100 + d).to_string();
}
