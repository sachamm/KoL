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
	check(macro.contains_text("abort pastround 25") && macro.contains_text("abort hppercentbelow 50&&hpbelow 200"),"combat is bounded by rounds and a capped health line");
	check(!macro.contains_text("skill 7548") && !macro.contains_text("skill 7547"),"cyber combat does not spend scarce grenades or banishes");

	// Monster Level: 23 December 2026's gear, the device at 11 and +20 of buffs
	item [slot] worn;
	int [slot] level;
	int [item] owned;
	worn[$slot[hat]]=$item[eldritch hat]; worn[$slot[weapon]]=$item[June cleaver]; worn[$slot[off-hand]]=$item[Kramco Sausage-o-Matic&trade;];
	worn[$slot[shirt]]=$item[Crimbuccaneer shirt]; worn[$slot[acc1]]=$item[&quot;I Voted!&quot; sticker]; worn[$slot[acc3]]=$item[ring of the Skeleton Lord];
	owned[$item[imposing pilgrim's hat]]=-20; owned[$item[security flashlight]]=-10;
	SmmDCyberGear plan=smmDCyberGearFrom(31,11,worn,level,owned,false);
	check(plan.monsterLevel==0 && plan.change[$slot[hat]]==$item[imposing pilgrim's hat],"the device and the pilgrim's hat cancel the leftover +20 buffs");
	check((plan.change contains $slot[off-hand]) && plan.change[$slot[off-hand]]==$item[none] && (plan.change contains $slot[acc1]) && count(plan.change)==3,"wanderer gear comes off, other slots stay, and no more is put on than needed");
	plan=smmDCyberGearFrom(41,11,worn,level,owned,false);
	check(plan.monsterLevel==0 && plan.change[$slot[off-hand]]==$item[security flashlight],"the off-hand is used when the hat is not enough");
	plan=smmDCyberGearFrom(41,11,worn,level,owned,true);
	check(plan.monsterLevel==10,"a two-handed weapon leaves no off-hand to use");
	state=ready(); state.monsterLevel=plan.monsterLevel; check(smmDCyberBlock(state).contains_text("+10"),"what can't be lowered still stops the task, with the amount");
	worn[$slot[weapon]]=$item[party whip]; level[$slot[weapon]]=15;
	clear(owned);
	plan=smmDCyberGearFrom(15,0,worn,level,owned,false);
	check(plan.monsterLevel==0 && plan.change[$slot[weapon]]==$item[none],"gear that raises Monster Level comes off");
	owned[$item[red badge]]=-25;
	plan=smmDCyberGearFrom(20,0,worn,level,owned,false);
	check(plan.monsterLevel==-20 && plan.change[$slot[acc2]]==$item[red badge] && !(plan.change contains $slot[acc3]),"an accessory goes in an empty slot");
	worn[$slot[acc3]]=$item[red badge]; level[$slot[acc3]]=-25; level[$slot[weapon]]=0;
	plan=smmDCyberGearFrom(5,0,worn,level,owned,false);
	check(plan.monsterLevel==5,"gear already worn is not counted twice");
	clear(worn); clear(level); clear(owned);
	worn[$slot[weapon]]=$item[party whip]; level[$slot[weapon]]=5; owned[$item[security flashlight]]=-10;
	check(smmDCyberGearFrom(15,0,worn,level,owned,true).monsterLevel==0,"taking a two-handed weapon off frees the off-hand");
	clear(worn); clear(level); clear(owned);
	worn[$slot[acc3]]=$item[ring of the Skeleton Lord]; level[$slot[acc3]]=-15; owned[$item[red badge]]=-25;
	plan=smmDCyberGearFrom(20,0,worn,level,owned,false);
	check(plan.monsterLevel==-5 && !(plan.change contains $slot[acc3]),"an accessory that already lowers Monster Level is kept");
	worn[$slot[acc1]]=$item[&quot;I Voted!&quot; sticker]; worn[$slot[acc2]]=$item[ring of the Skeleton Lord]; level[$slot[acc3]]=0;
	plan=smmDCyberGearFrom(20,0,worn,level,owned,false);
	check(plan.change[$slot[acc1]]==$item[red badge] && count(plan.change)==1,"a slot already emptied is used first");
	foreach i,it in kSmmDCyberLowML check(numeric_modifier(it,"Monster Level")<0 && (kSmmDCyberSlots contains it.to_slot()),it+" lowers Monster Level");
	check(smmDCyberWandered(true,$monster[sausage goblin],2,2,2,2,0),"a free wanderer is not an error");
	check(!smmDCyberWandered(true,$monster[sausage goblin],2,2,2,2,1),"a wanderer that cost a turn still stops the worker");
	check(!smmDCyberWandered(true,$monster[firewall],2,2,2,2,0) && !smmDCyberWandered(true,$monster[none],2,2,2,2,0),"a CyberRealm fight that moved no counter still stops the worker");
	check(!smmDCyberWandered(false,$monster[sausage goblin],2,2,2,2,0),"an older fight's monster does not excuse an attempt without a fight");
	SmmDTask task=smmDTasks[smmDTaskIndex["cyber.free"]];
	check(task.phase==2 && task.do_fn=="smmDCyber" && !smmDSpendsTurns(task),"the new worker is registered in the free phase");
	check(smmDCyberReady()!="","a logged-out account is refused without a request");

	// familiar-in-the-middle wrapper (#731): equip only into an empty familiar slot
	clear(worn); clear(level); clear(owned);
	plan=smmDCyberWithWrapper(smmDCyberGearFrom(0,0,worn,level,owned,false),worn,true);
	check((plan.change contains $slot[familiar]) && plan.change[$slot[familiar]]==$item[familiar-in-the-middle wrapper],
		"owned FITMW equips when the familiar slot is empty");
	plan=smmDCyberWithWrapper(smmDCyberGearFrom(0,0,worn,level,owned,false),worn,false);
	check(!(plan.change contains $slot[familiar]),
		"unowned FITMW leaves the familiar slot untouched");
	worn[$slot[familiar]]=$item[tiny stillsuit];
	plan=smmDCyberWithWrapper(smmDCyberGearFrom(0,0,worn,level,owned,false),worn,true);
	check(!(plan.change contains $slot[familiar]),
		"owned FITMW never displaces an equipped tiny stillsuit");
	worn[$slot[familiar]]=$item[familiar-in-the-middle wrapper];
	plan=smmDCyberWithWrapper(smmDCyberGearFrom(0,0,worn,level,owned,false),worn,true);
	check(!(plan.change contains $slot[familiar]),
		"already-equipped FITMW schedules no redundant change");
	worn[$slot[familiar]]=$item[party whip]; level[$slot[familiar]]=10;
	plan=smmDCyberWithWrapper(smmDCyberGearFrom(10,0,worn,level,owned,false),worn,true);
	check((plan.change contains $slot[familiar]) && plan.change[$slot[familiar]]==$item[familiar-in-the-middle wrapper],
		"owned FITMW fills a familiar slot emptied by removing +ML gear");

	if (failures==0) print("PASS smmDailyCyberTest: "+checks+" checks");
	else print("FAILED smmDailyCyberTest: "+failures+" of "+checks);
}
