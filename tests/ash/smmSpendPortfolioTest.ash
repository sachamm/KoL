import <smmDailyTasks.ash>
// #546: the Display Case portfolio's queues, sale checks and ceilings, and the
// one liquidation rate q with its listing throttle.
int checks;
int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }

// Candidates are numbered by item id, so the wanted order is easy to read.
SmmSpendGap [int] gapList(int first, int last, int perCopy, boolean ten) {
	SmmSpendGap [int] gaps;
	for id from first to last {
		SmmSpendGap g;
		g.it = id.to_item(); g.quantity = 1; g.estimate = perCopy * id; g.toTen = ten;
		gaps[count(gaps)] = g;
	}
	return gaps;
}
void append(SmmSpendGap [int] into, SmmSpendGap [int] more) { foreach i, g in more into[count(into)] = g; }
int slots(SmmSpendSlot [int] queue, int first, int last) {
	int n;
	foreach i, look in queue if (look.id >= first && look.id <= last) n += 1;
	return n;
}
int [int] laneIds(SmmSpendSlot [int] queue, int first, int last) {
	int [int] ids;
	foreach i, look in queue if (look.id >= first && look.id <= last) ids[count(ids)] = look.id;
	return ids;
}
string joined(int [int] ids) {
	string out;
	foreach i, id in ids out += (out == "" ? "" : ",") + id;
	return out;
}
SmmSpendQuote quoteOf(item it, int gap, float average, int price) {
	SmmSpendQuote q;
	q.it = it; q.gap = gap; q.average = average; q.price = price; q.toTen = true;
	return q;
}
SmmSpendSale saleOf(int quantity, int limit) { SmmSpendSale s; s.quantity = quantity; s.limit = limit; return s; }

void testQueues() {
	// ids 100-199 priced top-ten gaps, 200-299 priced first-place gaps,
	// 300-399 gaps with no stored price, 400-499 surplus.
	SmmSpendGap [int] gaps = gapList(200, 299, 1, false);
	append(gaps, gapList(100, 199, 1000, true));
	append(gaps, gapList(300, 399, 0, true));
	SmmSpendGap [int] surplus = gapList(400, 499, 10, false);
	SmmSpendSlot [int] queue = smmSpendPortfolioQueue(gaps, surplus, 0, 0, 0, 60);
	check(count(queue) == 60, "the queue uses all 60 lookups, got " + count(queue));
	check(slots(queue, 100, 299) == 35 && slots(queue, 300, 399) == 10 && slots(queue, 400, 499) == 15, "35 priced gaps, 10 unpriced ones and 15 surplus items");
	boolean [int] seen;
	foreach i, look in queue seen[look.id] = true;
	check(count(seen) == 60, "no item is quoted twice");
	int [int] ranked = laneIds(queue, 100, 299);
	check(ranked[0] == 100 && ranked[17] == 117, "top-ten gaps lead, cheapest first, however cheap the first-place gaps are: " + joined(ranked));
	check(ranked[18] == 118 && ranked[34] == 134, "then the rotation takes the next ids without repeating a ranked one");
	check(joined(laneIds(queue, 400, 499)).starts_with("499,498,497,496,495,494,493,492,400,401"), "surplus with the most Meat leads, then its own rotation");
	check(joined(laneIds(queue, 300, 399)) == "300,301,302,303,304,305,306,307,308,309", "unpriced gaps only rotate");
	int moves;
	foreach i, look in queue {
		string want = look.id >= 400 ? kSmmSpendSurplusCursorKey : (look.id >= 300 ? kSmmSpendDiscoveryCursorKey : kSmmSpendGapCursorKey);
		if (look.cursor != "") { moves += 1; check(look.cursor == want, "each lane moves only its own cursor: " + look.id); }
	}
	check(moves == 17 + 10 + 7, "ranked candidates move no cursor");
	check(queue[0].id == 100 && queue[1].id == 499 && queue[2].id == 300, "the lanes take turns, so an outage leaves none of them out");

	queue = smmSpendPortfolioQueue(gaps, surplus, 150, 305, 450, 60);
	ranked = laneIds(queue, 100, 299);
	check(ranked[0] == 100 && ranked[18] == 151, "the rotation resumes after its cursor while the ranked half starts afresh");
	check(laneIds(queue, 300, 399)[0] == 306 && laneIds(queue, 400, 499)[8] == 451, "so do the unpriced gaps and the surplus, each from its own cursor");
	queue = smmSpendPortfolioQueue(gaps, surplus, 299, 399, 9999, 60);
	check(laneIds(queue, 100, 299)[18] == 118 && laneIds(queue, 300, 399)[0] == 300 && laneIds(queue, 400, 499)[8] == 400, "a cursor past the end wraps round");

	SmmSpendGap [int] none;
	check(count(smmSpendPortfolioQueue(none, surplus, 0, 0, 0, 60)) == 60, "with no gap to buy, surplus uses every lookup");
	queue = smmSpendPortfolioQueue(gaps, none, 0, 0, 0, 60);
	check(count(queue) == 60 && slots(queue, 300, 399) == 13, "with no surplus, gaps use every lookup");
	queue = smmSpendPortfolioQueue(gapList(300, 399, 0, true), gapList(400, 401, 10, false), 0, 0, 0, 60);
	check(count(queue) == 60 && slots(queue, 400, 401) == 2 && slots(queue, 300, 399) == 58, "a lane that cannot fill its share leaves the rest to the others");
	queue = smmSpendPortfolioQueue(gapList(100, 104, 5, true), gapList(400, 402, 10, false), 0, 0, 0, 60);
	check(count(queue) == 8, "a short list is quoted once");
	check(count(smmSpendPortfolioQueue(gaps, surplus, 0, 0, 0, 0)) == 0 && count(smmSpendPortfolioQueue(none, none, 0, 0, 0, 60)) == 0, "no lookups or no candidates: no queue");
	foreach n in $ints[1, 2, 3, 4, 7, 45, 59, 61] check(count(smmSpendPortfolioQueue(gaps, surplus, 0, 0, 0, n)) == n, "never more than " + n + " lookups");
	int [int] ids; ids[0] = 9; ids[1] = 5; ids[2] = 7;
	check(joined(smmSpendRotateFrom(ids, 5)) == "7,9,5" && joined(smmSpendRotateFrom(ids, 6)) == "7,9,5", "a rotation goes on by item id even when its last item is gone");
}

