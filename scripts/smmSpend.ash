// Daily Meat ledger and budgeted buying. See docs/daily-spending.md.
//
// The spending rules (docs/aftercore-goals.md):
//   1. Meat goes first to purchases with a positive return, then to items on
//      sale, biggest discount first.
//   2. Spend at most half of the Meat netted that day.
//   3. Never pay above the market price.
//   4. "Cheap" means 20% or more under the market price.
// The market price is the item's recent average sale price (Pricegun), not the
// current lowest mall listing.

import <smmUtils.ash>
import <smmPricegun.ash>
import <smmMuseumPolicy.ash>
import <smmMuseumTransfer.ash>
import <smmDailyReceipts.ash>
import <smmDailyIncome.ash>
import <smmNpcResale.ash>
import <smmPortfolio.ash>
import <smmPurchaseLog.ash>
import <smmPickaxeLedger.ash>
import <smmPlannerGate.ash>


string kSmmSpendStartKey = "_smm.spend.startMeat";   // cleared at rollover
string kSmmSpendCloseKey = "smm.spend.lastClose";    // kept across days: Meat held when the spending step last finished
string kSmmSpendSpentKey = "_smm.spend.spent";       // cleared at rollover
string kSmmSpendOperatingKey = "_smm.spend.operating"; // cleared at rollover: Meat non-garbo other purchases paid today, booked by smmDaily / smmSpend
string kSmmSpendGarboKey = "_smm.spend.garbo";       // cleared at rollover: garbo's matched-segment purchases, carved out of operating spend (D4)
string kSmmSpendOpenGarboCommittedKey = "_smm.spend.openGarboCommitted"; // cleared at rollover: "<log offset>:<Meat>" of an open garbo segment already committed to operating
string kSmmSpendLogAdjustmentKey = "_smm.spend.logAdjustment"; // NPC log charge minus measured charge
string kSmmSpendNPCPendingKey = "smm.spend.npcPending"; // survives rollover: interrupted/ambiguous batch needs reconciliation
string kSmmSpendBuyMapFile = "unrestricted_buy_map.txt";

record SmmSpendOffer {
	item it;
	int quantity;    // copies wanted
	int average;     // average sale price of one copy, 0 when unknown
	int price;       // current mall price of one copy
	int limit;       // the most to pay for one copy
	float score;     // higher is bought first
};

record SmmMallSupply {
	boolean known;    // true when searchmall returned at least one parseable price-summary row
	boolean complete; // true when the bounded searchmall sample exhausted all stores <= maxPrice
	int listings;     // price-summary tiers parsed (at any price)
	int available;    // raw listed copies at or under maxPrice (upper bound; not canPurchase()-filtered)
	int totalCost;    // exact Meat cost to buy min(wanted, available) copies at or under maxPrice
};

record SmmMallListing {
	int price;
	int quantity;
};

int kSmmSpendMallSearchLimit = 100;
int kSmmSpendNpcMaxQuantity = 16777215; // KoLmafia PurchaseRequest.MAX_QUANTITY for NPC offers

// ---------------------------------------------------------------------------
// Settings

// Offline test seam for exercising smmSpendGuardedBuy() without live KoL state.
boolean smmSpendTestMode = false;
boolean smmSpendTestDryRun = false;
int smmSpendTestDirectBuyCalls = 0;

boolean smmSpendEnabled() { return get_property("smm.spend.enabled") != "false"; }
boolean smmSpendDryRun() { return smmSpendTestMode ? smmSpendTestDryRun : (get_property("smm.spend.dryRun") == "true"); }

float smmSpendFraction() {
	string explicit = get_property("smm.spend.fraction");
	if (explicit == "") return 0.5;
	return min(0.5, max(0.0, explicit.to_float())); // rule 2 is a ceiling: never above half
}

float smmSpendMinDiscount() {
	string explicit = get_property("smm.spend.minDiscount");
	if (explicit == "") return 0.2;
	return min(0.95, max(0.2, explicit.to_float())); // rule 4 is a floor: never under 20%
}

// Pass 2 trusts an average sale price only when at least this many copies sold
// in Pricegun's history (about two weeks).
int smmSpendMinSales() {
	string explicit = get_property("smm.spend.minSales");
	return explicit == "" ? 5 : max(1, explicit.to_int());
}

int smmSpendMaxLookups() {
	string explicit = get_property("smm.spend.maxLookups");
	return explicit == "" ? 60 : max(0, explicit.to_int());
}

// Mall searches a portfolio pass may make to look for copies on sale.
int smmSpendMaxSaleChecks() {
	string explicit = get_property("smm.spend.maxSaleChecks");
	return explicit == "" ? 15 : max(0, explicit.to_int());
}

// How far above the average a whole gap that is not on sale may be paid.
int smmSpendRankCapPercentFrom(string explicit) { return explicit == "" ? 0 : min(10, max(0, explicit.to_int())); }
int smmSpendRankCapPercent() { return smmSpendRankCapPercentFrom(get_property("smm.spend.rankCapPercent")); }

// ---------------------------------------------------------------------------
// Ledger: what the day netted, and what this script has spent of it.

int smmSpendLiquidMeat() {
	return my_meat() + my_closet_meat() + my_storage_meat();
}

// When a craft contribution exists, preserve subsequent ordinary spend in
// the same signed chain. Old days must first pass Daily rollover recovery.
boolean smmSpendSyncCraft() {
    string [string] state;
    if (!smmCraftRead(state) || smmCraftBlocked(state)) return false;
    if (count(state)==0) return true;
    if (state["epoch"]!=smmGameDate()+":"+my_ascensions()+":"+my_id()) return false;
    return smmCraftReplay(state,true);
}

void smmSpendBookShared(int cost, int adjustment) {
    if (cost==0 && adjustment==0) return;
    if (!smmSpendSyncCraft()) abort("Spending: craft history requires reconciliation");
    int before=get_property(kSmmSpendSpentKey).to_int();
    int prior=get_property(kSmmSpendLogAdjustmentKey).to_int();
    string [string] state;
    if (!smmCraftRead(state)) abort("Spending: inconsistent craft history");
    if (!(state contains ("mirror."+kSmmSpendSpentKey)) && !smmCraftTransport("create")) {
        if (cost!=0) set_property(kSmmSpendSpentKey,before+cost);
        if (adjustment!=0) set_property(kSmmSpendLogAdjustmentKey,prior+adjustment);
        return;
    }
    if (!smmCraftSharedContribution(state,smmGameDate()+":"+my_ascensions()+":"+my_id(),cost,adjustment))
        abort("Spending: shared contribution requires reconciliation");
}

// Record the day's opening Meat. Safe to call any number of times: only the
// first call of the day (the property is cleared at rollover) sets it.
// The day opens at the Meat held when the spending step last finished, so that
// shop sales made since then (overnight, while logged out) count as net. With
// no earlier close on record it opens at the Meat held now.
void smmSpendDayStart() {
	if (get_property(kSmmSpendStartKey) != "") return;
	string lastClose = get_property(kSmmSpendCloseKey);
	set_property(kSmmSpendStartKey, lastClose != "" ? lastClose.to_int() : smmSpendLiquidMeat());
}

// Record the Meat held now as the point the next day opens from. The pickaxe
// ladder's ledger is brought in line with the stock first, so a pickaxe whose
// sale is already in that Meat is not charged to the next day too (#473).
void smmSpendPickaxeClose();
void smmSpendDayClose() {
	smmSpendPickaxeClose();
	set_property(kSmmSpendCloseKey, smmSpendLiquidMeat());
}

boolean smmSpendStarted() { return get_property(kSmmSpendStartKey) != ""; }

int smmSpendSpent() { return get_property(kSmmSpendSpentKey).to_int(); }

int smmSpendLoggedSpentFrom(int spent, int adjustment) { return max(0, spent + adjustment); }
int smmSpendLoggedSpent() { return smmSpendLoggedSpentFrom(smmSpendSpent(), get_property(kSmmSpendLogAdjustmentKey).to_int()); }

// Meat netted today by everything except this script's own purchases. A
// Crimbonium pickaxe bought at Uncle P's to sell again is stock, not spending
// (plan v5 3.1, #473): smmSpendPickaxeAdjust() below puts the net right.
int smmSpendPickaxeAdjust();
int smmSpendNetFrom(int liquid, int spent, int start, int pickaxeAdjust) { return liquid + spent - start + pickaxeAdjust; }
int smmSpendNet() {
	if (!smmSpendStarted()) return 0;
	return smmSpendNetFrom(smmSpendLiquidMeat(), smmSpendSpent(), get_property(kSmmSpendStartKey).to_int(), smmSpendPickaxeAdjust());
}

// Meat that every other non-garbo purchase of the day cost: the old daily code,
// incomplete garbo runs, buying by hand. Booked from the session log by
// smmSpendRefreshOperating() and smmDailyGate.ash.
int smmSpendOperating() { return max(0, get_property(kSmmSpendOperatingKey).to_int()); }

// Meat garbo paid for purchases inside matched smmDTGarboRun segments today.
// Tracked monotonically and carved out of operating spend (D4) so garbo's
// buys do not double-penalize the half-of-net allowance (they already reduced
// smmSpendNet() via smmSpendLiquidMeat()).
int smmSpendGarbo() { return max(0, get_property(kSmmSpendGarboKey).to_int()); }

// Rule 2 as arithmetic: this script's purchases and the day's other purchases
// together stay within the fraction of the day's net. Nothing on a losing day.
int smmSpendAllowance(int net, int spent, int operating, float fraction) {
	int allowed = floor(max(0, net) * min(0.5, max(0.0, fraction)));
	return max(0, allowed - max(0, spent) - max(0, operating));
}

int smmSpendAllowance(int net, int spent, int operating, int dietPurchases, float fraction) {
 return smmSpendAllowance(net, spent, max(0, operating) + max(0, dietPurchases), fraction);
}

int smmSpendDietPurchases() { return max(0, get_property("_smm.diet.bought").to_int()); }

// Today's session log. A report that reads it several times takes one
// snapshot (smmSpendLogSnapshotOn) instead of reading the file each time.
boolean smmSpendLogSnapshotOn;
string [int] smmSpendLogSnapshot;
string [int] smmSpendSessionLogs() {
 if (smmSpendLogSnapshotOn) return smmSpendLogSnapshot;
 return session_logs(1);
}
void smmSpendLogSnapshotBegin() { smmSpendLogSnapshot = session_logs(1); smmSpendLogSnapshotOn = true; }
void smmSpendLogSnapshotEnd() { smmSpendLogSnapshotOn = false; clear(smmSpendLogSnapshot); }

int smmSpendLogOffset;
int smmSpendLogPurchases;
int smmSpendOpenGarbo;
boolean smmSpendOperatingVerified;
boolean smmSpendOperatingTestMode; // isolated fixtures; never a saved setting
int smmSpendOperatingTestPlayer;
boolean smmSpendOperatingTestHasLog = true;
string smmSpendOperatingTestLog;
string [string] smmSpendOperatingTestProperties;
string smmSpendOperatingProperty(string key) {
 return smmSpendOperatingTestMode ? smmSpendOperatingTestProperties[key] : get_property(key);
}
void smmSpendSetOperatingProperty(string key, int value) {
 if (smmSpendOperatingTestMode) smmSpendOperatingTestProperties[key] = value.to_string();
 else set_property(key, value);
}
void smmSpendSetOperatingProperty(string key, string value) {
 if (smmSpendOperatingTestMode) smmSpendOperatingTestProperties[key] = value;
 else if (value == "") remove_property(key);
 else set_property(key, value);
}
// The session log is megabytes by the evening and is read on every budget
// check: read it again only when Meat on hand has moved since the last read
// (a purchase always moves it). Always parse the full session log through the
// shared matched-segment parser so BEGIN/END garbo segments are never split
// across an incremental byte offset.
int smmSpendOperatingMeat = -1;
string smmSpendOperatingStart;
boolean smmSpendReadOnly; // set by 'smmdaily decisions' so budget previews never mutate _smm.spend.* prefs
boolean smmSpendSetReadOnly(boolean on) {
 boolean prev = smmSpendReadOnly;
 smmSpendReadOnly = on;
 return prev;
}
// The pickaxe ladder's part of the day's net (smmPickaxeLedger.ash): plus the
// cost of pickaxes bought at Uncle P's today and still held or listed, less
// the cost of earlier days' pickaxes sold today. The session log is not read
// here: whoever reads it for the purchase booking hands it over, so a purchase
// made by hand counts from the next booking on (until then the net is lower,
// which is the safe side).
int [int] smmSpendPickaxeLogCosts;
void smmSpendPickaxeSeeLog(string log) { smmSpendPickaxeLogCosts = smmPXLogCosts(log); }
int smmSpendPickaxeAdjust() {
 if (smmSpendOperatingTestMode) return 0;
 string lots = get_property(kSmmPXLotsKey);
 int carriedSold = max(0, get_property(kSmmPXCarriedSoldKey).to_int());
 if (lots == "" && count(smmSpendPickaxeLogCosts) == 0) return -carriedSold;
 item pickaxe = "Crimbonium pickaxe".to_item();
 if (pickaxe == $item[none] || pickaxe.name != "Crimbonium pickaxe") return -carriedSold;
 return smmPXNetAdjustFrom(lots, get_property(kSmmPXBoughtKey), smmSpendPickaxeLogCosts, shop_amount(pickaxe), item_amount(pickaxe),
  get_property(kSmmPXHeldKey).to_int(), smmGameDate().to_int(), carriedSold);
}
record SmmSpendPXCloseSync {
 boolean write;
 boolean writeBought;
 boolean writeUnlisted;
 string lots;
 int held;
 string bought;
 int carriedSold;
 int unlisted;
 string sold;
 string saleSeen;
 int lastSale;
};
SmmSpendPXCloseSync smmSpendPickaxeCloseSyncFrom(string mode, string pending, string lots, string boughtToday, int [int] logCosts,
  int inShop, int have, int heldRecorded, int unlistedRecorded, int today, int carriedSoldRecorded,
  string soldBefore, string saleSeenBefore, int lastSaleBefore, string [int] shopLogEntries) {
 SmmSpendPXCloseSync out;
 if (mode.to_lower_case() != "act" && lots == "") return out;
 SmmPXShopSales sales = smmPXShopSalesFrom(shopLogEntries, saleSeenBefore);
 boolean shopLogUncertain = false;
 if (pending != "") {
  SmmPXBook book = smmPXReconcileListedOnly(smmPXParseLots(lots), inShop, heldRecorded, today);
  shopLogUncertain = (book.gone > 0 && (!sales.read || saleSeenBefore == ""));
  out.write = true;
  out.writeBought = false;
  out.writeUnlisted = false;
  out.lots = smmPXFormatLots(book.lots);
  out.held = book.held;
  out.bought = boughtToday;
  out.carriedSold = max(0, carriedSoldRecorded) + book.goneCarriedCost;
  out.unlisted = unlistedRecorded;
  out.sold = smmPXSoldFoldFrom(soldBefore, sales.units, sales.meat, book, shopLogUncertain);
  out.saleSeen = smmPXShopSeenFrom(sales, saleSeenBefore);
  out.lastSale = sales.lastUnit > 0 ? sales.lastUnit : lastSaleBefore;
  return out;
 }
 SmmPXClose close = smmPXCloseFrom(mode, lots, boughtToday, logCosts, inShop, have, heldRecorded, today, carriedSoldRecorded);
 if (!close.write) return out;
 shopLogUncertain = (close.book.gone > 0 && (!sales.read || saleSeenBefore == ""));
 out.write = true;
 out.writeBought = true;
 out.writeUnlisted = true;
 out.lots = close.lots;
 out.held = close.held;
 out.bought = close.bought;
 out.carriedSold = close.carriedSold;
 out.unlisted = min(max(0, unlistedRecorded), max(0, close.held - close.book.imported));
 out.sold = smmPXSoldFoldFrom(soldBefore, sales.units, sales.meat, close.book, shopLogUncertain);
 out.saleSeen = smmPXShopSeenFrom(sales, saleSeenBefore);
 out.lastSale = sales.lastUnit > 0 ? sales.lastUnit : lastSaleBefore;
 return out;
}
void smmSpendPickaxeClose() {
 if (smmSpendOperatingTestMode || smmSpendReadOnly) return;
 item pickaxe = "Crimbonium pickaxe".to_item();
 if (pickaxe == $item[none] || pickaxe.name != "Crimbonium pickaxe") return;
 string mode = get_property("smm.daily.crimboPickaxeResale");
 if (mode.to_lower_case() != "act" && get_property(kSmmPXLotsKey) == "") return;
 // KoLmafia loads the shop once a session and does not see sales to other players
 if (!refresh_shop()) { print("Spending: the shop did not refresh; the pickaxe ledger is left for its next look.", "orange"); return; }
 string [int] shopLog = get_shop_log();
 SmmSpendPXCloseSync sync = smmSpendPickaxeCloseSyncFrom(mode, get_property(kSmmPXGemPendingKey), get_property(kSmmPXLotsKey),
  get_property(kSmmPXBoughtKey), smmSpendPickaxeLogCosts, shop_amount(pickaxe), item_amount(pickaxe),
  get_property(kSmmPXHeldKey).to_int(), get_property(kSmmPXUnlistedKey).to_int(), smmGameDate().to_int(),
  get_property(kSmmPXCarriedSoldKey).to_int(), get_property(kSmmPXSoldKey), get_property(kSmmPXSaleSeenKey),
  get_property(kSmmPXLastSaleKey).to_int(), shopLog);
 if (!sync.write) return;
 set_property(kSmmPXLotsKey, sync.lots);
 set_property(kSmmPXHeldKey, sync.held.to_string());
 if (sync.writeBought) set_property(kSmmPXBoughtKey, sync.bought);
 set_property(kSmmPXCarriedSoldKey, sync.carriedSold > 0 ? sync.carriedSold.to_string() : "");
 if (sync.writeUnlisted) set_property(kSmmPXUnlistedKey, sync.unlisted > 0 ? sync.unlisted.to_string() : "");
 set_property(kSmmPXSoldKey, sync.sold);
 set_property(kSmmPXSaleSeenKey, sync.saleSeen);
 if (sync.lastSale > 0) set_property(kSmmPXLastSaleKey, sync.lastSale.to_string());
}
void smmSpendRefreshOperating() {
 // Purchases change Meat, so unchanged Meat (and an unchanged day start)
 // means no new purchase lines to book. Store sales not yet withdrawn change
 // neither Meat nor purchases. A purchase paid from storage does not move
 // Meat on hand: it is booked at the next refresh after Meat moves.
 string start = smmSpendOperatingProperty(kSmmSpendStartKey);
 if (!smmSpendOperatingTestMode && smmSpendOperatingVerified && my_meat() == smmSpendOperatingMeat && start == smmSpendOperatingStart) return;
 smmSpendOperatingMeat = my_meat();
 smmSpendOperatingStart = start;
 smmSpendOperatingVerified = false;
 int player = smmSpendOperatingTestMode ? smmSpendOperatingTestPlayer : my_id().to_int();
 if (start == "" || player <= 0) return;
 string [int] logs;
 if (smmSpendOperatingTestMode) {
  if (smmSpendOperatingTestHasLog) logs[0] = smmSpendOperatingTestLog;
 } else logs = smmSpendSessionLogs();
 if (count(logs) == 0) return;
 smmSpendOperatingVerified = true;
 smmSpendPickaxeSeeLog(logs[0]);
 SmmDPurchaseBooking booked = smmDBookPurchaseLog(
  logs[0],
  smmSpendLoggedSpentFrom(smmSpendOperatingProperty(kSmmSpendSpentKey).to_int(), smmSpendOperatingProperty(kSmmSpendLogAdjustmentKey).to_int()),
  smmSpendOperatingProperty("_smm.diet.bought").to_int(),
  smmSpendOperatingProperty(kSmmSpendGarboKey).to_int(),
  smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int(),
  false,
  smmSpendOperatingProperty(kSmmSpendOpenGarboCommittedKey)
 );
 smmSpendLogPurchases = booked.total;
 smmSpendLogOffset = logs[0].length();
 smmSpendOpenGarbo = booked.openGarbo;
 smmSpendSetOperatingProperty(kSmmSpendGarboKey, booked.garbo);
 smmSpendSetOperatingProperty(kSmmSpendOperatingKey, booked.operating);
 smmSpendSetOperatingProperty(kSmmSpendOpenGarboCommittedKey, booked.openGarboCommitted);
}

