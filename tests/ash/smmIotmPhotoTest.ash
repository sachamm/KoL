import <smmIotmRoute.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 check(smmIRPhotoPropsLeft(0)==3 && smmIRPhotoPropsLeft(2)==1,"native prop availability respects the shared daily allowance");
 check(smmIRPhotoPropsLeft(3)==0 && smmIRPhotoPropsLeft(9)==0 && smmIRPhotoPropsLeft(-1)==0,"exhausted and invalid counters cannot create capacity");
 check(smmIRPhotoProduct(1)==$item[photo booth supply list] && smmIRPhotoProduct(6)==$item[oversized monocle on a stick],"the native command's choice mapping is preserved");
 check(smmIRPhotoProduct(11)==$item[Sheriff moustache] && smmIRPhotoProduct(12)==$item[none],"the final native option is an exit, not a prop");
 boolean [item] products;
 for option from 1 to 11 products[smmIRPhotoProduct(option)]=true;
 check(count(products)==11 && !(products contains $item[none]),"every native prop is modeled once");
 check(!smmIRHasPhotoBooth(),"an unowned personal crate is never treated as an installed clan facility");
 SmmIRWork work; work.kind="more.photo"; work.product=$item[Sheriff badge]; work.option=1; work.counter="_photoBoothEquipment";
 check(!smmIRMoreDispatch(work),"a mismatched planned product is rejected before a request");
 work.option=9; work.batch=3;
 check(!smmIRMoreDispatch(work),"a stale batch cannot claim one prop and book three outputs");
 work.batch=0;
 check(!smmIRMoreDispatch(work),"missing clan access prevents an implicit acquisition or claim");
 SmmRPResource [string] pools=smmIRResources();
 check(pools["route.photoProps"].remaining==0,"the route exposes no prop capacity without a verified booth");
 check(pools["photo.effects"].remaining==0,"effect charges require an installed clan booth as well as an available counter");
 check(smmIRPhotoContext("current, -combat",100,50)=="wild" && smmIRPhotoContext("current, +combat",100,50)=="tower","explicit encounter-rate moods choose the matching free buff");
 check(smmIRPhotoContext("current",100,50)=="space","MP regeneration is contextual utility when no rate buff is requested");
 check(smmIRPhotoContext("current",0,50)=="" && smmIRPhotoContext("current, +combat",100,0)=="","no missing MP or remaining adventures does not invent useful buff coverage");
 check(smmIRPhotoContext("-combat, +combat",100,50)=="","contradictory encounter-rate requests spend no charge");
 check(smmIRPhotoEffect("space")==$effect[Spaced Out] && smmIRPhotoEffect("wild")==$effect[Wild and Westy!] && smmIRPhotoEffect("tower")==$effect[Towering Muscles],"native command names map to their actual effects");
 work.kind="more.photo.buff"; work.parameters="space"; work.counter="_photoBoothEffects";
 check(!smmIRMoreDispatch(work),"an unavailable effect claim refuses before any native command");
 check(smmIREnabler("more.photo.buff"),"changed effects force the route to rebuild its forecasts");
 check(smmIRPhotoBuffConfirmed(0,50,1,2),"a fresh 50-turn grant with one charge spent confirms the claim");
 check(smmIRPhotoBuffConfirmed(0,51,1,2),"a turn the game still held after KoLmafia counted the effect off does not fail a granted claim");
 check(!smmIRPhotoBuffConfirmed(0,49,1,2) && !smmIRPhotoBuffConfirmed(0,0,1,2),"fewer than 50 new turns is not a confirmed grant");
 check(!smmIRPhotoBuffConfirmed(0,50,1,1) && !smmIRPhotoBuffConfirmed(0,50,1,3),"exactly one native charge must be spent");
 if (failures==0) print("PASS smmIotmPhotoTest: "+checks+" checks");
 else print("FAILED smmIotmPhotoTest: "+failures+" of "+checks);
}
