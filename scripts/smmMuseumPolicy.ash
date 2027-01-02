import <smmCraftLedger.ash>
import <smmUtils.ash>
import <smmRunReserve.ash>
import <smmResourcePlanner.ash>
import <smmDailyCrimboCloseRules.ash>
import <smmPickaxeLedger.ash>

// Museum rank #1 is preferred; top ten is an intermediate acceptable result.
// Rankings come from the Museum ranking store in smmUtils.ash (kept across days,
// renewed oldest-first by "dc refresh"), never from old case counts.
record SmmMuseumGoal {
    boolean known;
    int first;
    int first_minimum;
    int tenth;
    int keep; // copies kept from being spent: first, or first place + 50% for a scarce item
};

SmmMuseumGoal [item] smmMuseumGoals;
int [item] smmMuseumKeeps;
boolean smmMuseumSpendAllowed(item it) { return get_property("smm.IR.museumSpend." + it.to_int()) == "true"; }

boolean smmMuseumCacheOnly = false;

boolean smmMuseumSetCacheOnly(boolean on) {
    boolean prev = smmMuseumCacheOnly;
    smmMuseumCacheOnly = on;
    return prev;
}

// Offline tests only (tests/ash/smmMuseumPolicyTest.ash): fixed Display Case and
// held counts in place of the game's. Never set by a production caller.
boolean smmMuseumTestMode = false;
int [item] smmMuseumTestDisplay;
int [item] smmMuseumTestHeld; // inventory + closet + storage
string [int] smmMuseumTestPause; // smm.IR.museumPause.<item ID>: settings do not exist logged out
string [string] smmMuseumTestSettings; // the keep-or-sell settings (#599), by name

int smmMuseumDisplay(item it) { return smmMuseumTestMode ? smmMuseumTestDisplay[it] : display_amount(it); }

boolean smmMuseumEnabled() { return get_property("smm.IR.museum")!="false"; }

// Expiring items — quest items, rollover-expiring items ("Lasts Until Rollover"),
// and perishable items ("perishable" attribute) — are excluded from Museum /
// Display Case consideration (Sacha, 2027-01-02).
boolean smmMuseumItemExpiringFrom(boolean isQuest, boolean lastsUntilRollover, string [int] attrs) {
    if (isQuest || lastsUntilRollover) return true;
    foreach i, attr in attrs if (attr.to_lower_case() == "perishable") return true;
    return false;
}

boolean smmMuseumItemExpiring(item it) {
    if (it == $item[none]) return false;
    return smmMuseumItemExpiringFrom(it.quest, boolean_modifier(it, "Lasts Until Rollover"), it.attributes);
}

boolean smmMuseumDisplayable(item it) {
    return it != $item[none] && is_displayable(it) && !smmMuseumItemExpiring(it);
}

int [int,string] smmMuseumLookup(item it) { return lookupCollection(it,false); }


SmmMuseumGoal smmMuseumBounds(int [int,string] rankings, string player, int buffer_size) {
    SmmMuseumGoal goal;
    if (!isValidTop10List(rankings)) return goal;
    int [int] others;
    foreach rank, name, amount in rankings if (name.to_lower_case()!=player.to_lower_case()) others[count(others)]=amount;
    sort others by value;
    int strongest=count(others)>0 ? others[count(others)-1] : 0;
    goal.known=true;
    goal.first=max(1,strongest+max(1,buffer_size));
    goal.first_minimum=strongest+1;
    goal.tenth=count(others)>=10 ? others[count(others)-10]+1 : 1;
    return goal;
}

SmmMuseumGoal smmMuseumGoal(item it) {
    SmmMuseumGoal goal;
    if (!smmMuseumEnabled() || !smmMuseumDisplayable(it)) return goal;
    if (smmMuseumGoals contains it) return smmMuseumGoals[it];
    int [int,string] rankings=smmMuseumCachedCollection(it);
    // The stored ranking is used whatever its age ("dc refresh" renews the oldest).
    // Only an item never looked up costs a request; cache-only callers (smmdaily
    // decisions) skip the lookup and treat unseen items conservatively as unknown.
    if (!isValidTop10List(rankings) && !smmMuseumStored(it)) {
        if (smmMuseumCacheOnly) return goal;
        rankings=smmMuseumLookup(it);
    }
    int buffer_size=get_property("smm.IR.museumBuffer")=="" ? 11 : max(1,get_property("smm.IR.museumBuffer").to_int());
    if (get_property("smm.IR.museumBuffer")=="" && get_property("smm.dcOvershootAmount")!="") buffer_size=max(1,get_property("smm.dcOvershootAmount").to_int());
    goal=smmMuseumBounds(rankings,my_name(),buffer_size);
    // Nobody displays it: there is no list, but the targets are known.
    if (!goal.known && smmMuseumNobodyHas(it)) { goal.known=true; goal.first=buffer_size; goal.first_minimum=1; goal.tenth=1; }
    // Untradeable and uncraftable: keep first place + 50% (KoLUtils smmMuseumScarceTarget, Sacha 2026-12-15).
    goal.keep=goal.known && smmMuseumScarce(it) ? smmMuseumScarceTarget(goal.first,goal.first_minimum-1) : goal.first;
    smmMuseumGoals[it]=goal;
    return goal;
}

// Top 1 + 50% threshold for Museum protection/exemption retirement (Sacha, 2027-01-01).
int smmMuseumTop1Plus50Target(SmmMuseumGoal goal) {
    if (!goal.known) return 0;
    return smmMuseumScarceTarget(goal.first, max(0, goal.first_minimum - 1));
}

// Threshold tier for Museum protections and paid-grind exemptions (Sacha, 2027-01-01):
//   "full"   unknown rank or Display Case below top 1 (first_minimum)
//   "relax"  Display Case at or above top 1, below top 1 + 50%
//   "remove" Display Case at or above top 1 + 50%
string smmMuseumProtectionTierFrom(boolean known, int displayed, int firstMin, int top1Plus50) {
    if (!known || firstMin <= 0) return "full";
    if (displayed >= max(firstMin, top1Plus50)) return "remove";
    if (displayed >= firstMin) return "relax";
    return "full";
}

