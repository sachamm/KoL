// Offline tests for smmDaily's spending arithmetic, session-log booking,
// fence record, garbo arguments and audit table. Run by
// tests/smmdaily-tests.sh in a logged-out KoLmafia.

import <smmDailyTasks.ash>

int checks;
int failures;

void check(boolean ok, string what) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL: " + what, "red");
	}
}

void same(string got, string want, string what) {
	check(length(got) == length(want) && got.index_of(want) == 0, what + ": got '" + got + "', want '" + want + "'");
}

void testAllowance() {
	check(smmSpendAllowance(1000000, 0, 0, 0.5) == 500000, "half of the day's net");
	check(smmSpendAllowance(1000000, 0, 300000, 0.5) == 200000, "operating spend comes out of the allowance");
	check(smmSpendAllowance(1000000, 150000, 300000, 0.5) == 50000, "and so do smmSpend's own buys");
	check(smmSpendAllowance(1000000, 200000, 300000, 0.5) == 0, "exactly used up");
	check(smmSpendAllowance(1000000, 400000, 300000, 0.5) == 0, "over the cap is 0, not negative");
	check(smmSpendAllowance(-50000, 0, 0, 0.5) == 0, "nothing on a losing day");
	check(smmSpendAllowance(0, 0, 250000, 0.5) == 0, "operating spend with no net leaves nothing");
	check(smmSpendAllowance(999, 0, 0, 0.5) == 499, "rounds down");
	check(smmSpendAllowance(1000000, 0, 0, 0.25) == 250000, "a smaller fraction");
	check(smmSpendAllowance(1000000, -5, -5, 0.5) == 500000, "negative inputs cannot add allowance");
 check(smmSpendAllowance(1000000, 100000, 100000, 50000, 0.5) == 250000, "diet cash shares the same half-net cap instead of funding extra collection purchases");
 check(smmSpendAllowance(1000000, 0, 0, 1.0) == 500000, "even direct arithmetic callers cannot exceed half the net");
 check(smmSpendAllowance(1000000, 0, 0, -5, 0.5) == 500000, "negative diet input cannot increase allowance");
 check(smmDBudgetProblem(1000000, 200000, 200000, 100000, 0.5) == "", "all cash commitments exactly at the shared cap pass");
 check(smmDBudgetProblem(1000000, 200000, 200000, 100001, 0.5) != "", "one Meat over the shared cap remains a financial problem");
 check(smmDBudgetProblem(-1000, 0, 0, 1, 0.5) != "", "a losing day cannot claim compliant positive spending");
}

string kLog =
	"mallsearch \"drum machine\"\n"
	+ "\n"
	+ "buy 1 drum machine for 3400 each from shop #1733788 on 20261123\n"
	+ "Preference _concoctionDatabaseRefreshes changed from 109 to 110\n"
	+ "> newly acquired 1 drum machine @ 3400\n"
	+ "buy 3 drum machine for 3500 each from shop #22 on 20261123\r\n"
	+ "buy 1 oversized sparkler for 900 each from Clan Underground Fireworks Shop\n"
	+ "You spent 900 Meat\n"
	+ "buy 7 turtle pheromones for 500 each from Smacketeria\n"
	+ "buy 2 recipe for disaster for 1,250 each from shop #5 on 20261123\n"
	+ "Trade 1 flimsy hardwood scraps for 1 maple magnet\n"
	+ "> buy 5 would-be command for 100 each from shop #1 on 20261123\n"
	+ "buy 0 nothing for 100 each from shop #9 on 20261123\n"
	+ "buy 1 free thing for 0 each from shop #9 on 20261123\n"
	+ "[182] Cook 1 Vegetable of Jarlsberg + 1 Vegetable of Jarlsberg\n"
	+ "buy 1 bubblin' crude for 120 each from shop #3888700 on 20261123";

void testPurchases() {
	SmmDPurchase [int] p = smmDParsePurchases(kLog);
	check(count(p) == 6, "six purchases found, got " + count(p));
	same(p[0].name, "drum machine", "item name");
	check(p[0].quantity == 1 && p[0].price == 3400 && p[0].mall, "mall purchase fields");
	same(p[0].source, "shop #1733788", "the date is not part of the shop");
	check(p[1].quantity == 3 && p[1].price == 3500 && p[1].mall, "a line ending in CRLF");
	same(p[2].source, "Clan Underground Fireworks Shop", "NPC store name");
	check(!p[2].mall && !p[3].mall, "NPC purchases are not mall purchases");
	same(p[4].name, "recipe for disaster", "an item with ' for ' in its name");
	check(p[4].price == 1250, "a price with a comma");
	same(p[5].name, "bubblin' crude", "the last line, with no newline after it");
	check(smmDPurchaseTotal(p) == 3400 + 3 * 3500 + 900 + 7 * 500 + 2 * 1250 + 120, "total Meat");
	check(count(smmDParsePurchases("")) == 0, "an empty log has no purchases");

	SmmDBought [int] bought = smmDMallBought(p);
	check(count(bought) == 3, "three items bought in the mall");
	same(bought[0].name, "drum machine", "biggest spend first");
	check(bought[0].quantity == 4 && bought[0].paid == 13900, "copies of one item are added up");
	same(bought[2].name, "bubblin' crude", "smallest spend last");
}

void testGarboPurchaseSegments() {
	string buy = "buy 1 seal tooth for 500 each from shop #5 on 20261211\n";
	string begin = "smmDaily garbo BEGIN run|diet.finish|1\n";
	string finish = "smmDaily garbo END run|diet.finish|1\n";
	SmmDPurchase [int] p = smmDParsePurchases("smmDaily: diet.finish [on] - finish\n" + buy + begin + buy + finish + buy);
	check(count(p) == 3 && !p[0].garbo && p[1].garbo && !p[2].garbo, "diet.finish exempts only the nested garbo command's buys");
	p = smmDParsePurchases("smmDaily: garbo [on] - garbo\n" + begin + buy + finish + buy);
	check(p[0].garbo && !p[1].garbo, "manual purchases after garbo remain audited without a later task header");
	p = smmDParsePurchases(begin + buy + buy);
	check(!p[0].garbo && !p[1].garbo, "an interrupted command without END exempts no purchases");
	p = smmDParsePurchases(begin + buy + "smmDaily garbo END wrong\n" + buy + finish);
	check(!p[0].garbo && !p[1].garbo, "a mismatched END invalidates the incomplete segment");
	p = smmDParsePurchases(begin + buy + "smmDaily garbo BEGIN next\n" + buy + "smmDaily garbo END next\n" + buy);
	check(!p[0].garbo && p[1].garbo && !p[2].garbo, "a new BEGIN abandons a stale segment and permits a complete later command");
	p = smmDParsePurchases("> smmDaily garbo BEGIN first\r\n" + buy + "> smmDaily garbo END first\r\n" + buy + begin + buy + finish);
	check(p[0].garbo && !p[1].garbo && p[2].garbo, "multiple completed segments support CLI prefixes and CRLF");
	// KoLmafia's logprint writes " > smmDaily garbo BEGIN <id>" (a space before the
	// "> "), as in every session log from 14 to 23 Dec 2026 (#304).
	string realBegin = " > smmDaily garbo BEGIN 20261223:231:2771003|garbo|1798076705041\n";
	string realEnd = " > smmDaily garbo END 20261223:231:2771003|garbo|1798076705041\n";
	string realBuy = "buy 29 drum machine for 3250 each from shop #1733788 on 20261223\n";
	p = smmDParsePurchases(buy + realBegin + realBuy + "\n" + realEnd + buy);
	check(count(p) == 3 && !p[0].garbo && p[1].garbo && !p[2].garbo, "a real logprint segment (leading space before \"> \") is matched");
	p = smmDParsePurchases(realBegin + realBuy);
	check(!p[0].garbo && p[0].openGarbo, "a real logprint BEGIN with no END is an open segment");
	check(smmDHasOpenGarboSegment(realBegin + realBuy) && smmDOpenGarboSegmentStart(realBegin + realBuy) == length(realBegin) - 1, "the open real segment starts at the end of its BEGIN line");
	check(!smmDHasOpenGarboSegment(realBegin + realBuy + realEnd) && smmDOpenGarboSegmentStart(realBegin + realBuy + realEnd) == -1, "a real END closes it");
	p = smmDParsePurchases("\t>\tsmmDaily garbo BEGIN tab\n" + buy + "> smmDaily garbo END tab\n");
	check(p[0].garbo, "blanks around the \">\" are allowed");
	p = smmDParsePurchases("x > smmDaily garbo BEGIN quoted\n" + buy + "x > smmDaily garbo END quoted\n");
	check(!p[0].garbo, "a marker quoted inside other text is not a segment");
	SmmDPurchaseBooking real = smmDBookPurchaseLog(buy + realBegin + realBuy + realEnd, 0, 0, 0, 0, true, "");
	check(real.garbo == 94250 && real.operating == 500, "a real logprint segment books into garbo, not operating: garbo " + real.garbo + ", operating " + real.operating);
	p = smmDParsePurchases("smmDaily: garbo.final [on] - garbo\n" + buy);
	check(!p[0].garbo, "legacy task headers alone never establish a garbo exemption");
}

