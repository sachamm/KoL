// The Hell's Bell Choir's locket block (workshed plan 3.4 and 4.1, follow-up 8,
// #646): `smmdaily choir block`, run by hand on the morning after a Choir
// install and before any smmdaily run. `smmdaily choir block check` only prints
// what would stop it.
//
// The block fights each demon the combat lover's locket lacks once, in Noob
// Cave, whose only monster the set demon replaces: the vibrating demon first
// (a free fight, which tests whether the locket takes a demon at all), then the
// abdominous, boozehound and overdressed demons for their goods, then the rest.
// It ends by silencing the bells and putting the train set back, whatever
// happened, unless a fight or a foreign choice is left open: then nothing can
// be changed, so the bells are marked unconfirmed (which stops everything that
// adventures) and a red line says what is open.
//
// Nothing here runs from a scheduled or ordinary smmdaily run, and nothing
// opens the box. Everything that touches the game goes through
// smmChoirBlockIo() and smmWorkshedIo(), which the tests replace.

import <smmDailyWorkshed.ash>
import <smmAutomation.ash>
import <smmSpend.ash>

string smmChoirFightsFile = "smm-choir-fights.txt";
string kSmmChoirEnvyProp = "smm.envy.minGain";
string kSmmChoirFoodDropsProp = "_smm.choir.foodDrops";
string kSmmChoirDrinkDropsProp = "_smm.choir.drinkDrops";
string kSmmChoirFoodCappedProp = "_smm.choir.foodCapped";   // "true" at the day's third drop, for the route's model rows
string kSmmChoirDrinkCappedProp = "_smm.choir.drinkCapped";
int kSmmChoirItemDropFloor = 250;  // +234% makes the foods and drinks certain; a margin over it
int kSmmChoirWandererLimit = 5;    // wanderers met before the block stops

