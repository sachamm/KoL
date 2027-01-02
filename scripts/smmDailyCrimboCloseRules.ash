// smmDaily during Crimbo 2026: the close (plan v5 3.6, issue #527), its pure
// rules. The tasks that act on them are in smmDailyCrimboClose.ash; this file
// is imported by smmDailyCrimbo.ash, so the store and shop read the same
// dates. See docs/daily-script.md, "Crimbo 2026 close".
//
// - The notice: a page that says the island will "fade into the mists", or
//   names a closing rollover. The first one seen is kept in
//   smm.crimbo.closingNotice ("yyyyMMdd|text"); smm.daily.crimboClosingNotice
//   (a yyyyMMdd date Sacha sets by hand) wins over it.
// - With no notice, game day Jan 2 starts the close (rankings refreshed, the
//   top-up, everything else listed) and game day Jan 3 is the final day (D3's
//   rows; nothing unconverted is held after it). With a notice, both start on
//   the notice's day (or the fallback day, if that is earlier).
// - December-only consumables are not made for sale after game day Dec 30.
// - The top-up target is the strongest other collector plus the larger of 11
//   and 10% of that collector's count.

import <smmDailyCrimboSplit.ash>

string kSmmDCEventEndDefault = "20270109"; // default first day the event is treated as over (#390 3.5, #703)
string kSmmDCStoreClosedKey = "smm.crimbo.storeClosed"; // game day A Demonic Store was first seen selling no Crimbo items
string kSmmDCCTattooSeenKey = "smm.crimbo.closeTattooSeen"; // game day a Hellish tattoo was first held or bought: never bought again
string kSmmDCCSinnerBoughtKey = "smm.crimbo.closeSinnerBought"; // pipe-separated lowercase sinner names bought by D3: never bought again
string kSmmDCCIslandActionsKey = "smm.crimbo.islandActions"; // monotonic union of crimbo26_* actions seen on Crimbo Island
string kSmmDCCFallbackStart = "20270102"; // game day the close starts with no notice
string kSmmDCCFallbackFinal = "20270103"; // game day of D3's rows; nothing unconverted is held after it
string kSmmDCCDecemberLast = "20261230";  // the last game day December-only consumables are made for sale
string kSmmDCCNoticeKey = "smm.crimbo.closingNotice"; // kept: "yyyyMMdd|text" of the first notice seen
int kSmmDCCTopUpMargin = 11;

// ---------------------------------------------------------------------------
// The notice

string smmDCCPageTextFrom(string page) {
	string text = replace_all(create_matcher("(?is)<(script|style)\\b.*?</\\1>", page), " ");
	text = replace_all(create_matcher("<[^>]*>", text), " ");
	text = replace_all(create_matcher("(?i)&nbsp;|&#160;", text), " ");
	text = replace_all(create_matcher("&amp;", text), "&");
	return replace_all(create_matcher("\\s+", text), " ");
}

// A notice from a page that is not the island's own (main.php's announcements)
// counts only when its sentence names Crimbo or the island.
boolean smmDCCNoticeAboutCrimboFrom(string sentence) {
	return create_matcher("(?i)\\b(?:crimbo|island|mountains?|hell|labyrinth|demonic)\\b", sentence).find();
}
// The sentence of a page that announces the island's end, "" when none does.
// Matches "fade(s/d) (away) into the mist(s)", a "closing" or "final"
// rollover, or the island or Crimbo that "will close / vanish / disappear /
// fade / sink" at a rollover. needCrimbo (a page that is not the island's):
// every match is tried until one names Crimbo or the island.
string smmDCCNoticeFrom(string page, boolean needCrimbo) {
	if (page == "") return "";
	string text = smmDCCPageTextFrom(page);
	string [int] patterns;
	patterns[0] = "(?i)[^.!?]{0,200}?\\bfad(?:e|es|ed|ing)\\s+(?:away\\s+)?into\\s+the\\s+mists?\\b[^.!?]{0,200}[.!?]?";
	patterns[1] = "(?i)[^.!?]{0,200}?\\b(?:closing|final)\\s+rollover\\b[^.!?]{0,200}[.!?]?";
	patterns[2] = "(?i)[^.!?]{0,200}?\\b(?:island|crimbo)\\b[^.!?]{0,120}?\\b(?:will|shall)\\s+(?:close|vanish|disappear|fade|sink)\\b[^.!?]{0,120}?\\brollover\\b[^.!?]{0,120}[.!?]?";
	foreach i, pattern in patterns {
		matcher m = create_matcher(pattern, text);
		while (m.find()) {
			string found = replace_all(create_matcher("^\\s+|\\s+$", m.group(0)), "");
			if (!needCrimbo || smmDCCNoticeAboutCrimboFrom(found)) return found;
		}
	}
	return "";
}
string smmDCCNoticeFrom(string page) { return smmDCCNoticeFrom(page, false); }

