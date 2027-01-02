// smmDaily during Crimbo 2026 (Crimbo Island, the Endless Hell Labyrinth).
// See docs/daily-script.md.
//
// What is known on 2026-12-16 (event day 2; wiki, forum thread 256172,
// KoLmafia r29526 data, Tquilla's session log):
// - The labyrinth (crimbo26.php) is a JavaScript map: a turn there is
//   crimbo26.php?action=adventure&pos=X,Y on a room the player picks from
//   compressed map chunks. KoLmafia has no support for it yet and nobody has
//   published drop rates, gems a turn or Meat a turn, so this task spends no
//   turns there.
// - A Demonic Store (shop crimbo26) sells chicken vapor for 10 Hell rubies:
//   +5 adventures, once a day (KoLmafia: _chickenVaporUsed). It is worth
//   5 x valueOfAdventure, so the task gets one the cheapest way (an owned
//   spare copy, 10 owned spare rubies, or the mall at the price cap) when that
//   costs less, and uses it.
// - Grimoire of Wrath teaches Wrath Enthusiast (an instakill that gives
//   Everything Looks Red). A copy above the Museum target sells for tens of
//   millions, so a spare copy is read only when ask.crimbo got a yes today
//   (_smm.daily.crimboGrimoiresOk); the default answer is no.
// - Shards of Helletite are untradeable Museum items that merge into Abuela's
//   chrysalis when you visit it (place.php?whichplace=crimbo26&action=
//   crimbo26_chrysalis1). Nothing here goes there.
//
// The item names are looked up at run time: the KoLmafia that the offline
// tests use predates Crimbo 2026.

import <smmUtils.ash>
import <smmValue.ash>
import <smmDailyCore.ash>
import <smmDailyHalloween.ash>
import <smmSpend.ash>
import <smmMuseumPolicy.ash>
import <smmPricegun.ash>
import <smmConfirm.ash>
import <smmDailyCrimboSplit.ash>
import <smmDailyCrimboCloseRules.ash>

boolean smmDCSettings =
	smmDDeclare("crimboVapor", "true", "during and after Crimbo 2026, get and use one chicken vapor a day (+5 adventures) when it costs less than 5 x effective turn value")
	&& smmDDeclare("crimboGrimoires", "true", "ask at the start of the run whether to read owned Crimbo 2026 sin grimoire copy #1 for its skill (non-negotiable skill goal); false never asks or reads")
	&& smmDDeclare("crimboShop", "true", "Crimbo 2026: buy profitable/Museum items at A Demonic Store (1-gem, 10-gem, 100-gem rows and chicken vapor) respecting gem reserves and live mall prices")
	&& smmDDeclare("crimboStore", "true", "Crimbo 2026: put Crimbo items in the Display Case up to the Museum target and list spare copies in the store within the daily sales caps")
	&& smmDDeclare("crimboGemReserve", "0", "spare copies of each Hell gem kept in reserve for future high-tier Demonic Store unlocks (e.g. 1,000-gem rows)")
	&& smmDDeclare("crimboFamiliarShackleSafe", "false", "set true only after verifying familiar shackle's blue-text downside does not impair combat familiars")
	&& smmDDeclare("crimboSellPickaxe", "true", "auto-list spare Crimbonium pickaxe drops above the Museum target at the rolling market ask (no 2,000,000 floor since plan v5 3.1)")
	&& smmDDeclare("crimboEarlyLiquidity", "true", "during Days 1-5, raise the daily sales cap on non-store-made drops to at least 5 spare copies/day")
	&& smmDDeclare("crimboManagedShop", "", "item IDs whose shop listings were created by crimbo.store and may be repriced automatically (| separated)")
	&& smmDDeclare("crimboContinuesTomorrow", "false", "opt-in: value diet.finish rollover turns with the Crimbo curve instead of ordinary smm.TurnValue")
	&& smmDDeclare("crimboMuseumAllowanceFloor", "0", "optional extra shared spending allowance floor reserved for Museum purchases ahead of Crimbo diet/operating buys (default 0)");

string kSmmDCVaporKey = "_smm.daily.crimboVapor";
string kSmmDCVaporAttemptKey = "_smm.daily.crimboVaporAttempt";   // epoch|source|pending|ok|no_tx|ambiguous
string kSmmDCVaporDeferredKey = "_smm.daily.crimboVaporDeferred"; // epoch when deferred for post-labyrinth rubies retry
string kSmmDCVaporRetryDoneKey = "_smm.daily.crimboVaporRetryAttempted"; // epoch when deferred retry was attempted

// Plan 5.4a (#391): the one reader of the deferred-vapor record. With the
// crimboVaporDeferred kill switch off (plan 1.7) a deferral recorded earlier
// today reads as none, so every retry path closes with it.
string smmDCVaporDeferredEpochFrom(boolean switchOn, string recorded) {
	return switchOn ? recorded : "";
}
string smmDCVaporDeferredEpochNow() {
	return smmDCVaporDeferredEpochFrom(smmDSwitchOn("crimboVaporDeferred"), smmDGet(kSmmDCVaporDeferredKey));
}
// A deferred rubies retry is open today: deferred this epoch, not yet tried,
// and no chicken vapor used yet.
boolean smmDCVaporDeferredPendingFrom(string deferredEpoch, string retryDoneEpoch, string epoch, boolean vaporUsed) {
	return epoch != "" && deferredEpoch == epoch && retryDoneEpoch != epoch && !vaporUsed;
}
boolean smmDCVaporDeferredPendingNow(string epoch) {
	return smmDCVaporDeferredPendingFrom(smmDCVaporDeferredEpochNow(), smmDGet(kSmmDCVaporRetryDoneKey), epoch,
		get_property("_chickenVaporUsed") == "true");
}
string kSmmDCGrimoiresOkKey = "_smm.daily.crimboGrimoiresOk";
string kSmmDCBuyGluttonyKey = "_smm.daily.crimboBuyGluttony";
int kSmmDCGluttonyAmethysts = 1000;
string kSmmDCAskedKey = "_smm.daily.crimboAsked";
string kSmmDCTrialKey = "_smm.daily.crimboTrial";
int kSmmDCVaporAdventures = 5;
int kSmmDCRubiesPerVapor = 10;

// ---------------------------------------------------------------------------
// Pure parts, tested offline

// The cheapest way to a chicken vapor, "" when none costs less than the
// adventures it gives. costs: way -> Meat, a negative cost is a way that is
// not available.
string smmDCVaporWay(float [string] costs, int turnValue) {
	float worth = kSmmDCVaporAdventures * max(0, turnValue);
	string best = "";
	float bestCost = worth;
	// a fixed order, so a tie keeps what is owned before buying
	foreach i, way in split_string("owned,rubies,mall", ",") {
		if (!(costs contains way)) continue;
		float cost = costs[way];
		if (cost < 0 || cost >= bestCost) continue;
		best = way;
		bestCost = cost;
	}
	return best;
}

// Why no vapor today, "" when one should be used.
string smmDCVaporBlock(boolean known, boolean on, boolean used, boolean usedHere) {
	if (!known) return "this KoLmafia does not know chicken vapor (update it)";
	if (!on) return "smm.daily.crimboVapor is false";
	if (used || usedHere) return "chicken vapor already used today";
	return "";
}

// Sin grimoire -> the skill it teaches (explicit verified 7-book map, KoLmafia PR #4036).
// Books not yet added to KoLmafia are skipped safely via exact-name lookup.
string [string] smmDCGrimoires() {
	string [string] books;
	books["Grimoire of Wrath"] = "Wrath Enthusiast";
	books["Grimoire of Gluttony"] = "Gluttony Enthusiast";
	books["Grimoire of Sloth"] = "Sloth Enthusiast";
	books["Grimoire of Greed"] = "Greed Enthusiast";
	books["Grimoire of Lust"] = "Lust Enthusiast";
	books["Grimoire of Envy"] = "Envy Enthusiast";
	books["Grimoire of Pride"] = "Pride Enthusiast";
	return books;
}

// Why a grimoire is not read, "" when it is.
// Copy #1 is always eligible to read for its non-negotiable skill (and yields
// the untradeable (used) book for the Display Case); spare is retained in the
// signature for compatibility (#370).
string smmDCGrimoireBlock(boolean known, boolean haveSkill, int owned, int spare) {
	if (!known) return "not known to this KoLmafia";
	if (haveSkill) return "skill already known";
	if (owned <= 0) return "none owned";
	return "";
}

// Multi-book approval check: kSmmDCGrimoiresOkKey stores a '|'-delimited list
// of exact approved book names (so multiple newly bought Grimoires are all
// read in one Phase 1 run before diet). Bare "true" never matches.
boolean smmDCGrimoireApproved(string book, string okList) {
	if (book == "" || okList == "" || okList == "false") return false;
	foreach i, part in split_string(okList, "\\|")
		if (part == book) return true;
	return false;
}

// Effective read approval combines ordinary ask.crimbo prompting (okList) with
// purchase-derived approval (buyGluttonyState == "verified"), kept separate so
// a verified Gluttony purchase never suppresses later unread-grimoire prompts.
boolean smmDCGrimoireReadApproved(string book, string okList, string buyGluttonyState) {
	if (smmDCGrimoireApproved(book, okList)) return true;
	return book == "Grimoire of Gluttony" && buyGluttonyState == "verified";
}

// Optional 1,000-amethyst purchase eligibility for Grimoire of Gluttony copy #1
// at A Demonic Store (ROW1790) inside crimbo.grimoires (PR 3).
boolean smmDCGluttonyBuyEligible(boolean known, boolean haveSkill, int available, int spareAmethyst, float amethystVal, int mallPrice) {
	if (!known || haveSkill || available != 0) return false;
	if (spareAmethyst < kSmmDCGluttonyAmethysts) return false;
	if (amethystVal <= 0.0 || mallPrice <= 0) return false;
	return kSmmDCGluttonyAmethysts * amethystVal <= mallPrice;
}

// Cap Display Case deposit for unread Grimoires so at least copy #1 always
// remains in inventory for crimbo.grimoires, even when holding >= 2 copies (#370).
int smmDCGrimoireMaxDeposit(string name, boolean haveSkill, int owned) {
	if ((smmDCGrimoires() contains name) && !haveSkill) return max(0, owned - 1);
	return max(0, owned);
}
boolean smmDCGrimoireDepositKeep(string name, boolean haveSkill, int owned) {
	return smmDCGrimoireMaxDeposit(name, haveSkill, owned) < max(0, owned);
}

// ---------------------------------------------------------------------------
// The game reads

// Exact names only: to_item/to_skill/to_effect/to_monster match fuzzily, and
// Crimbo 2026 entities are newer than KoLmafias before r29555 (CI's pin).
//
// Test-only stand-ins (#393, council plan 5.1 fallback): lower-case Crimbo
// name -> an older item or $item[none], so the offline tests reach the store, shop
// and vapor paths. Read only while smmDTestMode is on; a live run never
// consults it, and an empty map changes nothing.
item [string] smmDCItemTestOverride;
item smmDCItem(string name) {
	if (smmDTestMode && count(smmDCItemTestOverride) > 0) {
		string key = name.to_lower_case();
		if (smmDCItemTestOverride contains key) return smmDCItemTestOverride[key];
	}
	item it = name.to_item();
	return it != $item[none] && it.name.to_lower_case() == name.to_lower_case() ? it : $item[none];
}
skill smmDCSkill(string name) {
	skill sk = name.to_skill();
	return sk != $skill[none] && sk.name.to_lower_case() == name.to_lower_case() ? sk : $skill[none];
}
effect smmDCEffect(string name) {
	effect ef = name.to_effect();
	return ef != $effect[none] && ef.name.to_lower_case() == name.to_lower_case() ? ef : $effect[none];
}
monster smmDCMonster(string name) {
	monster m = name.to_monster();
	return m != $monster[none] && m.name.to_lower_case() == name.to_lower_case() ? m : $monster[none];
}

int smmDCTurnValue() {
	int voa = get_property("valueOfAdventure").to_int();
	return voa > 0 ? voa : kTurnValue;
}

// Marginal value of an extra adventure: valueOfAdventure, raised to
// Halloween block/5 (~9,500) on active Halloween days. Kept separate from
// crimboStopValue (the labyrinth room hurdle) so raising crimboStopValue
// never inflates crimbo.vapor's willingness to pay (#370).
int smmDCEffectiveTurnValueFrom(int voa, boolean halloweenOn, float blockValue) {
	int base = max(0, voa);
	if (halloweenOn && blockValue > 0) return max(base, (blockValue / 5.0).to_int());
	return base;
}

int smmDCEffectiveTurnValue() {
	boolean hallo = isHalloween() && smmDHDayOn() && smmDHReady() == "";
	return smmDCEffectiveTurnValueFrom(smmDCTurnValue(), hallo, hallo ? smmDHBlockValue() : 0.0);
}

// Late-event chicken vapor stockpile check (Dec 26-28): true when 10 rubies
// cost at most 80% of 5 effective turns.
boolean smmDCVaporStockpileWorth(int rubyMallPrice, int turnValue) {
	return rubyMallPrice > 0 && turnValue > 0 && kSmmDCRubiesPerVapor * rubyMallPrice <= 0.80 * kSmmDCVaporAdventures * turnValue;
}

// A Demonic Store's rows today (one request, only when it is needed).
boolean smmDCShopSellsVapor() {
	string page = visit_url("shop.php?whichshop=crimbo26");
	return page.contains_text("chicken vapor");
}

// Plan v5 3.6 (#527): the close's dates as the store and the shop read them.
// The rules are in smmDailyCrimboCloseRules.ash, the close's own tasks in
// smmDailyCrimboClose.ash.
boolean smmDCCHookSettings =
	smmDDeclare("crimboClosingNotice", "", "plan v5 3.6: the game day (yyyyMMdd) of Crimbo's closing notice, set by hand; empty uses the notice crimbo.notice found (smm.crimbo.closingNotice), else the fallback (the close on game day 20270102, the final day 20270103)")
	&& smmDDeclare("crimboClose", "report", "plan v5 3.6: the close (rankings refreshed, the six gems and the 1- and 10-gem store items topped up, everything else listed): off, report (logs what it would do; the default, rule 5.4) or act")
	&& smmDDeclare("crimboCloseBuy", "report", "plan v5 3.6 with D3 (buy it): the account's close list (each sinner, the Hellish tattoo, unread grimoires, the chicken vapor stock): off, report (the default, rule 5.4) or act (buys each row at or under its ceiling from the final day on)")
	&& smmDDeclare("crimboCloseVaporStock", "365", "D3: chicken vapor kept for own use beyond the Museum's copies; from the close's first day crimbo.store and the close list no vapor below it");
string smmDCCTodayNow() {
	string epoch = smmDEpoch();
	return length(epoch) >= 8 ? epoch.substring(0, 8) : "";
}
SmmDCCPhase smmDCCPhaseNow() {
	return smmDCCPhaseFrom(smmDCCTodayNow(), smmDCCNoticeDateFrom(smmDSetting("crimboClosingNotice"), smmDGet(kSmmDCCNoticeKey)));
}
boolean smmDCEventEnded();
// Gem reserves (crimboGemReserve, the approved sinks) are released on the
// final day while crimboClose is not off: D3's rows are bought, so nothing is
// held for them (3.5, 3.6). The event's end releases them in any mode.
boolean smmDCReservesReleased() { return smmDCEventEnded() || (smmDCCPhaseNow().finalOn && smmDCCModeFrom(smmDSetting("crimboClose")) != "off"); }
boolean smmDCDecemberSaleBlockedNow(string name) { return smmDCCDecemberSaleBlockedFrom(name, smmDCCTodayNow()); }
// Copies of an item no store run lists: from the close's first day, the D3
// chicken vapor stock while the close list is not off (the close never sells
// on Jan 2 what the list buys back on Jan 3).
int smmDCCloseKeepFrom(string name, boolean closeOn, string buyMode, int vaporStock) {
	return (name == "chicken vapor" && closeOn && buyMode != "off") ? max(0, vaporStock) : 0;
}
// The vapor stock from the close's first day, and D3's tattoo and sinners (3.6).
int smmDCCloseKeepNow(string name) {
	string buyMode = smmDCCModeFrom(smmDSetting("crimboCloseBuy"));
	if (name == "Hellish tattoo" || (smmDCCSinnersFrom() contains name)) {
		item it = smmDCItem(name);
		return smmDCCD3KeepFrom(name, buyMode, name != "Hellish tattoo" && smmDCCHaveFamiliarFrom(it));
	}
	if (name != "chicken vapor") return 0;
	return smmDCCloseKeepFrom(name, smmDCCPhaseNow().closeOn, buyMode, smmDSettingInt("crimboCloseVaporStock"));
}

int smmDCGemReserve() { return smmDCReservesReleased() ? 0 : max(0, smmDSettingInt("crimboGemReserve")); }
int smmDCSpareGemsAboveReserve(item gem) {
	if (gem == $item[none]) return 0;
	if (smmPXGemPendingBlocksItem(smmDGet(kSmmPXGemPendingKey), gem.name)) return 0;
	return max(0, min(item_amount(gem), smmMuseumSpareCopies(gem)) - smmDCGemReserve());
}

