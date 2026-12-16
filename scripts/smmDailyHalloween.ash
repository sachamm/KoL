// smmDaily on Halloween: trick-or-treating. See docs/daily-script.md.
//
// KoL's Halloween is every Porktober 8 (every 96 days) and real October 31.
// Visiting a house costs no adventure; a new block of 12 houses costs 5. With
// the Trick-or-Treating Tot, garbo and freecandy both value a block as
//   3 x the outfit's candy x 1.6 + a fifth of a huge bowl of candy + 0.8 Prunets
// (garbo adds the dark houses' free fights). In the Ceramic Suit that was about
// 47,700 Meat on 2026-12-16 (9,500 an adventure), against a turn value of
// 4,500. The candy is sold over the ~96 days to the next Halloween, so the
// market's daily volume does not cap the blocks worth doing. So on Halloween,
// when a block beats valueOfAdventure, every adventure but the ones garbo
// needs for its own work goes to blocks:
//
// - garbo keeps smm.daily.halloweenGarboTurns adventures (its copy-target
//   fights, Lucky embezzlers and other non-Barf turns: ~72 on 2026-12-15) and
//   leaves the rest; `halloween` (phase 5, after garbo) spends them on blocks.
// - garbo.final and diet.finish spend down to the diet's stop point on blocks
//   instead of garbo.
// - the diet plans with a block's value per adventure (diet.ash value= and
//   sinkvalue=), the nightcap included.
// - `halloween.leftover` (phase 6, overdrunk, after the fixed good_night_adv
//   fights and before the excess sink) spends every adventure left, instead
//   of rolling them over to a 4,500 turn tomorrow. Trick-or-treating works
//   overdrunk.
//
// The trick-or-treating itself is freecandy's (loathers/freecandydotexe),
// which picks the houses, the Tot and the fights; freecandy_treatOutfit
// (data/smm-prefs.txt) names the outfit.

import <smmUtils.ash>
import <smmValue.ash>
import <smmDailyCore.ash>

boolean smmDHSettings =
	smmDDeclare("halloweenBlocks", "1000", "on Halloween, the most trick-or-treat blocks (5 adventures each) the halloween task does after garbo; 0 turns trick-or-treating off")
	&& smmDDeclare("halloweenGarboTurns", "75", "on Halloween, adventures garbo keeps for its copy-target fights, embezzlers and other non-Barf turns; the rest go to trick-or-treating")
	&& smmDDeclare("halloweenLeftover", "true", "on Halloween, spend the adventures left after the overdrunk work on trick-or-treat blocks instead of rolling them over");

string kSmmDHRanKey = "_smm.daily.halloween";

// ---------------------------------------------------------------------------
// Pure parts, tested offline

// A block's value: garbo's and freecandy's model (3 outfit-candy houses, the
// Tot doubling them 60% of the time on average, a star house in one block of
// five, the Tot's Prunets houses).
float smmDHBlockValue(float outfitCandy, boolean tot, float bowl, float prunets) {
	return 3 * outfitCandy * (tot ? 1.6 : 1.0) + bowl / 5.0 + (tot ? 0.8 * prunets : 0.0);
}

// Why the day should not trick-or-treat, "" when it should.
string smmDHBlock(boolean halloween, int blocks, string outfit, float blockValue, int turnValue) {
	if (!halloween) return "not Halloween today";
	if (blocks <= 0) return "no blocks to do";
	if (outfit == "") return "no outfit owned to trick-or-treat in";
	if (blockValue / 5.0 <= turnValue)
		return "a block is worth " + blockValue.to_int() + " Meat, " + (blockValue / 5.0).to_int() + " an adventure, not more than the turn value of " + turnValue;
	return "";
}

// Adventures garbo leaves for the halloween task, on top of garboLeaveTurns:
// all it holds but garboLeaveTurns and the garboTurns it keeps, up to the
// block cap.
int smmDHGarboLeave(boolean pending, string block, int blocks, int adventures, int leaveTurns, int garboTurns) {
	if (!pending || block != "") return 0;
	return min(5 * max(0, blocks), max(0, adventures - max(0, leaveTurns) - max(0, garboTurns)));
}

