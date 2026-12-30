import <smmIotmRouteCore.ash>
import <smmIotmRouteExtras.ash>

// Second adapter batch, continuing in reverse release order after the first
// execution layer. Every worker here is free of adventures, produces a real
// item (or a confirmed daily flag) and is confirmed by an observed change.
// Mechanics are taken from the local KoLmafia source: coinmasters.txt,
// concoctions.txt, TakerSpaceRequest, BurningLeavesRequest and defaults.txt.

// Small per-day/ascension counters for limits the game does not track itself.
int smmIRDayCount(string name) {
    return get_property("smm.IR."+name+"Epoch")==smmRPEpoch() ? get_property("smm.IR."+name).to_int() : 0;
}

void smmIRDayBump(string name, int amount) {
    if (amount<1) return;
    int used=smmIRDayCount(name);
    set_property("smm.IR."+name+"Epoch",smmRPEpoch()); set_property("smm.IR."+name,used+amount);
}

// Walk away from a non-binding choice (workshed, leaf pile) so the route never
// reports an unfinished encounter for a page that merely stayed open.
void smmIRWalkAway(int choice) {
    if (handling_choice() && last_choice()==choice) smmIRVisit("main.php");
}

void smmIRMoreDiscover() {
    // The ember balance is only trustworthy after the shop was seen today.
    if (my_id()>0 && current_round()==0 && !handling_choice()
        && available_amount($item[Sept-Ember Censer])>0 && !get_property("_septEmberBalanceChecked").to_boolean())
        smmIRVisit("shop.php?whichshop=september");
}

// 2025-10 blood cubic zirconia: only the three item-making skills, and only
// the cheap early casts. Substat prices escalate steeply, so the cast count is
// capped and the observed substat loss is checked after every cast.
int smmIRSubstats() {
    return my_basestat($stat[submuscle])+my_basestat($stat[submysticality])+my_basestat($stat[submoxie]);
}

float smmIRZirconiaEstimate(int casts) {
    // Reported schedule: 11, 23, 37, then ten times as much every three casts.
    // An estimate for planning only; the worker measures the real loss.
    if (casts<0) return 0.0;
    float [int] base={11.0,23.0,37.0};
    float cost=base[casts % 3];
    int tier=casts/3;
    while (tier>0) { cost*=10; tier-=1; }
    return cost;
}

boolean smmIRZirconiaAllowed(int casts, int cap) {
    return casts>=0 && casts<min(22,max(0,cap));
}

boolean smmIRZirconiaSpecValid(skill sk, item product, string counter) {
    if (sk==to_skill(7577)) return product==$item[blood thinner] && counter=="_bczBloodThinnerCasts";
    if (sk==to_skill(7578)) return product==$item[spinal tapas] && counter=="_bczSpinalTapasCasts";
    if (sk==to_skill(7579)) return product==$item[pheromone cocktail] && counter=="_bczPheromoneCocktailCasts";
    return false;
}

void smmIRGenerateZirconia() {
    item gem=$item[blood cubic zirconia];
    if (my_id()<1 || smmWearableAmount(gem)<1 || !can_equip(gem)) return;
    int [int] ids={7577,7578,7579};
    item [int] products={$item[blood thinner],$item[spinal tapas],$item[pheromone cocktail]};
    string [int] counters={"_bczBloodThinnerCasts","_bczSpinalTapasCasts","_bczPheromoneCocktailCasts"};
    int cap=min(22,max(0,smmIRSetting("bczCasts",3).to_int()));
    foreach i, id in ids {
        int casts=get_property(counters[i]).to_int();
        if (!smmIRZirconiaAllowed(casts,cap)) continue;
        float cost=smmIRZirconiaEstimate(casts)*max(0,smmIRSetting("substatValue",1));
        float value=smmIRRewardValue(products[i]);
        SmmIRWork work; work.kind="more.cast"; work.cast=to_skill(id); work.product=products[i]; work.counter=counters[i];
        work.option=ceil(smmIRZirconiaEstimate(casts)).to_int();
        work.why="Cast "+(casts+1)+" of "+work.cast+" costs about "+work.option+" base substats (valued at "+round(cost)+" Meat). It makes a "+products[i]+" worth "+round(value)+" Meat; "+smmIRValueNote(products[i])+". Only the cheapest casts (up to "+cap+" per skill today) are taken.";
        work.expect="Cast succeeds, "+products[i]+" +1 in inventory, and the substat loss stays near "+work.option+" (the worker stops this skill if it is far higher).";
        if (value>cost || (smmMuseumEnabled() && smmMuseumProgress(products[i],1)>0))
            smmIRAdd("2025-10.bcz."+id,"Zirconia: cheap cast "+(casts+1)+" making "+products[i],work,value,cost,"",0);
    }
}

// 2025-01 McHugeLarge duffel bag: unpack the ski set once per ascension.
boolean smmIRDuffelReady() {
    if (my_id()<1 || current_round()>0 || handling_choice() || available_amount($item[McHugeLarge duffel bag])<1) return false;
    foreach it in $items[McHugeLarge left pole,McHugeLarge right pole,McHugeLarge left ski,McHugeLarge right ski]
        if (available_amount(it)>0) return false;
    return true;
}

void smmIRGenerateDuffel() {
    if (!smmIRDuffelReady()) return;
    SmmIRWork work; work.kind="more.duffel"; work.product=$item[McHugeLarge left pole];
    work.why="Free once per ascension: unpacking the duffel bag gives the McHugeLarge ski set (pole, skis). No Meat value is claimed; it is taken as a free utility and collection item.";
    work.expect="The four McHugeLarge pieces (left/right pole, left/right ski) appear in inventory.";
    smmIRAdd("2025-01.duffel","Unpack this ascension's McHugeLarge ski set",work,0,0,"",0);
    smmIRUtility("2025-01.duffel");
}

