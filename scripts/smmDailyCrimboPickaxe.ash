// smmDaily during Crimbo 2026: the pickaxe ladder at Uncle P's Antiques
// (plan v5 3.1, decision D1, issue #473). See docs/daily-script.md.
//
// Uncle P sells the Crimbonium pickaxe for 1,000,000 Meat plus 100,000 for
// every pickaxe the player already bought that day, before store discounts
// (fact F6). The mall pays more, so the ladder buys one pickaxe at a time
// while the price shown is at most 0.87 x the lowest of three market prices,
// and lists what it bought. One setting, smm.daily.crimboPickaxeResale:
//   off    (default) nothing is read, bought or listed;
//   report reads the shop, the mall and the shop log, decides, and logs what
//          it would buy and list: no purchase request, no coupon, no listing;
//   act    does it.
// The shop page is read before every purchase, because KoLmafia's own `buy`
// has no price check here: the purchase is the direct request
// shop.php?whichshop=unclep&action=buyitem&quantity=1&whichrow=1761.
// Anything the page parser, the first-read check or the after-purchase check
// does not recognise stops the ladder for the day with one alert line
// (SMM_DAILY_ALERT), and the ladder buys nothing more: it fails closed.
//
// The decisions are pure functions of parsed inputs (the first part of this
// file) and are tested offline (tests/ash/smmDailyCrimboPickaxeTest.ash).
// Everything that touches the game goes through smmDCPIo(), which the tests
// replace with a stand-in, so the run itself is tested offline too.

import <smmDailyCrimbo.ash>
import <smmDailyIncome.ash>
import <smmPickaxeLedger.ash>

boolean smmDCPSettings =
	smmDDeclare("crimboPickaxeResale", "off", "Crimbo 2026 pickaxe ladder at Uncle P's Antiques (plan v5 3.1): off (default), report (reads and logs what it would buy and list; no purchase, coupon or listing) or act")
	&& smmDDeclare("crimboPickaxeFloat", "14000000", "pickaxe ladder: the most Meat tied up at once, today's outlay (pickaxes and coupons) plus the cost of pickaxes still unsold (decision D1)")
	&& smmDDeclare("crimboPickaxeClosingNotice", "false", "pickaxe ladder: set true once the game has posted Crimbo's closing notice; the ladder then buys only on a day that starts with no unsold pickaxe");

string kSmmDCPShopUrl = "shop.php?whichshop=unclep";
string kSmmDCPBuyUrl = "shop.php?whichshop=unclep&action=buyitem&quantity=1&whichrow=1761&pwd=";
int kSmmDCPVillaFull = 100000000; // the 'Villa' document's price before discounts: the page's own measure of the discount
int kSmmDCPBase = 1000000;
int kSmmDCPStep = 100000;
int kSmmDCPCouponCap = 50000;
int kSmmDCPCouponVilla = 10000000; // a coupon takes 10% off: the 'Villa' document falls by this much
int kSmmDCPMaxRungs = 60;

string kSmmDCPStopKey = "_smm.crimbo.pickaxeStop";             // cleared at rollover: why the ladder stopped for the day
string kSmmDCPCouponsOffKey = "_smm.crimbo.pickaxeCouponsOff"; // cleared at rollover: why no more coupons today
string kSmmDCPCouponsKey = "_smm.crimbo.pickaxeCoupons";       // cleared at rollover: "count:Meat" of coupons bought today
string kSmmDCPCarriedKey = "_smm.crimbo.pickaxeCarried";       // cleared at rollover: unsold pickaxes at the day's first ladder run
string kSmmDCPSoldKey = "_smm.crimbo.pickaxeSold";             // cleared at rollover: "sales:Meat:left stock:their cost:of them at an assumed cost"
string kSmmDCPReportKey = "_smm.crimbo.pickaxeReport";         // cleared at rollover: the last run's report, for smmdaily decisions
string kSmmDCPSaleSeenKey = "smm.crimbo.pickaxeSaleSeen";      // kept: "stamp:count" of the newest pickaxe sale already counted; "" = never looked
string kSmmDCPLastSaleKey = "smm.crimbo.pickaxeLastSale";      // kept: Meat one pickaxe last sold for in the shop
string kSmmDCPUnlistedKey = "smm.crimbo.pickaxeUnlisted";      // kept: pickaxes the ladder bought and could not list yet

// ---------------------------------------------------------------------------
// Pure parts, tested offline

string smmDCPModeFrom(string setting) {
	string mode = setting.to_lower_case();
	return (mode == "report" || mode == "act") ? mode : "off";
}

record SmmDCPPage {
	boolean ok;
	string problem; // why the page was not recognised
	int price;      // the pickaxe price shown
	int villa;      // the 'Villa' document price shown
	int full;       // the pickaxe price before discounts
	int rung;       // pickaxes already bought today by the page's own count
	boolean buyDisabled; // the Buy button is disabled (the game greys a row the Meat on hand cannot pay for)
};

int smmDCPCount(string text, string part) {
	int n = 0;
	int at = text.index_of(part);
	while (at >= 0) {
		n += 1;
		at = text.index_of(part, at + length(part));
	}
	return n;
}

// The one table row that sells `name`, "" when there is none or more than
// one. Uncle P's rows end the name with </b> (the public crimbo26 script reads
// the live page the same way).
string smmDCPRowOf(string html, string name) {
	string anchor = name + "</b>";
	if (smmDCPCount(html, anchor) != 1) return "";
	int at = html.index_of(anchor);
	int open = html.substring(0, at).last_index_of("<tr");
	int close = html.index_of("</tr>", at);
	if (open < 0 || close < 0) return "";
	return html.substring(open, close);
}

// The Meat price in a row: the first bold number after the item's name. 0
// when it is missing or not a plain number with thousands commas.
int smmDCPRowPrice(string row, string name) {
	int at = row.index_of(name + "</b>");
	if (at < 0) return 0;
	matcher m = create_matcher("<b>\\s*([0-9][0-9,]*)\\s*</b>", row.substring(at + length(name) + 4));
	if (!find(m)) return 0;
	string shown = group(m, 1);
	if (!create_matcher("^[0-9]{1,3}(,[0-9]{3})*$", shown).find() && !create_matcher("^[0-9]+$", shown).find()) return 0;
	if (length(shown) > 15) return 0;
	return shown.to_int();
}

// The price shown for a full price at a 'Villa' document price: stores round a
// discounted price up.
int smmDCPPriceAt(int full, int villa) {
	return (full * villa + kSmmDCPVillaFull - 1) / kSmmDCPVillaFull;
}