void testGarboSpendCarveout() {
	string dietBuy = "buy 2 spooky hi mein for 15,000 each from shop #11 on 20261213\n"; // 30,000
	string spendBuy = "buy 1 seal tooth for 5,000 each from shop #12 on 20261213\n"; // 5,000
	string manualBuy = "buy 1 drum machine for 20,000 each from shop #13 on 20261213\n"; // 20,000
	string garboSeg1 = "smmDaily garbo BEGIN 20261213:1|garbo|100\n"
		+ "buy 1 one-day ticket to Dinseylandfill for 150,000 each from shop #21 on 20261213\n"
		+ "buy 100 oversized sparkler for 1,000 each from Clan Underground Fireworks Shop\n" // NPC buy inside garbo
		+ "smmDaily garbo END 20261213:1|garbo|100\n"; // 250,000 garbo
	string garboSeg2 = "smmDaily garbo BEGIN 20261213:1|garbo.final|200\n"
		+ "buy 4 drum machine for 10,000 each from shop #22 on 20261213\n"
		+ "smmDaily garbo END 20261213:1|garbo.final|200\n"; // 40,000 garbo
	string dietFinishSeg = "smmDaily: diet.finish [on] - finish\n"
		+ "buy 1 resolution: be wealthier for 12,000 each from shop #23 on 20261213\n" // 12,000 diet
		+ "smmDaily garbo BEGIN 20261213:1|diet.finish|300\n"
		+ "buy 300,000 meat-cost item for 1 each from shop #24 on 20261213\n"
		+ "smmDaily garbo END 20261213:1|diet.finish|300\n" // 300,000 garbo (pushes total garbo > half-net!)
		+ "buy 1 spices for 3,000 each from shop #25 on 20261213\n"; // 3,000 manual after garbo
	string unmatchedGarbo = "smmDaily garbo BEGIN 20261213:1|garbo|400\n"
		+ "buy 1 interrupted item for 500,000 each from shop #26 on 20261213\n"; // 500,000 unmatched -> operating!
	string recoveredGarbo = "smmDaily garbo BEGIN 20261213:1|garbo|500\n"
		+ "buy 1 resumed item for 15,000 each from shop #27 on 20261213\n"
		+ "smmDaily garbo END 20261213:1|garbo|500\n"; // 15,000 matched garbo

	// Helper totals check
	SmmDPurchase [int] parsed = smmDParsePurchases(dietBuy + garboSeg1 + manualBuy + unmatchedGarbo);
	check(smmDGarboPurchaseTotal(parsed) == 250000, "garbo total sums matched mall and NPC buys only");
	check(smmDNonGarboPurchaseTotal(parsed) == 30000 + 20000 + 500000, "non-garbo total includes diet, manual, and unmatched garbo buys");
	check(smmDPurchaseTotal(parsed) == smmDGarboPurchaseTotal(parsed) + smmDNonGarboPurchaseTotal(parsed), "garbo and non-garbo totals partition the purchase log");

	int oldOffset = smmSpendLogOffset;
	int oldPurchases = smmSpendLogPurchases;
	int oldOpenGarbo = smmSpendOpenGarbo;
	boolean oldVerified = smmSpendOperatingVerified;
	try {
		smmSpendOperatingTestMode = true;
		smmSpendOperatingTestPlayer = 42;
		smmSpendOperatingTestHasLog = true;

		// Run identical multi-step scenario independently through smmSpendRefreshOperating()
		// and smmDBookPurchases() and verify exact agreement at every step.
		string [int] stepLog;
		int [int] stepDiet;
		int [int] wantGarbo;
		int [int] wantOperating;
		string [int] stepLabel;

		stepLog[0] = dietBuy + spendBuy + manualBuy;
		stepDiet[0] = 30000; wantGarbo[0] = 0; wantOperating[0] = 20000;
		stepLabel[0] = "before garbo: only manual spend books as operating";

		stepLog[1] = stepLog[0] + garboSeg1;
		stepDiet[1] = 30000; wantGarbo[1] = 250000; wantOperating[1] = 20000;
		stepLabel[1] = "matched garbo segment books into _smm.spend.garbo without raising operating spend";

		stepLog[2] = stepLog[1] + garboSeg2;
		stepDiet[2] = 30000; wantGarbo[2] = 290000; wantOperating[2] = 20000;
		stepLabel[2] = "garbo.final accumulates monotonically into _smm.spend.garbo";

		stepLog[3] = stepLog[2] + dietFinishSeg;
		stepDiet[3] = 42000; wantGarbo[3] = 590000; wantOperating[3] = 23000;
		stepLabel[3] = "diet.finish nested garbo spend-down carves out garbo while booking post-garbo manual buy";

		stepLog[4] = stepLog[3];
		stepDiet[4] = 42000; wantGarbo[4] = 590000; wantOperating[4] = 23000;
		stepLabel[4] = "rerun on unchanged log is idempotent for both garbo and operating spend";

		stepLog[5] = stepLog[4] + unmatchedGarbo;
		stepDiet[5] = 42000; wantGarbo[5] = 590000; wantOperating[5] = 23000;
		stepLabel[5] = "trailing open garbo segment stays provisional (not burned into committed operating) until superseded or closed";

		stepLog[6] = stepLog[5] + recoveredGarbo;
		stepDiet[6] = 42000; wantGarbo[6] = 605000; wantOperating[6] = 523000;
		stepLabel[6] = "later matched garbo segment carves out while superseded unmatched segment commits to operating";

		stepLog[7] = "";
		stepDiet[7] = 42000; wantGarbo[7] = 605000; wantOperating[7] = 523000;
		stepLabel[7] = "truncated log preserves both _smm.spend.garbo and _smm.spend.operating monotonically";

		int [int] refreshGarbo;
		int [int] refreshOperating;
		int [int] refreshEffective;
		int [int] bookGarbo;
		int [int] bookOperating;

		// Pass 1: standalone smmSpendRefreshOperating()
		clear(smmSpendOperatingTestProperties);
		smmSpendOperatingTestProperties[kSmmSpendStartKey] = "1000000";
		smmSpendOperatingTestProperties[kSmmSpendSpentKey] = "5000";
		smmSpendOperatingTestProperties[kSmmSpendLogAdjustmentKey] = "0";
		smmSpendOperatingTestProperties[kSmmSpendOperatingKey] = "0";
		smmSpendOperatingTestProperties[kSmmSpendGarboKey] = "0";
		smmSpendLogOffset = 0;
		smmSpendLogPurchases = 0;
		smmSpendOpenGarbo = 0;
		foreach i, log in stepLog {
			smmSpendOperatingTestProperties["_smm.diet.bought"] = stepDiet[i].to_string();
			smmSpendOperatingTestLog = log;
			smmSpendRefreshOperating();
			refreshGarbo[i] = smmSpendOperatingProperty(kSmmSpendGarboKey).to_int();
			refreshOperating[i] = smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int();
			refreshEffective[i] = smmSpendEffectiveOperating();
			check(smmSpendOperatingVerified && refreshGarbo[i] == wantGarbo[i] && refreshOperating[i] == wantOperating[i],
				"smmSpendRefreshOperating step " + i + " (" + stepLabel[i] + "): garbo=" + refreshGarbo[i] + " op=" + refreshOperating[i]);
		}

		// Verify D4 allowance & budget-problem outcomes at step 3 (590k matched garbo > 500k half-net!)
		// vs step 5 (500k open garbo provisionally consumes live allowance without burning committed operating)
		// vs step 6 (superseded 500k unmatched garbo permanently commits to operating and triggers smmDBudgetProblem()).
		check(smmSpendAllowance(1000000, 5000, refreshEffective[3], stepDiet[3], 0.5) == 430000,
			"590k matched garbo purchases do not reduce smmSpendAllowance() on 1M net");
		check(smmDBudgetProblem(1000000, 5000, refreshOperating[3], stepDiet[3], 0.5) == "",
			"590k matched garbo purchases do not trigger smmDBudgetProblem()");
		check(refreshEffective[5] == 523000 && smmSpendAllowance(1000000, 5000, refreshEffective[5], stepDiet[5], 0.5) == 0,
			"open garbo segment provisionally consumes smmSpendAllowance() while unresolved");
		check(smmSpendAllowance(1000000, 5000, refreshOperating[6], stepDiet[6], 0.5) == 0,
			"superseded unmatched garbo segment consumes smmSpendAllowance()");
		check(smmDBudgetProblem(1000000, 5000, refreshOperating[6], stepDiet[6], 0.5) != "",
			"superseded unmatched garbo segment pushing over half-net triggers smmDBudgetProblem()");

		// Pass 2: daily close smmDBookPurchases() on the exact same step sequence
		clear(smmSpendOperatingTestProperties);
		smmSpendOperatingTestProperties[kSmmSpendStartKey] = "1000000";
		smmSpendOperatingTestProperties[kSmmSpendSpentKey] = "5000";
		smmSpendOperatingTestProperties[kSmmSpendLogAdjustmentKey] = "0";
		smmSpendOperatingTestProperties[kSmmSpendOperatingKey] = "0";
		smmSpendOperatingTestProperties[kSmmSpendGarboKey] = "0";
		foreach i, log in stepLog {
			smmSpendOperatingTestProperties["_smm.diet.bought"] = stepDiet[i].to_string();
			smmSpendOperatingTestLog = log;
			int ret = smmDBookPurchases();
			bookGarbo[i] = smmSpendOperatingProperty(kSmmSpendGarboKey).to_int();
			bookOperating[i] = smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int();
			check(ret == bookOperating[i] && bookGarbo[i] == refreshGarbo[i] && bookOperating[i] == refreshOperating[i],
				"smmDBookPurchases matches smmSpendRefreshOperating at step " + i + " (" + stepLabel[i] + ")");
		}

		// Pass 3: alternating refresh -> book -> refresh on growing log with NPC logAdjustment
		clear(smmSpendOperatingTestProperties);
		smmSpendOperatingTestProperties[kSmmSpendStartKey] = "1000000";
		smmSpendOperatingTestProperties[kSmmSpendSpentKey] = "5000";
		smmSpendOperatingTestProperties[kSmmSpendLogAdjustmentKey] = "2000"; // e.g., NPC pants discount discrepancy
		smmSpendOperatingTestProperties["_smm.diet.bought"] = "30000";
		smmSpendOperatingTestProperties[kSmmSpendOperatingKey] = "0";
		smmSpendOperatingTestProperties[kSmmSpendGarboKey] = "0";
		smmSpendOperatingTestLog = dietBuy + spendBuy + manualBuy + garboSeg1;
		smmSpendRefreshOperating();
		int altGarbo1 = smmSpendOperatingProperty(kSmmSpendGarboKey).to_int();
		int altOp1 = smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int();
		int altRet = smmDBookPurchases();
		check(altGarbo1 == 250000 && altOp1 == 18000 && altRet == 18000
			&& smmSpendOperatingProperty(kSmmSpendGarboKey).to_int() == 250000,
			"alternating smmSpendRefreshOperating and smmDBookPurchases agree with NPC logAdjustment");

		// Pass 4: truncated log + subsequent non-garbo manual purchase must not let
		// persisted _smm.spend.garbo act as a credit against operating spend.
		string postTruncManual = "buy 1 manual post-truncation item for 100,000 each from shop #28 on 20261213\n";
		string postTruncGarbo = "smmDaily garbo BEGIN 20261213:1|garbo|600\n"
			+ "buy 1 post-trunc garbo item for 50,000 each from shop #29 on 20261213\n"
			+ "smmDaily garbo END 20261213:1|garbo|600\n";
		clear(smmSpendOperatingTestProperties);
		smmSpendOperatingTestProperties[kSmmSpendStartKey] = "1000000";
		smmSpendOperatingTestProperties[kSmmSpendSpentKey] = "0";
		smmSpendOperatingTestProperties[kSmmSpendLogAdjustmentKey] = "0";
		smmSpendOperatingTestProperties["_smm.diet.bought"] = "0";
		smmSpendOperatingTestProperties[kSmmSpendOperatingKey] = "0";
		smmSpendOperatingTestProperties[kSmmSpendGarboKey] = "0";
		smmSpendOperatingTestLog = garboSeg1; // 250,000 matched garbo
		smmSpendRefreshOperating();
		check(smmSpendOperatingProperty(kSmmSpendGarboKey).to_int() == 250000
			&& smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int() == 0,
			"initial matched garbo run books 250k garbo and 0 operating");
		smmSpendOperatingTestLog = postTruncManual; // log truncated, then 100k manual buy
		smmSpendRefreshOperating();
		check(smmSpendOperatingProperty(kSmmSpendGarboKey).to_int() == 250000
			&& smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int() == 100000,
			"smmSpendRefreshOperating: truncated log + 100k manual buy books 100k operating while keeping 250k garbo");
		int truncBookRet = smmDBookPurchases();
		check(truncBookRet == 100000
			&& smmSpendOperatingProperty(kSmmSpendGarboKey).to_int() == 250000
			&& smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int() == 100000,
			"smmDBookPurchases: truncated log + 100k manual buy agrees with refresh");
		// Truncated log with both a smaller new matched garbo buy (50k < 250k) and a 100k manual buy
		smmSpendOperatingTestProperties[kSmmSpendOperatingKey] = "0";
		smmSpendOperatingTestLog = postTruncGarbo + postTruncManual;
		smmSpendRefreshOperating();
		check(smmSpendOperatingProperty(kSmmSpendGarboKey).to_int() == 250000
			&& smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int() == 100000,
			"truncated log subtracts only the 50k garbo present in the current log, leaving 100k operating");
		check(smmDBookPurchases() == 100000
			&& smmSpendOperatingProperty(kSmmSpendGarboKey).to_int() == 250000,
			"smmDBookPurchases also subtracts only in-log garbo on a truncated log");

		// Pass 5: per-run garbo report delta uses the garbo ledger (smmDTGarboSpendSnapshot)
		clear(smmSpendOperatingTestProperties);
		smmSpendOperatingTestProperties[kSmmSpendStartKey] = "1000000";
		smmSpendOperatingTestProperties[kSmmSpendSpentKey] = "5000";
		smmSpendOperatingTestProperties[kSmmSpendLogAdjustmentKey] = "0";
		smmSpendOperatingTestProperties["_smm.diet.bought"] = "30000";
		smmSpendOperatingTestProperties[kSmmSpendOperatingKey] = "0";
		smmSpendOperatingTestProperties[kSmmSpendGarboKey] = "0";
		smmSpendOperatingTestLog = dietBuy + spendBuy + manualBuy;
		int opBefore1 = smmDBookPurchases();
		int garboBefore1 = smmDTGarboSpendSnapshot();
		smmSpendOperatingTestLog = dietBuy + spendBuy + manualBuy + garboSeg1;
		int opAfter1 = smmDBookPurchases();
		int garboBought1 = max(0, smmDTGarboSpendSnapshot() - garboBefore1);
		check(opAfter1 - opBefore1 == 0 && garboBought1 == 250000,
			"per-run garbo delta reports 250k from garbo ledger while operating delta stays 0");
		int garboBefore2 = smmDTGarboSpendSnapshot();
		smmSpendOperatingTestLog = dietBuy + spendBuy + manualBuy + garboSeg1 + garboSeg2;
		smmDBookPurchases();
		int garboBought2 = max(0, smmDTGarboSpendSnapshot() - garboBefore2);
		check(garboBought2 == 40000,
			"second garbo run delta reports only its own 40k purchases");

		// Pass 6: booking mid-segment (after BEGIN, before END) then again after END
		// must leave committed operating spend unchanged once the segment closes,
		// while day close (commitOpen=true) commits an abandoned open segment.
		string openSegPrefix = "smmDaily garbo BEGIN 20261213:1|garbo|700\n"
			+ "buy 1 mid-run ticket for 250,000 each from shop #30 on 20261213\n";
		string openSegEnd = "smmDaily garbo END 20261213:1|garbo|700\n";
		clear(smmSpendOperatingTestProperties);
		smmSpendOperatingTestProperties[kSmmSpendStartKey] = "1000000";
		smmSpendOperatingTestProperties[kSmmSpendSpentKey] = "0";
		smmSpendOperatingTestProperties[kSmmSpendLogAdjustmentKey] = "0";
		smmSpendOperatingTestProperties["_smm.diet.bought"] = "0";
		smmSpendOperatingTestProperties[kSmmSpendOperatingKey] = "0";
		smmSpendOperatingTestProperties[kSmmSpendGarboKey] = "0";
		smmSpendOpenGarbo = 0;
		smmSpendOperatingTestLog = manualBuy; // 20,000
		smmSpendRefreshOperating();
		check(smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int() == 20000 && smmSpendEffectiveOperating() == 20000,
			"before BEGIN: committed and effective operating both 20k");
		smmSpendOperatingTestLog = manualBuy + openSegPrefix; // BEGIN + 250k buy, no END yet
		smmSpendRefreshOperating();
		check(smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int() == 20000
			&& smmSpendOperatingProperty(kSmmSpendGarboKey).to_int() == 0
			&& smmSpendOpenGarbo == 250000
			&& smmSpendEffectiveOperating() == 270000,
			"mid-segment refresh keeps committed operating at 20k while reserving 250k open garbo");
		int midBookRet = smmDBookPurchases();
		check(midBookRet == 20000 && smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int() == 20000
			&& smmSpendOpenGarbo == 250000,
			"mid-segment smmDBookPurchases() also keeps committed operating at 20k");
		smmSpendOperatingTestLog = manualBuy + openSegPrefix + openSegEnd; // END arrives
		smmSpendRefreshOperating();
		check(smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int() == 20000
			&& smmSpendOperatingProperty(kSmmSpendGarboKey).to_int() == 250000
			&& smmSpendOpenGarbo == 0
			&& smmSpendEffectiveOperating() == 20000,
			"after END arrives: 250k moves cleanly to garbo ledger and operating stays 20k");
		// Now simulate an interrupted trailing open segment committed at day close
		smmSpendOperatingTestLog = manualBuy + openSegPrefix + openSegEnd + unmatchedGarbo;
		int closeRet = smmDBookPurchases(true);
		check(closeRet == 520000
			&& smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int() == 520000
			&& smmSpendOpenGarbo == 0
			&& smmDBudgetProblem(1000000, 0, closeRet, 0, 0.5) != "",
			"day-close smmDBookPurchases(true) commits an abandoned open segment into operating spend");
		// A refresh after that commit, with the segment still open, must not
		// reserve the committed purchases a second time (operating + open).
		smmSpendRefreshOperating();
		check(smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int() == 520000
			&& smmSpendOpenGarbo == 0
			&& smmSpendEffectiveOperating() == 520000,
			"refresh after committing an open segment does not count its purchases twice");
		smmSpendOperatingTestLog = manualBuy + openSegPrefix + openSegEnd + unmatchedGarbo
			+ "buy 1 later ticket for 10,000 each from shop #32 on 20261213\n";
		smmSpendRefreshOperating();
		check(smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int() == 520000
			&& smmSpendOpenGarbo == 10000
			&& smmSpendEffectiveOperating() == 530000,
			"a buy after the commit, still inside the open segment, is reserved on its own");
		check(smmDBookPurchases(true) == 530000 && smmSpendOpenGarbo == 0 && smmSpendEffectiveOperating() == 530000,
			"a second commit adds only the new buy");

		// smmSpend's own buy inside an abandoned open segment is on its own
		// ledger (_smm.spend.spent), so the open reserve leaves it out.
		clear(smmSpendOperatingTestProperties);
		smmSpendOperatingTestProperties[kSmmSpendStartKey] = "1000000";
		smmSpendOperatingTestProperties[kSmmSpendSpentKey] = "50000";
		smmSpendOperatingTestProperties[kSmmSpendLogAdjustmentKey] = "0";
		smmSpendOperatingTestProperties["_smm.diet.bought"] = "0";
		smmSpendOperatingTestProperties[kSmmSpendOperatingKey] = "0";
		smmSpendOperatingTestProperties[kSmmSpendGarboKey] = "0";
		smmSpendOpenGarbo = 0;
		smmSpendOperatingTestLog = "smmDaily garbo BEGIN 20261213:1|garbo|750\n"
			+ "buy 1 crashed ticket for 100,000 each from shop #33 on 20261213\n"
			+ "buy 1 spend item for 50,000 each from shop #34 on 20261213\n";
		smmSpendRefreshOperating();
		check(smmSpendOpenGarbo == 100000 && smmSpendEffectiveOperating() == 100000,
			"an open segment's reserve leaves out smmSpend's own buys, which are already booked as spent");

		// Negative stored property values cannot reduce totals or produce negative spend
		smmSpendOperatingTestProperties[kSmmSpendGarboKey] = "-500";
		smmSpendOperatingTestProperties[kSmmSpendOperatingKey] = "-200";
		smmSpendOperatingTestLog = "";
		smmSpendRefreshOperating();
		check(smmSpendOperatingProperty(kSmmSpendGarboKey).to_int() == 0
			&& smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int() == 0,
			"negative stored spend properties clamp safely to 0");
	} finally {
		clear(smmSpendOperatingTestProperties);
		smmSpendOperatingTestMode = false;
		smmSpendOperatingTestPlayer = 0;
		smmSpendOperatingTestHasLog = true;
		smmSpendOperatingTestLog = "";
		smmSpendLogOffset = oldOffset;
		smmSpendLogPurchases = oldPurchases;
		smmSpendOpenGarbo = oldOpenGarbo;
		smmSpendOperatingVerified = oldVerified;
	}
}