// Effective operating spend for live budget checks: committed non-garbo
// operating spend plus any provisional spend inside an open garbo segment.
// Once the segment closes cleanly with END, provisional spend reconciles into
// _smm.spend.garbo and leaves committed operating spend untouched.
int smmSpendEffectiveOperating() {
 int committed = max(0, smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int());
 return committed + max(0, smmSpendOpenGarbo);
}

// Meat still allowed to be spent today. Never more than the Meat on hand.
// Refresh immediately before every allowance decision, including the buying
// inside good_night. Purchase requests conservatively overbook partial fills.
int smmSpendBudget() {
 if (smmSpendReadOnly) {
  string start = smmSpendOperatingProperty(kSmmSpendStartKey);
  int player = smmSpendOperatingTestMode ? smmSpendOperatingTestPlayer : my_id().to_int();
  if (start == "" || player <= 0) return 0;
  string [int] logs;
  if (smmSpendOperatingTestMode) {
   if (smmSpendOperatingTestHasLog) logs[0] = smmSpendOperatingTestLog;
  } else logs = smmSpendSessionLogs();
  if (count(logs) == 0) return 0;
  smmSpendPickaxeSeeLog(logs[0]);
  SmmDPurchaseBooking booked = smmDBookPurchaseLog(
   logs[0],
   smmSpendLoggedSpentFrom(smmSpendOperatingProperty(kSmmSpendSpentKey).to_int(), smmSpendOperatingProperty(kSmmSpendLogAdjustmentKey).to_int()),
   smmSpendOperatingProperty("_smm.diet.bought").to_int(),
   smmSpendOperatingProperty(kSmmSpendGarboKey).to_int(),
   smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int(),
   false,
   smmSpendOperatingProperty(kSmmSpendOpenGarboCommittedKey)
  );
  int effOp = max(0, booked.operating) + max(0, booked.openGarbo);
  return min(smmSpendAllowance(smmSpendNet(), smmSpendSpent(), effOp, smmSpendDietPurchases(), smmSpendFraction()), my_meat());
 }
 smmSpendRefreshOperating();
 if (!smmSpendOperatingVerified) return 0;
	return min(smmSpendAllowance(smmSpendNet(), smmSpendSpent(), smmSpendEffectiveOperating(), smmSpendDietPurchases(), smmSpendFraction()), my_meat());
}

// Liquid-Meat reserve floor for discretionary Display Case / Museum buys in
// close.spend (smmSpendPortfolio). Scoped away from smmSpendBudget() so
// positive-return operating tasks (e.g. yachtzee.access, crimbo.vapor, Pass 1)
// are never starved while saving for non-negotiable event skillbooks (#370).
int smmSpendMeatReserve() { return max(0, get_property("smm.spend.meatReserve").to_int()); }
int smmSpendCollectionBudgetFrom(int budget, int meat, int reserve) {
	return max(0, min(max(0, budget), max(0, meat) - max(0, reserve)));
}
int smmSpendCollectionBudget() {
	return smmSpendCollectionBudgetFrom(smmSpendBudget(), my_meat(), smmSpendMeatReserve());
}

void smmSpendReport() {
	if (!smmSpendStarted()) {
		print("Spending: no opening Meat recorded today, so the budget is 0.", "orange");
		return;
	}
 int remaining = smmSpendBudget(); // refresh before printing the booked totals
	print("Spending: opened at " + get_property(kSmmSpendStartKey) + " Meat, netted " + smmSpendNet()
		+ ", spent " + smmSpendSpent() + (smmSpendOperating() > 0 ? ", other purchases " + smmSpendOperating() : "")
		+ (smmSpendGarbo() > 0 ? ", garbo purchases " + smmSpendGarbo() : "")
		+ ", diet purchases " + smmSpendDietPurchases() + ", still allowed " + remaining, "blue");
}

// ---------------------------------------------------------------------------
// Market price: the recent average sale price.

float [item] smmSpendAverages;
int [item] smmSpendVolumes;
string [item] smmSpendMarketResponses;
int smmSpendLookups;

// Copies sold over Pricegun's history. 0 when there is none.
int smmSpendParseVolume(string response) { return smmPricegunParseVolume(response); }

// Pricegun's value is a time-weighted completed-sale estimate. Require both a
// sale and a history entry; anything missing or malformed is "unknown" (0).
float smmSpendParseAverage(item it, string response) { return smmPricegunParseAverage(response, it.to_int()); }

// 0 when unknown. One Pricegun request per item per game day (smmPricegun).
// Non-sticky: do not memoize entries produced under cacheonly or throttled tiers.
float smmSpendAveragePrice(item it) {
	if (smmSpendAverages contains it) return smmSpendAverages[it];
	smmSpendLookups += 1;
	string response = smmPricegunResponse(it); // shared, cached and throttled
	float avg = smmSpendParseAverage(it, response);
	if (smmPricegunSkipMemo()) return avg;
	smmSpendMarketResponses[it] = response;
	smmSpendAverages[it] = avg;
	smmSpendVolumes[it] = avg > 0 ? smmSpendParseVolume(response) : 0;
	return avg;
}

// Copies sold recently, from the same request as the average.
int smmSpendSalesVolume(item it) {
	if (smmSpendAverages contains it) return smmSpendVolumes[it];
	float avg = smmSpendAveragePrice(it);
	if (smmSpendVolumes contains it) return smmSpendVolumes[it];
	return avg > 0 ? smmSpendParseVolume(smmPricegunCachedResponse(it)) : 0;
}

// q, the copies a day our shop can expect to sell (smmLiquidDailyRate), from
// the same request as the average. 0 without a steady market.
float smmSpendDailyRate(item it) {
	int average = floor(smmSpendAveragePrice(it));
	if (average <= 0) return 0;
	string response = (smmSpendMarketResponses contains it) ? smmSpendMarketResponses[it] : smmPricegunCachedResponse(it);
	SmmNRMarket market = smmNRMarketFrom(response, average, now_to_int() / 86400000);
	if (!market.valid) return 0;
	return smmLiquidDailyRate(market.volume, smmSpendMinSales(), market.activeDays, market.largestDay, smmEconMarketShare());
}

// ---------------------------------------------------------------------------
// Buying

// Why smmSpend must not buy an item, "" when it may. Every buying path here
// asks: smmSpendBuy (all passes and the KoLUtils acquisition adapter),
// smmSpendGuardedBuy's direct buy and the NPC resale loop.
//   - smm.IR.museumPause.<item ID> set to "buy" or an unknown value
//     (smmMuseumPause, #579). "all" and "top10" stop only the Display Case
//     portfolio (smmSpendPausedGapFrom, #590);
//   - the Crimbonium pickaxe while KoLmafia lists Uncle P's offer (#588). The
//     mall search shows that offer as 2^24 - 1 copies at one price, but each
//     one bought that day raises the next one's price, and the purchase log
//     books them as the ladder's stock. The ladder sends its own request, so
//     it is not affected. The block ends when KoLmafia drops the offer.
int kSmmSpendPickaxe = 12415;
string smmSpendBuyBlockFrom(string pause, int id, boolean npcOffer, boolean pendingBlocked) {
	if (pendingBlocked) return "pending gem-pickaxe craft quarantine";
	if (smmMuseumPauseBlocksBuy(pause)) return "Museum pause " + pause;
	if (id == kSmmSpendPickaxe && npcOffer) return "Uncle P sells it at a rising price";
	return "";
}
string smmSpendBuyBlockFrom(string pause, int id, boolean npcOffer) {
	return smmSpendBuyBlockFrom(pause, id, npcOffer, false);
}
string smmSpendBuyBlock(item it) {
	int id = it.to_int();
	return smmSpendBuyBlockFrom(smmMuseumPause(it), id, id == kSmmSpendPickaxe && (is_npc_item(it) || npc_price(it) > 0),
		smmPXGemPendingBlocksItem(smmMuseumTestedSetting(kSmmPXGemPendingKey), it.name));
}
// Missing copies smmSpend may buy: none of a blocked item.
int smmSpendBuyableGap(int missing, string block) { return block == "" ? missing : 0; }
// What a Museum pause leaves of a portfolio gap (#590): all of it with no
// pause or "buy" (smmSpendBuyBlock decides those), none for "all", and for
// "top10" no more than the gap to the top ten, never a step toward first place.
int smmSpendPausedGapFrom(string pause, int gap, int tenGap) {
	if (!smmMuseumPauseStopsDeposits(pause)) return gap;
	return smmMuseumPauseToTen(pause) ? min(gap, max(0, tenGap)) : 0;
}
int smmSpendPausedGap(item it, int gap, int tenGap) { return smmSpendPausedGapFrom(smmMuseumPause(it), gap, tenGap); }

boolean smmSpendLastBuyEstimated = false;

record SmmSpendBuyCharge {
	int charged;
	int logAdjustmentDelta;
	boolean estimated;
};

// Concurrent-sale-safe spend accounting (#703): when observed Meat loss is
// below bought * limit (e.g. a mall sale arrived during buy()), prefer the
// exact session-log charge between transaction markers; when the log line is
// delayed/unavailable (logged <= 0), book the conservative upper bound
// bought * limit into _smm.spend.spent, leave _smm.spend.logAdjustment
// unchanged (+0), and flag estimated=true so c* is not inflated.
SmmSpendBuyCharge smmSpendBuyChargeFrom(int bought, int limit, int observed, int logged) {
	SmmSpendBuyCharge c;
	observed = max(0, observed);
	int upper = max(0, bought) * max(0, limit);
	if (bought <= 0 || observed >= upper) {
		c.charged = observed;
		return c;
	}
	if (logged > 0) {
		c.charged = max(observed, logged);
		c.logAdjustmentDelta = logged - c.charged;
		return c;
	}
	c.charged = upper;
	c.estimated = true;
	return c;
}

int smmSpendBuyLoggedBetween(string log, string markerId, item it) {
	if (log == "" || markerId == "" || it == $item[none]) return 0;
	matcher m = create_matcher(smmDLogMarkerPattern("spend"), log);
	int segStart = -1;
	int segEnd = -1;
	while (find(m)) {
		if (group(m, 2) != markerId) continue;
		if (group(m, 1) == "BEGIN") segStart = end(m);
		else if (group(m, 1) == "END" && segStart >= 0) { segEnd = start(m); break; }
	}
	if (segStart < 0 || segEnd < segStart) return 0;
	string slice = substring(log, segStart, segEnd);
	string wantName = it.name.to_lower_case();
	string wantPlural = it.plural.to_lower_case();
	int total = 0;
	foreach i, p in smmDParsePurchases(slice) {
		string pname = p.name.to_lower_case();
		if (pname == wantName || (wantPlural != "" && pname == wantPlural))
			total += p.quantity * p.price;
	}
	return total;
}

