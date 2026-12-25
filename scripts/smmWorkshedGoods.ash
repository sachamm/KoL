// What the cabinet and TakerSpace visits read, make, keep and sell (workshed
// plan 2, 3.2, 4.1, 6.2 and 9; follow-up 5, issue #613). The visit itself (the
// install, the harvests, the return, the ledger) is in smmWorksheds.ash, which
// imports this file. This file holds:
//
// - the value of one more copy of a product: the 700,000 rule of 6.2, then
//   what sells within 30 days at our share of the market (4.1);
// - the TakerSpace craft plan and its worker;
// - the cabinet reader (all five offers and what decides them) and consult;
// - the readings file, and what it says about section 2's untested rules;
// - section 9's comparison of the two visitors;
// - the listing of surplus goods that the Museum pause keeps out of the case
//   and the spending step therefore never lists.
//
// Nothing here buys, and nothing states a winner before both are measured.

import <smmUtils.ash>
import <smmMuseumPolicy.ash>
import <smmSpend.ash>
import <smmIotmRouteMore.ash>

// ---------------------------------------------------------------- the 700,000 rule

int kSmmWorkshedPlaceLine = 700000;        // under it a milestone is placed and bought (6.2)
int kSmmWorkshedPlaceLineStarted = 840000; // an item already started stays in until 20% over
int kSmmWorkshedSaleDays = 30;             // copies count when they sell within about 30 days (4.1)
int kSmmWorkshedTrainMeatPerFight = 245;   // measured, section 3
string kSmmWorkshedStartedProp = "smm.workshed.startedItems"; // item ids, separated by commas; blank is the default below
string kSmmWorkshedStartedDefault = "11706"; // anchor bomb (6.2)

// What the market and the case say about one product.
record SmmWorkshedMarket {
    boolean ranked;     // a stored Museum ranking exists
    int display;        // copies in the case
    int stock;          // copies held outside the case and the shop, above the operating keep
    int inShop;
    int tenth;          // the case count that holds the top ten
    int firstMinimum;   // and the one that is sole #1
    float average;      // recent completed sales; 0 when unknown
    int quote;          // the current mall quote
    float capacity;     // copies that sell in 30 days at our share
    int autosell;
    boolean started;
};

record SmmWorkshedVerdict {
    string level;  // unknown, sell (keep none for the case), tenth, first or done
    int keep;      // case count to hold
    int need;      // copies still wanted for it, after the stock held
    float cost;    // Meat cost of the milestone decided on (or refused)
};

// The cost of putting `copies` more in the case: those still to buy, at the
// higher of average and quote but never above the price ceiling (average plus
// 10%), plus what the held ones would bring if sold.
float smmWorkshedMilestoneCost(int copies, int held, SmmWorkshedMarket m) {
    int use=min(max(0,copies),max(0,held));
    int buy=max(0,copies)-use;
    float price=min(max(m.average,to_float(m.quote)),1.1*m.average);
    int sold=min(use,floor(m.capacity));
    return buy*price+sold*0.9*m.average+(use-sold)*m.autosell;
}

SmmWorkshedVerdict smmWorkshedVerdictFrom(SmmWorkshedMarket m) {
    SmmWorkshedVerdict v; v.level="unknown";
    if (!m.ranked || m.average<=0) return v;
    int line=m.started ? kSmmWorkshedPlaceLineStarted : kSmmWorkshedPlaceLine;
    int ten=min(m.tenth,m.firstMinimum);
    if (m.display>=m.firstMinimum) { v.level="done"; v.keep=m.firstMinimum; return v; }
    int toTen=max(0,ten-m.display);
    if (toTen>0) {
        v.cost=smmWorkshedMilestoneCost(toTen,m.stock,m);
        if (v.cost>=line) { v.level="sell"; return v; }
    }
    // the second milestone, priced as if the first were already filled
    float first=smmWorkshedMilestoneCost(m.firstMinimum-max(m.display,ten),max(0,m.stock-toTen),m);
    if (first<line) { v.level="first"; v.keep=m.firstMinimum; v.cost=first; }
    else { v.level="tenth"; v.keep=ten; if (toTen<1) v.cost=first; }
    v.need=max(0,v.keep-m.display-m.stock);
    return v;
}

