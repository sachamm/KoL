// The pickaxe ladder at Uncle P's Antiques (Crimbo 2026 plan v5 3.1, decision
// D1, issue #473): its pure parts, its ledger, and whole ladder runs against a
// stand-in for the game (smmDCPTestIo), so nothing here sends a request.
//
// THE UNCLE P PAGE BELOW IS RECONSTRUCTED, NOT SAVED. No copy of
// shop.php?whichshop=unclep has been saved from this account. The rows follow
// KoLmafia's own shop-row parser (ShopRow.java in r29555: one <tr rel="item">
// a row, the name in <b>, the Meat price in the next <b>, the Buy button's
// rel naming whichrow=N) and its data (npcstores.txt and shoprows.txt: row 1761
// Crimbonium pickaxe 1,000,000 Meat, row 507 'Villa' document 100,000,000
// Meat). Before smm.daily.crimboPickaxeResale is set to act, save the page as
// the game sends it (game day start, no pickaxe bought yet) and replace
// unclepPage() with it.
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

string unclepRow(int itemId, int descId, string image, string name, string price, int row) {
	return "<tr rel=\"" + itemId + "\"><td valign=center></td><td><img src=\"https://d2uyhvukfffg5a.cloudfront.net/itemimages/" + image
		+ "\" class=\"hand pop\" rel=\"desc_item.php?whichitem=" + descId + "\" onClick='javascript:descitem(" + descId + ")'></td>"
		+ "<td valign=center><a onClick='javascript:descitem(" + descId + ")'><b>" + name + "</b>&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;</a></td>"
		+ "<td><img src=\"https://d2uyhvukfffg5a.cloudfront.net/itemimages/meat.gif\" width=30 height=30 onClick='javascript:alert(\"Meat\");' alt=\"Meat\" title=\"Meat\"></td>"
		+ "<td><b>" + price + "</b>&nbsp;&nbsp;</td><td></td><td>&nbsp;&nbsp;</td><td></td><td>&nbsp;&nbsp;</td>"
		+ "<td valign=center><input class=\"button doit multibuy \"  type=button rel='shop.php?whichshop=unclep&action=buyitem&quantity=1&whichrow=" + row
		+ "&pwd=0123456789abcdef0123456789abcdef' value='Buy'></td></tr>";
}

// RECONSTRUCTED (see the top of this file): Uncle P's page with the pickaxe and
// 'Villa' document prices given, as shown (after store discounts).
string unclepPageWith(string pickaxeRow, string villaPrice) {
	return "<html><head><title>Uncle P's Antiques</title></head><body><centeR><table width=95% cellspacing=0 cellpadding=0>"
		+ "<tr><td style=\"color: white;\" align=center bgcolor=blue><b>Uncle P's Antiques</b></td></tr><tr><td style=\"padding: 5px; border: 1px solid blue;\">"
		+ "<center><table><tr><td>Welcome to my shop! Everything in here is genuine. Genuinely old.</td></tr></table>"
		+ "<table class=\"shop\">"
		+ unclepRow(5045, 389263489, "tophat.gif", "fancy tophat", "900,000", 506)
		+ unclepRow(783, 1261246, "guildapp.gif", "'Villa' document", villaPrice, 507)
		+ pickaxeRow
		+ unclepRow(9012, 221372718, "accordion.gif", "antique accordion", "2,250", 908)
		+ "</table></center></td></tr></table></centeR></body></html>";
}
string unclepPage(int price, int villa) {
	return unclepPageWith(unclepRow(12415, 202606721, "hellpick.gif", "Crimbonium pickaxe", to_string(price, "%,d"), 1761), to_string(villa, "%,d"));
}

// The eight Uncle P purchases of 17 Dec 2026, as KoLmafia wrote them in that
// day's session log (a by-hand session; nothing personal in these lines). The
// "buy" lines carry the price KoLmafia expected and a wrong quantity; "You
// spent" is what the game charged.
string dec17Log() {
	return "\nequip pants designer sweatpants\nPreference lastAdventureTrail changed from Belowdecks to South of the Border\n"
		+ "\nbuy 10 Crimbonium pickaxes for 900000 each from Uncle P's Antiques\nYou spent 900,000 Meat\nYou acquire an item: Crimbonium pickaxe\nPreference _concoctionDatabaseRefreshes changed from 364 to 365\n"
		+ "\nbackoffice.php?pwd&ajax=1&action=prices&iid=12415\nAdding 1 Crimbonium pickaxe to store from inventory for 2,500,000 Meat with no limit\n"
		+ "\nbuy 10 Crimbonium pickaxes for 900000 each from Uncle P's Antiques\nYou spent 990,000 Meat\nYou acquire an item: Crimbonium pickaxe\nPreference _concoctionDatabaseRefreshes changed from 366 to 367\n"
		+ "\nbuy 1 Crimbonium pickaxe for 900000 each from Uncle P's Antiques\nYou spent 1,080,000 Meat\nYou acquire an item: Crimbonium pickaxe\nPreference _concoctionDatabaseRefreshes changed from 367 to 368\n"
		+ "\nbuy 1 Crimbonium pickaxe for 900000 each from Uncle P's Antiques\nYou spent 1,170,000 Meat\nYou acquire an item: Crimbonium pickaxe\nPreference _concoctionDatabaseRefreshes changed from 368 to 369\n"
		+ "\nbuy 1 Crimbonium pickaxe for 900000 each from Uncle P's Antiques\nYou spent 1,260,000 Meat\nYou acquire an item: Crimbonium pickaxe\nPreference _concoctionDatabaseRefreshes changed from 369 to 370\n"
		+ "\nbuy 1 Crimbonium pickaxe for 900000 each from Uncle P's Antiques\nYou spent 1,350,000 Meat\nYou acquire an item: Crimbonium pickaxe\nPreference _concoctionDatabaseRefreshes changed from 370 to 371\n"
		+ "\nbuy 1 Crimbonium pickaxe for 900000 each from Uncle P's Antiques\nYou spent 1,440,000 Meat\nYou acquire an item: Crimbonium pickaxe\nPreference _concoctionDatabaseRefreshes changed from 371 to 372\n"
		+ "\nbuy 1 Crimbonium pickaxe for 900000 each from Uncle P's Antiques\nYou spent 1,530,000 Meat\nYou acquire an item: Crimbonium pickaxe\nPreference _concoctionDatabaseRefreshes changed from 372 to 373\n"
		+ "\nbackoffice.php?pwd&ajax=1&action=prices&iid=12415\nAdding 7 Crimbonium pickaxe to store from inventory for 2,499,900 Meat with no limit\n";
}

string pricegunJson(string spec) {
	buffer h;
	foreach i, part in split_string(spec, ",") {
		string d = part.substring(0, part.index_of("="));
		string price = part.substring(part.index_of("=") + 1);
		if (length(h) > 0) h.append(",");
		h.append("{\"itemId\":12415,\"date\":\"" + d + "T00:00:00.000Z\",\"volume\":12000,\"price\":{\"__decimal__\":\"" + price + "\"}}");
	}
	return "{\"value\":{\"__decimal__\":\"1880000\"},\"sales\":[],\"history\":[" + h.to_string() + "]}";
}

// The live search of 24 Dec 2026 (issue #576, r29557): the first row is Uncle
// P's own offer, 2^24 - 1 copies at 950,000, not a player's shop.
string dec24Search() {
	return "Searching for \"Crimbonium pickaxe\"...\nSearch complete.\n"
		+ "  16,777,215 @ 950,000 meat\n  16 @ 1,600,000 meat\n  4 @ 1,650,000 meat\n  96 @ 1,700,000 meat\n";
}

// ---------------------------------------------------------------------------
// The stand-in for the game: Uncle P's ladder, Meat, inventory, the shop and
// the mall, with every call recorded.

int fxToday = 20261228;
int fxMeat;
int fxHave;
int fxInShop;
int fxShopPrice;
int fxRung;         // pickaxes bought today, by the game's count
int fxVilla;        // the 'Villa' document price shown without Black Day
boolean fxBlackDay;
int fxMall;         // what players ask, beside Uncle P's own offer
string fxSearch;    // the whole mall search instead, when set
int fxCached;
int fxDayAverage;
string fxPricegun;
int fxCouponPrice;
int fxCouponHave;
int fxReserve;
int fxOvercharge;   // added to the price of purchase number fxOverchargeAt (1-based)
int fxOverchargeAt;
int fxBuys;
int fxSaleDuringBuy;   // Meat a sale in our own shop brings in during purchase number fxSaleDuringBuyAt (1-based)
int fxSaleDuringBuyAt;
int fxSaleDuringCoupon; // Meat a sale in our own shop brings in during every coupon purchase tried
int fxCouponOvercharge; // added to the price of every coupon bought
int fxCouponPriceAtBuy; // the cheapest coupon once the purchase is sent, when not fxCouponPrice (0 = the same)
boolean fxSkipCouponLog; // the session log gets no line for a coupon bought
string fxBuyHtml;      // the answer to a purchase instead of the usual one, when set
string fxBuyLog;       // what KoLmafia would write in the session log for the purchases made
boolean fxBrokenPage;
boolean fxInertCoupon; // a coupon that is used but takes nothing off
boolean fxForceDisabled; // the Buy button disabled whatever the Meat on hand
boolean fxRefreshFails;  // refresh_shop() fails
string fxPants;
string fxDiscountPants;
boolean fxGapSuperpower;
boolean fxEquipFails;
boolean fxRestoreFails;
string fxSessionLog;
string fxShopLog;
string [int] fxCalls;

// The game's answer to a purchase, as KoLmafia's own test page
// test_firework_shop_hat_purchase.html has it ("You spent 475 Meat.").
string boughtHtml(string spent) {
	return "<center><table><tr><td>You acquire an item: <b>Crimbonium pickaxe</b></td></tr></table></center>"
		+ "<table><tr><td><img src=\"https://d2uyhvukfffg5a.cloudfront.net/itemimages/meat.gif\" height=30 width=30 alt=\"Meat\"></td><td valign=center>You spent " + spent + " Meat.</td></tr></table>";
}

int fxVillaNow() { return fxBlackDay ? fxVilla - 10000000 : fxVilla; }
int fxPriceNow() { return smmDCPPriceAt(1000000 + 100000 * fxRung, fxVillaNow()); }

string fxIo(string op, string arg) {
	fxCalls[count(fxCalls)] = op + (arg != "" ? " " + arg : "");
	switch (op) {
		case "today": return fxToday.to_string();
		case "refreshshop": return (!fxRefreshFails).to_string();
		case "shop": {
			if (fxBrokenPage) return "<html>The shop is closed.</html>";
			string html = unclepPage(fxPriceNow(), fxVillaNow());
			// the game greys the Buy button of a row the Meat on hand cannot pay for
			if (fxForceDisabled || fxMeat < fxPriceNow()) html = html.replace_string("type=button rel='shop.php?whichshop=unclep&action=buyitem&quantity=1&whichrow=1761", "type=button disabled rel='shop.php?whichshop=unclep&action=buyitem&quantity=1&whichrow=1761");
			return html;
		}
		case "buy": {
			fxBuys += 1;
			int price = fxPriceNow() + (fxBuys == fxOverchargeAt ? fxOvercharge : 0);
			if (fxMeat < price) return "You can't afford that.";
			fxMeat -= price;
			fxHave += 1;
			fxRung += 1;
			fxBlackDay = false;
			if (fxBuys == fxSaleDuringBuyAt) fxMeat += fxSaleDuringBuy;
			fxBuyLog += "\nbuy 1 Crimbonium pickaxe for 900000 each from Uncle P's Antiques\nYou spent " + to_string(price, "%,d") + " Meat\nYou acquire an item: Crimbonium pickaxe\n";
			if (fxBuyHtml != "") return fxBuyHtml;
			return boughtHtml(to_string(price, "%,d"));
		}
		case "meat": return fxMeat.to_string();
		case "have": return fxHave.to_string();
		case "inshop": return fxInShop.to_string();
		case "shoplimit": return "0";
		case "shopprice": return fxShopPrice.to_string();
		case "mallcached": return fxCached.to_string();
		case "mallsearch": return fxSearch != "" ? fxSearch : "  16,777,215 @ 900,000 meat\n  20 @ " + to_string(fxMall, "%,d") + " meat\n";
		case "pricegun": return fxPricegun;
		case "dayaverage": return fxDayAverage.to_string();
		case "shoplog": return fxShopLog;
		case "sessionlog": return fxSessionLog;
		case "blackday": return fxBlackDay.to_string();
		case "couponprice": return fxCouponPrice.to_string();
		case "couponhave": return fxCouponHave.to_string();
		case "couponbuy": {
			fxMeat += fxSaleDuringCoupon;
			fxSessionLog += "mallsearch \"post-holiday sale coupon\"\n";
			int listed = fxCouponPriceAtBuy > 0 ? fxCouponPriceAtBuy : fxCouponPrice;
			if (listed > arg.to_int()) return "0";
			int price = listed + fxCouponOvercharge;
			fxMeat -= price;
			fxCouponHave += 1;
			if (!fxSkipCouponLog) fxSessionLog += "\nbuy 1 post-holiday sale coupon for " + price + " each from shop #1546607 on " + fxToday + "\nPreference _concoctionDatabaseRefreshes changed from 1270 to 1271\n";
			return "1";
		}
		case "couponuse":
			if (fxCouponHave <= 0) return "false";
			fxCouponHave -= 1;
			fxBlackDay = !fxInertCoupon;
			return "true";
		case "logmark": fxSessionLog += " > smmDaily pickaxe " + arg + "\n"; return "true";
		case "list": {
			string [int] parts = split_string(arg, ":");
			int n = parts[0].to_int();
			if (n > fxHave) return "false";
			fxHave -= n;
			fxInShop += n;
			fxShopPrice = parts[1].to_int();
			return "true";
		}
		case "reprice": fxShopPrice = arg.to_int(); return "true";
		case "unmanage": return "true";
		case "meatreserve": return fxReserve.to_string();
		case "pants": return fxPants;
		case "discountpants": return smmDCPChooseDiscountPants(fxPants, fxGapSuperpower,
			fxDiscountPants == "designer sweatpants",
			fxDiscountPants == "replica designer sweatpants",
			fxDiscountPants == "Travoltan trousers");
		case "equippants": {
			boolean toDiscount = smmDCPIsDiscountPants(arg);
			boolean fromDiscount = smmDCPIsDiscountPants(fxPants);
			if (toDiscount && fxEquipFails) return "false";
			if (!toDiscount && fromDiscount && fxRestoreFails) return "false";
			if (!fromDiscount && toDiscount) fxVilla -= kSmmDCPPantsVilla;
			else if (fromDiscount && !toDiscount) fxVilla += kSmmDCPPantsVilla;
			fxPants = arg;
			return "true";
		}
	}
	abort("fxIo: unknown operation " + op);
	return "";
}

// A new game day at Uncle P's with a 10% store discount, the mall at 1.9M,
// Pricegun's day average 1.85M (so the buy test's limit is 0.87 x 1.85M =
// 1,609,500) and a flat week before.
void fxNewDay(string mode) {
	clear(smmDTestProps);
	clear(fxCalls);
	clear(smmDCPTestNotes);
	smmDTestProps["smm.daily.crimboPickaxeResale"] = mode;
	smmDTestProps["smm.daily.crimboEventEnd"] = "20270109";
	fxMeat = 50000000;
	fxHave = 0;
	fxInShop = 0;
	fxShopPrice = 0;
	fxRung = 0;
	fxVilla = 90000000;
	fxBlackDay = false;
	fxMall = 1900000;
	fxSearch = "";
	fxCached = 1950000;
	fxDayAverage = 1850000;
	fxPricegun = pricegunJson("2026-12-24=1880000.0,2026-12-25=1870000.0,2026-12-26=1860000.0,2026-12-27=1870000.0");
	fxCouponPrice = 60000; // not under 50,000: no coupons unless a test lowers it
	fxCouponHave = 0;
	fxReserve = 1000000;
	fxOvercharge = 0;
	fxOverchargeAt = 0;
	fxBuys = 0;
	fxSaleDuringBuy = 0;
	fxSaleDuringBuyAt = 0;
	fxSaleDuringCoupon = 0;
	fxCouponOvercharge = 0;
	fxCouponPriceAtBuy = 0;
	fxSkipCouponLog = false;
	fxBuyHtml = "";
	fxBuyLog = "";
	fxBrokenPage = false;
	fxInertCoupon = false;
	fxForceDisabled = false;
	fxRefreshFails = false;
	fxPants = "cargo cultist shorts";
	fxDiscountPants = "";
	fxGapSuperpower = false;
	fxEquipFails = false;
	fxRestoreFails = false;
	fxSessionLog = "";
	fxShopLog = "";
}