// #390 3.5: the event is over from crimboEventEnd or once the store's rows
// were seen gone (smm.crimbo.storeClosed, set by ask.crimbo).
boolean smmDCEventEndWarned;
boolean smmDCEventEnded() {
	string end = smmDSetting("crimboEventEnd");
	if (end != "" && !smmDCSValidDateFrom(end) && !smmDCEventEndWarned && !smmDReadOnly) {
		smmDCEventEndWarned = true;
		smmDLog("crimbo.store", "NOTE", "smm.daily.crimboEventEnd is not a yyyyMMdd date (" + end + "); the reserves stay held until it is fixed or the store closes");
	}
	return smmDCSEventEndedFrom(smmGameDate(), end, smmDGet(kSmmDCStoreClosedKey) != "");
}
boolean smmDCArbitrageOn() { return smmDCSwitchOnFrom(smmDGet("smm.daily." + kSmmDCSwitchArbitrage)); }
boolean smmDCStorePricingOn() { return smmDCSwitchOnFrom(smmDGet("smm.daily." + kSmmDCSwitchStorePricing)); }

// #390 W4: the approved sinks for a gem (none until Sacha records a yes).
SmmDCSSink [int] smmDCApprovedSinksFor(item gem) {
	SmmDCSSink [int] out;
	if (gem == $item[none]) return out;
	foreach i, s in smmDCSParseSinksFrom(smmDSetting("crimboApprovedSinks"))
		if (s.gem.to_lower_case() == gem.name.to_lower_case()) out[count(out)] = s;
	return out;
}
// #390 3.4: spare gems crimbo.store may list and crimbo.shop may spend. With
// smm.daily.crimboStorePricing on, tomorrow's 10 vapor rubies and the
// approved sinks' reserves stay (until the event ends).
boolean smmDCHoldVaporRubies() {
	return smmDCStorePricingOn() && smmDSettingBool("crimboVapor") && !smmDCEventEnded();
}
// The spare rubies held for tomorrow's vapor (allocated before any sink).
int smmDCVaporHoldNow(item gem) {
	if (gem == $item[none] || gem.name != "Hell ruby" || !smmDCHoldVaporRubies()) return 0;
	return min(max(0, smmDCSpareGemsAboveReserve(gem)), kSmmDCRubiesPerVapor);
}
// The spare gems each approved sink of the gem holds, in listed order, after
// the vapor's rubies, so no copy counts twice.
int [int] smmDCSinkHeldNow(item gem, SmmDCSSink [int] sinks) {
	int [int] targets;
	foreach i, s in sinks targets[i] = s.reserveTarget;
	return smmDCSSinkHeldFrom(smmDCSpareGemsAboveReserve(gem), smmDCVaporHoldNow(gem), targets);
}
// #390 3.4: gems held for the approved sinks (released at the event's end).
int smmDCSinkReserveNow(item gem) {
	if (!smmDCStorePricingOn() || smmDCReservesReleased()) return 0;
	int held = 0;
	foreach i, n in smmDCSinkHeldNow(gem, smmDCApprovedSinksFor(gem)) held += n;
	return held;
}
int smmDCGemsForMarket(item gem) {
	if (gem == $item[none]) return 0;
	int base = smmDCSGemsForMarketFrom(smmDCSpareGemsAboveReserve(gem), gem.name == "Hell ruby", smmDCHoldVaporRubies(), kSmmDCRubiesPerVapor);
	return max(0, base - smmDCSinkReserveNow(gem));
}
void smmDCNoteGemShop(item it, int before, int after) {
	SmmDCSGemShop [int] m = smmDCSParseGemShopFrom(smmDGet(kSmmDCSGemShopKey));
	smmDCSNoteGemShopFrom(m, it.to_int(), gameday_to_int(), before, after);
	smmDSet(kSmmDCSGemShopKey, smmDCSFormatGemShop(m));
}

// Additional Hell rubies needed in inventory before smmDCSpareGemsAboveReserve(ruby)
// reaches kSmmDCRubiesPerVapor, accounting for any deficit below the gem reserve
// or Museum reserve (unlike clamped spare rubies).
int smmDCAdditionalRubiesNeededFrom(int invAmount, int signedMuseumSpare, int gemReserve) {
	return max(0, max(0, gemReserve) + kSmmDCRubiesPerVapor - min(max(0, invAmount), signedMuseumSpare));
}

int smmDCAdditionalRubiesNeededNow(item ruby) {
	if (ruby == $item[none]) return kSmmDCRubiesPerVapor;
	if (smmPXGemPendingBlocksItem(smmDGet(kSmmPXGemPendingKey), "Hell ruby")) return 1000000;
	if (smmMuseumEnabled() && is_displayable(ruby) && !smmMuseumGoal(ruby).known) return 1000000;
	int signedMuseumSpare = smmMuseumEnabled() && is_displayable(ruby)
		? (smmMuseumOwnedCopies(ruby) - smmMuseumReservedCopies(ruby, false))
		: smmMuseumOwnedCopies(ruby);
	return smmDCAdditionalRubiesNeededFrom(item_amount(ruby), signedMuseumSpare, smmDCGemReserve());
}
boolean smmDCIsGem(string name) {
	return name == "Hell diamond" || name == "Hell ruby" || name == "Hell sapphire"
		|| name == "Hell emerald" || name == "Hell hematite" || name == "Hell amethyst";
}

// Realizable market value of chicken vapor: live mall_price when > 0, else dcVal.
float smmDCVaporMarketValue(float dcVal, int livePrice) {
	return livePrice > 0 ? livePrice.to_float() : max(0.0, dcVal);
}

// Effective opportunity cost of consuming 1 spare owned chicken vapor.
// Capped at live mall_price when > 0 so a live mall buy never undercuts a spare owned copy.
float smmDCVaporOwnedEffectiveCost(float ownedVal, float vaporMarket, int livePrice) {
	float opp = max(max(0.0, ownedVal), max(0.0, vaporMarket));
	return livePrice > 0 ? min(opp, livePrice.to_float()) : opp;
}

// Opportunity cost of 10-ruby vapor exchange (shared across Phase 2/5/diet).
float smmDCVaporRubyEffectiveCost(float rubyOpp, float vaporMarket) {
	return max(rubyOpp, vaporMarket);
}

float [string] smmDCVaporCostsFrom(boolean hasOwnedSpare, float ownedVal, boolean hasSpareRubies,
		float rubyOpp, float dcVal, int livePrice, int priceCap) {
	float [string] costs;
	float vaporMarket = smmDCVaporMarketValue(dcVal, livePrice);
	costs["owned"] = hasOwnedSpare ? smmDCVaporOwnedEffectiveCost(ownedVal, vaporMarket, livePrice) : -1;
	costs["rubies"] = hasSpareRubies ? smmDCVaporRubyEffectiveCost(rubyOpp, vaporMarket) : -1;
	costs["mall"] = (priceCap > 0 && livePrice > 0 && livePrice <= priceCap) ? livePrice.to_float() : -1;
	return costs;
}

float smmDCValue(item it);

float [string] smmDCVaporCosts(item vapor, item ruby) {
	float average = smmSpendAveragePrice(vapor);
	int cap = average > 0 ? smmPriceCap(average) : 0;
	int live = mall_price(vapor);
	// spare copies count only in inventory: the shop and use() take them from there
	boolean hasOwned = item_amount(vapor) > 0 && smmMuseumSpareCopies(vapor) > 0;
	boolean hasRubies = ruby != $item[none] && smmDCSpareGemsAboveReserve(ruby) >= kSmmDCRubiesPerVapor;
	return smmDCVaporCostsFrom(hasOwned, hasOwned ? smmMuseumOwnedValue(vapor, 1) : 0.0,
		hasRubies, hasRubies ? smmMuseumOwnedValue(ruby, kSmmDCRubiesPerVapor) : 0.0,
		smmDCValue(vapor), live, cap);
}

string smmDCVaporReady() {
	item vapor = smmDCItem("chicken vapor");
	return smmDCVaporBlock(vapor != $item[none], smmDSettingBool("crimboVapor"),
		get_property("_chickenVaporUsed") == "true", smmDGet(kSmmDCVaporKey) == smmDEpoch());
}

boolean smmDCVaporDone() { return get_property("_chickenVaporUsed") == "true" || smmDGet(kSmmDCVaporKey) == smmDEpoch(); }

// Cumulative daily diet budget cap on Crimbo-first days (1.5x allowance + cash).
int smmDCDietBudgetCap(int configuredBudget, int spentToday, boolean spendStarted,
		int spendBudget, int myMeat, int meatReserve, int reservedOperating, int museumFloor) {
	int cfg = max(0, configuredBudget);
	int spent = max(0, spentToday);
	if (!spendStarted) return min(cfg, spent); // unverified ledger: 0 new purchases
	int cashRoom = max(0, myMeat - max(0, meatReserve) - max(0, reservedOperating));
	int allowRoom = floor(max(0, spendBudget - max(0, reservedOperating) - max(0, museumFloor)) / 1.5);
	int remainingSafe = min(cashRoom, allowRoom);
	return min(cfg, spent + remainingSafe);
}

// Only complete 3-field records pass; truncated/corrupt records fail closed.
boolean smmDCVaporAttemptBlocked(string raw, string epoch) {
	if (raw == "" || epoch == "") return false;
	string [int] segs = split_string(raw, "\\|");
	if (count(segs) != 3) return true;
	boolean validSrc = segs[1] == "rubies" || segs[1] == "mall";
	boolean validSt = segs[2] == "pending" || segs[2] == "ok" || segs[2] == "no_tx" || segs[2] == "ambiguous";
	if (!validSrc || !validSt) return true;
	if (segs[0] != epoch) return !create_matcher("^\\d{8}:\\d+:\\d+$", segs[0]).find();
	return segs[2] != "no_tx";
}

// 3-state vapor tx classification ("ok" | "no_tx" | "ambiguous").
string smmDCVaporClassifyTx(boolean callOk, int beforeVapor, int afterVapor, int beforeAsset, int afterAsset, int maxExpectedSpend, boolean exactSpend) {
	int vDelta = afterVapor - beforeVapor; int aSpent = beforeAsset - afterAsset;
	if (vDelta == 0 && aSpent == 0) return callOk ? "ambiguous" : "no_tx";
	if (vDelta == 1 && aSpent > 0) {
		if (exactSpend) return aSpent == maxExpectedSpend ? "ok" : "ambiguous";
		if (maxExpectedSpend <= 0 || aSpent <= maxExpectedSpend) return "ok";
	}
	return "ambiguous";
}

// Worst-case 1.5x allowance cap for mall vapor buy (caller must reject <= 0).
int smmDCVaporMallBuyCap(boolean fenced, boolean dryRun, boolean spendStarted, int spendBudget,
		int myMeat, int meatReserve, int reservedOperating, int museumFloor, float avg, int turnValue) {
	if (fenced || dryRun || !spendStarted || avg <= 0.0 || turnValue <= 0) return 0;
	int allowCap = floor(max(0, spendBudget - max(0, reservedOperating) - max(0, museumFloor)) / 1.5);
	int cashCap = max(0, myMeat - max(0, meatReserve) - max(0, reservedOperating));
	return max(0, min(min(allowCap, cashCap), min(smmPriceCap(avg), kSmmDCVaporAdventures * turnValue - 1)));
}

int smmDCVaporMallHeadroom(boolean fenced, boolean dryRun, boolean spendStarted, int spendBudget,
		int myMeat, int meatReserve, int reservedOperating, int museumFloor, float avg, int turnValue, int vMallPrice) {
	if (vMallPrice <= 0) return -1;
	if (smmDCVaporMallBuyCap(fenced, dryRun, spendStarted, spendBudget, myMeat, meatReserve, reservedOperating, museumFloor, avg, turnValue) < vMallPrice) return -1;
	int allowCap = floor(max(0, spendBudget - max(0, reservedOperating) - max(0, museumFloor)) / 1.5);
	int cashCap = max(0, myMeat - max(0, meatReserve) - max(0, reservedOperating));
	return max(0, min(allowCap, cashCap) - vMallPrice);
}

boolean smmDCVaporWorth(float next5TurnsVal, float rubyOppCost, float vaporMarketVal) {
	if (next5TurnsVal <= 0.0) return false;
	float opp = max(max(0.0, rubyOppCost), max(0.0, vaporMarketVal));
	return opp > 0.0 && next5TurnsVal > opp;
}

boolean smmDCVaporRubyRecipeOk(int [item] costs, item ruby) {
	return ruby != $item[none] && count(costs) == 1 && (costs contains ruby) && costs[ruby] == kSmmDCRubiesPerVapor;
}

boolean smmDCVaporDeferredRetryAllowed(string deferredEpoch, string retryDoneEpoch, string attemptRaw, string epoch,
		boolean settingOn, string taskMode, boolean failedToday, boolean sober, boolean clean,
		boolean rolloverOk, boolean usedToday, int spareRubies) {
	if (epoch == "" || deferredEpoch != epoch || retryDoneEpoch == epoch || smmDCVaporAttemptBlocked(attemptRaw, epoch)) return false;
	return settingOn && taskMode == "on" && !failedToday && sober && clean && rolloverOk && !usedToday && spareRubies >= kSmmDCRubiesPerVapor;
}

string smmDCVaporAcquireState(string way, item vapor, int turnValue, int reservedOperating) {
	string epoch = smmDEpoch();
	if (smmDCVaporAttemptBlocked(smmDGet(kSmmDCVaporAttemptKey), epoch)) return "ambiguous";
	if (way == "owned") return (item_amount(vapor) > 0 && smmMuseumSpareCopies(vapor) > 0) ? "ok" : "no_tx";
	boolean fenced = get_property("smm.daily.buyFence") != ""; boolean dry = smmSpendDryRun();
	if (way == "rubies") {
		if (fenced || dry) return "no_tx";
		item ruby = smmDCItem("Hell ruby");
		if (ruby == $item[none] || smmDCSpareGemsAboveReserve(ruby) < kSmmDCRubiesPerVapor || !smmDCShopSellsVapor()) return "no_tx";
		coinmaster store = "A Demonic Store".to_coinmaster();
		if (store == $coinmaster[none] || !is_accessible(store) || !smmDCVaporRubyRecipeOk(sell_cost(store, vapor), ruby)) return "no_tx";
		int beforeVapor = item_amount(vapor); int beforeRuby = item_amount(ruby);
		smmDSet(kSmmDCVaporAttemptKey, epoch + "|rubies|pending");
		boolean callOk = buy(store, 1, vapor);
		string state = smmDCVaporClassifyTx(callOk, beforeVapor, item_amount(vapor), beforeRuby, item_amount(ruby), kSmmDCRubiesPerVapor, true);
		smmDSet(kSmmDCVaporAttemptKey, epoch + "|rubies|" + state);
		return state;
	}
	if (way == "mall") {
		int buyCap = smmDCVaporMallBuyCap(fenced, dry, smmSpendStarted(), smmSpendBudget(),
			my_meat(), smmDSettingInt("meatReserve"), reservedOperating,
			smmDSettingInt("crimboMuseumAllowanceFloor"), smmSpendAveragePrice(vapor), turnValue);
		int price = mall_price(vapor);
		if (buyCap <= 0 || price <= 0 || price > buyCap) return "no_tx";
		int beforeVapor = item_amount(vapor); int beforeMeat = my_meat();
		smmDSet(kSmmDCVaporAttemptKey, epoch + "|mall|pending");
		int bought = buy(1, vapor, buyCap);
		string state = smmDCVaporClassifyTx(bought > 0, beforeVapor, item_amount(vapor), beforeMeat, my_meat(), buyCap, false);
		smmDSet(kSmmDCVaporAttemptKey, epoch + "|mall|" + state);
		return state;
	}
	return "no_tx";
}

boolean smmDCVaporAcquire(string way, item vapor, int turnValue) { return smmDCVaporAcquireState(way, vapor, turnValue, 0) == "ok"; }
boolean smmDCShouldDeferVapor(boolean usedToday, boolean rubyKnown) { return !usedToday && rubyKnown; }
boolean smmDCVaporOwnedExecutable(boolean hasOwnedSpare, float ownedCost, int effectiveTurnVal) {
	return hasOwnedSpare && effectiveTurnVal > 0 && ownedCost >= 0.0 && ownedCost < (kSmmDCVaporAdventures * effectiveTurnVal).to_float();
}
boolean smmDCVaporRubiesExecutable(int rubyTurns, boolean vaporDone, float rubyCost, int effectiveTurnVal, boolean unboundedRetryOpen) {
	if (rubyTurns < 0) return false;
	if (rubyTurns == 0) return (!vaporDone && effectiveTurnVal > 0 && rubyCost >= 0.0 && rubyCost < (kSmmDCVaporAdventures * effectiveTurnVal).to_float()) || unboundedRetryOpen;
	return unboundedRetryOpen;
}
boolean smmDCVaporCanStillAcquire(boolean settingOn, string taskMode, boolean failedToday, boolean usedToday,
		string attemptRaw, string vaporDoneEpoch, string deferredEpoch, string retryDoneEpoch, string epoch,
		boolean hasOwnedSpare, boolean hasRubiesOrFutureLab, boolean canMallBuy, boolean unboundedRetryOpen) {
	if (epoch == "" || !settingOn || taskMode != "on" || failedToday || usedToday || smmDCVaporAttemptBlocked(attemptRaw, epoch)) return false;
	if (vaporDoneEpoch == epoch) return deferredEpoch == epoch && retryDoneEpoch != epoch && unboundedRetryOpen && hasRubiesOrFutureLab;
	return hasOwnedSpare || hasRubiesOrFutureLab || canMallBuy;
}
boolean smmDCVaporCanStillAcquire(boolean s, string m, boolean f, boolean u, string a, string vd, string d, string rd, string e, boolean ho, boolean hr, boolean cm) {
	return smmDCVaporCanStillAcquire(s, m, f, u, a, vd, d, rd, e, ho, hr, cm, true);
}

