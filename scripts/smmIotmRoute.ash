import <smmIotmRouteCore.ash>
import <smmIotmRouteExtras.ash>
import <smmIotmRouteMore.ash>
import <smmIotmCupid.ash>
import <smmIotmPeridot.ash>
import <smmIotmTattoos.ash>
import <smmIotmHead.ash>
import <smmIotmBaseball.ash>
import <smmIotmSea.ash>
import <smmIotmBat.ash>
import <smmIotmEmber.ash>
import <smmIotmClub.ash>
import <smmGardenPlanner.ash>
import <smmChoir.ash>
import <smmChoirDrops.ash>

SmmRPResource smmIRItemPool(item it, int inventory) {
    // The shared pool also supplies crafts. Deposit-only floors and rank
    // targets cap the deposit action, so a transfer still debits one per copy.
    int keep=max(0,smmIRSetting("keepItem."+it.to_int(),0).to_int());
    if (smmMuseumEnabled()) keep=max(keep,max(smmMuseumConsumptionReserve(it),smmMuseumKeep(it)));
    if (it==$item[inflammable leaf]) keep=max(keep,max(0,smmIRSetting("leafReserve",0).to_int()));
    return new SmmRPResource("Owned ingredient: "+it,max(0,inventory-keep),it!=$item[none],"");
}

SmmRPResource [string] smmIRResources(boolean seedOnly) {
    SmmRPResource [string] pools=smmRPLiveResources();
    pools["route.mp"]=new SmmRPResource("Unreserved MP above the route reserve",max(0,smmRPSpendable("mp.current",smmIROwner,pools,smmRPReservations())-max(0,smmIRSetting("mpReserve",30).to_int())),pools["mp.current"].known,"");
    monster seedFoe=smmIRReservedSeedFoe();
    int seedReserve=smmIRSwordSeedReserve(smmIRSkipSwordSeed,seedFoe!=$monster[none]);
    pools["route.paid"]=new SmmRPResource("Remaining route turn budget",max(0,min(my_adventures(),smmIRPaidRemaining())-seedReserve),true,"");
    pools["route.coins"]=new SmmRPResource("Coins above savings reserve",max(0,item_amount($item[Interesting Coin])-max(1,smmIRSetting("coinReserve",10000000).to_int())),true,"");
    pools["route.bones"]=new SmmRPResource("Bones above reserve",max(0,item_amount($item[knucklebone])-max(0,smmIRSetting("boneReserve",0).to_int())),true,"");
    boolean embersReady=available_amount($item[Sept-Ember Censer])>0 && get_property("_septEmberBalanceChecked").to_boolean();
    pools["route.embers"]=new SmmRPResource("Embers above reserve",embersReady ? max(0,min(get_property("availableSeptEmbers").to_int(),smmRPSpendable("embers",smmIROwner,pools,smmRPReservations()))-max(0,smmIRSetting("emberReserve",0).to_int())) : 0,pools["embers"].known,"");
    pools["route.locket"]=new SmmRPResource("Locket reminiscences",smmIRLocketCapacity(count(cllMonstersFought(false)),seedReserve,seedOnly),true,"");
    pools["route.emberHulk"]=new SmmRPResource("Daily Embering Hulk",get_property("_emberingHulkFought").to_boolean() ? 0 : 1,true,"");
    pools["route.liver"]=new SmmRPResource("Available liver",max(0,inebriety_limit()-my_inebriety()),true,"");
    foreach id, action in smmIRActions foreach resource, cost in action.costs if (resource.starts_with("route.item.")) {
        item it=to_item(substring(resource,11).to_int());
        pools[resource]=smmIRItemPool(it,item_amount(it));
    }
    pools["route.leafCrafts"]=new SmmRPResource("Leaf conversions left under today's cap",max(0,max(0,smmIRSetting("leafCraftCap",5).to_int())-smmIRDayCount("leafCrafts")),true,"");
    pools["route.kiwiBuys"]=new SmmRPResource("Kiwi trades left under today's cap",max(0,max(0,smmIRSetting("kiwiBuyCap",5).to_int())-smmIRDayCount("kiwiBuys")),true,"");
    pools["route.photoProps"]=new SmmRPResource("Free clan Photo Booth props",smmIRHasPhotoBooth() ? smmIRPhotoPropsLeft(get_property("_photoBoothEquipment").to_int()) : 0,true,"");
    foreach id, action in smmIRActions foreach resource, cost in action.costs if (resource.starts_with("route.cupid.")) {
        familiar fam=to_familiar(substring(resource,12).to_int());
        pools[resource]=new SmmRPResource("Daily Cupid equipment: "+fam,have_familiar(fam) && smmIRCupidFightsLeft(fam)>0 ? 1 : 0,true,"");
    }
    pools["route.coinWallet"]=new SmmRPResource("Shared coin wallet (retain one coin)",max(0,item_amount($item[Interesting Coin])-1),true,"");
    pools["route.meat"]=new SmmRPResource("Owned Meat",max(0,my_meat()),true,"");
    boolean [monster] locket;
    boolean locketLoaded;
    foreach id, action in smmIRActions foreach resource, cost in action.costs {
        if (resource.starts_with("route.need.") || resource.starts_with("route.rank.")) {
            item product=substring(resource,11).to_int().to_item();
            SmmMuseumGoal goal=smmMuseumGoal(product);
            int [int] needs=smmIRProductionNeeds(goal,smmMuseumDisplay(product)+smmMuseumStock(product));
            pools[resource]=new SmmRPResource("Shared remaining collection demand: "+product,needs[resource.starts_with("route.rank.") ? 1 : 0],goal.known,goal.known ? "" : "unknown Museum target");
        } else if (resource.starts_with("route.peridot.")) {
            location zone=to_location(substring(resource,14).to_int());
            pools[resource]=new SmmRPResource("First Peridot target in "+zone,smmIRPeridotReady(zone) ? 1 : 0,true,"");
        } else if (resource.starts_with("route.garden.")) {
            int point=substring(resource,13).to_int();
            pools[resource]=new SmmRPResource("Single garden encounter",(smmIRGarden contains point) && !smmIRGarden[point].done && smmIRGarden[point].reachable ? 1 : 0,true,"");
        } else if (resource.starts_with("route.foe.")) {
            monster foe=to_monster(substring(resource,10).to_int());
            if (!locketLoaded) { locket=get_locket_monsters(); locketLoaded=true; }
            pools[resource]=new SmmRPResource("Unused locket monster",locket[foe] && foe!=seedFoe ? 1 : 0,true,"");
        } else if (resource.starts_with("route.acornZone.")) {
            pools[resource]=new SmmRPResource("Unoccupied persistent zone planting slots",smmIRPlantSlots(to_location(substring(resource,16).to_int())),true,"");
        }
    }
    return pools;
}

SmmRPResource [string] smmIRResources() { return smmIRResources(smmIRSwordSeedOnly); }

