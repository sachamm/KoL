// smmDaily: daily free-crafting arbitrage worker (#732).
//
// Reports candidate uses of six passive pools. Execution is locked.
//   - _cookbookbatCrafting            (5/day, familiar Cookbookbat, COOKING only)
//   - _elfGuardCookingUsed            (3/day, skill Elf Guard Cooking, COOKING only)
//   - _oldSchoolCocktailCraftingUsed  (3/day, skill Old-School Cocktailcrafting, MIXING only)
//   - _rapidPrototypingUsed           (5/day, skill Rapid Prototyping, GENERAL)
//   - _expertCornerCutterUsed         (5/day, skill Expert Corner-Cutter, GENERAL)
//   - _holidayMultitaskingUsed        (3/day, skill Holiday Multitasking, GENERAL)
//
// Validates resale demand and prices through Pricegun (smmPricegun / smmSpend /
// smmNRMarketFrom) and smmDailyLiquidValue, respects smmSpendBudget() and Meat
// reserves, strictly protects Museum-needed and smm.IR.keepItem.<id> copies
// (never touching Display Case copies, obeying smm.dcAllowRemoval = false),
// and retains the old delta checks for offline simulation.
//
// The transaction loop uses smmDFCIo() / smmDFCReadPools(), which
// offline tests replace with stand-ins.

import <smmDailyGate.ash>

boolean smmDFCSettings =
	smmDDeclare("freeCraftsMinProfit", "500", "minimum net Meat profit per free craft to execute (default 500)")
	&& smmDDeclare("freeCraftsMaxLookups", "40", "maximum live Pricegun lookups per free.crafts run (default 40)")
	&& smmDDeclare("freeCraftsMaxIngredientCost", "100000", "maximum total ingredient cost per single free craft (default 100000)");

string kSmmDFCModeCooking = "COOKING";
string kSmmDFCModeMixing = "MIXING";
string kSmmDFCModeGeneral = "GENERAL";

string kSmmDFCMismatchKey = "_smm.daily.freeCraftsMismatch";
string kSmmDFCFenceProps = "autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|autoSatisfyWithCloset|autoSatisfyWithStorage|autoSatisfyWithStash|autoCraft|autoBuyPriceLimit|requireBoxServants|requireSewerTestItems";

record SmmDFCPools {
	int cookbookbat;   // _cookbookbatCrafting (limit 5, COOKING only)
	int elfGuard;      // _elfGuardCookingUsed (limit 3, COOKING only)
	int oldSchool;     // _oldSchoolCocktailCraftingUsed (limit 3, MIXING only)
	int rapid;         // _rapidPrototypingUsed (limit 5, GENERAL)
	int cornerCutter;  // _expertCornerCutterUsed (limit 5, GENERAL)
	int holiday;       // _holidayMultitaskingUsed (limit 3, GENERAL)
};

record SmmDFCIngredientPlan {
	item it;
	int needed;
	int useOwned;
	int toBuy;
	boolean useNpc;
	int buyLimit;      // per-unit max Meat to pay when toBuy > 0
	int priceCap;      // verified average+10% ceiling (0 when NPC/unverified)
	float totalCost;   // economic cost (owned opportunity cost + cash purchase)
	int cashCost;      // cash Meat required (toBuy * buyLimit)
};

record SmmDFCPrereqs {
	boolean [string] ownedSkills;
	boolean hasRange;
	boolean hasCocktailKit;
	boolean hasHammer;
	boolean hasPliers;
};

record SmmDFCOutputProjection {
	int directMuseum;
	int sellableCopies;
	int retainedCopies;
};

record SmmDFCCandidate {
	item product;
	string mode;             // COOKING | MIXING | GENERAL
	int yieldQty;            // copies produced per craft (e.g. 3 for Sauceror potions)
	int turnsPerCraft;       // free-craft charges consumed per craft (typically 1)
	float outputValue;       // liquid + Museum-avoided value of yieldQty copies
	float inputCost;         // total economic cost of ingredients
	int cashCost;            // cash Meat needed to buy missing ingredients
	float netProfit;         // outputValue - inputCost
	float profitPerCraft;    // netProfit / turnsPerCraft
	int museumDirect;        // copies filling a Museum #1 deficit
	int museumReplacementPrice; // avoided replacement price credited per Museum copy (0 when none)
	int resaleUnitPrice;     // executable resale price credited for surplus copies (0 when none)
	boolean valid;
	string reason;
	SmmDFCIngredientPlan [int] ingredients;
};

record SmmDFCResult {
	int crafted;
	int totalItemsMade;
	int totalCashSpent;
	float estimatedProfit;
	boolean stoppedOnMismatch;
	string note;
	string problem;
};

// ---------------------------------------------------------------------------
// Pure pool, mode, yield, protection, valuation, and delta helpers

int smmDFCPoolRemaining(boolean owned, int used, int limit) {
	if (!owned || limit <= 0) return 0;
	return max(0, limit - max(0, used));
}

SmmDFCPools smmDFCPoolsFrom(
		boolean hasCookbookbat, int cookbookbatUsed,
		boolean hasElfGuard, int elfGuardUsed,
		boolean hasOldSchool, int oldSchoolUsed,
		boolean hasRapid, int rapidUsed,
		boolean hasCornerCutter, int cornerCutterUsed,
		boolean hasHoliday, int holidayUsed) {
	SmmDFCPools p;
	p.cookbookbat = smmDFCPoolRemaining(hasCookbookbat, cookbookbatUsed, 5);
	p.elfGuard = smmDFCPoolRemaining(hasElfGuard, elfGuardUsed, 3);
	p.oldSchool = smmDFCPoolRemaining(hasOldSchool, oldSchoolUsed, 3);
	p.rapid = smmDFCPoolRemaining(hasRapid, rapidUsed, 5);
	p.cornerCutter = smmDFCPoolRemaining(hasCornerCutter, cornerCutterUsed, 5);
	p.holiday = smmDFCPoolRemaining(hasHoliday, holidayUsed, 3);
	return p;
}

int smmDFCCookingOnlyRemaining(SmmDFCPools p) {
	return max(0, p.cookbookbat) + max(0, p.elfGuard);
}

int smmDFCMixingOnlyRemaining(SmmDFCPools p) {
	return max(0, p.oldSchool);
}

int smmDFCGeneralRemaining(SmmDFCPools p) {
	return max(0, p.rapid) + max(0, p.cornerCutter) + max(0, p.holiday);
}

int smmDFCTotalRemaining(SmmDFCPools p) {
	return smmDFCCookingOnlyRemaining(p) + smmDFCMixingOnlyRemaining(p) + smmDFCGeneralRemaining(p);
}

int smmDFCModeRemaining(SmmDFCPools p, string mode) {
	if (mode == kSmmDFCModeCooking) return smmDFCCookingOnlyRemaining(p) + smmDFCGeneralRemaining(p);
	if (mode == kSmmDFCModeMixing) return smmDFCMixingOnlyRemaining(p) + smmDFCGeneralRemaining(p);
	if (mode == kSmmDFCModeGeneral) return smmDFCGeneralRemaining(p);
	return 0;
}

// Whether a craft mode is eligible in the current pass.
// Dedicated pools are spent first (COOKING-only -> MIXING-only -> GENERAL/any)
// so general free crafts are never wasted while dedicated cooking/mixing pools
// remain available for those modes.
boolean smmDFCModeAllowedForPass(string mode, string pass) {
	if (pass == kSmmDFCModeCooking) return mode == kSmmDFCModeCooking;
	if (pass == kSmmDFCModeMixing) return mode == kSmmDFCModeMixing;
	if (pass == kSmmDFCModeGeneral) return mode == kSmmDFCModeCooking || mode == kSmmDFCModeMixing || mode == kSmmDFCModeGeneral;
	return false;
}

// Intrinsically 0-turn fancy cooking/mixing conditions (matching
// freeCraftingRecipeTurns() in smmUnrestricted.ash): box servants,
// autoRepairBoxServants, and Cocktail Magic make crafts turn-free without
// consuming daily free-craft pools.
boolean smmDFCFreeCookIntrinsic(boolean haveChef, boolean autoRepairBoxServants) {
	return haveChef || autoRepairBoxServants;
}

boolean smmDFCFreeMixIntrinsic(boolean haveBartender, boolean hasCocktailMagic, boolean autoRepairBoxServants) {
	return haveBartender || hasCocktailMagic || autoRepairBoxServants;
}

// External free-craft sources that intercept crafts ahead of the 6 tracked
// daily pools and would otherwise trip exact-counter mismatch halting.
boolean smmDFCInigosIntercepts(int inigosTurns) {
	return inigosTurns >= 5;
}

boolean smmDFCThorsIntercepts(boolean thorsEquipped, int thorsUsed) {
	return thorsEquipped && thorsUsed < 10;
}

