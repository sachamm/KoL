// smmDaily during Crimbo 2026: the close (plan v5 3.6, D3 "buy it", issue
// #527). See docs/daily-script.md, "Crimbo 2026 close". The dates and every
// decision are pure functions in smmDailyCrimboCloseRules.ash.
//
// crimbo.notice (phase 0, every day of the event): reads main.php and the
// island's page for the closing notice until one is seen, keeps the first in
// smm.crimbo.closingNotice, and prints the notice or the fallback in force.
//
// crimbo.close (phase 7, after crimbo.store; smm.daily.crimboClose = off,
// report (default) or act):
// - before the close, once a day, a preview of the top-up from the stored
//   rankings: nothing is refreshed, made, bought, deposited or listed;
// - from the close's first day (the notice, or game day Jan 2), once a day:
//   the Museum rankings of the six gems and the 1- and 10-gem store items
//   refreshed, each topped up to the larger of +11 and 10% over the strongest
//   other collector (inventory first, then made from spare gems or bought,
//   the cheaper first, within smm.daily.crimboCloseTopUpMeat a day; repeated
//   every day until the event ends, so the last game day is covered too);
//   then, every run, every other spare Crimbo copy listed at the store's ask
//   with no daily cap;
// - after the final day (Jan 3, or the notice), any spare copy still held
//   unlisted is named in an alert.
// The account's own close list (D3: each sinner, the Hellish tattoo, the
// grimoires not yet read, the chicken vapor stock) is bought, never made:
// smm.daily.crimboCloseBuy = off, report (default) or act; act buys a row from
// the final day on, only at or under its ceiling setting (0, the default,
// never buys). It goes on after the event, while a row is still wanted.

import <smmDailyCrimbo.ash>
import <smmDailyEventMuseum.ash>

boolean smmDCCSettings =
	smmDDeclare("crimboCloseTopUpMeat", "10000000", "plan v5 3.6: the most Meat crimbo.close spends a game day buying top-up copies (each copy also within the shared price cap and allowance)")
	&& smmDDeclare("crimboCloseSinnerMax", "0", "D3: the most one sinner (each of the five) may cost in the mall; 0 never buys")
	&& smmDDeclare("crimboCloseTattooMax", "0", "D3: the most the Hellish tattoo may cost in the mall; 0 never buys (the run cannot see a tattoo already unlocked)")
	&& smmDDeclare("crimboCloseGrimoireMax", "0", "D3: the most one unread sin grimoire may cost in the mall; 0 never buys")
	&& smmDDeclare("crimboCloseVaporMax", "0", "D3: the most one chicken vapor for the own-use stock may cost in the mall; 0 never buys");

string kSmmDCCNoticeDoneKey = "_smm.daily.crimboNotice";        // epoch of today's check
string kSmmDCCTopUpDoneKey = "_smm.daily.crimboCloseTopUp";     // epoch|kind of today's top-up (kind: preview, report or act)
string kSmmDCCSpentKey = "_smm.daily.crimboCloseSpent";         // Meat the top-up spent today
string kSmmDCCBuyDoneKey = "_smm.daily.crimboCloseBuy";         // epoch|mode of today's D3 rows, once none was fenced
string kSmmDCCReportKey = "_smm.daily.crimboCloseReport";       // the last run's summary, for smmdaily decisions

string smmDCCMode() { return smmDCCModeFrom(smmDSetting("crimboClose")); }
string smmDCCBuyMode() { return smmDCCModeFrom(smmDSetting("crimboCloseBuy")); }

// ---------------------------------------------------------------------------
// crimbo.notice

// Tests only: page text per URL in place of visit_url, plus logged-in and
// store accessibility overrides for island-removal detection (#809).
string [string] smmDCCTestPages;
int smmDCCTestLoggedIn = -1;        // -1 = live my_id() > 0; 0 = false; 1 = true
int smmDCCTestStoreKnown = -1;      // -1 = live to_coinmaster(); 0 = false; 1 = true
int smmDCCTestStoreAccessible = -1; // -1 = live is_accessible(); 0 = false; 1 = true
string smmDCCPage(string url) {
	if (smmDTestMode) return smmDCCTestPages[url];
	if (my_id().to_int() < 1) return "";
	return visit_url(url);
}
string [int] smmDCCNoticeUrls() {
	string [int] urls;
	urls[0] = "main.php";
	urls[1] = "place.php?whichplace=crimbo26";
	return urls;
}

