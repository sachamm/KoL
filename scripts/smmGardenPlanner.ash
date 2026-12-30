import <smmIotmRouteCore.ash>
import <smmIotmRouteExtras.ash>

record SmmIRGardenModel {
    string type;
    item seed;
    boolean owned;
    boolean known;
    boolean installed;
    float horizon_value;
    float switching_cost;
    string reason;
};

SmmIRGardenModel [string] smmIRGardenModels;
float [string] smmIRGardenMemo;
int smmIRGardenHorizon;

int smmIRGardenDays(string since) {
    if (since=="") return 100000;
    return max(0,round((date_to_timestamp("yyyyMMdd",smmGameDate())-date_to_timestamp("yyyyMMdd",since))/86400000.0));
}

void smmIRGardenBreakfast(boolean managed) {
    if (managed) {
        if (!get_property("smm.IR.gardenBreakfastManaged").to_boolean()) {
            set_property("smm.IR.gardenBreakfastPreference",get_property("harvestGardenSoftcore"));
            set_property("smm.IR.gardenBreakfastManaged",true);
        }
        set_property("harvestGardenSoftcore","none");
    } else if (get_property("smm.IR.gardenBreakfastManaged").to_boolean()) {
        set_property("harvestGardenSoftcore",get_property("smm.IR.gardenBreakfastPreference"));
        set_property("smm.IR.gardenBreakfastManaged",false);
    }
}

// The slot itself is run by the garden schedule (smmGarden.ash, garden.md
// 5.1). This file keeps the daily evaluation and printout, the breakfast
// harvest, the mushroom rule (5.2) and the mushroom visit. There is no
// once-a-day limit on changing gardens (garden.md R2): the old guard, the
// 14-day hold and the plan lock are gone, and so are the route's
// garden.switch and garden.harvest actions (5.5).

record SmmIRGardenYield { item product; int quantity; };

SmmIRGardenYield smmIRGardenYield(string type, int age, int plot) {
    SmmIRGardenYield out;
    if (age<1) return out;
    out.quantity=1;
    if (type=="thanksgarden") {
        int [int] quantities={0,1,3,5,8,11,15};
        out.product=age>=7 ? $item[megacopia] : $item[cornucopia]; out.quantity=age>=7 ? 1 : quantities[age];
    } else if (type=="rock") {
        item [int] small={$item[groveling gravel],$item[milestone],$item[whet stone]};
        item [int] medium={$item[fruity pebble],$item[bolder boulder],$item[hard rock]};
        item [int] large={$item[lodestone],$item[molehill mountain],$item[strange stalagmite]};
        out.product=age>=7 ? large[plot] : age>=4 ? medium[plot] : small[plot]; out.quantity=age>=7 ? 1 : age>=4 ? age-3 : age;
    } else if (type=="mushroom") {
        item [int] sizes={$item[none],$item[free-range mushroom],$item[plump free-range mushroom],$item[bulky free-range mushroom],$item[giant free-range mushroom],$item[immense free-range mushroom]};
        out.product=age>=11 ? $item[colossal free-range mushroom] : sizes[min(5,age)];
    } else if (type=="pumpkin") { out.product=age>=11 ? $item[ginormous pumpkin] : age>=5 ? $item[huge pumpkin] : $item[pumpkin]; out.quantity=age>=5 ? 1 : age; }
    else if (type=="peppermint") { out.product=age>=5 ? $item[giant candy cane] : $item[peppermint sprout]; out.quantity=age>=5 ? 1 : age*3; }
    else if (type=="skeleton" && age<6) { out.product=$item[skeleton]; out.quantity=age*5; }
    else if (type=="beer") { out.product=age<3 ? $item[handful of barley] : $item[fancy beer label]; out.quantity=age<3 ? age*3 : (age-1)/2; }
    else if (type=="winter") { out.product=age<3 ? $item[ice harvest] : $item[frost flower]; out.quantity=age<3 ? age*3 : 1; }
    return out;
}

