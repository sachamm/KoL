// smmDaily: the day's task list, and the tasks that are new code.
// See docs/daily-script.md.

import <smmDailyLegacy.ash>
import <smmDailyRealms.ash>
import <smmDailyNew.ash>
import <smmDailyIncome.ash>
import <smmDailyMetrics.ash>
import <smmMeasure.ash>
import <smmGardenLedger.ash>
import <smmCompletion.ash>
import <smmDailyCyber.ash>
import <smmDailyEudora.ash>
import <smmDailyMuffin.ash>
import <smmDailyFreeCrafts.ash>
import <smmDailyWorkshed.ash>
import <smmTargets.ash>
import <smmAuditCalibration.ash>
import <smmRunReserve.ash>
import <smmDailyHalloween.ash>
import <smmDailyCrimbo.ash>
import <smmDailyCrimboLabyrinth.ash>
import <smmDailyCrimboPnl.ash>
import <smmDailyCrimboPickaxe.ash>
import <smmDailyCrimboTower.ash>
import <smmDailyCrimboTammy.ash>
import <smmDailyCrimboClose.ash>
import <smmDailyCrimboShards.ash>
import <smmDailyEventMuseum.ash>
import <smmAsdonLoad.ash>

boolean smmDTPricegunSettings =
	smmDDeclare("pricegunAuditReserve", "3", "minimum live Pricegun requests held for close.report's purchase audit (default 3)");

// ---------------------------------------------------------------------------
// Phase 0: open the day

// Forward declaration so Phase 0 setting warnings can inspect garbo's stash loan ledger (#806).
boolean smmDTGarboStashHasLoans(string rawLedger);

// Problems with the settings the day depends on, one per entry.
string [int] smmDTSettingWarnings() {
	string [int] warnings;
	int voa = get_property("valueOfAdventure").to_int();
	if (get_property("smm.TurnValue") == "")
		warnings[count(warnings)] = "smm.TurnValue is not set, so today's code values a turn at 5000 while valueOfAdventure is " + voa;
	else if (get_property("smm.TurnValue").to_int() != voa)
		warnings[count(warnings)] = "smm.TurnValue is " + get_property("smm.TurnValue") + " but valueOfAdventure is " + voa;
	if (get_property("autoSatisfyWithCloset") == "true")
		warnings[count(warnings)] = "autoSatisfyWithCloset is true, so closeting does not keep items from garbo";
	if (get_property("libramSkillsSoftcore") != "none")
		warnings[count(warnings)] = "libramSkillsSoftcore is not none, so breakfast spends the day's first MP on libram summons";
	if (get_property(kSmmDFencedKey) != "")
		warnings[count(warnings)] = "items are still closeted from an earlier garbo run (smmdaily unfence)";
	if (smmDTGarboStashHasLoans(smmDGet("garboStashItems")))
		warnings[count(warnings)] = "clan stash items are still borrowed from an earlier garbo run (smmdaily reset or garbo returnstash)";
	return warnings;
}

string smmDTCaseFile() { return "smm-daily-case-" + my_id() + ".txt"; }
void smmDTCaseOpen() {
 if (get_property("_smm.daily.caseEpoch") == smmDEpoch()) return;
 int [item] opening = get_display();
 if (!map_to_file(opening, smmDTCaseFile())) abort("smmDaily: could not save opening Display Case counts");
 set_property("_smm.daily.caseEpoch", smmDEpoch());
}
int smmDTMuseumLastCopies;
int smmDTMuseumLastVerified;
boolean smmDTMuseumLastAvailable;
boolean smmDTMuseumLastVerifiedAvailable;

boolean smmDTMuseumRankObservationAvailable(int items, int limit, int fetchFailures) {
 if (items <= 0) return true;
 return limit > 0 && fetchFailures == 0;
}

void smmDTMuseumReport() {
 smmDTMuseumLastCopies = 0;
 smmDTMuseumLastVerified = 0;
 smmDTMuseumLastAvailable = false;
 smmDTMuseumLastVerifiedAvailable = false;
 if (get_property("_smm.daily.caseEpoch") != smmDEpoch()) {
  print("Museum: opening case snapshot missing; no daily rank gains claimed", "orange"); return;
 }
 int [item] opening;
 if (!file_to_map(smmDTCaseFile(), opening)) {
  print("Museum: opening case snapshot unreadable; no daily rank gains claimed", "orange"); return;
 }
 int copies = 0;
 int items = 0;
 int topTen = 0;
 int first = 0;
 int verified = 0; int verifiedTen = 0; int verifiedFirst = 0; int queried = 0; int failedInARow = 0; int fetchFailures = 0;
 int started = smmMuseumNow();
 int limit = min(20, max(0, smmDSettingInt("museumVerifyLookups")));
 string epoch = smmDEpoch();
 string [item,string] evidence;
 foreach it, now in get_display() {
  int gained = now - opening[it];
  if (gained <= 0) continue;
  copies += gained; items += 1;
  SmmMuseumGoal goal = smmMuseumBounds(smmMuseumCachedCollection(it), my_name(), 11);
  if (goal.known && opening[it] < goal.tenth && now >= goal.tenth) topTen += 1;
  if (goal.known && opening[it] < goal.first_minimum && now >= goal.first_minimum) first += 1;
  boolean fetched = false;
  // Two failures in a row: the site is down, the rest stays unverified.
  if (queried < limit && failedInARow < 2) {
   smmDRequireEpoch(epoch);
   fetched = smmMuseumFetch(it);
   queried += 1;
   if (!fetched) fetchFailures += 1;
   failedInARow = fetched ? 0 : failedInARow + 1;
   smmDRequireEpoch(epoch);
  }
  SmmMuseumEntry entry = smmMuseumEntry(it);
  int rank = smmDailyVerifiedRank(fetched, entry.checked, started, now, entry.mine, entry.my_rank);
  if (rank > 0) { verified += 1; if (rank <= 10) verifiedTen += 1; if (rank == 1) verifiedFirst += 1; }
  evidence[it,"opening"] = opening[it]; evidence[it,"closing"] = now;
  evidence[it,"queried"] = fetched; evidence[it,"checked"] = entry.checked;
  evidence[it,"pageCount"] = entry.mine; evidence[it,"verifiedRank"] = rank;
  evidence[it,"coverage"] = rank > 0 ? "fresh matching Museum row" : "unverified: request failed, budget exhausted or Museum count differs";
  print("Museum: confirmed case +" + gained + " " + it + " (" + opening[it] + " -> " + now + ")"
   + (rank > 0 ? ", current Museum rank " + rank : ", current Museum rank UNVERIFIED")
   + (goal.known ? ", short of cached top ten " + max(0, goal.tenth - now) + ", #1 " + max(0, goal.first_minimum - now) : ", ranking unknown"));
 }
 smmDTMuseumLastCopies = copies;
 smmDTMuseumLastVerified = verified;
 smmDTMuseumLastAvailable = true;
 smmDTMuseumLastVerifiedAvailable = smmDTMuseumRankObservationAvailable(items, limit, fetchFailures);
 print("Museum: confirmed " + copies + " added copies across " + items + " items; crossed " + topTen + " top-ten and " + first
  + " #1 thresholds against cached competitors. Refresh ranks to confirm current standings.", "blue");
 print("Museum: fresh matching rows " + verified + "/" + items + "; current top ten " + verifiedTen + ", #1 " + verifiedFirst
  + "; " + queried + " requests. These current positions do not establish a daily rank gain.", "blue");
 if (!map_to_file(evidence, "smm-daily-museum-" + my_id() + "-" + smmGameDate() + ".txt"))
  abort("smmDaily: could not write the Museum standing evidence");
 print("Collection loss: committed " + get_property("_smm.grind.collectionCommitted") + " / " + dailyGrindCollectionBudget()
  + "; observed opportunity loss " + get_property("_smm.grind.collectionLoss"), "blue");
}

void smmDTOpen() {
 smmDTCaseOpen();
	smmTGDayOpen(smmDEpoch()); // the target register's all-source daily rate
	smmSpendDayStart(); // opening Meat for the day's spending budget, before anything is earned or bought
 smmIncomeOpen(smmSpendLiquidMeat(), get_property(kSmmSpendStartKey).to_int(), smmDTodaysLog());
	foreach i, warning in smmDTSettingWarnings() {
		print("smmDaily: " + warning + ".", "orange");
		smmDLog("day.open", "NOTE", warning);
	}
	// git update can bring new shared settings after they were last applied
	boolean unused = cli_execute(smmDSettingBool("applyPrefs") ? "smmPrefs apply" : "smmPrefs check");
	smmDLog("day.open", "NOTE", "opening Meat " + get_property(kSmmSpendStartKey) + ", " + my_adventures() + " adventures, profile " + smmDSetting("profile"));
}

boolean smmDTSettings =
	smmDDeclare("applyPrefs", "true", "day.open runs smmPrefs apply (true) or only smmPrefs check (false)");

// ---------------------------------------------------------------------------
// Phase 1: MP before anything casts

string smmDTTestBreakfast; // only used by the engine's offline test mode
boolean smmDTBreakfastConfirmed() {
 return smmDGet("breakfastCompleted") == "true" && smmDGet("_smm.daily.breakfastDeferred") != "true";
}
// A breakfast that does not confirm its summons is a shortfall, not a failure
// (#419): mp.bootstrap stays open without spending a critical attempt (its
// done test, smmDTBootstrapDone, is still false), and the next run repeats it.
// Two unconfirmed summons used to exhaust mp.bootstrap and skip the day's
// diet and garbo. A failed breakfast command is the same shortfall.
string kSmmDTBreakfastShort = "breakfast did not confirm its configured summons; mp.bootstrap stays open and the next run repeats it (check MP and settings)";
void smmDTBreakfast() {
 if (smmDTBreakfastConfirmed()) return;
 smmDRequireActiveDay();
 string problemBefore = smmDTaskProblem;
 boolean ok;
 if (smmDTestMode) {
  if (smmDTTestBreakfast == "") abort("breakfast test callback is required");
  ok = smmDCallBool(smmDTTestBreakfast);
 } else ok = smmDCommand("breakfast");
 smmDRequireActiveDay();
 if (ok && smmDGet("breakfastCompleted") == "true") smmDSet("_smm.daily.breakfastDeferred", "false");
 else {
  smmDTaskProblem = problemBefore; // not smmDCommand's "command failed": a shortfall
  // stays unconfirmed even when the command failed after setting breakfastCompleted
  smmDSet("_smm.daily.breakfastDeferred", "true");
  print("smmDaily: " + kSmmDTBreakfastShort, "orange");
 }
}

// Run reserves: buy every item the run uses up to what one run uses, before
// any task uses them (Sacha, 2026-12-14; data/smm-run-reserve.txt).
// Reserve stock is operating spend for the run itself, so it does not wait
// for the day's spending allowance. The no-buy fence applies, and each mall
// copy costs at most 2x the mall price, 2x the average sale price and any item
// cap (smmRunReserveCap, #424).
void smmDTReserveStock() {
	boolean fenced = get_property("smm.daily.buyFence") != "";
	if (fenced) print("reserve.stock: no-buy fence active; closeted copies are taken out, nothing is bought (run smmdaily reset if a crash left it)", "orange");
	foreach it, reserve in smmRunReserves() {
		if (!smmRunReserveBuys(it)) continue;
		// taking closeted copies out spends nothing, so it happens even under the fence
		int fromCloset = smmRunReserveFromCloset(item_amount(it), closet_amount(it), reserve);
		if (fromCloset > 0 && !take_closet(fromCloset, it))
			print("reserve.stock: could not take " + fromCloset + " " + it + " out of the closet", "orange");
		int onHand = item_amount(it); // fights use inventory only
		int short = smmRunReserveShortfall(onHand, reserve);
		if (short < 1 || fenced) continue;
		if (!it.tradeable) {
			print("reserve.stock: " + it + " is short by " + short + " and cannot be bought", "orange");
			continue;
		}
		// Pay only the fixed price at NPC stores.
		boolean npc = npc_price(it) > 0;
		int price = npc ? npc_price(it) : mall_price(it);
		if (price <= 0) {
			print("reserve.stock: " + it + " is " + short + " short; no current mall price", "orange");
			continue;
		}
		// Mall rows: twice the mall price, twice the average sale price and the item cap (#424).
		float average = npc ? 0.0 : smmSpendAveragePrice(it);
		int itemCap = smmRunReserveItemCap(it);
		int cap = npc ? price : smmRunReserveCap(price, average, itemCap);
		if (cap < price) {
			print("reserve.stock: " + it + " is " + short + " short; mall price " + price + " is above its cap " + cap
				+ " (" + smmRunReserveCapWhy(price, average, itemCap) + ")", "orange");
			continue;
		}
		int got = buy(short, it, cap);
		print("reserve.stock: " + it + ": had " + onHand + ", reserve " + reserve + ", bought " + got + " at up to " + cap + " Meat"
			+ (got < short ? " (" + (short - got) + " still short)" : ""), got < short ? "orange" : "blue");
	}
	string missing = "";
	foreach it, reserve in smmRunReserves()
		if (smmRunReserveBuys(it) && !smmRunReserveInInventory(item_amount(it), closet_amount(it), it.tradeable, reserve))
			missing += (missing == "" ? "" : ", ") + it + " " + item_amount(it) + "/" + reserve;
	if (missing != "") smmDTaskProblem = "run reserves still short (see the orange reserve.stock lines): " + missing;
}

// mp.bootstrap is done once it has run today and breakfast is confirmed. The
// run marker keeps the done test false before the first run, so a breakfast
// confirmed at login still gets its MP restore.
string kSmmDTBootstrapRanKey = "_smm.daily.bootstrapRan";
boolean smmDTBootstrapDone() {
 return smmDGet(kSmmDTBootstrapRanKey) == smmDEpoch() && smmDTBreakfastConfirmed();
}

// Gear is left as it is: the floor is capped at the MP the current outfit
// holds, and second breakfast dresses for the day straight afterwards.
void smmDTBootstrap() {
	boolean unused;
	int before = my_mp();
	int target = smmDMpTarget();
	smmDFreeMP(target);
	// Breakfast summons that failed for lack of MP: KoLmafia's breakfast casts
	// only what still has casts left, so running it again is the repair.
	if (smmDGet("breakfastCompleted") != "true" || smmDGet("_smm.daily.breakfastDeferred") == "true") {
		smmDTBreakfast();
		smmDFreeMP(target);
	}
	string note = "MP " + before + " to " + my_mp() + " (floor " + target + ", maximum " + my_maxmp() + "), breakfastCompleted=" + get_property("breakfastCompleted");
	smmDLog("mp.bootstrap", "NOTE", note);
	smmDSet(kSmmDTBootstrapRanKey, smmDEpoch());
	if (!smmDMpWorthRestoring(my_maxmp()))
		print("smmDaily: maximum MP is only " + my_maxmp() + ", so no free restore was spent. Something is holding it down: check the outfit and effects.", "orange");
	else if (my_mp() < target)
		print("smmDaily: MP is " + my_mp() + ", under the floor of " + target + ", and the free restores are used up.", "orange");
}

// ---------------------------------------------------------------------------
// Phase 1: the diet. diet.ash plans the whole day; each run buys and consumes
// one part of it. "yes" answers its question (it asks before buying).

string smmDTDietCommand(string part) {
	return "call diet.ash " + part + " yes";
}

int smmDTYachtzeeReservedCost();
int smmDTStopPoint(string stored);

// Remaining committed Museum turns: 0 once no executable t.museum task is pending.
int smmDTMuseumTurnsRemainingFrom(int cap, int used, boolean anyPending, int demand, boolean hasOpenDemand) {
	int rem = max(0, cap - max(0, used));
	if (!anyPending || rem <= 0) return 0;
	return hasOpenDemand ? rem : min(rem, max(0, demand));
}

// Adventures to keep above garboLeaveTurns so deferred Museum grinds pass
// smmDEngineBlock's admission gate while Museum budget remains (#406 P2): once
// prior Museum tasks spend at most rem - 1 turns, one more task can still be
// admitted and needs up to maxNeed turns above garboLeaveTurns.
int smmDTMuseumProtectedTurnsFrom(int cap, int used, boolean anyPending, int demand, int maxNeed, boolean hasOpenDemand) {
	int rem = max(0, cap - max(0, used));
	if (!anyPending || rem <= 0) return 0;
	if (maxNeed > 0) {
		int last = rem - 1 + maxNeed;
		return hasOpenDemand ? max(rem, last) : min(max(0, demand), last);
	}
	return hasOpenDemand ? rem : min(rem, max(0, demand));
}

int smmDTMuseumTurnsRemainingNow() {
	int rem = max(0, smmDSettingInt("museumTurns") - smmDMuseumTurnsUsed());
	if (rem <= 0) return 0;
	boolean anyPending = false;
	boolean hasOpen = false;
	int demand = 0;
	foreach i, t in smmDTasks {
		string mode = smmDConfiguredMode(t);
		if (!t.museum || !smmDTaskPending(t.id) || (mode != "on" && mode != "legacy")) continue;
		if (t.ready_fn != "" && smmDCallString(t.ready_fn) != "") continue;
		anyPending = true;
		int need = t.need_fn != "" ? smmDCallInt(t.need_fn) : t.need;
		if (need > 0) demand += need;
		else hasOpen = true;
	}
	return smmDTMuseumTurnsRemainingFrom(smmDSettingInt("museumTurns"), smmDMuseumTurnsUsed(), anyPending, demand, hasOpen);
}

int smmDTMuseumProtectedTurnsNow() {
	int cap = smmDSettingInt("museumTurns");
	int used = smmDMuseumTurnsUsed();
	if (cap - max(0, used) <= 0) return 0;
	boolean anyPending = false;
	boolean hasOpen = false;
	int demand = 0;
	int maxNeed = 0;
	foreach i, t in smmDTasks {
		string mode = smmDConfiguredMode(t);
		if (!t.museum || !smmDTaskPending(t.id) || (mode != "on" && mode != "legacy")) continue;
		if (t.ready_fn != "" && smmDCallString(t.ready_fn) != "") continue;
		anyPending = true;
		int need = smmDTaskNeed(t);
		if (need > 0) {
			demand += need;
			if (need > maxNeed) maxNeed = need;
		} else hasOpen = true;
	}
	return smmDTMuseumProtectedTurnsFrom(cap, used, anyPending, demand, maxNeed, hasOpen);
}

int smmDTDietAvailTurnsFrom(int adventures, boolean labPending, int protectedTurns, int stopAt) {
	return adventures - (labPending ? max(0, protectedTurns) : max(0, stopAt));
}

boolean smmDTDietUsesPlanStop(boolean labPending, string part) {
	return !labPending && !contains_text(part, "fillBase") && !contains_text(part, "finish");
}

int smmDTDietHallowPerAdvFrom(boolean halloweenOn, string readyWhy, float blockValue, int turnValue) {
	return (halloweenOn && readyWhy == "" && blockValue / 5.0 > turnValue) ? (blockValue / 5.0).to_int() : 0;
}

int smmDTProtectedTurnsFrom(int museumRem, int otherRem, int garboKeep, int leaveTurns) {
	return max(0, museumRem) + max(0, otherRem) + max(0, garboKeep) + max(0, leaveTurns);
}
int smmDTProtectedTurnsFrom(int museumRem, int garboKeep, int leaveTurns) {
	return smmDTProtectedTurnsFrom(museumRem, 0, garboKeep, leaveTurns);
}

boolean smmDTCrimboDeferrable(string id, int phase, boolean spendsTurns);

// Turns the other tasks moved behind the labyrinth still need (#401): each
// pending, ready phase-3 grind outside the Museum count (champagne, dolphin,
// etc.; fishing stays ahead of the labyrinth so yesterday's expiring Fishy is
// not ticked away) its need, and the completion phase what is left of
// smm.daily.completionTurns when one of its fights is pending and ready.
int smmDTOtherDeferredTurnsFrom(int grindNeed, boolean completionDue, int completionCap, int completionUsed) {
	return max(0, grindNeed) + (completionDue ? max(0, completionCap - max(0, completionUsed)) : 0);
}

int smmDTOtherDeferredTurnsNow() {
	int grindNeed = 0;
	boolean completionDue = false;
	foreach i, t in smmDTasks {
		if (t.museum || !smmDTCrimboDeferrable(t.id, t.phase, smmDSpendsTurns(t)) || !smmDTaskPending(t.id)) continue;
		if (t.ready_fn != "" && smmDCallString(t.ready_fn) != "") continue;
		if (t.phase == 4) completionDue = true;
		// A grind with no declared need still needs one adventure above
		// garboLeaveTurns to pass the engine's turn gate (split review P2).
		else grindNeed += max(1, smmDTaskNeed(t));
	}
	return smmDTOtherDeferredTurnsFrom(grindNeed, completionDue, smmDSettingInt("completionTurns"), smmDGet(kSmmCTurnsKey).to_int());
}

int smmDTProtectedTurnsNow() {
	return smmDTProtectedTurnsFrom(smmDTMuseumProtectedTurnsNow(), smmDTOtherDeferredTurnsNow(), smmDCGarboKeep(), smmDSettingInt("garboLeaveTurns"));
}

// ---------------------------------------------------------------------------
// Crimbo-day order (plan 1.4, #391). On 2026-12-19 and 12-20 nep and the Daily
// Dungeon aborted before the labyrinth, the day's income, and the run never
// reached it. On a day the labyrinth will run, the turn-spending grinds and
// completion tasks (phases 3 and 4) run after crimbo.labyrinth instead, except
// fishing, which stays ahead so yesterday's expiring Fishy turns are spent
// before the labyrinth's paid turns tick the effect down (#406).
// forced.nc, yachtzee.access, sword.seed and diet.pregarbo keep their places
// before crimbo.freekills and garbo: they share free-kill preferences and
// "before garbo" contracts. The labyrinth leaves smmDTProtectedTurnsNow() for
// the tasks it moved: the Museum turns still committed (a W4.5 deferral of the
// Museum grinds is not recorded, so they are kept), the other grinds' needs and
// the completion budget left; whatever they leave goes to garbo.final.
// Only with crimboFirst (#401): otherwise garbo barfs before the labyrinth and
// keeps only crimboGarboTurns, which does not hold the moved tasks' turns, so
// every task keeps its place.
string kSmmDTCrimboAnchor = "crimbo.labyrinth";

boolean smmDTCrimboDeferrable(string id, int phase, boolean spendsTurns) {
	return (phase == 3 || phase == 4) && spendsTurns && id != "fishing";
}

boolean smmDTCrimboOrderDayFrom(boolean crimboFirst, boolean labPending, boolean labKnown, string trial, string stopWhy) {
	return crimboFirst && labPending && labKnown && trial == "true" && stopWhy == "";
}

// Tests only: stands in for a KoLmafia without the Endless Hell Labyrinth (CI's jar before r29555).
boolean smmDTTestLabyrinthKnown = false;
boolean smmDTCrimboOrderDay() {
	boolean known = smmDCLLocation() != $location[none] || (smmDTestMode && smmDTTestLabyrinthKnown);
	return smmDTCrimboOrderDayFrom(smmDSettingBool("crimboFirst"), smmDTaskPending(kSmmDTCrimboAnchor), known,
		smmDGet(kSmmDCTrialKey), smmDGet(kSmmDCLStopKey));
}

string smmDTDeferredAfter(string id) {
	if (!(smmDTaskIndex contains id)) return "";
	SmmDTask t = smmDTasks[smmDTaskIndex[id]];
	if (!smmDTCrimboDeferrable(t.id, t.phase, t.spends_turns)) return "";
	return smmDTCrimboOrderDay() ? kSmmDTCrimboAnchor : "";
}

// Whether a task a run already moved behind the labyrinth today is still pending
// (kSmmDDeferredKey). A labyrinth stop set after the move (a failed log write, a
// lost map) ends the Crimbo order, but the moved tasks still run after the
// labyrinth's place, after garbo: their turns stay protected (split review P2).
boolean smmDTDeferredPendingNow() {
	foreach i, id in split_string(smmDGet(kSmmDDeferredKey), ",")
		if (id != "" && (smmDTaskIndex contains id) && smmDTaskPending(id)) return true;
	return false;
}
boolean smmDTProtectingDeferred() { return smmDTCrimboOrderDay() || smmDTDeferredPendingNow(); }

