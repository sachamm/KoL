// Offline tests for scripts/smmDailyFreeCrafts.ash (#732).
// Exercises pool math, mode separation, Sauceror triple-potion yields,
// Pricegun / smmDailyLiquidValue demand caps, smmSpendBudget() and Meat
// reserve compliance, Museum & smm.IR.keepItem.<id> ingredient protection,
// exact counter/inventory/adventure delta verification (including mismatch
// stop), and end-to-end execution through smmDFCTestIo.

import <smmDailyTasks.ash>

int checks;
int failures;
void check(boolean ok, string what) {
	checks += 1;
	if (!ok) { failures += 1; print("FAIL: " + what, "red"); }
}
void same(string got, string want, string what) {
	check(length(got) == length(want) && got.index_of(want) == 0, what + ": got '" + got + "', want '" + want + "'");
}

// ---------------------------------------------------------------------------
// 1. Pool math and mode separation

void testSources() {
	SmmDFCPools loggedOut = smmDFCReadPools();
	check(!loggedOut.inconsistent && loggedOut.cornerCutter == 0, "logged-out counters agree with native aggregates at zero adventures");
	item primary = $item[ketchup];
	item alternate = $item[catsup];
	item chosen = smmDFCResolveFrom(primary, alternate, 1, 0, 2, 0, 1, alternate);
	check(chosen == alternate, "owned-only alternate avoids a purchase");
	int [item] expected;
	expected[chosen] = 1;
	int [item] actual = {$item[catsup]:1};
	check(smmDFCInputsMatch(expected, actual), "native selection matches resolved alternate");
	clear(actual);
	actual[primary] = 1;
	check(!smmDFCInputsMatch(expected, actual), "substitution drift after pricing refused");
	check(smmDFCResolveFrom(primary, alternate, 1, 2, 1, 0, 1, primary) == $item[none], "do not consume a protected native choice");

	SmmDFCPools blocked;
	blocked.wand = 1;
	blocked.pliers = 10;
	blocked.blockedSmith = true;
	check(smmDFCPassLookupCap(kSmmDFCModeCooking, blocked, 1) == 1 && smmDFCAnySmithRemaining(blocked) == 0,
		"blocked smithing cannot reserve the last cooking lookup");
	check(smmDFCAuditRemaining(blocked) == 1, "audit excludes blocked smith charges once");
	blocked.rapid = 1;
	check(smmDFCAnySmithRemaining(blocked) == 1 && smmDFCPassLookupCap(kSmmDFCModeCooking, blocked, 1) == 0,
		"general capacity remains usable for other recipes");

	int [item] pasta = {$item[legendary noodles]:1, $item[can of tuna]:1};
	int [item] spare = {$item[legendary noodles]:5, $item[can of tuna]:2};
	check(smmIRPastaCapFrom("Cooking",0,pasta,spare) == 2, "zero free cooks, protected stock limits batch");
	check(smmIRPastaCapFrom("Cooking",1,pasta,spare) == 0, "dispatch rejects a turn cost");
	spare[$item[can of tuna]] = 0;
	check(smmIRPastaCapFrom("Cooking",0,pasta,spare) == 0, "dispatch rejects newly protected inputs");
	SmmDFCPools p = smmDFCPoolsFrom(true,0,true,0,true,0,true,0,true,0,true,0);
	p.concentrate = 2;
	p.wand = 5;
	p.pliers = 10;
	p.anvil = 5;
	p.jackhammer = 3;
	check(smmDFCReconciled(p, 13, 15, 3, 18) && !smmDFCReconciled(p, 13, 14, 3, 18), "native totals reconcile separately");
	check(smmDFCModeRemaining(p, kSmmDFCModeMixing) == 16 && smmDFCModeRemaining(p, kSmmDFCModeCooking) == 28, "smith charges stay separate");
	check(smmDFCPolicy(p,false,true).blockedSmith && smmDFCPolicy(p,true,false).blockedSmith, "accessible jackhammer or closet pliers can intercept");
	check(!smmDFCPolicy(p,true,true).blockedSmith, "physical jackhammer and permitted equipped pliers");
	SmmDFCPools after = smmDFCCopyPools(p);
	after.pliers -= 1;
	check(smmDFCVerifyCraftDelta(kSmmDFCModeGeneral,1,1,p,after,0,1,0,0) == "", "smith charge verified");
	check(smmDFCVerifyCraftDelta(kSmmDFCModeCooking,1,1,p,after,0,1,0,0) != "", "smith cannot pay cooking");
	p.inigo = 1;
	p.tea = 2;
	p.bondo = 3;
	p.homebodyl = 4;
	p.plans = 5;
	check(smmDFCReconciled(p,28,15,3,18) && smmDFCPolicy(p,true,true).blockedGeneral, "reserved balances reconcile but block all modes");
	check(smmDFCAuditRemaining(p) == 0, "reserved interception excluded from audit");
	foreach method in $strings[COOK_FANCY,MIX_FANCY] {
		check(!smmDFCServantSafe(method,false,false,false,0,0), "dedicated alone fails at zero adventures");
		check(smmDFCServantSafe(method,false,false,false,0,1), "general charge at zero adventures");
		check(!smmDFCServantSafe(method,true,true,false,1,1) && !smmDFCServantSafe(method,false,false,true,1,1), "exclude servants and repair");
	}
}

void testPoolsAndModes() {
	SmmDFCPools full = smmDFCPoolsFrom(true, 0, true, 0, true, 0, true, 0, true, 0, true, 0);
	check(full.cookbookbat == 5 && full.elfGuard == 3 && full.oldSchool == 3
		&& full.rapid == 5 && full.cornerCutter == 5 && full.holiday == 3,
		"six passive sources report exact daily limits");
	check(smmDFCCookingOnlyRemaining(full) == 8, "cooking-only pools total 8 (Cookbookbat 5 + Elf Guard 3)");
	check(smmDFCMixingOnlyRemaining(full) == 3, "mixing-only pool totals 3 (Old-School Cocktailcrafting)");
	check(smmDFCGeneralRemaining(full) == 13, "general pools total 13 (Rapid 5 + Corner-Cutter 5 + Holiday 3)");
	check(smmDFCTotalRemaining(full) == 24, "six passive sources contribute 24 charges");

	SmmDFCPools partial = smmDFCPoolsFrom(true, 5, true, 1, false, 0, true, 2, false, 0, true, 9);
	check(partial.cookbookbat == 0 && partial.elfGuard == 2 && partial.oldSchool == 0
		&& partial.rapid == 3 && partial.cornerCutter == 0 && partial.holiday == 0,
		"unowned, exhausted, and over-limit pools clamp cleanly to 0");
	check(smmDFCModeRemaining(partial, kSmmDFCModeCooking) == 5, "COOKING can use Elf Guard (2) + Rapid (3)");
	check(smmDFCModeRemaining(partial, kSmmDFCModeMixing) == 3, "MIXING can use Rapid (3) but not Elf Guard (2)");
	check(smmDFCModeRemaining(partial, kSmmDFCModeGeneral) == 3, "GENERAL can only use general pools (3)");

	SmmDFCPools cookOnly = smmDFCPoolsFrom(true, 0, false, 0, false, 0, false, 0, false, 0, false, 0);
	check(smmDFCModeRemaining(cookOnly, kSmmDFCModeCooking) == 5, "Cookbookbat funds COOKING");
	check(smmDFCModeRemaining(cookOnly, kSmmDFCModeMixing) == 0, "Cookbookbat cannot fund MIXING");
	check(smmDFCModeRemaining(cookOnly, kSmmDFCModeGeneral) == 0, "Cookbookbat cannot fund GENERAL");

	SmmDFCPools mixOnly = smmDFCPoolsFrom(false, 0, false, 0, true, 0, false, 0, false, 0, false, 0);
	check(smmDFCModeRemaining(mixOnly, kSmmDFCModeMixing) == 3, "Old-School Cocktailcrafting funds MIXING");
	check(smmDFCModeRemaining(mixOnly, kSmmDFCModeCooking) == 0, "Old-School Cocktailcrafting cannot fund COOKING");
	check(smmDFCModeRemaining(mixOnly, kSmmDFCModeGeneral) == 0, "Old-School Cocktailcrafting cannot fund GENERAL");

	same(smmDFCCraftMode("Cooking (fancy) (Advanced Saucecrafting)", false, false, false), kSmmDFCModeCooking, "fancy saucecrafting is COOKING");
	same(smmDFCCraftMode("Cooking (fancy) (Transcendental Noodlecraft)", true, false, false), "", "chef-in-the-box excludes fancy cooking from free-craft pools");
	same(smmDFCCraftMode("Cooking", false, false, false), "", "non-fancy Cooking does not use free-craft pools");
	same(smmDFCCraftMode("Mixing (fancy) (Advanced Cocktailcrafting)", false, false, false), kSmmDFCModeMixing, "fancy cocktailcrafting is MIXING");
	same(smmDFCCraftMode("Mixing (fancy)", false, true, false), "", "bartender-in-the-box excludes fancy mixing from free-craft pools");
	check(smmDFCFreeMixIntrinsic(false, true, false), "Cocktail Magic makes fancy mixing intrinsically turn-free even without a bartender");
	same(smmDFCCraftMode("Mixing (fancy) (Advanced Cocktailcrafting)", false, smmDFCFreeMixIntrinsic(false, true, false), false), "",
		"Cocktail Magic excludes fancy mixing from free-craft pools before buying ingredients");
	check(smmDFCFreeCookIntrinsic(false, true) && smmDFCFreeMixIntrinsic(false, false, true),
		"autoRepairBoxServants marks fancy cooking/mixing intrinsically turn-free");
	check(!smmDFCFreeCookIntrinsic(false, false) && !smmDFCFreeMixIntrinsic(false, false, false),
		"without servants, Cocktail Magic, or autoRepairBoxServants, fancy cooking/mixing uses free-craft pools");

	// External free-craft interceptors (Inigo's >= 5 turns, Thor's Pliers equipped with < 10 uses)
	check(smmDFCInigosIntercepts(5) && !smmDFCInigosIntercepts(4), "Inigo's intercepts at >= 5 turns only");
	check(smmDFCThorsIntercepts(true, 9) && !smmDFCThorsIntercepts(true, 10) && !smmDFCThorsIntercepts(false, 0),
		"Thor's Pliers intercepts smithing only when equipped and < 10 uses");
	same(smmDFCCraftMode("Cooking (fancy)", false, false, false, true, false), "", "Inigo's excludes COOKING");
	same(smmDFCCraftMode("Mixing (fancy)", false, false, false, true, false), "", "Inigo's excludes MIXING");
	same(smmDFCCraftMode("Meatsmithing (not Innabox)", false, false, false, true, false), "", "Inigo's excludes GENERAL");
	same(smmDFCCraftMode("Meatsmithing (not Innabox)", false, false, false, false, true), "", "Thor's Pliers excludes Meatsmithing");
	same(smmDFCCraftMode("Mixing", false, false, false), "", "non-fancy Mixing does not use free-craft pools");
	same(smmDFCCraftMode("Meatsmithing", false, false, false), kSmmDFCModeGeneral, "plain Meatsmithing is GENERAL without Knoll");
	same(smmDFCCraftMode("Meatsmithing", false, false, true), "", "plain Meatsmithing is intrinsically free with Knoll");
	same(smmDFCCraftMode("Meatsmithing (not Innabox) (Super-Advanced Meatsmithing)", false, false, true), kSmmDFCModeGeneral, "super-smithing (not Innabox) is GENERAL even with Knoll");
	same(smmDFCCraftMode("Jewelry-making pliers", false, false, false), "", "jewelry is outside finite modes");
	same(smmDFCCraftMode("Meatpasting", false, false, false), "", "Meatpasting is not a free-craft pool method");
	same(smmDFCCraftMode("TakerSpace", false, false, false), "", "TakerSpace is not a free-craft pool method");

	check(smmDFCBaseTurns("Cooking (fancy)", false, false, false) == 1, "fancy cooking takes 1 base turn");
	check(smmDFCBaseTurns("Mixing (fancy)", false, false, false) == 1, "fancy mixing takes 1 base turn");
	check(smmDFCBaseTurns("Meatsmithing (not Innabox)", false, false, true) == 1, "super-smithing takes 1 base turn");
	check(smmDFCBaseTurns("Jewelry-making pliers", false, false, false) == 0, "jewelry-making is zero turn");
	check(smmDFCBaseTurns("Cooking", false, false, false) == 0, "non-fancy cooking takes 0 free-craft turns");

	check(smmDFCModeAllowedForPass(kSmmDFCModeCooking, kSmmDFCModeCooking), "COOKING allowed in COOKING pass");
	check(!smmDFCModeAllowedForPass(kSmmDFCModeMixing, kSmmDFCModeCooking), "MIXING blocked in COOKING pass");
	check(!smmDFCModeAllowedForPass(kSmmDFCModeGeneral, kSmmDFCModeCooking), "GENERAL blocked in COOKING pass");
	check(smmDFCModeAllowedForPass(kSmmDFCModeMixing, kSmmDFCModeMixing), "MIXING allowed in MIXING pass");
	check(!smmDFCModeAllowedForPass(kSmmDFCModeCooking, kSmmDFCModeMixing), "COOKING blocked in MIXING pass");
	check(smmDFCModeAllowedForPass(kSmmDFCModeCooking, kSmmDFCModeGeneral)
		&& smmDFCModeAllowedForPass(kSmmDFCModeMixing, kSmmDFCModeGeneral)
		&& smmDFCModeAllowedForPass(kSmmDFCModeGeneral, kSmmDFCModeGeneral),
		"GENERAL pass allows all 3 modes once dedicated pools are spent");

	// Recipe prerequisite checks (skills, campground facilities, tools, unmodeled tags)
	boolean [string] noSkills;
	boolean [string] someSkills;
	someSkills["Advanced Saucecrafting"] = true;
	someSkills["Super-Advanced Meatsmithing"] = true;
	check(smmDFCHasRecipePrereqsFrom("Cooking (fancy)", noSkills, true, false, false, false), "plain fancy cooking passes with Dramatic range");
	check(!smmDFCHasRecipePrereqsFrom("Cooking (fancy)", noSkills, false, true, true, true), "fancy cooking rejected without Dramatic range");
	check(!smmDFCHasRecipePrereqsFrom("Mixing (fancy)", noSkills, true, false, true, true), "fancy mixing rejected without cocktailcrafting kit");
	check(smmDFCHasRecipePrereqsFrom("Mixing (fancy)", noSkills, false, true, false, false), "fancy mixing passes with cocktailcrafting kit");
	check(!smmDFCHasRecipePrereqsFrom("Meatsmithing (not Innabox) (Super-Advanced Meatsmithing)", someSkills, true, true, false, true), "Meatsmithing rejected without tenderizing hammer");
	check(smmDFCHasRecipePrereqsFrom("Meatsmithing (not Innabox) (Super-Advanced Meatsmithing)", someSkills, false, false, true, false), "owned Super-Advanced Meatsmithing + tenderizing hammer passes prereq check");
	check(!smmDFCHasRecipePrereqsFrom("Cooking (fancy) (Advanced Saucecrafting)", noSkills, true, true, true, true), "missing Advanced Saucecrafting rejects recipe before buying");
	check(smmDFCHasRecipePrereqsFrom("Cooking (fancy) (Advanced Saucecrafting)", someSkills, true, false, false, false), "owned Advanced Saucecrafting + range passes prereq check");
	check(!smmDFCHasRecipePrereqsFrom("Jewelry-making pliers", noSkills, true, true, true, false), "missing jewelry-making pliers rejects recipe");
	check(smmDFCHasRecipePrereqsFrom("Jewelry-making pliers", noSkills, false, false, false, true), "owned jewelry-making pliers passes prereq check");
	check(!smmDFCHasRecipePrereqsFrom("Meatsmithing (females only)", someSkills, true, true, true, true), "unmodeled gender-locked tag fails closed");

	// Lookup allowance reservation across passes (COOKING cannot starve MIXING/GENERAL)
	check(smmDFCPassLookupCap(kSmmDFCModeCooking, full, 40) == 20, "COOKING pass reserves 10 each for MIXING and GENERAL (40 -> 20)");
	check(smmDFCPassLookupCap(kSmmDFCModeMixing, full, 20) == 10, "MIXING pass reserves 10 for GENERAL (20 -> 10)");
	check(smmDFCPassLookupCap(kSmmDFCModeGeneral, full, 10) == 10, "GENERAL pass uses all remaining lookups");
	check(smmDFCPassLookupCap(kSmmDFCModeCooking, cookOnly, 40) == 40, "COOKING gets full lookup budget when no later passes have pools");
	check(smmDFCPassLookupCap(kSmmDFCModeCooking, full, 2) == 0, "returns 0 when remaining lookups <= later active passes (2 <= 2)");
	check(smmDFCPassLookupCap(kSmmDFCModeCooking, full, 3) == 1, "returns 1 when remaining lookups = 3 with 2 later passes (reserves 2)");
	check(smmDFCPassLookupCap(kSmmDFCModeMixing, full, 1) == 0, "MIXING returns 0 when remaining lookups <= 1 later GENERAL pass");

	check(smmCraftLoad() && count(smmCraftRecipes) == 574, "pinned finite recipes load");
	int triples = 0;
	foreach it, meta in smmCraftRecipes {
		if (meta.sx3) triples += 1;
		check(count(smmCraftInputs(it)) > 0 && meta.baseYield == 1, "physical inputs for " + it);
	}
	check(triples == 37, "only explicit SX3 recipes triple");
	foreach it in $items[milk of magnesium, lotion of coldness] {
		check(smmDFCRecipeYield(it, $class[Turtle Tamer]) == 1, "Turtle Tamer base yield " + it);
		check(smmDFCRecipeYield(it, $class[Sauceror]) == 3, "Sauceror triple " + it);
	}
	foreach it in $items[pressurized potion of puissance, phial of hotness, evil potion of potency, Aqua Citrulanatae, essential banana decoction]
		check(smmDFCRecipeYield(it, $class[Sauceror]) == 1, "no inferred triple " + it);
	boolean [string] intellect;
	check(!smmDFCHasRecipePrereqsFrom(craft_type($item[eldritch elixir]), intellect, true, true, true, true), "eldritch skill required");
	intellect["Eldritch Intellect"] = true;
	check(smmDFCHasRecipePrereqsFrom(craft_type($item[eldritch elixir]), intellect, true, true, true, true), "eldritch skill enables recipe");
	check(smmCraftInputs($item[eldritch elixir])[$item[eldritch distillate]] == 2, "eldritch elixir duplicate input");
	check(count(smmCraftInputs(to_item(4133))) == 1 && count(smmCraftInputs(to_item(4134))) == 1, "air sentinels omitted");
	// get_ingredients() is permission-dependent and empty when logged out.
	for id from 12235 to 12243 {
		item pasta = to_item(id);
		check(craft_type(pasta) == "Cooking" && !(smmCraftRecipes contains pasta), "ordinary pasta " + pasta);
	}
	check(!(smmCraftRecipes contains $item[doll-eye amulet]), "zero-turn jewelry excluded");
}

