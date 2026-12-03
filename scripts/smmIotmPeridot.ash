import <smmIotmRouteCore.ash>

boolean smmIRPeridotUsed(location zone,string used) {
    if (zone==$location[none]) return true;
    foreach i, id in split_string(used,",") if (id.to_int()==zone.to_int()) return true;
    return false;
}

boolean smmIRPeridotZone(location zone) {
    return zone!=$location[none] && zone.wanderers && zone.combat_percent>=0
        && zone.environment!="underwater" && get_property("_seadentWaveZone")!=zone.to_string()
        && count(get_monsters(zone))>0;
}

boolean smmIRPeridotReady(location zone) {
    return my_id()>0 && equipped_amount($item[Peridot of Peril])>0 && my_inebriety()<=inebriety_limit()
        && have_effect($effect[Lucky!])<1 && smmIRPeridotZone(zone)
        && !smmIRPeridotUsed(zone,get_property("_perilLocations")) && can_adventure(zone);
}

boolean smmIRPeridotOffered(string page,monster foe) {
    if (foe==$monster[none]) return false;
    matcher inputs=create_matcher("(?is)<input\\b[^>]*\\sname\\s*=\\s*(?:[\"']bandersnatch[\"']|bandersnatch)(?=\\s|/?>)[^>]*>",page);
    while (inputs.find()) {
        matcher value=create_matcher("(?i)\\svalue\\s*=\\s*[\"']?(\\d+)(?:[\"']|(?=\\s|/?>))",inputs.group(0));
        if (value.find() && value.group(1).to_int()==foe.to_int()) return true;
    }
    return false;
}

void smmIRGeneratePeridot() {
    // Starting from the actual equipped outfit avoids assuming which accessory
    // a Peridot swap displaces. Unequipped-gear valuation is a separate model.
    if (equipped_amount($item[Peridot of Peril])<1 || my_id()<1 || smmIRPaidRemaining()<1
        || my_inebriety()>inebriety_limit() || my_hp()<my_maxhp()/3 || my_mp()<30
        || get_property("noncombatForcers")!="") return;
    foreach zone, ignored in smmIRZones if (smmIRPeridotReady(zone)) {
        float [monster] rates=appearance_rates(zone);
        foreach i, foe in get_monsters(zone) {
            if (foe==$monster[none] || foe.boss || !foe.copyable || rates[foe]<=0) continue;
            SmmIRWork work; work.kind="peridot.target"; work.zone=zone; work.foe=foe; work.allowed_turns=1;
            work.companion=my_familiar(); work.companion_equipment=equipped_item($slot[familiar]);
            work.why="Use the already equipped Peridot to select "+foe+" in "+zone+". Charge one paid turn and the configured combat cost; use this actual outfit and familiar's modeled loot. Only the offered target can confirm success.";
            work.expect="A confirmed win against "+foe+", the zone in _perilLocations, and no more than one paid turn. No Foresee Peril buff is consumed.";
            smmIRAdd("2025-05.peridot."+zone.to_int()+"."+foe.to_int(),"Peridot: "+foe+" in "+zone,work,
                smmIRCombatValue(foe,work),smmIRTurnValue()+max(0,smmIRSetting("combatCost",50)),"route.peridot."+zone.to_int(),1);
        }
    }
}

boolean smmIRPeridotDispatch(SmmIRWork work) {
    if (work.kind!="peridot.target" || work.allowed_turns!=1 || work.batch!=0 || current_round()>0 || handling_choice()
        || !smmIRPeridotReady(work.zone) || work.foe==$monster[none] || work.foe.boss || !work.foe.copyable
        || work.companion!=my_familiar() || work.companion_equipment!=equipped_item($slot[familiar])
        || !(get_location_monsters(work.zone) contains work.foe) || smmIRPaidRemaining()<1
        || my_hp()<my_maxhp()/3 || my_mp()<30 || get_property("noncombatForcers")!="") return false;
    string choice=get_property("choiceAdventure1557"); int autoattack=get_auto_attack(); int turns=smmIRTurns();
    string page; boolean selected;
    try {
        set_property("choiceAdventure1557",0); smmIRSetAutoAttack(0);
        set_location(work.zone);
        // A direct, exact zone entry bypasses the legacy wandering redirect.
        page=smmIRVisit("adventure.php?snarfblat="+work.zone.to_int());
        if (handling_choice() && last_choice()==1557 && smmIRPeridotOffered(page,work.foe)) {
            selected=true; page=run_choice(1,"bandersnatch="+work.foe.to_int());
        }
        if (current_round()>0) page=run_combat();
    } finally {
        try {
            if (handling_choice() && last_choice()==1557) run_choice(2); // I choose peace
        } finally {
            set_property("choiceAdventure1557",choice); smmIRSetAutoAttack(autoattack);
        }
    }
    return selected && isWinPage(page) && last_monster()==work.foe && smmIRPeridotUsed(work.zone,get_property("_perilLocations"))
        && smmIRTurns()-turns<=1 && current_round()==0 && !in_multi_fight() && !handling_choice() && have_effect($effect[Beaten Up])<1;
}
