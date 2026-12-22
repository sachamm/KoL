import <smmDailyLegacy.ash>

string smmDailyRealmProblem(boolean commandOK,item target,int before,int after,boolean finished) {
    if (!commandOK) return "required realm command failed";
    if (target==$item[none]) return "realm did not identify its intended reward";
    if (after<=before) return "realm did not produce a new "+target;
    if (!finished) return "realm reward arrived but the run did not confirm completion";
    return "";
}

// PirateRealm's third island is chosen from what the voyage offers (Red
// Roger's Fortress, the Temple or Signal Island), so a finished voyage can
// end without Red Roger's reliquary. On 2026-12-12 a full voyage to Signal
// Island stopped the day before garbo for that reason. A finished voyage is
// the task's postcondition; a missing reward is only reported.
string smmDailyPirateRealmProblem(boolean commandOK,boolean voyageDone) {
    if (!commandOK) return "required realm command failed";
    if (!voyageDone) return "PirateRealm voyage did not finish";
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
    string problem=smmDailyPirateRealmProblem(ok,get_property("_smm.PirateRealmDone").to_boolean());
    if (problem=="" && after[target]<=before[target])
        print("smmDaily: PirateRealm voyage finished (last island "+get_property("_lastPirateRealmIsland")+") without a new "+target+"; the reward depends on the island offered.","orange");
    smmDNRealmFinish("pirateRealm",problem);
}

void smmDNDailyDungeon() {
    item target=$item[fat loot token];
    int [item] before=smmTargetHoldings();
    dailyGrindBegin("dailyDungeon");
    grindDailyDungeon();
    int [item] after=smmTargetHoldings();
    smmDNRealmFinish("dailyDungeon",smmDailyRealmProblem(true,target,before[target],after[target],get_property("dailyDungeonDone").to_boolean()));
}

// The leader's sprinkles on the leaderboard page, or -1 when the page is not
// the leaderboard. On 2026-12-06 and -07 the visit landed on a fight that
// KoLmafia had not seen (current_round() was 0), and the assert in
// gingerbreadLeaderboard() aborted `smmdaily` while it printed the plan.
int smmDailyGingerbreadLeader(string page) {
    matcher row=create_matcher("<tr><td><b><a class=nounder href=showplayer.php\\?who=[0-9]+>(.+?)</a></b></td><td></td><td>([0-9,]+) sprinkles</td></tr>",page);
    if (!row.find()) return -1;
    return to_int(row.group(2));
}

boolean smmDailyGingerbreadShouldFetch(string cached, boolean readOnly, string active) {
    return cached == "" && !readOnly && active != "";
}

string smmDNGingerbreadReady() {
    if (my_id()<1) return "no active character for Gingerbread City";
    if (effectiveGingerbreadCityTurns()>=20) return "Gingerbread item route is already complete";
    // The leaderboard page cannot be read during a fight or choice, and its
    // assert crashed `smmdaily status` with a fight open (2026-12-05).
    if (current_round()>0 || handling_choice()) return "a fight or choice is open";
    // The leaderboard is read once a day and only by a run: `plan`, `status`
    // and `decisions` change nothing and send nothing to the server (#408 P2).
    string cached=smmDGet("_smm.daily.gbcLeader");
    if (cached=="" && !smmDailyGingerbreadShouldFetch(cached, smmDReadOnly, smmDGet("smm.daily.active"))) return smmDLControls("gingerbread");
    int leader=cached!="" ? cached.to_int() : smmDailyGingerbreadLeader(visit_url("place.php?whichplace=gingerbreadcity&action=gc_leaderboard",false));
    if (leader>=0 && cached=="") smmDSet("_smm.daily.gbcLeader",leader.to_string());
    if (leader<0) return "the Gingerbread leaderboard could not be read (a fight or choice may be open)";
    if (leader<=3000) return "sprinkles leaderboard may be winnable; manual gbc win policy applies";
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
    // A finished party quest closes the party until rollover: the lost free
    // fights cannot be recovered, so it is a warning, not an open task
    // (Sacha, 2026-12-05). smmDNNep prints it.
    if (blocked.starts_with("the quest is finished")) return "";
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
    else if (get_property("_smm.nep.blocked")!="") print("smmDaily: Neverending Party warning (the day can still finish): "+get_property("_smm.nep.blocked"),"orange");
}

string smmDailyEndpointProblem(string name,int before,int after,int endpoint,boolean decreasing,boolean clean) {
 if (!clean) return name+" left an unfinished encounter or defeat";
 if (before<0 || after<0 || (decreasing ? after>before : after<before)) return name+" counter changed unexpectedly";
 return after==endpoint ? "" : name+" returned before its observed endpoint ("+after+" versus "+endpoint+")";
}