// Buys up to offer.quantity at no more than offer.limit each, within the
// remaining budget. Returns the Meat charged (measured or upper-bounded on
// concurrent sale receipts).
int smmSpendBuy(SmmSpendOffer offer, string reason) {
	smmSpendLastBuyEstimated = false;
	if (get_property("smm.daily.buyFence") != "") {
		print("Spending: no-buy fence active; refused " + offer.it + " (" + reason + "; run smmdaily or smmdaily reset if left by a crash)", "orange");
		return 0;
	}
	string block = smmSpendBuyBlock(offer.it);
	if (block != "") {
		print("Spending: " + offer.it + " is not bought: " + block + " (" + reason + ")", "orange");
		return 0;
	}
	int budget = smmSpendBudget();
 offer.limit = smmDailyPurchaseLimit(offer.limit, smmSpendAveragePrice(offer.it));
 if (offer.limit <= 0) {
  print("Spending: no verified average-price allowance for " + offer.it + "; skipped", "orange");
  return 0;
 }
	// buy() may pay up to the limit for each copy, so the limit sizes the purchase:
	// the budget can't be exceeded whatever the listings turn out to cost
	int quantity = min(offer.quantity, budget / offer.limit);
	if (quantity < 1) return 0;
	if (smmSpendDryRun()) {
		print("Spending (dry run): would buy " + quantity + " " + offer.it + " at up to " + offer.limit + " each (" + reason + ")", "blue");
		return 0;
	}
	int before = my_meat();
	string markerId = "b" + now_to_int();
	logprint("smmDaily spend BEGIN " + markerId);
	int bought = 0;
	try {
		bought = buy(quantity, offer.it, offer.limit);
	} finally {
		logprint("smmDaily spend END " + markerId);
	}
	int observed = max(0, before - my_meat());
	int logged = 0;
	if (bought > 0 && observed < bought * offer.limit) {
		string [int] logs = session_logs(1);
		if (count(logs) > 0) logged = smmSpendBuyLoggedBetween(logs[0], markerId, offer.it);
	}
	SmmSpendBuyCharge charge = smmSpendBuyChargeFrom(bought, offer.limit, observed, logged);
	smmSpendLastBuyEstimated = charge.estimated;
	smmSpendBookShared(charge.charged,charge.logAdjustmentDelta);
	print("Spending: bought " + bought + " " + offer.it + " for " + charge.charged + " Meat"
		+ (charge.estimated ? " (upper bound)" : "") + " (" + reason + ")", "blue");
	return charge.charged;
}

string smmSpendAcquisitionEpoch() { return smmRPEpoch()+":"+my_id(); }
boolean smmSpendCastNeedsMP(int cost) { return cost > 0; }
boolean smmSpendLibraryCast(skill sk) {
 string epoch=smmSpendAcquisitionEpoch();
 if (my_id()<1 || sk==$skill[none] || !have_skill(sk) || get_property("smm.daily.active")!=epoch) return false;
 int cost=mp_cost(sk); int held=burnMPHeldForOthers();
 // Cash-priced casts need a separate funded action, rather than native fees.
 if (cost<0 || meat_cost(sk)>0) return false;
 if (smmSpendCastNeedsMP(cost)) {
  if (held+cost>my_maxmp()) return false;
  if (my_mp()<held+cost && !smmRestoreOwnedMP(held+cost)) return false;
  if (my_mp()<held+cost) return false;
 }
 return epoch==smmSpendAcquisitionEpoch() && get_property("smm.daily.active")==epoch;
}
boolean smmSpendLibraryCraft(int quantity,item product) {
 string epoch=smmSpendAcquisitionEpoch();
 if (my_id()<1 || quantity<1 || product==$item[none] || get_property("smm.daily.active")!=epoch || current_round()>0 || handling_choice()) return false;
 // creatable_turns(..., false) is the cost before free crafts, so on its own it
 // refuses every craft a free charge would pay for (#759).
 string method=craft_type(product);
 int turns=creatable_turns(product,quantity,false);
 boolean allowed=smmDailyOwnedCraftMethod(method,quantity,turns,free_cooks(),free_mixes(),knoll_available(),stills_available())
  || smmDailyFreeTurnCraftMethod(method,turns,creatable_turns(product,quantity,true),free_cooks(),free_mixes(),free_smiths(),free_crafts());
 if (!allowed) print("Daily crafting held for "+product+": recipe fees, turns or special methods need an explicit model; an owned ingredient list alone is insufficient.","orange");
 return allowed && epoch==smmSpendAcquisitionEpoch() && get_property("smm.daily.active")==epoch;
}
int smmSpendLibraryBuy(int quantity,item it,int requested) {
 string epoch=smmSpendAcquisitionEpoch();
 if (my_id()<1 || get_property("smm.daily.active")!=epoch || !smmSpendStarted() || current_round()>0 || handling_choice()
     || get_property("smm.daily.buyFence")!="") return 0;
 float average=smmSpendAveragePrice(it);
 int limit=smmDailyPurchaseLimit(requested>0 ? requested : smmPriceCap(average),average);
 if (quantity<1 || it==$item[none] || limit<1 || get_property("smm.daily.active")!=smmSpendAcquisitionEpoch() || epoch!=smmSpendAcquisitionEpoch()) return 0;
 SmmSpendOffer offer; offer.it=it; offer.quantity=quantity; offer.limit=limit;
 int before=item_amount(it);
 smmSpendBuy(offer,"cooperative KoLUtils acquisition");
 return max(0,item_amount(it)-before);
}

// Guarded direct buy for repository scripts outside KoLUtils' acquisition path.
// Enforces the no-buy fence, the verified average+10% price cap, and (when a
// daily ledger is active) the shared half-net budget before any Meat moves.
int smmSpendGuardedBuy(int quantity, item it, int requested, string reason) {
 if ((!smmSpendTestMode && my_id().to_int() < 1) || quantity < 1 || it == $item[none] || current_round() > 0 || handling_choice()) return 0;
 boolean fenced = get_property("smm.daily.buyFence") != "";
 if (fenced) {
  print("Spending: no-buy fence active; refused " + it + " (" + reason + "; run smmdaily or smmdaily reset if left by a crash)", "orange");
  return 0;
 }
 string block = smmSpendBuyBlock(it);
 if (block != "") {
  print("Spending: " + it + " is not bought: " + block + " (" + reason + ")", "orange");
  return 0;
 }
 float average = smmSpendAveragePrice(it);
 int limit = smmDailyPurchaseLimit(requested > 0 ? requested : smmPriceCap(average), average);
 if (limit < 1) {
  print("Spending: no verified price cap for " + it + " (" + reason + "); refused", "orange");
  return 0;
 }
 if (smmSpendStarted()) {
  int allowed = smmDailyGuardedBuyQuantity(quantity, requested, average, smmSpendBudget(), fenced);
  if (allowed < 1) {
   print("Spending: shared allowance cannot fund " + it + " at up to " + limit + " Meat (" + reason + "); refused", "orange");
   return 0;
  }
  SmmSpendOffer offer;
  offer.it = it;
  offer.quantity = allowed;
  offer.limit = limit;
  int before = item_amount(it);
  smmSpendBuy(offer, reason);
  return max(0, item_amount(it) - before);
 }
 if (smmSpendDryRun()) {
  print("Spending (dry run): would buy " + quantity + " " + it + " at up to " + limit + " each (" + reason + ")", "blue");
  return 0;
 }
 if (smmSpendTestMode) {
  smmSpendTestDirectBuyCalls += 1;
  return quantity;
 }
 return buy(quantity, it, limit);
}

// Pure sizing for closing-phase guarded buys (#824): capped by requested
// quantity, the caller's dedicated closing budget (maxSpend), and liquid Meat
// above reserve.
int smmSpendClosingBuyQtyFrom(int quantity, int limit, int maxSpend, int meat, int reserve) {
 if (quantity < 1 || limit < 1 || maxSpend < limit) return 0;
 int cashRoom = max(0, meat - max(0, reserve));
 int allowedMeat = min(maxSpend, cashRoom);
 return min(quantity, allowedMeat / limit);
}

// Guarded direct buy for time-limited event closing phases (crimbo.close top-up,
// D3 close list, crimbo.shards). Enforces the no-buy fence, dryRun, verified
// daily ledger start, Museum pause / buy blocks, verified Pricegun average+10%
// price cap, liquid Meat reserve, and the caller's dedicated closing budget,
// while booking actual spent Meat into shared spending tracking without being
// choked by a single day's ordinary half-net allowance (#824).
int smmSpendClosingBuy(int quantity, item it, int requested, int maxSpend, int reserve, string reason) {
 smmSpendLastBuyEstimated = false;
 if ((!smmSpendTestMode && my_id().to_int() < 1) || quantity < 1 || it == $item[none] || current_round() > 0 || handling_choice()) return 0;
 if (get_property("smm.daily.buyFence") != "") {
  print("Spending: no-buy fence active; refused " + it + " (" + reason + ")", "orange");
  return 0;
 }
 string block = smmSpendBuyBlock(it);
 if (block != "") {
  print("Spending: " + it + " is not bought: " + block + " (" + reason + ")", "orange");
  return 0;
 }
 if (!smmSpendStarted()) {
  print("Spending: daily ledger not started; refused " + it + " (" + reason + ")", "orange");
  return 0;
 }
 float average = smmSpendAveragePrice(it);
 int limit = smmDailyPurchaseLimit(requested > 0 ? requested : smmPriceCap(average), average);
 if (limit < 1) {
  print("Spending: no verified price cap for " + it + " (" + reason + "); refused", "orange");
  return 0;
 }
 int allowed = smmSpendClosingBuyQtyFrom(quantity, limit, maxSpend, my_meat(), reserve);
 if (allowed < 1) return 0;
 if (smmSpendDryRun()) {
  print("Spending (dry run): would buy " + allowed + " " + it + " at up to " + limit + " each (" + reason + ")", "blue");
  return 0;
 }
 if (smmSpendTestMode) {
  smmSpendTestDirectBuyCalls += 1;
  return allowed;
 }
 int beforeMeat = my_meat();
 int beforeItem = item_amount(it);
 string savedCoin = get_property("autoSatisfyWithCoinmasters");
 string markerId = "c" + now_to_int();
 int bought = 0;
 try {
  // Never let a Mall closing purchase silently spend coinmaster gems.
  set_property("autoSatisfyWithCoinmasters", "false");
  logprint("smmDaily spend BEGIN " + markerId);
  bought = buy(allowed, it, limit);
 } finally {
  logprint("smmDaily spend END " + markerId);
  set_property("autoSatisfyWithCoinmasters", savedCoin);
 }
 int observed = max(0, beforeMeat - my_meat());
 int logged = 0;
 if (bought > 0 && observed < bought * limit) {
  string [int] logs = session_logs(1);
  if (count(logs) > 0) logged = smmSpendBuyLoggedBetween(logs[0], markerId, it);
 }
 SmmSpendBuyCharge charge = smmSpendBuyChargeFrom(bought, limit, observed, logged);
 smmSpendLastBuyEstimated = charge.estimated;
 smmSpendBookShared(charge.charged, charge.logAdjustmentDelta);
 print("Spending: bought " + bought + " " + it + " for " + charge.charged + " Meat"
  + (charge.estimated ? " (upper bound)" : "") + " (" + reason + ")", "blue");
 return max(0, item_amount(it) - beforeItem);
}

// A recovery list (hpAutoRecoveryItems, mpAutoRecoveryItems: ";"-separated)
// without its rest entries (campground, Chateau, ...): free rests are saved
// for Cincho de Mayo, never spent on HP or MP.
string smmSpendWithoutRests(string list) {
 buffer out;
 foreach i, entry in split_string(list, ";") {
  if (entry == "" || create_matcher("(?i)\\brest(s|ing)?\\b", entry).find()) continue;
  if (length(out) > 0) out.append(";");
  out.append(entry);
 }
 return out.to_string();
}

// Owned-only native HP recovery: fences all automatic purchasing, buyScript,
// and recoveryScript around restore_hp() so independent scripts never buy HP
// restorers, and takes rests out of the recovery lists so it never rests.
// Runs a gCLI command (a mood) with buying and rests out of KoLmafia's
// recovery, as smmSpendRestoreOwnedHP does. False when a rest was used anyway.
boolean smmSpendRunOwnedOnly(string command) {
 string [string] saved;
 foreach i, prop in split_string("autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|buyScript|autoBuyPriceLimit|recoveryScript|hpAutoRecoveryItems|mpAutoRecoveryItems", "\\|")
  saved[prop] = get_property(prop);
 int rested = get_property("timesRested").to_int();
 try {
  set_property("autoSatisfyWithMall", "false");
  set_property("autoSatisfyWithNPCs", "false");
  set_property("autoSatisfyWithCoinmasters", "false");
  set_property("buyScript", "");
  set_property("autoBuyPriceLimit", "-1");
  set_property("recoveryScript", "");
  set_property("hpAutoRecoveryItems", smmSpendWithoutRests(saved["hpAutoRecoveryItems"]));
  set_property("mpAutoRecoveryItems", smmSpendWithoutRests(saved["mpAutoRecoveryItems"]));
  boolean ran = cli_execute(command); // captured: a failed mood trigger must not abort the caller
  if (!ran) print("Spending: \"" + command + "\" did not finish (no buying, no rests)", "orange");
 } finally {
  foreach prop, value in saved set_property(prop, value);
 }
 return get_property("timesRested").to_int() == rested;
}

// The mood before a fight, with the same promise. While the planner holds
// something it runs the bounded mood instead, which casts from MP on hand only.
boolean smmSpendMood() {
 string rested = get_property("timesRested");
 if (smmGateMood()) return get_property("timesRested") == rested;
 return smmSpendRunOwnedOnly("mood execute");
}

boolean smmSpendRestoreOwnedHP(int target) {
 if (my_id().to_int() < 1) return false;
 string [string] saved;
 foreach i, prop in split_string("autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|buyScript|autoBuyPriceLimit|recoveryScript|hpAutoRecoveryItems|mpAutoRecoveryItems", "\\|")
  saved[prop] = get_property(prop);
 int rested = get_property("timesRested").to_int();
 boolean restored = false;
 try {
  set_property("autoSatisfyWithMall", "false");
  set_property("autoSatisfyWithNPCs", "false");
  set_property("autoSatisfyWithCoinmasters", "false");
  set_property("buyScript", "");
  set_property("autoBuyPriceLimit", "-1");
  set_property("recoveryScript", "");
  set_property("hpAutoRecoveryItems", smmSpendWithoutRests(saved["hpAutoRecoveryItems"]));
  set_property("mpAutoRecoveryItems", smmSpendWithoutRests(saved["mpAutoRecoveryItems"]));
  restored = restore_hp(target);
 } finally {
  foreach prop, value in saved set_property(prop, value);
 }
 if (get_property("timesRested").to_int() != rested)
  print("Spending: HP recovery used a rest (timesRested " + rested + " -> " + get_property("timesRested") + "); rests are saved for Cinch", "red");
 return restored && get_property("timesRested").to_int() == rested;
}

// Delegated repository scripts run in their own ASH interpreter where
// smmdaily.ash's adapter globals start empty. Attach the cooperative adapters
// automatically whenever a daily run or no-buy fence is active, except during
// an intentionally unguarded plain garbo run.
boolean smmSpendAttachDailyAdapters() {
 string epoch = smmSpendAcquisitionEpoch();
 if (!smmDailyAttachAdapters(my_id().to_int(), epoch, get_property("smm.daily.active"), get_property("smm.daily.buyFence"), get_property("_smm.daily.garboUnguarded")))
  return false;
 if (smmAcquisitionBuyAdapter == "") smmAcquisitionBuyAdapter = "smmSpendLibraryBuy";
 if (smmAcquisitionCraftAdapter == "") smmAcquisitionCraftAdapter = "smmSpendLibraryCraft";
 if (smmRPCastAdapter == "") smmRPCastAdapter = "smmSpendLibraryCast";
 return true;
}
boolean smmSpendDailyAdaptersAttached = smmSpendAttachDailyAdapters();

// The buy map (item, worth of one copy, copies to keep on hand), read once.
int [item, int] smmSpendBuyMapRows;
int [item] smmSpendBuyMapKeeps;
boolean smmSpendBuyMapLoaded;
boolean smmSpendBuyMapRead;

// A row Pass 1 can act on.
boolean smmSpendBuyMapRowBuys(boolean known, boolean tradeable, int worth, int keep) {
	return known && tradeable && worth > 0 && keep > 0;
}

