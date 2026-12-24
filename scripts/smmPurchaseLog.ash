// Shared session-log purchase parser and D4 booking arithmetic.
// Zero-import leaf module imported by both smmSpend.ash and smmDailyGate.ash
// so standalone spending checks and daily close booking share one parser with
// no import cycles.

record SmmDPurchase {
	string name;
	int quantity;
	int price;     // each
	string source; // "shop #123" or an NPC store's name
	boolean mall;
	boolean garbo;     // requested inside a completed smmDTGarboRun segment
	boolean openGarbo; // requested inside a trailing open BEGIN segment (no END yet)
	boolean ladder;    // the pickaxe ladder's own ledger (plan v5 3.1, #473): never operating spend
};

record SmmDPurchaseBooking {
	int count;
	int total;
	int logGarbo;
	int garbo;
	int openGarbo;
	boolean hasOpenGarbo;
	int operating;
	int garboPending;
	string openGarboCommitted; // "<segment start>:<Meat>" of a trailing open segment already committed to operating
};

// A "smmDaily <kind> BEGIN|END <id>" marker line. KoLmafia's logprint writes
// it to the session log as " > smmDaily garbo BEGIN <id>", with a leading
// space before the "> " prefix (every session log from 14 to 23 Dec 2026), so
// the pattern takes optional blanks before and after the ">". A pattern that
// required the line to start with ">" or the marker matched no real segment
// and booked every garbo purchase as operating spend (#304).
string smmDLogMarkerPattern(string kind) {
	return "(?m-s)^[ \\t]*(?:>[ \\t]*)?smmDaily " + kind + " (BEGIN|END) ([^ \\t\\r\\n]+)[ \\t\\r]*$";
}

// Plan v5 3.1 (#473): a Crimbonium pickaxe bought at Uncle P's Antiques to
// sell again is on the pickaxe ladder's own ledger (smmPickaxeLedger.ash),
// whoever bought it: KoLmafia's line for it carries the price it expected, not
// the price paid (17 Dec 2026: eight pickaxes that cost 9,720,000 Meat were
// logged as 23,400,000), so booking it would empty the day's budget and set
// the financial hold.
boolean smmDLadderPickaxeLine(string name, string source) {
	return source == "Uncle P's Antiques" && (name == "Crimbonium pickaxe" || name == "Crimbonium pickaxes");
}
// The ladder's sale coupons are the mall purchases it made between its own
// matched "smmDaily pickaxe BEGIN <id>" and "smmDaily pickaxe END <id>" lines.
// A coupon bought anywhere else, or inside a segment with no END, is booked
// as any other purchase.
boolean smmDLadderCouponName(string name) {
	return name == "post-holiday sale coupon" || name == "post-holiday sale coupons";
}
boolean smmDInLadderSegment(string log, int at) {
	string pending;
	int pendingStart;
	boolean inside = false;
	matcher marker = create_matcher(smmDLogMarkerPattern("pickaxe"), log);
	while (find(marker)) {
		if (group(marker, 1) == "BEGIN") {
			pending = group(marker, 2);
			pendingStart = end(marker);
		} else {
			if (pending != "" && pending == group(marker, 2) && pendingStart < at && at < start(marker)) inside = true;
			pending = "";
		}
	}
	return inside;
}
SmmDPurchase [int] smmDNonLadderPurchases(SmmDPurchase [int] purchases) {
	SmmDPurchase [int] rest;
	foreach i, p in purchases if (!p.ladder) rest[count(rest)] = p;
	return rest;
}
int smmDLadderPurchaseCount(SmmDPurchase [int] purchases) {
	int n = 0;
	foreach i, p in purchases if (p.ladder) n += 1;
	return n;
}

