// The Choir's locket block (#646, scripts/smmDailyChoir.ash) against a stand-in
// for the game: the checks, the order, refusals, stops, Feel Envy, the caps and
// the finish, which must silence the bells and put the train set back.
import <smmDailyTasks.ash>
import <smmDailyChoir.ash>

int checks;
int failures;
void check(boolean ok, string what) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + what, "red"); } }

item train = $item[model train set];
item choir = $item[Hell's Bell Choir];

// --- the stand-in ---------------------------------------------------------------
string [string] fxProps;
int fxWorkshed; boolean fxUsed; boolean fxFight; int fxChoice; boolean fxCanWalk;
int fxTurns; string fxBells; string fxLog; int fxHp; monster fxLast; int fxMl; int fxMcd; int fxDrop;
boolean [monster] fxLocket; int [item] fxHeld;
boolean [monster] fxRefuses;       // demons the locket refuses
string [int] fxScript;             // what each adventure meets: "", crate, a monster, "open", "silent", "nothing", "beaten"
int fxAdventures; int fxLeft;
string fxFamiliar; boolean fxLocketOn; string fxUnwanted;
boolean fxHealFails; boolean fxBellsStuck; boolean fxDressFails; boolean fxMlStuck; boolean fxBeaten; boolean fxNoEnvy; boolean fxStatusBlind;
string fxCounters; string fxZone; string [int] fxPause;
string [int] fxCalls; string [int] fxMet;

string shedIo(string op, string arg) {
	fxCalls[count(fxCalls)] = op + (arg == "" ? "" : ":" + arg);
	switch (op) {
		case "workshed": return fxWorkshed.to_string();
		case "used": return fxUsed.to_string();
		case "today": return "20261226";
		case "get": return (fxProps contains arg) ? fxProps[arg] : "";
		case "set": { int at = index_of(arg, "="); fxProps[substring(arg, 0, at)] = substring(arg, at + 1); return "true"; }
		case "fight": return fxFight.to_string();
		case "choice": return fxChoice.to_string();
		case "canWalk": return fxCanWalk.to_string();
		case "main": if (fxCanWalk) fxChoice = 0; return "true";
		case "turns": return fxTurns.to_string();
		case "copies": return "1";
		case "install":
			if (fxUsed || fxChoice != 0 || fxFight) return "false";
			fxWorkshed = arg.to_int(); fxUsed = true; return "true";
		case "status": if (!fxStatusBlind) fxProps[kSmmChoirBellsProp] = fxBells; return "true";
		case "choirPage": fxProps[kSmmChoirBellsProp] = fxBells; fxChoice = 1643; return "true";
		case "choirSilence": fxChoice = 1643; fxBells = substring(fxBells, 0, 4) + "000"; return "true";
		case "say": return "true";
	}
	abort("shedIo: unknown operation " + op);
	return "";
}

monster fxDemon() {
	foreach demon, bits in kSmmChoirBits if (substring(fxBells, 4) == bits) return demon;
	return $monster[crate];
}

string blockIo(string op, string arg) {
	fxCalls[count(fxCalls)] = op + (arg == "" ? "" : ":" + arg);
	switch (op) {
		case "zone": return fxZone;
		case "counters": return fxCounters;
		case "autoattack": return "0";
		case "overdrunk": return "false";
		case "adventures": return fxLeft.to_string();
		case "hp": return fxHp.to_string();
		case "maxhp": return "50000";
		case "beaten": return fxBeaten.to_string();
		case "familiar": return fxFamiliar;
		case "unwanted": return fxUnwanted;
		case "itemdrop": return fxDrop.to_string();
		case "ml": return fxMl.to_string();
		case "mcd": return fxMcd.to_string();
		case "setmcd": fxMl += arg.to_int() - fxMcd; fxMcd = arg.to_int(); return "true";
		case "haslocket": return "true";
		case "wearslocket": return fxLocketOn.to_string();
		case "locket": { string out; foreach foe in fxLocket out += foe.id + "|"; return out; }
		case "pause": return (fxPause contains arg.to_int()) ? fxPause[arg.to_int()] : "buy";
		case "amount": return fxHeld[arg.to_int().to_item()].to_string();
		case "monster": return fxLast.to_string();
		case "dress": if (fxDressFails) return (1 / fxProps["zero"].to_int()).to_string(); if (arg != "" && !fxMlStuck) fxMl = 0; return "true";
		case "buff": return "true";
		case "hottub": return "true";
		case "heal": if (!fxHealFails) fxHp = 50000; return "true";
		case "bells": {
			fxChoice = 1643;
			if (!fxBellsStuck) foreach demon, name in kSmmChoirOption if (name == arg) fxBells = "1001" + kSmmChoirBits[demon];
			return "true";
		}
		case "log": return fxLog;
		case "adventure": {
			string what = (fxScript contains fxAdventures) ? fxScript[fxAdventures] : "";
			fxAdventures += 1;
			if (what == "nothing") return "false";
			fxLast = what == "" || what == "open" || what == "silent" || what == "beaten" ? fxDemon() : what.to_monster();
			fxMet[count(fxMet)] = fxLast.to_string();
			fxLog += "[1] Noob Cave\nEncounter: " + fxLast + "\n";
			fxHp = 30000;
			if (what == "open") { fxFight = true; return "false"; }
			if (fxLast != $monster[vibrating demon]) fxTurns += 1;
			if (what == "beaten") { fxBeaten = true; return "true"; }
			if (!(kSmmChoirDemons contains fxLast)) return "true";
			fxProps[kSmmChoirDemonsProp] = (fxProps[kSmmChoirDemonsProp].to_int() + 1).to_string();
			if (fxLast == $monster[overdressed demon] && fxProps[kSmmChoirEnvyProp] == "1" && !fxNoEnvy) fxProps["_feelEnvyUsed"] = (fxProps["_feelEnvyUsed"].to_int() + 1).to_string();
			if (fxLast == $monster[abdominous demon]) foreach it in kSmmChoirFoods fxHeld[it] += 1;
			if (fxLast == $monster[boozehound demon]) foreach it in kSmmChoirDrinks fxHeld[it] += 1;
			if (what == "silent") return "true";
			if (fxRefuses contains fxLast) fxLog += "It is too painful to look at.\n";
			else if (!(fxLocket contains fxLast)) { fxLocket[fxLast] = true; fxLog += "a warm light\n"; }
			return "true";
		}
	}
	abort("blockIo: unknown operation " + op);
	return "";
}

boolean called(string prefix) { foreach i, c in fxCalls if (c.starts_with(prefix)) return true; return false; }
int calls(string prefix) { int n = 0; foreach i, c in fxCalls if (c.starts_with(prefix)) n += 1; return n; }
string met() { string out; foreach i, m in fxMet out += (i == 0 ? "" : ",") + m.replace_string(" demon", ""); return out; }
SmmWorkshedVisit lastRow() { SmmWorkshedVisit last; int at = -1; foreach i, r in smmWorkshedLedger() if (i > at) { at = i; last = r; } return last; }
SmmChoirFight [int] fights() { SmmChoirFight [int] rows; file_to_map(smmChoirFightsFile, rows); return rows; }

// The armed morning: the Choir in, silent, and everything set as the plan asks.
void morning() {
	clear(fxProps); clear(fxLocket); clear(fxHeld); clear(fxRefuses); clear(fxScript); clear(fxPause); clear(fxCalls); clear(fxMet);
	fxWorkshed = choir.to_int(); fxUsed = false; fxFight = false; fxChoice = 0; fxCanWalk = true;
	fxTurns = 1000; fxBells = "1001000"; fxLog = "earlier: a warm light, too painful\n"; fxHp = 2300; fxLast = $monster[crate]; fxMl = 0; fxMcd = 0; fxDrop = 800;
	fxAdventures = 0; fxLeft = 200; fxFamiliar = "Cat Burglar"; fxLocketOn = true; fxUnwanted = "";
	fxHealFails = false; fxBellsStuck = false; fxDressFails = false; fxMlStuck = false; fxBeaten = false; fxNoEnvy = false; fxStatusBlind = false;
	fxCounters = ""; fxZone = "";
	fxLocket[$monster[fluffy bunny]] = true;
	fxPause[12453] = "all";
	fxProps["smm.workshed.target"] = "model train set";
	fxProps[kSmmChoirMorningProp] = "20261226";
	fxProps[kSmmChoirBellsProp] = "1001000";
	fxProps["customCombatScript"] = "unrestricted"; fxProps["battleAction"] = "custom combat script"; fxProps["betweenBattleScript"] = "smmPreAdventure.ash";
	foreach it in kSmmChoirAccessories fxProps["smm.IR.keepItem." + it.to_int()] = "0";
	fxProps["smm.IR.keepItem.12453"] = "99"; fxProps["smm.IR.keepItem.12397"] = "1";
	SmmWorkshedVisit [int] none; map_to_file(none, smmWorkshedLedgerFile);
	SmmChoirFight [int] noFights; map_to_file(noFights, smmChoirFightsFile);
}
// However the block ended with no fight open: silent, the train set in, disarmed.
void checkFinished(string what) {
	check(fxWorkshed == train.to_int() && fxBells.ends_with("000") && fxProps[kSmmChoirMorningProp] == "" && fxProps[kSmmChoirEnvyProp] == "" && fxChoice == 0,
		what + ": the bells are silent, the train set is back, the morning and Feel Envy's setting are cleared");
}
string kAll = "vibrating,abdominous,boozehound,overdressed,collector,attentive,knife-faced";

void testRules() {
	check(count(kSmmChoirOrder) == 7 && count(kSmmChoirOption) == 7 && count(kSmmChoirBits) == 7, "seven demons, each with its option and bells");
	foreach i, demon in kSmmChoirOrder check(kSmmChoirDemons contains demon && kSmmChoirOption contains demon && kSmmChoirBits contains demon, "known: " + demon);
	check(kSmmChoirBits[$monster[vibrating demon]] == "010" && kSmmChoirBits[$monster[overdressed demon]] == "110", "the bells are KoLmafia's");
	int [item] none;
	check($item[steak Tartarus].to_int() == 12398 && $item[Hellish lip coil].to_int() == 12413 && kSmmChoirCase.to_int() == 12453
		&& count(kSmmChoirFoods) + count(kSmmChoirDrinks) + count(kSmmChoirCenobite) + count(kSmmChoirAccessories) == 16, "the 16 products and the case");
	check(smmChoirLocketLine(false, true, "") == "added" && smmChoirLocketLine(false, false, "a warm light") == "added", "an entry or its line is an addition");
	check(smmChoirLocketLine(false, false, "too painful") == "refused" && smmChoirLocketLine(false, false, "") == "unknown" && smmChoirLocketLine(true, true, "") == "held", "only its own line is a refusal");
	monster vib = $monster[vibrating demon];
	check(smmChoirOutcome(vib, vib, 0, 1, true) == "done" && smmChoirOutcome(vib, vib, 1, 1, true) == "lost" && smmChoirOutcome(vib, $monster[attentive demon], 0, 1, true) == "other demon", "a demon counts only when the game counted it");
	check(smmChoirOutcome(vib, $monster[crate], 0, 0, true) == "crate" && smmChoirOutcome(vib, $monster[sausage goblin], 0, 0, true) == "wanderer" && smmChoirOutcome(vib, vib, 1, 1, false) == "nothing", "crate, wanderer, nothing");
	check(smmChoirCounterProblem("Digitize Monster") != "" && smmChoirCounterProblem("Vote Monster\tFortune Cookie") == "" && smmChoirCounterProblem("") == "", "wanderer counters, but not the vote");
	check(smmChoirCastAllowed(11, 0, 11, 0) && smmChoirCastAllowed(0, 0, 0, 500) && !smmChoirCastAllowed(11, 0, 110, 100) && !smmChoirCastAllowed(11, 5, 500, 0), "the block casts from MP on hand above what is held, never for Meat");
	string dress = smmChoirBlockDress("");
	foreach part in $strings[equip combat lover's locket, -equip Everfull Dart Holster, -equip Peridot of Peril, -equip June cleaver, -equip Kramco, -equip cursed magnifying glass]
		check(dress.contains_text(part), "dressed with " + part);
}

void testWholeBlock() {
	morning();
	check(smmChoirBlock(true) == "" && !called("bells") && !called("dress") && !called("set:"), "check reads only");
	check(smmChoirBlock(false) == "", "the block runs to its end");
	check(met() == kAll, "in the plan's order: " + met());
	checkFinished("a whole block");
	check(fxTurns == 1006, "six paid turns and a free one");
	check(calls("hottub") == 1 && calls("heal") >= 7, "one soak, and a heal before every fight");
	check(fxProps["_feelEnvyUsed"] == "1", "Feel Envy on the overdressed demon only");
	check(fxProps[kSmmChoirFoodDropsProp] == "3" && fxProps[kSmmChoirFoodCappedProp] == "true" && fxProps[kSmmChoirDrinkCappedProp] == "true", "the day's food and drink caps are recorded");
	SmmWorkshedVisit row = lastRow();
	check(row.visitor == choir.to_int() && row.status == "returned" && row.value == 0 && row.steps.contains_text("installed by hand") && row.products.contains_text("steak Tartarus"), "a Choir installed by hand gets its ledger row, and rule 0 counts the block");
	check(count(fights()) == 7 && fights()[0].wanted == "vibrating demon" && fights()[0].turnsAfter == fights()[0].turnsBefore && fights()[3].envy && fights()[1].locketLine == "added", "each fight is recorded");
	int bells = -1; int left = -1; int fought = -1;
	foreach i, c in fxCalls { if (c.starts_with("bells") && bells < 0) bells = i; if (c == "main" && left < 0) left = i; if (c == "adventure" && fought < 0) fought = i; }
	check(bells < left && left < fought, "the Choir's choice is left before the fight");

	morning();
	fxProps[kSmmWorkshedOpenProp] = choir.to_int() + "|20261225|harvested"; fxProps[kSmmWorkshedLockProp] = choir.to_int().to_string();
	check(smmChoirBlock(false) == "" && lastRow().day == "20261225" && lastRow().status == "returned" && fxProps[kSmmWorkshedOpenProp] == "", "a scheduled visit's own row is closed");

	morning();
	fxProps[kSmmChoirEnvyProp] = "5000";
	check(smmChoirBlock(false) == "" && fxProps[kSmmChoirEnvyProp] == "5000", "Sacha's own Feel Envy setting comes back");
	morning();
	fxProps[kSmmChoirEnvyProp] = "1";
	check(smmChoirBlock(false) == "" && fxProps[kSmmChoirEnvyProp] == "", "a leftover 1 does not");
}

void testLocket() {
	morning();
	fxRefuses[$monster[vibrating demon]] = true;
	check(smmChoirBlock(false) == "" && met() == kAll, "one refusal settles one demon");
	check(fxProps[kSmmLRKey] == "2548=refused", "and is recorded: " + fxProps[kSmmLRKey]);
	morning();
	foreach demon in kSmmChoirDemons fxRefuses[demon] = true;
	check(smmChoirBlock(false) == "" && met() == "vibrating,abdominous,boozehound,overdressed", "four refusals skip the other three: " + met());
	check(fxProps[kSmmLRKey] == "2547=presumed|2548=refused|2549=presumed|2550=refused|2551=refused|2552=refused|2553=presumed", "which are presumed refused");
	checkFinished("four refusals");
	morning();
	fxLocket[$monster[vibrating demon]] = true; fxLocket[$monster[overdressed demon]] = true; fxProps[kSmmLRKey] = "2553=presumed";
	check(smmChoirBlock(false) == "" && met() == "abdominous,boozehound,collector,knife-faced", "a second block fights only what is still wanted: " + met());
	morning();
	fxScript[1] = "silent";
	check(smmChoirBlock(false).contains_text("nothing shows") && met() == "vibrating,abdominous", "a fight without either line stops the block");
	checkFinished("an unknown locket line");
	check(fxProps[kSmmLRKey] == "", "and is never a refusal");
}

void testStops() {
	morning();
	fxScript[1] = "crate"; fxScript[2] = "sausage goblin"; fxScript[3] = "crate";
	check(smmChoirBlock(false) == "" && count(fxMet) == 10, "single crates and a wanderer are tried again");
	morning();
	fxScript[2] = "crate"; fxScript[3] = "crate";
	check(smmChoirBlock(false).contains_text("two crates") && count(fxMet) == 4, "two crates in a row stop it");
	checkFinished("two crates");
	morning();
	for i from 0 to 9 fxScript[i] = "sausage goblin";
	check(smmChoirBlock(false).contains_text("wandering") && count(fxMet) == kSmmChoirWandererLimit, "wanderers are limited");
	morning();
	fxScript[0] = "attentive demon";
	check(smmChoirBlock(false) == "" && met() == "attentive," + kAll.replace_string("attentive,", ""), "one stray demon is recorded and the set one tried again: " + met());
	morning();
	fxStatusBlind = true; fxScript[0] = "attentive demon";
	check(smmChoirBlock(false) == "" && called("choirPage") && fxChoice == 0 && met() == "attentive," + kAll.replace_string("attentive,", ""), "bells read from the workshed page leave no choice open for the next try: " + met());
	morning();
	fxScript[0] = "attentive demon"; fxScript[1] = "attentive demon";
	check(smmChoirBlock(false).contains_text("came twice"), "a second stray stops it");
	morning();
	fxScript[2] = "beaten";
	check(smmChoirBlock(false).contains_text("Beaten Up"), "a lost fight stops it");
	checkFinished("a lost fight");
	morning();
	fxScript[0] = "nothing";
	check(smmChoirBlock(false).contains_text("no fight"), "no fight at all stops it");
	checkFinished("no fight");
	morning();
	fxBellsStuck = true;
	check(smmChoirBlock(false).contains_text("the bells read 1001000") && count(fxMet) == 0, "no fight with bells that did not take");
	checkFinished("stuck bells");
	morning();
	fxScript[3] = "open";
	string open = smmChoirBlock(false);
	check(open.contains_text("still open") && fxProps[kSmmChoirUnconfirmedProp] == "true" && fxProps[kSmmChoirMorningProp] == "" && fxProps[kSmmChoirEnvyProp] == "" && fxWorkshed == choir.to_int() && !called("choirSilence") && !called("install"),
		"with a fight open nothing is changed, the bells are marked and the morning and Feel Envy cleared");
	check(smmChoirProblemFrom(true, fxBells, fxProps[kSmmChoirUnconfirmedProp]) != "", "so every other adventure stops");
	morning();
	fxMl = 25; fxMcd = 10;
	check(smmChoirBlock(false) == "" && met() == kAll && fxMcd == 10, "monster level comes off for the knife-faced demon, and the dial goes back");
	morning();
	fxMl = 25; fxMlStuck = true;
	check(smmChoirBlock(false) == "" && met() == kAll.replace_string(",knife-faced", "") && lastRow().steps.contains_text("by hand"), "or the demon is left for a fight by hand");
	morning();
	fxNoEnvy = true;
	check(smmChoirBlock(false) == "" && lastRow().steps.contains_text("Feel Envy was not cast"), "a missing Feel Envy is noted");
}

// What is wrong before the bells go on changes nothing and keeps the morning.
void testChecks() {
	string [string] bad = {
		"_mobiusRingPrimed": "true", "mappingMonsters": "true", "_monsterHabitatsFightsLeft": "2", "beGregariousFightsLeft": "1", "spookyVHSTapeMonster": "crate",
		"smm.daily.active": "20261226:1:1", "customCombatScript": "garbo", "battleAction": "attack", "betweenBattleScript": "",
		"smm.IR.keepItem.12408": "", "smm.IR.keepItem.12453": "", "smm.IR.keepItem.12397": "", "smm.workshed.choirMorning": "20261225"
	};
	foreach name, value in bad {
		morning();
		fxProps[name] = value;
		check(smmChoirBlock(false).starts_with("not started: ") && !called("dress") && !called("bells") && count(fxMet) == 0 && fxWorkshed == choir.to_int(), "stopped by " + name);
	}
	morning(); fxProps["smm.workshed.target"] = "keep";
	check(smmChoirBlock(false) == "" && fxWorkshed == train.to_int(), "no target keeps the Choir in");
	morning(); fxUsed = true;
	check(smmChoirBlock(false).starts_with("not started"), "stopped by a used change");
	morning(); fxWorkshed = train.to_int();
	check(smmChoirBlock(false).starts_with("not started"), "stopped without the Choir in");
	morning(); fxPause[12399] = "top10";
	check(smmChoirBlock(false).starts_with("not started"), "stopped by a pause that blocks deposits");
	morning(); fxPause[12399] = ""; fxProps["smm.IR.museumPause.12399"] = "off";
	check(smmChoirBlock(true) == "", "but not by a pause Sacha lifted");
	morning(); clear(fxPause);
	check(smmChoirBlock(false).starts_with("not started"), "stopped by an unpaused case");
	morning(); fxZone = "the crate is banished";
	check(smmChoirBlock(false).starts_with("not started"), "stopped by the zone");
	morning(); fxCounters = "Enamorang Monster";
	check(smmChoirBlock(false).starts_with("not started"), "stopped by a wanderer's counter");
	morning(); fxLeft = 5;
	check(smmChoirBlock(false).starts_with("not started"), "stopped by too few adventures");
	morning(); foreach demon in kSmmChoirDemons fxLocket[demon] = true;
	check(smmChoirBlock(false).starts_with("not started"), "stopped with nothing left to fight");
	string [string] early = {"heal": "HP is", "dress": "could not dress", "familiar": "Sword of S Words", "locket": "locket is not worn", "unwanted": "June cleaver"};
	foreach what, says in early {
		morning();
		if (what == "heal") fxHealFails = true;
		if (what == "dress") fxDressFails = true;
		if (what == "familiar") fxFamiliar = "Sword of S Words";
		if (what == "locket") fxLocketOn = false;
		if (what == "unwanted") fxUnwanted = "June cleaver";
		string result = smmChoirBlock(false);
		check(result.contains_text(says) && !called("bells") && fxProps[kSmmChoirMorningProp] == "20261226" && fxWorkshed == choir.to_int(), "stopped before the bells, still armed: " + what + " (" + result + ")");
	}
}

void main() {
	smmDTestMode = true;
	smmDTestEpoch = "20261226:1:1";
	smmWorkshedTestIo = "shedIo";
	smmChoirBlockTestIo = "blockIo";
	smmWorkshedLedgerFile = "smm-workshed-visits-choirtest.txt";
	smmWorkshedReadingsFile = "smm-workshed-readings-choirtest.txt";
	smmChoirFightsFile = "smm-choir-fights-test.txt";
	testRules();
	testWholeBlock();
	testLocket();
	testStops();
	testChecks();
	if (failures == 0) print("PASS smmDailyChoirTest: " + checks + " checks");
	else print("FAILED smmDailyChoirTest: " + failures + " of " + checks);
}