boolean smmSpendBuyMapLoad() {
	if (smmSpendBuyMapLoaded) return smmSpendBuyMapRead;
	smmSpendBuyMapLoaded = true;
	smmSpendBuyMapRead = file_to_map(kSmmSpendBuyMapFile, smmSpendBuyMapRows);
	if (!smmSpendBuyMapRead) print("Spending: could not read " + kSmmSpendBuyMapFile, "orange");
	foreach it, worth, keep in smmSpendBuyMapRows
		if (smmSpendBuyMapRowBuys(it != $item[none], it.tradeable, worth, keep))
			smmSpendBuyMapKeeps[it] = max(smmSpendBuyMapKeeps[it], keep);
	return smmSpendBuyMapRead;
}

// Whether the keep-or-sell test decides about the item now (#599).
boolean smmSpendTested(item it) { return smmMuseumPauseTested(smmMuseumPause(it)); }
// Whether the by-hand report covers a pause-table item: the test decides about
// it, or its first place is kept (no pause left) and only copies past that sell.
boolean smmSpendReportedFrom(string pause) { return pause == "" || smmMuseumPauseTested(pause); }
// Whether the keep-or-sell test governs the item, whatever it answers: a kept
// first place leaves no pause, but the item is still the test's (#688). Not an
// item under an explicit pause, a shop place, a held item or fertilizer in use.
boolean smmSpendKeepSellControlled(item it) {
	return (kSmmKeepSellItems contains it.to_int()) && smmKeepSellOn() && smmSpendReportedFrom(smmMuseumPause(it));
}

// Copies of an item Pass 1 keeps on hand; 0 for an item it does not buy. An
// item the keep-or-sell test governs is not stocked: the map's 100 cornucopias
// would keep every listing below that number back.
int smmSpendBuyMapKeep(item it) {
	if (smmSpendKeepSellControlled(it)) return 0;
	smmSpendBuyMapLoad();
	return (smmSpendBuyMapKeeps contains it) ? smmSpendBuyMapKeeps[it] : 0;
}

// Copies Pass 1 still wants. Copies in our own shop count as held: buying an
// item while we are selling it only moves Meat in a circle (#425).
int smmSpendBuyMapWanted(int keep, int onHand, int inShop) {
	return max(0, keep - max(0, onHand) - max(0, inShop));
}

// Inventory copies the surplus listing leaves alone: the operating keep, or the
// buy map's keep quantity when that is larger. A listed copy that Pass 1 buys
// back next run spends the positive-return allowance on nothing (#425).
int smmSpendSaleKeepFrom(int museumKeep, int buyMapKeep) { return max(max(0, museumKeep), max(0, buyMapKeep)); }
int smmSpendSaleKeep(item it) { return smmSpendSaleKeepFrom(smmMuseumKeep(it), smmSpendBuyMapKeep(it)); }

// Museum stock left once the sale keep is set aside: the copies the buy map
// keeps above the operating keep cannot also count toward the Display Case
// target, or they would be counted twice and the surplus listed early.
int smmSpendSaleStockFrom(int museumStock, int museumKeep, int saleKeep) {
	return max(0, museumStock - max(0, saleKeep - max(0, museumKeep)));
}

// Copies the portfolio may list: beyond first place, the sale keep and holds.
int smmSpendSurplus(item it, int first, boolean known) {
	int museumKeep = smmMuseumKeep(it);
	int saleKeep = smmSpendSaleKeepFrom(museumKeep, smmSpendBuyMapKeep(it));
	// #599: past the kept step every copy is for sale. Both counts are one
	// higher, because a target of 0 (nothing kept, empty case) means unknown.
	if (known && smmSpendTested(it))
		return smmPortfolioSurplus(item_amount(it), saleKeep, max(smmMuseumHeld(it),smmMuseumCraftHeld(it)), display_amount(it) + 1,
			smmMuseumStock(it), smmMuseumWanted(it, smmMuseumGoal(it)) + 1, true);
	return smmPortfolioSurplus(item_amount(it), saleKeep, max(smmMuseumHeld(it),smmMuseumCraftHeld(it)), display_amount(it),
		smmSpendSaleStockFrom(smmMuseumStock(it), museumKeep, saleKeep), first, known);
}

// Pass 1: positive return. The buy map lists items with what one copy is worth
// to us and how many to keep on hand. A copy priced under that worth returns
// more than it costs. Best return per Meat first.
void smmSpendPositiveReturn() {
	if (!smmSpendBuyMapLoad()) return;

	SmmSpendOffer [int] offers;
	int lookups = 0;
	foreach it, worth, keep in smmSpendBuyMapRows {
		if (!smmSpendBuyMapRowBuys(it != $item[none], it.tradeable, worth, keep)) continue;
		int wanted = smmSpendBuyMapWanted(keep, available_amount(it), shop_amount(it));
		if (wanted < 1 || smmSpendBuyBlock(it) != "" || smmSpendKeepSellControlled(it)) continue;
		// a fresh stored price well above the item's worth needs no request
		if (historical_price(it) > worth && historical_age(it) < 2.0) continue;
		if (lookups >= smmSpendMaxLookups()) break;
		lookups += 1;
		int price = mall_price(it);
		if (price <= 0 || price >= worth) continue;

		// Rule 3: a verified average is required before buying.
		float average = smmSpendAveragePrice(it);
		int limit = smmDailyPurchaseLimit(worth, average);
		if (limit < price) continue;

		SmmSpendOffer offer;
		offer.it = it;
		offer.quantity = wanted;
		offer.price = price;
		offer.average = floor(average);
		offer.limit = limit;
		offer.score = (worth - price) / to_float(price);
		offers[count(offers)] = offer;
	}

	sort offers by -value.score;
	foreach i, offer in offers
		smmSpendBuy(offer, "worth " + round(offer.score * 100) + "% more than its price");
}

// Candidates in id order, starting after the item examined last time, so that
// a capped number of lookups a day still works through the whole list.
int [int] smmSpendRotateFrom(int [int] ids, int cursor) {
	int [int] ordered;
	sort ids by value;
	foreach i, id in ids if (id > cursor) ordered[count(ordered)] = id;
	foreach i, id in ids if (id <= cursor) ordered[count(ordered)] = id;
	return ordered;
}
int [int] smmSpendRotate(int [int] ids, string cursorKey) { return smmSpendRotateFrom(ids, get_property(cursorKey).to_int()); }

// ---------------------------------------------------------------------------
// NPC resale: a positive-return pass before collection purchases.

// 14,261 bowls of rye sprouts (3.85M Meat) were bought in one pass on
// 2026-11-30 under a year of the whole mall's sales. The defaults now hold a
// month of a quarter of the mall's sales.
int kSmmSpendNPCDays = 30;
float kSmmSpendNPCShare = 0.25;

int smmSpendNPCDays() {
	string setting = get_property("smm.spend.npcBufferDays");
	return setting == "" ? kSmmSpendNPCDays : min(365, max(0, setting.to_int()));
}

float smmSpendNPCShare() {
	string setting = get_property("smm.spend.npcMarketShare");
	return setting == "" ? kSmmSpendNPCShare : min(1.0, max(0.0, setting.to_float()));
}

int smmSpendNPCSpleenValue() {
	string setting = get_property("smm.spend.npcSpleenValue");
	return setting == "" ? ceil(1.88 * max(0, kTurnValue)) : max(0, setting.to_int());
}

int smmSpendNPCHeld(item it) {
	return item_amount(it) + closet_amount(it) + storage_amount(it) + shop_amount(it) + equipped_amount(it);
}

item smmSpendNPCPants() {
	foreach pants in $items[Travoltan trousers, designer sweatpants, replica designer sweatpants]
		if ((item_amount(pants) > 0 || equipped_amount(pants) > 0) && can_equip(pants)) return pants;
	return $item[none]; // never buy equipment as an unbudgeted side effect
}

string smmSpendNPCLog() {
	string [int] logs = smmSpendSessionLogs();
	return count(logs) > 0 ? logs[0] : "";
}

record SmmSpendNPCOffer {
	SmmNRVendor vendor;
	SmmNRMarket market;
	float score;
};

record SmmSpendNPCJelly {
	boolean usable;
	int cash;
	int value;
};

SmmSpendNPCJelly smmSpendNPCQuote() {
	SmmSpendNPCJelly quote;
	if (my_spleen_use() >= spleen_limit()) return quote;
	item jelly = $item[sleaze jelly];
	if (!smmRPMayConsume(1, jelly)) return quote; // another owner holds the spleen
	boolean spare = item_amount(jelly) > 0 && smmMuseumSpareCopies(jelly) > 0;
	int average = floor(smmSpendAveragePrice(jelly));
	int price = mall_price(jelly);
	quote.usable = average > 0 && price > 0 && (spare || price <= smmPriceCap(average));
	if (quote.usable) {
		quote.cash = spare ? 0 : smmPriceCap(average); // the buy limit: anything eligible must be able to fill
		quote.value = max(quote.cash, ceil(spare ? smmMuseumOwnedValue(jelly, 1) : average)) + smmSpendNPCSpleenValue();
	}
	return quote;
}

// Final preparation may visit pages and buy one fresh jelly. Everything must
// finish BEFORE chewing: the only following game request is the single POST.
boolean smmSpendNPCBuy(SmmSpendNPCOffer offer, item pants, boolean fiveFinger,
	boolean canJelly, int jellyCash, int jellyValue) {
	item it = offer.vendor.it;
	item jelly = $item[sleaze jelly];
	if (canJelly && !smmRPMayConsume(1, jelly)) canJelly = false; // held since the quote
	int resale = offer.market.price;
	if (shop_amount(it) > 0) resale = min(resale, shop_price(it));
	int wanted = smmNRStockGap(offer.market.volume, smmSpendNPCDays(), smmSpendNPCShare(), smmSpendNPCHeld(it));
	SmmNRBatch batch = smmNRPlan(wanted, smmSpendBudget(), offer.vendor.base, resale, fiveFinger,
		canJelly && my_spleen_use() < spleen_limit(), jellyCash, jellyValue);
	if (batch.quantity < 1) return true;
	if (smmSpendDryRun()) {
		print("Spending (dry run): NPC resale " + batch.quantity + " " + it + " at " + batch.unitCost
			+ ", list at " + resale + "; projected profit " + batch.profit + ", " + offer.market.volume
			+ " sales / 14 complete days; " + (batch.jelly ? "one jelly immediately before one bulk purchase" : "pants only")
			+ ", conditional on the vendor price with " + pants + " equipped.", "blue");
		return true;
	}
	if (equipped_item($slot[pants]) != pants) return false;
	int plain = smmNRUnitCost(offer.vendor.base, fiveFinger, false);
	string page = visit_url("shop.php?whichshop=" + offer.vendor.shop);
	if (smmNRVisiblePrice(page, offer.vendor) != plain) return true; // locked store, outfit conflict, or changed price
	if (batch.jelly && jellyCash > 0) {
		int before = item_amount(jelly);
		SmmSpendOffer acquisition;
		acquisition.it = jelly; acquisition.quantity = 1; acquisition.limit = jellyCash;
		smmSpendBuy(acquisition, "one fresh jelly for NPC resale");
		if (item_amount(jelly) != before + 1) return true;
		// The cash is now booked. Charge its economic value, but do not reserve it twice.
		batch = smmNRPlan(wanted, smmSpendBudget(), offer.vendor.base, resale, fiveFinger, true, 0, jellyValue);
	}
	if (batch.quantity < 1) return true;
	if (batch.jelly && item_amount(jelly) < 1) return true;
	// Recheck the row after acquiring jelly; no fallback, split buy, or retrieval
	// is allowed once the one-purchase discount has been consumed.
	page = visit_url("shop.php?whichshop=" + offer.vendor.shop);
	if (equipped_item($slot[pants]) != pants || smmNRVisiblePrice(page, offer.vendor) != plain) return true;
	if (batch.worstCost > smmSpendBudget()) return true;
	string url = smmNRPurchaseURL(offer.vendor, batch.quantity) + "&pwd=" + my_hash();
	int beforeItems = item_amount(it);
	int beforeJelly = item_amount(jelly);
	int beforeSpleen = my_spleen_use();
	int beforeLogged = smmNRLoggedPurchases(smmSpendNPCLog());
	int beforeMeat = my_meat();
	int received; int paid;
	set_property(kSmmSpendNPCPendingKey, it.to_int() + ":" + batch.quantity + ":" + batch.unitCost + ":" + beforeMeat);
	try {
		if (batch.jelly) {
			boolean chewed = chew(1, jelly);
			if (!smmNRJellyConfirmed(chewed, beforeJelly, item_amount(jelly), beforeSpleen, my_spleen_use())) {
				print("Spending: jelly consumption was not confirmed; no NPC purchase sent. Reconcile " + kSmmSpendNPCPendingKey + ".", "red");
				return false;
			}
		}
		visit_url(url, true, false); // immediately after confirmed chew: exactly one item, one bulk request
	} finally {
		paid = max(0, beforeMeat - my_meat());
		received = item_amount(it) - beforeItems;
		int logged = smmNRLoggedPurchases(smmSpendNPCLog()) - beforeLogged;
		smmSpendBookShared(paid,logged-paid);
	}
	if (!smmNRReceiptOK(batch.quantity, received, paid, batch.unitCost)) {
		print("Spending: unexpected NPC receipt for " + it + ": received " + received + ", paid " + paid
			+ ". Spending stopped; reconcile " + kSmmSpendNPCPendingKey + " before clearing it.", "red");
		return false;
	}
	set_property(kSmmSpendNPCPendingKey, "");
	// Only the newly purchased copies are listed, keeping the per-buyer limit;
	// the ask is never under the market, even when that reprices older stock up.
	int ask = smmMarketAsk(resale, mall_price(it)); // never more than 10% under the market (#364)
	boolean listed = ask > 0 && put_shop(ask, shop_limit(it), received, it);
	if (!listed)
		print("Spending: " + (ask <= 0 ? "no mall price, not listing " : "listing failed for ") + received + " " + it + "; stock retained and counts against the next batch.", "orange");
	print("Spending: NPC resale bought " + received + " " + it + " for " + paid + (listed ? ", listing at " + ask + " each" : ", not listed")
		+ "; projected profit " + batch.profit + (batch.jelly ? " after jelly and spleen value" : " with pants only"), "blue");
	return true;
}

// One rotation step after the Pricegun lookup. When the site went down on
// this item, stop and leave the cursor on it for the next run. Otherwise the
// cursor moves on (one item Pricegun cannot answer must not stall the
// rotation), and only an answered item is quoted.
record SmmSpendQuoteStep { boolean stop; boolean moveCursor; boolean quote; };
SmmSpendQuoteStep smmSpendQuoteStep(boolean answered, boolean down) {
 SmmSpendQuoteStep step;
 step.stop = !answered && down;
 step.moveCursor = !step.stop;
 step.quote = answered;
 return step;
}

// A portfolio candidate: surplus to list, or copies missing while there is
// budget to buy them (with none, only listings are worth a quote).
boolean smmSpendPortfolioCandidate(int surplus, int missing, boolean canBuy) {
 return surplus > 0 || (missing > 0 && canBuy);
}