// Classify KoLmafia's craft_type(item) string into one of the three free-craft
// modes, or "" if the recipe does not consume one of the 6 daily pools.
string smmDFCCraftMode(
		string craftType,
		boolean freeCookIntrinsic,
		boolean freeMixIntrinsic,
		boolean knollAvailable,
		boolean inigosActive,
		boolean thorsActive) {
	if (craftType == "" || inigosActive) return "";
	if (craftType.starts_with("Cooking (fancy)")) {
		return freeCookIntrinsic ? "" : kSmmDFCModeCooking;
	}
	if (craftType.starts_with("Mixing (fancy)")) {
		return freeMixIntrinsic ? "" : kSmmDFCModeMixing;
	}
	if (craftType.starts_with("Meatsmithing")) {
		if (thorsActive) return "";
		if (knollAvailable && !craftType.contains_text("(not Innabox)")) return "";
		return kSmmDFCModeGeneral;
	}
	if (craftType.starts_with("Jewelry-making pliers")) {
		return kSmmDFCModeGeneral;
	}
	return "";
}

string smmDFCCraftMode(string craftType, boolean freeCookIntrinsic, boolean freeMixIntrinsic, boolean knollAvailable) {
	return smmDFCCraftMode(craftType, freeCookIntrinsic, freeMixIntrinsic, knollAvailable, false, false);
}

// Base free-craft turns required per craft for a supported craft_type().
int smmDFCBaseTurns(string craftType, boolean freeCookIntrinsic, boolean freeMixIntrinsic, boolean knollAvailable) {
	string mode = smmDFCCraftMode(craftType, freeCookIntrinsic, freeMixIntrinsic, knollAvailable);
	if (mode == "") return 0;
	if (craftType.starts_with("Jewelry-making pliers")) return 3;
	return 1;
}

// Check whether the character has the skills, campground facilities, and tools
// required by craft_type(). Checked BEFORE buying ingredients so we never
// spend Meat on an unusable recipe.
boolean smmDFCHasRecipePrereqsFrom(
		string craftType,
		boolean [string] ownedSkills,
		boolean hasRange,
		boolean hasCocktailKit,
		boolean hasHammer,
		boolean hasPliers) {
	if (craftType == "") return false;
	if (craftType.starts_with("Cooking (fancy)") && !hasRange) return false;
	if (craftType.starts_with("Mixing (fancy)") && !hasCocktailKit) return false;
	if (craftType.starts_with("Meatsmithing") && !hasHammer) return false;
	if (craftType.starts_with("Jewelry-making pliers") && !hasPliers) return false;
	matcher tag = create_matcher("\\(([^()]+)\\)", craftType);
	while (find(tag)) {
		string req = group(tag, 1);
		if (req == "fancy" || req == "not Innabox") continue;
		if (req == "Pastamastery" || req == "Transcendental Noodlecraft"
			|| req == "Advanced Saucecrafting" || req == "The Way of Sauce"
			|| req == "Deep Saucery" || req == "Tempuramancy"
			|| req == "Advanced Cocktailcrafting" || req == "Superhuman Cocktailcrafting"
			|| req == "Salacious Cocktailcrafting" || req == "Armorcraftiness"
			|| req == "Super-Advanced Meatsmithing" || req == "Really Expensive Jewelrycrafting") {
			if (!(ownedSkills contains req) || !ownedSkills[req]) return false;
			continue;
		}
		// Unknown or unmodeled restriction (e.g. gender-locked, special hammer): fail closed.
		return false;
	}
	return true;
}

SmmDFCPrereqs smmDFCSnapshotPrereqsLive() {
	SmmDFCPrereqs p;
	foreach name in $strings[Pastamastery, Transcendental Noodlecraft, Advanced Saucecrafting, The Way of Sauce, Deep Saucery, Tempuramancy, Advanced Cocktailcrafting, Superhuman Cocktailcrafting, Salacious Cocktailcrafting, Armorcraftiness, Super-Advanced Meatsmithing, Really Expensive Jewelrycrafting] {
		skill sk = name.to_skill();
		if (sk != $skill[none] && have_skill(sk)) p.ownedSkills[name] = true;
	}
	int [item] camp = get_campground();
	p.hasRange = (camp contains $item[Dramatic&trade; range]);
	p.hasCocktailKit = (camp contains $item[Queue Du Coq cocktailcrafting kit]);
	// Inventory only: matches the autoSatisfyWith* fence used by create().
	p.hasHammer = item_amount($item[tenderizing hammer]) > 0;
	p.hasPliers = item_amount($item[jewelry-making pliers]) > 0;
	return p;
}

boolean smmDFCHasRecipePrereqsLive(string craftType) {
	SmmDFCPrereqs p = smmDFCSnapshotPrereqsLive();
	return smmDFCHasRecipePrereqsFrom(craftType, p.ownedSkills, p.hasRange, p.hasCocktailKit, p.hasHammer, p.hasPliers);
}

// Per-pass Pricegun lookup cap so an early pass (e.g. COOKING on a cold cache)
// never exhausts the lookup budget before remaining dedicated passes (MIXING,
// GENERAL) can be evaluated. Returns 0 when remaining lookups cannot leave at
// least 1 lookup for each later active pass.
int smmDFCPassLookupCap(string pass, SmmDFCPools pools, int remainingLookups) {
	int rem = max(0, remainingLookups);
	if (rem <= 0) return 0;
	int laterPasses = 0;
	if (pass == kSmmDFCModeCooking) {
		if (smmDFCMixingOnlyRemaining(pools) > 0) laterPasses += 1;
		if (smmDFCGeneralRemaining(pools) > 0) laterPasses += 1;
	} else if (pass == kSmmDFCModeMixing) {
		if (smmDFCGeneralRemaining(pools) > 0) laterPasses += 1;
	}
	if (laterPasses <= 0) return rem;
	if (rem <= laterPasses) return 0;
	int perLater = max(1, min(10, rem / (laterPasses + 1)));
	return max(0, rem - laterPasses * perLater);
}

// Sauceror triple-potion yield (3 copies per craft as Sauceror, 1 otherwise).
// Derived from KoLmafia's craft_type() and item.potion so all Sauceror reagent
// potions (including Deep Saucery Sea pressurized potions, phials, evil
// potions, and newer reagent potions) stay in sync with KoLmafia automatically.
// milk of magnesium is the one non-potion-typed reagent brew that also triples.
boolean smmDFCIsSaucerorTriplePotion(item result) {
	if (result == $item[none]) return false;
	if (result == $item[milk of magnesium]) return true;
	if (!result.potion) return false;
	string ct = craft_type(result);
	return ct.starts_with("Cooking (fancy)")
		&& (ct.contains_text("Advanced Saucecrafting")
			|| ct.contains_text("The Way of Sauce")
			|| ct.contains_text("Deep Saucery"));
}

int smmDFCRecipeYield(item result, class playerClass) {
	if (result == $item[none]) return 0;
	return (playerClass == $class[Sauceror] && smmDFCIsSaucerorTriplePotion(result)) ? 3 : 1;
}

// Both rank policy and KoLUtils reserve across owned locations. Only their
// unsatisfied inventory share competes with a craft. Inventory holds stay local.
int smmDFCMuseumInvShareFrom(int totalNeed, int closet, int storage, int equipped) {
	return max(0, totalNeed - max(0, closet) - max(0, storage) - max(0, equipped));
}

boolean smmDFCRestrictivePause(string pause) {
	return pause != "" && pause != "buy" && pause != "top10"
		&& pause != kSmmPauseKeepTen && pause != kSmmPauseSell;
}

int smmDFCProtectedCopiesFrom(int invAmount, int floorKeep, int held, string pause,
		boolean spendAllowed, boolean known, int target, int displayed, int matrixReserve,
		int closet, int storage, int equipped) {
	if (invAmount <= 0) return 0;
	if (smmDFCRestrictivePause(pause)) return invAmount;
	int museumNeed = 0;
	if (!spendAllowed) {
		if (!known) return invAmount;
		museumNeed = smmDFCMuseumInvShareFrom(max(0, target - displayed), closet, storage, equipped);
		museumNeed = max(museumNeed, smmDFCMuseumInvShareFrom(matrixReserve, closet, storage, equipped));
	}
	return max(0, floorKeep) + max(held, museumNeed);
}

// A purchased input may cover its own use even below the target. It must
// leave every previously protected copy in inventory.
boolean smmDFCFreshBuyConsumableFrom(int invBefore, int invAfter, int protectedBefore, int needed) {
	return invAfter >= min(invBefore, protectedBefore) + needed;
}

// Eligible Museum deficit respecting per-item Museum pauses (smmMuseumPause).
// Items paused with "all"/"sell"/unknown have 0 eligible deficit; items paused
// with "top10" only count deficit up to min(goalFirst, goalTenth).
int smmDFCEligibleMuseumMissingFrom(string pause, int goalFirst, int goalTenth, int displayAmt, int museumStock) {
	int target = smmMuseumPauseTargetFrom(pause, goalFirst, goalTenth, displayAmt);
	return max(0, target - max(0, displayAmt) - max(0, museumStock));
}

// Withhold resale credit whenever smmSpendListBlocked() holds OR when Museum
// tracking is enabled for a displayable product whose Museum goal is unknown
// (unranked displayable items are skipped by smmSpendPortfolio() and reserved).
boolean smmDFCOutputListBlockedFrom(boolean spendListBlocked, boolean museumEnabled, boolean displayable, boolean museumGoalKnown) {
	return spendListBlocked || (museumEnabled && displayable && !museumGoalKnown);
}