// Copies held (and listed) past what the verdict keeps for the case.
int smmWorkshedSurplusFrom(SmmWorkshedMarket m, SmmWorkshedVerdict v) {
    return max(0,m.stock-max(0,v.keep-m.display))+max(0,m.inShop);
}
// How many more copies are worth their sale price: those that fill a gap the
// rule passes, and those that would sell within 30 days after the stock held.
int smmWorkshedWantedFrom(SmmWorkshedMarket m, SmmWorkshedVerdict v) {
    return v.need+max(0,floor(m.capacity)-smmWorkshedSurplusFrom(m,v));
}
float smmWorkshedCopyValueFrom(SmmWorkshedMarket m, int wanted) {
    if (m.average<=0) return max(0,m.autosell);
    return max(to_float(max(0,m.autosell)),wanted>0 ? 0.9*m.average : 0.0);
}

boolean smmWorkshedStartedFrom(string raw, int id) {
    string list=raw=="" ? kSmmWorkshedStartedDefault : raw;
    foreach i, part in split_string(replace_string(list," ",""),",") if (is_integer(part) && part.to_int()==id) return true;
    return false;
}

// Live. The Museum is read from its stored rankings only: looking an unranked
// item up would let the spending step buy it (6.2).
SmmWorkshedMarket smmWorkshedMarketNow(item it) {
    SmmWorkshedMarket m;
    m.autosell=max(0,autosell_price(it));
    if (!it.tradeable) return m;
    boolean before=smmMuseumSetCacheOnly(true);
    try {
        SmmMuseumGoal goal=smmMuseumGoal(it);
        m.ranked=goal.known; m.tenth=goal.tenth; m.firstMinimum=goal.first_minimum;
        m.display=smmMuseumDisplay(it); m.stock=smmMuseumStock(it);
    } finally { boolean unused=smmMuseumSetCacheOnly(before); }
    m.inShop=shop_amount(it);
    m.average=smmSpendAveragePrice(it);
    m.quote=mall_price(it);
    if (m.average>0) {
        SmmNRMarket sales=smmNRMarketFrom(smmPricegunCachedResponse(it),floor(m.average),now_to_int()/86400000);
        m.capacity=sales.volume/14.0*smmEconMarketShare()*kSmmWorkshedSaleDays;
    }
    m.started=smmWorkshedStartedFrom(get_property(kSmmWorkshedStartedProp),it.to_int());
    return m;
}
// "<Meat for one copy>|<copies worth it>" for the scheduler.
string smmWorkshedWorthNow(item it) {
    SmmWorkshedMarket m=smmWorkshedMarketNow(it);
    int wanted=smmWorkshedWantedFrom(m,smmWorkshedVerdictFrom(m));
    return floor(smmWorkshedCopyValueFrom(m,wanted))+"|"+wanted;
}

// ---------------------------------------------------------------- the readings

string smmWorkshedReadingsFile = "smm-workshed-readings.txt";

// One line for each look at a visitor, plus the "cost" notes by hand.
record SmmWorkshedReading {
    string day;      // game day (yyyyMMdd)
    int visitor;     // item id
    string half;     // evening (today's change is used), morning, hand, or cost
    int turns;       // turns played
    boolean drunk;   // after the nightcap drink
    string state;    // "name=value;name=value"
    string taken;    // cabinet: the item id taken; TakerSpace: "id:copies,..." crafted
};

