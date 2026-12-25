# Amendment round 15: KoLmafia and ASH

**Score: 9.3 / 10.** I would approve once one gap is closed. All four round 14 fixes are applied correctly. The gap is new: once the overdressed demon is in the locket, the existing `sword.seed` task will very likely seed the Sword of S Words on it. That makes the extra overdressed fights and the later Choir mornings redundant, and floods the equipment market.

## What I checked

I read KoLmafia main: `HellsBellsCommand`, `HellsBellChoirManager`, `ApiRequest` (the `hellsbells` field), the ASH functions `can_walk_from_choice`, `hells_bells_demon_replacement`, `get_locket_monsters` and `is_banished`, `defaults.txt`, and `monsters.txt`. In this repository I read `smmDRun` and its `finally`, `smmDRestoreCombatScript`, `iotmroute reset` with `smmIRRestoreSettings`, `smmDLRunStart`, `smmDPrepareMonster`, `smmSpendRestoreOwnedHP`, the Feel Envy code and the overdrunk guard in `smmConsult.ash`, and `smmIRGenerateLocket`, `smmIRLocketRanked`, `smmIRGenerateSwordSeed`, `smmIRSimpleLoot` and `smmDTSwordSeed`. I also read a few derived settings (`swordOfSWordsMonster`, `smm.TurnValue`, the Choir counters) and pricegun for items 3496, 4211, 4212 and 12404 to 12413.

| Claim | Plan | Mine |
|---|---|---|
| Round 14 fixes (combat settings, `postChoice2`, arming date, package map) | applied | applied |
| `hellsbells familiar vibrating` and `hellsbells none` parse | yes | yes |
| Feel Envy threshold 9,000 by default | yes | yes (`smm.TurnValue` 4,500 × 2) |
| `smmDRestoreCombatScript` restores the four combat settings | implied | only `customCombatScript` and `battleAction` |
| The overdressed demon is a Sword seed candidate | not stated | yes: copyable, not a boss, no conditional drops |
| One overdressed fight at +800% compared with the current seed (urchin urchin) | n/a | about 15,200 against about 550 at the latest sales |

## Findings

1. **Major. Sections 3.4, 7 and follow-up 8: the Sword of S Words is not considered.** `smmIRGenerateSwordSeed` ranks every locket monster that is copyable, not a boss and has only simple drops (`smmIRLocketRanked`, `smmIRSimpleLoot`). It seeds the Sword with a paid locket fight whenever one fight's loot beats the current target's. The overdressed demon passes those tests. Its loot (about 15,200 at +800%) is far above that of the present target, urchin urchin (monster 733, about 550). So the daily `sword.seed` task would probably re-seed on the block's own day. garbo's 100 Sword kills would then carry the demon's drop table, at about 0.9 of each base piece and 0.45 of each accessory a kill at the plan's farming item drop. That fills every 15 to 31 copy gap in about a day. The block's 20 to 59 paid extra fights would then buy copies the Sword brings for nothing, and rule 2's later mornings and 6.3's repeat values would lose their basis. After that, hundreds of surplus pieces a week would meet a market of 5 to 7 a day. No exclusion setting exists today (`smmIRBlocked` is only set at runtime). *Fix:* add a row to section 7: "Sword of S Words (`sword.seed`): once the overdressed demon is in the locket, the seed task will probably move the Sword to it, and garbo's 100 kills then fill the equipment gaps in about a day." In 3.4, run the extra fights only if the Sword is kept off the demon. Otherwise skip them, and cut the +70,000 to +175,000 in sections 1, 3, 3.5 and 6.4 to "none if the Sword is seeded". Add to follow-up 8 a seed exclusion (for example `smm.IR.swordSeedExclude`), which Sacha sets before the block or once the gaps are full, so the surplus does not keep coming. My recommendation is to let the Sword fill the gaps, since it costs one reminiscence and one turn, and to exclude the demon once the gaps are full.

2. **Minor. Section 3.4 *Where*: `smmDRestoreCombatScript` does not restore all four settings.** It puts back only `customCombatScript` and `battleAction`. `iotmroute reset` restores `betweenBattleScript` and the auto-attack only if an interrupted route saved them in `smm.IR.savedSettings`. Nothing puts back a `betweenBattleScript` that garbo left empty. *Fix:* "put back each one that differs by hand (`smmDRestoreCombatScript` covers only the first two, and `iotmroute reset` covers the others only after an interrupted route)". In follow-up 8, have the worker set all four itself.

3. **Nit. Section 3.4 *Where*: a parenthesis is misplaced.** "(it also covers phylum banishes such as Patriotic Screech)" now follows the combat-settings list. It belongs after `is_banished($monster[crate])`. *Fix:* move it there.

## Not verified

- How the game applies the Sword's replacement loot to a demon target, and garbo's exact item drop at Barf. I used the repository's own Sword model (`docs/resource-planner.md`, `iotm-route.md`). A live seed would settle it.
- Whether the seed task picks the demon on the block day itself. That depends on its MP check and the route's live prices.
- Locket acceptance, replacement in a one-monster zone, bells after removal, and steps after the nightcap. These need a live test, as the plan says.
