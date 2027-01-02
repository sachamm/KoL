// smmDaily in the Endless Hell Labyrinth (Crimbo 2026): the council plan's
// P1 and P2 (docs/daily-script.md, "Crimbo 2026").
//
// The labyrinth is a JavaScript map (crimbo26.php). smmCrimboMap.js reads it
// (piles, veins, the Giant Vein and rooms, with the ones this character has
// used marked spent). When that live map is valid today it alone decides the
// targets (smmDCLExecutableVeins / smmDCLExecutableRooms, #370). Only without
// one are the coordinates Sacha sets by hand used, as a fallback:
//   smm.daily.crimboRooms = X,Y|The Quiet Sacrifice Museum|physical;X,Y|...
//   smm.daily.crimboVeins = X,Y;X,Y
// A fight is crimbo26.php?action=adventure&pos=X,Y; a gem vein is
// crimbo26.php?action=poi&pos=X,Y (choice 1647 "Mine the Vein", 1 adventure),
// then crimbo26.php?action=leave. KoLmafia names the room in
// lastAdventureTrail ("The <word> <word> <place>"): a room whose name no
// longer matches is dropped from the list (the map is shared and changes).
//
// What 16 Dec (Tquilla's log, 425 fights) showed: a room drops one item,
// picked by its place word (data/smm-crimbo26-rooms.txt); gems dropped only
// from the monsters whose names start with T, Q or U (a room has one monster
// for each word's first letter); one Crimbonium pickaxe (2.9M) dropped in 425
// fights; physical rooms did no damage, hot rooms ~3,200 HP a fight (biggest
// hit 1,568). Rooms are a bet on the pickaxe, so:
//
// - ask.crimbo asks at the start (default yes) whether to spend labyrinth
//   turns today; garbo leaves them (garbo -N) and crimbo.labyrinth, right
//   after garbo, spends them: gem piles and the Giant Vein first, then veins,
//   then rooms by modelled value. Veins and rooms take at most
//   smm.daily.crimboTurns (50) a day, a cap lifted on a Crimbo-first day
//   (smm.daily.crimboFirst). A stop, or turns not spent, fall to garbo.final.
// - Room value per fight = rate x item value + gems from T/Q/U monsters +
//   pickaxe term (pooled: (finds + 1) / (fights + kSmmDCLPickaxePriorFights,
//   2000) x 2.6M) - heal cost.
//   Under smm.daily.crimboStopValue (5,175) the day's labyrinth turns stop.
// - Only physical and hot rooms; hot ones only with max HP >= crimboHotMaxHp
//   and full HP. Healing never rests (smmSpendRestoreOwnedHP); free rests are
//   for Cinch. The macro has no abort lines: HP is checked here, and every
//   stop is soft (it sets _smm.daily.crimboStop and returns), so the close.*
//   tasks still run.
// - Every turn is logged to smm-crimbo26-turns.txt (KoLmafia's data folder).
//
// Item, location and coinmaster names are looked up at run time: the
// KoLmafia the offline tests use predates Crimbo 2026.

import <smmUtils.ash>
import <smmDailyCore.ash>
import <smmSpend.ash>
import <smmCompletion.ash>
import <smmDailyCrimbo.ash>
import <smmDailyCrimboSplit.ash>
import <smmDailyCrimboActions.ash>
import <smmDailyCrimboPiles.ash>
import <smmDailyNoBarf.ash>

boolean smmDCLSplitSettings =
	smmDDeclare(kSmmDCSwitchTurnSplit, "false", "kill switch: turn split (k, O, X, P(e), veins)")
	&& smmDDeclare(kSmmDCSwitchDietGems, "false", "kill switch: diet 10-gem store items")
	&& smmDDeclare(kSmmDCSwitchResistBoost, "false", "kill switch: +9 resist potion tests")
	&& smmDDeclare(kSmmDCSwitchStorePricing, "false", "kill switch: hold 10 vapor rubies")
	&& smmDDeclare(kSmmDCSwitchArbitrage, "false", "kill switch: gem-row arbitrage")
	&& smmDDeclare("crimboGarboExtras", "50000", "plan v5 Definitions (#526): e(n) in the split's G(n), the Meat a garbo call without nobarf earns beyond n x VOA once it has 10 turns (linear below 10); 50,000 refitted from the P&L")
	&& smmDDeclare("crimboBoneValue", "3000", "plan v5 D4 (#526): b in the split's G(n), the Meat a knucklebone from garbo's Barf turns is worth (Sacha's figure, 3,000 decided 2026-12-23)")
	&& smmDDeclare("crimboGemHaircutPerDay", "10", "% ask haircut/day (max 30)")
	&& smmDDeclare("crimboResistBoostCap", "100000", "daily Meat cap for potion tests")
	&& smmDDeclare("crimboApprovedSinks", "", "#390 W4/P(e) (b): Sacha-approved gem sinks, gem:item:gemCost:reserveTarget:completion|resale, '|' between them; empty until a recorded yes")
	&& smmDDeclare("crimboEventEnd", kSmmDCEventEndDefault, "#390 3.5: first day event is treated as over (default 20270109, estimated from past Crimbos); releases approved reserves")
	&& smmDDeclare("crimboSandwormEv", "0", "#390 2.7: garbo sandworm EV in Meat when known (0 keeps crimboGarboFkBaseline)");

boolean smmDCLSettings =
	smmDDeclare("crimboRooms", "", "Crimbo 2026 labyrinth rooms fallback: X,Y|The Word Word Place|element, ';' between rooms (fallback when live map cache is absent)")
	&& smmDDeclare("crimboVeins", "", "Crimbo 2026 gem veins fallback: X,Y, ';' between them (fallback when live map cache is absent)")
	&& smmDDeclare("crimboTurns", "50", "most adventures a day crimbo.labyrinth spends; garbo leaves them for it")
	&& smmDDeclare("crimboGarboTurns", "75", "adventures garbo keeps for its own non-Barf work on a labyrinth day; only the rest can go to the labyrinth")
	&& smmDDeclare("crimboTrialDefault", "true", "the answer ask.crimbo takes for the labyrinth question when nobody answers in a minute (and headless)")
	&& smmDDeclare("crimboStopValue", "5175", "a labyrinth room must be worth at least this much a fight (modelled), else the day's labyrinth turns stop")
	&& smmDDeclare("crimboHotMaxHp", "10000", "hot labyrinth rooms only when maximum HP is at least this")
	&& smmDDeclare("crimboHotStartHp", "3200", "a hot labyrinth fight starts at full HP and at least this much")
	&& smmDDeclare("crimboHpFloor", "1600", "HP under this after a labyrinth fight stops the day's labyrinth turns")
	&& smmDDeclare("crimboHealCost", "1000", "Meat a hot labyrinth fight costs in healing (2.4 Cocoons cast before the fight, ~48 MP)")
	&& smmDDeclare("crimboMacro", "", "the combat macro for labyrinth fights; empty = Sing Along, then Saucegeyser (attack without it), no abort lines")
	&& smmDDeclare("crimboFreeKills", "true", "spend eligible post-forced.nc free kills in crimbo.freekills (locket sweep first, then post-locket only when EV > garbo baseline)")
	&& smmDDeclare("crimboElementalRooms", "physical|hot", "labyrinth room elements whose combat damage has been measured safe (| separated)")
	&& smmDDeclare("crimboGarboFkBaseline", "4592", "minimum Crimbo fight EV to divert a post-locket free kill from garbo")
	&& smmDDeclare("crimboFirst", "true", "on a labyrinth day the labyrinth takes every turn that beats the turn value, garbo runs nobarf (free fights only) and keeps none; garbo.final spends what is left. false = crimboTurns / crimboGarboTurns")
	&& smmDDeclare("crimboVeinFloor", "true", "plan v5 2.2 (#471): with crimboTurnSplit off, veins are mined worth-most first (4 gems at the gem's ask) and only at or above the turn value; false = every vein in map order, no value test")
	&& smmDDeclare("crimboGiantNewest", "true", "plan v5 2.1 (#471): the Giant Vein is valued at 620 gems and tried newest first (first-seen today, then yesterday) and farthest first, past up to 150 empty coordinates, each remembered, until a take or the page says today's bonanza is used; false = 700 gems, nearest first, three tries")
	&& smmDDeclare("crimboZeroTurnCap", "50", "plan v5 1.13 (#471): this many zero-turn pile and vein visits in a row, or three times as many in a run, end pile and vein visiting for the run; an unknown position is not retried the same day. 0 = no ceiling, the old retry")
	&& smmDDeclare("crimboVeinTool", "true", "plan v5 2.3 (#471): before each vein, wield the first owned Mer-kin digpick, 7-Foot Dwarven mattock, cyber-mattock or dwarvish war mattock and closet any infernal chisel; false = mine as dressed")
	&& smmDDeclare("crimboVeinMeanYield", "false", "plan v5 Definitions (#471): true = with crimboTurnSplit off, a vein is valued at the turns file's mean gems a mined vein, kept separately with and without a vein tool, once that class has 30 mined veins (4 gems until then); false = 4 gems. Each labyrinth run logs both means either way")
	&& smmDDeclare("crimboGiantRankOrder", "false", "plan v5 2.1 (#471): true = once the turns file has three Giant Vein takes with a first-seen age, and their looter ranks follow distance more closely than first-seen age, Giant Veins are tried farthest first without the newest-first stamp order; false = newest first, then farthest. Each labyrinth run logs the comparison either way")
	&& smmDDeclare("crimboTubs", "false", "#750: report estimated bath gains for resistance-short gem piles. Never visits or submits a bath.")
	&& smmDDeclare("crimboHelletype", "false", "#750: include terminal words in the resistance report. Never visits or submits a terminal.")
	&& smmDDeclare("crimboPickaxesDropped", "-1", "#715: explicit season baseline of Crimbonium pickaxes dropped this Crimbo for the 300 + 20*n pity EV model (-1 = unknown season total, use safe fallback cap; >= 0 = max(baseline, logged))")
	&& smmDDeclare("crimboBanishRooms", "true", "#715: evaluate and use 1-banish on 2-letter T/Q/U rooms via free banishers or spare pamphlet of banishing")
	&& smmDDeclare("crimboBanishCap", "5", "#715: maximum labyrinth room banishes per day")
	&& smmDDeclare("crimboOverdrunkExcess", "true", "#715: route overdrunk excess adventures (goodnight.adv.excess / burnOverdrunkExcess) to Crimbo POIs or Drunkula's wineglass Hell combat rooms ahead of Beach Comb");

// Sacha, 2026-12-19: "that is the default during crimbo: use the labyrinth and
// then have garbo run in crimbo to burn our free fights and such" (issue #379).
// With crimboFirst the labyrinth's own cap is lifted and garbo keeps nothing;
// rooms still stop under max(crimboStopValue, turn value), and those turns
// fall to garbo.final, which runs without nobarf.
int kSmmDCFirstTurns = 100000;
int smmDCTurnsFrom(boolean first, int crimboTurns) { return first ? kSmmDCFirstTurns : crimboTurns; }
int smmDCGarboKeepFrom(boolean first, int crimboGarboTurns) { return first ? 0 : crimboGarboTurns; }
int smmDCTurns() { return smmDCTurnsFrom(smmDSettingBool("crimboFirst"), smmDSettingInt("crimboTurns")); }
int smmDCGarboKeep() { return smmDCGarboKeepFrom(smmDSettingBool("crimboFirst"), smmDSettingInt("crimboGarboTurns")); }

string kSmmDCLTurnsKey = "_smm.daily.crimboTurns";   // labyrinth adventures spent today
string kSmmDCLStopKey = "_smm.daily.crimboStop";     // why the labyrinth stopped today
string kSmmDCLFkStopKey = "_smm.daily.crimboFreeKillsStop"; // why crimbo.freekills fail-stopped today
string kSmmDCLFkDoneKey = "_smm.daily.crimboFreeKillsDone"; // normal daily completion of crimbo.freekills
string kSmmDCLLeaveKey = "_smm.daily.crimboLeave";   // what garbo was asked to leave for it
string kSmmDCLLeaveSpentKey = "_smm.daily.crimboLeaveSpent"; // labyrinth turns spent when it was asked
string kSmmDCLRoomsFile = "smm-crimbo26-rooms.txt";
string kSmmDCLLogFile = "smm-crimbo26-turns.txt";
string kSmmDCLHelletypeKey = "_smm.daily.crimboHelletype"; // epoch when The Helletype Terminal (-9,0) was used
string kSmmDCLBanishCountKey = "_smm.daily.crimboBanishesUsed"; // room banishes used today
int kSmmDCLPickaxePriorFights = 2000;
float kSmmDCLPickaxeEvCap = 2500.0;
float kSmmDCLPickaxeUnknownCap = 4500.0;
float kSmmDCLPickaxeUnknownFights = 500.0;

record SmmDCLRoom {
	string pos;
	string name;
	string element;
};

record SmmDCLMapRow {
	int index;
	int x;
	int y;
	float distance;
	string element;
	string letters;
	string name;
	string poiKey;
	string poiTitle;
	boolean spent;
	boolean towerOpen;
	boolean towerUsed;
};

record SmmDCLPlace {
	string item;  // the room item
	int fights;   // 16 Dec counts, the prior
	int drops;
};

// ---------------------------------------------------------------------------
// Pure parts, tested offline

boolean smmDCLPosOk(string pos) {
	return create_matcher("^-?[0-9]+,-?[0-9]+$", pos).find();
}

// Element -> Hell gem name across all 6 Crimbo 2026 regions (#370).
string smmDCLElementGem(string elem) {
	switch (elem.to_lower_case()) {
	case "physical": return "Hell diamond";
	case "hot": return "Hell ruby";
	case "cold": return "Hell sapphire";
	case "stench": return "Hell emerald";
	case "spooky": return "Hell hematite";
	case "sleaze": return "Hell amethyst";
	}
	return "";
}

// Element -> the two elements its Elemental Tub grants +6+ resistance to.
string smmDCLTubResists(string tubElement) {
	switch (tubElement.to_lower_case()) {
	case "stench": return "hot|spooky";
	case "cold": return "stench|sleaze";
	case "hot": return "spooky|cold";
	case "spooky": return "sleaze|cold";
	case "sleaze": return "stench|hot";
	}
	return "";
}

// Element -> Waters of * effect granted by its Elemental Tub (#715).
string smmDCLTubEffectName(string tubElement) {
	switch (tubElement.to_lower_case()) {
	case "sleaze": return "Waters of Cocytus";
	case "hot": return "Waters of Acheron";
	case "stench": return "Waters of Pyriphlegethon";
	case "cold": return "Waters of Lethe";
	case "spooky": return "Waters of Styx";
	}
	return "";
}

// True when visiting a tub of tubElement grants resistance to targetElem (#715).
boolean smmDCLTubCovers(string tubElement, string targetElem) {
	string low = targetElem.to_lower_case();
	if (low == "" || low == "physical") return false;
	foreach i, e in split_string(smmDCLTubResists(tubElement), "\\|")
		if (e == low) return true;
	return false;
}

// "A Sleaze Tub" -> "sleaze"; "" for anything else.
string smmDCLTubTitleElement(string title) {
	matcher m = create_matcher("(?i)\\b(Hot|Cold|Stench|Spooky|Sleaze) Tub\\b", title);
	return m.find() ? m.group(1).to_lower_case() : "";
}

// Conservative distance-scaled resistance bonus from an Elemental Tub (#715):
// +6 near center, scaling up to +22-25 on the outer rim (dist 770-875+).
int smmDCLTubEstResist(float distance) {
	return min(25, max(6, floor(max(0.0, distance) / 35.0)));
}

// Report only. RANDOM grants no resistances and is never a candidate.
boolean smmDCLHelletypeCovers(string cmd, string elem) {
	if (cmd == "PYROTECHNY") return elem == "cold" || elem == "spooky";
	if (cmd == "BOO") return elem == "cold" || elem == "sleaze";
	return cmd == "CRYOQUENCH" && (elem == "stench" || elem == "sleaze");
}

string smmDCLHelletypeEffectFor(string cmd) {
	if (cmd == "PYROTECHNY") return "Hot Stuff";
	if (cmd == "BOO") return "Enigmaphobia";
	if (cmd == "CRYOQUENCH") return "Cool Puzz";
	return "";
}

record SmmDCLTubPlan {
	string pos;
	string tubElement;
	string effectName;
	float distance;
	int estBonus;
	float netGain;
	int unlockedPiles;
	boolean isHelletype;
	string helletypeCmd;
};

// Elements allowed for combat: physical and hot by default (until other
// elements are measured in the Section 6.4 supervised probe).
boolean smmDCLElementOk(string elem) {
	string low = elem.to_lower_case();
	if (smmDCLElementGem(low) == "") return false;
	if (low != "physical" && smmDGet("_smm.crimbo.noElementalEpoch") == smmDEpoch()) return false;
	foreach i, allowed in split_string(smmDSetting("crimboElementalRooms").to_lower_case(), "\\|")
		if (allowed == low) return true;
	return false;
}

// True if room contains A or N letters (Anti-Angel / Nega-Cherub, Init: 10000
// round-0 jump) or is elemental, requiring full HP before combat (#370).
boolean smmDCLNeedsFullHp(string elem, string letters) {
	if (elem.to_lower_case() != "physical") return true;
	string low = letters.to_lower_case();
	return low.contains_text("a") || low.contains_text("n");
}

// Safe starting HP for Crimbo labyrinth rooms and towers: full HP when maxHp
// is small, capped on large aftercore outfits so outfit changes do not cast
// dozens of Cocoons. Elemental rooms hold at least crimboHotMaxHp (10,000) so
// entry HP stays consistent with the elemental max-HP gate.
int smmDCLStartHpTarget(string elem, int maxHp, int hotMaxHp, int hotStartHp, int hpFloor, boolean needsFull) {
	int base = max(hpFloor * 2, hotStartHp);
	int cap = needsFull ? max(base * 2, hpFloor * 4) : base;
	if (elem.to_lower_case() != "physical") cap = max(cap, hotMaxHp);
	return min(maxHp, cap);
}
int smmDCLStartHpTarget(int maxHp, int hotStartHp, int hpFloor, boolean needsFull) {
	return smmDCLStartHpTarget("physical", maxHp, 0, hotStartHp, hpFloor, needsFull);
}

// HP survivability gate for both crimbo.freekills and crimbo.labyrinth (#370):
// Elemental rooms require maxHp >= max(hotMaxHp, hotStartHp) and curHp >=
// smmDCLStartHpTarget (at least hotMaxHp on large outfits); A/N physical rooms
// require the bounded start target; all rooms require curHp > hpFloor.
boolean smmDCLHpSafe(string elem, int maxHp, int curHp, int hotMaxHp, int hotStartHp, int hpFloor, boolean needsFull) {
	if (curHp <= hpFloor || maxHp <= hpFloor) return false;
	if (elem.to_lower_case() != "physical") {
		if (maxHp < hotMaxHp || maxHp < hotStartHp) return false;
		if (curHp < hotStartHp) return false;
	}
	if (needsFull && curHp < smmDCLStartHpTarget(elem, maxHp, hotMaxHp, hotStartHp, hpFloor, true)) return false;
	return true;
}

string [int] smmDCLWords(string room) {
	string [int] words;
	if (!room.starts_with("The ")) return words;
	string [int] parts = split_string(room.substring(4), " ");
	if (count(parts) != 3) return words;
	foreach i, w in parts {
		if (w == "") { string [int] none; return none; }
		words[count(words)] = w;
	}
	return words;
}

// The place word picks the room item ("Prison" can also be a second word).
string smmDCLPlace(string room) {
	string [int] words = smmDCLWords(room);
	return count(words) == 3 ? words[2] : "";
}

SmmDCLRoom [int] smmDCLParseRooms(string text) {
	SmmDCLRoom [int] rooms;
	foreach i, entry in split_string(text, ";") {
		string [int] parts = split_string(entry, "\\|");
		if (count(parts) < 2) continue;
		SmmDCLRoom room;
		room.pos = parts[0].replace_string(" ", "").to_string();
		room.name = parts[1].to_string();
		while (room.name.starts_with(" ")) room.name = room.name.substring(1);
		while (room.name.ends_with(" ")) room.name = room.name.substring(0, length(room.name) - 1);
		room.element = count(parts) > 2 ? parts[2].to_lower_case().replace_string(" ", "").to_string() : "";
		// the element is required: a room with none could be hot and skip the hot-room HP checks
		if (!smmDCLElementOk(room.element) || !smmDCLPosOk(room.pos) || smmDCLPlace(room.name) == "") continue; // "The W1 W2 Place", three words
		rooms[count(rooms)] = room;
	}
	return rooms;
}

string smmDCLFormatRooms(SmmDCLRoom [int] rooms) {
	buffer out;
	foreach i, room in rooms {
		if (length(out) > 0) out.append(";");
		out.append(room.pos + "|" + room.name + "|" + room.element);
	}
	return out.to_string();
}

string [int] smmDCLParseVeins(string text) {
	string [int] veins;
	foreach i, entry in split_string(text, ";") {
		string pos = entry.replace_string(" ", "").to_string();
		if (smmDCLPosOk(pos)) veins[count(veins)] = pos;
	}
	return veins;
}

string smmDCLFormatVeins(string [int] veins) {
	buffer out;
	foreach i, pos in veins {
		if (length(out) > 0) out.append(";");
		out.append(pos);
	}
	return out.to_string();
}

// "The Bestial Sacrifice Quarry" -> "Bestial", "Sacrifice", "Quarry"; an
// empty map when the name is not "The" and three words.

// Monsters whose names start with T, Q or U dropped every gem on 16 Dec; a
// room has one monster per word's first letter.
int smmDCLGemMonsters(string room) {
	int n = 0;
	foreach i, w in smmDCLWords(room) {
		string first = w.char_at(0).to_upper_case();
		if (first == "T" || first == "Q" || first == "U") n += 1;
	}
	return n;
}

// Single non-T/Q/U letter in a 2-letter matching room (lowercase), or "" otherwise (#715).
string smmDCLNonGemLetter(string room) {
	string [int] words = smmDCLWords(room);
	if (count(words) != 3) return "";
	int gemCount = 0;
	string other = "";
	foreach i, w in words {
		string first = w.char_at(0).to_upper_case();
		if (first == "T" || first == "Q" || first == "U") gemCount += 1;
		else other = first.to_lower_case();
	}
	return gemCount == 2 ? other : "";
}

// Euclidean distance from (0,0) for a "X,Y" coordinate (#715).
float smmDCLPosDistance(string pos) {
	string [int] parts = split_string(pos, ",");
	if (count(parts) != 2 || !parts[0].is_integer() || !parts[1].is_integer()) return 0.0;
	float x = parts[0].to_int().to_float();
	float y = parts[1].to_int().to_float();
	return square_root(x * x + y * y);
}

// Only physical and hot rooms are fought in: the others' damage is unmeasured.

float smmDCLRate(int drops, int fights) {
	return (max(0, drops) + 2.0) / (max(0, fights) + 12.0);
}

// Legacy Beta(1, 2000) prior retained for backward-compatible tests.
float smmDCLPickaxeTerm(int finds, int fights, float pickaxeValue) {
	float raw = (max(0, finds) + 1.0) / (max(0, fights) + kSmmDCLPickaxePriorFights) * max(0.0, pickaxeValue);
	return fights >= 1000 ? raw : min(raw, kSmmDCLPickaxeEvCap);
}

// Spaded Crimbonium pickaxe pity EV (#715): estimate of 300 + (20 * n) combats
// where n = pickaxes dropped this Crimbo. When n < 0 (unknown), uses a safe
// fallback divisor (500 combats) capped at kSmmDCLPickaxeUnknownCap (4,500).
float smmDCLPickaxePityTerm(int pickaxesDropped, float pickaxeValue) {
	float val = max(0.0, pickaxeValue);
	if (val <= 0.0) return 0.0;
	if (pickaxesDropped < 0) return min(val / kSmmDCLPickaxeUnknownFights, kSmmDCLPickaxeUnknownCap);
	return val / (300.0 + 20.0 * pickaxesDropped);
}

// Distance-scaled bolded gem drop rate (#715):
// 0.49 near (0,0) -> conservatively ~0.94 at (435,-589) (spaded 95.44% over 856 fights)
// -> 0.95 at dist 750 -> capped at 0.98 at dist >= 850.
float smmDCLGemDropRate(float distance) {
	float d = max(0.0, distance);
	if (d <= 0.0) return 0.49;
	if (d <= 750.0) return 0.49 + (d / 750.0) * 0.46;
	return min(0.98, 0.95 + ((d - 750.0) / 100.0) * 0.03);
}

// Expected gems per fight in a room at distance d, with optional 1-banish on a
// 2-T/Q/U room (turning 2/3 into 2/2 = 100% bolded fights, #715).
float smmDCLRoomExpectedGems(int gemMonsters, float distance, boolean useBanish) {
	int gm = max(0, min(3, gemMonsters));
	boolean banishActive = useBanish && gm == 2;
	float frac = banishActive ? 1.0 : (gm / 3.0);
	return frac * smmDCLGemDropRate(distance);
}

// Closed-form EV equations for POIs and rooms (#370):
// Cold-start priors: E_gem(d) >= 0.49 (Day 2 baseline, non-decreasing with d).
float smmDCLVeinValue(float expectedGems, float gemValue) {
	return max(0.0, expectedGems) * max(0.0, gemValue);
}
float smmDCLPileValue(float expectedGems, float gemValue, float hpCost, float buffCost) {
	return max(0.0, expectedGems) * max(0.0, gemValue) - max(0.0, hpCost) - max(0.0, buffCost);
}
int smmDCLPileRequiredRes(float distance, int pageRequired) {
	if (pageRequired > 0) return pageRequired;
	return ceil(max(0.0, distance) / 20.0).to_int();
}
float smmDCLMoundValue(float expectedMeat, float meatDropMod, boolean scalesWithMeat) {
	return max(0.0, expectedMeat) * (scalesWithMeat ? (1.0 + max(0.0, meatDropMod) / 100.0) : 1.0);
}
float smmDCLSoberValue(float expectedGems, float gemValue, float boozeCost) {
	return max(0.0, expectedGems) * max(0.0, gemValue) - max(0.0, boozeCost);
}

// Room value per fight (#370, #715): room item + distance-scaled gems (with
// optional 1-banish for 2-T/Q/U rooms) + pickaxe pity EV - heal - amortized banish cost.
float smmDCLRoomValue(float rate, float itemValue, int gemMonsters, float gemValue, float pickaxeTerm, float healCost, float distance, boolean useBanish, float banishCostPerFight) {
	float expGems = smmDCLRoomExpectedGems(gemMonsters, distance, useBanish);
	return rate * max(0.0, itemValue) + expGems * max(0.0, gemValue) + pickaxeTerm - max(0.0, healCost) - (useBanish ? max(0.0, banishCostPerFight) : 0.0);
}
float smmDCLRoomValue(float rate, float itemValue, int gemMonsters, float gemValue, float pickaxeTerm, float healCost, float distance) {
	return smmDCLRoomValue(rate, itemValue, gemMonsters, gemValue, pickaxeTerm, healCost, distance, false, 0.0);
}
float smmDCLRoomValue(float rate, float itemValue, int gemMonsters, float gemValue, float pickaxeTerm, float healCost) {
	return smmDCLRoomValue(rate, itemValue, gemMonsters, gemValue, pickaxeTerm, healCost, 0.0, false, 0.0);
}

// Choose the next available bounded banisher for a 2-letter room (#715):
// free banishers first (Feel Hatred -> Snokebomb -> Reflex Hammer), then
// spare pamphlet of banishing only when expectedGain > pamphletPrice.
string smmDCLNextBanisher(boolean hasFeelHatred, int feelHatredUsed, boolean hasSnokebomb, int snokebombUsed,
		boolean hasReflexHammer, int reflexHammerUsed, int sparePamphlets, int pamphletPrice,
		float expectedGain, int banishesUsedToday, int maxBanishesPerDay) {
	if (maxBanishesPerDay <= 0 || banishesUsedToday >= maxBanishesPerDay || expectedGain <= 0.0) return "";
	if (hasFeelHatred && feelHatredUsed < 3) return "Feel Hatred";
	if (hasSnokebomb && snokebombUsed < 3) return "Snokebomb";
	if (hasReflexHammer && reflexHammerUsed < 3) return "Reflex Hammer";
	if (sparePamphlets > 0 && pamphletPrice >= 0 && expectedGain > pamphletPrice.to_float()) return "pamphlet of banishing";
	return "";
}

// Passive combat familiar for Hell (#715): +item does nothing on after-combat
// Hell zone drops, so prioritize adventure-generating passives.
string smmDCLPickCombatFamiliar(boolean hasGnome, boolean hasKgnee, boolean hasRiftlet) {
	if (hasGnome && hasKgnee) return "Reagnimated Gnome";
	if (hasRiftlet) return "Temporal Riftlet";
	if (hasGnome) return "Reagnimated Gnome";
	return "";
}

// Passive combat maximizer spec for Hell (#715): replaces useless `item drop`
// with `familiar weight` and weighted `bonus <item>` passives (< 1000) so
// `1000 <elem> resistance 3 max` always wins slots in elemental rooms, while
// keeping hard `+equip` strictly for mandatory operational slots (locket,
// free-kill/banish gear, Drunkula's wineglass).
string smmDCLCombatMaxSpec(string elem, boolean forFreeKill, boolean forLocket, string fkSource,
		boolean shackleSafe, boolean hasThumbRing, boolean hasPantsgiving, boolean hasDesignerSweatpants,
		boolean hasDartHolster, boolean redReady, boolean hasLuckyGoldRing, boolean hasCheengs,
		boolean hasScreeges, boolean hasBuddyBjorn, boolean hasCrownOfThrones, boolean overdrunkWineglass,
		boolean lockGnomeKgnee, boolean wantBatWings, boolean hasPetasus) {
	buffer spec;
	spec.append("familiar weight");
	if (elem != "" && elem.to_lower_case() != "physical")
		spec.append(", 1000 " + elem.to_lower_case() + " resistance 3 max");
	if (forFreeKill)
		spec.append(", -equip Kramco Sausage-o-Matic&trade;, -equip cursed magnifying glass, -equip \"I Voted!\" sticker, -equip June cleaver");
	if (!shackleSafe)
		spec.append(", -equip familiar shackle");
	// Mandatory operational slots only (hard +equip).
	if (forLocket) spec.append(", +equip combat lover's locket");
	if (fkSource == "Chest X-Ray" || fkSource == "Reflex Hammer") spec.append(", +equip Lil' Doctor&trade; bag");
	else if (fkSource == "Assert Your Authority") spec.append(", +equip Sheriff pistol, +equip Sheriff badge, +equip Sheriff moustache");
	else if (fkSource == "Fire the Jokester's Gun") spec.append(", +equip The Jokester's gun");
	if (overdrunkWineglass) spec.append(", +equip Drunkula's wineglass");
	// Optional after-combat passives weighted strictly below 1000 so elemental
	// resistance always takes precedence in elemental rooms.
	if (!forFreeKill && wantBatWings) spec.append(", 600 bonus bat wings");
	if (lockGnomeKgnee) spec.append(", 500 bonus gnomish housemaid's kgnee");
	if (hasThumbRing) spec.append(", 500 bonus mafia thumb ring");
	if (!forFreeKill && hasPetasus) spec.append(", 480 bonus pegasus petasus");
	if (hasDartHolster && redReady) spec.append(", 450 bonus Everfull Dart Holster");
	if (hasLuckyGoldRing) spec.append(", 350 bonus Lucky Gold Ring");
	if (hasPantsgiving) spec.append(", 300 bonus Pantsgiving");
	if (hasDesignerSweatpants) spec.append(", 250 bonus Designer Sweatpants");
	if (hasBuddyBjorn) spec.append(", 250 bonus Buddy Bjorn");
	if (hasCrownOfThrones) spec.append(", 250 bonus Crown of Thrones");
	if (hasCheengs) spec.append(", 220 bonus Mr. Cheeng's spectacles");
	if (hasScreeges) spec.append(", 180 bonus Mr. Screege's spectacles");
	spec.append(", -tie");
	return spec.to_string();
}
string smmDCLCombatMaxSpec(string elem, boolean forFreeKill, boolean forLocket, string fkSource,
		boolean shackleSafe, boolean hasThumbRing, boolean hasPantsgiving, boolean hasDesignerSweatpants,
		boolean hasDartHolster, boolean redReady, boolean hasLuckyGoldRing, boolean hasCheengs,
		boolean hasScreeges, boolean hasBuddyBjorn, boolean hasCrownOfThrones, boolean overdrunkWineglass,
		boolean lockGnomeKgnee, boolean wantBatWings) {
	return smmDCLCombatMaxSpec(elem, forFreeKill, forLocket, fkSource, shackleSafe, hasThumbRing, hasPantsgiving,
		hasDesignerSweatpants, hasDartHolster, redReady, hasLuckyGoldRing, hasCheengs, hasScreeges,
		hasBuddyBjorn, hasCrownOfThrones, overdrunkWineglass, lockGnomeKgnee, wantBatWings, false);
}
string smmDCLCombatMaxSpec(string elem, boolean forFreeKill, boolean forLocket, string fkSource,
		boolean shackleSafe, boolean hasThumbRing, boolean hasPantsgiving, boolean hasDesignerSweatpants,
		boolean hasDartHolster, boolean redReady, boolean hasLuckyGoldRing, boolean hasCheengs,
		boolean hasScreeges, boolean hasBuddyBjorn, boolean hasCrownOfThrones, boolean overdrunkWineglass,
		boolean lockGnomeKgnee) {
	return smmDCLCombatMaxSpec(elem, forFreeKill, forLocket, fkSource, shackleSafe, hasThumbRing, hasPantsgiving,
		hasDesignerSweatpants, hasDartHolster, redReady, hasLuckyGoldRing, hasCheengs, hasScreeges,
		hasBuddyBjorn, hasCrownOfThrones, overdrunkWineglass, lockGnomeKgnee, false);
}
string smmDCLCombatMaxSpec(string elem, boolean forFreeKill, boolean forLocket, string fkSource,
		boolean shackleSafe, boolean hasThumbRing, boolean hasPantsgiving, boolean hasDesignerSweatpants,
		boolean hasDartHolster, boolean redReady, boolean hasLuckyGoldRing, boolean hasCheengs,
		boolean hasScreeges, boolean hasBuddyBjorn, boolean hasCrownOfThrones, boolean overdrunkWineglass) {
	return smmDCLCombatMaxSpec(elem, forFreeKill, forLocket, fkSource, shackleSafe, hasThumbRing, hasPantsgiving,
		hasDesignerSweatpants, hasDartHolster, redReady, hasLuckyGoldRing, hasCheengs, hasScreeges,
		hasBuddyBjorn, hasCrownOfThrones, overdrunkWineglass, false, false);
}

// Expected probability of meeting a missing locket monster in a 3-letter room
// (correctly weights repeated letters like "ttq": 1/3 per missing slot).
float smmDCLLocketRoomScore(string letters, string missingLetters) {
	if (length(letters) != 3 || missingLetters == "") return 0.0;
	int hits = 0;
	for i from 0 to 2
		if (missingLetters.contains_text(letters.char_at(i).to_lower_case())) hits += 1;
	return hits / 3.0;
}

// Free-kill opportunity-cost gate: post-locket free kill only iff Crimbo EV
// beats garbo baseline; owned shadow brick (usesBrick=true) requires a
// positive live quote and EV > max(baseline, brickPrice) (#370).
boolean smmDCLFreeKillWorth(boolean forLocket, float crimboEv, float garboBaseline, boolean usesBrick, int brickPrice) {
	if (usesBrick && brickPrice <= 0) return false;
	if (forLocket) return !usesBrick || brickPrice < garboBaseline || crimboEv > max(garboBaseline, brickPrice.to_float());
	if (crimboEv <= garboBaseline) return false;
	return !usesBrick || crimboEv > max(garboBaseline, brickPrice.to_float());
}

// Realized-yield drift circuit breaker: trip if over >= 20 paid fights,
// non-jackpot realized value is under 60% of modelled non-jackpot EV.
boolean smmDCLYieldDriftTripped(int fights, float sumRealized, float sumExpected) {
	return fights >= 20 && sumExpected > 0 && sumRealized < 0.60 * sumExpected;
}

// #432: one 20-fight window under 60% happens by chance (room items drop at
// 10-30%: at 20%, 2 or fewer drops in 20 fights is about one window in five),
// so the breaker trips only when two consecutive, disjoint windows both fall
// short (about one in 25 per check at that rate; checked before each fight,
// so a long room day still sees more than that).
boolean smmDCLDriftTwoWindowsTripped(float olderRealized, float olderExpected, float newerRealized, float newerExpected) {
	return smmDCLYieldDriftTripped(20, olderRealized, olderExpected) && smmDCLYieldDriftTripped(20, newerRealized, newerExpected);
}

// Dedicated free-kill macro validator: allowlists ONLY replica bat-oomerang
// and shadow brick as combat items while banning abort and all other items.
boolean smmDCLFreeKillMacroOk(string macro) {
	if (create_matcher("(?i)\\babort\\b", macro).find()) return false;
	matcher items = create_matcher("(?i)(?:^|[;\\n\\r])\\s*(?:use|item)\\s+([^;\\n\\r]+)", macro);
	while (items.find()) {
		string what = items.group(1).to_lower_case();
		while (what.starts_with(" ")) what = what.substring(1);
		while (what.ends_with(" ")) what = what.substring(0, length(what) - 1);
		if (what != "replica bat-oomerang" && what != "shadow brick") return false;
	}
	return true;
}

// A room's fights a day: what the Museum still needs plus a day's sales, at
// the room's drop rate.
int smmDCLRoomCap(int museumGap, int salesCap, float rate) {
	if (rate <= 0) return 0;
	return ((max(0, museumGap) + max(0, salesCap)) / rate).to_int();
}

// Adventures garbo leaves for the labyrinth, on top of garboLeaveTurns:
// none unless the task is pending, the trial is on, it has not stopped and
// there are coordinates; then up to the day's cap less what was spent,
// keeping garboTurns for garbo's own work.
int smmDCGarboLeave(boolean pending, boolean trialYes, boolean stopped, int coords, int adventures, int leaveTurns, int garboTurns, int spentToday, int cap) {
	if (!pending || !trialYes || stopped || coords <= 0) return 0;
	return max(0, min(max(0, cap) - max(0, spentToday), adventures - max(0, leaveTurns) - max(0, garboTurns)));
}

// Adventures crimbo.labyrinth may spend now.
// The reservation shrinks as it is used: turns spent since garbo was asked
// (spentAtLeave) come off what it left.
int smmDCLBudget(int leave, int cap, int spentToday, int adventures, int leaveTurns, int spentAtLeave) {
	int sinceLeave = max(0, spentToday - max(0, spentAtLeave));
	return max(0, min(min(max(0, leave) - sinceLeave, max(0, cap) - max(0, spentToday)), adventures - max(0, leaveTurns)));
}

// Why no labyrinth turns now, "" when there are.
string smmDCLBlock(boolean known, string trial, string stop, int rooms, int veins, int budget) {
	if (!known) return "this KoLmafia does not know the Endless Hell Labyrinth (update it)";
	if (trial != "true") return trial == "" ? "ask.crimbo has not said yes to labyrinth turns today" : "no labyrinth turns today (ask.crimbo answer: no)";
	if (stop != "") return "stopped today: " + stop;
	if (rooms + veins <= 0) return "no coordinates: set smm.daily.crimboRooms or smm.daily.crimboVeins";
	if (budget <= 0) return "no labyrinth turns left today";
	return "";
}

// The default macro: no abort lines, so a fight that goes wrong ends the
// macro with the fight open and this script stops softly.
// No in-fight healing: Cannelloni Cocoon is a noncombat skill, so every fight
// starts healed instead (full HP in a hot room).
string smmDCLDefaultMacro() {
	return "if hasskill Sing Along;skill Sing Along;endif;"
		+ "while !pastround 25;"
		+ "if hasskill Saucegeyser;skill Saucegeyser;endif;"
		+ "if !hasskill Saucegeyser;attack;endif;"
		+ "endwhile;";
}

// A macro that throws an item is not used: Crimbo items are Museum stock.
boolean smmDCLMacroOk(string macro) {
	return !create_matcher("(?i)(^|[;\\n\\r])\\s*(use|item)\\s", macro).find() && !create_matcher("(?i)\\babort\\b", macro).find();
}

// What a won fight page shows.
boolean smmDCLWon(string page) { return page.contains_text("WINWINWIN"); }

// Items a page says were acquired: "You acquire an item: <b>X</b>",
// "You acquire <b>3 Xs</b>" (KoL's plural) and "You acquire X (3)" (the
// session log). Effects and intrinsics are not items. A plural name is
// turned back into the item's name when KoLmafia knows the item.
int [string] smmDCLAcquired(string page) {
	int [string] got;
	matcher m = create_matcher("You acquire (?!an effect|an intrinsic)(?:an item: )?(?:<b>)?(?:([0-9,]+) )?([^<(\\r\\n\\t]+?)(?:</b>)?(?: \\(([0-9,]+)\\))?\\s*(?:<|\\r?\\n|$)", page);
	while (m.find()) {
		string name = m.group(2);
		string count = m.group(3) != "" ? m.group(3) : m.group(1);
		int n = count == "" ? 1 : count.replace_string(",", "").to_string().to_int();
		if (m.group(1) != "") {
			item it = to_item(name, n);
			if (it != $item[none]) name = it.name;
		}
		got[name] += n;
	}
	return got;
}

// ---------------------------------------------------------------------------
// The game reads

location smmDCLLocation() {
	location loc = "Endless Hell Labyrinth".to_location();
	return loc != $location[none] && loc.to_string() == "Endless Hell Labyrinth" ? loc : $location[none];
}

SmmDCLPlace [string] smmDCLPlacesCache;
SmmDCLPlace [string] smmDCLPlaces() {
	if (count(smmDCLPlacesCache) == 0) file_to_map(kSmmDCLRoomsFile, smmDCLPlacesCache);
	return smmDCLPlacesCache;
}
string smmDCLPlaceKey(string place) {
	SmmDCLPlace [string] places = smmDCLPlaces();
	if (places contains place) return place;
	string low = place.to_lower_case();
	foreach key in places
		if (key.to_lower_case() == low) return key;
	return place;
}

SmmDCLTurn [string] smmDCLLog;
boolean smmDCLLogRead;
boolean smmDCLLogDamaged;
// Rows of different historical widths are valid. A duplicate key is not:
// file_to_map would silently collapse two visits before the next write.
boolean smmDCLUniqueTurns(string wire) {
	boolean [string] seen;
	foreach i, line in split_string(wire, "\\r?\\n") {
		if (line == "" || line.starts_with("#")) continue;
		int tab = index_of(line, "\t");
		if (tab <= 0) return false;
		string key = substring(line, 0, tab);
		if (seen contains key) return false;
		seen[key] = true;
	}
	return true;
}
void smmDCLReadLog() {
	if (smmDCLLogRead) return;
	string raw = file_to_buffer(kSmmDCLLogFile).to_string();
	smmDCLLoadedWire[kSmmDCLLogFile] = raw;
	smmDCLLogDamaged = !smmDCLUniqueTurns(raw) || (!file_to_map(kSmmDCLLogFile, smmDCLLog) && raw != "")
		|| !smmDCLHasHistory(kSmmDCLLogFile, smmDCLLog);
	smmDCLLogRead = true;
}
void smmDCLStop(string why, boolean problem);
// A log key not yet used: base, else base|2, base|3, ... (two zero-turn
// visits of one position, a shortfall and its boosted retry, both kept).
string smmDCLFreeKeyFrom(SmmDCLTurn [string] log, string base) {
	if (!(log contains base)) return base;
	int n = 2;
	while (log contains (base + "|" + n)) n += 1;
	return base + "|" + n;
}
SmmDCLVisit [string] smmDCLActions;
int [string] smmDCLObservedTurns;
string smmDCLActionId;
string smmDCLActionError;
boolean smmDCLActionReady;
string smmDCLHostTask;

void smmDCLMeasurements(string player, SmmDCLVisit [string] visits, SmmDCLTurn [string] log, int [string] costs) {
	foreach id, a in visits if (id.contains_text(":" + player + "|") && smmDCLRecoverFrom(id, a, log) == "ok")
		costs[a.legacyKey] = a.turns;
}

// Only the exclusive run owner writes. A missing file after an earlier
// successful write is different from a new player with no recorded actions.
boolean smmDCLLoadActions(boolean recover) {
	if (smmDCLActionReady) return smmDCLActionError == "";
	if (smmDTestMode) return true;
	smmDCLActionError = "";
	clear(smmDCLActions);
	clear(smmDCLObservedTurns);
	smmDCLReadLog();
	if (smmDCLLogDamaged) { smmDCLActionError = "turn ledger unreadable"; return false; }
	string file = smmDCLActionFile(my_id());
	boolean loaded = smmDCLReadActions(file, smmDCLActions);
	int previous = smmDGet("smm.crimbo.actionCount").to_int();
	if (!loaded || previous > count(smmDCLActions))
		smmDCLActionError = "missing or unreadable companion";
	// Retain individually verified costs even if another visit blocks recovery.
	if (loaded) smmDCLMeasurements(my_id(), smmDCLActions, smmDCLLog, smmDCLObservedTurns);
	boolean [string] linked;
	boolean [int] sequences;
	foreach id, a in smmDCLActions {
		if (smmDCLActionError != "") break;
		string how = smmDCLRecoverFrom(id, a, smmDCLLog);
		int seq = substring(id, index_of(id, "|") + 1).to_int();
		if (!id.contains_text(":" + my_id() + "|") || (linked contains a.legacyKey)
			|| seq <= 0 || seq > count(smmDCLActions) || (sequences contains seq)) how = "invalid link";
		sequences[seq] = true;
		if (how != "ok" && !(recover && (how == "restore" || how == "finish"))) {
			smmDCLActionError = how + " action " + id;
			break;
		}
		linked[a.legacyKey] = true;
	}
	// Validate every link first. A later conflict must not let us rewrite the file.
	if (smmDCLActionError == "") foreach id, a in smmDCLActions {
		if (a.state == "result" && !smmDCLCommitResult(file, kSmmDCLLogFile, smmDCLActions, id, smmDCLLog)) {
			smmDCLActionError = "could not recover action " + id;
			break;
		}
		smmDCLObservedTurns[a.legacyKey] = a.turns;
	}
	// A read-only report must not consume the next writer’s recovery opportunity.
	smmDCLActionReady = recover || smmDCLActionError == "";
	return smmDCLActionError == "";
}

boolean smmDCLHoldAction(string reason) {
	smmDCLActionError = reason;
	string detail = reason + ". Reconcile the action and turns files before resuming.";
	print("SMM_DAILY_ALERT crimbo.action: " + detail, "red");
	smmDCLStop(detail, false);
	return false;
}

boolean smmDCLBeginAction(string phase, string source, string pos, float price, string model,
		float expected, float alternative, string effectName) {
	if (smmDTestMode) return true;
	if (!smmDCLLoadActions(true)) return smmDCLHoldAction(smmDCLActionError);
	if (smmDCLActionId != "") return smmDCLHoldAction("unfinished action " + smmDCLActionId);
	int seq = count(smmDCLActions) + 1;
	string id = smmDEpoch() + "|" + seq;
	if (smmDCLActions contains id) return smmDCLHoldAction("duplicate action " + id);
	SmmDCLVisit a;
	a.version = 1;
	a.state = "intent";
	a.phase = smmDCLHostTask == "" ? phase : smmDCLHostTask;
	a.source = source;
	a.pos = pos;
	a.turnBefore = my_turncount();
	a.advBefore = my_adventures();
	a.effectName = effectName;
	if (effectName != "" && effectName.to_effect() != $effect[none]) a.durationBefore = have_effect(effectName.to_effect());
	a.unitPrice = price;
	a.model = model;
	a.expected = expected;
	a.alternative = alternative;
	smmDCLActionId = id;
	smmDCLActions[id] = a;
	if (!smmDCLPersistActions(smmDCLActionFile(my_id()), smmDCLActions, id))
		return smmDCLHoldAction("could not verify intent " + id);
	smmDSet("smm.crimbo.actionCount", seq.to_string());
	return true;
}

void smmDCLWrite(string base, SmmDCLTurn turn) {
	if (smmDTestMode) return;
	string id = smmDCLActionId;
	if (turn.kind == "dead") {
		if (!smmDCLLoadActions(true) || smmDCLActionId != "") return;
		if (!(smmDCLLog contains base) && !smmDCLPersistTurn(kSmmDCLLogFile, smmDCLLog, base, turn))
			smmDCLHoldAction("could not verify dead marker");
		return;
	}
	if (id == "" || !(smmDCLActions contains id)) { smmDCLHoldAction("missing action intent"); return; }
	SmmDCLVisit a = smmDCLActions[id];
	if (a.state != "intent" || a.pos != turn.pos || !id.starts_with(smmDEpoch() + "|")) {
		smmDCLHoldAction("intent mismatch " + id);
		return;
	}
	a.legacyKey = smmDCLFreeKeyFrom(smmDCLLog, base);
	a.turns = my_turncount() - a.turnBefore;
	a.adventures = a.advBefore - my_adventures();
	if (a.effectName != "" && a.effectName.to_effect() != $effect[none]) a.durationAfter = have_effect(a.effectName.to_effect());
	a.row = turn;
	a.state = "result";
	smmDCLActions[id] = a;
	string file = smmDCLActionFile(my_id());
	if (!smmDCLPersistActions(file, smmDCLActions, id)
		|| !smmDCLCommitResult(file, kSmmDCLLogFile, smmDCLActions, id, smmDCLLog)) {
		smmDCLHoldAction("could not verify result " + id);
		return;
	}
	smmDCLObservedTurns[a.legacyKey] = a.turns;
	smmDCLActionId = "";
}

void smmDCLWriteFree(string base, SmmDCLTurn turn) { smmDCLWrite(base, turn); }

// Pooled fights and drops per place word (the 16 Dec prior plus the log), and
// pooled pickaxe finds counted from the trial on (the log only).
int [string] smmDCLFights;
int [string] smmDCLDrops;
int smmDCLAllFights;
int smmDCLPickaxes;
void smmDCLPool() {
	clear(smmDCLFights);
	clear(smmDCLDrops);
	smmDCLAllFights = 0;
	smmDCLPickaxes = 0;
	SmmDCLPlace [string] places = smmDCLPlaces();
	foreach place, p in places {
		smmDCLFights[place] = p.fights;
		smmDCLDrops[place] = p.drops;
	}
	smmDCLReadLog();
	foreach key, turn in smmDCLLog {
		if (turn.kind == "freekill") {
			if (turn.items.contains_text("Crimbonium pickaxe:")) smmDCLPickaxes += 1;
			continue;
		}
		if (turn.kind != "fight") continue;
		string place = smmDCLPlaceKey(smmDCLPlace(turn.room));
		smmDCLFights[place] += 1;
		smmDCLAllFights += 1;
		if (places contains place && turn.items.contains_text(places[place].item + ":")) smmDCLDrops[place] += 1;
		if (turn.items.contains_text("Crimbonium pickaxe:")) smmDCLPickaxes += 1;
	}
}

float [string] smmDCLGemValues;

// Labyrinth-only item/gem valuation (Workstream A.1): uses bait-robust weighted
// median inside its own cache, leaving smmDCValue() / crimbo.store untouched.
float [item] smmDCLItemValues;
float smmDCLItemValue(item it) {
	if (it == $item[none] || !it.tradeable) return 0.0;
	if (smmDCLItemValues contains it) return smmDCLItemValues[it];
	string resp = smmPricegunResponse(it);
	boolean skipMemo = smmPricegunSkipMemo();
	float v = smmDCLabyrinthRuleValue(resp, it.to_int(), autosell_price(it), mall_price(it));
	if (!skipMemo) smmDCLItemValues[it] = v;
	return v;
}
float smmDCLGemValue(string elem) {
	string key = elem.to_lower_case();
	if (smmDCLGemValues contains key) return smmDCLGemValues[key];
	string gemName = smmDCLElementGem(key);
	if (gemName == "") return 0.0;
	item it = smmDCItem(gemName);
	if (it == $item[none] || !it.tradeable) return 0.0;
	float v = smmDCLItemValue(it);
	if (!smmPricegunSkipMemo()) smmDCLGemValues[key] = v;
	return v;
}

// Non-fetching cached gem value for diet curve generation.
float smmDCLGemValueCachedOnly(string elem) {
	string key = elem.to_lower_case();
	if (smmDCLGemValues contains key) return smmDCLGemValues[key];
	string gemName = smmDCLElementGem(key);
	if (gemName == "") return 0.0;
	item it = smmDCItem(gemName);
	if (it == $item[none] || !it.tradeable) return 0.0;
	string resp = smmPricegunCachedResponse(it);
	if (resp == "") return 0.0;
	return smmDCLabyrinthRuleValue(resp, it.to_int(), autosell_price(it), historical_price(it));
}

string smmDCLGemNameToElement(string itemName) {
	if (itemName == "Hell diamond") return "physical";
	if (itemName == "Hell ruby") return "hot";
	if (itemName == "Hell sapphire") return "cold";
	if (itemName == "Hell emerald") return "stench";
	if (itemName == "Hell hematite") return "spooky";
	if (itemName == "Hell amethyst") return "sleaze";
	return "";
}

// Giant Vein prior (plan v5 2.1, #471): 620 gems, the mean of the nine takes on
// record (a vein pays 1,000 to its first looter, then 900 ... 100). The flat
// 700 before it is kept behind crimboGiantNewest = false.
boolean smmDCLGiantNewOn() { return smmDSettingBool("crimboGiantNewest"); }
float smmDCLGiantVeinGemsFrom(boolean newRule) { return newRule ? 620.0 : 700.0; }
float smmDCLGiantVeinGems() { return smmDCLGiantVeinGemsFrom(smmDCLGiantNewOn()); }
// The day's Giant Vein tries end on a take, on a turn spent, or (new rule) on
// the page saying today's bonanza is used. An emptied vein opens no choice and
// costs no turn: up to 150 of those are passed over, where three ended the
// day's tries before (22 Dec: three empty coordinates and no take).
boolean smmDCLBonanzaUsedPage(string page) { return create_matcher("(?i)already experienced a bonanza", page).find(); }
int smmDCLGiantMissLimitFrom(boolean newRule) { return newRule ? 150 : 3; }
boolean smmDCLGiantTriedFrom(boolean newRule, boolean took, boolean openedNotShort, boolean turnSpent, boolean bonanzaUsed) {
	return took || turnSpent || (newRule ? bonanzaUsed : openedNotShort);
}
boolean smmDCLGiantDoneFrom(boolean newRule, boolean tried, int misses) { return tried || misses >= smmDCLGiantMissLimitFrom(newRule); }

// Plan v5 2.1 (#471): each Giant Vein's first-seen game day ("yyyyMMdd"), its
// map row's signature and its misses, by position, in
// data/smm-crimbo26-giant-seen.txt. A row whose signature changes, or that the
// feed marks spent, is forgotten and stamped again when it next appears; a
// position that drops off the map is pruned.
// Misses (#504 review): misses counts the game days a visit found the row
// empty and missDay is the last of them. One miss leaves the row out for the
// rest of that game day only (an empty or garbled page can be transient); a
// miss on a second day sets missed, which leaves it out until the row changes.
// sharedStale: the feed's spentshared already listed the position on the
// load before this row appeared, so that listing is an earlier vein's (a
// respawn; the list only grows within a day). A new vein that is listed only
// from the load it first appears on was emptied by others in between, and is
// not stale. The mark clears once a load shows the position out of the list.
// A file written before these fields loads them as 0 / "" / false.
record SmmDCLGiantSeen { string day; string sig; boolean missed; int misses; string missDay; boolean sharedStale; };
string kSmmDCLGiantSeenFile = "smm-crimbo26-giant-seen.txt";
SmmDCLGiantSeen [string] smmDCLGiantSeenMap;
boolean smmDCLGiantSeenLoaded;
int smmDCLDayNumber(string day) { return length(day) == 8 && day.is_integer() ? round(date_to_timestamp("yyyyMMdd", day) / 86400000.0) : -1; }
string smmDCLDayBefore(string day) { return smmDCLDayNumber(day) < 0 ? "" : timestamp_to_date(date_to_timestamp("yyyyMMdd", day) - 43200000, "yyyyMMdd"); }
int smmDCLDayAgeFrom(string stamp, string today) { return smmDCLDayNumber(today) < 0 || smmDCLDayNumber(stamp) < 0 ? -1 : round((date_to_timestamp("yyyyMMdd", today) - date_to_timestamp("yyyyMMdd", stamp)) / 86400000.0); }
// A row from before the two-miss rule (missed set, no miss count) counts as one
// miss on no particular day: it is tried again, and a second miss keeps it out.
void smmDCLGiantSeenNormalizeFrom(SmmDCLGiantSeen [string] seen) {
	foreach pos, g in seen if (g.missed && g.misses <= 0) { seen[pos].misses = 1; seen[pos].missed = false; }
}
SmmDCLGiantSeen [string] smmDCLGiantSeenNow() {
	if (!smmDCLGiantSeenLoaded && !smmDTestMode) { file_to_map(kSmmDCLGiantSeenFile, smmDCLGiantSeenMap); smmDCLGiantSeenNormalizeFrom(smmDCLGiantSeenMap); }
	smmDCLGiantSeenLoaded = true;
	return smmDCLGiantSeenMap;
}
void smmDCLSaveGiantSeen() { if (!smmDTestMode && !smmDReadOnly) map_to_file(smmDCLGiantSeenMap, kSmmDCLGiantSeenFile); }
// Order within an element: stamped today +4, yesterday +2, then farthest first
// (distance / 1000 stays under 1); a pile sorts nearest first.
float smmDCLGiantOrderKeyFrom(string stamp, string today, float distance) {
	int age = smmDCLDayAgeFrom(stamp, today);
	return (age == 0 ? 4.0 : (age == 1 ? 2.0 : 0.0)) + distance / 1000.0;
}
// crimboGiantRankOrder (#471): false once the looter ranks on record follow distance more closely
// than first-seen age; Giant Veins are then ordered farthest first only (smmDCLLabReportsNow).
boolean smmDCLGiantStampOrder = true;
float smmDCLGiantOrderKey(string pos, float distance) {
	SmmDCLGiantSeen [string] seen = smmDCLGiantSeenNow();
	return smmDCLGiantStampOrder ? smmDCLGiantOrderKeyFrom((seen contains pos) ? seen[pos].day : "", smmGameDate(), distance) : distance / 1000.0;
}
// Seen file upkeep from one map load; true when it changed. shared is the
// feed's spentshared as loaded with this map, sharedBefore as it stood before
// this fetch. An empty shared (a missing file or an answer without the list)
// clears no stale mark (#528 review).
boolean smmDCLUpdateGiantSeenFrom(SmmDCLGiantSeen [string] seen, SmmDCLMapRow [string] rows, string day, boolean [string] shared, boolean [string] sharedBefore) {
	boolean changed = false;
	foreach pos, row in rows {
		boolean giant = row.poiKey == "gembonanza";
		if (!giant || row.spent) { if (seen contains pos) { remove seen[pos]; changed = true; } continue; }
		string sig = smmDCSRowSigFrom(row.poiKey, row.poiTitle, row.element);
		if ((seen contains pos) && seen[pos].sig == sig) {
			if (seen[pos].sharedStale && count(shared) > 0 && !(shared contains pos)) { seen[pos].sharedStale = false; changed = true; }
			continue;
		}
		seen[pos] = new SmmDCLGiantSeen(day, sig, false, 0, "", (shared contains pos) && (sharedBefore contains pos)); // listed before and still listed
		changed = true;
	}
	return changed;
}
boolean smmDCLUpdateGiantSeenFrom(SmmDCLGiantSeen [string] seen, SmmDCLMapRow [string] rows, string day) {
	boolean [string] noShared;
	return smmDCLUpdateGiantSeenFrom(seen, rows, day, noShared, noShared);
}
// spentshared as it stood before the latest fetch (read from the file before the fetch rewrites it).
boolean [string] smmDCLSpentSharedBefore;
// Positions no longer on the map at all (not merely spent) leave the seen
// file; returns how many. An empty map (a failed read) prunes nothing.
int smmDCLPruneGiantSeenFrom(SmmDCLGiantSeen [string] seen, SmmDCLMapRow [string] rows) {
	if (count(rows) == 0) return 0;
	string [int] gone;
	foreach pos in seen if (!(rows contains pos)) gone[count(gone)] = pos;
	foreach i, pos in gone remove seen[pos];
	return count(gone);
}
// Seeding (no file yet): every Giant Vein in the map file already on disk, as seen the day before.
int smmDCLSeedGiantSeenFrom(SmmDCLGiantSeen [string] seen, SmmDCLMapRow [string] rows, string today) {
	if (count(seen) > 0) return 0;
	smmDCLUpdateGiantSeenFrom(seen, rows, smmDCLDayBefore(today));
	return count(seen);
}
// Seeding happens once (#504 review): smm.crimbo.giantSeenSeeded records it, so
// a seen file that later empties is not seeded again. With no map file on disk
// (or no Giant Vein in it) the first fetch's Giant Veins are stamped as seen the
// day before instead (smmDCLGiantSeedPending), so the first night's order still
// puts the veins that appear later that day first.
string kSmmDCLGiantSeededKey = "smm.crimbo.giantSeenSeeded";
boolean smmDCLGiantSeedPending;
string smmDCLGiantStampDayFrom(boolean seedPending, string today) { return seedPending ? smmDCLDayBefore(today) : today; }
boolean smmDCLGiantSeedPendingFrom(boolean pending, int mapRows) { return pending && mapRows > 0; }
// Before the first fetch; returns how many Giant Veins were seeded from the map on disk.
int smmDCLGiantSeedStep(SmmDCLGiantSeen [string] seen, SmmDCLMapRow [string] onDisk, string today) {
	if (smmDGet(kSmmDCLGiantSeededKey) != "") return 0;
	if (count(seen) > 0) { smmDSet(kSmmDCLGiantSeededKey, today); return 0; } // a file from before the marker
	int n = smmDCLSeedGiantSeenFrom(seen, onDisk, today);
	if (n > 0) smmDSet(kSmmDCLGiantSeededKey, today);
	else smmDCLGiantSeedPending = true;
	return n;
}
// A miss (a visit that found the row empty): counted once a game day.
void smmDCLGiantNoteMissFrom(SmmDCLGiantSeen [string] seen, string pos, string sig, string today) {
	if (!(seen contains pos)) seen[pos] = new SmmDCLGiantSeen(today, sig, false, 0, "", false);
	if (seen[pos].missDay != today) seen[pos].misses += 1;
	seen[pos].missDay = today;
	seen[pos].missed = seen[pos].misses >= 2;
}
boolean smmDCLGiantMissExcludedFrom(SmmDCLGiantSeen g, string today) { return g.missed || (g.missDay != "" && g.missDay == today); }
// Marks spent the Giant Veins a visit found empty (the persistent used list:
// a miss today, or misses on two days), and with spentshared trusted those it
// lists unless the listing is older than the row; returns how many.
int smmDCLGiantExcludeFrom(SmmDCLMapRow [string] rows, SmmDCLGiantSeen [string] seen, boolean [string] shared, boolean sharedTrusted, string today) {
	int n = 0;
	foreach pos, row in rows {
		if (row.poiKey != "gembonanza" || row.spent) continue;
		boolean known = seen contains pos;
		boolean byMiss = known && smmDCLGiantMissExcludedFrom(seen[pos], today);
		boolean byShared = sharedTrusted && (shared contains pos) && !(known && seen[pos].sharedStale);
		if (byMiss || byShared) { rows[pos].spent = true; n += 1; }
	}
	return n;
}
boolean [string] smmDCLSpentShared;
boolean smmDCLSpentSharedLoaded;
boolean [string] smmDCLSpentSharedNow() {
	if (!smmDCLSpentSharedLoaded && !smmDTestMode) { clear(smmDCLSpentShared); file_to_map("smm-crimbo26-spentshared-" + my_id() + ".txt", smmDCLSpentShared); }
	smmDCLSpentSharedLoaded = true;
	return smmDCLSpentShared;
}
string kSmmDCLSharedTrustKey = "smm.crimbo.spentsharedTrusted";
// spentshared is trusted once one night's misses were all in it and its take was not.
boolean smmDCLSharedTrustFrom(int missIn, int missOut, boolean takeIn) { return missIn > 0 && missOut == 0 && !takeIn; }
int smmDCLGiantMissIn; int smmDCLGiantMissOut;

// Plan v5 1.13 (#471): the ceiling on zero-turn pile and vein visits. Giant
// Vein tries are counted under 2.1, not here.
int smmDCLZeroConsec; int smmDCLZeroRun;
boolean smmDCLZeroCapTripFrom(int cap, int consec, int run) { return cap > 0 && (consec >= cap || run >= 3 * cap); }
// After a pile or vein visit; true when the ceiling tripped (the labyrinth then stops for today).
boolean smmDCLNoteVisitTurns(boolean spentTurn) {
	int cap = smmDSettingInt("crimboZeroTurnCap");
	if (cap <= 0) return false;
	if (spentTurn) { smmDCLZeroConsec = 0; return false; }
	smmDCLZeroConsec += 1; smmDCLZeroRun += 1;
	if (!smmDCLZeroCapTripFrom(cap, smmDCLZeroConsec, smmDCLZeroRun)) return false;
	if (smmDGet(kSmmDCLStopKey) != "") return true; // already stopped today: no second stop or log line
	string why = "zero-turn ceiling: " + smmDCLZeroConsec + " zero-turn pile and vein visits in a row, " + smmDCLZeroRun
		+ " this run (crimboZeroTurnCap " + cap + "); the map feed may have changed, the turns left go to garbo.final";
	smmDCLStop(why, true);
	// #534: the runner's alert reads this line from the run's output (tools/KolDailyRecovery.ps1)
	if (!smmDTestMode) print("smmDaily: " + why, "red");
	return true;
}

// Plan v5 2.3 (#471): the vein tool, first owned and equippable of these, from
// inventory (never the Display Case) or already wielded.
string [int] kSmmDCLVeinTools = { 0: "Mer-kin digpick", 1: "7-Foot Dwarven mattock", 2: "cyber-mattock", 3: "dwarvish war mattock" };
item smmDCLVeinToolFrom(boolean [item] usable) {
	foreach i, name in kSmmDCLVeinTools { item it = name.to_item(); if (it != $item[none] && (usable contains it)) return it; }
	return $item[none];
}
item smmDCLVeinToolNow() {
	boolean [item] usable;
	foreach i, name in kSmmDCLVeinTools {
		item it = name.to_item();
		if (it != $item[none] && (item_amount(it) > 0 || equipped_item($slot[weapon]) == it) && can_equip(it)) usable[it] = true;
	}
	return smmDCLVeinToolFrom(usable);
}
// Before every vein: the tool is wielded, then every infernal chisel held goes
// to the closet (a vein would use it up for +3 gems; it sells for far more),
// one taken off first if it is worn, and one the tool's swap put back in
// inventory too (#504 review). The run's checkpoint outfit is put back when the
// labyrinth ends. smmDCLVeinPrepBlocked: a chisel is still in inventory, so
// the vein is not visited.
boolean smmDCLVeinPrepBlocked;
boolean smmDCLVeinPrepUndressed; // a worn chisel was taken off: the next pile or fight dresses again
boolean smmDCLChiselBlocksVeinFrom(boolean toolOn, int heldAfter) { return toolOn && heldAfter > 0; }
string smmDCLVeinPrep() {
	smmDCLVeinPrepBlocked = false;
	smmDCLVeinPrepUndressed = false;
	if (!smmDSettingBool("crimboVeinTool")) return "";
	string wielded = "";
	item tool = smmDCLVeinToolNow();
	if (tool != $item[none]) {
		if (equipped_item($slot[weapon]) != tool && !equip($slot[weapon], tool)) smmDLog("crimbo.labyrinth", "NOTE", "could not wield the " + tool + " for veins");
		else wielded = tool.to_string();
	}
	item chisel = "infernal chisel".to_item();
	if (chisel == $item[none]) return wielded;
	foreach sl in $slots[weapon, off-hand, acc1, acc2, acc3, familiar] if (equipped_item(sl) == chisel) {
		if (equip(sl, $item[none])) smmDCLVeinPrepUndressed = true;
		else smmDLog("crimbo.labyrinth", "NOTE", "could not take off the infernal chisel in the " + sl + " slot");
	}
	int n = item_amount(chisel);
	if (n > 0) {
		if (put_closet(n, chisel)) smmDLog("crimbo.labyrinth", "NOTE", "closeted " + n + " infernal chisel(s) before a vein");
		else smmDLog("crimbo.labyrinth", "NOTE", "could not closet the infernal chisel before a vein");
	}
	smmDCLVeinPrepBlocked = smmDCLChiselBlocksVeinFrom(true, item_amount(chisel) + equipped_amount(chisel)); // held or still worn
	return wielded;
}

// Plan v5 2.6 (#471): guard towers standing (upstream's availableTowers): a
// guardtower room on the map (unlocked), its tower not fallen, not in
// towersused and not spent. Read-only; Sacha fights by hand.
string [int] smmDCLStandingTowersFrom(SmmDCLMapRow [string] rows) {
	string [int] out;
	foreach pos, row in rows
		if (row.poiKey == "guardtower" && !row.spent && !row.towerOpen && !row.towerUsed)
			out[count(out)] = (row.poiTitle != "" ? row.poiTitle : row.name) + " at " + pos;
	sort out by value;
	return out;
}

// ---------------------------------------------------------------------------
// Live map cache (scripts/smmCrimboMap.js -> data/smm-crimbo26-map-<id>.txt)
// Offline tests set smmDTestMode = true so live visitUrl is never invoked.

SmmDCLMapRow [string] smmDCLMapCache;
int smmDCLPileTurnsCache = -1; // worthwhile piles left this run, -1 until counted (#374)
boolean smmDCLMapLoaded;
string smmDCLMapFile() { return "smm-crimbo26-map-" + my_id() + ".txt"; }
string kSmmDCLInvalidKey = "_smm.crimbo.mapInvalid";
string kSmmDCLDeferredKey = "_smm.crimbo.mapDeferred"; // epoch|pos:reason|...
string kSmmDCLUnknownKey = "_smm.crimbo.mapUnknown";   // epoch|pos:failedRev:retryCount|...
string kSmmDCLMapRevKey = "_smm.crimbo.mapRev";
string kSmmDCLMapRevEpochKey = "_smm.crimbo.mapRevEpoch";

record SmmDCLUnknownEntry { int failedRev; int retryCount; };

int smmDCLMapRevNow() {
	if (smmDGet(kSmmDCLMapRevEpochKey) != smmDEpoch()) return 0;
	string raw = smmDGet(kSmmDCLMapRevKey);
	return raw.is_integer() ? max(0, raw.to_int()) : 0;
}

string [string] smmDCLDeferredMap() {
	string [string] out; string raw = smmDGet(kSmmDCLDeferredKey); string prefix = smmDEpoch() + "|";
	if (!raw.starts_with(prefix)) return out;
	foreach i, entry in split_string(raw.substring(length(prefix)), "\\|") {
		string [int] kv = split_string(entry, ":");
		if (count(kv) >= 2 && kv[0] != "") out[kv[0]] = kv[1];
	}
	return out;
}

void smmDCLSaveDeferredMap(string [string] m) {
	smmDCLPileTurnsCache = -1;
	if (count(m) == 0) { smmDSet(kSmmDCLDeferredKey, ""); return; }
	buffer out; out.append(smmDEpoch());
	foreach pos, reason in m out.append("|" + pos + ":" + reason);
	smmDSet(kSmmDCLDeferredKey, out.to_string());
}

void smmDCLDeferBatch(string [string] batch) {
	if (count(batch) == 0) return;
	string [string] m = smmDCLDeferredMap();
	foreach pos, reason in batch if (pos != "") m[pos] = reason == "" ? "short" : reason;
	smmDCLSaveDeferredMap(m);
}
void smmDCLDeferPos(string pos, string reason) { if (pos != "") { string [string] m = smmDCLDeferredMap(); m[pos] = reason == "" ? "short" : reason; smmDCLSaveDeferredMap(m); } }
void smmDCLClearDeferred(string pos) { string [string] m = smmDCLDeferredMap(); if (m contains pos) { remove m[pos]; smmDCLSaveDeferredMap(m); } }

SmmDCLUnknownEntry [string] smmDCLUnknownMap() {
	SmmDCLUnknownEntry [string] out; string raw = smmDGet(kSmmDCLUnknownKey); string prefix = smmDEpoch() + "|";
	if (!raw.starts_with(prefix)) return out;
	foreach i, entry in split_string(raw.substring(length(prefix)), "\\|") {
		string [int] kv = split_string(entry, ":");
		if (count(kv) >= 3 && kv[0] != "" && kv[1].is_integer() && kv[2].is_integer()) out[kv[0]] = new SmmDCLUnknownEntry(kv[1].to_int(), kv[2].to_int());
	}
	return out;
}

void smmDCLSaveUnknownMap(SmmDCLUnknownEntry [string] m) {
	smmDCLPileTurnsCache = -1;
	if (count(m) == 0) { smmDSet(kSmmDCLUnknownKey, ""); return; }
	buffer out; out.append(smmDEpoch());
	foreach pos, e in m out.append("|" + pos + ":" + e.failedRev + ":" + e.retryCount);
	smmDSet(kSmmDCLUnknownKey, out.to_string());
}

void smmDCLMarkUnknown(string pos, int failedRev, int retryCount) {
	if (pos == "") return;
	SmmDCLUnknownEntry [string] m = smmDCLUnknownMap();
	int nextRetry = (m contains pos) && m[pos].retryCount > retryCount ? m[pos].retryCount : retryCount;
	m[pos] = new SmmDCLUnknownEntry(max(0, failedRev), max(0, nextRetry));
	smmDCLSaveUnknownMap(m);
}
void smmDCLMarkUnknownRetried(string pos) {
	if (pos == "") return;
	SmmDCLUnknownEntry [string] m = smmDCLUnknownMap();
	if (!(m contains pos)) return;
	m[pos].retryCount = max(1, m[pos].retryCount + 1); m[pos].failedRev = smmDCLMapRevNow();
	smmDCLSaveUnknownMap(m);
}
void smmDCLClearUnknown(string pos) { SmmDCLUnknownEntry [string] m = smmDCLUnknownMap(); if (m contains pos) { remove m[pos]; smmDCLSaveUnknownMap(m); } }

int smmDCLEffectResistance(string elem) {
	if (elem == "" || elem == "physical") return 0;
	string mod = elem + " Resistance"; int total = 0;
	foreach ef in my_effects() total += numeric_modifier(ef, mod).to_int();
	return total;
}

int smmDCLEffectHpScore() {
	int total = 0;
	foreach ef in my_effects()
		total += numeric_modifier(ef, "Maximum HP").to_int() + 10 * numeric_modifier(ef, "Maximum HP Percent").to_int() + 10 * numeric_modifier(ef, "Muscle").to_int() + 10 * numeric_modifier(ef, "Muscle Percent").to_int();
	return total;
}

boolean [item] smmDCLOwnedEquipSet() {
	boolean [item] seen;
	foreach it, qty in get_inventory() { slot sl = to_slot(it); if (qty > 0 && sl != $slot[none] && sl != $slot[familiar]) seen[it] = true; }
	foreach sl in $slots[] { if (sl == $slot[familiar]) continue; item eq = equipped_item(sl); if (eq != $item[none] && to_slot(eq) != $slot[none]) seen[eq] = true; }
	return seen;
}

int smmDCLOwnedResGearScore(string elem) {
	if (elem == "" || elem == "physical") return 0;
	string mod = elem + " Resistance"; int total = 0;
	foreach it in smmDCLOwnedEquipSet() total += max(0, numeric_modifier(it, mod).to_int());
	return total;
}
int smmDCLResCapabilityFrom(int effRes, int gearRes) { return effRes + gearRes; }
int smmDCLResCapabilityScore(string elem) { return smmDCLResCapabilityFrom(smmDCLEffectResistance(elem), smmDCLOwnedResGearScore(elem)); }

int smmDCLOwnedHpGearScore() {
	int total = 0;
	foreach it in smmDCLOwnedEquipSet()
		total += max(0, numeric_modifier(it, "Maximum HP").to_int()) + 10 * max(0, numeric_modifier(it, "Maximum HP Percent").to_int()) + 10 * max(0, numeric_modifier(it, "Muscle").to_int()) + 10 * max(0, numeric_modifier(it, "Muscle Percent").to_int());
	return total;
}
int smmDCLHpCapabilityFrom(int baseMuscle, int effHpScore, int gearHpScore) { return max(0, baseMuscle) * 10 + effHpScore + gearHpScore; }
int smmDCLHpCapabilityScore() { return smmDCLHpCapabilityFrom(my_basestat($stat[Muscle]), smmDCLEffectHpScore(), smmDCLOwnedHpGearScore()); }

string smmDCLFormatResDefer(string elem, int need, int haveAtDefer, int effResAtDefer) { return "res;" + elem + ";" + need + ";" + haveAtDefer + ";" + effResAtDefer; }
string smmDCLFormatShortDefer(string elem, int haveAtDefer, int effResAtDefer) { return "short;" + elem + ";" + haveAtDefer + ";" + effResAtDefer; }
string smmDCLFormatHpDefer(int hpFloor, int maxHpAtDefer, int effHpAtDefer) { return "hp;" + hpFloor + ";" + maxHpAtDefer + ";" + effHpAtDefer; }

int smmDCLDeferredNeed(string reason) {
	if (reason == "") return 0;
	if (reason.is_integer()) return reason.to_int();
	string [int] p = split_string(reason, ";");
	return count(p) >= 3 && p[0] == "res" && p[2].is_integer() ? p[2].to_int() : 0;
}

boolean smmDCLDeferredStillActive(string reason, int curRes, int curEffRes, int curEffHp, int curHpFloor) {
	if (reason == "") return false;
	string [int] p = split_string(reason, ";");
	if (count(p) >= 5 && p[0] == "res" && p[2].is_integer() && p[3].is_integer() && p[4].is_integer()) {
		int need = p[2].to_int(); int haveAt = p[3].to_int(); int effAt = p[4].to_int();
		if (need > 0 && curRes >= need && curRes > haveAt) return false;
		return !(curEffRes > effAt && (need <= 0 || haveAt + (curEffRes - effAt) >= need));
	}
	if (count(p) >= 4 && p[0] == "short" && p[2].is_integer() && p[3].is_integer()) return !(curRes > p[2].to_int() || curEffRes > p[3].to_int());
	if (count(p) >= 4 && p[0] == "hp" && p[1].is_integer() && p[2].is_integer() && p[3].is_integer()) return curHpFloor > p[2].to_int() && curEffHp <= p[3].to_int();
	return true;
}
boolean smmDCLDeferredStillActive(string reason, int curRes, int curEffRes, int curEffHp) { return smmDCLDeferredStillActive(reason, curRes, curEffRes, curEffHp, smmDSettingInt("crimboHpFloor")); }
// Plan v5 1.13 (#471): with the zero-turn ceiling on, an unknown position is
// not retried the same game day (the unknown list is kept per game day).
boolean smmDCLUnknownRetryEligible(SmmDCLUnknownEntry e, int curRev) { return smmDSettingInt("crimboZeroTurnCap") <= 0 && e.retryCount == 0 && curRev > e.failedRev; }

boolean smmDCLPosExcluded(string pos, boolean [string] invalid, string [string] deferred, SmmDCLUnknownEntry [string] unknowns, int curRev, int [string] capCache) {
	if (pos == "" || (invalid contains pos)) return true;
	if (deferred contains pos) {
		string reason = deferred[pos];
		string [int] p = split_string(reason, ";");
		string elem = (count(p) >= 2 && (p[0] == "res" || p[0] == "short")) ? p[1] : "";
		int curRes = elem != "" ? numeric_modifier(elem + " Resistance").to_int() : 0;
		int curEffRes = 0;
		if (elem != "") { string rk = "res:" + elem; if (!(capCache contains rk)) capCache[rk] = smmDCLResCapabilityScore(elem); curEffRes = capCache[rk]; }
		int curEffHp = 0;
		if (reason.starts_with("hp;")) { if (!(capCache contains "hp")) capCache["hp"] = smmDCLHpCapabilityScore(); curEffHp = capCache["hp"]; }
		if (smmDCLDeferredStillActive(reason, curRes, curEffRes, curEffHp)) return true;
	}
	return (unknowns contains pos) && !smmDCLUnknownRetryEligible(unknowns[pos], curRev);
}
boolean smmDCLPosExcluded(string pos, boolean [string] invalid, string [string] deferred, SmmDCLUnknownEntry [string] unknowns, int curRev) {
	int [string] capCache; return smmDCLPosExcluded(pos, invalid, deferred, unknowns, curRev, capCache);
}

boolean [string] smmDCLInvalidSet() {
	boolean [string] dead;
	string raw = smmDGet(kSmmDCLInvalidKey);
	string prefix = smmDEpoch() + "|";
	if (!raw.starts_with(prefix)) return dead;
	foreach i, pos in split_string(raw.substring(length(prefix)), "\\|")
		if (pos != "") dead[pos] = true;
	return dead;
}

void smmDCLInvalidatePos(string pos) {
	if (pos == "") return;
	if (smmDCLMapCache contains pos) remove smmDCLMapCache[pos];
	smmDCLClearDeferred(pos);
	smmDCLClearUnknown(pos);
	boolean [string] dead = smmDCLInvalidSet();
	if (dead contains pos) return;
	dead[pos] = true;
	buffer out;
	out.append(smmDEpoch());
	foreach p in dead { out.append("|"); out.append(p); }
	smmDSet(kSmmDCLInvalidKey, out.to_string());
	smmDCLPileTurnsCache = -1;
}

// Piles and veins this character has used up, from its own turns (#411). Each
// pays once per character, but on 22 Dec the map feed named none of them and
// the run spent 2,792 of its 3,509 failed visits on them. Used: collected or
// mined on any day, or a listed pile that gave nothing on two visits with
// enough resistance (collected outside smmdaily).
// emptyTwice gets the positions used only by the "listed pile gave nothing
// twice" rule, which the feed never marks spent (the feed share leaves them out).
boolean [string] smmDCLUsedFrom(SmmDCLTurn [string] log, string playerId, boolean [string] emptyTwice) {
	boolean [string] used;
	int [string] empty;
	boolean [string] taken;
	foreach key, turn in log {
		string [int] epoch = split_string(split_string(key, "\\|")[0], ":"); // day:ascension:player
		if (count(epoch) != 3 || epoch[2] != playerId || turn.pos == "") continue;
		if (turn.kind == "pile" || turn.kind == "vein") { used[turn.pos] = true; taken[turn.pos] = true; }
		else if (turn.kind == "skip" && (turn.outcome == "" || turn.outcome == "unknown")) {
			int need = smmDCPNeed(turn.pos);
			if (need <= 0 || turn.elemRes < need) continue;
			empty[turn.pos] += 1;
			if (empty[turn.pos] >= 2) used[turn.pos] = true;
		}
	}
	clear(emptyTwice);
	foreach pos in used if (!(taken contains pos)) emptyTwice[pos] = true;
	return used;
}
boolean [string] smmDCLUsedFrom(SmmDCLTurn [string] log, string playerId) {
	boolean [string] emptyTwice;
	return smmDCLUsedFrom(log, playerId, emptyTwice);
}
// Marks used positions spent; returns how many the map still showed as open.
int smmDCLMarkUsed(SmmDCLMapRow [string] rows, boolean [string] used) {
	int n = 0;
	foreach pos in used {
		if (!(rows contains pos) || rows[pos].poiKey == "" || rows[pos].spent) continue;
		rows[pos].spent = true;
		n += 1;
	}
	return n;
}

// Plan v5 1.14 (#471): the share of this character's own used positions on the
// map that the feed itself marks spent, in percent (-1 under 20 positions).
// Only positions this character took count: a listed pile that gave nothing
// twice is never marked spent by the feed (#504 review). The baseline starts
// at the first night's share and rises to any higher night's (#504 review: a
// first night with the feed already broken would otherwise set it near 0); a
// share more than 10 points under it, or under 10% whatever the baseline,
// means the feed changed again (22 Dec: about 0%).
string kSmmDCLFeedShareBaseKey = "smm.crimbo.feedShareBaseline";
int kSmmDCLFeedShareFloorPct = 10;
record SmmDCLFeedShare { int inMap; int stillOpen; };
// Before smmDCLMarkUsed: the taken positions on the map, and how many the feed still shows open.
SmmDCLFeedShare smmDCLFeedShareFrom(SmmDCLMapRow [string] rows, boolean [string] used, boolean [string] emptyTwice) {
	SmmDCLFeedShare s;
	foreach pos in used {
		if ((emptyTwice contains pos) || !(rows contains pos) || rows[pos].poiKey == "") continue;
		s.inMap += 1;
		if (!rows[pos].spent) s.stillOpen += 1;
	}
	return s;
}
int smmDCLFeedSharePctFrom(int inMap, int stillOpen) { return inMap < 20 ? -1 : round(100.0 * max(0, inMap - stillOpen) / inMap); }
boolean smmDCLFeedShareLowFrom(int pct, string baseline) { return pct >= 0 && (pct < kSmmDCLFeedShareFloorPct || (baseline.is_integer() && pct < baseline.to_int() - 10)); }
string smmDCLFeedShareBaseNextFrom(int pct, string baseline) { return pct < 0 ? baseline : (!baseline.is_integer() || pct > baseline.to_int() ? pct.to_string() : baseline); }
void smmDCLFeedShareCheck(int inMap, int stillOpen) {
	int pct = smmDCLFeedSharePctFrom(inMap, stillOpen);
	// the day's first load only: a whole-map fetch (an incremental update may leave spent out)
	if (pct < 0 || smmDReadOnly || smmDGet("_smm.crimbo.feedShareChecked") == smmDEpoch()) return;
	smmDSet("_smm.crimbo.feedShareChecked", smmDEpoch());
	string base = smmDGet(kSmmDCLFeedShareBaseKey);
	string next = smmDCLFeedShareBaseNextFrom(pct, base);
	if (next != base) smmDSet(kSmmDCLFeedShareBaseKey, next);
	if (!smmDCLFeedShareLowFrom(pct, base) || smmDGet("_smm.crimbo.feedShareLogged") == smmDEpoch()) return;
	smmDSet("_smm.crimbo.feedShareLogged", smmDEpoch());
	string why = base.is_integer() && pct < base.to_int() - 10 ? "under the best night's " + base + "% less 10 points" : "under " + kSmmDCLFeedShareFloorPct + "%";
	string msg = "feed watch: the map feed marks " + pct + "% of the " + inMap + " positions this character took on the map as spent, " + why + "; the feed may have changed";
	smmDLog("crimbo.labyrinth", "NOTE", msg);
	print("smmDaily: " + msg, "red");
}
// Plan v5 1.14: the map reader's feed-watch messages, once a day each.
void smmDCLFeedWatchLog() {
	string w = smmDGet("_smm.crimbo.feedWatch");
	if (w == "" || smmDReadOnly || smmDGet("_smm.crimbo.feedWatchLogged") == smmDEpoch() + "|" + w) return;
	smmDSet("_smm.crimbo.feedWatchLogged", smmDEpoch() + "|" + w);
	smmDLog("crimbo.labyrinth", "NOTE", "feed watch: " + w);
}

// "A Pile of Hot Gems" -> "hot"; "" for anything else.
string smmDCLPileElement(string title) {
	matcher m = create_matcher("(?i)\\bPile of (Hot|Cold|Stench|Spooky|Sleaze|Physical) Gems\\b", title);
	return m.find() ? m.group(1).to_lower_case() : "";
}

void smmDCLBindPileNeeds(boolean allowFetch) {
	string [string] mapped;
	foreach pos, row in smmDCLMapCache {
		if (row.poiKey != "trial" || !smmDCPValidPosition(pos)) continue;
		string elem = smmDCLPileElement(row.poiTitle);
		if (elem != "" && elem == row.element) mapped[pos] = elem;
	}
	smmDCPRefresh(mapped, allowFetch);
	// Use this character's observed requirements even when a later feed differs.
	smmDCLReadLog();
	string epochPrefix = smmDEpoch() + "|";
	int [string] latestTurn;
	int [string] latestVisit;
	foreach key, t in smmDCLLog {
		if (!key.starts_with(epochPrefix) || t.outcome != "resistance_short" || t.poiType != "pile" || t.need <= 0) continue;
		if (!(mapped contains t.pos) || mapped[t.pos] != t.element) continue;
		string [int] parts = split_string(key, "\\|");
		int turn = parts[1].to_int();
		int visit = count(parts) > 3 ? parts[3].to_int() : 1;
		if (turn < latestTurn[t.pos] || (turn == latestTurn[t.pos] && visit <= latestVisit[t.pos])) continue;
		latestTurn[t.pos] = turn;
		latestVisit[t.pos] = visit;
		smmDCPList[t.pos] = t.need;
	}
}

void smmDCLApplyInvalidations() {
	// plan v5 2.1 (#504 review): positions gone from the whole map leave the seen file (before
	// the run's own invalid positions are taken out of the cache below)
	boolean giantSeenChanged = smmDCLGiantNewOn() && smmDCLPruneGiantSeenFrom(smmDCLGiantSeenNow(), smmDCLMapCache) > 0;
	foreach pos in smmDCLInvalidSet()
		if (smmDCLMapCache contains pos) remove smmDCLMapCache[pos];
	if (smmDCLGiantNewOn()) { // plan v5 2.1 (#471): stamp new Giant Veins, leave out those found empty
		// a pending seed is used up only by a map that loaded (an empty read leaves it for the next), and,
		// like seeding from disk, it marks nothing stale: these veins did not appear after their listing
		boolean pending = smmDCLGiantSeedPendingFrom(smmDCLGiantSeedPending, count(smmDCLMapCache));
		if (pending) { if (smmDCLUpdateGiantSeenFrom(smmDCLGiantSeenNow(), smmDCLMapCache, smmDCLGiantStampDayFrom(true, smmGameDate()))) giantSeenChanged = true; }
		else if (smmDCLUpdateGiantSeenFrom(smmDCLGiantSeenNow(), smmDCLMapCache, smmGameDate(), smmDCLSpentSharedNow(), smmDCLSpentSharedBefore)) giantSeenChanged = true;
		if (pending) {
			smmDCLGiantSeedPending = false;
			giantSeenChanged = true;
			if (!smmDReadOnly) smmDSet(kSmmDCLGiantSeededKey, smmGameDate());
			print("smmDaily: no map on disk to seed " + kSmmDCLGiantSeenFile + " from; this first map's " + count(smmDCLGiantSeenNow()) + " Giant Veins are stamped as seen yesterday", "blue");
		}
		if (giantSeenChanged) smmDCLSaveGiantSeen();
		int gx = smmDCLGiantExcludeFrom(smmDCLMapCache, smmDCLGiantSeenNow(), smmDCLSpentSharedNow(), smmDGet(kSmmDCLSharedTrustKey) != "", smmGameDate());
		if (gx > 0) print("smmDaily: leaving out " + gx + " Giant Veins found empty before" + (smmDGet(kSmmDCLSharedTrustKey) != "" ? " or in the feed's spentshared" : ""), "blue");
	}
	smmDCLReadLog();
	boolean [string] emptyTwice;
	boolean [string] used = smmDCLUsedFrom(smmDCLLog, my_id(), emptyTwice);
	SmmDCLFeedShare share = smmDCLFeedShareFrom(smmDCLMapCache, used, emptyTwice);
	int n = smmDCLMarkUsed(smmDCLMapCache, used);
	if (n > 0) print("smmDaily: the labyrinth map shows " + n + " piles and veins as open that this character has already used; leaving them out", "blue");
	smmDCLFeedShareCheck(share.inMap, share.stillOpen);
}

boolean smmDCLRefreshMap(boolean full) {
	if (smmDTestMode) return smmDCLMapLoaded;
	if (my_id().to_int() <= 0 || current_round() > 0 || handling_choice()) return false;
	string epoch = smmDEpoch();
	boolean needFull = full || smmDGet("_smm.crimbo.mapEpoch") != epoch;
	if (smmDCLGiantNewOn() && smmDGet(kSmmDCLGiantSeededKey) == "") { // plan v5 2.1: seed once, before the first fetch
		SmmDCLMapRow [string] onDisk;
		file_to_map(smmDCLMapFile(), onDisk);
		int seeded = smmDCLGiantSeedStep(smmDCLGiantSeenNow(), onDisk, smmGameDate());
		if (seeded > 0) { smmDCLSaveGiantSeen(); print("smmDaily: seeded " + kSmmDCLGiantSeenFile + " with " + seeded + " Giant Veins from the map on disk, as seen yesterday", "blue"); }
	}
	clear(smmDCLSpentSharedBefore); // plan v5 2.1: what a new Giant Vein's position was listed under before this fetch
	if (smmDCLGiantNewOn()) foreach pos in smmDCLSpentSharedNow() smmDCLSpentSharedBefore[pos] = true;
	cli_execute("call smmCrimboMap.js " + (needFull ? "full " : "incremental ") + epoch);
	smmDCLMapLoaded = false;
	clear(smmDCLMapCache);
	smmDCLPileTurnsCache = -1;
	smmDCLSpentSharedLoaded = false;
	if (smmDGet("_smm.crimbo.mapEpoch") != epoch || smmDGet("_smm.crimbo.mapStatus") != "ok") return false;
	smmDCLFeedWatchLog();
	file_to_map(smmDCLMapFile(), smmDCLMapCache);
	// Restore a finished request locally before deriving any unused targets.
	if (!smmDReadOnly && !smmDCLLoadActions(true)) return smmDCLHoldAction(smmDCLActionError);
	smmDCLBindPileNeeds(true);
	smmDCLApplyInvalidations();
	smmDCLMapLoaded = true;
	return true;
}

SmmDCLMapRow [string] smmDCLMapRows() {
	if (!smmDCLMapLoaded && !smmDTestMode && my_id().to_int() > 0
			&& smmDGet("_smm.crimbo.mapEpoch") == smmDEpoch() && smmDGet("_smm.crimbo.mapStatus") == "ok") {
		file_to_map(smmDCLMapFile(), smmDCLMapCache);
		smmDCLBindPileNeeds(false);
		smmDCLApplyInvalidations();
		smmDCLMapLoaded = true;
	}
	return smmDCLMapCache;
}

boolean smmDCLHasLiveMap() {
	if (smmDTestMode) return smmDCLMapLoaded;
	if (!smmDCLMapLoaded) smmDCLMapRows();
	return smmDCLMapLoaded || (smmDGet("_smm.crimbo.mapEpoch") == smmDEpoch() && smmDGet("_smm.crimbo.mapStatus") == "ok");
}

// Plan v5 2.6 (#471): "guard tower standing: <title> at X,Y" in the journal and
// in red, at the first map load (fax, ask.crimbo or garbo) and at the end of
// crimbo.labyrinth; the list is kept in _smm.crimbo.guardTowers. Read-only.
void smmDCLReportTowers(string who) {
	if (!smmDCLHasLiveMap()) return;
	string [int] towers = smmDCLStandingTowersFrom(smmDCLMapRows());
	buffer b;
	foreach i, t in towers {
		if (length(b) > 0) b.append("|");
		b.append(t);
		smmDLog(who, "NOTE", "guard tower standing: " + t);
		print("smmDaily: guard tower standing: " + t + " (one fight a player; fight it by hand)", "red");
	}
	if (!smmDReadOnly) smmDSet("_smm.crimbo.guardTowers", b.to_string());
}

// Map failure on an event day (plan 1.3, #391). An event day is one where A
// Demonic Store is open; yesterday's map alone does not make one. There the
// map is tried 3 times before garbo; if it stays down, garbo still runs
// nobarf and leaves the turns, and crimbo.labyrinth and garbo.final each try
// it once more. Still down at garbo.final, garbo spends to stopAt as usual.
// No map failure halts the run (smmCrimboMap.js records an error status and
// never calls abort()).
string kSmmDCLMapDownKey = "_smm.crimbo.mapDown";           // epoch: the map stayed down after the pre-garbo tries
string kSmmDCLMapLabRetryKey = "_smm.crimbo.mapLabRetry";   // epoch: crimbo.labyrinth has tried the map once more
string kSmmDCLMapFinalRetryKey = "_smm.crimbo.mapFinalRetry"; // epoch: garbo.final has tried the map once more
int smmDCLTestMapFailures = -1; // test seam: -1 off; otherwise tries that fail before the map loads
int smmDCLTestMapCalls;

int smmDCLMapTriesFrom(boolean eventDay) { return eventDay ? 3 : 1; }

boolean smmDCLEventDayNow() {
	if (smmDTestMode) return smmDGet("_smm.test.crimboEventDay") == "true";
	coinmaster store = "A Demonic Store".to_coinmaster();
	return store != $coinmaster[none] && is_accessible(store);
}

boolean smmDCLRefreshMapOnce() {
	if (smmDTestMode && smmDCLTestMapFailures >= 0) {
		smmDCLTestMapCalls += 1;
		if (smmDCLTestMapFailures > 0) {
			smmDCLTestMapFailures -= 1;
			return false;
		}
		smmDCLMapLoaded = true;
		// Match the successful feed's preferences, also read by fax selection.
		smmDSet("_smm.crimbo.mapEpoch", smmDEpoch());
		smmDSet("_smm.crimbo.mapStatus", "ok");
		return true;
	}
	return smmDCLRefreshMap(false);
}

// Up to `tries` map loads; true once today's map is live.
boolean smmDCLRefreshMapTries(string who, int tries) {
	for n from 1 to tries {
		if (smmDCLRefreshMapOnce()) return true;
		smmDLog(who, "NOTE", "the labyrinth map did not load (try " + n + " of " + tries + "; status: " + smmDGet("_smm.crimbo.mapStatus") + ")");
	}
	return false;
}

// The map is down today after the pre-garbo tries and has not come back.
boolean smmDCLMapDownFrom(string downEpoch, string epoch, boolean live) {
	return epoch != "" && downEpoch == epoch && !live;
}
boolean smmDCLMapDownNow() {
	return smmDCLMapDownFrom(smmDGet(kSmmDCLMapDownKey), smmDEpoch(), smmDCLHasLiveMap());
}

// The first map load of the day, shared by the fax tasks, ask.crimbo and garbo.
void smmDCLPreGarboMap(string who) {
	string epoch = smmDEpoch();
	if (smmDGet("_smm.crimbo.mapAttemptEpoch") == epoch) return;
	boolean eventDay = smmDCLEventDayNow();
	boolean loaded = smmDCLRefreshMapTries(who, smmDCLMapTriesFrom(eventDay));
	// marked only once the tries are over (pre-review): a run interrupted mid-fetch tries again
	if (!loaded && eventDay) smmDSet(kSmmDCLMapDownKey, epoch);
	smmDSet("_smm.crimbo.mapAttemptEpoch", epoch);
	if (loaded) smmDCLReportTowers(who); // plan v5 2.6
	if (loaded || !eventDay) return;
	smmDLog(who, "NOTE", "Crimbo event day but the labyrinth map is down after " + smmDCLMapTriesFrom(true)
		+ " tries: garbo runs nobarf and leaves the turns; crimbo.labyrinth and garbo.final try the map again");
}

// Once more, at most once a day per caller (key), while the map is down.
boolean smmDCLMapRetryOnce(string who, string key) {
	string epoch = smmDEpoch();
	if (!smmDCLMapDownNow() || smmDGet(key) == epoch) return false;
	smmDSet(key, epoch);
	boolean back = smmDCLRefreshMapTries(who, 1);
	smmDLog(who, "NOTE", back ? "the labyrinth map is back" : "the labyrinth map is still down");
	return back;
}

// garbo holds Barf Mountain for the labyrinth while the map is down on an event
// day and the labyrinth would otherwise run today.
boolean smmDCLMapHoldFrom(boolean first, boolean known, boolean pending, string trial, string stop, boolean mapDown) {
	return first && known && pending && trial == "true" && stop == "" && mapDown;
}
boolean smmDCLMapHoldNow() {
	return smmDCLMapHoldFrom(smmDSettingBool("crimboFirst"), smmDCLLocation() != $location[none], smmDTaskPending("crimbo.labyrinth"),
		smmDGet(kSmmDCTrialKey), smmDGet(kSmmDCLStopKey), smmDCLMapDownNow());
}

// Unified executable target lists shared by reservation, readiness, and execution (#370).
// When the live map is valid today, it is strictly authoritative even when it has
// zero open rooms or every cached room was invalidated; manual prefs are used only
// when no valid live map exists.
// Non-combat POI rooms (poiKey != "" || poiTitle != "") are strictly excluded from combat rooms.
string [int] smmDCLExecutableVeins() {
	string [int] veins;
	if (smmDCLHasLiveMap()) {
		foreach pos, row in smmDCLMapRows()
			if (!row.spent && row.poiKey == "vein" && smmDCLPosOk(pos)) veins[count(veins)] = pos;
		return veins;
	}
	boolean [string] dead = smmDCLInvalidSet();
	foreach i, pos in smmDCLParseVeins(smmDSetting("crimboVeins"))
		if (!(dead contains pos)) veins[count(veins)] = pos;
	return veins;
}

SmmDCLRoom [int] smmDCLExecutableRooms() {
	SmmDCLRoom [int] rooms;
	if (smmDCLHasLiveMap()) {
		foreach pos, row in smmDCLMapRows() {
			if (row.poiKey != "" || row.poiTitle != "") continue;
			if (!smmDCLElementOk(row.element) || !smmDCLPosOk(pos) || smmDCLPlace(row.name) == "") continue;
			rooms[count(rooms)] = new SmmDCLRoom(pos, row.name, row.element);
		}
		return rooms;
	}
	boolean [string] dead = smmDCLInvalidSet();
	foreach i, r in smmDCLParseRooms(smmDSetting("crimboRooms"))
		if (!(dead contains r.pos)) rooms[count(rooms)] = r;
	return rooms;
}

// ---------------------------------------------------------------------------
// Gem piles and the Giant Vein (#374)
//
// A Pile of <Element> Gems (choice 1652 "Pick them Up", one adventure) gives
// about 0.115 gems per square of distance from 0,0, up to 102 (Tquilla,
// 2026-12-17: 84 at ~720, 102 from ~880), many times a Barf turn. A Giant
// Vein of Gems can be mined once a day. Both come from the live map only.

string kSmmDCLGiantKey = "_smm.daily.crimboGiantVein"; // the Giant Vein was tried today
string kSmmDCLPileSpentKey = "_smm.daily.crimboPileSpent"; // adventures spent on piles today

record SmmDCLPile {
	string pos;
	string element;
	float distance;
	boolean giant;
	float value;
	float gems;
};

// Pile yield: twice the resistance the shared list names (#411). For a pile it
// does not have, the quadrant-calibrated estimate (Workstream B.5):
// ++ quadrant (x > 0 && y > 0): min(102, round(0.137*d + 4)); others: min(102, round(0.115*d)).
boolean smmDCLIsPlusPlusQuad(string pos) {
	string [int] parts = split_string(pos, ",");
	if (count(parts) != 2 || !parts[0].is_integer() || !parts[1].is_integer()) return false;
	return parts[0].to_int() > 0 && parts[1].to_int() > 0;
}

float smmDCLPileGems(string pos, float distance) {
	int listed = smmDCPNeed(pos);
	if (listed > 0) return 2.0 * listed; // exact (#411)
	if (smmDCPHints contains pos) return 2.0 * smmDCPHints[pos]; // estimate, never a resistance gate
	float d = max(0.0, distance);
	float raw = smmDCLIsPlusPlusQuad(pos) ? (0.137 * d + 4.0) : (0.115 * d);
	return min(102.0, round(raw).to_float());
}

float smmDCLPileGems(float distance) {
	return min(102.0, round(0.115 * max(0.0, distance)).to_float());
}

// v7: a comparison only. Price one setup and up to duration remaining
// collections against the same number of turns without it. Free boosts
// are part of the baseline. The caller supplies the value of reserving
// today's one terminal attempt. Unmeasured piles cannot justify setup.
SmmDCLTubPlan smmDCLChooseTubFrom(SmmDCLMapRow [string] rows, SmmDCLPile [int] piles, int [string] needs,
		int [string] dressed, int freeBonus, float turnFloor, int budget, boolean [string] invalid,
		boolean [string] blocked, boolean baths, boolean terminal, float reserveValue) {
	SmmDCLTubPlan best;
	if (budget < 2 || turnFloor < 0) return best;
	SmmDCLTubPlan [int] candidates;
	if (baths) {
		SmmDCLTubPlan [string] byType;
		foreach pos, row in rows {
			if (row.spent || row.poiKey != "hottub" || !smmDCPValidPosition(pos) || (invalid contains pos)) continue;
			string elem = smmDCLTubTitleElement(row.poiTitle);
			if (elem == "" || elem != row.element || row.x + "," + row.y != pos) continue;
			string name = smmDCLTubEffectName(elem);
			if ((blocked contains name) || ((byType contains elem) && byType[elem].distance >= row.distance)) continue;
			byType[elem] = new SmmDCLTubPlan(pos, elem, name, row.distance, smmDCLTubEstResist(row.distance), 0.0, 0, false, "");
		}
		foreach elem, tub in byType candidates[count(candidates)] = tub;
	}
	if (terminal && (rows contains "-9,0") && !(invalid contains "-9,0")) {
		SmmDCLMapRow t = rows["-9,0"];
		if (!t.spent && t.x == -9 && t.y == 0 && t.poiKey == "helletype" && t.poiTitle == "The Helletype Terminal") {
			string [int] words = { 0: "PYROTECHNY", 1: "BOO", 2: "CRYOQUENCH" };
			foreach i, cmd in words {
				string name = smmDCLHelletypeEffectFor(cmd);
				if (!(blocked contains name)) candidates[count(candidates)] = new SmmDCLTubPlan("-9,0", "", name, 9.0, 10, 0.0, 0, true, cmd);
			}
		}
	}
	float [int] baseline;
	SmmDCLPile [string] shortPiles;
	boolean [string] seen;
	foreach i, p in piles {
		if (p.giant || p.value <= turnFloor || (seen contains p.pos) || (invalid contains p.pos)
				|| !(dressed contains p.element) || !(needs contains p.pos) || needs[p.pos] <= 0 || !(rows contains p.pos)) continue;
		SmmDCLMapRow row = rows[p.pos];
		if (row.spent || row.poiKey != "trial" || smmDCLPileElement(row.poiTitle) != p.element || row.element != p.element) continue;
		seen[p.pos] = true;
		if (needs[p.pos] <= dressed[p.element] + freeBonus) baseline[count(baseline)] = p.value;
		else shortPiles[p.pos] = p;
	}
	sort baseline by -value;
	foreach j, setup in candidates {
		float [int] unlock;
		foreach pos, p in shortPiles {
			boolean covers = setup.isHelletype ? smmDCLHelletypeCovers(setup.helletypeCmd, p.element) : smmDCLTubCovers(setup.tubElement, p.element);
			if (covers && needs[pos] <= dressed[p.element] + freeBonus + setup.estBonus) unlock[count(unlock)] = p.value;
		}
		sort unlock by -value;
		int usable = min(count(unlock), min(setup.isHelletype ? 66 : 100, budget - 1));
		float gain = -(budget <= count(baseline) ? baseline[budget - 1] : turnFloor);
		if (setup.isHelletype) gain -= max(0.0, reserveValue);
		for (int k = 0; k < usable; k++) {
			int idx = budget - 2 - k;
			float displaced = idx < count(baseline) ? baseline[idx] : turnFloor;
			if (unlock[k] <= displaced) break;
			gain += unlock[k] - displaced;
			setup.unlockedPiles += 1;
		}
		if (gain <= 0.0) continue;
		// On ties preserve the terminal, then prefer the stronger bath.
		if (gain > best.netGain + 0.0001 || (gain >= best.netGain - 0.0001 && !setup.isHelletype && setup.estBonus > best.estBonus)) {
			setup.netGain = gain;
			best = setup;
		}
	}
	return best;
}

// Unspent executable piles (and today's Giant Vein unless tried), filtered by
// the shared invalid/deferred/unknown policy, worth-most first.
// giantValues, when it holds the element, prices a Giant Vein's gems (plan v5: 620 x P(e), whose (a)
// is the searched ask); a gem pile, and a Giant Vein without one, is priced at gemValues.
SmmDCLPile [int] smmDCLPilesFrom(SmmDCLMapRow [string] rows, boolean giantTried, float [string] gemValues, float [string] giantValues,
		boolean [string] invalid, string [string] deferred, SmmDCLUnknownEntry [string] unknowns, int curRev) {
	SmmDCLPile [int] piles;
	int [string] capCache;
	foreach pos, row in rows {
		if (row.spent || !smmDCLPosOk(pos)) continue;
		if (smmDCLPosExcluded(pos, invalid, deferred, unknowns, curRev, capCache)) continue;
		boolean giant = row.poiKey == "gembonanza";
		if (giant && giantTried) continue;
		string elem = giant ? row.element : (row.poiKey == "trial" ? smmDCLPileElement(row.poiTitle) : "");
		if (elem == "" || !(gemValues contains elem)) continue;
		float gems = giant ? smmDCLGiantVeinGems() : smmDCLPileGems(pos, row.distance);
		float value = smmDCLPileValue(gems, (giant && (giantValues contains elem)) ? giantValues[elem] : gemValues[elem], 0, 0);
		piles[count(piles)] = new SmmDCLPile(pos, elem, row.distance, giant, value, gems);
	}
	// equal value: a pile nearer first (less resistance); a Giant Vein newest
	// first (first seen today, then yesterday), then farthest first, where fewer
	// looters have been (plan v5 2.1). Value is 620 x the gem's price, so the
	// dearest element's Giant Veins come first.
	boolean giantFar = smmDCLGiantNewOn();
	sort piles by -(value.value + (value.giant && giantFar ? smmDCLGiantOrderKey(value.pos, value.distance) : -value.distance / 1000.0));
	return piles;
}

SmmDCLPile [int] smmDCLPilesFrom(SmmDCLMapRow [string] rows, boolean giantTried, float [string] gemValues,
		boolean [string] invalid, string [string] deferred, SmmDCLUnknownEntry [string] unknowns, int curRev) {
	float [string] noGiantValues;
	return smmDCLPilesFrom(rows, giantTried, gemValues, noGiantValues, invalid, deferred, unknowns, curRev);
}
SmmDCLPile [int] smmDCLPilesFrom(SmmDCLMapRow [string] rows, boolean giantTried, float [string] gemValues) {
	boolean [string] noInvalid;
	string [string] noDeferred;
	SmmDCLUnknownEntry [string] noUnknowns;
	return smmDCLPilesFrom(rows, giantTried, gemValues, noInvalid, noDeferred, noUnknowns, 0);
}

boolean smmDCLSwitch(string n){return smmDCSwitchOnFrom(smmDGet("smm.daily."+n));}
boolean smmDCLSplitOn(){return smmDCLSwitch(kSmmDCSwitchTurnSplit);}
string kSmmDCLUnknownSeenKey="smm.crimbo.unknownSeen";
// Plan v5 1.13 (#471): while a run holds it (crimboZeroTurnCap > 0) the list is
// kept in memory and written once, when the run ends (smmDCLUnknownSeenFlush).
boolean smmDCLSeenHeld;boolean smmDCLSeenDirty;SmmDCSUnknownSeen [string] smmDCLSeenBuf;
SmmDCSUnknownSeen [string] smmDCLUnknownSeenNow(){return smmDCLSeenHeld?smmDCLSeenBuf:smmDCSParseUnknownSeenFrom(smmDGet(kSmmDCLUnknownSeenKey));}
void smmDCLSaveUnknownSeen(SmmDCSUnknownSeen [string] s){if (smmDCLSeenHeld){smmDCLSeenBuf=s;smmDCLSeenDirty=true;return;}smmDCSPruneUnknownSeenFrom(s,smmGameDate(),400);smmDSet(kSmmDCLUnknownSeenKey,smmDCSFormatUnknownSeen(s));}
void smmDCLUnknownSeenHold(){if (smmDCLSeenHeld||smmDSettingInt("crimboZeroTurnCap")<=0) return;smmDCLSeenBuf=smmDCSParseUnknownSeenFrom(smmDGet(kSmmDCLUnknownSeenKey));smmDCLSeenDirty=false;smmDCLSeenHeld=true;}
void smmDCLUnknownSeenFlush(){if (!smmDCLSeenHeld) return;smmDCLSeenHeld=false;if (smmDCLSeenDirty) smmDCLSaveUnknownSeen(smmDCLSeenBuf);smmDCLSeenDirty=false;}
// #392 2.3: the one place a position becomes confirmed_dead; its turns-file row is written once.
void smmDCLDeadTransition(SmmDCSUnknownSeen [string] seen, string pos, int have) {
	if (!(seen contains pos) || seen[pos].status == "dead" || !smmDCSConfirmedDeadFrom(seen[pos])) return;
	string why = seen[pos].status == "neg" ? "negative potion test" : seen[pos].daysAt51 + " days unknown at 51+ resistance";
	seen[pos].status = "dead";
	SmmDCLTurn row;
	row.kind = "dead"; row.pos = pos; row.element = seen[pos].element; row.elemRes = have; row.outcome = "dead"; row.items = why;
	if (!smmDTestMode) smmDCLWrite(smmDEpoch() + "|" + my_turncount() + "|" + pos + "|dead", row);
	smmDLog("crimbo.labyrinth", "NOTE", "confirmed_dead " + seen[pos].element + " pile at " + pos + " (" + why + "): excluded on later days while its map row is unchanged");
}
void smmDCLNoteUnknownSeen(string pos, string elem, float yield, int have, string rowSig) {
	SmmDCSUnknownSeen [string] seen = smmDCLUnknownSeenNow();
	smmDCSNoteUnknownFrom(seen, pos, elem, smmGameDate(), round(yield), have, rowSig);
	smmDCLDeadTransition(seen, pos, have);
	smmDCLSaveUnknownSeen(seen);
}
void smmDCLNoteUnknownSeen(string p,string e,float y){smmDCLNoteUnknownSeen(p,e,y,0,"");}
void smmDCLNoteShortSeen(string p,string e,float y,int nd,int hv,int cp){SmmDCSUnknownSeen [string] s=smmDCLUnknownSeenNow();smmDCSNoteShortFrom(s,p,e,smmGameDate(),round(y),nd,hv,cp);smmDCLSaveUnknownSeen(s);}
void smmDCLForgetUnknownSeen(string p){SmmDCSUnknownSeen [string] s=smmDCLUnknownSeenNow();if (s contains p){remove s[p];smmDCLSaveUnknownSeen(s);}}
// #392 2.3 (crimboResistBoost): this run's pile visits and unknowns, never retried in the same run.
boolean [string] smmDCLRunVisited;
boolean [string] smmDCLRunUnknown;
int smmDCLRunPileVisits;
int smmDCLRunVisitsAtRefresh;
boolean [string] smmDCLSetupReported;
void smmDCLRunReset() { clear(smmDCLSetupReported); clear(smmDCLRunVisited); clear(smmDCLRunUnknown); smmDCLRunPileVisits = 0; smmDCLRunVisitsAtRefresh = 0; smmDCLZeroConsec = 0; smmDCLZeroRun = 0; smmDCLGiantMissIn = 0; smmDCLGiantMissOut = 0; }
// #392 2.1: daily resistance ceiling per element ("epoch|elem:have,...").
string kSmmDCLResCeilingKey = "_smm.daily.crimboResCeiling";
int [string] smmDCLResCeilings() {
	int [string] out;
	string raw = smmDGet(kSmmDCLResCeilingKey); string prefix = smmDEpoch() + "|";
	if (!raw.starts_with(prefix)) return out;
	foreach i, entry in split_string(raw.substring(length(prefix)), ",") {
		string [int] f = split_string(entry, ":");
		if (count(f) == 2 && f[0] != "" && is_integer(f[1]) && length(f[1]) < 6) out[f[0]] = max(0, f[1].to_int());
	}
	return out;
}
void smmDCLSetResCeiling(string elem, int have) {
	int [string] m = smmDCLResCeilings(); m[elem] = have;
	buffer out; foreach e, h in m { if (length(out) > 0) out.append(","); out.append(e + ":" + h); }
	smmDSet(kSmmDCLResCeilingKey, smmDEpoch() + "|" + out.to_string());
}
string smmDCLRedactPage(string page, string sessionHash) { return smmDCRedactPage(page, sessionHash); }
string smmDCLRedactPage(string page) { return smmDCRedactPage(page); }
string kSmmDCLPageCapturesKey = "_smm.daily.crimboPageCaptures";
void smmDCLCapturePage(string pos, string outcome, string page) {
	string raw = smmDGet(kSmmDCLPageCapturesKey); string prefix = smmDEpoch() + "|";
	int n = raw.starts_with(prefix) && is_integer(raw.substring(length(prefix))) ? raw.substring(length(prefix)).to_int() : 0;
	if (!smmDCSCaptureDueFrom(outcome, n, 20)) return;
	n += 1; smmDSet(kSmmDCLPageCapturesKey, prefix + n);
	if (smmDTestMode) return;
	buffer b;
	b.append("smmdaily " + smmDEpoch() + " pile " + pos + " outcome=" + outcome + " (password hashes redacted)\n");
	b.append(smmDCLRedactPage(page));
	string file = "smm-crimbo26-page-" + smmGameDate() + "-" + (smmDTestMode ? "0" : my_id()) + "-" + n + ".txt";
	if (!buffer_to_file(b, file)) smmDLog("crimbo.labyrinth", "NOTE", "could not keep the page of " + pos + " in " + file);
}
string kSmmDCLSplitKey="_smm.daily.crimboSplit";
string kSmmDCLSplitSwapKey="_smm.daily.crimboSplitSwap";
string kSmmDCLSplitWorkerBaseKey="_smm.daily.crimboSplitWorkerBase";
SmmDCSplitState smmDCLSplitStateNow(){return smmDCSParseSplitFrom(smmDGet(kSmmDCLSplitKey),smmDEpoch());}
float smmDCLFloorNow(){SmmDCSplitState st=smmDCLSplitStateNow();return smmDCSFloorFrom(smmDCLSplitOn(),st.ok,st.outside,smmDGet("smm.daily.crimboStopValue"),smmDSettingInt("crimboStopValue"),smmDCEffectiveTurnValue());}
int smmDCLFloorIntNow(){return ceil(smmDCLFloorNow());}
record SmmDCLGemMarketIn{float pgDay;int mall;float listAsk;};
SmmDCLGemMarketIn [string] smmDCLGemMarketCache;float [string] smmDCLHaircutFrozen;boolean smmDCLHaircutLoaded=false;
string kSmmDCLHaircutKey="_smm.daily.crimboSplitHaircut";
string smmDCLSplitIdNow(){SmmDCSplitState st=smmDCLSplitStateNow();return st.ok ? smmDEpoch()+"|"+st.phase+"|"+st.spentAtSolve : "";}
void smmDCLHaircutPersist(){string id=smmDCLSplitIdNow();if (id!="") smmDSet(kSmmDCLHaircutKey,smmDCSFormatHaircutsFrom(id,smmDCLHaircutFrozen));}
string kSmmDCLPlanKey = "_smm.daily.crimboSplitPlan";
float smmDCLPlanLambdaNow() {
	if (!smmDCLSplitOn()) return kSmmDCSPlanCautious;
	return smmDCSParsePlanFrom(smmDGet(kSmmDCLPlanKey), smmDCLSplitIdNow());
}
int smmDCLPlanCapNow() {
	if (!smmDCLSplitOn()) return 0;
	return smmDCSParsePlanCapFrom(smmDGet(kSmmDCLPlanKey), smmDCLSplitIdNow());
}
int smmDCLPlanBudgetNow() {
	SmmDCSplitState st = smmDCLSplitStateNow();
	if (!smmDCLSplitOn() || !st.ok) return -1;
	return max(0, st.k - max(0, smmDGet(kSmmDCLTurnsKey).to_int() - st.spentAtSolve));
}
boolean smmDCLSolvingSplit;
float smmDCLGemAskNow(string el,boolean cO,boolean uF,boolean nH){
if (smmDTestMode&&(smmDCLGemValues contains el)) return smmDCLGemValues[el];
string k=el.to_lower_case()+(cO ? "|cached" : "");item g=smmDCItem(smmDCLElementGem(el));if (g==$item[none]||!g.tradeable) return 0.0;
SmmDCLGemMarketIn mi;
if (smmDCLGemMarketCache contains k) mi=smmDCLGemMarketCache[k];
else {
string rs=cO ? smmPricegunCachedResponse(g) : smmPricegunResponse(g);SmmDCMarket m;
if (rs!=""&&smmPGUsable(g.to_int(),rs)) m=smmDCParseMarket(rs,g.to_int());
mi=new SmmDCLGemMarketIn(m.lastDay>0 ? m.lastDay : m.overall,cO ? historical_price(g) : mall_price(g),smmDCListPrice(m,0).to_float());
if (!smmPricegunSkipMemo()) smmDCLGemMarketCache[k]=mi;
}
int inS=shop_amount(g);float ask=inS>0 ? shop_price(g).to_float() : mi.listAsk;
if (nH) return smmDCSGemAskFrom(mi.pgDay,mi.mall,ask,0.0);
boolean frz=!cO&&uF&&smmDCLSplitOn()&&(smmDCLSolvingSplit||smmDCLSplitStateNow().ok);float hc;
if (frz&&!smmDCLHaircutLoaded){smmDCLHaircutLoaded=true;foreach e,h in smmDCSParseHaircutsFrom(smmDGet(kSmmDCLHaircutKey),smmDCLSplitIdNow()) smmDCLHaircutFrozen[e]=h;}
if (frz&&(smmDCLHaircutFrozen contains k)) hc=smmDCLHaircutFrozen[k];
else {
hc=smmDCSGemHaircutFrom(inS+smmDCGemsForMarket(g),smmDCSOwnSalesFrom(smmDCSParseGemShopFrom(smmDGet(kSmmDCSGemShopKey)),g.to_int()),max(0,smmDSettingInt("crimboGemHaircutPerDay"))/100.0,kSmmDCSGemHaircutCap);
if (frz){smmDCLHaircutFrozen[k]=hc;if (!smmDCLSolvingSplit) smmDCLHaircutPersist();}
}
return smmDCSGemAskFrom(mi.pgDay,mi.mall,ask,hc);
}
float smmDCLGemAskNow(string e,boolean cO,boolean uF){return smmDCLGemAskNow(e,cO,uF,false);}
float smmDCLGemAskNow(string e,boolean cO){return smmDCLGemAskNow(e,cO,true);}
// Plan v5 Definitions, P(e) (a) (#471): from one search a gem at the start of crimbo.labyrinth, 3.3's
// ask (mall - 1, smmDCGemAskSearchNow). The day's searched asks are kept as epoch|elem=ask,...; an ask
// of 0 means 3.3 would list nothing for that gem. Where there is no searched ask this game day (the
// diet and ask.crimbo run before the labyrinth), 3.3 would list nothing, or crimboGemAskMall is false,
// (a) is today's rule (smmDCSGemAskFrom). A gem is never valued at 0 because a search failed.
string kSmmDCLPeAskKey = "_smm.daily.crimboPeAsk";
float [string] smmDCLPeAsksFrom(string raw, string epoch) {
	float [string] out;
	string [int] p = split_string(raw, "\\|");
	if (count(p) != 2 || p[0] != epoch || epoch == "") return out;
	foreach i, kv in split_string(p[1], ",") {
		string [int] e = split_string(kv, "=");
		if (count(e) == 2 && smmDCLElementGem(e[0]) != "" && e[1].is_integer()) out[e[0]] = max(0, e[1].to_int()).to_float();
	}
	return out;
}
string smmDCLPeFormatFrom(string epoch, float [string] asks) {
	buffer b;
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze] if (asks contains elem) {
		if (length(b) > 0) b.append(",");
		b.append(elem + "=" + round(max(0.0, asks[elem])));
	}
	return epoch + "|" + b.to_string();
}
// The searched ask when there is one above 0 and the setting is on; otherwise today's rule.
boolean smmDCLPeSearchedFrom(boolean askMall, float [string] searched, string elem) {
	return askMall && (searched contains elem) && searched[elem] > 0.0;
}
float smmDCLPeAskFrom(boolean askMall, float [string] searched, string elem, float todayRule) {
	return smmDCLPeSearchedFrom(askMall, searched, elem) ? searched[elem] : max(0.0, todayRule);
}
float [string] smmDCLPeAsksNow() { return smmDCLPeAsksFrom(smmDGet(kSmmDCLPeAskKey), smmDEpoch()); }
// Today's rule: the lowest of the day average, the mall price and the own lot's ask, with no
// own-stock haircut (this character is 0.2-1.8% of each gem's volume).
float smmDCLGemTodayAskNow(string e){return smmDCLGemAskNow(e,false,false,true);}
float smmDCLGemRawAskNow(string e){
	float [string] s = smmDCLPeAsksNow();
	boolean on = smmDCGemAskMallOn();
	if (smmDCLPeSearchedFrom(on, s, e)) return s[e];
	return smmDCLPeAskFrom(on, s, e, smmDCLGemTodayAskNow(e));
}
// When each gem's last priced search was made (#773), kept beside the asks in the same epoch|elem=number
// form, the number being now_to_int() in ms.
string kSmmDCLPeSearchedAtKey = "_smm.daily.crimboPeSearchedAt";
int kSmmDCLPeFreshMs = 600000; // 10 minutes
// A search with no price (searched 0) leaves the time as it was, so that gem is searched again.
void smmDCLPeStamp(float [string] searchedAt, string elem, int searched, int now) {
	if (searched > 0) searchedAt[elem] = now.to_float();
}
// Whether a bounded run can take the day's ask (0 included) without another search. A time in the future
// (the clock was set back) is not fresh.
boolean smmDCLPeFreshFrom(float [string] prev, float [string] searchedAt, string elem, int now) {
	if (!(prev contains elem) || !(searchedAt contains elem) || searchedAt[elem] <= 0.0) return false;
	float age = now - searchedAt[elem];
	return age >= 0.0 && age < kSmmDCLPeFreshMs;
}
// The gems a run searches: an unbounded one all six, a bounded one those with neither a newer store ask
// nor a fresh search of its own.
boolean [string] smmDCLPeToSearchFrom(boolean reuseStore, float [string] store, float [string] prev, float [string] searchedAt, int now) {
	boolean [string] out;
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze]
		if (!reuseStore || (!(store contains elem) && !smmDCLPeFreshFrom(prev, searchedAt, elem, now))) out[elem] = true;
	return out;
}
// The journal's word for where a gem's (a) came from.
string kSmmDCLPeKept = "kept from the day's earlier search";
string kSmmDCLPeStore = "from crimbo.store's later search";
string kSmmDCLPeFresh = "kept: searched in the last 10 minutes";
string smmDCLPeSourceFrom(boolean askMall, float [string] searched, string elem, string block) {
	if (!askMall) return "today's rule (crimboGemAskMall is false)";
	if (smmDCLPeSearchedFrom(askMall, searched, elem)) return (block == kSmmDCLPeKept || block == kSmmDCLPeStore || block == kSmmDCLPeFresh) ? block : "searched";
	if (!(searched contains elem)) return "today's rule (" + (block != "" ? block : "no search this game day") + ")";
	return "today's rule (3.3 would list nothing" + (block != "" ? ": " + block : "") + ")";
}
// A second unbounded run the same game day searches again (#514 review): a search that returned no
// price at all (searched 0) keeps the day's earlier ask above 0; an ask of 0 from a search that did
// price the gem (3.3 would list nothing) replaces it.
float smmDCLPeMergeFrom(float [string] prev, string elem, int ask, int searched) {
	if (ask > 0) return ask.to_float();
	if (searched <= 0 && (prev contains elem) && prev[elem] > 0.0) return prev[elem];
	return 0.0;
}
string kSmmDCLPeLine = "P(e) (a) for veins and the Giant Vein: "; // how the day's P(e) journal lines start
// The journal line of the day's last P(e) (a) asks; 0 when there is none.
int smmDCLPeLineSeqFrom(SmmDLine [int] journal, string epoch) {
	int last = 0;
	foreach seq, line in journal if (seq > last && line.epoch == epoch && line.note.starts_with(kSmmDCLPeLine)) last = seq;
	return last;
}
// crimbo.store's last search of a gem (#766), from its time|ask|line setting (kSmmDCGemAskKey). The
// setting names no game day, so it counts only when this game day's journal holds the same line at the
// same time; the line's place there says whether it is newer than the P(e) asks. seq 0: no such line.
record SmmDCLStoreQuote { int seq; int ask; int searched; };
SmmDCLStoreQuote smmDCLStoreQuoteFrom(string raw, SmmDLine [int] journal, string epoch) {
	SmmDCLStoreQuote q;
	matcher m = create_matcher("^([0-9:]+)\\|([0-9]+)\\|(gem ask .*, searched ([0-9]+|none) .*)$", raw);
	if (epoch == "" || !m.find()) return q;
	foreach seq, line in journal
		if (seq > q.seq && line.epoch == epoch && line.at == m.group(1) && line.note == m.group(3)) q.seq = seq;
	if (q.seq == 0) return q;
	q.ask = m.group(2).to_int();
	q.searched = m.group(4) == "none" ? 0 : m.group(4).to_int();
	return q;
}
// The asks a bounded run takes from the store: a quote newer than the P(e) asks whose search did price
// the gem, up or down. An ask of 0 there (3.3 would list nothing) is taken too: today's rule then. A
// parked lot or a search with no price is no newer quote.
float [string] smmDCLPeStoreAsksFrom(SmmDCLStoreQuote [string] quotes, int peSeq) {
	float [string] out;
	foreach elem, q in quotes if (q.seq > peSeq && q.searched > 0) out[elem] = max(0, q.ask).to_float();
	return out;
}
float [string] smmDCLPeStoreAsksNow() {
	SmmDCLStoreQuote [string] quotes;
	smmDJournalLoad();
	string epoch = smmDEpoch();
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze] {
		item gem = smmDCItem(smmDCLElementGem(elem));
		if (gem != $item[none]) quotes[elem] = smmDCLStoreQuoteFrom(smmDGet(kSmmDCGemAskKey + gem.to_int()), smmDJournal, epoch);
	}
	return smmDCLPeStoreAsksFrom(quotes, smmDCLPeLineSeqFrom(smmDJournal, epoch));
}
// The start of crimbo.labyrinth: refresh_shop() once, then one search a gem (six requests), one
// journal line for all six. Nothing is searched with crimboGemAskMall false, logged out or offline.
// A bounded spend-down (reuseStore) runs hours later, so before it ranks a vein it takes the store's
// newer asks and searches only the gems without one, once a run (#766: a diamond at 1,110 against the
// store's 1,289 five minutes earlier). A gem searched here in the last 10 minutes keeps its ask (#773).
void smmDCLPeSearchNow(string task, boolean reuseStore) {
	boolean on = smmDCGemAskMallOn();
	if (!on) { smmDLog(task, "NOTE", "P(e) (a): crimboGemAskMall is false, so the gems are valued by today's rule and not searched"); return; }
	if (smmDReadOnly) return;
	float [string] store;
	if (reuseStore) store = smmDCLPeStoreAsksNow();
	boolean offline = smmDTestMode || my_id().to_int() < 1;
	if (offline && count(store) == 0) return;
	float [string] prev = smmDCLPeAsksNow();
	float [string] searchedAt = smmDCLPeAsksFrom(smmDGet(kSmmDCLPeSearchedAtKey), smmDEpoch());
	boolean [string] toSearch = smmDCLPeToSearchFrom(reuseStore, store, prev, searchedAt, now_to_int());
	if (!offline && count(toSearch) > 0 && !refresh_shop()) smmDLog(task, "NOTE", "P(e) (a): the shop did not refresh; own-lot sizes may be old");
	float [string] asks;
	string [string] blocks;
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze] {
		if (store contains elem) { asks[elem] = store[elem]; blocks[elem] = kSmmDCLPeStore; continue; }
		if (!(toSearch contains elem)) { asks[elem] = prev[elem]; blocks[elem] = kSmmDCLPeFresh; continue; }
		if (offline) { if (prev contains elem) { asks[elem] = prev[elem]; blocks[elem] = kSmmDCLPeKept; } continue; }
		item gem = smmDCItem(smmDCLElementGem(elem));
		if (gem == $item[none] || !gem.tradeable) { blocks[elem] = "not searched: this KoLmafia does not know the gem, or it is not tradeable"; continue; }
		SmmDCGemAsk a = smmDCGemAskSearchNow(gem);
		asks[elem] = smmDCLPeMergeFrom(prev, elem, a.ask, a.searched);
		smmDCLPeStamp(searchedAt, elem, a.searched, now_to_int());
		blocks[elem] = (a.ask <= 0 && asks[elem] > 0.0) ? kSmmDCLPeKept : a.block; // #528 review: say the ask was kept
	}
	smmDSet(kSmmDCLPeAskKey, smmDCLPeFormatFrom(smmDEpoch(), asks));
	if (!offline) smmDSet(kSmmDCLPeSearchedAtKey, smmDCLPeFormatFrom(smmDEpoch(), searchedAt)); // after the asks it describes
	buffer b;
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze] {
		if (length(b) > 0) b.append("; ");
		boolean s = smmDCLPeSearchedFrom(on, asks, elem);
		b.append(elem + " " + round(s ? asks[elem] : smmDCLGemTodayAskNow(elem)) + " " + smmDCLPeSourceFrom(on, asks, elem, (blocks contains elem) ? blocks[elem] : ""));
	}
	smmDLog(task, "NOTE", kSmmDCLPeLine + b.to_string());
	int pickaxeMall = smmDGet(kSmmDCPickaxeMallKey).to_int();
	if (pickaxeMall > 1) {
		buffer spread;
		foreach elem in $strings[sleaze, stench, spooky, cold, hot] {
			int gAsk = round(smmDCLPeSearchedFrom(on, asks, elem) ? asks[elem] : smmDCLGemTodayAskNow(elem));
			if (gAsk <= 0) continue;
			float ratio = (0.95 * (pickaxeMall - 1).to_float()) / (1000.0 * gAsk.to_float());
			if (length(spread) > 0) spread.append(", ");
			spread.append(elem + " " + (round(ratio * 100.0) / 100.0) + "x");
		}
		if (length(spread) > 0)
			smmDLog(task, "NOTE", "P(e) note (read-only; cached pickaxe mall " + pickaxeMall + "): hypothetical 1000-gem pickaxe spread " + spread.to_string());
	}
}
void smmDCLPeSearchNow(string task) { smmDCLPeSearchNow(task, false); }
// Plan v5 Definitions, vein value (#471): the turns file's mean gems a mined vein, kept separately with
// and without a vein tool. A row's tool column is "" for a vein mined without one, and for every row
// from before the column, which were all mined without one.
record SmmDCLVeinMean { int n; float mean; };
int kSmmDCLVeinMeanMin = 30; // a class's mean is used from this many mined veins (it is 4 gems until then)
string smmDCLTrim(string s) { return replace_all(create_matcher("^\\s+|\\s+$", s), ""); }
int smmDCLGemsInItemsFrom(string items) {
	int n = 0;
	foreach i, part in split_string(items, ",") {
		string [int] kv = split_string(part, ":");
		if (count(kv) != 2) continue;
		string name = smmDCLTrim(kv[0]);
		string qty = smmDCLTrim(kv[1]);
		if (smmDCLGemNameToElement(name) != "" && qty.is_integer()) n += qty.to_int();
	}
	return n;
}
SmmDCLVeinMean smmDCLVeinMeanFrom(SmmDCLTurn [string] log, boolean withTool) {
	SmmDCLVeinMean m;
	int gems = 0;
	foreach key, t in log {
		if (t.kind != "vein" || (t.tool != "") != withTool) continue;
		m.n += 1;
		gems += smmDCLGemsInItemsFrom(t.items);
	}
	if (m.n > 0) m.mean = gems.to_float() / m.n;
	return m;
}
float smmDCLVeinYieldGemsFrom(boolean on, SmmDCLVeinMean m) { return on && m.n >= kSmmDCLVeinMeanMin && m.mean > 0.0 ? m.mean : kSmmDCSVeinGems; }
boolean smmDCLVeinToolExpected() { return smmDSettingBool("crimboVeinTool") && smmDCLVeinToolNow() != $item[none]; }
float smmDCLVeinYieldGemsNow() {
	if (!smmDSettingBool("crimboVeinMeanYield")) return kSmmDCSVeinGems;
	smmDCLReadLog();
	return smmDCLVeinYieldGemsFrom(true, smmDCLVeinMeanFrom(smmDCLLog, smmDCLVeinToolExpected()));
}
string smmDCLR2(float v) { return (round(v * 100.0) / 100.0).to_string(); }
string smmDCLVeinMeanFmt(SmmDCLVeinMean m) { return m.n > 0 ? smmDCLR2(m.mean) + " gems over " + m.n : "no veins"; }
string smmDCLVeinMeanLineFrom(SmmDCLVeinMean with, SmmDCLVeinMean without, boolean on, boolean toolExpected) {
	SmmDCLVeinMean used = toolExpected ? with : without;
	return "vein yield: with a tool " + smmDCLVeinMeanFmt(with) + ", without " + smmDCLVeinMeanFmt(without) + "; a vein is valued at "
		+ smmDCLR2(smmDCLVeinYieldGemsFrom(on, used)) + " gems"
		+ (on ? " (crimboVeinMeanYield on; " + (toolExpected ? "with" : "without") + " a tool" + (used.n < kSmmDCLVeinMeanMin ? ", under " + kSmmDCLVeinMeanMin + " veins so 4" : "") + ")" : " (crimboVeinMeanYield off)");
}

// Plan v5 2.1 (#471): after three takes, order by whichever the log shows gives the lower looter rank.
// A Giant Vein pays 1,000 gems to its first looter, then 900 ... 100, so a take's rank is (1,100 - gems)
// / 100. Ranks are compared with distance (farther should mean a lower rank) and with first-seen age
// (newer should mean a lower rank): the stronger of the two correlations, in its expected direction, wins.
record SmmDCLGiantTake { float distance; int age; int gems; int rank; };
int smmDCLLooterRankFrom(int gems) { return gems >= 100 && gems <= 1000 && gems % 100 == 0 ? (1100 - gems) / 100 : 0; }
SmmDCLGiantTake [int] smmDCLGiantTakesFrom(SmmDCLTurn [string] log) {
	SmmDCLGiantTake [int] out;
	foreach key, t in log {
		if (t.kind != "pile" || t.poiType != "giant") continue;
		int g = smmDCLGemsInItemsFrom(t.items);
		int r = smmDCLLooterRankFrom(g);
		if (r <= 0) continue;
		out[count(out)] = new SmmDCLGiantTake(t.distance, t.seenAge.is_integer() ? t.seenAge.to_int() : -1, g, r);
	}
	return out;
}
float smmDCLCorrFrom(float [int] x, float [int] y) {
	int n = count(x);
	if (n < 2 || count(y) != n) return 0.0;
	float mx = 0.0; float my = 0.0;
	foreach i in x { mx += x[i]; my += y[i]; }
	mx /= n; my /= n;
	float sxy = 0.0; float sxx = 0.0; float syy = 0.0;
	foreach i in x { sxy += (x[i] - mx) * (y[i] - my); sxx += (x[i] - mx) * (x[i] - mx); syy += (y[i] - my) * (y[i] - my); }
	return (sxx <= 0.0 || syy <= 0.0) ? 0.0 : sxy / square_root(sxx * syy);
}
record SmmDCLGiantRankCmp { int n; float meanRank; float distCorr; float ageCorr; string favour; string flat; };
boolean smmDCLVariesFrom(float [int] x) { foreach i in x if (x[i] != x[0]) return true; return false; }
// favour: "farthest", "newest", or "" (under three takes with an age, a predictor that does not vary
// yet, or neither predicts a lower rank). flat names a predictor with one value only (pre-review: all
// takes found the day they appeared would otherwise read as no age effect and hand the order to distance).
SmmDCLGiantRankCmp smmDCLGiantRankCmpFrom(SmmDCLGiantTake [int] takes) {
	SmmDCLGiantRankCmp c;
	float [int] d; float [int] a; float [int] r;
	float sum = 0.0;
	foreach i, t in takes {
		sum += t.rank;
		if (t.age < 0) continue;
		d[count(d)] = t.distance; a[count(a)] = t.age; r[count(r)] = t.rank;
	}
	c.n = count(r);
	if (count(takes) > 0) c.meanRank = sum / count(takes);
	if (c.n < 3) return c;
	if (!smmDCLVariesFrom(a)) c.flat = "first-seen age";
	else if (!smmDCLVariesFrom(d)) c.flat = "distance";
	if (c.flat != "") return c;
	c.distCorr = smmDCLCorrFrom(d, r);
	c.ageCorr = smmDCLCorrFrom(a, r);
	float byDist = -c.distCorr; // farther, lower rank
	float byAge = c.ageCorr;    // newer (smaller age), lower rank
	if (byDist <= 0.0 && byAge <= 0.0) return c;
	c.favour = byDist > byAge ? "farthest" : "newest";
	return c;
}
boolean smmDCLGiantStampOrderFrom(boolean on, SmmDCLGiantRankCmp c) { return !(on && c.favour == "farthest"); }
string smmDCLGiantRankLineFrom(SmmDCLGiantRankCmp c, int takes, boolean on) {
	string head = "Giant Vein looter rank: " + takes + " take(s) on record" + (takes > 0 ? ", mean rank " + smmDCLR2(c.meanRank) : "");
	if (c.n < 3) return head + "; " + c.n + " with a first-seen age, under the 3 needed to compare; order stays newest first, then farthest";
	if (c.flat != "") return head + "; over the " + c.n + " with an age, " + c.flat + " does not vary yet, so the two cannot be compared; order stays newest first, then farthest";
	return head + "; over the " + c.n + " with an age, rank against distance " + smmDCLR2(c.distCorr) + ", against first-seen age " + smmDCLR2(c.ageCorr)
		+ "; the log favours " + (c.favour == "" ? "neither" : c.favour + " first")
		+ (on ? (c.favour == "farthest" ? " (crimboGiantRankOrder on: farthest first)" : " (crimboGiantRankOrder on: newest first, then farthest)") : " (crimboGiantRankOrder off: newest first, then farthest)");
}
// Once a crimbo.labyrinth run: the Giant Vein order for the run and, when report is true (unbounded
// runs), the two lines above in the journal and _smm.daily.crimboLabReports for smmdaily decisions.
string kSmmDCLLabReportsKey = "_smm.daily.crimboLabReports";
void smmDCLLabReportsNow(string task, boolean report) {
	smmDCLReadLog();
	boolean toolExp = smmDCLVeinToolExpected();
	string vl = smmDCLVeinMeanLineFrom(smmDCLVeinMeanFrom(smmDCLLog, true), smmDCLVeinMeanFrom(smmDCLLog, false), smmDSettingBool("crimboVeinMeanYield"), toolExp);
	SmmDCLGiantTake [int] takes = smmDCLGiantTakesFrom(smmDCLLog);
	SmmDCLGiantRankCmp c = smmDCLGiantRankCmpFrom(takes);
	boolean rankOn = smmDSettingBool("crimboGiantRankOrder");
	smmDCLGiantStampOrder = smmDCLGiantStampOrderFrom(rankOn, c);
	string gl = smmDCLGiantRankLineFrom(c, count(takes), rankOn);
	if (!report) return;
	smmDLog(task, "NOTE", vl);
	smmDLog(task, "NOTE", gl);
	if (!smmDReadOnly) smmDSet(kSmmDCLLabReportsKey, vl + "|" + gl);
}
// Plan v5 2.2 (#471): whether the floor kept a vein of this pass from being mined: a priced vein in
// veins under the floor. Only this pass's veins count, never another entry in vals (#504 review).
boolean smmDCLVeinFloorHeldFrom(string [int] veins,float [string] vals,float floor){
foreach i,pos in veins if ((vals contains pos)&&vals[pos]<floor) return true;
return false;
}
// Plan v5 2.2 (#471): with the turn split off, veins worth-most first and only at or above the floor.
// A vein is worth kSmmDCSVeinGems x its gem's ask; vals gets each priced vein's value by position. A
// vein with no element or no price is left out, as with the split on.
string [int] smmDCLVeinsByValueFrom(string [int] veins,string [int] elems,float [string] ask,float floor,float [string] vals,float g){
float [int] vV;
foreach i,pos in veins {string e=(elems contains i)?elems[i]:"";if (e==""||!(ask contains e)||ask[e]<=0.0) continue;vV[i]=smmDCLVeinValue(g,ask[e]);vals[pos]=vV[i];}
return smmDCSRankVeinsFrom(veins,vV,floor,false);
}
string [int] smmDCLVeinsByValueFrom(string [int] veins,string [int] elems,float [string] ask,float floor,float [string] vals){
	return smmDCLVeinsByValueFrom(veins,elems,ask,floor,vals,smmDCLVeinYieldGemsNow());
}
int [string] smmDCLTMNeed;float [string] smmDCLTRepl;int [string] smmDCLTPPrice;int [string] smmDCLTEff;
int smmDCLMuseumNeedNow(string e){if (smmDTestMode&&(smmDCLTMNeed contains e)) return max(0,smmDCLTMNeed[e]);item g=smmDCItem(smmDCLElementGem(e));return g==$item[none]?0:max(0,smmDCMuseumGap(g));}
float smmDCLGemReplacementNow(string e,boolean cO){
if (smmDTestMode&&(smmDCLTRepl contains e)) return smmDCLTRepl[e];
item g=smmDCItem(smmDCLElementGem(e));if (g==$item[none]) return 0.0;
int p=cO?historical_price(g):mall_price(g);return p>0?p.to_float():smmDCLGemAskNow(e,cO);
}
int kSmmDCLVeinCode = 1000000;
record SmmDCLSeqItem { int code; string elem; float gems; boolean pile; float tie; };
record SmmDCLRoomCand{string place;string element;float baseVal;float gm;float ask;float repl;};
void smmDCLRoomValuesNow(float [int] roomVals, int [int] roomCaps, float stopFloor);
void smmDCLRoomCandidatesNow(boolean sp,float [string] aC,int [string] nC,float [string] rC,SmmDCLRoomCand [int] cs,int [string] pR);

void smmDCLJointRawFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] raw, int [string, int] chain, int [int] rank, int [int] dup) {
	int bestGiantCode = -1; float bestGiantVal = -1.0; float bestGiantDist = 1000000000.0;
	foreach i, p in piles {
		if (!p.giant) continue;
		float a = (ask contains p.element) ? ask[p.element] : 0.0;
		int need = (museumNeed contains p.element) ? max(0, museumNeed[p.element]) : 0;
		float repl = (replacement contains p.element) ? replacement[p.element] : 0.0;
		float gv = smmDCSGemBatchSegFrom(max(0.0, p.gems), need, repl, smmDCSSegCapOf(segCap, p.element), smmDCSSegValOf(segVal, p.element), a);
		float d = max(0.0, p.distance);
		if (bestGiantCode < 0 || gv > bestGiantVal + 0.0001 || (gv >= bestGiantVal - 0.0001 && d < bestGiantDist)) {
			bestGiantCode = i; bestGiantVal = gv; bestGiantDist = d;
		}
	}
	SmmDCLSeqItem [int] items;
	foreach i, p in piles items[count(items)] = new SmmDCLSeqItem(i, p.element, max(0.0, min(100000.0, p.gems)), true, max(0.0, min(1000000.0, p.distance)));
	foreach i, e in veinElems {
		if (e == "" || !(ask contains e)) { raw[kSmmDCLVeinCode + i] = -1.0; continue; }
		items[count(items)] = new SmmDCLSeqItem(kSmmDCLVeinCode + i, e, kSmmDCSVeinGems, false, i);
	}
	sort items by value.tie;
	sort items by -(value.pile && value.code == bestGiantCode ? 2 : (value.pile ? 1 : 0));
	sort items by -value.gems;
	int [string] left; int [string, int] capLeft;
	foreach e, n in museumNeed left[e] = max(0, n);
	foreach e, k, c in segCap capLeft[e, k] = max(0, c);
	foreach k, it in items {
		rank[it.code] = k;
		boolean giant = it.pile && piles[it.code].giant;
		if (giant && bestGiantCode >= 0 && it.code != bestGiantCode) {
			float a = (ask contains it.elem) ? ask[it.elem] : 0.0;
			int need0 = (museumNeed contains it.elem) ? max(0, museumNeed[it.elem]) : 0;
			float repl0 = (replacement contains it.elem) ? replacement[it.elem] : 0.0;
			raw[it.code] = smmDCSGemBatchSegFrom(it.gems, need0, repl0, smmDCSSegCapOf(segCap, it.elem), smmDCSSegValOf(segVal, it.elem), a);
			dup[it.code] = bestGiantCode;
			continue;
		}
		float a = (ask contains it.elem) ? ask[it.elem] : 0.0;
		int need = (left contains it.elem) ? left[it.elem] : 0;
		float repl = (replacement contains it.elem) ? replacement[it.elem] : 0.0;
		raw[it.code] = smmDCSGemBatchSegFrom(it.gems, need, repl, smmDCSSegCapOf(capLeft, it.elem), smmDCSSegValOf(segVal, it.elem), a);
		int g = ceil(it.gems);
		left[it.elem] = max(0, need - g);
		smmDCSSegTakeFrom(capLeft, it.elem, max(0, g - need));
		chain[it.elem, count(chain[it.elem])] = it.code;
	}
}
void smmDCLJointValuesFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float lambda, int maxPerElem, float [int] vals, boolean [int] sel, int [int] rank, int [int] dup) {
	int [string, int] chain;
	smmDCLJointRawFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, vals, chain, rank, dup);
	foreach e in chain {
		int [int] idx; foreach k, code in chain[e] idx[k] = code;
		int c = smmDCSPlanSubsetFrom(vals, idx, lambda, maxPerElem);
		for (int k = 0; k < c; k++) sel[idx[k]] = true;
	}
	foreach d, g in dup vals[d] = vals[d] < 0.0 ? 0.0 : min(vals[d], vals[g]);
}
void smmDCLJointValuesFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float lambda, float [int] vals, boolean [int] sel, int [int] rank, int [int] dup) {
	smmDCLJointValuesFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, lambda, 0, vals, sel, rank, dup);
}
void smmDCLJointValuesFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float lambda, float [int] vals, boolean [int] sel) {
	int [int] rank; int [int] dup;
	smmDCLJointValuesFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, lambda, 0, vals, sel, rank, dup);
}
string smmDCLVeinMaskSigFrom(string [int] veins) {
	buffer b;
	foreach i, e in veins if (e != "") { if (length(b) > 0) b.append(","); b.append(i + ":" + e); }
	return b.to_string();
}
void smmDCLReconcileRoomsFrom(SmmDCLPile [int] piles, string [int] veinElems, float [int] vals, int [int] dup,
		int [string] museumNeed, SmmDCLRoomCand [int] roomCands, int [string] placeRem, int recBudget, int otherCap,
		float minFloor, float actionFloor, float [int] roomValsOut, int [int] roomCapsOut) {
	clear(roomValsOut); clear(roomCapsOut);
	if (otherCap == 0 || count(roomCands) == 0) return;
	boolean [int] prevP; boolean [int] prevV;
	for (int rep = 0; rep < 4; rep++) {
		clear(roomValsOut); clear(roomCapsOut);
		float [string] rN; foreach e, n in museumNeed if (n > 0) rN[e] = n.to_float();
		foreach pi in prevP { string el = piles[pi].element; if (rN contains el) rN[el] = max(0.0, rN[el] - max(0.0, piles[pi].gems)); }
		foreach vi in prevV { string el = veinElems[vi]; if (rN contains el) rN[el] = max(0.0, rN[el] - kSmmDCSVeinGems); }
		int [string] pRm; foreach pl, rm in placeRem if (rm > 0) pRm[pl] = rm;
		boolean [int] usedP; boolean [int] usedV; boolean giantUsed = false;
		int remB = recBudget >= 0 ? recBudget : 1000000;
		int remO = otherCap >= 0 ? otherCap : 1000000;
		while (remO > 0) {
			int bKind = -1; int bIdx = -1; float bVal = -1000000000000.0; int bTk = 0; float bUse = 0.0;
			if (remB > 0) {
				foreach i, p in piles {
					if (usedP contains i) continue;
					if (p.giant && (giantUsed || (dup contains i))) continue;
					float pv = (vals contains i) ? vals[i] : p.value;
					if (pv >= actionFloor && (bKind < 0 || pv > bVal + 0.0001)) { bKind = 0; bIdx = i; bVal = pv; bTk = 1; bUse = max(0.0, p.gems); }
				}
				foreach i, e in veinElems {
					if (e == "" || (usedV contains i)) continue;
					int code = kSmmDCLVeinCode + i;
					if (!(vals contains code) || vals[code] < 0.0) continue;
					float vv = vals[code];
					if (vv >= actionFloor && (bKind < 0 || vv > bVal + 0.0001)) { bKind = 1; bIdx = i; bVal = vv; bTk = 1; bUse = kSmmDCSVeinGems; }
				}
			}
			foreach i, c in roomCands {
				int rm = (pRm contains c.place) ? pRm[c.place] : 0;
				if (rm <= 0) continue;
				int capHere = min(rm, remO);
				float nd = (rN contains c.element) ? rN[c.element] : 0.0;
				float v = c.baseVal; int tk = capHere; float gu = 0.0;
				if (nd > 0.0001 && c.gm > 0.0 && c.repl > c.ask) {
					int ff = floor(nd / c.gm);
					if (ff > 0) { v = c.baseVal + c.gm * (c.repl - c.ask); tk = min(capHere, ff); gu = tk * c.gm; }
					else { v = c.baseVal + min(c.gm, nd) * (c.repl - c.ask); tk = 1; gu = nd; }
				}
				if (v >= minFloor && (bKind < 0 || v > bVal + 0.0001)) { bKind = 2; bIdx = i; bVal = v; bTk = tk; bUse = gu; }
			}
			if (bKind < 0 || bTk <= 0) break;
			if (bKind == 0) {
				usedP[bIdx] = true; if (piles[bIdx].giant) giantUsed = true;
				remB -= 1;
				string el = piles[bIdx].element;
				if (!(prevP contains bIdx) && bUse > 0.0 && (rN contains el)) rN[el] = max(0.0, rN[el] - bUse);
			} else if (bKind == 1) {
				usedV[bIdx] = true; remB -= 1; remO -= 1;
				string el = veinElems[bIdx];
				if (!(prevV contains bIdx) && bUse > 0.0 && (rN contains el)) rN[el] = max(0.0, rN[el] - bUse);
			} else {
				SmmDCLRoomCand ch = roomCands[bIdx];
				int ri = count(roomValsOut);
				if (ri > 0 && roomValsOut[ri - 1] - bVal < 0.0001 && bVal - roomValsOut[ri - 1] < 0.0001) roomCapsOut[ri - 1] += bTk;
				else { roomValsOut[ri] = bVal; roomCapsOut[ri] = bTk; }
				pRm[ch.place] = max(0, pRm[ch.place] - bTk);
				remO = max(0, remO - bTk);
				remB = max(0, remB - bTk);
				if (bUse > 0.0 && (rN contains ch.element)) rN[ch.element] = max(0.0, rN[ch.element] - bUse);
			}
		}
		boolean grew = false;
		foreach pi in usedP {
			string el = piles[pi].element;
			if (!(prevP contains pi) && (museumNeed contains el) && museumNeed[el] > 0) { prevP[pi] = true; grew = true; }
		}
		foreach vi in usedV {
			string el = veinElems[vi];
			if (!(prevV contains vi) && (museumNeed contains el) && museumNeed[el] > 0) { prevV[vi] = true; grew = true; }
		}
		if (!grew) break;
	}
}
void smmDCLJointValuesRuntimeRoomsFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] staticRoomVals, int [int] staticRoomCaps, SmmDCLRoomCand [int] roomCands, int [string] placeRem,
		float lambda, int maxPerElem, int budget, int recBudget, int otherCap, float minFloor, float actionFloor, float tieFloor, int tieRem,
		float [int] vals, boolean [int] sel, int [int] rank, int [int] dup, string [int] usedVeins, float [int] roomValsOut, int [int] roomCapsOut) {
	string [int] activeVeins;
	foreach i, e in veinElems activeVeins[i] = (otherCap == 0) ? "" : e;
	float curLambda = lambda; int curCap = maxPerElem;
	float [int] lastVeinVal; boolean [string] seenMask; boolean anyDropped = false;
	float [int] curRV; int [int] curRC;
	for (int pass = 0; pass < 10; pass++) {
		clear(vals); clear(sel); clear(rank); clear(dup);
		smmDCLJointValuesFrom(piles, activeVeins, ask, museumNeed, replacement, segCap, segVal, curLambda, curCap, vals, sel, rank, dup);
		if (count(roomCands) > 0) {
			smmDCLReconcileRoomsFrom(piles, activeVeins, vals, dup, museumNeed, roomCands, placeRem, recBudget >= 0 ? recBudget : budget, otherCap, minFloor, actionFloor, curRV, curRC);
		} else {
			clear(curRV); clear(curRC);
			foreach i, rv in staticRoomVals curRV[i] = rv;
			foreach i, rc in staticRoomCaps curRC[i] = rc;
		}
		if (otherCap > 0) {
			if (!smmDCSPlanCautiousFrom(curLambda) && count(sel) == 0 && anyDropped) {
				curLambda = kSmmDCSPlanCautious; curCap = 0; anyDropped = false; clear(seenMask); clear(activeVeins);
				foreach i, e in veinElems activeVeins[i] = e;
				continue;
			}
			float [int] vv; int [int] vIdx;
			foreach i, e in activeVeins {
				int code = kSmmDCLVeinCode + i;
				if (e != "" && (vals contains code) && vals[code] >= 0.0) { vv[i] = vals[code]; lastVeinVal[i] = vals[code]; vIdx[count(vIdx)] = i; }
			}
			if (anyDropped) {
				float curThr = count(vIdx) > 0 ? smmDCSOtherThresholdFrom(vv, curRV, curRC, otherCap) : 0.0;
				string [int] candVeins; foreach i, e in activeVeins candVeins[i] = e;
				boolean restored = false;
				foreach i, origE in veinElems {
					if (origE == "" || activeVeins[i] != "") continue;
					if ((lastVeinVal contains i) && lastVeinVal[i] > curThr + 0.000001) { candVeins[i] = origE; restored = true; }
				}
				if (restored) {
					string rsig = smmDCLVeinMaskSigFrom(candVeins);
					if (!(seenMask contains rsig)) { seenMask[rsig] = true; foreach i, e in candVeins activeVeins[i] = e; continue; }
				}
			}
			if (count(vIdx) > 0) {
				float thr = smmDCSOtherThresholdFrom(vv, curRV, curRC, otherCap);
				int slots = smmDCSVeinSlotsFrom(vv, curRV, curRC, otherCap, thr);
				sort vIdx by (rank contains (kSmmDCLVeinCode + value)) ? rank[kSmmDCLVeinCode + value] : 1000000000;
				sort vIdx by -vv[value];
				boolean [int] keepVein; int kept = 0;
				foreach j, vi in vIdx { if (vv[vi] < thr || kept >= slots) break; keepVein[vi] = true; kept += 1; }
				boolean dropped = false;
				foreach j, vi in vIdx if (!(keepVein contains vi)) { activeVeins[vi] = ""; dropped = true; anyDropped = true; }
				if (dropped) { seenMask[smmDCLVeinMaskSigFrom(activeVeins)] = true; continue; }
			}
		}
		if (count(sel) > 0 && !smmDCSPlanCautiousFrom(curLambda)) {
			boolean planOk = (budget < 0 || count(sel) <= budget);
			float minSel = 1000000000000000000.0;
			if (planOk) foreach code in sel { if (!(vals contains code) || vals[code] < minFloor) { planOk = false; break; } minSel = min(minSel, vals[code]); }
			if (planOk && otherCap >= 0) {
				float minSelVein = 1000000000000000000.0; boolean hasSelVein = false;
				foreach i, e in activeVeins {
					int code = kSmmDCLVeinCode + i;
					if (e != "" && (sel contains code) && (vals contains code) && vals[code] >= 0.0) { hasSelVein = true; minSelVein = min(minSelVein, vals[code]); }
				}
				if (hasSelVein) {
					int atOrAbove = 0;
					foreach i, e in activeVeins { int code = kSmmDCLVeinCode + i; if (e != "" && (vals contains code) && vals[code] >= minSelVein - 0.000001) atOrAbove += 1; }
					foreach i, rv in curRV if (rv >= minSelVein - 0.000001) atOrAbove += min(otherCap + 1, (curRC contains i) ? max(0, curRC[i]) : 0);
					if (atOrAbove > otherCap) planOk = false;
				}
			}
			if (planOk && (budget >= 0 || tieRem >= 0)) {
				float [int] comb; boolean giant = false;
				foreach i, p in piles {
					if (p.giant) { if (giant || (dup contains i)) continue; giant = true; }
					float pv = (vals contains i) ? vals[i] : p.value;
					if (pv >= minFloor) comb[count(comb)] = pv;
				}
				float [int] otherAll;
				foreach i, e in activeVeins { int code = kSmmDCLVeinCode + i; if (e != "" && (vals contains code) && vals[code] >= minFloor) otherAll[count(otherAll)] = vals[code]; }
				int capBound = otherCap >= 0 ? otherCap : max(1, max(budget, tieRem) + count(sel) + 1);
				foreach i, rv in curRV if (rv >= minFloor) {
					int rc = min(capBound, (curRC contains i) ? max(0, curRC[i]) : 0);
					for (int k = 0; k < rc; k++) otherAll[count(otherAll)] = rv;
				}
				if (otherCap != 0) {
					sort otherAll by -value;
					foreach i, ov in otherAll { if (otherCap >= 0 && i >= otherCap) break; comb[count(comb)] = ov; }
				}
				if (budget >= 0) {
					int atOrAboveMin = 0; foreach i, cv in comb if (cv >= minSel - 0.000001) atOrAboveMin += 1;
					if (atOrAboveMin > budget) planOk = false;
				}
				if (planOk && tieRem >= 0 && minSel < tieFloor + 1.0) {
					int nBand = 0; float bandLo = max(minFloor, minSel) - 0.000001;
					foreach i, cv in comb if (cv >= bandLo && cv < tieFloor + 1.0) nBand += 1;
					if (nBand > tieRem) planOk = false;
				}
			}
			if (!planOk) {
				curLambda = kSmmDCSPlanCautious; curCap = 0; anyDropped = false; clear(seenMask); clear(activeVeins);
				foreach i, e in veinElems activeVeins[i] = (otherCap == 0) ? "" : e;
				continue;
			}
		}
		break;
	}
	clear(usedVeins); foreach i, e in activeVeins usedVeins[i] = e;
	clear(roomValsOut); clear(roomCapsOut);
	foreach i, rv in curRV roomValsOut[i] = rv;
	foreach i, rc in curRC roomCapsOut[i] = rc;
}
void smmDCLJointValuesRuntimeFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] roomVals, int [int] roomCaps, float lambda, int maxPerElem, int budget, int otherCap, float minFloor,
		float tieFloor, int tieRem, float [int] vals, boolean [int] sel, int [int] rank, int [int] dup, string [int] usedVeins) {
	SmmDCLRoomCand [int] noRC; int [string] noPR; float [int] uRV; int [int] uRC;
	smmDCLJointValuesRuntimeRoomsFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, roomVals, roomCaps, noRC, noPR, lambda, maxPerElem, budget, budget, otherCap, minFloor, minFloor, tieFloor, tieRem, vals, sel, rank, dup, usedVeins, uRV, uRC);
}
void smmDCLJointValuesRuntimeFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] roomVals, int [int] roomCaps, float lambda, int budget, int otherCap, float minFloor,
		float tieFloor, int tieRem, float [int] vals, boolean [int] sel, int [int] rank, int [int] dup, string [int] usedVeins) {
	smmDCLJointValuesRuntimeFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, roomVals, roomCaps, lambda, 0, budget, otherCap, minFloor, tieFloor, tieRem, vals, sel, rank, dup, usedVeins);
}
void smmDCLJointValuesRuntimeFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] roomVals, int [int] roomCaps, float lambda, int budget, int otherCap, float minFloor,
		float [int] vals, boolean [int] sel, int [int] rank, int [int] dup) {
	string [int] usedVeins;
	smmDCLJointValuesRuntimeFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, roomVals, roomCaps, lambda, 0, budget, otherCap, minFloor, floor(minFloor), -1, vals, sel, rank, dup, usedVeins);
}
void smmDCLJointValuesBudgetFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float lambda, int budget, float [int] vals, boolean [int] sel, int [int] rank, int [int] dup) {
	float [int] noRooms; int [int] noCaps; string [int] usedVeins;
	smmDCLJointValuesRuntimeFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, noRooms, noCaps, lambda, 0, budget, -1, 0.0, 0.0, -1, vals, sel, rank, dup, usedVeins);
}
record SmmDCLAction { boolean isVein; SmmDCLPile pile; string pos; string element; float value; int rank; boolean planned; };
SmmDCLAction [int] smmDCLUnifiedActionsRoomsFrom(SmmDCLPile [int] piles, string [int] veins, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] staticRoomVals, int [int] staticRoomCaps, SmmDCLRoomCand [int] roomCands, int [string] placeRem,
		float lambda, int maxPerElem, int budget, int otherCap, float minFloor, float tieFloor, int tieRem) {
	float [int] vals; boolean [int] sel; int [int] rank; int [int] dup; string [int] usedVeins; float [int] outRV; int [int] outRC;
	smmDCLJointValuesRuntimeRoomsFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, staticRoomVals, staticRoomCaps, roomCands, placeRem, lambda, maxPerElem, budget, budget, otherCap, minFloor, minFloor, tieFloor, tieRem, vals, sel, rank, dup, usedVeins, outRV, outRC);
	SmmDCLAction [int] actions; boolean [string] dupPos;
	foreach i, p in piles {
		float v = (vals contains i) ? vals[i] : p.value;
		int rk = (rank contains i) ? rank[i] : 1000000000;
		actions[count(actions)] = new SmmDCLAction(false, new SmmDCLPile(p.pos, p.element, p.distance, p.giant, v, p.gems), p.pos, p.element, v, rk, sel contains i);
		if (dup contains i) dupPos[p.pos] = true;
	}
	foreach i, pos in veins {
		int code = kSmmDCLVeinCode + i;
		if (!(vals contains code) || vals[code] < 0.0) continue;
		int rk = (rank contains code) ? rank[code] : 1000000000;
		string el = (veinElems contains i) ? veinElems[i] : "";
		actions[count(actions)] = new SmmDCLAction(true, new SmmDCLPile(), pos, el, vals[code], rk, sel contains code);
	}
	sort actions by value.rank;
	sort actions by -value.value;
	if (budget < 0) return actions;
	float [int] roomSlots; int roomBound = otherCap >= 0 ? min(budget, otherCap) : budget;
	if (roomBound > 0) {
		foreach i, rv in outRV if (rv >= minFloor) {
			int rc = min(roomBound, (outRC contains i) ? max(0, outRC[i]) : 0);
			for (int k = 0; k < rc; k++) roomSlots[count(roomSlots)] = rv;
		}
		sort roomSlots by -value;
	}
	SmmDCLAction [int] kept; int remBudget = budget; int remOther = otherCap >= 0 ? otherCap : budget; int rIdx = 0;
	foreach ai, act in actions {
		if (!act.isVein && act.pile.giant && (dupPos contains act.pos)) { kept[count(kept)] = act; continue; }
		while (rIdx < count(roomSlots) && remBudget > 0 && remOther > 0 && roomSlots[rIdx] > act.value + 0.000001) { remBudget -= 1; remOther -= 1; rIdx += 1; }
		if (remBudget <= 0) break;
		if (act.isVein) { if (remOther <= 0) continue; remOther -= 1; }
		kept[count(kept)] = act; remBudget -= 1;
	}
	return kept;
}
SmmDCLAction [int] smmDCLUnifiedActionsFrom(SmmDCLPile [int] piles, string [int] veins, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] roomVals, int [int] roomCaps, float lambda, int maxPerElem, int budget, int otherCap, float minFloor,
		float tieFloor, int tieRem) {
	SmmDCLRoomCand [int] noRC; int [string] noPR;
	return smmDCLUnifiedActionsRoomsFrom(piles, veins, veinElems, ask, museumNeed, replacement, segCap, segVal, roomVals, roomCaps, noRC, noPR, lambda, maxPerElem, budget, otherCap, minFloor, tieFloor, tieRem);
}
SmmDCLAction [int] smmDCLUnifiedActionsFrom(SmmDCLPile [int] piles, string [int] veins, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] roomVals, int [int] roomCaps, float lambda, int budget, int otherCap, float minFloor, float tieFloor, int tieRem) {
	return smmDCLUnifiedActionsFrom(piles, veins, veinElems, ask, museumNeed, replacement, segCap, segVal, roomVals, roomCaps, lambda, 0, budget, otherCap, minFloor, tieFloor, tieRem);
}
SmmDCLAction [int] smmDCLUnifiedActionsFrom(SmmDCLPile [int] piles, string [int] veins, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] roomVals, int [int] roomCaps, float lambda, int budget, int otherCap, float minFloor) {
	return smmDCLUnifiedActionsFrom(piles, veins, veinElems, ask, museumNeed, replacement, segCap, segVal, roomVals, roomCaps, lambda, 0, budget, otherCap, minFloor, floor(minFloor), -1);
}
void smmDCLJointSlopesCapFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, int maxPrefix, float [int] slopesOut, int [int] capsOut) {
	float [int] raw; int [string, int] chain; int [int] rank; int [int] dup;
	smmDCLJointRawFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, raw, chain, rank, dup);
	foreach e in chain { int [int] idx; foreach k, code in chain[e] idx[k] = code; smmDCSPlanSlopesCapFrom(raw, idx, maxPrefix, slopesOut, capsOut); }
}
void smmDCLJointSlopesFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] out) {
	int [int] unusedCaps; smmDCLJointSlopesCapFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, 0, out, unusedCaps);
}
SmmDCLPile [int] smmDCLPilesAtShadowPricePlanFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float lambda, int budget) {
	float [int] vals; boolean [int] sel; int [int] rank; int [int] dup;
	smmDCLJointValuesBudgetFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, lambda, budget, vals, sel, rank, dup);
	int [int] byRank; foreach i in piles byRank[count(byRank)] = i;
	sort byRank by (rank contains value) ? rank[value] : 1000000000;
	SmmDCLPile [int] out;
	foreach r, i in byRank { SmmDCLPile p = piles[i]; out[count(out)] = new SmmDCLPile(p.pos, p.element, p.distance, p.giant, vals[i], p.gems); }
	sort out by -value.value + index / 1000000.0;
	return out;
}
SmmDCLPile [int] smmDCLPilesAtShadowPricePlanFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float lambda) {
	return smmDCLPilesAtShadowPricePlanFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, lambda, -1);
}
SmmDCLPile [int] smmDCLPilesAtShadowPriceSegFrom(SmmDCLPile [int] piles, float [string] ask, int [string] museumNeed, float [string] replacement, int [string, int] segCap, float [string, int] segVal) {
	string [int] none; return smmDCLPilesAtShadowPricePlanFrom(piles, none, ask, museumNeed, replacement, segCap, segVal, kSmmDCSPlanCautious);
}
record SmmDCLRankEntry { float v; boolean sel; };
boolean smmDCLPlanRankedFrom(SmmDCLPile [int] piles, float [int] vals, boolean [int] sel, int [int] dup, string [int] veinElems,
		float [int] roomVals, int [int] roomCaps, int maxTurns, int otherCap, float minValue,
		int turns, float voa, float extras, float ticket, float [int] rankedOut) {
	clear(rankedOut); int lim = max(0, maxTurns);
	SmmDCLRankEntry [int] all; SmmDCLRankEntry [int] other; boolean giant = false;
	foreach i, p in piles {
		if (p.giant) { if (giant || (dup contains i)) continue; giant = true; }
		all[count(all)] = new SmmDCLRankEntry((vals contains i) ? vals[i] : p.value, sel contains i);
	}
	float minSelVein = 1000000000000000000.0;
	foreach i, e in veinElems {
		int code = kSmmDCLVeinCode + i; float v = (vals contains code) ? vals[code] : -1.0;
		if (v < 0.0) continue;
		boolean s = sel contains code; if (s) minSelVein = min(minSelVein, v);
		other[count(other)] = new SmmDCLRankEntry(v, s);
	}
	foreach i, v in roomVals {
		int c = min(lim, (roomCaps contains i) ? max(0, roomCaps[i]) : 0);
		for (int j = 0; j < c; j++) other[count(other)] = new SmmDCLRankEntry(v, false);
	}
	int atOrAbove = 0; foreach i, x in other if (x.v >= minSelVein) atOrAbove += 1;
	boolean ok = atOrAbove <= max(0, otherCap);
	SmmDCLRankEntry [int] otherSorted; foreach i, x in other otherSorted[count(otherSorted)] = x;
	sort otherSorted by -value.v;
	foreach i, x in otherSorted { if (i >= max(0, otherCap)) break; all[count(all)] = x; }
	sort all by -value.v;
	int selIn = 0; int lastSel = -1; float minSel = 1000000000000000000.0;
	foreach i, x in all {
		if (i >= lim) break;
		if (x.v < minValue) continue;
		rankedOut[count(rankedOut)] = x.v;
		if (x.sel) { selIn += 1; lastSel = count(rankedOut) - 1; minSel = min(minSel, x.v); }
	}
	if (selIn < count(sel)) return false;
	if (count(sel) == 0) return ok;
	SmmDCSplit s = smmDCSTurnSplitFrom(rankedOut, turns, voa, extras, ticket);
	if (lastSel >= s.k) return false;
	float band = floor(s.outside);
	if (minSel >= band + 1.0) return ok;
	int nBand = 0; foreach i, v in rankedOut if (v >= band) nBand += 1;
	return ok && nBand <= s.k;
}
float smmDCLPlanBestCapRoomsFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] staticRoomVals, int [int] staticRoomCaps, SmmDCLRoomCand [int] roomCands, int [string] placeRem,
		int maxTurns, int otherCap, float minValue, int turns, float voa, float extras, float ticket, float [int] rankedOut, int [int] capOut) {
	string [int] activeVeins; foreach i, e in veinElems activeVeins[i] = (otherCap <= 0) ? "" : e;
	boolean [string] seenMask; boolean [string] seenCand; float [int] cands; int [int] candCaps;
	cands[0] = kSmmDCSPlanCautious; candCaps[0] = 0; seenMask[smmDCLVeinMaskSigFrom(activeVeins)] = true;
	float [int] initSlopes; int [int] initCaps;
	smmDCLJointSlopesCapFrom(piles, activeVeins, ask, museumNeed, replacement, segCap, segVal, max(0, turns), initSlopes, initCaps);
	foreach i, s0 in initSlopes { int k = count(cands); cands[k] = s0; candCaps[k] = initCaps[i]; }
	float bestL = kSmmDCSPlanCautious; int bestCap = 0; float bestObj = 0.0; boolean have = false; clear(rankedOut);
	int ci = 0;
	while (ci < count(cands)) {
		float l = smmDCSPlanRoundFrom(cands[ci]); int pCap = smmDCSPlanCautiousFrom(l) ? 0 : candCaps[ci]; ci += 1;
		string lk = (smmDCSPlanCautiousFrom(l) ? "cautious" : round(l * 1000.0).to_string()) + "|" + pCap;
		if (seenCand contains lk) continue;
		seenCand[lk] = true;
		float [int] vals; boolean [int] sel; int [int] rank; int [int] dup; string [int] usedVeins; float [int] outRV; int [int] outRC;
		float actionFloor = max(minValue, ticket <= 0.0 ? voa : 0.0);
		smmDCLJointValuesRuntimeRoomsFrom(piles, activeVeins, ask, museumNeed, replacement, segCap, segVal, staticRoomVals, staticRoomCaps, roomCands, placeRem, l, pCap, -1, max(0, turns), max(0, otherCap), minValue, actionFloor, floor(minValue), -1, vals, sel, rank, dup, usedVeins, outRV, outRC);
		string msig = smmDCLVeinMaskSigFrom(usedVeins);
		if (!(seenMask contains msig)) {
			seenMask[msig] = true; float [int] extraSlopes; int [int] extraCaps;
			smmDCLJointSlopesCapFrom(piles, usedVeins, ask, museumNeed, replacement, segCap, segVal, max(0, turns), extraSlopes, extraCaps);
			foreach ei, es in extraSlopes { int k = count(cands); cands[k] = es; candCaps[k] = extraCaps[ei]; }
		}
		if (!smmDCSPlanCautiousFrom(l) && count(sel) == 0) continue;
		float [int] ranked;
		if (!smmDCLPlanRankedFrom(piles, vals, sel, dup, usedVeins, outRV, outRC, maxTurns, otherCap, minValue, turns, voa, extras, ticket, ranked)) continue;
		SmmDCSplit s = smmDCSTurnSplitFrom(ranked, turns, voa, extras, ticket);
		if (!have || s.objective > bestObj + 0.0001 || (s.objective >= bestObj - 0.0001 && l > bestL)) {
			have = true; bestObj = s.objective; bestL = l; bestCap = pCap;
			clear(rankedOut); foreach i, v in ranked rankedOut[i] = v;
		}
	}
	capOut[0] = bestCap; return bestL;
}
float smmDCLPlanBestCapFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] roomVals, int [int] roomCaps, int maxTurns, int otherCap,
		float minValue, int turns, float voa, float extras, float ticket, float [int] rankedOut, int [int] capOut) {
	SmmDCLRoomCand [int] noRC; int [string] noPR;
	return smmDCLPlanBestCapRoomsFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, roomVals, roomCaps, noRC, noPR, maxTurns, otherCap, minValue, turns, voa, extras, ticket, rankedOut, capOut);
}
float smmDCLPlanBestFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] roomVals, int [int] roomCaps, int maxTurns, int otherCap,
		float minValue, int turns, float voa, float extras, float ticket, float [int] rankedOut) {
	int [int] capOut;
	return smmDCLPlanBestCapFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, roomVals, roomCaps, maxTurns, otherCap, minValue, turns, voa, extras, ticket, rankedOut, capOut);
}
float smmDCLPlanExtraFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement,
		int [string, int] segCap, float [string, int] segVal, float [int] roomVals, int [int] roomCaps, int maxTurns, int otherCap,
		float minValue, int turns, float voa, float extras, float ticket, int step) {
	int st = max(1, step); int t = max(0, turns); float [int] r0; float [int] r1;
	smmDCLPlanBestFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, roomVals, roomCaps, maxTurns, otherCap, minValue, t, voa, extras, ticket, r0);
	smmDCLPlanBestFrom(piles, veinElems, ask, museumNeed, replacement, segCap, segVal, roomVals, roomCaps, maxTurns, otherCap, minValue, t + st, voa, extras, ticket, r1);
	return max(0.0, (smmDCSTurnSplitFrom(r1, t + st, voa, extras, ticket).objective - smmDCSTurnSplitFrom(r0, t, voa, extras, ticket).objective) / st);
}
SmmDCLPile [int] smmDCLPilesAtShadowPriceFrom(SmmDCLPile [int] piles, float [string] ask, int [string] museumNeed, float [string] replacement, int [string] sinkCap, float [string] sinkVal) {
	int [string, int] c; float [string, int] v;
	foreach e, n in sinkCap c[e, 0] = n; foreach e, x in sinkVal v[e, 0] = x;
	return smmDCLPilesAtShadowPriceSegFrom(piles, ask, museumNeed, replacement, c, v);
}
SmmDCLPile [int] smmDCLPilesAtShadowPriceFrom(SmmDCLPile [int] ps,float [string] ask,int [string] mN,float [string] rp){
int [int] ord;foreach i in ps ord[count(ord)]=i;sort ord by -ps[value].gems;
int [string] lf;foreach e,n in mN lf[e]=max(0,n);SmmDCLPile [int] o;boolean gS=false;
foreach j,i in ord {
SmmDCLPile p=ps[i];float a=(ask contains p.element) ? ask[p.element] : 0.0;
int nd=(lf contains p.element) ? lf[p.element] : 0;float r=(rp contains p.element) ? rp[p.element] : 0.0;
if (a<=0.0&&(nd<=0||r<=0.0)){o[count(o)]=new SmmDCLPile(p.pos,p.element,p.distance,p.giant,-1.0,p.gems);continue;}
boolean cnt=!p.giant||!gS;if (p.giant) gS=true;if (cnt) lf[p.element]=max(0,nd - ceil(p.gems));
o[count(o)]=new SmmDCLPile(p.pos,p.element,p.distance,p.giant,smmDCSGemBatchValueFrom(p.gems,nd,r,a),p.gems);
}
sort o by -(value.value - value.distance/1000.0);return o;
}
float smmDCLGemYieldTodayFrom(SmmDCLTurn [string] log, string today, string gemName) {
	float n = 0.0; string prefix = gemName + ":";
	foreach key, t in log {
		if (length(key) < 8 || key.substring(0, 8) != today || !t.items.contains_text(prefix)) continue;
		foreach i, part in split_string(t.items, ",")
			if (part.starts_with(prefix) && is_integer(part.substring(length(prefix)))) n += part.substring(length(prefix)).to_int();
	}
	return n;
}
// Expected daily gem yield for P(e) part (b) deadline checks: average over up
// to the 7 newest prior logged days (< today, counting 0-drop logged days),
// staying stationary during today's run; falls back to fallbackYield on Day 1
// or when prior days logged 0 of that gem.
float smmDCLGemYieldRateFrom(SmmDCLTurn [string] log, string today, string gemName, float fallbackYield) {
	float [string] byDay; string prefix = gemName + ":";
	foreach key, t in log {
		if (length(key) < 8) continue;
		string d = key.substring(0, 8);
		if (!smmDCSValidDateFrom(d) || (today != "" && d >= today)) continue;
		if (!(byDay contains d)) byDay[d] = 0.0;
		if (!t.items.contains_text(prefix)) continue;
		foreach i, part in split_string(t.items, ",")
			if (part.starts_with(prefix) && is_integer(part.substring(length(prefix)))) byDay[d] += part.substring(length(prefix)).to_int();
	}
	if (count(byDay) > 0) {
		string [int] dates; foreach d in byDay dates[count(dates)] = d;
		sort dates by -value.to_int();
		int n = min(7, count(dates)); float sum = 0.0;
		for (int i = 0; i < n; i++) sum += byDay[dates[i]];
		float avg = sum / n.to_float();
		if (avg > 0.0) return avg;
	}
	return max(0.0, fallbackYield);
}
// Day-1 / zero-history fallback: remaining executable map yield of `elem` over
// at most `turnCap` turns (counting at most one Giant Vein and skipping spent
// or already-invalidated/visited positions).
float smmDCLMapGemPotentialFrom(SmmDCLMapRow [string] rows, boolean giantTried, string elem, int turnCap, boolean [string] skip) {
	int lim = max(0, turnCap);
	if (lim <= 0 || elem == "") return 0.0;
	string want = elem.to_lower_case();
	float [int] yields; float bestGiant = 0.0;
	foreach pos, row in rows {
		if (row.spent || !smmDCLPosOk(pos) || (skip contains pos)) continue;
		if (row.poiKey == "gembonanza") {
			if (!giantTried && row.element.to_lower_case() == want) bestGiant = max(bestGiant, smmDCLGiantVeinGems());
		} else if (row.poiKey == "trial") {
			if (smmDCLPileElement(row.poiTitle) == want) yields[count(yields)] = smmDCLPileGems(pos, row.distance);
		} else if (row.poiKey == "vein") {
			if (row.element.to_lower_case() == want) yields[count(yields)] = kSmmDCSVeinGems;
		}
	}
	if (bestGiant > 0.0) yields[count(yields)] = bestGiant;
	sort yields by -value;
	float total = 0.0;
	foreach i, g in yields { if (i >= lim) break; total += g; }
	return total;
}
void smmDCLSinkMapsNow(float [string] ask, int [string, int] segCap, float [string, int] segVal, boolean cachedOnly) {
	if (cachedOnly || smmDSetting("crimboApprovedSinks") == "") return;
	smmDCLReadLog();
	string today = smmGameDate();
	boolean hasMap = smmDCLHasLiveMap();
	SmmDCLMapRow [string] rows; boolean [string] skip;
	if (hasMap) {
		rows = smmDCLMapRows();
		foreach pos in smmDCLInvalidSet() skip[pos] = true;
		foreach pos in smmDCLRunVisited skip[pos] = true;
	}
	boolean giantTried = smmDGet(kSmmDCLGiantKey) == "true";
	int turnCap = max(1, smmDCTurns());
	foreach elem in ask {
		string gemName = smmDCLElementGem(elem); int [int] c; float [int] v;
		float mapPot = hasMap ? smmDCLMapGemPotentialFrom(rows, giantTried, elem, turnCap, skip) : 0.0;
		float rate = smmDCLGemYieldRateFrom(smmDCLLog, today, gemName, smmDCLGemYieldTodayFrom(smmDCLLog, today, gemName) + mapPot);
		smmDCSinkSegsForNow(smmDCItem(gemName), rate, smmDCLMuseumNeedNow(elem), c, v);
		foreach i, n in c { segCap[elem, i] = n; segVal[elem, i] = (v contains i) ? v[i] : 0.0; }
	}
}
void smmDCLGemInputsNow(boolean [string] elems, float [string] ask, int [string] need, float [string] repl,
		int [string, int] segCap, float [string, int] segVal, boolean cachedOnly) {
	foreach e in elems { ask[e] = smmDCLGemAskNow(e, cachedOnly); need[e] = smmDCLMuseumNeedNow(e); if (need[e] > 0) repl[e] = smmDCLGemReplacementNow(e, cachedOnly); }
	smmDCLSinkMapsNow(ask, segCap, segVal, cachedOnly);
}
string [int] smmDCLVeinElemsFrom(string [int] veins) {
	SmmDCLMapRow [string] rows = smmDCLMapRows(); string [int] elems;
	foreach i, pos in veins { string e = (rows contains pos) ? rows[pos].element.to_lower_case() : ""; elems[i] = (e != "" && smmDCLElementGem(e) != "") ? e : ""; }
	return elems;
}
int smmDCLOtherCapSafeNow() {
	int rem = max(0, smmDCTurns() - max(0, smmDGet(kSmmDCLTurnsKey).to_int() - smmDGet(kSmmDCLPileSpentKey).to_int()));
	int pb = smmDCLPlanBudgetNow();
	return pb >= 0 ? min(pb, rem) : rem;
}
SmmDCLPile [int] smmDCLPilesAtShadowPriceNow(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask, boolean cachedOnly) {
	int [string] need; float [string] repl;
	foreach elem in ask { need[elem] = smmDCLMuseumNeedNow(elem); if (need[elem] > 0) repl[elem] = smmDCLGemReplacementNow(elem, cachedOnly); }
	int [string, int] segCap; float [string, int] segVal; smmDCLSinkMapsNow(ask, segCap, segVal, cachedOnly);
	float [int] noRV; int [int] noRC; SmmDCLRoomCand [int] rC; int [string] pR; int otherCap = cachedOnly ? smmDCTurns() : smmDCLOtherCapSafeNow();
	if (!cachedOnly) smmDCLRoomCandidatesNow(smmDCLSplitOn(), ask, need, repl, rC, pR);
	float [int] vals; boolean [int] sel; int [int] rank; int [int] dup; string [int] usedVeinsP; float [int] uRV; int [int] uRC;
	int pb = smmDCLPlanBudgetNow();
	smmDCLJointValuesRuntimeRoomsFrom(piles, veinElems, ask, need, repl, segCap, segVal, noRV, noRC, rC, pR, smmDCLPlanLambdaNow(), smmDCLPlanCapNow(), pb, pb, otherCap, smmDCLFloorNow(), smmDCLFloorNow(), floor(smmDCLFloorNow()), -1, vals, sel, rank, dup, usedVeinsP, uRV, uRC);
	int [int] byRank; foreach i in piles byRank[count(byRank)] = i;
	sort byRank by (rank contains value) ? rank[value] : 1000000000;
	SmmDCLPile [int] out;
	foreach r, i in byRank { SmmDCLPile p = piles[i]; out[count(out)] = new SmmDCLPile(p.pos, p.element, p.distance, p.giant, vals[i], p.gems); }
	sort out by -value.value + index / 1000000.0;
	return out;
}
SmmDCLPile [int] smmDCLPilesAtShadowPriceNow(SmmDCLPile [int] ps,float [string] ask,boolean cO){
int [string] nd;float [string] rp;foreach e in ask {nd[e]=smmDCLMuseumNeedNow(e);if (nd[e]>0) rp[e]=smmDCLGemReplacementNow(e,cO);}
if (!cO && smmDSetting("crimboApprovedSinks") != "") {
	int [string, int] segCap; float [string, int] segVal; smmDCLSinkMapsNow(ask, segCap, segVal, cO);
	string [int] none; return smmDCLPilesAtShadowPricePlanFrom(ps, none, ask, nd, rp, segCap, segVal, kSmmDCSPlanCautious);
}
return smmDCLPilesAtShadowPriceFrom(ps,ask,nd,rp);
}
float smmDCLDietFloorNow(){return smmDCSFloorFrom(smmDCLSplitOn(),false,0.0,smmDGet("smm.daily.crimboStopValue"),smmDSettingInt("crimboStopValue"),smmDCEffectiveTurnValue());}
float [int] smmDCLVeinValuesNow(string [int] vs,SmmDCLPile [int] ps,boolean cO){
if (!cO && smmDSetting("crimboApprovedSinks") != "") {
	string [int] elems = smmDCLVeinElemsFrom(vs); boolean [string] want;
	foreach i, e in elems if (e != "") want[e] = true;
	float [string] ask; int [string] need; float [string] repl; int [string, int] segCap; float [string, int] segVal;
	smmDCLGemInputsNow(want, ask, need, repl, segCap, segVal, cO);
	float [int] noRV; int [int] noRC; SmmDCLRoomCand [int] rC; int [string] pR; int vOtherCap = smmDCLOtherCapSafeNow();
	smmDCLRoomCandidatesNow(smmDCLSplitOn(), ask, need, repl, rC, pR);
	float [int] vals; boolean [int] sel; int [int] rank; int [int] dup; string [int] usedVeinsV; float [int] uRV; int [int] uRC;
	int pbV = smmDCLPlanBudgetNow();
	smmDCLJointValuesRuntimeRoomsFrom(ps, elems, ask, need, repl, segCap, segVal, noRV, noRC, rC, pR, smmDCLPlanLambdaNow(), smmDCLPlanCapNow(), pbV, pbV, vOtherCap, smmDCLFloorNow(), smmDCLFloorNow(), floor(smmDCLFloorNow()), -1, vals, sel, rank, dup, usedVeinsV, uRV, uRC);
	float [int] out; foreach i in vs out[i] = (vals contains (kSmmDCLVeinCode + i)) ? vals[kSmmDCLVeinCode + i] : -1.0;
	return out;
}
SmmDCLMapRow [string] rs=smmDCLMapRows();string [int] els;float [string] a;int [string] nd;float [string] rp;
foreach i,pos in vs {
string e=(rs contains pos) ? rs[pos].element.to_lower_case() : "";els[i]=e;
if (e==""||(a contains e)||smmDCLElementGem(e)=="") continue;
a[e]=smmDCLGemAskNow(e,cO);nd[e]=smmDCLMuseumNeedNow(e);rp[e]=nd[e]>0 ? smmDCLGemReplacementNow(e,cO) : 0.0;
}
float fl=smmDCLSplitOn() ? (cO ? smmDCLDietFloorNow() : smmDCLFloorNow()) : smmDCEffectiveTurnValue();boolean g=false;
foreach i,p in ps {if (!(nd contains p.element)||p.value<fl) continue;if (p.giant){if (g) continue;g=true;} nd[p.element]=max(0,nd[p.element] - ceil(p.gems));}
return smmDCSVeinValuesFrom(els,a,nd,rp);
}
SmmDCLPile [int] smmDCLCurveWithVeinsNow(SmmDCLPile [int] ps,int vC){
SmmDCLPile [int] o;foreach i,p in ps o[count(o)]=p;if (!smmDCLHasLiveMap()||vC<=0) return o;
string [int] lV=smmDCLExecutableVeins();float [int] vl=smmDCLVeinValuesNow(lV,ps,true);SmmDCLMapRow [string] rs=smmDCLMapRows();SmmDCLPile [int] vs;
foreach i,pos in lV if ((vl contains i)&&vl[i]>0.0) vs[count(vs)]=new SmmDCLPile(pos,(rs contains pos)?rs[pos].element:"",0.0,false,vl[i],kSmmDCSVeinGems);
sort vs by -value.value;foreach i,v in vs{if (i>=vC) break;o[count(o)]=v;} sort o by -value.value;return o;
}

SmmDCLPile [int] smmDCLPrFilterFrom(SmmDCLPile [int] piles, boolean [string] skip, int [string] ceilings) {
	SmmDCLPile [int] out;
	foreach i, p in piles {
		if (skip contains p.pos) continue;
		if (!p.giant && (ceilings contains p.element) && smmDCSCeilingSkipFrom(p.gems, ceilings[p.element])) continue;
		out[count(out)] = p;
	}
	return out;
}
boolean [string] smmDCLPrSkipNow(SmmDCLMapRow [string] rows) {
	boolean [string] skip;
	foreach pos in smmDCLRunVisited skip[pos] = true;
	foreach pos in smmDCLRunUnknown skip[pos] = true;
	string today = smmGameDate();
	foreach pos, e in smmDCLUnknownSeenNow() {
		string sigNow = (rows contains pos) ? smmDCSRowSigFrom(rows[pos].poiKey, rows[pos].poiTitle, rows[pos].element) : "";
		if (smmDCSDeadExcludedFrom(e, sigNow, today)) skip[pos] = true;
	}
	return skip;
}

SmmDCLPile [int] smmDCLRawExecutablePiles(float [string] gemValues) {
	SmmDCLPile [int] none;
	if (!smmDCLHasLiveMap()) return none;
	boolean [string] invalid = smmDCLInvalidSet();
	string [string] deferred = smmDCLDeferredMap();
	SmmDCLUnknownEntry [string] unknowns = smmDCLUnknownMap();
	int curRev = smmDCLMapRevNow();
	boolean any = false; // no price lookups unless the map has an executable pile
	boolean giantTried = smmDGet(kSmmDCLGiantKey) == "true";
	int [string] capCache;
	foreach pos, row in smmDCLMapRows() {
		if (row.spent || !smmDCLPosOk(pos) || smmDCLPosExcluded(pos, invalid, deferred, unknowns, curRev, capCache)) continue;
		if ((row.poiKey == "gembonanza" && !giantTried) || (row.poiKey == "trial" && smmDCLPileElement(row.poiTitle) != "")) { any = true; break; }
	}
	if (!any) return none;
	boolean atShadow = smmDCLSplitOn();
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze] gemValues[elem] = atShadow ? smmDCLGemAskNow(elem, false) : smmDCLGemValue(elem);
	// Plan v5 2.1 (#471): with the split off, a Giant Vein is 620 x P(e) (a): the day's searched ask, or
	// without one today's rule with no haircut (smmDCLGemRawAskNow); gemValues only where neither gives
	// a price. With the split on it keeps the shadow price, which the split owns (P6).
	float [string] giantValues;
	if (!atShadow && smmDCLGiantNewOn() && !giantTried)
		foreach pos, row in smmDCLMapRows() {
			string ge = row.element.to_lower_case();
			if (row.poiKey != "gembonanza" || row.spent || (giantValues contains ge) || smmDCLElementGem(ge) == "") continue;
			float pe = smmDCLGemRawAskNow(ge);
			if (pe > 0.0) giantValues[ge] = pe;
		}
	SmmDCLPile [int] piles = smmDCLPilesFrom(smmDCLMapRows(), giantTried, gemValues, giantValues, invalid, deferred, unknowns, curRev);
	if (smmDCLSwitch(kSmmDCSwitchResistBoost)) piles = smmDCLPrFilterFrom(piles, smmDCLPrSkipNow(smmDCLMapRows()), smmDCLResCeilings());
	return piles;
}
SmmDCLPile [int] smmDCLExecutablePiles() {
	float [string] gemValues;
	SmmDCLPile [int] piles = smmDCLRawExecutablePiles(gemValues);
	if (count(piles) == 0 || !smmDCLSplitOn()) return piles;
	return smmDSetting("crimboApprovedSinks") != "" ? smmDCLPilesAtShadowPriceNow(piles, smmDCLVeinElemsFrom(smmDCLExecutableVeins()), gemValues, false) : smmDCLPilesAtShadowPriceNow(piles, gemValues, false);
}
// The split line's pile supply (plan v5 Definitions, #526): gem piles the map still offers today, the shared list
// less used, spent and excluded positions, as smmDCLRawExecutablePiles counts them; the Giant Vein is not a pile.
int smmDCLPileSupplyNow() {
	if (!smmDCLHasLiveMap()) return 0;
	boolean [string] invalid = smmDCLInvalidSet(); string [string] deferred = smmDCLDeferredMap();
	SmmDCLUnknownEntry [string] unknowns = smmDCLUnknownMap(); int curRev = smmDCLMapRevNow(); int [string] capCache; int n = 0;
	foreach pos, row in smmDCLMapRows() {
		if (row.spent || row.poiKey != "trial" || smmDCLPileElement(row.poiTitle) == "" || !smmDCLPosOk(pos)) continue;
		if (!smmDCLPosExcluded(pos, invalid, deferred, unknowns, curRev, capCache)) n += 1;
	}
	return n;
}
int smmDCLTieLimitNow();
int smmDCLTiesUsedNow();
SmmDCLAction [int] smmDCLUnifiedActionsNow(boolean bounded, int stopAt, float stopFloor) {
	SmmDCLAction [int] empty;
	if (!smmDCLHasLiveMap()) return empty;
	float [string] unusedGemValues;
	SmmDCLPile [int] piles = smmDCLRawExecutablePiles(unusedGemValues);
	string [int] liveVeins = smmDCLExecutableVeins();
	string [int] veinElems = smmDCLVeinElemsFrom(liveVeins);
	boolean [string] want;
	foreach i, p in piles if (smmDCLElementGem(p.element) != "") want[p.element] = true;
	foreach i, e in veinElems if (e != "") want[e] = true;
	float [string] ask; int [string] need; float [string] repl; int [string, int] segCap; float [string, int] segVal;
	smmDCLGemInputsNow(want, ask, need, repl, segCap, segVal, false);
	int stepCap = bounded ? max(0, my_adventures() - max(0, stopAt)) : max(0, my_adventures() - smmDSettingInt("garboLeaveTurns"));
	int pb = smmDCLPlanBudgetNow();
	int budget = pb >= 0 ? min(pb, stepCap) : stepCap;
	int otherCap = min(stepCap, smmDCLOtherCapSafeNow());
	float [int] noRV; int [int] noRC; SmmDCLRoomCand [int] rC; int [string] pR;
	smmDCLRoomCandidatesNow(smmDCLSplitOn(), ask, need, repl, rC, pR);
	int tieLimit = smmDCLTieLimitNow();
	int tieRem = tieLimit >= 0 ? max(0, tieLimit - smmDCLTiesUsedNow()) : -1;
	return smmDCLUnifiedActionsRoomsFrom(piles, liveVeins, veinElems, ask, need, repl, segCap, segVal, noRV, noRC, rC, pR, smmDCLPlanLambdaNow(), smmDCLPlanCapNow(), budget, otherCap, stopFloor, floor(stopFloor), tieRem);
}

// Piles worth an adventure at today's turn value. A Giant Vein counts once.
int smmDCLWorthPiles(SmmDCLPile [int] piles, float stopFloor) {
	int n = 0;
	boolean giant = false;
	foreach i, pile in piles {
		if (pile.value < stopFloor) continue;
		if (pile.giant) {
			if (giant) continue;
			giant = true;
		}
		n += 1;
	}
	return n;
}

// The day's labyrinth cap: crimboTurns for veins and rooms, plus the turns
// already spent on piles, plus one for each pile still worth a turn. Piles
// taken by other players shrink it, newly mapped ones grow it, and spare
// pile turns never go to veins or rooms (smmDCLOtherBudget).
int smmDCLCap(int crimboTurns, int pileSpent, int pileTurns) {
	return max(0, crimboTurns) + max(0, pileSpent) + max(0, pileTurns);
}
// What veins and rooms may still spend: never more than crimboTurns of their own.
int smmDCLOtherBudget(int budget, int crimboTurns, int spentToday, int pileSpent) {
	return max(0, min(budget, max(0, crimboTurns) - max(0, spentToday - max(0, pileSpent))));
}
int smmDCLPileSpent() { return smmDGet(kSmmDCLPileSpentKey).to_int(); }
// Cached for the run (a full map scan, smmDCLPileTurnsCache): -1 until
// counted; reset when the map is refreshed, one less for each pile visited.
boolean smmDCLSplitDayNow(){return smmDCLMapDownNow()||smmDCLSplitStateNow().ok||(smmDCLLocation()!=$location[none]&&smmDGet(kSmmDCTrialKey)=="true");}
boolean smmDCLOutsideAccessNow(){return !smmDCSHasNoBarfFrom(smmDSetting("garboArgs"))&&(get_property("stenchAirportAlways")=="true"||get_property("_stenchAirportToday")=="true");}
float smmDCLOutsideRefNow(){return smmDCLOutsideAccessNow() ? smmDCEffectiveTurnValue().to_float() : 0.0;}
boolean smmDCLSplitSwapNow(){string id=smmDCLSplitIdNow();return id!=""&&smmDGet(kSmmDCLSplitSwapKey)==id+"|1";}
float smmDCLTargetFloorNow(){return smmDCSTargetFloorFrom(smmDCLSplitOn(),smmDCLOutsideAccessNow(),smmDCLFloorNow(),smmDCLDietFloorNow(),smmDGet("smm.daily.crimboStopValue"));}

int smmDCLSpent();
SmmDCLPile [int] smmDCLWithPotionDuePilesNow(SmmDCLPile [int] basePiles,boolean cachedOnly);
SmmDCLPile [int] smmDCLJointPilesAllNow(int oC,int sB0,SmmDCLPile [int] bP);
int smmDCLPileTurnsNow() {
	if (!smmDCLHasLiveMap()) return 0;
	if (smmDCLPileTurnsCache<0) {
		SmmDCLPile [int] bs=smmDCLExecutablePiles();SmmDCSplitState st=smmDCLSplitStateNow();
		int sp=smmDCLSpent();int rT=st.ok ? smmDCSRemTurnsFrom(st.turns,st.spentAtSolve,sp,0) : 0;
		SmmDCLPile [int] ps=(smmDCLSplitOn()&&rT>0) ? smmDCLJointPilesAllNow(smmDCLOtherBudget(rT,smmDCTurns(),sp,smmDCLPileSpent()),rT,bs) : smmDCLWithPotionDuePilesNow(bs,true);
		smmDCLPileTurnsCache=smmDCLWorthPiles(ps,smmDCLTargetFloorNow());
	}
	return smmDCLPileTurnsCache;
}
int smmDCLCapNow() {
	return smmDCLCap(smmDCTurns(), smmDCLPileSpent(), smmDCLPileTurnsNow());
}

int smmDCLMapTargetCount() {
	return count(smmDCLExecutableVeins()) + count(smmDCLExecutableRooms()) + smmDCLPileTurnsNow();
}

float smmDCLRoomGemValueNow(string el){if (!smmDCLSplitOn()) return smmDCLGemValue(el);int nd=smmDCLMuseumNeedNow(el);return smmDCSGemShadowPriceFrom(smmDCLGemAskNow(el,false),nd,nd>0?smmDCLGemReplacementNow(el,false):0.0);}

// Pure banish-credit gate (#715): 2-letter rooms credit a banish if the non-gem
// monster is already banished, or (only when allowNewBanish=true, e.g. paid
// fights, never crimbo.freekills) when a bounded banisher is available.
boolean smmDCLUseBanishForScoring(int gemMonsters, boolean alreadyBanished, boolean allowNewBanish, boolean hasBanisher) {
	return gemMonsters == 2 && (alreadyBanished || (allowNewBanish && hasBanisher));
}

// #715: total Crimbonium pickaxes dropped this Crimbo for the 300 + 20*n pity
// model. Only uses the community estimate when an explicit season baseline
// (crimboPickaxesDropped >= 0) is set; otherwise returns -1 so partial logs
// stay on the conservative unknown fallback.
int smmDCLPickaxesDroppedNow() {
	int cfg = smmDSettingInt("crimboPickaxesDropped");
	if (cfg >= 0) return max(cfg, smmDCLPickaxes);
	return -1;
}

float smmDCLRoomDistanceNow(string pos) {
	if ((smmDCLMapCache contains pos) && smmDCLMapCache[pos].distance > 0.0) return smmDCLMapCache[pos].distance;
	return smmDCLPosDistance(pos);
}

// True if the single non-T/Q/U monster in a 2-letter room is currently banished (#715).
boolean smmDCLNonGemBanishedNow(SmmDCLRoom room) {
	string letter = smmDCLNonGemLetter(room.name);
	if (letter == "") return false;
	location lab = smmDCLLocation();
	if (lab == $location[none]) return false;
	foreach i, foe in get_monsters(lab) {
		matcher m = create_matcher("^hellmob([a-z])\\.gif$", foe.image);
		if (m.find() && m.group(1) == letter) return is_banished(foe);
	}
	return false;
}

// Remaining executable fights for amortizing a banish (#715): bounded by
// remaining room daily cap, remaining adventure budget, and banish duration.
int smmDCLBanishHorizon(int roomRemCap, int budgetLeft, int banishDuration) {
	if (banishDuration <= 0 || roomRemCap <= 0) return 0;
	int cap = min(banishDuration, roomRemCap);
	return budgetLeft >= 0 ? max(0, min(cap, budgetLeft)) : cap;
}

int smmDCLRoomCapOf(SmmDCLRoom room);
int smmDCLCombatBudgetOverride = -1; // authorized combat budget for banish amortization (#715)
// Strictly nonrecursive fallback combat budget (#715): never calls
// smmDCLBudgetNow / smmDCLCapNow / smmDCLPileTurnsNow / smmDCLExecutablePiles,
// avoiding recursion when room scoring runs during pile shadow-price calculation.
int smmDCLNonRecursiveOtherBudgetFrom(int crimboTurns, int spentToday, int pileSpent, int adventures, int leaveTurns) {
	int advAvail = max(0, adventures - max(0, leaveTurns));
	int otherRem = max(0, crimboTurns - max(0, spentToday - max(0, pileSpent)));
	return min(advAvail, otherRem);
}
int smmDCLBanishHorizonNow(SmmDCLRoom room) {
	string pl = smmDCLPlaceKey(smmDCLPlace(room.name));
	int remCap = pl == "" ? 0 : max(0, smmDCLRoomCapOf(room) - smmDGet("_smm.daily.crimboFights." + pl).to_int());
	int bud = smmDCLCombatBudgetOverride >= 0 ? smmDCLCombatBudgetOverride
		: (smmDTestMode ? remCap : smmDCLNonRecursiveOtherBudgetFrom(smmDCTurns(), smmDCLSpent(), smmDCLPileSpent(), my_adventures(), smmDLeaveTurnsNow()));
	return smmDCLBanishHorizon(remCap, bud, 20);
}

string smmDCLNextBanisherNow(float expectedGain, boolean requireEquipped) {
	if (!smmDSettingBool("crimboBanishRooms")) return "";
	item pamph = smmDCItem("pamphlet of banishing");
	int sparePamph = pamph != $item[none] ? min(item_amount(pamph), smmMuseumSpareCopies(pamph)) : 0;
	int pamphPrice = (sparePamph > 0 && pamph != $item[none]) ? max(0, smmDCLItemValue(pamph).to_int()) : 0;
	boolean fhOk = have_skill($skill[Feel Hatred]) && my_mp() >= mp_cost($skill[Feel Hatred]);
	boolean snokeOk = have_skill($skill[Snokebomb]) && my_mp() >= mp_cost($skill[Snokebomb]);
	boolean reflexOk = requireEquipped ? have_equipped($item[Lil' Doctor&trade; bag]) : (available_amount($item[Lil' Doctor&trade; bag]) > 0);
	return smmDCLNextBanisher(
		fhOk, get_property("_feelHatredUsed").to_int(),
		snokeOk, get_property("_snokebombUsed").to_int(),
		reflexOk, get_property("_reflexHammerUsed").to_int(),
		sparePamph, pamphPrice, expectedGain,
		smmDGet(kSmmDCLBanishCountKey).to_int(), smmDSettingInt("crimboBanishCap"));
}
string smmDCLNextBanisherNow(float expectedGain) { return smmDCLNextBanisherNow(expectedGain, false); }

string smmDCLBanishMacro(string source) {
	if (source == "pamphlet of banishing") return "if hascombatitem pamphlet of banishing;use pamphlet of banishing;endif;";
	skill sk = smmDCSkill(source);
	string ref = sk != $skill[none] ? sk.to_int().to_string() : source;
	return "if hasskill " + ref + ";skill " + ref + ";endif;";
}

boolean smmDCLCanBanishRoomNow(SmmDCLRoom room, float gemVal, float dist) {
	if (!smmDSettingBool("crimboBanishRooms") || smmDCLGemMonsters(room.name) != 2) return false;
	if (smmDCLNonGemBanishedNow(room)) return true;
	int horizon = smmDCLBanishHorizonNow(room);
	if (horizon <= 0) return false;
	float extraPerFight = (1.0 / 3.0) * smmDCLGemDropRate(dist) * max(0.0, gemVal);
	return smmDCLNextBanisherNow(extraPerFight * horizon) != "";
}

float smmDCLBanishCostPerFightNow(SmmDCLRoom room, float gemVal, float dist) {
	if (!smmDSettingBool("crimboBanishRooms") || smmDCLGemMonsters(room.name) != 2) return 0.0;
	if (smmDCLNonGemBanishedNow(room)) return 0.0;
	int horizon = smmDCLBanishHorizonNow(room);
	if (horizon <= 0) return 0.0;
	float extraPerFight = (1.0 / 3.0) * smmDCLGemDropRate(dist) * max(0.0, gemVal);
	string ban = smmDCLNextBanisherNow(extraPerFight * horizon);
	if (ban != "pamphlet of banishing") return 0.0;
	item pamph = smmDCItem("pamphlet of banishing");
	float price = pamph != $item[none] ? max(0.0, smmDCLItemValue(pamph)) : 0.0;
	return price / horizon.to_float();
}

float smmDCLValueOf(SmmDCLRoom room, float gemPriceOverride, boolean allowNewBanish) {
	string place = smmDCLPlaceKey(smmDCLPlace(room.name));
	SmmDCLPlace [string] places = smmDCLPlaces();
	float itemValue = places contains place ? smmDCLItemValue(smmDCItem(places[place].item)) : 0;
	float pickaxe = smmDCLPickaxePityTerm(smmDCLPickaxesDroppedNow(), smmDCValue(smmDCItem("Crimbonium pickaxe")));
	float gemVal = gemPriceOverride >= 0.0 ? gemPriceOverride : smmDCLRoomGemValueNow(room.element);
	float dist = smmDCLRoomDistanceNow(room.pos);
	boolean alreadyBan = smmDCLNonGemBanishedNow(room);
	boolean useBanish = smmDCLUseBanishForScoring(smmDCLGemMonsters(room.name), alreadyBan, allowNewBanish,
		allowNewBanish && !alreadyBan && smmDCLCanBanishRoomNow(room, gemVal, dist));
	float banishCost = (useBanish && !alreadyBan && allowNewBanish) ? smmDCLBanishCostPerFightNow(room, gemVal, dist) : 0.0;
	return smmDCLRoomValue(smmDCLRate(smmDCLDrops[place], smmDCLFights[place]), itemValue,
		smmDCLGemMonsters(room.name), gemVal, pickaxe,
		room.element != "physical" ? smmDSettingInt("crimboHealCost") : 0,
		dist, useBanish, banishCost);
}
float smmDCLValueOf(SmmDCLRoom room, float gemPriceOverride) { return smmDCLValueOf(room, gemPriceOverride, true); }
float smmDCLValueOf(SmmDCLRoom room) { return smmDCLValueOf(room, -1.0, true); }

int smmDCLRoomCapOf(SmmDCLRoom room) {
	string place = smmDCLPlaceKey(smmDCLPlace(room.name));
	if (smmDTestMode && place != "" && smmDGet("_smm.daily.crimboRoomCap." + place) != "") return smmDGet("_smm.daily.crimboRoomCap." + place).to_int();
	SmmDCLPlace [string] places = smmDCLPlaces();
	if (!(places contains place)) return 0;
	item it = smmDCItem(places[place].item);
	if (it == $item[none]) return 0;
	// fixed for the day at its first use: fights already counted against it
	// also shrank the Museum gap, so recomputing would count that progress twice
	string capKey = "_smm.daily.crimboRoomCap." + place;
	if (smmDGet(capKey) == "")
		smmDSet(capKey, smmDCLRoomCap(smmDCMuseumGap(it), smmDCCap(it, false), smmDCLRate(smmDCLDrops[place], smmDCLFights[place])).to_string());
	return smmDGet(capKey).to_int();
}

int smmDCLSpent() { return smmDGet(kSmmDCLTurnsKey).to_int(); }

// What garbo leaves on top of garboLeaveTurns when Halloween and the
// labyrinth both want turns: never so much that garbo keeps fewer than the
// larger of their garbo shares.
int smmDCGarboExtra(int halloween, int crimbo, int adventures, int leaveTurns, int keep) {
	return min(max(0, halloween) + max(0, crimbo), max(0, adventures - max(0, leaveTurns) - max(0, keep)));
}

// Remaining profitable room turns deduplicated per canonical place word:
// smmDCLPick/smmDCLFight enforce daily caps per place word, not per room coord (#370).
int smmDCLUsefulRoomTurns(SmmDCLRoom [int] rooms, float [int] values, int [string] caps, int [string] fights, int stopFloor) {
	boolean [string] seenPlace;
	int total = 0;
	foreach i, room in rooms {
		if (values[i] < stopFloor) continue;
		string place = smmDCLPlaceKey(smmDCLPlace(room.name));
		if (place == "" || (seenPlace contains place)) continue;
		seenPlace[place] = true;
		total += max(0, caps[place] - max(0, fights[place]));
	}
	return total;
}

// garbo -N leaves this many more adventures for the labyrinth (smmDTGarbo).
// Counts remaining profitable turns deduplicated per place word plus unspent
// veins so multiple rooms sharing a place word never over-reserve (#370).
int smmDCGarboLeave() {
	if (smmDCLLocation() == $location[none] || !smmDTaskPending("crimbo.labyrinth")
			|| smmDGet(kSmmDCTrialKey) != "true" || smmDGet(kSmmDCLStopKey) != "") {
		smmDSet(kSmmDCLLeaveKey, "");
		return 0;
	}
	smmDCLPreGarboMap("garbo");
	smmDCLPool();
	int stopFloor = ceil(smmDCLTargetFloorNow());
	SmmDCLRoom [int] rooms = smmDCLExecutableRooms();
	float [int] values;
	int [string] caps;
	int [string] fights;
	foreach i, room in rooms {
		values[i] = smmDCLValueOf(room);
		string place = smmDCLPlaceKey(smmDCLPlace(room.name));
		if (place != "" && !(caps contains place)) {
			caps[place] = smmDCLRoomCapOf(room);
			fights[place] = smmDGet("_smm.daily.crimboFights." + place).to_int();
		}
	}
	int roomTurns = smmDCLUsefulRoomTurns(rooms, values, caps, fights, stopFloor);
	int nVeins = count(smmDCLExecutableVeins());
	int nPiles = smmDCLWorthPiles(smmDCLWithPotionDuePilesNow(smmDCLExecutablePiles(), true), smmDCLTargetFloorNow());
	int maxUseful = roomTurns + nVeins + nPiles;
	int leave = smmDCGarboLeave(true, true, false,
		maxUseful, my_adventures(), smmDSettingInt("garboLeaveTurns"), smmDCGarboKeep(), smmDCLSpent(), smmDCLCap(smmDCTurns(), smmDCLPileSpent(), nPiles));
	leave = min(leave, maxUseful);
	if (leave <= 0) {
		smmDSet(kSmmDCLLeaveKey, "");
		return 0;
	}
	smmDSet(kSmmDCLLeaveKey, leave.to_string());
	smmDSet(kSmmDCLLeaveSpentKey, smmDCLSpent().to_string());
	return leave;
}

// Crimbo-first garbo gets nobarf whenever the labyrinth has work today, not
// only when the pre-garbo adventure count left room for a reservation: garbo
// eats and drinks first, so a low count before it says nothing (issue #379).
boolean smmDCLabyrinthDayFrom(boolean first, boolean known, boolean pending, string trial, string stop, int targets) {
	return first && known && pending && trial == "true" && stop == "" && targets > 0;
}
boolean smmDCLabyrinthDay() {
	return smmDCLabyrinthDayFrom(smmDSettingBool("crimboFirst"), smmDCLLocation() != $location[none], smmDTaskPending("crimbo.labyrinth"),
		smmDGet(kSmmDCTrialKey), smmDGet(kSmmDCLStopKey), smmDCLMapTargetCount());
}

// The whole extra leave for garbo -N: the shares of the tasks that want
// turns today, keeping garbo the larger garbo share among those tasks only.
// The labyrinth's reservation is cut to what garbo actually leaves.
int smmDCGarboExtraNow(int halloween) {
	int crimbo = smmDCGarboLeave();
	int keep = max(halloween > 0 ? smmDSettingInt("halloweenGarboTurns") : 0, crimbo > 0 ? smmDCGarboKeep() : 0);
	int extra = smmDCGarboExtra(halloween, crimbo, my_adventures(), smmDSettingInt("garboLeaveTurns"), keep);
	if (crimbo > 0) smmDSet(kSmmDCLLeaveKey, min(crimbo, extra).to_string());
	return extra;
}


// What garbo left; with no garbo run today (garbo off, or the task run on
// its own) the labyrinth may use up to crimboTurns of what is held.
int smmDCLLeaveNow() {
	// Crimbo-first: garbo ran nobarf, so turns it gained during the run (its
	// diet, turngen) are the labyrinth's too; never cap to the pre-garbo snapshot
	if (smmDSettingBool("crimboFirst")) return smmDCLCapNow();
	string leave = smmDGet(kSmmDCLLeaveKey);
	return leave == "" ? smmDCLCapNow() : leave.to_int();
}

int smmDCLOtherBudgetNow();
int smmDCLBudgetNow() {
	if (smmDGet(kSmmDCLStopKey) != "") return 0; // stopped for today (a soft stop mid-loop ends the loop, #391)
	int budget = smmDCLBudget(smmDCLLeaveNow(), smmDCLCapNow(), smmDCLSpent(), my_adventures(), smmDLeaveTurnsNow(), smmDGet(kSmmDCLLeaveSpentKey).to_int());
	if (!smmDCLSplitOn()) return budget;
	SmmDCSplitState st = smmDCLSplitStateNow();
	if (!st.ok || st.phase != "labyrinth") return budget;
	return min(budget, smmDCSBudgetLeftFrom(st.k, st.spentAtSolve, smmDCLSpent()));
}
int smmDCLOtherBudgetNow() {
	return smmDCLOtherBudget(smmDCLBudgetNow(), smmDCTurns(), smmDCLSpent(), smmDCLPileSpent());
}

// Post-vapor executable labyrinth turns (respects leave, cap, and garboLeaveTurns).
int smmDCLDeferredVaporUsableTurns(int leave, int cap, int spentToday, int adventures, int leaveTurns, int spentAtLeave) {
	return smmDCLBudget(leave, cap, spentToday, adventures + kSmmDCVaporAdventures, leaveTurns, spentAtLeave);
}

int smmDCLDeferredVaporUsableTurnsNow() {
	if (smmDGet(kSmmDCLStopKey) != "") return 0;
	return smmDCLDeferredVaporUsableTurns(smmDCLLeaveNow(), smmDCLCapNow(), smmDCLSpent(),
		my_adventures(), smmDLeaveTurnsNow(), smmDGet(kSmmDCLLeaveSpentKey).to_int());
}

// Workstream C.1: Phase 6 spend-down eligibility & budget (independent of Phase 5).
boolean smmDCLSpendDownEligibleFrom(string mode, boolean failedToday, boolean trialOn, string stopWhy,
		boolean sober, boolean capLocked, boolean locKnown, boolean hasTargets, int spent, int cap) {
	return mode == "on" && !failedToday && trialOn && stopWhy == "" && sober && !capLocked
		&& locKnown && hasTargets && max(0, spent) < max(0, cap);
}

int smmDCLSpendDownBudget(int advNow, int stopAt, int capNow, int spentNow) {
	return max(0, min(max(0, advNow) - max(0, stopAt), max(0, capNow) - max(0, spentNow)));
}

boolean smmDCLSpendDownEligible() {
	if (!smmDSwitchOn("crimboSpendDown")) return false; // kill switch, plan 1.7 (#391)
	if (smmDCLMapDownNow()) return false; // plan 1.3: manual targets do not open a down map (#402)
	string mode = (smmDTaskIndex contains "crimbo.labyrinth") ? smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.labyrinth"]]) : "off";
	string epoch = smmDEpoch();
	boolean hasTargets = smmDCLMapTargetCount() > 0;
	return smmDCLSpendDownEligibleFrom(mode, smmDGet("_smm.daily.failed.crimbo.labyrinth") == epoch,
		smmDGet(kSmmDCTrialKey) == "true", smmDGet(kSmmDCLStopKey),
		my_inebriety() <= inebriety_limit(), smmDCapacityLocked(),
		smmDCLLocation() != $location[none], hasTargets, smmDCLSpent(), smmDCLCapNow());
}

boolean smmDCLActiveDietDay() {
	return smmDCLabyrinthDay() || (smmDSettingBool("crimboFirst") && smmDGet(kSmmDCTrialKey) == "true" && smmDCLLocation() != $location[none]);
}
boolean smmDCLDietValuationEligibleFrom(boolean crimboFirst, boolean spendDownEligible) { return crimboFirst && spendDownEligible; }
boolean smmDCLDietValuationEligible() { return smmDCLDietValuationEligibleFrom(smmDSettingBool("crimboFirst"), smmDCLSpendDownEligible()); }

string smmDCLBuildCurveStringFrom(SmmDCLPile [int] piles, float stopFloor, float discountRate, int maxTurns) {
	float surv = max(0.0, min(1.0, 1.0 - max(0.0, discountRate)));
	if (surv <= 0.0 || count(piles) == 0 || maxTurns <= 0) return "";
	float [int] buckets; float remaining = maxTurns.to_float(); boolean giant = false;
	foreach i, pile in piles {
		if (remaining <= 0.0 || pile.value < stopFloor) break;
		if (pile.giant) { if (giant) continue; giant = true; }
		float take = min(surv, remaining);
		buckets[max(max(500, ceil(stopFloor)), round(pile.value / 500.0) * 500)] += take;
		remaining -= take;
	}
	if (count(buckets) == 0) return "";
	int [int] rates; foreach r in buckets rates[count(rates)] = r; sort rates by -value;
	buffer out; float emitted = 0.0; float capTotal = maxTurns.to_float();
	foreach i, r in rates {
		float roomLeft = max(0.0, capTotal - emitted); if (roomLeft <= 0.0) break;
		float n = floor(min(buckets[r], roomLeft) * 100.0 + 0.0001) / 100.0; if (n <= 0.0) continue;
		emitted += n; if (length(out) > 0) out.append(","); out.append(r.to_string() + ":" + n.to_string());
	}
	return out.to_string();
}
string smmDCLBuildCurveStringFrom(SmmDCLPile [int] p, float sf, float dr) { return smmDCLBuildCurveStringFrom(p, sf, dr, count(p)); }

int smmDCLFirstReachableHotPileTurnsNeeded(SmmDCLPile [int] piles, int rubiesNeeded, float stopFloor, int remCap, boolean unboundedRetryOpen) {
	int need = max(0, rubiesNeeded); if (need == 0) return 0;
	int maxSupplyTurns = remCap - 1; if (!unboundedRetryOpen || maxSupplyTurns <= 0) return -1;
	int turnIdx = 0; boolean giant = false; float gained = 0.0;
	foreach i, pile in piles {
		if (turnIdx >= maxSupplyTurns || pile.value < stopFloor) break;
		if (pile.giant) { if (giant) continue; giant = true; }
		turnIdx += 1;
		if (pile.element == "hot") {
			gained += pile.giant ? smmDCLGiantVeinGems() : smmDCLPileGems(pile.pos, pile.distance);
			if (gained + 0.0001 >= need.to_float()) return turnIdx;
		}
	}
	return -1;
}
int smmDCLFirstReachableHotPileTurns(SmmDCLPile [int] p, int sr, float sf, int rc, boolean uro) {
	return smmDCLFirstReachableHotPileTurnsNeeded(p, max(0, kSmmDCRubiesPerVapor - max(0, sr)), sf, rc, uro);
}
boolean smmDCLHasReachableRubies(SmmDCLPile [int] p, int sr, float sf, int rc) { return smmDCLFirstReachableHotPileTurns(p, sr, sf, rc, true) >= 0; }

float smmDCLStaleRateFrom(SmmDCLTurn [string] log, string today) {
	boolean [string] dates;
	foreach key, t in log if (length(key) >= 8 && key.substring(0, 8) <= today) dates[key.substring(0, 8)] = true;
	string [int] recent;
	foreach d in dates recent[count(recent)] = d;
	sort recent by -to_int(value);
	boolean [string] keep;
	foreach i, d in recent if (i < 2) keep[d] = true;
	int visits = 0; int stale = 0;
	foreach key, t in log {
		if (length(key) < 8 || !(keep contains key.substring(0, 8))) continue;
		if (t.kind != "pile" && t.kind != "vein" && t.kind != "skip") continue;
		if (t.kind == "skip" && (t.outcome == "resistance_short" || t.outcome == "unsafe")) continue;
		visits += 1;
		if (t.kind == "skip") stale += 1;
	}
	return smmDCSStaleRateFrom(stale, visits, 20, 0.25);
}
float smmDCLStaleRateCache = -1.0;
float smmDCLStaleRateNow() {
	if (!smmDCLSplitOn()) return 0.25;
	if (smmDCLStaleRateCache >= 0.0) return smmDCLStaleRateCache;
	smmDCLReadLog();
	smmDCLStaleRateCache = smmDCLStaleRateFrom(smmDCLLog, smmGameDate());
	return smmDCLStaleRateCache;
}

SmmDCLPile [int] smmDCLCachedPilesForDay(boolean giantUsed) {
	SmmDCLPile [int] none; if (!smmDCLHasLiveMap()) return none;
	boolean atShadow = smmDCLSplitOn();
	float [string] gemValues;
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze] {
		float v = atShadow ? smmDCLGemAskNow(elem, true) : smmDCLGemValueCachedOnly(elem);
		if (v > 0.0) gemValues[elem] = v;
	}
	if (count(gemValues) == 0) return none;
	SmmDCLPile [int] piles = smmDCLPilesFrom(smmDCLMapRows(), giantUsed, gemValues, smmDCLInvalidSet(), smmDCLDeferredMap(), smmDCLUnknownMap(), smmDCLMapRevNow());
	if (smmDCLSwitch(kSmmDCSwitchResistBoost)) piles = smmDCLPrFilterFrom(piles, smmDCLPrSkipNow(smmDCLMapRows()), smmDCLResCeilings());
	return atShadow ? smmDCLPilesAtShadowPriceNow(piles, gemValues, true) : piles;
}
SmmDCLPile [int] smmDCLCachedPilesNow() { return smmDCLCachedPilesForDay(smmDGet(kSmmDCLGiantKey) == "true"); }
int smmDCLRemainingRunCap() {
	int sinceLeave = max(0, smmDCLSpent() - max(0, smmDGet(kSmmDCLLeaveSpentKey).to_int()));
	return min(max(0, smmDCLLeaveNow() - sinceLeave), max(0, smmDCLCapNow() - smmDCLSpent()));
}
boolean smmDCLTomorrowValuationEligibleFrom(boolean cf, boolean ct, string m, boolean tr, boolean lk, boolean hm) { return cf && ct && m == "on" && tr && lk && hm; }
boolean smmDCLTomorrowValuationEligible() {
	string mode = (smmDTaskIndex contains "crimbo.labyrinth") ? smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.labyrinth"]]) : "off";
	return smmDCLTomorrowValuationEligibleFrom(smmDSettingBool("crimboFirst"), smmDSettingBool("crimboContinuesTomorrow"),
		mode, smmDGet(kSmmDCTrialKey) == "true", smmDCLLocation() != $location[none], smmDCLHasLiveMap());
}
string smmDCLCurveForCap(int maxTurns) {
	if (!smmDCLHasLiveMap() || !smmDCLSpendDownEligible() || maxTurns <= 0) return "";
	SmmDCLPile [int] piles = smmDCLCachedPilesNow();
	if (smmDCLSplitOn()) piles = smmDCLCurveWithVeinsNow(piles, smmDCLOtherBudget(maxTurns, smmDCTurns(), smmDCLSpent(), smmDCLPileSpent()));
	if (count(piles) == 0) return "";
	return smmDCLBuildCurveStringFrom(piles, smmDCLDietFloorNow(), smmDCLStaleRateNow(), maxTurns);
}
int smmDCLDietCurveCapFrom(boolean labPending, int runCapRem, int dailyCapRem) { return labPending ? runCapRem : dailyCapRem; }
string smmDCLCurveNow() { return smmDCLCurveForCap(smmDCLRemainingRunCap()); }
string smmDCLSpendDownCurveNow() { return smmDCLCurveForCap(max(0, smmDCLCapNow() - smmDCLSpent())); }
string smmDCLTomorrowCurveFrom(SmmDCLPile [int] piles, float stopFloor, int crimboTurns) {
	if (count(piles) == 0) return "";
	int tomorrowCap = smmDCLCap(crimboTurns, 0, smmDCLWorthPiles(piles, stopFloor));
	return tomorrowCap <= 0 ? "" : smmDCLBuildCurveStringFrom(piles, stopFloor, smmDCLStaleRateNow(), tomorrowCap);
}
string smmDCLTomorrowCurveNow() {
	if (!smmDCLTomorrowValuationEligible()) return "";
	SmmDCLPile [int] piles = smmDCLCachedPilesForDay(false); if (count(piles) == 0) return "";
	return smmDCLTomorrowCurveFrom(piles, max(smmDSettingInt("crimboStopValue"), smmDCTurnValue()).to_float(), smmDCTurns());
}

// Replacement Giant Vein (2nd unspent Giant Vein) as "<gv2Rate>:<surv>:<gv1Before>"
// when today's Giant Vein allowance is unused, GV1 fits within maxTodayTurns, and >= 2 exist.
string smmDCLSecondGiantVeinCurveFrom(SmmDCLPile [int] piles, float stopFloor, float discountRate, int maxTodayTurns) {
	float surv = max(0.0, min(1.0, 1.0 - max(0.0, discountRate)));
	if (surv <= 0.0 || count(piles) == 0 || maxTodayTurns <= 0) return "";
	float before = 0.0;
	float gv1Before = -1.0;
	float capLeft = maxTodayTurns.to_float();
	int seen = 0;
	foreach i, pile in piles {
		if (pile.value < stopFloor) break;
		if (pile.giant) {
			seen += 1;
			if (seen == 1) {
				if (capLeft <= 0.0) return "";
				gv1Before = floor(before * 100.0 + 0.0001) / 100.0;
				float take = min(surv, capLeft);
				before += take;
				capLeft -= take;
			} else if (seen == 2) {
				int rate = max(max(500, ceil(stopFloor)), round(pile.value / 500.0) * 500);
				float n = floor(surv * 100.0 + 0.0001) / 100.0;
				return n > 0.0 ? (rate.to_string() + ":" + n.to_string() + ":" + gv1Before.to_string()) : "";
			}
			continue;
		}
		if (seen == 0 && capLeft > 0.0) {
			float take = min(surv, capLeft);
			before += take;
			capLeft -= take;
		}
	}
	return "";
}

string smmDCLSecondGiantVeinCurveFrom(SmmDCLPile [int] piles, float stopFloor, float discountRate) {
	return smmDCLSecondGiantVeinCurveFrom(piles, stopFloor, discountRate, count(piles));
}

string smmDCLSecondGiantVeinCurveNow() {
	if (smmDGet(kSmmDCLGiantKey) == "true" || !smmDCLTomorrowValuationEligible()) return "";
	SmmDCLPile [int] piles = smmDCLCachedPilesForDay(false);
	if (count(piles) == 0) return "";
	float floorVal = max(smmDSettingInt("crimboStopValue"), smmDCTurnValue()).to_float();
	return smmDCLSecondGiantVeinCurveFrom(piles, floorVal, 0.25, max(0, smmDCLCapNow() - smmDCLSpent()));
}

// Valuation of +5 deferred vapor adventures on normal labyrinth target exhaustion
// (no worthwhile piles, veins, or rooms left): all 5 turns flow to fallbackTurnVal.
float smmDCLDeferredVaporFallbackValue(float fallbackTurnVal) {
	return kSmmDCVaporAdventures * max(0.0, fallbackTurnVal);
}

// Compute top min(5, capRemaining) remaining executable opportunities (piles, veins, rooms),
// pricing any remainder up to 5 turns at fallbackTurnVal. Returns 0 when capRemaining <= 0.
float smmDCLDeferredVaporValueAll(SmmDCLPile [int] piles, int pileStartIdx,
		float [int] veinVals, int veinStartIdx,
		float [int] roomVals, int [int] roomCaps,
		int capRemaining, int otherCapRemaining, float stopFloor, float fallbackTurnVal,
		float [string] shortDistByKey, boolean giantUsed) {
	if (capRemaining <= 0) return 0.0;
	int labQuota = min(kSmmDCVaporAdventures, capRemaining);
	int otherQuota = min(labQuota, max(0, otherCapRemaining));
	float total = 0.0;
	int taken = 0;
	int otherTaken = 0;
	for (int j = max(0, pileStartIdx); j < count(piles) && taken < labQuota; j++) {
		SmmDCLPile p = piles[j];
		if (p.value < stopFloor) break;
		if (p.giant) {
			if (giantUsed) continue;
			giantUsed = true;
		}
		string shortKey = (p.giant ? "giant:" : "") + p.element;
		if ((shortDistByKey contains shortKey) && p.distance >= shortDistByKey[shortKey]) continue;
		total += p.value;
		taken += 1;
	}
	for (int v = max(0, veinStartIdx); v < count(veinVals) && taken < labQuota && otherTaken < otherQuota; v++) {
		total += max(0.0, veinVals[v]);
		taken += 1;
		otherTaken += 1;
	}
	if (taken < labQuota && otherTaken < otherQuota && count(roomVals) > 0) {
		int [int] order;
		foreach idx in roomVals order[count(order)] = idx;
		sort order by -roomVals[value];
		foreach k, idx in order {
			if (taken >= labQuota || otherTaken >= otherQuota) break;
			float rv = roomVals[idx];
			if (rv < stopFloor) break;
			int rc = (roomCaps contains idx) ? max(0, roomCaps[idx]) : 0;
			int take = min(rc, min(labQuota - taken, otherQuota - otherTaken));
			if (take <= 0) continue;
			total += take * rv;
			taken += take;
			otherTaken += take;
		}
	}
	// Shared helper keeps smmDCLDeferredVaporValueAll/Now concise.
	if (taken < kSmmDCVaporAdventures) total += (kSmmDCVaporAdventures - taken) * max(0.0, fallbackTurnVal);
	return total;
}
float smmDCLDeferredVaporValueAll(SmmDCLPile [int] p, int pi, float [int] vv, int vi, float [int] rv, int [int] rc, int cr, int ocr, float sf, float fb, float [string] sd) {
	return smmDCLDeferredVaporValueAll(p, pi, vv, vi, rv, rc, cr, ocr, sf, fb, sd, smmDGet(kSmmDCLGiantKey) == "true");
}
float smmDCLDeferredVaporValue(SmmDCLPile [int] p, int si, int cr, float sf, float fb, float [string] sd) {
	float [int] nv; float [int] nr; int [int] nc;
	return smmDCLDeferredVaporValueAll(p, si, nv, 0, nr, nc, cr, 0, sf, fb, sd);
}
float smmDCLDeferredVaporValue(SmmDCLPile [int] p, int si, int cr, float sf, float fb) {
	float [string] es; return smmDCLDeferredVaporValue(p, si, cr, sf, fb, es);
}

// Sum the turn widths encoded in a "rate:turns,rate:turns" curve string.
int smmDCDietCurveTotalTurns(string curve) {
	if (curve == "") return 0;
	float total = 0.0;
	foreach idx, seg in split_string(curve, ",") {
		string [int] kv = split_string(seg, ":");
		if (count(kv) == 2 && create_matcher("^\\s*\\d+(\\.\\d+)?\\s*$", kv[1]).find()) total += max(0.0, kv[1].to_float());
	}
	return ceil(total);
}

// Expected sober turns added by the day's diet before the turn split is solved
// (conservative pre-solve baseline so morning diet does not over-credit Barf turns).
int kSmmDCDietDefaultDayTurns = 350;

// Expected Barf turns remaining on a split Crimbo/Barf day. Pure Crimbo days
// (nobarf, an empty curve with no split state, or a curve covering the whole day)
// fail conservative and return 0 (meatdrop=0). When morning diet is still pending,
// adds kSmmDCDietDefaultDayTurns; once diet has already run, availTurns already
// includes those turns.
int smmDCDietExpectedBarfTurnsFrom(boolean noBarf, boolean splitSolved, int splitTotalTurns, int splitLabK, int availTurns, int curveTurns, boolean dietPending) {
	if (noBarf) return 0;
	if (splitSolved) return max(0, splitTotalTurns - max(0, splitLabK));
	if (curveTurns <= 0) return 0;
	return max(0, max(0, availTurns) + (dietPending ? kSmmDCDietDefaultDayTurns : 0) - curveTurns);
}

int smmDCDietExpectedBarfTurnsFrom(boolean noBarf, boolean splitSolved, int splitTotalTurns, int splitLabK, int availTurns, int curveTurns) {
	return smmDCDietExpectedBarfTurnsFrom(noBarf, splitSolved, splitTotalTurns, splitLabK, availTurns, curveTurns, true);
}

// Meat Drop arg for diet.ash on Crimbo days: force meatdrop=0 on pure Crimbo
// days, but keep smm.MeatDropValue active on split Crimbo/Barf days (#796).
// labOffset is the labyrinth turns still ahead before Barf starts; diet.ash
// only credits Meat Drop turns that survive past labOffset into Barf.
string smmDCDietMeatDropArgFrom(int expectedBarfTurns, int labOffset, int maxSynthTarget) {
	if (expectedBarfTurns <= 0) return " meatdrop=0";
	int offset = max(0, labOffset);
	if (maxSynthTarget > 0 && offset >= maxSynthTarget) return " meatdrop=0";
	int target = max(30, offset + expectedBarfTurns);
	if (maxSynthTarget > 0) target = min(target, maxSynthTarget);
	return " synthtarget=" + target + (offset > 0 ? (" meatoffset=" + offset) : "");
}

string smmDCDietMeatDropArgFrom(int expectedBarfTurns, int maxSynthTarget) {
	return smmDCDietMeatDropArgFrom(expectedBarfTurns, 0, maxSynthTarget);
}

// Crimbo-first diet.ash valuation args (Workstreams D.1/D.2).
string smmDCDietValuationArgsFrom(boolean activeDay, boolean isFinish, boolean continuesTomorrow,
		int baseTurnValue, string curve, string todayCurve, string gv2Curve, int availTurns, float vaporReadyOpp, int hallowPerAdv,
		int vaporRubyTurns, float vaporRubyOpp, int vaporRubyCapRem, int vaporMallHeadroom, float vaporMallOpp, int expectedBarfTurns, int labOffset) {
	if (!activeDay || (isFinish && !continuesTomorrow)) return "";
	int baseVal = baseTurnValue > 0 ? baseTurnValue : 5000;
	string out = " effectvalue=" + baseVal + smmDCDietMeatDropArgFrom(isFinish ? 0 : expectedBarfTurns, isFinish ? 0 : labOffset, 450);
	if (curve != "") {
		out += " curve=" + curve + " availturns=" + availTurns + " basevalue=" + baseVal;
		if (isFinish && continuesTomorrow) {
			out += " rollovercurve=1";
			if (todayCurve != "") {
				out += " todaycurve=" + todayCurve;
				if (gv2Curve != "") out += " gv2=" + gv2Curve;
			}
		}
		if (hallowPerAdv > 0) out += " hallowfloor=" + hallowPerAdv;
		boolean hasReady = vaporReadyOpp > 0.0;
		boolean hasRuby = vaporRubyTurns >= 0 && vaporRubyOpp > 0.0 && vaporRubyCapRem != 0;
		boolean hasMall = vaporMallHeadroom >= 0 && vaporMallOpp > 0.0;
		if (hasReady || hasRuby || hasMall) {
			float minOpp = 0.0;
			if (hasReady) minOpp = vaporReadyOpp;
			if (hasRuby && (minOpp <= 0.0 || vaporRubyOpp < minOpp)) minOpp = vaporRubyOpp;
			if (hasMall && (minOpp <= 0.0 || vaporMallOpp < minOpp)) minOpp = vaporMallOpp;
			out += " vaporopp=" + round(minOpp);
			if (hasReady) out += " vaporready=1 vaporreadyopp=" + round(vaporReadyOpp);
			if (hasRuby) {
				out += " vaporrubyturns=" + vaporRubyTurns + " vaporrubyopp=" + round(vaporRubyOpp);
				if (vaporRubyCapRem > 0) out += " vaporrubycap=" + vaporRubyCapRem;
			}
			if (hasMall) out += " vapormallheadroom=" + vaporMallHeadroom + " vapormallopp=" + round(vaporMallOpp);
		}
	}
	return out;
}

string smmDCDietValuationArgsFrom(boolean activeDay, boolean isFinish, boolean continuesTomorrow,
		int baseTurnValue, string curve, string todayCurve, string gv2Curve, int availTurns, float vaporReadyOpp, int hallowPerAdv,
		int vaporRubyTurns, float vaporRubyOpp, int vaporRubyCapRem, int vaporMallHeadroom, float vaporMallOpp, int expectedBarfTurns) {
	return smmDCDietValuationArgsFrom(activeDay, isFinish, continuesTomorrow, baseTurnValue, curve, todayCurve, gv2Curve, availTurns,
		vaporReadyOpp, hallowPerAdv, vaporRubyTurns, vaporRubyOpp, vaporRubyCapRem, vaporMallHeadroom, vaporMallOpp, expectedBarfTurns, 0);
}
string smmDCDietValuationArgsFrom(boolean activeDay, boolean isFinish, boolean continuesTomorrow,
		int baseTurnValue, string curve, string todayCurve, string gv2Curve, int availTurns, float vaporReadyOpp, int hallowPerAdv,
		int vaporRubyTurns, float vaporRubyOpp, int vaporRubyCapRem, int vaporMallHeadroom, float vaporMallOpp) {
	return smmDCDietValuationArgsFrom(activeDay, isFinish, continuesTomorrow, baseTurnValue, curve, todayCurve, gv2Curve, availTurns,
		vaporReadyOpp, hallowPerAdv, vaporRubyTurns, vaporRubyOpp, vaporRubyCapRem, vaporMallHeadroom, vaporMallOpp, 0, 0);
}
string smmDCDietValuationArgsFrom(boolean ad, boolean isF, boolean ct, int btv, string c, int av, float vro, int hpa, int vrt, float vrubo, int vrc, int vmh, float vmo) {
	return smmDCDietValuationArgsFrom(ad, isF, ct, btv, c, "", "", av, vro, hpa, vrt, vrubo, vrc, vmh, vmo, 0);
}
string smmDCDietValuationArgsFrom(boolean ad, boolean isF, boolean ct, int btv, string c, int av, float vo, int hpa) {
	return smmDCDietValuationArgsFrom(ad, isF, ct, btv, c, "", "", av, vo > 0.0 ? vo : 0.0, hpa, -1, 0.0, -1, -1, 0.0, 0);
}

// Can the diet count on a vapor bought with rubies? Rubies still to be mined
// reach it only through the deferred retry, so with crimboVaporDeferred off
// (plan 1.7) only rubies already held count (pre-review).
boolean smmDCLRubiesPathOpenFrom(boolean exchangeOk, int rubiesNeeded, boolean deferredOn, boolean vaporDone, boolean retryOpen) {
	return exchangeOk && (rubiesNeeded <= 0 || deferredOn) && (!vaporDone || retryOpen);
}

string smmDCDietValuationArgs(string part, int availTurns, int hallowPerAdv, int reservedOperating) {
	if (!smmDSwitchOn("crimboGrid")) return ""; // kill switch, plan 1.7 (#391): single turn value
	boolean isFinish = contains_text(part, "finish");
	boolean cont = smmDSettingBool("crimboContinuesTomorrow");
	if (isFinish) {
		if (!cont || !smmDCLTomorrowValuationEligible()) return "";
		string tCurve = smmDCLTomorrowCurveNow();
		if (tCurve == "") return "";
		string todayCurve = smmDCLSpendDownCurveNow();
		string gv2Curve = todayCurve != "" ? smmDCLSecondGiantVeinCurveNow() : "";
		return smmDCDietValuationArgsFrom(true, true, true, smmDCTurnValue(), tCurve, todayCurve, gv2Curve, availTurns,
			0.0, hallowPerAdv, -1, 0.0, -1, -1, 0.0);
	}
	if (!smmDCLDietValuationEligible()) return "";
	string curve = smmDCLCurveForCap(smmDCLDietCurveCapFrom(
		smmDTaskPending("crimbo.labyrinth"), smmDCLRemainingRunCap(), max(0, smmDCLCapNow() - smmDCLSpent())));
	float vaporReadyOpp = 0.0;
	int vaporRubyTurns = -1;
	float vaporRubyOpp = 0.0;
	int vaporRubyCapRem = -1;
	int vaporMallHeadroom = -1;
	float vaporMallOpp = 0.0;
	string epoch = smmDEpoch();
	string vMode = (smmDTaskIndex contains "crimbo.vapor") ? smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.vapor"]]) : "off";
	boolean vaporDone = smmDGet(kSmmDCVaporKey) == epoch;
	int remCap = smmDCLRemainingRunCap();
	boolean unboundedRetryOpen = smmDTaskPending("crimbo.labyrinth") && smmDCLSpendDownEligible() && remCap > 0;
	// Skip market/shop reads when vapor is unavailable with no open deferred retry.
	boolean vaporPreEligible = curve != "" && smmDSettingBool("crimboVapor") && vMode == "on"
		&& smmDGet("_smm.daily.failed.crimbo.vapor") != epoch
		&& get_property("_chickenVaporUsed") != "true"
		&& !smmDCVaporAttemptBlocked(smmDGet(kSmmDCVaporAttemptKey), epoch)
		&& (!vaporDone || (smmDCVaporDeferredEpochNow() == epoch && smmDGet(kSmmDCVaporRetryDoneKey) != epoch && unboundedRetryOpen));
	if (vaporPreEligible) {
		item vapor = smmDCItem("chicken vapor");
		item ruby = smmDCItem("Hell ruby");
		boolean fenced = get_property("smm.daily.buyFence") != "";
		boolean dry = smmSpendDryRun();
		boolean hasOwned = !vaporDone && vapor != $item[none] && item_amount(vapor) > 0 && smmMuseumSpareCopies(vapor) > 0;
		coinmaster store = "A Demonic Store".to_coinmaster();
		boolean exchangeOk = !fenced && !dry && ruby != $item[none] && vapor != $item[none]
			&& store != $coinmaster[none] && is_accessible(store) && smmDCShopSellsVapor()
			&& smmDCVaporRubyRecipeOk(sell_cost(store, vapor), ruby);
		float floorVal = smmDCLDietFloorNow();
		int rubiesNeeded = smmDCAdditionalRubiesNeededNow(ruby);
		// rubies still to be mined reach the vapor only through the deferred retry: with
		// crimboVaporDeferred off (plan 1.7) only rubies already held count (pre-review)
		boolean rubiesPathOpen = smmDCLRubiesPathOpenFrom(exchangeOk, rubiesNeeded, smmDSwitchOn("crimboVaporDeferred"), vaporDone,
			smmDCVaporDeferredEpochNow() == epoch && smmDGet(kSmmDCVaporRetryDoneKey) != epoch && unboundedRetryOpen);
		int rubyTurns = rubiesPathOpen
			? smmDCLFirstReachableHotPileTurnsNeeded(smmDCLCachedPilesNow(), rubiesNeeded, floorVal, remCap, unboundedRetryOpen)
			: -1;
		int effTurnVal = smmDCEffectiveTurnValue();
		float vAvg = 0.0;
		float vMkt = 0.0;
		int vMallPrice = vapor != $item[none] ? mall_price(vapor) : 0;
		if (vapor != $item[none]) {
			string vResp = smmPricegunCachedResponse(vapor);
			if (vResp != "") {
				vAvg = smmPricegunParseAverage(vResp, vapor.to_int());
				vMkt = smmDCLabyrinthRuleValue(vResp, vapor.to_int(), autosell_price(vapor), vMallPrice);
			}
			vMkt = smmDCVaporMarketValue(vMkt, vMallPrice);
		}
		// Match Phase 2/5 vapor opp costs so Phase 2 never executes negative-net.
		float ownedCost = hasOwned ? smmDCVaporOwnedEffectiveCost(smmMuseumOwnedValue(vapor, 1), vMkt, vMallPrice) : -1.0;
		boolean ownedExec = smmDCVaporOwnedExecutable(hasOwned, ownedCost, effTurnVal);
		float rubyOpp = ruby != $item[none] ? smmMuseumOwnedValue(ruby, kSmmDCRubiesPerVapor) : 0.0;
		float rubiesPathOpp = smmDCVaporRubyEffectiveCost(rubyOpp, vMkt);
		boolean rubiesExec = smmDCVaporRubiesExecutable(rubyTurns, vaporDone, rubiesPathOpp, effTurnVal, unboundedRetryOpen);
		boolean rubiesPhase2Direct = rubyTurns == 0 && !vaporDone && effTurnVal > 0
			&& rubiesPathOpp >= 0.0 && rubiesPathOpp < (kSmmDCVaporAdventures * effTurnVal).to_float();
		int execRubyTurns = rubiesExec ? rubyTurns : -1;
		int mallHeadroom = !vaporDone ? smmDCVaporMallHeadroom(fenced, dry, smmSpendStarted(), smmSpendBudget(),
			my_meat(), smmDSettingInt("meatReserve"), reservedOperating,
			smmDSettingInt("crimboMuseumAllowanceFloor"), vAvg, effTurnVal, vMallPrice) : -1;
		if (smmDCVaporCanStillAcquire(smmDSettingBool("crimboVapor"), vMode,
				smmDGet("_smm.daily.failed.crimbo.vapor") == epoch, get_property("_chickenVaporUsed") == "true",
				smmDGet(kSmmDCVaporAttemptKey), smmDGet(kSmmDCVaporKey),
				smmDCVaporDeferredEpochNow(), smmDGet(kSmmDCVaporRetryDoneKey),
				epoch, ownedExec, execRubyTurns >= 0, mallHeadroom >= 0, unboundedRetryOpen)) {
			float ownedOpp = ownedExec ? ownedCost : 0.0;
			float mallOpp = mallHeadroom >= 0 ? vMallPrice.to_float() : 0.0;
			float execRubyOpp = execRubyTurns >= 0 ? rubiesPathOpp : 0.0;
			if (ownedOpp > 0.0) vaporReadyOpp = ownedOpp;
			if (execRubyTurns == 0 && rubiesPhase2Direct && execRubyOpp > 0.0 && (vaporReadyOpp <= 0.0 || execRubyOpp < vaporReadyOpp))
				vaporReadyOpp = execRubyOpp;
			if (execRubyTurns >= 0 && !(execRubyTurns == 0 && rubiesPhase2Direct) && execRubyOpp > 0.0
					&& (vaporReadyOpp <= 0.0 || execRubyOpp < vaporReadyOpp)) {
				vaporRubyTurns = execRubyTurns;
				vaporRubyOpp = execRubyOpp;
				vaporRubyCapRem = remCap;
			}
			if (mallHeadroom >= 0 && mallOpp > 0.0 && (vaporReadyOpp <= 0.0 || mallOpp < vaporReadyOpp)) {
				vaporMallHeadroom = mallHeadroom;
				vaporMallOpp = mallOpp;
			}
		}
	}
	SmmDCSplitState splitSt = smmDCLSplitStateNow();
	int curveTurns = smmDCDietCurveTotalTurns(curve);
	boolean splitSolved = smmDCLSplitOn() && splitSt.ok;
	boolean labPending = smmDTaskPending("crimbo.labyrinth");
	boolean dietPending = smmDTaskPending("diet");
	int expectedBarf = smmDCDietExpectedBarfTurnsFrom(
		smmDCSHasNoBarfFrom(smmDSetting("garboArgs")),
		splitSolved,
		splitSt.turns,
		splitSt.k,
		availTurns,
		curveTurns,
		dietPending);
	int labOffset = labPending ? (splitSolved ? max(0, splitSt.k) : curveTurns) : 0;
	return smmDCDietValuationArgsFrom(true, false, cont, smmDCTurnValue(), curve, "", "", availTurns,
		vaporReadyOpp, hallowPerAdv, vaporRubyTurns, vaporRubyOpp, vaporRubyCapRem, vaporMallHeadroom, vaporMallOpp, expectedBarf, labOffset);
}

// ---------------------------------------------------------------------------
// ask.crimbo (phase 0): both questions at the start of the run

// Side-effect-free readiness check: never runs network/file I/O inside Ready/Done.
// If map has not been attempted yet today, smmDCAsk() runs one guarded refresh
// before deciding whether to prompt (#370).
boolean smmDCLWanted() {
	if (!smmDTaskPending("crimbo.labyrinth") || smmDCLLocation() == $location[none]) return false;
	if (smmDCLMapTargetCount() > 0 || smmDCLMapDownNow()) return true;
	return smmDGet("_smm.crimbo.mapAttemptEpoch") != smmDEpoch();
}

// Unread grimoires that still need ordinary ask.crimbo prompting (excludes a
// verified Gluttony purchase that already carries purchase-derived read approval).
string [int] smmDCGrimoiresToAskFrom(string [int] unread, string buyGluttonyState) {
	string [int] ask;
	foreach i, name in unread {
		if (name == "Grimoire of Gluttony" && buyGluttonyState == "verified") continue;
		ask[count(ask)] = name;
	}
	return ask;
}
string [int] smmDCGrimoiresToAsk() {
	return smmDCGrimoiresToAskFrom(smmDCGrimoiresToRead(), smmDGet(kSmmDCBuyGluttonyKey));
}

// Each question is asked once a day on its own, so a rerun after the
// coordinates are set still asks about labyrinth turns.
boolean smmDCAskGrimoireFrom(string okList, boolean pending, boolean settingOn, int unreadCount) {
	return okList == "" && pending && settingOn && unreadCount > 0;
}
boolean smmDCAskGrimoire() {
	return smmDCAskGrimoireFrom(smmDGet(kSmmDCGrimoiresOkKey), smmDTaskPending("crimbo.grimoires"), smmDSettingBool("crimboGrimoires"), count(smmDCGrimoiresToAsk()));
}
boolean smmDCAskBuyGluttony() {
	return smmDGet(kSmmDCBuyGluttonyKey) == "" && smmDTaskPending("crimbo.grimoires") && smmDSettingBool("crimboGrimoires") && smmDCGluttonyBuyReady();
}
boolean smmDCAskTrial() { return smmDGet(kSmmDCTrialKey) == "" && smmDCLWanted(); }

string smmDCGluttonyMallText(int mallPrice) {
	return mallPrice > 0 ? ("mall " + mallPrice) : "mall unavailable";
}

string smmDCAskReady() {
	if (!smmDCAskGrimoire() && !smmDCAskBuyGluttony() && !smmDCAskTrial()) return "nothing to ask today";
	return "";
}

boolean smmDCAskDone() { return !smmDCAskGrimoire() && !smmDCAskBuyGluttony() && !smmDCAskTrial(); }

void smmDCAsk() {
	if (smmDCAskGrimoire()) {
		buffer okBooks;
		foreach i, book in smmDCGrimoiresToAsk() {
			item it = smmDCItem(book);
			boolean yes = smmConfirm("smmDaily: read " + book + " copy #1 now for its non-negotiable skill? A copy sells for about "
				+ smmDCValue(it).to_int() + " Meat (no answer in a minute is no).", false);
			if (yes) {
				if (length(okBooks) > 0) okBooks.append("|");
				okBooks.append(book);
			}
			smmDLog("ask.crimbo", "NOTE", "read " + book + ": " + (yes ? "yes" : "no"));
		}
		smmDSet(kSmmDCGrimoiresOkKey, length(okBooks) > 0 ? okBooks.to_string() : "false");
	}
	if (smmDCAskBuyGluttony()) {
		item amethyst = smmDCItem("Hell amethyst");
		item book = smmDCItem("Grimoire of Gluttony");
		int gemCost = (kSmmDCGluttonyAmethysts * max(smmDCValue(amethyst), mall_price(amethyst).to_float())).to_int();
		boolean yes = smmConfirm("smmDaily: craft and read Grimoire of Gluttony copy #1 for 1,000 spare Hell amethysts (about "
			+ gemCost + " Meat vs " + smmDCGluttonyMallText(mall_price(book)) + ") to learn Gluttony Enthusiast? (no answer in a minute is no).", false);
		smmDSet(kSmmDCBuyGluttonyKey, yes ? "true" : "false");
		smmDLog("ask.crimbo", "NOTE", "craft+read Grimoire of Gluttony (1,000 amethysts): " + (yes ? "yes" : "no"));
	}
	if (smmDCAskTrial()) {
		smmDCLPreGarboMap("ask.crimbo");
		if (smmDCLMapTargetCount() > 0 || smmDCLMapDownNow()) { // map down on an event day: still ask (plan 1.3)
			boolean fallback = smmDSettingBool("crimboTrialDefault");
			boolean yes = smmConfirm("smmDaily: spend up to " + smmDCLCapNow() + " adventures in the Endless Hell Labyrinth today (gem piles first, then veins, then rooms while they beat Barf)? No answer in a minute is "
				+ (fallback ? "yes" : "no") + ".", fallback);
			smmDSet(kSmmDCTrialKey, yes ? "true" : "false");
			smmDLog("ask.crimbo", "NOTE", "labyrinth turns today: " + (yes ? "yes" : "no"));
		}
	}
	smmDSet(kSmmDCAskedKey, smmDEpoch());
}

// ---------------------------------------------------------------------------
// crimbo.freekills (phase 5, after forced.nc / sword.seed / diet.pregarbo,
// before garbo): strictly 0 paid turns, nobuy, owned spare shadow bricks only.

string smmDCFreeKillsReady() {
	if (!smmDSettingBool("crimboFreeKills")) return "smm.daily.crimboFreeKills is false";
	if (smmDCLLocation() == $location[none]) return "this KoLmafia does not know the Endless Hell Labyrinth (update it)";
	if (smmDGet(kSmmDCLFkDoneKey) == smmDEpoch()) return "already finished today";
	if (smmDGet(kSmmDCLFkStopKey) != "") return "stopped today: " + smmDGet(kSmmDCLFkStopKey);
	if (my_adventures() <= 0) return "no adventures available to start a free fight";
	if (my_inebriety() > inebriety_limit()) return "overdrunk";
	return "";
}

boolean smmDCFreeKillsDone() {
	return smmDGet(kSmmDCLFkDoneKey) == smmDEpoch() || smmDGet(kSmmDCLFkStopKey) != "" || !smmDSettingBool("crimboFreeKills");
}

boolean smmDCLAssertAuthorityOk(boolean [string] skipped, boolean hasPistol, boolean hasBadge, boolean hasMoustache, int castUsed) {
	return !(skipped contains "Assert Your Authority") && smmDNBAssertAvailable(hasPistol, hasBadge, hasMoustache, castUsed);
}

// Next available 0-turn free-kill source in lowest slot/ray opportunity-cost
// order (excludes Spit jurassic acid, a turn-consuming Yellow Ray, #370, and
// Heartstone: BOOM, a certain kill that costs its turn, #766).
string smmDCLNextFreeKill(boolean locketNeeded, float crimboEv, float garboBaseline, boolean [string] skipped) {
	if (!(skipped contains "Shattering Punch") && have_skill($skill[Shattering Punch]) && get_property("_shatteringPunchUsed").to_int() < 3) return "Shattering Punch";
	if (!(skipped contains "Gingerbread Mob Hit") && have_skill($skill[Gingerbread Mob Hit]) && !get_property("_gingerbreadMobHitUsed").to_boolean()) return "Gingerbread Mob Hit";
	if (!(skipped contains "Shocking Lick") && get_property("shockingLickCharges").to_int() > 0) return "Shocking Lick";
	if (!(skipped contains "Chest X-Ray") && available_amount($item[Lil' Doctor&trade; bag]) > 0 && get_property("_chestXRayUsed").to_int() < 3) return "Chest X-Ray";
	if (!(skipped contains "replica bat-oomerang") && item_amount($item[replica bat-oomerang]) > 0 && get_property("_usedReplicaBatoomerang").to_int() < 3) return "replica bat-oomerang";
	if (!(skipped contains "Fire the Jokester's Gun") && available_amount($item[The Jokester's gun]) > 0 && !get_property("_firedJokestersGun").to_boolean()) return "Fire the Jokester's Gun";
	if (smmDCLAssertAuthorityOk(skipped, available_amount($item[Sheriff pistol]) > 0, available_amount($item[Sheriff badge]) > 0, available_amount($item[Sheriff moustache]) > 0, get_property("_assertYourAuthorityCast").to_int())) return "Assert Your Authority";
	if (!(skipped contains "Free-For-All") && have_skill($skill[Free-For-All]) && have_effect($effect[Everything Looks Red]) == 0) return "Free-For-All";
	skill wrath = smmDCSkill("Wrath Enthusiast");
	if (!(skipped contains "Wrath Enthusiast") && wrath != $skill[none] && have_skill(wrath) && have_effect($effect[Everything Looks Red]) == 0) return "Wrath Enthusiast";
	item brick = $item[shadow brick];
	if (!(skipped contains "shadow brick") && item_amount(brick) > 0 && smmMuseumSpareCopies(brick) > 0 && get_property("_shadowBricksUsed").to_int() < 13
			&& smmDCLFreeKillWorth(locketNeeded, crimboEv, garboBaseline, true, mall_price(brick)))
		return "shadow brick";
	return "";
}
string smmDCLNextFreeKill(boolean locketNeeded, float crimboEv, float garboBaseline) {
	boolean [string] none;
	return smmDCLNextFreeKill(locketNeeded, crimboEv, garboBaseline, none);
}

boolean smmDCLFreeKillReadyNow(string fk) {
	if (fk == "Shocking Lick") return get_property("shockingLickCharges").to_int() > 0;
	if (fk == "replica bat-oomerang") return item_amount($item[replica bat-oomerang]) > 0;
	if (fk == "shadow brick") return item_amount($item[shadow brick]) > 0;
	if (fk == "Chest X-Ray") return have_equipped($item[Lil' Doctor&trade; bag]);
	if (fk == "Fire the Jokester's Gun") return have_equipped($item[The Jokester's gun]);
	if (fk == "Assert Your Authority") {
		return smmDNBAssertReady(
			have_equipped($item[Sheriff pistol]),
			have_equipped($item[Sheriff badge]),
			have_equipped($item[Sheriff moustache]),
			get_property("_assertYourAuthorityCast").to_int(),
			have_skill($skill[Assert Your Authority]));
	}
	skill sk = smmDCSkill(fk);
	return sk != $skill[none] && have_skill(sk) && my_mp() >= mp_cost(sk);
}

// Strictly 0-turn free-kill macro: never falls through to a paid kill macro;
// if the free-kill skill/item does not end combat, combat stays open and
// smmDCFreeKills stops softly for manual resolution (#370).
string smmDCLFreeKillMacro(string source) {
	if (source == "replica bat-oomerang") return "use replica bat-oomerang;";
	if (source == "shadow brick") return "use shadow brick;";
	skill sk = smmDCSkill(source);
	string ref = sk != $skill[none] ? sk.to_int().to_string() : source;
	return "if hasskill " + ref + ";skill " + ref + ";endif;";
}

// Prepend Steal Monster's Heart before a free kill only in safe physical rooms
// so elemental damage is never risked for an extra round (#727).
string smmDCLFreeKillCombatMacro(string fkMacro, string stealMacro, boolean physicalRoom) {
	if (!physicalRoom || stealMacro == "") return fkMacro;
	return stealMacro + fkMacro;
}

// True when the planner holds what this free kill spends for another owner (#556).
boolean smmDCLFreeKillHeld(string source, string macro) {
	string why = smmGateFightProblem(macro, 0);
	if (why != "") smmDLog("crimbo.freekills", "NOTE", "skipping " + source + ": " + why);
	return why != "";
}

boolean smmDCLIsCrimboMonster(monster m) {
	if (m == $monster[none]) return false;
	location lab = smmDCLLocation();
	if (lab == $location[none]) return false;
	foreach i, foe in get_monsters(lab) if (foe == m) return true;
	return m.name.to_lower_case() == "1-horned demon";
}

// Missing A-Z locket letters among the 26 labyrinth monsters. When refresh=true
// and < 3 reminisces are used, refreshes via smmCLocket() once; on post-kill
// iterations (refresh=false), reads KoLmafia's live get_locket_monsters()
// directly without reopening choice 1463 (#370).
string smmDCLMissingLocketLetters(boolean refresh) {
	if (available_amount($item[combat lover's locket]) <= 0) return "";
	boolean [monster] have = (refresh && count(cllMonstersFought(false)) < 3) ? smmCLocket() : get_locket_monsters();
	if (count(have) == 0) {
		smmDLog("crimbo.freekills", "NOTE", "locket monster list returned empty; treating locket status as unknown (fail-safe)");
		return "?";
	}
	buffer missing;
	location lab = smmDCLLocation();
	if (lab == $location[none]) return "";
	foreach i, foe in get_monsters(lab) {
		if (!foe.copyable || foe.boss || (have contains foe)) continue;
		matcher m = create_matcher("^hellmob([a-z])\\.gif$", foe.image);
		if (m.find() && !missing.to_string().contains_text(m.group(1))) missing.append(m.group(1));
	}
	return missing.to_string();
}
string smmDCLMissingLocketLetters() { return smmDCLMissingLocketLetters(true); }

void smmDCLLeave();
string smmDCLMacro();
void smmDCLCount(int before);
SmmDCLTurn smmDCLNewTurn(string kind, string pos, string room, string elem);
string smmDCLAcquiredText(int [string] got);

void smmDCLFinishFree(SmmDCLTurn turn, string page, int meatBefore, float gemPrice, boolean won) {
	if (!won) turn.kind = "failed";
	turn.outcome = won ? "collected" : "failed";
	turn.monster = last_monster().to_string();
	turn.hpAfter = my_hp();
	turn.meat = my_meat() - meatBefore;
	int [string] got = smmDCLAcquired(page);
	turn.items = smmDCLAcquiredText(got);
	turn.realizedValue = max(0, turn.meat);
	foreach name, qty in got {
		if (name == "Crimbonium pickaxe") continue;
		string elem = smmDCLGemNameToElement(name);
		turn.realizedValue += qty * (elem == turn.element ? gemPrice : smmDCLItemValue(smmDCItem(name)));
	}
	smmDCLWrite(smmDEpoch() + "|" + my_turncount() + "|" + turn.pos, turn);
}

// A free-kill room is free only when neither the turn count nor the adventures
// moved. A mafia thumb ring can hand the adventure back, so a turn spent is paid
// even with none lost (1 turn, 0 adventures on 2026-12-28, #766).
boolean smmDCLFreeKillPaidFrom(int turnsSpent, int advSpent) { return turnsSpent > 0 || advSpent > 0; }

// What the room's fight is expected to drop, apart from what chose it: the
// selection EV also counts the chance of a pickaxe and an element's heal cost.
float smmDCLRoomLootEvFrom(float selectionEv, float pickaxeTerm, float healCost) {
	return max(0.0, selectionEv - pickaxeTerm + max(0.0, healCost));
}

// The journal line of a finished room, free or paid.
string smmDCLFreeKillLineFrom(boolean paid, int turnsSpent, int advSpent, string source, string foe, string pos, string room,
		float selectionEv, float lootEv, float realized) {
	return (paid ? "paid victory (" + source + ", " + turnsSpent + " turns, " + advSpent + " adventures)" : "free kill (" + source + ")")
		+ " vs " + foe + " at " + pos + " (" + room + "); chosen at EV " + round(selectionEv)
		+ ", Meat and items " + round(realized) + " against " + round(lootEv) + " modelled";
}

void smmDCLPrepCombatFamiliar(string task);
string smmDCLCombatMaxSpecNow(string elem, boolean forFreeKill, boolean forLocket, string fkSource, boolean overdrunkWineglass);

void smmDCLFkStop(string why, boolean problem) {
	smmDSet(kSmmDCLFkStopKey, why);
	smmDLog("crimbo.freekills", "NOTE", "stopped: " + why);
	if (problem && smmDTaskProblem == "") smmDTaskProblem = "crimbo.freekills: " + why;
}

void smmDCFreeKills() {
	string task = "crimbo.freekills";
	if (current_round() != 0 || handling_choice()) {
		smmDCLFkStop("a fight or choice was already open", true);
		return;
	}
	string epoch = smmDEpoch();
	smmDCLRefreshMap(false);
	if (count(smmDCLMapRows()) == 0) {
		if (smmDGet("_smm.crimbo.mapStatus") == "ok") smmDSet(kSmmDCLFkDoneKey, epoch);
		smmDLog(task, "NOTE", "no live labyrinth map rows available (status: " + smmDGet("_smm.crimbo.mapStatus") + "); skipping free kills");
		return;
	}
	string missing = smmDCLMissingLocketLetters(true);
	if (missing == "?") {
		smmDCLFkStop("locket monster list returned empty (unknown locket state)", false);
		return;
	}
	if (smmDGet("_smm.daily.crimboLocketMissing") != epoch) { // #390 2.7: logged daily until 0
		smmDSet("_smm.daily.crimboLocketMissing", epoch);
		smmDLog(task, "NOTE", "locket: " + length(missing) + " labyrinth monsters still missing (one letter each)" + (missing != "" ? " (" + missing + ")" : ""));
	}
	int fkBaseline = smmDSettingInt("crimboGarboFkBaseline");
	if (smmDCLSplitOn()) { // #390 2.7: garbo sandworm EV less drum machine if it moved >20%
		int drum = mall_price($item[drum machine]);
		int fromEv = smmDCSFkBaselineFrom(fkBaseline, smmDSettingInt("crimboSandwormEv").to_float(), drum, 0.20);
		smmDLog(task, "NOTE", "free-kill baseline " + fromEv + " (setting " + fkBaseline + ", sandworm EV " + smmDSettingInt("crimboSandwormEv")
			+ (smmDSettingInt("crimboSandwormEv") <= 0 ? " not exposed by garbo" : "") + ", drum machine " + drum + ")");
		fkBaseline = fromEv;
	}
	float garboBase = max(fkBaseline.to_float(), smmDCEffectiveTurnValue().to_float());
	if (smmDNBIsNoBarfNow()) smmDNBClaimSheriffPropsNow();
	smmDCLPool();
	int prevAA = get_auto_attack();
	familiar prevFam = my_familiar();
	item prevFamEq = familiar_equipped_equipment(prevFam);
	cli_execute("checkpoint");
	smmDSet("_smm.daily.crimboRested", get_property("timesRested"));
	try {
		set_auto_attack(0); // server-synced: prevent round-0 auto-attack from burning a paid turn
		if (get_auto_attack() != 0) {
			smmDCLFkStop("could not disable auto-attack before free kills (still " + get_auto_attack() + ")", false);
			return;
		}
		boolean [string] skippedFk;
		boolean noElemental = (smmDGet("_smm.crimbo.noElementalEpoch") == epoch);
		boolean locketDone = (missing == "");
		int kills = 0;
		while (my_adventures() > 0 && kills < 30) {
			smmDRequireEpoch(epoch);
			if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) {
				smmDSet(kSmmDCLFkDoneKey, epoch);
				smmDLog(task, "NOTE", "free kills stopped: within rollover buffer");
				break;
			}
			if (have_effect($effect[Beaten Up]) > 0) {
				boolean cast; // the effect check below decides
				if (have_skill($skill[Tongue of the Walrus]) && my_mp() >= mp_cost($skill[Tongue of the Walrus]))
					cast = smmCast(1, $skill[Tongue of the Walrus]);
				if (have_effect($effect[Beaten Up]) > 0) {
					smmDCLFkStop("Beaten Up could not be cured with owned MP", true);
					break;
				}
			}
			// Pick best eligible non-POI combat room (physical or measured-safe elemental only, #370).
			// For locket: rank by missing-letter probability, breaking ties by
			// physical safety and room EV; if no safe room has a missing letter,
			// fall through to post-locket EV selection.
			string pickPos = "";
			SmmDCLMapRow pickRow;
			float bestScore = -1.0;
			float bestEv = -1.0;
			boolean forLocket = !locketDone && missing != "";
			foreach pos, row in smmDCLMapRows() {
				if (row.poiKey != "" || row.poiTitle != "" || !smmDCLPosOk(pos)) continue;
				if (!smmDCLElementOk(row.element) || smmDCLPlace(row.name) == "") continue;
				if (noElemental && row.element != "physical") continue;
				if (forLocket) {
					float score = smmDCLLocketRoomScore(row.letters, missing);
					if (score <= 0) continue;
					SmmDCLRoom cand = new SmmDCLRoom(pos, row.name, row.element);
					float candEv = smmDCLValueOf(cand, -1.0, false);
					float tie = (row.element == "physical" ? 1000.0 : 0.0) + min(999.0, max(0.0, candEv) * 0.01);
					float total = score * 10000.0 + tie;
					if (total > bestScore) { bestScore = total; pickPos = pos; pickRow = row; bestEv = candEv; }
				} else {
					SmmDCLRoom cand = new SmmDCLRoom(pos, row.name, row.element);
					float candEv = smmDCLValueOf(cand, -1.0, false);
					if (candEv > bestEv) { bestEv = candEv; bestScore = candEv; pickPos = pos; pickRow = row; }
				}
			}
			if (pickPos == "") {
				if (forLocket) {
					locketDone = true;
					clear(skippedFk);
					smmDLog(task, "NOTE", "no safe combat room with remaining missing locket letters (" + missing + "); switching to post-locket EV");
					continue;
				}
				smmDSet(kSmmDCLFkDoneKey, epoch);
				smmDLog(task, "NOTE", "no eligible combat room");
				break;
			}
			float ev = bestEv;
			if (!forLocket && ev <= garboBase) {
				smmDSet(kSmmDCLFkDoneKey, epoch);
				smmDLog(task, "NOTE", "post-locket Crimbo EV (" + ev.to_int() + ") <= garbo baseline (" + garboBase.to_int() + "); leaving free kills for garbo");
				break;
			}
			string fk = smmDCLNextFreeKill(forLocket, ev, garboBase, skippedFk);
			if (fk == "") {
				if (forLocket) {
					locketDone = true;
					clear(skippedFk);
					smmDLog(task, "NOTE", "no eligible free kills for locket room (EV " + ev.to_int() + "); switching to post-locket EV");
					continue;
				}
				smmDSet(kSmmDCLFkDoneKey, epoch);
				smmDLog(task, "NOTE", "no eligible free kills remaining");
				break;
			}
			string macro = smmDCLFreeKillMacro(fk);
			if (!smmDCLFreeKillMacroOk(macro) || smmDCLFreeKillHeld(fk, macro)) {
				skippedFk[fk] = true;
				continue;
			}
			smmDCLPrepCombatFamiliar(task);
			string maxSpec = smmDCLCombatMaxSpecNow(pickRow.element, true, forLocket, fk, false);
			if (!maximize(maxSpec, false)) {
				skippedFk[fk] = true;
				continue;
			}
			if (forLocket && !have_equipped($item[combat lover's locket])) {
				locketDone = true;
				clear(skippedFk);
				smmDLog(task, "NOTE", "combat lover's locket could not be equipped; switching to post-locket EV");
				continue;
			}
			if (!smmDCLFreeKillReadyNow(fk)) {
				skippedFk[fk] = true;
				continue;
			}
			if (pickRow.element != "physical" && (my_maxhp() < smmDSettingInt("crimboHotMaxHp") || my_maxhp() < smmDSettingInt("crimboHotStartHp"))) {
				noElemental = true;
				smmDSet("_smm.crimbo.noElementalEpoch", epoch);
				smmDLog(task, "NOTE", "max HP " + my_maxhp() + " below elemental floor; falling back to physical rooms");
				continue;
			}
			boolean needsFull = smmDCLNeedsFullHp(pickRow.element, pickRow.letters);
			int targetHp = smmDCLStartHpTarget(pickRow.element, my_maxhp(), smmDSettingInt("crimboHotMaxHp"), smmDSettingInt("crimboHotStartHp"), smmDSettingInt("crimboHpFloor"), needsFull);
			if (my_hp() < targetHp) smmSpendRestoreOwnedHP(targetHp);
			if (get_property("timesRested") != smmDGet("_smm.daily.crimboRested")) {
				smmDCLFkStop("HP recovery used a free rest", true);
				break;
			}
			// Recheck free-kill readiness AFTER HP recovery (e.g., Cocoon MP spend) (#370).
			if (!smmDCLFreeKillReadyNow(fk) || smmDCLFreeKillHeld(fk, macro)) {
				skippedFk[fk] = true;
				continue;
			}
			if (!smmDCLHpSafe(pickRow.element, my_maxhp(), my_hp(), smmDSettingInt("crimboHotMaxHp"), smmDSettingInt("crimboHotStartHp"), smmDSettingInt("crimboHpFloor"), needsFull)) {
				if (pickRow.element != "physical" && !noElemental) {
					noElemental = true; // fall back to safe physical rooms instead of stopping the day
					smmDSet("_smm.crimbo.noElementalEpoch", epoch);
					continue;
				}
				smmDCLFkStop("HP/maxHP below safe floor (" + my_hp() + "/" + my_maxhp() + ") for " + pickRow.element, false);
				break;
			}
			int turnsBefore = my_turncount();
			int advBefore = my_adventures();
			string trailBefore = get_property("lastAdventureTrail");
			SmmDCLTurn fkTurn = smmDCLNewTurn("freekill", pickPos, pickRow.name, pickRow.element);
			fkTurn.freeKillSource = fk;
			float pity = smmDCLPickaxePityTerm(smmDCLPickaxesDroppedNow(), smmDCValue(smmDCItem("Crimbonium pickaxe")));
			fkTurn.expectedEV = smmDCLRoomLootEvFrom(ev, pity, pickRow.element == "physical" ? 0.0 : smmDSettingInt("crimboHealCost").to_float());
			fkTurn.distance = smmDCLRoomDistanceNow(pickPos);
			int fkMeat = my_meat();
			float fkGem = smmDCLRoomGemValueNow(pickRow.element);
			if (!smmDCLBeginAction(task, "freekill", pickPos, fkGem, forLocket ? "locket" : "free", ev, garboBase, "")) break;
			string page = visit_url("crimbo26.php?action=adventure&pos=" + pickPos, false);
			if (current_round() == 0 && !smmDCLWon(page) && !page.contains_text("fight.php")) {
				smmDCLInvalidatePos(pickPos);
				if (handling_choice()) smmDCLLeave();
				boolean spentTurn = my_turncount() > turnsBefore || my_adventures() < advBefore;
				if (spentTurn) smmDCLCount(turnsBefore);
				smmDCLFinishFree(fkTurn, page, fkMeat, fkGem, false);
				smmDCLFkStop("room " + pickPos + " did not start a fight", current_round() != 0 || handling_choice() || spentTurn);
				break;
			}
			// Unexpected non-Crimbo monster (e.g. paid wanderer): never spend an
			// unapproved paid turn; stop with task problem so garbo does not run mid-combat (#370).
			if (!smmDCLIsCrimboMonster(last_monster())) {
				if (my_turncount() > turnsBefore || my_adventures() < advBefore) smmDCLCount(turnsBefore);
				smmDCLFinishFree(fkTurn, page, fkMeat, fkGem, false);
				smmDCLFkStop("unexpected non-Crimbo monster (" + last_monster() + ") at " + pickPos + "; stopping without spending a paid turn", true);
				break;
			}
			string combatMacro = smmDCLFreeKillCombatMacro(macro, smmHStealMacro(last_monster()), pickRow.element == "physical");
			if (!(current_round() == 0 && smmDCLWon(page))) page += smmGateRunCombat(combatMacro);
			string trail = get_property("lastAdventureTrail");
			boolean moved = trail != trailBefore && smmDCLPlace(trail) != "";
			if (moved && trail.to_lower_case() != pickRow.name.to_lower_case()) {
				smmDCLInvalidatePos(pickPos);
				smmDLog(task, "NOTE", "shared map room at " + pickPos + " changed (" + pickRow.name + " -> " + trail + "); invalidated for today");
			}
			if (current_round() != 0 || handling_choice() || !smmDCLWon(page)) {
				if (my_turncount() > turnsBefore || my_adventures() < advBefore) smmDCLCount(turnsBefore);
				smmDCLFinishFree(fkTurn, page, fkMeat, fkGem, false);
				smmDCLFkStop("combat did not finish cleanly at " + pickPos, true);
				break;
			}
			smmDCLFinishFree(fkTurn, page, fkMeat, fkGem, true);
			int fkTurns = my_turncount() - turnsBefore;
			int fkAdv = advBefore - my_adventures();
			boolean fkPaid = smmDCLFreeKillPaidFrom(fkTurns, fkAdv);
			smmDLog(task, "NOTE", smmDCLFreeKillLineFrom(fkPaid, fkTurns, fkAdv, fk, last_monster().to_string(), pickPos, pickRow.name,
				ev, fkTurn.expectedEV, fkTurn.realizedValue));
			if (fkPaid) {
				smmDCLCount(turnsBefore); // account for any unavoidable paid turn before stopping
				smmDCLFkStop("unexpected paid turn spent during free kill (" + fk + "); stopping immediately", true);
				break;
			}
			kills += 1;
			if (my_hp() < smmDSettingInt("crimboHpFloor")) {
				if (pickRow.element != "physical" && !noElemental) {
					noElemental = true;
					smmDSet("_smm.crimbo.noElementalEpoch", epoch);
					smmDLog(task, "NOTE", "post-fight HP " + my_hp() + " below floor " + smmDSettingInt("crimboHpFloor") + " in " + pickRow.element + " room; disabling elemental rooms for today");
				} else {
					smmDCLFkStop("post-fight HP " + my_hp() + " under floor of " + smmDSettingInt("crimboHpFloor") + " in " + pickRow.name, true);
					break;
				}
			}
			if (forLocket) {
				missing = smmDCLMissingLocketLetters(false);
				if (missing == "?") {
					smmDCLFkStop("locket monster list returned empty (unknown locket state)", false);
					break;
				}
				if (missing == "") locketDone = true;
			}
		}
		if (kills >= 30 && smmDGet(kSmmDCLFkStopKey) == "") smmDSet(kSmmDCLFkDoneKey, epoch);
	} finally {
		if (current_round() == 0 && !handling_choice()) {
			set_auto_attack(prevAA);
			if (my_familiar() != prevFam) { boolean okFam = use_familiar(prevFam); }
			if (prevFamEq != $item[none] && familiar_equipped_equipment(my_familiar()) != prevFamEq) { boolean okEq = equip($slot[familiar], prevFamEq); }
			boolean okOut = outfit("checkpoint");
		} else {
			smmDLog(task, "NOTE", "fight or choice still open; left auto-attack at 0 and skipped checkpoint/familiar restore");
		}
	}
}

// ---------------------------------------------------------------------------
// crimbo.labyrinth (phase 5, after garbo)

int smmDCLDeferredVaporBootstrapBudgetFrom(int budgetNow, int usableLabTurns, int coords, boolean retryAllowed) {
	return (budgetNow <= 0 && coords > 0 && usableLabTurns > 0 && retryAllowed) ? usableLabTurns : 0;
}

int smmDCLDeferredVaporBootstrapBudgetNow(int budgetNow, int coords) {
	if (budgetNow > 0 || coords <= 0) return 0;
	int usable = smmDCLDeferredVaporUsableTurnsNow();
	if (usable <= 0) return 0;
	string epoch = smmDEpoch();
	item vapor = smmDCItem("chicken vapor");
	item ruby = smmDCItem("Hell ruby");
	if (vapor == $item[none] || ruby == $item[none]) return 0;
	string mode = (smmDTaskIndex contains "crimbo.vapor") ? smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.vapor"]]) : "off";
	boolean rolloverOk = smmDSecondsToRollover() >= smmDRolloverBufferMinNow() * 60;
	boolean allowed = smmDCVaporDeferredRetryAllowed(smmDCVaporDeferredEpochNow(), smmDGet(kSmmDCVaporRetryDoneKey),
		smmDGet(kSmmDCVaporAttemptKey), epoch, smmDSettingBool("crimboVapor"), mode,
		smmDGet("_smm.daily.failed.crimbo.vapor") == epoch, my_inebriety() <= inebriety_limit(),
		current_round() == 0 && !handling_choice(), rolloverOk, get_property("_chickenVaporUsed") == "true",
		smmDCSpareGemsAboveReserve(ruby));
	return smmDCLDeferredVaporBootstrapBudgetFrom(budgetNow, usable, coords, allowed);
}

string smmDCLReady() {
	// plan 1.3: while the map is down, the labyrinth runs once to try it again
	if (smmDCLMapHoldNow() && smmDGet(kSmmDCLMapLabRetryKey) != smmDEpoch()) return "";
	int coords = smmDCLMapTargetCount();
	int bud = smmDCLBudgetNow();
	int eff = max(bud, smmDCLDeferredVaporBootstrapBudgetNow(bud, coords));
	return smmDCLBlock(smmDCLLocation() != $location[none], smmDGet(kSmmDCTrialKey), smmDGet(kSmmDCLStopKey),
		coords, 0, eff);
}

boolean smmDCLDone() {
	// plan 1.3: the map is still down after crimbo.labyrinth tried it again; garbo.final tries once more
	if (smmDCLMapDownNow() && smmDGet(kSmmDCLMapLabRetryKey) == smmDEpoch()) return true;
	// before garbo has run, a low adventure count is not "done": the diet and
	// garbo come first and set the real leave
	if (smmDGet(kSmmDCLStopKey) != "") return true;
	// without today's map the pile share is unknown: only crimboTurns counts
	if ((smmDCLHasLiveMap() || smmDCTurns() > 0) && smmDCLSpent() >= smmDCLCapNow()) return true;
	int coords = smmDCLMapTargetCount();
	int bud = smmDCLBudgetNow();
	int eff = max(bud, smmDCLDeferredVaporBootstrapBudgetNow(bud, coords));
	// a reservation garbo left and now used up is done, even with the last
	// vein mined or the last room dropped
	if (smmDGet(kSmmDCLLeaveKey) != "" && eff <= 0) return true;
	if (smmDGet(kSmmDCTrialKey) != "true") return false;
	boolean garboRan = smmDGet(kSmmDCLLeaveKey) != "" || !smmDTaskPending("garbo");
	// Post-garbo with a live map and zero executable targets remaining (e.g.
	// only deferred or unknown positions left): complete cleanly.
	if (garboRan && smmDCLHasLiveMap() && coords <= 0) return true;
	if (coords <= 0) return false;
	return garboRan && eff <= 0;
}

// The host task while the labyrinth runs as a spend-down inside garbo.final or
// diet.finish; "" in crimbo.labyrinth itself (#429).

// Whether a problem stop is charged to the running task (smmDTaskProblem). In
// crimbo.labyrinth: always. Inside a host: only with a fight or choice open,
// which garbo must not start on top of. Otherwise the stop key has already
// ended the labyrinth for today and the critical host goes on to garbo (#429).
boolean smmDCLStopChargesTaskFrom(boolean problem, boolean hosted, boolean encounterOpen) {
	return problem && (!hosted || encounterOpen);
}
// A soft stop: no abort(), so the close.* tasks run; the turns left fall to
// garbo.final. problem=true marks the task failed for the report.
void smmDCLStop(string why, boolean problem) {
	smmDSet(kSmmDCLStopKey, why);
	smmDLog("crimbo.labyrinth", problem ? "FAIL" : "NOTE", "labyrinth stopped for today: " + why);
	if (!problem) return;
	// a chained fight or a choice still to come counts as open too
	boolean encounterOpen = current_round() != 0 || handling_choice() || in_multi_fight() || choice_follows_fight();
	if (!smmDCLStopChargesTaskFrom(problem, smmDCLHostTask != "", encounterOpen)) {
		smmDLog(smmDCLHostTask, "NOTE", "labyrinth spend-down stopped (" + why + "): charged to crimbo.labyrinth, " + smmDCLHostTask + " carries on");
		return;
	}
	if (smmDTaskProblem == "") smmDTaskProblem = "crimbo.labyrinth: " + why;
}

string smmDCLMacro() {
	string macro = smmDSetting("crimboMacro");
	if (macro == "") macro = smmDCLDefaultMacro();
	// run_combat takes a string with a ";" as macro text, without one as a
	// function name (KoLmafia's Macrofier.setMacroOverride)
	if (!macro.contains_text(";")) macro += ";";
	return macro;
}

// MP the default macro casts: Sing Along and five Saucegeysers (0 without the skills).
int smmDCLMacroMp() {
	int mp = 0;
	skill sing = "Sing Along".to_skill();
	if (sing != $skill[none] && have_skill(sing)) mp += mp_cost(sing);
	if (have_skill($skill[Saucegeyser])) mp += 5 * mp_cost($skill[Saucegeyser]);
	return mp;
}
// MP to have before a fight: the macro's, on top of what the planner holds for others (#556).
int smmDCLMpWanted() {
	int mp = smmDCLMacroMp();
	return mp > 0 ? mp + burnMPHeldForOthers() : 0;
}

string smmDCLOutfitDone;
boolean smmDCLNoHot; // the hot-room outfit fell short of crimboHotMaxHp this run

boolean smmDCLCheckNoRestSpent(string context) {
	string baseline = smmDGet("_smm.daily.crimboRested");
	if (baseline != "" && get_property("timesRested") != baseline) {
		smmDCLStop("free rests changed during " + context + " (" + baseline + " -> " + get_property("timesRested") + ")", true);
		return false;
	}
	return true;
}

boolean smmDCLRenewResBuffs(string elem) {
	if (!smmDCLCheckNoRestSpent("buff check")) return false;
	skill [int] want; want[0] = $skill[Elemental Saucesphere]; want[1] = $skill[Astral Shell];
	if (elem == "cold" || elem == "sleaze") want[2] = $skill[Scarysauce];
	foreach i, sk in want {
		if (!have_skill(sk)) continue;
		effect ef = to_effect(sk);
		if (ef != $effect[none] && have_effect(ef) > 1) continue;
		if (!smmSpendLibraryCast(sk)) continue;
		boolean ok = smmRPUseSkill(1, sk);
		if (!smmDCLCheckNoRestSpent(sk.to_string())) return false;
	}
	return true;
}

boolean smmDCLFeelPeacefulReady() {
	skill fp = "Feel Peaceful".to_skill();
	if (fp == $skill[none] || !have_skill(fp)) return false;
	effect ef = to_effect(fp);
	return !(ef != $effect[none] && have_effect(ef) > 0) && get_property("_feelPeacefulUsed").to_int() < 3;
}
// Whether a pile's listed need rules out visiting it now. A shortfall of 1 or 2
// is still visited while Feel Peaceful can make it up (smmDCLCanRetryWithFeelPeaceful).
boolean smmDCLListedShort(int listNeed, int have, boolean peacefulReady) {
	return listNeed > 0 && have < listNeed && !(peacefulReady && listNeed - have <= 2);
}
boolean smmDCLCastFeelPeaceful() {
	if (!smmDCLFeelPeacefulReady()) return false;
	skill fp = "Feel Peaceful".to_skill();
	effect ef = to_effect(fp);
	boolean ok = smmRPUseSkill(1, fp);
	if (!smmDCLCheckNoRestSpent("Feel Peaceful")) return false;
	return ok && (ef == $effect[none] || have_effect(ef) > 0);
}

boolean smmDCLCanRetryWithFeelPeaceful(string outcome, boolean isGiant, int preAttemptBudget, int advNow, int need, int have) {
	return outcome == "resistance_short" && !isGiant && preAttemptBudget > 0 && advNow > 0 && need > 0 && need - have >= 1 && need - have <= 2;
}
boolean smmDCLFeelPeacefulIncreased(boolean castOk, int haveBefore, int haveAfter) { return castOk && haveAfter > haveBefore; }
boolean smmDCLShouldConsumeUnknownRetry(boolean inUnknowns, SmmDCLUnknownEntry entry, int curRev, boolean preChecksPassed) {
	return preChecksPassed && inUnknowns && smmDCLUnknownRetryEligible(entry, curRev);
}

boolean smmDCLRestoreFamiliar(familiar prevFam, item prevFamEq) {
	if (my_familiar() != prevFam) { boolean okFam = use_familiar(prevFam); }
	if (prevFamEq != $item[none] && familiar_equipped_equipment(my_familiar()) != prevFamEq) { boolean okEq = equip($slot[familiar], prevFamEq); }
	return my_familiar() == prevFam && (prevFamEq == $item[none] || familiar_equipped_equipment(my_familiar()) == prevFamEq);
}

boolean smmDCLOverdrunkWineglass; // true while dressing for overdrunk Hell combat (#715)
boolean smmDCLNeedReflexBag; // true while dressing for a 2-letter room that plans Reflex Hammer (#715)

void smmDCLPrepCombatFamiliar(string task) {
	string want = smmDCLPickCombatFamiliar(
		have_familiar($familiar[Reagnimated Gnome]),
		available_amount($item[gnomish housemaid's kgnee]) > 0,
		have_familiar($familiar[Temporal Riftlet]));
	if (want == "") return;
	familiar fam = want.to_familiar();
	if (fam == $familiar[none] || !have_familiar(fam)) return;
	if (my_familiar() != fam && !use_familiar(fam))
		smmDLog(task, "NOTE", "could not switch to " + want + " before Hell combat");
	if (my_familiar() == $familiar[Reagnimated Gnome] && available_amount($item[gnomish housemaid's kgnee]) > 0
			&& familiar_equipped_equipment($familiar[Reagnimated Gnome]) != $item[gnomish housemaid's kgnee]) {
		boolean okEq = equip($slot[familiar], $item[gnomish housemaid's kgnee]);
	}
}

string smmDCLCombatMaxSpecNow(string elem, boolean forFreeKill, boolean forLocket, string fkSource, boolean overdrunkWineglass) {
	boolean shackleSafe = smmDSettingBool("crimboFamiliarShackleSafe") || smmDCItem("familiar shackle") == $item[none];
	boolean lockKgnee = my_familiar() == $familiar[Reagnimated Gnome] && available_amount($item[gnomish housemaid's kgnee]) > 0;
	boolean wantBatWings = !forFreeKill && available_amount($item[bat wings]) > 0
		&& can_equip($item[bat wings]) && get_property("_batWingsFreeFights").to_int() < 5;
	item petasus = smmDCItem("pegasus petasus");
	boolean hasPetasus = !forFreeKill && petasus != $item[none] && available_amount(petasus) > 0 && can_equip(petasus);
	return smmCodpieceExcludeHeld(smmDCLCombatMaxSpec(elem, forFreeKill, forLocket, fkSource, shackleSafe,
		available_amount($item[mafia thumb ring]) > 0,
		available_amount($item[Pantsgiving]) > 0,
		available_amount($item[Designer Sweatpants]) > 0,
		available_amount($item[Everfull Dart Holster]) > 0,
		have_effect($effect[Everything Looks Red]) == 0,
		available_amount($item[Lucky Gold Ring]) > 0,
		available_amount($item[Mr. Cheeng's spectacles]) > 0,
		available_amount($item[Mr. Screege's spectacles]) > 0,
		available_amount($item[Buddy Bjorn]) > 0,
		available_amount($item[Crown of Thrones]) > 0,
		overdrunkWineglass,
		lockKgnee,
		wantBatWings,
		hasPetasus));
}

boolean smmDCLForceLocket = false;

boolean smmDCLDress(string mode, string elem) {
	if (mode == "pile") {
		// Always renew short/expiring buffs BEFORE the smmDCLOutfitDone cache return.
		if (!smmDCLRenewResBuffs(elem)) return false;
		if (have_familiar($familiar[Exotic Parrot]) && my_familiar() != $familiar[Exotic Parrot]) {
			if (!use_familiar($familiar[Exotic Parrot]))
				smmDLog("crimbo.labyrinth", "NOTE", "could not switch to Exotic Parrot before " + elem + " pile");
		}
	} else {
		smmDCLPrepCombatFamiliar("crimbo.labyrinth");
	}
	boolean redReady = have_effect($effect[Everything Looks Red]) == 0;
	boolean batFlapsReady = available_amount($item[bat wings]) > 0 && can_equip($item[bat wings])
		&& get_property("_batWingsFreeFights").to_int() < 5;
	string reflexSrc = smmDCLNeedReflexBag ? "Reflex Hammer" : "";
	string key = mode + ":" + elem + (mode == "fight" ? (":" + redReady + ":" + smmDCLOverdrunkWineglass + ":" + smmDCLNeedReflexBag + ":" + batFlapsReady + ":" + smmDCLForceLocket) : "");
	if (smmDCLOutfitDone == key) return true;
	string spec = mode == "pile"
		? ("1000 " + elem + " resistance, -tie" + (!smmDSettingBool("crimboFamiliarShackleSafe") && smmDCItem("familiar shackle") != $item[none] ? ", -equip familiar shackle" : ""))
		: smmDCLCombatMaxSpecNow(elem, false, smmDCLForceLocket, reflexSrc, smmDCLOverdrunkWineglass);
	if (!maximize(spec, false)) return false; // tried again before the next fight
	smmDCLOutfitDone = key;
	return true;
}
boolean smmDCLDress(string elem) { return smmDCLDress("fight", elem); }

string smmDCLAcquiredText(int [string] got) {
	buffer out;
	foreach name, n in got {
		if (length(out) > 0) out.append(",");
		out.append(name + ":" + n);
	}
	return out.to_string();
}

SmmDCLTurn smmDCLNewTurn(string kind, string pos, string room, string elem) {
	SmmDCLTurn turn;
	turn.kind = kind;
	turn.pos = pos;
	turn.room = room;
	turn.element = elem;
	turn.familiar = my_familiar().to_string();
	turn.itemDrop = numeric_modifier("Item Drop").to_int();
	turn.hpBefore = my_hp();
	return turn;
}

void smmDCLCount(int before) {
	int spent = max(0, my_turncount() - before);
	smmDSet(kSmmDCLTurnsKey, (smmDCLSpent() + spent).to_string());
}

// Mines one vein. False when it was not a vein (the entry is dropped either way).
// Leaves a point of interest (no turn); when a choice is still open, takes
// its own way out.
void smmDCLLeave() {
	visit_url("crimbo26.php?action=leave", false);
	if (!handling_choice()) return;
	foreach option, text in available_choice_options() {
		if (!create_matcher("(?i)\\b(leave|walk away|go back|back away|never ?mind|cancel)\\b", text).find()) continue;
		run_choice(option);
		return;
	}
}

boolean smmDCLMine(string pos, float rankedValue, float yieldGems) {
	int before = my_turncount();
	int meat = my_meat();
	SmmDCLTurn turn = smmDCLNewTurn("vein", pos, "", "");
	item weapon0 = equipped_item($slot[weapon]);
	string tool = smmDCLVeinPrep(); // plan v5 2.3: the vein tool wielded, any infernal chisel closeted
	if (equipped_item($slot[weapon]) != weapon0 || smmDCLVeinPrepUndressed) smmDCLOutfitDone = ""; // the next pile or fight dresses again
	if (smmDCLVeinPrepBlocked) { // #504 review: a vein would use up the chisel that could not be closeted
		smmDCLStop("an infernal chisel could not be taken off or closeted, and a vein would use it up; the labyrinth stops for today (closet or sell it by hand)", false);
		return false;
	}
	string veinElem = (smmDCLMapCache contains pos) ? smmDCLMapCache[pos].element : "";
	float price = rankedValue >= 0.0 && yieldGems > 0.0 ? rankedValue / yieldGems : (veinElem == "" ? -1.0 : smmDCLGemValue(veinElem));
	float expected = rankedValue >= 0.0 ? rankedValue : (price > 0.0 ? price * yieldGems : -1.0);
	if (!smmDCLBeginAction("crimbo.labyrinth", "vein", pos, price, "vein-" + yieldGems, expected, smmDCLFloorNow(), "")) return false;
	visit_url("crimbo26.php?action=poi&pos=" + pos, false);
	boolean mined = false;
	string page = "";
	if (handling_choice() && last_choice() == 1647) {
		foreach option, text in available_choice_options() {
			if (!text.contains_text("Mine the Vein")) continue;
			page = run_choice(option);
			mined = true;
			break;
		}
	}
	smmDCLLeave();
	smmDCLCount(before);
	turn.room = ""; // #392 5.3: no place for a point of interest
	turn.items = smmDCLAcquiredText(smmDCLAcquired(page));
	turn.meat = my_meat() - meat;
	turn.hpAfter = my_hp();
	turn.poiType = "vein";
	turn.tool = mined ? tool : ""; // plan v5 Definitions: the vein mean is kept with and without a tool
	turn.yieldHalf = yieldGems / 2.0;
	turn.outcome = mined ? "collected" : "unknown";
	if (smmDCLMapCache contains pos) {
		turn.distance = smmDCLMapCache[pos].distance;
		turn.element = smmDCLMapCache[pos].element;
		turn.expectedEV = max(0.0, expected);
	}
	if (!mined) turn.kind = "skip";
	smmDCLWrite(smmDEpoch() + "|" + my_turncount() + "|" + pos, turn);
	if (smmDCLMapCache contains pos) smmDCLMapCache[pos].spent = true;
	smmDLog("crimbo.labyrinth", "NOTE", (mined ? "mined the vein at " : "no vein to mine at ") + pos + (mined ? ": " + turn.items : "") + (mined && tool != "" ? " (with the " + tool + ")" : ""));
	smmDCLNoteVisitTurns(my_turncount() > before); // plan v5 1.13
	return mined;
}
boolean smmDCLMine(string pos) { return smmDCLMine(pos, -1.0, smmDCLVeinYieldGemsNow()); }

int smmDCLGiantMisses; // Giant Vein coordinates with nothing there, this run
float [string] smmDCLPileShort; // element -> nearest distance this run's outfit fell short at
// The resistance a pile's page asks for, 0 when it names none.
int smmDCLPileNeed(string page) {
	matcher m = create_matcher("(?i)\\(requires ([0-9]+) [a-z]+ resistance\\)", page);
	return m.find() ? m.group(1).to_int() : 0;
}

// Keep the raw requirement for choice safety, but never promote an unrelated
// response into a resistance cutoff or a recorded observation.
int smmDCLObservedNeed(string page, int choiceId, string elem, int need) {
	if (need <= 0 || (choiceId != 0 && choiceId != 1652) || smmDCLPileElement(page) != elem) return 0;
	return page.to_lower_case().contains_text("(requires " + need + " " + elem + " resistance)") ? need : 0;
}

// A disabled pile can show the normal label on a formless type=button
// (KoL spells its disabled attribute "disable"). Parse just one active
// choice form. Tokenize the attributes so an attribute value, a data-*
// name or an input in a neighboring form can't supply any missing field.
string [string] smmDCLPileAttrs(string raw) {
	string [string] attrs;
	string [string] invalid;
	matcher m = create_matcher("\\G\\s+([a-zA-Z_:][-a-zA-Z_:0-9.]*)\\s*=\\s*(?:\"([^\"]*)\"|'([^']*)'|([^\\s\"'=<>]+))", raw);
	int endAt = 0;
	while (m.find()) {
		string key = m.group(1).to_lower_case();
		if ((attrs contains key) || key == "disable" || key == "disabled" || key.starts_with("form") || key.starts_with("on")) return invalid;
		attrs[key] = m.group(2) + m.group(3) + m.group(4);
		endAt = m.end();
	}
	if (!create_matcher("^\\s*/?\\s*$", raw.substring(endAt)).find()) return invalid;
	return attrs;
}

boolean smmDCLPileLabel(string label) {
	return create_matcher("(?i)^pick them up(?: \\(1(?: adventure)?\\))?$", label).find();
}

int smmDCLPileOptionFrom(string page, int choiceId, string elem, string [int] options) {
	if (choiceId != 1652 || elem == "" || smmDCLPileNeed(page) > 0) return 0;
	// Exclude examples and script text, and refuse unsupported disabled containers.
	string html = replace_all(create_matcher("(?is)<!--.*?-->|<script\\b[^>]*>.*?</script>", page), "");
	matcher title = create_matcher("(?i)\\bA Pile of (Hot|Cold|Stench|Spooky|Sleaze) Gems\\b", html);
	if (!title.find() || title.group(1).to_lower_case() != elem || title.find() || create_matcher("(?is)<(?:fieldset|template)\\b", html).find()) return 0;
	matcher labels = create_matcher("(?is)<(?:input|button)\\b[^>]*\\bpick them up\\b", html);
	if (!labels.find() || labels.find()) return 0;
	matcher tags = create_matcher("(?is)<(/?form|input|button)\\b([^>]*)>", html);
	boolean inside = false;
	boolean valid = false;
	string [string] hidden;
	boolean [string] seenOptions;
	int pick = 0;
	boolean positive = false;
	while (tags.find()) {
		string tag = tags.group(1).to_lower_case();
		if (tag == "form") {
			if (inside) return 0;
			inside = true;
			clear(hidden);
			string [string] attrs = smmDCLPileAttrs(tags.group(2));
			valid = (attrs["action"] == "choice.php" || attrs["action"] == "/choice.php") && attrs["method"].to_lower_case() == "post";
			positive = false;
		} else if (tag == "/form") {
			if (!inside) return 0;
			if (hidden contains "option") {
				if (seenOptions contains hidden["option"]) return 0;
				seenOptions[hidden["option"]] = true;
			}
			if (positive) {
				if (!valid || pick > 0 || hidden["pwd"] == "" || hidden["whichchoice"] != "1652"
						|| !create_matcher("^[1-9][0-9]?$", hidden["option"]).find()) return 0;
				pick = hidden["option"].to_int();
			}
			inside = false;
		} else {
			string [string] input = smmDCLPileAttrs(tags.group(2));
			string kind = input["type"].to_lower_case();
			if (smmDCLPileLabel(input["value"])) {
				if (!inside || tag != "input" || kind != "submit" || positive) return 0;
				positive = true;
			} else if (inside) {
				string key = input["name"];
				if (tag != "input" || kind != "hidden" || (key != "pwd" && key != "option" && key != "whichchoice")
						|| (hidden contains key)) valid = false;
				else hidden[key] = input["value"];
			}
		}
	}
	if (inside || pick == 0 || !(options contains pick) || !smmDCLPileLabel(options[pick])) return 0;
	foreach option, label in options if (option != pick && smmDCLPileLabel(label)) return 0;
	return pick;
}

// Positive already-looted text matcher (unpopulated until PR 1a Day-1
// fingerprints define the exact already-looted page text).
boolean smmDCLConfirmedSpentPage(string page) {
	return false;
}

// Compact page fingerprint (<= 120 char snippet) for non-collected pile skips.
string smmDCLPileFingerprint(string page, boolean opened, int choiceId, string optsText, int need, float have, float distance, int estNeed) {
	string snippet = "";
	matcher reqM = create_matcher("(?i)([^<>\\r\\n]{0,60}requires[^<>\\r\\n]{0,60})", page);
	if (reqM.find()) snippet = reqM.group(1);
	else {
		matcher titleM = create_matcher("(?is)<b[^>]*>([^<]{1,120})</b>", page);
		if (titleM.find()) snippet = titleM.group(1);
	}
	snippet = replace_all(create_matcher("[\\t\\r\\n]+", snippet), " ");
	snippet = replace_all(create_matcher("^\\s+|\\s+$", snippet), "");
	string cleanOpts = replace_all(create_matcher("^\\s+|\\s+$", optsText), "");
	if (length(snippet) > 120) snippet = substring(snippet, 0, 120);
	return "choice=" + choiceId + " opened=" + opened + " opts=[" + cleanOpts + "] need=" + need
		+ (need == 0 && estNeed > 0 ? " estNeed=" + estNeed : "")
		+ " have=" + have.to_int() + " dist=" + distance.to_int() + " fam=" + my_familiar()
		+ (snippet != "" ? " text=\"" + snippet + "\"" : "");
}
string smmDCLPileFingerprint(string page, boolean opened, int choiceId, string optsText, int need, float have, float distance) {
	return smmDCLPileFingerprint(page, opened, choiceId, optsText, need, have, distance, 0);
}

string smmDCLClassifyPile(string page, boolean opened, int choiceId, string optsText,
		int need, float have, int acquiredCount, int curRound, boolean beatenUp, int hp, int hpFloor, boolean postChoiceOpen) {
	if (curRound != 0 || postChoiceOpen || beatenUp || (hpFloor > 0 && hp < hpFloor)) return "unsafe";
	if (acquiredCount > 0) return "collected";
	if (need > 0 && have < need) return "resistance_short";
	if (opened && choiceId == 1652 && need > 0 && !create_matcher("(?i)\\bpick them up\\b", optsText).find()) return "resistance_short";
	return smmDCLConfirmedSpentPage(page) ? "confirmed_spent" : "unknown";
}
string smmDCLClassifyPile(string page, boolean opened, int choiceId, string optsText,
		int need, float have, int acquiredCount, int curRound, boolean beatenUp, int hp, int hpFloor) {
	return smmDCLClassifyPile(page, opened, choiceId, optsText, need, have, acquiredCount, curRound, beatenUp, hp, hpFloor, false);
}

// Plan v5 2.1 (#471): a Giant Vein visit's bookkeeping, Giant Veins only (a gem
// pile never touches the seen file, the miss counts or the trust key). Returns
// the log note: first-seen age and spentshared; a miss is remembered in the
// seen file; one night of misses all in spentshared and the take out of it
// makes spentshared trusted.
string smmDCLGiantBookkeep(SmmDCLPile pile, boolean giantNew, boolean isShort, boolean tried, boolean took) {
	if (!pile.giant || !giantNew || isShort) return "";
	SmmDCLGiantSeen [string] gs = smmDCLGiantSeenNow();
	int age = (gs contains pile.pos) ? smmDCLDayAgeFrom(gs[pile.pos].day, smmGameDate()) : -1;
	boolean inShared = smmDCLSpentSharedNow() contains pile.pos;
	string note = "element " + pile.element + ", distance " + pile.distance.to_int() + ", first seen " + (age < 0 ? "unknown" : age + " day(s) ago") + ", in spentshared: " + (inShared ? "yes" : "no");
	if (!tried) {
		if (inShared) smmDCLGiantMissIn += 1; else smmDCLGiantMissOut += 1;
		string sig = (smmDCLMapCache contains pile.pos) ? smmDCSRowSigFrom(smmDCLMapCache[pile.pos].poiKey, smmDCLMapCache[pile.pos].poiTitle, smmDCLMapCache[pile.pos].element) : "";
		smmDCLGiantNoteMissFrom(gs, pile.pos, sig, smmGameDate()); // #504 review: permanent only after a second day's miss
		smmDCLSaveGiantSeen();
	} else if (took && smmDGet(kSmmDCLSharedTrustKey) == "" && smmDCLSharedTrustFrom(smmDCLGiantMissIn, smmDCLGiantMissOut, inShared)) {
		smmDSet(kSmmDCLSharedTrustKey, smmGameDate());
		smmDLog("crimbo.labyrinth", "NOTE", "Giant Vein: tonight's " + smmDCLGiantMissIn + " misses were all in spentshared and the take was not; its Giant Veins are left out from now on");
	}
	return note;
}

// Picks up one gem pile or mines the Giant Vein (#374, Workstream B.1/B.2).
// Returns outcome: collected | resistance_short | confirmed_spent | unsafe | unknown.
string smmDCLPickPileOutcome(SmmDCLPile pile, int hpFloor) {
	int before = my_turncount();
	int meat = my_meat();
	SmmDCLTurn turn = smmDCLNewTurn("pile", pile.pos, "", pile.element);
	float price = pile.gems > 0.0 ? pile.value / pile.gems : -1.0;
	string source = pile.giant ? "giant" : "pile";
	if (!smmDCLBeginAction("crimbo.labyrinth", source, pile.pos, price,
		pile.giant ? "giant" : (smmDCPNeed(pile.pos) > 0 ? "listed" : "estimated"),
		pile.value, smmDCLFloorNow(), "")) return "unsafe";
	string first = visit_url("crimbo26.php?action=poi&pos=" + pile.pos, false);
	boolean picked = false;
	boolean opened = handling_choice();
	int choiceId = opened ? last_choice() : 0;
	string page = "";
	buffer optsBuf;
	if (opened) {
		foreach option, text in available_choice_options() optsBuf.append(" " + option + "=" + text);
	}
	string optsText = optsBuf.to_string();
	// Unconditional parse of resistance need regardless of opened state.
	int need = smmDCLPileNeed(first);
	int listNeed = pile.giant ? 0 : smmDCPNeed(pile.pos);
	int estNeed = pile.giant ? 0 : smmDCLPileRequiredRes(pile.distance, need > 0 ? need : listNeed);
	float have = numeric_modifier(pile.element + " Resistance");
	turn.elemRes = have.to_int();
	boolean giantNew = pile.giant && smmDCLGiantNewOn();
	boolean bonanzaUsed = giantNew && smmDCLBonanzaUsedPage(first); // today's take is used: nothing to click
	if (opened && !(need > 0 && have < need) && !bonanzaUsed) {
		if (pile.giant) {
			smmDLog("crimbo.labyrinth", "NOTE", "Giant Vein options:" + optsText);
			foreach option, text in available_choice_options() {
				if (!create_matcher("(?i)\\b(take a bunch|mine)\\b", text).find()) continue;
				page = run_choice(option);
				picked = true;
				break;
			}
		} else {
			int pick = smmDCLPileOptionFrom(first, choiceId, pile.element, available_choice_options());
			if (pick > 0) {
				page = run_choice(pick);
				picked = true;
			}
		}
	}
	smmDCLLeave();
	smmDCLCount(before);
	smmDSet(kSmmDCLPileSpentKey, (smmDCLPileSpent() + max(0, my_turncount() - before)).to_string());
	int [string] got = smmDCLAcquired(page);
	int acquiredCount = 0;
	foreach name, qty in got acquiredCount += qty;
	boolean looted = picked && acquiredCount > 0;
	string outcome = smmDCLClassifyPile(first + "\n" + page, opened, choiceId, optsText, need, have,
		looted ? acquiredCount : 0, current_round(), have_effect($effect[Beaten Up]) > 0, my_hp(), hpFloor, handling_choice());
	if (!pile.giant && need > 0) {
		need = smmDCLObservedNeed(first, choiceId, pile.element, need);
		if (need == 0 && outcome == "resistance_short") outcome = "unknown";
	}
	boolean isShort = outcome == "resistance_short";
	if (isShort) {
		if (!pile.giant && need > 0) smmDCPList[pile.pos] = need;
		string shortKey = (pile.giant ? "giant:" : "") + pile.element;
		smmDLog("crimbo.labyrinth", "NOTE", "the " + (pile.giant ? "Giant Vein" : pile.element + " pile") + " at " + pile.pos + " needs " + need + " " + pile.element + " resistance, the outfit has " + have.to_int());
		// distance says nothing about a listed pile's need, so only unlisted ones set the cutoff
		if (listNeed <= 0 && (!(smmDCLPileShort contains shortKey) || pile.distance < smmDCLPileShort[shortKey])) smmDCLPileShort[shortKey] = pile.distance;
	}
	// once a day (plan v5 2.1, #471): tried once it collected, spent a turn, or the
	// page says today's bonanza is used; 150 empty coordinates in a run also end
	// the day's tries. crimboGiantNewest = false: any opened choice counts as
	// tried, and three empty coordinates end the tries.
	if (giantNew && !bonanzaUsed) bonanzaUsed = smmDCLBonanzaUsedPage(page);
	boolean tried = smmDCLGiantTriedFrom(giantNew, looted || outcome == "collected", opened && !isShort, my_turncount() > before, bonanzaUsed);
	if (pile.giant && !isShort && !tried) smmDCLGiantMisses += 1;
	// plan v5 2.1 (#471): first-seen age, remembered misses and spentshared trust
	int seenAge = -1; // only while the seen file is kept (crimboGiantNewest), so never from a stale file
	if (pile.giant && giantNew) {
		SmmDCLGiantSeen [string] gsAge = smmDCLGiantSeenNow();
		if (gsAge contains pile.pos) seenAge = smmDCLDayAgeFrom(gsAge[pile.pos].day, smmGameDate());
	}
	string giantNote = smmDCLGiantBookkeep(pile, giantNew, isShort, tried, looted || outcome == "collected");
	if (pile.giant && !isShort && smmDCLGiantDoneFrom(giantNew, tried, smmDCLGiantMisses)) {
		smmDSet(kSmmDCLGiantKey, "true");
		if (!tried) smmDLog("crimbo.labyrinth", "NOTE", "Giant Vein: " + smmDCLGiantMisses + " empty coordinates and no take; no more tries today");
		else if (!looted && outcome != "collected") smmDLog("crimbo.labyrinth", "NOTE", "Giant Vein: no take at " + pile.pos + " (" + (bonanzaUsed ? "today's bonanza is already used" : (giantNew ? "the visit spent a turn" : "the visit spent a turn or opened a choice")) + "); no more tries today");
	}
	turn.room = ""; // #392 5.3: no place for a point of interest
	turn.items = smmDCLAcquiredText(got);
	turn.meat = my_meat() - meat;
	turn.hpAfter = my_hp();
	turn.distance = pile.distance;
	turn.poiType = pile.giant ? "giant" : "pile";
	turn.seenAge = seenAge >= 0 ? seenAge.to_string() : ""; // plan v5 2.1: for the looter-rank comparison
	turn.expectedEV = pile.value;
	turn.need = need;
	turn.yieldHalf = (pile.gems > 0 ? pile.gems : smmDCLPileGems(pile.pos, pile.distance)) / 2.0;
	turn.outcome = looted ? "collected" : outcome;
	if (!looted && outcome != "collected") turn.kind = "skip";
	smmDCLWriteFree(smmDEpoch() + "|" + my_turncount() + "|" + pile.pos, turn);
	smmDCLRunVisited[pile.pos] = true;
	smmDCLRunPileVisits += 1;
	if (!looted && outcome == "unknown") smmDCLRunUnknown[pile.pos] = true;
	if (!looted) smmDCLCapturePage(pile.pos, outcome, first + "\n<!-- after choice -->\n" + page);
	if (looted || outcome == "collected" || outcome == "confirmed_spent") {
		if (smmDCLMapCache contains pile.pos) smmDCLMapCache[pile.pos].spent = true;
		smmDCLInvalidatePos(pile.pos);
		if (!pile.giant) smmDCLForgetUnknownSeen(pile.pos);
	} else if (outcome == "resistance_short") {
		smmDCLClearUnknown(pile.pos);
		int capNow = smmDCLResCapabilityScore(pile.element);
		if (!pile.giant) smmDCLNoteShortSeen(pile.pos, pile.element, pile.gems > 0 ? pile.gems : smmDCLPileGems(pile.pos, pile.distance), need, have.to_int(), capNow);
		smmDCLDeferPos(pile.pos, smmDCLFormatResDefer(pile.element, need, have.to_int(), capNow));
	} else {
		smmDCLMarkUnknown(pile.pos, smmDCLMapRevNow(), 0);
		if (!pile.giant && outcome == "unknown") {
			string sig = (smmDCLMapCache contains pile.pos) ? smmDCSRowSigFrom(smmDCLMapCache[pile.pos].poiKey, smmDCLMapCache[pile.pos].poiTitle, smmDCLMapCache[pile.pos].element) : "";
			smmDCLNoteUnknownSeen(pile.pos, pile.element, pile.gems > 0 ? pile.gems : smmDCLPileGems(pile.pos, pile.distance), have.to_int(), sig);
		}
	}
	if (looted || outcome == "collected") {
		smmDLog("crimbo.labyrinth", "NOTE", "took the " + (pile.giant ? "Giant Vein" : pile.element + " gem pile")
			+ " at " + pile.pos + " (distance " + pile.distance.to_int() + "): " + turn.items
			+ (giantNote != "" ? " (" + acquiredCount + " gems; " + giantNote + ")" : ""));
	} else {
		smmDLog("crimbo.labyrinth", "NOTE", "pile outcome=" + outcome + " at " + (pile.giant ? "Giant Vein" : pile.element + " gem pile")
			+ " " + pile.pos + " (" + smmDCLPileFingerprint(first, opened, choiceId, optsText, need, have, pile.distance, estNeed) + ")"
			+ (giantNote != "" ? " (" + giantNote + ")" : ""));
	}
	if (!pile.giant) smmDCLNoteVisitTurns(my_turncount() > before); // plan v5 1.13
	return outcome;
}

boolean smmDCLPickPile(SmmDCLPile pile) {
	return smmDCLPickPileOutcome(pile, smmDSettingInt("crimboHpFloor")) == "collected";
}

// One fight. False when the labyrinth stopped.
boolean smmDCLFight(SmmDCLRoom room, string macro) {
	string task = "crimbo.labyrinth";
	boolean elemRoom = room.element != "physical";
	int floor = smmDSettingInt("crimboHpFloor");
	// dress and run the mood first: the outfit changes maximum HP, which the checks below are about
	// #715: if this 2-letter room plans to use Reflex Hammer, reserve an acc slot for Lil' Doctor bag.
	if (smmDNBIsNoBarfNow()) smmDNBMaybeClaimVoteFreeFight(task);
	boolean prevReflex = smmDCLNeedReflexBag;
	smmDCLNeedReflexBag = false;
	if (smmDSettingBool("crimboBanishRooms") && smmDCLGemMonsters(room.name) == 2 && !smmDCLNonGemBanishedNow(room)) {
		int bH = smmDCLBanishHorizonNow(room);
		if (bH > 0) {
			float bGain = (1.0 / 3.0) * smmDCLGemDropRate(smmDCLRoomDistanceNow(room.pos)) * max(0.0, smmDCLRoomGemValueNow(room.element)) * bH;
			if (smmDCLNextBanisherNow(bGain) == "Reflex Hammer") smmDCLNeedReflexBag = true;
		}
	}
	boolean dressedOk = smmDCLDress(room.element);
	smmDCLNeedReflexBag = prevReflex;
	if (!dressedOk && elemRoom) { // no elemental resistance outfit: fall back to physical rooms
		smmDLog(task, "NOTE", "the " + room.element + "-room maximize failed: skipping elemental rooms this run");
		smmDCLNoHot = true;
		smmDSet("_smm.crimbo.noElementalEpoch", smmDEpoch());
		return true;
	}
	if (!smmSpendMood()) { // no buying, no rests
		smmDCLStop("the mood used a free rest", true);
		return false;
	}
	if (elemRoom && (my_maxhp() < smmDSettingInt("crimboHotMaxHp") || my_maxhp() < smmDSettingInt("crimboHotStartHp"))) {
		smmDLog("crimbo.labyrinth", "NOTE", "maximum HP " + my_maxhp() + " in the " + room.element + "-room outfit is under elemental HP floor: skipping elemental rooms this run");
		smmDCLNoHot = true;
		smmDSet("_smm.crimbo.noElementalEpoch", smmDEpoch());
		return true; // no turn spent; smmDCLPick skips elemental rooms from now on
	}
	// MP first: healing (Cannelloni Cocoon) and the macro both need it.
	// Compute rNeedsFull BEFORE initial HP recovery so the single timesRested
	// check below covers A/N rooms and all elemental rooms (#370).
	string [int] rWords = smmDCLWords(room.name);
	string rLetters = count(rWords) == 3 ? (rWords[0].char_at(0) + rWords[1].char_at(0) + rWords[2].char_at(0)) : "";
	boolean rNeedsFull = smmDCLNeedsFullHp(room.element, rLetters);
	int mpWanted = smmDCLMpWanted();
	int target = smmDCLStartHpTarget(room.element, my_maxhp(), smmDSettingInt("crimboHotMaxHp"), smmDSettingInt("crimboHotStartHp"), floor, rNeedsFull);
	// Cocoons for the missing HP (about 1,000 HP and 20 MP each) plus the macro's spells
	skill cocoon = $skill[Cannelloni Cocoon];
	int healMp = my_hp() >= target || !have_skill(cocoon) ? 0 : ((target - my_hp()) / 1000 + 1) * mp_cost(cocoon);
	if (my_mp() < mpWanted + healMp) smmRestoreOwnedMP(min(my_maxmp(), mpWanted + healMp)); // owned restorers only, never a rest
	if (my_hp() < target && !smmSpendRestoreOwnedHP(target) && get_property("timesRested") == smmDGet("_smm.daily.crimboRested")) {
		smmDCLStop("HP recovery failed (" + my_hp() + "/" + target + " HP)", true);
		return false;
	}
	if (get_property("timesRested") != smmDGet("_smm.daily.crimboRested")) {
		smmDCLStop("HP recovery used a free rest", true);
		return false;
	}
	if (!smmDCLHpSafe(room.element, my_maxhp(), my_hp(), smmDSettingInt("crimboHotMaxHp"), smmDSettingInt("crimboHotStartHp"), floor, rNeedsFull)) {
		smmDCLStop("HP/maxHP below safe floor (" + my_hp() + "/" + my_maxhp() + ") before a " + room.element + " fight", true);
		return false;
	}
	if (my_mp() < mpWanted) {
		smmRestoreOwnedMP(min(my_maxmp(), mpWanted)); // again after healing
		if (my_mp() < mpWanted) {
			if (smmDSetting("crimboMacro") == "") { // the default macro cannot kill without its spells
				smmDCLStop("owned MP restorers reached " + my_mp() + " of " + mpWanted + " MP for the macro's spells", false);
				return false;
			}
			smmDLog(task, "NOTE", "MP " + my_mp() + " of " + mpWanted + " wanted for the default macro's spells (a custom macro is in use)");
		}
	}
	string held = smmGateFightProblem(macro, smmDSetting("crimboMacro") == "" ? smmDCLMacroMp() : 0);
	if (held != "") {
		smmDCLStop(held, false);
		return false;
	}
	int before = my_turncount();
	int meat = my_meat();
	float preRoomGemVal = smmDCLRoomGemValueNow(room.element);
	SmmDCLTurn turn = smmDCLNewTurn("fight", room.pos, room.name, room.element);
	string trailBefore = get_property("lastAdventureTrail");
	turn.distance = smmDCLRoomDistanceNow(room.pos);
	float expectedTotal = smmDCLValueOf(room, preRoomGemVal);
	float pickaxeTerm = smmDCLPickaxePityTerm(smmDCLPickaxesDroppedNow(), smmDCValue(smmDCItem("Crimbonium pickaxe")));
	if (!smmDCLBeginAction(task, "fight", room.pos, preRoomGemVal, "room", expectedTotal, smmDCLFloorNow(), "")) return false;
	string page = visit_url("crimbo26.php?action=adventure&pos=" + room.pos, false);
	if (current_round() == 0 && !smmDCLWon(page) && !page.contains_text("fight.php")) {
		if (handling_choice()) smmDCLLeave();
		smmDCLCount(before);
		smmDCLFinishFree(turn, page, meat, preRoomGemVal, false);
		smmDCLStop("the room at " + room.pos + " did not start a fight", true);
		return false;
	}
	turn.monster = last_monster().to_string();
	// #715: handle auto-attack victories before selecting a banisher; only run
	// a banisher when combat is still open and its skill/gear is ready, with
	// base macro fallback so combat is never left open.
	boolean autoWon = current_round() == 0 && smmDCLWon(page);
	monster banishTarget = last_monster();
	string activeBanisher = "";
	string fightMacro = macro;
	if (!autoWon && smmDSettingBool("crimboBanishRooms") && smmDCLGemMonsters(room.name) == 2 && banishTarget != $monster[none] && smmDCLIsCrimboMonster(banishTarget)) {
		string firstCh = banishTarget.name.char_at(0).to_lower_case();
		if (firstCh != "t" && firstCh != "q" && firstCh != "u") {
			int horizon = smmDCLBanishHorizonNow(room);
			float dist = smmDCLRoomDistanceNow(room.pos);
			string candBan = horizon > 0 ? smmDCLNextBanisherNow((1.0 / 3.0) * smmDCLGemDropRate(dist) * max(0.0, preRoomGemVal) * horizon, true) : "";
			if (candBan != "") {
				string banMacro = smmDCLBanishMacro(candBan);
				if (smmGateFightProblem(banMacro, 0) == "") {
					activeBanisher = candBan;
					fightMacro = banMacro + macro;
				}
			}
		}
	}
	if (!autoWon && activeBanisher == "" && smmDSetting("crimboMacro") == "" && have_equipped($item[Everfull Dart Holster]) && have_effect($effect[Everything Looks Red]) == 0) {
		skill bullseye = smmDCSkill("Darts: Aim for the Bullseye");
		if (bullseye != $skill[none]) fightMacro = "if hasskill " + bullseye.to_int() + ";skill " + bullseye.to_int() + ";endif;" + fightMacro;
	}
	// an auto-attack can win the fight on the first page; then there is no combat to run
	if (!autoWon) page += smmGateRunCombat(fightMacro); // keeps round-0 drops
	smmDCLCount(before);
	turn.freeKillSource = activeBanisher;
	if (activeBanisher != "" && !smmDCLWon(page) && current_round() == 0 && !handling_choice() && is_banished(banishTarget)) {
		smmDSet(kSmmDCLBanishCountKey, (smmDGet(kSmmDCLBanishCountKey).to_int() + 1).to_string());
		turn.kind = "banish";
		turn.outcome = "banished";
		turn.hpAfter = my_hp();
		turn.meat = my_meat() - meat;
		turn.items = smmDCLAcquiredText(smmDCLAcquired(page));
		smmDCLWrite(smmDEpoch() + "|" + my_turncount() + "|" + room.pos, turn);
		smmDLog(task, "NOTE", "banished " + turn.monster + " at " + room.pos + " (" + room.name + ") with " + activeBanisher);
		if (my_hp() < floor) {
			smmDCLStop("HP " + my_hp() + " under the floor of " + floor + " after banishing in " + room.name, true);
			return false;
		}
		return true;
	}
	int [string] acquired = smmDCLAcquired(page);
	turn.items = smmDCLAcquiredText(acquired);
	turn.meat = my_meat() - meat;
	turn.hpAfter = my_hp();
	// Record non-jackpot expected & realized value on the same gross (pre-heal)
	// cost basis for the 20-fight drift breaker (#370).
	float healCost = room.element != "physical" ? smmDSettingInt("crimboHealCost").to_float() : 0.0;
	turn.outcome = smmDCLWon(page) && current_round() == 0 && !handling_choice() ? "collected" : "failed";
	if (turn.outcome == "failed") turn.kind = "failed";
	turn.expectedEV = max(0.0, expectedTotal - pickaxeTerm + healCost);
	float realized = max(0, turn.meat).to_float();
	foreach itemName, qty in acquired {
		if (itemName == "Crimbonium pickaxe") continue;
		string gemElem = smmDCLGemNameToElement(itemName);
		realized += qty * (gemElem != "" ? (gemElem == room.element ? preRoomGemVal : smmDCLRoomGemValueNow(gemElem)) : smmDCLItemValue(smmDCItem(itemName)));
	}
	turn.realizedValue = realized;
	string trail = get_property("lastAdventureTrail");
	// only a trail this fight changed says where it was (a wanderer leaves it alone)
	boolean moved = trail != trailBefore && smmDCLPlace(trail) != "";
	if (moved) turn.room = trail; // the room actually fought in
	smmDCLWrite(smmDEpoch() + "|" + my_turncount() + "|" + room.pos, turn);
	// a changed room is dropped even when the fight went wrong, so the next
	// day does not walk into it again
	if (moved && trail.to_lower_case() != room.name.to_lower_case()) {
		// the shared map changed: invalidate persistently for today; only rewrite
		// manual smm.daily.crimboRooms when not running against the live map (#370).
		smmDCLInvalidatePos(room.pos);
		if (!smmDCLHasLiveMap()) {
			SmmDCLRoom [int] kept;
			foreach i, r in smmDCLParseRooms(smmDSetting("crimboRooms"))
				if (r.pos != room.pos) kept[count(kept)] = r;
			smmDSet("smm.daily.crimboRooms", smmDCLFormatRooms(kept));
		}
		smmDLog(task, "NOTE", room.pos + " is now " + trail + ", not " + room.name + ": invalidated for today");
	}
	if (current_round() != 0 || handling_choice()) {
		smmDCLStop("a fight or choice was left open at " + room.pos + " (round " + current_round() + ")", true);
		return false;
	}
	if (!smmDCLWon(page)) {
		smmDCLStop("lost or did not finish the fight at " + room.pos + " (" + room.name + ")", true);
		return false;
	}
	if (my_hp() < floor) {
		smmDCLStop("HP " + my_hp() + " under the floor of " + floor + " after a fight in " + room.name, true);
		return false;
	}
	string place = smmDCLPlaceKey(smmDCLPlace(turn.room));
	smmDSet("_smm.daily.crimboFights." + place, (smmDGet("_smm.daily.crimboFights." + place).to_int() + 1).to_string());
	return true;
}

// The best room to fight in now, -1 when none: value at least the stop line,
// under its daily cap, hot only when max HP allows.
int smmDCLPick(SmmDCLRoom [int] rooms, float [int] values) {
	int best = -1;
	float bestValue = 0;
	foreach i, room in rooms {
		if (!smmDCLElementOk(room.element) || smmDCLPlace(room.name) == "") continue;
		if (room.element != "physical" && smmDCLNoHot) continue; // smmDCLFight checks max HP after dressing
		if (smmDGet("_smm.daily.crimboFights." + smmDCLPlaceKey(smmDCLPlace(room.name))).to_int() >= smmDCLRoomCapOf(room)) continue;
		if (best < 0 || values[i] > bestValue) { best = i; bestValue = values[i]; }
	}
	return best;
}

// Extract numeric turn count from "epoch|turnsPlayed|pos" log keys.
int smmDCLLogTurn(string key) {
	string [int] parts = split_string(key, "\\|");
	return count(parts) >= 2 && parts[1].is_integer() ? parts[1].to_int() : 0;
}

// Check realized-yield drift over the most recent 40 paid fights in the
// current epoch, as two disjoint 20-fight windows (#432), sorted by numeric
// turn count (daily reset on new epoch, #370).
boolean smmDCLDriftNow(string epoch) {
	smmDCLReadLog();
	string [int] keys;
	string prefix = epoch + "|";
	if (!smmDCLLoadActions(false)) return true;
	foreach k, t in smmDCLLog if (k.starts_with(prefix) && t.kind == "fight" && t.expectedEV > 0 && (!(smmDCLObservedTurns contains k) || smmDCLObservedTurns[k] > 0)) keys[count(keys)] = k;
	if (count(keys) < 40) return false;
	sort keys by smmDCLLogTurn(value);
	float [int] sumExp = {0: 0.0, 1: 0.0};
	float [int] sumReal = {0: 0.0, 1: 0.0};
	for i from count(keys) - 40 to count(keys) - 1 {
		SmmDCLTurn t = smmDCLLog[keys[i]];
		int w = i < count(keys) - 20 ? 0 : 1;
		sumExp[w] += t.expectedEV;
		sumReal[w] += t.realizedValue;
	}
	return smmDCLDriftTwoWindowsTripped(sumReal[0], sumExp[0], sumReal[1], sumExp[1]);
}

int smmDCLActiveStepBudget(boolean bounded, int stopAt) {
	if (smmDGet(kSmmDCLStopKey) != "") return 0;
	if (!bounded) return smmDCLBudgetNow();
	return smmDCLSpendDownBudget(my_adventures(), stopAt, smmDCLCapNow(), smmDCLSpent());
}

int smmDCLActiveOtherBudget(boolean bounded, int stopAt) {
	if (!bounded) return smmDCLOtherBudgetNow();
	return smmDCLOtherBudget(smmDCLActiveStepBudget(true, stopAt), smmDCTurns(), smmDCLSpent(), smmDCLPileSpent());
}

// Plan v5 2.7 (#516): X for the diet's spice melange rule, read from the tail.
// The vein pass records the best ranked vein's value a turn with the time it
// was read; the diet runs before the day's price search, so smmdaily passes
// the last value up to a day old (36 hours, for a late run) as tailx=N, and
// tailx=0 when there is none.
string kSmmDCLTailXKey = "smm.crimbo.tailX";
int kSmmDCLTailXMaxAge = 36 * 3600;
string smmDCLTailXFormat(int nowSec, float x) { return nowSec + "|" + round(max(0.0, x)); }
int smmDCLTailXFrom(string raw, int nowSec) {
	string [int] p = split_string(raw, "\\|");
	if (count(p) != 2 || !is_integer(p[0]) || !is_integer(p[1]) || length(p[1]) >= 9) return 0;
	int age = nowSec - p[0].to_int();
	return (age < 0 || age > kSmmDCLTailXMaxAge) ? 0 : max(0, p[1].to_int());
}
// X is today's best priced vein value, before the floor and slot cuts, so a day
// whose veins all fall under the floor overwrites a stale higher X (0 when none pays)
// (only this pass's veins count, as with smmDCLVeinFloorHeldFrom; -1 when none is priced)
float smmDCLBestTailXFrom(string [int] veins, float [string] ranked) {
	float b = -1.0; boolean any = false;
	foreach i, pos in veins if (ranked contains pos) { any = true; if (ranked[pos] > b) b = ranked[pos]; }
	return any ? max(0.0, b) : -1.0;
}
string smmDCLVeinReviewFrom(string day, float best) {
	if (day != "20261228" || best <= 0.0) return "";
	return "Dec 28 room review only: best vein " + round(best)
		+ (best < 6000.0 ? " below 6000, review room candidates" : " meets 6000, require Q7 bone evidence and room advantage over 1000")
		+ ". No change to crimboTurnSplit.";
}

void smmDCLNoteTailXNow(string [int] veins, float [string] ranked) {
	float x = smmDCLBestTailXFrom(veins, ranked);
	if (x >= 0.0) smmDSet(kSmmDCLTailXKey, smmDCLTailXFormat(now_to_int() / 1000, x));
	string review = smmDCLVeinReviewFrom(smmGameDate(), x);
	if (review != "") smmDLog("crimbo.labyrinth", "NOTE", review);
}
string smmDCDietTailXArgNow() { return " tailx=" + smmDCLTailXFrom(smmDGet(kSmmDCLTailXKey), now_to_int() / 1000); }

string smmDCDietStoreArgsNow(){
coinmaster st="A Demonic Store".to_coinmaster();boolean ok=get_property("smm.daily.buyFence")==""&&st!=$coinmaster[none]&&is_accessible(st);buffer o;buffer sO;
foreach nm,gN in smmDCTenGemRows(){
if (nm=="chicken vapor") continue;item it=smmDCItem(nm);if (it==$item[none]) continue;
if (length(sO)>0) sO.append(",");sO.append(it.to_int().to_string());
if (!ok) continue;item g=smmDCItem(gN);if (g==$item[none]||!sells_item(st,it)) continue;
int [item] c=sell_cost(st,it);if (count(c)!=1||!(c contains g)) continue;int sp=smmDCGemsForMarket(g);
string en=smmDCSDietStoreEntryFrom(it.to_int(),c[g],smmDCLGemAskNow(smmDCLGemNameToElement(gN),false,false),mall_price(it),sp,max(0,item_amount(g) - sp));
if (en=="") continue;if (length(o)>0) o.append(",");o.append(en);
}
return (length(o)>0?" storeprice="+o.to_string():"")+(length(sO)>0?" storeonly="+sO.to_string():"");
}
string kSmmDCLTiesUsedKey="_smm.daily.crimboSplitTies";string kSmmDCLPotionTriedKey="_smm.daily.crimboPotionTried";string kSmmDCLPotionTestKey="_smm.daily.crimboPotionTest";string kSmmDCLResistSpentKey="_smm.daily.crimboResistSpent";
int smmDCLTieLimitNow(){SmmDCSplitState st=smmDCLSplitStateNow();return (!smmDCLSplitOn()||!st.ok||smmDCSFloorOverrideFrom(true,true,st.outside,smmDGet("smm.daily.crimboStopValue"),smmDCEffectiveTurnValue()))?-1:st.ties;}
int smmDCLTiesUsedNow(){string id=smmDCLSplitIdNow();return id==""?0:smmDCSTiesUsedFrom(smmDGet(kSmmDCLTiesUsedKey),id);}
void smmDCLNoteTieTurn(){string id=smmDCLSplitIdNow();if (id!="") smmDSet(kSmmDCLTiesUsedKey,id+"|"+(smmDCLTiesUsedNow()+1));}
string smmDCLPotionTestsDone(){string r=smmDGet(kSmmDCLPotionTestKey);string p=smmDEpoch()+"|";return r.starts_with(p)?r.substring(length(p)):"";}
string smmDCLPotionTestStatusFor(string el){foreach i,e in split_string(smmDCLPotionTestsDone(),",") if (e.starts_with(el+":")) return e.substring(length(el)+1);return "";}
void smmDCLMarkPotionTest(string el,string vd){
buffer o;foreach i,e in split_string(smmDCLPotionTestsDone(),",") if (e!=""&&!e.starts_with(el+":")){if (length(o)>0) o.append(",");o.append(e);}
if (length(o)>0) o.append(",");o.append(el+":"+vd);smmDSet(kSmmDCLPotionTestKey,smmDEpoch()+"|"+o.to_string());
}
boolean smmDCLRowMatchesPile(SmmDCLMapRow [string] rows,string pos,string elem){return elem!=""&&(rows contains pos)&&!rows[pos].spent&&rows[pos].poiKey=="trial"&&smmDCLPileElement(rows[pos].poiTitle)==elem;}
string [int] smmDCLPotionDuePositions(string el){
string [int] out;if (!smmDCLHasLiveMap()) return out;
SmmDCSUnknownSeen [string] sn=smmDCLUnknownSeenNow();SmmDCLUnknownEntry [string] td=smmDCLUnknownMap();
SmmDCLMapRow [string] rs=smmDCLMapRows();boolean [string] inv=smmDCLInvalidSet();string [string] df=smmDCLDeferredMap();int hc=-1;int [string] ys;
foreach pos,e in sn {
if (e.element!=el||e.status!=""||(inv contains pos)||!smmDCLRowMatchesPile(rs,pos,el)) continue;
if ((df contains pos)&&df[pos].starts_with("hp;")){if (hc<0) hc=smmDCLHpCapabilityScore();if (smmDCLDeferredStillActive(df[pos],0,0,hc)) continue;}
if (!smmDCSPotionTestDueFrom(e.days,(td contains pos)?1+max(0,td[pos].retryCount):0)) continue;
out[count(out)]=pos;ys[pos]=e.yield;
}
sort out by -ys[value];return out;
}
item smmDCLTPItem=$item[none];
item smmDCLResistPotionItemNow(string el){return (smmDTestMode&&smmDCLTPItem!=$item[none])?smmDCLTPItem:smmDCItem(smmDCSResistPotion(el));}
float smmDCLSplitExtrasNow(){
string ep=smmDEpoch();string [int] b=split_string(smmDGet(kSmmDCLSplitWorkerBaseKey),"\\|");boolean kn=count(b)==2&&b[0]==ep&&is_integer(b[1]);
return smmDCSExtrasFrom(smmDSettingInt("crimboGarboExtras"),smmDTaskPending("garbo.final"),kn,kn?b[1].to_int():0,max(0,smmDGet("_smm.daily.garboWorkerTurns").to_int()));
}
// G(n)'s bone term (plan v5 Definitions, 2.4, #526): b = crimboBoneValue, r from the last garbo.final of 30 turns
// or more (smmDCLNoteGarboBonesNow), the day's room = 100 - _knuckleboneDrops - bones planned for room fights
// (none: plan 2.5's rooms are not built).
string kSmmDCLGarboBonesKey="smm.crimbo.garboBones";
SmmDCSGarboBones smmDCLGarboBonesNow(){return smmDCSParseGarboBonesFrom(smmDGet(kSmmDCLGarboBonesKey));}
SmmDCSGarboModel smmDCLGarboModelNow(){return smmDCSGarboModelFrom(max(0,smmDSettingInt("crimboBoneValue")).to_float(),smmDCSBoneRateFrom(smmDCLGarboBonesNow()),max(0,smmDGet("_knuckleboneDrops").to_int()),0);}
void smmDCLNoteGarboBonesNow(string task,string command,int turns,int bonesBefore){
if (!smmDCSBoneRateDueFrom(task,command,turns)) return;
if (bonesBefore>=kSmmDCSBoneDailyCap){smmDLog(task,"NOTE","garbo bones: the day's 100 were reached before this call, so its "+turns+" turns say nothing of r; the stored r stays");return;}
int after=max(0,smmDGet("_knuckleboneDrops").to_int());int bones=max(0,after - max(0,bonesBefore));
string fam=my_familiar()==$familiar[none]?"none":my_familiar().to_string();
smmDSet(kSmmDCLGarboBonesKey,smmDCSFormatGarboBones(split_string(smmDEpoch(),":")[0],turns,bones,fam));
smmDLog(task,"NOTE","garbo bones: "+bones+" in "+turns+" turns (r="+to_string(bones.to_float()/turns,"%.2f")+"), familiar "+fam
+(after>=kSmmDCSBoneDailyCap?"; the day's 100 were reached, so r is a lower bound":"")+" (plan v5 2.4: the split's r from here on)");
}
record SmmDCLOutside{boolean paid;float voa;float ticket;float extras;};
boolean smmDCLHasTOut;SmmDCLOutside smmDCLTOut;
SmmDCLOutside smmDCLOutsideNow(){
if (smmDTestMode&&smmDCLHasTOut) return smmDCLTOut;
boolean pd=!smmDCSHasNoBarfFrom(smmDSetting("garboArgs"));boolean ac=get_property("stenchAirportAlways")=="true"||get_property("_stenchAirportToday")=="true";
if (pd) smmDCSGarboNow=smmDCLGarboModelNow();else smmDCSGarboNow=new SmmDCSGarboModel(); // nobarf: no Barf turns, no bones
return new SmmDCLOutside(pd,smmDCSOutsideVoaFrom(smmDCEffectiveTurnValue().to_float(),pd),smmDCSTicketFrom(ac,false,ac?0:mall_price($item[one-day ticket to Dinseylandfill])),pd?smmDCLSplitExtrasNow():0.0);
}
boolean smmDCLOutsideGarboProfitableNow(int rem){if (rem<=0) return false;SmmDCLOutside o=smmDCLOutsideNow();return !smmDCSMapDownSkipGarboFrom(true,rem,o.voa,o.extras,o.ticket);}
float smmDCLSplitObjNow(SmmDCLPile [int] ps,int mT,int oC,SmmDCLOutside o,float oRf,float eM,boolean aSw);
int smmDCLPotCost;int [string] smmDCLPotApp;
int smmDCLPotEffTurnsNow(string el){item p=smmDCLResistPotionItemNow(el);effect ef=p==$item[none]?$effect[none]:effect_modifier(p,"Effect");return (smmDTestMode&&(smmDCLTEff contains el))?smmDCLTEff[el]:(ef==$effect[none]?0:have_effect(ef));}
boolean smmDCLHasActivePotNow(){foreach el in $strings[hot,cold,stench,spooky,sleaze]{string st=smmDCLPotionTestStatusFor(el);if ((st==""||st.starts_with("started"))&&smmDCLPotEffTurnsNow(el)>0) return true;} return false;}
void smmDCLAddPotionPiles(SmmDCLPile [int] dst,boolean [string] sn,string [int] els,SmmDCLPile [string,int] byE,int [string] effM,int capT){
SmmDCLPile [int] ap;float [int] av;int [int] ad;
foreach _,e in els if ((effM contains e)&&effM[e]>0&&(byE contains e)) foreach _,p in byE[e]{int ix=count(ap);ap[ix]=p;av[ix]=p.value;ad[ix]=effM[e];}
boolean [int] kp=smmDCSPotionActiveSchedFrom(av,ad,capT);
foreach i,p in ap if ((kp contains i)&&!(sn contains p.pos)){dst[count(dst)]=p;sn[p.pos]=true;}
foreach _,e in els if (!((effM contains e)&&effM[e]>0)&&(byE contains e)) foreach _,p in byE[e] if (!(sn contains p.pos)){dst[count(dst)]=p;sn[p.pos]=true;}
}
string [int] smmDCLRankedPotionElemsNow(boolean cO,SmmDCLPile [int] pOut,int mT,SmmDCLPile [int] bP,SmmDCLOutside o,float oR,float eM,boolean aSw,boolean uObj){
smmDCLPotCost=0;clear(smmDCLPotApp);
string [int] cds;float [string] gn;int [string] cs;int [string] effM;string ep=smmDEpoch();SmmDCLMapRow [string] rs=smmDCLMapRows();
int spt=max(0,smmDGet(kSmmDCLResistSpentKey).to_int());int cap=smmDSettingInt("crimboResistBoostCap");boolean sp=smmDCLSplitOn();
int capT=max(0,mT);if (capT<=0) return cds;
float fl=sp?(smmDCLSolvingSplit?eM:(cO?smmDCLTargetFloorNow():smmDCLFloorNow())):smmDCLFloorNow();
int oC=uObj?smmDCLOtherBudget(capT,smmDCTurns(),smmDCLSpent(),smmDCLPileSpent()):0;
float bObj=uObj?smmDCLSplitObjNow(bP,capT,oC,o,oR,eM,aSw):0.0;SmmDCLPile [string,int] byE;
foreach el in $strings[hot,cold,stench,spooky,sleaze]{
string st=smmDCLPotionTestStatusFor(el);boolean res=st.starts_with("started");if (st!=""&&!res) continue;
item pot=smmDCLResistPotionItemNow(el);effect eff=pot==$item[none]?$effect[none]:effect_modifier(pot,"Effect");
int effT=smmDCLPotEffTurnsNow(el);
if (pot==$item[none]||eff==$effect[none]||(res&&effT<=0)) continue;
int pr=0;
if (!res&&effT<=0&&!(item_amount(pot)>0&&smmMuseumSpareCopies(pot)>0)&&!(smmDTestMode&&(smmDCLTPPrice contains el)&&smmDCLTPPrice[el]==0)){
pr=(smmDTestMode&&smmDCLTPItem!=$item[none])?((smmDCLTPPrice contains el)?smmDCLTPPrice[el]:1000):(cO?historical_price(pot):mall_price(pot));
if ((!cO||pr>0)&&!smmDCSPotionAffordableFrom(pr,spt,cap)) continue;if (pr<0) pr=0;
}
SmmDCSPotionTry [string] tb=smmDCSPotionTriedFrom(smmDGet(kSmmDCLPotionTriedKey),ep,el);
int rem=smmDCSPotionRevisitCapFrom(capT,max(smmDCSPotionProgressFrom(st)[0],smmDCSPotionProgressFromTried(tb)[0]),effT);if (rem<=0) continue;
float ask=sp?smmDCLGemAskNow(el,cO):smmDCLGemValue(el);int remN=sp?smmDCLMuseumNeedNow(el):0;float rpl=remN>0?smmDCLGemReplacementNow(el,cO):0.0;
int [string, int] pSegC; float [string, int] pSegV;
if (sp && !cO && smmDSetting("crimboApprovedSinks") != "") { float [string] eAsk = {el: ask}; smmDCLSinkMapsNow(eAsk, pSegC, pSegV, false); }
float tot=0.0;int n=0;
foreach j,pos in smmDCLPotionDuePositions(el){
if ((tb contains pos)||!(rs contains pos)) continue;
float g=smmDCLPileGems(pos,rs[pos].distance);
float v=sp ? (count(pSegC) > 0 ? smmDCSGemBatchSegFrom(g, remN, rpl, smmDCSSegCapOf(pSegC, el), smmDCSSegValOf(pSegV, el), ask) : smmDCSGemBatchValueFrom(g,remN,rpl,ask)) : g*ask;
if (!smmDCSPotionPileEligibleFrom(v,fl)) continue;
byE[el,n]=new SmmDCLPile(pos,el,rs[pos].distance,false,v,g);tot+=v;n+=1;
if (sp) { int cg = ceil(g); int usedN = min(remN, cg); remN = max(0, remN - cg); if (count(pSegC) > 0) smmDCSSegTakeFrom(pSegC, el, max(0, cg - usedN)); }
if (n>=rem) break;
}
if (n<=0) continue;
if (uObj||tot>0.0001){cds[count(cds)]=el;gn[el]=tot;cs[el]=pr;effM[el]=effT;}
}
string [int] ord;
if (!uObj) ord=smmDCSPotionOrderFrom(cds,gn,cs,max(0,cap - spt));
else if (count(cds)>0){
int remC=max(0,cap - spt);int m=count(cds);int masks=1;int bit=1;for (int q=0;q<m;q++) masks*=2;
int bm=0;float bsc=0.0;int bco=0;int bsz=99;
for (int mk=1;mk<masks;mk++){
string [int] subE;int subC=0;int subZ=0;bit=1;for (int q=0;q<m;q++){if ((mk/bit)%2==1){subE[subZ]=cds[q];subC+=cs[cds[q]];subZ+=1;} bit*=2;}
if (subZ==0||subC>remC) continue;
SmmDCLPile [int] wE;boolean [string] sn;foreach i,p in bP {wE[count(wE)]=p;sn[p.pos]=true;}
smmDCLAddPotionPiles(wE,sn,subE,byE,effM,capT);
float dlt=smmDCSObjDeltaFrom(bObj,smmDCLSplitObjNow(wE,capT,oC,o,oR,eM,aSw));if (dlt<=0.0001) continue;
float sc=dlt - subC;if (sc>bsc+0.0001||(bm>0&&sc>=bsc - 0.0001&&subZ<bsz)){bm=mk;bsc=sc;bco=subC;bsz=subZ;}
}
smmDCLPotCost=bco;
bit=1;for (int q=0;q<m;q++){if ((bm/bit)%2==1) ord[count(ord)]=cds[q];bit*=2;}
sort ord by -(gn[value] - cs[value]);
}
boolean [string] snO;smmDCLAddPotionPiles(pOut,snO,ord,byE,effM,capT);
foreach _,e in ord if (cs contains e) smmDCLPotApp[e]=cs[e];
return ord;
}
string [int] smmDCLRankedPotionElemsNow(boolean cO,SmmDCLPile [int] pOut){SmmDCLPile [int] noP;SmmDCLOutside noO;return smmDCLRankedPotionElemsNow(cO,pOut,3,noP,noO,0.0,0.0,false,false);}
string [int] smmDCLRankedPotionElemsLiveNow(SmmDCLPile [int] pOut,int sB0,SmmDCLPile [int] bP){
SmmDCSplitState st=smmDCLSplitStateNow();int rT=st.ok?max(sB0,smmDCSRemTurnsFrom(st.turns,st.spentAtSolve,smmDCLSpent(),0)):max(1,sB0);
SmmDCLOutside o=smmDCLOutsideNow();return smmDCLRankedPotionElemsNow(false,pOut,rT,bP,o,(o.paid&&o.ticket<=0.0)?o.voa:0.0,smmDCSExplicitMinFrom(smmDGet("smm.daily.crimboStopValue")),smmDCLSplitSwapNow(),true);
}
SmmDCLPile [int] smmDCLWithPotionDuePilesNow(SmmDCLPile [int] bP,boolean cO,int sB0){
if (!smmDCLSwitch(kSmmDCSwitchResistBoost)||!smmDCLHasLiveMap()) return bP;
SmmDCLPile [int] out;boolean [string] sn;foreach i,p in bP {out[count(out)]=p;sn[p.pos]=true;}
SmmDCLPile [int] due;if (!cO&&sB0>0&&smmDCLSplitOn()) smmDCLRankedPotionElemsLiveNow(due,sB0,bP);else smmDCLRankedPotionElemsNow(cO,due);
foreach i,p in due if (!(sn contains p.pos)){out[count(out)]=p;sn[p.pos]=true;}
return out;
}
SmmDCLPile [int] smmDCLWithPotionDuePilesNow(SmmDCLPile [int] bP,boolean cO){return smmDCLWithPotionDuePilesNow(bP,cO,0);}
string smmDCLShortRestoreReasonFrom(string el,string st,int hN,int cN){
int nd=smmDCSSeenShortNeedFrom(st);if (nd<=0||el==""||hN>=nd) return "";
if (smmDCSSeenShortHasBaseFrom(st)){string r=smmDCLFormatResDefer(el,nd,smmDCSSeenShortHaveFrom(st),smmDCSSeenShortCapFrom(st));return smmDCLDeferredStillActive(r,hN,cN,0,0)?r:"";}
return smmDCLFormatResDefer(el,nd,hN,cN);
}
void smmDCLApplyPotionConfirm(string el,int bHv){
if (!smmDCLHasLiveMap()) return;
SmmDCLMapRow [string] rs=smmDCLMapRows();SmmDCSUnknownSeen [string] sn=smmDCLUnknownSeenNow();string [string] bt;string [int] sl;
int hv=numeric_modifier(el+" Resistance").to_int();int cp=smmDCLResCapabilityScore(el);
item pot=smmDCLResistPotionItemNow(el);effect eff=pot==$item[none]?$effect[none]:effect_modifier(pot,"Effect");
int pb=(eff!=$effect[none]&&have_effect(eff)>0)?9:0;int bH=max(0,hv - pb);if (bHv>0) bH=max(bH,max(0,bHv - 9));int bC=max(0,cp - pb);
foreach pos,e in sn {
if (e.element!=el||e.status!="") continue;
if (!smmDCLRowMatchesPile(rs,pos,el)){sl[count(sl)]=pos;continue;}
int nd=smmDCSShortNeedFrom(e.yield);sn[pos].status=smmDCSFormatShortStatusFrom(nd,bH,bC);if (bH<nd) bt[pos]=smmDCLFormatResDefer(el,nd,bH,bC);
}
foreach i,pos in sl remove sn[pos];smmDCLSaveUnknownSeen(sn);smmDCLDeferBatch(bt);
}
void smmDCLDeferSeenShortNow(){
if (!smmDCLHasLiveMap()) return;
SmmDCLMapRow [string] rs=smmDCLMapRows();SmmDCSUnknownSeen [string] sn=smmDCLUnknownSeenNow();
string [string] df=smmDCLDeferredMap();string [string] bt;string [int] sl;int [string] hvs;int [string] cps;
foreach pos,e in sn {
int nd=smmDCSSeenShortNeedFrom(e.status);if (nd<=0||e.element=="") continue;
if (!smmDCLRowMatchesPile(rs,pos,e.element)){sl[count(sl)]=pos;continue;}
if (df contains pos) continue;
if (!(hvs contains e.element)){hvs[e.element]=numeric_modifier(e.element+" Resistance").to_int();cps[e.element]=smmDCLResCapabilityScore(e.element);}
string r=smmDCLShortRestoreReasonFrom(e.element,e.status,hvs[e.element],cps[e.element]);if (r!="") bt[pos]=r;
}
if (count(sl)>0){foreach i,pos in sl remove sn[pos];smmDCLSaveUnknownSeen(sn);}
smmDCLDeferBatch(bt);
}
void smmDCLJointPotionAdmitNow(string el,string [int] dP,boolean bnd,int sAt,float fl,float [string] vBP,float [int] oV,float [int] pOV);
int smmDCLRefreshSplitNow(string task,boolean bnd,int sAt,int bT);
boolean smmDCLPileRefreshAfterFrom(boolean spOn,string out,int n0,int n1){return spOn&&(out!="collected"||(n0>0&&n1!=n0));}
boolean smmDCLPotElemSelectedNow(string el,boolean bnd,int sAt){SmmDCLPile [int] u;foreach _,e in smmDCLRankedPotionElemsLiveNow(u,max(1,smmDCLActiveStepBudget(bnd,sAt)),smmDCLExecutablePiles()) if (e==el) return true;return false;}
string smmDCLPotionFinish(string task,string el,string pN,int rev,int col,int bH,string dt){
string vd=smmDCSPotionVerdictFrom(rev,col,bH);
if (vd=="confirmed") smmDCLApplyPotionConfirm(el,bH);
else if (vd=="negative"){
SmmDCSUnknownSeen [string] sn=smmDCLUnknownSeenNow();
foreach pos,t in smmDCSPotionTriedFrom(smmDGet(kSmmDCLPotionTriedKey),smmDEpoch(),el)
if (t.have>=kSmmDCSResistTarget&&t.outcome!="collected"&&(sn contains pos)&&sn[pos].status==""){sn[pos].status="neg";smmDCLDeadTransition(sn,pos,t.have);}
smmDCLSaveUnknownSeen(sn);
}
smmDLog(task,"NOTE","potion test ("+el+", "+pN+"): "+vd+", "+col+"/"+rev+" collected, best res "+bH+(dt!=""?" ("+dt+")":""));
smmDCLMarkPotionTest(el,vd);return vd;
}
void smmDCLPotAbort(string task,string el,string st,string msg){smmDLog(task,"NOTE","potion test ("+el+"): "+msg);smmDCLMarkPotionTest(el,st);}
boolean smmDCLPotionTests(string task,boolean bnd,int sAt,int hpF,boolean actOnly){
string ep=smmDEpoch();boolean spOn=smmDCLSplitOn();
SmmDCLPile [int] uD;string [int] ord=spOn?smmDCLRankedPotionElemsLiveNow(uD,max(1,smmDCLActiveStepBudget(bnd,sAt)),smmDCLExecutablePiles()):smmDCLRankedPotionElemsNow(false,uD);
boolean [string] inO;foreach i,e in ord inO[e]=true;
boolean [string] inD;foreach _,p in uD inD[p.pos]=true;
foreach el in $strings[hot,cold,stench,spooky,sleaze] if (!(inO contains el)&&smmDCLPotionTestStatusFor(el).starts_with("started")) ord[count(ord)]=el;
if (actOnly) sort ord by smmDCLPotEffTurnsNow(value);
foreach _,el in ord {
string st=smmDCLPotionTestStatusFor(el);boolean res=st.starts_with("started");if (st!=""&&!res) continue;
item pot=smmDCLResistPotionItemNow(el);effect eff=pot==$item[none]?$effect[none]:effect_modifier(pot,"Effect");
if (actOnly&&(eff==$effect[none]||smmDCLPotEffTurnsNow(el)<=0||(spOn&&!(inO contains el)))) continue;
if (spOn&&!res&&!smmDCLPotElemSelectedNow(el,bnd,sAt)) continue;
int appP=(smmDCLPotApp contains el)?smmDCLPotApp[el]:0;
int [int] sP=smmDCSPotionProgressFrom(st);SmmDCSPotionTry [string] tb=smmDCSPotionTriedFrom(smmDGet(kSmmDCLPotionTriedKey),ep,el);
int [int] tP=smmDCSPotionProgressFromTried(tb);int [int] prg;for (int pi=0;pi<3;pi++) prg[pi]=max(sP[pi],tP[pi]);
string [int] rD;float [string] dV;float [int] oV;float [int] pV;
SmmDCLMapRow [string] dR=smmDCLMapRows();float dA=spOn?smmDCLGemAskNow(el,false):smmDCLGemValue(el);float sFl=smmDCLFloorNow();
string [int] cP;int skp=0;foreach j,pos in smmDCLPotionDuePositions(el) if (!(tb contains pos)){if (actOnly&&spOn&&!(inD contains pos)) skp+=1;else cP[count(cP)]=pos;}
if (spOn&&count(cP)>0) smmDCLJointPotionAdmitNow(el,cP,bnd,sAt,sFl,dV,oV,pV);
foreach j,pos in cP {
float v=spOn?((dV contains pos)?dV[pos]:-1.0):((dR contains pos)?smmDCLPileGems(pos,dR[pos].distance):0.0)*dA;
if (smmDCSPotionPileEligibleFrom(v,sFl)){rD[count(rD)]=pos;dV[pos]=v;}
}
if (res&&(count(rD)==0||prg[0]>=3||eff==$effect[none]||have_effect(eff)<=0)){
if (prg[0]>0) smmDCLPotionFinish(task,el,pot.to_string(),prg[0],prg[1],prg[2],"resumed");
else smmDCLPotAbort(task,el,"interrupted","resumed with no revisits/effect");
continue;
}
if (count(rD)==0) continue;
int sB=smmDCLActiveStepBudget(bnd,sAt);
if (sB<=0){if (res&&prg[1]>0) smmDCLPotionFinish(task,el,pot.to_string(),prg[0],prg[1],prg[2],"resumed");continue;}
if (smmDSecondsToRollover()<smmDRolloverBufferMinNow()*60) return true;
int tL=smmDCLTieLimitNow();int tF=smmDCLFloorIntNow();int adm=min(max(0,3 - prg[0]),count(rD));
if (spOn){float [int] cV;foreach j,pos in rD cV[j]=dV[pos];adm=smmDCSPotionAdmitCountFrom(cV,oV,pV,max(0,3 - prg[0]),sB,tF,tL,smmDCLTiesUsedNow());}
if (adm<=0){
if (res){
if (prg[1]>0) smmDCLPotionFinish(task,el,pot.to_string(),prg[0],prg[1],prg[2],"resumed");
else if (eff!=$effect[none]&&have_effect(eff)>0&&count(rD)>0) continue;
else if (prg[0]>0) smmDCLPotionFinish(task,el,pot.to_string(),prg[0],prg[1],prg[2],"resumed");
else smmDCLMarkPotionTest(el,"interrupted");
}
continue;
}
if (pot==$item[none]||eff==$effect[none]){smmDCLMarkPotionTest(el,"nopotion");continue;}
if (!smmDCLDress("pile",el)){if (!smmDCLCheckNoRestSpent("potion test dress")) return false;smmDLog(task,"NOTE","potion test ("+el+"): maximize failed; testing anyway");}
if (!smmDCLCheckNoRestSpent("potion test dress")) return false;
if (my_maxhp()<hpF){
int hc=smmDCLHpCapabilityScore();string [string] hb;
for (int j=0;j<adm&&j<count(rD);j++) hb[rD[j]]=smmDCLFormatHpDefer(hpF,my_maxhp(),hc);
smmDCLDeferBatch(hb);smmDLog(task,"NOTE","potion test ("+el+"): max HP "+my_maxhp()+" < "+hpF+"; deferred "+adm);
if (res&&prg[1]>0) smmDCLPotionFinish(task,el,pot.to_string(),prg[0],prg[1],prg[2],"resumed");
if (spOn){sAt=smmDCLRefreshSplitNow(task,bnd,sAt,0);break;} continue;
}
if (eff==$effect[none]||have_effect(eff)<=0){
if (!(item_amount(pot)>0&&smmMuseumSpareCopies(pot)>0)){
int spt=max(0,smmDGet(kSmmDCLResistSpentKey).to_int());int pr=mall_price(pot);int capM=smmDSettingInt("crimboResistBoostCap");
int al=smmDCSPotionBuyCapFrom(spOn,appP,pr,spt,capM);
if (al<=0){
if (!smmDCSPotionAffordableFrom(pr,spt,capM)) smmDCLPotAbort(task,el,"budget",pot+" over cap");
else{smmDLog(task,"NOTE","potion test ("+el+"): "+pot+" rose "+appP+"->"+pr);sAt=smmDCLRefreshSplitNow(task,bnd,sAt,0);if (!smmDCLPotElemSelectedNow(el,bnd,sAt)) smmDCLMarkPotionTest(el,"budget");break;}
if (spOn){sAt=smmDCLRefreshSplitNow(task,bnd,sAt,0);break;} continue;
}
if (!res) smmDCLMarkPotionTest(el,"started:0:0:0");
int m0=my_meat();smmDSet(kSmmDCLResistSpentKey,(spt+al).to_string());
int got=smmSpendGuardedBuy(1,pot,al,"Crimbo potion test ("+el+")");
smmDSet(kSmmDCLResistSpentKey,(spt+max(0,m0 - my_meat())).to_string());
if (got<=0||item_amount(pot)<=0){smmDCLPotAbort(task,el,"nobuy","no buy "+pot);if (spOn){sAt=smmDCLRefreshSplitNow(task,bnd,sAt,0);break;} continue;}
} else if (!res) smmDCLMarkPotionTest(el,"started:0:0:0");
if (!use(1,pot)||eff==$effect[none]||have_effect(eff)<=0){smmDCLPotAbort(task,el,"nouse","no use "+pot);if (spOn){sAt=smmDCLRefreshSplitNow(task,bnd,sAt,0);break;} continue;}
} else if (!res) smmDCLMarkPotionTest(el,"started:0:0:0");
SmmDCLMapRow [string] rows=smmDCLMapRows();int rev=prg[0];int col=prg[1];int bH=prg[2];int tN=0;boolean aBl=false;boolean needAd=false;boolean refd=false;buffer hvs;
foreach j,pos in rD {
if (eff==$effect[none]||have_effect(eff)<=0) break;
int sN=smmDCLActiveStepBudget(bnd,sAt);if (rev>=3||sN<=0) break;
if (spOn&&(tN>0||needAd)){needAd=false;string [int] rmD;foreach k,rp in rD if (k>=j) rmD[count(rmD)]=rp;clear(dV);clear(oV);clear(pV);smmDCLJointPotionAdmitNow(el,rmD,bnd,sAt,sFl,dV,oV,pV);}
float pv1=(dV contains pos)?dV[pos]:-1.0;if (!smmDCSPotionPileEligibleFrom(pv1,sFl)) continue;
if (spOn){float [int] oC={0:pv1};if (smmDCSPotionAdmitCountFrom(oC,oV,pV,1,sN,tF,tL,smmDCLTiesUsedNow())<=0){aBl=true;break;}}
boolean atT=tL>=0&&pv1<tF+1.0;if (atT&&smmDCLTiesUsedNow()>=tL){aBl=true;break;}
smmDRequireEpoch(ep);
if (smmDSecondsToRollover()<smmDRolloverBufferMinNow()*60){smmDCLStop("within rollover buffer",false);return false;}
if (have_effect($effect[Beaten Up])>0){smmDCLStop("Beaten Up before a potion-test pile",true);return false;}
if (my_maxhp()<hpF){smmDCLDeferPos(pos,smmDCLFormatHpDefer(hpF,my_maxhp(),smmDCLHpCapabilityScore()));if (spOn){sAt=smmDCLRefreshSplitNow(task,bnd,sAt,0);sFl=smmDCLFloorNow();tF=smmDCLFloorIntNow();tL=smmDCLTieLimitNow();needAd=true;refd=true;} continue;}
if (my_hp()<min(my_maxhp(),hpF*2)&&!smmSpendRestoreOwnedHP(min(my_maxhp(),hpF*2))){smmDCLStop("HP recovery before potion-test pile failed",true);return false;}
if (!smmDCLCheckNoRestSpent("potion test HP restore")) return false;
float dst=(rows contains pos)?rows[pos].distance:0.0;int hv=numeric_modifier(el+" Resistance").to_int();bH=max(bH,hv);int t0=my_turncount();int pN0=spOn?smmDCLMuseumNeedNow(el):0;
string out=smmDCLPickPileOutcome(new SmmDCLPile(pos,el,dst,false,pv1,smmDCLPileGems(pos,dst)),hpF);
if (atT&&my_turncount()>t0) smmDCLNoteTieTurn();
rev+=1;tN+=1;if (out=="collected") col+=1;
smmDSet(kSmmDCLPotionTriedKey,smmDCSPotionTriedAddFrom(smmDGet(kSmmDCLPotionTriedKey),ep,el,pos,hv,out));
smmDCLMarkPotionTest(el,"started:"+rev+":"+col+":"+bH);hvs.append((length(hvs)>0?" ":"")+pos+":have="+hv+":"+out);
if (!smmDCLCheckNoRestSpent("potion test pile")) return false;
if (smmDGet(kSmmDCLStopKey)!="") return false; // plan v5 1.13: the zero-turn ceiling
if (current_round()!=0||handling_choice()){smmDCLStop("potion-test pile at "+pos+" left fight/choice open",true);return false;}
if (have_effect($effect[Beaten Up])>0||my_hp()<hpF){smmDCLStop("potion-test pile left "+my_hp()+" HP",true);return false;}
if (smmDCLPileRefreshAfterFrom(spOn,out,pN0,spOn?smmDCLMuseumNeedNow(el):0)){sAt=smmDCLRefreshSplitNow(task,bnd,sAt,0);sFl=smmDCLFloorNow();tF=smmDCLFloorIntNow();tL=smmDCLTieLimitNow();refd=true;}
}
int efB=(eff==$effect[none]||smmDCLPotEffTurnsNow(el)<=0)?1:((aBl||skp>0)?0:smmDCLActiveStepBudget(bnd,sAt));
if (smmDCSPotionShouldFinishFrom(rev,col,max(0,count(rD) - tN)+skp,efB)){
if (rev>0&&bH<kSmmDCSResistTarget&&!(smmDCLResCeilings() contains el)){smmDCLSetResCeiling(el,bH);smmDLog(task,"NOTE","resistance ceiling ("+el+"): "+bH+" with "+pot+" and the outfit; "+el+" piles needing more are skipped today");}
smmDCLPotionFinish(task,el,pot.to_string(),rev,col,bH,hvs.to_string());
}
if (spOn&&refd) break;
}
return true;
}

int [int] smmDCLJRSeq;float [int] smmDCLJRVal;
void smmDCLJointMuseumAllocateFrom(SmmDCLPile [int] ps,string [int] vE,float [string] ask,int [string] nIn,float [string] rpl,SmmDCLRoomCand [int] rC,int [string] pRI,boolean sp,float sFl,int oC,float [int] pVO,boolean [int] pGO,float [int] vVO,float [int] rVO,int [int] rCO,float [int] pBI,float oRf,boolean aSw){
clear(smmDCLJRSeq);clear(smmDCLJRVal);
SmmDCLRoomCand [int] all;int [int] kd;boolean [int] isG;int [int] pI;int [int] vI;int [int] rmI;int [string] pRm;
foreach i,p in ps {pBI[i]=-1.0;float a=(ask contains p.element)?ask[p.element]:0.0;int n0=(nIn contains p.element)?nIn[p.element]:0;float r=(rpl contains p.element)?rpl[p.element]:0.0;if (sp){if (a<=0.0&&(n0<=0||r<=0.0)) continue;} else if (p.value<=0.0) continue;string k=p.giant?"__giant__":("__pile__"+i);pRm[k]=1;int ix=count(all);all[ix]=sp?new SmmDCLRoomCand(k,p.element,p.gems*a,p.gems,a,r):new SmmDCLRoomCand(k,p.element,p.value,0.0,0.0,0.0);kd[ix]=0;isG[ix]=p.giant;pI[ix]=i;}
foreach i,e in vE {vVO[i]=-1.0;if (e=="") continue;float a=(ask contains e)?ask[e]:0.0;int n0=(nIn contains e)?nIn[e]:0;float r=(rpl contains e)?rpl[e]:0.0;if (a<=0.0&&(n0<=0||r<=0.0)) continue;string k="__vein__"+i;pRm[k]=1;int ix=count(all);all[ix]=new SmmDCLRoomCand(k,e,kSmmDCSVeinGems*a,kSmmDCSVeinGems,a,r);kd[ix]=1;vI[ix]=i;}
foreach i,c in rC if ((pRI contains c.place)&&pRI[c.place]>0){pRm[c.place]=pRI[c.place];int ix=count(all);all[ix]=c;kd[ix]=2;rmI[ix]=i;}
float [string] rN;foreach e,n in nIn if (n>0) rN[e]=n.to_float();int rO=oC;
while (true){
int bI=-1;float bV=-1000000000000.0;int bT=0;float bU=0.0;
foreach i,c in all {
int rm=(pRm contains c.place)?pRm[c.place]:0;if (rm<=0) continue;
if (kd[i]>=1&&oC>=0){if (rO<=0) continue;rm=min(rm,rO);}
float nd=(sp&&(rN contains c.element))?rN[c.element]:0.0;float v=c.baseVal;int tk=rm;float gu=0.0;
if (sp&&nd>0.0001&&c.gm>0.0&&c.repl>c.ask){
if (kd[i]<2){float u=min(c.gm,nd);v=c.baseVal+u*(c.repl - c.ask);tk=1;gu=u;}
else{int ff=floor(nd/c.gm);if (ff>0){v=c.baseVal+c.gm*(c.repl - c.ask);tk=min(rm,ff);gu=tk*c.gm;} else{v=c.baseVal+min(c.gm,nd)*(c.repl - c.ask);tk=1;gu=nd;}}
}
if (v>=sFl&&(bI<0||v>bV+0.0001)){bI=i;bV=v;bT=tk;bU=gu;}
}
if (bI<0||bT<=0) break;
if (aSw&&sp&&kd[bI]==2&&bU>0.0001){
SmmDCLRoomCand bc=all[bI];float altB=bc.baseVal;
foreach k,ck in all if (kd[k]==2&&ck.place==bc.place&&ck.baseVal>altB) altB=ck.baseVal;
if (altB>bc.baseVal+0.0001){
float eN=(rN contains bc.element)?rN[bc.element]:0.0;float sU=min(bc.gm,eN);float rV=max(0.0,oRf);
int swI=-1;float swV=0.0;float swU=0.0;float swP=bV;
foreach j,cj in all {
if (j==bI||cj.element!=bc.element||cj.gm<=0.0||cj.repl<=cj.ask||(kd[j]==2&&cj.place==bc.place)) continue;
int jR=(pRm contains cj.place)?pRm[cj.place]:0;if (jR<=0||(kd[j]>=1&&oC>=0&&rO<2)) continue;
float uF=min(cj.gm,eN);float vj=cj.baseVal+uF*(cj.repl - cj.ask);
float vjA=cj.baseVal+min(cj.gm,max(0.0,eN - sU))*(cj.repl - cj.ask);float pr=vj+altB;
if (vj>=sFl&&pr>bV+max(vjA,rV)+0.0001&&(swI<0||pr>swP+0.0001)){swI=j;swV=vj;swU=uF;swP=pr;}
}
if (swI>=0){bI=swI;bV=swV;bT=1;bU=swU;} else if (bT>1){bT=1;bU=sU;}
}
}
SmmDCLRoomCand ch=all[bI];
if (kd[bI]==0){int po=count(pVO);pVO[po]=bV;pGO[po]=(isG contains bI)&&isG[bI];pBI[pI[bI]]=bV;}
else if (kd[bI]==1){vVO[vI[bI]]=bV;if (oC>=0) rO=max(0,rO - bT);}
else{int ri=count(rVO);if (ri>0&&rVO[ri - 1] - bV<0.0001&&bV - rVO[ri - 1]<0.0001) rCO[ri - 1]+=bT;else{rVO[ri]=bV;rCO[ri]=bT;} int sq=count(smmDCLJRSeq);smmDCLJRSeq[sq]=rmI[bI];smmDCLJRVal[sq]=bV;if (oC>=0) rO=max(0,rO - bT);}
pRm[ch.place]=max(0,pRm[ch.place] - bT);if (bU>0.0&&(rN contains ch.element)) rN[ch.element]=max(0.0,rN[ch.element] - bU);
}
}
int smmDCLPickRoomFrom(SmmDCLRoomCand [int] rC,int [string] pR,int [string] nIn,int oC,float sF,float oRf,boolean aSw){
SmmDCLPile [int] noP;string [int] noV;float [string] noA;float [string] noR;float [int] pv;boolean [int] pg;float [int] vv;float [int] rv;int [int] rcp;float [int] uB;
smmDCLJointMuseumAllocateFrom(noP,noV,noA,nIn,noR,rC,pR,true,sF,oC,pv,pg,vv,rv,rcp,uB,oRf,aSw);if (count(smmDCLJRSeq)==0) return -1;
int f=smmDCLJRSeq[0];if (!aSw) return f;SmmDCLRoomCand fc=rC[f];boolean hA=false;int aS=-1;
foreach k,ci in smmDCLJRSeq {SmmDCLRoomCand ck=rC[ci];if (ck.place==fc.place&&ck.baseVal>fc.baseVal+0.0001) hA=true;if (aS<0&&ck.place!=fc.place&&ck.element==fc.element&&ck.gm>0.0&&ck.repl>ck.ask) aS=ci;}
return (hA&&aS>=0)?aS:f;
}
void smmDCLRoomCandidatesFrom(SmmDCLRoom [int] rms,boolean sp,float [string] aC,int [string] nC,float [string] rC,SmmDCLRoomCand [int] cs,int [string] pR,int [int] cToR){
foreach i,rm in rms {
if (!smmDCLElementOk(rm.element)) continue;string pl=smmDCLPlaceKey(smmDCLPlace(rm.name));if (pl==""||(rm.element!="physical"&&smmDCLNoHot)) continue;
int rem=max(0,smmDCLRoomCapOf(rm) - smmDGet("_smm.daily.crimboFights."+pl).to_int());if (rem<=0) continue;pR[pl]=rem;float a=0.0;float r=0.0;
if (sp){if (!(aC contains rm.element)) aC[rm.element]=smmDCLGemAskNow(rm.element,false);a=aC[rm.element];if (!(nC contains rm.element)) nC[rm.element]=smmDCLMuseumNeedNow(rm.element);if (nC[rm.element]>0){if (!(rC contains rm.element)) rC[rm.element]=smmDCLGemReplacementNow(rm.element,false);r=rC[rm.element];}}
int ci=count(cs);cToR[ci]=i;float rDist=smmDCLRoomDistanceNow(rm.pos);float rGemV=sp?a:smmDCLRoomGemValueNow(rm.element);boolean rUseBan=smmDCLUseBanishForScoring(smmDCLGemMonsters(rm.name),smmDCLNonGemBanishedNow(rm),true,smmDCLCanBanishRoomNow(rm,rGemV,rDist));cs[ci]=new SmmDCLRoomCand(pl,rm.element,sp?smmDCLValueOf(rm,a):smmDCLValueOf(rm),smmDCLRoomExpectedGems(smmDCLGemMonsters(rm.name),rDist,rUseBan),a,r);
}
}
int smmDCLPickRoomNow(SmmDCLRoom [int] rms,float [int] vals,int oC,float sF){
if (!smmDCLSplitOn()||oC<=0) return smmDCLPick(rms,vals);
float [string] aC;int [string] nC;float [string] rC0;SmmDCLRoomCand [int] cs;int [string] pR;int [int] cToR;smmDCLRoomCandidatesFrom(rms,true,aC,nC,rC0,cs,pR,cToR);
int pk=smmDCLPickRoomFrom(cs,pR,nC,oC,sF,smmDCLOutsideRefNow(),smmDCLSplitSwapNow());if (pk<0) return smmDCLPick(rms,vals);
foreach k,ci in smmDCLJRSeq if (ci==pk){vals[cToR[pk]]=smmDCLJRVal[k];break;} return cToR[pk];
}
SmmDCLPile [int] smmDCLJointPilesFrom(SmmDCLPile [int] ps,string [int] vE,float [string] a,int [string] n,float [string] r,SmmDCLRoomCand [int] rC,int [string] pR,boolean sp,int oC,boolean aSw){
float [int] pv;boolean [int] pg;float [int] vv;float [int] rv;int [int] rcp;float [int] bI;
smmDCLJointMuseumAllocateFrom(ps,vE,a,n,r,rC,pR,sp,-1000000000.0,oC,pv,pg,vv,rv,rcp,bI,smmDCLOutsideRefNow(),aSw);
SmmDCLPile [int] out;
foreach i,p in ps {float v=(bI contains i)?bI[i]:-1.0;if (p.giant&&v<0.0&&sp){float av=(a contains p.element)?a[p.element]:0.0;if (av>0.0) v=p.gems*av;} out[count(out)]=new SmmDCLPile(p.pos,p.element,p.distance,p.giant,v,p.gems);}
sort out by -(value.value - value.distance/1000.0);return out;
}
void smmDCLRoomCandidatesNow(boolean sp,float [string] aC,int [string] nC,float [string] rC,SmmDCLRoomCand [int] cs,int [string] pR){smmDCLPool();int [int] u;smmDCLRoomCandidatesFrom(smmDCLExecutableRooms(),sp,aC,nC,rC,cs,pR,u);}
void smmDCLCollectJointInputsNow(boolean sp,SmmDCLPile [int] ps,string [int] lV,string [int] vE,float [string] a,int [string] n,float [string] r,SmmDCLRoomCand [int] rC,int [string] pR){
if (sp) foreach i,p in ps if (p.element!=""&&!(a contains p.element)&&smmDCLElementGem(p.element)!=""){a[p.element]=smmDCLGemAskNow(p.element,false);n[p.element]=smmDCLMuseumNeedNow(p.element);r[p.element]=n[p.element]>0?smmDCLGemReplacementNow(p.element,false):0.0;}
if (smmDCLHasLiveMap()&&count(lV)>0){
SmmDCLMapRow [string] rs=smmDCLMapRows();
foreach i,pos in lV {string e=(rs contains pos)?rs[pos].element.to_lower_case():"";vE[i]=e;if (e==""||(a contains e)||smmDCLElementGem(e)=="") continue;a[e]=sp?smmDCLGemAskNow(e,false):smmDCLGemValue(e);n[e]=sp?smmDCLMuseumNeedNow(e):0;r[e]=(sp&&n[e]>0)?smmDCLGemReplacementNow(e,false):0.0;}
}
smmDCLRoomCandidatesNow(sp,a,n,r,rC,pR);
}
boolean smmDCLHasPilesNow(){return count(smmDCLWithPotionDuePilesNow(smmDCLExecutablePiles(),true))>0;}
boolean smmDCLHasPilesOrVeinsNow(boolean [string] fV){return smmDCLHasPilesNow()||count(smmDCSFilterExcludedFrom(smmDCLExecutableVeins(),fV))>0;}
void smmDCLJointRunNow(boolean sp,SmmDCLPile [int] ps,string [int] lV,int oC,float sF,float oRf,boolean aSw,float [int] pv,boolean [int] pg,float [int] vv,float [int] rv,int [int] rcp,float [int] bI){
string [int] vE;float [string] a;int [string] n;float [string] r;SmmDCLRoomCand [int] rC;int [string] pR;smmDCLCollectJointInputsNow(sp,ps,lV,vE,a,n,r,rC,pR);
smmDCLJointMuseumAllocateFrom(ps,vE,a,n,r,rC,pR,sp,sF,oC,pv,pg,vv,rv,rcp,bI,oRf,aSw);
}
void smmDCLJointOtherNow(string [int] lV,int oC,float sF,float [int] vVO,float [int] rVO,int [int] rCO){SmmDCLPile [int] noP;float [int] uP;boolean [int] uG;float [int] uB;smmDCLJointRunNow(smmDCLSplitOn(),noP,lV,oC,sF,smmDCLOutsideRefNow(),smmDCLSplitSwapNow(),uP,uG,vVO,rVO,rCO,uB);}
void smmDCLRoomValuesNow(float [int] roomVals, int [int] roomCaps, float stopFloor) {
	string [int] noV; float [int] uV;
	smmDCLJointOtherNow(noV, -1, stopFloor, uV, roomVals, roomCaps);
}
float [int] smmDCLRemainingOtherValuesNow(boolean bounded, int stopAt, float floor) {
	int otherCap = smmDCLActiveOtherBudget(bounded, stopAt);
	float [int] out;
	if (otherCap <= 0) return out;
	string [int] lV;
	if (smmDCLHasLiveMap()) lV = smmDCLExecutableVeins();
	float [int] vv; float [int] rv; int [int] rc;
	smmDCLJointOtherNow(lV, otherCap, floor, vv, rv, rc);
	float [int] all;
	foreach i, v in vv if (v >= floor) all[count(all)] = v;
	foreach i, v in rv if (v >= floor) {
		int c = min(otherCap, (rc contains i) ? max(0, rc[i]) : 0);
		for (int j = 0; j < c; j++) all[count(all)] = v;
	}
	foreach i, v in smmDCSSortedDesc(all) {
		if (i >= otherCap) break;
		out[count(out)] = v;
	}
	return out;
}
// #392 2.2 resistance boost (crimboResistBoost).
string kSmmDCLBoostKey = "_smm.daily.crimboBoost";
string smmDCLBoostStatusFor(string elem) {
	string raw = smmDGet(kSmmDCLBoostKey); string prefix = smmDEpoch() + "|";
	if (!raw.starts_with(prefix)) return "";
	string out = "";
	foreach i, entry in split_string(raw.substring(length(prefix)), ",")
		if (entry.starts_with(elem + ":")) out = entry.substring(length(elem) + 1);
	return out;
}
boolean smmDCLBoostDoneFor(string elem) { return smmDCLBoostStatusFor(elem) != ""; }
void smmDCLMarkBoost(string elem, string state) {
	string raw = smmDGet(kSmmDCLBoostKey); string prefix = smmDEpoch() + "|";
	buffer body;
	if (raw.starts_with(prefix))
		foreach i, entry in split_string(raw.substring(length(prefix)), ",") {
			if (entry == "" || entry.starts_with(elem + ":")) continue;
			if (length(body) > 0) body.append(",");
			body.append(entry);
		}
	if (length(body) > 0) body.append(",");
	body.append(elem + ":" + state);
	smmDSet(kSmmDCLBoostKey, prefix + body.to_string());
}
int smmDCLDeferHaveAtFrom(string reason) {
	string [int] p = split_string(reason, ";");
	if (count(p) >= 4 && p[0] == "res" && is_integer(p[3])) return p[3].to_int();
	if (count(p) >= 3 && p[0] == "short" && is_integer(p[2])) return p[2].to_int();
	return -1;
}
string smmDCLRetryPile(string task, string epoch, string pos, string elem, float value, boolean bounded, int stopAt, int hpFloor) {
	if (smmDCLActiveStepBudget(bounded, stopAt) <= 0) return "budget";
	int tieLimit = smmDCLTieLimitNow();
	boolean atTie = tieLimit >= 0 && value < smmDCLFloorIntNow() + 1.0;
	if (atTie && smmDCLTiesUsedNow() >= tieLimit) return "budget";
	smmDRequireEpoch(epoch);
	if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) { smmDCLStop("within rollover buffer", false); return "stop"; }
	if (have_effect($effect[Beaten Up]) > 0) { smmDCLStop("Beaten Up before a boosted pile", true); return "stop"; }
	if (my_maxhp() < hpFloor) {
		smmDCLDeferPos(pos, smmDCLFormatHpDefer(hpFloor, my_maxhp(), smmDCLHpCapabilityScore()));
		smmDLog(task, "NOTE", "deferred " + pos + ": max HP " + my_maxhp() + " under crimboHpFloor " + hpFloor);
		return "hp_deferred";
	}
	if (my_hp() < min(my_maxhp(), hpFloor * 2) && !smmSpendRestoreOwnedHP(min(my_maxhp(), hpFloor * 2))) {
		smmDCLStop("HP recovery before a boosted pile failed (" + my_hp() + " HP)", true);
		return "stop";
	}
	if (!smmDCLCheckNoRestSpent("boosted pile HP restore")) return "stop";
	SmmDCLMapRow [string] rows = smmDCLMapRows();
	float dist = (rows contains pos) ? rows[pos].distance : 0.0;
	smmDCLClearDeferred(pos);
	int turnsBefore = my_turncount();
	string out = smmDCLPickPileOutcome(new SmmDCLPile(pos, elem, dist, false, value, smmDCLPileGems(pos, dist)), hpFloor);
	if (atTie && my_turncount() > turnsBefore) smmDCLNoteTieTurn();
	if (smmDGet(kSmmDCLStopKey) != "") return "stop"; // plan v5 1.13: the zero-turn ceiling
	if (current_round() != 0 || handling_choice()) { smmDCLStop("the boosted pile at " + pos + " left a fight or choice open", true); return "stop"; }
	if (have_effect($effect[Beaten Up]) > 0 || my_hp() < hpFloor) { smmDCLStop("a boosted pile left " + my_hp() + " HP", true); return "stop"; }
	return out;
}
record SmmDCLBoostCand { string pos; float value; int need; };
SmmDCLBoostCand [int] smmDCLBoostCandidatesNow(string elem, float floor) {
	SmmDCLBoostCand [int] out;
	SmmDCLMapRow [string] rows = smmDCLMapRows();
	boolean [string] invalid = smmDCLInvalidSet();
	boolean atShadow = smmDCLSplitOn();
	float [string] ask;
	ask[elem] = atShadow ? smmDCLGemAskNow(elem, false) : smmDCLGemValue(elem);
	SmmDCLPile [int] piles; string [string] reasons;
	foreach pos, reason in smmDCLDeferredMap() {
		string [int] p = split_string(reason, ";");
		if (count(p) < 3 || (p[0] != "res" && p[0] != "short") || p[1] != elem || (invalid contains pos) || !(rows contains pos)) continue;
		if (smmDCLRunUnknown contains pos) continue;
		if (rows[pos].spent || rows[pos].poiKey != "trial" || smmDCLPileElement(rows[pos].poiTitle) != elem) continue;
		float gems = smmDCLPileGems(pos, rows[pos].distance);
		piles[count(piles)] = new SmmDCLPile(pos, elem, rows[pos].distance, false, gems * ask[elem], gems);
		reasons[pos] = reason;
	}
	if (atShadow) piles = smmDCLPilesAtShadowPriceNow(piles, ask, false);
	int [string] ceilings = smmDCLResCeilings();
	foreach i, pile in piles {
		if (pile.value < floor) continue;
		int need = smmDCLDeferredNeed(reasons[pile.pos]);
		if (need <= 0) {
			int haveAt = smmDCLDeferHaveAtFrom(reasons[pile.pos]);
			need = max(smmDCSShortNeedFrom(pile.gems), haveAt >= 0 ? haveAt + 1 : 1);
		}
		if ((ceilings contains elem) && need > ceilings[elem]) continue;
		out[count(out)] = new SmmDCLBoostCand(pile.pos, pile.value, need);
	}
	sort out by -value.value;
	return out;
}
boolean smmDCLBoostStepOk(string epoch, boolean bounded, int stopAt) {
	if (smmDEpoch() != epoch) return false;
	if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) return false;
	return smmDCLActiveStepBudget(bounded, stopAt) > 0;
}
boolean smmDCLResistBoosts(string task, boolean bounded, int stopAt, int hpFloor) {
	string epoch = smmDEpoch();
	float floor = smmDCLFloorNow();
	foreach elem in $strings[hot, cold, stench, spooky, sleaze] {
		smmDRequireEpoch(epoch);
		if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) { smmDCLStop("within rollover buffer", false); return false; }
		string prior = smmDCLBoostStatusFor(elem);
		item potion = smmDCItem(smmDCSResistPotion(elem));
		if (smmDCSBoostBuyingFrom(prior)) {
			int haveP = potion != $item[none] ? item_amount(potion) : 0;
			string resolved = smmDCSBoostResolveBuyingFrom(prior, haveP);
			smmDCLMarkBoost(elem, resolved);
			if (smmDCSBoostBoughtFrom(resolved)) smmDLog(task, "NOTE", "resistance boost (" + elem + "): reconciled interrupted purchase of " + potion + "; reusing acquired copy");
			else smmDLog(task, "NOTE", "resistance boost (" + elem + "): interrupted purchase of " + potion + " left no new copy; not buying a second");
			prior = resolved;
		}
		boolean alreadyBought = smmDCSBoostBoughtFrom(prior);
		boolean uncertain = smmDCSBoostUncertainFrom(prior);
		boolean resumeRetries = smmDCSBoostResumeFrom(prior) || uncertain;
		if (prior != "" && !resumeRetries && !alreadyBought) continue;
		int turnsLeft = smmDCLActiveStepBudget(bounded, stopAt);
		if (turnsLeft <= 0) return true;
		if (potion == $item[none]) continue;
		effect eff = effect_modifier(potion, "Effect");
		if (eff == $effect[none]) continue;
		if (resumeRetries && have_effect(eff) <= 0) {
			if (uncertain) smmDLog(task, "NOTE", "resistance boost (" + elem + "): an earlier run stopped around using " + potion + " and the effect is not on; no second purchase today");
			smmDCLMarkBoost(elem, prior + "-done");
			continue;
		}
		if (uncertain) { smmDCLMarkBoost(elem, "used"); prior = "used"; }
		SmmDCLBoostCand [int] cands = smmDCLBoostCandidatesNow(elem, floor);
		if (count(cands) == 0) continue;
		if (!smmDCLDress("pile", elem)) {
			if (!smmDCLCheckNoRestSpent("boost dress")) return false;
			smmDLog(task, "NOTE", "resistance boost (" + elem + "): the resistance maximize failed; no boost or retries");
			if (!alreadyBought && !resumeRetries) smmDCLMarkBoost(elem, "nodress");
			continue;
		}
		if (!smmDCLCheckNoRestSpent("boost dress")) return false;
		if (my_maxhp() < hpFloor) {
			smmDLog(task, "NOTE", "resistance boost (" + elem + "): dressed max HP " + my_maxhp() + " under crimboHpFloor " + hpFloor + "; no boost or retries");
			if (!alreadyBought && !resumeRetries) smmDCLMarkBoost(elem, "lowhp");
			continue;
		}
		int haveNow = numeric_modifier(elem + " Resistance").to_int();
		boolean active = have_effect(eff) > 0;
		int retried = 0; int collected = 0;
		float [int] otherVals;
		if (smmDCLSplitOn()) otherVals = smmDCLRemainingOtherValuesNow(bounded, stopAt, floor);
		int tieLimit = smmDCLTieLimitNow(); int tieFloor = smmDCLFloorIntNow();
		foreach i, c in cands {
			int remTurns = smmDCLActiveStepBudget(bounded, stopAt);
			if (remTurns <= 0) break;
			if (!smmDCLRenewResBuffs(elem)) return false;
			if (c.need > numeric_modifier(elem + " Resistance").to_int()) continue;
			if (smmDCLSplitOn() && !smmDCSBoostRetryAdmitFrom(c.value, otherVals, remTurns, tieFloor, tieLimit, smmDCLTiesUsedNow())) break;
			string out = smmDCLRetryPile(task, epoch, c.pos, elem, c.value, bounded, stopAt, hpFloor);
			if (out == "stop") return false;
			if (out == "budget") break;
			if (out == "hp_deferred") continue;
			retried += 1;
			if (out == "collected") collected += 1;
		}
		smmDRequireEpoch(epoch);
		if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) { smmDCLStop("within rollover buffer", false); return false; }
		if (!smmDCLRenewResBuffs(elem)) return false;
		cands = smmDCLBoostCandidatesNow(elem, floor);
		turnsLeft = smmDCLActiveStepBudget(bounded, stopAt);
		haveNow = numeric_modifier(elem + " Resistance").to_int();
		active = have_effect(eff) > 0;
		if (smmDCLSplitOn()) otherVals = smmDCLRemainingOtherValuesNow(bounded, stopAt, floor);
		string state = smmDCSBoostStateFrom(resumeRetries, prior, active, turnsLeft);
		if (resumeRetries && !active) smmDCLMarkBoost(elem, state);
		if (state == "" && !alreadyBought) smmDLog(task, "NOTE", "resistance boost (" + elem + "): no turn left for the boost decision; left for a later run");
		if (!resumeRetries && !active && turnsLeft > 0) {
			int boost = numeric_modifier(eff, elem + " Resistance").to_int();
			int duration = numeric_modifier(potion, "Effect Duration").to_int();
			if (boost <= 0) boost = 9;
			if (duration <= 0) duration = 50;
			float [int] candVals;
			foreach i, c in cands if (smmDCSBoostUnlocksFrom(haveNow, boost, c.need)) candVals[count(candVals)] = c.value;
			int usable = min(duration, turnsLeft);
			int admitCount = smmDCLSplitOn() ? smmDCSPotionAdmitCountFrom(candVals, otherVals, usable, turnsLeft, tieFloor, tieLimit, smmDCLTiesUsedNow()) : min(usable, count(candVals));
			float [int] vals;
			for (int vi = 0; vi < admitCount && vi < count(candVals); vi++) vals[vi] = candVals[vi];
			float unlockValue = smmDCSBoostUnlockValueFrom(vals, usable);
			float incremental = smmDCLSplitOn() ? smmDCSBoostIncrementalAgainstFrom(vals, otherVals, usable, turnsLeft, floor) : smmDCSBoostIncrementalFrom(vals, usable, floor);
			int price = mall_price(potion);
			if (alreadyBought) {
				if (count(vals) == 0) state = "";
				else if (!smmDCSBoostBoughtConsumableFrom(prior, item_amount(potion), smmMuseumSpareCopies(potion))) {
					smmDLog(task, "NOTE", "resistance boost (" + elem + "): previously bought " + potion + " is no longer spare above baseline; not consuming protected copy or buying a second");
					state = "bought-gone";
				} else {
					smmDRequireEpoch(epoch);
					if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) { smmDCLStop("within rollover buffer", false); return false; }
					if (!smmDCLBoostStepOk(epoch, bounded, stopAt)) state = "";
					else {
						smmDCLMarkBoost(elem, "using");
						if (use(1, potion)) { state = "used"; smmDLog(task, "NOTE", "resistance boost (" + elem + "): used previously bought " + potion + " at " + haveNow + " resistance for " + count(vals) + " deferred piles worth " + round(unlockValue)); }
						else { smmDLog(task, "NOTE", "resistance boost (" + elem + "): could not use " + potion); state = "nouse"; }
					}
				}
			} else if (count(vals) > 0 && smmDCSBoostWorthFrom(vals, usable, price, 1.2) && incremental > price) {
				boolean ready = item_amount(potion) > 0 && smmMuseumSpareCopies(potion) > 0;
				if (!ready) {
					int spent = max(0, smmDGet(kSmmDCLResistSpentKey).to_int());
					int cap = smmDSettingInt("crimboResistBoostCap");
					int maxPrice = smmDCSBoostPriceCapFrom(unlockValue, incremental, 1.2, max(0, cap - spent));
					smmDRequireEpoch(epoch);
					if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) { smmDCLStop("within rollover buffer", false); return false; }
					if (!smmDCLBoostStepOk(epoch, bounded, stopAt)) { smmDLog(task, "NOTE", "resistance boost (" + elem + "): no turns left before the purchase; not bought, left for a later run"); state = ""; }
					else if (!smmDCSPotionAffordableFrom(price, spent, cap) || maxPrice < price) { smmDLog(task, "NOTE", "resistance boost (" + elem + "): " + potion + " at " + price + " does not fit the day's resistance budget"); state = "budget"; }
					else {
						int haveBefore = item_amount(potion);
						smmDCLMarkBoost(elem, smmDCSBoostBuyingStateFrom(haveBefore));
						int meatBefore = my_meat();
						smmDSet(kSmmDCLResistSpentKey, (spent + maxPrice).to_string());
						int got = smmSpendGuardedBuy(1, potion, maxPrice, "Crimbo resistance boost (" + elem + ")");
						smmDSet(kSmmDCLResistSpentKey, (spent + max(0, meatBefore - my_meat())).to_string());
						ready = (got > 0 || item_amount(potion) > haveBefore) && item_amount(potion) > 0;
						if (ready) smmDCLMarkBoost(elem, smmDCSBoostBoughtStateFrom(haveBefore));
						else { smmDLog(task, "NOTE", "resistance boost (" + elem + "): could not buy " + potion + " at up to " + maxPrice); state = "nobuy"; }
					}
				}
				if (ready) {
					smmDRequireEpoch(epoch);
					if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) { smmDCLStop("within rollover buffer", false); return false; }
				}
				if (ready && !smmDCLBoostStepOk(epoch, bounded, stopAt)) { smmDLog(task, "NOTE", "resistance boost (" + elem + "): no turns left; " + potion + " kept, not used, left for a later run"); state = ""; }
				else if (ready) {
					smmDCLMarkBoost(elem, "using");
					if (use(1, potion)) { state = "used"; smmDLog(task, "NOTE", "resistance boost (" + elem + "): used " + potion + " (" + price + ") at " + haveNow + " resistance for " + count(vals) + " deferred piles worth " + round(unlockValue) + " over " + usable + " turns"); }
					else { smmDLog(task, "NOTE", "resistance boost (" + elem + "): could not use " + potion); state = "nouse"; }
				}
			} else if (count(vals) > 0) {
				smmDLog(task, "NOTE", "resistance boost (" + elem + "): " + count(vals) + " deferred piles, " + round(unlockValue) + " over the " + usable + " turns usable (" + round(incremental) + " over displaced turns), do not repay 1.2 x " + potion + " at " + price + " or more than they add");
				state = "notworth";
			}
		}
		if (!resumeRetries && state != "") smmDCLMarkBoost(elem, state);
		int skipped = 0;
		if (state == "used" || state == "active") {
			if (smmDCLSplitOn()) otherVals = smmDCLRemainingOtherValuesNow(bounded, stopAt, floor);
			boolean budgetBlocked = false;
			foreach i, c in cands {
				if (budgetBlocked) { skipped += 1; continue; }
				int remTurns = smmDCLActiveStepBudget(bounded, stopAt);
				if (remTurns <= 0) { budgetBlocked = true; skipped += 1; continue; }
				if (!smmDCLRenewResBuffs(elem)) return false;
				if (c.need > numeric_modifier(elem + " Resistance").to_int()) { skipped += 1; continue; }
				if (smmDCLSplitOn() && !smmDCSBoostRetryAdmitFrom(c.value, otherVals, remTurns, tieFloor, tieLimit, smmDCLTiesUsedNow())) { budgetBlocked = true; skipped += 1; continue; }
				string out = smmDCLRetryPile(task, epoch, c.pos, elem, c.value, bounded, stopAt, hpFloor);
				if (out == "stop") return false;
				if (out == "budget") { budgetBlocked = true; skipped += 1; continue; }
				if (out == "hp_deferred") { skipped += 1; continue; }
				retried += 1;
				if (out == "collected") collected += 1;
			}
			if (have_effect(eff) <= 0) { state = state + "-done"; smmDCLMarkBoost(elem, state); }
		} else skipped = count(cands);
		smmDLog(task, "NOTE", "resistance boost (" + elem + ", " + (state == "" ? (alreadyBought ? "bought" : "pending") : state) + "): " + elem + " resistance " + numeric_modifier(elem + " Resistance").to_int() + "; " + collected + " of " + retried + " retried piles collected, " + skipped + " still out of reach");
	}
	return true;
}
void smmDCLJointPotionAdmitNow(string el,string [int] dP,boolean bnd,int sAt,float fl,float [string] vBP,float [int] oV,float [int] pOV){
int oC=smmDCLActiveOtherBudget(bnd,sAt);SmmDCLMapRow [string] rows=smmDCLMapRows();boolean [string] inv=smmDCLInvalidSet();
SmmDCSPotionTry [string] trd=smmDCSPotionTriedFrom(smmDGet(kSmmDCLPotionTriedKey),smmDEpoch(),el);boolean [string] isD;
foreach j,pos in dP if (!(inv contains pos)&&!(trd contains pos)&&smmDCLRowMatchesPile(rows,pos,el)) isD[pos]=true;
SmmDCLPile [int] bP=smmDCLExecutablePiles();boolean [string] isB;boolean [string] sn;SmmDCLPile [int] pA;
foreach i,p in bP {isB[p.pos]=true;pA[count(pA)]=p;sn[p.pos]=true;}
SmmDCLPile [int] dAll;boolean elSel=smmDCLPotionTestStatusFor(el).starts_with("started");
foreach _,e in smmDCLRankedPotionElemsLiveNow(dAll,max(1,smmDCLActiveStepBudget(bnd,sAt)),bP) if (e==el) elSel=true;
if (!elSel) return;
foreach i,p in dAll if (!(sn contains p.pos)&&(p.element!=el||(isD contains p.pos))){pA[count(pA)]=p;sn[p.pos]=true;}
foreach j,pos in dP if ((isD contains pos)&&!(sn contains pos)){pA[count(pA)]=new SmmDCLPile(pos,el,rows[pos].distance,false,0.0,smmDCLPileGems(pos,rows[pos].distance));sn[pos]=true;}
string [int] lV;if (smmDCLHasLiveMap()) lV=smmDCLExecutableVeins();float [int] pv;boolean [int] pg;float [int] vv;float [int] rv;int [int] rcp;float [int] byI;
if (smmDSetting("crimboApprovedSinks") != "") {
	string [int] vE = smmDCLVeinElemsFrom(lV); boolean [string] want;
	foreach i, p in pA if (smmDCLElementGem(p.element) != "") want[p.element] = true;
	foreach i, e in vE if (e != "") want[e] = true;
	float [string] ask; int [string] need; float [string] repl; int [string, int] segCap; float [string, int] segVal;
	smmDCLGemInputsNow(want, ask, need, repl, segCap, segVal, false);
	float [int] noRV; int [int] noRC; SmmDCLRoomCand [int] rC; int [string] pR;
	smmDCLRoomCandidatesNow(true, ask, need, repl, rC, pR);
	int sB = max(1, smmDCLActiveStepBudget(bnd, sAt));
	int pb = smmDCLPlanBudgetNow();
	int budget = pb >= 0 ? min(pb, sB) : sB;
	int tieLimit = smmDCLTieLimitNow();
	int tieRem = tieLimit >= 0 ? max(0, tieLimit - smmDCLTiesUsedNow()) : -1;
	float [int] vals; boolean [int] sel; int [int] rank; int [int] dup; string [int] usedVeins;
	smmDCLJointValuesRuntimeRoomsFrom(pA, vE, ask, need, repl, segCap, segVal, noRV, noRC, rC, pR, smmDCLPlanLambdaNow(), smmDCLPlanCapNow(), budget, budget, oC, fl, fl, floor(fl), tieRem, vals, sel, rank, dup, usedVeins, rv, rcp);
	foreach i, p in pA byI[i] = (vals contains i) ? vals[i] : -1.0;
	foreach i, e in usedVeins if (e != "" && (vals contains (kSmmDCLVeinCode + i))) vv[i] = vals[kSmmDCLVeinCode + i];
} else {
	smmDCLJointRunNow(true,pA,lV,oC,-1000000000.0,smmDCLOutsideRefNow(),smmDCLSplitSwapNow(),pv,pg,vv,rv,rcp,byI);
}
float [int] oth;float [int] all;foreach i,p in pA {float v=(byI contains i)?byI[i]:-1.0;if (isD contains p.pos) vBP[p.pos]=v;else if (v>=fl){if (isB contains p.pos) all[count(all)]=v;else pOV[count(pOV)]=v;}}
foreach i,v in vv if (v>=fl) oth[count(oth)]=v;foreach i,v in rv if (v>=fl){int c=min(oC,(rcp contains i)?max(0,rcp[i]):0);for (int j=0;j<c;j++) oth[count(oth)]=v;}
foreach i,v in smmDCSSortedDesc(oth){if (i>=max(0,oC)) break;all[count(all)]=v;} foreach i,v in smmDCSSortedDesc(all) oV[count(oV)]=v;
}
float smmDCLVaporNext5From(boolean splitOn,boolean solved,float x5,float computed) { return (splitOn&&solved) ? kSmmDCVaporAdventures*max(0.0,x5) : computed;}
float smmDCLVaporNext5Now(float computed) { SmmDCSplitState st=smmDCLSplitStateNow();return smmDCLVaporNext5From(smmDCLSplitOn(),st.ok,st.x5,computed);}

// Runtime deferred vapor valuation of remaining piles/veins/rooms.
float smmDCLDeferredVaporValueNow(SmmDCLPile [int] piles, int pileStartIdx, string [int] veins, int veinStartIdx,
		int capRemaining, int otherCapRemaining, float stopFloor, float fallbackTurnVal, float [string] shortDistByKey) {
	if (capRemaining <= 0) return 0.0;
	SmmDCSplitState st = smmDCLSplitStateNow();
	if (smmDCLSplitOn() && st.ok) return smmDCLVaporNext5From(true, true, st.x5, 0.0);
	float [int] veinVals;
	SmmDCLMapRow [string] rows = smmDCLHasLiveMap() ? smmDCLMapRows() : smmDCLMapCache;
	for (int v = max(0, veinStartIdx); v < count(veins); v++) {
		string pos = veins[v];
		float vv = 0.0;
		if ((rows contains pos) && rows[pos].element != "") {
			float gv = smmDCLGemValue(rows[pos].element);
			if (gv > 0.0) vv = smmDCLVeinValue(kSmmDCSVeinGems, gv);
		}
		veinVals[count(veinVals)] = vv;
	}
	float [int] roomVals;
	int [int] roomCaps;
	if (otherCapRemaining > 0) {
		smmDCLPool();
		SmmDCLRoom [int] rooms = smmDCLExecutableRooms();
		float [string] bestByPlace;
		int [string] remByPlace;
		foreach i, room in rooms {
			if (!smmDCLElementOk(room.element)) continue;
			string place = smmDCLPlaceKey(smmDCLPlace(room.name));
			if (place == "") continue;
			if (room.element != "physical" && smmDCLNoHot) continue;
			int rem = max(0, smmDCLRoomCapOf(room) - smmDGet("_smm.daily.crimboFights." + place).to_int());
			if (rem <= 0) continue;
			float v = smmDCLValueOf(room);
			if (v < stopFloor) continue;
			if (!(bestByPlace contains place) || v > bestByPlace[place]) {
				bestByPlace[place] = v;
				remByPlace[place] = rem;
			}
		}
		int rIdx = 0;
		foreach place, bv in bestByPlace {
			roomVals[rIdx] = bv;
			roomCaps[rIdx] = remByPlace[place];
			rIdx += 1;
		}
	}
	return smmDCLDeferredVaporValueAll(piles, pileStartIdx, veinVals, 0, roomVals, roomCaps,
		capRemaining, otherCapRemaining, stopFloor, fallbackTurnVal, shortDistByKey, smmDGet(kSmmDCLGiantKey) == "true");
}

SmmDCLPile [int] smmDCLJointPilesAllNow(int oC,int sB0,SmmDCLPile [int] bP){
SmmDCLPile [int] ps=smmDCLWithPotionDuePilesNow(bP,false,max(1,sB0));if (!smmDCLSplitOn()||count(ps)==0) return ps;
string [int] lV;if (smmDCLHasLiveMap()) lV=smmDCLExecutableVeins();
string [int] vE;float [string] a;int [string] n;float [string] r;SmmDCLRoomCand [int] rC;int [string] pR;
smmDCLCollectJointInputsNow(true,ps,lV,vE,a,n,r,rC,pR);
return smmDCLJointPilesFrom(ps,vE,a,n,r,rC,pR,true,oC,smmDCLSplitSwapNow());
}
SmmDCLPile [int] smmDCLJointPilesNow(int oC,int sB0,SmmDCLPile [int] allOut){
SmmDCLPile [int] bs=smmDCLExecutablePiles();clear(allOut);
if (!smmDCLSplitOn()){foreach i,p in bs allOut[i]=p;return bs;}
boolean [string] ordP;foreach i,p in bs ordP[p.pos]=true;
SmmDCLPile [int] out;foreach i,p in smmDCLJointPilesAllNow(oC,sB0,bs){allOut[i]=p;if (ordP contains p.pos) out[count(out)]=p;}
return out;
}
float [int] smmDCLRankPilesNow(SmmDCLPile [int] ps,int mT,int oC,float oRf,boolean aSw){
string [int] lV;if (smmDCLHasLiveMap()) lV=smmDCLExecutableVeins();float [int] pv;boolean [int] pg;float [int] vv;float [int] rv;int [int] rcp;float [int] uB;
smmDCLJointRunNow(smmDCLSplitOn(),ps,lV,oC,-1000000000.0,oRf,aSw,pv,pg,vv,rv,rcp,uB);return smmDCSRankedFrom(pv,pg,vv,rv,rcp,mT,oC);
}
float smmDCLPlanObjForPilesNow(SmmDCLPile [int] ps, int hT, float voa, float extras, float ticket, float eM, float [int] rkOut, int [int] capOut, float [int] lamOut) {
	string [int] veins;
	if (smmDCLHasLiveMap()) veins = smmDCLExecutableVeins();
	string [int] elems = smmDCLVeinElemsFrom(veins);
	boolean [string] want;
	foreach i, e in elems if (e != "") want[e] = true;
	foreach i, p in ps if (smmDCLElementGem(p.element) != "") want[p.element] = true;
	float [string] ask; int [string] need; float [string] repl; int [string, int] segCap; float [string, int] segVal;
	smmDCLGemInputsNow(want, ask, need, repl, segCap, segVal, false);
	int otherCap = smmDCLOtherBudget(max(0, hT), smmDCTurns(), smmDCLSpent(), smmDCLPileSpent());
	float [int] noRV; int [int] noRC; SmmDCLRoomCand [int] rC; int [string] pR;
	smmDCLRoomCandidatesNow(smmDCLSplitOn(), ask, need, repl, rC, pR);
	lamOut[0] = smmDCLPlanBestCapRoomsFrom(ps, elems, ask, need, repl, segCap, segVal, noRV, noRC, rC, pR, max(0, hT), otherCap, eM, max(0, hT), voa, extras, ticket, rkOut, capOut);
	return smmDCSTurnSplitFrom(rkOut, max(0, hT), voa, extras, ticket).objective;
}
float smmDCLSplitObjNow(SmmDCLPile [int] ps,int mT,int oC,SmmDCLOutside o,float oRf,float eM,boolean aSw){
if (smmDSetting("crimboApprovedSinks") != "") {
	float [int] dRk; int [int] dCap; float [int] dLam;
	return smmDCLPlanObjForPilesNow(ps, mT, o.voa, o.extras, o.ticket, eM, dRk, dCap, dLam);
}
return smmDCSTurnSplitFrom(smmDCSRankedAtLeastFrom(smmDCLRankPilesNow(ps,mT,oC,oRf,aSw),eM),mT,o.voa,o.extras,o.ticket).objective;
}
float [int] smmDCLRankedValuesNow(int mT,SmmDCLOutside o,float oRef,float eM,boolean aSw){
smmDCLPotCost=0;
SmmDCLPile [int] ps=smmDCLExecutablePiles();int oC=smmDCLOtherBudget(max(0,mT),smmDCTurns(),smmDCLSpent(),smmDCLPileSpent());
if (smmDCLSwitch(kSmmDCSwitchResistBoost)&&smmDCLHasLiveMap()&&mT>0){
SmmDCLPile [int] dP;smmDCLRankedPotionElemsNow(false,dP,mT,ps,o,oRef,eM,aSw,true);
boolean [string] sn;foreach i,p in ps sn[p.pos]=true;foreach i,p in dP if (!(sn contains p.pos)){ps[count(ps)]=p;sn[p.pos]=true;}
}
return smmDCLRankPilesNow(ps,mT,oC,oRef,aSw);
}
SmmDCSplit smmDCLHorizonSplitNow(int hT,SmmDCLOutside o,float oR,float eM,float [int] rkO,boolean [int] swO){
float [int] r0=smmDCSRankedAtLeastFrom(smmDCLRankedValuesNow(hT,o,oR,eM,false),eM);int c0=smmDCLPotCost;
float [int] r1=smmDCSRankedAtLeastFrom(smmDCLRankedValuesNow(hT,o,oR,eM,true),eM);int c1=smmDCLPotCost;
SmmDCSplit s0=smmDCSTurnSplitFrom(r0,hT,o.voa,o.extras,o.ticket);s0.objective-=c0;
SmmDCSplit s1=smmDCSTurnSplitFrom(r1,hT,o.voa,o.extras,o.ticket);s1.objective-=c1;
boolean u=s1.objective>s0.objective+0.0001;swO[0]=u;clear(rkO);if (u) foreach i,v in r1 rkO[i]=v;else foreach i,v in r0 rkO[i]=v;
return u ? s1 : s0;
}
SmmDCSplit smmDCLPlanHorizonNow(int hT, SmmDCLOutside o, float oR, float eM, float [int] rkOut, int [int] capOut, float [int] lamOut) {
	smmDCLPotCost = 0;
	float [string] unusedGemValues;
	SmmDCLPile [int] ps = smmDCLRawExecutablePiles(unusedGemValues);
	if (smmDCLSwitch(kSmmDCSwitchResistBoost) && smmDCLHasLiveMap() && hT > 0) {
		SmmDCLPile [int] dP;
		smmDCLRankedPotionElemsNow(false, dP, hT, ps, o, oR, eM, false, true);
		boolean [string] sn; foreach i, p in ps sn[p.pos] = true;
		foreach i, p in dP if (!(sn contains p.pos)) { ps[count(ps)] = p; sn[p.pos] = true; }
	}
	int potC = smmDCLPotCost;
	smmDCLPlanObjForPilesNow(ps, hT, o.voa, o.extras, o.ticket, eM, rkOut, capOut, lamOut);
	SmmDCSplit s = smmDCSTurnSplitFrom(rkOut, max(0, hT), o.voa, o.extras, o.ticket);
	s.objective -= potC;
	return s;
}
SmmDCSplit smmDCLSolveSplitNow(string task,string ph,int turns){
string ep=smmDEpoch();clear(smmDCLHaircutFrozen);smmDCLHaircutLoaded=true;int t=max(0,turns);
if (current_round()==0&&!handling_choice()) smmDCLRefreshMap(false);
if (smmDCLSwitch(kSmmDCSwitchResistBoost)) smmDCLDeferSeenShortNow();
SmmDCLOutside o=smmDCLOutsideNow();float eM=smmDCSExplicitMinFrom(smmDGet("smm.daily.crimboStopValue"));float oR=(o.paid&&o.ticket<=0.0)?o.voa:0.0;
SmmDCSplit s;float [int] rk;boolean [int] sw;float [int] uR;boolean uS=false;float x=0.0;float x5=0.0;
float lambda = kSmmDCSPlanCautious; int planCap = 0;
smmDCLSolvingSplit=true;
try {
if (smmDSetting("crimboApprovedSinks") != "") {
	int [int] capO; float [int] lamO; int [int] uCap; float [int] uLam;
	s = smmDCLPlanHorizonNow(t, o, oR, eM, rk, capO, lamO);
	lambda = lamO[0]; planCap = capO[0];
	x = smmDCSHorizonExtraFrom(s.objective, smmDCLPlanHorizonNow(t + 1, o, oR, eM, uR, uCap, uLam).objective, 1);
	x5 = smmDCSHorizonExtraFrom(s.objective, smmDCLPlanHorizonNow(t + kSmmDCVaporAdventures, o, oR, eM, uR, uCap, uLam).objective, kSmmDCVaporAdventures);
} else {
	s=smmDCLHorizonSplitNow(t,o,oR,eM,rk,sw);uS=sw[0];
	x=smmDCSHorizonExtraFrom(s.objective,smmDCLHorizonSplitNow(t+1,o,oR,eM,uR,sw).objective,1);
	x5=smmDCSHorizonExtraFrom(s.objective,smmDCLHorizonSplitNow(t+kSmmDCVaporAdventures,o,oR,eM,uR,sw).objective,kSmmDCVaporAdventures);
}
} finally { smmDCLSolvingSplit=false; }
if (ph=="labyrinth"){string [int] b=split_string(smmDGet(kSmmDCLSplitWorkerBaseKey),"\\|");if (count(b)!=2||b[0]!=ep) smmDSet(kSmmDCLSplitWorkerBaseKey,ep+"|"+max(0,smmDGet("_smm.daily.garboWorkerTurns").to_int()));}
smmDSet(kSmmDCLSplitKey,smmDCSFormatSplit(ep,ph,s,x,x5,smmDCLSpent(),smmDCSTiesFrom(rk,s.k,s.outside)));
smmDSet(kSmmDCLSplitSwapKey,smmDCLSplitIdNow()+"|"+(uS?"1":"0"));smmDCLPileTurnsCache=-1;smmDCLHaircutPersist();
smmDSet(kSmmDCLPlanKey,smmDCSFormatPlanFrom(smmDCLSplitIdNow(),lambda,planCap));
smmDLog(task,"NOTE","turn split ("+ph+"): T="+s.turns+" k="+s.k+" O="+round(s.outside)+" plan="+(smmDCSPlanCautiousFrom(lambda)?"cautious":to_string(round(lambda)))+" X="+round(x)+" X5="+round(x5)+" VOA="+round(o.voa)+" ticket="+round(o.ticket)+" extras="+round(o.extras)+" obj="+round(s.objective)+" n="+count(rk)+(s.k>0&&count(rk)>0?" top="+round(rk[0]):"")+smmDCSSplitBoneLogFrom(smmDCLPileSupplyNow(),s,smmDCSGarboNow,smmDCLGarboBonesNow()));
if (smmDCSFloorOverrideFrom(true,true,s.outside,smmDGet("smm.daily.crimboStopValue"),round(o.voa))) smmDLog(task,"NOTE","crimboStopValue "+smmDGet("smm.daily.crimboStopValue")+" overrides O "+round(s.outside));
return s;
}
boolean smmDCLDeferredVaporExhaustionAllowed(boolean vaporRetried, boolean bounded, int usableLabTurns) {
	return !vaporRetried && !bounded && usableLabTurns > 0;
}
int smmDCLTryVaporStepNow(string ep,SmmDCLPile [int] ps,int pI,string [int] vs,int vI,float fl,boolean nO){
int uT=smmDCLDeferredVaporUsableTurnsNow();int oCR=min(uT,max(0,smmDCTurns() - max(0,smmDCLSpent() - smmDCLPileSpent())));
if (uT<=0||(nO&&oCR<=0)||!smmDCVaporDeferredPendingNow(ep)) return 0;
float n5=smmDCLDeferredVaporValueNow(ps,pI,vs,vI,uT,oCR,fl,smmDCEffectiveTurnValue().to_float(),smmDCLPileShort);
return (n5>0.0&&smmDCVaporRetryDeferred(n5))?2:1;
}
int smmDCLBaseStop=-1;
boolean smmDCLRoomRefreshAfterFightFrom(boolean nhC,boolean ivC,boolean ndD,float v0,float v1,boolean capH,boolean budZ){return nhC||ivC||ndD||v1<v0 - 0.5||v1>v0+0.5||capH||budZ;}
boolean smmDCLCanRetryOtherVaporNow(string ep){return smmDCLDeferredVaporUsableTurnsNow()>0&&smmDCTurns()>max(0,smmDCLSpent() - smmDCLPileSpent())&&smmDCVaporDeferredPendingNow(ep);}
int smmDCLRefreshSplitNow(string task,boolean bnd,int sAt,int bT){
if (!smmDCLSplitOn()) return sAt;SmmDCSplitState st=smmDCLSplitStateNow();if (!st.ok) return sAt;
int bSt=(bnd&&smmDCLBaseStop>=0)?smmDCLBaseStop:sAt;
int remT=smmDCSRemTurnsFrom(st.turns,st.spentAtSolve,smmDCLSpent(),bT);
int avC=bnd ? smmDCLSpendDownBudget(my_adventures(),bSt,smmDCLCapNow(),smmDCLSpent()) : min(max(0,my_adventures()),max(0,smmDCLCapNow() - smmDCLSpent()));
if (!smmDCSRefreshNeededFrom(remT,bT,avC,!bnd&&smmDCVaporDeferredPendingNow(smmDEpoch()))) return sAt;
SmmDCSplit ns=smmDCLSolveSplitNow(task,st.phase,remT);
return bnd ? smmDCSLabyrinthStopFrom(my_adventures(),bSt,ns.k) : sAt;
}

// Deferred vapor retry on normal target-exhaustion exits at fallback turn value.
boolean smmDCLTryDeferredVaporOnExhaustion(string epoch, boolean bounded, boolean vaporRetried) {
	if (!smmDCLDeferredVaporExhaustionAllowed(vaporRetried, bounded, smmDCLDeferredVaporUsableTurnsNow())
			|| !smmDCVaporDeferredPendingNow(epoch)) return false;
	float fallback5 = smmDCLVaporNext5Now(smmDCLDeferredVaporFallbackValue(smmDCEffectiveTurnValue().to_float()));
	if (fallback5 <= 0.0) return false;
	if (!smmDCVaporRetryDeferred(fallback5)) return false;
	smmDCLRefreshSplitNow("crimbo.labyrinth", bounded, 0, kSmmDCVaporAdventures);
	return true;
}
boolean smmDCLVaporExhaustRestart(string ep, boolean bnd, int sAt) {
	return smmDCLTryDeferredVaporOnExhaustion(ep, bnd, false) && smmDCLSplitOn() && smmDCLActiveStepBudget(bnd, sAt) > 0;
}
int smmDCLPotStepNow(string task,boolean bnd,int [int] sB,int hpF,boolean act,int [int] nP){
if (!smmDCLSwitch(kSmmDCSwitchResistBoost)||!smmDCLHasLiveMap()||(act&&!smmDCLHasActivePotNow())) return 0;
int sp0=smmDCLSpent();string pd0=smmDCLPotionTestsDone();int df0=count(smmDCLDeferredMap());string sk0=smmDGet(kSmmDCLSplitKey);
if (!smmDCLPotionTests(task,bnd,sB[0],hpF,act)) return -1;
boolean prg=smmDCLSpent()>sp0||smmDCLPotionTestsDone()!=pd0||count(smmDCLDeferredMap())!=df0;
if (prg||smmDGet(kSmmDCLSplitKey)!=sk0){sB[0]=smmDCLRefreshSplitNow(task,bnd,sB[0],0);if (smmDCLSplitOn()&&smmDCLActiveStepBudget(bnd,sB[0])>0){nP[0]=smmDCSNoProgressNextFrom(nP[0],prg);return 1;}}
return 0;
}

// v7: classify normalized, sanitized evidence offline. A positive result
// describes one candidate form only. No caller may submit it. No native
// field name has been established for the terminal, so require evidence
// for its field as a separate input rather than guessing word vs code.
int smmDCLSetupOptionFrom(SmmDCLMapRow row, string pos, int choiceId, string title, string form,
		string verifiedInput, boolean fresh, boolean automated) {
	if (!fresh || automated || row.spent || !smmDCPValidPosition(pos) || row.x + "," + row.y != pos || title != row.poiTitle) return 0;
	boolean terminal = choiceId == 1661;
	if (terminal) {
		if (pos != "-9,0" || row.poiKey != "helletype" || title != "The Helletype Terminal"
				|| !create_matcher("^[a-zA-Z][a-zA-Z0-9_]*$", verifiedInput).find()) return 0;
	} else if (choiceId != 1646 || row.poiKey != "hottub" || smmDCLTubEffectName(row.element) == ""
			|| title != "A " + row.element.char_at(0).to_upper_case() + row.element.substring(1) + " Tub") return 0;
	// Deliberately narrow fixture format: single POST, enabled controls only.
	string pattern = "^<form action=\"choice\\.php\" method=\"post\">\\s*"
		+ "<input type=\"hidden\" name=\"whichchoice\" value=\"" + choiceId + "\">\\s*"
		+ "<input type=\"hidden\" name=\"option\" value=\"([1-9][0-9]?)\">\\s*"
		+ (terminal ? "<input type=\"text\" name=\"" + verifiedInput + "\">\\s*" : "")
		+ "<input type=\"submit\" value=\"" + (terminal ? "Press Enter" : "Why not!") + " \\(1 Adventure\\)\">\\s*</form>$";
	matcher m = create_matcher(pattern, form);
	return m.find() ? m.group(1).to_int() : 0;
}

// Both the old day:ascension:player and the day:player format consume
// one attempt across ascensions. Unknown nonempty markers fail closed.
boolean smmDCLTerminalHeld(string marker, string day, string player) {
	if (marker == "") return false;
	matcher m = create_matcher("^([0-9]{8}):(?:[0-9]+:)?([0-9]+)$", marker);
	return !m.find() || (m.group(1) == day && m.group(2) == player);
}

boolean [string] smmDCLSetupBlockedNow() {
	boolean [string] blocked;
	foreach name in $strings[Waters of Cocytus, Waters of Acheron, Waters of Pyriphlegethon, Waters of Lethe, Waters of Styx, Hot Stuff, Enigmaphobia, Cool Puzz] {
		effect ef = name.to_effect();
		if (ef == $effect[none] || ef.to_string() != name || have_effect(ef) > 0) blocked[name] = true;
	}
	return blocked;
}

// The ordinary, split and overdrunk paths all end here. There is no setup
// request, choice submission, outfit change, or speculative pile retry.
// Limit the cost of scanning the map to one example per element per run.
void smmDCLReportShortPile(string task, string elem, string triggerPos, int need, int haveBefore,
		SmmDCLPile [int] piles, float turnFloor, int budget) {
	boolean baths = smmDSettingBool("crimboTubs");
	boolean terminal = smmDSettingBool("crimboHelletype") && !smmDCLTerminalHeld(smmDGet(kSmmDCLHelletypeKey), smmGameDate(), my_id());
	if ((!baths && !terminal) || !smmDCLMapLoaded || need <= haveBefore || budget < 2 || (smmDCLSetupReported contains elem)) return;
	smmDCLSetupReported[elem] = true;
	int [string] needs;
	int [string] dressed;
	foreach i, p in piles {
		if (p.giant || smmDCPNeed(p.pos) <= 0) continue;
		needs[p.pos] = smmDCPNeed(p.pos);
		if (!(dressed contains p.element)) dressed[p.element] = numeric_modifier(p.element + " Resistance").to_int();
	}
	needs[triggerPos] = need;
	dressed[elem] = haveBefore;
	// Current outfit already includes free buffs. Reserve one further
	// alternative turn as a sensitivity margin for the single daily word.
	SmmDCLTubPlan plan = smmDCLChooseTubFrom(smmDCLMapCache, piles, needs, dressed, smmDCLFeelPeacefulReady() ? 2 : 0,
		turnFloor, budget, smmDCLInvalidSet(), smmDCLSetupBlockedNow(), baths, terminal, turnFloor);
	string result = plan.pos == "" ? "no supported improvement" : plan.effectName + " at " + plan.pos
		+ (plan.isHelletype ? " (" + plan.helletypeCmd + ", one extra turn reserved)" : "") + ", "
		+ plan.unlockedPiles + " piles, estimated net +" + round(plan.netGain);
	smmDLog(task, "NOTE", "resistance setup (report only, current outfit): " + triggerPos + " " + elem + " " + haveBefore + "/" + need + ", " + result);
}

void smmDCLRunCore(string task, boolean bounded, int stopAt) {
	string macro = smmDCLMacro();
	if (!smmDCLMacroOk(macro)) {
		smmDCLStop("smm.daily.crimboMacro uses an item or has an abort line", true);
		return;
	}
	if (current_round() != 0 || handling_choice()) {
		smmDCLStop("a fight or choice was already open", true);
		return;
	}
	if (smmDCapacityLocked()) {
		smmDCLStop("temporary liver-capacity gear / Stooper lock active before overdrink", true);
		return;
	}
	familiar prevFam = my_familiar();
	item prevFamEq = familiar_equipped_equipment(prevFam);
	boolean checkpointOk = cli_execute("checkpoint");
	if (!checkpointOk) {
		smmDCLStop("could not save checkpoint outfit before " + task, true);
		return;
	}
	string [string] batchDeferred;
	try {
	string epoch = smmDEpoch();
	smmDCLRefreshMap(false);
	smmDSet("_smm.daily.crimboRested", get_property("timesRested"));
	smmDCLRunReset(); // #392 2.3: this run's visits and unknowns
	smmDCLUnknownSeenHold(); // plan v5 1.13: written once, when the run ends
	if (smmDCLHasLiveMap()) smmDCLPeSearchNow(task, bounded); // plan v5 Definitions, P(e) (a); a spend-down takes the store's newer asks first (#766)
	smmDCLLabReportsNow(task, !bounded); // plan v5: Giant Vein order every run; the vein-yield and looter-rank lines on unbounded runs
	if (smmDCLSwitch(kSmmDCSwitchResistBoost)) smmDCLDeferSeenShortNow();
	// gem piles and the Giant Vein first, worth-most first, while each beats a
	// turn (#374); the live map only
	int pileFloor = smmDCLFloorIntNow();
	int hpFloor = smmDSettingInt("crimboHpFloor");
	clear(smmDCLPileShort);
	int [string] shortHaveByKey;
	int [string] shortCapByKey;
	smmDCLGiantMisses = 0;
	SmmDCLUnknownEntry [string] unknownsBefore = smmDCLUnknownMap();
	int curRev = smmDCLMapRevNow();
	boolean usingLiveMap = smmDCLHasLiveMap();
	boolean hasSinks = smmDSetting("crimboApprovedSinks") != "";
	boolean unifiedMode = usingLiveMap && smmDCLSplitOn() && hasSinks;
	boolean vaporRetried = false;
	boolean capRefresh = smmDCLSwitch(kSmmDCSwitchResistBoost) && usingLiveMap;
	int pileRounds = 0;
	boolean [string] triedPiles;boolean [string] failedVeins;int noProg=0;
	boolean veinFloorHeld=false; // plan v5 2.2: the value floor kept veins unmined in the last vein pass
	while (noProg<10){
	int spentPass=smmDCLSpent();int turnsPass=my_turncount();boolean restartFromPiles=false;int pileNoProg=0;
	if (unifiedMode) {
		boolean rebuildActions = true;
		int actionRounds = 0;
		while (rebuildActions && pileNoProg < 10 && actionRounds < 40) {
		rebuildActions = false;
		actionRounds += 1;
		if (actionRounds >= 20) capRefresh = false;
		int actSpent0 = smmDCLSpent(); int actTurns0 = my_turncount(); int actTried0 = count(triedPiles) + count(failedVeins);
		int [int] sBx={0:stopAt},npB={0:pileNoProg};int pSt=smmDCLPotStepNow(task,bounded,sBx,hpFloor,true,npB);stopAt=sBx[0];pileNoProg=npB[0];if (pSt<0) return;if (pSt>0){rebuildActions=true;continue;}
		float uFloor = smmDCLFloorNow(); float tieTop = floor(uFloor) + 1.0;
		int pileTieLimit = smmDCLTieLimitNow(); int pileTies = smmDCLTiesUsedNow();
		boolean [string] taintedElem;
		SmmDCLAction [int] actions = smmDCLUnifiedActionsNow(bounded, stopAt, uFloor);
		SmmDCLPile [int] worthCheck;
		foreach ai, act in actions if (!act.isVein) worthCheck[count(worthCheck)] = act.pile;
		smmDCLPileTurnsCache = smmDCLWorthPiles(worthCheck, uFloor);
		foreach ai, act in actions {
			smmDRequireEpoch(epoch);
			if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) { smmDCLStop("within rollover buffer", false); return; }
			if (smmDNBIsNoBarfNow()) smmDNBMaybeClaimVoteFreeFight(task);
			if (act.value < uFloor) break;
			if (taintedElem contains act.element) continue;
			boolean atTie = pileTieLimit >= 0 && act.value < tieTop;
			if (atTie && pileTies >= pileTieLimit) break;
			if (act.isVein) {
				if (failedVeins contains act.pos) continue;
				if (smmDCLActiveOtherBudget(bounded, stopAt) <= 0 && current_round() == 0 && !handling_choice()) {
					int usableLabTurns = smmDCLDeferredVaporUsableTurnsNow();
					int otherCapRem = min(usableLabTurns, max(0, smmDCTurns() - max(0, smmDCLSpent() - smmDCLPileSpent())));
					if (!vaporRetried && !bounded && usableLabTurns > 0 && otherCapRem > 0 && smmDCVaporDeferredPendingNow(epoch)) {
						vaporRetried = true; SmmDCLPile [int] noPiles; string [int] noVeins;
						float next5Val = smmDCLDeferredVaporValueNow(noPiles, 0, noVeins, 0, usableLabTurns, otherCapRem, uFloor, smmDCEffectiveTurnValue().to_float(), smmDCLPileShort);
						if (next5Val > 0.0 && smmDCVaporRetryDeferred(next5Val)) { stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, kSmmDCVaporAdventures); rebuildActions = true; break; }
					}
				}
				if (current_round() != 0 || handling_choice()) { smmDCLStop("unexpected fight or choice before vein " + act.pos, true); return; }
				if (smmDCLActiveOtherBudget(bounded, stopAt) <= 0) {
					if (actionRounds < 20 && (smmDCLSpent() > actSpent0 || my_turncount() > actTurns0)) { if (count(batchDeferred) > 0) { smmDCLDeferBatch(batchDeferred); clear(batchDeferred); } rebuildActions = true; break; }
					taintedElem[act.element] = true; continue;
				}
				int turnsBeforeVein = my_turncount();
				boolean mined = smmDCLMine(act.pos, act.value, kSmmDCSVeinGems);
				smmDCLInvalidatePos(act.pos);
				if (!mined) failedVeins[act.pos] = true;
				if (atTie && my_turncount() > turnsBeforeVein) { smmDCLNoteTieTurn(); pileTies = smmDCLTiesUsedNow(); }
				if (current_round() != 0 || handling_choice()) { smmDCLStop("leaving the vein at " + act.pos + " left a fight or choice open", true); return; }
				if (smmDGet(kSmmDCLStopKey) != "") return; // plan v5 1.13: the zero-turn ceiling
				if (!mined) {
					if (actionRounds < 20) { if (count(batchDeferred) > 0) { smmDCLDeferBatch(batchDeferred); clear(batchDeferred); } stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, 0); rebuildActions = true; break; }
					taintedElem[act.element] = true;
				}
				continue;
			}
			SmmDCLPile pile = act.pile;
			if (triedPiles contains pile.pos) continue;
			if (capRefresh && smmDCSRefreshDueFrom(smmDCLRunPileVisits, smmDCLRunVisitsAtRefresh, 50) && current_round() == 0 && !handling_choice()) {
				smmDCLRunVisitsAtRefresh = smmDCLRunPileVisits;
				if (count(batchDeferred) > 0) { smmDCLDeferBatch(batchDeferred); clear(batchDeferred); }
				boolean refreshed = smmDCLRefreshMap(false);
				int newSpent = max(0, smmDGet("_smm.crimbo.mapNewSpent").to_int());
				smmDLog(task, "NOTE", "map refresh after " + smmDCLRunPileVisits + " pile visits: " + (refreshed ? newSpent + " newly spent" : "failed")
					+ (refreshed && newSpent > 0 ? "; rebuilding the action list without this run's " + count(smmDCLRunVisited) + " visits" : ""));
				if (refreshed && newSpent > 0) { stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, 0); rebuildActions = true; break; }
			}
			int preAttemptBudget = smmDCLActiveStepBudget(bounded, stopAt);
			if (preAttemptBudget <= 0) {
				int usableLabTurns = smmDCLDeferredVaporUsableTurnsNow();
				if (!vaporRetried && !bounded && usableLabTurns > 0 && smmDCVaporDeferredPendingNow(epoch)) {
					vaporRetried = true;
					int otherCapRem = min(usableLabTurns, max(0, smmDCTurns() - max(0, smmDCLSpent() - smmDCLPileSpent())));
					float next5Val = smmDCLDeferredVaporValueNow(worthCheck, 0, smmDCLExecutableVeins(), 0, usableLabTurns, otherCapRem, uFloor, smmDCEffectiveTurnValue().to_float(), smmDCLPileShort);
					if (next5Val > 0.0 && smmDCVaporRetryDeferred(next5Val)) { stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, kSmmDCVaporAdventures); rebuildActions = true; break; }
				}
				if (preAttemptBudget <= 0) break;
			}
			if (pile.giant && smmDGet(kSmmDCLGiantKey) == "true") continue;
			triedPiles[pile.pos] = true;
			string shortKey = (pile.giant ? "giant:" : "") + pile.element;
			int listNeed = pile.giant ? 0 : smmDCPNeed(pile.pos); // #432: the same #411 guards as the default loop
			if (listNeed <= 0 && (smmDCLPileShort contains shortKey) && pile.distance >= smmDCLPileShort[shortKey]) {
				int refHave = (shortHaveByKey contains shortKey) ? shortHaveByKey[shortKey] : numeric_modifier(pile.element + " Resistance").to_int();
				if (!(shortCapByKey contains shortKey)) shortCapByKey[shortKey] = smmDCLResCapabilityScore(pile.element);
				batchDeferred[pile.pos] = smmDCLFormatShortDefer(pile.element, refHave, shortCapByKey[shortKey]);
				if (actionRounds < 20) { smmDCLDeferBatch(batchDeferred); clear(batchDeferred); stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, 0); rebuildActions = true; break; }
				taintedElem[act.element] = true; continue;
			}
			if (!pile.giant && !smmDCLDress("pile", pile.element)) { if (!smmDCLCheckNoRestSpent("pile dress")) return; smmDLog(task, "NOTE", "the " + pile.element + " resistance maximize failed; picking up anyway"); }
			if (!smmDCLCheckNoRestSpent("pile dress")) return;
			int dressedRes = numeric_modifier(pile.element + " Resistance").to_int();
			if (!pile.giant && smmDCLListedShort(listNeed, dressedRes, smmDCLFeelPeacefulReady())) {
				smmDCLReportShortPile(task, pile.element, pile.pos, listNeed, dressedRes, worthCheck, uFloor, preAttemptBudget);
			}
			if (smmDCLListedShort(listNeed, dressedRes, smmDCLFeelPeacefulReady())) { // #411/#432: no visit, the page would only say no
				batchDeferred[pile.pos] = smmDCLFormatResDefer(pile.element, listNeed, dressedRes, smmDCLResCapabilityScore(pile.element));
				if (actionRounds < 20) { smmDCLDeferBatch(batchDeferred); clear(batchDeferred); stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, 0); rebuildActions = true; break; }
				continue; // per pile: another pile of this element may list a lower need
			}
			if (have_effect($effect[Beaten Up]) > 0) { smmDCLStop("Beaten Up before a gem pile", true); return; }
			if (my_maxhp() < hpFloor) {
				smmDCLDeferPos(pile.pos, smmDCLFormatHpDefer(hpFloor, my_maxhp(), smmDCLHpCapabilityScore()));
				smmDLog(task, "NOTE", "deferred " + pile.pos + ": max HP " + my_maxhp() + " under crimboHpFloor " + hpFloor);
				if (actionRounds < 20) { if (count(batchDeferred) > 0) { smmDCLDeferBatch(batchDeferred); clear(batchDeferred); } stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, 0); rebuildActions = true; break; }
				taintedElem[act.element] = true; continue;
			}
			if (my_hp() < min(my_maxhp(), hpFloor * 2) && !smmSpendRestoreOwnedHP(min(my_maxhp(), hpFloor * 2))) { smmDCLStop("HP recovery before a gem pile failed (" + my_hp() + " HP)", true); return; }
			if (!smmDCLCheckNoRestSpent("pile HP restore")) return;
			if ((unknownsBefore contains pile.pos) && smmDCLShouldConsumeUnknownRetry(true, unknownsBefore[pile.pos], curRev, true)) smmDCLMarkUnknownRetried(pile.pos);
			int turnsBeforePile = my_turncount(); int haveBeforePile = numeric_modifier(pile.element + " Resistance").to_int();
			string outcome = smmDCLPickPileOutcome(pile, hpFloor);
			int pileTurnsUsed = max(0, my_turncount() - turnsBeforePile);
			if (atTie && pileTurnsUsed > 0) { smmDCLNoteTieTurn(); pileTies = smmDCLTiesUsedNow(); }
			if (!smmDCLCheckNoRestSpent("pile pickup")) return;
			if (current_round() != 0 || handling_choice()) { smmDCLStop("leaving the pile at " + pile.pos + " left a fight or choice open", true); return; }
			if (have_effect($effect[Beaten Up]) > 0 || my_hp() < hpFloor) { smmDCLStop("a gem pile left " + my_hp() + " HP" + (have_effect($effect[Beaten Up]) > 0 ? " and Beaten Up" : ""), true); return; }
			if (outcome == "resistance_short") { shortHaveByKey[shortKey] = haveBeforePile; shortCapByKey[shortKey] = smmDCLResCapabilityScore(pile.element); }
			if (smmDGet(kSmmDCLStopKey) != "") return;
			boolean collectedNow = outcome == "collected";
			string defReason = (smmDCLDeferredMap() contains pile.pos) ? smmDCLDeferredMap()[pile.pos] : "";
			if (smmDCLCanRetryWithFeelPeaceful(outcome, pile.giant, preAttemptBudget - pileTurnsUsed, my_adventures(), smmDCLDeferredNeed(defReason), haveBeforePile)) {
				boolean castOk = smmDCLCastFeelPeaceful();
				if (!smmDCLCheckNoRestSpent("Feel Peaceful")) return;
				int haveAfterFp = numeric_modifier(pile.element + " Resistance").to_int();
				if (smmDCLFeelPeacefulIncreased(castOk, haveBeforePile, haveAfterFp)) {
					smmDCLClearDeferred(pile.pos); remove smmDCLPileShort[shortKey]; remove shortHaveByKey[shortKey]; remove shortCapByKey[shortKey];
					int turnsBeforeRetry = my_turncount();
					string retryOut = smmDCLPickPileOutcome(pile, hpFloor);
					if (atTie && my_turncount() > turnsBeforeRetry) { smmDCLNoteTieTurn(); pileTies = smmDCLTiesUsedNow(); }
					if (!smmDCLCheckNoRestSpent("Feel Peaceful pile retry")) return;
					if (current_round() != 0 || handling_choice()) { smmDCLStop("leaving the pile at " + pile.pos + " left a fight or choice open", true); return; }
					if (have_effect($effect[Beaten Up]) > 0 || my_hp() < hpFloor) { smmDCLStop("a gem pile left " + my_hp() + " HP" + (have_effect($effect[Beaten Up]) > 0 ? " and Beaten Up" : ""), true); return; }
					if (retryOut == "resistance_short") { shortHaveByKey[shortKey] = haveAfterFp; shortCapByKey[shortKey] = smmDCLResCapabilityScore(pile.element); }
					if (smmDGet(kSmmDCLStopKey) != "") return; // plan v5 1.13: the zero-turn ceiling
					if (retryOut == "collected") collectedNow = true;
				}
			}
			if (!collectedNow && outcome == "resistance_short" && !pile.giant) {
				int tubNeed = smmDCLDeferredNeed(defReason);
				int tubHave = numeric_modifier(pile.element + " Resistance").to_int();
				if (tubNeed > tubHave) {
					smmDCLReportShortPile(task, pile.element, pile.pos, tubNeed, tubHave, worthCheck, uFloor, smmDCLActiveStepBudget(bounded, stopAt));
				}
			}
			if (!collectedNow) {
				if (actionRounds < 20) { if (count(batchDeferred) > 0) { smmDCLDeferBatch(batchDeferred); clear(batchDeferred); } stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, 0); rebuildActions = true; break; }
				taintedElem[act.element] = true;
			}
		}
		if (count(batchDeferred) > 0) { smmDCLDeferBatch(batchDeferred); clear(batchDeferred); }
		if (rebuildActions) {
			pileNoProg = smmDCSNoProgressNextFrom(pileNoProg, smmDCLSpent() > actSpent0 || my_turncount() > actTurns0 || count(triedPiles) + count(failedVeins) > actTried0);
		} else {
			sBx[0]=stopAt;npB[0]=pileNoProg;pSt=smmDCLPotStepNow(task,bounded,sBx,hpFloor,false,npB);stopAt=sBx[0];pileNoProg=npB[0];if (pSt<0) return;if (pSt>0){rebuildActions=true;continue;}
		}
		}
	} else {
	while (pileNoProg<10){
	int [int] sBx={0:stopAt},npB={0:pileNoProg};int pSt=smmDCLPotStepNow(task,bounded,sBx,hpFloor,true,npB);stopAt=sBx[0];pileNoProg=npB[0];if (pSt<0) return;if (pSt>0) continue;
	int pileTried0=count(triedPiles);int pileSpent0=smmDCLSpent();pileFloor=smmDCLFloorIntNow();
	SmmDCLPile [int] allPiles;SmmDCLPile [int] piles;
	if (smmDCLHasLiveMap()&&smmDCLSplitOn()){piles=smmDCLJointPilesNow(smmDCLActiveOtherBudget(bounded,stopAt),max(1,smmDCLActiveStepBudget(bounded,stopAt)),allPiles);smmDCLPileTurnsCache=smmDCLWorthPiles(allPiles,pileFloor);}
	else{piles=smmDCLExecutablePiles();if (smmDCLHasLiveMap()) smmDCLPileTurnsCache=smmDCLWorthPiles(smmDCLWithPotionDuePilesNow(piles,true),pileFloor);}
	int pileTieLimit=smmDCLTieLimitNow();int pileTies=smmDCLTiesUsedNow();boolean pileChanged=false;boolean vaporRestart=false;boolean rebuildPiles=false;
	foreach i, pile in piles {
		if (triedPiles contains pile.pos) continue;
		smmDRequireEpoch(epoch);
		if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) {
			smmDCLStop("within rollover buffer", false);
			return;
		}
		if (pile.value < pileFloor) break;
		boolean atTie = pileTieLimit >= 0 && pile.value < pileFloor + 1.0;
		if (atTie && pileTies >= pileTieLimit) break;
		if (capRefresh && smmDCSRefreshDueFrom(smmDCLRunPileVisits, smmDCLRunVisitsAtRefresh, 50) && current_round() == 0 && !handling_choice()) {
			smmDCLRunVisitsAtRefresh = smmDCLRunPileVisits;
			if (count(batchDeferred) > 0) { smmDCLDeferBatch(batchDeferred); clear(batchDeferred); }
			boolean refreshed = smmDCLRefreshMap(false);
			int newSpent = max(0, smmDGet("_smm.crimbo.mapNewSpent").to_int());
			smmDLog(task, "NOTE", "map refresh after " + smmDCLRunPileVisits + " pile visits: " + (refreshed ? newSpent + " newly spent" : "failed")
				+ (refreshed && newSpent > 0 ? "; rebuilding the pile list without this run's " + count(smmDCLRunVisited) + " visits" : ""));
			if (refreshed && newSpent > 0) { pileRounds += 1; if (pileRounds >= 20) capRefresh = false; rebuildPiles = true; break; }
		}
		int preAttemptBudget = smmDCLActiveStepBudget(bounded, stopAt);
		if (preAttemptBudget <= 0) {
			int usableLabTurns = smmDCLDeferredVaporUsableTurnsNow();
			if (!vaporRetried && !bounded && usableLabTurns > 0
					&& smmDCVaporDeferredPendingNow(epoch)) {
				vaporRetried = true;
				int otherCapRem = min(usableLabTurns, max(0, smmDCTurns() - max(0, smmDCLSpent() - smmDCLPileSpent())));
				float next5Val = smmDCLDeferredVaporValueNow(piles, i, smmDCLExecutableVeins(), 0,
					usableLabTurns, otherCapRem, pileFloor.to_float(), smmDCEffectiveTurnValue().to_float(), smmDCLPileShort);
				if (next5Val > 0.0 && smmDCVaporRetryDeferred(next5Val)) {
					stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, kSmmDCVaporAdventures);
					if (smmDCLSplitOn()) { vaporRestart = true; break; }
					pileFloor = smmDCLFloorIntNow(); pileTieLimit = smmDCLTieLimitNow(); pileTies = smmDCLTiesUsedNow();
					preAttemptBudget = smmDCLActiveStepBudget(bounded, stopAt);
				}
			}
			if (preAttemptBudget <= 0) break;
		}
		if (pile.giant && smmDGet(kSmmDCLGiantKey) == "true") continue; // once a day
		triedPiles[pile.pos] = true;
		string shortKey = (pile.giant ? "giant:" : "") + pile.element;
		int listNeed = pile.giant ? 0 : smmDCPNeed(pile.pos);
		if (listNeed <= 0 && (smmDCLPileShort contains shortKey) && pile.distance >= smmDCLPileShort[shortKey]) {
			int refHave = (shortHaveByKey contains shortKey) ? shortHaveByKey[shortKey] : numeric_modifier(pile.element + " Resistance").to_int();
			if (!(shortCapByKey contains shortKey)) shortCapByKey[shortKey] = smmDCLResCapabilityScore(pile.element);
			batchDeferred[pile.pos] = smmDCLFormatShortDefer(pile.element, refHave, shortCapByKey[shortKey]);
			pileChanged = true;
			if (smmDCLSplitOn()) break;
			continue;
		}
		// a Giant Vein asks for no resistance ("Take a Bunch", 2026-12-18)
		if (!pile.giant && !smmDCLDress("pile", pile.element)) {
			if (!smmDCLCheckNoRestSpent("pile dress")) return;
			smmDLog(task, "NOTE", "the " + pile.element + " resistance maximize failed; picking up anyway");
		}
		if (!smmDCLCheckNoRestSpent("pile dress")) return;
		int dressedRes = numeric_modifier(pile.element + " Resistance").to_int();
		if (!pile.giant && smmDCLListedShort(listNeed, dressedRes, smmDCLFeelPeacefulReady())) {
			smmDCLReportShortPile(task, pile.element, pile.pos, listNeed, dressedRes, piles, pileFloor.to_float(), preAttemptBudget);
		}
		if (smmDCLListedShort(listNeed, dressedRes, smmDCLFeelPeacefulReady())) { // #411: no visit, the page would only say no
			batchDeferred[pile.pos] = smmDCLFormatResDefer(pile.element, listNeed, dressedRes, smmDCLResCapabilityScore(pile.element));
			pileChanged = true;
			if (smmDCLSplitOn()) break;
			continue;
		}
		if (have_effect($effect[Beaten Up]) > 0) {
			smmDCLStop("Beaten Up before a gem pile", true);
			return;
		}
		if (my_maxhp() < hpFloor) {
			smmDCLDeferPos(pile.pos, smmDCLFormatHpDefer(hpFloor, my_maxhp(), smmDCLHpCapabilityScore()));
			smmDLog(task, "NOTE", "deferred " + pile.pos + ": max HP " + my_maxhp() + " under crimboHpFloor " + hpFloor);
			pileChanged = true;
			if (smmDCLSplitOn()) break;
			continue;
		}
		if (my_hp() < min(my_maxhp(), hpFloor * 2) && !smmSpendRestoreOwnedHP(min(my_maxhp(), hpFloor * 2))) {
			smmDCLStop("HP recovery before a gem pile failed (" + my_hp() + " HP)", true);
			return;
		}
		if (!smmDCLCheckNoRestSpent("pile HP restore")) return;
		if ((unknownsBefore contains pile.pos) && smmDCLShouldConsumeUnknownRetry(true, unknownsBefore[pile.pos], curRev, true)) smmDCLMarkUnknownRetried(pile.pos);
		int turnsBeforePile = my_turncount();
		int haveBeforePile = numeric_modifier(pile.element + " Resistance").to_int();
		int pNeed0 = smmDCLSplitOn() ? smmDCLMuseumNeedNow(pile.element) : 0;
		string outcome = smmDCLPickPileOutcome(pile, hpFloor);
		string finOut = outcome;
		pileChanged = true;
		int pileTurnsUsed = max(0, my_turncount() - turnsBeforePile);
		if (atTie && pileTurnsUsed > 0) {
			smmDCLNoteTieTurn();
			pileTies = smmDCLTiesUsedNow();
		}
		if (!smmDCLCheckNoRestSpent("pile pickup")) return;
		if (current_round() != 0 || handling_choice()) { smmDCLStop("leaving the pile at " + pile.pos + " left a fight or choice open", true); return; }
		if (have_effect($effect[Beaten Up]) > 0 || my_hp() < hpFloor) { smmDCLStop("a gem pile left " + my_hp() + " HP" + (have_effect($effect[Beaten Up]) > 0 ? " and Beaten Up" : ""), true); return; }
		if (outcome == "resistance_short") { shortHaveByKey[shortKey] = haveBeforePile; shortCapByKey[shortKey] = smmDCLResCapabilityScore(pile.element); }
		if (smmDGet(kSmmDCLStopKey) != "") return; // a soft stop (an unwritable log, plan 1.2): no Feel Peaceful retry (#401)
		string defReason = (smmDCLDeferredMap() contains pile.pos) ? smmDCLDeferredMap()[pile.pos] : "";
		if (smmDCLCanRetryWithFeelPeaceful(outcome, pile.giant, preAttemptBudget - pileTurnsUsed, my_adventures(), smmDCLDeferredNeed(defReason), haveBeforePile)) {
			boolean castOk = smmDCLCastFeelPeaceful();
			if (!smmDCLCheckNoRestSpent("Feel Peaceful")) return;
			int haveAfterFp = numeric_modifier(pile.element + " Resistance").to_int();
			if (smmDCLFeelPeacefulIncreased(castOk, haveBeforePile, haveAfterFp)) {
				smmDCLClearDeferred(pile.pos); remove smmDCLPileShort[shortKey]; remove shortHaveByKey[shortKey]; remove shortCapByKey[shortKey];
				int turnsBeforeRetry = my_turncount();
				string retryOut = smmDCLPickPileOutcome(pile, hpFloor);
				finOut = retryOut;
				if (atTie && my_turncount() > turnsBeforeRetry) {
					smmDCLNoteTieTurn();
					pileTies = smmDCLTiesUsedNow();
				}
				if (!smmDCLCheckNoRestSpent("Feel Peaceful pile retry")) return;
				if (current_round() != 0 || handling_choice()) { smmDCLStop("leaving the pile at " + pile.pos + " left a fight or choice open", true); return; }
				if (have_effect($effect[Beaten Up]) > 0 || my_hp() < hpFloor) { smmDCLStop("a gem pile left " + my_hp() + " HP" + (have_effect($effect[Beaten Up]) > 0 ? " and Beaten Up" : ""), true); return; }
				if (retryOut == "resistance_short") { shortHaveByKey[shortKey] = haveAfterFp; shortCapByKey[shortKey] = smmDCLResCapabilityScore(pile.element); }
				if (smmDGet(kSmmDCLStopKey) != "") return; // plan v5 1.13: the zero-turn ceiling
			}
		}
		if (finOut == "resistance_short" && !pile.giant) {
			int tubNeed = smmDCLDeferredNeed(defReason);
			int tubHave = numeric_modifier(pile.element + " Resistance").to_int();
			if (tubNeed > tubHave) {
				smmDCLReportShortPile(task, pile.element, pile.pos, tubNeed, tubHave, piles, pileFloor.to_float(), smmDCLActiveStepBudget(bounded, stopAt));
			}
		}
		if (smmDCLPileRefreshAfterFrom(smmDCLSplitOn(), finOut, pNeed0, smmDCLSplitOn() ? smmDCLMuseumNeedNow(pile.element) : 0)) break;
	}
	if (count(batchDeferred) > 0) { smmDCLDeferBatch(batchDeferred); clear(batchDeferred); }
	if (vaporRestart){pileNoProg=0;continue;}
	if (rebuildPiles){if (smmDCLSplitOn()) stopAt=smmDCLRefreshSplitNow(task,bounded,stopAt,0);pileNoProg=smmDCSNoProgressNextFrom(pileNoProg,smmDCLSpent()>pileSpent0||count(triedPiles)>pileTried0);continue;}
	if (smmDCLSplitOn()&&pileChanged){stopAt=smmDCLRefreshSplitNow(task,bounded,stopAt,0);if (smmDCLActiveStepBudget(bounded,stopAt)>0){pileNoProg=smmDCSNoProgressNextFrom(pileNoProg,smmDCLSpent()>pileSpent0||count(triedPiles)>pileTried0);continue;}}
	sBx[0]=stopAt;npB[0]=pileNoProg;pSt=smmDCLPotStepNow(task,bounded,sBx,hpFloor,false,npB);stopAt=sBx[0];pileNoProg=npB[0];if (pSt<0) return;if (pSt>0) continue;
	if (smmDCLSplitOn()&&!vaporRetried&&!bounded&&smmDCLActiveStepBudget(bounded,stopAt)<=0&&(count(piles)>0||count(allPiles)>0||count(smmDCLWithPotionDuePilesNow(piles,true))>0)&&smmDSecondsToRollover()>=smmDRolloverBufferMinNow()*60){
		int vr=smmDCLTryVaporStepNow(epoch,piles,0,smmDCLExecutableVeins(),0,pileFloor.to_float(),false);if (vr>0) vaporRetried=true;
		if (vr==2){stopAt=smmDCLRefreshSplitNow(task,bounded,stopAt,kSmmDCVaporAdventures);pileNoProg=0;continue;}
	}
	break;
	}
	} // !unifiedMode
	// #392 2.2: a potion for deferred resistance_short piles it repays, then those piles again
	if (smmDCLSwitch(kSmmDCSwitchResistBoost) && usingLiveMap) {
		int boostSpent0 = smmDCLSpent();
		if (!smmDCLResistBoosts(task, bounded, stopAt, hpFloor)) return;
		if (smmDCLSplitOn() && smmDCLSpent() > boostSpent0) stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, 0);
	}
	smmDCLPileTurnsCache = -1; // recount once: the map may have run out of Giant Veins early
	// Restore pre-labyrinth familiar/equipment before veins/fights; stop safely on failure.
	if (current_round() == 0 && !handling_choice() && !smmDCapacityLocked()) {
		if (!smmDCLRestoreFamiliar(prevFam, prevFamEq)) {
			smmDCLStop("could not restore pre-labyrinth familiar " + prevFam + " before veins/fights", true);
			return;
		}
	}
	// then veins (unified from live map cache or manual fallback); preserve
	// manual smm.daily.crimboVeins whenever the live map is authoritative (#370).
	if (!unifiedMode) {
	int veinNoProg = 0;
	while (veinNoProg < 64) {
	string [int] veins = smmDCLExecutableVeins();
	if (count(failedVeins)>0) veins=smmDCSFilterExcludedFrom(veins,failedVeins);
	if (!vaporRetried&&!bounded&&count(veins)>0&&smmDCLActiveOtherBudget(bounded,stopAt)<=0&&current_round()==0&&!handling_choice()){
		smmDRequireEpoch(epoch);if (smmDSecondsToRollover()<smmDRolloverBufferMinNow()*60){if (!usingLiveMap) smmDSet("smm.daily.crimboVeins",smmDCLFormatVeins(veins));smmDCLStop("within rollover buffer",false);return;}
		SmmDCLPile [int] noP;int vr=smmDCLTryVaporStepNow(epoch,noP,0,veins,0,pileFloor.to_float(),true);if (vr>0) vaporRetried=true;
		if (vr==2){stopAt=smmDCLRefreshSplitNow(task,bounded,stopAt,kSmmDCVaporAdventures);pileFloor=smmDCLFloorIntNow();if (smmDCLSplitOn()&&smmDCLHasPilesNow()){restartFromPiles=true;break;}}
	}
	float [string] veinRankedVal;
	// A new sample may change the mean partway through this batch.
	float batchYield = (usingLiveMap && smmDCLSplitOn()) ? kSmmDCSVeinGems : smmDCLVeinYieldGemsNow();
	if (usingLiveMap&&smmDCLSplitOn()){
		int oB=smmDCLActiveOtherBudget(bounded,stopAt);float [int] vV;float [int] rV;int [int] rC;smmDCLJointOtherNow(veins,oB,-1000000000.0,vV,rV,rC);
		foreach vi, vpos in veins if (vV contains vi) veinRankedVal[vpos] = vV[vi];
		float oT=smmDCSOtherThresholdFrom(vV,rV,rC,oB);float vF=max(smmDCLFloorNow(),oT);string [int] rk=smmDCSRankVeinsFrom(veins,vV,vF,false);
		int vS=smmDCSVeinSlotsFrom(vV,rV,rC,oB,oT);if (count(rk)>vS){string [int] kp;foreach r,pos in rk if (r<vS) kp[count(kp)]=pos;rk=kp;}
		smmDLog(task,"NOTE","veins by value: "+count(rk)+"/"+count(veins)+" >= "+round(vF)+(count(rk)>0?" (best "+rk[0]+")":""));smmDCLNoteTailXNow(veins,veinRankedVal);veins=rk;veinFloorHeld=false;
	} else if (usingLiveMap&&smmDSettingBool("crimboVeinFloor")){ // plan v5 2.2 (#471): the split off still mines by value, at or above the turn value
		string [int] vEl=smmDCLVeinElemsFrom(veins);float [string] vAsk;
		foreach vi,e in vEl if (e!=""&&!(vAsk contains e)) vAsk[e]=smmDCLGemRawAskNow(e);
		float vF=smmDCEffectiveTurnValue().to_float();string [int] rk=smmDCLVeinsByValueFrom(veins,vEl,vAsk,vF,veinRankedVal,batchYield);
		smmDLog(task,"NOTE","veins by value: "+count(rk)+"/"+count(veins)+" >= "+round(vF)+(count(rk)>0?" (best "+rk[0]+" at "+round(veinRankedVal[rk[0]])+")":""));smmDCLNoteTailXNow(veins,veinRankedVal);veinFloorHeld=smmDCLVeinFloorHeldFrom(veins,veinRankedVal,vF);veins=rk; // held: a priced vein of this pass under the floor (an unpriced one is only left out)
	}
	string [int] left;
	if (!usingLiveMap&&smmDCLSplitOn()&&smmDCLSplitStateNow().ok&&count(veins)>0){smmDLog(task,"NOTE","turn split: "+count(veins)+" manual vein(s) kept (unranked)");foreach i,pos in veins left[count(left)]=pos;clear(veins);}
	int spentBeforeVeins=smmDCLSpent();boolean vaporGrewVeins=false;boolean veinZeroFail=false;boolean veinRerank=false;
	SmmDCLMapRow [string] veinRows;if (usingLiveMap&&smmDCLSplitOn()) veinRows=smmDCLMapRows();
	foreach i, pos in veins {
		smmDRequireEpoch(epoch);
		if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) {
			foreach j, rest in veins if (j >= i) left[count(left)] = rest;
			if (!usingLiveMap) smmDSet("smm.daily.crimboVeins", smmDCLFormatVeins(left));
			smmDCLStop("within rollover buffer", false);
			return;
		}
		if (smmDCLActiveOtherBudget(bounded, stopAt) <= 0 && current_round() == 0 && !handling_choice()) {
			int usableLabTurns = smmDCLDeferredVaporUsableTurnsNow();
			int otherCapRem = min(usableLabTurns, max(0, smmDCTurns() - max(0, smmDCLSpent() - smmDCLPileSpent())));
			if (!vaporRetried && !bounded && usableLabTurns > 0 && otherCapRem > 0
					&& smmDCVaporDeferredPendingNow(epoch)) {
				vaporRetried = true;
				SmmDCLPile [int] noPiles;
				float next5Val = smmDCLDeferredVaporValueNow(noPiles, 0, veins, i,
					usableLabTurns, otherCapRem, pileFloor.to_float(), smmDCEffectiveTurnValue().to_float(), smmDCLPileShort);
				if (next5Val > 0.0 && smmDCVaporRetryDeferred(next5Val)) {
					stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, kSmmDCVaporAdventures);
					pileFloor = smmDCLFloorIntNow();
					if (usingLiveMap && smmDCLSplitOn()) {
						if (smmDCLHasPilesNow()) restartFromPiles = true;
						else vaporGrewVeins = true;
						break;
					}
				}
			}
		}
		if (smmDCLActiveOtherBudget(bounded, stopAt) <= 0 || current_round() != 0 || handling_choice()) { left[count(left)] = pos; continue; }
		int vNeed0 = (usingLiveMap && smmDCLSplitOn() && (veinRows contains pos)) ? smmDCLMuseumNeedNow(veinRows[pos].element) : 0;
		int t0V = my_turncount(); boolean minedOk = smmDCLMine(pos, (veinRankedVal contains pos) ? veinRankedVal[pos] : -1.0, batchYield);
		if (usingLiveMap) smmDCLInvalidatePos(pos);
		if (!minedOk) failedVeins[pos] = true;
		if (current_round() != 0 || handling_choice()) {
			foreach j, rest in veins if (j > i) left[count(left)] = rest;
			if (!usingLiveMap) smmDSet("smm.daily.crimboVeins", smmDCLFormatVeins(left));
			smmDCLStop("leaving the vein at " + pos + " left a fight or choice open", true);
			return;
		}
		if (smmDGet(kSmmDCLStopKey) != "") { // plan v5 1.13: the zero-turn ceiling
			foreach j, rest in veins if (j > i) left[count(left)] = rest;
			if (!usingLiveMap) smmDSet("smm.daily.crimboVeins", smmDCLFormatVeins(left));
			return;
		}
		if (!minedOk&&my_turncount()==t0V&&usingLiveMap&&smmDCLSplitOn()){veinZeroFail=true;break;}
		if (minedOk&&vNeed0>0){veinRerank=true;break;}
	}
	if (!usingLiveMap) smmDSet("smm.daily.crimboVeins",smmDCLFormatVeins(left));
	if (restartFromPiles) break;
	if (smmDCLSpent()>spentBeforeVeins||veinZeroFail){stopAt=smmDCLRefreshSplitNow(task,bounded,stopAt,0);pileFloor=smmDCLFloorIntNow();}
	if (veinZeroFail||veinRerank){
		if (smmDCLActiveStepBudget(bounded,stopAt)>0&&smmDCLHasPilesNow()){restartFromPiles=true;break;}
		if (smmDCLActiveOtherBudget(bounded,stopAt)>0){veinNoProg=smmDCSNoProgressNextFrom(veinNoProg,smmDCLSpent()>spentBeforeVeins);continue;}
	}
	if (vaporGrewVeins||(usingLiveMap&&!vaporRetried&&!bounded&&smmDCLActiveOtherBudget(bounded,stopAt)<=0&&count(smmDCSFilterExcludedFrom(smmDCLExecutableVeins(),failedVeins))>0&&smmDCLCanRetryOtherVaporNow(epoch))){veinNoProg=smmDCSNoProgressNextFrom(veinNoProg,smmDCLSpent()>spentBeforeVeins);continue;}
	break;
	}
	} // !unifiedMode
	if (restartFromPiles){noProg=smmDCSNoProgressNextFrom(noProg,smmDCLSpent()>spentPass||my_turncount()>turnsPass);continue;}
	// Plan v5 2.2 (#471): turns the vein floor kept from veins go to garbo.final. They do not start room
	// fights, which before the floor ran only once every vein was mined (rooms in the tail are plan 2.5).
	if (veinFloorHeld && smmDCLActiveOtherBudget(bounded, stopAt) > 0) {
		if (!bounded) smmDCLStop("no vein is left at or above the turn value; the turns left go to garbo.final", false);
		return;
	}
	// then rooms by modelled value (unified from live map cache or manual fallback,
	// with V_turn = smmDCEffectiveTurnValue, epoch/rollover checks, and 20-fight drift breaker)
	smmDCLPool();
	int stopFloor = smmDCLFloorIntNow();
	while (true) {
		if (smmDCLActiveOtherBudget(bounded, stopAt) <= 0) {
			int usableLabTurns = smmDCLDeferredVaporUsableTurnsNow();
			int otherCapRem = min(usableLabTurns, max(0, smmDCTurns() - max(0, smmDCLSpent() - smmDCLPileSpent())));
			if (vaporRetried || bounded || usableLabTurns <= 0 || otherCapRem <= 0
					|| !smmDCVaporDeferredPendingNow(epoch)) break;
			smmDRequireEpoch(epoch);
			if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) {
				smmDCLStop("within rollover buffer", false);
				return;
			}
			if (smmDCLDriftNow(epoch)) {
				smmDCLStop("realized non-jackpot yield fell under 60% of modelled EV in each of the last two 20-fight windows", false);
				return;
			}
			vaporRetried = true;
			SmmDCLPile [int] noPiles;
			string [int] noVeins;
			float next5Val = smmDCLDeferredVaporValueNow(noPiles, 0, noVeins, 0,
				usableLabTurns, otherCapRem, stopFloor.to_float(), smmDCEffectiveTurnValue().to_float(), smmDCLPileShort);
			if (next5Val <= 0.0 || !smmDCVaporRetryDeferred(next5Val)) break;
			stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, kSmmDCVaporAdventures);
			stopFloor = smmDCLFloorIntNow();
			if (smmDCLSplitOn() && smmDCLHasPilesOrVeinsNow(failedVeins)) { restartFromPiles = true; break; }
			if (smmDCLActiveOtherBudget(bounded, stopAt) <= 0) break;
		}
		smmDRequireEpoch(epoch);
		if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) {
			smmDCLStop("within rollover buffer", false);
			return;
		}
		if (smmDCLDriftNow(epoch)) {
			smmDCLStop("realized non-jackpot yield fell under 60% of modelled EV in each of the last two 20-fight windows", false);
			return;
		}
		SmmDCLRoom [int] rooms = smmDCLExecutableRooms();
		if (count(rooms) == 0) {
			if (!vaporRetried && !bounded) { vaporRetried = true; if (smmDCLVaporExhaustRestart(epoch, bounded, stopAt)) { restartFromPiles = true; break; } }
			if (!bounded) smmDCLStop("every vein is mined and no eligible room is left", false);
			return;
		}
		float [int] values;
		int prevBudOv = smmDCLCombatBudgetOverride;
		smmDCLCombatBudgetOverride = smmDCLActiveOtherBudget(bounded, stopAt);
		try {
			foreach i, room in rooms values[i] = smmDCLValueOf(room);
			int pick = smmDCLPickRoomNow(rooms, values, smmDCLActiveOtherBudget(bounded, stopAt), stopFloor.to_float());
			if (pick < 0) {
				if (!vaporRetried && !bounded) { vaporRetried = true; if (smmDCLVaporExhaustRestart(epoch, bounded, stopAt)) { restartFromPiles = true; break; } }
				if (!bounded) smmDCLStop("no room left under its daily cap that this character can fight in", false);
				return;
			}
			if (values[pick] < stopFloor) {
				if (!vaporRetried && !bounded) { vaporRetried = true; if (smmDCLVaporExhaustRestart(epoch, bounded, stopAt)) { restartFromPiles = true; break; } }
				if (!bounded) smmDCLStop("the best room (" + rooms[pick].name + ") is worth " + values[pick].to_int() + " a fight, under " + stopFloor, false);
				return;
			}
			float v0=values[pick];int n0=smmDCLSplitOn()?smmDCLMuseumNeedNow(rooms[pick].element):0;boolean nh0=smmDCLNoHot;int iv0=smmDCLSplitOn()?count(smmDCLInvalidSet()):0;
			if (!smmDCLFight(rooms[pick], macro)) return;
			smmDCLPool();
			if (smmDCLSplitOn()){
				string rPl=smmDCLPlaceKey(smmDCLPlace(rooms[pick].name));
				boolean capH=rPl!=""&&smmDGet("_smm.daily.crimboFights."+rPl).to_int()>=smmDCLRoomCapOf(rooms[pick]);
				if (smmDCLRoomRefreshAfterFightFrom(smmDCLNoHot!=nh0,count(smmDCLInvalidSet())!=iv0,smmDCLMuseumNeedNow(rooms[pick].element)<n0,v0,smmDCLValueOf(rooms[pick]),capH,smmDCLActiveOtherBudget(bounded,stopAt)<=0)){
					stopAt=smmDCLRefreshSplitNow(task,bounded,stopAt,0);stopFloor=smmDCLFloorIntNow();
					if (smmDCLActiveStepBudget(bounded,stopAt)>0&&smmDCLHasPilesOrVeinsNow(failedVeins)){restartFromPiles=true;break;}
				}
			}
		} finally { smmDCLCombatBudgetOverride = prevBudOv; }
	}
	if (restartFromPiles){noProg=smmDCSNoProgressNextFrom(noProg,smmDCLSpent()>spentPass||my_turncount()>turnsPass);continue;}
	break;
	}
	if (!vaporRetried && !bounded) { smmDCLTryDeferredVaporOnExhaustion(epoch, bounded, vaporRetried); vaporRetried = true; }
	// Zero-budget bootstrap where deferred vapor proved unprofitable: mark attempted so smmDCLDone terminates.
	if (!bounded && smmDCLBudgetNow() <= 0 && smmDCVaporDeferredEpochNow() == epoch && smmDGet(kSmmDCVaporRetryDoneKey) != epoch)
		smmDSet(kSmmDCVaporRetryDoneKey, epoch);
	smmDLog(task, "NOTE", "labyrinth turns today: " + smmDCLSpent());
	} finally {
		if (count(batchDeferred) > 0) smmDCLDeferBatch(batchDeferred);
		smmDCLUnknownSeenFlush();
		smmDCLOutfitDone = "";
		if (current_round() == 0 && !handling_choice() && !smmDCapacityLocked()) {
			// #432: the checkpoint outfit goes on first, so the labyrinth's gear cannot
			// block the familiar's item, and only then is the restore judged. A
			// failure marks the task, never the whole run: garbo dresses itself.
			boolean outfitOk = outfit("checkpoint");
			boolean restoreOk = smmDCLRestoreFamiliar(prevFam, prevFamEq) && outfitOk;
			if (!restoreOk) {
				string msg = task + " failed to restore checkpoint outfit/familiar";
				smmDLog(task, "FAIL", msg);
				if (smmDCLStopChargesTaskFrom(true, smmDCLHostTask != "", false)) {
					if (smmDTaskProblem == "") smmDTaskProblem = msg;
				} else smmDLog(task, "NOTE", "checkpoint restore after the spend-down failed: charged to crimbo.labyrinth, " + smmDCLHostTask + " carries on (garbo dresses itself)");
			}
		} else {
			smmDLog(task, "NOTE", "skipped checkpoint/familiar restore (combat/choice open or capacity lock active)");
		}
	}
}

void smmDCLabyrinth() {
	if (smmDCLMapDownNow() && !smmDCLMapRetryOnce("crimbo.labyrinth", kSmmDCLMapLabRetryKey)) return; // plan 1.3
	smmDCLRunCore("crimbo.labyrinth", false, 0);
	smmDCLReportTowers("crimbo.labyrinth"); // plan v5 2.6
}

// Phase 6 spend-down (Workstream C.1): spend turns above stopAt before garbo.
boolean smmDCLSpendDown(string task, int stopAt) {
	if (!smmDCLSpendDownEligible()) return false;
	int floorStop = max(0, stopAt);
	if (my_adventures() <= floorStop) return true;
	if (smmDCLSpendDownBudget(my_adventures(), floorStop, smmDCLCapNow(), smmDCLSpent()) <= 0) return false;
	string prevHost = smmDCLHostTask; smmDCLHostTask = task; // #429: a problem stop in here is the labyrinth's, not the host's
	try { smmDCLRunCore(task, true, floorStop); } finally { smmDCLHostTask = prevHost; }
	return my_adventures() <= floorStop;
}
boolean smmDCLSpendDown(string task, int stopAt, int baseStop) {
	int prev = smmDCLBaseStop; smmDCLBaseStop = max(0, min(max(0, stopAt), baseStop));
	try { return smmDCLSpendDown(task, stopAt); } finally { smmDCLBaseStop = prev; }
}

// ---------------------------------------------------------------------------
// Overdrunk excess routing (#715): route excess rollover adventures to Crimbo
// POIs (Giant Vein, gem piles + Elemental Tubs, veins) or Drunkula's wineglass
// Hell combat rooms ahead of 1,000-Meat Beach Comb.

// Unified tiered overdrunk Crimbo sinks (#715):
// Emits a single unified runner partitioned at altSinkValue (e.g., garbo 4,500),
// so each turn dynamically chooses the highest-value remaining Crimbo action
// (POI or Drunkula's wineglass Hell combat) >= floor, yields to altSinkValue
// before spending lower-value turns, and falls back to remaining >1,000-Meat
// Crimbo actions ahead of 1,000-Meat Beach Comb if altSinkValue is skipped.
OverdrunkSink [int] smmDCLOverdrunkSinksFrom(boolean active, int bestPoiValue, int bestRoomValue, boolean hasWineglass, int altSinkValue) {
	OverdrunkSink [int] sinks;
	if (!active) return sinks;
	int beachFloor = 1001;
	int roomVal = hasWineglass ? max(0, bestRoomValue) : 0;
	int bestCrimbo = max(max(0, bestPoiValue), roomVal);
	if (bestCrimbo < beachFloor) return sinks;
	int altVal = max(0, altSinkValue);
	if (altVal > beachFloor && bestCrimbo > altVal) {
		sinks[count(sinks)] = new OverdrunkSink("Crimbo 2026 Labyrinth", bestCrimbo, "smm_crimbo_overdrunk %d " + altVal);
		sinks[count(sinks)] = new OverdrunkSink("Crimbo 2026 Labyrinth (fallback)", altVal - 1, "smm_crimbo_overdrunk %d " + beachFloor);
	} else {
		sinks[count(sinks)] = new OverdrunkSink("Crimbo 2026 Labyrinth", bestCrimbo, "smm_crimbo_overdrunk %d " + beachFloor);
	}
	sort sinks by -value.value;
	return sinks;
}
OverdrunkSink [int] smmDCLOverdrunkSinksFrom(boolean active, int bestPoiValue, int bestRoomValue, boolean hasWineglass) {
	return smmDCLOverdrunkSinksFrom(active, bestPoiValue, bestRoomValue, hasWineglass, 0);
}

// Pure step selector for unified overdrunk Crimbo routing (#715): compares the
// best remaining POI value against the best remaining wineglass combat room
// value on every step, returning "poi", "combat", or "" when neither beats minFloor.
string smmDCLOverdrunkNextActionFrom(float bestPoiVal, float bestRoomVal, boolean hasWineglass, float minFloor) {
	float rVal = hasWineglass ? bestRoomVal : -1.0;
	if (bestPoiVal < minFloor && rVal < minFloor) return "";
	return bestPoiVal >= rVal ? "poi" : "combat";
}

// Pure stop-state gate for overdrunk excess routing (#715): ordinary daytime
// economic stops (below daytime floor) may be reconsidered at the lower
// overdrunk Beach Comb floor, while safety/HP/drift/rest/log stops remain blocked.
boolean smmDCLOverdrunkStopAllowsFrom(string stopWhy) {
	if (stopWhy == "") return true;
	return stopWhy.starts_with("no vein is left")
		|| stopWhy.starts_with("the best room (")
		|| stopWhy.starts_with("no room left under its daily cap")
		|| stopWhy.starts_with("every vein is mined");
}

OverdrunkSink [int] smmDCLOverdrunkSinksNow() {
	boolean active = smmDSettingBool("crimboOverdrunkExcess")
		&& smmDCLLocation() != $location[none]
		&& smmDGet(kSmmDCTrialKey) == "true"
		&& smmDCLOverdrunkStopAllowsFrom(smmDGet(kSmmDCLStopKey))
		&& !smmDCLMapDownNow();
	if (!active) { OverdrunkSink [int] empty; return empty; }
	int bestPoi = 0;
	if (smmDCLHasLiveMap()) {
		SmmDCLPile [int] piles = smmDCLExecutablePiles();
		foreach i, p in piles {
			if (p.giant && smmDGet(kSmmDCLGiantKey) == "true") continue;
			if (p.value.to_int() > bestPoi) bestPoi = p.value.to_int();
		}
		string [int] veins = smmDCLExecutableVeins();
		string [int] vEl = smmDCLVeinElemsFrom(veins);
		float [string] vAsk;
		foreach vi, e in vEl if (e != "" && !(vAsk contains e)) vAsk[e] = smmDCLGemRawAskNow(e);
		float veinYield = smmDCLVeinYieldGemsNow();
		foreach vi, e in vEl {
			if (e == "" || !(vAsk contains e) || vAsk[e] <= 0.0) continue;
			int vv = smmDCLVeinValue(veinYield, vAsk[e]).to_int();
			if (vv > bestPoi) bestPoi = vv;
		}
	}
	boolean hasWineglass = available_amount($item[Drunkula's wineglass]) > 0;
	int bestRoom = 0;
	if (hasWineglass) {
		smmDCLPool();
		int prevBudOv = smmDCLCombatBudgetOverride;
		smmDCLCombatBudgetOverride = max(0, gOverdrunkBurnMax >= 0 ? gOverdrunkBurnMax : my_adventures());
		try {
			foreach i, r in smmDCLExecutableRooms() {
				if (r.element != "physical" && smmDCLNoHot) continue;
				string pl = smmDCLPlaceKey(smmDCLPlace(r.name));
				if (pl == "" || smmDGet("_smm.daily.crimboFights." + pl).to_int() >= smmDCLRoomCapOf(r)) continue;
				int rv = smmDCLValueOf(r).to_int();
				if (rv > bestRoom) bestRoom = rv;
			}
		} finally { smmDCLCombatBudgetOverride = prevBudOv; }
	}
	int altVal = 0;
	foreach i, s in overdrunkSinks() if (s.name != "Beach Comb" && s.value > altVal) altVal = s.value;
	return smmDCLOverdrunkSinksFrom(true, bestPoi, bestRoom, hasWineglass, altVal);
}

// Pure competing-POI value helper for overdrunk tub opportunity cost (#715):
// evaluates every unvisited pile across ALL elements against that element's
// available resistance, returning max(bestVeinVal, best accessible other pile).
float smmDCLOverdrunkAltPoiValFrom(SmmDCLPile [int] livePiles, int [string] listNeeds, int [string] resByElem,
		string excludePos, boolean [string] triedPos, boolean giantUsed, float bestVeinVal) {
	float best = bestVeinVal;
	foreach i, lp in livePiles {
		if (lp.pos == excludePos || (triedPos contains lp.pos)) continue;
		if (lp.giant && giantUsed) continue;
		int lpNeed = lp.giant ? 0 : ((listNeeds contains lp.pos) ? listNeeds[lp.pos] : 0);
		int haveEl = (resByElem contains lp.element) ? resByElem[lp.element] : 0;
		if (lp.giant || lpNeed <= 0 || lpNeed <= haveEl) {
			if (lp.value > best) best = lp.value;
		}
	}
	return best;
}

boolean smmDCLOverdrunkCanContinue(int spentHere, int maxTurns) {
	if (spentHere >= maxTurns || my_adventures() <= 0) return false;
	if (smmDGet(kSmmDCLStopKey) != "") return false;
	if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) return false;
	if (smmDLastCallOn() && smmDSecondsToCutoff() < 0) return false;
	return true;
}

// Unified overdrunk Crimbo runner (#715): on each step, dynamically compares
// the best remaining POI (pile/Giant Vein/vein) vs best remaining Drunkula's
// wineglass Hell combat room, executing whichever has higher EV >= minFloor.
// Preserves rollover buffer, last-call cutoff, authorized budget, drift breaker,
// HP safety, and no-rest guards.
boolean smmDCLRunOverdrunkLabyrinth(string task, int maxTurns, int minFloor) {
	string entryStop = smmDGet(kSmmDCLStopKey);
	if (maxTurns <= 0 || !smmDSettingBool("crimboOverdrunkExcess")) return false;
	if (!smmDCLOverdrunkStopAllowsFrom(entryStop) || current_round() != 0 || handling_choice()) return false;
	if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) return false;
	if (smmDLastCallOn() && smmDSecondsToCutoff() < 0) return false;
	familiar prevFam = my_familiar();
	item prevFamEq = familiar_equipped_equipment(prevFam);
	if (!cli_execute("checkpoint")) return false;
	int advStart = my_adventures();
	int spentHere = 0;
	string epoch = smmDEpoch();
	int hpFloor = smmDSettingInt("crimboHpFloor");
	float floorVal = max(1001, minFloor).to_float();
	string macro = smmDCLMacro();
	boolean macroOk = smmDCLMacroOk(macro);
	boolean hasWineglass = available_amount($item[Drunkula's wineglass]) > 0;
	boolean wineglassOk = hasWineglass && macroOk;
	boolean prevWine = smmDCLOverdrunkWineglass;
	int prevBudOv = smmDCLCombatBudgetOverride;
	boolean [string] triedPos;
	boolean [string] econDeferredPos; // temporarily skipped when a competing action beat the tub; cleared on progress
	try {
		if (entryStop != "") smmDSet(kSmmDCLStopKey, ""); // allow zero-turn ceiling & new safety stops to propagate
		smmDSet("_smm.daily.crimboRested", get_property("timesRested"));
		smmDCLRunReset();
		smmDCLPool();
		while (smmDCLOverdrunkCanContinue(spentHere, maxTurns)) {
			smmDRequireEpoch(epoch);
			int remTurns = min(maxTurns - spentHere, my_adventures());
			if (remTurns <= 0) break;
			// 1. Best remaining POI (pile/Giant Vein or vein) and best competing accessible POI
			float bestPoiVal = -1.0;
			float bestVeinVal = -1.0;
			boolean bestPoiIsVein = false;
			SmmDCLPile bestPile;
			string bestVeinPos = "";
			float overdrunkYield = smmDCLVeinYieldGemsNow();
			SmmDCLPile [int] livePiles;
			if (smmDCLHasLiveMap()) {
				livePiles = smmDCLExecutablePiles();
				foreach i, p in livePiles {
					if ((triedPos contains p.pos) || (econDeferredPos contains p.pos) || (p.giant && smmDGet(kSmmDCLGiantKey) == "true")) continue;
					if (p.value > bestPoiVal) { bestPoiVal = p.value; bestPile = p; bestPoiIsVein = false; }
				}
				string [int] veins = smmDCLExecutableVeins();
				string [int] vEl = smmDCLVeinElemsFrom(veins);
				float [string] vAsk;
				foreach vi, e in vEl if (e != "" && !(vAsk contains e)) vAsk[e] = smmDCLGemRawAskNow(e);
				float [string] vVals;
				veins = smmDCLVeinsByValueFrom(veins, vEl, vAsk, floorVal, vVals, overdrunkYield);
				foreach i, vpos in veins {
					if (triedPos contains vpos) continue;
					float vv = (vVals contains vpos) ? vVals[vpos] : -1.0;
					if (vv > bestVeinVal) bestVeinVal = vv;
					if (vv > bestPoiVal) { bestPoiVal = vv; bestVeinPos = vpos; bestPoiIsVein = true; }
				}
			}
			// 2. Best remaining Drunkula's wineglass Hell combat room
			float bestRoomVal = -1.0;
			SmmDCLRoom bestRoom;
			if (wineglassOk && !smmDCLDriftNow(epoch)) {
				smmDCLCombatBudgetOverride = remTurns;
				SmmDCLRoom [int] rooms = smmDCLExecutableRooms();
				float [int] rVals;
				foreach i, r in rooms rVals[i] = smmDCLValueOf(r);
				int pick = smmDCLPick(rooms, rVals);
				if (pick >= 0) { bestRoomVal = rVals[pick]; bestRoom = rooms[pick]; }
			}
			string action = smmDCLOverdrunkNextActionFrom(bestPoiVal, bestRoomVal, wineglassOk, floorVal);
			if (action == "") break;
			if (action == "poi") {
				if (bestPoiIsVein) {
					triedPos[bestVeinPos] = true;
					clear(econDeferredPos);
					if (!smmDCLOverdrunkCanContinue(spentHere, maxTurns)) break;
					int advBefore = my_adventures();
					smmDCLMine(bestVeinPos, bestPoiVal, overdrunkYield);
					smmDCLInvalidatePos(bestVeinPos);
					spentHere += max(0, advBefore - my_adventures());
					if (smmDGet(kSmmDCLStopKey) != "" || current_round() != 0 || handling_choice()) break;
				} else {
					if (!bestPile.giant && !smmDCLDress("pile", bestPile.element)) {
						if (!smmDCLCheckNoRestSpent("overdrunk pile dress")) break;
					}
					if (!smmDCLCheckNoRestSpent("overdrunk pile dress")) break;
					int listNeed = bestPile.giant ? 0 : smmDCPNeed(bestPile.pos);
					int dressedRes = numeric_modifier(bestPile.element + " Resistance").to_int();
					int [string] listNeedsAll;
					int [string] resByElem;
					SmmDCLPile [int] tubCands;
					foreach pi, lp in livePiles {
						if (lp.pos == bestPile.pos || !(triedPos contains lp.pos)) tubCands[count(tubCands)] = lp;
						if (!lp.giant) {
							int ln = smmDCPNeed(lp.pos);
							if (ln > 0) listNeedsAll[lp.pos] = ln;
						}
						if (lp.element != "" && !(resByElem contains lp.element))
							resByElem[lp.element] = lp.element == bestPile.element ? dressedRes : numeric_modifier(lp.element + " Resistance").to_int();
					}
					float altPoiVal = smmDCLOverdrunkAltPoiValFrom(livePiles, listNeedsAll, resByElem, bestPile.pos, triedPos, smmDGet(kSmmDCLGiantKey) == "true", bestVeinVal);
					float tubFloor = max(floorVal, max(wineglassOk ? bestRoomVal : 0.0, altPoiVal));
					if (!bestPile.giant && smmDCLListedShort(listNeed, dressedRes, smmDCLFeelPeacefulReady())) {
						if (!smmDCLOverdrunkCanContinue(spentHere, maxTurns)) break;
						smmDCLReportShortPile(task, bestPile.element, bestPile.pos, listNeed, dressedRes, tubCands, tubFloor, remTurns);
					}
					if (smmDCLListedShort(listNeed, dressedRes, smmDCLFeelPeacefulReady())) {
						// Temporarily defer if a competing higher-value action raised tubFloor; otherwise mark tried.
						if (tubFloor > floorVal + 0.0001) econDeferredPos[bestPile.pos] = true;
						else triedPos[bestPile.pos] = true;
						continue;
					}
					triedPos[bestPile.pos] = true;
					clear(econDeferredPos);
					if (have_effect($effect[Beaten Up]) > 0 || my_maxhp() < hpFloor) continue;
					if (my_hp() < min(my_maxhp(), hpFloor * 2) && !smmSpendRestoreOwnedHP(min(my_maxhp(), hpFloor * 2))) break;
					if (!smmDCLCheckNoRestSpent("overdrunk pile HP") || !smmDCLOverdrunkCanContinue(spentHere, maxTurns)) break;
					int haveBeforePile = numeric_modifier(bestPile.element + " Resistance").to_int();
					int preAttemptBudget = min(maxTurns - spentHere, my_adventures());
					int advBefore = my_adventures();
					string out = smmDCLPickPileOutcome(bestPile, hpFloor);
					int pileTurnsUsed = max(0, advBefore - my_adventures());
					spentHere += pileTurnsUsed;
					if (smmDGet(kSmmDCLStopKey) != "" || !smmDCLCheckNoRestSpent("overdrunk pile pickup") || current_round() != 0 || handling_choice() || have_effect($effect[Beaten Up]) > 0 || my_hp() < hpFloor) break;
					string defReason = (smmDCLDeferredMap() contains bestPile.pos) ? smmDCLDeferredMap()[bestPile.pos] : "";
					boolean collectedNow = out == "collected";
					if (smmDCLCanRetryWithFeelPeaceful(out, bestPile.giant, preAttemptBudget - pileTurnsUsed, my_adventures(), smmDCLDeferredNeed(defReason), haveBeforePile)
							&& smmDCLFeelPeacefulReady() && smmDCLOverdrunkCanContinue(spentHere, maxTurns)) {
						boolean castOk = smmDCLCastFeelPeaceful();
						if (!smmDCLCheckNoRestSpent("overdrunk Feel Peaceful") || !smmDCLOverdrunkCanContinue(spentHere, maxTurns)) break;
						int haveAfterFp = numeric_modifier(bestPile.element + " Resistance").to_int();
						if (smmDCLFeelPeacefulIncreased(castOk, haveBeforePile, haveAfterFp)) {
							smmDCLClearDeferred(bestPile.pos);
							int advBeforeRetry = my_adventures();
							string retryOut = smmDCLPickPileOutcome(bestPile, hpFloor);
							spentHere += max(0, advBeforeRetry - my_adventures());
							if (smmDGet(kSmmDCLStopKey) != "" || !smmDCLCheckNoRestSpent("overdrunk Feel Peaceful pile retry") || current_round() != 0 || handling_choice() || have_effect($effect[Beaten Up]) > 0 || my_hp() < hpFloor) break;
							if (retryOut == "collected") collectedNow = true;
						}
					}
					if (!collectedNow && out == "resistance_short" && !bestPile.giant && smmDCLOverdrunkCanContinue(spentHere, maxTurns)) {
						int tubNeed = smmDCLDeferredNeed(defReason);
						int tubHave = numeric_modifier(bestPile.element + " Resistance").to_int();
						int remAfterPile = min(maxTurns - spentHere, my_adventures());
						if (tubNeed > tubHave && remAfterPile >= 2) {
							smmDCLReportShortPile(task, bestPile.element, bestPile.pos, tubNeed, tubHave, tubCands, tubFloor, remAfterPile);
						}
					}
				}
			} else {
				clear(econDeferredPos);
				if (!smmDCLOverdrunkCanContinue(spentHere, maxTurns)) break;
				smmDCLOverdrunkWineglass = true;
				smmDCLCombatBudgetOverride = remTurns;
				if (!smmDCLDress(bestRoom.element) || !have_equipped($item[Drunkula's wineglass])) {
					smmDLog(task, "NOTE", "overdrunk Hell combat: could not equip Drunkula's wineglass; disabling combat for this burn");
					wineglassOk = false;
					smmDCLOverdrunkWineglass = prevWine;
					continue;
				}
				if (!smmDCLOverdrunkCanContinue(spentHere, maxTurns)) break;
				int advBefore = my_adventures();
				boolean okFight = smmDCLFight(bestRoom, macro);
				spentHere += max(0, advBefore - my_adventures());
				smmDCLOverdrunkWineglass = prevWine;
				smmDCLPool();
				if (!okFight) break;
			}
		}
	} finally {
		if (entryStop != "" && smmDGet(kSmmDCLStopKey) == "") smmDSet(kSmmDCLStopKey, entryStop);
		smmDCLOverdrunkWineglass = prevWine;
		smmDCLCombatBudgetOverride = prevBudOv;
		smmDCLOutfitDone = "";
		if (current_round() == 0 && !handling_choice()) {
			boolean okOut = outfit("checkpoint");
			smmDCLRestoreFamiliar(prevFam, prevFamEq);
		}
	}
	return advStart > my_adventures();
}
boolean smmDCLRunOverdrunkLabyrinth(string task, int maxTurns) { return smmDCLRunOverdrunkLabyrinth(task, maxTurns, 1001); }