string smmWorkshedField(string state, string name) {
    foreach i, part in split_string(state,";") if (part.starts_with(name+"=")) return substring(part,length(name)+1);
    return "";
}
SmmWorkshedReading [int] smmWorkshedReadings() {
    SmmWorkshedReading [int] rows;
    file_to_map(smmWorkshedReadingsFile,rows);
    return rows;
}
boolean smmWorkshedReadingAdd(SmmWorkshedReading r) {
    SmmWorkshedReading [int] rows=smmWorkshedReadings();
    int next=0;
    foreach i in rows if (i>=next) next=i+1;
    rows[next]=r;
    return map_to_file(rows,smmWorkshedReadingsFile);
}

// ---------------------------------------------------------------- the cabinet

// The cabinet's own products (items.txt): equipment 10816 to 10818 (gone at
// rollover), then the foods, wines, pills and creams.
boolean smmCabinetProduct(int id) { return id>=10816 && id<=10838; }

string kSmmCabinetDamageProp = "smm.workshed.lastDamage"; // "<type>|<_lastCombatStarted of that fight>"
boolean [string] kSmmCabinetDamageTypes = $strings[physical, hot, cold, stench, spooky, sleaze];

// The damage noted by hand, while no later fight has begun.
string smmCabinetDamageFrom(string note, string lastCombat) {
    int bar=index_of(note,"|");
    if (bar<1 || lastCombat=="" || substring(note,bar+1)!=lastCombat) return "";
    return substring(note,0,bar);
}

int [item] smmCabinetOptions; // the open choice's option for each offer

// Reads the cabinet's screen without taking anything. ready=false (KoLmafia
// counts no consult as due) opens no page.
string smmCabinetStateNow() {
    clear(smmCabinetOptions);
    string offers;
    boolean ready=canConsultColdMedicineCabinet();
    if (ready) foreach i, cr in coldMedicineCabinet(false) {
        item it=cr.choiceString.to_item();
        if (!smmCabinetProduct(it.to_int()) || (smmCabinetOptions contains it)) continue;
        smmCabinetOptions[it]=cr.choiceNum;
        offers+=(offers=="" ? "" : ",")+it.to_int();
    }
    return "ready="+ready+";offers="+offers
        +";consults="+get_property("_coldMedicineConsults")+";next="+get_property("_nextColdMedicineConsult")
        +";env="+get_property("lastCombatEnvironments")
        +";mus="+(my_buffedstat($stat[muscle])-my_basestat($stat[muscle]))
        +";mys="+(my_buffedstat($stat[mysticality])-my_basestat($stat[mysticality]))
        +";mox="+(my_buffedstat($stat[moxie])-my_basestat($stat[moxie]))
        +";damage="+smmCabinetDamageFrom(get_property(kSmmCabinetDamageProp),get_property("_lastCombatStarted"));
}

void smmCabinetWalkAway() {
    if (handling_choice() && last_choice()==1455 && can_walk_from_choice()) visit_url("main.php");
}

// Takes one offer: the item id received, or "failed: <why>". The screen is
// opened afresh, because pricing the offers loads other pages.
string smmCabinetTakeNow(item want) {
    string unused=smmCabinetStateNow();
    if (!(smmCabinetOptions contains want)) { smmCabinetWalkAway(); return "failed: "+want+" was not offered"; }
    if (!handling_choice() || last_choice()!=1455) return "failed: its choice is not open";
    int option=smmCabinetOptions[want];
    if (!(available_choice_options() contains option)) { smmCabinetWalkAway(); return "failed: option "+option+" is not there"; }
    int consults=get_property("_coldMedicineConsults").to_int();
    int [item] held;
    foreach it in smmCabinetOptions held[it]=item_amount(it);
    run_choice(option);
    smmCabinetWalkAway();
    foreach it, n in held if (item_amount(it)>n) return it.to_int().to_string();
    if (get_property("_coldMedicineConsults").to_int()>consults) return "failed: a consult was counted, but no offered item arrived";
    return "failed: it was not counted";
}

// The offer worth most ("id" -> Meat). Equipment is worth nothing: it is gone
// at rollover. Ties keep the first; "" only when nothing was offered.
string smmCabinetBestFrom(string offers, float [int] worth) {
    int best;
    foreach i, part in split_string(offers,",") {
        if (part=="") continue;
        int id=part.to_int();
        if (best==0 || worth[id]>worth[best] || (worth[id]==worth[best] && best<10819 && id>=10819)) best=id;
    }
    return best==0 ? "" : best.to_string();
}