// Off unless smm.spend.npcResale = true (Sacha, 2026-12-09): 11 of the 6,954
// Bowls of Scorpions bought on 2026-12-01 sold in a week, about 110 Meat
// profit on 3.1M Meat held.
boolean smmSpendNPCResale() {
	if (get_property("smm.spend.npcResale") != "true" || smmSpendNPCDays() < 1) return true;
	item pants = smmSpendNPCPants();
	if (pants == $item[none]) { print("Spending: NPC resale needs owned discount pants in inventory or equipped.", "orange"); return true; }
	if (!refresh_shop()) { print("Spending: cannot refresh shop stock; skipping NPC resale.", "orange"); return true; }
	boolean fiveFinger = have_skill($skill[Five Finger Discount]);
	SmmSpendNPCJelly quote = smmSpendNPCQuote();
	SmmNRVendor [int] vendors;
	boolean [int] seen;
	int [int] ids;
	// No ASH function gives a shop's rows, so this reads KoLmafia's own file. It
	// comes back empty when KoLmafia runs in a folder reached through a junction (#689).
	string [int] storeLines = file_to_array("data/npcstores.txt");
	if (count(storeLines) == 0) {
		print("Spending: KoLmafia's NPC store list is unreadable; skipping NPC resale. Start KoLmafia from its real folder, not through a junction.", "orange");
		return true;
	}
	foreach n, line in storeLines {
		SmmNRVendor vendor = smmNRVendorLine(line);
		if (vendor.it == $item[none] || npc_price(vendor.it) <= 0 || smmSpendBuyBlock(vendor.it) != "") continue;
		vendors[count(vendors)] = vendor;
		int id = vendor.it.to_int();
		if (!seen[id]) { seen[id] = true; ids[count(ids)] = id; }
	}
	item previous = equipped_item($slot[pants]);
	string [string] saved;
	foreach pref in $strings[autoSatisfyWithMall, autoSatisfyWithNPCs, autoSatisfyWithCoinmasters, autoSatisfyWithCloset, autoSatisfyWithStorage, autoSatisfyWithStash]
		saved[pref] = get_property(pref);
	try {
		if (!smmSpendDryRun()) {
			foreach pref in saved set_property(pref, "false");
			if (!equip($slot[pants], pants) || equipped_item($slot[pants]) != pants) return true;
		}
		SmmSpendNPCOffer [int] offers;
		string [string] pages;
		int lookups;
		foreach n, id in smmSpendRotate(ids, "smm.spend.npcCursor") {
			if (lookups >= smmSpendMaxLookups()) break; // a Pricegun outage stops at smmSpendQuoteStep
			lookups += 1;
			item it = id.to_item();
			int average = floor(smmSpendAveragePrice(it));
			SmmSpendQuoteStep step = smmSpendQuoteStep(smmPricegunAnswered(it), smmPricegunDown());
			if (step.stop) break;
			if (step.moveCursor && !smmSpendDryRun()) set_property("smm.spend.npcCursor", id);
			if (!step.quote) continue;
			SmmNRMarket market = smmNRMarketFrom(smmSpendMarketResponses[it], average, now_to_int() / 86400000);
			if (!market.valid || market.volume < smmSpendMinSales()) continue;
			int resale = shop_amount(it) > 0 ? min(market.price, shop_price(it)) : market.price;
			int wanted = smmNRStockGap(market.volume, smmSpendNPCDays(), smmSpendNPCShare(), smmSpendNPCHeld(it));
			SmmSpendNPCOffer best;
			foreach v, vendor in vendors {
				if (vendor.it != it) continue;
				SmmNRBatch plan = smmNRPlan(wanted, smmSpendBudget(), vendor.base, resale, fiveFinger, quote.usable, quote.cash, quote.value);
				if (plan.quantity < 1) continue;
				if (!(pages contains vendor.shop)) pages[vendor.shop] = visit_url("shop.php?whichshop=" + vendor.shop);
				int visible = smmNRVisiblePrice(pages[vendor.shop], vendor);
				if (visible <= 0 || (!smmSpendDryRun() && visible != smmNRUnitCost(vendor.base, fiveFinger, false))) continue;
				float score = plan.profit / to_float(max(1, plan.worstCost));
				if (score > best.score) { best.vendor = vendor; best.market = market; best.score = score; }
			}
			if (best.score > 0) offers[count(offers)] = best;
		}
		sort offers by -value.score;
		foreach n, offer in offers {
			if (smmSpendBudget() < 1) break;
			// Re-evaluate spare copies and remaining spleen before every batch.
			quote = smmSpendNPCQuote();
			if (!smmSpendNPCBuy(offer, pants, fiveFinger, quote.usable, quote.cash, quote.value)) return false;
		}
	} finally {
		if (!smmSpendDryRun()) {
			if (equipped_item($slot[pants]) != previous && !equip($slot[pants], previous)) print("Spending: could not restore previous pants.", "orange");
			foreach pref, setting in saved set_property(pref, setting);
		}
	}
	return true;
}

// Copies of an item still to acquire to reach the Museum top ten.
int smmSpendTenGap(item it, SmmMuseumGoal goal) {
	return goal.known ? max(0, goal.tenth - smmMuseumDisplay(it) - smmMuseumStock(it)) : 0;
}
int smmSpendTenGap(item it) { return smmSpendTenGap(it, smmMuseumGoal(it)); }

// ---------------------------------------------------------------------------
// Keep-or-sell (#599): what the portfolio may buy of an item, and its listings.

// Items our shop sold copies of in the last 14 days, from the store log.
// Unknown when the log is empty: this shop always sells something, so an empty
// log is a failed read.
boolean smmSpendSalesRead;
boolean smmSpendSalesKnown;
boolean [item] smmSpendSold;
boolean [item] smmSpendSoldFrom(string [int] log, int since) {
	boolean [item] sold;
	foreach i, entry in log {
		SmmIncomeSale sale = smmIncomeSaleFrom(entry);
		if (!sale.valid || sale.stamp / 1000000 < since) continue; // yyMMdd
		item it = to_item(url_decode(sale.key.split_string("\\|")[2]));
		if (it != $item[none]) sold[it] = true;
	}
	return sold;
}
boolean smmSpendSoldLately(item it) {
	if (!smmSpendSalesRead) {
		string [int] log = get_shop_log();
		smmSpendSalesRead = true;
		smmSpendSalesKnown = count(log) > 0;
		smmSpendSold = smmSpendSoldFrom(log, timestamp_to_date(now_to_int() - 14 * 86400000, "yyMMdd").to_int());
	}
	return !smmSpendSalesKnown || (smmSpendSold contains it);
}

// Of a step marked "sell" the portfolio buys only while we hold no loose copy,
// list none and sold none in the last 14 days: otherwise it would buy back what
// we sell.
boolean smmSpendSellStepClear(item it) {
	if (get_property("smm.IR.museumDeposit") == "false") return false; // a copy it may not deposit would only be listed again
	int loose = item_amount(it) + closet_amount(it) + storage_amount(it) + equipped_amount(it);
	return loose < 1 && shop_amount(it) < 1 && !smmSpendSoldLately(it);
}

record SmmSpendWant {
	int gap;          // copies to buy, 0 for none
	boolean toTen;    // toward the top ten, not first place
	boolean sellStep; // a step marked "sell": bought whole or not at all, and exactly the bought copies are deposited
};
// The gap to buy for an item. The keep-or-sell test never limits it by cost
// (the purchases set c*): only a step marked "sell" waits for an empty stock.
SmmSpendWant smmSpendWantFrom(string pause, int display, int first, int tenth, int tenGap, int missing, boolean clear) {
	SmmSpendWant want;
	if (smmMuseumPauseTested(pause) && (pause == kSmmPauseSell || display >= tenth)) {
		want.sellStep = true;
		want.toTen = display < tenth;
		want.gap = clear ? max(0, (want.toTen ? min(first, tenth) : first) - display) : 0;
		return want;
	}
	want.toTen = tenGap > 0;
	want.gap = smmSpendPausedGapFrom(pause, want.toTen ? tenGap : missing, tenGap);
	return want;
}
SmmSpendWant smmSpendWanted(item it, SmmMuseumGoal goal) {
	string pause = smmMuseumPause(it);
	SmmSpendWant want = smmSpendWantFrom(pause, smmMuseumDisplay(it), goal.first, goal.tenth, smmSpendTenGap(it, goal),
		smmMuseumMissing(it, goal), smmMuseumPauseTested(pause) && smmSpendSellStepClear(it));
	want.gap = smmSpendBuyableGap(want.gap, smmSpendBuyBlock(it));
	return want;
}

// Sold by other hands than the portfolio's: a Mu by Sacha, at a price they
// choose, and the colossal by the garden's own listing rule while that is on.
boolean smmSpendSoldElsewhereFrom(int id, boolean colossalRule) { return id == 9812 || (id == 10488 && colossalRule); }
boolean smmSpendSoldElsewhere(item it) {
	return smmSpendSoldElsewhereFrom(it.to_int(), get_property("smm.IR.museumSell.10488") == "true");
}

// #591: copies to move into the case after a purchase. The Museum stock count
// takes in the closet and storage, so a gap bought after counting them is
// closed only if they go in too. The operating keep is met from stored copies
// first, so every inventory copy up to the pause's target goes in. Stored
// copies are pulled only when they close the milestone the purchase was for,
// and only up to it: this is not a sweep of storage into the case.
int smmSpendCaseDepositFrom(int inventory, int stored, int effectiveKeep, int display, int target, int milestone, int minInvFloor) {
 inventory = max(0, inventory); stored = max(0, stored); effectiveKeep = max(0, effectiveKeep);
 int floor = max(0, minInvFloor);
 int keepFlex = max(0, effectiveKeep - floor);
 int availInv = max(0, inventory - floor);
 int fromInventory = min(max(0, availInv - max(0, keepFlex - stored)), max(0, target - display));
 int loose = max(0, inventory + stored - effectiveKeep);
 int maxMovable = max(0, inventory + stored - floor);
 int closing = (milestone <= target && display + loose >= milestone) ? min(min(loose, maxMovable), max(0, milestone - display)) : 0;
 return max(fromInventory, closing);
}
int smmSpendCaseDepositFrom(int inventory, int stored, int keep, int display, int target, int milestone) {
 return smmSpendCaseDepositFrom(inventory, stored, keep, display, target, milestone, 0);
}

// Moves quantity owned copies into the case and returns the copies it gained,
// never more than asked. A short readback is judged on the game's recount,
// not KoLmafia's booking (an item name with a comma is booked wrong).
int smmSpendMoveToCase(item it, int quantity) {
 if (quantity <= 0) return 0;
 int before = dcReadStock(it).displayed;
 int confirmed = max(0, dcTransferDelta(it, quantity, false, smmMuseumMinInventoryFloor(it)));
 if (confirmed < quantity && !dcTransferTestMode) {
  smmMuseumRecount();
  confirmed = min(quantity, max(0, dcReadStock(it).displayed - before));
 }
 if (confirmed != quantity)
  print("Spending: Display Case transfer for " + it + " confirmed " + confirmed + " of " + quantity, "orange");

 return confirmed;
}

// Deposits what a purchase was for (smmSpendCaseDepositFrom) and returns the
// copies the case gained. milestone is the place the purchase aimed at: the
// top ten, or first place with its buffer.
int smmSpendDeposit(item it, int milestone) {
 if (!smmMuseumEnabled() || get_property("smm.IR.museumDeposit") == "false") return 0;
 SmmMuseumGoal goal = smmMuseumGoal(it);
 if (!goal.known) return 0;
 DCOwnedStock stock = dcReadStock(it);
 if (!stock.hasDisplay) return 0;
 if (!dcTransferTestMode) smmMuseumHeld(it); // trims a stale hold
 int target = smmMuseumPauseTargetFrom(smmMuseumPause(it), goal.first, goal.tenth, stock.displayed);
 int deposit = smmSpendCaseDepositFrom(stock.inventory, dcLooseOwned(stock) - max(0, stock.inventory), smmMuseumDepositKeep(it), stock.displayed, target, milestone, smmMuseumMinInventoryFloor(it));
 int confirmed = smmSpendMoveToCase(it, deposit);
 if (confirmed > 0 && !dcTransferTestMode) {
  set_property("_smm.spend.deposited", get_property("_smm.spend.deposited").to_int() + confirmed);
  print("Museum deposit confirmed: " + confirmed + " " + it + ", case now " + display_amount(it), "blue");
 }
 return confirmed;
}

// Deposits exactly the copies just bought of a step marked "sell" (#599), which
// smmSpendDeposit would leave out of the case. Returns the copies it gained.
int smmSpendBoughtDepositFrom(int bought, int milestone, int display) { return min(max(0, bought), max(0, milestone - display)); }
int smmSpendDepositBought(item it, int bought, int milestone) {
 if (!smmMuseumEnabled() || get_property("smm.IR.museumDeposit") == "false") return 0;
 int confirmed = smmSpendMoveToCase(it, smmSpendBoughtDepositFrom(bought, milestone, dcReadStock(it).displayed));
 if (confirmed > 0 && !dcTransferTestMode)
  set_property("_smm.spend.deposited", get_property("_smm.spend.deposited").to_int() + confirmed);
 return confirmed;
}

// Copies the case still needs for the milestone a purchase aimed at. c* is
// recorded only once this is 0: the case, not the stock count, holds the place.
int smmSpendCaseShortFrom(int milestone, int display) { return max(0, milestone - display); }

// One-time repair (#591): closes the next place of an item whose case plus
// loose copies reach it, moving exactly the copies it needs (the operating
// keep stays out, met from stored copies first). Nothing moves for a paused
// item, an unranked one or a place the copies cannot reach. Returns the
// copies moved, or with dryRun the copies it would move. Typed by hand:
//   ash import <smmSpend.ash>; smmSpendCloseCase($item[bolder boulder], true)
int smmSpendCloseCase(item it, boolean dryRun) {
 SmmMuseumGoal goal = smmMuseumGoal(it);
 DCOwnedStock stock = dcReadStock(it);
 if (!goal.known || !stock.hasDisplay) { print(it + ": no stored ranking or no Display Case; nothing moved", "orange"); return 0; }
 int milestone = stock.displayed < goal.tenth ? goal.tenth : goal.first;
 int target = smmMuseumPauseTargetFrom(smmMuseumPause(it), goal.first, goal.tenth, stock.displayed);
 int stored = dcLooseOwned(stock) - max(0, stock.inventory);
 int keep = smmMuseumDepositKeep(it);
 int floor = smmMuseumMinInventoryFloor(it);
 if (stock.displayed >= milestone) { print(it + ": case " + stock.displayed + " already holds " + milestone + "; nothing moved", "blue"); return 0; }
 if (milestone > target) { print(it + ": Museum pause " + smmMuseumPause(it) + "; nothing moved", "blue"); return 0; }
 int move = smmSpendCaseDepositFrom(stock.inventory, stored, keep, stock.displayed, milestone, milestone, floor);
 if (move <= 0 || stock.displayed + move < milestone) {
  print(it + ": case " + stock.displayed + ", loose " + dcLooseOwned(stock) + ", keep " + keep + ": cannot reach " + milestone + "; nothing moved", "blue");
  return 0;
 }
 print(it + ": case " + stock.displayed + " -> " + milestone + ", moving " + move + " (" + max(0, move - max(0, stock.inventory)) + " from the closet or storage), keep " + keep
  + (dryRun ? " (dry run)" : ""), "blue");
 return dryRun ? move : smmSpendMoveToCase(it, move);
}

// The repair over a list of item IDs ("11105,11102,..."): the total moved.
int smmSpendCloseCases(string ids, boolean dryRun) {
 int total;
 foreach i, id in split_string(ids, ",") {
  if (id.to_int() <= 0) continue;
  item it = id.to_int().to_item();
  if (it != $item[none]) total += smmSpendCloseCase(it, dryRun);
 }
 print("Display Case repair" + (dryRun ? " (dry run)" : "") + ": " + total + " copies", "blue");
 return total;
}


// Museum gaps that are not on sale (smmSpendPortfolio, smm.spend.rankPass).
// What the collection budget still allows after the first two passes goes to
// whole gaps: to the top ten for every item before any toward first place,
// the smallest quoted ceiling cost first within the bounded lookup pool.
// Historical prices only seed discovery order, never purchase order or
// affordability. Each copy is paid at most smmSpendRankCap(average), the average
// sale price plus smm.spend.rankCapPercent (default 0). Only gaps whose full
// ceiling cost fits are attempted; limited listings can still cause partial
// fills, which do not establish a place. (For context: a sale gap is paid at
// most the lower of the quote and the average less smm.spend.minDiscount.)
// On 2026-11-24 nine such gaps (about 2.5M Meat for nine #1 places) were
// bought by hand after the day was over.
boolean smmSpendRankPassOn() { return get_property("smm.spend.rankPass") != "false"; }

