import <smmIotmSea.ash>

record SmmIRClubValue {
 location zone;
 monster carrier;
 monster target;
 int horizon;
 float net;
 int mp;
 int measured;
 string evidence;
 string context;
 boolean complete;
 int choice_id;
 string option_label;
};

string smmIRClubKind(string id) {
 return id.starts_with("across.") ? "club.across" : id.starts_with("nextweek.") ? "club.nextweek" : id.starts_with("backtime.") ? "club.backtime" : "";
}
skill smmIRClubSkill(string kind) { return kind=="club.across" ? to_skill(7582) : kind=="club.nextweek" ? to_skill(7583) : kind=="club.backtime" ? to_skill(7584) : $skill[none]; }
string smmIRClubCounter(string kind) { return kind=="club.across" ? "_clubEmBattlefieldUsed" : kind=="club.nextweek" ? "_clubEmNextWeekUsed" : "_clubEmTimeUsed"; }

boolean smmIRClubFresh(string kind,SmmIRClubValue row,string context,int now,int age) {
 if (smmIRClubSkill(kind)==$skill[none] || !row.complete || row.zone==$location[none] || row.carrier==$monster[none]
     || row.carrier.boss || !row.carrier.copyable || row.carrier.attributes.contains_text("NOINSTAKILL") || (gkNoInstaKillMonsters contains row.carrier)
     || row.net<=0 || row.net>1000000000.0 || row.mp<0 || row.context!=context || context==""
     || !smmForcedNcFresh(row.measured,now,age,row.evidence)) return false;
 if (kind=="club.across") return row.horizon==0 && row.target!=$monster[none] && row.choice_id>0 && row.option_label!="";
 if (row.target!=$monster[none] || row.choice_id!=0 || row.option_label!="") return false;
 return kind=="club.nextweek" ? row.horizon>=8 && row.horizon<=20 : row.horizon==0;
}

string smmIRClubContext(SmmIRClubValue row) {
 string context=smmRPEpoch()+":"+my_id()+"|"+smmIRSeaContext()+"|"+get_property("lastAdventure")+"|"+my_hp()+"|"+my_mp()
     +"|"+get_property("_clubEmBattlefieldUsed")+"|"+get_property("_clubEmNextWeekUsed")+"|"+get_property("_clubEmTimeUsed")
     +"|"+get_property("clubEmNextWeekMonster")+"|"+get_property("clubEmNextWeekMonsterTurn");
 boolean [monster] foes; foes[row.carrier]=true; foes[row.target]=true;
 foreach i, foe in get_monsters(row.zone) foes[foe]=true;
 boolean [item] tracked;
 foreach foe in foes if (foe!=$monster[none]) foreach i, drop in item_drops_array(foe) tracked[drop.drop]=true;
 tracked[$item[mini kiwi]]=true; tracked[$item[knucklebone]]=true;
 foreach it in tracked context+="|"+it.to_int()+"="+smmIRResaleStock(it)+":"+smmMuseumDisplay(it);
 return context;
}

SmmIRClubValue [string] smmIRClubValues() {
 SmmIRClubValue [string] rows;
 if (my_id()>0 && get_property("smm.IR.clubValuesFile")!="") file_to_map(get_property("smm.IR.clubValuesFile"),rows);
 return rows;
}
string smmIRClubKey(SmmIRClubValue row) {
 return row.zone.to_int()+":"+row.carrier.to_int()+":"+row.target.to_int()+":"+row.horizon+":"+row.net+":"+row.mp+":"+row.measured+":"+url_encode(row.evidence)+":"+url_encode(row.context)+":"+row.complete+":"+row.choice_id+":"+url_encode(row.option_label);
}

boolean smmIRClubReady(string kind,SmmIRClubValue row) {
 if (my_id()<1 || current_round()>0 || handling_choice() || isOverdrunk() || have_effect($effect[Beaten Up])>0
     || have_effect($effect[Lucky!])>0 || get_property("noncombatForcers")!="" || my_hp()<my_maxhp()/3 || my_mp()<30
     || my_familiar()==$familiar[Sword of S Words] || equipped_item($slot[weapon])!=$item[legendary seal-clubbing club]
     || equipped_amount($item[Peridot of Peril])<1 || !smmIRPeridotReady(row.zone) || row.zone.combat_percent<100
     || appearance_rates(row.zone)[row.carrier]<=0 || row.mp>smmIRMPAvailable()) return false;
 int age=get_property("smm.IR.clubMaxAgeDays")=="" ? 30 : get_property("smm.IR.clubMaxAgeDays").to_int();
 if (!smmIRClubFresh(kind,row,smmIRClubContext(row),now_to_int()/1000,age)
     || smmRPAllowedSkillUses(smmIRClubSkill(kind),1)<1 || smmIRPaidRemaining()<row.horizon+1) return false;
 if (kind=="club.nextweek" && get_property("clubEmNextWeekMonster")!="") return false;
 return kind!="club.across" || (get_location_monsters(row.zone) contains row.target) && to_location(get_property("lastAdventure"))==row.zone;
}

int smmIRClubOption(string [int] offered,string label,monster target) {
 if (label=="" || target==$monster[none]) return 0;
 int selected;
 foreach option, text in offered if (text==label && entity_decode(text).to_lower_case().contains_text(target.to_string().to_lower_case())) {
  if (selected>0) return 0;
  selected=option;
 }
 return selected;
}

