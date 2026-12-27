// Offline tests for plan v5 1.12 (d) (issue #524): crimbo.store, with 3.2's
// conversion, also runs right after crimbo.labyrinth. The order on the engine
// is checked in smmDailySafeFinishTest (stub tasks); this file checks the
// readiness rule, the real task table and that a second store run the same day
// is safe: the gem shop's same-day accrual (#404), no conversion beyond the
// day's cap and no listing beyond the day's cap. Nothing reaches the game.

import <smmDailyTasks.ash>

int checks;
int failures;
void check(boolean ok, string what) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + what, "red"); } }
string bodyOf(string src, string signature) {
	int at = src.index_of(signature);
	if (at < 0) return "";
	int eol = src.index_of("\n", at);
	if (eol > at && src.substring(at, eol).ends_with("}")) return src.substring(at, eol);
	int end = src.index_of("\n}", at);
	return end < 0 ? "" : src.substring(at, end + 2);
}

void testReady() {
	check(smmDTStoreAfterLabReadyFrom("", true, false) == "", "a labyrinth day whose labyrinth is finished: ready");
	check(smmDTStoreAfterLabReadyFrom("", true, true) == "crimbo.labyrinth has not finished today", "while the labyrinth is still to run, it waits");
	check(smmDTStoreAfterLabReadyFrom("", false, false) == "not a labyrinth day", "outside a labyrinth day it waits (the close's crimbo.store lists)");
	check(smmDTStoreAfterLabReadyFrom("smm.daily.crimboStore is false", true, false) == "smm.daily.crimboStore is false", "crimbo.store's own switch turns it off too");
	check(smmDTStoreLabShopWhyFrom("on", "") == "", "the conversion runs when crimbo.shop.close is on and A Demonic Store is open");
	check(smmDTStoreLabShopWhyFrom("off", "") == "crimbo.shop.close is off" && smmDTStoreLabShopWhyFrom("dry", "") == "crimbo.shop.close is dry",
		"crimbo.shop.close off or dry: the store pass lists without converting");
	check(smmDTStoreLabShopWhyFrom("on", "smm.daily.crimboShop is false") == "smm.daily.crimboShop is false", "and the shop's own switch is kept");
}