// The wine rule (3.2): the two highest stat buffs equal, at 6 or more, should
// offer the Special Reserve.
string smmCabinetWineAdvice(int mus, int mys, int mox) {
    int high=max(mus,max(mys,mox));
    int low=min(mus,min(mys,mox));
    int middle=mus+mys+mox-high-low;
    if (high<6) return "no stat buff reaches 6: raise the two highest to the same number, 6 or more";
    if (high==middle) return "the two highest stat buffs are equal at "+high+", so the Special Reserve Wine should be offered";
    return "the two highest stat buffs are "+high+" and "+middle+": raise the lower by "+(high-middle);
}

boolean smmCabinetOffered(SmmWorkshedReading r, int id) {
    foreach i, part in split_string(smmWorkshedField(r.state,"offers"),",") if (part==id.to_string()) return true;
    return false;
}
boolean smmCabinetTied(SmmWorkshedReading r) {
    int a=smmWorkshedField(r.state,"mus").to_int(); int b=smmWorkshedField(r.state,"mys").to_int(); int c=smmWorkshedField(r.state,"mox").to_int();
    int high=max(a,max(b,c));
    return high>=6 && ((a==high).to_int()+(b==high).to_int()+(c==high).to_int())>1;
}

// What to try at the next cabinet visit, in the issue's order: read the
// offers, cold damage, the wine tie, then the staged Breathitin.
string smmCabinetNextProbe(SmmWorkshedReading [int] rows) {
    boolean read; boolean cold; boolean cream; boolean tie; boolean wine; boolean breath;
    foreach i, r in rows {
        if (r.visitor!=10815 || smmWorkshedField(r.state,"offers")=="") continue;
        read=true;
        if (smmWorkshedField(r.state,"damage")=="cold") { cold=true; if (smmCabinetOffered(r,10833)) cream=true; }
        if (smmCabinetTied(r)) { tie=true; if (smmCabinetOffered(r,10838)) wine=true; }
        if (smmCabinetOffered(r,10830)) breath=true;
    }
    if (!read) return "read all five offers";
    if (!cold) return "take cold damage in the day's last fight, for the anti-freeze cream";
    if (!tie) return "tie the two highest stat buffs at 6 or more, for the Special Reserve Wine";
    if (!breath) return "stage 11 of the last 20 paid fights underground, for Breathitin (barely better than Extrovermectin)";
    return "every probe has been read (cold damage gave the cream: "+cream+"; the tie gave the wine: "+wine+")";
}

// ---------------------------------------------------------------- TakerSpace crafting

string [int] kSmmTakerProps = {"takerSpaceSpice","takerSpaceRum","takerSpaceAnchor","takerSpaceMast","takerSpaceSilk","takerSpaceGold"};
string smmTakerSuppliesNow() {
    string out;
    foreach i, name in kSmmTakerProps out+=(i==0 ? "" : ",")+max(0,get_property(name).to_int());
    return out;
}
// The supplies no planner reservation holds for another owner.
string smmTakerFreeNow() {
    string [int] pools={"taker.spice","taker.rum","taker.anchor","taker.mast","taker.silk","taker.gold"};
    SmmRPResource [string] live=smmIRPools();
    SmmRPReservation [int] holds=smmRPReservations();
    string out;
    foreach i, name in kSmmTakerProps out+=(i==0 ? "" : ",")+max(0,min(get_property(name).to_int(),smmRPSpendable(pools[i],smmIROwner,live,holds)));
    return out;
}
int [int] smmTakerNumbers(string raw) {
    int [int] out;
    foreach i, part in split_string(raw,",") out[i]=part.to_int();
    return out;
}

