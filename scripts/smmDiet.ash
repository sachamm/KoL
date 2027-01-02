// smmDiet.ash -- the daily diet: plans the whole day's food, booze, spleen and
// other turn generation from live KoLmafia data, then buys and consumes it in
// phases. diet.ash is its command; smmdaily runs it. The optimizer itself is
// in smmDietOptimizer.ash, a port of tehtmi's diet calculator.
//
// Every plan covers the whole day: all organs full, cleaners used, organ-size
// gear (and the Stooper) worn for extra space, and an overdrink at the end.
// It is carried out in four phases:
//   1. now: food, booze and spleen in the organs' normal space, with the
//      cleaners; then adventure until those adventures are spent;
//   2. other turn generation that uses no organ (chocolates, tofu and other
//      simple items, magical sausages, Ancestral Recall); then adventure
//      until those are spent;
//   3. end of day: Sweat Out Some Booze, wear the organ-size gear / Stooper
//      and fill every organ to that capacity, never past it;
//   4. overdrink exactly one drink: the one worth most whose adventures fit
//      under the cap; then the gear comes off. Nothing is eaten after it.
// Phases 3 and 4 end useful adventuring (the gear costs you, and overdrunk you
// can only fight from items and skills), so their adventures roll over to
// tomorrow. Rollover keeps at most 200 adventures, so the plan gives a stop
// point: stop adventuring with that many adventures left, then finish. It is
// 200 - what rollover adds - what phases 3-4 add + the turns good_night_adv
// (smmUnrestricted.ash) will spend overdrunk afterwards (fax, Time-Spinner,
// locket, Daycare: smmUtils' goodNightAdvTurns). Holding those turns back
// for after the overdrink is what lets the day end close to 200. When the
// whole nightcap passes 200 even with no adventures held, the stop point is 0
// and the adventures past 200 are spent overdrunk on the best sink (trick-or-
// treating on Hallowe'en, garbo with Drunkula's wineglass, the Beach Comb:
// smmUtils' overdrunkSinks; good_night_adv does it). The nightcap is trimmed
// only where a consumable isn't worth its price at the sink's value per
// adventure, or when there is no sink.
// Organ-reducing items (mojo filter, spice melange, ...) the plan buys are
// phase 1: they are used during execute, as soon as the organ they clear is
// full, since adventuring after them costs nothing.
//
// Usage (gCLI):  call diet.ash [options]     (prints the whole-day plan)
//   execute        buy and consume phase 1 (asks to confirm)
//   turngen        once phase 1's adventures are spent: re-plan, then buy and
//                  consume phases 1-2 (asks to confirm)
//   finish         at the stop point: re-plan, then buy and consume everything
//   (or nightcap)  left, phases 1 to 4 (asks to confirm). It does nothing if
//                  you hold more adventures than the stop point (spend them
//                  sober first: they are worth more). It always drinks the
//                  nightcap otherwise, even when an adventure passes the cap
//                  with no sink to take it (#542). The organ gear
//                  and Stooper stay on until the overdrink is in. Then run
//                  good_night_adv for the overdrunk fights.
//                  With designer sweatpants, it first casts Sweat Out Some
//                  Booze as often as your sweat allows (25 each, 3 a day) and
//                  plans the drunkenness that frees; other runs only flag it
//   value=N        meat per adventure (default: smm.TurnValue, else 5000)
//   rollover=N     adventures rollover will add (default: smmUtils'
//                  adventureGainAtRollover with the best adventure gear)
//   overdrunk=N    adventures good_night_adv will spend after the overdrink
//                  (default: smmUtils' goodNightAdvTurns)
//   sinkvalue=N    meat per adventure spent overdrunk past the cap (default:
//                  the best of smmUtils' overdrunkSinks, the wineglass one net
//                  of its off-hand slot; 0: none, trim instead)
//   wineslot=N     meat per turn the off-hand Drunkula's wineglass displaces
//                  is worth (default: smm.WineglassSlotValue, else the best
//                  owned off-hand's valued modifiers); taken off the wineglass
//                  sink unless smm.WineglassTurnValue sets that sink's value
//   burnturns=N    the sink can take at most N overdrunk turns (smmdaily: the
//                  turns that fit before the cutoff); the rest lapse
//   organs=F,D,S   override remaining fullness,drunkenness,spleen (no gear counted)
//   lucky=N        Lucky! adventures wanted from Lucky Lindy (default 1: Lucky!
//                  does not stack; none while Lucky! is already active)
//   pvp=N          meat per PvP fight (default 0)
//   itemdrop=N     meat one adventure with +1% Item Drop is worth, for the
//                  effects consumables give (default: smm.ItemDropValue, else
//                  0.2% of the adventure value: +100% is worth a fifth of an
//                  adventure). Every modifier in smmDietEffectModifiers has such
//                  an option and preference, named after it without spaces
//                  (meatdrop=N / smm.MeatDropValue, familiarweight=N / ...);
//                  0 ignores that modifier
//   noRefresh      don't re-check live mall prices of the chosen items (and
//                  don't look up their average sale prices: buying is still
//                  capped at the average plus 10%, so an overpriced item stops the run)
//   budget=N       meat the diet may pay today (default: smm.diet.budget,
//                  else 1,000,000). What earlier runs paid today counts
//                  (_smm.diet.spent). A plan that would pass it is re-planned
//                  at a lower value per adventure until it fits, and no
//                  purchase is made that the Meat left does not cover
//   exclude=a|b|c  item names to leave out
//   fillBase       plan base organs only (no capacity gear, Stooper, overdrink
//                  or Three Sheets to the Wind) so phase 1 leaves no empty base
//                  organ slots for garbo to collide with (ignored by finish)
//   sweat          cast currently ready Sweat Out Some Booze casts and plan the
//                  freed drunkenness now (not only at finish)
//   yes            answer "yes" to the question before buying (for smmdaily,
//                  which runs unattended); budgets and price caps still apply
//   lastcall       with finish, when no sober turn is left (smmdaily adds it):
//                  plans with overdrunk=0 and the adventures held staying held,
//                  and always drinks the nightcap: the one worth most when what
//                  passes 200 is spent overdrunk on the best sink (the
//                  wineglass, net of its slot) and what the sink cannot take
//                  lapses (#542, superseding plan v5 2.7's 198 test, #516)
//   tailx=N        on a Crimbo day (smmdaily adds it): X, the value of a turn
//                  in the labyrinth's tail. A spice melange is then bought
//                  only if X is above 5,900 and (its price + the fill it makes
//                  room for) / those adventures is under 0.85 x X
//   (execute, turngen and finish handle helpers, effects, Ode to Booze and gear, then
//   restore your outfit and familiar)
//
// Replaces scripts/diet.js (2023-2026), which this is a port of; the
// KoLmafia layer below is Sacha Mallais's (TQuilla #2771003).

import <smmDietOptimizer.ash>
import <smmMuseumPolicy.ash>
import <smmPickaxeLedger.ash>
import <smmDailyPolicy.ash>
import <smmYeti.ash>
import <smmResourcePlanner.ash>
import <smmPricegun.ash>
import <smmConfirm.ash>

string smmDietTrim(string s) {
	matcher m = create_matcher("^\\s*(.*?)\\s*$", s);
	return m.find() ? m.group(1) : s;
}

float smmDietAbs(float x) { return x < 0 ? -x : x; }

// ---------------------------------------------------------------------------
// Options

string [string] smmDietParseArgs(string args) {
	string [string] opts;
	foreach i, part in split_string(args, "\\s+(?=\\w+=|noRefresh\\b|execute\\b|turngen\\b|finish\\b|nightcap\\b|fillBase\\b|sweat\\b|lastcall\\b|yes\\b)") {
		string p = smmDietTrim(part);
		if (p == "") continue;
		int eq = index_of(p, "=");
		if (eq < 0) opts[p] = "true";
		else opts[substring(p, 0, eq)] = substring(p, eq + 1);
	}
	if (opts contains "nightcap") opts["finish"] = "true";  // same thing
	return opts;
}

boolean smmDietOpt(string [string] opts, string name) { return opts contains name; }

// JavaScript's parseFloat: the number at the start of the text, or none.
boolean smmDietIsNumber(string s) {
	return create_matcher("^\\s*[-+]?(\\d+\\.?\\d*|\\.\\d+)", s).find();
}

float smmDietNumber(string s) {
	matcher m = create_matcher("^\\s*([-+]?(\\d+\\.?\\d*|\\.\\d+))", s);
	return m.find() ? m.group(1).to_float() : 0.0;
}

// JavaScript's parseInt: the integer at the start of the text, else 0.
int smmDietInt(string s) {
	matcher m = create_matcher("^\\s*([-+]?\\d+)", s);
	return m.find() ? m.group(1).to_int() : 0;
}

string smmDietPref(string name) { return get_property(name); }
int smmDietPrefInt(string name) { return smmDietInt(get_property(name)); }
boolean smmDietPrefBool(string name) { return get_property(name) == "true"; }

string smmDietFmt(float n) { return to_string(round(n), "%,d"); }

// ---------------------------------------------------------------------------
// Constants

int kSmmDietBudget = 1000000;    // the diet's own daily budget (smmDailyGate.ash has the same default)
float kSmmDietBudgetStep = 0.85; // each re-plan values an adventure this much lower
int kSmmDietPlanPasses = 16;     // re-plans for changed prices and for the budget
float kSmmDietPriceSlack = 1.3;  // pay at most 30% over the planned price
int kSmmDietCap = 200;           // most adventures rollover keeps (only enforced at rollover)
int kSmmDietThreeSheetsBonus = 10; // Wetted Whistle (1 turn): +10 rollover adventures if no turns follow finish
int kSmmDietLastPhase = 4;
int kSmmDietSweatPerCast = 25;
int kSmmDietSweatCastsPerDay = 3;
int kSmmDietSynthTargetTurns = 450;  // target turns of Synthesis: Greed (+300% Meat Drop)
int kSmmDietSynthMaxCasts = 15;      // default max daily Sweet Synthesis: Greed casts
int kSmmDietMaxSynthRepicks = 3;     // bounded fallback pair repicks on live-price rejection
int kSmmDietMaxEffectTurns = 450;    // default daily effect-valuation turn horizon (0 = uncapped, #796)
int kSmmDietStillsuitMinSweat = 250; // minimum familiarSweat drams before drinking stillsuit distillate (#796)
string kSmmDietSynthGreedName = "Synthesis: Greed";
string kSmmDietAug16Name = "Aug. 16th: Roller Coaster Day!";
string kSmmDietStillsuitName = "stillsuit distillate";
int smmDietMaxEffectTurnsNow = kSmmDietMaxEffectTurns;
int smmDietSynthTargetOverride = 0;
int smmDietMeatEffectTurnsNow = 0; // split-day Meat Drop turn horizon (0 = use smmDietMaxEffectTurnsNow, #796)
int smmDietMeatOffsetNow = 0;      // non-Barf turns ahead before Meat Drop effects pay off (e.g. pending labyrinth, #796)
boolean [string] smmDietSynthExcluded;
int smmDietSynthRepicks;
int smmDietSynthBaseCasts;
int smmDietSynthFullRoom = -1;
int smmDietSynthDrunkRoom = -1;
int smmDietSynthSpleenRoom = -1;
string smmDietSynthVerifiedPair;
float kSmmDietHuge = 1000000000000000.0;  // "no limit"

// Organ cleaning that KoLmafia lists only as a note tag ("-2 Drunkenness").
int smmDietOrganIndex(string organ) {
	switch (to_lower_case(organ)) {
	case "fullness": return 0;
	case "drunkenness": return 1;
	case "spleen": return 2;
	}
	return -1;
}

// Limited organ items: name -> KoLmafia counter, uses allowed. From
// KoLmafia's dailylimits.txt; the counter is a "true"/"false" flag or a count.
// Prefs without a leading underscore persist for the whole ascension.
record SmmDietLimit {
	string pref;
	int uses;
};

SmmDietLimit [string] smmDietOrganLimits = {
	"Kudzu salad": new SmmDietLimit("_kudzuSaladEaten", 1),
	"Miss Graves' vermouth": new SmmDietLimit("_missGravesVermouthDrunk", 1),
	"Mr. Burnsger": new SmmDietLimit("_mrBurnsgerEaten", 1),
	"The Plumber's mushroom stew": new SmmDietLimit("_plumbersMushroomStewEaten", 1),
	"The Mad Liquor": new SmmDietLimit("_madLiquorDrunk", 1),
	"Doc Clock's thyme cocktail": new SmmDietLimit("_docClocksThymeCocktailDrunk", 1),
	"Affirmation Cookie": new SmmDietLimit("_affirmationCookieEaten", 1),
	"Hodgman's blanket": new SmmDietLimit("_hodgmansBlanketDrunk", 1),
	"jar of fermented pickle juice": new SmmDietLimit("_pickleJuiceDrunk", 1),
	"extra-greasy slider": new SmmDietLimit("_extraGreasySliderEaten", 1),
	"tin cup of mulligan stew": new SmmDietLimit("_mulliganStewEaten", 1),
	"drippy caviar": new SmmDietLimit("_drippyCaviarUsed", 1),
	"drippy nugget": new SmmDietLimit("_drippyNuggetUsed", 1),
	"drippy plum(?)": new SmmDietLimit("_drippyPlumUsed", 1),
	"drippy pilsner": new SmmDietLimit("_drippyPilsnerUsed", 1),
	"glass of drippy wine": new SmmDietLimit("_drippyWineUsed", 1),
	"Pizza of Legend": new SmmDietLimit("pizzaOfLegendEaten", 1),
	"Calzone of Legend": new SmmDietLimit("calzoneOfLegendEaten", 1),
	"Deep Dish of Legend": new SmmDietLimit("deepDishOfLegendEaten", 1),
	"The Author's ink": new SmmDietLimit("_authorsInkUsed", 1),
	"The Inquisitor's unidentifiable object": new SmmDietLimit("_inquisitorsUnidentifiableObjectUsed", 1),
	"mansquito serum": new SmmDietLimit("_mansquitoSerumUsed", 1),
	"voodoo snuff": new SmmDietLimit("_voodooSnuffUsed", 1),
	"turkey blaster": new SmmDietLimit("_turkeyBlastersUsed", 3),
};

// Uses of a limited item left (today, or this ascension).
int smmDietLimitLeft(SmmDietLimit limit) {
	string v = smmDietPref(limit.pref);
	int used = v == "true" ? 1 : (v == "false" ? 0 : smmDietInt(v));
	return max(0, limit.uses - used);
}

// Spleen items whose value isn't adventures: name -> PvP fights.
int [string] smmDietSpleenPvp = {"Purple Beast energy drink": 3, "sweat-ade": 5};

// Equipment that adds organ capacity: slot and [stomach, liver, spleen].
// Accessories share the three accessory slots.
record SmmDietCapacity {
	string slot;
	int f;
	int d;
	int s;
};

SmmDietCapacity [string] smmDietCapacityGear = {
	"angelbone chopsticks": new SmmDietCapacity("acc", 1, 0, 0),
	"angelbone dice": new SmmDietCapacity("acc", 0, 1, 0),
	"devilbone rosary": new SmmDietCapacity("acc", 0, 1, 0),
	"devilbone corset": new SmmDietCapacity("shirt", 1, 0, 0),
	"angelbone totem": new SmmDietCapacity("weapon", 0, 0, 1),
	"devilbone greaves": new SmmDietCapacity("pants", 0, 0, 1),
};
string [int] smmDietCapacityOrder = {"angelbone chopsticks", "angelbone dice", "devilbone rosary", "devilbone corset", "angelbone totem", "devilbone greaves"};

// Clan speakeasy drinks, keyed by item id (names contain quotes / entities).
int [int] smmDietSpeakeasy = {
	7589: 250, 7590: 250, 7591: 250, 7592: 500, 7593: 500, 7594: 500,
	7595: 500, 7596: 5000, 7597: 10000, 7598: 20000, 7599: 100000,
};

// KoLmafia note tags -> the optimizer's "item class".
string [string] smmDietClassTags = {
	"SAUCY": "saucy food", "PIZZA": "pizza", "TACO": "taco", "SALAD": "salad",
	"LASAGNA": "lasagna", "BEER": "beer", "WINE": "wine",
};

// Non-organ items the optimizer uses as helpers or diminishing-return turngen.
// From index kSmmDietFirstChocolate on, they are chocolates/diminishing turngen.
string [int] smmDietHelpers = {
	"Ol' Scratch's salad fork", "fudge spork", "munchies pill", "Frosty's frosty mug",
	"BGE shotglass", "potion of the field gar", "pocket wish", "blue mana",
	"temporary X tattoos", "Taco Dan's Super Taco-Riffic Taco Sauce!", "Special Seasoning",
	"whet stone", "mini kiwi aioli",
	"fancy chocolate", "fancy but probably evil chocolate", "fancy chocolate car",
	"beet-flavored Mr. Mediocrebar", "cabbage-flavored Mr. Mediocrebar",
	"sweet-corn-flavored Mr. Mediocrebar", "choco-Crimbot",
	"chocolate seal-clubbing club", "chocolate turtle totem", "chocolate pasta spoon",
	"chocolate saucepan", "chocolate disco ball", "chocolate stolen accordion",
	"vitachoconutriment capsule", "chocolate cigar", "fancy chocolate sculpture",
	"LOV Extraterrestrial Chocolate", "extra time", "clock",
};
int kSmmDietFirstChocolate = 13;

boolean smmDietIsChocolate(string name) {
	foreach i, h in smmDietHelpers if (i >= kSmmDietFirstChocolate && h == name) return true;
	return false;
}

record SmmDietListed {
	string name;
	int [int] size;  // extenders
	float adv;       // simple items
	int pvp;
	int left;        // uses left today
};

SmmDietListed smmDietListed(string name, int f, int d, int s, float adv, int pvp, int left) {
	SmmDietListed x = new SmmDietListed();
	x.name = name;
	x.size = dtoSize(f, d, s);
	x.adv = adv;
	x.pvp = pvp;
	x.left = max(0, left);
	return x;
}

int smmDietUnusedFlag(string pref) { return smmDietPrefBool(pref) ? 0 : 1; }

// Organ-space extenders, with the uses left today.
SmmDietListed [int] smmDietExtenders() {
	SmmDietListed [int] l;
	l[0] = smmDietListed("mojo filter", 0, 0, -1, 0, 0, 3 - smmDietPrefInt("currentMojoFilters"));
	l[1] = smmDietListed("spice melange", -3, -3, 0, 0, 0, smmDietUnusedFlag("spiceMelangeUsed"));
	l[2] = smmDietListed("Ultra Mega Sour Ball", -3, -3, 0, 0, 0, smmDietUnusedFlag("_ultraMegaSourBallUsed"));
	l[3] = smmDietListed("lupine appetite hormones", -3, 0, 0, 0, 0, smmDietUnusedFlag("_lupineHormonesUsed"));
	l[4] = smmDietListed("sweet tooth", -1, 0, 0, 0, 0, smmDietUnusedFlag("_sweetToothUsed"));
	l[5] = smmDietListed("distention pill", -1, 0, 0, 0, 0, smmDietUnusedFlag("_distentionPillUsed"));
	l[6] = smmDietListed("cuppa Voraci tea", -1, 0, 0, 0, 0, smmDietUnusedFlag("_voraciTeaUsed"));
	l[7] = smmDietListed("cuppa Sobrie tea", 0, -1, 0, 0, 0, smmDietUnusedFlag("_sobrieTeaUsed"));
	l[8] = smmDietListed("synthetic dog hair pill", 0, -1, 0, 0, 0, smmDietUnusedFlag("_syntheticDogHairPillUsed"));
	l[9] = smmDietListed("alien plant pod", 0, -3, 0, 0, 0, smmDietUnusedFlag("_alienPlantPodUsed"));
	l[10] = smmDietListed("alien animal milk", -3, 0, 0, 0, 0, smmDietUnusedFlag("_alienAnimalMilkUsed"));
	return l;
}

// Items that give adventures or fights without using an organ, with the uses left.
SmmDietListed [int] smmDietSimple() {
	SmmDietListed [int] l;
	l[0] = smmDietListed("milk of magnesium", 0, 0, 0, 5, 0, smmDietUnusedFlag("_milkOfMagnesiumUsed"));
	l[1] = smmDietListed("essential tofu", 0, 0, 0, 5, 0, smmDietUnusedFlag("_essentialTofuUsed"));
	l[2] = smmDietListed("resolution: be more adventurous", 0, 0, 0, 2, 0, 5 - smmDietPrefInt("_resolutionAdv"));
	l[3] = smmDietListed("Hunger&trade; Sauce", 0, 0, 0, 3, 0, smmDietUnusedFlag("_hungerSauceUsed"));
	l[4] = smmDietListed("brain preservation fluid", 0, 0, 0, 5, 0, smmDietUnusedFlag("_brainPreservationFluidUsed"));
	l[5] = smmDietListed("Twelve Night Energy", 0, 0, 0, 12, 0, smmDietUnusedFlag("_twelveNightEnergyUsed"));
	l[6] = smmDietListed("confusing LED clock", 0, 0, 0, -5, 5, smmDietUnusedFlag("_confusingLEDClockUsed"));
	l[7] = smmDietListed("Jerks' Health&trade; Magazine", 0, 0, 0, 0, 1, 5 - smmDietPrefInt("_jerksHealthMagazinesUsed"));
	l[8] = smmDietListed("Meteorite-Ade", 0, 0, 0, 0, 5, 3 - smmDietPrefInt("_meteoriteAdesUsed"));
	return l;
}

// ---------------------------------------------------------------------------
// Museum collection. Until you are #1 for an item, every copy you own is
// collection stock, not free food. smmMuseumPolicy.ash decides how many owned
// copies are spare (beyond the #1 target); only those may be eaten, and a
// bought item is bought fresh rather than taken from the reserved copies.

record SmmDietSpare {
	int spare;
	int liquid;
};
SmmDietSpare [item] smmDietMuseumSpare;
boolean smmDietMuseumKnown;  // false when the Museum data is unavailable
string smmDietMuseumCreditError; // non-empty when persisted fresh credits or pending buy fail reconciliation

string kSmmDietPendingBuyKey = "_smm.diet.pendingBuy";
string kSmmDietMuseumPreReserveKey = "_smm.diet.museumPreReserve";
string kSmmDietFreshCreditsKey = "_smm.diet.freshCredits";
string kSmmDietCapacityLockKey = "_smm.diet.capacityLock";

string smmDietEpochNow() { return smmGameDate() + ":" + my_ascensions() + ":" + my_id(); }
int smmDietTotalOwnedCopies(item it) { return item_amount(it) + closet_amount(it) + (can_interact() ? storage_amount(it) : 0); }
int smmDietNewlyAcquiredCopies(int totalBefore, int totalAfter) { return max(0, totalAfter - totalBefore); }

int [int] smmDietParseEpochIntMap(string raw, string epoch) {
	int [int] out;
	if (epoch == "" || !raw.starts_with(epoch + "|")) return out;
	foreach i, entry in split_string(raw.substring(length(epoch) + 1), ";") {
		string [int] kv = split_string(entry, ":");
		if (count(kv) == 2 && kv[0].is_integer() && kv[1].is_integer()) out[kv[0].to_int()] = kv[1].to_int();
	}
	return out;
}

string smmDietFormatEpochIntMap(string epoch, int [int] m) {
	if (epoch == "" || count(m) == 0) return "";
	buffer out; out.append(epoch); out.append("|"); boolean first = true;
	foreach id, val in m {
		if (val < 0) continue;
		if (!first) out.append(";");
		out.append(id + ":" + val); first = false;
	}
	return first ? "" : out.to_string();
}

int smmDietReconciledFreshCredit(int persistedCredit, int actualOwned, int preReserve) {
	if (persistedCredit < 0 || preReserve < 0) return -1;
	if (persistedCredit == 0) return 0;
	if (actualOwned < preReserve || actualOwned - preReserve < persistedCredit) return -1;
	return min(persistedCredit, actualOwned - preReserve);
}

// Reconcile pendingBuy (`epoch|id|beforeOwned|reqQty|prevCredit|beforeMeat|prevSpent|prevBought|cap`).
record SmmDietPendingReconcile { string error; int itemId; int targetCredit; int targetSpent; int targetBought; };

SmmDietPendingReconcile smmDietReconcilePendingBuyState(string pendingRaw, string epoch, int actualOwned, int actualMeat, int curCredit, int curSpent, int curBought) {
	SmmDietPendingReconcile res; res.targetCredit = curCredit; res.targetSpent = curSpent; res.targetBought = curBought;
	if (pendingRaw == "" || epoch == "" || !pendingRaw.starts_with(epoch + "|")) return res;
	string [int] p = split_string(pendingRaw.substring(length(epoch) + 1), "\\|");
	if (count(p) != 8) { res.error = "pending_buy_reconcile"; return res; }
	for (int i = 0; i < 8; i++) if (!p[i].is_integer()) { res.error = "pending_buy_reconcile"; return res; }
	int itemId = p[0].to_int(); int beforeAmt = p[1].to_int(); int reqQty = p[2].to_int(); int prevCredit = p[3].to_int();
	int beforeMeat = p[4].to_int(); int prevSpent = p[5].to_int(); int prevBought = p[6].to_int(); int unitCap = p[7].to_int();
	if (itemId <= 0 || beforeAmt < 0 || reqQty <= 0 || prevCredit < 0 || beforeMeat < 0 || prevSpent < 0 || prevBought < 0 || unitCap < 0) { res.error = "pending_buy_reconcile"; return res; }
	int delta = actualOwned - beforeAmt; int targetCredit = prevCredit + delta; int meatDelta = beforeMeat - actualMeat;
	boolean badMeat = delta == 0 ? meatDelta != 0 : (unitCap == 0 ? meatDelta != 0 : (meatDelta <= 0 || meatDelta > delta * unitCap));
	if (delta < 0 || delta > reqQty || (curCredit != prevCredit && curCredit != targetCredit) || badMeat) { res.error = "pending_buy_reconcile"; return res; }
	res.itemId = itemId; res.targetCredit = targetCredit;
	res.targetSpent = max(curSpent, prevSpent + meatDelta); res.targetBought = max(curBought, prevBought + meatDelta);
	return res;
}

string smmDietReconcilePendingBuyFrom(string pendingRaw, string epoch, int actualOwned, int [int] freshCredits) {
	if (pendingRaw == "" || epoch == "" || !pendingRaw.starts_with(epoch + "|")) return "";
	string [int] p = split_string(pendingRaw.substring(length(epoch) + 1), "\\|");
	int itemId = count(p) >= 1 && p[0].is_integer() ? p[0].to_int() : 0;
	int beforeAmt = count(p) >= 2 && p[1].is_integer() ? p[1].to_int() : 0;
	int beforeMeat = count(p) >= 5 && p[4].is_integer() ? p[4].to_int() : 0;
	int unitCap = count(p) >= 8 && p[7].is_integer() ? p[7].to_int() : 0;
	int delta = actualOwned - beforeAmt;
	int impliedMeat = delta > 0 ? max(0, beforeMeat - delta * unitCap) : beforeMeat;
	SmmDietPendingReconcile r = smmDietReconcilePendingBuyState(pendingRaw, epoch, actualOwned, impliedMeat, freshCredits contains itemId ? freshCredits[itemId] : 0, 0, 0);
	if (r.error != "") return r.error;
	if (r.itemId > 0) { if (r.targetCredit > 0) freshCredits[r.itemId] = r.targetCredit; else remove freshCredits[r.itemId]; }
	return "";
}

// #438: a pending purchase record that contradicts the account (Meat moved for
// another reason before the restart, or the record is damaged) used to block
// every later diet run of the day. It is now settled the safe way round: the
// interrupted purchase earns no fresh credit, so whatever it bought stays
// Museum stock, and the budget is charged what the Meat balance lost, at most
// the purchase's own ceiling. itemId 0: nothing in the record could be used.
SmmDietPendingReconcile smmDietPendingBuyFallback(string pendingRaw, string epoch, int actualMeat, int curCredit, int curSpent, int curBought) {
	SmmDietPendingReconcile res; res.targetCredit = curCredit; res.targetSpent = curSpent; res.targetBought = curBought;
	if (pendingRaw == "" || epoch == "" || !pendingRaw.starts_with(epoch + "|")) return res;
	string [int] p = split_string(pendingRaw.substring(length(epoch) + 1), "\\|");
	if (count(p) < 1 || !p[0].is_integer() || p[0].to_int() <= 0) return res;
	res.itemId = p[0].to_int(); res.targetCredit = 0;
	if (count(p) != 8) return res;
	for (int i = 1; i < 8; i++) if (!p[i].is_integer() || p[i].to_int() < 0) return res;
	int reqQty = p[2].to_int(); int prevCredit = p[3].to_int(); int beforeMeat = p[4].to_int(); int prevSpent = p[5].to_int(); int prevBought = p[6].to_int(); int unitCap = p[7].to_int();
	res.targetCredit = max(0, min(curCredit, prevCredit));
	int ceiling = (unitCap > 0 && reqQty > 2000000000 / unitCap) ? 2000000000 : reqQty * unitCap;
	int charge = max(0, min(beforeMeat - actualMeat, ceiling));
	res.targetSpent = max(curSpent, prevSpent + charge); res.targetBought = max(curBought, prevBought + charge);
	return res;
}

// #438: a fresh credit the copies still owned no longer cover (some went into
// the Display Case between runs) is lowered to what they do cover, instead of
// blocking the diet for the rest of the day. Never raised; no record of the
// reserve before the purchase means no credit.
int smmDietLoweredFreshCredit(int persistedCredit, int actualOwned, boolean hasPreReserve, int preReserve) {
	if (persistedCredit <= 0 || !hasPreReserve || preReserve < 0) return 0;
	return max(0, min(persistedCredit, actualOwned - preReserve));
}

string smmDietReconcilePersistedMuseumState() {
	smmDietMuseumCreditError = ""; string epoch = smmDietEpochNow();
	int [int] credits = smmDietParseEpochIntMap(smmDietPref(kSmmDietFreshCreditsKey), epoch);
	string pendingRaw = smmDietPref(kSmmDietPendingBuyKey);
	if (pendingRaw != "" && pendingRaw.starts_with(epoch + "|")) {
		string [int] p = split_string(pendingRaw.substring(length(epoch) + 1), "\\|");
		int itemId = count(p) >= 1 && p[0].is_integer() ? p[0].to_int() : 0;
		item pit = to_item(itemId);
		int curSpent = smmDietPrefInt("_smm.diet.spent"); int curBought = smmDietPrefInt("_smm.diet.bought");
		SmmDietPendingReconcile r = smmDietReconcilePendingBuyState(pendingRaw, epoch, pit != $item[none] ? smmDietTotalOwnedCopies(pit) : -1, my_meat(), credits contains itemId ? credits[itemId] : 0, curSpent, curBought);
		if (r.error != "") {
			r = smmDietPendingBuyFallback(pendingRaw, epoch, my_meat(), credits contains itemId ? credits[itemId] : 0, curSpent, curBought);
			print("Diet: an interrupted purchase record did not match the account (" + pendingRaw + "); it is cleared with no fresh Museum credit for that purchase.", "orange");
		}
		if (r.itemId > 0) { if (r.targetCredit > 0) credits[r.itemId] = r.targetCredit; else remove credits[r.itemId]; }
		set_property(kSmmDietFreshCreditsKey, smmDietFormatEpochIntMap(epoch, credits));
		if (r.targetSpent > curSpent) set_property("_smm.diet.spent", to_string(r.targetSpent));
		if (r.targetBought > curBought) set_property("_smm.diet.bought", to_string(r.targetBought));
		set_property(kSmmDietPendingBuyKey, "");
	}
	int [int] preRes = smmDietParseEpochIntMap(smmDietPref(kSmmDietMuseumPreReserveKey), epoch);
	boolean lowerAny = false;
	int [int] creditIds;
	foreach itemId in credits creditIds[count(creditIds)] = itemId;
	foreach ci, itemId in creditIds {
		int credit = credits[itemId];
		if (credit <= 0) continue;
		item it = to_item(itemId);
		if (it == $item[none] || !is_displayable(it)) continue;
		if (!(preRes contains itemId) || smmDietReconciledFreshCredit(credit, smmDietTotalOwnedCopies(it), preRes[itemId]) < 0) {
			int lowered = smmDietLoweredFreshCredit(credit, smmDietTotalOwnedCopies(it), preRes contains itemId, (preRes contains itemId) ? preRes[itemId] : 0);
			print("Diet: the fresh Museum credit for " + it.name + " (" + credit + ") no longer matches the copies owned; lowered to " + lowered + ".", "orange");
			if (lowered > 0) credits[itemId] = lowered; else remove credits[itemId];
			lowerAny = true;
		}
	}
	if (lowerAny) set_property(kSmmDietFreshCreditsKey, smmDietFormatEpochIntMap(epoch, credits));
	return "";
}

int smmDietPersistedFreshCreditOf(item it) {
	if (it == $item[none] || !is_displayable(it)) return 0;
	int [int] c = smmDietParseEpochIntMap(smmDietPref(kSmmDietFreshCreditsKey), smmDietEpochNow());
	return c contains it.to_int() ? max(0, c[it.to_int()]) : 0;
}
int smmDietNextPreReserve(boolean hasPrev, int prevReserve, int curCredit, int curReserve) {
	return (!hasPrev || curCredit <= 0) ? max(0, curReserve) : prevReserve;
}
void smmDietSetPersistedFreshCredit(item it, int value) {
	if (it == $item[none] || !is_displayable(it)) return;
	string ep = smmDietEpochNow(); int [int] c = smmDietParseEpochIntMap(smmDietPref(kSmmDietFreshCreditsKey), ep);
	if (value > 0) c[it.to_int()] = value;
	else {
		remove c[it.to_int()];
		int [int] p = smmDietParseEpochIntMap(smmDietPref(kSmmDietMuseumPreReserveKey), ep);
		if (p contains it.to_int()) { remove p[it.to_int()]; set_property(kSmmDietMuseumPreReserveKey, smmDietFormatEpochIntMap(ep, p)); }
	}
	set_property(kSmmDietFreshCreditsKey, smmDietFormatEpochIntMap(ep, c));
}
void smmDietRecordMuseumPreReserve(item it, int reserved) {
	if (it == $item[none] || !is_displayable(it)) return;
	string ep = smmDietEpochNow(); int [int] p = smmDietParseEpochIntMap(smmDietPref(kSmmDietMuseumPreReserveKey), ep);
	int id = it.to_int();
	int next = smmDietNextPreReserve(p contains id, p contains id ? p[id] : 0, smmDietPersistedFreshCreditOf(it), reserved);
	if ((p contains id) && p[id] == next) return;
	p[id] = next; set_property(kSmmDietMuseumPreReserveKey, smmDietFormatEpochIntMap(ep, p));
}
void smmDietAdjustPersistedFreshCredit(item it, int delta) {
	if (it == $item[none] || delta == 0 || !is_displayable(it)) return;
	smmDietSetPersistedFreshCredit(it, max(0, smmDietPersistedFreshCreditOf(it) + delta));
}

void smmDietLoadMuseumSpare(boolean [item] candidates) {
	clear(smmDietMuseumSpare); smmDietMuseumKnown = true;
	string reconcileErr = smmDietReconcilePersistedMuseumState();
	foreach it in candidates {
		if (available_amount(it) <= 0 || !is_displayable(it)) continue;
		SmmDietSpare e = new SmmDietSpare(); e.spare = smmMuseumSpareCopies(it); e.liquid = round(smmItemLiquidValue(it));
		smmDietMuseumSpare[it] = e;
	}
	if (reconcileErr != "") return;
	string epoch = smmDietEpochNow();
	int [int] credits = smmDietParseEpochIntMap(smmDietPref(kSmmDietFreshCreditsKey), epoch);
	int [int] preRes = smmDietParseEpochIntMap(smmDietPref(kSmmDietMuseumPreReserveKey), epoch);
	foreach itemId, credit in credits {
		if (credit <= 0) continue;
		item it = to_item(itemId);
		if (it == $item[none] || !is_displayable(it)) continue;
		int usable = smmDietReconciledFreshCredit(credit, smmDietTotalOwnedCopies(it), preRes[itemId]);
		if (usable <= 0) continue;
		if (!(smmDietMuseumSpare contains it)) { SmmDietSpare e = new SmmDietSpare(); e.spare = usable; e.liquid = round(smmItemLiquidValue(it)); smmDietMuseumSpare[it] = e; }
		else smmDietMuseumSpare[it].spare = max(smmDietMuseumSpare[it].spare, usable);
	}
}

// Plan v5 2.7 with Sacha's decision D8 (#516, 2026-12-23): turns before
// casing. One distention pill and one synthetic dog hair pill a day come from
// stock, and an owned spice melange and cuppa Sobrie tea are used, even while
// the Museum still wants every copy; crimbo.store cases the rest at the close.
// Each has a once-a-day use flag (smmDietExtenders), so one copy is enough.
boolean [item] smmDietD8Stock = $items[distention pill, synthetic dog hair pill, spice melange, cuppa Sobrie tea, cuppa Voraci tea];
int smmDietD8Copies(item it, int have) { return (smmDietD8Stock contains it) ? min(max(0, have), 1) : 0; }

// Owned copies the diet may use up.
int smmDietSpareCopies(item it) {
	int have = available_amount(it);
	if (have <= 0 || !is_displayable(it)) return have;
	int d8 = smmDietD8Copies(it, have);
	if (!smmDietMuseumKnown || !(smmDietMuseumSpare contains it)) return d8;
	return max(d8, min(have, smmDietMuseumSpare[it].spare));
}

// Owned copies the Museum still needs: never consumed.
int smmDietReservedCopies(item it) { return max(0, available_amount(it) - smmDietSpareCopies(it)); }

int smmDietSpareAfterUse(int spare, int used) { return max(0, max(0, spare) - max(0, used)); }

void smmDietConsumeSpareSnapshot(item it, int used) {
	if (used <= 0 || !smmDietMuseumKnown || !(smmDietMuseumSpare contains it)) return;
	smmDietMuseumSpare[it].spare = smmDietSpareAfterUse(smmDietMuseumSpare[it].spare, used);
	smmDietAdjustPersistedFreshCredit(it, -used);
}

void smmDietCreditSpareSnapshot(item it, int added) {
	if (added <= 0 || !smmDietMuseumKnown || !is_displayable(it)) return;
	if (!(smmDietMuseumSpare contains it)) {
		SmmDietSpare e = new SmmDietSpare(); e.spare = added; e.liquid = autosell_price(it);
		smmDietMuseumSpare[it] = e;
	} else smmDietMuseumSpare[it].spare += added;
}

// ---------------------------------------------------------------------------
// Prices

record SmmDietPrice {
	boolean ok;      // false when the item can't be had
	float price;
	int limit;       // 0: none
	boolean owned;
};

SmmDietPrice [item] smmDietPriceCache;

// Items a finish could not buy in full today (#435): _smm.diet.shortItems. The
// market cannot supply the plan, so for the rest of the day they have no mall
// or store price and only spare owned copies (what was bought counts) are used.
boolean [item] smmDietShort;

// #390 3.1 (crimboDietGems): store-makeable 10-gem consumables (never bought from mall).
int [item] smmDietStorePrice;int [item] smmDietStoreMax;int [item] smmDietStoreKeep;boolean [item] smmDietStoreOnly;
void smmDietParseStorePrices(string r,boolean on){
clear(smmDietStorePrice);clear(smmDietStoreMax);clear(smmDietStoreKeep);clear(smmDietStoreOnly);if (!on) return;
foreach i,en in split_string(r,","){
string [int] f=split_string(en,":");if (count(f)!=4) continue;
boolean ok=true;foreach j,x in f if (!is_integer(x)||length(x)>=10) ok=false;if (!ok||length(f[2])>=6) continue;
item it=to_item(f[0].to_int());int p=f[1].to_int();int m=f[2].to_int();int k=f[3].to_int();
if (it!=$item[none]&&p>0&&m>0&&k>=0){smmDietStorePrice[it]=p;smmDietStoreMax[it]=m;smmDietStoreKeep[it]=k;smmDietStoreOnly[it]=true;}
}
}
void smmDietParseStorePrices(string r){smmDietParseStorePrices(r,get_property("smm.daily.crimboDietGems")=="true");}
void smmDietParseStoreOnly(string r,boolean on){if (!on) return;foreach i,en in split_string(r,",") if (is_integer(en)&&length(en)<10){item it=to_item(en.to_int());if (it!=$item[none]) smmDietStoreOnly[it]=true;}}
void smmDietParseStoreOnly(string r){smmDietParseStoreOnly(r,get_property("smm.daily.crimboDietGems")=="true");}
int smmDietStoreKeepFrom(int h,int sp,int res,int sup){return max(max(0,sup),max(0,h) - max(0,min(max(0,h),max(0,sp)) - max(0,res)));}
int smmDietStoreAffordableFrom(int h,int k,int p){return p<=0 ? 0 : max(0,h - max(0,k))/p;}
boolean smmDietStoreRowOkFrom(string nm,int k,int q){return nm!="chicken vapor"&&k==1&&q==10;}
record SmmDietStoreGem{boolean ok;coinmaster store;item gem;int per;int avail;};
SmmDietStoreGem smmDietStoreGemInfoNow(item it,boolean ckA){
SmmDietStoreGem info;coinmaster st="A Demonic Store".to_coinmaster();
if (st==$coinmaster[none]||(ckA&&!is_accessible(st))||!sells_item(st,it)) return info;
int [item] sc=sell_cost(st,it);item g=$item[none];int per=0;foreach gm,n in sc {g=gm;per=n;}
if (!smmDietStoreRowOkFrom(it.to_string(),count(sc),per)||g==$item[none]) return info;
if (smmPXGemPendingBlocksItem(smmMuseumTestedSetting(kSmmPXGemPendingKey),g.name)) return new SmmDietStoreGem(true,st,g,per,0);
int kN=smmDietStoreKeepFrom(item_amount(g),smmMuseumSpareCopies(g),get_property("smm.daily.crimboGemReserve").to_int(),smmDietStoreKeep[it]);
return new SmmDietStoreGem(true,st,g,per,max(0,item_amount(g) - kN));
}
boolean smmDietStoreUnfencedFrom(boolean inP,boolean f){return inP&&!f;}
int smmDietStoreBuyableNow(item it){
if (!smmDietStoreUnfencedFrom(smmDietStorePrice contains it,get_property("smm.daily.buyFence")!="")||smmDietStoreMax[it]<=0) return 0;
SmmDietStoreGem g=smmDietStoreGemInfoNow(it,true);return g.ok ? min(max(0,smmDietStoreMax[it]),g.avail/g.per) : 0;
}
int smmDietStoreWantFrom(int q,int mC,int af,boolean ex){int w=min(max(0,q),min(max(0,mC),max(0,af)));return (ex&&w<q) ? 0 : w;}
item smmDietStoreShortGemFrom(int [item] qB,item [item] gB,int [item] pB,int [item] aB){
int [item] nB;
foreach it,q in qB if (q>0&&(gB contains it)){item g=gB[it];nB[g]=(nB contains g ? nB[g] : 0)+q*((pB contains it) ? max(0,pB[it]) : 0);}
foreach g,req in nB if (req>((aB contains g) ? max(0,aB[g]) : 0)) return g;
return $item[none];
}
boolean smmDietStoreGroupAffordableFrom(int [item] qB,item [item] gB,int [item] pB,int [item] aB){return smmDietStoreShortGemFrom(qB,gB,pB,aB)==$item[none];}
int smmDietStoreBuyRaw(item it,int q,boolean ex){
if (q<=0||!smmDietStoreUnfencedFrom(smmDietStorePrice contains it,get_property("smm.daily.buyFence")!="")) return 0;
SmmDietStoreGem g=smmDietStoreGemInfoNow(it,true);if (!g.ok) return 0;
int w=smmDietStoreWantFrom(q,smmDietStoreMax[it],g.avail/g.per,ex);if (w<=0) return 0;
int b=item_amount(it);buy(g.store,w,it);int m=max(0,item_amount(it) - b);smmDietStoreMax[it]=max(0,smmDietStoreMax[it] - m);
if (m>0) print("Made "+m+" "+it+" at A Demonic Store ("+smmDietStorePrice[it]+" Meat at gem cost).","blue");
return m;
}
int smmDietStoreBuyRaw(item it,int q){return smmDietStoreBuyRaw(it,q,false);}
int smmDietStoreBuy(item it,int q){
int pR=smmDietReservedCopies(it);int tB=smmDietTotalOwnedCopies(it);int m=smmDietStoreBuyRaw(it,q);
int g=smmDietNewlyAcquiredCopies(tB,smmDietTotalOwnedCopies(it));
if (g>0){smmDietRecordMuseumPreReserve(it,pR);smmDietCreditSpareSnapshot(it,g);smmDietAdjustPersistedFreshCredit(it,g);}
return m;
}
boolean smmDietStoreAcquire(item it,int n){if (available_amount(it)>=n) return true;smmDietStoreBuy(it,n - available_amount(it));return available_amount(it)>=n;}

// Meat cost of one of an item: mall (or NPC store if cheaper). Untradeable
// items cost what a spare owned copy could otherwise be turned into (at least
// 1 meat) and are capped at the number of spare copies.
SmmDietPrice smmDietPriceOf(item it, boolean fresh) {
	if (!fresh && (smmDietPriceCache contains it) && smmDietPriceCache[it].ok) return smmDietPriceCache[it];
	if ((smmDietStorePrice contains it) && !(smmDietShort contains it)) { SmmDietPrice sp = new SmmDietPrice(); sp.ok = true; sp.price = smmDietStorePrice[it]; smmDietPriceCache[it] = sp; return sp; }
	if (smmDietStoreOnly contains it) {
		SmmDietPrice sp = new SmmDietPrice(); int spare = smmDietSpareCopies(it);
		if (spare > 0) { sp.ok = true; sp.price = max(1, smmDietMuseumSpare contains it ? smmDietMuseumSpare[it].liquid : autosell_price(it)); sp.limit = spare; sp.owned = true; }
		smmDietPriceCache[it] = sp; return sp;
	}
	float p = 0;
	boolean isShort = smmDietShort contains it;
	if (is_tradeable(it) && !isShort) {
		p = fresh ? mall_price(it) : historical_price(it);
		if (p <= 0 && !fresh) p = 0;
	}
	int npc = isShort ? 0 : npc_price(it);
	if (npc > 0 && (p <= 0 || npc < p)) p = npc;
	SmmDietPrice result = new SmmDietPrice();
	if (p > 0) {
		result.ok = true;
		result.price = p;
	} else {
		int spare = smmDietSpareCopies(it);
		int liquid = smmDietMuseumSpare contains it ? smmDietMuseumSpare[it].liquid : autosell_price(it);
		if (spare > 0) {
			result.ok = true;
			result.price = max(1, liquid);
			result.limit = spare;
			result.owned = true;
		}
	}
	smmDietPriceCache[it] = result;
	return result;
}

SmmDietPrice smmDietPriceOf(item it) { return smmDietPriceOf(it, false); }

// The spending rules (docs/aftercore-goals.md): nothing is bought above its
// average sale price. The average comes from Pricegun: an answer for this
// item with at least one sale and one history entry. Anything else is
// "unknown" (0).
float smmDietParseAverage(string text, int id) { return smmPricegunParseAverage(text, id); }

float [item] smmDietAverageCache;  // 0 when unknown

// Non-sticky: do not memoize entries produced under cacheonly or throttled tiers.
float smmDietAverageSalePrice(item it) {
	if (smmDietAverageCache contains it) return smmDietAverageCache[it];
	float avg = smmDietParseAverage(smmPricegunResponse(it), to_int(it));
	if (!smmPricegunSkipMemo()) smmDietAverageCache[it] = avg;
	return avg;
}

// What to do with a planned item the mall sells at price:
//   "buy"   at or under the price cap (a verified average plus 10%, see
//           smmPriceCap); an unknown average cannot buy;
//   "owned" above the cap, but spare copies are owned: use only those;
//   "drop"  above the cap and none to spare: leave it out of the diet.
string smmDietAverageRule(float price, float average, int spare) {
	if (average > 0 && price <= smmPriceCap(average)) return "buy";
	return spare > 0 ? "owned" : "drop";
}

// D8 (#516): milk of magnesium is bought at up to 2,000 Meat a copy whatever
// its average sale price says (5 adventures each). Every other item keeps the
// price cap, and an unknown average still cannot buy it.
int kSmmDietMilkCap = 2000;
boolean smmDietFixedCap(item it) { return it == $item[milk of magnesium]; }
int smmDietItemPriceCap(item it, float average) { return smmDietFixedCap(it) ? kSmmDietMilkCap : smmPriceCap(average); }
string smmDietAverageRule(item it, float price, float average, int spare) {
	if (!smmDietFixedCap(it)) return smmDietAverageRule(price, average, spare);
	if (price > 0 && price <= kSmmDietMilkCap) return "buy";
	return spare > 0 ? "owned" : "drop";
}
// No Pricegun request for an item whose cap does not depend on its average.
float smmDietAverageFor(item it) { return smmDietFixedCap(it) ? 0.0 : smmDietAverageSalePrice(it); }

// The most the diet may pay for one copy: the planned price with its slack,
// never more than the price cap (average sale price plus 10%), and never more
// than an equal share of the Meat left in the budget (left, for n copies;
// kSmmDietHuge for no budget to mind). Prices can rise between plan and purchase.
int smmDietBuyCap(float planned, float average, float left, int n) {
	int cap = ceil(planned * kSmmDietPriceSlack);
	if (average <= 0) return 0;
 cap = min(cap, smmPriceCap(average));
	if (n > 0 && left < kSmmDietHuge) cap = min(cap, floor(left / n));
	return max(0, cap);
}
int smmDietBuyCap(item it, float planned, float average, float left, int n) {
	if (!smmDietFixedCap(it)) return smmDietBuyCap(planned, average, left, n);
	int cap = kSmmDietMilkCap;
	if (n > 0 && left < kSmmDietHuge) cap = min(cap, floor(left / n));
	return max(0, cap);
}

// Whether the budget still has cost Meat in it. What costs nothing is always
// allowed, even on a budget already passed.
boolean smmDietCanAfford(float cost, float left) { return cost <= 0 || left >= cost; }

int smmDietBudget(string [string] opts) {
	string explicit = opts contains "budget" ? opts["budget"] : smmDietPref("smm.diet.budget");
	matcher m = create_matcher("^\\s*[-+]?\\d+", explicit);
	return m.find() ? max(0, smmDietInt(explicit)) : kSmmDietBudget;
}

// ---------------------------------------------------------------------------
// Magical sausages: no fullness, 1 adventure each, 23 a day. Owned spare ones
// are free; more are ground from casings with a Kramco Sausage-o-Matic for
// 111 meat times the number made today (meat already in the grinder counts).
// Priced at the average cost of all of them, since at any sensible adventure
// value every one is worth eating.

// Meat the grinder asks for n more sausages, when made were made today and
// it already holds units Meat.
int smmDietSausageCost(int n, int made, int units) {
	int cost = 0;
	for (int j = 1; j <= n; j++) cost += 111 * (made + j);
	return max(0, cost - units);
}

// How many of n more sausages that Meat already covers.
int smmDietFreeSausages(int n, int made, int units) {
	int free = 0;
	while (free < n && smmDietSausageCost(free + 1, made, units) == 0) free += 1;
	return free;
}

// Sausages to grind: never from a casing the Museum still needs (#437).
int smmDietSausagesToMake(int left, int owned, int casings, int spareCasings) {
	return max(0, min(left - owned, min(casings, spareCasings)));
}

// Sacha (2027-01-01, #796): relax sausage casing protection once Display Case
// reaches top 1 (allow grinding up to the day's remaining sausage cap from
// available inventory casings); remove restriction completely at top 1 + 50%.
int smmDietSausageCasingsUsable(int available, int spare, int dailyLeft, string tier) {
	if (tier == "remove") return max(0, available);
	if (tier == "relax") return max(0, min(available, max(spare, dailyLeft)));
	return max(0, min(available, spare));
}

// What a spare casing could otherwise be sold for, per sausage ground. It is in
// the sausage's planned price but is not Meat paid (smmDietCashPrice leaves it out).
float smmDietSausageCasingValue;

// The planned price of one sausage: the grinder's Meat and the casings' value,
// averaged over all n sausages (owned ones cost nothing).
float smmDietSausagePrice(int makeCost, int make, float casingValue, int n) {
	return n <= 0 ? 1.0 : max(1.0, round((makeCost + make * max(0.0, casingValue)) / n));
}

// The share of that price that is casing value, not Meat.
float smmDietSausageCasingShare(int make, float casingValue, int n) {
	return n <= 0 ? 0.0 : make * max(0.0, casingValue) / n;
}

DietItem smmDietNewItem(string name) {
	DietItem e = new DietItem();
	e.name = name;
	e.free = -1;
	return e;
}

int smmDietSausageDailyCapLeft() {
	return smmRPAllowedUses(max(0, 23 - smmDietPrefInt("_sausagesEaten")), smmRPItemCosts($item[magical sausage]));
}

boolean smmDietSausageEntry(DietItem e) {
	item it = $item[magical sausage];
	smmDietSausageCasingValue = 0.0;
	int left = smmDietSausageDailyCapLeft();
	if (left <= 0) return false;
	int owned = min(left, smmDietSpareCopies(it));
	int make = 0;
	int makeCost = 0;
	int free = 0;
	if (available_amount($item[Kramco Sausage-o-Matic&trade;]) > 0 || available_amount($item[replica Kramco Sausage-o-Matic&trade;]) > 0) {
		item casing = $item[magical sausage casing];
		int usableCasings = smmDietSausageCasingsUsable(available_amount(casing), smmDietSpareCopies(casing), max(0, left - owned), smmMuseumProtectionTier(casing));
		make = smmDietSausagesToMake(left, owned, available_amount(casing), usableCasings);
		makeCost = smmDietSausageCost(make, smmDietPrefInt("_sausagesMade"), smmDietPrefInt("sausageGrinderUnits"));
		free = smmDietFreeSausages(make, smmDietPrefInt("_sausagesMade"), smmDietPrefInt("sausageGrinderUnits"));
	}
	int n = owned + make;
	if (n <= 0) return false;
	e.name = it.name;
	e.advmin = 1;
	e.advmax = 1;
	e.type = "simple";
	e.hasSize = true;
	e.size = dtoSize(0, 0, 0);
	e.limit = n;
	float casingValue = (make > 0 && (smmDietMuseumSpare contains $item[magical sausage casing])) ? max(0, smmDietMuseumSpare[$item[magical sausage casing]].liquid) : 0.0;
	e.price = smmDietSausagePrice(makeCost, make, casingValue, n);
	smmDietSausageCasingValue = smmDietSausageCasingShare(make, casingValue, n);
	e.owned = true;
	e.eat = true;
	e.free = owned + free;  // the ones that cost no Meat
	return true;
}

// ---------------------------------------------------------------------------
// Sweet Synthesis: Greed (+300% Meat Drop, 30 turns per 1 spleen) and
// Aug. 16th: Roller Coaster Day! (-1 fullness skill extender).

boolean smmDietSynthesisGreedEnabled(string setting) {
	return to_lower_case(smmDietTrim(setting)) != "false";
}

int smmDietSynthesisGreedCasts(int targetTurns, int existingTurns, int maxCasts, int castToday) {
	int remainingMax = max(0, maxCasts - max(0, castToday));
	if (targetTurns <= 0 || remainingMax <= 0 || existingTurns >= targetTurns) return 0;
	return min(remainingMax, ceil(to_float(targetTurns - existingTurns) / 30.0));
}

int smmDietSynthesisGreedCasts(int targetTurns, int existingTurns, int maxCasts) {
	return smmDietSynthesisGreedCasts(targetTurns, existingTurns, maxCasts, 0);
}

// Feasible Sweet Synthesis casts given remaining spleen room and usable spleen cleaners
// (mojo filters plus food/booze cleaners bounded by available stomach/liver room).
int smmDietMaxSynthSpleenCasts(int spleenRoom, int cleanerSpleen) {
	return max(0, spleenRoom) + max(0, cleanerSpleen);
}

int smmDietSpleenCleanerCapacity(DietItem [int] consumables, float maxExtenderPrice, int fullRoom, int drunkRoom) {
	int fullLeft = fullRoom >= 0 ? max(0, fullRoom) : -1;
	int drunkLeft = drunkRoom >= 0 ? max(0, drunkRoom) : -1;
	if (fullLeft >= 0 || drunkLeft >= 0) {
		foreach idx, e in consumables {
			if (!e.hasSize) continue;
			int lim = e.limit > 0 ? e.limit : 1;
			if (fullLeft >= 0 && e.size[0] < 0) fullLeft += (-e.size[0]) * lim;
			if (drunkLeft >= 0 && e.size[1] < 0) drunkLeft += (-e.size[1]) * lim;
		}
	}
	int extra = 0;
	foreach idx, e in consumables {
		if (!e.hasSize || e.size[2] >= 0) continue;
		if (e.type == "extender" && maxExtenderPrice > 0.0 && !e.owned && e.price >= maxExtenderPrice) continue;
		int lim = e.limit > 0 ? e.limit : kSmmDietSynthMaxCasts;
		if (e.size[0] > 0 && fullLeft >= 0) {
			lim = min(lim, fullLeft / e.size[0]);
			fullLeft -= lim * e.size[0];
		}
		if (e.size[1] > 0 && drunkLeft >= 0) {
			lim = min(lim, drunkLeft / e.size[1]);
			drunkLeft -= lim * e.size[1];
		}
		if (lim > 0) extra += (-e.size[2]) * lim;
	}
	return extra;
}

int smmDietSpleenCleanerCapacity(DietItem [int] consumables, float maxExtenderPrice) {
	return smmDietSpleenCleanerCapacity(consumables, maxExtenderPrice, -1, -1);
}

record SmmDietSynthPair {
	boolean ok;
	item a;
	item b;
	float priceA;
	float priceB;
	boolean owned;
	boolean ownedA;
	boolean ownedB;
	boolean verified;
	int limit;
};

SmmDietSynthPair smmDietPickSynthesisPair(item [int] candies, float [item] prices, boolean [item] ownedOnly, int [item] spares, effect eff, int wantCasts, float valuePerCast) {
	SmmDietSynthPair best = new SmmDietSynthPair();
	float bestNet = -kSmmDietHuge;
	float bestCost = kSmmDietHuge;
	int n = count(candies);
	int targetCasts = max(1, wantCasts);
	for (int i = 0; i < n; i++) {
		item a = candies[i];
		if (!(prices contains a) || !(prices[a] > 0)) continue;
		for (int j = i; j < n; j++) {
			item b = candies[j];
			if (!(prices contains b) || !(prices[b] > 0)) continue;
			if (sweet_synthesis_result(a, b) != eff) continue;
			int lim = 0;
			boolean isOwnedA = ownedOnly[a];
			boolean isOwnedB = ownedOnly[b];
			boolean isOwned = false;
			if (a == b) {
				if (isOwnedA) {
					lim = spares[a] / 2;
					if (lim < 1) continue;
					isOwned = true;
				}
			} else {
				if (isOwnedA && isOwnedB) {
					lim = min(spares[a], spares[b]);
					if (lim < 1) continue;
					isOwned = true;
				} else if (isOwnedA) {
					lim = spares[a];
					if (lim < 1) continue;
				} else if (isOwnedB) {
					lim = spares[b];
					if (lim < 1) continue;
				}
			}
			float cost = prices[a] + prices[b];
			if (valuePerCast > 0.0 && cost >= valuePerCast) continue;
			int usableCasts = lim > 0 ? min(targetCasts, lim) : targetCasts;
			float net = valuePerCast > 0.0 ? usableCasts * (valuePerCast - cost) : -cost;
			if (!best.ok || net > bestNet + kDietEpsilon || (smmDietAbs(net - bestNet) <= kDietEpsilon && cost + kDietEpsilon < bestCost)) {
				best.ok = true;
				best.a = a;
				best.b = b;
				best.priceA = prices[a];
				best.priceB = prices[b];
				best.owned = isOwned;
				best.ownedA = isOwnedA;
				best.ownedB = isOwnedB;
				best.limit = lim;
				bestNet = net;
				bestCost = cost;
			}
		}
	}
	return best;
}

SmmDietSynthPair smmDietPickSynthesisPair(item [int] candies, float [item] prices, boolean [item] ownedOnly, int [item] spares, effect eff) {
	return smmDietPickSynthesisPair(candies, prices, ownedOnly, spares, eff, 1, 0.0);
}

// Pareto-optimal pruning per compatibility class (sorted ascending by price):
// keep a candy whenever fewer than 2 already-kept cheaper candies in the same
// class have >= its effective cast capacity (up to 2*wantCasts for same-candy pairs).
item [int] smmDietPruneSynthCandidates(item [int] sortedComplex, boolean [item] ownedOnly, int [item] spares, int wantCasts) {
	item [int] candidates;
	if (count(sortedComplex) == 0) return candidates;
	item pivot = sortedComplex[0];
	int capNeed = 2 * max(1, wantCasts);
	item [effect, int] kept;
	int [effect] keptCount;
	foreach i, it in sortedComplex {
		effect bucket = sweet_synthesis_result(pivot, it);
		int cap = ownedOnly[it] ? min(capNeed, spares[it]) : capNeed;
		int dominating = 0;
		for (int j = 0; j < keptCount[bucket] && dominating < 2; j++) {
			item prev = kept[bucket, j];
			int prevCap = ownedOnly[prev] ? min(capNeed, spares[prev]) : capNeed;
			if (prevCap >= cap) dominating += 1;
		}
		if (dominating < 2) {
			kept[bucket, keptCount[bucket]] = it;
			keptCount[bucket] += 1;
			candidates[count(candidates)] = it;
		}
	}
	return candidates;
}

SmmDietSynthPair smmDietFindSynthesisPair(effect eff, boolean [string] excluded, int wantCasts, float valuePerCast) {
	item [int] allComplex;
	float [item] prices;
	boolean [item] ownedOnly;
	int [item] spares;
	foreach it in $items[] {
		if (it.candy_type != "complex" || excluded[it.name]) continue;
		SmmDietPrice pr = smmDietPriceOf(it);
		if (!pr.ok || !(pr.price > 0)) continue;
		if (is_tradeable(it) && pr.owned) continue; // unpriced tradeable candy: never value at autosell
		allComplex[count(allComplex)] = it;
		prices[it] = pr.price;
		ownedOnly[it] = pr.owned;
		spares[it] = pr.limit;
	}
	if (count(allComplex) == 0) return new SmmDietSynthPair();
	sort allComplex by prices[value];
	item [int] candidates = smmDietPruneSynthCandidates(allComplex, ownedOnly, spares, wantCasts);
	return smmDietPickSynthesisPair(candidates, prices, ownedOnly, spares, eff, wantCasts, valuePerCast);
}

string smmDietSynthPairKey(DietItem e) { return e.synthA + "|" + e.synthB; }

boolean smmDietSynthNeedsLiveVerify(DietItem e) {
	if (e.synthA == "") return false;
	if (!is_tradeable(to_item(e.synthA)) && !is_tradeable(to_item(e.synthB))) return false;
	return smmDietSynthVerifiedPair != smmDietSynthPairKey(e);
}

boolean smmDietDropUnverifiedSynth(int [string] units, DietItem [int] consumables) {
	boolean dropped = false;
	int [int] keys;
	foreach c in consumables keys[count(keys)] = c;
	foreach k, c in keys {
		DietItem e = consumables[c];
		if (units[e.name] > 0 && smmDietSynthNeedsLiveVerify(e)) {
			remove consumables[c];
			dropped = true;
		}
	}
	return dropped;
}

void smmDietApplySynthPair(DietItem e, SmmDietSynthPair pair, int casts) {
	e.price = max(1.0, pair.priceA + pair.priceB);
	e.synthA = pair.a.name;
	e.synthB = pair.b.name;
	e.synthPriceA = pair.priceA;
	e.synthPriceB = pair.priceB;
	e.owned = pair.owned;
	e.synthOwnedA = pair.ownedA;
	e.synthOwnedB = pair.ownedB;
	e.limit = pair.limit > 0 ? min(casts, pair.limit) : casts;
	e.specialprice = pair.a == pair.b ? "2x " + pair.a.name : pair.a.name + " + " + pair.b.name;
	smmDietSynthVerifiedPair = pair.verified ? smmDietSynthPairKey(e) : "";
}

// Effective Meat Drop turns covered by `duration` added on top of `existing`
// when the first `offset` turns have 0 Meat value (e.g. pending Crimbo
// labyrinth turns) and total useful horizon ends at `horizon` (0 = uncapped).
int smmDietOffsetWindowTurns(int duration, int existing, int offset, int horizon) {
	if (duration <= 0) return 0;
	int start = max(0, existing);
	int end = start + duration;
	if (horizon > 0) end = min(end, horizon);
	int winStart = max(start, max(0, offset));
	return max(0, end - winStart);
}

// Per-cast Synthesis: Greed Meat value when `casts` casts (30t each) must span
// `offset` non-Barf turns before reaching Barf turns up to `targetTurns`.
float smmDietSynthGreedCastValue(int casts, int existingTurns, int offset, int targetTurns, float meatRate) {
	if (casts <= 0 || !(meatRate > 0.0)) return 0.0;
	int barfTurns = smmDietOffsetWindowTurns(casts * 30, existingTurns, offset, targetTurns);
	if (barfTurns <= 0) return 0.0;
	return to_float(round(to_float(barfTurns) * 300.0 * meatRate / to_float(casts)));
}

int smmDietSynthTargetNow() {
	int targetTurns = smmDietIsNumber(smmDietPref("smm.diet.synthesisGreedTarget"))
		? max(0, smmDietInt(smmDietPref("smm.diet.synthesisGreedTarget"))) : kSmmDietSynthTargetTurns;
	if (smmDietSynthTargetOverride > 0) targetTurns = min(targetTurns, smmDietSynthTargetOverride);
	return targetTurns;
}

// Recompute offset-aware Synthesis: Greed per-cast valuation from the entry's
// current cast cap (pair stock cap, budget cap, or owned-only restriction).
// Removes the entry when its capped casts do not survive past offset profitably.
boolean smmDietSyncSynthOffsetValue(DietItem [int] consumables, float meatRate, int existingGreed, int offset, int targetTurns) {
	if (offset <= 0) return false;
	boolean changed = false;
	int [int] keys;
	foreach c in consumables keys[count(keys)] = c;
	foreach ki, c in keys {
		DietItem e = consumables[c];
		if (e.synthA == "") continue;
		float v = smmDietSynthGreedCastValue(e.limit, existingGreed, offset, targetTurns, meatRate);
		int rounded = round(v);
		if (e.limit <= 0 || !(v > 0.0) || e.price >= v) {
			remove consumables[c];
			changed = true;
		} else if (e.effectValue != rounded) {
			e.effectValue = rounded;
			e.effectvalue = rounded;
			changed = true;
		}
	}
	return changed;
}

boolean smmDietSynthesisGreedEntry(DietItem e, boolean [string] excluded, float [string] rates, int spleenRoom) {
	if (!smmDietSynthesisGreedEnabled(smmDietPref("smm.diet.synthesisGreed"))) return false;
	if (excluded[kSmmDietSynthGreedName] || !have_skill($skill[Sweet Synthesis])) return false;
	float meatRate = rates["Meat Drop"];
	if (!(meatRate > 0)) return false;
	int targetTurns = smmDietSynthTargetNow();
	int maxCasts = smmDietIsNumber(smmDietPref("smm.diet.synthesisGreedMax"))
		? max(0, smmDietInt(smmDietPref("smm.diet.synthesisGreedMax"))) : kSmmDietSynthMaxCasts;
	int existingGreed = have_effect($effect[Synthesis: Greed]);
	int casts = smmDietSynthesisGreedCasts(targetTurns, existingGreed, maxCasts, smmDietPrefInt("_smm.diet.synthGreedCasts"));
	if (casts <= 0) return false;
	float effectVal = smmDietSynthGreedCastValue(casts, existingGreed, smmDietMeatOffsetNow, targetTurns, meatRate);
	if (spleenRoom >= 0) {
		int feasible = smmDietMaxSynthSpleenCasts(spleenRoom, smmDietSpleenCleanerCapacity(dietConsumables, effectVal, smmDietSynthFullRoom, smmDietSynthDrunkRoom));
		casts = min(casts, feasible);
		effectVal = smmDietSynthGreedCastValue(casts, existingGreed, smmDietMeatOffsetNow, targetTurns, meatRate);
	}
	if (casts <= 0 || !(effectVal > 0.0)) return false;
	SmmDietSynthPair pair = smmDietFindSynthesisPair($effect[Synthesis: Greed], excluded, casts, effectVal);
	if (!pair.ok) return false;
	int actualCasts = pair.limit > 0 ? min(casts, pair.limit) : casts;
	if (smmDietMeatOffsetNow > 0) {
		effectVal = smmDietSynthGreedCastValue(actualCasts, existingGreed, smmDietMeatOffsetNow, targetTurns, meatRate);
		if (actualCasts <= 0 || !(effectVal > 0.0) || max(1.0, pair.priceA + pair.priceB) >= effectVal) return false;
	}
	smmDietSynthBaseCasts = casts;
	e.name = kSmmDietSynthGreedName;
	e.advmin = 0;
	e.advmax = 0;
	e.type = "spleen";
	e.hasSize = true;
	e.size = dtoSize(0, 0, 1);
	e.effectName = kSmmDietSynthGreedName;
	e.effectTurns = 30;
	e.effectRawTurns = 30;
	e.effectValue = round(effectVal);
	e.effectvalue = e.effectValue;
	smmDietApplySynthPair(e, pair, casts);
	return true;
}

boolean smmDietSynthesisGreedEntry(DietItem e, boolean [string] excluded, float [string] rates) {
	return smmDietSynthesisGreedEntry(e, excluded, rates, -1);
}

boolean smmDietAug16Available(boolean hasSkill, boolean castToday, int augCasts, boolean isAug16, int allowedUses) {
	return hasSkill && !castToday && (isAug16 || augCasts < 5) && allowedUses > 0;
}

// temporary X tattoos grants Straight-Edgy (rollover adventures ONLY if rolling over
// completely sober, 0 drunkenness). Never buy it on days where booze/nightcap is drunk (#822).
boolean smmDietXTattooEligible(int currentDrunk, int straightEdgyTurns, boolean canDrink, int liverLimit) {
	return currentDrunk == 0 && straightEdgyTurns == 0 && (!canDrink || liverLimit <= 0);
}

// Gluttony Enthusiast (#822): recovers 1 fullness once per calendar day on eating
// a large food (fullness >= smm.diet.gluttonyMinSize, default 5). Keyed on game date
// (not ascension epoch) so a 2-leg same-day loop never over-plans Leg 2 fullness.
string kSmmDietGluttonyUsedKey = "_smm.diet.gluttonyUsed";
int smmDietGluttonyMinSize() {
	string raw = smmDietPref("smm.diet.gluttonyMinSize");
	return smmDietIsNumber(raw) ? max(2, smmDietInt(raw)) : 5;
}
boolean smmDietGluttonyAvailableFrom(boolean hasSkill, string usedDay, string todayDate) {
	return hasSkill && todayDate != "" && usedDay != todayDate;
}
boolean smmDietGluttonyAvailableNow() {
	skill sk = to_skill("Gluttony Enthusiast");
	return smmDietGluttonyAvailableFrom(sk != $skill[none] && have_skill(sk), smmDietPref(kSmmDietGluttonyUsedKey), smmGameDate());
}

// Tiny Stillsuit distillate (#796): 1 inebriety, round(familiarSweat^0.4)
// unboosted adventures, resets familiarSweat to 0 when drunk.
int smmDietStillsuitAdventures(int sweat) {
	if (sweat < 10) return 0;
	return round(to_float(sweat) ** 0.4);
}

int smmDietStillsuitMinSweat() {
	string pref = smmDietPref("smm.diet.stillsuitMinSweat");
	return smmDietIsNumber(pref) ? max(10, smmDietInt(pref)) : kSmmDietStillsuitMinSweat;
}

boolean smmDietStillsuitTestMode;
int smmDietStillsuitTestInv;
int smmDietStillsuitTestEq;
int smmDietStillsuitTestSweat;
int smmDietStillsuitTestInebriety;
familiar smmDietStillsuitTestActiveFam;
item [familiar] smmDietStillsuitTestFamEquip;
boolean smmDietStillsuitTestUnequipFail;
boolean smmDietStillsuitTestRestoreFail;
boolean smmDietStillsuitTestDrinkFail;
int smmDietStillsuitTestUnequipCalls;
int smmDietStillsuitTestRestoreCalls;
int smmDietStillsuitTestDrinkCalls;

int smmDietStillsuitInvNow() { return smmDietStillsuitTestMode ? smmDietStillsuitTestInv : item_amount($item[tiny stillsuit]); }
int smmDietStillsuitEqNow() { return smmDietStillsuitTestMode ? smmDietStillsuitTestEq : equipped_amount($item[tiny stillsuit]); }
familiar smmDietStillsuitActiveFamNow() { return smmDietStillsuitTestMode ? smmDietStillsuitTestActiveFam : my_familiar(); }
item [familiar] smmDietStillsuitFamEquipNow() { return smmDietStillsuitTestMode ? smmDietStillsuitTestFamEquip : all_familiar_equipped_equipment(); }
item smmDietStillsuitFamItemNow(familiar fam) {
	if (smmDietStillsuitTestMode) return (smmDietStillsuitTestFamEquip contains fam) ? smmDietStillsuitTestFamEquip[fam] : $item[none];
	return familiar_equipped_equipment(fam);
}
int smmDietStillsuitSweatNow() { return smmDietStillsuitTestMode ? smmDietStillsuitTestSweat : smmDietPrefInt("familiarSweat"); }
int smmDietStillsuitInebrietyNow() { return smmDietStillsuitTestMode ? smmDietStillsuitTestInebriety : my_inebriety(); }

boolean smmDietStillsuitReadyFrom(int invAmt, int eqAmt) {
	return invAmt > 0 || eqAmt > 0;
}

// Locate an inactive terrarium familiar holding tiny stillsuit when it is not
// already in inventory or equipped on the active familiar (#807).
familiar smmDietStillsuitHolderFrom(int invAmt, int eqAmt, familiar activeFam, item [familiar] famEquip) {
	if (smmDietStillsuitReadyFrom(invAmt, eqAmt)) return $familiar[none];
	foreach fam, eq in famEquip
		if (fam != $familiar[none] && fam != activeFam && eq == $item[tiny stillsuit]) return fam;
	return $familiar[none];
}

// Only count inventory, active familiar, and inactive terrarium familiars:
// KoLmafia's StillSuitRequest ignores closet/storage copies (#807).
boolean smmDietHaveStillsuitFrom(int invAmt, int eqAmt, familiar activeFam, item [familiar] famEquip) {
	return smmDietStillsuitReadyFrom(invAmt, eqAmt)
		|| smmDietStillsuitHolderFrom(invAmt, eqAmt, activeFam, famEquip) != $familiar[none];
}

boolean smmDietHaveStillsuit() {
	return smmDietHaveStillsuitFrom(smmDietStillsuitInvNow(), smmDietStillsuitEqNow(), smmDietStillsuitActiveFamNow(), smmDietStillsuitFamEquipNow());
}

boolean smmDietStillsuitAvailable(boolean owned, int sweat, int minSweat, boolean canDrinkNow) {
	return owned && canDrinkNow && sweat >= max(10, minSweat) && smmDietStillsuitAdventures(sweat) > 0;
}

boolean smmDietStillsuitEntry(DietItem e, boolean owned, int sweat, int minSweat, boolean canDrinkNow) {
	if (!smmDietStillsuitAvailable(owned, sweat, minSweat, canDrinkNow)) return false;
	int adv = smmDietStillsuitAdventures(sweat);
	e.name = kSmmDietStillsuitName;
	e.advmin = adv;
	e.advmax = adv;
	e.type = "booze";
	e.hasSize = true;
	e.size = dtoSize(0, 1, 0);
	e.limit = 1;
	e.price = 1;
	e.owned = true;
	e.free = 1;
	e.noBoost = true;
	e.specialprice = "tiny stillsuit (" + sweat + " drams)";
	return true;
}

// ---------------------------------------------------------------------------
// Effects. A consumable that gives an effect (Sacramento wine: 50 adventures
// of +50% Item Drop) is worth more than its adventures. Effects only wear off
// as you adventure, so every turn of one counts, whenever it is consumed.
// Each modifier below is worth a set amount of meat per adventure per point,
// given as a fraction of the adventure value and anchored at +100% Item Drop
// = a fifth of an adventure. The rest are rough estimates relative to that
// for aftercore farming; override any of them with its option or preference
// (see smmDietEffectRates). Left out: modifiers whose worth has no fixed sign
// or size (Combat Rate, Fumble, zone- and path-specific ones).
float [string] smmDietEffectModifiers = {
	// drops
	"Item Drop": 0.002, "Item Drop Penalty": 0.002, "Sporadic Item Drop": 0.0005,
	"Meat Drop": 0.001, "Meat Drop Penalty": 0.001, "Sporadic Meat Drop": 0.00025,
	"Food Drop": 0.0005, "Booze Drop": 0.0005, "Candy Drop": 0.0005, "Gear Drop": 0.0005,
	"Hat Drop": 0.0005, "Weapon Drop": 0.0005, "Offhand Drop": 0.0005, "Shirt Drop": 0.0005,
	"Pants Drop": 0.0005, "Accessory Drop": 0.0005, "Spleen Drop": 0.0005, "Potion Drop": 0.0005,
	"Pickpocket Chance": 0.0005,
	// familiar
	"Familiar Weight": 0.005, "Hidden Familiar Weight": 0.005, "Familiar Weight Percent": 0.001,
	"Familiar Experience": 0.005, "Familiar Action Bonus": 0.0005, "Familiar Damage": 0.00002,
	// stats and experience
	"Experience": 0.0005, "Monster Level": 0.0002, "Monster Level Percent": 0.0002,
	"Muscle Experience": 0.0002, "Mysticality Experience": 0.0002, "Moxie Experience": 0.0002,
	"Muscle Experience Percent": 0.00005, "Mysticality Experience Percent": 0.00005,
	"Moxie Experience Percent": 0.00005,
	"Muscle": 0.00002, "Mysticality": 0.00002, "Moxie": 0.00002,
	"Muscle Percent": 0.00002, "Mysticality Percent": 0.00002, "Moxie Percent": 0.00002,
	// HP and MP (a cheaper skill is a negative Mana Cost)
	"Maximum HP": 0.000005, "Maximum MP": 0.000005, "Maximum HP Percent": 0.00001, "Maximum MP Percent": 0.00001,
	"HP Regen Min": 0.00002, "HP Regen Max": 0.00002, "MP Regen Min": 0.0002, "MP Regen Max": 0.0002,
	"Mana Cost": -0.001, "Stackable Mana Cost": -0.001, "Combat Mana Cost": -0.0005,
	// combat
	"Initiative": 0.00005, "Initiative Penalty": 0.00005,
	"Damage Absorption": 0.00001, "Damage Reduction": 0.0001,
	"Cold Resistance": 0.0002, "Hot Resistance": 0.0002, "Sleaze Resistance": 0.0002,
	"Spooky Resistance": 0.0002, "Stench Resistance": 0.0002,
	"Weapon Damage": 0.00002, "Weapon Damage Percent": 0.00002, "Ranged Damage": 0.00002,
	"Ranged Damage Percent": 0.00002, "Spell Damage": 0.00002, "Spell Damage Percent": 0.00002,
	"Cold Damage": 0.00002, "Hot Damage": 0.00002, "Sleaze Damage": 0.00002,
	"Spooky Damage": 0.00002, "Stench Damage": 0.00002,
	"Cold Spell Damage": 0.00002, "Hot Spell Damage": 0.00002, "Sleaze Spell Damage": 0.00002,
	"Spooky Spell Damage": 0.00002, "Stench Spell Damage": 0.00002,
	"Critical Hit Percent": 0.00005, "Spell Critical Percent": 0.00005,
	"Damage Aura": 0.00002, "Thorns": 0.00002,
};

// Meat per adventure per point of each valued modifier. "Item Drop" is set by
// option itemdrop=N, else preference smm.ItemDropValue, else its fraction
// above; the others likewise. Optional effectvalue=N anchors default fractions
// independently from advValue (Workstream D.1).
float [string] smmDietEffectRates(string [string] opts, float advValue) {
	float rateAnchor = smmDietIsNumber(opts["effectvalue"]) ? smmDietNumber(opts["effectvalue"]) : advValue;
	float [string] rates;
	foreach name, fraction in smmDietEffectModifiers {
		string key = replace_all(create_matcher("[^A-Za-z]", name), "");
		string o = opts[to_lower_case(key)];
		float v;
		if (smmDietIsNumber(o)) v = smmDietNumber(o);
		else if (smmDietIsNumber(smmDietPref("smm." + key + "Value"))) v = smmDietNumber(smmDietPref("smm." + key + "Value"));
		else v = fraction * rateAnchor;
		if (v != 0) rates[name] = v;
	}
	return rates;
}

int smmDietMaxEffectTurns(string [string] opts) {
	if (smmDietIsNumber(opts["effectturns"])) return max(0, smmDietInt(opts["effectturns"]));
	string pref = smmDietPref("smm.diet.maxEffectTurns");
	if (smmDietIsNumber(pref)) return max(0, smmDietInt(pref));
	return kSmmDietMaxEffectTurns;
}

// Credited turns for one copy of an item's positive effect within maxTurns
// (0 disables capping).
int smmDietCappedEffectTurns(int itemTurns, int existingTurns, int maxTurns) {
	if (itemTurns <= 0) return 0;
	if (maxTurns <= 0) return itemTurns;
	int rem = max(0, maxTurns - max(0, existingTurns));
	return min(itemTurns, rem);
}

// Max copies of a pure-effect consumable that can add useful turns before
// hitting maxTurns (-1 when uncapped).
int smmDietPureEffectCopyCap(int itemTurns, int existingTurns, int maxTurns) {
	if (maxTurns <= 0 || itemTurns <= 0) return -1;
	int rem = max(0, maxTurns - max(0, existingTurns));
	if (rem <= 0) return 0;
	return ceil(to_float(rem) / to_float(itemTurns));
}

// Amortized effect turns per copy when an unlimited adventure+effect item
// could stack up to maxCopies copies past maxTurns (#796).
float smmDietAmortizedEffectTurns(int itemTurns, int existingTurns, int maxTurns, int maxCopies) {
	int single = smmDietCappedEffectTurns(itemTurns, existingTurns, maxTurns);
	if (single <= 0 || maxTurns <= 0 || maxCopies <= 1) return to_float(single);
	int rem = max(0, maxTurns - max(0, existingTurns));
	if (maxCopies * itemTurns <= rem) return to_float(itemTurns);
	return to_float(rem) / to_float(maxCopies);
}

boolean smmDietIsMeatModifier(string modName) {
	return modName == "Meat Drop" || modName == "Meat Drop Penalty" || modName == "Sporadic Meat Drop";
}

int smmDietEffectiveHorizon(int baseTurns, int specificTurns) {
	if (specificTurns <= 0) return baseTurns;
	return baseTurns > 0 ? min(baseTurns, specificTurns) : specificTurns;
}

// The effect one of an item gives and what it is worth; false when it gives
// none or none of its modifiers is valued. Positive effects are bounded to
// maxEffectTurns (and meatEffectTurns past meatOffset for Meat Drop modifiers
// on split days) across maxCopies copies so unlimited items cannot claim
// phantom turns or turns that expire before Barf starts (#796).
// Raw per-copy duration is stored in e.effectRawTurns for post-plan scoring.
boolean smmDietEffectOf(item it, float [string] rates, DietItem e, int maxEffectTurns, int maxCopies, int meatEffectTurns, int meatOffset) {
	effect eff = effect_modifier(it, "Effect");
	if (eff == $effect[none]) return false;
	float turns = numeric_modifier(it, "Effect Duration");
	if (!(turns > 0)) return false;
	float meatPerTurn = 0.0;
	float otherPerTurn = 0.0;
	foreach name, rate in rates {
		float delta = numeric_modifier(eff, name) * rate;
		if (smmDietIsMeatModifier(name)) meatPerTurn += delta;
		else otherPerTurn += delta;
	}
	if (meatPerTurn == 0.0 && otherPerTurn == 0.0) return false;
	int rawTurns = round(turns);
	int existing = have_effect(eff);
	int meatHorizon = smmDietEffectiveHorizon(maxEffectTurns, meatEffectTurns);
	float otherCredited = turns;
	if (maxEffectTurns > 0) {
		if (otherPerTurn > 0.0) otherCredited = smmDietAmortizedEffectTurns(rawTurns, existing, maxEffectTurns, maxCopies);
		else if (otherPerTurn < 0.0) otherCredited = to_float(min(rawTurns, maxEffectTurns));
		else otherCredited = 0.0;
	}
	float meatCredited = turns;
	if (meatOffset > 0) {
		if (meatPerTurn > 0.0) {
			int copies = max(1, maxCopies);
			int totalMeatTurns = smmDietOffsetWindowTurns(rawTurns * copies, existing, meatOffset, meatHorizon);
			meatCredited = copies == 1 ? to_float(totalMeatTurns) : (to_float(totalMeatTurns) / to_float(copies));
		} else if (meatPerTurn < 0.0) {
			meatCredited = to_float(smmDietOffsetWindowTurns(rawTurns, existing, meatOffset, meatHorizon));
		} else {
			meatCredited = 0.0;
		}
	} else if (meatHorizon > 0) {
		if (meatPerTurn > 0.0) meatCredited = smmDietAmortizedEffectTurns(rawTurns, existing, meatHorizon, maxCopies);
		else if (meatPerTurn < 0.0) meatCredited = to_float(min(rawTurns, meatHorizon));
		else meatCredited = 0.0;
	}
	float totalVal = otherCredited * otherPerTurn + meatCredited * meatPerTurn;
	if (totalVal == 0.0) return false;
	float displayCredited = otherPerTurn != 0.0 ? otherCredited : meatCredited;
	e.effectName = eff.to_string();
	e.effectRawTurns = rawTurns;
	e.effectTurns = max(1, round(displayCredited));
	e.effectValue = round(totalVal);
	e.effectvalue = e.effectValue;
	return true;
}

boolean smmDietEffectOf(item it, float [string] rates, DietItem e, int maxEffectTurns, int maxCopies, int meatEffectTurns) {
	return smmDietEffectOf(it, rates, e, maxEffectTurns, maxCopies, meatEffectTurns, 0);
}

boolean smmDietEffectOf(item it, float [string] rates, DietItem e, int maxEffectTurns, int maxCopies) {
	return smmDietEffectOf(it, rates, e, maxEffectTurns, maxCopies, 0, 0);
}

boolean smmDietEffectOf(item it, float [string] rates, DietItem e) {
	return smmDietEffectOf(it, rates, e, 0, 1, 0, 0);
}

// Text-mangling effects (Alters Page Text, e.g. Just the Best Anapests from
// groose grease / green eggnog / green hamhock, or Yes, Can Haz from
// cheezburger) break KoLmafia's combat regex parsing until removed (#817).
// Shruggable effects (Just the Best Anapests) come off for free via charsheet;
// non-shruggable removable ones require a soft green echo eyedrop antidote.
int kSmmDietAnapestsFallbackCost = 1500;

boolean smmDietAltersPageText(effect eff) {
	return eff != $effect[none] && boolean_modifier(eff, "Alters Page Text");
}

boolean smmDietGrantsAnapests(item it) {
	return it != $item[none] && effect_modifier(it, "Effect") == $effect[Just the Best Anapests];
}

boolean smmDietGrantsTextMangling(item it) {
	if (it == $item[none]) return false;
	return smmDietAltersPageText(effect_modifier(it, "Effect"));
}

int smmDietTextManglingRemovalCostFrom(boolean altersText, boolean shruggable, boolean removable, int sgeeaPrice) {
	if (!altersText || shruggable || !removable) return 0;
	return sgeeaPrice > 0 ? sgeeaPrice : kSmmDietAnapestsFallbackCost;
}

int smmDietTextManglingRemovalCost(item it, int sgeeaPrice) {
	if (it == $item[none]) return 0;
	effect eff = effect_modifier(it, "Effect");
	return smmDietTextManglingRemovalCostFrom(smmDietAltersPageText(eff), is_shruggable(eff), is_removable(eff), sgeeaPrice);
}

int smmDietAnapestsRemovalCost(item it, int sgeeaPrice) {
	return smmDietTextManglingRemovalCost(it, sgeeaPrice);
}

int smmDietAnapestsSgeeaPrice() {
	SmmDietPrice pr = smmDietPriceOf($item[soft green echo eyedrop antidote]);
	return (pr.ok && pr.price > 0.0) ? ceil(pr.price) : 0;
}

void smmDietParseAdventures(string s, DietItem e) {
	matcher m = create_matcher("^\\s*(-?\\d+(?:\\.\\d+)?)(?:\\s*-\\s*(-?\\d+(?:\\.\\d+)?))?\\s*$", s);
	if (!m.find()) return;
	e.advmin = m.group(1).to_float();
	e.advmax = m.group(2) != "" ? m.group(2).to_float() : e.advmin;
}

// Everything buildConsumables might price: organ items plus helpers, extenders, simple items, and complex candies.
boolean [item] smmDietCandidates() {
	boolean [item] list;
	foreach it in $items[] if (it.fullness > 0 || it.inebriety > 0 || it.spleen > 0 || it.candy_type == "complex") list[it] = true;
	foreach i, name in smmDietHelpers list[to_item(name)] = true;
	foreach i, x in smmDietExtenders() list[to_item(x.name)] = true;
	foreach i, x in smmDietSimple() list[to_item(x.name)] = true;
	list[$item[magical sausage]] = true;
	list[$item[magical sausage casing]] = true;  // ground into sausages: only spare ones (#437)
	list[$item[soft green echo eyedrop antidote]] = true;  // non-shruggable text-mangling removal (#817)
	remove list[$item[none]];
	return list;
}

void smmDietAdd(DietItem e) { dietConsumables[count(dietConsumables)] = e; }

// Whether a 1-turn rollover-adventure effect (Three Sheets to the Wind's
// Wetted Whistle, +10 at rollover) survives to rollover and fits under the
// rollover cap. Any planned overdrunk turns or excess sink spend turns after
// finish and remove the 1-turn effect before rollover.
boolean smmDietRolloverEffectSurvives(DietSettings settings) {
	return settings.overdrunkTurns == 0 && !settings.hasSink;
}

boolean smmDietAllowRolloverEffectBonus(DietSettings settings) {
	return smmDietRolloverEffectSurvives(settings) && settings.rolloverGain + kSmmDietThreeSheetsBonus <= kSmmDietCap;
}

// The effect survives but its +10 cannot fit under the cap: drinking it would
// still add the 10 at rollover and lose adventures, so it is not planned at all.
boolean smmDietExcludeRolloverEffectItem(DietSettings settings) {
	return smmDietRolloverEffectSurvives(settings) && !smmDietAllowRolloverEffectBonus(settings);
}

// Untradeable chocolates (e.g. LOV Extraterrestrial Chocolate) have no mall
// price and enter the diet as owned-only; tradeable helpers/chocolates/turngen
// require a verified market price (never an autosell fallback).
boolean smmDietAllowOwnedHelper(item hi, boolean isOwned) {
	return !isOwned || (smmDietIsChocolate(hi.name) && !is_tradeable(hi));
}

// lucky: Lucky! effects wanted; rates: smmDietEffectRates;
// allowRolloverEffectBonus: credit 1-turn rollover effects (Three Sheets);
// spleenRoom: remaining spleen capacity for bounding Synthesis: Greed scoring (-1 = unbounded)
void smmDietBuildConsumables(boolean [string] excluded, int lucky, float [string] rates, boolean allowRolloverEffectBonus, int spleenRoom, int fullRoom, int drunkRoom) {
	clear(dietConsumables);
	clear(smmDietSynthExcluded);
	foreach name in excluded smmDietSynthExcluded[name] = true;
	smmDietSynthRepicks = 0;
	smmDietSynthBaseCasts = 0;
	smmDietSynthFullRoom = fullRoom;
	smmDietSynthDrunkRoom = drunkRoom;
	smmDietSynthSpleenRoom = spleenRoom;
	smmDietSynthVerifiedPair = "";
	int textMangleSgeeaPrice = smmDietAnapestsSgeeaPrice();
	int myLevel = my_level();
	foreach it in $items[] {
		int f = it.fullness;
		int d = it.inebriety;
		int s = it.spleen;
		if (f <= 0 && d <= 0 && s <= 0) continue;
		if (excluded[it.name]) continue;
		if (it.levelreq > myLevel) continue;
		if (it.quality == "pseudoitem") continue;
		string [int] tags = split_string(it.notes, "\\s*,\\s*");
		boolean skip = false;
		foreach i, t in tags if (t == "Vampyre" || t == "KOLHS") skip = true;
		if (skip) continue;

		DietItem e = smmDietNewItem(it.name);
		smmDietParseAdventures(it.adventures, e);
		e.type = f > 0 ? "food" : (d > 0 ? "booze" : "spleen");
		e.hasSize = true;
		e.size = dtoSize(f, d, s);
		foreach i, raw in tags {
			string tag = smmDietTrim(raw);
			matcher clean = create_matcher("(?i)^-(\\d+) (fullness|drunkenness|spleen)$", tag);
			if (clean.find()) e.size[smmDietOrganIndex(clean.group(2))] -= clean.group(1).to_int();
			if (smmDietClassTags contains tag) e.itemClass = smmDietClassTags[tag];
			if (tag == "MARTINI") e.tuxedo = true;
		}
		if (smmDietOrganLimits contains it.name) {
			e.limit = smmDietLimitLeft(smmDietOrganLimits[it.name]);
			if (e.limit <= 0) continue;
		}
		if (smmDietSpleenPvp contains it.name) e.pvpfights = smmDietSpleenPvp[it.name];
		if (it == $item[clovermint]) {
			// Lucky! doesn't stack, so one is worth a clover; skip it if no Lucky! is wanted
			if (lucky <= 0 || have_effect($effect[Lucky!]) > 0) continue;
			e.bonusvalue = dietSemirareValue;
			e.limit = 1;
		}
		if (it == $item[Three Sheets to the Wind]) {
			// Wetted Whistle: +10 adventures at rollover (1-turn effect), only
			// if nothing is adventured after finish and rollover has room under
			// the cap -- when credited, it is drunk in phase 3 (smmDietSplitPhases)
			if (allowRolloverEffectBonus) {
				e.bonusadv = kSmmDietThreeSheetsBonus;
				e.limit = 1;
			} else {
				e.bonusadv = 0;
			}
		}
		if (smmDietSpeakeasy contains to_int(it)) {
			e.speakeasy = smmDietSpeakeasy[to_int(it)];
		} else if (it == $item[Cold One] || it == $item[spaghetti breakfast]) {
			// priced by the optimizer (5 meat) when the skill is available;
			// otherwise only if you already have some
			SmmDietPrice cp = smmDietPriceOf(it);
			if (cp.ok) {
				e.price = cp.price;
				e.owned = true;
			}
		} else {
			SmmDietPrice pr = smmDietPriceOf(it);
			if (!pr.ok) continue;
			e.price = pr.price;
			if (pr.limit > 0) {
				e.limit = e.limit != 0 ? min(e.limit, pr.limit) : pr.limit;
				e.owned = true;
			}
			if (smmDietStorePrice contains it) { // spare copies plus what the spare gems make
				int storeCap = smmDietStoreMax[it] + max(0, smmDietSpareCopies(it));
				e.limit = e.limit != 0 ? min(e.limit, storeCap) : storeCap;
			}
		}
		if (count(rates) > 0) {
			boolean pureEffect = e.advmax <= 0 && e.pvpfights == 0 && e.bonusadv == 0 && e.bonusvalue == 0 && e.size[0] >= 0 && e.size[1] >= 0 && e.size[2] >= 0;
			if (pureEffect) {
				smmDietEffectOf(it, rates, e, smmDietMaxEffectTurnsNow, 1, smmDietMeatEffectTurnsNow, smmDietMeatOffsetNow);
				if (e.effectvalue > 0 && smmDietMaxEffectTurnsNow > 0) {
					effect effPure = effect_modifier(it, "Effect");
					boolean meatOnly = true;
					foreach mName, mRate in rates if (!smmDietIsMeatModifier(mName) && numeric_modifier(effPure, mName) * mRate > 0.0) meatOnly = false;
					int pureHorizon = meatOnly ? smmDietEffectiveHorizon(smmDietMaxEffectTurnsNow, smmDietMeatEffectTurnsNow) : smmDietMaxEffectTurnsNow;
					int copyCap = smmDietPureEffectCopyCap(round(numeric_modifier(it, "Effect Duration")), have_effect(effPure), pureHorizon);
					if (copyCap == 0) continue;
					if (copyCap > 0) e.limit = e.limit != 0 ? min(e.limit, copyCap) : copyCap;
				}
			} else {
				int organRoom = e.size[0] > 0 ? fullRoom : (e.size[1] > 0 ? drunkRoom : spleenRoom);
				int unitSz = e.size[0] > 0 ? e.size[0] : (e.size[1] > 0 ? e.size[1] : e.size[2]);
				int maxCopies = (organRoom > 0 && unitSz > 0) ? max(1, organRoom / unitSz) : 1;
				if (e.limit > 0) maxCopies = min(maxCopies, e.limit);
				smmDietEffectOf(it, rates, e, smmDietMaxEffectTurnsNow, maxCopies, smmDietMeatEffectTurnsNow, smmDietMeatOffsetNow);
			}
		}
		int textMangleCost = smmDietTextManglingRemovalCost(it, textMangleSgeeaPrice);
		if (textMangleCost > 0) e.bonusvalue -= to_float(textMangleCost);
		smmDietAdd(e);
	}

	foreach i, name in smmDietHelpers {
		item hi = to_item(name);
		if (excluded[hi.name]) continue;
		if (hi.name == "temporary X tattoos" && !smmDietXTattooEligible(my_inebriety(), have_effect($effect[Straight-Edgy]), can_drink(), inebriety_limit())) continue;
		SmmDietPrice hp = smmDietPriceOf(hi);
		if (hp.ok && smmDietAllowOwnedHelper(hi, hp.owned)) {
			if (hp.owned && hp.limit <= 0) continue;
			DietItem e = smmDietNewItem(hi.name);
			e.price = hp.price;
			if (hp.owned) {
				e.limit = hp.limit;
				e.owned = true;
			}
			smmDietAdd(e);
		}
	}
	if (!excluded[kSmmDietAug16Name] && smmDietAug16Available(
		have_skill($skill[Aug. 16th: Roller Coaster Day!]),
		smmDietPrefBool("_aug16Cast"),
		smmDietPrefInt("_augSkillsCast"),
		smmGameDate().ends_with("-08-16"),
		smmRPAllowedSkillUses($skill[Aug. 16th: Roller Coaster Day!], 1)
	)) {
		DietItem aug16 = smmDietNewItem(kSmmDietAug16Name);
		aug16.type = "extender";
		aug16.hasSize = true;
		aug16.size = dtoSize(-1, 0, 0);
		aug16.limit = 1;
		aug16.price = 1;
		aug16.owned = true;
		aug16.specialprice = "August Scepter skill";
		smmDietAdd(aug16);
	}
	DietItem sausage = smmDietNewItem("magical sausage");
	if (smmDietSausageEntry(sausage) && !excluded[sausage.name]) smmDietAdd(sausage);
	DietItem stillsuit = smmDietNewItem(kSmmDietStillsuitName);
	if (!excluded[kSmmDietStillsuitName] && smmDietStillsuitEntry(stillsuit, smmDietHaveStillsuit(), smmDietPrefInt("familiarSweat"), smmDietStillsuitMinSweat(), can_drink()))
		smmDietAdd(stillsuit);
	if (get_workshed() == $item[portable Mayo Clinic]) {
		DietItem flex = smmDietNewItem("Mayoflex");
		flex.price = 1000;
		smmDietAdd(flex);
		DietItem diol = smmDietNewItem("Mayodiol");
		diol.price = 1000;
		smmDietAdd(diol);
	}

	foreach i, x in smmDietExtenders() {
		if (x.left <= 0 || excluded[x.name]) continue;
		SmmDietPrice ep = smmDietPriceOf(to_item(x.name));
		if (!ep.ok) continue;
		DietItem e = smmDietNewItem(x.name);
		e.price = ep.price;
		e.type = "extender";
		e.hasSize = true;
		e.size = dtoCopySize(x.size);
		e.limit = min(x.left, ep.limit > 0 ? ep.limit : 99);
		smmDietAdd(e);
	}
	// Add Synthesis: Greed after organ items and extenders so spleen-cleaning capacity
	// (mojo filters, extra-greasy slider, jar of fermented pickle juice, etc.) is known.
	DietItem synthGreed = smmDietNewItem(kSmmDietSynthGreedName);
	if (smmDietSynthesisGreedEntry(synthGreed, excluded, rates, spleenRoom)) smmDietAdd(synthGreed);
	foreach i, x in smmDietSimple() {
		if (x.left <= 0 || excluded[x.name]) continue;
		item si = to_item(x.name);
		SmmDietPrice sp = smmDietPriceOf(si);
		if (!sp.ok) continue;
		DietItem e = smmDietNewItem(si.name);
		e.advmin = x.adv;
		e.advmax = x.adv;
		e.pvpfights = x.pvp;
		e.price = sp.price;
		e.type = "simple";
		e.hasSize = true;
		e.size = dtoSize(0, 0, 0);
		e.limit = min(x.left, sp.limit > 0 ? sp.limit : 99);
		smmDietAdd(e);
	}
}

void smmDietBuildConsumables(boolean [string] excluded, int lucky, float [string] rates, boolean allowRolloverEffectBonus, int spleenRoom) {
	smmDietBuildConsumables(excluded, lucky, rates, allowRolloverEffectBonus, spleenRoom, -1, -1);
}

void smmDietBuildConsumables(boolean [string] excluded, int lucky, float [string] rates, boolean allowRolloverEffectBonus) {
	smmDietBuildConsumables(excluded, lucky, rates, allowRolloverEffectBonus, -1, -1, -1);
}

void smmDietBuildConsumables(boolean [string] excluded, int lucky, float [string] rates) {
	smmDietBuildConsumables(excluded, lucky, rates, true, -1, -1, -1);
}

// ---------------------------------------------------------------------------
// Settings

int smmDietClassId() {
	switch (my_class()) {
	case $class[Seal Clubber]: return 1;
	case $class[Turtle Tamer]: return 2;
	case $class[Pastamancer]: return 3;
	case $class[Sauceror]: return 4;
	case $class[Disco Bandit]: return 5;
	case $class[Accordion Thief]: return 6;
	}
	return 0;
}

// Gar-ish does nothing on Mondays (KoL server time, Arizona = UTC-7).
boolean smmDietIsGarishDay() {
	int days = (now_to_int() - 7 * 3600 * 1000) / (86400 * 1000);
	return (days + 3) % 7 != 0;  // 1970-01-01 was a Thursday
}

string [int] smmDietGearSlots = {"acc1", "acc2", "acc3", "shirt", "weapon", "pants"};
string [int] smmDietAccSlots = {"acc1", "acc2", "acc3"};

boolean smmDietIsCapacityGearIn(string slotName) {
	return smmDietCapacityGear contains equipped_item(to_slot(slotName)).name;
}

DietGear smmDietGear(string name, string slotName, SmmDietCapacity g, boolean worn) {
	DietGear x = new DietGear();
	x.name = name;
	x.slot = slotName;
	x.size = dtoSize(g.f, g.d, g.s);
	x.worn = worn;
	return x;
}

// Organ-capacity gear for phase 3. Gear you are wearing now counts too, but
// not toward phase 1, since you'd take it off to adventure. The corset is
// skipped when a tuxedo shirt can boost martinis, and one accessory slot is
// left for the pinky ring.
DietGear [int] smmDietCapacityGearList(boolean tuxedo, boolean ring) {
	DietGear [int] gear;
	boolean [string] taken;
	foreach i, slotName in smmDietGearSlots {
		string worn = equipped_item(to_slot(slotName)).name;
		if ((smmDietCapacityGear contains worn) && !(taken contains worn)) {
			gear[count(gear)] = smmDietGear(worn, slotName, smmDietCapacityGear[worn], true);
			taken[worn] = true;
		}
	}
	string [int] accSlots;
	foreach i, slotName in smmDietAccSlots if (!smmDietIsCapacityGearIn(slotName)) accSlots[count(accSlots)] = slotName;
	if (ring && count(accSlots) > 0) remove accSlots[count(accSlots) - 1];
	int nextAcc = 0;
	foreach i, name in smmDietCapacityOrder {
		if (taken contains name) continue;
		SmmDietCapacity g = smmDietCapacityGear[name];
		item it = to_item(name);
		if (available_amount(it) <= 0 || !can_equip(it)) continue;
		if (g.slot == "shirt" && (tuxedo || !(have_skill($skill[Torso Awareness]) || have_skill($skill[Best Dressed])))) continue;
		string slotName = g.slot;
		if (slotName == "acc") {
			if (nextAcc >= count(accSlots)) continue;
			slotName = accSlots[nextAcc];
			nextAcc += 1;
		}
		gear[count(gear)] = smmDietGear(name, slotName, g, false);
	}
	return gear;
}

// Accessory slot for the pinky ring: one not holding capacity gear.
slot smmDietRingSlot() {
	for (int i = 2; i >= 0; i--) {
		if (!smmDietIsCapacityGearIn(smmDietAccSlots[i])) return to_slot(smmDietAccSlots[i]);
	}
	return $slot[acc3];
}

boolean smmDietHaveUsable(item it) { return available_amount(it) > 0 && can_equip(it); }

// Sweat Out Some Booze (designer sweatpants, held or worn): 25 sweat for -1
// drunkenness, 3 casts a day. Sweat builds while you adventure in the pants.
void smmDietSweat(DietSettings s) {
	s.sweatHave = available_amount($item[designer sweatpants]) > 0;
	s.sweatAmount = smmDietPrefInt("sweat");
	s.sweatLeft = s.sweatHave ? max(0, kSmmDietSweatCastsPerDay - smmDietPrefInt("_sweatOutSomeBoozeUsed")) : 0;
	s.sweatReady = min(s.sweatLeft, s.sweatAmount / kSmmDietSweatPerCast);
	s.sweatReady = smmRPAllowedSkillUses($skill[Sweat Out Some Booze],s.sweatReady);
}

// Casts worth making now: each needs drunkenness to remove, and casting is
// pointless if you'd still be over your liver limit afterwards.
int smmDietSweatCastsNow(DietSettings s) {
	int n = min(s.sweatReady, my_inebriety());
	if (my_inebriety() - n > inebriety_limit()) return 0;
	return max(0, n);
}

// One cast at a time (multicasting it has been unreliable).
int smmDietCastSweatOutBooze(int n, string [int] log) {
	int done = 0;
	for (int i = 0; i < n; i++) {
		int used = smmDietPrefInt("_sweatOutSomeBoozeUsed");
		int drunk = my_inebriety();
		boolean ok = smmRPUseSkill(1, $skill[Sweat Out Some Booze]);
		if (!ok || (smmDietPrefInt("_sweatOutSomeBoozeUsed") == used && my_inebriety() == drunk)) break;
		done += 1;
	}
	if (done < n) log[count(log)] = "warning: cast Sweat Out Some Booze " + done + " of " + n + " times; plan may not fit";
	return done;
}

// Organ space another owner has reserved in the shared resource planner
// (resources reserve organ.liver quest 2) is not the diet's to fill.
// Indexes 0, 1, 2: stomach, liver, spleen, as dtoSize.
string [int] kSmmDietOrganPools = {0: "organ.stomach", 1: "organ.liver", 2: "organ.spleen"};

int [int] smmDietReservedOrgans(SmmRPReservation [int] entries) {
	int [int] reserved = dtoSize(0, 0, 0);
	foreach o, pool in kSmmDietOrganPools reserved[o] = smmRPReservedForOthers(pool, "diet", entries);
	return reserved;
}

int [int] smmDietLessReserved(int [int] organs, int [int] reserved) {
	int [int] left = dtoCopySize(organs);
	for (int o = 0; o < 3; o++) left[o] = max(0, organs[o] - reserved[o]);
	return left;
}

// Whether this run may cast Sweat Out Some Booze and plan the freed liver.
boolean smmDietShouldCastSweat(string [string] opts) {
	return (smmDietOpt(opts, "finish") || smmDietOpt(opts, "sweat")) && !smmDietOpt(opts, "organs");
}

// Fill base organs only (for pre-garbo runs): drop organ-capacity gear,
// Stooper, overdrink candidates and rollover-only drinks (Three Sheets to the
// Wind) so phase 1 fills every base organ slot instead of leaving gaps for
// phase 3 that garbo would consume.
void smmDietApplyFillBase(DietSettings s) {
	s.fillBase = true;
	s.organs = dtoCopySize(s.base);
	clear(s.gear);
	s.stooper = false;
	s.overdrinkCandidates = false;
	s.excluded["Three Sheets to the Wind"] = true;
}

// Lucky! effects the plan may count on (#438). Lucky! does not stack, and the
// diet drinks its Lucky Lindys one after another with no adventure between, so
// only the first is worth a clover: 1 unless lucky=N says otherwise, and none
// while Lucky! is already active (as for the clovermint).
int smmDietLuckyWanted(boolean hasOption, int option, boolean luckyActive) {
	if (luckyActive) return 0;
	return hasOption ? max(0, option) : 1;
}

DietSettings smmDietBuildSettings(string [string] opts) {
	DietSettings s = new DietSettings();
	float advValue = smmDietNumber(opts["value"]);
	if (advValue == 0) advValue = smmDietNumber(smmDietPref("smm.TurnValue"));
	if (advValue == 0) advValue = 5000;
	s.advValue = advValue;
	// Sweat Out Some Booze is cast by finish, or earlier when the sweat option
	// is passed (e.g. before garbo so garbo cannot spend ready sweat itself).
	smmDietSweat(s);
	s.sweatAllow = smmDietShouldCastSweat(opts);
	s.sweatCasts = s.sweatAllow ? smmDietSweatCastsNow(s) : 0;
	int inebriety = my_inebriety() - s.sweatCasts;
	boolean overdrunk = inebriety > inebriety_limit();
	int [int] organs = dtoSize(fullness_limit() - my_fullness(), max(0, inebriety_limit() - inebriety), spleen_limit() - my_spleen_use());
	// The optimizer plans no nightcap: phase 4 is one overdrink, picked by
	// smmDietPlanDay from the optimizer's single-drink candidates.

	// organs: space for the whole day. base: what phase 1 may use -- without
	// organ gear or the Stooper, even if they're on now.
	DietGear [int] gear;
	boolean stooper = false;
	if (smmDietOpt(opts, "organs")) {
		string [int] o = split_string(opts["organs"], ",");
		organs = dtoSize(smmDietInt(o[0]), count(o) > 1 ? smmDietInt(o[1]) : 0, count(o) > 2 ? smmDietInt(o[2]) : 0);
	} else {
		gear = smmDietCapacityGearList(smmDietHaveUsable($item[tuxedo shirt]), smmDietHaveUsable($item[mafia pinky ring]));
		if (overdrunk) {
			DietGear [int] kept;
			foreach i, g in gear if (g.size[1] == 0) kept[count(kept)] = g;
			gear = kept;
		}
		boolean stooperOut = my_familiar() == $familiar[Stooper];
		stooper = !overdrunk && have_familiar($familiar[Stooper]);
		if (stooper && !stooperOut) organs[1] += 1;
		foreach i, g in gear {
			if (g.worn) continue;
			for (int o = 0; o < 3; o++) organs[o] += g.size[o];
		}
	}
	// Future capacity from gear/cleaners can be planned, but another owner's
	// held space must still be available after those changes.
	SmmRPReservation [int] holds=smmRPReservations();
	string [int] organPools={"organ.stomach","organ.liver","organ.spleen"};
	for o from 0 to 2 organs[o]=max(0,organs[o]-smmRPReservedForOthers(organPools[o],smmRPOwner(),holds));
	int [int] base = dtoCopySize(organs);
	foreach i, g in gear for (int o = 0; o < 3; o++) base[o] -= g.size[o];
	if (stooper) base[1] -= 1;
	for o from 0 to 2 base[o]=max(0,base[o]);

	int speakeasyLeft = max(0, 3 - smmDietPrefInt("_speakeasyDrinksDrunk"));
	boolean hasSpeakeasy = (get_clan_lounge() contains $item[Clan speakeasy]) && speakeasyLeft > 0;

	boolean [string] excluded;
	if (opts contains "exclude") foreach i, name in split_string(opts["exclude"], "\\|") excluded[smmDietTrim(name)] = true;
	if (smmDietPrefBool("_fudgeSporkUsed")) excluded["fudge spork"] = true;
	if (smmDietPrefBool("_affirmationCookieEaten")) excluded["Affirmation Cookie"] = true;
	if (smmDietPrefBool("_spaghettiBreakfastEaten") || my_fullness() > 0) excluded["spaghetti breakfast"] = true;
	if (smmDietPrefBool("_coldOne") && available_amount($item[Cold One]) == 0) excluded["Cold One"] = true;

	int lucky = smmDietLuckyWanted(opts contains "lucky", opts contains "lucky" ? smmDietInt(opts["lucky"]) : 0, have_effect($effect[Lucky!]) > 0);

	s.pvpValue = smmDietNumber(opts["pvp"]);
	s.classid = smmDietClassId();
	s.overdrinkCandidates = !overdrunk && smmRPReservedForOthers("organ.liver",smmRPOwner(),holds)==0;
	s.saucemaven = have_skill($skill[Saucemaven]);
	s.pizzaLover = have_skill($skill[Pizza Lover]);
	s.recall = have_skill($skill[Ancestral Recall]);
	s.breakfast = have_skill($skill[Spaghetti Breakfast]) && !excluded["spaghetti breakfast"];
	s.coldOne = have_skill($skill[Grab a Cold One]) && !smmDietPrefBool("_coldOne");
	s.fieldGar = smmDietIsGarishDay();
	s.tuxedo = smmDietHaveUsable($item[tuxedo shirt]);
	s.ring = smmDietHaveUsable($item[mafia pinky ring]);
	s.mime = available_amount($item[mime army shotglass]) > 0 && !smmDietPrefBool("_mimeArmyShotglassUsed");
	s.speakeasy = hasSpeakeasy;
	s.ode = have_skill($skill[The Ode to Booze]);
	s.gluttonyMinSize = smmDietGluttonyAvailableNow() ? smmDietGluttonyMinSize() : 0;
	s.semirares = hasSpeakeasy ? min(lucky, speakeasyLeft) : 0;
	s.luckyWanted = lucky;
	s.effectRates = smmDietEffectRates(opts, advValue);
	s.workshed = get_workshed() == $item[portable Mayo Clinic] ? "mayo" : "none";
	s.excluded = excluded;
	s.organs = organs;
	s.base = base;
	s.gear = gear;
	s.stooper = stooper;
	// KoLmafia already rewrites the cookie's adventures from affirmationCookiesEaten
	// (3, 5, 7, then 9), so no bonus is added on top.
	s.affirmationBonus = 0;
	s.speakeasyLeft = speakeasyLeft;
	s.recallLeft = smmRPAllowedSkillUses($skill[Ancestral Recall],max(0, 10 - smmDietPrefInt("_ancestralRecallCasts")));
	s.chocFancy = smmDietPrefInt("_chocolatesUsed");
	s.chocVita = smmDietPrefInt("_vitachocCapsulesUsed");
	s.chocCigar = smmDietPrefInt("_chocolateCigarsUsed");
	s.chocSculpture = smmDietPrefInt("_chocolateSculpturesUsed");
	s.chocLove = smmDietPrefInt("_loveChocolatesUsed");
	s.extraTimeUsed = smmDietPrefInt("_extraTimeUsed");
	s.clocksUsed = smmDietPrefInt("_clocksUsed");
	if (smmDietOpt(opts, "fillBase") && !smmDietOpt(opts, "finish")) smmDietApplyFillBase(s);
	return s;
}

// ---------------------------------------------------------------------------
// Phases. The optimizer plans the whole day; smmDietSplitPhases decides which
// units are consumed in each phase:
//   1 now: food, booze and spleen that fit the organs' normal space, with all
//     cleaners
//   2 once phase 1's adventures are spent: other turn generation that uses no
//     organ (chocolates, simple items such as tofu, magical sausages,
//     Ancestral Recall) -- by then you have ground more sausages and built
//     more sweat
//   3 end of day, wearing organ gear / Stooper (and after Sweat Out Some
//     Booze): the units that need the extra space, plus Three Sheets to the
//     Wind (its rollover bonus is lost if you adventure after it)
//   4 overdrink: one drink, picked by smmDietChooseLate (the optimizer plans none)
// Phases 1-2 are adventured today; phases 3-4 roll over.

record DietPlan {
	DietRow [int] rows;
	DietRow [int] overdrinks;
	int [int, int] parts;    // parts[row, phase]: units of the row in each phase 1-4
	float [int] adv;         // adventures of each phase 1-4
	boolean roomUnlimited;
	float room;
	int roll;                // the first phase that rolls over (3, or 1 at finish)
	float value;
	int [string] dropped;
	boolean hasOverdrink;
	DietRow overdrink;
	int overflow;            // adventures past the room: spent overdrunk on the sink, or lapsing (lapse)
	int lapse;               // of those, adventures no sink takes: they pass the cap (#542)
	boolean sinkCapped;      // the sink can take at most sinkRoom of the overflow (#542)
	int sinkRoom;
	float late;
	float spread;
	int stopAt;
	boolean trimmed;
	float base;
	int held;
	int effectHeld;          // adventures a surviving rollover effect adds, held against the cap (#438)
};

DietSpec smmDietRowSpec(DietRow row) { return dtoSpecs[row.spec]; }

// Organ use of one unit of a plan row.
int [int] smmDietUnitSize(DietRow row) {
	DietSpec spec = smmDietRowSpec(row);
	if (!spec.hasSize) return dtoSize(0, 0, 0);
	int [int] s = dtoCopySize(spec.size);
	if (row.mime) s[1] = max(0, s[1] - 1);
	return s;
}

boolean smmDietAnyNegative(int [int] s) { return s[0] < 0 || s[1] < 0 || s[2] < 0; }
boolean smmDietAnyPositive(int [int] s) { return s[0] > 0 || s[1] > 0 || s[2] > 0; }

// Turn generation that uses no organ: phase 2. Milk of magnesium boosts the
// food eaten after it, so it stays with the food.
boolean smmDietIsTurngen(DietRow row) {
	int [int] s = smmDietUnitSize(row);
	DietItem it = smmDietRowSpec(row).item;
	if (s[0] != 0 || s[1] != 0 || s[2] != 0 || row.isNightcap || row.name == "milk of magnesium") return false;
	return it.type == "simple" || smmDietIsChocolate(row.name) || row.name == "Ancestral Recall";
}

record SmmDietUnit {
	int row;
	int [int] size;
};

// Smallest subset of units whose organ-o sizes add up to at least need
// (fewest units on a tie); all of them if no subset reaches it.
int [int] smmDietSmallestCover(SmmDietUnit [int] units, int o, int need) {
	int [int, int] best;        // sum -> unit numbers
	boolean [int] reached;
	int [int] sums;             // reached sums in the order first reached
	reached[0] = true;
	sums[0] = 0;
	foreach u, unit in units {
		int sz = unit.size[o];
		int [int] before;  // ascending, as the reached sums were listed
		foreach i, x in sums before[i] = x;
		sort before by value;
		foreach i, x in before {
			if (x >= need) continue;
			int t = x + sz;
			int pickLen = count(best[x]) + 1;
			if (!(reached contains t) || count(best[t]) > pickLen) {
				int [int] pick;
				foreach k, v in best[x] pick[k] = v;
				pick[count(pick)] = u;
				remove best[t];
				foreach k, v in pick best[t, k] = v;
				if (!(reached contains t)) sums[count(sums)] = t;
				reached[t] = true;
			}
		}
	}
	int found = -1;
	foreach i, x in sums if (x >= need && (found < 0 || x < found)) found = x;
	int [int] result;
	if (found < 0) {
		foreach u in units result[count(result)] = u;
		return result;
	}
	foreach k, v in best[found] result[count(result)] = v;
	return result;
}

// Units of each plan row per phase: parts[i, ph] for phases 1-4.
int [int, int] smmDietSplitPhases(DietRow [int] rows, DietSettings settings) {
	int [int] room = dtoCopySize(settings.base);
	int [int] used = dtoSize(0, 0, 0);
	SmmDietUnit [int] movable;
	SmmDietUnit [int] movableLate; // synthesis overflow: moved to phase 3 only if base spleen is still exceeded
	int [int, int] parts;
	boolean gluttonyRefunded = false;
	foreach i, r in rows {
		int [int] s = smmDietUnitSize(r);
		DietSpec spec = smmDietRowSpec(r);
		for (int ph = 1; ph <= kSmmDietLastPhase; ph++) parts[i, ph] = 0;
		if (r.isNightcap) { parts[i, 4] = r.amount; continue; }
		if (spec.item.bonusadv != 0 && smmDietAllowRolloverEffectBonus(settings)) { parts[i, 3] = r.amount; continue; }
		if (smmDietIsTurngen(r)) { parts[i, 2] = r.amount; continue; }
		parts[i, 1] = r.amount;
		for (int o = 0; o < 3; o++) {
			if (s[o] > 0) used[o] += s[o] * r.amount;
			else room[o] -= s[o] * r.amount;  // cleaning frees space for phase 1
		}
		boolean anchoredGluttony = false;
		if (settings.gluttonyMinSize > 0 && !gluttonyRefunded && spec.item.type == "food" && s[0] >= settings.gluttonyMinSize && r.amount > 0 && room[0] >= s[0]) {
			room[0] += 1;
			gluttonyRefunded = true;
			anchoredGluttony = true;
		}
		// Lucky! (fortune drinks, clovermint) is only worth something while
		// you can still adventure, cleaners belong to phase 1, and Synthesis:
		// Greed prefers phase 1 (only overflowing casts that require phase-3 gear move).
		boolean canMove = smmDietAnyPositive(s) && !smmDietAnyNegative(s) && !spec.opts["fortune"] && spec.item.bonusvalue <= 0;
		if (canMove) for (int k = 0; k < r.amount; k++) {
			// Keep one unit of the Gluttony large food anchored in phase 1 so its +1 refund always occurs in phase 1.
			if (anchoredGluttony && k == 0) continue;
			SmmDietUnit u = new SmmDietUnit();
			u.row = i;
			u.size = s;
			if (spec.item.synthA != "") movableLate[count(movableLate)] = u;
			else movable[count(movable)] = u;
		}
	}
	for (int org = 0; org < 3; org++) {
		int need = used[org] - room[org];
		if (need <= 0) continue;
		SmmDietUnit [int] candidates;
		int [int] candidateIndex;  // candidate -> movable key
		foreach m, u in movable if (u.size[org] > 0) {
			candidateIndex[count(candidates)] = m;
			candidates[count(candidates)] = u;
		}
		foreach p, c in smmDietSmallestCover(candidates, org, need) {
			SmmDietUnit u = candidates[c];
			parts[u.row, 1] -= 1;
			parts[u.row, 3] += 1;
			for (int q = 0; q < 3; q++) used[q] -= u.size[q];
			remove movable[candidateIndex[c]];
		}
		need = used[org] - room[org];
		if (need <= 0) continue;
		SmmDietUnit [int] lateCandidates;
		int [int] lateIndex;
		foreach m, u in movableLate if (u.size[org] > 0) {
			lateIndex[count(lateCandidates)] = m;
			lateCandidates[count(lateCandidates)] = u;
		}
		foreach p, c in smmDietSmallestCover(lateCandidates, org, need) {
			SmmDietUnit u = lateCandidates[c];
			parts[u.row, 1] -= 1;
			parts[u.row, 3] += 1;
			for (int q = 0; q < 3; q++) used[q] -= u.size[q];
			remove movableLate[lateIndex[c]];
		}
	}
	return parts;
}

// Adventures rollover will add, with the best adventure gear on (smmUtils).
int smmDietRolloverGain(string [string] opts) {
	if (opts contains "rollover") return smmDietInt(opts["rollover"]);
	return adventureGainAtRollover(true);
}

// Adventures good_night_adv will spend after the overdrink, while overdrunk (smmUtils).
int smmDietOverdrunkTurns(string [string] opts) {
	if (opts contains "overdrunk") return max(0, smmDietInt(opts["overdrunk"]));
	return max(0, goodNightAdvTurns(false));
}

// The best way to spend any number of adventures while overdrunk (smmUtils'
// overdrunkSinks: trick-or-treating on Hallowe'en, garbo with Drunkula's
// wineglass, the Beach Comb). With one, the nightcap is only trimmed where
// its adventures are worth less spent that way than the consumable costs.
// Option sinkvalue=N overrides the value (0: plan with no sink).
//
// #542: Drunkula's wineglass takes the off-hand, so a turn farmed with it is
// worth a normal farming turn less the best off-hand it displaces. smmUtils'
// overdrunkSinks values that sink at smm.WineglassTurnValue when set (your own
// figure for a wineglass turn, net of the off-hand, taken as it is), else at a
// farming turn net of its own estimate of the off-hand (KoLUtils#109; a whole
// farming turn before that). Without smm.WineglassTurnValue the diet does not
// use that figure: it values the sink afresh at valueOfAdventure (else
// smm.TurnValue) less the slot cost (smmDietWineglassSlotCost), which knows
// wineslot=N and every valued modifier, and picks the best sink again. So the
// off-hand is taken off once, whichever KoLUtils is installed (#569).
string kSmmDietWineSinkName = "Drunkula's wineglass (garbo)";

// What one turn with an off-hand item is worth: its valued modifiers
// (smmDietEffectModifiers, at those rates).
float smmDietOffhandTurnValue(item it, float [string] rates) {
	float v = 0;
	foreach name, rate in rates v += numeric_modifier(it, name) * rate;
	return v;
}

// Owned off-hand items for the slot cost: a test can stand in for the account.
boolean smmDietOffhandsTest = false;
boolean [item] smmDietTestOffhands;
boolean [item] smmDietOwnedOffhands() {
	boolean [item] owned;
	if (smmDietOffhandsTest) {
		foreach it in smmDietTestOffhands owned[it] = true;
		return owned;
	}
	foreach it in $items[] {
		if (to_slot(it) != $slot[off-hand] || it == $item[Drunkula's wineglass]) continue;
		if (available_amount(it) > 0 && can_equip(it)) owned[it] = true;
	}
	return owned;
}

// The slot cost from owned off-hands: the best one's turn value less the
// wineglass's own, never below 0.
int smmDietSlotCostFrom(boolean [item] offhands, float [string] rates) {
	float best = 0;
	foreach it in offhands best = max(best, smmDietOffhandTurnValue(it, rates));
	return max(0, round(best - smmDietOffhandTurnValue($item[Drunkula's wineglass], rates)));
}

// Option wineslot=N, else preference smm.WineglassSlotValue, else the best
// owned off-hand's valued modifiers at the rates a turn worth `gross` gives
// (an off-hand worth more than its modifiers, like the Kramco's goblins, needs
// the option or preference). Cached for the run: the Crimbo grid asks often.
int smmDietSlotCostCache = -1;
int smmDietWineglassSlotCost(string [string] opts, int gross) {
	if (smmDietIsNumber(opts["wineslot"])) return max(0, round(smmDietNumber(opts["wineslot"])));
	if (smmDietIsNumber(smmDietPref("smm.WineglassSlotValue"))) return max(0, round(smmDietNumber(smmDietPref("smm.WineglassSlotValue"))));
	if (smmDietSlotCostCache < 0) {
		string [string] none;
		smmDietSlotCostCache = smmDietSlotCostFrom(smmDietOwnedOffhands(), smmDietEffectRates(none, gross));
	}
	return smmDietSlotCostCache;
}

// A wineglass turn's gross value when smm.WineglassTurnValue is not set.
int smmDietWineGross() {
	int voa = smmDietPrefInt("valueOfAdventure");
	return voa > 0 ? voa : kTurnValue;
}

// The sinks with the wineglass one valued at wineGross less its slot, best
// first. The value it came with may already be net, so it is replaced, never
// reduced. With wineUserSet it keeps that value (smm.WineglassTurnValue).
OverdrunkSink [int] smmDietCorrectSinks(OverdrunkSink [int] sinks, int wineGross, boolean wineUserSet, int slotCost) {
	OverdrunkSink [int] out;
	foreach i, sink in sinks {
		int v = sink.value;
		if (sink.name == kSmmDietWineSinkName && !wineUserSet) v = max(0, wineGross - slotCost);
		out[count(out)] = new OverdrunkSink(sink.name, v, sink.how);
	}
	sort out by -value.value;
	return out;
}

void smmDietOverdrunkSink(string [string] opts, DietSettings s) {
	s.hasSink = false;
	s.sinkSlotCost = 0;
	OverdrunkSink [int] raw = overdrunkSinks();
	boolean wine = false;
	foreach i, sink in raw if (sink.name == kSmmDietWineSinkName) wine = true;
	boolean wineUserSet = smmDietPref("smm.WineglassTurnValue") != "";
	int gross = smmDietWineGross();
	int slotCost = wine && !wineUserSet ? smmDietWineglassSlotCost(opts, gross) : 0;
	foreach i, sink in smmDietCorrectSinks(raw, gross, wineUserSet, slotCost) {
		if (sink.value <= 0) continue;
		s.hasSink = true;
		s.sinkName = sink.name;
		s.sinkValue = sink.value;
		if (sink.name == kSmmDietWineSinkName) s.sinkSlotCost = slotCost;
		break;
	}
	if (opts contains "sinkvalue") {
		int v = smmDietInt(opts["sinkvalue"]);
		s.sinkSlotCost = 0;  // your own figure: no slot correction shown
		if (v > 0) {
			if (!s.hasSink) s.sinkName = "overdrunk adventures";
			s.hasSink = true;
			s.sinkValue = v;
		} else {
			s.hasSink = false;
		}
	}
}

// Adventures each phase actually gives (the nightcap's uncapped).
float [int] smmDietPhaseAdventures(DietRow [int] rows, int [int, int] parts) {
	float [int] adv;
	for (int ph = 1; ph <= kSmmDietLastPhase; ph++) adv[ph] = 0;
	foreach i, r in rows {
		float per = r.isNightcap ? smmDietRowSpec(r).adv : r.turns / r.amount;
		for (int ph = 1; ph <= kSmmDietLastPhase; ph++) adv[ph] += per * parts[i, ph];
	}
	return adv;
}

// Adventures of phases from..4.
float smmDietAdvFrom(float [int] adv, int first) {
	float total = 0;
	for (int ph = first; ph <= kSmmDietLastPhase; ph++) total += adv[ph];
	return total;
}

// How far one unit's adventures can roll above the plan's (average) figure.
float smmDietHalfRange(DietRow row) {
	DietSpec spec = smmDietRowSpec(row);
	// the same helper, skill and equipment transformations as the average
	if (spec.hasAdvmax) return max(0.0, spec.advmax - spec.adv);
	return spec.item.advmax > spec.item.advmin ? (spec.item.advmax - spec.item.advmin) / 2 : 0.0;
}

int smmDietUnits(DietPlan plan, int r, int first) {
	int n = 0;
	for (int ph = first; ph <= kSmmDietLastPhase; ph++) n += plan.parts[r, ph];
	return n;
}

// After trimming, an organ-space extender (mojo filter, spice melange, ...)
// may free space nothing uses any more: don't buy it.
void smmDietDropIdleExtenders(DietPlan plan, DietSettings settings) {
	int [int] sizeNow = settings.organs;
	int [int] used = dtoSize(0, 0, 0);
	int [int] freed = dtoSize(0, 0, 0);
	int [int] ext;
	foreach i, r in plan.rows {
		int [int] s = r.isNightcap ? dtoSize(0, 0, 0) : smmDietUnitSize(r);
		int n = smmDietUnits(plan, i, 1);
		for (int o = 0; o < 3; o++) {
			if (s[o] > 0) used[o] += s[o] * n;
			else freed[o] -= s[o] * n;
		}
		if (smmDietRowSpec(r).item.type == "extender") ext[count(ext)] = i;
	}
	foreach e, r in ext {
		int [int] es = smmDietUnitSize(plan.rows[r]);
		for (int ph = plan.roll; ph <= kSmmDietLastPhase; ph++) {
			while (plan.parts[r, ph] > 0) {
				boolean idle = true;
				for (int o = 0; o < 3; o++) if (es[o] < 0 && used[o] > sizeNow[o] + freed[o] + es[o]) idle = false;
				if (!idle) break;
				plan.parts[r, ph] -= 1;
				for (int o = 0; o < 3; o++) if (es[o] < 0) freed[o] += es[o];
				plan.value -= plan.rows[r].value / plan.rows[r].amount;
				plan.dropped[plan.rows[r].name] += 1;
			}
		}
	}
}

record SmmDietLateUnit {
	int row;
	int phase;
	int adv;
	float value;
	float score;
};

record SmmDietKnap {
	float score;
	int [int] take;
};

// Phase 4 is a single overdrink, chosen together with the units finish
// consumes (phases 3-4; at finish also phase 1-2 leftovers) so that their
// adventures fit in plan.room: a small knapsack over those units, tried with
// each overdrink. Without an overdrunk sink nothing may pass the room. With
// one, adventures past it are allowed, each worth the sink's value instead of
// an adventure's (plan.overflow: how many good_night_adv must spend that
// way). Every unit is fitted at the top of its adventure range. Units that
// clean an organ are always kept (others rely on the space they free). Ties
// go to more adventures, to end the day closer to the cap. With unlimited
// room nothing is dropped and the overdrink worth most is picked.
void smmDietChooseLate(DietPlan plan, DietSettings settings, boolean [int] refused) {
	clear(plan.dropped);
	plan.hasOverdrink = false;
	float eps = kDietEpsilon;
	SmmDietLateUnit [int] units;
	float fixed = 0;
	boolean unlimited = plan.roomUnlimited;
	foreach i, r in plan.rows {
		if (r.isNightcap) continue;  // the optimizer plans none; never trim one
		float a = r.turns / r.amount;
		float top = a + smmDietHalfRange(r);
		boolean cleans = smmDietAnyNegative(smmDietUnitSize(r));
		for (int ph = plan.roll; ph <= kSmmDietLastPhase; ph++) {
			for (int k = 0; k < plan.parts[i, ph]; k++) {
				if (unlimited || cleans) { fixed += top; continue; }
				SmmDietLateUnit u = new SmmDietLateUnit();
				u.row = i;
				u.phase = ph;
				u.adv = ceil(top - eps);
				u.value = r.value / r.amount;
				u.score = max(u.value, 0.0) + (a + 1) * eps;  // keep 0-value units when they fit
				units[count(units)] = u;
			}
		}
	}

	int [string] used;  // copies of each item the plan already uses
	foreach r, row in plan.rows used[row.name] += smmDietUnits(plan, r, 1);
	DietRow [int] drinks;
	foreach i, od in plan.overdrinks {
		int lim = smmDietRowSpec(od).item.limit;
		if (lim != 0 && used[od.name] >= lim) continue;
		if (od.value <= eps) continue;
		if (refused contains od.spec) continue;  // too small to overdrink (smmDietLatePlan)
		drinks[count(drinks)] = od;
	}

	float pickScore = 0;
	int [int] pickTake;
	boolean pickHasDrink = false;
	DietRow pickDrink;
	int pickOver = 0;
	int pickLapse = 0;
	plan.overflow = 0;  // adventures past the room, spent overdrunk on the sink
	plan.lapse = 0;
	if (unlimited) {
		foreach d, od in drinks {
			float sc = od.value + od.turns * eps;
			if (sc > pickScore + eps * eps) {
				pickScore = sc;
				pickHasDrink = true;
				pickDrink = od;
			}
		}
	} else {
		int avail = max(0, floor(plan.room - fixed + eps));
		// Adventures past the room: spent overdrunk on the best sink (each then
		// worth its value instead of an adventure), or not allowed without one.
		// #542: the sink may take only plan.sinkRoom of them (time to the
		// cutoff). With alwaysNightcap the overdrink may still pass what the
		// sink takes: those adventures lapse, worth nothing, and the overdrink
		// worth most net of that is drunk even when none is worth drinking.
		// Other units never lapse: they are dropped instead.
		boolean sink = settings.hasSink;
		float penalty = sink ? max(0.0, settings.advValue - settings.sinkValue) : 0;
		int sinkCap = !sink ? 0 : (plan.sinkCapped ? max(0, plan.sinkRoom) : 1000000);
		boolean force = settings.alwaysNightcap && count(drinks) > 0;
		int capacity = avail;
		int unitAdv = 0;
		if (sink) foreach u, unit in units unitAdv += unit.adv;
		capacity += min(unitAdv, sinkCap);
		// best[c]: the units worth most using at most c adventures
		float [int] bestScore;
		int [int, int] bestTake;
		for (int c = 0; c <= capacity; c++) bestScore[c] = 0;
		foreach u, unit in units {
			for (int c = capacity; c >= unit.adv; c--) {
				float cand = bestScore[c - unit.adv] + unit.score;
				if (cand > bestScore[c] + eps * eps) {
					int [int] take;
					foreach k, v in bestTake[c - unit.adv] take[k] = v;
					take[count(take)] = u;
					bestScore[c] = cand;
					remove bestTake[c];
					foreach k, v in take bestTake[c, k] = v;
				}
			}
		}
		pickScore = -kSmmDietHuge;
		for (int c = 0; c <= capacity; c++) {
			for (int op = force ? 0 : -1; op < count(drinks); op++) {
				int need = 0;
				float value = 0;
				if (op >= 0) {
					need = ceil(drinks[op].turns + smmDietHalfRange(drinks[op]) - eps);
					value = drinks[op].value + drinks[op].turns * eps;
				}
				int over = max(0, c + need - avail);
				int sunk = min(over, sinkCap);
				int lapse = over - sunk;
				if (lapse > 0 && !(force && op >= 0)) continue;  // its adventures would pass the cap
				float score = bestScore[c] + value - sunk * penalty - lapse * settings.advValue;
				if (score > pickScore + eps * eps) {
					pickScore = score;
					clear(pickTake);
					foreach k, v in bestTake[c] pickTake[k] = v;
					pickHasDrink = op >= 0;
					if (op >= 0) pickDrink = drinks[op];
					pickOver = over;
					pickLapse = lapse;
				}
			}
		}
		plan.overflow = pickOver;
		plan.lapse = pickLapse;
	}

	boolean [int] keep;
	foreach k, u in pickTake keep[u] = true;
	foreach x, un in units {
		if (keep contains x) continue;
		DietRow row = plan.rows[un.row];
		plan.parts[un.row, un.phase] -= 1;
		plan.adv[un.phase] -= row.turns / row.amount;
		plan.value -= un.value;
		plan.dropped[row.name] += 1;
	}
	if (pickHasDrink) {
		int n = count(plan.rows);
		plan.rows[n] = pickDrink;
		for (int ph = 1; ph <= kSmmDietLastPhase; ph++) plan.parts[n, ph] = 0;
		plan.parts[n, 4] = 1;
		plan.adv[kSmmDietLastPhase] += pickDrink.turns;
		plan.value += pickDrink.value;
		plan.hasOverdrink = true;
		plan.overdrink = pickDrink;
	}
	if (!unlimited) smmDietDropIdleExtenders(plan, settings);
}

void smmDietChooseLate(DietPlan plan, DietSettings settings) {
	boolean [int] none;
	smmDietChooseLate(plan, settings, none);
}

// Liver the plan leaves free before the overdrink: what is left of the day's
// space once every unit of phases 1-3 the plan keeps is in.
int smmDietLiverLeft(DietPlan plan, DietSettings settings) {
	int used = 0;
	foreach i, r in plan.rows {
		if (r.isNightcap) continue;
		int n = 0;
		for (int ph = 1; ph < kSmmDietLastPhase; ph++) n += plan.parts[i, ph];  // phase 4 is the overdrink itself
		used += smmDietUnitSize(r)[1] * n;
	}
	return settings.organs[1] - used;
}

// An overdrink must take you past the liver limit (#438). One no larger than
// the liver left only fills it: the finish would then end "not overdrunk" with
// the organ gear still on. Trimming can leave such space by dropping drinks.
boolean smmDietOverdrinkTooSmall(int drinkSize, int liverLeft) {
	return drinkSize <= max(0, liverLeft);
}

int kSmmDietOverdrinkTries = 8;  // re-picks after an overdrink turned out too small

// #542: how many of the finish's adventures past the cap the sink can take,
// -1 for no limit. With settings.sinkCapped the sink takes sinkTurns turns in
// all (the time to the cutoff), and adventures held past the cap already
// (base < 0: held + rollover's gain over 200) take their share first.
int smmDietSinkRoom(DietSettings settings, float base) {
	if (!settings.sinkCapped) return -1;
	return max(0, max(0, settings.sinkTurns) - max(0, ceil(-base - kDietEpsilon)));
}

// Phases split and nightcap chosen for room adventures at finish
// (unlimited: nothing trimmed). plan.late: the adventures finish adds.
// sinkRoom: smmDietSinkRoom (-1: the sink takes any number).
DietPlan smmDietLatePlan(DietResult result, DietSettings settings, boolean finish, boolean unlimited, float room, int sinkRoom) {
	DietPlan plan;
	boolean [int] refused;  // overdrink specs too small for the liver a pick left (#438)
	for (int tries = 0; ; tries++) {
		plan = new DietPlan();
		foreach i, r in result.rows plan.rows[i] = r;
		foreach i, r in result.overdrinks plan.overdrinks[i] = r;
		plan.parts = smmDietSplitPhases(plan.rows, settings);
		plan.adv = smmDietPhaseAdventures(plan.rows, plan.parts);
		plan.roomUnlimited = unlimited;
		plan.room = room;
		plan.sinkCapped = sinkRoom >= 0;
		plan.sinkRoom = max(0, sinkRoom);
		plan.roll = finish ? 1 : 3;
		plan.value = 0;
		foreach i, r in plan.rows plan.value += r.value;
		smmDietChooseLate(plan, settings, refused);
		if (!plan.hasOverdrink) break;
		int liverLeft = smmDietLiverLeft(plan, settings);
		if (!smmDietOverdrinkTooSmall(smmDietRowSpec(plan.overdrink).size[1], liverLeft)) break;
		if (tries >= kSmmDietOverdrinkTries) break;  // keep the pick: the finish reports not_overdrunk as before
		// Pick again without the drinks this much free liver rules out.
		foreach i, od in result.overdrinks if (smmDietOverdrinkTooSmall(smmDietRowSpec(od).size[1], liverLeft)) refused[od.spec] = true;
	}
	plan.late = smmDietAdvFrom(plan.adv, plan.roll);
	// how far above the average (the plan's figure) finish's adventures can roll
	plan.spread = 0;
	foreach r, row in plan.rows plan.spread += smmDietUnits(plan, r, plan.roll) * smmDietHalfRange(row);
	return plan;
}

DietPlan smmDietLatePlan(DietResult result, DietSettings settings, boolean finish, boolean unlimited, float room) {
	return smmDietLatePlan(result, settings, finish, unlimited, room, smmDietSinkRoom(settings, room));
}

// Plan the day around the rollover cap. Everything consumed at finish (phases
// 3-4, plus at finish any phase 1-2 leftovers) rolls over with the adventures
// you still hold, less what good_night_adv spends overdrunk, plus what
// rollover adds. Nothing of that may pass the cap, so:
//   stop point = cap - rollover gain + overdrunk turns - finish's adventures
// for the full nightcap (organs filled to the gear's capacity, the best
// overdrink). Finish runs only with at most that many adventures held. When
// the stop point is below 0 -- the nightcap alone passes the cap even with no
// adventures held -- it is 0 and smmDietChooseLate trims the nightcap to what
// fits. No plan loses an adventure at rollover, except what #542's
// always-nightcap rule lets an overdrink pass when no sink can take it.
// #542, last call (settings.lastCall): no adventure is spent before the
// finish, so the room is the cap less the gain and the heldNow adventures
// held; past it the finish's adventures go to the sink (plan.sinkRoom of them
// at most) and the overdrink is the one worth most net of that.
DietPlan smmDietPlanDayCore(DietSettings settings, boolean finish) {
	float [int] savedBonus;
	boolean [string] addedExclusions;
	if (!smmDietAllowRolloverEffectBonus(settings)) {
		boolean excludeItem = smmDietExcludeRolloverEffectItem(settings);
		foreach c, e in dietConsumables {
			boolean rolloverEffect = e.bonusadv != 0 || e.name == $item[Three Sheets to the Wind].name;
			if (!rolloverEffect) continue;
			if (e.bonusadv != 0) {
				savedBonus[c] = e.bonusadv;
				e.bonusadv = 0;
			}
			if (excludeItem && !settings.excluded[e.name]) {
				addedExclusions[e.name] = true;
				settings.excluded[e.name] = true;
			}
		}
	}
	DietPlan plan;
	try {
		if (smmDietMeatOffsetNow > 0)
			smmDietSyncSynthOffsetValue(dietConsumables, settings.effectRates["Meat Drop"], have_effect($effect[Synthesis: Greed]), smmDietMeatOffsetNow, smmDietSynthTargetNow());
		DietResult result = smmDietOptimize(settings);
		if (smmDietMeatOffsetNow > 0 && !settings.excluded[kSmmDietSynthGreedName]) {
			float meatRate = settings.effectRates["Meat Drop"];
			int existingGreed = have_effect($effect[Synthesis: Greed]);
			int synthTarget = smmDietSynthTargetNow();
			boolean dropUnprofitableSynth = false;
			foreach ri, row in result.rows {
				if (row.name != kSmmDietSynthGreedName || row.amount <= 0) continue;
				float realizedCastVal = smmDietSynthGreedCastValue(row.amount, existingGreed, smmDietMeatOffsetNow, synthTarget, meatRate);
				float unitPrice = row.price / to_float(row.amount);
				if (!(realizedCastVal > 0.0) || unitPrice >= realizedCastVal) dropUnprofitableSynth = true;
			}
			if (dropUnprofitableSynth) {
				addedExclusions[kSmmDietSynthGreedName] = true;
				settings.excluded[kSmmDietSynthGreedName] = true;
				result = smmDietOptimize(settings);
			}
		}
		float base = kSmmDietCap - settings.rolloverGain + settings.overdrunkTurns;
		boolean lastCall = finish && settings.lastCall;
		float room = lastCall ? base - max(0, settings.heldNow) : base;
		plan = smmDietLatePlan(result, settings, finish, true, 0);
		// plan for every consumable rolling the top of its adventure range
		plan.stopAt = floor(room - plan.late - plan.spread + kDietEpsilon);
		plan.trimmed = plan.stopAt < 0;
		if (plan.trimmed) {
			plan = smmDietLatePlan(result, settings, finish, false, max(0.0, room), smmDietSinkRoom(settings, room));  // as if you hold no adventures (last call: those held)
			plan.stopAt = 0;
			plan.trimmed = true;
		}
		if (lastCall) plan.stopAt = max(0, settings.heldNow);  // nothing is spent before a last-call finish
		plan.base = base;
		plan.held = lastCall ? max(0, settings.heldNow) : (finish ? my_adventures() : 0);
	} finally {
		foreach c, b in savedBonus dietConsumables[c].bonusadv = b;
		foreach name in addedExclusions remove settings.excluded[name];
	}
	return plan;
}

// #438: Three Sheets to the Wind drunk at finish keeps its 1-turn effect (+10
// adventures at rollover) unless a turn is spent afterwards. With an overdrunk
// sink the plan assumed one would be, but a plan with no overdrunk turns and
// nothing past the cap spends none: the +10 then arrives uncounted. True for
// such a plan (a credited bonus is already in plan.late).
boolean smmDietRolloverEffectUncounted(DietPlan plan, DietSettings settings) {
	if (settings.overdrunkTurns != 0 || plan.overflow > 0) return false;  // a turn after finish ends the effect
	if (smmDietAllowRolloverEffectBonus(settings)) return false;          // credited and counted
	foreach r, row in plan.rows
		if (row.name == $item[Three Sheets to the Wind].name && smmDietUnits(plan, r, plan.roll) > 0) return true;
	return false;
}

// The uncounted +10 fits when that many more adventures can be spent before finish.
boolean smmDietCanHoldRolloverEffect(boolean trimmed, int stopAt) {
	return !trimmed && stopAt >= kSmmDietThreeSheetsBonus;
}

DietPlan smmDietPlanDayBase(DietSettings settings, boolean finish) {
	DietPlan plan = smmDietPlanDayCore(settings, finish);
	if (!smmDietRolloverEffectUncounted(plan, settings)) return plan;
	if (!(finish && settings.lastCall) && smmDietCanHoldRolloverEffect(plan.trimmed, plan.stopAt)) {  // last call holds nothing back
		// hold the +10 against the cap: stop that much lower
		plan.stopAt -= kSmmDietThreeSheetsBonus;
		plan.effectHeld = kSmmDietThreeSheetsBonus;
		return plan;
	}
	// No room for it under the cap: plan the day without the drink.
	string name = $item[Three Sheets to the Wind].name;
	if (settings.excluded[name]) return plan;
	settings.excluded[name] = true;
	try { plan = smmDietPlanDayCore(settings, finish); }
	finally { remove settings.excluded[name]; }
	return plan;
}

// ---------------------------------------------------------------------------
// The budget

// The item a plan row uses up, when that is not the row's own name.
string smmDietRowItem(string name) { return name == "Ancestral Recall" ? "blue mana" : name; }  // one per cast

// How many of each item a plan uses over the whole day: consumables, the
// helpers consumed with them, the mana behind Ancestral Recall, and one
// pocket wish for each effect the plan wishes for (a wish lasts for all the
// drinks it helps).
int [string] smmDietPlanUnitsForPhase(DietPlan plan, int lastPhase) {
	int [string] units;
	boolean [string] wished;
	int wishes = 0;
	boolean fieldGar = false;
	foreach i, row in plan.rows {
		int n = 0;
		for (int ph = 1; ph <= lastPhase; ph++) n += plan.parts[i, ph];
		if (n == 0) continue;
		if (row.name != kSmmDietAug16Name && row.name != kSmmDietStillsuitName) units[smmDietRowItem(row.name)] += n;
		foreach j, note in row.notes {
			if (note.type == "item" && note.exclude) units[note.itemName] += n;
			if (note.type == "effect" && note.effect == "Gar-ish") fieldGar = true;
			if (note.type == "effect" && note.verb == "wish for" && !(wished contains note.effect)) {
				wished[note.effect] = true;
				wishes += 1;
			}
			if (note.type == "effect" && note.effect == "Salty Mouth" && dtoSpecs[row.spec].opts["beer nuts (wish)"] && !(wished contains "Salty Mouth")) {
				wished["Salty Mouth"] = true;
				wishes += 1;
			}
		}
	}
	if (fieldGar && units["potion of the field gar"] < 1) units["potion of the field gar"] = 1;
	if (wishes > units["pocket wish"]) units["pocket wish"] = wishes;
	return units;
}

int [string] smmDietPlanUnits(DietPlan plan) {
	return smmDietPlanUnitsForPhase(plan, kSmmDietLastPhase);
}

// Plan v5 2.7 (#516): on a Crimbo day smmdaily passes tailx=N, X read from the
// labyrinth's tail (the value of a turn there, up to a day old because the
// diet runs before the day's gem price search; 0 when none is known). A spice
// melange is then bought only when X is above 5,900 and (its price + the fill
// it makes room for) / the adventures that fill gives is under 0.85 x X. An
// owned melange (D8) is used as before. Without tailx the diet is unchanged.
float kSmmDietMelangeXFloor = 5900.0;
float kSmmDietMelangeXShare = 0.85;
float smmDietTailX = -1.0;  // -1: no tailx, no melange rule
string smmDietMelangeNoted = "";
boolean smmDietMelangeBuyOk(float cost, float adventures, float x) {
	return x > kSmmDietMelangeXFloor && adventures > 0.0 && cost / adventures < kSmmDietMelangeXShare * x;
}
float smmDietPlanSum(DietPlan plan, boolean turns) {
	float total = 0.0;
	foreach j, r in plan.rows {
		int units = 0; for (int ph = 1; ph <= kSmmDietLastPhase; ph++) units += plan.parts[j, ph];
		if (units > 0 && r.amount > 0) total += (turns ? r.turns : r.price) * units / r.amount;
	}
	return total;
}
// Owned melange copies the plan may use: a test can stand in for the account.
string smmDietMelangeSpareFn = "";
int smmDietMelangeSpare() {
	if (smmDietMelangeSpareFn != "") return call int smmDietMelangeSpareFn("spice melange");
	return smmDietSpareCopies($item[spice melange]);
}

DietPlan smmDietPlanDay(DietSettings settings, boolean finish) {
	DietPlan plan = smmDietPlanDayBase(settings, finish);
	string name = "spice melange";
	if (smmDietTailX < 0.0 || settings.excluded[name]) return plan;
	int [string] units = smmDietPlanUnits(plan);
	if (units[name] <= smmDietMelangeSpare()) return plan;  // not planned, or an owned copy
	DietPlan without;
	settings.excluded[name] = true;
	try { without = smmDietPlanDayBase(settings, finish); }
	finally { remove settings.excluded[name]; }
	float cost = smmDietPlanSum(plan, false) - smmDietPlanSum(without, false);
	float adv = smmDietPlanSum(plan, true) - smmDietPlanSum(without, true);
	boolean ok = smmDietMelangeBuyOk(cost, adv, smmDietTailX);
	string note = (ok ? "Buying" : "Not buying") + " a spice melange: " + smmDietFmt(cost) + " Meat for " + smmDietFmt(adv)
		+ " more adventures against 0.85 x X (" + smmDietFmt(kSmmDietMelangeXShare * smmDietTailX) + " at X=" + smmDietFmt(smmDietTailX) + ")" + (smmDietTailX > kSmmDietMelangeXFloor ? "" : ", and X is not above " + smmDietFmt(kSmmDietMelangeXFloor)) + ".";
	if (note != smmDietMelangeNoted) print(note, ok ? "blue" : "orange");
	smmDietMelangeNoted = note;
	return ok ? plan : without;
}

int smmDietProjectedRolloverLoss(int held, float late, float spread, int overdrunkTurns, boolean hasSink, int rolloverGain) {
	float spend = min(to_float(overdrunkTurns), held + late);
	float sunk = hasSink ? kSmmDietHuge : 0.0;
	return floor(held + late + spread - spend - sunk + rolloverGain - kSmmDietCap + kDietEpsilon);
}

void smmDietEmitFinishStatus(string status) {
	string tok = get_property("_smm.diet.finishToken");
	set_property("_smm.diet.finishStatus", (tok != "" ? tok + "|" : "") + status);
}

void smmDietEmitRunStatus(string status) {
	string tok = get_property("_smm.diet.runToken");
	set_property("_smm.diet.runStatus", (tok != "" ? tok + "|" : "") + status);
}

// Meat one unit of an entry costs in cash even though nothing is bought in a
// store: a speakeasy drink, or a sausage ground from casings (the entry's
// price is the grinder's cost averaged over the day's sausages).
float smmDietCashPrice(DietItem e) {
	if (e.speakeasy > 0) return e.speakeasy;
	if (e.name == "magical sausage") {
		float cash = e.price - max(0.0, smmDietSausageCasingValue);  // the grinder's Meat only (#437)
		return cash > 1 ? cash : 0;
	}
	return 0;
}

// Spare owned copies the diet may use, by item name: smmDietSpareLive in a
// game, or a test's own function (called by name).
int smmDietSpareLive(string name) { return max(0, smmDietSpareCopies(to_item(name))); }

int smmDietSpareOf(string spareFn, string name) { return call int spareFn(name); }

float smmDietOwnedCandyOpportunityPrice(item it) {
	SmmDietPrice pr = smmDietPriceOf(it);
	if (is_tradeable(it)) {
		if (pr.ok && !pr.owned && pr.price > 0) return pr.price;
		return 0.0;
	}
	if (pr.ok && pr.price > 0) return pr.price;
	int liquid = smmDietMuseumSpare contains it ? smmDietMuseumSpare[it].liquid : autosell_price(it);
	return max(1.0, to_float(liquid));
}

float smmDietLiveOwnedCandyPrice(item it) {
	if (!is_tradeable(it)) return smmDietOwnedCandyOpportunityPrice(it);
	SmmDietPrice pr = smmDietPriceOf(it, true);
	if (pr.ok && !pr.owned && pr.price > 0) return pr.price;
	return 0.0;
}

float smmDietCallLiveCandyPrice(string livePriceFn, item it) {
	return call float livePriceFn(it);
}

SmmDietSynthPair smmDietFindOwnedSynthesisPair(effect eff, boolean [string] excluded, int wantCasts, float valuePerCast, string spareFn, string livePriceFn, int [string] directUsed) {
	item [int] allComplex;
	float [item] prices;
	boolean [item] ownedOnly;
	int [item] spares;
	foreach it in $items[] {
		if (it.candy_type != "complex" || excluded[it.name]) continue;
		int sp = max(0, smmDietSpareOf(spareFn, it.name) - max(0, directUsed[it.name]));
		if (sp <= 0) continue;
		float oppPrice = smmDietOwnedCandyOpportunityPrice(it);
		if (!(oppPrice > 0.0)) continue;
		allComplex[count(allComplex)] = it;
		prices[it] = oppPrice;
		ownedOnly[it] = true;
		spares[it] = sp;
	}
	if (count(allComplex) == 0) return new SmmDietSynthPair();
	sort allComplex by prices[value];
	item [int] candidates = smmDietPruneSynthCandidates(allComplex, ownedOnly, spares, wantCasts);
	SmmDietSynthPair pair = smmDietPickSynthesisPair(candidates, prices, ownedOnly, spares, eff, wantCasts, valuePerCast);
	if (livePriceFn != "") {
		boolean [item] verified;
		for (int tries = 0; pair.ok && tries < kSmmDietMaxSynthRepicks + 2; tries++) {
			boolean changed = false;
			if (is_tradeable(pair.a) && !(verified contains pair.a)) {
				verified[pair.a] = true;
				float freshA = smmDietCallLiveCandyPrice(livePriceFn, pair.a);
				if (!(freshA > 0.0)) {
					remove prices[pair.a];
					changed = true;
				} else {
					if (smmDietAbs(freshA - pair.priceA) > 0.02 * pair.priceA) changed = true;
					prices[pair.a] = freshA;
					pair.priceA = freshA;
				}
			}
			if (pair.b != pair.a && is_tradeable(pair.b) && !(verified contains pair.b)) {
				verified[pair.b] = true;
				float freshB = smmDietCallLiveCandyPrice(livePriceFn, pair.b);
				if (!(freshB > 0.0)) {
					remove prices[pair.b];
					changed = true;
				} else {
					if (smmDietAbs(freshB - pair.priceB) > 0.02 * pair.priceB) changed = true;
					prices[pair.b] = freshB;
					pair.priceB = freshB;
				}
			}
			if (pair.b == pair.a && (prices contains pair.a)) pair.priceB = prices[pair.a];
			if (!changed && valuePerCast > 0.0 && pair.priceA + pair.priceB >= valuePerCast) changed = true;
			if (!changed) break;
			item [int] liveComplex;
			foreach idx, it in allComplex if ((prices contains it) && prices[it] > 0.0) liveComplex[count(liveComplex)] = it;
			sort liveComplex by prices[value];
			candidates = smmDietPruneSynthCandidates(liveComplex, ownedOnly, spares, wantCasts);
			pair = smmDietPickSynthesisPair(candidates, prices, ownedOnly, spares, eff, wantCasts, valuePerCast);
		}
		if (pair.ok && ((is_tradeable(pair.a) && !(verified contains pair.a)) || (is_tradeable(pair.b) && !(verified contains pair.b)))) {
			return new SmmDietSynthPair();
		}
		if (pair.ok) pair.verified = true;
	}
	return pair;
}

SmmDietSynthPair smmDietFindOwnedSynthesisPair(effect eff, boolean [string] excluded, int wantCasts, float valuePerCast, string spareFn, string livePriceFn) {
	int [string] noDirect;
	return smmDietFindOwnedSynthesisPair(eff, excluded, wantCasts, valuePerCast, spareFn, livePriceFn, noDirect);
}

SmmDietSynthPair smmDietFindOwnedSynthesisPair(effect eff, boolean [string] excluded, int wantCasts, float valuePerCast, string spareFn) {
	int [string] noDirect;
	return smmDietFindOwnedSynthesisPair(eff, excluded, wantCasts, valuePerCast, spareFn, "", noDirect);
}

int smmDietTakeSpare(string name, int want, int [string] sparesLeft, boolean [string] sparesLoaded, string spareFn) {
	if (!(sparesLoaded contains name)) {
		sparesLeft[name] = max(0, smmDietSpareOf(spareFn, name));
		sparesLoaded[name] = true;
	}
	int used = min(max(0, want), sparesLeft[name]);
	sparesLeft[name] -= used;
	return used;
}

// Meat a plan still has to pay: copies beyond owned spares, plus speakeasy drinks
// and sausage grinding. Owned-only consumption reserves shared spares first.
float smmDietPlanPurchaseCost(int [string] units, DietItem [int] consumables, string spareFn) {
	float cost = 0;
	int [string] sparesLeft;
	boolean [string] sparesLoaded;
	foreach c, e in consumables {
		int n = units[e.name];
		if (n == 0) continue;
		if (e.synthA != "") {
			if (e.synthA == e.synthB) {
				if (e.owned || e.synthOwnedA) smmDietTakeSpare(e.synthA, 2 * n, sparesLeft, sparesLoaded, spareFn);
			} else {
				if (e.owned || e.synthOwnedA) smmDietTakeSpare(e.synthA, n, sparesLeft, sparesLoaded, spareFn);
				if (e.owned || e.synthOwnedB) smmDietTakeSpare(e.synthB, n, sparesLeft, sparesLoaded, spareFn);
			}
		} else if (smmDietCashPrice(e) <= 0 && e.owned) {
			smmDietTakeSpare(e.name, n, sparesLeft, sparesLoaded, spareFn);
		}
	}
	foreach c, e in consumables {
		int n = units[e.name];
		if (n == 0) continue;
		if (e.synthA != "") {
			if (!e.owned) {
				if (e.synthA == e.synthB) {
					if (!e.synthOwnedA) cost += (2 * n - smmDietTakeSpare(e.synthA, 2 * n, sparesLeft, sparesLoaded, spareFn)) * e.synthPriceA;
				} else {
					if (!e.synthOwnedA) cost += (n - smmDietTakeSpare(e.synthA, n, sparesLeft, sparesLoaded, spareFn)) * e.synthPriceA;
					if (!e.synthOwnedB) cost += (n - smmDietTakeSpare(e.synthB, n, sparesLeft, sparesLoaded, spareFn)) * e.synthPriceB;
				}
			}
		} else if (smmDietCashPrice(e) > 0) {
			cost += n * smmDietCashPrice(e);
		} else if (!e.owned && e.price > 0) {
			if (!smmDietStoreUnfencedFrom(smmDietStorePrice contains to_item(e.name), get_property("smm.daily.buyFence") != ""))
				cost += (n - smmDietTakeSpare(e.name, n, sparesLeft, sparesLoaded, spareFn)) * e.price;
		}
	}
	return cost;
}

boolean smmDietUsesOwnedSpares(DietItem e) {
	return (e.type != "" || smmDietIsChocolate(e.name)) && e.speakeasy == 0;
}

// Reserve owned-only spares across phases 1..lastPhase; fail closed on any shortfall.
string smmDietReserveOwnedSpares(int [string] units, DietSettings settings, int [string] sparesLeft, boolean [string] sparesLoaded, string spareFn) {
	string shortage = "";
	foreach c, e in dietConsumables {
		int n = units[e.name];
		if (n <= 0) continue;
		if (e.synthA != "") {
			item ca = to_item(e.synthA);
			boolean mustA = e.owned || e.synthOwnedA || (ca != $item[none] && !is_tradeable(ca) && npc_price(ca) <= 0);
			if (e.synthA == e.synthB) {
				if (mustA && smmDietTakeSpare(e.synthA, 2 * n, sparesLeft, sparesLoaded, spareFn) < 2 * n && shortage == "") shortage = "owned_shortage:" + e.synthA;
			} else {
				item cb = to_item(e.synthB);
				boolean mustB = e.owned || e.synthOwnedB || (cb != $item[none] && !is_tradeable(cb) && npc_price(cb) <= 0);
				if (mustA && smmDietTakeSpare(e.synthA, n, sparesLeft, sparesLoaded, spareFn) < n && shortage == "") shortage = "owned_shortage:" + e.synthA;
				if (mustB && smmDietTakeSpare(e.synthB, n, sparesLeft, sparesLoaded, spareFn) < n && shortage == "") shortage = "owned_shortage:" + e.synthB;
			}
		} else if (smmDietCashPrice(e) <= 0 && e.owned) {
			if (e.free >= 0) { if (n > e.free && shortage == "") shortage = "owned_shortage:" + e.name; }
			else {
				int needSpare = max(0, n - ((e.name == "Cold One" && settings.coldOne) || (e.name == "spaghetti breakfast" && settings.breakfast) ? 1 : 0));
				if (needSpare > 0 && smmDietTakeSpare(e.name, needSpare, sparesLeft, sparesLoaded, spareFn) < needSpare && shortage == "") shortage = "owned_shortage:" + e.name;
			}
		}
	}
	return shortage;
}

string smmDietVerifyOwnedSpares(DietPlan plan, DietSettings settings, int lastPhase, string spareFn) {
	int [string] units = smmDietPlanUnitsForPhase(plan, lastPhase);
	int [string] sparesLeft;
	boolean [string] sparesLoaded;
	return smmDietReserveOwnedSpares(units, settings, sparesLeft, sparesLoaded, spareFn);
}

boolean smmDietStage2TestMode; int [item] smmDietStage2TestNpc; int [item] smmDietStage2TestStoreAvail;
int smmDietNpcPriceNow(item it) { return (smmDietStage2TestMode && (smmDietStage2TestNpc contains it)) ? smmDietStage2TestNpc[it] : npc_price(it); }
int smmDietStoreBuyableCheck(item it) { return (smmDietStage2TestMode && (smmDietStage2TestStoreAvail contains it)) ? min(max(0, smmDietStoreMax[it]), max(0, smmDietStage2TestStoreAvail[it])) : smmDietStoreBuyableNow(it); }
boolean smmDietResolveSharedStoreShortageFrom(int [string] un,DietItem [int] cs,string sF,item [item] gB,int [item] pB,int [item] aB){
int [item] nB;int [int] rK;int [int] rN;int [int] rS;item [int] rG;int [int] rP;float [int] rSc;
foreach c,e in cs {
int n=un[e.name];if (n<=0) continue;item it=to_item(e.name);if (!(gB contains it)) continue;
int pr=(pB contains it)?max(0,pB[it]):0;if (pr<=0) continue;
int sp=smmDietUsesOwnedSpares(e)?max(0,smmDietSpareOf(sF,e.name)):0;int rq=max(0,n - sp);if (rq<=0) continue;
item g=gB[it];nB[g]=(nB contains g?nB[g]:0)+rq*pr;int i=count(rK);rK[i]=c;rN[i]=rq;rS[i]=sp;rG[i]=g;rP[i]=pr;
rSc[i]=((e.advmin+e.advmax)/2.0)/max(1,e.hasSize?max(0,e.size[0])+max(0,e.size[1])+max(0,e.size[2]):0);
}
boolean adj=false;
foreach g,tot in nB {
int av=(aB contains g)?max(0,aB[g]):0;if (tot<=av) continue;
int [int] ord;foreach i,rg in rG if (rg==g) ord[count(ord)]=i;sort ord by -rSc[value];int lf=av;
foreach _,i in ord {int ks=min(rN[i],lf/rP[i]);lf=max(0,lf - ks*rP[i]);int nl=rS[i]+ks;int k=rK[i];if (nl<=0){remove cs[k];adj=true;} else if (cs[k].limit==0||nl<cs[k].limit){cs[k].limit=nl;adj=true;}}
}
return adj;
}
boolean smmDietResolveSharedStoreShortage(int [string] un,DietItem [int] cs,string sF){
if (count(smmDietStorePrice)==0) return false;item [item] gB;int [item] pB;int [item] aB;
foreach it,pr in smmDietStorePrice {SmmDietStoreGem sg=smmDietStoreGemInfoNow(it,true);if (!sg.ok) continue;gB[it]=sg.gem;pB[it]=sg.per;aB[sg.gem]=(aB contains sg.gem)?min(aB[sg.gem],sg.avail):sg.avail;}
return count(gB)>0&&smmDietResolveSharedStoreShortageFrom(un,cs,sF,gB,pB,aB);
}
boolean smmDietIsDirectCashHelper(string name) { return name == "Mayoflex" || name == "Mayodiol"; }

int [item] smmDietTerminalNeeds(DietPlan plan, int lastPhase, string spareFn, boolean npcMode) {
	int [string] units = smmDietPlanUnitsForPhase(plan, lastPhase);
	int [string] sparesLeft; boolean [string] sparesLoaded; int [item] need;
	string unusedShortage = smmDietReserveOwnedSpares(units, new DietSettings(), sparesLeft, sparesLoaded, spareFn);
	foreach c, e in dietConsumables {
		int n = units[e.name];
		if (n <= 0 || smmDietIsDirectCashHelper(e.name)) continue;
		if (e.synthA != "") {
			if (e.owned) continue;
			if (e.synthA == e.synthB) {
				if (!e.synthOwnedA) {
					item ca = to_item(e.synthA); int buyN = 2 * n - smmDietTakeSpare(e.synthA, 2 * n, sparesLeft, sparesLoaded, spareFn);
					int npcA = ca != $item[none] ? smmDietNpcPriceNow(ca) : 0;
					boolean isNpc = npcA > 0 && npcA <= e.synthPriceA;
					if (ca != $item[none] && buyN > 0 && (npcMode ? isNpc : (is_tradeable(ca) && !isNpc))) need[ca] += buyN;
				}
			} else {
				if (!e.synthOwnedA) {
					item ca = to_item(e.synthA); int buyA = n - smmDietTakeSpare(e.synthA, n, sparesLeft, sparesLoaded, spareFn);
					int npcA = ca != $item[none] ? smmDietNpcPriceNow(ca) : 0;
					boolean isNpc = npcA > 0 && npcA <= e.synthPriceA;
					if (ca != $item[none] && buyA > 0 && (npcMode ? isNpc : (is_tradeable(ca) && !isNpc))) need[ca] += buyA;
				}
				if (!e.synthOwnedB) {
					item cb = to_item(e.synthB); int buyB = n - smmDietTakeSpare(e.synthB, n, sparesLeft, sparesLoaded, spareFn);
					int npcB = cb != $item[none] ? smmDietNpcPriceNow(cb) : 0;
					boolean isNpc = npcB > 0 && npcB <= e.synthPriceB;
					if (cb != $item[none] && buyB > 0 && (npcMode ? isNpc : (is_tradeable(cb) && !isNpc))) need[cb] += buyB;
				}
			}
		} else if (smmDietCashPrice(e) <= 0 && !e.owned && e.price > 0) {
			item it = to_item(e.name); int buyN = n - smmDietTakeSpare(e.name, n, sparesLeft, sparesLoaded, spareFn);
			int npcI = it != $item[none] ? smmDietNpcPriceNow(it) : 0;
			boolean isNpc = npcI > 0 && npcI <= e.price;
			if (it != $item[none] && buyN > 0 && (npcMode ? isNpc : (is_tradeable(it) && !isNpc))) need[it] += buyN;
		}
	}
	foreach name, n in units {
		if (n <= 0 || smmDietIsDirectCashHelper(name)) continue;
		boolean matched = false;
		foreach c, e in dietConsumables if (e.name == name) { matched = true; break; }
		if (matched) continue;
		item it = to_item(name);
		if (it == $item[none] || (!npcMode && !is_tradeable(it))) continue;
		int buyN = n - smmDietTakeSpare(name, n, sparesLeft, sparesLoaded, spareFn);
		int npcU = smmDietNpcPriceNow(it);
		if (buyN > 0 && (npcMode ? npcU > 0 : npcU <= 0)) need[it] += buyN;
	}
	return need;
}
int [item] smmDietTerminalNeedBuy(DietPlan plan, int lastPhase, string spareFn) { return smmDietTerminalNeeds(plan, lastPhase, spareFn, false); }
int [item] smmDietTerminalNeedNpc(DietPlan plan, int lastPhase, string spareFn) { return smmDietTerminalNeeds(plan, lastPhase, spareFn, true); }

string smmDietVerifySpeakeasyFrom(DietPlan plan, int lastPhase, int speakeasyLeft, boolean speakeasyAccessible, float meatAvailable) {
	int drinks = 0; float cost = 0.0;
	foreach r, row in plan.rows {
		int n = 0; for (int ph = 1; ph <= lastPhase; ph++) n += plan.parts[r, ph];
		if (n <= 0) continue;
		DietSpec spec = smmDietRowSpec(row);
		if (spec.item.speakeasy > 0) { drinks += n; cost += n * spec.item.speakeasy; }
	}
	if (drinks <= 0) return "";
	if (!speakeasyAccessible) return "speakeasy_inaccessible";
	if (drinks > max(0, speakeasyLeft)) return "speakeasy_limit";
	return cost > max(0.0, meatAvailable) ? "speakeasy_meat" : "";
}
float smmDietSpeakeasyCashRoom(float myMeat, float budgetRoom, float mallBuyCost) { return min(max(0.0, myMeat - mallBuyCost), max(0.0, budgetRoom - mallBuyCost)) + kDietEpsilon; }
string smmDietVerifyCashAndBudget(float totalCost, float myMeat, float room) {
	if (totalCost > max(0.0, room) + kDietEpsilon) return "over_budget";
	return totalCost > max(0.0, myMeat) + kDietEpsilon ? "insufficient_meat" : "";
}
boolean [item] smmDietUncachedFinishItemSet(DietPlan plan, string spareFn) {
	int [item] fullNeed = smmDietTerminalNeedBuy(plan, kSmmDietLastPhase, spareFn);
	int [item] earlyNeed = smmDietTerminalNeedBuy(plan, 2, spareFn);
	boolean [item] uncached;
	foreach it, qty in fullNeed if (!(smmDietStoreOnly contains it) && !smmDietFixedCap(it) && qty - (earlyNeed contains it ? earlyNeed[it] : 0) > 0 && smmPricegunCachedResponse(it) == "") uncached[it] = true;
	return uncached;
}

int smmDietUncachedFinishItems(DietPlan plan, string spareFn) {
	return count(smmDietUncachedFinishItemSet(plan, spareFn));
}

float smmDietTerminalDirectCashCost(DietPlan plan, int lastPhase, string spareFn) {
	int [string] units = smmDietPlanUnitsForPhase(plan, lastPhase);
	int [string] sparesLeft; boolean [string] sparesLoaded;
	string unusedShortage = smmDietReserveOwnedSpares(units, new DietSettings(), sparesLeft, sparesLoaded, spareFn);
	float cashCost = 0.0;
	foreach c, e in dietConsumables {
		int n = units[e.name];
		if (n <= 0 || e.speakeasy > 0) continue;
		float direct = smmDietCashPrice(e);
		if (direct > 0.0) cashCost += n * direct;
		else if (!e.owned && e.price > 0 && (e.name == "Mayoflex" || e.name == "Mayodiol")) {
			int need = n - smmDietTakeSpare(e.name, n, sparesLeft, sparesLoaded, spareFn);
			if (need > 0) cashCost += need * e.price;
		}
	}
	foreach name, n in units {
		if (n <= 0 || (name != "Mayoflex" && name != "Mayodiol")) continue;
		boolean matched = false;
		foreach c, e in dietConsumables if (e.name == name) { matched = true; break; }
		if (matched) continue;
		int need = n - smmDietTakeSpare(name, n, sparesLeft, sparesLoaded, spareFn);
		if (need > 0) cashCost += need * 1000.0;
	}
	return cashCost;
}

boolean smmDietMaybeUpdateFinishReserveCount(int uncachedFinishCount, boolean fillBase, boolean finish, boolean executing,
		boolean liveRefresh, boolean usedCacheFallback, string termErr, boolean fitOver, boolean fitOwnedOnly) {
	if (finish || !executing || fillBase || !liveRefresh || usedCacheFallback || termErr != "" || fitOver || fitOwnedOnly) return false;
	if (smmPricegunDown() || !smmPGAdmitNow("normal") || count(smmPGFailed) > 0) return false;
	smmPricegunSetFinishReserve(uncachedFinishCount);
	return true;
}

boolean smmDietMaybeUpdateFinishReserve(DietPlan plan, DietSettings settings, boolean finish, boolean executing,
		boolean liveRefresh, boolean usedCacheFallback, string termErr, boolean fitOver, boolean fitOwnedOnly, string spareFn) {
	if (finish || !executing || settings.fillBase || !liveRefresh || usedCacheFallback || termErr != "" || fitOver || fitOwnedOnly) return false;
	if (smmPricegunDown() || !smmPGAdmitNow("normal") || count(smmPGFailed) > 0) return false;
	smmPricegunSetFinishReserve(smmDietUncachedFinishItems(plan, spareFn));
	return true;
}

string smmDietVerifyPlanTerminal(DietPlan plan, DietSettings settings, int lastPhase, float room, boolean cacheOnly, string spareFn, float myMeat, int spLeft, boolean spAccess) {
	string ownedErr = smmDietVerifyOwnedSpares(plan, settings, lastPhase, spareFn);
	if (ownedErr != "") return ownedErr;
	int [item] needBuy = smmDietTerminalNeedBuy(plan, lastPhase, spareFn);
	int [item] needNpc = smmDietTerminalNeedNpc(plan, lastPhase, spareFn);
	float totalCost = 0.0;
	int [item] gQ;item [item] gB;int [item] gP;int [item] gA;string [item] gF;
	foreach it, qty in needBuy {
		if (qty <= 0) continue;
		if (smmDietStoreOnly contains it){
			if (!(smmDietStorePrice contains it)||smmDietStoreBuyableCheck(it)<qty) return "store_unavailable:"+it.name;
			if (!smmDietStage2TestMode){SmmDietStoreGem sg=smmDietStoreGemInfoNow(it,false);if (sg.ok){gQ[it]=qty;gB[it]=sg.gem;gP[it]=sg.per;gA[sg.gem]=(gA contains sg.gem)?min(gA[sg.gem],sg.avail):sg.avail;if (!(gF contains sg.gem)) gF[sg.gem]=it.name;}}
			continue;
		}
		float avg = smmDietFixedCap(it) ? 0.0 : smmDietParseAverage(cacheOnly ? smmPricegunCachedResponse(it) : smmPricegunResponse(it), to_int(it));
		if (avg <= 0.0 && !smmDietFixedCap(it)) return "unverified_price:" + it.name;
		int live = mall_price(it);
		if (live <= 0) return "no_mall_price:" + it.name;
		if (live > smmDietItemPriceCap(it, avg)) return "over_cap:" + it.name;
		totalCost += qty * live;
	}
	if (count(gQ)>0){item sg0=smmDietStoreShortGemFrom(gQ,gB,gP,gA);if (sg0!=$item[none]) return "store_unavailable:"+gF[sg0];}
	foreach it, qty in needNpc {
		if (qty <= 0) continue;
		int npc = smmDietNpcPriceNow(it);
		if (npc <= 0) return "no_npc_price:" + it.name;
		totalCost += qty * npc;
	}
	totalCost += smmDietTerminalDirectCashCost(plan, lastPhase, spareFn);
	string cashErr = smmDietVerifyCashAndBudget(totalCost, myMeat, room);
	if (cashErr != "") return cashErr;
	return smmDietVerifySpeakeasyFrom(plan, lastPhase, spLeft, spAccess, smmDietSpeakeasyCashRoom(myMeat, room, totalCost));
}
string smmDietVerifyPlanTerminal(DietPlan plan, DietSettings settings, int lastPhase, float room, boolean cacheOnly, string spareFn) {
	return smmDietVerifyPlanTerminal(plan, settings, lastPhase, room, cacheOnly, spareFn, to_float(my_meat()),
		max(0, 3 - get_property("_speakeasyDrinksDrunk").to_int()), get_clan_lounge() contains $item[Clan speakeasy]);
}

int smmDietOwnedSpleenCleanerCapacity(DietItem [int] consumables, string spareFn, int fullRoom, int drunkRoom) {
	int fullLeft = fullRoom >= 0 ? max(0, fullRoom) : -1;
	int drunkLeft = drunkRoom >= 0 ? max(0, drunkRoom) : -1;
	if (fullLeft >= 0 || drunkLeft >= 0) {
		foreach idx, e in consumables {
			if (!e.hasSize || (e.size[0] >= 0 && e.size[1] >= 0)) continue;
			int sp = smmDietUsesOwnedSpares(e) ? max(0, smmDietSpareOf(spareFn, e.name)) : 0;
			if (e.owned && e.limit > 0 && sp == 0) sp = e.limit;
			int lim = e.limit > 0 ? min(e.limit, sp) : sp;
			if (lim <= 0) continue;
			if (fullLeft >= 0 && e.size[0] < 0) fullLeft += (-e.size[0]) * lim;
			if (drunkLeft >= 0 && e.size[1] < 0) drunkLeft += (-e.size[1]) * lim;
		}
	}
	int extra = 0;
	foreach idx, e in consumables {
		if (!e.hasSize || e.size[2] >= 0) continue;
		int spare = smmDietUsesOwnedSpares(e) ? max(0, smmDietSpareOf(spareFn, e.name)) : 0;
		if (e.owned && e.limit > 0 && spare == 0) spare = e.limit;
		int lim = e.limit > 0 ? min(e.limit, spare) : spare;
		if (e.size[0] > 0 && fullLeft >= 0) {
			lim = min(lim, fullLeft / e.size[0]);
			fullLeft -= lim * e.size[0];
		}
		if (e.size[1] > 0 && drunkLeft >= 0) {
			lim = min(lim, drunkLeft / e.size[1]);
			drunkLeft -= lim * e.size[1];
		}
		if (lim > 0) extra += (-e.size[2]) * lim;
	}
	return extra;
}

int smmDietOwnedSpleenCleanerCapacity(DietItem [int] consumables, string spareFn) {
	return smmDietOwnedSpleenCleanerCapacity(consumables, spareFn, -1, -1);
}

boolean smmDietOwnedPairBetter(int curCasts, float curPrice, int candCasts, float candPrice, int wantCasts, float valuePerCast) {
	if (candCasts <= 0) return false;
	if (curCasts <= 0) return true;
	int target = max(1, wantCasts);
	float curNet = min(target, curCasts) * (valuePerCast - curPrice);
	float candNet = min(target, candCasts) * (valuePerCast - candPrice);
	if (candNet > curNet + kDietEpsilon) return true;
	return smmDietAbs(candNet - curNet) <= kDietEpsilon && candPrice + kDietEpsilon < curPrice;
}

// Enforce shared owned-only inventory across direct consumption and synthesis,
// repicking an uncontended pair before tightening or removing synthesis.
boolean smmDietResolveSharedOwnedShortage(int [string] units, DietItem [int] consumables, string spareFn, boolean ownedOnly, string livePriceFn, boolean allowRepick) {
	boolean adjusted = false;
	int [int] keys;
	foreach c in consumables keys[count(keys)] = c;
	for (int k = count(keys) - 1; k >= 0; k--) {
		int c = keys[k];
		DietItem e = consumables[c];
		if (e.synthA == "") continue;
		int n = units[e.name];
		if (n <= 0) continue;
		int maxCasts = e.limit > 0 ? e.limit : n;
		boolean shortage = false;
		boolean contendedA = false;
		boolean contendedB = false;
		if (e.synthA == e.synthB) {
			if (e.owned || e.synthOwnedA) {
				int directA = max(0, units[e.synthA]);
				int spareA = max(0, smmDietSpareOf(spareFn, e.synthA));
				if (directA + 2 * n > spareA) {
					maxCasts = min(maxCasts, max(0, spareA - directA) / 2);
					shortage = true;
					contendedA = true;
				}
			}
		} else {
			if (e.owned || e.synthOwnedA) {
				int directA = max(0, units[e.synthA]);
				int spareA = max(0, smmDietSpareOf(spareFn, e.synthA));
				if (directA + n > spareA) {
					maxCasts = min(maxCasts, max(0, spareA - directA));
					shortage = true;
					contendedA = true;
				}
			}
			if (e.owned || e.synthOwnedB) {
				int directB = max(0, units[e.synthB]);
				int spareB = max(0, smmDietSpareOf(spareFn, e.synthB));
				if (directB + n > spareB) {
					maxCasts = min(maxCasts, max(0, spareB - directB));
					shortage = true;
					contendedB = true;
				}
			}
		}
		if (shortage) {
			boolean switched = false;
			int wantCasts = smmDietSynthBaseCasts > 0 ? smmDietSynthBaseCasts : (e.limit > 0 ? e.limit : n);
			if (smmDietSynthSpleenRoom >= 0) {
				int cleanerCap = ownedOnly
					? smmDietOwnedSpleenCleanerCapacity(consumables, spareFn, smmDietSynthFullRoom, smmDietSynthDrunkRoom)
					: smmDietSpleenCleanerCapacity(consumables, to_float(e.effectValue), smmDietSynthFullRoom, smmDietSynthDrunkRoom);
				wantCasts = min(wantCasts, smmDietMaxSynthSpleenCasts(smmDietSynthSpleenRoom, cleanerCap));
			}
			if (allowRepick && smmDietSynthRepicks < kSmmDietMaxSynthRepicks && wantCasts > 0 && to_float(e.effectValue) > 0.0) {
				boolean [string] altExcluded;
				foreach exName, exOn in smmDietSynthExcluded if (exOn) altExcluded[exName] = true;
				string oldA = e.synthA;
				string oldB = e.synthB;
				if (contendedA) altExcluded[oldA] = true;
				if (contendedB) altExcluded[oldB] = true;
				SmmDietSynthPair altPair = ownedOnly
					? smmDietFindOwnedSynthesisPair($effect[Synthesis: Greed], altExcluded, wantCasts, to_float(e.effectValue), spareFn, livePriceFn, units)
					: smmDietFindSynthesisPair($effect[Synthesis: Greed], altExcluded, wantCasts, to_float(e.effectValue));
				int altCasts = altPair.limit > 0 ? min(wantCasts, altPair.limit) : wantCasts;
				if (altPair.ok && (maxCasts <= 0 || smmDietOwnedPairBetter(maxCasts, e.price, altCasts, altPair.priceA + altPair.priceB, wantCasts, to_float(e.effectValue)))) {
					smmDietSynthRepicks += 1;
					if (contendedA) smmDietSynthExcluded[oldA] = true;
					if (contendedB) smmDietSynthExcluded[oldB] = true;
					smmDietApplySynthPair(e, altPair, wantCasts);
					if (ownedOnly) {
						e.owned = true;
						e.synthOwnedA = true;
						e.synthOwnedB = true;
					}
					switched = true;
				}
			}
			if (!switched) {
				if (maxCasts > 0) e.limit = maxCasts;
				else remove consumables[c];
			}
			adjusted = true;
		}
	}
	return adjusted;
}

boolean smmDietResolveSharedOwnedShortage(int [string] units, DietItem [int] consumables, string spareFn) {
	return smmDietResolveSharedOwnedShortage(units, consumables, spareFn, false, "", true);
}

// Takes everything that costs Meat off the list: an entry with spare owned
// copies is limited to them, and any other priced entry is removed, as are
// speakeasy drinks and sausages that would have to be ground.
void smmDietRestrictToOwned(DietItem [int] consumables, string spareFn, string livePriceFn) {
	int [int] keys;
	foreach c in consumables keys[count(keys)] = c;
	for (int k = count(keys) - 1; k >= 0; k--) {
		int c = keys[k];
		DietItem e = consumables[c];
		if (e.synthA != "") {
			int baseWant = smmDietSynthBaseCasts > 0 ? smmDietSynthBaseCasts : (e.limit > 0 ? e.limit : kSmmDietSynthMaxCasts);
			int wantCasts = baseWant;
			if (smmDietSynthSpleenRoom >= 0) {
				int cleanerOwned = smmDietOwnedSpleenCleanerCapacity(consumables, spareFn, smmDietSynthFullRoom, smmDietSynthDrunkRoom);
				wantCasts = min(wantCasts, smmDietMaxSynthSpleenCasts(smmDietSynthSpleenRoom, cleanerOwned));
			}
			if (wantCasts <= 0) {
				remove consumables[c];
				continue;
			}
			if (e.owned && wantCasts >= baseWant && livePriceFn == "") continue;
			int casts = e.synthA == e.synthB
				? smmDietSpareOf(spareFn, e.synthA) / 2
				: min(smmDietSpareOf(spareFn, e.synthA), smmDietSpareOf(spareFn, e.synthB));
			SmmDietSynthPair ownedPair = smmDietFindOwnedSynthesisPair($effect[Synthesis: Greed], smmDietSynthExcluded, wantCasts, to_float(e.effectValue), spareFn, livePriceFn);
			if (livePriceFn != "") {
				if (ownedPair.ok) {
					smmDietApplySynthPair(e, ownedPair, wantCasts);
					e.owned = true;
					e.synthOwnedA = true;
					e.synthOwnedB = true;
				} else {
					remove consumables[c];
				}
			} else if (ownedPair.ok && smmDietOwnedPairBetter(casts, e.price, ownedPair.limit, ownedPair.priceA + ownedPair.priceB, wantCasts, to_float(e.effectValue))) {
				smmDietApplySynthPair(e, ownedPair, wantCasts);
				e.owned = true;
				e.synthOwnedA = true;
				e.synthOwnedB = true;
			} else if (casts > 0) {
				e.limit = min(wantCasts, e.limit != 0 ? min(e.limit, casts) : casts);
				e.owned = true;
				e.synthOwnedA = true;
				e.synthOwnedB = true;
			} else {
				remove consumables[c];
			}
			continue;
		}
		boolean cash = smmDietCashPrice(e) > 0;
		if (!cash && (e.owned || !(e.price > 0) || smmDietStoreUnfencedFrom(smmDietStorePrice contains to_item(e.name), get_property("smm.daily.buyFence") != ""))) continue;
		int spare = smmDietUsesOwnedSpares(e) ? smmDietSpareOf(spareFn, e.name) : 0;  // helpers are bought or left out
		if (e.free >= 0) spare = e.free;  // sausages: made already, or covered by the grinder's Meat
		if (spare > 0) {
			e.limit = e.limit != 0 ? min(e.limit, spare) : spare;
			e.owned = true;
			if (cash) e.price = 1;
		} else {
			remove consumables[c];
		}
	}
}

void smmDietRestrictToOwned(DietItem [int] consumables, string spareFn) {
	smmDietRestrictToOwned(consumables, spareFn, "");
}

// Every purchasable item a plan relies on: the consumables and their helpers,
// the mana behind Ancestral Recall, and the potion or wish behind an effect.
boolean [string] smmDietPlanItemNames(DietPlan plan) {
	boolean [string] names;
	foreach i, row in plan.rows {
		names[smmDietRowItem(row.name)] = true;
		foreach j, note in row.notes {
			if (note.type == "item" && note.exclude) names[note.itemName] = true;
			if (note.type == "effect" && note.effect == "Gar-ish") names["potion of the field gar"] = true;
			if (note.type == "effect" && note.verb == "wish for") names["pocket wish"] = true;
			if (note.type == "effect" && note.effect == "Salty Mouth" && dtoSpecs[row.spec].opts["beer nuts (wish)"]) names["pocket wish"] = true;
		}
	}
	return names;
}

record SmmDietSynthCandyUpdate {
	boolean drop;
	boolean flippedOwned;
	int cap;
	float price;
};

SmmDietSynthCandyUpdate smmDietEvalSynthCandyRefresh(boolean alreadyOwned, boolean liveOk, boolean liveOwned, float livePrice,
		boolean tradeable, int npc, float avgSale, int spare, boolean sameCandy) {
	SmmDietSynthCandyUpdate res = new SmmDietSynthCandyUpdate();
	res.price = livePrice;
	if (!liveOk) { res.drop = true; return res; }
	if (alreadyOwned) return res;
	if (liveOwned) {
		if (tradeable) { res.drop = true; return res; }
		int lim = sameCandy ? spare / 2 : spare;
		if (lim <= 0) { res.drop = true; return res; }
		res.flippedOwned = true;
		res.cap = lim;
		return res;
	}
	if (tradeable && !(npc > 0 && npc <= livePrice)) {
		string rule = smmDietAverageRule(livePrice, avgSale, spare);
		if (rule == "drop") { res.drop = true; return res; }
		if (rule == "owned") {
			int lim = sameCandy ? spare / 2 : spare;
			if (lim <= 0) { res.drop = true; return res; }
			res.flippedOwned = true;
			res.cap = lim;
			res.price = max(livePrice, avgSale > 0 ? floor(avgSale) : livePrice);
			return res;
		}
	}
	return res;
}

// Sync a refreshed live price onto matching entries; true if a buyable synth leg jumped >2%.
boolean smmDietSyncCandyPrice(string candyName, float livePrice) {
	boolean synthJumped = false;
	if (candyName == "" || !(livePrice > 0)) return false;
	foreach idx, other in dietConsumables {
		if (other.name == candyName && !other.owned && other.speakeasy == 0) {
			other.price = livePrice;
		}
		if (other.synthA == candyName && !other.synthOwnedA) {
			if (livePrice > other.synthPriceA * 1.02) synthJumped = true;
			other.synthPriceA = livePrice;
			other.price = max(1.0, other.synthPriceA + other.synthPriceB);
		}
		if (other.synthB == candyName && !other.synthOwnedB) {
			if (livePrice > other.synthPriceB * 1.02) synthJumped = true;
			other.synthPriceB = livePrice;
			other.price = max(1.0, other.synthPriceA + other.synthPriceB);
		}
	}
	return synthJumped;
}

boolean [string] smmDietScarceFlippedCandies(string nameA, boolean flippedA, int capA, string nameB, boolean flippedB, int capB, int wantCasts) {
	boolean [string] scarce;
	int target = max(1, wantCasts);
	if (flippedA && nameA != "" && capA < target) scarce[nameA] = true;
	if (flippedB && nameB != "" && capB < target) scarce[nameB] = true;
	return scarce;
}

// Re-score synthesis pairs after a buyable leg's live price jumps or exceeds valuePerCast.
SmmDietSynthPair smmDietBetterLiveSynthPair(item curA, item curB, int curCap, float curPrice, int wantCasts, float valuePerCast, boolean [string] excluded) {
	if (wantCasts <= 0 || !(valuePerCast > 0.0)) return new SmmDietSynthPair();
	SmmDietSynthPair alt = smmDietFindSynthesisPair($effect[Synthesis: Greed], excluded, wantCasts, valuePerCast);
	if (!alt.ok) return new SmmDietSynthPair();
	if ((alt.a == curA && alt.b == curB) || (alt.a == curB && alt.b == curA)) return new SmmDietSynthPair();
	if (curPrice >= valuePerCast) return alt;
	int altCasts = alt.limit > 0 ? min(wantCasts, alt.limit) : wantCasts;
	if (smmDietOwnedPairBetter(curCap, curPrice, altCasts, alt.priceA + alt.priceB, wantCasts, valuePerCast)) return alt;
	return new SmmDietSynthPair();
}

// What the refresh does with a planned purchase whose live price lookup found
// no seller (#434). The plan priced it from an earlier (historical) price, so
// leaving it in would fail the final check on this run and on every rerun.
//   ""      the lookup found a market or store price: the normal price rule
//   "keep"  never priced from a market (Cold One and spaghetti breakfast from
//           their skills, the Mayo Clinic's rows)
//   "owned" no seller, but spare copies are owned: use only those
//   "drop"  no seller and nothing spare (helpers are bought or left out)
// marketItem: tradeable and not a store-made row. spare: live.limit.
string smmDietLostPriceRule(boolean liveOk, boolean liveOwned, float plannedPrice, boolean directCash, boolean marketItem, boolean usesSpares, int spare) {
	if (!liveOk) return (plannedPrice <= 0 || directCash) ? "keep" : "drop";
	if (!liveOwned || !marketItem) return "";
	return (usesSpares && spare > 0) ? "owned" : "drop";
}

// Re-checks the live mall price of everything the plan buys and applies the
// average-sale-price rule to it. True when anything changed, so that the day
// must be planned again.
boolean smmDietRefreshPlanPrices(DietPlan plan) {
	boolean [string] names = smmDietPlanItemNames(plan);
	boolean changed = false;
	boolean syncedSynthPriceIncreased = false;
	int [int] keys;
	foreach c in dietConsumables keys[count(keys)] = c;
	foreach k, c in keys {
		DietItem e = dietConsumables[c];
		if (!(names contains e.name) || e.speakeasy > 0 || e.owned) continue;
		if (e.synthA != "") {
			item ca = to_item(e.synthA);
			item cb = to_item(e.synthB);
			SmmDietPrice la = new SmmDietPrice();
			if (e.synthOwnedA) {
				la.ok = true;
				la.price = e.synthPriceA;
				la.owned = true;
			} else {
				la = smmDietPriceOf(ca, true);
			}
			SmmDietPrice lb = new SmmDietPrice();
			if (ca == cb) {
				lb = la;
			} else if (e.synthOwnedB) {
				lb.ok = true;
				lb.price = e.synthPriceB;
				lb.owned = true;
			} else {
				lb = smmDietPriceOf(cb, true);
			}
			boolean synthChanged = false;
			boolean priceIncreased = syncedSynthPriceIncreased;
			boolean dropSynth = false;
			string rejectedCandy = "";
			boolean flippedA = false;
			boolean flippedB = false;
			int flippedCapA = 0;
			int flippedCapB = 0;
			int spareA = max(0, smmDietSpareCopies(ca));
			int spareB = max(0, smmDietSpareCopies(cb));
			int restrictedCap = e.limit;
			if (!la.ok) {
				dropSynth = true;
				rejectedCandy = ca.name;
			} else if (!lb.ok) {
				dropSynth = true;
				rejectedCandy = cb.name;
			} else {
				float nextPriceA = e.synthOwnedA ? e.synthPriceA : la.price;
				float nextPriceB = e.synthOwnedB ? e.synthPriceB : lb.price;
				if ((!e.synthOwnedA && nextPriceA > e.synthPriceA * 1.02)
					|| (ca != cb && !e.synthOwnedB && nextPriceB > e.synthPriceB * 1.02)) {
					priceIncreased = true;
				}
				if ((!e.synthOwnedA && smmDietAbs(nextPriceA - e.synthPriceA) > 0.02 * e.synthPriceA)
					|| (ca != cb && !e.synthOwnedB && smmDietAbs(nextPriceB - e.synthPriceB) > 0.02 * e.synthPriceB)) {
					print("Price of " + e.name + " (" + e.specialprice + "): " + smmDietFmt(e.price) + " -> " + smmDietFmt(nextPriceA + nextPriceB), "gray");
					changed = true;
				}
				e.synthPriceA = nextPriceA;
				e.synthPriceB = nextPriceB;
				e.price = max(1.0, e.synthPriceA + e.synthPriceB);
				int snpcA = npc_price(ca);
				float savgA = (!e.synthOwnedA && !la.owned && is_tradeable(ca) && !(snpcA > 0 && snpcA <= la.price)) ? smmDietAverageSalePrice(ca) : 0.0;
				SmmDietSynthCandyUpdate uA = smmDietEvalSynthCandyRefresh(e.synthOwnedA, la.ok, la.owned, la.price, is_tradeable(ca), snpcA, savgA, spareA, ca == cb);
				if (uA.drop) {
					if (!la.owned) print("Not buying " + ca.name + " for " + e.name + ": the mall price is " + smmDietFmt(la.price) + ", verified average sale price " + smmDietFmt(floor(savgA)), "orange");
					dropSynth = true;
					rejectedCandy = ca.name;
				} else if (uA.flippedOwned) {
					e.synthOwnedA = true;
					e.synthPriceA = uA.price;
					if (ca == cb) {
						e.synthOwnedB = true;
						e.synthPriceB = uA.price;
					}
					e.price = max(1.0, e.synthPriceA + e.synthPriceB);
					restrictedCap = restrictedCap != 0 ? min(restrictedCap, uA.cap) : uA.cap;
					flippedA = true;
					flippedCapA = uA.cap;
					synthChanged = true;
				}
				if (!dropSynth && ca != cb) {
					int snpcB = npc_price(cb);
					float savgB = (!e.synthOwnedB && !lb.owned && is_tradeable(cb) && !(snpcB > 0 && snpcB <= lb.price)) ? smmDietAverageSalePrice(cb) : 0.0;
					SmmDietSynthCandyUpdate uB = smmDietEvalSynthCandyRefresh(e.synthOwnedB, lb.ok, lb.owned, lb.price, is_tradeable(cb), snpcB, savgB, spareB, false);
					if (uB.drop) {
						if (!lb.owned) print("Not buying " + cb.name + " for " + e.name + ": the mall price is " + smmDietFmt(lb.price) + ", verified average sale price " + smmDietFmt(floor(savgB)), "orange");
						dropSynth = true;
						rejectedCandy = cb.name;
					} else if (uB.flippedOwned) {
						e.synthOwnedB = true;
						e.synthPriceB = uB.price;
						e.price = max(1.0, e.synthPriceA + e.synthPriceB);
						restrictedCap = restrictedCap != 0 ? min(restrictedCap, uB.cap) : uB.cap;
						flippedB = true;
						flippedCapB = uB.cap;
						synthChanged = true;
					}
				}
			}
			if (dropSynth) {
				int wantCasts = smmDietSynthBaseCasts > 0 ? smmDietSynthBaseCasts : max(1, e.limit);
				if (smmDietSynthSpleenRoom >= 0) wantCasts = min(wantCasts, smmDietMaxSynthSpleenCasts(smmDietSynthSpleenRoom, smmDietSpleenCleanerCapacity(dietConsumables, to_float(e.effectValue), smmDietSynthFullRoom, smmDietSynthDrunkRoom)));
				if (rejectedCandy != "") smmDietSynthExcluded[rejectedCandy] = true;
				if (flippedA && flippedCapA < wantCasts) smmDietSynthExcluded[ca.name] = true;
				boolean repicked = false;
				if (smmDietSynthRepicks < kSmmDietMaxSynthRepicks) {
					smmDietSynthRepicks += 1;
					if (wantCasts > 0) {
						SmmDietSynthPair nextPair = smmDietFindSynthesisPair($effect[Synthesis: Greed], smmDietSynthExcluded, wantCasts, to_float(e.effectValue));
						if (nextPair.ok) {
							smmDietApplySynthPair(e, nextPair, wantCasts);
							print("Switched " + e.name + " to " + e.specialprice + " (" + smmDietFmt(e.price) + ")", "gray");
							repicked = true;
						}
					}
				}
				if (!repicked) remove dietConsumables[c];
				changed = true;
			} else {
				boolean switchedBetter = false;
				boolean removedSynth = false;
				int wantCasts = smmDietSynthBaseCasts > 0 ? smmDietSynthBaseCasts : max(1, e.limit);
				if (smmDietSynthSpleenRoom >= 0) wantCasts = min(wantCasts, smmDietMaxSynthSpleenCasts(smmDietSynthSpleenRoom, smmDietSpleenCleanerCapacity(dietConsumables, to_float(e.effectValue), smmDietSynthFullRoom, smmDietSynthDrunkRoom)));
				if (synthChanged) {
					boolean [string] scarceFlipped = smmDietScarceFlippedCandies(ca.name, flippedA, flippedCapA, cb.name, flippedB, flippedCapB, wantCasts);
					if (wantCasts > 0 && count(scarceFlipped) > 0 && restrictedCap > 0 && restrictedCap < wantCasts && smmDietSynthRepicks < kSmmDietMaxSynthRepicks) {
						boolean [string] altExcluded;
						foreach exName, exOn in smmDietSynthExcluded if (exOn) altExcluded[exName] = true;
						foreach scName in scarceFlipped altExcluded[scName] = true;
						SmmDietSynthPair altPair = smmDietFindSynthesisPair($effect[Synthesis: Greed], altExcluded, wantCasts, to_float(e.effectValue));
						int altCasts = altPair.limit > 0 ? min(wantCasts, altPair.limit) : wantCasts;
						if (altPair.ok && smmDietOwnedPairBetter(restrictedCap, e.price, altCasts, altPair.priceA + altPair.priceB, wantCasts, to_float(e.effectValue))) {
							smmDietSynthRepicks += 1;
							foreach scName in scarceFlipped smmDietSynthExcluded[scName] = true;
							smmDietApplySynthPair(e, altPair, wantCasts);
							print("Switched " + e.name + " to " + e.specialprice + " (" + smmDietFmt(e.price) + ") for higher total value than scarce owned candy", "gray");
							switchedBetter = true;
						}
					}
					changed = true;
				}
				if (!switchedBetter && (priceIncreased || e.price >= to_float(e.effectValue))) {
					int curCap = synthChanged ? restrictedCap : (e.limit > 0 ? min(wantCasts, e.limit) : wantCasts);
					boolean [string] liveExcluded;
					foreach exName, exOn in smmDietSynthExcluded if (exOn) liveExcluded[exName] = true;
					if (flippedA) liveExcluded[ca.name] = true;
					if (flippedB) liveExcluded[cb.name] = true;
					SmmDietSynthPair liveAlt = smmDietSynthRepicks < kSmmDietMaxSynthRepicks
						? smmDietBetterLiveSynthPair(ca, cb, curCap, e.price, wantCasts, to_float(e.effectValue), liveExcluded)
						: new SmmDietSynthPair();
					if (liveAlt.ok) {
						smmDietSynthRepicks += 1;
						if (flippedA) smmDietSynthExcluded[ca.name] = true;
						if (flippedB) smmDietSynthExcluded[cb.name] = true;
						smmDietApplySynthPair(e, liveAlt, wantCasts);
						print("Switched " + e.name + " to " + e.specialprice + " (" + smmDietFmt(e.price) + ") after live price increase", "gray");
						switchedBetter = true;
						changed = true;
					} else if (e.price >= to_float(e.effectValue)) {
						remove dietConsumables[c];
						removedSynth = true;
						changed = true;
					}
				}
				if (synthChanged && !switchedBetter && !removedSynth) {
					e.limit = restrictedCap;
					if (ca == cb ? e.synthOwnedA : (e.synthOwnedA && e.synthOwnedB)) e.owned = true;
				}
				if (!switchedBetter && !removedSynth) {
					smmDietSynthVerifiedPair = smmDietSynthPairKey(e);
					if (!e.synthOwnedA) {
						boolean syncedA = smmDietSyncCandyPrice(ca.name, e.synthPriceA);
					}
					if (ca != cb && !e.synthOwnedB) {
						boolean syncedB = smmDietSyncCandyPrice(cb.name, e.synthPriceB);
					}
				}
			}
			continue;
		}
		item it = to_item(e.name);
		SmmDietPrice live = smmDietPriceOf(it, true);
		string lost = smmDietLostPriceRule(live.ok, live.owned, e.price, smmDietIsDirectCashHelper(e.name),
			is_tradeable(it) && !(smmDietStoreOnly contains it), smmDietUsesOwnedSpares(e), live.limit);
		if (lost == "keep") continue;
		if (lost == "drop") {
			print("Not planning " + e.name + ": it was priced at " + smmDietFmt(e.price) + " from an earlier price, and nothing sells it now.", "orange");
			remove dietConsumables[c];
			changed = true;
			continue;
		}
		if (lost == "owned") {
			print("Not buying " + e.name + ": nothing sells it now; only the " + live.limit + " spare owned are used.", "orange");
			e.limit = e.limit != 0 ? min(e.limit, live.limit) : live.limit;
			e.price = max(e.price, live.price);  // an unlisted item is not cheaper than it was planned at
			e.owned = true;
			changed = true;
			continue;
		}
		if (smmDietAbs(live.price - e.price) > 0.02 * e.price) {
			print("Price of " + e.name + ": " + smmDietFmt(e.price) + " -> " + smmDietFmt(live.price), "gray");
			e.price = live.price;
			changed = true;
		}
		int npc = npc_price(it);
		if ((smmDietStoreOnly contains it) || !is_tradeable(it) || live.owned || (npc > 0 && npc <= live.price)) {
			if (!live.owned && !(smmDietStoreOnly contains it) && smmDietSyncCandyPrice(e.name, live.price)) syncedSynthPriceIncreased = true;
			continue;  // not a mall purchase
		}
		float average = smmDietAverageFor(it);
		int spare = smmDietUsesOwnedSpares(e) ? max(0, smmDietSpareCopies(it)) : 0;  // helpers are bought or left out
		string rule = smmDietAverageRule(it, live.price, average, spare);
		if (rule == "buy") {
			if (smmDietSyncCandyPrice(e.name, live.price)) syncedSynthPriceIncreased = true;
			continue;
		}
		print("Not buying " + e.name + ": the mall price is " + smmDietFmt(live.price) + (smmDietFixedCap(it) ? ", over its fixed cap of " + smmDietFmt(kSmmDietMilkCap) : ", verified average sale price " + smmDietFmt(floor(average)))
			+ (rule == "owned" ? "; only the " + spare + " spare owned are used" : ""), "orange");
		if (rule == "owned") {
			e.limit = e.limit != 0 ? min(e.limit, spare) : spare;
			e.price = average > 0 ? floor(average) : live.price;  // unknown sales must not make owned inputs free
			e.owned = true;
		} else {
			remove dietConsumables[c];
		}
		changed = true;
	}
	return changed;
}

boolean smmDietRefresh(string refreshFn, DietPlan plan) { return call boolean refreshFn(plan); }

// Cache-only validation callback: enforces smmDietAverageRule & smmPriceCap
// against cached Pricegun responses with zero live Pricegun requests.
boolean smmDietRefreshPlanPricesCacheOnly(DietPlan plan) {
	string prevTier = smmPricegunSetContext("cacheonly");
	try { return smmDietRefreshPlanPrices(plan); }
	finally { smmPricegunSetContext(prevTier); }
}

record SmmDietFit {
	DietPlan plan;
	float toBuy;
	boolean over;
	boolean ownedOnly;
};

// Reduce or remove buyable Synthesis: Greed casts before dropping to owned-only.
// Returns 1 when capped to a smaller count, 2 when removed completely, 0 otherwise.
int smmDietCapSynthToBudget(int [string] units, DietItem [int] consumables, string spareFn, float room) {
	float fullCost = smmDietPlanPurchaseCost(units, consumables, spareFn);
	int [int] keys;
	foreach c in consumables keys[count(keys)] = c;
	foreach k, c in keys {
		DietItem e = consumables[c];
		if (e.synthA == "" || e.owned) continue;
		int n = units[e.name];
		if (n <= 0) continue;
		int [string] probe;
		foreach p, v in units probe[p] = v;
		for (int cand = n - 1; cand >= 1; cand--) {
			probe[e.name] = cand;
			if (smmDietPlanPurchaseCost(probe, consumables, spareFn) <= room) {
				if (e.limit != cand) { e.limit = cand; return 1; }
				return 0;
			}
		}
		probe[e.name] = 0;
		if (smmDietPlanPurchaseCost(probe, consumables, spareFn) < fullCost) {
			remove consumables[c];
			return 2;
		}
	}
	return 0;
}

// Settles a plan: re-plans while the refresh reports changed prices (refreshFn
// "" for none), and while the plan's purchases cost more than room (the Meat
// left in the diet's budget; kSmmDietHuge for no limit). Over budget, each
// re-plan values an adventure kSmmDietBudgetStep lower, so the purchases that
// return least per Meat go first; settings.advValue is left at the value the
// final plan was made with. When there is no room at all, or the passes run
// out, the plan is made from owned copies only.
SmmDietFit smmDietFitPlan(DietPlan plan, DietSettings settings, boolean finish, float room, string refreshFn, string spareFn) {
	float fullValue = settings.advValue;
	float toBuy = 0;
	boolean ownedOnly = false;
	room = max(0.0, room);
	string ownedLiveFn = refreshFn != "" ? "smmDietLiveOwnedCandyPrice" : "";
	if (room <= 0.0 && smmDietPlanPurchaseCost(smmDietPlanUnits(plan), dietConsumables, spareFn) > 0.0) {
		smmDietRestrictToOwned(dietConsumables, spareFn, ownedLiveFn);
		settings.advValue = fullValue;
		ownedOnly = true;
		plan = smmDietPlanDay(settings, finish);
	}
	for (int pass = 0; ; pass++) {
		boolean changed = refreshFn != "" && !ownedOnly ? smmDietRefresh(refreshFn, plan) : false;
		int [string] units = smmDietPlanUnits(plan);
		if (smmDietResolveSharedOwnedShortage(units, dietConsumables, spareFn, ownedOnly, ownedLiveFn, pass < kSmmDietPlanPasses)) changed = true;
		if (smmDietResolveSharedStoreShortage(units, dietConsumables, spareFn)) changed = true;
		toBuy = smmDietPlanPurchaseCost(units, dietConsumables, spareFn);
		if (!changed && toBuy <= room) break;
		if (pass >= kSmmDietPlanPasses) {
			if (changed) {
				plan = smmDietPlanDay(settings, finish);
				units = smmDietPlanUnits(plan);
				boolean fixShared = smmDietResolveSharedOwnedShortage(units, dietConsumables, spareFn, ownedOnly, ownedLiveFn, false);
				if (smmDietResolveSharedStoreShortage(units, dietConsumables, spareFn)) fixShared = true;
				if (fixShared) {
					plan = smmDietPlanDay(settings, finish);
					units = smmDietPlanUnits(plan);
				}
			}
			if (refreshFn != "" && smmDietDropUnverifiedSynth(units, dietConsumables)) {
				plan = smmDietPlanDay(settings, finish);
				units = smmDietPlanUnits(plan);
				boolean fixShared2 = smmDietResolveSharedOwnedShortage(units, dietConsumables, spareFn, ownedOnly, ownedLiveFn, false);
				if (smmDietResolveSharedStoreShortage(units, dietConsumables, spareFn)) fixShared2 = true;
				if (fixShared2) {
					plan = smmDietPlanDay(settings, finish);
					units = smmDietPlanUnits(plan);
				}
			}
			toBuy = smmDietPlanPurchaseCost(units, dietConsumables, spareFn);
			boolean needOwnedFallback = !ownedOnly && toBuy > room;
			if (!needOwnedFallback && !ownedOnly && changed && refreshFn != "") {
				int beforeCons = count(dietConsumables);
				boolean droppedMore = smmDietRefresh(refreshFn, plan);
				toBuy = smmDietPlanPurchaseCost(units, dietConsumables, spareFn);
				boolean limitShrank = false;
				foreach c, e in dietConsumables if (e.limit > 0 && units[e.name] > e.limit) { limitShrank = true; break; }
				if (toBuy > room || (droppedMore && (count(dietConsumables) < beforeCons || limitShrank))) needOwnedFallback = true;
			}
			if (needOwnedFallback) {
				smmDietRestrictToOwned(dietConsumables, spareFn, ownedLiveFn);
				settings.advValue = fullValue;
				ownedOnly = true;
				plan = smmDietPlanDay(settings, finish);
				units = smmDietPlanUnits(plan);
				boolean fixShared3 = smmDietResolveSharedOwnedShortage(units, dietConsumables, spareFn, ownedOnly, ownedLiveFn, false);
				if (smmDietResolveSharedStoreShortage(units, dietConsumables, spareFn)) fixShared3 = true;
				if (fixShared3) {
					plan = smmDietPlanDay(settings, finish);
					units = smmDietPlanUnits(plan);
				}
				toBuy = smmDietPlanPurchaseCost(units, dietConsumables, spareFn);
			}
			break;
		}
		if (!changed) {
			int synthTrim = (room > 0 && pass >= kSmmDietPlanPasses / 2 && pass < kSmmDietPlanPasses - 1)
				? smmDietCapSynthToBudget(units, dietConsumables, spareFn, room) : 0;
			if (synthTrim > 0) {
				if (synthTrim == 2) settings.advValue = fullValue;
			} else if (room > 0 && pass < kSmmDietPlanPasses - 1) {
				settings.advValue *= kSmmDietBudgetStep;
			} else {
				smmDietRestrictToOwned(dietConsumables, spareFn, ownedLiveFn);
				settings.advValue = fullValue;
				ownedOnly = true;
			}
		}
		plan = smmDietPlanDay(settings, finish);
	}
	SmmDietFit fit = new SmmDietFit();
	fit.plan = plan;
	fit.toBuy = toBuy;
	fit.over = toBuy > room;
	fit.ownedOnly = ownedOnly;
	return fit;
}

// ---------------------------------------------------------------------------
// Printing

string smmDietNoteText(DietNote n) {
	if (n.type == "text") return n.text;
	if (n.type == "effect") return n.verb + " " + n.effect;
	return n.verb + " " + n.itemName;
}

string smmDietGearDescription(DietSettings settings) {
	string names = "";
	foreach i, g in settings.gear names += (names == "" ? "" : ", ") + g.name;
	if (settings.stooper) names += (names == "" ? "" : ", ") + "Stooper (familiar)";
	return names;
}

string smmDietPhaseTitle(int ph, DietSettings settings) {
	switch (ph) {
	case 1: return "Phase 1 -- now (execute): food, booze and spleen, with the cleaners; then adventure until these are spent";
	case 2: return "Phase 2 -- then (turngen): other turn generation; then adventure until these are spent";
	case 3:
		string gear = smmDietGearDescription(settings);
		return "Phase 3 -- end of day (finish): " + (gear != "" ? "wear " + gear + ", fill every organ to the new capacity (never over)" : "fill every organ (never over)");
	}
	return "Phase 4 -- overdrink one drink, the one worth most that fits under the cap; then take the organ gear off";
}

// The rollover budget and the stop point: how many adventures to stop at.
void smmDietPrintStopPoint(DietPlan plan, DietSettings settings, boolean finish) {
	int late = round(plan.late);
	int over = settings.overdrunkTurns;
	int top = floor(plan.late + plan.spread + kDietEpsilon);
	print("Rollover: about " + settings.rolloverGain + " (best adventure gear) + " + late + (top > late ? " (at most " + top + ")" : "")
		+ (finish ? " from the rest of the diet" : " from phases 3-4") + " + the adventures you hold at finish - "
		+ over + " good_night_adv spends overdrunk; at most " + kSmmDietCap + ".", "gray");
	string at = finish ? " You hold " + plan.held + "." : "";
	if (finish && settings.lastCall) {
		print("Last call: no sober adventure is spent before the finish; the nightcap below is the one worth most with what passes " + kSmmDietCap
			+ " spent overdrunk" + (settings.hasSink ? " on " + settings.sinkName : " (no sink: it lapses)") + "." + at, "blue");
		return;
	}
	int sunk = max(0, plan.overflow - plan.lapse);
	string lapseNote = plan.lapse > 0 ? " " + plan.lapse + " of them lapse: no sink takes them (the nightcap is drunk anyway, #542)." : "";
	if (plan.trimmed && plan.overflow > 0 && settings.hasSink && sunk > 0)
		print("Stop point: 0 adventures -- the whole nightcap passes " + kSmmDietCap + " even with none held, so spend them all; about "
			+ sunk + " adventures past it go to " + settings.sinkName + " overdrunk (" + smmDietFmt(settings.sinkValue)
			+ " meat each; good_night_adv)." + lapseNote + at, "blue");
	else if (plan.trimmed && plan.overflow > 0)
		print("Stop point: 0 adventures -- the whole nightcap passes " + kSmmDietCap + " even with none held, so spend them all." + lapseNote + at, "blue");
	else if (plan.trimmed)
		print("Stop point: 0 adventures -- the whole nightcap passes " + kSmmDietCap + " even with none held, so spend them all and finish with what fits (above)"
			+ (settings.hasSink ? "; spending more on " + settings.sinkName + " overdrunk (" + smmDietFmt(settings.sinkValue) + " meat each) isn't worth the rest."
				: "; nothing to spend more on overdrunk.") + at, "blue");
	else
		print("Stop point: stop adventuring with " + plan.stopAt + " adventures left, then " + (finish ? "finish" : "run: call diet.ash finish")
			+ "; good_night_adv then spends " + over + " of them overdrunk." + at, "blue");
	if (plan.effectHeld > 0)
		print("The stop point is " + plan.effectHeld + " lower than that sum: no turn is spent after finish, so Three Sheets to the Wind adds " + plan.effectHeld + " at rollover.", "gray");
}

// Flag Sweat Out Some Booze: what this run will cast, or why it isn't counted.
void smmDietPrintSweatFlag(DietSettings s, boolean allowSweat) {
	if (!s.sweatHave || s.sweatLeft == 0) return;
	int casts = s.sweatCasts;
	if (casts > 0) {
		print("Sweat Out Some Booze: casting it " + casts + "x first (" + (casts * kSmmDietSweatPerCast) + " of " + s.sweatAmount
			+ " sweat) for " + casts + " more drunkenness (counted above).", "blue");
		if (s.sweatLeft > casts) print("  " + (s.sweatLeft - casts) + " more casts left today.", "gray");
		return;
	}
	string why;
	if (!allowSweat) why = "not counted; pass sweat or run call diet.ash finish";
	else if (s.sweatReady == 0) why = "not enough sweat (" + s.sweatAmount + " of " + kSmmDietSweatPerCast + " per cast)";
	else if (my_inebriety() == 0) why = "no drunkenness to sweat out yet";
	else why = "you would still be over your liver limit";
	print("Sweat Out Some Booze: " + s.sweatLeft + " casts left today, " + s.sweatAmount + " sweat (" + kSmmDietSweatPerCast + " per cast) -- " + why + ".", "orange");
}

void smmDietPrintPlan(DietPlan plan, DietSettings settings, boolean finish) {
	int [int] o = settings.organs;
	int [int] base = settings.base;
	print((settings.fillBase ? "Base-organ diet for " : "Whole-day diet for ") + o[0] + " fullness, " + o[1] + " drunkenness, " + o[2] + " spleen (" + base[0] + "/" + base[1] + "/" + base[2]
		+ " without organ gear) at " + smmDietFmt(settings.advValue) + " meat/adventure", "blue");
	float totalTurns = 0;
	float cost = 0;
	float pvp = 0;
	float effects = 0;
	float [int] phaseTurns;
	for (int ph = 1; ph <= kSmmDietLastPhase; ph++) {
		string [int] lines;
		phaseTurns[ph] = 0;
		foreach i, r in plan.rows {
			int n = plan.parts[i, ph];
			if (n == 0) continue;
			string notes = "";
			foreach j, note in r.notes notes += (notes == "" ? "" : "; ") + smmDietNoteText(note);
			if (r.specialprice != "") notes += (notes == "" ? "" : "; ") + r.specialprice;
			DietItem it = smmDietRowSpec(r).item;
			if (it.effectName != "") {
				notes += (notes == "" ? "" : "; ") + smmDietFmt(it.effectTurns * n) + " adv of " + it.effectName + " worth " + smmDietFmt(it.effectValue * n) + " meat";
				effects += it.effectValue * n;
			}
			item rowIt = to_item(r.name);
			if (smmDietGrantsTextMangling(rowIt)) {
				effect mEff = effect_modifier(rowIt, "Effect");
				notes += (notes == "" ? "" : "; ") + (is_shruggable(mEff) ? "shrugs " : "clears ") + mEff;
			}
			float turns = r.turns * n / r.amount;
			lines[count(lines)] = n + "x " + r.name + " -- " + smmDietFmt(turns) + " adv, " + smmDietFmt(r.price * n / r.amount) + " meat" + (notes != "" ? " (" + notes + ")" : "");
			phaseTurns[ph] += turns;
		}
		if (count(lines) == 0) continue;
		print(smmDietPhaseTitle(ph, settings) + " (" + smmDietFmt(phaseTurns[ph]) + " adv):", "blue");
		foreach l, line in lines print("  " + line);
	}
	foreach j, r in plan.rows {
		int units = smmDietUnits(plan, j, 1);
		totalTurns += r.turns * units / r.amount;
		cost += r.price * units / r.amount;
		pvp += to_float(r.fights) * units / r.amount;
	}
	foreach name, n in plan.dropped
		if (n > 0) print("Leaving out " + n + "x " + name + ": the nightcap is trimmed to fit under " + kSmmDietCap + " at rollover.", "gray");
	if (!plan.hasOverdrink && settings.overdrinkCandidates)
		print("No overdrink: no single drink worth its price fits under " + kSmmDietCap + " at rollover.", "orange");
	print("Total: " + smmDietFmt(totalTurns) + " adventures" + (pvp != 0 ? " + " + smmDietFmt(pvp) + " PvP fights" : "") + " for " + smmDietFmt(cost)
		+ " meat; net value " + smmDietFmt(plan.value) + " meat" + (effects != 0 ? " (" + smmDietFmt(effects) + " of it from effects)" : ""), "green");
	if (finish) print("Everything left is consumed now, so all " + smmDietFmt(totalTurns) + " roll over to tomorrow.", "green");
	else print(smmDietFmt(phaseTurns[1] + phaseTurns[2]) + " adventures from phases 1-2 to use today; " + smmDietFmt(phaseTurns[3] + phaseTurns[4])
		+ " from phases 3-4 roll over to tomorrow.", "green");
	if (!settings.fillBase) smmDietPrintStopPoint(plan, settings, finish);
	if (o[1] > 0) print(settings.ode ? "Booze adventures assume Ode to Booze is active." : "Booze adventures leave out Ode to Booze: you don't have the skill.", "gray");
	smmDietPrintSweatFlag(settings, finish || settings.sweatAllow);
}

// ---------------------------------------------------------------------------
// Execution: buys and consumes a plan in a safe order.

float smmDietBudgetRoom = kSmmDietHuge;  // set by smmDietMain before a plan is carried out
int smmDietMeatAtStart;
boolean smmDietAutoYes;

// The Meat an execution may still pay: what was left of the budget when it
// started (fixed snapshot smmDietBudgetRoom), less what it has paid since
// (smmDietMeatAtStart - currentMeat). Note: this never re-reads _smm.diet.spent,
// so writing buyCost to _smm.diet.spent during Stage 2 never double-counts it.
float smmDietBudgetLeftFrom(float budgetRoom, int meatAtStart, int currentMeat) {
	return budgetRoom >= kSmmDietHuge ? kSmmDietHuge : budgetRoom - (meatAtStart - currentMeat);
}

float smmDietBudgetLeftNow() {
	return smmDietBudgetLeftFrom(smmDietBudgetRoom, smmDietMeatAtStart, my_meat());
}

void smmDietNoteSpend(string key, int paid) {
	if (paid > 0) set_property(key, to_string(smmDietPrefInt(key) + paid));
}

// helpers used right before the item they boost
boolean [string] smmDietUseBefore = $strings[Ol' Scratch's salad fork, fudge spork, Frosty's frosty mug, BGE shotglass, munchies pill, dieting pill, Mayoflex, Mayodiol, whet stone, mini kiwi aioli];

// How each helper is applied. KoLmafia types the fork and spork as food
// helpers and the mug and shotglass as drink helpers (data/items.txt); use()
// refuses them ("[¶5459] cannot be used."), which on 2026-12-09 and 12-10
// cost a bought fudge spork and stopped the whole diet. garbo eats them too.
string [string] kSmmDietHelperVerb = {
	"Ol' Scratch's salad fork": "eat", "fudge spork": "eat",
	"Frosty's frosty mug": "drink", "BGE shotglass": "drink"
};

string smmDietHelperVerb(string name) {
	return kSmmDietHelperVerb contains name ? kSmmDietHelperVerb[name] : "use";
}

boolean smmDietApplyHelper(string name) {
	item it = to_item(name);
	string verb = smmDietHelperVerb(name);
	if (verb == "eat") return eatsilent(1, it);
	if (verb == "drink") return drinksilent(1, it);
	return use(1, it);
}

float smmDietPlannedPrice(string name) {
	foreach c, e in dietConsumables {
		if (e.name == name) return e.price;
		if (e.synthA == name) return e.synthPriceA;
		if (e.synthB == name) return e.synthPriceB;
	}
	return 0;
}

// Meat that fetching missing more copies outside the mall will cost, where it
// can be known: a store's price, the sausage grinder's, the Mayo Clinic's.
// Anything else there is made from what is owned and costs no Meat; its inputs
// are checked against the Museum and valued by smmDietFallbackGuard.
float smmDietFallbackCost(string name, int missing, int npc) {
	if (npc > 0) return npc * missing;
	if (name == "magical sausage") return smmDietSausageCost(missing, smmDietPrefInt("_sausagesMade"), smmDietPrefInt("sausageGrinderUnits"));
	if (name == "Mayoflex" || name == "Mayodiol") return smmDietPlannedPrice(name) * missing;
	return 0;
}

// Classify non-mall fallback retrieval before calling native retrieve_item().
// Returns "npc", "sausage", "mayo", "owned-craft", or "" (refuse).
string smmDietFallbackMode(string name, int missing, int npc, float cost, float budgetLeft, boolean fenced, string craftMethod, int paidTurns, int cooks, int mixes, boolean knoll, int stills) {
	if (missing < 1) return "";
	if (cost > 0 && (fenced || !smmDietCanAfford(cost, budgetLeft))) return "";
	if (npc > 0) return "npc";
	if (name == "magical sausage") return "sausage";
	if (name == "Mayoflex" || name == "Mayodiol") return "mayo";
	return smmDailyOwnedCraftMethod(craftMethod, missing, paidTurns, cooks, mixes, knoll, stills) ? "owned-craft" : "";
}

// #437: the non-mall fallbacks use up owned inputs, and those are Museum stock
// like anything else (docs/collection-objective.md: crafting checks every
// ingredient). A craft goes ahead only when every direct ingredient is already
// owned in spare copies, so the native retrieval never has to reach into a
// deeper recipe nobody checked; grinding only from spare casings.
int smmDietInputSpare(string name) {
	item it = to_item(name);
	return it == $item[none] ? 0 : max(0, min(available_amount(it), smmMuseumSpareCopies(it)));
}

boolean smmDietCraftInputsSpare(int [item] ingredients, int missing, string spareFn) {
	if (missing < 1 || count(ingredients) == 0) return false;
	foreach ing, amount in ingredients {
		if (amount < 1 || missing > 1000000 / amount) return false;
		if (smmDietSpareOf(spareFn, ing.name) < amount * missing) return false;
	}
	return true;
}

// What the spare inputs could otherwise be sold for ("value" is per copy).
float smmDietCraftInputsValue(int [item] ingredients, int missing, float [item] value) {
	float total = 0;
	foreach ing, amount in ingredients total += amount * missing * max(0.0, value[ing]);
	return total;
}

// The fallback mode after the Museum check: "" (refuse) when an input is not
// spare, or when the spare inputs are worth more than the plan was going to
// pay for the missing copies (planned <= 0: no planned price to hold it to).
string smmDietFallbackGuard(string mode, boolean inputsSpare, float inputsValue, float planned, int missing) {
	if (mode != "owned-craft" && mode != "sausage") return mode;
	if (!inputsSpare) return "";
	if (mode == "owned-craft" && planned > 0 && inputsValue > planned * kSmmDietPriceSlack * missing) return "";
	return mode;
}

string smmDietFallbackGuardNow(string mode, string name, int missing) {
	if (mode == "sausage") {
		item casing = $item[magical sausage casing];
		int left = smmDietSausageDailyCapLeft();
		int owned = min(left, smmDietSpareCopies($item[magical sausage]));
		int usable = smmDietSausageCasingsUsable(available_amount(casing), smmDietInputSpare(casing.name), max(0, left - owned), smmMuseumProtectionTier(casing));
		return smmDietFallbackGuard(mode, usable >= missing, 0.0, 0.0, missing);
	}
	if (mode != "owned-craft") return mode;
	int [item] ingredients = get_ingredients(to_item(name));
	boolean spare = smmDietCraftInputsSpare(ingredients, missing, "smmDietInputSpare");
	float [item] value;
	if (spare) foreach ing in ingredients value[ing] = smmItemLiquidValue(ing);
	string guarded = smmDietFallbackGuard(mode, spare, smmDietCraftInputsValue(ingredients, missing, value), smmDietPlannedPrice(name), missing);
	if (guarded == "") print("Not making " + name + " from owned ingredients: " + (spare ? "they are worth more than buying it was planned to cost." : "the Museum still needs one of them, or it is not owned."), "orange");
	return guarded;
}

// KoLmafia models the Mayo Clinic as a Meat-currency coinmaster
// (MayoClinicRequest), so "mayo" must keep autoSatisfyWithCoinmasters enabled.
boolean smmDietFallbackAllowsCoinmasters(string mode) { return mode == "mayo"; }

// Retrieve already-owned copies with every automatic purchasing source fenced.
boolean smmDietOwnedRetrieve(int n, item it) {
	string [string] saved;
	foreach i, prop in split_string("autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|buyScript|autoBuyPriceLimit", "\\|")
		saved[prop] = get_property(prop);
	try {
		set_property("autoSatisfyWithMall", "false");
		set_property("autoSatisfyWithNPCs", "false");
		set_property("autoSatisfyWithCoinmasters", "false");
		set_property("buyScript", "");
		set_property("autoBuyPriceLimit", "-1");
		return retrieve_item(n, it);
	} finally {
		foreach prop, value in saved set_property(prop, value);
	}
}

// Make sure n of an item are in inventory, buying at most the slack over plan.
boolean smmDietAcquire(string name, int n, float plannedOverride) {
	item it = to_item(name);
	int totalBefore = smmDietTotalOwnedCopies(it);
	n += smmDietReservedCopies(it);  // Museum copies stay; eat spare or freshly bought ones
	int have = available_amount(it);
	if (have >= n) return smmDietOwnedRetrieve(n, it);
	if (it == $item[Cold One] || it == $item[spaghetti breakfast]) {
		boolean cast = smmRPUseSkill(1, it == $item[Cold One] ? $skill[Grab a Cold One] : $skill[Spaghetti Breakfast]);
		int gained = smmDietNewlyAcquiredCopies(totalBefore, smmDietTotalOwnedCopies(it));
		if (gained > 0) smmDietCreditSpareSnapshot(it, gained);
		return available_amount(it) >= n;
	}
	if (smmDietStoreOnly contains it) return (smmDietStorePrice contains it) ? smmDietStoreAcquire(it, n) : false; // #390 3.1: never the mall for a store-makeable row
	boolean fenced = smmDietPref("smm.daily.buyFence") != "";
	int npc = npc_price(it);
	if (!fenced && is_tradeable(it) && can_interact()) {
		// never above the price cap (average plus 10%), whatever the plan says
		float planned = plannedOverride > 0 ? plannedOverride : smmDietPlannedPrice(name);
		float avg = (npc > 0 && npc <= planned) ? npc.to_float() : smmDietAverageFor(it);
		int cap = smmDietBuyCap(it, planned, avg, smmDietBudgetLeftNow(), n - have);
		int meatBefore = my_meat();
		if (cap > 0) {
			int bought = buy(n - have, it, cap);
		} else if (planned > 0 && avg <= 0 && !smmDietFixedCap(it)) {
			print("Not buying " + name + ": unknown verified average sale price (Pricegun unavailable or unverified).", "orange");
		} else if (planned > 0) {
			print("Not buying " + name + ": the diet's budget for today has " + smmDietFmt(max(0.0, smmDietBudgetLeftNow())) + " meat left.", "orange");
		}
		smmDietNoteSpend("_smm.diet.bought", meatBefore - my_meat());
	}
	int missing = n - available_amount(it);
	string mode = smmDietFallbackMode(name, missing, npc, smmDietFallbackCost(name, missing, npc), smmDietBudgetLeftNow(), fenced,
		craft_type(it), creatable_turns(it, missing, false), free_cooks(), free_mixes(), knoll_available(), stills_available());
	mode = smmDietFallbackGuardNow(mode, name, missing);
	if (mode != "") {
		// Fence every automatic purchase source not explicitly modeled by mode.
		string [string] saved;
		foreach i, prop in split_string("autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|buyScript|autoBuyPriceLimit", "\\|")
			saved[prop] = get_property(prop);
		int meatThen = my_meat();
		try {
			set_property("autoSatisfyWithMall", "false");
			if (!smmDietFallbackAllowsCoinmasters(mode)) set_property("autoSatisfyWithCoinmasters", "false");
			set_property("buyScript", "");
			if (mode == "owned-craft" || mode == "sausage") {
				set_property("autoSatisfyWithNPCs", "false");
				set_property("autoBuyPriceLimit", "-1");
			} else if (mode == "npc") {
				set_property("autoBuyPriceLimit", to_string(npc));
			} else if (mode == "mayo") {
				set_property("autoSatisfyWithNPCs", "false");
				int mayoCap = ceil(smmDietPlannedPrice(name));
				if (mayoCap > 0) set_property("autoBuyPriceLimit", to_string(mayoCap));
			}
			if (mode == "sausage") { boolean ready = smmDailyReadyGrinder(); }
			boolean got = retrieve_item(n, it);
		} finally {
			foreach prop, value in saved set_property(prop, value);
		}
		if (npc > 0) smmDietNoteSpend("_smm.diet.bought", meatThen - my_meat());  // a store purchase is in the session log too
	}
	int gained = smmDietNewlyAcquiredCopies(totalBefore, smmDietTotalOwnedCopies(it));
	if (gained > 0) smmDietCreditSpareSnapshot(it, gained);
	return available_amount(it) >= n;
}

boolean smmDietAcquire(string name, int n) {
	return smmDietAcquire(name, n, 0.0);
}

// The order units are consumed in, by kind.
float smmDietOrderOf(DietRow row) {
	DietSpec spec = smmDietRowSpec(row);
	string type = spec.item.type;
	if (row.name == "milk of magnesium") return 0;
	if (type == "extender") return -1;                                            // used on demand
	if (spec.opts["wish_refined_palate"] || spec.opts["wish_salty_mouth"]) return -1;  // wished on demand
	if (row.name == "potion of the field gar") return -1;                         // used on demand
	if (type == "simple" || smmDietIsChocolate(row.name) || row.name == "Ancestral Recall") return 1;
	if (row.name == "spaghetti breakfast") return 2;
	if (type == "food") return (spec.hasSize && spec.size[0] >= smmDietGluttonyMinSize()) ? 2.5 : 3;
	if (type == "spleen") return 4;
	if (type == "booze" && !row.isNightcap) return row.mime ? 4.5 : 5;  // the shotglass takes the first 1-drunkenness drink
	if (row.name == "temporary X tattoos") return 6;
	if (row.isNightcap) return 7;
	return 1;
}

int [int] smmDietOrganState() { return dtoSize(my_fullness(), my_inebriety(), my_spleen_use()); }
int [int] smmDietOrganLimitsNow() { return dtoSize(fullness_limit(), inebriety_limit(), spleen_limit()); }

record SmmDietStep {
	DietRow row;
	float order;
	int stage;
	int seq;
};
string smmDietYetiDrink;
float smmDietYetiDrinkAdv;
boolean smmDietYetiDeferredToNightcap;
boolean smmDietYetiTargetTried;
boolean smmDietYetiEffectTried;

// Pure decision for Yeti preparation during smmDietConsumeUnit (#822):
// returns "target" (try adventures, then effect if early), "effect" (effect-only
// fallback when no target is pending/deferred), or "" (skip).
string smmDietYetiActionFrom(string type, boolean noBoost, int stage, boolean isNightcap, string name,
		string targetDrink, boolean deferredToNightcap, boolean targetTried, boolean effectTried,
		string activeYetiMode, int lookingCoolTurns, int adventuresNow) {
	if (type != "booze" || noBoost || activeYetiMode != "") return "";
	if (stage > 2 && !isNightcap) return "";
	if (targetDrink != "" && name == targetDrink) return targetTried ? "" : "target";
	// Never run effect-only fallback while a better drink is deferred to nightcap
	// or while a target drink in this run has not yet been attempted.
	if (deferredToNightcap || (targetDrink != "" && !targetTried)) return "";
	if (!isNightcap && stage <= 2 && !effectTried && lookingCoolTurns < 50 && adventuresNow >= 25) return "effect";
	return "";
}

// Base adventures Cooler Yeti doubles on a drink (base range midpoint, never Ode).
float smmDietYetiExtraAdv(DietSpec spec) {
	float base = (spec.item.advmin + spec.item.advmax) / 2.0;
	return base > 0.0 ? base : spec.adv;
}

string smmDietBestYetiDrink(SmmDietStep [int] steps, boolean includeNightcap) {
	string best; float value;
	foreach i, step in steps {
		DietSpec spec = smmDietRowSpec(step.row);
		if (step.stage > 2 && !(includeNightcap && step.row.isNightcap)) continue;
		if (spec.item.type != "booze" || spec.item.speakeasy > 0 || spec.item.noBoost) continue;
		float gain = smmDietYetiExtraAdv(spec);
		if (gain <= value) continue;
		best = step.row.name; value = gain;
	}
	return best;
}

float smmDietBestYetiDrinkAdv(SmmDietStep [int] steps, boolean includeNightcap) {
	float value;
	foreach i, step in steps {
		DietSpec spec = smmDietRowSpec(step.row);
		if (step.stage > 2 && !(includeNightcap && step.row.isNightcap)) continue;
		if (spec.item.type != "booze" || spec.item.speakeasy > 0 || spec.item.noBoost) continue;
		float gain = smmDietYetiExtraAdv(spec);
		if (gain > value) value = gain;
	}
	return value;
}

string smmDietBestYetiDrink(SmmDietStep [int] steps) { return smmDietBestYetiDrink(steps, false); }
float smmDietBestYetiDrinkAdv(SmmDietStep [int] steps) { return smmDietBestYetiDrinkAdv(steps, false); }

// Defer Cooler Yeti during early phases when today's planned nightcap yields strictly
// more doubled base adventures than any early drink (e.g. 40 adv nightcap vs 8 adv wine, #822).
boolean smmDietShouldDeferYetiToNightcap(boolean finish, float earlyAdv, float nightcapAdv) {
	return !finish && nightcapAdv > earlyAdv + 0.01;
}

// Which organ (0-2) this unit would overflow right now, or -1 if it fits.
int smmDietBlockingOrgan(SmmDietStep step) {
	DietSpec spec = smmDietRowSpec(step.row);
	if (!spec.hasSize || step.row.isNightcap) return -1;
	int [int] cur = smmDietOrganState();
	int [int] lim = smmDietOrganLimitsNow();
	int [int] add = smmDietUnitSize(step.row);
	for (int o = 0; o < 3; o++) if (add[o] > 0 && cur[o] + add[o] > lim[o]) return o;
	return -1;
}

// Pocket wishes the plan budgeted, per effect. The optimizer prices one wish
// per drink, but one wish lasts for all of them, so most of these go unused.
int [string] smmDietWishBudget;

int kSmmDietPocketWishChoice = 1267;

// KoL choice 1267 ("Rubbed it the Right Way") wish phrasing for an effect.
// Matches KoLmafia GenieCommand/GenieRequest: "to be " + effectName.
string smmDietPocketWishText(string effectName) {
	string trimmed = replace_string(effectName, "\t", " ");
	while (length(trimmed) > 0 && substring(trimmed, 0, 1) == " ") trimmed = substring(trimmed, 1);
	while (length(trimmed) > 0 && substring(trimmed, length(trimmed) - 1) == " ") trimmed = substring(trimmed, 0, length(trimmed) - 1);
	return trimmed == "" ? "" : "to be " + trimmed;
}

// Direct inv_use URL for pocket wish (9537). Avoids cli_execute("genie ..."),
// which consumes a genie bottle (9529) wish first whenever _genieWishesUsed < 3.
string smmDietPocketWishUseUrl() {
	return "inv_use.php?pwd&which=3&whichitem=" + to_int($item[pocket wish]);
}

// Choice 1267 submission URL for a pocket wish effect.
string smmDietPocketWishChoiceUrl(string effectName) {
	string wish = smmDietPocketWishText(effectName);
	if (wish == "") return "";
	return "choice.php?pwd&whichchoice=" + kSmmDietPocketWishChoice + "&option=1&wish=" + url_encode(wish);
}

// True when choice 1267's HTML confirms a pocket wish rather than the bottle.
boolean smmDietIsPocketWishChoicePage(string page) {
	return contains_text(page, "You are using a pocket wish!");
}

// Exit choice 1267 cleanly if it is still open so nothing leaves a stuck choice.
void smmDietLeavePocketWishChoice() {
	if (!handling_choice() || last_choice() != kSmmDietPocketWishChoice) return;
	if (available_choice_options() contains 2) run_choice(2);
	else visit_url("main.php", false);
}

// Use an owned pocket wish (9537) directly via choice 1267 so genie bottle
// wishes (_genieWishesUsed) and Display Case ponies are never touched.
boolean smmDietUsePocketWish(effect eff) {
	if (eff == $effect[none]) return false;
	if (have_effect(eff) > 0) return true;
	if (handling_choice()) return false;
	if (item_amount($item[pocket wish]) < 1) return false;
	string choiceUrl = smmDietPocketWishChoiceUrl(eff.name);
	if (choiceUrl == "") return false;
	string page = visit_url(smmDietPocketWishUseUrl(), true, false);
	if (!handling_choice() || last_choice() != kSmmDietPocketWishChoice) return have_effect(eff) > 0;
	if (!smmDietIsPocketWishChoicePage(page)) {
		smmDietLeavePocketWishChoice();
		return false;
	}
	visit_url(choiceUrl, true, true);
	smmDietLeavePocketWishChoice();
	return have_effect(eff) > 0;
}

boolean smmDietEnsureEffect(string effectName) {
	effect eff = to_effect(effectName);
	if (eff == $effect[none]) return false;
	if (have_effect(eff) > 0) return true;
	if (effectName == "Gar-ish") {
		if (!smmDietAcquire("potion of the field gar", 1)) return false;
		boolean used = use(1, $item[potion of the field gar]);
		if (used) smmDietConsumeSpareSnapshot($item[potion of the field gar], 1);
	} else if (smmDietWishBudget[effectName] > 0) {
		if (handling_choice()) return false;
		if (!smmDietAcquire("pocket wish", 1)) return false;
		boolean wished = smmDietUsePocketWish(eff);
		if (wished) smmDietConsumeSpareSnapshot($item[pocket wish], 1);
		smmDietWishBudget[effectName] -= 1;
	}
	return have_effect(eff) > 0;
}

int [string] smmDietResourceCosts(DietRow row) {
	int [string] costs;
	if (row.name==$item[magical sausage].name) costs=smmRPItemCosts($item[magical sausage]);
	int [int] size=smmDietUnitSize(row);
	string [int] pools={"organ.stomach","organ.liver","organ.spleen"};
	for o from 0 to 2 if (size[o]>0) costs[pools[o]]=size[o];
	return costs;
}

boolean smmDietResourcesReady(DietRow row,string owner,SmmRPResource [string] resources,SmmRPReservation [int] reservations) {
	// Any nightcap makes held liver capacity unusable, even a zero-size one.
	if (row.isNightcap && smmRPReservedForOthers("organ.liver",owner,reservations)>0) return false;
	return smmRPAllowedUses(1,smmDietResourceCosts(row),owner,resources,reservations)>0;
}

boolean smmDietResourcesReady(DietRow row) {
	return smmDietResourcesReady(row,smmRPOwner(),smmRPLiveResources(),smmRPReservations());
}

// Helpers whose effect changes the organ space the item takes.
boolean smmDietHelperChangesCapacity(string helper) {
	return helper == "Mayodiol" || helper == "dieting pill";
}

// A helper the plan can do without: one that only adds adventures. Without
// it the food or drink is still consumed, with a warning (#438). A helper that
// changes the organ space the item takes stops the unit as before.
boolean smmDietHelperOptional(string helper) { return !smmDietHelperChangesCapacity(helper); }

// Special Seasoning (#436): the game uses one from inventory with every food
// eaten, whether or not the plan asked for it. When the plan did not buy one
// for this food, every copy in inventory goes to the closet first, so no copy
// kept for the Museum is eaten and no adventure the stop point did not count is
// added. smmDietExecute puts them back afterwards.
int smmDietSeasoningFenced;  // copies this run moved to the closet
boolean smmDietSeasoningTestMode; int smmDietSeasoningTestInv; int smmDietSeasoningTestCloset; boolean smmDietSeasoningTestStuck;
int smmDietSeasoningInv() { return smmDietSeasoningTestMode ? smmDietSeasoningTestInv : item_amount($item[Special Seasoning]); }
int smmDietSeasoningCloset() { return smmDietSeasoningTestMode ? smmDietSeasoningTestCloset : closet_amount($item[Special Seasoning]); }
boolean smmDietSeasoningMove(int n, boolean toCloset) {
	if (smmDietSeasoningTestMode) {
		if (smmDietSeasoningTestStuck) return false;
		smmDietSeasoningTestInv += toCloset ? -n : n; smmDietSeasoningTestCloset += toCloset ? n : -n;
		return true;
	}
	return toCloset ? put_closet(n, $item[Special Seasoning]) : take_closet(n, $item[Special Seasoning]);
}

// How many copies to closet before a unit is consumed: all of them when it is
// eaten and the plan has no seasoning for it, none otherwise.
int smmDietSeasoningToFence(boolean eaten, boolean seasoningPlanned, int inInventory) {
	return (eaten && !seasoningPlanned) ? max(0, inInventory) : 0;
}

// "" when no unplanned copy is left in inventory; else why the food is not
// eaten (smmDietSkippable: that food is skipped and the rest of the diet goes on).
string smmDietFenceSeasoning(boolean eaten, boolean seasoningPlanned) {
	int n = smmDietSeasoningToFence(eaten, seasoningPlanned, smmDietSeasoningInv());
	if (n <= 0) return "";
	int before = smmDietSeasoningInv();
	boolean moved = smmDietSeasoningMove(n, true);
	smmDietSeasoningFenced += max(0, before - smmDietSeasoningInv());
	return smmDietSeasoningInv() > 0 ? "cannot closet Special Seasoning the plan does not use" : "";
}

void smmDietRestoreSeasoning() {
	int n = min(smmDietSeasoningFenced, smmDietSeasoningCloset());
	smmDietSeasoningFenced = 0;
	if (n > 0) { boolean back = smmDietSeasoningMove(n, false); }
}

// #817: remove active text-mangling effects (such as Just the Best Anapests)
// after diet consumption so combat regex parsing never breaks in later tasks.
boolean smmDietAnapestsTestMode;
int [effect] smmDietAnapestsTestTurns;
boolean [effect] smmDietAnapestsTestShruggable;
boolean [effect] smmDietAnapestsTestHasShruggable;
boolean smmDietAnapestsTestEncounter;
boolean smmDietAnapestsTestDryRun;
int smmDietAnapestsTestInv;
int smmDietAnapestsTestAvail;
int smmDietAnapestsTestSpare;
boolean smmDietAnapestsTestProtectedCureAll;
boolean smmDietAnapestsTestFenced;
boolean smmDietAnapestsTestCanInteract;
float smmDietAnapestsTestAvg;
int smmDietAnapestsTestMall;
float smmDietAnapestsTestBudgetLeft;
int smmDietAnapestsTestMeat;
boolean smmDietAnapestsTestBuyFail;
boolean smmDietAnapestsTestUneffectFail;
int smmDietAnapestsTestUneffectCalls;
int smmDietAnapestsTestRetrieveCalls;
int smmDietAnapestsTestBuyCalls;
int smmDietAnapestsTestLastBuyCap;
int smmDietAnapestsTestBoughtSpend;

int smmDietAnapestsBuyCap(float average, float budgetLeft) {
	if (average <= 0.0) return 0;
	int cap = smmPriceCap(average);
	if (budgetLeft < kSmmDietHuge) cap = min(cap, floor(budgetLeft));
	return max(0, cap);
}

string smmDietAnapestsClearAction(int activeTurns, boolean inEncounter, boolean dryRun, boolean removable, boolean shruggable,
		int invSgeea, int availSgeea, int spareSgeea, boolean protectedCureAll, boolean fenced, boolean canInteract,
		float avgSgeea, int mallSgeea, float budgetLeft, int meatNow) {
	if (activeTurns <= 0) return "none";
	if (inEncounter) return "encounter";
	if (dryRun) return "dry_run";
	if (!removable || activeTurns >= 2147483647) return "unremovable";
	if (shruggable) return "shrug";
	if (protectedCureAll) return "cure_all_protected";
	if (invSgeea > 0 && spareSgeea > 0) return "owned";
	if (availSgeea > 0 && spareSgeea > 0) return "retrieve";
	if (fenced) return "fenced";
	if (!canInteract) return "cannot_buy";
	if (avgSgeea <= 0.0) return "unverified";
	int priceCap = smmPriceCap(avgSgeea);
	if (mallSgeea <= 0 || mallSgeea > priceCap) return "over_cap";
	int buyCap = smmDietAnapestsBuyCap(avgSgeea, budgetLeft);
	if (buyCap < mallSgeea || meatNow < mallSgeea) return "over_budget";
	return "buy";
}

string smmDietUneffectCommand(effect eff) {
	return eff == $effect[none] ? "" : "uneffect [" + to_int(eff) + "]";
}

boolean smmDietUneffectFenced(effect eff) {
	string cmd = smmDietUneffectCommand(eff);
	if (cmd == "") return false;
	if (smmDietAnapestsTestMode) {
		smmDietAnapestsTestUneffectCalls += 1;
		if (smmDietAnapestsTestUneffectFail) return false;
		boolean sh = (smmDietAnapestsTestHasShruggable contains eff) ? smmDietAnapestsTestShruggable[eff] : is_shruggable(eff);
		if (!sh) {
			if (smmDietAnapestsTestInv <= 0) return false;
			smmDietAnapestsTestInv -= 1;
			smmDietAnapestsTestAvail = max(0, smmDietAnapestsTestAvail - 1);
			smmDietAnapestsTestSpare = max(0, smmDietAnapestsTestSpare - 1);
		}
		smmDietAnapestsTestTurns[eff] = 0;
		return true;
	}
	string [string] saved;
	foreach i, prop in split_string("autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|autoSatisfyWithStash|autoSatisfyWithStorage|autoSatisfyWithCloset|autoSatisfyWithShop|buyScript|autoBuyPriceLimit", "\\|")
		saved[prop] = get_property(prop);
	try {
		set_property("autoSatisfyWithMall", "false");
		set_property("autoSatisfyWithNPCs", "false");
		set_property("autoSatisfyWithCoinmasters", "false");
		set_property("autoSatisfyWithStash", "false");
		set_property("autoSatisfyWithStorage", "false");
		set_property("autoSatisfyWithCloset", "false");
		set_property("autoSatisfyWithShop", "false");
		set_property("buyScript", "");
		set_property("autoBuyPriceLimit", "-1");
		return cli_execute(cmd);
	} finally {
		foreach prop, value in saved set_property(prop, value);
	}
}

string smmDietClearTextManglingEffect(effect eff) {
	if (eff == $effect[none]) return "";
	item sgeea = $item[soft green echo eyedrop antidote];
	int activeTurns = smmDietAnapestsTestMode ? (smmDietAnapestsTestTurns contains eff ? smmDietAnapestsTestTurns[eff] : 0) : have_effect(eff);
	if (activeTurns <= 0) return "";
	boolean inEncounter = smmDietAnapestsTestMode ? smmDietAnapestsTestEncounter : (current_round() > 0 || handling_choice());
	boolean dryRun = smmDietAnapestsTestMode ? smmDietAnapestsTestDryRun : (smmDietPrefBool("smm.daily.dryRun") || smmDietPrefBool("smm.spend.dryRun"));
	boolean removable = is_removable(eff);
	boolean shruggable = (smmDietAnapestsTestMode && (smmDietAnapestsTestHasShruggable contains eff)) ? smmDietAnapestsTestShruggable[eff] : is_shruggable(eff);
	int invSgeea = smmDietAnapestsTestMode ? smmDietAnapestsTestInv : item_amount(sgeea);
	int availSgeea = smmDietAnapestsTestMode ? smmDietAnapestsTestAvail : available_amount(sgeea);
	int spareSgeea = smmDietAnapestsTestMode ? smmDietAnapestsTestSpare : smmDietSpareCopies(sgeea);
	boolean protectedCureAll = smmDietAnapestsTestMode ? smmDietAnapestsTestProtectedCureAll : (item_amount($item[ancient cure-all]) > 0 && smmMuseumSpareCopies($item[ancient cure-all]) <= 0);
	boolean fenced = smmDietAnapestsTestMode ? smmDietAnapestsTestFenced : (smmDietPref("smm.daily.buyFence") != "");
	boolean canInteract = smmDietAnapestsTestMode ? smmDietAnapestsTestCanInteract : can_interact();
	boolean needQuote = !inEncounter && !dryRun && removable && activeTurns < 2147483647 && !shruggable && !protectedCureAll && !(availSgeea > 0 && spareSgeea > 0) && !fenced && canInteract;
	float avgSgeea = needQuote ? (smmDietAnapestsTestMode ? smmDietAnapestsTestAvg : smmDietAverageFor(sgeea)) : 0.0;
	int mallSgeea = needQuote ? (smmDietAnapestsTestMode ? smmDietAnapestsTestMall : mall_price(sgeea)) : 0;
	float budgetLeft = smmDietAnapestsTestMode ? smmDietAnapestsTestBudgetLeft : smmDietBudgetLeftNow();
	int meatNow = smmDietAnapestsTestMode ? smmDietAnapestsTestMeat : my_meat();
	string action = smmDietAnapestsClearAction(activeTurns, inEncounter, dryRun, removable, shruggable,
		invSgeea, availSgeea, spareSgeea, protectedCureAll, fenced, canInteract, avgSgeea, mallSgeea, budgetLeft, meatNow);
	string reason = action;
	if (action == "shrug") {
		boolean ok = smmDietUneffectFenced(eff);
		reason = ok ? "" : "uneffect_failed";
	} else if (action == "owned") {
		int invBefore = smmDietAnapestsTestMode ? smmDietAnapestsTestInv : item_amount(sgeea);
		boolean ok = smmDietUneffectFenced(eff);
		if (!smmDietAnapestsTestMode) smmDietConsumeSpareSnapshot(sgeea, max(0, invBefore - item_amount(sgeea)));
		reason = ok ? "" : "uneffect_failed";
	} else if (action == "retrieve") {
		boolean retrieved;
		if (smmDietAnapestsTestMode) {
			smmDietAnapestsTestRetrieveCalls += 1;
			if (smmDietAnapestsTestAvail > 0 && smmDietAnapestsTestSpare > 0) {
				smmDietAnapestsTestInv += 1;
				retrieved = true;
			}
		} else {
			retrieved = smmDietOwnedRetrieve(1 + smmDietReservedCopies(sgeea), sgeea) && item_amount(sgeea) > 0;
		}
		if (retrieved) {
			int invBefore = smmDietAnapestsTestMode ? smmDietAnapestsTestInv : item_amount(sgeea);
			boolean ok = smmDietUneffectFenced(eff);
			if (!smmDietAnapestsTestMode) smmDietConsumeSpareSnapshot(sgeea, max(0, invBefore - item_amount(sgeea)));
			reason = ok ? "" : "uneffect_failed";
		} else {
			reason = "retrieve_failed";
		}
	} else if (action == "buy") {
		int cap = min(smmDietAnapestsBuyCap(avgSgeea, budgetLeft), meatNow);
		boolean gotCopy = false;
		if (smmDietAnapestsTestMode) {
			smmDietAnapestsTestBuyCalls += 1;
			smmDietAnapestsTestLastBuyCap = cap;
			if (!smmDietAnapestsTestBuyFail && cap >= mallSgeea && mallSgeea > 0 && smmDietAnapestsTestMeat >= mallSgeea) {
				smmDietAnapestsTestMeat -= mallSgeea;
				smmDietAnapestsTestBoughtSpend += mallSgeea;
				smmDietAnapestsTestInv += 1;
				smmDietAnapestsTestAvail += 1;
				smmDietAnapestsTestSpare += 1;
				gotCopy = true;
			}
		} else {
			int preRes = smmDietReservedCopies(sgeea);
			int totalBefore = smmDietTotalOwnedCopies(sgeea);
			int meatBefore = my_meat();
			int bought = buy(1, sgeea, cap);
			int paid = max(0, meatBefore - my_meat());
			smmDietNoteSpend("_smm.diet.bought", paid);
			int gained = smmDietNewlyAcquiredCopies(totalBefore, smmDietTotalOwnedCopies(sgeea));
			if (gained > 0) {
				smmDietRecordMuseumPreReserve(sgeea, preRes);
				smmDietCreditSpareSnapshot(sgeea, gained);
				smmDietAdjustPersistedFreshCredit(sgeea, gained);
			}
			gotCopy = bought > 0 && gained > 0 && item_amount(sgeea) > 0;
		}
		if (gotCopy) {
			int invBefore = smmDietAnapestsTestMode ? smmDietAnapestsTestInv : item_amount(sgeea);
			boolean ok = smmDietUneffectFenced(eff);
			if (!smmDietAnapestsTestMode) smmDietConsumeSpareSnapshot(sgeea, max(0, invBefore - item_amount(sgeea)));
			reason = ok ? "" : "uneffect_failed";
		} else {
			reason = "buy_failed";
		}
	}
	int afterTurns = smmDietAnapestsTestMode ? (smmDietAnapestsTestTurns contains eff ? smmDietAnapestsTestTurns[eff] : 0) : have_effect(eff);
	if (afterTurns > 0) {
		if (reason == "") reason = "still_active";
		print("Diet warning: " + eff + " is still active (" + reason + "); combat text parsing may fail.", "orange");
		return reason;
	}
	return "";
}

void smmDietClearTextMangling() {
	boolean [effect] targets;
	if (smmDietAnapestsTestMode) {
		foreach eff, turns in smmDietAnapestsTestTurns
			if (turns > 0 && smmDietAltersPageText(eff)) targets[eff] = true;
	} else {
		if (have_effect($effect[Just the Best Anapests]) > 0) targets[$effect[Just the Best Anapests]] = true;
		foreach eff, turns in my_effects()
			if (turns > 0 && smmDietAltersPageText(eff)) targets[eff] = true;
	}
	foreach eff in targets {
		string unused = smmDietClearTextManglingEffect(eff);
	}
}

int smmDietSynthUnreserved(int availableNow, int origReserved) { return max(0, availableNow - max(0, origReserved)); }
boolean smmDietSynthCandyReady(int invCount, int unreservedCount, int need) { return need > 0 && invCount >= need && unreservedCount >= need; }
int smmDietSynthPullAmount(int invCount, int unreservedCount, int need) { return (need <= 0 || unreservedCount < need || invCount >= need) ? 0 : need - invCount; }

boolean smmDietEnsureSynthCandyInInventory(item it, int need, int origReserved) {
	int unreserved = smmDietSynthUnreserved(available_amount(it), origReserved);
	int pull = smmDietSynthPullAmount(item_amount(it), unreserved, need);
	if (pull > 0 && closet_amount(it) > 0) {
		boolean tookCloset = take_closet(min(pull, closet_amount(it)), it);
		unreserved = smmDietSynthUnreserved(available_amount(it), origReserved);
		pull = smmDietSynthPullAmount(item_amount(it), unreserved, need);
	}
	if (pull > 0 && can_interact() && storage_amount(it) > 0) {
		boolean tookStorage = take_storage(min(pull, storage_amount(it)), it);
		unreserved = smmDietSynthUnreserved(available_amount(it), origReserved);
	}
	return smmDietSynthCandyReady(item_amount(it), unreserved, need);
}

boolean smmDietStillsuitSetFamItem(familiar fam, item it) {
	if (smmDietStillsuitTestMode) {
		if (it == $item[none]) {
			smmDietStillsuitTestUnequipCalls += 1;
			if (smmDietStillsuitTestUnequipFail) return false;
			if (smmDietStillsuitFamItemNow(fam) == $item[tiny stillsuit]) {
				smmDietStillsuitTestFamEquip[fam] = $item[none];
				smmDietStillsuitTestInv += 1;
			}
			return true;
		}
		smmDietStillsuitTestRestoreCalls += 1;
		if (smmDietStillsuitTestRestoreFail) return false;
		if (it == $item[tiny stillsuit] && smmDietStillsuitTestInv > 0) {
			smmDietStillsuitTestInv -= 1;
			smmDietStillsuitTestFamEquip[fam] = it;
			return true;
		}
		return false;
	}
	return equip(fam, it);
}

boolean smmDietStillsuitExecDrink() {
	if (smmDietStillsuitTestMode) {
		smmDietStillsuitTestDrinkCalls += 1;
		if (smmDietStillsuitTestDrinkFail) return false;
		if (!smmDietStillsuitReadyFrom(smmDietStillsuitTestInv, smmDietStillsuitTestEq) || smmDietStillsuitTestSweat < 10) return false;
		smmDietStillsuitTestInebriety += 1;
		smmDietStillsuitTestSweat = 0;
		return true;
	}
	return cli_execute("drink stillsuit distillate");
}

// KoLmafia's StillSuitRequest.canMake() requires tiny stillsuit in inventory or
// equipped on the active familiar. When an inactive terrarium familiar holds it,
// unequip it directly to inventory via equip(holder, $item[none]) without
// changing my_familiar(), drink distillate, and restore it in finally (#807).
string smmDietDrinkStillsuitDistillate(string [int] log) {
	if (smmDietStillsuitSweatNow() < 10) return "stillsuit distillate not ready";
	int invNow = smmDietStillsuitInvNow();
	int eqNow = smmDietStillsuitEqNow();
	familiar activeFam = smmDietStillsuitActiveFamNow();
	familiar holder = smmDietStillsuitHolderFrom(invNow, eqNow, activeFam, smmDietStillsuitFamEquipNow());
	if (!smmDietStillsuitReadyFrom(invNow, eqNow) && holder == $familiar[none])
		return "stillsuit distillate not ready";
	boolean attemptedUnequip = false;
	try {
		if (holder != $familiar[none]) {
			attemptedUnequip = true;
			boolean took = smmDietStillsuitSetFamItem(holder, $item[none]);
			if (!smmDietStillsuitReadyFrom(smmDietStillsuitInvNow(), smmDietStillsuitEqNow()))
				return "cannot unequip tiny stillsuit from " + holder;
		}
		int drunkBefore = smmDietStillsuitInebrietyNow();
		boolean drunk = smmDietStillsuitExecDrink();
		return (drunk && smmDietStillsuitInebrietyNow() > drunkBefore) ? "" : "stillsuit distillate failed";
	} finally {
		if (attemptedUnequip && holder != $familiar[none] && smmDietStillsuitInvNow() > invNow) {
			if (holder == smmDietStillsuitActiveFamNow() || smmDietStillsuitFamItemNow(holder) != $item[none]) {
				log[count(log)] = "warning: skipped restoring tiny stillsuit to " + holder + " (familiar state changed)";
			} else {
				boolean putBack = smmDietStillsuitSetFamItem(holder, $item[tiny stillsuit]);
				if (!putBack || smmDietStillsuitFamItemNow(holder) != $item[tiny stillsuit])
					log[count(log)] = "warning: could not restore tiny stillsuit to " + holder;
			}
		}
	}
}

string smmDietConsumeUnit(SmmDietStep step, string [int] log) {
	DietRow row = step.row;
	if (!smmDietResourcesReady(row)) return "organ capacity reserved for another task: " + row.name;
	DietSpec spec = smmDietRowSpec(row);
	string name = row.name;
	item [int] deferredHelpers;
	boolean seasoningPlanned = false;
	foreach i, n in row.notes {
		if (n.type == "effect") {
			if (!smmDietEnsureEffect(n.effect)) log[count(log)] = "warning: no " + n.effect + " for " + name + " (fewer adventures)";
		} else if (n.type == "item" && n.verb == "wearing") {
			item gear = to_item(n.itemName);
			if (!have_equipped(gear)) {
				// the pinky ring goes in the accessory slot the capacity gear left free
				boolean worn = gear == $item[mafia pinky ring] ? equip(smmDietRingSlot(), gear) : equip(gear);
			}
		} else if (n.type == "item" && n.exclude) {
			item helperItem = to_item(n.itemName);
			// #436: copies closeted for an earlier unseasoned food come back first,
			// so a seasoned food uses one of them instead of buying another
			if (helperItem == $item[Special Seasoning]) smmDietRestoreSeasoning();
			if (!smmDietAcquire(n.itemName, 1)) {
				// #438: a helper that only adds adventures is not worth losing the
				// food or drink (and the organ space) it was planned with.
				if (!smmDietHelperOptional(n.itemName)) return "cannot get " + n.itemName;
				log[count(log)] = "warning: cannot get helper " + n.itemName + "; consuming " + name + " without it (fewer adventures)";
				continue;
			}
			if (helperItem == $item[Special Seasoning]) seasoningPlanned = true;
			if (smmDietUseBefore contains n.itemName) {
				// A helper that only adds adventures can fail without harm: warn and
				// still consume the item. One that changes organ capacity (Mayodiol
				// moves a fullness to drunkenness) cannot: the row's size was planned
				// with it, so stop as before.
				if (smmDietApplyHelper(n.itemName)) {
					smmDietConsumeSpareSnapshot(helperItem, 1);
				} else {
					if (smmDietHelperChangesCapacity(n.itemName)) return "helper failed: " + n.itemName;
					log[count(log)] = "warning: helper " + n.itemName + " failed; consuming " + name + " without it (fewer adventures)";
				}
			} else {
				deferredHelpers[count(deferredHelpers)] = helperItem;
			}
		}
	}

	if (!smmDietResourcesReady(row)) return "organ capacity changed during helper preparation for " + name;
	if (name == kSmmDietStillsuitName) {
		return smmDietDrinkStillsuitDistillate(log);
	}
	if (name == "Ancestral Recall") {
		if (!smmDietAcquire("blue mana", 1)) return "cannot get blue mana";
		boolean cast = smmRPUseSkill(1, $skill[Ancestral Recall]);
		if (cast) smmDietConsumeSpareSnapshot($item[blue mana], 1);
		return cast ? "" : "Ancestral Recall failed";
	}
	if (name == kSmmDietSynthGreedName && spec.item.synthA != "") {
		item ca = to_item(spec.item.synthA);
		item cb = to_item(spec.item.synthB);
		if (ca == $item[none] || cb == $item[none] || sweet_synthesis_result(ca, cb) != $effect[Synthesis: Greed])
			return "invalid Sweet Synthesis pair for " + name;
		int needA = ca == cb ? 2 : 1;
		int needB = ca == cb ? 2 : 1;
		int spareBeforeA = smmDietSpareCopies(ca);
		int reservedA = smmDietReservedCopies(ca);
		if (spec.item.owned || spec.item.synthOwnedA) {
			if (spareBeforeA < needA || !smmDietOwnedRetrieve(needA + reservedA, ca)) return "cannot get " + ca.name;
		} else if (!smmDietAcquire(ca.name, needA, spec.item.synthPriceA)) return "cannot get " + ca.name;
		if (!smmDietEnsureSynthCandyInInventory(ca, needA, reservedA)) return "cannot get " + ca.name;
		if (ca != cb) {
			int spareBeforeB = smmDietSpareCopies(cb);
			int reservedB = smmDietReservedCopies(cb);
			if (spec.item.owned || spec.item.synthOwnedB) {
				if (spareBeforeB < needB || !smmDietOwnedRetrieve(needB + reservedB, cb)) return "cannot get " + cb.name;
			} else if (!smmDietAcquire(cb.name, needB, spec.item.synthPriceB)) return "cannot get " + cb.name;
			if (!smmDietEnsureSynthCandyInInventory(cb, needB, reservedB)) return "cannot get " + cb.name;
		}
		if (!smmDietResourcesReady(row)) return "organ capacity changed while acquiring " + name;
		int durBefore = have_effect($effect[Synthesis: Greed]);
		int spleenBefore = my_spleen_use();
		string [string] saved;
		foreach i, prop in split_string("autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|autoSatisfyWithStash|autoSatisfyWithStorage|autoSatisfyWithCloset|autoSatisfyWithShop", "\\|")
			saved[prop] = get_property(prop);
		boolean cast;
		try {
			foreach prop in saved set_property(prop, "false");
			cast = sweet_synthesis(1, ca, cb);
		} finally {
			foreach prop, value in saved set_property(prop, value);
		}
		boolean ok = cast && have_effect($effect[Synthesis: Greed]) >= durBefore + 30 && my_spleen_use() == spleenBefore + 1;
		if (ok) {
			smmDietConsumeSpareSnapshot(ca, needA);
			if (ca != cb) smmDietConsumeSpareSnapshot(cb, needB);
			smmDietNoteSpend("_smm.diet.synthGreedCasts", 1);
		}
		return ok ? "" : "Sweet Synthesis: Greed failed";
	}
	item it = to_item(name);
	if (spec.item.speakeasy > 0) {
		if (!smmDietCanAfford(spec.item.speakeasy, smmDietBudgetLeftNow())) return "no Meat left in the diet's budget for " + name;
		boolean drunk = cli_execute("drinksilent 1 [" + to_int(it) + "]");
		return drunk ? "" : "speakeasy drink failed";
	}
	if (!smmDietAcquire(name, 1)) return "cannot get " + name;
	if (!smmDietResourcesReady(row)) return "organ capacity changed while acquiring " + name;
	string type = spec.item.type;
	string yetiAction = smmDietYetiActionFrom(type, spec.item.noBoost, step.stage, row.isNightcap, name,
		smmDietYetiDrink, smmDietYetiDeferredToNightcap, smmDietYetiTargetTried, smmDietYetiEffectTried,
		get_property("coolerYetiMode"), have_effect($effect[Looking Cool]), my_adventures());
	if (yetiAction == "target") {
		smmDietYetiTargetTried = true;
		SmmYetiPlan yetiPlan = smmYetiSupply(smmDietYetiDrinkAdv);
		boolean prepared;
		if (yetiPlan.admitAdventures) prepared = smmYetiPrepare("adventures");
		if (!prepared && !row.isNightcap && yetiPlan.admitEffect && have_effect($effect[Looking Cool]) < 50 && my_adventures() >= 25)
			prepared = smmYetiPrepare("effect");
	} else if (yetiAction == "effect") {
		smmDietYetiEffectTried = true;
		SmmYetiPlan yetiPlan = smmYetiSupply(smmYetiDefaultDrinkAdv());
		if (yetiPlan.admitEffect) smmYetiPrepare("effect");
	}
	if (!smmDietResourcesReady(row)) return "organ capacity changed during Yeti preparation for "+name;
	string seasoningErr = smmDietFenceSeasoning(!row.isNightcap && (type == "food" || spec.item.eat), seasoningPlanned);
	if (seasoningErr != "") return seasoningErr;
	boolean ok;
	if (row.isNightcap) ok = overdrink(1, it);
	else if (type == "food") {
		ok = eatsilent(1, it);
		if (ok && spec.hasSize && spec.size[0] >= smmDietGluttonyMinSize() && smmDietGluttonyAvailableNow())
			set_property(kSmmDietGluttonyUsedKey, smmGameDate());
	}
	else if (type == "booze") ok = drinksilent(1, it);
	else if (type == "spleen") ok = chew(1, it);
	else if (spec.item.eat) ok = eatsilent(1, it);  // magical sausage: food with no fullness
	else ok = use(1, it);
	if (ok) {
		smmDietConsumeSpareSnapshot(it, 1);
		foreach idx, dh in deferredHelpers smmDietConsumeSpareSnapshot(dh, 1);
	}
	return ok ? "" : "consuming " + name + " failed";
}

// True if cleaning by size now would be partly wasted (organ not used enough).
boolean smmDietWastesCleaning(int [int] size, int skipOrgan) {
	int [int] cur = smmDietOrganState();
	for (int o = 0; o < 3; o++) if (o != skipOrgan && size[o] < 0 && cur[o] < -size[o]) return true;
	return false;
}

record SmmDietExtender {
	DietRow row;
	int left;
};

int smmDietOrgansTouched(int [int] s) {
	int n = 0;
	for (int o = 0; o < 3; o++) if (s[o] < 0) n += 1;
	return n;
}

// Use one extender that frees space in the given organ. Single-organ ones go
// first, so two-organ ones (spice melange) aren't spent while the other organ
// is still empty.
boolean smmDietUseExtenderFor(int organ, SmmDietExtender [int] extenders, boolean allowWaste) {
	for (int touched = 1; touched <= 3; touched++) {
		foreach i, e in extenders {
			int [int] s = smmDietRowSpec(e.row).size;
			if (e.left <= 0 || s[organ] >= 0 || smmDietOrgansTouched(s) != touched) continue;
			if (!allowWaste && smmDietWastesCleaning(s, organ)) continue;
			if (e.row.name == kSmmDietAug16Name) {
				if (my_fullness() < 1) continue;
				int fullBefore = my_fullness();
				boolean cast = smmRPUseSkill(1, $skill[Aug. 16th: Roller Coaster Day!]);
				if (!cast || my_fullness() >= fullBefore) return false;
				e.left -= 1;
				return true;
			}
			item extItem = to_item(e.row.name);
			if (!smmDietAcquire(e.row.name, 1)) return false;
			boolean used = use(1, extItem);
			if (!used) return false;
			smmDietConsumeSpareSnapshot(extItem, 1);
			e.left -= 1;
			return true;
		}
	}
	return false;
}

// Cast enough Ode to Booze for the booze among these steps.
void smmDietCastOde(SmmDietStep [int] steps) {
	int drunk = 0;
	foreach i, st in steps {
		DietSpec spec = smmDietRowSpec(st.row);
		if (spec.item.type == "booze" && !spec.item.noBoost && spec.hasSize) drunk += max(0, spec.size[1]);
	}
	if (drunk == 0) return;
	if (!have_skill($skill[The Ode to Booze])) {
		print("You don't have The Ode to Booze; booze will give about " + drunk + " fewer adventures.", "orange");
		return;
	}
	for (int tries = 0; tries < 6 && have_effect($effect[Ode to Booze]) < drunk; tries++) {
		boolean cast = smmRPUseSkill(1, $skill[The Ode to Booze]);
		if (!cast) break;
	}
	if (have_effect($effect[Ode to Booze]) < drunk)
		print("Only " + have_effect($effect[Ode to Booze]) + " turns of Ode to Booze for " + drunk + " drunkenness (song slots full?).", "orange");
}

record SmmDietRun {
	string error;
	SmmDietStep [int] left;
};

void smmDietSortSteps(SmmDietStep [int] steps) {
	sort steps by value.order * 1000000 + value.seq;
}

// A unit that cannot be bought (no listing at the cap) is skipped rather than
// stopping the diet. On 2026-12-06 one Sacramento wine could not be got; the
// finish stopped before the nightcap, and the overdrunk turns and good_night
// were skipped with it. Only the nightcap itself still stops the run.
boolean smmDietSkippable(string err, boolean nightcap) {
	return !nightcap && (err.starts_with("cannot get ") || err.starts_with("cannot closet "));
}
int smmDietSkipped;

// Skipped drinks can leave enough liver free that the nightcap no longer
// overdrinks; smmdaily's overdrunk tasks and good_night then still wait. Report
// that as a stop instead of "Diet done" (Codex review on PR #205).
string smmDietUnderdrunkProblem(boolean finish, int skipped, int drunk, int limit) {
	if (!finish || skipped < 1 || drunk > limit) return "";
	return "skipped items left " + drunk + " of " + limit + " drunkenness after the nightcap, so you are not overdrunk; drink to overdrunk by hand, then run good_night_adv";
}

// Consume steps in a safe order. Multiple passes: units that don't fit yet
// (food waiting on a cleaning booze), and cleaning items whose organ isn't
// full enough yet, are retried later. The overdrink waits until everything
// else is in, so organs are filled to capacity first and only that one drink
// goes over. Waste is allowed only when a pass makes no other progress.
// Units that never fit are an error only when strict.
SmmDietRun smmDietRunSteps(SmmDietStep [int] steps, SmmDietExtender [int] extenders, string [int] log, boolean strict) {
	SmmDietStep [int] pending;
	foreach i, st in steps pending[count(pending)] = st;
	boolean allowWaste = false;
	string error = "";
	boolean odeDone = false;
	while (count(pending) > 0 && error == "") {
		SmmDietStep [int] next;
		boolean progress = false;
		int n = count(pending);
		for (int s = 0; s < n && error == ""; s++) {
			SmmDietStep step = pending[s];
			if (!smmDietResourcesReady(step.row)) { error="organ capacity reserved for another task: "+step.row.name; break; }
			if (step.row.isNightcap) {
				boolean othersLeft = count(next) > 0;
				for (int t = s + 1; t < n; t++) if (!pending[t].row.isNightcap) othersLeft = true;
				if (othersLeft) { next[count(next)] = step; continue; }
				if (my_inebriety() < inebriety_limit())
					log[count(log)] = "note: overdrinking at " + my_inebriety() + " of " + inebriety_limit() + " drunkenness (liver not full)";
			}
			if (((smmDietRowSpec(step.row).item.type == "booze" && !smmDietRowSpec(step.row).item.noBoost) || step.order >= 5) && !odeDone) {
				smmDietCastOde(steps);
				odeDone = true;
			}
			int organ = smmDietBlockingOrgan(step);
			while (organ >= 0 && smmDietUseExtenderFor(organ, extenders, allowWaste)) organ = smmDietBlockingOrgan(step);
			if (organ >= 0) { next[count(next)] = step; continue; }
			DietSpec spec = smmDietRowSpec(step.row);
			if (spec.hasSize && !allowWaste && smmDietWastesCleaning(spec.size, -1) && (count(next) > 0 || s < n - 1)) {
				next[count(next)] = step;
				continue;
			}
			string err = smmDietConsumeUnit(step, log);
			if (err != "" && smmDietSkippable(err, step.row.isNightcap)) {
				smmDietSkipped += 1;
				log[count(log)] = "warning: skipped " + step.row.name + " (" + err + "); the rest of the diet goes on";
				progress = true;
			} else if (err != "") error = err;
			else progress = true;
		}
		if (progress) allowWaste = false;
		else if (!allowWaste && count(next) > 0) allowWaste = true;
		else if (count(next) > 0 && error == "") {
			if (!strict) {
				SmmDietRun r = new SmmDietRun();
				r.left = next;
				return r;
			}
			int [int] st = smmDietOrganState();
			int [int] lim = smmDietOrganLimitsNow();
			error = "can't fit " + next[0].row.name + " (organs " + st[0] + "/" + st[1] + "/" + st[2] + " of " + lim[0] + "/" + lim[1] + "/" + lim[2] + ")";
		}
		pending = next;
	}
	SmmDietRun r = new SmmDietRun();
	r.error = error;
	r.left = pending;
	return r;
}

// Phase 3 setup: put on the organ-capacity gear and take out the Stooper.
void smmDietWearLateGear(DietSettings settings, string [int] log) {
	foreach g, gear in settings.gear {
		slot sl = to_slot(gear.slot);
		if (equipped_item(sl).name == gear.name) continue;
		boolean worn = equip(sl, to_item(gear.name));
		if (!worn) log[count(log)] = "warning: couldn't wear " + gear.name + "; plan may not fit";
	}
	if (settings.stooper && my_familiar() != $familiar[Stooper]) {
		boolean out = use_familiar($familiar[Stooper]);
		if (!out) log[count(log)] = "warning: couldn't take out the Stooper; plan may not fit";
	}
}

// Keep temporary capacity gear / Stooper equipped whenever gear transition has
// started or the same-day capacity lock is active without verified overdrink.
boolean smmDietShouldKeepCapacityGear(boolean wore, boolean lockActive, boolean actuallyOverdrunk) {
	return (wore || lockActive) && !actuallyOverdrunk;
}

record SmmDietStage2Result { string error; int recordedSpent; boolean readyToConsume; item shortItem; };
string smmDietStage2TestBuyFn; string smmDietStage2TestStoreBuyFn; int smmDietStage2TestMeat;
int [item] smmDietStage2TestTotal; int [item] smmDietStage2TestInv; int [item] smmDietStage2TestAvail;
int [item] smmDietStage2TestReserved; float [item] smmDietStage2TestAvg; int [item] smmDietStage2TestMall;
int smmDietStage2TestSpLeft; boolean smmDietStage2TestSpAccess;
string [string] smmDietStage2TestProps; boolean smmDietStage2TestInterrupted;

string smmDietS2Prop(string k) { return smmDietStage2TestMode ? smmDietStage2TestProps[k] : get_property(k); }
void smmDietS2SetProp(string k, string v) { if (smmDietStage2TestMode) smmDietStage2TestProps[k] = v; else set_property(k, v); }
int smmDietS2MeatNow() { return smmDietStage2TestMode ? smmDietStage2TestMeat : my_meat(); }
int smmDietS2TotalOwned(item it) { return smmDietStage2TestMode ? smmDietStage2TestTotal[it] : smmDietTotalOwnedCopies(it); }
int smmDietS2Inv(item it) { return smmDietStage2TestMode ? smmDietStage2TestInv[it] : item_amount(it); }
int smmDietS2Avail(item it) { return smmDietStage2TestMode ? smmDietStage2TestAvail[it] : available_amount(it); }
int smmDietS2Reserved(item it) { return smmDietStage2TestMode ? smmDietStage2TestReserved[it] : smmDietReservedCopies(it); }
float smmDietS2Avg(item it) { return smmDietStage2TestMode ? smmDietStage2TestAvg[it] : smmDietAverageFor(it); }
int smmDietS2Mall(item it) { return smmDietStage2TestMode ? smmDietStage2TestMall[it] : mall_price(it); }
int smmDietS2Npc(item it) { return smmDietStage2TestMode ? smmDietStage2TestNpc[it] : npc_price(it); }
int smmDietS2FreshCredit(string ep, item it) { return !smmDietStage2TestMode ? smmDietPersistedFreshCreditOf(it) : smmDietParseEpochIntMap(smmDietS2Prop(kSmmDietFreshCreditsKey), ep)[it.to_int()]; }
void smmDietS2SetFreshCredit(string ep, item it, int qty) {
	if (!smmDietStage2TestMode) { smmDietSetPersistedFreshCredit(it, qty); return; }
	int [int] c = smmDietParseEpochIntMap(smmDietS2Prop(kSmmDietFreshCreditsKey), ep);
	if (qty > 0) c[it.to_int()] = qty; else remove c[it.to_int()];
	smmDietS2SetProp(kSmmDietFreshCreditsKey, smmDietFormatEpochIntMap(ep, c));
}
void smmDietS2NoteSpend(string k, int paid) { if (paid <= 0) return; if (smmDietStage2TestMode) smmDietS2SetProp(k, to_string(smmDietS2Prop(k).to_int() + paid)); else smmDietNoteSpend(k, paid); }
int smmDietS2Buy(int qty, item it, int cap) { return !smmDietStage2TestMode ? buy(qty, it, cap) : call int smmDietStage2TestBuyFn(qty, it, cap); }
int smmDietS2StoreBuy(item it,int q){return !smmDietStage2TestMode?smmDietStoreBuyRaw(it,q,true):(smmDietStage2TestStoreBuyFn!=""?call int smmDietStage2TestStoreBuyFn(it,q):0);}
boolean smmDietStage2AcquireStoreOne(item it,int q,string ep,SmmDietStage2Result res){
int pR=smmDietS2Reserved(it);if (!smmDietStage2TestMode) smmDietRecordMuseumPreReserve(it,pR);
int bT=smmDietS2TotalOwned(it);int bI=smmDietS2Inv(it);int pC=smmDietS2FreshCredit(ep,it);
int pS=smmDietS2Prop("_smm.diet.spent").to_int();int pB=smmDietS2Prop("_smm.diet.bought").to_int();
string pk=ep+"|"+it.to_int()+"|"+bT+"|"+q+"|"+pC+"|"+smmDietS2MeatNow()+"|"+pS+"|"+pB+"|0";
smmDietS2SetProp(kSmmDietPendingBuyKey,pk);int m=smmDietS2StoreBuy(it,q);
if (smmDietStage2TestMode&&smmDietStage2TestInterrupted){res.error="interrupted:"+it.name;return false;}
int aT=smmDietS2TotalOwned(it);SmmDietPendingReconcile rec=smmDietReconcilePendingBuyState(pk,ep,aT,smmDietS2MeatNow(),pC,pS,pB);
if (rec.error!=""){res.error=rec.error+":"+it.name;return false;}
int g=smmDietNewlyAcquiredCopies(bT,aT);if (g>0){smmDietCreditSpareSnapshot(it,g);smmDietS2SetFreshCredit(ep,it,rec.targetCredit);}
smmDietS2SetProp(kSmmDietPendingBuyKey,"");
if (m<q||g<q||smmDietS2Inv(it)<bI+q||smmDietS2Avail(it)<q+pR){res.error="store_acquire_failed:"+it.name;return false;}
return true;
}

boolean smmDietStage2AcquireOne(item it, int reqQty, int cap, string epoch, SmmDietStage2Result res) {
	int preRes = smmDietS2Reserved(it);
	if (!smmDietStage2TestMode) smmDietRecordMuseumPreReserve(it, preRes);
	int beforeTotal = smmDietS2TotalOwned(it);
	int beforeInv = smmDietS2Inv(it);
	int prevCredit = smmDietS2FreshCredit(epoch, it);
	int prevSpent = smmDietS2Prop("_smm.diet.spent").to_int();
	int prevBought = smmDietS2Prop("_smm.diet.bought").to_int();
	int meatBefore = smmDietS2MeatNow();
	string pRec = epoch + "|" + it.to_int() + "|" + beforeTotal + "|" + reqQty + "|" + prevCredit + "|" + meatBefore + "|" + prevSpent + "|" + prevBought + "|" + cap;
	smmDietS2SetProp(kSmmDietPendingBuyKey, pRec);
	int bought = smmDietS2Buy(reqQty, it, cap);
	if (smmDietStage2TestMode && smmDietStage2TestInterrupted) { res.error = "interrupted:" + it.name; return false; }
	int afterTotal = smmDietS2TotalOwned(it);
	int afterMeat = smmDietS2MeatNow();
	SmmDietPendingReconcile rec = smmDietReconcilePendingBuyState(pRec, epoch, afterTotal, afterMeat, prevCredit, prevSpent, prevBought);
	if (rec.error != "") { res.error = rec.error + ":" + it.name; return false; }
	int buyCost = max(0, meatBefore - afterMeat);
	smmDietS2NoteSpend("_smm.diet.bought", buyCost);
	// smmDietBudgetLeftNow() subtracts (smmDietMeatAtStart - my_meat()) from fixed smmDietBudgetRoom
	// (never re-reading _smm.diet.spent); finally subtracts recordedSpent so _smm.diet.spent is written once.
	smmDietS2NoteSpend("_smm.diet.spent", buyCost);
	res.recordedSpent += buyCost;
	int gained = smmDietNewlyAcquiredCopies(beforeTotal, afterTotal);
	if (gained > 0) {
		smmDietCreditSpareSnapshot(it, gained);
		smmDietS2SetFreshCredit(epoch, it, rec.targetCredit);
	}
	smmDietS2SetProp(kSmmDietPendingBuyKey, "");
	if (bought < reqQty || gained < reqQty || smmDietS2Inv(it) < beforeInv + reqQty || smmDietS2Avail(it) < reqQty + preRes) {
		res.error = "preflight_acquire_failed:" + it.name;
		res.shortItem = it;  // #435: the caller plans again without it
		return false;
	}
	return true;
}

// #435: a finish that could not buy an item in full fails closed (nothing is
// consumed), records the item in _smm.diet.shortItems and plans again. The new
// plan uses only the copies of it that are owned, so one short mall listing no
// longer fails every rerun with the nightcap undrunk.
string kSmmDietShortKey = "_smm.diet.shortItems";
int kSmmDietShortReplans = 3;    // most new plans one finish makes after short buys
boolean smmDietReplanShort;      // set by smmDietExecute: plan again, an item was newly recorded short

void smmDietLoadShort(string epoch) {
	clear(smmDietShort);
	foreach id, on in smmDietParseEpochIntMap(smmDietS2Prop(kSmmDietShortKey), epoch) {
		item it = to_item(id);
		if (on > 0 && it != $item[none]) smmDietShort[it] = true;
	}
}

// True when the item is newly recorded, so that a rerun always makes progress.
boolean smmDietNoteShort(item it, string epoch) {
	if (it == $item[none] || epoch == "") return false;
	int [int] m = smmDietParseEpochIntMap(smmDietS2Prop(kSmmDietShortKey), epoch);
	boolean added = !(m contains it.to_int()) || m[it.to_int()] <= 0;
	m[it.to_int()] = 1;
	smmDietS2SetProp(kSmmDietShortKey, smmDietFormatEpochIntMap(epoch, m));
	smmDietShort[it] = true;
	remove smmDietPriceCache[it];
	return added;
}

boolean smmDietShouldReplanShort(boolean newlyShort, int replansDone) {
	return newlyShort && replansDone < kSmmDietShortReplans;
}

// Stage 2 atomic acquisition preflight for finish: verify owned spares and
// acquire full needBuy/needNpc BEFORE Sweat, Stooper, capacity gear, or Phase 1-3 consumption.
// Populates caller-owned res in place so res.recordedSpent stays accurate on mid-buy abort.
SmmDietStage2Result smmDietStage2Preflight(DietPlan plan, DietSettings settings, string epoch, boolean fenced, string spareFn, SmmDietStage2Result res) {
	smmDietStage2TestInterrupted = false;
	string ownedErr = smmDietVerifyOwnedSpares(plan, settings, kSmmDietLastPhase, spareFn);
	if (ownedErr != "") { res.error = ownedErr; return res; }
	// Snapshot both purchase maps before buying so mall buys never mask shared NPC needs.
	int [item] needBuy = smmDietTerminalNeedBuy(plan, kSmmDietLastPhase, spareFn);
	int [item] needNpc = smmDietTerminalNeedNpc(plan, kSmmDietLastPhase, spareFn);
	foreach it, reqQty in needBuy {
		if (reqQty <= 0) continue;
		if (fenced) { res.error = "buy_fence_active:" + it.name; return res; }
		if (smmDietStoreOnly contains it) { // #390 3.1: A Demonic Store with spare gems, never the mall
			if (!(smmDietStorePrice contains it)) { res.error = "store_unavailable:" + it.name; return res; }
			if (!smmDietStage2AcquireStoreOne(it, reqQty, epoch, res)) return res;
			continue;
		}
		float avg = smmDietS2Avg(it);
		float planned = smmDietPlannedPrice(it.name);
		if (planned <= 0) planned = smmDietS2Mall(it).to_float();
		int cap = smmDietBuyCap(it, planned, avg, smmDietBudgetLeftFrom(smmDietBudgetRoom, smmDietMeatAtStart, smmDietS2MeatNow()), reqQty);
		if (cap <= 0) { res.error = (avg <= 0 && !smmDietFixedCap(it) ? "unverified_price:" : "budget_exhausted:") + it.name; return res; }
		if (!smmDietStage2AcquireOne(it, reqQty, cap, epoch, res)) return res;
	}
	foreach it, reqQty in needNpc {
		if (reqQty <= 0) continue;
		if (fenced) { res.error = "buy_fence_active:" + it.name; return res; }
		int npc = smmDietS2Npc(it);
		if (npc <= 0) { res.error = "no_npc_price:" + it.name; return res; }
		string cashErr = smmDietVerifyCashAndBudget(to_float(reqQty * npc), to_float(smmDietS2MeatNow()), smmDietBudgetLeftFrom(smmDietBudgetRoom, smmDietMeatAtStart, smmDietS2MeatNow()));
		if (cashErr != "") { res.error = cashErr + ":" + it.name; return res; }
		if (!smmDietStage2AcquireOne(it, reqQty, npc, epoch, res)) return res;
	}
	float directCash = smmDietTerminalDirectCashCost(plan, kSmmDietLastPhase, spareFn);
	if (fenced && directCash > 0.0) { res.error = "buy_fence_active:direct_cash"; return res; }
	float budgetLeft = smmDietBudgetLeftFrom(smmDietBudgetRoom, smmDietMeatAtStart, smmDietS2MeatNow());
	string directErr = smmDietVerifyCashAndBudget(directCash, to_float(smmDietS2MeatNow()), budgetLeft);
	if (directErr != "") { res.error = directErr; return res; }
	int spLeft = smmDietStage2TestMode ? smmDietStage2TestSpLeft : max(0, 3 - get_property("_speakeasyDrinksDrunk").to_int());
	boolean spAccess = smmDietStage2TestMode ? smmDietStage2TestSpAccess : (get_clan_lounge() contains $item[Clan speakeasy]);
	if (fenced && smmDietVerifySpeakeasyFrom(plan, kSmmDietLastPhase, 0, true, kSmmDietHuge) == "speakeasy_limit") { res.error = "buy_fence_active:speakeasy"; return res; }
	string spErr = smmDietVerifySpeakeasyFrom(plan, kSmmDietLastPhase, spLeft, spAccess, smmDietSpeakeasyCashRoom(to_float(smmDietS2MeatNow()), budgetLeft, directCash));
	if (spErr != "") { res.error = spErr; return res; }
	res.readyToConsume = true;
	return res;
}

SmmDietStage2Result smmDietStage2Preflight(DietPlan plan, DietSettings settings, string epoch, boolean fenced, string spareFn) {
	return smmDietStage2Preflight(plan, settings, epoch, fenced, spareFn, new SmmDietStage2Result());
}

// Carry out phases 1 to lastPhase (1 execute, 2 turngen, 4 finish), with anything earlier left over.
void smmDietExecute(DietPlan plan, DietSettings settings, int lastPhase) {
	boolean finish = lastPhase == kSmmDietLastPhase;
	SmmDietStep [int] steps;
	SmmDietExtender [int] extenders;
	float cost = 0;
	clear(smmDietWishBudget);
	int seq = 0;
	foreach r, row in plan.rows {
		int n = 0;
		for (int ph = 1; ph <= lastPhase; ph++) n += plan.parts[r, ph];
		if (n == 0) continue;
		cost += row.price * n / row.amount;
		DietSpec spec = smmDietRowSpec(row);
		if (spec.opts["wish_salty_mouth"]) smmDietWishBudget["Salty Mouth"] += n;
		if (spec.opts["wish_refined_palate"]) smmDietWishBudget["Refined Palate"] += n;
		float order = smmDietOrderOf(row);
		if (order < 0) {
			if (spec.item.type == "extender") {
				SmmDietExtender e = new SmmDietExtender();
				e.row = row;
				e.left = n;
				extenders[count(extenders)] = e;
			}
			continue;
		}
		for (int ph = 1; ph <= lastPhase; ph++) {
			for (int k = 0; k < plan.parts[r, ph]; k++) {
				SmmDietStep st = new SmmDietStep();
				st.row = row;
				st.order = order;
				st.stage = ph;
				st.seq = seq;
				seq += 1;
				steps[count(steps)] = st;
			}
		}
	}
	smmDietSortSteps(steps);
	smmDietYetiTargetTried = false;
	smmDietYetiEffectTried = false;
	smmDietYetiDeferredToNightcap = false;
	float plannedNightcapYetiAdv = 0.0;
	foreach r, row in plan.rows {
		if (!row.isNightcap || plan.parts[r, 4] <= 0) continue;
		DietSpec nSpec = smmDietRowSpec(row);
		if (nSpec.item.type == "booze" && nSpec.item.speakeasy == 0 && !nSpec.item.noBoost)
			plannedNightcapYetiAdv = max(plannedNightcapYetiAdv, smmDietYetiExtraAdv(nSpec));
	}
	float bestYetiAdv = smmDietBestYetiDrinkAdv(steps, finish);
	if (smmDietShouldDeferYetiToNightcap(finish, bestYetiAdv, plannedNightcapYetiAdv)) {
		smmDietYetiDeferredToNightcap = true;
		smmDietYetiDrink = "";
		smmDietYetiDrinkAdv = 0.0;
	} else {
		smmDietYetiDrink = smmDietBestYetiDrink(steps, finish);
		smmDietYetiDrinkAdv = bestYetiAdv;
	}
	// early: phases 1-2 (organs' normal space, no gear); late: phases 3-4
	SmmDietStep [int] early;
	SmmDietStep [int] late;
	foreach i, st in steps {
		if (st.stage <= 2) early[count(early)] = st;
		else late[count(late)] = st;
	}
	string nextRun = lastPhase == 1 ? "call diet.ash turngen" : "call diet.ash finish";
	if (count(steps) == 0 && count(extenders) == 0) {
		if (finish) {
			print("Nothing worth consuming.", "blue");
			smmDietEmitFinishStatus("failed:nothing_to_consume");
		} else {
			print("Nothing to consume in phase" + (lastPhase == 1 ? " 1" : "s 1-2") + ". Once your adventures are spent, run: " + nextRun, "blue");
			smmDietEmitRunStatus("ok");
		}
		return;
	}
	string what = finish ? "the rest of today's diet" : (lastPhase == 1 ? "phase 1 of the diet" : "phases 1-2 of the diet");
	int sweatCasts = settings.sweatCasts;
	if (sweatCasts > 0) what = "Cast Sweat Out Some Booze " + sweatCasts + "x, then buy and consume " + what;
	else what = "Buy and consume " + what;
	string question = what + " (about " + smmDietFmt(cost) + " meat)?";
	if (smmDietAutoYes) print(question + " Yes (the yes option).", "blue");
	else if (!smmConfirm(question, false)) {
		print("Diet not executed.", "blue");
		if (finish) smmDietEmitFinishStatus("failed:declined");
		else smmDietEmitRunStatus("failed:declined");
		return;
	}

	int startMeat = my_meat();
	SmmDietStage2Result stage2 = new SmmDietStage2Result();
	int startAdv = my_adventures();
	smmDietMeatAtStart = startMeat;
	string [int] log;
	string error = "";
	SmmDietStep [int] left;
	boolean wore = false;
	boolean lateDone = false;
	boolean actuallyOverdrunk = false;
	boolean didConsume = false;
	familiar fam = my_familiar();
	boolean checkpoint = cli_execute("checkpoint");
	smmDietSkipped = 0;
	smmDietSeasoningFenced = 0;
	try {
		if (finish) {
			smmDietStage2Preflight(plan, settings, smmDietEpochNow(), smmDietPref("smm.daily.buyFence") != "", "smmDietSpareLive", stage2);
			if (!stage2.readyToConsume) error = stage2.error != "" ? stage2.error : "preflight_failed";
			if (!stage2.readyToConsume && stage2.shortItem != $item[none] && smmDietNoteShort(stage2.shortItem, smmDietEpochNow())) {
				smmDietReplanShort = true;
				log[count(log)] = "warning: could not buy every " + stage2.shortItem.name + " the plan needs; nothing was consumed, and the day is planned again without buying it";
			}
		}
		if (error == "") {
			didConsume = true;
			if (sweatCasts > 0) smmDietCastSweatOutBooze(sweatCasts, log);
			SmmDietRun run = smmDietRunSteps(early, extenders, log, false);
			error = run.error;
			left = run.left;
		}
		if (finish && error == "") {
			// Organs are filled to the gear's capacity (never over), then the
			// overdrink; arm both the cleanup guard and persistent capacity lock
			// BEFORE equipping temporary capacity gear / Stooper and clear ONLY
			// after verified actual overdrink.
			wore = true;
			set_property(kSmmDietCapacityLockKey, smmDietEpochNow());
			smmDietWearLateGear(settings, log);
			SmmDietStep [int] rest;
			foreach i, st in left rest[count(rest)] = st;
			foreach i, st in late rest[count(rest)] = st;
			smmDietSortSteps(rest);
			SmmDietRun run = smmDietRunSteps(rest, extenders, log, true);
			error = run.error;
			left = run.left;
			lateDone = error == "";
			actuallyOverdrunk = my_inebriety() > inebriety_limit();
		}
	} finally {
		smmDietRestoreSeasoning();  // #436: copies closeted while food without seasoning was eaten
		if (didConsume) smmDietClearTextMangling();  // #817: clear Just the Best Anapests / text-mangling effects
		smmDietNoteSpend("_smm.diet.spent", max(0, (startMeat - my_meat()) - stage2.recordedSpent));  // against the day's diet budget
		actuallyOverdrunk = my_inebriety() > inebriety_limit();
		boolean lockActive = get_property(kSmmDietCapacityLockKey) == smmDietEpochNow();
		// Stopped before a verified overdrink: taking the gear or Stooper off
		// now could leave you over your liver limit without the nightcap.
		boolean keepGear = smmDietShouldKeepCapacityGear(wore, lockActive, actuallyOverdrunk);
		if (keepGear) {
			log[count(log)] = "warning: stopped before the overdrink: the organ gear and Stooper stay on; "
				+ "fix the problem and run finish again (or overdrink by hand) before taking them off";
		} else {
			if (actuallyOverdrunk && lockActive)
				set_property(kSmmDietCapacityLockKey, "");
			boolean restored = cli_execute("outfit checkpoint");
			if (my_familiar() != fam) {
				boolean back = use_familiar(fam);
			}
		}
	}

	if (error == "") error = smmDietUnderdrunkProblem(finish && lateDone, smmDietSkipped, my_inebriety(), inebriety_limit());
	if (finish) {
		if (error == "" && actuallyOverdrunk) {
			smmPricegunMarkFinishTerminal();
			smmDietEmitFinishStatus("ok");
		} else {
			smmDietEmitFinishStatus("failed:" + (error != "" ? error : "not_overdrunk"));
		}
	} else {
		if (error == "") smmDietEmitRunStatus("ok");
		else smmDietEmitRunStatus("failed:" + error);
	}
	foreach l, line in log print(line, "orange");
	foreach e, ext in extenders if (ext.left > 0) print("Didn't need " + ext.left + "x " + ext.row.name, "gray");
	string summary = "Gained " + (my_adventures() - startAdv) + " adventures for " + smmDietFmt(startMeat - my_meat()) + " meat.";
	if (error != "") {
		print("Diet stopped: " + error + ". " + summary, "red");
	} else if (!finish) {
		if (count(left) > 0) {
			string names = "";
			foreach i, st in left names += (names == "" ? "" : ", ") + st.row.name;
			print("Didn't fit yet, left for the end of the day: " + names, "gray");
		}
		print((lastPhase == 1 ? "Phase 1" : "Phases 1-2") + " done. " + summary + " Adventure until these are spent, then run: " + nextRun, "green");
	} else {
		print("Diet done. " + summary, "green");
		int over = settings.overdrunkTurns;
		string sinkNote = settings.hasSink ? ", then whatever would pass " + kSmmDietCap + " on " + settings.sinkName : "";
		if (over > 0 || sinkNote != "")
			print("Now run good_night_adv (" + over + " overdrunk adventures of fights" + sinkNote + "): ash import <smmUnrestricted.ash>; good_night_adv()", "blue");
	}
}

// ---------------------------------------------------------------------------
// The command

record SmmDietCurveSeg { float rate; float turns; };
record SmmDietGridCandidate {
	string label; float v; float turns; float rolloverTurns; float grossCash; float ownedOpp;
	float displacedCost; boolean valid; float rolloverBase; float spendDownTurns; float hallowSpendTurns; float rolloverGain;
};

SmmDietCurveSeg [int] smmDietParseCurve(string raw, float floorRate) {
	SmmDietCurveSeg [int] segs;
	if (raw == "") return segs;
	foreach i, part in split_string(raw, ",") {
		string [int] kv = split_string(part, ":");
		if (count(kv) != 2 || !smmDietIsNumber(kv[0]) || !smmDietIsNumber(kv[1])) continue;
		float rate = max(floorRate, smmDietNumber(kv[0]));
		float turns = smmDietNumber(kv[1]);
		if (rate > 0.0 && turns > 0.0) segs[count(segs)] = new SmmDietCurveSeg(rate, turns);
	}
	sort segs by -value.rate;
	return segs;
}

float smmDietCurveIntegral(SmmDietCurveSeg [int] segs, float turns, float fallbackRate) {
	float left = max(0.0, turns);
	float total = 0.0;
	foreach i, seg in segs {
		if (left <= 0.0) break;
		float take = min(left, max(0.0, seg.turns));
		total += take * max(0.0, seg.rate);
		left -= take;
	}
	if (left > 0.0) total += left * max(0.0, fallbackRate);
	return total;
}

// Deplete rolloverSegs by spentTurns of todaySegs without touching higher-rate
// tomorrow-only segments; promote gv2Seg only once actual depletion passes gv1Before.
SmmDietCurveSeg [int] smmDietCurveDeplete(SmmDietCurveSeg [int] rolloverSegs, SmmDietCurveSeg [int] todaySegs,
		float spentTurns, SmmDietCurveSeg gv2Seg, float gv1Before) {
	SmmDietCurveSeg [int] work;
	foreach i, seg in rolloverSegs work[i] = new SmmDietCurveSeg(seg.rate, seg.turns);
	float left = max(0.0, spentTurns);
	float totalDepleted = 0.0;
	foreach i, ts in todaySegs {
		if (left <= 0.0) break;
		float take = min(left, max(0.0, ts.turns));
		left -= take;
		float rem = take;
		foreach j, rs in work {
			if (rem <= 0.0) break;
			if (rs.rate > ts.rate + kDietEpsilon || rs.turns <= 0.0) continue;
			float sub = min(rem, rs.turns);
			rs.turns -= sub;
			rem -= sub;
			totalDepleted += sub;
		}
	}
	SmmDietCurveSeg [int] out;
	foreach j, rs in work if (rs.turns > kDietEpsilon) out[count(out)] = rs;
	float gv1Depleted = max(0.0, totalDepleted - max(0.0, gv1Before));
	if (gv1Depleted > kDietEpsilon && gv2Seg.rate > 0.0 && gv2Seg.turns > 0.0) {
		out[count(out)] = new SmmDietCurveSeg(gv2Seg.rate, min(gv1Depleted, gv2Seg.turns));
		sort out by -value.rate;
	}
	return out;
}

SmmDietCurveSeg [int] smmDietCurveDeplete(SmmDietCurveSeg [int] r, SmmDietCurveSeg [int] t, float s, SmmDietCurveSeg g) { return smmDietCurveDeplete(r, t, s, g, 0.0); }
SmmDietCurveSeg [int] smmDietCurveDeplete(SmmDietCurveSeg [int] r, SmmDietCurveSeg [int] t, float s) { return smmDietCurveDeplete(r, t, s, new SmmDietCurveSeg(0.0, 0.0), 0.0); }

float smmDietCurveSegmentGain(SmmDietCurveSeg [int] segs, float startCursor, float addTurns, float fallbackRate) {
	if (addTurns <= 0.0) return 0.0;
	float labStart = max(0.0, startCursor);
	float labEnd = max(0.0, startCursor + addTurns);
	return (smmDietCurveIntegral(segs, labEnd, fallbackRate) - smmDietCurveIntegral(segs, labStart, fallbackRate))
		+ (addTurns - (labEnd - labStart)) * max(0.0, fallbackRate);
}

float smmDietVaporNetAt(SmmDietCurveSeg [int] segs, float cursor, float fallbackRate, boolean vaporEligible, float vaporOpp) {
	if (!vaporEligible || vaporOpp <= 0.0) return 0.0;
	return max(0.0, smmDietCurveSegmentGain(segs, cursor, 5.0, fallbackRate) - vaporOpp);
}

record SmmDietCurveArgs {
	float baseVal; float hallowFloor; float availTurns; float vaporOpp; float vaporReadyOpp;
	int vaporRubyTurns; float vaporRubyOpp; int vaporRubyCapRem; float vaporMallHeadroom; float vaporMallOpp;
	int hallowBlocks; boolean rolloverUsesCurve; boolean usePlanStop; // hallowBlocks: manual/test cap (-1 matches smmDHSpendDown)
};

SmmDietCurveArgs smmDietParseCurveArgs(string [string] opts, boolean finish) {
	SmmDietCurveArgs a = new SmmDietCurveArgs();
	a.baseVal = smmDietIsNumber(opts["basevalue"]) ? smmDietNumber(opts["basevalue"]) : smmDietNumber(smmDietPref("smm.TurnValue"));
	if (a.baseVal <= 0.0) a.baseVal = 5000.0;
	a.hallowFloor = smmDietIsNumber(opts["hallowfloor"]) ? smmDietNumber(opts["hallowfloor"]) : 0.0;
	a.hallowBlocks = (opts contains "hallowblocks") && smmDietIsNumber(opts["hallowblocks"]) ? smmDietInt(opts["hallowblocks"]) : -1;
	a.availTurns = smmDietIsNumber(opts["availturns"]) ? smmDietNumber(opts["availturns"]) : to_float(my_adventures());
	a.vaporOpp = smmDietIsNumber(opts["vaporopp"]) ? smmDietNumber(opts["vaporopp"]) : 0.0;
	boolean hasVaporPathArgs = (opts contains "vaporready") || (opts contains "vaporreadyopp")
		|| (opts contains "vaporrubyturns") || (opts contains "vaporrubyopp") || (opts contains "vaporrubycap")
		|| (opts contains "vapormallheadroom") || (opts contains "vapormallopp");
	a.vaporReadyOpp = (opts contains "vaporreadyopp") && smmDietIsNumber(opts["vaporreadyopp"])
		? smmDietNumber(opts["vaporreadyopp"])
		: (a.vaporOpp > 0.0 && (!hasVaporPathArgs || opts["vaporready"] == "1") ? a.vaporOpp : 0.0);
	a.vaporRubyTurns = (opts contains "vaporrubyturns") && smmDietIsNumber(opts["vaporrubyturns"]) ? smmDietInt(opts["vaporrubyturns"]) : -1;
	a.vaporRubyOpp = (opts contains "vaporrubyopp") && smmDietIsNumber(opts["vaporrubyopp"])
		? smmDietNumber(opts["vaporrubyopp"])
		: (a.vaporRubyTurns >= 0 ? a.vaporOpp : 0.0);
	a.vaporRubyCapRem = (opts contains "vaporrubycap") && smmDietIsNumber(opts["vaporrubycap"]) ? smmDietInt(opts["vaporrubycap"]) : -1;
	a.vaporMallHeadroom = (opts contains "vapormallheadroom") && smmDietIsNumber(opts["vapormallheadroom"]) ? smmDietNumber(opts["vapormallheadroom"]) : -1.0;
	a.vaporMallOpp = (opts contains "vapormallopp") && smmDietIsNumber(opts["vapormallopp"])
		? smmDietNumber(opts["vapormallopp"])
		: (a.vaporMallHeadroom >= 0.0 ? a.vaporOpp : 0.0);
	a.rolloverUsesCurve = (opts contains "rollovercurve") && opts["rollovercurve"] == "1";
	a.usePlanStop = (opts contains "useplanstop") && opts["useplanstop"] == "1";
	return a;
}

// Effective minimum vapor opp cost across reachable sources (0 when unreachable).
float smmDietCandidateVaporOpp(float vaporReadyOpp, int vaporRubyTurns, float vaporRubyOpp, int vaporRubyCapRem,
		float vaporMallHeadroom, float vaporMallOpp, float availTurns, float candTurns, float candPreVaporCash) {
	float best = 0.0;
	if (vaporReadyOpp > 0.0) best = vaporReadyOpp;
	float labTurns = max(0.0, availTurns + candTurns);
	boolean rubyCapOk = vaporRubyCapRem < 0 || (labTurns + kDietEpsilon < to_float(vaporRubyCapRem) && availTurns + candTurns + 5.0 > kDietEpsilon);
	if (vaporRubyTurns >= 0 && vaporRubyOpp > 0.0 && labTurns + kDietEpsilon >= to_float(vaporRubyTurns) && rubyCapOk) {
		if (best <= 0.0 || vaporRubyOpp < best) best = vaporRubyOpp;
	}
	if (vaporMallHeadroom >= 0.0 && vaporMallOpp > 0.0 && candPreVaporCash <= vaporMallHeadroom + kDietEpsilon) {
		if (best <= 0.0 || vaporMallOpp < best) best = vaporMallOpp;
	}
	return best;
}

boolean smmDietCandidateVaporEligible(boolean vaporReady, int vaporRubyTurns, float vaporMallHeadroom,
		float availTurns, float candTurns, float candPreVaporCash) {
	return smmDietCandidateVaporOpp(vaporReady ? 1.0 : 0.0, vaporRubyTurns, vaporRubyTurns >= 0 ? 1.0 : 0.0, -1,
		vaporMallHeadroom, vaporMallHeadroom >= 0.0 ? 1.0 : 0.0, availTurns, candTurns, candPreVaporCash) > 0.0;
}

boolean smmDietGridCandidateValid(boolean finish, boolean hasOverdrink, boolean fitOver, string termErr, int postSpendRolloverLoss) {
	if (finish && (!hasOverdrink || postSpendRolloverLoss > 0)) return false;
	return !fitOver && termErr == "";
}

boolean smmDietGridCandidateValid(boolean finish, boolean hasOverdrink, boolean fitOver, string termErr) {
	return smmDietGridCandidateValid(finish, hasOverdrink, fitOver, termErr, 0);
}

record SmmDietSpendDown { int retained; int hallowTurns; int labTurns; };

// Pre-finish spend-down split matching smmDHSpendDownBlocks().
SmmDietSpendDown smmDietFinishSpendDown(int held, int stopAt, boolean finish, float hallowFloor, int maxBlocks) {
	if (!finish) return new SmmDietSpendDown(0, 0, 0);
	int h = max(0, held); int s = max(0, stopAt); int over = h - s;
	if (over <= 0) return new SmmDietSpendDown(h, 0, 0);
	int hTurns = 0;
	if (hallowFloor > 0.0) {
		int blocks = min((over + 4) / 5, h / 5);
		if (maxBlocks >= 0) blocks = min(blocks, maxBlocks);
		hTurns = max(0, blocks) * 5;
	}
	int afterHallow = h - hTurns;
	return afterHallow <= s ? new SmmDietSpendDown(afterHallow, hTurns, 0) : new SmmDietSpendDown(s, hTurns, afterHallow - s);
}

float smmDietRolloverBaseTurns(DietPlan plan, DietSettings settings, boolean finish, float hallowFloor, int maxBlocks) {
	SmmDietSpendDown sd = smmDietFinishSpendDown(plan.held, plan.stopAt, finish, hallowFloor, maxBlocks);
	int raw = settings.rolloverGain - settings.overdrunkTurns + sd.retained;
	return to_float(finish ? raw : max(0, raw));
}
float smmDietRolloverBaseTurns(DietPlan p, DietSettings s, boolean f) { return smmDietRolloverBaseTurns(p, s, f, 0.0, -1); }
float smmDietFinishSpendDownTurns(DietPlan p, boolean f) { return to_float(smmDietFinishSpendDown(p.held, p.stopAt, f, 0.0, -1).labTurns); }
float smmDietRolloverTotalTurns(float pre, float roll, float gain) { return max(0.0, pre + max(0.0, roll)) + max(0.0, gain); }
float smmDietPostLabHallowTurns(float held, float sober, int stopAt, float hallowFloor, int maxBlocks) {
	if (hallowFloor <= 0.0) return 0.0;
	return to_float(smmDietFinishSpendDown(floor(max(0.0, held + max(0.0, sober)) + 0.0001), stopAt, true, hallowFloor, maxBlocks).hallowTurns);
}
float smmDietPostLabRetained(float held, float sober, int stopAt, float hallowFloor, int maxBlocks) {
	return min(max(0.0, max(0.0, held + max(0.0, sober)) - smmDietPostLabHallowTurns(held, sober, stopAt, hallowFloor, maxBlocks)), to_float(max(0, stopAt)));
}
float smmDietPostLabTodayTurns(float held, float sober, int stopAt, float hallowFloor, int maxBlocks) {
	float h = smmDietPostLabHallowTurns(held, sober, stopAt, hallowFloor, maxBlocks);
	return max(0.0, max(0.0, held + max(0.0, sober)) - h - smmDietPostLabRetained(held, sober, stopAt, hallowFloor, maxBlocks));
}
float smmDietPostLabRetained(float h, float s, int st) { return smmDietPostLabRetained(h, s, st, 0.0, -1); }
float smmDietPostLabTodayTurns(float h, float s, int st) { return smmDietPostLabTodayTurns(h, s, st, 0.0, -1); }

float smmDietGridIncrementalNet(SmmDietGridCandidate cand, SmmDietGridCandidate b0,
		SmmDietCurveSeg [int] todaySegs, SmmDietCurveSeg [int] rolloverSegs,
		float availTurns, float rolloverBase, float todayFallback, float rolloverFallback,
		float candVaporOpp, float b0VaporOpp, boolean rolloverUsesCurve,
		float finishHallowFloor, SmmDietCurveSeg gv2Seg, float gv1Before) {
	if (!cand.valid) return -kSmmDietHuge;
	if (cand.label == b0.label) return 0.0;
	float rawB0 = availTurns + b0.turns;
	float rawK = availTurns + cand.turns;
	float labB0 = max(0.0, rawB0);
	float labK = max(0.0, rawK);
	float nonLabDelta = (cand.turns - b0.turns) - (labK - labB0);
	float todayGain = (smmDietCurveIntegral(todaySegs, labK, todayFallback) - smmDietCurveIntegral(todaySegs, labB0, todayFallback))
		+ nonLabDelta * max(0.0, todayFallback);
	// Clamp pre-rollover adventures at 0 before adding tomorrow's rollover grant.
	float rBaseCand = (cand.rolloverBase != 0.0 || cand.rolloverGain > 0.0) ? cand.rolloverBase : rolloverBase;
	float rBaseB0 = (b0.rolloverBase != 0.0 || b0.rolloverGain > 0.0) ? b0.rolloverBase : rolloverBase;
	float rollTotalCand = smmDietRolloverTotalTurns(rBaseCand, cand.rolloverTurns, cand.rolloverGain);
	float rollTotalB0 = smmDietRolloverTotalTurns(rBaseB0, b0.rolloverTurns, b0.rolloverGain);
	float hCand = finishHallowFloor > 0.0 ? max(0.0, cand.hallowSpendTurns) : 0.0;
	float hB0 = finishHallowFloor > 0.0 ? max(0.0, b0.hallowSpendTurns) : 0.0;
	float labSdCand = max(0.0, cand.spendDownTurns);
	float labSdB0 = max(0.0, b0.spendDownTurns);
	SmmDietCurveSeg [int] remRollCand = rolloverUsesCurve && labSdCand > 0.0 && count(todaySegs) > 0
		? smmDietCurveDeplete(rolloverSegs, todaySegs, labSdCand, gv2Seg, gv1Before) : rolloverSegs;
	SmmDietCurveSeg [int] remRollB0 = rolloverUsesCurve && labSdB0 > 0.0 && count(todaySegs) > 0
		? smmDietCurveDeplete(rolloverSegs, todaySegs, labSdB0, gv2Seg, gv1Before) : rolloverSegs;
	float rollGain = rolloverUsesCurve
		? (smmDietCurveIntegral(remRollCand, rollTotalCand, rolloverFallback)
			- smmDietCurveIntegral(remRollB0, rollTotalB0, rolloverFallback))
		: ((rollTotalCand - rollTotalB0) * max(0.0, rolloverFallback));
	float remFallback = finishHallowFloor > 0.0 ? rolloverFallback : todayFallback;
	float spendDownGain = (hCand - hB0) * max(0.0, finishHallowFloor)
		+ (smmDietCurveIntegral(todaySegs, labSdCand, remFallback)
			- smmDietCurveIntegral(todaySegs, labSdB0, remFallback));
	float costDelta = (cand.grossCash - b0.grossCash) + (cand.ownedOpp - b0.ownedOpp) + cand.displacedCost;
	float vapDelta = smmDietVaporNetAt(todaySegs, rawK, todayFallback, candVaporOpp > 0.0, candVaporOpp)
		- smmDietVaporNetAt(todaySegs, rawB0, todayFallback, b0VaporOpp > 0.0, b0VaporOpp);
	return todayGain + rollGain + spendDownGain - costDelta + vapDelta;
}

float smmDietGridIncrementalNet(SmmDietGridCandidate c, SmmDietGridCandidate b, SmmDietCurveSeg [int] ts, SmmDietCurveSeg [int] rs, float av, float rb, float tf, float rf, float cvo, float bvo, boolean ruc, float fhf, SmmDietCurveSeg gv2) {
	return smmDietGridIncrementalNet(c, b, ts, rs, av, rb, tf, rf, cvo, bvo, ruc, fhf, gv2, 0.0);
}
float smmDietGridIncrementalNet(SmmDietGridCandidate c, SmmDietGridCandidate b, SmmDietCurveSeg [int] ts, SmmDietCurveSeg [int] rs, float av, float rb, float tf, float rf, float cvo, float bvo, boolean ruc) {
	return smmDietGridIncrementalNet(c, b, ts, rs, av, rb, tf, rf, cvo, bvo, ruc, 0.0, new SmmDietCurveSeg(0.0, 0.0));
}
float smmDietGridIncrementalNet(SmmDietGridCandidate c, SmmDietGridCandidate b, SmmDietCurveSeg [int] ts, SmmDietCurveSeg [int] rs, float av, float tf, float rf, float cvo, float bvo, boolean ruc) {
	return smmDietGridIncrementalNet(c, b, ts, rs, av, 0.0, tf, rf, cvo, bvo, ruc);
}
float smmDietGridIncrementalNet(SmmDietGridCandidate c, SmmDietGridCandidate b, SmmDietCurveSeg [int] ts, SmmDietCurveSeg [int] rs, float av, float tf, float rf, boolean cve, boolean bve, float vo, boolean ruc) {
	return smmDietGridIncrementalNet(c, b, ts, rs, av, 0.0, tf, rf, cve ? vo : 0.0, bve ? vo : 0.0, ruc);
}
float smmDietGridIncrementalNet(SmmDietGridCandidate c, SmmDietGridCandidate b, SmmDietCurveSeg [int] s, float av, float fb, boolean ve, float vo, boolean ruc) {
	return smmDietGridIncrementalNet(c, b, s, s, av, 0.0, fb, fb, ve ? vo : 0.0, ve ? vo : 0.0, ruc);
}
float smmDietGridIncrementalNet(SmmDietGridCandidate c, SmmDietGridCandidate b, SmmDietCurveSeg [int] s, float av, float fb, boolean ve, float vo) {
	return smmDietGridIncrementalNet(c, b, s, s, av, 0.0, fb, fb, ve ? vo : 0.0, ve ? vo : 0.0, false);
}

int smmDietPickGridWinner(SmmDietGridCandidate [int] cands,
		SmmDietCurveSeg [int] todaySegs, SmmDietCurveSeg [int] rolloverSegs,
		float availTurns, float rolloverBase, float todayFallback, float rolloverFallback,
		float [int] candVaporOpps, boolean rolloverUsesCurve,
		float finishHallowFloor, SmmDietCurveSeg gv2Seg, float gv1Before) {
	if (count(cands) == 0) return -1;
	SmmDietGridCandidate b0 = cands[0];
	float b0VapOpp = (candVaporOpps contains 0) ? candVaporOpps[0] : 0.0;
	int bestIdx = -1;
	float bestNet = -kSmmDietHuge;
	float bestCash = kSmmDietHuge;
	foreach i, cand in cands {
		if (!cand.valid) continue;
		float cVapOpp = (candVaporOpps contains i) ? candVaporOpps[i] : 0.0;
		float net = smmDietGridIncrementalNet(cand, b0, todaySegs, rolloverSegs, availTurns, rolloverBase,
			todayFallback, rolloverFallback, cVapOpp, b0VapOpp, rolloverUsesCurve, finishHallowFloor, gv2Seg, gv1Before);
		if (bestIdx < 0 || net > bestNet + kDietEpsilon) {
			bestIdx = i;
			bestNet = net;
			bestCash = cand.grossCash;
		} else if (smmDietAbs(net - bestNet) <= kDietEpsilon) {
			if (cand.grossCash + kDietEpsilon < bestCash
					|| (smmDietAbs(cand.grossCash - bestCash) <= kDietEpsilon && cand.label < cands[bestIdx].label)) {
				bestIdx = i;
				bestNet = net;
				bestCash = cand.grossCash;
			}
		}
	}
	return bestIdx;
}

int smmDietPickGridWinner(SmmDietGridCandidate [int] c, SmmDietCurveSeg [int] ts, SmmDietCurveSeg [int] rs, float av, float rb, float tf, float rf, float [int] cvo, boolean ruc) {
	return smmDietPickGridWinner(c, ts, rs, av, rb, tf, rf, cvo, ruc, 0.0, new SmmDietCurveSeg(0.0, 0.0), 0.0);
}
int smmDietPickGridWinner(SmmDietGridCandidate [int] c, SmmDietCurveSeg [int] ts, SmmDietCurveSeg [int] rs, float av, float tf, float rf, float [int] cvo, boolean ruc) {
	return smmDietPickGridWinner(c, ts, rs, av, 0.0, tf, rf, cvo, ruc);
}
int smmDietPickGridWinner(SmmDietGridCandidate [int] c, SmmDietCurveSeg [int] ts, SmmDietCurveSeg [int] rs, float av, float tf, float rf, boolean [int] cve, float vo, boolean ruc) {
	float [int] om; foreach i in c om[i] = ((cve contains i) && cve[i]) ? vo : 0.0;
	return smmDietPickGridWinner(c, ts, rs, av, tf, rf, om, ruc);
}
int smmDietPickGridWinner(SmmDietGridCandidate [int] c, SmmDietCurveSeg [int] s, float av, float fb, boolean ve, float vo, boolean ruc) {
	boolean [int] vm; foreach i in c vm[i] = ve;
	return smmDietPickGridWinner(c, s, s, av, fb, fb, vm, vo, ruc);
}
int smmDietPickGridWinner(SmmDietGridCandidate [int] c, SmmDietCurveSeg [int] s, float av, float fb, boolean ve, float vo) {
	return smmDietPickGridWinner(c, s, av, fb, ve, vo, false);
}

// Cumulative Pass-1 / grid Pricegun prefetch cap for one diet run.
// Bounded by kSmmDietPass1Max and the active tier's remaining admissible
// Pricegun budget (daily cap less held finish/audit reserve floors).
int kSmmDietPass1Max = 64;

int smmDietPass1ShortlistLimit(boolean finish, int finishReserve, int finishUsed, int admissibleRemaining) {
	return min(kSmmDietPass1Max, max(0, admissibleRemaining));
}

int smmDietPass1ShortlistLimit(boolean finish, int finishReserve, int finishUsed) {
	return finish ? min(kSmmDietPass1Max, max(0, finishReserve - max(0, finishUsed))) : kSmmDietPass1Max;
}

// Bounded Pass-1 shortlist (nightcap wine first, then descending plan value).
item [int] smmDietSelectShortlist(DietPlan vMaxPlan, int maxItems, string spareFn) {
	item [int] out;
	if (maxItems <= 0) return out;
	int [item] needBuy = smmDietTerminalNeedBuy(vMaxPlan, kSmmDietLastPhase, spareFn);
	item nightcapIt = $item[none];
	float [item] contrib;
	foreach j, r in vMaxPlan.rows {
		int units = smmDietUnits(vMaxPlan, j, 1);
		if (units <= 0 || r.amount <= 0) continue;
		item it = to_item(r.name);
		if (it == $item[none]) continue;
		if (r.isNightcap) nightcapIt = it;
		float val = max(0.0, r.value * units / r.amount);
		contrib[it] += val;
	}
	item [int] uncached;
	foreach it, qty in needBuy {
		if (qty <= 0 || (smmDietStoreOnly contains it) || smmDietFixedCap(it)) continue;
		if (smmPricegunCachedResponse(it) != "") continue;
		uncached[count(uncached)] = it;
	}
	if (count(uncached) == 0) return out;
	sort uncached by (value == nightcapIt ? -1000000000000.0 : -(contrib contains value ? contrib[value] : 0.0) + to_float(to_int(value)) / 1000000.0);
	int lim = min(maxItems, count(uncached));
	for (int i = 0; i < lim; i++) out[i] = uncached[i];
	return out;
}

int smmDietGridLiveCap = 0;
int smmDietGridLiveBaseReqs = 0;
string smmDietGridLiveSpareFn = "smmDietSpareLive";

boolean smmDietGridLiveBudgetLeft() {
	return smmDietGridLiveCap > 0
		&& (smmPGRequestsToday - smmDietGridLiveBaseReqs) < smmDietGridLiveCap
		&& !smmPricegunDown()
		&& smmPGAdmitNow(smmPricegunContext());
}

// Grid refresh callback: prefetches uncached items for the candidate plan
// (including replacements after over-cap drops and intermediate-grid items)
// up to the run's remaining Pricegun budget while preserving daily cap and
// finish/audit reserve floors, then validates strictly from cache.
boolean smmDietRefreshPlanPricesGrid(DietPlan plan) {
	if (!smmDietGridLiveBudgetLeft()) return smmDietRefreshPlanPricesCacheOnly(plan);
	int rem = max(0, smmDietGridLiveCap - (smmPGRequestsToday - smmDietGridLiveBaseReqs));
	string spareFn = smmDietGridLiveSpareFn != "" ? smmDietGridLiveSpareFn : "smmDietSpareLive";
	item [int] missing = smmDietSelectShortlist(plan, rem, spareFn);
	foreach mi, mit in missing {
		if (!smmDietGridLiveBudgetLeft()) break;
		string fetched = smmPricegunResponse(mit);
	}
	return smmDietRefreshPlanPricesCacheOnly(plan);
}

float smmDietPlanTotalTurns(DietPlan plan, int lastPhase) {
	float total = 0.0;
	foreach j, r in plan.rows {
		int units = 0; for (int ph = 1; ph <= lastPhase; ph++) units += plan.parts[j, ph];
		if (units > 0 && r.amount > 0) total += r.turns * units / r.amount;
	}
	return total;
}
float smmDietPlanTodayTurns(DietPlan plan) { int rs = plan.roll > 0 ? plan.roll : 3; return rs <= 1 ? 0.0 : smmDietPlanTotalTurns(plan, rs - 1); }
float smmDietPlanOverflowTurns(DietPlan plan, float lateTurns) { return plan.overflow <= 0 ? 0.0 : min(max(0.0, lateTurns), to_float(plan.overflow)); }
// the overflow less what lapses (#542): only those turns earn the sink's value
float smmDietPlanSinkTurns(DietPlan plan, DietSettings settings, float lateTurns) { return settings.hasSink ? min(smmDietPlanOverflowTurns(plan, lateTurns), to_float(max(0, plan.overflow - max(0, plan.lapse)))) : 0.0; }
float smmDietPlanSinkBenefit(float sinkTurns, DietSettings settings) { return (settings.hasSink && sinkTurns > 0.0) ? sinkTurns * max(0.0, settings.sinkValue) : 0.0; }
float smmDietPlanTotalCost(DietPlan plan, int lastPhase) {
	float total = 0.0;
	foreach j, r in plan.rows {
		int units = 0; for (int ph = 1; ph <= lastPhase; ph++) units += plan.parts[j, ph];
		if (units > 0 && r.amount > 0) total += r.price * units / r.amount;
	}
	return total;
}
float smmDietPlanNonAdvBenefit(DietPlan plan, int lastPhase, float [string] consistentRates, float pvpValue, float fortuneValue, float fortuneAdvRate) {
	float total = 0.0;
	int [effect] creditedOther;
	int [effect] creditedMeat;
	int meatHorizon = smmDietEffectiveHorizon(smmDietMaxEffectTurnsNow, smmDietMeatEffectTurnsNow);
	foreach j, r in plan.rows {
		int units = 0; for (int ph = 1; ph <= lastPhase; ph++) units += plan.parts[j, ph];
		if (units <= 0 || r.amount <= 0) continue;
		if (pvpValue > 0.0 && r.fights > 0) total += to_float(r.fights) * pvpValue * units / r.amount;
		DietSpec spec = smmDietRowSpec(r); DietItem di = spec.item;
		if (di.effectName != "") {
			effect eff = to_effect(di.effectName);
			int perCopyTurns = di.effectRawTurns > 0 ? di.effectRawTurns : di.effectTurns;
			if (eff != $effect[none] && perCopyTurns > 0) {
				float meatPerTurn = 0.0;
				float otherPerTurn = 0.0;
				foreach modName, rate in consistentRates {
					float delta = numeric_modifier(eff, modName) * rate;
					if (smmDietIsMeatModifier(modName)) meatPerTurn += delta;
					else otherPerTurn += delta;
				}
				int rawTurns = perCopyTurns * units;
				if (otherPerTurn != 0.0) {
					int usedOther = rawTurns;
					if (di.synthA == "" && otherPerTurn > 0.0 && smmDietMaxEffectTurnsNow > 0) {
						int remOther = max(0, smmDietMaxEffectTurnsNow - have_effect(eff) - creditedOther[eff]);
						usedOther = min(rawTurns, remOther);
						creditedOther[eff] += usedOther;
					}
					total += round(to_float(usedOther) * otherPerTurn);
				}
				if (meatPerTurn != 0.0) {
					int usedMeat = rawTurns;
					if (meatPerTurn > 0.0 && (smmDietMeatOffsetNow > 0 || (di.synthA == "" && meatHorizon > 0))) {
						int effStart = have_effect(eff) + creditedMeat[eff];
						int capH = di.synthA != "" ? (smmDietSynthTargetOverride > 0 ? smmDietSynthTargetOverride : 0) : meatHorizon;
						usedMeat = smmDietOffsetWindowTurns(rawTurns, effStart, smmDietMeatOffsetNow, capH);
						creditedMeat[eff] += rawTurns;
					}
					total += round(to_float(usedMeat) * meatPerTurn);
				}
			}
		}
		if (di.bonusvalue != 0.0) total += di.bonusvalue * units;
		if (spec.opts["fortune"]) total += (fortuneValue - (di.name == "fortune cookie" ? 1.25 : (di.name == "Lucky Lindy" ? 1.0 : 0.0)) * max(0.0, fortuneAdvRate)) * units;
	}
	return total;
}
float smmDietPlanNonAdvBenefit(DietPlan p, int lp, float [string] cr, float pv) {
	float fb = smmDietNumber(smmDietPref("smm.TurnValue"));
	return smmDietPlanNonAdvBenefit(p, lp, cr, pv, dietSemirareValue, fb > 0.0 ? fb : 5000.0);
}
boolean smmDietPass1Eligible(boolean executing, string refreshFn, string museumCreditErr) { return executing && refreshFn != "" && museumCreditErr == ""; }
string [string] smmDietShortlistPreviewOpts(string [string] opts, float baseVal) {
	string [string] o; foreach k, v in opts o[k] = v;
	remove o["fillBase"]; o["value"] = "13000"; o["effectvalue"] = to_string(round(baseVal)); o["meatdrop"] = "0"; return o;
}
string [string] smmDietBasePreviewOpts(string [string] opts, float baseVal) {
	string [string] o; foreach k, v in opts o[k] = v;
	remove o["fillBase"]; remove o["meatdrop"]; remove o["effectvalue"]; remove o["synthtarget"]; remove o["meatoffset"]; o["value"] = to_string(round(baseVal)); return o;
}
string smmDietMuseumExecuteBlock(string museumErr, boolean executing) { return (museumErr != "" && executing) ? museumErr : ""; }
string smmDietGridExecutionError(int winIdx, string termErr) { return (winIdx < 0 && termErr == "") ? "grid_no_valid_candidate" : termErr; }
string smmDietExecuteBlockReason(boolean finish, boolean executing, boolean hasOverdrink, string museumErr, boolean hasCurve, int winIdx, string termErr, boolean fitOver) {
	if (!executing) return "";
	string effectiveTermErr = hasCurve ? smmDietGridExecutionError(winIdx, termErr) : termErr;
	if (finish && !hasOverdrink) return "no_overdrink";
	string musBlock = smmDietMuseumExecuteBlock(museumErr, true);
	if (musBlock != "") return musBlock;
	if (effectiveTermErr != "") return effectiveTermErr;
	return fitOver ? "over_budget" : "";
}
// #542: the finish always drinks a nightcap (alwaysNightcap); burnturns=N caps
// the turns the sink can take (smmdaily: the time to the cutoff); a last-call
// finish counts the adventures held now as staying held.
void smmDietNightcapSettings(string [string] opts, DietSettings s, int heldNow) {
	s.alwaysNightcap = true;
	s.sinkCapped = smmDietIsNumber(opts["burnturns"]);
	s.sinkTurns = s.sinkCapped ? max(0, smmDietInt(opts["burnturns"])) : 0;
	s.lastCall = smmDietOpt(opts, "finish") && smmDietOpt(opts, "lastcall");  // smmDietLastCall
	s.heldNow = max(0, heldNow);
}
DietSettings smmDietInitSettings(string [string] opts, boolean overdrunkNow) {
	DietSettings s = smmDietBuildSettings(opts);
	s.rolloverGain = smmDietRolloverGain(opts); s.overdrunkTurns = overdrunkNow ? 0 : smmDietOverdrunkTurns(opts);
	if (overdrunkNow) s.hasSink = false; else smmDietOverdrunkSink(opts, s);
	smmDietNightcapSettings(opts, s, my_adventures());
	return s;
}

// Last call (plan v5 2.7, #516; since #542 Sacha's rule of 2026-12-23: always
// nightcap with the most efficient drink, and burn what would pass 200 with
// Drunkula's wineglass). smmdaily adds the word lastcall to the finish once
// rollover is too close to spend the adventures above the stop point sober,
// or when garbo would not pay for them or cannot run. No sober turn follows:
// the finish plans with no overdrunk turns (good_night_adv's fights may not
// fit before rollover) and the adventures held stay held. It always drinks:
// the nightcap is the overdrink worth most when the adventures past the cap
// (held + rollover's gain + the finish's own, over 200) go to the best sink --
// the wineglass, valued net of its slot -- and those past what the sink can
// take before the cutoff (burnturns=N) lapse. goodnight.adv.excess then burns
// them. The old test, held + gain <= 198, is gone.
boolean smmDietLastCall(string [string] opts) { return smmDietOpt(opts, "finish") && smmDietOpt(opts, "lastcall"); }
void smmDietLastCallOpts(string [string] opts) {
	if (!smmDietLastCall(opts)) return;
	opts["overdrunk"] = "0";
}
// The finish's read-only preflight: "ok" (buy and consume) or
// "need_spend_down" (spend the adventures over the stop point sober first:
// they are worth more than overdrunk). #542: a last call is always "ok", and a
// projected rollover loss no longer refuses the finish (the always-nightcap
// rule: the loss is what no sink can take, and the plan values it at nothing).
string smmDietFinishPreflightFrom(boolean lastCall, int held, int stopAt, int plannedHeld, float late, float spread,
		int overdrunkTurns, boolean hasSink, int rolloverGain) {
	if (lastCall) return "ok";
	if (held - stopAt > 0) return "need_spend_down";
	return "ok";
}
// #542: no grid candidate is refused for a rollover loss either.
int smmDietGridRolloverLoss(boolean finish, boolean lastCall, int projectedLoss) { return 0; }
// After last call nothing is spent down: every adventure held stays held.
SmmDietSpendDown smmDietFinishSpendDownFor(boolean lastCall, int held, int stopAt, boolean finish, float hallowFloor, int maxBlocks) {
	return lastCall && finish ? new SmmDietSpendDown(max(0, held), 0, 0) : smmDietFinishSpendDown(held, stopAt, finish, hallowFloor, maxBlocks);
}

// #542: what a last-call finish does with the adventures past the cap.
string smmDietLastCallNote(int held, int gain, int overflow, int lapse, DietSettings s) {
	int heldOver = max(0, held + gain - kSmmDietCap);
	string note = "Last call: " + held + " adventures held and " + gain + " from rollover; the nightcap is drunk (always, #542)";
	if (heldOver + overflow <= 0) return note + ", and all of it fits under " + kSmmDietCap + ".";
	note += ". About " + (heldOver + overflow) + " adventures pass " + kSmmDietCap + " (" + heldOver + " held, " + overflow + " from the finish)";
	if (!s.hasSink) return note + ": no overdrunk sink, so they lapse.";
	note += ": goodnight.adv.excess spends them on " + s.sinkName + " (" + smmDietFmt(s.sinkValue) + " meat a turn"
		+ (s.sinkSlotCost > 0 ? ", net of " + smmDietFmt(s.sinkSlotCost) + " for the off-hand" : "") + ")";
	if (s.sinkCapped) note += ", at most " + s.sinkTurns + " before the cutoff";
	if (lapse > 0 || (s.sinkCapped && heldOver > s.sinkTurns)) note += "; about " + (lapse + max(0, heldOver - (s.sinkCapped ? s.sinkTurns : heldOver))) + " lapse";
	return note + ".";
}

record SmmDietGridCandidatePlan {
	DietSettings settings;
	float fullVal;
	DietPlan plan;
	SmmDietFit fit;
};

// Plan one Crimbo diet grid candidate. B0 (g == 0) is the pure-Barf baseline,
// so temporarily zero split-day labyrinth offset and Synthesis: Greed / Meat
// Drop caps during B0 planning and restore them in finally before scoring or
// evaluating C* candidates (#807).
SmmDietGridCandidatePlan smmDietPlanGridCandidate(int g, string [string] opts, float gridV, float baseVal, boolean zeroMeatDrop,
		boolean overdrunkNow, boolean finish, float room, string refreshFn, string spareFn) {
	string [string] gOpts; foreach k, v in opts gOpts[k] = v;
	gOpts["value"] = to_string(round(gridV));
	if (g == 0) { remove gOpts["meatdrop"]; remove gOpts["effectvalue"]; remove gOpts["synthtarget"]; remove gOpts["meatoffset"]; }
	else { gOpts["effectvalue"] = to_string(round(baseVal)); if (zeroMeatDrop) gOpts["meatdrop"] = "0"; }
	int savedSynthTarget = smmDietSynthTargetOverride;
	int savedMeatTurns = smmDietMeatEffectTurnsNow;
	int savedMeatOffset = smmDietMeatOffsetNow;
	SmmDietGridCandidatePlan out = new SmmDietGridCandidatePlan();
	try {
		if (g == 0) {
			smmDietSynthTargetOverride = 0;
			smmDietMeatEffectTurnsNow = 0;
			smmDietMeatOffsetNow = 0;
		}
		out.settings = smmDietInitSettings(gOpts, overdrunkNow);
		out.fullVal = out.settings.advValue;
		smmDietBuildConsumables(out.settings.excluded, out.settings.luckyWanted, out.settings.effectRates, smmDietAllowRolloverEffectBonus(out.settings), out.settings.organs[2], out.settings.organs[0], out.settings.organs[1]);
		DietPlan gPlan = smmDietPlanDay(out.settings, finish);
		out.fit = smmDietFitPlan(gPlan, out.settings, finish, room, refreshFn, spareFn);
		out.plan = out.fit.plan;
	} finally {
		smmDietSynthTargetOverride = savedSynthTarget;
		smmDietMeatEffectTurnsNow = savedMeatTurns;
		smmDietMeatOffsetNow = savedMeatOffset;
	}
	return out;
}

void smmDietMainBody(string [string] opts) {
	boolean finish = smmDietOpt(opts, "finish");
	boolean lastCall = smmDietLastCall(opts);
	smmDietLastCallOpts(opts);
	smmDietTailX = (opts contains "tailx") ? max(0.0, smmDietNumber(opts["tailx"])) : -1.0;
	smmDietMaxEffectTurnsNow = smmDietMaxEffectTurns(opts);
	smmDietSynthTargetOverride = smmDietIsNumber(opts["synthtarget"]) ? max(0, smmDietInt(opts["synthtarget"])) : 0;
	smmDietMeatEffectTurnsNow = smmDietSynthTargetOverride;
	smmDietMeatOffsetNow = smmDietIsNumber(opts["meatoffset"]) ? max(0, smmDietInt(opts["meatoffset"])) : 0;
	smmDietMelangeNoted = "";
	smmDietSlotCostCache = -1;
	smmDietAutoYes = smmDietOpt(opts, "yes");
	boolean overdrunkNow = my_inebriety() > inebriety_limit();
	dietSemirareValue = mall_price($item[11-leaf clover]);
	clear(smmDietPriceCache);
	smmDietLoadShort(smmDietEpochNow());
	smmDietParseStorePrices((opts contains "storeprice") ? opts["storeprice"] : "");
	smmDietParseStoreOnly((opts contains "storeonly") ? opts["storeonly"] : "");
	smmDietLoadMuseumSpare(smmDietCandidates());

	int budget = smmDietBudget(opts);
	int spentToday = smmDietPrefInt("_smm.diet.spent");
	float room = max(0.0, to_float(budget - spentToday));
	string refreshFn = smmDietOpt(opts, "noRefresh") ? "" : "smmDietRefreshPlanPrices";
	int targetPhase = finish ? kSmmDietLastPhase : (smmDietOpt(opts, "turngen") ? 2 : 1);
	boolean executing = finish || smmDietOpt(opts, "turngen") || smmDietOpt(opts, "execute");

	DietSettings settings;
	DietPlan plan;
	SmmDietFit fit;
	float fullValue = 0.0;
	string termErr = "";
	boolean usedCacheFallback = false;
	boolean hasCurve = (opts contains "curve") && opts["curve"] != "";
	int winIdx = 0;
	int pass1FinishUncached = -1;
	boolean pass1FillBase = false;
	float finishHallowFloor = 0.0;
	int finishHallowBlocks = -1;
	if (hasCurve) {
		SmmDietCurveArgs ca = smmDietParseCurveArgs(opts, finish);
		float baseVal = ca.baseVal;
		float hallowFloor = ca.hallowFloor;
		float availTurns = ca.availTurns;
		boolean rolloverUsesCurve = ca.rolloverUsesCurve;
		boolean usePlanStop = ca.usePlanStop && !finish && !smmDietOpt(opts, "fillBase");
		SmmDietCurveSeg [int] curveSegs = finish
			? smmDietParseCurve((opts contains "todaycurve") ? opts["todaycurve"] : "", 0.0)
			: smmDietParseCurve(opts["curve"], usePlanStop ? 0.0 : hallowFloor);
		SmmDietCurveSeg [int] rolloverSegs = smmDietParseCurve(opts["curve"], 0.0);
		SmmDietCurveSeg gv2Seg = new SmmDietCurveSeg(0.0, 0.0);
		float gv1Before = 0.0;
		if (finish && (opts contains "gv2") && opts["gv2"] != "") {
			string [int] gp = split_string(opts["gv2"], ":");
			if (count(gp) >= 2 && smmDietIsNumber(gp[0]) && smmDietIsNumber(gp[1])) {
				gv2Seg = new SmmDietCurveSeg(smmDietNumber(gp[0]), smmDietNumber(gp[1]));
				if (count(gp) >= 3 && smmDietIsNumber(gp[2])) gv1Before = max(0.0, smmDietNumber(gp[2]));
			}
		}
		finishHallowFloor = (finish || usePlanStop) ? hallowFloor : 0.0;
		finishHallowBlocks = ca.hallowBlocks;
		float todayFallback = (finish || usePlanStop) ? baseVal : max(baseVal, hallowFloor);
		float rolloverFallback = baseVal;

		// Pass 1: bounded nightcap-first prefetch (V_max=13000 + baseVal within pass1Lim).
		boolean pass1CanLive = smmDietPass1Eligible(executing, refreshFn, smmDietMuseumCreditError);
		int pass1Lim = 0;
		int pass1StartReqs = smmPGRequestsToday;
		boolean [item] p1Uncached;
		boolean hasP1Uncached = false;
		if (pass1CanLive) {
			string [string] vMaxOpts = smmDietShortlistPreviewOpts(opts, baseVal);
			DietSettings vMaxS = smmDietInitSettings(vMaxOpts, overdrunkNow);
			smmDietBuildConsumables(vMaxS.excluded, vMaxS.luckyWanted, vMaxS.effectRates, smmDietAllowRolloverEffectBonus(vMaxS), vMaxS.organs[2], vMaxS.organs[0], vMaxS.organs[1]);
			DietPlan vMaxPlan = smmDietPlanDay(vMaxS, finish);
			pass1Lim = smmDietPass1ShortlistLimit(finish, smmPGFinishReserveFrom(smmPGProp(kSmmPGFinishReserveKey), smmPGDay()), smmPGTierUsedToday(kSmmPGFinishUsedKey), smmPGAdmitRemainingNow(smmPricegunContext()));
			if (room > 0.0 && pass1Lim > 0) {
				item [int] shortlist = smmDietSelectShortlist(vMaxPlan, pass1Lim, "smmDietSpareLive");
				foreach si, sit in shortlist {
					if ((smmPGRequestsToday - pass1StartReqs) >= pass1Lim || smmPricegunDown() || !smmPGAdmitNow(smmPricegunContext())) break;
					string fetched = smmPricegunResponse(sit);
				}
			}
			if (!finish) p1Uncached = smmDietUncachedFinishItemSet(vMaxPlan, "smmDietSpareLive");
			int p1Rem = max(0, pass1Lim - (smmPGRequestsToday - pass1StartReqs));
			if (!finish || (room > 0.0 && p1Rem > 0)) {
				string [string] basePrevOpts = smmDietBasePreviewOpts(opts, baseVal);
				int savedBaseSynth = smmDietSynthTargetOverride;
				int savedBaseMeatTurns = smmDietMeatEffectTurnsNow;
				int savedBaseMeatOffset = smmDietMeatOffsetNow;
				DietSettings basePrevS;
				DietPlan basePrevPlan;
				try {
					smmDietSynthTargetOverride = 0;
					smmDietMeatEffectTurnsNow = 0;
					smmDietMeatOffsetNow = 0;
					basePrevS = smmDietInitSettings(basePrevOpts, overdrunkNow);
					smmDietBuildConsumables(basePrevS.excluded, basePrevS.luckyWanted, basePrevS.effectRates, smmDietAllowRolloverEffectBonus(basePrevS), basePrevS.organs[2], basePrevS.organs[0], basePrevS.organs[1]);
					basePrevPlan = smmDietPlanDay(basePrevS, finish);
				} finally {
					smmDietSynthTargetOverride = savedBaseSynth;
					smmDietMeatEffectTurnsNow = savedBaseMeatTurns;
					smmDietMeatOffsetNow = savedBaseMeatOffset;
				}
				if (room > 0.0 && p1Rem > 0) {
					item [int] baseShort = smmDietSelectShortlist(basePrevPlan, p1Rem, "smmDietSpareLive");
					foreach bsi, bsit in baseShort {
						if ((smmPGRequestsToday - pass1StartReqs) >= pass1Lim || smmPricegunDown() || !smmPGAdmitNow(smmPricegunContext())) break;
						string bfetched = smmPricegunResponse(bsit);
					}
				}
				if (!finish) {
					foreach bit in smmDietUncachedFinishItemSet(basePrevPlan, "smmDietSpareLive") p1Uncached[bit] = true;
					foreach uit in p1Uncached if (smmPricegunCachedResponse(uit) != "") remove p1Uncached[uit];
					pass1FinishUncached = count(p1Uncached);
					pass1FillBase = vMaxS.fillBase;
					hasP1Uncached = true;
				}
			}
		}

		// Only keep Meat Drop active in the Crimbo grid when the caller explicitly
		// opted in for a split Crimbo/Barf day via synthtarget=N (and did not pass meatdrop=0).
		boolean zeroMeatDrop = !(opts contains "synthtarget") || ((opts contains "meatdrop") && smmDietNumber(opts["meatdrop"]) == 0.0);
		string [string] consistentOpts; foreach k, v in opts consistentOpts[k] = v;
		consistentOpts["effectvalue"] = to_string(round(baseVal));
		if (zeroMeatDrop) consistentOpts["meatdrop"] = "0";
		float [string] consistentRates = smmDietEffectRates(consistentOpts, baseVal);
		string [int] labels = {0: "B0", 1: "C4500", 2: "C6000", 3: "C6500", 4: "C10000", 5: "C13000"};
		float gridFloor = (finish || usePlanStop) ? 0.0 : hallowFloor;
		float [int] gridVs = {0: finish ? rolloverFallback : todayFallback, 1: max(4500.0, gridFloor), 2: max(6000.0, gridFloor), 3: max(6500.0, gridFloor), 4: max(10000.0, gridFloor), 5: max(13000.0, gridFloor)};
		SmmDietGridCandidate [int] cands; DietSettings [int] candSets; float [int] candFullVals;
		DietPlan [int] candPlans; SmmDietFit [int] candFits; string [int] candErrs;
		DietItem [int, int] candCons; DietSpec [int, int] candSpecs; float [int] candVapOpps;
		float b0Benefit = 0.0;
		float gridAvail = usePlanStop ? 0.0 : availTurns;
		boolean gridCanLive = pass1CanLive && room > 0.0 && pass1Lim > 0;
		string gridRefreshFn = gridCanLive ? "smmDietRefreshPlanPricesGrid" : "smmDietRefreshPlanPricesCacheOnly";
		string savedTier = gridCanLive ? smmPricegunContext() : smmPricegunSetContext("cacheonly");
		smmDietGridLiveCap = gridCanLive ? pass1Lim : 0;
		smmDietGridLiveBaseReqs = pass1StartReqs;
		smmDietGridLiveSpareFn = "smmDietSpareLive";
		try {
			for (int g = 0; g < count(labels); g++) {
				SmmDietGridCandidatePlan gp = smmDietPlanGridCandidate(g, opts, gridVs[g], baseVal, zeroMeatDrop, overdrunkNow, finish, room, gridRefreshFn, "smmDietSpareLive");
				DietSettings gSet = gp.settings; float gFullVal = gp.fullVal; DietPlan gPlan = gp.plan; SmmDietFit gFit = gp.fit;
				string gErr = smmDietVerifyPlanTerminal(gPlan, gSet, targetPhase, room, true, "smmDietSpareLive");
				SmmDietSpendDown gSd = smmDietFinishSpendDownFor(lastCall, gPlan.held, gPlan.stopAt, finish, finishHallowFloor, finishHallowBlocks);
				float gTodayTurns = smmDietPlanTodayTurns(gPlan);
				float gLateTurns = max(0.0, smmDietPlanTotalTurns(gPlan, kSmmDietLastPhase) - gTodayTurns);
				float gRollTurns = max(0.0, gLateTurns - smmDietPlanOverflowTurns(gPlan, gLateTurns));
				float gSinkTurns = smmDietPlanSinkTurns(gPlan, gSet, gLateTurns);
				float gCandToday = usePlanStop ? smmDietPostLabTodayTurns(availTurns, gTodayTurns, gPlan.stopAt, finishHallowFloor, finishHallowBlocks) : gTodayTurns;
				float gHallowTurns = usePlanStop ? smmDietPostLabHallowTurns(availTurns, gTodayTurns, gPlan.stopAt, finishHallowFloor, finishHallowBlocks) : to_float(gSd.hallowTurns);
				float gRollBase = usePlanStop
					? (smmDietPostLabRetained(availTurns, gTodayTurns, gPlan.stopAt, finishHallowFloor, finishHallowBlocks) - to_float(gSet.overdrunkTurns))
					: (finish ? to_float(gSd.retained - gSet.overdrunkTurns) : 0.0);
				float gRollGain = to_float(max(0, gSet.rolloverGain));
				float gCash = smmDietPlanPurchaseCost(smmDietPlanUnitsForPhase(gPlan, kSmmDietLastPhase), dietConsumables, "smmDietSpareLive");
				float gOwnedOpp = max(0.0, smmDietPlanTotalCost(gPlan, kSmmDietLastPhase) - gCash);
				float gBenefit = smmDietPlanNonAdvBenefit(gPlan, kSmmDietLastPhase, consistentRates, gSet.pvpValue, dietSemirareValue, finish ? rolloverFallback : todayFallback)
					+ smmDietPlanSinkBenefit(gSinkTurns, gSet);
				if (g == 0) b0Benefit = gBenefit;
				int gPostSpendLoss = smmDietGridRolloverLoss(finish, lastCall, finish ? smmDietProjectedRolloverLoss(gSd.retained, gPlan.late, gPlan.spread, gSet.overdrunkTurns, gSet.hasSink, gSet.rolloverGain) : 0);
				boolean gOk = smmDietGridCandidateValid(finish, gPlan.hasOverdrink, gFit.over, gErr, gPostSpendLoss);
				cands[g] = new SmmDietGridCandidate(labels[g], gridVs[g], gCandToday, gRollTurns, gCash, gOwnedOpp, g == 0 ? 0.0 : (b0Benefit - gBenefit), gOk, gRollBase, to_float(gSd.labTurns), gHallowTurns, gRollGain);
				candSets[g] = gSet; candFullVals[g] = gFullVal; candPlans[g] = gPlan; candFits[g] = gFit; candErrs[g] = gErr;
				foreach ci, ce in dietConsumables candCons[g, ci] = ce;
				foreach si, sp in dtoSpecs candSpecs[g, si] = sp;
				candVapOpps[g] = smmDietCandidateVaporOpp(ca.vaporReadyOpp, ca.vaporRubyTurns, ca.vaporRubyOpp, ca.vaporRubyCapRem, ca.vaporMallHeadroom, ca.vaporMallOpp, gridAvail, gCandToday, gCash);
			}
		} finally { smmDietGridLiveCap = 0; smmDietGridLiveSpareFn = "smmDietSpareLive"; smmPricegunSetContext(savedTier); }
		if (hasP1Uncached) {
			foreach uit in p1Uncached if (smmPricegunCachedResponse(uit) != "") remove p1Uncached[uit];
			pass1FinishUncached = count(p1Uncached);
		}
		winIdx = smmDietPickGridWinner(cands, curveSegs, rolloverSegs, gridAvail, 0.0, todayFallback, rolloverFallback, candVapOpps, rolloverUsesCurve, finishHallowFloor, gv2Seg, gv1Before);
		int buildIdx = winIdx >= 0 ? winIdx : 0;
		settings = candSets[buildIdx]; fullValue = candFullVals[buildIdx]; plan = candPlans[buildIdx]; fit = candFits[buildIdx];
		clear(dietConsumables); foreach ci, ce in candCons[buildIdx] dietConsumables[ci] = ce;
		clear(dtoSpecs); foreach si, sp in candSpecs[buildIdx] dtoSpecs[si] = sp; dtoSpecCount = count(dtoSpecs);
		termErr = smmDietGridExecutionError(winIdx, candErrs[buildIdx]);
		if (winIdx >= 0) {
			float winNet = smmDietGridIncrementalNet(cands[winIdx], cands[0], curveSegs, rolloverSegs, gridAvail, 0.0, todayFallback, rolloverFallback, candVapOpps[winIdx], candVapOpps[0], rolloverUsesCurve, finishHallowFloor, gv2Seg, gv1Before);
			print("Crimbo grid selected " + labels[winIdx] + " (V=" + round(gridVs[winIdx]) + ", net "
				+ (winNet >= 0.0 ? "+" : "") + smmDietFmt(winNet) + " vs B0).", "blue");
		} else {
			print("Crimbo grid: no valid candidate passed cache-only terminal verification; blocking execution (" + termErr + ").", "red");
		}
	} else {
		settings = smmDietInitSettings(opts, overdrunkNow);
		fullValue = settings.advValue;
		smmDietBuildConsumables(settings.excluded, settings.luckyWanted, settings.effectRates, smmDietAllowRolloverEffectBonus(settings), settings.organs[2], settings.organs[0], settings.organs[1]);
		plan = smmDietPlanDay(settings, finish);

		// Historical prices can be stale: re-check live mall prices for everything
		// the plan uses, and re-plan until those prices stop changing. The same
		// pass holds each planned purchase to its average sale price, and the whole
		// plan to the diet's budget for the day.
		fit = smmDietFitPlan(plan, settings, finish, room, refreshFn, "smmDietSpareLive");
		plan = fit.plan;
		if (refreshFn != "") {
			termErr = smmDietVerifyPlanTerminal(plan, settings, targetPhase, room, false, "smmDietSpareLive");
			if (termErr != "" && (smmPricegunDown() || termErr.starts_with("unverified_price:"))) {
				usedCacheFallback = true;
				// Rebuild once with a cache-only validation callback (enforcing smmDietAverageRule),
				// then re-validate strictly from cache so no unverified/invalid plan executes.
				fit = smmDietFitPlan(plan, settings, finish, room, "smmDietRefreshPlanPricesCacheOnly", "smmDietSpareLive");
				plan = fit.plan;
				termErr = smmDietVerifyPlanTerminal(plan, settings, targetPhase, room, true, "smmDietSpareLive");
			}
		} else if (executing) {
			termErr = smmDietVerifyPlanTerminal(plan, settings, targetPhase, room, true, "smmDietSpareLive");
		}
	}
	string execBlock = smmDietExecuteBlockReason(finish, executing, plan.hasOverdrink, smmDietMuseumCreditError, hasCurve, winIdx, termErr, fit.over);
	if (pass1FinishUncached >= 0)
		smmDietMaybeUpdateFinishReserveCount(pass1FinishUncached, pass1FillBase, finish, executing && execBlock == "", refreshFn != "", false, termErr, fit.over, fit.ownedOnly);
	else
		smmDietMaybeUpdateFinishReserve(plan, settings, finish, executing && execBlock == "", refreshFn != "", usedCacheFallback, termErr, fit.over, fit.ownedOnly, "smmDietSpareLive");
	string budgetNote = "Diet budget: " + smmDietFmt(max(0, budget - spentToday)) + " of " + smmDietFmt(budget) + " meat left today (smm.diet.budget, or budget=N), so this plan ";
	if (fit.ownedOnly) print(budgetNote + "buys nothing and uses only what is owned.", "orange");
	else if (settings.advValue < fullValue) print(budgetNote + "values an adventure at " + smmDietFmt(settings.advValue) + " meat instead of " + smmDietFmt(fullValue) + ".", "orange");

	smmDietPrintPlan(plan, settings, finish);
	// smmdaily's garbo.final stops at this many adventures before the nightcap.
	// fillBase omits phase 3 gear and phase 4 overdrink, so it leaves stopAt alone.
	// A last-call finish plans with no overdrunk turns: its stop point is not the day's.
	if ((!settings.fillBase || finish) && !lastCall && execBlock == "" && termErr == "") set_property("_smm.diet.stopAt", to_string(max(0, plan.stopAt)));
	if (smmDietMuseumCreditError != "" && !executing) {
		print("Warning: persisted Museum credit reconciliation failed (" + smmDietMuseumCreditError + "); planning only.", "orange");
	}
	if (finish) {
		// Stage 1: read-only preflight (ZERO purchases before excess <= 0).
		if (execBlock != "") {
			if (execBlock == "no_overdrink") print("Not finishing: plan has no overdrink.", "red");
			else if (execBlock == "over_budget") print("Diet budget: this plan buys about " + smmDietFmt(fit.toBuy) + " meat of items, with " + smmDietFmt(spentToday) + " already spent today and a budget of " + smmDietFmt(budget) + " (smm.diet.budget, or budget=N). Nothing is bought or consumed.", "red");
			else print("Not finishing: preflight failed (" + execBlock + "). Nothing is bought or consumed.", "red");
			smmDietEmitFinishStatus("failed:" + execBlock);
			return;
		}
		// Validate post-spend-down rollover outcome at planned post-spend-down
		// adventures so a currently excessive adventure count emits need_spend_down.
		int plannedHeld = smmDietFinishSpendDown(plan.held, plan.stopAt, true, finishHallowFloor, finishHallowBlocks).retained;
		string preflight = smmDietFinishPreflightFrom(lastCall, plan.held, plan.stopAt, plannedHeld, plan.late, plan.spread, settings.overdrunkTurns, settings.hasSink, settings.rolloverGain);
		if (lastCall) {
			print(smmDietLastCallNote(plan.held, settings.rolloverGain, plan.overflow, plan.lapse, settings), "blue");
		} else if (preflight != "ok") {
			int excess = plan.held - plan.stopAt;
			print("Not finishing yet: you hold " + plan.held + " adventures, " + excess + " more than the stop point (" + plan.stopAt
				+ "); they are worth more spent sober than overdrunk after the nightcap. Spend " + excess + " more (call diet.ash turngen first if phase 2 is left), then run finish again"
				+ " (or finish lastcall when no sober turn is left: the nightcap is drunk and the excess burned overdrunk).", "red");
			smmDietEmitFinishStatus(preflight);
			return;
		} else {
			int lost = smmDietProjectedRolloverLoss(plan.held, plan.late, plan.spread, settings.overdrunkTurns, settings.hasSink, settings.rolloverGain);
			if (lost > 0) print("The nightcap is drunk anyway (#542): about " + lost + " of its adventures pass " + kSmmDietCap
				+ " at rollover, with no overdrunk sink to spend them on.", "orange");
		}
	} else if (execBlock != "") {
		if (execBlock == "over_budget") print("Diet budget: this plan buys about " + smmDietFmt(fit.toBuy) + " meat of items, with " + smmDietFmt(spentToday) + " already spent today and a budget of " + smmDietFmt(budget) + " (smm.diet.budget, or budget=N). Nothing is bought or consumed.", "red");
		else print("Not executing: preflight failed (" + execBlock + "). Nothing is bought or consumed.", "red");
		smmDietEmitRunStatus("failed:" + execBlock);
		return;
	}
	if (fit.over) {
		print("Diet budget: this plan buys about " + smmDietFmt(fit.toBuy) + " meat of items, with " + smmDietFmt(spentToday) + " already spent today and a budget of "
			+ smmDietFmt(budget) + " (smm.diet.budget, or budget=N).", "red");
		return;
	}
	smmDietBudgetRoom = max(0, budget - spentToday);
	if (finish) smmDietExecute(plan, settings, kSmmDietLastPhase);
	else if (smmDietOpt(opts, "turngen")) smmDietExecute(plan, settings, 2);
	else if (smmDietOpt(opts, "execute")) smmDietExecute(plan, settings, 1);
}

void smmDietMain(string args) {
	string [string] opts = smmDietParseArgs(args);
	string tier = (opts contains "pgtier") ? opts["pgtier"] : (smmDietOpt(opts, "finish") ? "finish" : "normal");
	string prevTier = smmPricegunSetContext(tier);
	try {
		// #435: after a short buy at finish, plan again (the item is now in
		// _smm.diet.shortItems). Each pass is a whole new run of the command.
		for (int replans = 0; ; replans++) {
			smmDietReplanShort = false;
			smmDietMainBody(opts);
			if (!smmDietShouldReplanShort(smmDietReplanShort, replans)) break;
			print("Planning the finish again without the item that could not be bought.", "blue");
		}
	}
	finally {
		smmPricegunSetContext(prevTier);
		smmPricegunFlush();
	}
}
