import <smmIotmRouteCore.ash>
import <smmIotmItems.ash>

record SmmMayamValue {
 string rings;
 float net;
 familiar companion;
 string products;
 int meat;
 string effects;
 int measured;
 string evidence;
 string context;
 boolean complete;
};

string smmMayamRing(int ring) {
 return ring==0 ? "|yam|sword|vessel|fur|chair|eye|" : ring==1 ? "|yam|lightning|bottle|wood|meat|" : ring==2 ? "|yam|eyepatch|cheese|wall|" : "|yam|clock|explosion|";
}
string smmMayamSymbol(string symbol,int ring) { return symbol=="yam" ? "yam"+(ring+1) : symbol; }

boolean smmMayamPlanValid(string rings,string used,boolean clock) {
 if (rings=="" || rings.starts_with(";") || rings.ends_with(";") || rings.contains_text(";;")) return false;
 boolean [string] unavailable;
 foreach i, symbol in used.split_string(",") if (symbol!="") {
  boolean known;
  for ring from 0 to 3 foreach j, token in smmMayamRing(ring).split_string("\\|") if (token!="" && smmMayamSymbol(token,ring)==symbol) known=true;
  if (!known || unavailable[symbol]) return false;
  unavailable[symbol]=true;
 }
 int left=3;
 foreach symbol in $strings[yam4,clock,explosion] if (unavailable[symbol]) left-=1;
 string [int] combinations=rings.split_string(";");
 if (count(combinations)!=left || left<1) return false;
 boolean hasClock;
 foreach i, combination in combinations {
  string [int] tokens=combination.split_string(" ");
  if (count(tokens)!=4) return false;
  foreach ring, token in tokens {
   if (token=="" || !smmMayamRing(ring).contains_text("|"+token+"|")) return false;
   string key=smmMayamSymbol(token,ring);
   if (unavailable[key]) return false;
   unavailable[key]=true;
   if (key=="clock") hasClock=true;
  }
 }
 return !clock || hasClock || (","+used+",").contains_text(",clock,");
}

int [string] smmMayamPlanCosts(string rings) {
 int [string] costs;
 if (rings=="") return costs;
 foreach i, combination in rings.split_string(";") foreach ring, token in combination.split_string(" ") costs["mayam."+smmMayamSymbol(token,ring)]+=1;
 return costs;
}

boolean smmMayamReceiptSpec(string specification,boolean effects) {
 if (specification=="") return true;
 if (specification.starts_with(",") || specification.ends_with(",") || specification.contains_text(",,")) return false;
 boolean [int] seen;
 foreach i, pair in specification.split_string(",") {
  matcher entry=create_matcher("^([0-9]+)=([0-9]+)$",pair);
  if (!entry.find()) return false;
  int id=entry.group(1).to_int(); int quantity=entry.group(2).to_int();
  if (id<1 || quantity<1 || quantity>1000000 || seen[id] || (effects ? id.to_effect()==$effect[none] : id.to_item()==$item[none])) return false;
  seen[id]=true;
 }
 return true;
}

boolean smmMayamFresh(SmmMayamValue row,string context,int now,int age) {
 return row.complete && row.net>=0 && row.net<=1000000000.0 && row.meat>=0 && row.context==context && context!=""
     && (row.companion!=$familiar[none] || (!row.rings.starts_with("fur ") && !row.rings.contains_text(";fur ")))
     && smmMayamReceiptSpec(row.products,false) && smmMayamReceiptSpec(row.effects,true)
     && smmForcedNcFresh(row.measured,now,age,row.evidence);
}

string smmMayamPick(SmmMayamValue [string] rows,string context,string used,boolean clock,familiar companion,int now,int age) {
 if (!(rows contains "baseline") || rows["baseline"].rings!="" || !smmMayamFresh(rows["baseline"],context,now,age)) return "";
 string best; float value=rows["baseline"].net;
 foreach id, row in rows if (id!="baseline" && smmRPIdentifier(id) && row.companion==companion
     && smmMayamFresh(row,context,now,age) && smmMayamPlanValid(row.rings,used,clock) && row.net>value) { best=id; value=row.net; }
 return best;
}

string smmMayamContext(boolean clock) {
 buffer context;
 context.append(smmRPEpoch()+":"+my_id()+"|"+clock+"|"+get_property("_mayamSymbolsUsed")+"|"+my_adventures()+"|"+my_turncount()
     +"|"+my_familiar().to_int()+":"+my_familiar().experience+":"+equipped_item($slot[familiar]).to_int()
     +"|"+item_drop_modifier()+"|"+meat_drop_modifier()+"|"+my_hp()+"|"+my_mp()+"|"+my_meat());
 context.append("|"+smmRPOwner()+"|"+get_property("smmPlanner.reservations"));
 if (have_shop()) { int [item] listed=get_shop(); }
 foreach i, it in iotmItems()[$item[boxed Mayam Calendar]] context.append("|"+it.to_int()+"="+smmIRResaleStock(it)+":"+smmMuseumDisplay(it));
 return context.to_string();
}

int [int] smmMayamReceiptAmounts(string specification) {
 int [int] result;
 foreach i, pair in specification.split_string(",") {
  matcher entry=create_matcher("^([0-9]+)=([0-9]+)$",pair);
  if (entry.find()) result[entry.group(1).to_int()]=entry.group(2).to_int();
 }
 return result;
}

