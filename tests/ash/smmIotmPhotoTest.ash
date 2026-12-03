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
 if (failures==0) print("PASS smmIotmPhotoTest: "+checks+" checks");
 else print("FAILED smmIotmPhotoTest: "+failures+" of "+checks);
}