// Uncle P's page: the pickaxe price shown, and the 'Villa' document price as
// the measure of the store discount d = 1 - Villa / 100,000,000, so the full
// price is F = price / (1 - d). Anything unexpected is a problem, never a
// guess: the row must be the one the purchase request names (row 1761 of shop
// unclep) with its Buy button live, the full price must be a whole number of
// thousands that gives back the price shown, and it must sit on the ladder
// (1,000,000 + 100,000 x j).
SmmDCPPage smmDCPParsePage(string html) {
	SmmDCPPage page;
	if (html == "") { page.problem = "the shop page was empty"; return page; }
	string row = smmDCPRowOf(html, "Crimbonium pickaxe");
	if (row == "") { page.problem = "no single Crimbonium pickaxe row on the shop page"; return page; }
	if (!row.contains_text("whichshop=unclep") || !row.contains_text("action=buyitem") || !create_matcher("whichrow=1761(?![0-9])", row).find()) {
		page.problem = "the pickaxe row is not row 1761 of shop unclep with a Buy button";
		return page;
	}
	// a disabled Buy button is recorded, not a problem: the run buys nothing past it, and stops
	// for the day only when the Meat on hand would pay the price shown (pre-review, #473)
	page.buyDisabled = row.to_lower_case().contains_text("disabled");
	page.price = smmDCPRowPrice(row, "Crimbonium pickaxe");
	if (page.price <= 0) { page.problem = "no pickaxe price in its row"; return page; }
	string villaRow = smmDCPRowOf(html, "'Villa' document");
	if (villaRow == "") { page.problem = "no single 'Villa' document row on the shop page"; return page; }
	page.villa = smmDCPRowPrice(villaRow, "'Villa' document");
	if (page.villa <= 0 || page.villa > kSmmDCPVillaFull) {
		page.problem = "the 'Villa' document price (" + page.villa + ") is not between 1 and " + kSmmDCPVillaFull;
		return page;
	}
	if (page.price > 100000000) { page.problem = "the pickaxe price shown (" + page.price + ") is not believable"; return page; }
	page.full = ((page.price * 100000 + page.villa / 2) / page.villa) * 1000;
	if (smmDCPPriceAt(page.full, page.villa) != page.price) {
		page.problem = "the price shown (" + page.price + ") is not a full price in whole thousands at the 'Villa' discount (" + page.villa + ")";
		return page;
	}
	if (page.full < kSmmDCPBase || (page.full - kSmmDCPBase) % kSmmDCPStep != 0) {
		page.problem = "the full price " + page.full + " is not 1,000,000 + 100,000 x j";
		return page;
	}
	page.rung = (page.full - kSmmDCPBase) / kSmmDCPStep;
	page.ok = true;
	return page;
}

// The buy test's market price: the lowest of the mall price, Pricegun's day
// average and the last realised sale. The first two are needed (0 = no
// purchase); a last sale is used once there is one.
int smmDCPReference(int mall, int dayAverage, int lastSale) {
	if (mall <= 0 || dayAverage <= 0) return 0;
	int low = min(mall, dayAverage);
	return lastSale > 0 ? min(low, lastSale) : low;
}

// Buy only while the price shown <= 0.87 x the reference.
boolean smmDCPBuyOk(int price, int reference) {
	return price > 0 && reference > 0 && price * 100 <= reference * 87;
}

// Today's buys are the rungs the test allows less the unsold count: with
// `carried` pickaxes unsold when the day's ladder began, the rung on offer is
// bought only if the rung `carried` steps higher would pass too.
boolean smmDCPRungOk(int full, int villa, int carried, int reference) {
	if (full <= 0 || villa <= 0) return false;
	return smmDCPBuyOk(smmDCPPriceAt(full + kSmmDCPStep * max(0, carried), villa), reference);
}

// A sale coupon is bought and used when Black Day is not active, coupons are
// not off for the day, one costs under 50,000 and under F / 10, and the price
// expected with it (the price shown less F / 10) passes the buy test.
boolean smmDCPCouponOk(boolean blackDay, boolean couponsOff, int couponPrice, int full, int villa, int carried, int reference) {
	if (blackDay || couponsOff || couponPrice <= 0) return false;
	if (couponPrice >= kSmmDCPCouponCap || couponPrice * 10 >= full) return false;
	if (villa <= kSmmDCPCouponVilla) return false;
	return smmDCPRungOk(full, villa - kSmmDCPCouponVilla, carried, reference);
}

// The most a coupon may cost for a full price: under 50,000 and under F / 10.
int smmDCPCouponLimit(int full) {
	return max(0, min(kSmmDCPCouponCap - 1, (full - 1) / 10));
}

// The float caps today's outlay plus the cost of pickaxes still unsold from
// earlier days.
boolean smmDCPFloatOk(int floatCap, int outlayToday, int carriedCost, int next) {
	return next > 0 && max(0, outlayToday) + max(0, carriedCost) + next <= floatCap;
}

// What the game says a purchase cost: the one "You spent N Meat" in its answer.
// 0 when there is none, more than one, or N is not a plain number.
int smmDCPSpentFrom(string html) {
	matcher m = create_matcher("You spent\\s+([0-9][0-9,]*)\\s+[Mm]eat\\.?", html);
	if (!find(m)) return 0;
	string shown = group(m, 1);
	if (find(m)) return 0;
	if (!create_matcher("^[0-9]{1,3}(,[0-9]{3})*$", shown).find() && !create_matcher("^[0-9]+$", shown).find()) return 0;
	if (length(shown) > 15) return 0;
	return max(0, shown.to_int());
}

// The cost to record for a purchase. A sale in our own shop can land between
// the two Meat readings, so Meat can fall by less than was spent, or rise: the
// amount the game says was spent is the cost then. The session log holds the
// same amount, so the ledger does not take the purchase from it again (#695).
// With no such amount, or when Meat fell by more, the cost is the fall in Meat.
int smmDCPPaidFrom(int meatBefore, int meatAfter, int spent) {
	int delta = meatBefore - meatAfter;
	if (spent > 0 && delta <= spent) return spent;
	return max(0, delta);
}

