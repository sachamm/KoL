import <smmMuseumPolicy.ash>
// Moving owned copies into and out of the Display Case, shared by dc.ash and
// smmSpend.ash (#591). dc.ash imports smmSpend.ash, so the helper lives here
// rather than in dc.ash. dcTransferDelta pulls the copies it needs from
// storage, then the closet, and deposits from the inventory; it never buys.
// Offline tests set dcTransferTestMode with a stock fixture and an action
// callback (tests/ash/smmDcTransferTest.ash).

boolean dcTransferTestMode;
record DCOwnedStock { int inventory; int closet; int storage; int displayed; boolean storageAllowed; boolean hasDisplay; };
DCOwnedStock dcTestStock;
string dcTestTransferAction;
DCOwnedStock dcReadStock(item it) {
 if (dcTransferTestMode) return dcTestStock;
 return new DCOwnedStock(item_amount(it),closet_amount(it),storage_amount(it),display_amount(it),can_interact(),have_display());
}
int dcLooseOwned(DCOwnedStock stock) { return max(0,stock.inventory)+max(0,stock.closet)+(stock.storageAllowed ? max(0,stock.storage) : 0); }
boolean dcMoveOwned(string operation,int quantity,item it) {
 if (quantity<1 || it==$item[none]) return false;
 if (dcTransferTestMode) {
  if (dcTestTransferAction=="") abort("Display Case transfer fixture needs an action callback");
  string action=dcTestTransferAction;
  return call boolean action(operation,quantity,it);
 }
 switch(operation) {
 case "storage": return take_storage(quantity,it);
 case "closet": return take_closet(quantity,it);
 case "deposit": return smmMuseumPut(quantity,it);
 case "withdraw": return take_display(quantity,it);
 }
 return false;
}
int dcTransferDelta(item it,int delta,boolean dryRun,int inventoryFloor) {
 if (it==$item[none] || delta==0) return 0;
 DCOwnedStock stock=dcReadStock(it);
 if (!stock.hasDisplay) return 0;
 int before=stock.displayed;
 int floor=max(0,inventoryFloor);
 int availTotal=max(0,dcLooseOwned(stock)-floor);
 delta=delta>0 ? min(delta,availTotal) : -min(-delta,max(0,before));
 if (dryRun || delta==0) return delta;
 if (delta<0) {
  boolean ok=dcMoveOwned("withdraw",-delta,it);
  return -min(-delta,max(0,before-dcReadStock(it).displayed));
 }
 if (!dcTransferTestMode && smmCraftNeedsSync(it) && !smmCraftTransport("deposit")) return 0;
 int missing=max(0,delta+floor-max(0,stock.inventory));
 if (missing>0 && stock.storageAllowed && stock.storage>0) {
  boolean ok=dcMoveOwned("storage",min(missing,stock.storage),it);
 }
 stock=dcReadStock(it); missing=max(0,delta+floor-max(0,stock.inventory));
 if (missing>0 && stock.closet>0) {
  boolean ok=dcMoveOwned("closet",min(missing,stock.closet),it);
 }
 int available=min(delta,max(0,dcReadStock(it).inventory-floor));
 if (available>0) { boolean ok=dcMoveOwned("deposit",available,it); }
 return min(delta,max(0,dcReadStock(it).displayed-before));
}
int dcTransferDelta(item it,int delta,boolean dryRun) { return dcTransferDelta(it,delta,dryRun,0); }
