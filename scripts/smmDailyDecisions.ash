// smmdaily decisions (Crimbo 2026 plan 1.10, issue #391): every Crimbo
// decision the run would take now, printed without acting. It reads only the
// ...From/...Now readers the tasks themselves use: no adventure, purchase,
// listing, preference change or map refresh (the cached map is read as it is).
// Pricegun and Museum lookups run cache-only (smmDDecisions); KoLmafia's
// mall_price, which the shared valuation readers call, can still search the
// mall, as a dry run does.
//
// Lane B (#392) adds O, X, P(e) and the turn split; their sections say so
// until then. See docs/daily-script.md, "smmdaily decisions".

import <smmDailyTasks.ash>

int kSmmDDecPileRows = 25;
int kSmmDDecRoomRows = 10;

void smmDDecHead(string title) { print(title, "blue"); }
void smmDDecLine(string text) { print("&nbsp;&nbsp;" + text); }
string smmDDecYes(boolean b) { return b ? "yes" : "no"; }
string smmDDecOr(string value, string empty) { return value == "" ? empty : value; }

void smmDDecDay() {
	smmDDecHead("Day");
	smmDDecLine("epoch " + smmDEpoch() + ", " + my_adventures() + " adventures, inebriety " + my_inebriety() + "/" + inebriety_limit()
		+ ", " + (smmDSecondsToRollover() / 60) + " min to rollover" + (smmDIsDryRun() ? ", DRY RUN machine" : ""));
	smmDDecLine("labyrinth known " + smmDDecYes(smmDCLLocation() != $location[none])
		+ "; ask.crimbo answer (" + kSmmDCTrialKey + ") '" + smmDGet(kSmmDCTrialKey) + "'"
		+ "; stopped today: " + smmDDecOr(smmDGet(kSmmDCLStopKey), "no"));
	smmDDecLine("map: epoch " + smmDDecOr(smmDGet("_smm.crimbo.mapEpoch"), "none") + ", status " + smmDDecOr(smmDGet("_smm.crimbo.mapStatus"), "none")
		+ ", live today " + smmDDecYes(smmDCLHasLiveMap()) + " (read from the cache; decisions never refreshes it)");
	smmDDecLine("labyrinth day (garbo runs nobarf) " + smmDDecYes(smmDCLabyrinthDay())
		+ "; Crimbo diet valuation day " + smmDDecYes(smmDCLActiveDietDay()));
}

void smmDDecOrder() {
	smmDDecHead("Task order (plan 1.4)");
	boolean day = smmDTCrimboOrderDay();
	smmDDecLine("Crimbo day order " + (day ? "on: these run after " + kSmmDTCrimboAnchor : "off: every task keeps its place"));
	if (day) {
		string moved = "";
		foreach i, t in smmDTasks
			if (smmDTDeferredAfter(t.id) != "" && smmDConfiguredMode(t) != "off") moved += (moved == "" ? "" : ", ") + t.id;
		smmDDecLine("moved: " + smmDDecOr(moved, "none switched on"));
	}
	smmDDecLine("turns the labyrinth leaves: " + smmDLeaveTurnsNow() + " (garboLeaveTurns " + smmDSettingInt("garboLeaveTurns")
		+ ", Museum turns still committed " + smmDTMuseumTurnsRemainingNow() + ", other moved tasks " + smmDTOtherDeferredTurnsNow() + ", garbo keep " + smmDCGarboKeep() + ")");
}

void smmDDecValues() {
	smmDDecHead("Turn values");
	int floorValue = max(smmDSettingInt("crimboStopValue"), smmDCEffectiveTurnValue());
	smmDDecLine("valueOfAdventure " + smmDCTurnValue() + ", effective turn value " + smmDCEffectiveTurnValue()
		+ ", crimboStopValue " + smmDSettingInt("crimboStopValue") + " -> stop floor " + floorValue);
	smmDDecLine("O (outside value), X (extra-adventure value), P(e) (gem shadow price), turn split: not built yet (lane B, #392)");
}

