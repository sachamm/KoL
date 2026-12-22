// smmDaily in the Endless Hell Labyrinth (Crimbo 2026): the council plan's
// P1 and P2 (docs/daily-script.md, "Crimbo 2026").
//
// The labyrinth is a JavaScript map (crimbo26.php). Its map pages are
// compressed and nobody has saved one, so the rooms come from coordinates
// Sacha sets after looking at the map:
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
// - ask.crimbo asks at the start (default yes) whether to spend up to
//   smm.daily.crimboTurns (50) turns here today; garbo leaves them (garbo -N)
//   and crimbo.labyrinth, right after garbo, spends them: veins first, then
//   rooms by modelled value. A stop, or turns not spent, fall to garbo.final.
// - Room value per fight = rate x item value + gems from T/Q/U monsters +
//   pickaxe term (pooled: (finds + 1) / (fights + 425) x 2.6M) - heal cost.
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

// #390/#392 lane B: turn split, O, X, P(e), kill switches.
boolean smmDCLSplitSettings =
	smmDDeclare(kSmmDCSwitchTurnSplit, "false", "kill switch (#390 2.4-2.6): the turn split chooses the labyrinth's turns (k) and garbo.final's (T - k); O replaces crimboStopValue as the stop and spend-down floor, X replaces the turn value for deferred vapor, gems are valued at P(e) and veins are mined by value")
	&& smmDDeclare(kSmmDCSwitchDietGems, "false", "kill switch (#390 3.1): the diet buys A Demonic Store's 10-gem consumables with spare gems at 10 x P(e) instead of from the mall")
	&& smmDDeclare(kSmmDCSwitchResistBoost, "false", "kill switch (#390 2.1/2.2): buy and use a +9 resistance potion to test piles that stay unknown, within crimboResistBoostCap a day")
	&& smmDDeclare(kSmmDCSwitchStorePricing, "false", "kill switch (#390 3.2/3.4): crimbo.store and crimbo.shop keep tomorrow's 10 vapor rubies (and, with PR-B2, the new pricing)")
	&& smmDDeclare(kSmmDCSwitchArbitrage, "false", "kill switch (#390 3.3, PR-B2): gem-row arbitrage at P(e)")
	&& smmDDeclare("crimboGarboExtras", "40000", "the turn split's garbo extras (Assert your Authority, Bullseye, Lucky adventures, fishing), in Meat, until garbo has run past its nobarf run today")
	&& smmDDeclare("crimboGemHaircutPerDay", "10", "P(e) part (a): percent taken off a gem's ask for each day of own unsold stock beyond one day of own sales (at most 30)")
	&& smmDDeclare("crimboResistBoostCap", "100000", "most Meat a day the resistance boosts (2.1's potion test) may spend");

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
	&& smmDDeclare("crimboFirst", "true", "on a labyrinth day the labyrinth takes every turn that beats the turn value, garbo runs nobarf (free fights only) and keeps none; garbo.final spends what is left. false = crimboTurns / crimboGarboTurns");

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
int kSmmDCLPickaxePriorFights = 2000;
float kSmmDCLPickaxeEvCap = 2500.0;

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