string smmDCCNoticeReady() {
	if (smmDCItem("Hell ruby") == $item[none]) return "this KoLmafia does not know the Crimbo 2026 items (update it)";
	if (smmDGet(kSmmDCStoreClosedKey) != "") return "Crimbo is over: A Demonic Store sold nothing on " + smmDGet(kSmmDCStoreClosedKey);
	if (smmDCEventEnded()) return "Crimbo is over (smm.daily.crimboEventEnd)";
	return "";
}
boolean smmDCCNoticeDone() { return smmDGet(kSmmDCCNoticeDoneKey) == smmDEpoch(); }

// The phase line, with a reminder of crimboEventEnd once a notice is in force.
string smmDCCPhaseLineNow() {
	SmmDCCPhase p = smmDCCPhaseNow();
	string text = smmDCSValidDateFrom(smmDSetting("crimboClosingNotice")) ? "" : smmDCCNoticeTextFrom(smmDGet(kSmmDCCNoticeKey)); // a date set by hand has no page text
	string line = smmDCCPhaseLineFrom(p, smmDCCTodayNow(), text);
	if (p.notice && smmDGet("smm.daily.crimboEventEnd") == "")
		line += "; smm.daily.crimboEventEnd is still its estimate (" + smmDSetting("crimboEventEnd") + "): set it to the first game day the island is gone once the notice names it";
	return line;
}

void smmDCCNotice() {
	string task = "crimbo.notice";
	string today = smmDCCTodayNow();
	string mainUrl = "main.php";
	string islandUrl = "place.php?whichplace=crimbo26";
	string mainPage = "";
	string islandPage = "";
	if (smmDGet(kSmmDCCNoticeKey) == "" && !smmDCSValidDateFrom(smmDSetting("crimboClosingNotice"))) {
		string found = "";
		if (smmDSettingBool("crimboPickaxeClosingNotice")) found = "smm.daily.crimboPickaxeClosingNotice is true";
		else foreach i, url in smmDCCNoticeUrls() {
			string page = smmDCCPage(url);
			if (url == mainUrl) mainPage = page;
			if (url == islandUrl) islandPage = page;
			found = smmDCCNoticeFrom(page, !url.contains_text("crimbo26")); // main.php's sentence must name Crimbo or the island
			if (found != "") break;
		}
		if (found != "") {
			smmDSet(kSmmDCCNoticeKey, smmDCCNoticeRecordFrom(today, found));
			smmDLog(task, "NOTE", "closing notice seen on game day " + today + ": " + found);
		}
	}
	// Independently check Crimbo Island once a day for new crimbo26_* actions (#703).
	if (islandPage == "") islandPage = smmDCCPage(islandUrl);
	boolean [string] foundActions = smmDCCIslandActionsFrom(islandPage);
	if (count(foundActions) > 0) {
		string prevActions = smmDGet(kSmmDCCIslandActionsKey);
		string [int] newActions = smmDCCNewIslandActionsFrom(foundActions, prevActions);
		string unionActions = smmDCCIslandActionsUnionFrom(prevActions, foundActions);
		if (unionActions != prevActions) smmDSet(kSmmDCCIslandActionsKey, unionActions);
		if (count(newActions) > 0) {
			buffer list;
			foreach i, act in newActions {
				if (length(list) > 0) list.append(", ");
				list.append(act);
			}
			if (!smmDTestMode) {
				buffer b;
				b.append("smmdaily " + smmDEpoch() + " crimbo26 island new actions: " + list.to_string() + " (password hashes redacted)\n");
				b.append(smmDCRedactPage(islandPage));
				string file = "smm-crimbo26-island-" + today + "-" + my_id() + ".txt";
				if (!buffer_to_file(b, file)) smmDLog(task, "NOTE", "could not save Crimbo Island page to " + file);
			}
			string alert = "SMM_DAILY_ALERT crimbo.notice: Crimbo Island has new action(s): " + list.to_string() + "; check Crimbo Island by hand";
			smmDLog(task, "NOTE", alert);
			print(alert, "red");
		}
	}
	// Detect Crimbo Island / A Demonic Store removal during the closing phase (#809).
	SmmDCCPhase phase = smmDCCPhaseNow();
	boolean loggedIn = (smmDTestMode && smmDCCTestLoggedIn >= 0) ? (smmDCCTestLoggedIn > 0) : (my_id().to_int() > 0);
	coinmaster store = "A Demonic Store".to_coinmaster();
	boolean storeKnown = (smmDTestMode && smmDCCTestStoreKnown >= 0) ? (smmDCCTestStoreKnown > 0) : (store != $coinmaster[none]);
	boolean storeAccessible = (smmDTestMode && smmDCCTestStoreAccessible >= 0) ? (smmDCCTestStoreAccessible > 0) : (storeKnown && is_accessible(store));
	if (loggedIn && phase.closeOn && smmDGet(kSmmDCStoreClosedKey) == "" && storeKnown && !storeAccessible && count(foundActions) == 0) {
		if (mainPage == "") mainPage = smmDCCPage(mainUrl);
		if (smmDCIslandRemovedFrom(loggedIn, phase.closeOn, smmDGet(kSmmDCStoreClosedKey), storeKnown, storeAccessible, mainPage, count(foundActions))) {
			smmDSet(kSmmDCStoreClosedKey, today);
			string closedMsg = "island/store removed: A Demonic Store is not accessible and main.php has no Crimbo Island link; recorded " + kSmmDCStoreClosedKey + "=" + today;
			string eventEnd = smmDSetting("crimboEventEnd");
			if (smmDCSValidDateFrom(eventEnd) && smmDCSDayNumberFrom(today) < smmDCSDayNumberFrom(eventEnd)) {
				closedMsg += " (warning: smm.daily.crimboEventEnd is still in the future: " + eventEnd + "; update it to " + today + " if Crimbo 2026 has ended)";
			}
			smmDLog(task, "NOTE", closedMsg);
			print("smmDaily " + task + ": " + closedMsg, "orange");
		}
	}
	string line = smmDCCPhaseLineNow();
	smmDLog(task, "NOTE", line);
	print("smmDaily Crimbo close: " + line, phase.closeOn ? "orange" : "blue");
	smmDSet(kSmmDCCNoticeDoneKey, smmDEpoch());
}

