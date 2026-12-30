import <smmIotmSea.ash>
import <smmMeasureClub.ash>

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
};

record SmmIRClubChain {
 boolean complete;
 float gross_reward;
 float displaced_native;
 int paid_turns;
 float turn_value;
 float combat_cost;
 int block_mp;
 float mp_value;
 float gear_displacement;
 float followup_delta;
};

record SmmIRClubQuote {
 boolean valid;
 float net;
 float total_cost;
 string reason;
};

string smmIRClubKind(string id) {
 return id.starts_with("across.") ? "club.across" : id.starts_with("nextweek.") ? "club.nextweek" : id.starts_with("backtime.") ? "club.backtime" : "";
}
skill smmIRClubSkill(string kind) { return kind=="club.across" ? to_skill(7582) : kind=="club.nextweek" ? to_skill(7583) : kind=="club.backtime" ? to_skill(7584) : $skill[none]; }
string smmIRClubCounter(string kind) { return kind=="club.across" ? "_clubEmBattlefieldUsed" : kind=="club.nextweek" ? "_clubEmNextWeekUsed" : "_clubEmTimeUsed"; }

string smmIRClubRejectReason(string kind,SmmIRClubValue row,string context,int now,int age) {
 if (smmIRClubSkill(kind)==$skill[none]) return "unknown club kind";
 if (!row.complete) return "incomplete full-chain evidence";
 if (row.zone==$location[none]) return "missing zone";
 if (row.carrier==$monster[none] || row.carrier.boss || !row.carrier.copyable
     || row.carrier.attributes.contains_text("NOINSTAKILL") || (gkNoInstaKillMonsters contains row.carrier)) return "ineligible carrier";
 if (!(row.net>0 && row.net<=1000000000.0)) return "invalid net value";
 if (row.mp<0) return "negative mp";
 if (context=="" || row.context!=context) return "context mismatch";
 if (!smmForcedNcFresh(row.measured,now,age,row.evidence)) return "stale or undated evidence";
 if (kind=="club.across") {
  if (row.horizon!=0) return "across horizon must be zero";
  if (row.target==$monster[none]) return "missing across target";
  return "";
 }
 if (row.target!=$monster[none]) return "unexpected across target";
 if (kind=="club.nextweek") return row.horizon>=8 && row.horizon<=20 ? "" : "nextweek horizon out of bounds";
 return row.horizon==0 ? "" : "backtime horizon must be zero";
}

boolean smmIRClubFresh(string kind,SmmIRClubValue row,string context,int now,int age) {
 return smmIRClubRejectReason(kind,row,context,now,age)=="";
}

SmmIRClubQuote smmIRClubEvaluateChain(string kind,int horizon,SmmIRClubChain chain) {
 SmmIRClubQuote quote;
 if (smmIRClubSkill(kind)==$skill[none]) { quote.reason="unknown club kind"; return quote; }
 if (!chain.complete) { quote.reason="incomplete full-chain inputs"; return quote; }
 if (!(chain.gross_reward>=0 && chain.gross_reward<=1000000000.0) || !(chain.displaced_native>=0 && chain.displaced_native<=1000000000.0)
     || !(chain.turn_value>=0 && chain.turn_value<=1000000000.0) || !(chain.combat_cost>=0 && chain.combat_cost<=1000000000.0)
     || chain.block_mp<0 || !(chain.mp_value>=0 && chain.mp_value<=1000000000.0)
     || !(chain.gear_displacement>=0 && chain.gear_displacement<=1000000000.0)
     || !(chain.followup_delta>=-1000000000.0 && chain.followup_delta<=1000000000.0)) {
  quote.reason="invalid chain component"; return quote;
 }
 if (kind=="club.across") {
  if (horizon!=0 || chain.paid_turns<1 || chain.followup_delta!=0) { quote.reason="invalid across turn model"; return quote; }
 } else if (kind=="club.nextweek") {
  if (horizon<8 || horizon>20 || chain.paid_turns<horizon+1) { quote.reason="invalid nextweek horizon or turns"; return quote; }
 } else if (horizon!=0 || chain.paid_turns!=0 || chain.followup_delta!=0) {
  quote.reason="invalid backtime turn model"; return quote;
 }
 int combats=max(1,chain.paid_turns);
 quote.total_cost=chain.displaced_native+chain.paid_turns*chain.turn_value+combats*chain.combat_cost
     +chain.block_mp*chain.mp_value+chain.gear_displacement;
 quote.net=chain.gross_reward+(kind=="club.nextweek" ? chain.followup_delta : 0.0)-quote.total_cost;
 if (!(quote.net>0 && quote.net<=1000000000.0)) { quote.reason="non-positive marginal net"; return quote; }
 quote.valid=true;
 return quote;
}

