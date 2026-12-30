import <smmIotmPeridot.ash>

record SmmIRSeaValue {
    location zone;
    monster foe;
    int horizon;
    float net;
    int measured;
    string evidence;
    string context;
    int mp;
    boolean complete;
};

location smmIRSeaLastZone(string page) {
    matcher compact=create_matcher("(?is)<a\\b[^>]*title=\"Last Adventure: [^\"]+\"[^>]*href=\"adventure\\.php\\?snarfblat=(\\d+)\"",page);
    if (compact.find()) return compact.group(1).to_int().to_location();
    int start=page.index_of("Last Adventure:</a>");
    if (start<0) return $location[none];
    int end=page.index_of("</table>",start);
    if (end<0) return $location[none];
    matcher link=create_matcher("(?i)href=\"adventure\\.php\\?snarfblat=(\\d+)\"",page.substring(start,end));
    return link.find() ? link.group(1).to_int().to_location() : $location[none];
}

string smmIRSeaContext() {
    return equipped_item($slot[weapon]).to_int()+"|"+my_familiar().to_int()+"|"+equipped_item($slot[familiar]).to_int()
        +"|"+item_drop_modifier()+"|"+meat_drop_modifier()+"|"+monster_level_adjustment()+"|"+have_effect($effect[Fishy])
        +"|"+breatheWaterTurns()+"|"+get_property("banishedMonsters")+"|"+get_property("_seadentWaveZone")
        +"|"+get_property("_seadentLightningUsed")+"|"+get_property("_perilLocations");
}

boolean smmIRSeaFresh(SmmIRSeaValue row,int now,int age,string context) {
    return row.complete && row.mp>=0 && row.zone!=$location[none] && row.horizon>0 && row.horizon<10000 && row.net>0 && row.net<=1000000000.0
        && row.context==context && context!="" && smmForcedNcFresh(row.measured,now,age,row.evidence);
}

SmmIRSeaValue [string] smmIRSeaValues() {
    SmmIRSeaValue [string] rows;
    if (my_id()>0 && get_property("smm.IR.seaValuesFile")!="") file_to_map(get_property("smm.IR.seaValuesFile"),rows);
    return rows;
}

boolean smmIRSeaLightningTarget(monster foe) {
    return foe!=$monster[none] && !foe.boss && foe.copyable && !foe.attributes.contains_text("NOBANISH");
}

boolean smmIRSeaReady(string kind,SmmIRSeaValue row) {
    if (my_id()<1 || current_round()>0 || handling_choice() || isOverdrunk() || have_effect($effect[Beaten Up])>0
        || have_effect($effect[Lucky!])>0 || get_property("noncombatForcers")!=""
        || equipped_item($slot[weapon])!=$item[Monodent of the Sea] || my_familiar()==$familiar[Sword of S Words]
        || row.zone.environment=="underwater" || row.zone.combat_percent<100 || !can_adventure(row.zone)) return false;
    int age=get_property("smm.IR.seaMaxAgeDays")=="" ? 30 : get_property("smm.IR.seaMaxAgeDays").to_int();
    if (!smmIRSeaFresh(row,now_to_int()/1000,age,smmIRSeaContext()) || row.mp>smmIRMPAvailable()) return false;
    if (kind=="sea.wave") return row.mp==0 && !get_property("_seadentWaveUsed").to_boolean() && get_property("_seadentWaveZone")==""
        && to_location(get_property("lastAdventure"))==row.zone && row.horizon==my_adventures()
        && have_effect($effect[Fishy])>=row.horizon && breatheWaterTurns()>=row.horizon
        && (my_familiar()==$familiar[none] || familiarBreatheWaterTurns(my_familiar())>=row.horizon)
        && smmRPSpendable("monodent.wave",smmIROwner,smmIRPools(),smmRPReservations())>0;
    return kind=="sea.lightning" && smmIRSeaLightningTarget(row.foe)
        && smmIRPeridotReady(row.zone) && smmWornAmount($item[Peridot of Peril])>0 && appearance_rates(row.zone)[row.foe]>0
        && row.horizon+1<=smmIRPaidRemaining() && smmDailyHpHealthy(my_hp(),my_maxhp()) && my_mp()>=30
        && smmRPSpendable("monodent.lightning",smmIROwner,smmIRPools(),smmRPReservations())>0
        && smmRPSpendable(smmRPBanishSlot($skill[Sea *dent: Throw a Lightning Bolt]),smmIROwner,smmIRPools(),smmRPReservations())>0;
}

string smmIRSeaKey(SmmIRSeaValue row) {
    return row.zone.to_int()+":"+row.foe.to_int()+":"+row.horizon+":"+row.net+":"+row.measured+":"+url_encode(row.evidence)+":"+url_encode(row.context)+":"+row.mp+":"+row.complete;
}

