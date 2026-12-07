import <smmConsult.ash>
int checks; int failures;
void check(boolean ok,string why){checks+=1;if(!ok){failures+=1;print("FAIL debuff: "+why);}}
boolean near(float observed,float expected){return observed>=expected-0.0001 && observed<=expected+0.0001;}
void main(){
 check(smmDebuffFraction(0.8,1.0,4,100,3,3)==0.8,"setup rounds are not counted again as extra recurring debuffs");
 check(near(smmDebuffFraction(0.8,1.0,4,100,3,5),0.72),"only the two rounds after setup accrue new absolute debuff");
 check(smmDebuffFraction(0.8,1.0,66,0,3,5)==0.8,"unknown scaling stats neither divide by zero nor invent an absolute reduction");
 check(smmDebuffFraction(-0.1,1.0,0,100,3,3)==0.0 && smmDebuffFraction(1.1,1.0,0,100,3,3)==1.0,"debuff forecasts stay between zero and one");
 check(smmDebuffFraction(0.1,1.0,66,100,3,10)==0.0,"repeated debuffs cannot produce negative monster stats");
 check(near(smmDebuffFraction(0.8,0.5,0,100,3,5),0.2),"a modeled fractional debuff repeats only after setup");
 DebuffMonsterRecord timed=new DebuffMonsterRecord(0.5,0.5,1.0,1.0,4,4,3);
 gkMonsterOriginalAttack=100; gkMonsterOriginalDefense=100;
 check(near(attackDebuffAtRoundAsFraction(timed,5),0.42) && near(defenseDebuffAtRoundAsFraction(timed,5),0.42),"both stat projections use the same elapsed-round semantics");
 gkMonsterOriginalAttack=0; gkMonsterOriginalDefense=0;
 check(attackDebuffAtRoundAsFraction(timed,5)==0.5 && defenseDebuffAtRoundAsFraction(timed,5)==0.5,"zero native stats are safe for both projections");
 check(gkMonsterOriginalAttack==0 && gkMonsterOriginalDefense==0,"forecasting never mutates the captured starting stats");
 timed.roundsTaken=1000000;
 check(roundsBeforeHit(timed,$monster[fluffy bunny])==1000000 && roundsBeforeDefend(timed,$monster[fluffy bunny])==1000000,"an over-budget setup cannot succeed before its own final action");
 DebuffMonsterRecord actual=debuffMonsterRecords(0.5,0.5,0);
 int actualRounds;
 foreach i, action in actual.actions if(!isEmptyAction(action)) actualRounds+=1;
 check(actual.roundsTaken==actualRounds,"the generated plan records its actual setup rounds");
 foreach i, action in actual.actions if(action.skillToUse!=$skill[none]) check(have_skill(action.skillToUse),"an unlearned skill cannot be promised by the debuff planner");
 check(!smmDailyCombatItemReady(true,0,100),"closeted/equipped availability is not a physical combat item");
 check(smmDailyCombatItemReady(true,1,0),"reusable owned tool preserves its Museum copy");
 check(!smmDailyCombatItemReady(false,1,0),"protected consumable cannot be queued");
 check(smmDailyCombatItemReady(false,1,1),"owned surplus consumable is eligible");
 item consumable=$item[blue rocket]; item tool=$item[seal tooth];
 check(!consumable.reusable && !consumable.combat_reusable && tool.combat_reusable,"static fixture metadata distinguishes consumables and combat tools");
 item [int] options={consumable,consumable,tool,tool};
 int [item] physical; int [item] spare;
 physical[consumable]=1;spare[consumable]=1;physical[tool]=1;
 item [int] eligible=smmConsultDebuffItems(options,physical,spare);
 check(count(eligible)==3 && eligible[0]==consumable && eligible[1]==tool && eligible[2]==tool,"single consumable copy cannot be promised twice; reusable tools can repeat");
 check(physical[consumable]==1 && spare[consumable]==1,"filter never mutates the caller's counts");
 spare[consumable]=0;physical[tool]=0;
 eligible=smmConsultDebuffItems(options,physical,spare);
 check(count(eligible)==0,"missing secondary tools and protected staggers yield no fabricated actions");
 check(smmZomboEyeReady(""),"no active counter: the eye is ready");
 check(!smmZomboEyeReady("Zombo's Empty Eye"),"the native 50-turn counter holds the eye");
 check(!smmZomboEyeReady("Romantic Monster window begin\tZombo's Empty Eye"),"the eye is held when its counter is among others");
 check(smmZomboEyeReady("Fortune Cookie"),"another counter does not hold the eye");
 check(smmZomboEyeReady(),"logged out there is no counter, whatever logReverseOrder makes _lastZomboEye count");
 item [] noStagger={$item[Zombo's empty eye],$item[spectre scepter]};
 item [int] held=smmNoStaggerCandidates(noStagger,false);
 check(count(held)==1 && held[0]==$item[spectre scepter],"an eye on cooldown is not planned as a debuff");
 item [int] ready=smmNoStaggerCandidates(noStagger,true);
 check(count(ready)==2 && ready[0]==$item[Zombo's empty eye],"a ready eye keeps its place first");
 print((failures==0?"PASS":"FAILED")+" smmDailyDebuffTest: "+checks+" checks");
}
