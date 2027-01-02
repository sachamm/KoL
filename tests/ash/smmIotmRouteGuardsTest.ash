import <smmIotmRoute.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }

// #774: use synthetic inventory on either side of the logged-out transfer.
void checkDepositBatch(item it, int keep, int floorCopies) {
 string pool="route.item."+it.to_int();
 int inventory=8;
 SmmMuseumGoal goal; goal.known=true; goal.tenth=10; goal.first_minimum=12; goal.first=15;
 smmMuseumTestMode=true; smmMuseumCacheOnly=true; smmIRMarketTestMode=true; smmIRPropTestMode=true;
 smmMuseumGoals[it]=goal; smmMuseumKeeps[it]=keep; smmIRTestStock[it]=inventory;
 smmIRTestProps["smm.IR.keepItem."+it.to_int()]=keep.to_string();
 smmMuseumTestSettings[kSmmPXHeldKey]=floorCopies.to_string();
 smmCraftFileOverride="offline-route-deposit";
 try {
  int eligible=smmMuseumDepositAmountFrom(inventory,smmMuseumDepositKeep(it),0,goal.first);
  check(eligible==inventory-keep-floorCopies,"the operating keep and any pickaxe floor stay out of the deposit");
  smmIRAddMuseumDeposit(it,eligible);
  SmmRPResource [string] pools=smmIRResources();
  check(pools[pool].known && pools[pool].label=="Owned ingredient: "+it,"the route resolves "+pool+" by item ID");
  pools[pool]=smmIRItemPool(it,inventory);
  check(pools[pool].remaining==inventory-keep,"the shared ingredient pool keeps its own reserve");
  SmmRPReservation [int] holds;
  SmmRPPlan plan=smmRPSolve(smmIRActions,pools,holds,new SmmRPContext(smmIROwner,0,true,0,20000));
  string next=smmIRNext(plan.quantity);
  check(plan.valid && next=="2026-11.00-display."+it.to_int() && plan.quantity[next]==eligible,"the solver selects the eligible stack");
  if (next=="") return;
  SmmIRWork work=smmIRCopyWork(smmIRWorkers[next]);
  int units=smmIRPrepareBatch(work,plan.quantity[next]);
  check(smmIRBatchable(work.kind) && units>1 && units==eligible && work.option==units,"one deposit worker receives every planned copy");
  string before=smmIRStateSignature();
  smmIRTestStock[it]-=units;
  string after=smmIRStateSignature();
  string [string] state;
  SmmIRResult result;
  result.success=smmMuseumFinishDeposit(state,"",it,units,true,0,units,inventory,inventory-units);
  check(result.success && smmCraftFixturePrefs["smm.IR.lastMuseumDeposit"]==it.to_int()+":"+units+";","the receipt records the whole transfer once");
  smmIRPoolsBefore[pool]=pools[pool]; smmIRPoolsAfter[pool]=smmIRItemPool(it,inventory-units);
  check(before!=after && smmIRMaterialChange(next,units,result,before,after,plan.quantity)=="","an exact batch leaves the remaining plan valid");
  smmIRPoolsAfter[pool].remaining+=1;
  check(smmIRMaterialChange(next,units,result,before,after,plan.quantity).contains_text(pool),"a short debit still requires replanning");
 } finally {
  smmIRClearCandidates(); clear(smmIRPoolsBefore); clear(smmIRPoolsAfter);
  smmCraftFileOverride=""; clear(smmCraftFixturePrefs);
  smmMuseumTestMode=false; smmMuseumCacheOnly=false; smmIRMarketTestMode=false; smmIRPropTestMode=false;
  remove smmMuseumGoals[it]; remove smmMuseumKeeps[it]; remove smmMuseumTestSettings[kSmmPXHeldKey];
  remove smmIRPrices[it]; remove smmIRReplacementPrices[it]; remove smmIRMarkets[it]; remove smmIRTestStock[it]; clear(smmIRTestProps);
 }
}