// close.spend's write-back, on what the ladder left and the session log given.
void fxClose(string log) {
	SmmPXClose close = smmPXCloseFrom("act", smmDGet(kSmmPXLotsKey), smmDGet(kSmmPXBoughtKey), smmPXLogCosts(log), fxInShop, fxHave,
		smmDGet(kSmmPXHeldKey).to_int(), fxToday, smmDGet(kSmmPXCarriedSoldKey).to_int());
	if (!close.write) return;
	smmDSet(kSmmPXLotsKey, close.lots);
	smmDSet(kSmmPXHeldKey, close.held.to_string());
	smmDSet(kSmmPXBoughtKey, close.bought);
	if (close.carriedSold > 0) smmDSet(kSmmPXCarriedSoldKey, close.carriedSold.to_string());
}

boolean fxCalled(string op) {
	foreach i, c in fxCalls if (c == op || c.starts_with(op + " ")) return true;
	return false;
}
boolean fxNoted(string part) {
	foreach i, n in smmDCPTestNotes if (n.contains_text(part)) return true;
	return false;
}

// ---------------------------------------------------------------------------
// PR 4b: Gem-pickaxe runner, unified listing, close sync, pending quarantine, P&L

string [int] fxGemCalls;
string fxGemShopHtml;
boolean fxGemRefreshOk;
boolean fxGemGainStock;
int fxGemHavePick;
int [string] fxGemHave;
int [string] fxGemSpare;
int fxGemMeat;
int fxGemInShop;
int fxGemShopPrice;
int fxGemShopLimit;
string fxGemMallSearch;
int fxGemWeekVol;
string fxGemWeekVolStr;
int [string] fxGemMuseumNeed;
int fxGemBuyPickDelta;
int fxGemBuyGemDelta;
int fxGemBuyMeatDelta;
string fxGemBuyLastRow;
string fxGemLog;
string fxGemBuyResponse;
string fxGemSecondPage;
int fxGemUpdatedAsk;
boolean fxGemDropQuote;
int fxGemBuyShopDelta;
int fxGemPageCount;
int fxGemBuys;

string fxGemShopRowHtml(int rowId, string gemName, string descId, string cost, boolean disabled) {
	return "<tr><td><a onClick=\"descitem('99912415')\"><b>Crimbonium pickaxe</b></a></td>"
		+ "<td><img onClick=\"descitem('" + descId + "')\" alt=\"" + gemName + "\"><b>" + cost + "</b></td>"
		+ "<td><input type=button " + (disabled ? "disabled " : "") + "rel='shop.php?whichshop=crimbo26&action=buyitem&quantity=1&whichrow=" + rowId + "' value='Buy'></td></tr>";
}

string fxAllGemShopHtml() {
	return "<table>"
		+ fxGemShopRowHtml(1794, "Hell sapphire", "101", "1,000", false)
		+ fxGemShopRowHtml(1795, "Hell emerald", "102", "1,000", false)
		+ fxGemShopRowHtml(1796, "Hell ruby", "103", "1,000", false)
		+ fxGemShopRowHtml(1797, "Hell hematite", "104", "1,000", false)
		+ fxGemShopRowHtml(1798, "Hell amethyst", "105", "1,000", false)
		+ "</table>";
}

string fxGemIo(string op, string arg) {
	fxGemCalls[count(fxGemCalls)] = op + (arg != "" ? " " + arg : "");
	switch (op) {
		case "today": return smmDCCTodayNow();
		case "epoch": return smmDTestEpoch;
		case "session": return fxGemLog;
		case "player": return "Player";
		case "refreshshop": return "true";
		case "checkask": {
			if (fxGemDropQuote) fxGemMallSearch = "  10 @ 1,600,000 meat\n";
			if (fxGemUpdatedAsk >= 0) return fxGemUpdatedAsk.to_string();
			switch (arg) {
				case "Hell amethyst": return "660";
				case "Hell emerald": return "849";
				case "Hell hematite": return "870";
				case "Hell sapphire": return "872";
				case "Hell ruby": return "900";
			}
			return "0";
		}
		case "shop": {
			fxGemPageCount += 1;
			return fxGemPageCount > 1 && fxGemSecondPage != "" ? fxGemSecondPage : fxGemShopHtml;
		}
		case "buy": {
			fxGemBuys += 1;
			fxGemInShop += fxGemBuyShopDelta;
			fxGemBuyLastRow = arg;
			fxGemHavePick += fxGemBuyPickDelta;
			if (arg == "1794") { fxGemHave["Hell sapphire"] += fxGemBuyGemDelta; fxGemSpare["Hell sapphire"] += fxGemBuyGemDelta; }
			else if (arg == "1795") { fxGemHave["Hell emerald"] += fxGemBuyGemDelta; fxGemSpare["Hell emerald"] += fxGemBuyGemDelta; }
			else if (arg == "1796") { fxGemHave["Hell ruby"] += fxGemBuyGemDelta; fxGemSpare["Hell ruby"] += fxGemBuyGemDelta; }
			else if (arg == "1797") { fxGemHave["Hell hematite"] += fxGemBuyGemDelta; fxGemSpare["Hell hematite"] += fxGemBuyGemDelta; }
			else if (arg == "1798") { fxGemHave["Hell amethyst"] += fxGemBuyGemDelta; fxGemSpare["Hell amethyst"] += fxGemBuyGemDelta; }
			fxGemMeat += fxGemBuyMeatDelta;
			return fxGemBuyResponse;
		}
		case "refreshinv":
			if (fxGemGainStock) fxGemHavePick += 1;
			return (fxGemBuys == 0 || fxGemRefreshOk).to_string();
		case "havepickaxe": return fxGemHavePick.to_string();
		case "havegem": return fxGemHave[arg].to_string();
		case "sparegem": return fxGemSpare[arg].to_string();
		case "gemdescid": {
			switch (arg) {
				case "Hell sapphire": return "101";
				case "Hell emerald": return "102";
				case "Hell ruby": return "103";
				case "Hell hematite": return "104";
				case "Hell amethyst": return "105";
			}
			return "";
		}
		case "meat": return fxGemMeat.to_string();
		case "inshop": return fxGemInShop.to_string();
		case "shoplimit": return fxGemShopLimit.to_string();
		case "shopprice": return fxGemShopPrice.to_string();
		case "mallsearch": return fxGemMallSearch;
		case "weekvol": return fxGemWeekVolStr != "" ? fxGemWeekVolStr : fxGemWeekVol.to_string();
		case "museumgems": return fxGemMuseumNeed[arg].to_string();
		case "savepage": return "true";
	}
	abort("fxGemIo: unknown op " + op);
	return "";
}

boolean fxGemCalled(string prefix) {
	foreach i, c in fxGemCalls if (c == prefix || c.starts_with(prefix + " ")) return true;
	return false;
}

SmmDCStoreSnapshot fxGemSnap(boolean refreshed, boolean parkAme) {
	SmmDCStoreSnapshot snap;
	snap.ready = true;
	snap.shopRefreshed = refreshed;
	snap.today = smmDCCTodayNow().to_int();
	snap.pickaxeTrend = smmPXTrendFrom(pricegunJson("2026-12-24=1650000.0,2026-12-25=1640000.0,2026-12-26=1620000.0,2026-12-27=1610000.0"), 20261228);
	snap.pickaxeDayAvg = snap.pickaxeTrend.yesterday;
	snap.pickaxePrevDayAvg = snap.pickaxeTrend.prevDay;
	int [string] askPrices = {"Hell amethyst": 660, "Hell emerald": 849, "Hell hematite": 870, "Hell sapphire": 872, "Hell ruby": 1280};
	foreach gemName, ap in askPrices {
		item g = smmDCItem(gemName);
		if (g == $item[none]) continue;
		SmmDCGemAsk ga;
		ga.ask = parkAme && gemName == "Hell amethyst" ? 0 : ap;
		ga.parked = parkAme && gemName == "Hell amethyst";
		snap.gemAsks[g] = ga;
		snap.gemYesterdayAvg[g] = ap;
	}
	return snap;
}

void fxGemReset(string ladderMode, string gemMode) {
	fxNewDay(ladderMode);
	clear(fxGemCalls);
	smmDTestProps["smm.daily.crimboGemPickaxe"] = gemMode;
	smmDTestProps["smm.daily.crimboGemPickaxeMaxPerDay"] = "2";
	smmDTestProps["smm.daily.crimboGemPickaxeMaxStock"] = "10";
	smmDTestProps["smm.daily.crimboEventEnd"] = "20270109";
	fxGemShopHtml = fxAllGemShopHtml();
	fxGemRefreshOk = true; fxGemGainStock = false;
	fxGemHavePick = 0;
	clear(fxGemHave); clear(fxGemSpare);
	fxGemHave["Hell amethyst"] = 1500;
	fxGemSpare["Hell amethyst"] = 1500;
	fxGemHave["Hell emerald"] = 1500;
	fxGemSpare["Hell emerald"] = 1500;
	fxGemMeat = 1000000;
	fxGemInShop = 0;
	fxGemShopPrice = 0;
	fxGemShopLimit = 0;
	fxGemMallSearch = "  16,777,215 @ 900,000 meat\n  10 @ 1,610,000 meat\n";
	fxGemWeekVol = 40;
	fxGemWeekVolStr = "";
	clear(fxGemMuseumNeed);
	fxGemBuyPickDelta = 1;
	fxGemBuyGemDelta = -1000;
	fxGemBuyMeatDelta = 0;
	fxGemBuyLastRow = "";
	// The closing phase reads the core epoch independently of gem shop I/O.
	smmDTestEpoch = "20261228:1:1";
	fxGemLog = "\nInitializing session for Player...\nPreference lastCounterDay changed from 1 to 1798515000\n";
	smmDTestProps["lastCounterDay"] = "1798515000";
	fxGemBuyResponse = "You acquire an item: Crimbonium pickaxe";
	fxGemUpdatedAsk = -1;
	fxGemSecondPage = "";
	fxGemBuyShopDelta = 0;
	fxGemPageCount = 0;
	fxGemBuys = 0;
}