string smmMuseumProtectionTier(item it) {
    // Fail closed ("full") when Museum checks are off or the item is not
    // displayable so callers such as the garbo fence never drop non-Museum items.
    if (!smmMuseumEnabled() || !smmMuseumDisplayable(it)) return "full";
    boolean prev=smmMuseumSetCacheOnly(true);
    try {
        SmmMuseumGoal goal=smmMuseumGoal(it);
        if (!goal.known) return "full";
        return smmMuseumProtectionTierFrom(true, smmMuseumDisplay(it), goal.first_minimum, smmMuseumTop1Plus50Target(goal));
    } finally {
        smmMuseumSetCacheOnly(prev);
    }
}

// The Museum's Meat price, c* (docs/daily-script-plan.md 4.1): Meat per point
// of the last Display Case gap the spending step bought, recorded in
// smm.museum.placePrice. A gap is one milestone (to the top ten, or from there
// to first place), worth half a point, so a milestone is worth c*/2. An
// explicit smm.IR.museumRankValue wins; with neither, one turn's value.
float smmMuseumRankValue(string explicit, string placePrice, float turnValue) {
    if (explicit != "") return max(0, explicit.to_float());
    if (placePrice.is_integer() && placePrice.to_int() > 0) return placePrice.to_int() / 2.0;
    return max(0, turnValue);
}

float smmMuseumRankValue() {
    return smmMuseumRankValue(get_property("smm.IR.museumRankValue"), get_property("smm.museum.placePrice"), kTurnValue);
}

// Operating copies kept out of the Display Case: an explicit
// smm.IR.keepItem.<id> replaces the default keep (saveAmount), and a run
// reserve (data/smm-run-reserve.txt) is never displayed (Sacha, 2026-12-14).
int smmMuseumKeepFrom(string explicit, int runReserve, int defaultKeep) {
    return max(max(0,runReserve),explicit!="" ? explicit.to_int() : defaultKeep);
}

int smmMuseumKeep(item it) {
    string explicit=get_property("smm.IR.keepItem."+it.to_int());
    if (explicit!="") return smmMuseumKeepFrom(explicit,smmRunReserve(it),0);
    if (!(smmMuseumKeeps contains it)) smmMuseumKeeps[it]=smmMuseumKeepFrom("",smmRunReserve(it),saveAmount(it));
    return smmMuseumKeeps[it];
}

// Per-item Museum pause (#579, #590): smm.IR.museumPause.<item ID>.
//   buy    smmSpend never buys the item, on any path. Owned copies are still
//          deposited, and a surplus can still be listed.
//   all    no automatic step deposits the item, and the Display Case
//          portfolio neither buys nor lists it. Other smmSpend purchases (the
//          buy map, a guarded buy) still go through.
//   top10  the same as all, but only once the case holds the top ten. Until
//          then copies are deposited, and the portfolio buys only the gap to
//          the top ten, never toward first place.
//   sell   every level at once: never bought, never deposited (#613: visit
//          goods that fail the 700,000 rule at both milestones).
// Owned copies still count as stock (smmMuseumStock) and can still be used or
// sold by hand. "off" lifts a default; blank uses it. Any other value counts
// as every level at once, so a typo neither buys nor deposits.
// The Black and White Apron Meal Kit is paused by default ("buy"): its first
// place is over 45,000 copies past second, with no place in between.
int kSmmMuseumApronKit = 11472;
// So is the workshed plan's do-not-buy list (#609; docs/slot-plans/workshed.md
// 6.2 and workshed-council/display-case-snapshot.md): goods the plan sells or
// burns, or whose missing copies it buys only by hand ("buy"), and goods it
// stops at the top ten with nothing to buy ("top10"). #613 made four "sell":
// the plan sells them, and "buy" would still let the route deposit them. By item ID, so that an
// item an older KoLmafia does not know cannot stop the script compiling.
// And the drops of the rose maze's monsters, whose first lookup would otherwise
// let the route deposit them (#596; docs/slot-plans/garden.md section 7): the
// black thorn key until the chest trial or campaign is over, the statuary chunk
// until the Weeping Cherub Statue is hatched, the pentacle past the top ten.
string [int] kSmmMuseumPauseDefaults = {
    kSmmMuseumApronKit: "buy",
    // Cold medicine cabinet
    10829: "top10", // Extrovermectin
    10828: "top10", // Homebodyl
    10831: "top10", // Fleshazole
    10827: "top10", // Doc's Medical-Grade Wine
    10838: "top10", // Doc's Special Reserve Wine
    10820: "top10", // bowl of prescription candy
    10833: "top10", // anti-freeze cream
    10832: "top10", // anti-burn cream
    10835: "top10", // anti-odor cream
    10837: "top10", // anti-pain cream
    10824: "sell", // Doc's Fortifying Wine
    10825: "sell", // Doc's Smartifying Wine
    10826: "sell", // Doc's Limbering Wine
    // TakerSpace
    11695: "sell", // packaged luxury garment
    // Hell's Bell Choir: all 16 products, until their prices settle
    12398: "buy", // steak Tartarus
    12399: "buy", // Sheolive bread
    12400: "buy", // Discuit
    12401: "buy", // Hades Bee's Knees
    12402: "buy", // Manhabbadon
    12403: "buy", // Vesperebus
    12404: "buy", // Hellish gimp mask
    12405: "buy", // Hellish harness
    12406: "buy", // Hellish chaps
    12407: "buy", // Hellish face-knife
    12408: "buy", // Hellish pocketwatch
    12409: "buy", // Hellish poppet
    12410: "buy", // Hellish swizzle stick
    12411: "buy", // Hellish bib
    12412: "buy", // Hellish belt
    12413: "buy", // Hellish lip coil
    // Train ores, food and booze
    3698: "buy", // velcro ore
    1675: "buy", // cardboard ore
    641: "buy", // toast
    787: "buy", // bottle of rum
    328: "buy", // bottle of whiskey
    238: "buy", // bottle of vodka
    1004: "buy", // bottle of tequila
    237: "top10", // bottle of gin
    1005: "top10", // boxed wine
    // Train candies: the copies held reach the top ten
    3451: "top10", // cotton candy smidgen
    3455: "top10", // cotton candy bale
    3450: "top10", // cotton candy pinch
    1346: "top10", // Sugar Cog
    1767: "top10", // pack of chewing gum
    4152: "top10", // Elvish delight
    5476: "top10", // gummi salamander
    298: "top10", // lime-and-chile-flavored chewing gum
    // Train candies: the copies missing for the top ten are bought by hand
    300: "buy", // jabanero-flavored chewing gum
    4341: "buy", // BitterSweetTarts
    1161: "buy", // pile of candy
    297: "buy", // tamarind-flavored chewing gum
    5455: "buy", // green gummi ingot
    5456: "buy", // yellow gummi ingot
    1344: "buy", // Gummi-Gnauga
    5454: "buy", // red gummi ingot
    4340: "buy", // Piddles
    2307: "buy", // lavender candy heart
    912: "buy", // pixellated candy heart
    4192: "buy", // sugar shard
    // Train candies: sold, or kept for use (white candy heart)
    4342: "buy", // Polka Pop
    2305: "buy", // pink candy heart
    2309: "buy", // green candy heart
    2304: "buy", // white candy heart
    2308: "buy", // yellow candy heart
    2306: "buy", // orange candy heart
    905: "buy", // Yummy Tummy bean
    1163: "buy", // marzipan skull
    911: "buy", // Senior Mints
    2088: "buy", // Daffy Taffy
    908: "buy", // Cold Hots candy
    907: "buy", // Mr. Mediocrebar
    906: "buy", // Rock Pops
    // Black rose maze
    12331: "all", // black thorn key
    12333: "all", // statuary chunk
    12332: "top10", // black rose pentacle
    // Garden goods with another use first (#599; garden.md section 7)
    9187: "all", // cashew: until the owned ones are spent at the Thanksgiving shop
    10490: "all", // mushroom slab: until Mushroom Masquerade is claimed or declined
    // Guard tower drops (#515, #705): held for inventory, not cased
    12529: "all", // demonhorn cap
    12534: "all", // double-ended trumpet
    12535: "all", // d3-99
    // Dec 23-26 Crimbo items (#703): held in inventory until used/investigated
    // (demon cuticle 12532 unpaused #824: Abuela Crimbo is once-ever; deposit into DC)
    12522: "all", // infernal shaker
    12520: "all"  // encoded tattoo
};
string smmMuseumPauseDefault(int id) { return kSmmMuseumPauseDefaults contains id ? kSmmMuseumPauseDefaults[id] : ""; }
string smmMuseumPauseFrom(string explicit, string byDefault) {
    string level=explicit.to_lower_case();
    if (level=="") return byDefault;
    return level=="off" ? "" : level;
}