string smmIRClubBest(SmmIRClubValue [string] rows,string [string] contexts,int now,int age) {
 string best; float bestNet;
 foreach id, row in rows {
  if (!smmRPIdentifier(id) || !(contexts contains id)) continue;
  string kind=smmIRClubKind(id);
  if (!smmIRClubFresh(kind,row,contexts[id],now,age)) continue;
  if (best=="" || row.net>bestNet || (row.net==bestNet && id<best)) { best=id; bestNet=row.net; }
 }
 return best;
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
 return row.zone.to_int()+":"+row.carrier.to_int()+":"+row.target.to_int()+":"+row.horizon+":"+row.net+":"+row.mp+":"+row.measured+":"+url_encode(row.evidence)+":"+url_encode(row.context)+":"+row.complete;
}

int smmIRClubMaxAge() { return get_property("smm.IR.clubMaxAgeDays")=="" ? 30 : get_property("smm.IR.clubMaxAgeDays").to_int(); }

boolean smmIRClubReady(string kind,SmmIRClubValue row) {
 skill sk=smmIRClubSkill(kind);
 if (my_id()<1 || sk==$skill[none] || !have_skill(sk) || sk.dailylimit==0 || current_round()>0 || handling_choice() || isOverdrunk()
     || have_effect($effect[Beaten Up])>0 || have_effect($effect[Lucky!])>0 || get_property("noncombatForcers")!=""
     || (get_property("smm.IR.clubPendingReview")!="" && get_property("clubEmNextWeekMonster")!="")
     || !smmDailyHpHealthy(my_hp(),my_maxhp()) || my_mp()<30 || my_adventures()<row.horizon+1
     || my_familiar()==$familiar[Sword of S Words] || equipped_item($slot[weapon])!=$item[legendary seal-clubbing club]
     || smmWornAmount($item[Peridot of Peril])<1 || !smmIRPeridotReady(row.zone) || row.zone.combat_percent<100
     || appearance_rates(row.zone)[row.carrier]<=0 || max(row.mp,mp_cost(sk))>smmIRMPAvailable()) return false;
 if (!smmIRClubFresh(kind,row,smmIRClubContext(row),now_to_int()/1000,smmIRClubMaxAge())
     || smmRPAllowedSkillUses(sk,1)<1 || smmIRPaidRemaining()<row.horizon+1) return false;
 if (kind=="club.nextweek" && get_property("clubEmNextWeekMonster")!="") return false;
 return kind!="club.across" || (get_location_monsters(row.zone) contains row.target) && to_location(get_property("lastAdventure"))==row.zone;
}

// Club casts the ledger shows to be a gain (docs/measured-values.md), in the
// gear they were measured in: the action wears it, and smmIRExecute puts the
// present outfit back.
void smmIRGenerateMeasuredClub() {
 if (my_id()<1) return;
 SmmMeasureUse [string] uses=smmMeasureLoad();
 foreach kind in $strings[club.backtime,club.across] {
  float gain; string gear;
  foreach candidate in smmClubGears(uses,kind) {
   float value=smmClubForecast(uses,kind,candidate,now_to_int()/1000,smmIRClubMaxAge(),smmIRTurnValue());
   if (value>gain && smmClubCanWear(candidate)) { gain=value; gear=candidate; }
  }
  if (gain<=0 || smmClubProblem(kind,smmClubZone(kind))!="") continue;
  int casts=smmClubAllowed(kind,kSmmClubDaily);
  int cost=max(0,mp_cost(smmClubSkill(kind)));
  if (cost>0) casts=min(casts,smmIRMPAvailable()/cost);
  if (kind=="club.across") casts=min(casts,smmIRPaidRemaining());
  if (casts<1) continue;
  SmmIRWork work; work.kind="club.measured"; work.counter=kind; work.zone=smmClubZone(kind); work.cast=smmClubSkill(kind);
  work.option=casts; work.parameters=gear; work.allowed_turns=kind=="club.across" ? casts : 0;
  work.why="Recorded casts in the same gear returned "+round(gain)+" Meat each after their turns.";
  work.expect=casts+" wins with "+work.cast+", "+(work.allowed_turns==0 ? "no" : "up to "+work.allowed_turns)+" paid turns, and a receipt for each";
  string id="2026-01."+kind+".measured";
  smmIRAdd(id,work.cast+" at "+work.zone+" x"+casts,work,gain*casts,0,smmRPSkillResource(work.cast),casts);
  if (cost>0 && (smmIRActions contains id)) { smmIRActions[id].costs["mp.current"]=cost*casts; smmIRActions[id].costs["route.mp"]=cost*casts; }
 }
}

