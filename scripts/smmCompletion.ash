// smmDaily: the completionism phase. See docs/iotm-completion-audit.md and the
// completionism goal in docs/aftercore-goals.md.
//
// completion.read    reads the state the goal is measured by and prints the
//                    checklist. Spends nothing.
// completion.locket  spends a capped number of paid turns in the zone with the
//                    most monsters the combat lover's locket still lacks, with
//                    the locket on and an untrained IoTM familiar out.
//
// Progress that resets on ascension (latte ingredients, autumn-aton upgrades
// and the like) is not completion work and is not read here.

import <smmDailyCore.ash>

boolean smmCSettings =
	smmDDeclare("completionTurns", "20", "most paid turns a day the completionism phase spends filling the combat lover's locket; 0 turns the sweep off")
	&& smmDDeclare("completionNoncombatZones", "false", "true lets the locket sweep use zones that also hold noncombat adventures. An unanswered choice stops the day, so the default keeps to all-combat zones")
	&& smmDDeclare("completionSkipZones", "Spacegate|FantasyRealm|PirateRealm|Gingerbread City|Shadow Rift|The Drip|Neverending Party|CyberRealm|Speakeasy|Clan Basement|Dreadsylvania|Hobopolis|The Slime Tube|Orchard|Events|Crimbo|Twitch|Removed", "zone groups the locket sweep never enters, separated by |: daily-limited zones that belong to other tasks, clan dungeons, the filthworm orchard (its chambers use up glands) and event zones")
	&& smmDDeclare("completionTrainFamiliars", "true", "true takes the least trained IoTM familiar under 20 lb along on the locket sweep");

// ---------------------------------------------------------------------------
// Pure parts, tested offline in tests/ash/smmCompletionTest.ash

// Copyable monsters that are not bosses and that the locket does not hold.
boolean [monster] smmCMissing(boolean [monster] have) {
	boolean [monster] missing;
	foreach foe in $monsters[] {
		if (foe == $monster[none] || !foe.copyable || foe.boss) continue;
		if (!(have contains foe)) missing[foe] = true;
	}
	return missing;
}

// Expected new locket monsters from one adventure in a zone with these
// encounter rates (percent, as appearance_rates() gives them).
float smmCZoneScore(float [monster] rates, boolean [monster] missing) {
	float score = 0.0;
	foreach foe, rate in rates
		if (foe != $monster[none] && rate > 0.0 && (missing contains foe)) score += rate / 100.0;
	return score;
}

boolean smmCListed(string list, string name) {
	if (name == "") return false;
	foreach i, entry in split_string(list, "\\|")
		if (entry != "" && entry.to_lower_case() == name.to_lower_case()) return true;
	return false;
}

// Zone groups KoLmafia opens by using up an item when their effect is not
// running (a transporter transponder for Spaaace, a devilish folio for the
// Suburbs of Dis, and so on). The sweep only enters them while the effect is
// already active, so it never spends an access item. "" for any other group.
string smmCAccessEffect(string zone) {
	switch (zone) {
		case "Astral": return "Half-Astral";
		case "Shape of Mole": return "Shape of...Mole!";
		case "Rabbit Hole": return "Down the Rabbit Hole";
		case "Suburbs": return "Dis Abled";
		case "Wormwood": return "Absinthe-Minded";
		case "Spaaace": return "Transpondent";
		case "Deep Machine Tunnels": return "Inside The Snowglobe";
	}
	return "";
}

// Why the sweep stays out of a zone, "" when it may go in.
string smmCSkipReason(string name, string zone, string parent, string environment, float combatPercent,
		boolean fishy, boolean noncombatsAllowed, string skipList, string badList) {
	if (smmCListed(badList, name)) return "it would not start there earlier today";
	if (smmCListed(skipList, zone) || smmCListed(skipList, parent) || smmCListed(skipList, name)) return "it is on smm.daily.completionSkipZones";
	if (environment == "underwater" && !fishy) return "underwater without Fishy";
	if (!noncombatsAllowed && combatPercent < 100.0) return "it holds noncombat adventures";
	return "";
}