float smmIRGrassValue(int age, boolean collection, boolean progress) {
    if (age<1) return 0;
    item [int] outputs;
    if (age>=8) outputs={$item[Unspeakachu],$item[Stooper],$item[Disgeist],$item[Bowlet],$item[Cornbeefadon],$item[Mu]};
    else outputs={$item[amulet coin],$item[luck incense],$item[muscle band],$item[razor fang],$item[shell bell],$item[smoke ball],$item[Egnaro berry],$item[Glum berry],$item[Jamocha berry],$item[Keese berry],$item[Nadsat berry],$item[Sitrep berry],$item[Snarf berry],$item[Tapioc berry],$item[Mu]};
    float lowest=1000000000.0; int quantity=age>=8 ? 1 : age;
    foreach i, it in outputs lowest=min(lowest,progress ? smmMuseumProgress(it,quantity) : collection ? smmIRRewardValue(it,quantity) : quantity*smmIRSaleValue(it));
    return lowest;
}

float smmIRGardenHarvestValue(string type, int age, int plot) {
    if (type=="grass") return smmIRGrassValue(age,true,false);
    SmmIRGardenYield out=smmIRGardenYield(type,age,plot);
    return out.product==$item[none] ? 0 : smmIRRewardValue(out.product,out.quantity);
}

float smmIRGardenHarvestScore(string type, int age, int plot, boolean collection) {
    if (type=="grass") return smmIRGrassValue(age,collection,false)+(collection ? smmIRGrassValue(age,true,true) : 0);
    SmmIRGardenYield out=smmIRGardenYield(type,age,plot);
    if (out.product==$item[none]) return 0;
    return collection ? smmIRRewardValue(out.product,out.quantity)+smmMuseumProgress(out.product,out.quantity) : out.quantity*smmIRSaleValue(out.product);
}

int smmIRGardenMaxAge(string type) { return type=="grass" ? 8 : (type=="mushroom" || type=="pumpkin") ? 11 : type=="skeleton" ? 6 : type=="peppermint" ? 5 : 7; }

// Finite-horizon dynamic programming: harvest versus grow, one selected crop.
// Rock plots have independent harvest resets, but never extra garden slots.
float smmIRGardenFutureInner(string type, int age, int days, int plot, boolean collection) {
    if (days<1) return 0;
    age=min(smmIRGardenMaxAge(type),max(type=="mushroom" ? 1 : 0,age));
    string key=type+":"+age+":"+days+":"+plot+":"+collection;
    if (smmIRGardenMemo contains key) return smmIRGardenMemo[key];
    float grow=smmIRGardenFutureInner(type,min(smmIRGardenMaxAge(type),age+1),days-1,plot,collection);
    float pick=smmIRGardenHarvestScore(type,age,plot,collection)+smmIRGardenFutureInner(type,1,days-1,plot,false);
    float result=max(grow,pick);
    smmIRGardenMemo[key]=result; return result;
}

float smmIRGardenFuture(string type, int age, int days, int plot) {
    return smmIRGardenFutureInner(type,age,days,plot,true);
}

int smmIRRockAge(int plot) {
    int [item] camp=get_campground();
    item [int] small={$item[groveling gravel],$item[milestone],$item[whet stone]};
    item [int] medium={$item[fruity pebble],$item[bolder boulder],$item[hard rock]};
    item [int] large={$item[lodestone],$item[molehill mountain],$item[strange stalagmite]};
    if (camp contains large[plot]) return 7;
    if (camp contains medium[plot]) return 3+camp[medium[plot]];
    return camp[small[plot]];
}

