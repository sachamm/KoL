// The pickaxe ladder's own ledger (Crimbo 2026 plan v5 3.1, issue #473): the
// arithmetic shared by smmSpend.ash (the day's net) and
// smmDailyCrimboPickaxe.ash (the ladder). Zero-import leaf, like
// smmPurchaseLog.ash, so both can import it with no cycle.
//
// A Crimbonium pickaxe bought at Uncle P's Antiques to sell again is stock,
// not spending: its cost comes back with the sale. So the ladder's buys are
// kept out of operating spend (smmPurchaseLog.ash) and the day's net is put
// right here: the cost of pickaxes bought today and still held or listed is
// added back, and the cost of pickaxes bought on an earlier day and sold today
// is taken off (only the margin is income).

string kSmmPXLotsKey = "smm.crimbo.pickaxeLots";        // kept across days: unsold pickaxes at cost, oldest first, "yyyyMMdd:cost|..."; day 0 = found in stock, cost assumed
string kSmmPXBoughtKey = "_smm.crimbo.pickaxeBought";   // cleared at rollover: the cost of each pickaxe bought today that the ledger already holds, "cost,cost"
string kSmmPXHeldKey = "smm.crimbo.pickaxeHeld";        // kept across days: how many of those lots are in inventory, not yet in the shop
string kSmmPXCarriedSoldKey = "_smm.crimbo.pickaxeCarriedSold"; // cleared at rollover: cost of pickaxes bought on an earlier day that left the stock today
int kSmmPXAssumedCost = 1000000; // a pickaxe found in stock with no record: Uncle P's first price before discounts

// While the ladder is on (report or act) or holds stock, crimbo.store lists no
// pickaxe: a shop has one price for an item, so a drop listed at the store's own
// price would reprice the ladder's whole lot, and come back to the ladder as a
// pickaxe with no record. Drops then wait in inventory (pre-review, #473).
boolean smmPXLadderOwnsListing(string mode, string lots) {
	string m = mode.to_lower_case();
	return m == "report" || m == "act" || lots != "";
}

record SmmPXLot {
	int day;  // yyyyMMdd; 0 when the cost is assumed
	int cost;
};

SmmPXLot [int] smmPXParseLots(string text) {
	SmmPXLot [int] lots;
	foreach i, part in split_string(text, "\\|") {
		matcher m = create_matcher("^([0-9]{1,8}):([0-9]{1,12})$", part);
		if (!find(m)) continue;
		SmmPXLot lot;
		lot.day = group(m, 1).to_int();
		lot.cost = group(m, 2).to_int();
		lots[count(lots)] = lot;
	}
	return lots;
}

string smmPXFormatLots(SmmPXLot [int] lots) {
	buffer out;
	foreach i, lot in lots {
		if (length(out) > 0) out.append("|");
		out.append(lot.day + ":" + lot.cost);
	}
	return out.to_string();
}

int [int] smmPXParseCosts(string text) {
	int [int] costs;
	foreach i, part in split_string(text, ",")
		if (create_matcher("^[0-9]{1,12}$", part).find()) costs[count(costs)] = part.to_int();
	return costs;
}

string smmPXFormatCosts(int [int] costs) {
	buffer out;
	foreach i, cost in costs {
		if (length(out) > 0) out.append(",");
		out.append(cost.to_string());
	}
	return out.to_string();
}

int smmPXSum(int [int] costs) {
	int total = 0;
	foreach i, cost in costs total += cost;
	return total;
}

// What each Uncle P pickaxe purchase in a session log really cost, in order.
// KoLmafia's own "buy" line carries the price it expected (on 17 Dec 2026 it
// said "buy 10 ... for 900000 each" for one pickaxe that cost 900,000 and for
// the next that cost 990,000), so the cost is the "You spent" line under it,
// and only a purchase that shows one pickaxe arriving counts.
int [int] smmPXLogCosts(string log) {
	int [int] costs;
	matcher m = create_matcher("(?m-s)^buy [0-9,]+ Crimbonium pickaxes? for [0-9,]+ each from Uncle P's Antiques[ \\t\\r]*\\nYou spent ([0-9,]+) Meat\\.?[ \\t\\r]*\\nYou acquire an item: Crimbonium pickaxe[ \\t\\r]*$", log);
	while (find(m)) {
		int cost = group(m, 1).to_int(); // to_int reads "1,080,000" as 1080000
		if (cost > 0) costs[count(costs)] = cost;
	}
	return costs;
}

// The costs in `found` that `known` does not already hold, each copy counted
// once (two purchases at one price are two costs).
int [int] smmPXNewCosts(int [int] found, int [int] known) {
	int [int] left;
	foreach i, cost in known left[cost] += 1;
	int [int] fresh;
	foreach i, cost in found {
		if (left[cost] > 0) { left[cost] -= 1; continue; }
		fresh[count(fresh)] = cost;
	}
	return fresh;
}

