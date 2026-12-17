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
import <smmDailyCrimbo.ash>

boolean smmDCLSettings =
	smmDDeclare("crimboRooms", "", "Crimbo 2026 labyrinth rooms to fight in: X,Y|The Word Word Place|physical or hot, ';' between rooms (read off the map; a room whose name changes is dropped)")
	&& smmDDeclare("crimboVeins", "", "Crimbo 2026 gem veins to mine first: X,Y, ';' between them (each is dropped once mined)")
	&& smmDDeclare("crimboTurns", "50", "most adventures a day crimbo.labyrinth spends; garbo leaves them for it")
	&& smmDDeclare("crimboGarboTurns", "75", "adventures garbo keeps for its own non-Barf work on a labyrinth day; only the rest can go to the labyrinth")
	&& smmDDeclare("crimboTrialDefault", "true", "the answer ask.crimbo takes for the labyrinth question when nobody answers in a minute (and headless)")
	&& smmDDeclare("crimboStopValue", "5175", "a labyrinth room must be worth at least this much a fight (modelled), else the day's labyrinth turns stop")
	&& smmDDeclare("crimboHotMaxHp", "10000", "hot labyrinth rooms only when maximum HP is at least this")
	&& smmDDeclare("crimboHotStartHp", "3200", "a hot labyrinth fight starts at full HP and at least this much")
	&& smmDDeclare("crimboHpFloor", "1600", "HP under this after a labyrinth fight stops the day's labyrinth turns")
	&& smmDDeclare("crimboHealCost", "1000", "Meat a hot labyrinth fight costs in healing (2.4 Cocoons cast before the fight, ~48 MP)")
	&& smmDDeclare("crimboMacro", "", "the combat macro for labyrinth fights; empty = Sing Along, then Saucegeyser (attack without it), no abort lines");

string kSmmDCLTurnsKey = "_smm.daily.crimboTurns";   // labyrinth adventures spent today
string kSmmDCLStopKey = "_smm.daily.crimboStop";     // why the labyrinth stopped today
string kSmmDCLLeaveKey = "_smm.daily.crimboLeave";   // what garbo was asked to leave for it
string kSmmDCLLeaveSpentKey = "_smm.daily.crimboLeaveSpent"; // labyrinth turns spent when it was asked
string kSmmDCLRoomsFile = "smm-crimbo26-rooms.txt";
string kSmmDCLLogFile = "smm-crimbo26-turns.txt";
int kSmmDCLPickaxePriorFights = 425;

record SmmDCLRoom {
	string pos;
	string name;
	string element;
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

// smm.daily.crimboRooms -> rooms. Bad entries are left out.
boolean smmDCLElementOk(string elem) { return elem == "physical" || elem == "hot"; }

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
	return (max(0, finds) + 1.0) / (max(0, fights) + kSmmDCLPickaxePriorFights) * max(0.0, pickaxeValue);
}

// Room value per fight: the room item, the gems (0.49 of T/Q/U monster
// fights drop one; each is a third of the fights), the pickaxe and the heal.
float smmDCLRoomValue(float rate, float itemValue, int gemMonsters, float gemValue, float pickaxeTerm, float healCost) {
	return rate * max(0.0, itemValue) + max(0, gemMonsters) * 0.49 / 3.0 * max(0.0, gemValue) + pickaxeTerm - max(0.0, healCost);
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

// The turn log: "date|turnsPlayed" -> the turn.
record SmmDCLTurn {
	string kind;     // fight, vein, skip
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
};
SmmDCLTurn [string] smmDCLLog;
boolean smmDCLLogRead;
void smmDCLReadLog() {
	if (smmDCLLogRead) return;
	file_to_map(kSmmDCLLogFile, smmDCLLog);
	smmDCLLogRead = true;
}
void smmDCLWrite(string key, SmmDCLTurn turn) {
	smmDCLLogRead = false;
	smmDCLReadLog(); // another run may have written since
	smmDCLLog[key] = turn;
	map_to_file(smmDCLLog, kSmmDCLLogFile);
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
		string place = smmDCLPlace(turn.room);
		smmDCLFights[place] += 1;
		smmDCLAllFights += 1;
		if (places contains place && turn.items.contains_text(places[place].item + ":")) smmDCLDrops[place] += 1;
		if (turn.items.contains_text("Crimbonium pickaxe:")) smmDCLPickaxes += 1;
	}
}

float smmDCLGemValue(string elem) {
	return smmDCValue(smmDCItem(elem == "hot" ? "Hell ruby" : "Hell diamond"));
}