void testBooking() {
	check(smmDOperatingFrom(10000, 4000, 0) == 6000, "the log's total less smmSpend's own buys");
	check(smmDOperatingFrom(10000, 0, 0) == 10000, "all of it when smmSpend bought nothing");
	check(smmDOperatingFrom(10000, 4000 + 3500, 0) == 2500, "the diet's purchases are on its own budget, so they come off too");
	check(smmDDietBudgetFrom("") == 1000000, "the diet's budget has a default");
	check(smmDDietBudgetFrom("250000") == 250000, "smm.diet.budget sets the diet's budget");
	check(smmDDietBudgetFrom("0") == 0, "a budget of 0 buys nothing");
	check(smmDDietBudgetFrom("-5") == 0, "a negative budget is 0");
	check(smmDDietBudgetFrom("lots") == 1000000, "a budget that is not a number is the default");
	check(smmDOperatingFrom(3000, 4000, 0) == 0, "never negative");
	check(smmDOperatingFrom(10000, 4000, 9000) == 9000, "never goes down within a day");
	check(smmDOperatingFrom(0, 0, 0) == 0, "an empty log books nothing");

	check(smmDOverpaid(3, 3600, 1000.0) == 300, "Meat above the price cap (the average sale price plus 10%)");
	check(smmDOverpaid(3, 3300, 1000.0) == 0, "up to the average plus 10% is not overpaying");
	check(smmDOverpaid(3, 2700, 1000.0) == 0, "under the average is not overpaying");
	check(smmDOverpaid(3, 3300, 0.0) == 0, "an unknown average claims nothing");
	check(smmDOverpaid(2, 2201, 1000.4) == 1, "the per-copy integer price cap rounds down, as purchases do");
}

void testPriceAuditCoverage() {
 string log = "buy 1 seal tooth for 10 each from shop #1 on 20261126\n"
  + "buy 1 seal tooth for 100 each from shop #2 on 20261126\n"
  + "buy 1 drum machine for 1000 each from shop #3 on 20261126\n"
  + "buy 1 oversized sparkler for 900 each from Clan Underground Fireworks Shop\n";
 SmmDPurchase [int] purchases = smmDParsePurchases(log);
 float [string] quotes;
 quotes["seal tooth"] = 60;
 quotes["drum machine"] = 1000;
 SmmDPriceAudit audit = smmDAuditPrices(purchases, quotes);
 check(audit.requests == 3 && audit.items == 2 && audit.requestMeat == 1110, "mall audit excludes NPC transactions but includes every mall request");
 check(audit.flaggedRequests == 1 && audit.potentialExcess == 34, "a cheap first purchase cannot mask an expensive later purchase of the same item");
 check(smmDPriceAuditWarning(audit).contains_text("potential"), "request evidence does not claim confirmed fills or proven overpayment");
 check(smmDPriceAuditProblem(audit) == "", "a request over the cap is a warning, not a stop");
 check(audit.quotedItems == 2 && audit.quotedMeat == 1110, "coverage is distinct from whether requests pass the cap");
 quotes["seal tooth"] = 100;
 audit = smmDAuditPrices(purchases, quotes);
 check(smmDPriceAuditProblem(audit) == "", "complete quoted coverage with every request capped passes");
 quotes["drum machine"] = 0;
 audit = smmDAuditPrices(purchases, quotes);
 check(audit.unknownItems == 1 && audit.uncheckedItems == 0 && audit.quotedMeat == 110, "unknown averages are not silently counted as verified prices");
 check(smmDPriceAuditProblem(audit) == "" && smmDPriceAuditWarning(audit).contains_text("incomplete"),
  "unknown prices with no quoted request over the cap: a warning that names the gap, not a stop (plan 1.6)");
 quotes["seal tooth"] = 60;
 audit = smmDAuditPrices(purchases, quotes);
 check(smmDPriceAuditProblem(audit).contains_text("incomplete") && smmDPriceAuditProblem(audit).contains_text("over the price cap"),
  "unknown prices beside a quoted request over the cap still keep the day open");
 quotes["seal tooth"] = 100;
 remove quotes["drum machine"];
 audit = smmDAuditPrices(purchases, quotes);
 check(audit.unknownItems == 0 && audit.uncheckedItems == 1, "quota-limited items remain explicitly unchecked");
 clear(quotes);
 audit = smmDAuditPrices(purchases, quotes);
 check(audit.uncheckedItems == 2 && smmDPriceAuditProblem(audit) == "" && smmDPriceAuditWarning(audit).contains_text("2 unchecked items"),
  "zero quote coverage does not claim success: it is reported as an incomplete audit (a warning)");
 audit = smmDAuditPrices(smmDParsePurchases("buy 1 oversized sparkler for 900 each from Clan Underground Fireworks Shop\n"), quotes);
 check(audit.items == 0 && smmDPriceAuditProblem(audit) == "", "no mall requests require no mall price quotes");
 string garboLog = "buy 1 drum machine for 1000 each from shop #3 on 20261126\n"
  + "smmDaily: garbo [on] - fence, garbo -N, unfence\n"
  + "smmDaily garbo BEGIN fixture\n"
  + "buy 1 one-day ticket to Dinseylandfill for 154999 each from shop #4 on 20261204\n"
  + "smmDaily garbo END fixture\n"
  + "smmDaily: nightcap.before [on] - nightcap\n"
  + "buy 1 seal tooth for 500 each from shop #5 on 20261204\n";
 SmmDPurchase [int] tagged = smmDParsePurchases(garboLog);
 check(!tagged[0].garbo && tagged[1].garbo && !tagged[2].garbo, "a purchase belongs to garbo only inside its completed command segment");
 quotes["one-day ticket to Dinseylandfill"] = 134709;
 quotes["drum machine"] = 1000;
 quotes["seal tooth"] = 1000;
 audit = smmDAuditPrices(tagged, quotes);
 check(audit.garboFlagged == 1 && audit.garboExcess > 0 && audit.flaggedRequests == 0, "garbo's request over the cap is reported apart");
 check(smmDPriceAuditProblem(audit) == "" && smmDPriceAuditWarning(audit) == "", "garbo's own buys are left out of the warning");
 audit.evidenceProblem = "could not write the price audit evidence";
 check(smmDPriceAuditProblem(audit) != "", "missing evidence persistence cannot yield a verified audit");
}

void testPriceAuditPersistence() {
 smmDTestMode = true;
 clear(smmDTestProps);
 clear(smmDJournal);
 smmDJournalLoaded = true;
 smmDJournalOverride = "smm-daily-test-price-audit-journal.txt";
 smmDPriceAuditPrefixOverride = "smm-daily-test-price-evidence";
 SmmDPriceAudit first = smmDPriceCheck();
 SmmDPriceAudit second = smmDPriceCheck();
 check(first.requests == 0 && second.requests == 0, "logged-out audit persistence fixture sends no market requests");
 check(count(smmDJournal) == 4, "each audit retains start and end journal references");
 string [string, string] firstFile;
 string [string, string] secondFile;
 file_to_map("smm-daily-test-price-evidence-1.txt", firstFile);
 file_to_map("smm-daily-test-price-evidence-3.txt", secondFile);
 check(firstFile["meta", "epoch"] == smmDEpoch() && secondFile["meta", "epoch"] == smmDEpoch(), "rerunning an audit preserves both independent evidence snapshots");
 check(smmDJournal[2].note.contains_text("evidence-1.txt") && smmDJournal[4].note.contains_text("evidence-3.txt"), "journal references identify the matching audit evidence");
 smmDTestMode = false;
 smmDJournalLoaded = false;
 smmDJournalOverride = "";
 smmDPriceAuditPrefixOverride = "";
 clear(smmDJournal);
 clear(smmDTestProps);
}

void testFence() {
 check(smmDFenceRemaining(10, 10, 0, 0) == 10, "a missing closet item is not silently forgotten");
 check(smmDFenceRemaining(10, 10, 0, 3) == 7, "only observed returned copies clear the fence");
 check(smmDFenceRemaining(10, 2, 0, 3) == 8, "unrelated inventory gains cannot clear more than requested");
 check(smmDFenceRemaining(10, 10, 5, 3) == 10, "inventory loss cannot clear the fence");
 check(smmDFenceRemaining(10, 10, 2, 12) == 0, "a fully observed return closes the fence");
	int drum = $item[drum machine].to_int();
	int leaf = $item[inflammable leaf].to_int();
	check(drum > 0 && leaf > 0, "the fence test items exist");
	string stored = drum + ":5|" + leaf + ":12";
	int [item] fenced = smmDParseFenced(stored);
	check(count(fenced) == 2 && fenced[$item[drum machine]] == 5 && fenced[$item[inflammable leaf]] == 12, "fence record parses");
	check(count(smmDParseFenced(smmDFencedToString(fenced))) == 2, "fence record round trip");
	check(smmDParseFenced(smmDFencedToString(fenced))[$item[inflammable leaf]] == 12, "fence record round trip keeps counts");
	check(count(smmDParseFenced("")) == 0, "an empty record is empty");
	check(count(smmDParseFenced("garbage|0:3|" + drum + ":0|" + drum + ":x:1")) == 0, "malformed parts are ignored");
	fenced[$item[drum machine]] = 0;
	same(smmDFencedToString(fenced), leaf + ":12", "an item taken back drops out of the record");
	check(smmDParseFenced(drum + ":2|" + drum + ":3")[$item[drum machine]] == 5, "repeated items add up");

	check(smmDSettingBool("garboFence"), "D1a Phase 2 switch-on: smm.daily.garboFence defaults to true");
	boolean [item] items = smmDFenceItems();
	check(count(items) == 2, "the D1a default fence list names two base items, got " + count(items));
	check(items[$item[drum machine]] && items[$item[inflammable leaf]], "the D1a default base fence list covers drum machine and inflammable leaf");
	check(!items[$item[Special Seasoning]], "D1a drops Special Seasoning under garbo nodiet");
	check(!items[$item[Cincho de Mayo]], "D1a does not statically include Cincho de Mayo in base fenceItems");
	boolean [item] withCincho = smmDFenceEffectiveItems(1);
	check(count(withCincho) == 3 && withCincho[$item[Cincho de Mayo]], "D1a dynamically adds Cincho de Mayo when Fiesta Exits remain");
	boolean [item] withoutCincho = smmDFenceEffectiveItems(0);
	check(count(withoutCincho) == 2 && !withoutCincho[$item[Cincho de Mayo]], "D1a omits Cincho de Mayo once Fiesta Exits are done");
	boolean savedTestMode = smmDTestMode;
	smmDTestMode = true;
	// #436: with garbo's own diet on, Special Seasoning is fenced again
	check(!smmDFenceNeedsSeasoning(true) && smmDFenceNeedsSeasoning(false), "Special Seasoning needs the fence only when garbo eats");
	smmDTestProps["smm.daily.garboNoDiet"] = "false";
	boolean [item] garboEats = smmDFenceEffectiveItems(0);
	check(count(garboEats) == 3 && garboEats[$item[Special Seasoning]], "garboNoDiet=false adds Special Seasoning to the effective fence");
	smmDTestProps["smm.daily.garboNoDiet"] = "true";
	check(!smmDFenceEffectiveItems(0)[$item[Special Seasoning]], "garboNoDiet=true leaves Special Seasoning out of the effective fence");
	remove smmDTestProps["smm.daily.garboNoDiet"];
	smmDTestProps["_cinchUsed"] = "0";
	smmDTestProps["_cinchoRests"] = "0";
	smmDTestProps["timesRested"] = "0";
	check(smmDTFiestaExitsLeftNow(0) == 1, "smmDTFiestaExitsLeftNow(0) sees 1 Fiesta Exit at 0 Cinch used");
	smmDTestProps["_cinchUsed"] = "100";
	check(smmDTFiestaExitsLeftNow(0) == 0, "smmDTFiestaExitsLeftNow(0) returns 0 once Cinch and rests are exhausted");
	check(smmDTFiestaExitsLeftNow(5) > 0, "smmDTFiestaExitsLeftNow(5) sees additional Fiesta Exits when free rests replenish Cinch");
	// Startup recovery restores crash-persisted garboFencePrefs.
	smmDTestProps["autoSatisfyWithCloset"] = "true";
	smmDTestProps["garbo_autoUserConfirm"] = "false";
	smmDGarboPrefsSave(true);
	check(smmDGet("autoSatisfyWithCloset") == "false" && smmDGet("garbo_autoUserConfirm") == "true",
		"smmDGarboPrefsSave sets temporary fenced prefs");
	smmDGarboPrefsRestore();
	check(smmDGet("autoSatisfyWithCloset") == "true" && smmDGet("garbo_autoUserConfirm") == "false" && smmDGet(kSmmDGarboPrefsKey) == "",
		"smmDGarboPrefsRestore restores original prefs and clears durable key");
	remove smmDTestProps["_cinchUsed"];
	remove smmDTestProps["_cinchoRests"];
	remove smmDTestProps["timesRested"];
	remove smmDTestProps["autoSatisfyWithCloset"];
	remove smmDTestProps["garbo_autoUserConfirm"];
	remove smmDTestProps[kSmmDGarboPrefsKey];
	smmDTestMode = savedTestMode;
}