// Blocks that bring the adventures down to a stop point (at it or up to 4
// under), as many as the adventures held pay for: a block needs 5, so under
// 5 adventures over a low stop point are left for garbo.
int smmDHSpendDownBlocks(int adventures, int stopAt) {
	int over = adventures - max(0, stopAt);
	return over <= 0 ? 0 : min((over + 4) / 5, max(0, adventures) / 5);
}

// diet.ash options on Halloween: a block's value per adventure for the day's
// adventures when the halloween task is on (dayOn), and for the nightcap's
// overdrunk adventures when the leftover pass is on (sinkOn). "" when neither.
string smmDHDietArgs(string block, float blockValue, boolean dayOn, boolean sinkOn) {
	if (block != "") return "";
	int perAdventure = (blockValue / 5.0).to_int();
	return (dayOn ? " value=" + perAdventure : "") + (sinkOn ? " sinkvalue=" + perAdventure : "");
}

// Blocks the leftover adventures pay for; freecandy's first block of the day is free.
int smmDHLeftoverBlocks(int adventures) {
	return max(0, adventures) / 5;
}

// The houses still to treat in KoLmafia's _trickOrTreatBlock: L lit, S star
// (upper case until visited, D dark). freecandy stops right after buying its
// last block, so that block is treated here, as garbo's candy-map task does.
int [int] smmDHTreatHouses(string block) {
	int [int] houses;
	if (length(block) == 0) return houses; // ASH's "from 0 to -1" counts down
	for i from 0 to length(block) - 1 {
		string house = block.char_at(i);
		if (house == "L" || house == "S") houses[count(houses)] = i;
	}
	return houses;
}

// freecandy's command: blocks positional, and the outfit the value was
// worked out for (freecandy would otherwise try freecandy_treatOutfit even
// when it is not owned).
string smmDHFreecandyCommand(int blocks, string outfit) {
	return "freecandy " + blocks + (outfit != "" ? " treatOutfit=\"" + outfit + "\"" : "");
}

// ---------------------------------------------------------------------------
// The game reads

float smmDHOutfitCandyValue(string name) {
	float total = 0;
	foreach candy, chance in outfit_treats(name) total += chance * smmItemValue(candy);
	return total;
}

// freecandy's treat outfit when it is set and owned, else the owned outfit
// whose candy is worth most (freecandy's own choice when the setting is empty).
string smmDHOutfit() {
	string chosen = get_property("freecandy_treatOutfit");
	if (chosen != "" && have_outfit(chosen)) return chosen;
	string best = "";
	float bestValue = 0;
	foreach i, name in all_normal_outfits() {
		if (!have_outfit(name)) continue;
		float v = smmDHOutfitCandyValue(name);
		if (v > bestValue) { best = name; bestValue = v; }
	}
	return best;
}

float smmDHValueCache = -1;
string smmDHOutfitCache;

float smmDHBlockValue() {
	if (smmDHValueCache >= 0) return smmDHValueCache;
	smmDHOutfitCache = smmDHOutfit();
	boolean tot = have_familiar($familiar[Trick-or-Treating Tot]);
	smmDHValueCache = smmDHBlockValue(smmDHOutfitCache == "" ? 0 : smmDHOutfitCandyValue(smmDHOutfitCache), tot,
		smmItemValue($item[huge bowl of candy]), smmItemValue($item[Prunets]));
	return smmDHValueCache;
}

int smmDHTurnValue() {
	int voa = get_property("valueOfAdventure").to_int();
	return voa > 0 ? voa : kTurnValue;
}

string smmDHBlock(int blocks) {
	if (!isHalloween()) return smmDHBlock(false, blocks, "", 0, 0); // no price lookups on other days
	float value = smmDHBlockValue();
	return smmDHBlock(true, blocks, smmDHOutfitCache, value, smmDHTurnValue());
}