float smmDCLValueOf(SmmDCLRoom room) {
	string place = smmDCLPlace(room.name);
	SmmDCLPlace [string] places = smmDCLPlaces();
	float itemValue = places contains place ? smmDCValue(smmDCItem(places[place].item)) : 0;
	float pickaxe = smmDCLPickaxeTerm(smmDCLPickaxes, smmDCLAllFights, smmDCValue(smmDCItem("Crimbonium pickaxe")));
	return smmDCLRoomValue(smmDCLRate(smmDCLDrops[place], smmDCLFights[place]), itemValue,
		smmDCLGemMonsters(room.name), smmDCLGemValue(room.element), pickaxe,
		room.element == "hot" ? smmDSettingInt("crimboHealCost") : 0);
}

int smmDCLRoomCapOf(SmmDCLRoom room) {
	string place = smmDCLPlace(room.name);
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

// garbo -N leaves this many more adventures for the labyrinth (smmDTGarbo).
int smmDCGarboLeave() {
	if (smmDCLLocation() == $location[none]) return 0;
	int rooms = count(smmDCLParseRooms(smmDSetting("crimboRooms")));
	int veins = count(smmDCLParseVeins(smmDSetting("crimboVeins")));
	int leave = smmDCGarboLeave(smmDTaskPending("crimbo.labyrinth"), smmDGet(kSmmDCTrialKey) == "true", smmDGet(kSmmDCLStopKey) != "",
		rooms + veins, my_adventures(), smmDSettingInt("garboLeaveTurns"), smmDSettingInt("crimboGarboTurns"), smmDCLSpent(), smmDSettingInt("crimboTurns"));
	if (rooms == 0) leave = min(leave, veins); // veins only: a turn each
	// Only a requested reservation is saved: with no coordinates or no trial
	// yes the key stays empty, so the task stays pending and a rerun after
	// the coordinates are set can still ask and reserve turns.
	if (leave <= 0) {
		smmDSet(kSmmDCLLeaveKey, "");
		return 0;
	}
	smmDSet(kSmmDCLLeaveKey, leave.to_string());
	smmDSet(kSmmDCLLeaveSpentKey, smmDCLSpent().to_string());
	return leave;
}

// The whole extra leave for garbo -N: the shares of the tasks that want
// turns today, keeping garbo the larger garbo share among those tasks only.
// The labyrinth's reservation is cut to what garbo actually leaves.
int smmDCGarboExtraNow(int halloween) {
	int crimbo = smmDCGarboLeave();
	int keep = max(halloween > 0 ? smmDSettingInt("halloweenGarboTurns") : 0, crimbo > 0 ? smmDSettingInt("crimboGarboTurns") : 0);
	int extra = smmDCGarboExtra(halloween, crimbo, my_adventures(), smmDSettingInt("garboLeaveTurns"), keep);
	if (crimbo > 0) smmDSet(kSmmDCLLeaveKey, min(crimbo, extra).to_string());
	return extra;
}


// What garbo left; with no garbo run today (garbo off, or the task run on
// its own) the labyrinth may use up to crimboTurns of what is held.
int smmDCLLeaveNow() {
	string leave = smmDGet(kSmmDCLLeaveKey);
	return leave == "" ? smmDSettingInt("crimboTurns") : leave.to_int();
}

int smmDCLBudgetNow() {
	return smmDCLBudget(smmDCLLeaveNow(), smmDSettingInt("crimboTurns"), smmDCLSpent(), my_adventures(), smmDSettingInt("garboLeaveTurns"), smmDGet(kSmmDCLLeaveSpentKey).to_int());
}

// ---------------------------------------------------------------------------
// ask.crimbo (phase 0): both questions at the start of the run

boolean smmDCLWanted() {
	return smmDTaskPending("crimbo.labyrinth") && smmDCLLocation() != $location[none]
		&& count(smmDCLParseRooms(smmDSetting("crimboRooms"))) + count(smmDCLParseVeins(smmDSetting("crimboVeins"))) > 0;
}

// Each question is asked once a day on its own, so a rerun after the
// coordinates are set still asks about labyrinth turns.
boolean smmDCAskGrimoire() {
	return smmDGet(kSmmDCGrimoiresOkKey) == "" && smmDTaskPending("crimbo.grimoires") && smmDSettingBool("crimboGrimoires") && smmDCGrimoireToRead() != "";
}
boolean smmDCAskTrial() { return smmDGet(kSmmDCTrialKey) == "" && smmDCLWanted(); }

string smmDCAskReady() {
	if (!smmDCAskGrimoire() && !smmDCAskTrial()) return "nothing to ask today";
	return "";
}

boolean smmDCAskDone() { return !smmDCAskGrimoire() && !smmDCAskTrial(); }

void smmDCAsk() {
	string book = smmDCAskGrimoire() ? smmDCGrimoireToRead() : "";
	if (book != "") {
		item it = smmDCItem(book);
		boolean yes = smmConfirm("smmDaily: read a spare " + book + " now for its skill? A copy sells for about "
			+ smmDCValue(it).to_int() + " Meat (no answer in a minute is no).", false);
		smmDSet(kSmmDCGrimoiresOkKey, yes ? book : "false"); // the yes covers this book only
		smmDLog("ask.crimbo", "NOTE", "read " + book + ": " + (yes ? "yes" : "no"));
	}
	if (smmDCAskTrial()) {
		boolean fallback = smmDSettingBool("crimboTrialDefault");
		boolean yes = smmConfirm("smmDaily: spend up to " + smmDSettingInt("crimboTurns") + " adventures in the Endless Hell Labyrinth today (veins first, then rooms while they beat Barf)? No answer in a minute is "
			+ (fallback ? "yes" : "no") + ".", fallback);
		smmDSet(kSmmDCTrialKey, yes ? "true" : "false");
		smmDLog("ask.crimbo", "NOTE", "labyrinth turns today: " + (yes ? "yes" : "no"));
	}
	smmDSet(kSmmDCAskedKey, smmDEpoch());
}

// ---------------------------------------------------------------------------
// crimbo.labyrinth (phase 5, after garbo)

string smmDCLReady() {
	return smmDCLBlock(smmDCLLocation() != $location[none], smmDGet(kSmmDCTrialKey), smmDGet(kSmmDCLStopKey),
		count(smmDCLParseRooms(smmDSetting("crimboRooms"))), count(smmDCLParseVeins(smmDSetting("crimboVeins"))), smmDCLBudgetNow());
}

boolean smmDCLDone() {
	// before garbo has run, a low adventure count is not "done": the diet and
	// garbo come first and set the real leave
	if (smmDGet(kSmmDCLStopKey) != "" || smmDCLSpent() >= smmDSettingInt("crimboTurns")) return true;
	// Unconfigured (no trial yes or no coordinates) is not done: setting
	// them and rerunning must still reach the labyrinth.
	// a reservation garbo left and now used up is done, even with the last
	// vein mined or the last room dropped
	if (smmDGet(kSmmDCLLeaveKey) != "" && smmDCLBudgetNow() <= 0) return true;
	if (smmDGet(kSmmDCTrialKey) != "true") return false;
	if (count(smmDCLParseRooms(smmDSetting("crimboRooms"))) + count(smmDCLParseVeins(smmDSetting("crimboVeins"))) <= 0) return false;
	boolean garboRan = smmDGet(kSmmDCLLeaveKey) != "" || !smmDTaskPending("garbo");
	return garboRan && smmDCLBudgetNow() <= 0;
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
boolean smmDCLDress(string elem) {
	if (smmDCLOutfitDone == elem) return true;
	// hot rooms: up to 3 levels of hot resistance come first, then item drop decides
	// ("1000 max" after a weight is the maximizer's own form, as in its "0.1 DA 1000 max" default)
	if (!maximize("item drop" + (elem == "hot" ? ", 1000 hot resistance 3 max" : "") + ", -tie", false))
		return false; // tried again before the next fight
	smmDCLOutfitDone = elem;
	return true;
}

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
	smmDLog("crimbo.labyrinth", "NOTE", (mined ? "mined the vein at " : "no vein to mine at ") + pos + (mined ? ": " + turn.items : ""));
	return mined;
}

// One fight. False when the labyrinth stopped.
boolean smmDCLFight(SmmDCLRoom room, string macro) {
	string task = "crimbo.labyrinth";
	boolean hot = room.element == "hot";
	int floor = smmDSettingInt("crimboHpFloor");
	// dress and run the mood first: the outfit changes maximum HP, which the checks below are about
	if (!smmDCLDress(room.element) && hot) { // no hot resistance outfit: no hot rooms this run
		smmDLog(task, "NOTE", "the hot-room maximize failed: no hot rooms this run");
		smmDCLNoHot = true;
		return true;
	}
	if (!smmSpendRunOwnedOnly("mood execute")) { // no buying, no rests
		smmDCLStop("the mood used a free rest", true);
		return false;
	}
	if (hot && my_maxhp() < smmDSettingInt("crimboHotMaxHp")) {
		smmDLog("crimbo.labyrinth", "NOTE", "maximum HP " + my_maxhp() + " in the hot-room outfit is under smm.daily.crimboHotMaxHp: no hot rooms this run");
		smmDCLNoHot = true;
		return true; // no turn spent; smmDCLPick skips hot rooms from now on
	}
	// MP first: healing (Cannelloni Cocoon) and the macro both need it
	int mpWanted = smmDCLMpWanted();
	int target = hot ? my_maxhp() : min(my_maxhp(), max(floor * 2, smmDSettingInt("crimboHotStartHp")));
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
	if (hot && (my_hp() < smmDSettingInt("crimboHotStartHp") || my_hp() < my_maxhp())) {
		smmDCLStop("could not heal to full (" + my_hp() + "/" + my_maxhp() + " HP) before a hot fight", true);
		return false;
	}
	if (my_hp() <= floor) {
		smmDCLStop("could not heal above the HP floor (" + my_hp() + " HP)", true);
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
	turn.items = smmDCLAcquiredText(smmDCLAcquired(page));
	turn.meat = my_meat() - meat;
	turn.hpAfter = my_hp();
	string trail = get_property("lastAdventureTrail");
	// only a trail this fight changed says where it was (a wanderer leaves it alone)
	boolean moved = trail != trailBefore && smmDCLPlace(trail) != "";
	if (moved) turn.room = trail; // the room actually fought in
	smmDCLWrite(smmDEpoch() + "|" + my_turncount() + "|" + room.pos, turn);
	// a changed room is dropped even when the fight went wrong, so the next
	// day does not walk into it again
	if (moved && trail.to_lower_case() != room.name.to_lower_case()) {
		// the shared map changed: drop the coordinates
		SmmDCLRoom [int] kept;
		foreach i, r in smmDCLParseRooms(smmDSetting("crimboRooms"))
			if (r.pos != room.pos) kept[count(kept)] = r;
		smmDSet("smm.daily.crimboRooms", smmDCLFormatRooms(kept));
		smmDLog(task, "NOTE", room.pos + " is now " + trail + ", not " + room.name + ": dropped from smm.daily.crimboRooms");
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
	string place = smmDCLPlace(turn.room);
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
		if (room.element == "hot" && smmDCLNoHot) continue; // smmDCLFight checks max HP after dressing
		if (smmDGet("_smm.daily.crimboFights." + smmDCLPlace(room.name)).to_int() >= smmDCLRoomCapOf(room)) continue;
		if (best < 0 || values[i] > bestValue) { best = i; bestValue = values[i]; }
	}
	return best;
}

void smmDCLabyrinth() {
	string task = "crimbo.labyrinth";
	string macro = smmDCLMacro();
	if (!smmDCLMacroOk(macro)) {
		smmDCLStop("smm.daily.crimboMacro uses an item or has an abort line", true);
		return;
	}
	if (current_round() != 0 || handling_choice()) {
		smmDCLStop("a fight or choice was already open", true);
		return;
	}
	smmDSet("_smm.daily.crimboRested", get_property("timesRested"));
	// veins first: each one is worth several turns of Barf
	string [int] veins = smmDCLParseVeins(smmDSetting("crimboVeins"));
	string [int] left;
	foreach i, pos in veins {
		if (smmDCLBudgetNow() <= 0 || current_round() != 0 || handling_choice()) { left[count(left)] = pos; continue; }
		smmDCLMine(pos);
		if (current_round() != 0 || handling_choice()) {
			foreach j, rest in veins if (j > i) left[count(left)] = rest;
			smmDSet("smm.daily.crimboVeins", smmDCLFormatVeins(left));
			smmDCLStop("leaving the vein at " + pos + " left a fight or choice open", true);
			return;
		}
	}
	smmDSet("smm.daily.crimboVeins", smmDCLFormatVeins(left));
	// then rooms by modelled value
	smmDCLPool();
	while (smmDCLBudgetNow() > 0) {
		SmmDCLRoom [int] rooms = smmDCLParseRooms(smmDSetting("crimboRooms"));
		if (count(rooms) == 0) {
			smmDCLStop("every vein is mined and no room is left in smm.daily.crimboRooms", false);
			return;
		}
		float [int] values;
		foreach i, room in rooms values[i] = smmDCLValueOf(room);
		int pick = smmDCLPick(rooms, values);
		if (pick < 0) {
			smmDCLStop("no room left under its daily cap that this character can fight in", false);
			return;
		}
		if (values[pick] < smmDSettingInt("crimboStopValue")) {
			smmDCLStop("the best room (" + rooms[pick].name + ") is worth " + values[pick].to_int() + " a fight, under " + smmDSettingInt("crimboStopValue"), false);
			return;
		}
		if (!smmDCLFight(rooms[pick], macro)) return;
		smmDCLPool();
	}
	smmDLog(task, "NOTE", "labyrinth turns today: " + smmDCLSpent());
}