// Cap surplus resale valuation at the output's executable listing price
// (matching smmSpendPortfolio() in smmSpend.ash: min of verified market price,
// current mall_price, and existing shop_price when shop_amount > 0; 0 when no
// positive mall listing price exists).
int smmDFCExecutableResalePriceFrom(int marketPrice, int mallPrice, int shopAmt, int shopPr) {
	if (marketPrice <= 0 || mallPrice <= 0) return 0;
	int price = min(marketPrice, mallPrice);
	if (shopAmt > 0 && shopPr > 0) price = min(price, shopPr);
	return max(0, price);
}

// Project exact post-craft Museum-depositable copies, sellable surplus copies
// (mirroring smmSpendSurplus() in smmSpend.ash), and retained copies that
// neither fill an eligible Museum gap nor become listable surplus.
SmmDFCOutputProjection smmDFCProjectOutputCopiesFrom(
		int yieldQty,
		boolean tradeable,
		boolean listBlocked,
		boolean museumEnabled,
		boolean displayable,
		boolean goalKnown,
		boolean tested,
		int inv,
		int heldBefore,
		int depositKeep,
		int museumKeep,
		int saleKeep,
		int held,
		int disp,
		int first,
		int wanted,
		int pauseTarget,
		int replacementPrice) {
	SmmDFCOutputProjection out;
	if (yieldQty <= 0) return out;
	int stockBefore = max(0, heldBefore - max(0, depositKeep));
	int stockAfter = max(0, heldBefore + yieldQty - max(0, depositKeep));
	int deltaStock = max(0, stockAfter - stockBefore);
	if (museumEnabled && displayable) {
		if (goalKnown) {
			int museumMissing = max(0, pauseTarget - max(0, disp) - stockBefore);
			out.directMuseum = (museumMissing > 0 && replacementPrice > 0) ? min(deltaStock, museumMissing) : 0;
			if (!listBlocked && tradeable) {
				int surplusBefore = tested
					? smmPortfolioSurplus(inv, saleKeep, held, disp + 1, stockBefore, wanted + 1, true)
					: smmPortfolioSurplus(inv, saleKeep, held, disp, smmSpendSaleStockFrom(stockBefore, museumKeep, saleKeep), first, true);
				int surplusAfter = tested
					? smmPortfolioSurplus(inv + yieldQty, saleKeep, held, disp + 1, stockAfter, wanted + 1, true)
					: smmPortfolioSurplus(inv + yieldQty, saleKeep, held, disp, smmSpendSaleStockFrom(stockAfter, museumKeep, saleKeep), first, true);
				out.sellableCopies = max(0, surplusAfter - surplusBefore);
			}
		}
	} else if (!listBlocked) {
		int surplusBefore = max(0, inv - max(0, saleKeep) - max(0, held));
		int surplusAfter = max(0, inv + yieldQty - max(0, saleKeep) - max(0, held));
		out.sellableCopies = max(0, surplusAfter - surplusBefore);
	}
	out.sellableCopies = min(max(0, yieldQty - out.directMuseum), max(0, out.sellableCopies));
	out.retainedCopies = max(0, yieldQty - out.directMuseum - out.sellableCopies);
	return out;
}

// Value projected direct Museum copies at replacementPrice and sellable copies
// via smmDailyLiquidValue (or autosell if untradeable & !listBlocked); retained
// copies receive 0 credit.
float smmDFCOutputValueProjectedFrom(
		int directCopies,
		int sellableCopies,
		boolean tradeable,
		int autosell,
		boolean marketValid,
		int marketPrice,
		int marketVolume14d,
		int existingResaleStock,
		int horizonDays,
		float marketShare,
		int replacementPrice,
		boolean listBlocked) {
	float directVal = max(0, directCopies) * to_float(max(0, replacementPrice));
	float surplusVal = 0.0;
	int sell = max(0, sellableCopies);
	int salePrice = (tradeable && marketValid && marketPrice > 0) ? marketPrice : 0;
	if (sell > 0 && !listBlocked) {
		if (!tradeable || salePrice <= 0) {
			surplusVal = sell * max(0, autosell);
		} else {
			int capacity = smmDailyLiquidCapacity(marketVolume14d, horizonDays, marketShare);
			surplusVal = smmDailyLiquidValue(sell, max(0, existingResaleStock), capacity, salePrice, max(0, autosell));
		}
	}
	return directVal + surplusVal;
}

// Liquid + Museum-avoided value of crafting yieldQty copies of a product.
// Museum-retained copies are valued strictly at their avoided replacement cost;
// surplus copies receive 0 resale credit when listBlocked (e.g. Museum pause
// holds, Crimbo sell-block, or sold elsewhere), otherwise use
// smmDailyLiquidValue so saturated/illiquid markets never inflate profit.
float smmDFCOutputValueFrom(
		int yieldQty,
		boolean tradeable,
		int autosell,
		boolean marketValid,
		int marketPrice,
		int marketVolume14d,
		int existingResaleStock,
		int horizonDays,
		float marketShare,
		int museumMissing,
		int replacementPrice,
		boolean listBlocked) {
	if (yieldQty <= 0) return 0.0;
	int direct = (museumMissing > 0 && replacementPrice > 0) ? min(yieldQty, museumMissing) : 0;
	int surplus = yieldQty - direct;
	int salePrice = (tradeable && marketValid && marketPrice > 0) ? marketPrice : 0;
	float directVal = direct * to_float(max(0, replacementPrice));
	float surplusVal = 0.0;
	if (surplus > 0 && !listBlocked) {
		if (!tradeable || salePrice <= 0) {
			surplusVal = surplus * max(0, autosell);
		} else {
			int capacity = smmDailyLiquidCapacity(marketVolume14d, horizonDays, marketShare);
			surplusVal = smmDailyLiquidValue(surplus, max(0, existingResaleStock), capacity, salePrice, max(0, autosell));
		}
	}
	return directVal + surplusVal;
}

float smmDFCOutputValueFrom(
		int yieldQty,
		boolean tradeable,
		int autosell,
		boolean marketValid,
		int marketPrice,
		int marketVolume14d,
		int existingResaleStock,
		int horizonDays,
		float marketShare,
		int museumMissing,
		int replacementPrice) {
	return smmDFCOutputValueFrom(
		yieldQty, tradeable, autosell, marketValid, marketPrice, marketVolume14d,
		existingResaleStock, horizonDays, marketShare, museumMissing, replacementPrice, false);
}

// Evaluate one ingredient requirement against owned consumable stock, NPC/mall
// pricing, Pricegun cap, buy fence, and smmSpendBuyBlock.
SmmDFCIngredientPlan smmDFCPlanIngredientFrom(
		item it,
		int needed,
		int consumableOwned,
		boolean tradeable,
		int npcPrice,
		int mallPrice,
		float avgPrice,
		int autosell,
		boolean buyFenced,
		string buyBlock) {
	SmmDFCIngredientPlan plan;
	plan.it = it;
	plan.needed = max(0, needed);
	if (plan.needed <= 0) return plan;

	plan.useOwned = min(plan.needed, max(0, consumableOwned));
	plan.toBuy = plan.needed - plan.useOwned;

	// Opportunity cost of owned copies: verified average / NPC / mall / autosell.
	// Reject unpriced tradeable non-NPC owned inputs instead of underpricing them at autosell.
	if (plan.useOwned > 0 && tradeable && npcPrice <= 0 && avgPrice <= 0.0 && mallPrice <= 0) {
		plan.buyLimit = -1;
		return plan;
	}
	float ownedUnit = 0.0;
	if (npcPrice > 0 && (avgPrice <= 0.0 || npcPrice < avgPrice)) ownedUnit = npcPrice;
	else if (avgPrice > 0.0) ownedUnit = avgPrice;
	else if (tradeable && mallPrice > 0) ownedUnit = mallPrice;
	else ownedUnit = max(0, autosell);

	if (plan.toBuy > 0) {
		if (buyFenced || buyBlock != "") {
			plan.buyLimit = -1;
			return plan;
		}
		if (npcPrice > 0 && (!tradeable || mallPrice <= 0 || npcPrice <= mallPrice)) {
			// Enforce the 110% verified recent average price ceiling on tradeable NPC buys too.
			if (tradeable && smmDailyPurchaseLimit(npcPrice, avgPrice) < npcPrice) {
				plan.buyLimit = -1;
				return plan;
			}
			plan.useNpc = true;
			plan.buyLimit = npcPrice;
		} else if (tradeable && mallPrice > 0 && avgPrice > 0.0) {
			int cap = smmPriceCap(avgPrice);
			plan.priceCap = cap;
			if (cap < mallPrice || cap <= 0) {
				plan.buyLimit = -1;
				return plan;
			}
			plan.buyLimit = min(mallPrice, cap);
		} else {
			plan.buyLimit = -1;
			return plan;
		}
		plan.cashCost = plan.toBuy * plan.buyLimit;
	}
	plan.totalCost = plan.useOwned * ownedUnit + plan.cashCost;
	return plan;
}

// Check whether a craft's cash cost fits within both the shared daily spending
// allowance (smmSpendBudget) and the liquid Meat reserve floor.
boolean smmDFCCashAllowedFrom(int cashCost, int spendBudget, int myMeat, int meatReserve, boolean buyFenced) {
	if (cashCost <= 0) return true;
	if (buyFenced) return false;
	if (cashCost > max(0, spendBudget)) return false;
	return myMeat >= cashCost && (myMeat - cashCost) >= max(0, meatReserve);
}