boolean [item] kSmmChoirFoods = $items[steak Tartarus, Sheolive bread, Discuit];
boolean [item] kSmmChoirDrinks = $items[Hades Bee's Knees, Manhabbadon, Vesperebus];
boolean [item] kSmmChoirCenobite = $items[Hellish gimp mask, Hellish harness, Hellish chaps, Hellish face-knife];
boolean [item] kSmmChoirAccessories = $items[Hellish pocketwatch, Hellish poppet, Hellish swizzle stick, Hellish bib, Hellish belt, Hellish lip coil];
item kSmmChoirCase = $item[black sunglasses case];

// The fights in order. The first four test the locket; the last three are
// skipped when it refused all of those. The knife-faced demon is last, because
// it is the only one that monster level or a long fight can spoil.
monster [int] kSmmChoirOrder = {
	$monster[vibrating demon], $monster[abdominous demon], $monster[boozehound demon], $monster[overdressed demon],
	$monster[collector demon], $monster[attentive demon], $monster[knife-faced demon]
};
int kSmmChoirTested = 4;

// The option `hellsbells` takes for a demon, and its three bells (r29557).
string [monster] kSmmChoirOption = {
	$monster[knife-faced demon]: "knife", $monster[vibrating demon]: "vibrating", $monster[collector demon]: "collector",
	$monster[boozehound demon]: "boozehound", $monster[abdominous demon]: "abdominous", $monster[overdressed demon]: "overdressed",
	$monster[attentive demon]: "attentive"
};
string [monster] kSmmChoirBits = {
	$monster[knife-faced demon]: "001", $monster[vibrating demon]: "010", $monster[collector demon]: "011",
	$monster[boozehound demon]: "100", $monster[abdominous demon]: "101", $monster[overdressed demon]: "110",
	$monster[attentive demon]: "111"
};
// Left bells 1001, familiar experience: at Barf they pick the least common
// tourist, so a bell forgotten later costs least (3.4).
string kSmmChoirLeft = "1001";

// One row for each fight: the evidence section 9 asks for.
record SmmChoirFight {
	string day;
	string wanted;      // the demon the bells were set to
	string met;         // the monster fought
	int turnsBefore;
	int turnsAfter;
	int demonsBefore;   // _hellsBellChoirDemonsDefeated
	int demonsAfter;
	string actions;     // KoLmafia's list of what was done in the fight; the last entry ended it
	string drops;
	int itemDrop;
	int locketBefore;
	int locketAfter;
	string locketLine;  // added, refused, held (already in the locket) or unknown
	boolean envy;       // Feel Envy was cast
};

string smmChoirBlockTestIo; // tests only: string fn(string op, string arg)

// Gear that would bring another monster or a noncombat, or end the fight early.
// The dresser is told to leave it off, and what is worn is checked again.
boolean [item] kSmmChoirUnwanted = $items[Everfull Dart Holster, Peridot of Peril, June cleaver, M&ouml;bius ring,
	Kramco Sausage-o-Matic&trade;, cursed magnifying glass, &quot;I Voted!&quot; sticker];

string smmChoirBlockDress(string extra) {
	string dress = "equip combat lover's locket, -equip Everfull Dart Holster, -equip Peridot of Peril, -equip June cleaver, -equip M&ouml;bius ring"
		+ ", -equip Kramco Sausage-o-Matic&trade;, -equip cursed magnifying glass, -equip \"I Voted!\" sticker";
	// its quest offer (choice 1340) is a noncombat
	if (get_property("questDoctorBag") == "unstarted") dress += ", -equip Lil' Doctor&trade; bag";
	return extra == "" ? dress : dress + ", " + extra;
}

// "" when Noob Cave can only give its one ordinary fight.
string smmChoirZoneProblem() {
	if (!can_adventure(kSmmChoirBlockZone)) return kSmmChoirBlockZone + " cannot be entered";
	int kinds = 0;
	foreach foe, there in get_location_monsters(kSmmChoirBlockZone) if (there && foe != $monster[none]) kinds += 1;
	if (kinds != 1) return kSmmChoirBlockZone + " has " + kinds + " kinds of monster, not one";
	if (is_banished($monster[crate])) return "the crate is banished";
	return "";
}

string smmChoirBlockIo(string op, string arg) {
	if (smmChoirBlockTestIo != "") return call string smmChoirBlockTestIo(op, arg);
	switch (op) {
		case "zone": return smmChoirZoneProblem();
		case "counters": return get_counters("", -100, arg.to_int());
		case "autoattack": return get_auto_attack().to_string();
		case "overdrunk": return (my_inebriety() > inebriety_limit()).to_string();
		case "adventures": return my_adventures().to_string();
		case "hp": return my_hp().to_string();
		case "maxhp": return my_maxhp().to_string();
		case "beaten": return (have_effect($effect[Beaten Up]) > 0).to_string();
		case "familiar": return my_familiar().to_string();
		case "unwanted": {
			foreach it in kSmmChoirUnwanted if (have_equipped(it)) return it.to_string();
			if (get_property("questDoctorBag") == "unstarted" && have_equipped($item[Lil' Doctor&trade; bag])) return $item[Lil' Doctor&trade; bag].to_string();
			return "";
		}
		case "itemdrop": return to_int(item_drop_modifier()).to_string();
		case "ml": return monster_level_adjustment().to_string();
		case "mcd": return current_mcd().to_string();
		case "setmcd": return change_mcd(arg.to_int()).to_string();
		case "haslocket": return (available_amount($item[combat lover's locket]) > 0).to_string();
		case "wearslocket": return have_equipped($item[combat lover's locket]).to_string();
		case "locket": {
			string out;
			foreach foe, held in get_locket_monsters() if (held) out += foe.id + "|";
			return out;
		}
		case "pause": return smmMuseumPause(arg.to_int().to_item());
		case "amount": return item_amount(arg.to_int().to_item()).to_string();
		case "monster": return last_monster().to_string();
		case "dress": automate_dressup(kSmmChoirBlockZone, "item", "item", smmChoirBlockDress(arg)); return "true";
		case "buff": {
			// MP on hand only; a buff that cannot be cast is left out
			foreach sk in $skills[Fat Leon's Phat Loot Lyric, Singer's Faithful Ocelot, Leash of Linguini, Empathy of the Newt]
				if (have_skill(sk)) { boolean cast = smmTrySkillBuff(sk, arg.to_int()); }
			return "true";
		}
		case "hottub": {
			if (get_property("_hotTubSoaks").to_int() >= 5) return "false";
			boolean soaked = cli_execute("hottub");
			return soaked.to_string();
		}
		case "heal": {
			smmDPrepareMonster(arg.to_monster());
			if (my_hp() < my_maxhp()) { boolean healed = smmSpendRestoreOwnedHP(my_maxhp()); }
			return "true";
		}
		case "bells": { boolean sent = cli_execute("hellsbells familiar " + arg); return sent.to_string(); }
		case "adventure": { boolean went = adv1(kSmmChoirBlockZone, -1, ""); return went.to_string(); }
		case "log": {
			string [int] logs = session_logs(1);
			return logs contains 0 ? logs[0] : "";
		}
	}
	abort("smmChoirBlockIo: unknown operation " + op);
	return "";
}

boolean [monster] smmChoirLocketNow() {
	boolean [monster] out;
	foreach i, id in split_string(smmChoirBlockIo("locket", ""), "\\|") if (id != "") out[id.to_int().to_monster()] = true;
	return out;
}
string [monster] smmChoirRefusedNow() { return smmLRParse(smmWorkshedIo("get", kSmmLRKey)); }
int smmChoirPropInt(string name) { return smmWorkshedIo("get", name).to_int(); }

// ---------------------------------------------------------------------------
// Pure rules

// The demons to fight, in order: missing from the locket and not on the
// refusal list.
monster [int] smmChoirBlockPlan(boolean [monster] have, string [monster] refused) {
	monster [int] out;
	boolean [monster] wanted = smmLRChoirWanted(have, refused);
	foreach i, demon in kSmmChoirOrder if (wanted contains demon) out[count(out)] = demon;
	return out;
}

// The locket refused all four tested demons and holds none of the seven: the
// other three are presumed refused.
boolean smmChoirAllRefused(boolean [monster] have, string [monster] refused) {
	foreach i, demon in kSmmChoirOrder {
		if (have contains demon) return false;
		if (i < kSmmChoirTested && refused[demon] != kSmmLRConfirmed) return false;
	}
	return true;
}

// What the locket did with the demon, from what the session log gained and the
// locket itself. A gain counts on either sign; a refusal only on its own line.
string smmChoirLocketLine(boolean heldBefore, boolean heldAfter, string logText) {
	if (heldBefore) return "held";
	if (heldAfter || logText.contains_text("warm light")) return "added";
	if (logText.contains_text("too painful")) return "refused";
	return "unknown";
}

// A fight's outcome. "done"; "wanderer" and "crate" (try again); "other demon";
// "lost" when the monster is right but the demon was not counted, as after a
// lost fight or a noncombat; "nothing" when no fight was met.
string smmChoirOutcome(monster wanted, monster met, int demonsBefore, int demonsAfter, boolean fought) {
	if (demonsAfter > demonsBefore) return met == wanted ? "done" : "other demon";
	if (!fought) return "nothing";
	if (kSmmChoirDemons contains met) return "lost";
	return met == $monster[crate] ? "crate" : "wanderer";
}

// Counters that could put another monster in one of the block's fights. Vote
// monsters need the sticker, which the block does not wear.
string smmChoirCounterProblem(string counters) {
	foreach i, label in split_string(counters, "\\t|\\n")
		if (create_matcher("(?i)monster|digiti|enamorang|vhs", label).find() && !label.to_lower_case().contains_text("vote")) return "a wandering monster may be due: " + label;
	return "";
}

// ---------------------------------------------------------------------------
// The checks before the block

// Everything that stops the block, each with what puts it right. Reads only.
string [int] smmChoirBlockProblems() {
	string [int] out;
	string today = smmWorkshedIo("today", "");
	if (smmWorkshedInstalled() != $item[Hell's Bell Choir]) out[count(out)] = "Hell's Bell Choir is not the installed workshed";
	if (smmWorkshedIo("used", "") == "true") out[count(out)] = "today's workshed change is used, so the train set could not be put back";
	if (!smmChoirArmedFrom(smmWorkshedIo("get", kSmmChoirMorningProp), today)) out[count(out)] = "this morning is not armed: smmdaily choir arm today";
	if (smmWorkshedIo("get", "smm.daily.active") != "") out[count(out)] = "a smmdaily run is marked active: let it end, or smmdaily reset";
	if (smmWorkshedIo("fight", "") == "true" || smmWorkshedIo("choice", "") != "0") out[count(out)] = "a fight or a choice is open";
	if (smmWorkshedKeeper() == $item[none]) out[count(out)] = "smm.workshed.target names no keeper to put back";
	if (smmChoirBlockIo("overdrunk", "") == "true") out[count(out)] = "Tquilla is overdrunk";
	if (smmChoirBlockIo("haslocket", "") != "true") out[count(out)] = "no combat lover's locket";
	if (smmChoirBlockIo("beaten", "") == "true") out[count(out)] = "Beaten Up: cure it first";
	int fights = count(smmChoirBlockPlan(smmChoirLocketNow(), smmChoirRefusedNow()));
	if (fights == 0) out[count(out)] = "no demon is missing from the locket and off the refusal list";
	if (count(smmChoirLocketNow()) == 0) out[count(out)] = "the locket could not be read: open its reminisce page once";
	if (smmChoirBlockIo("adventures", "").to_int() < fights + 2) out[count(out)] = "fewer than " + (fights + 2) + " adventures left";
	string zone = smmChoirBlockIo("zone", "");
	if (zone != "") out[count(out)] = zone;
	string due = smmChoirCounterProblem(smmChoirBlockIo("counters", fights.to_string()));
	if (due != "") out[count(out)] = due;
	if (smmChoirPropInt("_monsterHabitatsFightsLeft") > 0) out[count(out)] = "Monster Habitats fights are left";
	if (smmChoirPropInt("beGregariousFightsLeft") > 0) out[count(out)] = "Be Gregarious fights are left";
	if (smmWorkshedIo("get", "spookyVHSTapeMonster") != "") out[count(out)] = "a Spooky VHS Tape monster is waiting";
	if (smmWorkshedIo("get", "mappingMonsters") == "true") out[count(out)] = "Map the Monsters is active";
	if (smmWorkshedIo("get", "_mobiusRingPrimed") == "true") out[count(out)] = "the M&ouml;bius ring is primed: its noncombat would come inside the block";
	// garbo or an interrupted route can leave other combat settings behind
	string [string] usual = {"customCombatScript": "unrestricted", "battleAction": "custom combat script"};
	foreach name, value in usual if (smmWorkshedIo("get", name) != value) out[count(out)] = name + " is not " + value + ": set " + name + " = " + value;
	if (!smmWorkshedIo("get", "betweenBattleScript").to_lower_case().contains_text("smmpreadventure")) out[count(out)] = "betweenBattleScript is not smmPreAdventure.ash: set betweenBattleScript = smmPreAdventure.ash";
	if (smmChoirBlockIo("autoattack", "") != "0") out[count(out)] = "auto-attack is on: turn it off";
	// the goods must reach the case by the plan's rules (6.2)
	foreach goods in $strings[foods, drinks, cenobite, accessories] {
		boolean [item] list = goods == "foods" ? kSmmChoirFoods : goods == "drinks" ? kSmmChoirDrinks : goods == "cenobite" ? kSmmChoirCenobite : kSmmChoirAccessories;
		foreach it in list {
			string level = smmChoirBlockIo("pause", it.to_int().to_string());
			string set_ = smmWorkshedIo("get", "smm.IR.museumPause." + it.to_int()).to_lower_case();
			if (level != "buy" && set_ != "off") out[count(out)] = it + " is paused at " + level + ", which stops its deposits: set smm.IR.museumPause." + it.to_int() + " =";
		}
	}
	foreach it in kSmmChoirAccessories
		if (smmWorkshedIo("get", "smm.IR.keepItem." + it.to_int()) != "0") out[count(out)] = it + " would be kept out of the case: set smm.IR.keepItem." + it.to_int() + " = 0";
	string caseId = kSmmChoirCase.to_int().to_string();
	if (smmChoirBlockIo("pause", caseId) != "all") out[count(out)] = kSmmChoirCase + " is not paused: set smm.IR.museumPause." + caseId + " = all";
	if (smmWorkshedIo("get", "smm.IR.keepItem." + caseId).to_int() < 99) out[count(out)] = kSmmChoirCase + " is not kept: set smm.IR.keepItem." + caseId + " = 99";
	if (smmWorkshedIo("get", "smm.IR.keepItem.12397").to_int() < 1) out[count(out)] = "the Choir itself is not kept: set smm.IR.keepItem.12397 = 1";
	return out;
}

// ---------------------------------------------------------------------------
// The block

string [int] smmChoirNotes;      // what happened, for the ledger and the closing print
int [item] smmChoirGoods;        // goods the block gained
int smmChoirCrates;              // crates met in a row
int smmChoirStrays;              // other demons met
int smmChoirWanderers;
boolean smmChoirSoaked;
string smmChoirEnvyWas;          // Sacha's own smm.envy.minGain, put back after the block

void smmChoirNote(string text) { smmChoirNotes[count(smmChoirNotes)] = text; smmWorkshedSay("Choir block: " + text); }

int [item] smmChoirHeld() {
	int [item] out;
	foreach it in kSmmChoirFoods out[it] = smmChoirBlockIo("amount", it.to_int().to_string()).to_int();
	foreach it in kSmmChoirDrinks out[it] = smmChoirBlockIo("amount", it.to_int().to_string()).to_int();
	foreach it in kSmmChoirCenobite out[it] = smmChoirBlockIo("amount", it.to_int().to_string()).to_int();
	foreach it in kSmmChoirAccessories out[it] = smmChoirBlockIo("amount", it.to_int().to_string()).to_int();
	out[kSmmChoirCase] = smmChoirBlockIo("amount", kSmmChoirCase.to_int().to_string()).to_int();
	return out;
}

// Three foods and three drinks a day in all, which KoLmafia does not count.
void smmChoirCountCaps(int [item] gained) {
	int foods = 0; int drinks = 0;
	foreach it, n in gained { if (kSmmChoirFoods contains it) foods += n; if (kSmmChoirDrinks contains it) drinks += n; }
	if (foods > 0) {
		foods += smmChoirPropInt(kSmmChoirFoodDropsProp);
		smmWorkshedSet(kSmmChoirFoodDropsProp, foods.to_string());
		if (foods >= 3) smmWorkshedSet(kSmmChoirFoodCappedProp, "true");
	}
	if (drinks > 0) {
		drinks += smmChoirPropInt(kSmmChoirDrinkDropsProp);
		smmWorkshedSet(kSmmChoirDrinkDropsProp, drinks.to_string());
		if (drinks >= 3) smmWorkshedSet(kSmmChoirDrinkCappedProp, "true");
	}
}

void smmChoirFightSave(SmmChoirFight row) {
	SmmChoirFight [int] rows;
	file_to_map(smmChoirFightsFile, rows);
	int next = 0;
	foreach i in rows if (i >= next) next = i + 1;
	rows[next] = row;
	if (!map_to_file(rows, smmChoirFightsFile)) smmChoirNote("the fight could not be written to " + smmChoirFightsFile);
}

// The block's casting adapter. The daily run's own (smmSpendLibraryCast) allows
// a cast only while a run is active, and the block requires that none is.
// MP on hand only, never Meat, and above what others hold.
boolean smmChoirCastAllowed(int cost, int meat, int mp, int held) {
	return cost >= 0 && meat <= 0 && (cost == 0 || mp >= cost + held);
}
boolean smmChoirBlockCast(skill sk) {
	if (my_id().to_int() < 1 || sk == $skill[none] || !have_skill(sk)) return false;
	return smmChoirCastAllowed(mp_cost(sk), meat_cost(sk), my_mp(), burnMPHeldForOthers());
}

// Full HP without buying or resting; "" or why not.
string smmChoirHeal(monster foe) {
	if (smmChoirBlockIo("hp", "").to_int() < smmChoirBlockIo("maxhp", "").to_int() && !smmChoirSoaked) {
		smmChoirSoaked = true;
		smmChoirBlockIo("hottub", "");
	}
	string failed = catch { smmChoirBlockIo("heal", foe.to_string()); };
	int hp = smmChoirBlockIo("hp", "").to_int(); int full = smmChoirBlockIo("maxhp", "").to_int();
	if (hp < full) return "HP is " + hp + " of " + full + " and could not be restored" + (failed == "" ? "" : " (" + failed + ")");
	return "";
}

// Sets the bells and confirms them from the game; "" or why not.
string smmChoirSetBells(monster demon) {
	string want = kSmmChoirLeft + kSmmChoirBits[demon];
	boolean sent = smmChoirBlockIo("bells", kSmmChoirOption[demon]) == "true";
	if (!smmWorkshedLeaveChoice()) return "the Choir's choice could not be left";
	smmWorkshedSet(kSmmChoirBellsProp, "unread"); // KoLmafia writes what it sent, not what the game took
	string bells = smmWorkshedChoirRead();
	if (!smmWorkshedLeaveChoice()) return "the Choir's choice could not be left";
	if (bells != want) return "the bells read " + bells + ", not " + want + " for the " + demon + (sent ? "" : " (the command failed)");
	return "";
}

// Worn and out for a demon fight; "" or why not.
string smmChoirOutfitProblem() {
	if (smmChoirBlockIo("wearslocket", "") != "true") return "the combat lover's locket is not worn";
	if (smmChoirBlockIo("familiar", "") == $familiar[Sword of S Words].to_string()) return "the Sword of S Words is out: it would swap the demon's drops";
	string unwanted = smmChoirBlockIo("unwanted", "");
	if (unwanted != "") return "the " + unwanted + " is worn, which could spoil a demon fight";
	return "";
}

// Monster level for the knife-faced demon, whose stats go to 10,000: none.
boolean smmChoirNoMonsterLevel() {
	if (smmChoirBlockIo("ml", "").to_int() <= 0) return true;
	if (smmChoirBlockIo("mcd", "").to_int() > 0) smmChoirBlockIo("setmcd", "0");
	if (smmChoirBlockIo("ml", "").to_int() <= 0) return true;
	string failed = catch { smmChoirBlockIo("dress", "-10 ml"); };
	return failed == "" && smmChoirBlockIo("ml", "").to_int() <= 0;
}

// One adventure with the bells set to demon. Returns smmChoirOutcome's word, or
// "stop: <why>".
string smmChoirFightOnce(monster demon) {
	string problem = smmChoirSetBells(demon);
	if (problem == "") problem = smmChoirHeal(demon);
	if (problem == "") problem = smmChoirOutfitProblem();
	if (problem == "" && smmWorkshedIo("choice", "") != "0") problem = "choice " + smmWorkshedIo("choice", "") + " is open";
	if (problem != "") return "stop: " + problem;

	SmmChoirFight row;
	boolean [monster] locket = smmChoirLocketNow();
	int [item] held = smmChoirHeld();
	int envyBefore = smmChoirPropInt("_feelEnvyUsed");
	string logBefore = smmChoirBlockIo("log", "");
	row.day = smmWorkshedIo("today", ""); row.wanted = demon.to_string();
	row.turnsBefore = smmWorkshedIo("turns", "").to_int();
	row.demonsBefore = smmChoirPropInt(kSmmChoirDemonsProp);
	row.itemDrop = smmChoirBlockIo("itemdrop", "").to_int();
	row.locketBefore = count(locket);

	boolean went;
	string failed = catch { went = smmChoirBlockIo("adventure", "") == "true"; };

	row.met = smmChoirBlockIo("monster", "");
	row.turnsAfter = smmWorkshedIo("turns", "").to_int();
	row.demonsAfter = smmChoirPropInt(kSmmChoirDemonsProp);
	row.actions = smmWorkshedIo("get", "_lastCombatActions");
	row.envy = smmChoirPropInt("_feelEnvyUsed") > envyBefore;
	if (smmWorkshedIo("fight", "") == "true") {
		row.locketLine = "unfinished"; row.locketAfter = row.locketBefore;
		smmChoirFightSave(row);
		return "stop: the fight with the " + row.met + " is still open" + (failed == "" ? "" : ": " + failed);
	}
	int [item] gained; string drops;
	foreach it, n in smmChoirHeld() if (n > held[it]) {
		gained[it] = n - held[it];
		smmChoirGoods[it] += n - held[it];
		drops += (drops == "" ? "" : ", ") + (n - held[it]) + " " + it;
	}
	smmChoirCountCaps(gained);
	boolean [monster] locketAfter = smmChoirLocketNow();
	string logAfter = smmChoirBlockIo("log", "");
	string text = length(logAfter) > length(logBefore) ? substring(logAfter, length(logBefore)) : "";
	monster met = row.met.to_monster();
	string outcome = smmChoirOutcome(demon, met, row.demonsBefore, row.demonsAfter, row.turnsAfter > row.turnsBefore || text.contains_text("Encounter: "));
	row.drops = drops; row.locketAfter = count(locketAfter);
	row.locketLine = outcome == "done" || outcome == "other demon" ? smmChoirLocketLine(locket contains met, locketAfter contains met, text) : "";
	smmChoirFightSave(row);

	if (row.locketLine == "refused") {
		smmWorkshedSet(kSmmLRKey, smmLRFormat(smmLRRecord(smmChoirRefusedNow(), met, true)));
		smmChoirNote("the locket refuses the " + met + "; recorded in " + kSmmLRKey);
	}
	if (outcome == "done" || outcome == "other demon")
		smmChoirNote("fought the " + met + (row.turnsAfter == row.turnsBefore ? " (free)" : "") + ": locket " + row.locketLine + (drops == "" ? "" : "; " + drops));
	if (row.locketLine == "unknown") return "stop: nothing shows whether the locket took the " + met;
	if (smmChoirBlockIo("beaten", "") == "true") return "stop: Beaten Up";
	if (smmWorkshedIo("choice", "") != "0") return "stop: choice " + smmWorkshedIo("choice", "") + " is open";
	if (failed != "" && outcome != "done") return "stop: " + failed;
	if (outcome == "nothing" && !went) return "stop: Noob Cave gave no fight";
	return outcome;
}

// Fights demon until it is met. "" when the block goes on, else why it stops.
string smmChoirFightDemon(monster demon) {
	if (demon == $monster[knife-faced demon] && !smmChoirNoMonsterLevel()) {
		smmChoirNote("the knife-faced demon is left for a fight by hand: monster level could not be brought to 0");
		return "";
	}
	boolean envious = demon == $monster[overdressed demon];
	while (true) {
		int envyBefore = smmChoirPropInt("_feelEnvyUsed");
		if (envious && envyBefore >= 3) smmChoirNote("no Feel Envy is left for the overdressed demon: its goods come at their drop rates");
		// 1, not 0, which would cast it on every monster
		if (envious) smmWorkshedSet(kSmmChoirEnvyProp, "1");
		string outcome;
		try { outcome = smmChoirFightOnce(demon); }
		finally { if (envious) smmWorkshedSet(kSmmChoirEnvyProp, smmChoirEnvyWas); }
		if (outcome.starts_with("stop: ")) return substring(outcome, 6);
		if (outcome == "done") {
			smmChoirCrates = 0;
			if (envious && envyBefore < 3 && smmChoirPropInt("_feelEnvyUsed") == envyBefore) smmChoirNote("Feel Envy was not cast on the overdressed demon");
			return "";
		}
		if (outcome == "lost") return "the " + demon + " was met but not counted as defeated";
		if (outcome == "nothing") return "Noob Cave gave no fight";
		if (outcome == "crate") {
			smmChoirCrates += 1;
			smmChoirNote("a crate came instead of the " + demon);
			if (smmChoirCrates >= 2) return "two crates in a row";
			continue;
		}
		smmChoirCrates = 0;
		if (outcome == "other demon") {
			smmChoirStrays += 1;
			if (smmChoirStrays >= 2) return "a demon other than the one set came twice";
			smmWorkshedSet(kSmmChoirBellsProp, "unread");
			string bells = smmWorkshedChoirRead();
			if (!smmWorkshedLeaveChoice()) return "the Choir's choice could not be left";
			if (bells != kSmmChoirLeft + kSmmChoirBits[demon]) return "another demon came and the bells read " + bells;
			continue;
		}
		smmChoirWanderers += 1;
		if (smmChoirWanderers >= kSmmChoirWandererLimit) return smmChoirWanderers + " wandering monsters came";
	}
	return "";
}

// The visit this block belongs to. A Choir installed by hand has none, so one
// is opened: the return then closes it, and rule 0 counts the block.
SmmWorkshedOpen smmChoirVisit() {
	SmmWorkshedOpen o = smmWorkshedOpenNow();
	int id = $item[Hell's Bell Choir].to_int();
	if (o.visitor == id) return o;
	SmmWorkshedHarvest none;
	if (o.visitor > 0) smmWorkshedLedgerNote(o, "failed", "the visitor was replaced by a Choir installed by hand", none);
	o = new SmmWorkshedOpen(id, smmWorkshedIo("today", ""), "harvested");
	smmWorkshedSet(kSmmWorkshedOpenProp, smmWorkshedOpenText(o.visitor, o.day, o.step));
	smmWorkshedSet(kSmmWorkshedLockProp, id.to_string());
	smmWorkshedLedgerNote(o, "", "installed by hand", none);
	return o;
}

// Silences the bells and puts the keeper back. "" or what is left to do.
string smmChoirFinish(int mcdWas) {
	SmmWorkshedOpen o = smmChoirVisit();
	SmmWorkshedHarvest h;
	foreach it, n in smmChoirGoods h.products += (h.products == "" ? "" : ", ") + n + " " + it;
	string steps = "block: ";
	foreach i, note in smmChoirNotes steps += (i == 0 ? "" : ", ") + note;
	// value stays 0: these are first copies for the case, not what a later morning would earn
	smmWorkshedLedgerNote(o, "", steps, h);
	if (!smmWorkshedLeaveChoice()) {
		string open = smmWorkshedIo("fight", "") == "true" ? "a fight" : "choice " + smmWorkshedIo("choice", "");
		smmWorkshedSet(kSmmChoirUnconfirmedProp, "true");
		smmWorkshedSet(kSmmChoirMorningProp, "");
		return open + " is open, so the bells are still on and the Choir is still in. Finish it by hand, then start smmdaily: its start silences the bells and puts the train set back. Never start garbo by hand before that";
	}
	string problem = smmWorkshedChoirSilence();
	smmWorkshedSet(kSmmChoirMorningProp, ""); // or the return would leave an unfought block alone
	string back = smmWorkshedReturn("choir block");
	// last, so a failure here cannot keep the Choir in
	if (mcdWas > 0 && smmChoirBlockIo("mcd", "").to_int() != mcdWas) smmChoirBlockIo("setmcd", mcdWas.to_string());
	if (back != "returned") return "the train set is not back (" + back + ")" + (problem == "" ? "" : "; " + problem);
	return problem;
}

// What is left for Sacha: placing the goods (6.2).
void smmChoirPrintAfter() {
	string put;
	foreach it, n in smmChoirGoods
		if (!(kSmmChoirCenobite contains it) && it != kSmmChoirCase) put += "; display put 1 " + it;
	if (put != "") print("Place the block's copies before the next smmdaily run: " + substring(put, 2));
	if (smmChoirGoods contains kSmmChoirCase) print("A black sunglasses case dropped. Keep it: nothing sells or places it.", "blue");
	string refresh;
	foreach it in kSmmChoirFoods refresh += "; dc refresh " + it;
	foreach it in kSmmChoirDrinks refresh += "; dc refresh " + it;
	foreach it in kSmmChoirCenobite refresh += "; dc refresh " + it;
	foreach it in kSmmChoirAccessories refresh += "; dc refresh " + it;
	print("Then store their Museum ranks, so the route places later copies: " + substring(refresh, 2));
	print("The fights are recorded in data/" + smmChoirFightsFile + ".");
}

// `smmdaily choir block`. Returns "" when every wanted demon was fought and the
// train set is back, else what stopped it.
string smmChoirBlock(boolean checkOnly) {
	string [int] problems = smmChoirBlockProblems();
	monster [int] plan = smmChoirBlockPlan(smmChoirLocketNow(), smmChoirRefusedNow());
	string list;
	foreach i, demon in plan list += (i == 0 ? "" : ", ") + demon;
	if (count(plan) > 0) smmWorkshedSay("Choir block: to fight in " + kSmmChoirBlockZone + ": " + list);
	foreach i, problem in problems smmWorkshedSay("Choir block: " + problem);
	if (count(problems) > 0) return "not started: " + count(problems) + " thing" + (count(problems) == 1 ? "" : "s") + " to put right first; nothing was changed";
	if (checkOnly) return "";

	clear(smmChoirNotes); clear(smmChoirGoods);
	smmChoirCrates = 0; smmChoirStrays = 0; smmChoirWanderers = 0; smmChoirSoaked = false;
	int mcdWas = smmChoirBlockIo("mcd", "").to_int();
	// a leftover of an interrupted block: Feel Envy would be cast on every uncertain drop
	if (smmWorkshedIo("get", kSmmChoirEnvyProp) == "1") smmWorkshedSet(kSmmChoirEnvyProp, "");
	smmChoirEnvyWas = smmWorkshedIo("get", kSmmChoirEnvyProp);

	// What can fail before the bells go on fails here, and leaves the morning armed.
	string failed = catch { smmChoirBlockIo("dress", ""); smmChoirBlockIo("buff", (count(plan) + 2).to_string()); };
	string ready = failed != "" ? "could not dress: " + failed : smmChoirOutfitProblem();
	if (ready == "") ready = smmChoirHeal(plan[0]);
	if (ready != "") return "not started: " + ready + "; the morning is still armed";
	int drop = smmChoirBlockIo("itemdrop", "").to_int();
	if (drop < kSmmChoirItemDropFloor) smmChoirNote("item drop is +" + drop + "%, under +" + kSmmChoirItemDropFloor + "%: the foods and drinks are not certain");

	string stop;
	string left;
	try {
		foreach i, demon in plan {
			if (smmChoirAllRefused(smmChoirLocketNow(), smmChoirRefusedNow())) {
				string [monster] refused = smmChoirRefusedNow();
				foreach at, other in kSmmChoirOrder if (at >= kSmmChoirTested) refused = smmLRRecord(refused, other, false);
				smmWorkshedSet(kSmmLRKey, smmLRFormat(refused));
				smmChoirNote("the locket refused all four tested demons, so the other three are presumed refused and skipped");
				break;
			}
			// met out of turn, in place of another demon
			if ((smmChoirLocketNow() contains demon) || (smmChoirRefusedNow() contains demon)) continue;
			stop = smmChoirFightDemon(demon);
			if (stop != "") { smmChoirNote("stopped: " + stop); break; }
		}
	} finally {
		smmWorkshedSet(kSmmChoirEnvyProp, smmChoirEnvyWas);
		left = smmChoirFinish(mcdWas);
		if (left != "") print("smmDaily: Choir block: " + left, "red");
	}
	if (smmChoirBlockTestIo == "") smmChoirPrintAfter();
	return stop != "" ? "stopped: " + stop + (left == "" ? "" : "; " + left) : left;
}

// The command: smmdaily choir block [check].
void smmDChoirBlock(string arg) {
	string clean = smmWorkshedTrim(arg).to_lower_case();
	if (clean != "" && clean != "check") abort("Use smmdaily choir block [check]");
	string result = smmChoirBlock(clean == "check");
	if (result == "") print("smmDaily: Choir block: " + (clean == "check" ? "nothing stops it" : "done; the bells are silent and the train set is back"), "green");
	else print("smmDaily: Choir block: " + result, "red");
}
