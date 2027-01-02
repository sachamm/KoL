// Pure policy seams shared by the runner, accounting and combat scripts.
boolean smmDailyRocketAllowed(boolean ronin, int copies, int effectTurns) {
	return !ronin && copies > 0 && effectTurns <= 0;
}

// True when a monster's KoLmafia attributes string marks it as stat-scaling:
// either a Scale: attribute or a bracketed Atk: expression referencing player
// stats (MOX, MUS, MYS, STAT, HP).
boolean smmDailyMonsterScalesFrom(string attributes) {
	if (attributes == "") return false;
	if (create_matcher("(?i)(^|\\s)Scale:", attributes).find()) return true;
	matcher atk = create_matcher("(?i)(^|\\s)Atk:\\s*\\[([^\\]]+)\\]", attributes);
	if (atk.find()) {
		string expr = atk.group(2);
		if (create_matcher("\\b(MOX|MUS|MYS|STAT|HP)\\b", expr).find()) return true;
	}
	return false;
}
boolean smmDailyMonsterScales(monster m) {
	return m != $monster[none] && smmDailyMonsterScalesFrom(m.attributes);
}

// Special percentage-of-max-HP damage overrides shared between smmConsult
// and pre-fight preparation so both agree on the consult's HP abort floor.
int smmDailyMonsterExpectedDamage(monster foe, int baseDamage, int maxHp) {
	int damage = baseDamage;
	if (foe == $monster[drippy tree] || foe == $monster[drippy bat] || foe == $monster[drippy reveler])
		damage = ceil(maxHp * 0.3);
	else if (foe == $monster[amorphous blob])
		damage += ceil(maxHp * 0.25);
	return damage;
}

// Routine healthy-HP floor for IoTM route, garden and completion gates: a third
// of max HP on a low-HP character, capped at 1,000 HP so large aftercore
// outfits do not skip fights or burn MP healing to 33%+.
int kSmmDailyHealthyHpCap = 1000;
int smmDailyHealthyHpFloor(int maxHp) {
	return maxHp <= 0 ? 1 : min(max(1, maxHp / 3), kSmmDailyHealthyHpCap);
}
boolean smmDailyHpHealthy(int hp, int maxHp) {
	return hp >= smmDailyHealthyHpFloor(maxHp);
}

// Absolute HP cap for smmConsult's hppercentbelow abort line: preserves the
// class percentage on low-HP characters and caps it at max(minFloor, 2x expected
// hit) on large aftercore HP pools so harmless fights never abort at thousands
// of HP while still keeping a real absolute safety floor.
int smmDailyConsultHpAbortFloor(int maxHp, int classPercent, int expectedHit, int minFloor) {
	if (maxHp <= 0 || classPercent <= 0) return 0;
	int percentLine = ceil(maxHp * max(0, min(100, classPercent)) / 100.0);
	int damageLine = max(max(1, minFloor), max(0, expectedHit) * 2);
	return min(percentLine, damageLine);
}
int smmDailyConsultHpAbortFloor(int maxHp, int classPercent, int expectedHit) {
	return smmDailyConsultHpAbortFloor(maxHp, classPercent, expectedHit, 0);
}

// Cap applied to every "abort hppercentbelow ... && hpbelow <N>" line in
// ccs/unrestricted.ccs (checked by tests/smmdaily-tests.sh section 7b).
int kSmmDailyCcsHpAbortCap = 200;