void smmDCVaporWithReserve(int reservedOperating) {
	string task = "crimbo.vapor";
	string epoch = smmDEpoch();
	item vapor = smmDCItem("chicken vapor");
	item ruby = smmDCItem("Hell ruby");
	if (smmDCVaporAttemptBlocked(smmDGet(kSmmDCVaporAttemptKey), epoch)) {
		smmDLog(task, "NOTE", "halted chicken vapor: prior attempt for today is pending/ambiguous (" + smmDGet(kSmmDCVaporAttemptKey) + ")");
		smmDTaskProblem = "chicken vapor has an unresolved pending/ambiguous acquisition (" + smmDGet(kSmmDCVaporAttemptKey) + ")";
		smmDSet(kSmmDCVaporKey, epoch);
		return;
	}
	float [string] costs = smmDCVaporCosts(vapor, ruby);
	int turnVal = smmDCEffectiveTurnValue();
	int worth = kSmmDCVaporAdventures * turnVal;
	string way = smmDCVaporWay(costs, turnVal);
	if (way == "") {
		smmDLog(task, "NOTE", "no chicken vapor today: owned " + costs["owned"].to_int() + ", 10 rubies " + costs["rubies"].to_int()
			+ ", mall " + costs["mall"].to_int() + " (-1 is none), against " + worth + " for 5 adventures");
		if (smmDSwitchOn("crimboVaporDeferred") && smmDCShouldDeferVapor(get_property("_chickenVaporUsed") == "true", ruby != $item[none]))
			smmDSet(kSmmDCVaporDeferredKey, epoch);
		smmDSet(kSmmDCVaporKey, epoch);
		return;
	}
	// Try cheapest source first; fall through ONLY on confirmed "no_tx".
	// Any "ambiguous" outcome halts immediately to prevent duplicate buys.
	string source = "";
	while (way != "") {
		string st = smmDCVaporAcquireState(way, vapor, turnVal, reservedOperating);
		if (st == "ok") { source = way; break; }
		if (st == "ambiguous") {
			smmDTaskProblem = "chicken vapor acquisition via " + way + " was ambiguous; halting further vapor purchases";
			smmDLog(task, "FAIL", smmDTaskProblem);
			smmDSet(kSmmDCVaporKey, epoch);
			return;
		}
		smmDLog(task, "NOTE", "chicken vapor by " + way + " confirmed no_tx");
		remove costs[way];
		way = smmDCVaporWay(costs, turnVal);
	}
	// decided for today either way: a rerun must not buy another one
	smmDSet(kSmmDCVaporKey, epoch);
	if (source == "") {
		if (smmDSwitchOn("crimboVaporDeferred") && get_property("_chickenVaporUsed") != "true" && !smmDCVaporAttemptBlocked(smmDGet(kSmmDCVaporAttemptKey), epoch))
			smmDSet(kSmmDCVaporDeferredKey, epoch);
		smmDLog(task, "NOTE", "no chicken vapor to use: every way confirmed no_tx");
		return;
	}
	int adventures = my_adventures();
	boolean used = use(1, vapor);
	int gained = my_adventures() - adventures;
	boolean verified = used && gained >= kSmmDCVaporAdventures && get_property("_chickenVaporUsed") == "true";
	smmDLog(task, "NOTE", (verified ? "used" : "could not verify use of") + " chicken vapor (" + source + "): " + gained + " adventures");
	if (!verified) smmDTaskProblem = "using chicken vapor (" + source + ") did not confirm +5 adventures and _chickenVaporUsed";
}

void smmDCVapor() {
	smmDCVaporWithReserve(0);
}

// Single post-labyrinth "rubies"-only deferred retry (Workstream C.2).
// Never buys from the mall; charges full market opportunity cost max(rubyOppCost, vaporMarketVal).
boolean smmDCVaporRetryDeferred(float next5TurnsVal) {
	string epoch = smmDEpoch();
	item vapor = smmDCItem("chicken vapor");
	item ruby = smmDCItem("Hell ruby");
	if (vapor == $item[none] || ruby == $item[none]) return false;
	string mode = (smmDTaskIndex contains "crimbo.vapor") ? smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.vapor"]]) : "off";
	boolean rolloverOk = smmDSecondsToRollover() >= smmDRolloverBufferMinNow() * 60;
	int spareRubies = smmDCSpareGemsAboveReserve(ruby);
	if (!smmDCVaporDeferredRetryAllowed(smmDCVaporDeferredEpochNow(), smmDGet(kSmmDCVaporRetryDoneKey),
			smmDGet(kSmmDCVaporAttemptKey), epoch, smmDSettingBool("crimboVapor"), mode,
			smmDGet("_smm.daily.failed.crimbo.vapor") == epoch, my_inebriety() <= inebriety_limit(),
			current_round() == 0 && !handling_choice(), rolloverOk, get_property("_chickenVaporUsed") == "true", spareRubies))
		return false;
	float rubyOpp = smmMuseumOwnedValue(ruby, kSmmDCRubiesPerVapor);
	float vaporMarket = smmDCVaporMarketValue(smmDCValue(vapor), mall_price(vapor));
	if (!smmDCVaporWorth(next5TurnsVal, rubyOpp, vaporMarket)) return false;
	smmDSet(kSmmDCVaporRetryDoneKey, epoch);
	string st = smmDCVaporAcquireState("rubies", vapor, smmDCEffectiveTurnValue(), 0);
	if (st != "ok") {
		if (st == "ambiguous") {
			smmDTaskProblem = "deferred chicken vapor rubies acquisition was ambiguous";
			smmDLog("crimbo.vapor", "FAIL", smmDTaskProblem);
		}
		return false;
	}
	int advBefore = my_adventures();
	boolean used = use(1, vapor);
	int gained = my_adventures() - advBefore;
	boolean verified = used && gained >= kSmmDCVaporAdventures && get_property("_chickenVaporUsed") == "true";
	smmDLog("crimbo.vapor", "NOTE", (verified ? "deferred rubies retry used" : "deferred rubies retry failed to verify") + " chicken vapor: +" + gained + " adventures");
	if (!verified) smmDTaskProblem = "deferred chicken vapor use failed verification";
	return verified;
}

// All unread sin grimoires currently in inventory (copy #1 always eligible).
string [int] smmDCGrimoiresToRead() {
	string [int] found;
	string [string] books = smmDCGrimoires();
	foreach name, skillName in books {
		item book = smmDCItem(name);
		skill sk = smmDCSkill(skillName);
		boolean known = book != $item[none] && sk != $skill[none];
		if (smmDCGrimoireBlock(known, known && have_skill(sk), known ? item_amount(book) : 0, 1) == "")
			found[count(found)] = name;
	}
	return found;
}

string smmDCGrimoireToRead() {
	string [int] found = smmDCGrimoiresToRead();
	return count(found) > 0 ? found[0] : "";
}

// Forward declaration: smmDCValue is defined in the Market reads section below.
float smmDCValue(item it);

// Count readable owned copies across inventory, closet, and storage even when
// KoLmafia's autoSatisfyWithCloset/autoSatisfyWithStorage are false.
int smmDCOwnedReadableCopiesFrom(int invAmt, int closetAmt, int storageAmt, int availAmt) {
	return max(max(0, availAmt), max(0, invAmt) + max(0, closetAmt) + max(0, storageAmt));
}

int smmDCOwnedReadableCopies(item it) {
	if (it == $item[none]) return 0;
	return smmDCOwnedReadableCopiesFrom(item_amount(it), closet_amount(it), storage_amount(it), available_amount(it));
}

// Fail-closed shop recipe verification: exact single currency and exact cost.
boolean smmDCGluttonyRecipeMatches(int [item] costs, item expectedCurrency, int expectedAmount) {
	if (expectedCurrency == $item[none] || expectedAmount <= 0) return false;
	return count(costs) == 1 && (costs contains expectedCurrency) && costs[expectedCurrency] == expectedAmount;
}

boolean smmDCGluttonyPurchaseVerified(boolean bought, int beforeBook, int afterBook, int beforeGem, int afterGem) {
	return bought && afterBook == beforeBook + 1 && (beforeGem - afterGem) == kSmmDCGluttonyAmethysts;
}

boolean smmDCGluttonyBuyReady() {
	item book = smmDCItem("Grimoire of Gluttony");
	skill sk = smmDCSkill("Gluttony Enthusiast");
	item amethyst = smmDCItem("Hell amethyst");
	if (book == $item[none] || sk == $skill[none] || amethyst == $item[none]) return false;
	if (have_skill(sk) || smmDCOwnedReadableCopies(book) != 0) return false;
	int spare = smmDCSpareGemsAboveReserve(amethyst);
	if (item_amount(amethyst) < kSmmDCGluttonyAmethysts || spare < kSmmDCGluttonyAmethysts) return false;
	coinmaster store = "A Demonic Store".to_coinmaster();
	if (store == $coinmaster[none] || !is_accessible(store) || !sells_item(store, book)) return false;
	if (!smmDCGluttonyRecipeMatches(sell_cost(store, book), amethyst, kSmmDCGluttonyAmethysts)) return false;
	float gemVal = max(smmDCValue(amethyst), mall_price(amethyst).to_float());
	return smmDCGluttonyBuyEligible(true, false, 0, spare, gemVal, mall_price(book));
}

boolean smmDCGluttonyBuyApproved() {
	return smmDGet(kSmmDCBuyGluttonyKey) == "true" && smmDCGluttonyBuyReady();
}

boolean smmDCGluttonyBuyFenced() {
	return smmDBuyFenceExternalFor("crimbo.grimoires");
}

string smmDCGluttonyBuyBlockFrom(boolean approved, boolean fenced, boolean dryRun) {
	if (!approved) return "";
	if (fenced) return "Grimoire of Gluttony purchase blocked (buy fence active)";
	if (dryRun) return "Grimoire of Gluttony purchase blocked (dry run active)";
	return "";
}

string smmDCGluttonyBuyBlockNow(boolean approved) {
	return smmDCGluttonyBuyBlockFrom(approved, smmDCGluttonyBuyFenced(), smmSpendDryRun());
}

boolean smmDCGluttonyBuyActionable(boolean approved) {
	return approved && smmDCGluttonyBuyBlockNow(approved) == "";
}

boolean smmDCGluttonyBuyActionable() {
	return smmDCGluttonyBuyActionable(smmDCGluttonyBuyApproved());
}

boolean smmDCShouldReadAfterGluttonyBuy(boolean attempted, boolean verified) {
	return !attempted || verified;
}

// Consume buy approval immediately before invoking buy() so an aborted or
// interrupted purchase never retains "true" for a subsequent retry.
void smmDCBeginGluttonyPurchase() {
	smmDSet(kSmmDCBuyGluttonyKey, "false");
}

// Persist post-purchase approval state independently of kSmmDCGrimoiresOkKey:
// verified exact 1,000-amethyst purchases become "verified" (read-approved
// without suppressing later grimoire prompts); failures stay "false".
boolean smmDCSettleGluttonyPurchase(boolean verified) {
	smmDSet(kSmmDCBuyGluttonyKey, verified ? "verified" : "false");
	return verified;
}

boolean smmDCGrimoiresDoneFrom(int unreadCount, boolean gluttonyApproved) {
	return unreadCount == 0 && !gluttonyApproved;
}

// Why no grimoire is read, "" when at least one approved unread book is held
// or an approved, unblocked 1,000-amethyst Grimoire of Gluttony purchase is ready.
string smmDCGrimoiresReadyFrom(boolean on, string candidate, string ok) {
	if (!on) return "smm.daily.crimboGrimoires is false";
	if (candidate == "") return "no unread sin grimoire";
	if (!smmDCGrimoireApproved(candidate, ok)) return "not allowed today: ask.crimbo got no yes for reading " + candidate;
	return "";
}

string smmDCGrimoiresReady() {
	if (!smmDSettingBool("crimboGrimoires")) return smmDCGrimoiresReadyFrom(false, "", "");
	boolean buyApproved = smmDCGluttonyBuyApproved();
	if (smmDCGluttonyBuyActionable(buyApproved)) return "";
	string ok = smmDGet(kSmmDCGrimoiresOkKey);
	string buyState = smmDGet(kSmmDCBuyGluttonyKey);
	string [int] candidates = smmDCGrimoiresToRead();
	foreach i, name in candidates
		if (smmDCGrimoireReadApproved(name, ok, buyState)) return "";
	string buyBlock = smmDCGluttonyBuyBlockNow(buyApproved);
	if (buyBlock != "") return buyBlock;
	if (count(candidates) == 0) return smmDCGrimoiresReadyFrom(true, "", ok);
	return smmDCGrimoiresReadyFrom(true, candidates[0], ok);
}

boolean smmDCGrimoiresDone() { return smmDCGrimoiresDoneFrom(count(smmDCGrimoiresToRead()), smmDCGluttonyBuyApproved()); }

void smmDCReadGrimoires() {
	if (smmDCGluttonyBuyApproved()) {
		string block = smmDCGluttonyBuyBlockNow(true);
		if (block != "") {
			smmDLog("crimbo.grimoires", "NOTE", "skipped " + block);
		} else {
			item book = smmDCItem("Grimoire of Gluttony");
			item amethyst = smmDCItem("Hell amethyst");
			coinmaster store = "A Demonic Store".to_coinmaster();
			if (!smmDCGluttonyRecipeMatches(sell_cost(store, book), amethyst, kSmmDCGluttonyAmethysts)) {
				smmDCSettleGluttonyPurchase(false);
				smmDTaskProblem = "A Demonic Store recipe for Grimoire of Gluttony does not match 1,000 Hell amethysts";
				smmDLog("crimbo.grimoires", "FAIL", smmDTaskProblem);
				return;
			}
			int beforeBook = item_amount(book);
			int beforeGem = item_amount(amethyst);
			smmDCBeginGluttonyPurchase();
			boolean bought = buy(store, 1, book);
			int afterBook = item_amount(book);
			int afterGem = item_amount(amethyst);
			boolean verified = smmDCGluttonyPurchaseVerified(bought, beforeBook, afterBook, beforeGem, afterGem);
			smmDCSettleGluttonyPurchase(verified);
			if (verified) {
				smmDLog("crimbo.grimoires", "NOTE", "crafted Grimoire of Gluttony copy #1 for 1,000 spare Hell amethysts");
			} else {
				smmDTaskProblem = "crafting Grimoire of Gluttony at A Demonic Store failed or spent unexpected amethyst count (" + (beforeGem - afterGem) + ")";
				smmDLog("crimbo.grimoires", "FAIL", smmDTaskProblem);
			}
			if (!smmDCShouldReadAfterGluttonyBuy(true, verified)) return;
		}
	}
	string approved = smmDGet(kSmmDCGrimoiresOkKey);
	string buyState = smmDGet(kSmmDCBuyGluttonyKey);
	string [string] books = smmDCGrimoires();
	foreach name, skillName in books {
		if (!smmDCGrimoireReadApproved(name, approved, buyState)) continue;
		item book = smmDCItem(name);
		skill sk = smmDCSkill(skillName);
		boolean known = book != $item[none] && sk != $skill[none];
		if (smmDCGrimoireBlock(known, known && have_skill(sk), known ? item_amount(book) : 0, 1) != "")
			continue;
		boolean used = use(1, book);
		smmDLog("crimbo.grimoires", "NOTE", "read " + name + ": " + (have_skill(sk) ? "learned " : "did not learn ") + skillName);
		if (!used || !have_skill(sk)) smmDTaskProblem = "reading " + name + " did not teach " + skillName;
	}
}

// ---------------------------------------------------------------------------
// Market rules (the council plan, 2026-12-16; docs/daily-script.md)
//
// Prices halved from 15 to 16 Dec, so during the event an item is worth
// 0.7 x the lower of Pricegun's last-day average (its all-history average
// when it has no daily bucket) and the median of its last 20 sales. The
// pickaxe is liquid and steady: 0.9 x its last-day average. A day's sales of
// one item are capped at a quarter of the market's mean day over its three
// newest whole days (at least 1; plan v5 3.2 lifted the limit of 3 on items
// made at A Demonic Store). The callers take own unsold stock off the cap.

