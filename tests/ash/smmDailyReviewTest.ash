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
 // 2026-12-29 (#783): restore HP only before stat-scaling fights, sized to
 // expected combat damage and bounded abort floors rather than % of max HP.
 check(smmDailyMonsterScalesFrom("Scale: 0 Cap: 10000 Floor: 10"), "Scale: attribute marks a stat-scaling monster");
 check(smmDailyMonsterScalesFrom("NOWISH Scale: [20+100*equipped(PARTY HARD T-shirt)] Cap: 20000"), "expression Scale: marks a stat-scaling monster");
 check(smmDailyMonsterScalesFrom("BOSS NOCOPY Atk: [MOX+min(13,3+A)] Def: [MUS+min(13,3+A)]"), "Atk expression referencing MOX marks a stat-scaling monster");
 check(!smmDailyMonsterScalesFrom("Atk: 100 Def: 100 HP: 100 Init: -10000"), "fixed-stat monster is not stat-scaling");
 check(!smmDailyMonsterScalesFrom("Atk: [100+5*pref(_shadowRiftCombats)] Def: [100+5*pref(_shadowRiftCombats)]"), "turn-counter expression without player stats is not stat-scaling");
 check(smmDailyMonsterScales($monster[jock]) && smmDailyMonsterScales($monster[sausage goblin]) && smmDailyMonsterScales($monster[God Lobster]) && smmDailyMonsterScales($monster[LOV Enforcer]), "known scaling monsters are detected from KoLmafia data");
 check(!smmDailyMonsterScales($monster[angry tourist]) && !smmDailyMonsterScales($monster[dairy ooze]) && !smmDailyMonsterScales($monster[giant sandworm]) && !smmDailyMonsterScales($monster[shadow scythe]), "fixed-stat and non-stat-scaling monsters are excluded");
 check(smmDZoneHasScalingMonster($location[The Neverending Party]) && smmDZoneHasScalingMonster($location[The Tunnel of L.O.V.E.]) && smmDZoneHasScalingMonster($location[Cyberzone 1]), "zones with stat-scaling monsters are detected");
 check(!smmDZoneHasScalingMonster($location[Barf Mountain]) && !smmDZoneHasScalingMonster($location[The Daily Dungeon]) && !smmDZoneHasScalingMonster($location[The Copperhead Club]), "non-scaling zones need no automatic HP restoration");
 check(smmDailyCombatHpTarget(100000, 25, 1, 5, 0, false, 200) == 251, "a harmless non-scaling fight holds the capped CCS abort floor plus a 50-HP hit cushion (251 HP), never 25% of 100,000");
 check(smmDailyCombatHpTarget(100000, 25, 1, 5, 0, false, 0) == 55, "a harmless non-scaling consult-only fight holds its consult floor plus a 50-HP cushion (55 HP)");
 check(smmDailyCombatHpTarget(100000, 25, 150, 5, 0, false, 200) == 631, "a moderate non-scaling fight keeps its consult floor plus two hits so round 1 never aborts");
 check(smmDailyCombatHpTarget(100000, 25, 500, 5, 0, false, 200) == 3601, "a heavy-hitting non-scaling monster (>200 dmg/round) budgets full rounds above its consult abort line");
 check(smmDailyCombatHpTarget(100000, 66, -1, 5, 0, false, 200) == 201, "an unknown or 0-damage non-scaling fight never asks for 60%-66% of max HP");
 check(smmDailyCombatHpTarget(100000, 25, 1, 5, 300, false, 200) == 551, "non-scaling Slime Tube still budgets explicit opening environmental damage above its abort floor");
 check(smmDailyCombatHpTarget(60000, 10, 600, 5, 0, true, 0) == 4321, "a stat-scaling fight budgets its damage-bounded consult floor plus five worst hits, not 10% of 60,000");
 check(smmDailyCombatHpTarget(100000, 25, 1, 5, 0, true, 0) == 10, "a capped stat-scaling monster dealing 1 damage needs negligible HP with consult-only floor");
 check(smmDailyCombatHpTarget(100000, 25, 10, 5, 0, true, kSmmDailyCcsHpAbortCap) == 251, "with unrestricted CCS cap, a low-damage scaling fight still clears the class-wide 200-HP abort cap");
 check(smmDailyCombatHpTarget(100000, 25, -1, 5, 0, true, 0) == 1441, "a stat-scaling fight with unknown damage budgets a bounded 200/round margin instead of 60% of 100,000");
 location rift = $location[Shadow Rift (The 8-Bit Realm)];
 smmDRedirectMonsters[$monster[shadow scythe]] = true;
 check(smmDScythePossible(rift) && !smmDScythePossible($location[The Daily Dungeon]), "bounded scythe floor is scoped to the possible scythe encounter");
 check(smmDScytheHpFloor(190000) == kSmmDScytheHpFloor && smmDScytheHpFloor(400) == 400 && smmDScytheHpFloor(0) == 0, "shadow scythe uses a bounded round-0 floor (1,000 HP) instead of 190,000 max HP");
 foreach boss in $monsters[shadow cauldron, shadow matrix, shadow orrery, shadow scythe, shadow spire, shadow tongue] {
  clear(smmDRedirectMonsters);
  smmDRedirectMonsters[boss] = true;
  check(!smmDailyMonsterScales(boss), "Shadow Rift boss " + boss + " is not stat-scaling");
  int pct = smmDailyCcsHpAbortPercent("unrestricted", boss.to_string(), $class[turtle tamer]);
  int target190k = smmDFightHpTargetFrom(rift, 190000, "unrestricted", pct, 1, 5, 0, smmDZoneHasScalingMonster(rift), false, 1, 0, 0, -1);
  int expected190k = boss == $monster[shadow scythe] ? kSmmDScytheHpFloor : 251;
  check(target190k == expected190k, "Shadow Rift boss " + boss + " (" + pct + "% CCS line) targets " + expected190k + " HP on 190k max HP, never 95k-190k");
 }
 smmDRedirectMonsters[$monster[shadow scythe]] = true;
 check(smmDFightHpTargetFrom(rift, 190000, "unrestricted", 50, 1, 5, 0, false, true, 1, 0, 0, -1) == kSmmDScytheHpFloor, "a due shadow scythe keeps its bounded floor even on the noncombat-visit branch");
 check(smmDFightHpTargetFrom(rift, 190000, "unrestricted", 50, 500, 5, 0, false, false, 1, 0, 0, -1) == 3601, "a due shadow scythe with heavy expected damage still budgets full rounds above the 1,000-HP floor");
 check(smmDFightHpTarget(rift, 0) <= my_maxhp(), "smmDFightHpTarget wrapper executes cleanly with a due shadow scythe redirect");
 clear(smmDRedirectMonsters);
 check(smmDFightHpTargetFrom(rift, 190000, "default", 66, 1, 5, 0, false, false, 0, 0, 0, -1) == 125451, "an external CCS keeps its uncapped percentage abort line in Shadow Rift");
 check(smmDZoneAbortCapFrom("Unrestricted.ccs", 0, -1) == kSmmDailyCcsHpAbortCap && smmDZoneAbortCapFrom("default", 0, -1) == -1, "abort cap matches unrestricted with or without .ccs and keeps external CCS uncapped");
 check(smmDFightHpTargetFrom(rift, 200, "unrestricted", 66, 1, 5, 0, false, false, 0, 0, 0, -1) == 183, "low-HP character still honors shadow spire's 66% line under the 200-HP cap");
 check(smmDZoneAbortCap($location[Cyberzone 1], 50, kSmmDailyCcsHpAbortCap) == kSmmDailyCcsHpAbortCap && smmDZoneAbortCap($location[Cyberzone 1], 50) == -1, "custom macro abort caps must be passed explicitly; omitted caps stay uncapped");
 check(smmDailyCombatHpTarget(100000, 25, 200, 5, 0, true, 0) == 1441, "a stat-scaling fight taking 200/round needs ~1,441 HP, not 26,001");
 check(smmDailyCombatHpTarget(100000, 50, 10, 5, 0, true, 200) == 251, "CyberRealm with capped abort floor needs ~251 HP, not 50,051 or 70,000");
 check(smmDailyCombatHpTarget(100000, 25, 8 + 9 + 10, 5, 0, true, 200) == 336, "the LOV choice chain budgets its capped abort line plus all three scaling fights");
 check(smmDailyCombatHpTarget(200, 25, 80, 5, 0, true, 0) == 200, "a low-maxHP scaling fight is capped at maximum HP");
 check(smmDailyCombatHpTarget(1, 100, -1, 5, 0, true, 200) == 1, "a 1-HP character target is capped at 1");
 check(smmDailyCombatHpTarget(1000, 25, 0, 5, 0, true, 200) == 201, "a scaling fight with a 200-HP CCS cap stays above that cap");
 check(smmDailyCombatHpTarget(1000, 25, 10, 0, 0, true, 200) == 211, "zero rounds still plans for one hit");
 check(smmDailyCombatHpTarget(1000, 25, 10, 5, 300, true, 200) == 551, "slime opening damage adds to the capped floor and expected hits");
 check(smmDailyCombatHpTarget(60000, 50, 100, 5, 0, true, -1) == 30501, "an external CCS with abortCap < 0 still preserves its uncapped abort line on scaling fights");
 check(smmDailyConsultHpAbortFloor(100000, 20, 2) == 4 && smmDailyConsultHpAbortFloor(100000, 20, 220) == 440 && smmDailyConsultHpAbortFloor(200, 20, 150) == 40, "consult HP abort floor scales with expected hit on large HP pools and keeps class % on small ones");
 check(smmDailyMonsterExpectedDamage($monster[drippy bat], 1, 10000) == 3000 && smmDailyMonsterExpectedDamage($monster[drippy tree], 1, 10000) == 3000 && smmDailyMonsterExpectedDamage($monster[drippy reveler], 1, 10000) == 3000, "Drip percentage-damage overrides are shared between consult and pre-fight preparation");
 check(smmDailyMonsterExpectedDamage($monster[amorphous blob], 100, 10000) == 2600 && smmDailyMonsterExpectedDamage($monster[angry tourist], 1, 10000) == 1, "amorphous blob adds 25% max HP while ordinary monsters keep their base damage");
 check(smmDailyCombatHpTarget(10000, 20, smmDailyMonsterExpectedDamage($monster[drippy bat], 1, 10000), 5, 0, false, 200) == 10000, "Drip preparation budgets full rounds for its 30% max-HP hits (capped at max HP)");
 check(smmDailyHealthyHpFloor(100) == 33 && smmDailyHealthyHpFloor(1000) == 333 && smmDailyHealthyHpFloor(100000) == 1000, "routine healthy-HP gate caps at 1,000 HP on huge aftercore outfits");
 check(smmDailyHpHealthy(2000, 100000) && !smmDailyHpHealthy(999, 100000) && !smmDailyHpHealthy(30, 100) && smmDailyHpHealthy(33, 100), "healthy-HP check accepts 2,000/100,000 while keeping low-HP thresholds");
 check(!smmDZoneCanRoll($location[The Slime Tube], $monster[Mother Slime], 0), "routine Slime Tube entries exclude unsummoned Mother Slime");
 check(smmDZoneDamagePerRound($location[The Ley Nexus]) >= 0, "the Ley Nexus includes its zero-rate choice boss");
 check(smmDZoneDamagePerRound($location[The Daily Dungeon]) >= 0, "the Daily Dungeon uses its listed monsters despite its variable combat rate");
 check(smmDFightHpTarget($location[Sailing the PirateRealm Seas], 0) == 0, "a sea voyage has no combat HP requirement");
 smmDRedirectMonsters[$monster[sausage goblin]] = true;
 check(smmDZoneHasScalingMonster($location[The Daily Dungeon]), "a scaling redirected wanderer marks a non-scaling zone as scaling");
 check(!smmDNoCombatEntry($location[Sailing the PirateRealm Seas]), "a named redirected opponent supersedes the zone-only noncombat estimate");
 clear(smmDRedirectMonsters);
 check(smmDNoCombatEntry($location[Sailing the PirateRealm Seas]), "clearing the redirect restores the no-combat entry");
 // 2026-12-16 science stop: the waiter disguise's Copperhead Club visit
 check(smmDailyNoncombatVisitHpTarget(99257, 25, 0, -1, 5, 0) == 2, "a marked noncombat visit without a scaling redirect needs only 2 HP (consult floor + 1)");
 check(smmDailyNoncombatVisitHpTarget(99257, 25, 1, 1, 5, 0, false, 200) == 251, "a harmless non-scaling redirect on a marked visit holds the capped CCS abort floor plus a 50-HP cushion");
 check(smmDailyNoncombatVisitHpTarget(99257, 25, 1, 600, 5, 0, false, 200) == 4321, "a heavy-hitting non-scaling redirect (>200 dmg/round) budgets full rounds above its consult abort line");
 check(smmDailyNoncombatVisitHpTarget(99257, 25, 1, 200, 5, 0, true, 0) == 1441, "a scaling redirect on a marked visit budgets its bounded damage");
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
 check(smmDailyCollectionEligibleForTier(true, true, true, 10, "full"), "#796 below top 1 retains paid grind Museum exemption");
 check(!smmDailyCollectionEligibleForTier(true, true, true, 10, "relax"), "#796 reaching top 1 relaxes paid grind Museum exemption even while buffer gap remains");
 check(!smmDailyCollectionEligibleForTier(true, true, true, 10, "remove"), "#796 reaching top 1 + 50% removes paid grind Museum exemption");
 check(smmDLDripRankGapForTier(true, true, true, 5, "full") && !smmDLDripRankGapForTier(true, true, true, 5, "relax")
  && !smmDLDripRankGapForTier(true, true, true, 5, "remove") && smmDLDripRankGapForTier(true, false, false, 0, "full"),
  "#796 Drip rank gap stops once Display Case reaches top 1 while cold cache still fails safe");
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