// The HP to hold before a fight (Sacha, 2026-12-29: restore HP primarily for
// stat-scaling fights, never to an uncapped percentage of maximum HP).
// - Non-scaling fights hold their bounded abort floor plus any explicit opening
//   environmental damage plus a small hit buffer (max(2x expected hit, 50) when
//   damage > 0) + 1, so HP stays above the abort line across fights without
//   percentage-of-max-HP healing (typically ~251 HP = 0 Cocoons in aftercore).
// - Stat-scaling fights hold their bounded abort floor plus rounds of expected
//   damage plus 1, capped at maximum (unknown scaling damage uses a bounded
//   200/round margin instead of 60% of maximum HP).
// abortCap > 0 caps a CCS/macro percentage abort line; abortCap == 0 uses only
// the consult's damage-bounded floor; abortCap < 0 leaves an uncapped CCS/macro
// percentage abort line (e.g. external CCS or uncapped custom macro) intact.
int smmDailyCombatHpTarget(int maximum, int abortPercent, int damagePerRound, int rounds, int openingDamage, boolean scaling, int abortCap) {
	if (maximum <= 0) return 0;
	int dmg = damagePerRound >= 0 ? damagePerRound : (scaling ? min(maximum, 200) : 0);
	int safeHit = dmg > 0 ? (dmg * 11 + 9) / 10 : 0;
	int pctLine = ceil(maximum * max(0, min(100, abortPercent)) / 100.0);
	int consultLine = smmDailyConsultHpAbortFloor(maximum, abortPercent, safeHit);
	int line = abortCap < 0 ? pctLine : (abortCap > 0 ? max(consultLine, min(pctLine, abortCap)) : consultLine);
	if (!scaling) {
		int cushion = dmg > 0 ? max(dmg > kSmmDailyCcsHpAbortCap ? dmg * max(1, rounds) : dmg * 2, 50) : 0;
		int nonScaling = line + max(0, openingDamage) + cushion + 1;
		return max(1, min(maximum, nonScaling));
	}
	int target = line + max(0, openingDamage) + dmg * max(1, rounds) + 1;
	return max(1, min(maximum, target));
}

int smmDailyCombatHpTarget(int maximum, int abortPercent, int damagePerRound, int rounds, int openingDamage) {
	return smmDailyCombatHpTarget(maximum, abortPercent, damagePerRound, rounds, openingDamage, true, kSmmDailyCcsHpAbortCap);
}

int smmDailyCombatHpTarget(int maximum, int abortPercent, int damagePerRound, int rounds) {
	return smmDailyCombatHpTarget(maximum, abortPercent, damagePerRound, rounds, 0, true, kSmmDailyCcsHpAbortCap);
}

int smmDailyCombatHpTarget(int maximum) { return smmDailyCombatHpTarget(maximum, 0, -1, 1, 0, false, 0); }

// Why nep has nothing to do today, "" when it has. KoLmafia sets
// _questPartyFair to "unstarted" at rollover and to "" when the quest is
// rejected (choice 1322/2): garbo's "Check Neverending Party Quest" rejects
// it when garbo runs first (2026-12-17), and the party then offers no quest,
// only choice 1324, which nep.ash cannot walk.
string smmDailyNepBlock(int freeTurnsUsed, string questStep) {
	if (freeTurnsUsed >= 10) return "the 10 free party turns are used";
	if (questStep == "finished") return "the quest is finished, so the party is over until rollover";
	if (questStep == "") return "the party quest was declined today (garbo's quest check ran first), so there is no quest to do";
	return "";
}

// A known noncombat visit (the waiter disguise's Copperhead Club choice,
// 2026-12-16): no zone fight, but a wanderer can still take the turn. Only a
// stat-scaling redirect needs HP recovery beyond 1 HP (or atLeast).
int smmDailyNoncombatVisitHpTarget(int maximum, int abortPercent, int redirects, int redirectDamage, int rounds, int atLeast, boolean redirectScaling, int abortCap) {
	int target = smmDailyCombatHpTarget(maximum, abortPercent, redirects > 0 ? redirectDamage : 0, rounds, 0, redirects > 0 && redirectScaling, abortCap);
	return min(maximum, max(target, atLeast));
}
int smmDailyNoncombatVisitHpTarget(int maximum, int abortPercent, int redirects, int redirectDamage, int rounds, int atLeast) {
	return smmDailyNoncombatVisitHpTarget(maximum, abortPercent, redirects, redirectDamage, rounds, atLeast, false, 0);
}
// The mark for such a visit: the turn count and the zone, so a mark left by
// a crash lapses once a turn is spent (and the daily property at rollover).
string smmDailyNoncombatVisitMark(int turns, string zone) { return turns + ":" + zone; }
boolean smmDailyNoncombatVisitMatches(string stored, int turns, string zone) {
	return zone != "" && zone != "none" && stored == smmDailyNoncombatVisitMark(turns, zone);
}