void testGarbo() {
	check(smmDDeliberateBeatenUp(5, "Poetic Justice") && !smmDDeliberateBeatenUp(0, "Poetic Justice") && !smmDDeliberateBeatenUp(5, "Cunning Puzzle Monster")
		&& !smmDDeliberateBeatenUp(40, ""), "only Beaten Up straight after the June cleaver's trade is cured before a fight");
	check(smmDCureBeatenUp(), "with no Beaten Up there is nothing to cure");
	check(smmDAccessCeiling(152142.0, 0) == 152142.0 && floor(smmDAccessCeiling(152142.0, 2)) == 155184, "the access tolerance raises the ticket's ceiling by its percentage");
	check(smmDAccessCeiling(1000.0, 50) == 1100.0 && smmDAccessCeiling(1000.0, -5) == 1000.0 && smmDAccessCeiling(0.0, 5) == 0.0, "bounded to 10 percent, never below the average, and an unknown average stays unknown");
	check(smmDSettingInt("accessTolerancePercent") == 0, "the default keeps the strict average-price ceiling");
	item dinseyTicket = $item[one-day ticket to Dinseylandfill];
	check(smmDCeilingAverage(dinseyTicket, 152142.0) == 152142.0 && smmDCeilingAverage($item[bubblin' crude], 500.0) == 500.0, "with the default nothing changes");
	boolean toleranceTestMode = smmDTestMode;
	smmDTestMode = true;
	smmDTestProps["smm.daily.accessTolerancePercent"] = "2";
	check(floor(smmDCeilingAverage(dinseyTicket, 152142.0)) == 155184 && smmDCeilingAverage($item[bubblin' crude], 500.0) == 500.0, "only the Dinsey ticket carries the tolerance");
	remove smmDTestProps["smm.daily.accessTolerancePercent"];
	smmDTestMode = toleranceTestMode;
	// #415: a second garbo run (garbo.final, diet.finish) that ends unfinished
	// leaves _garboCompleted blank with the garbo task already marked done.
	check(smmDTGarboRanTodayFrom("", "day1", "day1"), "the engine's record of today's garbo task releases the tasks after garbo once a later garbo run has blanked _garboCompleted");
	check(smmDTGarboRanTodayFrom("fixture completion", "", "day1"), "native completion alone still counts (garbo run by hand, or the task off)");
	check(!smmDTGarboRanTodayFrom("", "", "day1") && !smmDTGarboRanTodayFrom("", "day0", "day1") && !smmDTGarboRanTodayFrom("", "", ""),
		"no completion and no record for this day (none, yesterday's, or no epoch) keeps the tasks after garbo waiting");
	boolean ranTestMode = smmDTestMode;
	smmDTestMode = true;
	foreach key in $strings[_garboCompleted, _smm.daily.done.garbo] remove smmDTestProps[key];
	check(smmDTAfterGarboReady() != "" && smmDTSoberAfterGarboReady() != "" && smmDTSpendReady() != "", "before garbo the nightcap chain and the spending step wait");
	smmDTestProps["_smm.daily.done.garbo"] = smmDEpoch();
	same(smmDTAfterGarboReady(), "", "nightcap.before, diet.turngen and diet.finish are ready again after an unfinished second garbo run");
	same(smmDTSoberAfterGarboReady(), "", "and so is garbo.final's own after-garbo test, so the next run starts it again");
	same(smmDTSpendReady(), "", "and the spending step");
	check(!smmDTGarboDone() && !smmDTGarboFinalDone(), "the garbo task's own done test and garbo.final's still need native completion: an unfinished run is not recorded as finished");
	smmDTestProps["_smm.daily.done.garbo"] = "another day";
	check(smmDTAfterGarboReady() != "", "another day's record does not count");
	remove smmDTestProps["_smm.daily.done.garbo"];
	smmDTestMode = ranTestMode;
	check(smmDSettingBool("garboNoDiet"), "D2 single diet owner: smm.daily.garboNoDiet defaults to true");
	same(smmDTGarboCommand(10, ""), "garbo -10 nodiet", "plain garbo leaves N turns and injects nodiet by default");
	same(smmDTGarboFinalCommand(0, ""), "garbo nodiet", "plain garbo with nothing to hold injects nodiet by default");
	same(smmDTGarboCommand(0, ""), "garbo -1 nodiet", "never 'garbo 0' or a bare 'garbo': those mean no limit");
	same(smmDTGarboCommand(-5, ""), "garbo -1 nodiet", "a negative setting cannot become a positive turn count");
	same(smmDTGarboCommand(25, "nobarf"), "garbo -25 nobarf nodiet", "extra arguments follow the turn count before nodiet");
	same(smmDTGarboCommand(10, "nodiet"), "garbo -10 nodiet", "existing nodiet is not duplicated");
	same(smmDTGarboCommand(10, "nobarf NODIET"), "garbo -10 nobarf NODIET", "existing NODIET in any case is not duplicated");
	same(smmDTGarboCommand(10, "nodiet_custom"), "garbo -10 nodiet_custom nodiet", "nodiet deduplication matches whole tokens only");
	same(smmDTGarboCommand(10, "", false), "garbo -10", "explicit noDiet=false omits nodiet");
	same(smmDTGarboCommand(10, "nobarf", false), "garbo -10 nobarf", "explicit noDiet=false keeps other args without nodiet");
	boolean noDietTestMode = smmDTestMode;
	smmDTestMode = true;
	smmDTestProps["smm.daily.garboNoDiet"] = "false";
	same(smmDTGarboCommand(10, ""), "garbo -10", "smm.daily.garboNoDiet=false omits nodiet from garbo");
	same(smmDTGarboFinalCommand(0, ""), "garbo", "smm.daily.garboNoDiet=false omits nodiet from garbo.final");
	same(smmDTGarboFinalCommand(17, "nobarf"), "garbo -17 nobarf", "smm.daily.garboNoDiet=false omits nodiet from garbo.final with args");
	remove smmDTestProps["smm.daily.garboNoDiet"];
	smmDTestMode = noDietTestMode;
	same(smmDTGarboArgsProblem(""), "", "no extra arguments is fine");
	same(smmDTGarboArgsProblem("nodiet"), "", "a harmless argument is allowed");
	// plan 1.8 (#391): nobarf set by hand would also reach garbo.final
	check(smmDTGarboArgsProblem("nobarf") != "", "nobarf is refused");
	check(smmDTGarboArgsProblem("nodiet NoBarf") != "", "nobarf is refused in any case and position");
	check(smmDTGarboArgsProblem("ascend") != "", "ascend is refused");
	check(smmDTGarboArgsProblem("nodiet ASCEND") != "", "ascend is refused in any case and position");
	check(smmDTGarboArgsProblem("workshed=cmc") != "", "workshed= is refused");
	check(smmDTGarboArgsProblem("quick") != "", "quick is refused");
	check(smmDTGarboArgsProblem("100") != "", "a turn count is refused");
	check(smmDTGarboArgsProblem("-5") != "", "a negative turn count is refused");
	check(smmDTGarboArgsProblem("turns=3") != "", "turns= is refused");
	// logged out valueOfAdventure reads 0, which is outside the allowed range
	check(smmDTGarboReady() != "", "garbo is not ready with valueOfAdventure outside 3,500 to 10,000");

	// the second garbo run stops at the diet's stop point
	check(smmDTStopPoint("") == 0 && smmDTStopPoint("x") == 0 && smmDTStopPoint("-3") == 0, "no usable stop point holds nothing back");
	check(smmDTStopPoint("17") == 17, "the stop point diet.ash recorded");
 check(smmDTGarboFinalCompletion(0,0,true,true),"a clean completed final garbo can intentionally finish at zero adventures");
 check(smmDTGarboFinalCompletion(17,17,true,true) && smmDTGarboFinalCompletion(16,17,true,true),"a final spend-down finishes at or below its recorded diet stop point");
 check(!smmDTGarboFinalCompletion(18,17,true,true),"a successful command above the stop point does not finish the final spend-down");
 check(!smmDTGarboFinalCompletion(0,0,false,true) && !smmDTGarboFinalCompletion(0,0,true,false),"zero adventures cannot hide missing garbo completion or an unfinished encounter");
 check(!smmDTGarboFinalCompletion(-1,0,true,true) && !smmDTGarboFinalCompletion(0,-1,true,true),"invalid endpoint readings cannot complete final garbo");
	same(smmDTGarboFinalCommand(17, ""), "garbo -17 nodiet", "with a stop point the last garbo run leaves it, with nodiet");
	same(smmDTGarboFinalCommand(17, "nobarf"), "garbo -17 nobarf nodiet", "extra arguments follow, before nodiet");
	same(smmDTGarboFinalCommand(17, "nodiet"), "garbo -17 nodiet", "garbo.final does not duplicate nodiet");
	same(smmDTGarboFinalCommand(0, "", false), "garbo", "garbo.final omits nodiet when disabled");
	same(smmDTDietCommand("execute"), "call diet.ash execute yes", "diet.ash is told yes: smmdaily never waits on a question");
	same(smmDTDietCommand("execute fillBase"), "call diet.ash execute fillBase yes", "phase 1 diet fills base organs without leaving gaps for garbo");
	same(smmDTDietCommand("turngen fillBase sweat"), "call diet.ash turngen fillBase sweat yes", "pre-garbo diet fills base organs, ready sweat and phase 2 turngen before garbo");
	same(smmDTDietCommand("turngen sweat"), "call diet.ash turngen sweat yes", "post-garbo turngen catches new sausages and sweat before garbo.final");
	check(smmDTPoolOwner(smmDTParsePool("Sweat Out Some Booze|_sweatOutSomeBoozeUsed|3|item:designer sweatpants")).contains_text("diet.pregarbo"),
		"Sweat Out Some Booze pool ownership includes diet.pregarbo");
}

void testForcedNoncombats() {
	// Cinch: 100 to start, a rest refills 30 for each of the first five, then 25, 20, 15, 10, then 5
	check(smmDTCinchRestore(0) == 30 && smmDTCinchRestore(4) == 30, "the first five rests refill 30");
	check(smmDTCinchRestore(5) == 25 && smmDTCinchRestore(8) == 10 && smmDTCinchRestore(9) == 5 && smmDTCinchRestore(30) == 5, "then 25, 20, 15, 10, then 5");
	check(smmDTFiestaExitsLeft(0, 0, 0) == 1, "1 Fiesta Exit with no rests");
	check(smmDTFiestaExitsLeft(0, 0, 1) == 2, "2 with 1 rest");
	check(smmDTFiestaExitsLeft(0, 0, 3) == 3 && smmDTFiestaExitsLeft(0, 0, 5) == 4 && smmDTFiestaExitsLeft(0, 0, 8) == 5, "3 with 3, 4 with 5, 5 with 8");
	check(smmDTFiestaExitsLeft(0, 0, 17) == 6, "6 with 17");
	check(smmDTFiestaExitsLeft(0, 0, 31) == 7, "Tquilla's 31 free rests pay for 7 (430 Cinch)");
	check(smmDTFiestaExitsLeft(100, 31, 0) == 0, "none once garbo has rested 31 times and spent the Cinch");
	check(smmDTFiestaExitsLeft(60, 0, 0) == 0, "40 Cinch and no rests is not an exit");
	check(smmDTaskIndex["forced.nc"] < smmDTaskIndex["garbo"], "the forced noncombats are spent before garbo can take the rests and Cinch");
	same(smmDTasks[smmDTaskIndex["forced.nc"]].mode_legacy, "legacy", "and they run in the legacy profile");
}

void testHold() {
	same(smmDLHoldReason("true", "true", true), "", "both answers yes: carry on");
	same(smmDLHoldReason("", "", true), "", "unset answers never stop the run");
	check(smmDLHoldReason("false", "true", false) != "", "useBanishers=false stops the run");
	check(smmDLHoldReason("false", "", true) != "", "useBanishers=false stops whatever the bottle holds");
	check(smmDLHoldReason("true", "false", true) != "", "highItem=false stops while the champagne bottle is usable");
	same(smmDLHoldReason("true", "false", false), "", "highItem=false does not stop once the bottle is spent, as in dailyGrind");
	check(smmDTaskIndex["bounty"] < smmDTaskIndex["hold"] && smmDTaskIndex["hold"] < smmDTaskIndex["champagne"], "the hold sits between the bounty and the champagne bottle");
	check(smmDTasks[smmDTaskIndex["hold"]].repeatable, "the hold applies on every run, not once a day");
	same(smmDTasks[smmDTaskIndex["route"]].done_fn, "smmDLRouteDone", "the route is done only when it came back clean");
	same(smmDTasks[smmDTaskIndex["route.paid"]].done_fn, "smmDLRoutePaidDone", "and so is its paid pass");
}

void testGrindValue() {
	// tradeable, listed at, average sale price, autosell
	check(dailyGrindItemValueFrom(true, 4969, 4700.0, 20) == 4700, "a grind's loot is valued at what it sells for");
	check(dailyGrindItemValueFrom(true, 3000, 3234.0, 20) == 3000, "never above the lowest listing");
	check(dailyGrindItemValueFrom(true, 999999, 0.0, 15) == 15, "an item with no recent sales is worth its autosell price, not its asking price");
	check(dailyGrindItemValueFrom(true, 0, 812.0, 15) == 812, "an item with no listing is worth its sale price");
	check(dailyGrindItemValueFrom(false, 0, 0.0, 40) == 40, "an untradeable item is worth its autosell price");
}

void testGrindSkip() {
	// runs, has logged turns, return per turn, minDays, earlyDays, turn value, Museum item still short
	same(dailyGrindSkipReason(0, false, 0, 5, 2, 4500, false), "", "a grind with no history runs");
	same(dailyGrindSkipReason(9, false, -200, 5, 2, 4500, false), "", "runs without logged turns are no history, whatever the return reads");
	same(dailyGrindSkipReason(1, true, 100, 5, 2, 4500, false), "", "one day is not enough to drop a grind");
	check(dailyGrindSkipReason(2, true, 2000, 5, 2, 4500, false) != "", "after 2 days a grind under half the turn value is dropped");
	same(dailyGrindSkipReason(2, true, 3000, 5, 2, 4500, false), "", "after 2 days a grind over half the turn value still runs");
	check(dailyGrindSkipReason(5, true, 3000, 5, 2, 4500, false) != "", "after 5 days a grind under the turn value is dropped");
	same(dailyGrindSkipReason(5, true, 4500, 5, 2, 4500, false), "", "a grind at the turn value runs");
	same(dailyGrindSkipReason(9, true, 100, 5, 2, 4500, true), "", "a grind whose Museum item is still short runs");
	// #439: a losing grind is history, not "no history"
	check(dailyGrindReturnPerTurnFrom(-9000, 45) == -200, "a history that lost Meat has a negative return per turn");
	check(dailyGrindReturnPerTurnFrom(-45, 45) == -1, "a return of -1 Meat per turn is a value, not a sentinel");
	check(dailyGrindReturnPerTurnFrom(-9000, 0) == 0 && dailyGrindReturnPerTurnFrom(500, -3) == 0, "no logged turns gives no return per turn");
	check(dailyGrindSkipReason(5, true, dailyGrindReturnPerTurnFrom(-9000, 45), 5, 2, 4500, false) != "", "after 5 days a grind losing 200 Meat per turn is dropped");
	check(dailyGrindSkipReason(2, true, -200, 5, 2, 4500, false) != "", "after 2 days a losing grind is dropped early");
	check(dailyGrindSkipReason(5, true, -1, 5, 2, 4500, false) != "", "a grind losing 1 Meat per turn is dropped, not read as no history");
	same(dailyGrindSkipReason(1, true, -200, 5, 2, 4500, false), "", "one losing day is not enough to drop a grind");
	same(dailyGrindSkipReason(9, true, -200, 5, 2, 4500, true), "", "a losing grind whose Museum item is still short runs");
	check(dailyGrindSkipReason(5, true, -9999732, 5, 2, 4500, false) != "", "a very large loss per turn is dropped");
}

void testFeelEnvy() {
	// rate, type, item drop %, value
	check(feelEnvyMissingValue(10.0, "", 0.0, 10000) == 9000, "a 10% drop: Feel Envy adds 90% of its value");
	check(feelEnvyMissingValue(10.0, "", 900.0, 10000) == 0, "item drop that already makes it certain: nothing added");
	check(feelEnvyMissingValue(10.0, "n", 900.0, 10000) == 9000, "a drop item drop does not touch: still 90%");
	check(feelEnvyMissingValue(10.0, "p", 0.0, 10000) == 0, "a pickpocket-only drop is left out");
	check(feelEnvyMissingValue(10.0, "c", 0.0, 10000) == 0, "a conditional drop is left out");
	check(feelEnvyMissingValue(0.0, "", 0.0, 10000) == 0, "a drop of unknown rate is left out");
	check(feelEnvyMinGain() > 0, "Feel Envy needs a gain worth something");
}

void testForcedNcTargets() {
	ForcedNcTarget t = parseForcedNcTarget("The Haunted Billiards Room; choice 875 = 1 ; 2");
	check(t.where == $location[The Haunted Billiards Room], "a target's location is read");
	check(t.choice == 875 && t.option == 1, "a target's choice and option are read");
	check(t.perDay == 2, "a target's times a day are read");
	same(forcedNcTargetProblem(t), "", "a complete target is usable");
	float [item] fncPrice = {$item[mourning wine]: 30000.0, $item[11-leaf clover]: 20000.0, $item[hideous egg]: 5000.0};
	string fncCands = "The Haunted Billiards Room;choice 875=1;1;hideous egg;1|The Spooky Forest;choice 502=2;1;11-leaf clover;1|The Haunted Library;choice 888=4;2;mourning wine;1|Nowhere Special;choice 1=1;1;mourning wine;9";
	check(forcedNcChosenTargets(fncCands, 15000.0, fncPrice) == "The Haunted Library;choice 888=4;2|The Spooky Forest;choice 502=2;1", "the chooser keeps what beats the Rift, best first, and drops bad entries");
	check(forcedNcChosenTargets(fncCands, 50000.0, fncPrice) == "", "nothing beats a richer Rift");
	check(forcedNcChosenTargets("The Haunted Billiards Room;choice 875=1;1;hideous egg;1;40000", 15000.0, fncPrice) == "The Haunted Billiards Room;choice 875=1;1", "an explicit collection value overrides the price");
	check(forcedNcRiftValue() == 15000.0, "the Rift is worth 15,000 a force by default");
	check(forcedNcTargetProblem(parseForcedNcTarget("Nowhere Special;choice 1=1;1")) != "", "an unknown location is refused");
	check(forcedNcTargetProblem(parseForcedNcTarget("The Haunted Billiards Room;875;1")) != "", "a target without a choice is refused");
	check(forcedNcTargetProblem(parseForcedNcTarget("The Haunted Billiards Room;choice 875=1")) != "", "a target without a count is refused");
}

void testRankRetry() {
	check(smmSpendRankDue(0, 20000, 3), "a gap never looked at is due");
	check(!smmSpendRankDue(19999, 20000, 3), "a gap that came to nothing yesterday waits");
	check(smmSpendRankDue(19997, 20000, 3), "after the retry days it is looked at again");
	int [int] misses = smmSpendRankMisses("123:19999,456:19990,bad");
	check(count(misses) == 2 && misses[123] == 19999, "misses are read back");
	same(smmSpendRankMissString(misses, 20000, 3), "123:19999", "misses past the retry window are dropped");
	SmmSpendQuoteStep step = smmSpendQuoteStep(true, false);
	check(step.quote && step.moveCursor && !step.stop, "an answered item is quoted and the rotation moves past it");
	step = smmSpendQuoteStep(false, true);
	check(step.stop && !step.moveCursor && !step.quote, "when Pricegun goes down on an item the rotation stops there and keeps its place");
	step = smmSpendQuoteStep(false, false);
	check(!step.stop && step.moveCursor && !step.quote, "one item Pricegun cannot answer is passed over without a quote or a miss");
	step = smmSpendQuoteStep(true, true);
	check(step.quote && !step.stop, "an item answered just before the ceiling is still quoted");
	check(smmSpendPortfolioCandidate(2, 0, false) && smmSpendPortfolioCandidate(0, 3, true), "surplus, or a gap with budget, is a portfolio candidate");
	check(!smmSpendPortfolioCandidate(0, 3, false) && !smmSpendPortfolioCandidate(0, 0, true), "with no budget a gap is not quoted; nothing to do is no candidate");
	int [int] spendMisses; spendMisses[$item[seal tooth].to_int()] = 7; spendMisses[$item[ketchup].to_int()] = 7;
	smmSpendSettleMiss(spendMisses, $item[seal tooth], false);
	check(spendMisses[$item[seal tooth].to_int()] == 7 && count(spendMisses) == 2, "a failed listing or a buy that spent nothing keeps the miss");
	smmSpendSettleMiss(spendMisses, $item[seal tooth], true);
	check(!(spendMisses contains $item[seal tooth].to_int()) && spendMisses[$item[ketchup].to_int()] == 7, "an action that went through clears only its own miss");
	check(smmSpendToday() == now_to_int() / 86400000, "logged out (no rollover time) the UTC day number stands in for the KoL day");
	check(smmSpendPlacePrice(true, 0, 5000) == 10000, "a whole gap bought outright records c* as twice its cost");
	check(smmSpendPlacePrice(true, 2, 5000) == 0 && smmSpendPlacePrice(false, 0, 5000) == 0 && smmSpendPlacePrice(true, 0, 0) == 0, "a partial buy, a sale-priced buy or nothing spent records no c*");
	// #426: the record is the day's dearest whole gap, written once a pass.
	check(smmSpendPlacePriceRecord(0, 600000) == 600000 && smmSpendPlacePriceRecord(300, 600000) == 600000, "the first whole gap of the day, or a dearer one, becomes c*");
	check(smmSpendPlacePriceRecord(600000, 300) == 0 && smmSpendPlacePriceRecord(600000, 600000) == 0 && smmSpendPlacePriceRecord(600000, 0) == 0 && smmSpendPlacePriceRecord(-5, 0) == 0,
		"a cheaper gap bought later the same day, or a pass that bought none, leaves c* as it is");
	check(smmSpendPlaceEstimate(0, 40000) == 80000 && smmSpendPlaceEstimate(80000, 100000) == 80000 && smmSpendPlaceEstimate(80000, 75) == 150,
		"the fallback c* is twice the cheapest verified whole gap the allowance could not cover");
	check(smmSpendPlaceEstimate(80000, 0) == 80000 && smmSpendPlaceEstimate(0, 0) == 0 && smmSpendPlaceEstimate(-1, -40) == 0, "a gap with no quoted cost adds no estimate");
	check(smmDTasks[smmDTaskIndex["nightcap.before"]].spends_turns, "nightcap.before goes through the engine's turn gate");
}

void testMpSources() {
	// Logged out nothing is owned, so no source is offered. What matters here
	// is the one that must never be offered whatever is owned.
	same(smmDNextFreeMP(5000), "", "no free MP source is offered with nothing owned");
	boolean restsListed = false;
	foreach i, line in smmDTPools if (smmDTParsePool(line).pref == "timesRested") restsListed = true;
	check(restsListed, "free rests are still reported in the audit");
	check(!smmDMpWorthRestoring(100), "no free restore is spent while maximum MP is 100");
	check(smmDMpWorthRestoring(20122), "free restores are used at a normal maximum");
	check(smmDIsRestEntry("free rest"), "free rests are kept out of owned MP recovery");
	check(smmDIsRestEntry("rest at your campground"), "campground rests are kept out of owned MP recovery");
	check(smmDIsRestEntry("rest at the chateau"), "Chateau rests are kept out of owned MP recovery");
	check(!smmDIsRestEntry("magical mystery juice"), "an owned restorer stays in owned MP recovery");
	check(timeSpinnerWayBackFightsLeft(8) == 2, "8 Time-Spinner minutes used: 2 fights, not 3 (2026-12-01 stop)");
	check(timeSpinnerWayBackFightsLeft(10) == 0, "all 10 minutes used: no fight");
	check(timeSpinnerWayBackFightsLeft(0) == 10, "a fresh spinner: 10 fights");
	check(timeSpinnerFightMPGoal(6, 20, 9000) == 150, "a roomy outfit keeps the full 25 Saucestorms");
	check(timeSpinnerFightMPGoal(6, 20, 158) == 138, "the 2026-12-16 outfit (158 max MP, 20 MP Cocoon) needs 138, not an unreachable 150");
	check(timeSpinnerFightMPGoal(6, 20, 100) == -1, "under 15 Saucestorms after the heal: skip, do not stop the nightcap");
	check(timeSpinnerFightMPGoal(6, 0, 90) == 90, "15 Saucestorms exactly is enough");
}

void testAuditTable() {
	check(count(smmDTPools) >= 30, "the audit table is there");
	boolean [string] labels;
	foreach i, line in smmDTPools {
		SmmDPool pool = smmDTParsePool(line);
		string problem = smmDTPoolProblem(pool);
		check(problem == "", "audit line '" + line + "': " + problem);
		check(pool.limit >= 0, "audit line '" + line + "' has a use limit");
		check(!(labels contains pool.label), "audit label '" + pool.label + "' appears once");
		labels[pool.label] = true;
		smmDTPoolOwned(pool); // must not abort logged out
	}
	SmmDPool bad = smmDTParsePool("x|_x|1|item:no such item at all zzz");
	check(smmDTPoolProblem(bad) != "", "an unknown item is reported");
	check(smmDTPoolProblem(smmDTParsePool("x|_x|1|pref:noEquals")) != "", "a pref requirement needs name=value");
	check(smmDTPoolProblem(smmDTParsePool("x|_x|1|wand:thing")) != "", "an unknown kind of requirement is reported");
	check(smmDTPoolProblem(smmDTParsePool("only a label")) != "", "a short line is reported");
	check(smmLiquidUnitValue(1000.0, 15.0, 2700, 5) == 900.0, "a surplus the market takes in 180 days keeps 90% of the price");
	check(smmLiquidUnitValue(1000.0, 15.0, 5400, 5) == 450.0, "twice that surplus halves it again");
	check(smmLiquidUnitValue(1000.0, 0.0, 5, 20) == 20.0 && smmLiquidUnitValue(1000.0, 0.0, 0, 20) == 20.0 && smmLiquidUnitValue(1000.0, -1.0, 5, 0) == 0.0,
		"without a steady market a copy is worth its autosell price, held or not");
	check(smmLiquidUnitValue(0.0, 15.0, 0, 20) == 0.0, "an unknown average has no liquid value");
	float [item] garboVals = {$item[Bowl of Scorpions]: 412.4, $item[pocket wish]: 0.0};
	check(smmDTGarboOverridesJson(garboVals) == "{\"Bowl of Scorpions\": 412}", "garbo's override file holds the valued items only");
	float [item] noVals;
	check(smmDTGarboOverridesJson(noVals) == "{}", "an empty list writes an empty object garbo ignores");
	// #796: explicit item=value (including 0) and bare liquid overrides in smm.daily.garboValueItems
	{
		SmmDTGarboOverrideSpec [int] specs = smmDTParseGarboOverrideSpecs("knucklebone=500|LED block|synthetic stuffing=0|bad item=10|Bowl of Scorpions=-5|toast=abc");
		check(count(specs) == 3 && specs[0].it == $item[knucklebone] && specs[0].hasExplicit && specs[0].explicitValue == 500.0
			&& specs[1].it == $item[LED block] && !specs[1].hasExplicit
			&& specs[2].it == $item[synthetic stuffing] && specs[2].hasExplicit && specs[2].explicitValue == 0.0,
			"#796 parses explicit item=value (including 0) and bare items while skipping invalid entries");
		float [item] liq = {$item[LED block]: 17.0, $item[iGoogly]: 0.0, $item[toy hoverpad]: 0.0};
		boolean [item] knownMkt = {$item[iGoogly]: true, $item[toy hoverpad]: false};
		string built = smmDTBuildGarboOverridesJson("knucklebone=500|LED block|iGoogly|toy hoverpad|synthetic stuffing=0", liq, knownMkt);
		check(built.contains_text("\"knucklebone\": 500") && built.contains_text("\"LED block\": 17")
			&& built.contains_text("\"iGoogly\": 0") && built.contains_text("\"synthetic stuffing\": 0")
			&& !built.contains_text("toy hoverpad"),
			"#796 builds garbo override JSON with explicit prices, liquid values, known-market zeros, and skips unknown-market zeros");
		// #822: bare items with unknown Pricegun average (0) fall back to autosell instead of omitting override
		check(smmDTGarboBareLiquidValue(0.0, 0.0, 50, 17) == 17.0
			&& smmDTGarboBareLiquidValue(0.0, 0.0, 0, 0) == 0.0
			&& smmDTGarboBareLiquidValue(1000.0, 15.0, 2700, 5) == 900.0,
			"#822 smmDTGarboBareLiquidValue falls back to autosell when Pricegun avg is 0 and keeps liquid value when quoted");
	}
	// #796 P2-1 / P3-7: smmDTApplyFenceMuseumPolicy integration check with Museum goals
	{
		boolean prevMus = smmMuseumTestMode;
		smmMuseumTestMode = true;
		item leaf = $item[inflammable leaf];
		item drum = $item[drum machine];
		item casing = $item[magical sausage casing];
		item cincho = $item[Cincho de Mayo];
		SmmMuseumGoal g1; g1.known = true; g1.first = 100; g1.first_minimum = 90; g1.tenth = 50; g1.keep = 135;
		smmMuseumGoals[leaf] = g1; smmMuseumGoals[drum] = g1; smmMuseumGoals[casing] = g1;
		smmMuseumTestDisplay[leaf] = 50;   // full (< 90)
		smmMuseumTestDisplay[casing] = 100; // relax (>= 90, < 135)
		smmMuseumTestDisplay[drum] = 135;   // remove (>= 135)
		boolean [item] baseF = {leaf: true, drum: true, casing: true, cincho: true};
		boolean [item] outF = smmDTApplyFenceMuseumPolicy(baseF);
		check((outF contains leaf) && (outF contains casing) && !(outF contains drum) && (outF contains cincho),
			"#796 smmDTApplyFenceMuseumPolicy keeps full/relax/operational items and removes top 1 + 50% item");
		remove smmMuseumGoals[leaf]; remove smmMuseumGoals[drum]; remove smmMuseumGoals[casing];
		remove smmMuseumTestDisplay[leaf]; remove smmMuseumTestDisplay[drum]; remove smmMuseumTestDisplay[casing];
		smmMuseumTestMode = prevMus;
	}
	// #797: clan stash loan detection, crash-safe returnstash, and loop garbo ascend command
	{
		check(!smmDTGarboStashHasLoans("") && !smmDTGarboStashHasLoans("  ")
			&& !smmDTGarboStashHasLoans("{\"version\":1,\"loans\":[]}")
			&& !smmDTGarboStashHasLoans("{ \"version\": 1, \"loans\" : [ ] }")
			&& !smmDTGarboStashHasLoans("{\"loans\":[],\"version\":1}"),
			"#797 empty or zero-loan garboStashItems reports no loans");
		check(smmDTGarboStashHasLoans("{\"version\":1,\"loans\":[{\"clanId\":14909,\"itemId\":123,\"quantity\":1}]}")
			&& smmDTGarboStashHasLoans("{\"version\":1,\"meta\":{\"loans\":[]},\"loans\":[{\"itemId\":1}]}")
			&& smmDTGarboStashHasLoans("123,456")
			&& smmDTGarboStashHasLoans("{malformed"),
			"#797 active JSON, nested-empty-loans JSON, legacy CSV, and malformed garboStashItems fail closed as outstanding loans");
		check(smmDTGarboCommandForLoop(0, "", true, false) == "garbo nodiet"
			&& smmDTGarboCommandForLoop(0, "", false, false) == "garbo"
			&& smmDTGarboCommandForLoop(10, "", true, false) == "garbo -10 nodiet"
			&& smmDTGarboCommandForLoop(0, "", true, true) == "garbo ascend nodiet"
			&& smmDTGarboCommandForLoop(0, "", false, true) == "garbo ascend",
			"#797 loop garbo command spends all turns at leaveTurns=0 and injects ascend only when ascendMode=true");
		check(smmDTGarboArgsProblem("ascend") != "",
			"#797 manual ascend in smm.daily.garboArgs remains refused on non-loop days");
		boolean prevStashTest = smmDTestMode;
		boolean prevForceDry = smmDForceDry;
		smmDTestMode = true;
		smmDTestProps["garboStashItems"] = "{\"version\":1,\"loans\":[]}";
		check(smmDTGarboReturnStashIfNeeded("test.clean"),
			"#797 returnstash returns true immediately when no loans are recorded");
		smmDTestProps["garboStashItems"] = "{\"version\":1,\"loans\":[{\"itemId\":123}]}";
		smmDForceDry = true;
		check(smmDTGarboReturnStashIfNeeded("test.dry"),
			"#797 returnstash returns true without executing command in dry-run mode");
		smmDForceDry = prevForceDry;
		remove smmDTestProps["garboStashItems"];
		smmDTestMode = prevStashTest;
	}
	check(smmMuseumRankValue("", "", 4500.0) == 4500.0, "no Museum price yet: a milestone is worth a turn");
	check(smmMuseumRankValue("", "600000", 4500.0) == 300000.0, "a milestone is half a point at the Museum's Meat price");
	check(smmMuseumRankValue("12345", "600000", 4500.0) == 12345.0, "an explicit rank value wins");
	float [item] poolPrice = {$item[pocket wish]: 48000.0};
	check(smmDTPoolUnitValue(smmDTParsePool("w|_genieWishesUsed|3|item:genie bottle|price:pocket wish"), 15000.0, poolPrice) == 48000.0, "a priced pool is worth its item");
	check(smmDTPoolUnitValue(smmDTParsePool("c|_cinchUsed|100|item:Cincho de Mayo|force/60"), 15000.0, poolPrice) == 250.0, "Cinch is worth a sixtieth of a force");
	check(smmDTPoolUnitValue(smmDTParsePool("s|_x|5|item:Jurassic Parka|force"), 15000.0, poolPrice) == 15000.0, "a forced noncombat is worth a Rift force");
	check(smmDTPoolUnitValue(smmDTParsePool("b|_x|11|item:Beach Comb|1000"), 15000.0, poolPrice) == 1000.0, "a plain number is Meat");
	check(smmDTPoolUnitValue(smmDTParsePool("n|_x|10|"), 15000.0, poolPrice) < 0, "no value given: unvalued");
	check(smmDTPoolProblem(smmDTParsePool("x|_x|1||price:no such item zzz")) != "", "a value naming no item is reported");
	check(smmDTPoolUsed("true") == 1 && smmDTPoolUsed("false") == 0 && smmDTPoolUsed("") == 0 && smmDTPoolUsed("7") == 7, "use counts from number and true/false preferences");
	// The report's line of steals and throws garbo left unused (#606).
	same(smmDTRiftStealLine(true, 6, true, 5, true, 2), "unused today: Hugs and Kisses 5 of 11, Swoop like a Bat 6 of 11, latte throws 2 of 4", "unused steals and throws are named with their limits");
	same(smmDTRiftStealLine(false, 0, true, 12, true, 5), "unused today: Swoop like a Bat 0 of 11, latte throws 0 of 4", "a source not owned is left out and nothing goes below 0");
	same(smmDTRiftStealLine(true, 0, false, 0, true, -1), "unused today: Hugs and Kisses 11 of 11, latte throws unknown (no session log)", "without a session log the throws are unknown, not unused");
	same(smmDTRiftStealLine(false, 0, false, 0, false, 0), "", "no line when none of the three is owned");
	check(smmDTLatteThrown("") == -1, "no session log: throws unknown");
	check(smmDTLatteThrown("Round 0: Tester casts SNOKEBOMB!\n") == 0, "other escapes are not latte throws");
	check(smmDTLatteThrown("Round 0: Tester casts THROW LATTE ON OPPONENT!\nPreference _latteBanishUsed changed from true to false\nRound 2: Tester casts THROW LATTE ON OPPONENT!\n") == 2,
		"each throw in the session log counts, across refills");
	// Expanded TourGuide audit pools (#730) and owner mappings.
	SmmDPool [string] byPref;
	foreach i, line in smmDTPools {
		SmmDPool parsed = smmDTParsePool(line);
		byPref[parsed.pref] = parsed;
	}
	foreach p in $strings[_knuckleboneRests,_heartstoneKillUsed,_heartstoneLuckUsed,_heartstonePalsUsed,_heartstoneBanishUsed,_heartstoneBuffUsed,_baseballInnings,_coolerYetiAdventures,_batWingsFreeFights,_voidFreeFights,_clubEmTimeUsed,_clubEmNextWeekUsed,_muffinOrderedToday,_aprilBandInstruments,_aprilBandSaxophoneUses,_aprilBandTomUses,_aprilBandPiccoloUses,_augSkillsCast,_cyberFreeFights,_photoBoothEquipment,_photoBoothEffects,_assertYourAuthorityCast,_beretBuskingUses,_archSpadeDigs,_cargoPocketEmptied,_monstersMapped,_feelEnvyUsed,_feelNostalgicUsed,_timeCopsFoughtToday,_seadentWaveUsed,_seadentLightningUsed,_monsterHabitatsRecalled,_circadianRhythmsRecalled,_leafMonstersFought,_mimicEggsObtained,_meatifyMatterUsed,_cookbookbatCrafting,_rapidPrototypingUsed,_expertCornerCutterUsed,_holidayMultitaskingUsed,_elfGuardCookingUsed,_oldSchoolCocktailCraftingUsed]
		check(byPref contains p, "TourGuide pool " + p + " is listed in smmDTPools");
	check(byPref["_circadianRhythmsRecalled"].limit == 1 && byPref["_circadianRhythmsRecalled"].kind == "skill" && byPref["_circadianRhythmsRecalled"].need == "Just the Facts",
		"Circadian Rhythms is 1/day gated by Just the Facts");
	check(byPref["_knuckleboneRests"].limit == 5 && byPref["_knuckleboneRests"].kind == "familiar" && byPref["_knuckleboneRests"].need == "Skeleton of Crimbo Past",
		"Skeleton rests are 5/day gated by familiar Skeleton of Crimbo Past");
	check(byPref["_heartstoneKillUsed"].limit == 5 && byPref["_heartstoneKillUsed"].kind == "pref" && byPref["_heartstoneKillUsed"].need == "heartstoneKillUnlocked=true",
		"Heartstone BOOM is 5/day gated by heartstoneKillUnlocked=true");
	check(byPref["_leafMonstersFought"].limit == 5 && byPref["_leafMonstersFought"].kind == "camp" && byPref["_leafMonstersFought"].need == "A Guide to Burning Leaves",
		"Burning Leaves fights are 5/day gated by campground item");
	check(byPref["_assertYourAuthorityCast"].limit == 3 && byPref["_assertYourAuthorityCast"].kind == "item" && byPref["_assertYourAuthorityCast"].need == "Clan VIP Lounge key",
		"Assert Your Authority is 3/day gated by Clan VIP Lounge key");
	same(smmDTPoolOwner(byPref["_knuckleboneRests"]), "forced.nc / mp.bootstrap / garbo / goodnight", "Skeleton rests owned by forced.nc / mp.bootstrap / garbo / goodnight");
	same(smmDTPoolOwner(byPref["_cyberFreeFights"]), "cyber.free", "CyberRealm fights owned by cyber.free");
	same(smmDTPoolOwner(byPref["_coolerYetiAdventures"]), "diet / diet.pregarbo / diet.finish", "Cooler Yeti owned by diet tasks");
	same(smmDTPoolOwner(byPref["_archSpadeDigs"]), "garden.open / route / garbo", "Archaeologist's Spade owned by garden.open / route / garbo");
	same(smmDTPoolOwner(byPref["_heartstoneKillUsed"]), "crimbo.freekills / forced.nc / garbo", "Heartstone BOOM mapped to free-kill owners");
	same(smmDTPoolOwner(byPref["_assertYourAuthorityCast"]), "crimbo.freekills / forced.nc / garbo", "Assert Your Authority mapped to free-kill owners");
	same(smmDTPoolOwner(byPref["_clubEmTimeUsed"]), "crimbo.freekills / forced.nc / garbo", "Club Back in Time mapped to free-kill owners");
	same(smmDTPoolOwner(byPref["_beretBuskingUses"]), "route / garbo", "Prismatic Beret owned by route / garbo");
	same(smmDTPoolOwner(byPref["_muffinOrderedToday"]), "monorail.muffin / monorail.muffin.order", "Monorail muffin owned by monorail.muffin tasks");
	foreach p in $strings[_cookbookbatCrafting,_rapidPrototypingUsed,_expertCornerCutterUsed,_holidayMultitaskingUsed,_elfGuardCookingUsed,_oldSchoolCocktailCraftingUsed]
		same(smmDTPoolOwner(byPref[p]), "free.crafts", "free-craft pool " + p + " owned by free.crafts");
	SmmDFCPools auditCraft = smmDFCPoolsFrom(true, 0, true, 0, true, 0, true, 0, true, 0, true, 0);
	auditCraft.wand = 5;
	auditCraft.anvil = 5;
	check(smmDFCAuditRemaining(auditCraft) == 34, "audit counts 13 cook, 3 mix, 5 smith and 13 shared only once");
	same(smmDailyResourceState(0, smmDFCAuditRemaining(auditCraft), "", "", "free.crafts", true),
		"missed: owner failed", "aggregate preserves free.crafts owner failure");
	same(smmDTPoolOwner(byPref["_batWingsFreeFights"]), "route / garbo / goodnight", "Bat Wings free flaps not mistaken for MP rests");
}

void testRegistry() {
	check(count(smmDTasks) >= 30, "the day's tasks are registered");
	int phase = 0;
	foreach i, t in smmDTasks {
		check(t.phase >= phase, t.id + " is in phase order");
		phase = t.phase;
		check(smmDPhaseNames contains t.phase, t.id + " is in a known phase");
		check(t.about != "", t.id + " has a description");
		check(smmDValidMode(t.mode_legacy) && smmDValidMode(t.mode_plan), t.id + " has valid default modes");
		check(t.do_fn != "" || t.legacy_fn != "", t.id + " has something to run");
		check(!t.museum || t.spends_turns, t.id + ": a Museum grind spends turns");
		boolean phaseName = false;
		foreach p, name in smmDPhaseNames if (name == t.id && t.id != "garbo") phaseName = true; // the garbo task is its phase
		check(!phaseName, t.id + " does not share a name with a phase");
	}
	// since 2026-11-24 the legacy profile runs the whole day: garbo and the nightcap too
	same(smmDTasks[smmDTaskIndex["garbo"]].mode_legacy, "on", "garbo runs in the legacy profile");
 check(smmDTasks[smmDTaskIndex["garbo.final"]].done_fn=="smmDTGarboFinalDone" && !smmDRanOutOfAdventures(smmDTasks[smmDTaskIndex["garbo.final"]],10,0),"the registered final task uses its endpoint instead of the generic out-of-adventures fallback");
	foreach id in $strings[diet, forced.nc, diet.pregarbo, nightcap.before, diet.turngen, garbo.final, diet.finish, goodnight.adv, goodnight]
		check(smmDTaskWanted(id), id + " runs in the legacy profile");
	check(smmDTaskIndex["drip.prep"] < smmDTaskIndex["diet"], "the drippy nugget and wine go in before the diet fills the organs");
	same(smmDLDripPrepGateReason(0, 15, true), "", "drip.prep runs when drippyJuice < needed and a Drip Museum rank gap is active");
	same(smmDLDripPrepGateReason(14, 15, true), "", "drip.prep runs when drippyJuice is still short of needed with an active rank gap");
	check(smmDLDripPrepGateReason(15, 15, true) != "", "drip.prep skips when drippyJuice already meets needed turns");
	check(smmDLDripPrepGateReason(20, 15, true) != "", "drip.prep skips when drippyJuice exceeds needed turns");
	check(smmDLDripPrepGateReason(0, 15, false) != "", "drip.prep skips when no Drip Museum rank gap is active");
	same(smmDLDripPrepGateReason(0, 0, true), "no Drip turns needed", "drip.prep skips cleanly when zero Drip turns are needed");
	check(smmDLDripPrepGateReason(20, 15, false) != "", "drip.prep skips when both drippyJuice is sufficient and no rank gap is active");
	check(!smmDLDripFits(true, 4, true, 4) && !smmDLDripFits(false, 5, true, 0)
		&& !smmDLDripFits(true, 0, false, 5), "a full organ or an already consumed item cannot reopen Drip prep");
	check(smmDLDripFits(true, 5, true, 0) && smmDLDripFits(true, 0, true, 5), "either pending item can use exactly five space");
	check(smmIRLocketCapacity(0, 0, true) == 1 && smmIRLocketCapacity(3, 0, true) == 0
		&& smmIRLocketCapacity(0, 1, false) == 2 && smmIRLocketCapacity(0, 0, false) == 3,
		"seed solver gets at most one fight while paid routing respects the reservation");
	SmmDTask swordSeed = smmDTasks[smmDTaskIndex["sword.seed"]];
	check(swordSeed.phase == 5 && swordSeed.spends_turns && swordSeed.need == 1 && !swordSeed.museum
		&& !smmDIsCriticalTask(swordSeed) && swordSeed.mode_plan == "on" && swordSeed.mode_legacy == "off",
		"sword.seed is an optional 1-turn phase-5 task exempt from museumTurns");
	same(smmDTasks[smmDTaskIndex["route.paid"]].do_fn, "smmDLRoutePaid", "route.paid excludes sword.seed so Stage 5 owns it");
	boolean prevTestMode = smmDTestMode;
	smmDTestMode = true;
	smmDTestProps["smm.daily.task.sword.seed"] = "dry";
	check(!smmDTaskPending("sword.seed"), "dry seed does not reserve resources");
	remove smmDTestProps["smm.daily.task.sword.seed"];
	smmDTestProps["_smm.daily.done.drip"] = smmDEpoch();
	same(smmDLDripPrepReady(), "the Drip is not pending today", "spent juice cannot reopen prep after Drip");
	remove smmDTestProps["_smm.daily.done.drip"];
	smmDTestProps["smm.daily.museumTurns"] = "50";
	smmDTestProps["_smm.daily.museumTurnsUsed"] = "50";
	same(smmDEngineBlock(swordSeed), "", "the registered sword.seed task still starts once museumTurns is used");
	remove smmDTestProps["smm.daily.museumTurns"];
	remove smmDTestProps["_smm.daily.museumTurnsUsed"];
	smmDTestMode = prevTestMode;
	check(smmCSwordSeedDue(true, true, true, 0, 0, 2, false), "completion keeps an adventure for a due sword.seed");
	check(!smmCSwordSeedDue(false, true, true, 0, 0, 0, false) && !smmCSwordSeedDue(true, false, true, 0, 0, 0, false)
		&& !smmCSwordSeedDue(true, true, false, 0, 0, 0, false) && !smmCSwordSeedDue(true, true, true, 3, 0, 0, false)
		&& !smmCSwordSeedDue(true, true, true, 0, 100, 0, false) && !smmCSwordSeedDue(true, true, true, 0, 0, 3, false)
		&& !smmCSwordSeedDue(true, true, true, 0, 0, 0, true),
		"completion keeps no seed adventure when sword.seed is off or the seed is impossible");
	check(smmDTaskIndex["forced.nc"] < smmDTaskIndex["sword.seed"]
		&& smmDTaskIndex["sword.seed"] < smmDTaskIndex["diet.pregarbo"]
		&& smmDTaskIndex["diet.pregarbo"] < smmDTaskIndex["garbo"],
		"Stage 5 runs in order: forced.nc -> sword.seed -> diet.pregarbo -> garbo");
	check(smmDTasks[smmDTaskIndex["diet.pregarbo"]].phase == 5 && !smmDTasks[smmDTaskIndex["diet.pregarbo"]].spends_turns
		&& !smmDIsCriticalTask(smmDTasks[smmDTaskIndex["diet.pregarbo"]]),
		"diet.pregarbo stays optional in phase 5 without spending turns");
	same(smmDTSwordSeedReadyFrom(true, true, true, 0, 0, 0, 10, 50, false), "", "sword.seed is ready when route, Sword, locket, adventures and MP are available");
	check(smmDTSwordSeedReadyFrom(false, true, true, 0, 0, 0, 10, 50, false) != "", "sword.seed skips when IoTM route is disabled");
	check(smmDTSwordSeedReadyFrom(true, false, true, 0, 0, 0, 10, 50, false) != "", "sword.seed skips without Sword of S Words");
	check(smmDTSwordSeedReadyFrom(true, true, false, 0, 0, 0, 10, 50, false) != "", "sword.seed skips without combat lover's locket");
	check(smmDTSwordSeedReadyFrom(true, true, true, 3, 0, 0, 10, 50, false) != "", "sword.seed skips after 3 daily Sword target changes");
	check(smmDTSwordSeedReadyFrom(true, true, true, 0, 100, 0, 10, 50, false) != "", "sword.seed skips once Sword reaches 100 kills");
	check(smmDTSwordSeedReadyFrom(true, true, true, 0, 0, 3, 10, 50, false) != "", "sword.seed skips once all 3 locket fights are used");
	check(smmDTSwordSeedReadyFrom(true, true, true, 0, 0, 0, 0, 50, false) != "", "sword.seed skips with 0 adventures");
	check(smmDTSwordSeedReadyFrom(true, true, true, 0, 0, 0, 10, 29, false) != "", "sword.seed skips under 30 MP");
	check(smmDTSwordSeedReadyFrom(true, true, true, 0, 0, 0, 10, 50, true) != "", "sword.seed skips when overdrunk");
	check(smmIRSwordSeedReserve(true, true) == 1 && smmIRSwordSeedReserve(true, false) == 0 && smmIRSwordSeedReserve(false, true) == 0,
		"route.paid (skipping the seed) keeps 1 locket fight and 1 paid turn for a still-eligible sword.seed");
	check(!smmIRSeedOnlySpent(1, 0, 1, 0) && smmIRSeedOnlySpent(1, 0, 2, 1) && smmIRSeedOnlySpent(1, 0, 1, 1)
		&& !smmIRSeedOnlySpent(-1, -1, 3, 3),
		"the seed-only pass stops after one locket fight or target change; whole-route passes are not limited");
	check(smmDTSwordSeedMPReachable(10, 100) == 30 && smmDTSwordSeedMPReachable(50, 100) == 50 && smmDTSwordSeedMPReachable(10, 20) == 10,
		"sword.seed readiness counts MP it can restore to 30, unless max MP is below 30");
	check(smmDLDripRankGapFrom(true, false, false, 0) && smmDLDripRankGapFrom(true, true, false, 0),
		"drip.prep treats an uncached or unknown Museum standing as a rank gap");
	check(smmDLDripRankGapFrom(true, true, true, 3) && !smmDLDripRankGapFrom(true, true, true, 0) && !smmDLDripRankGapFrom(false, false, false, 0),
		"drip.prep sees a gap only when copies are missing, and never for an undisplayable item");
	boolean prevNoPaid = smmIRNoPaidTurns;
	boolean prevSnapValid = smmIRPoolSnapshotValid;
	try {
		smmIRPoolSnapshot["turns.paid"] = new SmmRPResource("Paid turns", 10, true, "");
		smmIRPoolSnapshotValid = true;
		smmIRNoPaidTurns = true;
		check(smmIRPaidRemaining() == 0, "smmIRPaidRemaining returns 0 while sober when smmIRNoPaidTurns is left true");
		check(smmDTSwordSeedPaidRemaining() == 10, "sword.seed paid-turn check ignores a leftover free-only route flag");
		check(smmIRNoPaidTurns, "sword.seed paid-turn check restores smmIRNoPaidTurns afterward");
		smmIRPoolSnapshot["turns.paid"] = new SmmRPResource("Paid turns", 0, true, "");
		check(smmDTSwordSeedPaidRemaining() == 0, "sword.seed paid-turn check returns 0 when no paid turns remain");
	} finally {
		smmIRNoPaidTurns = prevNoPaid;
		smmIRPoolSnapshotValid = prevSnapValid;
		remove smmIRPoolSnapshot["turns.paid"];
	}
	check(smmDTaskIndex["garbo"] < smmDTaskIndex["nightcap.before"] && smmDTaskIndex["nightcap.before"] < smmDTaskIndex["diet.turngen"]
		&& smmDTaskIndex["diet.turngen"] < smmDTaskIndex["garbo.final"] && smmDTaskIndex["garbo.final"] < smmDTaskIndex["diet.finish"]
		&& smmDTaskIndex["diet.finish"] < smmDTaskIndex["goodnight.adv"] && smmDTaskIndex["goodnight.adv"] < smmDTaskIndex["goodnight"],
		"the nightcap runs in the order it was run by hand");
	SmmDTask crafts = smmDTasks[smmDTaskIndex["free.crafts"]];
	check(crafts.repeatable && crafts.done_fn == "" && crafts.ready_fn == "smmDFCReady", "free crafts rechecks readiness without a terminal skip");
	check(smmDTaskIndex["goodnight"] < smmDTaskIndex["close.report"], "the report comes after good_night, so its unused list is the day's real one");
	check(smmDTasks[smmDTaskIndex["garbo.final"]].spends_turns && !smmDTasks[smmDTaskIndex["goodnight.adv"]].spends_turns,
		"the last garbo run spends turns; the overdrunk turns are not blocked as turns");
	same(smmDTasks[smmDTaskIndex["route.paid"]].mode_legacy, "off", "the route runs once in the legacy profile");
	same(smmDTasks[smmDTaskIndex["oasis"]].mode_plan, "off", "the plan profile leaves the Oasis turns to garbo");
	check(smmDTSpendReadyFrom(false, "on", "") != "" && smmDTSpendReadyFrom(true, "on", "") == "" && smmDTSpendReadyFrom(false, "off", "") == "" && smmDTSpendReadyFrom(false, "", "true") == "", "the spending step waits for garbo unless garbo is off or overridden");
	check(smmDPhaseNames[smmDTasks[smmDTaskIndex["close.book"]].phase] == "close" && smmDTaskIndex["close.book"] < smmDTaskIndex["close.spend"], "purchases are booked before the spending step");
	check(smmDTaskIndex["mp.bootstrap"] < smmDTaskIndex["breakfast.second"], "MP is restored before second breakfast");
	check(smmDTaskIndex["day.open"] == 0, "the day opens first");
	check(smmDTaskIndex["ask.fax"] < smmDTaskIndex["mp.bootstrap"] && smmDTaskIndex["ask.fax"] < smmDTaskIndex["completion.fax"], "the fax question is asked at the start of the run (Sacha, 2026-12-11)");
	same(smmDHookBeforeTask, "smmDMpHook", "the MP check runs before each task");
	same(smmDHookRunStart, "smmDTRunStart", "prompt setup and the safe workshed return (#611) run from the run-start hook");

	check(count(smmDTSettingWarnings()) >= 1, "setting warnings can be computed logged out");
}

void testWorkshed() {
	check(smmDTAsdonGoal("") == 600, "Asdon goal defaults to 600 turns");
	check(smmDTAsdonGoal("250") == 250 && smmDTAsdonGoal("0") == 1, "Asdon goal setting, at least one turn");
	SmmDTask w = smmDTasks[smmDTaskIndex["workshed"]];
	check(w.do_fn == "smmDLWorkshed" && w.done_fn == "" && w.mode_plan == "on" && w.mode_legacy == "on", "workshed: the observed comparison can select any evidenced owned installation without a train-only done test");
	// #418: a switch that cannot be confirmed fails this task softly. The assert
	// it replaced aborted the run before the diet and garbo. Logged out no switch
	// can be confirmed, so the call below ended this test before the fix.
	string problemBefore = smmDTaskProblem;
	smmDTaskProblem = "";
	smmDLWorkshed();
	same(smmDTaskProblem, kSmmDLWorkshedProblem, "an unconfirmed workshed switch is a task problem, not an abort");
	smmDTaskProblem = problemBefore;
	check(!smmDIsCriticalTask(w) && !w.repeatable, "and the workshed is an ordinary task: its problem costs an attempt and never stops the day");
	string workshedSrc = file_to_buffer("scripts/smmDailyLegacy.ash").to_string();
	int workshedAt = workshedSrc.index_of("void smmDLWorkshed()");
	int workshedEnd = workshedAt < 0 ? -1 : workshedSrc.index_of("\n}", workshedAt);
	check(workshedAt >= 0 && workshedEnd > workshedAt && !workshedSrc.substring(workshedAt, workshedEnd).contains_text("assert(")
		&& !workshedSrc.substring(workshedAt, workshedEnd).contains_text("abort("), "smmDLWorkshed neither asserts nor aborts");
}

void testNewImplementations() {
	foreach i, t in smmDTasks
		check(t.do_fn != "", "every task has new code for the plan profile: " + t.id);
	check(smmDNChampagneSpent(0, true) && !smmDNChampagneSpent(3, true) && !smmDNChampagneSpent(0, false), "champagne done once the charge is spent and the tote changed");
	check(smmDNPartyDone(10, "started") && smmDNPartyDone(4, "finished") && !smmDNPartyDone(4, "step1"), "party done at ten free turns or a finished quest");
	check(smmDNSpacegateDone("0") && !smmDNSpacegateDone("5") && !smmDNSpacegateDone(""), "Spacegate done at zero turns left, unknown is open");
	check(!smmDNSpacegateDone("unknown") && !smmDNSpacegateDone("-1"),"malformed or sentinel energy cannot become a completed Spacegate block");
	check(smmDNFishingDone(1, 30, "true") && smmDNFishingDone(40, 0, "true") && smmDNFishingDone(40, 30, "false") && !smmDNFishingDone(40, 30, "true"), "fishing done when Fishy or water breathing runs out, or the sea was declined");
	check(smmDNScienceDone(true, true, true) && smmDNScienceDone(false, false, true) && !smmDNScienceDone(true, false, true) && !smmDNScienceDone(true, true, false), "science done when the horror and tentacle are fought");
}

void testDeedsLeft() {
	check(smmDTDeedsLeft(true, true, true, true) == "", "all four deeds done: nothing left");
	check(smmDTDeedsLeft(true, false, false, true) == "space jellyfish, li'l pirate costume", "unfinished deeds are named in order");
	check(smmDTDeedsLeft(false, true, true, false) == "the garden's familiar item, the LOV Tunnel", "garden and tunnel named");
	same(smmDTDeedsReadyFrom(true), "overdrunk", "#817 deeds skips cleanly when overdrunk");
	same(smmDTDeedsReadyFrom(false), "", "#817 deeds is ready when sober");
	SmmDTask deeds = smmDTasks[smmDTaskIndex["deeds"]];
	check(deeds.ready_fn == "smmDTDeedsReady" && deeds.do_fn == "smmDTDeeds" && deeds.done_fn == "smmDTDeedsDone" && deeds.mode_plan == "on" && deeds.mode_legacy == "legacy", "deeds: new code in the plan profile, overdrunk ready guard, done from the game state");
}

void resetGateAnapestsTestState() {
	clear(smmDTestAnapestsTurns);
	clear(smmDTestAnapestsShruggable);
	clear(smmDTestAnapestsHasShruggable);
	smmDTestAnapestsEncounter = false;
	smmDTestAnapestsDryRun = false;
	smmDTestAnapestsInv = 0;
	smmDTestAnapestsSpare = 0;
	smmDTestAnapestsProtectedCureAll = false;
	smmDTestAnapestsFenced = false;
	smmDTestAnapestsCanInteract = true;
	smmDTestAnapestsBuyFail = false;
	smmDTestAnapestsUneffectFail = false;
	smmDTestAnapestsUneffectCalls = 0;
	smmDTestAnapestsBuyCalls = 0;
	smmDLastClearTextManglingReason = "";
}

void testTextManglingCombatPrep() {
	check(smmDAltersPageText($effect[Just the Best Anapests])
		&& smmDAltersPageText($effect[Yes, Can Haz])
		&& !smmDAltersPageText($effect[Polka of Plenty])
		&& !smmDAltersPageText($effect[none]),
		"#817 smmDAltersPageText identifies text-mangling effects");
	same(smmDUneffectCommand($effect[Just the Best Anapests]), "uneffect [" + to_int($effect[Just the Best Anapests]) + "]", "#817 gate uneffect uses exact effect ID for Just the Best Anapests");
	same(smmDUneffectCommand($effect[Yes, Can Haz]), "uneffect [" + to_int($effect[Yes, Can Haz]) + "]", "#817 gate uneffect uses exact effect ID for comma-named Yes, Can Haz");
	same(smmDUneffectCommand($effect[none]), "", "#817 gate uneffect returns empty for none");
	same(smmDTextManglingClearAction(0, false, false, true, true, 0, 0, false, false, true), "none", "#817 inactive effect needs no action");
	same(smmDTextManglingClearAction(50, true, false, true, true, 1, 1, false, false, true), "encounter", "#817 active encounter blocks uneffect");
	same(smmDTextManglingClearAction(50, false, true, true, true, 1, 1, false, false, true), "dry_run", "#817 dry run blocks uneffect");
	same(smmDTextManglingClearAction(2147483647, false, false, true, false, 1, 1, false, false, true), "unremovable", "#817 intrinsic effect is not removable");
	same(smmDTextManglingClearAction(50, false, false, true, true, 0, 0, true, true, false), "shrug", "#817 shruggable effect clears for free even when fenced with 0 SGEEAs");
	same(smmDTextManglingClearAction(50, false, false, true, false, 1, 1, true, false, true), "cure_all_protected", "#817 Museum-protected ancient cure-all blocks non-shruggable uneffect");
	same(smmDTextManglingClearAction(50, false, false, true, false, 1, 1, false, true, false), "owned", "#817 non-shruggable prefers owned spare SGEEA even when fenced");
	same(smmDTextManglingClearAction(50, false, false, true, false, 1, 0, false, true, true), "fenced", "#817 buy fence blocks purchase when inventory copy is Museum-reserved");
	same(smmDTextManglingClearAction(50, false, false, true, false, 0, 0, false, false, false), "cannot_buy", "#817 cannot buy SGEEA when unable to interact");
	same(smmDTextManglingClearAction(50, false, false, true, false, 0, 0, false, false, true), "buy", "#817 non-shruggable unowned unfenced chooses guarded buy");

	boolean prevTest = smmDTestMode;
	boolean prevAnapests = smmDTestAnapestsMode;
	smmDTestMode = true;
	smmDTestAnapestsMode = true;
	try {
		// smmDPrepareDebuffs clears Just the Best Anapests even in PirateRealm and when buy-fenced with 0 SGEEAs
		resetGateAnapestsTestState();
		smmDTestAnapestsTurns[$effect[Just the Best Anapests]] = 50;
		smmDTestAnapestsFenced = true;
		smmDPrepareDebuffs($location[PirateRealm Island]);
		check(smmDTestAnapestsTurns[$effect[Just the Best Anapests]] == 0
			&& smmDTestAnapestsUneffectCalls == 1 && smmDTestAnapestsBuyCalls == 0,
			"#817 smmDPrepareDebuffs shrugs Just the Best Anapests for free even in PirateRealm when buy-fenced");

		// Non-shruggable Yes, Can Haz uses owned spare SGEEA with zero buys
		resetGateAnapestsTestState();
		smmDTestAnapestsTurns[$effect[Yes, Can Haz]] = 30;
		smmDTestAnapestsInv = 1; smmDTestAnapestsSpare = 1;
		smmDTestAnapestsFenced = true;
		smmDPrepareDebuffs($location[Lair of the Ninja Snowmen]);
		check(smmDTestAnapestsTurns[$effect[Yes, Can Haz]] == 0
			&& smmDTestAnapestsInv == 0 && smmDTestAnapestsUneffectCalls == 1 && smmDTestAnapestsBuyCalls == 0,
			"#817 smmDPrepareDebuffs uses owned spare SGEEA for non-shruggable text-mangling");

		// Non-shruggable Yes, Can Haz refuses when fenced with 0 spare SGEEAs and records reason
		resetGateAnapestsTestState();
		smmDTestAnapestsTurns[$effect[Yes, Can Haz]] = 30;
		smmDTestAnapestsInv = 1; smmDTestAnapestsSpare = 0;
		smmDTestAnapestsFenced = true;
		smmDPrepareDebuffs($location[Lair of the Ninja Snowmen]);
		check(smmDTestAnapestsTurns[$effect[Yes, Can Haz]] == 30
			&& smmDTestAnapestsBuyCalls == 0 && smmDTestAnapestsUneffectCalls == 0
			&& smmDLastClearTextManglingReason == "fenced",
			"#817 smmDPrepareDebuffs respects buy fence and warns when text-mangling stays active");

		// Non-shruggable Yes, Can Haz buys via guarded buy when unfenced and clears
		resetGateAnapestsTestState();
		smmDTestAnapestsTurns[$effect[Yes, Can Haz]] = 30;
		smmDPrepareDebuffs($location[Lair of the Ninja Snowmen]);
		check(smmDTestAnapestsTurns[$effect[Yes, Can Haz]] == 0
			&& smmDTestAnapestsBuyCalls == 1 && smmDTestAnapestsUneffectCalls == 1,
			"#817 smmDPrepareDebuffs buys 1 SGEEA through guarded buy and clears non-shruggable text-mangling");

		// Encounter guard prevents action during combat/choice
		resetGateAnapestsTestState();
		smmDTestAnapestsTurns[$effect[Just the Best Anapests]] = 50;
		smmDTestAnapestsEncounter = true;
		smmDPrepareDebuffs($location[Lair of the Ninja Snowmen]);
		check(smmDTestAnapestsTurns[$effect[Just the Best Anapests]] == 50
			&& smmDTestAnapestsUneffectCalls == 0 && smmDLastClearTextManglingReason == "encounter",
			"#817 smmDPrepareDebuffs skips cleanup during active combat or choice");
	} finally {
		resetGateAnapestsTestState();
		smmDTestAnapestsMode = prevAnapests;
		smmDTestMode = prevTest;
	}
}

void testSeedPreviewDiagnostics() {
	// Logged out, the locket adds no candidates. Supply a block large enough
	// to trigger pruning, including metadata for the lowest-ranked action.
	smmIRNote("existing route note");
	for i from 1 to 61 {
		string id = "2026-06.seed." + i;
		smmIRActions[id] = smmRPNewAction("test seed", 1, i);
		smmIRActions[id].costs["route.locket"] = 1;
		smmIRWorkers[id].kind = "sword.seed";
		smmIRWorkers[id].foe = $monster[spooky vampire];
		smmIRWhy[id] = "preview reason";
		smmIRExpect[id] = "preview expectation";
		smmIRThen[id] = "preview next step";
	}
	check(smmIRPreviewSeed() == $monster[spooky vampire], "preview still selects a fight after pruning");
	check(!smmIRCandidatesPruned && count(smmIRNotes) == 1 && smmIRNotes[0] == "existing route note",
		"preview pruning leaves the paid route's notes and pruning flag alone");
	check(count(smmIRActions) == 0 && count(smmIRWorkers) == 0 && count(smmIRWhy) == 0
		&& count(smmIRExpect) == 0 && count(smmIRThen) == 0, "preview clears even pruned candidates' explanations");
	clear(smmIRNotes);
}

void testSeedSelection() {
	monster priorFoe = smmIRSeedReservation;
	boolean priorSkip = smmIRSkipSwordSeed;
	boolean priorReserve = smmIRReserveSwordSeed;
	try {
		smmIRSeedReservation = $monster[spooky vampire];
		smmIRSkipSwordSeed = false;
		smmIRReserveSwordSeed = false;
		check(smmIRReservedSeedFoe() == $monster[none], "a stored foe alone does not imply a reservation");
		smmIRReserveSwordSeed = true;
		check(smmIRReservedSeedFoe() == $monster[none], "a route planning its own seed ignores the held foe");
		smmIRSkipSwordSeed = true;
		check(smmIRReservedSeedFoe() == $monster[spooky vampire], "a paid route reserving for later protects the held foe");
		smmIRReserveSwordSeed = false;
		check(smmIRReservedSeedFoe() == $monster[none], "skipping without reserving releases the held foe");
	} finally {
		smmIRSeedReservation = priorFoe;
		smmIRSkipSwordSeed = priorSkip;
		smmIRReserveSwordSeed = priorReserve;
	}

	SmmRPAction [string] actions;
	SmmIRWork [string] workers;
	SmmRPResource [string] pools;
	SmmRPReservation [int] reservations;
	SmmRPContext context = new SmmRPContext("iotm.route", 100, true, 0, 20000);
	pools["route.locket"] = new SmmRPResource("one fight", smmIRLocketCapacity(0, 0, true), true, "");
	actions["seed"] = smmRPNewAction("loot upgrade", 1, 90);
	actions["seed"].input_cost = 100;
	actions["seed"].costs["route.locket"] = 1;
	workers["seed"].kind = "sword.seed";
	workers["seed"].foe = $monster[spooky vampire];
	SmmRPPlan plan = smmRPSolve(actions, pools, reservations, context);
	monster selected = smmIRSelectedSeed(plan, workers);
	check(plan.valid && selected == $monster[none] && !smmDTSeedNeedsRestore(selected, 0, 60),
		"an unprofitable upgrade reserves no fight and spends no MP restores");
	actions["seed"].goal = "museum.seed";
	actions["seed"].missing = 1;
	actions["seed"].collection_value = 20;
	plan = smmRPSolve(actions, pools, reservations, context);
	check(smmIRSelectedSeed(plan, workers) == $monster[none], "an unfunded Museum upgrade cannot reserve a fight");
	context.collection_budget = 10;
	plan = smmRPSolve(actions, pools, reservations, context);
	selected = smmIRSelectedSeed(plan, workers);
	check(selected == $monster[spooky vampire] && smmDTSeedNeedsRestore(selected, 59, 60)
		&& !smmDTSeedNeedsRestore(selected, 60, 60), "a funded seed restores only below the MP target");
	pools["route.locket"].remaining = 0;
	plan = smmRPSolve(actions, pools, reservations, context);
	check(smmIRSelectedSeed(plan, workers) == $monster[none], "an exhausted locket prevents reservation");
	check(smmIRSeedMPReady(true, 0, 60, 60) && !smmIRSeedMPReady(true, 0, 59, 60)
		&& !smmIRSeedMPReady(false, 0, 60, 60), "only a dedicated fight can plan against recoverable MP");
}

void main() {
	testSeedSelection();
	testSeedPreviewDiagnostics();
	testDeedsLeft();
	testTextManglingCombatPrep();
	testNewImplementations();
	testWorkshed();
	int [item] guzzlrOwned;
	foreach gear in $items[Guzzlr shoes,Guzzlr pants,Guzzlr hat] guzzlrOwned[gear]=1;
	string guzzlr=smmGuzzlrGear("item",guzzlrOwned);
	check(guzzlr.contains_text("equip Guzzlr shoes") && guzzlr.contains_text("equip Guzzlr pants") && guzzlr.contains_text("equip Guzzlr hat"),"Guzzlr gear additions accumulate instead of replacing one another");
	string guzzlrLocked=smmGuzzlrGear("equip spring shoes, equip mafia thumb ring, equip ring of Detect Boring Doors, equip pantogram pants, -equip Guzzlr hat",guzzlrOwned);
	check(!guzzlrLocked.contains_text(", equip Guzzlr") && guzzlrLocked.contains_text("equip spring shoes"),"Guzzlr gear respects occupied slots and exclusions");
	clear(guzzlrOwned);
	check(smmGuzzlrGear("item",guzzlrOwned)=="item","unowned Guzzlr gear cannot become a required purchase");
	testAllowance();
	testPurchases();
	testGarboPurchaseSegments();
	testGarboSpendCarveout();
	testBooking();
 testPriceAuditCoverage();
 testPriceAuditPersistence();
	testFence();
	testGarbo();
	testHold();
	testForcedNoncombats();
	testGrindValue();
	testGrindSkip();
	testFeelEnvy();
	testForcedNcTargets();
	testRankRetry();
 check(smmDMPSourceCosts("nuns")["mp.nuns"]==1,"the free MP nuns worker declares one native visit");
 check(smmDOscusReady(250,1,false,1),"a wholly missing 250 MP can use an owned unreserved daily soda");
 check(!smmDOscusReady(249,1,false,1),"small MP deficits preserve the daily soda");
 check(!smmDOscusReady(250,0,false,1),"the free MP worker never acquires a missing soda");
 check(!smmDOscusReady(250,1,true,1),"an already-used daily soda is held");
 check(!smmDOscusReady(250,1,false,0),"the worker preserves another owner's soda reservation");
	testMpSources();
	testAuditTable();
	testRegistry();
	// PR 2 safety invariant: zero set_property("valueOfAdventure", ...) calls across Crimbo/diet/daily scripts
	foreach fname in $strings[scripts/smmDiet.ash, scripts/smmDailyTasks.ash, scripts/smmDailyCrimbo.ash, scripts/smmDailyCrimboLabyrinth.ash, scripts/smmDailyCore.ash] {
		string src = file_to_buffer(fname).to_string();
		check(length(src) > 0 && !contains_text(src, "set_property(\"valueOfAdventure\""), fname + " loaded and never mutates valueOfAdventure");
	}
	if (failures == 0) print("PASS smmDailyGateTest: " + checks + " checks");
	else print("FAILED smmDailyGateTest: " + failures + " of " + checks + " checks", "red");
}
