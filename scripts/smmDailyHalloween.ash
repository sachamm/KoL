// smmDaily on Halloween: trick-or-treating. See docs/daily-script.md.
//
// KoL's Halloween is every Porktober 8 (every 96 days) and real October 31.
// Visiting a house costs no adventure; a new block of 12 houses costs 5. With
// the Trick-or-Treating Tot, garbo and freecandy both value a block as
//   3 x the outfit's candy x 1.6 + a fifth of a huge bowl of candy + 0.8 Prunets
// (garbo adds the dark houses' free fights). In the Ceramic Suit that was about
// 55,000 Meat on 2026-12-16 (11,000 an adventure, 7,000 without the bowl),
// against a turn value of 4,500. So on Halloween:
//
// - `halloween` (phase 5, after garbo): garbo leaves 5 x smm.daily.halloweenBlocks
//   adventures, and freecandy spends them on blocks. garbo still runs first, so
//   its copy chains and other turns worth more than a Barf turn are untouched;
//   only its last Barf turns become blocks.
// - `halloween.leftover` (phase 6, overdrunk, before good_night): the adventures
//   that would otherwise roll over to tomorrow (worth a turn tomorrow) go to
//   blocks too. Trick-or-treating works overdrunk.
//
// Both run only when a block, valued with today's prices, beats
// valueOfAdventure. The trick-or-treating itself is freecandy's
// (loathers/freecandydotexe), which picks the houses, the Tot and the fights;
// freecandy_treatOutfit (data/smm-prefs.txt) names the outfit.

import <smmUtils.ash>
import <smmValue.ash>
import <smmDailyCore.ash>

boolean smmDHSettings =
	smmDDeclare("halloweenBlocks", "100", "on Halloween, trick-or-treat blocks (5 adventures each) garbo leaves for freecandy; 0 turns it off")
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

// Adventures garbo leaves for the halloween task, on top of garboLeaveTurns.
int smmDHGarboLeave(boolean pending, string block, int blocks) {
	return pending && block == "" ? 5 * max(0, blocks) : 0;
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
	return smmDHGarboLeave(smmDTaskPending("halloween"), smmDHBlock(blocks), blocks);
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
	visit_url("place.php?whichplace=town&action=town_trickortreat");
	int [int] houses = smmDHTreatHouses(get_property("_trickOrTreatBlock"));
	if (count(houses) == 0) { smmDHLeaveBlock(); return; }
	if (smmDHOutfitCache != "" && !outfit(smmDHOutfitCache))
		smmDLog(task, "NOTE", "could not put on " + smmDHOutfitCache + " for the last block");
	if (have_familiar($familiar[Trick-or-Treating Tot])) use_familiar($familiar[Trick-or-Treating Tot]);
	string block = get_property("_trickOrTreatBlock");
	foreach i, house in houses {
		visit_url("choice.php?whichchoice=804&option=3&whichhouse=" + house + "&pwd");
		if (block.char_at(house) == "S") {
			if (handling_choice()) run_choice(2); // A Fun-Size Dilemma: either option gives the bowl
			visit_url("place.php?whichplace=town&action=town_trickortreat");
		}
	}
	smmDLog(task, "NOTE", "treated " + count(houses) + " houses of the last block freecandy bought");
	smmDHLeaveBlock();
}

void smmDHTrickOrTreat(string task, int blocks) {
	int before = my_adventures();
	smmDLog(task, "NOTE", "trick-or-treating " + blocks + " blocks in " + smmDHOutfitCache + ": " + smmDHBlockValue().to_int() + " Meat a block");
	boolean ok = smmDCommand("freecandy " + blocks);
	if (ok && current_round() == 0) smmDHTreatLastBlock(task);
	else smmDHLeaveBlock();
	smmDLog(task, "NOTE", "freecandy " + (ok ? "returned" : "failed") + " after " + (before - my_adventures()) + " adventures");
}

// ---------------------------------------------------------------------------
// The tasks

// smmDTHalloweenReady (smmDailyTasks.ash) also waits for garbo.
string smmDHReady() { return smmDHBlock(smmDSettingInt("halloweenBlocks")); }

boolean smmDHDone() { return smmDGet(kSmmDHRanKey) == smmDEpoch(); }

void smmDHalloween() {
	int blocks = min(smmDSettingInt("halloweenBlocks"), smmDHLeftoverBlocks(my_adventures()));
	if (blocks > 0) smmDHTrickOrTreat("halloween", blocks);
	if (smmDTaskProblem == "") smmDSet(kSmmDHRanKey, smmDEpoch());
}

string smmDHLeftoverReady() {
	if (!smmDSettingBool("halloweenLeftover")) return "smm.daily.halloweenLeftover is false";
	if (my_inebriety() <= inebriety_limit()) return "the nightcap is not in yet";
	if (smmDSecondsToRollover() < smmDSettingInt("rolloverBufferMin") * 60) return "too close to rollover to spend turns";
	return smmDHBlock(smmDHLeftoverBlocks(my_adventures()));
}

boolean smmDHLeftoverDone() { return my_adventures() < 5; }

void smmDHLeftover() {
	smmDHTrickOrTreat("halloween.leftover", smmDHLeftoverBlocks(my_adventures()));
}