void smmIRAddMuseumDeposit(item it, int eligible) {
    int remaining=max(0,smmMuseumMilestone(it)-smmMuseumDisplay(it));
    int quantity=min(eligible,remaining);
    if (quantity<1) return;
    SmmIRWork work; work.kind="museum.deposit"; work.product=it; work.option=1;
    string id="2026-11.00-display."+it.to_int();
    smmIRAdd(id,"Place owned copies into Display Case: "+it,work,0,0,"",0);
    if (!(smmIRActions contains id)) return;
    smmIRActions[id].limit=quantity;
    smmIRActions[id].goal="museum.placement."+it.to_int(); smmIRActions[id].missing=quantity;
    SmmMuseumGoal target=smmMuseumGoal(it);
    smmIRActions[id].collection_value=smmMuseumDisplay(it)>=target.first_minimum ? 0.01 : smmMuseumRankValue()/remaining;
}

void smmIRGenerateMuseumDeposits() {
    if (!smmMuseumEnabled() || !have_display() || get_property("smm.IR.museumDeposit")=="false") return;
    foreach it, amount in get_inventory() if (is_displayable(it) && (get_property("smm.IR.museumHold."+it.to_int()).to_int()>0
        || smmMuseumStored(it))) {
        smmIRAddMuseumDeposit(it,smmMuseumDepositAmount(it));
    }
}

// Prune candidate actions to maxTotal while never allowing zero-Meat Display Case
// museum.deposit actions to evict feasible economic IoTM actions (#822).
// Infeasible economic actions pinned below -1e11 (over collection budget) drop first.
boolean smmIRPruneActions(SmmRPAction [string] actions, SmmIRWork [string] workers, float [string] score, int maxTotal) {
    if (maxTotal < 1 || count(actions) <= maxTotal) return false;
    string [int] economic;
    string [int] deposits;
    string [int] infeasible;
    foreach id in actions {
        boolean isDeposit = (workers contains id) && workers[id].kind == "museum.deposit";
        if (isDeposit) deposits[count(deposits)] = id;
        else if (score[id] <= -100000000000.0) infeasible[count(infeasible)] = id;
        else economic[count(economic)] = id;
    }
    sort economic by score[value];
    sort deposits by score[value];
    sort infeasible by score[value];
    int keepEcon = min(count(economic), maxTotal);
    int dropEcon = count(economic) - keepEcon;
    for (int i = 0; i < dropEcon; i++) { remove actions[economic[i]]; remove workers[economic[i]]; }
    int depSlots = max(0, maxTotal - keepEcon);
    int keepDep = min(count(deposits), depSlots);
    int dropDep = count(deposits) - keepDep;
    for (int i = 0; i < dropDep; i++) { remove actions[deposits[i]]; remove workers[deposits[i]]; }
    int infSlots = max(0, maxTotal - keepEcon - keepDep);
    int dropInf = max(0, count(infeasible) - infSlots);
    for (int i = 0; i < dropInf; i++) { remove actions[infeasible[i]]; remove workers[infeasible[i]]; }
    return dropEcon > 0 || dropDep > 0 || dropInf > 0;
}

SmmRPPlan smmIRSolveRoute(boolean seedOnly) {
    float collectionRemaining=smmIRCollectionRemaining();
    SmmRPContext context=new SmmRPContext(smmIROwner,smmIRTurnValue(),true,collectionRemaining.to_int(),20000);
    // The solver has a bounded block size. Preserve high-value older carriers
    // as alternatives to newer familiar policies; date controls execution order,
    // not whether a valuable competing use is deleted before optimization.
    // Display Case deposits never evict economic IoTM actions (#822).
    boolean pruned;
    if (count(smmIRActions)>60) {
        float [string] score;
        foreach id, action in smmIRActions {
            float net=smmRPEconomicValue(action,context);
            score[id]=(net+(action.goal!="" ? action.collection_value*min(action.limit,action.missing) : 0))/max(1,action.costs["route.paid"]);
            if (net<0 && -net>collectionRemaining) score[id]=-1000000000000.0;
        }
        pruned=smmIRPruneActions(smmIRActions,smmIRWorkers,score,60);
    }
    smmIRCandidatesPruned=pruned;
    if (pruned) smmIRNote("Candidate limit: retained higher forecast marginal values, including older competing carriers; this is a bounded route search.");
    return smmRPSolve(smmIRActions,smmIRResources(seedOnly),smmRPReservations(),context);
}

monster smmIRSelectedSeed(SmmRPPlan plan, SmmIRWork [string] workers) {
    if (plan.valid) foreach id, quantity in plan.quantity
        if (quantity>0 && (workers contains id) && workers[id].kind=="sword.seed") return workers[id].foe;
    return $monster[none];
}

void smmIRClearCandidates() {
    clear(smmIRActions); clear(smmIRWorkers);
    // Pruned IDs are already absent from the action and worker maps.
    clear(smmIRWhy); clear(smmIRExpect); clear(smmIRThen);
}

// Preview before generating the paid route. Keep its chosen foe, but leave
// the shared locket snapshot and the route's existing diagnostics intact.
monster smmIRPreviewSeed() {
    boolean priorPruned=smmIRCandidatesPruned;
    string [int] priorNotes=smmIRNotes;
    string [int] previewNotes;
    smmIRNotes=previewNotes;
    try {
        smmIRGenerateSwordSeed(true);
        if (count(smmIRActions)==0) return $monster[none];
        return smmIRSelectedSeed(smmIRSolveRoute(true),smmIRWorkers);
    } finally {
        smmIRClearCandidates();
        smmIRNotes=priorNotes;
        smmIRCandidatesPruned=priorPruned;
    }
}

SmmRPPlan smmIRGenerate() {
    smmIRClearCandidates();
    clear(smmIRFamiliarQuotes);
    smmIRCandidatesPruned=false;
    smmCDLoad();
    // Generators only read state, so one pool snapshot serves the whole pass
    // instead of re-reading every pool for each candidate monster.
    smmIRPoolSnapshot=smmRPLiveResources(); smmIRPoolSnapshotValid=true;
    smmIRLocketRankingValid=false;
    smmIRSeedReservation=$monster[none];
    try {
        if (smmIRSwordSeedOnly) {
            smmIRGenerateSwordSeed(true);
        } else {
            if (smmIRSkipSwordSeed && smmIRReserveSwordSeed) smmIRSeedReservation=smmIRPreviewSeed();
            smmIRGenerateAcorn(); smmIRGenerateGarden(); smmIRGenerateCoins(); smmIRGenerateCup();
            if (!smmIRSkipSwordSeed) smmIRGenerateSwordSeed(false);
            smmIRGeneratePasta(); smmIRGenerateBaseball(); smmIRGenerateSpade();
            smmIRGenerateHeart(); smmIRGenerateFarming(); smmIRGenerateCollectionFarming(); smmIRGenerate2025(); smmIRGenerateRecovery(); smmIRGenerateLocket();
            smmIRExtraGenerate(); smmIRMoreGenerate(); smmIRGenerateEmber(); smmIRGenerateCupid(); smmIRGeneratePeridot(); smmIRGenerateSea(); smmIRGenerateClub(); smmIRGenerateTattoos(); smmIRGenerateMuseumDeposits();
        }
    } finally {
        smmIRPoolSnapshotValid=false;
    }
    smmIRConstrainProduction();
    return smmIRSolveRoute(smmIRSwordSeedOnly);
}