// Letters and digits of an item name, so that an entity, the character it
// stands for and a quotation mark all compare alike.
string smmTestItemNameKey(string name) {
 string plain = replace_all(create_matcher("&[a-z]+;", name.to_lower_case()), "");
 return replace_all(create_matcher("[^a-z0-9]", plain), "");
}

// True when the name written after a row's [id] is that item's name. KoLmafia
// reads the id alone, so a wrong id loads as another item without complaint.
// A name KoLmafia qualifies ("Asdon Martin keyfob (on ring)") may be written bare.
boolean smmTestMapNameMatches(string written, item it) {
 string want = smmTestItemNameKey(it.name);
 string have = smmTestItemNameKey(written);
 if (have == "" || have == want) return have != "";
 int qualifier = index_of(it.name, " (");
 return qualifier > 0 && have == smmTestItemNameKey(substring(it.name, 0, qualifier));
}

// A map file's rows as file_to_map reads them (#443): each data row has the
// field count its reader declares, an [id] key whose id and name agree,
// whole-number values, no stray whitespace and no repeated key. "" when the
// text is sound.
string smmTestMapProblems(string label, string text, int fields) {
 buffer problems;
 boolean [string] seen;
 int rows = 0;
 string normalized = replace_string(replace_string(text, "\r\n", "\n"), "\r", "\n");
 foreach idx, line in split_string(normalized, "\n") {
  if (line == "" || line.starts_with("#")) continue;
  rows += 1;
  string where = label + ":" + (idx + 1) + " ";
  if (create_matcher("[ \t]$", line).find()) { append(problems, where + "ends in whitespace; "); continue; }
  string [int] cols = split_string(line, "\t");
  if (count(cols) != fields) { append(problems, where + "has " + count(cols) + " fields, not " + fields + "; "); continue; }
  boolean padded = false;
  foreach i, col in cols if (create_matcher("^\\s|\\s$", col).find()) padded = true;
  if (padded) { append(problems, where + "has a field that starts or ends with a space; "); continue; }
  matcher key = create_matcher("^\\[(\\d+)\\](.*)$", cols[0]);
  if (!key.find() || key.group(1).to_int().to_item() == $item[none]) { append(problems, where + "does not name an item; "); continue; }
  item keyed = key.group(1).to_int().to_item();
  if (!smmTestMapNameMatches(key.group(2), keyed)) append(problems, where + "is named " + key.group(2) + " but item " + key.group(1) + " is " + keyed.name + "; ");
  if (seen contains key.group(1)) append(problems, where + "repeats item " + key.group(1) + "; ");
  seen[key.group(1)] = true;
  for i from 1 to fields - 1
   if (!create_matcher("^\\d+$", cols[i]).find()) append(problems, where + "field " + (i + 1) + " is not a whole number; ");
 }
 if (rows == 0) append(problems, label + " has no rows; ");
 return problems.to_string();
}