// After a purchase: "" when exactly one pickaxe arrived, the price shown is
// what was paid and the next full price is the last one + 100,000. Anything
// else stops the ladder for the day. Meat falling by less than the price is
// all right only when the game says it charged the price (`spent`, 0 = it did
// not say): a sale in our own shop made up the difference (#695).
string smmDCPAfterBuyProblem(int price, int meatBefore, int meatAfter, int spent, int haveBefore, int haveAfter, int fullBefore, SmmDCPPage after) {
	if (haveAfter - haveBefore != 1) return (haveAfter - haveBefore) + " pickaxes arrived, not 1";
	int delta = meatBefore - meatAfter;
	if (delta > price) return "Meat fell by " + delta + ", not the price shown (" + price + ")";
	if (spent > 0 && spent != price) return "the shop charged " + spent + ", not the price shown (" + price + ")";
	if (delta < price && spent != price) return "Meat fell by " + delta + ", not the price shown (" + price + ") (no 'You spent' in response)";
	if (!after.ok) return "the page after the purchase was not recognised: " + after.problem;
	if (after.full != fullBefore + kSmmDCPStep) return "the next full price is " + after.full + ", not " + (fullBefore + kSmmDCPStep);
	return "";
}
string smmDCPAfterBuyProblem(int price, int meatBefore, int meatAfter, int haveBefore, int haveAfter, int fullBefore, SmmDCPPage after) {
	return smmDCPAfterBuyProblem(price, meatBefore, meatAfter, 0, haveBefore, haveAfter, fullBefore, after);
}

// What the session log says the ladder's coupon purchase `segment` cost: the
// price in the one mall line between its own BEGIN and END markers. KoLmafia
// writes no "You spent" for a mall purchase, only
//   buy 1 post-holiday sale coupon for 39969 each from shop #1546607 on 20261226
// (26 Dec 2026, #696). 0 when a marker is missing, repeated or out of order,
// another marker comes between them, or there is not exactly one line for one
// coupon at a plain price.
int smmDCPCouponLogCost(string log, string segment) {
	int begins = 0;
	int ends = 0;
	int segmentStart = -1;
	int segmentEnd = -1;
	boolean inside = false;
	matcher marker = create_matcher(smmDLogMarkerPattern("pickaxe"), log);
	while (find(marker)) {
		if (group(marker, 2) != segment) {
			if (inside) return 0;
			continue;
		}
		if (group(marker, 1) == "BEGIN") {
			begins += 1;
			segmentStart = end(marker);
			inside = true;
		} else {
			if (!inside) return 0;
			ends += 1;
			segmentEnd = start(marker);
			inside = false;
		}
	}
	if (begins != 1 || ends != 1) return 0;
	matcher line = create_matcher("(?m-s)^buy ([0-9,]+) post-holiday sale coupons? for ([0-9,]+) each from shop #[0-9]+", log.substring(segmentStart, segmentEnd));
	if (!find(line)) return 0;
	string quantity = group(line, 1);
	string price = group(line, 2);
	if (find(line)) return 0;
	if (quantity != "1" || length(price) > 15) return 0;
	if (!create_matcher("^[0-9]{1,3}(,[0-9]{3})*$", price).find() && !create_matcher("^[0-9]+$", price).find()) return 0;
	return max(0, price.to_int());
}

record SmmDCPCouponCheck {
	boolean ok;             // one coupon arrived at a cost within the limit
	int paid;               // the cost to record
	boolean disableCoupons; // no more coupons today
	boolean stop;           // the ladder stops for the day
	string reason;          // why it is not ok
};

// After a coupon purchase (#696). A sale in our own shop can land between the
// two Meat readings, so the cost is the session log's price when Meat fell by
// no more than that. With no coupon the ladder goes on without coupons, unless
// Meat fell or a purchase was logged. Anything else unexpected stops the day.
SmmDCPCouponCheck smmDCPCouponCheckFrom(int couponLimit, int meatBefore, int meatAfter, int loggedCost, int hadBefore, int hadAfter) {
	SmmDCPCouponCheck check;
	int delta = meatBefore - meatAfter;
	int gained = hadAfter - hadBefore;
	check.paid = smmDCPPaidFrom(meatBefore, meatAfter, loggedCost);
	string moved = "Meat " + (delta < 0 ? "rose by " + (-delta) : "fell by " + delta) + ", the session log says " + (loggedCost > 0 ? loggedCost.to_string() : "nothing");
	if (gained == 1) {
		if (delta > couponLimit || loggedCost > couponLimit) check.reason = "a coupon cost more than the limit of " + couponLimit;
		else if (loggedCost > 0 && delta > loggedCost) check.reason = "Meat fell by more than the coupon's logged price";
		else if (check.paid <= 0 || check.paid > couponLimit) check.reason = "a coupon arrived with no cost to confirm";
		check.ok = check.reason == "";
		check.disableCoupons = !check.ok;
		check.stop = !check.ok;
	} else {
		check.disableCoupons = true;
		check.stop = gained != 0 || delta > 0 || loggedCost > 0;
		check.reason = gained == 0 ? "no coupon arrived within the limit of " + couponLimit : gained + " coupons arrived, not 1";
	}
	if (!check.ok) check.reason += " (" + moved + ")";
	return check;
}

// The ask: max(mall - 1, yesterday's day average) while the day average is
// steady, otherwise mall - 1. 0 (nothing is listed or repriced) with no mall
// price.
int smmDCPAsk(int mall, int yesterdayAverage, boolean steady) {
	if (mall <= 1) return 0;
	return steady ? max(mall - 1, yesterdayAverage) : mall - 1;
}

record SmmDCPTrend {
	int yesterday;    // the newest day average before today, 0 when none
	boolean known;    // four days of averages before today
	float meanChange; // mean of the three daily changes between them
	boolean steady;   // known and the mean change is above -5%
};

// Pricegun's daily averages before `today` (yyyyMMdd), newest first.
SmmDCPTrend smmDCPTrendFrom(string text, int today) {
	SmmDCPTrend trend;
	float [int] byDay;
	matcher history = create_matcher("\"history\"\\s*:\\s*\\[([^\\]]*)\\]", text);
	if (history.find()) {
		matcher day = create_matcher("\"date\"\\s*:\\s*\"([0-9]{4})-([0-9]{2})-([0-9]{2})[^\"]*\"[^{}]*?\"volume\"\\s*:\\s*([0-9]+)[^{}]*?\"price\"\\s*:\\s*\\{\\s*\"__decimal__\"\\s*:\\s*\"([0-9.]+)\"", history.group(1));
		while (day.find()) {
			int d = (day.group(1) + day.group(2) + day.group(3)).to_int();
			float price = day.group(5).to_float();
			if (d < today && price > 0) byDay[d] = price;
		}
	}
	float [int] newest;
	int [int] days;
	foreach d in byDay days[count(days)] = d;
	sort days by -value;
	foreach i, d in days if (i < 4) newest[i] = byDay[d];
	if (count(newest) > 0) trend.yesterday = newest[0].to_int();
	if (count(newest) < 4) return trend;
	trend.known = true;
	trend.meanChange = ((newest[0] / newest[1] - 1.0) + (newest[1] / newest[2] - 1.0) + (newest[2] / newest[3] - 1.0)) / 3.0;
	trend.steady = trend.meanChange > -0.05;
	return trend;
}

