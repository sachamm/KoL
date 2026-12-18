// Offline regressions for the November 25-26 live failures and accounting.
import <smmDailyTasks.ash>
import <pr.ash>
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
 // 2026-12-16 science stop: the waiter disguise's Copperhead Club visit
 check(smmDailyNoncombatVisitHpTarget(99257, 25, 0, -1, 5, 0) == 24816, "a marked visit without a redirect holds only the abort line");
 check(smmDailyCombatHpTarget(99257, 25, -1, 5) == 59555, "the same visit unmarked was an unknown fight at 60%");
 check(smmDailyNoncombatVisitHpTarget(99257, 25, 1, -1, 5, 0) == 59555, "a named redirect with unknown damage keeps the 60% minimum");
 check(smmDailyNoncombatVisitHpTarget(99257, 25, 1, 600, 5, 0) == 27816, "a named redirect's known hits are budgeted");
 check(smmDailyNoncombatVisitHpTarget(99257, 25, 0, 0, 5, 30000) == 30000, "a caller's higher minimum wins");
 check(smmDailyNoncombatVisitHpTarget(1000, 25, 0, 0, 5, 5000) == 1000, "the target is capped at maximum");
 string mark = smmDailyNoncombatVisitMark(1489227, "The Copperhead Club");
 check(smmDailyNoncombatVisitMatches(mark, 1489227, "The Copperhead Club"), "a mark matches its own turn and zone");
 check(!smmDailyNoncombatVisitMatches(mark, 1489228, "The Copperhead Club"), "a mark lapses once a turn is spent");
 check(!smmDailyNoncombatVisitMatches(mark, 1489227, "The Daily Dungeon"), "a mark covers only its zone");
 check(!smmDailyNoncombatVisitMatches("", 1489227, "The Copperhead Club") && !smmDailyNoncombatVisitMatches(smmDailyNoncombatVisitMark(5, "none"), 5, "none"), "no mark, or the none location, never matches");
 check(!smmDNoncombatVisit($location[none]), "the none location is never a marked visit");
 check(smmDZoneHpAbortPercent($location[none]) >= 25, "with no monster named the visit keeps the combat script's global abort line");
 check(!smmDNoCombatEntry($location[The Copperhead Club]), "the Copperhead Club itself stays a fight zone (wanderers, unmarked visits)");
 check(smmDailyNepBlock(0, "unstarted") == "" && smmDailyNepBlock(3, "started") == "", "nep runs while the quest is on offer or under way");
 check(smmDailyNepBlock(1, "") != "", "nep skips once the quest was declined today (2026-12-17, garbo first)");
 check(smmDailyNepBlock(0, "finished") != "" && smmDailyNepBlock(10, "started") != "", "a finished quest or used free turns still stop nep");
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
string smmTestExtractFunctionBody(string src, string signature) {
 string normalized = replace_string(src, "\r\n", "\n");
 int start = index_of(normalized, signature);
 if (start < 0) return "";
 int end = index_of(normalized, "\n}", start);
 if (end < 0) return "";
 return substring(normalized, start, end + 2);
}

string smmTestStripLineComments(string body) {
 buffer out;
 foreach idx, rawLine in split_string(body, "\n") {
  int commentPos = index_of(rawLine, "//");
  string code = commentPos >= 0 ? substring(rawLine, 0, commentPos) : rawLine;
  append(out, code);
  append(out, "\n");
 }
 return out.to_string();
}