record SmmDCMarket {
	float lastDay;      // the newest daily bucket's average price, 0 when none
	int lastDayVolume;  // copies sold in that bucket
	float weekDailyVolume; // average copies a day over the 7 newest days (#390 P(e) (b))
	float threeDayVolume; // mean copies a day over the 3 newest whole days the item has existed (plan v5 3.2)
	boolean wholeDay;     // a whole-day bucket exists, so threeDayVolume is read even at 0 (#495)
	float median;       // median unit price of the last 20 sales, 0 when none
	float overall;      // Pricegun's time-weighted value, 0 when none
};

float smmDCMedian(float [int] prices) {
	int n = count(prices);
	if (n == 0) return 0;
	sort prices by value;
	return n % 2 == 1 ? prices[n / 2] : (prices[n / 2 - 1] + prices[n / 2]) / 2.0;
}

// Plan v5 3.2 (#472): the mean copies a day over the three days ending at the
// newest whole day before `today` (yyyyMMdd; the newest bucket when it is not
// a date), counting only the days since the item's first daily bucket. A day
// without a bucket inside that span sold 0. 0 when there is no whole day yet.
// The day number of that newest whole day, 0 when there is none.
int smmDCNewestWholeDayFrom(int [string] volumeByDay, string today) {
	int todayN = smmDCSDayNumberFrom(today);
	int anchor = 0;
	foreach d in volumeByDay {
		int n = smmDCSDayNumberFrom(d);
		if (n > 0 && (todayN <= 0 || n < todayN)) anchor = max(anchor, n);
	}
	return anchor;
}
float smmDCThreeDayVolumeFrom(int [string] volumeByDay, string today) {
	int anchor = smmDCNewestWholeDayFrom(volumeByDay, today);
	if (anchor <= 0) return 0.0;
	int first = 0;
	foreach d in volumeByDay {
		int n = smmDCSDayNumberFrom(d);
		if (n > 0 && (first == 0 || n < first)) first = n;
	}
	int days = min(3, anchor - first + 1);
	int sum = 0;
	foreach d, v in volumeByDay {
		int n = smmDCSDayNumberFrom(d);
		if (n > 0 && n <= anchor && anchor - n < days) sum += max(0, v);
	}
	return sum / days.to_float();
}

SmmDCMarket smmDCParseMarket(string text, int id, string today) {
	SmmDCMarket market;
	market.overall = smmPricegunParseAverage(text, id);
	matcher history = create_matcher("\"history\"\\s*:\\s*\\[([^\\]]*)\\]", text);
	if (history.find()) {
		matcher day = create_matcher("\"date\"\\s*:\\s*\"([^\"]+)\"[^{}]*?\"volume\"\\s*:\\s*([0-9]+)[^{}]*?\"price\"\\s*:\\s*\\{\\s*\"__decimal__\"\\s*:\\s*\"([0-9.]+)\"", history.group(1));
		string newest = "";
		int [string] byDay;
		while (day.find()) {
			string rawDate = day.group(1);
			string d = "";
			if (length(rawDate) >= 10) d = rawDate.substring(0, 4) + rawDate.substring(5, 7) + rawDate.substring(8, 10);
			if (d != "") byDay[d] += day.group(2).to_int();
			if (day.group(1) <= newest) continue;
			newest = day.group(1);
			market.lastDayVolume = day.group(2).to_int();
			market.lastDay = day.group(3).to_float();
		}
		market.weekDailyVolume = smmDCSWeekDailyVolumeFrom(byDay, today);
		market.threeDayVolume = smmDCThreeDayVolumeFrom(byDay, today);
		market.wholeDay = smmDCNewestWholeDayFrom(byDay, today) > 0;
	}
	matcher sales = create_matcher("\"sales\"\\s*:\\s*\\[([^\\]]*)\\]", text);
	if (sales.find()) {
		float [int] prices;
		matcher unit = create_matcher("\"unitPrice\"\\s*:\\s*\\{\\s*\"__decimal__\"\\s*:\\s*\"([0-9.]+)\"", sales.group(1));
		while (unit.find() && count(prices) < 20) prices[count(prices)] = unit.group(1).to_float();
		market.median = smmDCMedian(prices);
	}
	return market;
}
SmmDCMarket smmDCParseMarket(string text, int id) {
	return smmDCParseMarket(text, id, smmGameDate());
}

// The plan's valuation rule with stale-market guard: if live mall_price is
// below 70% of Pricegun's last-day average, substitute live mall_price (#370).
float smmDCRuleValueWithMall(SmmDCMarket market, boolean pickaxe, int liveMall) {
	float day = market.lastDay > 0 ? market.lastDay : market.overall;
	if (day > 0 && liveMall > 0 && liveMall < 0.70 * day) day = liveMall;
	if (pickaxe) return 0.9 * max(0.0, day);
	float low = day;
	if (market.median > 0 && (low <= 0 || market.median < low)) low = market.median;
	if (low > 0 && liveMall > 0 && liveMall < low) low = liveMall;
	return 0.7 * max(0.0, low);
}

float smmDCRuleValue(SmmDCMarket market, boolean pickaxe) {
	return smmDCRuleValueWithMall(market, pickaxe, 0);
}

// The asking price of a spare copy: the lower of the last-day average and
// the median, never under floor (0 for rolling market ask).
int smmDCListPrice(SmmDCMarket market, int floor) {
	float day = market.lastDay > 0 ? market.lastDay : market.overall;
	float low = day;
	if (market.median > 0 && (low <= 0 || market.median < low)) low = market.median;
	if (low <= 0) return 0; // no market price today: list nothing rather than at an old floor
	return max(max(0, floor), low.to_int());
}

int smmDCSalesCap(int lastDayVolume, boolean storeMade, boolean earlyLiquidity) {
	int cap = max(1, lastDayVolume / 4);
	if (earlyLiquidity && !storeMade) cap = max(5, cap);
	return cap; // plan v5 3.2: no limit of 3 on store-made rows; each still passes smmDCArbitrageOk
}
// The sale copies of a store-made row the limit of 3 allowed before plan v5
// 3.2: that limit less the unsold stock not made today. A 1-gem row's copies
// beyond them must pass the 10-gem rows' test (smmDCShop).
int smmDCOldSalesShareFrom(int cap, int waiting, int madeSales) {
	return max(0, min(3, max(0, cap)) - max(0, max(0, waiting) - max(0, madeSales)));
}
// The volume the cap reads: the 3-day mean whenever a whole day exists (a
// mean of 0 is a real answer, not missing history), or the newest bucket
// alone when the item has no whole day yet (as before plan v5 3.2).
int smmDCCapVolumeFrom(float threeDayVolume, int lastDayVolume, boolean wholeDay) {
	return wholeDay ? max(0, threeDayVolume.to_int()) : max(0, lastDayVolume);
}
int smmDCSalesCap(int lastDayVolume, boolean storeMade) {
	return smmDCSalesCap(lastDayVolume, storeMade, false);
}

// A Demonic Store's 1-gem, 10-gem, and Day 3 100-gem rows (KoLmafia PR #4044).
string [string] smmDCOneGemRows() {
	string [string] rows;
	rows["torment jacks"] = "Hell diamond";
	rows["smoldering fireball"] = "Hell ruby";
	rows["ice-cold bath bomb"] = "Hell sapphire";
	rows["can of Stinky String"] = "Hell emerald";
	rows["cursed top"] = "Hell hematite";
	rows["slimy hand"] = "Hell amethyst";
	return rows;
}
string [string] smmDCTenGemRows() {
	string [string] rows;
	rows["deviled ham"] = "Hell diamond";
	rows["chicken vapor"] = "Hell ruby";
	rows["bloodsicle"] = "Hell sapphire";
	rows["bottle of Lacryma Diaboli"] = "Hell emerald";
	rows["absent turkey"] = "Hell hematite";
	rows["virgin sex on the beach"] = "Hell amethyst";
	return rows;
}
string [string] smmDCHundredGemRows() {
	string [string] rows;
	rows["familiar shackle"] = "Hell diamond";
	rows["charred marionette"] = "Hell ruby";
	rows["snow devil"] = "Hell sapphire";
	rows["Emetize-Me Emily"] = "Hell emerald";
	rows["Madness Ball"] = "Hell hematite";
	rows["crusty sock monkey"] = "Hell amethyst";
	return rows;
}

// Days 1-5 of Crimbo 2026 (2026-12-15 through 2026-12-19) for early-liquidity cap.
boolean smmDCEarlyLiquidityDateOk(string gameDate) {
	return gameDate >= "20261215" && gameDate <= "20261219";
}

// Arbitrage craft gate (10-gem & 100-gem): require valid live mall quotes on
// both sides and a 15% safety margin (#370).
boolean smmDCArbitrageOk(float itemRuleValue, int itemMallPrice, int gemCount, float gemRuleValue, int gemMallPrice) {
	if (gemCount <= 0 || itemMallPrice <= 0 || gemMallPrice <= 0) return false;
	float outVal = itemRuleValue > 0 ? min(itemRuleValue, 0.70 * itemMallPrice) : (0.70 * itemMallPrice);
	float gemCost = max(gemRuleValue, gemMallPrice.to_float());
	return outVal > 0 && gemCost > 0 && outVal > gemCount * gemCost * 1.15;
}

// Utility / Museum copy #1: craft iff live mall quote is known and gem cost <= mall price.
boolean smmDCCraftBeatsMall(int gemCount, float gemValue, int itemMallPrice) {
	if (gemCount <= 0 || gemValue <= 0 || itemMallPrice <= 0) return false;
	return gemCount * gemValue <= itemMallPrice;
}

// Copies of a store item to make today: the Museum still needs `gap`, and the
// sales cap allows `cap` a day, less what was already made today.
int smmDCMakeToday(int gap, int cap, int madeToday) {
	return max(0, max(0, gap) + max(0, cap) - max(0, madeToday));
}

// Crimbo 2026 items kept out of automated listing (all 7 unread & (used)
// Grimoires, jigsaw pieces, Helletite gear/shards, and pickaxes when
// crimboSellPickaxe is false).
boolean [string] smmDCHandSold(boolean sellPickaxe) {
	boolean [string] kept;
	foreach it in $strings[infernal jigsaw puzzle piece, Helletite ring, Helletite earrings, Helletite choker, shard of Helletite,
			gift-wrapping scissors, encoded tattoo, Hellish tattoo,
			flame-broiled sinner, flash-frozen sinner, bile-drowned sinner, oblivion-haunted sinner, lard-bound sinner,
			sizzling soul shackles, freezing soul shackles, stinking soul shackles, eerie soul shackles, greasy soul shackles]
		kept[it] = true;
	if (!sellPickaxe) kept["Crimbonium pickaxe"] = true;
	foreach name in smmDCGrimoires() {
		kept[name] = true;
		kept[name + " (used)"] = true;
	}
	return kept;
}
boolean [string] smmDCHandSold() { return smmDCHandSold(smmDSettingBool("crimboSellPickaxe")); }

string [int] smmDCItemNames() {
	return smmSpendCrimboItemNames();
}

// Crimbo 2026 Advent Calendar items not in smmSpendCrimboItemNames() (#785).
// Kept separate from smmSpendCrimboItemNames() so crimbo.store and crimbo.close
// do not treat them as managed-for-listing items.
string [int] smmDCAdventItemNames() {
	string [int] names;
	foreach i, name in split_string("sublimated cocoa,cookie ashes,peppermint residue,eye-crossing Crimbo sweater", ",")
		names[count(names)] = name;
	return names;
}

// Union of all Crimbo 2026 displayable-item names for the daily Museum refresh:
// smmDCItemNames(), the 4 Advent Calendar items, and Crimbo 2026 tiny plastics.
string [int] smmDCEventMuseumNames() {
	string [int] names;
	boolean [string] seen;
	foreach i, name in smmDCItemNames() {
		string key = name.to_lower_case();
		if (name == "" || (seen contains key)) continue;
		seen[key] = true;
		names[count(names)] = name;
	}
	foreach i, name in smmDCAdventItemNames() {
		string key = name.to_lower_case();
		if (name == "" || (seen contains key)) continue;
		seen[key] = true;
		names[count(names)] = name;
	}
	foreach it in $items[] {
		if (!smmSpendCrimboTinyPlasticFrom(it.name, it.to_int())) continue;
		string key = it.name.to_lower_case();
		if (seen contains key) continue;
		seen[key] = true;
		names[count(names)] = it.name;
	}
	return names;
}

// Active Crimbo 2026 displayable items for daily Museum ranking refresh (#785).
// Empty once smmDCEventEnded() is true.
item [int] smmDCEventMuseumItems() {
	item [int] out;
	if (smmDCEventEnded()) return out;
	boolean [int] seen;
	foreach i, name in smmDCItemNames() {
		item it = smmDCItem(name);
		if (it == $item[none] || !is_displayable(it) || (seen contains it.to_int())) continue;
		seen[it.to_int()] = true;
		out[count(out)] = it;
	}
	foreach i, name in smmDCAdventItemNames() {
		item it = smmDCItem(name);
		if (it == $item[none] || !is_displayable(it) || (seen contains it.to_int())) continue;
		seen[it.to_int()] = true;
		out[count(out)] = it;
	}
	foreach it in $items[] {
		if (!smmSpendCrimboTinyPlasticFrom(it.name, it.to_int()) || !is_displayable(it)) continue;
		if (seen contains it.to_int()) continue;
		seen[it.to_int()] = true;
		out[count(out)] = it;
	}
	return out;
}

// Labyrinth-only bait-robust valuation (isolated from SmmDCMarket/smmDCValue/smmDCListPrice/smmDCStore).
record SmmDCSale { float price; int qty; };

SmmDCSale [int] smmDCParseSales(string text) {
	SmmDCSale [int] out;
	if (text == "") return out;
	matcher startM = create_matcher("\"sales\"\\s*:\\s*\\[", text);
	if (!startM.find()) return out;
	int len = length(text); int depth = 0; int objStart = -1; boolean inStr = false; boolean esc = false;
	for (int i = startM.end(); i < len && count(out) < 20; i++) {
		string ch = char_at(text, i);
		if (inStr) { if (esc) esc = false; else if (ch == "\\") esc = true; else if (ch == "\"") inStr = false; continue; }
		if (ch == "\"") { inStr = true; continue; }
		if (ch == "]" && depth == 0) break;
		if (ch == "{") { if (depth == 0) objStart = i; depth += 1; }
		else if (ch == "}") {
			depth -= 1;
			if (depth < 0) break;
			if (depth == 0 && objStart >= 0) {
				string obj = substring(text, objStart, i + 1); objStart = -1; float price = 0.0;
				matcher upDec = create_matcher("\"unitPrice\"\\s*:\\s*\\{\\s*\"__decimal__\"\\s*:\\s*\"([0-9]+(?:\\.[0-9]+)?)\"", obj);
				if (upDec.find()) price = upDec.group(1).to_float();
				else { matcher upNum = create_matcher("\"unitPrice\"\\s*:\\s*([0-9]+(?:\\.[0-9]+)?)\\s*[,}]", obj); if (upNum.find()) price = upNum.group(1).to_float(); }
				matcher qm = create_matcher("\"quantity\"\\s*:\\s*([0-9]+)\\b", obj);
				int qty = qm.find() ? qm.group(1).to_int() : 0;
				if (price > 0.0 && qty > 0) out[count(out)] = new SmmDCSale(price, qty);
			}
		}
	}
	return out;
}

float smmDCBaitRobustMedian(SmmDCSale [int] sales, float refPrice, int autosell) {
	if (count(sales) == 0) return 0.0;
	int mallMin = max(100, 2 * max(0, autosell));
	SmmDCSale [int] kept; int totalQty = 0;
	foreach i, s in sales {
		if (s.price <= 0.0 || s.qty <= 0) continue;
		if (s.qty == 1 && ((refPrice > 0.0 && s.price < 0.25 * refPrice) || (refPrice > mallMin * 1.5 && s.price <= mallMin))) continue;
		kept[count(kept)] = new SmmDCSale(s.price, s.qty); totalQty += s.qty;
	}
	if (count(kept) == 0 || totalQty <= 0) return 0.0;
	sort kept by value.price;
	int target = (totalQty + 1) / 2; int cum = 0;
	foreach i, s in kept { cum += s.qty; if (cum >= target) return s.price; }
	return kept[count(kept) - 1].price;
}

float smmDCLabyrinthRuleValue(string pgResponse, int id, int autosell, int liveMall) {
	if (!smmPGUsable(id, pgResponse)) return 0.0;
	SmmDCMarket market = smmDCParseMarket(pgResponse, id);
	float refPrice = market.lastDay > 0.0 ? market.lastDay : market.overall;
	float wmed = smmDCBaitRobustMedian(smmDCParseSales(pgResponse), refPrice, autosell);
	float low = refPrice;
	if (wmed > 0.0 && (low <= 0.0 || wmed < low)) low = wmed;
	if (low > 0.0 && liveMall > 0 && liveMall < low) low = liveMall;
	return 0.7 * max(0.0, low);
}