// ---------------------------------------------------------------------------
// F7's keep-or-sell test (#599; docs/slot-plans/garden.md sections 7 and 10),
// for the items of section 7's pause table only and only while
// smm.IR.keepOrSell is true. Every other item behaves as without it.
//
// A step (the top ten, or first place) is kept while every copy still missing
// from the case, at its sale price, costs at most half the steady c*. Kept
// copies are deposited up to that step and no further; of a step marked
// "sell" nothing is deposited automatically and the portfolio lists the
// copies. The starting answers are Sacha's (2026-12-25); an answer changes
// only after the test gave the other one on three buying days in a row.
//   keep!  the top ten is kept at any price; first place starts as "sell"
//   sell   both steps start as "sell" (Mu, Stooper, and every paused item the
//          questions do not name)
//   shop   an approved Thanksgiving shop place: always kept, filled from owned
//          copies only, once they reach the top ten; never bought or listed
//   hold   immense mushrooms: untradeable, used for breakdowns past the top ten
string [int] kSmmKeepSellItems = {
    11101: "keep!", // groveling gravel
    11107: "keep!", // whet stone
    11104: "keep!", // milestone
    11102: "keep!", // fruity pebble
    11105: "keep!", // bolder boulder
    11108: "keep!", // hard rock
    11103: "keep!", // lodestone
    11106: "keep!", // molehill mountain
    11109: "keep!", // strange stalagmite
    9183: "keep!", // cornucopia
    9187: "keep!", // cashew
    9175: "keep!", // thanksgiving turkey
    10490: "keep!", // mushroom slab
    9807: "keep!", // Unspeakachu
    9808: "sell", // Stooper
    9812: "sell", // Mu
    9809: "sell", // Disgeist
    9810: "sell", // Bowlet
    9811: "sell", // Cornbeefadon
    9761: "sell", // Poke-Gro fertilizer
    10488: "sell", // colossal free-range mushroom
    9814: "sell", // Egnaro berry
    12333: "sell", // statuary chunk
    12332: "sell", // black rose pentacle
    10498: "sell", // pristine piranha seed
    12331: "sell", // black thorn key
    12327: "sell", // pressed black garden rose
    9162: "shop", // mini-marshmallow dispenser
    9163: "shop", // glass casserole dish
    9164: "shop", // stuffing fluffer
    9165: "shop", // can opener
    9166: "shop", // turkey blaster
    9167: "shop", // glass pie plate
    9168: "shop", // potato masher
    9169: "shop", // gravy boat
    10487: "hold" // immense free-range mushroom
};
int kSmmKeepSellDays = 3; // buying days in a row before an answer changes
int kSmmKeepSellFertilizer = 9761;