record SmmPXBook {
	SmmPXLot [int] lots;  // unsold, oldest first
	int held;             // how many of them are in inventory (the rest are in the shop)
	int imported;         // purchases taken from the session log (bought by hand or by another script)
	int assumed;          // pickaxes found in stock with no record, added at the assumed cost
	int gone;             // lots that left the stock (sold, or moved away)
	int goneCost;         // their cost
	int goneAssumed;      // how many of them had an assumed cost
	int goneCarriedCost;  // the cost of those bought on an earlier day (a real day and cost)
};

// Brings the ledger in line with the stock. The ledger's pickaxes are the
// ones in the shop plus the `heldRecorded` it knows to be in inventory (bought
// and not yet listed); any other pickaxe in inventory (a drop, a tool) is not
// its business. Purchases the ledger has not seen are added as today's lots,
// held in inventory. A pickaxe in the shop with no record goes in front at
// the assumed cost. When the ledger holds more than the stock, the oldest lots
// have left it (first in, first out).
SmmPXBook smmPXReconcile(SmmPXLot [int] lots, int inShop, int have, int heldRecorded, int [int] newCosts, int today) {
	SmmPXBook book;
	SmmPXLot [int] all;
	foreach i, lot in lots all[count(all)] = lot;
	foreach i, cost in newCosts {
		SmmPXLot lot;
		lot.day = today;
		lot.cost = cost;
		all[count(all)] = lot;
		book.imported += 1;
	}
	int n = count(all);
	int listed = max(0, inShop);
	// pickaxes moved to the shop by hand are no longer held
	book.held = min(min(max(0, have), max(0, heldRecorded) + book.imported), max(0, n - listed));
	int stock = listed + book.held;
	while (book.assumed < stock - n) {
		SmmPXLot lot;
		lot.day = 0;
		lot.cost = kSmmPXAssumedCost;
		book.lots[count(book.lots)] = lot;
		book.assumed += 1;
	}
	int drop = max(0, n - stock);
	foreach i, lot in all {
		if (i < drop) {
			book.gone += 1;
			book.goneCost += lot.cost;
			if (lot.day == 0) book.goneAssumed += 1;
			else if (lot.day < today) book.goneCarriedCost += lot.cost;
			continue;
		}
		book.lots[count(book.lots)] = lot;
	}
	return book;
}

int smmPXCostOn(SmmPXLot [int] lots, int today) {
	int total = 0;
	foreach i, lot in lots if (lot.day == today && today > 0) total += lot.cost;
	return total;
}

int smmPXCostBefore(SmmPXLot [int] lots, int today) {
	int total = 0;
	foreach i, lot in lots if (lot.day != today) total += lot.cost;
	return total;
}

int smmPXCountOn(SmmPXLot [int] lots, int today) {
	int n = 0;
	foreach i, lot in lots if (lot.day == today && today > 0) n += 1;
	return n;
}

// What the ladder changes in the day's net: plus the cost of today's
// pickaxes still held or listed, less the cost of earlier days' pickaxes that
// left the stock today (already recorded, and seen now).
int smmPXNetAdjustFrom(string lots, string boughtToday, int [int] logCosts, int inShop, int have, int heldRecorded, int today, int carriedSoldRecorded) {
	SmmPXBook book = smmPXReconcile(smmPXParseLots(lots), inShop, have, heldRecorded, smmPXNewCosts(logCosts, smmPXParseCosts(boughtToday)), today);
	return smmPXCostOn(book.lots, today) - max(0, carriedSoldRecorded) - book.goneCarriedCost;
}

// What close.spend writes back when it records the Meat the next day opens
// from (Codex review, #473): the ledger brought in line with the stock, as the
// ladder's own run does. A pickaxe that sold before the close has its Meat in
// that opening balance; left on the stored lots, the next day's reconciliation
// would take its cost off that day's net as well. The books are kept as the
// ladder keeps them: in act, or in any mode while the ledger holds stock.
record SmmPXClose {
	boolean write;   // false: nothing to write
	string lots;
	int held;
	string bought;
	int carriedSold; // today's carried-sold total, with what left the stock since the last look
};

SmmPXClose smmPXCloseFrom(string mode, string lots, string boughtToday, int [int] logCosts, int inShop, int have, int heldRecorded, int today, int carriedSoldRecorded) {
	SmmPXClose close;
	if (mode.to_lower_case() != "act" && lots == "") return close;
	int [int] bought = smmPXParseCosts(boughtToday);
	int [int] fresh = smmPXNewCosts(logCosts, bought);
	SmmPXBook book = smmPXReconcile(smmPXParseLots(lots), inShop, have, heldRecorded, fresh, today);
	foreach i, cost in fresh bought[count(bought)] = cost;
	close.write = true;
	close.lots = smmPXFormatLots(book.lots);
	close.held = book.held;
	close.bought = smmPXFormatCosts(bought);
	close.carriedSold = max(0, carriedSoldRecorded) + book.goneCarriedCost;
	return close;
}
