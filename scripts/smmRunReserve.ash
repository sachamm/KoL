// Run reserves (Sacha, 2026-12-14): every item a daily run uses has a
// keep-on-hand amount equal to what one run uses (data/smm-run-reserve.txt).
// smmdaily's reserve.stock step buys each up to it before anything uses them,
// and dc.ash and the Museum step never display copies below it.
// Zero-import leaf module.

string kSmmRunReserveFile = "smm-run-reserve.txt";
int [string, item] smmRunReserveFileMap; // mode ("buy" or "keep"), item -> quantity
int [item] smmRunReserveMap;
boolean [item] smmRunReserveBuy;
boolean smmRunReserveLoaded;

void smmRunReserveLoad() {
	if (smmRunReserveLoaded) return;
	if (!file_to_map(kSmmRunReserveFile, smmRunReserveFileMap) || count(smmRunReserveFileMap) == 0)
		print("smmRunReserve: could not read " + kSmmRunReserveFile + "; no run reserves are kept", "orange");
	foreach mode, it, n in smmRunReserveFileMap {
		if (mode != "buy" && mode != "keep") print("smmRunReserve: unknown mode '" + mode + "' for " + it + "; kept, not bought", "orange");
		if (it == $item[none] || n < 1) {
			print("smmRunReserve: skipped a " + mode + " row with no known item or no quantity (" + it + ", " + n + ")", "orange");
			continue;
		}
		smmRunReserveMap[it] = max(smmRunReserveMap[it], n);
		if (mode == "buy") smmRunReserveBuy[it] = true;
	}
	smmRunReserveLoaded = true;
}

// Every item with a run reserve, buy or keep.
int [item] smmRunReserves() { smmRunReserveLoad(); return smmRunReserveMap; }

// Whether reserve.stock buys this item (mode "buy").
boolean smmRunReserveBuys(item it) { smmRunReserveLoad(); return smmRunReserveBuy contains it; }

int smmRunReserve(item it) {
	int [item] reserves = smmRunReserves();
	return (reserves contains it) ? max(0, reserves[it]) : 0;
}

// Copies to buy so that what is on hand (inventory and closet) reaches the reserve.
int smmRunReserveShortfall(int onHand, int reserve) { return max(0, reserve - max(0, onHand)); }

// Copies to take from the closet so inventory reaches the reserve.
int smmRunReserveFromCloset(int inventory, int closet, int reserve) {
	return min(max(0, closet), smmRunReserveShortfall(inventory, reserve));
}

// The most reserve.stock pays for one copy. Only reserve.stock may skip the
// average-price ceiling (Sacha, 2026-12-14), but a spiked mall price must not
// raise its cap with it (Sacha, 2026-12-23, #424): the cap is the lowest of
// twice the mall price, twice Pricegun's average sale price and the item cap.
// With no average (0), only a row with an item cap is bought, at no more than
// that cap. A current quote is always required. An item cap of zero means none.
// 0 means do not buy; the caller also refuses when the mall price is above the cap.
int smmRunReserveCap(int mallPrice, float average, int itemCap) {
	if (mallPrice <= 0) return 0;
	int cap = 2 * mallPrice;
	if (average > 0) cap = min(cap, floor(2 * average));
	else if (itemCap <= 0) return 0;
	return itemCap > 0 ? min(cap, itemCap) : cap;
}

// Why a row was refused, for the orange reserve.stock line.
string smmRunReserveCapWhy(int mallPrice, float average, int itemCap) {
	if (average <= 0) return itemCap > 0
		? "no Pricegun average, so only up to its item cap " + itemCap
		: "no Pricegun average and no item cap";
	return "cap is the lowest of 2x mall " + (2 * mallPrice) + ", 2x average " + floor(2 * average)
		+ (itemCap > 0 ? " and item cap " + itemCap : "");
}

// Item caps that predate run reserves.
int smmRunReserveItemCap(item it) {
	if (it == $item[shard of double-ice]) return 1000; // Sacha, 2026-12-02
	return 0;
}

// One item's reserve is ready when its inventory (where fights use it) holds
// the reserve; an untradeable item only needs whatever the closet can add.
boolean smmRunReserveInInventory(int inventory, int closet, boolean tradeable, int reserve) {
	if (inventory >= reserve) return true;
	return !tradeable && closet < 1;
}

// Done when every bought reserve item that can be had is in inventory at its reserve.
boolean smmRunReserveStocked() {
	foreach it, reserve in smmRunReserves()
		if (smmRunReserveBuys(it) && !smmRunReserveInInventory(item_amount(it), closet_amount(it), it.tradeable, reserve)) return false;
	return true;
}