// 2024-12 TakerSpace: collect the delivery, then turn supplies into products.
// Costs are spice, rum, anchor, mast, silk, gold (from TakerSpaceRequest).
string [item] smmIRTakerRecipes() {
    string [item] recipes;
    recipes[$item[deft pirate hook]]="0,0,1,1,0,1"; recipes[$item[iron tricorn hat]]="0,0,2,1,0,0";
    recipes[$item[jolly roger flag]]="0,1,0,1,1,0"; recipes[$item[sleeping profane parrot]]="15,3,0,0,2,1";
    recipes[$item[pirrrate's currrse]]="2,2,0,0,0,0"; recipes[$item[tankard of spiced rum]]="1,2,0,0,0,0";
    recipes[$item[tankard of spiced Goldschlepper]]="0,2,0,0,0,1"; recipes[$item[packaged luxury garment]]="0,0,0,0,3,2";
    recipes[$item[harpoon]]="0,0,0,2,0,0"; recipes[$item[chili powder cutlass]]="5,0,1,0,0,0";
    recipes[$item[cursed Aztec tamale]]="2,0,0,0,0,0"; recipes[$item[golden pet rock]]="0,0,0,0,0,7";
    recipes[$item[groggles]]="0,6,0,0,0,0"; recipes[$item[anchor bomb]]="0,1,3,1,0,1";
    recipes[$item[silky pirate drawers]]="0,0,0,0,2,0"; recipes[$item[spices]]="1,0,0,0,0,0";
    // The tattoo kit and dinghy are one-time unlocks, not collection stock.
    return recipes;
}

boolean smmIRTakerCollectReady() {
    return my_id()>0 && current_round()==0 && !handling_choice()
        && get_workshed()==$item[TakerSpace letter of Marque]
        && !get_property("_takerSpaceSuppliesDelivered").to_boolean();
}

boolean smmIRTakerSupplyReady(item product, int copies) {
    if (copies<1 || product==$item[none] || boolean_modifier(product,"Lasts Until Rollover")) return false;
    string [item] recipes=smmIRTakerRecipes();
    if (!(recipes contains product)) return false;
    string [int] props={"takerSpaceSpice","takerSpaceRum","takerSpaceAnchor","takerSpaceMast","takerSpaceSilk","takerSpaceGold"};
    string [int] pools={"taker.spice","taker.rum","taker.anchor","taker.mast","taker.silk","taker.gold"};
    SmmRPResource [string] live=smmIRPools();
    SmmRPReservation [int] holds=smmRPReservations();
    foreach i, amount in split_string(recipes[product],",") {
        int need=amount.to_int()*copies;
        if (need>0 && (get_property(props[i]).to_int()<need || smmRPSpendable(pools[i],smmIROwner,live,holds)<need)) return false;
    }
    return true;
}

void smmIRGenerateTaker() {
    if (get_workshed()!=$item[TakerSpace letter of Marque]) return;
    if (!get_property("_takerSpaceSuppliesDelivered").to_boolean()) {
        if (!smmIRTakerCollectReady()) return;
        SmmIRWork work; work.kind="more.taker.collect"; work.counter="_takerSpaceSuppliesDelivered";
        work.why="The daily TakerSpace delivery is free and must be collected before any supplies can be spent; supply counts are unreliable until it is seen.";
        work.expect="Spice, rum, anchors and masts rise by about 3 each and silk and gold by about 1 each; the delivered flag becomes true.";
        smmIRAdd("2024-12.taker.collect","Collect today's TakerSpace delivery",work,0,0,"",0);
        smmIRUtility("2024-12.taker.collect");
        return; // supply counts are stale until the delivery is seen
    }
    string [int] pools={"taker.spice","taker.rum","taker.anchor","taker.mast","taker.silk","taker.gold"};
    string [int] props={"takerSpaceSpice","takerSpaceRum","takerSpaceAnchor","takerSpaceMast","takerSpaceSilk","takerSpaceGold"};
    float [int] delivery={3.0,3.0,3.0,3.0,1.0,1.0};
    // Supplies persist between days. Find the product earning most per day of
    // deliveries; while it is unaffordable, its supplies are saved, not spent
    // on cheap goods (a parrot needs five days of spices, a pet rock seven of gold).
    item target; float best_rate; int [int] saved;
    foreach it, recipe in smmIRTakerRecipes() {
        if (boolean_modifier(it,"Lasts Until Rollover")) continue;
        float days=1;
        foreach i, amount in split_string(recipe,",") days=max(days,amount.to_int()/delivery[i]);
        float rate=(smmIRRewardValue(it)+(smmMuseumEnabled() ? smmMuseumProgress(it,1) : 0))/days;
        if (rate>best_rate) { best_rate=rate; target=it; }
    }
    if (target!=$item[none] && creatable_amount(target)<1) {
        foreach i, amount in split_string(smmIRTakerRecipes()[target],",") saved[i]=amount.to_int();
        smmIRNote("TakerSpace supplies are being saved toward "+target+".");
    }
    foreach it, recipe in smmIRTakerRecipes() {
        // Rollover-melting gear is not permanent inventory or Museum stock.
        if (boolean_modifier(it,"Lasts Until Rollover") || creatable_amount(it)<1) continue;
        float value=smmIRRewardValue(it);
        if (value<=0 && !(smmMuseumEnabled() && smmMuseumProgress(it,1)>0)) continue;
        // Copies that fit without dipping into supplies saved for the target.
        int copies=creatable_amount(it);
        foreach i, amount in split_string(recipe,",") if (amount.to_int()>0) {
            int have=get_property(props[i]).to_int();
            copies=min(copies,(have-min(have,saved[i]))/amount.to_int());
        }
        if (copies<1) continue;
        SmmIRWork work; work.kind="more.create"; work.product=it; work.choice_id=1537;
        string id="2024-12.taker."+it.to_int();
        string [int] names={"spice","rum","anchor","mast","silk","gold"}; string uses;
        foreach i, amount in split_string(recipe,",") if (amount.to_int()>0) uses+=(uses=="" ? "" : ", ")+amount+" "+names[i];
        work.why="Spends "+uses+" of stored TakerSpace supplies. Supplies carry over and have no other use, so the cost is the products they would otherwise make; "+smmIRValueNote(it)+(it==target ? ". This is the best product per day of deliveries." : ". Supplies needed to save up for "+target+" are not touched.");
        work.expect=it+" +1 in inventory and "+uses+" removed from the supply counters, per copy.";
        smmIRAdd(id,"TakerSpace: make "+it,work,value,0,"",0);
        if (!(smmIRActions contains id)) continue;
        foreach i, amount in split_string(recipe,",") if (amount.to_int()>0) smmIRActions[id].costs[pools[i]]=amount.to_int();
        smmIRBatch(id,copies);
    }
}

// 2024-09 Sept-Ember Censer: spend embers above the reserve on the product
// that sells best or closes a collection gap. Untradeable gear has no invented
// resale value and is only bought for a known Museum gap.
int smmIREmbersSpendable() {
    if (available_amount($item[Sept-Ember Censer])<1 || !get_property("_septEmberBalanceChecked").to_boolean()) return 0;
    int available=min(get_property("availableSeptEmbers").to_int(),smmRPSpendable("embers",smmIROwner,smmIRPools(),smmRPReservations()));
    return max(0,available-max(0,smmIRSetting("emberReserve",0).to_int()));
}

void smmIRGenerateEmbers() {
    int spendable=smmIREmbersSpendable();
    if (spendable<1) return;
    coinmaster shop=$coinmaster[Sept-Ember Censer];
    if (!is_accessible(shop)) return;
    foreach it in $items[bembershoot,blade of dismemberment,embers-only jacket,hat of remembering,wheel of camembert,
        Mmm-brr! brand mouthwash,head of emberg lettuce,Septapus summoning charm,throwin' ember,structural ember,miniature Embering Hulk] {
        int price=smmIRShopPrice(shop,it);
        if (price<1 || price>spendable) continue;
        float value=smmIRRewardValue(it);
        if (value<=0 && !(smmMuseumEnabled() && smmMuseumProgress(it,1)>0)) continue;
        SmmIRWork work; work.kind="more.buy"; work.product=it; work.option=price;
        work.why="Embers are a daily currency with no sale value, so only the "+(spendable)+" above the reserve are spendable. This buys "+it+" for "+price+" embers; "+smmIRValueNote(it)+". Embers are shared across candidates, so the planner takes the best use.";
        work.expect=it+" +1 in inventory and the ember balance drops by "+price+", per copy.";
        string id="2024-09.ember."+it.to_int();
        smmIRAdd(id,"Spend embers on "+it,work,value,price*max(0,smmIRSetting("emberValue",0)),"embers",price);
        if (!(smmIRActions contains id)) continue;
        smmIRActions[id].costs["route.embers"]=price;
        smmIRBatch(id,spendable/price);
    }
}

// 2024-06 Mini Kiwi: trade surplus mini kiwis at the Kiwi Kwiki Mart when the
// product is worth more than the kiwis. Kiwis are tradeable and a Museum item,
// so they carry their own sale or collection cost. Read the complete native
// recipe: the kiwitini also consumes a bottle of vodka.
string smmIRPhysicalCostKey(int [item] costs) {
    if (count(costs)<1) return "";
    string key;
    foreach input, amount in costs {
        if (input==$item[none] || amount<1) return "";
        key+=input.to_int()+":"+amount+";";
    }
    return key;
}

string smmIRKiwiCostKey(int [item] costs) {
    return (costs contains $item[mini kiwi]) && costs[$item[mini kiwi]]>0 ? smmIRPhysicalCostKey(costs) : "";
}

boolean smmIRPhysicalMayPay(int [item] costs,int copies) {
    if (copies<1 || smmIRPhysicalCostKey(costs)=="") return false;
    foreach input, amount in costs if (item_amount(input)<amount*copies || !smmIRMayConsume(input,amount*copies)) return false;
    return true;
}

boolean smmIRKiwiMayPay(int [item] costs, int copies) {
    return smmIRKiwiCostKey(costs)!="" && smmIRPhysicalMayPay(costs,copies);
}

boolean smmIRKiwiDailyAllowed(item product, int copies, int used, int cap, boolean spiritsBought) {
    if (copies<1 || used<0 || copies>max(0,cap)-used) return false;
    return product!=$item[mini kiwi intoxicating spirits] || (copies==1 && !spiritsBought);
}

void smmIRGenerateKiwi() {
    item kiwi=$item[mini kiwi];
    coinmaster shop=$coinmaster[Kiwi Kwiki Mart];
    int trades=max(0,smmIRSetting("kiwiBuyCap",5).to_int())-smmIRDayCount("kiwiBuys");
    if (item_amount(kiwi)<1 || !is_accessible(shop) || trades<1) return;
    foreach it in $items[mini kiwi bikini,mini kiwi icepick,mini kiwi whipping stick,mini kiwi invisible dirigible,mini kiwi silicon tiepin,
        mini kiwi intoxicating spirits,mini kiwi antimilitaristic hippy petition,mini kiwi illicit antibiotic,mini kiwi tipi,mini kiwitini] {
        if (it==$item[mini kiwi intoxicating spirits] && get_property("_miniKiwiIntoxicatingSpiritsBought").to_boolean()) continue;
        int [item] recipe=sell_cost(shop,it);
        if (!smmIRKiwiMayPay(recipe,1)) continue;
        float value=smmIRRewardValue(it); float inputCost;
        string ingredients;
        foreach input, amount in recipe {
            inputCost+=smmIRInputValue(input,amount);
            ingredients+=(ingredients=="" ? "" : ", ")+amount+" "+input;
        }
        if (value<=inputCost && !(smmMuseumEnabled() && smmMuseumProgress(it,1)>0)) continue;
        SmmIRWork work; work.kind="more.kiwi"; work.product=it; work.parameters=smmIRKiwiCostKey(recipe); work.counter="kiwiBuys";
        work.why="Pays "+ingredients+" (worth "+round(inputCost)+" Meat as inputs) for "+it+", worth "+round(value)+" Meat; "+smmIRValueNote(it)+". All ingredients use shared inventory pools and Museum reserves.";
        work.expect=it+" +1 in inventory and exactly "+ingredients+" consumed, per copy.";
        string id="2024-06.kiwi."+it.to_int();
        smmIRAdd(id,"Trade "+ingredients+" for "+it,work,value,inputCost,"",0);
        if (!(smmIRActions contains id)) continue;
        foreach input, amount in recipe smmIRActions[id].costs["route.item."+input.to_int()]=amount;
        // The daily cap is shared by every kiwi trade in the plan.
        smmIRActions[id].costs["route.kiwiBuys"]=1;
        smmIRBatch(id,it==$item[mini kiwi intoxicating spirits] ? 1 : trades);
    }
}

// 2023-11 A Guide to Burning Leaves: the free daily jump, and a bounded number
// of leaf conversions. Leaves are themselves a Museum item, so the shared
// consumption rules decide whether any may be burned at all.
int smmIRLeafJumpOption(string [int] options) {
    foreach option, label in options
        if (label.to_lower_case().starts_with("jump in the flames")) return option;
    return 0;
}

boolean smmIRLeafJumpReady(boolean jumped,int leavesBurned) { return !jumped && leavesBurned>0; }

monster smmIRLeafMonster(int leaves) {
    switch (leaves) {
    case 11: return $monster[flaming leaflet];
    case 111: return $monster[flaming monstera];
    case 666: return $monster[leaviathan];
    }
    return $monster[none];
}

boolean smmIRLeafFightReady(SmmIRWork work) {
    return my_id()>0 && work.kind=="more.leaves.fight" && smmIRLeafMonster(work.option)==work.foe
        && work.foe!=$monster[none] && work.allowed_turns==0 && work.batch>=0 && max(1,work.batch)==1
        && (get_campground() contains $item[A Guide to Burning Leaves]) && current_round()==0 && !handling_choice()
        && !isOverdrunk() && have_effect($effect[Beaten Up])==0 && smmDailyHpHealthy(my_hp(),my_maxhp()) && my_mp()>=30
        && smmRPSpendable("leaves.fights",smmIROwner,smmIRPools(),smmRPReservations())>0
        && item_amount($item[inflammable leaf])-max(0,smmIRSetting("leafReserve",0).to_int())>=work.option
        && smmIRMayConsume($item[inflammable leaf],work.option);
}

boolean [item] smmIRLeafCraftItems() {
    return $items[autumnic bomb,distilled resin,autumnal aegis,lit leaf lasso,forest canopy bed,autumnic balm,day shortener,coping juice];
}

boolean smmIRLeafCraftAllowed(item product, int copies, int used, int cap) {
    if (copies<1 || used<0 || copies>max(0,cap)-used) return false;
    return smmIRLeafCraftItems() contains product;
}

void smmIRGenerateLeafFights() {
    if (!(get_campground() contains $item[A Guide to Burning Leaves])) return;
    foreach leaves in $ints[11,111,666] {
        monster foe=smmIRLeafMonster(leaves);
        SmmIRWork work=smmIRCombatLoadout(foe); work.kind="more.leaves.fight"; work.foe=foe; work.option=leaves;
        if (!smmIRLeafFightReady(work)) continue;
        float input=smmIRInputValue($item[inflammable leaf],leaves)+max(0,smmIRSetting("combatCost",50));
        work.why="One of the shared five daily free leaf fights: burn "+leaves+" owned leaves for "+foe+". Charge their sale/Museum opportunity cost and the combat allowance. Known ordinary loot and familiar returns only; ranged multi-drops are not credited.";
        work.expect="Win against "+foe+", _leafMonstersFought +1 and exactly "+leaves+" leaves consumed after accounting for observed leaf rewards, with no adventure or net Meat loss.";
        string id="2023-11.leaves.fight."+leaves;
        smmIRAdd(id,"Burn leaves to fight "+foe,work,smmIRCombatValue(foe,work),input,"leaves.fights",1);
        if (smmIRActions contains id) {
            smmIRActions[id].costs["route.item."+$item[inflammable leaf].to_int()]=leaves;
            if (work.companion==$familiar[Sword of S Words]) smmIRActions[id].costs["sword.loot"]=1;
        }
    }
}

void smmIRGenerateLeaves() {
    if (!(get_campground() contains $item[A Guide to Burning Leaves])) return;
    smmIRGenerateLeafFights();
    if (smmIRLeafJumpReady(get_property("_leavesJumped").to_boolean(),get_property("_leavesBurned").to_int())) {
        SmmIRWork work; work.kind="more.leaves.jump"; work.counter="_leavesJumped";
        work.why="When the leaf page offers Jump in the Flames, the daily jump costs no adventure and grants Aura of Fire. It makes no leaves; the worker never burns leaves to enable it.";
        work.expect="The offered jump grants Aura of Fire and the daily jumped flag becomes true.";
        smmIRAdd("2023-11.leaves.jump","Jump in the burning leaf pile (free, daily)",work,0,0,"",0);
        smmIRUtility("2023-11.leaves.jump");
    }
    item leaf=$item[inflammable leaf];
    int crafts=max(0,smmIRSetting("leafCraftCap",5).to_int())-smmIRDayCount("leafCrafts");
    if (crafts<1) return;
    int reserve=max(0,smmIRSetting("leafReserve",0).to_int());
    boolean held;
    foreach it in smmIRLeafCraftItems() {
        int cost=get_ingredients(it)[leaf];
        if (cost<1 || item_amount(leaf)-reserve<cost || creatable_amount(it)<1) continue;
        if (!smmIRMayConsume(leaf,cost)) { held=true; continue; }
        float value=smmIRRewardValue(it); float input=smmIRInputValue(leaf,cost);
        if (value<=input && !(smmMuseumEnabled() && smmMuseumProgress(it,1)>0)) continue;
        SmmIRWork work; work.kind="more.create"; work.product=it; work.choice_id=1510; work.counter="leafCrafts";
        work.why="Burns "+cost+" inflammable leaves (worth "+round(input)+" Meat as inputs: "+smmIRValueNote(leaf)+") to make "+it+" worth "+round(value)+" Meat; "+smmIRValueNote(it)+".";
        work.expect=it+" +1 in inventory and inflammable leaves -"+cost+", per copy.";
        string id="2023-11.leaves."+it.to_int();
        smmIRAdd(id,"Burn "+cost+" leaves for "+it,work,value,input,"route.item."+leaf.to_int(),cost);
        if (!(smmIRActions contains id)) continue;
        // The daily cap is shared by every leaf conversion in the plan.
        smmIRActions[id].costs["route.leafCrafts"]=1;
        smmIRBatch(id,min(crafts,min(creatable_amount(it),(item_amount(leaf)-reserve)/cost)));
    }
    if (held) smmIRNote("Inflammable leaves are held for their own Museum rank. Set smm.IR.museumCopyValue."+leaf.to_int()+" (Meat per leaf) to allow burning them.");
}

int smmIRPhotoPropsLeft(int used) { return used<0 ? 0 : max(0,3-used); }

item smmIRPhotoProduct(int option) {
    item [int] products={$item[photo booth supply list],$item[fake arrow-through-the-head],$item[fake huge beard],
        $item[astronaut helmet],$item[cheap plastic pipe],$item[oversized monocle on a stick],$item[giant bow tie],
        $item[feather boa],$item[Sheriff badge],$item[Sheriff pistol],$item[Sheriff moustache]};
    return option<1 || option>count(products) ? $item[none] : products[option-1];
}

boolean smmIRHasPhotoBooth() {
    // Mafia represents installed lounge furniture by its installer's item id.
    // ItemPool.CLAN_PHOTO_BOOTH is 11656, the photo booth sized crate.
    return available_amount($item[Clan VIP Lounge key])>0 && get_clan_lounge()[$item[photo booth sized crate]]>0;
}

effect smmIRPhotoEffect(string command) {
    switch (command) {
    case "wild": return $effect[Wild and Westy!];
    case "tower": return $effect[Towering Muscles];
    case "space": return $effect[Spaced Out];
    }
    return $effect[none];
}

string smmIRPhotoContext(string mood,int mpMissing,int adventures) {
    if (adventures<1) return "";
    boolean less=mood.to_lower_case().contains_text("-combat");
    boolean more=mood.to_lower_case().contains_text("+combat");
    if (less && more) return "";
    if (less) return "wild";
    if (more) return "tower";
    return mpMissing>0 ? "space" : "";
}

string smmIRPhotoWanted() {
    string configured=get_property("smm.IR.photoEffect").to_lower_case();
    if (configured=="off") return "";
    string command=configured!="" ? configured : smmIRPhotoContext(getMoodRaw(),my_maxmp()-my_mp(),my_adventures());
    effect wanted=smmIRPhotoEffect(command);
    if (wanted==$effect[none] || my_adventures()<1 || have_effect(wanted)>0) return "";
    // Do not waste a charge counteracting the opposite encounter-rate buff.
    if (command=="wild" && have_effect($effect[Towering Muscles])>0) return "";
    if (command=="tower" && have_effect($effect[Wild and Westy!])>0) return "";
    return command;
}

void smmIRGeneratePhotoBuff() {
    if (!smmIRHasPhotoBooth() || smmRPSpendable("photo.effects",smmIROwner,smmIRPools(),smmRPReservations())<1) return;
    string command=smmIRPhotoWanted();
    if (command=="") return;
    SmmIRWork work; work.kind="more.photo.buff"; work.parameters=command; work.counter="_photoBoothEffects";
    work.why="Free Photo Booth effect for the current context: "+smmIRPhotoEffect(command)+". Explicit +/-combat moods choose a matching rate buff; otherwise missing MP chooses regeneration. No sale or Meat-income value is claimed, and active/opposing effects are not overwritten.";
    work.expect="At least 50 more turns of "+smmIRPhotoEffect(command)+", one native effect charge, and unchanged turns, adventures and Meat.";
    smmIRAdd("2024-10.photo.effect","Photo Booth: "+smmIRPhotoEffect(command),work,0,0,"photo.effects",1);
    smmIRUtility("2024-10.photo.effect");
}

void smmIRGeneratePhotoBooth() {
    smmIRGeneratePhotoBuff();
    int left=smmIRPhotoPropsLeft(get_property("_photoBoothEquipment").to_int());
    if (left<1 || !smmIRHasPhotoBooth()) return;
    for option from 1 to 11 {
        item product=smmIRPhotoProduct(option);
        float value=smmIRRewardValue(product);
        if (value<=0 && !(smmMuseumEnabled() && smmMuseumProgress(product,1)>0)) continue;
        SmmIRWork work; work.kind="more.photo"; work.product=product; work.option=option; work.counter="_photoBoothEquipment";
        work.why="One of "+left+" remaining free clan Photo Booth props. No purchased inputs or paid turns; "+smmIRValueNote(product)+". All choices share the native three-prop daily allowance.";
        work.expect=product+" +1 in inventory and _photoBoothEquipment +1, with no Meat or paid turns spent.";
        string id="2024-10.photo."+option;
        smmIRAdd(id,"Collect Photo Booth prop: "+product,work,value,0,"route.photoProps",1);
        // Replan after each copy rather than flattening Museum milestones
        // into a batch with an invented constant value.
    }
}

boolean smmIRCatalogueReady() {
    return my_id()>0 && item_amount($item[2002 Mr. Store Catalog])>0
        && get_property("_2002MrStoreCreditsCollected").to_boolean()
        && get_property("availableMrStore2002Credits").to_int()>0;
}

boolean smmIRCollectionGearShop(coinmaster shop) {
    return shop==$coinmaster[Spacegate Fabrication Facility] || shop==$coinmaster[Your SpinMaster&trade; lathe];
}

void smmIRGenerateShopGear() {
    if (!smmMuseumEnabled()) return;
    foreach it in $items[] {
        coinmaster shop=it.seller;
        if (!smmIRCollectionGearShop(shop) || !is_accessible(shop) || to_slot(it)==$slot[none]
            || !is_displayable(it) || smmMuseumProgress(it,1)<=0) continue;
        int [item] costs=sell_cost(shop,it);
        if ((costs contains it) || !smmIRPhysicalMayPay(costs,1)) continue;
        float input; string payment;
        foreach currency, amount in costs {
            input+=smmIRInputValue(currency,amount);
            payment+=(payment=="" ? "" : ", ")+amount+" "+currency;
        }
        SmmIRWork work; work.kind="more.shopgear"; work.product=it; work.counter=shop.shopid; work.parameters=smmIRPhysicalCostKey(costs);
        work.why="Known Museum gap: "+it+" costs "+payment+" (input opportunity cost "+round(input)+" Meat). Only physical surplus inputs are used; "+smmIRValueNote(it)+".";
        work.expect=it+" +1, exactly "+payment+" consumed, and unchanged turns, adventures, Meat and MP.";
        string id=(shop.shopid=="lathe" ? "2019-10.lathe." : "2017-04.spacegate.")+it.to_int();
        smmIRAdd(id,"Make collection gear at "+shop+": "+it,work,smmIRRewardValue(it),input,"",0);
        if (smmIRActions contains id) foreach currency, amount in costs smmIRActions[id].costs["route.item."+currency.to_int()]=amount;
    }
}

void smmIRGenerateCatalogue() {
    if (!smmIRCatalogueReady()) return;
    coinmaster shop=$coinmaster[Mr. Store 2002];
    int credits=get_property("availableMrStore2002Credits").to_int();
    foreach it in $items[] if (it.seller==shop) {
        int price=smmIRShopPrice(shop,it);
        if (price<1 || price>credits) continue;
        float value=smmIRRewardValue(it);
        if (value<=0 && !(smmMuseumEnabled() && smmMuseumProgress(it,1)>0)) continue;
        SmmIRWork work; work.kind="more.catalogue"; work.product=it; work.option=price;
        work.counter="availableMrStore2002Credits";
        work.why="Spend "+price+" of today's "+credits+" collected catalog credits; "+smmIRValueNote(it)+". All store goods compete for the same expiring balance.";
        work.expect=it+" +1 and catalog credits -"+price+", with unchanged Meat, turns and adventures.";
        string id="2023-07.catalogue."+it.to_int();
        smmIRAdd(id,"Spend catalog credits on "+it,work,value,0,"catalog.credits",price);
        smmIRBatch(id,credits/price);
    }
}

void smmIRMoreGenerate() {
    smmIRGenerateZirconia(); smmIRGenerateDuffel(); smmIRGenerateTaker(); smmIRGenerateEmbers(); smmIRGenerateKiwi(); smmIRGenerateLeaves(); smmIRGeneratePhotoBooth(); smmIRGenerateCatalogue(); smmIRGenerateShopGear();
}

// A claim is one native charge and a fresh 50-turn grant. KoLmafia's own turn
// count can trail the game's: an effect it had counted off may still hold a
// turn, so the total read back after the claim can exceed 50. MP is no cost of
// the claim and is not part of the receipt.
boolean smmIRPhotoBuffConfirmed(int duration_before, int duration_after, int used_before, int used_after) {
    return duration_after>=duration_before+50 && used_after==used_before+1;
}

boolean smmIRMoreDispatch(SmmIRWork work) {
    if (work.kind=="more.photo.buff") {
        effect buff=smmIRPhotoEffect(work.parameters);
        if (my_id()<1 || work.counter!="_photoBoothEffects" || buff==$effect[none] || work.allowed_turns!=0 || work.batch<0 || max(1,work.batch)!=1
            || current_round()>0 || handling_choice() || !smmIRHasPhotoBooth() || work.parameters!=smmIRPhotoWanted()
            || smmRPSpendable("photo.effects",smmIROwner,smmIRPools(),smmRPReservations())<1) return false;
        int duration=have_effect(buff); int used=get_property(work.counter).to_int();
        int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat();
        boolean claimed;
        try { claimed=cli_execute("photobooth effect "+work.parameters); }
        finally {
            if (handling_choice() && last_choice()==1534) run_choice(6);
            if (handling_choice() && last_choice()==1533) run_choice(6);
        }
        return claimed && smmIRPhotoBuffConfirmed(duration,have_effect(buff),used,get_property(work.counter).to_int())
            && total_turns_played()==turns && my_adventures()==adventures && my_meat()==meat && !handling_choice() && current_round()==0;
    }
    if (work.kind=="more.leaves.fight") {
        if (!smmIRLeafFightReady(work)) return false;
        if (work.companion!=$familiar[none] && (my_familiar()!=work.companion
            || (work.companion_equipment!=$item[none] && equipped_item($slot[familiar])!=work.companion_equipment))) return false;
        int used=get_property("_leafMonstersFought").to_int(); int leaves=item_amount($item[inflammable leaf]);
        int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat();
        string page=smmIRVisit("campground.php?preaction=leaves");
        if (!handling_choice() || last_choice()!=1510) return false;
        page=run_choice(1,"leaves="+work.option);
        if (current_round()>0) page=run_combat();
        int [item] rewards=extract_items(page);
        smmIRWalkAway(1510);
        return isWinPage(page) && last_monster()==work.foe && get_property("_leafMonstersFought").to_int()==used+1
            && item_amount($item[inflammable leaf])==leaves-work.option+rewards[$item[inflammable leaf]] && total_turns_played()==turns
            && my_adventures()==adventures && my_meat()>=meat && current_round()==0 && !handling_choice() && !in_multi_fight();
    }
    if (work.kind=="more.shopgear") {
        coinmaster shop=work.product.seller;
        int [item] costs=sell_cost(shop,work.product);
        if (my_id()<1 || current_round()>0 || handling_choice() || work.allowed_turns!=0 || work.batch<0 || work.batch>1 || !smmIRCollectionGearShop(shop)
            || shop.shopid!=work.counter || !is_accessible(shop) || to_slot(work.product)==$slot[none] || !is_displayable(work.product)
            || !smmMuseumEnabled() || smmMuseumProgress(work.product,1)<=0 || (costs contains work.product)
            || work.parameters=="" || work.parameters!=smmIRPhysicalCostKey(costs) || !smmIRPhysicalMayPay(costs,1)) return false;
        int [item] before;
        foreach currency in costs before[currency]=item_amount(currency);
        int product=item_amount(work.product); int meat=my_meat(); int mp=my_mp(); int turns=total_turns_played(); int adventures=my_adventures();
        if (!buy(shop,1,work.product)) return false;
        foreach currency, amount in costs if (item_amount(currency)!=before[currency]-amount) return false;
        return item_amount(work.product)==product+1 && my_meat()==meat && my_mp()==mp && total_turns_played()==turns
            && my_adventures()==adventures && !handling_choice() && current_round()==0;
    }
    if (work.kind=="more.catalogue") {
        coinmaster shop=$coinmaster[Mr. Store 2002];
        int price=smmIRShopPrice(shop,work.product);
        if (!smmIRCatalogueReady() || current_round()>0 || handling_choice() || work.allowed_turns!=0 || work.batch<0 || work.batch>1
            || work.product.seller!=shop || price<1 || price!=work.option || work.counter!="availableMrStore2002Credits") return false;
        int credits=get_property(work.counter).to_int();
        if (price>credits || smmRPSpendable("catalog.credits",smmIROwner,smmIRPools(),smmRPReservations())<price) return false;
        int before=item_amount(work.product); int meat=my_meat(); int turns=total_turns_played(); int adventures=my_adventures();
        if (!buy(shop,1,work.product)) return false;
        return item_amount(work.product)==before+1 && get_property(work.counter).to_int()==credits-price
            && my_meat()==meat && total_turns_played()==turns && my_adventures()==adventures && current_round()==0 && !handling_choice();
    }
    if (work.kind=="more.photo") {
        if (my_id()<1 || current_round()>0 || handling_choice() || work.allowed_turns!=0 || work.batch<0
            || work.product==$item[none] || smmIRPhotoProduct(work.option)!=work.product || work.counter!="_photoBoothEquipment"
            || work.batch>1 || smmIRPhotoPropsLeft(get_property(work.counter).to_int())<1 || !smmIRHasPhotoBooth()) return false;
        int before=item_amount(work.product); int used=get_property(work.counter).to_int();
        int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat(); int mp=my_mp();
        boolean claimed;
        try { claimed=cli_execute("photobooth item "+work.product); }
        finally {
            if (handling_choice() && last_choice()==1535) run_choice(12);
            if (handling_choice() && last_choice()==1533) run_choice(6);
        }
        return claimed && item_amount(work.product)==before+1 && get_property(work.counter).to_int()==used+1
            && total_turns_played()==turns && my_adventures()==adventures && my_meat()==meat && my_mp()==mp && !handling_choice() && current_round()==0;
    }
    if (work.kind=="more.cast") {
        if (my_id()<1 || current_round()>0 || handling_choice() || work.allowed_turns!=0 || work.batch<0 || work.batch>1
            || work.option<1 || !smmIRZirconiaSpecValid(work.cast,work.product,work.counter)) return false;
        int casts=get_property(work.counter).to_int();
        if (!smmIRZirconiaAllowed(casts,smmIRSetting("bczCasts",3).to_int())) return false;
        if (smmWearableAmount($item[blood cubic zirconia])<1 || !can_equip($item[blood cubic zirconia]) || smmIRSubstats()<=work.option) return false;
        if (!smmIREquip($item[blood cubic zirconia]) || !have_skill(work.cast)) return false;
        int before=item_amount(work.product); int stats=smmIRSubstats();
        int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat();
        boolean cast=smmIRCast(work.cast);
        int lost=stats-smmIRSubstats();
        // Stop this skill for the run when the real price exceeds the plan.
        if (lost>max(500,4*work.option)) {
            print("Zirconia cast cost "+lost+" substats, above the planned "+work.option+"; not repeating it this run.","orange");
            return false;
        }
        return cast && item_amount(work.product)==before+1 && get_property(work.counter).to_int()==casts+1
            && total_turns_played()==turns && my_adventures()==adventures && my_meat()==meat && !handling_choice() && current_round()==0;
    }
    if (work.kind=="more.duffel") {
        if (!smmIRDuffelReady() || work.product!=$item[McHugeLarge left pole] || work.allowed_turns!=0 || work.batch<0 || work.batch>1) return false;
        int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat();
        smmIRVisit("inventory.php?action=skiduffel");
        foreach it in $items[McHugeLarge left pole,McHugeLarge right pole,McHugeLarge left ski,McHugeLarge right ski]
            if (available_amount(it)<1) return false;
        return total_turns_played()==turns && my_adventures()==adventures && my_meat()==meat && !handling_choice() && current_round()==0;
    }
    if (work.kind=="more.taker.collect") {
        if (!smmIRTakerCollectReady() || work.counter!="_takerSpaceSuppliesDelivered" || work.allowed_turns!=0 || work.batch<0 || work.batch>1) return false;
        int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat();
        smmIRVisit("campground.php?action=workshed");
        smmIRWalkAway(1537);
        return get_property(work.counter).to_boolean() && total_turns_played()==turns && my_adventures()==adventures
            && my_meat()==meat && !handling_choice() && current_round()==0;
    }
    if (work.kind=="more.leaves.jump") {
        if (my_id()<1 || current_round()>0 || handling_choice() || work.allowed_turns!=0 || work.batch<0 || work.batch>1
            || work.counter!="_leavesJumped" || !(get_campground() contains $item[A Guide to Burning Leaves])
            || !smmIRLeafJumpReady(get_property(work.counter).to_boolean(),get_property("_leavesBurned").to_int())) return false;
        int leaves=item_amount($item[inflammable leaf]); int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat();
        smmIRVisit("campground.php?preaction=leaves");
        if (!handling_choice() || last_choice()!=1510) return false;
        int option=smmIRLeafJumpOption(available_choice_options());
        if (option<1) {
            smmIRNote("Jump in the Flames is not offered; leaving the leaf pile without burning leaves.");
            smmIRWalkAway(1510);
            return false;
        }
        int before=have_effect($effect[Aura of Fire]);
        run_choice(option);
        smmIRWalkAway(1510);
        return get_property(work.counter).to_boolean() && have_effect($effect[Aura of Fire])>before
            && item_amount($item[inflammable leaf])==leaves && total_turns_played()==turns
            && my_adventures()==adventures && my_meat()==meat && !handling_choice() && current_round()==0;
    }
    if (work.kind=="more.buy") {
        coinmaster shop=$coinmaster[Sept-Ember Censer];
        int copies=max(1,work.batch);
        int price=smmIRShopPrice(shop,work.product); int balance=get_property("availableSeptEmbers").to_int();
        if (my_id()<1 || current_round()>0 || handling_choice() || work.allowed_turns!=0 || work.batch<0
            || work.product==$item[none] || work.product.seller!=shop || !is_accessible(shop)
            || price<1 || price!=work.option || smmIREmbersSpendable()<price*copies
            || balance-price*copies<max(0,smmIRSetting("emberReserve",0).to_int())) return false;
        int before=item_amount(work.product); int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat();
        if (!buy(shop,copies,work.product)) return false;
        return item_amount(work.product)==before+copies && get_property("availableSeptEmbers").to_int()==balance-price*copies
            && total_turns_played()==turns && my_adventures()==adventures && my_meat()==meat && !handling_choice() && current_round()==0;
    }
    if (work.kind=="more.kiwi") {
        coinmaster shop=$coinmaster[Kiwi Kwiki Mart];
        int [item] recipe=sell_cost(shop,work.product);
        int copies=max(1,work.batch);
        if (my_id()<1 || current_round()>0 || handling_choice() || work.allowed_turns!=0 || work.batch<0
            || work.product==$item[none] || work.product.seller!=shop
            || work.parameters=="" || smmIRKiwiCostKey(recipe)!=work.parameters || !is_accessible(shop)
            || !smmIRKiwiMayPay(recipe,copies) || work.counter!="kiwiBuys"
            || !smmIRKiwiDailyAllowed(work.product,copies,smmIRDayCount("kiwiBuys"),smmIRSetting("kiwiBuyCap",5).to_int(),get_property("_miniKiwiIntoxicatingSpiritsBought").to_boolean())) return false;
        int before=item_amount(work.product); int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat();
        int [item] inputBefore;
        foreach input in recipe inputBefore[input]=item_amount(input);
        boolean kiwiBought=buy(shop,copies,work.product); // captured: a short buy still books what arrived
        // Count what actually arrived, even when it is fewer than planned.
        smmIRDayBump(work.counter,item_amount(work.product)-before);
        foreach input, amount in recipe if (inputBefore[input]-item_amount(input)!=amount*copies) return false;
        return kiwiBought && item_amount(work.product)==before+copies
            && (work.product!=$item[mini kiwi intoxicating spirits] || get_property("_miniKiwiIntoxicatingSpiritsBought").to_boolean())
            && total_turns_played()==turns && my_adventures()==adventures && my_meat()==meat && !handling_choice() && current_round()==0;
    }
    if (work.kind=="more.create") {
        int copies=max(1,work.batch);
        if (my_id()<1 || current_round()>0 || handling_choice() || work.allowed_turns!=0 || work.batch<0
            || work.product==$item[none] || creatable_amount(work.product)<copies) return false;
        if (work.choice_id==1510) {
            if (!(get_campground() contains $item[A Guide to Burning Leaves]) || work.counter!="leafCrafts") return false;
            if (!smmIRLeafCraftAllowed(work.product,copies,smmIRDayCount("leafCrafts"),smmIRSetting("leafCraftCap",5).to_int())) return false;
            int cost=get_ingredients(work.product)[$item[inflammable leaf]]*copies;
            if (cost<1 || !smmIRMayConsume($item[inflammable leaf],cost)
                || item_amount($item[inflammable leaf])-max(0,smmIRSetting("leafReserve",0).to_int())<cost) return false;
        } else if (work.choice_id==1537) {
            if (get_workshed()!=$item[TakerSpace letter of Marque] || !get_property("_takerSpaceSuppliesDelivered").to_boolean()
                || work.counter!="" || !smmIRTakerSupplyReady(work.product,copies)) return false;
        } else {
            return false;
        }
        int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat();
        // The workshed and leaf pile leave their page open after a request.
        smmIRWalkAway(work.choice_id);
        int made=smmIRCreateBatch(copies,work.product);
        smmIRWalkAway(work.choice_id);
        // Count what was actually made, even when it is fewer than planned.
        if (work.counter!="") smmIRDayBump(work.counter,made);
        return made>=copies && total_turns_played()==turns && my_adventures()==adventures
            && my_meat()==meat && !handling_choice() && current_round()==0;
    }
    return false;
}