void testCeilings() {
	check(smmSpendSaleCap(1000.0, 0.2) == 800 && smmSpendSaleCap(1000.0, 0.0) == 800 && smmSpendSaleCap(1000.0, 0.3) == 700, "a sale is 20% or more under the average, never less");
	check(smmSpendSaleCap(0.0, 0.2) == 0 && smmSpendSaleCap(-5.0, 0.2) == 0, "an unknown average has no sale ceiling");
	check(smmSpendRankCap(1000.0, 0) == 1000 && smmSpendRankCap(999.9, 0) == 999 && smmSpendRankCap(1000.0, 5) == 1050, "a whole gap costs at most the average plus the setting");
	check(smmSpendRankCap(1000.0, 50) == 1100 && smmSpendRankCap(1000.0, -50) == 1000, "the ceiling stays between the average and 10% over it");
	check(smmSpendRankCap(0.0, 10) == 0, "an unknown average has no rank ceiling");
	check(smmSpendRankCapPercentFrom("") == 0 && smmSpendRankCapPercentFrom("10") == 10 && smmSpendRankCapPercentFrom("25") == 10
		&& smmSpendRankCapPercentFrom("-3") == 0 && smmSpendRankCapPercentFrom("junk") == 0, "rankCapPercent defaults to 0 and is clamped to 0-10");
	check(smmSpendMaxSaleChecks() == 15, "15 sale checks a pass by default");
}

void testSaleChecks() {
	SmmSpendQuote [int] quotes;
	quotes[0] = quoteOf($item[seal tooth], 5, 1000.0, 1001);      // over 1.25 x 800
	quotes[1] = quoteOf($item[helmet turtle], 5, 1000.0, 1000);   // near a sale
	quotes[2] = quoteOf($item[spices], 5, 1000.0, 800);           // on sale
	quotes[3] = quoteOf($item[ketchup], 5, 1000.0, 0);            // no price
	quotes[4] = quoteOf($item[meat paste], 5, 0.0, 10);           // no average
	quotes[5] = quoteOf($item[meat stack], 5, 1000.0, 900);       // near a sale
	check(joined(smmSpendSaleChecks(quotes, 0.2, 15)) == "2,1,5", "quotes on sale are checked first, then near ones in queue order; no price or average means no check");
	check(joined(smmSpendSaleChecks(quotes, 0.2, 2)) == "2,1" && count(smmSpendSaleChecks(quotes, 0.2, 0)) == 0, "maxSaleChecks bounds the searches");
	SmmSpendQuote [int] many;
	for i from 0 to 44 many[i] = quoteOf($item[seal tooth], 5, 1000.0, i % 2 == 0 ? 700 : 900);
	check(count(smmSpendSaleChecks(many, 0.2, 15)) == 15, "45 candidates still make 15 searches");

	SmmMallListing [int] tiers = smmSpendParseMallTiers("  2 @ 500 meat\n  3 @ 790 meat\n  40 @ 900 meat\n");
	SmmSpendSale sale = smmSpendSaleFrom(tiers, 100, 800, 0, 0);
	check(sale.quantity == 5 && sale.limit == 790, "only the copies listed at or under the cap count, at the dearest one's price");
	sale = smmSpendSaleFrom(tiers, 2, 800, 0, 0);
	check(sale.quantity == 2 && sale.limit == 500, "a small gap pays no more than the tier that fills it");
	sale = smmSpendSaleFrom(tiers, 100, 800, 500, 2);
	check(sale.quantity == 3 && sale.limit == 790, "our own listing is not for sale to us");
	sale = smmSpendSaleFrom(tiers, 100, 800, 500, 50);
	check(sale.quantity == 3, "our own stock never cancels other tiers");
	check(smmSpendSaleFrom(tiers, 100, 400, 0, 0).quantity == 0 && smmSpendSaleFrom(smmSpendParseMallTiers(""), 100, 800, 0, 0).quantity == 0
		&& smmSpendSaleFrom(tiers, 0, 800, 0, 0).quantity == 0, "nothing under the cap, a failed search or no gap: no sale");
}

void testOffers() {
	SmmSpendQuote q = quoteOf($item[seal tooth], 100, 1000.0, 950);
	SmmPortfolioOffer offer = smmSpendGapOffer(q, saleOf(4, 700), 0.2, true, 0);
	check(offer.quantity == 4 && offer.limit == 700 && !offer.whole && offer.discount > 0.29 && smmPortfolioTier(offer) == 1, "a small lot is offered at its own size and price, in tier 1");
	offer = smmSpendGapOffer(q, saleOf(500, 700), 0.2, true, 0);
	check(offer.quantity == 100, "and never more than the gap");
	offer = smmSpendGapOffer(q, saleOf(4, 800), 0.2, true, 0);
	check(offer.limit == 800 && smmPortfolioTier(offer) == 1, "exactly 20% off is a sale");
	offer = smmSpendGapOffer(q, saleOf(4, 801), 0.2, true, 0);
	check(offer.whole && offer.limit == 1000, "a price above the sale cap is not");
	offer = smmSpendGapOffer(q, saleOf(0, 0), 0.2, true, 0);
	check(offer.whole && offer.quantity == 100 && offer.limit == 1000 && offer.discount == 0.0 && smmPortfolioTier(offer) == 3, "without copies on sale the gap is offered whole, up to the average");
	q.price = 1001;
	check(smmSpendGapOffer(q, saleOf(0, 0), 0.2, true, 0).quantity == 0, "a quote over the average buys nothing by default");
	check(smmSpendGapOffer(q, saleOf(0, 0), 0.2, true, 10).limit == 1100, "rankCapPercent allows it");
	q.price = 700;
	check(smmSpendGapOffer(q, saleOf(0, 0), 0.2, false, 10).quantity == 0, "a low quote with no copies found is no sale, and rankPass = false buys only sales");
	offer = smmSpendGapOffer(q, saleOf(0, 0), 0.2, true, 0);
	check(offer.whole, "with rankPass it is bought whole or not at all, so its stock is checked first");
	q.average = 0;
	check(smmSpendGapOffer(q, saleOf(4, 1), 0.2, true, 10).quantity == 0, "an unknown average buys nothing");
	q.average = 1000; q.price = 0;
	check(smmSpendGapOffer(q, saleOf(4, 700), 0.2, true, 10).quantity == 0, "neither does an unknown price");

	// Over-reservation: 100 copies wanted, 4 on sale, must leave budget for the next offer.
	SmmPortfolioOffer [int] offers;
	offers[0] = smmSpendGapOffer(quoteOf($item[seal tooth], 100, 1000.0, 950), saleOf(4, 700), 0.2, true, 0);
	offers[1] = smmSpendGapOffer(quoteOf($item[helmet turtle], 10, 100.0, 90), saleOf(0, 0), 0.2, true, 0);
	SmmPortfolioOffer [int] plan = smmPortfolioPlan(offers, 3800);
	check(count(plan) == 2 && plan[0].quantity == 4 && plan[1].it == $item[helmet turtle] && plan[1].quantity == 10, "a four-copy sale reserves four copies' Meat, not the whole gap's");
}