void testWiring() {
	boolean known = (smmDTaskIndex contains "crimbo.store.lab") && (smmDTaskIndex contains "crimbo.labyrinth");
	check(known, "crimbo.store.lab is registered");
	if (!known) return;
	SmmDTask t = smmDTasks[smmDTaskIndex["crimbo.store.lab"]];
	check(smmDTaskIndex["crimbo.store.lab"] == smmDTaskIndex["crimbo.labyrinth"] + 2 && smmDTaskIndex["halloween"] == smmDTaskIndex["crimbo.labyrinth"] + 1,
		"it follows crimbo.labyrinth; only halloween, which runs on Halloween alone, is between them");
	check(smmDTasks[smmDTaskIndex["halloween"]].ready_fn != "", "halloween waits on its own readiness test (Halloween only)");
	check(smmDTaskIndex["crimbo.store.lab"] < smmDTaskIndex["garbo.final"] && smmDTaskIndex["garbo.final"] < smmDTaskIndex["crimbo.shop.close"]
		&& smmDTaskIndex["crimbo.shop.close"] < smmDTaskIndex["crimbo.store"], "before garbo.final; the close's crimbo.shop.close and crimbo.store stay where they were");
	check(t.phase == 5 && t.nobuy && !t.repeatable && !t.spends_turns && t.done_fn == "", "phase 5, nobuy, once a day (the engine's done flag), spends no turns");
	check(t.mode_plan == "on" && t.mode_legacy == "off", "on in the plan, as crimbo.store");
	check(t.ready_fn == "smmDTStoreAfterLabReady" && t.do_fn == "smmDTStoreAfterLab", "its readiness and its run");
	check(smmDIsFinishTask(t) && !smmDIsTeardownTask(t), "it runs in the finish after a critical exhaustion on a labyrinth day (1.12 e), not in teardown alone");
	check(smmDCapacityLockAllowsTask("crimbo.store.lab"), "the capacity lock lets it run, as crimbo.store and crimbo.shop.close");

	string tasks = file_to_buffer("scripts/smmDailyTasks.ash").to_string();
	string run = bodyOf(tasks, "void smmDTStoreAfterLab()");
	check(run.contains_text("smmDCShopRows(task, false)") && run.contains_text("smmDCStoreAs(task, snap)")
		&& run.index_of("smmDCShopRows(") < run.last_index_of("smmDCStoreAs("), "it converts (owned spare gems only) before it lists, as 3.2 asks at both store runs");
	check(run.contains_text("smmDCShopMuseumRows(task, false)") && run.contains_text("smmDCPGemPickaxeRun(task, shopWhy, snap)")
		&& run.contains_text("smmDCShopResaleRows(task, gRun.plan.rowCopies)") && run.contains_text("smmDCPListManagedPickaxes(task, false)")
		&& run.contains_text("if (gRun.haltedPending) smmDCShopRows(task, false);")
		&& run.contains_text("smmDCShopRows(task, false, \"Hell diamond\")")
		&& run.index_of("smmDCShopMuseumRows(") < run.index_of("smmDCPGemPickaxeRun(")
		&& run.index_of("smmDCPGemPickaxeRun(") < run.index_of("smmDCShopResaleRows(")
		&& run.index_of("smmDCShopResaleRows(") < run.index_of("smmDCShopRows(task, false, \"Hell diamond\")")
		&& run.index_of("smmDCShopResaleRows(") < run.last_index_of("smmDCPListManagedPickaxes("),
		"in act mode smmDTStoreAfterLab runs Museum -> gem-pickaxe -> resale + Hell diamond resale (falling back to smmDCShopRows on haltedPending) -> managed pickaxe listing -> store");
	string closeShop = bodyOf(tasks, "void smmDTCrimboShopClose()");
	check(closeShop.contains_text("smmDCShopMuseumRows(task, true)") && closeShop.contains_text("smmDCPGemPickaxeRun(task, shopWhy, snap)")
		&& closeShop.contains_text("if (gRun.haltedPending) smmDCShopRows(task, true);")
		&& closeShop.contains_text("smmDCShopResaleRows(task, gRun.plan.rowCopies)")
		&& closeShop.index_of("smmDCShopResaleRows(task, gRun.plan.rowCopies)") < closeShop.last_index_of("smmDCShopRows(task, true)")
		&& closeShop.contains_text("if (smmSpendSpent() == spentBefore)")
		&& closeShop.contains_text("smmDSet(kSmmDCShopKey, smmDEpoch())"),
		"crimbo.shop.close wrapper runs Museum -> gem-pickaxe -> resale -> smmDCShopRows(task, true) for Hell diamond + mall-funded 1-gem resale allowance");
	string closeStore = bodyOf(tasks, "void smmDTCrimboStore()");
	check(closeStore.contains_text("smmDCPListManagedPickaxes(task, false)") && closeStore.contains_text("smmDCStoreAs(task, snap)")
		&& closeStore.index_of("smmDCPListManagedPickaxes(") < closeStore.index_of("smmDCStoreAs("),
		"crimbo.store wrapper lists managed pickaxes before running smmDCStoreAs");
	string crimbo = file_to_buffer("scripts/smmDailyCrimbo.ash").to_string();
	string rows = bodyOf(crimbo, "void smmDCShopRows(string task, boolean mallGems, string onlyGem)");
	check(rows != "" && !rows.contains_text("kSmmDCShopKey") && rows.contains_text("smmDCSpareGem(gem, worth, name + \" at A Demonic Store\", mallGems)")
		&& rows.contains_text("if (onlyGem != \"\" && gemName != onlyGem) continue;"),
		"the shared conversion does not mark crimbo.shop.close done, passes mallGems, and supports onlyGem filtering for Hell diamond");
	string snapFn = bodyOf(crimbo, "SmmDCStoreSnapshot smmDCStoreSnapshotNow(string task)");
	check(snapFn.contains_text("gemAskOn ? smmDCGemAskSearchNow(gem) : smmDCStoreRollingGemAskNow(gem)"),
		"SmmDCStoreSnapshot honors crimboGemAskMall=false by using rolling asks instead of bulk mall searches");
	check(bodyOf(crimbo, "void smmDCShop()").contains_text("smmDCShopRows(\"crimbo.shop.close\", true)")
		&& bodyOf(crimbo, "void smmDCShop()").contains_text("smmDSet(kSmmDCShopKey, smmDEpoch())"), "crimbo.shop.close fallback still runs with mall gems and marks itself done");
	check(bodyOf(crimbo, "void smmDCStore()").contains_text("smmDCStoreAs(\"crimbo.store\")"), "crimbo.store is the same run under its own name");
	// logged out there are no spare gems: without mall gems nothing is bought
	item ruby = smmDCItem("Hell ruby");
	if (ruby != $item[none]) check(!smmDCSpareGem(ruby, 1000000.0, "test", false), "with no spare gem and no mall gems the pass makes nothing");
}