record SmmSpendGap {
	item it;
	int quantity;
	int estimate;
	boolean toTen;
	int limit;
};

// Separate tiers avoid a fixed numeric offset putting a very large top-ten
// gap behind a first-place gap. Quoted costs replace discovery estimates.
SmmSpendGap [int] smmSpendRankOrder(SmmSpendGap [int] gaps, boolean quoted) {
	SmmSpendGap [int] ten;
	SmmSpendGap [int] first;
	foreach i, gap in gaps {
		if (gap.quantity <= 0 || (quoted && gap.limit <= 0)) continue;
		SmmSpendGap ranked; // ASH record assignment aliases the original record
		ranked.it = gap.it;
		ranked.quantity = gap.quantity;
		ranked.estimate = quoted ? gap.quantity * gap.limit : gap.estimate;
		ranked.limit = gap.limit;
		ranked.toTen = gap.toTen;
		if (ranked.toTen) ten[count(ten)] = ranked;
		else first[count(first)] = ranked;
	}
	sort ten by value.estimate;
	sort first by value.estimate;
	SmmSpendGap [int] ordered;
	foreach i, gap in ten ordered[count(ordered)] = gap;
	foreach i, gap in first ordered[count(ordered)] = gap;
	return ordered;
}

// Discovery continues after the last examined item; a bounded quote pool
// cannot silently starve later candidates behind stale or unaffordable ones.
SmmSpendGap [int] smmSpendRankScan(SmmSpendGap [int] gaps, int cursor) {
	int start = 0;
	foreach i, gap in gaps if (gap.it.to_int() == cursor) start = i + 1;
	SmmSpendGap [int] ordered;
	foreach i, gap in gaps if (i >= start) ordered[count(ordered)] = gap;
	foreach i, gap in gaps if (i < start) ordered[count(ordered)] = gap;
	return ordered;
}

boolean smmSpendRankAffordable(SmmSpendGap gap, int budget) {
	return gap.quantity > 0 && gap.limit > 0 && gap.quantity <= max(0, budget) / gap.limit;
}

// A candidate whose quote came to nothing (no sales history, too few sales,
// nothing listed at or under the ceiling, a glut in our shop, or an action that
// did not go through) is left for smm.spend.rankRetryDays days (default 3), so the same
// candidates cannot use up every lookup each day and keep the rest from ever
// being looked at. Kept in smm.spend.portfolioMiss as id:day pairs.
//
// A candidate's miss is cleared only when its planned action went through
// (a surplus listing was made, or copies were bought); unplanned quotes, too
// few copies listed and failed buys or listings stay misses.
void smmSpendSettleMiss(int [int] misses, item it, boolean done) {
 if (done) remove misses[it.to_int()];
}

// c* (Meat per Museum point) from a purchase: a whole gap bought outright
// prices one milestone, recorded as twice its cost (smmMuseumRankValue halves
// it again). 0 when the purchase was partial or not a whole gap.
int smmSpendPlacePrice(boolean whole, int stillMissing, int spent) {
 return whole && stillMissing <= 0 && spent > 0 ? 2 * spent : 0;
}

// The recorded c* is the dearest whole gap bought today (#426,
// maximize-daily-goals-plan.md step 3): a cheaper gap bought later in the pass,
// or by a later run the same day, never lowers it. Returns the price to
// record, or 0 to leave the record as it is.
string kSmmSpendPlacePriceDayKey = "_smm.museum.placePriceDay";
int smmSpendPlacePriceRecord(int dayMax, int passMax) {
 return passMax > max(0, dayMax) ? passMax : 0;
}

// The steady c* (#599, F7 question 4; garden.md 5.2.1): the median of the last
// seven buying days, once there are five. A buying day is one on which a whole
// gap was bought; its value is the dearest of them. An average would follow
// one or two dear days. The spending step keeps the days in
// smm.museum.placePriceDays ("<yyyyMMdd>:<price>,...", oldest first) and writes
// the median to smm.museum.placePrice, so every reader of c* gets it.
string kSmmSpendPriceDaysKey = "smm.museum.placePriceDays";
int kSmmSpendSteadyDays = 7;
int kSmmSpendSteadyLeast = 5;
int [int] smmSpendPriceDays(string stored) {
 int [int] days;
 foreach i, pair in stored.split_string(",") {
  string [int] parts = pair.split_string(":");
  if (count(parts) == 2 && parts[0].is_integer() && parts[1].is_integer() && parts[0].to_int() > 0 && parts[1].to_int() > 0)
   days[parts[0].to_int()] = parts[1].to_int();
 }
 return days;
}
string smmSpendPriceDaysAdd(string stored, int day, int price) {
 int [int] days = smmSpendPriceDays(stored);
 if (day > 0 && price > 0) days[day] = max(days[day], price);
 string out;
 int skip = count(days) - kSmmSpendSteadyDays;
 foreach date, value in days { // by date
  if (skip > 0) { skip -= 1; continue; }
  out += (out == "" ? "" : ",") + date + ":" + value;
 }
 return out;
}
int smmSpendSteadyPrice(string stored) {
 int [int] values;
 foreach date, value in smmSpendPriceDays(stored) values[count(values)] = value;
 if (count(values) < kSmmSpendSteadyLeast) return 0;
 sort values by value;
 int middle = count(values) / 2;
 return count(values) % 2 == 1 ? values[middle] : (values[middle - 1] + values[middle]) / 2;
}

// Fallback c* for a pass that bought no whole gap: twice the quoted cost of the
// cheapest verified whole gap the allowance could not cover. Folds one gap's
// cost into the best estimate so far (0 = none yet).
int smmSpendPlaceEstimate(int best, int gapCost) {
 if (gapCost <= 0) return max(0, best);
 int price = 2 * gapCost;
 return best <= 0 || price < best ? price : best;
}

// A day number for the KoL day: the next rollover's timestamp is the same all
// day and moves by a day at rollover, whatever the computer's time zone.
// Logged out (rollover() is 0) the UTC day stands in.
int smmSpendToday() { int next = rollover(); return next > 0 ? next / 86400 : now_to_int() / 86400000; }

int smmSpendRankRetryDays() {
	string explicit = get_property("smm.spend.rankRetryDays");
	return explicit == "" ? 3 : max(1, explicit.to_int());
}

boolean smmSpendRankDue(int missDay, int today, int retryDays) {
	return missDay <= 0 || today - missDay >= retryDays;
}

int [int] smmSpendRankMisses(string stored) {
	int [int] misses;
	foreach i, pair in stored.split_string(",") {
		string [int] parts = pair.split_string(":");
		if (count(parts) == 2 && parts[0].is_integer() && parts[1].is_integer())
			misses[parts[0].to_int()] = parts[1].to_int();
	}
	return misses;
}

// Only misses still inside the retry window are kept.
string smmSpendRankMissString(int [int] misses, int today, int retryDays) {
	string out = "";
	foreach id, day in misses {
		if (smmSpendRankDue(day, today, retryDays)) continue;
		out += (out == "" ? "" : ",") + id + ":" + day;
	}
	return out;
}

// Parse KoLmafia's `searchmall` output (`MallPriceManager.searchMall` summary
// lines: `  <qty> @ <price> meat`, where `<qty>` sums `PurchaseRequest.getLimit()`
// per price tier). Because `searchmall` aggregates raw results without
// `canPurchase()` filtering, injects available NPC offers independently of the
// bounded Mall store sample (`sampleLimit`), and does not tag which tiers came
// from NPC stores, `available` is an upper bound on buyable supply, and
// `complete` is true only when either:
//   - fewer than `sampleLimit` total copies were returned (proving fewer than
//     `sampleLimit` Mall stores were returned), or
//   - a tier strictly above `maxPrice` was observed for an item with no
//     accessible NPC store (`!is_npc_item(it) && npc_price(it) <= 0`) and
//     quantity below `kSmmSpendNpcMaxQuantity` (proving the price-sorted Mall
//     sample passed the ceiling rather than showing an injected NPC offer).
SmmMallSupply smmSpendParseMallSupply(item it, int wanted, int maxPrice, string output, int sampleLimit) {
	SmmMallSupply supply;
	if (it == $item[none] || wanted < 1 || maxPrice < 1 || output == "") return supply;
	SmmMallListing [int] eligible;
	int totalListed = 0;
	boolean sawAboveMax = false;
	boolean npcPossible = is_npc_item(it) || npc_price(it) > 0;
	foreach _, rawLine in split_string(output, "\\r?\\n") {
		string line = replace_all(create_matcher("^\\s+|\\s+$", rawLine), "");
		if (line == "") continue;
		matcher m = create_matcher("^([0-9,]+)\\s+@\\s+([0-9,]+)\\s+[Mm]eat$", line);
		if (!find(m)) continue;
		int qty = to_int(to_string(replace_string(group(m, 1), ",", "")));
		int price = to_int(to_string(replace_string(group(m, 2), ",", "")));
		if (qty < 1 || price < 1) continue;
		supply.known = true;
		supply.listings += 1;
		totalListed += qty;
		if (price > maxPrice) {
			if (!npcPossible && qty < kSmmSpendNpcMaxQuantity)
				sawAboveMax = true;
			continue;
		}
		SmmMallListing entry;
		entry.price = price;
		entry.quantity = qty;
		eligible[count(eligible)] = entry;
	}
	supply.complete = supply.known && (sawAboveMax || sampleLimit <= 0 || totalListed < sampleLimit);
	sort eligible by value.price;
	foreach _, entry in eligible {
		int remaining = max(0, wanted - supply.available);
		int take = min(entry.quantity, remaining);
		if (take > 0) supply.totalCost += take * entry.price;
		supply.available += entry.quantity;
	}
	return supply;
}

SmmMallSupply smmSpendParseMallSupply(item it, int wanted, int maxPrice, string output) {
	return smmSpendParseMallSupply(it, wanted, maxPrice, output, kSmmSpendMallSearchLimit);
}

// Query live Mall price summaries via `searchmall` (read-only) to detect
// confirmed insufficient supply at or under `maxPrice` before buying a whole
// gap. Passing this check does not certify complete buyable supply because
// `searchmall` aggregates unfiltered results over a bounded store sample.
SmmMallSupply smmSpendCheckMallSupply(item it, int wanted, int maxPrice) {
	SmmMallSupply empty;
	if (it == $item[none] || wanted < 1 || maxPrice < 1 || my_id() < 1) return empty;
	if (it.name.contains_text("\"") || to_lower_case(it.name).contains_text("with limit")) return empty;
	string out = cli_execute_output("searchmall \"" + it.name + "\" with limit " + kSmmSpendMallSearchLimit);
	return smmSpendParseMallSupply(it, wanted, maxPrice, out, kSmmSpendMallSearchLimit);
}

// Plan v5 3.3 (#472): the same summary lines as price tiers, cheapest first.
SmmMallListing [int] smmSpendParseMallTiers(string output) {
	SmmMallListing [int] tiers;
	foreach _, rawLine in split_string(output, "\\r?\\n") {
		matcher m = create_matcher("^([0-9,]+)\\s+@\\s+([0-9,]+)\\s+[Mm]eat$", replace_all(create_matcher("^\\s+|\\s+$", rawLine), ""));
		if (!find(m)) continue;
		SmmMallListing tier;
		tier.quantity = to_int(to_string(replace_string(group(m, 1), ",", "")));
		tier.price = to_int(to_string(replace_string(group(m, 2), ",", "")));
		if (tier.quantity >= 1 && tier.price >= 1) tiers[count(tiers)] = tier;
	}
	sort tiers by value.price;
	return tiers;
}

// The tiers players' shops offer. KoLmafia puts an NPC store's own offer in the
// same search as PurchaseRequest.MAX_QUANTITY (2^24 - 1) copies, whatever its
// price, and adds players' copies at that price to the row: that many come off
// it, and only a rest above 0 stays (#576).
SmmMallListing [int] smmSpendPlayerTiers(SmmMallListing [int] tiers) {
	SmmMallListing [int] players;
	foreach _, tier in tiers {
		int quantity = tier.quantity >= kSmmSpendNpcMaxQuantity ? tier.quantity - kSmmSpendNpcMaxQuantity : tier.quantity;
		if (quantity < 1) continue;
		SmmMallListing player;
		player.price = tier.price;
		player.quantity = quantity;
		players[count(players)] = player;
	}
	return players;
}

// The mall price at a depth: the lowest price tier at which the cumulative
// quantity reaches `depth`, 0 when the tiers returned never reach it (the
// search gave no price). `searchmall` counts the character's own shop and does
// not name stores, so the own lot (ownQty copies at ownPrice) is taken out of
// the tier at its own price first: never more than that tier holds, no other
// tier is touched and no tier counts below 0.
int smmSpendMallDepthPriceFrom(SmmMallListing [int] tiers, int depth, int ownPrice, int ownQty) {
	if (depth < 1) return 0;
	int reached = 0;
	int ownLeft = max(0, ownQty);
	foreach _, tier in tiers {
		int others = tier.quantity;
		if (tier.price == ownPrice) {
			int own = min(others, ownLeft);
			others -= own;
			ownLeft -= own;
		}
		reached += others;
		if (reached >= depth) return tier.price;
	}
	return 0;
}

// One live exact-match `searchmall`, sent as smmSpendCheckMallSupply sends it:
// a game request that always goes out and replaces KoLmafia's cached price.
// "" when logged out or the name cannot be quoted.
string smmSpendSearchMallOutput(item it) {
	if (it == $item[none] || my_id().to_int() < 1) return "";
	if (it.name.contains_text("\"") || to_lower_case(it.name).contains_text("with limit")) return "";
	return cli_execute_output("searchmall \"" + it.name + "\" with limit " + kSmmSpendMallSearchLimit);
}

// The search and the tier read in one call (one game request), for callers
// that need only the price at one depth.
int smmSpendMallDepthPrice(item it, int depth, int ownPrice, int ownQty) {
	return smmSpendMallDepthPriceFrom(smmSpendParseMallTiers(smmSpendSearchMallOutput(it)), depth, ownPrice, ownQty);
}

// A whole gap is bought only when the search shows every copy of it at or
// under the ceiling. A failed search, or a bounded sample that shows too few,
// leaves the stock unknown, so nothing is bought (#546).
boolean smmSpendWholeGapBlocked(SmmMallSupply supply, int wanted) {
	return !supply.known || supply.available < max(0, wanted);
}

// ---------------------------------------------------------------------------
// Portfolio quotes: ceilings and copies on sale (plan 3.2 item 4, 3.3 item 2)

// A Museum gap with a verified average and mall quote.
record SmmSpendQuote {
	item it;
	boolean toTen;
	int gap;       // copies missing
	float average;
	int price;     // mall_price: the fifth-cheapest copy
	boolean wholeOnly; // a step marked "sell" (#599): the whole gap or nothing
};

// Which quotes get a mall search for copies on sale, at most maxChecks. First
// those whose quote is itself under the sale cap, then those within 1.25 times
// it, where one to four cheaper copies may be listed; each in queue order.
int [int] smmSpendSaleChecks(SmmSpendQuote [int] quotes, float minDiscount, int maxChecks) {
	int [int] picks;
	foreach pass in $ints[1, 2] {
		foreach i, q in quotes {
			if (count(picks) >= maxChecks) return picks;
			int cap = smmSpendSaleCap(q.average, minDiscount);
			if (cap < 1 || q.price < 1 || q.gap < 1) continue;
			boolean onSale = q.price <= cap;
			if (pass == 1 ? onSale : (!onSale && q.price * 4 <= cap * 5)) picks[count(picks)] = i;
		}
	}
	return picks;
}

