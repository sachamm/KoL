import <smmDailyTasks.ash>
int checks; int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 check(smmDailyOwnedCraftMethod("Cooking",1,0,0,0,false,0),"a free ordinary recipe remains available to the daily interpreter");
 check(!smmDailyOwnedCraftMethod("Cooking",1,1,10,10,true,10),"a paid native turn cannot masquerade as free owned-input crafting");
 check(smmDailyOwnedCraftMethod("Meatpasting",1,0,0,0,true,0) && !smmDailyOwnedCraftMethod("Meatpasting",1,0,0,0,false,0),"only Knoll access removes the implicit paste requirement");
 check(smmDailyOwnedCraftMethod("Nash Crosby's Still",2,0,0,0,false,2) && !smmDailyOwnedCraftMethod("Nash Crosby's Still",3,0,0,0,false,2),"the known free still method is bounded by its remaining uses");
 check(!smmDailyOwnedCraftMethod("Jewelry-making pliers",1,0,10,10,true,10),"unmodeled native fees remain outside a free recipe authorization");
 check(smmDailyOwnedCraftMethod("Cooking (fancy) (Advanced Saucecrafting)",1,0,1,0,false,0) && !smmDailyOwnedCraftMethod("Cooking (fancy) (Advanced Saucecrafting)",1,0,0,0,false,0),"native skill suffixes retain the fancy crafting capacity check");
 check(!smmSpendLibraryCraft(1,$item[meat paste]),"a logged-out interpreter cannot authorize daily crafting");
 check(smmDailyEndpointProblem("Spacegate",20,0,0,true,true)=="","observed zero energy completes a full Spacegate block");
 check(smmDailyEndpointProblem("Spacegate",20,1,0,true,true)!="","an early return with energy left remains incomplete");
 check(smmDailyEndpointProblem("Spacegate",2,3,0,true,true)!="" && smmDailyEndpointProblem("Spacegate",20,-1,0,true,true)!="","regressing and unknown battery readings cannot confirm completion");
 check(smmDailyEndpointProblem("Beer lenses",1,3,3,false,true)=="","the native third beer-lens drop confirms its endpoint");
 check(smmDailyEndpointProblem("Beer lenses",1,1,3,false,true)!="" && smmDailyEndpointProblem("Beer lenses",1,4,3,false,true)!="","an unchanged or impossible lens count is not success");
 check(smmDailyEndpointProblem("Beer lenses",2,1,3,false,true)!="","a reset native daily counter invalidates the observation");
 check(smmDailyEndpointProblem("Drip",0,0,0,true,false)!="","an empty resource pool does not excuse an unfinished encounter");
 check(smmDNDolphinReady()!="","logged-out dolphin readiness cannot look up a price or launch a retrieval");
 check(smmDailyPartyProblem(true,true,2,10,"",true)=="","Party completion requires the observed tenth free encounter");
 check(smmDailyPartyProblem(false,true,2,10,"",true)!="" && smmDailyPartyProblem(true,false,2,10,"",true)!="","failed prep or party commands cannot be hidden by native counters");
 check(smmDailyPartyProblem(true,true,2,6,"",true)!="" && smmDailyPartyProblem(true,true,2,6,"closed",true).contains_text("closed"),"early Party returns stay incomplete with the actual blocked reason");
 check(smmDailyPartyProblem(true,true,2,10,"",false)!="" && smmDailyPartyProblem(true,true,5,4,"",true)!="","unfinished combat and a regressing counter never confirm the task");
 item current=$item[model train set]; item taker=$item[TakerSpace letter of Marque];
 SmmWorkshedValue [item] values; boolean [item] owned;
 values[current]=new SmmWorkshedValue(100,1000,1000,"measured train chain","fixture");
 values[taker]=new SmmWorkshedValue(100,1500,1000,"measured supply conversions","fixture"); owned[taker]=true;
 check(smmWorkshedPick(current,values,owned,100,"fixture",1100,1000)==taker,"TakerSpace can beat the train under a common evidenced horizon and context");
 values[taker].net=1000;
 check(smmWorkshedPick(current,values,owned,100,"fixture",1100,1000)==current,"ties preserve the installed workshed and change charge");
 values[taker].net=1500; values[taker].evidence="";
 check(smmWorkshedPick(current,values,owned,100,"fixture",1100,1000)==current,"unlabeled values do not justify a workshed change");
 values[taker].evidence="fixture"; owned[taker]=false;
 check(smmWorkshedPick(current,values,owned,100,"fixture",1100,1000)==current,"a lucrative unowned installation is not acquired implicitly");
 owned[taker]=true;
 check(smmWorkshedPick(current,values,owned,101,"fixture",1100,1000)==$item[none],"a different remaining horizon requires a new baseline");
 check(smmWorkshedPick(current,values,owned,100,"changed",1100,1000)==$item[none],"changed supplies or train state invalidate the comparison");
 check(smmWorkshedPick(current,values,owned,100,"fixture",900,1000)==$item[none] && smmWorkshedPick(current,values,owned,100,"fixture",3000,1000)==$item[none],"future and stale measurements cannot authorize a switch");
    item target=$item[Red Roger's reliquary];
    check(smmDailyRealmProblem(true,target,3,4,true)=="","one new reward and a confirmed finish satisfy the postcondition");
    check(smmDailyRealmProblem(true,target,3,3,true)!="","old owned rewards cannot confirm a new voyage");
    check(smmDailyRealmProblem(true,target,3,2,true)!="","consumption or stock movement cannot manufacture a reward");
    check(smmDailyRealmProblem(false,target,3,4,true)!="","a failed command retains an incomplete outcome even with partial gains");
    check(smmDailyRealmProblem(true,$item[none],0,1,true)!="","a missing intended target cannot silently mark a realm done");
    check(smmDailyRealmProblem(true,target,3,4,false)!="","an unconfirmed route endpoint remains incomplete after a partial reward");
    check(smmDailyGingerbreadProblem(true,20)=="" && smmDailyGingerbreadProblem(true,19)!="","the native Gingerbread endpoint is verified rather than inferred from a command return");
    check(smmDailyGingerbreadProblem(false,20)!="","a failed Gingerbread command cannot pass on counter state alone");
    check(smmDNGingerbreadReady()!="","logged-out planning refuses Gingerbread before requesting its leaderboard");
    smmDTestMode=true;
    foreach i, task in smmDTasks if (($strings[fantasyRealm,pirateRealm,dailyDungeon,gingerbread,bounty,champagne,science,beerLens,ghostCostume,spacegate,drip,dolphin]) contains task.id)
        check(task.do_fn!="" && task.legacy_fn!="","new realm outcomes and the explicit legacy mode are both wired: "+task.id);
    if (failures==0) print("PASS smmDailyRealmsTest: "+checks+" checks");
    else print("FAILED smmDailyRealmsTest: "+failures+" of "+checks);
}
