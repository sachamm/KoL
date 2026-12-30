import <smmIotmRouteCore.ash>
import <smmIotmBaseball.ash>
float smmIRPeridotMagnitude(float n) { return n<0 ? -n : n; }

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
    return my_id()>0 && item_amount($item[Peridot of Peril])+smmWornAmount($item[Peridot of Peril])>0 && can_equip($item[Peridot of Peril]) && my_inebriety()<=inebriety_limit()
        && have_effect($effect[Lucky!])<1 && smmIRPeridotZone(zone)
        && !smmIRPeridotUsed(zone,get_property("_perilLocations")) && can_adventure(zone);
}

boolean smmIRPeridotSafe(float [string] before,float [string] after) {
    foreach name in $strings[Monster Level,Combat Rate,Familiar Weight]
        if (smmIRPeridotMagnitude(before[name]-after[name])>0.0001) return false;
    foreach name in $strings[Maximum HP,Maximum HP Percent,Maximum MP,Maximum MP Percent,Muscle,Muscle Percent,Mysticality,Mysticality Percent,Moxie,Moxie Percent,Weapon Damage,Weapon Damage Percent,Spell Damage,Spell Damage Percent,Damage Absorption,Damage Reduction,Hot Resistance,Cold Resistance,Stench Resistance,Sleaze Resistance,Spooky Resistance]
        if (after[name]+0.0001<before[name]) return false;
    return true;
}

float [string] smmIRSafetyModifiers(string source) {
    float [string] result;
    string [int] names=split_string("Monster Level|Combat Rate|Familiar Weight|Maximum HP|Maximum HP Percent|Maximum MP|Maximum MP Percent|Muscle|Muscle Percent|Mysticality|Mysticality Percent|Moxie|Moxie Percent|Weapon Damage|Weapon Damage Percent|Spell Damage|Spell Damage Percent|Damage Absorption|Damage Reduction|Hot Resistance|Cold Resistance|Stench Resistance|Sleaze Resistance|Spooky Resistance","\\|");
    foreach i, name in names result[name]=source=="" ? numeric_modifier(name) : numeric_modifier(source,name);
    return result;
}

string smmIRPeridotQuote(slot at) {
    if (my_id()<1 || !(at==$slot[acc1] || at==$slot[acc2] || at==$slot[acc3])) return "";
    item previous=equipped_item(at);
    float [string] before=smmIRSafetyModifiers("");
    // Native Speculation calculates the full prospective outfit locally,
    // including set bonuses. It neither equips nor acquires anything.
    if (!cli_execute("speculate equip "+at+" Peridot of Peril; quiet")) return "";
    float [string] after=smmIRSafetyModifiers("_spec");
    if (!smmIRPeridotSafe(before,after)) return "";
    return at+"|"+previous.to_int()+"|"+numeric_modifier("_spec","Item Drop")+"|"+numeric_modifier("_spec","Meat Drop");
}

float smmIRPeridotSwapValue(monster foe,SmmIRWork work,float items,float meat) {
    monster loot=foe;
    monster sword=to_monster(get_property("swordOfSWordsMonster"));
    if (work.companion==$familiar[Sword of S Words] && sword!=$monster[none] && foe.copyable && !foe.boss && get_property("_swordOfSWordsKills").to_int()<100) loot=sword;
    return smmIRCombatValue(foe,work)+smmIRLoot(loot,items,false)-smmIRLoot(loot,item_drop_modifier(),false)
        +meat_drop(foe)*(meat-meat_drop_modifier())/100.0;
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
    if (my_id()<1 || item_amount($item[Peridot of Peril])+smmWornAmount($item[Peridot of Peril])<1 || smmIRPaidRemaining()<1
        || my_inebriety()>inebriety_limit() || !smmDailyHpHealthy(my_hp(),my_maxhp()) || my_mp()<30
        || get_property("noncombatForcers")!="") return;
    string [int] outfits;
    if (smmWornAmount($item[Peridot of Peril])>0) outfits[0]="";
    else foreach at in $slots[acc1,acc2,acc3] {
        string quote=smmIRPeridotQuote(at);
        if (quote!="") outfits[count(outfits)]=quote;
    }
    foreach zone, ignored in smmIRZones if (smmIRPeridotReady(zone)) {
        float [monster] rates=appearance_rates(zone);
        foreach i, foe in get_monsters(zone) {
            if (foe==$monster[none] || foe.boss || !foe.copyable || rates[foe]<=0) continue;
            SmmIRWork work; work.kind="peridot.target"; work.zone=zone; work.foe=foe; work.allowed_turns=1;
            work.companion=my_familiar(); work.companion_equipment=equipped_item($slot[familiar]);
            float best=-1000000000000.0;
            foreach o, quote in outfits {
                string [int] fields=quote.split_string("\\|");
                float value=quote=="" ? smmIRCombatValue(foe,work) : smmIRPeridotSwapValue(foe,work,fields[2].to_float(),fields[3].to_float());
                if (value>best) { best=value; work.parameters=quote; }
            }
            if (count(outfits)==0) continue;
            work.why="Select "+foe+" in "+zone+" using the best safe owned Peridot outfit. Native speculation accounts for the displaced accessory and set bonuses; changes to combat rate, familiar weight or ML and defensive downgrades are excluded. Charge one paid turn and combat cost. Only the offered target confirms success.";
            work.expect="A confirmed win against "+foe+", the zone in _perilLocations, and no more than one paid turn. No Foresee Peril buff is consumed.";
            smmIRAdd("2025-05.peridot."+zone.to_int()+"."+foe.to_int(),"Peridot: "+foe+" in "+zone,work,
                best,smmIRTurnValue()+max(0,smmIRSetting("combatCost",50)),"route.peridot."+zone.to_int(),1);
        }
    }
}