// The vessel restores MP, so a plan that uses it may end with more MP than it
// started with. No symbol spends MP: without the vessel it must be unchanged.
boolean smmMayamMpConfirmed(string rings,int before,int after) {
 boolean vessel=rings.starts_with("vessel ") || rings.contains_text(";vessel ");
 return vessel ? after>=before : after==before;
}

// Fur adds familiar experience, which stops at 400 (20 pounds): a familiar at
// or near that cap cannot show the whole gain.
boolean smmMayamXpConfirmed(int before,int after,int gain) { return after>=min(400,before+gain); }

boolean smmMayamOptimize(boolean clock) {
 string filename=get_property("smm.mayam.valuesFile");
 if (my_id()<1 || filename=="" || item_amount($item[Mayam Calendar])+equipped_amount($item[Mayam Calendar])<1) return false;
 if (current_round()>0 || handling_choice()) abort("Mayam comparison requires a clean encounter boundary.");
 SmmMayamValue [string] rows;
 if (!file_to_map(filename,rows) || count(rows)==0) return false;
 string choice=get_property("choiceAdventure1527"); string script=get_property("choiceAdventureScript");
 try {
  set_property("choiceAdventure1527",0); set_property("choiceAdventureScript","");
  visit_url("inv_use.php?whichitem="+$item[Mayam Calendar].to_int());
  if (current_round()>0 || (handling_choice() && last_choice()!=1527)) abort("Mayam read reached an unexpected encounter.");
  string used=get_property("_mayamSymbolsUsed");
  SmmRPResource [string] pools=smmRPLiveResources(); SmmRPReservation [int] holds=smmRPReservations();
  foreach candidate, value in rows if (candidate!="baseline") {
   boolean available=true;
   foreach resource, units in smmMayamPlanCosts(value.rings) if (smmRPSpendable(resource,smmRPOwner(),pools,holds)<units) available=false;
   if (!available) remove rows[candidate];
  }
  int age=get_property("smm.mayam.maxAgeDays")=="" ? 7 : get_property("smm.mayam.maxAgeDays").to_int();
  string id=smmMayamPick(rows,smmMayamContext(clock),used,clock,my_familiar(),now_to_int()/1000,age);
  if (id=="") return false;
  SmmMayamValue row=rows[id];
  int [int] products=smmMayamReceiptAmounts(row.products); int [int] effects=smmMayamReceiptAmounts(row.effects);
  int [int] beforeItems; int [int] beforeEffects;
  foreach it in products beforeItems[it]=item_amount(it.to_item());
  foreach buff in effects beforeEffects[buff]=have_effect(buff.to_effect());
  int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat(); int mp=my_mp();
  int rests=get_property("_mayamRests").to_int(); int xp=my_familiar().experience;
  string epoch=smmRPEpoch(); int advGain; int restGain; int xpGain;
  foreach i, combination in row.rings.split_string(";") {
   if (smmRPEpoch()!=epoch || my_familiar()!=row.companion) abort("Mayam state changed before the complete ring plan finished.");
   string [int] tokens=combination.split_string(" ");
   SmmRPResource [string] stepPools=smmRPLiveResources(); SmmRPReservation [int] stepHolds=smmRPReservations();
   foreach ring, token in tokens {
    string key=smmMayamSymbol(token,ring);
    if ((","+get_property("_mayamSymbolsUsed")+",").contains_text(","+key+",")) abort("Mayam symbol was consumed before its planned use.");
    if (smmRPSpendable("mayam."+key,smmRPOwner(),stepPools,stepHolds)<1) abort("Mayam symbol is reserved for another task.");
    if (key=="clock") advGain+=5;
    if (key=="chair") restGain+=5;
    if (key=="fur") xpGain+=100;
   }
   if (!cli_execute("mayam rings "+combination)) abort("Mayam ring command failed; remaining combinations were not attempted.");
   foreach ring, token in tokens if (!(","+get_property("_mayamSymbolsUsed")+",").contains_text(","+smmMayamSymbol(token,ring)+",")) abort("Mayam command did not confirm its selected symbols.");
  }
  if (handling_choice() && last_choice()==1527) visit_url("main.php");
  visit_url("familiar.php");
  if (current_round()>0 || handling_choice()) abort("Mayam complete plan ended inside an unexpected encounter; no legacy fallback was attempted.");
  boolean confirmed=smmRPEpoch()==epoch && total_turns_played()==turns && my_adventures()==adventures+advGain
      && my_meat()>=meat+row.meat && smmMayamMpConfirmed(row.rings,mp,my_mp()) && get_property("_mayamRests").to_int()==rests+restGain
      && my_familiar()==row.companion && smmMayamXpConfirmed(xp,my_familiar().experience,xpGain);
  foreach it, quantity in products if (item_amount(it.to_item())<beforeItems[it]+quantity) confirmed=false;
  foreach buff, duration in effects if (have_effect(buff.to_effect())<beforeEffects[buff]+duration) confirmed=false;
  // Every symbol of the plan was confirmed used above, so nothing is left for
  // the established choices and an abort here would only end the day's run.
  if (!confirmed) print("Mayam: complete plan "+id+" used all its symbols, but its resource/reward receipts did not all match. Nothing more was attempted; compare the rewards with the plan's evidence.","orange");
  else print("Mayam: confirmed complete plan "+id+"; forecast "+row.net+" versus baseline "+rows["baseline"].net+". Observed rewards are separate from this forecast.","blue");
  return true;
 } finally {
  if (handling_choice() && last_choice()==1527) visit_url("main.php");
  set_property("choiceAdventure1527",choice); set_property("choiceAdventureScript",script);
 }
}
