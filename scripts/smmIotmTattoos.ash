import <smmIotmRouteMore.ash>
import <smmTattoos.ash>

string smmIRTattooPage;
boolean smmIRTattoosRead;

int [string] smmIRTattooTakerCosts() {
    int [string] costs;
    costs["taker.rum"]=6; costs["taker.anchor"]=1; costs["taker.mast"]=1; costs["taker.gold"]=6;
    return costs;
}

float smmIRTakerShadow(string pool) {
    string [int] pools={"taker.spice","taker.rum","taker.anchor","taker.mast","taker.silk","taker.gold"};
    float shadow;
    foreach product, recipe in smmIRTakerRecipes() {
        if (boolean_modifier(product,"Lasts Until Rollover")) continue;
        foreach i, n in split_string(recipe,",") if (pools[i]==pool && n.to_int()>0)
            shadow=max(shadow,smmIRRewardValue(product)/n.to_int());
    }
    // Conservatively price each currency as if the other required inputs were
    // free. Summing these upper bounds never calls stored supplies worthless.
    return max(shadow,max(0,smmIRSetting(pool+"Value",0)));
}

int [item] smmIRTattooPhysicalCosts(item kit,string mode) {
    int [item] costs;
    if (mode=="owned") costs[kit]=1;
    else if (mode=="leaves") costs[$item[inflammable leaf]]=11111;
    else if (mode=="shop") costs=sell_cost(kit.seller,kit);
    return costs;
}

boolean smmIRTattooCanAcquire(item kit,string mode) {
    if (mode=="taker") {
        if (kit!=$item[jolly roger tattoo kit] || get_workshed()!=$item[TakerSpace letter of Marque]
            || !get_property("_takerSpaceSuppliesDelivered").to_boolean() || creatable_amount(kit)<1) return false;
        foreach pool, cost in smmIRTattooTakerCosts()
            if (smmRPSpendable(pool,smmIROwner,smmIRPools(),smmRPReservations())<cost) return false;
        return true;
    }
    if (mode=="leaves" && (kit!=$item[super-heated leaf] || !(get_campground() contains $item[A Guide to Burning Leaves])
        || get_property("_leafTattooCrafted").to_boolean() || creatable_amount(kit)<1
        || item_amount($item[inflammable leaf])-11111<max(0,smmIRSetting("leafReserve",0).to_int()))) return false;
    if (mode=="shop" && (kit.seller==$coinmaster[none] || !is_accessible(kit.seller))) return false;
    int [item] costs=smmIRTattooPhysicalCosts(kit,mode);
    if (!smmIRPhysicalMayPay(costs,1)) return false;
    foreach input, amount in costs if (input==$item[Interesting Coin]
        && item_amount(input)-amount<max(1,smmIRSetting("coinReserve",10000000).to_int())) return false;
    return mode=="owned" || mode=="shop" || mode=="leaves";
}

string smmIRTattooMode(item kit) {
    if (smmIRTattooCanAcquire(kit,"owned")) return "owned";
    if (smmIRTattooCanAcquire(kit,"shop")) return "shop";
    if (smmIRTattooCanAcquire(kit,"leaves")) return "leaves";
    if (smmIRTattooCanAcquire(kit,"taker")) return "taker";
    return "";
}

string smmIRTattooCostKey(item kit,string mode) {
    return mode=="taker" ? "taker.rum=6,taker.anchor=1,taker.mast=1,taker.gold=6"
        : (mode=="shop" ? kit.seller.shopid+"|" : "")+smmIRPhysicalCostKey(smmIRTattooPhysicalCosts(kit,mode));
}

void smmIRGenerateTattoos() {
    if (my_id()<1 || get_property("smm.IR.tattoos")=="false") return;
    if (!smmIRTattoosRead) { smmIRTattooPage=smmIRVisit("account_tattoos.php"); smmIRTattoosRead=true; }
    if (!smmCTattooPageValid(smmIRTattooPage)) { smmIRNote("Tattoo page unreadable: no missing unlock or purchase inferred."); return; }
    string [string] outfits=smmTattooOutfits();
    if (smmTattooOutfitsProblem(outfits)!="") smmIRNote(smmTattooOutfitsProblem(outfits));
    if (get_property("questM02Artist")=="finished") foreach name, image in smmTattooClaims(outfits,smmCTattoos(smmIRTattooPage)) {
        SmmIRWork work; work.kind="tattoo.outfit"; work.parameters=name; work.counter=image;
        work.why="Missing outfit tattoo with every wearable piece already in inventory/equipped; no acquisition or item consumption.";
        work.expect="Artist confirms a new tattoo; fresh unlocked list contains "+image+". Turns, adventures and Meat unchanged; route restores equipment.";
        string id="completion.outfit."+image;
        smmIRAdd(id,"Claim owned outfit tattoo: "+name,work,0,0,"",0);
        smmIRGoal(id,"tattoo."+image,max(1,smmIRSetting("completionValue",smmIRTurnValue())));
    }
    foreach kit, image in smmTattooKits() {
        if (!smmTattooMissing(kit,smmIRTattooPage)) continue;
        string mode=smmIRTattooMode(kit);
        if (mode=="") continue;
        float input;
        if (mode=="taker") foreach pool, amount in smmIRTattooTakerCosts() input+=amount*smmIRTakerShadow(pool);
        else foreach it, amount in smmIRTattooPhysicalCosts(kit,mode) input+=smmIRInputValue(it,amount);
        if (input>=1000000000.0 || input>smmIRCollectionRemaining()) continue;
        SmmIRWork work; work.kind="tattoo.unlock"; work.product=kit; work.counter=mode; work.parameters=smmIRTattooCostKey(kit,mode);
        work.why="Missing permanent tattoo "+image+": acquire/use one "+kit+" through "+mode+". Input opportunity cost "+round(input)+" Meat; existing Museum stock and currency reserves stay protected. Only the funded collection-loss allowance pays for this unlock.";
        work.expect="Fresh tattoo page contains "+image+", exactly one kit is used, inputs match the quoted recipe, and turns, adventures, Meat and MP are unchanged.";
        string id="completion.tattoo."+kit.to_int();
        smmIRAdd(id,"Unlock permanent tattoo: "+image,work,0,input,"",0);
        smmIRGoal(id,"tattoo."+image,input+max(1,smmIRSetting("completionValue",smmIRTurnValue())));
        if (!(smmIRActions contains id)) continue;
        if (mode=="taker") foreach pool, amount in smmIRTattooTakerCosts() smmIRActions[id].costs[pool]=amount;
        else foreach it, amount in smmIRTattooPhysicalCosts(kit,mode) {
            smmIRActions[id].costs["route.item."+it.to_int()]=amount;
            if (it==$item[Interesting Coin]) {
                smmIRActions[id].costs["route.coins"]=amount;
                smmIRActions[id].costs["route.coinWallet"]=amount;
            }
        }
    }
}