// Pause levels the test gives. They are not settings: typed into
// smm.IR.museumPause they count as an unknown value.
string kSmmPauseKeepTen = "test: keep the top ten"; // deposits to the top ten; the rest is for sale
string kSmmPauseSell = "test: sell";                // no deposit; every copy is for sale
string kSmmPauseShop = "test: owned stock only";    // deposits that close the top ten; never bought or listed
string kSmmPauseInUse = "in use";                   // never bought, deposited or listed
boolean smmMuseumPauseTested(string pause) { return pause==kSmmPauseKeepTen || pause==kSmmPauseSell; }
// Levels that deposit up to the top ten and no further.
boolean smmMuseumPauseToTen(string pause) { return pause=="top10" || pause==kSmmPauseKeepTen || pause==kSmmPauseShop; }

string smmMuseumTestedSetting(string name) { return smmMuseumTestMode ? smmMuseumTestSettings[name] : get_property(name); }
boolean smmKeepSellOn() { return smmMuseumTestedSetting("smm.IR.keepOrSell")=="true"; }

// The stored state of one step's answer: "<answer>:<run>:<yyyyMMdd>:<result>".
// run counts the buying days in a row before that day whose result was the
// other answer; the day's own result is folded in when the state is read, so
// a second pass on the same day replaces it instead of counting twice.
record SmmKeepSellState { string answer; int run; int day; string result; };
SmmKeepSellState smmKeepSellParse(string start, string stored) {
    SmmKeepSellState state;
    state.answer=start;
    string [int] parts=split_string(stored,":");
    if (count(parts)!=4 || (parts[0]!="keep" && parts[0]!="sell") || !parts[1].is_integer() || !parts[2].is_integer()) return state;
    state.answer=parts[0]; state.run=max(0,parts[1].to_int()); state.day=parts[2].to_int(); state.result=parts[3];
    return state;
}
// The state after its last day. No result (no known price) breaks the run.
SmmKeepSellState smmKeepSellFold(SmmKeepSellState state) {
    SmmKeepSellState next;
    next.answer=state.answer; next.day=state.day;
    if ((state.result=="keep" || state.result=="sell") && state.result!=state.answer) {
        next.run=state.run+1;
        if (next.run>=kSmmKeepSellDays) { next.answer=state.result; next.run=0; }
    }
    return next;
}
string smmKeepSellAnswerFrom(string start, string stored) { return smmKeepSellFold(smmKeepSellParse(start,stored)).answer; }
string smmKeepSellNext(string start, string stored, int day, string result) {
    SmmKeepSellState state=smmKeepSellParse(start,stored);
    if (state.day>day) return stored;
    if (state.day<day) state=smmKeepSellFold(state);
    // split_string drops an empty last field, so no result is stored as "-".
    return state.answer+":"+state.run+":"+day+":"+(result=="" ? "-" : result);
}
// The test itself: "" when the price or the steady c* is unknown.
string smmKeepSellResult(int missing, float price, int steady) {
    if (price<=0 || steady<=0) return "";
    return max(0,missing)*price<=steady/2.0 ? "keep" : "sell";
}
string smmKeepSellStart(string row, boolean toTen) { return toTen && row=="keep!" ? "keep" : "sell"; }
// Whether the test may change this step: not a top ten kept at any price, nor
// a shop place or a held item.
boolean smmKeepSellTested(string row, boolean toTen) { return row=="sell" || (row=="keep!" && !toTen); }
string smmKeepSellKey(int id, boolean toTen) { return "smm.IR.keepSell."+id+(toTen ? ".ten" : ".first"); }
string smmKeepSellAnswer(int id, boolean toTen) {
    string row=kSmmKeepSellItems[id];
    string start=smmKeepSellStart(row,toTen);
    return smmKeepSellTested(row,toTen) ? smmKeepSellAnswerFrom(start,smmMuseumTestedSetting(smmKeepSellKey(id,toTen))) : start;
}
// The pause level an item's answers give. "" (first place kept) is no pause.
string smmKeepSellLevelFrom(string row, boolean belowTen, string ten, string first) {
    if (row=="shop") return kSmmPauseShop;
    if (row=="hold") return "top10";
    if (belowTen && ten=="sell") return kSmmPauseSell;
    if (first=="keep") return "";
    return belowTen ? kSmmPauseKeepTen : kSmmPauseSell;
}
string smmKeepSellLevel(item it) {
    int id=it.to_int();
    // An item never looked up is below the top ten as far as anybody knows;
    // asking the Museum here would be a hidden request.
    boolean belowTen=true;
    if ((smmMuseumGoals contains it) || (!smmMuseumTestMode && smmMuseumStored(it))) {
        SmmMuseumGoal goal=smmMuseumGoal(it);
        belowTen=!goal.known || smmMuseumDisplay(it)<min(goal.first,goal.tenth);
    }
    return smmKeepSellLevelFrom(kSmmKeepSellItems[id],belowTen,smmKeepSellAnswer(id,true),smmKeepSellAnswer(id,false));
}

// Fertilizer used on the tall grass (F7 question 5, approved 2026-12-25) is
// neither bought, listed nor deposited, whatever its pause says.
boolean smmMuseumInUse(int id) {
    return id==kSmmKeepSellFertilizer && smmMuseumTestedSetting("smm.IR.museumSpend."+id)=="true"
        && smmMuseumTestedSetting("smm.IR.gardenGrassStop")!="true";
}