// ---------------------------------------------------------------------------
// The top-up

// The six gems, then the 1-gem rows, then the 10-gem rows: gems go into the
// case before any is spent making a row.
string [int] smmDCCTopUpNames() {
	string [int] names;
	foreach i, gem in split_string("Hell ruby,Hell sapphire,Hell emerald,Hell hematite,Hell amethyst,Hell diamond", ",") names[count(names)] = gem;
	foreach row in smmDCOneGemRows() names[count(names)] = row;
	foreach row in smmDCTenGemRows() names[count(names)] = row;
	return names;
}
// The gem a store row is made from ("" for a gem) and how many it takes.
string smmDCCRowGem(string name) {
	if (smmDCOneGemRows() contains name) return smmDCOneGemRows()[name];
	if (smmDCTenGemRows() contains name) return smmDCTenGemRows()[name];
	return "";
}
int smmDCCRowGemCount(string name) {
	if (smmDCOneGemRows() contains name) return 1;
	if (smmDCTenGemRows() contains name) return 10;
	return 0;
}

// The strongest other collector from the stored ranking: 0 when nobody
// displays it, -1 when there is no usable ranking.
int smmDCCStrongestNow(item it) {
	int strongest = smmDCCStrongestOtherFrom(smmMuseumCachedCollection(it), my_name());
	if (strongest >= 0) return strongest;
	return smmMuseumNobodyHas(it) ? 0 : -1;
}

// Tests only: stand-in for smmMuseumFetch in smmDCCRefreshRankings (#809).
string smmDCCTestRefreshFetch; // boolean fn(item it)

boolean smmDCCRefreshFetchOne(item it) {
	if (smmDTestMode && smmDCCTestRefreshFetch != "") {
		string fn = smmDCCTestRefreshFetch;
		return call boolean fn(it);
	}
	return my_id().to_int() > 0 && smmMuseumFetch(it);
}

// 0.5 where code can: one new Museum request an item, skipping items already
// verified refreshed today by event.museum for the current epoch (#809).
void smmDCCRefreshRankings(string task) {
	boolean [int] checked = smmDEMCheckedSetFrom(smmDGet(kSmmDEMCheckedKey), smmDEpoch());
	int ok = 0;
	int skipped = 0;
	string failed = "";
	foreach i, name in smmDCCTopUpNames() {
		item it = smmDCItem(name);
		if (it == $item[none]) continue;
		if (checked contains it.to_int()) {
			skipped += 1;
			remove smmMuseumGoals[it];
			continue;
		}
		if (smmDCCRefreshFetchOne(it)) ok += 1;
		else failed += (failed == "" ? "" : ", ") + name;
		remove smmMuseumGoals[it];
	}
	smmDLog(task, "NOTE", "rankings refreshed for " + ok + " items"
		+ (skipped > 0 ? " (" + skipped + " already refreshed today by event.museum)" : "")
		+ (failed != "" ? "; not refreshed (the stored ranking is used): " + failed : ""));
}

boolean smmDCCDeposit(item it, int n) {
	if (n <= 0) return true;
	int before = display_amount(it);
	return smmMuseumPut(n, it) && display_amount(it) >= before + n;
}