// ---------------------------------------------------------------------------
// Market reads

SmmDCMarket [item] smmDCMarkets;
float [item] smmDCValues;

// The Crimbonium pickaxe's mall price (#576). Uncle P's Antiques sells it too,
// and KoLmafia's mall search counts that NPC offer: mall_price() and
// historical_price() then give Uncle P's price (950,000 on 24 Dec 2026, with
// players from 1,600,000). So it is read from the search's own tiers with the
// NPC offer left out, at the depth mall_price() uses: the fifth-cheapest unit.
// 0 when the players' tiers do not reach it.
int kSmmDCPickaxeDepth = 5;
string kSmmDCPickaxeMallKey = "_smm.crimbo.pickaxeMall"; // cleared at rollover: the last price searched today
int smmDCPickaxeMallFrom(string searchOutput) {
	return smmSpendMallDepthPriceFrom(smmSpendPlayerTiers(smmSpendParseMallTiers(searchOutput)), kSmmDCPickaxeDepth, 0, 0);
}
// The price in a search made now, kept for the day's other readers.
int smmDCPickaxeMallSeen(string searchOutput) {
	int price = smmDCPickaxeMallFrom(searchOutput);
	if (price > 0) smmDSet(kSmmDCPickaxeMallKey, price.to_string());
	return price;
}
// Today's price without a new search when one is known; at most one search a run.
boolean smmDCPickaxeMallTried;
int smmDCPickaxeMall() {
	int seen = smmDGet(kSmmDCPickaxeMallKey).to_int();
	if (seen > 0 || smmDCPickaxeMallTried) return seen;
	smmDCPickaxeMallTried = true;
	return smmDCPickaxeMallSeen(smmSpendSearchMallOutput(smmDCItem("Crimbonium pickaxe")));
}
// mall_price() for a Crimbo item, the pickaxe's NPC offer left out.
int smmDCMallPrice(item it) {
	return it.name == "Crimbonium pickaxe" ? smmDCPickaxeMall() : mall_price(it);
}

SmmDCMarket smmDCMarket(item it) {
	if (smmDCMarkets contains it) return smmDCMarkets[it];
	SmmDCMarket m = smmDCParseMarket(smmPricegunResponse(it), it.to_int());
	if (!smmPricegunSkipMemo()) smmDCMarkets[it] = m;
	return m;
}
float smmDCValue(item it) {
	if (it == $item[none] || !it.tradeable) return 0;
	if (smmDCValues contains it) return smmDCValues[it];
	SmmDCMarket m = smmDCMarket(it);
	boolean skipMemo = smmPricegunSkipMemo();
	float v = smmDCRuleValueWithMall(m, it.name == "Crimbonium pickaxe", smmDCMallPrice(it));
	if (!skipMemo) smmDCValues[it] = v;
	return v;
}
int smmDCCap(item it, boolean storeMade) {
	boolean early = smmDSettingBool("crimboEarlyLiquidity") && smmDCEarlyLiquidityDateOk(smmGameDate());
	SmmDCMarket m = smmDCMarket(it);
	return smmDCSalesCap(smmDCCapVolumeFrom(m.threeDayVolume, m.lastDayVolume, m.wholeDay), storeMade, early);
}

// Copies the Museum still needs held (case plus inventory short of the
// target); 3 copies for an item with no ranking snapshot yet.
int smmDCMuseumGap(item it) {
	if (!smmMuseumEnabled() || !is_displayable(it)) return 0;
	SmmMuseumGoal goal = smmMuseumGoal(it);
	int target = goal.known ? goal.first : 3;
	if (goal.known) return smmMuseumMissing(it, goal); // counts closet and storage copies too
	return max(0, target - smmMuseumDisplay(it) - smmMuseumStock(it));
}

// ---------------------------------------------------------------------------
// crimbo.shop

// The day's target (Museum gap + sales cap) is fixed at the first run, so a
// rerun after an interruption does not count the copies already made twice
// (once as a smaller gap, once as made today).
int smmDCMakeWant(item it, string madeKey, int gemCount) {
	string targetKey = "_smm.daily.crimboMakeTarget." + it.to_int();
	string salesKey = "_smm.daily.crimboMakeSales." + it.to_int();
	string madeSalesKey = "_smm.daily.crimboMadeSales." + it.to_int();
	int madeToday = max(0, smmDGet(madeKey).to_int());
	int madeSales = min(madeToday, max(0, smmDGet(madeSalesKey).to_int()));
	// the sales share is the cap less spare copies already waiting (in the shop or inventory)
	int waiting = shop_amount(it) + max(0, min(item_amount(it), smmMuseumSpareCopies(it)));
	// under crimboArbitrage the share is capped at 3.3's daily volume / 4 (fixed with the day's target)
	int base = smmDCSArbitrageSalesFrom(smmDCCap(it, true), smmDCMarket(it).weekDailyVolume.to_int(), gemCount, smmDCArbitrageOn());
	// with no Museum ranking yet nothing is spare to list, so make only the Museum's copies
	boolean canList = !smmMuseumEnabled() || !is_displayable(it) || smmMuseumGoal(it).known;
	int sales = canList ? max(0, base - waiting) : 0;
	if (smmDGet(targetKey) == "") {
		smmDSet(salesKey, sales.to_string());
		smmDSet(targetKey, (max(0, smmDCMuseumGap(it)) + sales + madeToday).to_string());
	}
	// crimboArbitrage off: the day's fixed target less those made, as before PR-B2
	if (!smmDCArbitrageOn()) return smmDCMakeToday(smmDGet(targetKey).to_int(), 0, madeToday);
	// on: waiting includes unsold sale copies already made today (not Museum copies),
	// so separate pre-existing stock (waiting - madeSales) before subtracting madeSales once
	int preWaiting = max(0, waiting - madeSales);
	int salesCapNow = canList ? max(0, base - preWaiting) : 0;
	int allowance = min(max(0, smmDGet(salesKey).to_int()), salesCapNow);
	return smmDCSMakeWantFrom(smmDGet(targetKey).to_int(), allowance, madeToday, madeSales, smmDCMuseumGap(it));
}

// Read-only preview of smmDCMakeWant (E4-N3): never writes daily target/sales prefs.
int smmDCMakeWantPreview(item it, string madeKey, int gemCount) {
	string targetKey = "_smm.daily.crimboMakeTarget." + it.to_int();
	string salesKey = "_smm.daily.crimboMakeSales." + it.to_int();
	string madeSalesKey = "_smm.daily.crimboMadeSales." + it.to_int();
	int madeToday = max(0, smmDGet(madeKey).to_int());
	int madeSales = min(madeToday, max(0, smmDGet(madeSalesKey).to_int()));
	int waiting = shop_amount(it) + max(0, min(item_amount(it), smmMuseumSpareCopies(it)));
	int base = smmDCSArbitrageSalesFrom(smmDCCap(it, true), smmDCMarket(it).weekDailyVolume.to_int(), gemCount, smmDCArbitrageOn());
	boolean canList = !smmMuseumEnabled() || !is_displayable(it) || smmMuseumGoal(it).known;
	int sales = canList ? max(0, base - waiting) : 0;
	int target = smmDGet(targetKey) != "" ? smmDGet(targetKey).to_int() : (max(0, smmDCMuseumGap(it)) + sales + madeToday);
	int savedSales = smmDGet(targetKey) != "" ? max(0, smmDGet(salesKey).to_int()) : sales;
	if (!smmDCArbitrageOn()) return smmDCMakeToday(target, 0, madeToday);
	int preWaiting = max(0, waiting - madeSales);
	int salesCapNow = canList ? max(0, base - preWaiting) : 0;
	int allowance = min(savedSales, salesCapNow);
	return smmDCSMakeWantFrom(target, allowance, madeToday, madeSales, smmDCMuseumGap(it));
}

string kSmmDCShopEarlyKey = "_smm.daily.crimboShopEarly";
string kSmmDCShopKey = "_smm.daily.crimboShop";

// #390 P(e) part (a) for a gem now, as crimbo.store and crimbo.shop see it:
// the lowest of Pricegun's daily average, the mall price and today's ask,
// less the own-stock haircut.
float smmDCGemAskANow(item gem) {
	if (gem == $item[none] || !gem.tradeable) return 0.0;
	SmmDCMarket m = smmDCMarket(gem);
	int inShop = shop_amount(gem);
	int sales = smmDCSOwnSalesFrom(smmDCSParseGemShopFrom(smmDGet(kSmmDCSGemShopKey)), gem.to_int());
	float haircut = smmDCSGemHaircutFrom(inShop + smmDCSpareGemsAboveReserve(gem), sales,
		max(0, smmDSettingInt("crimboGemHaircutPerDay")) / 100.0, kSmmDCSGemHaircutCap);
	return smmDCSGemAskFrom(m.lastDay > 0 ? m.lastDay : m.overall, mall_price(gem),
		inShop > 0 ? shop_price(gem).to_float() : smmDCListPrice(m, 0).to_float(), haircut);
}

// #390 P(e) part (b) for a gem now, as ordered capacity segments new gems
// fill (segCap/segVal 0, 1, ...): first the rubies tomorrow's vapor still
// lacks (value 0: at the ask), then each approved sink's whole outstanding
// reserve in listed order, as held gems are allocated: the part its copies
// can use at its value, the rest (and an ineligible sink's) at 0.
// A sink counts only if today's yield fills it, and everything ahead of it,
// before the deadline. None approved, or the event over: no segment.
void smmDCSinkSegsForNow(item gem, float yieldPerDay, int museumAhead, int [int] segCap, float [int] segVal) {
	if (gem == $item[none] || smmDSetting("crimboApprovedSinks") == "" || smmDCReservesReleased()) return;
	int daysLeft = max(0, smmDCSDaysBetweenFrom(smmGameDate(), smmDSetting("crimboEventEnd")));
	int ahead = max(0, museumAhead); // the Museum's missing copies fill first
	if (gem.name == "Hell ruby" && smmDCHoldVaporRubies()) {
		int outstanding = max(0, kSmmDCRubiesPerVapor - smmDCVaporHoldNow(gem));
		if (outstanding > 0) {
			segCap[count(segCap)] = outstanding;
			segVal[count(segVal)] = 0.0;
			ahead += outstanding;
		}
	}
	SmmDCSSink [int] sinks = smmDCApprovedSinksFor(gem);
	int [int] heldBy = smmDCSinkHeldNow(gem, sinks);
	foreach i, s in sinks {
		item it = smmDCItem(s.item);
		float weekVol = it == $item[none] ? 0.0 : smmDCMarket(it).weekDailyVolume;
		int copies = it == $item[none] ? 0 : (s.completion ? max(0, 1 - available_amount(it) - display_amount(it)) : smmDCSResaleCopiesFrom(weekVol, daysLeft, s.gemCost));
		int outstanding = max(0, s.reserveTarget - heldBy[i]);
		if (outstanding <= 0) continue;
		int cap = smmDCSSinkCapacityFrom(s.reserveTarget, heldBy[i], s.gemCost, copies);
		float v = 0.0;
		if (cap > 0 && it != $item[none] && smmDCSSinkEligibleFrom(s.completion, weekVol))
			v = smmDCSSinkGemValueFrom(smmDCValue(it), s.gemCost) * smmDCSSinkFactorFrom(ahead + cap, yieldPerDay, daysLeft, kSmmDCSSinkDayDiscount);
		ahead += smmDCSSinkSegAddFrom(segCap, segVal, outstanding, cap, v); // the whole reserve fills ahead of later sinks
	}
}

// #390 3.3: an item made from gemCount gems pays at P(e) with the 15% margin
// (its realisable ask: the list price at no less than 90% of the market). P(e)
// of the batch: the gems the approved sinks would lose, at their value, then (a).
float smmDCGemSpendValueNow(item gem, int gemCount) {
	if (gemCount <= 0) return 0.0;
	float ask = smmDCGemAskANow(gem);
	if (smmDSetting("crimboApprovedSinks") == "" || smmDCReservesReleased()) return ask;
	SmmDCSSink [int] sinks = smmDCApprovedSinksFor(gem);
	int daysLeft = max(0, smmDCSDaysBetweenFrom(smmGameDate(), smmDSetting("crimboEventEnd")));
	int [int] targets;
	int [int] usableCaps;
	float [int] vals;
	foreach i, s in sinks {
		targets[i] = s.reserveTarget;
		item it = smmDCItem(s.item);
		float weekVol = it == $item[none] ? 0.0 : smmDCMarket(it).weekDailyVolume;
		int copies = it == $item[none] ? 0 : (s.completion ? max(0, 1 - available_amount(it) - display_amount(it)) : smmDCSResaleCopiesFrom(weekVol, daysLeft, s.gemCost));
		usableCaps[i] = min(s.reserveTarget, max(0, s.gemCost) * max(0, copies));
		boolean live = it != $item[none] && copies > 0 && smmDCSSinkEligibleFrom(s.completion, weekVol);
		vals[i] = live ? smmDCSSinkGemValueFrom(smmDCValue(it), s.gemCost) : 0.0;
	}
	return smmDCSSpendValueFrom(smmDCSpareGemsAboveReserve(gem), smmDCVaporHoldNow(gem), targets, usableCaps, vals, gemCount, ask);
}
boolean smmDCArbitrageAtShadowOk(item it, item gem, int gemCount) {
	int itemMall = mall_price(it);
	if (itemMall <= 0) return false;
	int itemAsk = min(itemMall, smmMarketAsk(smmDCListPrice(smmDCMarket(it), 0), itemMall));
	return smmDCSArbitrageOkFrom(itemAsk.to_float(), gemCount, smmDCGemSpendValueNow(gem, gemCount), kSmmDCSMallFee, 0.15);
}

string smmDCShopReady() {
	if (!smmDSettingBool("crimboShop")) return "smm.daily.crimboShop is false";
	coinmaster store = "A Demonic Store".to_coinmaster();
	if (store == $coinmaster[none] || smmDCItem("Hell ruby") == $item[none]) return "this KoLmafia does not know A Demonic Store (update it)";
	if (!is_accessible(store)) return "A Demonic Store is not open: " + inaccessible_reason(store);
	return "";
}
boolean smmDCShopEarlyDone() { return smmDGet(kSmmDCShopEarlyKey) == smmDEpoch(); }
boolean smmDCShopDone() { return smmDGet(kSmmDCShopKey) == smmDEpoch(); }

// Phase 2 early utility pass (nobuy, owned spare gems only): acquire verified
// immediate-use gear (familiar shackle only once its downside is verified safe).
void smmDCShopEarly() {
	string task = "crimbo.shop.early";
	coinmaster store = "A Demonic Store".to_coinmaster();
	item shackle = smmDCItem("familiar shackle");
	item diamond = smmDCItem("Hell diamond");
	if (smmDSettingBool("crimboFamiliarShackleSafe") && shackle != $item[none] && diamond != $item[none]
			&& available_amount(shackle) + display_amount(shackle) == 0 && sells_item(store, shackle)
			&& smmDCSpareGemsAboveReserve(diamond) >= 100
			&& smmDCCraftBeatsMall(100, max(smmDCValue(diamond), mall_price(diamond).to_float()), mall_price(shackle))) {
		int before = item_amount(shackle);
		if (buy(store, 1, shackle) && item_amount(shackle) > before)
			smmDLog(task, "NOTE", "crafted familiar shackle from 100 spare Hell diamonds");
	}
	smmDSet(kSmmDCShopEarlyKey, smmDEpoch());
}

// One spare gem in inventory (above crimboGemReserve), from the mall at the
// price cap when none is spare and the item is worth more. False when none.
// mallGems false (the pass after the labyrinth, plan v5 1.12 d): owned spare gems only.
boolean smmDCSpareGem(item gem, float worth, string why, boolean mallGems) {
	if (gem == $item[none] || smmPXGemPendingBlocksItem(smmDGet(kSmmPXGemPendingKey), gem.name)) return false;
	if (smmDCGemsForMarket(gem) > 0) {
		float value = smmDCValue(gem);
		return value > 0 && value < worth; // an unpriced gem is not spent
	}
	if (!mallGems || !smmSpendStarted()) return false;
	// a bought gem must come out spare, not fill the Museum's reserve
	if (smmMuseumEnabled() && is_displayable(gem)
			&& (!smmMuseumGoal(gem).known || smmMuseumOwnedCopies(gem) + 1 <= smmMuseumReservedCopies(gem, false)))
		return false;
	float average = smmSpendAveragePrice(gem);
	if (average <= 0 || smmPriceCap(average) >= worth) return false;
	return smmSpendGuardedBuy(1, gem, 0, why) > 0 && smmMuseumSpareCopies(gem) > 0;
}
boolean smmDCSpareGem(item gem, float worth, string why) { return smmDCSpareGem(gem, worth, why, true); }