// The consult runs in a separate interpreter. Only this short-lived intent is
// shared; it is never treated as evidence that a skill actually fired.
string smmIRCombatPrefix(monster foe) {
    if (get_property("smm.IR.activeEpoch")!=smmRPEpoch()) return "";
    int id=get_property("smm.IR.combatSkill").to_int();
    if (id<1) return "";
    skill sk=to_skill(id);
    if (!have_skill(sk) || smmIRMPAvailable()<mp_cost(sk) || smmRPAllowedSkillUses(sk,1)<1) return "";
    if (id==7597) return smmIRMaidenPrefix(foe);
    if (id==7527) { // Tear Away your Pants!, against a plant, in the pants (garden.md 5.1)
        if (!smmIRTearawayFight(foe,equipped_item($slot[pants])==$item[tearaway pants],get_property("_tearawayPantsAdvs").to_int())) return "";
    } else if (id==7593) {
        if (my_familiar()!=$familiar[Sword of S Words] || foe.to_int()!=get_property("smm.IR.seedMonster").to_int()
            || !foe.copyable || foe.boss || get_property("_swordOfSWordsMonsterChanged").to_int()>=3) return "";
    } else if (id==7568) {
        if (foe.to_int()!=get_property("smm.IR.lightningTarget").to_int() || !smmIRSeaLightningTarget(foe)
            || equipped_item($slot[weapon])!=$item[Monodent of the Sea]) return "";
    } else if (id>=7582 && id<=7584) {
        if (foe.to_int()!=get_property("smm.IR.clubTarget").to_int() || foe.boss || !foe.copyable || foe.attributes.contains_text("NOINSTAKILL")
            || (gkNoInstaKillMonsters contains foe) || equipped_item($slot[weapon])!=$item[legendary seal-clubbing club]) return "";
    } else {
        location zone=to_location(get_property("smm.IR.plantZone"));
        if (smmRPSpendable("acorn.plants",smmIROwner,smmIRPools(),smmRPReservations())<1) return "";
        int target=get_property("smm.IR.plantTarget").to_int();
        if (target>0 && foe.to_int()!=target) return "";
        if (my_location()!=zone || !(get_location_monsters(zone) contains foe)
            || smmIRAcornEffects(zone).contains_text(get_property("smm.IR.plantEffect"))
            || smmIRAcornsToday(zone)>=3 || get_property("_legendaryAcornsUsed").to_int()>=12) return "";
    }
    // Never queue twice if the consult is called again after an abort.
    set_property("smm.IR.combatSkill","");
    return "if hasskill "+id+";skill "+id+";endif;";
}

// Queued by the locket worker for the overdressed demon only (smmIREnvyWanted).
string smmIREnvyPrefix(monster foe) {
    int target=get_property("smm.IR.envyTarget").to_int();
    if (target<1 || get_property("smm.IR.activeEpoch")!=smmRPEpoch()) return "";
    set_property("smm.IR.envyTarget",""); // one attempt, even if the consult is called again
    if (foe.to_int()!=target || !smmIREnvyWanted(foe,"locket",my_familiar())) return "";
    return "if hasskill Feel Envy;skill Feel Envy;endif;";
}

int smmIRPitch(string [int] options) {
    if (options contains 6) return 6;
    // Prefer major payoff pitches (Scorcher all-drops, Curveball free copies)
    // and useful drops/recovery/buffs; avoid banishing, tracking, or +ML.
    string [int] preference={"Schenectady","Non-Euclidean Curveball","Garbageball","Snowball","Ghost Pitch","Some Smoke","Bring the Heat","Deep Freeze","Slurve","Slider","Skullball","Beanball"};
    foreach i, wanted in preference foreach option, label in options
        if (label.to_lower_case().contains_text(wanted.to_lower_case())) return option;
    return 0;
}

boolean smmIRPrepare(SmmIRWork work) {
    if (work.product!=$item[none] && (work.kind=="buff" || work.kind=="beret") && !smmIREquip(work.product)) return false;
    if (work.kind=="pasta.summon" && !smmIREquip($item[legendary pasta wand])) return false;
    if (work.kind=="acorn.block" && !smmIREquip($item[legendary acorndion])) return false;
    if (work.kind=="heart.lucky" && !smmIREquip($item[Heartstone])) return false;
    if (work.companion!=$familiar[none]) {
        if (!use_familiar(work.companion)) return false;
        if (equipped_item($slot[familiar])!=work.companion_equipment && !equip($slot[familiar],work.companion_equipment)) return false;
    }
    smmIRHeadPrepare(work);
    if (!smmIRBaseballMultiTurn(work)) smmIRBaseballPrepare(work);
    return true;
}