// The June cleaver's Poetic Justice gives Beaten Up on purpose (choice 1467,
// option 3, +5 adventures). It can land as the last turn of any task, as it
// did after the science tentacle on 2026-12-04, so cure that one before
// reading Beaten Up as a lost fight.
boolean smmDNClean() {
 if (smmDDeliberateBeatenUp(smmDBeatenUpTurns(),smmDGet("lastEncounter"))) smmDCureBeatenUp();
 return current_round()==0 && !handling_choice() && smmDBeatenUpTurns()==0;
}

void smmDNBeerLens() {
 int before=get_property("_beerLensDrops").to_int();
 dailyGrindBegin("beerLens");
 grindBeerLens(smmDLMaxPerTurnCost());
 smmDNRealmFinish("beerLens",smmDailyEndpointProblem("Beer lenses",before,get_property("_beerLensDrops").to_int(),3,false,smmDNClean()));
}

void smmDNGhostCostume() {
 item target=$item[li'l ghost costume];
 int [item] before=smmTargetHoldings();
 dailyGrindBegin("ghostCostume");
 grindGhostCostume();
 int [item] after=smmTargetHoldings();
 smmDNRealmFinish("ghostCostume",smmDailyRealmProblem(true,target,before[target],after[target],get_property("_smm.GotGhostCostume").to_boolean() && smmDNClean()));
}

void smmDNSpacegate() {
 dailyGrindBegin("spacegate");
 int before=spacegateEnergy();
 string saved=get_property("choiceAdventure1251");
 try {
  set_property("choiceAdventure1251",6);
  grindSpacegate(gkSpacegateCoordinates);
 } finally { set_property("choiceAdventure1251",saved); }
 int after=spacegateEnergy();
 smmDNRealmFinish("spacegate",smmDailyEndpointProblem("Spacegate",before,after,0,true,smmDNClean()));
}

void smmDNDrip() {
 dailyGrindBegin("drip");
 // Preparation can add juice; compare the final endpoint, not an assumed
 // fixed number of ordinary adventures or a synthetic progress counter.
 grindDrip();
 int juice=get_property("drippyJuice").to_int();
 smmDNRealmFinish("drip",smmDailyEndpointProblem("Drip",juice,juice,0,true,smmDNClean()));
}

void smmDNChampagne() {
 smmDLChampagne();
 if (!smmDNClean() || !get_property("_garbageItemChanged").to_boolean() || get_property("garbageChampagneCharge").to_int()!=0)
  smmDTaskProblem="Champagne returned with bottle charges or its daily reset still unconfirmed";
}

void smmDNScience() {
 // The horror requires the skill; the science-tent tentacle is separate.
 boolean horror=have_skill($skill[Evoke Eldritch Horror]);
 try {
  if (horror) grindEldritchHorror(true);
  if (!smmDNClean()) { smmDTaskProblem="Science horror did not finish cleanly"; return; }
  if (horror && !get_property("_eldritchHorrorEvoked").to_boolean()) { smmDTaskProblem="Science did not confirm the horror summon"; return; }
  set_property(kSpikolodonNextCombatKey,false);
  grindEldritchTentacle(true);
  if (!smmDNClean() || (horror && !get_property("_eldritchHorrorEvoked").to_boolean()) || !get_property("_eldritchTentacleFought").to_boolean())
   smmDTaskProblem="Science returned without confirming all available daily fights";
 } finally { set_property(kSpikolodonNextCombatKey,false); }
}

void smmDNBounty() {
 if (get_property("_smm.BountyCheckDone").to_boolean()) return;
 if (!smmDCommand("bounty")) return;
 if (get_property("smm.dailyGrind.stopForBounty")=="true") {
  smmDStopRun="stopped after the bounty report by smm.dailyGrind.stopForBounty";
  return;
 }
 set_property("_smm.BountyCheckDone",true);
}

string smmDNDolphinReady() {
 if (my_id()<1) return "no active character for a dolphin retrieval";
 string reason=smmDLDolphinReady(); if (reason!="") return reason;
 if (get_property("smm.dailyGrind.dolphin")=="false") return "dolphin retrieval is disabled";
 item target=get_property("dolphinItem").to_item();
 if (target==$item[none]) return "the waiting dolphin item is unknown";
 boolean [item] wanted; wanted[target]=true;
 if (target.current_price()<kTurnValue && museumShortfall(wanted)==0) return "the waiting item does not justify its retrieval turn";
 return "";
}

void smmDNDolphin() {
 item target=get_property("dolphinItem").to_item();
 int [item] before=smmTargetHoldings();
 grindDolphinItem();
 int [item] after=smmTargetHoldings();
 string problem=smmDailyRealmProblem(true,target,before[target],after[target],get_property("dolphinItem")=="" && smmDNClean());
 if (problem!="") smmDTaskProblem=problem;
}