// HP survivability gate for both crimbo.freekills and crimbo.labyrinth (#370):
// Elemental rooms require maxHp >= max(hotMaxHp, hotStartHp) and full HP;
// A/N rooms (Init: 10000) require full HP; all rooms require curHp > hpFloor.
boolean smmDCLHpSafe(string elem, int maxHp, int curHp, int hotMaxHp, int hotStartHp, int hpFloor, boolean needsFull) {
	if (curHp <= hpFloor || maxHp <= hpFloor) return false;
	if (elem.to_lower_case() != "physical") {
		if (maxHp < hotMaxHp || maxHp < hotStartHp) return false;
		if (curHp < hotStartHp || curHp < maxHp) return false;
	}
	if (needsFull && curHp < maxHp) return false;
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

// Only physical and hot rooms are fought in: the others' damage is unmeasured.

float smmDCLRate(int drops, int fights) {
	return (max(0, drops) + 2.0) / (max(0, fights) + 12.0);
}

float smmDCLPickaxeTerm(int finds, int fights, float pickaxeValue) {
	float raw = (max(0, finds) + 1.0) / (max(0, fights) + kSmmDCLPickaxePriorFights) * max(0.0, pickaxeValue);
	return fights >= 1000 ? raw : min(raw, kSmmDCLPickaxeEvCap);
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

// Room value per fight: the room item, the gems (distance-adjusted rate on
// T/Q/U monsters; cold-start 0.49), capped pickaxe term, minus heal & MP.
float smmDCLRoomValue(float rate, float itemValue, int gemMonsters, float gemValue, float pickaxeTerm, float healCost) {
	return rate * max(0.0, itemValue) + max(0, gemMonsters) * 0.49 / 3.0 * max(0.0, gemValue) + pickaxeTerm - max(0.0, healCost);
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

// The turn log: "date|turnsPlayed|pos" -> the turn.
// Original 11 fields remain in their exact positional order for backward
// compatibility with existing smm-crimbo26-turns.txt rows; new fields are
// appended at the end (#370).
record SmmDCLTurn {
	string kind;     // fight, freekill, vein, pile, mound, tower, tub, sober, skip
	string pos;
	string room;
	string element;
	string monster;
	string items;    // name:count,name:count
	int meat;
	string familiar;
	int itemDrop;
	int hpBefore;
	int hpAfter;
	float distance;
	string poiType;
	int elemRes;
	string freeKillSource;
	float expectedEV;
	float realizedValue;
};
SmmDCLTurn [string] smmDCLLog;
boolean smmDCLLogRead;
void smmDCLReadLog() {
	if (smmDCLLogRead) return;
	file_to_map(kSmmDCLLogFile, smmDCLLog);
	smmDCLLogRead = true;
}
void smmDCLStop(string why, boolean problem);
// A turn row KoLmafia will not write stops the labyrinth softly for the day
// (plan 1.2, #391): the run goes on, the turns go to garbo.final.
void smmDCLWrite(string key, SmmDCLTurn turn) {
	smmDCLLogRead = false;
	smmDCLReadLog(); // another run may have written since
	smmDCLLog[key] = turn;
	if (!map_to_file(smmDCLLog, kSmmDCLLogFile))
		smmDCLStop("could not write data/" + kSmmDCLLogFile + " (KoLmafia refused the file)", false);
}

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

// Constant Giant Vein prior (700 gems; Dec 18 Physical skip was option regex, fixed in 07ef5f1).
float smmDCLGiantVeinGems() { return 700.0; }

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

string kSmmDCLUnknownSeenKey = "smm.crimbo.unknownSeen";
SmmDCSUnknownSeen [string] smmDCLUnknownSeenNow() { return smmDCSParseUnknownSeenFrom(smmDGet(kSmmDCLUnknownSeenKey)); }
void smmDCLSaveUnknownSeen(SmmDCSUnknownSeen [string] seen) { smmDCSPruneUnknownSeenFrom(seen, smmGameDate(), 400); smmDSet(kSmmDCLUnknownSeenKey, smmDCSFormatUnknownSeen(seen)); }
void smmDCLNoteUnknownSeen(string pos, string elem, float yield) { SmmDCSUnknownSeen [string] s = smmDCLUnknownSeenNow(); smmDCSNoteUnknownFrom(s, pos, elem, smmGameDate(), round(yield)); smmDCLSaveUnknownSeen(s); }
void smmDCLNoteShortSeen(string pos, string elem, float yield, int need) { SmmDCSUnknownSeen [string] s = smmDCLUnknownSeenNow(); smmDCSNoteShortFrom(s, pos, elem, smmGameDate(), round(yield), need); smmDCLSaveUnknownSeen(s); }
void smmDCLNoteShortSeen(string pos, string elem, float yield, int need, int haveAt, int capAt) { SmmDCSUnknownSeen [string] s = smmDCLUnknownSeenNow(); smmDCSNoteShortFrom(s, pos, elem, smmGameDate(), round(yield), need, haveAt, capAt); smmDCLSaveUnknownSeen(s); }
void smmDCLForgetUnknownSeen(string pos) { SmmDCSUnknownSeen [string] s = smmDCLUnknownSeenNow(); if (s contains pos) { remove s[pos]; smmDCLSaveUnknownSeen(s); } }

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
boolean smmDCLUnknownRetryEligible(SmmDCLUnknownEntry e, int curRev) { return e.retryCount == 0 && curRev > e.failedRev; }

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

void smmDCLApplyInvalidations() {
	foreach pos in smmDCLInvalidSet()
		if (smmDCLMapCache contains pos) remove smmDCLMapCache[pos];
}

boolean smmDCLRefreshMap(boolean full) {
	if (smmDTestMode) return smmDCLMapLoaded;
	if (my_id().to_int() <= 0 || current_round() > 0 || handling_choice()) return false;
	string epoch = smmDEpoch();
	boolean needFull = full || smmDGet("_smm.crimbo.mapEpoch") != epoch;
	cli_execute("call smmCrimboMap.js " + (needFull ? "full " : "incremental ") + epoch);
	smmDCLMapLoaded = false;
	clear(smmDCLMapCache);
	smmDCLPileTurnsCache = -1;
	if (smmDGet("_smm.crimbo.mapEpoch") != epoch || smmDGet("_smm.crimbo.mapStatus") != "ok") return false;
	file_to_map(smmDCLMapFile(), smmDCLMapCache);
	smmDCLApplyInvalidations();
	smmDCLMapLoaded = true;
	return true;
}

SmmDCLMapRow [string] smmDCLMapRows() {
	if (!smmDCLMapLoaded && !smmDTestMode && my_id().to_int() > 0
			&& smmDGet("_smm.crimbo.mapEpoch") == smmDEpoch() && smmDGet("_smm.crimbo.mapStatus") == "ok") {
		file_to_map(smmDCLMapFile(), smmDCLMapCache);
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

// The first map load of the day, before garbo (ask.crimbo, or garbo itself).
void smmDCLPreGarboMap(string who) {
	string epoch = smmDEpoch();
	if (smmDGet("_smm.crimbo.mapAttemptEpoch") == epoch) return;
	boolean eventDay = smmDCLEventDayNow();
	boolean loaded = smmDCLRefreshMapTries(who, smmDCLMapTriesFrom(eventDay));
	// marked only once the tries are over (pre-review): a run interrupted mid-fetch tries again
	if (!loaded && eventDay) smmDSet(kSmmDCLMapDownKey, epoch);
	smmDSet("_smm.crimbo.mapAttemptEpoch", epoch);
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
	float gems;    // expected gems (#392: P(e) part (c) is allocated by gems)
};

// "A Pile of Hot Gems" -> "hot"; "" for anything else.
string smmDCLPileElement(string title) {
	matcher m = create_matcher("(?i)\\bPile of (Hot|Cold|Stench|Spooky|Sleaze|Physical) Gems\\b", title);
	return m.find() ? m.group(1).to_lower_case() : "";
}

// Empirical quadrant-calibrated pile yield (Workstream B.5):
// ++ quadrant (x > 0 && y > 0): min(102, round(0.137*d + 4)); others: min(102, round(0.115*d)).
boolean smmDCLIsPlusPlusQuad(string pos) {
	string [int] parts = split_string(pos, ",");
	if (count(parts) != 2 || !parts[0].is_integer() || !parts[1].is_integer()) return false;
	return parts[0].to_int() > 0 && parts[1].to_int() > 0;
}

float smmDCLPileGems(string pos, float distance) {
	float d = max(0.0, distance);
	float raw = smmDCLIsPlusPlusQuad(pos) ? (0.137 * d + 4.0) : (0.115 * d);
	return min(102.0, round(raw).to_float());
}

float smmDCLPileGems(float distance) {
	return min(102.0, round(0.115 * max(0.0, distance)).to_float());
}

// Unspent executable piles (and today's Giant Vein unless tried), filtered by
// the shared invalid/deferred/unknown policy, worth-most first.
SmmDCLPile [int] smmDCLPilesFrom(SmmDCLMapRow [string] rows, boolean giantTried, float [string] gemValues,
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
		float value = smmDCLPileValue(gems, gemValues[elem], 0, 0);
		piles[count(piles)] = new SmmDCLPile(pos, elem, row.distance, giant, value, gems);
	}
	sort piles by -(value.value - value.distance / 1000.0); // equal value: nearer first (less resistance)
	return piles;
}

SmmDCLPile [int] smmDCLPilesFrom(SmmDCLMapRow [string] rows, boolean giantTried, float [string] gemValues) {
	boolean [string] noInvalid;
	string [string] noDeferred;
	SmmDCLUnknownEntry [string] noUnknowns;
	return smmDCLPilesFrom(rows, giantTried, gemValues, noInvalid, noDeferred, noUnknowns, 0);
}

boolean smmDCLSwitch(string name) { return smmDCSwitchOnFrom(smmDGet("smm.daily." + name)); }
boolean smmDCLSplitOn() { return smmDCLSwitch(kSmmDCSwitchTurnSplit); }
string kSmmDCLSplitKey = "_smm.daily.crimboSplit";
string kSmmDCLSplitSwapKey = "_smm.daily.crimboSplitSwap";
string kSmmDCLSplitWorkerBaseKey = "_smm.daily.crimboSplitWorkerBase";
SmmDCSplitState smmDCLSplitStateNow() { return smmDCSParseSplitFrom(smmDGet(kSmmDCLSplitKey), smmDEpoch()); }
float smmDCLFloorNow() {
	SmmDCSplitState st = smmDCLSplitStateNow();
	return smmDCSFloorFrom(smmDCLSplitOn(), st.ok, st.outside, smmDGet("smm.daily.crimboStopValue"), smmDSettingInt("crimboStopValue"), smmDCEffectiveTurnValue());
}
int smmDCLFloorIntNow() { return ceil(smmDCLFloorNow()); }
record SmmDCLGemMarketIn { float pgDay; int mall; float listAsk; };
SmmDCLGemMarketIn [string] smmDCLGemMarketCache;
float [string] smmDCLHaircutFrozen;
boolean smmDCLHaircutLoaded = false;
string kSmmDCLHaircutKey = "_smm.daily.crimboSplitHaircut";
string smmDCLSplitIdNow() { SmmDCSplitState st = smmDCLSplitStateNow(); return st.ok ? smmDEpoch() + "|" + st.phase + "|" + st.spentAtSolve : ""; }
void smmDCLHaircutPersist() { string id = smmDCLSplitIdNow(); if (id != "") smmDSet(kSmmDCLHaircutKey, smmDCSFormatHaircutsFrom(id, smmDCLHaircutFrozen)); }
boolean smmDCLSolvingSplit;
float smmDCLGemAskNow(string elem, boolean cachedOnly, boolean useFrozen) {
	string key = elem.to_lower_case() + (cachedOnly ? "|cached" : "");
	item gem = smmDCItem(smmDCLElementGem(elem));
	if (gem == $item[none] || !gem.tradeable) return 0.0;
	SmmDCLGemMarketIn mi;
	if (smmDCLGemMarketCache contains key) mi = smmDCLGemMarketCache[key];
	else {
		string resp = cachedOnly ? smmPricegunCachedResponse(gem) : smmPricegunResponse(gem);
		SmmDCMarket market;
		if (resp != "" && smmPGUsable(gem.to_int(), resp)) market = smmDCParseMarket(resp, gem.to_int());
		mi = new SmmDCLGemMarketIn(market.lastDay > 0 ? market.lastDay : market.overall, cachedOnly ? historical_price(gem) : mall_price(gem), smmDCListPrice(market, 0).to_float());
		if (!smmPricegunSkipMemo()) smmDCLGemMarketCache[key] = mi;
	}
	int inShop = shop_amount(gem);
	float todayAsk = inShop > 0 ? shop_price(gem).to_float() : mi.listAsk;
	boolean freeze = !cachedOnly && useFrozen && smmDCLSplitOn() && (smmDCLSolvingSplit || smmDCLSplitStateNow().ok);
	float haircut;
	if (freeze && !smmDCLHaircutLoaded) {
		smmDCLHaircutLoaded = true;
		foreach e, h in smmDCSParseHaircutsFrom(smmDGet(kSmmDCLHaircutKey), smmDCLSplitIdNow()) smmDCLHaircutFrozen[e] = h;
	}
	if (freeze && (smmDCLHaircutFrozen contains key)) haircut = smmDCLHaircutFrozen[key];
	else {
		int sales = smmDCSOwnSalesFrom(smmDCSParseGemShopFrom(smmDGet(kSmmDCSGemShopKey)), gem.to_int());
		haircut = smmDCSGemHaircutFrom(inShop + smmDCGemsForMarket(gem), sales, max(0, smmDSettingInt("crimboGemHaircutPerDay")) / 100.0, kSmmDCSGemHaircutCap);
		if (freeze) { smmDCLHaircutFrozen[key] = haircut; if (!smmDCLSolvingSplit) smmDCLHaircutPersist(); }
	}
	return smmDCSGemAskFrom(mi.pgDay, mi.mall, todayAsk, haircut);
}
float smmDCLGemAskNow(string elem, boolean cachedOnly) { return smmDCLGemAskNow(elem, cachedOnly, true); }
int smmDCLMuseumNeedNow(string elem) { item gem = smmDCItem(smmDCLElementGem(elem)); return gem == $item[none] ? 0 : max(0, smmDCMuseumGap(gem)); }
float smmDCLGemReplacementNow(string elem, boolean cachedOnly) {
	item gem = smmDCItem(smmDCLElementGem(elem)); if (gem == $item[none]) return 0.0;
	int p = cachedOnly ? historical_price(gem) : mall_price(gem);
	return p > 0 ? p.to_float() : smmDCLGemAskNow(elem, cachedOnly);
}
SmmDCLPile [int] smmDCLPilesAtShadowPriceFrom(SmmDCLPile [int] piles, float [string] ask, int [string] museumNeed, float [string] replacement) {
	int [int] order; foreach i in piles order[count(order)] = i; sort order by -piles[value].gems;
	int [string] left; foreach e, n in museumNeed left[e] = max(0, n);
	SmmDCLPile [int] out; boolean giantSeen = false;
	foreach j, i in order {
		SmmDCLPile p = piles[i];
		float a = (ask contains p.element) ? ask[p.element] : 0.0;
		int need = (left contains p.element) ? left[p.element] : 0;
		float repl = (replacement contains p.element) ? replacement[p.element] : 0.0;
		if (a <= 0.0 && (need <= 0 || repl <= 0.0)) { out[count(out)] = new SmmDCLPile(p.pos, p.element, p.distance, p.giant, -1.0, p.gems); continue; }
		float v = smmDCSGemBatchValueFrom(p.gems, need, repl, a);
		boolean counts = !p.giant || !giantSeen; if (p.giant) giantSeen = true;
		if (counts) left[p.element] = max(0, need - ceil(p.gems));
		out[count(out)] = new SmmDCLPile(p.pos, p.element, p.distance, p.giant, v, p.gems);
	}
	sort out by -(value.value - value.distance / 1000.0);
	return out;
}
SmmDCLPile [int] smmDCLPilesAtShadowPriceNow(SmmDCLPile [int] piles, float [string] ask, boolean cachedOnly) {
	int [string] need; float [string] repl;
	foreach elem in ask { need[elem] = smmDCLMuseumNeedNow(elem); if (need[elem] > 0) repl[elem] = smmDCLGemReplacementNow(elem, cachedOnly); }
	return smmDCLPilesAtShadowPriceFrom(piles, ask, need, repl);
}
float smmDCLDietFloorNow() { return smmDCSFloorFrom(smmDCLSplitOn(), false, 0.0, smmDGet("smm.daily.crimboStopValue"), smmDSettingInt("crimboStopValue"), smmDCEffectiveTurnValue()); }
float [int] smmDCLVeinValuesNow(string [int] veins, SmmDCLPile [int] piles, boolean cachedOnly) {
	SmmDCLMapRow [string] rows = smmDCLMapRows(); string [int] elems; float [string] ask; int [string] need; float [string] repl;
	foreach i, pos in veins {
		string e = (rows contains pos) ? rows[pos].element.to_lower_case() : ""; elems[i] = e;
		if (e == "" || (ask contains e) || smmDCLElementGem(e) == "") continue;
		ask[e] = smmDCLGemAskNow(e, cachedOnly); need[e] = smmDCLMuseumNeedNow(e);
		repl[e] = need[e] > 0 ? smmDCLGemReplacementNow(e, cachedOnly) : 0.0;
	}
	float floor = smmDCLSplitOn() ? (cachedOnly ? smmDCLDietFloorNow() : smmDCLFloorNow()) : smmDCEffectiveTurnValue();
	boolean giant = false;
	foreach i, p in piles {
		if (!(need contains p.element) || p.value < floor) continue;
		if (p.giant) { if (giant) continue; giant = true; }
		need[p.element] = max(0, need[p.element] - ceil(p.gems));
	}
	return smmDCSVeinValuesFrom(elems, ask, need, repl);
}
SmmDCLPile [int] smmDCLVeinPilesNow(SmmDCLPile [int] piles, boolean cachedOnly) {
	SmmDCLPile [int] out; if (!smmDCLHasLiveMap()) return out;
	string [int] liveVeins = smmDCLExecutableVeins(); float [int] vals = smmDCLVeinValuesNow(liveVeins, piles, cachedOnly);
	SmmDCLMapRow [string] rows = smmDCLMapRows();
	foreach i, pos in liveVeins if ((vals contains i) && vals[i] > 0.0)
		out[count(out)] = new SmmDCLPile(pos, (rows contains pos) ? rows[pos].element : "", 0.0, false, vals[i], kSmmDCSVeinGems);
	return out;
}
SmmDCLPile [int] smmDCLTopPilesFrom(SmmDCLPile [int] list, int n) {
	SmmDCLPile [int] sorted; foreach i, p in list sorted[count(sorted)] = p; sort sorted by -value.value;
	SmmDCLPile [int] out; foreach i, p in sorted { if (count(out) >= max(0, n)) break; out[count(out)] = p; }
	return out;
}
SmmDCLPile [int] smmDCLWithVeinTailFrom(SmmDCLPile [int] piles, SmmDCLPile [int] veins) {
	SmmDCLPile [int] out; foreach i, p in piles out[count(out)] = p; foreach i, v in veins out[count(out)] = v;
	sort out by -value.value; return out;
}

SmmDCLPile [int] smmDCLExecutablePiles() {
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
	boolean atShadow = smmDCLSplitOn(); // #392: P(e) instead of the 0.7 x market rule
	float [string] gemValues;
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze] gemValues[elem] = atShadow ? smmDCLGemAskNow(elem, false) : smmDCLGemValue(elem);
	SmmDCLPile [int] piles = smmDCLPilesFrom(smmDCLMapRows(), giantTried, gemValues, invalid, deferred, unknowns, curRev);
	return atShadow ? smmDCLPilesAtShadowPriceNow(piles, gemValues, false) : piles;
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
float smmDCLOutsideRefNow() {
	if (smmDCSHasNoBarfFrom(smmDSetting("garboArgs"))) return 0.0;
	return (get_property("stenchAirportAlways") == "true" || get_property("_stenchAirportToday") == "true")
		? smmDCEffectiveTurnValue().to_float() : 0.0;
}
boolean smmDCLSplitSwapNow() {
	string id = smmDCLSplitIdNow();
	return id != "" && smmDGet(kSmmDCLSplitSwapKey) == id + "|1";
}
float smmDCLTargetFloorNow() {
	boolean paidOutside = !smmDCSHasNoBarfFrom(smmDSetting("garboArgs"))
		&& (get_property("stenchAirportAlways") == "true" || get_property("_stenchAirportToday") == "true");
	return smmDCSTargetFloorFrom(smmDCLSplitOn(), paidOutside, smmDCLFloorNow(), smmDCLDietFloorNow(), smmDGet("smm.daily.crimboStopValue"));
}

SmmDCLPile [int] smmDCLWithPotionDuePilesNow(SmmDCLPile [int] basePiles, boolean cachedOnly);
int smmDCLPileTurnsNow() {
	if (!smmDCLHasLiveMap()) return 0;
	if (smmDCLPileTurnsCache < 0)
		smmDCLPileTurnsCache = smmDCLWorthPiles(smmDCLWithPotionDuePilesNow(smmDCLExecutablePiles(), true), smmDCLTargetFloorNow());
	return smmDCLPileTurnsCache;
}
int smmDCLCapNow() {
	return smmDCLCap(smmDCTurns(), smmDCLPileSpent(), smmDCLPileTurnsNow());
}

int smmDCLMapTargetCount() {
	return count(smmDCLExecutableVeins()) + count(smmDCLExecutableRooms()) + smmDCLPileTurnsNow();
}

float smmDCLRoomGemValueNow(string elem) {
	if (!smmDCLSplitOn()) return smmDCLGemValue(elem);
	float ask = smmDCLGemAskNow(elem, false);
	int need = smmDCLMuseumNeedNow(elem);
	float repl = need > 0 ? smmDCLGemReplacementNow(elem, false) : 0.0;
	return smmDCSGemShadowPriceFrom(ask, need, repl);
}

float smmDCLValueOf(SmmDCLRoom room, float gemPriceOverride) {
	string place = smmDCLPlaceKey(smmDCLPlace(room.name));
	SmmDCLPlace [string] places = smmDCLPlaces();
	float itemValue = places contains place ? smmDCLItemValue(smmDCItem(places[place].item)) : 0;
	float pickaxe = smmDCLPickaxeTerm(smmDCLPickaxes, smmDCLAllFights, smmDCValue(smmDCItem("Crimbonium pickaxe")));
	float gemVal = gemPriceOverride >= 0.0 ? gemPriceOverride : smmDCLRoomGemValueNow(room.element);
	return smmDCLRoomValue(smmDCLRate(smmDCLDrops[place], smmDCLFights[place]), itemValue,
		smmDCLGemMonsters(room.name), gemVal, pickaxe,
		room.element != "physical" ? smmDSettingInt("crimboHealCost") : 0);
}
float smmDCLValueOf(SmmDCLRoom room) { return smmDCLValueOf(room, -1.0); }

int smmDCLRoomCapOf(SmmDCLRoom room) {
	string place = smmDCLPlaceKey(smmDCLPlace(room.name));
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
	int nPiles = smmDCLWorthPiles(smmDCLWithPotionDuePilesNow(smmDCLExecutablePiles(), true), smmDCLTargetFloorNow()); // #374: one adventure a pile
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
	// #392 2.6: the turn split solved before the labyrinth gives it k turns; the rest are garbo.final's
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
	if (smmDCLSplitOn()) {
		int veinCap = smmDCLOtherBudget(maxTurns, smmDCTurns(), smmDCLSpent(), smmDCLPileSpent());
		piles = smmDCLWithVeinTailFrom(piles, smmDCLTopPilesFrom(smmDCLVeinPilesNow(piles, true), veinCap));
	}
	if (count(piles) == 0) return "";
	return smmDCLBuildCurveStringFrom(piles, smmDCLDietFloorNow(), 0.25, maxTurns);
}
int smmDCLDietCurveCapFrom(boolean labPending, int runCapRem, int dailyCapRem) { return labPending ? runCapRem : dailyCapRem; }
string smmDCLCurveNow() { return smmDCLCurveForCap(smmDCLRemainingRunCap()); }
string smmDCLSpendDownCurveNow() { return smmDCLCurveForCap(max(0, smmDCLCapNow() - smmDCLSpent())); }
string smmDCLTomorrowCurveFrom(SmmDCLPile [int] piles, float stopFloor, int crimboTurns) {
	if (count(piles) == 0) return "";
	int tomorrowCap = smmDCLCap(crimboTurns, 0, smmDCLWorthPiles(piles, stopFloor));
	return tomorrowCap <= 0 ? "" : smmDCLBuildCurveStringFrom(piles, stopFloor, 0.25, tomorrowCap);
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

// Crimbo-first diet.ash valuation args (Workstreams D.1/D.2).
string smmDCDietValuationArgsFrom(boolean activeDay, boolean isFinish, boolean continuesTomorrow,
		int baseTurnValue, string curve, string todayCurve, string gv2Curve, int availTurns, float vaporReadyOpp, int hallowPerAdv,
		int vaporRubyTurns, float vaporRubyOpp, int vaporRubyCapRem, int vaporMallHeadroom, float vaporMallOpp) {
	if (!activeDay || (isFinish && !continuesTomorrow)) return "";
	int baseVal = baseTurnValue > 0 ? baseTurnValue : 5000;
	string out = " effectvalue=" + baseVal + " meatdrop=0";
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

string smmDCDietValuationArgsFrom(boolean ad, boolean isF, boolean ct, int btv, string c, int av, float vro, int hpa, int vrt, float vrubo, int vrc, int vmh, float vmo) {
	return smmDCDietValuationArgsFrom(ad, isF, ct, btv, c, "", "", av, vro, hpa, vrt, vrubo, vrc, vmh, vmo);
}
string smmDCDietValuationArgsFrom(boolean ad, boolean isF, boolean ct, int btv, string c, int av, float vo, int hpa) {
	return smmDCDietValuationArgsFrom(ad, isF, ct, btv, c, "", "", av, vo > 0.0 ? vo : 0.0, hpa, -1, 0.0, -1, -1, 0.0);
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
	return smmDCDietValuationArgsFrom(true, false, cont, smmDCTurnValue(), curve, availTurns,
		vaporReadyOpp, hallowPerAdv, vaporRubyTurns, vaporRubyOpp, vaporRubyCapRem, vaporMallHeadroom, vaporMallOpp);
}

// #390 3.1 (crimboDietGems): storeprice & storeonly args for diet.ash.
string smmDCDietStoreArgsNow() {
	coinmaster store = "A Demonic Store".to_coinmaster();
	boolean storeOk = get_property("smm.daily.buyFence") == "" && store != $coinmaster[none] && is_accessible(store);
	buffer out; buffer storeOnly;
	foreach name, gemName in smmDCTenGemRows() {
		if (name == "chicken vapor") continue;
		item it = smmDCItem(name); if (it == $item[none]) continue;
		if (length(storeOnly) > 0) storeOnly.append(",");
		storeOnly.append(it.to_int().to_string());
		if (!storeOk) continue;
		item gem = smmDCItem(gemName); if (gem == $item[none] || !sells_item(store, it)) continue;
		int [item] cost = sell_cost(store, it); if (count(cost) != 1 || !(cost contains gem)) continue;
		float price = smmDCLGemAskNow(smmDCLGemNameToElement(gemName), false, false);
		int spare = smmDCGemsForMarket(gem);
		string entry = smmDCSDietStoreEntryFrom(it.to_int(), cost[gem], price, mall_price(it), spare, max(0, item_amount(gem) - spare));
		if (entry == "") continue;
		if (length(out) > 0) out.append(",");
		out.append(entry);
	}
	return (length(out) > 0 ? " storeprice=" + out.to_string() : "") + (length(storeOnly) > 0 ? " storeonly=" + storeOnly.to_string() : "");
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

// Next available 0-turn free-kill source in lowest slot/ray opportunity-cost
// order (excludes Spit jurassic acid which is a turn-consuming Yellow Ray, #370).
string smmDCLNextFreeKill(boolean locketNeeded, float crimboEv, float garboBaseline, boolean [string] skipped) {
	if (!(skipped contains "Shattering Punch") && have_skill($skill[Shattering Punch]) && get_property("_shatteringPunchUsed").to_int() < 3) return "Shattering Punch";
	if (!(skipped contains "Gingerbread Mob Hit") && have_skill($skill[Gingerbread Mob Hit]) && !get_property("_gingerbreadMobHitUsed").to_boolean()) return "Gingerbread Mob Hit";
	if (!(skipped contains "Shocking Lick") && get_property("shockingLickCharges").to_int() > 0) return "Shocking Lick";
	if (!(skipped contains "Chest X-Ray") && available_amount($item[Lil' Doctor&trade; bag]) > 0 && get_property("_chestXRayUsed").to_int() < 3) return "Chest X-Ray";
	if (!(skipped contains "replica bat-oomerang") && item_amount($item[replica bat-oomerang]) > 0 && get_property("_usedReplicaBatoomerang").to_int() < 3) return "replica bat-oomerang";
	if (!(skipped contains "Fire the Jokester's Gun") && available_amount($item[The Jokester's gun]) > 0 && !get_property("_firedJokestersGun").to_boolean()) return "Fire the Jokester's Gun";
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
	boolean yachtzeeDefer = smmDGet("_smm.daily.yachtzeeDefer") == epoch;
	float garboBase = max(smmDSettingInt("crimboGarboFkBaseline").to_float(), smmDCEffectiveTurnValue().to_float());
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
		while (my_adventures() > 0 && kills < 25) {
			smmDRequireEpoch(epoch);
			if (smmDSecondsToRollover() < smmDSettingInt("rolloverBufferMin") * 60) {
				smmDSet(kSmmDCLFkDoneKey, epoch);
				smmDLog(task, "NOTE", "free kills stopped: within rollover buffer");
				break;
			}
			if (have_effect($effect[Beaten Up]) > 0) {
				if (have_skill($skill[Tongue of the Walrus]) && my_mp() >= mp_cost($skill[Tongue of the Walrus]))
					use_skill(1, $skill[Tongue of the Walrus]);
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
					float candEv = smmDCLValueOf(cand);
					float tie = (row.element == "physical" ? 1000.0 : 0.0) + min(999.0, max(0.0, candEv) * 0.01);
					float total = score * 10000.0 + tie;
					if (total > bestScore) { bestScore = total; pickPos = pos; pickRow = row; bestEv = candEv; }
				} else {
					SmmDCLRoom cand = new SmmDCLRoom(pos, row.name, row.element);
					float candEv = smmDCLValueOf(cand);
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
			if (!forLocket && yachtzeeDefer) {
				smmDSet(kSmmDCLFkDoneKey, epoch);
				smmDLog(task, "NOTE", "Yachtzee deferral active; post-locket free kills reserved for garbo");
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
			if (!smmDCLFreeKillMacroOk(macro)) {
				skippedFk[fk] = true;
				continue;
			}
			string maxSpec = "item drop, -equip Kramco Sausage-o-Matic&trade;, -equip cursed magnifying glass, -equip \"I Voted!\" sticker, -equip June cleaver, -tie";
			if (!smmDSettingBool("crimboFamiliarShackleSafe") && smmDCItem("familiar shackle") != $item[none]) maxSpec += ", -equip familiar shackle";
			if (forLocket) maxSpec += ", +equip combat lover's locket";
			if (fk == "Chest X-Ray") maxSpec += ", +equip Lil' Doctor&trade; bag";
			else if (fk == "Fire the Jokester's Gun") maxSpec += ", +equip The Jokester's gun";
			if (pickRow.element != "physical") maxSpec += ", 1000 " + pickRow.element + " resistance 3 max";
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
			int targetHp = needsFull ? my_maxhp() : min(my_maxhp(), max(smmDSettingInt("crimboHpFloor") * 2, smmDSettingInt("crimboHotStartHp")));
			if (my_hp() < targetHp) smmSpendRestoreOwnedHP(targetHp);
			if (get_property("timesRested") != smmDGet("_smm.daily.crimboRested")) {
				smmDCLFkStop("HP recovery used a free rest", true);
				break;
			}
			// Recheck free-kill readiness AFTER HP recovery (e.g., Cocoon MP spend) (#370).
			if (!smmDCLFreeKillReadyNow(fk)) {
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
			string page = visit_url("crimbo26.php?action=adventure&pos=" + pickPos, false);
			if (current_round() == 0 && !smmDCLWon(page) && !page.contains_text("fight.php")) {
				smmDCLInvalidatePos(pickPos);
				if (handling_choice()) smmDCLLeave();
				boolean spentTurn = my_turncount() > turnsBefore || my_adventures() < advBefore;
				if (spentTurn) smmDCLCount(turnsBefore);
				smmDCLFkStop("room " + pickPos + " did not start a fight", current_round() != 0 || handling_choice() || spentTurn);
				break;
			}
			// Unexpected non-Crimbo monster (e.g. paid wanderer): never spend an
			// unapproved paid turn; stop with task problem so garbo does not run mid-combat (#370).
			if (!smmDCLIsCrimboMonster(last_monster())) {
				if (my_turncount() > turnsBefore || my_adventures() < advBefore) smmDCLCount(turnsBefore);
				smmDCLFkStop("unexpected non-Crimbo monster (" + last_monster() + ") at " + pickPos + "; stopping without spending a paid turn", true);
				break;
			}
			if (!(current_round() == 0 && smmDCLWon(page))) page += run_combat(macro);
			string trail = get_property("lastAdventureTrail");
			boolean moved = trail != trailBefore && smmDCLPlace(trail) != "";
			if (moved && trail.to_lower_case() != pickRow.name.to_lower_case()) {
				smmDCLInvalidatePos(pickPos);
				smmDLog(task, "NOTE", "shared map room at " + pickPos + " changed (" + pickRow.name + " -> " + trail + "); invalidated for today");
			}
			if (current_round() != 0 || handling_choice() || !smmDCLWon(page)) {
				if (my_turncount() > turnsBefore || my_adventures() < advBefore) smmDCLCount(turnsBefore);
				smmDCLFkStop("combat did not finish cleanly at " + pickPos, true);
				break;
			}
			if (my_turncount() > turnsBefore || my_adventures() < advBefore) {
				smmDCLCount(turnsBefore); // account for any unavoidable paid turn before stopping
				smmDCLFkStop("unexpected paid turn spent during free kill (" + fk + "); stopping immediately", true);
				break;
			}
			kills += 1;
			smmDLog(task, "NOTE", "free kill (" + fk + ") vs " + last_monster() + " at " + pickPos + " (" + pickRow.name + ")");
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
		if (kills >= 25 && smmDGet(kSmmDCLFkStopKey) == "") smmDSet(kSmmDCLFkDoneKey, epoch);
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
	boolean rolloverOk = smmDSecondsToRollover() >= smmDSettingInt("rolloverBufferMin") * 60;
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

// A soft stop: no abort(), so the close.* tasks run; the turns left fall to
// garbo.final. problem=true marks the task failed for the report.
void smmDCLStop(string why, boolean problem) {
	smmDSet(kSmmDCLStopKey, why);
	smmDLog("crimbo.labyrinth", problem ? "FAIL" : "NOTE", "labyrinth stopped for today: " + why);
	if (problem && smmDTaskProblem == "") smmDTaskProblem = "crimbo.labyrinth: " + why;
}

string smmDCLMacro() {
	string macro = smmDSetting("crimboMacro");
	if (macro == "") macro = smmDCLDefaultMacro();
	// run_combat takes a string with a ";" as macro text, without one as a
	// function name (KoLmafia's Macrofier.setMacroOverride)
	if (!macro.contains_text(";")) macro += ";";
	return macro;
}

// MP for the default macro: Sing Along and five Saucegeysers (0 without the skills).
int smmDCLMpWanted() {
	int mp = 0;
	skill sing = "Sing Along".to_skill();
	if (sing != $skill[none] && have_skill(sing)) mp += mp_cost(sing);
	if (have_skill($skill[Saucegeyser])) mp += 5 * mp_cost($skill[Saucegeyser]);
	return mp;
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

boolean smmDCLCastFeelPeaceful() {
	skill fp = "Feel Peaceful".to_skill();
	if (fp == $skill[none] || !have_skill(fp)) return false;
	effect ef = to_effect(fp);
	if ((ef != $effect[none] && have_effect(ef) > 0) || get_property("_feelPeacefulUsed").to_int() >= 3) return false;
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

boolean smmDCLDress(string mode, string elem) {
	if (mode == "pile") {
		// Always renew short/expiring buffs BEFORE the smmDCLOutfitDone cache return.
		if (!smmDCLRenewResBuffs(elem)) return false;
		if (have_familiar($familiar[Exotic Parrot]) && my_familiar() != $familiar[Exotic Parrot]) {
			if (!use_familiar($familiar[Exotic Parrot]))
				smmDLog("crimbo.labyrinth", "NOTE", "could not switch to Exotic Parrot before " + elem + " pile");
		}
	}
	string key = mode + ":" + elem;
	if (smmDCLOutfitDone == key) return true;
	string spec = mode == "pile"
		? ("1000 " + elem + " resistance, -tie")
		: ("item drop" + (elem != "physical" ? (", 1000 " + elem + " resistance 3 max") : "") + ", -tie");
	if (!smmDSettingBool("crimboFamiliarShackleSafe") && smmDCItem("familiar shackle") != $item[none]) spec += ", -equip familiar shackle";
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

boolean smmDCLMine(string pos) {
	int before = my_turncount();
	int meat = my_meat();
	SmmDCLTurn turn = smmDCLNewTurn("vein", pos, "", "");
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
	turn.room = get_property("lastAdventureTrail");
	turn.items = smmDCLAcquiredText(smmDCLAcquired(page));
	turn.meat = my_meat() - meat;
	turn.hpAfter = my_hp();
	if (!mined) turn.kind = "skip";
	smmDCLWrite(smmDEpoch() + "|" + my_turncount() + "|" + pos, turn);
	if (smmDCLMapCache contains pos) smmDCLMapCache[pos].spent = true;
	smmDLog("crimbo.labyrinth", "NOTE", (mined ? "mined the vein at " : "no vein to mine at ") + pos + (mined ? ": " + turn.items : ""));
	return mined;
}

int smmDCLGiantMisses; // Giant Vein coordinates with nothing there, this run
float [string] smmDCLPileShort; // element -> nearest distance this run's outfit fell short at
// The resistance a pile's page asks for, 0 when it names none.
int smmDCLPileNeed(string page) {
	matcher m = create_matcher("(?i)\\(requires ([0-9]+) [a-z]+ resistance\\)", page);
	return m.find() ? m.group(1).to_int() : 0;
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

// Picks up one gem pile or mines the Giant Vein (#374, Workstream B.1/B.2).
// Returns outcome: collected | resistance_short | confirmed_spent | unsafe | unknown.
string smmDCLPickPileOutcome(SmmDCLPile pile, int hpFloor) {
	int before = my_turncount();
	int meat = my_meat();
	SmmDCLTurn turn = smmDCLNewTurn("pile", pile.pos, "", pile.element);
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
	int estNeed = pile.giant ? 0 : smmDCLPileRequiredRes(pile.distance, need);
	float have = numeric_modifier(pile.element + " Resistance");
	turn.elemRes = have.to_int();
	if (opened && !(need > 0 && have < need)) {
		if (pile.giant) smmDLog("crimbo.labyrinth", "NOTE", "Giant Vein options:" + optsText);
		foreach option, text in available_choice_options() {
			if (!create_matcher(pile.giant ? "(?i)\\b(take a bunch|mine)\\b" : "(?i)\\bpick them up\\b", text).find()) continue;
			page = run_choice(option);
			picked = true;
			break;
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
	boolean isShort = outcome == "resistance_short";
	if (isShort) {
		string shortKey = (pile.giant ? "giant:" : "") + pile.element;
		smmDLog("crimbo.labyrinth", "NOTE", "the " + (pile.giant ? "Giant Vein" : pile.element + " pile") + " at " + pile.pos + " needs " + need + " " + pile.element + " resistance, the outfit has " + have.to_int());
		if (!(smmDCLPileShort contains shortKey) || pile.distance < smmDCLPileShort[shortKey]) smmDCLPileShort[shortKey] = pile.distance;
	}
	// once a day: tried once it collected or opened without shortfall or spent a turn;
	// three stale coordinates in a run also end the day's tries.
	boolean tried = looted || outcome == "collected" || (opened && !isShort) || my_turncount() > before;
	if (pile.giant && !isShort && !tried) smmDCLGiantMisses += 1;
	if (pile.giant && !isShort && (tried || smmDCLGiantMisses >= 3)) smmDSet(kSmmDCLGiantKey, "true");
	turn.room = get_property("lastAdventureTrail");
	turn.items = smmDCLAcquiredText(got);
	turn.meat = my_meat() - meat;
	turn.hpAfter = my_hp();
	if (!looted && outcome != "collected") turn.kind = "skip";
	smmDCLWrite(smmDEpoch() + "|" + my_turncount() + "|" + pile.pos, turn);
	if (looted || outcome == "collected" || outcome == "confirmed_spent") {
		if (smmDCLMapCache contains pile.pos) smmDCLMapCache[pile.pos].spent = true;
		smmDCLInvalidatePos(pile.pos);
		if (!pile.giant) smmDCLForgetUnknownSeen(pile.pos);
	} else if (outcome == "resistance_short") {
		// Positively establishing resistance_short supersedes unknown record (#392 2.1).
		smmDCLClearUnknown(pile.pos);
		int capNow = smmDCLResCapabilityScore(pile.element);
		if (!pile.giant) smmDCLNoteShortSeen(pile.pos, pile.element, pile.gems > 0 ? pile.gems : smmDCLPileGems(pile.pos, pile.distance), need, have.to_int(), capNow);
		smmDCLDeferPos(pile.pos, smmDCLFormatResDefer(pile.element, need, have.to_int(), capNow));
	} else {
		smmDCLMarkUnknown(pile.pos, smmDCLMapRevNow(), 0);
		if (!pile.giant && outcome == "unknown") smmDCLNoteUnknownSeen(pile.pos, pile.element, pile.gems > 0 ? pile.gems : smmDCLPileGems(pile.pos, pile.distance));
	}
	if (looted || outcome == "collected") {
		smmDLog("crimbo.labyrinth", "NOTE", "took the " + (pile.giant ? "Giant Vein" : pile.element + " gem pile")
			+ " at " + pile.pos + " (distance " + pile.distance.to_int() + "): " + turn.items);
	} else {
		smmDLog("crimbo.labyrinth", "NOTE", "pile outcome=" + outcome + " at " + (pile.giant ? "Giant Vein" : pile.element + " gem pile")
			+ " " + pile.pos + " (" + smmDCLPileFingerprint(first, opened, choiceId, optsText, need, have, pile.distance, estNeed) + ")");
	}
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
	if (!smmDCLDress(room.element) && elemRoom) { // no elemental resistance outfit: fall back to physical rooms
		smmDLog(task, "NOTE", "the " + room.element + "-room maximize failed: skipping elemental rooms this run");
		smmDCLNoHot = true;
		smmDSet("_smm.crimbo.noElementalEpoch", smmDEpoch());
		return true;
	}
	if (!smmSpendRunOwnedOnly("mood execute")) { // no buying, no rests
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
	int target = rNeedsFull ? my_maxhp() : min(my_maxhp(), max(floor * 2, smmDSettingInt("crimboHotStartHp")));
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
	int before = my_turncount();
	int meat = my_meat();
	float healCost = room.element != "physical" ? smmDSettingInt("crimboHealCost").to_float() : 0.0;
	float preRoomGemVal = smmDCLRoomGemValueNow(room.element);
	float expectedTotal = smmDCLValueOf(room, preRoomGemVal);
	float pickaxeTerm = smmDCLPickaxeTerm(smmDCLPickaxes, smmDCLAllFights, smmDCValue(smmDCItem("Crimbonium pickaxe")));
	SmmDCLTurn turn = smmDCLNewTurn("fight", room.pos, room.name, room.element);
	string trailBefore = get_property("lastAdventureTrail");
	string page = visit_url("crimbo26.php?action=adventure&pos=" + room.pos, false);
	if (current_round() == 0 && !smmDCLWon(page) && !page.contains_text("fight.php")) {
		if (handling_choice()) smmDCLLeave();
		smmDCLCount(before);
		smmDCLStop("the room at " + room.pos + " did not start a fight", true);
		return false;
	}
	turn.monster = last_monster().to_string();
	// an auto-attack can win the fight on the first page; then there is no combat to run
	if (!(current_round() == 0 && smmDCLWon(page))) page += run_combat(macro); // keeps round-0 drops
	smmDCLCount(before);
	int [string] acquired = smmDCLAcquired(page);
	turn.items = smmDCLAcquiredText(acquired);
	turn.meat = my_meat() - meat;
	turn.hpAfter = my_hp();
	turn.expectedEV = max(0.0, expectedTotal - pickaxeTerm + healCost);
	float realized = max(0, turn.meat).to_float();
	foreach itemName, qty in acquired {
		if (itemName == "Crimbonium pickaxe") continue;
		string gemElem = smmDCLGemNameToElement(itemName);
		float gemVal = gemElem == "" ? 0.0
			: (gemElem == room.element ? preRoomGemVal : smmDCLRoomGemValueNow(gemElem));
		realized += qty * (gemElem != "" ? gemVal : smmDCLItemValue(smmDCItem(itemName)));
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

// Check realized-yield drift over the most recent 20 paid fights in the
// current epoch, sorted by numeric turn count (daily reset on new epoch, #370).
boolean smmDCLDriftNow(string epoch) {
	smmDCLReadLog();
	string [int] keys;
	string prefix = epoch + "|";
	foreach k, t in smmDCLLog if (k.starts_with(prefix) && t.kind == "fight" && t.expectedEV > 0) keys[count(keys)] = k;
	if (count(keys) < 20) return false;
	sort keys by smmDCLLogTurn(value);
	float sumExp = 0.0;
	float sumReal = 0.0;
	for i from count(keys) - 20 to count(keys) - 1 {
		SmmDCLTurn t = smmDCLLog[keys[i]];
		sumExp += t.expectedEV;
		sumReal += t.realizedValue;
	}
	return smmDCLYieldDriftTripped(20, sumReal, sumExp);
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

string kSmmDCLTiesUsedKey = "_smm.daily.crimboSplitTies";
string kSmmDCLPotionTriedKey = "_smm.daily.crimboPotionTried";
string kSmmDCLPotionTestKey = "_smm.daily.crimboPotionTest";
string kSmmDCLResistSpentKey = "_smm.daily.crimboResistSpent";
string smmDCLTieIdNow() { SmmDCSplitState st = smmDCLSplitStateNow(); return smmDEpoch() + "|" + st.phase + "|" + st.spentAtSolve; }
int smmDCLTieLimitNow() {
	SmmDCSplitState st = smmDCLSplitStateNow();
	if (!smmDCLSplitOn() || !st.ok || smmDCSFloorOverrideFrom(true, true, st.outside, smmDGet("smm.daily.crimboStopValue"), smmDCEffectiveTurnValue())) return -1;
	return st.ties;
}
int smmDCLTiesUsedNow() { return smmDCSTiesUsedFrom(smmDGet(kSmmDCLTiesUsedKey), smmDCLTieIdNow()); }
void smmDCLNoteTieTurn() { smmDSet(kSmmDCLTiesUsedKey, smmDCLTieIdNow() + "|" + (smmDCLTiesUsedNow() + 1)); }
string smmDCLPotionTestsDone() {
	string raw = smmDGet(kSmmDCLPotionTestKey); string p = smmDEpoch() + "|";
	return raw.starts_with(p) ? raw.substring(length(p)) : "";
}
string smmDCLPotionTestStatusFor(string elem) {
	foreach i, e in split_string(smmDCLPotionTestsDone(), ",") if (e.starts_with(elem + ":")) return e.substring(length(elem) + 1);
	return "";
}
boolean smmDCLPotionTestDoneFor(string elem) { return smmDCLPotionTestStatusFor(elem) != ""; }
void smmDCLMarkPotionTest(string elem, string verdict) {
	buffer out;
	foreach i, e in split_string(smmDCLPotionTestsDone(), ",") if (e != "" && !e.starts_with(elem + ":")) { if (length(out) > 0) out.append(","); out.append(e); }
	if (length(out) > 0) out.append(",");
	out.append(elem + ":" + verdict);
	smmDSet(kSmmDCLPotionTestKey, smmDEpoch() + "|" + out.to_string());
}
string [int] smmDCLPotionDuePositions(string elem) {
	string [int] out; if (!smmDCLHasLiveMap()) return out;
	SmmDCSUnknownSeen [string] seen = smmDCLUnknownSeenNow(); SmmDCLUnknownEntry [string] today = smmDCLUnknownMap();
	SmmDCLMapRow [string] rows = smmDCLMapRows(); boolean [string] invalid = smmDCLInvalidSet(); string [string] deferred = smmDCLDeferredMap();
	int hpCap = -1; int [string] yields;
	foreach pos, e in seen {
		if (e.element != elem || e.status != "" || (invalid contains pos) || !(rows contains pos)) continue;
		if (rows[pos].spent || rows[pos].poiKey != "trial" || smmDCLPileElement(rows[pos].poiTitle) != elem) continue;
		if ((deferred contains pos) && deferred[pos].starts_with("hp;")) {
			if (hpCap < 0) hpCap = smmDCLHpCapabilityScore();
			if (smmDCLDeferredStillActive(deferred[pos], 0, 0, hpCap)) continue;
		}
		if (!smmDCSPotionTestDueFrom(e.days, (today contains pos) ? 1 + max(0, today[pos].retryCount) : 0)) continue;
		out[count(out)] = pos; yields[pos] = e.yield;
	}
	sort out by -yields[value];
	return out;
}
SmmDCLPile [int] smmDCLMergeDuePilesFrom(SmmDCLPile [int] basePiles, string [int] duePos, string elem, SmmDCLMapRow [string] rows, SmmDCSPotionTry [string] tb, int remTries, boolean splitOn, float ask, int need, float repl) {
	SmmDCLPile [int] out; boolean [string] seenPos;
	foreach i, p in basePiles { out[count(out)] = p; seenPos[p.pos] = true; }
	int added = 0;
	foreach j, pos in duePos {
		if (added >= remTries) break;
		if ((tb contains pos) || (seenPos contains pos) || !(rows contains pos)) continue;
		float g = smmDCLPileGems(pos, rows[pos].distance);
		out[count(out)] = new SmmDCLPile(pos, elem, rows[pos].distance, false, splitOn ? smmDCSGemBatchValueFrom(g, need, repl, ask) : g * ask, g);
		seenPos[pos] = true; added += 1;
	}
	return out;
}
string [int] smmDCLRankedPotionElemsNow(boolean cachedOnly, SmmDCLPile [int] pilesOut) {
	string [int] cands; float [string] gain; int [string] cost;
	string epoch = smmDEpoch(); SmmDCLMapRow [string] rows = smmDCLMapRows();
	int spent = max(0, smmDGet(kSmmDCLResistSpentKey).to_int()); int cap = smmDSettingInt("crimboResistBoostCap");
	boolean sp = smmDCLSplitOn();
	float fl = sp ? (smmDCLSolvingSplit ? smmDCSExplicitMinFrom(smmDGet("smm.daily.crimboStopValue")) : (cachedOnly ? smmDCLTargetFloorNow() : smmDCLFloorNow())) : smmDCLFloorNow();
	SmmDCLPile [string, int] byElem;
	foreach elem in $strings[hot, cold, stench, spooky, sleaze] {
		string st = smmDCLPotionTestStatusFor(elem); boolean res = st.starts_with("started"); if (st != "" && !res) continue;
		item pot = smmDCItem(smmDCSResistPotion(elem)); effect eff = pot == $item[none] ? $effect[none] : effect_modifier(pot, "Effect");
		if (pot == $item[none] || eff == $effect[none] || (res && have_effect(eff) <= 0)) continue;
		int pr = 0;
		if (!res && have_effect(eff) <= 0 && !(item_amount(pot) > 0 && smmMuseumSpareCopies(pot) > 0)) {
			pr = cachedOnly ? historical_price(pot) : mall_price(pot);
			if ((!cachedOnly || pr > 0) && !smmDCSPotionAffordableFrom(pr, spent, cap)) continue;
			if (pr < 0) pr = 0;
		}
		SmmDCSPotionTry [string] tb = smmDCSPotionTriedFrom(smmDGet(kSmmDCLPotionTriedKey), epoch, elem);
		int rem = max(0, 3 - max(smmDCSPotionProgressFrom(st)[0], smmDCSPotionProgressFromTried(tb)[0])); if (rem <= 0) continue;
		float ask = sp ? smmDCLGemAskNow(elem, cachedOnly) : smmDCLGemValue(elem);
		int need = sp ? smmDCLMuseumNeedNow(elem) : 0; float repl = need > 0 ? smmDCLGemReplacementNow(elem, cachedOnly) : 0.0;
		float tot = 0.0; int n = 0;
		foreach j, pos in smmDCLPotionDuePositions(elem) {
			if ((tb contains pos) || !(rows contains pos)) continue;
			float g = smmDCLPileGems(pos, rows[pos].distance);
			float v = sp ? smmDCSGemBatchValueFrom(g, need, repl, ask) : g * ask;
			if (!smmDCSPotionPileEligibleFrom(v, fl)) continue;
			byElem[elem, n] = new SmmDCLPile(pos, elem, rows[pos].distance, false, v, g);
			tot += v; n += 1; if (n >= rem) break;
		}
		if (tot > 0.0) { cands[count(cands)] = elem; gain[elem] = tot; cost[elem] = pr; }
	}
	string [int] order = smmDCSPotionOrderFrom(cands, gain, cost, max(0, cap - spent));
	foreach _, e in order if (byElem contains e) foreach _, p in byElem[e] pilesOut[count(pilesOut)] = p;
	return order;
}
SmmDCLPile [int] smmDCLWithPotionDuePilesNow(SmmDCLPile [int] basePiles, boolean cachedOnly) {
	if (!smmDCLSwitch(kSmmDCSwitchResistBoost) || !smmDCLHasLiveMap()) return basePiles;
	SmmDCLPile [int] out; boolean [string] seen;
	foreach i, p in basePiles { out[count(out)] = p; seen[p.pos] = true; }
	SmmDCLPile [int] due; smmDCLRankedPotionElemsNow(cachedOnly, due);
	foreach i, p in due if (!(seen contains p.pos)) { out[count(out)] = p; seen[p.pos] = true; }
	return out;
}
boolean smmDCLRowMatchesPile(SmmDCLMapRow [string] rows, string pos, string elem) { return elem != "" && (rows contains pos) && !rows[pos].spent && rows[pos].poiKey == "trial" && smmDCLPileElement(rows[pos].poiTitle) == elem; }
string smmDCLShortRestoreReasonFrom(string elem, string status, int haveNow, int capNow) {
	int need = smmDCSSeenShortNeedFrom(status); if (need <= 0 || elem == "" || haveNow >= need) return "";
	if (smmDCSSeenShortHasBaseFrom(status)) {
		string r = smmDCLFormatResDefer(elem, need, smmDCSSeenShortHaveFrom(status), smmDCSSeenShortCapFrom(status));
		return smmDCLDeferredStillActive(r, haveNow, capNow, 0, 0) ? r : "";
	}
	return smmDCLFormatResDefer(elem, need, haveNow, capNow);
}
void smmDCLApplyPotionConfirm(string elem, int bestHave) {
	if (!smmDCLHasLiveMap()) return;
	SmmDCLMapRow [string] rows = smmDCLMapRows(); SmmDCSUnknownSeen [string] seen = smmDCLUnknownSeenNow();
	string [string] batch; string [int] stale;
	int have = numeric_modifier(elem + " Resistance").to_int(); int cap = smmDCLResCapabilityScore(elem);
	item pot = smmDCItem(smmDCSResistPotion(elem)); effect eff = pot == $item[none] ? $effect[none] : effect_modifier(pot, "Effect");
	int pb = (eff != $effect[none] && have_effect(eff) > 0) ? 9 : 0;
	int bH = max(0, have - pb); if (bestHave > 0) bH = max(bH, max(0, bestHave - 9)); int bC = max(0, cap - pb);
	foreach pos, e in seen {
		if (e.element != elem || e.status != "") continue;
		if (!smmDCLRowMatchesPile(rows, pos, elem)) { stale[count(stale)] = pos; continue; }
		int need = smmDCSShortNeedFrom(e.yield); seen[pos].status = smmDCSFormatShortStatusFrom(need, bH, bC);
		if (bH < need) batch[pos] = smmDCLFormatResDefer(elem, need, bH, bC);
	}
	foreach i, pos in stale remove seen[pos];
	smmDCLSaveUnknownSeen(seen); smmDCLDeferBatch(batch);
}
void smmDCLApplyPotionConfirm(string elem) { smmDCLApplyPotionConfirm(elem, 0); }
void smmDCLDeferSeenShortNow() {
	if (!smmDCLHasLiveMap()) return;
	SmmDCLMapRow [string] rows = smmDCLMapRows(); SmmDCSUnknownSeen [string] seen = smmDCLUnknownSeenNow();
	string [string] def = smmDCLDeferredMap(); string [string] batch; string [int] stale; int [string] haves; int [string] caps;
	foreach pos, e in seen {
		int need = smmDCSSeenShortNeedFrom(e.status); if (need <= 0 || e.element == "") continue;
		if (!smmDCLRowMatchesPile(rows, pos, e.element)) { stale[count(stale)] = pos; continue; }
		if (def contains pos) continue;
		if (!(haves contains e.element)) { haves[e.element] = numeric_modifier(e.element + " Resistance").to_int(); caps[e.element] = smmDCLResCapabilityScore(e.element); }
		string r = smmDCLShortRestoreReasonFrom(e.element, e.status, haves[e.element], caps[e.element]); if (r != "") batch[pos] = r;
	}
	if (count(stale) > 0) { foreach i, pos in stale remove seen[pos]; smmDCLSaveUnknownSeen(seen); }
	smmDCLDeferBatch(batch);
}
void smmDCLJointOtherNow(string [int] liveVeins, int otherCap, float stopFloor, float [int] veinValsOut, float [int] roomValsOut, int [int] roomCapsOut);
float [int] smmDCLRemainingOtherValuesNow(boolean bounded, int stopAt, float floor) {
	int otherCap = smmDCLActiveOtherBudget(bounded, stopAt); float [int] out; if (otherCap <= 0) return out;
	string [int] liveVeins; if (smmDCLHasLiveMap()) liveVeins = smmDCLExecutableVeins();
	float [int] vv; float [int] rv; int [int] rc; smmDCLJointOtherNow(liveVeins, otherCap, floor, vv, rv, rc);
	float [int] all; foreach i, v in vv if (v >= floor) all[count(all)] = v;
	foreach i, v in rv { int c = min(otherCap, (rc contains i) ? max(0, rc[i]) : 0); for (int j = 0; j < c; j++) all[count(all)] = v; }
	foreach i, v in smmDCSSortedDesc(all) { if (count(out) >= otherCap) break; out[count(out)] = v; }
	return out;
}

string smmDCLPotionFinish(string task, string elem, string potionName, int revisits, int collected, int bestHave, string detail) {
	string verdict = smmDCSPotionVerdictFrom(revisits, collected, bestHave);
	if (verdict == "confirmed") smmDCLApplyPotionConfirm(elem, bestHave);
	else if (verdict == "negative") {
		SmmDCSUnknownSeen [string] seen = smmDCLUnknownSeenNow();
		foreach pos, t in smmDCSPotionTriedFrom(smmDGet(kSmmDCLPotionTriedKey), smmDEpoch(), elem)
			if (t.have >= kSmmDCSResistTarget && t.outcome != "collected" && (seen contains pos) && seen[pos].status == "") seen[pos].status = "neg";
		smmDCLSaveUnknownSeen(seen);
	}
	smmDLog(task, "NOTE", "potion test (" + elem + ", " + potionName + "): " + verdict + ", " + collected + "/" + revisits + " collected, best res " + bestHave + (detail != "" ? " (" + detail + ")" : ""));
	smmDCLMarkPotionTest(elem, verdict); return verdict;
}

boolean smmDCLPotionTests(string task, boolean bounded, int stopAt, int hpFloor) {
	string epoch = smmDEpoch(); boolean spOn = smmDCLSplitOn();
	SmmDCLPile [int] unusedDue; string [int] order = smmDCLRankedPotionElemsNow(false, unusedDue);
	boolean [string] inOrder; foreach i, e in order inOrder[e] = true;
	foreach elem in $strings[hot, cold, stench, spooky, sleaze] if (!(inOrder contains elem) && smmDCLPotionTestStatusFor(elem).starts_with("started")) order[count(order)] = elem;
	foreach _, elem in order {
		string status = smmDCLPotionTestStatusFor(elem); boolean resumed = status.starts_with("started");
		if (status != "" && !resumed) continue;
		int [int] sP = smmDCSPotionProgressFrom(status);
		SmmDCSPotionTry [string] tb = smmDCSPotionTriedFrom(smmDGet(kSmmDCLPotionTriedKey), epoch, elem);
		int [int] tP = smmDCSPotionProgressFromTried(tb);
		int [int] prog; for (int pi = 0; pi < 3; pi++) prog[pi] = max(sP[pi], tP[pi]);
		string [int] rawDue; float [string] dueVal;
		SmmDCLMapRow [string] dueRows = smmDCLMapRows(); float dueAsk = spOn ? smmDCLGemAskNow(elem, false) : smmDCLGemValue(elem);
		int curNeed = spOn ? smmDCLMuseumNeedNow(elem) : 0;
		float dueRepl = curNeed > 0 ? smmDCLGemReplacementNow(elem, false) : 0.0; float splitFloor = smmDCLFloorNow();
		foreach j, pos in smmDCLPotionDuePositions(elem) {
			if (tb contains pos) continue;
			float gems = (dueRows contains pos) ? smmDCLPileGems(pos, dueRows[pos].distance) : 0.0;
			float v = spOn ? smmDCSGemBatchValueFrom(gems, curNeed, dueRepl, dueAsk) : gems * dueAsk;
			if (!smmDCSPotionPileEligibleFrom(v, splitFloor)) continue;
			rawDue[count(rawDue)] = pos; dueVal[pos] = v;
		}
		item pot = smmDCItem(smmDCSResistPotion(elem)); effect eff = pot == $item[none] ? $effect[none] : effect_modifier(pot, "Effect");
		if (resumed && (count(rawDue) == 0 || prog[0] >= 3 || eff == $effect[none] || have_effect(eff) <= 0)) {
			if (prog[0] > 0) smmDCLPotionFinish(task, elem, pot.to_string(), prog[0], prog[1], prog[2], "resumed");
			else { smmDLog(task, "NOTE", "potion test (" + elem + "): resumed with no revisits/effect"); smmDCLMarkPotionTest(elem, "interrupted"); }
			continue;
		}
		if (count(rawDue) == 0) continue;
		int stepBudget = smmDCLActiveStepBudget(bounded, stopAt);
		if (stepBudget <= 0) { if (resumed && prog[1] > 0) smmDCLPotionFinish(task, elem, pot.to_string(), prog[0], prog[1], prog[2], "resumed"); continue; }
		if (smmDSecondsToRollover() < smmDSettingInt("rolloverBufferMin") * 60) return true;
		int tieLimit = smmDCLTieLimitNow(); int tieFloor = smmDCLFloorIntNow(); float [int] otherVals;
		int admit = min(max(0, 3 - prog[0]), count(rawDue));
		if (smmDCLSplitOn()) {
			float [int] candVals; foreach j, pos in rawDue candVals[j] = dueVal[pos];
			otherVals = smmDCLRemainingOtherValuesNow(bounded, stopAt, splitFloor);
			admit = smmDCSPotionAdmitCountFrom(candVals, otherVals, max(0, 3 - prog[0]), stepBudget, tieFloor, tieLimit, smmDCLTiesUsedNow());
		}
		if (admit <= 0) {
			if (resumed) {
				if (prog[1] > 0) smmDCLPotionFinish(task, elem, pot.to_string(), prog[0], prog[1], prog[2], "resumed");
				else if (eff != $effect[none] && have_effect(eff) > 0 && count(rawDue) > 0) continue;
				else if (prog[0] > 0) smmDCLPotionFinish(task, elem, pot.to_string(), prog[0], prog[1], prog[2], "resumed");
				else smmDCLMarkPotionTest(elem, "interrupted");
			}
			continue;
		}
		if (pot == $item[none] || eff == $effect[none]) { smmDCLMarkPotionTest(elem, "nopotion"); continue; }
		if (!smmDCLDress("pile", elem)) { if (!smmDCLCheckNoRestSpent("potion test dress")) return false; smmDLog(task, "NOTE", "potion test (" + elem + "): maximize failed; testing anyway"); }
		if (!smmDCLCheckNoRestSpent("potion test dress")) return false;
		if (my_maxhp() < hpFloor) {
			int hpCap = smmDCLHpCapabilityScore(); string [string] hpBatch;
			for (int j = 0; j < admit && j < count(rawDue); j++) hpBatch[rawDue[j]] = smmDCLFormatHpDefer(hpFloor, my_maxhp(), hpCap);
			smmDCLDeferBatch(hpBatch); smmDLog(task, "NOTE", "potion test (" + elem + "): max HP " + my_maxhp() + " < " + hpFloor + "; deferred " + admit);
			if (resumed && prog[1] > 0) smmDCLPotionFinish(task, elem, pot.to_string(), prog[0], prog[1], prog[2], "resumed");
			continue;
		}
		if (!resumed) smmDCLMarkPotionTest(elem, "started:0:0:0");
		if (eff == $effect[none] || have_effect(eff) <= 0) {
			if (!(item_amount(pot) > 0 && smmMuseumSpareCopies(pot) > 0)) {
				int spent = max(0, smmDGet(kSmmDCLResistSpentKey).to_int()); int price = mall_price(pot); int cap = smmDSettingInt("crimboResistBoostCap");
				if (!smmDCSPotionAffordableFrom(price, spent, cap)) { smmDLog(task, "NOTE", "potion test (" + elem + "): " + pot + " over cap"); smmDCLMarkPotionTest(elem, "budget"); continue; }
				int meatBefore = my_meat(); int allow = max(0, cap - spent); smmDSet(kSmmDCLResistSpentKey, (spent + allow).to_string());
				int got = smmSpendGuardedBuy(1, pot, allow, "Crimbo potion test (" + elem + ")");
				smmDSet(kSmmDCLResistSpentKey, (spent + max(0, meatBefore - my_meat())).to_string());
				if (got <= 0 || item_amount(pot) <= 0) { smmDLog(task, "NOTE", "potion test (" + elem + "): could not buy " + pot); smmDCLMarkPotionTest(elem, "nobuy"); continue; }
			}
			if (!use(1, pot) || eff == $effect[none] || have_effect(eff) <= 0) { smmDLog(task, "NOTE", "potion test (" + elem + "): could not activate " + pot); smmDCLMarkPotionTest(elem, "nouse"); continue; }
		}
		SmmDCLMapRow [string] rows = smmDCLMapRows();
		int rev = prog[0]; int col = prog[1]; int bH = prog[2]; int triedNow = 0; boolean admitBlocked = false; buffer haves;
		foreach j, pos in rawDue {
			if (eff == $effect[none] || have_effect(eff) <= 0) break;
			int stepNow = smmDCLActiveStepBudget(bounded, stopAt); if (rev >= 3 || stepNow <= 0) break;
			float posG = (rows contains pos) ? smmDCLPileGems(pos, rows[pos].distance) : 0.0;
			int needNow = smmDCLSplitOn() ? smmDCLMuseumNeedNow(elem) : 0;
			float posVal = spOn ? smmDCSGemBatchValueFrom(posG, needNow, needNow > 0 ? smmDCLGemReplacementNow(elem, false) : 0.0, dueAsk) : dueVal[pos];
			if (!smmDCSPotionPileEligibleFrom(posVal, splitFloor)) continue;
			if (spOn) {
				if (triedNow > 0) otherVals = smmDCLRemainingOtherValuesNow(bounded, stopAt, splitFloor);
				float [int] oneCand = {0: posVal};
				if (smmDCSPotionAdmitCountFrom(oneCand, otherVals, 1, stepNow, tieFloor, tieLimit, smmDCLTiesUsedNow()) <= 0) { admitBlocked = true; break; }
			}
			boolean atTie = tieLimit >= 0 && posVal < tieFloor + 1.0;
			if (atTie && smmDCLTiesUsedNow() >= tieLimit) { admitBlocked = true; break; }
			smmDRequireEpoch(epoch);
			if (smmDSecondsToRollover() < smmDSettingInt("rolloverBufferMin") * 60) { smmDCLStop("within rollover buffer", false); return false; }
			if (have_effect($effect[Beaten Up]) > 0) { smmDCLStop("Beaten Up before a potion-test pile", true); return false; }
			if (my_maxhp() < hpFloor) { smmDCLDeferPos(pos, smmDCLFormatHpDefer(hpFloor, my_maxhp(), smmDCLHpCapabilityScore())); continue; }
			if (my_hp() < min(my_maxhp(), hpFloor * 2) && !smmSpendRestoreOwnedHP(min(my_maxhp(), hpFloor * 2))) { smmDCLStop("HP recovery before potion-test pile failed", true); return false; }
			if (!smmDCLCheckNoRestSpent("potion test HP restore")) return false;
			float dist = (rows contains pos) ? rows[pos].distance : 0.0;
			int have = numeric_modifier(elem + " Resistance").to_int(); bH = max(bH, have); int t0 = my_turncount();
			string out = smmDCLPickPileOutcome(new SmmDCLPile(pos, elem, dist, false, 0.0, smmDCLPileGems(pos, dist)), hpFloor);
			if (atTie && my_turncount() > t0) smmDCLNoteTieTurn();
			rev += 1; triedNow += 1; if (out == "collected") col += 1;
			smmDSet(kSmmDCLPotionTriedKey, smmDCSPotionTriedAddFrom(smmDGet(kSmmDCLPotionTriedKey), epoch, elem, pos, have, out));
			smmDCLMarkPotionTest(elem, "started:" + rev + ":" + col + ":" + bH);
			haves.append((length(haves) > 0 ? " " : "") + pos + ":have=" + have + ":" + out);
			if (!smmDCLCheckNoRestSpent("potion test pile")) return false;
			if (current_round() != 0 || handling_choice()) { smmDCLStop("potion-test pile at " + pos + " left fight/choice open", true); return false; }
			if (have_effect($effect[Beaten Up]) > 0 || my_hp() < hpFloor) { smmDCLStop("potion-test pile left " + my_hp() + " HP", true); return false; }
		}
		int effBudget = (eff == $effect[none] || have_effect(eff) <= 0) ? 1 : (admitBlocked ? 0 : smmDCLActiveStepBudget(bounded, stopAt));
		if (!smmDCSPotionShouldFinishFrom(rev, col, max(0, count(rawDue) - triedNow), effBudget)) continue;
		smmDCLPotionFinish(task, elem, pot.to_string(), rev, col, bH, haves.to_string());
	}
	return true;
}

record SmmDCLRoomCand { string place; string element; float baseVal; float gm; float ask; float repl; };

// Joint Museum allocation across piles, veins, rooms within otherCap (<0 unbounded).
void smmDCLJointMuseumAllocateFrom(SmmDCLPile [int] piles, string [int] vE, float [string] ask,
		int [string] nIn, float [string] repl, SmmDCLRoomCand [int] rC, int [string] pRemIn,
		boolean spOn, float sFl, int oCap, float [int] pVO, boolean [int] pGO,
		float [int] vVO, float [int] rVO, int [int] rCO, float [int] pBI, float oRef, boolean aSw) {
	SmmDCLRoomCand [int] all; int [int] kind; boolean [int] isG; int [int] pI; int [int] vI; int [string] pRem;
	foreach i, p in piles {
		pBI[i] = -1.0;
		float a = (ask contains p.element) ? ask[p.element] : 0.0;
		int n0 = (nIn contains p.element) ? nIn[p.element] : 0;
		float r = (repl contains p.element) ? repl[p.element] : 0.0;
		if (spOn) { if (a <= 0.0 && (n0 <= 0 || r <= 0.0)) continue; } else if (p.value <= 0.0) continue;
		string k = p.giant ? "__giant__" : ("__pile__" + i); pRem[k] = 1; int idx = count(all);
		all[idx] = spOn ? new SmmDCLRoomCand(k, p.element, p.gems * a, p.gems, a, r) : new SmmDCLRoomCand(k, p.element, p.value, 0.0, 0.0, 0.0);
		kind[idx] = 0; isG[idx] = p.giant; pI[idx] = i;
	}
	foreach i, e in vE {
		vVO[i] = -1.0; if (e == "") continue;
		float a = (ask contains e) ? ask[e] : 0.0; int n0 = (nIn contains e) ? nIn[e] : 0; float r = (repl contains e) ? repl[e] : 0.0;
		if (a <= 0.0 && (n0 <= 0 || r <= 0.0)) continue;
		string k = "__vein__" + i; pRem[k] = 1; int idx = count(all);
		all[idx] = new SmmDCLRoomCand(k, e, kSmmDCSVeinGems * a, kSmmDCSVeinGems, a, r);
		kind[idx] = 1; vI[idx] = i;
	}
	foreach i, c in rC {
		if (!(pRemIn contains c.place) || pRemIn[c.place] <= 0) continue;
		pRem[c.place] = pRemIn[c.place]; int idx = count(all); all[idx] = c; kind[idx] = 2;
	}
	float [string] remN; foreach e, n in nIn if (n > 0) remN[e] = n.to_float();
	int remO = oCap;
	while (true) {
		int bI = -1; float bV = -1000000000000.0; int bT = 0; float bU = 0.0;
		foreach i, c in all {
			int rem = (pRem contains c.place) ? pRem[c.place] : 0; if (rem <= 0) continue;
			if (kind[i] >= 1 && oCap >= 0) { if (remO <= 0) continue; rem = min(rem, remO); }
			float need = (spOn && (remN contains c.element)) ? remN[c.element] : 0.0;
			float v = c.baseVal; int tk = rem; float gu = 0.0;
			if (spOn && need > 0.0001 && c.gm > 0.0 && c.repl > c.ask) {
				if (kind[i] < 2) { float u = min(c.gm, need); v = c.baseVal + u * (c.repl - c.ask); tk = 1; gu = u; }
				else {
					int ff = floor(need / c.gm);
					if (ff > 0) { v = c.baseVal + c.gm * (c.repl - c.ask); tk = min(rem, ff); gu = tk * c.gm; }
					else { v = c.baseVal + min(c.gm, need) * (c.repl - c.ask); tk = 1; gu = need; }
				}
			}
			if (v >= sFl && (bI < 0 || v > bV + 0.0001)) { bI = i; bV = v; bT = tk; bU = gu; }
		}
		if (bI < 0 || bT <= 0) break;
		if (aSw && spOn && kind[bI] == 2 && bU > 0.0001) {
			SmmDCLRoomCand bc = all[bI]; float altB = bc.baseVal;
			foreach k, ck in all if (kind[k] == 2 && ck.place == bc.place && ck.baseVal > altB) altB = ck.baseVal;
			if (altB > bc.baseVal + 0.0001) {
				float eN = (remN contains bc.element) ? remN[bc.element] : 0.0;
				float sU = min(bc.gm, eN); float refV = max(0.0, oRef);
				int swI = -1; float swV = 0.0; float swU = 0.0; float swP = bV;
				foreach j, cj in all {
					if (j == bI || cj.element != bc.element || cj.gm <= 0.0 || cj.repl <= cj.ask || (kind[j] == 2 && cj.place == bc.place)) continue;
					int jR = (pRem contains cj.place) ? pRem[cj.place] : 0;
					if (jR <= 0 || (kind[j] >= 1 && oCap >= 0 && remO < 2)) continue;
					float uF = min(cj.gm, eN); float vj = cj.baseVal + uF * (cj.repl - cj.ask);
					float vjA = cj.baseVal + min(cj.gm, max(0.0, eN - sU)) * (cj.repl - cj.ask);
					float pr = vj + altB;
					if (vj >= sFl && pr > bV + max(vjA, refV) + 0.0001 && (swI < 0 || pr > swP + 0.0001)) { swI = j; swV = vj; swU = uF; swP = pr; }
				}
				if (swI >= 0) { bI = swI; bV = swV; bT = 1; bU = swU; }
				else if (bT > 1) { bT = 1; bU = sU; }
			}
		}
		SmmDCLRoomCand ch = all[bI];
		if (kind[bI] == 0) { int po = count(pVO); pVO[po] = bV; pGO[po] = (isG contains bI) && isG[bI]; pBI[pI[bI]] = bV; }
		else if (kind[bI] == 1) { vVO[vI[bI]] = bV; if (oCap >= 0) remO = max(0, remO - bT); }
		else {
			int ri = count(rVO);
			if (ri > 0 && rVO[ri - 1] - bV < 0.0001 && bV - rVO[ri - 1] < 0.0001) rCO[ri - 1] += bT;
			else { rVO[ri] = bV; rCO[ri] = bT; }
			if (oCap >= 0) remO = max(0, remO - bT);
		}
		pRem[ch.place] = max(0, pRem[ch.place] - bT);
		if (bU > 0.0 && (remN contains ch.element)) remN[ch.element] = max(0.0, remN[ch.element] - bU);
	}
}
void smmDCLJointMuseumAllocateFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask,
		int [string] elemNeedIn, float [string] repl, SmmDCLRoomCand [int] roomCands, int [string] placeRemIn,
		boolean splitOn, float stopFloor, int otherCap, float [int] pileValsOut, boolean [int] pileGiantOut,
		float [int] veinValsOut, float [int] roomValsOut, int [int] roomCapsOut) {
	float [int] unusedByIdx;
	smmDCLJointMuseumAllocateFrom(piles, veinElems, ask, elemNeedIn, repl, roomCands, placeRemIn, splitOn, stopFloor, otherCap, pileValsOut, pileGiantOut, veinValsOut, roomValsOut, roomCapsOut, unusedByIdx, max(0.0, stopFloor), true);
}
SmmDCLPile [int] smmDCLJointPilesFrom(SmmDCLPile [int] piles, string [int] veinElems, float [string] ask,
		int [string] elemNeedIn, float [string] repl, SmmDCLRoomCand [int] roomCands, int [string] placeRemIn,
		boolean splitOn, int otherCap, boolean allowSwap) {
	float [int] pv; boolean [int] pg; float [int] vv; float [int] rv; int [int] rc; float [int] byIdx;
	smmDCLJointMuseumAllocateFrom(piles, veinElems, ask, elemNeedIn, repl, roomCands, placeRemIn, splitOn, -1000000000.0, otherCap, pv, pg, vv, rv, rc, byIdx, smmDCLOutsideRefNow(), allowSwap);
	SmmDCLPile [int] out;
	foreach i, p in piles {
		float v = (byIdx contains i) ? byIdx[i] : -1.0;
		if (p.giant && v < 0.0 && splitOn) { float a = (ask contains p.element) ? ask[p.element] : 0.0; if (a > 0.0) v = p.gems * a; }
		out[count(out)] = new SmmDCLPile(p.pos, p.element, p.distance, p.giant, v, p.gems);
	}
	sort out by -(value.value - value.distance / 1000.0);
	return out;
}
void smmDCLRoomCandidatesNow(boolean splitOn, float [string] askCache, int [string] needCache, float [string] replCache,
		SmmDCLRoomCand [int] cands, int [string] placeRem) {
	smmDCLPool();
	foreach i, room in smmDCLExecutableRooms() {
		if (!smmDCLElementOk(room.element)) continue;
		string place = smmDCLPlaceKey(smmDCLPlace(room.name));
		if (place == "" || (room.element != "physical" && smmDCLNoHot)) continue;
		int rem = max(0, smmDCLRoomCapOf(room) - smmDGet("_smm.daily.crimboFights." + place).to_int());
		if (rem <= 0) continue;
		placeRem[place] = rem;
		float ask = 0.0; float repl = 0.0;
		if (splitOn) {
			if (!(askCache contains room.element)) askCache[room.element] = smmDCLGemAskNow(room.element, false);
			ask = askCache[room.element];
			if (!(needCache contains room.element)) needCache[room.element] = smmDCLMuseumNeedNow(room.element);
			if (needCache[room.element] > 0) {
				if (!(replCache contains room.element)) replCache[room.element] = smmDCLGemReplacementNow(room.element, false);
				repl = replCache[room.element];
			}
		}
		cands[count(cands)] = new SmmDCLRoomCand(place, room.element, splitOn ? smmDCLValueOf(room, ask) : smmDCLValueOf(room), max(0, smmDCLGemMonsters(room.name)) * 0.49 / 3.0, ask, repl);
	}
}
void smmDCLCollectJointInputsNow(boolean splitOn, SmmDCLPile [int] piles, string [int] liveVeins,
		string [int] veinElems, float [string] ask, int [string] need, float [string] repl,
		SmmDCLRoomCand [int] rCands, int [string] placeRem) {
	if (splitOn) foreach i, p in piles {
		if (p.element == "" || (ask contains p.element) || smmDCLElementGem(p.element) == "") continue;
		ask[p.element] = smmDCLGemAskNow(p.element, false);
		need[p.element] = smmDCLMuseumNeedNow(p.element);
		repl[p.element] = need[p.element] > 0 ? smmDCLGemReplacementNow(p.element, false) : 0.0;
	}
	if (smmDCLHasLiveMap() && count(liveVeins) > 0) {
		SmmDCLMapRow [string] rows = smmDCLMapRows();
		foreach i, pos in liveVeins {
			string e = (rows contains pos) ? rows[pos].element.to_lower_case() : "";
			veinElems[i] = e;
			if (e == "" || (ask contains e) || smmDCLElementGem(e) == "") continue;
			ask[e] = splitOn ? smmDCLGemAskNow(e, false) : smmDCLGemValue(e);
			need[e] = splitOn ? smmDCLMuseumNeedNow(e) : 0;
			repl[e] = (splitOn && need[e] > 0) ? smmDCLGemReplacementNow(e, false) : 0.0;
		}
	}
	smmDCLRoomCandidatesNow(splitOn, ask, need, repl, rCands, placeRem);
}
void smmDCLJointOtherNow(string [int] liveVeins, int otherCap, float stopFloor, float [int] veinValsOut, float [int] roomValsOut, int [int] roomCapsOut) {
	boolean splitOn = smmDCLSplitOn(); SmmDCLPile [int] noPiles;
	string [int] veinElems; float [string] ask; int [string] need; float [string] repl; SmmDCLRoomCand [int] rCands; int [string] placeRem;
	smmDCLCollectJointInputsNow(splitOn, noPiles, liveVeins, veinElems, ask, need, repl, rCands, placeRem);
	float [int] unusedPV; boolean [int] unusedPG; float [int] unusedByIdx;
	smmDCLJointMuseumAllocateFrom(noPiles, veinElems, ask, need, repl, rCands, placeRem, splitOn, stopFloor, otherCap, unusedPV, unusedPG, veinValsOut, roomValsOut, roomCapsOut, unusedByIdx, smmDCLOutsideRefNow(), smmDCLSplitSwapNow());
}
void smmDCLRoomValuesNow(float [int] roomVals, int [int] roomCaps, float stopFloor) {
	string [int] noVeins; float [int] unusedVV;
	smmDCLJointOtherNow(noVeins, -1, stopFloor, unusedVV, roomVals, roomCaps);
}
float smmDCLVaporNext5From(boolean splitOn, boolean solved, float x5, float computed) { return (splitOn && solved) ? kSmmDCVaporAdventures * max(0.0, x5) : computed; }
float smmDCLVaporNext5Now(float computed) { SmmDCSplitState st = smmDCLSplitStateNow(); return smmDCLVaporNext5From(smmDCLSplitOn(), st.ok, st.x5, computed); }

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
			if (gv > 0.0) vv = smmDCLVeinValue(kSmmDCSVeinGems, gv); // 4.0 gems a vein (#390 2.4; was 3.0)
		}
		veinVals[count(veinVals)] = vv;
	}
	float [int] roomVals;
	int [int] roomCaps;
	if (otherCapRemaining > 0) smmDCLRoomValuesNow(roomVals, roomCaps, stopFloor);
	return smmDCLDeferredVaporValueAll(piles, pileStartIdx, veinVals, 0, roomVals, roomCaps,
		capRemaining, otherCapRemaining, stopFloor, fallbackTurnVal, shortDistByKey, smmDGet(kSmmDCLGiantKey) == "true");
}

SmmDCLPile [int] smmDCLJointPilesNow(int otherCap) {
	SmmDCLPile [int] base = smmDCLExecutablePiles(); if (!smmDCLSplitOn() || count(base) == 0) return base;
	boolean [string] ordPos; foreach i, p in base ordPos[p.pos] = true;
	SmmDCLPile [int] piles = smmDCLWithPotionDuePilesNow(base, false);
	string [int] liveVeins; if (smmDCLHasLiveMap()) liveVeins = smmDCLExecutableVeins();
	string [int] veinElems; float [string] ask; int [string] need; float [string] repl; SmmDCLRoomCand [int] rCands; int [string] placeRem;
	smmDCLCollectJointInputsNow(true, piles, liveVeins, veinElems, ask, need, repl, rCands, placeRem);
	SmmDCLPile [int] all = smmDCLJointPilesFrom(piles, veinElems, ask, need, repl, rCands, placeRem, true, otherCap, smmDCLSplitSwapNow());
	SmmDCLPile [int] out; foreach i, p in all if (ordPos contains p.pos) out[count(out)] = p;
	return out;
}
float [int] smmDCLRankedValuesNow(int maxTurns, float outsideRef, boolean allowSwap) {
	boolean splitOn = smmDCLSplitOn();
	SmmDCLPile [int] piles = smmDCLWithPotionDuePilesNow(smmDCLExecutablePiles(), false);
	string [int] liveVeins; if (smmDCLHasLiveMap()) liveVeins = smmDCLExecutableVeins();
	string [int] veinElems; float [string] ask; int [string] need; float [string] repl; SmmDCLRoomCand [int] rCands; int [string] placeRem;
	smmDCLCollectJointInputsNow(splitOn, piles, liveVeins, veinElems, ask, need, repl, rCands, placeRem);
	float [int] pv; boolean [int] pg; float [int] vv; float [int] rv; int [int] rc; float [int] unusedByIdx;
	int otherCap = smmDCLOtherBudget(max(0, maxTurns), smmDCTurns(), smmDCLSpent(), smmDCLPileSpent());
	smmDCLJointMuseumAllocateFrom(piles, veinElems, ask, need, repl, rCands, placeRem, splitOn, -1000000000.0, otherCap, pv, pg, vv, rv, rc, unusedByIdx, outsideRef, allowSwap);
	return smmDCSRankedFrom(pv, pg, vv, rv, rc, maxTurns, otherCap);
}
float [int] smmDCLRankedValuesNow(int maxTurns) { return smmDCLRankedValuesNow(maxTurns, 0.0, true); }
float smmDCLSplitExtrasNow() {
	string epoch = smmDEpoch(); string [int] base = split_string(smmDGet(kSmmDCLSplitWorkerBaseKey), "\\|");
	boolean known = count(base) == 2 && base[0] == epoch && is_integer(base[1]);
	return smmDCSExtrasFrom(smmDSettingInt("crimboGarboExtras"), smmDTaskPending("garbo.final"), known, known ? base[1].to_int() : 0, max(0, smmDGet("_smm.daily.garboWorkerTurns").to_int()));
}
record SmmDCLOutside { boolean paid; float voa; float ticket; float extras; };
SmmDCLOutside smmDCLOutsideNow() {
	boolean paid = !smmDCSHasNoBarfFrom(smmDSetting("garboArgs"));
	float voa = smmDCSOutsideVoaFrom(smmDCEffectiveTurnValue().to_float(), paid);
	boolean acc = get_property("stenchAirportAlways") == "true" || get_property("_stenchAirportToday") == "true";
	return new SmmDCLOutside(paid, voa, smmDCSTicketFrom(acc, false, acc ? 0 : mall_price($item[one-day ticket to Dinseylandfill])), paid ? smmDCLSplitExtrasNow() : 0.0);
}
boolean smmDCLOutsideGarboProfitableNow(int remTurns) {
	if (remTurns <= 0) return false;
	SmmDCLOutside o = smmDCLOutsideNow();
	return !smmDCSMapDownSkipGarboFrom(true, remTurns, o.voa, o.extras, o.ticket);
}
SmmDCSplit smmDCLSolveSplitNow(string task, string phase, int turns) {
	string epoch = smmDEpoch(); clear(smmDCLHaircutFrozen); smmDCLHaircutLoaded = true; int t = max(0, turns);
	if (current_round() == 0 && !handling_choice()) smmDCLRefreshMap(false);
	if (smmDCLSwitch(kSmmDCSwitchResistBoost)) smmDCLDeferSeenShortNow();
	SmmDCLOutside o = smmDCLOutsideNow(); float [int] rNo; float [int] rSw;
	float expMin = smmDCSExplicitMinFrom(smmDGet("smm.daily.crimboStopValue"));
	float outRef = (o.paid && o.ticket <= 0.0) ? o.voa : 0.0;
	smmDCLSolvingSplit = true;
	try {
		rNo = smmDCSRankedAtLeastFrom(smmDCLRankedValuesNow(t + kSmmDCVaporAdventures, outRef, false), expMin);
		rSw = smmDCSRankedAtLeastFrom(smmDCLRankedValuesNow(t + kSmmDCVaporAdventures, outRef, true), expMin);
	} finally { smmDCLSolvingSplit = false; }
	SmmDCSplit sNo = smmDCSTurnSplitFrom(rNo, t, o.voa, o.extras, o.ticket);
	SmmDCSplit sSw = smmDCSTurnSplitFrom(rSw, t, o.voa, o.extras, o.ticket);
	boolean useSwap = sSw.objective > sNo.objective + 0.0001;
	SmmDCSplit s = useSwap ? sSw : sNo; float [int] ranked = useSwap ? rSw : rNo;
	float x = smmDCSExtraValuePairFrom(rNo, rSw, t, o.voa, o.extras, o.ticket, 1);
	float x5 = smmDCSExtraValuePairFrom(rNo, rSw, t, o.voa, o.extras, o.ticket, kSmmDCVaporAdventures);
	if (phase == "labyrinth") {
		string [int] base = split_string(smmDGet(kSmmDCLSplitWorkerBaseKey), "\\|");
		if (count(base) != 2 || base[0] != epoch) smmDSet(kSmmDCLSplitWorkerBaseKey, epoch + "|" + max(0, smmDGet("_smm.daily.garboWorkerTurns").to_int()));
	}
	smmDSet(kSmmDCLSplitKey, smmDCSFormatSplit(epoch, phase, s, x, x5, smmDCLSpent(), smmDCSTiesFrom(ranked, s.k, s.outside)));
	smmDSet(kSmmDCLSplitSwapKey, smmDCLSplitIdNow() + "|" + (useSwap ? "1" : "0"));
	smmDCLPileTurnsCache = -1; smmDCLHaircutPersist();
	smmDLog(task, "NOTE", "turn split (" + phase + "): T=" + s.turns + " k=" + s.k + " O=" + round(s.outside)
		+ " X=" + round(x) + " X5=" + round(x5) + " VOA=" + round(o.voa) + " ticket=" + round(o.ticket)
		+ " extras=" + round(o.extras) + " objective=" + round(s.objective) + " ranked=" + count(ranked) + (s.k > 0 && count(ranked) > 0 ? " top=" + round(ranked[0]) : ""));
	if (smmDCSFloorOverrideFrom(true, true, s.outside, smmDGet("smm.daily.crimboStopValue"), round(o.voa)))
		smmDLog(task, "NOTE", "smm.daily.crimboStopValue " + smmDGet("smm.daily.crimboStopValue") + " overrides O " + round(s.outside));
	return s;
}
boolean smmDCLDeferredVaporExhaustionAllowed(boolean vaporRetried, boolean bounded, int usableLabTurns) { return !vaporRetried && !bounded && usableLabTurns > 0; }
int smmDCLTryVaporStepNow(string epoch, SmmDCLPile [int] piles, int pIdx, string [int] veins, int vIdx, float floor, boolean needOther) {
	int uT = smmDCLDeferredVaporUsableTurnsNow();
	int oCR = min(uT, max(0, smmDCTurns() - max(0, smmDCLSpent() - smmDCLPileSpent())));
	if (uT <= 0 || (needOther && oCR <= 0) || !smmDCVaporDeferredPendingNow(epoch)) return 0;
	float n5 = smmDCLDeferredVaporValueNow(piles, pIdx, veins, vIdx, uT, oCR, floor, smmDCEffectiveTurnValue().to_float(), smmDCLPileShort);
	return (n5 > 0.0 && smmDCVaporRetryDeferred(n5)) ? 2 : 1;
}
int smmDCLRefreshSplitNow(string task, boolean bounded, int stopAt, int bonusTurns) {
	if (!smmDCLSplitOn()) return stopAt;
	SmmDCSplitState st = smmDCLSplitStateNow(); if (!st.ok) return stopAt;
	int remT = smmDCSRemTurnsFrom(st.turns, st.spentAtSolve, smmDCLSpent(), bonusTurns);
	if (remT <= 0 || (bonusTurns <= 0 && smmDCLActiveStepBudget(bounded, stopAt) <= 0)) return stopAt;
	SmmDCSplit ns = smmDCLSolveSplitNow(task, st.phase, remT);
	return bounded ? max(stopAt, smmDCSLabyrinthStopFrom(my_adventures(), stopAt, ns.k)) : stopAt;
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
	if (smmDCLSwitch(kSmmDCSwitchResistBoost)) smmDCLDeferSeenShortNow(); // #392 2.1: confirmed-short positions stay deferred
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
	boolean vaporRetried = false;
	boolean [string] triedPiles;
	for (int pilePass = 0; pilePass < 6; pilePass++) {
	pileFloor = smmDCLFloorIntNow();
	SmmDCLPile [int] piles = (smmDCLHasLiveMap() && smmDCLSplitOn())
		? smmDCLJointPilesNow(smmDCLActiveOtherBudget(bounded, stopAt))
		: smmDCLExecutablePiles();
	if (smmDCLHasLiveMap()) smmDCLPileTurnsCache = smmDCLWorthPiles(smmDCLWithPotionDuePilesNow(piles, true), pileFloor);
	int pileTieLimit = smmDCLTieLimitNow();
	int pileTies = smmDCLTiesUsedNow();
	boolean pileChanged = false; boolean vaporRestart = false;
	foreach i, pile in piles {
		if (triedPiles contains pile.pos) continue;
		smmDRequireEpoch(epoch);
		if (smmDSecondsToRollover() < smmDSettingInt("rolloverBufferMin") * 60) {
			smmDCLStop("within rollover buffer", false);
			return;
		}
		if (pile.value < pileFloor) break;
		boolean atTie = pileTieLimit >= 0 && pile.value < pileFloor + 1.0;
		if (atTie && pileTies >= pileTieLimit) break;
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
		if ((smmDCLPileShort contains shortKey) && pile.distance >= smmDCLPileShort[shortKey]) {
			int refHave = (shortHaveByKey contains shortKey) ? shortHaveByKey[shortKey] : numeric_modifier(pile.element + " Resistance").to_int();
			if (!(shortCapByKey contains shortKey)) shortCapByKey[shortKey] = smmDCLResCapabilityScore(pile.element);
			batchDeferred[pile.pos] = smmDCLFormatShortDefer(pile.element, refHave, shortCapByKey[shortKey]);
			pileChanged = true;
			continue;
		}
		// a Giant Vein asks for no resistance ("Take a Bunch", 2026-12-18)
		if (!pile.giant && !smmDCLDress("pile", pile.element)) {
			if (!smmDCLCheckNoRestSpent("pile dress")) return;
			smmDLog(task, "NOTE", "the " + pile.element + " resistance maximize failed; picking up anyway");
		}
		if (!smmDCLCheckNoRestSpent("pile dress")) return;
		if (have_effect($effect[Beaten Up]) > 0) {
			smmDCLStop("Beaten Up before a gem pile", true);
			return;
		}
		if (my_maxhp() < hpFloor) {
			smmDCLDeferPos(pile.pos, smmDCLFormatHpDefer(hpFloor, my_maxhp(), smmDCLHpCapabilityScore()));
			smmDLog(task, "NOTE", "deferred " + pile.pos + ": max HP " + my_maxhp() + " under crimboHpFloor " + hpFloor);
			pileChanged = true;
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
		string outcome = smmDCLPickPileOutcome(pile, hpFloor);
		pileChanged = true;
		int pileTurnsUsed = max(0, my_turncount() - turnsBeforePile);
		if (atTie && pileTurnsUsed > 0) { // only a turn actually spent uses a tied turn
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
				if (atTie && my_turncount() > turnsBeforeRetry) {
					smmDCLNoteTieTurn();
					pileTies = smmDCLTiesUsedNow();
				}
				if (!smmDCLCheckNoRestSpent("Feel Peaceful pile retry")) return;
				if (current_round() != 0 || handling_choice()) { smmDCLStop("leaving the pile at " + pile.pos + " left a fight or choice open", true); return; }
				if (have_effect($effect[Beaten Up]) > 0 || my_hp() < hpFloor) { smmDCLStop("a gem pile left " + my_hp() + " HP" + (have_effect($effect[Beaten Up]) > 0 ? " and Beaten Up" : ""), true); return; }
				if (retryOut == "resistance_short") { shortHaveByKey[shortKey] = haveAfterFp; shortCapByKey[shortKey] = smmDCLResCapabilityScore(pile.element); }
			}
		}
	}
	if (count(batchDeferred) > 0) { smmDCLDeferBatch(batchDeferred); clear(batchDeferred); }
	if (vaporRestart) continue;
	if (smmDCLSplitOn() && pileChanged) {
		stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, 0);
		if (smmDCLActiveStepBudget(bounded, stopAt) > 0) continue;
	}
	int spentBeforePot = smmDCLSpent(); string potDoneBefore = smmDCLPotionTestsDone(); int defBeforePot = count(smmDCLDeferredMap());
	if (smmDCLSwitch(kSmmDCSwitchResistBoost) && smmDCLHasLiveMap() && !smmDCLPotionTests(task, bounded, stopAt, hpFloor)) return;
	if (smmDCLSpent() > spentBeforePot || smmDCLPotionTestsDone() != potDoneBefore || count(smmDCLDeferredMap()) != defBeforePot) {
		stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, 0);
		if (smmDCLSplitOn() && smmDCLActiveStepBudget(bounded, stopAt) > 0) continue;
	}
	if (smmDCLSplitOn() && !vaporRetried && !bounded && smmDCLActiveStepBudget(bounded, stopAt) <= 0
			&& (count(piles) > 0 || count(smmDCLWithPotionDuePilesNow(piles, true)) > 0)
			&& smmDSecondsToRollover() >= smmDSettingInt("rolloverBufferMin") * 60) {
		int vr = smmDCLTryVaporStepNow(epoch, piles, 0, smmDCLExecutableVeins(), 0, pileFloor.to_float(), false);
		if (vr > 0) vaporRetried = true;
		if (vr == 2) { stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, kSmmDCVaporAdventures); continue; }
	}
	break;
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
	boolean usingLiveMap = smmDCLHasLiveMap();
	for (int veinPass = 0; veinPass < 2; veinPass++) {
	string [int] veins = smmDCLExecutableVeins();
	if (!vaporRetried && !bounded && count(veins) > 0 && smmDCLActiveOtherBudget(bounded, stopAt) <= 0 && current_round() == 0 && !handling_choice()) {
		SmmDCLPile [int] noP; int vr = smmDCLTryVaporStepNow(epoch, noP, 0, veins, 0, pileFloor.to_float(), true);
		if (vr > 0) vaporRetried = true;
		if (vr == 2) { stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, kSmmDCVaporAdventures); pileFloor = smmDCLFloorIntNow(); }
	}
	if (usingLiveMap && smmDCLSplitOn()) {
		int otherBudget = smmDCLActiveOtherBudget(bounded, stopAt);
		float [int] veinVals; float [int] roomVals; int [int] roomCaps;
		smmDCLJointOtherNow(veins, otherBudget, -1000000000.0, veinVals, roomVals, roomCaps);
		float otherThreshold = smmDCSOtherThresholdFrom(veinVals, roomVals, roomCaps, otherBudget);
		float veinFloor = max(smmDCLFloorNow(), otherThreshold);
		string [int] ranked = smmDCSRankVeinsFrom(veins, veinVals, veinFloor, false);
		int veinSlots = smmDCSVeinSlotsFrom(veinVals, roomVals, roomCaps, otherBudget, otherThreshold);
		if (count(ranked) > veinSlots) {
			string [int] kept; foreach r, pos in ranked if (r < veinSlots) kept[count(kept)] = pos;
			ranked = kept;
		}
		smmDLog(task, "NOTE", "veins by value: " + count(ranked) + "/" + count(veins) + " >= " + round(veinFloor) + (count(ranked) > 0 ? " (best " + ranked[0] + ")" : ""));
		veins = ranked;
	}
	string [int] left;
	if (!usingLiveMap && smmDCLSplitOn() && smmDCLSplitStateNow().ok && count(veins) > 0) {
		smmDLog(task, "NOTE", "turn split: " + count(veins) + " manual vein(s) kept (unranked)");
		foreach i, pos in veins left[count(left)] = pos;
		clear(veins);
	}
	int spentBeforeVeins = smmDCLSpent();
	boolean vaporGrewVeins = false;
	foreach i, pos in veins {
		smmDRequireEpoch(epoch);
		if (smmDSecondsToRollover() < smmDSettingInt("rolloverBufferMin") * 60) {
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
					if (usingLiveMap && smmDCLSplitOn()) { vaporGrewVeins = true; break; }
				}
			}
		}
		if (smmDCLActiveOtherBudget(bounded, stopAt) <= 0 || current_round() != 0 || handling_choice()) { left[count(left)] = pos; continue; }
		smmDCLMine(pos);
		if (usingLiveMap) smmDCLInvalidatePos(pos);
		if (current_round() != 0 || handling_choice()) {
			foreach j, rest in veins if (j > i) left[count(left)] = rest;
			if (!usingLiveMap) smmDSet("smm.daily.crimboVeins", smmDCLFormatVeins(left));
			smmDCLStop("leaving the vein at " + pos + " left a fight or choice open", true);
			return;
		}
	}
	if (!usingLiveMap) smmDSet("smm.daily.crimboVeins", smmDCLFormatVeins(left));
	if (smmDCLSpent() > spentBeforeVeins) stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, 0);
	if (vaporGrewVeins || (usingLiveMap && !vaporRetried && !bounded && smmDCLActiveOtherBudget(bounded, stopAt) <= 0 && count(smmDCLExecutableVeins()) > 0 && smmDCVaporDeferredPendingNow(epoch))) continue;
	break;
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
			if (smmDSecondsToRollover() < smmDSettingInt("rolloverBufferMin") * 60) {
				smmDCLStop("within rollover buffer", false);
				return;
			}
			if (smmDCLDriftNow(epoch)) {
				smmDCLStop("realized non-jackpot yield over last 20 fights fell under 60% of modelled EV", false);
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
			if (smmDCLActiveOtherBudget(bounded, stopAt) <= 0) break;
		}
		smmDRequireEpoch(epoch);
		if (smmDSecondsToRollover() < smmDSettingInt("rolloverBufferMin") * 60) {
			smmDCLStop("within rollover buffer", false);
			return;
		}
		if (smmDCLDriftNow(epoch)) {
			smmDCLStop("realized non-jackpot yield over last 20 fights fell under 60% of modelled EV", false);
			return;
		}
		SmmDCLRoom [int] rooms = smmDCLExecutableRooms();
		if (count(rooms) == 0) {
			if (!vaporRetried && !bounded) { smmDCLTryDeferredVaporOnExhaustion(epoch, bounded, vaporRetried); vaporRetried = true; }
			if (!bounded) smmDCLStop("every vein is mined and no eligible room is left", false);
			return;
		}
		float [int] values;
		foreach i, room in rooms values[i] = smmDCLValueOf(room);
		int pick = smmDCLPick(rooms, values);
		if (pick < 0) {
			if (!vaporRetried && !bounded) { smmDCLTryDeferredVaporOnExhaustion(epoch, bounded, vaporRetried); vaporRetried = true; }
			if (!bounded) smmDCLStop("no room left under its daily cap that this character can fight in", false);
			return;
		}
		if (values[pick] < stopFloor) {
			if (!vaporRetried && !bounded) { smmDCLTryDeferredVaporOnExhaustion(epoch, bounded, vaporRetried); vaporRetried = true; }
			if (!bounded) smmDCLStop("the best room (" + rooms[pick].name + ") is worth " + values[pick].to_int() + " a fight, under " + stopFloor, false);
			return;
		}
		int needBeforeFight = smmDCLSplitOn() ? smmDCLMuseumNeedNow(rooms[pick].element) : 0;
		if (!smmDCLFight(rooms[pick], macro)) return;
		smmDCLPool();
		if (smmDCLSplitOn() && smmDCLMuseumNeedNow(rooms[pick].element) < needBeforeFight) {
			stopAt = smmDCLRefreshSplitNow(task, bounded, stopAt, 0);
			stopFloor = smmDCLFloorIntNow();
		}
	}
	if (!vaporRetried && !bounded) { smmDCLTryDeferredVaporOnExhaustion(epoch, bounded, vaporRetried); vaporRetried = true; }
	// Zero-budget bootstrap where deferred vapor proved unprofitable: mark attempted so smmDCLDone terminates.
	if (!bounded && smmDCLBudgetNow() <= 0 && smmDCVaporDeferredEpochNow() == epoch && smmDGet(kSmmDCVaporRetryDoneKey) != epoch)
		smmDSet(kSmmDCVaporRetryDoneKey, epoch);
	smmDLog(task, "NOTE", "labyrinth turns today: " + smmDCLSpent());
	} finally {
		if (count(batchDeferred) > 0) smmDCLDeferBatch(batchDeferred);
		smmDCLOutfitDone = "";
		if (current_round() == 0 && !handling_choice() && !smmDCapacityLocked()) {
			boolean restoreOk = smmDCLRestoreFamiliar(prevFam, prevFamEq);
			if (!outfit("checkpoint")) restoreOk = false;
			if (!restoreOk) {
				string msg = task + " failed to restore checkpoint outfit/familiar";
				smmDLog(task, "FAIL", msg);
				if (smmDTaskProblem == "") smmDTaskProblem = msg;
				if (smmDStopRun == "") smmDStopRun = msg;
			}
		} else {
			smmDLog(task, "NOTE", "skipped checkpoint/familiar restore (combat/choice open or capacity lock active)");
		}
	}
}

void smmDCLabyrinth() {
	if (smmDCLMapDownNow() && !smmDCLMapRetryOnce("crimbo.labyrinth", kSmmDCLMapLabRetryKey)) return; // plan 1.3
	smmDCLRunCore("crimbo.labyrinth", false, 0);
}

// Phase 6 spend-down (Workstream C.1): spend turns above stopAt before garbo.
boolean smmDCLSpendDown(string task, int stopAt) {
	if (!smmDCLSpendDownEligible()) return false;
	int floorStop = max(0, stopAt);
	if (my_adventures() <= floorStop) return true;
	if (smmDCLSpendDownBudget(my_adventures(), floorStop, smmDCLCapNow(), smmDCLSpent()) <= 0) return false;
	smmDCLRunCore(task, true, floorStop);
	return my_adventures() <= floorStop;
}