// The best use of the supplies: the most Meat, trying the dearest products
// first. Nothing is saved for a later visit, because it is untested whether
// supplies survive the removal (2, 8). The first leaf is the greedy plan, so
// the node limit only stops the search for something better.
item [int] smmTakerOrder; string [item] smmTakerCosts; float [item] smmTakerWorth; int [item] smmTakerCap;
int [item] smmTakerBest; float smmTakerBestValue; int smmTakerNodes;
int kSmmTakerMaxNodes = 3000;

int [int] smmTakerLeft(int [int] left, int [int] cost, int n) {
    int [int] rest;
    foreach i, have in left rest[i]=have-n*cost[i];
    return rest;
}
void smmTakerSearch(int at, int [int] left, int [item] made, float value) {
    smmTakerNodes+=1;
    if (at>=count(smmTakerOrder)) {
        if (value>smmTakerBestValue) {
            smmTakerBestValue=value; clear(smmTakerBest);
            foreach it, n in made if (n>0) smmTakerBest[it]=n;
        }
        return;
    }
    item it=smmTakerOrder[at];
    int [int] cost=smmTakerNumbers(smmTakerCosts[it]);
    int most=max(0,smmTakerCap[it]);
    foreach i, need in cost if (need>0) most=min(most,left[i]/need);
    for n from most downto 0 {
        if (n<most && smmTakerNodes>=kSmmTakerMaxNodes) break;
        made[it]=n;
        smmTakerSearch(at+1,smmTakerLeft(left,cost,n),made,value+n*smmTakerWorth[it]);
    }
    made[it]=0;
}
int [item] smmTakerPlan(string supplies, string [item] recipes, float [item] worth, int [item] cap) {
    clear(smmTakerOrder); clear(smmTakerCosts); clear(smmTakerWorth); clear(smmTakerCap); clear(smmTakerBest);
    smmTakerBestValue=0; smmTakerNodes=0;
    foreach it, recipe in recipes if (worth[it]>0 && cap[it]>0) {
        smmTakerOrder[count(smmTakerOrder)]=it; smmTakerCosts[it]=recipe; smmTakerWorth[it]=worth[it]; smmTakerCap[it]=cap[it];
    }
    sort smmTakerOrder by -smmTakerWorth[value];
    int [item] made;
    smmTakerSearch(0,smmTakerNumbers(supplies),made,0);
    int [item] plan;
    foreach it, n in smmTakerBest plan[it]=n;
    return plan;
}

// The products a visit may make: the route's recipes, without gear that melts
// at rollover.
string [item] smmTakerRecipesNow() {
    string [item] out;
    foreach it, recipe in smmIRTakerRecipes() if (it.tradeable && !boolean_modifier(it,"Lasts Until Rollover")) out[it]=recipe;
    return out;
}

// Crafts the plan in the open visit. "id:copies:Meat each,...|<problem>".
string smmTakerCraftNow() {
    if (get_workshed()!=$item[TakerSpace letter of Marque]) return "|the TakerSpace is not installed";
    if (!get_property("_takerSpaceSuppliesDelivered").to_boolean()) return "|today's delivery has not been seen";
    smmIRWalkAway(1537); // the products are priced with no choice open
    string [item] recipes=smmTakerRecipesNow();
    float [item] worth; int [item] cap;
    string supplies=smmTakerFreeNow();
    int [int] have=smmTakerNumbers(supplies);
    foreach it, recipe in recipes {
        int fits=1000000;
        foreach i, need in smmTakerNumbers(recipe) if (need>0) fits=min(fits,have[i]/need);
        if (fits<1) continue; // no quote for what cannot be made
        string [int] now=split_string(smmWorkshedWorthNow(it),"\\|");
        worth[it]=now[0].to_float(); cap[it]=now[1].to_int();
    }
    string made; string problem;
    foreach it, n in smmTakerPlan(supplies,recipes,worth,cap) {
        smmIRWalkAway(1537);
        if (handling_choice() || current_round()>0) { problem+=(problem=="" ? "" : "; ")+"a fight or a choice is open"; break; }
        if (!smmIRTakerSupplyReady(it,n)) { problem+=(problem=="" ? "" : "; ")+"the supplies for "+n+" "+it+" are reserved or gone"; continue; }
        int turns=total_turns_played(); int meat=my_meat();
        int got=smmIRCreateBatch(n,it);
        smmIRWalkAway(1537);
        if (got>0) made+=(made=="" ? "" : ",")+it.to_int()+":"+got+":"+floor(worth[it]);
        if (got<n) problem+=(problem=="" ? "" : "; ")+"made "+got+" of "+n+" "+it;
        if (total_turns_played()!=turns || my_meat()!=meat) { problem+=(problem=="" ? "" : "; ")+"a craft spent a turn or Meat"; break; }
    }
    return made+"|"+problem;
}

