import <smmIotmRouteCore.ash>

monster smmIRHeadPreferred;
boolean smmIRHeadFailed;

boolean smmIRHeadCarrier(SmmIRWork work) {
    return (work.kind=="locket" || work.kind=="more.leaves.fight") && work.foe!=$monster[none]
        && !work.foe.boss && work.foe.copyable && work.companion!=$familiar[Sword of S Words];
}

int smmIRHeadScore(monster foe,string focus) {
    if (foe==$monster[none] || foe.boss || !foe.copyable || (focus!="meat" && focus!="item")) return 0;
    int [string] weights=shrunken_head_zombie_weights(foe);
    return weights[focus=="meat" ? "Meat Drop Bonus" : "Item Drop Bonus"];
}

monster smmIRHeadPick(int [string] queue) {
    monster best; int score;
    string focus=get_property("smm.IR.headFocus")=="" ? "meat" : get_property("smm.IR.headFocus");
    foreach id, quantity in queue if (quantity>0 && smmIRHeadCarrier(smmIRWorkers[id])) {
        monster foe=smmIRWorkers[id].foe;
        int candidate=smmIRHeadScore(foe,focus);
        if (candidate>score) { best=foe; score=candidate; }
    }
    return best;
}

void smmIRHeadPrepare(SmmIRWork work) {
    set_property("smm.IR.headIntent",0);
    if (my_id()<1 || smmIRHeadFailed || get_property("smm.IR.head")=="false" || !smmIRHeadCarrier(work)
        || work.foe!=smmIRHeadPreferred || my_familiar()==$familiar[Sword of S Words]
        || get_property("shrunkenHeadZombieHP").to_int()>0 || item_amount($item[shrunken head])<1
        || equipped_item($slot[off-hand])!=$item[none] || weapon_hands(equipped_item($slot[weapon]))>1
        || !can_equip($item[shrunken head]) || my_adventures()<1) return;
    string focus=get_property("smm.IR.headFocus")=="" ? "meat" : get_property("smm.IR.headFocus");
    int floor=max(1,smmIRSetting("headMinBonus",30).to_int());
    if (smmIRHeadScore(work.foe,focus)<floor) return;
    if (equip($slot[off-hand],$item[shrunken head]) && have_skill($skill[Prepare to reanimate your Foe]))
        set_property("smm.IR.headIntent",work.foe.to_int());
}

string smmIRHeadPrefix(monster foe) {
    if (get_property("smm.IR.activeEpoch")!=smmRPEpoch() || foe==$monster[none]
        || foe.to_int()!=get_property("smm.IR.headIntent").to_int() || foe.boss || !foe.copyable
        || equipped_item($slot[off-hand])!=$item[shrunken head] || get_property("shrunkenHeadZombieHP").to_int()>0
        || !have_skill($skill[Prepare to reanimate your Foe])) return "";
    set_property("smm.IR.headIntent",0); // one attempt, even if the consult re-enters
    return "skill "+$skill[Prepare to reanimate your Foe].to_int()+";";
}

void smmIRHeadReceipt(SmmIRWork work,int before) {
    if (before<1 || item_amount($item[shrunken head])+equipped_amount($item[shrunken head])>=before) return;
    if (get_property("shrunkenHeadZombieHP").to_int()>0 && to_monster(get_property("shrunkenHeadZombieMonster"))==work.foe)
        print("Shrunken head: confirmed "+work.foe+" zombie, "+get_property("shrunkenHeadZombieHP")+" HP; "+get_property("shrunkenHeadZombieAbilities")+". No future income or collapse drop is booked.","blue");
    else {
        smmIRHeadFailed=true;
        print("Shrunken head: head left holdings without the expected zombie receipt; further preparation stopped for this run.","red");
    }
}