// Verify exact post-craft counter, adventure, and inventory deltas.
// Returns "" when all invariants hold, or a diagnostic error string on mismatch.
string smmDFCVerifyCraftDelta(
		string mode,
		int turnsExpected,
		int yieldExpected,
		SmmDFCPools before,
		SmmDFCPools after,
		int invBefore,
		int invAfter,
		int advBefore,
		int advAfter) {
	if (turnsExpected <= 0 || yieldExpected <= 0) return "invalid expected craft delta";
	if (advAfter < advBefore)
		return "craft spent paid adventures (" + advBefore + " -> " + advAfter + ")";
	int gained = invAfter - invBefore;
	if (gained != yieldExpected)
		return "inventory delta mismatch (expected +" + yieldExpected + ", got +" + gained + ")";

	if (after.cookbookbat > before.cookbookbat || after.elfGuard > before.elfGuard
			|| after.oldSchool > before.oldSchool || after.rapid > before.rapid
			|| after.cornerCutter > before.cornerCutter || after.holiday > before.holiday)
		return "individual free-craft pool counter moved backwards";

	int cookDelta = smmDFCCookingOnlyRemaining(before) - smmDFCCookingOnlyRemaining(after);
	int mixDelta = smmDFCMixingOnlyRemaining(before) - smmDFCMixingOnlyRemaining(after);
	int genDelta = smmDFCGeneralRemaining(before) - smmDFCGeneralRemaining(after);

	if (cookDelta < 0 || mixDelta < 0 || genDelta < 0)
		return "free-craft pool counter moved backwards (cook=" + cookDelta + ", mix=" + mixDelta + ", gen=" + genDelta + ")";

	if (mode == kSmmDFCModeCooking) {
		if (mixDelta != 0)
			return "COOKING craft unexpectedly consumed MIXING pool (" + mixDelta + ")";
		if (cookDelta + genDelta != turnsExpected)
			return "COOKING craft counter delta mismatch (expected " + turnsExpected + ", got cook=" + cookDelta + " + gen=" + genDelta + ")";
		return "";
	}
	if (mode == kSmmDFCModeMixing) {
		if (cookDelta != 0)
			return "MIXING craft unexpectedly consumed COOKING pool (" + cookDelta + ")";
		if (mixDelta + genDelta != turnsExpected)
			return "MIXING craft counter delta mismatch (expected " + turnsExpected + ", got mix=" + mixDelta + " + gen=" + genDelta + ")";
		return "";
	}
	if (mode == kSmmDFCModeGeneral) {
		if (cookDelta != 0 || mixDelta != 0)
			return "GENERAL craft unexpectedly consumed dedicated pool (cook=" + cookDelta + ", mix=" + mixDelta + ")";
		if (genDelta != turnsExpected)
			return "GENERAL craft counter delta mismatch (expected " + turnsExpected + ", got gen=" + genDelta + ")";
		return "";
	}
	return "unknown craft mode: " + mode;
}

// ---------------------------------------------------------------------------
// Game IO seam (replaced by a stand-in in offline tests)

string smmDFCTestIo;
string [int] smmDFCTestNotes;
SmmDFCPools smmDFCTestPools;
boolean smmDFCTestPoolsOverride;
SmmDFCCandidate [int] smmDFCTestCandidates;
boolean smmDFCTestCandidatesOverride;
string [int] smmDFCTestPassLookupLog;

void smmDFCNote(string taskId, string text) {
	if (smmDTestMode) {
		smmDFCTestNotes[count(smmDFCTestNotes)] = taskId + ": " + text;
		return;
	}
	smmDLog(taskId, "NOTE", text);
}

SmmDFCPools smmDFCCopyPools(SmmDFCPools p) {
	SmmDFCPools copy;
	copy.cookbookbat = p.cookbookbat;
	copy.elfGuard = p.elfGuard;
	copy.oldSchool = p.oldSchool;
	copy.rapid = p.rapid;
	copy.cornerCutter = p.cornerCutter;
	copy.holiday = p.holiday;
	return copy;
}

SmmDFCPools smmDFCReadPools() {
	if (smmDTestMode && smmDFCTestPoolsOverride) return smmDFCCopyPools(smmDFCTestPools);
	return smmDFCPoolsFrom(
		have_familiar($familiar[Cookbookbat]), smmDGet("_cookbookbatCrafting").to_int(),
		have_skill($skill[Elf Guard Cooking]), smmDGet("_elfGuardCookingUsed").to_int(),
		have_skill($skill[Old-School Cocktailcrafting]), smmDGet("_oldSchoolCocktailCraftingUsed").to_int(),
		have_skill($skill[Rapid Prototyping]), smmDGet("_rapidPrototypingUsed").to_int(),
		have_skill($skill[Expert Corner-Cutter]), smmDGet("_expertCornerCutterUsed").to_int(),
		have_skill($skill[Holiday Multitasking]), smmDGet("_holidayMultitaskingUsed").to_int());
}

int smmDFCLiveProtectedCopiesFor(item it, int inv) {
	if (it == $item[none] || inv <= 0) return 0;
	int keepItem = max(0, get_property("smm.IR.keepItem." + it.to_int()).to_int());
	int runReserve = smmRunReserve(it);
	int floorKeep = max(max(keepItem, runReserve), smmMuseumDepositKeep(it));
	string pause = smmMuseumPause(it);
	boolean exempt = !smmMuseumEnabled() || !is_displayable(it) || smmMuseumSpendAllowed(it);
	SmmMuseumGoal g;
	if (!exempt) g = smmMuseumGoal(it);
	int displayed = exempt ? 0 : smmMuseumDisplay(it);
	int target = smmMuseumPauseTargetFrom(pause, g.first, g.tenth, displayed);
	return smmDFCProtectedCopiesFrom(inv, floorKeep, smmMuseumHeld(it), pause, exempt,
		g.known, target, displayed, exempt ? 0 : smmMuseumReservedCopies(it, false),
		closet_amount(it), storage_amount(it), equipped_amount(it));
}

int smmDFCLiveProtectedCopies(item it) {
	if (it == $item[none]) return 0;
	return smmDFCLiveProtectedCopiesFor(it, item_amount(it));
}

int smmDFCLiveConsumableOwned(item it) {
	if (it == $item[none]) return 0;
	int inv = item_amount(it);
	return max(0, inv - smmDFCLiveProtectedCopiesFor(it, inv));
}

boolean smmDFCLivePostBuyConsumable(item it, int toBuy, int needed) {
	if (needed <= 0) return true;
	if (it == $item[none]) return false;
	if (toBuy > 0 && (smmDFCRestrictivePause(smmMuseumPause(it)) || smmSpendBuyBlock(it) != "")) return false;
	int inv = item_amount(it);
	return smmDFCFreshBuyConsumableFrom(inv, inv + max(0, toBuy), smmDFCLiveProtectedCopiesFor(it, inv), needed);
}

int smmDFCLiveResaleStock(item it) {
	if (it == $item[none]) return 0;
	return max(0, item_amount(it) + closet_amount(it) + storage_amount(it) + shop_amount(it) + equipped_amount(it, true));
}

void smmDFCSaveFence(string [string] saved) {
	foreach i, prop in split_string(kSmmDFCFenceProps, "\\|")
		saved[prop] = get_property(prop);
}

// Check 0-turn free creatability under the exact same autoSatisfyWith* fence
// used by smmDFCFencedCreate() so preflight never disagrees with create().
boolean smmDFCFencedCreatableFree(int qty, int turnsExpected, item product) {
	if (qty < 1 || turnsExpected < 1 || product == $item[none]) return false;
	string [string] saved;
	smmDFCSaveFence(saved);
	try {
		foreach prop in saved set_property(prop, smmDBuyFenceValue(prop));
		return creatable_turns(product, qty, false) == turnsExpected
			&& creatable_turns(product, qty, true) == 0
			&& creatable_amount(product) >= qty;
	} finally {
		foreach prop, value in saved set_property(prop, value);
	}
}

// Create with all automatic buying and closet/storage/stash pulls disabled so
// KoLmafia can never spend unbudgeted Meat or touch protected copies.
boolean smmDFCFencedCreate(int qty, item product) {
	if (qty < 1 || product == $item[none]) return false;
	string [string] saved;
	smmDFCSaveFence(saved);
	try {
		foreach prop in saved set_property(prop, smmDBuyFenceValue(prop));
		return create(qty, product);
	} finally {
		foreach prop, value in saved set_property(prop, value);
	}
}

item smmDFCParseItemArg(string arg) {
	if (arg == "") return $item[none];
	return arg.is_integer() ? arg.to_int().to_item() : arg.to_item();
}

int smmDFCMeatReserve() {
	return max(smmDSettingInt("meatReserve"), smmSpendMeatReserve());
}