void smmDDecBudget() {
	smmDDecHead("Labyrinth budget");
	smmDDecLine("crimboTurns " + smmDCTurns() + ", cap now " + smmDCLCapNow() + ", spent " + smmDCLSpent() + " (piles " + smmDCLPileSpent() + ")"
		+ ", leave now " + smmDCLLeaveNow() + ", budget now " + smmDCLBudgetNow() + ", veins/rooms budget " + smmDCLOtherBudgetNow());
	smmDDecLine("crimbo.labyrinth ready: " + smmDDecOr(smmDCLReady(), "yes") + "; done today " + smmDDecYes(smmDCLDone()));
	smmDDecLine("map: live " + smmDDecYes(smmDCLHasLiveMap()) + ", status " + smmDDecOr(smmDGet("_smm.crimbo.mapStatus"), "none") + "; event day " + smmDDecYes(smmDCLEventDayNow())
		+ "; down today " + smmDDecYes(smmDCLMapDownNow()) + " (garbo holds Barf " + smmDDecYes(smmDCLMapHoldNow()) + "; labyrinth retried " + smmDDecYes(smmDGet(kSmmDCLMapLabRetryKey) == smmDEpoch())
		+ ", garbo.final retried " + smmDDecYes(smmDGet(kSmmDCLMapFinalRetryKey) == smmDEpoch()) + ")");
}

void smmDDecTargets() {
	int floorValue = max(smmDSettingInt("crimboStopValue"), smmDCEffectiveTurnValue());
	SmmDCLPile [int] piles = smmDCLExecutablePiles();
	smmDDecHead("Gem piles, best first (" + count(piles) + " executable; " + smmDCLWorthPiles(piles, floorValue) + " worth a turn at " + floorValue + ")");
	int shown = 0;
	foreach i, pile in piles {
		if (shown >= kSmmDDecPileRows) { smmDDecLine("... " + (count(piles) - shown) + " more"); break; }
		smmDDecLine(pile.pos + " " + pile.element + (pile.giant ? " GIANT VEIN" : "") + ": " + pile.value.to_int()
			+ ", distance " + pile.distance.to_int() + (pile.value < floorValue ? " (under the floor)" : ""));
		shown += 1;
	}
	string [int] veins = smmDCLExecutableVeins();
	smmDDecHead("Veins, in the order they are mined (" + count(veins) + ")");
	SmmDCLMapRow [string] rows = smmDCLMapRows();
	foreach i, pos in veins {
		string elem = (rows contains pos) ? rows[pos].element : "";
		float gv = elem != "" ? smmDCLGemValue(elem) : 0.0;
		smmDDecLine(pos + " " + smmDDecOr(elem, "?") + ": " + smmDCLVeinValue(3.0, gv).to_int() + " (3.0 gems x " + gv.to_int() + ")");
	}
	smmDCLPool();
	SmmDCLRoom [int] rooms = smmDCLExecutableRooms();
	float [int] values;
	foreach i, room in rooms values[i] = smmDCLValueOf(room);
	smmDDecHead("Rooms, best " + min(kSmmDDecRoomRows, count(rooms)) + " of " + count(rooms));
	boolean [int] used;
	for n from 1 to min(kSmmDDecRoomRows, count(rooms)) {
		int best = -1;
		foreach i in rooms if (!(used contains i) && (best < 0 || values[i] > values[best])) best = i;
		if (best < 0) break;
		used[best] = true;
		smmDDecLine(rooms[best].pos + " " + rooms[best].name + " (" + rooms[best].element + "): " + values[best].to_int()
			+ (values[best] < floorValue ? " (under the floor)" : ""));
	}
}

void smmDDecCurves() {
	smmDDecHead("Diet curves");
	smmDDecLine("today: " + smmDDecOr(smmDCLCurveNow(), "none"));
	smmDDecLine("spend-down: " + smmDDecOr(smmDCLSpendDownCurveNow(), "none"));
	smmDDecLine("tomorrow: " + smmDDecOr(smmDCLTomorrowCurveNow(), "none"));
}

void smmDDecDiet() {
	smmDDecHead("Diet commands as the tasks would build them now");
	smmDDecLine("diet: " + smmDTDietRun("execute fillBase"));
	smmDDecLine("diet.pregarbo: " + smmDTDietRun("turngen fillBase sweat"));
	smmDDecLine("diet.turngen: " + smmDTDietRun("turngen sweat"));
	smmDDecLine("diet.finish: " + smmDTDietRun("finish pgtier=finish"));
	smmDDecLine("stopAt (_smm.diet.stopAt) " + smmDTStopPoint(get_property("_smm.diet.stopAt"))
		+ "; capacity lock " + smmDDecOr(smmDGet(kSmmDCapacityLockKey), "none"));
}

