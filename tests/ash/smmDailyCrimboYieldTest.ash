// Plan v5 (#469, #471), the remaining pieces: the vein mean kept with and
// without a tool (Definitions), the Giant Vein looter-rank comparison (2.1)
// and the closeted chisel's sale through crimbo.store (2.3). Each acting path
// is behind a setting that ships off; the reports run either way.
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

SmmDCLTurn vein(string items, string tool) {
	SmmDCLTurn t;
	t.kind = "vein"; t.poiType = "vein"; t.items = items; t.tool = tool; t.outcome = "collected";
	return t;
}
SmmDCLTurn giantTake(int gems, float distance, string age) {
	SmmDCLTurn t;
	t.kind = "pile"; t.poiType = "giant"; t.items = "Hell diamond:" + gems; t.distance = distance; t.seenAge = age; t.outcome = "collected";
	return t;
}

void main() {
	smmDTestMode = true;
	clear(smmDTestProps);
	smmDCPLoaded = true;
	clear(smmDCPList);

	check(!smmDSettingBool("crimboVeinMeanYield") && !smmDSettingBool("crimboGiantRankOrder") && !smmDSettingBool("crimboChiselSell"),
		"the three acting paths ship off (plan 5.4: report-only first)");

	// --- vein yield, with and without a tool
	check(smmDCLGemsInItemsFrom("Hell diamond:4,Hell ruby:1,lump of coal:3") == 5 && smmDCLGemsInItemsFrom("") == 0 && smmDCLGemsInItemsFrom("Hell diamond:x") == 0,
		"a row's gems are the Hell gems in its items, nothing else");
	SmmDCLTurn [string] log;
	log["20261223:1:7|1|1,1"] = vein("Hell diamond:4", "");
	log["20261223:1:7|2|2,2"] = vein("Hell diamond:3", "");
	log["20261224:1:7|3|3,3"] = vein("Hell diamond:5", "Mer-kin digpick");
	log["20261224:1:7|4|4,4"] = giantTake(800, 10.0, "0");
	SmmDCLVeinMean with = smmDCLVeinMeanFrom(log, true);
	SmmDCLVeinMean without = smmDCLVeinMeanFrom(log, false);
	check(with.n == 1 && with.mean == 5.0 && without.n == 2 && without.mean == 3.5, "the mean is kept apart for veins mined with a tool and without; other rows are not veins");
	check(smmDCLVeinYieldGemsFrom(false, without) == 4.0 && smmDCLVeinYieldGemsFrom(true, without) == 4.0, "off, or under 30 veins: 4 gems");
	SmmDCLVeinMean many = new SmmDCLVeinMean(30, 4.4);
	check(smmDCLVeinYieldGemsFrom(true, many) == 4.4 && smmDCLVeinYieldGemsFrom(false, many) == 4.0, "on, from 30 veins: the mean");
	string vl = smmDCLVeinMeanLineFrom(with, without, false, false);
	check(vl.contains_text("with a tool 5.0 gems over 1") && vl.contains_text("without 3.5 gems over 2") && vl.contains_text("valued at 4.0 gems") && vl.contains_text("crimboVeinMeanYield off"),
		"the report line gives both means and what the floor uses (got " + vl + ")");
	check(smmDCLVeinYieldGemsNow() == 4.0, "crimboVeinMeanYield off: veins are valued at 4 gems");
	clear(smmDCLLog);
	for n from 1 to 29 smmDCLLog["20261224:1:7|" + n + "|" + n + ",0"] = vein(n % 2 == 0 ? "Hell diamond:5" : "Hell diamond:4", "");
	smmDCLLogRead = true;
	smmDTestProps["smm.daily.crimboVeinMeanYield"] = "true";
	float batchYield = smmDCLVeinYieldGemsNow();
	string [int] batch = { 0: "1,1", 1: "1,2" };
	string [int] elements = { 0: "physical", 1: "physical" };
	float [string] batchAsk = { "physical": 1800.0 };
	float [string] batchValues;
	smmDCLVeinsByValueFrom(batch, elements, batchAsk, 4000.0, batchValues, batchYield);
	smmDCLLog["20261224:1:7|30|30,0"] = vein("Hell diamond:5", "");
	check(batchYield == 4.0 && batchValues["1,2"] / batchYield == 1800.0 && smmDCLVeinYieldGemsNow() == 4.5,
		"sample 30 changes only the next batch, preserving the prior quote");
	// #766: a fresher ask moves a vein's price, not the batch's yield, and never the floor
	float [string] staleValues; float [string] freshValues;
	float [string] staleAsk = { "physical": 1110.0 }; float [string] freshAsk = { "physical": 1289.0 }; float [string] collapsed = { "physical": 640.0 };
	string [int] staleRank = smmDCLVeinsByValueFrom(batch, elements, staleAsk, 4500.0, staleValues, batchYield);
	string [int] freshRank = smmDCLVeinsByValueFrom(batch, elements, freshAsk, 4500.0, freshValues, batchYield);
	check(count(staleRank) == 0 && staleValues["1,1"] == 4440.0 && count(freshRank) == 2 && freshValues["1,1"] == 5156.0
		&& freshValues["1,1"] / 1289.0 == staleValues["1,1"] / 1110.0, "1,110 -> 1,289 revalues the veins at the same 4 gems a vein");
	check(count(smmDCLVeinsByValueFrom(batch, elements, collapsed, 4500.0, freshValues, batchYield)) == 0 && freshValues["1,1"] == 2560.0, "after a price collapse the same veins fall under the floor and stay unmined");
	check(smmDCLVeinYieldGemsNow() == 4.5, "on, 30 veins without a tool (none owned offline): 4.5 gems");
	string [int] veins = { 0: "1,1" };
	string [int] elems = { 0: "physical" };
	float [string] ask = { "physical": 1000.0 };
	float [string] vals;
	smmDCLVeinsByValueFrom(veins, elems, ask, 4000.0, vals);
	check(vals["1,1"] == 4500.0, "the vein floor values a vein at the mean when the setting is on");
	remove smmDTestProps["smm.daily.crimboVeinMeanYield"];
	smmDCLVeinsByValueFrom(veins, elems, ask, 4000.0, vals);
	check(vals["1,1"] == 4000.0, "and at 4 gems when it is off");

	// --- Giant Vein looter rank
	check(smmDCLLooterRankFrom(1000) == 1 && smmDCLLooterRankFrom(100) == 10 && smmDCLLooterRankFrom(700) == 4 && smmDCLLooterRankFrom(650) == 0 && smmDCLLooterRankFrom(1100) == 0,
		"a take's rank: 1,000 gems first, 100 tenth; anything else unknown");
	SmmDCLGiantTake [int] takes = smmDCLGiantTakesFrom(log);
	check(count(takes) == 1 && takes[0].rank == 3 && takes[0].age == 0 && takes[0].distance == 10.0, "Giant Vein takes are read from the turns file with their first-seen age");
	SmmDCLGiantRankCmp c = smmDCLGiantRankCmpFrom(takes);
	check(c.n == 1 && c.favour == "" && smmDCLGiantStampOrderFrom(true, c), "under three takes with an age: no comparison, newest first stays");
	SmmDCLTurn [string] byDist;
	byDist["a"] = giantTake(1000, 900.0, "2");
	byDist["b"] = giantTake(800, 500.0, "0");
	byDist["c"] = giantTake(600, 100.0, "1");
	c = smmDCLGiantRankCmpFrom(smmDCLGiantTakesFrom(byDist));
	check(c.n == 3 && c.distCorr < -0.9 && c.favour == "farthest", "ranks that fall with distance favour farthest first (dist " + c.distCorr + ", age " + c.ageCorr + ")");
	check(!smmDCLGiantStampOrderFrom(true, c) && smmDCLGiantStampOrderFrom(false, c), "crimboGiantRankOrder on drops the stamp order; off keeps it");
	string gl = smmDCLGiantRankLineFrom(c, 3, false);
	check(gl.contains_text("favours farthest first") && gl.contains_text("crimboGiantRankOrder off"), "the report line says what the log favours (got " + gl + ")");
	SmmDCLTurn [string] byAge;
	byAge["a"] = giantTake(1000, 100.0, "0");
	byAge["b"] = giantTake(800, 900.0, "1");
	byAge["c"] = giantTake(600, 500.0, "2");
	byAge["d"] = giantTake(900, 50.0, ""); // no age: counted in the mean rank, not compared
	c = smmDCLGiantRankCmpFrom(smmDCLGiantTakesFrom(byAge));
	check(c.n == 3 && c.ageCorr > 0.9 && c.favour == "newest" && smmDCLGiantStampOrderFrom(true, c), "ranks that rise with first-seen age favour newest first");
	SmmDCLTurn [string] neither;
	neither["a"] = giantTake(600, 900.0, "0");
	neither["b"] = giantTake(800, 500.0, "1");
	neither["c"] = giantTake(1000, 100.0, "2");
	c = smmDCLGiantRankCmpFrom(smmDCLGiantTakesFrom(neither));
	check(c.favour == "" && smmDCLGiantStampOrderFrom(true, c), "when neither predicts a lower rank the order is left alone");
	SmmDCLTurn [string] sameDay;
	sameDay["a"] = giantTake(1000, 900.0, "0");
	sameDay["b"] = giantTake(800, 500.0, "0");
	sameDay["c"] = giantTake(600, 100.0, "0");
	c = smmDCLGiantRankCmpFrom(smmDCLGiantTakesFrom(sameDay));
	gl = smmDCLGiantRankLineFrom(c, 3, true);
	check(c.n == 3 && c.flat == "first-seen age" && c.favour == "" && smmDCLGiantStampOrderFrom(true, c) && gl.contains_text("first-seen age does not vary yet"),
		"every take found the day it appeared: age cannot be compared, so distance does not win by default (pre-review; got " + gl + ")");
	SmmDCLTurn [string] sameDist;
	sameDist["a"] = giantTake(1000, 500.0, "0");
	sameDist["b"] = giantTake(800, 500.0, "1");
	sameDist["c"] = giantTake(600, 500.0, "2");
	c = smmDCLGiantRankCmpFrom(smmDCLGiantTakesFrom(sameDist));
	check(c.flat == "distance" && c.favour == "", "one distance only: no comparison either");
	clear(smmDCLGiantSeenMap);
	smmDCLGiantSeenLoaded = true;
	smmDCLGiantSeenMap["5,5"] = new SmmDCLGiantSeen(smmGameDate(), "", false);
	check(smmDCLGiantOrderKey("5,5", 500.0) == 4.5, "the stamp order: today's vein first");
	smmDCLGiantStampOrder = false;
	check(smmDCLGiantOrderKey("5,5", 500.0) == 0.5, "without it: farthest first only");
	smmDCLGiantStampOrder = true;
	clear(smmDCLGiantSeenMap);
	smmDCLGiantSeenLoaded = false;

	// --- the run's report, offline
	clear(smmDCLLog);
	foreach k, t in byDist smmDCLLog[k] = t;
	smmDCLLogRead = true;
	smmDTestProps["smm.daily.crimboGiantRankOrder"] = "true";
	smmDCLLabReportsNow("crimbo.labyrinth", false);
	check(!smmDCLGiantStampOrder && smmDGet(kSmmDCLLabReportsKey) == "", "a bounded run takes the order too, without the report lines (pre-review)");
	smmDCLGiantStampOrder = true;
	smmDCLLabReportsNow("crimbo.labyrinth", true);
	check(smmDGet(kSmmDCLLabReportsKey).contains_text("vein yield:") && smmDGet(kSmmDCLLabReportsKey).contains_text("looter rank") && !smmDCLGiantStampOrder,
		"each run logs both reports and, with crimboGiantRankOrder on, takes the order the log favours");
	remove smmDTestProps["smm.daily.crimboGiantRankOrder"];
	smmDCLLabReportsNow("crimbo.labyrinth", true);
	check(smmDCLGiantStampOrder, "off: newest first, then farthest");
	clear(smmDCLLog);
	smmDCLLogRead = false;

	// --- the closeted chisel at crimbo.store
	check(smmDCChiselActionFrom(false, 0, 16000, "", false) == "", "no chisel in the closet: nothing to say");
	check(smmDCChiselActionFrom(false, 2, 16000, "", false) == "report", "crimboChiselSell off: report what would be listed");
	check(smmDCChiselActionFrom(true, 2, 16000, "", false) == "list", "on: list one");
	check(smmDCChiselActionFrom(true, 2, 16000, "", true) == "skip: one was listed today", "one a game day");
	check(smmDCChiselActionFrom(true, 2, 0, "under half the mall price", false) == "skip: no market ask (under half the mall price)", "no market ask: nothing is taken out");
	check(smmDCChiselActionFrom(true, 2, 0, "", true) == "skip: one was listed today", "a repeat store run says one was listed today, whatever the ask (pre-review)");
	smmDCStoreChiselNow("crimbo.store");
	check(smmDGet(kSmmDCChiselListedKey) == "", "offline nothing is listed");

	smmDCPLoaded = false;
	smmDTestMode = false;
	if (failures == 0) print("PASS smmDailyCrimboYieldTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboYieldTest: " + failures + " of " + checks);
}