// ---------------------------------------------------------------------------
// 2. Demand caps (smmDailyLiquidValue) and Museum output valuation

void testDemandCapsAndValuation() {
	// volume14d = 280, horizon = 7, share = 0.15 -> capacity = floor(280/14 * 7 * 0.15) = 21
	float liquid3 = smmDFCOutputValueFrom(3, true, 50, true, 5000, 280, 0, 7, 0.15, 0, 0);
	check(round(liquid3) == 15000, "liquid market values 3 copies at conservative sale price: got " + round(liquid3));

	// Saturated stock (25 >= capacity 21) -> autosell only (3 * 50 = 150)
	float saturated = smmDFCOutputValueFrom(3, true, 50, true, 5000, 280, 25, 7, 0.15, 0, 0);
	check(round(saturated) == 150, "saturated resale stock values incremental copies at autosell: got " + round(saturated));

	// Partial remaining capacity (stock 20 of 21 -> 1 at 5000, 2 at 50 = 5100)
	float partial = smmDFCOutputValueFrom(3, true, 50, true, 5000, 280, 20, 7, 0.15, 0, 0);
	check(round(partial) == 5100, "partial demand capacity splits between liquid price and autosell: got " + round(partial));

	// Unsteady/invalid Pricegun market -> autosell only
	float invalid = smmDFCOutputValueFrom(3, true, 50, false, 5000, 280, 0, 7, 0.15, 0, 0);
	check(round(invalid) == 150, "unverified Pricegun market falls back to autosell: got " + round(invalid));

	// Museum deficit: 2 copies needed for #1 (replacement 8000), 1 surplus copy in saturated market (autosell 50)
	float museumMix = smmDFCOutputValueFrom(3, true, 50, true, 5000, 280, 25, 7, 0.15, 2, 8000);
	check(round(museumMix) == 16050, "Museum deficit values direct copies at avoided replacement cost and surplus at demand-capped value: got " + round(museumMix));

	// Museum replacement below market price: 1 copy needed at replacement 1000, market 5000 -> valued at 1000, NOT 5000
	float museumCheapRepl = smmDFCOutputValueFrom(1, true, 50, true, 5000, 280, 0, 7, 0.15, 1, 1000);
	check(round(museumCheapRepl) == 1000, "Museum retained copy is valued strictly at avoided replacement cost (1000), not market price (5000): got " + round(museumCheapRepl));

	// Museum pause-aware eligible deficit (Codex P2 PRRT_kwDOGsSmvs7JY02x)
	check(smmDFCEligibleMuseumMissingFrom("", 100, 20, 15, 0) == 85, "unpaused item counts full first-place deficit");
	check(smmDFCEligibleMuseumMissingFrom("all", 100, 20, 15, 0) == 0, "pause=all has 0 eligible Museum deficit");
	check(smmDFCEligibleMuseumMissingFrom("sell", 100, 20, 15, 0) == 0, "pause=sell has 0 eligible Museum deficit");
	check(smmDFCEligibleMuseumMissingFrom("top10", 100, 20, 15, 0) == 5, "pause=top10 below threshold counts deficit only up to top10");
	check(smmDFCEligibleMuseumMissingFrom("top10", 100, 20, 20, 0) == 0, "pause=top10 at threshold has 0 eligible Museum deficit");
	check(smmDFCEligibleMuseumMissingFrom("top10", 100, 20, 15, 5) == 0, "pause=top10 covered by existing Museum stock has 0 deficit");

	// Listing-blocked products receive 0 resale credit (Codex P2 PRRT_kwDOGsSmvs7JY7-V)
	float blockedAll = smmDFCOutputValueFrom(3, true, 50, true, 5000, 280, 0, 7, 0.15, 0, 0, true);
	check(round(blockedAll) == 0, "listing-blocked product with no Museum deficit receives 0 resale value: got " + round(blockedAll));
	float blockedPartialMuseum = smmDFCOutputValueFrom(3, true, 50, true, 5000, 280, 0, 7, 0.15, 1, 2000, true);
	check(round(blockedPartialMuseum) == 2000, "listing-blocked product credits only direct Museum copy (2000) and 0 for surplus: got " + round(blockedPartialMuseum));
	check(smmMuseumPauseHoldsFrom("all", 15, 20), "pause=all holds listing block");
	check(smmMuseumPauseHoldsFrom("top10", 20, 20), "pause=top10 at threshold holds listing block");
	check(!smmMuseumPauseHoldsFrom("top10", 15, 20), "pause=top10 below threshold does not hold listing block");

	// Unknown Museum goal on tracked displayable item withholds resale credit (Codex P2 PRRT_kwDOGsSmvs7JY_jA)
	check(smmDFCOutputListBlockedFrom(false, true, true, false), "unknown Museum goal on tracked displayable item blocks resale credit");
	check(!smmDFCOutputListBlockedFrom(false, true, true, true), "known Museum goal without spend block allows resale credit");
	check(!smmDFCOutputListBlockedFrom(false, false, true, false), "disabled Museum tracking does not block resale credit");
	check(!smmDFCOutputListBlockedFrom(false, true, false, false), "non-displayable item without spend block is not blocked by unknown Museum goal");
	float unknownGoalVal = smmDFCOutputValueFrom(3, true, 50, true, 5000, 280, 0, 7, 0.15, 0, 0,
		smmDFCOutputListBlockedFrom(false, true, true, false));
	check(round(unknownGoalVal) == 0, "unranked displayable product yields 0 output value when Museum tracking is enabled: got " + round(unknownGoalVal));

	// Executable resale price cap (Codex P2 PRRT_kwDOGsSmvs7JZJ7d)
	check(smmDFCExecutableResalePriceFrom(5000, 3200, 0, 0) == 3200,
		"resale price is capped at lower current mall_price (3200 < 5000)");
	check(smmDFCExecutableResalePriceFrom(5000, 6000, 0, 0) == 5000,
		"resale price stays at verified marketPrice when current mall_price is higher");
	check(smmDFCExecutableResalePriceFrom(5000, 4500, 3, 2800) == 0,
		"parked listing below 90 percent receives no credit");
	check(smmDFCExecutableResalePriceFrom(5000, 4500, 0, 2800) == 4500,
		"shop_price does not cap resale when shop_amount == 0");
	check(smmDFCExecutableResalePriceFrom(5000, 0, 0, 0) == 0,
		"zero mall_price yields 0 executable resale price");

	// Retained output copy projection (Codex P2 PRRT_kwDOGsSmvs7JZTAB)
	// a. Museum target met, inventory below smmSpendSaleKeep -> 0 sellable, 0 outputValue
	SmmDFCOutputProjection pKeep = smmDFCProjectOutputCopiesFrom(
		1, true, false, true, true, true, false,
		2, 2, 5, 5, 5, 0, 100, 100, 100, 100, 5000);
	check(pKeep.directMuseum == 0 && pKeep.sellableCopies == 0 && pKeep.retainedCopies == 1,
		"Museum target met with inv below saleKeep yields 0 sellable and 1 retained");
	check(round(smmDFCOutputValueProjectedFrom(pKeep.directMuseum, pKeep.sellableCopies, true, 50, true, 5000, 280, 0, 7, 0.15, 5000, false)) == 0,
		"retained-only output receives 0 output value");

	// b. Partial fill of operating keep with multi-copy yield (saleKeep=5, inv=4, yieldQty=3 -> 1 retained, 2 sellable)
	SmmDFCOutputProjection pPartial = smmDFCProjectOutputCopiesFrom(
		3, true, false, true, true, true, false,
		4, 4, 5, 5, 5, 0, 100, 100, 100, 100, 5000);
	check(pPartial.directMuseum == 0 && pPartial.retainedCopies == 1 && pPartial.sellableCopies == 2,
		"multi-copy yield across saleKeep boundary credits only 2 sellable copies and retains 1");
	check(round(smmDFCOutputValueProjectedFrom(pPartial.directMuseum, pPartial.sellableCopies, true, 50, true, 5000, 280, 0, 7, 0.15, 5000, false)) == 10000,
		"only the 2 sellable copies receive resale credit (10000, not 15000)");

	// c. Museum target unmet + depositKeep unmet (copies fill depositKeep before increasing directMuseum)
	SmmDFCOutputProjection pDep = smmDFCProjectOutputCopiesFrom(
		3, true, false, true, true, true, false,
		3, 3, 5, 5, 5, 0, 90, 100, 100, 100, 4000);
	check(pDep.directMuseum == 1 && pDep.sellableCopies == 0 && pDep.retainedCopies == 2,
		"copies fill depositKeep (3->5) before counting 1 directMuseum copy");
	check(round(smmDFCOutputValueProjectedFrom(pDep.directMuseum, pDep.sellableCopies, true, 50, true, 5000, 280, 0, 7, 0.15, 4000, false)) == 4000,
		"only the 1 net Museum-depositable copy receives replacement credit");

	// d. Keep-or-sell tested item past wanted with operating keep respected
	SmmDFCOutputProjection pTested = smmDFCProjectOutputCopiesFrom(
		3, true, false, true, true, true, true,
		1, 1, 2, 2, 2, 0, 20, 100, 20, 20, 4000);
	check(pTested.directMuseum == 0 && pTested.retainedCopies == 1 && pTested.sellableCopies == 2,
		"keep-or-sell tested item past wanted retains 1 copy for saleKeep=2 and credits 2 sellable copies");

	// Sequential demand-cap evaluation using live stock (no double-counting):
	// volume14d = 28, horizon = 7, share = 0.15 -> capacity = floor(28/14 * 7 * 0.15) = 2
	float seq1 = smmDFCOutputValueFrom(1, true, 50, true, 5000, 28, 0, 7, 0.15, 0, 0);
	float seq2 = smmDFCOutputValueFrom(1, true, 50, true, 5000, 28, 1, 7, 0.15, 0, 0);
	float seq3 = smmDFCOutputValueFrom(1, true, 50, true, 5000, 28, 2, 7, 0.15, 0, 0);
	check(round(seq1) == 5000 && round(seq2) == 5000 && round(seq3) == 50,
		"sequential live-stock evaluation fills capacity=2 across two crafts without double-counting: " + round(seq1) + "/" + round(seq2) + "/" + round(seq3));
}

// ---------------------------------------------------------------------------
// 3. Museum & smm.IR.keepItem.<id> ingredient protection and budget caps

