# Amendment round 12: KoLmafia and ASH

**Score: 9.7 / 10.** I would approve after one minor fix. Round 11's KoLmafia dispositions (M1, M2) are in the plan and are right. What is left is a Feel Envy cast on the route's locket repeat that no code path can make, so a value the plan uses in three places does not exist.

## What I checked

From KoLmafia main I read `HellsBellsCommand`, `HellsBellChoirManager`, `LocketManager`, `FightRequest` (the locket lines), `CampgroundRequest.workshedItems`, `DisplayCaseCommand` and `monsters.txt`. In garbo I read `tasks/post/worksheds.ts`. In this repository I read `smmDRun`, `smmDRunStep` and `smmDLeaveKnownChoice`, `smmDLRunStart`, `smmSpendRestoreOwnedHP`, `smmPreAdventure.ash`, the deployed `preAdventureChecks`, `smmWorksheds.ash`, the fax path in `smmCompletion.ash`, `smmConditionalDrops.ash`, the route's locket generator and worker, `smmIotmCombat.ash`, the Feel Envy code in `smmConsult.ash`, and every user of `iotmItems()`. I also read a few settings in Tquilla's prefs and the 12-24 session log.

| Claim | Plan | Mine |
|---|---|---|
| A hook abort runs `smmDRun`'s `finally` | yes | yes: the hook call is inside the `try` (line 1271) |
| `smmSpendRestoreOwnedHP` cannot buy or rest | yes | yes: it fences the buying settings and removes rests |
| Full HP is reachable | stop if not | likely: 18,619 MP on hand on 12-24; about 57 Cocoon casts (1,140 MP) |
| Barf bells 1000 → angry, 1001 → family | yes | yes: `value % 3` over three hashed kinds |
| Workshed list has 16 entries | 16 | 16 |
| garbo never sets the bells | yes | yes: the Choir has no action; it swaps only with `workshed=` |
| `ask.fax` passes through `smmCFaxCandidates` | yes | yes, by `smmCFaxTargetNow` and `smmCFaxTarget` |
| `display put 2 <item>` | valid | yes (`ItemFinder` reads the count) |
| No script opens the box | yes | yes: `iotmItems()` serves only classification, listing and `dc iotmtop10` |
| The route's overdressed repeat can cast Feel Envy | yes (follow-up 8) | **no** (finding 1) |

## Findings

1. **Minor. Follow-up 8 (IoTM route part), sections 3.4 *Then* and *Later visits*, 6.3 step 2: the route's locket fights never cast Feel Envy.** `smm.envy.minGain` is read only in `smmConsult.ash`'s `doItemsAndBuffs` (line 1669). The route sets `customCombatScript` to `smm-iotm-route`, whose consult script `smmIotmCombat.ash` calls `doMainLoop` directly, "without its optional items". `doMainLoop` never calls `doItemsAndBuffs`. There is a second block as well. Route locket fights wait for the overdrunk pass after the nightcap (`smm.IR.locketWhenSober` is unset on Tquilla). Inside `smmdaily`, `customScriptWithDefaultKillHelperBottom` skips `doItemsAndBuffs` when overdrunk (line 2182). So setting `smm.envy.minGain` to 1 does nothing on the route's repeat, and `_feelEnvyUsed` never rises. Round 6's fix (M3) is therefore not implementable as written. The repeat is worth its drop rates, about 15,000 at +800%, not "about 23,000 with Feel Envy". It also brings about 0.45 of each accessory a day, not one of each, so "the locket's one overdressed fight a day already fills the market share" holds only for the base pieces. *Fix:* in follow-up 8, replace the route sentence with: "The route's combat script (`smmIotmCombat.ash`) skips `doItemsAndBuffs`, and overdrunk `smmdaily` fights skip it too, so `smm.envy.minGain` has no effect there. Queue Feel Envy in the route's own prefix, next to `smmIRCombatPrefix`, only for the overdressed demon and only while `_feelEnvyUsed` is under 3. Check that `_feelEnvyUsed` rose by one. Value the repeat at its drop rates until this exists, or fight that repeat sober outside the route (by hand or by the worker, with `smm.envy.minGain` 1)." In 6.3 step 2, write "about 15,000 at drop rates, or about 23,000 with Feel Envy once the route can cast it". In 3.4 *Later visits*, write "already fills the base pieces' share, and with Feel Envy all ten".

2. **Nit. Follow-up 1: a phrase is repeated.** "set to 1, as in 6.2, as in 6.2." *Fix:* delete the second "as in 6.2".

## Not verified

- Whether the locket adds a monster that a fight ends without killing (a banish or a free run). Neither combat script should end a demon fight that way, but I did not trace every branch of `doItemsAndBuffs`.
- Whether `historical_price` has non-zero prices for the ten Hellish pieces. If all ten were 0, `feelEnvyGain` would be 0, and `smm.envy.minGain` 1 would not cast on the block's fight. The plan's `_feelEnvyUsed` check catches this.
- Whether Tquilla's rollover adventures cover the block plus 20 to 59 extra paid fights before the diet. `preAdventureChecks` asserts at least one adventure, and the worker's `finally` then silences and returns.
- Locket acceptance, replacement in a one-monster zone, bells after removal and the caps on locket fights all need a live test, as the plan says.