void testUnrestrictedMapFiles() {
 string sound = "#item\tprice\tquantity\n[2328]drum machine\t3400\t10\n\n# a comment\n[9728]Swedish massage fish\t20\t500\n";
 check(smmTestMapProblems("fixture", sound, 3) == "", "a sound three-field map has no problems");
 check(smmTestMapProblems("fixture", replace_string(sound, "\n", "\r"), 3) == "", "old Mac line endings read the same");
 check(contains_text(smmTestMapProblems("fixture", "[9728]Swedish massage fish\t20 500\n", 3), "fixture:1 has 2 fields"), "a space for the second tab is caught");
 check(contains_text(smmTestMapProblems("fixture", "[4622]Game Grid ticket\t500\t100\t#note\n", 3), "has 4 fields"), "a fourth field is caught");
 check(contains_text(smmTestMapProblems("fixture", "[9268]sugar raygun  2\n", 2), "has 1 fields"), "a row with no tab is caught");
 check(contains_text(smmTestMapProblems("fixture", "[2678]spectre scepter\t\t1\n", 2), "has 3 fields"), "a doubled tab is caught");
 check(contains_text(smmTestMapProblems("fixture", "[2328]drum machine\t0\n[2328]drum machine\t0\n", 2), "fixture:2 repeats item 2328"), "a repeated item is caught");
 check(contains_text(smmTestMapProblems("fixture", "[2328]drum machine\tmany\n", 2), "not a whole number"), "a value that is not a number is caught");
 check(contains_text(smmTestMapProblems("fixture", "drum machine\t1\n", 2), "does not name an item"), "a key without an item id is caught");
 check(contains_text(smmTestMapProblems("fixture", "[2328]drum machine\t1\t\n", 2), "ends in whitespace"), "a trailing tab is caught");
 check(contains_text(smmTestMapProblems("fixture", "# only a comment\n", 2), "has no rows"), "an empty map is caught");
 check(contains_text(smmTestMapProblems("fixture", "[968]tiny plastic hermit\t2000\t10\n", 3), "is named tiny plastic hermit but item 968 is tiny plastic accordion thief"), "a name under another item's id is caught");
 check(contains_text(smmTestMapProblems("fixture", "[9296]stench jelly\t500\t100\n", 3), "but item 9296 is"), "an id one off from its name is caught");
 check(contains_text(smmTestMapProblems("fixture", "[2328]\t1\n", 2), "is named"), "a key with no name is caught");
 check(contains_text(smmTestMapProblems("fixture", "[588]soft green echo eyedrop antidote \t0\n", 2), "starts or ends with a space"), "a space before a tab is caught");
 check(smmTestMapProblems("fixture", "[9508]Asdon Martin keyfob\t1\n[9919]SongBoom BoomBox\t1\n", 2) == "", "a qualified name may be written bare, and a trademark sign is not part of the comparison");
 check(smmTestMapNameMatches("\"DRINK ME\" potion", to_item(4508)) && !smmTestMapNameMatches("Asdon Martin", to_item(9508)), "quotation marks compare with their entity; a shortened name does not match");
 // item, worth, keep (smmSpendPositiveReturn and buyMallSpecials); item, amount for the other two
 string buyProblems = smmTestMapProblems("data/unrestricted_buy_map.txt", file_to_buffer("data/unrestricted_buy_map.txt").to_string(), 3);
 check(buyProblems == "", "data/unrestricted_buy_map.txt rows: " + buyProblems);
 string pullProblems = smmTestMapProblems("data/unrestricted_pull_map.txt", file_to_buffer("data/unrestricted_pull_map.txt").to_string(), 2);
 check(pullProblems == "", "data/unrestricted_pull_map.txt rows: " + pullProblems);
 string useProblems = smmTestMapProblems("data/unrestricted_use_map.txt", file_to_buffer("data/unrestricted_use_map.txt").to_string(), 2);
 check(useProblems == "", "data/unrestricted_use_map.txt rows: " + useProblems);
 int [item, int] buyMap;
 check(file_to_map("unrestricted_buy_map.txt", buyMap), "the buy map loads");
 check(buyMap[$item[Swedish massage fish], 20] == 500, "Swedish massage fish loads with its worth of 20 and its keep count of 500");
 check(buyMap[$item[Game Grid ticket], 500] == 100, "Game Grid ticket loads without its trailing note");
 check(buyMap[$item[stench jelly], 500] == 100 && !(buyMap contains $item[space planula]), "the stench jelly row loads as stench jelly");
 int figurines = 0;
 foreach it in $items[tiny plastic accordion thief, tiny plastic bitchin' meatcar, tiny plastic disco bandit, tiny plastic hermit, tiny plastic pastamancer, tiny plastic sauceror, tiny plastic seal clubber, tiny plastic turtle tamer]
  if (buyMap[it, 2000] == 10) figurines += 1;
 check(figurines == 8, "each of the eight tiny plastic figurine rows loads as its own item");
 int [item] pullMap;
 check(file_to_map("unrestricted_pull_map.txt", pullMap), "the pull map loads");
 check(pullMap[$item[sugar raygun]] == 2 && pullMap[$item[spectre scepter]] == 1 && pullMap[$item[Zombo's empty eye]] == 1 && pullMap[to_item(9919)] == 1,
  "the repaired pull rows load with their amounts");
}

// Regressions for the 2026-12-23 review of smmUnrestricted (#440 to #442).
void testUnrestrictedGuards() {
 string unrSrc = file_to_buffer("scripts/smmUnrestricted.ash").to_string();

 // #440: a zap destroys the figurine, so reserved copies are never the pick
 item [] figurines = { $item[tiny plastic turtle tamer], $item[tiny plastic seal clubber], $item[tiny plastic disco bandit] };
 int [item] held;
 int [item] spare;
 held[$item[tiny plastic turtle tamer]] = 5; spare[$item[tiny plastic turtle tamer]] = 1;
 held[$item[tiny plastic seal clubber]] = 9; spare[$item[tiny plastic seal clubber]] = 0;
 held[$item[tiny plastic disco bandit]] = 2; spare[$item[tiny plastic disco bandit]] = 2;
 check(smmZapChoice(figurines, held, spare) == $item[tiny plastic turtle tamer], "the zap skips the most-held figurine when the Display Case needs every copy");
 spare[$item[tiny plastic seal clubber]] = 3;
 check(smmZapChoice(figurines, held, spare) == $item[tiny plastic seal clubber], "the zap takes the most-held figurine once it has a spare copy");
 held[$item[tiny plastic turtle tamer]] = 9;
 check(smmZapChoice(figurines, held, spare) == $item[tiny plastic turtle tamer], "the first listed figurine wins a tie");
 spare[$item[tiny plastic turtle tamer]] = 0; spare[$item[tiny plastic seal clubber]] = -2; spare[$item[tiny plastic disco bandit]] = 0;
 check(smmZapChoice(figurines, held, spare) == $item[none], "no figurine is picked while every copy is reserved");
 string zapBody = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, "item defaultZap(boolean zapMoreThanOncePerDay)"));
 int zapGuard = index_of(zapBody, "if (!smmMuseumMaySpend(zapItem, 1))");
 check(zapGuard >= 0 && zapGuard < index_of(zapBody, "cli_execute(\"zap \""), "defaultZap() must pass the Museum guard before it zaps");
 check(contains_text(zapBody, "smmZapChoice(") && contains_text(zapBody, "smmMuseumReservedCopies("), "defaultZap() must choose among copies outside the reserve");

 // #440: the free-kill burners start the drum machine fight by URL
 string readyBody = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, "boolean smmFightItemSpendReady(item source)"));
 check(contains_text(readyBody, "smmConsumptionReady(1, source, true)") && contains_text(readyBody, "item_amount(source) > 0"),
  "smmFightItemSpendReady() must make museumSafeUse's checks and leave a copy in inventory");
 foreach signature in $strings[void burnInstaKill(), void burnInstaKills()] {
  string body = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, signature));
  int ready = index_of(body, "if (!smmFightItemSpendReady($item[drum machine]))");
  int rawUse = index_of(body, "whichitem=2328");
  check(ready >= 0 && rawUse > ready, signature + " must pass the Museum guard before its raw drum machine request");
  check(!contains_text(body, "fullAcquire($item[drum machine])"), signature + " must not settle for a held drum machine");
 }
 check(count(split_string(unrSrc, "whichitem=2328")) == 3, "the two guarded burners hold the only raw drum machine requests");

 // #441: loops that stop when a pass changes nothing
 check(smmDaycareAccessible(true, false) && smmDaycareAccessible(false, true) && !smmDaycareAccessible(false, false), "the daycare is reachable with either pass and with neither is skipped");
 int recruits = 0;
 int recruitPasses = 0;
 while (recruits < 2) {
  recruitPasses += 1;
  int after = recruits; // the recruit is paid for and not counted
  if (!smmLoopMadeProgress(recruits, after, true)) break;
  recruits = after;
 }
 check(recruitPasses == 1, "an uncounted daycare recruit stops the loop after one pass");
 recruits = 0; recruitPasses = 0;
 while (recruits < 2) {
  recruitPasses += 1;
  int after = recruits + 1;
  if (!smmLoopMadeProgress(recruits, after, true)) break;
  recruits = after;
 }
 check(recruitPasses == 2 && recruits == 2, "counted daycare recruits run to the daily two");
 int combats = 4;
 int combatPasses = 0;
 while (combats > 0) {
  combatPasses += 1;
  int after = combatPasses <= 2 ? combats - 1 : combats; // the third carrier starts no fight
  if (!smmLoopMadeProgress(combats, after, false)) break;
  combats = after;
 }
 check(combatPasses == 3 && combats == 2, "a free-combat carrier that starts no fight stops the loop instead of being chosen again");
 foreach signature in $strings[void burnFreeDaycare(), void burnFreeCombats(), void grindSeals(item sealFigurine)] {
  string body = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, signature));
  check(body != "", signature + " should be readable from scripts/smmUnrestricted.ash");
  check(contains_text(body, "smmLoopMadeProgress(") && contains_text(body, "\"orange\"") && contains_text(body, "break;"), signature + " must break with an orange warning when a pass makes no progress");
 }
 string daycareBody = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, "void burnFreeDaycare()"));
 int daycareGate = index_of(daycareBody, "smmDaycareAccessible(");
 check(daycareGate >= 0 && daycareGate < index_of(daycareBody, "burnScavengeDaycare(") && daycareGate < index_of(daycareBody, "daycareRecruit("), "burnFreeDaycare() must check the daycare is open before any request");

 // #441: the Oasis loop keeps the caller's adventure reserve
 check(smmScarabPassAllowed(11, 10, 1, 5) && !smmScarabPassAllowed(10, 10, 1, 5), "an Oasis pass may spend down to the reserve and not into it");
 check(!smmScarabPassAllowed(11, 10, 2, 5) && smmScarabPassAllowed(12, 10, 2, 5), "a pass that renews Ultrahydrated first needs two adventures above the reserve");
 check(!smmScarabPassAllowed(200, 10, 1, 0) && !smmScarabPassAllowed(200, 10, 1, -1), "no pass starts once the pass budget is used");
 check(smmScarabPassAllowed(1, 0, 1, 3) && !smmScarabPassAllowed(0, 0, 1, 3) && !smmScarabPassAllowed(1, 0, 2, 3), "with no reserve a pass still needs the adventures it spends");
 check(smmScarabPassAllowed(11, 10, 0, 5) && !smmScarabPassAllowed(10, 10, 0, 5) && smmScarabPassAllowed(1, -5, 1, 1), "a pass counts as at least one adventure and a negative reserve as none");
 check(smmScarabMaxPasses(0) == 10 && smmScarabMaxPasses(5) == 20 && smmScarabMaxPasses(-3) == 10, "the Oasis pass budget follows the fights wanted");
 int oasisAdventures = 15;
 int oasisPasses = smmScarabMaxPasses(0);
 int oasisSpent = 0;
 while (true) { // count met, Ultrahydrated and two banishes still up: the old condition stays true
  if (!smmScarabPassAllowed(oasisAdventures, 10, 1, oasisPasses)) break;
  oasisPasses -= 1; oasisAdventures -= 1; oasisSpent += 1;
 }
 check(oasisAdventures == 10 && oasisSpent == 5, "a loop whose condition stays true stops at the 10-adventure reserve");
 int stalledPasses = smmScarabMaxPasses(4);
 int stalledRuns = 0;
 while (true) { // free fights against the wrong monster: no adventure spent, no target won
  if (!smmScarabPassAllowed(200, 10, 1, stalledPasses)) break;
  stalledPasses -= 1; stalledRuns += 1;
 }
 check(stalledRuns == 18, "passes that win no target fight end at the pass budget");
 string scarabBody = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, "void getScarabBeatles(int numberToGet, int maxPerTurnCost, boolean doYellowRay, boolean doBlur, int adventureReserve)"));
 int scarabEntry = index_of(scarabBody, "smmScarabPassAllowed(");
 int scarabLoop = index_of(scarabBody, "while (numberToGet > 0");
 check(scarabEntry >= 0 && scarabEntry < index_of(scarabBody, "getUltrahydrated()"), "getScarabBeatles() must check the reserve before it spends a turn on Ultrahydrated");
 check(scarabLoop > 0 && index_of(scarabBody, "smmScarabPassAllowed(", scarabLoop) > scarabLoop && contains_text(scarabBody, "passesLeft -= 1;"), "getScarabBeatles() must check the reserve and count the pass inside its loop");
 string grindScarabBody = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, "void grindScarabBeatles(int maxPerTurnCost, boolean doBlur, int banishesToSave)"));
 check(contains_text(grindScarabBody, "doBlur, kScarabAdventureReserve)") && kScarabAdventureReserve == 10, "grindScarabBeatles() must hand its 10-adventure reserve to getScarabBeatles()");

 // #442: a missed costume warns; the Far Future result is read from inventory
 string totBody = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, "void grindTotCostume(item costume)"));
 check(totBody != "" && !contains_text(totBody, "assert(available_amount(costume)"), "grindTotCostume() must not abort the day over a missed costume");
 check(contains_text(totBody, "if (available_amount(costume) <= 0)") && contains_text(totBody, "\"red\""), "grindTotCostume() must warn in red when the costume did not drop");
 check(smmItemArrived(0, 1) && smmItemArrived(4, 5), "one more copy in inventory is an arrival");
 check(!smmItemArrived(3, 3) && !smmItemArrived(3, 2) && !smmItemArrived(0, 0), "an unchanged or smaller inventory is not an arrival");
 string setupBody = smmTestStripLineComments(smmTestExtractFunctionBody(unrSrc, "void setupItems()"));
 check(setupBody != "" && !contains_text(setupBody, "my_session_items($item[Tea, Earl Grey, Hot])"), "setupItems() must not judge the Far Future tea by the net session tally");
 int teaBefore = index_of(setupBody, "int teaBefore = item_amount($item[Tea, Earl Grey, Hot]);");
 int teaCommand = index_of(setupBody, "cli_execute(\"FarFuture food\")");
 check(teaBefore >= 0 && teaCommand > teaBefore && index_of(setupBody, "smmItemArrived(teaBefore, item_amount($item[Tea, Earl Grey, Hot]))") > teaCommand, "setupItems() must compare the tea in inventory before and after the Far Future");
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
 // garbo's cash can be negative (20 Dec 2026: -75,095 over 11 turns): the ledger keeps the sign (#545)
 smmDTestProps["garboResultsMeat"] = "-150000";
 check(smmDTBuildMetricsRow(epoch, "COMPLETE", 900000, 50000, 80000, 14, 3, ncLog, 310).garboTotalMeatPerTurn == -750.0,
  "a garbo run that cost Meat is recorded as a loss, not as 0");
 smmDTestProps["garboResultsMeat"] = "1000000";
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
 testCombatPolicy(); testReceipts(); testPrices(); testMarginalLiquidity(); testCompletion(); testCollectionBudget(); testResourceOutcomes(); testBurnLoopGuards(); testUnrestrictedGuards(); testUnrestrictedMapFiles(); testDailyMetricsRowWiring();
 if (failures == 0) print("PASS smmDailyReviewTest: " + checks + " checks");
 else print("FAILED smmDailyReviewTest: " + failures + " of " + checks + " checks", "red");
}