boolean smmIRTattooDispatch(SmmIRWork work) {
    if (my_id()<1 || work.kind!="tattoo.unlock" || work.allowed_turns!=0 || work.batch<0 || max(1,work.batch)!=1
        || current_round()>0 || handling_choice() || work.parameters!=smmIRTattooCostKey(work.product,work.counter)
        || !smmIRTattooCanAcquire(work.product,work.counter)) return false;
    string page=smmIRVisit("account_tattoos.php");
    if (!smmTattooMissing(work.product,page)) return false;
    int turns=total_turns_played(); int adv=my_adventures(); int meat=my_meat(); int mp=my_mp(); int kits=item_amount(work.product);
    int [item] before;
    foreach it in smmIRTattooPhysicalCosts(work.product,work.counter) before[it]=item_amount(it);
    SmmRPResource [string] resources=smmRPLiveResources();
    if (work.counter=="shop") {
        if (!buy(work.product.seller,1,work.product)) return false;
    }
    else if (work.counter=="taker" || work.counter=="leaves") {
        boolean created=smmIRCreate(1,work.product);
        smmIRWalkAway(work.counter=="taker" ? 1537 : 1510);
    }
    if (work.counter!="owned" && item_amount(work.product)!=kits+1) return false;
    if (work.counter=="taker") {
        SmmRPResource [string] after=smmRPLiveResources();
        foreach pool, amount in smmIRTattooTakerCosts() if (resources[pool].remaining-after[pool].remaining!=amount) return false;
    } else if (work.counter!="owned") foreach it, amount in smmIRTattooPhysicalCosts(work.product,work.counter)
        if (item_amount(it)!=before[it]-amount) return false;
    boolean used=use(1,work.product);
    smmIRTattooPage=smmIRVisit("account_tattoos.php"); smmIRTattoosRead=true;
    return used && smmCTattooPageValid(smmIRTattooPage) && smmCTattoos(smmIRTattooPage)[smmTattooKits()[work.product]]
        && item_amount(work.product)==kits-(work.counter=="owned" ? 1 : 0)
        && total_turns_played()==turns && my_adventures()==adv && my_meat()==meat && my_mp()==mp && current_round()==0 && !handling_choice();
}

// The Pretentious Artist's link on the Wrong Side of the Tracks. The game has
// two: KoLmafia and other scripts start the quest through artist_noquest, and
// KoLmafia trades rat whiskers through artist_quest once it is finished. So
// take the one the map shows, and artist_quest when neither can be read.
string smmIRArtistUrl(string townPage) {
    matcher link=create_matcher("action=(townwrong_artist_(?:no)?quest)\\b",townPage);
    return "place.php?whichplace=town_wrong&action="+(link.find() ? link.group(1) : "townwrong_artist_quest");
}

boolean smmIROutfitTattooDispatch(SmmIRWork work) {
    if (my_id()<1 || work.kind!="tattoo.outfit" || work.allowed_turns!=0 || work.batch<0 || max(1,work.batch)!=1
        || get_property("questM02Artist")!="finished" || current_round()>0 || handling_choice()
        || smmTattooOutfits()[work.parameters]!=work.counter || work.counter=="" || !smmTattooOutfitOwned(work.parameters)) return false;
    string page=smmIRVisit("account_tattoos.php");
    if (!smmCTattooPageValid(page) || smmCTattoos(page)[work.counter]) return false;
    int turns=total_turns_played(); int adv=my_adventures(); int meat=my_meat();
    int [item] before=smmTargetHoldings();
    if (!outfit(work.parameters) || !is_wearing_outfit(work.parameters)) return false;
    string result=smmIRVisit(smmIRArtistUrl(smmIRVisit("place.php?whichplace=town_wrong")));
    smmIRTattooPage=smmIRVisit("account_tattoos.php"); smmIRTattoosRead=true;
    int [item] after=smmTargetHoldings();
    foreach it, quantity in before if (after[it]!=quantity) return false;
    foreach it, quantity in after if (before[it]!=quantity) return false;
    return result.contains_text("You have unlocked a new tattoo.") && smmCTattooPageValid(smmIRTattooPage)
        && smmCTattoos(smmIRTattooPage)[work.counter] && total_turns_played()==turns && my_adventures()==adv
        && my_meat()==meat && current_round()==0 && !handling_choice();
}
