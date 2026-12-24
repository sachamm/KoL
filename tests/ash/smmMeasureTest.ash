// Offline tests for scripts/smmMeasure.ash and its Mobius reader (#155).
// The log lines are copied from the December 13 session log.
import <smmMeasure.ash>
import <smmMobius.ash>

int checks; int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL smmMeasureTest: " + why, "red"); } }

void writeText(string name, string text) { buffer b; b.append(text); buffer_to_file(b, name); }
boolean near(float a, float b) { return a - b < 0.01 && b - a < 0.01; }

string kNap = "Go back and take a 20-year-long nap";
string kAlarm = "Go back and set an alarm";

SmmMeasureUse use(string kind, string option, int at, int meat) {
	SmmMeasureUse row;
	row.kind = kind; row.option = option; row.day = "20261213"; row.at = at; row.meat = meat; row.source = "fixture";
	return row;
}

void main() {
	int now = 1800000000;
	smmMeasureTestMode = true;
	smmMeasureTestPrices[$item[clock]] = 4000;
	smmMeasureTestPrices[$item[yam]] = 2000;
	smmMeasureFileOverride = "zz-smm-measure-test";
	writeText(smmMeasureFile(), ""); writeText(smmMeasureBackupFile(), "");

	string log = "[412] Barf Mountain\nEncounter: Time is a Mobius Strip\nPreference _mobiusStripEncounters changed from 0 to 1\n"
		+ "Took choice 1562/23: " + kNap + "\nchoice.php?whichchoice=1562&option=23&pwd\nYou acquire an effect: Older than You Look (30)\n"
		+ "Preference lastAdventureTrail changed from The Skeleton Store to Barf Mountain\n> \n> Executing Barf Mountain/Farm\nYou acquire an item: yam\n\n"
		+ "[405] Barf Mountain\nTook choice 1562/3: " + kAlarm + "\nchoice.php?whichchoice=1562&option=3&pwd\nYou acquire an item: clock\nYou gain 1,250 Meat\n> \nYou gain 9 Meat\n\n"
		+ "Preference _mayamSymbolsUsed changed from vessel,fur,chair,yam2,lightning,meat,yam3,eyepatch,cheese,yam4,clock,explosion to \n\n"
		+ "Took choice 1527/2: unknown\nTook choice 1527/1: Consider the Calendar\nchoice.php?whichchoice=1527&option=1&pwd\nYou gain 233 Mysteriousness\n"
		+ "You acquire an item: yam\nYou acquire an item: tiny yam cannon\nPreference _mayamSymbolsUsed changed from  to fur,lightning,eyepatch,yam4\n\n"
		+ "Took choice 1527/1: Consider the Calendar\nYou acquire an effect: Vessel of Magic (100)\nYou acquire an item: yam\nYou acquire an item: goat cheese\nYou acquire an item: stuffed yam stinkbomb\n"
		+ "Preference _mayamSymbolsUsed changed from fur,lightning,eyepatch,yam4 to vessel,fur,yam2,lightning,eyepatch,cheese,yam4,explosion\n";
	SmmMeasureUse [string] uses = smmMeasureParse(log, "20261213", now - 86400);
	check(count(uses) == 4, "two Mobius choices and two Mayam combinations are read, and the day's symbol reset is not: " + count(uses));
	SmmMeasureUse nap = uses["mobius.20261213.1"];
	check(nap.option == kNap && nap.effects == $effect[Older than You Look].to_int() + "=30" && nap.items == "" && nap.meat == 0,
		"a nap records its effect, and nothing after the next command: " + nap.items);
	SmmMeasureUse alarm = uses["mobius.20261213.2"];
	check(alarm.option == kAlarm && alarm.items == $item[clock].to_int() + "=1" && alarm.meat == 1250, "an alarm records its clock and only its own Meat: " + alarm.meat);
	check(uses["mayam.20261213.1"].option == "fur,lightning,eyepatch,yam4", "a combination is named by the symbols it added");
	check(uses["mayam.20261213.2"].option == "vessel,yam2,cheese,explosion" && uses["mayam.20261213.2"].items.contains_text($item[goat cheese].to_int() + "=1")
		&& uses["mayam.20261213.2"].effects == $effect[Vessel of Magic].to_int() + "=100", "a later combination leaves out the symbols already used");
	check(count(smmMeasureParse("", "20261213", now)) == 0 && count(smmMeasureParse("Took choice 1562/9: unknown\n> Took choice 1562/3: quoted\n", "20261213", now)) == 0,
		"an empty log, an unnamed choice and a quoted line give no rows");
	SmmMeasureUse several;
	smmMeasureRewards("You acquire Milk Studs (2)\r\nYou acquire seal teeth (3)\r\nYou lose 40 Meat\r\n", several);
	check(several.items.contains_text($item[Milk Studs].to_int() + "=2") && several.items.contains_text($item[seal tooth].to_int() + "=3") && several.meat == -40,
		"several copies, plurals and lost Meat are read: " + several.items);

	// tests/fixtures/sessions holds logs for December 13 and 15 only.
	SmmMeasureUse [string] scanned = smmMeasureScan("SmmMeasure", "20261215", 3, now);
	check(count(scanned) == 3 && scanned contains "mobius.20261215.1" && scanned contains "mobius.20261213.1" && scanned contains "mobius.20261213.2",
		"a scan reads each day's own log once, under its own date: " + count(scanned));
	check(count(smmMeasureScan("SmmMeasure", "20261215", 2, now)) == 1 && count(smmMeasureScan("SmmMeasure", "20261214", 1, now)) == 0,
		"a scan stops at its first day and never reads the day after");

	check(smmMeasureAdd(uses, now) == 4 && smmMeasureAdd(uses, now) == 0 && count(smmMeasureLoad()) == 4, "reading the same log twice adds nothing");
	string saved = file_to_buffer(smmMeasureFile()).to_string();
	writeText(smmMeasureFile(), saved.substring(0, saved.length() - 5));
	check(count(smmMeasureLoad()) == 4, "a cut-off ledger falls back to its backup");
	SmmMeasureUse [string] more;
	more["old"] = use("mobius", kNap, now - 200 * 86400, 0);
	more["bad"] = use("mobius", kNap, now, 0); more["bad"].items = "clock";
	check(smmMeasureAdd(more, now) == 0, "an outdated or malformed use is refused");
	more["new"] = use("mobius", "tab\there", now - 60, 5);
	check(smmMeasureAdd(more, now) == 1 && smmMeasureLoad()["new"].option == "tab here" && file_to_buffer(smmMeasureFile()).to_string().ends_with("\n"),
		"the next save repairs the cut-off file and keeps tabs out of it");
	writeText(smmMeasureFile(), "junk"); writeText(smmMeasureBackupFile(), "junk");
	check(smmMeasureAdd(uses, now) == -1 && file_to_buffer(smmMeasureFile()).to_string().starts_with("junk"), "two unreadable copies are never written over");

	SmmMeasureUse [string] rows;
	int [int] meats = {900, 1000, 1100, 1000};
	foreach i, meat in meats rows["b" + i] = use("club.backtime", "fluffy bunny", now - 86400 * (i + 1), meat);
	SmmMeasureStats stats = smmMeasureStatsFor(rows, "club.backtime", "", "", now, 30, 4000);
	check(stats.n == 4 && near(stats.mean, 1000) && !stats.enough, "four uses are not enough");
	rows["b4"] = use("club.backtime", "fluffy bunny", now - 86400 * 40, 1000);
	check(smmMeasureStatsFor(rows, "club.backtime", "", "", now, 30, 4000).n == 4, "a use past the age limit does not count");
	rows["b4"].at = now + 5;
	check(smmMeasureStatsFor(rows, "club.backtime", "", "", now, 30, 4000).n == 4, "a use from the future does not count");
	rows["b4"].at = now - 60;
	stats = smmMeasureStatsFor(rows, "club.backtime", "fluffy bunny", "", now, 30, 4000);
	check(stats.n == 5 && near(stats.error, 31.62) && stats.enough && stats.low > 0 && stats.oldest == now - 4 * 86400 && stats.newest == now - 60,
		"five uses clear of zero are enough: error " + stats.error);
	rows["b4"].turns = 1;
	stats = smmMeasureStatsFor(rows, "club.backtime", "", "", now, 30, 4000);
	check(near(stats.mean, 200) && !stats.enough, "a paid turn costs its value, and a range across zero is not enough: " + stats.mean);
	rows["b4"].turns = 0; rows["b4"].items = $item[clock].to_int() + "=2," + $item[seal tooth].to_int() + "=1"; rows["b4"].effects = $effect[Older than You Look].to_int() + "=30";
	stats = smmMeasureStatsFor(rows, "club.backtime", "", "", now, 30, 4000);
	check(near(stats.mean, 2600) && stats.unpriced == "seal tooth" && stats.buffs == "Older than You Look (30)", "items are priced when read; an unknown price and an effect are only named: " + stats.mean + " " + stats.buffs);
	check(smmMeasureStatsFor(rows, "club.across", "", "", now, 30, 4000).n == 0, "another kind has no uses");

	SmmMeasureUse [string] mobius;
	for i from 1 to 5 {
		mobius["n" + i] = use("mobius", kNap, now - i * 86400, 0); mobius["n" + i].effects = $effect[Older than You Look].to_int() + "=30";
		mobius["a" + i] = use("mobius", kAlarm, now - i * 86400, 0); mobius["a" + i].items = $item[clock].to_int() + "=1";
	}
	string [int] offered; offered[1] = "I'm not messing with the timeline!"; offered[3] = kAlarm; offered[23] = kNap; offered[5] = "Defend yourself";
	SmmMobiusValue [string] values;
	smmMobiusMeasured(values, offered, mobius, 4, 90, "ctx", now, 30);
	check(count(values) == 2 && near(values[kNap].net, 2000) && near(values[kAlarm].net, 4000), "the alarm is worth its clock and the nap half of the alarm it opens");
	check(values[kAlarm].product == $item[clock] && values[kAlarm].quantity == 1 && values[kNap].buff == $effect[Older than You Look] && values[kNap].duration == 30
		&& values[kNap].after == -1, "the shared reward is what the handler checks; the Paradoxicity step is not on record");
	check(smmMobiusPick(offered, values, 4, 90, "ctx", now, 30) == kAlarm && smmMobiusPick(offered, values, 5, 90, "ctx", now, 30) == "", "the alarm wins, for this state only");
	remove offered[3];
	check(smmMobiusPick(offered, values, 4, 90, "ctx", now, 30) == kNap, "without the alarm the nap wins");
	values[kNap].net = 7;
	smmMobiusMeasured(values, offered, mobius, 4, 90, "ctx", now, 30);
	check(values[kNap].net == 7, "a row from the values file is kept");
	foreach key, row in mobius if (row.option == kAlarm) row.meat = 100;
	clear(values); smmMobiusMeasured(values, offered, mobius, 4, 90, "ctx", now, 30);
	offered[3] = kAlarm; smmMobiusMeasured(values, offered, mobius, 4, 90, "ctx", now, 30);
	check(values[kAlarm].meat == 100 && values[kNap].meat == 0, "Meat that every alarm paid is what the handler expects");
	mobius["a2"].meat = 0;
	clear(values); smmMobiusMeasured(values, offered, mobius, 4, 90, "ctx", now, 30);
	check(!(values contains kAlarm) && values contains kNap, "an alarm whose Meat varies gives no row to check against");
	remove offered[3];
	foreach key, row in mobius row.meat = 0;
	clear(values); remove mobius["a5"];
	smmMobiusMeasured(values, offered, mobius, 4, 90, "ctx", now, 30);
	check(count(values) == 0, "four uses give no row");
	mobius["a5"] = use("mobius", kAlarm, now - 60, 0);
	smmMobiusMeasured(values, offered, mobius, 4, 90, "ctx", now, 30);
	check(count(values) == 1 && values contains kNap, "an alarm that paid something else once is no longer a known reward, only an average");

	writeText(smmMeasureFile(), ""); writeText(smmMeasureBackupFile(), "");
	if (failures > 0) print("FAILED smmMeasureTest: " + failures + " of " + checks, "red");
	else print("PASS smmMeasureTest: " + checks + " checks", "green");
}