float smmIRRoseLayout(boolean remaining_only) {
    float value;
    foreach i, point in smmIRGarden {
        if (remaining_only && (point.done || !point.reachable)) continue;
        if (remaining_only && point.kind=="monster" && (my_adventures()<1 || my_mp()<30 || !smmDailyHpHealthy(my_hp(),my_maxhp()))) continue;
        if (point.kind=="food") value+=remaining_only ? smmIRRewardValue($item[black rose bowl])+smmMuseumProgress($item[black rose bowl],1) : smmIRSaleValue($item[black rose bowl]);
        else if (point.kind=="booze") value+=remaining_only ? smmIRRewardValue(to_item("black garden rosé"))+smmMuseumProgress(to_item("black garden rosé"),1) : smmIRSaleValue(to_item("black garden rosé"));
        else if ((point.kind=="incense" || point.kind=="spleen")) value+=remaining_only ? smmIRRewardValue($item[clove incense])+smmMuseumProgress($item[clove incense],1) : smmIRSaleValue($item[clove incense]);
        else if (point.kind=="monster") {
            monster foe=to_monster(replace_string(point.label,"Fight ",""));
            if (foe!=$monster[none]) {
                SmmIRWork gear=smmIRCombatLoadout(foe); gear.kind="garden"; gear.foe=foe;
                value+=max(0,(remaining_only ? smmIRCombatValue(foe,gear)+smmIRWorkProgress(gear) : smmIRCashLoot(foe,item_drop_modifier())+meat_drop(foe))-max(0,smmIRSetting("combatCost",50)));
            }
        }
    }
    return value;
}

void smmIRGardenEvaluate(boolean commit) {
    clear(smmIRGardenModels); clear(smmIRGardenMemo);
    smmIRGardenHorizon=max(1,min(60,smmIRSetting("gardenHorizon",14).to_int()));
    string current=my_garden_type(); int [item] camp=get_campground();
    if (commit) smmIRGardenBreakfast(true);
    string [int] types={"black_rose","rock","mushroom","grass","thanksgarden"};
    item [int] seeds={$item[black garden rose],$item[packet of rock seeds],$item[packet of mushroom spores],$item[packet of tall grass seeds],$item[packet of thanksgarden seeds]};
    foreach i, type in types {
        SmmIRGardenModel model; model.type=type; model.seed=seeds[i]; model.installed=current==type;
        model.owned=model.installed || available_amount(model.seed)>0; model.known=true;
        if (!model.owned) { model.reason="seed not owned/accessible"; smmIRGardenModels[type]=model; continue; }
        if (type=="black_rose") {
            float configured=smmIRSetting("gardenDaily.black_rose",-1);
            if (model.installed && count(smmIRGarden)>0) model.horizon_value=smmIRRoseLayout(true)+max(0,smmIRGardenHorizon-1)*smmIRRoseLayout(false);
            else if (configured>=0) model.horizon_value=max(0,smmIRGardenHorizon-10)*configured; // no growth-day income invented
            else { model.known=false; model.reason="new random maze: future yields unpriced; set gardenDaily.black_rose for a forecast"; }
        } else if (type=="rock") {
            for plot from 0 to 2 model.horizon_value+=smmIRGardenFuture(type,model.installed ? smmIRRockAge(plot) : 0,smmIRGardenHorizon,plot);
        } else if (type=="mushroom") {
            int level=max(1,get_property("mushroomGardenCropLevel").to_int());
            int days=smmIRGardenHorizon-((get_property("_mushroomGardenVisited").to_boolean() || my_adventures()<1) ? 1 : 0);
            model.horizon_value=smmIRGardenFuture(type,level,max(0,days),0)
                +max(0,days)*max(0,smmIRCashLoot($monster[piranha plant],item_drop_modifier())-max(0,smmIRSetting("combatCost",50)));
        } else model.horizon_value=smmIRGardenFuture(type,model.installed ? camp[model.seed] : 0,smmIRGardenHorizon,0);
        if (!model.installed) {
            // Replacing a mature rose garden destroys its layout on rollover.
            // Charge ten days of currently observed income, plus any explicitly
            // valued outfit/puzzle/growth progress, before considering a change.
            if (current=="black_rose") model.switching_cost=10*smmIRRoseLayout(false)+max(0,smmIRSetting("gardenResetValue",0));
            model.switching_cost+=max(0,smmIRSetting("gardenSwitchCost",0));
        }
        smmIRGardenModels[type]=model;
    }
    string [int] older={"pumpkin","peppermint","skeleton","beer","winter"};
    int [int] ids={4760,5404,5880,6751,7070};
    foreach i, type in older if (available_amount(to_item(ids[i]))>0 || current==type) {
        SmmIRGardenModel model; model.type=type; model.seed=to_item(ids[i]); model.owned=true; model.installed=current==type;
        model.known=true;
        model.horizon_value=smmIRGardenFuture(type,model.installed ? camp[model.seed] : 0,smmIRGardenHorizon,0);
        if (!model.installed) {
            if (current=="black_rose") model.switching_cost=10*smmIRRoseLayout(false)+max(0,smmIRSetting("gardenResetValue",0));
            model.switching_cost+=max(0,smmIRSetting("gardenSwitchCost",0));
        }
        smmIRGardenModels[type]=model;
    }
    // Future unrecognized crops are not empty ground worth zero.
    // Pumpkin growth between the huge and ginormous images uses its known lower-bound stage.
    if (!(smmIRGardenModels contains current) && current!="none") {
        SmmIRGardenModel old; old.type=current; old.installed=true; old.owned=true; old.reason="installed older crop has no verified growth model";
        smmIRGardenModels[current]=old;
    }
    // The route never changes the garden: the schedule (smmGarden.ash) does,
    // before the route runs. Rose and Maiden workers see the planted garden.
    smmIRChosenGarden=current;
    print("Shared garden slot: "+current+" planted; the garden schedule (garden.open, garden.close) plants and harvests. Forecasts over "+smmIRGardenHorizon+" days, for comparison only:","blue");
    foreach type, model in smmIRGardenModels if (model.owned)
        print("Garden "+type+": "+(model.known ? "forecast "+round(model.horizon_value)+", reset/switch cost "+round(model.switching_cost)+" objective units" : model.reason)+(model.installed ? " [installed]" : ""),"gray");
}