record SmmSpendSale {
	int quantity; // copies of the gap listed at or under the cap; 0 when none are known
	int limit;    // the price of the dearest of them
};

// The copies of a gap on sale in a search's price tiers. Our own shop's copies
// are taken out of the tier at their price: they cannot be bought.
SmmSpendSale smmSpendSaleFrom(SmmMallListing [int] tiers, int gap, int cap, int ownPrice, int ownQty) {
	SmmSpendSale sale;
	foreach i, tier in tiers {
		if (tier.price > cap || sale.quantity >= gap) break;
		int others = tier.quantity - (tier.price == ownPrice ? min(tier.quantity, max(0, ownQty)) : 0);
		if (others < 1) continue;
		sale.quantity = min(gap, sale.quantity + others);
		sale.limit = tier.price;
	}
	return sale;
}

// The purchase to offer for a quoted gap; quantity 0 for none. Copies known to
// be on sale come first, no more of them than are listed, so the plan never
// reserves budget for copies that are not there. Without any, the gap is
// offered whole up to the rank ceiling.
SmmPortfolioOffer smmSpendGapOffer(SmmSpendQuote q, SmmSpendSale sale, float minDiscount, boolean rankPass, int rankCapPercent) {
	SmmPortfolioOffer offer;
	if (q.average <= 0 || q.price <= 0 || q.gap <= 0) return offer;
	offer.it = q.it; offer.toTen = q.toTen;
	if (sale.quantity > 0 && sale.limit > 0 && sale.limit <= smmSpendSaleCap(q.average, minDiscount) && (!q.wholeOnly || sale.quantity >= q.gap)) {
		offer.whole = q.wholeOnly;
		offer.quantity = min(q.gap, sale.quantity);
		offer.limit = sale.limit;
		// at the cap itself 1 - 800/1000.0 comes out just under 0.2
		offer.discount = max(max(0.2, minDiscount), 1.0 - sale.limit / q.average);
		return offer;
	}
	int cap = smmSpendRankCap(q.average, rankCapPercent);
	if (!rankPass || q.price > cap) return offer;
	offer.whole = true; offer.quantity = q.gap; offer.limit = cap;
	return offer;
}


// ---------------------------------------------------------------------------
// The order the portfolio spends its Pricegun and mall quotes in (plan 3.3
// item 1). Three lanes share smm.spend.maxLookups, 60 by default:
//   - gaps with a stored price (35): to the top ten first, cheapest gap first;
//   - gaps without one (10), so cheap items KoLmafia never priced are found;
//   - surplus to list (15): most Meat first.
// A lane that cannot fill its share leaves the rest to the others. Half of a
// priced lane is its best candidates; the other half (all of the unpriced
// lane) goes round by item id from the lane's cursor, so every candidate is
// reached over the days however the prices move.
string kSmmSpendGapCursorKey = "smm.spend.portfolioCursor";
string kSmmSpendDiscoveryCursorKey = "smm.spend.discoveryCursor";
string kSmmSpendSurplusCursorKey = "smm.spend.surplusCursor";

record SmmSpendSlot {
	int id;
	string cursor; // the cursor this look moves; "" for a ranked candidate
};

SmmSpendSlot [int] smmSpendLane(int [int] ranked, int [int] rotated, int slots, string cursorKey) {
	SmmSpendSlot [int] lane;
	boolean [int] taken;
	foreach i, id in ranked {
		if (i >= (slots + 1) / 2) break;
		lane[count(lane)] = new SmmSpendSlot(id, "");
		taken[id] = true;
	}
	foreach i, id in rotated {
		if (count(lane) >= slots) break;
		if (!(taken contains id)) lane[count(lane)] = new SmmSpendSlot(id, cursorKey);
	}
	return lane;
}

int [int] smmSpendGapIds(SmmSpendGap [int] gaps) {
	int [int] ids;
	foreach i, gap in gaps ids[i] = gap.it.to_int();
	return ids;
}

// gaps and surplus: one entry an item, estimate = copies x historical_price,
// 0 when KoLmafia has no stored price. The lanes take turns, so a Pricegun
// outage part-way does not leave one of them out.
SmmSpendSlot [int] smmSpendPortfolioQueue(SmmSpendGap [int] gaps, SmmSpendGap [int] surplus, int gapCursor, int discoveryCursor, int surplusCursor, int lookups) {
	SmmSpendGap [int] priced; int [int] unpriced;
	foreach i, gap in gaps {
		if (gap.estimate > 0) priced[count(priced)] = gap;
		else unpriced[count(unpriced)] = gap.it.to_int();
	}
	int surplusSlots = min(count(surplus), max(lookups / 4, lookups - count(gaps)));
	int gapSlots = min(count(gaps), lookups - surplusSlots);
	int discoverySlots = min(gapSlots, min(count(unpriced), max(gapSlots * 10 / 45, gapSlots - count(priced))));
	int [int] pricedRank = smmSpendGapIds(smmSpendRankOrder(priced, false));
	int [int] pricedIds = smmSpendGapIds(priced);
	SmmSpendGap [int] worth;
	foreach i, gap in surplus if (gap.estimate > 0) worth[count(worth)] = gap;
	sort worth by -value.estimate;
	int [int] none;
	SmmSpendSlot [int, int] lanes;
	lanes[0] = smmSpendLane(pricedRank, smmSpendRotateFrom(pricedIds, gapCursor), gapSlots - discoverySlots, kSmmSpendGapCursorKey);
	lanes[1] = smmSpendLane(smmSpendGapIds(worth), smmSpendRotateFrom(smmSpendGapIds(surplus), surplusCursor), surplusSlots, kSmmSpendSurplusCursorKey);
	lanes[2] = smmSpendLane(none, smmSpendRotateFrom(unpriced, discoveryCursor), discoverySlots, kSmmSpendDiscoveryCursorKey);
	SmmSpendSlot [int] queue;
	int total = gapSlots + surplusSlots;
	int turn = 0;
	while (count(queue) < total && turn < total) {
		foreach n in lanes if (lanes[n] contains turn) queue[count(queue)] = lanes[n][turn];
		turn += 1;
	}
	return queue;
}

// Canonical Crimbo 2026 item list owned exclusively by crimbo.store for surplus
// listing (daily sales caps, shop-stock limits, gem reserves and hand-sold
// exclusions). Shared with smmDailyCrimbo.ash (#370).
string [int] smmSpendCrimboItemNames() {
	string [int] names;
	foreach i, name in split_string("Crimbonium pickaxe,Hell diamond,Hell ruby,Hell sapphire,Hell emerald,Hell hematite,Hell amethyst,"
		+ "torment jacks,deviled ham,smoldering fireball,chicken vapor,ice-cold bath bomb,bloodsicle,can of Stinky String,bottle of Lacryma Diaboli,"
		+ "cursed top,absent turkey,slimy hand,virgin sex on the beach,familiar shackle,charred marionette,snow devil,Emetize-Me Emily,Madness Ball,"
		+ "crusty sock monkey,shard of Helletite,Hell nostril,sinful perfume,abandoned beer,rickety shackles,"
		+ "desk flask,model fortress,charred bunting,stophenge,ice cube from Hell,delousing powder,Hell newspaper,pamphlet of banishing,old infernal key,"
		+ "accursed fruit,unused birthday cupcake,warm toilet hooch,infernal chisel,tortured egg,infernal lightning rod,slightly-burned popcorn,"
		+ "twice-burned ashes,old infernal lockbox,accursed flour,infernal xylophone mallet,ultraconcentrated patchouli oil,blood of the damned,"
		+ "crystal cocoa,crown of Hell,scepter of Hell,demonhorn cap,double-ended trumpet,d3-99,"
		+ "gift-wrapping scissors,demon cuticle,infernal shaker,encoded tattoo,Hellish tattoo,"
		+ "flame-broiled sinner,flash-frozen sinner,bile-drowned sinner,oblivion-haunted sinner,lard-bound sinner,"
		+ "sizzling soul shackles,freezing soul shackles,stinking soul shackles,eerie soul shackles,greasy soul shackles,"
		+ "Proclamation of Hell's Toasty Fire,Proclamation of Hell's Frigid Wastes,Proclamation of Hell's Foulest Pits,Proclamation of Hell's Bleakest Expanses,Proclamation of Hell's Depraved Depths,"
		+ "Hellforged belt buckle,Hellflame belt buckle,Hellfrost belt buckle,Hellbarf belt buckle,Hellscream belt buckle,Hellsmut belt buckle,"
		+ "Grimoire of Wrath,Grimoire of Wrath (used),Grimoire of Gluttony,Grimoire of Gluttony (used),Grimoire of Sloth,Grimoire of Sloth (used),"
		+ "Grimoire of Greed,Grimoire of Greed (used),Grimoire of Lust,Grimoire of Lust (used),Grimoire of Envy,Grimoire of Envy (used),"
		+ "Grimoire of Pride,Grimoire of Pride (used),Lilith's pudding,infernal jigsaw puzzle piece,single pomegranate seed,shot of pomegranate schnapps,"
		+ "Helletite ring,Helletite earrings,Helletite choker", ",")
		names[count(names)] = name;
	return names;
}

// Decision D5 (#515): the guard tower drops are held for inventory, not
// cased. No script sells, lists, reprices or deposits them: crimbo.store skips
// them and the surplus portfolio never offers them (smmSpendCrimboSellBlocked).
boolean smmSpendHeldKeepFrom(string itemName) {
	string n = itemName.to_lower_case();
	return n == "demonhorn cap" || n == "double-ended trumpet" || n == "d3-99"
		|| n == "infernal shaker";
}

boolean [string] smmSpendCrimboManagedCache;
boolean smmSpendCrimboSellBlockedFrom(string itemName) {
	if (smmSpendHeldKeepFrom(itemName)) return true;
	if (count(smmSpendCrimboManagedCache) == 0) {
		foreach i, name in smmSpendCrimboItemNames()
			smmSpendCrimboManagedCache[name.to_lower_case()] = true;
	}
	return smmSpendCrimboManagedCache contains itemName.to_lower_case();
}
// Crimbo 2026 plan v5 3.4 (#525): spare tiny plastics are held, not sold (last
// year's rose from 1.5M at the close to 5M by June). This year's begin at item
// 12458 (tiny plastic Demon Torturer, then Damned Soul and the advent
// doors still to come, whose names this KoLmafia may not know yet), so the hold
// is every "tiny plastic" item from that number on. The class figurines and
// older Crimbos' plastics (all below it) are not held by this rule.
int kSmmSpendCrimboFirstTinyPlastic = 12458;
boolean smmSpendCrimboTinyPlasticFrom(string itemName, int id) {
	return id >= kSmmSpendCrimboFirstTinyPlastic && itemName.to_lower_case().index_of("tiny plastic ") == 0;
}
boolean smmSpendCrimboSellBlocked(item it) {
	return smmSpendCrimboSellBlockedFrom(it.name) || smmSpendCrimboTinyPlasticFrom(it.name, it.to_int());
}
// Surplus the portfolio must not list: the held Crimbo items above, and an
// item whose Museum pause holds (#590), or that is sold elsewhere (#599). A
// copy can still be listed by hand.
boolean smmSpendListBlocked(item it, SmmMuseumGoal goal) {
	return smmSpendCrimboSellBlocked(it) || smmSpendSoldElsewhere(it) || smmMuseumPauseHolds(it, goal);
}

// ---------------------------------------------------------------------------
// The keep-or-sell test's own steps (#599). Each does nothing while
// smm.IR.keepOrSell is not true.

// Kept steps: closes the ones the owned copies reach, closet and storage
// included, with the exact count. The route deposits only inventory copies.
void smmSpendKeepDeposits() {
	if (!smmKeepSellOn() || !smmMuseumEnabled() || !have_display() || get_property("smm.IR.museumDeposit") == "false") return;
	foreach id in kSmmKeepSellItems {
		item it = id.to_item();
		if (!smmMuseumStored(it)) continue; // a lookup is the user's step: a ranked item is deposited
		SmmMuseumGoal goal = smmMuseumGoal(it);
		if (!goal.known) continue;
		int target = smmMuseumPauseTarget(it, goal);
		int display = smmMuseumDisplay(it);
		int step = display < goal.tenth ? goal.tenth : goal.first;
		if (step <= display || step > target || display + smmMuseumStock(it) < step) continue;
		int moved = smmSpendCloseCase(it, smmSpendDryRun());
		if (moved > 0 && !smmSpendDryRun())
			set_property("_smm.spend.deposited", get_property("_smm.spend.deposited").to_int() + moved);
	}
}

// One buying day's test of every item's next step, against the steady c*. An
// answer changes only after three buying days in a row (smmKeepSellNext).
void smmSpendKeepSellTest(int day, int steady) {
	if (!smmKeepSellOn() || steady <= 0) return;
	foreach id, row in kSmmKeepSellItems {
		item it = id.to_item();
		if (smmMuseumInUse(id) || !smmMuseumStored(it)) continue;
		SmmMuseumGoal goal = smmMuseumGoal(it);
		int display = smmMuseumDisplay(it);
		if (!goal.known || display >= goal.first) continue;
		boolean toTen = display < goal.tenth;
		if (!smmKeepSellTested(row, toTen)) continue;
		int missing = (toTen ? min(goal.first, goal.tenth) : goal.first) - display;
		string key = smmKeepSellKey(id, toTen);
		string start = smmKeepSellStart(row, toTen);
		string before = get_property(key);
		string after = smmKeepSellNext(start, before, day, smmKeepSellResult(missing, smmSpendAveragePrice(it), steady));
		if (after == before) continue;
		set_property(key, after);
		string answer = smmKeepSellAnswerFrom(start, after);
		if (answer != smmKeepSellAnswerFrom(start, before))
			print("Keep-or-sell: " + it + " is now \"" + answer + "\" for " + (toTen ? "the top ten" : "first place") + " (" + missing + " copies, steady c* " + steady + ")", "blue");
	}
}

// KoLUtils' sale and spending guards read what the case still keeps from
// smm.IR.museumKeepTo.<item ID>: "ten", "none", or blank for its own rule.
string smmSpendKeepToFrom(string pause) { return pause == kSmmPauseKeepTen ? "ten" : pause == kSmmPauseSell ? "none" : ""; }
void smmSpendKeepToWrite() {
	foreach id in kSmmKeepSellItems {
		string key = "smm.IR.museumKeepTo." + id;
		string value = smmSpendKeepToFrom(smmMuseumPause(id.to_item()));
		if (get_property(key) != value) set_property(key, value);
	}
}

// The copies for sale that will not sell by themselves: more than 180 days of
// our expected sales, or too rarely sold to list. "" when they will.
string smmSpendByHandFrom(int spare, float rate, boolean byHand) {
	if (spare < 1) return "";
	if (byHand) return "sold by hand";
	if (rate <= 0) return "too rarely sold to list";
	return spare > 180 * rate ? "more than 180 days of sales" : "";
}
string kSmmSpendByHandKey = "_smm.spend.sellByHand"; // close.report names them (cleared at rollover)
void smmSpendByHandReport() {
	if (!smmKeepSellOn()) return;
	string out;
	foreach id in kSmmKeepSellItems {
		item it = id.to_item();
		if (!smmSpendReportedFrom(smmMuseumPause(it)) || !smmMuseumStored(it) || (id == 10488 && smmSpendSoldElsewhere(it))) continue;
		SmmMuseumGoal goal = smmMuseumGoal(it);
		if (!goal.known) continue;
		int spare = max(0, smmMuseumDisplay(it) + smmMuseumStock(it) - smmMuseumWanted(it, goal)) + shop_amount(it);
		if (spare < 1) continue;
		boolean byHand = smmSpendSoldElsewhere(it); // named whatever its market
		float rate = byHand ? 0.0 : smmSpendDailyRate(it);
		if (!byHand && rate <= 0 && !smmPricegunAnswered(it)) continue; // no answer says nothing about the market
		string why = smmSpendByHandFrom(spare, rate, byHand);
		if (why != "") out += (out == "" ? "" : "; ") + spare + " " + it + " (" + why + ")";
	}
	if (!smmSpendDryRun()) set_property(kSmmSpendByHandKey, out);
	if (out != "") print("Keep-or-sell: list or place by hand: " + out, "orange");
}