void testRate() {
	check(smmLiquidDailyRate(1400, 5, 14, 200, 0.15) == 15.0, "q is the share of the average day's sales");
	check(smmLiquidDailyRate(4, 5, 4, 1, 0.15) == 0.0 && smmLiquidDailyRate(5, 5, 3, 3, 0.15) > 0.0, "too few copies sold: no q");
	check(smmLiquidDailyRate(1400, 5, 2, 700, 0.15) == 0.0, "fewer than three selling dates: no q");
	check(smmLiquidDailyRate(1000, 5, 5, 801, 0.15) == 0.0 && smmLiquidDailyRate(1000, 5, 5, 800, 0.15) > 0.0, "one date above 80% of the volume: no q");
	check(smmLiquidDailyRate(0, 0, 14, 0, 0.15) == 0.0 && smmLiquidDailyRate(-5, -5, 14, 0, 0.15) == 0.0, "no volume: no q");
	check(smmLiquidDailyRate(1400, 5, 14, 200, 0.0) == 0.0 && smmLiquidDailyRate(1400, 5, 14, 200, 1.0) == 25.0, "the share is clamped to 0-0.25");
	check(smmEconMarketShareFrom("", "") == kSmmEconMarketShare && kSmmEconMarketShare == 0.15, "0.15 by default");
	check(smmEconMarketShareFrom("0.2", "0.1") == 0.2 && smmEconMarketShareFrom("", "0.1") == 0.1, "smm.econ.marketShare wins over the older name");
	check(smmEconMarketShareFrom("9", "") == 0.25 && smmEconMarketShareFrom("-1", "") == 0.0 && smmEconMarketShareFrom("junk", "") == 0.0, "out-of-range and unreadable shares never add capacity");
	check(smmEconLiquidHorizonDaysFrom("") == 7 && smmEconLiquidHorizonDaysFrom("30") == 30 && smmEconLiquidHorizonDaysFrom("99") == 30 && smmEconLiquidHorizonDaysFrom("-1") == 0,
		"the farming horizon is 7 days by default (#169)");
	check(smmSpendDailyRate($item[none]) == 0.0, "no item has no q");
}

void testListing() {
	check(smmListingTarget(15.0) == 105 && smmListingTarget(0.01) == 1 && smmListingTarget(0.0) == 0 && smmListingTarget(-1.0) == 0, "the shop holds a week of q, at least one copy, or none without a market");
	check(smmListingQuantity(500, 15.0, 0) == 105 && smmListingQuantity(500, 15.0, 100) == 5 && smmListingQuantity(3, 15.0, 0) == 3, "a listing tops the shop up to its target from the surplus");
	check(smmListingQuantity(500, 15.0, 105) == 0 && smmListingQuantity(500, 15.0, 6943) == 0, "a full shop gets nothing more, day after day");
	check(smmListingQuantity(500, 0.0, 0) == 0, "no steady market: nothing is listed");
	check(smmListingQuantity(500, 15.0, -1) == 0 && smmListingQuantity(-4, 15.0, 0) == 0, "unknown shop stock or no surplus: nothing is listed");
}

// The rate read end to end from a Pricegun answer.
void testPricegunRate() {
	item it = $item[seal tooth];
	int today = now_to_int() / 86400000;
	string history;
	for d from 1 to 14 history += (history == "" ? "" : ",") + '{"date":"' + timestamp_to_date((today - d) * 86400000 + 43200000, "yyyy-MM-dd") + 'T00:00:00.000Z","volume":100}';
	string sales = '"sales":[{"unitPrice":{"__decimal__":"1000"}}]';
	smmSpendAverages[it] = 1000.0;
	smmSpendMarketResponses[it] = '{"itemId":2,' + sales + ',"history":[' + history + ']}';
	check(smmSpendDailyRate(it) == 15.0, "fourteen steady days give q = " + smmSpendDailyRate(it));
	smmSpendMarketResponses[it] = '{"itemId":2,' + sales + ',"history":[]}';
	check(smmSpendDailyRate(it) == 0.0, "an answer without history gives none");
	smmSpendMarketResponses[it] = '{"itemId":2,"sales":[],"history":[' + history + ']}';
	check(smmSpendDailyRate(it) == 0.0, "nor does one without sales");
	smmSpendAverages[it] = 0.0;
	check(smmSpendDailyRate(it) == 0.0, "nor does an unknown average");
	remove smmSpendAverages[it]; remove smmSpendMarketResponses[it];
}