void testBurnLoopGuards() {
 // Pure counter progress helper
 check(smmLoopMadeProgress(0, 1, true), "increasing counter makes progress");
 check(smmLoopMadeProgress(3, 6, true), "multi-step counter increase makes progress");
 check(!smmLoopMadeProgress(2, 2, true), "unchanged counter fails increasing progress guard");
 check(!smmLoopMadeProgress(3, 2, true), "decreasing counter fails increasing progress guard");
 check(smmLoopMadeProgress(10, 9, false), "decreasing counter makes progress");
 check(smmLoopMadeProgress(11, 0, false), "clearing counter to zero makes progress");
 check(!smmLoopMadeProgress(10, 10, false), "unchanged counter fails decreasing progress guard");
 check(!smmLoopMadeProgress(10, 11, false), "increasing counter fails decreasing progress guard");

 // Loop 1: burnInstaKills pure guards
 check(smmInstaKillMaxPasses(0) == 3 && smmInstaKillMaxPasses(-1) == 3, "insta-kill pass ceiling floors at 3");
 check(smmInstaKillMaxPasses(3) == 6, "insta-kill pass ceiling gives headroom above 3 kills");
 check(smmInstaKillMaxPasses(7) == 10, "insta-kill pass ceiling accommodates 7+ daily free kills");
 check(smmInstaKillMaxPasses(2147483647) == 50, "insta-kill pass ceiling caps kMaxInt without overflowing");
 check(smmInstaKillCanContinue($skill[Shattering Punch], 3, 10), "insta-kill loop continues with skill, tries, and adventures");
 check(!smmInstaKillCanContinue($skill[none], 3, 10), "insta-kill loop stops when no skill remains");
 check(!smmInstaKillCanContinue($skill[Shattering Punch], 0, 10), "insta-kill loop stops when tries are exhausted");
 check(!smmInstaKillCanContinue($skill[Shattering Punch], -1, 10), "insta-kill loop stops on negative tries");
 check(!smmInstaKillCanContinue($skill[Shattering Punch], 3, 0), "insta-kill loop stops when adventures reach zero");
 check(smmInstaKillMadeProgress($skill[Shattering Punch], 3, 4, $skill[Shattering Punch], 2, 3), "decrementing skill uses counts as insta-kill progress");
 check(smmInstaKillMadeProgress($skill[Shattering Punch], 1, 2, $skill[Gingerbread Mob Hit], 1, 1), "switching to the next free-kill skill counts as progress");
 check(smmInstaKillMadeProgress($skill[Darts: Aim for the Bullseye], 2147483647, 2147483647, $skill[none], 0, 0), "exhausting an unlimited-count skill counts as progress");
 check(smmInstaKillMadeProgress($skill[Shattering Punch], 3, 4, $skill[Shattering Punch], 3, 3), "decreasing total free kills counts as progress");
 check(!smmInstaKillMadeProgress($skill[Shattering Punch], 3, 4, $skill[Shattering Punch], 3, 4), "unchanged skill, uses, and total kills fails progress guard");

 // Simulate 7 successful free kills (Chest X-Ray x3, Shattering Punch x3, Mob Hit x1) -> all 7 complete
 int simMaxPasses = smmInstaKillMaxPasses(7);
 int simTries = 3;
 int simRemaining = 7;
 int simExecuted = 0;
 while (smmInstaKillCanContinue(simRemaining > 0 ? $skill[Shattering Punch] : $skill[none], min(simTries, simMaxPasses), 10)) {
  simMaxPasses -= 1;
  int beforeKills = simRemaining;
  skill beforeSkill = beforeKills > 4 ? $skill[Chest X-Ray] : (beforeKills > 1 ? $skill[Shattering Punch] : $skill[Gingerbread Mob Hit]);
  int beforeUses = beforeKills > 4 ? beforeKills - 4 : (beforeKills > 1 ? beforeKills - 1 : 1);
  simRemaining -= 1;
  skill afterSkill = simRemaining > 4 ? $skill[Chest X-Ray] : (simRemaining > 1 ? $skill[Shattering Punch] : (simRemaining == 1 ? $skill[Gingerbread Mob Hit] : $skill[none]));
  int afterUses = simRemaining > 4 ? simRemaining - 4 : (simRemaining > 1 ? simRemaining - 1 : simRemaining);
  simExecuted += 1;
  if (!smmInstaKillMadeProgress(beforeSkill, beforeUses, beforeKills, afterSkill, afterUses, simRemaining)) {
   simTries -= 1;
   break;
  }
  simTries = 3;
 }
 check(simExecuted == 7 && simRemaining == 0, "burnInstaKills loop completes all 7 successful free kills without capping at 3");

 // Simulate a stalled pass -> stops immediately after 1 pass
 int stallMaxPasses = smmInstaKillMaxPasses(7);
 int stallTries = 3;
 int stallPasses = 0;
 while (smmInstaKillCanContinue($skill[Shattering Punch], min(stallTries, stallMaxPasses), 10)) {
  stallMaxPasses -= 1;
  stallPasses += 1;
  if (!smmInstaKillMadeProgress($skill[Shattering Punch], 3, 7, $skill[Shattering Punch], 3, 7)) {
   stallTries -= 1;
   break;
  }
  stallTries = 3;
 }
 check(stallPasses == 1 && stallTries == 2, "burnInstaKills loop stops immediately on the first stalled pass");

 // Loop 2: burnTimeSpinnerRecentFights index bounds & filtering
 monster [int] emptyMonsters;
 check(smmTimeSpinnerNextIndex(emptyMonsters, 0, 0) == 0 && count(emptyMonsters) == 0, "empty Time-Spinner list returns 0 without mutating map");
 monster [int] tsMonsters;
 tsMonsters[0] = $monster[none];
 tsMonsters[1] = $monster[unemployed knob goblin];
 tsMonsters[2] = $monster[giant sandworm];
 tsMonsters[3] = $monster[none];
 check(smmTimeSpinnerNextIndex(tsMonsters, 0, 2) == 1, "Time-Spinner skips $monster[none] and picks unemployed knob goblin before 3 beer lenses");
 check(smmTimeSpinnerNextIndex(tsMonsters, 0, 3) == 2, "Time-Spinner skips unemployed knob goblin once 3 beer lenses have dropped");
 check(smmTimeSpinnerNextIndex(tsMonsters, 3, 0) == 4 && count(tsMonsters) == 4, "Time-Spinner stops at count(tsMonsters) when only $monster[none] remains");
 check(smmTimeSpinnerNextIndex(tsMonsters, 10, 0) == 4 && count(tsMonsters) == 4, "Time-Spinner bounds out-of-range start index without auto-vivifying");
 check(smmTimeSpinnerNextIndex(tsMonsters, -5, 3) == 2, "Time-Spinner clamps negative start index");

 // Loop 5: useNashCrosbyStill index bounds & creatable filtering
 item [int] emptyProducts;
 int [item] emptyCreatable;
 check(smmStillNextIndex(emptyProducts, emptyCreatable, 0) == 0 && count(emptyProducts) == 0, "empty still list returns 0 without mutating map");
 item [int] products;
 products[0] = $item[none];
 products[1] = $item[bottle of Calcutta Emerald];
 products[2] = $item[bottle of Pete's Sake];
 products[3] = $item[bottle of Ooze-O];
 int [item] creatable;
 creatable[$item[none]] = 5;
 creatable[$item[bottle of Calcutta Emerald]] = 0;
 creatable[$item[bottle of Pete's Sake]] = 3;
 creatable[$item[bottle of Ooze-O]] = 0;
 check(smmStillNextIndex(products, creatable, 0) == 2, "still helper skips $item[none] and zero-creatable products");
 check(smmStillNextIndex(products, creatable, 3) == 4 && count(products) == 4, "still helper stops at count(products) when no creatable product remains");
 check(smmStillNextIndex(products, creatable, 20) == 4 && count(products) == 4, "still helper bounds out-of-range index without auto-vivifying");
 check(smmStillNextIndex(products, creatable, -2) == 2, "still helper clamps negative start index");

 // Loop 7: PirateRealm shop pure guards
 check(smmPRShopPurchaseMadeProgress(50, 40, true), "decreasing gold with non-empty page counts as PirateRealm shop progress");
 check(!smmPRShopPurchaseMadeProgress(15, 15, true), "unchanged gold fails PirateRealm shop progress guard");
 check(!smmPRShopPurchaseMadeProgress(15, 25, true), "increasing gold fails PirateRealm shop progress guard");
 check(!smmPRShopPurchaseMadeProgress(50, 40, false), "failed purchase response fails PirateRealm shop progress guard");
 check(smmPRShopSupplyChoice(9, 0, 0, 0) == 0, "PirateRealm supply shop stops under 10 gold");
 check(smmPRShopSupplyChoice(100, 50, 50, 2) == 0, "PirateRealm supply shop stops once grub, grog, and glue targets are met");
 check(smmPRShopSupplyChoice(100, 10, 20, 1) == 1, "PirateRealm supply shop buys grub when grub trails grog");
 check(smmPRShopSupplyChoice(100, 20, 20, 1) == 2, "PirateRealm supply shop buys grog when grog is below target and not above grub");
 check(smmPRShopSupplyChoice(100, 50, 50, 1) == 3, "PirateRealm supply shop buys glue when grub and grog are topped up");
 check(smmPRShopSupplyChoice(100, 25, 25, 0) == 3, "PirateRealm supply shop prioritizes glue when out of glue with >20 grub and grog");

 // Structural / contract checks for all 7 loops
 string unrSrc = file_to_buffer("scripts/smmUnrestricted.ash").to_string();
 string prSrc = file_to_buffer("scripts/pr.ash").to_string();

 string instaBody = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, "void burnInstaKills()"));
 check(instaBody != "", "burnInstaKills() should be readable from scripts/smmUnrestricted.ash");
 check(contains_text(instaBody, "if (instaKillSkill.theSkill != $skill[none])"), "burnInstaKills() must gate outfit dressup on having an insta-kill skill");
 check(contains_text(instaBody, "smmInstaKillMaxPasses(") && contains_text(instaBody, "maxPasses -= 1;"), "burnInstaKills() must bound total passes from initial kills without capping >3 valid kills");
 check(contains_text(instaBody, "tries -= 1;") && contains_text(instaBody, "tries = 3;"), "burnInstaKills() must decrement tries on stall and reset on progress");
 check(contains_text(instaBody, "smmInstaKillCanContinue("), "burnInstaKills() must bound skill, tries, and adventures");
 check(contains_text(instaBody, "smmInstaKillMadeProgress(") && contains_text(instaBody, "\"orange\"") && contains_text(instaBody, "break;"), "burnInstaKills() must break with an orange warning on no progress");

 string tsBody = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, "void burnTimeSpinnerRecentFights()"));
 check(tsBody != "", "burnTimeSpinnerRecentFights() should be readable from scripts/smmUnrestricted.ash");
 check(contains_text(tsBody, "smmTimeSpinnerNextIndex(") && contains_text(tsBody, "bestIndex < count(tsMonsters)"), "burnTimeSpinnerRecentFights() must bound bestIndex by count(tsMonsters)");
 check(contains_text(tsBody, "== $monster[none]") && contains_text(tsBody, "smmLoopMadeProgress(") && contains_text(tsBody, "\"orange\"") && contains_text(tsBody, "break;"), "burnTimeSpinnerRecentFights() must guard $monster[none] and break with an orange warning on no minute progress");

 string freeUseBody = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, "void burnFreeUseItems()"));
 check(freeUseBody != "", "burnFreeUseItems() should be readable from scripts/smmUnrestricted.ash");
 int firstFreeUseGuard = index_of(freeUseBody, "smmLoopMadeProgress(");
 int secondFreeUseGuard = firstFreeUseGuard >= 0 ? index_of(freeUseBody, "smmLoopMadeProgress(", firstFreeUseGuard + 1) : -1;
 check(firstFreeUseGuard >= 0 && secondFreeUseGuard > firstFreeUseGuard, "burnFreeUseItems() must guard both genie and monkey paw loops with smmLoopMadeProgress()");
 check(contains_text(freeUseBody, "\"orange\"") && contains_text(freeUseBody, "break;"), "burnFreeUseItems() must break with an orange warning when a wish counter stalls");

 string godLobsterBody = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, "void burnGodLobster()"));
 check(godLobsterBody != "", "burnGodLobster() should be readable from scripts/smmUnrestricted.ash");
 check(contains_text(godLobsterBody, "smmLoopMadeProgress(") && contains_text(godLobsterBody, "\"orange\"") && contains_text(godLobsterBody, "break;"), "burnGodLobster() must break with an orange warning if _godLobsterFights does not increase");

 string stillBody = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, "void useNashCrosbyStill()"));
 check(stillBody != "", "useNashCrosbyStill() should be readable from scripts/smmUnrestricted.ash");
 check(contains_text(stillBody, "smmStillNextIndex(") && contains_text(stillBody, "i < count(distilledLiquour)"), "useNashCrosbyStill() must bound its product index by count(distilledLiquour)");
 check(contains_text(stillBody, "smmLoopMadeProgress(") && contains_text(stillBody, "\"orange\"") && contains_text(stillBody, "break;"), "useNashCrosbyStill() must break with an orange warning if stills_available() does not decrease");

 string shadowBody = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, "void grindRufusAndTheShadowRiftsForFreeHelper()"));
 check(shadowBody != "", "grindRufusAndTheShadowRiftsForFreeHelper() should be readable from scripts/smmUnrestricted.ash");
 check(contains_text(shadowBody, "my_adventures() > 0"), "Shadow Affinity loop must check my_adventures() > 0");
 check(contains_text(shadowBody, "smmLoopMadeProgress(") && contains_text(shadowBody, "\"orange\"") && contains_text(shadowBody, "break;"), "Shadow Affinity loop must break with an orange warning if Shadow Affinity does not decrease");

 string prBody = smmTestStripLineComments(smmTestExtractFunctionBody(prSrc, "boolean runPRSeasChoice("));
 check(prBody != "", "runPRSeasChoice() should be readable from scripts/pr.ash");
 int firstPrGuard = index_of(prBody, "smmPRShopPurchaseMadeProgress(");
 int secondPrGuard = firstPrGuard >= 0 ? index_of(prBody, "smmPRShopPurchaseMadeProgress(", firstPrGuard + 1) : -1;
 check(firstPrGuard >= 0 && secondPrGuard > firstPrGuard, "runPRSeasChoice() must guard both PirateRealm shop loops with smmPRShopPurchaseMadeProgress()");
 check(contains_text(prBody, "\"orange\"") && contains_text(prBody, "break;"), "runPRSeasChoice() must break with an orange warning when gold does not decrease");
}

