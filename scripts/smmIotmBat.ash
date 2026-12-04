import <smmIotmRouteCore.ash>

monster smmIRBatPreferred;

boolean smmIRBatCarrier(SmmIRWork work) {
    return (work.kind=="locket" || work.kind=="more.leaves.fight" || work.kind=="peridot.target")
        && work.foe!=$monster[none] && work.companion!=$familiar[Sword of S Words];
}

// One ordinary pickpocket attempt is a conservative floor for Swoop's
// boosted duplicate. No unknown conditional items or steal bonus is assumed.
float smmIRBatValue(monster foe) {
    if (foe==$monster[none]) return 0;
    ItemDropRecord [int] drops=normalized_item_drops_array(foe);
    foreach i, drop in drops if (drop.type!="" && drop.type!="p" && drop.type!="n" && drop.type!="b") return 0;
    float [int] chances=smmPickpocketProbabilities(drops,0);
    float result;
    foreach i, drop in drops if (chances[i]>0) result+=chances[i]*smmIRRewardValue(drop.drop);
    return result;
}

monster smmIRBatPick(int [string] queue) {
    monster best; float value=max(0,smmIRSetting("swoopMinValue",50));
    foreach id, quantity in queue if (quantity>0 && smmIRBatCarrier(smmIRWorkers[id])) {
        float candidate=smmIRBatValue(smmIRWorkers[id].foe);
        if (candidate>value) { best=smmIRWorkers[id].foe; value=candidate; }
    }
    return best;
}

void smmIRBatPrepare(SmmIRWork work) {
    set_property("smm.IR.swoopTarget",0);
    if (my_id()<1 || get_property("smm.IR.swoop")=="false" || !smmIRBatCarrier(work)
        || smmIRBatPreferred!=work.foe || equipped_item($slot[back])!=$item[bat wings]
        || !have_skill($skill[Swoop like a Bat]) || smmRPAllowedSkillUses($skill[Swoop like a Bat],1)<1) return;
    set_property("smm.IR.swoopTarget",work.foe.to_int());
}

string smmIRBatPrefix(monster foe) {
    if (get_property("smm.IR.activeEpoch")!=smmRPEpoch() || foe==$monster[none]
        || foe.to_int()!=get_property("smm.IR.swoopTarget").to_int()
        || equipped_item($slot[back])!=$item[bat wings] || my_familiar()==$familiar[Sword of S Words]
        || !have_skill($skill[Swoop like a Bat]) || smmRPAllowedSkillUses($skill[Swoop like a Bat],1)<1
        || current_round()>1 || my_hp()<=2*max(1,expected_damage())
        || smmIRBatValue(foe)<=max(0,smmIRSetting("swoopMinValue",50))) return "";
    set_property("smm.IR.swoopTarget",0);
    return "skill "+$skill[Swoop like a Bat].to_int()+";";
}
