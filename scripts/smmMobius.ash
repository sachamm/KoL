import <smmUtils.ash>
import <smmForcedNcValues.ash>
import <smmMeasure.ash>

record SmmMobiusValue {
    int before;
    int after; // -1: not recorded, so not checked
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
        if (row.before!=paradox || row.horizon!=horizon || row.context!=context || context=="" || row.after<-1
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

// The two options garbo has taken at almost every Möbius choice. Each is worth
// its own reward plus half of what the option it opens pays later (garbo's rule).
string smmMobiusPartner(string label) {
    return label=="Go back and take a 20-year-long nap" ? "Go back and set an alarm"
        : label=="Go back and set an alarm" ? "Go back and take a 20-year-long nap" : "";
}

// Rows for the offered options from recorded uses (smmMeasure), under the
// present state. A row in the values file for the same label wins. Paradoxicity
// is not in the session log, so `after` stays unrecorded.
void smmMobiusMeasured(SmmMobiusValue [string] values,string [int] offered,SmmMeasureUse [string] uses,int paradox,int horizon,string context,int now,int age) {
    foreach option, label in offered {
        string partner=smmMobiusPartner(label);
        if (partner=="" || values contains label) continue;
        SmmMeasureStats own=smmMeasureStatsFor(uses,"mobius",label,"",now,age,0);
        SmmMeasureStats later=smmMeasureStatsFor(uses,"mobius",partner,"",now,age,0);
        if (own.n<kSmmMeasureMinUses || later.n<kSmmMeasureMinUses || own.low+later.low/2<=0) continue;
        int [int] items; int [int] effects;
        // Only a reward every use shared can be checked after the choice; so
        // too for Meat ("turns,Meat"), and the choice is always free.
        string [int] paid=split_string(smmMeasureSame(uses,"mobius",label,now,age,"cost"),",");
        if (!smmMeasureAmounts(smmMeasureSame(uses,"mobius",label,now,age,"items"),items)
            || !smmMeasureAmounts(smmMeasureSame(uses,"mobius",label,now,age,"effects"),effects) || count(items)>1 || count(effects)>1
            || count(paid)!=2 || paid[0]!="0" || paid[1].to_int()<0) continue;
        SmmMobiusValue row;
        row.before=paradox; row.after=-1; row.horizon=horizon; row.context=context;
        row.net=own.mean+later.mean/2; row.measured=min(own.oldest,later.oldest); row.meat=paid[1].to_int();
        row.evidence="smmMeasure: "+own.n+" uses, and "+later.n+" of the option it opens";
        foreach id, quantity in items { row.product=id.to_item(); row.quantity=quantity; }
        foreach id, turns in effects { row.buff=id.to_effect(); row.duration=turns; }
        values[label]=row;
    }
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
    foreach label, row in values if (row.after<0) remove values[label]; // a hand-written row has to say where it leads
    int age=get_property("smm.IR.mobiusMaxAgeDays")=="" ? 30 : max(1,get_property("smm.IR.mobiusMaxAgeDays").to_int());
    int now=now_to_int()/1000; string context=smmMobiusContext();
    smmMobiusMeasured(values,options,smmMeasureLoad(),paradox,adv,context,now,age);
    smmPricegunFlush();
    string label=smmMobiusPick(options,values,paradox,adv,context,now,age);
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
        if ((row.after>=0 && my_paradoxicity()!=row.after) || my_meat()-meat!=row.meat || my_adventures()-adv!=row.adventures
            || get_property("tryToRememberCharges").to_int()-remember!=row.remember
            || (row.quantity>0 && item_amount(row.product)-product!=row.quantity)
            || (row.duration>0 && have_effect(row.buff)-duration!=row.duration)) abort("Möbius: immediate reward or future timeline state did not match the evidenced choice; remeasure before continuing.");
        print("Möbius: confirmed '"+label+"', Paradoxicity "+paradox+" → "+my_paradoxicity()+". Forecast value is not realized income.","blue");
    }
    return true;
}