// #579, #588: items smmSpend never buys, on every buying path.
void testBuyBlock() {
	check(smmMuseumPauseFrom("", "") == "" && smmMuseumPauseFrom("", "buy") == "buy" && smmMuseumPauseFrom("Buy", "") == "buy", "no setting takes the default; the level ignores case");
	check(smmMuseumPauseFrom("off", "buy") == "" && smmMuseumPauseFrom("off", "") == "", "off lifts a default");
	check(smmSpendBuyBlockFrom("true", 2, false) != "" && smmSpendBuyBlockFrom("bye", 2, false) != "", "an unknown level or a typo still blocks buying");
	check(smmSpendBuyBlockFrom("buy", 2, false) != "" && smmSpendBuyBlockFrom("", 2, true) == "" && smmSpendBuyBlockFrom("", 2, false) == "", "a paused item is blocked; another item sold by an NPC is not");
	// #590: all and top10 stop the Display Case portfolio only, so a buy-map or guarded buy (a key for a chest) still goes through.
	check(smmSpendBuyBlockFrom("all", 2, false) == "" && smmSpendBuyBlockFrom("top10", 2, false) == "", "all and top10 do not block the other buying paths");
	check(smmSpendPausedGapFrom("", 13, 3) == 13 && smmSpendPausedGapFrom("buy", 13, 3) == 13, "no pause leaves the portfolio gap alone (buy is blocked by smmSpendBuyBlock)");
	check(smmSpendPausedGapFrom("all", 13, 3) == 0 && smmSpendPausedGapFrom("all", 3, 3) == 0 && smmSpendPausedGapFrom("bye", 13, 3) == 0, "all: the portfolio buys nothing, not even to the top ten");
	check(smmSpendPausedGapFrom("top10", 3, 3) == 3 && smmSpendPausedGapFrom("top10", 13, 3) == 3, "top10: only the gap to the top ten");
	check(smmSpendPausedGapFrom("top10", 13, 0) == 0 && smmSpendPausedGapFrom("top10", 2, 5) == 2, "top10: nothing toward first place once the top ten is covered");
	check(!smmSpendPortfolioCandidate(0, smmSpendBuyableGap(smmSpendPausedGapFrom("all", 13, 3), smmSpendBuyBlockFrom("all", 2, false)), true), "a fully paused item with an open gap is no purchase candidate");
	check(smmSpendBuyBlockFrom("", kSmmSpendPickaxe, true) != "" && smmSpendBuyBlockFrom("", kSmmSpendPickaxe, false) == "", "the pickaxe is blocked only while Uncle P sells it");
	check(smmSpendBuyBlockFrom("buy", kSmmSpendPickaxe, false) != "", "and its own pause still counts after that");
	check(smmSpendBuyableGap(45648, "Museum pause buy") == 0 && smmSpendBuyableGap(7, "") == 7, "a blocked item has no gap to buy");
	check(!smmSpendPortfolioCandidate(0, smmSpendBuyableGap(45648, "Museum pause buy"), true) && smmSpendPortfolioCandidate(3, 0, true), "so the portfolio quotes it only to list a surplus");

	item kit = kSmmMuseumApronKit.to_item();
	check(kit.name == "Black and White Apron Meal Kit", "the default names the Apron meal kit, got " + kit);
	check(kSmmSpendPickaxe.to_item().name == "Crimbonium pickaxe", "the pickaxe rule names the Crimbonium pickaxe, got " + kSmmSpendPickaxe.to_item());
	item tooth = $item[seal tooth];
	smmMuseumTestMode = true; // the pauses come from smmMuseumTestPause
	smmSpendTestMode = true;
	smmSpendTestDryRun = false;
	smmSpendTestDirectBuyCalls = 0;
	smmSpendAverages[kit] = 146.0;
	smmSpendAverages[tooth] = 1000.0;
	try {
		check(smmSpendBuyBlock(kit) != "", "the kits are blocked with no setting");
		check(smmSpendGuardedBuy(1, kit, 146, "block fixture") == 0 && smmSpendTestDirectBuyCalls == 0, "the guarded buy refuses a blocked item");
		check(smmSpendGuardedBuy(1, tooth, 1000, "block fixture") == 1 && smmSpendTestDirectBuyCalls == 1, "and still buys another");
		smmMuseumTestPause[tooth.to_int()] = "buy";
		check(smmSpendBuyBlock(tooth) != "" && smmSpendGuardedBuy(1, tooth, 1000, "block fixture") == 0 && smmSpendTestDirectBuyCalls == 1, "until that one is paused");
		smmMuseumTestPause[kSmmMuseumApronKit] = "off";
		check(smmSpendBuyBlock(kit) == "", "off lets smmSpend buy the kits");
		// #609: the workshed plan's goods, with no setting.
		item polka = $item[Polka Pop];
		item gin = $item[bottle of gin];
		smmSpendAverages[polka] = 1600.0;
		check(smmSpendBuyBlock(polka) != "" && smmSpendGuardedBuy(1, polka, 1600, "block fixture") == 0 && smmSpendTestDirectBuyCalls == 1, "Polka Pop is never bought back");
		check(smmSpendBuyableGap(smmSpendPausedGap(polka, 5000, 800), smmSpendBuyBlock(polka)) == 0, "nor by the portfolio, not even to the top ten");
		check(smmSpendBuyableGap(smmSpendPausedGap(gin, 1300000, 0), smmSpendBuyBlock(gin)) == 0, "gin with the top ten covered: nothing toward first place");
		check(smmSpendBuyableGap(smmSpendPausedGap(gin, 1300000, 5), smmSpendBuyBlock(gin)) == 5, "gin that lost the top ten: only the gap back to it");
		smmMuseumTestPause[polka.to_int()] = "off";
		check(smmSpendBuyBlock(polka) == "" && smmSpendPausedGap(polka, 5000, 800) == 5000, "off lets smmSpend buy Polka Pop");
		// #590: a fully paused item is still bought by a guarded buy, but never by the portfolio, and never listed by it.
		smmMuseumTestPause[tooth.to_int()] = "all";
		check(smmSpendBuyBlock(tooth) == "" && smmSpendGuardedBuy(1, tooth, 1000, "block fixture") == 1 && smmSpendTestDirectBuyCalls == 2, "all: the guarded buy still buys");
		check(smmSpendPausedGap(tooth, 13, 3) == 0, "all: the portfolio gap is gone");
		SmmMuseumGoal toothGoal; toothGoal.known = true; toothGoal.first = 20; toothGoal.first_minimum = 15; toothGoal.tenth = 5;
		smmMuseumTestDisplay[tooth] = 2;
		check(smmSpendListBlocked(tooth, toothGoal), "all: the portfolio lists no surplus");
		smmMuseumTestPause[tooth.to_int()] = "top10";
		check(!smmSpendListBlocked(tooth, toothGoal) && smmSpendPausedGap(tooth, 13, 3) == 3, "top10 below the top ten: listing allowed, the top-ten gap bought");
		smmMuseumTestDisplay[tooth] = 5;
		check(smmSpendListBlocked(tooth, toothGoal) && smmSpendPausedGap(tooth, 13, 0) == 0, "top10 at the top ten: no listing, no purchase toward first place");
		smmMuseumTestPause[tooth.to_int()] = "buy";
		check(!smmSpendListBlocked(tooth, toothGoal), "buy: a surplus can still be listed");
	} finally {
		clear(smmMuseumTestPause);
		clear(smmMuseumTestDisplay);
		smmMuseumTestMode = false;
		smmSpendTestMode = false;
		remove smmSpendAverages[kit];
		remove smmSpendAverages[$item[Polka Pop]];
		remove smmSpendAverages[tooth];
	}

	// Every function that can send a purchase asks first.
	string src = file_to_buffer("scripts/smmSpend.ash").to_string();
	foreach i, sig in split_string("SmmSpendReceipt smmSpendBuyMallReceipt(|SmmSpendReceipt smmSpendBuyNPCReceipt(|int smmSpendBuy(|int smmSpendGuardedBuy(|void smmSpendPositiveReturn(|boolean smmSpendNPCResale(|SmmSpendWant smmSpendWanted(", "\\|") {
		int at = src.index_of("\n" + sig);
		check(at >= 0 && src.substring(at, src.index_of("\n}", at)).contains_text("smmSpendBuyBlock("), sig + ") asks smmSpendBuyBlock");
	}
	// #590: every portfolio gap and surplus passes the Museum pause.
	int pAt = src.index_of("\nvoid smmSpendPortfolio(");
	string portfolio = src.substring(pAt, src.index_of("\n}", pAt));
	check(portfolio.contains_text("smmSpendWanted(") && !portfolio.contains_text("smmSpendCrimboSellBlocked("), "the portfolio asks the pause for its gaps and listings");
	check(!portfolio.contains_text("smmMuseumMissing(") && !portfolio.contains_text("smmSpendTenGap("), "every portfolio gap comes from smmSpendWanted");
	foreach i, sig in split_string("SmmSpendWant smmSpendWantFrom(|SmmSpendWant smmSpendWanted(", "\\|") {
		int at = src.index_of("\n" + sig);
		check(at >= 0 && src.substring(at, src.index_of("\n}", at)).contains_text(i == 0 ? "smmSpendPausedGapFrom(" : "smmSpendBuyBlock("), sig + ") asks the pause and the block");
	}
	int buys;
	foreach i, line in split_string(src, "\\r?\\n") {
		int comment = line.index_of("//");
		string code = comment >= 0 ? line.substring(0, comment) : line;
		if (create_matcher("(^|[^A-Za-z_])buy(_using_storage)?\\(", code).find()) buys += 1;
	}
	check(buys == 3, "a new native buy() in smmSpend.ash needs the block too, found " + buys);
	check(file_to_buffer("scripts/smmSpend.ash").to_string().contains_text("int smmSpendClosingBuy(")
		&& file_to_buffer("scripts/smmSpend.ash").to_string().contains_text("string block = smmSpendBuyBlock(it);"),
		"smmSpendClosingBuy enforces smmSpendBuyBlock(it)");
}