void testSecondRun() {
	// listing: the day's cap counts copies listed by either run
	int first = smmDCListToday(30, 20, 0, 0);
	check(first == 20, "the store pass lists up to the day's cap (" + first + ")");
	check(smmDCListToday(15, 20, first, 14) == 0, "the close's run lists no more once the day's cap is listed, even after sales between the runs");
	check(smmDCListToday(15, 20, 12, 12) == 8, "a pass that listed less leaves the rest of the cap to the close");
	// conversion: the day's make target is fixed at the first pass; made copies count against it
	check(smmDCSMakeWantFrom(5, 5, 0, 0, 0) == 5 && smmDCSMakeWantFrom(5, 5, 3, 3, 0) == 2 && smmDCSMakeWantFrom(5, 5, 5, 5, 0) == 0,
		"the close's conversion makes only what the day's target still allows after the store pass");
	check(smmDCMakeToday(2, 3, 5) == 0 && smmDCMakeToday(2, 3, 4) == 1, "with crimboArbitrage off the same: gap + cap less those made today");
	// #404: gems sold between the two runs on the same day accrue to the next day's measurement
	SmmDCSGemShop [int] m = smmDCSParseGemShopFrom("");
	smmDCSNoteGemShopFrom(m, 7, 100, 0, 20); // the store pass lists 20
	smmDCSNoteGemShopFrom(m, 7, 100, 14, 25); // the close finds 14 (6 sold) and lists 11 more
	check(m[7].accrued == 6 && m[7].sales == -1 && m[7].shopAfter == 25, "6 gems sold between the store pass and the close are kept as accrued");
	smmDCSNoteGemShopFrom(m, 7, 101, 20, 20); // the next day: 5 more sold overnight
	check(m[7].sales == 11 && m[7].accrued == 0, "the next day's own sales count both: (5 + 6) / 1 day");
	// the chisel: one a game day, so the close takes no second one out
	check(smmDCChiselActionFrom(true, 3, 90000, "", true) == "skip: one was listed today", "a chisel the store pass listed is not followed by a second at the close");
}

void main() {
	smmDTestMode = true;
	smmDJournalOverride = "smm-daily-test-storelab.txt";
	try {
		testReady();
		testWiring();
		testSecondRun();
	} finally {
		clear(smmDTestProps);
	}
	if (failures == 0) print("PASS smmDailyStoreAfterLabTest: " + checks + " checks");
	else print("FAILED smmDailyStoreAfterLabTest: " + failures + " of " + checks + " checks", "red");
}