// Tests only: hooks for offline top-up reservation & concurrent-sale tests (#703).
string smmDCCTestTopUpBuy;
int smmDCCTestMeat = -1;
int smmDCCTestSharedSpent = -1;
boolean smmDCCTestInterruptBuy = false;

int smmDCCTopUpMeatNow() { return (smmDTestMode && smmDCCTestMeat >= 0) ? smmDCCTestMeat : my_meat(); }
int smmDCCTopUpSharedSpentNow() { return (smmDTestMode && smmDCCTestSharedSpent >= 0) ? smmDCCTestSharedSpent : smmSpendSpent(); }

record SmmDCCTopUpBuyResult {
	int got;
	int spent;
};

// Durable pre-purchase reservation for kSmmDCCSpentKey (#703, E5-B1/E6-B1):
// captures separate baselines (topUpBefore and sharedBefore), writes the
// conservative upper-bound reservation before buying, and reconciles after
// return using max(observedMeatLoss, sharedDelta) — never a later mall_price().
SmmDCCTopUpBuyResult smmDCCTopUpExecuteBuy(item it, int wantBuy, int limitEach) {
	SmmDCCTopUpBuyResult res;
	if (wantBuy <= 0 || limitEach <= 0) return res;
	int topUpBefore = max(0, smmDGet(kSmmDCCSpentKey).to_int());
	int sharedBefore = smmDCCTopUpSharedSpentNow();
	int meatBefore = smmDCCTopUpMeatNow();
	int reserved = wantBuy * limitEach;
	smmDSet(kSmmDCCSpentKey, (topUpBefore + reserved).to_string());
	if (smmDTestMode && smmDCCTestTopUpBuy != "") {
		string fn = smmDCCTestTopUpBuy;
		res.got = call int fn(it, wantBuy, limitEach);
	} else {
		res.got = smmSpendGuardedBuy(wantBuy, it, limitEach, "Crimbo close top-up (plan v5 3.6)");
	}
	if (smmDTestMode && smmDCCTestInterruptBuy) {
		res.spent = reserved;
		return res;
	}
	int sharedDelta = max(0, smmDCCTopUpSharedSpentNow() - sharedBefore);
	int observed = max(0, meatBefore - smmDCCTopUpMeatNow());
	res.spent = max(observed, sharedDelta);
	smmDSet(kSmmDCCSpentKey, (topUpBefore + res.spent).to_string());
	return res;
}

// One item's top-up; returns the Meat it spent. Only `act` changes anything.
int smmDCCTopUpItem(string task, string name, boolean act, int ceilingLeft) {
	item it = smmDCItem(name);
	if (it == $item[none] || !is_displayable(it)) return 0;
	string pending = smmDGet(kSmmPXGemPendingKey);
	if (smmPXGemPendingBlocksItem(pending, name)) {
		smmDLog(task, "NOTE", "top-up " + name + ": skipped (quarantined by pending gem-pickaxe craft)");
		return 0;
	}
	int strongest = smmDCCStrongestNow(it);
	if (strongest < 0) {
		smmDLog(task, "NOTE", "top-up " + name + ": no Museum ranking, so no target");
		return 0;
	}
	int target = smmDCCTopUpTargetFrom(strongest);
	item gem = smmDCItem(smmDCCRowGem(name));
	int gemCount = smmDCCRowGemCount(name);
	coinmaster store = "A Demonic Store".to_coinmaster();
	int makeable = 0;
	boolean makeFirst = false;
	if (gem != $item[none] && gemCount > 0 && !smmPXGemPendingBlocksItem(pending, gem.name)
			&& store != $coinmaster[none] && is_accessible(store) && sells_item(store, it)) {
		makeable = smmDCGemsForMarket(gem) / gemCount;
		makeFirst = smmDCCraftBeatsMall(gemCount, max(smmDCValue(gem), mall_price(gem).to_float()), mall_price(it));
	}
	int limitEach = smmPriceCap(smmSpendAveragePrice(it));
	// the operating keep (including inventory floors) and tomorrow's vapor rubies (3.5) stay out of the case
	int depositable = max(0, item_amount(it) - smmMuseumDepositKeep(it) - (name == "Hell ruby" && smmDCHoldVaporRubies() ? kSmmDCRubiesPerVapor : 0));
	SmmDCCTopUp u = smmDCCTopUpFrom(target, display_amount(it), depositable, makeable, smmDCCBuyableFrom(ceilingLeft, limitEach), makeFirst);
	string line = smmDCCTopUpLineFrom(name, strongest, u, act);
	if (!act) {
		smmDLog(task, "NOTE", line + (u.buy > 0 ? " (at up to " + limitEach + " each)" : ""));
		return 0;
	}
	int spent = 0;
	string problem = "";
	if (!smmDCCDeposit(it, u.deposit)) problem += "; the deposit of " + u.deposit + " was not confirmed";
	int beforeAcquire = item_amount(it); // every copy made or bought goes in; the keep already held stays
	if (u.make > 0) {
		int before = item_amount(it);
		if (!buy(store, u.make, it) || item_amount(it) < before + u.make) problem += "; A Demonic Store made " + (item_amount(it) - before) + " of " + u.make;
	}
	if (u.buy > 0) {
		if (!smmSpendStarted()) {
			problem += "; skipped buying " + u.buy + " (the day's spending ledger has not started)";
		} else {
			int reserve = max(smmDSettingInt("meatReserve"), smmSpendMeatReserve());
			int cashCap = limitEach > 0 ? max(0, smmDCCTopUpMeatNow() - reserve) / limitEach : 0;
			int wantBuy = min(u.buy, cashCap);
			if (wantBuy <= 0) {
				problem += "; skipped buying " + u.buy + " (the Meat above the reserve does not pay one copy at up to " + limitEach + ")";
			} else {
				SmmDCCTopUpBuyResult res = smmDCCTopUpExecuteBuy(it, wantBuy, limitEach);
				spent = res.spent;
				if (res.got < u.buy) problem += "; bought " + res.got + " of " + u.buy;
			}
		}
	}
	int more = min(max(0, item_amount(it) - beforeAcquire), max(0, target - display_amount(it)));
	if (more > 0 && !smmDCCDeposit(it, more)) problem += "; the deposit of " + more + " made or bought was not confirmed";
	smmDLog(task, "NOTE", line + ", spent " + spent + "; case now " + display_amount(it) + problem);
	if (problem != "") smmDTaskProblem = "Crimbo close top-up of " + name + problem;
	return spent;
}

