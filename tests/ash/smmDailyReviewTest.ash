// Offline regressions for the November 25-26 live failures and accounting.
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string message) {
 checks += 1;
 if (!ok) { failures += 1; print("FAIL: " + message, "red"); }
}
void testCombatPolicy() {
 check(!smmDailyRocketAllowed(false, 0, 0), "a missing blue rocket cannot enter the macro");
 check(smmDailyRocketAllowed(false, 1, 0), "an owned usable blue rocket is allowed");
 check(!smmDailyRocketAllowed(false, 1, 10), "no redundant rocket with its effect active");
 check(!smmDailyRocketAllowed(true, 1, 0), "no aftercore rocket policy in Ronin");
 // 2026-12-11: heal to the fight's cost, not to a share of maximum.
 check(smmDailyCombatHpTarget(60000, 10, 600, 5) == 9001, "a known fight needs its abort line plus five worst hits, not 60% of a large maximum");
 check(smmDailyCombatHpTarget(60000, 25, -1, 5) == 36000, "an unknown fight retains the 60% minimum");
 check(!smmDZoneCanRoll($location[The Slime Tube], $monster[Mother Slime], 0), "routine Slime Tube entries exclude unsummoned Mother Slime");
 check(smmDZoneDamagePerRound($location[The Ley Nexus]) >= 0, "the Ley Nexus includes its zero-rate choice boss");
 check(smmDailyCombatHpTarget(60000, 66, -1, 5) == 42601, "an unknown fight with a high abort line still has a damage margin");
 check(smmDailyCombatHpTarget(1, 100, -1, 5) == 1, "the unknown-fight floor is capped at available HP");
 check(smmDZoneDamagePerRound($location[The Daily Dungeon]) >= 0, "the Daily Dungeon uses its listed monsters despite its variable combat rate");
 check(smmDFightHpTarget($location[Sailing the PirateRealm Seas], 0) == 0, "a sea voyage has no combat HP requirement");
 smmDRedirectMonsters[$monster[shadow scythe]] = true;
 check(smmDScythePossible($location[Shadow Rift (The 8-Bit Realm)]) && !smmDScythePossible($location[The Daily Dungeon]), "full HP is scoped to the possible scythe encounter");
 check(!smmDNoCombatEntry($location[Sailing the PirateRealm Seas]), "a named redirected opponent supersedes the zone-only noncombat estimate");
 clear(smmDRedirectMonsters);
 check(smmDNoCombatEntry($location[Sailing the PirateRealm Seas]), "clearing the redirect restores the no-combat entry");
 check(smmDailyCombatHpTarget(1000, 25, 10, 5, 300) == 601, "slime opening damage adds to the macro floor and expected hits");
 check(smmDailyCombatHpTarget(1000, 50, 10, 5) == 551, "CyberRealm needs a hit allowance above its 50% abort");
 check(smmDailyCombatHpTarget(1000, 25, 8 + 9 + 10, 5) == 386, "the LOV choice chain budgets for all three fights");
 check(smmDailyCombatHpTarget(2000, 50, 400, 5) == 2000, "a target above maximum is capped at maximum");
 check(smmDailyCombatHpTarget(1000, 25, 0, 5) == 251, "a harmless zone still keeps HP above the abort line");
 check(smmDailyCombatHpTarget(1000, 25, 10, 0) == 261, "zero rounds still plans for one hit");
 check(smmDailyCcsHpAbortPercent("unrestricted", "Shadow Spire", $class[turtle tamer]) == 66, "a CCS section's own higher abort line is used, by name in any case");
 check(smmDailyCcsHpAbortPercent("unrestricted", "octopus gardener", $class[turtle tamer]) == 25, "a Turtle Tamer's other monsters get the class setups' line");
 check(smmDailyCcsHpAbortPercent("unrestricted", "LOV Enforcer", $class[turtle tamer]) == 25, "a section line below the class line keeps the class line");
 check(smmDailyCcsHpAbortPercent("unrestricted", "octopus gardener", $class[sauceror]) == 50, "a Sauceror meets the consult's 50% line in the default section");
 check(smmDailyCcsHpAbortPercent("unrestricted", "octopus gardener", $class[seal clubber]) == 33, "a Seal Clubber meets the consult's 33% line");
 check(smmDailyClassHpAbortPercent($class[turtle tamer]) == 20 && smmDailyClassHpAbortPercent($class[disco bandit]) == 25 && smmDailyClassHpAbortPercent($class[accordion thief]) == 33, "the consult's class lines are unchanged");
 check(smmDailyCcsHpAbortPercent("default", "octopus gardener", $class[turtle tamer]) == 50, "another combat script gets its global prefix line");
 check(smmDailyCcsHpAbortPercent("Unrestricted.ccs", "shadow spire", $class[turtle tamer]) == 66, "the combat script name matches with a .ccs suffix and in any case");
 check(smmDailyFundedTurnsLeft(103, 100, 5) == 2, "a resumed grind retains only its unspent funded turns");
 check(smmDailyFundedTurnsLeft(107, 100, 5) == 0, "overrun cannot create negative or additional capacity");
 check(smmDailyFundedTurnsLeft(100, 100, 0) == 0, "zero budget authorizes no turn");
}
void testReceipts() {
 item input = $item[seal tooth];
 check(smmDailyValuedDelta(input, 5, 0, 0) == -5, "fully consumed owned inputs are charged");
 check(smmDailyValuedDelta(input, 20, 20, 0) == 0, "moving owned copies between storage, case, shop and equipment has no income");
 check(smmDailyValuedDelta($item[cosmic bowling ball], 0, 1, 0) == 0, "returning bowling ball is not produced dungeon loot");
 check(smmDailyValuedDelta($item[cosmic bowling ball], 1, 0, 0) == 0, "throwing the reusable bowling ball is not a consumption expense");
 check(smmDailyValuedDelta(input, 0, 3, 3) == 3, "real new loot remains counted");
 string log = "buy 2 seal tooth for 100 each from shop #42 on 20261126\nYou acquire seal tooth (2)\n"
  + "equip weapon seal tooth\n> You acquire an item: seal tooth\nYou acquire an effect: Shamed (10)\n";
 SmmDailyItemReceipt [item] receipt = smmDailyItemReceipts(log);
 check(receipt[input].requestedBuys == 2 && receipt[input].requestedMeat == 200, "purchase requests remain separate from observed gains");
 check(receipt[input].acquired == 2 && receipt[input].nativeDrops == 0, "quoted diagnostics and effects cannot become loot");
 monster foe = $monster[spooky vampire];
 item drop = $item[none];
 foreach i, d in item_drops_array(foe) { drop = d.drop; break; }
 check(drop != $item[none], "native-loot fixture has a known monster drop");
 receipt = smmDailyItemReceipts("Encounter: spooky vampire\nRound 1: Test wins the fight!\nYou acquire an item: " + drop + "\n");
 check(receipt[drop].nativeDrops == 1, "a native drop follows an observed win");
 receipt = smmDailyItemReceipts("Encounter: spooky vampire\nYou acquire an item: " + drop + "\n");
 check(receipt[drop].nativeDrops == 0, "an encounter without victory cannot claim native loot");
 receipt = smmDailyItemReceipts("Encounter: spooky vampire\nRound 1: Test wins the fight!\nYou acquire an item: cosmic bowling ball\n");
 check(receipt[$item[cosmic bowling ball]].nativeDrops == 0, "returned equipment is not a monster's native drop");
}
void testPrices() {
 check(smmDailyPurchaseLimit(500, 300.9) == 330, "purchase boundary enforces the average plus 10%");
 check(smmDailyPurchaseLimit(200, 300.9) == 200, "a tighter caller limit survives");
 check(smmDailyPurchaseLimit(500, 0) == 0, "unknown average cannot authorize a purchase");
 check(smmDailyPurchaseLimit(500, -1) == 0, "bad average fails closed");
 check(smmDailyPurchaseLimit(0, 300) == 0, "zero allowance cannot buy");
}