record SmmDCPSales {
	int units;       // pickaxes sold since the last look
	int meat;        // what they sold for
	int newestStamp; // the newest pickaxe sale in the shop log
	int atNewest;    // how many sale lines carry that stamp
	int lastUnit;    // Meat one pickaxe sold for in the newest sale, 0 when the log has none
	boolean read;    // the log had at least one sale of anything (an empty or failed read moves no marker)
};

// Pickaxe sales in the shop log that are newer than the last look ("stamp:
// count"; "" = never looked, so nothing is counted and only the marker and
// the last sale price are taken).
SmmDCPSales smmDCPSalesFrom(string [int] entries, string seen) {
	SmmDCPSales sales;
	matcher mark = create_matcher("^([0-9]+):([0-9]+)$", seen);
	boolean counting = find(mark);
	int seenStamp = counting ? group(mark, 1).to_int() : 0;
	int seenAt = counting ? group(mark, 2).to_int() : 0;
	string wanted = url_encode("Crimbonium pickaxe");
	// the log is newest first, so the sales at the marker's stamp already counted are the
	// last seenAt of them; any before those came in the same second after the look (pre-review, #473)
	int totalAtSeen = 0;
	if (counting) foreach i, entry in entries {
		SmmIncomeSale sale = smmIncomeSaleFrom(entry);
		if (!sale.valid || sale.stamp != seenStamp) continue;
		string [int] fields = sale.key.split_string("\\|");
		if (count(fields) == 4 && fields[2] == wanted) totalAtSeen += 1;
	}
	int atSeen = 0;
	foreach i, entry in entries {
		SmmIncomeSale sale = smmIncomeSaleFrom(entry);
		if (!sale.valid) continue;
		sales.read = true;
		string [int] fields = sale.key.split_string("\\|");
		if (count(fields) != 4 || fields[2] != wanted) continue;
		if (sale.stamp > sales.newestStamp) {
			sales.newestStamp = sale.stamp;
			sales.atNewest = 0;
			sales.lastUnit = sale.meat / sale.quantity;
		}
		if (sale.stamp == sales.newestStamp) sales.atNewest += 1;
		if (!counting || sale.stamp < seenStamp) continue;
		if (sale.stamp == seenStamp) {
			atSeen += 1;
			if (atSeen > totalAtSeen - seenAt) continue;
		}
		sales.units += sale.quantity;
		sales.meat += sale.meat;
	}
	return sales;
}

string smmDCPSeenFrom(SmmDCPSales sales, string seen) {
	if (sales.newestStamp <= 0) return (seen == "" && sales.read) ? "0:0" : seen;
	return sales.newestStamp + ":" + sales.atNewest;
}

// "a:b:c" counters kept in one preference.
int smmDCPField(string text, int index) {
	string [int] fields = split_string(text, ":");
	return (fields contains index) && is_integer(fields[index]) ? fields[index].to_int() : 0;
}

// Why the ladder buys nothing today, "" when it may. `daysLeft` is the days
// until the event counts as over (smm.daily.crimboEventEnd).
string smmDCPDayBlock(string stopWhy, boolean endKnown, int daysLeft, boolean closingNotice, int carried, int reference) {
	if (stopWhy != "") return "stopped for the day: " + stopWhy;
	if (!endKnown) return "smm.daily.crimboEventEnd is not a yyyyMMdd date, so the last game day is unknown: nothing is bought";
	if (daysLeft <= 1) return "the last game day or later by smm.daily.crimboEventEnd: nothing is bought";
	if (closingNotice && carried > 0) return "after the closing notice, and " + carried + " unsold from an earlier day: nothing is bought until they sell out";
	if (reference <= 0) return "no mall price or no Pricegun day average: nothing is bought";
	return "";
}

// ---------------------------------------------------------------------------
// Everything that touches the game, in one place. Tests name a stand-in in
// smmDCPTestIo (string op, string arg -> string); a live run never uses it.

string smmDCPTestIo;
string [int] smmDCPTestNotes;

item smmDCPPickaxe() { return smmDCItem("Crimbonium pickaxe"); }
item smmDCPCoupon() { return smmDCItem("post-holiday sale coupon"); }

string smmDCPIo(string op, string arg) {
	if (smmDTestMode) {
		if (smmDCPTestIo == "") abort("smmDCPIo: a test called '" + op + "' with no stand-in");
		return call string smmDCPTestIo(op, arg);
	}
	item pickaxe = smmDCPPickaxe();
	item coupon = smmDCPCoupon();
	switch (op) {
		case "today": return smmGameDate();
		case "shop": return visit_url(kSmmDCPShopUrl);
		case "refreshshop": return refresh_shop().to_string();
		case "buy": return visit_url(kSmmDCPBuyUrl + my_hash());
		case "meat": return my_meat().to_string();
		case "have": return item_amount(pickaxe).to_string();
		case "inshop": return shop_amount(pickaxe).to_string();
		case "shopprice": return shop_price(pickaxe).to_string();
		case "mallcached": return historical_price(pickaxe).to_string();
		case "mallsearch":
			// The exact-name search's own output, never mall_price(): that is a cache with
			// no age limit, and it takes Uncle P's own offer for a mall price (#576).
			return smmSpendSearchMallOutput(pickaxe);
		case "pricegun": return smmPricegunResponse(pickaxe);
		case "dayaverage": return round(smmDCMarket(pickaxe).lastDay).to_string();
		case "shoplog": {
			buffer out;
			foreach i, entry in get_shop_log() { out.append(entry); out.append("\n"); }
			return out.to_string();
		}
		case "sessionlog": {
			string [int] logs = smmSpendSessionLogs();
			return count(logs) > 0 ? logs[0] : "";
		}
		case "blackday": {
			effect blackDay = smmDCEffect("Black Day");
			return (blackDay != $effect[none] && have_effect(blackDay) > 0).to_string();
		}
		case "couponprice": return coupon == $item[none] ? "0" : mall_price(coupon).to_string();
		case "couponhave": return coupon == $item[none] ? "0" : item_amount(coupon).to_string();
		case "couponbuy": return coupon == $item[none] ? "0" : buy(1, coupon, arg.to_int()).to_string();
		case "couponuse": return (coupon != $item[none] && use(1, coupon)).to_string();
		case "logmark": return cli_execute("logprint smmDaily pickaxe " + arg).to_string();
		case "list": {
			string [int] parts = split_string(arg, ":");
			return put_shop(parts[1].to_int(), 0, parts[0].to_int(), pickaxe).to_string();
		}
		case "reprice": return reprice_shop(arg.to_int(), pickaxe).to_string();
		case "unmanage":
			if (smmDCManagedShopSet() contains pickaxe.to_int().to_string()) smmDCSetManagedShop(pickaxe, false);
			return "true";
		case "meatreserve": return max(smmDSettingInt("meatReserve"), smmSpendMeatReserve()).to_string();
	}
	abort("smmDCPIo: unknown operation " + op);
	return "";
}
string smmDCPIo(string op) { return smmDCPIo(op, ""); }
int smmDCPIoInt(string op) { return smmDCPIo(op, "").to_int(); }