void smmDCCTopUpAll(string task, boolean act) {
	int ceiling = max(0, smmDSettingInt("crimboCloseTopUpMeat"));
	int spent = max(0, smmDGet(kSmmDCCSpentKey).to_int());
	foreach i, name in smmDCCTopUpNames() {
		int before = act ? max(0, smmDGet(kSmmDCCSpentKey).to_int()) : spent;
		int delta = smmDCCTopUpItem(task, name, act, max(0, ceiling - before));
		if (act) spent = max(0, smmDGet(kSmmDCCSpentKey).to_int());
		else spent += delta;
	}
}

// ---------------------------------------------------------------------------
// Everything else listed; nothing unconverted after the final day

// The ask crimbo.store searched for a gem at its last run today (0: none).
int smmDCCGemAskToday(item gem) {
	string [int] parts = split_string(smmDGet(kSmmDCGemAskKey + gem.to_int()), "\\|");
	return count(parts) >= 2 ? max(0, parts[1].to_int()) : 0;
}

// Spare copies crimbo.close lists (or would), and why one is kept instead.
record SmmDCCListing { int spare; int price; string why; };
SmmDCCListing smmDCCListingNow(item it, string name) {
	SmmDCCListing l;
	if (item_amount(it) <= 0) return l; // nothing in inventory: nothing to list (and no Museum lookup)
	boolean gem = smmDCIsGem(name);
	l.spare = max(0, (gem ? smmDCGemsForMarket(it) : min(item_amount(it), smmMuseumSpareCopies(it))) - smmDCCloseKeepNow(name));
	if (l.spare <= 0) return l;
	int inShop = shop_amount(it);
	boolean managed = smmDCManagedShopSet() contains it.to_int().to_string();
	boolean gemAsk = gem && smmDCGemAskMallOn();
	if (inShop > 0 && gem && shop_price(it) >= kSmmDCGemParkedPrice) l.why = "its lot is parked (priced at " + kSmmDCGemParkedPrice + " or more)";
	else if (inShop > 0 && !managed && !gemAsk) l.why = "a lot listed by hand is never added to";
	else {
		l.price = gemAsk ? smmDCCGemAskToday(it) : smmDCRollingAskFrom(smmDCMarket(it), smmDCMallPrice(it));
		if (l.price <= 0) l.why = gemAsk ? "crimbo.store has no ask for it today (see its gem ask line)" : "no market ask today";
	}
	return l;
}
boolean smmDCCListable(item it, string name, boolean [string] handSold) {
	if (it == $item[none] || !it.tradeable || (handSold contains name)) return false;
	if (smmSpendHeldKeepFrom(name)) return false; // D5 (#515): held for inventory, never listed at the close
	if (smmPXGemPendingBlocksItem(smmDGet(kSmmPXGemPendingKey), name)) return false;
	return !(name == "Crimbonium pickaxe" && smmPXLadderOwnsListing(smmDSetting("crimboPickaxeResale"), smmDGet(kSmmPXLotsKey)));
}