// The notice's game day: smm.daily.crimboClosingNotice when it is a date,
// else the date kept with the first notice seen; "" when there is neither.
string smmDCCNoticeDateFrom(string manual, string recorded) {
	if (smmDCSValidDateFrom(manual)) return manual;
	string [int] parts = split_string(recorded, "\\|");
	return (recorded != "" && smmDCSValidDateFrom(parts[0])) ? parts[0] : "";
}
// The text kept with it ("" when none).
string smmDCCNoticeTextFrom(string recorded) {
	int bar = recorded.index_of("|");
	return bar < 0 ? "" : recorded.substring(bar + 1);
}
// What is written when a notice is first seen.
string smmDCCNoticeRecordFrom(string today, string text) {
	return today + "|" + replace_all(create_matcher("[|\\r\\n]+", text), " ");
}

// ---------------------------------------------------------------------------
// The phase

record SmmDCCPhase {
	boolean notice;     // a notice is in force (seen or set by hand)
	string noticeDate;
	string start;       // the first game day of the close: rankings, top-up, listing
	string finalDay;     // D3's rows; nothing unconverted is held after it
	boolean closeOn;    // today >= start
	boolean finalOn;    // today >= final
	boolean afterFinal; // today > final
};

string smmDCCEarlierFrom(string a, string b) {
	return smmDCSDayNumberFrom(a) < smmDCSDayNumberFrom(b) ? a : b;
}

SmmDCCPhase smmDCCPhaseFrom(string today, string noticeDate) {
	SmmDCCPhase p;
	p.notice = smmDCSValidDateFrom(noticeDate);
	p.noticeDate = p.notice ? noticeDate : "";
	p.start = p.notice ? smmDCCEarlierFrom(noticeDate, kSmmDCCFallbackStart) : kSmmDCCFallbackStart;
	p.finalDay = p.notice ? smmDCCEarlierFrom(noticeDate, kSmmDCCFallbackFinal) : kSmmDCCFallbackFinal;
	int t = smmDCSDayNumberFrom(today);
	p.closeOn = t > 0 && t >= smmDCSDayNumberFrom(p.start);
	p.finalOn = t > 0 && t >= smmDCSDayNumberFrom(p.finalDay);
	p.afterFinal = t > 0 && t > smmDCSDayNumberFrom(p.finalDay);
	return p;
}

// The line printed every day: the notice, or the fallback in force.
string smmDCCPhaseLineFrom(SmmDCCPhase p, string today, string noticeText) {
	buffer out;
	if (p.notice) out.append("closing notice of " + p.noticeDate + (noticeText != "" ? " (\"" + noticeText + "\")" : " (set by hand)"));
	else out.append("no closing notice yet: the fallback is in force");
	out.append("; the close starts on game day " + p.start + " (rankings, top-up, everything else listed), the final day is " + p.finalDay
		+ " (D3's buy list; nothing unconverted is held after it)");
	out.append("; today " + today + ": ");
	if (p.afterFinal) out.append("after the final day");
	else if (p.finalOn) out.append("the final day");
	else if (p.closeOn) out.append("the close is on");
	else out.append(smmDCSDaysBetweenFrom(today, p.start) + " game day(s) before the close");
	return out.to_string();
}

// ---------------------------------------------------------------------------
// December-only consumables