// Paid turns the sweep may still spend: its own daily cap, and the adventures
// kept back for garbo and the end of the day.
int smmCTurnsLeft(int cap, int used, int adventures, int keep) {
	return max(0, min(cap - used, adventures - keep));
}

// ---------------------------------------------------------------------------
// Game state

string kSmmCTurnsKey = "_smm.completion.turnsUsed";
string kSmmCBadZonesKey = "_smm.completion.badZones";
string kSmmCNewKey = "_smm.completion.newMonsters";

// IoTM familiars, by name so that one this KoLmafia does not know yet is skipped.
string kSmmCFamiliars = "Trick-or-Treating Tot|Space Jellyfish|Optimistic Candle|Robortender|XO Skeleton|Garbage Fire|God Lobster|Cat Burglar|Elf Operative|Pocket Professor|Red-Nosed Snapper|Left-Hand Man|Melodramedary|Ghost of Crimbo Carols|Ghost of Crimbo Cheer|Ghost of Crimbo Commerce|Shorter-Order Cook|Vampire Vintner|Grey Goose|Cookbookbat|Hobo in Sheep's Clothing|Patriotic Eagle|Jill-of-All-Trades|Chest Mimic|Mini Kiwi|Peace Turkey|Cooler Yeti|Skeleton of Crimbo Past|Sword of S Words|Meat Shield Maiden";
string kSmmCTotCostumes = "li'l unicorn costume|li'l pirate costume|li'l ninja costume|li'l candy corn costume|li'l robot costume|li'l liberty costume|li'l eyeball costume|li'l knight costume|li'l clown costume|li'l ghost costume";
string kSmmCPackages = "stocking full of bones|seal-clubbing club loot box|meat shield toddler";