void testIngredientProtectionAndBudget() {
	check(smmDFCMuseumInvShareFrom(10, 4, 0, 0) == 6 && smmDFCMuseumInvShareFrom(10, 6, 0, 0) == 4, "closet offsets inventory need");
	check(8 - smmDFCProtectedCopiesFrom(8, 0, 0, "", false, true, 10, 0, 10, 4, 0, 0) == 2, "both reserves net closet");
	check(8 - smmDFCProtectedCopiesFrom(8, 0, 0, "", false, true, 10, 0, 10, 6, 0, 0) == 4, "six closet leave four spare");
	check(smmDFCProtectedCopiesFrom(8, 0, 0, "", false, true, 0, 0, 10, 0, 3, 1) == 6, "matrix nets storage and equipped");
	check(smmDFCProtectedCopiesFrom(8, 0, 0, "", true, true, 10, 0, 10, 0, 0, 0) == 0, "spend override bypasses both reserves");
	foreach pause in $strings[all, shop, sell, in use, unknown, test: owned stock only]
		check(smmDFCProtectedCopiesFrom(8, 0, 0, pause, true, true, 10, 0, 10, 0, 0, 0) == 8, "pause wins: " + pause);
	check(smmDFCProtectedCopiesFrom(8, 0, 0, "", false, false, 0, 0, 0, 20, 0, 0) == 8, "unknown protects all inventory");
	check(smmDFCProtectedCopiesFrom(17, 5, 0, "buy", false, true, 100, 90, 0, 0, 0, 0) == 15, "local floor plus deficit");
	check(smmDFCProtectedCopiesFrom(10, 7, 0, "", true, false, 0, 0, 0, 0, 0, 0) == 7, "local floor survives override");
	check(smmDFCProtectedCopiesFrom(10, 0, 6, "", false, true, 100, 100, 0, 0, 0, 0) == 6, "inventory hold stays local");
	check(smmMuseumPauseTargetFrom(kSmmPauseKeepTen, 100, 10, 0) == 10 && smmMuseumPauseTargetFrom("buy", 100, 10, 0) == 100, "keep ten vs buy");
	check(smmDFCFreshBuyConsumableFrom(12, 13, 15, 1) && smmDFCFreshBuyConsumableFrom(2, 3, 5, 1), "fresh copy below floor is usable");
	check(smmDFCFreshBuyConsumableFrom(0, 1, 0, 1) && !smmDFCFreshBuyConsumableFrom(2, 3, 5, 2), "never consume protected originals");
	check(smmDFCFreshBuyConsumableFrom(8, 9, 6, 3), "two spares plus one fresh copy");

	// Ingredient buying plans: price cap, buy fence, buy block, NPC preference
	SmmDFCIngredientPlan overCap = smmDFCPlanIngredientFrom($item[seal tooth], 1, 0, true, 0, 1200, 1000.0, 10, false, "");
	check(overCap.toBuy == 1 && overCap.buyLimit < 0, "mall price above average+10% price cap is refused");

	SmmDFCIngredientPlan underCap = smmDFCPlanIngredientFrom($item[seal tooth], 2, 1, true, 0, 1050, 1000.0, 10, false, "");
	check(underCap.useOwned == 1 && underCap.toBuy == 1 && underCap.buyLimit == 1050 && underCap.cashCost == 1050,
		"uses 1 consumable owned copy and buys 1 within average+10% cap");

	SmmDFCIngredientPlan fenced = smmDFCPlanIngredientFrom($item[seal tooth], 1, 0, true, 0, 1000, 1000.0, 10, true, "");
	check(fenced.buyLimit < 0, "active buy fence refuses ingredient purchase");

	SmmDFCIngredientPlan blocked = smmDFCPlanIngredientFrom($item[seal tooth], 1, 0, true, 0, 1000, 1000.0, 10, false, "Museum pause buy");
	check(blocked.buyLimit < 0, "smmSpendBuyBlock refuses ingredient purchase");

	// NPC ingredient price ceiling enforcement (Codex P2 PRRT_kwDOGsSmvs7JY02s)
	SmmDFCIngredientPlan npcOk = smmDFCPlanIngredientFrom($item[spices], 2, 0, true, 50, 100, 50.0, 25, false, "");
	check(npcOk.useNpc && npcOk.buyLimit == 50 && npcOk.cashCost == 100,
		"tradeable NPC ingredient within 110% verified average ceiling is allowed");

	SmmDFCIngredientPlan npcOverCap = smmDFCPlanIngredientFrom($item[spices], 1, 0, true, 100, 150, 80.0, 25, false, "");
	check(npcOverCap.buyLimit < 0,
		"tradeable NPC ingredient exceeding 110% verified average (100 > 88) is refused even when below mall price");

	SmmDFCIngredientPlan npcNoAvg = smmDFCPlanIngredientFrom($item[spices], 1, 0, true, 50, 100, 0.0, 25, false, "");
	check(npcNoAvg.buyLimit < 0,
		"tradeable NPC ingredient without verified recent average is refused");

	SmmDFCIngredientPlan npcUntradeable = smmDFCPlanIngredientFrom($item[spices], 2, 0, false, 50, 0, 0.0, 0, false, "");
	check(npcUntradeable.useNpc && npcUntradeable.buyLimit == 50 && npcUntradeable.cashCost == 100,
		"untradeable NPC ingredient uses fixed NPC price");

	SmmDFCIngredientPlan unpricedOwned = smmDFCPlanIngredientFrom($item[seal tooth], 1, 5, true, 0, 0, 0.0, 10, false, "");
	check(unpricedOwned.buyLimit < 0,
		"unpriced tradeable non-NPC owned ingredient is rejected instead of valued at autosell");

	// Stage 1 quick price: stale historical_price (>7d) kept as lower bound for tradeable ingredients
	check(smmDFCQuickPriceFrom(true, 0, 2500, 14.0, 10, true) == 2500,
		"stale historical_price (>7d) is used as Stage 1 lower bound for tradeable ingredients instead of autosell");
	check(smmDFCQuickPriceFrom(true, 0, 0, 14.0, 10, true) == 0,
		"unpriced tradeable ingredient returns 0 instead of underpricing at autosell");
	check(smmDFCQuickPriceFrom(true, 0, 2500, 14.0, 10, false) == 10,
		"stale historical_price (>7d) for product still falls back to autosell");

	// Shared autoSatisfyWith* fence covers both creatable_free and create()
	foreach prop in $strings[autoSatisfyWithMall, autoSatisfyWithNPCs, autoSatisfyWithCoinmasters, autoSatisfyWithCloset, autoSatisfyWithStorage, autoSatisfyWithStash, autoCraft, autoBuyPriceLimit, requireBoxServants, requireSewerTestItems]
		check(kSmmDFCFenceProps.contains_text(prop), "shared crafting fence includes " + prop);

	// Budget & Meat reserve compliance
	check(smmDFCCashAllowedFrom(0, 0, 0, 500000, true), "0-cash craft allowed even with 0 budget and active buy fence");
	check(smmDFCCashAllowedFrom(1000, 1000, 501000, 500000, false), "cash craft allowed at exact budget and reserve boundary");
	check(!smmDFCCashAllowedFrom(1001, 1000, 600000, 500000, false), "cash craft refused above smmSpendBudget()");
	check(!smmDFCCashAllowedFrom(1000, 5000, 500500, 500000, false), "cash craft refused when it breaches Meat reserve");
	check(!smmDFCCashAllowedFrom(100, 5000, 600000, 500000, true), "cash craft refused under buy fence");
}

// ---------------------------------------------------------------------------
// 4. Exact counter, adventure, and inventory delta verification

void testDeltaVerification() {
	SmmDFCPools before = smmDFCPoolsFrom(true, 0, true, 0, true, 0, true, 0, true, 0, true, 0);

	// Happy path COOKING (Cookbookbat 5 -> 4)
	SmmDFCPools afterCook = smmDFCPoolsFrom(true, 1, true, 0, true, 0, true, 0, true, 0, true, 0);
	same(smmDFCVerifyCraftDelta(kSmmDFCModeCooking, 1, 3, before, afterCook, 0, 3, 100, 100), "",
		"COOKING craft with exact counter (+1 used) and Sauceror 3x inventory delta passes");

	// Happy path COOKING fallback to GENERAL (when cooking-only is 0)
	SmmDFCPools noCookBefore = smmDFCPoolsFrom(true, 5, true, 3, true, 0, true, 0, true, 0, true, 0);
	SmmDFCPools noCookAfter = smmDFCPoolsFrom(true, 5, true, 3, true, 0, true, 1, true, 0, true, 0);
	same(smmDFCVerifyCraftDelta(kSmmDFCModeCooking, 1, 1, noCookBefore, noCookAfter, 2, 3, 50, 50), "",
		"COOKING craft falling back to Rapid Prototyping general pool passes");

	// Happy path MIXING (Old-School 3 -> 2)
	SmmDFCPools afterMix = smmDFCPoolsFrom(true, 0, true, 0, true, 1, true, 0, true, 0, true, 0);
	same(smmDFCVerifyCraftDelta(kSmmDFCModeMixing, 1, 1, before, afterMix, 0, 1, 100, 100), "",
		"MIXING craft with Old-School counter delta passes");

	// Three general charges in a smithing batch
	SmmDFCPools afterSmith = smmDFCPoolsFrom(true, 0, true, 0, true, 0, true, 3, true, 0, true, 0);
	same(smmDFCVerifyCraftDelta(kSmmDFCModeGeneral, 3, 1, before, afterSmith, 0, 1, 100, 100), "",
		"GENERAL smithing batch with exact 3-use general delta passes");

	// Mismatch: paid adventure spent!
	check(smmDFCVerifyCraftDelta(kSmmDFCModeCooking, 1, 1, before, afterCook, 0, 1, 100, 99).contains_text("paid adventures"),
		"spending a paid adventure fails verification");

	// Mismatch: inventory delta short OR excess!
	check(smmDFCVerifyCraftDelta(kSmmDFCModeCooking, 1, 3, before, afterCook, 0, 2, 100, 100).contains_text("inventory delta mismatch"),
		"receiving fewer items than expected yield fails verification");
	check(smmDFCVerifyCraftDelta(kSmmDFCModeCooking, 1, 1, before, afterCook, 0, 2, 100, 100).contains_text("inventory delta mismatch"),
		"receiving more items than expected yield also fails exact verification");

	// Mismatch: counter did not move!
	check(smmDFCVerifyCraftDelta(kSmmDFCModeCooking, 1, 1, before, before, 0, 1, 100, 100).contains_text("counter delta mismatch"),
		"unchanged free-craft counter fails verification");

	// Mismatch: wrong mode pool consumed OR individual counter moves backwards!
	check(smmDFCVerifyCraftDelta(kSmmDFCModeCooking, 1, 1, before, afterMix, 0, 1, 100, 100).contains_text("MIXING pool"),
		"COOKING craft consuming MIXING pool fails verification");
	check(smmDFCVerifyCraftDelta(kSmmDFCModeGeneral, 1, 1, before, afterCook, 0, 1, 100, 100).contains_text("dedicated pool"),
		"GENERAL craft consuming dedicated COOKING pool fails verification");
	SmmDFCPools mixedGenBefore = smmDFCPoolsFrom(true, 0, true, 0, true, 0, true, 1, true, 2, true, 0);
	SmmDFCPools mixedGenAfter = smmDFCPoolsFrom(true, 0, true, 0, true, 0, true, 3, true, 1, true, 0); // rapid -2, corner +1 -> net -1!
	check(smmDFCVerifyCraftDelta(kSmmDFCModeGeneral, 1, 1, mixedGenBefore, mixedGenAfter, 0, 1, 100, 100).contains_text("moved backwards"),
		"individual counter moving backwards fails even when aggregate delta equals 1");
}

// ---------------------------------------------------------------------------
// 5. End-to-end execution loop via smmDFCTestIo stand-in

int fxAdv;
int fxInigos;
int fxMeat;
int fxBudget;
int [item] fxInv;
int [item] fxProtected;
int [item] fxLiveMallPrice;
int fxCreateCalls;
int fxBuyMallCalls;
int fxBuyNpcCalls;
int fxMallPriceCalls;
string fxFailMode; // "", "counter_stall", "short_inv", "adv_spent", "excess_inv"
boolean [item] fxBuyFailItem;
boolean [item] fxCreatableFailItem;
boolean [item] fxSelloutAfterBuy;
boolean fxSawNonIdArg;
int fxLookupsPerCreate;