int smmDCCListAll(string task, boolean act) {
	boolean [string] handSold = smmDCHandSold();
	int listed = 0;
	foreach i, name in smmDCItemNames() {
		item it = smmDCItem(name);
		if (!smmDCCListable(it, name, handSold)) continue;
		SmmDCCListing l = smmDCCListingNow(it, name);
		if (l.spare <= 0) continue;
		if (l.why != "") {
			smmDLog(task, "NOTE", "close: kept " + l.spare + " " + name + " unlisted: " + l.why);
			continue;
		}
		if (!act) {
			smmDLog(task, "NOTE", "close: would list " + l.spare + " " + name + " at " + l.price);
			continue;
		}
		if (!put_shop(l.price, 0, l.spare, it)) {
			smmDLog(task, "NOTE", "close: could not list " + l.spare + " " + name + " at " + l.price);
			continue;
		}
		smmDCSetManagedShop(it, true);
		string listedKey = "_smm.daily.crimboListed." + it.to_int();
		smmDSet(listedKey, (smmDGet(listedKey).to_int() + l.spare).to_string());
		listed += l.spare;
		smmDLog(task, "NOTE", "close: listed " + l.spare + " " + name + " at " + l.price + " (no daily cap at the close)");
	}
	return listed;
}

// After the final day: the spare copies still held unlisted, "" when none.
string smmDCCUnconvertedNow() {
	boolean [string] handSold = smmDCHandSold();
	int [string] held;
	foreach i, name in smmDCItemNames() {
		item it = smmDCItem(name);
		if (!smmDCCListable(it, name, handSold)) continue;
		int spare = smmDCCListingNow(it, name).spare;
		if (spare > 0) held[name] = spare;
	}
	int pxHeld = max(0, smmDGet(kSmmPXHeldKey).to_int());
	if (pxHeld > 0) held["Crimbonium pickaxe (ledger held)"] = pxHeld;
	if (smmDGet(kSmmPXGemPendingKey) != "") {
		item pickaxe = smmDCItem("Crimbonium pickaxe");
		held["Crimbonium pickaxe (pending quarantine)"] = max(1, pickaxe != $item[none] ? item_amount(pickaxe) : 0);
	}
	return smmDCCUnconvertedFrom(held);
}

// ---------------------------------------------------------------------------
// D3: the close list, bought

// Each row with what is still wanted; prices from the mall (cachedOnly: from
// KoLmafia's cache, no request).
SmmDCCBuyRow [int] smmDCCBuyRowsNow(SmmDCCPhase p, string mode, boolean cachedOnly) {
	SmmDCCBuyRow [int] rows;
	string sinnerBought = smmDGet(kSmmDCCSinnerBoughtKey);
	foreach i, name in split_string("flame-broiled sinner,flash-frozen sinner,bile-drowned sinner,oblivion-haunted sinner,lard-bound sinner,Hellish tattoo", ",") {
		item it = smmDCItem(name);
		if (it == $item[none]) continue;
		boolean tattoo = name == "Hellish tattoo";
		int want = (smmDCCHeld(it) > 0 || (tattoo ? smmDGet(kSmmDCCTattooSeenKey) != "" : (smmDCCHaveFamiliarFrom(it) || smmDCCSinnerBoughtHas(sinnerBought, name)))) ? 0 : 1;
		rows[count(rows)] = smmDCCBuyRowFrom(name, tattoo ? "crimboCloseTattooMax" : "crimboCloseSinnerMax", want,
			cachedOnly ? historical_price(it) : mall_price(it), smmDSettingInt(tattoo ? "crimboCloseTattooMax" : "crimboCloseSinnerMax"), mode, p);
	}
	foreach book, skillName in smmDCGrimoires() {
		item it = smmDCItem(book);
		skill sk = smmDCSkill(skillName);
		if (it == $item[none] || sk == $skill[none]) continue;
		int want = (have_skill(sk) || smmDCOwnedReadableCopies(it) > 0) ? 0 : 1;
		rows[count(rows)] = smmDCCBuyRowFrom(book, "crimboCloseGrimoireMax", want, cachedOnly ? historical_price(it) : mall_price(it),
			smmDSettingInt("crimboCloseGrimoireMax"), mode, p);
	}
	item vapor = smmDCItem("chicken vapor");
	if (vapor != $item[none]) {
		boolean prevCache = smmMuseumSetCacheOnly(cachedOnly || smmMuseumCacheOnly); // cachedOnly: no Museum request either
		boolean unknown = smmMuseumEnabled() && is_displayable(vapor) && !smmMuseumGoal(vapor).known;
		int spare = unknown ? 0 : smmMuseumSpareCopies(vapor); // owned copies (inventory, closet, Hagnk's, equipped) beyond the Museum's
		smmMuseumSetCacheOnly(prevCache);
		int want = max(0, smmDSettingInt("crimboCloseVaporStock") - spare);
		SmmDCCBuyRow r = smmDCCBuyRowFrom("chicken vapor", "crimboCloseVaporMax", want, cachedOnly ? historical_price(vapor) : mall_price(vapor),
			smmDSettingInt("crimboCloseVaporMax"), mode, p);
		if (unknown && want > 0) { // the copies above the Museum's are not known, so none is bought on a guess
			r.buy = 0;
			r.verdict = "the Museum goal is not known today, so the stock held is not known: nothing bought";
		}
		rows[count(rows)] = r;
	}
	return rows;
}
int smmDCCBuyWantedNow() {
	int n = 0;
	foreach i, r in smmDCCBuyRowsNow(smmDCCPhaseNow(), "report", true) if (r.want > 0) n += 1;
	return n;
}