// The highest "abort hppercentbelow" a monster meets in ccs/unrestricted.ccs:
// its own section or the global prefix's setup_aborts. ASH cannot read a CCS
// file, so tests/smmdaily-tests.sh checks this table against the file. Any
// other combat script gets 50, the global prefix line in ccs/default.ccs.
// unrestricted's monster sections are matched by exact name, as KoLmafia does
// first. Every unrestricted monster also gets at least 25 (the class setups'
// line) and the consult's class line (smmDailyClassHpAbortPercent), which its
// [ default ] section uses.
int [string] smmDailyCcsHpAbortTable = {
	"convention hall lobby": 50,
	"lov enforcer": 25,
	"shadow cauldron": 50,
	"shadow matrix": 50,
	"shadow orrery": 50,
	"shadow scythe": 50,
	"shadow spire": 66,
	"shadow tongue": 50,
};
// The HP abort line smmConsult's defaultAborts() puts in the macros it builds
// for unrestricted's [ default ] section (consult smmConsult.ash), by class.
// defaultAborts() reads this, so the two cannot drift.
int smmDailyClassHpAbortPercent(class c) {
	if (c == $class[seal clubber] || c == $class[accordion thief]) return 33;
	if (c == $class[turtle tamer]) return 20;
	if (c == $class[disco bandit]) return 25;
	return 50; // Pastamancer, Sauceror and any other class: conservative
}
int smmDailyCcsHpAbortPercent(string ccs, string monsterName, class c) {
	string name = ccs.to_lower_case();
	if (name.ends_with(".ccs")) name = name.substring(0, length(name) - 4);
	if (name != "unrestricted") return 50;
	string key = monsterName.to_lower_case();
	int line = max(25, smmDailyClassHpAbortPercent(c));
	return (smmDailyCcsHpAbortTable contains key) ? max(line, smmDailyCcsHpAbortTable[key]) : line;
}

boolean smmDailyCollectionEligible(boolean unbuyable, boolean displayable, boolean known, int missing) {
 return unbuyable && displayable && known && missing > 0;
}
// Sacha (2027-01-01): relax/remove automatic Museum loss exemptions once Display Case reaches top 1.
boolean smmDailyCollectionEligibleForTier(boolean unbuyable, boolean displayable, boolean known, int missing, string tier) {
 return smmDailyCollectionEligible(unbuyable, displayable, known, missing) && tier == "full";
}
boolean smmDailyCollectionCanFund(int committed, int existingReservation, int turns, int turnValue, int budget) {
 return turns > 0 && turnValue > 0 && max(0, committed - max(0, existingReservation)) + turns * turnValue <= max(0, budget);
}

int smmDailyFundedTurnsLeft(int current, int started, int limit) {
 return max(0, limit - max(0, current - started));
}

int smmDailySignedItemDelta(int before, int after) { return after - before; }

// Reusable equipment returning from a fight is not newly produced loot.
boolean smmDailyReturnItem(item it) {
	return it.reusable || it == $item[cosmic bowling ball];
}

// A fresh HTTP response can still contain an old character count. Only a
// matching Museum row proves the current position; cached thresholds do not.
int smmDailyVerifiedRank(boolean fetched, int checked, int started, int displayed, int pageCount, int pageRank) {
 return fetched && checked >= started && displayed > 0 && pageCount == displayed && pageRank > 0 ? pageRank : 0;
}