// 3.2's conversion: the 1-, 10- and 100-gem rows. crimbo.shop.close runs it
// once a day at the close; crimbo.store.lab (plan v5 1.12 d, #524) runs it
// after the labyrinth from owned spare gems only (mallGems false). The day's
// make target is fixed at its first computation and every made copy is
// counted, so the second pass makes only what the day's cap still allows.
// When onlyGem is non-empty (e.g. "Hell diamond" during gem-pickaxe act mode),
// only rows paid in that gem are processed.
void smmDCShopRows(string task, boolean mallGems, string onlyGem) {
	coinmaster store = "A Demonic Store".to_coinmaster();
	string [string] rows = smmDCOneGemRows();
	foreach name, gemName in rows {
		if (onlyGem != "" && gemName != onlyGem) continue;
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue; // not on sale today
		string madeKey = "_smm.daily.crimboMade." + it.to_int();
		string madeSalesKey = "_smm.daily.crimboMadeSales." + it.to_int();
		float worth = smmDCValue(it);
		int want = smmDCMakeWant(it, madeKey, 1);
		int made = 0;
		int oldShare = smmDCOldSalesShareFrom(smmDCCap(it, true), shop_amount(it) + max(0, min(item_amount(it), smmMuseumSpareCopies(it))),
			smmDGet(madeSalesKey).to_int());
		while (made < want) {
			boolean forSale = smmDCMuseumGap(it) <= 0;
			if (smmDCArbitrageOn() && forSale && !smmDCArbitrageAtShadowOk(it, gem, 1)) break; // 3.3 at P(e)
			// plan v5 3.2: a sale copy beyond the old limit of 3 uses a spare gem (none is bought) and passes the 10-gem rows' margin test
			if (forSale && smmDGet(madeSalesKey).to_int() >= oldShare && (smmDCGemsForMarket(gem) <= 0
					|| !smmDCArbitrageOk(worth, mall_price(it), 1, smmDCValue(gem), mall_price(gem)))) break;
			if (!smmDCSpareGem(gem, worth, name + " at A Demonic Store", mallGems)) break;
			int before = item_amount(it);
			if (!buy(store, 1, it) || item_amount(it) <= before) {
				smmDLog(task, "NOTE", "A Demonic Store did not sell " + name + " (not on sale today?)");
				break;
			}
			made += 1;
			smmDSet(madeKey, (smmDGet(madeKey).to_int() + 1).to_string());
			if (forSale) smmDSet(madeSalesKey, (smmDGet(madeSalesKey).to_int() + 1).to_string());
		}
		if (made > 0) smmDLog(task, "NOTE", "made " + made + " " + name + " (worth " + worth.to_int() + " each) from " + gemName);
	}
	// 10-gem rows (including chicken vapor): 10 spare gems above reserve with
	// 15% live-quoted arbitrage margin (or Museum gap when craft beats mall).
	foreach name, gemName in smmDCTenGemRows() {
		if (onlyGem != "" && gemName != onlyGem) continue;
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		string madeKey = "_smm.daily.crimboMade." + it.to_int();
		string madeSalesKey = "_smm.daily.crimboMadeSales." + it.to_int();
		int want = smmDCMakeWant(it, madeKey, 10);
		int made = 0;
		while (made < want && smmDCGemsForMarket(gem) >= 10
				&& (smmDCMuseumGap(it) > 0 && smmDCCraftBeatsMall(10, max(smmDCValue(gem), mall_price(gem).to_float()), mall_price(it))
					|| (smmDCListPrice(smmDCMarket(it), 0) > 0
						&& (smmDCArbitrageOn() ? smmDCArbitrageAtShadowOk(it, gem, 10)
							: smmDCArbitrageOk(smmDCValue(it), mall_price(it), 10, smmDCValue(gem), mall_price(gem)))))) {
			boolean forSale = smmDCMuseumGap(it) <= 0;
			if (forSale && smmDCDecemberSaleBlockedNow(name)) { // plan v5 3.6: December-only consumables are not made for sale after Dec 30
				smmDLog(task, "NOTE", "made no " + name + " for sale: it is December-only and the last game day to make it for sale was " + kSmmDCCDecemberLast);
				break;
			}
			if (forSale && name == "chicken vapor" && smmDCCloseKeepNow(name) > 0) { // D3: the vapor stock is bought, never made from gems; one made for sale would be kept
				smmDLog(task, "NOTE", "made no chicken vapor for sale: from the close's first day the D3 vapor stock keeps it out of the store");
				break;
			}
			int before = item_amount(it);
			if (!buy(store, 1, it) || item_amount(it) <= before) break;
			made += 1;
			smmDSet(madeKey, (smmDGet(madeKey).to_int() + 1).to_string());
			if (forSale) smmDSet(madeSalesKey, (smmDGet(madeSalesKey).to_int() + 1).to_string());
		}
		if (made > 0) smmDLog(task, "NOTE", "made " + made + " " + name + " from 10 " + gemName);
	}
	// Day 3 100-gem offhands: Museum gap first (argmin craft vs mall), then at
	// most 1 unsold arbitrage copy (shop + spare inventory) using owned spare
	// gems only with 15% live-quoted margin.
	foreach name, gemName in smmDCHundredGemRows() {
		if (onlyGem != "" && gemName != onlyGem) continue;
		if (name == "familiar shackle" && !smmDSettingBool("crimboFamiliarShackleSafe")) continue;
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		float gemVal = smmDCValue(gem);
		float gemCost = max(gemVal, mall_price(gem).to_float());
		int itemMall = mall_price(it);
		if (smmDCMuseumGap(it) > 0 && smmDCGemsForMarket(gem) >= 100 && smmDCCraftBeatsMall(100, gemCost, itemMall)) {
			int before = item_amount(it);
			if (buy(store, 1, it) && item_amount(it) > before)
				smmDLog(task, "NOTE", "made 1 " + name + " for Museum from 100 spare " + gemName);
		}
		string madeArbKey = "_smm.daily.crimboMadeArb." + it.to_int();
		int madeArb = max(0, smmDGet(madeArbKey).to_int());
		int arbCap = smmDCArbitrageOn() ? smmDCSArbitrageCapFrom(smmDCMarket(it).weekDailyVolume.to_int(), 100) : 1;
		int unsold = shop_amount(it) + max(0, min(item_amount(it), smmMuseumSpareCopies(it)));
		if (unsold < 1 && (!smmDCArbitrageOn() || madeArb < arbCap) && smmDCGemsForMarket(gem) >= 100
				&& smmDCListPrice(smmDCMarket(it), 0) > 0
				&& (smmDCArbitrageOn() ? smmDCArbitrageAtShadowOk(it, gem, 100)
					: smmDCArbitrageOk(smmDCValue(it), itemMall, 100, gemVal, mall_price(gem)))) {
			int before = item_amount(it);
			if (buy(store, 1, it) && item_amount(it) > before) {
				smmDSet(madeArbKey, (madeArb + 1).to_string());
				smmDLog(task, "NOTE", "made 1 " + name + " for arbitrage from 100 spare " + gemName);
			}
		}
	}
}
void smmDCShopRows(string task, boolean mallGems) {
	smmDCShopRows(task, mallGems, "");
}

// Bounded resale cap for a 1-gem row:
// - when crimboArbitrage is on, requires shadowOk (P(e) 15% gate) for all resale copies;
// - when crimboArbitrage is off, copies up to oldShare (legacy <= 3) need only worth > gemVal,
//   while copies beyond oldShare require arbOk (15% live-quoted margin, plan v5 3.2).
int smmDCOneGemResaleCapFrom(int wantResale, int madeSales, int oldShare, boolean arbitrageOn, boolean shadowOk, boolean arbOk) {
	int cap = max(0, wantResale);
	if (cap <= 0) return 0;
	if (arbitrageOn) return shadowOk ? cap : 0;
	int legacyLeft = max(0, max(0, oldShare) - max(0, madeSales));
	return arbOk ? cap : min(cap, legacyLeft);
}

void smmDCShopMuseumRows(string task, boolean mallGems) {
	coinmaster store = "A Demonic Store".to_coinmaster();
	string pending = smmDGet(kSmmPXGemPendingKey);
	foreach name, gemName in smmDCOneGemRows() {
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		if (smmPXGemPendingBlocksItem(pending, name) || smmPXGemPendingBlocksItem(pending, gemName)) continue;
		string madeKey = "_smm.daily.crimboMade." + it.to_int();
		float worth = smmDCValue(it);
		int want = min(smmDCMakeWant(it, madeKey, 1), max(0, smmDCMuseumGap(it)));
		int made = 0;
		while (made < want && smmDCMuseumGap(it) > 0) {
			if (!smmDCSpareGem(gem, worth, name + " at A Demonic Store", mallGems)) break;
			int before = item_amount(it);
			if (!buy(store, 1, it) || item_amount(it) <= before) {
				smmDLog(task, "NOTE", "A Demonic Store did not sell " + name + " (not on sale today?)");
				break;
			}
			made += 1;
			smmDSet(madeKey, (smmDGet(madeKey).to_int() + 1).to_string());
		}
		if (made > 0) smmDLog(task, "NOTE", "made " + made + " " + name + " (worth " + worth.to_int() + " each) from " + gemName);
	}
	foreach name, gemName in smmDCTenGemRows() {
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		if (smmPXGemPendingBlocksItem(pending, name) || smmPXGemPendingBlocksItem(pending, gemName)) continue;
		string madeKey = "_smm.daily.crimboMade." + it.to_int();
		int want = min(smmDCMakeWant(it, madeKey, 10), max(0, smmDCMuseumGap(it)));
		int made = 0;
		while (made < want && smmDCMuseumGap(it) > 0 && smmDCGemsForMarket(gem) >= 10
				&& smmDCCraftBeatsMall(10, max(smmDCValue(gem), mall_price(gem).to_float()), mall_price(it))) {
			int before = item_amount(it);
			if (!buy(store, 1, it) || item_amount(it) <= before) break;
			made += 1;
			smmDSet(madeKey, (smmDGet(madeKey).to_int() + 1).to_string());
		}
		if (made > 0) smmDLog(task, "NOTE", "made " + made + " " + name + " from 10 " + gemName);
	}
	foreach name, gemName in smmDCHundredGemRows() {
		if (name == "familiar shackle" && !smmDSettingBool("crimboFamiliarShackleSafe")) continue;
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		if (smmPXGemPendingBlocksItem(pending, name) || smmPXGemPendingBlocksItem(pending, gemName)) continue;
		float gemVal = smmDCValue(gem);
		float gemCost = max(gemVal, mall_price(gem).to_float());
		int itemMall = mall_price(it);
		if (smmDCMuseumGap(it) > 0 && smmDCGemsForMarket(gem) >= 100 && smmDCCraftBeatsMall(100, gemCost, itemMall)) {
			int before = item_amount(it);
			if (buy(store, 1, it) && item_amount(it) > before)
				smmDLog(task, "NOTE", "made 1 " + name + " for Museum from 100 spare " + gemName);
		}
	}
}

void smmDCShopResaleRows(string task, int [string] rowCopies) {
	coinmaster store = "A Demonic Store".to_coinmaster();
	string pending = smmDGet(kSmmPXGemPendingKey);
	foreach name, gemName in smmDCOneGemRows() {
		int cap = rowCopies contains name ? max(0, rowCopies[name]) : 0;
		if (cap <= 0) continue;
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		if (smmPXGemPendingBlocksItem(pending, name) || smmPXGemPendingBlocksItem(pending, gemName)) continue;
		string madeKey = "_smm.daily.crimboMade." + it.to_int();
		string madeSalesKey = "_smm.daily.crimboMadeSales." + it.to_int();
		float worth = smmDCValue(it);
		int want = min(cap, smmDCMakeWant(it, madeKey, 1));
		int oldShare = smmDCOldSalesShareFrom(smmDCCap(it, true), shop_amount(it) + max(0, min(item_amount(it), smmMuseumSpareCopies(it))),
			smmDGet(madeSalesKey).to_int());
		int made = 0;
		while (made < want && smmDCGemsForMarket(gem) >= 1) {
			float gemVal = smmDCValue(gem);
			if (gemVal <= 0.0 || gemVal >= worth) break;
			if (smmDCArbitrageOn() && !smmDCArbitrageAtShadowOk(it, gem, 1)) break;
			if (!smmDCArbitrageOn() && smmDGet(madeSalesKey).to_int() >= oldShare
					&& !smmDCArbitrageOk(worth, mall_price(it), 1, gemVal, mall_price(gem))) break;
			int before = item_amount(it);
			if (!buy(store, 1, it) || item_amount(it) <= before) {
				smmDLog(task, "NOTE", "A Demonic Store did not sell " + name + " (not on sale today?)");
				break;
			}
			made += 1;
			smmDSet(madeKey, (smmDGet(madeKey).to_int() + 1).to_string());
			smmDSet(madeSalesKey, (smmDGet(madeSalesKey).to_int() + 1).to_string());
		}
		if (made > 0) smmDLog(task, "NOTE", "made " + made + " " + name + " (worth " + worth.to_int() + " each) from " + gemName);
	}
	foreach name, gemName in smmDCTenGemRows() {
		int cap = rowCopies contains name ? max(0, rowCopies[name]) : 0;
		if (cap <= 0) continue;
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		if (smmPXGemPendingBlocksItem(pending, name) || smmPXGemPendingBlocksItem(pending, gemName)) continue;
		if (smmDCDecemberSaleBlockedNow(name)) continue;
		if (name == "chicken vapor" && smmDCCloseKeepNow(name) > 0) continue;
		string madeKey = "_smm.daily.crimboMade." + it.to_int();
		string madeSalesKey = "_smm.daily.crimboMadeSales." + it.to_int();
		int want = min(cap, smmDCMakeWant(it, madeKey, 10));
		int made = 0;
		while (made < want && smmDCGemsForMarket(gem) >= 10) {
			int before = item_amount(it);
			if (!buy(store, 1, it) || item_amount(it) <= before) break;
			made += 1;
			smmDSet(madeKey, (smmDGet(madeKey).to_int() + 1).to_string());
			smmDSet(madeSalesKey, (smmDGet(madeSalesKey).to_int() + 1).to_string());
		}
		if (made > 0) smmDLog(task, "NOTE", "made " + made + " " + name + " from 10 " + gemName);
	}
	foreach name, gemName in smmDCHundredGemRows() {
		int cap = rowCopies contains name ? max(0, rowCopies[name]) : 0;
		if (cap <= 0 || (name == "familiar shackle" && !smmDSettingBool("crimboFamiliarShackleSafe"))) continue;
		item it = smmDCItem(name);
		item gem = smmDCItem(gemName);
		if (it == $item[none] || gem == $item[none] || !sells_item(store, it)) continue;
		if (smmPXGemPendingBlocksItem(pending, name) || smmPXGemPendingBlocksItem(pending, gemName)) continue;
		string madeArbKey = "_smm.daily.crimboMadeArb." + it.to_int();
		int madeArb = max(0, smmDGet(madeArbKey).to_int());
		int unsold = shop_amount(it) + max(0, min(item_amount(it), smmMuseumSpareCopies(it)));
		if (unsold < 1 && smmDCGemsForMarket(gem) >= 100) {
			int before = item_amount(it);
			if (buy(store, 1, it) && item_amount(it) > before) {
				smmDSet(madeArbKey, (madeArb + 1).to_string());
				smmDLog(task, "NOTE", "made 1 " + name + " for arbitrage from 100 spare " + gemName);
			}
		}
	}
}

void smmDCShop() {
	smmDCShopRows("crimbo.shop.close", true);
	smmDSet(kSmmDCShopKey, smmDEpoch());
}

// ---------------------------------------------------------------------------
// crimbo.store

string kSmmDCStoreKey = "_smm.daily.crimboStore";

string smmDCStoreReady() {
	if (!smmDSettingBool("crimboStore")) return "smm.daily.crimboStore is false";
	if (smmDCItem("Hell ruby") == $item[none]) return "this KoLmafia does not know the Crimbo 2026 items (update it)";
	return "";
}

// Copies to list today: spare ones in inventory, up to the day's cap, and
// never so many that the shop holds more than a day's sales (unsold copies
// carry over).
int smmDCListToday(int spareInInventory, int cap, int listedToday, int inShop) {
	return max(0, min(min(spareInInventory, cap - max(0, listedToday)), cap - max(0, inShop)));
}

// A sanity check on Pricegun's numbers against KoLmafia's own mall price: a
// price (or a first listing floor) under half the current lowest mall listing
// comes from a burst of mall-minimum sales, not the market (issue #362).
// "" when the price may be used; with no mall price known, nothing is listed.
string smmDCPriceBlock(int price, int mallPrice) {
	if (mallPrice <= 0) return "no mall price";
	if (price * 2 < mallPrice) return price + " is under half the mall price of " + mallPrice;
	return "";
}

boolean [string] smmDCManagedShopSet() {
	boolean [string] ids;
	foreach i, id in split_string(smmDSetting("crimboManagedShop"), "\\|")
		if (id != "") ids[id] = true;
	return ids;
}
void smmDCSetManagedShop(item it, boolean managed) {
	string key = it.to_int().to_string();
	boolean [string] ids = smmDCManagedShopSet();
	if (managed) ids[key] = true;
	else if (ids contains key) remove ids[key];
	buffer out;
	foreach id in ids {
		if (length(out) > 0) out.append("|");
		out.append(id);
	}
	smmDSet("smm.daily.crimboManagedShop", out.to_string());
}