// The mushroom garden is a zone: it cannot be entered overdrunk, and the worker
// carries no paid turns, so the route's overdrunk filter does not catch it.
boolean smmIRMushroomReady(boolean visited, boolean overdrunk, int adventures, int mp, int hp, int maxhp) {
    return !visited && !overdrunk && adventures>0 && mp>=30 && smmDailyHpHealthy(hp,maxhp);
}

// The day's first adventure in the garden is only the free piranha plant
// fight. The Mushy Center (choice 1410, fertilize or pick) is a second,
// zero-turn adventure, owed once that fight is over: won cleanly, at no turn
// cost, with the day's visit still unrecorded.
boolean smmIRMushroomChoiceOwed(boolean visited, int fights, int turns_spent, boolean clean) {
    return !visited && fights>=1 && turns_spent==0 && clean;
}

// ---------------------------------------------------------------------------
// The mushroom rule (garden.md 5.2). A pure function of today's level and the
// open top-ten gaps; the old rule read a horizon that was not set before the
// route ran, and picked every day.

record SmmIRMushroomPlan {
    int level;         // L: today's level, from the page (smmIRMushroomLevel)
    int [int] missing; // copies still short of top ten, by size level 1-4 (free-range .. giant)
    boolean breakdowns;   // smm.IR.mushroomBreakdown: F7 question 3 approved and F3's worker live
    boolean slabsCovered; // smmIRSlabsCovered
    boolean slabsLoose;   // the loose slabs alone cover them, with nothing left to break down
    boolean slabsSell;    // slabs still have a buyer (smm.IR.gardenSlabsSell, default true)
    int colossals;        // colossal free-range mushrooms held, our shop's listings included
    boolean anyLevel;     // pick at any level: the ascension date, or the last day before an absence
    int bulkyFirst;       // bulky mushrooms still short of first place (5.2.1)
};