boolean smmDailyCraftMethod(string method, int quantity, int cooks, int mixes) {
 if (quantity < 1) return false;
 if (method == "Cooking" || method == "Mixing") return true;
 if (method == "Cooking (fancy)") return cooks >= quantity;
 if (method == "Mixing (fancy)") return mixes >= quantity;
 return false; // fees, paid turns, currencies and unknown methods need a model
}

boolean smmDailyOwnedCraftMethod(string method,int quantity,int paidTurns,int cooks,int mixes,boolean knoll,int stills) {
 if (quantity<1 || paidTurns!=0) return false;
 if (smmDailyCraftMethod(method,quantity,cooks,mixes)) return true;
 // Native recipe requirements append skill/tool suffixes to the method.
 // They do not turn these cooking/mixing methods into fee-based services.
 if (method.starts_with("Cooking (fancy)")) return cooks>=quantity;
 if (method.starts_with("Mixing (fancy)")) return mixes>=quantity;
 if (method.starts_with("Cooking (") || method.starts_with("Mixing (")) return true;
 if (method=="Meatpasting" || method=="Meatpasting (not untinkerable)") return knoll;
 if (method=="Nash Crosby's Still") return stills>=quantity;
 return false;
}

// A craft that costs turns before free crafts, and none after them: the free
// charges that apply to its method must cover all of those turns. General
// charges (Inigo's, crafting skills) pay for any of these three methods.
boolean smmDailyFreeTurnCraftMethod(string method,int turns,int paidTurns,int cooks,int mixes,int smiths,int general) {
 if (turns<1 || paidTurns!=0) return false;
 int dedicated;
 if (method.starts_with("Cooking (fancy)")) dedicated=cooks;
 else if (method.starts_with("Mixing (fancy)")) dedicated=mixes;
 else if (method.starts_with("Meatsmithing")) dedicated=smiths;
 else return false;
 return max(0,dedicated)+max(0,general)>=turns;
}

boolean smmDailyCombatItemReady(boolean reusable, int physical, int spare) {
 return physical > 0 && (reusable || spare > 0);
}

boolean smmDailySourceUnavailable(boolean owned, int used, int limit) {
 return !owned || (limit > 0 && used >= limit);
}

int smmDailyDaycareBudget(int configured, int spent, int adventures) {
 return min(max(0, adventures), max(0, min(3, max(0, configured)) - max(0, spent)));
}

// The most any buy may pay for one copy: the verified average sale price plus
// kSmmPriceCapPercent (Sacha, 2026-11-30: "average price plus 10%"). 0 when
// the average is unknown, so an unknown average still cannot buy.
int kSmmPriceCapPercent = 10;
int smmPriceCap(float average) {
	return average > 0 ? floor(average * (100 + kSmmPriceCapPercent) / 100.0) : 0;
}

int smmDailyPurchaseLimit(int requested, float average) {
	return average > 0 ? max(0, min(requested, smmPriceCap(average))) : 0;
}

// Pure pre-purchase authorization for direct repository buy() calls: refuses
// under a no-buy task fence, without a verified average, or without shared
// budget for at least one copy at the capped unit price.
int smmDailyGuardedBuyQuantity(int quantity, int requested, float average, int budget, boolean fenced) {
	if (fenced || quantity < 1) return 0;
	int limit = smmDailyPurchaseLimit(requested > 0 ? requested : smmPriceCap(average), average);
	if (limit < 1 || budget < limit) return 0;
	return min(quantity, budget / limit);
}

// Pre-purchase gate for fixed-price Meat purchase URLs (e.g. Old Man's scuba tank).
// Refuses when already owned, under a no-buy fence, or when a daily ledger is
// active and the shared allowance cannot cover the fee.
boolean smmDailyPurchaseUrlAllowed(int fee, int owned, boolean fenced, boolean ledgerActive, int budget) {
	if (owned > 0 || fenced || fee < 0) return false;
	if (ledgerActive && budget < fee) return false;
	return true;
}

