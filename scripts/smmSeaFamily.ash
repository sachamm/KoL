script "smmSeaFamily";
since r26718;

import <smmUnrestricted.ash>;

/**
One-shot helper for the rest of the Sea Monkees family quest in aftercore:
rescue Grandma, then Mom. Run it by hand once per ascension:

  smmSeaFamily          shows the next step and changes nothing
  smmSeaFamily run      plays steps until done, at most 30 turns
  smmSeaFamily run 50   the same with another turn cap

Temple bosses (Shub-Jigguwatt, Yog-Urt, the final boss) stay manual.
Quest stages come from KoLmafia's questS02Monkees (data/questslog.txt):
step6 search the Outpost, step7 ask Grandpa about Grandma's note,
step8 rescue Grandma in the Outpost, step9 Little Brother, step10 Big
Brother, step11 buy the black glass (13 sand dollars), step12 find Mom in
the Caliginous Abyss wearing it, finished.
*/

int kSmmSeaFamilyDefaultTurns = 30;
int kSmmSeaBlackGlassSandDollars = 13;

// What to do next. Pure, so the offline tests can drive it.
// Returns one of: outpost, grandpa, littleBrother, bigBrother, buyGlass,
// abyss, done, or "stop: <reason>".
string smmSeaFamilyNextStep(int stage, boolean haveNote, boolean haveFuchsia, boolean haveChartreuse,
	boolean haveMap, boolean haveGlass, int sandDollars) {
	if (stage == kMaxInt) return "done";
	if (stage < 6) return "stop: the quest is before the Mer-kin Outpost (stage " + stage + "); finish Little Brother, Big Brother and Grandpa first";
	if (stage == 6) return "outpost";
	if (stage == 7) {
		if (haveMap) return "outpost";
		if (haveNote && haveFuchsia && haveChartreuse) return "grandpa";
		return "outpost"; // the two yarns also come from the Outpost
	}
	if (stage == 8) return "outpost";
	if (stage == 9) return "littleBrother";
	if (stage == 10) return "bigBrother";
	if (stage == 11) {
		if (haveGlass) return "abyss";
		if (sandDollars >= kSmmSeaBlackGlassSandDollars) return "buyGlass";
		return "stop: the black glass costs " + kSmmSeaBlackGlassSandDollars + " sand dollars and only " + sandDollars + " are on hand";
	}
	if (stage == 12) {
		if (haveGlass) return "abyss";
		return "stop: the black glass is missing; Big Brother sells it for " + kSmmSeaBlackGlassSandDollars + " sand dollars";
	}
	return "stop: unknown Sea Monkees stage " + stage;
}

// Steps that adventure need Fishy and water breathing for the next turn.
boolean smmSeaFamilyAdventures(string step) {
	return step == "outpost" || step == "abyss";
}

location smmSeaFamilyLocation(string step) {
	if (step == "outpost") return $location[The Mer-Kin Outpost];
	if (step == "abyss") return $location[The Caliginous Abyss];
	return $location[none];
}