void testDailyMetricsRowWiring() {
 smmDTestMode = true;
 clear(smmDTestProps);
 clear(smmDJournal);
 clear(smmDTasks);
 clear(smmDTaskIndex);
 string epoch = "20261218:1:42";
 smmDailyMetricsFileOverride = "smm-daily-metrics-wiring-test.txt";
 buffer empty;
 buffer_to_file(empty, smmDailyMetricsFile());
 buffer_to_file(empty, smmDailyMetricsBackupFile());

 // Seed representative critical and non-critical tasks to verify quarantinedTasks vs failedTasks.
 SmmDTask critTask; critTask.id = "garbo"; smmDTasks[0] = critTask;
 SmmDTask nonCritTask; nonCritTask.id = "fishing"; smmDTasks[1] = nonCritTask;
 SmmDTask errTask; errTask.id = "diet"; smmDTasks[2] = errTask;
 smmDTestProps["_smm.daily.failed.garbo"] = epoch;
 smmDTestProps["_smm.daily.failed.fishing"] = epoch;
 smmDTestProps["_smm.daily.error.diet"] = "stall";

 // 1. Stale garboResults* prefs must be ignored when garbo only failed, was interrupted (END done=false),
 //    or garbo.final exited as a 0-turn no-op END without garbo actually completing today.
 smmDTestProps["garboResultsTurns"] = "200";
 smmDTestProps["garboResultsMeat"] = "1000000";
 smmDTestProps["_smm.spend.startMeat"] = "500000";
 smmDTestProps["_smm.spend.spent"] = "100000";
 smmDTestProps["_smm.spend.garbo"] = "25000";
 smmDTestProps["_smm.spend.operating"] = "12000";
 smmDTestProps["_smm.diet.bought"] = "30000";
 smmDTestProps["_smm.diet.spent"] = "45000";
 smmDTestProps["_smm.daily.museumTurnsUsed"] = "15";
 smmDTestProps["_smm.completion.turnsUsed"] = "7";
 smmDTestProps["_smm.completion.newMonsters"] = "2";
 smmDTestProps["_swordOfSWordsKills"] = "40";
 smmDTestProps["_saberForceUses"] = "5";
 smmDTestProps["_spikolodonSpikeUses"] = "3";
 smmDTestProps["_cinchUsed"] = "120";
 smmDTestProps["_freePillKeeperUsed"] = "true";
 smmDTestProps["_alliedRadioDropsUsed"] = "2";
 smmDTestProps["_claraBellUsed"] = "true";
 smmDTestProps["smm.forcedNC.shadowValue"] = "12345";
 smmDTestProps["heartstoneLetters"] = "BG";
 smmDTestProps["leprecondoDiscovered"] = "1, 4, 9";
 smmDTestProps["smm.museum.placePrice"] = "250000";

 // Uncaught abort of forced.nc followed by another task BEGIN closes forced.nc at the intervening BEGIN
 // instead of attributing intervening turns to a later retry.
 SmmDLine l0; l0.epoch = epoch; l0.task = "forced.nc"; l0.event = "BEGIN"; l0.turns = 100;
 SmmDLine lMid1; lMid1.epoch = epoch; lMid1.task = "fishing"; lMid1.event = "BEGIN"; lMid1.turns = 102;
 SmmDLine lMid2; lMid2.epoch = epoch; lMid2.task = "fishing"; lMid2.event = "END"; lMid2.turns = 105;
 SmmDLine l1; l1.epoch = epoch; l1.task = "forced.nc"; l1.event = "BEGIN"; l1.turns = 105;
 SmmDLine l2; l2.epoch = epoch; l2.task = "forced.nc"; l2.event = "FAIL"; l2.turns = 109;
 // Interrupted garbo END (done=false) + Halloween garbo.final spending 15 block turns without running garbo
 // must NOT count block turns as turnsGarbo and must NOT unlock stale garboResults*.
 SmmDLine gf1; gf1.epoch = epoch; gf1.task = "garbo"; gf1.event = "BEGIN"; gf1.turns = 109;
 SmmDLine gf2; gf2.epoch = epoch; gf2.task = "garbo"; gf2.event = "END"; gf2.turns = 112;
 gf2.note = smmDCheckpointNote("interrupted; closed by the next run", 1, false, false, 15, "interrupted; outcome unconfirmed");
 SmmDLine gf3; gf3.epoch = epoch; gf3.task = "garbo.final"; gf3.event = "BEGIN"; gf3.turns = 112;
 SmmDLine gf4; gf4.epoch = epoch; gf4.task = "garbo.final"; gf4.event = "END"; gf4.turns = 127;
 gf4.note = smmDCheckpointNote("Halloween blocks only", 1, true, false, 15, "");
 // Overdrunk turns across both goodnight.adv.* (with uncaught abort) and halloween.leftover.
 SmmDLine od1; od1.epoch = epoch; od1.task = "goodnight.adv.fax"; od1.event = "BEGIN"; od1.turns = 127;
 SmmDLine od2; od2.epoch = epoch; od2.task = "goodnight.adv.locket"; od2.event = "BEGIN"; od2.turns = 130;
 SmmDLine od3; od3.epoch = epoch; od3.task = "goodnight.adv.locket"; od3.event = "END"; od3.turns = 134;
 SmmDLine od4; od4.epoch = epoch; od4.task = "halloween.leftover"; od4.event = "BEGIN"; od4.turns = 134;
 SmmDLine od5; od5.epoch = epoch; od5.task = "halloween.leftover"; od5.event = "END"; od5.turns = 139;
 smmDJournal[1] = l0;
 smmDJournal[2] = lMid1;
 smmDJournal[3] = lMid2;
 smmDJournal[4] = l1;
 smmDJournal[5] = l2;
 smmDJournal[6] = gf1;
 smmDJournal[7] = gf2;
 smmDJournal[8] = gf3;
 smmDJournal[9] = gf4;
 smmDJournal[10] = od1;
 smmDJournal[11] = od2;
 smmDJournal[12] = od3;
 smmDJournal[13] = od4;
 smmDJournal[14] = od5;

 string barfLog = "[101] Barf Mountain\nEncounter: garbage tourist\nYou gain 5,000 Meat\n";
 SmmDailyMetricsRow staleRow = smmDTBuildMetricsRow(epoch, "INCOMPLETE", 700000, -1, 80000, -1, -1, barfLog, 140);
 check(staleRow.turnsGarbo == 3 && staleRow.garboTotalMeatPerTurn == 0.0,
  "interrupted garbo END + Halloween garbo.final blocks retains only garbo turns (3) and ignores stale garboResults* prefs");
 check(staleRow.turnsForcedNC == 6, "uncaught abort closed by intervening task BEGIN does not count intervening turns (2 + 4 = 6)");
 check(staleRow.turnsOverdrunk == 12, "turnsOverdrunk sums goodnight.adv.* (3 + 4) and halloween.leftover (5) without double-counting");
 check(staleRow.turnsTotal == 40 && staleRow.turnsMuseum == 15 && staleRow.turnsCompletion == 7,
  "turnsTotal, turnsMuseum, and turnsCompletion match journal and daily prefs");
 check(staleRow.netMeat == 300000 && staleRow.dietBought == 30000 && staleRow.dietNonMall == 15000
  && staleRow.garboSpend == 25000 && staleRow.nonGarboOperating == 12000 && staleRow.allowanceRemaining == 80000,
  "cash and D4 spend columns match opening/collection/diet/garbo/operating/allowance prefs");
 check(staleRow.shopReceipts == -1 && staleRow.museumDeltaCopies == -1 && staleRow.museumVerifiedRanks == -1,
  "unavailable shop/museum observations record -1 rather than fabricated zeros");
 check(staleRow.forcedNCUsed == 4 && staleRow.swordKills == 40 && staleRow.saberUses == 5
  && staleRow.riftYieldEst == 12345 && staleRow.locketNew == 2
  && staleRow.heartstoneLetters == 2 && staleRow.leprecondoPieces == 3 && staleRow.cStarPlacePrice == 250000,
  "unrelated Cinch/PillKeeper/AlliedRadio prefs do not inflate forcedNCUsed and calibration signals match prefs");
 check(staleRow.quarantinedTasks == "fishing" && staleRow.failedTasks == "garbo,fishing,diet",
  "quarantinedTasks includes only failed non-critical tasks while failedTasks includes critical failures and active errors");
 check(staleRow.barfTurns == 1 && staleRow.barfRawMeatPerTurn == 5000.0, "Barf sample is extracted from session log");

 // 2. Confirmed Fiesta Exit + Pill Keeper 1395/3 + Allied Radio sniper support (1561/1563) + completed garbo.
 smmDTestProps["_garboCompleted"] = "20261218";
 string ncLog = barfLog
  + "cast 1 Cincho: Fiesta Exit\n"
  + "Took choice 1395/3: Sneakisol\n"
  + "Took choice 1395/5: Semirare\n"
  + "choice.php?pwd&whichchoice=1561&option=1&request=sniper+support\n"
  + "choice.php?pwd&whichchoice=1563&option=1&request=sniper%20support\n"
  + "choice.php?pwd&whichchoice=1561&option=1&request=materiel+intel\n";
 SmmDailyMetricsRow activeRow = smmDTBuildMetricsRow(epoch, "COMPLETE", 900000, 50000, 80000, 14, 3, ncLog, 310);
 check(activeRow.turnsGarbo == 200 && activeRow.garboTotalMeatPerTurn == 5000.0,
  "garboResultsTurns/Meat are used when _garboCompleted confirms garbo finished today");
 check(activeRow.forcedNCUsed == 8,
  "confirmed Fiesta Exit + Sneakisol (1395/3) + Allied Radio sniper support (1561/1563) add to forcedNCUsed while unrelated choices are ignored (4 + 4 = 8)");

 // 3. Closing shop observation failure (available=true, complete=false) must be rejected as unavailable.
 string [int] openSales;
 openSales[0] = "12/18/26 01:00:00 buyer bought 1 (Mr. Accessory) for 1000 Meat.";
 string [int] emptySales;
 SmmIncomeShopBook openBook = smmIncomeShopBookFrom(openSales, true);
 SmmIncomeShopBook failedCloseBook = smmIncomeShopBookFrom(emptySales, false);
 SmmIncomeShopDelta failedCloseDelta = smmIncomeShopDiff(openBook, failedCloseBook);
 check(failedCloseDelta.available && !failedCloseDelta.complete && !smmIncomeShopDeltaUsable(failedCloseDelta),
  "unavailable closing shop observation is rejected by smmIncomeShopDeltaUsable so prior verified receipts are preserved");

 check(smmDailyMetricsUpsert(activeRow), "built metrics row upserts cleanly into ledger");
 // 4. Subsequent report with unavailable shop/museum observations preserves prior verified values;
 //    separate rank availability preserves museumVerifiedRanks when Display Case copies are available
 //    but Museum rank fetches failed.
 check(smmDTMuseumRankObservationAvailable(0, 20, 0), "0 gained items counts as available Museum rank observation");
 check(smmDTMuseumRankObservationAvailable(3, 20, 0), "successful Museum fetches count as available rank observation");
 check(!smmDTMuseumRankObservationAvailable(3, 20, 1), "failed Museum fetch marks rank observation unavailable");
 check(!smmDTMuseumRankObservationAvailable(3, 0, 0), "disabled Museum verify lookups mark rank observation unavailable");
 SmmDailyMetricsRow repeatRow = smmDTBuildMetricsRow(epoch, "COMPLETE", 900000, -1, 80000, 16, -1, ncLog, 310);
 check(repeatRow.shopReceipts == 50000 && repeatRow.museumDeltaCopies == 16 && repeatRow.museumVerifiedRanks == 3,
  "unavailable rank observation preserves previously verified museumVerifiedRanks even when case copies update");

 // 5. Unset Rift valuation prefs fall back to the planner's effective default (forcedNcRiftValue).
 smmDTestProps["smm.forcedNC.riftValue"] = "";
 smmDTestProps["smm.forcedNC.shadowValue"] = "";
 check(smmDTMetricsRiftYieldEst() == round(forcedNcRiftValue()) && smmDTMetricsRiftYieldEst() > 0,
  "unset Rift valuation prefs record the planner's effective default valuation");

 // 6. garbo.final worker segment after Halloween blocks counts only the worker turns, not the block turns.
 SmmDLine gf5; gf5.epoch = epoch; gf5.task = "garbo.final"; gf5.event = "BEGIN"; gf5.turns = 140;
 SmmDLine gf6; gf6.epoch = epoch; gf6.task = "garbo.final"; gf6.event = "NOTE"; gf6.turns = 150;
 gf6.note = "garbo -5 nodiet; fenced ";
 SmmDLine gf7; gf7.epoch = epoch; gf7.task = "garbo.final"; gf7.event = "END"; gf7.turns = 154;
 smmDJournal[15] = gf5;
 smmDJournal[16] = gf6;
 smmDJournal[17] = gf7;
 check(smmDTMetricsGarboFinalWorkerTurns(epoch) == 4,
  "garbo.final counts only worker turns after its pre-command NOTE marker, excluding Halloween block turns");
 SmmDailyMetricsRow [string] loaded = smmDailyMetricsLoad();
 check((loaded contains epoch) && loaded[epoch].runResult == "COMPLETE" && loaded[epoch].turnsGarbo == 200,
  "upserted metrics row loads back with expected values");
 buffer_to_file(empty, smmDailyMetricsFile());
 buffer_to_file(empty, smmDailyMetricsBackupFile());
 smmDailyMetricsFileOverride = "";
 clear(smmDTasks);
 clear(smmDTaskIndex);
 clear(smmDJournal);
 clear(smmDTestProps);
 smmDTestMode = false;
}

void main() {
 testCombatPolicy(); testReceipts(); testPrices(); testMarginalLiquidity(); testCompletion(); testCollectionBudget(); testResourceOutcomes(); testBurnLoopGuards(); testDailyMetricsRowWiring();
 if (failures == 0) print("PASS smmDailyReviewTest: " + checks + " checks");
 else print("FAILED smmDailyReviewTest: " + failures + " of " + checks + " checks", "red");
}