void smmDCPNote(string text) {
	if (smmDTestMode) { smmDCPTestNotes[count(smmDCPTestNotes)] = text; return; }
	smmDLog("crimbo.pickaxe", "NOTE", text);
}

// One line the runner's log check reads as a problem, so the owner is told
// (tools/KolDailyDiagnostics.ps1). The day itself can still finish.
void smmDCPAlert(string text) {
	print("SMM_DAILY_ALERT crimbo.pickaxe: " + text, "red");
	smmDCPNote("ALERT: " + text);
}

// Stops the ladder for the rest of the day, with one alert.
void smmDCPStop(string why) {
	if (smmDGet(kSmmDCPStopKey) != "") return;
	smmDSet(kSmmDCPStopKey, why);
	smmDCPAlert("the ladder stopped for the day and buys nothing more: " + why);
}

// ---------------------------------------------------------------------------
// The run

string smmDCPMode() { return smmDCPModeFrom(smmDSetting("crimboPickaxeResale")); }
// The closing notice: set by hand, or the one crimbo.notice found or Sacha dated (plan v5 3.6, #527).
boolean smmDCPClosingNoticeNow() { return smmDSettingBool("crimboPickaxeClosingNotice") || smmDCCPhaseNow().notice; }

string smmDCPReady() {
	// off with stock still on the ledger: the books are kept (sales, stock) until it is sold, so
	// smmSpendNet never takes the same sold pickaxe off the net twice (pre-review, #473)
	if (smmDCPMode() == "off" && smmDGet(kSmmPXLotsKey) == "") return "smm.daily.crimboPickaxeResale is off (report or act switches the pickaxe ladder on)";
	if (smmDCPPickaxe() == $item[none]) return "this KoLmafia does not know the Crimbonium pickaxe (update it)";
	return "";
}

record SmmDCPRun {
	string mode;
	int rung;        // j on the first read, -1 when the page was not read
	int bought;      // pickaxes bought (act) or that would be bought (report)
	int outlay;      // their cost
	int coupons;
	int couponMeat;
	int listed;
	int ask;
	int reference;
	string ended;    // why the ladder ended this run
};

string smmDCPRunLine(SmmDCPRun run) {
	boolean act = run.mode == "act";
	return "pickaxe ladder [" + run.mode + "] " + (run.rung < 0 ? "shop not read" : "rung " + run.rung)
		+ ": " + (act ? "bought " : "would buy ") + run.bought + " for " + run.outlay + " Meat"
		+ (run.coupons > 0 ? " and " + run.coupons + (run.coupons == 1 ? " coupon" : " coupons") + (act ? " for " + run.couponMeat : "") : "")
		+ ", " + (act ? "listed " : "would list ") + (act ? run.listed : run.bought) + " at " + run.ask
		+ "; buy test 0.87 x " + run.reference + "; ended: " + run.ended;
}