boolean depositFixture(string operation, int quantity, item it) {
	if (operation != "deposit" || quantity > dcTestStock.inventory) return false;
	dcTestStock.inventory -= quantity; dcTestStock.displayed += quantity;
	return true;
}

// #599: the steady c*, and what the portfolio does with keep-or-sell items.
void testKeepOrSell() {
	// The median of the last seven buying days, once there are five.
	string days;
	int [int] prices = { 1: 87000, 2: 4000, 3: 5700000, 4: 30000 };
	foreach day, price in prices days = smmSpendPriceDaysAdd(days, 20270100 + day, price);
	check(smmSpendSteadyPrice(days) == 0, "four buying days give no steady c*");
	days = smmSpendPriceDaysAdd(days, 20270105, 90000);
	check(smmSpendSteadyPrice(days) == 87000, "five give the median, not the average: " + smmSpendSteadyPrice(days));
	check(smmSpendSteadyPrice(smmSpendPriceDaysAdd(days, 20270105, 50)) == 87000 && smmSpendPriceDaysAdd(days, 20270105, 50) == days, "a cheaper gap later the same day changes nothing");
	check(smmSpendSteadyPrice(smmSpendPriceDaysAdd(days, 20270106, 9000000)) == 88500, "one dear day moves it to the next value only");
	string more = days;
	foreach n in $ints[6, 7, 8, 9] more = smmSpendPriceDaysAdd(more, 20270100 + n, 2800000);
	check(count(smmSpendPriceDays(more)) == 7 && !more.contains_text("20270102") && smmSpendSteadyPrice(more) == 2800000, "only the last seven days count, and it can rise: " + more);
	check(smmSpendSteadyPrice("20270101:x,junk,20270102:5") == 0 && smmSpendPriceDaysAdd("junk", 20270101, 0) == "", "damaged records are dropped");

	// Gaps. An unpaused item buys as today, however dear (cost is no input).
	SmmSpendWant w = smmSpendWantFrom("", 5, 200, 20, 15, 195, false);
	check(w.gap == 15 && w.toTen && !w.sellStep, "outside the test: the gap to the top ten, as today");
	w = smmSpendWantFrom("", 25, 200, 20, 0, 175, false);
	check(w.gap == 175 && !w.toTen, "then the gap to first place");
	w = smmSpendWantFrom(kSmmPauseKeepTen, 5, 200, 20, 9, 9, false);
	check(w.gap == 9 && w.toTen && !w.sellStep, "a kept top ten is bought like any other gap");
	w = smmSpendWantFrom(kSmmPauseKeepTen, 5, 200, 20, 0, 0, true);
	check(w.gap == 0, "and not when owned copies cover it");
	w = smmSpendWantFrom(kSmmPauseSell, 5, 200, 20, 15, 0, false);
	check(w.gap == 0 && w.sellStep, "a sell item with loose, listed or lately sold copies is not bought");
	w = smmSpendWantFrom(kSmmPauseSell, 5, 200, 20, 15, 0, true);
	check(w.gap == 15 && w.toTen && w.sellStep, "without any, the whole gap may be bought");
	w = smmSpendWantFrom(kSmmPauseSell, 25, 200, 20, 0, 0, true);
	check(w.gap == 175 && !w.toTen, "to first place too");
	w = smmSpendWantFrom("top10", 25, 200, 20, 0, 175, true);
	check(w.gap == 0, "a top10 pause still buys nothing past the top ten");
	check(smmSpendBoughtDepositFrom(15, 20, 5) == 15 && smmSpendBoughtDepositFrom(6, 20, 5) == 6 && smmSpendBoughtDepositFrom(40, 20, 5) == 15, "exactly the bought copies go in, up to the milestone");
	// The purchase is deposited in the same pass, copy for copy.
	item stooper = $item[Stooper];
	dcTransferTestMode = true; dcTestTransferAction = "depositFixture";
	dcTestStock = new DCOwnedStock(17, 0, 0, 5, true, true);
	check(smmSpendDepositBought(stooper, 15, 20) == 15 && dcTestStock.displayed == 20 && dcTestStock.inventory == 2, "the bought gap is in the case, copy for copy: " + dcTestStock.displayed);
	dcTransferTestMode = false; dcTestTransferAction = "";

	// Offers: the whole gap or nothing.
	SmmSpendQuote q = quoteOf(stooper, 5, 1000, 900);
	q.wholeOnly = true;
	SmmPortfolioOffer offer = smmSpendGapOffer(q, saleOf(3, 700), 0.2, true, 0);
	check(offer.whole && offer.quantity == 5 && offer.limit == 1000, "three of five on sale: the whole gap at the average");
	offer = smmSpendGapOffer(q, saleOf(5, 700), 0.2, true, 0);
	check(offer.whole && offer.quantity == 5 && offer.limit == 700 && offer.discount > 0.2, "all five on sale: the whole gap at the sale price");
	check(count(smmPortfolioPlan(SmmPortfolioOffer [int] { 0: offer }, 3499)) == 0 && count(smmPortfolioPlan(SmmPortfolioOffer [int] { 0: offer }, 3500)) == 1, "and no part of it when the budget is short");
	q.wholeOnly = false;
	offer = smmSpendGapOffer(q, saleOf(3, 700), 0.2, true, 0);
	check(!offer.whole && offer.quantity == 3, "other items still take the copies on sale");

	// Listings: a sell item is listed whatever its market keeps back.
	check(smmSpendByHandFrom(5, 0.0, false) != "" && smmSpendByHandFrom(181, 1.0, false) != "" && smmSpendByHandFrom(180, 1.0, false) == "" && smmSpendByHandFrom(0, 0.0, true) == "" && smmSpendByHandFrom(1, 5.0, true) != "",
		"the report names items that will not sell by themselves");
	check(smmSpendReportedFrom("") && smmSpendReportedFrom(kSmmPauseSell) && smmSpendReportedFrom(kSmmPauseKeepTen) && !smmSpendReportedFrom("all") && !smmSpendReportedFrom("top10")
		&& !smmSpendReportedFrom(kSmmPauseShop) && !smmSpendReportedFrom(kSmmPauseInUse), "a kept first place is reported too; an explicit pause, a shop place and fertilizer in use are not");
	check(smmSpendSoldElsewhereFrom(9812, false) && smmSpendSoldElsewhereFrom(10488, true) && !smmSpendSoldElsewhereFrom(10488, false) && !smmSpendSoldElsewhereFrom(9808, true), "a Mu is sold by hand, a colossal by the garden");
	check(smmSpendKeepToFrom(kSmmPauseKeepTen) == "ten" && smmSpendKeepToFrom(kSmmPauseSell) == "none" && smmSpendKeepToFrom("") == "" && smmSpendKeepToFrom("all") == "", "what KoLUtils' guards are told");
	// Our own sales, from the store log.
	string [int] log = { 0: "1: 01/09/27 10:00:00 someone bought 2 (Stooper) for 1,200,000 Meat.", 1: "2: 12/20/26 10:00:00 someone bought 1 (cornucopia) for 9,000 Meat.", 2: "junk" };
	boolean [item] sold = smmSpendSoldFrom(log, 270101);
	check((sold contains stooper) && count(sold) == 1, "a sale in the window counts, an older one does not");

	// End to end on fixed counts: surplus and blocks.
	smmMuseumTestMode = true;
	try {
		SmmMuseumGoal goal; goal.known = true; goal.first = 200; goal.first_minimum = 190; goal.tenth = 20; goal.keep = 200;
		smmMuseumGoals[stooper] = goal; smmMuseumKeeps[stooper] = 0;
		smmMuseumTestDisplay[stooper] = 0; smmMuseumTestHeld[stooper] = 8;
		smmMuseumTestSettings["smm.IR.keepOrSell"] = "true";
		check(smmSpendTested(stooper) && !smmSpendListBlocked(stooper, goal), "a sell item may be listed");
		check(smmSpendBuyMapKeep($item[cornucopia]) == 0, "the buy map's 100 cornucopias no longer hold listings back");
		smmMuseumTestSettings["smm.IR.museumSpend.9761"] = "true";
		check(smmSpendListBlocked(to_item(9761), goal) && smmSpendBuyBlock(to_item(9761)) != "" && smmSpendWanted(to_item(9761), goal).gap == 0, "fertilizer in use is neither listed nor bought");

		// #688: a kept first place leaves no pause, and still no buy-map stock.
		item corn = to_item(9183);
		item fertilizer = to_item(9761);
		item gibson = $item[hacked gibson];
		smmMuseumKeeps[corn] = 0;
		check(!smmSpendKeepSellControlled(fertilizer), "fertilizer in use is not the test's");
		remove smmMuseumTestSettings["smm.IR.museumSpend.9761"];
		check(smmSpendTested(corn) && smmSpendKeepSellControlled(corn) && smmSpendKeepSellControlled(stooper), "both tested levels are the test's");
		smmMuseumTestSettings["smm.IR.keepSell.9183.first"] = "keep:0:20270101:keep";
		check(smmMuseumPause(corn) == "" && !smmSpendTested(corn) && smmSpendKeepSellControlled(corn), "a kept first place leaves no pause but stays the test's");
		check(smmSpendBuyMapKeep(corn) == 0 && smmSpendSaleKeep(corn) == 0, "and the buy map stocks no cornucopia: " + smmSpendBuyMapKeep(corn) + ", " + smmSpendSaleKeep(corn));
		check(smmPortfolioSurplus(20, smmSpendSaleKeep(corn), 0, 50, smmSpendSaleStockFrom(20, 0, smmSpendSaleKeep(corn)), 50, true) == 20, "every copy past first place may be listed");
		smmMuseumTestSettings["smm.IR.keepSell.9761.ten"] = "keep:0:20270101:keep";
		smmMuseumTestSettings["smm.IR.keepSell.9761.first"] = "keep:0:20270101:keep";
		check(smmMuseumPause(fertilizer) == "" && smmSpendKeepSellControlled(fertilizer) && smmSpendBuyMapKeep(fertilizer) == 0, "fertilizer not in use: the same");
		smmMuseumTestSettings["smm.IR.museumSpend.9761"] = "true";
		check(!smmSpendKeepSellControlled(fertilizer) && smmSpendBuyBlock(fertilizer) != "" && smmSpendListBlocked(fertilizer, goal), "in use it is still blocked, whatever the answers");
		foreach level in $strings[all, top10, buy, bye] {
			smmMuseumTestPause[9183] = level;
			check(!smmSpendKeepSellControlled(corn) && smmSpendBuyMapKeep(corn) == 100, "an explicit pause keeps the buy map's number: " + level);
		}
		remove smmMuseumTestPause[9183];
		check(!smmSpendKeepSellControlled(to_item(9162)) && !smmSpendKeepSellControlled(to_item(10487)), "a shop place and a held item are not the test's");
		check(!smmSpendKeepSellControlled(gibson) && smmSpendBuyMapKeep(gibson) == 100, "an item outside the table is stocked as before");
		smmMuseumTestSettings["smm.IR.keepOrSell"] = "false";
		check(!smmSpendKeepSellControlled(corn) && smmSpendBuyMapKeep(corn) == 100, "switched off, cornucopias are stocked as before");
	} finally {
		clear(smmMuseumTestSettings); clear(smmMuseumTestDisplay); clear(smmMuseumTestHeld); clear(smmMuseumTestPause);
		remove smmMuseumGoals[stooper]; remove smmMuseumKeeps[stooper]; remove smmMuseumKeeps[to_item(9183)];
		smmMuseumTestMode = false;
	}
}