// Whether a delegated or independent repository interpreter should auto-attach
// the cooperative buy/craft/cast adapters. An active no-buy fence always takes
// precedence; otherwise plain garbo intentionally remains unguarded
// (garboUnguarded == epoch).
boolean smmDailyAttachAdapters(int playerId, string epoch, string activeEpoch, string buyFence, string garboUnguarded) {
	if (playerId < 1 || epoch == "") return false;
	if (buyFence != "") return true;
	if (garboUnguarded == epoch) return false;
	return activeEpoch == epoch;
}

// Owned-craft gate with explicit fee/budget/fence enforcement: fee-free recipes
// must pass smmDailyOwnedCraftMethod; the modeled Sausage Grinder is allowed
// when already pre-funded (fee == 0) or when unfenced and within budget; other
// modeled Meat fees must be unfenced and fit within the available budget.
boolean smmDailyOwnedCraftAllowed(string method, int quantity, int paidTurns, int cooks, int mixes, boolean knoll, int stills, boolean fenced, int fee, int budget) {
	if (quantity < 1 || paidTurns != 0 || fee < 0) return false;
	if (method == "Sausage Grinder") return fee == 0 || (!fenced && budget >= fee);
	if (fee > 0) return !fenced && budget >= fee;
	return smmDailyOwnedCraftMethod(method, quantity, paidTurns, cooks, mixes, knoll, stills);
}

string smmDailyResourceState(int used, int limit, string blocked, string reserved, string owner, boolean failed) {
	if (used >= limit) return "used";
	if (failed) return "missed: owner failed";
	if (blocked != "") return "blocked: " + blocked;
	if (reserved != "") return "reserved: " + reserved;
	return "unspent: " + owner + " has no confirmed profitable use recorded";
}

// ---------------------------------------------------------------------------
// The one liquidation model (maximize-daily-goals-plan.md 3.3 item 4, #546):
// q, the copies a day our shop can expect to sell. Farming valuation, the
// garbo price overrides and the surplus listings all read it.

// The part of the whole mall's sales our one shop expects to make (Sacha,
// 2026-12-24, #169). smm.econ.marketShare changes it.
float kSmmEconMarketShare = 0.15;
// Days of q a farmed copy may take to sell: 7, not the plan's 30 (Sacha,
// 2026-12-24, #169). smm.dailyGrind.liquidationDays changes it.
int kSmmLiquidHorizonDays = 7;
int kSmmGlutDepositDays = 180; // days of q before a surplus counts as a glut
int kSmmListingDays = 7;       // days of q our shop holds of one item

// smm.dailyGrind.marketShare is the older name: read when the new one is unset.
float smmEconMarketShareFrom(string econ, string dailyGrind) {
	string setting = econ != "" ? econ : dailyGrind;
	return setting == "" ? kSmmEconMarketShare : min(0.25, max(0.0, setting.to_float()));
}
float smmEconMarketShare() {
	return smmEconMarketShareFrom(get_property("smm.econ.marketShare"), get_property("smm.dailyGrind.marketShare"));
}

int smmEconLiquidHorizonDaysFrom(string setting) {
	return setting == "" ? kSmmLiquidHorizonDays : min(30, max(0, setting.to_int()));
}
int smmEconLiquidHorizonDays() { return smmEconLiquidHorizonDaysFrom(get_property("smm.dailyGrind.liquidationDays")); }

// Whether 14 days of sales show a steady market: enough copies sold, on at
// least three dates, with no single date above 80% of them.
boolean smmLiquidMarketSteady(int volume14, int minSales, int activeDays, int largestDay) {
	return volume14 > 0 && volume14 >= minSales && activeDays >= 3 && largestDay <= volume14 * 0.8;
}

// q. 0, so nothing is listed or valued above autosell, without a steady market.
float smmLiquidDailyRate(int volume14, int minSales, int activeDays, int largestDay, float share) {
	if (!smmLiquidMarketSteady(volume14, minSales, activeDays, largestDay)) return 0;
	return min(0.25, max(0.0, share)) * volume14 / 14.0;
}