SmmDCPRun smmDCPLadder(string mode) {
	SmmDCPRun run;
	run.mode = mode;
	run.rung = -1;
	boolean act = mode == "act";
	int today = smmDCPIo("today").to_int();

	// KoLmafia loads the shop once a session and does not see sales to other players, so the
	// stock is read fresh first; with no fresh read the books are not touched (pre-review, #473)
	if (smmDCPIo("refreshshop") != "true") {
		run.ended = "the shop did not refresh: the books were left as they were and nothing was read, bought or listed";
		smmDSet(kSmmDCPReportKey, smmDCPRunLine(run));
		smmDCPNote(run.ended);
		return run;
	}

	// 1. Sales since the last look, and the ledger brought in line with the stock.
	string [int] entries = split_string(smmDCPIo("shoplog"), "\n");
	string seen = smmDGet(kSmmDCPSaleSeenKey);
	SmmDCPSales sales = smmDCPSalesFrom(entries, seen);
	int lastSale = sales.lastUnit > 0 ? sales.lastUnit : smmDGet(kSmmDCPLastSaleKey).to_int();
	int inShop = smmDCPIoInt("inshop");
	int [int] boughtToday = smmPXParseCosts(smmDGet(kSmmPXBoughtKey));
	int [int] fresh = smmPXNewCosts(smmPXLogCosts(smmDCPIo("sessionlog")), boughtToday);
	SmmPXBook book = smmPXReconcile(smmPXParseLots(smmDGet(kSmmPXLotsKey)), inShop, smmDCPIoInt("have"), smmDGet(kSmmPXHeldKey).to_int(), fresh, today);
	foreach i, cost in fresh boughtToday[count(boughtToday)] = cost;
	if (book.imported > 0) smmDCPNote("took " + book.imported + " pickaxe purchases from today's session log into the ledger (bought by hand or by another script), " + smmPXSum(fresh) + " Meat; the ladder does not list them");
	if (book.assumed > 0) smmDCPNote(book.assumed + " pickaxes in the shop have no purchase on record: counted as unsold at an assumed cost of " + kSmmPXAssumedCost + " each");
	string sold = smmDGet(kSmmDCPSoldKey);
	string soldNow = (smmDCPField(sold, 0) + sales.units) + ":" + (smmDCPField(sold, 1) + sales.meat) + ":" + (smmDCPField(sold, 2) + book.gone)
		+ ":" + (smmDCPField(sold, 3) + book.goneCost) + ":" + (smmDCPField(sold, 4) + book.goneAssumed);
	if (sales.units > 0 || book.gone > 0)
		smmDCPNote("since the last look: " + sales.units + " sold for " + sales.meat + " Meat (shop log); " + book.gone + " left the stock, cost " + book.goneCost
			+ (book.goneAssumed > 0 ? " (" + book.goneAssumed + " at an assumed cost)" : "")
			+ (sales.units != book.gone ? "; the two counts differ, so the margin is not exact" : "; realised margin " + (sales.meat - book.goneCost)));
	// The books are kept in act, and in any mode while the ledger holds stock: a sale it
	// does not record would be taken off the day's net again at every later look.
	if (act || smmDGet(kSmmPXLotsKey) != "") {
		smmDSet(kSmmPXLotsKey, smmPXFormatLots(book.lots));
		smmDSet(kSmmPXHeldKey, book.held.to_string());
		// the ladder lists only its own: never more than the held pickaxes it did not import (pre-review, #473)
		int unlistedNow = min(max(0, smmDGet(kSmmDCPUnlistedKey).to_int()), max(0, book.held - book.imported));
		smmDSet(kSmmDCPUnlistedKey, unlistedNow > 0 ? unlistedNow.to_string() : "");
		smmDSet(kSmmPXBoughtKey, smmPXFormatCosts(boughtToday));
		if (book.goneCarriedCost > 0) smmDSet(kSmmPXCarriedSoldKey, (smmDGet(kSmmPXCarriedSoldKey).to_int() + book.goneCarriedCost).to_string());
		smmDSet(kSmmDCPSoldKey, soldNow);
		smmDSet(kSmmDCPSaleSeenKey, smmDCPSeenFrom(sales, seen));
		if (lastSale > 0) smmDSet(kSmmDCPLastSaleKey, lastSale.to_string());
	}
	int held = book.held;
	int carried = count(book.lots) - smmPXCountOn(book.lots, today);
	if (smmDGet(kSmmDCPCarriedKey) != "") carried = smmDGet(kSmmDCPCarriedKey).to_int();
	else if (act) smmDSet(kSmmDCPCarriedKey, carried.to_string());
	int carriedCost = smmPXCostBefore(book.lots, today);
	int outlayToday = smmPXSum(boughtToday) + smmDCPField(smmDGet(kSmmDCPCouponsKey), 1);
	if (mode == "off") {
		run.ended = "off: the ledger's books kept only (" + count(book.lots) + " unsold); nothing read, bought, repriced or listed";
		smmDSet(kSmmDCPReportKey, smmDCPRunLine(run));
		smmDCPNote(run.ended);
		return run;
	}

	// 2. The market: the players' mall price in an exact search made now,
	// Pricegun's day averages and the last realised sale.
	int cached = smmDCPIoInt("mallcached");
	int mall = smmDCPickaxeMallSeen(smmDCPIo("mallsearch"));
	int dayAverage = smmDCPIoInt("dayaverage");
	SmmDCPTrend trend = smmDCPTrendFrom(smmDCPIo("pricegun"), today);
	run.reference = smmDCPReference(mall, dayAverage, lastSale);
	run.ask = smmDCPAsk(mall, trend.yesterday, trend.steady);
	smmDCPNote("mall price searched " + mall + " (Uncle P's own offer left out; KoLmafia's cached price before the search, which may be that offer: " + cached + "), Pricegun day average " + dayAverage
		+ ", last realised sale " + lastSale + ", yesterday's average " + trend.yesterday
		+ (trend.known ? ", mean daily change over three days " + (round(trend.meanChange * 1000.0) / 10.0) + "%" : ", fewer than four day averages")
		+ " -> ask " + run.ask + (trend.steady ? " (steady: max of mall - 1 and yesterday's average)" : " (mall - 1)"));

	// 3. Unsold pickaxes go to the ask first; a lot already there is left alone.
	if (run.ask > 0 && inShop > 0) {
		int shopPrice = smmDCPIoInt("shopprice");
		// a lot at the ask, or at the price the search found (our own lot may be that unit), stays
		// only when the ask would undercut it by 1: an ask above the mall price still reprices (pre-review, #473)
		if (shopPrice == run.ask) smmDCPNote(inShop + " pickaxes in the shop are already at the ask (" + run.ask + ")");
		else if (run.ask == mall - 1 && shopPrice == mall) smmDCPNote(inShop + " pickaxes in the shop are at the mall price searched (" + mall + "), which may be their own: left there");
		else if (!act) smmDCPNote("would reprice " + inShop + " pickaxes in the shop from " + shopPrice + " to " + run.ask);
		else {
			smmDCPIo("unmanage"); // crimbo.store leaves a lot it does not manage alone, so the two never fight over the price
			if (smmDCPIo("reprice", run.ask.to_string()) == "true") smmDCPNote("repriced " + inShop + " pickaxes in the shop from " + shopPrice + " to " + run.ask);
			else smmDCPNote("could not reprice the pickaxes in the shop to " + run.ask);
		}
	}

	// 4. May the ladder buy today at all?
	string eventEnd = smmDSetting("crimboEventEnd");
	run.ended = smmDCPDayBlock(smmDGet(kSmmDCPStopKey), smmDCSValidDateFrom(eventEnd), smmDCSDaysBetweenFrom(today.to_string(), eventEnd),
		smmDCPClosingNoticeNow(), carried, run.reference);

	// 5. The ladder: read, coupon, test, buy, check; one pickaxe at a time.
	SmmDCPPage page;
	if (run.ended == "") {
		page = smmDCPParsePage(smmDCPIo("shop"));
		if (!page.ok) {
			smmDCPStop("Uncle P's page was not recognised (" + page.problem + ")");
			run.ended = "page not recognised: " + page.problem;
		} else {
			run.rung = page.rung;
			smmDCPNote("first read: price shown " + page.price + ", 'Villa' document " + page.villa + ", full price " + page.full + " = rung j " + page.rung
				+ " (the ledger has " + count(boughtToday) + " bought today" + (page.rung != count(boughtToday) ? ": the two differ" : "") + "); "
				+ carried + " unsold from earlier days, cost " + carriedCost);
		}
	}
	if (run.ended == "") {
		int floatCap = max(0, smmDSettingInt("crimboPickaxeFloat"));
		int reserve = smmDCPIoInt("meatreserve");
		int reportMeat = act ? 0 : smmDCPIoInt("meat"); // report: Meat on hand less what it would have spent
		int reportSpent = 0;
		boolean blackDay = smmDCPIo("blackday") == "true";
		// read even while Black Day is active: the first purchase ends it, and the next may want a coupon (Codex review, #473)
		int couponPrice = smmDGet(kSmmDCPCouponsOffKey) != "" ? 0 : smmDCPIoInt("couponprice");
		// report only: the discount the purchase after a coupon's would see
		int plainVilla = blackDay ? min(kSmmDCPVillaFull, page.villa + kSmmDCPCouponVilla) : page.villa;
		int tries = 0;
		while (run.ended == "") {
			tries += 1;
			if (tries > kSmmDCPMaxRungs) { run.ended = "the rung limit (" + kSmmDCPMaxRungs + ")"; break; }
			// A coupon only when the purchase it is for would go ahead: the buy
			// test, the float and (act) the Meat on hand, at the price expected.
			int couponLimit = smmDCPCouponLimit(page.full);
			int expected = smmDCPPriceAt(page.full, page.villa - kSmmDCPCouponVilla);
			if (smmDCPCouponOk(blackDay, smmDGet(kSmmDCPCouponsOffKey) != "", couponPrice, page.full, page.villa, carried, run.reference)
					&& smmDCPFloatOk(floatCap, outlayToday + couponLimit, carriedCost, expected)
					&& (act ? smmDCPIoInt("meat") : reportMeat - reportSpent) - couponLimit - expected >= reserve) {
				if (!act) {
					reportSpent += couponPrice;
					outlayToday += couponPrice; // the float counts coupons, as in act (Codex review, #473)
					run.coupons += 1;
					blackDay = true;
					page.villa -= kSmmDCPCouponVilla;
					page.price = expected;
				} else {
					int meatBefore = smmDCPIoInt("meat");
					int hadCoupons = smmDCPIoInt("couponhave");
					string segment = today + "-" + (smmDCPField(smmDGet(kSmmDCPCouponsKey), 0) + 1) + "-" + tries;
					smmDCPIo("logmark", "BEGIN " + segment);
					smmDCPIo("couponbuy", couponLimit.to_string());
					smmDCPIo("logmark", "END " + segment);
					int loggedCost = smmDCPCouponLogCost(smmDCPIo("sessionlog"), segment);
					int couponMeatAfter = smmDCPIoInt("meat");
					SmmDCPCouponCheck check = smmDCPCouponCheckFrom(couponLimit, meatBefore, couponMeatAfter, loggedCost, hadCoupons, smmDCPIoInt("couponhave"));
					if (!check.ok) {
						if (check.disableCoupons) smmDSet(kSmmDCPCouponsOffKey, check.reason);
						smmDCPNote("coupon purchase: " + check.reason + ": no more coupons today");
						if (check.stop) {
							smmDCPStop("after a coupon purchase: " + check.reason);
							run.ended = "coupon purchase not as expected";
						}
						continue;
					}
					int paid = check.paid;
					int couponDelta = meatBefore - couponMeatAfter;
					if (couponDelta < paid) smmDCPNote("the session log confirmed " + paid + " Meat paid for the coupon, but Meat on hand "
						+ (couponDelta < 0 ? "rose by " + (-couponDelta) : "fell by only " + couponDelta)
						+ ": likely a sale in our own shop during the purchase; the ladder carries on");
					string coupons = smmDGet(kSmmDCPCouponsKey);
					smmDSet(kSmmDCPCouponsKey, (smmDCPField(coupons, 0) + 1) + ":" + (smmDCPField(coupons, 1) + paid));
					run.coupons += 1;
					run.couponMeat += paid;
					outlayToday += paid;
					int villaBefore = page.villa;
					int fullBefore = page.full;
					if (smmDCPIo("couponuse") != "true") smmDCPNote("the coupon bought for " + paid + " could not be used");
					page = smmDCPParsePage(smmDCPIo("shop"));
					blackDay = smmDCPIo("blackday") == "true";
					if (!page.ok) {
						smmDCPStop("Uncle P's page was not recognised after a coupon (" + page.problem + ")");
						run.ended = "page not recognised: " + page.problem;
						break;
					}
					if (page.full != fullBefore) {
						smmDCPStop("the full price moved from " + fullBefore + " to " + page.full + " with no purchase");
						run.ended = "the full price moved with no purchase";
						break;
					}
					if (page.villa != villaBefore - kSmmDCPCouponVilla) {
						smmDSet(kSmmDCPCouponsOffKey, "the 'Villa' document price went from " + villaBefore + " to " + page.villa + " after a coupon, not down by " + kSmmDCPCouponVilla);
						smmDCPAlert("a sale coupon did not take 10% off (the 'Villa' document went from " + villaBefore + " to " + page.villa + "): no more coupons today");
					} else smmDCPNote("coupon used for " + paid + " Meat: price shown now " + page.price);
				}
			}
			if (!smmDCPRungOk(page.full, page.villa, carried, run.reference)) {
				run.ended = "the price " + (carried > 0 ? carried + " rungs up from the one shown (" + page.price + ") " : "shown (" + page.price + ") ")
					+ "is above 0.87 x " + run.reference;
				break;
			}
			if (!smmDCPFloatOk(floatCap, outlayToday, carriedCost, page.price)) {
				run.ended = "the float: " + outlayToday + " spent today + " + carriedCost + " unsold from earlier days + " + page.price + " > " + floatCap;
				break;
			}
			if (!act && reportMeat - reportSpent - page.price < reserve) {
				run.ended = "Meat on hand (" + (reportMeat - reportSpent) + ") less the price (" + page.price + ") would go under the Meat reserve (" + reserve + ")";
				break;
			}
			if (!act) {
				reportSpent += page.price;
				run.bought += 1;
				run.outlay += page.price;
				outlayToday += page.price;
				blackDay = false;
				page.full += kSmmDCPStep;
				page.villa = plainVilla;
				page.price = smmDCPPriceAt(page.full, page.villa);
				continue;
			}
			int meat = smmDCPIoInt("meat");
			if (meat - page.price < reserve) {
				run.ended = "Meat on hand (" + meat + ") less the price (" + page.price + ") would go under the Meat reserve (" + reserve + ")";
				break;
			}
			if (page.buyDisabled) {
				smmDCPStop("the Buy button is disabled with " + meat + " Meat on hand for a price of " + page.price);
				run.ended = "the Buy button is disabled";
				break;
			}
			int have = smmDCPIoInt("have");
			string buyHtml = smmDCPIo("buy");
			int meatAfter = smmDCPIoInt("meat");
			int spent = smmDCPSpentFrom(buyHtml);
			int paid = smmDCPPaidFrom(meat, meatAfter, spent);
			int arrived = max(0, smmDCPIoInt("have") - have);
			// What happened is recorded before it is judged.
			if (arrived > 0 || paid > 0) {
				int n = 0;
				while (n < max(1, arrived)) {
					int cost = n == 0 ? paid : 0;
					boughtToday[count(boughtToday)] = cost;
					if (arrived > 0) {
						SmmPXLot lot;
						lot.day = today;
						lot.cost = cost;
						book.lots[count(book.lots)] = lot;
					}
					n += 1;
				}
				held += arrived;
				smmDSet(kSmmPXBoughtKey, smmPXFormatCosts(boughtToday));
				smmDSet(kSmmPXLotsKey, smmPXFormatLots(book.lots));
				smmDSet(kSmmPXHeldKey, held.to_string());
				smmDSet(kSmmDCPUnlistedKey, (smmDGet(kSmmDCPUnlistedKey).to_int() + arrived).to_string());
				outlayToday += paid;
				run.outlay += paid;
				run.bought += arrived;
			}
			SmmDCPPage after = smmDCPParsePage(smmDCPIo("shop"));
			blackDay = smmDCPIo("blackday") == "true";
			string problem = smmDCPAfterBuyProblem(page.price, meat, meatAfter, spent, have, have + arrived, page.full, after);
			if (problem != "") {
				smmDCPStop("after a purchase at " + page.price + ": " + problem);
				run.ended = "purchase check failed: " + problem;
				break;
			}
			if (meat - meatAfter < page.price) smmDCPNote("the shop confirmed " + paid + " Meat paid, but Meat on hand fell by only " + (meat - meatAfter)
				+ ": likely a sale in our own shop during the purchase; the ladder carries on");
			smmDCPNote("bought 1 pickaxe for " + paid + " Meat (full price " + page.full + "); next full price " + after.full);
			page = after;
		}
	}

	// 6. List what the ladder bought (and what an earlier run could not list).
	if (act) {
		int unlisted = max(0, smmDGet(kSmmDCPUnlistedKey).to_int());
		int toList = min(smmDCPIoInt("have"), min(held, unlisted));
		if (toList > 0 && run.ask > 0) {
			smmDCPIo("unmanage");
			if (smmDCPIo("list", toList + ":" + run.ask) == "true") {
				run.listed = toList;
				smmDSet(kSmmPXHeldKey, (held - toList).to_string());
				smmDSet(kSmmDCPUnlistedKey, unlisted - toList > 0 ? (unlisted - toList).to_string() : "");
			} else smmDCPAlert("could not list " + toList + " pickaxes at " + run.ask + ": they are in inventory");
		} else if (toList > 0) smmDCPAlert(toList + " pickaxes bought by the ladder are not listed: there is no ask without a mall price");
	}
	string line = smmDCPRunLine(run);
	smmDSet(kSmmDCPReportKey, line);
	smmDCPNote(line);
	return run;
}