// #703: concurrent-sale-safe spend accounting in smmSpendBuy & smmSpendPortfolio.
void testConcurrentSaleSpend() {
	// Normal purchase without concurrent sale: observed == bought * limit
	SmmSpendBuyCharge c = smmSpendBuyChargeFrom(1, 1000, 1000, 1000);
	check(c.charged == 1000 && c.logAdjustmentDelta == 0 && !c.estimated, "exact match books observed with no estimate");

	// 1000/900/600 concurrent sale with confirmed session log between markers
	string log = " > smmDaily spend BEGIN b123\nbuy 1 seal tooth for 1,000 each from shop #42 on 20261226\n > smmDaily spend END b123\n";
	int logged = smmSpendBuyLoggedBetween(log, "b123", $item[seal tooth]);
	check(logged == 1000, "session log between spend markers parses exact 1000 cost, got " + logged);
	c = smmSpendBuyChargeFrom(1, 1000, 100, logged);
	check(c.charged == 1000 && c.logAdjustmentDelta == 0 && !c.estimated, "confirmed log on concurrent sale books 1000 with zero logAdjustmentDelta");
	SmmDPurchaseBooking booked = smmDBookPurchaseLog(log, smmSpendLoggedSpentFrom(c.charged, c.logAdjustmentDelta), 0, 0, 0, false, "");
	check(booked.operating == 0 && booked.total == 1000 && c.charged + booked.operating == 1000,
		"confirmed concurrent sale through smmDBookPurchaseLog leaves operating==0 and total charge==1000");

	// Partial fill with concurrent sale (2 bought at 750 each, observed 300, logged 1500)
	string pLog = " > smmDaily spend BEGIN b124\nbuy 2 seal teeth for 750 each from shop #42 on 20261226\n > smmDaily spend END b124\n";
	int pLogged = smmSpendBuyLoggedBetween(pLog, "b124", $item[seal tooth]);
	check(pLogged == 1500, "plural item name in session log parses exact 1500 cost, got " + pLogged);
	c = smmSpendBuyChargeFrom(2, 1000, 300, pLogged);
	check(c.charged == 1500 && c.logAdjustmentDelta == 0 && !c.estimated, "partial fill with concurrent sale books logged 1500");
	booked = smmDBookPurchaseLog(pLog, smmSpendLoggedSpentFrom(c.charged, c.logAdjustmentDelta), 0, 0, 0, false, "");
	check(booked.operating == 0 && booked.total == 1500, "partial fill through smmDBookPurchaseLog leaves operating==0");

	// Delayed/unavailable log (logged <= 0): fallback upper bound, logAdjustment unchanged (+0), estimated=true
	c = smmSpendBuyChargeFrom(1, 1000, 100, 0);
	check(c.charged == 1000 && c.logAdjustmentDelta == 0 && c.estimated, "delayed log books upper bound 1000, leaves logAdjustment unchanged (+0), flags estimated=true");
	// When the delayed log line arrives later, operating stays 0 (never double-booked!)
	booked = smmDBookPurchaseLog(log, smmSpendLoggedSpentFrom(c.charged, c.logAdjustmentDelta), 0, 0, 0, false, "");
	check(booked.operating == 0 && c.charged + booked.operating == 1000, "delayed log arriving later never double-books into operating");

	// smmSpendPortfolio skips smmSpendPlacePrice when smmSpendLastBuyEstimated is true
	string src = file_to_buffer("scripts/smmSpend.ash").to_string();
	int pAt = src.index_of("\nvoid smmSpendPortfolio(");
	string portfolio = src.substring(pAt, src.index_of("\n}", pAt));
	check(portfolio.contains_text("smmSpendLastBuyEstimated ? 0 : smmSpendPlacePrice("), "portfolio skips recording c* when spend was estimated");
}