// Cached-only vapor costs for smmdaily decisions: reads KoLmafia's cached mall
// price (historical_price) instead of mall_price so neither the mall nor
// data/mallprices.txt is touched, while smmMuseumCacheOnly keeps unseen Museum
// rankings unknown (conservative: 0 spare copies).
float [string] smmDDecVaporCosts(item vapor, item ruby) {
	float average = smmSpendAveragePrice(vapor);
	int cap = average > 0 ? smmPriceCap(average) : 0;
	int live = historical_price(vapor);
	boolean hasOwned = item_amount(vapor) > 0 && smmMuseumSpareCopies(vapor) > 0;
	boolean hasRubies = ruby != $item[none] && smmDCSpareGemsAboveReserve(ruby) >= kSmmDCRubiesPerVapor;
	float dcVal = smmDCRuleValueWithMall(smmDCMarket(vapor), false, live);
	return smmDCVaporCostsFrom(hasOwned, hasOwned ? smmMuseumOwnedValue(vapor, 1) : 0.0,
		hasRubies, hasRubies ? smmMuseumOwnedValue(ruby, kSmmDCRubiesPerVapor) : 0.0,
		dcVal, live, cap);
}

void smmDDecVapor() {
	smmDDecHead("Chicken vapor");
	item vapor = smmDCItem("chicken vapor");
	item ruby = smmDCItem("Hell ruby");
	if (vapor == $item[none] || ruby == $item[none]) { smmDDecLine("this KoLmafia does not know the Crimbo 2026 items"); return; }
	smmDDecLine("crimbo.vapor ready: " + smmDDecOr(smmDCVaporReady(), "yes") + "; used today " + smmDDecYes(smmDCVaporDone())
		+ "; deferred " + smmDDecOr(smmDGet(kSmmDCVaporDeferredKey), "no") + "; retry done " + smmDDecOr(smmDGet(kSmmDCVaporRetryDoneKey), "no")
		+ "; attempt " + smmDDecOr(smmDGet(kSmmDCVaporAttemptKey), "none"));
	float [string] costs = smmDDecVaporCosts(vapor, ruby);
	string uncached = (smmMuseumEnabled() && ((is_displayable(vapor) && !smmMuseumGoal(vapor).known) || (is_displayable(ruby) && !smmMuseumGoal(ruby).known)))
		? " (Museum rank uncached; treated conservatively)" : "";
	smmDDecLine("costs (-1 = not available): owned " + costs["owned"].to_int() + ", 10 rubies " + costs["rubies"].to_int() + ", mall " + costs["mall"].to_int()
		+ " against 5 x " + smmDCEffectiveTurnValue() + " = " + (5 * smmDCEffectiveTurnValue()) + uncached);
}

void smmDDecSpendDown() {
	smmDDecHead("Spend-down");
	int stopAt = smmDTStopPoint(get_property("_smm.diet.stopAt"));
	string stopped = smmDGet(kSmmDCLStopKey);
	// After a labyrinth stop every budget reader returns 0, so the report does too.
	string budget = stopped != "" ? "0 (the labyrinth stopped today: " + stopped + ")"
		: smmDCLSpendDownBudget(my_adventures(), stopAt, smmDCLCapNow(), smmDCLSpent()).to_string();
	smmDDecLine("eligible " + smmDDecYes(smmDCLSpendDownEligible()) + "; stopAt " + stopAt + "; budget " + budget);
}

string smmDDecStorePlan(int list, int inShop, boolean managedInShop, int price, int mall) {
	if (inShop > 0 && !managedInShop) return "nothing (unmanaged shop listing)";
	string block = price > 0 ? smmDCPriceBlock(price, mall) : "no market price";
	if (block != "") return "nothing (" + block + ")";
	return list + " at " + smmMarketAsk(price, mall);
}

// Plan v5 3.3 (#472): under the gem ask the store's price comes from a mall
// search, and decisions makes none: it prints the store step's last ask today
// (time|ask|line, written by smmDCGemAsksNow) with its time.
string smmDDecGemAskPlan(int list, string last) {
	string [int] f = split_string(last, "\\|");
	if (count(f) < 3) return "not known: crimbo.store has made no mall search today, and decisions makes none";
	return (f[1].to_int() > 0 && list > 0 ? list + " at " + f[1] : "nothing") + " (crimbo.store's last ask, at " + f[0] + "; no search made now). Last line: " + f[2];
}