// The page decides (5.1). KoLmafia keeps the larger of the page's level and
// its own count, so the worker reads the Mushy Center itself. The page tells
// levels 1 to 4, immense (5 to 10) and colossal (11) apart; 0 is unreadable.
// The texts and images are the ones KoLmafia's ChoiceControl reads for 1410.
int smmIRMushroomPageLevel(string page) {
    if (page.contains_text("walk around inside")) return 11;
    if (page.contains_text("immense mushroom") || page.contains_text("mushgrow5.gif")) return 5;
    if (page.contains_text("giant mushroom") || page.contains_text("mushgrow4.gif")) return 4;
    if (page.contains_text("bulky mushroom") || page.contains_text("mushgrow3.gif")) return 3;
    if (page.contains_text("plump mushroom") || page.contains_text("mushgrow2.gif")) return 2;
    if (page.contains_text("decent-sized mushroom") || page.contains_text("mushgrow1.gif")) return 1;
    return 0;
}

// Today's level L from the page and mushroomGardenCropLevel. Inside the
// immense band the preference places it; a preference of 11 with an immense
// page is level 10 (fertilize, no pick: on 2022-03-13 a pick at "11" gave an
// immense). An unreadable page never reports a colossal.
int smmIRMushroomLevel(int page, int preference) {
    if (page>=1 && page<=4) return page;
    if (page==11) return 11;
    if (page==5) return min(10,max(5,preference));
    return min(10,max(1,preference));
}

// The value KoLmafia's preference should hold after reading the page: the page
// wins when it shows less.
int smmIRMushroomCorrectedPreference(int page, int preference) {
    if (page>=1 && page<=4 && preference>page) return page;
    if (page==5 && preference>10) return 10;
    return preference;
}

int smmIRMushroomVisits(int level) { return level>=1 && level<=4 ? level : level>=5 && level<=10 ? 5 : 11; }

// Slabs are covered when the loose ones, plus two inside each held immense
// mushroom (immense -> slab + giant -> slab + bulky), meet both needs: four for
// the Mushroom Masquerade tattoo, less the pieces already folded, until it is
// claimed or declined; and the slab's top ten less the slabs displayed, unless
// F7 question 1 gives it up. A displayed slab does not come back and a folded
// one cannot turn back into a slab, so the needs are counted apart.
int smmIRSlabsForTattoo(boolean tattooSettled, int folded) { return tattooSettled ? 0 : max(0,4-max(0,folded)); }
boolean smmIRSlabsCovered(int loose, int immense, boolean tattooSettled, int folded, boolean topTenGivenUp, int displayed, int threshold) {
    int tattoo=smmIRSlabsForTattoo(tattooSettled,folded);
    int place=topTenGivenUp ? 0 : max(0,threshold-max(0,displayed));
    return max(0,loose)+2*max(0,immense)>=tattoo+place;
}

// 5.2.1: the crop once no top-ten gap is open. Until F7 is answered
// (breakdowns off) it is always colossal. Then one colossal for sale at a
// time, a spare once the slabs are covered, and immense picks in between
// while slabs have a use or a buyer.
int smmIRMushroomCrop(SmmIRMushroomPlan plan) {
    if (!plan.breakdowns || plan.colossals<1) return 11;
    if (plan.slabsCovered) return plan.colossals<2 ? 11 : plan.slabsSell ? 5 : 11;
    return 5;
}

boolean smmIRMushroomGap(SmmIRMushroomPlan plan, int level) {
    return level>=1 && level<=4 && (plan.missing contains level) && plan.missing[level]>0;
}

// T: the open top-ten gap that needs the fewest visits (copies short times
// visits each), else 5.2.1's crop. While breakdowns are on and the slabs are
// not covered, a gap is chosen in the order bulky, plump, giant, free-range:
// an immense gives two slabs and one of these in five visits.
int smmIRMushroomTarget(SmmIRMushroomPlan plan) {
    if (plan.breakdowns && !plan.slabsCovered) {
        int [int] order={3,2,4,1};
        foreach i, level in order if (smmIRMushroomGap(plan,level)) return level;
    }
    int best=0; int bestVisits=0;
    for level from 1 to 4 if (smmIRMushroomGap(plan,level)) {
        int visits=plan.missing[level]*level;
        if (best==0 || visits<bestVisits) { best=level; bestVisits=visits; }
    }
    return best>0 ? best : smmIRMushroomCrop(plan);
}

