import <smmUtils.ash>
import <smmForcedNcValues.ash>

record SmmMobiusValue {
    int before;
    int after;
    int horizon;
    float net;
    int measured;
    string evidence;
    string context;
    item product;
    int quantity;
    effect buff;
    int duration;
    int meat;
    int adventures;
    int remember;
};

string smmMobiusPick(string [int] offered,SmmMobiusValue [string] values,int paradox,int horizon,string context,int now,int age) {
    string best; float net;
    int [string] counts;
    foreach option, label in offered counts[label]+=1;
    foreach option, label in offered {
        if (!(values contains label) || counts[label]!=1) continue;
        SmmMobiusValue row=values[label];
        if (row.before!=paradox || row.horizon!=horizon || row.context!=context || context=="" || row.after<0
            || row.quantity<0 || row.duration<0 || row.remember<0 || row.meat<0 || row.adventures<0 || row.net<=net || row.net>1000000000.0
            || (row.quantity>0 && row.product==$item[none]) || (row.duration>0 && row.buff==$effect[none])
            || !smmForcedNcFresh(row.measured,now,age,row.evidence)) continue;
        best=label; net=row.net;
    }
    return best;
}

string smmMobiusOfferKey(string [int] offered) {
    boolean [string] labels;
    foreach option, label in offered labels[label]=true;
    string packed;
    foreach label in labels packed+=(packed=="" ? "" : ";")+url_encode(label);
    return packed;
}

string smmMobiusContext() {
    return my_path().to_int()+"|"+get_property("stockCertificateTurns")+"|"+get_property("tryToRememberCharges")
        +"|"+get_property("_timeCopsFoughtToday")+"|"+smmMobiusOfferKey(available_choice_options());
}

boolean smmMobiusHandle() {
    if (my_id()<1 || !handling_choice() || last_choice()!=1562 || current_round()>0) return false;
    string [int] options=available_choice_options();
    int skip; int neutral;
    foreach option, label in options if (label=="I'm not messing with the timeline!") { skip=option; neutral+=1; }
    if (skip<1 || neutral!=1) abort("Möbius: no unique recognized neutral timeline choice; inspect the offered labels before continuing.");
    string epoch=smmRPEpoch();
    int paradox=my_paradoxicity(); int turns=total_turns_played(); int adv=my_adventures(); int meat=my_meat();
    SmmMobiusValue [string] values;
    string file=get_property("smm.IR.mobiusValuesFile");
    if (file!="") file_to_map(file,values);
    int age=get_property("smm.IR.mobiusMaxAgeDays")=="" ? 30 : max(1,get_property("smm.IR.mobiusMaxAgeDays").to_int());
    string label=smmMobiusPick(options,values,paradox,adv,smmMobiusContext(),now_to_int()/1000,age);
    int chosen=skip;
    if (label!="") foreach option, text in options if (text==label) chosen=option;
    SmmMobiusValue row=values[label];
    int product=item_amount(row.product); int duration=have_effect(row.buff); int remember=get_property("tryToRememberCharges").to_int();
    run_choice(chosen);
    if (epoch!=smmRPEpoch() || handling_choice() || current_round()>0 || total_turns_played()!=turns) abort("Möbius: choice did not finish as a free noncombat in the same game day.");
    if (label=="") {
        if (my_paradoxicity()!=paradox || my_meat()!=meat || my_adventures()!=adv) abort("Möbius: neutral choice changed a modeled resource.");
        print("Möbius: kept the timeline unchanged; no fresh positive full-chain comparison was available.","blue");
    } else {
        if (my_paradoxicity()!=row.after || my_meat()-meat!=row.meat || my_adventures()-adv!=row.adventures
            || get_property("tryToRememberCharges").to_int()-remember!=row.remember
            || (row.quantity>0 && item_amount(row.product)-product!=row.quantity)
            || (row.duration>0 && have_effect(row.buff)-duration!=row.duration)) abort("Möbius: immediate reward or future timeline state did not match the evidenced choice; remeasure before continuing.");
        print("Möbius: confirmed '"+label+"', Paradoxicity "+paradox+" → "+row.after+". Forecast value is not realized income.","blue");
    }
    return true;
}