// One quote pool and one cash allocation for both collection purchases and
// inventory surplus listings. No purchase probes precede the comparison.
string kSmmSpendPortfolioMissKey = "smm.spend.portfolioMiss";
string smmSpendCraftDiscoverHook;
string smmSpendCraftDispatchHook;
boolean smmSpendAbortPortfolio;

// The submission hook is deliberately unbound. It must persist intent before
// dispatch, return a classified receipt and never fall back to a native buy.
string smmSpendReceiptHook;
SmmSpendReceipt smmSpendBuyMallReceipt(item it, int qty, int limit, string reason) {
 SmmSpendReceipt refused;
 refused.status="disabled";
 refused.freeze=true;
 if (qty<1 || limit<100 || limit>999999999 || smmSpendDryRun() || smmSpendReadOnly ||
     get_property("smm.daily.buyFence")!="" || smmSpendBuyBlock(it)!="" || !smmCraftTransport("mall")) return refused;
 if (qty>smmSpendBudget()/limit || smmDailyPurchaseLimit(limit,smmSpendAveragePrice(it))<limit) return refused;
 if (smmSpendReceiptHook=="" || !smmSpendSyncCraft() || !smmCraftTransport("mall")) return refused;
 return call SmmSpendReceipt smmSpendReceiptHook("mall",it,qty,limit,reason);
}

SmmSpendReceipt smmSpendBuyNPCReceipt(item it, int qty, int price, string reason) {
 SmmSpendReceipt refused;
 refused.status="disabled";
 refused.freeze=true;
 if (qty<1 || price<1 || smmSpendDryRun() || smmSpendReadOnly ||
     get_property("smm.daily.buyFence")!="" || smmSpendBuyBlock(it)!="" || !smmCraftTransport("npc")) return refused;
 if (qty>smmSpendBudget()/price || npc_price(it)!=price ||
     smmDailyPurchaseLimit(price,smmSpendAveragePrice(it))<price) return refused;
 if (smmSpendReceiptHook=="" || !smmSpendSyncCraft() || !smmCraftTransport("npc")) return refused;
 return call SmmSpendReceipt smmSpendReceiptHook("npc",it,qty,price,reason);
}

void smmSpendPortfolio() {
 if (smmSpendAbortPortfolio) return;
 if (!smmMuseumEnabled() || !have_display()) return;
 // What we already list decides what may be added, and is not for sale to us.
 if (!refresh_shop()) { print("Spending: cannot refresh shop stock; skipping the Display Case portfolio.","orange"); return; }
 // A candidate whose quote came to nothing waits rankRetryDays before it is
 // quoted again (smm.spend.portfolioMiss), so the same dead ends do not take
 // the lookups every day.
 int today=smmSpendToday(); int retryDays=smmSpendRankRetryDays();
 int [int] misses=smmSpendRankMisses(get_property(kSmmSpendPortfolioMissKey));
 SmmPortfolioOffer [int] offers;
 SmmPortfolioCraftState craftCtx;
 boolean crafts=false;
 if (smmSpendCraftDiscoverHook!="" && smmSpendCraftDispatchHook!="")
  crafts=call boolean smmSpendCraftDiscoverHook(offers,craftCtx);
 if (smmSpendAbortPortfolio) return;
 boolean canBuy=smmSpendCollectionBudget()>0;
 SmmSpendGap [int] gaps; SmmSpendGap [int] surpluses;
 smmSpendSalesRead=false; // read the store log afresh, once, if a sell step asks
 foreach it in $items[] {
  if (!it.tradeable || !smmMuseumDisplayable(it) || !smmMuseumStored(it)) continue;
  if (!smmSpendRankDue(misses[it.to_int()],today,retryDays)) continue;
  SmmMuseumGoal goal=smmMuseumGoal(it);
  if (!goal.known) continue;
  int surplus=smmSpendListBlocked(it,goal) ? 0 : smmSpendSurplus(it,goal.first,true);
  SmmSpendWant want=smmSpendWanted(it,goal);
  if (!smmSpendPortfolioCandidate(surplus,want.gap,canBuy)) continue;
  SmmSpendGap candidate;
  candidate.it=it;
  candidate.toTen=surplus<=0 && want.toTen;
  candidate.quantity=surplus>0 ? surplus : want.gap;
  candidate.estimate=max(0,historical_price(it))*candidate.quantity;
  if (surplus>0) surpluses[count(surpluses)]=candidate; else gaps[count(gaps)]=candidate;
 }
 int [item] gapCost; // quoted cost of each verified whole gap, for the fallback c*
 SmmSpendQuote [int] quotes;
 float [item] dailyRate; int glutted;
 foreach i, look in smmSpendPortfolioQueue(gaps,surpluses,get_property(kSmmSpendGapCursorKey).to_int(),
   get_property(kSmmSpendDiscoveryCursorKey).to_int(),get_property(kSmmSpendSurplusCursorKey).to_int(),smmSpendMaxLookups()) {
  item it=look.id.to_item();
  float average=smmSpendAveragePrice(it);
  SmmSpendQuoteStep step=smmSpendQuoteStep(smmPricegunAnswered(it),smmPricegunDown());
  if (step.stop) break; // a Pricegun outage (cached answers still count)
  // Only the rotation moves a cursor; the ranked candidates are picked afresh each run.
  if (step.moveCursor && look.cursor!="" && !smmSpendDryRun()) set_property(look.cursor,look.id);
  // No answer from Pricegun says nothing about the item: no miss is kept.
  if (!step.quote) continue;
  misses[look.id]=today; // cleared below if its action goes through (smmSpendSettleMiss)
  if (average<=0) continue;
  SmmMuseumGoal goal=smmMuseumGoal(it);
  int surplus=smmSpendListBlocked(it,goal) ? 0 : smmSpendSurplus(it,goal.first,true);
  if (surplus>0) {
   dailyRate[it]=smmSpendDailyRate(it);
   int quantity=smmListingQuantity(surplus,dailyRate[it],shop_amount(it));
   if (quantity<=0) { glutted+=1; continue; }
   int price=mall_price(it);
   if (price<=0) continue;
   SmmPortfolioOffer offer;
   offer.it=it; offer.sell=true; offer.quantity=quantity;
   offer.limit=max(autosell_price(it)+1,min(price,floor(average)));
   if (shop_amount(it)>0) offer.limit=min(offer.limit,shop_price(it));
   offers[count(offers)]=offer;
   continue;
  }
  if (smmSpendSalesVolume(it)<smmSpendMinSales()) continue;
  SmmSpendQuote quote;
  quote.it=it; quote.average=average;
  SmmSpendWant want=smmSpendWanted(it,goal);
  quote.toTen=want.toTen;
  quote.wholeOnly=want.sellStep;
  quote.gap=want.gap;
  if (quote.gap<=0) continue;
  quote.price=mall_price(it);
  if (quote.price>0) quotes[count(quotes)]=quote;
 }
 // mall_price is the fifth-cheapest copy, so a few cheaper ones are only seen
 // in a mall search, which also says how many there are to buy.
 SmmSpendSale [int] sales;
 int saleChecks; int onSale;
 foreach n, i in smmSpendSaleChecks(quotes,smmSpendMinDiscount(),smmSpendMaxSaleChecks()) {
  SmmSpendQuote quote=quotes[i];
  saleChecks+=1;
  sales[i]=smmSpendSaleFrom(smmSpendParseMallTiers(smmSpendSearchMallOutput(quote.it)),quote.gap,
   smmSpendSaleCap(quote.average,smmSpendMinDiscount()),shop_price(quote.it),shop_amount(quote.it));
  if (sales[i].quantity>0) onSale+=1;
 }
 foreach i, quote in quotes {
  SmmSpendSale sale=(sales contains i) ? sales[i] : new SmmSpendSale(); // none checked: no copies known on sale
  SmmPortfolioOffer offer=smmSpendGapOffer(quote,sale,smmSpendMinDiscount(),smmSpendRankPassOn(),smmSpendRankCapPercent());
  if (offer.quantity<=0) continue;
  if (offer.whole) gapCost[quote.it]=offer.quantity*quote.price;
  offers[count(offers)]=offer;
 }
 print("Spending: portfolio sale checks "+saleChecks+" of at most "+smmSpendMaxSaleChecks()+", "+onSale+" with copies on sale; "
  +glutted+" surplus items not listed (our shop holds a week of sales, or the market is not steady).","blue");
 SmmPortfolioOffer [int] plan=crafts ? smmPortfolioPlan(offers,smmSpendCollectionBudget(),craftCtx) : smmPortfolioPlan(offers,smmSpendCollectionBudget());
 print("Spending: portfolio selected "+count(plan)+" actions from "+count(offers)+" verified quotes; listings contribute no spending allowance.","blue");
 // A whole gap the plan left out is one the allowance could not cover.
 boolean [item] planned; int placeEstimate;
 foreach i, choice in plan planned[choice.it]=true;
 foreach it, cost in gapCost if (!(planned contains it)) placeEstimate=smmSpendPlaceEstimate(placeEstimate,cost);
 int passPlacePrice; item passPlaceItem;
 try { foreach i, choice in plan {
  if (smmSpendAbortPortfolio) return;
  if (choice.craft) {
   if (!crafts || !call boolean smmSpendCraftDispatchHook(choice)) { smmSpendAbortPortfolio=true; return; }
   continue;
  }
  item it=choice.it;
  SmmMuseumGoal goal=smmMuseumGoal(it);
  if (choice.sell) {
   int surplus=smmSpendListBlocked(it,goal) ? 0 : smmSpendSurplus(it,goal.first,goal.known);
   int inShop=shop_amount(it);
   int quantity=min(choice.quantity,smmListingQuantity(surplus,dailyRate[it],inShop));
   if (quantity<=0) continue;
   boolean listed=false;
   int ask=smmMarketAsk(choice.limit,mall_price(it)); // never more than 10% under the market (#364)
   if (ask<=0) print("Spending"+(smmSpendDryRun()?" (dry run)":"")+": no mall price for "+it+"; surplus not listed","orange");
   else {
    print("Spending"+(smmSpendDryRun()?" (dry run)":"")+": list "+quantity+" of "+surplus+" surplus "+it+" at "+ask+" (shop "+inShop+", target "
     +smmListingTarget(dailyRate[it])+", expected sales "+to_string(dailyRate[it],"%.2f")+" a day)","blue");
    if (!smmSpendDryRun()) {
     listed=put_shop(ask,shop_limit(it),quantity,it);
     if (!listed) print("Spending: surplus listing failed for "+it,"orange");
    }
   }
   smmSpendSettleMiss(misses,it,listed);
   continue;
  }
  SmmSpendWant want=smmSpendWanted(it,goal);
  int missing=want.toTen==choice.toTen ? want.gap : 0;
  if (missing<=0 || (choice.whole && missing>choice.quantity)) continue;
  SmmSpendOffer buyOffer;
  buyOffer.it=it; buyOffer.limit=choice.limit; buyOffer.quantity=min(choice.quantity,missing);
  int collectionBudget=smmSpendCollectionBudget();
  if (choice.limit<=0 || collectionBudget<choice.limit) continue;
  if (choice.whole && buyOffer.quantity>collectionBudget/choice.limit) continue;
  if (!choice.whole) buyOffer.quantity=min(buyOffer.quantity,collectionBudget/choice.limit);
  if (buyOffer.quantity<=0) continue;
  if (choice.whole) {
   // The search counts our own shop's copies too: they are not for sale to us.
   int own=shop_amount(it)>0 && shop_price(it)<=buyOffer.limit ? shop_amount(it) : 0;
   SmmMallSupply supply=smmSpendCheckMallSupply(it,buyOffer.quantity,buyOffer.limit);
   if (smmSpendWholeGapBlocked(supply,buyOffer.quantity+own)) {
    print("Spending: "+(supply.known ? "only "+max(0,supply.available-own) : "no known supply")+" of "+buyOffer.quantity+" "+it+" listed at or under "+buyOffer.limit+"; skipping partial portfolio gap","orange");
    continue;
   }
  }
  int had=item_amount(it);
  int spent=smmSpendBuy(buyOffer,"portfolio "+(choice.toTen ? "top-ten" : "first-place")+" allocation");
  smmSpendSettleMiss(misses,it,spent>0);
  if (spent<=0) continue;
  int milestone=choice.toTen ? goal.tenth : goal.first;
  int deposited=want.sellStep ? smmSpendDepositBought(it,item_amount(it)-had,milestone) : smmSpendDeposit(it,milestone);
  int placePrice=smmSpendLastBuyEstimated ? 0 : smmSpendPlacePrice(choice.whole,smmSpendCaseShortFrom(milestone,dcReadStock(it).displayed),spent);
  if (placePrice>passPlacePrice) { passPlacePrice=placePrice; passPlaceItem=it; }
 } }
 // Saved even when an action aborts: what went through is no miss, and a gap
 // that was bought still prices the Museum.
 finally { if (!smmSpendDryRun()) {
  set_property(kSmmSpendPortfolioMissKey,smmSpendRankMissString(misses,today,retryDays));
  int dearest=smmSpendPlacePriceRecord(get_property(kSmmSpendPlacePriceDayKey).to_int(),passPlacePrice);
  if (dearest>0) {
   int day=smmGameDate().to_int();
   string days=smmSpendPriceDaysAdd(get_property(kSmmSpendPriceDaysKey),day,dearest);
   int steady=smmSpendSteadyPrice(days);
   set_property(kSmmSpendPriceDaysKey,days);
   set_property("smm.museum.placePrice",(steady>0 ? steady : dearest).to_string());
   set_property("smm.museum.placePriceItem",passPlaceItem.to_int().to_string());
   set_property(kSmmSpendPlacePriceDayKey,dearest.to_string());
   smmSpendKeepSellTest(day,steady);
  } else if (passPlacePrice<=0 && placeEstimate>0)
   set_property("smm.museum.placePriceEstimate",placeEstimate.to_string());
 } }
}

// The whole step. Can run any number of times a day: each run spends only what
// the budget still allows, so a later run picks up Meat netted since the last.
void smmSpendRunSteps() {
 if (!smmSpendDryRun() && !smmSpendSyncCraft()) {
  smmSpendAbortPortfolio=true;
  print("Spending blocked by unresolved craft history","red");
  return;
 }
	if (!smmSpendEnabled()) {
		print("Spending is off (smm.spend.enabled=false).", "blue");
		return;
	}
	if (!can_interact()) {
		print("Spending: the mall is not available.", "orange");
		return;
	}
	smmSpendDayStart();
	smmSpendReport();
	if (get_property(kSmmSpendNPCPendingKey) != "") {
		print("Spending: interrupted/ambiguous NPC batch; reconcile " + kSmmSpendNPCPendingKey + " before clearing it.", "red");
		return;
	}
	if (smmSpendBudget() > 0) {
		smmSpendPositiveReturn();
		if (smmSpendBudget() > 0 && !smmSpendNPCResale()) {
			smmSpendReport(); smmSpendDayClose(); return;
		}
		smmSpendReport();
	}
	if (!smmSpendDryRun()) smmSpendKeepToWrite();
	smmSpendKeepDeposits();
	smmSpendPortfolio();
	if (smmSpendAbortPortfolio) return;
	smmSpendByHandReport();
	if (!smmSpendDryRun()) smmSpendKeepToWrite(); // the case, or an answer, may have changed
	smmSpendDayClose(); // the next day opens from here, so later sales count as its net
}

// Pricegun answers are saved even when a step aborts, so the next run does
// not ask the site again.
void smmSpendRun() {
	try { smmSpendRunSteps(); }
	finally { smmPricegunFlush(); }
}