// K5-B1 (PR 4b): pending gem-pickaxe craft blocks portfolio buying of both pending gem and pickaxe.
void testPendingGemBuyBlock() {
	check(smmSpendBuyBlockFrom("", 12420, false, true) != "", "smmSpendBuyBlockFrom returns block reason when pendingBlocked is true");
	check(smmSpendBuyBlockFrom("", 12420, false, false) == "", "smmSpendBuyBlockFrom allows unblocked item");
	item ame = "Hell amethyst".to_item();
	item eme = "Hell emerald".to_item();
	if (ame != $item[none] && ame.name == "Hell amethyst") {
		string savedPending = get_property(kSmmPXGemPendingKey);
		smmMuseumTestMode = true;
		try {
			SmmMuseumGoal goal; goal.known = true; goal.first = 50; goal.first_minimum = 40; goal.tenth = 10; goal.keep = 50;
			smmMuseumGoals[ame] = goal; smmMuseumKeeps[ame] = 0;
			smmMuseumTestDisplay[ame] = 0; smmMuseumTestHeld[ame] = 1000;
			string pend = smmPXGemPendingFormat("20261228:1:1", 1798, "Hell amethyst", "amethyst", 660000, 0, 1000, 500000, "", 0, 0, "");
			set_property(kSmmPXGemPendingKey, pend);
			smmMuseumTestSettings[kSmmPXGemPendingKey] = pend;
			check(smmMuseumStock(ame) == 0, "pending gem full inventory floor sets smmMuseumStock to 0");
			check(smmSpendBuyBlock(ame) != "", "smmSpendBuyBlock blocks pending Hell amethyst");
			check(smmSpendWanted(ame, goal).gap == 0, "pending gem + case short of target => gap 0, no portfolio buys");
			if (eme != $item[none] && eme.name == "Hell emerald") {
				smmMuseumGoals[eme] = goal; smmMuseumKeeps[eme] = 0;
				smmMuseumTestDisplay[eme] = 0; smmMuseumTestHeld[eme] = 0;
				check(smmSpendBuyBlock(eme) == "" && smmSpendWanted(eme, goal).gap == 10, "unrelated Hell emerald remains buyable (gap to top-10 == 10)");
				remove smmMuseumGoals[eme]; remove smmMuseumKeeps[eme];
			}
		} finally {
			set_property(kSmmPXGemPendingKey, savedPending);
			clear(smmMuseumTestSettings); clear(smmMuseumTestDisplay); clear(smmMuseumTestHeld);
			remove smmMuseumGoals[ame]; remove smmMuseumKeeps[ame];
			smmMuseumTestMode = false;
		}
	}
}

