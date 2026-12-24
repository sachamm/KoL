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
