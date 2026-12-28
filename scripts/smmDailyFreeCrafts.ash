// smmDaily: daily free-crafting arbitrage worker (#732).
//
// Reports four disjoint pools from sixteen sources. Execution remains locked.
// Validates resale demand and prices through Pricegun (smmPricegun / smmSpend /
// smmNRMarketFrom) and smmDailyLiquidValue, respects smmSpendBudget() and Meat
// reserves, strictly protects Museum-needed and smm.IR.keepItem.<id> copies
// (never touching Display Case copies, obeying smm.dcAllowRemoval = false),
// and retains the old delta checks for offline simulation.
//
// The transaction loop uses smmDFCIo() / smmDFCReadPools(), which
// offline tests replace with stand-ins.

import <smmDailyGate.ash>
import <smmCraftRecipes.ash>

boolean smmDFCSettings =
	smmDDeclare("freeCraftsMaxZeroTurn", "0", "zero-turn operations per proposed route (0 disables reporting)")
	&& smmDDeclare("freeCraftsPlans", "off", "off or report, crafting plans once compatible charges run out (act is locked to reporting)")
	&& smmDDeclare("freeCraftsInigos", "off", "off or act, advisory MP hold and lazy cast (transport locked)")
	&& smmDDeclare("freeCraftsMinProfit", "500", "minimum net Meat profit per free craft to execute (default 500)")
	&& smmDDeclare("freeCraftsMaxLookups", "40", "maximum live Pricegun lookups per free.crafts run (default 40)")
	&& smmDDeclare("freeCraftsMaxIngredientCost", "100000", "maximum total ingredient cost per single free craft (default 100000)");

string kSmmDFCModeCooking = "COOKING";
string kSmmDFCModeMixing = "MIXING";
string kSmmDFCModeGeneral = "GENERAL";

string kSmmDFCMismatchKey = "_smm.daily.freeCraftsMismatch";
string kSmmDFCZeroReportKey = "_smm.daily.freeCraftsZeroReport";
string kSmmDFCPlanReportKey = "_smm.daily.freeCraftsPlansReport";
string kSmmDFCPlansUsedKey = "_smm.daily.freeCraftsPlansUsed";
string kSmmDFCFenceProps = "autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|autoSatisfyWithCloset|autoSatisfyWithStorage|autoSatisfyWithStash|autoCraft|autoBuyPriceLimit|requireBoxServants|requireSewerTestItems";

record SmmDFCPools {
	int wand;
	int concentrate;
	int anvil;
	int jackhammer;
	int pliers;
	int inigo;
	int tea;
	int bondo;
	int homebodyl;
	int plans;
	boolean blockedSmith;
	boolean blockedGeneral;
	boolean inconsistent;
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
	return max(0, p.cookbookbat) + max(0, p.elfGuard) + p.wand + p.concentrate;
}

int smmDFCMixingOnlyRemaining(SmmDFCPools p) {
	return max(0, p.oldSchool);
}

int smmDFCGeneralRemaining(SmmDFCPools p) {
	return max(0, p.rapid) + max(0, p.cornerCutter) + max(0, p.holiday);
}

int smmDFCSmithRemaining(SmmDFCPools p) {
	return p.anvil + p.jackhammer + p.pliers;
}

int smmDFCAnySmithRemaining(SmmDFCPools p) {
	// GENERAL can still fund cooking and mixing when smithing is blocked.
	return (p.blockedSmith ? 0 : smmDFCSmithRemaining(p)) + smmDFCGeneralRemaining(p);
}

int smmDFCTotalRemaining(SmmDFCPools p) {
	return smmDFCCookingOnlyRemaining(p) + smmDFCMixingOnlyRemaining(p) + smmDFCAnySmithRemaining(p);
}

int smmDFCModeRemaining(SmmDFCPools p, string mode) {
	if (mode == kSmmDFCModeCooking) return smmDFCCookingOnlyRemaining(p) + smmDFCGeneralRemaining(p);
	if (mode == kSmmDFCModeMixing) return smmDFCMixingOnlyRemaining(p) + smmDFCGeneralRemaining(p);
	if (mode == kSmmDFCModeGeneral) return smmDFCAnySmithRemaining(p);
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

// Compatibility helpers for the original interceptor checks.
boolean smmDFCInigosIntercepts(int inigosTurns) {
	return inigosTurns >= 5;
}

boolean smmDFCThorsIntercepts(boolean thorsEquipped, int thorsUsed) {
	return thorsEquipped && thorsUsed < 10;
}

// Classify KoLmafia's craft_type(item) string into one of the three free-craft
// modes, or "" if the recipe does not consume a finite crafting charge.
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
	return "";
}

string smmDFCCraftMode(string craftType, boolean freeCookIntrinsic, boolean freeMixIntrinsic, boolean knollAvailable) {
	return smmDFCCraftMode(craftType, freeCookIntrinsic, freeMixIntrinsic, knollAvailable, false, false);
}

// Base free-craft turns required per craft for a supported craft_type().
int smmDFCBaseTurns(string craftType, boolean freeCookIntrinsic, boolean freeMixIntrinsic, boolean knollAvailable) {
	string mode = smmDFCCraftMode(craftType, freeCookIntrinsic, freeMixIntrinsic, knollAvailable);
	if (mode == "") return 0;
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
	if (craftType.starts_with("Meatsmithing") && !hasHammer && !craftType.contains_text("(depleted Grimacite hammer)")) return false;
	if (craftType.starts_with("Jewelry-making pliers") && !hasPliers) return false;
	matcher tag = create_matcher("\\(([^()]+)\\)", craftType);
	while (find(tag)) {
		string req = group(tag, 1);
		if (req == "fancy" || req == "not Innabox") continue;
		if (req == "depleted Grimacite hammer" && ownedSkills[req]) continue;
		if (req == "Eldritch Intellect" || req == "Pastamastery" || req == "Transcendental Noodlecraft"
			|| req == "Advanced Saucecrafting" || req == "The Way of Sauce"
			|| req == "Deep Saucery" || req == "Tempuramancy"
			|| req == "Advanced Cocktailcrafting" || req == "Superhuman Cocktailcrafting"
			|| req == "Salacious Cocktailcrafting" || req == "Armorcraftiness"
			|| req == "Super-Advanced Meatsmithing" || req == "Really Expensive Jewelrycrafting") {
			if (!(ownedSkills contains req) || !ownedSkills[req]) return false;
			continue;
		}
		// Unknown or unmodeled restriction (e.g. gender-locked): fail closed.
		return false;
	}
	return true;
}

SmmDFCPrereqs smmDFCSnapshotPrereqsLive() {
	SmmDFCPrereqs p;
	foreach name in $strings[Eldritch Intellect, Pastamastery, Transcendental Noodlecraft, Advanced Saucecrafting, The Way of Sauce, Deep Saucery, Tempuramancy, Advanced Cocktailcrafting, Superhuman Cocktailcrafting, Salacious Cocktailcrafting, Armorcraftiness, Super-Advanced Meatsmithing, Really Expensive Jewelrycrafting] {
		skill sk = name.to_skill();
		if (sk != $skill[none] && have_skill(sk) && is_unrestricted(sk)) p.ownedSkills[name] = true;
	}
	p.ownedSkills["depleted Grimacite hammer"] = item_amount($item[depleted Grimacite hammer]) > 0;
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
		if (smmDFCAnySmithRemaining(pools) > 0) laterPasses += 1;
	} else if (pass == kSmmDFCModeMixing) {
		if (smmDFCAnySmithRemaining(pools) > 0) laterPasses += 1;
	}
	if (laterPasses <= 0) return rem;
	if (rem <= laterPasses) return 0;
	int perLater = max(1, min(10, rem / (laterPasses + 1)));
	return max(0, rem - laterPasses * perLater);
}