void smmIRGenerateClub() {
 foreach id, row in smmIRClubValues() {
  string kind=smmIRClubKind(id);
  if (!smmRPIdentifier(id) || !smmIRClubReady(kind,row)) continue;
  SmmIRWork work; work.kind=kind; work.zone=row.zone; work.foe=row.carrier; work.cast=smmIRClubSkill(kind);
  work.counter=id; work.parameters=smmIRClubKey(row); work.option=row.horizon; work.allowed_turns=kind=="club.backtime" ? 0 : row.horizon+1;
  work.companion=my_familiar(); work.companion_equipment=equipped_item($slot[familiar]);
  work.why="Explicit complete full-chain club forecast "+row.net+" Meat: "+row.evidence+". Includes all paid turns, MP, equipment, displaced drops/Meat, familiar returns and delayed landing; no account value is invented.";
  work.expect="Actual selected-target win and native club use; "+(kind=="club.across" ? "fresh declared choice and exact offered target label" : kind=="club.nextweek" ? "observed native pending copy and a winning landing inside the bounded block" : "zero paid turns and no assumed native loot");
  string action="2026-01."+id;
  smmIRAdd(action,"Evidenced legendary club: "+id,work,row.net,0,smmRPSkillResource(work.cast),1);
  if (smmIRActions contains action) {
   smmIRActions[action].costs["route.peridot."+row.zone.to_int()]=1;
   if (row.mp>0) { smmIRActions[action].costs["mp.current"]=row.mp; smmIRActions[action].costs["route.mp"]=row.mp; }
  }
 }
}

boolean smmIRClubDispatch(SmmIRWork work) {
 SmmIRClubValue [string] rows=smmIRClubValues();
 if (work.batch!=0 || !(rows contains work.counter)) return false;
 SmmIRClubValue row=rows[work.counter];
 if (work.kind!=smmIRClubKind(work.counter) || work.parameters!=smmIRClubKey(row) || work.cast!=smmIRClubSkill(work.kind)
     || work.zone!=row.zone || work.foe!=row.carrier || work.option!=row.horizon || !smmIRClubReady(work.kind,row)
     || work.companion!=my_familiar() || work.companion_equipment!=equipped_item($slot[familiar])
     || work.allowed_turns!=(work.kind=="club.backtime" ? 0 : row.horizon+1)) return false;
 if (work.kind=="club.across" && (smmIRSeaLastZone(smmIRVisit("charpane.php"))!=row.zone || !smmIRClubReady(work.kind,row))) return false;
 string fixed=get_property("stopForFixedWanderer");
 try {
 if (work.kind=="club.nextweek") {
  set_property("stopForFixedWanderer",false);
  set_property("smm.IR.clubPendingReview",smmRPEpoch()+":"+my_id());
 }
 int used=get_property(smmIRClubCounter(work.kind)).to_int(); int turns=smmIRTurns(); int adventures=my_adventures();
 string choice=row.choice_id>0 ? get_property("choiceAdventure"+row.choice_id) : ""; string script=get_property("choiceAdventureScript");
 boolean initial;
 try {
  if (row.choice_id>0) set_property("choiceAdventure"+row.choice_id,0);
  set_property("choiceAdventureScript",""); set_property("smm.IR.clubTarget",row.carrier.to_int()); set_property("smm.IR.combatSkill",work.cast.to_int());
  set_property("smm.IR.lastWin","");
  SmmIRWork carrier=smmIRCopyWork(work); carrier.kind="peridot.target"; carrier.parameters=""; carrier.allowed_turns=1;
  initial=smmIRPeridotDispatch(carrier);
  if (get_property(smmIRClubCounter(work.kind)).to_int()!=used+1 || get_property("smm.IR.lastWin")!=smmRPEpoch()+":"+row.carrier.to_int()
      || !smmIRPeridotUsed(row.zone,get_property("_perilLocations"))) return false;
  if (work.kind=="club.across") {
   if (!handling_choice() || last_choice()!=row.choice_id) return false;
   int option=smmIRClubOption(available_choice_options(),row.option_label,row.target);
   if (option<1) return false;
   run_choice(option);
   return !handling_choice() && current_round()==0 && smmIRTurns()-turns<=1;
  }
 } finally {
  set_property("smm.IR.combatSkill",""); set_property("smm.IR.clubTarget",""); set_property("choiceAdventureScript",script);
  if (row.choice_id>0) set_property("choiceAdventure"+row.choice_id,choice);
 }
 if (!initial) return false;
 if (work.kind=="club.backtime") return smmIRTurns()==turns && my_adventures()==adventures;
 if (get_property("clubEmNextWeekMonster")!=row.carrier.to_string() || get_property("clubEmNextWeekMonsterTurn").to_int()<1) return false;
 for encounter from 1 to row.horizon {
  if (smmIRTurns()-turns>=work.allowed_turns || smmIRPaidRemaining()<1 || my_hp()<my_maxhp()/3 || my_mp()<30 || have_effect($effect[Beaten Up])>0
      || smmIRZoneIncome(row.zone)<=smmIRTurnValue()+max(0,smmIRSetting("combatCost",50))) return false;
  set_property("smm.IR.lastWin","");
  if (!smmIRAdventure(row.zone) || current_round()>0 || handling_choice() || have_effect($effect[Beaten Up])>0) return false;
  if (get_property("clubEmNextWeekMonster")=="") return get_property("smm.IR.lastWin")==smmRPEpoch()+":"+row.carrier.to_int() && current_round()==0 && !handling_choice();
 }
 return false;
 } finally {
  set_property("stopForFixedWanderer",fixed);
  if (work.kind=="club.nextweek" && get_property("clubEmNextWeekMonster")=="") set_property("smm.IR.clubPendingReview","");
 }
}