// "pick" or "fertilize" at today's level.
string smmIRMushroomAction(SmmIRMushroomPlan plan) {
    int level=plan.level;
    if (level<1) return "fertilize";
    if (plan.anyLevel) return "pick";
    int target=smmIRMushroomTarget(plan);
    if (plan.breakdowns) {
        if (level==11) return "pick";
        if (level>=6) return "fertilize"; // a colossal adds at least a house for one to five visits
        if (!plan.slabsCovered && target<5) return level<5 ? "fertilize" : "pick"; // grow to 5, break down to T
        if (level<target) return "fertilize";
        return "pick"; // L = T; L > T stops at the largest open gap (F3's breakdown)
    }
    if (level<target) return "fertilize";
    if (level==target) return "pick";
    if (smmIRMushroomGap(plan,level)) return "pick";
    // Grow on to the next larger size with an open gap, or to colossal.
    return level>=11 ? "pick" : "fertilize";
}

// ---------------------------------------------------------------------------
// Breakdowns (garden.md R7, 5.2, 5.2.1; #595). Using a mushroom breaks it down
// one size. The executor (smmGarden.ash) uses one at a time and checks each
// result against this table.

item [int] kSmmIRMushroomSizes = {1:$item[free-range mushroom], 2:$item[plump free-range mushroom], 3:$item[bulky free-range mushroom],
    4:$item[giant free-range mushroom], 5:$item[immense free-range mushroom], 11:$item[colossal free-range mushroom]};

int [item] smmIRMushroomYield(int size) {
    int [item] out;
    switch (size) {
    case 11: out[$item[house-sized mushroom]]=1; out[$item[immense free-range mushroom]]=1; break;
    case 5: out[$item[mushroom slab]]=1; out[$item[giant free-range mushroom]]=1; break;
    case 4: out[$item[mushroom slab]]=1; out[$item[bulky free-range mushroom]]=1; break;
    case 3: out[$item[mushroom filet]]=3; out[$item[plump free-range mushroom]]=1; break;
    case 2: out[$item[mushroom filet]]=3; out[$item[free-range mushroom]]=1; break;
    case 1: out[$item[mushroom filet]]=3; break;
    }
    return out;
}

// Where breaking down a mushroom of `size` (1-5) stops: the size left whole,
// `size` itself for no breakdown, or 0 for all the way to filets. The plan is
// the one without this mushroom: its own slabs and size are not counted.
//   slabs short: the first open gap in the order bulky, plump, giant, free-range
//   slabs covered: the largest open gap it can supply
//   no gap: bulky while bulky's first place is open; then all the way, but a
//   mushroom already in stock is kept once the loose slabs alone are enough.
int smmIRMushroomStop(SmmIRMushroomPlan plan, int size, boolean stock) {
    if (size<5) { // a small pick supplies the largest open gap, or stays whole
        for level from 4 downto 1 if (level<=size && smmIRMushroomGap(plan,level)) return level;
        return size;
    }
    if (!plan.slabsCovered) {
        int [int] order={3,2,4,1};
        foreach i, level in order if (smmIRMushroomGap(plan,level)) return level;
    } else for level from 4 downto 1 if (smmIRMushroomGap(plan,level)) return level;
    if (plan.bulkyFirst>0) return 3;
    if (stock) return plan.slabsLoose ? 5 : 0;
    return plan.slabsCovered && !plan.slabsSell ? 5 : 0;
}

// Colossals that may be broken down: past the one for sale, and one spare once
// the slabs are covered (5.2 rule 1). Copies in our shop count as ours, but
// only loose ones past the case's own need (`reserve`) can be used.
int smmIRColossalsToBreak(int loose, int inShop, int reserve, boolean slabsCovered) {
    int free=max(0,loose-max(0,reserve));
    return min(free,max(0,free+max(0,inShop)-(slabsCovered ? 2 : 1)));
}

