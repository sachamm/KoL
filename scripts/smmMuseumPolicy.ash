import <smmUtils.ash>
import <smmRunReserve.ash>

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

int smmMuseumDisplay(item it) { return smmMuseumTestMode ? smmMuseumTestDisplay[it] : display_amount(it); }

boolean smmMuseumEnabled() { return get_property("smm.IR.museum")!="false"; }

int [int,string] smmMuseumLookup(item it) { return lookupCollection(it,false); }
boolean smmMuseumPut(int quantity, item it) { return put_display(quantity,it); }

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
    if (!smmMuseumEnabled() || it==$item[none] || !is_displayable(it)) return goal;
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
    12332: "top10" // black rose pentacle
};
string smmMuseumPauseDefault(int id) { return kSmmMuseumPauseDefaults contains id ? kSmmMuseumPauseDefaults[id] : ""; }
string smmMuseumPauseFrom(string explicit, string byDefault) {
    string level=explicit.to_lower_case();
    if (level=="") return byDefault;
    return level=="off" ? "" : level;
}
string smmMuseumPause(item it) {
    int id=it.to_int();
    return smmMuseumPauseFrom(smmMuseumTestMode ? smmMuseumTestPause[id] : get_property("smm.IR.museumPause."+id),smmMuseumPauseDefault(id));
}
// Whether the level stops every smmSpend purchase: "buy", and any unknown value.
boolean smmMuseumPauseBlocksBuy(string pause) { return pause!="" && pause!="all" && pause!="top10"; }
// Whether the level can stop deposits: "all", "top10" and any unknown value.
boolean smmMuseumPauseStopsDeposits(string pause) { return pause!="" && pause!="buy"; }
// The Display Case count automatic deposits may reach under the pause, never
// above first place: first place with no pause or "buy", the top ten for
// "top10", and the current case (nothing more) for "all" or an unknown value.
int smmMuseumPauseTargetFrom(string pause, int first, int tenth, int display) {
    if (!smmMuseumPauseStopsDeposits(pause)) return first;
    if (pause=="top10") return min(first,tenth);
    return min(first,display);
}
int smmMuseumPauseTarget(item it, SmmMuseumGoal goal) {
    return smmMuseumPauseTargetFrom(smmMuseumPause(it),goal.first,goal.tenth,smmMuseumDisplay(it));
}
// Whether the pause holds now, stopping deposits, portfolio purchases and
// listings: "all" (or an unknown value) always, "top10" once the case holds
// the top ten (or first place, if that takes fewer copies).
boolean smmMuseumPauseHoldsFrom(string pause, int display, int tenth) {
    if (!smmMuseumPauseStopsDeposits(pause)) return false;
    if (pause=="top10") return display>=tenth;
    return true;
}
boolean smmMuseumPauseHolds(item it, SmmMuseumGoal goal) {
    return smmMuseumPauseHoldsFrom(smmMuseumPause(it),smmMuseumDisplay(it),min(goal.first,goal.tenth));
}

int smmMuseumStock(item it) {
    // Keep worn gear and shop listings out of committed Display Case stock.
    int held=smmMuseumTestMode ? smmMuseumTestHeld[it] : item_amount(it)+closet_amount(it)+storage_amount(it);
    return max(0,held-smmMuseumKeep(it));
}

int smmMuseumMissing(item it, SmmMuseumGoal goal) {
    return goal.known ? max(0,goal.first-smmMuseumDisplay(it)-smmMuseumStock(it)) : 0;
}

boolean smmMuseumNeedsCopy(item it) {
    if (!smmMuseumEnabled() || it==$item[none] || !is_displayable(it)) return false;
    SmmMuseumGoal goal=smmMuseumGoal(it);
    // A paused item needs no copy past what its pause lets the case take (#590).
    string pause=smmMuseumPause(it);
    if (!goal.known) return pause=="top10" || !smmMuseumPauseStopsDeposits(pause);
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
    if (!smmMuseumEnabled() || !is_displayable(it)) return quantity*sale;
    SmmMuseumGoal goal=smmMuseumGoal(it);
    int surplus=goal.known ? max(0,smmMuseumDisplay(it)+smmMuseumStock(it)-max(goal.first,goal.keep)) : 0;
    int needed=max(0,quantity-surplus);
    if (needed>0 && replacement<=0) return 1000000000.0;
    return (quantity-needed)*sale+needed*max(sale,replacement);
}

