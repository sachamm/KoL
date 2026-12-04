import <smmDailyLegacy.ash>

string smmDailyRealmProblem(boolean commandOK,item target,int before,int after,boolean finished) {
    if (!commandOK) return "required realm command failed";
    if (target==$item[none]) return "realm did not identify its intended reward";
    if (after<=before) return "realm did not produce a new "+target;
    if (!finished) return "realm reward arrived but the run did not confirm completion";
    return "";
}

void smmDNRealmFinish(string name,string problem) {
    dailyGrindEnd(name,problem=="");
    if (problem!="") {
        if (smmDTaskProblem=="") smmDTaskProblem=problem;
        print("smmDaily: "+name+" remains incomplete: "+problem,"orange");
    }
}

string smmDNFantasyRealmReady() {
    if (get_property("_fantasyRealmDone").to_boolean()) return "FantasyRealm was already finished; no new run required";
    return smmDLControls("fantasyRealm");
}

void smmDNFantasyRealm() {
    int [item] before=smmTargetHoldings();
    dailyGrindBegin("fantasyRealm");
    boolean ok=smmDCommand("fr best");
    item target=get_property("_smm.frTarget").to_item();
    int [item] after=smmTargetHoldings();
    string problem=smmDailyRealmProblem(ok,target,before[target],after[target],get_property("_fantasyRealmDone").to_boolean());
    if (problem=="" && !cli_execute("dc top10 "+target)) print("FantasyRealm reward confirmed; Display Case placement did not complete, leaving the owned reward for the collection route.","orange");
    // The reward and fr's own completed route are evidence. Never manufacture
    // _fantasyRealmDone merely because the delegated command returned.
    smmDNRealmFinish("fantasyRealm",problem);
}

void smmDNPirateRealm() {
    item target=$item[Red Roger's reliquary];
    int [item] before=smmTargetHoldings();
    dailyGrindBegin("pirateRealm");
    boolean ok=smmDCommand("pr short");
    int [item] after=smmTargetHoldings();
    smmDNRealmFinish("pirateRealm",smmDailyRealmProblem(ok,target,before[target],after[target],true));
}

void smmDNDailyDungeon() {
    item target=$item[fat loot token];
    int [item] before=smmTargetHoldings();
    dailyGrindBegin("dailyDungeon");
    grindDailyDungeon();
    int [item] after=smmTargetHoldings();
    smmDNRealmFinish("dailyDungeon",smmDailyRealmProblem(true,target,before[target],after[target],get_property("dailyDungeonDone").to_boolean()));
}

string smmDNGingerbreadReady() {
    if (my_id()<1) return "no active character for Gingerbread City";
    if (effectiveGingerbreadCityTurns()>=20) return "Gingerbread item route is already complete";
    int [int,string] leaderboard=gingerbreadLeaderboard();
    if (leaderboard.rank1Amount()<=3000) return "sprinkles leaderboard may be winnable; manual gbc win policy applies";
    return smmDLControls("gingerbread");
}

string smmDailyGingerbreadProblem(boolean commandOK,int turns) {
    if (!commandOK) return "required Gingerbread command failed";
    return turns>=20 ? "" : "Gingerbread item route stopped before its 20-encounter endpoint";
}

void smmDNGingerbread() {
    dailyGrindBegin("gingerbread");
    boolean ok=smmDCommand("gbc items");
    smmDNRealmFinish("gingerbread",smmDailyGingerbreadProblem(ok,effectiveGingerbreadCityTurns()));
}

string smmDailyPartyProblem(boolean prepared,boolean ran,int before,int after,string blocked,boolean clean) {
    if (!prepared || !ran) return "required Neverending Party command failed";
    if (!clean) return "Neverending Party left an unfinished encounter or defeat";
    if (after<before || after>10) return "Neverending Party counter changed unexpectedly";
    if (after==10) return "";
    if (blocked!="") return "Neverending Party stopped: "+blocked;
    return "Neverending Party returned with "+(10-after)+" free encounters still unconfirmed";
}

void smmDNNep() {
    int before=get_property("_neverendingPartyFreeTurns").to_int();
    boolean prepared=smmDCommand("nep prep");
    boolean ran=prepared && smmDCommand("nep party");
    string problem=smmDailyPartyProblem(prepared,ran,before,get_property("_neverendingPartyFreeTurns").to_int(),
        get_property("_smm.nep.blocked"),current_round()==0 && !handling_choice() && have_effect($effect[Beaten Up])<1);
    if (problem!="") smmDTaskProblem=problem;
}
