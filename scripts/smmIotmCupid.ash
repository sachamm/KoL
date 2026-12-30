import <smmIotmRouteCore.ash>
import <smmIotmBaseball.ash>

boolean smmIRCupidDone(familiar fam,string done) {
    foreach i, id in split_string(done,";") if (id.to_int()==fam.to_int() && fam!=$familiar[none]) return true;
    return false;
}

int smmIRCupidFightsLeft(familiar fam,int current,int fights,string done) {
    if (fam==$familiar[none] || fights<0 || smmIRCupidDone(fam,done)) return 0;
    return fam.to_int()==current ? min(5,max(1,5-fights)) : 5;
}

int smmIRCupidFightsLeft(familiar fam) {
    return smmIRCupidFightsLeft(fam,get_property("cupidBowLastFamiliar").to_int(),get_property("cupidBowFights").to_int(),get_property("_cupidBowFamiliars"));
}

boolean smmIRCupidZone(location zone) {
    return zone!=$location[none] && zone.combat_percent>=100 && zone.environment!="underwater"
        && get_property("_seadentWaveZone")!=zone.to_string() && can_adventure(zone);
}

float smmIRCupidIncome(location zone,familiar fam) {
    float value;
    foreach foe, rate in appearance_rates(zone) if (foe!=$monster[none] && rate>0)
        value+=rate/100.0*smmIRFamiliarBonus(foe,fam,$item[toy Cupid bow]);
    return value;
}

void smmIRGenerateCupid() {
    if (!smmMuseumEnabled() || available_amount($item[toy Cupid bow])<1 || my_inebriety()>inebriety_limit()
        || !smmDailyHpHealthy(my_hp(),my_maxhp()) || my_mp()<30 || smmIRPaidRemaining()<1) return;
    foreach i, fam in smmIRFamiliars() {
        item product=familiar_equipment(fam);
        int fights=smmIRCupidFightsLeft(fam);
        if (product==$item[none] || product==$item[toy Cupid bow] || fights<1 || fights>min(my_adventures(),smmIRPaidRemaining())
            || !can_equip(fam,$item[toy Cupid bow]) || smmMuseumProgress(product,1)<=0) continue;
        location best; float income=-1;
        foreach zone, ignored in smmIRZones if (smmIRCupidZone(zone)) {
            float candidate=smmIRCupidIncome(zone,fam);
            if (candidate>income) { income=candidate; best=zone; }
        }
        if (best==$location[none]) continue;
        SmmIRWork work; work.kind="cupid.collect"; work.product=product; work.zone=best;
        work.companion=fam; work.companion_equipment=$item[toy Cupid bow]; work.allowed_turns=fights; work.option=fights;
        work.why="Complete "+fam+"'s daily Cupid sequence in at most "+fights+" paid turns at "+best+". Native loot is estimated with this familiar and bow, and every paid turn is charged; "+smmIRValueNote(product)+".";
        work.expect=product+" +1 and the familiar appears in _cupidBowFamiliars. Partial charging alone is not a successful reward.";
        string id="2025-02.cupid."+fam.to_int();
        smmIRAdd(id,"Farm a Museum copy of "+product+" with "+fam,work,
            max(0,income)*fights+smmIRRewardValue(product),fights*(smmIRTurnValue()+max(0,smmIRSetting("combatCost",50))),"route.cupid."+fam.to_int(),1);
        if (smmIRActions contains id) {
            // Finish the chosen familiar before allocating another sequence.
            smmIRActions[id].choice_group="cupid.sequence"; smmIRActions[id].choice=fam.to_int().to_string();
        }
    }
}

boolean smmIRCupidDispatch(SmmIRWork work) {
    if (work.kind!="cupid.collect" || my_id()<1 || current_round()>0 || handling_choice() || my_inebriety()>inebriety_limit()
        || !have_familiar(work.companion) || familiar_equipment(work.companion)!=work.product || work.product==$item[none]
        || work.companion_equipment!=$item[toy Cupid bow] || equipped_item($slot[familiar])!=$item[toy Cupid bow]
        || my_familiar()!=work.companion || work.batch!=0 || work.option<1 || work.option>5
        || work.allowed_turns!=work.option || smmIRCupidFightsLeft(work.companion)!=work.option
        || !smmIRCupidZone(work.zone) || my_adventures()<work.option || smmIRPaidRemaining()<work.option) return false;
    int before=item_amount(work.product); int turns=smmIRTurns();
    item [slot] baseballBaseAcc=smmIRBaseballSaveAcc();
    try {
        for attempt from 1 to work.option+3 {
            if (smmIRCupidDone(work.companion,get_property("_cupidBowFamiliars"))) break;
            if (smmIRTurns()-turns>=work.allowed_turns || my_adventures()<1 || !smmDailyHpHealthy(my_hp(),my_maxhp()) || my_mp()<30
                || my_familiar()!=work.companion || equipped_item($slot[familiar])!=$item[toy Cupid bow]) break;
            smmIRBaseballPrepareTurn(work,baseballBaseAcc);
            boolean advOk=smmIRAdventure(work.zone);
            if (!advOk) break;
            smmIRBaseballConsumeTurn(work);
            if (handling_choice() || current_round()>0 || have_effect($effect[Beaten Up])>0) break;
        }
    } finally {
        smmIRBaseballRestoreAcc(baseballBaseAcc);
    }
    return smmIRCupidDone(work.companion,get_property("_cupidBowFamiliars")) && item_amount(work.product)==before+1
        && smmIRTurns()-turns<=work.allowed_turns && !handling_choice() && current_round()==0;
}