// Positive evidence from main.php that the Kingdom map rendered (not empty,
// truncated, logged-out, error, combat or choice HTML) with no crimbo26 link.
boolean smmDCMainPageNoCrimboFrom(string mainPage) {
	if (mainPage == "") return false;
	string low = mainPage.to_lower_case();
	if (!low.contains_text("</html>")) return false;
	if (!low.contains_text("whichplace=town") || !low.contains_text("whichplace=mountains")) return false;
	return !low.contains_text("crimbo26");
}

// Pure decision for detecting Crimbo Island / A Demonic Store removal (#809):
// requires logged-in state, active closing phase (phase.closeOn), storeClosed
// not yet recorded, known coinmaster currently inaccessible (!storeAccessible),
// verified main.php map with no crimbo26 link, and no crimbo26_* island actions.
boolean smmDCIslandRemovedFrom(boolean loggedIn, boolean closeOn, string storeClosed, boolean storeKnown, boolean storeAccessible, string mainPage, int islandActionCount) {
	if (!loggedIn || !closeOn || storeClosed != "") return false;
	if (!storeKnown || storeAccessible) return false;
	if (islandActionCount > 0) return false;
	return smmDCMainPageNoCrimboFrom(mainPage);
}

// #390 3.5 / #809: the first day A Demonic Store is open but sells none of the
// Crimbo items, or (during the closing phase) neither the island nor A Demonic
// Store is accessible, the event is over (smm.crimbo.storeClosed). Bookkeeping.
void smmDCNoteStoreClosedNow() {
	if (smmDGet(kSmmDCStoreClosedKey) != "") return;
	coinmaster store = "A Demonic Store".to_coinmaster();
	if (store == $coinmaster[none]) return;
	if (!is_accessible(store)) {
		if (my_id().to_int() < 1 || !smmDCCPhaseNow().closeOn) return;
		string mainPage = visit_url("main.php");
		if (!smmDCMainPageNoCrimboFrom(mainPage)) return;
		string islandPage = visit_url("place.php?whichplace=crimbo26");
		if (!smmDCIslandRemovedFrom(true, true, "", true, false, mainPage, count(smmDCCIslandActionsFrom(islandPage)))) return;
		string today = smmDCCTodayNow();
		if (!smmDCSValidDateFrom(today)) today = smmGameDate();
		smmDSet(kSmmDCStoreClosedKey, today);
		string msg = "store closed: A Demonic Store is not accessible and main.php has no Crimbo Island link; the event is treated as over (3.5)";
		string eventEnd = smmDSetting("crimboEventEnd");
		if (smmDCSValidDateFrom(eventEnd) && smmDCSDayNumberFrom(today) < smmDCSDayNumberFrom(eventEnd)) {
			msg += " (warning: smm.daily.crimboEventEnd is still in the future: " + eventEnd + ")";
		}
		smmDLog("crimbo.store", "NOTE", msg);
		return;
	}
	boolean [string] names;
	foreach i, name in smmDCItemNames() names[name] = true;
	foreach name in smmDCOneGemRows() names[name] = true;
	foreach name in smmDCTenGemRows() names[name] = true;
	foreach name in smmDCHundredGemRows() names[name] = true;
	// KoLmafia's catalogue of the store is static data, so it is not evidence
	// either way: the store's live page decides
	int known = 0;
	foreach name in names if (smmDCItem(name) != $item[none]) known += 1;
	// positive evidence only: every gem row known to this KoLmafia, and none sold
	foreach name in smmDCOneGemRows() if (smmDCItem(name) == $item[none]) return;
	foreach name in smmDCTenGemRows() if (smmDCItem(name) == $item[none]) return;
	foreach name in smmDCHundredGemRows() if (smmDCItem(name) == $item[none]) return;
	if (known == 0 || smmDCItem("Hell ruby") == $item[none]) return;
	// and the store's own page read, listing no row: missing coinmaster data proves nothing
	if (!smmDCSStorePageEmptyFrom(visit_url("shop.php?whichshop=crimbo26"), "A Demonic Store", "crimbo26")) {
		return; // the store still lists rows (or its page proves nothing)
	}
	smmDSet(kSmmDCStoreClosedKey, smmGameDate());
	smmDLog("crimbo.store", "NOTE", "store closed: A Demonic Store sells none of the Crimbo items; the event is treated as over (3.5)");
}
// #390 3.5: each day, the gems held in reserve and their value at (a).
void smmDCReserveReportNow() {
	if (!smmDCStorePricingOn() || smmDGet("_smm.daily.crimboReserveReport") == smmDEpoch()) return;
	smmDSet("_smm.daily.crimboReserveReport", smmDEpoch());
	buffer out;
	float total = 0.0;
	foreach name in $strings[Hell ruby, Hell sapphire, Hell emerald, Hell hematite, Hell amethyst, Hell diamond] {
		item gem = smmDCItem(name);
		if (gem == $item[none]) continue;
		int held = smmDCVaporHoldNow(gem) + smmDCSinkReserveNow(gem);
		if (held <= 0) continue;
		float v = held * smmDCGemAskANow(gem);
		total += v;
		if (length(out) > 0) out.append(", ");
		out.append(gem.name + " " + held + " (" + round(v) + ")");
	}
	smmDLog("crimbo.store", "NOTE", "gem reserves: " + (length(out) > 0 ? out.to_string() : "none") + "; worth " + round(total) + " at (a)"
		+ (smmDCReservesReleased() ? "; the event is over or the close's final day has come, so approved reserves are released (D3's rows are bought, 3.6)"
			: "; reserves are released on " + (smmDCSValidDateFrom(smmDSetting("crimboEventEnd")) ? smmDCCEarlierFrom(smmDSetting("crimboEventEnd"), smmDCCPhaseNow().finalDay) : smmDCCPhaseNow().finalDay)));
}

// ---------------------------------------------------------------------------
// Plan v5 3.3 (#472): the gem ask from a mall search made at that store run.
// With smm.daily.crimboGemAskMall on, crimbo.store asks mall - 1 for the six
// Hell gems and reprices any lot of them to it. "Mall" is the lowest price
// tier of a fresh `searchmall` at which the cumulative quantity reaches the
// gem's depth, the own lot taken out; ASH mall_price() (a cached fifth-unit
// price) is never the ask. Off restores the ask of before (smmDCListPrice
// raised to 90% of KoLmafia's mall price) and the skip of lots the run did
// not make.

boolean smmDCGemAskSettings =
	smmDDeclare("crimboGemAskMall", "true", "plan v5 3.3: crimbo.store asks mall - 1 for the six Hell gems, the mall price read from a new searchmall at every store run (the 2,000-unit tier; 200 for the diamond), and reprices any gem lot priced under 1,000,000 to it; false restores the old ask and leaves lots the run did not make");

int kSmmDCGemParkedPrice = 1000000; // a gem lot at this price or more is parked on purpose and left
string kSmmDCGemAskKey = "_smm.daily.crimboGemAsk."; // + item id: time|ask|the line of crimbo.store's last search today

boolean smmDCGemAskMallOn() { return smmDSettingBool("crimboGemAskMall"); }
// What one ordinary buyer clears: 2,000 for the five pile gems, 200 for the diamond.
int smmDCGemAskDepth(item gem) {
	return (gem != $item[none] && gem == smmDCItem("Hell diamond")) ? 200 : 2000;
}
// What `searchmall` counts of the own lot: its stock, or its per-buyer limit
// when that is smaller.
int smmDCGemOwnQtyFrom(int shopAmount, int shopLimit) {
	return shopLimit > 0 ? min(max(0, shopAmount), shopLimit) : max(0, shopAmount);
}

record SmmDCGemAsk {
	int ask;          // the price to list and reprice at; 0: nothing is listed or repriced
	string block;     // why nothing, "" when there is an ask
	boolean parked;   // the lot is priced at 1,000,000 or more: left, and not in the alert
	int searched;     // the mall price read (the depth tier, own lot out); 0: the search gave none
	int depth;
	int tier200;      // the 200-unit and 2,000-unit tiers, both logged for all six gems
	int tier2000;
	float dayAverage; // Pricegun's last-day average (its all-history average without a daily bucket)
	int ownPrice;     // the own lot as the search counts it
	int ownQty;
	int lot;          // the rest is filled by the live read, for the journal line
	int cachedBefore; // historical_price before the search
	float cachedAge;  // historical_age before the search, in days
	int fifthAfter;   // historical_price after the search: the fifth-cheapest unit
};

// The ask as a pure function of the day average, the search's output, the
// depth and the own lot. Nothing is listed or repriced for a parked lot, when
// the tiers do not reach the depth, without a day average, or when mall - 1
// is under half the day average.
SmmDCGemAsk smmDCGemAskFrom(float dayAverage, string searchOutput, int depth, int ownPrice, int ownQty) {
	SmmDCGemAsk a;
	a.depth = depth;
	a.dayAverage = max(0.0, dayAverage);
	a.ownPrice = ownPrice;
	a.ownQty = max(0, ownQty);
	if (a.ownQty > 0 && ownPrice >= kSmmDCGemParkedPrice) {
		a.parked = true;
		a.block = "parked";
		return a;
	}
	SmmMallListing [int] tiers = smmSpendParseMallTiers(searchOutput);
	a.tier200 = smmSpendMallDepthPriceFrom(tiers, 200, ownPrice, a.ownQty);
	a.tier2000 = smmSpendMallDepthPriceFrom(tiers, 2000, ownPrice, a.ownQty);
	a.searched = smmSpendMallDepthPriceFrom(tiers, depth, ownPrice, a.ownQty);
	if (a.searched <= 0) {
		int returned = 0;
		foreach i, tier in tiers returned += tier.quantity;
		a.block = "no price from the search (" + returned + " units returned, own lot included; the depth is " + depth + ")";
	}
	else if (a.dayAverage <= 0) a.block = "no day average";
	else if ((a.searched - 1) * 2 < a.dayAverage) a.block = "mall - 1 (" + (a.searched - 1) + ") is under half the day average of " + round(a.dayAverage);
	else a.ask = a.searched - 1;
	return a;
}

// The ask of before 3.3, which smm.daily.crimboGemAskMall = false restores:
// the lower of the day average and the last-20 median, raised to 90% of
// KoLmafia's mall price; 0 when smmDCPriceBlock refuses it. (crimbo.store's
// loop makes these same three calls for every item that is not a gem under
// the gem ask.)
int smmDCRollingAskFrom(SmmDCMarket market, int mallPrice) {
	int price = smmDCListPrice(market, 0);
	return (price <= 0 || smmDCPriceBlock(price, mallPrice) != "") ? 0 : smmMarketAsk(price, mallPrice);
}
// A gem's store ask from every input, the setting included.
int smmDCGemStoreAskFrom(boolean askMall, SmmDCMarket market, int cachedMallPrice, string searchOutput, int depth, int ownPrice, int ownQty) {
	if (!askMall) return smmDCRollingAskFrom(market, cachedMallPrice);
	return smmDCGemAskFrom(market.lastDay > 0 ? market.lastDay : market.overall, searchOutput, depth, ownPrice, ownQty).ask;
}

// Whether crimbo.store works on the item's shop lot: one it listed itself
// (#370), or, under the gem ask, any lot of a gem (a parked lot gets no ask).
boolean smmDCStoreOwnLotFrom(boolean managedInShop, boolean gemAsk, int inShop) {
	return managedInShop || (gemAsk && inShop > 0);
}
// A gem lot is repriced when it is not at the ask; a lot already there is left.
boolean smmDCGemRepriceFrom(int ask, int inShop, int shopPrice) {
	return ask > 0 && inShop > 0 && shopPrice != ask;
}

string smmDCGemAskNum(int v) { return v > 0 ? v.to_string() : "none"; }
// The one journal line a gem a store run.
string smmDCGemAskLineFrom(string name, SmmDCGemAsk a) {
	buffer out;
	out.append("gem ask " + name + ": ask " + smmDCGemAskNum(a.ask) + ", searched " + smmDCGemAskNum(a.searched) + " (depth " + a.depth + ")");
	out.append(", 200-unit tier " + smmDCGemAskNum(a.tier200) + ", 2000-unit tier " + smmDCGemAskNum(a.tier2000));
	out.append(", cached " + smmDCGemAskNum(a.cachedBefore) + (a.cachedBefore > 0 ? " (" + (round(a.cachedAge * 100.0) / 100.0) + " days old)" : ""));
	out.append(", fifth unit after " + smmDCGemAskNum(a.fifthAfter) + ", day average " + (a.dayAverage > 0 ? round(a.dayAverage).to_string() : "none"));
	out.append(", lot " + a.lot + (a.lot > 0 ? " at " + a.ownPrice : "") + (a.lot > a.ownQty ? " (" + a.ownQty + " a buyer)" : ""));
	if (a.parked) out.append("; parked: priced at " + kSmmDCGemParkedPrice + " or more, so the lot is left and no search was made");
	else if (a.block != "") out.append("; nothing listed or repriced: " + a.block);
	return out.to_string();
}
// The store run's one alert, naming every gem it listed and repriced nothing
// for (a parked lot is not one); "" when there is none.
string smmDCGemAskAlertFrom(string [int] blocked) {
	if (count(blocked) == 0) return "";
	buffer out;
	foreach i, gem in blocked out.append((length(out) > 0 ? "; " : "") + gem);
	return "ALERT gem ask: nothing listed or repriced for " + out.to_string();
}

// One gem's ask now, from ONE new mall search (a game request; none for a
// parked lot). Reads KoLmafia's copy of the shop, so the caller calls
// refresh_shop() once before its first gem. The labyrinth's P(e) (a) reads
// the same function (#471).
SmmDCGemAsk smmDCGemAskSearchNow(item gem) {
	SmmDCMarket m = smmDCMarket(gem);
	int inShop = shop_amount(gem);
	int ownPrice = inShop > 0 ? shop_price(gem) : 0;
	int ownQty = smmDCGemOwnQtyFrom(inShop, inShop > 0 ? shop_limit(gem) : 0);
	int cachedBefore = historical_price(gem); // mall_price() would itself search with an empty cache
	float cachedAge = historical_age(gem);
	boolean parked = inShop > 0 && ownPrice >= kSmmDCGemParkedPrice;
	SmmDCGemAsk a = smmDCGemAskFrom(m.lastDay > 0 ? m.lastDay : m.overall, parked ? "" : smmSpendSearchMallOutput(gem),
		smmDCGemAskDepth(gem), ownPrice, ownQty);
	a.lot = inShop;
	a.cachedBefore = cachedBefore;
	a.cachedAge = cachedAge;
	a.fifthAfter = parked ? 0 : historical_price(gem); // no request: what the search just recorded (none for a parked lot)
	return a;
}

// The store run's read of all six gems: refresh_shop() once (KoLmafia loads
// the shop once a session and does not see sales to other players), then one
// search a gem, one journal line a gem and at most one alert.
SmmDCGemAsk [item] smmDCGemAsksNow(string task) {
	SmmDCGemAsk [item] asks;
	if (my_id().to_int() < 1) return asks; // logged out: no shop and no search
	if (!refresh_shop()) smmDLog(task, "NOTE", "gem ask: the shop did not refresh; own-lot sizes may be old (the own lot is never counted for more than its tier holds)");
	string [int] blocked;
	foreach name in $strings[Hell ruby, Hell sapphire, Hell emerald, Hell hematite, Hell amethyst, Hell diamond] {
		item gem = smmDCItem(name);
		if (gem == $item[none] || !gem.tradeable) continue;
		SmmDCGemAsk a = smmDCGemAskSearchNow(gem);
		asks[gem] = a;
		string text = smmDCGemAskLineFrom(name, a);
		SmmDLine line = smmDLog(task, "NOTE", text);
		smmDSet(kSmmDCGemAskKey + gem.to_int(), line.at + "|" + a.ask + "|" + text);
		if (a.block != "" && !a.parked) blocked[count(blocked)] = name + " (" + a.block + ")";
	}
	string alert = smmDCGemAskAlertFrom(blocked);
	if (alert != "") {
		smmDLog(task, "NOTE", alert);
		print("smmDaily " + alert, "red");
	}
	return asks;
}