void smmDCCBuyList(string task, SmmDCCPhase p) {
	string mode = smmDCCBuyMode();
	string done = smmDEpoch() + "|" + mode;
	if (smmDGet(kSmmDCCBuyDoneKey) == done) return; // once a day a mode: a switch to act the same day still buys
	boolean fencedAny = false;
	int total = 0;
	foreach i, r in smmDCCBuyRowsNow(p, mode, false) {
		item rowItem = smmDCItem(r.name);
		string line = smmDCCBuyLineFrom(r) + (r.name == "Hellish tattoo" && r.want > 0 ? " (the run cannot see a tattoo already unlocked: check it before setting a ceiling)" : "")
			+ (rowItem != $item[none] && shop_amount(rowItem) > 0 && r.name != "chicken vapor" ? "; " + shop_amount(rowItem) + " in the store for sale (take one down by hand to keep it)" : "");
		if (r.buy <= 0 || mode != "act") {
			total += r.buy * r.price;
			smmDLog(task, "NOTE", line);
			continue;
		}
		boolean fenced = smmDGet("smm.daily.buyFence") != "";
		boolean dryRun = smmSpendDryRun();
		if (fenced || dryRun) {
			fencedAny = true; // a later run the same day, once the fence clears, buys it
			smmDLog(task, "NOTE", line + ": not bought (no-buy fence or spending dry run)");
			continue;
		}
		item it = smmDCItem(r.name);
		float avg = smmSpendAveragePrice(it);
		boolean started = smmSpendStarted();
		SmmDCCGuardedBuy plan = smmDCCGuardedBuyPlanFrom(r.buy, r.ceiling, avg, started, smmSpendBudget(),
			my_meat(), max(smmDSettingInt("meatReserve"), smmSpendMeatReserve()), fenced, dryRun);
		if (plan.quantity <= 0) {
			if (!started || avg <= 0.0) fencedAny = true; // temporary block: retry on a later run today
			smmDLog(task, "NOTE", line + ": not bought (" + plan.block + ")");
			continue;
		}
		int meat = my_meat();
		int sharedBefore = smmSpendSpent();
		int got = smmSpendGuardedBuy(plan.quantity, it, plan.limit, "D3 close list (plan v5 3.6, #527)");
		if (got > 0 && r.name == "Hellish tattoo") smmDSet(kSmmDCCTattooSeenKey, smmDCCTodayNow());
		if (got > 0 && (smmDCCSinnersFrom() contains r.name)) smmDSet(kSmmDCCSinnerBoughtKey, smmDCCSinnerBoughtAdd(smmDGet(kSmmDCCSinnerBoughtKey), r.name));
		int rowSpent = max(max(0, meat - my_meat()), max(0, smmSpendSpent() - sharedBefore));
		total += rowSpent;
		smmDLog(task, "NOTE", line + ": bought " + got + " for " + rowSpent + (r.name.contains_text("sinner") && got > 0 ? " (use it by hand to get the familiar)" : ""));
		if (got < plan.quantity) smmDTaskProblem = "D3 close list: bought " + got + " of " + plan.quantity + " " + r.name;
	}
	smmDLog(task, "NOTE", "D3 close list (" + mode + "): " + (mode == "act" ? "spent " : "would spend ") + total + " today");
	if (!fencedAny) smmDSet(kSmmDCCBuyDoneKey, done);
}

// ---------------------------------------------------------------------------
// crimbo.close

