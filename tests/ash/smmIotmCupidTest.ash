import <smmIotmRoute.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 familiar fam=$familiar[Levitating Potato];
 int id=fam.to_int();
 check(smmIRCupidFightsLeft(fam,id,0,"")==5,"a new sequence requires five fights");
 check(smmIRCupidFightsLeft(fam,id,4,"")==1,"an uninterrupted charged sequence only needs its last fight");
 check(smmIRCupidFightsLeft(fam,id+1,4,"")==5,"another familiar's charge is not transferable");
 check(smmIRCupidFightsLeft(fam,id,9,"")==1,"a stale high counter does not invent a zero-turn reward");
 check(smmIRCupidFightsLeft(fam,id,-1,"")==0,"invalid progress cannot create a candidate");
 check(smmIRCupidFightsLeft(fam,id,4,id.to_string())==0,"today's rewarded familiar cannot claim again");
 check(!smmIRCupidDone(fam,(id+10).to_string()),"substring IDs do not mark a different familiar done");
 check(smmIRCupidDone(fam,"1;"+id+";999;"),"native semicolon-separated rewarded IDs are recognized");
 check(smmIRCupidFightsLeft($familiar[none],0,0,"")==0,"no familiar cannot produce equipment");
 check(!smmIRCupidDone($familiar[none],";0;"),"empty fields do not invent a rewarded familiar");
 check(!smmIRCupidZone($location[none]) && !smmIRCupidZone($location[The Oasis]),"unknown and noncombat zones cannot promise one charge per paid turn");
 SmmIRWork work; work.kind="cupid.collect"; work.companion=fam; work.product=familiar_equipment(fam); work.option=5; work.allowed_turns=5;
 check(!smmIRCupidDispatch(work),"logged-out or unequipped plans stop before adventuring");
 smmIRGenerateCupid(); check(count(smmIRActions)==0,"missing bow ownership creates no farm candidates");
 check(smmIREnabler("cupid.collect"),"a completed sequence replans before another familiar can reuse its progress");
 if (failures==0) print("PASS smmIotmCupidTest: "+checks+" checks");
 else print("FAILED smmIotmCupidTest: "+failures+" of "+checks);
}