// KoLmafia logs each purchase request as
//   buy 3 drum machine for 3400 each from shop #1733788 on 20261123
//   buy 1 oversized sparkler for 900 each from Clan Underground Fireworks Shop
// The line is the request, so a listing that sold out a moment earlier still
// counts: the total errs on the high side, which is the safe side for a cap.
// Only a matched command-level BEGIN/END pair establishes garbo attribution.
// Task headers include non-garbo work in diet.finish and can outlive a stopped
// run. A killed process may leave BEGIN without END: conservatively audit that
// whole incomplete segment normally, rather than exempt later manual buys.
// Garbo is never held back (Sacha, 2026-11-30), so its requests are reported
// without keeping the day open and carved out of operating spend (D4).
SmmDPurchase [int] smmDParsePurchases(string log) {
	SmmDPurchase [int] found;
	int [int] segmentStart;
	int [int] segmentEnd;
	string pending;
	int pendingStart;
	matcher marker = create_matcher(smmDLogMarkerPattern("garbo"), log);
	while (find(marker)) {
		if (group(marker, 1) == "BEGIN") {
			pending = group(marker, 2);
			pendingStart = end(marker);
		} else {
			if (pending != "" && pending == group(marker, 2)) {
				int n = count(segmentStart);
				segmentStart[n] = pendingStart;
				segmentEnd[n] = start(marker);
			}
			pending = "";
		}
	}
	int segment = 0;
	// create_matcher lets "." match a line break, so the pattern says not to (-s)
	matcher line = create_matcher("(?m-s)^buy ([0-9,]+) (.+) for ([0-9,]+) each from (.+?)(?: on [0-9]{8})?[ \\t\\r]*$", log);
	while (find(line)) {
		SmmDPurchase p;
		p.quantity = group(line, 1).to_int(); // to_int reads "1,250" as 1250
		p.name = group(line, 2);
		p.price = group(line, 3).to_int();
		p.source = group(line, 4);
		p.mall = p.source.starts_with("shop #");
		while (segment < count(segmentEnd) && segmentEnd[segment] < start(line)) segment += 1;
		p.garbo = segment < count(segmentEnd) && segmentStart[segment] < start(line) && start(line) < segmentEnd[segment];
		p.openGarbo = !p.garbo && pending != "" && pendingStart < start(line);
		p.ladder = smmDLadderPickaxeLine(p.name, p.source)
			|| (p.mall && smmDLadderCouponName(p.name) && smmDInLadderSegment(log, start(line)));
		if (p.quantity > 0 && p.price > 0) found[count(found)] = p;
	}
	return found;
}

int smmDPurchaseTotal(SmmDPurchase [int] purchases) {
	int total = 0;
	foreach i, p in purchases total += p.quantity * p.price;
	return total;
}

int smmDGarboPurchaseTotal(SmmDPurchase [int] purchases) {
	int total = 0;
	foreach i, p in purchases if (p.garbo) total += p.quantity * p.price;
	return total;
}

int smmDOpenGarboPurchaseTotal(SmmDPurchase [int] purchases) {
	int total = 0;
	foreach i, p in purchases if (p.openGarbo) total += p.quantity * p.price;
	return total;
}

boolean smmDHasOpenGarboSegment(string log) {
	string pending;
	matcher marker = create_matcher(smmDLogMarkerPattern("garbo"), log);
	while (find(marker)) {
		if (group(marker, 1) == "BEGIN") pending = group(marker, 2);
		else pending = "";
	}
	return pending != "";
}

// Where the trailing open BEGIN segment starts in the log (the end of its
// BEGIN line), or -1 when every segment is closed. A session log only grows
// within a day, so the offset names that segment.
int smmDOpenGarboSegmentStart(string log) {
	string pending;
	int pendingStart = -1;
	matcher marker = create_matcher(smmDLogMarkerPattern("garbo"), log);
	while (find(marker)) {
		if (group(marker, 1) == "BEGIN") {
			pending = group(marker, 2);
			pendingStart = end(marker);
		} else {
			pending = "";
			pendingStart = -1;
		}
	}
	return pending != "" ? pendingStart : -1;
}

// Meat of the open segment at `start` that an earlier commit already booked as
// operating spend; 0 when the record names another segment or none.
int smmDOpenGarboCommittedFor(string committed, int start) {
	if (start < 0 || committed == "") return 0;
	matcher m = create_matcher("^([0-9]+):([0-9]+)$", committed);
	if (!find(m) || group(m, 1).to_int() != start) return 0;
	return max(0, group(m, 2).to_int());
}

int smmDNonGarboPurchaseTotal(SmmDPurchase [int] purchases) {
	int total = 0;
	foreach i, p in purchases if (!p.garbo) total += p.quantity * p.price;
	return total;
}

// Operating spend: the log's total less what is accounted for elsewhere, which
// is what smmSpend bought itself, what diet.ash bought on its own budget, and
// garbo's matched-segment purchases (D4). It never goes down within a day.
int smmDOperatingFrom(int logTotal, int accountedElsewhere, int alreadyBooked) {
	return max(max(0, alreadyBooked), max(0, logTotal - max(0, accountedElsewhere)));
}