void testGemPickaxePR4b() {
	string oldEpoch = smmDTestEpoch;
	smmDCPGemTestIo = "fxGemIo";
	try {
		SmmPXCompeteRow [int] noCompete;

		// 1. off mode: zero gem-pickaxe requests, zero shop HTML fetches
		fxGemReset("act", "off");
		SmmDCPGemRun gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(gr.ended == "off" && count(fxGemCalls) == 0 && gr.crafted == 0, "off mode makes zero gem-pickaxe requests: " + count(fxGemCalls));

		// 2. report mode: verifies rows, plans, crafts 0, writes 0 make-target prefs
		fxGemReset("act", "report");
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(gr.planned == 1 && gr.conditional.totalPickaxes == 2 && gr.plan.rawRemainder["Hell emerald"] == 1500
			&& gr.crafted == 0 && !fxGemCalled("buy") && smmDGet(kSmmPXGemMadeKey) == "" && smmDGet(kSmmPXGemUsedKey) == "",
			"report separates the second color without reserving it, buying or changing counters");
		check(smmDGet(kSmmPXGemReportKey).contains_text("ROW1798(amethyst)=ok"), "report records verified ROW1798: " + smmDGet(kSmmPXGemReportKey));

		// 3. One shared slot, one held lot, then one listed lot.
		fxGemReset("act", "act");
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(gr.crafted == 1 && fxGemBuys == 1 && !gr.haltedPending && smmDGet(kSmmPXGemPendingKey) == "", "act mode crafts once and clears pending: " + gr.ended);
		check(smmDGet(kSmmPXLotsKey) == "20261228:0:g:h:amethyst:660000",
			"gem lots recorded as g:h with forgone basis: " + smmDGet(kSmmPXLotsKey));
		check(smmDGet(kSmmPXHeldKey) == "1" && smmDGet(kSmmDCPUnlistedKey) == "1"
			&& smmDGet(kSmmPXGemMadeKey) == "1|sapphire:0,emerald:0,ruby:0,hematite:0,amethyst:1",
			"held, unlisted, and canonical made counter updated: " + smmDGet(kSmmPXGemMadeKey));
		// Unified listing via smmDCPListManagedPickaxes (with self-undercut guard: shopPrice == mall, ask == mall - 1 -> lists at mall)
		fxHave = 1; fxInShop = 1; fxShopPrice = 1610000;
		int listed = smmDCPListManagedPickaxes("crimbo.store.lab", false, 1609999, 1610000);
		check(listed == 1 && fxShopPrice == 1610000 && smmDGet(kSmmPXHeldKey) == "0" && smmDGet(kSmmDCPUnlistedKey) == "",
			"unified listing lists 1 at 1610000 (self-undercut guard) and clears held/unlisted: " + listed + "@" + fxShopPrice);
		check(smmDGet(kSmmPXLotsKey) == "20261228:0:g:l:amethyst:660000",
			"listed gem lots transitioned to g:l: " + smmDGet(kSmmPXLotsKey));

		// Dec 27 duplicate. The close pass has 1,686 left and an independently
		// profitable second color. Neither is permission for another request.
		fxGemReset("act", "act");
		clear(fxGemHave); clear(fxGemSpare);
		fxGemHave["Hell sapphire"] = 2686; fxGemSpare["Hell sapphire"] = 2686;
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(gr.crafted == 1 && fxGemBuys == 1 && fxGemBuyLastRow == "1794" && fxGemSpare["Hell sapphire"] == 1686,
			"2686 sapphires produce exactly one request and leave 1686: " + gr.ended);
		fxGemHave["Hell emerald"] = 1500; fxGemSpare["Hell emerald"] = 1500;
		smmDTestEpoch = "20261228:2:1";
		remove smmDTestProps[kSmmPXGemMadeKey]; // simulate a lost legacy counter
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), noCompete, true);
		check(gr.crafted == 0 && gr.planned == 0 && fxGemBuys == 1 && gr.conditional.totalPickaxes == 1
			&& gr.conditional.pickaxes["Hell emerald"] == 1 && gr.plan.rawRemainder["Hell sapphire"] == 1686,
			"same-day ascension and close retry cannot repeat sapphire or buy a different color");
		fxGemReset("act", "act");
		fxGemLog += "Trade 1000 Hell rubies for 1 Crimbonium pickaxe\nYou acquire an item: Crimbonium pickaxe\n";
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(fxGemBuys == 0 && smmDGet(kSmmPXGemUsedKey).contains_text("ruby:1") && smmDGet(kSmmPXGemMadeKey) == ""
			&& smmDGet(kSmmPXLotsKey) == "", "manual exchange uses the slot without creating script inventory or profit");
		fxGemReset("act", "act");
		fxGemLog = "";
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), noCompete, true);
		check(fxGemBuys == 0 && gr.planned == 0 && gr.ended.contains_text("incomplete game-day") && gr.conditional.totalPickaxes == 2,
			"incomplete history reports the hypothetical plan without reserving gems");
		fxGemReset("act", "act");
		fxGemSecondPage = "<table></table>";
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), noCompete, true);
		check(fxGemBuys == 0 && gr.plan.rawRemainder["Hell amethyst"] == 1500, "withdrawn row releases reserved gems before submission");
		fxGemReset("act", "act");
		fxGemDropQuote = true;
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), noCompete, true);
		fxGemDropQuote = false;
		check(gr.planned == 1 && fxGemBuys == 0 && gr.ended.contains_text("market inputs"), "changed but profitable pickaxe ask blocks purchase");
		fxGemReset("act", "act");
		fxGemUpdatedAsk = 1600;
		SmmPXCompeteRow [int] resale;
		resale[0].name = "one"; resale[0].gem = "Hell amethyst"; resale[0].gemCost = 1;
		resale[0].netProceeds = 1045; resale[0].maxCopies = 1;
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), resale, true);
		check(gr.plan.rowCopies["one"] == 0 && gr.plan.rawRemainder["Hell amethyst"] == 1500,
			"changed quote also prevents consuming a gem in the stale competing recipe");
		check(fxGemBuys == 0 && gr.ended.contains_text("market inputs"), "stale favorable mark cannot override fresh adverse quote");
		fxGemReset("act", "act");
		smmDTestProps["smm.daily.crimboGemAskMall"] = "false";
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), resale, true);
		check(fxGemBuys == 0 && gr.plan.rowCopies["one"] == 1, "rolling resale survives disabled pickaxe quotes");
		remove smmDTestProps["smm.daily.crimboGemAskMall"];
		fxGemReset("act", "act");
		fxGemInShop = 9; fxGemGainStock = true;
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), noCompete, true);
		check(fxGemBuys == 0 && gr.ended.contains_text("physical pickaxe"), "preflight detects an unrecorded pickaxe");
		fxGemReset("act", "act");
		fxGemInShop = 9; fxGemHavePick = 1;
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), noCompete, true);
		check(fxGemBuys == 0 && gr.planned == 0, "count physical holdings outside the managed lots");
		fxGemReset("act", "act");
		fxGemInShop = 10;
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), noCompete, true);
		check(fxGemBuys == 0 && gr.conditional.totalPickaxes == 0, "stock saturation blocks all plans");
		fxGemReset("act", "act");
		smmDTestProps["smm.daily.crimboEventEnd"] = "20261229";
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), noCompete, true);
		check(fxGemBuys == 0 && gr.conditional.totalPickaxes == 0, "last event day blocks all plans");
		fxGemReset("act", "act");
		smmDTestEpoch = "20270102:1:1";
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(gr.ended == "Crimbo closing phase is active" && gr.crafted == 0 && !fxGemCalled("buy"),
			"Jan 2 fallback closes gem crafting before the configured event end: " + gr.ended);
		fxGemReset("act", "act");
		fxGemBuyResponse = "";
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(gr.haltedPending && smmDGet(kSmmPXGemPendingKey) != "" && gr.crafted == 0, "empty response preserves pending even after inventory changes");
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), noCompete, true);
		check(gr.haltedPending && fxGemBuys == 1, "pending purchase cannot be resubmitted by second store pass");
		fxGemReset("act", "act");
		fxGemBuyResponse = "Gateway Timeout";
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(gr.haltedPending && gr.crafted == 0 && smmDGet(kSmmPXGemPendingKey) != "",
			"timeout with exact item deltas still requires manual reconciliation");
		fxGemReset("act", "act");
		fxGemInShop = 1; fxGemBuyShopDelta = -1;
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(gr.haltedPending && smmDGet(kSmmPXGemPendingKey) != "" && smmDGet(kSmmPXLotsKey) == "",
			"shop sale during craft leaves quarantine and does not attribute the receipt");
		string mismatch = smmDCPSalesMarginTextFrom(1, 1743455, 0, 0, 0, 0, 0, 0, false);
		check(mismatch.contains_text("unattributed") && !mismatch.contains_text("1743455"), "no matched exit means no attributed margin");

		// 4. Fail-closed checks: rowVerified=false, malformed lots, parked gem -> zero buys
		fxGemReset("act", "act");
		fxGemShopHtml = "<table>" + fxGemShopRowHtml(1798, "Hell amethyst", "105", "1,000", true) + "</table>"; // disabled
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), noCompete, true);
		check(gr.crafted == 0 && !fxGemCalled("buy"), "disabled/missing rows produce zero buy requests");

		fxGemReset("act", "act");
		smmDTestProps[kSmmPXLotsKey] = "bad:token:here";
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), noCompete, true);
		check(gr.crafted == 0 && !fxGemCalled("buy") && gr.ended.contains_text("malformed"), "malformed lots fail closed with zero buys: " + gr.ended);

		fxGemReset("act", "act");
		fxGemSpare["Hell emerald"] = 0; // only amethyst has 1500, and amethyst is parked
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, true), noCompete, true);
		check(gr.crafted == 0 && !fxGemCalled("buy"), "parked gem quote yields zero buy requests");

		// 5. refreshinv=false -> leaves pending set, halts, alerts without $dailyFailures words
		fxGemReset("act", "act");
		fxGemRefreshOk = false;
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(gr.haltedPending && smmDGet(kSmmPXGemPendingKey) != "" && smmDGet(kSmmPXGemStopKey) != ""
			&& fxNoted("ALERT: inventory refresh incomplete after row 1798 craft; reconcile smm.crimbo.gemPickaxePending"),
			"refreshinv=false leaves pending open, sets stop, and alerts cleanly");
		// While pending is open, smmDCPLadder pauses buys/repricing/listing with one daily alert
		SmmDCPRun lr = smmDCPLadder("act");
		check(lr.bought == 0 && lr.ended.contains_text("pending gem-pickaxe craft open"), "ladder pauses while gem pending quarantine is open: " + lr.ended);

		// 6. Confirmed no-op (+0 pick, +0 gem) -> clears pending, sets stop, alerts
		fxGemReset("act", "act");
		fxGemBuyPickDelta = 0; fxGemBuyGemDelta = 0;
		fxGemBuyResponse = "You already bought one today.";
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(gr.stoppedNoop && !gr.haltedPending && smmDGet(kSmmPXGemPendingKey) == ""
			&& fxNoted("ALERT: row 1798 returned no pickaxe (confirmed no-op); crafting stopped for today"),
			"confirmed no-op clears pending and stops crafting for today");
		gr = smmDCPGemPickaxeRun("crimbo.shop.close", "", fxGemSnap(true, false), noCompete, true);
		check(fxGemBuys == 1 && gr.ended.contains_text("stopped for the day"), "no-op prevents trying another color at close");
		fxGemReset("act", "act");
		fxGemBuyPickDelta = 0; fxGemBuyGemDelta = 0;
		fxGemBuyResponse = "Gateway Timeout";
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(gr.haltedPending && !gr.stoppedNoop && smmDGet(kSmmPXGemPendingKey) != "", "a timeout with no observed deltas is not a confirmed refusal");

		// 7. Unexpected delta (+2 pick, -1000 gem) -> leaves pending set, alerts
		fxGemReset("act", "act");
		fxGemBuyPickDelta = 2; fxGemBuyGemDelta = -1000;
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(gr.haltedPending && smmDGet(kSmmPXGemPendingKey) != ""
			&& fxNoted("ALERT: unexpected delta on row 1798 (pick +2, gem -1000, meat +0); reconcile smm.crimbo.gemPickaxePending"),
			"unexpected +2 pickaxe delta quarantines pending and alerts");

		// 8. Pending quarantine across smmDCSpareGemsAboveReserve, smmDCAdditionalRubiesNeededNow, smmMuseumPolicy
		smmDTestProps[kSmmPXGemPendingKey] = smmPXGemPendingFormat("20261228:1:1", 1796, "Hell ruby", "ruby", 1280000, 0, 1000, 500000, "", 0, 0, "");
		item ruby = smmDCItem("Hell ruby");
		if (ruby != $item[none]) {
			check(smmDCSpareGemsAboveReserve(ruby) == 0, "pending Hell ruby returns 0 spare gems");
			check(smmDCAdditionalRubiesNeededNow(ruby) == 1000000, "pending Hell ruby returns 1000000 sentinel from smmDCAdditionalRubiesNeededNow");
		}
		smmMuseumTestMode = true;
		try {
			item px = smmDCItem("Crimbonium pickaxe");
			if (px != $item[none]) {
				smmMuseumKeeps[px] = 3;
				smmMuseumTestHeld[px] = 5;
				smmMuseumTestSettings[kSmmPXHeldKey] = "2";
				smmMuseumTestSettings[kSmmPXGemPendingKey] = "";
				check(smmMuseumMinInventoryFloor(px) == 2 && smmMuseumDepositKeep(px) == 5,
					"12415 deposit keep is additive (3 + 2 = 5): floor=" + smmMuseumMinInventoryFloor(px) + " keep=" + smmMuseumDepositKeep(px));
				smmMuseumTestSettings[kSmmPXGemPendingKey] = smmDTestProps[kSmmPXGemPendingKey];
				check(smmMuseumMinInventoryFloor(px) == 5, "pending quarantine floors full held 12415 amount");
				if (ruby != $item[none]) {
					smmMuseumTestHeld[ruby] = 1200;
					check(smmMuseumMinInventoryFloor(ruby) == 1200 && smmMuseumStock(ruby) == 0, "pending quarantine floors full held pending gem amount");
				}
				remove smmMuseumKeeps[px];
			}
		} finally {
			clear(smmMuseumTestSettings); clear(smmMuseumTestHeld);
			smmMuseumTestMode = false;
		}
		smmDTestProps[kSmmPXGemPendingKey] = "";

		// 9. Two-day close sync + failed shop-log + absent watermark + listed-only while pending
		int [int] noCosts;
		string [int] day1Log = {0: "1: 12/28/26 23:50:00 Buyer bought 1 (Crimbonium pickaxe) for 1,600,000 Meat."};
		SmmSpendPXCloseSync sync1 = smmSpendPickaxeCloseSyncFrom("act", "", "20261228:0:g:l:amethyst:660000", "", noCosts,
			0, 0, 0, 0, 20261228, 0, "", "0:0", 0, day1Log);
		check(sync1.write && sync1.lots == "" && sync1.sold == "1:1600000:1:0:0:1:660000:0:0" && sync1.saleSeen == "261228235000:1" && sync1.lastSale == 1600000,
			"Day 1 close sync folds gem sale into 9-field sold key and advances watermark: " + sync1.sold + " / " + sync1.saleSeen);
		// Day 2 with same log: 0 duplicate sales
		SmmSpendPXCloseSync sync2 = smmSpendPickaxeCloseSyncFrom("act", "", "", "", noCosts, 0, 0, 0, 0, 20261229, 0, "", sync1.saleSeen, sync1.lastSale, day1Log);
		check(sync2.sold == "0:0:0:0:0:0:0:0:0" && sync2.saleSeen == sync1.saleSeen, "Day 2 sees zero duplicate sales: " + sync2.sold);
		// Failed shop-log retrieval preserves watermark and flags uncertain=1
		string [int] emptyLog;
		SmmSpendPXCloseSync syncFail = smmSpendPickaxeCloseSyncFrom("act", "", "20261228:900000:p:l", "", noCosts, 0, 0, 0, 0, 20261228, 0, "", "261228120000:1", 1600000, emptyLog);
		check(syncFail.saleSeen == "261228120000:1" && smmPXField(syncFail.sold, 8) == 1,
			"failed shop-log retrieval preserves watermark and marks uncertain=1: " + syncFail.saleSeen + " / " + syncFail.sold);
		// Absent initial watermark ("") does not count old sales, sets watermark, flags uncertain if departure occurred
		SmmSpendPXCloseSync syncAbsent = smmSpendPickaxeCloseSyncFrom("act", "", "20261228:900000:p:l", "", noCosts, 0, 0, 0, 0, 20261228, 0, "", "", 0, day1Log);
		check(smmPXField(syncAbsent.sold, 0) == 0 && syncAbsent.saleSeen == "261228235000:1" && smmPXField(syncAbsent.sold, 8) == 1,
			"absent initial watermark sets watermark without miscounting old sales: " + syncAbsent.sold + " / " + syncAbsent.saleSeen);
		// Paid shop sale during pending gem quarantine uses listed-only reconciliation
		string pendRec = smmPXGemPendingFormat("20261228:1:1", 1798, "Hell amethyst", "amethyst", 660000, 1, 1500, 1000000, "20261227:900000:p:l|20261228:990000:p:h", 1, 1, "");
		SmmSpendPXCloseSync syncPend = smmSpendPickaxeCloseSyncFrom("act", pendRec, "20261227:900000:p:l|20261228:990000:p:h", "990000", noCosts,
			0, 0, 1, 1, 20261228, 0, "", "0:0", 0, day1Log);
		check(syncPend.write && !syncPend.writeBought && !syncPend.writeUnlisted && syncPend.lots == "20261228:990000:p:h" && syncPend.held == 1 && syncPend.carriedSold == 900000,
			"pending close sync reconciles listed paid sale without touching held/pending lots: " + syncPend.lots + " held=" + syncPend.held);

		// 10. Separated P&L and paid float exclusion
		string [int] gemPnl = smmDCPPnlLinesFrom("act", "", "0:0", "1:1600000:1:0:0:1:660000:0:0", "20261227:0:g:l:amethyst:660000|0:1000000:a:l", 20261228, 14000000, "", "act", "1|sapphire:0,emerald:0,ruby:0,hematite:0,amethyst:1", "");
		check(gemPnl[1].contains_text("gem cash receipts 1600000, forgone basis 660000, realised economic uplift 940000"), "pure gem P&L reports economic uplift: " + gemPnl[1]);
		check(gemPnl[2].contains_text("float used 0 of 14000000"), "verified paid float excludes gem lots and assumed day-0 exposure: " + gemPnl[2]);
		string [int] mixedPnl = smmDCPPnlLinesFrom("act", "", "0:0", "2:3200000:2:900000:0:1:660000:0:0", "", 20261228, 14000000, "", "act", "", "");
		check(mixedPnl[1].contains_text("mixed or uncertain pool"), "mixed paid+gem pool refuses fabricated per-origin split: " + mixedPnl[1]);

		// 11. Static check: no ASH buy(store, ..., pickaxe) in smmDailyCrimboPickaxe.ash, and Demonic Store log ignored by smmPXLogCosts
		string pxSrc = file_to_buffer("scripts/smmDailyCrimboPickaxe.ash").to_string();
		check(!create_matcher("buy\\s*\\([^)]*store[^)]*pickaxe", pxSrc).find(), "smmDailyCrimboPickaxe.ash never uses ASH buy(store, ..., pickaxe)");
		string demonicLog = "trade 1000 Hell amethyst for 1 Crimbonium pickaxe\nYou acquire an item: Crimbonium pickaxe\n";
		check(count(smmPXLogCosts(demonicLog)) == 0, "A Demonic Store session-log trade is ignored by smmPXLogCosts");

		// 12. Gem-pickaxe decisions lines are stored-state only
		string [int] gDec = smmDCPGemDecisionLines();
		check(count(gDec) == 3 && gDec[0].contains_text("smm.daily.crimboGemPickaxe"), "smmDCPGemDecisionLines returns stored-state summary");

		// 12b. #714: crimboGemPickaxeMaxPerDay defaults to 5 while crimboGemPickaxe defaults to report;
		// All 5 remain visible as conditional scenarios. Only one is executable.
		SmmDCStoreSnapshot snapAll5 = fxGemSnap(true, false);
		item ruby5 = smmDCItem("Hell ruby");
		if (ruby5 != $item[none]) {
			SmmDCGemAsk rga; rga.ask = 900;
			snapAll5.gemAsks[ruby5] = rga;
			snapAll5.gemYesterdayAvg[ruby5] = 900;
		}
		fxGemReset("act", "report");
		remove smmDTestProps["smm.daily.crimboGemPickaxe"];
		remove smmDTestProps["smm.daily.crimboGemPickaxeMaxPerDay"];
		check(smmDSetting("crimboGemPickaxe") == "report" && smmDSettingInt("crimboGemPickaxeMaxPerDay") == 5,
			"#714 defaults: crimboGemPickaxe=report, crimboGemPickaxeMaxPerDay=5");
		foreach gemName in smmPXGemRowMap() { fxGemHave[gemName] = 1500; fxGemSpare[gemName] = 1500; }
		fxGemWeekVol = 40; // floor(40 / 4) = 10 >= 5
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", snapAll5, noCompete, true);
		check(gr.mode == "report" && gr.planned == 1 && gr.conditional.totalPickaxes == 5 && gr.crafted == 0 && !fxGemCalled("buy"),
			"#714 report shows all 5 conditional colors and only one shared slot");
		// Act mode never promotes the conditional plan.
		fxGemReset("act", "act");
		remove smmDTestProps["smm.daily.crimboGemPickaxeMaxPerDay"];
		foreach gemName in smmPXGemRowMap() { fxGemHave[gemName] = 1500; fxGemSpare[gemName] = 1500; }
		fxGemWeekVol = 20; // floor(20 / 4) = 5
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", snapAll5, noCompete, true);
		check(gr.crafted == 1 && gr.conditional.totalPickaxes == 5 && !gr.haltedPending && smmDGet(kSmmPXGemPendingKey) == ""
			&& smmDGet(kSmmPXGemMadeKey) == "1|sapphire:0,emerald:0,ruby:0,hematite:0,amethyst:1",
			"#714 default maxPerDay=5 still limits actual purchases to one: " + gr.ended);
		// weekVol=12 caps effective daily cap at floor(12/4)=3 even with default maxPerDay=5
		fxGemReset("act", "act");
		remove smmDTestProps["smm.daily.crimboGemPickaxeMaxPerDay"];
		foreach gemName in smmPXGemRowMap() { fxGemHave[gemName] = 1500; fxGemSpare[gemName] = 1500; }
		fxGemWeekVol = 12;
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", snapAll5, noCompete, true);
		check(gr.crafted == 1 && gr.conditional.totalPickaxes == 3 && !gr.haltedPending, "#714 conditional plan respects floor(weekVol/4)=3");
		// maxStock=10 with 8 already in shop caps crafts at 2 across the 5 rows
		fxGemReset("act", "act");
		remove smmDTestProps["smm.daily.crimboGemPickaxeMaxPerDay"];
		foreach gemName in smmPXGemRowMap() { fxGemHave[gemName] = 1500; fxGemSpare[gemName] = 1500; }
		fxGemWeekVol = 40; fxGemInShop = 8;
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", snapAll5, noCompete, true);
		check(gr.crafted == 1 && gr.conditional.totalPickaxes == 2 && !gr.haltedPending, "#714 conditional plan respects maxStock=10");
		// Report mode Museum reserve subtracts needed gems before planning across all 5 rows
		fxGemReset("act", "report");
		remove smmDTestProps["smm.daily.crimboGemPickaxeMaxPerDay"];
		foreach gemName in smmPXGemRowMap() { fxGemHave[gemName] = 1500; fxGemSpare[gemName] = 1500; }
		fxGemMuseumNeed["Hell ruby"] = 1000; fxGemMuseumNeed["Hell sapphire"] = 1000;
		fxGemWeekVol = 40;
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", snapAll5, noCompete, true);
		check(gr.planned == 1 && gr.conditional.totalPickaxes == 3 && gr.crafted == 0, "#714 conditional plan respects Museum gem reserves");

		// 13. Codex P2-2: crimboGemAskMall=false uses rolling ask in SmmDCStoreSnapshot (not bulk search)
		SmmDCGemAsk rollOk = smmDCStoreRollingGemAskFrom(900, 950, 0, 0);
		check(!rollOk.parked && rollOk.block == "" && rollOk.ask == smmMarketAsk(900, 950),
			"rolling gem ask computes smmMarketAsk when unparked and unblocked: " + rollOk.ask);
		SmmDCGemAsk rollPark = smmDCStoreRollingGemAskFrom(900, 950, 5, kSmmDCGemParkedPrice);
		check(rollPark.parked && rollPark.ask == 0, "rolling gem ask respects parked shop lot");
		SmmDCGemAsk rollBlk = smmDCStoreRollingGemAskFrom(0, 950, 0, 0);
		check(rollBlk.block != "" && rollBlk.ask == 0, "rolling gem ask blocks when listPrice is 0");

		// 14. Codex P2-3: 1-gem resale cap retains smmDCOldSalesShareFrom + smmDCArbitrageOk gate
		boolean thinMarginOk = smmDCArbitrageOk(1100.0, 1100, 1, 1000.0, 1000);
		check(!thinMarginOk, "gem=1000, output=1100 fails 15% smmDCArbitrageOk gate");
		int capThin = smmDCOneGemResaleCapFrom(10, 0, 3, false, false, thinMarginOk);
		check(capThin == 3, "with crimboArbitrage=false and thin margin, extra copies beyond legacy oldShare=3 are rejected: " + capThin);
		check(smmDCOneGemResaleCapFrom(10, 3, 3, false, false, thinMarginOk) == 0, "once legacy 3 copies are made, 0 extra copies are admitted without 15% margin");
		boolean wideMarginOk = smmDCArbitrageOk(2000.0, 2000, 1, 1000.0, 1000);
		check(wideMarginOk && smmDCOneGemResaleCapFrom(10, 0, 3, false, false, wideMarginOk) == 10,
			"with 15% margin satisfied, full resale allowance (10) is admitted");
		// Verify allocator honors the capped maxCopies=3 even when 1045 net proceeds > 999 raw ask
		int [string] avail1 = {"Hell amethyst": 10};
		int [string] asks1 = {"Hell amethyst": 999};
		SmmPXGemProfit [string] prof1;
		boolean [string] rv1 = {"Hell amethyst": true};
		SmmPXCompeteRow [int] comp1;
		SmmPXCompeteRow r1; r1.name = "test-1gem"; r1.gem = "Hell amethyst"; r1.gemCost = 1; r1.netProceeds = 1045; r1.maxCopies = capThin;
		comp1[0] = r1;
		SmmPXGemPlan p1 = smmPXAllocateGemPlan(avail1, asks1, prof1, rv1, comp1, smmPXParseGemMadeFrom(""), 0, 0, 10);
		check(p1.rowCopies["test-1gem"] == 3 && p1.rawRemainder["Hell amethyst"] == 7,
			"allocator caps thin-margin 1-gem resale at legacy 3 and leaves 7 raw: copies=" + p1.rowCopies["test-1gem"] + " raw=" + p1.rawRemainder["Hell amethyst"]);
		string crimboSrc = file_to_buffer("scripts/smmDailyCrimbo.ash").to_string();
		check(crimboSrc.contains_text("!smmDCArbitrageOn() && smmDGet(madeSalesKey).to_int() >= oldShare")
			&& pxSrc.contains_text("smmDCOneGemResaleCapFrom("),
			"both smmDCPGemCompeteRowsNow and smmDCShopResaleRows enforce the oldShare + smmDCArbitrageOk gate");

		// 15. agent-review P2-1: floor(weekDailyVolume) before dividing by 4 (never round)
		check(smmDCPGemWeekVolFloorFrom(3.71) == 3 && smmPXGemEffectiveDailyCapFrom(2, smmDCPGemWeekVolFloorFrom(3.71)) == 0,
			"fractional weekDailyVolume 3.71 floors to 3 -> cap 0");
		check(smmDCPGemWeekVolFloorFrom(4.0) == 4 && smmPXGemEffectiveDailyCapFrom(2, smmDCPGemWeekVolFloorFrom(4.0)) == 1,
			"weekDailyVolume 4.0 -> cap 1");
		check(smmDCPGemWeekVolFloorFrom(7.99) == 7 && smmPXGemEffectiveDailyCapFrom(2, smmDCPGemWeekVolFloorFrom(7.99)) == 1,
			"fractional weekDailyVolume 7.99 floors to 7 -> cap 1");
		check(smmDCPGemWeekVolFloorFrom(8.0) == 8 && smmPXGemEffectiveDailyCapFrom(2, smmDCPGemWeekVolFloorFrom(8.0)) == 2,
			"weekDailyVolume 8.0 -> cap 2");
		fxGemReset("act", "act");
		fxGemWeekVolStr = "3.71";
		gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(gr.planned == 0 && gr.crafted == 0 && !fxGemCalled("buy"),
			"end-to-end act run with weekDailyVolume 3.71 crafts 0 pickaxes: planned=" + gr.planned + " crafted=" + gr.crafted);

		// 16. agent-review P2-2: report mode subtracts simulated Museum gem consumption to match act mode
		fxGemReset("act", "report");
		fxGemHave["Hell amethyst"] = 1000; fxGemSpare["Hell amethyst"] = 1000;
		fxGemHave["Hell emerald"] = 0; fxGemSpare["Hell emerald"] = 0;
		fxGemMuseumNeed["Hell amethyst"] = 10;
		SmmDCPGemRun grRep = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		fxGemReset("act", "act");
		fxGemHave["Hell amethyst"] = 990; fxGemSpare["Hell amethyst"] = 990; // after smmDCShopMuseumRows spent 10
		fxGemHave["Hell emerald"] = 0; fxGemSpare["Hell emerald"] = 0;
		SmmDCPGemRun grAct = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(grRep.planned == 0 && grAct.planned == 0 && grAct.crafted == 0,
			"1000 spare gems minus 10 Museum gems yields 0 pickaxes in both report (" + grRep.planned + ") and act (" + grAct.planned + ")");
		// With 1010 spare gems and 10 Museum gems, both report and act plan 1 pickaxe
		fxGemReset("act", "report");
		fxGemHave["Hell amethyst"] = 1010; fxGemSpare["Hell amethyst"] = 1010;
		fxGemHave["Hell emerald"] = 0; fxGemSpare["Hell emerald"] = 0;
		fxGemMuseumNeed["Hell amethyst"] = 10;
		grRep = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		fxGemReset("act", "act");
		fxGemHave["Hell amethyst"] = 1000; fxGemSpare["Hell amethyst"] = 1000;
		fxGemHave["Hell emerald"] = 0; fxGemSpare["Hell emerald"] = 0;
		grAct = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
		check(grRep.planned == 1 && grAct.planned == 1 && grAct.crafted == 1,
			"1010 spare gems minus 10 Museum gems yields 1 pickaxe in both report (" + grRep.planned + ") and act (" + grAct.planned + ")");

		// 17. agent-review P3: ladder reconciliation journal uses forgone-basis / paid-vs-gem attribution
		fxNewDay("act");
		smmDTestProps["smm.daily.crimboPickaxeFloat"] = "1"; // prevent new buys so only reconciliation runs
		smmDTestProps[kSmmPXLotsKey] = "20261227:0:g:l:amethyst:660000";
		smmDTestProps[kSmmDCPSaleSeenKey] = "0:0";
		fxInShop = 0;
		fxShopLog = "1: 12/28/26 10:00:00 Buyer bought 1 (Crimbonium pickaxe) for 1,600,000 Meat.";
		smmDCPLadder("act");
		check(fxNoted("gem cash receipts 1600000, forgone basis 660000, realised economic uplift 940000") && !fxNoted("realised margin 1600000"),
			"reconciliation journal reports gem forgone-basis uplift instead of full proceeds as margin");
		string mixNote = smmDCPSalesMarginTextFrom(2, 3200000, 2, 900000, 0, 1, 660000, 0, false);
		check(mixNote.contains_text("mixed or uncertain pool") && !mixNote.contains_text("realised margin"),
			"mixed paid+gem reconciliation journal refuses misleading single margin: " + mixNote);

		// 18. Codex P2-4: crimbo.store.lab's own nobuy fence allows crafting; external buyFence blocks it
		fxGemReset("act", "act");
		smmDTestProps[kSmmDBuyFenceKey] = "true|true|true|1000|";
		string savedFenceTask = smmDBuyFenceTask;
		try {
			smmDBuyFenceTask = "crimbo.store.lab";
			gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
			check(gr.crafted == 1, "task-owned nobuy fence on crimbo.store.lab does not block gem-pickaxe crafting: " + gr.crafted + " / " + gr.ended);
			fxGemReset("act", "act");
			smmDTestProps[kSmmDBuyFenceKey] = "true|true|true|1000|";
			smmDBuyFenceTask = ""; // external fence
			gr = smmDCPGemPickaxeRun("crimbo.store.lab", "", fxGemSnap(true, false), noCompete, true);
			check(gr.crafted == 0 && !fxGemCalled("buy") && gr.ended.contains_text("external buy fence"),
				"external buy fence still blocks gem-pickaxe crafting: " + gr.ended);
		} finally {
			smmDBuyFenceTask = savedFenceTask;
		}

		// 19. Codex P2-5: smmDCPListManagedPickaxes uses own-lot-excluded market price (never anchored to own 1M lot)
		fxNewDay("act");
		smmDTestProps[kSmmPXLotsKey] = "20261228:0:g:h:amethyst:660000";
		smmDTestProps[kSmmPXHeldKey] = "1";
		smmDTestProps[kSmmDCPUnlistedKey] = "1";
		fxHave = 1;
		fxInShop = 5;
		fxShopPrice = 1000000;
		fxSearch = "  16,777,215 @ 900,000 meat\n  5 @ 1,000,000 meat\n  10 @ 1,600,000 meat\n";
		fxPricegun = pricegunJson("2026-12-24=2200000.0,2026-12-25=2000000.0,2026-12-26=1800000.0,2026-12-27=1600000.0"); // falling -> steady=false
		int listedExcl = smmDCPListManagedPickaxes("crimbo.store.lab", false);
		check(listedExcl == 1 && fxShopPrice == 1599999,
			"own-lot-excluded listing ignores 5 own copies at 1,000,000 and lists at 1,599,999: listed=" + listedExcl + " price=" + fxShopPrice);
	} finally {
		smmDTestEpoch = oldEpoch;
		smmDCPGemTestIo = "";
	}
}