// The protected turns read the moved tasks' ready tests. The labyrinth asks for
// them several times a turn, so they are worked out once a turn: a task that
// becomes ready or unavailable counts from the next turn (second pre-review P2).
// The logged-out tests stand in for the turn and adventure counters (>= 0).
int smmDTProtectedCache = -1;
string smmDTProtectedCacheKey = "";
int smmDTTestTurnsPlayed = -1;
int smmDTTestAdventures = -1;
int smmDTTurnsPlayedNow() { return smmDTestMode && smmDTTestTurnsPlayed >= 0 ? smmDTTestTurnsPlayed : total_turns_played(); }
int smmDTAdventuresNow() { return smmDTestMode && smmDTTestAdventures >= 0 ? smmDTTestAdventures : my_adventures(); }
int smmDTDeferredProtectedTurns() {
	if (!smmDTProtectingDeferred()) return 0;
	string key = smmDMuseumTurnsUsed() + "|" + smmDGet(kSmmCTurnsKey).to_int() + "|" + smmDTTurnsPlayedNow() + "|" + smmDTAdventuresNow();
	if (smmDTProtectedCache < 0 || smmDTProtectedCacheKey != key) {
		smmDTProtectedCache = smmDTProtectedTurnsNow();
		smmDTProtectedCacheKey = key;
	}
	return smmDTProtectedCache;
}

// Mandatory cumulative daily diet budget cap on active Crimbo-first days (D.3).
// Non-Crimbo days omit budget= completely so behavior matches origin/main.
int smmDCDietBudgetCapNow(int reservedOp) {
	int cfg = get_property("smm.diet.budget") != "" ? get_property("smm.diet.budget").to_int() : 1000000;
	int spent = get_property("_smm.diet.spent").to_int();
	return smmDCDietBudgetCap(cfg, spent, smmSpendStarted(), smmSpendBudget(),
		my_meat(), smmDSettingInt("meatReserve"), reservedOp, smmDSettingInt("crimboMuseumAllowanceFloor"));
}

int smmDCDietBudgetCapNow() {
	return smmDCDietBudgetCapNow(smmDTYachtzeeReservedCost());
}

// Tests only: allow offline grid-fallback execution on a KoLmafia that lacks the labyrinth.
boolean smmDTTestActiveDietDay = false;
string smmDTTestDietValArgs = "";
string smmDTTestTailXArg = "";

// On Halloween, when a trick-or-treat block beats the turn value, the diet
// plans with the block's value per adventure (smmDailyHalloween.ash).
// On active Crimbo-first days, attach Crimbo valuation args (D.1/D.2) and the
// mandatory cumulative budget cap (D.3) across all four diet calls.
string smmDTDietRunFor(string part, boolean crimboCurve) {
	string args = part + smmDHDietArgs();
	if (smmDCLActiveDietDay() || (smmDTestMode && smmDTTestActiveDietDay)) {
		int hallowPerAdv = (isHalloween() && smmDHDayOn() && smmDHReady() == "")
			? smmDTDietHallowPerAdvFrom(true, "", smmDHBlockValue(), smmDCTurnValue()) : 0;
		boolean labPending = smmDTaskPending("crimbo.labyrinth");
		boolean usePlanStop = smmDTDietUsesPlanStop(labPending, part);
		int avail = usePlanStop ? my_adventures()
			: smmDTDietAvailTurnsFrom(my_adventures(), labPending, smmDTProtectedTurnsNow(), smmDTStopPoint(get_property("_smm.diet.stopAt")));
		int reservedOp = smmDTYachtzeeReservedCost();
		string valArgs = crimboCurve
			? ((smmDTestMode && smmDTTestDietValArgs != "") ? smmDTTestDietValArgs : smmDCDietValuationArgs(part, avail, hallowPerAdv, reservedOp))
			: "";
		args += valArgs;
		if (usePlanStop && contains_text(valArgs, "curve=")) args += " useplanstop=1";
		args += " budget=" + smmDCDietBudgetCapNow(reservedOp);
		args += (smmDTestMode && smmDTTestTailXArg != "") ? smmDTTestTailXArg : smmDCDietTailXArgNow();  // plan 2.7: the spice melange rule
	}
	if (smmDCLSwitch(kSmmDCSwitchDietGems)){string sa=smmDCDietStoreArgsNow();if (sa!="") smmDLog("diet","NOTE","diet store rows:"+sa);args+=sa;}
	return smmDTDietCommand(args);
}
string smmDTDietRun(string part) { return smmDTDietRunFor(part, true); }

// Plan 1.7 (#391): when the Crimbo curve's grid finds no valid candidate, the
// diet plans again once with the single turn value and live prices instead of
// leaving the day without a diet. The budget cap still applies.
string kSmmDTGridNoCandidate = "failed:grid_no_valid_candidate";
boolean smmDTDietGridFallbackFrom(string status, string command) {
	return status == kSmmDTGridNoCandidate && contains_text(command, "curve=");
}

boolean smmDTOrgansFull() {
	return my_fullness() >= fullness_limit() && my_inebriety() >= inebriety_limit() && my_spleen_use() >= spleen_limit();
}

string smmDTDietReady() {
	if (my_inebriety() > inebriety_limit()) return "overdrunk";
	return smmDTOrgansFull() ? "the organs are full" : "";
}

string smmDTParseDietRunStatus(string raw, string expectedToken) {
	if (expectedToken == "" || raw == "") return "failed:missing_status";
	string prefix = expectedToken + "|";
	if (!raw.starts_with(prefix)) return "failed:stale_or_mismatched_token";
	string status = raw.substring(length(prefix));
	return (status == "ok" || status.starts_with("failed:")) ? status : "failed:malformed_status";
}
string smmDTDietEarlyProblem(string taskName, string status) {
	if (status == "ok") return "";
	return taskName + " failed (" + (status.starts_with("failed:") ? status.substring(7) : status) + ")";
}
void smmDTDietRunEarly(string taskName, string part) {
	string tok = smmDEpoch() + "|" + now_to_int() + "|" + taskName;
	smmDSet("_smm.diet.runToken", tok); smmDSet("_smm.diet.runStatus", "failed:uninitialized");
	smmPricegunFlush();
	string command = smmDTDietRun(part);
	boolean unused = smmDCommand(command);
	if (smmDTaskProblem != "" || smmDStopRun != "") return;
	string status = smmDTParseDietRunStatus(smmDGet("_smm.diet.runStatus"), tok);
	if (smmDTDietGridFallbackFrom(status, command)) {
		smmDLog(taskName, "NOTE", "the Crimbo diet grid found no valid candidate; planning again with the single turn value and live prices (plan 1.7)");
		smmDSet("_smm.diet.runStatus", "failed:uninitialized");
		unused = smmDCommand(smmDTDietRunFor(part, false));
		if (smmDTaskProblem != "" || smmDStopRun != "") return;
		status = smmDTParseDietRunStatus(smmDGet("_smm.diet.runStatus"), tok);
	}
	string prob = smmDTDietEarlyProblem(taskName, status);
	if (prob != "") smmDTaskProblem = prob;
}

void smmDTDiet() {
	smmDTDietRunEarly("diet", "execute fillBase");
}

// Pre-garbo diet fill: cast ready Sweat Out Some Booze, fill any remaining
// base organ space and consume available phase 2 turngen (chocolates, tofu,
// sausages, Ancestral Recall) before garbo runs, so garbo does not collide
// with diet.ash's planned resources without ever blocking garbo itself.
string smmDTDietPreGarboReady() {
	if (my_inebriety() > inebriety_limit()) return "overdrunk";
	return "";
}

void smmDTDietPreGarbo() {
	smmDTDietRunEarly("diet.pregarbo", "turngen fillBase sweat");
}

// ---------------------------------------------------------------------------
// Phase 2: daily deeds that cost no adventures. dailyDeedsAdv() ran the four
// of them blind and the engine marked the task done whatever came back. Here
// each runs only while the game shows it unfinished, and the task stays open
// (retried up to smm.daily.maxAttempts) until all of them are done.

boolean [item] kSmmDTPokeItems = $items[amulet coin, luck incense, muscle band, razor fang, shell bell, smoke ball];

boolean smmDTDeedGardenDone() {
 // the garden schedule (smmGarden.ash) owns the slot when the IoTM route is on
 if (my_garden_type() != "grass" || smmIREnabled()) return true;
 foreach it in kSmmDTPokeItems if (available_amount(it) > 0) return true;
 return false;
}

// grindJellyWithEnemyReplacement's own stop test: three jellies, and the
// Powerful Glove's replacements spent when there is a glove.
boolean smmDTDeedJellyDone() {
 if (!have_familiar($familiar[Space Jellyfish])) return true;
 int gloveLeft = available_amount($item[Powerful Glove]) > 0 ? 10 - ceil(get_property("_powerfulGloveBatteryPowerUsed").to_int() / 10.0) : 0;
 return get_property("_spaceJellyfishDrops").to_int() >= 3 && gloveLeft <= 0;
}

boolean smmDTDeedLovDone() {
 return get_property("_loveTunnelUsed") == "true" || get_property("loveTunnelAvailable") != "true";
}

string smmDTDeedsLeft(boolean garden, boolean jelly, boolean pirate, boolean lov) {
 string left = "";
 if (!garden) left += ", the garden's familiar item";
 if (!jelly) left += ", space jellyfish";
 if (!pirate) left += ", li'l pirate costume";
 if (!lov) left += ", the LOV Tunnel";
 return left == "" ? "" : left.substring(2);
}

