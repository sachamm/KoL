import <smmIotmRouteMore.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 string [int] menu;
 menu[4]="Daily Special: elven socks"; menu[5]="Let's talk later";
 check(smmIRSkeletonExitOption(menu)==5,"the native Skeleton menu leaves through Let's talk later rather than a nonexistent leave label");
 menu[5]="  LET&#39;S TALK LATER  ";
 check(smmIRSkeletonExitOption(menu)==5,"the known exit tolerates HTML entities, case and surrounding whitespace");
 menu[5]="Buy a prize turkey";
 check(smmIRSkeletonExitOption(menu)==0,"a changed fifth option cannot accidentally buy an item during discovery");
 remove menu[5]; menu[1]="Let's talk later";
 check(smmIRSkeletonExitOption(menu)==0,"a missing native exit or unexpected option mapping stops discovery");
 coinmaster lathe=$coinmaster[Your SpinMaster&trade; lathe];
 coinmaster space=$coinmaster[Spacegate Fabrication Facility];
 check(smmIRCollectionGearShop(lathe) && smmIRCollectionGearShop(space) && !smmIRCollectionGearShop($coinmaster[hermit]),"only verified gear shops use this adapter");
 int [item] costs=sell_cost(lathe,$item[hemlock helm]);
 check(costs[$item[Dreadsylvanian hemlock]]==1 && count(costs)==1,"the lathe's special hemlock currency is preserved");
 costs=sell_cost(lathe,$item[drippy diadem]);
 check(costs[$item[Dripwood slab]]==1 && count(costs)==1,"drippy gear uses its own wood, not generic scraps");
 costs=sell_cost(lathe,$item[ebony epee]);
 check(costs[$item[flimsy hardwood scraps]]==1,"ordinary lathe gear uses hardwood scraps");
 costs=sell_cost(space,$item[Spacegate scientist's insignia]);
 check(costs[$item[Spacegate Research]]==3000 && count(costs)==1,"Spacegate insignia charge the exact native research price");
 string key=smmIRPhysicalCostKey(costs); costs[$item[Spacegate Research]]=1;
 check(smmIRPhysicalCostKey(costs)!=key,"a changed research quantity invalidates the frozen recipe");
 costs[$item[none]]=1;
 check(smmIRPhysicalCostKey(costs)=="","property or Meat currencies cannot pass the physical-inventory boundary");
 remove costs[$item[none]]; costs[$item[Spacegate Research]]=0;
 check(smmIRPhysicalCostKey(costs)=="","zero or unknown costs cannot create free gear");
 costs=sell_cost(space,$item[Spacegate scientist's insignia]);
 check(!smmIRPhysicalMayPay(costs,1) && !smmIRPhysicalMayPay(costs,0),"missing or zero-quantity payments cannot trigger implicit input buying");
 SmmIRWork work; work.kind="more.shopgear"; work.product=$item[Spacegate scientist's insignia]; work.counter="spacegate"; work.parameters=key;
 check(!smmIRMoreDispatch(work),"logged-out and inaccessible shops stop before buying");
 smmIRGenerateShopGear(); check(count(smmIRActions)==0,"unowned shop access creates no gear candidates");
 if (failures==0) print("PASS smmIotmShopGearTest: "+checks+" checks");
 else print("FAILED smmIotmShopGearTest: "+failures+" of "+checks);
}