// garbo -N leaves this many more adventures on Halloween.
int smmDHGarboLeave() {
	if (!isHalloween()) return 0;
	int blocks = smmDSettingInt("halloweenBlocks");
	return smmDHGarboLeave(smmDTaskPending("halloween"), smmDHBlock(blocks), blocks, my_adventures(),
		smmDSettingInt("garboLeaveTurns"), smmDSettingInt("halloweenGarboTurns"));
}

// A Halloween task set to run today: configured "on" (not off, dry, or the
// legacy profile). Not "pending": the diet and spend-downs run after it is done.
boolean smmDHTaskOn(string id) {
	return (smmDTaskIndex contains id) && smmDConfiguredMode(smmDTasks[smmDTaskIndex[id]]) == "on";
}
boolean smmDHDayOn() { return smmDHTaskOn("halloween"); }
boolean smmDHSinkOn() { return smmDHTaskOn("halloween.leftover") && smmDSettingBool("halloweenLeftover"); }

// The diet's options for today (smmDTDietRun).
string smmDHDietArgs() {
	if (!isHalloween()) return "";
	boolean dayOn = smmDHDayOn();
	boolean sinkOn = smmDHSinkOn();
	if (!dayOn && !sinkOn) return "";
	string block = smmDHBlock(smmDSettingInt("halloweenBlocks"));
	return smmDHDietArgs(block, block == "" ? smmDHBlockValue() : 0, dayOn, sinkOn);
}

// freecandy can stop on the block page (choice 804); leave it, so the next task can start.
void smmDHLeaveBlock() {
	if (handling_choice() && last_choice() == 804) run_choice(2);
}

// freecandy counts a block when it buys it and stops at the count, so the
// last block it buys is left unvisited. Treat its lit and star houses in the
// treat outfit with the Tot (garbo's doCandyTreat); its dark houses' fights
// are left, they drop little.
void smmDHTreatLastBlock(string task) {
	// read the block, then leave it: gear and familiar can't change inside the
	// choice (garbo's doCandyTreat does the same: look, stop, dress, come back)
	visit_url("place.php?whichplace=town&action=town_trickortreat");
	if (!handling_choice() || last_choice() != 804) {
		smmDLog(task, "NOTE", "the block page did not open: the last block is left untreated");
		return;
	}
	string block = get_property("_trickOrTreatBlock");
	int [int] houses = smmDHTreatHouses(block);
	smmDHLeaveBlock();
	if (count(houses) == 0) return;
	// in another outfit the lit houses give little: leave them rather than waste them
	if (smmDHOutfitCache == "" || !outfit(smmDHOutfitCache)) {
		smmDLog(task, "NOTE", "could not put on " + smmDHOutfitCache + ": the last block's " + count(houses) + " houses are left untreated");
		return;
	}
	if (have_familiar($familiar[Trick-or-Treating Tot])) use_familiar($familiar[Trick-or-Treating Tot]);
	visit_url("place.php?whichplace=town&action=town_trickortreat");
	if (!handling_choice() || last_choice() != 804) {
		smmDLog(task, "NOTE", "the block page did not open again: the last block's " + count(houses) + " houses are left untreated");
		return;
	}
	if (get_property("_trickOrTreatBlock") != block) {
		smmDLog(task, "NOTE", "the block changed while dressing: the last block is left untreated");
		smmDHLeaveBlock();
		return;
	}
	foreach i, house in houses {
		visit_url("choice.php?whichchoice=804&option=3&whichhouse=" + house + "&pwd");
		if (block.char_at(house) == "S") {
			if (handling_choice() && last_choice() == 806) run_choice(2); // A Fun-Size Dilemma: "Resist the temptation" gives the bowl
			visit_url("place.php?whichplace=town&action=town_trickortreat");
		}
	}
	smmDLog(task, "NOTE", "treated " + count(houses) + " houses of the last block freecandy bought");
	smmDHLeaveBlock();
}

