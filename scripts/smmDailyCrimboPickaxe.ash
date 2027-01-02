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
	&& smmDDeclare("crimboPickaxeClosingNotice", "false", "pickaxe ladder: set true once the game has posted Crimbo's closing notice; the ladder then buys only on a day that starts with no unsold pickaxe")
	&& smmDDeclare("crimboGemPickaxe", "report", "Crimbo 2026 gem-to-pickaxe crafting at A Demonic Store (ROW1794-1798): off, report (default; verifies rows and logs plan without crafting), or act (requires crimboPickaxeResale=act, crimboGemAskMall and complete logged history)")
	&& smmDDeclare("crimboGemPickaxeMaxPerDay", "5", "gem-to-pickaxe: configured ceiling, capped at floor(weekDailyVolume / 4). One exchange total per game day pending verified independent limits")
	&& smmDDeclare("crimboGemPickaxeMaxStock", "10", "gem-to-pickaxe: maximum total unsold pickaxes (shop + held) before halting new gem crafts");

string kSmmDCPShopUrl = "shop.php?whichshop=unclep";
string kSmmDCPBuyUrl = "shop.php?whichshop=unclep&action=buyitem&quantity=1&whichrow=1761&pwd=";
string kSmmDCPGemShopUrl = "shop.php?whichshop=crimbo26";
string kSmmDCPGemBuyUrl = "shop.php?whichshop=crimbo26&action=buyitem&quantity=1&whichrow=";
int kSmmDCPVillaFull = 100000000; // the 'Villa' document's price before discounts: the page's own measure of the discount
int kSmmDCPBase = 1000000;
int kSmmDCPStep = 100000;
int kSmmDCPCouponCap = 50000;
int kSmmDCPCouponVilla = 10000000; // a coupon takes 10% off: the 'Villa' document falls by this much
int kSmmDCPPantsVilla = 5000000;   // discount pants take 5% off: the 'Villa' document falls by this much
int kSmmDCPMaxRungs = 60;

string kSmmDCPStopKey = "_smm.crimbo.pickaxeStop";             // cleared at rollover: why the ladder stopped for the day
string kSmmDCPCouponsOffKey = "_smm.crimbo.pickaxeCouponsOff"; // cleared at rollover: why no more coupons today
string kSmmDCPCouponsKey = "_smm.crimbo.pickaxeCoupons";       // cleared at rollover: "count:Meat" of coupons bought today
string kSmmDCPCarriedKey = "_smm.crimbo.pickaxeCarried";       // cleared at rollover: unsold pickaxes at the day's first ladder run
string kSmmDCPSoldKey = kSmmPXSoldKey;
string kSmmDCPReportKey = "_smm.crimbo.pickaxeReport";         // cleared at rollover: the last run's report, for smmdaily decisions
string kSmmDCPSaleSeenKey = kSmmPXSaleSeenKey;
string kSmmDCPLastSaleKey = kSmmPXLastSaleKey;
string kSmmDCPUnlistedKey = kSmmPXUnlistedKey;
string kSmmDCPGemPendingAlertKey = "_smm.crimbo.gemPickaxePendingAlert"; // cleared at rollover: alert once a day when pending quarantine is open

// ---------------------------------------------------------------------------
// Pure parts, tested offline

string smmDCPModeFrom(string setting) {
	string mode = setting.to_lower_case();
	return (mode == "report" || mode == "act") ? mode : "off";
}

boolean smmDCPIsDiscountPants(string name) {
	string lower = name.to_lower_case();
	return lower == "designer sweatpants" || lower == "replica designer sweatpants" || lower == "travoltan trousers";
}

boolean smmDCPHasGapSuperpower() {
	foreach i, name in split_string("Super Skill,Super Structure,Super Vision,Super Speed,Super Accuracy", ",") {
		effect ef = smmDCEffect(name);
		if (ef != $effect[none] && have_effect(ef) > 0) return true;
	}
	return false;
}