void checkSpadeContext() {
 smmIRPropTestMode=true;
 location shrine=$location[An Overgrown Shrine (Northeast)];
 location garden=$location[Your Mushroom Garden];
 SmmIRWork visit; visit.kind="garden.mushroom"; visit.foe=$monster[piranha plant];
 SmmIRWork farm; farm.kind="farm"; farm.zone=shrine;
 smmIRTestProps["lastAdventure"]=shrine.to_string();
 check(!smmIRDigReady(shrine,20),"restored lastAdventure alone cannot authorize a dig");
 smmIRRecordDigZone(farm,true,0,20);
 check(!smmIRDigReady(shrine,20),"no observed zone turn");
 smmIRRecordDigZone(farm,true,1,20);
 check(smmIRDigReady(shrine,20),"a real shrine visit remains eligible");
 check(!smmIRDigReady(shrine,21),"a later turn expires the receipt");
 smmIRRecordDigZone(visit,false,0,20);
 check(!smmIRDigReady(shrine,20),"a missed mushroom visit invalidates the restored shrine");
 smmIRTestProps["lastAdventure"]=garden.to_string();
 smmIRRecordDigZone(visit,true,0,20);
 check(!smmIRDigReady(garden,20),"missing garden confirmation");
 smmIRTestProps["_mushroomGardenVisited"]="true";
 smmIRRecordDigZone(visit,true,0,20);
 smmIRTestProps["_archSpadeDigs"]="10";
 check(smmIRDigReady(garden,20),"confirmed free garden visit allows the eleventh dig");
 smmIRTestProps["_archSpadeDigs"]="11";
 check(!smmIRDigReady(garden,20),"no twelfth dig");
 smmIRTestProps["_archSpadeDigs"]="0";
 smmIRTestProps["_smm.IR.digPending"]="true";
 check(!smmIRDigReady(garden,20),"a rolled-back counter cannot retry an uncertain dig");
 smmIRTestProps["_smm.IR.digPending"]="false";
 smmIRTestProps["lastAdventure"]=shrine.to_string();
 check(!smmIRDigReady(garden,20) && !smmIRDigReady(shrine,20),"changed location invalidates the planned dig");
 smmIRTestProps["lastAdventure"]=garden.to_string();
 smmIRTestProps["_lastCombatStarted"]="later";
 check(!smmIRDigReady(garden,20),"a later free fight expires the garden visit");
 clear(smmIRTestProps); smmIRPropTestMode=false; smmIRDigZone=$location[none];
}