string smmDCCReady() {
	if (smmDCCMode() == "off" && smmDCCBuyMode() == "off") return "smm.daily.crimboClose and smm.daily.crimboCloseBuy are off";
	if (smmDCItem("Hell ruby") == $item[none]) return "this KoLmafia does not know the Crimbo 2026 items (update it)";
	if (smmDCEventEnded() && (smmDCCBuyMode() == "off" || smmDCCBuyWantedNow() == 0)) return "Crimbo is over and the close list has nothing left to buy";
	return "";
}

void smmDCCRun() {
	string task = "crimbo.close";
	SmmDCCPhase p = smmDCCPhaseNow();
	string mode = smmDCCMode();
	boolean ended = smmDCEventEnded();
	boolean act = mode == "act" && p.closeOn;
	int listed = 0;
	string unconverted = "";
	// once a day a kind: a preview or report earlier the same day does not stop act
	string topUpDone = smmDEpoch() + "|" + smmDCCTopUpKindFrom(mode, p.closeOn);
	smmDCCNoteTattooNow();
	if (mode != "off" && !ended && smmDGet(kSmmDCCTopUpDoneKey) != topUpDone) {
		if (!p.closeOn) smmDLog(task, "NOTE", "preview (the close starts on game day " + p.start + "; nothing is refreshed, made, bought, deposited or listed before it), from the stored rankings:");
		else smmDCCRefreshRankings(task);
		smmDCCTopUpAll(task, act); // re-planned from the case and inventory, so a rerun after an abort tops up only what is still missing
		if (!act || (smmDGet("smm.daily.buyFence") == "" && !smmSpendDryRun() && smmSpendStarted())) smmDSet(kSmmDCCTopUpDoneKey, topUpDone); // fenced or unstarted ledger: a later run retries
	}
	if (mode != "off" && !ended && p.closeOn) listed = smmDCCListAll(task, mode == "act"); // after the event only D3 rows remain
	if (mode != "off" && !ended && p.afterFinal) {
		unconverted = smmDCCUnconvertedNow();
		if (unconverted != "") {
			string alert = "ALERT crimbo close: still held unlisted after the final day (" + p.finalDay + "): " + unconverted;
			smmDLog(task, "NOTE", alert);
			print("smmDaily " + alert, "red");
		}
	}
	if (smmDCCBuyMode() != "off") smmDCCBuyList(task, p);
	smmDSet(kSmmDCCReportKey, now_to_string("HH:mm") + "|crimboClose " + mode + ", crimboCloseBuy " + smmDCCBuyMode()
		+ (p.closeOn ? "; the close is on" : "; before the close (" + p.start + ")") + "; listed " + listed + " this run"
		+ (p.afterFinal ? "; unlisted after the final day: " + (unconverted == "" ? "none" : unconverted) : ""));
}

// ---------------------------------------------------------------------------
// smmdaily decisions: stored state only (no request, no write)

string [int] smmDCCDecisionLines() {
	string [int] lines;
	SmmDCCPhase p = smmDCCPhaseNow();
	lines[count(lines)] = smmDCCPhaseLineNow();
	lines[count(lines)] = "smm.daily.crimboClose = " + smmDCCMode() + ", crimboCloseBuy = " + smmDCCBuyMode()
		+ "; top-up Meat a day " + max(0, smmDSettingInt("crimboCloseTopUpMeat")) + " (spent today " + max(0, smmDGet(kSmmDCCSpentKey).to_int()) + ")"
		+ "; ceilings: sinner " + smmDSettingInt("crimboCloseSinnerMax") + ", tattoo " + smmDSettingInt("crimboCloseTattooMax")
		+ ", grimoire " + smmDSettingInt("crimboCloseGrimoireMax") + ", vapor " + smmDSettingInt("crimboCloseVaporMax")
		+ "; vapor stock " + smmDSettingInt("crimboCloseVaporStock");
	string report = smmDGet(kSmmDCCReportKey);
	lines[count(lines)] = "last crimbo.close run today: " + (report == "" ? "none" : report);
	buffer targets;
	foreach i, name in smmDCCTopUpNames() {
		item it = smmDCItem(name);
		if (it == $item[none]) continue;
		int strongest = smmDCCStrongestNow(it);
		if (length(targets) > 0) targets.append("; ");
		targets.append(name + " " + display_amount(it) + (strongest < 0 ? "/no ranking" : "/" + smmDCCTopUpTargetFrom(strongest)));
	}
	lines[count(lines)] = "top-up, case/target from the stored rankings: " + (length(targets) > 0 ? targets.to_string() : "none known");
	foreach i, r in smmDCCBuyRowsNow(p, smmDCCBuyMode(), true)
		if (r.want > 0) lines[count(lines)] = smmDCCBuyLineFrom(r) + " (cached mall price)";
	return lines;
}