string smmSeaFamilyNextStep() {
	if (get_property("questS02Monkees") == "") return "stop: KoLmafia has no Sea Monkees quest state; log in first";
	return smmSeaFamilyNextStep(questStage("questS02Monkees"),
		item_amount($item[Grandma's Note]) > 0,
		item_amount($item[Grandma's Fuchsia Yarn]) > 0,
		item_amount($item[Grandma's Chartreuse Yarn]) > 0,
		item_amount($item[Grandma's Map]) > 0,
		available_amount($item[black glass]) > 0,
		item_amount($item[sand dollar]));
}

// The Sea Monkees' Castle (Grandpa, the brothers) refuses a visitor who cannot
// breathe underwater (KoLmafia GrandpaRequest: "can't visit the Sea Monkees").
// Gear that lets the character breathe there, best first; the masks are
// already owned from earlier ascensions and storage is free in aftercore.
item [] kSmmSeaCastleGear = {
	$item[old SCUBA tank], $item[aerated diving helmet], $item[crappy Mer-kin mask],
	$item[Mer-kin scholar mask], $item[Mer-kin gladiator mask], $item[Elf Guard SCUBA tank]
};

// The owned gear to try, in order, before a castle visit: nothing when the
// character can already visit. Gear on hand (equipped or in inventory) comes
// first; gear in storage only when it can be pulled (out of Ronin), since
// nothing here may buy or craft it. Pure for the offline tests.
item [int] smmSeaCastleGearOrder(boolean canVisit, int [item] onHand, int [item] inStorage, boolean canPull) {
	item [int] rval;
	if (canVisit) return rval;
	foreach i, it in kSmmSeaCastleGear if (onHand[it] > 0) rval[count(rval)] = it;
	if (canPull) foreach i, it in kSmmSeaCastleGear if (onHand[it] <= 0 && inStorage[it] > 0) rval[count(rval)] = it;
	return rval;
}

// KoLmafia's own test for underwater adventuring (equipment and effects).
// KoLUtils canBreatheWater() is not used: it counts the Crown of Ed in any
// mode, but only its fish mode lets the character breathe underwater.
boolean smmSeaCanVisitCastle() {
	return boolean_modifier("Adventure Underwater");
}

// Put on owned breathing gear for a castle visit, trying the next item when
// one cannot be put on. Returns false with a message when the character still
// cannot visit.
boolean smmSeaPrepareCastle() {
	int [item] onHand; int [item] inStorage;
	foreach i, it in kSmmSeaCastleGear {
		if (!can_equip(it)) continue;
		onHand[it] = equipped_amount(it) + item_amount(it);
		inStorage[it] = storage_amount(it);
	}
	item [int] order = smmSeaCastleGearOrder(smmSeaCanVisitCastle(), onHand, inStorage, can_interact());
	foreach i, gear in order {
		if (smmSeaCanVisitCastle()) break;
		if (equipped_amount(gear) == 0 && item_amount(gear) == 0 && !take_storage(1, gear)) continue;
		clearAutomateDressup(); // a dressup outfit must not take it off again
		if (equipped_amount(gear) == 0 && !equip(gear)) continue;
	}
	if (smmSeaCanVisitCastle()) return true;
	print("smmSeaFamily: the Sea Monkees' Castle needs underwater breathing (old SCUBA tank, diving helmet or a Mer-kin mask), and none owned could be put on.", "orange");
	return false;
}

// One step that spends no turn. Returns false when it changed nothing.
boolean smmSeaFamilyTalk(string step) {
	if (!smmSeaPrepareCastle()) return false;
	string before = get_property("questS02Monkees");
	if (step == "grandpa") cli_execute("grandpa note");
	else if (step == "littleBrother") visit_url("monkeycastle.php?who=1");
	else if (step == "bigBrother") visit_url("monkeycastle.php?who=2");
	else if (step == "buyGlass") {
		if (!buy($coinmaster[Big Brother], 1, $item[black glass])) return false;
		return available_amount($item[black glass]) > 0;
	}
	if (step == "grandpa") return item_amount($item[Grandma's Map]) > 0 || get_property("questS02Monkees") != before;
	return get_property("questS02Monkees") != before;
}

void smmSeaFamilyRun(int turnCap) {
	int startTurns = my_turncount();
	int talks = 0;
	while (true) {
		string step = smmSeaFamilyNextStep();
		print("smmSeaFamily: quest " + get_property("questS02Monkees") + ", next: " + step, "blue");
		if (step == "done") { print("smmSeaFamily: Grandma and Mom are rescued.", "green"); return; }
		if (step.starts_with("stop: ")) { print("smmSeaFamily: " + step.substring(6), "orange"); return; }

		if (!smmSeaFamilyAdventures(step)) {
			// A talk that changes nothing, or many in a row, would loop forever.
			if (talks >= 6 || !smmSeaFamilyTalk(step)) {
				print("smmSeaFamily: '" + step + "' did not move the quest on (still " + get_property("questS02Monkees") + "); check the Sea Monkees' Castle by hand.", "orange");
				return;
			}
			talks++;
			continue;
		}
		talks = 0;

		int spent = my_turncount() - startTurns;
		if (spent >= turnCap) { print("smmSeaFamily: stopped at the " + turnCap + "-turn cap, quest at " + get_property("questS02Monkees") + ".", "orange"); return; }
		if (my_adventures() <= 0) { print("smmSeaFamily: no adventures left.", "orange"); return; }
		if (have_effect($effect[Fishy]) == 0 && get_property("_fishyPipeUsed").to_boolean()) {
			print("smmSeaFamily: out of Fishy and the fishy pipe is used; run again tomorrow.", "orange");
			return;
		}

		location loc = smmSeaFamilyLocation(step);
		seaQuest(loc, false); // Fishy, water breathing, pressure, and the quest outfit for this zone
		if (have_effect($effect[Fishy]) == 0 || !boolean_modifier("Adventure Underwater")) {
			print("smmSeaFamily: could not get Fishy and water breathing for " + loc + ".", "orange");
			return;
		}
		healAndRemoveDebuffsWithMPRestore();
		if (!redirectAdventure(loc, 1)) {
			print("smmSeaFamily: adventuring in " + loc + " failed.", "red");
			return;
		}
	}
}

void main(string args) {
	matcher run = create_matcher("^\\s*run(?:\\s+(\\d+))?\\s*$", args.to_lower_case());
	if (!run.find()) {
		print("smmSeaFamily: quest " + get_property("questS02Monkees") + ", next: " + smmSeaFamilyNextStep());
		print("Use 'smmSeaFamily run [turns]' to play it (default cap " + kSmmSeaFamilyDefaultTurns + " turns).");
		return;
	}
	int cap = kSmmSeaFamilyDefaultTurns;
	if (run.group(1) != "") cap = run.group(1).to_int();
	smmSeaFamilyRun(cap);
}