void testMarginalLiquidity() {
 check(smmDailyLiquidCapacity(1400, 7, 0.1) == 70, "capacity uses fourteen complete dates, a seven-day horizon and ten percent share");
 check(smmDailyLiquidCapacity(1400, 999, 1.0) == 750, "horizon and market share cannot imply market monopoly");
 check(smmDailyLiquidCapacity(1400, 0, 0.1) == 0 && smmDailyLiquidCapacity(0, 7, 0.1) == 0, "zero horizon or unknown demand gives no sale capacity");
 check(smmDailyLiquidValue(100, 15, 20, 1000, 20) == 6900, "only five copies have capacity beyond the existing backlog");
 check(smmDailyLiquidValue(100, 20, 20, 1000, 20) == 2000, "full backlog values incremental copies at autosell");
 check(smmDailyLiquidValue(100, 50000, 20, 1000, 20) == 2000, "large unsold stock cannot inflate a new grind's expected proceeds");
 check(smmDailyLiquidValue(100, 0, 200, 1000, 20) == 100000, "liquid output can retain the conservative sale price");
 check(smmDailyLiquidValue(100, 0, 20, 10, 20) == 2000, "a poor sale quote never erases the autosell floor");
 check(smmDailyLiquidValue(100, 0, 0, 0, 0) == 0, "unknown demand and no autosell manufacture no income");
 check(smmDailyLiquidValue(0, 0, 200, 1000, 20) == 0 && smmDailyLiquidValue(-1, 0, 200, 1000, 20) == 0, "no positive copies yield no liquidation value");
 check(smmDailyLiquidValue(1000000000, 0, 1000000000, 1000000000, 20) == 1000000000, "large estimates saturate safely");
}
void testCompletion() {
 smmDTestMode = true;
 clear(smmDTestProps);
 check(smmDSetting("profile") == "plan", "an unset profile defaults to plan");
 check(smmDCompletionProblem() != "", "having a nightcap alone cannot complete unfinished tasks");
 foreach i, t in smmDTasks if (t.id.starts_with("goodnight")) smmDSet("_smm.daily.done." + t.id, smmDEpoch());
 check(smmDCompletionProblem() == "", "finished end-of-day tasks pass the task completion gate");
 smmDSet("_smm.daily.error.close.store", "fixture: required command did not finish");
 check(smmDCompletionProblem().contains_text("close.store"), "an unfinished repeating close worker also prevents a complete marker");
 smmDSet("_smm.daily.error.close.store", "");
 smmDSet("_smm.daily.failed.goodnight.adv.fax", smmDEpoch());
 check(smmDCompletionProblem().contains_text("goodnight.adv.fax"), "a failed child is visible even after goodnight finishes");
 smmDSet("_smm.daily.failed.goodnight.adv.fax", "");
 smmDSet("smm.daily.task.goodnight.adv.locket", "dry");
 check(smmDCompletionProblem().contains_text("disabled"), "a dry required task is not a completed day");
 check(smmDSelected(smmDTasks[smmDTaskIndex["goodnight.adv.fax"]], "goodnight.adv"), "old group command selects its new resumable children");
 check(!smmDSelected(smmDTasks[smmDTaskIndex["goodnight.adv.fax"]], "goodnight.adv.locket"), "retrying one child does not select another");
 smmDTestMode = false;
 clear(smmDTestProps);
}
void testCollectionBudget() {
 check(smmDailyCollectionEligible(true, true, true, 10), "named unbuyable target with a known gap qualifies");
 check(!smmDailyCollectionEligible(true, true, false, 10), "unknown rankings invent no collection entitlement");
 check(!smmDailyCollectionEligible(true, true, true, 0), "closed gap stops the collection exemption");
 check(!smmDailyCollectionEligible(false, true, true, 10), "buyable output does not bypass the profit test");
 check(!smmDailyCollectionEligible(true, false, true, 10), "nondisplayable output cannot fund Museum losses");
 check(smmDailyCollectionCanFund(0, 0, 2, 4500, 9000), "two-turn target fits its funded loss");
 check(!smmDailyCollectionCanFund(1, 0, 2, 4500, 9000), "cannot overcommit even one Meat");
 check(smmDailyCollectionCanFund(9000, 9000, 2, 4500, 9000), "resuming a reservation does not charge it twice");
 check(!smmDailyCollectionCanFund(9000, 9000, 3, 4500, 9000), "resuming cannot expand the reservation beyond the budget");
 check(!smmDailyCollectionCanFund(0, 0, 0, 4500, 9000), "zero-turn target cannot bypass a budget");
 check(!smmDailyCollectionCanFund(0, 0, 2, 0, 9000), "unknown turn value cannot authorize a loss");
 check(dailyGrindCollectionTarget("oasis") == $item[none], "incidental untradeable drops do not exempt Oasis");
}
void testResourceOutcomes() {
 check(smmDTPoolOwner(smmDTParsePool("glove|_powerfulGloveBatteryPowerUsed|100|item:Powerful Glove")) == "route / garbo", "Glove battery is not mistaken for an MP recovery battery");
 check(smmDailyResourceState(10, 10, "", "", "nep", false) == "used", "exhausted counter is used");
 check(smmDailyResourceState(6, 10, "server returned Party's Over", "", "nep", false).starts_with("blocked"), "closed Party is blocked, not four missed fights");
 check(smmDailyResourceState(0, 3, "", "collection tomorrow", "grinds", false).starts_with("reserved"), "declared retention has a reason");
 check(smmDailyResourceState(0, 3, "", "", "goodnight", true).starts_with("missed"), "owner failure is actionable");
 check(smmDailyResourceState(4, 5, "", "", "grinds", false).starts_with("unspent"), "a spare saber use is not automatically waste");
}
void main() {
 testCombatPolicy(); testReceipts(); testPrices(); testMarginalLiquidity(); testCompletion(); testCollectionBudget(); testResourceOutcomes();
 if (failures == 0) print("PASS smmDailyReviewTest: " + checks + " checks");
 else print("FAILED smmDailyReviewTest: " + failures + " of " + checks + " checks", "red");
}