boolean smmDCCDecemberOnlyFrom(string name) {
	return $strings[deviled ham, bloodsicle, bottle of Lacryma Diaboli] contains name;
}
// True when a copy of the row may not be made for sale today (game day Dec 31 on).
boolean smmDCCDecemberSaleBlockedFrom(string name, string today) {
	return smmDCCDecemberOnlyFrom(name) && smmDCSValidDateFrom(today)
		&& smmDCSDayNumberFrom(today) > smmDCSDayNumberFrom(kSmmDCCDecemberLast);
}

// ---------------------------------------------------------------------------
// The top-up

// The larger of +11 and 10% over the strongest other collector.
int smmDCCTopUpTargetFrom(int strongestOther) {
	int s = max(0, strongestOther);
	return s + max(kSmmDCCTopUpMargin, (s + 9) / 10);
}

// The strongest other collector in a ranking list; -1 when the list is empty.
int smmDCCStrongestOtherFrom(int [int, string] ranks, string me) {
	if (count(ranks) == 0) return -1;
	int strongest = 0;
	foreach rank, name, amount in ranks
		if (name.to_lower_case() != me.to_lower_case()) strongest = max(strongest, amount);
	return strongest;
}

record SmmDCCTopUp {
	int target;
	int display;
	int deposit; // from inventory
	int make;    // at A Demonic Store from spare gems
	int buy;     // in the mall
	int shortBy; // still missing after all three
};

// One item's top-up: inventory copies go into the case first; the rest are
// made or bought, the cheaper way first, each within what it can do today.
SmmDCCTopUp smmDCCTopUpFrom(int target, int display, int inventory, int makeable, int buyable, boolean makeFirst) {
	SmmDCCTopUp u;
	u.target = max(0, target);
	u.display = max(0, display);
	u.deposit = min(max(0, inventory), max(0, u.target - u.display));
	int rest = max(0, u.target - u.display - u.deposit);
	if (makeFirst) {
		u.make = min(rest, max(0, makeable));
		u.buy = min(rest - u.make, max(0, buyable));
	} else {
		u.buy = min(rest, max(0, buyable));
		u.make = min(rest - u.buy, max(0, makeable));
	}
	u.shortBy = rest - u.make - u.buy;
	return u;
}

// Copies the Meat left under the day's ceiling buys at one copy's limit.
int smmDCCBuyableFrom(int ceilingLeft, int limitEach) {
	return (limitEach <= 0 || ceilingLeft <= 0) ? 0 : ceilingLeft / limitEach;
}

string smmDCCTopUpLineFrom(string name, int strongest, SmmDCCTopUp u, boolean act) {
	string verb = act ? "" : "would ";
	return "top-up " + name + ": target " + u.target + " (strongest other " + strongest + "), case " + u.display
		+ "; " + verb + "deposit " + u.deposit + ", " + verb + "make " + u.make + ", " + verb + "buy " + u.buy
		+ (u.shortBy > 0 ? "; short " + u.shortBy : "");
}

// Two-pass cheapest-first closing planner (#824): every non-expiring Crimbo
// 2026 Top-10 gap is funded cheapest-first (Pass 1) before any #1 top-up
// (Pass 2, also cheapest-first).
record SmmDCCTopUpPlanItem {
	string name;
	boolean toTen; // true = Pass 1 (Top-10 gap); false = Pass 2 (#1 gap)
	int target;
	int need;
	int unitCost;
	int estCost;
};

int smmDCCTopUpCostFrom(int need, int unitCost) {
	int n = max(0, need);
	int c = max(0, unitCost);
	if (n == 0 || c == 0) return 0;
	if (n > 2000000000 / c) return 2000000000;
	return n * c;
}

int smmDCCBestUnitCostFrom(int mallPrice, int mallCap, int gemCount, int gemUnitCost, boolean canCraft) {
	int mallUnit = 0;
	if (mallPrice > 0) {
		if (mallCap <= 0 || mallPrice <= mallCap) mallUnit = mallPrice;
	} else if (mallCap > 0) {
		mallUnit = mallCap;
	}
	int craftUnit = (canCraft && gemCount > 0 && gemUnitCost > 0) ? smmDCCTopUpCostFrom(gemCount, gemUnitCost) : 0;
	if (craftUnit > 0 && mallCap > 0 && craftUnit >= mallCap && mallUnit == 0) craftUnit = 0;
	if (craftUnit > 0 && mallUnit > 0) return min(craftUnit, mallUnit);
	return craftUnit > 0 ? craftUnit : mallUnit;
}