boolean smmCHasLocket() { return available_amount($item[combat lover's locket]) > 0; }

// KoLmafia only knows the locket's collection after the reminisce page has
// been seen, so look at it (no charge is used) and step back out. An empty
// answer means it could not be read, never that the locket is empty.
boolean [monster] smmCLocket() {
	visit_url("inventory.php?reminisce=1");
	if (handling_choice() && last_choice() == 1463) run_choice(2);
	return get_locket_monsters();
}

// Owned IoTM familiars under 20 lb, with their experience.
int [familiar] smmCUntrained() {
	int [familiar] low;
	foreach i, name in split_string(kSmmCFamiliars, "\\|") {
		familiar f = to_familiar(name);
		if (f == $familiar[none] || !have_familiar(f)) continue;
		if (f.experience < 400) low[f] = f.experience;
	}
	return low;
}

familiar smmCLeastTrained() {
	familiar pick = $familiar[none];
	foreach f, experience in smmCUntrained()
		if (pick == $familiar[none] || experience < pick.experience) pick = f;
	return pick;
}

string smmCZoneSkip(location place) {
	string access = smmCAccessEffect(place.zone);
	if (access != "" && have_effect(to_effect(access)) <= 0) return "it would use up an access item (" + access + " is not active)";
	return smmCSkipReason(place.to_string(), place.zone, place.parent, place.environment, place.combat_percent,
		have_effect($effect[Fishy]) > 0, smmDSettingBool("completionNoncombatZones"),
		smmDSetting("completionSkipZones"), smmDGet(kSmmCBadZonesKey));
}

// The reachable zone where one adventure is most likely to meet a monster the
// locket lacks; $location[none] when there is none.
location smmCBestZone(boolean [monster] missing) {
	location best = $location[none];
	float bestScore = 0.0;
	foreach place in $locations[] {
		if (place == $location[none] || smmCZoneSkip(place) != "" || !can_adventure(place)) continue;
		float score = smmCZoneScore(appearance_rates(place), missing);
		if (score > bestScore) {
			bestScore = score;
			best = place;
		}
	}
	return best;
}

int smmCKeepAdventures() {
	return max(0, smmDSettingInt("garboLeaveTurns")) + (smmDGarboPending() ? max(0, smmDSettingInt("garboReserveTurns")) : 0);
}

int smmCSweepTurnsLeft() {
	return smmCTurnsLeft(smmDSettingInt("completionTurns"), smmDGet(kSmmCTurnsKey).to_int(), my_adventures(), smmCKeepAdventures());
}

// ---------------------------------------------------------------------------
// completion.read

string smmCLiveFile() { return "smm-completion-live-" + my_id() + ".txt"; }

void smmCRow(string name, string state, string next) {
	print("&nbsp;&nbsp;" + name + ": " + state + (next == "" ? "" : " - " + next), next == "" ? "gray" : "black");
}

// Writes the missing locket monsters, with the zones KoLmafia lists for each,
// to data/smm-completion-live-<player id>.txt.
void smmCWriteLocket(boolean [monster] have, boolean [monster] missing) {
	string [monster] zones;
	foreach place in $locations[] {
		foreach index, foe in get_monsters(place) {
			if (foe == $monster[none] || !(missing contains foe)) continue;
			zones[foe] = (zones contains foe) ? zones[foe] + " | " + place : place.to_string();
		}
	}
	buffer report;
	report.append("captured\t" + today_to_string() + "\tturn " + total_turns_played() + "\n");
	report.append("locket.total\t" + count(have) + "\n");
	report.append("copyable.missing\t" + count(missing) + "\n");
	foreach foe in missing
		report.append("missing\t" + foe.id + "\t" + foe + "\t" + ((zones contains foe) ? zones[foe] : "") + "\n");
	if (!buffer_to_file(report, smmCLiveFile())) print("smmDaily: could not write data/" + smmCLiveFile(), "orange");
}

void smmDCompletionRead() {
	print("Completionism checklist (docs/iotm-completion-audit.md)", "blue");
	foreach i, name in split_string(kSmmCPackages, "\\|") {
		item box = to_item(name);
		if (box != $item[none] && item_amount(box) > 0) smmCRow(name, "still packaged", "use it by hand; the run never opens a package");
	}
	if (smmCHasLocket()) {
		boolean [monster] have = smmCLocket();
		if (count(have) == 0) smmCRow("combat lover's locket", "could not be read", "nothing written; open the locket's reminisce page and run completion.read again");
		else {
			boolean [monster] missing = smmCMissing(have);
			smmCWriteLocket(have, missing);
			location next = smmCBestZone(missing);
			smmCRow("combat lover's locket", count(have) + " held, " + count(missing) + " copyable monsters missing (data/" + smmCLiveFile() + ")",
				next == $location[none] ? "no reachable zone under the current settings" : "completion.locket sweeps " + next + " next");
		}
	}
	if (available_amount($item[Heartstone]) > 0) {
		int words = 0;
		foreach i, word in split_string("Kill|Banish|Stun|Luck|Pals|Buff", "\\|")
			if (get_property("heartstone" + word + "Unlocked") == "true") words += 1;
		smmCRow("Heartstone", words + " of 6 skills unlocked, letters held: '" + get_property("heartstoneLetters") + "'", words < 6 ? "not automated yet" : "");
	}
	if (available_amount($item[Leprecondo]) > 0) {
		int found = get_property("leprecondoDiscovered") == "" ? 0 : count(split_string(get_property("leprecondoDiscovered"), ","));
		smmCRow("Leprecondo", found + " of 27 furniture pieces discovered", found < 27 ? "not automated yet" : "");
	}
	if (get_property("gingerbreadCityAvailable") == "true") {
		boolean extra = get_property("gingerExtraAdventures") == "true";
		int studies = get_property("gingerTrainScheduleStudies").to_int();
		smmCRow("Gingerbread City", "extra adventures " + (extra ? "bought" : "not bought") + ", train schedule studies " + studies + " of 10",
			(!extra || studies < 10) ? "not automated yet" : "");
	}
	int [familiar] low = smmCUntrained();
	buffer names;
	foreach f, experience in low names.append((names.length() > 0 ? ", " : "") + f + " " + experience);
	smmCRow("IoTM familiars under 20 lb", count(low) == 0 ? "none" : count(low) + " (experience of 400): " + names.to_string(),
		count(low) == 0 ? "" : "the least trained one rides on the locket sweep");
	if (have_familiar($familiar[Trick-or-Treating Tot])) {
		buffer lacking;
		foreach i, name in split_string(kSmmCTotCostumes, "\\|") {
			item costume = to_item(name);
			if (costume != $item[none] && available_amount(costume) + storage_amount(costume) + display_amount(costume) < 1)
				lacking.append((lacking.length() > 0 ? ", " : "") + name);
		}
		smmCRow("Trick-or-Treating Tot", lacking.length() == 0 ? "every costume owned" : "missing " + lacking.to_string(), lacking.length() == 0 ? "" : "not automated yet");
	}
}

// ---------------------------------------------------------------------------
// completion.locket

string smmDCompletionLocketReady() {
	if (!smmCHasLocket()) return "no combat lover's locket";
	if (smmDSettingInt("completionTurns") < 1) return "smm.daily.completionTurns is 0";
	if (smmDGet(kSmmCTurnsKey).to_int() >= smmDSettingInt("completionTurns"))
		return "today's " + smmDSettingInt("completionTurns") + " completion turns are spent";
	if (smmCSweepTurnsLeft() < 1)
		return my_adventures() + " adventures left, and " + smmCKeepAdventures() + " are kept for garbo and the end of the day";
	return "";
}

void smmDCompletionLocket() {
	item locket = $item[combat lover's locket];
	item wasWorn = equipped_item($slot[acc3]);
	familiar wasOut = my_familiar();
	int found = 0;
	try {
		if (equipped_amount(locket) < 1 && !equip($slot[acc3], locket)) {
			print("smmDaily: completion.locket could not equip the combat lover's locket.", "orange");
			return;
		}
		if (smmDSettingBool("completionTrainFamiliars")) {
			familiar trainee = smmCLeastTrained();
			if (trainee != $familiar[none]) use_familiar(trainee);
		}
		int refused = 0;
		for attempt from 1 to smmDSettingInt("completionTurns") + 3 {
			if (smmCSweepTurnsLeft() < 1 || refused >= 3) break;
			if (my_hp() < my_maxhp() / 3 || have_effect($effect[Beaten Up]) > 0) {
				print("smmDaily: completion.locket stops: HP is low or Beaten Up.", "orange");
				break;
			}
			boolean [monster] have = smmCLocket();
			if (handling_choice()) break;
			if (count(have) == 0) {
				print("smmDaily: completion.locket could not read the locket, so it spends nothing.", "orange");
				break;
			}
			location place = smmCBestZone(smmCMissing(have));
			if (place == $location[none]) {
				print("smmDaily: completion.locket has no reachable zone with a missing monster. smm.daily.completionNoncombatZones = true widens the search.", "gray");
				break;
			}
			int before = total_turns_played();
			int held = count(have);
			boolean went = adv1(place, -1, "");
			int spent = max(0, total_turns_played() - before);
			smmDSet(kSmmCTurnsKey, (smmDGet(kSmmCTurnsKey).to_int() + spent).to_string());
			if (current_round() > 0 || handling_choice()) break; // the engine stops the run and says why
			found += max(0, count(smmCLocket()) - held);
			if (handling_choice()) break;
			if (!went && spent == 0) {
				refused += 1;
				smmDSet(kSmmCBadZonesKey, smmDGet(kSmmCBadZonesKey) + (smmDGet(kSmmCBadZonesKey) == "" ? "" : "|") + place);
			}
		}
	} finally {
		if (my_familiar() != wasOut) use_familiar(wasOut);
		if (equipped_item($slot[acc3]) != wasWorn) {
			if (wasWorn == $item[none]) equip($slot[acc3], $item[none]);
			else equip($slot[acc3], wasWorn);
		}
	}
	smmDSet(kSmmCNewKey, (smmDGet(kSmmCNewKey).to_int() + found).to_string());
	print("smmDaily: completion.locket added " + found + " monsters to the locket in " + smmDGet(kSmmCTurnsKey) + " of " + smmDSettingInt("completionTurns") + " turns today.", "blue");
}
