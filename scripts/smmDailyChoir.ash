// The Hell's Bell Choir's locket block (workshed plan 3.4 and 4.1, follow-up 8,
// #646): `smmdaily choir block`, run by hand on the morning after a Choir
// install and before any smmdaily run. `smmdaily choir block check` only prints
// what would stop it. `smmdaily choir block extra` goes on with more overdressed
// fights after it, for the Display Case (3.4), and `smmdaily choir repeat
// abdominous|boozehound` fights one of those demons in the locket, without the
// Choir, to see whether its foods or drinks still drop.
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
import <smmChoirDrops.ash>

string smmChoirFightsFile = "smm-choir-fights.txt";
string kSmmChoirEnvyProp = "smm.envy.minGain";
int kSmmChoirItemDropFloor = 250;  // +234% makes the foods and drinks certain; a margin over it
int kSmmChoirWandererLimit = 5;    // wanderers met before the block stops
int kSmmChoirCertainDrop = 234;    // a 30% drop is certain: a repeat that misses one then shows something
// The extra overdressed fights (3.4)
int kSmmChoirExtraDropFloor = 330; // the item drop at which a fight with every gap open pays
int kSmmChoirExtraCost = 4900;     // a fight's paid turn and its lost train set income
float kSmmChoirExtraShare = 0.675; // sales less 10%, less 25% for prices easing before the copies pay
int kSmmChoirDemonCap = 66;        // demons a day
string kSmmChoirBufferProp = "smm.workshed.choirExtraBuffer"; // "true": count gaps to first place plus the buffer, not to sole first place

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
	string dress = "equip combat lover's locket";
	foreach it in kSmmChoirUnwanted dress += ", -equip " + it;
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

int [item] smmChoirGoods;        // goods the block gained
int smmChoirRepeatDrop;          // item drop worn in a locket repeat