// The item's pause: its setting, or a default. With neither (or "off", or the
// default "top10" that only waited for the answer) the test decides.
string smmMuseumPause(item it) {
    int id=it.to_int();
    if (smmMuseumInUse(id)) return kSmmPauseInUse;
    string stored=smmMuseumTestMode ? smmMuseumTestPause[id] : get_property("smm.IR.museumPause."+id);
    string level=smmMuseumPauseFrom(stored,smmMuseumPauseDefault(id));
    if (stored!="" && (smmMuseumPauseTested(level) || level==kSmmPauseShop)) return "unknown"; // a level only the test gives
    boolean waits=level=="" || (stored=="" && level=="top10");
    return waits && (kSmmKeepSellItems contains id) && smmKeepSellOn() ? smmKeepSellLevel(it) : level;
}
// Whether the level stops every smmSpend purchase: "buy", and any unknown value.
boolean smmMuseumPauseBlocksBuy(string pause) { return pause!="" && pause!="all" && pause!="top10" && !smmMuseumPauseTested(pause); }
// Whether the level can stop deposits: "all", "top10" and any unknown value.
boolean smmMuseumPauseStopsDeposits(string pause) { return pause!="" && pause!="buy"; }
// The Display Case count automatic deposits may reach under the pause, never
// above first place: first place with no pause or "buy", the top ten for
// "top10", and the current case (nothing more) for "all" or an unknown value.
int smmMuseumPauseTargetFrom(string pause, int first, int tenth, int display) {
    if (!smmMuseumPauseStopsDeposits(pause)) return first;
    if (smmMuseumPauseToTen(pause)) return min(first,tenth);
    return min(first,display);
}
int smmMuseumStock(item it);
int smmMuseumPauseTarget(item it, SmmMuseumGoal goal) {
    string pause=smmMuseumPause(it);
    int display=smmMuseumDisplay(it);
    int target=smmMuseumPauseTargetFrom(pause,goal.first,goal.tenth,display);
    // A shop place takes copies only once the owned ones reach it: a deposit
    // cannot be undone, and none is bought to finish the place.
    if (pause==kSmmPauseShop && display+smmMuseumStock(it)<target) return min(target,display);
    return target;
}
// Whether the pause holds now, stopping deposits, portfolio purchases and
// listings: "all" (or an unknown value) always, "top10" once the case holds
// the top ten (or first place, if that takes fewer copies).
boolean smmMuseumPauseHoldsFrom(string pause, int display, int tenth) {
    if (!smmMuseumPauseStopsDeposits(pause) || smmMuseumPauseTested(pause)) return false; // the test lists what it does not keep
    if (pause=="top10") return display>=tenth;
    return true;
}
boolean smmMuseumPauseHolds(item it, SmmMuseumGoal goal) {
    return smmMuseumPauseHoldsFrom(smmMuseumPause(it),smmMuseumDisplay(it),min(goal.first,goal.tenth));
}

// Dynamic inventory-only floor (#703): copies that must stay in inventory
// (never satisfied by closet/storage and never counted as depositable stock).
// Computed outside smmMuseumKeeps so state changes take effect immediately;
// short-circuits by item ID before any $familiars[] scan.
int smmMuseumMinInventoryFloor(item it) {
    if (it==$item[none]) return 0;
    string pending=smmMuseumTestedSetting(kSmmPXGemPendingKey);
    if (smmPXGemPendingBlocksItem(pending,it.name)) return smmMuseumTestMode ? smmMuseumTestHeld[it] : item_amount(it);
    int id=it.to_int();
    if (id==12415) { // Crimbonium pickaxe: keep ledger-held copies in inventory
        return max(0,smmMuseumTestedSetting(kSmmPXHeldKey).to_int());
    }
    if (id==12426) { // Hellish tattoo: keep 1 while D3 close list is not off (regardless of closeTattooSeen)
        return smmDCCModeFrom(smmMuseumTestedSetting("smm.daily.crimboCloseBuy"))!="off" ? 1 : 0;
    }
    if (id==12431 || id==12436 || id==12441 || id==12446 || id==12451) { // 5 D3 sinners
        if (smmDCCModeFrom(smmMuseumTestedSetting("smm.daily.crimboCloseBuy"))=="off") return 0;
        return smmDCCHaveFamiliarFrom(it) ? 0 : 1;
    }
    if (id==12533) { // gift-wrapping scissors: keep 1 until Crimbo ends
        string today=(smmMuseumTestMode && (smmMuseumTestSettings contains "_test.today")) ? smmMuseumTestSettings["_test.today"] : smmGameDate();
        string eventEnd=smmMuseumTestedSetting("smm.daily.crimboEventEnd");
        if (eventEnd=="") eventEnd=kSmmDCEventEndDefault;
        string storeClosed=smmMuseumTestedSetting(kSmmDCStoreClosedKey);
        return smmDCSEventEndedFrom(today,eventEnd,storeClosed!="") ? 0 : 1;
    }
    return 0;
}

int smmMuseumDepositKeep(item it) {
    if (it.to_int()==12415) return smmMuseumKeep(it)+smmMuseumMinInventoryFloor(it);
    return max(smmMuseumKeep(it),smmMuseumMinInventoryFloor(it));
}

int smmMuseumStock(item it) {
    // Keep worn gear and shop listings out of committed Display Case stock.
    int held=smmMuseumTestMode ? smmMuseumTestHeld[it] : item_amount(it)+closet_amount(it)+storage_amount(it);
    return max(0,held-smmMuseumDepositKeep(it));
}

// The case count we collect toward: first place, or the kept step of an item
// the keep-or-sell test governs (#599). Its copies past that are for sale.
int smmMuseumWanted(item it, SmmMuseumGoal goal) {
    return smmMuseumPauseTested(smmMuseumPause(it)) ? smmMuseumPauseTarget(it,goal) : goal.first;
}

int smmMuseumMissing(item it, SmmMuseumGoal goal) {
    return goal.known ? max(0,smmMuseumWanted(it,goal)-smmMuseumDisplay(it)-smmMuseumStock(it)) : 0;
}

boolean smmMuseumNeedsCopy(item it) {
    if (!smmMuseumEnabled() || !smmMuseumDisplayable(it)) return false;
    SmmMuseumGoal goal=smmMuseumGoal(it);
    // A paused item needs no copy past what its pause lets the case take (#590).
    string pause=smmMuseumPause(it);
    if (!goal.known) return smmMuseumPauseToTen(pause) || !smmMuseumPauseStopsDeposits(pause);
    return smmMuseumPauseTarget(it,goal)-smmMuseumDisplay(it)-smmMuseumStock(it)>0;
}