// ---------------------------------------------------------------- section 2's untested rules

record SmmWorkshedRule {
    string name;
    string verdict; // yes, no or untested
    string why;
};
SmmWorkshedRule smmWorkshedRuleOf(string name, string verdict, string why) { return new SmmWorkshedRule(name,verdict,why); }

// Whether a delivery arrived: every supply rose by its share, or (when the
// stored supplies were lost with the removal) exactly one delivery is there.
int smmTakerBatch(int k) { return k<4 ? 3 : 1; }
boolean smmTakerExactBatch(int [int] n) {
    for k from 0 to 5 if (n[k]!=smmTakerBatch(k)) return false;
    return true;
}
boolean smmTakerDelivered(int [int] before, int [int] after) {
    boolean rose=true; boolean fresh=true; boolean changed;
    for k from 0 to 5 {
        if (after[k]-before[k]<smmTakerBatch(k)) rose=false;
        if (after[k]!=smmTakerBatch(k)) fresh=false;
        if (after[k]!=before[k]) changed=true;
    }
    return rose || (fresh && changed);
}

// The latest evidence decides each rule. Rows are in the order written.
SmmWorkshedRule [int] smmWorkshedRulesFrom(SmmWorkshedReading [int] rows) {
    SmmWorkshedRule [int] out;
    out[0]=smmWorkshedRuleOf("the TakerSpace delivers when installed late in the day","untested","no TakerSpace reading after the nightcap");
    out[1]=smmWorkshedRuleOf("consulting works after the nightcap drink","untested","no cabinet reading after the nightcap");
    out[2]=smmWorkshedRuleOf("crafting works after the nightcap drink","untested","no TakerSpace craft in a visit (one by hand worked on 12-01)");
    out[3]=smmWorkshedRuleOf("the cabinet's 20-adventure wait is cleared at rollover","untested","no morning reading within 20 turns of an evening consult");
    out[4]=smmWorkshedRuleOf("TakerSpace supplies survive its removal","untested","needs two TakerSpace visits, the first leaving supplies");
    int lastConsultTurns=-1; string lastConsultDay; string leftover; string leftoverDay;
    foreach i, r in rows {
        if (r.half!="evening" && r.half!="morning") continue;
        if (r.visitor==10815) {
            boolean read=smmWorkshedField(r.state,"offers")!="";
            boolean asked=smmWorkshedField(r.state,"ready")=="true";
            if (r.drunk && asked) out[1]=smmWorkshedRuleOf(out[1].name,r.taken!="" ? "yes" : "no",r.day+": "+(r.taken!="" ? "a consult was taken" : read ? "offers shown, none taken" : "no offers shown"));
            // Only a morning on a later day, inside the 20 turns, says anything.
            if (r.half=="morning" && lastConsultTurns>=0 && r.day>lastConsultDay && r.turns-lastConsultTurns<20 && asked)
                out[3]=smmWorkshedRuleOf(out[3].name,r.taken!="" ? "yes" : "no",r.day+": "+(r.turns-lastConsultTurns)+" turns after the evening consult, "+(r.taken!="" ? "another was taken" : "none could be taken"));
            if (r.taken!="") { lastConsultTurns=r.turns; lastConsultDay=r.day; }
        } else if (r.visitor==11687) {
            int [int] before=smmTakerNumbers(smmWorkshedField(r.state,"before"));
            int [int] after=smmTakerNumbers(smmWorkshedField(r.state,"delivered"));
            // the delivery is 3, 3, 3, 3, 1, 1; KoLmafia's flag alone is no proof
            // one delivery's worth before and after: lost and replaced, or never came?
            boolean collected=smmWorkshedField(r.state,"collected")=="true" && !(smmTakerExactBatch(before) && smmTakerExactBatch(after));
            boolean came=smmTakerDelivered(before,after);
            if (r.half=="evening" && r.drunk && collected) out[0]=smmWorkshedRuleOf(out[0].name,came ? "yes" : "no",r.day+": supplies went from "+smmWorkshedField(r.state,"before")+" to "+smmWorkshedField(r.state,"delivered"));
            if (r.drunk && r.taken!="") out[2]=smmWorkshedRuleOf(out[2].name,"yes",r.day+": crafted "+r.taken);
            if (r.half=="evening" && collected && leftover!="" && r.day>leftoverDay) {
                int [int] left=smmTakerNumbers(leftover);
                boolean any; boolean kept=true;
                for k from 0 to 5 { if (left[k]>0) any=true; if (after[k]<left[k]+(came ? smmTakerBatch(k) : 0)) kept=false; }
                if (any) out[4]=smmWorkshedRuleOf(out[4].name,kept ? "yes" : "no",r.day+": "+leftover+" left on "+leftoverDay+", "+smmWorkshedField(r.state,"delivered")+" after the next delivery");
            }
            if (r.half=="morning") { leftover=smmWorkshedField(r.state,"left"); leftoverDay=r.day; }
        }
    }
    return out;
}

