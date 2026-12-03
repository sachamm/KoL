import <smmIotmRoute.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 SmmIRWork work; work.kind="extra.buff"; work.cast=$skill[Leash of Linguini];
 int cost=mp_cost(work.cast);
 check(smmIRExplicitMP(work)==cost,"a direct buff counts its current native MP cost");
 smmIRAdd("body.buff","first buff",work,100,0,"",0);
 check(smmIRActions["body.buff"].costs["mp.current"]==cost && smmIRActions["body.buff"].costs["route.mp"]==cost,"direct casts charge both the shared wallet and the route reserve constraint");
 smmIRAdd("body.other","competing buff",work,80,0,"",0);
 SmmRPResource [string] pools;
 pools["mp.current"]=new SmmRPResource("MP",cost*2,true,"");
 pools["route.mp"]=new SmmRPResource("surplus",cost,true,"");
 SmmRPReservation [int] reserved;
 SmmRPContext context=new SmmRPContext(smmIROwner,0,false,0,1000);
 SmmRPPlan plan=smmRPSolve(smmIRActions,pools,reserved,context);
 check(plan.valid && plan.quantity["body.buff"]==1 && plan.quantity["body.other"]==0,"two individually affordable casts cannot both consume the single cast's surplus");
 reserved[0]=new SmmRPReservation("mp.current","other.task",cost*2);
 plan=smmRPSolve(smmIRActions,pools,reserved,context);
 check(plan.valid && plan.quantity["body.buff"]==0 && plan.quantity["body.other"]==0,"another task can reserve the shared MP wallet");
 work.allowed_turns=3;
 check(smmIRExplicitMP(work)==cost,"a multi-turn block's one-shot combat intent is not charged for unqueued repeat casts");
 work.cast=$skill[none];
 check(smmIRExplicitMP(work)==0,"an unspecified kill skill is not assigned an invented MP price");
 clear(smmIRActions); clear(smmIRWorkers);
 work.kind="farm";
 smmIRAdd("body.fight","paid block",work,100,0,"",0);
 check(smmIRActions["body.fight"].costs["turns.paid"]==3 && smmIRActions["body.fight"].costs["route.paid"]==3,"paid fights obey both the shared adventure pool and the daily route cap");
 clear(smmIRActions); clear(smmIRWorkers); work.allowed_turns=0; work.kind="cup";
 smmIRAdd("body.drink","cup reward",work,100,0,"",0);
 check(smmIRActions["body.drink"].costs["organ.liver"]==1 && smmIRActions["body.drink"].costs["route.liver"]==1,"the Cup cannot bypass a shared liver reservation");
 work.kind="extra.buff"; work.cast=$skill[Leash of Linguini];
 SmmIRResult result=smmIRExecute(work);
 check(!result.attempted && !result.success && result.reason=="insufficient unreserved MP for the explicit skill","an unavailable MP wallet refuses before preparation or casting");
 check(!smmIRCast($skill[Leash of Linguini]),"a missing skill and MP never launch native recovery");
 if (failures==0) print("PASS smmIotmBodyBudgetTest: "+checks+" checks");
 else print("FAILED smmIotmBodyBudgetTest: "+failures+" of "+checks);
}