void main() {
 checkSpadeContext();
 // #448: the mushroom garden worker owes the Mushy Center after the free fight.
 check(smmIRMushroomReady(false,false,10,100,500,1000),"a sober character with the day's visit open gets the mushroom candidate");
 check(!smmIRMushroomReady(false,true,10,100,500,1000),"an overdrunk character gets no mushroom candidate: the garden is a zone");
 check(!smmIRMushroomReady(true,false,10,100,500,1000),"a recorded visit ends the day's mushroom candidate");
 check(!smmIRMushroomReady(false,false,0,100,500,1000) && !smmIRMushroomReady(false,false,10,29,500,1000) && !smmIRMushroomReady(false,false,10,100,300,1001),"no adventures, low MP or low HP still hold the fight back");
 check(smmIRMushroomChoiceOwed(false,1,0,true),"after a clean free fight the Mushy Center is still owed in the same action");
 check(!smmIRMushroomChoiceOwed(true,1,0,true),"a first adventure that was already the Mushy Center is not repeated");
 check(!smmIRMushroomChoiceOwed(false,0,0,true),"no recorded garden fight (another encounter took the adventure) means no second adventure");
 check(!smmIRMushroomChoiceOwed(false,1,1,true),"a first adventure that cost a turn is not followed by another");
 check(!smmIRMushroomChoiceOwed(false,1,0,false),"an open encounter or a defeat ends the worker after the fight");
 SmmIRWork mushroom; mushroom.kind="garden.mushroom"; mushroom.option=1; mushroom.expected_adventures=7;
 check(!smmIRGardenDispatch(mushroom),"without an installed mushroom garden the worker adventures nowhere");

 // #449: a saved outfit with no route active and no encounter open is stale.
 check(smmIRStaleGearLock("","active=1|",false),"a saved outfit with no active route and no encounter is recoverable");
 check(!smmIRStaleGearLock("","active=1|",true),"an open choice or fight keeps the saved outfit waiting");
 check(!smmIRStaleGearLock("20261223:231","active=1|",false),"a running route's saved outfit is not stale");
 check(!smmIRStaleGearLock("","",false),"nothing saved means nothing to recover");
 check(!smmIRChoiceConfigured(1557,"1") && !smmIRChoiceConfigured(1562,"1"),"the Peridot worker's own choices are never automated from settings");
 check(smmIRChoiceConfigured(163,"4"),"an ordinary choice with a configured option is resolved as adv1 would");
 check(!smmIRChoiceConfigured(163,"") && !smmIRChoiceConfigured(163,"0") && !smmIRChoiceConfigured(0,"1"),"an unconfigured or manual choice is left open for the route to report");

 // #452: only Beaten Up gained during a worker is that worker's defeat.
 check(!smmIRNewDefeat(3,3) && !smmIRNewDefeat(3,2) && !smmIRNewDefeat(0,0),"Beaten Up left over from before an action does not blame it");
 check(smmIRNewDefeat(0,3) && smmIRNewDefeat(3,6),"a defeat adds turns, also on top of an earlier one");
 SmmIRWork deposit; deposit.kind="museum.deposit"; deposit.product=$item[seal tooth]; deposit.option=1;
 check(!smmIRMayFight(deposit) && !smmIRFightDeferred(deposit,3),"a Display Case deposit still runs while Beaten Up");
 SmmIRWork fight; fight.kind="locket"; fight.foe=$monster[fluffy bunny];
 check(smmIRFightDeferred(fight,3) && !smmIRFightDeferred(fight,0),"a named monster waits for Beaten Up to clear, and only then");
 SmmIRWork farm; farm.kind="farm"; farm.zone=$location[Noob Cave];
 SmmIRWork paid; paid.kind="more.cast"; paid.allowed_turns=1;
 check(smmIRFightDeferred(farm,1) && smmIRFightDeferred(paid,1),"zone work and paid turns wait as well");
 SmmIRWork dig; dig.kind="spade"; dig.zone=$location[Noob Cave];
 check(!smmIRFightDeferred(dig,3),"a spade item dig only reads its zone and is not a fight");
 dig.foe=$monster[fluffy bunny];
 check(smmIRFightDeferred(dig,3),"the spade's skeleton fight waits like any other");

 // #451: a short KoLmafia readback is judged on the game's recount.
 check(smmMuseumDepositConfirmed(4,1057,1061,37,33),"a recount showing the copies in the case and gone from inventory confirms the deposit");
 check(smmMuseumDepositConfirmed(4,1057,1065,37,29),"more than the expected change still confirms it");
 check(!smmMuseumDepositConfirmed(4,1057,1058,37,33),"a case that did not gain the copies is not a deposit");
 check(!smmMuseumDepositConfirmed(4,1057,1061,37,37),"copies still in inventory are not a deposit");
 check(!smmMuseumDepositConfirmed(0,1057,1057,37,37),"an empty transfer is never confirmed");
 check(!smmMuseumDeposit($item[seal tooth],1),"logged out, no deposit is requested or reported");
 checkDepositBatch($item[seal-clubbing club],2,0);
 checkDepositBatch(to_item(12415),1,3);

 // #646: the Sword's excluded targets, and Feel Envy on the overdressed demon.
 monster demon=$monster[overdressed demon];
 boolean [int] excluded=smmIRSeedExcluded("2552, 1430");
 check(count(excluded)==2 && excluded[demon.to_int()] && excluded[1430],"two monster numbers are excluded, with or without a space");
 check(count(smmIRSeedExcluded(""))==0 && count(smmIRSeedExcluded("overdressed demon"))==0 && count(smmIRSeedExcluded("0,-5"))==0,"an empty or malformed setting excludes nothing");
 check(smmIRSeedOldValue(demon,excluded)==0,"an excluded current target is worth nothing, so another target beats it");
 check(smmIRSeedOldValue($monster[none],excluded)==0,"no current target is worth nothing either");
 check(smmIREnvyWanted(demon,"locket",$familiar[none],true,0) && smmIREnvyWanted(demon,"locket",$familiar[none],true,2),"a locket fight with the overdressed demon gets Feel Envy while a cast is left");
 check(!smmIREnvyWanted(demon,"locket",$familiar[none],true,3) && !smmIREnvyWanted(demon,"locket",$familiar[none],false,0),"not after the third cast, and not without the skill");
 check(!smmIREnvyWanted(demon,"sword.seed",$familiar[none],true,0) && !smmIREnvyWanted(demon,"locket",$familiar[Sword of S Words],true,0),"not in a seed fight or with the Sword out, whose target's items would drop");
 check(!smmIREnvyWanted($monster[crate],"locket",$familiar[none],true,0) && !smmIREnvyWanted($monster[abdominous demon],"locket",$familiar[none],true,0),"no other monster gets a cast");
 check(smmIREnvyPrefix(demon)=="","nothing is queued outside a running route");
 item box=$item[boxed Hell's Bell Choir]; boolean [item] made;
 foreach i, it in iotmItems()[box] made[it]=true;
 check(count(made)==18 && made[$item[Hell's Bell Choir]] && made[$item[Discuit]] && made[$item[Hellish lip coil]] && made[$item[black sunglasses case]],"the box holds the Choir, its 16 products and the case");
 check(!made[$item[black sunglasses]],"the untradeable sunglasses do not count as bought with the box");

 // #590: a chest worker can use a paused key when exactly one is held.
 item key=$item[black thorn key];
 // Section 7: keepItem 0 for the consumed ones, or the default keep refuses the
 // last key. Settings do not exist logged out, so both readers get it directly.
 smmIRPropTestMode=true; smmIRTestProps["smm.IR.keepItem."+key.to_int()]="0";
 smmMuseumKeeps[key]=0;
 smmMuseumTestMode=true;
 SmmMuseumGoal keyGoal; keyGoal.known=true; keyGoal.first=12; keyGoal.first_minimum=2; keyGoal.tenth=2;
 smmMuseumGoals[key]=keyGoal;
 smmMuseumTestDisplay[key]=0; smmMuseumTestHeld[key]=1;
 smmMuseumTestPause[key.to_int()]="off"; // the key is paused by default (#596)
 try {
  check(smmMuseumNeedsCopy(key),"unpaused, the one key is wanted for the case");
  smmMuseumTestPause[key.to_int()]="all";
  check(smmIRConsumeKeep(key)==0 && 1-smmIRConsumeKeep(key)>=1,"paused with keepItem 0, the one held key is not kept back");
  check(!smmMuseumNeedsCopy(key),"and the case needs no key, so no replacement price is asked for");
  smmIRReplacementPrices[key]=0;
  check(!smmMuseumNeedsCopy(key) || smmIRReplacementPrices[key]>0,"so the chest worker may use it even with no replacement price");
 } finally {
  smmIRPropTestMode=false; clear(smmIRTestProps); remove smmMuseumKeeps[key]; remove smmIRReplacementPrices[key];
  clear(smmMuseumTestPause); remove smmMuseumGoals[key]; remove smmMuseumTestDisplay[key]; remove smmMuseumTestHeld[key];
  smmMuseumTestMode=false;
 }

 // #822: Display Case museum.deposit actions never evict real economic IoTM actions under the 60-action cap.
 {
  SmmRPAction [string] acts; SmmIRWork [string] wks; float [string] sc;
  for i from 1 to 65 {
   string id = "2026-11.00-display." + i;
   SmmRPAction a; a.description = "deposit " + i; acts[id] = a;
   SmmIRWork w; w.kind = "museum.deposit"; wks[id] = w;
   sc[id] = 1000000.0 + i; // high artificial rank utility
  }
  for i from 1 to 5 {
   string id = "2025-12.econ." + i;
   SmmRPAction a; a.description = "econ " + i; acts[id] = a;
   SmmIRWork w; w.kind = "baseball"; wks[id] = w;
   sc[id] = 500.0 + i; // real economic action with lower raw score than deposit rank utility
  }
  boolean didPrune = smmIRPruneActions(acts, wks, sc, 60);
  boolean allEconKept = true;
  for i from 1 to 5 if (!(acts contains ("2025-12.econ." + i))) allEconKept = false;
  check(didPrune && count(acts) == 60 && allEconKept,
   "#822 smmIRPruneActions keeps all 5 economic IoTM actions and fills remaining 55 slots with top deposits");
  // When economic actions alone exceed 60, keep top 60 economic actions and drop all deposits
  SmmRPAction [string] acts2; SmmIRWork [string] wks2; float [string] sc2;
  for i from 1 to 65 {
   string id = "2025-12.econ." + i;
   SmmRPAction a; a.description = "econ " + i; acts2[id] = a;
   SmmIRWork w; w.kind = "baseball"; wks2[id] = w;
   sc2[id] = i.to_float();
  }
  for i from 1 to 5 {
   string id = "2026-11.00-display." + i;
   SmmRPAction a; a.description = "dep " + i; acts2[id] = a;
   SmmIRWork w; w.kind = "museum.deposit"; wks2[id] = w;
   sc2[id] = 1000000.0 + i;
  }
  boolean didPrune2 = smmIRPruneActions(acts2, wks2, sc2, 60);
  check(didPrune2 && count(acts2) == 60 && !(acts2 contains "2025-12.econ.1") && !(acts2 contains "2025-12.econ.5")
   && (acts2 contains "2025-12.econ.6") && (acts2 contains "2025-12.econ.65") && !(acts2 contains "2026-11.00-display.5"),
   "#822 smmIRPruneActions keeps top 60 economic actions and drops lowest economic + all deposits when econ > 60");
  // Infeasible economic actions pinned below -1e11 drop BEFORE Display Case deposits
  SmmRPAction [string] acts3; SmmIRWork [string] wks3; float [string] sc3;
  for i from 1 to 60 {
   string id = "2026-11.00-display." + i;
   SmmRPAction a; a.description = "dep " + i; acts3[id] = a;
   SmmIRWork w; w.kind = "museum.deposit"; wks3[id] = w;
   sc3[id] = 1000.0 + i;
  }
  SmmRPAction deadA; deadA.description = "over budget"; acts3["2025-12.dead"] = deadA;
  SmmIRWork deadW; deadW.kind = "farm"; wks3["2025-12.dead"] = deadW;
  sc3["2025-12.dead"] = -1000000000000.0;
  boolean didPrune3 = smmIRPruneActions(acts3, wks3, sc3, 60);
  check(didPrune3 && count(acts3) == 60 && !(acts3 contains "2025-12.dead") && (acts3 contains "2026-11.00-display.1"),
   "#822 smmIRPruneActions drops infeasible (-1e12) economic actions before Display Case deposits");
 }

 if (failures==0) print("PASS smmIotmRouteGuardsTest: "+checks+" checks");
 else print("FAILED smmIotmRouteGuardsTest: "+failures+" of "+checks);
}
