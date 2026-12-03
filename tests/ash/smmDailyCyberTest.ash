import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks++; if (!ok) { failures++; print("FAIL: "+why); } }
SmmDCyberState ready() {
	SmmDCyberState state;
	state.access=true; state.overclock=true; state.tanktop=true;
	state.torso=true; state.wearable=true; state.aftercore=true; state.sober=true;
	return state;
}
void main() {
	SmmDCyberState state=ready();
	check(smmDCyberBlock(state)=="","known access and an owned combat setup permit the free-fight task");
	state.access=false; check(smmDCyberBlock(state)!="","an unconsumed keycode or absent access does not open the zone");
	state=ready(); state.overclock=false; check(smmDCyberBlock(state)!="","owning the realm without OVERCLOCK cannot authorize paid fights");
	state=ready(); state.tanktop=false; check(smmDCyberBlock(state)!="","the recovery shirt must be owned");
	state=ready(); state.torso=false; check(smmDCyberBlock(state)!="","Torso Awareness is required");
	state=ready(); state.wearable=false; check(smmDCyberBlock(state)!="","unwearable gear is rejected before adventuring");
	state=ready(); state.aftercore=false; check(smmDCyberBlock(state)!="","this worker does not change an ascension route");
	state=ready(); state.sober=false; check(smmDCyberBlock(state)!="","overdrunk entry is refused");
	state=ready(); state.monsterLevel=100; check(smmDCyberBlock(state)!="","extra monster HP is not assumed safe for rock combat");
	state=ready(); state.freeUsed=10; check(smmDCyberBlock(state)!="","the eleventh fight is never scheduled");
	state=ready(); state.zoneTurns=19; check(smmDCyberBlock(state)!="","the end-of-zone reward is not mistaken for another free fight");
	state=ready(); state.zoneTurns=-1; check(smmDCyberBlock(state)!="","invalid counters are not treated as unused resources");
	check(smmDCyberProgress(0,0,1,1,0)=="","a confirmed free combat advances both native counters once");
	check(smmDCyberProgress(9,9,9,10,0)=="","the halfway choice consumes no free-fight charge");
	check(smmDCyberProgress(9,10,10,11,0)=="","the final free fight follows the halfway choice");
	check(smmDCyberProgress(0,0,1,1,1)!="","any observed paid turn stops the worker");
	check(smmDCyberProgress(0,0,0,0,0)!="","an error page cannot produce a successful iteration");
	check(smmDCyberProgress(0,0,0,1,0)!="","a normal-zone transition without a free result is not success");
	check(smmDCyberProgress(0,0,2,1,0)!="","a double-counted fight is rejected");
	check(smmDCyberProgress(10,11,10,12,0)!="","an exhausted OVERCLOCK quota cannot authorize a transition");
	check(smmDCyberProgress(2,2,1,3,0)!="","a reset daily counter cannot continue the old route");
	check(smmDCyberProgress(0,-1,1,0,0)!="","invalid before-state is rejected");
	string macro=smmDCyberMacro();
	check(macro.contains_text("monsterid 2459") && macro.contains_text("monsterid 2474") && macro.contains_text("skill 7542"),"construct combat uses the actual zero-RAM cyber skill");
	check(macro.contains_text("abort pastround 25") && macro.contains_text("abort hppercentbelow 50"),"combat is bounded by rounds and health");
	check(!macro.contains_text("skill 7548") && !macro.contains_text("skill 7547"),"cyber combat does not spend scarce grenades or banishes");
	SmmDTask task=smmDTasks[smmDTaskIndex["cyber.free"]];
	check(task.phase==2 && task.do_fn=="smmDCyber" && !smmDSpendsTurns(task),"the new worker is registered in the free phase");
	check(smmDCyberReady()!="","a logged-out account is refused without a request");
	if (failures==0) print("PASS smmDailyCyberTest: "+checks+" checks");
	else print("FAILED smmDailyCyberTest: "+failures+" of "+checks);
}
