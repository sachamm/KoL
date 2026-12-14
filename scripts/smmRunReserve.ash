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
	file_to_map(kSmmRunReserveFile, smmRunReserveFileMap);
	foreach mode, it, n in smmRunReserveFileMap {
		if (it == $item[none] || n < 1) continue;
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

// Purchase cap: 2x the current mall price (Sacha, 2026-12-02); 0 when no price.
int smmRunReserveCap(int mallPrice) { return mallPrice > 0 ? 2 * mallPrice : 0; }

// Buys every reserved item up to its reserve. Reserve stock is operating
// spend for the run itself, so it does not wait for the day's spending
// allowance; it still respects the no-buy fence. Returns copies bought.
int smmRunReserveStock() {
	if (get_property("smm.daily.buyFence") != "") {
		print("reserve.stock: no-buy fence active; nothing bought (run smmdaily reset if a crash left it)", "orange");
		return 0;
	}
	int bought = 0;
	foreach it, reserve in smmRunReserves() {
		if (!smmRunReserveBuys(it)) continue;
		int onHand = item_amount(it) + closet_amount(it);
		int short = smmRunReserveShortfall(onHand, reserve);
		if (short < 1) continue;
		if (closet_amount(it) > 0) take_closet(min(short, closet_amount(it)), it);
		short = smmRunReserveShortfall(item_amount(it), reserve);
		if (short < 1) continue;
		if (!it.tradeable) {
			print("reserve.stock: " + it + " is short by " + short + " and cannot be bought", "orange");
			continue;
		}
		int price = mall_price(it);
		int cap = smmRunReserveCap(price);
		if (cap < 1) {
			print("reserve.stock: no mall price for " + it + "; " + short + " short", "orange");
			continue;
		}
		int got = buy(short, it, cap);
		bought += got;
		print("reserve.stock: " + it + ": had " + onHand + ", reserve " + reserve + ", bought " + got + " at up to " + cap + " Meat"
			+ (got < short ? " (" + (short - got) + " still short)" : ""), got < short ? "orange" : "blue");
	}
	return bought;
}

// Done when every reserved item that can be had is on hand at its reserve.
boolean smmRunReserveStocked() {
	foreach it, reserve in smmRunReserves()
		if (smmRunReserveBuys(it) && it.tradeable && item_amount(it) + closet_amount(it) < reserve) return false;
	return true;
}