// Monotonic D4 booking shared by smmSpendRefreshOperating() and smmDBookPurchases().
// Keep booking.garbo monotonic for reporting, but subtract only the garbo
// purchases present in the current log so a truncated log never turns earlier
// garbo spend into a credit against subsequent non-garbo purchases.
// smmSpend and diet.ash do not buy inside a matched smmDTGarboRun segment, so
// loggedSpent, dietBought, and logGarbo are disjoint.
// When commitOpen is false (mid-run refresh or status), purchases inside a
// trailing open BEGIN segment stay in booking.openGarbo rather than raising the
// monotonic operating floor, so closing END later never double-counts them.
// Provisional guarded-garbo charges (alreadyGarboPending) reconcile cleanly when
// the segment closes, or fold into operating when commitOpen is true.
SmmDPurchaseBooking smmDBookPurchaseLog(string log, int loggedSpent, int dietBought, int alreadyGarbo, int alreadyOperating, int alreadyGarboPending, boolean commitOpen, string alreadyOpenCommitted) {
	// the pickaxe ladder's purchases are on its own ledger (plan v5 3.1, #473)
	SmmDPurchase [int] purchases = smmDNonLadderPurchases(smmDParsePurchases(log));
	SmmDPurchaseBooking booking;
	booking.count = count(purchases);
	booking.total = smmDPurchaseTotal(purchases);
	booking.logGarbo = smmDGarboPurchaseTotal(purchases);
	booking.garbo = max(max(0, alreadyGarbo), booking.logGarbo);
	int logOpenGarbo = smmDOpenGarboPurchaseTotal(purchases);
	booking.hasOpenGarbo = smmDHasOpenGarboSegment(log);
	// A commit (day close, or around a garbo run) books the open segment's
	// purchases into operating and records how much. A later refresh with the
	// segment still open reserves only what was bought since, so committed
	// charges are never counted twice (operating floor + open reserve).
	int openStart = smmDOpenGarboSegmentStart(log);
	int openCommitted = smmDOpenGarboCommittedFor(alreadyOpenCommitted, openStart);
	// smmSpend's and diet.ash's own buys inside the open segment are already on
	// their ledgers, so the reserve is at most what no ledger (and no earlier
	// operating booking) covers yet.
	int unledgered = max(0, booking.total - booking.logGarbo - max(0, loggedSpent) - max(0, dietBought) - max(0, alreadyOperating));
	booking.openGarbo = commitOpen ? 0 : min(max(0, logOpenGarbo - openCommitted), unledgered);
	if (openStart < 0) booking.openGarboCommitted = "";
	else if (commitOpen) booking.openGarboCommitted = openStart + ":" + max(logOpenGarbo, openCommitted);
	else booking.openGarboCommitted = openCommitted > 0 ? openStart + ":" + openCommitted : "";
	int elsewhere = max(0, loggedSpent) + max(0, dietBought) + booking.logGarbo + booking.openGarbo;
	booking.operating = smmDOperatingFrom(booking.total, elsewhere, alreadyOperating);
	int pending = max(0, alreadyGarboPending);
	if (commitOpen) {
		if (pending > 0 && (booking.hasOpenGarbo || (booking.logGarbo < pending && booking.operating < max(0, alreadyOperating) + pending)))
			booking.operating = max(booking.operating, max(0, alreadyOperating) + pending);
		booking.garboPending = 0;
	} else if (booking.hasOpenGarbo) {
		booking.garboPending = pending;
	} else if (pending > 0 && (booking.logGarbo >= pending || booking.operating >= max(0, alreadyOperating) + pending)) {
		booking.garboPending = 0;
	} else {
		booking.garboPending = pending;
	}
	return booking;
}

SmmDPurchaseBooking smmDBookPurchaseLog(string log, int loggedSpent, int dietBought, int alreadyGarbo, int alreadyOperating, int alreadyGarboPending, boolean commitOpen) {
	return smmDBookPurchaseLog(log, loggedSpent, dietBought, alreadyGarbo, alreadyOperating, alreadyGarboPending, commitOpen, "");
}

SmmDPurchaseBooking smmDBookPurchaseLog(string log, int loggedSpent, int dietBought, int alreadyGarbo, int alreadyOperating) {
	return smmDBookPurchaseLog(log, loggedSpent, dietBought, alreadyGarbo, alreadyOperating, 0, false, "");
}