void testCraftPlan() {
    item ing=$item[seal tooth];
    SmmPortfolioCraftState ctx;
    ctx.dailyCraftCashLeft=250000; ctx.ingredientCap=200000;
    ctx.minDiscount=0.2; ctx.poolLeft["mix"]=3; ctx.poolLeft["general"]=13;
    ctx.ownedSpare[ing]=1; ctx.proceeds[ing]=800;
    SmmPortfolioOffer a;
    a.it=$item[gimlet]; a.craft=true; a.missing=1; a.yieldQty=1;
    a.recipe[ing]=1; a.toTen=true; a.average=1000.0; a.absent=true; a.poolKey="mix";
    SmmPortfolioOffer [int] offers;
    offers[0]=a;
    SmmPortfolioOffer [int] plan=smmPortfolioPlan(offers,0,ctx);
    check(count(plan)==1 && plan[0].tier==1 && plan[0].discount>=0.2 && plan[0].economicCost==800,"800/1000 exact 20%, zero cash");
    check(ctx.ownedSpare[ing]==1 && ctx.poolLeft["mix"]==3,"planner does not mutate caller");
    ctx.minDiscount=0.30; ctx.proceeds[ing]=750;
    check(count(smmPortfolioPlan(offers,0,ctx))==0,"75% fails 30% discount");
    ctx.rankPass=true;
    check(smmPortfolioPlan(offers,0,ctx)[0].tier==3,"rank pass never promotes a subthreshold sale");
    ctx.minDiscount=0.2;
    foreach cost in $ints[650,750,850,1010] {
        ctx.proceeds[ing]=cost;
        plan=smmPortfolioPlan(offers,0,ctx);
        check(cost>1000 ? count(plan)==0 : plan[0].tier==(cost<=800 ? 1 : 3),"rank and discount bounds "+cost);
    }
    ctx.proceeds[ing]=500;
    a.absent=false;
    check(count(smmPortfolioPlan(offers,0,ctx))==0,"unknown competing supply refused");
    a.buyPrice=400;
    check(count(smmPortfolioPlan(offers,0,ctx))==0,"cheaper buy wins");
    a.buyPrice=1000;
    SmmPortfolioOffer sale;
    sale.it=ing; sale.sell=true; sale.limit=500; sale.quantity=1;
    offers[1]=sale;
    plan=smmPortfolioPlan(offers,0,ctx);
    check(count(plan)==1 && plan[0].sell,"tier zero listing consumes the only spare");
    remove offers[1];
    a.untradeable=true; ctx.untradeableCashLeft=1;
    check(count(smmPortfolioPlan(offers,0,ctx))==0,"untradeable needs utility");
    a.utility=2000;
    check(smmPortfolioPlan(offers,0,ctx)[0].tier==3,"utility cannot enter sale tiers");
    a.untradeable=false;
    a.missing=6; a.wholeOnly=true;
    ctx.ceiling[ing]=200000;
    ctx.depth[0]=new SmmPortfolioDepth(ing,17,500,5);
    ctx.storeLeft[ing,17]=5;
    check(count(smmPortfolioPlan(offers,1500,ctx))==0,"one spare plus three buys cannot fill six");
    a.wholeOnly=false;
    plan=smmPortfolioPlan(offers,1500,ctx);
    check(plan[0].quantity==4 && !plan[0].whole && plan[0].cashCost==1500,"priced prefix excludes missing depth");
    check(smmPortfolioPlan(offers,2500,ctx)[0].whole,"one plus five completes the whole gap");
    a.missing=2; a.wholeOnly=true; ctx.proceeds[ing]=1100;
    check(count(smmPortfolioPlan(offers,500,ctx))==0,"expensive first prefix cannot borrow value from a later cheap input");
    a.wholeOnly=false; ctx.proceeds[ing]=500;
    a.missing=1; ctx.ownedSpare[ing]=0;
    SmmPortfolioOffer b;
    b.it=$item[seal-clubbing club]; b.craft=true; b.missing=1; b.yieldQty=1;
    b.recipe[ing]=1; b.average=1000; b.absent=true; b.poolKey="mix";
    offers[1]=b;
    ctx.depth[0].stock=1;
    ctx.depth[1]=new SmmPortfolioDepth(ing,18,1100,10);
    ctx.storeLeft[ing,18]=10;
    check(count(smmPortfolioPlan(offers,5000,ctx))==1,"cheap listing cannot be reused");
    ctx.depth[0].stock=5; ctx.storeLeft[ing,17]=1;
    check(count(smmPortfolioPlan(offers,5000,ctx))==1,"shared store limit");
    ctx.depth[0].stock=1; ctx.depth[0].price=700;
    ctx.depth[1].price=1100; a.missing=2;
    b.recipe[ing]=1; b.average=900;
    plan=smmPortfolioPlan(offers,1800,ctx);
    check(count(plan)>0 && plan[0].it==a.it && plan[0].tier==1 && !plan[0].whole && plan[0].quantity==1,"a 700 sale prefix outranks the 900 average whole rank fill");
    a.missing=1; ctx.depth[0].stock=5;
    remove ctx.depth[1]; ctx.storeLeft[ing,17]=5; ctx.depth[0].price=150000;
    a.average=200000; b.average=200000; a.buyPrice=200000;
    check(count(smmPortfolioPlan(offers,400000,ctx))==1,"separate 250k cash ceiling");
    ctx.dailyCraftCashLeft=100000; ctx.depth[0].price=50000;
    check(count(smmPortfolioPlan(offers,100000,ctx))==2,"two 50k batches charge cash once each");
    a.missing=17; remove offers[1]; ctx.ownedSpare[ing]=17;
    check(smmPortfolioPlan(offers,0,ctx)[0].quantity==16,"three mixing plus thirteen general");
    check(smmPortfolioCraftCount(1,3)==1 && smmPortfolioCraftCount(3,3)==1 && smmPortfolioCraftCount(7,3)==3,"integer ceiling");
}

void main() {
    testCraftPlan();
	testKeepOrSell();
	testBuyBlock();
	testPendingGemBuyBlock();
	testQueues();
	testCeilings();
	testSaleChecks();
	testOffers();
	testRate();
	testListing();
	testPricegunRate();
	testConcurrentSaleSpend();
	if (failures == 0) print("PASS smmSpendPortfolioTest: " + checks + " checks");
	else print("FAILED smmSpendPortfolioTest: " + failures + " of " + checks);
}