string fxIo(string op, string arg1, string arg2) {
	switch (op) {
	case "fight": return "false";
	case "choice": return "false";
	case "adv": return fxAdv.to_string();
	case "inigos": return fxInigos.to_string();
	case "meat": return fxMeat.to_string();
	case "spend_budget": return fxBudget.to_string();
	case "mall_price": {
		if (!arg1.is_integer()) fxSawNonIdArg = true;
		item it = smmDFCParseItemArg(arg1);
		fxMallPriceCalls += 1;
		if (fxLiveMallPrice contains it) return fxLiveMallPrice[it].to_string();
		return "0";
	}
	case "inv": {
		if (!arg1.is_integer()) fxSawNonIdArg = true;
		return fxInv[smmDFCParseItemArg(arg1)].to_string();
	}
	case "protected": {
		if (!arg1.is_integer()) fxSawNonIdArg = true;
		return fxProtected[smmDFCParseItemArg(arg1)].to_string();
	}
	case "buy_npc": {
		if (!arg1.is_integer()) fxSawNonIdArg = true;
		item it = smmDFCParseItemArg(arg1);
		int qty = arg2.to_int();
		fxBuyNpcCalls += 1;
		if (fxBuyFailItem contains it) return "0";
		fxInv[it] += qty;
		fxMeat -= qty * 50;
		fxBudget -= qty * 50;
		return qty.to_string();
	}
	case "buy_mall": {
		if (!arg1.is_integer()) fxSawNonIdArg = true;
		item it = smmDFCParseItemArg(arg1);
		string [int] p = split_string(arg2, ":");
		int qty = p[0].to_int();
		int limit = p[1].to_int();
		fxBuyMallCalls += 1;
		if (fxBuyFailItem contains it) return "0";
		int liveMp = (fxLiveMallPrice contains it) ? fxLiveMallPrice[it] : limit;
		if (liveMp > limit) return "0";
		fxInv[it] += qty;
		if (fxFailMode == "new_hold") fxProtected[it] = 1;
		fxMeat -= qty * liveMp;
		fxBudget -= qty * liveMp;
		if (fxSelloutAfterBuy contains it) fxLiveMallPrice[it] = 0;
		return qty.to_string();
	}
	case "creatable_free": {
		if (!arg1.is_integer()) fxSawNonIdArg = true;
		item prod = smmDFCParseItemArg(arg1);
		return (!(fxCreatableFailItem contains prod)).to_string();
	}
	case "create": {
		if (!arg1.is_integer()) fxSawNonIdArg = true;
		item prod = smmDFCParseItemArg(arg1);
		int qty = arg2.to_int();
		fxCreateCalls += 1;
		if (fxLookupsPerCreate > 0 && count(smmDFCTestPassLookupLog) > 0) {
			string lastEntry = smmDFCTestPassLookupLog[count(smmDFCTestPassLookupLog) - 1];
			int colon = lastEntry.index_of(":");
			int avail = colon > 0 ? lastEntry.substring(colon + 1).to_int() : 0;
			smmPGRequests += min(fxLookupsPerCreate, max(0, avail));
		}
		foreach i, c in smmDFCTestCandidates if (c.product == prod) {
			foreach j, ip in c.ingredients if (fxFailMode != "missing_input") fxInv[ip.it] -= ip.needed;
			break;
		}
		if (fxFailMode == "false_meat") fxMeat -= 1;
		if (fxFailMode == "alternative") fxInv[$item[catsup]] -= 1;
		if (fxFailMode == "adv_spent") fxAdv -= 1;
		if (fxFailMode == "short_inv") fxInv[prod] += max(0, qty - 1);
		else if (fxFailMode == "excess_inv") fxInv[prod] += qty + 1;
		else fxInv[prod] += qty;
		if (fxFailMode != "counter_stall") {
			if (prod == $item[milk of magnesium] || prod == $item[hot hi mein]) {
				if (smmDFCTestPools.cookbookbat > 0) smmDFCTestPools.cookbookbat -= 1;
				else if (smmDFCTestPools.elfGuard > 0) smmDFCTestPools.elfGuard -= 1;
				else smmDFCTestPools.rapid -= 1;
			} else if (prod == $item[rockin' wagon]) {
				if (smmDFCTestPools.oldSchool > 0) smmDFCTestPools.oldSchool -= 1;
				else smmDFCTestPools.rapid -= 1;
			} else if (prod == $item[chrome sword]) {
				smmDFCTestPools.rapid -= 1;
			}
		}
		return (fxFailMode != "false_meat").to_string();
	}
	}
	abort("fxIo: unexpected op " + op);
	return "";
}

SmmDFCCandidate makeCand(item prod, string mode, int yieldQty, int cashCost, float netProfit, item ing, int ingNeed, int ingToBuy, int ingLimit, boolean useNpc) {
	SmmDFCCandidate c;
	c.product = prod;
	c.mode = mode;
	c.yieldQty = yieldQty;
	c.turnsPerCraft = 1;
	c.outputValue = netProfit + cashCost;
	c.inputCost = cashCost;
	c.cashCost = cashCost;
	c.netProfit = netProfit;
	c.profitPerCraft = netProfit;
	c.resaleUnitPrice = floor((netProfit + cashCost) / max(1, yieldQty));
	c.valid = true;
	if (!(fxLiveMallPrice contains prod)) fxLiveMallPrice[prod] = c.resaleUnitPrice;
	SmmDFCIngredientPlan ip;
	ip.it = ing;
	ip.needed = ingNeed;
	ip.useOwned = ingNeed - ingToBuy;
	ip.toBuy = ingToBuy;
	ip.useNpc = useNpc;
	ip.buyLimit = ingLimit;
	ip.priceCap = useNpc ? 0 : floor(ingLimit * 1.1);
	ip.cashCost = ingToBuy * ingLimit;
	ip.totalCost = ip.cashCost;
	c.ingredients[0] = ip;
	if (!useNpc && ingToBuy > 0 && !(fxLiveMallPrice contains ing)) fxLiveMallPrice[ing] = ingLimit;
	return c;
}

void resetFixture() {
	clear(smmDTestProps);
	clear(smmDFCTestNotes);
	clear(smmDFCTestCandidates);
	clear(smmDFCTestPassLookupLog);
	clear(fxInv);
	clear(fxProtected);
	clear(fxLiveMallPrice);
	clear(fxBuyFailItem);
	clear(fxCreatableFailItem);
	clear(fxSelloutAfterBuy);
	smmDTaskProblem = "";
	fxAdv = 100;
	fxInigos = 0;
	fxMeat = 1000000;
	fxBudget = 50000;
	fxCreateCalls = 0;
	fxBuyMallCalls = 0;
	fxBuyNpcCalls = 0;
	fxMallPriceCalls = 0;
	fxFailMode = "";
	fxSawNonIdArg = false;
	fxLookupsPerCreate = 0;
	smmDSet("smm.daily.freeCrafts", "on");
	smmDSet("smm.daily.runner", "true");
	smmDSet("_garboCompleted", "true");
	smmDTestSecondsToRollover = 121;
	smmDSet("smm.daily.freeCraftsMinProfit", "500");
	smmDSet("smm.daily.freeCraftsMaxLookups", "40");
	smmDSet("smm.daily.freeCraftsMaxIngredientCost", "100000");
	smmDSet("smm.daily.meatReserve", "100000");
}

void testExecutionLoop() {
	smmDTestMode = true;
	smmDFCTestIo = "fxIo";
	smmDFCTestPoolsOverride = true;
	smmDFCTestCandidatesOverride = true;

	// Case 1: Multi-pass happy path across COOKING, MIXING, and GENERAL pools
	resetFixture();
	smmDFCTestPools = smmDFCPoolsFrom(true, 4, true, 2, true, 2, true, 4, false, 0, false, 0);
	// 1 cookbookbat + 1 elfGuard (2 COOKING), 1 oldSchool (1 MIXING), 1 rapid (1 GENERAL) = 4 total
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 1000, 4000.0, $item[glass of goat's milk], 1, 1, 1000, false);
	smmDFCTestCandidates[1] = makeCand($item[rockin' wagon], kSmmDFCModeMixing, 1, 500, 2000.0, $item[bottle of vodka], 1, 1, 500, false);
	smmDFCTestCandidates[2] = makeCand($item[chrome sword], kSmmDFCModeGeneral, 1, 2000, 5000.0, $item[chrome ore], 1, 1, 2000, false);

	smmDFenceFileOverride = "smm-daily-craft-ready-test.txt";
	same(smmDFCReady(), "", "free.crafts is ready when pools remain");
	check(smmDSettings["freeCrafts"].fallback == "report" && smmDSettings["retireLegacyFreeCrafting"].fallback == "false", "safe defaults");
	check(smmDFCNormalizeMode("") == "report" && smmDFCNormalizeMode(" on ") == "report" && smmDFCNormalizeMode("typo") == "report", "fail closed");
	SmmDFenceInspect clearFence = smmDFenceInspect();
	check(clearFence.ok && smmDFCReadyFrom("report", false, clearFence, 0, 86400, 1, "", true) != "", "unknown rollover refused");
	smmDTestSecondsToRollover = 120;
	check(smmDFCReady().contains_text("rollover"), "120 seconds is too late");
	smmDTestSecondsToRollover = 121;
	smmDFenceFileOverride = "smm-daily-craft-fence-test.txt";
	SmmDFenceState [int] fixture;
	fixture[1].player = my_id().to_int();
	fixture[1].generation = 1;
	fixture[1].seal = "complete-v1";
	fixture[1].fenced = "2:1";
	check(map_to_file(fixture, smmDFenceBackupFile()), "write isolated backup fixture");
	fixture[1].seal = "partial";
	check(map_to_file(fixture, smmDFenceFile()) && smmDFenceInspect().active, "valid backup protects items after incomplete primary");
	fixture[1].seal = "complete-v1";
	fixture[1].fenced = "";
	check(map_to_file(fixture, smmDFenceFile()) && smmDFenceInspect().corrupt, "conflicting equal generations block status");
	smmDFenceStatus();
	check(smmDGet(kSmmDHaltKindKey) == "" && !smmDFenceLoaded, "inspection never halts or loads recovery state");
	smmDFenceFileOverride = "smm-daily-craft-ready-test.txt";
	smmDSet(kSmmDFencedKey, "broken");
	check(smmDFenceInspect().corrupt && smmDFCReady() != "" && smmDGet(kSmmDHaltKindKey) == "", "corrupt status does not halt");
	smmDSet(kSmmDFencedKey, "2:1");
	check(smmDFenceInspect().active && smmDFCReady() != "", "active fence blocks");
	smmDSet(kSmmDFencedKey, "");
	smmDSet("_garboCompleted", "");
	check(smmDFCReady().contains_text("garbo"), "buy lanes wait for garbo");
	smmDFCTestCandidates[0].cashCost = 0;
	same(smmDFCReady(), "", "owned lane survives garbo gate");
	smmDFCTestPools.blockedGeneral = true;
	check(smmDFCReady().contains_text("incompatible"), "interceptor precedes garbo diagnostic");
	smmDFCTestPools.blockedGeneral = false;
	smmDFCTestCandidates[0].cashCost = 1000;
	smmDSet("_garboCompleted", "true");
	SmmDFCInterceptors x;
	x.cooking = true;
	check(smmDFCIntercepted("Cooking (fancy)", x) && !smmDFCIntercepted("Mixing (fancy)", x), "cooking intercept only");
	x.smithing = true;
	check(smmDFCIntercepted("Meatsmithing", x) && smmDFCIntercepted("Meatsmithing (not Innabox)", x), "both smithing methods intercepted");
	check(!smmDFCIntercepted("Jewelry-making pliers", x) && !smmDFCIntercepted("Mixing (fancy)", x), "smithing charges leave jewelry and mixing eligible");
	x.general = true;
	check(smmDFCIntercepted("Mixing (fancy)", x) && smmDFCIntercepted("Jewelry-making pliers", x), "general intercept covers mixing and jewelry");

	SmmDFCResult r1 = smmDFCProcess("free.crafts", true);
	check(r1.crafted == 4 && !r1.stoppedOnMismatch && r1.problem == "",
		"crafted all 4 remaining pool charges cleanly: got crafted=" + r1.crafted + " problem=" + r1.problem);
	check(fxInv[$item[milk of magnesium]] == 6, "COOKING pass spent Cookbookbat + Elf Guard on 2x3 milk of magnesium");
	check(fxInv[$item[rockin' wagon]] == 1, "MIXING pass spent Old-School on 1 rockin' wagon");
	check(fxInv[$item[chrome sword]] == 1, "GENERAL pass spent Rapid Prototyping on highest-profit chrome sword");
	check(smmDFCTotalRemaining(smmDFCTestPools) == 0, "all pools reached 0");
	check(smmDFCReady().contains_text("no daily free-craft charges"), "free.crafts reports done once all pools reach 0");
	smmDSet("smm.daily.freeCraftsMaxZeroTurn", "1");
	check(smmDFCReady().contains_text("no daily free-craft charges"), "no zero-turn route keeps the done reason");
	foreach ing in $items[full meat tank,cog and sprocket assembly,meat paste] {
		fxInv[ing] = 1;
		smmDFCTestHistorical[ing] = 10;
	}
	same(smmDFCReady(), "", "zero-turn report runs without finite charges");
	int calls = fxCreateCalls;
	SmmDFCResult screened = smmDFCProcess("free.crafts", false);
	check(screened.crafted == 0 && fxCreateCalls == calls && screened.note.contains_text("zero-turn report"), "report only with no finite charges");
	check(smmDFCReady().contains_text("no daily free-craft charges"), "zero-turn report runs once a day");
	smmDSet(kSmmDFCZeroReportKey, "yesterday");
	same(smmDFCReady(), "", "zero-turn report returns on a new day");
	// A due report must not carry a finite buy lane past the garbo gate.
	int rapidBefore = smmDFCTestPools.rapid;
	smmDFCTestPools.rapid = 1;
	check(smmDFCHasAnyFeasibleLane(smmDFCTestPools, true) && !smmDFCHasAnyFeasibleLane(smmDFCTestPools, false), "fixture has only a finite buy lane");
	smmDSet("_garboCompleted", "");
	same(smmDFCReady(), "", "report is due while buys wait for garbo");
	int buys = fxBuyNpcCalls + fxBuyMallCalls;
	screened = smmDFCProcess("free.crafts", false);
	check(screened.note.contains_text("zero-turn report only") && fxCreateCalls == calls && fxBuyNpcCalls + fxBuyMallCalls == buys, "report stops before the gated finite lane");
	check(smmDFCReady().contains_text("garbo"), "finite lane still waits for garbo after the report");
	smmDSet("_garboCompleted", "true");
	smmDFCTestPools.rapid = rapidBefore;
	smmDSet(kSmmDFCZeroReportKey, "");
	SmmDFCZeroRoute alternate;
	item original = to_item(41);
	item substitute = to_item(81);
	alternate.external[original] = 1;
	fxInv[original] = 1;
	fxInv[substitute] = 2;
	check(smmDFCZeroResolve(alternate) && alternate.external[substitute] == 1 && !(alternate.external contains original), "plentiful alternative uses fixture stock");
	fxInv[original] = 2;
	check(!smmDFCZeroResolve(alternate), "tied alternatives are omitted");
	remove fxInv[original];
	remove fxInv[substitute];
	int finiteCount = count(smmCraftRecipes);
	smmCraftInputs($item[meat engine]);
	check(count(smmCraftRecipes) == finiteCount, "missing product lookup leaves the finite table intact");
	clear(smmDFCTestHistorical);
	smmDSet("smm.daily.freeCraftsMaxZeroTurn", "0");
	check(!fxSawNonIdArg, "all smmDFCIo item calls pass numeric item IDs rather than item names");

	// Case 1b: Failed candidate is excluded so pass falls through to alternative AND GENERAL does not retry it
	resetFixture();
	smmDFCTestPools = smmDFCPoolsFrom(true, 4, false, 0, false, 0, true, 4, false, 0, false, 0); // 1 cookbookbat + 1 rapid
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 1000, 6000.0, $item[glass of goat's milk], 1, 1, 1000, false);
	smmDFCTestCandidates[1] = makeCand($item[hot hi mein], kSmmDFCModeCooking, 1, 500, 3000.0, $item[dry noodles], 1, 1, 500, false);
	fxBuyFailItem[$item[glass of goat's milk]] = true; // top COOKING candidate fails acquisition
	SmmDFCResult r1b = smmDFCProcess("free.crafts", true);
	check(r1b.crafted == 2 && fxInv[$item[hot hi mein]] == 2 && fxInv[$item[milk of magnesium]] == 0,
		"failed candidate is excluded across passes while fallback hot hi mein fills both COOKING and GENERAL: crafted=" + r1b.crafted);
	check(fxBuyMallCalls == 3, "failed top candidate attempted once, never retried in GENERAL (1 failed + 2 fallback buys): got " + fxBuyMallCalls);

	// Case 1c: creatable_free=false excludes candidate without calling create() and falls through to alternative
	resetFixture();
	smmDFCTestPools = smmDFCPoolsFrom(true, 4, false, 0, false, 0, false, 0, false, 0, false, 0);
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 0, 6000.0, $item[glass of goat's milk], 1, 0, 0, false);
	smmDFCTestCandidates[1] = makeCand($item[hot hi mein], kSmmDFCModeCooking, 1, 0, 3000.0, $item[dry noodles], 1, 0, 0, false);
	fxInv[$item[glass of goat's milk]] = 5;
	fxInv[$item[dry noodles]] = 5;
	fxCreatableFailItem[$item[milk of magnesium]] = true;
	SmmDFCResult r1c = smmDFCProcess("free.crafts", true);
	check(r1c.crafted == 1 && fxInv[$item[hot hi mein]] == 1 && fxInv[$item[milk of magnesium]] == 0,
		"creatable_free=false skips candidate without calling create() and crafts fallback");

	// Case 1d: Multi-iteration per-pass Pricegun lookup preservation (COOKING cannot drain MIXING/GENERAL reserve)
	resetFixture();
	smmDSet("smm.daily.freeCraftsMaxLookups", "12");
	smmDFCTestPools = smmDFCPoolsFrom(true, 3, false, 0, true, 2, true, 4, false, 0, false, 0); // 2 COOKING, 1 MIXING, 1 GENERAL
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 0, 4000.0, $item[glass of goat's milk], 1, 0, 0, false);
	smmDFCTestCandidates[1] = makeCand($item[rockin' wagon], kSmmDFCModeMixing, 1, 0, 2000.0, $item[bottle of vodka], 1, 0, 0, false);
	smmDFCTestCandidates[2] = makeCand($item[chrome sword], kSmmDFCModeGeneral, 1, 0, 5000.0, $item[chrome ore], 1, 0, 0, false);
	fxInv[$item[glass of goat's milk]] = 5;
	fxInv[$item[bottle of vodka]] = 5;
	fxInv[$item[chrome ore]] = 5;
	fxLookupsPerCreate = 4; // simulate COOKING iteration 1 consuming all 4 of its passBudget
	int savedPgReqs = smmPGRequests;
	SmmDFCResult r1d = smmDFCProcess("free.crafts", true);
	smmPGRequests = savedPgReqs;
	check(count(smmDFCTestPassLookupLog) >= 7, "multi-iteration lookup log recorded initial selects + pre-buy output refresh re-selects");
	same(smmDFCTestPassLookupLog[0], "COOKING:4", "COOKING iteration 1 receives passBudget=4 (reserving 4 MIXING + 4 GENERAL)");
	same(smmDFCTestPassLookupLog[1], "COOKING:4", "COOKING post-refresh re-select retains passBudget=4");
	same(smmDFCTestPassLookupLog[2], "COOKING:0", "COOKING craft 2 receives 0 remaining passBudget instead of re-slicing reserve");
	same(smmDFCTestPassLookupLog[3], "MIXING:4", "MIXING pass preserves its 4 lookups");
	same(smmDFCTestPassLookupLog[5], "GENERAL:4", "GENERAL pass preserves its 4 lookups after COOKING and MIXING");

	// Case 1e: Pre-buy live mall_price refresh catches drifted ingredient 2 BEFORE buying ingredient 1 (0 Meat stranded)
	resetFixture();
	smmDFCTestPools = smmDFCPoolsFrom(true, 4, false, 0, false, 0, false, 0, false, 0, false, 0); // 1 COOKING
	SmmDFCCandidate multi = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 2000, 6000.0, $item[glass of goat's milk], 1, 1, 1000, false);
	SmmDFCIngredientPlan ing2;
	ing2.it = $item[scrumptious reagent];
	ing2.needed = 1;
	ing2.useOwned = 0;
	ing2.toBuy = 1;
	ing2.useNpc = false;
	ing2.buyLimit = 1000;
	ing2.priceCap = 1100;
	ing2.cashCost = 1000;
	ing2.totalCost = 1000.0;
	multi.ingredients[1] = ing2;
	fxLiveMallPrice[$item[glass of goat's milk]] = 1000;
	fxLiveMallPrice[$item[scrumptious reagent]] = 1500; // drifted over priceCap 1100!
	smmDFCTestCandidates[0] = multi;
	smmDFCTestCandidates[1] = makeCand($item[hot hi mein], kSmmDFCModeCooking, 1, 500, 3000.0, $item[dry noodles], 1, 1, 500, false);
	SmmDFCResult r1e = smmDFCProcess("free.crafts", true);
	check(r1e.crafted == 1 && fxInv[$item[hot hi mein]] == 1 && fxInv[$item[glass of goat's milk]] == 0
		&& r1e.totalCashSpent == 500,
		"pre-buy live refresh catches drifted ingredient 2 before buying ingredient 1 (0 stranded, fallback crafted): cash=" + r1e.totalCashSpent);

	// Case 1f: Pre-buy live mall_price slight upward drift (+5 Meat, still under cap) updates buyLimit and crafts without blacklisting
	resetFixture();
	smmDFCTestPools = smmDFCPoolsFrom(true, 4, false, 0, false, 0, false, 0, false, 0, false, 0);
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 1000, 4000.0, $item[glass of goat's milk], 1, 1, 1000, false);
	fxLiveMallPrice[$item[glass of goat's milk]] = 1005; // +5 drift, still <= priceCap 1100
	SmmDFCResult r1f = smmDFCProcess("free.crafts", true);
	check(r1f.crafted == 1 && fxInv[$item[milk of magnesium]] == 3 && r1f.totalCashSpent == 1005,
		"slight live mall_price drift (+5 under cap) re-selects and crafts at live quote 1005: crafted=" + r1f.crafted + " cash=" + r1f.totalCashSpent);

	// Case 1f2: Pre-buy live output mall_price crash detected BEFORE buying inputs (0 stranded inputs, fallback crafted)
	resetFixture();
	smmDFCTestPools = smmDFCPoolsFrom(true, 4, false, 0, false, 0, false, 0, false, 0, false, 0);
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 1, 2000, 4000.0, $item[glass of goat's milk], 1, 1, 2000, false);
	fxLiveMallPrice[$item[milk of magnesium]] = 1500; // live output price dropped below 2000 input cost!
	smmDFCTestCandidates[1] = makeCand($item[hot hi mein], kSmmDFCModeCooking, 1, 500, 3000.0, $item[dry noodles], 1, 1, 500, false);
	SmmDFCResult r1f2 = smmDFCProcess("free.crafts", true);
	check(r1f2.crafted == 1 && fxInv[$item[hot hi mein]] == 1 && fxInv[$item[glass of goat's milk]] == 0
		&& r1f2.totalCashSpent == 500,
		"live output mall_price crash rejected before buying inputs (0 stranded, fallback crafted): cash=" + r1f2.totalCashSpent);

	// Case 1f3: 100% Museum-retained output live mall_price drop detected BEFORE buying inputs (Codex P2 PRRT_kwDOGsSmvs7JZO1V)
	resetFixture();
	smmDFCTestPools = smmDFCPoolsFrom(true, 4, false, 0, false, 0, false, 0, false, 0, false, 0);
	SmmDFCCandidate museumOnly = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 1, 10000, 10000.0, $item[glass of goat's milk], 1, 1, 10000, false);
	museumOnly.museumDirect = 1;
	museumOnly.museumReplacementPrice = 20000;
	museumOnly.resaleUnitPrice = 0; // 100% Museum-retained, 0 resale
	museumOnly.outputValue = 20000.0;
	fxLiveMallPrice[$item[milk of magnesium]] = 1000; // live replacement price dropped to 1000 (< 10000 input cost!)
	smmDFCTestCandidates[0] = museumOnly;
	smmDFCTestCandidates[1] = makeCand($item[hot hi mein], kSmmDFCModeCooking, 1, 500, 3000.0, $item[dry noodles], 1, 1, 500, false);
	SmmDFCResult r1f3 = smmDFCProcess("free.crafts", true);
	check(r1f3.crafted == 1 && fxInv[$item[hot hi mein]] == 1 && fxInv[$item[glass of goat's milk]] == 0
		&& r1f3.totalCashSpent == 500,
		"100% Museum-retained output live replacement price crash rejected before buying inputs (0 stranded, fallback crafted): cash=" + r1f3.totalCashSpent);

	// Case 1f4: Post-buy mall sellout (postMp == 0) stays cached at 0 so batch 2 switches to fallback without retrying sold-out ingredient
	resetFixture();
	smmDFCTestPools = smmDFCPoolsFrom(true, 3, false, 0, false, 0, false, 0, false, 0, false, 0); // 2 COOKING
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 1000, 6000.0, $item[glass of goat's milk], 1, 1, 1000, false);
	smmDFCTestCandidates[1] = makeCand($item[hot hi mein], kSmmDFCModeCooking, 1, 500, 3000.0, $item[dry noodles], 1, 1, 500, false);
	fxSelloutAfterBuy[$item[glass of goat's milk]] = true;
	SmmDFCResult r1f4 = smmDFCProcess("free.crafts", true);
	check(r1f4.crafted == 2 && fxInv[$item[milk of magnesium]] == 3 && fxInv[$item[hot hi mein]] == 1 && fxBuyMallCalls == 2,
		"post-buy sellout (postMp == 0) stays cached at 0 and batch 2 crafts fallback without retrying sold-out buy: crafted=" + r1f4.crafted + " buys=" + fxBuyMallCalls);

	// Case 1g: Inigo's >= 5 turns defers free.crafts cleanly without setting skipped marker
	resetFixture();
	fxInigos = 5;
	smmDFCTestPools = smmDFCPoolsFrom(true, 4, false, 0, false, 0, false, 0, false, 0, false, 0);
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 0, 4000.0, $item[glass of goat's milk], 1, 0, 0, false);
	SmmDFCResult r1g = smmDFCProcess("free.crafts", true);
	check(r1g.crafted == 0 && fxCreateCalls == 0,
		"Inigo's >= 5 turns defers free.crafts without crafting or setting daily skipped marker");

	// Case 1h: Buy-fenced run does not set a terminal skip so later unfenced run can still execute
	resetFixture();
	smmDSet(kSmmDBuyFenceKey, "active");
	smmDFCTestPools = smmDFCPoolsFrom(true, 4, false, 0, false, 0, false, 0, false, 0, false, 0);
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 1000, 4000.0, $item[glass of goat's milk], 1, 1, 1000, false);
	SmmDFCResult r1h = smmDFCProcess("free.crafts", true);
	check(r1h.crafted == 0 && smmDFCReady() != "", "buy fence blocks a purchase-only lane");
	smmDSet(kSmmDBuyFenceKey, "");
	same(smmDFCReady(), "", "lifting the fence restores readiness");

	// Case 2: Counter mismatch fails closed immediately without looping and still records cash spent
	resetFixture();
	smmDFCTestPools = smmDFCPoolsFrom(true, 0, false, 0, false, 0, false, 0, false, 0, false, 0);
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 1000, 4000.0, $item[glass of goat's milk], 1, 1, 1000, false);
	fxFailMode = "counter_stall";
	SmmDFCResult r2 = smmDFCProcess("free.crafts", true);
	check(r2.stoppedOnMismatch && r2.crafted == 0 && fxCreateCalls == 1 && r2.totalCashSpent == 1000,
		"counter mismatch stops immediately after 1 craft without looping and records actual cash spent: calls=" + fxCreateCalls + " cash=" + r2.totalCashSpent);
	check(smmDGet(kSmmDFCMismatchKey) == smmDEpoch(), "mismatch records daily halt marker");
	check(smmDFCReady() != "", "free.crafts refuses to rerun after mismatch");

	// Case 2b: Excess inventory production triggers exact-delta mismatch halt
	resetFixture();
	smmDFCTestPools = smmDFCPoolsFrom(true, 0, false, 0, false, 0, false, 0, false, 0, false, 0);
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 1, 1000, 4000.0, $item[glass of goat's milk], 1, 1, 1000, false);
	fxFailMode = "excess_inv";
	SmmDFCResult r2b = smmDFCProcess("free.crafts", true);
	check(r2b.stoppedOnMismatch && fxCreateCalls == 1 && r2b.problem.contains_text("inventory delta mismatch")
		&& smmDGet(kSmmDFCMismatchKey) == smmDEpoch(),
		"excess inventory production triggers mismatch halt and records daily halt marker");

	foreach failure in $strings[missing_input, false_meat, alternative, new_hold] {
		resetFixture();
		smmDFCTestPools = smmDFCPoolsFrom(true, 4, false, 0, false, 0, false, 0, false, 0, false, 0);
		fxInv[$item[ketchup]] = 1;
		fxInv[$item[catsup]] = 2;
		smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 1, 1000, 4000.0, $item[ketchup], 2, 1, 1000, false);
		fxFailMode = failure;
		SmmDFCResult drift = smmDFCProcess("free.crafts", true);
		if (failure == "new_hold") check(fxBuyMallCalls == 1 && fxCreateCalls == 0, "new hold prevents consumption");
		else check(drift.stoppedOnMismatch && fxCreateCalls == 1 && (failure == "false_meat"
			? drift.problem.contains_text("Meat") && drift.problem.contains_text("returned false")
			: drift.problem.contains_text("ingredient delta")), "full postcondition on " + failure + ": " + drift.problem);
	}

	// Case 3: Paid adventure spent fails closed immediately
	resetFixture();
	smmDFCTestPools = smmDFCPoolsFrom(true, 0, false, 0, false, 0, false, 0, false, 0, false, 0);
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 1000, 4000.0, $item[glass of goat's milk], 1, 1, 1000, false);
	fxFailMode = "adv_spent";
	SmmDFCResult r3 = smmDFCProcess("free.crafts", true);
	check(r3.stoppedOnMismatch && fxCreateCalls == 1 && r3.problem.contains_text("paid adventures"),
		"paid adventure loss stops immediately after 1 craft");

	// Case 4: Pre-craft ingredient protection refuses consuming protected copies and does not mark day skipped
	resetFixture();
	smmDFCTestPools = smmDFCPoolsFrom(true, 0, false, 0, false, 0, false, 0, false, 0, false, 0);
	fxInv[$item[glass of goat's milk]] = 5;
	fxProtected[$item[glass of goat's milk]] = 5; // all 5 protected by Museum / keepItem
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 0, 4000.0, $item[glass of goat's milk], 1, 0, 0, false);
	SmmDFCResult r4 = smmDFCProcess("free.crafts", true);
	check(r4.crafted == 0 && fxCreateCalls == 0,
		"pre-craft guard refuses craft when owned ingredient copies are protected and leaves skipped unset");

	// Case 4b: Museum candidate below freeCraftsMinProfit is rejected
	resetFixture();
	smmDFCTestPools = smmDFCPoolsFrom(true, 0, false, 0, false, 0, false, 0, false, 0, false, 0);
	SmmDFCCandidate lowMuseum = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 1, 0, 100.0, $item[glass of goat's milk], 1, 0, 0, false);
	lowMuseum.museumDirect = 1;
	smmDFCTestCandidates[0] = lowMuseum;
	SmmDFCResult r4b = smmDFCProcess("free.crafts", true);
	check(r4b.crafted == 0 && fxCreateCalls == 0,
		"positive Museum candidate below freeCraftsMinProfit (100 < 500) is rejected");

	// Case 5: Budget exhaustion stops before exceeding smmSpendBudget()
	resetFixture();
	fxBudget = 1500; // enough for 1 craft at 1000, not 2
	smmDFCTestPools = smmDFCPoolsFrom(true, 0, false, 0, false, 0, false, 0, false, 0, false, 0);
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 1000, 4000.0, $item[glass of goat's milk], 1, 1, 1000, false);
	SmmDFCResult r5 = smmDFCProcess("free.crafts", true);
	check(r5.crafted == 1 && fxBudget == 500, "stops cleanly once remaining smmSpendBudget() cannot fund another craft");

	// Case 6: report mode joins all active passes into res.note without buying/crafting, and off mode blocks
	resetFixture();
	smmDSet("smm.daily.freeCrafts", "report");
	smmDFCTestPools = smmDFCPoolsFrom(true, 4, false, 0, true, 2, true, 4, false, 0, false, 0);
	smmDFCTestCandidates[0] = makeCand($item[milk of magnesium], kSmmDFCModeCooking, 3, 1000, 4000.0, $item[glass of goat's milk], 1, 1, 1000, false);
	smmDFCTestCandidates[1] = makeCand($item[rockin' wagon], kSmmDFCModeMixing, 1, 500, 2000.0, $item[bottle of vodka], 1, 1, 500, false);
	smmDFCTestCandidates[2] = makeCand($item[chrome sword], kSmmDFCModeGeneral, 1, 2000, 5000.0, $item[chrome ore], 1, 1, 2000, false);
	smmDSet("smm.daily.dryRun", "true");
	check(smmDFCProcess("free.crafts", true).crafted == 0, "daily dry-run forces reporting");
	smmDSet("smm.daily.dryRun", "false");
	smmSpendTestMode = true;
	smmSpendTestDryRun = true;
	check(smmDFCProcess("free.crafts", true).crafted == 0, "spending dry-run forces reporting");
	smmSpendTestDryRun = false;
	smmSpendTestMode = false;
	foreach setting in $strings[on, typo, act, report] {
		smmDSet("smm.daily.freeCrafts", setting);
		clear(smmDFCTestNotes);
		SmmDFCResult locked = smmDFCExecute("free.crafts");
		if (setting == "act") check(smmDFCTestNotes[0].contains_text("act is locked"), "explicit lock diagnostic");
		check(locked.crafted == 0 && fxBuyNpcCalls + fxBuyMallCalls + fxCreateCalls == 0 && !smmMuseumCacheOnly, "locked and cache restored: " + setting);
	}
	smmDSet("smm.daily.freeCrafts", "report");
	SmmDFCResult r6 = smmDFCExecute("free.crafts");
	check(r6.crafted == 0 && fxCreateCalls == 0 && fxBuyMallCalls == 0
		&& r6.note.contains_text("report [COOKING]:")
		&& r6.note.contains_text("report [MIXING]:")
		&& r6.note.contains_text("report [GENERAL]:"),
		"report mode joins all active passes into res.note without buying or crafting: got '" + r6.note + "'");

	// Case 6b: report mode with 0 profitable candidates still logs a note
	resetFixture();
	smmDSet("smm.daily.freeCrafts", "report");
	smmDFCTestPools = smmDFCPoolsFrom(true, 4, false, 0, false, 0, false, 0, false, 0, false, 0);
	SmmDFCResult r6b = smmDFCExecute("free.crafts");
	check(r6b.note.contains_text("report: no profitable") && count(smmDFCTestNotes) == 1,
		"report mode with 0 candidates still logs a diagnostic note");

	resetFixture();
	smmDSet("smm.daily.freeCrafts", "off");
	check(smmDFCReady().contains_text("off"), "off mode blocks execution");

	smmDFCTestPoolsOverride = false;
	smmDFCTestCandidatesOverride = false;
	smmDFCTestIo = "";
	smmDFenceFileOverride = "";
	smmDTestMode = false;
}

void testTaskRegistration() {
	check(smmDTaskIndex contains "free.crafts", "free.crafts is registered in smmDTasks");
	int idx = smmDTaskIndex["free.crafts"];
	check(smmDTasks[idx].phase == 7, "free.crafts is registered in Phase 7 (close)");
	check(idx > smmDTaskIndex["close.book"] && idx < smmDTaskIndex["close.store"],
		"free.crafts runs after close.book and before close.store");
}

void testMarket() {
	check(kSmmDPGCraftReleasedKey == kSmmPGCraftReleasedKey, "engine and standalone tier share the release key");
	check(smmDFCLaneEnd(30, 0) == 12 && smmDFCLaneEnd(30, 1) == 21 && smmDFCLaneEnd(30, 2) == 30, "cumulative lookup lanes");
	check(smmDFCResaleCapacity(13, 0, 30, 0.15, 1) == 0 && smmDFCResaleCapacity(14, 0, 30, 0.15, 1) > 0
		&& smmDFCResaleCapacity(140, 0, 0, 0.15, 1) == 0 && smmDFCResaleCapacity(140, 0, 30, 0, 1) == 0
		&& smmDFCResaleCapacity(140, 45, 30, 0.15, 1) == 0, "resale volume, horizon, share and stock guards");
	SmmDFCPools p;
	p.oldSchool = 1;
	p.rapid = 1;
	p.cookbookbat = 5;
	float fractional = smmDFCResaleCapacity(140, 44, 30, 0.15, 3);
	check(fractional > 0.33 && fractional < 0.34, "fractional daily charges with one remaining sale and triple yield");
	SmmDFCScreen [int] rows;
	rows[0] = new SmmDFCScreen($item[teflon spatula], kSmmDFCModeGeneral, 1, 36805, 1, 12900, false);
	rows[1] = new SmmDFCScreen($item[Jarlsberg's key lime pie], kSmmDFCModeCooking, 1, 1588, 1, (166 - 7) * 3433, false);
	rows[2] = new SmmDFCScreen($item[basic meat helmet], kSmmDFCModeGeneral, 0, 605, 1, 0, false);
	rows[3] = new SmmDFCScreen($item[gimlet], kSmmDFCModeMixing, 2, 540, 3, 0, false);
	SmmDFCModel all = smmDFCModelFrom(rows, p, 15, 1, true);
	check(all.unknown && all.fill == 558747 && all.used == 6, "one-time fills plus unknown gaps");
	SmmDFCModel ranked = smmDFCModelFrom(rows, p, 0, 2, false);
	check(!ranked.unknown && ranked.fill == 0 && ranked.net == 1080 && ranked.used == 2, "verified ranks only, cooking cannot fund mixing");
	check(smmDFCModelFrom(rows, p, 0, 3, false).used == 0, "first-only model excludes top ten");
	smmPGFixtureMode = true;
	smmPGFileOverride = "zz_craft_prices.txt";
	smmPGDateOverride = "20261227";
	smmDFCDigestFileOverride = "zz_craft_digest.txt";
	smmPricegunSetContext("craft");
	clear(smmPGTestProps);
	smmPGLoad();
	clear(smmPGResponses);
	clear(smmPGFailed);
	SmmDFCQuote [int] quotes;
	item [int] products;
	products[0] = $item[gimlet];
	products[1] = $item[teflon spatula];
	boolean [item] projects;
	foreach i, it in products smmPGFixture[it] = '{"itemId":' + it.to_int() + '}';
	int start = smmPGRequests;
	smmPGTestProps[kSmmPGRequestsKey] = (kSmmPGDailyRequests - kSmmPGFinishMaxReserve - kSmmPGAuditDefaultReserve - 1).to_string();
	smmDFCDiscover(quotes, products, projects, 40, 100);
	check(smmPGRequests == start + 1 && quotes[0].cursor == 1 && smmPGTierUsedToday(kSmmPGCraftUsedKey) == 1, "one admitted lookup preserves the first denied product");
	check(!smmMuseumPauseHoldsFrom("top10", 7, 166) && !smmDFCPostFillHold("", 7, 166), "pre-fill and unpaused listings allowed");
	quotes[products[0].to_int()].blocked = smmDFCPostFillHold("top10", 7, 166);
	quotes[0].general = 5;
	quotes[0].blockedSmith = true;
	quotes[0].inconsistent = true;
	quotes[0].blockedGeneral = true;
	quotes[0].playerClass = "Turtle Tamer";
	quotes[products[0].to_int()].winner = true;
	quotes[products[0].to_int()].mode = kSmmDFCModeMixing;
	check(map_to_file(quotes, smmDFCDigestFile()), "persist digest");
	clear(quotes);
	smmPGDateOverride = "20261228";
	clear(smmPGTestProps);
	smmPGLoad();
	check(file_to_map(smmDFCDigestFile(), quotes) && quotes[0].cursor == 1, "restore cursor tomorrow");
	// Ingredient cash (#760) survives a save, and a digest saved before it still loads.
	quotes[0].cash = 321;
	map_to_file(quotes, "zz_craft_digest_cash.txt");
	SmmDFCQuote [int] reread;
	check(file_to_map("zz_craft_digest_cash.txt", reread) && reread[0].cash == 321 && reread[0].cursor == 1, "ingredient cash is saved in the digest");
	buffer oldRows;
	foreach i, line in split_string(file_to_buffer("zz_craft_digest_cash.txt").to_string(), "\r?\n")
		if (line.last_index_of("\t") > 0) oldRows.append(line.substring(0, line.last_index_of("\t")) + "\n");
	buffer_to_file(oldRows, "zz_craft_digest_old.txt");
	clear(reread);
	check(file_to_map("zz_craft_digest_old.txt", reread) && reread[0].cash == 0 && reread[0].cursor == 1 && reread[0].blockedSmith && count(reread) == count(quotes), "a digest without the cash column still loads");
	quotes[0].cash = 0;
	SmmDFCScreen [int] paused;
	paused[0] = rows[1];
	paused[0].blocked = quotes[products[0].to_int()].blocked;
	foreach extra in $ints[0,15] {
		SmmDFCModel held = smmDFCModelFrom(paused, p, extra, 1, true);
		check(held.used == 0 && held.net == 0 && held.fill == 0, "post-fill listing pause survives replay with extra charges " + extra);
	}
	SmmDFCPools replay = smmDFCReplayPools(quotes[0]);
	check(replay.inconsistent && replay.blockedSmith && replay.blockedGeneral && smmDFCModelFrom(rows, replay, 15, 1, true).used == 0, "pool blocks survive digest replay");
	replay.inconsistent = false;
	replay.blockedGeneral = false;
	SmmDFCScreen [int] smith;
	smith[0] = rows[0];
	check(smmDFCModelFrom(smith, replay, 0, 1, true).used == 0, "smith block also excludes general charges");
	smmDFCExpireWinners(quotes, 101, "Sauceror");
	check(!quotes[products[0].to_int()].winner, "different class drops priority");
	clear(quotes);
	file_to_map(smmDFCDigestFile(), quotes);
	smmDFCExpireWinners(quotes, 114, "Turtle Tamer");
	check(!quotes[products[0].to_int()].winner, "old winner expires even for the same class");
	smmDFCDiscover(quotes, products, projects, 1, 101);
	check(quotes[products[0].to_int()].day == 100 && quotes[products[1].to_int()].day == 101 && smmPGRequests == start + 2, "discovery continues across days");
	smmPGDateOverride = "20261229";
	smmPGLoad();
	item output = products[0];
	smmPGFixture[output] = '{"itemId":' + output.to_int() + ',"value":5000,"sales":[{"unitPrice":{"__decimal__":"5000"}}],"history":[{"date":"1970-04-11T00:00:00Z","volume":9}]}';
	foreach ing, qty in smmCraftInputs(output) smmPGFixture[ing] = '{"itemId":' + ing.to_int() + '}';
	remove products[1];
	start = smmPGRequests;
	smmDFCDiscover(quotes, products, projects, 2, 102);
	check(smmPGRequests == start + 1, "nine sales skips resale ingredient requests");
	projects[output] = true;
	smmDFCDiscover(quotes, products, projects, 1, 102);
	check(smmPGRequests == start + 2, "cached output plus one Museum ingredient consumes one lookup");
	// One request each day, cold Pricegun cache and a reloaded digest.
	clear(quotes);
	clear(projects);
	products[1] = $item[teflon spatula];
	smmPGFixture[output] = replace_string(smmPGFixture[output], '"volume":9', '"volume":90');
	int [item] inputs = smmDFCResolvedInputs(output);
	check(count(inputs) >= 2, "multi-ingredient discovery fixture");
	for (int d = 0; d <= count(inputs); d++) {
		smmPGDateOverride = (20270101 + d).to_string();
		clear(smmPGTestProps);
		smmPGLoad();
		start = smmPGRequests;
		smmDFCDiscover(quotes, products, projects, 1, 103 + d);
		check(smmPGRequests == start + 1, "one admitted request on day " + d);
		check(map_to_file(quotes, smmDFCDigestFile()), "save partial rotation");
		clear(quotes);
		check(file_to_map(smmDFCDigestFile(), quotes), "load partial rotation");
	}
	check(quotes[output.to_int()].day == 103 && quotes[0].cursor == 1, "resume inputs before advancing past product");
	foreach ing, qty in inputs check(quotes[ing.to_int()].day > 103, "eventually cover " + ing);
	smmPGFixtureMode = false;
	smmPricegunSetContext("normal");
}

void testTransactions() {
    item it=$item[milk of magnesium];
    string epoch="20000101:0:0";
    string html='<tr id="item_1650"></tr>';
    for i from 1 upto 5 html+='<tr class="graybelow'+(i==3 ? " limited" : "")+'"><td><a href="mallstore.php?whichstore='+i+'&amp;searchitem=1650&amp;searchprice=107">seller</a></td><td class="small stock">100</td><td>Limit 1 / day</td></tr>';
    boolean [int] forbidden;
    forbidden[2]=true;
    SmmCraftStore [int] rows=smmCraftStores(html,it,107,1,forbidden);
    check(count(rows)==2 && rows[0].store==4 && smmCraftOrderQty(rows[0],50,5000)==1,"skip own, blocked, limited stores and honor store cap");
    check(smmCraftOrderQty(rows[0],1,106)==0 && smmCraftOrderQty(rows[0],1,107)==1,"never exceed budget or request");
    check(count(smmCraftStores(html,$item[gimlet],107,1,forbidden))==0,"wrong item rejected");
    // Minimal sanitized fields from r29564 test_mall_buy_not_ronin.html.
    string success='rel="id=1650&s=36&q=0&d=1&g=0&t=1&n=1&m=0&p=0&u=u">You acquire an item: <b>milk of magnesium</b> You spent 107 Meat.';
    SmmCraftReply ok=new SmmCraftReply(success,1,107,107,false);
    foreach constraint in $strings[depth,budget,complete] {
        smmCraftFileOverride="test-craft-order-"+constraint+"-"+now_to_int()+"-"+random(1000000);
        clear(smmCraftFixturePrefs);
        SmmCraftStore [int] limitedRows;
        limitedRows[0]=rows[0];
        if (constraint!="depth") limitedRows[1]=rows[1];
        SmmCraftReply [int] answers;
        answers[0]=ok; answers[1]=ok;
        int [int] attempts;
        SmmSpendReceipt order=smmCraftFixtureOrder(epoch,7,it,2,constraint=="budget" ? 107 : 214,limitedRows,answers,attempts);
        int expectedCopies=constraint=="complete" ? 2 : 1;
        string [string] savedOrder;
        check(!order.freeze && order.status==(expectedCopies==2 ? "filled" : "partial") && order.received==expectedCopies &&
            order.charged==107*expectedCopies && count(attempts)==expectedCopies && smmCraftRead(savedOrder) &&
            savedOrder["op.1.status"]=="filled" && savedOrder["op.1.received"]=="1","aggregate order preserves receipts "+constraint);
    }
    check(!smmCraftParse("r",it,1,107,ok,0).freeze,"matched purchase");
    check(smmCraftParse("r",it,2,107,ok,0).status=="partial","verified partial triggers replan");
    check(smmCraftParse("r",it,1,107,new SmmCraftReply(success,2,214,214,false),0).status=="invariant","overfill");
    check(smmCraftParse("r",it,1,107,new SmmCraftReply(success,1,107,0,false),0).freeze,"log mismatch");
    check(smmCraftParse("r",it,1,107,new SmmCraftReply(success,1,107,107,true),0).freeze,"Mafia error wins");
    check(smmCraftObserve("r",1,107,"rejected",0,0,0,0,0).status=="rejected","definitive rejection");
    check(smmCraftObserve("r",1,107,"rejected",0,1,107,107,0).freeze,"inconsistent rejection");
    foreach scenario in $strings[ok,lost,502,unknown,unparsed,over,crash] {
        smmCraftFileOverride="test-craft-"+now_to_int()+"-"+random(10000000)+"-"+scenario;
        clear(smmCraftFixturePrefs);
        int [int] sent;
        SmmCraftReply [int] replies;
        replies[1]=ok;
        if (scenario=="ok") replies[0]=ok;
        else if (scenario=="over") replies[0]=new SmmCraftReply(success,2,214,214,false);
        else if (scenario!="crash") {
            boolean paid=scenario=="lost" || scenario=="unparsed";
            replies[0]=new SmmCraftReply(scenario=="lost" ? "" : scenario,paid ? 1 : 0,paid ? 107 : 0,0,scenario=="502");
        }
        SmmSpendReceipt result=smmCraftFixtureOrder(epoch,7,it,2,214,rows,replies,sent);
        check(count(sent)==(scenario=="ok" ? 2 : 1) && sent[0]==1,scenario+" bounds and freezes before next store");
        string [string] state;
        check(smmCraftRead(state) && smmCraftBlocked(state)==(scenario!="ok"),scenario+" durable state");
        if (scenario=="lost" || scenario=="unparsed") check(smmCraftFixturePrefs["_smm.spend.spent"]=="107" && smmCraftFixturePrefs["_smm.spend.logAdjustment"]=="-107","signed lost reply booking");
        if (scenario!="ok") {
            smmCraftFixtureOrder(epoch,7,it,2,214,rows,replies,sent);
            check(count(sent)==1,scenario+" no replay");
        } else {
            check(smmCraftFixturePrefs["_smm.spend.spent"]=="214","cumulative receipt");
            check(smmCraftTarget(state,"other","_smm.spend.spent",214,244),"verified intervening expense");
            check(smmCraftHoldTargets(state,"acquire",it,0,0,5,5) && smmCraftHoldTargets(state,"deposit",it,5,5,3,3)
                && smmCraftHoldTargets(state,"deposit",it,5,5,3,3),"transaction identity deduplicates hold release");
            check(smmCraftHoldTargets(state,"second",$item[gimlet],0,0,2,2) && smmCraftSave(state),"second product");
            for crash from 0 upto 5 {
                clear(smmCraftFixturePrefs);
                smmCraftStopAfter=crash;
                smmCraftReplay(state,true);
                smmCraftStopAfter=-1;
                check(smmCraftRead(state) && smmCraftReplay(state,true) && smmCraftReplay(state,true) &&
                    smmCraftFixturePrefs[smmCraftHoldKey(it)]=="3" && smmCraftFixturePrefs[smmCraftMuseumKey(it)]=="3" &&
                    smmCraftFixturePrefs[smmCraftHoldKey($item[gimlet])]=="2" && smmCraftFixturePrefs["_smm.spend.spent"]=="244","restart between writes "+crash);
            }
            smmCraftFixturePrefs["_smm.spend.spent"]="245";
            check(!smmCraftReplay(state,true),"unexplained divergence blocks spend");
            clear(smmCraftFixturePrefs);
            check(smmCraftReplay(state,false) && smmCraftFixturePrefs["_smm.spend.spent"]=="" && smmCraftFixturePrefs[smmCraftHoldKey(it)]=="3","rollover retains only persistent holds");
            string [string] corrupt;
            corrupt["schema"]="v1";
            map_to_file(corrupt,smmCraftFile(true));
            check(!smmCraftRead(state),"reject corrupt redundant copy");
        }
    }
    smmCraftFileOverride="test-craft-baseline-"+now_to_int()+"-"+random(1000000);
    clear(smmCraftFixturePrefs);
    string [string] baselineState;
    check(smmCraftSharedContribution(baselineState,epoch,500,-30),"persist first ordinary contribution");
    int [int] baselineSent;
    SmmCraftReply [int] firstReply;
    firstReply[0]=ok;
    check(!smmCraftFixtureOrder(epoch,7,it,1,107,rows,firstReply,baselineSent).freeze,"craft follows ordinary buy");
    clear(smmCraftFixturePrefs);
    check(smmCraftRead(baselineState) && smmCraftReplay(baselineState,true) && smmCraftReplay(baselineState,true) &&
        smmCraftFixturePrefs["_smm.spend.spent"]=="607" && smmCraftFixturePrefs["_smm.spend.logAdjustment"]=="-30","lost ordinary and craft settings restore from proven baseline");
    smmCraftFileOverride="test-craft-later-"+now_to_int()+"-"+random(1000000);
    clear(smmCraftFixturePrefs);
    int [int] laterSent;
    SmmCraftReply [int] later;
    later[0]=ok;
    SmmSpendReceipt lostSecond=smmCraftFixtureOrder(epoch,7,it,2,214,rows,later,laterSent);
    string [string] pending;
    check(lostSecond.freeze && lostSecond.id=="op.2" && smmCraftRead(pending) && pending["active"]=="op.2" &&
        pending["op.1.status"]=="filled" && smmCraftFixturePrefs["_smm.spend.spent"]=="107","second lost reply never returns first receipt");
    smmCraftFileOverride="test-craft-yield-"+now_to_int()+"-"+random(1000000);
    clear(smmCraftFixturePrefs);
    string [string] ledger;
    string first=smmCraftBegin(ledger,epoch,"free.crafts",2,"create",it,1,0,"baseline","input");
    check(first!="" && smmCraftSettleOutput(ledger,first,it,1,0,0,1,0,false) && smmCraftFixturePrefs[smmCraftHoldKey(it)]=="","sale copy does not raise either hold");
    string second=smmCraftBegin(ledger,epoch,"free.crafts",2,"create",$item[gimlet],3,0,"baseline","input");
    check(second!="" && smmCraftSettleOutput(ledger,second,$item[gimlet],3,1,1,1,120,true),"only direct and retained copies protected");
    clear(smmCraftFixturePrefs);
    check(smmCraftRead(ledger) && smmCraftReplay(ledger,true) && smmCraftReplay(ledger,true) &&
        smmCraftFixturePrefs[smmCraftHoldKey($item[gimlet])]=="2" && smmCraftFixturePrefs[smmCraftMuseumKey($item[gimlet])]=="2" &&
        ledger["product."+epoch+"."+it.to_int()+".completed"]=="1" && ledger["product."+epoch+"."+$item[gimlet].to_int()+".milestoneSpend"]=="120","two products persist across delayed settings save");
    smmCraftFileOverride="";
    clear(smmCraftFixturePrefs);
    string origin=epoch+"/close.spend/7";
    string interrupted="interrupted; outcome unconfirmed";
    same(smmDFCCheckpointAction(origin,epoch,origin,interrupted,true,false,true),"note","exact interruption");
    same(smmDFCCheckpointAction(origin,epoch,origin,interrupted,true,false,false),"manual","unfinished child");
    same(smmDFCCheckpointAction(origin,epoch,origin,"other",true,false,true),"manual","other error");
    same(smmDFCCheckpointAction(origin,epoch,origin+"1",interrupted,true,false,true),"archive","newer attempt");
    same(smmDFCCheckpointAction(origin,epoch,origin,"",true,false,true),"retire","normal END");
    same(smmDFCCheckpointAction(origin,"tomorrow",origin,interrupted,true,false,true),"archive","prior epoch");
    check(smmDFCRetainTarget(false,true,false,30,10,40)==-1 && smmDFCRetainTarget(true,false,false,30,10,40)==30 &&
        smmDFCRetainTarget(true,true,false,30,10,40)==10 && smmDFCRetainTarget(true,true,true,30,10,40)==40,"verified exception only");
    check(smmDFCRestockingPrice(999,1000,1000)==999 && smmDFCRestockingPrice(1001,1000,1000)==1000 &&
        smmDFCRestockingPrice(899,1000,1000)==0 && smmDFCRestockingPrice(1101,1000,1000)==0,"restock and park boundaries");
}

void testLazyInigo() {
    SmmDFCPools pools;
    pools.cookbookbat=3; pools.rapid=1;
    SmmDFCInigoDemand d=new SmmDFCInigoDemand($item[gimlet],kSmmDFCModeMixing,1);
    check(!smmDFCNeedsInigo(d,pools,false),"compatible general charge covers demand");
    d.crafts=2;
    check(smmDFCNeedsInigo(d,pools,false) && !smmDFCNeedsInigo(d,pools,true),"reserve early but cast lazily");
    pools.rapid=0;
    check(smmDFCNeedsInigo(d,pools,true),"cook charges cannot cover mixing");
    pools.tea=1;
    check(!smmDFCNeedsInigo(d,pools,true),"interceptor veto");
    check(!smmCraftTransport("cast"),"unproven transport stays disabled");
    check(smmDFCInigoGear($item[none]) && !smmDFCInigoGear($item[opera mask]) &&
        !smmDFCInigoGear($item[jewel-eyed wizard hat]) && !smmDFCInigoGear($item[replica jewel-eyed wizard hat]) &&
        !smmDFCInigoGear($item[dilapidated wizard hat]),"unsafe cast gear");
    boolean [effect] prior;
    boolean [effect] post;
    prior[$effect[Ode to Booze]]=true;
    post[kDFCInigoEffect]=true;
    check(!smmDFCExactSongs(prior,post),"existing song lost");
    post[$effect[Polka of Plenty]]=true;
    check(!smmDFCExactSongs(prior,post),"equal count replacement");
    post[$effect[Ode to Booze]]=true;
    check(!smmDFCExactSongs(prior,post),"unexpected extra song");
    remove post[$effect[Polka of Plenty]];
    check(smmDFCVerifyInigo(true,prior,post,true,$item[none],15,15,100,100,1,true),"verified single cast");
    check(!smmDFCVerifyInigo(false,prior,post,true,$item[none],15,15,100,100,1,true),"lost reply remains uncertain");
    check(!smmDFCVerifyInigo(true,prior,post,true,$item[none],15,15,100,100,2,true),"duplicate cast");
    check(!smmDFCVerifyInigo(true,prior,post,false,$item[none],15,15,100,100,1,true),"changed gear");
    check(smmDFCExactSongs(prior,post) && smmDFCExactSongs(post,post),"exact union or extension");
    check(!smmDFCExactSongs(prior,prior),"missing Inigo");
}

void testZeroTurn() {
	smmDTestMode = true;
	check(smmDFCZeroLimit() == 0 && !smmCraftTransport("create"), "zero-turn default and transport lock");
	check(smmCraftLoadZero() && count(smmCraftZero) == 690, "distinct zero-turn products");
	item paste = to_item(25);
	item engine = $item[meat engine];
	item crossbow = $item[repeating crossbow];
	item car = $item[bitchin' meatcar];
	int jewels = 0;
	boolean [string] methods;
	foreach it, meta in smmCraftZero {
		if (meta.method.ends_with("JEWEL")) jewels += 1;
		if (!(meta.method == "COMBINE" || meta.method == "ACOMBINE" || meta.method.ends_with("JEWEL"))) continue;
		methods[meta.method] = true;
		check(smmCraftStageInputs(meta, true, $path[none])[paste] == 0 &&
			smmCraftStageInputs(meta, false, $path[none])[paste] == 1 &&
			smmCraftStageInputs(meta, true, $path[Zombie Slayer])[paste] == 1, "paste by method and path " + it);
	}
	check(jewels == 66 && count(methods) == 4 && smmCraftZero[$item[doll-eye amulet]].method == "EJEWEL", "distinct jewelry");
	foreach it in $items[chef-in-the-box,bartender-in-the-box,clockwork chef-in-the-box,clockwork bartender-in-the-box]
		check(!(smmCraftZero contains it), "no servant " + it);
	check(smmCraftZero[$item[bottle of gin]].baseYield == 3, "multi-output mix");
	check(smmCraftInputs(to_item(4133))[$item[bubbling tempura batter]] == 1 &&
		smmCraftInputs(to_item(4134))[$item[globe of Deep Sauce]] == 1, "air recipes retain the physical ingredient");
	SmmDFCZeroRoute chain = smmDFCZeroRoute(car, engine, true, $path[Zombie Slayer], 2);
	check(chain.steps == 2 && chain.external[paste] == 2 && chain.firstInputs[paste] == 1 &&
		chain.finalInputs[paste] == 1 && chain.external[engine] == 0, "separate paste on both steps");
	check(smmDFCZeroRoute(car, engine, false, $path[none], 1).steps == 0, "full route must fit");
	check(smmDFCZeroRoute(engine, $item[none], false, $path[none], 0).steps == 0, "zero disables route");
	SmmDFCZeroRoute bow = smmDFCZeroRoute(crossbow, engine, false, $path[none], 1);
	check(bow.steps == 1 && bow.external[paste] == 1 && bow.finalInputs[paste] == 0 &&
		bow.external[$item[dripping meat crossbow]] == 1, "paste only on engine for finite parent");
	foreach it in $items[repeating crossbow,doll-eye amulet] {
		SmmDFCZeroRoute plan = it == crossbow ? bow : smmDFCZeroRoute(it, $item[none], false, $path[none], 1);
		int [item] spare;
		int [item] price;
		int [item] depth;
		foreach ing, qty in plan.external {
			spare[ing] = qty;
			price[ing] = 10;
		}
		check(smmDFCZeroCost(plan, spare, price, price, depth, 0, 1000).ok, "owned paste " + it);
		spare[paste] = 0;
		check(!smmDFCZeroCost(plan, spare, price, price, depth, 10, 1000).ok, "missing or protected paste " + it);
		depth[paste] = 1;
		SmmDFCZeroCost cost = smmDFCZeroCost(plan, spare, price, price, depth, 10, 1000);
		check(cost.ok && cost.cash == 10 && cost.buy[paste] == 1 &&
			!smmDFCZeroCost(plan, spare, price, price, depth, 9, 1000).ok, "fresh paste budget " + it);
	}
	SmmDFCStageState prior;
	SmmDFCStageState mid;
	SmmDFCStageState post;
	foreach ing, qty in chain.external {
		prior.stock[ing] = qty;
		mid.stock[ing] = qty - chain.firstInputs[ing];
		post.stock[ing] = 0;
	}
	prior.stock[engine] = 0;
	mid.stock[engine] = 1;
	mid.stock[car] = 0;
	post.stock[engine] = 0;
	post.stock[car] = 1;
	prior.floorKeep[paste] = 2;
	check(smmDFCStageFingerprint(chain.firstInputs, prior) == "", "held paste refused before dispatch");
	prior.floorKeep[paste] = 0;
	string [string] ledger;
	smmCraftFileOverride = "test-zero-" + now_to_int() + "-" + random(1000000);
	check(smmDFCZeroFixtureStage(ledger, "day", 3, chain, true, prior, mid, true, 2) &&
		smmCraftRead(ledger) && ledger["remaining"] == "true" && url_decode(ledger["op.1.inputs"]).contains_text("25:1:2:"), "durable child paste snapshot");
	check(smmDFCZeroFixtureStage(ledger, "day", 3, chain, false, mid, post, true, 2) &&
		smmCraftRead(ledger) && ledger["zero.day"] == "2" && ledger["remaining"] == "false" &&
		url_decode(ledger["op.2.inputs"]).contains_text("25:1:1:"), "parent consumes second paste");
	check(!smmDFCZeroFixtureStage(ledger, "day", 3, chain, true, prior, mid, true, 2), "durable zero limit");
	clear(ledger);
	smmCraftFileOverride = "test-zero-bad-" + now_to_int() + "-" + random(1000000);
	mid.stock[paste] = 2;
	check(!smmDFCZeroFixtureStage(ledger, "day", 4, chain, true, prior, mid, true, 2) &&
		smmCraftRead(ledger) && smmCraftBlocked(ledger) &&
		!smmDFCZeroFixtureStage(ledger, "day", 4, chain, false, mid, post, true, 2), "bad paste delta freezes parent");
	clear(ledger);
	smmCraftFileOverride = "test-zero-bow-" + now_to_int() + "-" + random(1000000);
	item frame = $item[dripping meat crossbow];
	prior.stock[frame] = 1;
	mid.stock[frame] = 1;
	mid.stock[paste] = 1;
	mid.stock[crossbow] = 0;
	post.stock[frame] = 0;
	post.stock[crossbow] = 1;
	post.stock[paste] = 1;
	prior.pools.rapid = 1;
	mid.pools.rapid = 1;
	check(!smmDFCZeroFixtureStage(ledger, "day", 5, bow, false, mid, post, true, 1), "cannot skip child");
	check(smmDFCZeroFixtureStage(ledger, "day", 5, bow, true, prior, mid, true, 1) &&
		smmCraftRead(ledger) && ledger["op.1.sale"] == "" && ledger["op.1.intermediate"] == "1" &&
		smmDFCZeroFixtureStage(ledger, "day", 5, bow, false, mid, post, true, 1) &&
		smmCraftRead(ledger) && ledger["zero.day"] == "1" && ledger["remaining"] == "false", "only smithing debits a charge");
	mid.pools.rapid = 0;
	check(smmDFCVerifyCraftDelta("ZERO", 0, 1, prior.pools, mid.pools, 0, 1, 10, 10) != "", "unexpected charge");
	smmCraftFileOverride = "";
	smmDTestMode = false;
}

// Crafting plans overflow (#746): trigger, price, handshake and recovery.
SmmDFCStageState planState(int plans, int charges, int goat, int milk) {
	SmmDFCStageState st;
	st.stock[kDFCPlan] = plans;
	foreach ing, n in smmCraftInputs($item[milk of magnesium]) st.stock[ing] = goat * n;
	st.stock[$item[milk of magnesium]] = milk;
	st.meat = 1000;
	st.adv = 5;
	st.outfit = "fixture";
	st.pools.plans = charges;
	st.pools.blockedGeneral = charges > 0;
	return st;
}

string planFile(string name) {
	clear(smmCraftFixturePrefs);
	return "test-craft-plan-" + name + "-" + now_to_int() + "-" + random(1000000);
}

void testPlansOverflow() {
	smmDTestMode = true;
	clear(smmDTestProps);
	check(kDFCPlan == $item[crafting plans] && smmDSettings["freeCraftsPlans"].fallback == "off" && !smmDFCPlansOn(), "plans default off");
	foreach value in $strings[on,typo,OFF] {
		smmDSet("smm.daily.freeCraftsPlans", value);
		check(!smmDFCPlansOn(), "unrecognized plans setting stays off " + value);
	}
	check(smmDFCPlanLimit(0.0) == 0 && smmDFCPlanLimit(-1.0) == 0, "unknown average buys nothing");
	check(smmDFCPlanLimit(150.0) == 165 && smmDFCPlanLimit(200.0) == 220 && smmDFCPlanLimit(5000.0) == 220, "lower of 220 and policy cap");
	check(smmDFCPlanLimit(90.0) == 0, "cap under the Mall minimum");

	item milk = $item[milk of magnesium];
	SmmDFCCandidate cand;
	cand.product = milk;
	cand.mode = kSmmDFCModeCooking;
	cand.turnsPerCraft = 1;
	cand.netProfit = 721;
	SmmDFCPools none;
	same(smmDFCPlanReason(cand, none, 220, 500, 220), "", "one Meat above cost plus threshold");
	cand.netProfit = 720;
	check(smmDFCPlanReason(cand, none, 220, 500, 220).contains_text("does not exceed"), "equality refused");
	cand.netProfit = 5000;
	check(smmDFCPlanReason(cand, none, 0, 500, 9999).contains_text("price") && smmDFCPlanReason(cand, none, 221, 500, 9999).contains_text("price"), "unverified or excessive limit");
	cand.cashCost = 100;
	check(smmDFCPlanReason(cand, none, 220, 500, 319).contains_text("cash") && smmDFCPlanReason(cand, none, 220, 500, 320) == "", "inputs and plan share craft cash");
	cand.cashCost = 0;
	foreach field in $strings[inigo,tea,bondo,homebodyl,plans,inconsistent] {
		SmmDFCPools p;
		switch (field) {
			case "inigo": p.inigo = 1; break;
			case "tea": p.tea = 1; break;
			case "bondo": p.bondo = 1; break;
			case "homebodyl": p.homebodyl = 1; break;
			case "plans": p.plans = 1; break;
			case "inconsistent": p.inconsistent = true; break;
		}
		check(smmDFCPlanReason(cand, p, 220, 500, 9999).contains_text("competing") && smmDFCPlanModes(p) == "", "competing source " + field);
	}
	SmmDFCPools smiths;
	smiths.jackhammer = 3;
	smiths.blockedSmith = true;
	SmmDFCCandidate sword;
	sword.product = $item[chrome sword];
	sword.mode = kSmmDFCModeGeneral;
	sword.turnsPerCraft = 1;
	sword.netProfit = 5000;
	check(smmDFCPlanReason(sword, smiths, 220, 500, 9999).contains_text("smithing") && smmDFCPlanReason(cand, smiths, 220, 500, 9999) == "", "blocked smithing vetoes smithing only");
	same(smmDFCPlanModes(smiths), "COOKING,MIXING", "blocked smithing is not exhausted");
	SmmDFCPools mix;
	mix.oldSchool = 1;
	same(smmDFCPlanReason(cand, mix, 220, 500, 9999), "", "mixing charge cannot fund cooking");
	SmmDFCPools left;
	left.rapid = 1;
	check(smmDFCPlanReason(cand, left, 220, 500, 9999).contains_text("remain"), "general charge remains");
	left.rapid = 0;
	same(smmDFCPlanReason(cand, left, 220, 500, 9999), "", "exhaustion mid-run opens the overflow");
	cand.turnsPerCraft = 0;
	check(smmDFCPlanReason(cand, none, 220, 500, 9999).contains_text("one-turn"), "zero-turn step excluded");
	cand.turnsPerCraft = 1;
	cand.product = $item[meat engine];
	check(smmDFCPlanReason(cand, none, 220, 500, 9999).contains_text("one-turn"), "zero-turn recipe excluded whatever its claim");
	cand.product = milk;

	// Buy one, use one, craft one, then start over for the next craft.
	string epoch = "20000101:0:0";
	string html = '<tr id="item_11866"></tr>';
	for i from 1 upto 2 html += '<tr class="graybelow"><td><a href="mallstore.php?whichstore=' + i + '&amp;searchitem=11866&amp;searchprice=200">seller</a></td><td class="small stock">100</td></tr>';
	string success = 'rel="id=11866&s=0&q=0&d=1&g=0&t=1&n=1&m=0&p=0&u=u">You acquire an item: <b>crafting plans</b> You spent 200 Meat.';
	SmmCraftReply [int] replies;
	replies[0] = new SmmCraftReply(success, 1, 200, 200, false);
	int [int] sent;
	string [string] ledger;
	smmCraftFileOverride = planFile("flow");
	check(smmDFCPlanFixtureBuy(epoch, "free.crafts", 3, cand, planState(0, 0, 2, 0), 0.0, 500, 9999, html, replies, sent).freeze && count(sent) == 0, "unknown average never submits");
	check(smmDFCPlanFixtureBuy(epoch, "free.crafts", 3, cand, planState(1, 0, 2, 0), 200.0, 500, 9999, html, replies, sent).freeze && count(sent) == 0, "spare plan needs no purchase");
	check(smmDFCPlanFixtureBuy(epoch, "free.crafts", 3, cand, planState(0, 0, 2, 0), 150.0, 500, 9999, html, replies, sent).received == 0 && count(sent) == 0, "listing above policy cap skipped");
	SmmDFCStageState held = planState(1, 0, 2, 0);
	held.floorKeep[kDFCPlan] = 1;
	check(!smmDFCPlanFixtureUse(ledger, epoch, "free.crafts", 3, cand, held, planState(0, 1, 2, 0), true, 220, 500, 9999) && count(ledger) == 0, "protected plan never used");
	SmmSpendReceipt bought = smmDFCPlanFixtureBuy(epoch, "free.crafts", 3, cand, planState(0, 0, 2, 0), 200.0, 500, 9999, html, replies, sent);
	check(bought.status == "filled" && bought.received == 1 && count(sent) == 1 && sent[0] == 1 && smmCraftFixturePrefs["_smm.daily.freeCraftsCash"] == "200", "one plan bought and booked");
	check(smmCraftRead(ledger) && !smmDFCPlanFixtureUse(ledger, epoch, "free.crafts", 3, cand, planState(1, 0, 0, 0), planState(0, 1, 0, 0), true, 220, 500, 9999)
		&& !smmCraftBlocked(ledger), "missing inputs refuse before the plan is spent");
	check(smmDFCPlanFixtureUse(ledger, epoch, "free.crafts", 3, cand, planState(1, 0, 2, 0), planState(0, 1, 2, 0), true, 220, 500, 9999)
		&& smmCraftFixturePrefs[kSmmDFCPlansUsedKey] == "1", "one plan becomes one owned charge");
	check(smmDFCPlanFixtureBuy(epoch, "free.crafts", 3, cand, planState(0, 0, 2, 0), 200.0, 500, 9999, html, replies, sent).freeze && count(sent) == 1
		&& !smmDFCPlanFixtureUse(ledger, epoch, "free.crafts", 3, cand, planState(1, 0, 2, 0), planState(0, 1, 2, 0), true, 220, 500, 9999), "open charge blocks another plan");
	check(!smmDFCPlanFixtureCraft(ledger, epoch, "free.crafts", 4, cand, planState(0, 1, 2, 0), planState(0, 0, 1, 1), true, true), "another attempt cannot take the charge");
	check(!smmDFCPlanFixtureCraft(ledger, epoch, "free.crafts", 3, sword, planState(0, 1, 2, 0), planState(0, 0, 1, 1), true, true), "another product cannot take the charge");
	SmmDFCStageState extra = planState(0, 1, 2, 0);
	extra.pools.tea = 1;
	check(!smmDFCPlanFixtureCraft(ledger, epoch, "free.crafts", 3, cand, extra, planState(0, 0, 1, 1), true, true) && !smmCraftBlocked(ledger), "late competing source refused before dispatch");
	check(smmDFCPlanFixtureCraft(ledger, epoch, "free.crafts", 3, cand, planState(0, 1, 2, 0), planState(0, 0, 1, 1), true, false)
		&& ledger["planNext." + epoch] == "" && ledger["remaining"] == "true", "craft consumes the charge without a turn");
	check(!smmDFCPlanFixtureCraft(ledger, epoch, "free.crafts", 3, cand, planState(0, 1, 1, 1), planState(0, 0, 0, 2), true, true), "one charge funds one craft");
	check(smmDFCPlanFixtureUse(ledger, epoch, "free.crafts", 3, cand, planState(1, 0, 1, 1), planState(0, 1, 1, 1), true, 220, 500, 9999)
		&& smmDFCPlanFixtureCraft(ledger, epoch, "free.crafts", 3, cand, planState(0, 1, 1, 1), planState(0, 0, 0, 2), true, true)
		&& smmCraftFixturePrefs[kSmmDFCPlansUsedKey] == "2" && ledger["remaining"] == "false" && count(sent) == 1, "owned plan starts the next step");
	foreach attempt in $ints[1,2] {
		clear(smmCraftFixturePrefs);
		check(smmCraftRead(ledger) && smmCraftReplay(ledger, true) && smmCraftFixturePrefs[kSmmDFCPlansUsedKey] == "2"
			&& smmCraftFixturePrefs["_smm.daily.freeCraftsCash"] == "200", "restart restores daily totals " + attempt);
	}
	clear(smmCraftFixturePrefs);
	check(smmCraftReplay(ledger, false) && smmCraftFixturePrefs[kSmmDFCPlansUsedKey] == "" && smmCraftFixturePrefs["_smm.daily.freeCraftsCash"] == "", "rollover drops daily totals");

	// Each uncertain use or craft freezes without a second submission.
	foreach fault in $strings[lost,two,none,meat,turn,gear,pool,stock] {
		foreach stage in $strings[use,craft] {
			clear(ledger);
			smmCraftFileOverride = planFile(stage + "-" + fault);
			SmmDFCStageState before = planState(1, 0, 1, 0);
			SmmDFCStageState opened = planState(0, 1, 1, 0);
			SmmDFCStageState done = planState(0, 0, 0, 1);
			SmmDFCStageState bad = stage == "use" ? opened : done;
			if (stage == "craft") check(smmDFCPlanFixtureUse(ledger, epoch, "free.crafts", 3, cand, before, opened, true, 220, 500, 9999), "open charge before " + fault);
			switch (fault) {
				case "two": bad.pools.plans += 1; break;
				case "none": bad.pools.plans = stage == "use" ? 0 : -1; break;
				case "meat": bad.meat -= 1; break;
				case "turn": bad.adv -= 1; break;
				case "gear": bad.outfit = "other"; break;
				case "pool": bad.pools.holiday = 1; break;
				case "stock": bad.stock[kDFCPlan] -= 1; break;
			}
			boolean ok = stage == "use"
				? smmDFCPlanFixtureUse(ledger, epoch, "free.crafts", 3, cand, before, bad, fault != "lost", 220, 500, 9999)
				: smmDFCPlanFixtureCraft(ledger, epoch, "free.crafts", 3, cand, opened, bad, fault != "lost", true);
			int ops = ledger["lastSeq"].to_int();
			check(!ok && smmCraftRead(ledger) && smmCraftBlocked(ledger), stage + " freezes on " + fault);
			check(!smmDFCPlanFixtureUse(ledger, epoch, "free.crafts", 3, cand, planState(1, 0, 1, 0), planState(0, 1, 1, 0), true, 220, 500, 9999)
				&& !smmDFCPlanFixtureCraft(ledger, epoch, "free.crafts", 3, cand, planState(0, 1, 1, 0), planState(0, 0, 0, 1), true, true)
				&& ledger["lastSeq"].to_int() == ops, stage + " never repeats after " + fault);
			check(smmCraftFixturePrefs[kSmmDFCPlansUsedKey] == (stage == "use" ? "" : "1"), stage + " counts only a verified plan " + fault);
		}
	}
	// A lost purchase reply never reaches the use step.
	clear(ledger);
	clear(sent);
	smmCraftFileOverride = planFile("lost-buy");
	replies[0] = new SmmCraftReply("", 1, 200, 0, false);
	check(smmDFCPlanFixtureBuy(epoch, "free.crafts", 3, cand, planState(0, 0, 1, 0), 200.0, 500, 9999, html, replies, sent).freeze, "lost purchase reply");
	smmDFCPlanFixtureBuy(epoch, "free.crafts", 3, cand, planState(0, 0, 1, 0), 200.0, 500, 9999, html, replies, sent);
	check(count(sent) == 1 && smmCraftRead(ledger) && !smmDFCPlanFixtureUse(ledger, epoch, "free.crafts", 3, cand, planState(1, 0, 1, 0), planState(0, 1, 1, 0), true, 220, 500, 9999), "no second purchase or use");
	// Stop between the durable use and its preference write, then recover.
	clear(ledger);
	smmCraftFileOverride = planFile("crash");
	smmCraftStopAfter = 0;
	check(!smmDFCPlanFixtureUse(ledger, epoch, "free.crafts", 3, cand, planState(1, 0, 1, 0), planState(0, 1, 1, 0), true, 220, 500, 9999), "crash before the daily count");
	smmCraftStopAfter = -1;
	check(smmCraftRead(ledger) && smmCraftReplay(ledger, true) && smmCraftReplay(ledger, true) && smmCraftFixturePrefs[kSmmDFCPlansUsedKey] == "1", "recovery counts the plan once");
	SmmDFCPools stranded;
	stranded.plans = 1;
	check(smmDFCPlanReason(cand, stranded, 220, 500, 9999).contains_text("competing"), "charge left after rollover needs reconciliation");
	smmCraftFileOverride = "";
	clear(smmCraftFixturePrefs);
	SmmSpendReceipt live = smmSpendBuyMallReceipt(kDFCPlan, 1, 220, "offline refusal");
	check(live.freeze && live.received == 0 && !smmCraftTransport("plan"), "live plan transport locked");

	// Readiness and the task run with empty pools at entry.
	resetFixture();
	smmDFCTestIo = "fxIo";
	smmDFCTestPoolsOverride = true;
	smmDFCTestCandidatesOverride = true;
	smmDFCTestPools = new SmmDFCPools();
	smmDFenceFileOverride = "smm-daily-craft-plan-ready-test.txt";
	smmDFCDigestFileOverride = "smm-freecraft-plan-test-" + now_to_int() + "-" + random(1000000) + ".txt";
	smmDSet("smm.daily.freeCraftsPlans", "report");
	check(smmDFCReady().contains_text("no daily free-craft charges"), "nothing observed today to replay");
	SmmDFCQuote [int] quotes;
	quotes[0].epoch = smmDEpoch();
	quotes[0].playerClass = my_class().to_string();
	check(map_to_file(quotes, smmDFCDigestFile()), "save same-day observation");
	smmDSet("smm.daily.freeCraftsPlans", "off");
	check(smmDFCReady().contains_text("no daily free-craft charges"), "off keeps the done reason");
	smmDSet("smm.daily.freeCraftsPlans", "act");
	same(smmDFCReady(), "", "overflow report reachable with empty pools");
	int requests = smmPGRequests;
	SmmDFCResult res = smmDFCProcess("free.crafts", false);
	check(res.crafted == 0 && res.note.contains_text("crafting plans report only") && fxCreateCalls + fxBuyMallCalls + fxBuyNpcCalls == 0
		&& smmPGRequests == requests && smmDGet(kSmmDFCPlansUsedKey) == "", "act only reports");
	check(smmDFCReady().contains_text("no daily free-craft charges"), "report runs once for these pools");
	smmDFCTestPools.oldSchool = 1;
	smmDSet("_garboCompleted", "");
	same(smmDFCReady(), "", "incompatible charge changes the exhausted set");
	res = smmDFCProcess("free.crafts", false);
	check(res.note.contains_text("report only") && smmDFCReady() != "", "no finite lane follows the report");
	smmDFCTestPools.plans = 1;
	smmDFCTestPools.blockedGeneral = true;
	check(smmDFCReady().contains_text("incompatible"), "reserved plan charge blocks readiness");
	smmDFCTestPools = new SmmDFCPools();
	smmDSet(kSmmDFCPlanReportKey, "yesterday/COOKING,MIXING,GENERAL");
	same(smmDFCReady(), "", "report returns on a new day");
	smmDSet("smm.daily.dryRun", "true");
	smmDFCProcess("free.crafts", false);
	check(smmDGet(kSmmDFCPlanReportKey).starts_with("yesterday"), "dry run records nothing");
	smmDSet("smm.daily.dryRun", "false");

	SmmDFCScreen [int] rows;
	rows[0] = new SmmDFCScreen(milk, kSmmDFCModeCooking, 3, 721, 1, 0, false);
	rows[1] = new SmmDFCScreen($item[gimlet], kSmmDFCModeMixing, 2, 5000, 1, 0, false);
	rows[2] = new SmmDFCScreen($item[chrome sword], kSmmDFCModeGeneral, 0, 5000, 1, 0, false);
	check(smmDFCPlanReport(rows, none) == 1, "below first and unknown ranks excluded by default");
	smmDSet("smm.daily.freeCraftsSellBelowFirst", "true");
	check(smmDFCPlanReport(rows, none) == 2, "proposed exception still excludes unknown rank");
	// The plan and the craft's ingredients share one day's craft cash (#760).
	string cashCapBefore = smmDGet("smm.daily.freeCraftsMaxDailyCash");
	string cashUsedBefore = smmDGet("_smm.daily.freeCraftsCash");
	smmDSet("smm.daily.freeCraftsMaxDailyCash", "1000");
	smmDSet("_smm.daily.freeCraftsCash", "0");
	rows[0].cash = 900;
	rows[1].cash = 781;
	check(smmDFCPlanReport(rows, none) == 0, "ingredients plus the plan may not pass the day's craft cash");
	rows[1].cash = 780;
	check(smmDFCPlanReport(rows, none) == 1, "ingredients plus the plan may use exactly the day's craft cash");
	smmDSet("_smm.daily.freeCraftsCash", "1");
	check(smmDFCPlanReport(rows, none) == 0, "craft cash already used today counts");
	smmDSet("smm.daily.freeCraftsMaxDailyCash", cashCapBefore);
	smmDSet("_smm.daily.freeCraftsCash", cashUsedBefore);
	rows[0].cash = 0;
	rows[1].cash = 0;
	rows[0].net = 720;
	rows[1].blocked = true;
	check(smmDFCPlanReport(rows, none) == 0, "equality and blocked listing excluded");
	smmDFCDigestFileOverride = "";
	smmDFenceFileOverride = "";
	smmDFCTestIo = "";
	smmDFCTestPoolsOverride = false;
	smmDFCTestCandidatesOverride = false;
	clear(smmDFCTestCandidates);
	clear(smmDTestProps);
	smmDTestMode = false;
}

void main() {
	testPlansOverflow();
	testZeroTurn();
    testLazyInigo();
    testTransactions();
	testSources();
	testPoolsAndModes();
	testDemandCapsAndValuation();
	testIngredientProtectionAndBudget();
	testDeltaVerification();
	testExecutionLoop();
	testTaskRegistration();
	testMarket();
	if (failures == 0) print("PASS smmDailyFreeCraftsTest: " + checks + " checks");
	else print("FAILED smmDailyFreeCraftsTest: " + failures + " of " + checks + " checks", "red");
}