int smmDFCRecipeYield(item result, class playerClass) {
	if (!smmCraftLoad() || !(smmCraftRecipes contains result)) return 0;
	return smmDFCExpectedYield(smmCraftRecipes[result], playerClass);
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
int smmDFCRestockingPrice(int listing, int mall, int saleUnit) {
    if (mall<=0 || saleUnit<=0 || listing<0 || listing>=1000000 ||
        (listing>0 && (listing<0.90*mall || listing>1.10*mall))) return 0;
    return listing==0 ? saleUnit : min(saleUnit,listing);
}

int smmDFCRetainTarget(boolean verified, boolean exceptionAllowed, boolean scarce, int first, int tenth, int keep) {
    if (!verified || first<=0 || tenth<=0) return -1;
    if (scarce) return max(first,keep);
    return exceptionAllowed ? min(first,tenth) : first;
}

int smmDFCExecutableResalePriceFrom(int marketPrice, int mallPrice, int shopAmt, int shopPr) {
	if (marketPrice <= 0 || mallPrice <= 0) return 0;
	int price = min(marketPrice, mallPrice);
	if (shopAmt > 0) return shopPr<=0 ? 0 : smmDFCRestockingPrice(shopPr,mallPrice,price);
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
	if ((mode == "ZERO" ? turnsExpected != 0 : turnsExpected <= 0) || yieldExpected <= 0) return "invalid expected craft delta";
	if (advAfter > advBefore) return "unexpected adventure gain";
	if (advAfter < advBefore)
		return "craft spent paid adventures (" + advBefore + " -> " + advAfter + ")";
	int gained = invAfter - invBefore;
	if (gained != yieldExpected)
		return "inventory delta mismatch (expected +" + yieldExpected + ", got +" + gained + ")";

	if (mode == kSmmDFCModeGeneral && (before.blockedSmith || after.blockedSmith)) return "unauthorized smithing source";
	if (before.inconsistent || after.inconsistent || before.blockedGeneral || after.blockedGeneral
			|| before.inigo != after.inigo || before.tea != after.tea || before.bondo != after.bondo
			|| before.homebodyl != after.homebodyl || before.plans != after.plans)
		return "unreconciled or reserved source delta";
	if (after.wand < 0 || after.concentrate < 0 || after.anvil < 0 || after.jackhammer < 0 || after.pliers < 0
			|| after.cookbookbat < 0 || after.elfGuard < 0 || after.oldSchool < 0 || after.rapid < 0
			|| after.cornerCutter < 0 || after.holiday < 0) return "negative charge balance";
	if (after.wand > before.wand || after.concentrate > before.concentrate || after.anvil > before.anvil
			|| after.jackhammer > before.jackhammer || after.pliers > before.pliers
			|| after.cookbookbat > before.cookbookbat || after.elfGuard > before.elfGuard
			|| after.oldSchool > before.oldSchool || after.rapid > before.rapid
			|| after.cornerCutter > before.cornerCutter || after.holiday > before.holiday)
		return "individual free-craft pool counter moved backwards";

	int smithDelta = smmDFCSmithRemaining(before) - smmDFCSmithRemaining(after);
	if (smithDelta != 0 && mode != kSmmDFCModeGeneral) return "unexpected smithing charge";
	int cookDelta = smmDFCCookingOnlyRemaining(before) - smmDFCCookingOnlyRemaining(after);
	int mixDelta = smmDFCMixingOnlyRemaining(before) - smmDFCMixingOnlyRemaining(after);
	int genDelta = smmDFCGeneralRemaining(before) - smmDFCGeneralRemaining(after);

	if (cookDelta < 0 || mixDelta < 0 || genDelta < 0)
		return "free-craft pool counter moved backwards (cook=" + cookDelta + ", mix=" + mixDelta + ", gen=" + genDelta + ")";

	if (mode == "ZERO") return cookDelta == 0 && mixDelta == 0 && genDelta == 0 ? "" : "zero-turn charge consumed";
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
		if (smithDelta + genDelta != turnsExpected)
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

// KoLmafia r29564 ConcoctionDatabase.getFree*Turns. Persistent balances
// and reserved effects are visible to native crafting but not authorized.
int smmDFCReservedGeneral(SmmDFCPools p) {
	return p.inigo + p.tea + p.bondo + p.homebodyl + p.plans;
}

boolean smmDFCReconciled(SmmDFCPools p, int general, int cooks, int mixes, int smiths) {
	return general == smmDFCGeneralRemaining(p) + smmDFCReservedGeneral(p)
		&& cooks == smmDFCCookingOnlyRemaining(p) && mixes == smmDFCMixingOnlyRemaining(p)
		&& smiths == smmDFCSmithRemaining(p);
}

SmmDFCPools smmDFCPolicy(SmmDFCPools p, boolean jackPhysical, boolean pliersEquipped) {
	p.blockedGeneral = smmDFCReservedGeneral(p) > 0;
	p.blockedSmith = (p.jackhammer > 0 && !jackPhysical) || (p.pliers > 0 && !pliersEquipped);
	return p;
}

SmmDFCPools smmDFCCopyPools(SmmDFCPools p) {
	return new SmmDFCPools(p.wand,p.concentrate,p.anvil,p.jackhammer,p.pliers,p.inigo,p.tea,p.bondo,
		p.homebodyl,p.plans,p.blockedSmith,p.blockedGeneral,p.inconsistent,p.cookbookbat,p.elfGuard,
		p.oldSchool,p.rapid,p.cornerCutter,p.holiday);
}

boolean smmDFCNativeSkill(skill sk) {
	return have_skill(sk) && is_unrestricted(sk);
}

SmmDFCPools smmDFCReadPools() {
	if (smmDTestMode && smmDFCTestPoolsOverride) return smmDFCCopyPools(smmDFCTestPools);
	SmmDFCPools p = smmDFCPoolsFrom(
		in_terrarium($familiar[Cookbookbat]) && is_unrestricted($familiar[Cookbookbat]), smmDGet("_cookbookbatCrafting").to_int(),
		smmDFCNativeSkill($skill[Elf Guard Cooking]), smmDGet("_elfGuardCookingUsed").to_int(),
		smmDFCNativeSkill($skill[Old-School Cocktailcrafting]), smmDGet("_oldSchoolCocktailCraftingUsed").to_int(),
		smmDFCNativeSkill($skill[Rapid Prototyping]), smmDGet("_rapidPrototypingUsed").to_int(),
		my_adventures() > 0 && smmDFCNativeSkill($skill[Expert Corner-Cutter]), smmDGet("_expertCornerCutterUsed").to_int(),
		smmDFCNativeSkill($skill[Holiday Multitasking]), smmDGet("_holidayMultitaskingUsed").to_int());
	item wand = to_item(12223);
	item jack = to_item(4927);
	item pliers = to_item(7709);
	p.wand = smmDFCPoolRemaining(is_unrestricted(wand) && item_amount(wand) + equipped_amount(wand) > 0,
		smmDGet("_legendaryPastaWandCrafting").to_int(), 5);
	p.anvil = smmDFCPoolRemaining(get_workshed() == to_item(6965), smmDGet("_warbearAutoAnvilCrafting").to_int(), 5);
	p.jackhammer = smmDFCPoolRemaining(available_amount(jack) > 0, smmDGet("_legionJackhammerCrafting").to_int(), 3);
	p.pliers = smmDFCPoolRemaining(item_amount(pliers) + closet_amount(pliers) + equipped_amount(pliers) > 0,
		smmDGet("_thorsPliersCrafting").to_int(), 10);
	p.homebodyl = is_unrestricted(to_item(10815)) ? smmDGet("homebodylCharges").to_int() : 0;
	p.plans = is_unrestricted(to_item(11861)) ? smmDGet("craftingPlansCharges").to_int() : 0;
	p.inigo = have_effect(to_effect(716)) / 5;
	p.tea = have_effect(to_effect(1989)) / 5;
	p.concentrate = have_effect(to_effect(2837)) / 5;
	p.bondo = have_effect(to_effect(3133)) / 5;
	p.inconsistent = p.homebodyl < 0 || p.plans < 0 || !smmDFCReconciled(p, free_crafts(), free_cooks(), free_mixes(), free_smiths());
	return smmDFCPolicy(p, item_amount(jack) + equipped_amount(jack) > 0, have_equipped(pliers) && is_unrestricted(pliers));
}

int smmDFCAuditRemaining(SmmDFCPools p) {
	if (p.inconsistent || p.blockedGeneral) return 0;
	return smmDFCTotalRemaining(p);
}

int smmDFCAuditRemaining() {
	return smmDFCAuditRemaining(smmDFCReadPools());
}

int smmDFCLiveProtectedCopiesFor(item it, int inv) {
	if (it == $item[none] || inv <= 0) return 0;
	int keepItem = max(0, get_property("smm.IR.keepItem." + it.to_int()).to_int());
	int runReserve = smmRunReserve(it);
	int floorKeep = max(max(keepItem, runReserve), max(smmMuseumDepositKeep(it),smmMuseumCraftHeld(it)));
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

// r29564 chooses the more plentiful ingredient, breaking ties by cached
// price. Only the fenced native choice may be submitted. Never price a buy
// over a usable substitute when the native choice would consume a hold.
item smmDFCResolveFrom(item ing, item alt, int need, int owned, int other, int spare, int otherSpare, item nativeChoice) {
	if (alt == $item[none]) return ing;
	item chosen = owned > other ? ing : other > owned ? alt : nativeChoice;
	if (chosen != ing && chosen != alt) return $item[none];
	if ((chosen == ing ? spare : otherSpare) < need && max(spare, otherSpare) >= need) return $item[none];
	return chosen;
}

int [item] smmDFCResolvedInputs(item product) {
	int [item] inputs = smmCraftInputs(product);
	int [item] resolved;
	foreach ing, n in inputs {
		item alt = smmCraftAlternative(ing);
		item chosen = ing;
		if (alt != $item[none]) {
			int [item] nativeInputs = get_ingredients(product);
			item nativeChoice = nativeInputs[alt] == n ? alt : nativeInputs[ing] == n ? ing : $item[none];
			chosen = smmDFCResolveFrom(ing, alt, n, item_amount(ing), item_amount(alt),
				smmDFCLiveConsumableOwned(ing), smmDFCLiveConsumableOwned(alt), nativeChoice);
			if (chosen == $item[none]) {
				clear(resolved);
				return resolved;
			}
		}
		resolved[chosen] += n;
	}
	return resolved;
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

boolean smmDFCServantSafe(string method, boolean chef, boolean bartender, boolean repair, int adv, int general) {
	if (method == "COOK_FANCY" || method == "MIX_FANCY")
		return !repair && (method == "COOK_FANCY" ? !chef : !bartender) && (adv > 0 || general > 0);
	return method == "SMITH" || method == "SSMITH";
}

boolean smmDFCMethodSafe(item product, SmmDFCPools p) {
	if (!smmCraftLoad() || !(smmCraftRecipes contains product) || p.inconsistent || p.blockedGeneral) return false;
	string method = smmCraftRecipes[product].method;
	if ((method == "SMITH" || method == "SSMITH") && p.blockedSmith) return false;
	return smmDFCServantSafe(method, have_chef(), have_bartender(), get_property("autoRepairBoxServants").to_boolean(),
		my_adventures(), smmDFCGeneralRemaining(p));
}

// A server status read is never made from readiness or reports. A single
// refresh covers all four duration sources, even when several are active.
boolean smmDFCRefreshEffects() {
	foreach id in $ints[716,1989,2837,3133] {
		if (have_effect(to_effect(id)) < 5) continue;
		return refresh_status();
	}
	return true;
}

boolean smmDFCInputsMatch(int [item] expected, int [item] actual) {
	if (count(expected) == 0 || count(actual) != count(expected)) return false;
	foreach ing, n in expected if (n <= 0 || actual[ing] != n) return false;
	return true;
}

boolean smmDFCFencedInputs(item product, int qty, int [item] expected) {
	SmmDFCPools p = smmDFCReadPools();
	if (!smmDFCMethodSafe(product, p) || qty != smmDFCRecipeYield(product, my_class())) return false;
	if (!smmDFCInputsMatch(expected, get_ingredients(product))) return false;
	foreach ing, n in expected if (item_amount(ing) < n) return false;
	return true;
}

// Check 0-turn free creatability under the exact same autoSatisfyWith* fence
// used by smmDFCFencedCreate() so preflight never disagrees with create().
boolean smmDFCFencedCreatableFree(int qty, int turnsExpected, item product, int [item] expected) {
	if (qty < 1 || turnsExpected < 1 || product == $item[none]) return false;
	string [string] saved;
	smmDFCSaveFence(saved);
	try {
		foreach prop in saved set_property(prop, smmDBuyFenceValue(prop));
		return smmDFCFencedInputs(product, qty, expected) && creatable_turns(product, qty, false) == turnsExpected
			&& creatable_turns(product, qty, true) == 0
			&& creatable_amount(product) >= qty;
	} finally {
		foreach prop, value in saved set_property(prop, value);
	}
}

// Create with all automatic buying and closet/storage/stash pulls disabled so
// KoLmafia can never spend unbudgeted Meat or touch protected copies.
boolean smmDFCFencedCreate(int qty, item product, int [item] expected) {
	if (qty < 1 || product == $item[none] || !smmCraftTransport("create")) return false;
	string [string] saved;
	smmDFCSaveFence(saved);
	try {
		foreach prop in saved set_property(prop, smmDBuyFenceValue(prop));
		if (!smmDFCRefreshEffects() || !smmDFCFencedInputs(product, qty, expected) || creatable_turns(product, qty, true) != 0) return false;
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

string smmDFCIo(string op, string arg1, string arg2, int [item] expected) {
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
	case "buy_npc":
	case "buy_mall":
		// The old quantity-only interface cannot establish a durable receipt.
		return "0";
	case "creatable_free": {
		item it = smmDFCParseItemArg(arg1);
		string [int] parts = split_string(arg2, ":");
		int qty = count(parts) >= 1 ? parts[0].to_int() : 0;
		int turnsExpected = count(parts) >= 2 ? parts[1].to_int() : 1;
		return smmDFCFencedCreatableFree(qty, turnsExpected, it, expected).to_string();
	}
	case "create": {
		item it = smmDFCParseItemArg(arg1);
		int qty = arg2.to_int();
		return smmDFCFencedCreate(qty, it, expected).to_string();
	}
	}
	abort("smmDFCIo: unknown operation " + op);
	return "";
}

// ---------------------------------------------------------------------------
string smmDFCIo(string op, string arg1, string arg2) {
	int [item] empty;
	return smmDFCIo(op, arg1, arg2, empty);
}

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

	int [item] recipe = smmDFCResolvedInputs(product);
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
// Reject compatible native charges excluded by policy.
record SmmDFCInterceptors {
	boolean general;
	boolean cooking;
	boolean smithing;
};

SmmDFCInterceptors smmDFCInterceptors(SmmDFCPools p) {
	return new SmmDFCInterceptors(p.blockedGeneral || p.inconsistent, false, p.blockedSmith);
}

boolean smmDFCIntercepted(string craftType, SmmDFCInterceptors x) {
	// Smithing interceptors follow the actual method, never the pass.
	return x.general || (x.cooking && craftType.starts_with("Cooking (fancy)"))
		|| (x.smithing && craftType.starts_with("Meatsmithing"));
}

// A route contains one final operation and at most one zero-turn child.
// The external multiset is for reservation only. Verify each operation against
// its own inputs so that the intermediate cannot disappear between steps.
record SmmDFCZeroRoute {
	item child;
	item product;
	int steps;
	int [item] firstInputs;
	int [item] finalInputs;
	int [item] external;
};

SmmDFCZeroRoute smmDFCZeroRoute(item product, item child, boolean knoll, path route, int left) {
	SmmDFCZeroRoute plan;
	if (left < 1 || !smmCraftLoadZero() || child == product) return plan;
	boolean zero = smmCraftZero contains product;
	if (!zero && (!(smmCraftRecipes contains product) || child == $item[none])) return plan;
	int steps = (zero ? 1 : 0) + (child == $item[none] ? 0 : 1);
	if (steps > left) return plan;
	SmmCraftMeta meta = zero ? smmCraftZero[product] : smmCraftRecipes[product];
	plan.finalInputs = smmCraftStageInputs(meta, knoll, route);
	foreach ing, qty in plan.finalInputs plan.external[ing] = qty;
	if (child != $item[none]) {
		if (!(smmCraftZero contains child) || plan.external[child] < 1) return plan;
		plan.firstInputs = smmCraftStageInputs(smmCraftZero[child], knoll, route);
		if (plan.firstInputs contains product || plan.firstInputs contains child) return plan;
		plan.external[child] -= min(plan.external[child], smmCraftZero[child].baseYield);
		if (plan.external[child] == 0) remove plan.external[child];
		foreach ing, qty in plan.firstInputs plan.external[ing] += qty;
	}
	plan.product = product;
	plan.child = child;
	plan.steps = steps;
	return plan;
}

// Cost a complete route against one stock snapshot. Only verified offers can
// fund missing units. The report supplies no offers, even for meat paste.
record SmmDFCZeroCost {
	boolean ok;
	int cash;
	float economic;
	int [item] buy;
};

SmmDFCZeroCost smmDFCZeroCost(SmmDFCZeroRoute plan, int [item] spare, int [item] unit,
		int [item] price, int [item] depth, int cashLeft, int cap) {
	SmmDFCZeroCost cost;
	if (plan.steps < 1 || count(plan.external) == 0) return cost;
	foreach ing, qty in plan.external {
		int owned = min(qty, max(0, spare[ing]));
		int missing = qty - owned;
		if (owned > 0 && unit[ing] <= 0) return cost;
		if (missing > 0) {
			if (depth[ing] < missing || price[ing] <= 0 || price[ing] > (cashLeft - cost.cash) / missing) return cost;
			cost.cash += missing * price[ing];
			cost.buy[ing] = missing;
		}
		cost.economic += owned * to_float(unit[ing]) + missing * to_float(price[ing]);
		if (cost.economic > cap) return cost;
	}
	cost.ok = true;
	return cost;
}

// Offline receipt seam only. No create adapter has a no-replay proof.
// A lost reply or a mismatch leaves the active operation quarantined.
record SmmDFCStageState {
	int [item] stock;
	int [item] floorKeep;
	int meat;
	int adv;
	SmmDFCPools pools;
	string outfit;
};

string smmDFCStageFingerprint(int [item] inputs, SmmDFCStageState prior) {
	buffer b;
	foreach ing, qty in inputs {
		if (!(prior.stock contains ing) || qty < 1 || prior.stock[ing] - prior.floorKeep[ing] < qty) return "";
		b.append(ing.to_int() + ":" + qty + ":" + prior.stock[ing] + ":" + prior.floorKeep[ing] + ",");
		item alt = smmCraftAlternative(ing);
		if (alt != $item[none]) {
			if (!(prior.stock contains alt)) return "";
			b.append(alt.to_int() + ":0:" + prior.stock[alt] + ",");
		}
	}
	return b.to_string();
}

boolean smmDFCZeroFixtureStage(string [string] ledger, string epoch, int begin, SmmDFCZeroRoute plan,
		boolean first, SmmDFCStageState prior, SmmDFCStageState post, boolean accepted, int limit) {
	if (!smmDTestMode || smmCraftFileOverride == "" || plan.steps < 1) return false;
	item product = first ? plan.child : plan.product;
	boolean zero = smmCraftZero contains product;
	if (!(prior.stock contains product) || (!zero && (first || !(smmCraftRecipes contains product)))) return false;
	string key = "zero." + epoch;
	int done = ledger[key].to_int();
	string childKey = "zeroNext." + epoch;
	string expected = begin + "/" + plan.child.to_int() + "/" + plan.product.to_int();
	if (first || plan.child == $item[none]) {
		if (ledger[childKey] != "") return false;
	} else if (ledger[childKey] != expected) return false;
	if ((zero && done >= limit) || (first && plan.steps > limit - done)) return false;
	int [item] inputs = first ? plan.firstInputs : plan.finalInputs;
	string fingerprint = smmDFCStageFingerprint(inputs, prior);
	if (fingerprint == "") return false;
	SmmCraftMeta meta = zero ? smmCraftZero[product] : smmCraftRecipes[product];
	int copies = smmDFCExpectedYield(meta, my_class());
	string mode = zero ? "ZERO" : meta.method == "COOK_FANCY" ? kSmmDFCModeCooking
		: meta.method == "MIX_FANCY" ? kSmmDFCModeMixing : kSmmDFCModeGeneral;
	if (!zero && smmDFCModeRemaining(prior.pools, mode) < 1) return false;
	string id = smmCraftBegin(ledger, epoch, "free.crafts", begin, "create", product, copies, 0, prior.outfit, fingerprint);
	if (id == "") return false;
	string problem = smmDFCVerifyCraftDelta(mode, zero ? 0 : 1, copies, prior.pools, post.pools,
		prior.stock[product], post.stock[product], prior.adv, post.adv);
	foreach ing, qty in inputs {
		if (!(post.stock contains ing) || prior.stock[ing] - post.stock[ing] != qty) return false;
		item alt = smmCraftAlternative(ing);
		if (alt != $item[none] && (!(post.stock contains alt) || prior.stock[alt] != post.stock[alt])) return false;
	}
	if (!accepted || !(post.stock contains product) || problem != "" || prior.meat != post.meat || prior.outfit != post.outfit) return false;
	if (zero) ledger[key] = (done + 1).to_string();
	if (first) {
		// Intermediate inventory is reserved for the parent, never a sale.
		ledger[childKey] = expected;
		ledger[id + ".status"] = "verified";
		ledger[id + ".intermediate"] = copies.to_string();
		remove ledger["active"];
		return smmCraftSave(ledger);
	}
	remove ledger[childKey];
	return smmCraftSettleOutput(ledger, id, product, copies, 0, 0, copies, 0, true);
}

int smmDFCZeroLimit() {
	return max(0, smmDSettingInt("freeCraftsMaxZeroTurn"));
}

int smmDFCZeroStock(item ing) {
	if (!smmDTestMode || smmDFCTestIo == "") return item_amount(ing);
	return smmDFCIo("inv", ing.to_int().to_string(), "").to_int();
}

// Match the more plentiful physical alternative. On a tie native selection
// can depend on price, so omit the route rather than querying the market.
boolean smmDFCZeroResolve(SmmDFCZeroRoute plan) {
	int [item] resolved;
	foreach ing, qty in plan.external {
		item alt = smmCraftAlternative(ing);
		item chosen = ing;
		if (alt != $item[none]) {
			if (alt == plan.child || ing == plan.child || smmDFCZeroStock(ing) == smmDFCZeroStock(alt)) return false;
			if (smmDFCZeroStock(alt) > smmDFCZeroStock(ing)) chosen = alt;
		}
		resolved[chosen] += qty;
	}
	plan.external = resolved;
	return true;
}

int [item] smmDFCTestHistorical;

int smmDFCZeroSpare(item ing) {
	if (!smmDTestMode || smmDFCTestIo == "") return smmDFCLiveConsumableOwned(ing);
	string id = ing.to_int().to_string();
	return max(0, smmDFCZeroStock(ing) - smmDFCIo("protected", id, "").to_int());
}

// Screen owned routes independently. Do not add alternatives together or
// credit sales, charge savings or collection progress from historical quotes.
boolean smmDFCZeroScreen(SmmDFCPools pools, boolean report) {
	int left = smmDFCZeroLimit();
	if (left == 0 || !smmCraftLoadZero()) return false;
	int [item] spare;
	int [item] unit;
	int [item] empty;
	boolean knoll = knoll_available();
	path route = my_path();
	int found = 0;
	boolean [item] products;
	foreach it in smmCraftZero products[it] = true;
	if (smmDFCAuditRemaining(pools) > 0) foreach it in smmCraftRecipes products[it] = true;
	foreach it in products {
		boolean zero = smmCraftZero contains it;
		if (!zero) {
			if (!smmDFCMethodSafe(it, pools)) continue;
			string ct = craft_type(it);
			string mode = smmDFCCraftMode(ct, false, false, knoll);
			if (smmDFCModeRemaining(pools, mode) < 1 || !smmDFCHasRecipePrereqsLive(ct)) continue;
		}
		SmmCraftMeta meta = zero ? smmCraftZero[it] : smmCraftRecipes[it];
		int [item] direct = smmCraftStageInputs(meta, knoll, route);
		item [int] options;
		if (zero) options[0] = $item[none];
		foreach ing, qty in direct
			if (smmCraftZero contains ing && smmDFCZeroSpare(ing) < qty)
				options[count(options)] = ing;
		foreach i, child in options {
			SmmDFCZeroRoute plan = smmDFCZeroRoute(it, child, knoll, route, left);
			if (plan.steps == 0 || !smmDFCZeroResolve(plan)) continue;
			foreach ing in plan.external {
				if (spare contains ing) continue;
				spare[ing] = smmDFCZeroSpare(ing);
				if (spare[ing] > 0) unit[ing] = smmDTestMode ? smmDFCTestHistorical[ing] : historical_price(ing);
			}
			SmmDFCZeroCost cost = smmDFCZeroCost(plan, spare, unit, empty, empty, 0, smmDSettingInt("freeCraftsMaxIngredientCost"));
			if (!cost.ok) continue;
			if (!report) return true;
			print("Zero-turn input estimate | " + (child == $item[none] ? "" : child + " -> ") + it
				+ " | steps " + plan.steps + " | historical cost " + round(cost.economic)
				+ " | paste " + plan.external[to_item(25)] + " | report only");
			found += 1;
			break;
		}
	}
	if (report) print("Zero-turn alternatives with priced spare inputs: " + found + ". No execution or sale eligibility inferred.");
	return found > 0;
}

// When purchases are gated, require a recipe whose entire ingredient list
// is already available above inventory protections.
boolean smmDFCHasAnyFeasibleLane(SmmDFCPools pools, boolean canBuy) {
	if (pools.inconsistent || pools.blockedGeneral) return false;
	if (smmDTestMode && smmDFCTestCandidatesOverride) {
		foreach i, c in smmDFCTestCandidates
			if (c.valid && !(pools.blockedSmith && c.mode == kSmmDFCModeGeneral) && (canBuy || c.cashCost == 0) && smmDFCModeRemaining(pools, c.mode) >= c.turnsPerCraft) return true;
		return false;
	}
	SmmDFCInterceptors x = smmDFCInterceptors(pools);
	if (x.general || !smmCraftLoad()) return false;
	boolean repair = get_property("autoRepairBoxServants").to_boolean();
	boolean cook = smmDFCFreeCookIntrinsic(have_chef(), repair);
	boolean mix = smmDFCFreeMixIntrinsic(have_bartender(), have_skill($skill[Cocktail Magic]), repair);
	SmmDFCPrereqs p = smmDFCSnapshotPrereqsLive();
	foreach it, meta in smmCraftRecipes {
		if (!it.tradeable || !smmDFCMethodSafe(it, pools)) continue;
		string ct = craft_type(it);
		string mode = smmDFCCraftMode(ct, cook, mix, knoll_available());
		if (mode == "" || smmDFCIntercepted(ct, x)) continue;
		if (smmDFCModeRemaining(pools, mode) < smmDFCBaseTurns(ct, cook, mix, knoll_available())) continue;
		if (!smmDFCHasRecipePrereqsFrom(ct, p.ownedSkills, p.hasRange, p.hasCocktailKit, p.hasHammer, p.hasPliers)) continue;
		int [item] recipe = smmDFCResolvedInputs(it);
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

	if (pools.blockedGeneral || pools.inconsistent) return best;
	if (smmDTestMode && smmDFCTestCandidatesOverride) {
		smmDFCTestPassLookupLog[count(smmDFCTestPassLookupLog)] = pass + ":" + lookupsLeft;
		foreach i, rawCand in smmDFCTestCandidates {
			if (!rawCand.valid || (pools.blockedSmith && rawCand.mode == kSmmDFCModeGeneral)) continue;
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
	if (!smmCraftLoad()) return best;
	SmmDFCInterceptors interceptors = smmDFCInterceptors(pools);
	boolean knoll = knoll_available();
	class playerClass = my_class();
	SmmDFCPrereqs prereqs = smmDFCSnapshotPrereqsLive();

	// Stage 1: fast local pre-filter (0 live mall/Pricegun requests).
	item [int] shortlist;
	float [item] quickScore;
	string [item] modes;
	int [item] yields;
	int [item] turnsMap;

	foreach it, meta in smmCraftRecipes {
		if (!it.tradeable || !smmDFCMethodSafe(it, pools)) continue;
		if (failedProducts contains it) continue;
		string ct = craft_type(it);
		string mode = smmDFCCraftMode(ct, freeCookIntrinsic, freeMixIntrinsic, knoll);
		if (mode == "" || smmDFCIntercepted(ct, interceptors) || !smmDFCModeAllowedForPass(mode, pass)) continue;
		if (!smmDFCHasRecipePrereqsFrom(ct, prereqs.ownedSkills, prereqs.hasRange, prereqs.hasCocktailKit, prereqs.hasHammer, prereqs.hasPliers)) continue;
		int turns = smmDFCBaseTurns(ct, freeCookIntrinsic, freeMixIntrinsic, knoll);
		if (turns <= 0 || smmDFCModeRemaining(pools, mode) < turns) continue;
		int [item] recipe = smmDFCResolvedInputs(it);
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

// The digest is screening evidence only. Never feed yesterday's quotes back
// into Pricegun, spending, or an executable candidate. Key zero is the cursor.
record SmmDFCQuote {
	int day;
	string response;
	boolean winner;
	boolean partial;
	int cursor;
	string epoch;
	string playerClass;
	string mode;
	float cost;
	int stock;
	int listing;
	int band;
	int gap;
	boolean blocked;
	int cooks;
	int mixes;
	int smiths;
	int general;
	int extra;
	boolean inconsistent;
	boolean blockedGeneral;
	boolean blockedSmith;
	int cash; // Meat to buy one craft's missing ingredients. Saved files are positional: new fields go last.
};
int smmDFCDigestWrites;
int smmDFCSamples;
string smmDFCDigestFileOverride;
string smmDFCDigestFile() {
	return smmDFCDigestFileOverride != "" ? smmDFCDigestFileOverride : "smm-freecraft-market-v1-" + my_id() + ".txt";
}

int smmDFCLaneEnd(int budget, int lane) {
	return lane == 0 ? budget * 4 / 10 : lane == 1 ? budget * 7 / 10 : budget;
}

float smmDFCResaleCapacity(int volume, int stock, int horizon, float share, int copies) {
	if (share <= 0 || horizon <= 0 || copies <= 0 || volume < 14) return 0.0;
	int capacity = smmDailyLiquidCapacity(volume, horizon, share);
	return min(volume * min(0.25, share) / 14.0 / copies, max(0, capacity - stock) / to_float(copies));
}

SmmNRMarket smmDFCMarket(SmmDFCQuote q, item it, int today) {
	if (q.day > today || today - q.day >= 14) return new SmmNRMarket();
	return smmNRMarketFrom(q.response, floor(smmPricegunParseAverage(q.response, it.to_int())), today);
}

// Bound *requests*, including failed requests, not products visited. Cached
// answers are free. A denied refresh does not erase an older observation.
boolean smmDFCRefreshQuote(SmmDFCQuote [int] quotes, item it, int today, int stopAt) {
	if (!it.tradeable) return true;
	int id = it.to_int();
	if (!(smmPGResponses contains id) && smmPGRequests >= stopAt) return false;
	string answer = smmPricegunResponse(it);
	if (!(smmPGResponses contains id)) return false;
	quotes[id].day = today;
	quotes[id].response = answer;
	return true;
}

// Expire priority before merging today's cache. A new price alone is not
// a new profitability observation. Ineligible products lose their priority.
void smmDFCExpireWinners(SmmDFCQuote [int] quotes, int today, string playerClass) {
	foreach id, q in quotes {
		if (q.mode == "" || q.day > today || today - q.day >= 14 || quotes[0].playerClass != playerClass)
			q.winner = false;
		q.mode = "";
	}
}

// Resume a split batch from the digest without changing the original quote
// date or putting old evidence in the live Pricegun cache.
boolean smmDFCRecentQuote(SmmDFCQuote q, item it, int today) {
	return q.day <= today && today - q.day < 14 && smmPGUsable(it.to_int(), q.response);
}

void smmDFCDiscover(SmmDFCQuote [int] quotes, item [int] products, boolean [item] projects, int budget, int today) {
	int start = smmPGRequests;
	// Divide only the allowance actually available after the other tiers.
	budget = min(budget, smmPGAdmitRemainingNow("craft"));
	int n = count(products);
	if (budget <= 0 || n == 0) return;
	int cursor = max(0, quotes[0].cursor) % n;
	for (int lane = 0; lane < 3; lane++) {
		int stopAt = start + smmDFCLaneEnd(budget, lane);
		for (int j = 0; j < n && smmPGRequests < stopAt; j++) {
			int pos = lane == 2 ? (cursor + j) % n : j;
			item it = products[pos];
			if (lane == 0 && !quotes[it.to_int()].winner) continue;
			if (lane == 1 && !projects[it]) continue;
			int id = it.to_int();
			boolean resume = quotes[id].partial && smmDFCRecentQuote(quotes[id], it, today);
			boolean answered = resume || smmDFCRefreshQuote(quotes, it, today, stopAt);
			// A breaker or external runtime can consume the remaining allowance.
			// Leave the first denied product at the head of the next rotation.
			if (!answered && smmPricegunLastThrottled()) return;
			if (lane == 2) quotes[0].cursor = (pos + 1) % n;
			if (!answered) continue;
			quotes[id].partial = false;
			SmmNRMarket m = smmDFCMarket(quotes[id], it, today);
			if (m.volume < (projects[it] ? 5 : 14)) continue;
			foreach ing, qty in smmDFCResolvedInputs(it) {
				if (resume && smmDFCRecentQuote(quotes[ing.to_int()], ing, today)) continue;
				if (smmDFCRefreshQuote(quotes, ing, today, stopAt)) continue;
				quotes[id].partial = true;
				// Retry budget-limited work first. A failed request must not
				// pin the rotation indefinitely to an unavailable ingredient.
				if (lane == 2 && (smmPGRequests >= stopAt && !(smmPGFailed contains ing.to_int())
						|| smmPricegunLastThrottled())) {
					quotes[0].cursor = pos;
					return;
				}
				break;
			}
		}
	}
}

record SmmDFCScreen {
	item product;
	string mode;
	int band; // 0 unknown, 1 below ten, 2 top ten, 3 first
	float net;
	float demand;
	float fill;
	boolean blocked;
	int cash; // Meat to buy one craft's missing ingredients
};

record SmmDFCModel {
	float net;
	float used;
	float fill;
	boolean unknown;
};

SmmDFCModel smmDFCModelFrom(SmmDFCScreen [int] rows, SmmDFCPools pools, int extra, int threshold, boolean assumeUnknown) {
	SmmDFCModel out;
	if (pools.inconsistent || pools.blockedGeneral) return out;
	float [string] dedicated;
	dedicated[kSmmDFCModeCooking] = smmDFCCookingOnlyRemaining(pools);
	dedicated[kSmmDFCModeMixing] = smmDFCMixingOnlyRemaining(pools);
	dedicated[kSmmDFCModeGeneral] = smmDFCSmithRemaining(pools);
	float shared = smmDFCGeneralRemaining(pools) + max(0, extra);
	foreach i, row in rows {
		if (row.blocked || row.net <= 0 || row.demand <= 0) continue;
		if (row.mode == kSmmDFCModeGeneral && pools.blockedSmith) continue;
		if (row.band == 0 ? !assumeUnknown : row.band < threshold) continue;
		float own = min(row.demand, dedicated[row.mode]);
		float common = min(row.demand - own, shared);
		if (own + common <= 0) continue;
		dedicated[row.mode] -= own;
		shared -= common;
		out.used += own + common;
		out.net += row.net * (own + common);
		out.fill += row.fill;
		if (row.band == 0) out.unknown = true;
	}
	return out;
}

string smmDFCScenario(string label, SmmDFCModel model, int available) {
	return label + " | " + round(model.net) + " | " + round(model.used * 10) / 10.0 + "/" + available
		+ " | " + round(model.fill) + (model.unknown ? " + unknown gaps (rank proof required)" : "");
}

void smmDFCScenarios(SmmDFCScreen [int] rows, SmmDFCPools pools, int extra) {
	sort rows by -value.net;
	int passive = smmDFCAuditRemaining(pools);
	print("Modeled before fills, assuming all safety gates pass. Unknown ranks never authorize sales.");
	print("Rows 1 through 4b assume permission to sell crafted surplus below first after filling top ten, and replenishable inputs.");
	print("Scenario | Meat/day | charges used/available | one-time fill (Meat)");
	print(smmDFCScenario("1 after fills + hypothetical Inigo", smmDFCModelFrom(rows, pools, extra, 1, true), passive + extra));
	print(smmDFCScenario("2 after fills, passive", smmDFCModelFrom(rows, pools, 0, 1, true), passive));
	print(smmDFCScenario("3 assume unranked top ten + hypothetical Inigo", smmDFCModelFrom(rows, pools, extra, 2, true), passive + extra));
	print(smmDFCScenario("4 assume unranked top ten, passive", smmDFCModelFrom(rows, pools, 0, 2, true), passive));
	print(smmDFCScenario("4b verified top ten, passive", smmDFCModelFrom(rows, pools, 0, 2, false), passive));
	print(smmDFCScenario("4b verified top ten + hypothetical Inigo", smmDFCModelFrom(rows, pools, extra, 2, false), passive + extra));
	print(smmDFCScenario("5 locked report", new SmmDFCModel(), passive));
	print(smmDFCScenario("5 hypothetical first only", smmDFCModelFrom(rows, pools, 0, 3, false), passive));
}

// Every scenario that counts a sale assumes at least a top-ten display,
// even when existing eligible stock covers the entire gap.
boolean smmDFCPostFillHold(string pause, int shown, int ten) {
	return smmMuseumPauseHoldsFrom(pause, max(shown, ten), ten);
}

// Only the report samples shop, case and inventory state. Decisions can
// replay that observation in the same epoch without triggering lazy fetches.
void smmDFCSample(SmmDFCQuote [int] quotes, item it, string mode, int today, int budget, boolean fenced) {
	int id = it.to_int();
	SmmDFCQuote q = quotes[id];
	q.mode = "";
	q.winner = false;
	SmmNRMarket m = smmDFCMarket(q, it, today);
	if (m.price <= 0) return;
	int [item] recipe = smmDFCResolvedInputs(it);
	if (count(recipe) == 0) return;
	float cost = 0.0;
	int cash = 0;
	foreach ing, qty in recipe {
		SmmDFCQuote input = quotes[ing.to_int()];
		float avg = input.day <= today && today - input.day < 14 ? smmPricegunParseAverage(input.response, ing.to_int()) : 0.0;
		SmmDFCIngredientPlan plan = smmDFCPlanIngredientFrom(ing, qty, smmDFCLiveConsumableOwned(ing),
			ing.tradeable, npc_price(ing), historical_price(ing), avg, autosell_price(ing), fenced, smmSpendBuyBlock(ing));
		if (plan.buyLimit < 0 || !smmDFCLivePostBuyConsumable(ing, plan.toBuy, qty)) return;
		cost += plan.totalCost;
		cash += plan.cashCost;
	}
	if (cost > smmDSettingInt("freeCraftsMaxIngredientCost") || !smmDFCCashAllowedFrom(cash, budget, my_meat(), smmDFCMeatReserve(), fenced)) return;
	SmmMuseumGoal g = smmMuseumGoal(it);
	int shown = smmMuseumDisplay(it);
	int ten = min(g.first, g.tenth);
	q.band = !g.known || ten <= 0 ? 0 : shown >= g.first ? 3 : shown >= ten ? 2 : 1;
	q.gap = q.band == 1 ? max(0, ten - shown - smmMuseumStock(it)) : 0;
	q.stock = shop_amount(it) + max(0, smmMuseumStock(it) - max(0, ten - shown));
	q.listing = shop_amount(it) > 0 ? shop_price(it) : 0;
	q.blocked = smmSpendListBlocked(it, g) || smmDFCPostFillHold(smmMuseumPause(it), shown, ten)
		|| (smmMuseumScarce(it) && q.band != 3)
		|| (shop_amount(it) > 0 && q.listing <= 0);
	q.cost = cost;
	q.cash = cash;
	q.mode = mode;
	q.epoch = smmDEpoch();
	quotes[id] = q;
}

void smmDFCCollect(SmmDFCQuote [int] quotes, SmmDFCPools pools, int today) {
	item [int] products;
	boolean [item] projects;
	boolean repair = get_property("autoRepairBoxServants").to_boolean();
	boolean cook = smmDFCFreeCookIntrinsic(have_chef(), repair);
	boolean mix = smmDFCFreeMixIntrinsic(have_bartender(), have_skill($skill[Cocktail Magic]), repair);
	SmmDFCPrereqs p = smmDFCSnapshotPrereqsLive();
	SmmDFCInterceptors x = smmDFCInterceptors(pools);
	string [item] modes;
	foreach it, meta in smmCraftRecipes {
		if (!it.tradeable || !smmDFCMethodSafe(it, pools)) continue;
		string ct = craft_type(it);
		string mode = smmDFCCraftMode(ct, cook, mix, knoll_available());
		if (mode == "" || smmDFCIntercepted(ct, x) || smmDFCBaseTurns(ct, cook, mix, knoll_available()) != 1) continue;
		if (!smmDFCHasRecipePrereqsFrom(ct, p.ownedSkills, p.hasRange, p.hasCocktailKit, p.hasHammer, p.hasPliers)) continue;
		products[count(products)] = it;
		modes[it] = mode;
		SmmMuseumGoal g = smmMuseumGoal(it);
		projects[it] = g.known && smmMuseumDisplay(it) + smmMuseumStock(it) < g.first;
	}
	foreach id, old in quotes if (id > 0 && !(modes contains to_item(id))) old.winner = false;
	smmDFCDiscover(quotes, products, projects, min(500, max(0, smmDSettingInt("freeCraftsMaxLookups"))), today);
	int budget = smmSpendBudget();
	boolean fenced = smmDFCBuyFenced();
	foreach i, it in products smmDFCSample(quotes, it, modes[it], today, budget, fenced);
	SmmDFCQuote header;
	header.cursor = quotes[0].cursor;
	header.epoch = smmDEpoch();
	header.playerClass = my_class().to_string();
	header.inconsistent = pools.inconsistent;
	header.blockedGeneral = pools.blockedGeneral;
	header.blockedSmith = pools.blockedSmith;
	header.cooks = smmDFCCookingOnlyRemaining(pools);
	header.mixes = smmDFCMixingOnlyRemaining(pools);
	header.smiths = pools.blockedSmith ? 0 : smmDFCSmithRemaining(pools);
	header.general = smmDFCGeneralRemaining(pools);
	if (have_skill($skill[Inigo's Incantation of Inspiration]))
		header.extra = max(0, 5 - get_property("_inigosCasts").to_int()) * turns_per_cast($skill[Inigo's Incantation of Inspiration]) / 5;
	quotes[0] = header;
}

SmmDFCPools smmDFCReplayPools(SmmDFCQuote h) {
	SmmDFCPools pools;
	pools.inconsistent = h.inconsistent;
	pools.blockedGeneral = h.blockedGeneral;
	pools.blockedSmith = h.blockedSmith;
	pools.cookbookbat = h.cooks;
	pools.oldSchool = h.mixes;
	pools.anvil = h.smiths;
	pools.rapid = h.general;
	return pools;
}

SmmDFCScreen [int] smmDFCShowMarket(SmmDFCQuote [int] quotes, int today) {
	SmmDFCQuote h = quotes[0];
	SmmDFCPools pools = smmDFCReplayPools(h);
	SmmDFCScreen [int] rows;
	int [int] bands;
	int screened = 0;
	int projects = 0;
	int blocked = 0;
	foreach it, meta in smmCraftRecipes {
		SmmDFCQuote q = quotes[it.to_int()];
		if (q.mode == "" || q.epoch != smmDEpoch() || q.band < 0 || q.band > 3 || q.cost < 0) continue;
		SmmNRMarket m = smmDFCMarket(q, it, today);
		int ask = smmDFCDigestFileOverride != "" && smmDFCTestHistorical contains it
			? smmDFCTestHistorical[it] : historical_price(it);
		if (q.gap > 0 && m.volume >= 5 && m.price > 0) {
			projects += 1;
			print("Museum project " + it + " | top-ten gap " + q.gap + " | cost/craft " + round(q.cost));
		}
		if (ask <= 0 || m.price <= 0 || ask > 1.25 * m.price) continue;
		int sale = smmDFCExecutableResalePriceFrom(m.price, ask, q.listing > 0 ? 1 : 0, q.listing);
		int copies = smmDFCExpectedYield(meta, my_class());
		float net = sale * to_float(copies) - q.cost;
		if (net < max(smmDSettingInt("freeCraftsMinProfit"), 0.10 * q.cost)) continue;
		screened += 1;
		bands[q.band] += 1;
		if (!m.valid) continue;
		float demand = smmDFCResaleCapacity(m.volume, q.stock, smmEconLiquidHorizonDays(), smmEconMarketShare(), copies);
		if (demand <= 0) continue;
		if (q.blocked) blocked += 1;
		quotes[it.to_int()].winner = !q.blocked;
		float fill = ((q.gap + copies - 1) / copies) * q.cost;
		rows[count(rows)] = new SmmDFCScreen(it, q.mode, q.band, net, demand, fill, q.blocked, q.cash);
		print(it + " | net/craft " + round(net) + " | charges/day " + round(demand * 100) / 100.0
			+ " | fill " + (q.band == 0 ? "unknown" : round(fill).to_string()) + (q.blocked ? " | blocked" : ""));
	}
	print("Free crafts " + my_class() + " screening estimate " + screened + " (unknown / below ten / top ten / first: "
		+ bands[0] + "/" + bands[1] + "/" + bands[2] + "/" + bands[3] + "), steady eligible " + (count(rows) - blocked) + ", blocked " + blocked + ", Museum projects " + projects);
	smmDFCScenarios(rows, pools, h.extra);
	SmmDFCScreen [int] withoutPie;
	foreach i, row in rows {
		if (row.product != $item[Jarlsberg's key lime pie]) withoutPie[count(withoutPie)] = row;
		else if (!row.blocked && row.fill > 0 && row.net * row.demand > 0)
			print("Pie fill payback at full demand before risk: " + round(row.fill / (row.net * row.demand)) + " days. Do not fill for resale.");
	}
	if (count(withoutPie) < count(rows))
		print(smmDFCScenario("2 excluding pie", smmDFCModelFrom(withoutPie, pools, 0, 1, true), smmDFCAuditRemaining(pools)));
	print("Verify spatula demand and inputs, then unknown ranks. dc refresh enrolls purchases and requires separate authorization.");
	if (my_class() != $class[Sauceror]) print("SX3 uses base yield here. Only a Sauceror would receive triple yield.");
	return rows;
}

SmmDFCScreen [int] smmDFCMarketReport(boolean discover) {
	SmmDFCScreen [int] rows;
	SmmDFCQuote [int] quotes;
	file_to_map(smmDFCDigestFile(), quotes);
	int today = now_to_int() / 86400000;
	if (!smmCraftLoad()) { print("Free crafts: missing recipe data"); return rows; }
	if (discover) {
		smmDFCSamples += 1;
		smmDFCExpireWinners(quotes, today, my_class().to_string());
		smmPGLoad();
		smmPGMergeDisk();
		foreach id, response in smmPGResponses {
			quotes[id].day = today;
			quotes[id].response = response;
		}
		smmDFCCollect(quotes, smmDFCReadPools(), today);
	} else {
		print("Free crafts: same-day report snapshot, historical prices only. No ranking refresh or purchases.");
		if (quotes[0].epoch != smmDEpoch() || quotes[0].playerClass != my_class().to_string()) {
			print("No same-day craft observations. Estimates unavailable. Report income 0.");
			return rows;
		}
	}
	rows = smmDFCShowMarket(quotes, today);
	if (discover) smmDFCDigestWrites += 1;
	if (discover && !map_to_file(quotes, smmDFCDigestFile())) print("Could not persist craft market digest", "red");
	return rows;
}

// Crafting plans overflow (#746). KoLmafia r29564 adds one persistent general
// charge per plan used. Any such charge we did not just open is somebody
// else's reserve, so it vetoes the overflow rather than funding it.
item kDFCPlan = to_item(11866);
int kDFCPlanMaxPrice = 220;
int kDFCMallMinimum = 100;

boolean smmDFCPlansOn() {
	string mode = smmDSetting("freeCraftsPlans");
	return mode == "report" || mode == "act";
}

// Zero when the average is unknown or no legal Mall price fits the cap.
int smmDFCPlanLimit(float average) {
	int limit = smmDailyPurchaseLimit(kDFCPlanMaxPrice, average);
	return limit < kDFCMallMinimum ? 0 : limit;
}

// Modes whose compatible charges are gone. Blocked smithing is not exhausted:
// native crafting would still spend the source that policy excludes.
string smmDFCPlanModes(SmmDFCPools p) {
	buffer modes;
	if (p.inconsistent || p.blockedGeneral || smmDFCReservedGeneral(p) != 0) return "";
	foreach mode in $strings[COOKING,MIXING,GENERAL] {
		if (smmDFCModeRemaining(p, mode) > 0 || (mode == kSmmDFCModeGeneral && p.blockedSmith)) continue;
		if (modes.length() > 0) modes.append(",");
		modes.append(mode);
	}
	return modes.to_string();
}

// Why one plan may not fund this craft, or "" when it may. Check this again
// before every step. The candidate's net excludes the plan, charged at limit.
string smmDFCPlanReason(SmmDFCCandidate cand, SmmDFCPools p, int limit, int threshold, int cash) {
	if (!smmCraftLoad() || !smmCraftLoadZero()) return "missing recipe data";
	if (cand.turnsPerCraft != 1 || (smmCraftZero contains cand.product) || !(smmCraftRecipes contains cand.product))
		return "not a one-turn craft";
	if (p.inconsistent || p.blockedGeneral || smmDFCReservedGeneral(p) != 0) return "competing or reserved source";
	if (cand.mode == kSmmDFCModeGeneral && p.blockedSmith) return "competing smithing source";
	if (cand.mode != kSmmDFCModeCooking && cand.mode != kSmmDFCModeMixing && cand.mode != kSmmDFCModeGeneral) return "unknown mode";
	if (smmDFCModeRemaining(p, cand.mode) > 0) return "compatible charges remain";
	if (limit < kDFCMallMinimum || limit > kDFCPlanMaxPrice) return "no verified plan price";
	if (cand.netProfit <= to_float(limit) + max(0, threshold)) return "profit does not exceed plan cost and threshold";
	if (cand.cashCost < 0 || limit > cash - cand.cashCost) return "craft cash exhausted";
	return "";
}

// Screen same-day observations at the full price ceiling. Rows are independent
// alternatives. A historical screen never proves a sale or an executable buy.
int smmDFCPlanReport(SmmDFCScreen [int] rows, SmmDFCPools pools) {
	int found = 0;
	SmmDFCScreen best;
	int band = smmDSetting("freeCraftsSellBelowFirst") == "true" ? 2 : 3;
	int cash = max(0, smmDSettingInt("freeCraftsMaxDailyCash") - smmDGet("_smm.daily.freeCraftsCash").to_int());
	foreach i, row in rows {
		if (row.blocked || row.band < band || row.demand <= 0) continue;
		SmmDFCCandidate cand;
		cand.product = row.product;
		cand.mode = row.mode;
		cand.turnsPerCraft = 1;
		cand.netProfit = row.net;
		cand.cashCost = row.cash;
		if (smmDFCPlanReason(cand, pools, kDFCPlanMaxPrice, smmDSettingInt("freeCraftsMinProfit"), cash) != "") continue;
		found += 1;
		if (found == 1 || row.net > best.net) best = row;
	}
	string modes = smmDFCPlanModes(pools);
	print("Crafting plans overflow | exhausted " + (modes == "" ? "none" : modes) + " | plans used today "
		+ smmDGet(kSmmDFCPlansUsedKey).to_int() + " | alternatives above " + kDFCPlanMaxPrice + " Meat plus threshold: " + found
		+ (found == 0 ? "" : " | best " + best.product + " net " + round(best.net - kDFCPlanMaxPrice))
		+ " | report only, no plan bought or used");
	return found;
}

// Due once per set of exhausted modes each day, and only when an earlier
// report left observations to replay. Never the reason for a market request.
string smmDFCPlanReportState(SmmDFCPools pools) {
	string modes = smmDFCPlanModes(pools);
	return modes == "" ? "" : smmDEpoch() + "/" + modes;
}

boolean smmDFCPlanDue(SmmDFCPools pools) {
	if (!smmDFCPlansOn()) return false;
	string state = smmDFCPlanReportState(pools);
	if (state == "" || smmDGet(kSmmDFCPlanReportKey) == state) return false;
	SmmDFCQuote [int] quotes;
	file_to_map(smmDFCDigestFile(), quotes);
	return quotes[0].epoch == smmDEpoch() && quotes[0].playerClass == my_class().to_string();
}

void smmDFCPlanFinish(SmmDFCScreen [int] rows, SmmDFCPools pools) {
	if (!smmDFCPlansOn()) return;
	smmDFCPlanReport(rows, pools);
	string state = smmDFCPlanReportState(pools);
	if (state != "" && !smmDIsDryRun() && !smmSpendDryRun()) smmDSet(kSmmDFCPlanReportKey, state);
}

// Everything except the plan balance and the general veto it raises.
string smmDFCPoolKey(SmmDFCPools p) {
	int [int] values = {p.wand, p.concentrate, p.anvil, p.jackhammer, p.pliers, p.inigo, p.tea, p.bondo, p.homebodyl,
		p.cookbookbat, p.elfGuard, p.oldSchool, p.rapid, p.cornerCutter, p.holiday};
	buffer key;
	foreach i, n in values key.append(n + ",");
	key.append(p.blockedSmith + "," + p.inconsistent);
	return key.to_string();
}

boolean smmDFCPlanFixture() {
	return smmDTestMode && smmCraftFileOverride.starts_with("test-craft-") && my_id().to_int() < 1;
}

// Offline receipt seam only. No use or create adapter has a no-replay proof.
// Buy at most one plan for the next craft, and only without a spare one.
SmmSpendReceipt smmDFCPlanFixtureBuy(string epoch, string task, int begin, SmmDFCCandidate cand, SmmDFCStageState prior,
		float average, int threshold, int cash, string html, SmmCraftReply [int] replies, int [int] sent) {
	SmmSpendReceipt refused;
	refused.status = "refused";
	refused.freeze = true;
	string [string] state;
	int limit = smmDFCPlanLimit(average);
	if (!smmDFCPlanFixture() || !smmCraftRead(state) || smmCraftBlocked(state) || state["planNext." + epoch] != ""
		|| prior.stock[kDFCPlan] > prior.floorKeep[kDFCPlan]
		|| smmDFCPlanReason(cand, prior.pools, limit, threshold, cash) != "") return refused;
	boolean [int] forbidden;
	return smmCraftFixtureOrder(epoch, task, begin, kDFCPlan, 1, limit,
		smmCraftStores(html, kDFCPlan, limit, 0, forbidden), replies, sent);
}

// Use one spare or freshly bought plan. The verified charge belongs to this
// product and attempt alone. A lost reply leaves the operation quarantined.
boolean smmDFCPlanFixtureUse(string [string] ledger, string epoch, string task, int begin, SmmDFCCandidate cand,
		SmmDFCStageState prior, SmmDFCStageState post, boolean accepted, int limit, int threshold, int cash) {
	string next = "planNext." + epoch;
	if (!smmDFCPlanFixture() || ledger[next] != "" || smmDFCPlanReason(cand, prior.pools, limit, threshold, cash) != "") return false;
	int [item] inputs;
	inputs[kDFCPlan] = 1;
	string fingerprint = smmDFCStageFingerprint(inputs, prior);
	// Do not open a charge that the craft could not then consume.
	if (fingerprint == "" || smmDFCStageFingerprint(smmCraftInputs(cand.product), prior) == "") return false;
	string id = smmCraftBegin(ledger, epoch, task, begin, "plan", kDFCPlan, 1, 0, prior.outfit, fingerprint);
	if (id == "") return false;
	if (!accepted || post.pools.plans != 1 || smmDFCPoolKey(prior.pools) != smmDFCPoolKey(post.pools)
		|| prior.meat != post.meat || prior.adv != post.adv || prior.outfit != post.outfit) return false;
	foreach it, n in prior.stock
		if (!(post.stock contains it) || n - post.stock[it] != (it == kDFCPlan ? 1 : 0)) return false;
	int used = smmCraftPref(kSmmDFCPlansUsedKey).to_int();
	if (!smmCraftTarget(ledger, id, kSmmDFCPlansUsedKey, used, used + 1)) return false;
	ledger[next] = begin + "/" + cand.product.to_int();
	ledger[id + ".status"] = "verified";
	remove ledger["active"];
	return smmCraftSave(ledger) && smmCraftReplay(ledger, true);
}

// Spend the owned charge on the craft it was opened for. Nothing else may
// move, so a paid turn, another source or a second charge freezes the receipt.
boolean smmDFCPlanFixtureCraft(string [string] ledger, string epoch, string task, int begin, SmmDFCCandidate cand,
		SmmDFCStageState prior, SmmDFCStageState post, boolean accepted, boolean last) {
	string next = "planNext." + epoch;
	if (!smmDFCPlanFixture() || ledger[next] != begin + "/" + cand.product.to_int() || prior.pools.plans != 1
		|| !(prior.stock contains cand.product)) return false;
	SmmDFCPools others = smmDFCCopyPools(prior.pools);
	others.plans = 0;
	others.blockedGeneral = smmDFCReservedGeneral(others) != 0;
	// The plan is already spent. Recheck only that it is still needed and safe.
	if (smmDFCPlanReason(cand, others, kDFCPlanMaxPrice, 0, kDFCPlanMaxPrice + max(0, cand.cashCost)) != "") return false;
	int [item] inputs = smmCraftInputs(cand.product);
	string fingerprint = smmDFCStageFingerprint(inputs, prior);
	int copies = smmDFCExpectedYield(smmCraftRecipes[cand.product], my_class());
	if (fingerprint == "") return false;
	string id = smmCraftBegin(ledger, epoch, task, begin, "create", cand.product, copies, 0, prior.outfit, fingerprint);
	if (id == "") return false;
	if (!accepted || post.pools.plans != 0 || smmDFCPoolKey(prior.pools) != smmDFCPoolKey(post.pools)
		|| prior.meat != post.meat || prior.adv != post.adv || prior.outfit != post.outfit) return false;
	foreach it, n in prior.stock
		if (!(post.stock contains it) || n - post.stock[it] != (it == cand.product ? -copies : inputs[it])) return false;
	remove ledger[next];
	return smmCraftSettleOutput(ledger, id, cand.product, copies, 0, copies, 0, 0, last);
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
	if (pools.inconsistent || pools.blockedGeneral) {
		res.note = "incompatible free-crafting sources";
		smmDFCNote(taskId, res.note);
		return res;
	}
	boolean zeroOn = smmDFCZeroLimit() > 0;
	if (!simulate && (zeroOn || smmDFCPlansOn())) {
		if (zeroOn) {
			smmDFCZeroScreen(pools, true);
			// One report a day satisfies readiness. A direct run can still repeat it.
			if (!smmDIsDryRun() && !smmSpendDryRun()) smmDSet(kSmmDFCZeroReportKey, epoch);
		}
		if (smmDFCAuditRemaining(pools) == 0 || !smmDFCHasAnyFeasibleLane(pools, !smmDFCBuyFenced())) {
			// Overflow must be reachable with empty pools. Replay only.
			if (smmDFCPlansOn()) smmDFCPlanFinish(smmDFCMarketReport(false), pools);
			res.note = (zeroOn ? "zero-turn" : "crafting plans") + " report only, no compatible finite lane";
			smmDFCNote(taskId, res.note);
			return res;
		}
	}
	if (smmDFCAuditRemaining(pools) <= 0) {
		res.note = "daily free-craft pools are already spent";
		smmDFCNote(taskId, res.note);
		return res;
	}

	if (smmDFCInigosIntercepts(smmDFCIo("inigos", "", "").to_int())) {
		res.note = "Inigo's Incantation of Inspiration (>=5 turns) is active; deferring free.crafts";
		smmDFCNote(taskId, res.note);
		return res;
	}

	if (!simulate && !(smmDTestMode && smmDFCTestCandidatesOverride)) {
		smmDFCPlanFinish(smmDFCMarketReport(!smmDIsDryRun() && !smmSpendDryRun()), pools);
		res.note = "report only, no crafts or purchases";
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
		if (pass == kSmmDFCModeGeneral && smmDFCAnySmithRemaining(pools) <= 0) continue;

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
			if (pass == kSmmDFCModeGeneral && smmDFCAnySmithRemaining(pools) <= 0) break;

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
				if (min(ingredientBefore[ip.it], protNow) > protectedBefore[ip.it]
					|| !smmDFCFreshBuyConsumableFrom(ingredientBefore[ip.it], invNow, protectedBefore[ip.it], ip.needed)) {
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
			int [item] required;
			foreach i, ip in choice.ingredients required[ip.it] += ip.needed;
			if (smmDFCIo("creatable_free", prodId, choice.yieldQty + ":" + choice.turnsPerCraft, required) != "true") {
				smmDFCNote(taskId, "recipe is no longer a verified 0-turn free craft: " + choice.product + "; skipping candidate");
				failedProducts[choice.product] = true;
				continue;
			}

			int [item] physicalBefore;
			foreach ing, n in required {
				physicalBefore[ing] = smmDFCIo("inv", ing.to_int().to_string(), "").to_int();
				if (physicalBefore[ing] < n) safe = false;
				item alt = smmCraftAlternative(ing);
				if (alt != $item[none]) physicalBefore[alt] = smmDFCIo("inv", alt.to_int().to_string(), "").to_int();
			}
			if (!safe || count(required) == 0) {
				failedProducts[choice.product] = true;
				continue;
			}
			SmmDFCPools beforePools = smmDFCReadPools();
			int meatBefore = smmDFCIo("meat", "", "").to_int();
			int invBefore = smmDFCIo("inv", prodId, "").to_int();
			int advBefore = smmDFCIo("adv", "", "").to_int();

			boolean ok = smmDFCIo("create", prodId, choice.yieldQty.to_string(), required) == "true";

			SmmDFCPools afterPools = smmDFCReadPools();
			int invAfter = smmDFCIo("inv", prodId, "").to_int();
			int advAfter = smmDFCIo("adv", "", "").to_int();

			string deltaErr = smmDFCVerifyCraftDelta(
					choice.mode, choice.turnsPerCraft, choice.yieldQty,
					beforePools, afterPools, invBefore, invAfter, advBefore, advAfter);
			if (smmDFCIo("meat", "", "").to_int() != meatBefore) deltaErr += " unexpected Meat delta";
			foreach ing, n in physicalBefore {
				int after = smmDFCIo("inv", ing.to_int().to_string(), "").to_int();
				if (n - after != required[ing]) deltaErr += " ingredient delta mismatch for " + ing;
			}
			if (!ok) deltaErr += " create returned false";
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
	if (remaining <= 0) return "no daily free-craft charges remain";
	if (!feasible) return spendProblem != "" ? spendProblem : "no compatible free craft available";
	return "";
}

string smmDFCReady() {
	string mode = smmDFCNormalizeMode(smmDSetting("freeCrafts"));
	SmmDFenceInspect fence = smmDFenceInspect();
	int at = smmDTestMode && smmDTestSecondsToRollover >= 0 ? 1 : rollover();
	SmmDFCPools pools = smmDFCReadPools();
	int total = smmDFCTotalRemaining(pools) + smmDFCReservedGeneral(pools);
	// A zero-turn report alone makes the task ready until it has run today.
	boolean zeroDue = smmDFCZeroLimit() > 0 && !pools.inconsistent && !pools.blockedGeneral
		&& smmDGet(kSmmDFCZeroReportKey) != smmDEpoch();
	boolean planDue = smmDFCPlanDue(pools);
	string reason = smmDFCReadyFrom(mode, smmDGet(kSmmDFCMismatchKey) == smmDEpoch(),
		fence, at, smmDSecondsToRollover(), zeroDue || planDue ? max(1, total) : total, "", true);
	if (reason != "") return reason;
	if (pools.inconsistent || pools.blockedGeneral) return "incompatible free-crafting sources";
	boolean previous = smmMuseumSetCacheOnly(true);
	try {
		if (planDue || (zeroDue && smmDFCZeroScreen(pools, false))) return "";
		if (total <= 0) return "no daily free-craft charges remain";
		if (smmDFCAuditRemaining(pools) == 0) return "incompatible free-crafting sources";
		boolean feasible = smmDFCHasAnyFeasibleLane(pools, !smmDFCBuyFenced());
		return smmDFCReadyFrom(mode, false, fence, at, smmDSecondsToRollover(), smmDFCAuditRemaining(pools),
			smmDSpendReady(), feasible);
	} finally { smmMuseumSetCacheOnly(previous); }
}

record SmmDFCAuth { boolean allowed; string reason; };

string smmDFCPendingProblem() {
    string [string] state;
    if (!smmCraftRead(state)) return "craft ledger copies disagree";
    if (smmCraftBlocked(state)) return "craft transaction requires reconciliation";
    return "";
}

string smmDFCDepositOrigin() {
    int begin=smmDJournalOpenSeq();
    return begin>0 ? smmDEpoch()+"/"+smmDJournal[begin].task+"/"+begin : "";
}

boolean smmDFCHasPendingOutput(item it) {
    return smmCraftNeedsSync(it);
}

SmmDFCAuth smmDFCAuthorize(boolean museum) {
    if (smmDFCNormalizeMode(smmDSetting("freeCrafts"))!="act" ||
        (museum && smmDSetting("freeCraftsMuseum")!="act")) return new SmmDFCAuth(false,"report only");
    if (smmDIsDryRun() || smmSpendDryRun() || smmSpendReadOnly || smmDCapacityLocked() ||
        smmDInEncounter() || smmDStopRun!="" || smmSpendAbortPortfolio) return new SmmDFCAuth(false,"unsafe run state");
    string reason=smmDFCPendingProblem();
    if (reason=="") reason=smmDFCReady();
    if (reason=="" && museum) {
        if (!(smmDTaskIndex contains "close.spend")) reason="no spending task";
        else {
            string mode=smmDMode(smmDTasks[smmDTaskIndex["close.spend"]]);
            if (mode!="on" && mode!="legacy") reason="spending disabled";
        }
    }
    if (reason=="" && !smmCraftTransport("create")) reason="no verified single-submission adapter";
    return new SmmDFCAuth(reason=="",reason);
}

// Only verified executable supply belongs in this snapshot. Historical prices
// cannot establish either a buy price or the absence of competing supply.
record SmmDFCEvidence {
    SmmPortfolioCraftState resources;
    int [item] buyPrice;
    boolean [item] absent;
    float [item] average;
    int [item] utility;
    int [item] chargeValue;
};

// Installed only by an isolated, logged-out fixture. No setting can bind an
// executable supply provider or bypass the request proof.
string smmDFCEvidenceHook;
string smmDFCBatchHook;

boolean smmDFCDiscoverOffers(SmmPortfolioOffer [int] offers, SmmPortfolioCraftState ctx) {
    if (!smmDFCAuthorize(true).allowed || !smmCraftLoad()) return false;
    boolean previous=smmMuseumSetCacheOnly(true);
    try {
        SmmDFCPools p=smmDFCReadPools();
        ctx.poolLeft["cook"]=smmDFCCookingOnlyRemaining(p);
        ctx.poolLeft["mix"]=smmDFCMixingOnlyRemaining(p);
        ctx.poolLeft["smith"]=p.blockedSmith ? 0 : smmDFCSmithRemaining(p);
        ctx.poolLeft["general"]=smmDFCGeneralRemaining(p);
        ctx.dailyCraftCashLeft=max(0,smmDSettingInt("freeCraftsMaxDailyCash")-smmDGet("_smm.daily.freeCraftsCash").to_int());
        ctx.untradeableCashLeft=max(0,smmDSettingInt("freeCraftsUntradeableBudget")-smmDGet("_smm.daily.freeCraftsUntradeableCash").to_int());
        ctx.ingredientCap=smmDSettingInt("freeCraftsMaxIngredientCost");
        ctx.minDiscount=smmSpendMinDiscount(); ctx.rankPass=smmSpendRankPassOn(); ctx.rankPercent=smmSpendRankCapPercent();
        if (smmDFCEvidenceHook=="") return false;
        SmmDFCEvidence evidence=call SmmDFCEvidence smmDFCEvidenceHook();
        ctx.depth=evidence.resources.depth;
        ctx.storeLeft=evidence.resources.storeLeft;
        ctx.used=evidence.resources.used;
        ctx.proceeds=evidence.resources.proceeds;
        ctx.ceiling=evidence.resources.ceiling;
        foreach it, meta in smmCraftRecipes {
            if (!(evidence.chargeValue contains it) || !is_displayable(it) || !smmMuseumStored(it) || !smmDFCMethodSafe(it,p)) continue;
            SmmMuseumGoal goal=smmMuseumGoal(it);
            if (!goal.known || smmMuseumPauseHolds(it,goal) || smmSpendBuyBlock(it)!="") continue;
            SmmSpendWant want=smmSpendWanted(it,goal);
            if (want.gap<=0) continue;
            SmmPortfolioOffer o;
            o.it=it; o.craft=true; o.craftId=it.to_int(); o.missing=want.gap;
            o.toTen=want.toTen; o.wholeOnly=want.sellStep; o.untradeable=!it.tradeable;
            o.poolKey=meta.method=="COOK_FANCY" ? "cook" : meta.method=="MIX_FANCY" ? "mix" : "smith";
            o.recipe=smmDFCResolvedInputs(it); o.yieldQty=smmDFCExpectedYield(meta,my_class());
            o.average=evidence.average[it]; o.utility=evidence.utility[it]; o.chargeValue=evidence.chargeValue[it];
            o.absent=evidence.absent[it]; o.buyPrice=evidence.buyPrice[it];
            foreach ing in o.recipe ctx.ownedSpare[ing]=smmDFCLiveConsumableOwned(ing);
            offers[count(offers)]=o;
        }
        return count(offers)>0;
    } finally { smmMuseumSetCacheOnly(previous); }
}

boolean smmDFCSameBatch(SmmPortfolioOffer chosen, SmmPortfolioOffer fresh) {
    if (chosen.it!=fresh.it || chosen.craftId!=fresh.craftId || chosen.quantity!=fresh.quantity ||
        chosen.cashCost!=fresh.cashCost || chosen.economicCost!=fresh.economicCost || chosen.tier!=fresh.tier ||
        chosen.poolKey!=fresh.poolKey || chosen.poolCharges!=fresh.poolCharges || chosen.whole!=fresh.whole ||
        chosen.toTen!=fresh.toTen || chosen.untradeable!=fresh.untradeable ||
        count(chosen.ownedUsed)!=count(fresh.ownedUsed) || count(chosen.depthUsed)!=count(fresh.depthUsed)) return false;
    foreach it,n in chosen.ownedUsed if (fresh.ownedUsed[it]!=n) return false;
    foreach i,n in chosen.depthUsed if (fresh.depthUsed[i]!=n || fresh.depthIdentity[i]!=chosen.depthIdentity[i]) return false;
    return true;
}

boolean smmDFCDispatchOffer(SmmPortfolioOffer choice) {
    if (!choice.craft || !smmDFCAuthorize(true).allowed) return false;
    SmmPortfolioOffer [int] fresh;
    SmmPortfolioCraftState ctx;
    if (!smmDFCDiscoverOffers(fresh,ctx) || smmDFCBatchHook=="") return false;
    SmmPortfolioOffer [int] plan=smmPortfolioPlan(fresh,smmSpendCollectionBudget(),ctx);
    if (count(plan)==0 || !smmDFCSameBatch(choice,plan[0])) return false;
    return call boolean smmDFCBatchHook(plan[0]);
}

string smmDFCRedressError="craft rollover outfit recovery required";

string smmDFCCheckpointAction(string origin, string epoch, string latest, string error,
        boolean ended, boolean noted, boolean complete) {
    if (!origin.starts_with(epoch+"/") || origin!=latest) return "archive";
    if (noted || (ended && error=="")) return "retire";
    if (ended && complete && (error=="interrupted; outcome unconfirmed" || error==smmDFCRedressError)) return "note";
    return "manual";
}

boolean smmDFCChildrenComplete(string [string] state, string origin) {
    if (state["remaining"]!="false" || state["checkpointPending"]!=origin) return false;
    boolean verified;
    foreach key,v in state if (key.ends_with(".origin") && v==origin) {
        string status=state[key.substring(0,key.length()-7)+".status"];
        if (status=="rejected") continue;
        if (status!="filled" && status!="deposited" && status!="verified") return false;
        verified=true;
    }
    return verified;
}

// Validate the actual journal before changing gear or the dressed preference.
string smmDFCRecoveryIdentity(string [string] state) {
    string origin=state["candidate"];
    string [int] parts=split_string(origin,"/");
    if (count(parts)!=3 || parts[0]!=smmDEpoch() || parts[2].to_int()<1) return "invalid";
    int begin=parts[2].to_int();
    string task=parts[1];
    smmDJournalLoad();
    if (smmDJournal[begin].event!="BEGIN" || smmDJournal[begin].task!=task) return "invalid";
    boolean ended; boolean unrelated;
    foreach seq,line in smmDJournal {
        if (line.event=="GAP") return "invalid";
        if (seq<=begin) continue;
        if (line.task==task && line.event=="BEGIN") return "superseded";
        if (line.event=="FAIL" || line.event=="RETRY" || line.event=="BEGIN") unrelated=true;
        if (line.task==task && line.event=="END") ended=true;
    }
    if (unrelated) return "invalid";
    if (ended) {
        smmDRecoverState();
        string error=smmDGet("_smm.daily.error."+task);
        if (error=="") return "normal";
        if (error!="interrupted; outcome unconfirmed" && error!=smmDFCRedressError) return "invalid";
    } else if (smmDJournalOpenSeq()!=begin) return "invalid";
    return smmDFCChildrenComplete(state,origin) ? "recover" : "invalid";
}

boolean smmDFCFinishCheckpoint(string [string] state) {
    string origin=state["candidate"];
    if (origin=="") return true;
    string [int] parts=split_string(origin,"/");
    if (count(parts)!=3 || parts[0]!=smmDEpoch() || parts[2].to_int()<1) return false;
    string task=parts[1];
    int begin=parts[2].to_int();
    smmDRecoverState();
    if (smmDJournal[begin].event!="BEGIN" || smmDJournal[begin].task!=task) return false;
    if (smmDJournalOpenSeq()==begin) smmDCloseInterrupted();
    string note="craft recovery settled "+origin;
    int latest;
    boolean ended; boolean noted; boolean otherFailure;
    foreach seq,line in smmDJournal if (line.task==task) {
        if (line.event=="BEGIN") latest=seq;
        if (seq>begin && line.event=="END") ended=true;
        if (seq>begin && (line.event=="FAIL" || line.event=="RETRY")) otherFailure=true;
        if (seq>begin && line.event=="NOTE" && line.note.starts_with(note+"; engine-v1 ")) noted=true;
    }
    if (latest==begin && otherFailure) return false;
    boolean complete=smmDFCChildrenComplete(state,origin);
    if (noted) {
        SmmDLine [int] proof;
        file_to_map(smmDJournalArchiveFile(smmDEpoch()),proof);
        boolean confirmed;
        foreach seq,line in proof if (line.task==task && line.event=="NOTE" && line.note.starts_with(note+"; engine-v1 ")) confirmed=true;
        if (!confirmed) return false;
    }
    string action=smmDFCCheckpointAction(origin,smmDEpoch(),parts[0]+"/"+task+"/"+latest,
        smmDGet("_smm.daily.error."+task),ended,noted,complete);
    if (action=="manual") return false;
    if (action=="note") {
        smmDCheckpoint(task,"NOTE",note,smmDGet("_smm.daily.tries."+task).to_int(),
            smmDGet("_smm.daily.done."+task)==smmDEpoch(),smmDGet("_smm.daily.failed."+task)==smmDEpoch(),smmDMuseumTurnsUsed(),"");
        SmmDLine [int] disk;
        file_to_map(smmDJournalArchiveFile(smmDEpoch()),disk);
        int seq=smmDJournalNext()-1;
        if (disk[seq].task!=task || disk[seq].event!="NOTE" || disk[seq].note!=smmDJournal[seq].note) return false;
    }
    state["closed."+origin]=action;
    remove state["candidate"]; remove state["checkpointPending"]; remove state["remaining"];
    return smmCraftSave(state);
}

boolean smmDFCRestoreLease(string [string] state) {
    if (state["lease"]=="") return true;
    if (state["lease"]!="fenced" && state["lease"]!="restoring") return false;
    state["lease"]="restoring";
    if (!smmCraftSave(state)) return false;
    foreach i,key in split_string(kSmmDFCFenceProps,"\\|") {
        if (!(state contains ("original."+key)) || !(state contains ("temporary."+key))) return false;
        string old=url_decode(state["original."+key]);
        if (get_property(key)==url_decode(state["temporary."+key])) {
            set_property(key,old);
            if (get_property(key)!=old) return false;
        }
    }
    remove state["lease"];
    return smmCraftSave(state);
}

// The planner reservation is advisory. It never grants permission to cast.
// Keep its lease separate from the temporary crafting preference fence.
string kDFCMPResource = "mp.current";
string kDFCMPHandle = "daily.freecraft.inigo";
boolean gDFCAcquiredMPReserve=false;
int gDFCMPUnits;
int smmDFCPlannerWrites;

boolean smmDFCMPLease(string [string] state) {
    return state contains "mpReserveOwned" || state contains "mpUnits" || state contains "mpEpoch";
}

int smmDFCMPHeld(SmmRPReservation [int] entries) {
    int held;
    foreach i, entry in entries if (entry.resource==kDFCMPResource && entry.owner==kDFCMPHandle) {
        if (held!=0 || entry.units<=0) return -1;
        held=entry.units;
    }
    return held;
}

boolean smmDFCMPFixture() {
    return smmDTestMode && smmRPLedgerTestMode && smmCraftFileOverride!="" && my_id().to_int()<1;
}

boolean smmDFCRestoreMP(string [string] state) {
    if (!smmDFCMPLease(state)) return true;
    int units=state["mpUnits"].to_int();
    if (state["mpReserveOwned"]!="true" || units<=0 || state["mpUnits"]!=units.to_string() ||
        state["mpEpoch"]=="" || state["mpEpoch"]!=state["epoch"]) return false;
    // The planner expires entries on rollover. Never release a new day's hold.
    if (state["mpEpoch"]==smmDEpoch()) {
        if (smmDIsDryRun() || smmSpendDryRun() || smmDFCNormalizeMode(smmDSetting("freeCrafts"))!="act") return false;
        SmmRPReservation [int] entries=smmRPReservations();
        int held=smmDFCMPHeld(entries);
        if (held!=0 && held!=units) return false;
        if (held>0) {
            foreach i, entry in entries if (entry.resource==kDFCMPResource && entry.owner==kDFCMPHandle)
                entries[i].units=0;
            smmDFCPlannerWrites+=1;
            smmRPSaveReservations(entries);
            if (smmDFCMPHeld(smmRPReservations())!=0) return false;
        }
    }
    remove state["mpReserveOwned"];
    remove state["mpUnits"];
    remove state["mpEpoch"];
    return smmCraftSave(state);
}

void smmDFCReleaseMPReserve() {
    if (!gDFCAcquiredMPReserve) return;
    gDFCAcquiredMPReserve=false;
    string [string] state;
    if (!smmCraftRead(state) || state["mpEpoch"]!=smmDEpoch() ||
        state["mpUnits"]!=gDFCMPUnits.to_string() || !smmDFCRestoreMP(state))
        abort("Craft MP lease changed. Reconcile before resuming.");
}

boolean smmDFCInigoEnabled() {
    return smmDFCNormalizeMode(smmDSetting("freeCrafts"))=="act" &&
        smmDSetting("freeCraftsInigos")=="act" && !smmDIsDryRun() && !smmSpendDryRun() &&
        !smmSpendReadOnly && !smmSpendAbortPortfolio && smmDStopRun=="" && !smmDCapacityLocked();
}

boolean smmDFCAcquireMP(int units) {
    if (!smmDFCInigoEnabled() || units<=0 || gDFCAcquiredMPReserve ||
        (!smmDFCMPFixture() && (!smmCraftTransport("cast") || !smmCraftTransport("create")))) return false;
    string [string] state;
    SmmRPReservation [int] entries=smmRPReservations();
    if (!smmCraftRead(state) || smmCraftBlocked(state) || state["candidate"]!="" ||
        (state["epoch"]!="" && state["epoch"]!=smmDEpoch()) || smmDFCMPLease(state) ||
        smmDFCMPHeld(entries)!=0) return false;
    state["epoch"]=smmDEpoch();
    state["mpEpoch"]=state["epoch"];
    state["mpUnits"]=units.to_string();
    state["mpReserveOwned"]="true";
    if (!smmCraftSave(state)) abort("Cannot persist craft MP lease");
    if (smmDFCMPFixture()) {
        entries[count(entries)]=new SmmRPReservation(kDFCMPResource,kDFCMPHandle,units);
        smmRPSaveReservations(entries);
    } else if (!smmRPReserve(kDFCMPResource,kDFCMPHandle,units)) {
        if (!smmDFCRestoreMP(state)) abort("Cannot unwind refused craft MP lease");
        return false;
    }
    smmDFCPlannerWrites+=1;
    gDFCMPUnits=units;
    gDFCAcquiredMPReserve=true;
    if (smmDFCMPHeld(smmRPReservations())!=units) abort("Cannot confirm craft MP reservation");
    return true;
}

// Only revalidated executable demand can request a cast. The offline market
// screen is not evidence of a sale. No live provider is installed.
record SmmDFCInigoDemand {
    item product;
    string mode;
    int crafts;
};
string smmDFCInigoDemandHook;
int smmDFCTestInigoCost;
skill kDFCInigoSkill=$skill[Inigo's Incantation of Inspiration];
effect kDFCInigoEffect=to_effect(716);

boolean smmDFCNeedsInigo(SmmDFCInigoDemand demand, SmmDFCPools pools, boolean casting) {
    if (demand.product==$item[none] || demand.crafts<=0 || pools.inconsistent || pools.blockedGeneral ||
        smmDFCReservedGeneral(pools)>0) return false;
    int passive=smmDFCGeneralRemaining(pools);
    if (demand.mode==kSmmDFCModeCooking) passive+=smmDFCCookingOnlyRemaining(pools);
    else if (demand.mode==kSmmDFCModeMixing) passive+=smmDFCMixingOnlyRemaining(pools);
    else if (demand.mode==kSmmDFCModeGeneral && !pools.blockedSmith) passive+=smmDFCSmithRemaining(pools);
    else return false;
    return casting ? passive==0 : demand.crafts>passive;
}

boolean smmDFCInigoGear(item hat) {
    return hat!=$item[jewel-eyed wizard hat] && hat!=$item[replica jewel-eyed wizard hat] &&
        hat!=$item[dilapidated wizard hat] && hat!=$item[opera mask];
}

boolean [effect] smmDFCSongs() {
    boolean [effect] songs;
    foreach e,n in my_effects() if (n>0 && (isATSong(e) || e==kDFCInigoEffect ||
        e==$effect[Rolando's Rondo of Resisto])) songs[e]=true;
    return songs;
}

boolean smmDFCExactSongs(boolean [effect] prior, boolean [effect] post) {
    if (!post[kDFCInigoEffect]) return false;
    foreach e in prior if (!post[e]) return false;
    foreach e in post if (e!=kDFCInigoEffect && !prior[e]) return false;
    return true;
}

boolean smmDFCVerifyInigo(boolean accepted, boolean [effect] songs, boolean [effect] post,
        boolean sameOutfit, item hat, int turnsGained, int duration, int mpUsed, int cost,
        int castsAdded, boolean sameResources) {
    return accepted && smmDFCExactSongs(songs,post) && sameOutfit && smmDFCInigoGear(hat) &&
        duration>0 && turnsGained==duration && cost>0 && mpUsed==cost && castsAdded==1 && sameResources;
}

void smmDFCInigo(boolean casting) {
    if (!smmDFCInigoEnabled() || smmDFCInigoDemandHook=="" || smmDGet(kSmmDFCMismatchKey)==smmDEpoch() ||
        !(smmDTaskIndex contains "free.crafts") || smmDMode(smmDTasks[smmDTaskIndex["free.crafts"]])!="on") return;
    boolean fixture=!casting && smmDFCMPFixture() && smmDFCTestPoolsOverride && smmDFCTestInigoCost>0;
    if (!fixture && (!smmCraftTransport("cast") || !smmCraftTransport("create") ||
        !smmDFenceInspect().ok || smmDInEncounter() || rollover()<=0 || smmDSecondsToRollover()<=120)) return;
    SmmDFCInigoDemand demand=call SmmDFCInigoDemand smmDFCInigoDemandHook();
    if (!smmDFCNeedsInigo(demand,smmDFCReadPools(),casting)) return;
    if (fixture) { smmDFCAcquireMP(smmDFCTestInigoCost); return; }
    if (!have_skill(kDFCInigoSkill) ||
        !is_unrestricted(kDFCInigoSkill) || !smmDFCInigoGear(equipped_item($slot[hat])) ||
        available_amount($item[jewel-eyed wizard hat])>0 || available_amount($item[replica jewel-eyed wizard hat])>0 ||
        get_property("_inigosCasts").to_int()>=5 || smmRPCastAdapter!="") return;
    boolean [effect] songs=smmDFCSongs();
    if (!songs[kDFCInigoEffect] && count(songs)>=maxAccordionSongs()) return;
    int cost=mp_cost(kDFCInigoSkill);
    int duration=turns_per_cast(kDFCInigoSkill);
    int turns=have_effect(kDFCInigoEffect);
    if (cost<=0 || turns+duration<5 || my_mp()<cost) return;
    if (!casting) { smmDFCAcquireMP(cost); return; }

    smmDFCReleaseMPReserve();
    if (smmDFCMPHeld(smmRPReservations())!=0 ||
        smmRPSpendable(kDFCMPResource,kDFCMPHandle,smmRPLiveResources(),smmRPReservations())<cost) return;
    string [string] state;
    int begin=smmDJournalOpenSeq();
    if (!smmCraftRead(state) || smmDFCMPLease(state) || begin<1 || smmDJournal[begin].task!="free.crafts") return;
    int mp=my_mp();
    int casts=get_property("_inigosCasts").to_int();
    string outfit=smmDailyOutfitKey();
    string id=smmCraftBegin(state,smmDEpoch(),"free.crafts",begin,"inigo",demand.product,1,0,
        outfit,mp+"/"+casts+"/"+turns);
    if (id=="") abort("Cannot persist Inigo cast intent");
    boolean accepted=smmCraftTransport("cast") && smmRPUseSkill(1,kDFCInigoSkill);
    boolean verified=smmDFCVerifyInigo(accepted,songs,smmDFCSongs(),smmDailyOutfitKey()==outfit,
        equipped_item($slot[hat]),have_effect(kDFCInigoEffect)-turns,duration,mp-my_mp(),cost,
        get_property("_inigosCasts").to_int()-casts,my_adventures()==state[id+".adv"].to_int() &&
        my_meat()==state[id+".meat"].to_int());
    if (!verified) {
        smmSpendAbortPortfolio=true;
        smmDSetHaltKind("INVARIANT");
        abort("Unverified Inigo cast. Pending receipt requires reconciliation.");
    }
    state[id+".status"]="verified";
    remove state["active"];
    // The qualifying craft still remains. A cast alone cannot clear its checkpoint.
    if (!smmCraftSave(state)) abort("Cannot persist Inigo cast result");
}

void smmDFCReserveMP() {
    smmDFCInigo(false);
}

SmmDFCResult smmDFCExecute(string taskId) {
	if (taskId=="free.crafts") smmDFCInigo(true);
	boolean previous = smmMuseumSetCacheOnly(true);
	SmmDFCAuth auth=smmDFCAuthorize(false);
	boolean readOnly = smmSpendSetReadOnly(true);
	string prevTier = smmPricegunSetContext("craft");
	try {
		if (smmDFCNormalizeMode(smmDSetting("freeCrafts")) == "act")
			smmDFCNote(taskId, "act is locked; reporting only: "+auth.reason);
		return smmDFCProcess(taskId, false);
	} finally {
		smmPricegunSetContext(prevTier);
		smmSpendSetReadOnly(readOnly);
		smmMuseumSetCacheOnly(previous);
	}
}

void smmDFCRun() {
	try { smmDFCExecute("free.crafts"); }
	finally {
		if (!smmDIsDryRun()) {
			smmPricegunMarkCraftTerminal();
			smmPricegunFlush();
		}
	}
}

void smmDFCNormalEnd(string task) {
    if (task!="close.spend" && task!="free.crafts") return;
    string [string] state;
    if (!smmCraftRead(state)) abort("Cannot verify craft checkpoint");
    if (state["candidate"]=="" || smmCraftBlocked(state)) return;
    if (!state["candidate"].starts_with(smmDEpoch()+"/"+task+"/")) return;
    if (!smmDFCFinishCheckpoint(state)) abort("Cannot retire craft checkpoint");
}