string smmDFCIo(string op, string arg1, string arg2) {
	if (smmDTestMode) {
		if (smmDFCTestIo == "") abort("smmDFCIo: test called '" + op + "' with no stand-in");
		return call string smmDFCTestIo(op, arg1, arg2);
	}
	switch (op) {
	case "fight": return (current_round() > 0).to_string();
	case "choice": return handling_choice().to_string();
	case "adv": return my_adventures().to_string();
	case "inigos": return have_effect($effect[Inigo's Incantation of Inspiration]).to_string();
	case "meat": return my_meat().to_string();
	case "spend_budget": return smmSpendBudget().to_string();
	case "mall_price": {
		item it = smmDFCParseItemArg(arg1);
		return (it == $item[none] ? 0 : max(0, mall_price(it))).to_string();
	}
	case "inv": {
		item it = smmDFCParseItemArg(arg1);
		return (it == $item[none] ? 0 : item_amount(it)).to_string();
	}
	case "protected": {
		item it = smmDFCParseItemArg(arg1);
		return smmDFCLiveProtectedCopies(it).to_string();
	}
	case "buy_npc": {
		item it = smmDFCParseItemArg(arg1);
		int qty = arg2.to_int();
		if (it == $item[none] || qty < 1) return "0";
		if (smmDGet(kSmmDBuyFenceKey) != "" || smmSpendBuyBlock(it) != "" || smmSpendDryRun()) return "0";
		int npc = npc_price(it);
		if (npc <= 0) return "0";
		if (it.tradeable && smmDailyPurchaseLimit(npc, smmSpendAveragePrice(it)) < npc) return "0";
		if (!smmDFCCashAllowedFrom(qty * npc, smmSpendBudget(), my_meat(), smmDFCMeatReserve(), false)) return "0";
		int before = item_amount(it);
		int meatBefore = my_meat();
		int bought = buy(qty, it, npc);
		int observed = max(0, meatBefore - my_meat());
		int charged = bought > 0 ? max(observed, bought * npc) : observed;
		if (charged > 0) set_property(kSmmSpendSpentKey, smmSpendSpent() + charged);
		return max(0, item_amount(it) - before).to_string();
	}
	case "buy_mall": {
		item it = smmDFCParseItemArg(arg1);
		string [int] parts = split_string(arg2, ":");
		if (it == $item[none] || count(parts) < 2) return "0";
		int qty = parts[0].to_int();
		int limit = parts[1].to_int();
		return smmSpendGuardedBuy(qty, it, limit, "free.crafts ingredient").to_string();
	}
	case "creatable_free": {
		item it = smmDFCParseItemArg(arg1);
		string [int] parts = split_string(arg2, ":");
		int qty = count(parts) >= 1 ? parts[0].to_int() : 0;
		int turnsExpected = count(parts) >= 2 ? parts[1].to_int() : 1;
		return smmDFCFencedCreatableFree(qty, turnsExpected, it).to_string();
	}
	case "create": {
		item it = smmDFCParseItemArg(arg1);
		int qty = arg2.to_int();
		return smmDFCFencedCreate(qty, it).to_string();
	}
	}
	abort("smmDFCIo: unknown operation " + op);
	return "";
}

// ---------------------------------------------------------------------------
// Live candidate discovery & Pricegun-validated scoring

// Local-only quick price for Stage 1 pre-filtering (0 live mall_price() calls).
// For tradeable non-NPC ingredients with stale (>7d) historical prices, retain
// historical_price as a Stage 1 lower bound instead of falling back to autosell
// (avoiding underpricing costly bought ingredients).
int smmDFCQuickPriceFrom(boolean tradeable, int npcPrice, int histPrice, float histAge, int autosell, boolean isIngredient) {
	int npc = max(0, npcPrice);
	int hist = max(0, histPrice);
	if (!tradeable) return npc > 0 ? npc : max(0, autosell);
	boolean freshHist = hist > 0 && histAge <= 7.0;
	if (npc > 0 && (!freshHist || npc <= hist)) return npc;
	if (freshHist) return hist;
	if (isIngredient) return hist > 0 ? hist : 0;
	return max(0, autosell);
}

int smmDFCQuickPrice(item it, boolean isIngredient) {
	if (it == $item[none]) return 0;
	return smmDFCQuickPriceFrom(it.tradeable, npc_price(it), historical_price(it), historical_age(it), autosell_price(it), isIngredient);
}

int smmDFCQuickPrice(item it) {
	return smmDFCQuickPrice(it, false);
}

SmmDFCCandidate smmDFCEvaluateLive(
		item product,
		string mode,
		int yieldQty,
		int turnsPerCraft,
		int spendBudget,
		int myMeat,
		int meatReserve,
		boolean buyFenced,
		int minProfit,
		int maxIngCost,
		int [item] mallCache,
		int lookupsLeft) {
	SmmDFCCandidate cand;
	cand.product = product;
	cand.mode = mode;
	cand.yieldQty = yieldQty;
	cand.turnsPerCraft = turnsPerCraft;

	int [item] recipe = get_ingredients(product);
	if (count(recipe) == 0) { cand.reason = "no ingredients"; return cand; }

	// Pricegun market check on the output product first.
	int reqBefore = smmPGRequests;
	boolean outputCached = smmPricegunAnswered(product);
	if (!outputCached && lookupsLeft <= 0) { cand.reason = "Pricegun lookup cap reached"; return cand; }
	float outAvg = product.tradeable ? smmSpendAveragePrice(product) : 0.0;
	int usedLookups = smmPGRequests - reqBefore;
	string outResp = (smmSpendMarketResponses contains product) ? smmSpendMarketResponses[product] : smmPricegunCachedResponse(product);
	SmmNRMarket market = smmNRMarketFrom(outResp, floor(outAvg), now_to_int() / 86400000);
	if (market.volume < smmSpendMinSales()) market.valid = false;

	int prodMall = 0;
	if (product.tradeable) {
		if (!(mallCache contains product)) mallCache[product] = mall_price(product, 1.0);
		prodMall = max(0, mallCache[product]);
	}

	// Live stock and Museum missing already reflect earlier crafts in this run.
	// Respect per-item Museum pauses (smmMuseumPauseTarget), listing blocks
	// (smmSpendListBlocked), and retained operating-keep copies before crediting
	// direct Museum or resale value.
	boolean museumOn = smmMuseumEnabled();
	boolean dispItem = is_displayable(product);
	boolean goalKnown = false;
	boolean tested = false;
	int disp = 0;
	int first = 0;
	int wanted = 0;
	int pauseTarget = 0;
	int replacementPrice = 0;
	boolean listBlocked = smmSpendCrimboSellBlocked(product) || smmSpendSoldElsewhere(product);
	if (museumOn && dispItem) {
		SmmMuseumGoal g = smmMuseumGoal(product);
		listBlocked = smmDFCOutputListBlockedFrom(smmSpendListBlocked(product, g), true, true, g.known);
		goalKnown = g.known;
		if (g.known) {
			disp = smmMuseumDisplay(product);
			first = g.first;
			wanted = smmMuseumWanted(product, g);
			pauseTarget = smmMuseumPauseTarget(product, g);
			tested = smmSpendTested(product);
			if (product.tradeable) {
				int cap = outAvg > 0.0 ? smmPriceCap(outAvg) : 0;
				if (prodMall > 0 && cap > 0) replacementPrice = min(prodMall, cap);
				else if (market.valid && market.price > 0) replacementPrice = prodMall > 0 ? min(market.price, prodMall) : market.price;
			}
		}
	}

	int inv = item_amount(product);
	int heldBefore = smmMuseumTestMode ? smmMuseumTestHeld[product] : (inv + closet_amount(product) + storage_amount(product));
	int depositKeep = smmMuseumDepositKeep(product);
	int museumKeep = smmMuseumKeep(product);
	int saleKeep = smmSpendSaleKeepFrom(museumKeep, smmSpendBuyMapKeep(product));
	int held = smmMuseumHeld(product);

	SmmDFCOutputProjection proj = smmDFCProjectOutputCopiesFrom(
		yieldQty, product.tradeable, listBlocked, museumOn, dispItem, goalKnown, tested,
		inv, heldBefore, depositKeep, museumKeep, saleKeep, held, disp, first, wanted,
		pauseTarget, replacementPrice);

	int executableResale = (product.tradeable && market.valid && !listBlocked)
		? smmDFCExecutableResalePriceFrom(market.price, prodMall, shop_amount(product), shop_price(product))
		: 0;
	int existingStock = smmDFCLiveResaleStock(product);
	cand.outputValue = smmDFCOutputValueProjectedFrom(
		proj.directMuseum, proj.sellableCopies, product.tradeable, autosell_price(product),
		market.valid && executableResale > 0, executableResale, market.volume, existingStock,
		smmEconLiquidHorizonDays(), smmEconMarketShare(),
		replacementPrice, listBlocked);
	cand.museumDirect = proj.directMuseum;
	cand.museumReplacementPrice = (proj.directMuseum > 0) ? replacementPrice : 0;
	cand.resaleUnitPrice = (proj.sellableCopies > 0 && executableResale > 0) ? executableResale : 0;

	if (cand.outputValue <= 0.0) { cand.reason = "no verified liquid or Museum output value"; return cand; }

	// Evaluate every ingredient against Museum/keepItem protection and spend caps.
	int idx = 0;
	foreach ing, qty in recipe {
		int consumable = smmDFCLiveConsumableOwned(ing);
		int npc = npc_price(ing);
		int mp = 0;
		float ingAvg = 0.0;
		if (ing.tradeable) {
			if (!(mallCache contains ing)) mallCache[ing] = mall_price(ing, 1.0);
			mp = max(0, mallCache[ing]);
			// Always fetch verified average when buying (NPC or mall) or pricing owned tradeable stock.
			if (qty > consumable || consumable > 0) {
				if (smmPricegunAnswered(ing) || (lookupsLeft - usedLookups) > 0) {
					int r0 = smmPGRequests;
					ingAvg = smmSpendAveragePrice(ing);
					usedLookups += (smmPGRequests - r0);
				}
			}
		}
		SmmDFCIngredientPlan ip = smmDFCPlanIngredientFrom(
			ing, qty, consumable, ing.tradeable, npc, mp, ingAvg,
			autosell_price(ing), buyFenced, smmSpendBuyBlock(ing));
		if (ip.buyLimit < 0) {
			cand.reason = "cannot safely acquire or price ingredient " + ing;
			return cand;
		}
		if (!smmDFCLivePostBuyConsumable(ing, ip.toBuy, qty)) {
			cand.reason = "post-purchase inventory for " + ing + " would remain under protection floor";
			return cand;
		}
		cand.ingredients[idx] = ip;
		idx += 1;
		cand.inputCost += ip.totalCost;
		cand.cashCost += ip.cashCost;
	}

	if (cand.inputCost > maxIngCost) {
		cand.reason = "ingredient cost exceeds cap (" + round(cand.inputCost) + " > " + maxIngCost + ")";
		return cand;
	}
	if (!smmDFCCashAllowedFrom(cand.cashCost, spendBudget, myMeat, meatReserve, buyFenced)) {
		cand.reason = "cash cost (" + cand.cashCost + ") exceeds shared allowance/reserve";
		return cand;
	}

	cand.netProfit = cand.outputValue - cand.inputCost;
	cand.profitPerCraft = cand.netProfit / max(1, turnsPerCraft);
	if (cand.profitPerCraft < minProfit) {
		cand.reason = "profit/craft (" + round(cand.profitPerCraft) + ") below minimum (" + minProfit + ")";
		return cand;
	}
	cand.valid = true;
	return cand;
}

// Select the best valid candidate for the requested pass (COOKING | MIXING | GENERAL).
// Unmodelled compatible sources can consume a charge instead of the six
// counters we track. A cooking-only interceptor need not block mixing.
record SmmDFCInterceptors {
	boolean general;
	boolean cooking;
	boolean smithing;
};

SmmDFCInterceptors smmDFCInterceptors() {
	SmmDFCInterceptors x;
	x.general = smmDFCInigosIntercepts(have_effect(to_effect(716)))
		|| have_effect(to_effect(1989)) >= 5 || have_effect(to_effect(3133)) >= 5
		|| smmDGet("homebodylCharges").to_int() > 0 || smmDGet("craftingPlansCharges").to_int() > 0;
	x.cooking = have_effect(to_effect(2837)) >= 5
		|| (item_amount(to_item(12223)) + equipped_amount(to_item(12223)) > 0 && smmDGet("_legendaryPastaWandCrafting").to_int() < 5);
	x.smithing = smmDFCThorsIntercepts(have_equipped($item[Thor's Pliers]), smmDGet("_thorsPliersCrafting").to_int())
		|| (get_workshed() == to_item(6965) && smmDGet("_warbearAutoAnvilCrafting").to_int() < 5)
		|| (available_amount(to_item(4927)) > 0 && smmDGet("_legionJackhammerCrafting").to_int() < 3);
	return x;
}

boolean smmDFCIntercepted(string craftType, SmmDFCInterceptors x) {
	// Jewelry shares the general pool with smithing, but not its interceptors.
	return x.general || (x.cooking && craftType.starts_with("Cooking (fancy)"))
		|| (x.smithing && craftType.starts_with("Meatsmithing"));
}

// No market queries here. When purchases are gated, require a recipe whose
// entire ingredient list is already available above inventory protections.
boolean smmDFCHasAnyFeasibleLane(SmmDFCPools pools, boolean canBuy) {
	if (smmDTestMode && smmDFCTestCandidatesOverride) {
		foreach i, c in smmDFCTestCandidates
			if (c.valid && (canBuy || c.cashCost == 0) && smmDFCModeRemaining(pools, c.mode) >= c.turnsPerCraft) return true;
		return false;
	}
	SmmDFCInterceptors x = smmDFCInterceptors();
	if (x.general) return false;
	boolean repair = get_property("autoRepairBoxServants").to_boolean();
	boolean cook = smmDFCFreeCookIntrinsic(have_chef(), repair);
	boolean mix = smmDFCFreeMixIntrinsic(have_bartender(), have_skill($skill[Cocktail Magic]), repair);
	SmmDFCPrereqs p = smmDFCSnapshotPrereqsLive();
	foreach it in $items[] {
		if (!it.tradeable) continue;
		string ct = craft_type(it);
		string mode = smmDFCCraftMode(ct, cook, mix, knoll_available());
		if (mode == "" || smmDFCIntercepted(ct, x)) continue;
		if (smmDFCModeRemaining(pools, mode) < smmDFCBaseTurns(ct, cook, mix, knoll_available())) continue;
		if (!smmDFCHasRecipePrereqsFrom(ct, p.ownedSkills, p.hasRange, p.hasCocktailKit, p.hasHammer, p.hasPliers)) continue;
		int [item] recipe = get_ingredients(it);
		boolean feasible = count(recipe) > 0;
		foreach ing, qty in recipe {
			if (smmDFCLiveConsumableOwned(ing) >= qty) continue;
			if (!canBuy || (!ing.tradeable && npc_price(ing) <= 0) || smmDFCRestrictivePause(smmMuseumPause(ing)) || smmSpendBuyBlock(ing) != "") {
				feasible = false;
				break;
			}
		}
		if (feasible) return true;
	}
	return false;
}

SmmDFCCandidate smmDFCSelectBest(
		string pass,
		SmmDFCPools pools,
		int spendBudget,
		int myMeat,
		int meatReserve,
		boolean buyFenced,
		int minProfit,
		int maxIngCost,
		int [item] mallCache,
		boolean [item] failedProducts,
		int lookupsLeft) {
	SmmDFCCandidate best;

	if (smmDTestMode && smmDFCTestCandidatesOverride) {
		smmDFCTestPassLookupLog[count(smmDFCTestPassLookupLog)] = pass + ":" + lookupsLeft;
		foreach i, rawCand in smmDFCTestCandidates {
			if (!rawCand.valid) continue;
			if (failedProducts contains rawCand.product) continue;
			if (!smmDFCModeAllowedForPass(rawCand.mode, pass)) continue;
			if (smmDFCModeRemaining(pools, rawCand.mode) < rawCand.turnsPerCraft) continue;

			// Re-price any buy_mall ingredient whose live quote was refreshed in mallCache.
			SmmDFCCandidate cand;
			cand.product = rawCand.product;
			cand.mode = rawCand.mode;
			cand.yieldQty = rawCand.yieldQty;
			cand.turnsPerCraft = rawCand.turnsPerCraft;
			cand.outputValue = rawCand.outputValue;
			cand.museumDirect = rawCand.museumDirect;
			cand.museumReplacementPrice = rawCand.museumReplacementPrice;
			cand.resaleUnitPrice = rawCand.resaleUnitPrice;
			cand.valid = true;
			// Re-cap Museum replacement and resale output value if live mall_price was refreshed.
			if (mallCache contains rawCand.product) {
				int liveOutMp = mallCache[rawCand.product];
				if (rawCand.museumDirect > 0 && rawCand.museumReplacementPrice > 0) {
					int freshRepl = liveOutMp > 0 ? min(rawCand.museumReplacementPrice, liveOutMp) : 0;
					cand.outputValue = max(0.0, cand.outputValue + rawCand.museumDirect * (freshRepl - rawCand.museumReplacementPrice));
					cand.museumReplacementPrice = freshRepl;
				}
				int surplusQty = max(0, rawCand.yieldQty - rawCand.museumDirect);
				if (surplusQty > 0 && rawCand.resaleUnitPrice > 0) {
					int execOut = smmDFCExecutableResalePriceFrom(rawCand.resaleUnitPrice, liveOutMp, 0, 0);
					int deltaOut = surplusQty * (execOut - rawCand.resaleUnitPrice);
					cand.outputValue = max(0.0, cand.outputValue + deltaOut);
					cand.resaleUnitPrice = execOut;
				}
			}
			float newInputCost = rawCand.inputCost;
			int newCashCost = rawCand.cashCost;
			boolean priceOk = true;
			foreach j, rawIp in rawCand.ingredients {
				SmmDFCIngredientPlan ip;
				ip.it = rawIp.it;
				ip.needed = rawIp.needed;
				ip.useOwned = rawIp.useOwned;
				ip.toBuy = rawIp.toBuy;
				ip.useNpc = rawIp.useNpc;
				ip.buyLimit = rawIp.buyLimit;
				ip.priceCap = rawIp.priceCap;
				ip.totalCost = rawIp.totalCost;
				ip.cashCost = rawIp.cashCost;
				if (!ip.useNpc && ip.toBuy > 0 && (mallCache contains ip.it)) {
					int liveMp = mallCache[ip.it];
					if (liveMp <= 0 || (ip.priceCap > 0 && liveMp > ip.priceCap)) {
						priceOk = false;
						break;
					}
					int deltaCash = ip.toBuy * (liveMp - ip.buyLimit);
					ip.buyLimit = liveMp;
					ip.cashCost = ip.toBuy * liveMp;
					ip.totalCost += deltaCash;
					newCashCost += deltaCash;
					newInputCost += deltaCash;
				}
				cand.ingredients[j] = ip;
			}
			if (!priceOk) continue;
			cand.inputCost = newInputCost;
			cand.cashCost = newCashCost;
			cand.netProfit = cand.outputValue - cand.inputCost;
			cand.profitPerCraft = cand.netProfit / max(1, cand.turnsPerCraft);

			if (cand.inputCost > maxIngCost) continue;
			if (!smmDFCCashAllowedFrom(cand.cashCost, spendBudget, myMeat, meatReserve, buyFenced)) continue;
			if (cand.profitPerCraft < minProfit) continue;
			if (!best.valid || cand.profitPerCraft > best.profitPerCraft) best = cand;
		}
		return best;
	}

	boolean autoRepair = to_boolean(get_property("autoRepairBoxServants"));
	boolean freeCookIntrinsic = smmDFCFreeCookIntrinsic(have_chef(), autoRepair);
	boolean freeMixIntrinsic = smmDFCFreeMixIntrinsic(have_bartender(), have_skill($skill[Cocktail Magic]), autoRepair);
	SmmDFCInterceptors interceptors = smmDFCInterceptors();
	boolean knoll = knoll_available();
	class playerClass = my_class();
	SmmDFCPrereqs prereqs = smmDFCSnapshotPrereqsLive();

	// Stage 1: fast local pre-filter (0 live mall/Pricegun requests).
	item [int] shortlist;
	float [item] quickScore;
	string [item] modes;
	int [item] yields;
	int [item] turnsMap;

	foreach it in $items[] {
		if (!it.tradeable) continue;
		if (failedProducts contains it) continue;
		string ct = craft_type(it);
		string mode = smmDFCCraftMode(ct, freeCookIntrinsic, freeMixIntrinsic, knoll);
		if (mode == "" || smmDFCIntercepted(ct, interceptors) || !smmDFCModeAllowedForPass(mode, pass)) continue;
		if (!smmDFCHasRecipePrereqsFrom(ct, prereqs.ownedSkills, prereqs.hasRange, prereqs.hasCocktailKit, prereqs.hasHammer, prereqs.hasPliers)) continue;
		int turns = smmDFCBaseTurns(ct, freeCookIntrinsic, freeMixIntrinsic, knoll);
		if (turns <= 0 || smmDFCModeRemaining(pools, mode) < turns) continue;
		int [item] recipe = get_ingredients(it);
		if (count(recipe) == 0) continue;
		int y = smmDFCRecipeYield(it, playerClass);
		int outQuick = smmDFCQuickPrice(it, false);
		if (outQuick <= 0) continue;
		float inQuick = 0.0;
		boolean ok = true;
		foreach ing, qty in recipe {
			int p = smmDFCQuickPrice(ing, true);
			if (p <= 0 && smmDFCLiveConsumableOwned(ing) < qty) { ok = false; break; }
			inQuick += qty * p;
		}
		if (!ok || inQuick > maxIngCost) continue;
		float estProfit = (outQuick * y - inQuick) / turns;
		if (estProfit < minProfit * 0.5) continue;
		shortlist[count(shortlist)] = it;
		quickScore[it] = estProfit;
		modes[it] = mode;
		yields[it] = y;
		turnsMap[it] = turns;
	}

	sort shortlist by -quickScore[value];

	// Stage 2: Pricegun-validated evaluation on top candidates.
	int evaluated = 0;
	int reqStart = smmPGRequests;
	foreach i, product in shortlist {
		if (evaluated >= 25) break;
		int remLookups = max(0, lookupsLeft - (smmPGRequests - reqStart));
		SmmDFCCandidate cand = smmDFCEvaluateLive(
			product, modes[product], yields[product], turnsMap[product],
			spendBudget, myMeat, meatReserve, buyFenced,
			minProfit, maxIngCost, mallCache, remLookups);
		evaluated += 1;
		if (!cand.valid) continue;
		if (!best.valid || cand.profitPerCraft > best.profitPerCraft) best = cand;
	}
	return best;
}

// ---------------------------------------------------------------------------
// Execution

boolean smmDFCBuyFenced() {
	return smmDGet(kSmmDBuyFenceKey) != "" || smmSpendDryRun() || smmDSpendReady() != "";
}

SmmDFCResult smmDFCProcess(string taskId, boolean simulate) {
	SmmDFCResult res;
	string modeSetting = smmDFCNormalizeMode(smmDSetting("freeCrafts"));
	if (modeSetting == "off") {
		res.note = "smm.daily.freeCrafts is off";
		smmDFCNote(taskId, res.note);
		return res;
	}
	if (smmDFCIo("fight", "", "") == "true") {
		res.problem = "cannot run free.crafts during combat";
		smmDTaskProblem = res.problem;
		smmDFCNote(taskId, res.problem);
		return res;
	}
	if (smmDFCIo("choice", "", "") == "true") {
		res.problem = "cannot run free.crafts during an open choice";
		smmDTaskProblem = res.problem;
		smmDFCNote(taskId, res.problem);
		return res;
	}

	string epoch = smmDEpoch();
	if (smmDGet(kSmmDFCMismatchKey) == epoch) {
		res.note = "free.crafts already halted today on a counter/inventory mismatch";
		smmDFCNote(taskId, res.note);
		return res;
	}

	SmmDFCPools pools = smmDFCReadPools();
	if (smmDFCTotalRemaining(pools) <= 0) {
		res.note = "all 6 daily free-craft pools are already spent";
		smmDFCNote(taskId, res.note);
		return res;
	}

	if (smmDFCInigosIntercepts(smmDFCIo("inigos", "", "").to_int())) {
		res.note = "Inigo's Incantation of Inspiration (>=5 turns) is active; deferring free.crafts";
		smmDFCNote(taskId, res.note);
		return res;
	}

	int minProfit = max(0, smmDSettingInt("freeCraftsMinProfit"));
	int maxLookups = max(0, smmDSettingInt("freeCraftsMaxLookups"));
	int maxIngCost = max(1, smmDSettingInt("freeCraftsMaxIngredientCost"));
	int meatReserve = smmDFCMeatReserve();
	int [item] mallCache;
	boolean [item] mallLiveRefreshed;
	boolean [item] failedProducts;
	int reqStart = smmPGRequests;
	// Only the isolated offline fixtures may exercise the transaction loop.
	boolean reportOnly = !simulate || !smmDTestMode || !smmDFCTestCandidatesOverride
		|| !smmDFCTestPoolsOverride || smmDFCTestIo == "" || smmDIsDryRun() || smmSpendDryRun();
	buffer reportBuf;

	// Pass order: COOKING-only -> MIXING-only -> GENERAL (which can use any mode).
	string [int] passes = { 0: kSmmDFCModeCooking, 1: kSmmDFCModeMixing, 2: kSmmDFCModeGeneral };

	foreach pIdx, pass in passes {
		pools = smmDFCReadPools();
		if (pass == kSmmDFCModeCooking && smmDFCCookingOnlyRemaining(pools) <= 0) continue;
		if (pass == kSmmDFCModeMixing && smmDFCMixingOnlyRemaining(pools) <= 0) continue;
		if (pass == kSmmDFCModeGeneral && smmDFCGeneralRemaining(pools) <= 0) continue;

		// Compute each pass's Pricegun lookup allowance once before its loop so
		// repeated iterations cannot drain lookups reserved for later passes.
		int passStartReq = smmPGRequests;
		int passBudget = smmDFCPassLookupCap(pass, pools, max(0, maxLookups - (smmPGRequests - reqStart)));

		int guard = 0;
		while (guard < 60) {
			guard += 1;
			pools = smmDFCReadPools();
			if (pass == kSmmDFCModeCooking && smmDFCCookingOnlyRemaining(pools) <= 0) break;
			if (pass == kSmmDFCModeMixing && smmDFCMixingOnlyRemaining(pools) <= 0) break;
			if (pass == kSmmDFCModeGeneral && smmDFCGeneralRemaining(pools) <= 0) break;

			int spendBudget = smmDFCIo("spend_budget", "", "").to_int();
			int myMeat = smmDFCIo("meat", "", "").to_int();
			boolean buyFenced = smmDFCBuyFenced();
			int passLookups = max(0, passBudget - (smmPGRequests - passStartReq));

			SmmDFCCandidate choice = smmDFCSelectBest(
				pass, pools, spendBudget, myMeat, meatReserve,
				buyFenced, minProfit, maxIngCost, mallCache, failedProducts, passLookups);
			if (!choice.valid) break;

			if (reportOnly) {
				string line = "report [" + pass + "]: would craft " + choice.yieldQty + " " + choice.product
					+ " (" + choice.mode + ", est +" + round(choice.netProfit) + " Meat, cash " + choice.cashCost + ")";
				if (reportBuf.length() > 0) reportBuf.append("; ");
				reportBuf.append(line);
				smmDFCNote(taskId, line);
				break;
			}

			// Pre-buy live mall_price refresh for the output product (when crediting
			// Museum replacement or resale value) and all unrefreshed buy_mall
			// ingredients so stale 24h quotes cannot strand inputs or falsely
			// blacklist a profitable recipe.
			boolean refreshedAny = false;
			boolean needsOutputRefresh = choice.product.tradeable
				&& (choice.museumDirect > 0 || choice.resaleUnitPrice > 0);
			if (needsOutputRefresh && !(mallLiveRefreshed contains choice.product)) {
				int liveOutMp = smmDFCIo("mall_price", choice.product.to_int().to_string(), "").to_int();
				mallCache[choice.product] = liveOutMp;
				mallLiveRefreshed[choice.product] = true;
				refreshedAny = true;
			}
			foreach i, ip in choice.ingredients {
				if (ip.useNpc || ip.toBuy <= 0) continue;
				if (mallLiveRefreshed contains ip.it) continue;
				string ingId = ip.it.to_int().to_string();
				int liveMp = smmDFCIo("mall_price", ingId, "").to_int();
				mallCache[ip.it] = liveMp;
				mallLiveRefreshed[ip.it] = true;
				refreshedAny = true;
			}
			if (refreshedAny) continue;

			// Acquire any missing ingredients cleanly within budget/reserve.
			// Record actual observed Meat spend immediately so partial or
			// aborted crafts are still reflected in totalCashSpent.
			int [item] ingredientBefore;
			int [item] protectedBefore;
			foreach i, ip in choice.ingredients {
				string id = ip.it.to_int().to_string();
				ingredientBefore[ip.it] = smmDFCIo("inv", id, "").to_int();
				protectedBefore[ip.it] = smmDFCIo("protected", id, "").to_int();
			}
			boolean acquired = true;
			int cashThisCraft = 0;
			foreach i, ip in choice.ingredients {
				if (ip.toBuy <= 0) continue;
				string ingId = ip.it.to_int().to_string();
				int meatBeforeBuy = smmDFCIo("meat", "", "").to_int();
				int got = 0;
				if (ip.useNpc) {
					got = smmDFCIo("buy_npc", ingId, ip.toBuy.to_string()).to_int();
				} else {
					got = smmDFCIo("buy_mall", ingId, ip.toBuy + ":" + ip.buyLimit).to_int();
					// Live-refresh mall price after any mall buy attempt (keeping 0 cached on sellout).
					int postMp = smmDFCIo("mall_price", ingId, "").to_int();
					mallCache[ip.it] = max(0, postMp);
					mallLiveRefreshed[ip.it] = true;
				}
				int meatAfterBuy = smmDFCIo("meat", "", "").to_int();
				int paid = max(0, meatBeforeBuy - meatAfterBuy);
				if (paid == 0 && got > 0) paid = got * ip.buyLimit;
				cashThisCraft += paid;
				res.totalCashSpent += paid;
				if (got < ip.toBuy) {
					smmDFCNote(taskId, "could only buy " + got + "/" + ip.toBuy + " " + ip.it + " for " + choice.product + "; skipping candidate");
					acquired = false;
					break;
				}
			}
			if (!acquired) {
				failedProducts[choice.product] = true;
				continue;
			}

			// Final pre-craft ingredient protection check: never consume protected copies.
			boolean safe = true;
			foreach i, ip in choice.ingredients {
				string ingId = ip.it.to_int().to_string();
				int invNow = smmDFCIo("inv", ingId, "").to_int();
				int protNow = smmDFCIo("protected", ingId, "").to_int();
				if (!smmDFCFreshBuyConsumableFrom(ingredientBefore[ip.it], invNow, protectedBefore[ip.it], ip.needed)) {
					smmDFCNote(taskId, "refused craft of " + choice.product + ": " + ip.it
						+ " has only " + max(0, invNow - protNow) + " unprotected copies (need " + ip.needed + "); skipping candidate");
					safe = false;
					break;
				}
			}
			if (!safe) {
				failedProducts[choice.product] = true;
				continue;
			}

			string prodId = choice.product.to_int().to_string();

			// Confirm exact base turn cost and zero paid turns right before crafting.
			if (smmDFCIo("creatable_free", prodId, choice.yieldQty + ":" + choice.turnsPerCraft) != "true") {
				smmDFCNote(taskId, "recipe is no longer a verified 0-turn free craft: " + choice.product + "; skipping candidate");
				failedProducts[choice.product] = true;
				continue;
			}

			SmmDFCPools beforePools = smmDFCReadPools();
			int invBefore = smmDFCIo("inv", prodId, "").to_int();
			int advBefore = smmDFCIo("adv", "", "").to_int();

			boolean ok = smmDFCIo("create", prodId, choice.yieldQty.to_string()) == "true";

			SmmDFCPools afterPools = smmDFCReadPools();
			int invAfter = smmDFCIo("inv", prodId, "").to_int();
			int advAfter = smmDFCIo("adv", "", "").to_int();

			string deltaErr = !ok
				? ("create(" + choice.yieldQty + ", " + choice.product + ") returned false")
				: smmDFCVerifyCraftDelta(
					choice.mode, choice.turnsPerCraft, choice.yieldQty,
					beforePools, afterPools, invBefore, invAfter, advBefore, advAfter);
			if (deltaErr != "") {
				res.stoppedOnMismatch = true;
				res.problem = "free.crafts mismatch on " + choice.product + ": " + deltaErr;
				smmDSet(kSmmDFCMismatchKey, epoch);
				smmDTaskProblem = res.problem;
				smmDFCNote(taskId, res.problem);
				return res;
			}

			int gained = max(0, invAfter - invBefore);
			res.crafted += 1;
			res.totalItemsMade += gained;
			res.estimatedProfit += choice.netProfit;
			smmDFCNote(taskId, "crafted " + gained + " " + choice.product + " (" + choice.mode
				+ ", cash " + cashThisCraft + ", est net +" + round(choice.netProfit) + " Meat)");
		}
	}

	if (reportOnly) {
		if (reportBuf.length() > 0) {
			res.note = reportBuf.to_string();
		} else {
			res.note = "report: no profitable Museum-safe free craft cleared threshold/budget";
			smmDFCNote(taskId, res.note);
		}
	} else if (!res.stoppedOnMismatch) {
		if (res.crafted == 0) {
			res.note = "no profitable Museum-safe free craft cleared threshold/budget";
			smmDFCNote(taskId, res.note);
		} else {
			res.note = "crafted " + res.crafted + " batches (" + res.totalItemsMade + " items, cash "
				+ res.totalCashSpent + " Meat, est net +" + round(res.estimatedProfit) + " Meat)";
			smmDFCNote(taskId, res.note);
		}
	}
	return res;
}

// ---------------------------------------------------------------------------
// Task hooks for smmDailyTasks.ash

string smmDFCReadyFrom(string mode, boolean mismatch, SmmDFenceInspect fence, int rolloverAt,
		int secondsLeft, int remaining, string spendProblem, boolean feasible) {
	if (mode == "off") return "smm.daily.freeCrafts is off";
	if (mismatch) return "free.crafts halted today after a counter/inventory mismatch";
	if (!fence.ok) return fence.reason == "" ? "unsafe fence" : fence.reason;
	if (rolloverAt <= 0 || secondsLeft <= 120) return "unknown or imminent rollover";
	if (remaining <= 0) return "all 6 daily free-craft pools are used";
	if (!feasible) return spendProblem != "" ? spendProblem : "no compatible free craft available";
	return "";
}

string smmDFCReady() {
	string mode = smmDFCNormalizeMode(smmDSetting("freeCrafts"));
	SmmDFenceInspect fence = smmDFenceInspect();
	int at = smmDTestMode && smmDTestSecondsToRollover >= 0 ? 1 : rollover();
	SmmDFCPools pools = smmDFCReadPools();
	string reason = smmDFCReadyFrom(mode, smmDGet(kSmmDFCMismatchKey) == smmDEpoch(),
		fence, at, smmDSecondsToRollover(), smmDFCTotalRemaining(pools), "", true);
	if (reason != "") return reason;
	boolean previous = smmMuseumSetCacheOnly(true);
	try {
		boolean feasible = smmDFCHasAnyFeasibleLane(pools, !smmDFCBuyFenced());
		return smmDFCReadyFrom(mode, false, fence, at, smmDSecondsToRollover(), smmDFCTotalRemaining(pools),
			smmDSpendReady(), feasible);
	} finally { smmMuseumSetCacheOnly(previous); }
}

SmmDFCResult smmDFCExecute(string taskId) {
	boolean previous = smmMuseumSetCacheOnly(true);
	boolean readOnly = smmSpendSetReadOnly(true);
	try {
		if (smmDFCNormalizeMode(smmDSetting("freeCrafts")) == "act")
			smmDFCNote(taskId, "act is locked; reporting only");
		return smmDFCProcess(taskId, false);
	} finally {
		smmSpendSetReadOnly(readOnly);
		smmMuseumSetCacheOnly(previous);
	}
}

void smmDFCRun() {
	try { smmDFCExecute("free.crafts"); }
	finally { smmPricegunFlush(); }
}