// Copies of a surplus to add to our shop: up to a week of q in all, counting
// what is already listed. None when q is 0 or the shop's stock is unknown
// (inShop below 0), so nothing is added to a glut.
int smmListingTarget(float qDaily) { return qDaily > 0 ? max(1, ceil(qDaily * kSmmListingDays)) : 0; }
int smmListingQuantity(int surplus, float qDaily, int inShop) {
	return inShop < 0 ? 0 : min(max(0, surplus), max(0, smmListingTarget(qDaily) - inShop));
}

// Marginal sale capacity after existing stock, not the value of an unlimited
// number of copies at one observed sale price. Never assumes market monopoly.
int smmDailyLiquidCapacity(int marketVolume14Days, int horizonDays, float share) {
 return max(0, floor(min(1000000000.0, max(0, marketVolume14Days) / 14.0 * min(30, max(0, horizonDays)) * min(0.25, max(0.0, share)))));
}

// Liquid value of one more copy (docs/daily-script-plan.md 4.2):
// 0.9 x average sale price x L, where L = 1 while the surplus is within
// kSmmGlutDepositDays of q (smmLiquidDailyRate), and that horizon / surplus
// beyond it. Never under autosell; 0 when the average is unknown.
float smmLiquidUnitValue(float average, float qDaily, int surplus, int autosell) {
	if (average <= 0) return 0;
	float horizon = kSmmGlutDepositDays * max(0.0, qDaily);
	float l = horizon <= 0 ? 0.0 : (surplus <= horizon ? 1.0 : horizon / surplus);
	return max(to_float(max(0, autosell)), 0.9 * average * l);
}

int smmDailyLiquidValue(int quantity, int existingStock, int capacity, int salePrice, int autosell) {
 int q = max(0, quantity);
 int liquid = min(q, max(0, capacity - max(0, existingStock)));
 return floor(min(1000000000.0, q * max(0.0, autosell) + liquid * max(0.0, salePrice - max(0, autosell))));
}

// The game grinds sausages only with the grinder in inventory or worn by the
// character. KoLmafia counts a grinder a familiar holds as owned but does not
// take it back before grinding (#506: garbo left it on the Left-Hand Man).
// Returns the familiar to take it from, or none when that is not needed.
familiar smmDailyGrinderHolder(boolean atHand, item [familiar] held, item grinder) {
	if (atHand || grinder == $item[none]) return $familiar[none];
	foreach fam, it in held if (it == grinder) return fam;
	return $familiar[none];
}

boolean smmDailyGrinderAtHand(item grinder) {
	if (item_amount(grinder) > 0) return true;
	foreach sl in $slots[] if (sl != $slot[familiar] && equipped_item(sl) == grinder) return true;
	return false;
}

// Make a sausage grinder usable, taking it off a familiar if one holds it.
// garbo puts it back on its familiar itself the next time it wants it there.
boolean smmDailyReadyGrinder() {
	boolean [item] grinders = $items[Kramco Sausage-o-Matic&trade;, replica Kramco Sausage-o-Matic&trade;];
	foreach grinder in grinders if (smmDailyGrinderAtHand(grinder)) return true;
	foreach grinder in grinders {
		item [familiar] held;
		foreach fam, it in all_familiar_equipped_equipment() held[fam] = it;
		// The familiar that is out may be missing from that list.
		if (my_familiar() != $familiar[none]) held[my_familiar()] = equipped_item($slot[familiar]);
		familiar holder = smmDailyGrinderHolder(false, held, grinder);
		if (holder == $familiar[none]) continue;
		print("Taking the " + grinder + " off " + holder + " to make sausages.", "blue");
		boolean took = holder == my_familiar() ? equip($slot[familiar], $item[none]) : equip(holder, $item[none]);
		if (smmDailyGrinderAtHand(grinder)) return true;
		print("Could not take the " + grinder + " off " + holder + ".", "orange");
	}
	return false;
}