void smmDCPRun() {
	string mode = smmDCPMode();
	if (mode == "off" && smmDGet(kSmmPXLotsKey) == "") return;
	SmmDCPRun run = smmDCPLadder(mode);
	print("smmDaily: " + smmDCPRunLine(run), "blue");
}

// ---------------------------------------------------------------------------
// Reports: read stored state only (no request, no preference written).

// The day's pickaxe lines for the close-of-day P&L (plan 5.3): buys, coupons,
// sales, realised margin, and the position.
string [int] smmDCPPnlLinesFrom(string mode, string boughtToday, string coupons, string sold, string lots, int today, int floatCap, string stopWhy) {
	string [int] lines;
	int [int] costs = smmPXParseCosts(boughtToday);
	SmmPXLot [int] unsold = smmPXParseLots(lots);
	int sales = smmDCPField(sold, 0);
	int gone = smmDCPField(sold, 2);
	if (mode == "off" && count(costs) == 0 && count(unsold) == 0 && sales == 0 && gone == 0) return lines;
	lines[0] = "pickaxe ladder [" + mode + "]: bought " + count(costs) + " for " + smmPXSum(costs) + " Meat; coupons " + smmDCPField(coupons, 0) + " for " + smmDCPField(coupons, 1) + " Meat";
	lines[1] = "pickaxe ladder sales: " + sales + " for " + smmDCPField(sold, 1) + " Meat; " + gone + " left the stock, cost " + smmDCPField(sold, 3)
		+ (smmDCPField(sold, 4) > 0 ? " (" + smmDCPField(sold, 4) + " at an assumed cost)" : "")
		+ (sales == gone ? "; realised margin " + (smmDCPField(sold, 1) - smmDCPField(sold, 3)) : "; the counts differ, realised margin not exact: " + (smmDCPField(sold, 1) - smmDCPField(sold, 3)));
	int position = smmPXSum(costs) + smmDCPField(coupons, 1) + smmPXCostBefore(unsold, today);
	lines[2] = "pickaxe ladder position: " + count(unsold) + " unsold at cost " + (smmPXCostOn(unsold, today) + smmPXCostBefore(unsold, today))
		+ "; float used " + position + " of " + floatCap + (stopWhy != "" ? "; STOPPED today: " + stopWhy : "");
	return lines;
}