boolean smmDCCCraftFromBoughtGemsFrom(boolean storeCanCraft, int gemCount, int gemLimit, int itemMall, int limitEach) {
	if (!storeCanCraft || gemCount <= 0 || gemLimit <= 0) return false;
	int craftCost = smmDCCTopUpCostFrom(gemCount, gemLimit);
	if (craftCost <= 0) return false;
	if (limitEach <= 0) return true;
	boolean mallBuyable = itemMall > 0 && itemMall <= limitEach;
	return craftCost < (mallBuyable ? itemMall : limitEach);
}

SmmDCCTopUpPlanItem [int] smmDCCTopUpOrderFrom(SmmDCCTopUpPlanItem [int] items) {
	SmmDCCTopUpPlanItem [int] ten;
	SmmDCCTopUpPlanItem [int] first;
	foreach i, raw in items {
		if (raw.need <= 0 || raw.unitCost <= 0) continue;
		SmmDCCTopUpPlanItem copy;
		copy.name = raw.name;
		copy.toTen = raw.toTen;
		copy.target = raw.target;
		copy.need = raw.need;
		copy.unitCost = raw.unitCost;
		copy.estCost = smmDCCTopUpCostFrom(raw.need, raw.unitCost);
		if (copy.toTen) ten[count(ten)] = copy;
		else first[count(first)] = copy;
	}
	sort ten by value.name.to_lower_case();
	sort ten by value.estCost;
	sort first by value.name.to_lower_case();
	sort first by value.estCost;
	SmmDCCTopUpPlanItem [int] ordered;
	foreach i, row in ten ordered[count(ordered)] = row;
	foreach i, row in first ordered[count(ordered)] = row;
	return ordered;
}

// Pure craft-vs-mall comparison for A Demonic Store rows (including D3 10,000-gem
// sinners & Hellish tattoo, 1,000-gem grimoires, and 1/10/100-gem store rows).
record SmmDCCCraftChoice {
	boolean craft;
	int gemsToBuy;
	int estTotalCost;
	int estCashCost;
};

SmmDCCCraftChoice smmDCCCraftChoiceFrom(boolean storeOpen, boolean sellsRow, int gemCount, int spareGems,
		int gemOppCost, int gemBuyLimit, int mallPrice, int mallLimit, int ceiling, int cashAboveReserve) {
	SmmDCCCraftChoice c;
	// Ceiling <= 0 means "never buy/craft" (D3 default 0 rule).
	if (!storeOpen || !sellsRow || gemCount <= 0 || ceiling <= 0) return c;
	int useSpare = min(gemCount, max(0, spareGems));
	int buyGems = gemCount - useSpare;
	if (buyGems > 0 && gemBuyLimit <= 0) return c;
	int unitGemVal = max(max(0, gemOppCost), max(0, gemBuyLimit));
	if (unitGemVal <= 0) return c;
	int totalCost = smmDCCTopUpCostFrom(useSpare, max(1, gemOppCost > 0 ? gemOppCost : gemBuyLimit))
		+ smmDCCTopUpCostFrom(buyGems, gemBuyLimit);
	int cashCost = smmDCCTopUpCostFrom(buyGems, gemBuyLimit);
	if (totalCost > ceiling) return c;
	if (cashCost > max(0, cashAboveReserve)) return c;
	boolean mallViable = mallPrice > 0 && (mallLimit <= 0 || mallPrice <= mallLimit) && mallPrice <= ceiling;
	if (!mallViable || totalCost < mallPrice) {
		c.craft = true;
		c.gemsToBuy = buyGems;
		c.estTotalCost = totalCost;
		c.estCashCost = cashCost;
	}
	return c;
}

// ---------------------------------------------------------------------------
// "Nothing unconverted after Jan 3"

