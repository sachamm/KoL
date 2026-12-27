import <dc.ash>
int checks; int failures; int calls; int attemptedBuys;
int unexpectedBuy(int quantity,item it,int limit) { attemptedBuys+=1; return 0; }
int [string] operations;
int transferLimit; boolean refusal; boolean stalled;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
boolean moveFixture(string operation,int quantity,item it) {
 calls+=1; operations[operation]+=quantity;
 if (refusal || stalled) return !refusal;
 int moved=min(quantity,transferLimit);
 if (operation=="storage") { moved=min(moved,dcTestStock.storage); dcTestStock.storage-=moved; dcTestStock.inventory+=moved; }
 else if (operation=="closet") { moved=min(moved,dcTestStock.closet); dcTestStock.closet-=moved; dcTestStock.inventory+=moved; }
 else if (operation=="deposit") { moved=min(moved,dcTestStock.inventory); dcTestStock.inventory-=moved; dcTestStock.displayed+=moved; }
 else if (operation=="withdraw") { moved=min(moved,dcTestStock.displayed); dcTestStock.displayed-=moved; dcTestStock.inventory+=moved; }
 else abort("Unexpected native operation in transfer fixture");
 return moved==quantity;
}
void fresh(int inventory,int closet,int storage,int displayed) {
 dcTestStock=new DCOwnedStock(inventory,closet,storage,displayed,true,true);
 dcTestReserved=10; calls=0; clear(operations); transferLimit=100000; refusal=false; stalled=false;
}
void main() {
 dcTransferTestMode=true; dcTestTransferAction="moveFixture"; gkDCOvershootAmount=11;
 item it=$item[seal tooth];
 int [int,string] ranks;
 for i from 1 to 10 ranks[i,"collector "+i]=(11-i)*100;
 fresh(50,100,200,0);
 check(addallItem(it,true)==340 && calls==0 && dcTestStock.inventory==50 && dcTestStock.closet==100 && dcTestStock.storage==200 && dcTestStock.displayed==0,"addall dry-run reports only spare eligible stock without moving or acquiring anything");
 check(top10Item(it,ranks,true)==311 && calls==0,"top10 dry-run reports its reachable buffered goal with no transfer calls");
 check(addallItem(it,500,true)==0 && calls==0,"a reserve above total stock does not request negative native retrieval");
 dcTestStock.storageAllowed=false;
 check(addallItem(it,true)==140 && calls==0,"dry-run excludes locked storage and keeps operating stock");
 check(top10Item(it,ranks,true)==111 && calls==0,"top10 cannot promise a rank funded by locked storage");
 fresh(20,0,0,300);
 check(top10Item(it,ranks,true)==10 && calls==0 && dcTestStock.displayed==300,"top10 dry-run includes copies already in the case without ratcheting or moving them");
 fresh(2,3,7,10);
 check(addallItem(it,2,false)==10 && dcTestStock.displayed==20 && dcTestStock.inventory+dcTestStock.closet+dcTestStock.storage==2,"addall deposits confirmed owned copies and leaves the operating reserve outside the case");
 check(operations["storage"]==7 && operations["closet"]==1 && operations["deposit"]==10,"owned transfers pull exactly the storage and closet deficit without native retrieval");
 fresh(2,20,100,10); dcTestStock.storageAllowed=false;
 check(addallItem(it,2,false)==20 && operations["storage"]==0 && dcTestStock.storage==100,"execution cannot pull locked storage even when native sourcing preferences would buy instead");
 fresh(0,20,0,5); refusal=true;
 check(addallItem(it,0,false)==0 && dcTestStock.displayed==5 && calls==1,"a refused owned pull does not fall through to buying or a fictitious deposit receipt");
 fresh(10,0,0,5); transferLimit=2;
 check(addallItem(it,0,false)==2 && dcTestStock.displayed==7,"a partial native deposit returning false reports only the observed case increase");
 fresh(10,0,0,5); stalled=true;
 check(addallItem(it,0,false)==0 && dcTestStock.displayed==5 && calls==1,"a true native result without a case increase does not produce a receipt");
 fresh(0,0,0,50);
 check(dcTransferDelta(it,-20,true)==-20 && calls==0 && dcTestStock.displayed==50,"withdrawal dry-run reports the signed change without moving case stock");
 check(top10Item(it,ranks,true)==0 && calls==0,"the normal Museum policy still prevents trimming unreachable case stock");
 transferLimit=3;
 check(dcTransferDelta(it,-20,false)==-3 && dcTestStock.displayed==47,"withdrawal receipts use observed case losses even when the native result is false");
 fresh(5,0,0,0); dcTestStock.hasDisplay=false;
 check(addallItem(it,0,true)==0 && addallItem(it,0,false)==0 && calls==0,"a missing Display Case cannot authorize or promise a transfer");
 fresh(20,0,0,0);
 int [int,string] unknown;
 check(top10Item(it,unknown,true)==0 && calls==0,"unknown rankings never infer a top10 transfer");
 check(dcTransferDelta($item[none],5,false)==0 && dcTransferDelta(it,0,false)==0 && calls==0,"invalid and zero transfers stop before native requests");
 DCFirstPlacePlan plan=dcFirstPlacePlan(it,100);
 check(plan.target==111 && plan.owned==20 && plan.reserved==10 && plan.needed==101,"first-place planning uses the same eligible owned stock and operating reserve");
 fresh(50,100,200,0); dcTestRankings=ranks; dcTestShelf[it]=1;
 dcCommand("--dry-run top10 seal tooth");
 check(calls==0 && dcTestStock.displayed==0,"top10 CLI dispatch preserves the dry-run boundary");
 dcCommand("--dry-run auto seal tooth"); dcCommand("--dry-run addall seal tooth");
 check(calls==0 && dcTestStock.displayed==0,"auto and addall CLI dispatch preserve the dry-run boundary");
 dcCommand("--dry-run iotmtop10 boxed bat wings");
 check(calls==0 && dcTestStock.displayed==0,"IoTM-wide top10 dry-run never moves any derived item");
 dcCommand("--dry-run top10loc The Dire Warren");
 check(calls==0 && dcTestStock.displayed==0,"location-wide top10 dry-run never moves any monster drop");
 dcCommand("--dry-run top10shelf fixture"); dcCommand("--dry-run addallshelf fixture");
 check(calls==0 && dcTestStock.displayed==0,"both shelf transfer commands carry dry-run to every item");
 fresh(0,0,0,0); smmAcquisitionBuyAdapter="unexpectedBuy";
 dcCommand("--dry-run rankup seal tooth");
 check(calls==0 && attemptedBuys==0 && dcTestStock.displayed==0,"rankup dry-run quotes a missing-stock purchase without invoking the buyer or moving items");
 dcCommand("--dry-run top1 seal tooth");
 check(calls==0 && attemptedBuys==0,"first-place dry-run retains its no-action contract through the shared transfer boundary");
 dcCommand("iotm"); dcCommand("--dry-run"); dcCommand("info seal tooth");
 check(calls==0 && attemptedBuys==0,"argument-free IoTM listing, a bare dry-run option and the documented info alias finish without mutations");
 smmAcquisitionBuyAdapter="";
 // #428: outside the fixture, dc holds back the route's Museum keep, smm.IR.keepItem.<id> included.
 item gear=$item[helmet turtle];
 dcTransferTestMode=false;
 try {
  check(dcSaveAmount(gear)==smmMuseumKeep(gear) && dcSaveAmount($item[gas can])==smmMuseumKeep($item[gas can]),"dc holds back the same copies as the route's Museum step");
  check(dcSaveAmount($item[gas can])>=smmRunReserve($item[gas can]) && smmRunReserve($item[gas can])>0,"dc never displays a run reserve");
 } finally { dcTransferTestMode=true; }
 check(smmMuseumKeepFrom("",0,3)==3 && smmMuseumKeepFrom("",10,1)==10,"with no override the keep is the default keep or the run reserve, whichever is larger");
 check(smmMuseumKeepFrom("5",0,3)==5 && smmMuseumKeepFrom("5",0,1)==5,"smm.IR.keepItem.<id> raises the copies held back from the Display Case");
 check(smmMuseumKeepFrom("0",0,3)==0,"an explicit zero overrides the equipment category reserve");
 check(smmMuseumKeepFrom("0",10,3)==10 && smmMuseumKeepFrom("-4",0,3)==0,"no override lowers the hold-back under the run reserve or below zero");
 // #579: owned items with no stored ranking are listed, never looked up.
 smmMuseumStoreLoaded=true;
 SmmMuseumEntry ranked; ranked.checked=smmMuseumNow(); ranked.holders=1; ranked.list="-";
 smmMuseumStore[$item[helmet turtle].to_int()]=ranked;
 int [item] inventory; int [item] closet; int [item] storage; boolean [item] rotation;
 inventory[$item[seal tooth]]=4; closet[$item[seal tooth]]=5; storage[$item[seal tooth]]=6;
 inventory[$item[helmet turtle]]=900; storage[$item[spices]]=954; inventory[$item[ketchup]]=1; rotation[$item[ketchup]]=true;
 int lookups=smmMuseumLookupsUsed();
 int [item] unranked=dcUnrankedOwned(inventory,closet,storage,rotation);
 check(count(unranked)==2 && unranked[$item[seal tooth]]==15 && unranked[$item[spices]]==954,"owned items with no stored ranking are listed with inventory, closet and Hagnk's copies; ranked and rotated ones are not");
 string [int] lines=dcUnrankedLines(unranked,1);
 check(count(lines)==2 && lines[0]=="954 spices ["+$item[spices].to_int()+"]" && lines[1].starts_with("15 seal tooth"),"most copies come first, with the item id");
 check(count(dcUnrankedLines(unranked,20))==1 && dcUnrankedLines(unranked,20)[0].contains_text(", 15 seal tooth"),"many share a line");
 check(smmMuseumLookupsUsed()==lookups && !smmMuseumStored($item[spices]),"listing them asks the Museum nothing and stores nothing");
 remove smmMuseumStore[$item[helmet turtle].to_int()];

 // #703: dcTransferDelta with inventoryFloor (below-floor pulls and failed/partial pull protection).
 fresh(0,2,0,0);
 check(dcTransferDelta(it,1,true,1)==1 && calls==0,"below-floor dry-run: inv=0, closet=2, floor=1, delta=1 reports 1");
 check(dcTransferDelta(it,1,false,1)==1 && operations["closet"]==2 && operations["deposit"]==1 && dcTestStock.inventory==1 && dcTestStock.closet==0 && dcTestStock.displayed==1,
  "inv=0, closet=2, floor=1, delta=1 pulls 2 from closet and deposits 1, leaving inv=1");
 fresh(0,1,0,0);
 check(dcTransferDelta(it,1,true,1)==0 && dcTransferDelta(it,1,false,1)==0 && calls==0 && dcTestStock.closet==1 && dcTestStock.displayed==0,
  "inv=0, closet=1, floor=1, delta=1 moves nothing");
 fresh(1,1,0,0);
 check(dcTransferDelta(it,1,false,1)==1 && operations["closet"]==1 && operations["deposit"]==1 && dcTestStock.inventory==1 && dcTestStock.closet==0 && dcTestStock.displayed==1,
  "inv=1, closet=1, floor=1, delta=1 pulls 1 and deposits 1, leaving inv=1");
 fresh(1,1,0,0); refusal=true;
 check(dcTransferDelta(it,1,false,1)==0 && dcTestStock.inventory==1 && dcTestStock.displayed==0 && operations["deposit"]==0,
  "failed closet pull with inv=1, floor=1 deposits 0 and never breaches floor");
 fresh(0,2,0,0); transferLimit=1;
 check(dcTransferDelta(it,1,false,1)==0 && dcTestStock.inventory==1 && dcTestStock.displayed==0 && operations["deposit"]==0,
  "partial closet pull leaving inv=1 with floor=1 deposits 0 and never breaches floor");

 if (failures==0) print("PASS smmDcTransferTest: "+checks+" checks");
 else print("FAILED smmDcTransferTest: "+failures+" of "+checks);
}
