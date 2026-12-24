import <smmUnrestricted.ash>
int checks;
int failures;
int refuseCastCalls;
int refuseBuyCalls;
boolean smmTestRefuseCast(skill sk) { refuseCastCalls += 1; return false; }
int smmTestRefuseBuy(int quantity, item it, int requested) { refuseBuyCalls += 1; return 0; }
int ownedDailyUses;
item lastOwnedDailyUse;
boolean smmTestOwnedDailyUse(item it) { ownedDailyUses += 1; lastOwnedDailyUse = it; return true; }
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 check(smmSynthesisWithinCost(30,1,300,0,10),"a complete thirty-turn cast can exactly meet its cost ceiling");
 check(!smmSynthesisWithinCost(30,1,301,0,10),"a candy pair above the ceiling is refused");
 check(!smmSynthesisWithinCost(1,1,300,0,10) && smmSynthesisWithinCost(1,1,10,0,10),"a final partial cast is charged only against its useful requested duration");
 check(smmSynthesisWithinCost(1000,1,300,0,10) && !smmSynthesisWithinCost(1000,1,301,0,10),"a long request does not amortize one cast over more than thirty turns");
 check(!smmSynthesisWithinCost(30,0,1,0,10) && !smmSynthesisWithinCost(0,1,1,0,10),"unavailable spleen and already-satisfied requests authorize no cast");
 check(!smmSynthesisWithinCost(30,1,1,0,0) && !smmSynthesisWithinCost(30,1,-1,0,10),"disabled and unknown prices do not authorize consumption");
 check(!smmSynthesisWithinCost(30,1,300,1,10) && smmSynthesisWithinCost(30,1,200,100,10),"the configured spleen opportunity value counts with candy cost");
 check(smmSynthesisWithinCost(30,1,1000000000.0,0,100000000),"large explicit ceilings do not overflow integer multiplication");
 check(!smmSynthesizeWithinCost($effect[Synthesis: Greed],100,10),"a logged-out synthesis call never sources candy or spends spleen");
 check(smmRemainingPoolGames(0,false,false,false)=="pool aggressive, strategic, stylish","a fresh day preserves all three original stances");
 check(smmRemainingPoolGames(1,true,false,false)=="pool strategic, stylish","a partial day fills the two absent buffs without exceeding its cap");
 check(smmRemainingPoolGames(2,true,true,false)=="pool stylish","the final game fills the absent buff");
 check(smmRemainingPoolGames(2,false,true,true)=="pool aggressive","prior games need not have been played in the default order");
 check(smmRemainingPoolGames(0,true,true,true)=="pool aggressive, strategic, stylish","spare games can extend existing buffs once each");
 check(smmRemainingPoolGames(3,false,false,false)=="" && smmRemainingPoolGames(4,false,false,false)=="","an exhausted counter never submits a pool command");
 check(smmRemainingPoolGames(-1,false,false,false)=="","an invalid counter does not invent four games");
 int beforeTurns=total_turns_played(); int beforeMeat=my_meat();
 burnBuffs();
 check(total_turns_played()==beforeTurns && my_meat()==beforeMeat,"logged-out daily buff calls stop before any game action");
 int [item] zapBefore; zapBefore[$item[tiny plastic accordion thief]]=3; zapBefore[$item[seal tooth]]=1;
 int [item] zapAfter; zapAfter[$item[tiny plastic accordion thief]]=2; zapAfter[$item[seal tooth]]=1; zapAfter[$item[tiny plastic hermit]]=1;
 int [item] zapGains=smmZapGains(zapBefore,zapAfter,$item[tiny plastic accordion thief]);
 check(count(zapGains)==1 && zapGains[$item[tiny plastic hermit]]==1,"the zap result comes from the inventory change (2026-12-07 printed none)");
 // Free-crafting screen before any mall search.
 check(freeCraftingScreenOut(100,125) && !freeCraftingScreenOut(100,124),"a batch is screened out only when its value is at least a fifth under its cost");
 check(!freeCraftingScreenOut(0,1000) && !freeCraftingScreenOut(100,0),"an unknown value or cost never screens a recipe out");
 check(freeCraftingScreenUnitCost(500,200)==200 && freeCraftingScreenUnitCost(100,200)==100 && freeCraftingScreenUnitCost(0,200)==200 && freeCraftingScreenUnitCost(0,0)==0,"an NPC price beats a dearer saved price; neither known is unknown");
 check(freeCraftingNpcStocked(50,50) && freeCraftingNpcStocked(40,70) && !freeCraftingNpcStocked(0,50) && !freeCraftingNpcStocked(80,70),"an NPC store at or under the quoted price counts as stocked without a mall search");
 check(freeCraftingNpcPremium(100,90)==10 && freeCraftingNpcPremium(90,90)==-1 && freeCraftingNpcPremium(0,90)==-1,"a thin mall under the NPC price falls back to the NPC store at the difference; with no dearer NPC the recipe is turned down");
 check(freeCraftingIngredientCost(100,90,3,1)==290 && freeCraftingIngredientCost(100,90,2,5)==180 && freeCraftingIngredientCost(100,100,3,0)==300,"missing copies cost the buy price, copies on hand their mall value");
 int [item] none;
 check(!freeCraftingHistoricallyUnprofitable($item[seal tooth],1,none),"a recipe with no known ingredient cost is never screened out");
 check(!smmTrySkillBuff($skill[Visit your Favorite Bird]),"optional bird buff returns false without aborting when unavailable");
 check(smmTrySkillBuff($skill[none],1) && smmTrySkillBuff($skill[Visit your Favorite Bird],0),"no-op skill buff requests succeed without casting");
 check(smmBuffReachableDuration(100, 50, max(0, 6 - 6), 10) == 50 && smmBuffReachableDuration(100, 0, max(0, 6 - 5), 10) == 10, "Seek Out a Bird caps at 6 daily casts instead of escalating to 320+ MP");
 string savedCastAdapter = smmRPCastAdapter;
 refuseCastCalls = 0;
 try {
  smmRPCastAdapter = "smmTestRefuseCast";
  check(!smmTrySkillBuffOwned($skill[Visit your Favorite Bird], 1, true) && refuseCastCalls == 1, "refused cast adapter returns false without aborting");
 } finally {
  smmRPCastAdapter = savedCastAdapter;
 }
 string savedBuyAdapter = smmAcquisitionBuyAdapter;
 string savedOwnedDailyUseHook = smmOwnedDailyUseHook;
 refuseBuyCalls = 0;
 try {
  smmAcquisitionBuyAdapter = "smmTestRefuseBuy";
  check(!smmUseOwnedDailyItem($item[portable steam unit], false) && refuseBuyCalls == 0, "unowned portable steam unit never triggers acquisition buy");
  check(!smmUseOwnedDailyItem($item[lodestone], false) && refuseBuyCalls == 0, "unowned lodestone never triggers acquisition buy");
  check(!smmUseOwnedDailyItem($item[portable steam unit], true) && refuseBuyCalls == 0, "already-used daily item is skipped without buying");
  // #168: an owned copy is used directly. Before, museumSafeUse took the
  // single-use-flagged steam unit as spending its Museum copy and bought a
  // ~1M Meat replacement through the adapter first.
  smmOwnedDailyUseHook = "smmTestOwnedDailyUse";
  ownedDailyUses = 0;
  check(smmUseOwnedDailyItem($item[portable steam unit], false, 1) && ownedDailyUses == 1 && lastOwnedDailyUse == $item[portable steam unit] && refuseBuyCalls == 0, "an owned portable steam unit is used without any acquisition or Museum replacement buy");
  check(smmUseOwnedDailyItem($item[lodestone], false, 1) && ownedDailyUses == 2 && lastOwnedDailyUse == $item[lodestone] && refuseBuyCalls == 0, "an owned lodestone is used without any acquisition");
  check(!smmUseOwnedDailyItem($item[portable steam unit], true, 1) && !smmUseOwnedDailyItem($item[portable steam unit], false, 0) && ownedDailyUses == 2 && refuseBuyCalls == 0, "a used or unowned daily item reaches neither the use nor a buy");
 } finally {
  smmAcquisitionBuyAdapter = savedBuyAdapter;
  smmOwnedDailyUseHook = savedOwnedDailyUseHook;
 }
 if (failures==0) print("PASS smmDailyBuffsTest: "+checks+" checks");
 else print("FAILED smmDailyBuffsTest: "+failures+" of "+checks);
}