float smmMuseumProgress(item it, float quantity) {
    if (!smmMuseumEnabled() || quantity<=0 || it==$item[none] || !is_displayable(it)) return 0;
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

int smmMuseumHeld(item it) {
    if (!smmMuseumEnabled()) return 0;
    int recorded=get_property("smm.IR.museumHold."+it.to_int()).to_int();
    if (min(item_amount(it),recorded)<1) return 0;
    SmmMuseumGoal goal=smmMuseumGoal(it);
    string pause=smmMuseumPause(it);
    boolean pausedUnranked=!goal.known && smmMuseumPauseStopsDeposits(pause) && pause!="top10";
    int held=smmMuseumHeldFrom(item_amount(it),recorded,goal.known,goal.known ? smmMuseumPauseTarget(it,goal) : 0,smmMuseumDisplay(it),pausedUnranked);
    // Write only a change: this runs inside the portfolio's candidate loop.
    if ((goal.known || pausedUnranked) && !smmMuseumCacheOnly && recorded!=held) set_property("smm.IR.museumHold."+it.to_int(),held);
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
    if (!smmMuseumEnabled() || !have_display() || get_property("smm.IR.museumDeposit")=="false" || smmMuseumGardenSeed(it)) return 0;
    SmmMuseumGoal goal=smmMuseumGoal(it);
    if (!goal.known) return 0;
    smmMuseumHeld(it);
    return smmMuseumDepositAmountFrom(item_amount(it),smmMuseumKeep(it),smmMuseumDisplay(it),smmMuseumPauseTarget(it,goal));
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

// Books a confirmed deposit: releases the copies held for it and appends it
// to the day's deposit record.
void smmMuseumBookDeposit(item it, int quantity) {
    if (quantity<1) return;
    set_property("smm.IR.museumHold."+it.to_int(),max(0,get_property("smm.IR.museumHold."+it.to_int()).to_int()-quantity));
    set_property("smm.IR.lastMuseumDeposit",get_property("smm.IR.lastMuseumDeposit")+it.to_int()+":"+quantity+";");
    print("Museum: added "+quantity+" "+it+"; case now "+smmMuseumDisplay(it),"blue");
}

boolean smmMuseumDeposit(item it, int quantity) {
    if (quantity<1 || quantity>smmMuseumDepositAmount(it)) return false;
    int previous=smmMuseumDisplay(it); int stock=item_amount(it);
    if (!smmMuseumPut(quantity,it)) return false;
    if (smmMuseumDisplay(it)<previous+quantity) {
        // Judge a short readback on the game's counts, not KoLmafia's booking.
        smmMuseumRecount();
        if (!smmMuseumDepositConfirmed(quantity,previous,smmMuseumDisplay(it),stock,item_amount(it))) return false;
    }
    smmMuseumBookDeposit(it,quantity);
    return true;
}

void smmMuseumRetainGains(int [item] before) {
    if (!smmMuseumEnabled()) return;
    foreach it, amount in get_inventory() {
        int gained=max(0,amount-before[it]);
        if (gained<1 || !is_displayable(it)) continue;
        SmmMuseumGoal goal=smmMuseumGoal(it);
        int previous_hold=smmMuseumHeld(it);
        // Copies of a paused item are not held for a deposit that will not come (#590).
        if (!smmMuseumNeedsCopy(it) && !goal.known) continue;
        int target=goal.known ? smmMuseumPauseTarget(it,goal) : 0;
        if (goal.known && smmMuseumDisplay(it)>=target) continue; // surplus stays available for Meat funding
        int held=previous_hold+gained;
        if (goal.known) held=min(held,max(0,target-smmMuseumDisplay(it)));
        set_property("smm.IR.museumHold."+it.to_int(),min(item_amount(it),held));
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
    if (!smmMuseumEnabled() || !is_displayable(it)) return owned;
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