void smmDDecStore() {
	smmDDecHead("Store (crimbo.store, gems only): what it would list now");
	if (smmDCItem("Hell ruby") == $item[none]) { smmDDecLine("this KoLmafia does not know the Crimbo 2026 items"); return; }
	smmDDecLine("crimbo.store ready: " + smmDDecOr(smmDCStoreReady(), "yes") + "; gem reserve " + smmDCGemReserve());
	boolean [string] managedShop = smmDCManagedShopSet();
	foreach name in $strings[Hell diamond, Hell ruby, Hell sapphire, Hell emerald, Hell hematite, Hell amethyst] {
		item it = smmDCItem(name);
		if (it == $item[none]) continue;
		int inShop = shop_amount(it);
		boolean managedInShop = inShop > 0 && (managedShop contains it.to_int().to_string());
		int spare = smmDCSpareGemsAboveReserve(it);
		string uncached = (smmMuseumEnabled() && is_displayable(it) && !smmMuseumGoal(it).known) ? " (Museum rank uncached)" : "";
		int listed = smmDGet("_smm.daily.crimboListed." + it.to_int()).to_int();
		int list = smmDCListToday(spare, smmDCCap(it, false), listed, inShop);
		if (smmDCGemAskMallOn()) {
			smmDDecLine(name + ": " + item_amount(it) + " held, " + spare + " spare" + uncached + ", " + inShop + " in the shop, " + listed + " listed today"
				+ " -> list " + smmDDecGemAskPlan(list, smmDGet(kSmmDCGemAskKey + it.to_int())));
			continue;
		}
		int price = smmDCListPrice(smmDCMarket(it), 0);
		int mall = historical_price(it); // KoLmafia's cached mall price: no mall search (split review P2)
		smmDDecLine(name + ": " + item_amount(it) + " held, " + spare + " spare" + uncached + ", " + inShop + " in the shop, " + listed + " listed today"
			+ " -> list " + smmDDecStorePlan(list, inShop, managedInShop, price, mall));
	}
	smmDDecLine("store pricing against P(e) and arbitrage: not built yet (lane B, #392)");
}

// Plan v5 (#471): the labyrinth's report-only lines from the last run today (vein yield, Giant Vein
// looter rank) and crimbo.store's closeted-chisel plan.
void smmDDecLabReports() {
	smmDDecHead("Labyrinth reports (plan v5 2.1, 2.3, vein yield): the last run today");
	string lab = smmDGet(kSmmDCLLabReportsKey);
	if (lab == "") smmDDecLine("no crimbo.labyrinth run today");
	else foreach i, line in split_string(lab, "\\|") smmDDecLine(line);
	string chisel = smmDGet(kSmmDCChiselPlanKey);
	smmDDecLine(chisel != "" ? chisel : "infernal chisel: none in the closet at the last store run today, or no store run yet");
}

void smmDDecPickaxe() {
	smmDDecHead("Pickaxe ladder (crimbo.pickaxe, plan v5 3.1): stored state only");
	foreach i, line in smmDCPDecisionLines() smmDDecLine(line);
}

void smmDDecGemPickaxe() {
	smmDDecHead("Gem-to-pickaxe (ROW1794-1798): stored state only");
	foreach i, line in smmDCPGemDecisionLines() smmDDecLine(line);
}

void smmDDecTower() {
	smmDDecHead("Guard towers and their drops (crimbo.tower, crimbo.towerbuy; plan v5 2.6, D5): no request");
	foreach i, line in smmDGTDecisionLines() smmDDecLine(line);
}

void smmDDecTammy() {
	smmDDecHead("Tammy (crimbo.tammy, plan v5 3.4): stored state only");
	foreach i, line in smmDCTDecisionLines() smmDDecLine(line);
}

void smmDDecClose() {
	smmDDecHead("Crimbo close (crimbo.notice, crimbo.close, plan v5 3.6 with D3): stored state only");
	foreach i, line in smmDCCDecisionLines() smmDDecLine(line);
}

