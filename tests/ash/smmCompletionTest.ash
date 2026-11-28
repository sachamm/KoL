// Offline tests for the pure parts of scripts/smmCompletion.ash.
import <smmDailyTasks.ash>

int checks = 0;
int failures = 0;
void check(boolean ok, string what) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL " + what, "red");
	}
}

void main() {
	smmDTestMode = true;

	// what the locket lacks
	boolean [monster] none;
	boolean [monster] all = smmCMissing(none);
	check(count(all) > 1000, "an empty locket lacks every copyable monster: " + count(all));
	check(!(all contains $monster[none]), "no monster is not a target");
	foreach foe in all {
		check(foe.copyable && !foe.boss, foe + " is copyable and not a boss");
		break;
	}
	boolean [monster] have;
	have[$monster[fluffy bunny]] = true;
	check(all contains $monster[fluffy bunny], "the fluffy bunny is copyable");
	check(!(smmCMissing(have) contains $monster[fluffy bunny]) && count(smmCMissing(have)) == count(all) - 1, "a held monster is no longer missing");
	check(!(all contains $monster[Naughty Sorceress]), "bosses are left out");

	// zone score
	float [monster] rates;
	rates[$monster[fluffy bunny]] = 50.0;
	rates[$monster[Knob Goblin Embezzler]] = 25.0;
	rates[$monster[none]] = 25.0;
	boolean [monster] missing;
	missing[$monster[fluffy bunny]] = true;
	check(smmCZoneScore(rates, missing) == 0.5, "the score is the chance of meeting a missing monster");
	missing[$monster[none]] = true;
	check(smmCZoneScore(rates, missing) == 0.5, "a noncombat never scores");
	rates[$monster[fluffy bunny]] = 0.0;
	check(smmCZoneScore(rates, missing) == 0.0, "a monster that cannot appear does not score");
	boolean [monster] nothing;
	check(smmCZoneScore(rates, nothing) == 0.0, "a zone with nothing missing scores nothing");

	// zones the sweep stays out of
	string skip = smmDSetting("completionSkipZones");
	check(smmCSkipReason("The Haunted Pantry", "Manor0", "Manor", "indoor", 100.0, false, false, skip, "") == "", "an all-combat zone is allowed");
	check(smmCSkipReason("The Haunted Pantry", "Manor0", "Manor", "indoor", 85.0, false, false, skip, "") != "", "a zone with noncombats is refused by default");
	check(smmCSkipReason("The Haunted Pantry", "Manor0", "Manor", "indoor", 85.0, false, true, skip, "") == "", "and allowed when the setting says so");
	check(smmCSkipReason("The Briny Deeps", "The Sea", "The Sea", "underwater", 100.0, false, true, skip, "") != "", "underwater needs Fishy");
	check(smmCSkipReason("The Briny Deeps", "The Sea", "The Sea", "underwater", 100.0, true, true, skip, "") == "", "underwater with Fishy is allowed");
	check(smmCSkipReason("Through the Spacegate", "Spacegate", "Mountain", "outdoor", 100.0, false, true, skip, "") != "", "Spacegate belongs to its own grind");
	check(smmCSkipReason("Hobopolis Town Square", "Hobopolis", "Clan Basement", "indoor", 100.0, false, true, skip, "") != "", "clan dungeons are refused");
	check(smmCSkipReason("The Slime Tube", "Clan Basement", "Clan Basement", "indoor", 100.0, false, true, skip, "") != "", "a zone refused by its group");
	check(smmCSkipReason("Noob Cave", "Mountain", "Mountain", "indoor", 100.0, false, true, skip, "Noob Cave|The Dire Warren") != "", "a zone that refused to start is not tried again");
	check(smmCSkipReason("The Feeding Chamber", "Orchard", "IsleWar", "indoor", 100.0, false, true, skip, "") != "", "the orchard chambers use up glands");
	foreach group in $strings[Astral, Shape of Mole, Rabbit Hole, Suburbs, Wormwood, Spaaace, Deep Machine Tunnels] {
		check(smmCAccessEffect(group) != "", group + " is gated on its access effect");
		check(to_effect(smmCAccessEffect(group)) != $effect[none], group + " names a real effect");
	}
	check(smmCAccessEffect("Manor0") == "", "an ordinary zone group has no access effect");
	check(smmCZoneSkip($location[Domed City of Ronaldus]) != "", "Spaaace is refused without Transpondent");
	check(smmCZoneSkip($location[The Clumsiness Grove]) != "", "the Suburbs are refused without Dis Abled");
	check(smmCListed("a|B|c", "b") && !smmCListed("a|b", "") && !smmCListed("", "a"), "list matching ignores case and empty names");

	// the turn budget
	check(smmCTurnsLeft(20, 0, 200, 40) == 20, "the daily cap limits the sweep");
	check(smmCTurnsLeft(20, 15, 200, 40) == 5, "turns already spent count");
	check(smmCTurnsLeft(20, 0, 45, 40) == 5, "adventures kept for garbo are not spent");
	check(smmCTurnsLeft(20, 0, 30, 40) == 0 && smmCTurnsLeft(20, 25, 200, 40) == 0, "never negative");
	check(smmCTurnsLeft(0, 0, 200, 40) == 0, "a cap of 0 turns the sweep off");

	// the settings and the task list
	check(smmDSettingInt("completionTurns") == 20 && !smmDSettingBool("completionNoncombatZones"), "defaults: 20 turns, all-combat zones only");
	check(smmDPhaseNames[4] == "completion" && kSmmDPhaseGarbo == 5, "completion is its own phase, before garbo");
	check((smmDTaskIndex contains "completion.read") && (smmDTaskIndex contains "completion.locket"), "both tasks are registered");
	SmmDTask read = smmDTasks[smmDTaskIndex["completion.read"]];
	SmmDTask locket = smmDTasks[smmDTaskIndex["completion.locket"]];
	check(!read.spends_turns && locket.spends_turns && !locket.museum, "only the sweep spends turns, outside the Museum cap");
	check(read.phase == 4 && locket.phase == 4 && smmDTaskIndex["completion.locket"] < smmDTaskIndex["forced.nc"] && smmDTaskIndex["completion.locket"] > smmDTaskIndex["route.paid"], "they run after the grinds and before garbo");
	smmDTestProps["smm.daily.completionTurns"] = "0";
	check(smmDSettingInt("completionTurns") == 0, "the cap is a setting");
	check(!smmCItemCounts($item[li'l clown costume]) && !smmCItemCounts($item[li'l robot costume]), "quest items are not completion targets");
	check(smmCItemCounts($item[combat lover's locket]) && !smmCItemCounts($item[none]), "an ordinary item counts, no item does not");
	foreach i, name in split_string(kSmmCPackages, "\\|") check(smmCItemCounts(to_item(name)), name + " is a real, permanent item");
	foreach i, name in split_string(kSmmCPackages, "\\|") check(to_item(name) != $item[none], name + " is an item");

	if (failures == 0) print("PASS smmCompletionTest: " + checks + " checks", "green");
	else print("FAIL smmCompletionTest: " + failures + " of " + checks + " checks failed", "red");
}