// Choose owned, equippable NPC-store discount pants (-5%) when not already worn
// and swapping would not strip a Greatest American Pants superpower.
string smmDCPChooseDiscountPants(string equipped, boolean gapSuperpowerActive, boolean hasSweatpants, boolean hasReplica, boolean hasTravoltan) {
	if (smmDCPIsDiscountPants(equipped)) return "";
	if (equipped.to_lower_case() == "greatest american pants" && gapSuperpowerActive) return "";
	if (hasSweatpants) return "designer sweatpants";
	if (hasReplica) return "replica designer sweatpants";
	if (hasTravoltan) return "Travoltan trousers";
	return "";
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

// The buy test's market price: delegates to smmPickaxeLedger.ash.
int smmDCPReference(int mall, int dayAverage, int lastSale) {
	return smmPXReference(mall, dayAverage, lastSale);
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

// Thin aliases to shared helpers in smmPickaxeLedger.ash and smmDailyIncome.ash.
int smmDCPAsk(int mall, int yesterdayAverage, boolean steady) {
	return smmPXAsk(mall, yesterdayAverage, steady);
}
typedef SmmPXTrend SmmDCPTrend;
SmmDCPTrend smmDCPTrendFrom(string text, int today) {
	return smmPXTrendFrom(text, today);
}
typedef SmmPXShopSales SmmDCPSales;
SmmDCPSales smmDCPSalesFrom(string [int] entries, string seen) {
	return smmPXShopSalesFrom(entries, seen);
}
string smmDCPSeenFrom(SmmDCPSales sales, string seen) {
	return smmPXShopSeenFrom(sales, seen);
}
int smmDCPField(string text, int index) {
	return smmPXField(text, index);
}

// Why the ladder buys nothing today, "" when it may. `daysLeft` is the days
// until the event counts as over (smm.daily.crimboEventEnd). Fresh buys are
// also blocked whenever the Crimbo closing phase is active (`closeOn`),
// matching crimbo.gemPickaxe (#809), while settlement/repricing/listing of
// already-carried pickaxes continues.
string smmDCPDayBlock(string stopWhy, boolean endKnown, int daysLeft, boolean closeOn, boolean closingNotice, int carried, int reference) {
	if (stopWhy != "") return "stopped for the day: " + stopWhy;
	if (!endKnown) return "smm.daily.crimboEventEnd is not a yyyyMMdd date, so the last game day is unknown: nothing is bought";
	if (daysLeft <= 1) return "the last game day or later by smm.daily.crimboEventEnd: nothing is bought";
	if (closeOn) return "Crimbo closing phase is active: nothing is bought";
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
		case "shoplimit": return shop_limit(pickaxe).to_string();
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
		case "pants": {
			item worn = equipped_item($slot[pants]);
			return worn == $item[none] ? "" : worn.to_string();
		}
		case "discountpants": {
			item worn = equipped_item($slot[pants]);
			string equipped = worn == $item[none] ? "" : worn.to_string();
			item sp = smmDCItem("designer sweatpants");
			item rsp = smmDCItem("replica designer sweatpants");
			item tt = smmDCItem("Travoltan trousers");
			return smmDCPChooseDiscountPants(equipped, smmDCPHasGapSuperpower(),
				sp != $item[none] && item_amount(sp) > 0 && can_equip(sp),
				rsp != $item[none] && item_amount(rsp) > 0 && can_equip(rsp),
				tt != $item[none] && item_amount(tt) > 0 && can_equip(tt));
		}
		case "equippants": {
			if (arg == "") return equip($slot[pants], $item[none]).to_string();
			item pants = smmDCItem(arg);
			return (pants != $item[none] && equip($slot[pants], pants)).to_string();
		}
	}
	abort("smmDCPIo: unknown operation " + op);
	return "";
}
string smmDCPIo(string op) { return smmDCPIo(op, ""); }
int smmDCPIoInt(string op) { return smmDCPIo(op, "").to_int(); }

void smmDCPTaskNote(string task, string text) {
	if (smmDTestMode) { smmDCPTestNotes[count(smmDCPTestNotes)] = text; return; }
	smmDLog(task, "NOTE", text);
}

void smmDCPNote(string text) {
	smmDCPTaskNote("crimbo.pickaxe", text);
}

// One line the runner's log check reads as a problem, so the owner is told
// (tools/KolDailyDiagnostics.ps1). The day itself can still finish.
void smmDCPAlert(string text) {
	print("SMM_DAILY_ALERT crimbo.pickaxe: " + text, "red");
	smmDCPNote("ALERT: " + text);
}

// Non-error run alert for gem-pickaxe craft halts/no-ops (tools/KolDailyRecovery.ps1).
// Never includes any $dailyFailures substring (checked by tests/kol-daily-alerts-tests.ps1).
void smmDCPGemAlert(string task, string text) {
	string line = "SMM_DAILY_ALERT crimbo.gemPickaxe: " + text;
	print(line, "red");
	smmDCPTaskNote(task, "ALERT: " + text);
}

void smmDCPGemPendingAlertOnce(string task) {
	if (smmDGet(kSmmDCPGemPendingAlertKey) != "") return;
	smmDSet(kSmmDCPGemPendingAlertKey, "1");
	smmDCPGemAlert(task, "pending gem-pickaxe craft open; reconcile smm.crimbo.gemPickaxePending before crafting");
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
string smmDCPGemMode() { return smmDCPModeFrom(smmDSetting("crimboGemPickaxe")); }
// The closing notice: set by hand, or the one crimbo.notice found or Sacha dated (plan v5 3.6, #527).
boolean smmDCPClosingNoticeNow() { return smmDSettingBool("crimboPickaxeClosingNotice") || smmDCCPhaseNow().notice; }
SmmDCCPhase smmDCPPhaseFor(string day) {
	return smmDCCPhaseFrom(day, smmDCCNoticeDateFrom(smmDSetting("crimboClosingNotice"), smmDGet(kSmmDCCNoticeKey)));
}

// Unified managed pickaxe listing (PR 4b): routes strictly through smmDCPIo,
// checks smmPXGemGateFrom (lists ONLY when ladderMode == "act" and no pending
// quarantine), uses smmPXAuthorizedHeldCount + smmPXMarkListed (excluding "i"
// imports and unauthorized legacy copies), and applies the self-undercut guard.
int smmDCPListManagedPickaxes(string task, boolean doRefresh, int ask, int mall) {
	SmmPXGemGate gate = smmPXGemGateFrom(smmDCPMode(), smmDCPGemMode(), smmDGet(kSmmPXLotsKey));
	if (!gate.listManaged) return 0;
	if (smmDGet(kSmmPXGemPendingKey) != "") {
		smmDCPGemPendingAlertOnce(task);
		return 0;
	}
	if (doRefresh && smmDCPIo("refreshshop") != "true") {
		smmDCPTaskNote(task, "pickaxe listing skipped: the shop did not refresh");
		return 0;
	}
	SmmPXLot [int] lots = smmPXParseLots(smmDGet(kSmmPXLotsKey));
	int held = max(0, smmDGet(kSmmPXHeldKey).to_int());
	int unlisted = max(0, smmDGet(kSmmDCPUnlistedKey).to_int());
	int auth = smmPXAuthorizedHeldCount(lots, held, unlisted);
	int have = smmDCPIoInt("have");
	int toList = min(have, min(held, auth));
	if (toList <= 0) return 0;
	if (ask <= 0) {
		smmDCPAlert(toList + " pickaxes bought by the ladder are not listed: there is no ask without a mall price");
		return 0;
	}
	int inShop = smmDCPIoInt("inshop");
	int shopPrice = inShop > 0 ? smmDCPIoInt("shopprice") : 0;
	// Self-undercut guard: if our existing shop lot is at the searched mall price
	// and ask would undercut it by 1, list at shopPrice instead of undercutting ourselves.
	int listPrice = (inShop > 0 && mall > 0 && ask == mall - 1 && shopPrice == mall) ? shopPrice : ask;
	smmDCPIo("unmanage");
	if (smmDCPIo("list", toList + ":" + listPrice) == "true") {
		SmmPXLot [int] marked = smmPXMarkListed(lots, toList, held, unlisted);
		smmDSet(kSmmPXLotsKey, smmPXFormatLots(marked));
		smmDSet(kSmmPXHeldKey, max(0, held - toList).to_string());
		int remUnlisted = max(0, unlisted - toList);
		smmDSet(kSmmDCPUnlistedKey, remUnlisted > 0 ? remUnlisted.to_string() : "");
		smmDCPTaskNote(task, "listed " + toList + " managed Crimbonium pickaxe(s) at " + listPrice);
		return toList;
	}
	smmDCPAlert("could not list " + toList + " pickaxes at " + listPrice + ": they are in inventory");
	return 0;
}

// Pickaxe player-only mall price at depth 5, excluding Uncle P and our own shop lot.
int smmDCPGemPickaxeMallExclOwn(string searchOut, int ownPrice, int ownQty) {
	if (searchOut == "") return 0;
	return smmSpendMallDepthPriceFrom(smmSpendPlayerTiers(smmSpendParseMallTiers(searchOut)), 5, max(0, ownPrice), max(0, ownQty));
}

int smmDCPListManagedPickaxes(string task, boolean doRefresh) {
	SmmPXGemGate gate = smmPXGemGateFrom(smmDCPMode(), smmDCPGemMode(), smmDGet(kSmmPXLotsKey));
	if (!gate.listManaged) return 0;
	if (smmDGet(kSmmPXGemPendingKey) != "") {
		smmDCPGemPendingAlertOnce(task);
		return 0;
	}
	// Quick pre-check before touching the network/shop: if nothing authorized is held, skip.
	SmmPXLot [int] lots = smmPXParseLots(smmDGet(kSmmPXLotsKey));
	int held = max(0, smmDGet(kSmmPXHeldKey).to_int());
	int unlisted = max(0, smmDGet(kSmmDCPUnlistedKey).to_int());
	if (smmPXAuthorizedHeldCount(lots, held, unlisted) <= 0) return 0;
	if (doRefresh && smmDCPIo("refreshshop") != "true") {
		smmDCPTaskNote(task, "pickaxe listing skipped: the shop did not refresh");
		return 0;
	}
	int today = smmDCPIo("today").to_int();
	int inShop = smmDCPIoInt("inshop");
	int shopPrice = inShop > 0 ? smmDCPIoInt("shopprice") : 0;
	int ownQty = inShop > 0 ? smmDCGemOwnQtyFrom(inShop, smmDCPIoInt("shoplimit")) : 0;
	int mall = smmDCPGemPickaxeMallExclOwn(smmDCPIo("mallsearch"), shopPrice, ownQty);
	SmmPXTrend trend = smmPXTrendFrom(smmDCPIo("pricegun"), today);
	int ask = smmPXAsk(mall, trend.yesterday, trend.steady);
	return smmDCPListManagedPickaxes(task, false, ask, mall);
}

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

string smmDCPSalesMarginTextFrom(int salesUnits, int saleMeat, int gone, int goneCost, int goneAssumed, int goneGem, int goneGemForgone, int heldLost, boolean uncertain) {
	int gonePaid = max(0, gone - goneGem - goneAssumed);
	boolean exact = (salesUnits == gone && goneAssumed == 0 && heldLost == 0 && !uncertain);
	if (exact && goneGem == 0) {
		return "; realised margin " + (saleMeat - goneCost);
	}
	if (exact && gonePaid == 0 && goneGem > 0) {
		return "; gem cash receipts " + saleMeat + ", forgone basis " + goneGemForgone + ", realised economic uplift " + (saleMeat - goneGemForgone);
	}
	if (salesUnits != gone) {
		return "; sale and stock counts differ, receipts unattributed and margin unknown";
	}
	return "; mixed or uncertain pool (attribution not exact; paid cost " + goneCost + ", gem forgone " + goneGemForgone
		+ (heldLost > 0 ? ", held lost " + heldLost : "") + ")";
}

SmmDCPRun smmDCPLadder(string mode) {
	SmmDCPRun run;
	run.mode = mode;
	run.rung = -1;
	boolean act = mode == "act";
	int today = smmDCPIo("today").to_int();

	if (smmDGet(kSmmPXGemPendingKey) != "") {
		smmDCPGemPendingAlertOnce("crimbo.pickaxe");
		run.ended = "pending gem-pickaxe craft open: ladder buys, repricing and listing paused until reconciled";
		smmDSet(kSmmDCPReportKey, smmDCPRunLine(run));
		smmDCPNote(run.ended);
		return run;
	}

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
	boolean shopLogUncertain = (book.gone > 0 && (!sales.read || seen == ""));
	string soldNow = smmPXSoldFoldFrom(sold, sales.units, sales.meat, book, shopLogUncertain);
	if (sales.units > 0 || book.gone > 0)
		smmDCPNote("since the last look: " + sales.units + " sold for " + sales.meat + " Meat (shop log); " + book.gone + " left the stock, cost " + book.goneCost
			+ (book.goneAssumed > 0 ? " (" + book.goneAssumed + " at an assumed cost)" : "")
			+ (book.goneGem > 0 ? " (" + book.goneGem + " gem-crafted, forgone " + book.goneGemForgone + ")" : "")
			+ smmDCPSalesMarginTextFrom(sales.units, sales.meat, book.gone, book.goneCost, book.goneAssumed, book.goneGem, book.goneGemForgone, book.heldLost, book.uncertain || shopLogUncertain));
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
	int carriedCost = smmPXPaidCostBefore(book.lots, today);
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
	SmmDCCPhase phase = smmDCPPhaseFor(today.to_string());
	run.ended = smmDCPDayBlock(smmDGet(kSmmDCPStopKey), smmDCSValidDateFrom(eventEnd), smmDCSDaysBetweenFrom(today.to_string(), eventEnd),
		phase.closeOn, smmDSettingBool("crimboPickaxeClosingNotice") || phase.notice, carried, run.reference);

	// 5. The ladder: equip discount pants (-5%, act) or model them (report), then
	// read, coupon, test, buy, check; one pickaxe at a time. Always restore pants.
	SmmDCPPage page;
	string discountPants = "";
	string prevPants = "";
	boolean swappedPants = false;
	if (run.ended == "") {
		discountPants = smmDCPIo("discountpants");
		if (discountPants != "" && act) {
			prevPants = smmDCPIo("pants");
			if (smmDCPIo("equippants", discountPants) == "true") {
				swappedPants = true;
				smmDCPNote("equipped " + discountPants + " for -5% NPC store discount");
			} else {
				smmDCPNote("could not equip " + discountPants + "; continuing with current pants");
			}
		}
	}
	try {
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
				if (!act && discountPants != "" && page.villa > kSmmDCPPantsVilla) {
					page.villa -= kSmmDCPPantsVilla;
					page.price = smmDCPPriceAt(page.full, page.villa);
					smmDCPNote("would equip " + discountPants + " for -5% NPC store discount (simulated 'Villa' document " + page.villa + ", price shown " + page.price + ")");
				}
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
						lot.origin = "p";
						lot.loc = "h";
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
	} finally {
		if (swappedPants) {
			if (smmDCPIo("equippants", prevPants) == "true") smmDCPNote("restored pants to " + (prevPants == "" ? "none" : prevPants));
			else smmDCPAlert("could not restore pants to " + (prevPants == "" ? "none" : prevPants));
		}
	}

	// 6. List what the ladder bought (and what an earlier run could not list).
	if (act) {
		run.listed = smmDCPListManagedPickaxes("crimbo.pickaxe", false, run.ask, mall);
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
// Gem-to-pickaxe crafting at A Demonic Store (ROW1794-1798, v6 PR 4b, #707)

int smmDCPGemWeekVolFloorFrom(float vol) {
	return vol > 0.0 ? floor(vol).to_int() : 0;
}

// Subtract simulated Museum-conversion gem consumption from spare gems so
// report mode and act mode allocate from identical post-Museum spare gems.
int [string] smmDCPGemApplyMuseumReserveFrom(int [string] spareGems, int [string] museumGemsNeeded) {
	int [string] out;
	foreach gemName, qty in spareGems {
		int need = (museumGemsNeeded contains gemName) ? max(0, museumGemsNeeded[gemName]) : 0;
		out[gemName] = max(0, max(0, qty) - need);
	}
	return out;
}

// Read-only estimate of elemental gems smmDCShopMuseumRows will consume from
// spare gems (uses smmDCMakeWantPreview; writes zero preferences, sends zero buys).
int [string] smmDCPGemMuseumNeededNow() {
	int [string] needed;
	coinmaster store = "A Demonic Store".to_coinmaster();
	if (store == $coinmaster[none]) return needed;
	string pending = smmDGet(kSmmPXGemPendingKey);
	int [string] spareLeft;
	foreach gemName in smmPXGemRowMap() {
		item g = smmDCItem(gemName);
		spareLeft[gemName] = g == $item[none] ? 0 : smmDCGemsForMarket(g);
	}
	foreach name, gemName in smmDCOneGemRows() {
		if (!(spareLeft contains gemName)) continue;
		if (smmPXGemPendingBlocksItem(pending, name) || smmPXGemPendingBlocksItem(pending, gemName)) continue;
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		float worth = smmDCValue(it);
		float gemVal = smmDCValue(gem);
		if (gemVal <= 0.0 || gemVal >= worth) continue;
		int want = min(smmDCMakeWantPreview(it, "_smm.daily.crimboMade." + it.to_int(), 1), max(0, smmDCMuseumGap(it)));
		int useGems = min(want, spareLeft[gemName]);
		if (useGems > 0) { needed[gemName] += useGems; spareLeft[gemName] -= useGems; }
	}
	foreach name, gemName in smmDCTenGemRows() {
		if (!(spareLeft contains gemName)) continue;
		if (smmPXGemPendingBlocksItem(pending, name) || smmPXGemPendingBlocksItem(pending, gemName)) continue;
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		if (!smmDCCraftBeatsMall(10, max(smmDCValue(gem), mall_price(gem).to_float()), mall_price(it))) continue;
		int want = min(smmDCMakeWantPreview(it, "_smm.daily.crimboMade." + it.to_int(), 10), max(0, smmDCMuseumGap(it)));
		int copies = min(want, spareLeft[gemName] / 10);
		if (copies > 0) { needed[gemName] += copies * 10; spareLeft[gemName] -= copies * 10; }
	}
	foreach name, gemName in smmDCHundredGemRows() {
		if (!(spareLeft contains gemName)) continue;
		if (name == "familiar shackle" && !smmDSettingBool("crimboFamiliarShackleSafe")) continue;
		if (smmPXGemPendingBlocksItem(pending, name) || smmPXGemPendingBlocksItem(pending, gemName)) continue;
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		float gemCost = max(smmDCValue(gem), mall_price(gem).to_float());
		if (smmDCMuseumGap(it) > 0 && spareLeft[gemName] >= 100 && smmDCCraftBeatsMall(100, gemCost, mall_price(it))) {
			needed[gemName] += 100;
			spareLeft[gemName] -= 100;
		}
	}
	return needed;
}

string smmDCPGemTestIo;

string smmDCPGemIo(string op, string arg) {
	if (smmDTestMode) {
		if (smmDCPGemTestIo == "") return "";
		return call string smmDCPGemTestIo(op, arg);
	}
	item pickaxe = smmDCPPickaxe();
	switch (op) {
		case "today": return smmGameDate();
		case "epoch": return smmDEpoch();
		case "player": return my_name();
		case "session": {
			// Bypass any earlier spend snapshot. Manual activity can precede either store pass.
			string marker = "smmDaily gem exchange preflight " + now_to_int();
			if (arg == "verify") logprint(marker);
			string [int] logs = session_logs(1);
			if (count(logs) != 1 || (arg == "verify" && !logs[0].contains_text(marker))) return "";
			return logs[0];
		}
		case "refreshshop": return refresh_shop().to_string();
		case "checkask": {
			item gem = smmDCItem(arg);
			if (gem == $item[none] || !smmDCGemAskMallOn()) return "0";
			SmmDCGemAsk a = smmDCGemAskSearchNow(gem);
			return a.parked || a.block != "" ? "0" : a.ask.to_string();
		}
		case "shop": return visit_url(kSmmDCPGemShopUrl);
		case "buy": return visit_url(kSmmDCPGemBuyUrl + arg + "&pwd=" + my_hash());
		case "refreshinv": return cli_execute("refresh inventory").to_string();
		case "havepickaxe": return pickaxe == $item[none] ? "0" : item_amount(pickaxe).to_string();
		case "havegem": {
			item g = smmDCItem(arg);
			return g == $item[none] ? "0" : item_amount(g).to_string();
		}
		case "sparegem": {
			item g = smmDCItem(arg);
			return g == $item[none] ? "0" : smmDCGemsForMarket(g).to_string();
		}
		case "gemdescid": {
			item g = smmDCItem(arg);
			return g == $item[none] ? "" : g.descid;
		}
		case "meat": return my_meat().to_string();
		case "inshop": return pickaxe == $item[none] ? "0" : shop_amount(pickaxe).to_string();
		case "shoplimit": return pickaxe == $item[none] ? "0" : shop_limit(pickaxe).to_string();
		case "shopprice": return pickaxe == $item[none] ? "0" : shop_price(pickaxe).to_string();
		case "mallsearch": return pickaxe == $item[none] ? "" : smmSpendSearchMallOutput(pickaxe);
		case "weekvol": return pickaxe == $item[none] ? "0" : smmDCPGemWeekVolFloorFrom(smmDCMarket(pickaxe).weekDailyVolume).to_string();
		case "museumgems": return smmDCPGemMuseumNeededNow()[arg].to_string();
		case "savepage": {
			buffer b;
			b.append("smmdaily " + smmDEpoch() + " crimbo26 shop (password hashes redacted)\n");
			b.append(smmDCRedactPage(arg));
			string file = "smm-crimbo26-shop-" + smmGameDate() + "-" + my_id() + ".txt";
			return buffer_to_file(b, file).to_string();
		}
	}
	abort("smmDCPGemIo: unknown operation " + op);
	return "";
}
string smmDCPGemIo(string op) { return smmDCPGemIo(op, ""); }
int smmDCPGemIoInt(string op, string arg) { return smmDCPGemIo(op, arg).to_int(); }
int smmDCPGemIoInt(string op) { return smmDCPGemIo(op, "").to_int(); }

// Build bounded competing resale rows (1/10/100-gem rows) for the joint allocator.
// In report mode uses read-only smmDCMakeWantPreview so zero daily target prefs are written.
SmmPXCompeteRow [int] smmDCPGemCompeteRowsNow(boolean reportOnly) {
	SmmPXCompeteRow [int] out;
	coinmaster store = "A Demonic Store".to_coinmaster();
	if (store == $coinmaster[none]) return out;
	string pending = smmDGet(kSmmPXGemPendingKey);
	foreach name, gemName in smmDCOneGemRows() {
		if (smmPXGemPendingBlocksItem(pending, name) || smmPXGemPendingBlocksItem(pending, gemName)) continue;
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		int want = reportOnly ? smmDCMakeWantPreview(it, "_smm.daily.crimboMade." + it.to_int(), 1)
			: smmDCMakeWant(it, "_smm.daily.crimboMade." + it.to_int(), 1);
		int gap = max(0, smmDCMuseumGap(it));
		int rawResaleCap = max(0, want - gap);
		if (rawResaleCap <= 0) continue;
		float worth = smmDCValue(it);
		float gemVal = smmDCValue(gem);
		if (gemVal <= 0.0 || gemVal >= worth) continue;
		int itemMall = mall_price(it);
		if (itemMall <= 0) continue;
		int listPrice = smmDCListPrice(smmDCMarket(it), 0);
		if (listPrice <= 0) continue;
		int madeSales = max(0, smmDGet("_smm.daily.crimboMadeSales." + it.to_int()).to_int());
		int oldShare = smmDCOldSalesShareFrom(smmDCCap(it, true), shop_amount(it) + max(0, min(item_amount(it), smmMuseumSpareCopies(it))), madeSales);
		boolean arbOn = smmDCArbitrageOn();
		int resaleCap = smmDCOneGemResaleCapFrom(rawResaleCap, madeSales, oldShare, arbOn,
			arbOn ? smmDCArbitrageAtShadowOk(it, gem, 1) : false,
			!arbOn ? smmDCArbitrageOk(worth, itemMall, 1, gemVal, mall_price(gem)) : false);
		if (resaleCap <= 0) continue;
		int ask = min(itemMall, smmMarketAsk(listPrice, itemMall));
		int net = (95 * ask) / 100;
		if (net <= 0) continue;
		SmmPXCompeteRow row;
		row.name = name; row.gem = gemName; row.gemCost = 1; row.netProceeds = net; row.maxCopies = resaleCap;
		out[count(out)] = row;
	}
	foreach name, gemName in smmDCTenGemRows() {
		if (smmPXGemPendingBlocksItem(pending, name) || smmPXGemPendingBlocksItem(pending, gemName)) continue;
		if (smmDCDecemberSaleBlockedNow(name)) continue;
		if (name == "chicken vapor" && smmDCCloseKeepNow(name) > 0) continue;
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		int want = reportOnly ? smmDCMakeWantPreview(it, "_smm.daily.crimboMade." + it.to_int(), 10)
			: smmDCMakeWant(it, "_smm.daily.crimboMade." + it.to_int(), 10);
		int gap = max(0, smmDCMuseumGap(it));
		int resaleCap = max(0, want - gap);
		if (resaleCap <= 0) continue;
		int itemMall = mall_price(it);
		int listPrice = smmDCListPrice(smmDCMarket(it), 0);
		if (itemMall <= 0 || listPrice <= 0) continue;
		boolean ok = smmDCArbitrageOn() ? smmDCArbitrageAtShadowOk(it, gem, 10)
			: smmDCArbitrageOk(smmDCValue(it), itemMall, 10, smmDCValue(gem), mall_price(gem));
		if (!ok) continue;
		int ask = min(itemMall, smmMarketAsk(listPrice, itemMall));
		int net = (95 * ask) / 100;
		if (net <= 0) continue;
		SmmPXCompeteRow row;
		row.name = name; row.gem = gemName; row.gemCost = 10; row.netProceeds = net; row.maxCopies = resaleCap;
		out[count(out)] = row;
	}
	foreach name, gemName in smmDCHundredGemRows() {
		if (name == "familiar shackle" && !smmDSettingBool("crimboFamiliarShackleSafe")) continue;
		if (smmPXGemPendingBlocksItem(pending, name) || smmPXGemPendingBlocksItem(pending, gemName)) continue;
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		string madeArbKey = "_smm.daily.crimboMadeArb." + it.to_int();
		int madeArb = max(0, smmDGet(madeArbKey).to_int());
		int arbCap = smmDCArbitrageOn() ? smmDCSArbitrageCapFrom(smmDCMarket(it).weekDailyVolume.to_int(), 100) : 1;
		int unsold = shop_amount(it) + max(0, min(item_amount(it), smmMuseumSpareCopies(it)));
		if (unsold >= 1 || (smmDCArbitrageOn() && madeArb >= arbCap)) continue;
		int itemMall = mall_price(it);
		int listPrice = smmDCListPrice(smmDCMarket(it), 0);
		if (itemMall <= 0 || listPrice <= 0) continue;
		boolean ok = smmDCArbitrageOn() ? smmDCArbitrageAtShadowOk(it, gem, 100)
			: smmDCArbitrageOk(smmDCValue(it), itemMall, 100, smmDCValue(gem), mall_price(gem));
		if (!ok) continue;
		int ask = min(itemMall, smmMarketAsk(listPrice, itemMall));
		int net = (95 * ask) / 100;
		if (net <= 0) continue;
		SmmPXCompeteRow row;
		row.name = name; row.gem = gemName; row.gemCost = 100; row.netProceeds = net; row.maxCopies = 1;
		out[count(out)] = row;
	}
	return out;
}

record SmmDCPGemRun {
	string mode;
	int planned;
	int crafted;
	boolean haltedPending;
	boolean stoppedNoop;
	SmmPXGemPlan plan;
	SmmPXGemPlan conditional;  // independent colors, never reserved or executed
	string ended;
};

string smmDCPGemDayKey(string epoch, int today) {
	matcher m = create_matcher("^" + today + ":[0-9]+:([1-9][0-9]*)$", epoch);
	return m.find() ? m.group(1) + ":" + today : "";
}

SmmPXGemHistory smmDCPGemHistory(string dayKey, boolean verify) {
	return smmPXGemHistoryFrom(dayKey, smmDGet(kSmmPXGemUsedKey), smmDGet(kSmmPXGemMadeKey),
		smmDCPGemIo("session", verify ? "verify" : ""), smmDCPGemIo("player"), smmDGet("lastCounterDay"));
}

string smmDCPGemConditionalText(SmmPXGemPlan plan) {
	buffer b;
	b.append("; conditional only if independent: " + plan.totalPickaxes);
	foreach i, step in plan.steps b.append(" " + step.elem);
	return b.to_string();
}

SmmDCPGemRun smmDCPGemPickaxeRun(string task, string shopWhy, SmmDCStoreSnapshot snap, SmmPXCompeteRow [int] competeOverride, boolean useCompeteOverride) {
	SmmDCPGemRun run;
	string gemMode = smmDCPGemMode();
	string ladderMode = smmDCPMode();
	run.mode = gemMode;
	if (gemMode == "off") {
		run.ended = "off";
		return run;
	}
	if (smmDTestMode && smmDCPGemTestIo == "") {
		run.ended = "test mode without smmDCPGemTestIo";
		return run;
	}
	if (smmDGet(kSmmPXGemPendingKey) != "") {
		smmDCPGemPendingAlertOnce(task);
		run.haltedPending = true;
		run.ended = "pending gem-pickaxe craft open";
		smmDSet(kSmmPXGemReportKey, "gem-pickaxe [" + gemMode + "]: halted (pending quarantine open)");
		return run;
	}

	SmmPXGemGate gate = smmPXGemGateFrom(ladderMode, gemMode, smmDGet(kSmmPXLotsKey));
	boolean reportOnly = !gate.canCraft;

	string shopHtml = smmDCPGemIo("shop");
	if (shopHtml != "" && !smmDTestMode) smmDCPGemIo("savepage", shopHtml);

	int [string] rowMap = smmPXGemRowMap();
	boolean [string] rowVerified;
	boolean anyRowOk = false;
	buffer rowSummary;
	foreach gemName, rowId in rowMap {
		string descId = smmDCPGemIo("gemdescid", gemName);
		boolean ok = smmPXGemRowOkFrom(shopHtml, rowId, gemName, descId);
		rowVerified[gemName] = ok;
		if (ok) anyRowOk = true;
		if (length(rowSummary) > 0) rowSummary.append(", ");
		rowSummary.append("ROW" + rowId + "(" + smmPXGemElemFrom(gemName) + ")=" + (ok ? "ok" : "FAIL"));
	}

	int inShop = smmDCPGemIoInt("inshop");
	int shopPrice = inShop > 0 ? smmDCPGemIoInt("shopprice") : 0;
	int shopLim = inShop > 0 ? smmDCPGemIoInt("shoplimit") : 0;
	int ownQty = smmDCGemOwnQtyFrom(inShop, shopLim);
	int pickaxeMall = smmDCPGemPickaxeMallExclOwn(smmDCPGemIo("mallsearch"), shopPrice, ownQty);
	int lastSale = smmDGet(kSmmDCPLastSaleKey).to_int();
	int weekVol = smmDCPGemWeekVolFloorFrom(smmDCPGemIo("weekvol").to_float());
	int maxPerDay = max(0, smmDSettingInt("crimboGemPickaxeMaxPerDay"));
	int maxStock = max(0, smmDSettingInt("crimboGemPickaxeMaxStock"));
	int effCap = smmPXGemEffectiveDailyCapFrom(maxPerDay, weekVol);

	int [string] availGems;
	int [string] museumNeed;
	if (reportOnly && !smmDTestMode) museumNeed = smmDCPGemMuseumNeededNow();
	int [string] gemAsks;
	SmmPXGemProfit [string] profits;
	boolean anyMarketOk = false;
	buffer ratioSummary;
	foreach gemName, rowId in rowMap {
		item g = smmDCItem(gemName);
		availGems[gemName] = smmDCPGemIoInt("sparegem", gemName);
		if (reportOnly && smmDTestMode) museumNeed[gemName] = smmDCPGemIoInt("museumgems", gemName);
		int gAsk = 0;
		int gYday = 0;
		boolean parkedOrBlocked = false;
		if (g != $item[none] && (snap.gemAsks contains g)) {
			SmmDCGemAsk ga = snap.gemAsks[g];
			if (ga.parked || ga.block != "") parkedOrBlocked = true;
			else gAsk = ga.ask;
		}
		if (g != $item[none] && (snap.gemYesterdayAvg contains g)) gYday = snap.gemYesterdayAvg[g];
		gemAsks[gemName] = gAsk;
		if (!parkedOrBlocked && gAsk > 0) {
			profits[gemName] = smmPXGemProfitFrom(gAsk, gYday, pickaxeMall, snap.pickaxeDayAvg, lastSale, snap.pickaxeTrend);
			if (profits[gemName].ok) anyMarketOk = true;
		} else {
			SmmPXGemProfit p;
			p.reason = parkedOrBlocked ? "gem quote parked or blocked" : "gem ask unavailable";
			profits[gemName] = p;
		}
		if (length(ratioSummary) > 0) ratioSummary.append("; ");
		ratioSummary.append(smmPXGemElemFrom(gemName) + " " + (profits[gemName].ok ? (round(profits[gemName].ratio * 1000.0) / 1000.0) + "x" : profits[gemName].reason));
	}
	if (reportOnly) availGems = smmDCPGemApplyMuseumReserveFrom(availGems, museumNeed);

	string lotsText = smmDGet(kSmmPXLotsKey);
	boolean lotsValid = smmPXLotsValidFrom(lotsText);
	int heldRecorded = max(0, smmDGet(kSmmPXHeldKey).to_int());
	int physical = smmDCPGemIoInt("havepickaxe");
	int currentUnsold = inShop + max(physical, heldRecorded);
	int today = smmDCPGemIoInt("today");
	string epoch = smmDCPGemIo("epoch");
	string dayKey = smmDCPGemDayKey(epoch, today);
	SmmPXGemHistory history = smmDCPGemHistory(dayKey, false);
	SmmPXGemMade made = history.used;
	if (!reportOnly && history.block == "" && made.total > 0)
		smmDSet(kSmmPXGemUsedKey, dayKey + ":" + smmPXFormatGemMade(made));
	string eventEnd = smmDSetting("crimboEventEnd");
	boolean validEnd = smmDCSValidDateFrom(eventEnd);
	int daysLeft = validEnd ? smmDCSDaysBetweenFrom(today.to_string(), eventEnd) : 0;
	SmmDCCPhase phase = smmDCCPhaseNow();
	int carried = smmDGet(kSmmDCPCarriedKey) != "" ? smmDGet(kSmmDCPCarriedKey).to_int() : (count(smmPXParseLots(lotsText)) - smmPXCountOn(smmPXParseLots(lotsText), today));

	SmmPXGemEligInput elig;
	elig.shopWhy = shopWhy;
	elig.ladderMode = ladderMode;
	elig.gemMode = gemMode;
	elig.reportPreview = reportOnly;
	elig.externalBuyFence = smmDBuyFenceExternalFor(task);
	elig.dryRun = smmSpendDryRun();
	elig.pending = smmDGet(kSmmPXGemPendingKey);
	elig.stopWhy = smmDGet(kSmmPXGemStopKey);
	elig.lotsValid = lotsValid;
	elig.madeValid = made.valid;
	elig.eventEnded = smmDCEventEnded();
	elig.validEventEnd = validEnd;
	elig.daysLeft = daysLeft;
	elig.closeOn = phase.closeOn;
	elig.closingNotice = smmDCPClosingNoticeNow();
	elig.carried = carried;
	elig.shopRefreshed = snap.ready && snap.today == today && snap.shopRefreshed;
	elig.rowVerified = anyRowOk;
	elig.marketOk = anyMarketOk;
	elig.effectiveDailyCap = effCap;
	elig.madeTotal = made.total;
	elig.currentUnsold = currentUnsold;
	elig.maxStock = maxStock;

	SmmPXCompeteRow [int] compete = useCompeteOverride ? competeOverride : smmDCPGemCompeteRowsNow(reportOnly);
	string eligBlock = smmPXGemEligibleFrom(elig);
	if (eligBlock == "")
		run.conditional = smmPXAllocateGemPlan(availGems, gemAsks, profits, rowVerified, compete, made, effCap, currentUnsold, maxStock);
	if (eligBlock == "" && !smmDCGemAskMallOn()) eligBlock = "report only: mall quotes disabled";
	if (eligBlock == "" && history.block != "") eligBlock = "report only: " + history.block;
	elig.effectiveDailyCap = min(1, effCap);
	if (eligBlock == "") eligBlock = smmPXGemEligibleFrom(elig);
	// Blocked crafts cannot reserve gems against the caller's competing rows.
	run.plan = smmPXAllocateGemPlan(availGems, gemAsks, profits, rowVerified, compete, made,
		eligBlock == "" ? elig.effectiveDailyCap : 0, currentUnsold, maxStock);
	run.planned = run.plan.totalPickaxes;
	run.ended = eligBlock;

	if (reportOnly || eligBlock != "" || run.planned <= 0) {
		if (run.ended == "") run.ended = reportOnly ? "report only" : "no profitable gem batch";
		string summary = "gem-pickaxe [" + gemMode + (reportOnly ? "/report" : "") + "]: rows " + rowSummary.to_string()
			+ "; ratios " + ratioSummary.to_string()
			+ "; planned " + run.planned + " (used " + made.total + "/" + elig.effectiveDailyCap + ", stock " + currentUnsold + "/" + maxStock + ")"
			+ smmDCPGemConditionalText(run.conditional)
			+ "; " + run.ended;
		smmDSet(kSmmPXGemReportKey, summary);
		smmDCPTaskNote(task, summary);
		return run;
	}

	// A changed or missing quote invalidates competing recipes for that gem too.
	string staleGem;
	foreach idx, step in run.plan.steps {
		// Re-check invariants before EACH single craft.
		if (smmDCPGemIo("refreshshop") != "true" || smmDCPGemIo("refreshinv") != "true") {
			run.ended = "preflight shop or inventory refresh incomplete";
			break;
		}
		string curLots = smmDGet(kSmmPXLotsKey);
		int curHeld = max(0, smmDGet(kSmmPXHeldKey).to_int());
		int curInShop = smmDCPGemIoInt("inshop");
		int newAsk = smmDCPGemIoInt("checkask", step.gem);
		if (newAsk != gemAsks[step.gem]) staleGem = step.gem;
		int curPrice = curInShop > 0 ? smmDCPGemIoInt("shopprice") : 0;
		int curLimit = curInShop > 0 ? smmDCPGemIoInt("shoplimit") : 0;
		int curMall = smmDCPGemPickaxeMallExclOwn(smmDCPGemIo("mallsearch"), curPrice, smmDCGemOwnQtyFrom(curInShop, curLimit));
		SmmPXGemProfit margin = smmPXGemProfitFrom(newAsk, snap.gemYesterdayAvg[smmDCItem(step.gem)], curMall,
			snap.pickaxeDayAvg, smmDGet(kSmmDCPLastSaleKey).to_int(), snap.pickaxeTrend);
		elig.marketOk = margin.ok && curMall == pickaxeMall && newAsk == gemAsks[step.gem] && margin.netProceeds > step.forgone;
		elig.rowVerified = smmPXGemRowOkFrom(smmDCPGemIo("shop"), step.rowId, step.gem, smmDCPGemIo("gemdescid", step.gem));
		SmmPXGemHistory current = smmDCPGemHistory(dayKey, true);
		if (current.block != "" || current.used.byElem[step.elem] > 0 || epoch != smmDCPGemIo("epoch")
				|| today != smmDCPGemIoInt("today") || curLots != lotsText || curHeld != heldRecorded || curInShop != inShop
				|| smmDCPGemIoInt("sparegem", step.gem) != availGems[step.gem]) {
			run.ended = current.block != "" ? current.block : "exchange, day or stock changed during preflight";
			break;
		}
		elig.ladderMode = smmDCPMode();
		elig.gemMode = smmDCPGemMode();
		elig.externalBuyFence = smmDBuyFenceExternalFor(task);
		elig.dryRun = smmSpendDryRun();
		elig.eventEnded = smmDCEventEnded();
		elig.closeOn = smmDCCPhaseNow().closeOn;
		elig.closingNotice = smmDCPClosingNoticeNow();
		elig.effectiveDailyCap = min(1, smmPXGemEffectiveDailyCapFrom(smmDSettingInt("crimboGemPickaxeMaxPerDay"),
			smmDCPGemWeekVolFloorFrom(smmDCPGemIo("weekvol").to_float())));
		elig.maxStock = smmDSettingInt("crimboGemPickaxeMaxStock");
		elig.pending = smmDGet(kSmmPXGemPendingKey);
		elig.stopWhy = smmDGet(kSmmPXGemStopKey);
		elig.lotsValid = smmPXLotsValidFrom(curLots);
		elig.madeValid = current.used.valid;
		elig.madeTotal = current.used.total;
		int beforePick = smmDCPGemIoInt("havepickaxe");
		if (beforePick != physical || beforePick < curHeld) {
			run.ended = "physical pickaxe stock changed or missing";
			break;
		}
		elig.currentUnsold = curInShop + beforePick;
		string stepBlock = smmPXGemEligibleFrom(elig);
		if (stepBlock != "") {
			run.ended = stepBlock;
			break;
		}
		int beforeGem = smmDCPGemIoInt("havegem", step.gem);
		int beforeMeat = smmDCPGemIoInt("meat");
		if (beforeGem < 1000) {
			run.ended = "fewer than 1000 " + step.gem + " in inventory";
			break;
		}
		int prevUnlisted = max(0, smmDGet(kSmmDCPUnlistedKey).to_int());
		string prevMadeRaw = smmDGet(kSmmPXGemMadeKey);
		string pendingRec = smmPXGemPendingFormat(epoch, step.rowId, step.gem, step.elem, step.forgone,
			beforePick, beforeGem, beforeMeat, curLots, curHeld, prevUnlisted, prevMadeRaw);
		smmDSet(kSmmPXGemPendingKey, pendingRec);
		if (smmDGet(kSmmPXGemPendingKey) != pendingRec) {
			run.haltedPending = true;
			run.ended = "pending record not verified, no purchase";
			smmDCPGemAlert(task, run.ended);
			break;
		}
		string response = smmDCPGemIo("buy", step.rowId.to_string());
		boolean refreshed = (smmDCPGemIo("refreshinv") == "true");
		if (!refreshed) {
			smmDSet(kSmmPXGemStopKey, "inventory refresh incomplete after row " + step.rowId + " craft");
			smmDCPGemAlert(task, "inventory refresh incomplete after row " + step.rowId + " craft; reconcile smm.crimbo.gemPickaxePending");
			run.haltedPending = true;
			run.ended = "inventory refresh incomplete";
			break;
		}
		int afterPick = smmDCPGemIoInt("havepickaxe");
		int afterGem = smmDCPGemIoInt("havegem", step.gem);
		int afterMeat = smmDCPGemIoInt("meat");
		if (response == "" || smmDCPGemIo("refreshshop") != "true" || smmDCPGemIoInt("inshop") != curInShop
				|| smmDCPGemIo("epoch") != epoch || smmDGet(kSmmPXGemPendingKey) != pendingRec) {
			run.haltedPending = true;
			run.ended = "ambiguous exchange response, sale or rollover on row " + step.rowId;
			smmDSet(kSmmPXGemStopKey, run.ended);
			smmDCPGemAlert(task, run.ended + "; reconcile smm.crimbo.gemPickaxePending");
			break;
		}
		if (afterPick == beforePick + 1 && afterGem == beforeGem - 1000 && afterMeat == beforeMeat
				&& create_matcher("(?i)You acquire an item:\\s*(?:<b>)?Crimbonium pickaxe\\b", response).find()) {
			SmmPXLot [int] lots = smmPXParseLots(curLots);
			SmmPXLot gLot;
			gLot.day = today;
			gLot.cost = 0;
			gLot.origin = "g";
			gLot.loc = "h";
			gLot.elem = step.elem;
			gLot.forgone = step.forgone;
			lots[count(lots)] = gLot;
			smmDSet(kSmmPXLotsKey, smmPXFormatLots(lots));
			smmDSet(kSmmPXHeldKey, (curHeld + 1).to_string());
			smmDSet(kSmmDCPUnlistedKey, (prevUnlisted + 1).to_string());
			string postMade = smmPXGemMadeIncrement(prevMadeRaw, step.elem);
			smmDSet(kSmmPXGemMadeKey, postMade);
			smmDSet(kSmmPXGemUsedKey, dayKey + ":" + postMade);
			if (smmDGet(kSmmPXLotsKey) != smmPXFormatLots(lots) || smmDGet(kSmmPXHeldKey).to_int() != curHeld + 1
					|| smmDGet(kSmmDCPUnlistedKey).to_int() != prevUnlisted + 1 || smmDGet(kSmmPXGemMadeKey) != postMade
					|| smmDGet(kSmmPXGemUsedKey) != dayKey + ":" + postMade) {
				run.haltedPending = true;
				run.ended = "incomplete exchange bookkeeping";
				smmDCPGemAlert(task, run.ended + "; reconcile smm.crimbo.gemPickaxePending");
				break;
			}
			smmDSet(kSmmPXGemPendingKey, "");
			run.crafted += 1;
			smmDCPTaskNote(task, "made 1 Crimbonium pickaxe from 1000 " + step.gem + " (ROW" + step.rowId + ", forgone " + step.forgone + ")");
		} else if (afterPick == beforePick && afterGem == beforeGem && afterMeat == beforeMeat
				&& !create_matcher("(?i)You acquire", response).find()
				&& create_matcher("(?i)already (?:bought|purchased|traded)[^.\\r\\n]*today", response).find()) {
			smmDSet(kSmmPXGemStopKey, "row " + step.rowId + " returned no pickaxe (confirmed no-op)");
			smmDSet(kSmmPXGemPendingKey, "");
			smmDCPGemAlert(task, "row " + step.rowId + " returned no pickaxe (confirmed no-op); crafting stopped for today");
			run.stoppedNoop = true;
			run.ended = "confirmed no-op on row " + step.rowId;
			break;
		} else {
			int dP = afterPick - beforePick;
			int dG = afterGem - beforeGem;
			int dM = afterMeat - beforeMeat;
			string dPStr = (dP >= 0 ? "+" : "") + dP;
			string dGStr = (dG >= 0 ? "+" : "") + dG;
			string dMStr = (dM >= 0 ? "+" : "") + dM;
			smmDSet(kSmmPXGemStopKey, "unexpected delta on row " + step.rowId);
			smmDCPGemAlert(task, "unexpected delta on row " + step.rowId + " (pick " + dPStr + ", gem " + dGStr + ", meat " + dMStr + "); reconcile smm.crimbo.gemPickaxePending");
			run.haltedPending = true;
			run.ended = "unexpected delta on row " + step.rowId;
			break;
		}
	}

	// A stopped preflight or no-op must not reserve gems. A successful craft
	// consumes the only daily slot. Recompute the resale plan on actual stock.
	if (!run.haltedPending) {
		foreach gemName, rowId in rowMap availGems[gemName] = smmDCPGemIoInt("sparegem", gemName);
		SmmPXCompeteRow [int] fresh;
		foreach i, r in compete if (r.gem != staleGem) fresh[i] = r;
		SmmPXGemPlan replan = smmPXAllocateGemPlan(availGems, gemAsks, profits, rowVerified, fresh, made, 0, currentUnsold, maxStock);
		run.plan.rowCopies = replan.rowCopies;
		run.plan.rawRemainder = replan.rawRemainder;
	}

	if (run.ended == "") run.ended = "crafted " + run.crafted + " of " + run.planned;
	string summary = "gem-pickaxe [" + gemMode + "]: rows " + rowSummary.to_string()
		+ "; crafted " + run.crafted + "/" + run.planned + smmDCPGemConditionalText(run.conditional) + "; " + run.ended;
	smmDSet(kSmmPXGemReportKey, summary);
	smmDCPTaskNote(task, summary);
	return run;
}

SmmDCPGemRun smmDCPGemPickaxeRun(string task, string shopWhy, SmmDCStoreSnapshot snap) {
	SmmPXCompeteRow [int] emptyCompete;
	return smmDCPGemPickaxeRun(task, shopWhy, snap, emptyCompete, false);
}

// ---------------------------------------------------------------------------
// Reports: read stored state only (no request, no preference written).

// The day's pickaxe lines for the close-of-day P&L (plan 5.3 + v6 PR 4b):
// buys, coupons, gem crafts, sales, realised margin / economic uplift, and position.
string [int] smmDCPPnlLinesFrom(string mode, string boughtToday, string coupons, string sold, string lots, int today, int floatCap, string stopWhy, string gemMode, string gemMadeRaw, string gemPending) {
	string [int] lines;
	int [int] costs = smmPXParseCosts(boughtToday);
	SmmPXLot [int] unsold = smmPXParseLots(lots);
	SmmPXGemMade gemMade = smmPXParseGemMadeFrom(gemMadeRaw);
	int sales = smmPXField(sold, 0);
	int saleMeat = smmPXField(sold, 1);
	int gone = smmPXField(sold, 2);
	int goneCost = smmPXField(sold, 3);
	int goneAssumed = smmPXField(sold, 4);
	int goneGem = smmPXField(sold, 5);
	int goneGemForgone = smmPXField(sold, 6);
	int heldLost = smmPXField(sold, 7);
	int uncertain = smmPXField(sold, 8);
	int gonePaid = max(0, gone - goneGem - goneAssumed);
	if (mode == "off" && count(costs) == 0 && count(unsold) == 0 && sales == 0 && gone == 0 && gemMade.total == 0 && gemPending == "") return lines;

	lines[0] = "pickaxe ladder [" + mode + "]: bought " + count(costs) + " for " + smmPXSum(costs) + " Meat; coupons " + smmPXField(coupons, 0) + " for " + smmPXField(coupons, 1) + " Meat"
		+ (gemMade.total > 0 || gemMode == "act" ? "; gem-crafted [" + gemMode + "] " + gemMade.total : "");

	string marginText = smmDCPSalesMarginTextFrom(sales, saleMeat, gone, goneCost, goneAssumed, goneGem, goneGemForgone, heldLost, uncertain != 0);
	lines[1] = "pickaxe ladder sales: " + sales + " for " + saleMeat + " Meat; " + gone + " left the stock, cost " + goneCost
		+ (goneAssumed > 0 ? " (" + goneAssumed + " at an assumed cost)" : "")
		+ (goneGem > 0 ? " (" + goneGem + " gem-crafted, forgone " + goneGemForgone + ")" : "")
		+ marginText;

	int unsoldPaid = 0; int unsoldPaidCost = 0;
	int unsoldGem = 0; int unsoldGemForgone = 0;
	int unsoldAssumed = 0; int unsoldAssumedCost = 0;
	foreach i, lot in unsold {
		string orig = smmPXLotOriginOf(lot);
		if (orig == "g") { unsoldGem += 1; unsoldGemForgone += max(0, lot.forgone); }
		else if (orig == "a") { unsoldAssumed += 1; unsoldAssumedCost += lot.cost; }
		else { unsoldPaid += 1; unsoldPaidCost += lot.cost; }
	}
	int paidFloat = smmPXSum(costs) + smmPXField(coupons, 1) + smmPXPaidCostBefore(unsold, today);
	lines[2] = "pickaxe ladder position: " + count(unsold) + " unsold at cost " + (unsoldPaidCost + unsoldAssumedCost)
		+ (unsoldGem > 0 ? " (" + unsoldPaid + " paid, " + unsoldGem + " gem-crafted forgone " + unsoldGemForgone + (unsoldAssumed > 0 ? ", " + unsoldAssumed + " assumed" : "") + ")"
			: (unsoldAssumed > 0 ? " (" + unsoldAssumed + " assumed exposure " + unsoldAssumedCost + ")" : ""))
		+ "; float used " + paidFloat + " of " + floatCap
		+ (stopWhy != "" ? "; STOPPED today: " + stopWhy : "")
		+ (gemPending != "" ? "; PENDING quarantine open" : "");
	return lines;
}

string [int] smmDCPPnlLinesFrom(string mode, string boughtToday, string coupons, string sold, string lots, int today, int floatCap, string stopWhy) {
	return smmDCPPnlLinesFrom(mode, boughtToday, coupons, sold, lots, today, floatCap, stopWhy, "off", "", "");
}

string [int] smmDCPPnlLines() {
	return smmDCPPnlLinesFrom(smmDCPMode(), smmDGet(kSmmPXBoughtKey), smmDGet(kSmmDCPCouponsKey), smmDGet(kSmmDCPSoldKey), smmDGet(kSmmPXLotsKey),
		smmDTestMode ? smmDCPIo("today").to_int() : smmGameDate().to_int(), max(0, smmDSettingInt("crimboPickaxeFloat")), smmDGet(kSmmDCPStopKey),
		smmDCPGemMode(), smmDGet(kSmmPXGemMadeKey), smmDGet(kSmmPXGemPendingKey));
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

// smmdaily decisions: read-only Gem-to-pickaxe section (stored state only; zero requests/writes).
string [int] smmDCPGemDecisionLines() {
	string [int] lines;
	string gemMode = smmDCPGemMode();
	string ladderMode = smmDCPMode();
	SmmPXGemGate gate = smmPXGemGateFrom(ladderMode, gemMode, smmDGet(kSmmPXLotsKey));
	lines[count(lines)] = "smm.daily.crimboGemPickaxe = " + gemMode + " (ladder " + ladderMode + "; canCraft " + (gate.canCraft ? "yes" : "no")
		+ "); shared limit 1/day, fresh history and quotes required; configured maxPerDay " + max(0, smmDSettingInt("crimboGemPickaxeMaxPerDay"))
		+ ", maxStock " + max(0, smmDSettingInt("crimboGemPickaxeMaxStock"));
	SmmPXGemMade made = smmPXParseGemMadeFrom(smmDGet(kSmmPXGemMadeKey));
	string pending = smmDGet(kSmmPXGemPendingKey);
	string stopWhy = smmDGet(kSmmPXGemStopKey);
	lines[count(lines)] = "crafted today: " + (made.valid ? made.total.to_string() + " (" + smmDGet(kSmmPXGemMadeKey) + ")" : "MALFORMED (" + smmDGet(kSmmPXGemMadeKey) + ")")
		+ "; pending quarantine: " + (pending == "" ? "none" : "OPEN (" + smmPXGemPendingGemFrom(pending) + ")")
		+ "; stopped today: " + (stopWhy == "" ? "no" : stopWhy);
	string report = smmDGet(kSmmPXGemReportKey);
	lines[count(lines)] = "last gem-pickaxe run today: " + (report == "" ? "none" : report);
	return lines;
}