// ---------------------------------------------------------------- section 9's comparison

// Meat noted by hand for a visit (buffs, a paid fight), by visitor and day.
int smmWorkshedCostFrom(SmmWorkshedReading [int] rows, int visitor, string day) {
    int total;
    foreach i, r in rows if (r.half=="cost" && r.visitor==visitor && r.day==day) total+=smmWorkshedField(r.state,"meat").to_int();
    return total;
}
// A visit's net: its products, less the costs noted and the train fights
// missed between the install and the return.
int smmWorkshedNetFrom(int value, int installTurns, int returnTurns, int noted) {
    int missed=installTurns>=0 && returnTurns>installTurns ? returnTurns-installTurns : 0;
    return value-missed*kSmmWorkshedTrainMeatPerFight-noted;
}
// One visit each, then the better one twice more; only then is it the default.
string smmWorkshedCompareFrom(int cabinet, int taker, float cabinetNet, float takerNet) {
    if (cabinet<1 && taker<1) return "undecided: neither visitor is measured; a cabinet visit is next, then a TakerSpace visit";
    if (cabinet<1) return "undecided: the cabinet is not measured; a cabinet visit is next";
    if (taker<1) return "undecided: the TakerSpace is not measured; a TakerSpace visit is next";
    if (cabinetNet==takerNet) return "undecided: both average "+to_int(cabinetNet)+" Meat; visit either again";
    boolean lead=cabinetNet>takerNet;
    int visits=lead ? cabinet : taker;
    string who=lead ? "cold medicine cabinet" : "TakerSpace";
    string means="cabinet "+to_int(cabinetNet)+" over "+cabinet+", TakerSpace "+to_int(takerNet)+" over "+taker;
    if (visits<3) return "undecided: the "+who+" leads ("+means+"); visit it "+(3-visits)+" more time"+(visits==2 ? "" : "s");
    return "decided: the "+who+" is the default ("+means+")";
}

// ---------------------------------------------------------------- surplus