string [int] smmDCPPnlLines() {
	return smmDCPPnlLinesFrom(smmDCPMode(), smmDGet(kSmmPXBoughtKey), smmDGet(kSmmDCPCouponsKey), smmDGet(kSmmDCPSoldKey), smmDGet(kSmmPXLotsKey),
		smmDTestMode ? smmDCPIo("today").to_int() : smmGameDate().to_int(), max(0, smmDSettingInt("crimboPickaxeFloat")), smmDGet(kSmmDCPStopKey));
}

// Printed at the day's close, next to the Crimbo P&L. Silent while the ladder
// is off and has no stock, buys or sales.
void smmDCPPnlReport() {
	string [int] lines = smmDCPPnlLines();
	if (count(lines) == 0) return;
	print("smmDaily: Crimbo P&L, pickaxe ladder (its own ledger: outside operating spend and the shared cap; sales are those seen at the day's ladder runs):", "blue");
	foreach i, line in lines print("&nbsp;&nbsp;" + line);
	smmDLog("close.report", "NOTE", lines[0] + " | " + lines[1] + " | " + lines[2]);
}

// smmdaily decisions: what the ladder last decided, from stored state.
string [int] smmDCPDecisionLines() {
	string [int] lines;
	string mode = smmDCPMode();
	lines[0] = "smm.daily.crimboPickaxeResale = " + mode + (mode == "off" ? " (the ladder reads, buys and lists nothing)" : mode == "report" ? " (reads and logs; no purchase, coupon or listing)" : " (buys and lists)")
		+ "; float " + max(0, smmDSettingInt("crimboPickaxeFloat")) + "; closing notice " + (smmDCPClosingNoticeNow() ? "yes" : "no");
	string report = smmDGet(kSmmDCPReportKey);
	lines[1] = "last ladder run today: " + (report == "" ? "none (this report sends no request: the ladder's own run reads the shop)" : report);
	string stop = smmDGet(kSmmDCPStopKey);
	string couponsOff = smmDGet(kSmmDCPCouponsOffKey);
	lines[2] = "stopped today: " + (stop == "" ? "no" : stop) + "; coupons off today: " + (couponsOff == "" ? "no" : couponsOff);
	foreach i, line in smmDCPPnlLines() lines[count(lines)] = line;
	return lines;
}