boolean smmIRDispatch(SmmIRWork work) {
    if (work.kind.starts_with("club.")) return smmIRClubDispatch(work);
    if (work.kind=="locket") {
        smmCDLoad();
        if (work.parameters!=smmCDKey(work.foe,"locket")) return false;
    }
    smmIRBatPrepare(work);
    if (work.kind.starts_with("sea.")) return smmIRSeaDispatch(work);
    if (work.kind=="tattoo.outfit") return smmIROutfitTattooDispatch(work);
    if (work.kind=="tattoo.unlock") return smmIRTattooDispatch(work);
    if (work.kind=="collection.farm") {
        if (!smmIRCollectionFarmReady(work)) return false;
        smmIRBaseballPrepare(work);
        int before=smmIRTurns();
        boolean adventured=smmIRAdventure(work.zone);
        return adventured && smmIRTurns()-before<=1 && current_round()==0 && !handling_choice();
    }
    if (work.kind=="museum.deposit") return smmMuseumDeposit(work.product,work.option);
    // A queued summon can become unavailable after planning. Check before
    // equipping the wand so an exhausted skill causes no equipment churn.
    if (work.kind=="pasta.summon" && work.cast.dailylimit<1) return false;
    if (work.kind=="peridot.target") return smmIRPeridotDispatch(work);
    if (!smmIRPrepare(work)) return false;
    if (work.kind=="ember.hulk") return smmIREmberDispatch(work);
    if (work.kind=="cupid.collect") return smmIRCupidDispatch(work);
    if (work.kind.starts_with("garden.")) return smmIRGardenDispatch(work);
    if (work.kind.starts_with("extra.")) return smmIRExtraDispatch(work);
    if (work.kind.starts_with("more.")) return smmIRMoreDispatch(work);
    if (work.kind=="buff" || work.kind=="beret") {
        string before=get_property(work.counter);
        return have_skill(work.cast) && smmIRCast(work.cast) && get_property(work.counter)!=before;
    }
    if (work.kind=="pasta.summon") {
        int before=item_amount(work.product);
        return have_skill(work.cast) && smmIRCast(work.cast) && item_amount(work.product)>=before+work.option;
    }
    if (work.kind=="craft") {
        int copies=max(1,work.batch);
        int [item] ingredients=get_ingredients(work.product);
        if (smmIRPastaCap(work.product,copies,ingredients)<copies) return false;
        foreach it, quantity in ingredients if (!smmIRMayConsume(it,quantity*copies)) return false;
        return smmIRCreateBatch(copies,work.product)>=copies;
    }
    if (work.kind=="coin.buy" || work.kind=="bones.buy") {
        if (work.kind=="bones.buy" && (my_id()<1 || current_round()>0 || handling_choice() || work.batch!=0
            || !have_familiar($familiar[Skeleton of Crimbo Past])
            || (work.counter!="" && get_property(work.counter).to_boolean()))) return false;
        coinmaster shop=work.kind=="coin.buy" ? $coinmaster[Spend your Interesting Coins] : $coinmaster[Skeleton of Crimbo Past];
        item currency=work.kind=="coin.buy" ? $item[Interesting Coin] : $item[knucklebone];
        int reserve=max(work.kind=="coin.buy" ? 1 : 0,smmIRSetting(work.kind=="coin.buy" ? "coinReserve" : "boneReserve",work.kind=="coin.buy" ? 10000000 : 0).to_int());
        int price=smmIRShopPrice(shop,work.product);
        if (price<1 || item_amount(currency)-price<reserve) return false;
        int before=item_amount(work.product); int balance=item_amount(currency);
        if (!buy(shop,1,work.product)) return false; // uncaptured, a refused buy would abort the day
        if (work.kind=="bones.buy")
            return item_amount(work.product)>before && item_amount(currency)<=balance-price
                && !handling_choice() && current_round()==0
                && (work.counter=="" || get_property(work.counter).to_boolean());
        return item_amount(work.product)>before && item_amount(currency)<balance;
    }
    if (work.kind=="shower") {
        smmIRVisit("inventory.php?action=shower");
        return get_property("_aprilShowerGlobsCollected").to_boolean();
    }
    if (work.kind=="cup") {
        int [item] needed; needed[work.ingredient1]+=1; needed[work.ingredient2]+=1; needed[work.ingredient3]+=1;
        foreach it, quantity in needed if (!smmIRMayConsume(it,quantity)) return false;
        if (my_inebriety()>=inebriety_limit() || !can_drink() || !smmIROpenItem($item[Cup of 13s],1601)) return false;
        int jewels=get_property("_cupOf13sJewels").to_int(); int liver=my_inebriety(); int adv=my_adventures();
        run_choice(1,"whichitem1="+work.ingredient1.to_int()+"&whichitem2="+work.ingredient2.to_int()+"&whichitem3="+work.ingredient3.to_int());
        smmIRLeaveChoice(1601,4);
        return my_inebriety()>liver && my_adventures()>adv && get_property("_cupOf13sJewels").to_int()<jewels;
    }
    if (work.kind=="garden") return smmIRGardenPointVisit(work);
    if (work.kind=="spade") {
        if (!smmIRDigReady(work.zone,smmIRTurns()) || !smmIROpenItem($item[Archaeologist's Spade],1596)) return false;
        int before=get_property("_archSpadeDigs").to_int();
        string [int] options=available_choice_options();
        if (!(options contains work.option) || !smmIRDigReady(work.zone,smmIRTurns())) { smmIRLeaveChoice(1596,4); return false; }
        // A choice refresh can undo Mafia's optimistic increment. Never retry
        // an interrupted or unconfirmed submission, even on another route pass.
        set_property("_smm.IR.digPending",true);
        run_choice(work.option);
        if (current_round()>0) run_combat();
        smmIRLeaveChoice(1596,4);
        if (get_property("_archSpadeDigs").to_int()<=before || current_round()>0 || handling_choice()) return false;
        set_property("_smm.IR.digPending",false);
        return true;
    }
    if (work.kind=="baseball") {
        if (smmWearableAmount($item[Baseball Diamond])<1) return false;
        int before=get_property("_baseballInnings").to_int();
        if (!smmIROpenItem($item[Baseball Diamond],1598)) return false;
        for pitch from 1 to 30 {
            if (!handling_choice() || last_choice()!=1598) break;
            int option=smmIRPitch(available_choice_options());
            if (option==0) abort("Unrecognized baseball pitches: finish this inning manually. Its entry already spent an inning.");
            run_choice(option);
        }
        return !handling_choice() && get_property("_baseballInnings").to_int()>before;
    }
    if (work.kind=="locket" || work.kind=="sword.seed") {
        if (!get_locket_monsters()[work.foe]) return false;
        int before=count(cllMonstersFought(false));
        if (work.kind=="sword.seed") {
            // A replan may follow a failed worker. Never start another
            // dedicated fight on the strength of MP capacity alone.
            if (smmIRSwordSeedOnly && my_mp()<smmIRSwordSeedMPNeeded()) return false;
            set_property("smm.IR.seedMonster",work.foe.to_int()); set_property("smm.IR.combatSkill",7593);
        }
        boolean envy=smmIREnvyWanted(work.foe,work.kind,my_familiar());
        int envy_used=get_property("_feelEnvyUsed").to_int();
        if (envy) set_property("smm.IR.envyTarget",work.foe.to_int());
        // With the Sword out the drops are its target's, which show nothing.
        boolean [item] capped=my_familiar()==$familiar[Sword of S Words] ? smmChoirCappedGoods($monster[none]) : smmChoirCappedGoods(work.foe);
        int [item] held; foreach it in capped held[it]=item_amount(it);
        int item_bonus=floor(item_drop_modifier());
        if (count(capped)>0) set_property("smm.IR.lastWin","");
        if (!cli_execute("reminisce "+work.foe.to_int())) return false;
        if (current_round()>0) run_combat();
        if (count(capped)>0 && current_round()==0 && last_monster()==work.foe && count(cllMonstersFought(false))>before
            && get_property("smm.IR.lastWin")==smmRPEpoch()+":"+work.foe.to_int()) {
            int [item] gained; foreach it in capped if (item_amount(it)>held[it]) gained[it]=item_amount(it)-held[it];
            smmChoirRecordRepeat(work.foe,gained,item_bonus,smmGameDate());
        }
        if (envy && get_property("_feelEnvyUsed").to_int()!=envy_used+1)
            print("Feel Envy was not counted in the fight with "+work.foe+": its drops were left to chance.","red");
        return count(cllMonstersFought(false))>before && current_round()==0
            && (work.kind!="sword.seed" || to_monster(get_property("swordOfSWordsMonster").to_int())==work.foe);
    }
    if (work.kind=="heart.lucky") {
        if (!smmIRCast(work.cast) || have_effect($effect[Lucky!])<1) return false;
        return smmIRAdventure(work.zone);
    }
    if (work.kind=="farm" || work.kind=="acorn.block") {
        int start=smmIRTurns(); int before=get_property("_legendaryAcornsUsed").to_int();
        if (work.kind=="acorn.block") {
            if (!have_skill(work.cast)) return false;
            set_property("smm.IR.plantZone",work.zone);
            set_property("smm.IR.plantEffect",work.parameters);
            set_property("smm.IR.combatSkill",work.cast.to_int());
        }
        item [slot] baseballBaseAcc=smmIRBaseballSaveAcc();
        try {
            for attempt from 1 to work.allowed_turns+3 {
                if (smmIRTurns()-start>=work.allowed_turns || smmIRPaidRemaining()<1 || my_adventures()<1) break;
                if (!smmDailyHpHealthy(my_hp(),my_maxhp()) || my_mp()<30 || have_effect($effect[Beaten Up])>0) break;
                // Re-evaluate Baseball Diamond recruitment first, then check
                // profitability on the actual combat loadout. If Diamond
                // displacement drops income to/below floor, fall back to
                // baseline if baseline clears floor, otherwise stop.
                float farmFloor=smmIRTurnValue()+max(0,smmIRSetting("combatCost",50));
                boolean recruited=smmIRBaseballPrepareTurn(work,baseballBaseAcc);
                float combatIncome=smmIRZoneIncome(work.zone);
                float baselineIncome=combatIncome;
                if (recruited && combatIncome<=farmFloor) {
                    smmIRBaseballRestoreAcc(baseballBaseAcc);
                    baselineIncome=smmIRZoneIncome(work.zone);
                }
                if (smmBaseballFarmTurnAction(recruited,combatIncome,baselineIncome,farmFloor)=="stop") break;
                if (!smmIRAdventure(work.zone)) break;
                smmIRBaseballConsumeTurn(work);
                if (handling_choice() || current_round()>0) break;
            }
        } finally {
            smmIRBaseballRestoreAcc(baseballBaseAcc);
        }
        return smmIRTurns()>start && (work.kind!="acorn.block" || get_property("_legendaryAcornsUsed").to_int()>before);
    }
    return false;
}

// Pool snapshots taken around the last attempted worker, kept so the route
// loop can compare the observed change with what the plan expected.
SmmRPResource [string] smmIRPoolsBefore;
SmmRPResource [string] smmIRPoolsAfter;

SmmIRResult smmIRExecute(SmmIRWork work) {
    SmmIRResult result;
    clear(smmIRPoolsBefore); clear(smmIRPoolsAfter);
    if (work.allowed_turns>smmIRPaidRemaining()) { result.reason="insufficient remaining paid-turn budget"; return result; }
    if (smmIRExplicitMP(work)>smmIRMPAvailable()) { result.reason="insufficient unreserved MP for the explicit skill"; return result; }
    if (work.kind=="cup" && smmRPSpendable("organ.liver",smmIROwner,smmIRPools(),smmRPReservations())<1) { result.reason="liver capacity is reserved or unavailable"; return result; }
    if (smmIRSelectedLoss>smmIRCollectionRemaining()) { result.reason="daily collection-loss budget exhausted"; smmIRSelectedLoss=0; return result; }
    set_property("smm.IR.lastMuseumDeposit","");
    int [item] before_inventory=get_inventory();
    int [item] before_targets;
    boolean [item] expected_targets=smmIRExpectedOutputs(work);
    if (work.kind!="museum.deposit") before_targets=smmTargetHoldings();
    SmmRPResource [string] before_resources=smmIRResources();
    set_property("smm.IR.plantTarget",0);
    SmmIRGear gear=smmIRSaveGear();
    smmIRStoreGear(gear);
    SmmRPLease lease=smmRPBegin(smmIROwner);
    int turns=smmIRTurns(); int adv=my_adventures(); int meat=my_meat();
    int heads=item_amount($item[shrunken head])+equipped_amount($item[shrunken head]);
    int beaten=have_effect($effect[Beaten Up]);
    int zoneTurns=work.zone==$location[none] ? 0 : work.zone.turns_spent;
    try {
        result.attempted=true;
        result.success=smmIRDispatch(work);
        if (!result.success) result.reason="postcondition not confirmed; blocked for this run";
        if (smmIRNewDefeat(beaten,have_effect($effect[Beaten Up])) || handling_choice() || current_round()>0) {
            result.success=false; result.reason="unfinished encounter or defeat; route stopped";
        }
    } finally {
        result.turns=max(0,smmIRTurns()-turns);
        result.adventures_gained=my_adventures()-adv+result.turns;
        result.meat_delta=my_meat()-meat;
        smmIRAccountTurns(result.turns);
        set_property("smm.IR.combatSkill","");
        set_property("smm.IR.headIntent",0);
        set_property("smm.IR.envyTarget","");
        set_property("smm.IR.swoopTarget",0);
        smmIRHeadReceipt(work,heads);
        smmRPFinish(lease);
        if (current_round()==0 && !handling_choice() && !smmIRRestorePendingGear()) abort("Could not restore the pre-route equipment. Route stopped; saved outfit retained for iotmroute reset.");
        if (current_round()==0 && !handling_choice()) smmMuseumRetainGains(before_inventory);
        if (work.kind!="museum.deposit") smmTargetRecord(lease.epoch,"iotm."+work.kind,result.turns,
            expected_targets,before_targets,smmTargetHoldings());
        result.displayed=get_property("smm.IR.lastMuseumDeposit");
        boolean consumed=result.success || result.turns>0 || result.meat_delta<0;
        SmmRPResource [string] after_resources=smmIRResources();
        smmIRPoolsBefore=before_resources; smmIRPoolsAfter=after_resources;
        foreach resource, previous in before_resources if ((after_resources contains resource) && previous.known && after_resources[resource].known
            && after_resources[resource].remaining<previous.remaining) consumed=true;
        foreach it, quantity in before_inventory if (item_amount(it)<quantity) consumed=true;
        if (consumed) smmIRCollectionCharge(smmIRSelectedLoss);
        smmIRSelectedLoss=0;
        if (result.turns>work.allowed_turns) abort("An expected free/bounded action spent extra turns; recorded the actual cost and stopped the route.");
    }
    smmIRRecordDigZone(work,result.success,work.zone==$location[none] ? 0 : work.zone.turns_spent-zoneTurns,smmIRTurns());
    return result;
}

void smmIRRecoverStaleGear(); // defined after smmIRRestoreSettings

// Legacy close-out uses the same joint credit allocation as the route, even
// when the full route is disabled. Reprice after each individual purchase.
void smmIRSpendCatalogueCredits() {
    if (!smmIRCatalogueReady() || current_round()>0 || handling_choice()) return;
    smmIRRecoverStaleGear();
    if (get_property("smm.IR.activeEpoch")!="" || get_property("smm.IR.pendingGear")!="")
        abort("Catalog close-out requires the active or interrupted IoTM route to be resolved first");
    for attempt from 1 to 3 {
        if (!smmIRCatalogueReady()) break;
        smmIRGenerateCatalogue();
        smmIRConstrainProduction();
        SmmRPAction [string] actions;
        foreach id, action in smmIRActions if (id.starts_with("2023-07.catalogue.")) actions[id]=action;
        SmmRPContext context=new SmmRPContext(smmIROwner,smmIRTurnValue(),true,0,20000);
        SmmRPPlan plan=smmRPSolve(actions,smmIRResources(),smmRPReservations(),context);
        if (!plan.valid) break;
        string next;
        foreach id, quantity in plan.quantity if (quantity>0 && next=="") next=id;
        if (next=="") break;
        print("Catalog close-out: "+actions[next].description+"; "+smmIRWhy[next],"blue");
        SmmIRResult result=smmIRExecute(smmIRWorkers[next]);
        if (!result.success) {
            print("Catalog close-out stopped: "+result.reason,"orange");
            break;
        }
    }
}

// Cheap fingerprint of the character state the candidate generators gate or
// value on. Gates are recorded as crossings, not raw numbers, so ordinary
// HP/MP/adventure movement does not look like a change.
string smmIRStateSignature() {
    string value=(my_adventures()>0)+"|"+(my_adventures()>=3)+"|"+(!smmDailyHpHealthy(my_hp(),my_maxhp()))+"|"+(my_mp()<30)
        +"|"+(my_inebriety()<inebriety_limit())+"|"+(my_inebriety()>inebriety_limit())
        +"|"+(have_effect($effect[Lucky!])>0)+"|"+(have_effect($effect[Fishy])>0)+"|"+(have_effect($effect[Beaten Up])>0)
        // Modifiers in coarse steps: an effect ticking down by a few percent
        // must not force a whole replan after every farm turn.
        +"|"+floor(item_drop_modifier()/25)+"|"+floor(meat_drop_modifier()/25)+"|"+floor(weight_adjustment()/5.0)+"|"+floor(monster_level_adjustment()/10.0)+"|"+(monster_level_adjustment()>0)
        +"|"+my_familiar()+"|"+equipped_item($slot[familiar])
        +"|"+get_property("swordOfSWordsMonster")+"|"+(get_property("_swordOfSWordsKills").to_int()>=100)
        +"|"+get_property("_seadentWaveZone")+"|"+my_garden_type()
        +"|"+(smmBaseballTeamCount(get_property("baseballTeam"))>=kSmmBaseballTeamSize);
    // The spade candidates are tied to the last adventured zone.
    if (available_amount($item[Archaeologist's Spade])>0 && get_property("_archSpadeDigs").to_int()<11)
        value+="|"+get_property("lastAdventure")+"|"+smmIRDigReady(smmIRDigZone,smmIRTurns());
    foreach id, point in smmIRGarden value+="|"+id+":"+point.done+":"+point.reachable;
    // A later batch cannot reuse demand capacity or Museum tiers consumed by
    // an earlier worker. Count total non-case ownership, not inventory moves.
    // Valued stock stays last: smmIRSignatureParts splits on its first field.
    foreach it, price in smmIRPrices value+="|valuedStock."+it.to_int()+"="+smmIRResaleStock(it);
    return value;
}

// Actions whose results change prices or create capacity that neither the pool
// comparison nor the state signature can see.
boolean smmIREnabler(string kind) {
    return kind=="coin.buy" || kind.starts_with("extra.coin.") || kind=="bones.buy" || kind=="pasta.summon"
        || kind=="more.taker.collect" || kind=="more.leaves.jump" || kind=="more.photo.buff" || kind=="cupid.collect";
}

// A stale plan must not get a worker blocked for a gate the generators would
// have applied. Returns the reason to replan before running this action.
string smmIRStaleReason(string id) {
    SmmIRWork work=smmIRWorkers[id];
    if (smmIRExplicitMP(work)>smmIRMPAvailable()) return "not enough unreserved MP left for "+work.cast;
    return "";
}

// Actions that handle identical copies in one worker call.
boolean smmIRBatchable(string kind) {
    return kind=="museum.deposit" || kind=="craft" || kind=="more.create" || kind=="more.buy" || kind=="more.kiwi";
}

int smmIRPrepareBatch(SmmIRWork work, int quantity) {
    if (work.kind=="farm") work.allowed_turns=quantity;
    else if (!smmIRBatchable(work.kind)) return 1;
    else if (work.kind=="museum.deposit") work.option=quantity;
    else work.batch=quantity;
    return quantity;
}

// The state signature splits into its gates and modifiers (part 0) and its
// valued-stock entries (part 1).
string [int] smmIRSignatureParts(string signature) {
    string [int] parts;
    // smmIRStateSignature appends valued stock last: everything from the first
    // valued-stock field on is stock, everything before it character state.
    int at=signature.index_of("|valuedStock.");
    parts[0]=at<0 ? signature : signature.substring(0,at);
    parts[1]=at<0 ? "" : signature.substring(at);
    return parts;
}

// Items whose valued stock differs between two valued-stock parts.
boolean [item] smmIRStockChanges(string before, string after) {
    int [item] was; int [item] now; boolean [item] changed;
    matcher m=create_matcher("\\|valuedStock\\.([0-9]+)=(-?[0-9]+)",before);
    while (m.find()) was[m.group(1).to_int().to_item()]=m.group(2).to_int();
    m=create_matcher("\\|valuedStock\\.([0-9]+)=(-?[0-9]+)",after);
    while (m.find()) now[m.group(1).to_int().to_item()]=m.group(2).to_int();
    foreach it, n in was if (!(now contains it) || now[it]!=n) changed[it]=true;
    foreach it in now if (!(was contains it)) changed[it]=true;
    return changed;
}

// The first of the items a queued action makes, sells or spends, or none.
// Its expected drops are worked out once, and only when needed.
item smmIRActionTouches(string id, boolean [item] items) {
    if (!(smmIRWorkers contains id)) { // unknown: replan to be safe (and never index the missing record)
        foreach it in items return it;
        return $item[none];
    }
    SmmIRWork work=smmIRWorkers[id];
    foreach it in items {
        if (work.product==it || work.ingredient1==it || work.ingredient2==it || work.ingredient3==it) return it;
        if ((smmIRActions contains id) && (smmIRActions[id].costs contains ("route.item."+it.to_int()))) return it;
    }
    boolean [item] outputs=smmIRExpectedOutputs(work);
    foreach it in items if (outputs contains it) return it;
    return $item[none];
}

// Decide whether the action just run changed anything the rest of the plan
// depends on. Returns "" when the remaining plan is still valid, otherwise the
// reason for replanning. Gains outside valued stock and used pools (unpriced
// loot, extra Meat) are left for the confirming replan at the end of the plan.
string smmIRMaterialChange(string id, int units, SmmIRResult result, string before, string after, int [string] queued) {
    if (!result.success) return "action failed or was blocked";
    // Read through contains: indexing a missing record key would add it, and
    // smmIRActionTouches treats an unknown worker as "replan to be safe".
    if (!(smmIRWorkers contains id)) return "unknown action";
    SmmIRWork work=smmIRWorkers[id];
    if (work.companion==$familiar[Peace Turkey]) return "reprice the Turkey's next postcombat cycle outcome";
    if (before!=after) {
        string [int] was=smmIRSignatureParts(before); string [int] now=smmIRSignatureParts(after);
        if (was[0]!=now[0]) return "character state changed (gate, modifier, Sword target or garden)";
        // Valued stock: what this action produced only matters when a queued
        // action sells, makes or spends the same item, including this action's
        // own remaining units (saturation lowers the value of more copies).
        boolean [item] changed=smmIRStockChanges(was[1],now[1]);
        if (count(changed)>0) foreach other, quantity in queued if (other==id ? quantity>units : quantity>0) {
            item touched=smmIRActionTouches(other,changed);
            if (touched!=$item[none]) return "valued stock of "+touched+" changed and a queued action uses it";
        }
    }
    if (smmIREnabler(work.kind)) return "action changes prices or creates new capacity";
    // Each action priced its ingredients as if it were their only user. Under
    // tiered Museum pricing the next user of the same ingredient may now be
    // drawing on dearer copies, so reprice it before it runs.
    if (smmMuseumEnabled() && (smmIRActions contains id)) foreach pool, cost in smmIRActions[id].costs if (pool.starts_with("route.item."))
        foreach other, quantity in queued if (other!=id && quantity>0 && (smmIRActions contains other) && (smmIRActions[other].costs contains pool))
            return "ingredient "+to_item(substring(pool,11).to_int())+" is shared with a later action";
    // Only pools some candidate draws on can change the allocation.
    boolean [string] used;
    foreach other, action in smmIRActions foreach pool, cost in action.costs used[pool]=true;
    foreach pool, previous in smmIRPoolsBefore {
        if (!(used contains pool) || !(smmIRPoolsAfter contains pool)) continue;
        if (!previous.known || !smmIRPoolsAfter[pool].known) {
            if (previous.known!=smmIRPoolsAfter[pool].known) return "pool "+pool+" changed availability";
            continue;
        }
        int expected=previous.remaining;
        if (smmIRActions[id].costs contains pool) expected-=units*smmIRActions[id].costs[pool];
        int actual=smmIRPoolsAfter[pool].remaining;
        if (actual<expected) return "pool "+pool+" has "+actual+" left, "+expected+" expected";
        // Extra Meat cannot invalidate anything already planned.
        if (actual>expected && pool!="route.meat") return "pool "+pool+" has "+actual+" left, "+expected+" expected";
    }
    return "";
}

string smmIRNext(int [string] quantities) {
    string next;
    foreach id, q in quantities if (q>0 && (next=="" || substring(id,0,7)>substring(next,0,7))) next=id;
    return next;
}

void smmIRReport(SmmRPPlan plan) {
    if (!plan.valid) { print("IoTM route: "+plan.error,"red"); return; }
    print("IoTM route: forecast score "+round(plan.economic_value)+" Meat equivalent (marginal sale estimates or avoided collection purchases); paid turns remaining "+smmIRPaidRemaining()+".","blue");
    print("Values are repriced after valued stock changes. This is not realized profit or a joint liquidation portfolio.","gray");
    if (smmMuseumEnabled()) print("Objective: Museum #1 per item, top 10 acceptable. Rank utility is scored separately; unavailable rankings are never treated as zero targets.","blue");
    int [string] remaining;
    foreach id, q in plan.quantity if (q>0) remaining[id]=q;
    while (count(remaining)>0) {
        string id=smmIRNext(remaining);
        SmmRPContext context=new SmmRPContext(smmIROwner,smmIRTurnValue(),true,0,20000);
        print(id+": "+smmIRActions[id].description+(remaining[id]>1 ? " x"+remaining[id] : "")+" [estimated net "+round(smmRPEconomicValue(smmIRActions[id],context)*remaining[id])+" Meat]");
        print("    why: "+smmIRWhy[id],"gray"); print("    expected result: "+smmIRExpect[id],"gray");
        if (smmIRThen[id]!="") print("    then: "+smmIRThen[id],"gray");
        remove remaining[id];
    }
    foreach i, message in smmIRNotes print(message,"gray");
    if (!plan.optimal) print("Search limit reached: this is a feasible route, without an optimality claim.","gray");
}

// The user's settings packed by smmIRCombatBegin, by name.
string [string] smmIRSavedSettings(string packed) {
    string [string] saved;
    foreach i, entry in split_string(packed,"\\|") {
        int equals=index_of(entry,"=");
        if (equals<0) continue;
        saved[url_decode(substring(entry,0,equals))]=url_decode(substring(entry,equals+1));
    }
    return saved;
}

void smmIRRestoreSettings() {
    string packed=get_property("smm.IR.savedSettings");
    if (packed=="") return;
    foreach key, value in smmIRSavedSettings(packed) {
        if (key=="routeAutoAttack") smmIRSetAutoAttack(value.to_int());
        else if (key=="currentMood") cli_execute("mood "+value);
        else set_property(key,value);
    }
    set_property("smm.IR.savedSettings","");
}

// A worker that ends inside a choice or fight cannot have its gear restored
// (smmIRExecute), and the run's cleanup clears only the active epoch. With no
// route active and no encounter open, the saved outfit can belong to nothing
// that is still running.
boolean smmIRStaleGearLock(string active, string pending, boolean encounter) {
    return active=="" && pending!="" && !encounter;
}

// Recover as iotmroute reset does, so one worker that ended inside an
// encounter does not abort every later route call, on later days too. An open
// encounter, or an outfit that cannot be put back, still stops the caller.
void smmIRRecoverStaleGear() {
    if (!smmIRStaleGearLock(get_property("smm.IR.activeEpoch"),get_property("smm.IR.pendingGear"),handling_choice() || current_round()>0)) return;
    print("Restoring the outfit saved by an IoTM route action that ended inside an encounter.","orange");
    if (!smmIRRestorePendingGear()) abort("Could not restore the outfit saved by an interrupted IoTM route action; inspect smm.IR.pendingGear, then use iotmroute reset.");
    smmIRRestoreSettings();
    set_property("smm.IR.combatSkill","");
}

// The repair of an interrupted earlier route, shared by the route and the
// garden schedule, whichever runs first in the day (garden.md 5.1). A lock
// from an earlier day or ascension cannot belong to a running route: it was
// left by an interrupted session. Recover as iotmroute reset does, so one
// interruption does not block every later daily run. A lock from today is
// left for the caller to judge.
boolean smmIRStaleLock(string active, string epoch, boolean busy) { return active!="" && active!=epoch && !busy; }

void smmIRRepairInterrupted(boolean execute) {
    string active=get_property("smm.IR.activeEpoch");
    if (smmIRStaleLock(active,smmRPEpoch(),handling_choice() || current_round()>0)) {
        print("Clearing an IoTM route lock left by an interrupted earlier session ("+active+").","orange");
        if (!smmIRRestorePendingGear()) abort("Could not restore the outfit saved by an interrupted IoTM route; inspect smm.IR.pendingGear, then use iotmroute reset.");
        smmIRRestoreSettings();
        set_property("smm.IR.combatSkill",""); set_property("smm.IR.activeEpoch","");
    }
    if (execute) smmIRRecoverStaleGear(); // plan calls stay read-only
}

// The fight setup the route's workers need: its combat script, no moods,
// recovery, buying or other scripts, and the smm.IR.activeEpoch lock. The
// user's settings are saved in smm.IR.savedSettings and come back in
// smmIRCombatEnd, or in smmIRRepairInterrupted after an interrupted session.
// Shared by the route and the garden schedule's fights. Call both inside one
// try/finally.
void smmIRCombatBegin() {
    string [string] saved;
    foreach i, prop in split_string("customCombatScript|battleAction|beforeAdventureScript|betweenBattleScript|afterAdventureScript|autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|autoSatisfyWithStash|autoSatisfyWithStorage|autoSatisfyWithCloset|autoSatisfyWithShop|buyScript|autoBuyPriceLimit|familiarScript|currentMood|recoveryScript|manaBurningThreshold|manaBurningTrigger|hpAutoRecovery|mpAutoRecovery","\\|") saved[prop]=get_property(prop);
    string packed;
    foreach prop, value in saved packed+=url_encode(prop)+"="+url_encode(value)+"|";
    packed+="routeAutoAttack="+get_auto_attack();
    set_property("smm.IR.savedSettings",packed);
    set_property("smm.IR.activeEpoch",smmRPEpoch());
    set_property("customCombatScript","smm-iotm-route"); set_property("battleAction","custom combat script"); smmIRSetAutoAttack(0);
    foreach prop, value in saved {
        if (prop.starts_with("autoSatisfyWith") && prop!="autoSatisfyWithCloset" && prop!="autoSatisfyWithStorage") set_property(prop,false);
        if (prop.ends_with("AdventureScript") || prop=="betweenBattleScript" || prop=="buyScript") set_property(prop,"");
        if (prop=="autoBuyPriceLimit") set_property(prop,"-1");
    }
    cli_execute("mood apathetic"); set_property("recoveryScript","");
    set_property("manaBurningThreshold",-0.05); set_property("manaBurningTrigger",-0.05);
    set_property("familiarScript", ""); set_property("hpAutoRecovery",-0.05); set_property("mpAutoRecovery",-0.05);
}

void smmIRCombatEnd() {
    smmIRRestoreSettings();
    set_property("smm.IR.combatSkill",""); set_property("smm.IR.activeEpoch","");
}

SmmRPPlan smmIRPrepareRoute(boolean free_only, boolean execute) {
    if (!smmIREnabled()) { if (execute) smmIRGardenBreakfast(false); return new SmmRPPlan(); }
    if (inRonin() || my_path()!=$path[none]) { print("IoTM route requires unrestricted aftercore.","gray"); return new SmmRPPlan(); }
    // Overdrunk (good_night_adv, after the nightcap): a free-only pass. Zone generators
    // already skip when overdrunk; what is left is work started from an item or skill,
    // chiefly the locket fights held back for this pass (smmIRGenerateLocket).
    boolean overdrunk=my_inebriety()>inebriety_limit();
    if (overdrunk) { free_only=true; print("IoTM route: overdrunk pass (no zones; locket fights and other item/skill work).","blue"); }
    if (execute && get_property("smm.IR.clubPendingReview")!="" && get_property("clubEmNextWeekMonster")!="")
        abort("An interrupted club copy is still pending; resolve its landing before starting another route block.");
    if (get_property("clubEmNextWeekMonster")=="") set_property("smm.IR.clubPendingReview","");
    smmIRRepairInterrupted(execute);
    if (get_property("smm.IR.activeEpoch")!="") abort("IoTM route is already active, or was interrupted. Use iotmroute reset after resolving the encounter.");
    if (get_property("smm.IR.pendingGear")!="") abort("An interrupted IoTM outfit is waiting to be restored. Resolve the encounter and use iotmroute reset.");
    smmIRNoPaidTurns=free_only;
    clear(smmIRBlocked); clear(smmIRNotes); clear(smmIRPrices); clear(smmIRReplacementPrices); clear(smmIRMarkets); clear(smmMuseumGoals); clear(smmMuseumKeeps); clear(smmIRZones); clear(smmIRGarden);
    smmIRShopStockLoaded=false;
    smmIRQuotes=0; smmIRDiscovered=false; smmIRBaseballLinkRefreshed=false; smmIRBaseballInventory="";
    clear(smmIROwnedFamiliars);
    smmIRDiscover(); smmIRMoreDiscover();
    if (handling_choice() || current_round()>0) abort("Route discovery reached an unexpected encounter. Resolve it before continuing.");
    if (!smmIRSwordSeedOnly) smmIRGardenEvaluate(execute && !overdrunk); // garden encounters can't be fought overdrunk
    SmmRPPlan plan=smmIRGenerate(); smmIRReport(plan);
    return plan;
}

void smmIRRunPlan(SmmRPPlan plan) {
    if (!plan.valid) return;
    // The route clears the between-battle script, so the check is made here (#647).
    string choir=smmChoirProblem();
    if (choir!="") abort("smmIotmRoute: not started: "+choir);
    string epoch=smmRPEpoch();
    buffer log;
    try {
        smmIRCombatBegin();
        // The solved plan is a work queue. It is rebuilt only when something
        // material changed (see smmIRMaterialChange), and once more when the
        // queue empties, to pick up actions the day's results made possible.
        int steps; int plans=1; boolean stale;
        // No cap on actions unless smm.IR.maxActions is set.
        int max_steps=get_property("smm.IR.maxActions")=="" ? 0 : max(1,get_property("smm.IR.maxActions").to_int());
        while ((max_steps==0 || steps<max_steps) && epoch==smmRPEpoch() && plan.valid) {
            string next=smmIRNext(plan.quantity);
            string replan;
            if (next=="") {
                if (!stale) break; // a fresh plan with nothing to do: finished
                replan="plan completed; checking for newly available actions";
            } else if (stale) replan=smmIRStaleReason(next);
            if (replan=="") {
                SmmIRWork work=smmIRCopyWork(smmIRWorkers[next]);
                smmIRHeadPreferred=smmIRHeadPick(plan.quantity);
                smmIRBatPreferred=smmIRBatPick(plan.quantity);
                smmIRBaseballPlanQueue(plan.quantity);
                // Batched actions run their whole planned quantity in one worker.
                int units=smmIRPrepareBatch(work,plan.quantity[next]);
                print("IoTM route: "+smmIRActions[next].description+(units>1 && work.kind=="farm" ? " (up to "+units+" turns)" : units>1 && smmIRBatchable(work.kind) ? " x"+units+" in one batch" : ""),"blue");
                print("    why: "+smmIRWhy[next],"gray"); print("    expected result: "+smmIRExpect[next],"gray");
                if (smmIRThen[next]!="") print("    then: "+smmIRThen[next],"gray");
                log.append("ATTEMPT\t"+next+"\n"); log.buffer_to_file("smm-iotm-route-last.txt");
                SmmRPContext valuation=new SmmRPContext(smmIROwner,smmIRTurnValue(),true,0,20000);
                smmIRSelectedLoss=max(0.0,-smmRPEconomicValue(smmIRActions[next],valuation))*units;
                string before=smmIRStateSignature();
                int beaten=have_effect($effect[Beaten Up]);
                SmmIRResult result=smmIRExecute(work); steps+=1;
                log.append(next+"\t"+result.success+"\tpaid="+result.turns+"\tMeat="+result.meat_delta+"\tadventures gained="+result.adventures_gained+"\tdisplay="+result.displayed+"\t"+result.reason+"\n");
                if (!result.success) { smmIRBlocked[next]=true; print("    NOT achieved ("+smmIRExpect[next]+") - "+result.reason,"orange"); }
                else print("    achieved: "+smmIRExpect[next],"green");
                if (handling_choice() || current_round()>0 || smmIRNewDefeat(beaten,have_effect($effect[Beaten Up]))
                    || (get_property("smm.IR.clubPendingReview")!="" && get_property("clubEmNextWeekMonster")!="")) break;
                // Real properties/inventory are read after every worker. When they
                // match what the plan expected, the rest of the plan still stands.
                replan=smmIRMaterialChange(next,units,result,before,smmIRStateSignature(),plan.quantity);
                if (replan=="") {
                    plan.quantity[next]-=units;
                    if (plan.quantity[next]<1) remove plan.quantity[next];
                    stale=true;
                    continue;
                }
            }
            print("IoTM route: replanning - "+replan,"gray");
            log.append("REPLAN\t"+replan+"\n");
            // Owned recovery is a one-time step between planning and execution.
            if (smmIRSwordSeedOnly && my_mp()<smmIRSwordSeedMPNeeded()) break;
            plan=smmIRGenerate(); plans+=1; stale=false;
        }
        print("IoTM route: "+steps+" actions attempted with "+plans+" planning passes.","blue");
        log.append("SUMMARY\tactions="+steps+"\tplans="+plans+"\n");
        if (max_steps>0 && steps>=max_steps) print("IoTM route step limit reached; inspect the receipt before continuing.","orange");
    } finally {
        log.buffer_to_file("smm-iotm-route-last.txt");
        smmIRCombatEnd();
    }
}

void smmIRDailyRoute(boolean free_only, boolean execute) {
    SmmRPPlan plan=smmIRPrepareRoute(free_only,execute);
    if (execute) smmIRRunPlan(plan);
}
