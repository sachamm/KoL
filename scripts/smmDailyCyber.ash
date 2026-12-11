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
	if (state.monsterLevel>0) return "remove positive Monster Level before cyber combat";
	return "";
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
	state.monsterLevel=monster_level_adjustment();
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

string smmDCyberMacro() {
	string constructs;
	foreach foe in $monsters[firewall,ICE barrier,corruption quarantine,parental controls,null container,zombie process,botfly,network worm,ICE man,rat (remote access trojan)]
		constructs+=(constructs=="" ? "" : " || ")+"monsterid "+foe.to_int();
	string macro="abort pastround 25;abort hppercentbelow 50;";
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
		int attempts;
		while (!smmDCyberDone() && get_property("_cyberZone1Turns").to_int()<19 && attempts<12) {
			smmDRequireEpoch(epoch);
			assert(smmDSecondsToRollover()>60,"CyberRealm: too close to rollover to start another encounter");
			assert(smmDCyberReady()=="","CyberRealm readiness changed before the next fight");
			smmDCombatPrepare($location[none], ceil(my_maxhp()*0.7));
			assert(!isBeatenUp() && my_hp()>=my_maxhp()*0.7,"CyberRealm: healing is needed before another fight");
			int beforeUsed=get_property("_cyberFreeFights").to_int();
			int beforeZone=get_property("_cyberZone1Turns").to_int();
			int beforeTurns=total_turns_played();
			boolean adventured=adv1($location[Cyberzone 1],-1,smmDCyberMacro());
			smmDRequireEpoch(epoch);
			assert(!inCombat() && !handling_choice() && !isBeatenUp(),"CyberRealm: encounter did not finish safely");
			problem=smmDCyberProgress(beforeUsed,beforeZone,get_property("_cyberFreeFights").to_int(),get_property("_cyberZone1Turns").to_int(),total_turns_played()-beforeTurns);
			assert(problem=="","CyberRealm: "+problem);
			attempts++;
		}
	} finally {
		set_property("choiceAdventure1545",priorChoice);
		boolean shirtRestored=true;
		try {
			set_auto_attack(priorAutoattack);
			if (!inCombat() && !handling_choice()) shirtRestored=equip($slot[shirt],priorShirt);
		} finally {
			set_property("autoSatisfyWithMall",priorMall);
			set_property("autoSatisfyWithNPCs",priorNpc);
			set_property("autoSatisfyWithCoinmasters",priorCoin);
		}
		assert(shirtRestored,"CyberRealm: could not restore the previous shirt");
	}
}