void smmIRGenerateSea() {
    if (my_id()<1) return;
    foreach id, row in smmIRSeaValues() {
        string kind=id.starts_with("wave.") ? "sea.wave" : id.starts_with("lightning.") ? "sea.lightning" : "";
        if (!smmRPIdentifier(id) || !smmIRSeaReady(kind,row)) continue;
        SmmIRWork work; work.kind=kind; work.zone=row.zone; work.foe=row.foe; work.counter=id; work.parameters=smmIRSeaKey(row);
        work.option=row.horizon; work.allowed_turns=kind=="sea.lightning" ? row.horizon+1 : 0;
        work.companion=my_familiar(); work.companion_equipment=equipped_item($slot[familiar]);
        work.why="Evidenced full-chain marginal value "+row.net+" over "+row.horizon+" encounters: "+row.evidence+". Includes setup, displaced equipment/banish value and later underwater or farming costs; not realized income.";
        work.expect=kind=="sea.wave" ? "Fresh character pane confirms the server's last zone; native wave flag and flooded zone match, with no paid turn/cash/MP change."
            : "Offered Peridot target, one observed lightning use and target banish, followed by the bounded planned farm block; no more than "+work.allowed_turns+" paid turns.";
        string action="2025-09."+id;
        smmIRAdd(action,kind=="sea.wave" ? "Flood the evidenced current farming zone" : "Lightning target and bounded farming follow-up",work,row.net,0,kind=="sea.wave" ? "monodent.wave" : "monodent.lightning",1);
        if (kind=="sea.lightning" && (smmIRActions contains action)) {
            smmIRActions[action].costs[smmRPBanishSlot($skill[Sea *dent: Throw a Lightning Bolt])]=1;
            smmIRActions[action].costs["route.peridot."+row.zone.to_int()]=1;
            if (row.mp>0) { smmIRActions[action].costs["mp.current"]=row.mp; smmIRActions[action].costs["route.mp"]=row.mp; }
        }
    }
}

boolean smmIRSeaDispatch(SmmIRWork work) {
    if (my_id()<1 || work.batch!=0 || work.counter=="" || !(smmIRSeaValues() contains work.counter)) return false;
    SmmIRSeaValue row=smmIRSeaValues()[work.counter];
    if (work.parameters!=smmIRSeaKey(row) || work.zone!=row.zone || work.foe!=row.foe || work.option!=row.horizon
        || !smmIRSeaReady(work.kind,row) || work.companion!=my_familiar() || work.companion_equipment!=equipped_item($slot[familiar])) return false;
    if (work.kind=="sea.wave") {
        if (work.allowed_turns!=0 || smmIRSeaLastZone(smmIRVisit("charpane.php"))!=work.zone || !smmIRSeaReady(work.kind,row)) return false;
        int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat(); int mp=my_mp();
        string prior=get_property("choiceAdventure1566"); string script=get_property("choiceAdventureScript");
        try {
            set_property("choiceAdventure1566",1); set_property("choiceAdventureScript","");
            boolean cast=smmRPUseSkill(1,$skill[Sea *dent: Summon a Wave]);
            if (handling_choice() && last_choice()==1566) run_choice(1);
        } finally { set_property("choiceAdventure1566",prior); set_property("choiceAdventureScript",script); }
        return get_property("_seadentWaveUsed").to_boolean() && get_property("_seadentWaveZone")==work.zone.to_string()
            && total_turns_played()==turns && my_adventures()==adventures && my_meat()==meat && my_mp()==mp && !handling_choice() && current_round()==0;
    }
    if (work.kind!="sea.lightning" || work.allowed_turns!=row.horizon+1) return false;
    int used=get_property("_seadentLightningUsed").to_int(); int turns=smmIRTurns();
    SmmIRWork target=smmIRCopyWork(work); target.kind="peridot.target"; target.allowed_turns=1; target.parameters="";
    boolean banished;
    try {
        set_property("smm.IR.lightningTarget",work.foe.to_int()); set_property("smm.IR.combatSkill",7568);
        banished=smmIRPeridotDispatch(target) && get_property("_seadentLightningUsed").to_int()==used+1
            && smmMonsterBanishRemaining(work.foe)>0;
    } finally { set_property("smm.IR.combatSkill",""); set_property("smm.IR.lightningTarget",""); }
    if (!banished) return false;
    for encounter from 1 to row.horizon {
        if (smmIRTurns()-turns>=work.allowed_turns || !smmDailyHpHealthy(my_hp(),my_maxhp()) || my_mp()<30 || smmIRPaidRemaining()<1
            || have_effect($effect[Beaten Up])>0 || smmIRZoneIncome(work.zone)<=smmIRTurnValue()+max(0,smmIRSetting("combatCost",50))) return false;
        if (!smmIRAdventure(work.zone) || current_round()>0 || handling_choice()) return false;
    }
    return smmIRTurns()-turns<=work.allowed_turns && current_round()==0 && !handling_choice();
}
