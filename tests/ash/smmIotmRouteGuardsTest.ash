import <smmIotmRoute.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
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

 if (failures==0) print("PASS smmIotmRouteGuardsTest: "+checks+" checks");
 else print("FAILED smmIotmRouteGuardsTest: "+failures+" of "+checks);
}