void main() {
	// --- the mall price: Uncle P's own offer is no player's (#576) --------------
	SmmMallListing [int] tiers24 = smmSpendParseMallTiers(dec24Search());
	SmmMallListing [int] players24 = smmSpendPlayerTiers(tiers24);
	check(count(tiers24) == 4 && tiers24[0].price == 950000 && tiers24[0].quantity == 16777215, "24 Dec: the search lists Uncle P's offer first");
	check(count(players24) == 3 && players24[0].price == 1600000 && players24[0].quantity == 16 && players24[1].price == 1650000 && players24[2].quantity == 96, "his offer is left out and every player tier is kept");
	check(smmDCPickaxeMallFrom(dec24Search()) == 1600000, "the pickaxe's mall price is 1,600,000, not 950,000: " + smmDCPickaxeMallFrom(dec24Search()));
	check(smmDCPickaxeMallFrom("  4 @ 1,000,000 meat\n  16,777,215 @ 1,045,000 meat\n  1 @ 1,500,000 meat\n  9 @ 1,600,000 meat\n") == 1500000,
		"his offer is known by its quantity at any price and place; the price is the fifth player copy's");
	check(smmDCPickaxeMallFrom("  16,777,222 @ 950,000 meat\n  16 @ 1,600,000 meat\n") == 950000, "players' copies at his price share his row: the 7 above 2^24 - 1 count");
	check(smmDCPickaxeMallFrom("  16,777,215 @ 950,000 meat\n  4 @ 1,600,000 meat\n") == 0 && smmDCPickaxeMallFrom("  16,777,215 @ 950,000 meat\n") == 0 && smmDCPickaxeMallFrom("") == 0,
		"under five player copies, only his offer or no answer: no price");

	// --- the page: price shown, 'Villa' document, full price, rung ---------------
	SmmDCPPage p = smmDCPParsePage(unclepPage(900000, 90000000));
	check(p.ok && p.price == 900000 && p.villa == 90000000 && p.full == 1000000 && p.rung == 0, "rung 0 at a 10% discount: " + p.problem + " " + p.price + "/" + p.villa + "/" + p.full + "/" + p.rung);
	p = smmDCPParsePage(unclepPage(1530000, 90000000));
	check(p.ok && p.full == 1700000 && p.rung == 7, "the eighth purchase of Dec 17 (1,530,000 at 10%) is F 1,700,000, j 7");
	p = smmDCPParsePage(unclepPage(1045000, 95000000));
	check(p.ok && p.full == 1100000 && p.rung == 1, "a 5% discount (Dec 22, setevik): 1,045,000 is F 1,100,000, j 1");
	p = smmDCPParsePage(unclepPage(1360000, 80000000));
	check(p.ok && p.full == 1700000 && p.rung == 7, "with a coupon (Villa 80,000,000) 1,360,000 is still F 1,700,000");
	p = smmDCPParsePage(unclepPage(1000000, 100000000));
	check(p.ok && p.full == 1000000 && p.rung == 0, "no discount at all");
	check(smmDCPPriceAt(1100000, 93000000) == 1023000 && smmDCPPriceAt(1000001, 90000000) == 900001, "a discounted price is rounded up");
	// fails closed: each one is a problem, never a guess
	check(!smmDCPParsePage("").ok, "an empty page is not recognised");
	check(!smmDCPParsePage("<html>The shop is closed.</html>").ok, "a page with no pickaxe row is not recognised");
	string twoRows = unclepPageWith(unclepRow(12415, 202606721, "hellpick.gif", "Crimbonium pickaxe", "900,000", 1761) + unclepRow(12415, 202606721, "hellpick.gif", "Crimbonium pickaxe", "900,000", 1761), "90,000,000");
	check(!smmDCPParsePage(twoRows).ok, "two pickaxe rows are not recognised");
	string otherRow = unclepPageWith(unclepRow(12415, 202606721, "hellpick.gif", "Crimbonium pickaxe", "900,000", 17610), "90,000,000");
	check(!smmDCPParsePage(otherRow).ok && smmDCPParsePage(otherRow).problem.contains_text("1761"), "a pickaxe row that is not row 1761 is not recognised: " + smmDCPParsePage(otherRow).problem);
	string disabled = unclepPage(900000, 90000000).replace_string("type=button rel='shop.php?whichshop=unclep&action=buyitem&quantity=1&whichrow=1761", "type=button disabled rel='shop.php?whichshop=unclep&action=buyitem&quantity=1&whichrow=1761");
	check(smmDCPParsePage(disabled).ok && smmDCPParsePage(disabled).buyDisabled && !smmDCPParsePage(unclepPage(900000, 90000000)).buyDisabled, "a disabled Buy button is recorded, not a parse problem (the game greys a row the Meat on hand cannot pay for)");
	string noVilla = unclepPage(900000, 90000000).replace_string("'Villa' document", "'Vila' document");
	check(!smmDCPParsePage(noVilla).ok && smmDCPParsePage(noVilla).problem.contains_text("Villa"), "no 'Villa' document row is not recognised");
	check(!smmDCPParsePage(unclepPage(900000, 0)).ok && !smmDCPParsePage(unclepPage(900000, 110000000)).ok, "a 'Villa' price of 0 or over 100,000,000 is not recognised");
	check(!smmDCPParsePage(unclepPage(905000, 90000000)).ok, "a price that is no whole-thousand full price at the discount (905,000 at 10%) is not recognised");
	p = smmDCPParsePage(unclepPage(1050000, 100000000));
	check(!p.ok && p.problem.contains_text("1,000,000 + 100,000 x j"), "a full price off the ladder (1,050,000) is not recognised: " + p.problem);
	check(!smmDCPParsePage(unclepPage(900000, 90000000).replace_string("<b>900,000</b>", "<b>900.000</b>")).ok, "a price that is not a plain number is not recognised");

	// --- the buy test: price shown <= 0.87 x the lowest of three ----------------
	check(smmDCPReference(1900000, 1850000, 0) == 1850000 && smmDCPReference(1900000, 1850000, 1800000) == 1800000
		&& smmDCPReference(1700000, 1850000, 1800000) == 1700000, "the reference is the lowest of the mall, the day average and the last realised sale (once there is one)");
	check(smmDCPReference(0, 1850000, 1800000) == 0 && smmDCPReference(1900000, 0, 1800000) == 0, "no mall price or no day average: no reference");
	check(smmDCPBuyOk(1609500, 1850000) && !smmDCPBuyOk(1609501, 1850000), "0.87 x 1,850,000 = 1,609,500 passes and a Meat more does not");
	check(!smmDCPBuyOk(900000, 0) && !smmDCPBuyOk(0, 1850000), "no reference or no price: no purchase");
	check(smmDCPRungOk(1700000, 90000000, 0, 1850000) && !smmDCPRungOk(1800000, 90000000, 0, 1850000), "at 10% the eighth rung (1,530,000) passes and the ninth (1,620,000) does not");
	check(smmDCPRungOk(1400000, 90000000, 3, 1850000) && !smmDCPRungOk(1500000, 90000000, 3, 1850000), "with 3 unsold, a rung is bought only if the rung 3 higher passes (today's buys = rungs allowed less unsold)");

	// --- the coupon rule -----------------------------------------------------------
	// F 1,700,000 at 10%: shown 1,530,000; with a coupon 1,360,000. Reference 1,700,000 -> limit 1,479,000.
	check(smmDCPCouponOk(false, false, 20000, 1700000, 90000000, 0, 1700000), "a 20,000 coupon whose expected price passes is used");
	check(!smmDCPCouponOk(true, false, 20000, 1700000, 90000000, 0, 1700000), "never while Black Day is active");
	check(!smmDCPCouponOk(false, true, 20000, 1700000, 90000000, 0, 1700000), "never once coupons are off for the day");
	check(!smmDCPCouponOk(false, false, 50000, 1700000, 90000000, 0, 1700000) && smmDCPCouponOk(false, false, 49999, 1700000, 90000000, 0, 1700000), "a coupon must cost under 50,000");
	check(!smmDCPCouponOk(false, false, 20000, 200000, 90000000, 0, 1700000), "a coupon must cost under F / 10");
	check(!smmDCPCouponOk(false, false, 20000, 2100000, 90000000, 0, 1700000), "not when even the price with the coupon fails the buy test");
	check(!smmDCPCouponOk(false, false, 0, 1700000, 90000000, 0, 1700000), "no coupon price: no coupon");
	check(smmDCPCouponLimit(1000000) == 49999 && smmDCPCouponLimit(400000) == 39999, "the most a coupon may cost: under 50,000 and under F / 10");

	// --- the float -----------------------------------------------------------------
	check(smmDCPFloatOk(14000000, 9000000, 4100000, 900000) && !smmDCPFloatOk(14000000, 9000000, 4100001, 900000), "today's outlay + unsold at cost + the next price stays within 14,000,000");
	check(!smmDCPFloatOk(14000000, 0, 0, 0), "no next price: nothing");

	// --- stop on any mismatch after a purchase --------------------------------------
	SmmDCPPage next = smmDCPParsePage(unclepPage(990000, 90000000));
	check(smmDCPAfterBuyProblem(900000, 5000000, 4100000, 0, 1, 1000000, next) == "", "Meat fell by the price shown, one pickaxe, next F + 100,000: carry on");
	check(smmDCPAfterBuyProblem(900000, 5000000, 4090000, 0, 1, 1000000, next).contains_text("Meat fell by 910000"), "Meat fell by more than the price shown: stop");
	check(smmDCPAfterBuyProblem(900000, 5000000, 4100000, 0, 0, 1000000, next).contains_text("0 pickaxes"), "no pickaxe arrived: stop");
	check(smmDCPAfterBuyProblem(900000, 5000000, 4100000, 0, 2, 1000000, next).contains_text("2 pickaxes"), "two arrived: stop");
	check(smmDCPAfterBuyProblem(900000, 5000000, 4100000, 0, 1, 1000000, smmDCPParsePage(unclepPage(1080000, 90000000))).contains_text("next full price is 1200000"), "the next F is not the previous + 100,000: stop");
	check(smmDCPAfterBuyProblem(900000, 5000000, 4100000, 0, 1, 1000000, smmDCPParsePage("")).contains_text("not recognised"), "the page after the purchase not recognised: stop");

	// --- what the game says was spent, and a sale in our own shop meanwhile (#695) ----
	check(smmDCPSpentFrom(boughtHtml("850,000")) == 850000 && smmDCPSpentFrom("You spent 850000 Meat") == 850000 && smmDCPSpentFrom(boughtHtml("1,530,000")) == 1530000 && smmDCPSpentFrom(boughtHtml("475")) == 475,
		"'You spent N Meat' is read with or without commas");
	check(smmDCPSpentFrom("") == 0 && smmDCPSpentFrom("You acquire an item: <b>Crimbonium pickaxe</b>") == 0 && smmDCPSpentFrom("You spent some Meat.") == 0, "no 'You spent N Meat': 0");
	check(smmDCPSpentFrom(boughtHtml("850,000") + boughtHtml("850,000")) == 0 && smmDCPSpentFrom(boughtHtml("850,000") + boughtHtml("8,50")) == 0, "two of them: 0");
	check(smmDCPSpentFrom(boughtHtml("85,00")) == 0 && smmDCPSpentFrom(boughtHtml("850000,")) == 0 && smmDCPSpentFrom(boughtHtml("8500,000")) == 0 && smmDCPSpentFrom(boughtHtml("850.000")) == 0
		&& smmDCPSpentFrom(boughtHtml("-850,000")) == 0 && smmDCPSpentFrom(boughtHtml("0")) == 0 && smmDCPSpentFrom(boughtHtml("1234567890123456")) == 0, "a malformed, zero or unbelievably long number: 0");
	check(smmDCPPaidFrom(5000000, 4150000, 850000) == 850000 && smmDCPPaidFrom(5000000, 4150100, 850000) == 850000 && smmDCPPaidFrom(5000000, 5893455, 850000) == 850000,
		"the cost is what was spent, whether Meat fell by that, by less, or rose");
	check(smmDCPPaidFrom(5000000, 4140000, 850000) == 860000 && smmDCPPaidFrom(5000000, 4150100, 0) == 849900 && smmDCPPaidFrom(5000000, 5000100, 0) == 0,
		"Meat fell by more, or the game did not say: the fall in Meat, never under 0");
	check(smmDCPAfterBuyProblem(900000, 5000000, 4100000, 900000, 0, 1, 1000000, next) == "" && smmDCPAfterBuyProblem(900000, 5000000, 4100100, 900000, 0, 1, 1000000, next) == ""
		&& smmDCPAfterBuyProblem(900000, 5000000, 5843455, 900000, 0, 1, 1000000, next) == "", "the price was charged and a small or a large sale came in: carry on");
	check(smmDCPAfterBuyProblem(900000, 5000000, 4100100, 0, 0, 1, 1000000, next).contains_text("no 'You spent'") && smmDCPAfterBuyProblem(900000, 5000000, 4100100, 0, 1, 1000000, next).contains_text("Meat fell by 899900"),
		"Meat fell by less and the game did not say what it charged: stop");
	check(smmDCPAfterBuyProblem(900000, 5000000, 4100100, 899900, 0, 1, 1000000, next).contains_text("the shop charged 899900"), "charged less than the price shown: stop");
	check(smmDCPAfterBuyProblem(900000, 5000000, 4099900, 900000, 0, 1, 1000000, next).contains_text("Meat fell by 900100"), "Meat fell by more than the price shown, whatever the game says it charged: stop");
	check(smmDCPAfterBuyProblem(900000, 5000000, 4100000, 910000, 0, 1, 1000000, next).contains_text("the shop charged 910000"), "an overcharge a sale made up for: stop");
	check(smmDCPAfterBuyProblem(900000, 5000000, 4100100, 900000, 0, 0, 1000000, next).contains_text("0 pickaxes")
		&& smmDCPAfterBuyProblem(900000, 5000000, 4100100, 900000, 0, 1, 1000000, smmDCPParsePage("")).contains_text("not recognised"), "with a sale the other checks still hold");

	// --- the ask ---------------------------------------------------------------------
	check(smmDCPAsk(1900000, 1950000, true) == 1950000 && smmDCPAsk(1900000, 1800000, true) == 1899999, "steady: max(mall - 1, yesterday's day average)");
	check(smmDCPAsk(1900000, 1950000, false) == 1899999 && smmDCPAsk(0, 1950000, true) == 0, "falling: mall - 1; no mall price: no ask");
	SmmDCPTrend t = smmDCPTrendFrom(pricegunJson("2026-12-24=2000000.0,2026-12-25=1900000.0,2026-12-26=1805000.0,2026-12-27=1714750.0,2026-12-28=1.0"), 20261228);
	check(t.known && t.yesterday == 1714750 && !t.steady && t.meanChange < -0.0499 && t.meanChange > -0.0501, "5% a day down over three days is not steady (above -5% is), today's partial day left out: " + t.meanChange);
	t = smmDCPTrendFrom(pricegunJson("2026-12-24=1880000.0,2026-12-25=1870000.0,2026-12-26=1860000.0,2026-12-27=1870000.0"), 20261228);
	check(t.known && t.steady && t.yesterday == 1870000, "a flat week is steady; yesterday's average is the newest day before today");
	t = smmDCPTrendFrom(pricegunJson("2026-12-26=1880000.0,2026-12-27=1870000.0"), 20261228);
	check(!t.known && !t.steady && t.yesterday == 1870000, "fewer than four day averages: not steady, so the ask is mall - 1");
	check(!smmDCPTrendFrom("", 20261228).known && smmDCPTrendFrom("", 20261228).yesterday == 0, "no Pricegun answer: nothing known");

	// --- the day's rules: closing phase, closing notice, last game day, a stop ------
	check(smmDCPDayBlock("", true, 12, false, false, 0, 1850000) == "", "an ordinary day may buy");
	check(smmDCPDayBlock("", true, 12, true, false, 0, 1850000).contains_text("closing phase")
		&& smmDCPDayBlock("", true, 12, true, false, 2, 1850000).contains_text("closing phase"), "closeOn blocks fresh buys even with no notice and carried == 0 (#809)");
	check(smmDCPDayBlock("", true, 12, false, true, 0, 1850000) == "" && smmDCPDayBlock("", true, 12, false, true, 2, 1850000).contains_text("closing notice"), "after the closing notice (before closeOn) only when the previous day's sold out");
	check(smmDCPDayBlock("", true, 1, false, false, 0, 1850000).contains_text("last game day") && smmDCPDayBlock("", true, 0, false, false, 0, 1850000) != "", "none on the last game day or after");
	check(smmDCPDayBlock("", false, 0, false, false, 0, 1850000).contains_text("not a yyyyMMdd"), "an unreadable event end buys nothing");
	check(smmDCPDayBlock("Meat fell by 1", true, 12, false, false, 0, 1850000).contains_text("stopped for the day"), "a stop holds for the rest of the day");
	check(smmDCPDayBlock("", true, 12, false, false, 0, 0).contains_text("no mall price"), "no reference: nothing");
	check(smmDCPModeFrom("Act") == "act" && smmDCPModeFrom("report") == "report" && smmDCPModeFrom("") == "off" && smmDCPModeFrom("yes") == "off", "the setting: off unless report or act");

	// --- sales in the shop log --------------------------------------------------------
	string [int] entries = {
		0: "12: 12/28/26 06:00:00 Buyer Two bought 1 (Crimbonium pickaxe) for 1,899,999 Meat.",
		1: "11: 12/28/26 05:00:00 Buyer One bought 2 (Crimbonium pickaxe) for 3,799,998 Meat.",
		2: "10: 12/28/26 05:00:00 Buyer Three bought 10 (Hell ruby) for 6,000 Meat.",
		3: "9: 12/27/26 23:00:00 Buyer Four bought 1 (Crimbonium pickaxe) for 1,880,000 Meat."
	};
	SmmDCPSales s = smmDCPSalesFrom(entries, "");
	check(s.units == 0 && s.lastUnit == 1899999 && s.newestStamp == 261228060000, "never looked: nothing counted, only the marker and the last sale price");
	s = smmDCPSalesFrom(entries, "261227230000:1");
	check(s.units == 3 && s.meat == 5699997, "sales after the marker are counted, other items and the marked one left out: " + s.units + "/" + s.meat);
	check(smmDCPSeenFrom(s, "261227230000:1") == "261228060000:1", "the marker moves to the newest sale");
	// a sale in the same second as the marked one, after the look: the new one is counted, not the marked one (pre-review, #473)
	string [int] sameSecond = {
		0: "13: 12/28/26 07:00:00 Buyer Six bought 2 (Crimbonium pickaxe) for 3,800,000 Meat.",
		1: "12: 12/28/26 07:00:00 Buyer Five bought 1 (Crimbonium pickaxe) for 1,899,999 Meat."
	};
	s = smmDCPSalesFrom(sameSecond, "261228070000:1");
	check(s.units == 2 && s.meat == 3800000 && smmDCPSeenFrom(s, "261228070000:1") == "261228070000:2", "the log is newest first: the marked sale is the older of two in one second: " + s.units + "/" + s.meat);
	string [int] none;
	check(smmDCPSeenFrom(smmDCPSalesFrom(none, ""), "") == "", "an empty or failed shop log read moves no marker, so a later good read is not counted as all new");
	string [int] rubies = {0: "10: 12/28/26 05:00:00 Buyer Three bought 10 (Hell ruby) for 6,000 Meat."};
	check(smmDCPSeenFrom(smmDCPSalesFrom(rubies, ""), "") == "0:0", "a log with sales but no pickaxe sale starts counting from now");

	// crimbo.store leaves pickaxes to the ladder while it is on or holds stock
	check(!smmPXLadderOwnsListing("off", "") && smmPXLadderOwnsListing("report", "") && smmPXLadderOwnsListing("Act", "") && smmPXLadderOwnsListing("off", "20261227:1000000"),
		"crimbo.store lists no pickaxe (one shop price for the item) while the ladder is on or holds stock");

	// --- the ledger --------------------------------------------------------------------
	int [int] costs = smmPXLogCosts(dec17Log());
	check(count(costs) == 8 && smmPXSum(costs) == 9720000 && costs[0] == 900000 && costs[7] == 1530000, "the Dec 17 log: eight pickaxes that cost 9,720,000 (from 'You spent', not the 'buy' line)");
	SmmDPurchase [int] all = smmDParsePurchases(dec17Log());
	check(smmDPurchaseTotal(all) == 23400000 && smmDLadderPurchaseCount(all) == 8, "KoLmafia's own lines say 23,400,000, which is why they are on the ladder's ledger");
	check(count(smmPXNewCosts(costs, smmPXParseCosts("900000,990000"))) == 6 && count(smmPXNewCosts(smmPXParseCosts("900000,900000"), smmPXParseCosts("900000"))) == 1, "purchases the ledger already holds are not taken twice; equal costs count apart");
	SmmPXBook b = smmPXReconcile(smmPXParseLots(""), 8, 0, 0, costs, 20261217);
	check(count(b.lots) == 8 && b.imported == 8 && b.held == 0 && b.assumed == 0 && smmPXCostOn(b.lots, 20261217) == 9720000, "eight bought and listed today: eight lots at their cost");
	b = smmPXReconcile(smmPXParseLots("20261227:1500000|20261228:900000"), 0, 1, 1, smmPXParseCosts(""), 20261228);
	check(count(b.lots) == 1 && b.gone == 1 && b.goneCarriedCost == 1500000 && b.held == 1, "first in, first out: yesterday's lot left the stock, today's is held");
	b = smmPXReconcile(smmPXParseLots(""), 2, 5, 0, smmPXParseCosts(""), 20261228);
	check(count(b.lots) == 2 && b.assumed == 2 && b.held == 0 && b.lots[0].day == 0 && b.lots[0].cost == 1000000, "pickaxes in the shop with no record: unsold at the assumed cost; inventory pickaxes (drops, tools) are not the ledger's");
	check(smmPXFormatLots(smmPXParseLots("20261227:1500000|bad|0:1000000")) == "20261227:1500000|0:1000000" && smmPXFormatCosts(smmPXParseCosts("900000,x,990000")) == "900000,990000", "the stored forms round-trip and skip what they do not recognise");
	check(smmPXNetAdjustFrom("", "", costs, 8, 0, 0, 20261217, 0) == 9720000, "the net gets back the cost of today's pickaxes still listed");
	check(smmPXNetAdjustFrom("20261227:1500000|20261228:900000", "900000", smmPXParseCosts(""), 1, 0, 0, 20261228, 0) == 900000 - 1500000, "a pickaxe from an earlier day sold today: only its margin is income");
	check(smmPXNetAdjustFrom("20261228:900000", "900000", smmPXParseCosts(""), 1, 0, 0, 20261228, 1500000) == 900000 - 1500000, "and once recorded it stays off");
	// close.spend keeps the books (Codex review, #473): a pickaxe sold after the ladder's last run but
	// before the close has its Meat in the next day's opening balance, so its cost is not taken off that day
	string staleLots = "20261227:1500000|20261228:900000";
	SmmPXClose pxClose = smmPXCloseFrom("act", staleLots, "900000", smmPXParseCosts(""), 1, 0, 0, 20261228, 0);
	check(pxClose.write && pxClose.lots == "20261228:900000" && pxClose.held == 0 && pxClose.bought == "900000" && pxClose.carriedSold == 1500000,
		"the close writes back the reconciled lots and records the sale: " + pxClose.lots + "/" + pxClose.carriedSold);
	check(smmPXNetAdjustFrom(pxClose.lots, pxClose.bought, smmPXParseCosts(""), 1, 0, pxClose.held, 20261228, pxClose.carriedSold) == smmPXNetAdjustFrom(staleLots, "900000", smmPXParseCosts(""), 1, 0, 0, 20261228, 0),
		"the sale day's net is the same before and after the close");
	check(smmPXNetAdjustFrom(staleLots, "", smmPXParseCosts(""), 1, 0, 0, 20261229, 0) == -1500000 && smmPXNetAdjustFrom(pxClose.lots, "", smmPXParseCosts(""), 1, 0, pxClose.held, 20261229, 0) == 0,
		"the next day: stale lots would charge the sold pickaxe again; the closed books charge nothing");
	pxClose = smmPXCloseFrom("off", "20261228:900000", "900000", smmPXParseCosts(""), 0, 0, 0, 20261228, 0);
	check(pxClose.write && pxClose.lots == "" && pxClose.carriedSold == 0 && smmPXNetAdjustFrom(pxClose.lots, "", smmPXParseCosts(""), 0, 0, 0, 20261229, 0) == 0,
		"a pickaxe bought and sold the same day leaves the books at the close (off, with stock on record), so the next day takes nothing off");
	pxClose = smmPXCloseFrom("act", "", "", costs, 8, 0, 0, 20261217, 0);
	check(pxClose.write && count(smmPXParseLots(pxClose.lots)) == 8 && pxClose.bought == "900000,990000,1080000,1170000,1260000,1350000,1440000,1530000"
		&& smmPXNetAdjustFrom(pxClose.lots, pxClose.bought, costs, 8, 0, pxClose.held, 20261217, 0) == 9720000, "purchases taken from the session log at the close are recorded once");
	check(!smmPXCloseFrom("report", "", "", costs, 8, 0, 0, 20261217, 0).write && !smmPXCloseFrom("off", "", "", costs, 8, 0, 0, 20261217, 0).write,
		"report or off with no stock on record: the close writes nothing, as the ladder's own run does");

	// --- the Dec 17 fixture: budget unchanged, no spending warning, no financial hold ---
	// Before the ladder: 30,000,000 liquid Meat; the day opened at 25,000,000; smmSpend
	// bought 1,000,000. Then the eight Dec 17 purchases (9,720,000) and their listing.
	string session = "buy 1 drum machine for 3400 each from shop #1733788 on 20261217\nYou acquire an item: drum machine\n" + dec17Log();
	SmmDPurchaseBooking booked = smmDBookPurchaseLog(session, 0, 0, 0, 0, true, "");
	check(booked.count == 1 && booked.total == 3400 && booked.operating == 3400, "the eight Uncle P lines are not operating spend; the drum machine is: " + booked.count + "/" + booked.total + "/" + booked.operating);
	SmmDPurchaseBooking alone = smmDBookPurchaseLog(dec17Log(), 0, 0, 0, 0, true, "");
	check(alone.count == 0 && alone.operating == 0, "the Dec 17 lines alone book nothing (they booked 23,400,000 before)");
	int netBefore = smmSpendNetFrom(30000000, 1000000, 25000000, 0);
	int netAfter = smmSpendNetFrom(30000000 - 9720000, 1000000, 25000000, smmPXNetAdjustFrom("", "", smmPXLogCosts(session), 8, 0, 0, 20261217, 0));
	check(netBefore == 6000000 && netAfter == netBefore, "the day's net is unchanged: " + netBefore + " -> " + netAfter);
	int budgetBefore = smmSpendAllowance(netBefore, 1000000, smmDBookPurchaseLog("buy 1 drum machine for 3400 each from shop #1733788 on 20261217\n", 0, 0, 0, 0, true, "").operating, 0, 0.5);
	int budgetAfter = smmSpendAllowance(netAfter, 1000000, booked.operating, 0, 0.5);
	check(budgetBefore == 1996600 && budgetAfter == budgetBefore, "the day's buying budget is unchanged: " + budgetBefore + " -> " + budgetAfter);
	string warning = smmDBudgetProblem(netAfter, 1000000, booked.operating, 0, 0.5);
	check(warning == "", "no spending warning: " + warning);
	check(smmDTFinancialHoldFrom("", warning, "20261217:1:1") == "", "_smm.daily.financialHold stays empty");
	// and without the ladder's ledger the same day was over the shared cap (Dec 17: "exceeds the shared cap by 13040017")
	check(smmDBudgetProblem(netAfter - 9720000, 1000000, smmDPurchaseTotal(smmDParsePurchases(session)), 0, 0.5) != "", "without its ledger the same log sets the hold");
	// coupons: only those between the ladder's own markers are its own
	string coupons = "> smmDaily pickaxe BEGIN 20261228-1-1\nbuy 1 post-holiday sale coupon for 20000 each from shop #555 on 20261228\nYou spent 20,000 Meat\n> smmDaily pickaxe END 20261228-1-1\n"
		+ "buy 1 post-holiday sale coupon for 21000 each from shop #556 on 20261228\n"
		+ "> smmDaily pickaxe BEGIN 20261228-2-3\nbuy 1 post-holiday sale coupon for 22000 each from shop #557 on 20261228\n";
	SmmDPurchaseBooking c = smmDBookPurchaseLog(coupons, 0, 0, 0, 0, true, "");
	check(c.count == 2 && c.operating == 43000, "a coupon inside a matched ladder segment is the ladder's; one outside or in a segment with no END is operating spend: " + c.operating);
	// KoLmafia's logprint writes " > smmDaily pickaxe BEGIN <id>" with a leading space (#304)
	string realCoupons = " > smmDaily pickaxe BEGIN 20261228-1-1\nbuy 1 post-holiday sale coupon for 20000 each from shop #555 on 20261228\n > smmDaily pickaxe END 20261228-1-1\n";
	SmmDPurchaseBooking rc = smmDBookPurchaseLog(realCoupons, 0, 0, 0, 0, true, "");
	check(rc.count == 0 && rc.operating == 0, "a coupon inside a real logprint ladder segment is the ladder's: " + rc.operating);

	// --- a coupon's cost from the session log (#696) ---
	// Tquilla's session log of 26 Dec 2026, lines 31487 to 31492
	string couponLine = "buy 1 post-holiday sale coupon for 39969 each from shop #1546607 on 20261226\n";
	string couponBegin = " > smmDaily pickaxe BEGIN 20261226-1-1\n";
	string couponEnd = " > smmDaily pickaxe END 20261226-1-1\n";
	string couponLog = couponBegin + "mallsearch \"post-holiday sale coupon\"\n\n" + couponLine
		+ "Preference _concoctionDatabaseRefreshes changed from 1270 to 1271\n" + couponEnd;
	check(smmDCPCouponLogCost(couponLog, "20261226-1-1") == 39969, "the real log gives the coupon's price: " + smmDCPCouponLogCost(couponLog, "20261226-1-1"));
	check(smmDCPCouponLogCost(couponLog.replace_string("\n", "\r\n"), "20261226-1-1") == 39969, "also with Windows line ends");
	check(smmDCPCouponLogCost(couponLog.replace_string(" > smm", "smm"), "20261226-1-1") == 39969, "also with bare markers");
	check(smmDCPCouponLogCost(couponLog.replace_string("39969", "39,969"), "20261226-1-1") == 39969, "also with a thousands comma");
	check(smmDCPCouponLogCost(couponLine + couponLog + couponLine + couponLog.replace_string("20261226-1-1", "20261226-2-2").replace_string("39969", "40000"), "20261226-1-1") == 39969,
		"lines outside the segment and in another one do not count");
	string [string] badCouponLogs = {
		"an empty log": "",
		"no BEGIN": couponLine + couponEnd,
		"no END": couponBegin + couponLine,
		"END before BEGIN": couponEnd + couponLine + couponBegin,
		"two BEGINs": couponBegin + couponBegin + couponLine + couponEnd,
		"two ENDs": couponBegin + couponLine + couponEnd + couponEnd,
		"the segment twice": couponLog + couponLog,
		"another segment's marker inside": couponBegin + " > smmDaily pickaxe BEGIN 20261226-1-2\n" + couponLine + couponEnd,
		"a longer segment name": couponLog.replace_string("20261226-1-1", "20261226-1-11"),
		"no buy line": couponBegin + couponEnd,
		"two buy lines": couponBegin + couponLine + couponLine + couponEnd,
		"two coupons": couponBegin + couponLine.replace_string("buy 1 post-holiday sale coupon", "buy 2 post-holiday sale coupons") + couponEnd,
		"another item": couponBegin + couponLine.replace_string("post-holiday sale coupon", "drum machine") + couponEnd,
		"not a mall shop": couponBegin + couponLine.replace_string("shop #1546607", "Uncle P's Antiques") + couponEnd,
		"a price of 0": couponBegin + couponLine.replace_string("39969", "0") + couponEnd,
		"a badly grouped price": couponBegin + couponLine.replace_string("39969", "3,99,69") + couponEnd,
		"a price too long": couponBegin + couponLine.replace_string("39969", "1234567890123456") + couponEnd
	};
	foreach why, log in badCouponLogs check(smmDCPCouponLogCost(log, "20261226-1-1") == 0, "no cost from " + why + ": " + smmDCPCouponLogCost(log, "20261226-1-1"));

	// limit 49,999; a coupon at 39,969 unless said otherwise; (Meat before, after, logged, coupons before, after)
	SmmDCPCouponCheck cc = smmDCPCouponCheckFrom(49999, 1000000, 960031, 39969, 0, 1);
	check(cc.ok && cc.paid == 39969 && !cc.disableCoupons && !cc.stop && cc.reason == "", "a plain coupon purchase is ok");
	cc = smmDCPCouponCheckFrom(49999, 1000000, 960031, 0, 2, 3);
	check(cc.ok && cc.paid == 39969, "with no log line, a fall in Meat within the limit is the cost, as before");
	int [int] couponSales = {0: 100, 1: 39969, 2: 1743455};
	foreach i, sale in couponSales {
		cc = smmDCPCouponCheckFrom(49999, 1000000, 960031 + sale, 39969, 0, 1);
		check(cc.ok && cc.paid == 39969 && !cc.disableCoupons && !cc.stop, "a store sale of " + sale + " leaves the logged price as the cost: " + cc.paid + " " + cc.reason);
	}
	cc = smmDCPCouponCheckFrom(49999, 1000000, 950001, 49999, 0, 1);
	check(cc.ok && cc.paid == 49999, "a coupon at the limit is ok");
	cc = smmDCPCouponCheckFrom(49999, 1000000, 950000, 0, 0, 1);
	check(!cc.ok && cc.disableCoupons && cc.stop, "Meat fell by more than the limit: stop");
	cc = smmDCPCouponCheckFrom(49999, 1000000, 990000, 60000, 0, 1);
	check(!cc.ok && cc.disableCoupons && cc.stop, "a logged price over the limit, hidden by a sale: stop");
	cc = smmDCPCouponCheckFrom(49999, 1000000, 955000, 39969, 0, 1);
	check(!cc.ok && cc.disableCoupons && cc.stop, "Meat fell by more than the logged price: stop");
	foreach i, sale in couponSales if (sale >= 39969) {
		cc = smmDCPCouponCheckFrom(49999, 1000000, 960031 + sale, 0, 0, 1);
		check(!cc.ok && cc.disableCoupons && cc.stop, "a sale of " + sale + " and no log line to confirm the cost: stop");
	}
	cc = smmDCPCouponCheckFrom(49999, 1000000, 1000000, 0, 0, 0);
	check(!cc.ok && cc.disableCoupons && !cc.stop, "no coupon and nothing spent: no more coupons, no stop");
	cc = smmDCPCouponCheckFrom(49999, 1000000, 1500000, 0, 0, 0);
	check(!cc.ok && cc.disableCoupons && !cc.stop && cc.reason.contains_text("rose by 500000"), "nor when a store sale raised Meat: " + cc.reason);
	cc = smmDCPCouponCheckFrom(49999, 1000000, 1000000, 39969, 0, 0);
	check(!cc.ok && cc.disableCoupons && cc.stop, "no coupon but a purchase was logged: stop");
	cc = smmDCPCouponCheckFrom(49999, 1000000, 960031, 0, 0, 0);
	check(!cc.ok && cc.disableCoupons && cc.stop, "no coupon but Meat fell: stop");
	cc = smmDCPCouponCheckFrom(49999, 1000000, 960031, 39969, 0, 2);
	check(!cc.ok && cc.disableCoupons && cc.stop, "two coupons: stop");
	cc = smmDCPCouponCheckFrom(49999, 1000000, 1000000, 0, 1, 0);
	check(!cc.ok && cc.disableCoupons && cc.stop, "a coupon fewer: stop");

	// --- whole ladder runs against the stand-in ----------------------------------------
	boolean oldTest = smmDTestMode;
	try {
		smmDTestMode = true;
		smmDCPTestIo = "fxIo";

		// off: nothing at all
		fxNewDay("off");
		check(smmDCPReady().contains_text("is off") && smmDCPMode() == "off", "off by default: the task is not ready");

		// off with stock still on the ledger: its books are kept until it sells, nothing else
		fxNewDay("off");
		smmDTestProps[kSmmPXLotsKey] = "20261227:1500000";
		smmDTestProps[kSmmDCPSaleSeenKey] = "0:0";
		fxInShop = 0; // it sold
		check(!smmDCPReady().contains_text("is off"), "off with stock on the ledger: the task runs to keep the books");
		SmmDCPRun r = smmDCPLadder("off");
		check(smmDGet(kSmmPXLotsKey) == "" && smmDGet(kSmmPXCarriedSoldKey) == "1500000" && !fxCalled("shop") && !fxCalled("mallsearch") && !fxCalled("buy") && !fxCalled("reprice") && !fxCalled("list"),
			"off: the sale is recorded once and nothing is read, bought, repriced or listed: " + smmDGet(kSmmPXLotsKey) + "/" + smmDGet(kSmmPXCarriedSoldKey));
		check(smmPXNetAdjustFrom(smmDGet(kSmmPXLotsKey), "", smmPXParseCosts(""), 0, 0, 0, 20261228, smmDGet(kSmmPXCarriedSoldKey).to_int()) == -1500000
			&& smmPXNetAdjustFrom(smmDGet(kSmmPXLotsKey), "", smmPXParseCosts(""), 0, 0, 0, 20261229, 0) == 0, "the cost comes off the sale day's net once, and off no later day's");
		clear(smmDTestProps);
		smmDTestProps["smm.daily.crimboPickaxeResale"] = "off";
		check(smmDCPReady().contains_text("is off"), "off with an empty ledger: the task does not run");

		// report: decides and logs, sends no purchase request, uses no coupon, lists nothing
		fxNewDay("report");
		fxCouponPrice = 20000;
		r = smmDCPLadder("report");
		check(r.bought == 11 && r.coupons == 11 && r.rung == 0, "report with coupons: would buy 11 (the plan's '11 buys'): " + r.bought + "/" + r.coupons + " " + r.ended);
		check(!fxCalled("buy") && !fxCalled("couponbuy") && !fxCalled("couponuse") && !fxCalled("list") && !fxCalled("reprice") && !fxCalled("logmark") && !fxCalled("unmanage"),
			"report makes no purchase request, buys or uses no coupon, lists and reprices nothing");
		check(fxMeat == 50000000 && fxHave == 0 && smmDGet(kSmmPXLotsKey) == "" && smmDGet(kSmmPXBoughtKey) == "" && smmDGet(kSmmDCPCarriedKey) == "", "report changes no Meat, stock or ledger");
		check(smmDGet(kSmmDCPReportKey).contains_text("[report]") && smmDGet(kSmmDCPReportKey).contains_text("would buy 11"), "report leaves its line for smmdaily decisions: " + smmDGet(kSmmDCPReportKey));
		check(fxNoted("mall price searched 1900000 (Uncle P's own offer left out; KoLmafia's cached price before the search, which may be that offer: 1950000)"), "each run logs the price searched and the price cached before it");
		fxNewDay("report");
		r = smmDCPLadder("report");
		check(r.bought == 8 && r.outlay == 9720000 && r.coupons == 0, "report without coupons: would buy 8 for 9,720,000 (Dec 17's eight)");

		// act, no coupons: 8 purchases, each checked, all listed at the ask
		fxNewDay("act");
		r = smmDCPLadder("act");
		check(r.bought == 8 && r.outlay == 9720000 && fxMeat == 50000000 - 9720000 && fxRung == 8, "act buys one at a time while the price shown <= 0.87 x 1,850,000: 8 for 9,720,000: " + r.bought + " " + r.ended);
		check(r.ended.contains_text("1620000") && smmDGet(kSmmDCPStopKey) == "", "it ends at the ninth rung (1,620,000) with no stop");
		check(r.listed == 8 && fxInShop == 8 && fxHave == 0 && fxShopPrice == 1899999 && r.ask == 1899999, "the eight are listed at the ask (mall - 1 over a flat week's 1,870,000)");
		check(smmDGet(kSmmPXBoughtKey) == "900000,990000,1080000,1170000,1260000,1350000,1440000,1530000" && count(smmPXParseLots(smmDGet(kSmmPXLotsKey))) == 8 && smmDGet(kSmmPXHeldKey) == "0", "the ledger holds each purchase at what it cost");
		int buys = 0;
		foreach i, c in fxCalls if (c == "buy") buys += 1;
		int reads = 0;
		foreach i, c in fxCalls if (c == "shop") reads += 1;
		check(buys == 8 && reads == 9, "the shop is read before every purchase (and once after the last): " + reads + " reads, " + buys + " buys");
		check(smmDCPPnlLines()[0].contains_text("bought 8 for 9720000") && smmDCPPnlLines()[2].contains_text("float used 9720000 of 14000000"), "the P&L books the buys and the position: " + smmDCPPnlLines()[0] + " | " + smmDCPPnlLines()[2]);
		// the same day again (the runner's second pass): nothing more to buy, nothing bought twice
		r = smmDCPLadder("act");
		check(r.bought == 0 && r.rung == 8 && count(smmPXParseLots(smmDGet(kSmmPXLotsKey))) == 8, "a second run the same day carries on from rung 8 and buys nothing more");

		// act with coupons: 11 purchases and 11 coupons inside the float
		fxNewDay("act");
		fxCouponPrice = 20000;
		r = smmDCPLadder("act");
		check(r.bought == 11 && r.coupons == 11 && r.couponMeat == 220000 && r.outlay == 13200000, "with coupons: 11 for 13,200,000 plus 220,000 of coupons: " + r.bought + "/" + r.coupons + "/" + r.outlay + " " + r.ended);
		check(smmDGet(kSmmDCPCouponsKey) == "11:220000", "the coupons are on the ladder's ledger");
		check(smmDCPPnlLines()[0].contains_text("coupons 11 for 220000") && smmDCPPnlLines()[2].contains_text("float used 13420000"), "the P&L books the coupons");

		// a sale in our own shop during every coupon purchase: smaller than, equal to and larger than its price (#696)
		int [int] couponRunSales = {0: 100, 1: 20000, 2: 1743455};
		foreach i, sale in couponRunSales {
			fxNewDay("act");
			fxCouponPrice = 20000;
			fxSaleDuringCoupon = sale;
			r = smmDCPLadder("act");
			check(r.bought == 11 && r.coupons == 11 && r.couponMeat == 220000 && r.outlay == 13200000 && smmDGet(kSmmDCPCouponsKey) == "11:220000",
				"a sale of " + sale + " during each coupon purchase: all 11 pickaxes and coupons, at their exact cost: " + r.bought + "/" + r.coupons + "/" + smmDGet(kSmmDCPCouponsKey) + " " + r.ended);
			check(smmDGet(kSmmDCPCouponsOffKey) == "" && smmDGet(kSmmDCPStopKey) == "" && !fxNoted("ALERT"), "coupons stay on and nothing stops: " + smmDGet(kSmmDCPCouponsOffKey) + "/" + smmDGet(kSmmDCPStopKey));
			check(fxMeat == 50000000 - 13420000 + 11 * sale, "the stand-in's Meat holds the sales of " + sale + ": " + fxMeat);
			check(fxNoted("confirmed 20000 Meat paid for the coupon, but Meat on hand " + (sale > 20000 ? "rose by " + (sale - 20000) : "fell by only " + (20000 - sale))), "the net change in Meat is logged");
			check(smmDBookPurchaseLog(fxSessionLog, 0, 0, 0, 0, true, "").operating == 0, "none of the coupons is operating spend");
		}
		// a coupon over the limit, seen in Meat or hidden by a sale: no more coupons, and the ladder stops
		int [int] hidingSales = {0: 0, 1: 60000};
		foreach i, sale in hidingSales {
			fxNewDay("act");
			fxCouponPrice = 20000;
			fxCouponOvercharge = 40000;
			fxSaleDuringCoupon = sale;
			r = smmDCPLadder("act");
			check(r.bought == 0 && !fxCalled("buy") && !fxCalled("couponuse") && smmDGet(kSmmDCPCouponsOffKey).contains_text("more than the limit") && smmDGet(kSmmDCPStopKey).contains_text("more than the limit")
				&& r.ended == "coupon purchase not as expected" && fxNoted("ALERT"), "a coupon at 60,000 with a sale of " + sale + " stops the ladder with an alert: " + smmDGet(kSmmDCPStopKey));
		}
		// a sale as large as the price and no line in the log: the cost cannot be confirmed
		fxNewDay("act");
		fxCouponPrice = 20000;
		fxSaleDuringCoupon = 20000;
		fxSkipCouponLog = true;
		r = smmDCPLadder("act");
		check(r.bought == 0 && smmDGet(kSmmDCPCouponsOffKey) != "" && smmDGet(kSmmDCPStopKey).contains_text("no cost to confirm") && fxNoted("ALERT"), "a coupon with no confirmed cost stops the ladder: " + smmDGet(kSmmDCPStopKey));
		// the cheap coupons sell out before the purchase, and something sells in our shop meanwhile
		fxNewDay("act");
		fxCouponPrice = 20000;
		fxCouponPriceAtBuy = 60000;
		fxSaleDuringCoupon = 1743455;
		r = smmDCPLadder("act");
		int couponTries = 0;
		foreach i, c in fxCalls if (c.starts_with("couponbuy")) couponTries += 1;
		check(couponTries == 1 && r.coupons == 0 && smmDGet(kSmmDCPCouponsKey) == "" && smmDGet(kSmmDCPCouponsOffKey).contains_text("no coupon arrived") && smmDGet(kSmmDCPStopKey) == "" && !fxNoted("ALERT"),
			"no coupon bought while Meat rose: coupons off, no stop: " + couponTries + " " + smmDGet(kSmmDCPCouponsOffKey) + "/" + smmDGet(kSmmDCPStopKey));
		check(r.bought == 8 && r.outlay == 9720000, "and the ladder carries on without coupons: " + r.bought + " " + r.ended);

		// the float counts coupons in report as in act (Codex review, #473): 11 pickaxes (13,200,000)
		// and 11 coupons (220,000) do not fit in 13,300,000, so both stop at 10
		fxNewDay("act");
		fxCouponPrice = 20000;
		smmDTestProps["smm.daily.crimboPickaxeFloat"] = "13300000";
		r = smmDCPLadder("act");
		int actBought = r.bought;
		fxNewDay("report");
		fxCouponPrice = 20000;
		smmDTestProps["smm.daily.crimboPickaxeFloat"] = "13300000";
		r = smmDCPLadder("report");
		check(actBought == 10 && r.bought == actBought && r.coupons == 10, "report predicts what act buys when coupons meet the float: act " + actBought + ", report " + r.bought + "/" + r.coupons + " " + r.ended);

		// Black Day already active at the first read: the first purchase uses it, the rest buy coupons (Codex review, #473)
		fxNewDay("act");
		fxCouponPrice = 20000;
		fxBlackDay = true;
		r = smmDCPLadder("act");
		check(r.bought == 11 && r.coupons == 10 && r.outlay == 13200000, "act with Black Day already on: 11 at the discounted prices, 10 coupons: " + r.bought + "/" + r.coupons + "/" + r.outlay + " " + r.ended);
		fxNewDay("report");
		fxCouponPrice = 20000;
		fxBlackDay = true;
		r = smmDCPLadder("report");
		check(r.bought == 11 && r.coupons == 10 && r.outlay == 13200000, "report with Black Day already on: the same: " + r.bought + "/" + r.coupons + "/" + r.outlay + " " + r.ended);

		// a coupon that takes nothing off: no more coupons today, one alert, the ladder carries on without
		fxNewDay("act");
		fxCouponPrice = 20000;
		fxInertCoupon = true;
		r = smmDCPLadder("act");
		check(r.coupons == 1 && smmDGet(kSmmDCPCouponsOffKey).contains_text("Villa") && fxNoted("ALERT: a sale coupon did not take 10% off") && smmDGet(kSmmDCPStopKey) == "",
			"a coupon that did not lower the Villa price turns coupons off for the day with an alert: " + smmDGet(kSmmDCPCouponsOffKey));
		check(r.bought == 8 && r.outlay == 9720000, "and the ladder carries on without coupons: " + r.bought);

		// a purchase that costs more than the price shown: stop for the day, with an alert
		fxNewDay("act");
		fxOvercharge = 10000;
		fxOverchargeAt = 3;
		r = smmDCPLadder("act");
		check(r.bought == 3 && smmDGet(kSmmDCPStopKey).contains_text("Meat fell by 1090000") && r.ended.contains_text("purchase check failed"), "Meat fell by more than the price shown on the third purchase: the ladder stops: " + smmDGet(kSmmDCPStopKey));
		check(fxNoted("ALERT"), "with one alert");
		check(count(smmPXParseLots(smmDGet(kSmmPXLotsKey))) == 3 && smmDGet(kSmmPXBoughtKey) == "900000,990000,1090000", "what happened is recorded at what it cost");
		r = smmDCPLadder("act");
		check(r.bought == 0 && r.ended.contains_text("stopped for the day") && fxRung == 3, "and buys nothing more that day");

		// 26 Dec 2026 (#695): a 100-Meat sale in our own shop during the 850,000 purchase
		string cheapRungs = "850000,935000,1020000,1105000,1190000,1275000,1360000,1445000,1530000";
		int [int] saleSizes = {0: 100, 1: 1743455}; // the second: Meat on hand rose during the purchase
		foreach i, sale in saleSizes {
			fxNewDay("act");
			fxVilla = 85000000;
			fxSaleDuringBuy = sale;
			fxSaleDuringBuyAt = 1;
			r = smmDCPLadder("act");
			check(r.bought == 9 && r.outlay == 10710000 && r.ended.contains_text("0.87 x") && smmDGet(kSmmDCPStopKey) == "" && !fxNoted("ALERT"),
				"a sale of " + sale + " during a purchase does not stop the ladder: " + r.bought + "/" + r.outlay + " " + r.ended);
			check(fxMeat == 50000000 - 10710000 + sale, "the stand-in's Meat holds the sale of " + sale + ": " + fxMeat);
			check(smmDGet(kSmmPXBoughtKey) == cheapRungs && smmDGet(kSmmPXLotsKey) == "20261228:" + cheapRungs.replace_string(",", ":p:l|20261228:") + ":p:l",
				"each pickaxe is on record at the price paid: " + smmDGet(kSmmPXBoughtKey) + " / " + smmDGet(kSmmPXLotsKey));
			check(fxNoted("confirmed 850000 Meat paid, but Meat on hand fell by only " + (850000 - sale)), "the smaller fall in Meat is logged");
			// the session log has the same purchases: the close, a later run and a sale count none twice
			fxClose(fxBuyLog);
			check(smmDGet(kSmmPXBoughtKey) == cheapRungs && count(smmPXParseLots(smmDGet(kSmmPXLotsKey))) == 9, "the close takes no purchase from the session log again: " + smmDGet(kSmmPXBoughtKey));
			fxSessionLog = fxBuyLog;
			fxInShop -= 1;
			r = smmDCPLadder("act");
			fxInShop -= 1;
			fxClose(fxBuyLog);
			check(r.bought == 0 && smmDGet(kSmmPXBoughtKey) == cheapRungs && count(smmPXParseLots(smmDGet(kSmmPXLotsKey))) == 7, "nor do a later run and a close after two have sold: " + smmDGet(kSmmPXBoughtKey));
			check(smmDCPPnlLines()[0].contains_text("bought 9 for 10710000 Meat") && smmDCPPnlLines()[2].contains_text("7 unsold at cost 8925000"), "the P&L counts each purchase once: " + smmDCPPnlLines()[0] + " | " + smmDCPPnlLines()[2]);
		}
		// the same sale when the answer does not say what was spent: stop, with an alert
		fxNewDay("act");
		fxSaleDuringBuy = 100;
		fxSaleDuringBuyAt = 1;
		fxBuyHtml = "You acquire an item: <b>Crimbonium pickaxe</b>";
		r = smmDCPLadder("act");
		check(r.bought == 1 && fxBuys == 1 && smmDGet(kSmmDCPStopKey).contains_text("Meat fell by 899900") && smmDGet(kSmmDCPStopKey).contains_text("no 'You spent'") && fxNoted("ALERT"),
			"Meat fell by less with no 'You spent': the ladder stops: " + smmDGet(kSmmDCPStopKey));
		// an overcharge that a sale makes up for exactly: stop, and the charge is what is recorded
		fxNewDay("act");
		fxOvercharge = 10000;
		fxOverchargeAt = 2;
		fxSaleDuringBuy = 10000;
		fxSaleDuringBuyAt = 2;
		r = smmDCPLadder("act");
		check(r.bought == 2 && smmDGet(kSmmDCPStopKey).contains_text("the shop charged 1000000, not the price shown (990000)") && fxNoted("ALERT"), "an overcharge hidden by a sale still stops the ladder: " + smmDGet(kSmmDCPStopKey));
		fxClose(fxBuyLog);
		check(smmDGet(kSmmPXBoughtKey) == "900000,1000000" && smmDCPPnlLines()[0].contains_text("bought 2 for 1900000"), "at what it cost, counted once: " + smmDGet(kSmmPXBoughtKey));

		// an unrecognised page: no purchase, a stop, an alert
		fxNewDay("act");
		fxBrokenPage = true;
		r = smmDCPLadder("act");
		check(r.bought == 0 && !fxCalled("buy") && smmDGet(kSmmDCPStopKey).contains_text("not recognised") && fxNoted("ALERT"), "an unrecognised page fails closed: no purchase, one alert");

		// the float: 5,000,000 allows four (900k + 990k + 1,080k + 1,170k = 4,140,000)
		fxNewDay("act");
		smmDTestProps["smm.daily.crimboPickaxeFloat"] = "5000000";
		r = smmDCPLadder("act");
		check(r.bought == 4 && r.outlay == 4140000 && r.ended.contains_text("the float"), "the float caps today's outlay: " + r.bought + " " + r.ended);

		// three unsold from an earlier day at 1,000,000 each: they are repriced first, the
		// rung test looks three rungs up (5 buys), and the float counts their cost
		fxNewDay("act");
		smmDTestProps[kSmmPXLotsKey] = "20261227:1000000|20261227:1000000|20261227:1000000";
		smmDTestProps[kSmmDCPSaleSeenKey] = "0:0";
		fxInShop = 3;
		fxShopPrice = 2100000;
		r = smmDCPLadder("act");
		check(fxCalled("reprice 1899999") && fxCalls[0] != "buy", "unsold pickaxes are repriced to the ask first");
		check(r.bought == 5 && r.outlay == 5400000, "today's buys = the rungs the test allows (8) less the unsold (3): " + r.bought + " " + r.ended);
		check(smmDGet(kSmmDCPCarriedKey) == "3", "the unsold count at the day's first run is kept for the day");
		// a lot at the price the search found (our own may be that unit) is not undercut by 1 each run
		fxNewDay("act");
		smmDTestProps[kSmmPXLotsKey] = "20261227:1000000";
		fxInShop = 1;
		fxShopPrice = 1900000;
		r = smmDCPLadder("act");
		check(!fxCalled("reprice"), "a lot at the searched mall price is left alone");
		// but an ask above the mall price (steady, yesterday's average higher) still reprices it (pre-review, #473)
		fxNewDay("act");
		fxPricegun = pricegunJson("2026-12-24=1950000.0,2026-12-25=1950000.0,2026-12-26=1950000.0,2026-12-27=1950000.0");
		smmDTestProps[kSmmPXLotsKey] = "20261227:1000000";
		fxInShop = 1;
		fxShopPrice = 1900000;
		r = smmDCPLadder("act");
		check(r.ask == 1950000 && fxCalled("reprice 1950000"), "a lot at the mall price goes up to an ask above it: " + r.ask);
		// and a lot already at the ask is left as it is
		fxNewDay("act");
		smmDTestProps[kSmmPXLotsKey] = "20261227:1000000";
		fxInShop = 1;
		fxShopPrice = 1899999;
		r = smmDCPLadder("act");
		check(!fxCalled("reprice") && fxNoted("already at the ask"), "a lot already at the ask is left alone");

		// after the closing notice: only when the previous day's sold out
		fxNewDay("act");
		smmDTestProps["smm.daily.crimboPickaxeClosingNotice"] = "true";
		smmDTestProps[kSmmPXLotsKey] = "20261227:1000000";
		fxInShop = 1;
		fxShopPrice = 1899999;
		r = smmDCPLadder("act");
		check(r.bought == 0 && !fxCalled("shop") && r.ended.contains_text("closing notice"), "after the closing notice with one unsold: nothing bought, Uncle P not read");
		fxNewDay("act");
		smmDTestProps["smm.daily.crimboPickaxeClosingNotice"] = "true";
		r = smmDCPLadder("act");
		check(r.bought == 8, "after the closing notice with yesterday's sold out: the ladder buys");

		// #809: phase.closeOn blocks fresh Uncle P's buys (even with no notice and carried == 0),
		// while still settling sales, repricing shop lots, and listing held carried pickaxes
		fxNewDay("act");
		fxToday = 20270102; // Jan 2 fallback closeOn, no notice posted, carried == 0
		r = smmDCPLadder("act");
		check(r.bought == 0 && !fxCalled("shop") && !fxCalled("buy") && !fxCalled("discountpants") && r.ended.contains_text("closing phase"),
			"Jan 2 closeOn blocks fresh Uncle P buys with no notice and carried == 0: " + r.ended);

		// Dated closing notice on Dec 28 -> closeOn active -> blocks fresh buys even with carried == 0
		fxNewDay("act");
		fxToday = 20261228;
		smmDTestProps["smm.daily.crimboClosingNotice"] = "20261228";
		r = smmDCPLadder("act");
		check(r.bought == 0 && !fxCalled("shop") && !fxCalled("buy") && r.ended.contains_text("closing phase"),
			"dated closing notice starts closeOn and blocks fresh buys even when carried == 0: " + r.ended);

		// Jan 2 closeOn with already-carried pickaxes (1 sold, 1 in shop needing reprice, 1 held unlisted):
		// reconciles sale, reprices shop lot, lists held pickaxe, buys 0 fresh pickaxes
		fxNewDay("act");
		fxToday = 20270102;
		smmDTestProps[kSmmPXLotsKey] = "20261231:900000:p:l|20261231:990000:p:l|20261231:1080000:p:h";
		smmDTestProps[kSmmPXHeldKey] = "1";
		smmDTestProps[kSmmDCPUnlistedKey] = "1";
		smmDTestProps[kSmmDCPSaleSeenKey] = "0:0";
		fxInShop = 1; // 1 of the 2 listed lots sold
		fxHave = 1;   // 1 held lot ready to list
		fxShopPrice = 2100000;
		fxShopLog = "1: 01/02/27 05:00:00 Buyer bought 1 (Crimbonium pickaxe) for 1,900,000 Meat.";
		r = smmDCPLadder("act");
		check(r.bought == 0 && !fxCalled("shop") && !fxCalled("buy") && r.ended.contains_text("closing phase"),
			"closeOn with carried stock buys 0 fresh pickaxes: " + r.ended);
		check(smmDGet(kSmmPXCarriedSoldKey) == "900000" && fxCalled("reprice 1899999") && r.listed == 1 && fxInShop == 2 && fxHave == 0 && smmDGet(kSmmPXHeldKey) == "0",
			"closeOn still settles sales, reprices shop stock, and lists held carried pickaxes: sold=" + smmDGet(kSmmPXCarriedSoldKey) + " listed=" + r.listed + " inShop=" + fxInShop);
		fxToday = 20261228;

		// the last game day: nothing
		fxNewDay("act");
		fxToday = 20270108;
		r = smmDCPLadder("act");
		check(r.bought == 0 && !fxCalled("shop") && r.ended.contains_text("last game day"), "none on the last game day");
		fxToday = 20261228;

		// the first read carries on from the game's own rung (two bought by hand earlier today)
		fxNewDay("act");
		fxRung = 2;
		r = smmDCPLadder("act");
		check(r.rung == 2 && r.bought == 6 && fxNoted("rung j 2") && fxNoted("the two differ"), "the first read logs j and carries on from that rung: " + r.rung + "/" + r.bought);

		// report checks the Meat reserve too (read only)
		fxNewDay("report");
		fxMeat = 3000000;
		r = smmDCPLadder("report");
		check(r.bought == 2 && fxMeat == 3000000 && r.ended.contains_text("Meat reserve"), "report stops where act would at the Meat reserve: " + r.bought + " " + r.ended);

		// a listing that could not take every unlisted pickaxe keeps the rest on record
		fxNewDay("act");
		smmDTestProps[kSmmDCPUnlistedKey] = "3";
		smmDTestProps[kSmmPXHeldKey] = "3";
		smmDTestProps[kSmmPXLotsKey] = "20261227:1000000|20261227:1000000|20261227:1000000";
		smmDTestProps["smm.daily.crimboPickaxeFloat"] = "1";
		fxHave = 2;
		r = smmDCPLadder("act");
		check(r.bought == 0 && r.listed == 2 && smmDGet(kSmmDCPUnlistedKey) == "" && fxInShop == 2, "two in inventory of three on record: the third left the stock, so both are listed and none stays on record as unlisted: " + r.listed + "/" + smmDGet(kSmmDCPUnlistedKey));
		// a stale unlisted count never lists a pickaxe bought by hand (pre-review, #473)
		fxNewDay("act");
		smmDTestProps[kSmmDCPUnlistedKey] = "2";
		smmDTestProps[kSmmPXHeldKey] = "0";
		smmDTestProps["smm.daily.crimboPickaxeFloat"] = "1";
		fxSessionLog = "buy 1 Crimbonium pickaxe for 900000 each from Uncle P's Antiques\nYou spent 900,000 Meat\nYou acquire an item: Crimbonium pickaxe\n";
		fxHave = 1;
		r = smmDCPLadder("act");
		check(r.listed == 0 && !fxCalled("list") && fxHave == 1 && smmDGet(kSmmDCPUnlistedKey) == "" && smmDGet(kSmmPXHeldKey) == "1", "the hand-bought pickaxe stays in inventory: " + r.listed + "/" + smmDGet(kSmmDCPUnlistedKey));
		// no fresh shop read: the books are left alone and nothing is bought (pre-review, #473)
		fxNewDay("act");
		fxRefreshFails = true;
		smmDTestProps[kSmmPXLotsKey] = "20261227:1000000";
		fxInShop = 0;
		r = smmDCPLadder("act");
		check(r.bought == 0 && !fxCalled("shop") && !fxCalled("shoplog") && smmDGet(kSmmPXLotsKey) == "20261227:1000000" && smmDGet(kSmmPXCarriedSoldKey) == "" && r.ended.contains_text("did not refresh"),
			"a failed shop refresh leaves the books and buys nothing: " + r.ended);

		// the Meat reserve: never under it
		fxNewDay("act");
		fxMeat = 3000000;
		r = smmDCPLadder("act");
		check(r.bought == 2 && fxMeat >= fxReserve && r.ended.contains_text("Meat reserve"), "the ladder keeps the Meat reserve: " + r.bought + " " + r.ended);

		// a Buy button greyed because the Meat on hand cannot pay is no stop (pre-review, #473)
		fxNewDay("act");
		fxMeat = 3000000;
		fxReserve = 0;
		r = smmDCPLadder("act");
		check(r.bought == 3 && fxMeat == 30000 && r.ended.contains_text("Meat reserve") && smmDGet(kSmmDCPStopKey) == "" && !fxNoted("ALERT"),
			"the page after the last affordable purchase greys the next rung: the run ends there with no stop or alert: " + r.bought + " " + r.ended + " " + smmDGet(kSmmDCPStopKey));
		fxNewDay("act");
		fxMeat = 500000;
		fxReserve = 0;
		r = smmDCPLadder("act");
		check(r.bought == 0 && r.rung == 0 && smmDGet(kSmmDCPStopKey) == "" && !fxNoted("ALERT"), "a first read greyed for want of Meat buys nothing and does not stop the day: " + r.ended);
		fxNewDay("act");
		fxForceDisabled = true;
		r = smmDCPLadder("act");
		check(r.bought == 0 && !fxCalled("buy") && smmDGet(kSmmDCPStopKey).contains_text("disabled") && fxNoted("ALERT"), "a Buy button disabled with the Meat to pay stops the day with an alert: " + smmDGet(kSmmDCPStopKey));

		// 24 Dec's search (#576): the reference and the ask come from the players' 1,600,000
		fxNewDay("act");
		fxSearch = dec24Search();
		fxCached = 950000;
		fxInShop = 2;
		fxShopPrice = 1700000;
		fxPricegun = pricegunJson("2026-12-24=2300000.0,2026-12-25=2100000.0,2026-12-26=1900000.0,2026-12-27=1700000.0"); // falling: the ask is mall - 1
		smmDTestProps[kSmmPXLotsKey] = "20261228:900000|20261228:990000";
		r = smmDCPLadder("act");
		check(r.reference == 1600000 && r.ask == 1599999 && fxShopPrice == 1599999, "Uncle P's 950,000 is neither the reference nor the ask: " + r.reference + "/" + r.ask + "/" + fxShopPrice);
		check(r.bought == 6 && r.ended.contains_text("0.87 x 1600000"), "0.87 x 1,600,000 = 1,392,000 allows 6 (up to 1,350,000): " + r.bought + " " + r.ended);
		check(smmDGet(kSmmDCPickaxeMallKey) == "1600000" && smmDCPickaxeMall() == 1600000, "the price is kept for the day's other readers, which send no search of their own");
		fxNewDay("report");
		fxSearch = "  16,777,215 @ 950,000 meat\n";
		r = smmDCPLadder("report");
		check(r.reference == 0 && r.ask == 0 && r.bought == 0 && smmDGet(kSmmDCPickaxeMallKey) == "" && r.ended.contains_text("no mall price"), "only his offer: no mall price, nothing bought or listed: " + r.ended);

		// a falling market: the ask is mall - 1 and the buy test uses the realised sale
		fxNewDay("act");
		fxShopLog = "9: 12/27/26 23:00:00 Buyer bought 1 (Crimbonium pickaxe) for 1,700,000 Meat.";
		r = smmDCPLadder("act");
		check(r.reference == 1700000 && r.bought == 7, "the last realised sale (1,700,000) is the lowest of the three: 0.87 x 1,700,000 = 1,479,000 allows 7 (up to 1,440,000): " + r.reference + "/" + r.bought);

		// smmdaily decisions prints the stored state, read only
		string [int] lines = smmDCPDecisionLines();
		check(lines[0].contains_text("crimboPickaxeResale = act") && lines[1].contains_text("pickaxe ladder [act]") && lines[2].contains_text("stopped today: no"), "decisions shows the setting, the last run and any stop: " + lines[0] + " | " + lines[1]);

		// #718: NPC-store discount pants (-5%) pure selection, act equip/restore, report simulation
		check(smmDCPIsDiscountPants("designer sweatpants") && smmDCPIsDiscountPants("replica designer sweatpants") && smmDCPIsDiscountPants("Travoltan trousers") && !smmDCPIsDiscountPants("cargo cultist shorts") && !smmDCPIsDiscountPants(""),
			"smmDCPIsDiscountPants recognises the three KoLmafia discount pants");
		check(smmDCPChooseDiscountPants("designer sweatpants", false, true, true, true) == "", "already wearing designer sweatpants -> no swap");
		check(smmDCPChooseDiscountPants("Travoltan trousers", false, true, false, true) == "", "already wearing Travoltan trousers -> no swap");
		check(smmDCPChooseDiscountPants("Greatest American Pants", true, true, true, true) == "", "Greatest American Pants with active superpower -> no swap");
		check(smmDCPChooseDiscountPants("Greatest American Pants", false, true, false, false) == "designer sweatpants", "Greatest American Pants without active superpower -> swap allowed");
		check(smmDCPChooseDiscountPants("cargo cultist shorts", true, true, false, false) == "designer sweatpants", "non-GAP pants with Super Vision (e.g. cargo) -> swap allowed");
		check(smmDCPChooseDiscountPants("cargo cultist shorts", false, true, true, true) == "designer sweatpants", "priority: designer sweatpants first");
		check(smmDCPChooseDiscountPants("cargo cultist shorts", false, false, true, true) == "replica designer sweatpants", "priority: replica designer sweatpants second");
		check(smmDCPChooseDiscountPants("cargo cultist shorts", false, false, false, true) == "Travoltan trousers", "priority: Travoltan trousers third");
		check(smmDCPChooseDiscountPants("cargo cultist shorts", false, false, false, false) == "", "none owned -> empty");

		// act & report mode: Greatest American Pants with active superpower stays equipped and report matches
		fxNewDay("act");
		fxVilla = 95000000;
		fxPants = "Greatest American Pants";
		fxGapSuperpower = true;
		fxDiscountPants = "designer sweatpants";
		r = smmDCPLadder("act");
		check(r.bought == 7 && !fxCalled("equippants") && fxPants == "Greatest American Pants" && fxVilla == 95000000,
			"act keeps Greatest American Pants on while a superpower is active: " + r.bought + "/" + fxPants);
		fxNewDay("report");
		fxVilla = 95000000;
		fxPants = "Greatest American Pants";
		fxGapSuperpower = true;
		fxDiscountPants = "designer sweatpants";
		r = smmDCPLadder("report");
		check(r.bought == 7 && !fxCalled("equippants") && !fxNoted("would equip"),
			"report also suppresses discount pants while GAP superpower is active: " + r.bought);

		// act mode: restore failure records alert while preserving purchase accounting
		fxNewDay("act");
		fxVilla = 95000000;
		fxPants = "cargo cultist shorts";
		fxDiscountPants = "designer sweatpants";
		fxRestoreFails = true;
		r = smmDCPLadder("act");
		check(r.bought == 8 && r.outlay == 9720000 && fxPants == "designer sweatpants" && fxVilla == 90000000 && fxNoted("ALERT: could not restore pants to cargo cultist shorts"),
			"restore failure alerts while keeping purchase accounting intact: " + r.bought + "/" + fxPants);

		// act mode: equips designer sweatpants before shop read (-5% Villa 95M -> 90M), buys at -10%, restores original pants
		fxNewDay("act");
		fxVilla = 95000000; // 5% Five Finger Discount only, before sweatpants
		fxPants = "cargo cultist shorts";
		fxDiscountPants = "designer sweatpants";
		r = smmDCPLadder("act");
		check(r.bought == 8 && r.outlay == 9720000, "act with designer sweatpants gets -10% (8 rungs, 9,720,000): " + r.bought + "/" + r.outlay);
		check(fxPants == "cargo cultist shorts" && fxVilla == 95000000, "original pants restored after normal run: " + fxPants + " / " + fxVilla);
		check(fxCalled("equippants designer sweatpants") && fxCalled("equippants cargo cultist shorts"), "both equip and restore calls recorded");
		check(fxNoted("equipped designer sweatpants") && fxNoted("restored pants to cargo cultist shorts"), "equip and restore logged");

		// act mode: restores pants even when shop page fails / stops early
		fxNewDay("act");
		fxVilla = 95000000;
		fxPants = "cargo cultist shorts";
		fxDiscountPants = "designer sweatpants";
		fxBrokenPage = true;
		r = smmDCPLadder("act");
		check(r.bought == 0 && fxPants == "cargo cultist shorts" && fxVilla == 95000000, "original pants restored even on unrecognised shop page: " + fxPants);
		check(fxCalled("equippants designer sweatpants") && fxCalled("equippants cargo cultist shorts"), "equip and restore both ran on broken page");

		// act mode: restores empty pants slot ("") when wearing no pants initially
		fxNewDay("act");
		fxVilla = 95000000;
		fxPants = "";
		fxDiscountPants = "Travoltan trousers";
		r = smmDCPLadder("act");
		check(r.bought == 8 && fxPants == "" && fxVilla == 95000000 && fxNoted("restored pants to none"), "empty pants slot restored cleanly: " + fxPants);

		// act mode: already wearing discount pants -> no equip/restore calls
		fxNewDay("act");
		fxVilla = 90000000;
		fxPants = "designer sweatpants";
		fxDiscountPants = "designer sweatpants";
		r = smmDCPLadder("act");
		check(r.bought == 8 && !fxCalled("equippants") && fxPants == "designer sweatpants", "already wearing discount pants -> zero equip calls");

		// act mode: day-blocked -> never touches pants
		fxNewDay("act");
		fxToday = 20270108;
		fxPants = "cargo cultist shorts";
		fxDiscountPants = "designer sweatpants";
		r = smmDCPLadder("act");
		check(r.bought == 0 && !fxCalled("equippants") && !fxCalled("discountpants") && fxPants == "cargo cultist shorts", "day-blocked run never touches pants");
		fxToday = 20261228;

		// act mode: equip failure -> continues cleanly without false restore or alert
		fxNewDay("act");
		fxVilla = 95000000;
		fxPants = "cargo cultist shorts";
		fxDiscountPants = "designer sweatpants";
		fxEquipFails = true;
		r = smmDCPLadder("act");
		check(r.bought == 7 && fxPants == "cargo cultist shorts" && fxNoted("could not equip designer sweatpants") && !fxNoted("restored pants") && !fxNoted("ALERT"),
			"equip failure falls back to current pants without alert: " + r.bought);

		// report mode: never equips pants, but simulates -5% discount to match act (with and without Black Day)
		fxNewDay("report");
		fxVilla = 95000000;
		fxPants = "cargo cultist shorts";
		fxDiscountPants = "designer sweatpants";
		r = smmDCPLadder("report");
		check(r.bought == 8 && r.outlay == 9720000 && !fxCalled("equippants") && fxPants == "cargo cultist shorts" && fxNoted("would equip designer sweatpants"),
			"report predicts act with discount pants without equipping: " + r.bought + "/" + r.outlay);
		fxNewDay("report");
		fxVilla = 95000000;
		fxBlackDay = true;
		fxCouponPrice = 20000;
		fxPants = "cargo cultist shorts";
		fxDiscountPants = "designer sweatpants";
		r = smmDCPLadder("report");
		check(r.bought == 11 && r.coupons == 10 && r.outlay == 13200000 && !fxCalled("equippants"),
			"report with Black Day + discount pants matches act (11 buys, 10 coupons, 13.2M): " + r.bought + "/" + r.coupons + "/" + r.outlay);

		testGemPickaxePR4b();
	} finally {
		smmDTestMode = oldTest;
		smmDCPTestIo = "";
	}

	if (failures == 0) print("PASS smmDailyCrimboPickaxeTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboPickaxeTest: " + failures + " of " + checks);
}