float smmMuseumMoney(item it, int quantity, float sale, float replacement) {
    if (quantity<=0) return 0;
    if (!smmMuseumEnabled()) return quantity*sale;
    SmmMuseumGoal goal=smmMuseumGoal(it);
    if (!goal.known || replacement<=0) return quantity*sale;
    int direct=min(quantity,smmMuseumMissing(it,goal));
    // A copy is either retained (avoided purchase) or sold, never both.
    return direct*max(sale,replacement)+(quantity-direct)*sale;
}

float smmMuseumInput(item it, int quantity, float sale, float replacement) {
    if (!smmMuseumEnabled() || !smmMuseumDisplayable(it)) return quantity*sale;
    SmmMuseumGoal goal=smmMuseumGoal(it);
    int wanted=smmMuseumPauseTested(smmMuseumPause(it)) ? smmMuseumPauseTarget(it,goal) : max(goal.first,goal.keep);
    int surplus=goal.known ? max(0,smmMuseumDisplay(it)+smmMuseumStock(it)-wanted) : 0;
    int needed=max(0,quantity-surplus);
    if (needed>0 && replacement<=0) return 1000000000.0;
    return (quantity-needed)*sale+needed*max(sale,replacement);
}

float smmMuseumProgress(item it, float quantity) {
    if (!smmMuseumEnabled() || quantity<=0 || !smmMuseumDisplayable(it)) return 0;
    SmmMuseumGoal goal=smmMuseumGoal(it);
    if (!goal.known) return 0;
    int stock=smmMuseumDisplay(it)+smmMuseumStock(it);
    int missing=max(0,goal.first_minimum-stock);
    if (missing<1) return 0;
    int milestone=stock<goal.tenth ? goal.tenth : goal.first_minimum;
    // A milestone the pause keeps out of the case is no progress (#590).
    if (milestone>smmMuseumPauseTarget(it,goal)) return 0;
    float rank_value=smmMuseumRankValue();
    return rank_value*min(quantity,max(0,milestone-stock))/max(1,milestone-stock);
}

// Copies held for a deposit: the recorded hold, at most the inventory. A
// ranked item holds no more than its pause's target still needs. An unranked
// item paused in full holds none: its hold may predate the pause (#590).
int smmMuseumHeldFrom(int inventory, int recorded, boolean known, int target, int display, boolean pausedUnranked) {
    int held=min(inventory,max(0,recorded));
    if (held<1) return 0;
    if (known) return min(held,max(0,target-display));
    return pausedUnranked ? 0 : held;
}

int smmMuseumCraftHeld(item it) {
    int raw=get_property(smmCraftHoldKey(it)).to_int();
    if (raw==0) return get_property("smm.daily.craftLedgerPresent")=="true" && smmCraftNeedsSync(it) ? item_amount(it) : 0;
    SmmMuseumGoal goal=smmMuseumGoal(it);
    string pause=smmMuseumPause(it);
    boolean paused=!goal.known && smmMuseumPauseStopsDeposits(pause) && !smmMuseumPauseToTen(pause);
    int held=smmMuseumHeldFrom(item_amount(it),max(0,raw),goal.known,goal.known ? smmMuseumPauseTarget(it,goal) : 0,smmMuseumDisplay(it),paused);
    if (!smmMuseumCacheOnly && raw!=held && !smmCraftSetHolds(it,held,get_property(smmCraftMuseumKey(it)).to_int())) return item_amount(it);
    return held;
}

int smmMuseumHeld(item it) {
    if (!smmMuseumEnabled()) return 0;
    int recorded=get_property("smm.IR.museumHold."+it.to_int()).to_int();
    if (min(item_amount(it),recorded)<1) return 0;
    SmmMuseumGoal goal=smmMuseumGoal(it);
    string pause=smmMuseumPause(it);
    boolean pausedUnranked=!goal.known && smmMuseumPauseStopsDeposits(pause) && !smmMuseumPauseToTen(pause);
    int held=smmMuseumHeldFrom(item_amount(it),recorded,goal.known,goal.known ? smmMuseumPauseTarget(it,goal) : 0,smmMuseumDisplay(it),pausedUnranked);
    // Write only a change: this runs inside the portfolio's candidate loop.
    if (!smmMuseumCacheOnly && recorded!=held && !smmCraftSetHolds(it,get_property(smmCraftHoldKey(it)).to_int(),held)) return item_amount(it);
    return held;
}

// Garden seed packets and the black garden rose plant the one garden slot, and
// one copy ties for first in most cases. They are never deposited
// automatically, whatever smm.IR.keepItem says (garden.md section 7, #593):
// the Thanksgarden packet goes into the case by hand.
boolean smmMuseumGardenSeed(item it) {
    return $items[packet of pumpkin seeds, Peppermint Pip Packet, packet of dragon's teeth, packet of beer seeds, packet of winter seeds,
        packet of thanksgarden seeds, packet of tall grass seeds, packet of mushroom spores, packet of rock seeds, black garden rose] contains it;
}

// Copies an automatic step may deposit: the inventory above the operating
// keep, up to the pause's target (first place with no pause, #590).
int smmMuseumDepositAmountFrom(int inventory, int keep, int display, int target) {
    return min(max(0,inventory-keep),max(0,target-display));
}

int smmMuseumDepositAmount(item it) {
    if (!smmMuseumEnabled() || !have_display() || get_property("smm.IR.museumDeposit")=="false" || !smmMuseumDisplayable(it) || smmMuseumGardenSeed(it)) return 0;
    SmmMuseumGoal goal=smmMuseumGoal(it);
    if (!goal.known) return 0;
    smmMuseumHeld(it);
    return smmMuseumDepositAmountFrom(item_amount(it),smmMuseumDepositKeep(it),smmMuseumDisplay(it),smmMuseumPauseTarget(it,goal));
}

