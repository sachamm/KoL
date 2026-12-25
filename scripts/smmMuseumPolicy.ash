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

// Per-item Museum pause (#579, #590): smm.IR.museumPause.<item ID>. The level
// "buy" keeps smmSpend from buying the item; owned copies still count and are
// still deposited. Until #590 builds the levels that also stop deposits, any
// other value counts as "buy", so a typo never buys. "off" lifts a default.
// The Black and White Apron Meal Kit is paused by default: its first place is
// over 45,000 copies past second, with no place in between.
int kSmmMuseumApronKit = 11472;
string smmMuseumPauseDefault(int id) { return id == kSmmMuseumApronKit ? "buy" : ""; }
string smmMuseumPauseFrom(string explicit, string byDefault) {
    string level=explicit.to_lower_case();
    if (level=="") return byDefault;
    return level=="off" ? "" : level;
}
string smmMuseumPause(item it) {
    int id=it.to_int();
    return smmMuseumPauseFrom(smmMuseumTestMode ? smmMuseumTestPause[id] : get_property("smm.IR.museumPause."+id),smmMuseumPauseDefault(id));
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
    return !goal.known || smmMuseumMissing(it,goal)>0;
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
    float rank_value=smmMuseumRankValue();
    return rank_value*min(quantity,max(0,milestone-stock))/max(1,milestone-stock);
}

int smmMuseumHeld(item it) {
    if (!smmMuseumEnabled()) return 0;
    int held=min(item_amount(it),max(0,get_property("smm.IR.museumHold."+it.to_int()).to_int()));
    if (held<1) return 0;
    SmmMuseumGoal goal=smmMuseumGoal(it);
    if (goal.known) {
        held=min(held,max(0,goal.first-smmMuseumDisplay(it)));
        // Write only a change: this runs inside the portfolio's candidate loop.
        if (!smmMuseumCacheOnly && get_property("smm.IR.museumHold."+it.to_int()).to_int()!=held) set_property("smm.IR.museumHold."+it.to_int(),held);
    }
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

int smmMuseumDepositAmount(item it) {
    if (!smmMuseumEnabled() || !have_display() || get_property("smm.IR.museumDeposit")=="false" || smmMuseumGardenSeed(it)) return 0;
    SmmMuseumGoal goal=smmMuseumGoal(it);
    if (goal.known) smmMuseumHeld(it);
    return goal.known ? min(max(0,item_amount(it)-smmMuseumKeep(it)),max(0,goal.first-smmMuseumDisplay(it))) : 0;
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

boolean smmMuseumDeposit(item it, int quantity) {
    if (quantity<1 || quantity>smmMuseumDepositAmount(it)) return false;
    int previous=smmMuseumDisplay(it); int stock=item_amount(it);
    if (!smmMuseumPut(quantity,it)) return false;
    if (smmMuseumDisplay(it)<previous+quantity) {
        // Judge a short readback on the game's counts, not KoLmafia's booking.
        smmMuseumRecount();
        if (!smmMuseumDepositConfirmed(quantity,previous,smmMuseumDisplay(it),stock,item_amount(it))) return false;
    }
    set_property("smm.IR.museumHold."+it.to_int(),max(0,get_property("smm.IR.museumHold."+it.to_int()).to_int()-quantity));
    set_property("smm.IR.lastMuseumDeposit",get_property("smm.IR.lastMuseumDeposit")+it.to_int()+":"+quantity+";");
    print("Museum: added "+quantity+" "+it+"; case now "+smmMuseumDisplay(it),"blue");
    return true;
}

void smmMuseumRetainGains(int [item] before) {
    if (!smmMuseumEnabled()) return;
    foreach it, amount in get_inventory() {
        int gained=max(0,amount-before[it]);
        if (gained<1 || !is_displayable(it)) continue;
        SmmMuseumGoal goal=smmMuseumGoal(it);
        int previous_hold=smmMuseumHeld(it);
        if (goal.known && smmMuseumDisplay(it)>=goal.first) continue; // surplus stays available for Meat funding
        int held=previous_hold+gained;
        if (goal.known) held=min(held,max(0,goal.first-smmMuseumDisplay(it)));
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