// The goods whose surplus this file lists: the cabinet's and the TakerSpace's
// products. Not the luxury garment (its pieces and tattoo are #614's).
boolean [item] smmWorkshedGoods() {
    boolean [item] out;
    for id from 10819 to 10838 out[id.to_item()]=true;
    foreach it in smmTakerRecipesNow() if (it!=$item[packaged luxury garment] && it!=$item[golden pet rock] && it!=$item[spices]) out[it]=true;
    return out;
}
// Only goods the pause keeps out of the case and out of the portfolio's
// listings are this lister's; the rest stay the spending step's.
int smmWorkshedListQuantityFrom(string level, boolean pauseHolds, int surplus, float dailyRate, int inShop, float capacity) {
    if (!pauseHolds || (level!="sell" && level!="tenth" && level!="done")) return 0;
    if (dailyRate>0) return smmListingQuantity(surplus,dailyRate,inShop);
    // a thin market: one copy at a time, when one a month is our share
    return inShop==0 && surplus>0 && capacity>=1 ? 1 : 0;
}

// Copies free to list, by the portfolio's own rule. That rule reads a target
// of 0 as "unknown", so both sides are raised by one: a product the rule keeps
// out of an empty case is all surplus.
int smmWorkshedSpareFrom(int inventory, int saleKeep, int held, int display, int stock, int keep) {
    return smmPortfolioSurplus(inventory,saleKeep,held,display+1,stock,max(display,keep)+1,true);
}

// Lists (act) or reports the surplus, one line an item. Returns copies listed.
int smmWorkshedListSurplus(boolean act) {
    if (!can_interact() || !have_display() || !smmMuseumEnabled()) { print("Workshed surplus: the mall or the Display Case is not available.","orange"); return 0; }
    if (!refresh_shop()) { print("Workshed surplus: cannot read our shop.","orange"); return 0; }
    int listed;
    foreach it in smmWorkshedGoods() {
        if (item_amount(it)<1 || !it.tradeable) continue;
        SmmWorkshedMarket m=smmWorkshedMarketNow(it);
        SmmWorkshedVerdict v=smmWorkshedVerdictFrom(m);
        if (v.level=="unknown") { print("Workshed surplus: "+it+": no stored ranking or no recent sales; left alone","gray"); continue; }
        SmmMuseumGoal goal; boolean holds;
        boolean before=smmMuseumSetCacheOnly(true);
        try { goal=smmMuseumGoal(it); holds=smmMuseumPauseHolds(it,goal); }
        finally { boolean unused=smmMuseumSetCacheOnly(before); }
        string head="Workshed surplus: "+it+": "+v.level+" ("+floor(v.cost)+" Meat for the milestone, "+m.display+" in the case, top ten "+m.tenth+")";
        if (!holds) { print(head+"; its pause does not hold, so the route and the spending step decide","gray"); continue; }
        // The case keeps what it has: nothing here takes a copy out of it.
        int saleKeep=smmSpendSaleKeep(it);
        int surplus=smmWorkshedSpareFrom(item_amount(it),saleKeep,smmMuseumHeld(it),m.display,smmSpendSaleStockFrom(m.stock,smmMuseumKeep(it),saleKeep),v.keep);
        int quantity=smmWorkshedListQuantityFrom(v.level,holds,surplus,smmSpendDailyRate(it),m.inShop,m.capacity);
        if (quantity<1) { print(head+"; "+surplus+" spare, none listed now"+(v.level=="first" ? " (its first place passes the rule: lift the pause)" : ""),"gray"); continue; }
        int limit=max(m.autosell+1,min(m.quote,floor(m.average)));
        if (m.inShop>0) limit=min(limit,shop_price(it));
        int ask=smmMarketAsk(limit,m.quote);
        if (ask<1) { print(head+"; no mall price, not listed","orange"); continue; }
        if (!act) { print(head+"; would list "+quantity+" of "+surplus+" at "+ask,"blue"); continue; }
        if (!put_shop(ask,shop_limit(it),quantity,it)) { print(head+"; could not list "+quantity+" at "+ask,"orange"); continue; }
        listed+=quantity;
        print(head+"; listed "+quantity+" of "+surplus+" at "+ask,"blue");
    }
    return listed;
}
