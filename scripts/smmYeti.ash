import <smmUtils.ash>

int smmYetiCost(string mode) { return mode=="adventures" ? 400 : mode=="effect" ? 225 : 0; }
boolean smmYetiAffordable(int xp,int reserve,string mode) {
    int cost=smmYetiCost(mode);
    return cost>0 && xp>=cost && xp-cost>=max(400,reserve);
}

int smmYetiOption(string page,string mode) {
    string label=mode=="adventures" ? "Make my next drink impossibly cold!" : mode=="effect" ? "Can you make me look cool while I drink something?" : "";
    if (label=="" || page.contains_text("He's busy with")) return 0;
    matcher forms=create_matcher("(?is)<form\\b[^>]*>(.*?)</form>",page);
    int selected;
    while (forms.find()) {
        string form=forms.group(1);
        if (!form.contains_text(label) || !form.contains_text("Costs "+smmYetiCost(mode)+" familiar experience")) continue;
        matcher choice=create_matcher("(?i)name=[\"']?whichchoice[\"']?\\s+value=[\"']?1560(?=[\"'\\s>])",form);
        matcher option=create_matcher("(?i)name=[\"']?option[\"']?\\s+value=[\"']?(\\d+)(?=[\"'\\s>])",form);
        if (!choice.find() || !option.find() || selected!=0) return 0;
        selected=option.group(1).to_int();
    }
    return selected;
}

boolean smmYetiPrepare(string mode) {
    familiar yeti=$familiar[Cooler Yeti];
    int reserve=max(400,get_property("smm.IR.yetiXpReserve")=="" ? 400 : get_property("smm.IR.yetiXpReserve").to_int());
    if (my_id()<1 || get_property("smm.IR.yeti")=="false" || !have_familiar(yeti)
        || current_round()>0 || handling_choice() || get_property("coolerYetiMode")!=""
        || (mode=="adventures" && get_property("_coolerYetiAdventures").to_boolean())
        || !smmYetiAffordable(yeti.experience,reserve,mode)
        || smmRPSpendable("yeti.xp",smmRPOwner(),smmRPLiveResources(),smmRPReservations())<smmYetiCost(mode)) return false;
    familiar previous=my_familiar(); item previousGear=equipped_item($slot[familiar]);
    string script=get_property("familiarScript");
    int turns=total_turns_played(); int adv=my_adventures(); int meat=my_meat(); int xp=yeti.experience;
    boolean prepared;
    try {
        set_property("familiarScript","");
        if (use_familiar(yeti)) {
            string page=visit_url("main.php?talktoyeti=1");
            int option=smmYetiOption(page,mode);
            if (handling_choice() && last_choice()==1560 && option>0
                && smmRPSpendable("yeti.xp",smmRPOwner(),smmRPLiveResources(),smmRPReservations())>=smmYetiCost(mode)) {
                run_choice(option);
                visit_url("familiar.php"); // refresh the XP spent, not just the mode flag
                prepared=get_property("coolerYetiMode")==mode && yeti.experience==xp-smmYetiCost(mode)
                    && (mode!="adventures" || get_property("_coolerYetiAdventures").to_boolean());
            }
        }
    } finally {
        try {
            if (handling_choice() && last_choice()==1560) run_choice(1);
            if (current_round()==0 && !handling_choice()) {
                if (!use_familiar(previous) || equipped_item($slot[familiar])!=previousGear)
                    abort("Cooler Yeti: could not restore the previous familiar and gear.");
            }
        } finally { set_property("familiarScript",script); }
    }
    if (total_turns_played()!=turns || my_adventures()!=adv || my_meat()!=meat || current_round()>0 || handling_choice())
        abort("Cooler Yeti: unexpected resource change or unfinished encounter.");
    if (!prepared && yeti.experience!=xp) abort("Cooler Yeti: XP was spent without the expected preparation receipt.");
    return prepared;
}