void smmIRGenerateClub() {
 smmIRGenerateMeasuredClub();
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
   int mp=max(row.mp,smmIRExplicitMP(work));
   if (mp>0) { smmIRActions[action].costs["mp.current"]=mp; smmIRActions[action].costs["route.mp"]=mp; }
  }
 }
}

boolean smmIRClubDispatch(SmmIRWork work) {
 if (my_id()<1 || work.batch!=0) return false;
 if (work.kind=="club.measured") {
  string stopped=smmClubCasts(work.counter,work.option,work.zone,$monster[none],work.parameters,smmIRClubMaxAge(),"IoTM route");
  if (stopped!="") print("Measured club: stopped early: "+stopped+".","orange");
  return stopped=="";
 }
 SmmIRClubValue [string] rows=smmIRClubValues();
 if (!(rows contains work.counter)) return false;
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
 string choice=get_property("choiceAdventure"+kSmmClubChoice); string script=get_property("choiceAdventureScript");
 boolean initial;
 try {
  if (work.kind=="club.across") set_property("choiceAdventure"+kSmmClubChoice,0);
  set_property("choiceAdventureScript",""); set_property("smm.IR.clubTarget",row.carrier.to_int()); set_property("smm.IR.combatSkill",work.cast.to_int());
  set_property("smm.IR.lastWin","");
  SmmIRWork carrier=smmIRCopyWork(work); carrier.kind="peridot.target"; carrier.parameters=""; carrier.allowed_turns=1;
  initial=smmIRPeridotDispatch(carrier);
  if (get_property(smmIRClubCounter(work.kind)).to_int()!=used+1 || get_property("smm.IR.lastWin")!=smmRPEpoch()+":"+row.carrier.to_int()
      || !smmIRPeridotUsed(row.zone,get_property("_perilLocations"))) return false;
  if (work.kind=="club.across") {
   monster [int] chosen;
   if (smmClubChoose(row.target,chosen)!="" || chosen[0]!=row.target) return false;
   return current_round()==0 && !in_multi_fight() && have_effect($effect[Beaten Up])==0 && smmIRTurns()-turns<=1;
  }
 } finally {
  set_property("smm.IR.combatSkill",""); set_property("smm.IR.clubTarget",""); set_property("choiceAdventureScript",script);
  if (work.kind=="club.across") set_property("choiceAdventure"+kSmmClubChoice,choice);
 }
 if (!initial) return false;
 if (work.kind=="club.backtime") return smmIRTurns()==turns && my_adventures()==adventures && current_round()==0 && !handling_choice() && have_effect($effect[Beaten Up])==0;
 if (get_property("clubEmNextWeekMonster")!=row.carrier.to_string() || get_property("clubEmNextWeekMonsterTurn").to_int()<1) return false;
 for encounter from 1 to row.horizon {
  if (smmIRTurns()-turns>=work.allowed_turns || smmIRPaidRemaining()<1 || my_adventures()<1 || isOverdrunk()
      || !smmDailyHpHealthy(my_hp(),my_maxhp()) || my_mp()<30 || have_effect($effect[Beaten Up])>0
      || get_property("clubEmNextWeekMonster")!=row.carrier.to_string()
      || smmIRZoneIncome(row.zone)<=smmIRTurnValue()+max(0,smmIRSetting("combatCost",50))) return false;
  set_property("smm.IR.lastWin","");
  if (!smmIRAdventure(row.zone) || current_round()>0 || handling_choice() || have_effect($effect[Beaten Up])>0) return false;
  if (get_property("clubEmNextWeekMonster")=="") return get_property("smm.IR.lastWin")==smmRPEpoch()+":"+row.carrier.to_int() && current_round()==0 && !handling_choice() && !in_multi_fight() && have_effect($effect[Beaten Up])==0;
 }
 return false;
 } finally {
  set_property("stopForFixedWanderer",fixed);
  if (work.kind=="club.nextweek" && get_property("clubEmNextWeekMonster")=="") set_property("smm.IR.clubPendingReview","");
 }
}