// An ordinary choice KoLmafia has a decision for. The worker's own choices
// (1557 Peridot, 1562 Mobius ring) are never automated this way.
boolean smmIRChoiceConfigured(int choice, string setting) {
    return choice>0 && choice!=1557 && choice!=1562 && setting!="" && setting!="0";
}

boolean smmIRPeridotDispatch(SmmIRWork work) {
    if (work.kind!="peridot.target" || work.allowed_turns!=1 || work.batch!=0 || current_round()>0 || handling_choice()
        || !smmIRPeridotReady(work.zone) || work.foe==$monster[none] || work.foe.boss || !work.foe.copyable
        || work.companion!=my_familiar() || work.companion_equipment!=equipped_item($slot[familiar])
        || !(get_location_monsters(work.zone) contains work.foe) || smmIRPaidRemaining()<1
        || !smmDailyHpHealthy(my_hp(),my_maxhp()) || my_mp()<30 || get_property("noncombatForcers")!="") return false;
    if (work.parameters!="") {
        string [int] fields=work.parameters.split_string("\\|");
        if (count(fields)!=4) return false;
        slot at=fields[0].to_slot();
        if (smmIRPeridotQuote(at)!=work.parameters || !equip(at,$item[Peridot of Peril])) return false;
        if (smmIRPeridotMagnitude(item_drop_modifier()-fields[2].to_float())>0.001 || smmIRPeridotMagnitude(meat_drop_modifier()-fields[3].to_float())>0.001) return false;
    }
    if (smmWornAmount($item[Peridot of Peril])<1 || !can_adventure(work.zone)) return false;
    item [slot] baseballBaseAcc=smmIRBaseballSaveAcc();
    smmIRBaseballPrepare(work);
    string choice=get_property("choiceAdventure1557"); int autoattack=get_auto_attack(); int turns=smmIRTurns();
    string mobius=get_property("choiceAdventure1562");
    string page; boolean selected;
    try {
        set_property("choiceAdventure1557",0); set_property("choiceAdventure1562",0); smmIRSetAutoAttack(0);
        set_location(work.zone);
        // A direct, exact zone entry bypasses the legacy wandering redirect.
        page=smmIRVisit("adventure.php?snarfblat="+work.zone.to_int());
        if (handling_choice() && last_choice()==1562 && smmMobiusHandle()) page=smmIRVisit("adventure.php?snarfblat="+work.zone.to_int());
        if (handling_choice() && last_choice()==1562) smmMobiusHandle();
        if (handling_choice() && last_choice()==1557 && smmIRPeridotOffered(page,work.foe)) {
            selected=true; page=run_choice(1,"bandersnatch="+work.foe.to_int());
        }
        if (current_round()>0) page=run_combat();
    } finally {
        try {
            if (handling_choice() && last_choice()==1557) run_choice(2); // I choose peace
            // The raw zone entry can also land on an ordinary choice noncombat,
            // which nothing above resolves. Take the option KoLmafia is set to
            // take, as adv1 would. An unconfigured choice stays open: the route
            // stops on it and restores the saved outfit once it is resolved.
            if (handling_choice() && smmIRChoiceConfigured(last_choice(),get_property("choiceAdventure"+last_choice()))) {
                run_choice(-1);
                if (current_round()>0) run_combat();
            }
        } finally {
            set_property("choiceAdventure1557",choice); set_property("choiceAdventure1562",mobius); smmIRSetAutoAttack(autoattack);
            smmIRBaseballRestoreAcc(baseballBaseAcc);
        }
    }
    return selected && isWinPage(page) && last_monster()==work.foe && smmIRPeridotUsed(work.zone,get_property("_perilLocations"))
        && smmIRTurns()-turns<=1 && current_round()==0 && !in_multi_fight() && !handling_choice() && have_effect($effect[Beaten Up])<1;
}