void smmDHTrickOrTreat(string task, int blocks) {
	int before = my_turncount();
	float value = smmDHBlockValue(); // also sets smmDHOutfitCache
	smmDLog(task, "NOTE", "trick-or-treating " + blocks + " blocks in " + smmDHOutfitCache + ": " + value.to_int() + " Meat a block");
	boolean ok = smmDCommand(smmDHFreecandyCommand(blocks, smmDHOutfitCache));
	if (ok && current_round() == 0) smmDHTreatLastBlock(task);
	else smmDHLeaveBlock();
	// a fight left open stops the task: nothing (more blocks, garbo) runs on top of it
	if (current_round() != 0 && smmDTaskProblem == "")
		smmDTaskProblem = "freecandy left a fight unfinished (round " + current_round() + ")";
	smmDLog(task, "NOTE", "freecandy " + (ok ? "returned" : "failed") + " after " + (my_turncount() - before) + " turns");
}

// ---------------------------------------------------------------------------
// The tasks

// smmDTHalloweenReady (smmDailyTasks.ash) also waits for garbo.
string smmDHReady() { return smmDHBlock(smmDSettingInt("halloweenBlocks")); }

boolean smmDHDone() { return smmDGet(kSmmDHRanKey) == smmDEpoch(); }

void smmDHalloween() {
	int blocks = min(smmDSettingInt("halloweenBlocks"), smmDHLeftoverBlocks(my_adventures() - max(0, smmDSettingInt("garboLeaveTurns"))));
	if (blocks > 0) smmDHTrickOrTreat("halloween", blocks);
	if (smmDTaskProblem == "" && smmDStopRun == "" && current_round() == 0) smmDSet(kSmmDHRanKey, smmDEpoch());
}

// garbo.final and diet.finish: on Halloween, when a block is worth it, spend
// down to the stop point on blocks instead of garbo. False when garbo should
// spend what is still over the stop point (not Halloween, or fewer than 5
// adventures left over a low stop point, or freecandy stopped short).
boolean smmDHSpendDown(string task, int stopAt) {
	if (!isHalloween() || !smmDHDayOn()) return false;
	if (smmDHBlock(smmDSettingInt("halloweenBlocks")) != "") return false;
	// freecandy's side tasks can add adventures: go again while blocks can reach them
	for pass from 1 to 3 {
		int blocks = smmDHSpendDownBlocks(my_adventures(), stopAt);
		if (blocks <= 0) break;
		int before = my_turncount(); // side tasks can add adventures: progress is turns spent
		smmDHTrickOrTreat(task, blocks);
		if (smmDTaskProblem != "" || smmDStopRun != "" || my_turncount() <= before) break;
	}
	return my_adventures() <= max(0, stopAt);
}

string smmDHLeftoverReady() {
	if (!isHalloween()) return "not Halloween today";
	if (!smmDSettingBool("halloweenLeftover")) return "smm.daily.halloweenLeftover is false";
	if (smmDSettingInt("halloweenBlocks") <= 0) return "smm.daily.halloweenBlocks is 0: trick-or-treating is off";
	if (my_inebriety() <= inebriety_limit()) return "the nightcap is not in yet";
	if (smmDSecondsToRollover() < smmDSettingInt("rolloverBufferMin") * 60) return "too close to rollover to spend turns";
	return smmDHBlock(smmDHLeftoverBlocks(my_adventures()));
}

boolean smmDHLeftoverDone() { return isHalloween() && my_inebriety() > inebriety_limit() && my_adventures() < 5; }

// freecandy's side tasks (sausages, Numberology, ...) can add adventures, so
// go again while 5 are left and the last pass spent some.
void smmDHLeftover() {
	for pass from 1 to 3 {
		int blocks = smmDHLeftoverBlocks(my_adventures());
		if (blocks <= 0) return;
		if (pass > 1 && smmDSecondsToRollover() < smmDSettingInt("rolloverBufferMin") * 60) return;
		int before = my_turncount();
		smmDHTrickOrTreat("halloween.leftover", blocks);
		if (smmDTaskProblem != "" || smmDStopRun != "" || my_turncount() <= before) return;
	}
}