int smmMuseumConsumptionReserve(item it) {
    // Rated copies can compete between placement and profitable conversion.
    // Unrated earmarked stock must wait for a usable Museum snapshot.
    return smmMuseumGoal(it).known ? 0 : smmMuseumHeld(it);
}

int smmMuseumMilestone(item it) {
    SmmMuseumGoal goal=smmMuseumGoal(it);
    int current=smmMuseumDisplay(it);
    return current<goal.tenth ? goal.tenth : current<goal.first_minimum ? goal.first_minimum : goal.first;
}

// Re-read the Display Case and the inventory from the game. KoLmafia books a
// deposit from the item names in the response, and gets an item whose name
// holds a comma wrong ("Notes from the Elfpocalypse, Chapter II" was booked as
// Chapter I): its own counts then disagree with a deposit the game accepted.
void smmMuseumRecount() {
    visit_url("managecollectionshelves.php");
    boolean refreshed=cli_execute("refresh inventory");
}

// A deposit is confirmed when the case holds at least the deposited copies
// more and the inventory at least as many fewer.
boolean smmMuseumDepositConfirmed(int quantity, int case_before, int case_after, int stock_before, int stock_after) {
    return quantity>0 && case_after>=case_before+quantity && stock_after<=stock_before-quantity;
}

// A Daily child inherits its real BEGIN. A standalone transfer has a unique
// ledger operation but never creates a synthetic journal candidate.
string smmMuseumDepositOriginHook;
string smmMuseumBeginDeposit(string [string] state, item it, int quantity, string origin) {
    string task;
    int begin;
    if (origin!="") {
        string [int] fields=split_string(origin,"/");
        if (count(fields)!=3 || fields[0]!=state["epoch"] || fields[2].to_int()<1) return "";
        task=fields[1];
        begin=fields[2].to_int();
    }
    return smmCraftBegin(state,state["epoch"],task,begin,"deposit",it,quantity,0,"deposit","display");
}

int smmMuseumMoved(int requested, int beforeCase, int afterCase, int beforeInventory, int afterInventory) {
    int delta=afterCase-beforeCase;
    return delta>0 && delta<=requested && beforeInventory-afterInventory==delta ? delta : 0;
}

boolean smmMuseumBookDeposit(string [string] state, string id, item it, int moved, boolean lastChild) {
    if (id=="" || moved<1 || state[id+".item"]!=it.to_int().to_string() || state[id+".qty"].to_int()<moved) return false;
    if (state[id+".status"]=="deposited") return state[id+".moved"].to_int()==moved && smmCraftReplay(state,true);
    if (state["active"]!=id || state[id+".kind"]!="deposit" || state[id+".status"]!="pending") return false;
    int craft=state[id+".craft"].to_int();
    int museum=state[id+".museum"].to_int();
    if (!smmCraftHoldTargets(state,id,it,craft,museum,craft-moved,museum-moved)) return false;
    string before=url_decode(state[id+".history"].substring(1));
    state["historyBefore."+url_encode(before)]="1";
    state["historyTarget"]=url_encode(before+it.to_int()+":"+moved+";");
    state[id+".moved"]=moved.to_string();
    state[id+".status"]="deposited";
    // A full transfer alone cannot establish that the enclosing task is done.
    if (state[id+".origin"]!="standalone") {
        if (state[id+".origin"]!=state["candidate"] || state["checkpointPending"]!=state["candidate"]) return false;
        boolean finalDeposit=lastChild && moved==state[id+".qty"].to_int() && state["halt"]=="";
        state[id+".lastChild"]=finalDeposit.to_string();
        state["remaining"]=(!finalDeposit).to_string();
    }
    remove state["active"];
    return smmCraftSave(state) && smmCraftReplay(state,true);
}

boolean smmMuseumBookDeposit(string [string] state, string id, item it, int moved) {
    return smmMuseumBookDeposit(state,id,it,moved,false);
}

// An ordinary transfer may return false even though some copies arrived.
// Confirm the quantity from both sides, and book it once at this boundary.
boolean smmMuseumFinishDeposit(string [string] state, string id, item it, int requested, boolean submitted,
        int beforeCase, int afterCase, int beforeInventory, int afterInventory, boolean lastChild) {
    int moved=smmMuseumMoved(requested,beforeCase,afterCase,beforeInventory,afterInventory);
    if (moved==0) return false;
    if (id!="") {
        if (state[id+".case"].to_int()!=beforeCase || state[id+".inventory"].to_int()!=beforeInventory) return false;
        if (!submitted || moved!=requested) state["halt"]=id;
        if (!smmMuseumBookDeposit(state,id,it,moved,lastChild && submitted)) return false;
    } else {
        int held=max(0,smmCraftPref(smmCraftMuseumKey(it)).to_int()-moved);
        string history=smmCraftPref("smm.IR.lastMuseumDeposit")+it.to_int()+":"+moved+";";
        if (smmCraftFileOverride!="") {
            smmCraftFixturePrefs[smmCraftMuseumKey(it)]=held.to_string();
            smmCraftFixturePrefs["smm.IR.lastMuseumDeposit"]=history;
        } else {
            if (!smmCraftSetHolds(it,0,held)) abort("Reconcile confirmed Museum transfer before continuing");
            if (state["historyTarget"]!="") {
                if (!smmCraftRead(state) || url_decode(state["historyTarget"])!=get_property("smm.IR.lastMuseumDeposit"))
                    abort("Reconcile Museum deposit history before continuing");
                state["historyBefore."+state["historyTarget"]]="1";
                state["historyTarget"]=url_encode(history);
                if (!smmCraftSave(state)) abort("Could not preserve deposit history");
            }
            set_property("smm.IR.lastMuseumDeposit",history);
        }
    }
    return moved==requested && (id=="" || submitted);
}

boolean smmMuseumFinishDeposit(string [string] state, string id, item it, int requested, boolean submitted,
        int beforeCase, int afterCase, int beforeInventory, int afterInventory) {
    return smmMuseumFinishDeposit(state,id,it,requested,submitted,beforeCase,afterCase,beforeInventory,afterInventory,false);
}

