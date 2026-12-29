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
// #759: scripted chooser and attempts for the free-crafting loop.
FreeCraftingChoice [int] fcChoices; // offered in order, skipping rejected recipes
string [item] fcOutcomes;
string fcTrail;
boolean fcInigos;
boolean fcCastNeeded;
FreeCraftingChoice smmTestFcChooser(int [item] yields, int [item] prices) {
 FreeCraftingChoice none;
 if (fcCastNeeded && !freeCraftingAssumeInigos) return none;
 foreach i, c in fcChoices if (!(freeCraftingRejected contains c.result)) return c;
 return none;
}
string smmTestFcAttempt(FreeCraftingChoice choice, boolean castInigos, int [item] prices, int [item] receipt) {
 fcTrail += (castInigos ? "+" : "") + choice.result.to_int() + ":" + fcOutcomes[choice.result] + " ";
 if (castInigos && fcOutcomes[choice.result] == "made") fcCastNeeded = false;
 if (fcOutcomes[choice.result] == "made") { receipt[choice.result] += 1; freeCraftingRejected[choice.result] = true; }
 return fcOutcomes[choice.result];
}
FreeCraftingChoice smmTestFcCostly(int [item] yields, int [item] prices) {
 FreeCraftingChoice none;
 int [int] costs = {6000,3999,4001,1};
 foreach i, cost in costs {
  FreeCraftingChoice c; c.result = to_item(i + 1); c.quantity = 1; c.purchaseCost = cost;
  if (!(freeCraftingRejected contains c.result)) return c;
 }
 return none;
}
string smmTestFcWaste(FreeCraftingChoice choice, boolean castInigos, int [item] prices, int [item] receipt) {
 fcTrail += choice.result.to_int() + " ";
 return freeCraftingSkip(to_int(choice.purchaseCost));
}
int [item] fcNeeds;
int smmTestFcNeed(item result) { return fcNeeds[result]; }
boolean smmTestFcInigos() { return fcInigos; }
int [item] smmTestFcRun(string outcomes, int maxCrafts, boolean castNeeded, boolean inigos) {
 clear(fcChoices); clear(fcOutcomes); clear(freeCraftingRejected);
 fcTrail = ""; fcCastNeeded = castNeeded; fcInigos = inigos;
 foreach i, o in split_string(outcomes, ",") {
  item it = to_item(i + 1);
  FreeCraftingChoice c; c.result = it; c.quantity = 1; c.turns = 1;
  fcChoices[i] = c; fcOutcomes[it] = o;
 }
 int [item] none; int [item] receipt;
 freeCraftingRun(none, maxCrafts, receipt);
 return receipt;
}
void smmTestFcScreen() {
 item kilt = $item[furry kilt];
 item pants = $item[furry pants];
 item reserved = $item[seal tooth];
 item spare = $item[map to Madness Reef]; // non-displayable, no Museum reserve
 int [item] yields; int [item] prices;
 yields[kilt] = 1;
 freeCraftingTestInputs[kilt,reserved] = 1;
 freeCraftingTestInputs[kilt,spare] = 1;
 boolean fixtureBefore = smmPGFixtureMode;
 string fileBefore = smmPGFileOverride;
 boolean loadedBefore = smmMuseumStoreLoaded;
 smmPGFixtureMode = true;
 smmPGFileOverride = "smm-pricegun-fc-test.txt";
 smmMuseumStoreLoaded = true;
 int requests = smmPGRequests;
 int lookups = smmMuseumLookupsUsed();
 try {
  check(!freeCraftingInputsKnown(freeCraftingTestInputs[kilt]),"an unseen ingredient needs a ranking before it can be spent");
  check(bestFreeCraftingChoice(yields,prices).result == $item[none] && !smmMuseumStored(reserved),"no ranking fetched for an unseen ingredient");
  smmMuseumStore[reserved.to_int()] = new SmmMuseumEntry(1,1,0,0,"1. Collector: 100, ");
  check(freeCraftingInputsKnown(freeCraftingTestInputs[kilt]) && !freeCraftingInputsSpare(freeCraftingTestInputs[kilt]),"the stored ranking reserves the ingredient");
  check(bestFreeCraftingChoice(yields,prices).result == $item[none] && count(prices)==0 && count(freeCraftingStockChecks)==0
   && smmPGRequests==requests && count(freeCraftingSalePrices)==0 && smmMuseumLookupsUsed()==lookups && count(freeCraftingCollectionTargets)==0,
   "unspare inputs skip mall quotes, depth, Pricegun and Museum for sale and collection");

  clear(freeCraftingTestInputs);
  yields[pants] = 1;
  prices[spare] = 100;
  freeCraftingStockChecks[spare,100] = true;
  foreach it in yields {
   freeCraftingTestInputs[it,spare] = 1;
   prices[it] = it == kilt ? 400 : 600;
   freeCraftingStockChecks[it,prices[it]] = true;
   freeCraftingSalePrices[it] = it == kilt ? 400 : 500;
   freeCraftingSalesUnits[it] = 14;
   freeCraftingSalesDays[it] = 14;
  }
  FreeCraftingChoice best = bestFreeCraftingChoice(yields,prices);
  check(best.result==pants && !best.forDisplayCase && best.score==400 && best.profitPerTurn==400 && best.purchaseCost==0,
   "spare recipes rank by supported sale price less ingredient cost");
  freeCraftingSalesDays[pants] = 6;
  smmMuseumGoals[pants] = new SmmMuseumGoal(true,111,101,1,111);
  best = bestFreeCraftingChoice(yields,prices);
  check(best.result==pants && best.forDisplayCase && best.score==400 && best.collectionTarget==111 && best.collectionNeed==111,
   "a needed copy can still beat the best regular sale using the supported savings");
  freeCraftingRejected[pants] = true;
  remove prices[pants];
  best = bestFreeCraftingChoice(yields,prices);
  check(best.result==kilt && best.score==300 && !(prices contains pants),"a rejected winner is skipped before quoting it again");
 } finally {
  clear(freeCraftingTestInputs); clear(freeCraftingRejected); clear(freeCraftingStockChecks);
  clear(freeCraftingSalePrices); clear(freeCraftingSalesUnits); clear(freeCraftingSalesDays);
  remove smmMuseumGoals[pants]; clear(freeCraftingCollectionTargets);
  remove smmMuseumStore[reserved.to_int()]; smmMuseumStoreLoaded = loadedBefore;
  smmPGFixtureMode = fixtureBefore; smmPGFileOverride = fileBefore;
 }
}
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
 // #759: one failed recipe no longer ends the night's free crafting.
 string fcChooserBefore = freeCraftingChooser; string fcAttempterBefore = freeCraftingAttempter; string fcInigosBefore = freeCraftingInigosCheck;
 try {
  freeCraftingChooser = "smmTestFcChooser"; freeCraftingAttempter = "smmTestFcAttempt"; freeCraftingInigosCheck = "smmTestFcInigos";
  int [item] fcMade = smmTestFcRun("skip,made,made", 9, false, false);
  check(fcTrail == "1:skip 2:made 3:made " && count(fcMade) == 2,"a recipe that can't be made is dropped and the next ones are crafted: " + fcTrail);
  fcMade = smmTestFcRun("made,stop,made", 9, false, false);
  check(fcTrail == "1:made 2:stop " && count(fcMade) == 1,"an unexpected result ends the run: " + fcTrail);
  fcMade = smmTestFcRun("made,made,made", 2, false, false);
  check(count(fcMade) == 2,"the craft bound holds");
  string fcMany = "skip"; for i from 2 to 30 fcMany += ",skip";
  fcMade = smmTestFcRun(fcMany, 99, false, false);
  check(count(freeCraftingRejected) == kFreeCraftingMaxFailures && count(fcMade) == 0,"failures are bounded");
  fcMade = smmTestFcRun("skip,made,made", 9, true, true);
  check(fcTrail == "+1:skip +2:made 3:made ","Inigo's is offered to the craft that needs it, and to none after its turns arrive: " + fcTrail);
  check(!freeCraftingAssumeInigos,"the assumed cast never outlives the choice");
  fcMade = smmTestFcRun("made", 9, true, false);
  check(fcTrail == "" && count(fcMade) == 0,"without a cast left, nothing needing one is tried");
  fcMade = smmTestFcRun("stop", 9, true, true);
  check(fcTrail == "+1:stop ","a refused cast ends the run");
  // Buying stops before the waste limit is passed, not after.
  freeCraftingChooser = "smmTestFcCostly"; freeCraftingAttempter = "smmTestFcWaste";
  clear(freeCraftingRejected); fcTrail = ""; fcInigos = false;
  int [item] fcNoYields; int [item] fcNoReceipt;
  freeCraftingRun(fcNoYields, 9, fcNoReceipt);
  check(fcTrail == "1 2 4 " && freeCraftingWasted == kFreeCraftingMaxCost,"with 9,999 Meat wasted, a 4,001 Meat recipe is not bought but a 1 Meat one is: " + fcTrail + freeCraftingWasted);
 } finally { freeCraftingChooser = fcChooserBefore; freeCraftingAttempter = fcAttempterBefore; freeCraftingInigosCheck = fcInigosBefore; clear(freeCraftingRejected); }
 check(freeCraftingOutcome(true,1,1,true)=="made" && freeCraftingOutcome(true,3,1,true)=="made","a craft paid by a free turn counts");
 check(freeCraftingOutcome(true,1,0,true)=="stop","a craft that used no free turn stops the run");
 check(freeCraftingOutcome(false,0,0,false)=="skip","a refused craft that moved nothing may be skipped");
 check(freeCraftingOutcome(false,1,1,true)=="stop" && freeCraftingOutcome(false,0,1,false)=="stop" && freeCraftingOutcome(false,0,0,true)=="stop" && freeCraftingOutcome(true,0,0,false)=="stop","any half-done craft stops the run");
 check(freeCraftingReadyFrom(1,0,1,1) && !freeCraftingReadyFrom(0,0,1,1) && !freeCraftingReadyFrom(1,1,1,1) && !freeCraftingReadyFrom(1,0,2,3),"ready means a turn covered in full and the whole batch creatable");
 check(freeCraftingInigosReady(4,true,0) && !freeCraftingInigosReady(5,true,0) && !freeCraftingInigosReady(0,false,0) && !freeCraftingInigosReady(0,true,1),"Inigo's waits until the general charges are gone");
 check(freeCraftingMayRetry(19,9999) && !freeCraftingMayRetry(20,0) && !freeCraftingMayRetry(1,10000),"failed recipes and their unused ingredients are both bounded");
 // The fallback divides by the copies needed, not by the whole batch.
 string fcNeedsBefore = freeCraftingFallbackNeeds;
 try {
  freeCraftingFallbackNeeds = "smmTestFcNeed";
  item batch = to_item(1); item single = to_item(2);
  item [int] fcCandidates; fcCandidates[0] = batch; fcCandidates[1] = single;
  float [item] fcCosts; fcCosts[batch] = 900; fcCosts[single] = 400;
  int [item] fcYields; fcYields[batch] = 3; fcYields[single] = 1;
  fcNeeds[batch] = 1; fcNeeds[single] = 1;
  check(freeCraftingCheapest(fcCandidates,fcCosts,fcYields)==single,"surplus copies of a batch don't make it the cheapest");
  fcNeeds[batch] = 3;
  check(freeCraftingCheapest(fcCandidates,fcCosts,fcYields)==batch,"a batch needed in full is cheaper per copy");
  fcNeeds[batch] = 0;
  check(freeCraftingCheapest(fcCandidates,fcCosts,fcYields)==single,"a result nobody needs, or without spare ingredients, is passed over");
  fcNeeds[single] = 0;
  check(freeCraftingCheapest(fcCandidates,fcCosts,fcYields)==$item[none],"with nothing needed, nothing is made");
 } finally { freeCraftingFallbackNeeds = fcNeedsBefore; }
 check(freeCraftingMayBuy(10000,0) && !freeCraftingMayBuy(1,10000) && freeCraftingMayBuy(1,9999) && !freeCraftingMayBuy(2,9999),"each purchase must fit what is left of the waste limit");
 check(freeCraftingCollectionScore(999999999,0,1,391,1)==0,"an asking price nobody pays is worth nothing (asparagus lo mein, 2026-12-18)");
 check(freeCraftingCollectionScore(999999999,1500,1,500,1)==1000 && freeCraftingCollectionScore(1200,1500,1,500,1)==700,"a saving is measured at the lower of the asking and recent sale price");
 check(freeCraftingCollectionScore(1000,1000,1,1500,1)<0,"a craft dearer than its sale price saves nothing");
 boolean assumed = freeCraftingAssumeInigos;
 check(freeCraftingRecipeTurns($item[furry kilt])==0,"smithing without a charge is not offered");
 freeCraftingAssumeInigos = true;
 check(freeCraftingRecipeTurns($item[furry kilt])==1,"smithing is offered when Inigo's could be cast");
 smmTestFcScreen();
 freeCraftingAssumeInigos = assumed;
 // The fence puts every setting back.
 boolean craftTestBefore = smmMuseumCraftTestMode; string [string] craftPropsBefore = smmMuseumCraftTestProperties;
 try {
  smmMuseumCraftTestMode = true;
  string [string] props; props["autoSatisfyWithMall"] = "true"; props["autoSatisfyWithStorage"] = "true"; props["buyScript"] = "mine.ash";
  smmMuseumCraftTestProperties = props;
  string [string] fcSaved; freeCraftingFence(fcSaved);
  check(smmMuseumCraftProperty("autoSatisfyWithMall")=="false" && smmMuseumCraftProperty("autoSatisfyWithStorage")=="false" && smmMuseumCraftProperty("buyScript")=="","recipes are checked with buying and pulling off");
  freeCraftingUnfence(fcSaved);
  check(smmMuseumCraftProperty("autoSatisfyWithMall")=="true" && smmMuseumCraftProperty("autoSatisfyWithStorage")=="true" && smmMuseumCraftProperty("buyScript")=="mine.ash","and the settings come back");
  check(!freeCraftingReady($item[furry kilt],1) && smmMuseumCraftProperty("autoSatisfyWithStorage")=="true","the ready check restores them too");
 } finally { smmMuseumCraftTestMode = craftTestBefore; smmMuseumCraftTestProperties = craftPropsBefore; }
 // An ingredient first place still needs can't be spent, even a bought copy.
 check(freeCraftingReservedFrom(1,2015,938)==1 && freeCraftingReservedFrom(1,-1,50)==1,"a short or unranked ingredient is held back whole (teflon ore)");
 check(freeCraftingReservedFrom(1,100,100)==0 && freeCraftingReservedFrom(6,105,100)==5,"past first place, or past what it still needs, copies are free to use");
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