// Slabs have an order (5.2.1): the tattoo's first, then their own top ten.
// The copies the case may take now: the whole place, or none.
int smmIRSlabsForCase(int loose, int tattoo, boolean topTenGivenUp, int displayed, int threshold) {
    int short=max(0,threshold-max(0,displayed));
    return !topTenGivenUp && loose-max(0,tattoo)>=short ? short : 0;
}

// The colossal's own listing rule (5.2.1): one in our shop at the recent sale
// price, without the portfolio's steady-market check. One recorded sale is
// enough; no sale, no market price or a price under the floor lists nothing.
record SmmIRColossalListing { int list; int price; boolean reprice; string why; };
SmmIRColossalListing smmIRColossalListing(int free, int inShop, int shopPrice, int ourAsk, float average, int sales, int market, int floorPrice) {
    SmmIRColossalListing out;
    if (inShop<1 && free<1) { out.why="none to list"; return out; }
    if (average<=0 || sales<1) { out.why="no recent sale to price it by"; return out; }
    if (market<=0) { out.why="no mall price"; return out; }
    int ask=smmMarketAsk(min(floor(average),market),market); // never more than 10% under the market (#364)
    if (ask<floorPrice) { out.why="it sells for "+ask+", under the "+floorPrice+" its breakdown is worth"; return out; }
    out.price=ask;
    if (inShop<1) out.list=1;
    // Only our own ask is lowered; a price set by hand stays.
    else out.reprice=shopPrice==ourAsk && ask<shopPrice;
    return out;
}

// Rankings are renewed before each new gap (5.2 step 1), and weekly.
boolean smmIRMushroomRefreshDue(string recorded, int target, int oldestDays) {
    return recorded!=target.to_string() || oldestDays<0 || oldestDays>=7;
}

// "Tear Away your Pants!" (skill 7527, from the tearaway pants) against a
// plant: the piranha plant and the rose golem. It may give one adventure a day
// (_tearawayPantsAdvs counts them), so it is cast only until one has come.
boolean smmIRTearawayFight(monster foe, boolean wearing, int gained) {
    return wearing && foe.phylum==$phylum[plant] && gained<1;
}

// The visit's record for the ledger and the test night.
record SmmIRMushroomVisit {
    string action;    // pick, fertilize or "" when the choice was not reached
    int page;         // smmIRMushroomPageLevel before the choice
    int preference;   // mushroomGardenCropLevel before the choice
    int corrected;    // what the page said the preference should be
};
SmmIRMushroomPlan smmIRMushroomToday; // set by the garden schedule before each visit
SmmIRMushroomVisit smmIRMushroomLast;