boolean smmMuseumPut(int quantity, item it, boolean lastChild) {
    if (quantity<1 || item_amount(it)<quantity) return false;
    int previous=smmMuseumDisplay(it); int stock=item_amount(it);
    string [string] state;
    if (!smmCraftRead(state) || smmCraftBlocked(state)) return false;
    string id;
    if (smmCraftNeedsSync(it)) {
        if (!smmCraftTransport("deposit") || state["epoch"]!=smmGameDate()+":"+my_ascensions()+":"+my_id() ||
            !smmCraftReplay(state,true)) return false;
        string origin=smmMuseumDepositOriginHook=="" ? "" : call string smmMuseumDepositOriginHook();
        id=smmMuseumBeginDeposit(state,it,quantity,origin);
        if (id=="" || !smmCraftTransport("deposit")) return false;
    }
    boolean submitted=put_display(quantity,it);
    if (smmMuseumDisplay(it)!=previous+quantity || item_amount(it)!=stock-quantity) smmMuseumRecount();
    boolean complete=smmMuseumFinishDeposit(state,id,it,quantity,submitted,previous,smmMuseumDisplay(it),stock,item_amount(it),lastChild);
    if (id!="" && !complete) abort("Craft deposit requires reconciliation");
    return complete;
}

boolean smmMuseumPut(int quantity, item it) { return smmMuseumPut(quantity,it,false); }

boolean smmMuseumDeposit(item it, int quantity) {
    return quantity>0 && quantity<=smmMuseumDepositAmount(it) && smmMuseumPut(quantity,it);
}

void smmMuseumRetainGains(int [item] before) {
    if (!smmMuseumEnabled()) return;
    foreach it, amount in get_inventory() {
        int gained=max(0,amount-before[it]);
        if (gained<1 || !smmMuseumDisplayable(it)) continue;
        SmmMuseumGoal goal=smmMuseumGoal(it);
        int previous_hold=smmMuseumHeld(it);
        // Copies of a paused item are not held for a deposit that will not come (#590).
        if (!smmMuseumNeedsCopy(it) && !goal.known) continue;
        int target=goal.known ? smmMuseumPauseTarget(it,goal) : 0;
        if (goal.known && smmMuseumDisplay(it)>=target) continue; // surplus stays available for Meat funding
        int held=previous_hold+gained;
        if (goal.known) held=min(held,max(0,target-smmMuseumDisplay(it)));
        if (!smmCraftSetHolds(it,get_property(smmCraftHoldKey(it)).to_int(),min(item_amount(it),held))) abort("Museum hold requires reconciliation");
        // Placement is a competing worker in the next solve. Do not deposit
        // noodles/ingredients before comparing their more valuable conversions.
    }
}

void smmMuseumReport(item it) {
    SmmMuseumGoal goal=smmMuseumGoal(it);
    print("Museum objective: #1 preferred, top 10 acceptable. Item: "+it,"blue");
    if (!goal.known) { print("Museum rankings unavailable; rank progress is unpriced and new route copies remain reserved.","orange"); return; }
    print("In Display Case: "+smmMuseumDisplay(it)+"; eligible owned stock: "+smmMuseumStock(it)+"; operating reserve: "+smmMuseumKeep(it));
    print("Strict first-place target with buffer: "+goal.first+"; top-ten threshold: "+goal.tenth+"; additional acquisitions needed: "+smmMuseumMissing(it,goal));
    if ((kSmmKeepSellItems contains it.to_int()) && smmKeepSellOn()) print("Keep-or-sell (#599): "+(smmMuseumPause(it)=="" ? "keep to first place" : smmMuseumPause(it)));
}


// ---------------------------------------------------------------- owned copies
// Spending a copy you own (eating it, crafting with it, selling it) is not free:
// until you are #1 for that item, every copy you hold is collection stock.
// Only copies beyond the #1 target (with buffer) are spare, and a spare copy is
// worth what you could otherwise get for it (mall, a conversion or autosell).
// Making a NEW copy always costs its inputs: use smmItemValue() for that.

// Copies that can be spent without hurting the Museum goal. Items with no usable
// ranking snapshot have no spare copies: they stay reserved until one exists.
int smmMuseumSpareCopies(item it) {
    int owned=smmMuseumOwnedCopies(it);
    if (!smmMuseumEnabled() || !smmMuseumDisplayable(it)) return owned;
    if (!smmMuseumGoal(it).known) return 0; // a lookup fills the shared ranking cache
    return max(0,owned-smmMuseumReservedCopies(it,false)); // same rule as the museumSafe* guards
}

// What it costs to spend `quantity` owned copies. Spare copies cost their
// realizable value. Copies the Museum still needs cost their replacement price:
// smm.IR.museumCopyValue.<id>, else the mall price; an untradeable copy with
// neither is effectively priceless (1,000,000,000 Meat), so it is never spent.
float smmMuseumOwnedValue(item it, int quantity) {
    if (quantity<=0) return 0;
    float sale=smmItemLiquidValue(it);
    string explicit=get_property("smm.IR.museumCopyValue."+it.to_int());
    float replacement=explicit!="" ? explicit.to_float() : (it.tradeable ? smmItemValue(it) : 0);
    return smmMuseumInput(it,quantity,sale,replacement);
}

// Bridge for JavaScript, which cannot require() these symlinked ASH files:
// "id,id,..." -> "id:spare:liquidValue;..." for each item.
string smmMuseumSpareList(string ids) {
    buffer out;
    foreach i, id in split_string(ids,",") {
        if (id=="") continue;
        item it=id.to_int().to_item();
        if (it==$item[none]) continue;
        out.append(it.to_int()+":"+smmMuseumSpareCopies(it)+":"+round(smmItemLiquidValue(it))+";");
    }
    return out.to_string();
}