// The spare copies still held unlisted, "" when none: name -> copies.
string smmDCCUnconvertedFrom(int [string] heldUnlisted) {
	buffer out;
	foreach name, n in heldUnlisted {
		if (n <= 0) continue;
		if (length(out) > 0) out.append(", ");
		out.append(name + " " + n);
	}
	return out.to_string();
}

// ---------------------------------------------------------------------------
// D3: the account's close list, bought (Sacha, 2026-12-23: "buy it")

string smmDCCModeFrom(string setting) {
	string mode = setting.to_lower_case();
	return (mode == "off" || mode == "act") ? mode : "report"; // anything unknown only reports
}

// The kind of a crimbo.close top-up run, kept with the day so a preview or a
// report earlier the same day does not stop act: preview before the close,
// then report or act.
string smmDCCTopUpKindFrom(string mode, boolean closeOn) {
	if (!closeOn) return "preview";
	return mode == "act" ? "act" : "report";
}

// D3's five sinners (the hatchlings of the "... Soul" familiars).
boolean [string] smmDCCSinnersFrom() {
	return $strings[flame-broiled sinner, flash-frozen sinner, bile-drowned sinner, oblivion-haunted sinner, lard-bound sinner];
}
// Copies of a D3 row no store run lists while the close list is not off:
// one Hellish tattoo, and one sinner whose familiar the account lacks. A copy
// held is a copy not bought, and one bought is never listed again.
int smmDCCD3KeepFrom(string name, string buyMode, boolean haveFamiliar) {
	if (buyMode == "off") return 0;
	if (name == "Hellish tattoo") return 1;
	return ((smmDCCSinnersFrom() contains name) && !haveFamiliar) ? 1 : 0;
}

record SmmDCCBuyRow {
	string name;
	string ceilingSetting;
	int want;
	int price;   // one copy's mall price, 0 when unknown
	int ceiling; // the most one copy may cost, 0 when no ceiling is set
	int buy;     // copies to buy now
	string verdict;
};

SmmDCCBuyRow smmDCCBuyRowFrom(string name, string ceilingSetting, int want, int price, int ceiling, string mode, SmmDCCPhase p) {
	SmmDCCBuyRow r;
	r.name = name;
	r.ceilingSetting = ceilingSetting;
	r.want = max(0, want);
	r.price = max(0, price);
	r.ceiling = max(0, ceiling);
	if (r.want == 0) r.verdict = "have it";
	else if (!p.finalOn) r.verdict = "not before the final day (" + p.finalDay + ")";
	else if (r.price <= 0) r.verdict = "no mall price";
	else if (r.ceiling <= 0) r.verdict = "no ceiling (smm.daily." + ceilingSetting + " is 0): report only";
	else if (r.price > r.ceiling) r.verdict = "mall " + r.price + " is over the ceiling of " + r.ceiling + ": waiting (the mall after the event may be cheaper)";
	else {
		r.buy = r.want;
		r.verdict = mode == "act" ? "buy" : "would buy (report only)";
	}
	return r;
}

string smmDCCBuyLineFrom(SmmDCCBuyRow r) {
	return "D3 " + r.name + ": want " + r.want + ", mall " + (r.price > 0 ? r.price.to_string() : "unknown")
		+ ", ceiling " + r.ceiling + ": " + r.verdict;
}

// Copies of a row act may buy now: what it wants, as far as the Meat above the
// reserve pays at the row's ceiling.
int smmDCCBuyQuantityFrom(int want, int ceiling, int meat, int reserve) {
	if (want <= 0 || ceiling <= 0) return 0;
	return min(want, max(0, meat - max(0, reserve)) / ceiling);
}

// Whether the account already has the familiar hatched from `hatchling`.
boolean smmDCCHaveFamiliarFrom(item hatchling) {
	if (hatchling == $item[none]) return false;
	foreach f in $familiars[]
		if (f.hatchling == hatchling && have_familiar(f)) return true;
	return false;
}

