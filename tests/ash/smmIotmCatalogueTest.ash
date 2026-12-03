import <smmIotmRoute.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 coinmaster shop=$coinmaster[Mr. Store 2002];
 int products;
 foreach it in $items[] if (it.seller==shop) {
  products+=1;
  check(smmIRShopPrice(shop,it)>0,"native catalog row is priced: "+it);
 }
 check(products>=13,"the complete native store participates, including products beyond cookie sheets");
 check(smmIRShopPrice(shop,$item[Crimbo cookie sheet])==1,"a cookie sheet costs one credit");
 check(smmIRShopPrice(shop,$item[Spooky VHS Tape])==1,"the tape uses the native one-credit price");
 check(!smmIRCatalogueReady(),"logged-out runs cannot collect credits or buy a catalog");
 smmIRGenerateCatalogue();
 check(count(smmIRActions)==0,"missing source creates no purchase candidates");
 SmmIRWork work; work.kind="more.catalogue"; work.product=$item[Crimbo cookie sheet]; work.option=1; work.counter="availableMrStore2002Credits";
 check(!smmIRMoreDispatch(work),"a missing owned catalog never triggers automatic acquisition");
 SmmRPAction [string] actions;
 actions["one"]=smmRPNewAction("one credit",1,50); actions["one"].costs["catalog.credits"]=1;
 actions["two"]=smmRPNewAction("two credits",1,200); actions["two"].costs["catalog.credits"]=2;
 SmmRPResource [string] pools; pools["catalog.credits"]=new SmmRPResource("catalog",3,true,"");
 SmmRPReservation [int] reservations;
 SmmRPContext context=new SmmRPContext("catalog.test",0,true,0,1000);
 SmmRPPlan plan=smmRPSolve(actions,pools,reservations,context);
 check(plan.valid && plan.quantity["one"]==1 && plan.quantity["two"]==1,"the shared balance can fund the best combination of differently priced goods");
 pools["catalog.credits"].remaining=1;
 plan=smmRPSolve(actions,pools,reservations,context);
 check(plan.quantity["one"]==1 && plan.quantity["two"]==0,"a valuable unaffordable product cannot overspend the remaining balance");
 actions["one"].limit=3; pools["catalog.credits"].remaining=3;
 actions["two"]=smmRPNewAction("two credits",1,60); actions["two"].costs["catalog.credits"]=2;
 plan=smmRPSolve(actions,pools,reservations,context);
 check(plan.quantity["one"]==3 && plan.quantity["two"]==0,"several copies of the best per-credit product compete with different products");
 if (failures==0) print("PASS smmIotmCatalogueTest: "+checks+" checks");
 else print("FAILED smmIotmCatalogueTest: "+failures+" of "+checks);
}