void smmDDecShards() {
	smmDDecHead("Helletite shards (crimbo.shards, #824): stored state only");
	foreach i, line in smmDCSHDecisionLines() smmDDecLine(line);
}

void smmDDecGarbo() {
	smmDDecHead("garbo");
	string args = smmDSetting("garboArgs");
	string problem = smmDTGarboArgsProblem(args);
	smmDDecLine("garboArgs '" + args + "'" + (problem != "" ? ": REFUSED, " + problem : "")
		+ "; garbo gets nobarf today " + smmDDecYes(smmDCLabyrinthDay()) + "; garbo.final never does");
}

void smmDDecSwitches() {
	smmDDecHead("Kill switches (plan 1.7): on only when smm.daily.<name> is exactly true");
	boolean [string] isSwitch;
	foreach i, name in kSmmDSwitches {
		isSwitch[name] = true;
		smmDDecLine(name + ": " + (smmDSwitchOn(name) ? "on" : "off") + (smmDGet("smm.daily." + name) == "" ? " (default)" : " (smm.daily." + name + " = " + smmDGet("smm.daily." + name) + ")"));
	}
	smmDDecHead("Other Crimbo settings");
	foreach name in smmDSettings {
		if (!name.starts_with("crimbo") || (isSwitch contains name)) continue;
		smmDDecLine("smm.daily." + name + " = " + smmDSetting(name) + (smmDGet("smm.daily." + name) == "" ? " (default)" : ""));
	}
	foreach i, t in smmDTasks
		if (t.id.starts_with("crimbo.")) smmDDecLine("task " + t.id + " [" + smmDConfiguredMode(t) + "]");
}

// Read-only (#401, #408): Pricegun prices and Museum rankings come from the
// local caches only, so the report sends no Pricegun or Museum lookup request,
// spends none of either daily allowance, and writes neither preferences nor the
// ranking cache; uncached prices/rankings read as unavailable (conservatively).
// The store section reads KoLmafia's cached mall price (historical_price). The
// valuation readers shared with the tasks still call KoLmafia's mall_price,
// which searches the mall when its cache is stale, as a dry run does (split review P2).
SmmDFCScreen [int] smmDDecFreeCrafts() {
	int requests = smmPGRequests;
	int writes = smmPGWrites + smmDFCDigestWrites;
	int samples = smmDFCSamples;
	SmmDFenceInspect fence = smmDFenceInspect();
	if (!fence.ok) smmDDecLine("Free crafts blocked by fence: " + fence.reason);
	SmmDFCScreen [int] rows = smmDFCMarketReport(false);
	if (requests != smmPGRequests || writes != smmPGWrites + smmDFCDigestWrites || samples != smmDFCSamples)
		abort("Free craft decisions attempted live collection or a write");
	return rows;
}

void smmDDecisionsBody() {
	print("smmDaily decisions " + smmDEpoch() + ": what the run would decide now; nothing is done", "blue");
	smmDDecLine("prices: Pricegun context " + smmPricegunContext() + " (cached Pricegun prices and Museum rankings only; uncached ones are unavailable."
		+ " KoLmafia's own mall prices may still be looked up, as in a dry run)");
	smmDDecDay();
	smmDDecOrder();
	smmDDecValues();
	smmDDecBudget();
	smmDDecTargets();
	smmDDecCurves();
	smmDDecDiet();
	smmDDecVapor();
	smmDDecSpendDown();
	smmDDecStore();
	smmDDecPickaxe();
	smmDDecGemPickaxe();
	smmDDecTower();
	smmDDecLabReports();
	smmDDecTammy();
	smmDDecFreeCrafts();
	smmDDecShards();
	smmDDecClose();
	smmDDecGarbo();
	smmDDecSwitches();
}
void smmDDecisions() {
	string prevTier = smmPricegunSetContext("cacheonly");
	boolean prevMuseum = smmMuseumSetCacheOnly(true);
	boolean prevReadOnly = smmDSetReadOnly(true);
	boolean prevSpendReadOnly = smmSpendSetReadOnly(true);
	try { smmDDecisionsBody(); }
	finally {
		smmSpendSetReadOnly(prevSpendReadOnly);
		smmDSetReadOnly(prevReadOnly);
		smmMuseumSetCacheOnly(prevMuseum);
		smmPricegunSetContext(prevTier);
	}
}