// The day's mushroom visit, only ever from the garden schedule (garden.open
// step 4, or nightcap.before's retry) through smmIRExecute. The free fight
// first, unless today's is done, then the Mushy Center read from its page and
// answered by the rule above. A stray choice reached by the fight's adventure
// only fertilizes, which never loses a crop.
boolean smmIRMushroomVisitDispatch(SmmIRWork work) {
    smmIRMushroomLast=new SmmIRMushroomVisit();
    if (my_garden_type()!="mushroom" || get_property("_mushroomGardenVisited").to_boolean() || my_inebriety()>inebriety_limit()) return false;
    location garden=$location[Your Mushroom Garden];
    string saved=get_property("choiceAdventure1410");
    int turns=smmIRTurns(); int beaten=have_effect($effect[Beaten Up]);
    try {
        set_property("choiceAdventure1410","1");
        if (get_property("_mushroomGardenFights").to_int()<1) {
            // The pants come off again with the rest of the worker's gear (smmIRExecute).
            if (available_amount($item[tearaway pants])>0 && smmIRTearawayFight($monster[piranha plant],true,get_property("_tearawayPantsAdvs").to_int())
                && smmIREquip($item[tearaway pants])) set_property("smm.IR.combatSkill",7527);
            if (!smmIRAdventure(garden)) return false;
            if (!smmIRMushroomChoiceOwed(get_property("_mushroomGardenVisited").to_boolean(),get_property("_mushroomGardenFights").to_int(),smmIRTurns()-turns,
                current_round()==0 && !handling_choice() && !smmIRNewDefeat(beaten,have_effect($effect[Beaten Up])))) return false;
        }
        // A wandering fight or the Möbius ring can take this visit: finish it,
        // then look again, twice at most.
        string page;
        for look from 1 to 3 {
            page=smmIRVisit(garden.to_url());
            if (current_round()>0) run_combat();
            else if (!(handling_choice() && last_choice()==1562 && smmMobiusHandle())) break;
            if (current_round()>0 || handling_choice() || smmIRNewDefeat(beaten,have_effect($effect[Beaten Up]))) return false;
        }
        if (!handling_choice() || last_choice()!=1410) return false;
        smmIRMushroomLast.page=smmIRMushroomPageLevel(page);
        smmIRMushroomLast.preference=get_property("mushroomGardenCropLevel").to_int();
        smmIRMushroomLast.corrected=smmIRMushroomCorrectedPreference(smmIRMushroomLast.page,smmIRMushroomLast.preference);
        if (smmIRMushroomLast.corrected!=smmIRMushroomLast.preference) {
            print("Mushroom garden: the page shows level "+smmIRMushroomLast.page+", below KoLmafia's "+smmIRMushroomLast.preference+"; corrected.","orange");
            set_property("mushroomGardenCropLevel",smmIRMushroomLast.corrected);
        }
        smmIRMushroomToday.level=smmIRMushroomLevel(smmIRMushroomLast.page,smmIRMushroomLast.corrected);
        smmIRMushroomLast.action=smmIRMushroomAction(smmIRMushroomToday);
        run_choice(smmIRMushroomLast.action=="pick" ? 2 : 1);
    }
    finally { set_property("choiceAdventure1410",saved); }
    return get_property("_mushroomGardenVisited").to_boolean() && current_round()==0 && !handling_choice();
}

// One point of the rose maze: loot it, or fight its monster. True when the
// maze then shows it done.
boolean smmIRGardenPointVisit(SmmIRWork work) {
    string page=smmIRVisit("campground.php?action=rosegarden");
    SmmIRGardenPoint [int] points=smmIRParseGarden(page);
    if (!handling_choice() || last_choice()!=1637 || !(points contains work.option) || points[work.option].done || !points[work.option].reachable) { smmIRLeaveChoice(1637,2); return false; }
    run_choice(1,work.parameters);
    if (current_round()>0) run_combat();
    if (current_round()>0 || (handling_choice() && last_choice()!=1637)) return false;
    page=smmIRVisit("campground.php?action=rosegarden");
    smmIRGarden=smmIRParseGarden(page); smmIRLeaveChoice(1637,2);
    return (smmIRGarden contains work.option) && smmIRGarden[work.option].done;
}

// A rose fight for the locket (garden.open step 2, #596): the combat lover's
// locket on, and the tearaway pants against the rose golem. No locket, no
// fight: garbo still has it. The locket goes on last, so nothing replaces it.
boolean smmIRRosePhotoDispatch(SmmIRWork work) {
    if (work.foe==$monster[none] || my_inebriety()>inebriety_limit()) return false;
    item locket=$item[combat lover's locket];
    boolean pants=available_amount($item[tearaway pants])>0 && smmIRTearawayFight(work.foe,true,get_property("_tearawayPantsAdvs").to_int())
        && smmIREquip($item[tearaway pants]);
    if (!smmIREquip(locket) || equipped_amount(locket)<1) return false;
    if (pants) set_property("smm.IR.combatSkill",7527);
    return smmIRGardenPointVisit(work);
}

boolean smmIRGardenDispatch(SmmIRWork work) {
    if (work.kind=="garden.mushroom") return smmIRMushroomVisitDispatch(work);
    if (work.kind=="garden.photo") return smmIRRosePhotoDispatch(work);
    return false;
}

void smmIRBreakfast() {
    if (!inRonin()) smmIRGardenBreakfast(smmIREnabled());
    cli_execute("breakfast");
}
