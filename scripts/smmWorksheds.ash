import <smmUtils.ash>

record SmmWorkshedValue {
    int horizon;
    float net;
    int measured;
    string evidence;
    string context;
};

boolean smmWorkshedFresh(SmmWorkshedValue row,int horizon,string context,int now,int age) {
    return horizon>0 && row.horizon==horizon && row.context==context && context!="" && row.evidence!=""
        && row.measured>0 && row.measured<=now && age>0 && now-row.measured<=age;
}

item smmWorkshedPick(item current,SmmWorkshedValue [item] values,boolean [item] owned,int horizon,string context,int now,int age) {
    if (current==$item[none] || !(values contains current) || !smmWorkshedFresh(values[current],horizon,context,now,age)) return $item[none];
    item best=current;
    foreach it, row in values if (owned[it] && smmWorkshedFresh(row,horizon,context,now,age)
        && row.net>values[best].net) best=it;
    return best; // ties keep the installed workshed and its daily change
}

string smmWorkshedContext() {
    // Forecasts include the common Driving Observantly preparation when
    // leaving Asdon; its fuel and cash are booked before installation.
    return my_id()+":"+my_path().to_int()+":"+get_workshed().to_int()+":"+get_property("_workshedItemUsed")
        +":"+get_property("_takerSpaceSuppliesDelivered")+":"+get_property("takerSpaceSpice")+":"+get_property("takerSpaceRum")
        +":"+get_property("takerSpaceAnchor")+":"+get_property("takerSpaceMast")+":"+get_property("takerSpaceSilk")+":"+get_property("takerSpaceGold")
        +":"+get_property("trainsetPosition")+":"+get_property("trainsetConfiguration");
}

item smmWorkshedTarget(item fallback) {
    string file=get_property("smm.workshed.valuesFile");
    if (file=="") return fallback;
    if (my_id()<1 || get_property("_workshedItemUsed").to_boolean()) return $item[none];
    SmmWorkshedValue [item] values;
    if (!file_to_map(file,values)) return $item[none];
    boolean [item] owned;
    foreach it in $items[model train set,TakerSpace letter of Marque,Asdon Martin keyfob (on ring)]
        owned[it]=item_amount(it)+closet_amount(it)>0;
    int horizon=my_adventures();
    int days=get_property("smm.workshed.maxAgeDays")=="" ? 30 : min(365,max(1,get_property("smm.workshed.maxAgeDays").to_int()));
    return smmWorkshedPick(get_workshed(),values,owned,horizon,smmWorkshedContext(),now_to_int()/1000,days*86400);
}

string smmWorkshedReady() {
    if (get_property("_workshedItemUsed").to_boolean()) return "the workshed was already changed today";
    item fallback=get_workshed()==$item[Asdon Martin keyfob (on ring)] ? $item[model train set] : get_workshed();
    item target=smmWorkshedTarget(fallback);
    if (target==$item[none]) return "workshed values need a fresh evidenced baseline and matching horizon/context";
    if (target==get_workshed()) return "the installed workshed is preferred";
    if (item_amount(target)+closet_amount(target)<1) return "the preferred workshed is not owned in inventory/closet";
    if (get_workshed()==$item[TakerSpace letter of Marque] && !get_property("_takerSpaceSuppliesDelivered").to_boolean()) return "collect the TakerSpace delivery before replacing it";
    return "";
}

boolean smmWorkshedSwitch() {
    if (smmWorkshedReady()!="" || current_round()>0 || handling_choice()) return false;
    item target=smmWorkshedTarget(get_workshed()==$item[Asdon Martin keyfob (on ring)] ? $item[model train set] : get_workshed());
    if (get_workshed()==$item[Asdon Martin keyfob (on ring)]) {
        int duration=get_property("smm.dailyGrind.asdonTurns")=="" ? 600 : max(1,get_property("smm.dailyGrind.asdonTurns").to_int());
        if (!fueled_asdonmartin("observantly",duration) || have_effect($effect[Driving Observantly])<duration) return false;
    }
    if (smmWorkshedReady()!="" || smmWorkshedTarget(target)!=target) return false;
    if (item_amount(target)<1 && !take_closet(1,target)) return false;
    int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat();
    boolean installed=use(1,target);
    return installed && get_workshed()==target && get_property("_workshedItemUsed").to_boolean()
        && total_turns_played()==turns && my_adventures()==adventures && my_meat()==meat;
}