// "<copies still wanted>|<recent sale price>" for one piece; "" without a stored
// rank. Stored ranks only, so nothing is looked up.
string smmChoirMarketNow(item it) {
	boolean before = smmMuseumSetCacheOnly(true);
	string out;
	try {
		SmmMuseumGoal goal = smmMuseumGoal(it);
		int target = get_property(kSmmChoirBufferProp) == "true" ? goal.first : goal.first_minimum;
		if (goal.known) out = max(0, target - smmMuseumDisplay(it) - smmMuseumStock(it)) + "|" + floor(smmSpendAveragePrice(it));
	} finally { boolean unused = smmMuseumSetCacheOnly(before); }
	return out;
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
		case "market": return smmChoirMarketNow(arg.to_int().to_item());
		case "reminisced": {
			string out;
			foreach foe in cllMonstersFought(false) out += foe.id + "|";
			return out;
		}
		case "reminisce": {
			boolean went = cli_execute("reminisce " + arg);
			if (current_round() > 0) run_combat();
			return went.to_string();
		}
		case "record": smmChoirRecordRepeat(arg.to_monster(), smmChoirGoods, smmChoirRepeatDrop, smmGameDate()); return "true";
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

// The pieces of the overdressed demon that one more copy of is wanted, from the
// "market" answers: what one more fight's goods are worth, after the discounts.
// With Feel Envy every piece drops.
float smmChoirExtraValue(int [item] gaps, int [item] prices, int itemDrop, boolean envy) {
	float value;
	foreach i, drop in item_drops_array($monster[overdressed demon]) if (gaps[drop.drop] > 0) {
		float chance = envy ? 1.0 : min(1.0, max(0.0, drop.rate * (1 + itemDrop / 100.0) / 100.0));
		value += chance * prices[drop.drop] * kSmmChoirExtraShare;
	}
	return value;
}

// A demon met as section 2 expects: the vibrating one free, the others a paid
// turn each, and the locket's answer read. A free kill would break the count.
boolean smmChoirFightExpected(monster met, int turns, string locketLine) {
	if (locketLine != "added" && locketLine != "refused" && locketLine != "held") return false;
	return met == $monster[vibrating demon] ? turns == 0 : turns == 1;
}

// ---------------------------------------------------------------------------
// The checks before the block

// What the extra fights need besides. Reads only.
string [int] smmChoirExtraProblems() {
	string [int] out;
	int id = $monster[overdressed demon].id;
	if (!smmIRSeedExcluded(smmWorkshedIo("get", "smm.IR.swordSeedExclude"))[id])
		out[count(out)] = "the Sword of S Words may be seeded with the overdressed demon, which fills the same gaps for less: to do the extra fights instead, set smm.IR.swordSeedExclude = " + id;
	if (smmWorkshedIo("get", "swordOfSWordsMonster").to_monster() == $monster[overdressed demon])
		out[count(out)] = "the Sword of S Words is on the overdressed demon: seed it with another monster first";
	foreach goods in $strings[cenobite, accessories] foreach it in (goods == "cenobite" ? kSmmChoirCenobite : kSmmChoirAccessories)
		if (smmChoirBlockIo("market", it.to_int().to_string()) == "") out[count(out)] = it + " has no stored Museum rank: dc refresh " + it;
	return out;
}

// Everything that stops the block, each with what puts it right. Reads only.
string [int] smmChoirBlockProblems(boolean extra) {
	string [int] out;
	if (extra) out = smmChoirExtraProblems();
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
	if (fights == 0 && !extra) out[count(out)] = "no demon is missing from the locket and off the refusal list";
	if (count(smmChoirLocketNow()) == 0) out[count(out)] = "the locket could not be read: open its reminisce page once";
	if (smmChoirBlockIo("adventures", "").to_int() < fights + 2) out[count(out)] = "fewer than " + (fights + 2) + " adventures left";
	string zone = smmChoirBlockIo("zone", "");
	if (zone != "") out[count(out)] = zone;
	string due = smmChoirCounterProblem(smmChoirBlockIo("counters", max(1, fights).to_string()));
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
			if (level != "buy" && set_ != "off") out[count(out)] = it + " is paused at " + (level == "" ? "(nothing)" : level) + ", which stops its deposits: set smm.IR.museumPause." + it.to_int() + " =";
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
int smmChoirCrates;              // crates met in a row
int smmChoirStrays;              // other demons met
int smmChoirWanderers;
boolean smmChoirSoaked;
boolean smmChoirAsExpected;      // every fight so far went as section 2 of the plan expects
int smmChoirExtraFights;         // extra overdressed fights won
float smmChoirExtraWorth;        // and what their goods sell for, less the fights' cost
boolean smmChoirExtraFilled;     // they ran until the next one would not pay even with Feel Envy
boolean smmChoirOneTry;          // extra fights: a crate or wanderer goes back to the caller's checks
boolean smmChoirEnvyFailed;      // a cast that should have happened did not, so no later one is assumed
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
	foreach name, value in smmChoirCapChanges(smmChoirPropInt(kSmmChoirFoodDropsProp), smmChoirPropInt(kSmmChoirDrinkDropsProp), gained) smmWorkshedSet(name, value);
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

// Records the adventure just taken: the fight row, the locket's answer, the
// goods and the day's caps. Returns what smmChoirFightOnce does.
string smmChoirFightRecord(monster demon, SmmChoirFight row, boolean [monster] locket, int [item] held, int envyBefore, string logBefore, boolean went, string failed) {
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
	if (outcome != "done" || !smmChoirFightExpected(met, row.turnsAfter - row.turnsBefore, row.locketLine)) smmChoirAsExpected = smmChoirAsExpected && outcome == "wanderer";
	if (outcome == "done" || outcome == "other demon")
		smmChoirNote("fought the " + met + (row.turnsAfter == row.turnsBefore ? " (free)" : "") + ": locket " + row.locketLine + (drops == "" ? "" : "; " + drops));
	if (row.locketLine == "unknown") return "stop: nothing shows whether the locket took the " + met;
	if (smmChoirBlockIo("beaten", "") == "true") return "stop: Beaten Up";
	if (smmWorkshedIo("choice", "") != "0") return "stop: choice " + smmWorkshedIo("choice", "") + " is open";
	if (failed != "" && outcome != "done") return "stop: " + failed;
	if (outcome == "nothing" && !went) return "stop: Noob Cave gave no fight";
	return outcome;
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

	// An abort is not caught, but the fight before it may have been won: record
	// it all the same on the way out.
	boolean went; string failed; string result; boolean ended = false;
	try { failed = catch { went = smmChoirBlockIo("adventure", "") == "true"; }; ended = true; }
	finally { result = smmChoirFightRecord(demon, row, locket, held, envyBefore, logBefore, went, ended ? failed : "aborted"); }
	return result;
}

// Fights demon until it is met. "" when the block goes on, else why it stops.
string smmChoirFightDemon(monster demon) {
	if (demon == $monster[knife-faced demon] && !smmChoirNoMonsterLevel()) {
		smmChoirNote("the knife-faced demon is left for a fight by hand: monster level could not be brought to 0");
		smmChoirAsExpected = false;
		return "";
	}
	boolean envious = demon == $monster[overdressed demon];
	boolean told = smmChoirExtraFights > 0;
	while (true) {
		int envyBefore = smmChoirPropInt("_feelEnvyUsed");
		if (envious && envyBefore >= 3 && !told) smmChoirNote("no Feel Envy is left for the overdressed demon: its goods come at their drop rates");
		told = true;
		// 1, not 0, which would cast it on every monster
		if (envious) smmWorkshedSet(kSmmChoirEnvyProp, "1");
		string outcome;
		try { outcome = smmChoirFightOnce(demon); }
		finally { if (envious) smmWorkshedSet(kSmmChoirEnvyProp, smmChoirEnvyWas); }
		if (outcome.starts_with("stop: ")) return substring(outcome, 6);
		if (outcome == "done") {
			smmChoirCrates = 0;
			if (envious && envyBefore < 3 && smmChoirPropInt("_feelEnvyUsed") == envyBefore) { smmChoirEnvyFailed = true; smmChoirNote("Feel Envy was not cast on the overdressed demon"); }
			return "";
		}
		if (outcome == "lost") return "the " + demon + " was met but not counted as defeated";
		if (outcome == "nothing") return "Noob Cave gave no fight";
		if (outcome == "crate") {
			smmChoirCrates += 1;
			smmChoirNote("a crate came instead of the " + demon);
			if (smmChoirCrates >= 2) return "two crates in a row";
			if (smmChoirOneTry) return "retry";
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
		if (smmChoirOneTry) return "retry";
	}
	return "";
}

// The extra overdressed fights: while the next one's goods for open Display Case
// gaps are worth more than its cost. "" when they end by themselves.
string smmChoirExtraLoop() {
	int [item] gaps; int [item] prices;
	// the knife-faced demon's fight may have changed the outfit
	string failed = catch { smmChoirBlockIo("dress", ""); };
	if (failed != "") return "could not dress for the extra fights: " + failed;
	while (true) {
		foreach i, drop in item_drops_array($monster[overdressed demon]) {
			string [int] market = split_string(smmChoirBlockIo("market", drop.drop.to_int().to_string()), "\\|");
			gaps[drop.drop] = count(market) == 2 ? market[0].to_int() : 0;
			prices[drop.drop] = count(market) == 2 ? market[1].to_int() : 0;
		}
		failed = catch { smmChoirBlockIo("buff", "1"); };
		int drop = smmChoirBlockIo("itemdrop", "").to_int();
		string why;
		boolean envy = smmChoirPropInt("_feelEnvyUsed") < 3 && !smmChoirEnvyFailed;
		// at the floor or more: low item drop alone does not mean the gaps are filled
		float value = smmChoirExtraValue(gaps, prices, max(drop, kSmmChoirExtraDropFloor), envy);
		string due = smmChoirCounterProblem(smmChoirBlockIo("counters", "1"));
		if (value <= kSmmChoirExtraCost) {
			// Filled only if a later morning's fresh casts would not make it pay
			// either: otherwise the fights were cut short, and rule 2 should know.
			smmChoirExtraFilled = smmChoirExtraValue(gaps, prices, max(drop, kSmmChoirExtraDropFloor), true) <= kSmmChoirExtraCost;
			why = "the next one's goods are worth " + round(value) + (envy ? "" : " without Feel Envy") + ", not over " + kSmmChoirExtraCost;
		}
		else if (drop < kSmmChoirExtraDropFloor) why = "item drop is +" + drop + "%, under +" + kSmmChoirExtraDropFloor + "%" + (failed == "" ? "" : " (the buffs could not be cast: " + failed + ")");
		else if (due != "") why = due;
		else if (smmChoirPropInt(kSmmChoirDemonsProp) >= kSmmChoirDemonCap) why = "the day's " + kSmmChoirDemonCap + " demons are fought";
		else if (smmChoirBlockIo("adventures", "").to_int() < 2) why = "no adventures are left";
		if (why != "") { smmChoirNote(smmChoirExtraFights + " extra overdressed fight" + (smmChoirExtraFights == 1 ? "" : "s") + ": " + why); return ""; }
		int [item] before; foreach it, n in smmChoirGoods before[it] = n;
		int demons = smmChoirPropInt(kSmmChoirDemonsProp);
		// one adventure at a time, so a wanderer or crate comes back to the checks above
		string stop;
		try { smmChoirOneTry = true; stop = smmChoirFightDemon($monster[overdressed demon]); }
		finally { smmChoirOneTry = false; }
		if (stop == "retry") continue;
		foreach it, n in smmChoirGoods if (n > before[it] && gaps[it] > 0) smmChoirExtraWorth += min(gaps[it], n - before[it]) * prices[it] * 0.9;
		// a fight can be won and still stop the block, so count what was fought
		int won = smmChoirPropInt(kSmmChoirDemonsProp) - demons;
		smmChoirExtraFights += won;
		// the ledger's readers charge the missed train set income themselves (smmWorkshedNetFrom)
		smmChoirExtraWorth -= won * (kSmmChoirExtraCost - kSmmWorkshedTrainMeatPerFight);
		if (stop != "") return stop;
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
	if (count(smmChoirNotes) == 0) steps += "ended before any fight was recorded";
	// The block's own goods stay out of the value: they are first copies for the
	// case, not what a later morning would earn. Extra fights count when gaps are
	// left that a later morning could fill.
	if (smmChoirExtraFights > 0 && !smmChoirExtraFilled) h.value = max(0, round(smmChoirExtraWorth));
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
	// Two copies make the top ten. One of each Cenobite piece stays out to wear.
	foreach it, n in smmChoirGoods if (it != kSmmChoirCase) {
		int copies = min(2, kSmmChoirCenobite contains it ? n - 1 : n);
		if (copies > 0) put += "; display put " + copies + " " + it;
	}
	if (put != "") print("Place the block's copies before the next smmdaily run: " + substring(put, 2));
	if (smmChoirGoods contains kSmmChoirCase) print("A black sunglasses case dropped. Keep it: nothing sells or places it.", "blue");
	if (count(smmChoirGoods) == 0) return;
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
string smmChoirBlock(boolean checkOnly, boolean extra) {
	string [int] problems = smmChoirBlockProblems(extra);
	monster [int] plan = smmChoirBlockPlan(smmChoirLocketNow(), smmChoirRefusedNow());
	string list;
	foreach i, demon in plan list += (i == 0 ? "" : ", ") + demon;
	if (count(plan) > 0) smmWorkshedSay("Choir block: to fight in " + kSmmChoirBlockZone + ": " + list);
	foreach i, problem in problems smmWorkshedSay("Choir block: " + problem);
	if (count(problems) > 0) return "not started: " + count(problems) + " thing" + (count(problems) == 1 ? "" : "s") + " to put right first; nothing was changed";
	if (checkOnly) return "";

	clear(smmChoirNotes); clear(smmChoirGoods);
	smmChoirCrates = 0; smmChoirStrays = 0; smmChoirWanderers = 0; smmChoirSoaked = false;
	smmChoirAsExpected = true; smmChoirExtraFights = 0; smmChoirExtraWorth = 0; smmChoirExtraFilled = false; smmChoirEnvyFailed = false;
	int mcdWas = smmChoirBlockIo("mcd", "").to_int();
	// a leftover of an interrupted block: Feel Envy would be cast on every uncertain drop
	if (smmWorkshedIo("get", kSmmChoirEnvyProp) == "1") smmWorkshedSet(kSmmChoirEnvyProp, "");
	smmChoirEnvyWas = smmWorkshedIo("get", kSmmChoirEnvyProp);

	// What can fail before the bells go on fails here, and leaves the morning armed.
	string failed = catch { smmChoirBlockIo("dress", ""); };
	string ready = failed != "" ? "could not dress: " + failed : smmChoirOutfitProblem();
	if (ready == "") {
		failed = catch { smmChoirBlockIo("buff", (count(plan) + 2).to_string()); };
		if (failed != "") ready = "could not cast the buffs: " + failed;
	}
	if (ready == "") ready = smmChoirHeal(count(plan) > 0 ? plan[0] : $monster[overdressed demon]);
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
		if (stop == "" && extra) {
			if (smmChoirAsExpected) {
				stop = smmChoirExtraLoop();
				if (stop != "") smmChoirNote("stopped: " + stop);
			} else smmChoirNote("no extra fights: a fight did not go as the plan expects");
		}
	} finally {
		smmWorkshedSet(kSmmChoirEnvyProp, smmChoirEnvyWas);
		left = smmChoirFinish(mcdWas);
		if (left != "") print("smmDaily: Choir block: " + left, "red");
	}
	if (smmChoirBlockTestIo == "") smmChoirPrintAfter();
	return stop != "" ? "stopped: " + stop + (left == "" ? "" : "; " + left) : left;
}

string smmChoirBlock(boolean checkOnly) { return smmChoirBlock(checkOnly, false); }

// `smmdaily choir repeat <demon>`: the first locket fights with the abdominous
// and boozehound demons after the block. Nobody knows whether their foods and
// drinks drop without the Choir, so the route counts them as nothing until one
// has (smmChoirDrops.ash). Costs one of the locket's three fights and a turn.
string smmChoirRepeat(monster demon) {
	if (count(smmChoirCappedGoods(demon)) == 0) return "not started: only the abdominous and boozehound demons have goods to test";
	string id = demon.id.to_string();
	string problem;
	if (smmWorkshedIo("get", "smm.daily.active") != "") problem = "a smmdaily run is marked active: let it end, or smmdaily reset";
	else if (smmWorkshedIo("fight", "") == "true" || smmWorkshedIo("choice", "") != "0") problem = "a fight or a choice is open";
	else if (smmWorkshedInstalled() == $item[Hell's Bell Choir]) problem = "the Choir is still installed, so a drop would not show that it comes without it";
	else if (smmChoirBlockIo("overdrunk", "") == "true") problem = "Tquilla is overdrunk";
	else if (smmChoirBlockIo("beaten", "") == "true") problem = "Beaten Up: cure it first";
	else if (smmChoirBlockIo("adventures", "").to_int() < 1) problem = "no adventures left";
	else if (!(smmChoirLocketNow() contains demon)) problem = "the " + demon + " is not in the locket";
	else if (smmWorkshedIo("get", "customCombatScript") != "unrestricted") problem = "customCombatScript is not unrestricted: set customCombatScript = unrestricted";
	else if (smmWorkshedIo("get", "battleAction") != "custom combat script") problem = "battleAction is not custom combat script: set battleAction = custom combat script";
	else if (smmChoirPropInt(demon == $monster[abdominous demon] ? kSmmChoirFoodDropsProp : kSmmChoirDrinkDropsProp) > 0) problem = "some of today's three already dropped, so a missing one would show nothing: try another day";
	int used = 0;
	foreach i, fought in split_string(smmChoirBlockIo("reminisced", ""), "\\|") if (fought != "") {
		used += 1;
		if (fought == id && problem == "") problem = "the locket fought the " + demon + " already today";
	}
	if (used >= 3 && problem == "") problem = "the locket's three fights are used today";
	if (problem != "") return "not started: " + problem;
	clear(smmChoirGoods); smmChoirSoaked = false;
	string failed = catch { smmChoirBlockIo("dress", ""); };
	problem = failed != "" ? "could not dress: " + failed : smmChoirOutfitProblem();
	if (problem == "") {
		failed = catch { smmChoirBlockIo("buff", "2"); };
		if (failed != "") problem = "could not cast the buffs: " + failed;
	}
	int drop = smmChoirBlockIo("itemdrop", "").to_int();
	smmChoirRepeatDrop = drop;
	if (problem == "" && drop < kSmmChoirCertainDrop) problem = "item drop is +" + drop + "%, under the +" + kSmmChoirCertainDrop + "% that makes the drops certain, so a missing one would show nothing";
	if (problem == "") problem = smmChoirHeal(demon);
	if (problem != "") return "not started: " + problem;
	int [item] held = smmChoirHeld();
	string logBefore = smmChoirBlockIo("log", "");
	int nostalgic = smmChoirPropInt("_feelNostalgicUsed");
	failed = catch { smmChoirBlockIo("reminisce", id); };
	string logAfter = smmChoirBlockIo("log", "");
	// running away also counts as a locket fight, and would look like no drops
	boolean won = length(logAfter) > length(logBefore) && substring(logAfter, length(logBefore)).contains_text("wins the fight!");
	boolean counted = false;
	foreach i, fought in split_string(smmChoirBlockIo("reminisced", ""), "\\|") if (fought == id) counted = true;
	if (smmWorkshedIo("fight", "") == "true") return "the fight is still open: finish it by hand; nothing was recorded";
	if (!counted || !won || smmChoirBlockIo("monster", "").to_monster() != demon || smmChoirBlockIo("beaten", "") == "true")
		return "no won fight with the " + demon + " was seen, so nothing was recorded" + (failed == "" ? "" : " (" + failed + ")");
	string drops;
	foreach it, n in smmChoirHeld() if (n > held[it]) { smmChoirGoods[it] = n - held[it]; drops += (drops == "" ? "" : ", ") + (n - held[it]) + " " + it; }
	// The combat script may cast Feel Nostalgic by itself. What dropped still
	// dropped, but a missing item then shows nothing: at 0 no row is taken out.
	if (smmChoirPropInt("_feelNostalgicUsed") > nostalgic) {
		smmChoirRepeatDrop = 0;
		smmWorkshedSay("Feel Nostalgic was cast in the fight, so an item that did not drop is not counted against it");
	}
	smmChoirBlockIo("record", demon.to_string());
	smmWorkshedSay("the " + demon + " dropped " + (drops == "" ? "nothing of the Choir's" : drops) + " in the locket fight, without the Choir");
	return "";
}

// The commands: smmdaily choir block [extra] [check], and smmdaily choir
// repeat abdominous|boozehound.
void smmDChoirBlock(string arg) {
	string clean = smmWorkshedTrim(arg).to_lower_case();
	boolean extra = clean == "extra" || clean == "extra check";
	boolean check = clean == "check" || clean == "extra check";
	if (clean != "" && !extra && !check) abort("Use smmdaily choir block [extra] [check]");
	string result = smmChoirBlock(check, extra);
	if (result == "") print("smmDaily: Choir block: " + (check ? "nothing stops it" : "done; the bells are silent and the train set is back"), "green");
	else print("smmDaily: Choir block: " + result, "red");
}
void smmDChoirRepeat(string arg) {
	string clean = smmWorkshedTrim(arg).to_lower_case();
	if (clean != "abdominous" && clean != "boozehound") abort("Use smmdaily choir repeat abdominous|boozehound");
	string result = smmChoirRepeat((clean + " demon").to_monster());
	if (result == "") print("smmDaily: Choir repeat: done", "green");
	else print("smmDaily: Choir repeat: " + result, "red");
}
