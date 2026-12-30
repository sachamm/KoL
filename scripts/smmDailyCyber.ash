import <smmUtils.ash>
import <smmDailyGate.ash>

record SmmDCyberState {
	boolean access;
	boolean overclock;
	boolean tanktop;
	boolean torso;
	boolean wearable;
	boolean aftercore;
	boolean sober;
	int freeUsed;
	int zoneTurns;
	int monsterLevel;
};

string smmDCyberBlock(SmmDCyberState state) {
	if (!state.access) return "CyberRealm access is not active";
	if (!state.aftercore || !state.sober) return "requires sober aftercore";
	if (!state.overclock) return "OVERCLOCK(10) is not learned";
	if (!state.tanktop || !state.torso || !state.wearable) return "requires an owned, wearable zero-trust tanktop and Torso Awareness";
	if (state.freeUsed<0 || state.zoneTurns<0) return "invalid CyberRealm counters";
	if (state.freeUsed>=10) return "all ten OVERCLOCK fights are used";
	if (state.zoneTurns>=19) return "no normal Cyberzone 1 fight remains";
	if (state.monsterLevel>0) return "Monster Level would still be +"+state.monsterLevel+" with the mind control device off and owned gear changed";
	return "";
}

// Monster Level is lowered for the fights with what costs nothing: the mind
// control device off, gear that raises it taken off, and owned gear that lowers
// it put on. Buffs are left alone: KoLmafia can't shrug Drescher's Annoying
// Noise or Pride of the Puffin, the +20 left over on most days, without a
// purchased cure. Gear that brings wandering monsters comes off too, because a
// wanderer takes the place of a CyberRealm fight.
boolean [item] kSmmDCyberWanderGear=$items[Kramco Sausage-o-Matic&trade;,&quot;I Voted!&quot; sticker,cursed magnifying glass];
item [int] kSmmDCyberLowML={0:$item[imposing pilgrim's hat],1:$item[HOA regulation book],2:$item[security flashlight],3:$item[red badge]};
boolean [slot] kSmmDCyberSlots=$slots[hat,weapon,off-hand,back,pants,acc1,acc2,acc3,familiar];

record SmmDCyberGear {
	item [slot] change; // what each changed slot will hold, the shirt left out
	int monsterLevel;   // what is left afterwards
};
// `worn` and `gearLevel` cover kSmmDCyberSlots and the shirt; `owned` holds the
// Monster Level of each kSmmDCyberLowML item that can be put on.
SmmDCyberGear smmDCyberGearFrom(int total,int device,item [slot] worn,int [slot] gearLevel,int [item] owned,boolean twoHanded) {
	SmmDCyberGear plan;
	plan.monsterLevel=total-device-gearLevel[$slot[shirt]];
	foreach place in kSmmDCyberSlots {
		if (worn[place]==$item[none] || (gearLevel[place]<=0 && !(kSmmDCyberWanderGear contains worn[place]))) continue;
		plan.change[place]=$item[none];
		plan.monsterLevel-=gearLevel[place];
	}
	boolean handsFull=twoHanded && !(plan.change contains $slot[weapon]);
	foreach i,it in kSmmDCyberLowML {
		if (plan.monsterLevel<=0) break;
		slot place=it.to_slot();
		if (place==$slot[acc1]) {
			// A slot already emptied, or else the accessory that lowers Monster Level least.
			// Positive ones are off by now, so no worn one beats an empty slot.
			int best=-1000000;
			foreach other in $slots[acc1,acc2,acc3] {
				if ((plan.change contains other) && plan.change[other]!=$item[none]) continue;
				int score=(plan.change contains other) || worn[other]==$item[none] ? 1 : gearLevel[other];
				if (score<best) continue;
				best=score;
				place=other;
			}
		}
		if (!(owned contains it) || (place==$slot[off-hand] && handsFull)) continue;
		if ((plan.change contains place) && plan.change[place]!=$item[none]) continue;
		boolean wornAlready=false;
		foreach other in kSmmDCyberSlots if (worn[other]==it) wornAlready=true;
		if (wornAlready) continue;
		int replaced=(plan.change contains place) ? 0 : gearLevel[place];
		if (owned[it]>=replaced) continue;
		plan.monsterLevel+=owned[it]-replaced;
		plan.change[place]=it;
	}
	return plan;
}
// Equip an already-owned familiar-in-the-middle wrapper (+1 extra `1` per
// CyberRealm fight) only when the familiar slot would otherwise be empty, so
// it never displaces a tiny stillsuit, -ML gear, or other kept equipment.
SmmDCyberGear smmDCyberWithWrapper(SmmDCyberGear plan,item [slot] worn,boolean hasWrapper) {
	if (!hasWrapper) return plan;
	item current=(plan.change contains $slot[familiar]) ? plan.change[$slot[familiar]] : worn[$slot[familiar]];
	if (current!=$item[none]) return plan;
	plan.change[$slot[familiar]]=$item[familiar-in-the-middle wrapper];
	return plan;
}
SmmDCyberGear smmDCyberGear() {
	item [slot] worn;
	int [slot] gearLevel;
	foreach place in $slots[hat,weapon,off-hand,back,shirt,pants,acc1,acc2,acc3,familiar] {
		worn[place]=equipped_item(place);
		if (worn[place]!=$item[none]) gearLevel[place]=numeric_modifier(worn[place],"Monster Level").to_int();
	}
	int [item] owned;
	foreach i,it in kSmmDCyberLowML
		if (item_amount(it)>0 && can_equip(it)) owned[it]=numeric_modifier(it,"Monster Level").to_int();
	SmmDCyberGear plan=smmDCyberGearFrom(monster_level_adjustment(),current_mcd(),worn,gearLevel,owned,weapon_hands(worn[$slot[weapon]])>1);
	boolean hasWrapper=item_amount($item[familiar-in-the-middle wrapper])>0 && my_familiar()!=$familiar[none] && can_equip($item[familiar-in-the-middle wrapper]);
	return smmDCyberWithWrapper(plan,worn,hasWrapper);
}

SmmDCyberState smmDCyberState() {
	SmmDCyberState state;
	state.access=get_property("crAlways").to_boolean() || get_property("_crToday").to_boolean();
	state.overclock=have_skill($skill[OVERCLOCK(10)]);
	state.tanktop=available_amount($item[zero-trust tanktop])>0;
	state.torso=have_skill($skill[Torso Awareness]);
	state.wearable=can_equip($item[zero-trust tanktop]);
	state.aftercore=!inRonin(); state.sober=!isOverdrunk();
	state.freeUsed=get_property("_cyberFreeFights").to_int();
	state.zoneTurns=get_property("_cyberZone1Turns").to_int();
	state.monsterLevel=smmDCyberGear().monsterLevel;
	return state;
}

boolean smmDCyberDone() { return get_property("_cyberFreeFights").to_int()>=10; }

string smmDCyberReady() {
	if (inCombat() || handling_choice()) return "resolve the current encounter first";
	string problem=smmDCyberBlock(smmDCyberState());
	if (problem!="") return problem;
	return can_adventure($location[Cyberzone 1]) ? "" : "Cyberzone 1 is not available";
}

string smmDCyberProgress(int usedBefore,int zoneBefore,int usedAfter,int zoneAfter,int paidTurns) {
	if (paidTurns!=0) return "CyberRealm encounter unexpectedly used a paid turn";
	if (usedBefore<0 || usedBefore>=10 || usedAfter<usedBefore || usedAfter>10) return "unexpected OVERCLOCK counter";
	if (zoneBefore<0 || zoneBefore>=19 || zoneAfter>19) return "unexpected Cyberzone 1 counter";
	if (zoneAfter!=zoneBefore+1) return "CyberRealm encounter did not advance exactly once";
	if (usedAfter==usedBefore+1) return "";
	// Native choice 1545 sets the zone counter to 10 without using a fight.
	if (usedAfter==usedBefore && zoneBefore==9 && zoneAfter==10) return "";
	return "CyberRealm encounter did not confirm a free fight or its halfway choice";
}

boolean [monster] kSmmDCyberConstructs=$monsters[firewall,ICE barrier,corruption quarantine,parental controls,null container,zombie process,botfly,network worm,ICE man,rat (remote access trojan)];
boolean [monster] kSmmDCyberHackers=$monsters[redhat hacker,bluehat hacker,greenhat hacker,purplehat hacker,greyhat hacker];

// A free wandering monster took the place of a CyberRealm fight: neither
// counter moved and no turn was paid. The next attempt goes on. `fought` says
// that this attempt had a fight: last_monster() alone can be an older one.
boolean smmDCyberWandered(boolean fought,monster met,int usedBefore,int zoneBefore,int usedAfter,int zoneAfter,int paidTurns) {
	return fought && met!=$monster[none] && !(kSmmDCyberConstructs contains met) && !(kSmmDCyberHackers contains met)
		&& paidTurns==0 && usedAfter==usedBefore && zoneAfter==zoneBefore;
}

string smmDCyberMacro() {
	string constructs;
	foreach foe in kSmmDCyberConstructs
		constructs+=(constructs=="" ? "" : " || ")+"monsterid "+foe.to_int();
	string macro="abort pastround 25;abort hppercentbelow 50&&hpbelow "+kSmmDailyCcsHpAbortCap+";";
	macro+="if "+constructs+";skill "+to_int($skill[Throw Cyber Rock])+";repeat;endif;";
	// Hackers retain ordinary combat skills. Never spend a scarce cyber item.
	macro+="if hasskill "+to_int($skill[Saucegeyser])+" && mpabove "+max(0,mp_cost($skill[Saucegeyser])-1)+";skill "+to_int($skill[Saucegeyser])+";repeat;endif;attack;repeat;";
	return macro;
}

void smmDCyber() {
	string problem=smmDCyberReady();
	assert(problem=="","CyberRealm: "+problem);
	string epoch=smmDEpoch();
	string priorChoice=get_property("choiceAdventure1545");
	int priorAutoattack=get_auto_attack();
	item priorShirt=equipped_item($slot[shirt]);
	int priorDevice=current_mcd();
	SmmDCyberGear gear=smmDCyberGear();
	item [slot] priorGear;
	foreach place in gear.change priorGear[place]=equipped_item(place);
	boolean priorMall=get_property("autoSatisfyWithMall").to_boolean();
	boolean priorNpc=get_property("autoSatisfyWithNPCs").to_boolean();
	boolean priorCoin=get_property("autoSatisfyWithCoinmasters").to_boolean();
	try {
		set_property("autoSatisfyWithMall",false);
		set_property("autoSatisfyWithNPCs",false);
		set_property("autoSatisfyWithCoinmasters",false);
		set_auto_attack(0);
		set_property("choiceAdventure1545",1);
		assert(equip($slot[shirt],$item[zero-trust tanktop]),"CyberRealm: could not equip the owned zero-trust tanktop");
		foreach place,it in gear.change assert(equip(place,it),"CyberRealm: could not change the gear in "+place);
		if (priorDevice>0) assert(change_mcd(0),"CyberRealm: could not turn the mind control device off");
		if (monster_level_adjustment()>0) {
			smmDTaskProblem="CyberRealm: Monster Level is still +"+monster_level_adjustment()+" after changing gear, so nothing was fought";
			return;
		}
		int attempts;
		while (!smmDCyberDone() && get_property("_cyberZone1Turns").to_int()<19 && attempts<16) {
			smmDRequireEpoch(epoch);
			assert(smmDSecondsToRollover()>60,"CyberRealm: too close to rollover to start another encounter");
			assert(smmDCyberReady()=="","CyberRealm readiness changed before the next fight");
			assert(!isBeatenUp(),"CyberRealm: Beaten Up before another fight");
			// Readiness counts gear still to be changed, so check the live value too.
			if (monster_level_adjustment()>0) {
				smmDTaskProblem="CyberRealm: Monster Level rose to +"+monster_level_adjustment()+" between fights";
				return;
			}
			int beforeUsed=get_property("_cyberFreeFights").to_int();
			int beforeZone=get_property("_cyberZone1Turns").to_int();
			int beforeTurns=total_turns_played();
			smmDCombatPrepare($location[Cyberzone 1], 0, 50, kSmmDailyCcsHpAbortCap);
			// KoLmafia writes this at the start of every fight.
			string priorFight=get_property("_lastCombatStarted");
			set_property("_lastCombatStarted","");
			boolean adventured=adv1($location[Cyberzone 1],-1,smmDCyberMacro());
			boolean fought=adventured && get_property("_lastCombatStarted")!="";
			if (get_property("_lastCombatStarted")=="") set_property("_lastCombatStarted",priorFight);
			smmDRequireEpoch(epoch);
			assert(!inCombat() && !handling_choice() && !isBeatenUp(),"CyberRealm: encounter did not finish safely");
			attempts++;
			if (smmDCyberWandered(fought,last_monster(),beforeUsed,beforeZone,get_property("_cyberFreeFights").to_int(),get_property("_cyberZone1Turns").to_int(),total_turns_played()-beforeTurns)) continue;
			problem=smmDCyberProgress(beforeUsed,beforeZone,get_property("_cyberFreeFights").to_int(),get_property("_cyberZone1Turns").to_int(),total_turns_played()-beforeTurns);
			assert(problem=="","CyberRealm: "+problem);
		}
		if (!smmDCyberDone() && attempts>=16) smmDTaskProblem="CyberRealm: "+get_property("_cyberFreeFights")+" of 10 free fights after sixteen attempts";
	} finally {
		set_property("choiceAdventure1545",priorChoice);
		boolean gearRestored=true;
		try {
			set_auto_attack(priorAutoattack);
			if (!inCombat() && !handling_choice()) {
				gearRestored=equip($slot[shirt],priorShirt);
				foreach place,it in priorGear if (!equip(place,it)) gearRestored=false;
				if (current_mcd()!=priorDevice && !change_mcd(priorDevice)) print("CyberRealm: the mind control device was left at "+current_mcd()+" (it was "+priorDevice+")","orange");
			}
		} finally {
			set_property("autoSatisfyWithMall",priorMall);
			set_property("autoSatisfyWithNPCs",priorNpc);
			set_property("autoSatisfyWithCoinmasters",priorCoin);
		}
		assert(gearRestored,"CyberRealm: could not restore the previous gear");
	}
}