string smmDTDeedsLeftNow() {
 return smmDTDeedsLeft(smmDTDeedGardenDone(), smmDTDeedJellyDone(), available_amount($item[li'l pirate costume]) > 0,
  smmDTDeedLovDone());
}

string smmDTDeedsReadyFrom(boolean overdrunk) {
	return overdrunk ? "overdrunk" : "";
}

string smmDTDeedsReady() { return smmDTDeedsReadyFrom(isOverdrunk()); }

boolean smmDTDeedsDone() { return smmDTDeedsLeftNow() == ""; }

void smmDTDeeds() {
 if (!smmDTDeedGardenDone()) grind_poke_familiar_items();
 if (!smmDTDeedJellyDone()) grindJellyWithEnemyReplacement(true, true, $item[cold jelly], true); // also the ninja costume
 if (available_amount($item[li'l pirate costume]) <= 0) grindTotCostume($item[li'l pirate costume]);
 if (!smmDTDeedLovDone()) LOVadv($item[LOV Earrings], $effect[Wandering Eye Surgery], $item[LOV Echinacea Bouquet]);
 string left = smmDTDeedsLeftNow();
 if (left != "") print("smmDaily: daily deeds still unfinished: " + left + ". The task stays open for the next run.", "orange");
 // the ninja costume is a chance drop of the jelly fights, never a reason to repeat them
 if (available_amount($item[li'l ninja costume]) <= 0) print("smmDaily: no li'l ninja costume today.", "orange");
}

// ---------------------------------------------------------------------------
// Phase 3: the workshed. The old code asserted twice, so a short fuel tank
// aborted the whole day. Here a shortfall leaves the installed workshed in
// place and fails only this task (smmDLWorkshed sets a task problem, #418),
// and the rest of the day goes on. The task has no done test of its own: the
// preferred workshed comes from the owned-workshed comparison, not always the
// model train set.

int smmDTAsdonGoal(string setting) {
 return setting == "" ? 600 : max(1, setting.to_int());
}

boolean smmDTWorkshedDone() { return get_workshed() == $item[model train set]; }

void smmDTWorkshed() { smmDLWorkshed(); }

// ---------------------------------------------------------------------------
// Phase 5: forced noncombats, before garbo

// Fiesta Exits the Cincho de Mayo can still pay for: what is left of today's
// Cinch, plus what the free rests left would refill (30 for each of the first
// five rests, 5 less for each one after, never under 5). 60 Cinch an exit.
int smmDTCinchRestore(int restNumber) {
	return smmDLCinchRestore(restNumber);
}

int smmDTFiestaExitsLeft(int cinchUsed, int cinchoRests, int restsLeft) {
	return smmDLFiestaExitsLeft(cinchUsed, cinchoRests, restsLeft);
}

int smmDTForcedNoncombatsLeft() {
	int left = 0;
	if (available_amount($item[Jurassic Parka]) > 0) left += max(0, 5 - get_property("_spikolodonSpikeUses").to_int());
	if (available_amount($item[McHugeLarge left ski]) > 0) left += max(0, 3 - get_property("_mcHugeLargeAvalancheUses").to_int());
	if (available_amount($item[Cincho de Mayo]) > 0)
		left += smmDTFiestaExitsLeft(get_property("_cinchUsed").to_int(), get_property("_cinchoRests").to_int(),
			max(0, total_free_rests() - get_property("timesRested").to_int()));
	if (smmDNBIsNoBarfNow()) left += smmDNBExtraForcedNoncombatsLeft();
	return left;
}

// Phase 5: Spring Break Beach access for garbo's built-in Yachtzee quest.
// Runs BEFORE forced.nc so forced.nc only defers once Spring Break Beach is
// confirmed open; if access fails or is fenced, forced.nc falls back to Shadow Rift.
boolean smmDTYachtzeeAccessDone() {
	return smmDGet("sleazeAirportAlways") == "true" || smmDGet("_sleazeAirportToday") == "true";
}

// Why the day's garbo runs nobarf, for the Yachtzee plan (smmDLYachtzeeNobarfGate,
// #174, #177): every way smmDTGarbo comes to it. A labyrinth day; the map down on
// one (smmDCLMapHoldNow, when smmDCLabyrinthDay has no targets to count); or nobarf
// in smm.daily.garboArgs, as on 2026-12-19.
boolean smmDTTestYachtzeeLabyrinthDay; // tests only: stands in for smmDCLabyrinthDay
boolean smmDTTestYachtzeeMapHold; // tests only: stands in for smmDCLMapHoldNow
string smmDTYachtzeeNobarfWhy() {
	boolean labyrinth = smmDTestMode ? (smmDTTestYachtzeeLabyrinthDay || smmDTTestYachtzeeMapHold)
		: (smmDCLabyrinthDay() || smmDCLMapHoldNow());
	if (labyrinth) return kSmmDLYachtzeeLabyrinthWhy;
	return smmDCSHasNoBarfFrom(smmDSetting("garboArgs")) ? kSmmDLYachtzeeArgsWhy : "";
}
boolean smmDTYachtzeeNobarfHook = smmDLYachtzeeSetNobarfFn("smmDTYachtzeeNobarfWhy");

string smmDTNoBarfWhy() {
	// The pending task disappears before nightcap.before and the garbo.final spend-down.
	boolean labyrinth = smmDLabyrinthDayMarked() || (smmDTestMode ? smmDTTestYachtzeeLabyrinthDay : smmDCLabyrinthDay());
	boolean mapHold = smmDTestMode ? smmDTTestYachtzeeMapHold : smmDCLMapHoldNow();
	boolean argsNoBarf = smmDCSHasNoBarfFrom(smmDSetting("garboArgs"));
	boolean halloween = !smmDTestMode && isHalloween() && smmDHDayOn() && smmDHBlock(smmDSettingInt("halloweenBlocks")) == "";
	return smmDNBNoBarfReason(labyrinth, mapHold, argsNoBarf, halloween);
}
boolean smmDTNoBarfHook = smmDNBSetNoBarfFn("smmDTNoBarfWhy");

// KoL starts no fight, free or not, with 0 adventures, and preAdventureChecks
// aborts the run there (2026-12-17, after the day's turns were spent by hand
// in the Crimbo labyrinth). Wait for adventures instead.
string smmDTForcedAdventureBlock(int adventures) {
	return adventures <= 0 ? "no adventures left: even the free Shadow Rift fights need one" : "";
}

string smmDTForcedReady() {
	if (smmDTForcedNoncombatsLeft() <= 0) return "no spikes, Avalanches or Fiesta Exits left";
	string noAdventures = smmDTForcedAdventureBlock(my_adventures());
	if (noAdventures != "") return noAdventures;
	SmmDLYachtzeePlan yachtzee = smmDLYachtzeePlanNow();
	if (smmDLYachtzeeDeferForcedNc(yachtzee.active, smmDTYachtzeeAccessDone()))
		return "deferring forced noncombats to garbo Yachtzee (" + yachtzee.reason + ")";
	if (available_amount($item[closed-circuit pay phone]) <= 0) return "no closed-circuit pay phone for Rufus's quest";
	return "";
}

string smmDTYachtzeeAccessReady() {
	if (smmDTYachtzeeAccessDone()) return "Spring Break Beach is already open";
	SmmDLYachtzeePlan yachtzee = smmDLYachtzeePlanNow();
	if (!yachtzee.active) return yachtzee.reason;
	if (!yachtzee.needTicket) return "Spring Break Beach is already open";
	if (smmDLYachtzeeSpareTickets() <= 0 && smmSpendStarted() && smmSpendBudget() < ceil(yachtzee.ticketCost))
		return "shared spending allowance (" + smmSpendBudget() + ") cannot fund Spring Break Beach ticket (" + round(yachtzee.ticketCost) + ")";
	return "";
}

// Operating reserve for a pending Spring Break Beach ticket when yachtzee.access
// is configured on, has not failed today, is eligible, and has no spare ticket on hand (Workstream D.3).
int smmDTYachtzeeReservedCostFrom(string mode, boolean failedToday, boolean accessDone, string readyWhy, int spareTickets, boolean active, boolean needTicket, float ticketCost) {
	if (mode != "on" || failedToday || accessDone || readyWhy != "" || spareTickets > 0 || !active || !needTicket) return 0;
	return max(0, ceil(ticketCost));
}

int smmDTYachtzeeReservedCostFrom(boolean accessDone, string readyWhy, int spareTickets, boolean active, boolean needTicket, float ticketCost) {
	return smmDTYachtzeeReservedCostFrom("on", false, accessDone, readyWhy, spareTickets, active, needTicket, ticketCost);
}

int smmDTYachtzeeReservedCost() {
	if (!(smmDTaskIndex contains "yachtzee.access")) return 0;
	string mode = smmDConfiguredMode(smmDTasks[smmDTaskIndex["yachtzee.access"]]);
	boolean failedToday = smmDGet("_smm.daily.failed.yachtzee.access") == smmDEpoch();
	if (mode != "on" || failedToday) return 0;
	if (smmDTYachtzeeAccessDone()) return 0;
	string why = smmDTYachtzeeAccessReady();
	if (why != "") return 0;
	SmmDLYachtzeePlan yachtzee = smmDLYachtzeePlanNow();
	return smmDTYachtzeeReservedCostFrom(mode, failedToday, false, why, smmDLYachtzeeSpareTickets(), yachtzee.active, yachtzee.needTicket, yachtzee.ticketCost);
}

string smmDTYachtzeeTicketSource(int inv, int closet, int storage, boolean canWithdrawStorage) {
	if (inv > 0) return "inventory";
	if (closet > 0) return "closet";
	if (canWithdrawStorage && storage > 0) return "storage";
	return "";
}

void smmDTYachtzeeAccess() {
	if (smmDTYachtzeeAccessDone()) return;
	SmmDLYachtzeePlan yachtzee = smmDLYachtzeePlanNow();
	if (!yachtzee.active || !yachtzee.needTicket) return;
	item ticket = $item[one-day ticket to Spring Break Beach];
	int spares = smmDLYachtzeeSpareTickets();
	if (spares > 0) {
		string src = smmDTYachtzeeTicketSource(item_amount(ticket), closet_amount(ticket), storage_amount(ticket), can_interact());
		if (src == "closet") {
			if (!take_closet(1, ticket)) {
				print("smmDaily: yachtzee.access: could not withdraw Spring Break Beach ticket from closet.", "orange");
				return;
			}
		} else if (src == "storage") {
			if (!take_storage(1, ticket)) {
				print("smmDaily: yachtzee.access: could not withdraw Spring Break Beach ticket from storage.", "orange");
				return;
			}
		}
	} else {
		if (get_property("smm.daily.buyFence") != "") {
			print("smmDaily: yachtzee.access: no-buy fence active; skipping Spring Break Beach ticket purchase.", "orange");
			return;
		}
		float avg = smmSpendAveragePrice(ticket);
		int cap = smmDLYachtzeeTicketBuyCap(avg, smmDSettingInt("yachtzeeTicketCap"), yachtzee.usable, yachtzee.forces,
			to_float(smmDSettingInt("yachtzeeValue")), forcedNcRiftValue());
		int buyCap = smmSpendStarted() ? min(cap, smmSpendBudget()) : cap;
		int price = mall_price(ticket);
		if (buyCap <= 0 || price <= 0 || price > buyCap) {
			print("smmDaily: yachtzee.access: Spring Break Beach ticket price (" + price + ") exceeds cap/allowance (" + buyCap + "); skipping.", "orange");
			return;
		}
		int bought = smmSpendGuardedBuy(1, ticket, buyCap, "Spring Break Beach ticket for Yachtzee");
		if (bought < 1) {
			print("smmDaily: yachtzee.access: could not buy a Spring Break Beach ticket at cap " + buyCap + ".", "orange");
			return;
		}
	}
	if (item_amount(ticket) < 1) {
		print("smmDaily: yachtzee.access: no Spring Break Beach ticket in inventory; continuing without Yachtzee.", "orange");
		return;
	}
	boolean used = use(1, ticket);
	if (smmDTYachtzeeAccessDone()) {
		print("smmDaily: opened Spring Break Beach for garbo Yachtzee (" + yachtzee.reason + ").", "blue");
		smmDLog("yachtzee.access", "NOTE", "opened Spring Break Beach; " + yachtzee.reason);
	} else {
		print("smmDaily: Spring Break Beach did not open after using ticket; garbo will farm without Yachtzee.", "orange");
	}
}

// Phase 5: Sword of S Words seeding, after forced.nc and before diet.pregarbo / garbo.
// Check the MP that could be available after owned recovery.
string smmDTSwordSeedReadyFrom(boolean routeEnabled, boolean hasSword, boolean hasLocket, int changed, int kills, int locketUsed, int adventures, int mp, boolean overdrunk) {
	if (!routeEnabled) return "IoTM route is disabled";
	if (!hasSword) return "no Sword of S Words";
	if (!hasLocket) return "no combat lover's locket";
	if (changed >= 3) return "Sword target already changed 3 times today";
	if (kills >= 100) return "Sword of S Words already has 100 kills today";
	if (locketUsed >= 3) return "all 3 locket fights are used today";
	if (overdrunk) return "overdrunk";
	if (adventures < 1) return "no adventures left to seed the Sword";
	if (mp < 30) return "not enough MP to seed the Sword";
	return "";
}

// Evaluate the IoTM route's remaining paid-turn budget in paid-route mode so a
// prior free-only route pass (smmIRNoPaidTurns=true) cannot mask it.
int smmDTSwordSeedPaidRemaining() {
	boolean prevNoPaid = smmIRNoPaidTurns;
	smmIRNoPaidTurns = false;
	try {
		return smmIRPaidRemaining();
	} finally {
		smmIRNoPaidTurns = prevNoPaid;
	}
}

// Check capacity here. Only a selected fight may spend owned restores.
int smmDTSwordSeedMPReachable(int mp, int maxmp) { return maxmp >= 30 ? max(mp, 30) : mp; }

string smmDTSwordSeedReady() {
	if (inRonin() || my_path() != $path[none]) return "Sword seeding requires unrestricted aftercore";
	string why = smmDTSwordSeedReadyFrom(smmIREnabled(), have_familiar($familiar[Sword of S Words]),
		available_amount($item[combat lover's locket]) > 0, get_property("_swordOfSWordsMonsterChanged").to_int(),
		get_property("_swordOfSWordsKills").to_int(), count(cllMonstersFought(false)),
		my_adventures(), smmDTSwordSeedMPReachable(my_mp() - smmIRSwordSeedMPNeeded() + 30, my_maxmp() - smmIRSwordSeedMPNeeded() + 30), my_inebriety() > inebriety_limit());
	if (why != "") return why;
	if (smmDTSwordSeedPaidRemaining() < 1) return "no IoTM route paid turns left to seed the Sword";
	return "";
}

boolean smmDTSeedNeedsRestore(monster selected, int mp, int needed) {
	return selected != $monster[none] && mp < needed;
}

void smmDTSwordSeed() {
	string before = get_property("swordOfSWordsMonster");
	int changedBefore = get_property("_swordOfSWordsMonsterChanged").to_int();
	boolean prevOnly = smmIRSwordSeedOnly;
	boolean prevSkip = smmIRSkipSwordSeed;
	smmIRSwordSeedOnly = true;
	smmIRSkipSwordSeed = false;
	smmIRSeedOnlyStartChanged = changedBefore; // one seed fight, then the route loop finds nothing more
	smmIRSeedOnlyStartLocket = count(cllMonstersFought(false));
	int locketBefore = smmIRSeedOnlyStartLocket;
	try {
		SmmRPPlan plan = smmIRPrepareRoute(false, true);
		if (!plan.valid) {
			smmDTaskProblem = "Sword seed planning failed: " + plan.error;
			return;
		}
		monster selected = smmIRSelectedSeed(plan, smmIRWorkers);
		if (selected == $monster[none]) {
			print("smmDaily: sword.seed: no feasible upgrade selected.", "gray");
			return;
		}
		int mpNeeded = smmIRSwordSeedMPNeeded();
		if (smmDTSeedNeedsRestore(selected, my_mp(), mpNeeded)) {
			smmDOwnedMP(mpNeeded);
			if (my_mp() < mpNeeded) {
				smmDTaskProblem = "only " + my_mp() + " MP after using owned restores (" + mpNeeded + " needed), so the reserved seed fight waits";
				return;
			}
		}
		smmIRRunPlan(plan);
	} finally {
		smmIRSwordSeedOnly = prevOnly;
		smmIRSkipSwordSeed = prevSkip;
		smmIRSeedOnlyStartChanged = -1;
		smmIRSeedOnlyStartLocket = -1;
	}
	if (!smmDLRouteCameBackClean())
		smmDTaskProblem = "Sword of S Words seed did not finish cleanly";
	else if (get_property("_swordOfSWordsMonsterChanged").to_int() == changedBefore && count(cllMonstersFought(false)) > locketBefore)
		print("smmDaily: sword.seed: a locket fight was used but the Sword's target did not change.", "orange");
	else if (get_property("_swordOfSWordsMonsterChanged").to_int() == changedBefore)
		print("smmDaily: sword.seed: no fight completed for the Sword's current target"
			+ (before != "" ? " (" + before + ")" : "") + ", so nothing was seeded.", "gray");
}

// ---------------------------------------------------------------------------
// Phase 5: garbo

// Why these extra garbo arguments are refused, "" when they are fine.
string smmDTGarboArgsProblem(string args) {
	foreach i, word in args.to_lower_case().split_string("\\s+") {
		if (word == "") continue;
		if (word == "ascend") return "'ascend' spends every ember and coin";
		if (word.starts_with("workshed")) return "'workshed=' drains TakerSpace";
		if (word == "quick") return "'quick' skips garbo's setup";
		// smmdaily adds nobarf itself on a labyrinth day; set by hand it would
		// also reach garbo.final and leave the day's turns unspent (plan 1.8)
		if (word == "nobarf") return "'nobarf' is added by smmdaily on a Crimbo labyrinth day only; set here it would leave garbo.final's turns unspent";
		if (create_matcher("^-?[0-9]+$", word).find()) return "the turn count is set by smm.daily.garboLeaveTurns";
		if (word.starts_with("turns=")) return "the turn count is set by smm.daily.garboLeaveTurns";
	}
	return "";
}

// Normalize extra garbo args and programmatically inject nodiet when
// smm.daily.garboNoDiet is enabled (D2), without duplicating an existing nodiet.
string smmDTGarboNormalizeArgs(string args, boolean noDiet) {
	string normalized = "";
	boolean hasNoDiet = false;
	foreach i, word in args.split_string("\\s+") {
		if (word == "") continue;
		if (word.to_lower_case() == "nodiet") hasNoDiet = true;
		normalized += (normalized == "" ? "" : " ") + word;
	}
	if (noDiet && !hasNoDiet) normalized += (normalized == "" ? "" : " ") + "nodiet";
	return normalized;
}

// Always an explicit negative number: "garbo 0" and a bare "garbo" mean no limit.
string smmDTGarboCommand(int leaveTurns, string args, boolean noDiet) {
	string finalArgs = smmDTGarboNormalizeArgs(args, noDiet);
	return "garbo -" + max(1, leaveTurns) + (finalArgs != "" ? " " + finalArgs : "");
}
string smmDTGarboCommand(int leaveTurns, string args) {
	return smmDTGarboCommand(leaveTurns, args, smmDSettingBool("garboNoDiet"));
}

// Loop Leg 1 pre-ascension command (#797): injects "ascend" only through this
// explicit loop caller while smmDTGarboArgsProblem continues refusing manual
// "ascend" in smm.daily.garboArgs on non-loop days. When ascendMode is false,
// leaveTurns=0 produces bare "garbo" (plus normalized args) so Leg 1 spends
// down to 0 adventures rather than triggering maxWastedAdv=0 before Valhalla.
string smmDTGarboCommandForLoop(int leaveTurns, string args, boolean noDiet, boolean ascendMode) {
	string normalized = smmDTGarboNormalizeArgs(args, noDiet);
	if (!ascendMode) {
		int leave = max(0, leaveTurns);
		return (leave > 0 ? "garbo -" + leave : "garbo") + (normalized != "" ? " " + normalized : "");
	}
	boolean hasAscend = false;
	foreach i, word in normalized.split_string("\\s+") if (word.to_lower_case() == "ascend") hasAscend = true;
	string withAscend = hasAscend ? normalized : ("ascend" + (normalized != "" ? " " + normalized : ""));
	return "garbo" + (withAscend != "" ? " " + withAscend : "");
}

// #797: detect whether garbo's persistent stash loan ledger (garboStashItems)
// still holds unreturned clan stash items (handles empty, v1 JSON, and legacy CSV).
boolean smmDTGarboStashHasLoans(string rawLedger) {
	string trimmed = replace_all(create_matcher("^\\s+|\\s+$", rawLedger), "");
	if (trimmed == "") return false;
	if (trimmed.starts_with("{")) {
		string compact = replace_all(create_matcher("\\s+", trimmed), "");
		return !create_matcher("^\\{\"version\":[0-9]+,\"loans\":\\[\\]\\}$|^\\{\"loans\":\\[\\](,\"version\":[0-9]+)?\\}$", compact).find();
	}
	foreach i, part in trimmed.split_string(",") {
		if (replace_all(create_matcher("^\\s+|\\s+$", part), "") != "") return true;
	}
	return false;
}

boolean smmDTGarboReturnStashIfNeeded(string task) {
	string ledger = smmDGet("garboStashItems");
	if (!smmDTGarboStashHasLoans(ledger)) return true;
	if (smmDIsDryRun()) {
		smmDLog(task, "NOTE", "dry run: garboStashItems has outstanding loans; would run garbo returnstash");
		return true;
	}
	if (smmDInEncounter()) {
		print("smmDaily: cannot return clan stash loans during an active encounter; run 'garbo returnstash' once clear.", "red");
		return false;
	}
	if (!smmDTestMode && my_id().to_int() <= 0) return false;
	print("smmDaily: returning outstanding garbo clan stash loans via 'garbo returnstash'.", "orange");
	smmDLog(task, "NOTE", "returning outstanding clan stash loans via garbo returnstash");
	boolean ok = smmDCommand("garbo returnstash");
	if (!ok || smmDTGarboStashHasLoans(smmDGet("garboStashItems"))) {
		print("smmDaily: clan stash loans remain after 'garbo returnstash'; inspect garboStashItems before continuing.", "red");
		return false;
	}
	return true;
}

string smmDTGarboReady() {
	int voa = smmDGet("valueOfAdventure").to_int();
	if (voa < 3500 || voa > 10000) return "valueOfAdventure is " + voa + ", outside 3,500 to 10,000";
	string problem = smmDTGarboArgsProblem(smmDSetting("garboArgs"));
	if (problem != "") return "smm.daily.garboArgs: " + problem;
	return "";
}

// garbo clears _garboCompleted when it starts and sets it when it finishes.
// Few adventures left is not a sign that it ran: garbo eats and drinks the
// day's diet first, which is where its adventures come from.
boolean smmDTGarboDone() {
	return smmDGet("_garboCompleted") != "";
}

// What the tasks after garbo wait for: the garbo task has finished today. The
// live preference alone cannot say so. garbo.final and diet.finish start garbo
// a second time, garbo blanks _garboCompleted as it starts, and a run that then
// ends unfinished leaves it blank with the garbo task already marked done, so
// nothing set it again and the nightcap chain skipped for the rest of the day
// (#415). The engine's own record of the garbo task for this day counts as
// well. smmDTGarboDone stays the garbo task's own done test and garbo.final's:
// a garbo run that ended unfinished is never recorded as a finished one.
boolean smmDTGarboRanTodayFrom(string completed, string doneMarker, string epoch) { return smmDGarboRanTodayFrom(completed, doneMarker, epoch); }

boolean smmDTGarboRanToday() { return smmDGarboRanToday(); }

// garbo's price overrides: data/garbo_item_values.json, read by garbo as
// {"item name": Meat}. Only items listed in smm.daily.garboValueItems are
// written, either at an explicit "item=value" price (e.g. knucklebone=500 or
// item=0) or at their liquid value, so garbo stops valuing a drop it cannot
// sell at its mall price. Empty list: "{}", which garbo ignores.
record SmmDTGarboOverrideSpec {
	item it;
	boolean hasExplicit;
	float explicitValue;
};

string smmDTTrim(string s) {
	matcher m = create_matcher("^\\s*(.*?)\\s*$", s);
	return m.find() ? m.group(1) : s;
}

SmmDTGarboOverrideSpec [int] smmDTParseGarboOverrideSpecs(string raw) {
	SmmDTGarboOverrideSpec [int] specs;
	foreach i, part in raw.split_string("\\|") {
		string entry = smmDTTrim(part);
		if (entry == "") continue;
		int eq = last_index_of(entry, "=");
		if (eq > 0) {
			string itemName = smmDTTrim(entry.substring(0, eq));
			string valStr = smmDTTrim(entry.substring(eq + 1));
			item it = itemName.to_item();
			if (it == $item[none] || !create_matcher("^\\d+(\\.\\d+)?$", valStr).find()) continue;
			specs[count(specs)] = new SmmDTGarboOverrideSpec(it, true, valStr.to_float());
		} else {
			item it = entry.to_item();
			if (it == $item[none]) continue;
			specs[count(specs)] = new SmmDTGarboOverrideSpec(it, false, 0.0);
		}
	}
	return specs;
}

string smmDTGarboOverridesJson(float [item] values, boolean [item] includeZero) {
	string json = "";
	foreach it, v in values {
		if (it == $item[none]) continue;
		if (v < 0.0 || (v == 0.0 && !includeZero[it])) continue;
		json += (json == "" ? "" : ", ") + "\"" + it.to_string().replace_string("\\", "\\\\").to_string().replace_string("\"", "\\\"") + "\": " + round(v);
	}
	return "{" + json + "}";
}

string smmDTGarboOverridesJson(float [item] values) {
	boolean [item] noneZero;
	return smmDTGarboOverridesJson(values, noneZero);
}

string smmDTBuildGarboOverridesJson(string raw, float [item] liquidValues, boolean [item] knownMarket) {
	float [item] values;
	boolean [item] includeZero;
	foreach idx, spec in smmDTParseGarboOverrideSpecs(raw) {
		if (spec.hasExplicit) {
			values[spec.it] = spec.explicitValue;
			includeZero[spec.it] = true;
		} else {
			float v = (liquidValues contains spec.it) ? liquidValues[spec.it] : 0.0;
			if (v > 0.0 || (knownMarket contains spec.it && knownMarket[spec.it] && v == 0.0)) {
				values[spec.it] = v;
				if (v == 0.0) includeZero[spec.it] = true;
			}
		}
	}
	return smmDTGarboOverridesJson(values, includeZero);
}

// Bare garboValueItems liquid value (#822): when Pricegun has no verified average
// (avg <= 0), fall back to guaranteed autosell_price instead of returning 0 and
// silently omitting the override (which let inflated raw mall asks hijack Barf).
float smmDTGarboBareLiquidValue(float avg, float dailyRate, int surplus, int autosell) {
	if (avg > 0.0) return smmLiquidUnitValue(avg, dailyRate, surplus, autosell);
	return max(0.0, autosell.to_float());
}

void smmDTGarboOverrides() {
	string raw = smmDSetting("garboValueItems");
	float [item] liquidValues;
	boolean [item] knownMarket;
	foreach idx, spec in smmDTParseGarboOverrideSpecs(raw) {
		if (spec.hasExplicit) continue;
		int surplus = item_amount(spec.it) + closet_amount(spec.it) + storage_amount(spec.it) + shop_amount(spec.it);
		float avg = smmSpendAveragePrice(spec.it);
		int auto = autosell_price(spec.it);
		liquidValues[spec.it] = smmDTGarboBareLiquidValue(avg, smmSpendDailyRate(spec.it), surplus, auto);
		knownMarket[spec.it] = avg > 0.0 || auto > 0;
	}
	string json = smmDTBuildGarboOverridesJson(raw, liquidValues, knownMarket);
	buffer out;
	out.append(json);
	if (!buffer_to_file(out, "garbo_item_values.json")) print("smmDaily: could not write garbo's price overrides", "orange");
	else if (json != "{}") print("smmDaily: garbo price overrides " + json, "blue");
}

// Sacha (2027-01-01, #796): remove Museum-fenced items once Display Case reaches
// top 1 + 50%. Operational items and unknown/disabled-Museum entries stay fenced.
boolean [item] smmDTApplyFenceMuseumPolicy(boolean [item] fenceNow) {
	if (!smmMuseumEnabled()) return fenceNow;
	string [item] museumTiers;
	foreach it, enabled in fenceNow {
		if (!enabled || it == $item[none] || !is_displayable(it)) continue;
		if (it == $item[Cincho de Mayo] || it == $item[Special Seasoning]
			|| it == $item[Platinum Yendorian Express Card] || it == $item[Bag o' Tricks]) continue;
		string tier = smmMuseumProtectionTier(it);
		museumTiers[it] = tier;
		if (!smmDFenceKeepForMuseumTier(tier))
			print("smmDaily: removed " + it + " from garbo fence (Display Case reached top 1 + 50%).", "blue");
	}
	return smmDFenceFilterByMuseumTiers(fenceNow, museumTiers);
}

int smmDTGarboSpendSnapshot() {
	return smmSpendOperatingTestMode ? max(0, smmSpendOperatingProperty(kSmmSpendGarboKey).to_int()) : smmSpendGarbo();
}

int smmDTFiestaExitsLeftNow(int totalFreeRests) {
	return smmDTFiestaExitsLeft(
		smmDGet("_cinchUsed").to_int(),
		smmDGet("_cinchoRests").to_int(),
		max(0, totalFreeRests - smmDGet("timesRested").to_int()));
}

int smmDTFiestaExitsLeftNow() {
	return smmDTFiestaExitsLeftNow(total_free_rests());
}

void smmDTWarnFenceExposure(boolean [item] items) {
	if (smmDTestMode) return;
	foreach it, enabled in items {
		if (!enabled || it == $item[none] || it == $item[Cincho de Mayo]) continue;
		SmmMuseumGoal goal = smmMuseumBounds(smmMuseumCachedCollection(it), my_name(), 11);
		if (!goal.known) continue;
		int missing = max(0, goal.first_minimum - display_amount(it));
		string warn = smmDFenceExposedWarning(it, storage_amount(it), shop_amount(it), missing);
		if (warn != "") print(warn, "orange");
	}
}

// ---------------------------------------------------------------------------
// Plan v5 1.12, the safe finish (#523).

// (a) Last call: garbo.final and diet.finish run "garbo <n>" for the turns that
// end before the cutoff, at 9.2 seconds a turn after 200 seconds of setup, and
// never past the stop point. n < 1: garbo is not called. (The rate is in smmDailyCore.ash.)
int smmDTLastCallTurnsFrom(int adventures, int stopAt, int secondsToCutoff) {
	int byTime = floor((secondsToCutoff - kSmmDTGarboSetupSeconds) / kSmmDTGarboTurnSeconds);
	return min(max(0, adventures) - max(0, stopAt), byTime);
}
// garbo's own rollover stop for that call: crimboLastCallMin - 5 minutes.
int smmDTLastCallGarboBufferFrom(int lastCallMin) { return lastCallMin > 5 ? lastCallMin - 5 : 0; }
// "garbo <n>": a positive count is the turns to spend ("garbo 0" means no limit).
string smmDTGarboTurnsCommand(int turns, string args, boolean noDiet) {
	string finalArgs = smmDTGarboNormalizeArgs(args, noDiet);
	return "garbo " + max(1, turns) + (finalArgs != "" ? " " + finalArgs : "");
}

// (b) garbo throws "Eep! It's a mere N seconds until rollover!" once rollover
// is closer than garbo_rolloverBuffer minutes (safeInterrupt). A garbo run that
// returns unfinished that close to rollover stopped there: a soft end, not a
// failure, on every garbo call. Nothing is lost by the minute of slack: garbo
// would have stopped at its next turn anyway.
int smmDTGarboOwnBufferMin(string pref) { return is_integer(pref) && length(pref) < 9 ? max(0, pref.to_int()) : 5; }
boolean smmDTGarboEepFrom(boolean finished, int secondsToRollover, int garboBufferMin) {
	return !finished && secondsToRollover <= garboBufferMin * 60 + 60;
}

// (f) The ticket guard. Without Dinsey access a garbo call without nobarf buys
// the day's ticket (110-149k on the Crimbo days). It is launched for fewer than
// crimboGarboMinTurns turns only when the turn split priced the ticket in, or
// when the turns cannot go to the labyrinth spend-down and the call reaches the
// stop point, so the nightcap it unlocks pays for the ticket. Otherwise the
// call is skipped: "run", "anyway" (under the minimum, run for the nightcap) or "skip".
string smmDTTicketGuardFrom(boolean access, boolean noBarf, int turns, int minTurns, boolean splitPriced,
		boolean spendDownCanTake, boolean reachesStop) {
	if (access || noBarf || minTurns <= 0 || splitPriced || turns >= minTurns) return "run";
	if (spendDownCanTake || !reachesStop) return "skip";
	return "anyway";
}
boolean smmDTDinseyAccess() { return smmDGet("stenchAirportAlways") == "true" || smmDGet("_stenchAirportToday") == "true"; }
string smmDTTicketGuardNow(string task, string args, int turns, boolean splitPriced, boolean spendDownCanTake, boolean reachesStop) {
	int minTurns = smmDSettingInt("crimboGarboMinTurns");
	string verdict = smmDTTicketGuardFrom(smmDTDinseyAccess(), smmDCSHasNoBarfFrom(args), turns, minTurns, splitPriced, spendDownCanTake, reachesStop);
	if (verdict == "skip")
		smmDLog(task, "NOTE", "ticket guard (plan v5 1.12 f): " + turns + " garbo turns, under smm.daily.crimboGarboMinTurns (" + minTurns
			+ "), without Dinsey access: no garbo call and no ticket" + (reachesStop ? "; the turns are left to the spend-down" : "; the call would not reach the stop point"));
	else if (verdict == "anyway")
		smmDLog(task, "NOTE", "ticket guard (plan v5 1.12 f): " + turns + " garbo turns, under smm.daily.crimboGarboMinTurns (" + minTurns
			+ "), without Dinsey access, but the spend-down cannot take them: garbo runs anyway, the nightcap they unlock is worth more than the ticket");
	return verdict;
}

// (c) garbo.final's garbo run failed today (not a soft rollover stop).
string kSmmDTGarboFinalFailedKey = "_smm.daily.garboFinalFailed";
boolean smmDTGarboFinalFailedToday() { return smmDGet(kSmmDTGarboFinalFailedKey) == smmDEpoch() || smmDGet("_smm.daily.failed.garbo.final") == smmDEpoch(); }

// (c), (e): which failures let a labyrinth day go on to the finish. A failure of
// garbo.final or diet.finish does not stop the run (TASK_ABORT still lets the
// runner's resume try it again); the exhaustion of a critical task before the
// labyrinth, or of garbo.final, keeps crimbo.labyrinth and the finish.
boolean [string] kSmmDTFinishOnFailure = $strings[garbo.final, diet.finish];
boolean [string] kSmmDTFinishOnExhaustion = $strings[mp.bootstrap, diet, garbo, garbo.final];
boolean smmDTFinishGoesOnFrom(string id, boolean exhausted, boolean labyrinthDay) {
	if (!labyrinthDay) return false;
	return exhausted ? (kSmmDTFinishOnExhaustion contains id) : (kSmmDTFinishOnFailure contains id);
}
boolean smmDTTestLabyrinthDay; // tests only: stands in for smmDCLabyrinthDay before the day is marked
boolean smmDTFinishGoesOn(string id, boolean exhausted) {
	boolean day = smmDLabyrinthDayMarked();
	// before garbo has run the day is not marked yet: ask the labyrinth (diet or mp.bootstrap exhausted)
	if (!day && exhausted && (kSmmDTFinishOnExhaustion contains id)) {
		day = smmDTestMode ? smmDTTestLabyrinthDay : smmDCLabyrinthDay();
		if (day) smmDMarkLabyrinthDay();
	}
	return smmDTFinishGoesOnFrom(id, exhausted, day);
}

// garbo cannot beat a Rufus boss: it escapes, or loses a turn and stops (#604).
// Hands in a beaten boss, then takes an artifact quest if none is active; garbo
// finishes that itself. A boss still to be beaten cannot be dropped, so it is
// only journaled. A problem here never keeps garbo from starting.
void smmDTRufusQuestForGarbo(string task) {
	if (smmDTestMode && rufusCallTestAction == "") return; // no Rufus state while logged out
	if (!rufusHave($item[closed-circuit pay phone])) return;
	string problem = rufusTurnInProblem();
	boolean ready = readyRufusQuestForGarbo(); // also after a failed hand-in: the next quest must be no boss
	if (problem != "") {
		print(problem, "orange"); // holds Rufus's page, so it stays out of the journal
		smmDLog(task, "NOTE", "the finished Rufus quest was not handed in, garbo can do it");
		return;
	}
	string quest = rufusQuestStage() < 0 ? "none active"
		: rufusProperty("rufusQuestType") + " (" + rufusProperty("rufusQuestTarget") + "), " + rufusProperty("questRufus");
	smmDLog(task, "NOTE", ready ? "Rufus quest for garbo: " + quest
		: "a Rufus boss quest is still active and cannot be dropped, garbo may meet the boss: " + quest);
}

// forced.nc beats the morning's boss quest before garbo starts. When it will
// not (the Yachtzee plan leaves its forces to garbo, or it is off, done or has
// nothing left), the day's first quest must not be a boss either: postAdventure
// takes one after the first adventure (2026-12-22 and 2026-12-23).
string smmDTRufusQuestReadyFrom(boolean forcedNcPending, int forces, boolean yachtzeeActive) {
	if (forcedNcPending && forces > 0 && !yachtzeeActive) return "forced.nc beats the boss quest before garbo starts";
	return "";
}
string smmDTRufusQuestReady() {
	if (available_amount($item[closed-circuit pay phone]) <= 0) return "no closed-circuit pay phone for Rufus's quest";
	return smmDTRufusQuestReadyFrom(smmDTaskPending("forced.nc"), smmDTForcedNoncombatsLeft(), smmDLYachtzeePlanNow(3).active);
}
void smmDTRufusQuest() { smmDTRufusQuestForGarbo("rufus.quest"); }

// Every garbo start of the day: the Rufus quest, the fence, the protected preferences and the BEGIN/END log markers that attribute garbo's
// purchases. sink is the overdrunk excess burn's garbo sink (#416): a sink
// that does not finish is not the day's garbo failing, since the caller then
// tries the next sink, so it sets no stop and no task problem. Unreconciled
// fenced items stop the run either way. Returns whether the command finished.
// rolloverMin > 0 raises garbo_rolloverBuffer to it for this call (1.12 a).
// Every garbo start, the overdrunk sink included, plants tall grass first,
// after the day's harvest (smmGardenEnsureGrass, garden.md 5.1).
boolean smmDTGarboRunFor(string task, string command, boolean sink, int rolloverMin) {
	smmDTRufusQuestForGarbo(task);
	smmDWVBeforeGarbo(task); // workshed plan 4.3: warn when the keeper is not installed (#611)
	if (!smmDTestMode) smmGardenEnsureGrass();
	int operatingBefore = smmDBookPurchases(true);
	int garboBefore = smmDTGarboSpendSnapshot();
	int turnsBefore = total_turns_played();
	int bonesBefore = max(0, smmDGet("_knuckleboneDrops").to_int()); // G(n)'s r (#526)
	boolean finished = false;
	boolean eep = false;
	string problemBefore = smmDTaskProblem;
	boolean autoConfirm = smmDSettingBool("garboAutoConfirm");
 string acquisitionBefore=smmAcquisitionBuyAdapter;
 string craftingBefore=smmAcquisitionCraftAdapter;
 string castingBefore=smmRPCastAdapter;
 string unguardedBefore=smmDGet("_smm.daily.garboUnguarded");
	try {
		// Sacha's standing policy (2026-11-30): garbo runs unguarded, so the
		// cooperative buy, craft and cast adapters are off while it runs. The
		// fence below is what protects the Museum items garbo would spend.
		smmAcquisitionBuyAdapter=""; smmAcquisitionCraftAdapter=""; smmRPCastAdapter="";
		smmDSet("_smm.daily.garboUnguarded", smmDEpoch());
		smmDGarboPrefsSave(autoConfirm);
		if (rolloverMin > 0) smmDGarboRolloverSet(rolloverMin);
		if (!smmDTestMode) smmDTGarboOverrides();
		// D1a selective fence: closet fenceItems and dynamically include Cincho de Mayo
		// only while Fiesta Exits remain (unless Yachtzee is active with Beach access).
		if (smmDSettingBool("garboFence")) {
			int fiestaLeft = smmDLYachtzeeDeferForcedNc(smmDLYachtzeePlanNow().active, smmDTYachtzeeAccessDone())
				? 0
				: smmDTFiestaExitsLeftNow();
			boolean [item] fenceNow = smmDTApplyFenceMuseumPolicy(smmDFenceEffectiveItems(fiestaLeft));
			// #390 2.7 (crimboTurnSplit): PYEC and the Bag o' Tricks wait out the nobarf garbo for garbo.final
			if (smmDCSNobarfFenceFrom(command, smmDCLSplitOn()))
				foreach it in $items[Platinum Yendorian Express Card, Bag o' Tricks] if (item_amount(it) > 0) fenceNow[it] = true;
			smmDTWarnFenceExposure(fenceNow);
			smmDFence(fenceNow);
		}
		smmDLog(task, "NOTE", command + "; fenced " + get_property(kSmmDFencedKey));
		string segment = smmDEpoch() + "|" + task + "|" + now_to_int();
		// logprint writes the session log explicitly; ordinary console output
		// and the enclosing task header are not command-boundary evidence.
		boolean logged = cli_execute("logprint smmDaily garbo BEGIN " + segment);
		smmPricegunFlush();
		try {
			finished = smmDCommand(command);
			eep = smmDTGarboEepFrom(finished, smmDSecondsToRollover(), smmDTGarboOwnBufferMin(smmDGet("garbo_rolloverBuffer")));
		}
		finally { logged = cli_execute("logprint smmDaily garbo END " + segment); }
	} finally {
  int workerTurns = max(0, total_turns_played() - turnsBefore);
  if (workerTurns > 0)
   smmDSet("_smm.daily.garboWorkerTurns", (max(0, smmDGet("_smm.daily.garboWorkerTurns").to_int()) + workerTurns).to_string());
  try { smmDUnfence(); }
  finally {
   smmDGarboPrefsRestore();
   smmDSet("_smm.daily.garboUnguarded", unguardedBefore);
   smmAcquisitionBuyAdapter=acquisitionBefore;
   smmAcquisitionCraftAdapter=craftingBefore;
   smmRPCastAdapter=castingBefore;
   if (!smmDTestMode) smmDTGarboReturnStashIfNeeded(task);
  }
	}
	int operatingAfter = smmDBookPurchases(true);
	int bought = max(0, smmDTGarboSpendSnapshot() - garboBefore);
	int operatingDelta = max(0, operatingAfter - operatingBefore);
	smmDLog(task, "NOTE", "garbo bought " + bought + " Meat of items"
		+ (operatingDelta > 0 ? " (plus " + operatingDelta + " Meat booked as operating)" : "")
		+ "; its own count: Meat " + get_property("garboResultsMeat")
		+ ", items " + get_property("garboResultsItems") + ", turns " + get_property("garboResultsTurns"));
	smmDCLNoteGarboBonesNow(task, command, max(0, total_turns_played() - turnsBefore), bonesBefore);
	if (!finished) {
		if (eep) {
			// (b): garbo's own rollover stop ("Eep!") is a soft end on every call
			smmDTaskProblem = problemBefore;
			smmDLog(task, "NOTE", "garbo stopped at its own rollover stop (\"Eep!\", " + smmDSecondsToRollover() + " seconds to rollover): a soft end, not a failure (plan v5 1.12 b)");
		} else if (sink) smmDTaskProblem = problemBefore; // not smmDCommand's "command failed": the next sink is tried
		else {
			if (task == "garbo.final") smmDSet(kSmmDTGarboFinalFailedKey, smmDEpoch());
			if (smmDTFinishGoesOn(task, false)) smmDLog(task, "NOTE", "garbo did not finish; on a labyrinth day the run goes on to the finish (plan v5 1.12 c)");
			else smmDStopRun = "garbo did not finish; smmdaily run starts it again";
		}
	}
	else if (total_turns_played() > turnsBefore || get_property("_garboCompleted") != "")
		smmDSet("_smm.daily.garboRan", smmDEpoch());
	// (c): a garbo.final that finished clears an earlier failure
	if (task == "garbo.final" && finished && smmDGet(kSmmDTGarboFinalFailedKey) != "") smmDSet(kSmmDTGarboFinalFailedKey, "");
 if (get_property(kSmmDFencedKey) != "") smmDStopRun = "fenced items remain unreconciled; resolve them before continuing";
	return finished;
}
boolean smmDTGarboRunFor(string task, string command, boolean sink) { return smmDTGarboRunFor(task, command, sink, 0); }
void smmDTGarboRun(string task, string command) {
	boolean unused = smmDTGarboRunFor(task, command, false);
}

// Fenced Leg 1 pre-ascension garbo run (#797).
boolean smmDTGarboRunAscend(string task, string args) {
	return smmDTGarboRunFor(task, smmDTGarboCommandForLoop(1, args, smmDSettingBool("garboNoDiet"), true), false, 0);
}

// The overdrunk excess burn (burnOverdrunkExcess, from goodnight.adv.excess and
// goodnight) ran each sink's command with a bare cli_execute, so its garbo
// sink ("garbo nodiet turns=N" with Drunkula's wineglass) started outside the
// fence and the purchase markers (#416). It now comes here: a garbo command
// goes through smmDTGarboRunFor with the sink's own turn count; any other sink
// runs as before.
boolean smmDTIsGarboSinkCommand(string command) {
	return command == "garbo" || command.starts_with("garbo ");
}
// Plan v5 1.12 (#523): no sink starts inside last call (b), and the garbo sink
// is subject to the ticket guard (f). #542: a skipped garbo sink leaves the
// turns to the next sink that needs no ticket (burnOverdrunkExcessFrom tries
// each in turn: the Beach Comb, trick-or-treating); what none takes lapses,
// and smmDLBurnExcess journals how many and why.
int smmDTSinkTurnsFrom(string command) {
	matcher m = create_matcher("turns=([0-9]+)", command);
	return m.find() ? m.group(1).to_int() : 0;
}
OverdrunkSink [int] smmDTOverdrunkExtraSinks() {
	return smmDCLOverdrunkSinksNow();
}
boolean smmDTOverdrunkSinkRun(string name, string command) {
	if (smmDLExcessFenceBlocked()) {
		print("smmDaily: " + name + " not started: fenced items remain unreconciled", "red");
		return false;
	}
	string task = (smmDTaskIndex contains smmDLExcessTask) ? smmDLExcessTask : "goodnight";
	if (smmDLastCallOn() && smmDSecondsToCutoff() < 0) {
		smmDLog(task, "NOTE", name + " not started: inside last call (" + smmDSecondsToRollover() + " seconds to rollover; plan v5 1.12 b)");
		return false;
	}
	if (command.starts_with("smm_crimbo_overdrunk ")) {
		string [int] parts = split_string(command.substring(length("smm_crimbo_overdrunk ")), " ");
		int turns = count(parts) > 0 ? parts[0].to_int() : 0;
		int minFloor = count(parts) > 1 ? parts[1].to_int() : 1001;
		return smmDCLRunOverdrunkLabyrinth(task, turns, minFloor);
	}
	if (!smmDTIsGarboSinkCommand(command)) return cli_execute(command);
	int turns = smmDTSinkTurnsFrom(command);
	if (smmDTTicketGuardNow(task, command, turns, false, false, false) == "skip") {
		smmDLog(task, "NOTE", "the overdrunk burn's garbo sink is skipped: " + turns + " adventures over the rollover cap go to the next sink that needs no ticket, or lapse");
		return false;
	}
	return smmDTGarboRunFor(task, command, true);
}

// On Halloween garbo also leaves the turns the halloween task spends on
// trick-or-treat blocks (smmDailyHalloween.ash): its last Barf turns are worth
// less than a block.
// On a Crimbo-first labyrinth day (issue #379) garbo also gets nobarf: it
// burns the free fights and the day's no-turn value and leaves every turn,
// the labyrinth spends what beats the turn value, and garbo.final (without
// nobarf) spends the rest in Barf Mountain.
boolean smmDTGarboHasNoBarf(string args) { return smmDCSHasNoBarfFrom(args); }
void smmDTNoteBarfWorkerBase(string args) { if (!smmDTGarboHasNoBarf(args)) smmDSet(kSmmDCLSplitWorkerBaseKey, smmDCSWorkerBaseBeforeBarfFrom(smmDGet(kSmmDCLSplitWorkerBaseKey), smmDEpoch(), max(0, smmDGet("_smm.daily.garboWorkerTurns").to_int()))); }
string smmDTGarboArgsWithNoBarf(string args, boolean noBarf) {
	if (!noBarf || smmDTGarboHasNoBarf(args)) return args;
	return args + (args == "" ? "" : " ") + "nobarf";
}
// On a Crimbo day order the grinds and completion tasks wait behind the
// labyrinth. If the labyrinth has lost its targets by garbo (crimbo.freekills
// refreshed the map, or its last room closed), garbo runs without nobarf and
// would spend the turns those tasks were moved with: it leaves at least what
// they still need (smmDTProtectedTurnsNow) instead (#401). So it does once a
// labyrinth stop has ended the order with moved tasks still pending (split review P2).
int smmDTGarboLeaveFrom(int leave, boolean orderDay, boolean noBarf, int protectedTurns) {
	return orderDay && !noBarf ? max(max(0, leave), max(0, protectedTurns)) : max(0, leave);
}
void smmDTGarbo() {
	int extra = smmDCGarboExtraNow(smmDHGarboLeave());
	boolean noBarf = smmDCLabyrinthDay(); // after smmDCGarboExtraNow, which loads today's map
	if (!noBarf && smmDCLMapHoldNow()) {
		// plan 1.3: never a full Barf day while the map can return
		noBarf = true;
		smmDLog("garbo", "NOTE", "the labyrinth map is down on a Crimbo event day: garbo runs nobarf and leaves the turns for the labyrinth's and garbo.final's map retries");
	}
	if (noBarf) {
		smmDMarkLabyrinthDay(); // plan v5 1.12: last call and the labyrinth-day finish from here on
		smmDLog("garbo", "NOTE", "Crimbo-first day: garbo runs nobarf; the labyrinth spends the turns that beat the turn value and garbo.final the rest");
	}
	int leave = smmDSettingInt("garboLeaveTurns") + extra;
	int held = leave; // the protected turns are worked out only when they can matter
	if (!noBarf && smmDTProtectingDeferred()) held = smmDTGarboLeaveFrom(leave, true, false, smmDTProtectedTurnsNow());
	if (held > leave) smmDLog("garbo", "NOTE", "Crimbo day order without a labyrinth target: garbo leaves " + held + " adventures for the moved grinds and completion tasks");
	string garboArgs = smmDTGarboArgsWithNoBarf(smmDSetting("garboArgs"), noBarf);
	smmDTNoteBarfWorkerBase(garboArgs);
	smmDTGarboRun("garbo", smmDTGarboCommand(held, garboArgs));
}

// ---------------------------------------------------------------------------
// Phase 6: the nightcap, in the order it was run by hand: the free work held
// for the end of the day, the diet's turn generation, garbo down to the
// diet's stop point, the nightcap drink, the overdrunk turns, good_night.

string smmDTAfterGarboReady() {
	return smmDTGarboRanToday() ? "" : "garbo has not finished today (run it, or set smm.daily.task.garbo = on)";
}

// The halloween task spends the turns garbo left, so it waits for garbo too,
// unless garbo is off for the day (then there is nothing to wait for).
string smmDTHalloweenReadyFrom(string garboWhy, string garboMode, string halloweenWhy) {
	if (garboWhy != "" && garboMode != "off") return garboWhy;
	return halloweenWhy;
}
// crimbo.labyrinth spends the adventures garbo left for it, so it waits for garbo too,
// unless garbo is marked failed today or this run skipped garbo after a critical
// task was exhausted (plan v5 1.12 e): then it spends what is there.
boolean smmDTCrimboGarboWaitLiftedFrom(boolean garboFailedToday, boolean finishOnly) { return garboFailedToday || finishOnly; }
string smmDTCrimboReadyFrom(string garboWhy, boolean garboFailedToday, boolean finishOnly, string garboMode, string labyrinthWhy) {
	if (garboWhy != "" && smmDTCrimboGarboWaitLiftedFrom(garboFailedToday, finishOnly)) garboWhy = "";
	return smmDTHalloweenReadyFrom(garboWhy, garboMode, labyrinthWhy);
}
string smmDTCrimboReady() {
	return smmDTCrimboReadyFrom(smmDTAfterGarboReady(), smmDGet("_smm.daily.failed.garbo") == smmDEpoch(), smmDFinishOnly,
		smmDConfiguredMode(smmDTasks[smmDTaskIndex["garbo"]]), smmDCLReady());
}
string smmDTHalloweenReady() {
	if (!isHalloween()) return "not Halloween today";
	return smmDTHalloweenReadyFrom(smmDTAfterGarboReady(), smmDConfiguredMode(smmDTasks[smmDTaskIndex["garbo"]]), smmDHReady());
}

// The spending step uses the whole day's allowance. On 2026-11-30 it ran
// while garbo was still unfinished, left 113 Meat, and the buy guard then
// refused garbo's 1 tied-up flaming leaflet, which ended garbo. Buying waits
// for garbo unless garbo is off or smm.daily.spendBeforeGarbo=true.
string smmDTSpendReadyFrom(boolean garboDone, string garboMode, string override) { return smmDSpendReadyFrom(garboDone, garboMode, override); }

string smmDTSpendReady() { return smmDSpendReady(); }

// D5 (#515): the one-time purchase waits for garbo, like close.spend: both draw on the shared allowance.
string smmDTCrimboTowerBuyReady() {
	string own = smmDGTBuyReady();
	return own != "" ? own : smmDTSpendReady();
}

string smmDTSoberAfterGarboReady() {
	if (my_inebriety() > inebriety_limit()) return "overdrunk: the nightcap is in";
	return smmDTAfterGarboReady();
}
// plan v5 2.6 / D5 (#515): the guard tower step runs after garbo, like the labyrinth it follows, and never overdrunk.
string smmDTCrimboTowerReady() {
	string after = smmDTSoberAfterGarboReady(); // never while overdrunk
	return after != "" ? after : smmDGTFightReady();
}

void smmDTDietTurngen() {
	smmDTDietRunEarly("diet.turngen", "turngen sweat");
}

// diet.ash records the stop point of its last plan in _smm.diet.stopAt: the
// adventures to hold for after the nightcap. With none to hold, garbo spends
// them all ("garbo" with no number).
int smmDTStopPoint(string stored) {
	return stored.is_integer() ? max(0, stored.to_int()) : 0;
}

string smmDTGarboFinalCommand(int stopAt, string args, boolean noDiet) {
	string finalArgs = smmDTGarboNormalizeArgs(args, noDiet);
	return (stopAt > 0 ? "garbo -" + stopAt : "garbo") + (finalArgs != "" ? " " + finalArgs : "");
}
string smmDTGarboFinalCommand(int stopAt, string args) {
	return smmDTGarboFinalCommand(stopAt, args, smmDSettingBool("garboNoDiet"));
}
// garbo.final's and diet.finish's own garbo call: on a last-call day "garbo <n>"
// for the turns before the cutoff under garbo_rolloverBuffer = crimboLastCallMin - 5,
// otherwise "garbo -<stop point>"; then the ticket guard. false: garbo not called.
// smmDTFinishCutByLastCall: last call cut this call's count short of the stop point.
boolean smmDTFinishCutByLastCall;
boolean smmDTFinishNoTime;
boolean smmDTFinishGarboRunAt(string task, int adventures, int stopAt, string args, boolean splitPriced) {
	int over = max(0, adventures - max(0, stopAt));
	int turns = over;
	smmDTFinishCutByLastCall = false;
	smmDTFinishNoTime = false;
	string command;
	int rolloverMin = 0;
	if (smmDLastCallOn()) {
		turns = smmDTLastCallTurnsFrom(adventures, stopAt, smmDSecondsToCutoff());
		smmDTFinishCutByLastCall = turns < over;
		if (turns < 1) {
			smmDTFinishNoTime = true;
			smmDLog(task, "NOTE", "last call (plan v5 1.12 a): " + smmDSecondsToCutoff() + " seconds to the cutoff leave no garbo turn before it; garbo is not called");
			return false;
		}
		command = smmDTGarboTurnsCommand(turns, args, smmDSettingBool("garboNoDiet"));
		rolloverMin = smmDTLastCallGarboBufferFrom(smmDRolloverBufferMinNow()); // the cutoff in force, never shorter than rolloverBufferMin
	} else command = smmDTGarboFinalCommand(stopAt, args);
	// garbo.final's and diet.finish's own spend-down has run already, or cannot (map down, stopped, ceiling, no vein at or above the floor).
	// The split priced the ticket on every turn over the stop point: a count last call cuts short is not priced.
	if (over > 0 && smmDTTicketGuardNow(task, args, turns, splitPriced && turns >= over, false, turns >= over) == "skip") return false;
	if (smmDLastCallOn()) smmDLog(task, "NOTE", "last call (plan v5 1.12 a): garbo for " + turns + " of the " + over + " turns over the stop point, before the cutoff");
	smmDTNoteBarfWorkerBase(args);
	return smmDTGarboRunFor(task, command, false, rolloverMin);
}
boolean smmDTFinishGarboRun(string task, int stopAt, string args, boolean splitPriced) {
	return smmDTFinishGarboRunAt(task, smmDTAdventuresNow(), stopAt, args, splitPriced);
}

string smmDTGarboFinalReady() {
	string why = smmDTSoberAfterGarboReady();
	if (why != "") return why;
	why = smmDTGarboReady();
	if (why != "") return why;
	int stopAt = smmDTStopPoint(get_property("_smm.diet.stopAt"));
	if (my_adventures() <= stopAt) return my_adventures() + " adventures, at or under the diet's stop point of " + stopAt;
	return "";
}

boolean smmDTGarboFinalCompletion(int adventures,int stopAt,boolean completed,boolean clean) {
 return adventures>=0 && stopAt>=0 && adventures<=stopAt && completed && clean;
}

boolean smmDTGarboFinalDone() {
 return smmDTGarboFinalCompletion(smmDTAdventuresNow(),smmDTStopPoint(smmDGet("_smm.diet.stopAt")),
     smmDTGarboDone(),!smmDInEncounter());
}

// The late labyrinth spend-down (garbo.final and diet.finish), after one map
// retry a day shared by both callers (plan 1.3). While the map is still down
// the labyrinth is not entered, even with manual smm.daily.crimboVeins /
// crimboRooms targets: garbo spends to the stop point (#402).
// smmDCLSpendDownEligible refuses a down map as well. smmDTTestSpendDownEligible
// ("true"/"false") stands in for the labyrinth's own test in the logged-out
// tests, whose KoLmafia has no labyrinth.
string smmDTTestSpendDownEligible = "";
boolean smmDTGarboFinalSpendDownFrom(boolean mapStillDown, boolean eligible) {
	return !mapStillDown && eligible;
}
boolean [string] smmDTMapDownNoted; // callers that have logged the down map this run
boolean smmDTLabSpendDownNow(string who) {
	if (smmDCLMapDownNow()) smmDCLMapRetryOnce(who, kSmmDCLMapFinalRetryKey);
	boolean down = smmDCLMapDownNow();
	if (down) {
		if (!(smmDTMapDownNoted contains who))
			smmDLog(who, "NOTE", "the labyrinth map is still down: no labyrinth spend-down, garbo spends to the stop point as usual (plan 1.3)");
		smmDTMapDownNoted[who] = true;
		return false;
	}
	boolean eligible = smmDTestMode && smmDTTestSpendDownEligible != "" ? smmDTTestSpendDownEligible == "true" : smmDCLSpendDownEligible();
	return smmDTGarboFinalSpendDownFrom(down, eligible);
}
boolean smmDTGarboFinalSpendDownNow() { return smmDTLabSpendDownNow("garbo.final"); }

int smmDTCrimboSplitProtectNow(boolean f){return f?smmDTMuseumTurnsRemainingNow():smmDTProtectedTurnsNow();}
int smmDTCrimboSplitTurnsNow(boolean f){return smmDCSTurnsFrom(my_adventures(),smmDTStopPoint(get_property("_smm.diet.stopAt")),smmDTCrimboSplitProtectNow(f),my_inebriety()<=inebriety_limit());}
void smmDTCrimboLabyrinthSolveNow(int t){if (smmDCLSplitOn()) smmDCLSolveSplitNow("crimbo.labyrinth","labyrinth",t);}
void smmDTCrimboLabyrinth(){if (!smmDTestMode) smmGardenEnsureGrass();smmDMarkLabyrinthDay();smmDTCrimboLabyrinthSolveNow(smmDTCrimboSplitTurnsNow(false));smmDCLabyrinth();}

// Plan v5 1.12(d) (#524): crimbo.store, with 3.2's conversion, also runs right
// after crimbo.labyrinth, so the night's gems are converted and listed hours
// before the close. Once a day, on a labyrinth day, once the labyrinth is
// finished or failed for the day. The close's crimbo.shop.close and crimbo.store
// still run; the second pass is safe (smmDCShopRows, smmDCStoreAs).
string smmDTStoreAfterLabReadyFrom(string storeWhy, boolean labyrinthDay, boolean labyrinthPending) {
	if (storeWhy != "") return storeWhy;
	if (!labyrinthDay) return "not a labyrinth day";
	if (labyrinthPending) return "crimbo.labyrinth has not finished today";
	return "";
}
string smmDTStoreAfterLabReady() {
	return smmDTStoreAfterLabReadyFrom(smmDCStoreReady(), smmDLabyrinthDayMarked(), smmDTaskPending("crimbo.labyrinth"));
}
// The conversion follows crimbo.shop.close's own mode: off or dry there, none here.
string smmDTStoreLabShopWhyFrom(string shopMode, string shopReady) {
	if (shopMode != "on") return "crimbo.shop.close is " + shopMode;
	return shopReady;
}
SmmDCStoreSnapshot smmDTLastStoreSnap;
string smmDTLastStoreSnapEpoch = "";

void smmDTStoreAfterLab() {
	string task = "crimbo.store.lab";
	string shopWhy = smmDTStoreLabShopWhyFrom(smmDTaskIndex contains "crimbo.shop.close" ? smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.shop.close"]]) : "off", smmDCShopReady());
	if (shopWhy != "") {
		smmDLog(task, "NOTE", "no conversion before listing: " + shopWhy);
		smmDCPListManagedPickaxes(task, false);
		smmDCStoreAs(task);
		return;
	}
	if (smmDCPGemMode() == "off") {
		smmDCShopRows(task, false); // owned spare gems only: no mall buying before the finish
		smmDCPListManagedPickaxes(task, false);
		smmDCStoreAs(task);
		return;
	}
	SmmDCStoreSnapshot snap = smmDCStoreSnapshotNow(task);
	if (smmPXGemGateFrom(smmDCPMode(), smmDCPGemMode(), smmDGet(kSmmPXLotsKey)).canCraft) {
		smmDCShopMuseumRows(task, false);
		SmmDCPGemRun gRun = smmDCPGemPickaxeRun(task, shopWhy, snap);
		if (gRun.haltedPending) smmDCShopRows(task, false); // unrelated gems still convert; pending gem stays quarantined
		else {
			smmDCShopResaleRows(task, gRun.plan.rowCopies);
			smmDCShopRows(task, false, "Hell diamond"); // preserve non-elemental Hell diamond resale rows
		}
	} else {
		smmDCPGemPickaxeRun(task, shopWhy, snap);
		smmDCShopRows(task, false);
	}
	smmDCPListManagedPickaxes(task, false);
	smmDCStoreAs(task, snap);
}

void smmDTCrimboShopClose() {
	string task = "crimbo.shop.close";
	string shopWhy = smmDCShopReady();
	if (shopWhy != "") {
		smmDLog(task, "NOTE", "no conversion: " + shopWhy);
		smmDSet(kSmmDCShopKey, smmDEpoch());
		return;
	}
	if (smmDCPGemMode() == "off") {
		smmDCShop();
		return;
	}
	SmmDCStoreSnapshot snap = smmDCStoreSnapshotNow(task);
	int spentBefore = smmSpendSpent();
	if (smmPXGemGateFrom(smmDCPMode(), smmDCPGemMode(), smmDGet(kSmmPXLotsKey)).canCraft) {
		smmDCShopMuseumRows(task, true);
		SmmDCPGemRun gRun = smmDCPGemPickaxeRun(task, shopWhy, snap);
		if (gRun.haltedPending) smmDCShopRows(task, true); // unrelated gems still convert; pending gem stays quarantined
		else {
			smmDCShopResaleRows(task, gRun.plan.rowCopies);
			smmDCShopRows(task, true); // covers Hell diamond rows + any remaining mall-funded 1-gem resale allowance
		}
	} else {
		smmDCPGemPickaxeRun(task, shopWhy, snap);
		smmDCShopRows(task, true);
	}
	// Reuse snap in crimbo.store only when no mall gems were bought during conversion.
	if (smmSpendSpent() == spentBefore) {
		smmDTLastStoreSnap = snap;
		smmDTLastStoreSnapEpoch = smmDEpoch();
	} else {
		smmDTLastStoreSnapEpoch = "";
	}
	smmDSet(kSmmDCShopKey, smmDEpoch());
}

void smmDTCrimboStore() {
	string task = "crimbo.store";
	SmmDCStoreSnapshot snap;
	if (smmDTLastStoreSnapEpoch == smmDEpoch() && smmDTLastStoreSnap.ready) {
		snap = smmDTLastStoreSnap;
		smmDTLastStoreSnapEpoch = "";
	}
	smmDCPListManagedPickaxes(task, false);
	smmDCStoreAs(task, snap);
}
boolean smmDTTestOverdrunk;
boolean smmDTOverdrunk() {
	return (smmDTestMode && smmDTTestOverdrunk) || my_inebriety() > inebriety_limit();
}

// Only a confirmed worker above the stop can delegate its remaining turns.
// Keep the epoch and original stop in the END checkpoint, so a replay cannot
// mistake a skip, soft rollover stop or interrupted command for this case.
string smmDTGarboShortfallPrefix() {
	return "postcondition remains false: garbo completed " + smmDEpoch() + " above stop ";
}
string smmDTGarboCutoffPrefix() {
	return "postcondition remains false: garbo completed limited count " + smmDEpoch() + " above stop ";
}
boolean smmDTFinishClear() {
	return smmDTaskProblem == "" && smmDStopRun == ""
		&& !smmDInEncounter() && !smmDCapacityLocked() && smmDGet(kSmmDFencedKey) == "" && smmDFenceInspect().ok;
}
boolean smmDTSpendDownClean() { return !smmDTOverdrunk() && smmDTFinishClear(); }
void smmDTGarboFinal() {
	smmDSet(kSmmDTGarboFinalFailedKey, ""); // (c): set again only if this attempt's garbo fails
	int stopAt = smmDTStopPoint(smmDGet("_smm.diet.stopAt"));
	if (smmDHSpendDown("garbo.final", stopAt)) return; // Halloween: blocks instead, garbo for what they can't reach
	if (smmDStopRun != "" || smmDTaskProblem != "") return; // freecandy failed: not garbo on top of it
	boolean sdOk=smmDTGarboFinalSpendDownNow();boolean spOn=smmDCLSplitOn();
	int garboStop=(spOn&&(sdOk||smmDCLSplitDayNow()))?smmDCSGarboStopFrom(stopAt,smmDTCrimboSplitProtectNow(true)):stopAt;
	boolean priced=false; // the turn split chose garbo's count with the ticket priced in (1.12 f)
	if (sdOk&&spOn){
		priced=true;
		SmmDCSplit sp=smmDCLSolveSplitNow("garbo.final","final",smmDTCrimboSplitTurnsNow(true));
		boolean ok=sp.k<=0||smmDCLSpendDown("garbo.final",smmDCSLabyrinthStopFrom(my_adventures(),garboStop,sp.k),garboStop);
		if (smmDStopRun!=""||smmDTaskProblem!="") return;
		if (smmDSecondsToRollover()<smmDRolloverBufferMinNow()*60){smmDLog("garbo.final","NOTE","rollover buffer; skipping garbo fallback");return;}
		int remG=max(0,my_adventures() - garboStop);
		if (my_adventures()<=stopAt||smmDCSGarboDoneFrom(my_adventures(),garboStop)){if (sp.k>=sp.turns&&sp.turns>0) smmDLog("garbo.final","NOTE","split: all "+sp.turns+" turns to labyrinth (extras "+round(sp.extras)+")");return;}
		if (!smmDCSGarboProfitableFrom(remG,sp)){smmDLog("garbo.final","NOTE","split: "+remG+" turns < ticket; skipping garbo.final");return;}
		if (ok&&sp.k<sp.turns) smmDLog("garbo.final","NOTE","split: garbo.final takes "+remG+" turns");
	} else if (spOn&&smmDCLSplitDayNow()){
		priced=true;
		int remG=max(0,my_adventures() - garboStop);if (my_adventures()<=stopAt||smmDCSGarboDoneFrom(my_adventures(),garboStop)) return;
		if (!smmDCLOutsideGarboProfitableNow(remG)){smmDLog("garbo.final","NOTE","split: "+remG+" turns < ticket (map down); skipping garbo.final");return;}
	} else if (sdOk){
		if (smmDCLSpendDown("garbo.final", stopAt)) return; // Crimbo labyrinth (C.1): spend late turns above stopAt before garbo
		if (smmDStopRun != "" || smmDTaskProblem != "") return;
		if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) {
			smmDLog("garbo.final", "NOTE", "labyrinth spend-down reached rollover buffer; skipping garbo fallback");
			return;
		}
	}
	boolean finished = smmDTFinishGarboRun("garbo.final", garboStop, smmDSetting("garboArgs"), priced);
	if (finished && smmDTGarboDone() && smmDTAdventuresNow() > stopAt && smmDTSpendDownClean())
		smmDTaskShortfall = (smmDTFinishCutByLastCall ? smmDTGarboCutoffPrefix() : smmDTGarboShortfallPrefix()) + stopAt;
}

// Called only on a successful spend-down, before diet resumes and can drink.
// DONE leaves diet.finish's BEGIN open for interruption recovery.
void smmDTReconcileGarboFinal(int stopAt) {
	string error = smmDGet("_smm.daily.error.garbo.final");
	string prefix = error.starts_with(smmDTGarboCutoffPrefix()) ? smmDTGarboCutoffPrefix() : smmDTGarboShortfallPrefix();
	if (!error.starts_with(prefix) || smmDTGarboFinalFailedToday() || smmDGet("_smm.daily.done.garbo.final") != "") return;
	string original = error.substring(prefix.length());
	if (!original.is_integer() || !smmDTGarboFinalCompletion(smmDTAdventuresNow(), min(stopAt, original.to_int()),
			smmDTGarboDone(), smmDTSpendDownClean()) || smmDJournalOpenTask() != "diet.finish") return;
	smmDCheckpoint("garbo.final", "DONE", "diet.finish spent down sober to " + smmDTAdventuresNow()
		+ " adventures (original stop " + original + ", finish stop " + stopAt + ")",
		smmDGet("_smm.daily.tries.garbo.final").to_int(), true, false, smmDMuseumTurnsUsed(), "");
}

// #795: capture the sober remainder before the last-call command. Only its
// matching successful nightcap may commit this outcome, never a later resume.
string smmDTLastCallRemainder(int stopAt) {
	string error = smmDGet("_smm.daily.error.garbo.final");
	string prefix = smmDTGarboCutoffPrefix();
	if (!error.starts_with(prefix) || !smmDTGarboDone() || !smmDTSpendDownClean()) return "";
	string original = error.substring(prefix.length());
	if (!original.is_integer() || smmDTAdventuresNow() <= stopAt) return "";
	return "diet.finish accepted last call with " + smmDTAdventuresNow() + " adventures held (original stop "
		+ original + ", finish stop " + stopAt + ")";
}

string smmDTParseFinishStatus(string raw, string expectedToken) {
	if (expectedToken == "" || raw == "") return "failed:missing_status";
	string prefix = expectedToken + "|";
	if (!raw.starts_with(prefix)) return "failed:stale_or_mismatched_token";
	string status = raw.substring(length(prefix));
	return (status == "ok" || status == "need_spend_down" || status.starts_with("failed:")) ? status : "failed:malformed_status";
}
string smmDTDietFinishSpendDownBlocked(boolean capacityLocked) {
	return capacityLocked ? "diet.finish requested spend-down while temporary liver-capacity gear / Stooper lock is active; overdrink or clear lock by hand before spending turns" : "";
}

// Last call (plan v5 2.7, #516; since #542 Sacha's rule of 2026-12-23: always
// nightcap with the most efficient drink, burn what would pass 200 with
// Drunkula's wineglass). Wherever diet.finish cannot spend the adventures over
// the stop point sober -- rollover too close, the labyrinth spend-down stopped
// at the rollover buffer (#537), garbo not worth its ticket, not ready, failed
// today (1.12 c) or cut short, or a spend-down that does not settle -- the
// finish is asked again with the word lastcall, overdrunk=0 and burnturns=N
// (the turns that fit before the cutoff). diet.ash then always drinks the
// nightcap: the one worth most when what passes 200 goes to the best
// overdrunk sink, the wineglass valued net of its off-hand slot.
// goodnight.adv.excess burns that excess, within the time left; what no sink
// takes lapses and the journal says so. The old test (held + gain <= 198) is
// gone. Off-setting: smm.daily.crimboLastCallNightcap = false ends the day at
// those exits without the nightcap, as before plan 2.7.
boolean smmDTLastCallSettings =
	smmDDeclare("crimboLastCallNightcap", "true", "#542 (supersedes plan v5 2.7's 198 test, #516): wherever diet.finish cannot spend the adventures over its stop point sober (rollover too close, the labyrinth spend-down at the rollover buffer, garbo not worth its ticket, not ready, failed or cut short), the finish still drinks the most efficient nightcap and goodnight.adv.excess burns what passes 200 overdrunk with Drunkula's wineglass; false = the day ends at those exits without the nightcap, as before plan 2.7");
boolean smmDTLastCallNightcapOn() { return smmDSettingBool("crimboLastCallNightcap"); }
// One of the exits above: true asks the last-call finish (the caller sets
// lastCall and plans again); false, with crimboLastCallNightcap off, ends the
// task without the nightcap.
boolean smmDTLastCallInstead(string why) {
	if (smmDTLastCallNightcapOn()) {
		smmDLog("diet.finish", "NOTE", why + ": last call, the nightcap with them held; what passes 200 is burned overdrunk (#542)");
		return true;
	}
	smmDLog("diet.finish", "NOTE", why + ": no nightcap this run (crimboLastCallNightcap is off)");
	return false;
}
// diet.finish's garbo call left turns over the stop point that this run cannot
// spend (plan v5 1.12 a, b, f, #523). True ends the task without the nightcap;
// false asks the last-call finish.
boolean smmDTFinishShortfallEnds(int over) {
	return !smmDTLastCallInstead("garbo did not take the " + over + " adventures over the stop point");
}
// The finish's words: a last call adds burnturns=N when the burn is limited (smmDBurnTurnsNow).
string smmDTFinishPartFrom(boolean lastCall, int burnTurns) {
	return "finish pgtier=finish" + (lastCall ? " lastcall overdrunk=0" + (burnTurns >= 0 ? " burnturns=" + burnTurns : "") : "");
}
string smmDTFinishPart(boolean lastCall) { return smmDTFinishPartFrom(lastCall, smmDBurnTurnsNow()); }

// diet.ash finish plans again with the drunkenness Sweat Out Some Booze frees,
// which turngen leaves out, so its stop point can be lower than the one
// garbo.final stopped at (sweat also builds while garbo runs). It then
// refuses with <token>|need_spend_down (after Stage 1 read-only preflight,
// zero purchases) having recorded the new stop point: spend down to it and
// finish again.
void smmDTDietFinish() {
	if (smmDTOverdrunk()) {
		smmPricegunMarkFinishTerminal();
		return;
	}
	int spendDowns = 0;
	// once the Crimbo grid has found nothing, later passes plan with the single value
	boolean plain = false;
	boolean lastCall = false;  // plan 2.7: asked once more after last call
	string remainder = "";
	while (true) {
		string tok = smmDEpoch() + "|" + now_to_int() + "|" + spendDowns;
		smmDSet("_smm.diet.finishToken", tok);
		smmDSet("_smm.diet.finishStatus", "failed:uninitialized");
		smmPricegunFlush();
		string command = smmDTDietRunFor(smmDTFinishPart(lastCall), !plain);
		boolean unused = smmDCommand(command);
		if (smmDTaskProblem != "") return;
		if (smmDStopRun != "") return;
		string status = smmDTParseFinishStatus(smmDGet("_smm.diet.finishStatus"), tok);
		if (smmDTDietGridFallbackFrom(status, command)) {
			smmDLog("diet.finish", "NOTE", "the Crimbo diet grid found no valid candidate; planning again with the single turn value and live prices (plan 1.7)");
			plain = true;
			smmDSet("_smm.diet.finishStatus", "failed:uninitialized");
			unused = smmDCommand(smmDTDietRunFor(smmDTFinishPart(lastCall), false));
			if (smmDTaskProblem != "") return;
			if (smmDStopRun != "") return;
			status = smmDTParseFinishStatus(smmDGet("_smm.diet.finishStatus"), tok);
		}
		if (status == "ok") {
			if (smmDTOverdrunk()) {
				smmPricegunMarkFinishTerminal();
				if (lastCall && remainder != "" && smmDTFinishClear() && !smmDTGarboFinalFailedToday()
						&& smmDGet("_smm.daily.done.garbo.final") == "" && smmDJournalOpenTask() == "diet.finish"
						&& smmDGet("_smm.daily.error.garbo.final").starts_with(smmDTGarboCutoffPrefix()))
					smmDCheckpoint("garbo.final", "DONE", remainder, smmDGet("_smm.daily.tries.garbo.final").to_int(),
						true, false, smmDMuseumTurnsUsed(), "");
				return;
			}
			smmDTaskProblem = "diet.finish reported ok without overdrinking";
			return;
		}
		if (status.starts_with("failed:")) {
			if (status == "failed:no_overdrink") smmPricegunMarkFinishTerminal();
			smmDTaskProblem = "diet.finish failed (" + status.substring(7) + ")";
			return;
		}
		// status == "need_spend_down"
		if (lastCall) {
			// a last-call finish always drinks (#542): this answer is a fault
			smmDTaskProblem = "diet.finish asked to spend down after last call (adv " + smmDTAdventuresNow() + ")";
			return;
		}
		string lockErr = smmDTDietFinishSpendDownBlocked(smmDCapacityLocked());
		if (lockErr != "") {
			smmDTaskProblem = lockErr;
			return;
		}
		int stopAt = smmDTStopPoint(smmDGet("_smm.diet.stopAt"));
		if (smmDTAdventuresNow() <= stopAt || spendDowns >= 2) {
			if (smmDTLastCallInstead("the spend-down did not settle (adv " + smmDTAdventuresNow() + ", stopAt " + stopAt + ")")) { lastCall = true; continue; }
			smmDTaskProblem = "diet.finish requested spend-down that did not settle (adv " + smmDTAdventuresNow() + ", stopAt " + stopAt + ")";
			return;
		}
		// the engine's turn gate, which garbo.final passed and this task does not go through
		if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) {
			if (smmDLastCallOn()) remainder = smmDTLastCallRemainder(stopAt);
			if (smmDTLastCallInstead("finish wants garbo down to " + stopAt + ", but rollover is too close with " + smmDTAdventuresNow() + " adventures held")) { lastCall = true; continue; }
			return;
		}
		// on Halloween, trick-or-treat blocks instead of garbo
		// (what blocks can't reach, fewer than 5 adventures, falls to garbo below)
		if (isHalloween() && smmDHDayOn() && smmDHReady() == "") {
			boolean reached = smmDHSpendDown("diet.finish", stopAt);
			if (smmDStopRun != "" || smmDTaskProblem != "") return;
			if (reached) {
				smmDTReconcileGarboFinal(stopAt);
				spendDowns += 1;
				continue;
			}
		}
		// Crimbo labyrinth spend-down (C.1) before garbo fallback, never while the map is down (#402)
		boolean skipFinishGarbo=false;
		boolean finPriced=false; // the turn split priced the ticket (1.12 f)
		if (smmDTLabSpendDownNow("diet.finish")) {
			boolean reached;
			if (smmDCLSplitOn()){finPriced=true;SmmDCSplit sp=smmDCLSolveSplitNow("diet.finish","finish",smmDCSTurnsFrom(my_adventures(),stopAt,0,my_inebriety()<=inebriety_limit()));reached=sp.k>0&&smmDCLSpendDown("diet.finish",smmDCSLabyrinthStopFrom(my_adventures(),stopAt,sp.k),stopAt)&&my_adventures()<=stopAt;if (!reached&&my_adventures()>stopAt&&!smmDCSGarboProfitableFrom(my_adventures() - stopAt,sp)) skipFinishGarbo=true;}
			else reached=smmDCLSpendDown("diet.finish",stopAt);
			if (smmDStopRun != "" || smmDTaskProblem != "") return;
			if (reached) {
				smmDTReconcileGarboFinal(stopAt);
				spendDowns += 1;
				continue;
			}
			if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) {
				// #537, folded into #542: the labyrinth's own stop at the buffer asks the last-call finish too
				if (smmDTLastCallInstead("labyrinth spend-down reached rollover buffer; skipping garbo fallback, " + max(0, smmDTAdventuresNow() - stopAt) + " over the stop point")) { lastCall = true; continue; }
				return;
			}
		} else if (smmDCLSplitOn()&&smmDCLSplitDayNow()){finPriced=true;if (smmDTAdventuresNow()>stopAt&&!smmDCLOutsideGarboProfitableNow(smmDTAdventuresNow() - stopAt)) skipFinishGarbo=true;}
		if (skipFinishGarbo){
			// garbo is not worth its ticket for these turns: the nightcap with them held, the excess burned overdrunk (#542)
			if (smmDTLastCallInstead("split: "+max(0,smmDTAdventuresNow() - stopAt)+" turns < ticket; no garbo")) { lastCall = true; continue; }
			return;
		}
		// plan v5 1.12(c): after garbo.final failed on a labyrinth day, no garbo spend-down
		// (#542: the last-call finish drinks the nightcap with the turns held instead of waiting)
		if (smmDLabyrinthDayMarked() && smmDTGarboFinalFailedToday()) {
			if (smmDTLastCallInstead("garbo.final failed today: no garbo spend-down down to " + stopAt + " (plan v5 1.12 c)")) { lastCall = true; continue; }
			return;
		}
		// and garbo.final's own checks (garbo's arguments, valueOfAdventure)
		string garboWhy = smmDTGarboReady();
		if (garboWhy != "") {
			if (smmDTLastCallInstead("finish wants garbo down to " + stopAt + ", but garbo is not ready: " + garboWhy)) { lastCall = true; continue; }
			return;
		}
		spendDowns += 1;
		smmDLog("diet.finish", "NOTE", "finish's stop point is " + stopAt + " with " + my_adventures() + " adventures held: garbo down to it");
		boolean finGarboRan = smmDTFinishGarboRun("diet.finish", stopAt, smmDSetting("garboArgs"), finPriced);
		if (smmDStopRun != "" || smmDTaskProblem != "") return;
		if (finGarboRan && !smmDTFinishCutByLastCall) smmDTReconcileGarboFinal(stopAt);
		// garbo not called (no turn before last call, or the ticket guard), stopped at
		// its own rollover buffer, or its count cut at last call (1.12 a): the turns over
		// the stop point cannot be spent down this run, so plan 2.7's last-call nightcap
		// decides. A full count that left turns over (adventures gained) spends down again.
		if ((!finGarboRan || smmDTFinishCutByLastCall) && smmDTAdventuresNow() > stopAt) {
			if (smmDTFinishShortfallEnds(smmDTAdventuresNow() - stopAt)) return;
			if (smmDTFinishCutByLastCall && (finGarboRan || smmDTFinishNoTime)) remainder = smmDTLastCallRemainder(stopAt);
			lastCall = true;
			continue;
		}
	}
}

string smmDTOverdrunkReady() {
	return smmDTOverdrunk() ? "" : "the nightcap is not in yet";
}

// The engine's rollover gate is for sober turn-spending tasks (it refuses
// any overdrunk). good_night_adv spends overdrunk turns, so it checks the
// rollover buffer itself and waits for the next run.
string smmDTOverdrunkTurnsReady() {
	string why = smmDTOverdrunkReady();
	if (why != "") return why;
	if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60) return "too close to rollover to spend turns";
	return "";
}

// #542: goodnight.adv.excess inside the rollover buffer (last call on a
// labyrinth day) starts no sink (plan v5 1.12 b); its skip says how many
// adventures over the cap lapse.
string smmDTExcessTooLateFrom(int excess) {
	return "too close to rollover to spend turns" + (excess > 0 ? ": " + excess + " adventures over the rollover cap lapse (#542)" : "");
}
string smmDTExcessReady() {
	string why = smmDTOverdrunkReady();
	if (why != "") return why;
	if (smmDSecondsToRollover() < smmDRolloverBufferMinNow() * 60)
		return smmDTExcessTooLateFrom(smmDTestMode ? 0 : my_adventures() + adventureGainAtRollover(true) - 200);
	return "";
}

boolean smmDTSpinnerDone() {
 return smmDailySourceUnavailable(available_amount($item[Time-Spinner]) > 0, get_property("_timeSpinnerMinutesUsed").to_int(), 10);
}
boolean smmDTLocketDone() {
 return smmDailySourceUnavailable(available_amount($item[Combat Lover's Locket]) > 0, cllNumMonstersFought(), 3);
}

// ---------------------------------------------------------------------------
// Phase 7: close

boolean smmDTUnfenceDone() {
 return smmDFenceInspect().ok;
}

void smmDTUnfence() {
	smmDUnfence();
 SmmDFenceState fence = smmDFenceRead();
 if (fence.direction != 0 || fence.fenced != "") smmDTaskProblem = "fenced items remain unreconciled";
}

void smmDTBook() {
	smmDBookPurchases(true);
}

// Plan v5 1.12(c) (#523): the rollover outfit goes on before any closing buy,
// in every run that ends without the nightcap's goodnight (a cut day, a day
// past last call, a failed garbo.final). It is a teardown task, allowed under
// the diet's capacity lock, and runs at the end of every run (repeat); once
// goodnight has finished it has dressed for rollover itself.
string smmDTRolloverOutfitReadyFrom(boolean goodnightDone, boolean fenced, string dressed) {
	if (goodnightDone && dressed!="false") return "goodnight has dressed for rollover";
	if (fenced) return "fenced items remain unreconciled";
	return "";
}
string smmDTRolloverOutfitReadyFrom(boolean goodnightDone, boolean fenced) {
	return smmDTRolloverOutfitReadyFrom(goodnightDone,fenced,"");
}
string smmDTRolloverOutfitReady() {
	return smmDTRolloverOutfitReadyFrom(smmDTaskIndex contains "goodnight" && smmDTaskDone(smmDTasks[smmDTaskIndex["goodnight"]]),
		smmDGet(kSmmDFencedKey) != "", smmDGet(kSmmDRolloverDressedKey));
}
string smmDFCHookRedress;
string smmDFCDressedEvidence;
boolean smmDFCFixtureDress() {
    return smmDTestMode && smmCraftFileOverride!="" && my_id().to_int()==0 && smmDFCHookRedress!="";
}
void smmDTRolloverOutfit() {
    smmDFCDressedEvidence="";
    boolean success=smmDFCFixtureDress() ? call boolean smmDFCHookRedress() : smmGoodNightDressRollover();
    if (success) smmDFCDressedEvidence=smmDailyOutfitKey();
    if (!success) smmDTaskProblem = "the rollover dress-up did not succeed";
	else smmDLog("close.outfit", "NOTE", "dressed for rollover" + (smmDTOverdrunk() ? "" : " without the nightcap"));
}

boolean smmDFCRecoveryStop(string why) {
    smmSpendAbortPortfolio=true;
    smmDSet(kSmmDRolloverDressedKey,"false");
    smmDSetHaltKind("INVARIANT");
    if (smmDStopRun=="") smmDStopRun=why;
    print("Craft recovery: "+why,"red");
    return true;
}

boolean smmDFCUnsafeOutfit() {
    return smmDCapacityLocked() || smmDInEncounter() || !smmDFenceInspect().ok ||
        smmDGet(kSmmDFencedKey)!="" || smmDPreflight()!="";
}

boolean smmDFCRecordDrift(string [string] state, string origin, boolean startup) {
    if (smmDFCUnsafeOutfit() || origin=="" || state["candidate"]!=origin)
        return smmDFCRecoveryStop("unsafe outfit state");
    state["redress"]=origin;
    if (!smmCraftSave(state)) return smmDFCRecoveryStop("could not persist outfit obligation");
    smmDSet(kSmmDRolloverDressedKey,"false");
    smmSpendAbortPortfolio=true;
    if (!startup) {
        smmDTaskProblem=smmDFCRedressError;
        if (smmDStopRun=="") smmDStopRun=smmDFCRedressError;
    }
    smmDSetHaltKind("TASK_ABORT");
    return true;
}

boolean smmDFCRecoverPending() {
    if (smmDIsDryRun()) return false;
    string [string] state;
    if (!smmCraftRead(state)) return smmDFCRecoveryStop("missing or inconsistent ledger generation");
    if (count(state)==0) return false;
    boolean same=state["epoch"]==smmDEpoch();
    boolean pending=smmCraftBlocked(state) || state["candidate"]!="" || smmDFCMPLease(state);
    if (smmSpendDryRun()) {
        if (pending) print("Craft recovery paused for spending dry run","orange");
        return pending;
    }
    if (pending && smmDFCUnsafeOutfit()) return smmDFCRecoveryStop("unsafe encounter, capacity or fence");
    if (smmDFCMPLease(state)) {
        if (same && smmDFCNormalizeMode(smmDSetting("freeCrafts"))!="act") {
            print("Craft MP lease awaiting authorized recovery","orange");
            return true;
        }
        if (!smmDFCRestoreMP(state)) return smmDFCRecoveryStop("cannot verify craft MP lease");
        pending=smmCraftBlocked(state) || state["candidate"]!="";
    }
    if (!smmDFCRestoreLease(state) || !smmCraftReplay(state,same))
        return smmDFCRecoveryStop("unexplained preference divergence");
    if (state["halt"]!="" || state["active"]!="")
        return smmDFCRecoveryStop("unverified receipt, reconcile manually before resuming");
    if (!same) {
        // Keep unresolved records. Never redress or replay daily cash from another epoch.
        if (state["candidate"]!="") state["closed."+state["candidate"]]="archive";
        boolean [string] discard;
        foreach key in state if (key.starts_with("mirror._") || key.starts_with("known._") || key.starts_with("historyBefore.") || key=="historyTarget") discard[key]=true;
        foreach key in discard remove state[key];
        remove state["candidate"]; remove state["remaining"]; remove state["redress"]; remove state["checkpointPending"];
        state["epoch"]=smmDEpoch();
        if (!smmCraftSave(state)) return smmDFCRecoveryStop("could not archive prior day");
        return false;
    }
    if (!pending) return false;
    string origin=state["candidate"];
    string identity=smmDFCRecoveryIdentity(state);
    if (identity=="invalid") return smmDFCRecoveryStop("invalid or unfinished craft checkpoint");
    if (identity=="superseded" || identity=="normal") {
        if (state["redress"]!="" && (identity=="normal" || state["redress"]!=origin)) return smmDFCRecoveryStop("unmatched outfit obligation");
        remove state["redress"];
        if (!smmDFCFinishCheckpoint(state)) return smmDFCRecoveryStop("could not archive old checkpoint");
        return true;
    }
    string last="op."+state["lastSeq"];
    string baseline=url_decode(state[last+".outfit"]);
    if (state["redress"]=="" && state[last+".kind"]!="deposit" && state[last+".origin"]==origin && baseline!="" && baseline!=smmDailyOutfitKey())
        return smmDFCRecordDrift(state,origin,true);
    if (state["redress"]!="") {
        smmSpendAbortPortfolio=true;
        smmDSet(kSmmDRolloverDressedKey,"false");
        if (origin=="" || state["redress"]!=origin || !origin.starts_with(smmDEpoch()+"/"))
            return smmDFCRecoveryStop("unmatched outfit obligation");
        if (smmDStopRun!="" || smmDSetting("halt")!="" || smmDHaltRank(smmDGet(kSmmDHaltKindKey))>2 ||
            !(smmDTaskIndex contains "close.outfit") || smmDMode(smmDTasks[smmDTaskIndex["close.outfit"]])!="on" ||
            smmDFCNormalizeMode(smmDSetting("freeCrafts"))!="act" || (!smmDFCFixtureDress() && !smmCraftTransport("redress"))) {
            print("Craft recovery: close.outfit unavailable, intervention required","red");
            return true;
        }
        smmDTaskProblem="";
        smmDTRolloverOutfit();
        string dressed=smmDFCDressedEvidence;
        if (smmDFCUnsafeOutfit()) return smmDFCRecoveryStop("unsafe after dressing");
        if (smmDTaskProblem!="" || smmDGet(kSmmDRolloverDressedKey)!="true" ||
            dressed=="" || dressed!=smmDailyOutfitKey()) return smmDFCRecordDrift(state,origin,true);
        state[last+".outfit"]=url_encode(dressed);
        remove state["redress"];
        if (!smmCraftSave(state)) return smmDFCRecoveryStop("unverified redress write");
    }
    if (!smmDFCFinishCheckpoint(state)) return smmDFCRecoveryStop("unfinished work or unrelated task error");
    return true;
}

// The garden schedule (garden.md 5.1, #593). garden.open runs steps 1 to 5
// just before the route; garden.close plants the night's crop only once the
// day's fighting is over: goodnight is done, rollover or last call is here,
// or the run has skipped to teardown after an exhausted critical task. Their
// notes never fail the task or the day.
void smmDTGardenNotes(string task, string why) {
	foreach i, note in smmGardenNotes smmDLog(task, "NOTE", note);
	if (why != "") smmDLog(task, "NOTE", why);
}
void smmDTGardenOpen() { smmDTGardenNotes("garden.open", smmGardenOpen()); }
string smmDTGardenCloseReadyFrom(boolean goodnightDone, int secondsToCutoff, boolean teardownOnly) {
	return smmGardenCloseReady(goodnightDone, secondsToCutoff, teardownOnly) ? ""
		: "the day's fighting is not over (goodnight not done, rollover and last call not here)";
}
string smmDTGardenCloseReady() {
	return smmDTGardenCloseReadyFrom(smmDTaskIndex contains "goodnight" && smmDTaskDone(smmDTasks[smmDTaskIndex["goodnight"]]),
		smmDSecondsToCutoff(), smmDTeardownOnly);
}
void smmDTGardenClose() { smmDTGardenNotes("garden.close", smmGardenClose()); }

// Daily resources that still have uses left. Each line is
//   label | preference that counts uses | uses a day | what must be owned
// where the last field is empty, item:<name>, skill:<name>, familiar:<name>,
// camp:<name> (an item in the campground) or pref:<name>=<value>.
// A use limit of 0 means "the number of free rests". An optional fifth field
// values one use, in Meat: a number, price:<item> (its average sale price),
// force (one forced noncombat at the Shadow Rift, smm.forcedNC.riftValue) or
// force/N (that divided by N). Only measured or priced values are given;
// the rest wait on the measurements tracked in KoL issue #177.
// Limits are KoLmafia's dailylimits.txt (r29564) where it lists them. The
// rest (Bastille, genie, monkey paw, NEP, God Lobster, Witchess, vote,
// Speakeasy, Snojo, LOV, tentacle, fax, latte refills, Deck, Time-Spinner,
// beach walks, pool, clovers, Allied Radio, Pill Keeper, and the TourGuide
// e8d4fd2 daily resource additions below) come from the item and skill
// descriptions or KoLmafia's own daily trackers; Sword of S Words 100 kills
// is the count at which the route code (smmIRStateSignature) treats the Sword
// as done. Recheck these when KoL changes the items.
string [int] smmDTPools = {
	"bat-wing rests|_batWingsRestUsed|11|item:bat wings",
	"Bat Wings free flaps|_batWingsFreeFights|5|item:bat wings",
	"nuns visits|nunsVisits|3|pref:sidequestNunsCompleted=fratboy",
	"free rests (each refills Cinch: keep them for Fiesta Exit)|timesRested|0|",
	"Skeleton of Crimbo Past rest knucklebones|_knuckleboneRests|5|familiar:Skeleton of Crimbo Past",
	"Cinch (Fiesta Exit costs 60 and forces a noncombat)|_cinchUsed|100|item:Cincho de Mayo|force/60",
	"spikolodon spikes (force a noncombat)|_spikolodonSpikeUses|5|item:Jurassic Parka|force",
	"McHugeLarge Avalanche (forces a noncombat)|_mcHugeLargeAvalancheUses|3|item:McHugeLarge left ski|force",
	"Apriling band instruments|_aprilBandInstruments|2|item:Apriling band helmet",
	"Apriling band saxophone (Lucky!)|_aprilBandSaxophoneUses|3|item:Apriling band saxophone",
	"Apriling band quad tom (free fights)|_aprilBandTomUses|3|item:Apriling band quad tom",
	"Apriling band tuba (forces a noncombat)|_aprilBandTubaUses|3|item:Apriling band tuba|force",
	"Apriling band piccolo (familiar XP)|_aprilBandPiccoloUses|3|item:Apriling band piccolo",
	"Allied Radio drops (sniper support forces a noncombat)|_alliedRadioDropsUsed|3|item:Allied Radio Backpack|force",
	"Clara's bell (forces a noncombat)|_claraBellUsed|1|item:Clara's bell|force",
	"free Sneakisol (forces a noncombat)|_freePillKeeperUsed|1|item:Eight Days a Week Pill Keeper|force",
	"License to Chill|_licenseToChillUsed|1|item:License to Chill",
	"eternal car battery|_eternalCarBatteryUsed|1|item:eternal car battery",
	"Hermit clovers|_cloversPurchased|3||price:11-leaf clover",
	"Neverending Party free fights|_neverendingPartyFreeTurns|10|pref:neverendingPartyAlways=true",
	"CyberRealm free fights|_cyberFreeFights|10|skill:OVERCLOCK(10)",
	"God Lobster fights|_godLobsterFights|3|familiar:God Lobster",
	"Witchess fights|_witchessFights|5|camp:Witchess Set",
	"voting booth free fights|_voteFreeFights|3|pref:voteAlways=true",
	"Speakeasy free fights|_speakeasyFreeFights|3|pref:ownsSpeakeasy=true",
	"Snojo free fights|_snojoFreeFights|10|pref:snojoAvailable=true",
	"Tunnel of L.O.V.E.|_loveTunnelUsed|1|pref:loveTunnelAvailable=true",
	"science tent tentacle|_eldritchTentacleFought|1|",
	"Evoke Eldritch Horror|_eldritchHorrorEvoked|1|skill:Evoke Eldritch Horror",
	"Sword of S Words kills|_swordOfSWordsKills|100|familiar:Sword of S Words",
	"backup camera|_backUpUses|11|item:backup camera",
	"cursed magnifying glass void fights|_voidFreeFights|5|item:cursed magnifying glass",
	"fax machine|_photocopyUsed|1|item:Clan VIP Lounge key",
	"Photo Booth props|_photoBoothEquipment|3|item:Clan VIP Lounge key",
	"Photo Booth effects|_photoBoothEffects|3|item:Clan VIP Lounge key",
	"Assert Your Authority (free kill)|_assertYourAuthorityCast|3|item:Clan VIP Lounge key",
	"Chest X-Ray|_chestXRayUsed|3|item:Lil' Doctor&trade; bag",
	"Reflex Hammer|_reflexHammerUsed|3|item:Lil' Doctor&trade; bag",
	"Shattering Punch|_shatteringPunchUsed|3|skill:Shattering Punch",
	"Gingerbread Mob Hit|_gingerbreadMobHitUsed|1|skill:Gingerbread Mob Hit",
	"Heartstone: BOOM (insta-kill)|_heartstoneKillUsed|5|pref:heartstoneKillUnlocked=true",
	"Heartstone: LUCK (Lucky!)|_heartstoneLuckUsed|1|pref:heartstoneLuckUnlocked=true",
	"Heartstone: BUDS (familiar weight)|_heartstonePalsUsed|5|pref:heartstonePalsUnlocked=true",
	"Heartstone: GONE (banish)|_heartstoneBanishUsed|5|pref:heartstoneBanishUnlocked=true",
	"Heartstone: BUFF (Ultraheart)|_heartstoneBuffUsed|5|pref:heartstoneBuffUnlocked=true",
	"Club 'Em Back in Time (free kill)|_clubEmTimeUsed|5|item:legendary seal-clubbing club",
	"Club 'Em Into Next Week|_clubEmNextWeekUsed|5|item:legendary seal-clubbing club",
	"Feel Hatred|_feelHatredUsed|3|skill:Feel Hatred",
	"Feel Envy|_feelEnvyUsed|3|skill:Feel Envy",
	"Feel Nostalgic|_feelNostalgicUsed|3|skill:Feel Nostalgic",
	"Snokebomb|_snokebombUsed|3|skill:Snokebomb",
	"KGB tranquilizer darts|_kgbTranquilizerDartUses|3|item:Kremlin's Greatest Briefcase",
	"saber Force|_saberForceUses|5|item:Fourth of May Cosplay Saber",
	"Macrometeorite|_macrometeoriteUses|10|skill:Macrometeorite",
	"Powerful Glove battery|_powerfulGloveBatteryPowerUsed|100|item:Powerful Glove",
	"latte refills|_latteRefillsUsed|3|item:latte lovers member's mug",
	"genie wishes|_genieWishesUsed|3|item:genie bottle|price:pocket wish",
	"monkey paw wishes|_monkeyPawWishesUsed|5|item:cursed monkey's paw",
	"Deck of Every Card draws|_deckCardsDrawn|15|item:Deck of Every Card",
	"Time-Spinner minutes|_timeSpinnerMinutesUsed|10|item:Time-Spinner",
	"free beach walks|_freeBeachWalksUsed|11|item:Beach Comb|1000",
	"Sweat Out Some Booze|_sweatOutSomeBoozeUsed|3|item:designer sweatpants",
	"Bastille Battalion|_bastilleGames|5|item:Bastille Battalion control rig",
	"molehill mountain|_molehillMountainUsed|1|item:molehill mountain",
	"pool table|_poolGames|3|item:Clan VIP Lounge key",
	"Baseball Diamond innings|_baseballInnings|3|item:Baseball Diamond",
	"Cooler Yeti double booze|_coolerYetiAdventures|1|familiar:Cooler Yeti",
	"Monorail breakfast muffin|_muffinOrderedToday|1|item:earthenware muffin tin",
	"August Scepter casts|_augSkillsCast|5|item:august scepter",
	"Prismatic Beret busks|_beretBuskingUses|5|item:prismatic beret",
	"Archaeologist's Spade digs|_archSpadeDigs|11|item:Archaeologist's Spade",
	"Cargo Cultist Shorts pocket|_cargoPocketEmptied|1|item:Cargo Cultist Shorts",
	"Comprehensive Cartography maps|_monstersMapped|3|skill:Map the Monsters",
	"Möbius ring free time cops|_timeCopsFoughtToday|11|item:M&ouml;bius ring",
	"Monodent of the Sea wave|_seadentWaveUsed|1|item:Monodent of the Sea",
	"Monodent of the Sea lightning|_seadentLightningUsed|11|item:Monodent of the Sea",
	"Book of Facts Habitat recalls|_monsterHabitatsRecalled|3|skill:Just the Facts",
	"Book of Facts Circadian Rhythms|_circadianRhythmsRecalled|1|skill:Just the Facts",
	"Burning Leaves free fights|_leafMonstersFought|5|camp:A Guide to Burning Leaves",
	"Chest Mimic eggs|_mimicEggsObtained|11|familiar:Chest Mimic",
	"Grey Goose Meatify Matter|_meatifyMatterUsed|1|familiar:Grey Goose",
	"Cookbookbat free cooks|_cookbookbatCrafting|5|familiar:Cookbookbat",
	"Rapid Prototyping free crafts|_rapidPrototypingUsed|5|skill:Rapid Prototyping",
	"Expert Corner-Cutter free crafts|_expertCornerCutterUsed|5|skill:Expert Corner-Cutter",
	"Holiday Multitasking free crafts|_holidayMultitaskingUsed|3|skill:Holiday Multitasking",
	"Elf Guard Cooking free cooks|_elfGuardCookingUsed|3|skill:Elf Guard Cooking",
	"Old-School Cocktailcrafting free mixes|_oldSchoolCocktailCraftingUsed|3|skill:Old-School Cocktailcrafting",
};

record SmmDPool {
	string label;
	string pref;
	int limit;
	string kind; // "", item, skill, familiar, camp, pref
	string need;
	string value; // see the table's comment
};

SmmDPool smmDTParsePool(string line) {
	SmmDPool pool;
	string [int] fields = line.split_string("\\|");
	if (count(fields) < 3) return pool;
	pool.label = fields[0];
	pool.pref = fields[1];
	pool.limit = fields[2].to_int();
	string owned = count(fields) > 3 ? fields[3] : "";
	pool.value = count(fields) > 4 ? fields[4] : "";
	int colon = owned.index_of(":");
	if (colon > 0) {
		pool.kind = owned.substring(0, colon);
		pool.need = owned.substring(colon + 1);
	}
	return pool;
}

// "" when the pool's requirement is written correctly and names something real.
string smmDTPoolProblem(SmmDPool pool) {
	if (pool.label == "" || pool.pref == "") return "needs a label and a preference";
	if (pool.value != "") {
		boolean validValue = false;
		if (pool.value.is_integer()) {
			int n = pool.value.to_int();
			validValue = n >= 0 && n <= 1000000000;
		} else if (pool.value == "force") {
			validValue = true;
		} else if (pool.value.starts_with("force/")) {
			string denom = pool.value.substring(6);
			validValue = denom.is_integer() && denom.to_int() > 0 && denom.to_int() <= 1000000;
		} else if (pool.value.starts_with("price:")) {
			validValue = pool.value.substring(6).to_item() != $item[none];
		}
		if (!validValue) return "unknown value " + pool.value;
	}
	switch (pool.kind) {
	case "": return "";
	case "item": return pool.need.to_item() != $item[none] ? "" : "no item called " + pool.need;
	case "camp": return pool.need.to_item() != $item[none] ? "" : "no item called " + pool.need;
	case "skill": return pool.need.to_skill() != $skill[none] ? "" : "no skill called " + pool.need;
	case "familiar": return pool.need.to_familiar() != $familiar[none] ? "" : "no familiar called " + pool.need;
	case "pref": return pool.need.index_of("=") > 0 ? "" : "pref: needs name=value";
	}
	return "unknown requirement " + pool.kind;
}

boolean smmDTPoolOwned(SmmDPool pool) {
	switch (pool.kind) {
	case "": return true;
	case "item": return available_amount(pool.need.to_item()) > 0;
	case "camp": return get_campground() contains pool.need.to_item();
	case "skill": return have_skill(pool.need.to_skill());
	case "familiar": return have_familiar(pool.need.to_familiar());
	case "pref":
		int equals = pool.need.index_of("=");
		return equals > 0 && get_property(pool.need.substring(0, equals)) == pool.need.substring(equals + 1);
	}
	return false;
}

// Uses counted by a preference that is either a number or true/false.
int smmDTPoolUsed(string value) {
	if (value == "true") return 1;
	if (value == "false" || value == "") return 0;
	return value.to_int();
}

// Meat a use is worth, or -1 when the table gives no value or the underlying
// quote/benchmark is missing or out of bounds. riftForce is one forced
// noncombat's worth; price holds average sale prices (tests pass theirs).
float smmDTPoolUnitValue(SmmDPool pool, float riftForce, float [item] price) {
	string v = pool.value;
	if (v == "") return -1.0;
	if (v.is_integer()) {
		float n = v.to_float();
		return smmAuditFiniteBound(n, false) ? n : -1.0;
	}
	if (v == "force") return riftForce > 0.0 && smmAuditFiniteBound(riftForce, false) ? riftForce : -1.0;
	if (v.starts_with("force/") && v.substring(6).is_integer() && v.substring(6).to_int() > 0 && v.substring(6).to_int() <= 1000000) {
		return riftForce > 0.0 && smmAuditFiniteBound(riftForce, false) ? riftForce / v.substring(6).to_int() : -1.0;
	}
	if (v.starts_with("price:")) {
		item it = v.substring(6).to_item();
		if (it == $item[none] || !(price contains it)) return -1.0;
		float p = price[it];
		return p > 0.0 && smmAuditFiniteBound(p, false) ? p : -1.0;
	}
	return -1.0;
}

float smmDTPoolUnitValue(SmmDPool pool) {
	float [item] price;
	if (pool.value.starts_with("price:")) {
		item it = pool.value.substring(6).to_item();
		if (it != $item[none]) price[it] = smmSpendAveragePrice(it);
	}
	return smmDTPoolUnitValue(pool, forcedNcRiftValue(), price);
}

string smmDTPoolOwner(SmmDPool pool) {
 string pref = pool.pref.to_lower_case();
 if (pref == "timesrested" || pref.contains_text("cinch") || pref.contains_text("spikolodon") || pref.contains_text("avalanche")) return "forced.nc";
 if (pref == "_knucklebonerests") return "forced.nc / mp.bootstrap / garbo / goodnight";
 if (pref.contains_text("restused") || pref == "nunsvisits" || pref == "_eternalcarbatteryused" || pref.contains_text("licensetochill")) return "mp.bootstrap / goodnight";
 if (pref == "_cyberfreefights") return "cyber.free";
 if (pref == "_cooleryetiadventures") return "diet / diet.pregarbo / diet.finish";
 if (pref == "_archspadedigs") return "garden.open / route / garbo";
 if (pref == "_beretbuskinguses" || pref == "_baseballinnings"
  || pref == "_seadentwaveused" || pref == "_seadentlightningused"
  || pref == "_photoboothequipment" || pref == "_photobootheffects"
  || pref == "_heartstonepalsused" || pref == "_heartstoneluckused"
  || pref == "_powerfulglovebatterypowerused") return "route / garbo";
 if (pref.contains_text("hatred") || pref.contains_text("snoke") || pref.contains_text("tranquilizer") || pref.contains_text("saberforce")) return "grinds / garbo";
 if (pref.contains_text("chestxray") || pref.contains_text("shatteringpunch") || pref.contains_text("gingerbreadmobhit")
  || pref == "_clubemtimeused" || pref == "_heartstonekillused" || pref == "_assertyourauthoritycast") return "crimbo.freekills / forced.nc / garbo";
 if (pref.contains_text("neverendingparty")) return "nep";
 if (pref.contains_text("sweatout")) return "diet.pregarbo / diet.turngen / diet.finish";
 if (pref.contains_text("timespinner")) return "goodnight.adv.spinner";
 if (pref.contains_text("photocopy")) return "goodnight.adv.fax";
 if (pref == "_muffinorderedtoday") return "monorail.muffin / monorail.muffin.order";
 if (pref == "_cookbookbatcrafting" || pref == "_rapidprototypingused"
  || pref == "_expertcornercutterused" || pref == "_holidaymultitaskingused"
  || pref == "_elfguardcookingused" || pref == "_oldschoolcocktailcraftingused") return "free.crafts";
 return "route / garbo / goodnight";
}
string smmDTPoolBlocked(SmmDPool pool) {
 if (pool.pref == "_neverendingPartyFreeTurns") return get_property("_smm.nep.blocked");
 if ((pool.pref == "_cinchUsed" || pool.pref == "timesRested") && smmDTFiestaExitsLeft(get_property("_cinchUsed").to_int(),
  get_property("_cinchoRests").to_int(), max(0, total_free_rests() - get_property("timesRested").to_int())) == 0)
  return "remaining Cinch and free rests cannot fund another Fiesta Exit";
 return "";
}

// The steals and throws garbo's Shadow Rift visits left unused today (#606).
// Report only: free escapes, not steals, limit those visits. The two steals
// have a counter; KoLmafia keeps no count of latte throws (_latteBanishUsed
// goes back to false on a refill), so they are counted in the session log.
// Four a day are possible, and a refill taken before the throw loses one.
int kSmmDTRiftSteals = 11;
int kSmmDTLatteThrows = 4;
int smmDTLatteThrown(string sessionLog) {
	if (sessionLog == "") return -1; // no log, so not known
	string cast = " casts THROW LATTE ON OPPONENT!";
	int thrown = 0;
	int at = sessionLog.index_of(cast);
	while (at >= 0) {
		thrown += 1;
		at = sessionLog.index_of(cast, at + length(cast));
	}
	return thrown;
}

// "" when none of the three is owned.
string smmDTRiftStealLine(boolean xoSkeleton, int hugs, boolean batWings, int swoops, boolean latteMug, int thrown) {
	string line = "";
	if (xoSkeleton) line = "Hugs and Kisses " + max(0, kSmmDTRiftSteals - hugs) + " of " + kSmmDTRiftSteals;
	if (batWings) line += (line == "" ? "" : ", ") + "Swoop like a Bat " + max(0, kSmmDTRiftSteals - swoops) + " of " + kSmmDTRiftSteals;
	if (latteMug) line += (line == "" ? "" : ", ") + "latte throws "
		+ (thrown < 0 ? "unknown (no session log)" : max(0, kSmmDTLatteThrows - thrown) + " of " + kSmmDTLatteThrows);
	return line == "" ? "" : "unused today: " + line;
}

string smmDTRiftStealLineNow() {
	boolean latteMug = available_amount($item[latte lovers member's mug]) > 0;
	return smmDTRiftStealLine(have_familiar($familiar[XO Skeleton]), get_property("_xoHugsUsed").to_int(),
		available_amount($item[bat wings]) > 0, get_property("_batWingsSwoopUsed").to_int(),
		latteMug, latteMug ? smmDTLatteThrown(smmDTodaysLog()) : -1);
}

void smmDTAuditBody() {
	int open = 0;
	float openValue = 0;
	int unvalued = 0;
	print("smmDaily: daily resource outcomes (unspent does not by itself mean wasted):", "blue");
	// the nightcap and good_night spend much of this list
	if (my_inebriety() <= inebriety_limit())
		print("&nbsp;&nbsp;(before the nightcap: the nightcap steps and good_night still spend the free fights, free kills and the rest of the Cinch. The close phase after them shows what really went unused.)", "gray");
	if (available_amount($item[Cincho de Mayo]) > 0)
		print("&nbsp;&nbsp;Fiesta Exits the Cinch and free rests still pay for: " + smmDTFiestaExitsLeft(get_property("_cinchUsed").to_int(),
			get_property("_cinchoRests").to_int(), max(0, total_free_rests() - get_property("timesRested").to_int())));
	// Keep the preference rows for ownership lookup, but count the shared
	// general charges once across all three recipe families.
	int craftLeft = smmDFCAuditRemaining();
	if (craftLeft > 0) {
		boolean craftFailed = get_property("_smm.daily.failed.free.crafts") == smmDEpoch();
		print("&nbsp;&nbsp;Free crafting: " + craftLeft + " charges remaining before recipe and adventure checks; owner free.crafts; "
			+ smmDailyResourceState(0, craftLeft, "", "", "free.crafts", craftFailed));
		open += 1;
		unvalued += 1;
	}
	foreach i, line in smmDTPools {
		SmmDPool pool = smmDTParsePool(line);
		if (smmDTPoolProblem(pool) != "" || !smmDTPoolOwned(pool)) continue;
		int limit = pool.limit > 0 ? pool.limit : total_free_rests();
		int used = smmDTPoolUsed(get_property(pool.pref));
  string owner = smmDTPoolOwner(pool);
  if (owner == "free.crafts") continue;
  boolean failed = false;
  foreach j, task in owner.split_string(" / ")
   if (get_property("_smm.daily.failed." + task) == smmDEpoch()) failed = true;
  string state = smmDailyResourceState(used, limit, smmDTPoolBlocked(pool), get_property("smm.daily.resourceReason." + pool.pref), owner, failed);
  if (used < limit) open += 1;
  float unit = smmDTPoolUnitValue(pool);
  string worth = "";
  if (used < limit && unit >= 0) {
   openValue += (limit - used) * unit;
   worth = "; about " + to_string(round((limit - used) * unit), "%,d") + " Meat unspent";
  } else if (used < limit) unvalued += 1;
  print("&nbsp;&nbsp;" + pool.label + ": " + used + " of " + limit + "; owner " + owner + "; " + state + worth);
	}
	if (open == 0) print("&nbsp;&nbsp;none");
	else print("&nbsp;&nbsp;valued uses left: about " + to_string(round(openValue), "%,d") + " Meat" + (unvalued > 0 ? "; " + unvalued + " more have no measured value yet" : ""));
	string riftSteals = smmDTRiftStealLineNow();
	if (riftSteals != "") {
		print("&nbsp;&nbsp;" + riftSteals);
		smmDLog("close.report", "NOTE", riftSteals);
	}
 SmmRPResource [string] shared = smmRPLiveResources();
 SmmRPReservation [int] reservations = smmRPReservations();
 print("Shared planner pools: remaining capacity and reservations; availability is not proof of a profitable action.", "blue");
 foreach id, pool in shared {
  if (pool.known && pool.remaining <= 0) continue;
  string owners = "";
  foreach j, entry in reservations if (entry.resource == id && entry.units > 0) owners += entry.owner + ":" + entry.units + " ";
  print("&nbsp;&nbsp;" + id + ": " + (pool.known ? pool.remaining.to_string() : "unknown")
   + (owners != "" ? "; reserved " + owners : "; no planner reservation") + (pool.reason != "" ? "; " + pool.reason : ""));
 }
 if (my_id()>0 && current_round()==0 && !handling_choice() && smmIREnabled()) {
  SmmRPPlan route=smmIRGenerate();
  SmmRPContext context=new SmmRPContext(smmIROwner,smmIRTurnValue(),true,smmIRCollectionRemaining().to_int(),2000);
  SmmRPMarginal [string] values=smmRPMarginals(smmIRActions,smmIRResources(),reservations,context);
  print("Resource values below are losses from removing one remaining unit within the current route model; economic and collection objective deltas are separate. Unmodeled or unfinished comparisons stay unknown.","blue");
  foreach id, pool in shared if (pool.known && smmRPSpendable(id,smmIROwner,shared,reservations)>0) {
   SmmRPMarginal value=smmAuditGuardMarginal(values[id],smmIRCandidatesPruned,route.valid,route.optimal);
   print("&nbsp;&nbsp;"+id+": "+(value.known ? "economic "+value.economic+" Meat; objective "+value.objective : "unknown")
       +"; "+value.reason);
  }
 }
	smmCPrintPhaseCostReport();
	smmDLog("close.report", "NOTE", open + " daily resources still have uses left (about " + round(openValue) + " Meat of them valued); Museum grinds used " + smmDMuseumTurnsUsed() + " of "
		+ smmDSettingInt("museumTurns") + " paid turns; completionism used " + smmDGet(kSmmCTurnsKey).to_int() + " of " + smmDSettingInt("completionTurns")
		+ " paid turns; operating spend " + smmSpendOperating() + ", smmSpend " + smmSpendSpent() + ", diet " + get_property("_smm.diet.spent")
		+ ", net " + smmSpendNet());
}

void smmDTAudit() {
	string prevTier = smmPricegunSetContext("cacheonly");
	try { smmDTAuditBody(); }
	finally { smmPricegunSetContext(prevTier); }
}

// The day is over only when the nightcap is in. A diet.ash finish that refused
// (more adventures held than its stop point) leaves the day open: say so.
string smmDTDayEndProblem() {
 string craftProblem=smmDFCPendingProblem();
 if (craftProblem!="") return craftProblem;
 SmmDFenceState fence = smmDFenceRead();
 if (fence.direction != 0) return "pending fence transfer requires reconciliation";
 if (fence.fenced != "") return "fenced items remain unreconciled";
 if (get_property(kSmmDFencedKey) != "") return "fenced items remain unreconciled";
 string taskProblem = smmDCompletionProblem();
 if (taskProblem != "") return taskProblem;
	if (!smmDTGarboRanToday()) return "garbo has not finished today";
	if (!smmDTOverdrunk()) return "the nightcap is not in: spend down to the diet's stop point (_smm.diet.stopAt = " + get_property("_smm.diet.stopAt") + "), then smmdaily run nightcap";
	return "";
}

int smmDTMetricsJournalTurnsTotal(string epoch, int currentTurns) {
	int first = -1;
	int latest = -1;
	foreach seq, line in smmDJournal {
		if (line.epoch != epoch) continue;
		if (first < 0 || line.turns < first) first = line.turns;
		if (line.turns > latest) latest = line.turns;
	}
	if (first < 0) return 0;
	int endTurns = currentTurns > latest ? currentTurns : latest;
	return max(0, endTurns - first);
}

int smmDTMetricsJournalTaskTurns(string epoch, string taskId, boolean prefixMatch) {
	int total = 0;
	string activeTask = "";
	int activeBegin = 0;
	foreach seq, line in smmDJournal {
		if (line.epoch != epoch) continue;
		boolean matches = prefixMatch
			? (line.task == taskId || line.task.starts_with(taskId + "."))
			: (line.task == taskId);
		if (line.event == "BEGIN") {
			if (activeTask != "") {
				total += max(0, line.turns - activeBegin);
				activeTask = "";
			}
			if (matches) {
				activeTask = line.task;
				activeBegin = line.turns;
			}
		} else if ((line.event == "END" || line.event == "FAIL") && activeTask == line.task) {
			total += max(0, line.turns - activeBegin);
			activeTask = "";
		}
	}
	return total;
}

int smmDTMetricsGarboFinalWorkerTurns(string epoch) {
	// On Halloween, garbo.final may spend turns in smmDHSpendDown() before (or
	// instead of) invoking smmDTGarboRun(). Only count turns from the worker's
	// pre-command NOTE marker so Halloween trick-or-treat blocks are excluded.
	int total = 0;
	boolean active = false;
	int activeBegin = 0;
	foreach seq, line in smmDJournal {
		if (line.epoch != epoch) continue;
		if (line.event == "BEGIN") {
			if (active) {
				total += max(0, line.turns - activeBegin);
				active = false;
			}
		} else if (line.task == "garbo.final" && line.event == "NOTE" && line.note.contains_text("; fenced ")) {
			if (active) total += max(0, line.turns - activeBegin);
			active = true;
			activeBegin = line.turns;
		} else if ((line.event == "END" || line.event == "FAIL") && line.task == "garbo.final" && active) {
			total += max(0, line.turns - activeBegin);
			active = false;
		}
	}
	return total;
}

int smmDTMetricsForcedNCUsed(string sessionLog) {
	// Only count preferences exclusively representing forced-NC activations;
	// multi-purpose resources (Cincho, Pill Keeper, Allied Radio) are counted
	// from confirmed KoLmafia session-log lines so unrelated skills/choices are excluded.
	int total = max(0, smmDGet("_spikolodonSpikeUses").to_int())
		+ max(0, smmDGet("_mcHugeLargeAvalancheUses").to_int())
		+ max(0, smmDGet("_aprilBandTubaUses").to_int());
	if (smmDGet("_claraBellUsed").to_boolean()) total += 1;
	if (sessionLog != "") {
		foreach i, rawLine in sessionLog.split_string("\n") {
			string line = rawLine.ends_with("\r") ? rawLine.substring(0, length(rawLine) - 1) : rawLine;
			if (line.starts_with("cast ") && line.contains_text("Cincho: Fiesta Exit")) {
				matcher fiesta = create_matcher("^cast ([0-9]+) Cincho: Fiesta Exit\\b", line);
				if (fiesta.find()) total += max(1, fiesta.group(1).to_int());
				continue;
			}
			if (line.starts_with("Took choice 1395/3:")) {
				total += 1;
				continue;
			}
			if (line.starts_with("choice.php?") && (line.contains_text("whichchoice=1561") || line.contains_text("whichchoice=1563"))) {
				string lower = line.to_lower_case();
				if (lower.contains_text("sniper")
					&& create_matcher("(?:^|[?&])whichchoice=156[13](?:&|$)", lower).find()
					&& create_matcher("(?:^|[?&])option=1(?:&|$)", lower).find()
					&& create_matcher("(?:^|[?&])request=sniper(?:\\+|%20)support(?:&|$)", lower).find()) {
					total += 1;
				}
			}
		}
	}
	return total;
}

int smmDTMetricsLeprecondoCount(string discovered) {
	if (discovered == "") return 0;
	int pieces = 0;
	foreach i, part in discovered.split_string(",") {
		string clean = part.replace_string(" ", "");
		if (clean != "" && is_integer(clean) && clean.to_int() > 0) pieces += 1;
	}
	return pieces;
}

int smmDTMetricsRiftYieldEst() {
	int primary = max(0, smmDGet("smm.forcedNC.riftValue").to_int());
	if (primary > 0) return primary;
	int fallback = max(0, smmDGet("smm.forcedNC.shadowValue").to_int());
	if (fallback > 0) return fallback;
	return max(0, round(forcedNcRiftValue()));
}

int smmDTMetricsCStarPlacePrice() {
	int place = max(0, smmDGet("smm.museum.placePrice").to_int());
	if (place > 0) return place;
	return max(0, smmDGet("smm.museum.placePriceEstimate").to_int());
}

string smmDTMetricsTaskList(string epoch, boolean quarantinedOnly) {
	buffer out;
	foreach i, t in smmDTasks {
		boolean isFailed = smmDGet("_smm.daily.failed." + t.id) == epoch;
		boolean hasActiveError = smmDGet("_smm.daily.error." + t.id) != "" && !smmDTaskDone(t);
		boolean include = quarantinedOnly
			? (isFailed && !smmDIsCriticalTask(t))
			: (isFailed || hasActiveError);
		if (!include) continue;
		if (out.length() > 0) out.append(",");
		out.append(t.id);
	}
	return out.to_string();
}

SmmDailyMetricsRow smmDTBuildMetricsRow(
		string epoch,
		string runResult,
		int endMeat,
		int shopReceipts,
		int allowanceRemaining,
		int museumDeltaCopies,
		int museumVerifiedRanks,
		string sessionLog,
		int currentTurns) {
	SmmDailyMetricsRow row;
	row.schemaVersion = kSmmDailyMetricsSchemaVersion;
	row.epoch = epoch;
	row.runCount = 1;
	row.runResult = runResult == "COMPLETE" ? "COMPLETE" : "INCOMPLETE";
	row.quarantinedTasks = smmDTMetricsTaskList(epoch, true);
	row.failedTasks = smmDTMetricsTaskList(epoch, false);

	// Turns
	row.turnsTotal = smmDTMetricsJournalTurnsTotal(epoch, currentTurns);
	row.turnsMuseum = max(0, smmDMuseumTurnsUsed());
	row.turnsCompletion = max(0, smmDGet("_smm.completion.turnsUsed").to_int());
	row.turnsForcedNC = smmDTMetricsJournalTaskTurns(epoch, "forced.nc", false);
	int garboJournalTurns = smmDTMetricsJournalTaskTurns(epoch, "garbo", false)
		+ smmDTMetricsGarboFinalWorkerTurns(epoch);
	int garboWorkerPrefTurns = max(0, smmDGet("_smm.daily.garboWorkerTurns").to_int());
	boolean garboCompletedToday = smmDGet("_garboCompleted") != ""
		|| smmDGet("_smm.daily.garboRan") == epoch;
	int garboPrefTurns = garboCompletedToday ? max(0, smmDGet("garboResultsTurns").to_int()) : 0;
	row.turnsGarbo = max(max(garboJournalTurns, garboWorkerPrefTurns), garboPrefTurns);
	row.turnsOverdrunk = smmDTMetricsJournalTaskTurns(epoch, "goodnight.adv", true)
		+ smmDTMetricsJournalTaskTurns(epoch, "halloween.leftover", false);

	// Cash & D4 Spend (-1 marks unavailable observations; preserve verified same-epoch values on repeat)
	SmmDailyMetricsRow [string] priorLedger = smmDailyMetricsLoad();
	boolean hasPrior = priorLedger contains epoch;
	string startPref = smmDGet("_smm.spend.startMeat");
	row.startMeat = startPref.to_int();
	row.endMeat = endMeat;
	row.collectionSpent = max(0, smmDGet("_smm.spend.spent").to_int());
	row.netMeat = startPref != "" ? (row.endMeat + row.collectionSpent - row.startMeat) : 0;
	if (shopReceipts >= 0) row.shopReceipts = shopReceipts;
	else row.shopReceipts = (hasPrior && priorLedger[epoch].shopReceipts >= 0) ? priorLedger[epoch].shopReceipts : -1;
	row.garboSpend = max(0, smmDGet("_smm.spend.garbo").to_int());
	row.dietBought = max(0, smmDGet("_smm.diet.bought").to_int());
	int dietSpent = max(0, smmDGet("_smm.diet.spent").to_int());
	row.dietNonMall = max(0, dietSpent - row.dietBought);
	row.nonGarboOperating = max(0, smmDGet("_smm.spend.operating").to_int());
	row.allowanceRemaining = max(0, allowanceRemaining);

	// Calibration signals (garboResults* are non-resetting prefs, so require a completed garbo run today)
	// Signed: a run that cost Meat (its cash alone, items aside) is recorded as a loss, not as 0 (#545)
	int garboMeat = garboCompletedToday ? smmDGet("garboResultsMeat").to_int() : 0;
	row.garboTotalMeatPerTurn = smmDailyMetricsGarboMeatPerTurn(garboMeat, garboPrefTurns);
	SmmBarfSample barf = smmDailyMetricsParseBarf(sessionLog);
	row.barfRawMeatPerTurn = barf.rawMeatPerTurn;
	row.barfTurns = barf.turns;
	row.swordKills = max(0, smmDGet("_swordOfSWordsKills").to_int());
	row.saberUses = max(0, smmDGet("_saberForceUses").to_int());
	row.forcedNCUsed = smmDTMetricsForcedNCUsed(sessionLog);
	row.riftYieldEst = smmDTMetricsRiftYieldEst();
	row.heartstoneLetters = length(smmDGet("heartstoneLetters"));
	row.leprecondoPieces = smmDTMetricsLeprecondoCount(smmDGet("leprecondoDiscovered"));
	row.locketNew = max(0, smmDGet("_smm.completion.newMonsters").to_int());
	if (museumDeltaCopies >= 0) row.museumDeltaCopies = museumDeltaCopies;
	else row.museumDeltaCopies = (hasPrior && priorLedger[epoch].museumDeltaCopies >= 0) ? priorLedger[epoch].museumDeltaCopies : -1;
	if (museumVerifiedRanks >= 0) row.museumVerifiedRanks = museumVerifiedRanks;
	else row.museumVerifiedRanks = (hasPrior && priorLedger[epoch].museumVerifiedRanks >= 0) ? priorLedger[epoch].museumVerifiedRanks : -1;
	row.cStarPlacePrice = smmDTMetricsCStarPlacePrice();
	return row;
}

// plan 1.6 (#391): the day's financial hold, the epoch while a price or budget question is open.
string smmDTFinancialHoldFrom(string finance, string budget, string epoch) {
	return (finance != "" || budget != "") ? epoch : "";
}

void smmDTReportSteps() {
	string open = smmDTDayEndProblem();
 if (open != "") print("smmDaily: the day is not finished: " + open + ".", "orange");

 smmDTMuseumReport();
 int registerGain = smmTGDayClose(smmDEpoch());
 if (registerGain > 0) print("targets: " + registerGain + " register copies gained today from every source", "blue");
	smmDLLedger();
	smmDBookPurchases(true);
	smmSpendReport();
	smmDDietReport();
	SmmDPriceAudit prices;
	string prevAuditTier = smmPricegunSetContext("audit");
	try {
		prices = smmDPriceCheck();
		smmPricegunMarkAuditTerminal();
	} finally {
		smmPricegunSetContext(prevAuditTier);
	}
 string priceWarning = smmDPriceAuditWarning(prices);
 if (priceWarning != "") print("smmDaily: price audit warning (the day can still finish): " + priceWarning, "orange");
 string finance = smmDPriceAuditProblem(prices);
 string budget = smmDBudgetProblem(smmSpendNet(), smmSpendSpent(), smmSpendOperating(), smmSpendDietPurchases(), smmSpendFraction());
 // Over the shared cap is a warning, not a stop (Sacha, 2026-12-05): later
 // buys can push a day that smmSpend already spent to the cap a little over.
 if (budget != "") print("smmDaily: spending warning (the day can still finish): " + budget, "orange");
 // plan 1.6 (#391): the runner's second pass never reruns a day with a financial question open
 set_property("_smm.daily.financialHold", smmDTFinancialHoldFrom(finance, budget, smmDEpoch()));
 if (finance != "") {
  print("smmDaily: financial review required: " + finance, "orange");
  smmDTaskProblem = finance;
  if (open == "") open = finance;
 }
	smmDTAudit();
	string todaysLog = smmDTodaysLog();
	smmIncomeReport(smmSpendLiquidMeat(), todaysLog);
	SmmRawMeatSummary meatSummary = smmDailyMetricsParseRawMeat(todaysLog);
	print(smmDailyMetricsFormatMeatSummary(meatSummary), "blue");
	SmmDailyMetricsRow metricsRow = smmDTBuildMetricsRow(
		smmDEpoch(),
		open == "" ? "COMPLETE" : "INCOMPLETE",
		smmSpendLiquidMeat(),
		smmIncomeLastShopAvailable ? smmIncomeLastShopProceeds : -1,
		smmSpendBudget(),
		smmDTMuseumLastAvailable ? smmDTMuseumLastCopies : -1,
		smmDTMuseumLastVerifiedAvailable ? smmDTMuseumLastVerified : -1,
		todaysLog,
		total_turns_played());
	if (!smmDailyMetricsUpsert(metricsRow))
		print("smmDaily: could not update daily metrics ledger", "orange");
	smmMeasureRecordLog(todaysLog, smmGameDate()); // what each measured use returned (#155)
	// The garden ledger (#594): today's row, and yesterday's rebuilt when incomplete. Only a note on error.
	string gardenLedger = smmGardenLedgerClose(todaysLog, smmGameDate());
	if (gardenLedger != "") smmDLog("close.report", "NOTE", gardenLedger);
	string sellByHand = get_property(kSmmSpendByHandKey); // the spending step's keep-or-sell list (#599)
	if (sellByHand != "") smmDLog("close.report", "NOTE", "Keep-or-sell: list or place by hand: " + sellByHand);
	// Crimbo 2026's close-of-day P&L (#393): read-only, silent on a day with no
	// labyrinth turns and no garbo segments.
	smmDCPnlReport(todaysLog);
	smmDCPPnlReport(); // the pickaxe ladder's own lines (plan v5 5.3, #473)
	timeToRollover();
 set_property("_smm.daily.complete", open == "" ? smmDEpoch() : "");
 // plan 1.6: the runner's second pass needs this session's close to have reported INCOMPLETE
 set_property("_smm.daily.lastResult", open == "" ? "COMPLETE" : "INCOMPLETE");
 print("SMM_DAILY_RESULT " + (open == "" ? "COMPLETE" : "INCOMPLETE: " + open), open == "" ? "green" : "red");
}

// The report reads today's session log for purchases, the price audit and
// income: one snapshot serves them all. The audit buys nothing (nobuy).
void smmDTReport() {
	smmSpendLogSnapshotBegin();
	try { smmDTReportSteps(); }
	finally { smmSpendLogSnapshotEnd(); }
}

// ---------------------------------------------------------------------------
// The day, in order. A task's two modes are its defaults in the legacy
// profile (today's behaviour) and the plan profile.

void smmDTAdd(int phase, string id, string about, string ready_fn, string done_fn, string do_fn, string legacy_fn,
		string flags, string mode_legacy, string mode_plan) {
	SmmDTask t = smmDNewTask(id, phase, about);
	t.ready_fn = ready_fn;
	t.done_fn = done_fn;
	t.do_fn = do_fn;
	t.legacy_fn = legacy_fn;
	t.spends_turns = flags.contains_text("turns");
	t.on_is_free = flags.contains_text("on-free");
	t.museum = flags.contains_text("museum");
	t.repeatable = flags.contains_text("repeat");
	t.nobuy = flags.contains_text("nobuy");
	matcher need = create_matcher("need=([A-Za-z0-9_]+)", flags);
	if (need.find()) {
		if (need.group(1).is_integer()) t.need = need.group(1).to_int();
		else t.need_fn = need.group(1);
	}
	t.mode_legacy = mode_legacy;
	t.mode_plan = mode_plan;
	smmDRegister(t);
}

void smmDTDCVapor() {
	smmDCVaporWithReserve(smmDTYachtzeeReservedCost());
}

// A standalone fax can also be the day's first map consumer. Share the
// pre-garbo retry limit with ask.crimbo, and skip off-season requests.
void smmDTFaxMap(string task) {
	if (smmDCLEventDayNow()) smmDCLPreGarboMap(task);
}

// #806: return any orphaned clan stash items left by a force-killed garbo session
// before tasks start. Never runs in dry-run, logged-out, or active-encounter states,
// and never aborts run startup or leaks smmDTaskProblem into the first task.
void smmDTStartupStashRecovery() {
	if (smmDIsDryRun() || smmDInEncounter()) return;
	if (smmDTestMode ? smmDTestCommandHook == "" : my_id().to_int() <= 0) return;
	string problemBefore = smmDTaskProblem;
	string failed = catch { smmDTGarboReturnStashIfNeeded("run.start"); };
	if (failed != "") {
		print("smmDaily: startup clan stash recovery failed: " + failed, "orange");
		smmDLog("run.start", "NOTE", "startup clan stash recovery failed: " + failed);
	}
	smmDTaskProblem = problemBefore;
}

// The run start: the prompt presets, then the safe workshed return and any
// orphaned clan stash return before the first task, so any run (also
// `smmdaily run garbo`) puts the keeper back (workshed plan 4.1, #611) and
// clears borrowed stash items left by a force-killed session (#806). A failed
// return is a warning, never an abort.
void smmDTRunStart() {
	if (!smmDIsDryRun() && smmDTaskIndex contains "free.crafts") {
		string mode = smmDConfiguredMode(smmDTasks[smmDTaskIndex["free.crafts"]]);
		if (mode == "off" || mode == "dry" || smmDSetting("freeCrafts") == "off")
			smmPricegunMarkCraftTerminal();
	}
	smmDLRunStart();
	smmDWVRunStart();
	smmDTStartupStashRecovery();
}

// The legacy clean-up must run even when the correspondent's counts cannot be saved.
void smmDTRunEnd() {
	try { smmDESaveCounts(); }
	finally {
		try { smmDFCReleaseMPReserve(); }
		finally { smmDLRunEnd(); }
	}
}

boolean smmDTRegisterAll() {
	// 0 preflight
	smmDTAdd(0, "day.open", "record the opening Meat and check the shared settings", "", "", "smmDTOpen", "", "", "on", "on");
	// Every question to Sacha comes first, so the rest of the run is unattended (Sacha, 2026-12-11).
	smmDTAdd(0, "ask.fax", "on approval ask clan chat immediately, wait a minute and fetch the fax. Possible objections prompt for cancellation. Both dialogs time out to no switch", "smmDAskFaxReady", "", "smmDAskFax", "", "nobuy", "on", "on");
	smmDTAdd(0, "ask.crimbo", "Crimbo 2026: ask now whether to spend labyrinth turns today (no answer in a minute is yes) and whether to read a spare Grimoire of Wrath (no answer is no)", "smmDCAskReady", "smmDCAskDone", "smmDCAsk", "", "repeat nobuy", "off", "on");
	smmDTAdd(0, "crimbo.notice", "Crimbo 2026 close (plan v5 3.6): look for the closing notice (main.php, the island) until one is seen, and print the notice or the fallback in force", "smmDCCNoticeReady", "smmDCCNoticeDone", "smmDCCNotice", "", "repeat nobuy", "off", "on");
	smmDTAdd(0, "event.museum", "refresh active event items' Museum rankings once a game day", "smmDTEventMuseumReady", "", "smmDTEventMuseum", "", "repeat nobuy", "off", "on");
	smmDTAdd(0, "store.open", "restock the store", "", "", "smmDNStore", "smmDLStore", "", "legacy", "on");
	// 1 breakfast
	// first, before anything buys or uses a delivered item (#578)
	smmDTAdd(1, "eudora", "the correspondent (smm.daily.eudora: off, report or act): read the owned list and the setting, record the delivery, VIP total and quest, and set the slot plan's default", "smmDEReady", "", "smmDERun", "", "nobuy", "off", "on");
	smmDTAdd(1, "reserve.stock", "buy each item the run uses up to its run reserve (data/smm-run-reserve.txt), at most 2x the mall price, 2x the average sale price and any item cap", "", "smmRunReserveStocked", "smmDTReserveStock", "", "", "on", "on");
	smmDTAdd(1, "mp.bootstrap", "restore MP from free sources, then repeat any breakfast summon that failed", "", "smmDTBootstrapDone", "smmDTBootstrap", "", "nobuy", "on", "on");
	// before the first adventure, after which postAdventure would take a boss quest (#604)
	smmDTAdd(1, "rufus.quest", "on a day garbo starts before forced.nc has beaten a Rufus boss, take an artifact quest instead of a boss quest", "smmDTRufusQuestReady", "", "smmDTRufusQuest", "", "nobuy", "off", "on");
	smmDTAdd(1, "breakfast.second", "second breakfast: collections, mood, outfit, daily buffs", "", "smmDLSecondBreakfastDone", "smmDNSecondBreakfast", "smmDLSecondBreakfast", "", "legacy", "on");
	smmDTAdd(1, "drip.prep", "drippy nugget and drippy wine, before the diet fills the organs", "smmDLDripPrepReady", "smmDNDripPrepDone", "smmDNDripPrep", "smmDLDripPrep", "", "legacy", "on");
	smmDTAdd(1, "monorail.muffin", "Monorail Breakfast Counter: collect yesterday's muffin, pull an earthenware muffin tin from Hagnk's storage if needed (never Display Case), and order today's best muffin (100 Meat, 0 turns)", "smmDMMReady", "smmDMMDone", "smmDMMRun", "", "", "on", "on");
	smmDTAdd(1, "crimbo.grimoires", "read approved Crimbo 2026 sin grimoire copy #1 for its skill before diet (Gluttony +1 fullness, Sloth +5 rests)", "smmDCGrimoiresReady", "smmDCGrimoiresDone", "smmDCReadGrimoires", "", "nobuy", "off", "on");
	smmDTAdd(1, "diet", "diet.ash: buy and consume the first part of the day's diet", "smmDTDietReady", "", "smmDTDiet", "", "", "on", "on");
	// 2 free
	smmDTAdd(2, "monorail.muffin.order", "Monorail Breakfast Counter: order today's best muffin after diet if eating yesterday's muffin returned an earthenware muffin tin (100 Meat, 0 turns)", "smmDMMOrderReady", "smmDMMOrderDone", "smmDMMOrderRun", "", "", "on", "on");
	smmDTAdd(2, "cyber.free", "remaining OVERCLOCK fights in Cyberzone 1, including its free halfway choice", "smmDCyberReady", "smmDCyberDone", "smmDCyber", "", "", "on", "on");
	smmDTAdd(2, "garden.open", "the garden schedule (garden.md 5.1): held crop, rose census, rock harvest, mushroom visit and spade digs, then tall grass", "", "smmGardenOpenDone", "smmDTGardenOpen", "", "nobuy", "on", "on");
	smmDTAdd(2, "route", "the IoTM route (legacy: all of it; on: free actions only)", "", "smmDLRouteDone", "smmDLRouteFree", "smmDLRouteAll", "turns on-free", "legacy", "on");
	smmDTAdd(2, "deeds", "daily deeds that cost no adventures", "smmDTDeedsReady", "smmDTDeedsDone", "smmDTDeeds", "smmDLDeeds", "", "legacy", "on");
	smmDTAdd(2, "crimbo.vapor", "one chicken vapor a day (+5 adventures) from a spare copy, 10 spare Hell rubies at A Demonic Store or the mall, when it costs less than 5 effective turns", "smmDCVaporReady", "smmDCVaporDone", "smmDTDCVapor", "", "", "off", "on");
	smmDTAdd(2, "crimbo.shop.early", "Crimbo 2026: early utility gear from owned spare gems only (familiar shackle once verified safe)", "smmDCShopReady", "smmDCShopEarlyDone", "smmDCShopEarly", "", "nobuy", "off", "on");
	smmDTAdd(2, "crimbo.tammy", "Crimbo 2026 (plan v5 3.4): visit Tammy on Crimbo Island once a day (free: no turns, no Meat, no fight); never Abuela's chrysalis; a lost shard, a fight or a choice stops later visits", "smmDCTReady", "smmDCTDone", "smmDCTRun", "", "nobuy", "off", "on");
	// 3 grinds. need=N (or need=<function>) is how many adventures the grind
	// takes to finish, from dailyGrind's own notes and the turns each took on
	// 2026-11-23. A grind is
	// not started with fewer, because today's code stops with an error when the
	// adventures run out halfway (FantasyRealm did on the first live run).
	smmDTAdd(3, "fishing", "sea grind on yesterday's Fishy", "smmDLFishingReady", "smmDNFishingDone", "smmDNFishing", "smmDLFishing", "turns need=20", "legacy", "on");
	smmDTAdd(3, "bounty", "report available bounties", "", "", "smmDNBounty", "smmDLBounty", "", "on", "on");
	smmDTAdd(3, "hold", "stop here when smm.dailyGrind.useBanishers or highItem is false", "smmDLHoldReady", "", "smmDNHold", "smmDLHold", "repeat nobuy", "legacy", "on");
	smmDTAdd(3, "champagne", "burn the champagne bottle's charge", "smmDLChampagneReady", "", "smmDNChampagne", "smmDLChampagne", "turns need=11", "on", "off");
	smmDTAdd(3, "science", "science fights with observed native endpoints", "", "", "smmDNScience", "smmDLScience", "turns", "on", "on");
	smmDTAdd(3, "nep", "Neverending Party quest and observed free-turn endpoint", "smmDLNepReady", "", "smmDNNep", "smmDLNep", "turns", "on", "on");
	smmDTAdd(3, "pregrind", "seek birds and dress for item drop", "", "smmDLPregrindDone", "smmDNPregrind", "smmDLPregrind", "", "legacy", "on");
	smmDTAdd(3, "oasis", "Oasis farming: scarab beatles or drum machines", "", "smmDLOasisDone", "smmDNOasis", "smmDLOasis", "turns", "legacy", "off");
	smmDTAdd(3, "beerLens", "beer lenses", "smmDLBeerLensReady", "", "smmDNBeerLens", "smmDLBeerLens", "turns museum need=9", "on", "on");
	smmDTAdd(3, "ghostCostume", "li'l ghost costume", "smmDLGhostCostumeReady", "", "smmDNGhostCostume", "smmDLGhostCostume", "turns museum need=11", "on", "on");
	smmDTAdd(3, "spacegate", "Spacegate", "smmDLSpacegateReady", "", "smmDNSpacegate", "smmDLSpacegate", "turns museum need=20", "on", "on");
	smmDTAdd(3, "fantasyRealm", "FantasyRealm, reward closest to Museum #1", "smmDNFantasyRealmReady", "", "smmDNFantasyRealm", "smmDLFantasyRealm", "turns museum need=smmDLFantasyRealmNeed", "on", "on");
	smmDTAdd(3, "pirateRealm", "PirateRealm", "smmDLPirateRealmReady", "", "smmDNPirateRealm", "smmDLPirateRealm", "turns museum need=35", "on", "on");
	smmDTAdd(3, "dailyDungeon", "Daily Dungeon", "smmDLDailyDungeonReady", "", "smmDNDailyDungeon", "smmDLDailyDungeon", "turns museum need=15", "on", "on");
	smmDTAdd(3, "drip", "the Drip", "smmDLDripReady", "", "smmDNDrip", "smmDLDrip", "turns museum need=15", "on", "on");
	smmDTAdd(3, "dolphin", "dolphin whistle for the waiting item", "smmDNDolphinReady", "", "smmDNDolphin", "smmDLDolphin", "turns", "on", "on");
	smmDTAdd(3, "workshed", "the backstop for the safe return: put the keeper (smm.workshed.target, the model train set) back in place of a visitor, without buying, driving or aborting; otherwise the owned-workshed comparison", "smmDLWorkshedReady", "", "smmDLWorkshed", "smmDLWorkshed", "", "on", "on");
	smmDTAdd(3, "gingerbread", "Gingerbread City items", "smmDNGingerbreadReady", "", "smmDNGingerbread", "smmDLGingerbread", "turns museum need=20", "on", "on");
	smmDTAdd(3, "route.paid", "the IoTM route's paid-turn actions, after the grinds (excluding sword.seed)", "", "smmDLRoutePaidDone", "smmDLRoutePaid", "smmDLRoutePaid", "turns museum", "off", "on");
	// 4 completion: the completionism goal, on turns the Museum grinds left and garbo has not taken yet
	smmDTAdd(4, "completion.read", "read the completionism checklist: locket, skills, Heartstone, Leprecondo, Gingerbread City", "", "", "smmDCompletionRead", "", "nobuy", "on", "on");
	smmDTAdd(4, "completion.seamaps", "buy the sea maps Big Brother sells for sand dollars (no turns)", "smmDCompletionSeaMapsReady", "", "smmDCompletionSeaMaps", "", "", "on", "on");
	smmDTAdd(4, "completion.leprecondo", "look for one undiscovered Leprecondo furniture piece in its zone, up to smm.daily.completionLeprecondoTurns paid turns", "smmDCompletionLeprecondoReady", "", "smmDCompletionLeprecondo", "", "turns", "on", "on");
	smmDTAdd(4, "completion.heartstone", "steal Heartstone letters that spell a word still locked, up to smm.daily.completionHeartstoneTurns paid turns", "smmDCompletionHeartstoneReady", "", "smmDCompletionHeartstone", "", "turns", "on", "on");
	smmDTAdd(4, "completion.locket", "fight monsters the combat lover's locket lacks, with what is left of smm.daily.completionTurns paid turns", "smmDCompletionLocketReady", "", "smmDCompletionLocket", "", "turns", "on", "on");
	// 5 garbo. Open Spring Break Beach first when Yachtzee beats Shadow Rift so
	// forced.nc only defers once access is confirmed (falling back to Shadow Rift
	// on any ticket failure), then sword.seed, diet.pregarbo, and garbo.
	smmDTAdd(5, "yachtzee.access", "open Spring Break Beach (owned spare or price-capped ticket) when Yachtzee beats Shadow Rift", "smmDTYachtzeeAccessReady", "smmDTYachtzeeAccessDone", "smmDTYachtzeeAccess", "", "", "off", "on");
	smmDTAdd(5, "forced.nc", "spikes, Avalanches and Fiesta Exits at the Shadow Rift, before garbo (a paid Rift fight when no free fight is left)", "smmDTForcedReady", "", "smmDNForcedNoncombats", "smmDLForcedNoncombats", "turns", "legacy", "on");
	smmDTAdd(5, "sword.seed", "seed Sword of S Words target via locket (1 paid turn, exempt from museumTurns, after forced.nc)", "smmDTSwordSeedReady", "", "smmDTSwordSeed", "", "turns need=1", "off", "on");
	// plan v5 3.1 (#473): the ladder buys before garbo and the labyrinth, so its listings sell all day and
	// a long labyrinth or a cut day cannot skip it; between sword.seed and diet.pregarbo so no existing
	// order contract moves. Its buys are on their own ledger (smmPickaxeLedger.ash): the day's buying
	// budget is the same with or without it, and smm.daily.meatReserve keeps Meat for the diet and garbo.
	smmDTAdd(5, "crimbo.pickaxe", "Crimbo 2026: the pickaxe ladder at Uncle P's Antiques (smm.daily.crimboPickaxeResale: off, report or act): unsold pickaxes to the ask, then one purchase at a time while the price shown is at most 0.87 x the market, within smm.daily.crimboPickaxeFloat", "smmDCPReady", "", "smmDCPRun", "", "repeat", "off", "on");
	smmDTAdd(5, "diet.pregarbo", "diet.ash: fill remaining base organs, ready sweat and phase 2 turngen before garbo", "smmDTDietPreGarboReady", "", "smmDTDietPreGarbo", "", "", "on", "on");
	smmDTAdd(5, "crimbo.freekills", "Crimbo 2026: strictly 0-turn free kills (26-monster A-Z locket sweep first, then post-locket only if EV > garbo baseline)", "smmDCFreeKillsReady", "smmDCFreeKillsDone", "smmDCFreeKills", "", "nobuy", "off", "on");
	smmDTAdd(5, "completion.fax", "fight a wanted photocopy with the locket before garbo (1 completion turn). When run alone, ask and fetch if needed", "smmDCompletionFaxReady", "", "smmDCompletionFax", "", "turns nobuy", "on", "on");
	smmDTAdd(5, "garbo", "fence, garbo -N, unfence", "smmDTGarboReady", "smmDTGarboDone", "smmDTGarbo", "", "turns", "on", "on");
	smmDTAdd(5, "crimbo.labyrinth", "Crimbo 2026: spend the adventures garbo left (smm.daily.crimboTurns plus one a gem pile worth a turn) in the Endless Hell Labyrinth: gem piles and the Giant Vein, then veins, then rooms worth more than smm.daily.crimboStopValue (O with smm.daily.crimboTurnSplit); stops softly", "smmDTCrimboReady", "smmDCLDone", "smmDTCrimboLabyrinth", "", "turns", "off", "on");
	smmDTAdd(5, "halloween", "on Halloween: freecandy spends on trick-or-treat blocks all the adventures garbo left (it keeps smm.daily.halloweenGarboTurns), when a block beats the turn value", "smmDTHalloweenReady", "smmDHDone", "smmDHalloween", "", "turns", "off", "on");
	smmDTAdd(5, "crimbo.store.lab", "Crimbo 2026 (plan v5 1.12 d): right after the labyrinth (halloween, between them, runs only on Halloween), 3.2's conversion from owned spare gems, then crimbo.store's deposits and listings within the day's caps; the close runs both again", "smmDTStoreAfterLabReady", "", "smmDTStoreAfterLab", "", "nobuy", "off", "on");
	// 6 nightcap
	// after the completion phase, also on a day that runs it behind the labyrinth (#578)
	smmDTAdd(6, "eudora.late", "the correspondent switch that waited for today's New-You quest, or that eudora could not make", "smmDELateReady", "", "smmDELate", "", "nobuy", "off", "on");
	smmDTAdd(6, "nightcap.before", "beforeOverdrunkGoodNight: store, route, Oliver's Place, Shadow Rifts", "smmDTSoberAfterGarboReady", "", "smmDNBeforeOverdrunk", "smmDLBeforeOverdrunk", "turns", "legacy", "on");
	smmDTAdd(6, "diet.turngen", "diet.ash: chocolates, sausages and other turn generation", "smmDTSoberAfterGarboReady", "", "smmDTDietTurngen", "", "", "on", "on");
	// plan v5 2.6 / D5 (#515): after diet.turngen has made the day's late turns and before garbo.final spends them, so a
	// tower fight finds an adventure, a lost fight or Beaten Up cannot cost the labyrinth its turns, and garbo.final and
	// the nightcap recover on their own afterwards. Never overdrunk (the nightcap drink is in diet.finish, after it).
	smmDTAdd(6, "crimbo.tower", "Crimbo 2026: a guard tower standing on the live map is fought once with the labyrinth's macro when the winnability rule passes, else the alert 'guard tower standing, not fought' (smm.daily.crimboTowerFight: off, report or act); a failure is soft", "smmDTCrimboTowerReady", "", "smmDGTFightRun", "", "turns", "off", "on");
	smmDTAdd(6, "garbo.final", "fence, garbo down to the diet's stop point, unfence", "smmDTGarboFinalReady", "smmDTGarboFinalDone", "smmDTGarboFinal", "", "turns", "on", "on");
	smmDTAdd(6, "diet.finish", "diet.ash: the rest of the diet and the nightcap drink", "smmDTSoberAfterGarboReady", "smmDTOverdrunk", "smmDTDietFinish", "", "", "on", "on");
	smmDTAdd(6, "goodnight.adv", "good_night_adv: the overdrunk turns", "smmDTOverdrunkTurnsReady", "", "smmDNGoodNightAdv", "smmDLGoodNightAdv", "", "legacy", "on");
 smmDTAdd(6, "goodnight.adv.fax", "overdrunk fax fight", "smmDTOverdrunkTurnsReady", "smmDNFaxDone", "smmDNGoodNightFax", "smmDLGoodNightFax", "", "legacy", "on");
 smmDTAdd(6, "goodnight.adv.spinner", "overdrunk Time-Spinner fights", "smmDTOverdrunkTurnsReady", "smmDTSpinnerDone", "smmDNGoodNightSpinner", "smmDLGoodNightSpinner", "", "legacy", "on");
 smmDTAdd(6, "goodnight.adv.locket", "overdrunk locket fights", "smmDTOverdrunkTurnsReady", "smmDTLocketDone", "smmDNGoodNightLocket", "smmDLGoodNightLocket", "", "legacy", "on");
 smmDTAdd(6, "goodnight.adv.daycare", "Boxing Daycare scavenging", "smmDTOverdrunkTurnsReady", "", "smmDNGoodNightDaycare", "smmDLGoodNightDaycare", "", "legacy", "on");
 smmDTAdd(6, "halloween.leftover", "on Halloween: after the fixed overdrunk fights, every adventure left goes to trick-or-treat blocks instead of rolling over (freecandy, overdrunk)", "smmDHLeftoverReady", "smmDHLeftoverDone", "smmDHLeftover", "", "", "off", "on");
 smmDTAdd(6, "goodnight.adv.excess", "spend adventures above the rollover cap", "smmDTExcessReady", "", "smmDNGoodNightExcess", "smmDLGoodNightExcess", "", "legacy", "on");
 smmDTAdd(6, "goodnight", "good_night: rollover gear and free uses", "smmDTOverdrunkReady", "", "smmDNGoodNight", "smmDLGoodNight", "", "legacy", "on");
	// 7 close
	smmDTAdd(7, "close.unfence", "take back anything still closeted from a garbo run", "", "smmDTUnfenceDone", "smmDTUnfence", "", "repeat nobuy", "on", "on");
	// plan v5 1.12(c): before any closing buy, also on a day cut before the nightcap
	smmDTAdd(7, "close.outfit", "the rollover outfit when the run ends without goodnight's (no nightcap, last call, a failed garbo.final)", "smmDTRolloverOutfitReady", "", "smmDTRolloverOutfit", "", "repeat nobuy", "on", "on");
	smmDTAdd(7, "workshed.visit", "the evening workshed visit (smm.daily.workshedVisit: off, report or act; workshed plan 4.1): once goodnight is over, with today's change unused, the keeper installed and 15 minutes to rollover, install the visitor and take its first harvest; a stopped visit is finished by a later run the same day", "smmDWVReady", "", "smmDWV", "", "nobuy repeat", "on", "on");
	smmDTAdd(7, "workshed.surplus", "cabinet and TakerSpace goods short of #1 that the Museum pause holds (smm.daily.workshedSurplus: off, report or act; workshed plan 6.2, #613): lists the surplus, keeps the case's copies", "smmDWVSurplusReady", "", "smmDWVSurplus", "", "repeat nobuy", "on", "on");
	smmDTAdd(7, "garden.close", "the night's garden crop (garden.md 5.1), once the day's fighting is over: spores until the test night has passed, then the daily crop; an absence crop when one is declared", "smmDTGardenCloseReady", "", "smmDTGardenClose", "", "repeat nobuy", "on", "on");
	smmDTAdd(7, "close.book", "book the day's purchases from the session log as operating spend", "", "", "smmDTBook", "", "repeat nobuy", "on", "on");
	smmDTAdd(7, "free.crafts", "report candidate uses of daily free crafts", "smmDFCReady", "", "smmDFCRun", "", "repeat", "on", "on");
	smmDTAdd(7, "crimbo.shards", "Crimbo 2026 (#824): acquire shard of Helletite for Museum Top 10 via 0-turn crystal wall digging (owned spares -> Demonic Store gem rows -> discounted Uncle P's -> small Mall batches on final day; smm.daily.crimboShardDig: off, report or act)", "smmDCSHReady", "", "smmDCSHRun", "", "repeat", "off", "on");
	smmDTAdd(7, "crimbo.shop.close", "Crimbo 2026: A Demonic Store 1/10/100-gem Museum & arbitrage crafts after today's gems and garbo Meat", "smmDCShopReady", "smmDCShopDone", "smmDTCrimboShopClose", "", "", "off", "on");
	smmDTAdd(7, "crimbo.store", "Crimbo 2026: Display Case deposits up to the Museum target, spare copies listed within the daily sales caps", "smmDCStoreReady", "", "smmDTCrimboStore", "", "repeat nobuy", "off", "on");
	smmDTAdd(7, "crimbo.close", "Crimbo 2026 close (plan v5 3.6, D3, #824; smm.daily.crimboClose and crimboCloseBuy: off, report or act): from the notice or game day Jan 2, rankings refreshed, all permanent Crimbo Top-10 gaps cheapest-first then #1 gaps cheapest-first (craft vs mall across all 5 store tiers), everything else listed; the account's close list bought or crafted from the final day", "smmDCCReady", "", "smmDCCRun", "", "repeat", "off", "on");
	smmDTAdd(7, "close.store", "restock the store", "", "", "smmDNStore", "smmDLStore", "repeat", "legacy", "on");
	smmDTAdd(7, "crimbo.towerbuy", "D5: one demonhorn cap, one double-ended trumpet, and one d3-99 for inventory, once each, when none is held anywhere, at most smm.daily.crimboTowerCapCeiling / crimboTowerTrumpetCeiling / crimboTowerD399Ceiling and within the shared allowance (smm.daily.crimboTowerBuy: off, report or act)", "smmDTCrimboTowerBuyReady", "", "smmDGTBuyRun", "", "repeat", "off", "on");
	smmDTAdd(7, "close.spend", "budgeted buying: positive-return items, then Display Case items on sale", "smmDTSpendReady", "", "smmDNSpend", "smmDLSpend", "repeat", "legacy", "on");
	smmDTAdd(7, "close.report", "ledgers, price check and the daily resources still unused", "", "", "smmDTReport", "", "repeat nobuy", "on", "on");

	smmDHookCraftEnd = "smmDFCNormalEnd";
    smmDHookCraftRecovery = "smmDFCRecoverPending";
    gGoodNightMPReserveHook = "smmDFCReserveMP";
    smmSpendCraftDiscoverHook = "smmDFCDiscoverOffers";
    smmSpendCraftDispatchHook = "smmDFCDispatchOffer";
    gStockStorePendingOutputHook = "smmDFCHasPendingOutput";
    smmMuseumDepositOriginHook = "smmDFCDepositOrigin";
    smmDHookRunStart = "smmDTRunStart";
	smmDHookRunEnd = "smmDTRunEnd";
	smmDHookInterrupted = "smmCOnInterrupted";
	smmCFaxMapHook = "smmDTFaxMap";
	smmDHookDeferredAfter = "smmDTDeferredAfter";
	smmDHookProtectedTurns = "smmDTDeferredProtectedTurns";
	gOverdrunkSinkRunner = "smmDTOverdrunkSinkRun"; // #416: the excess burn's garbo sink
	gOverdrunkExtraSinksFn = "smmDTOverdrunkExtraSinks"; // #715: Crimbo 2026 overdrunk POI & wineglass combat sinks
	smmDHookFinishGoesOn = "smmDTFinishGoesOn"; // plan v5 1.12 (c), (e)
	return true;
}
boolean smmDTRegistered = smmDTRegisterAll();