// Persistent bought-once record for D3 sinners so a held, unhatched sinner is
// never bought a second time even when the Museum still wants copies.
boolean smmDCCSinnerBoughtHas(string stored, string name) {
	string target = name.to_lower_case();
	if (target == "" || stored == "") return false;
	foreach i, part in split_string(stored, "\\|")
		if (part.to_lower_case() == target) return true;
	return false;
}
string smmDCCSinnerBoughtAdd(string stored, string name) {
	string target = name.to_lower_case();
	if (target == "" || smmDCCSinnerBoughtHas(stored, target)) return stored;
	return stored == "" ? target : stored + "|" + target;
}

// Pure pre-purchase plan for D3 close-list buys: enforces spending-ledger
// start, verified average+10% price cap, ceiling, shared half-net allowance,
// liquid-Meat reserve, buy fence, and dry-run before any Meat moves.
record SmmDCCGuardedBuy {
	int limit;
	int quantity;
	string block;
};
SmmDCCGuardedBuy smmDCCGuardedBuyPlanFrom(int want, int ceiling, float average, boolean spendStarted, int budget, int meat, int reserve, boolean fenced, boolean dryRun) {
	SmmDCCGuardedBuy p;
	if (want <= 0) { p.block = "nothing wanted"; return p; }
	if (ceiling <= 0) { p.block = "no ceiling"; return p; }
	if (fenced) { p.block = "no-buy fence active"; return p; }
	if (dryRun) { p.block = "spending dry run"; return p; }
	if (!spendStarted) { p.block = "the day's spending ledger has not started"; return p; }
	if (average <= 0.0) { p.block = "no verified Pricegun average"; return p; }
	int avgCap = floor(average * 110 / 100.0);
	int limit = min(ceiling, avgCap);
	if (limit <= 0) { p.block = "verified price cap is 0"; return p; }
	int cashQty = max(0, meat - max(0, reserve)) / limit;
	int budgetQty = max(0, budget) / limit;
	p.limit = limit;
	p.quantity = min(want, min(cashQty, budgetQty));
	if (p.quantity <= 0) {
		p.block = cashQty <= 0
			? "the Meat above the reserve does not pay one copy at up to " + limit
			: "shared spending allowance does not pay one copy at up to " + limit;
	}
	return p;
}

// ---------------------------------------------------------------------------
// Crimbo Island action change watch (#703)

boolean [string] smmDCCIslandActionsFrom(string page) {
	boolean [string] actions;
	if (page == "") return actions;
	matcher m = create_matcher("(?i)(?:[?&]|&amp;)action=(crimbo26_[a-z0-9_]+)", page);
	while (m.find()) actions[m.group(1).to_lower_case()] = true;
	return actions;
}

// Known pre-hatching Crimbo Island actions (tammy, shop, hole, and the
// chrysalis1 action matched by suffix so its literal name stays out of code).
boolean smmDCCKnownIslandActionFrom(string action) {
	string a = action.to_lower_case();
	return a == "crimbo26_tammy" || a == "crimbo26_shop" || a == "crimbo26_hole"
		|| (a.starts_with("crimbo26_") && a.ends_with("chrysalis1"));
}

string [int] smmDCCNewIslandActionsFrom(boolean [string] found, string storedSeen) {
	boolean [string] seen;
	foreach i, part in split_string(storedSeen, "\\|")
		if (part != "") seen[part.to_lower_case()] = true;
	string [int] fresh;
	foreach act in found {
		string a = act.to_lower_case();
		if (a == "" || smmDCCKnownIslandActionFrom(a) || (seen contains a)) continue;
		fresh[count(fresh)] = a;
	}
	sort fresh by value;
	return fresh;
}

string smmDCCIslandActionsUnionFrom(string storedSeen, boolean [string] found) {
	boolean [string] merged;
	foreach i, part in split_string(storedSeen, "\\|")
		if (part != "") merged[part.to_lower_case()] = true;
	foreach act in found
		if (act != "") merged[act.to_lower_case()] = true;
	string [int] ordered;
	foreach act in merged ordered[count(ordered)] = act;
	sort ordered by value;
	buffer out;
	foreach i, act in ordered {
		if (length(out) > 0) out.append("|");
		out.append(act);
	}
	return out.to_string();
}