// crimbo.store for one gem under the gem ask: the lot (the run's own or one
// made by hand) is repriced to the ask, and the night's spare gems are added
// at it. An ask of 0 (parked, or named in the alert) leaves everything.
void smmDCStoreGemNow(string task, item it, string name, int ask, int inShop) {
	smmDCNoteGemShop(it, inShop, inShop);
	if (ask <= 0) return;
	string listedKey = "_smm.daily.crimboListed." + it.to_int();
	int list = smmDCListToday(smmDCGemsForMarket(it), smmDCCap(it, false), smmDGet(listedKey).to_int(), inShop);
	if (smmDCGemRepriceFrom(ask, inShop, shop_price(it))) {
		if (reprice_shop(ask, it)) smmDLog(task, "NOTE", "repriced " + inShop + " " + name + " in shop to " + ask);
		else smmDLog(task, "NOTE", "could not reprice " + name + " in shop to " + ask);
	}
	if (list <= 0) return;
	if (!put_shop(ask, 0, list, it)) {
		smmDLog(task, "NOTE", "could not list " + list + " " + name + " at " + ask);
		return;
	}
	smmDCSetManagedShop(it, true);
	smmDSet(listedKey, (smmDGet(listedKey).to_int() + list).to_string());
	smmDCNoteGemShop(it, inShop, shop_amount(it));
	smmDLog(task, "NOTE", "listed " + list + " " + name + " at " + ask);
}

// Plan v5 2.3 (#471): the labyrinth closets every infernal chisel before a vein (a vein would use one
// up for 3 gems; it sells for far more), and crimbo.store sells one a store run. Report-only by default
// (plan 5.4): with smm.daily.crimboChiselSell false the run logs what it would list and lists nothing.
// The ask is the store's rolling market ask (smmDCRollingAskFrom); none, nothing is taken out.
boolean smmDCChiselSettings =
	smmDDeclare("crimboChiselSell", "false", "plan v5 2.3 (#471): true = crimbo.store takes one closeted infernal chisel out and lists it at the rolling market ask, once a game day; false = report-only: the run logs what it would list");
string kSmmDCChiselPlanKey = "_smm.daily.crimboChiselPlan";
string kSmmDCChiselListedKey = "_smm.daily.crimboChiselListed";
// What the store run does with the closeted chisels: "" (none closeted), "report", "list" or "skip: <why>".
string smmDCChiselActionFrom(boolean sellOn, int closeted, int ask, string block, boolean listedToday) {
	if (closeted <= 0) return "";
	if (listedToday) return "skip: one was listed today";
	if (ask <= 0) return "skip: no market ask" + (block != "" ? " (" + block + ")" : "");
	return sellOn ? "list" : "report";
}
void smmDCStoreChiselNow(string task) {
	item chisel = smmDCItem("infernal chisel");
	if (chisel == $item[none] || !chisel.tradeable) return;
	int closeted = closet_amount(chisel);
	boolean listedToday = smmDGet(kSmmDCChiselListedKey) == smmDEpoch();
	if (closeted <= 0) { if (!smmDReadOnly && !listedToday) smmDSet(kSmmDCChiselPlanKey, ""); return; } // keep today's listing note
	int ask = 0;
	string block = "";
	if (!listedToday) { // pre-review: no market lookups once today's chisel is listed
		SmmDCMarket m = smmDCMarket(chisel);
		int price = smmDCListPrice(m, 0);
		int mallPrice = mall_price(chisel);
		block = price > 0 ? smmDCPriceBlock(price, mallPrice) : "no market price";
		ask = smmDCRollingAskFrom(m, mallPrice);
	}
	boolean sellOn = smmDSettingBool("crimboChiselSell");
	string act = smmDCChiselActionFrom(sellOn, closeted, ask, block, listedToday);
	if (act == "list" && smmDReadOnly) act = "report"; // read-only never takes out or lists
	string head = "infernal chisel: " + closeted + " in the closet";
	string line;
	if (act == "report") line = head + "; would take one out and list it at " + ask + (sellOn ? " (read-only run)" : " (report-only: smm.daily.crimboChiselSell is false)");
	else if (act.starts_with("skip")) line = head + "; nothing listed: " + act.substring(6);
	else if (!take_closet(1, chisel)) line = head + "; could not take one out of the closet";
	else if (!put_shop(ask, 0, 1, chisel)) { line = head + "; could not list one at " + ask + " (it goes back to the closet before the next vein)"; }
	else { smmDSet(kSmmDCChiselListedKey, smmDEpoch()); line = "listed 1 infernal chisel at " + ask + " (" + (closeted - 1) + " left in the closet)"; }
	smmDLog(task, "NOTE", line);
	if (!smmDReadOnly) smmDSet(kSmmDCChiselPlanKey, line);
}

// Shared page redaction (password hashes / 32-hex tokens) for saved Crimbo HTML.
string smmDCRedactPage(string page, string sessionHash) {
	string out = page;
	if (length(sessionHash) >= 8) out = replace_string(out, sessionHash, "REDACTED").to_string();
	return replace_all(create_matcher("(?i)(?<![0-9a-f])[0-9a-f]{32}(?![0-9a-f])", out), "REDACTED");
}
string smmDCRedactPage(string page) { return smmDCRedactPage(page, smmDTestMode ? "" : my_hash()); }

// Copies the account holds for a D3 row: inventory, the closet and Hagnk's. A
// copy in the store is for sale, not held (its row says so).
int smmDCCHeld(item it) {
	return it == $item[none] ? 0 : item_amount(it) + closet_amount(it) + storage_amount(it);
}
// The tattoo is bought at most once: the run cannot see it unlocked, so the
// first game day one is held or bought is kept (smm.crimbo.closeTattooSeen).
void smmDCCNoteTattooNow() {
	item tattoo = smmDCItem("Hellish tattoo");
	if (tattoo != $item[none] && smmDGet(kSmmDCCTattooSeenKey) == "" && smmDCCHeld(tattoo) > 0) smmDSet(kSmmDCCTattooSeenKey, smmDCCTodayNow());
}

// Read the same held locations as the close list. No crafting, use or valuation.
void smmDCNoteShakerHeld(string task, int held) {
	string today = smmDCCTodayNow();
	string key = "_smm.daily.crimboShakerReported";
	if (held <= 0 || today == "" || smmDGet(key) == today) return;
	smmDLog(task, "NOTE", "infernal shaker held: " + held + " (manual use only, reported daily reward: 1 infernal jigsaw puzzle piece and 66 turns of Infernally Yours)");
	smmDSet(key, today);
}

record SmmDCStoreSnapshot {
	boolean ready;
	boolean shopRefreshed;
	int today;
	SmmDCGemAsk [item] gemAsks;
	int [item] gemYesterdayAvg;
	int pickaxeDayAvg;
	int pickaxePrevDayAvg;
	SmmPXTrend pickaxeTrend;
};

// Rolling gem ask used in SmmDCStoreSnapshot when crimboGemAskMall is false,
// matching smmDCStoreAs's non-gemAsk pricing policy without sending bulk mall searches.
SmmDCGemAsk smmDCStoreRollingGemAskFrom(int listPrice, int mallPrice, int inShop, int ownPrice) {
	SmmDCGemAsk a;
	a.lot = inShop;
	a.ownPrice = ownPrice;
	if (inShop > 0 && ownPrice >= kSmmDCGemParkedPrice) {
		a.parked = true;
		return a;
	}
	string block = listPrice > 0 ? smmDCPriceBlock(listPrice, mallPrice) : "no market price";
	if (block != "") {
		a.block = block;
		return a;
	}
	a.ask = smmMarketAsk(listPrice, mallPrice);
	return a;
}

SmmDCGemAsk smmDCStoreRollingGemAskNow(item gem) {
	SmmDCMarket m = smmDCMarket(gem);
	int listPrice = smmDCListPrice(m, 0);
	int mallPrice = smmDCMallPrice(gem);
	int inShop = shop_amount(gem);
	int ownPrice = inShop > 0 ? shop_price(gem) : 0;
	SmmDCGemAsk a = smmDCStoreRollingGemAskFrom(listPrice, mallPrice, inShop, ownPrice);
	if (a.ask > 0 && smmDCStorePricingOn()) {
		int ownSales = smmDCSOwnSalesFrom(smmDCSParseGemShopFrom(smmDGet(kSmmDCSGemShopKey)), gem.to_int());
		int ask = smmDCSStoreAskFrom(m.lastDay > 0 ? m.lastDay : m.overall, mallPrice, inShop, ownSales, a.ask);
		if (smmDCSStoreListOkFrom(ask, smmDCGemAskANow(gem))) a.ask = ask;
		else { a.ask = 0; a.block = "rolling ask under P(e)"; }
	}
	return a;
}

SmmDCStoreSnapshot smmDCStoreSnapshotNow(string task) {
	SmmDCStoreSnapshot snap;
	snap.ready = true;
	snap.today = smmGameDate().to_int();
	if (my_id().to_int() < 1) return snap;
	snap.shopRefreshed = refresh_shop();
	if (!snap.shopRefreshed) smmDLog(task, "NOTE", "gem ask: the shop did not refresh; own-lot sizes may be old (the own lot is never counted for more than its tier holds)");
	boolean gemAskOn = smmDCGemAskMallOn();
	int yday = smmPXPrevDay(snap.today);
	string [int] blocked;
	foreach name in $strings[Hell ruby, Hell sapphire, Hell emerald, Hell hematite, Hell amethyst, Hell diamond] {
		item gem = smmDCItem(name);
		if (gem == $item[none] || !gem.tradeable) continue;
		SmmDCGemAsk a = gemAskOn ? smmDCGemAskSearchNow(gem) : smmDCStoreRollingGemAskNow(gem);
		snap.gemAsks[gem] = a;
		snap.gemYesterdayAvg[gem] = smmPXDayAvgFrom(smmPricegunResponse(gem), yday);
		if (gemAskOn) {
			string text = smmDCGemAskLineFrom(name, a);
			SmmDLine line = smmDLog(task, "NOTE", text);
			smmDSet(kSmmDCGemAskKey + gem.to_int(), line.at + "|" + a.ask + "|" + text);
			if (a.block != "" && !a.parked) blocked[count(blocked)] = name + " (" + a.block + ")";
		}
	}
	if (gemAskOn) {
		string alert = smmDCGemAskAlertFrom(blocked);
		if (alert != "") {
			smmDLog(task, "NOTE", alert);
			print("smmDaily " + alert, "red");
		}
	}
	item pickaxe = smmDCItem("Crimbonium pickaxe");
	if (pickaxe != $item[none]) {
		snap.pickaxeTrend = smmPXTrendFrom(smmPricegunResponse(pickaxe), snap.today);
		snap.pickaxeDayAvg = snap.pickaxeTrend.yesterday;
		snap.pickaxePrevDayAvg = snap.pickaxeTrend.prevDay;
	}
	return snap;
}

// task: crimbo.store at the close, or crimbo.store.lab after the labyrinth
// (plan v5 1.12 d, #524). A second run the same day lists only what the day's
// caps still allow (_smm.daily.crimboListed.*), counts the gems sold between
// the two runs as accrued (#404) and takes no second chisel out.
void smmDCStoreAs(string task, SmmDCStoreSnapshot snap) {
	smmDCCNoteTattooNow();
	smmDCNoteShakerHeld(task, smmDCCHeld(smmDCItem("infernal shaker")));
	smmDCNoteStoreClosedNow();
	smmDCReserveReportNow();
	string pending = smmDGet(kSmmPXGemPendingKey);
	boolean sellPickaxe = smmDSettingBool("crimboSellPickaxe");
	boolean [string] handSold = smmDCHandSold(sellPickaxe);
	boolean [string] storeMade;
	string [string] grimoires = smmDCGrimoires();
	foreach row in smmDCOneGemRows() storeMade[row] = true;
	foreach row in smmDCTenGemRows() storeMade[row] = true;
	foreach row in smmDCHundredGemRows() storeMade[row] = true;
	boolean gemAskOn = smmDCGemAskMallOn();
	SmmDCGemAsk [item] gemAsks;
	if (gemAskOn) {
		if (snap.ready && count(snap.gemAsks) > 0) gemAsks = snap.gemAsks;
		else gemAsks = smmDCGemAsksNow(task); // plan v5 3.3: one new mall search a gem, before anything is priced
	}
	foreach i, name in smmDCItemNames() {
		if (smmSpendHeldKeepFrom(name)) continue; // D5 (#515): held for inventory, never cased, listed or repriced
		if (smmPXGemPendingBlocksItem(pending, name)) continue; // pending gem-pickaxe craft quarantine
		item it = smmDCItem(name);
		if (it == $item[none]) continue;
		int inShop = shop_amount(it);
		boolean managedInShop = inShop > 0 && (smmDCManagedShopSet() contains it.to_int().to_string());
		if (inShop <= 0 && (smmDCManagedShopSet() contains it.to_int().to_string())) smmDCSetManagedShop(it, false);
		boolean gemAsk = gemAskOn && smmDCIsGem(name);
		if (item_amount(it) == 0 && !smmDCStoreOwnLotFrom(managedInShop, gemAsk, inShop)) continue;
		if (item_amount(it) > 0) {
			// Cap unread Grimoire deposit so copy #1 always stays in inventory (#370).
			int maxDep = item_amount(it);
			if (grimoires contains name) {
				skill sk = smmDCSkill(grimoires[name]);
				maxDep = smmDCGrimoireMaxDeposit(name, sk != $skill[none] && have_skill(sk), item_amount(it));
			}
			int deposit = min(maxDep, smmMuseumDepositAmount(it));
			if (deposit > 0 && !smmMuseumDeposit(it, deposit)) smmDLog(task, "NOTE", "could not put " + deposit + " " + name + " in the Display Case");
		}
		if (handSold contains name || !it.tradeable) continue;
		if (name == "Crimbonium pickaxe" && smmPXLadderOwnsListing(smmDSetting("crimboPickaxeResale"), smmDGet(kSmmPXLotsKey))) continue; // the pickaxe ladder lists pickaxes (plan v5 3.1, #473)
		if (gemAsk) { // plan v5 3.3: the ask searched at this store run, for a hand-made lot too
			smmDCStoreGemNow(task, it, name, gemAsks[it].ask, inShop);
			continue;
		}
		if (inShop > 0 && !managedInShop) continue; // never mix with or reprice a manually parked shop listing (#370)
		string listedKey = "_smm.daily.crimboListed." + it.to_int();
		if (smmDCIsGem(name)) smmDCNoteGemShop(it, inShop, inShop);
		int spareInv = smmDCIsGem(name) ? smmDCGemsForMarket(it) : min(item_amount(it), smmMuseumSpareCopies(it));
		spareInv = max(0, spareInv - smmDCCloseKeepNow(name)); // plan v5 3.6, D3: the chicken vapor stock from the close's first day
		int list = smmDCListToday(spareInv, smmDCCap(it, storeMade contains name), smmDGet(listedKey).to_int(), inShop);
		if (list <= 0 && !managedInShop) continue;
		// Rolling market ask (no permanent Day-2 crimboListFloor that strands drops unsold, #370).
		int price = smmDCListPrice(smmDCMarket(it), 0);
		if (price <= 0) continue;
		int mallPrice = smmDCMallPrice(it);
		string block = smmDCPriceBlock(price, mallPrice);
		if (block != "") {
			smmDLog(task, "NOTE", "did not list/reprice " + name + " at " + price + ": " + block);
			continue;
		}
		price = smmMarketAsk(price, mallPrice); // never more than 10% under the market (#364)
		if (smmDCIsGem(name) && smmDCStorePricingOn()) { // #390 3.2: stock above the 3.4 reserves only, at P(e) or better
			SmmDCMarket gm = smmDCMarket(it);
			int ownSales = smmDCSOwnSalesFrom(smmDCSParseGemShopFrom(smmDGet(kSmmDCSGemShopKey)), it.to_int());
			int ask = smmDCSStoreAskFrom(gm.lastDay > 0 ? gm.lastDay : gm.overall, mallPrice, inShop, ownSales, price);
			float pe = smmDCGemAskANow(it);
			if (!smmDCSStoreListOkFrom(ask, pe)) {
				smmDLog(task, "NOTE", "kept " + name + " unlisted: ask " + ask + " under P(e) " + round(pe));
				continue;
			}
			if (ask != price) smmDLog(task, "NOTE", name + " ask " + ask + " (3.2: own shop " + inShop + ", own sales " + ownSales + "/day, mall " + mallPrice + ")");
			price = ask;
		}
		if (managedInShop && shop_price(it) != price) {
			if (reprice_shop(price, it)) smmDLog(task, "NOTE", "repriced " + inShop + " " + name + " in shop to " + price);
			else smmDLog(task, "NOTE", "could not reprice " + name + " in shop to " + price);
		}
		if (list <= 0) continue;
		if (!put_shop(price, 0, list, it)) {
			smmDLog(task, "NOTE", "could not list " + list + " " + name + " at " + price);
			continue;
		}
		smmDCSetManagedShop(it, true);
		smmDSet(listedKey, (smmDGet(listedKey).to_int() + list).to_string());
		if (smmDCIsGem(name)) smmDCNoteGemShop(it, inShop, shop_amount(it));
		smmDLog(task, "NOTE", "listed " + list + " " + name + " at " + price);
	}
	smmDCStoreChiselNow(task); // plan v5 2.3: report-only unless crimboChiselSell
	smmDSet(kSmmDCStoreKey, smmDEpoch());
}
void smmDCStoreAs(string task) { smmDCStoreAs(task, new SmmDCStoreSnapshot()); }
void smmDCStore() { smmDCStoreAs("crimbo.store"); }
