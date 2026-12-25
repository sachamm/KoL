# Amendment round 31: KoLmafia and ASH

**Score: 9.8 / 10.** I would approve after one minor wording fix. All nine of round 30's dispositions are in the plan, and the code supports them. The move to `all` for the box and the case left one stale sentence in 6.2 that now says the opposite of the new rule.

## What I checked

- **Round 30 dispositions.** All nine are applied, in the sections the dispositions name.
- **This repository.** I read `smmMuseumPolicy.ash` (pause levels, defaults, `smmMuseumGoal`), `smmSpend.ash` (the buy block and its buying paths), `smmMuseumPolicyTest.ash`, `smmIRGenerateMuseumDeposits`, `dc.ash` and line 8468 of `smmUnrestricted.ash` on origin/main. I also checked that the 36 script and function names the plan uses exist.
- **KoLmafia main.** `defaults.txt`: all 21 properties the plan names exist, with the defaults it assumes. `RuntimeLibrary`: `monster_level_adjustment`, `get_locket_monsters`, `hells_bells_demon_replacement`, `get_auto_attack`, `can_walk_from_choice`, `handling_choice` and `get_workshed`. `KoLmafiaCLI`: `mcd`, `hottub`, `hellsbells` and `display`.
- **Tquilla's prefs (read-only).** The bells are `0000000` and the demon count is 0. No pause or keep is set yet for 12396 to 12413 or 12453. `relayRunsBeforeBattleScript` is true.

| Claim | Plan | Mine |
|---|---|---|
| #659 defaults | `buy` for 36 goods and 16 products (52), `top10` for 20 | 53 `buy` entries (52 plus the Apron kit), 20 `top10` |
| `all` stops deposits, portfolio buys and listing | yes | yes (`smmMuseumPauseStopsDeposits`, `smmSpendPausedGapFrom`, `smmMuseumPauseHolds`) |
| `all` stops every purchase | "never be bought" | no: only `buy` or an unknown value blocks `smmSpendBuy`'s other callers |
| The route looks up only stored or held-flagged items | implied | yes: deposits loop only over `smmMuseumStored` or `museumHold` items |
| `top10` still buys the gap to the top ten | yes | yes |

## Findings

1. **Minor. Section 6.2, *Set the pause now*, and the next bullet: stale reasons for the keeps under `all`.** The bullet now says "`keepItem.12453` 99 and `keepItem.12396` 1 stay as a second guard", and then repeats "Also set `smm.IR.keepItem.12453` to 99, so the route never places a case: the pause alone stops buying, not deposits." Under `all`, `smmMuseumPauseStopsDeposits` is true and `smmMuseumPauseTargetFrom` caps deposits at the current case, so that sentence is now wrong and repeats the one before it. The next bullet says the same thing ("the pause stops buying, and the route's default keep of one stops it placing the single box"). The other direction is wrong too: "They should never be bought, placed or listed, so pause both at `all`". `all` stops only the portfolio's buying. The code comment and `smmSpendBuyBlockFrom` show that the buy map, the KoLUtils acquisition adapter and `smmSpendGuardedBuy` still buy under `all`. No script asks for either item, so this is a wording problem, not a risk. *Fix:* delete the "Also set ... not deposits." sentence. After "stay as a second guard", add: "(they also hold before the pause is set, and `all` does not block a purchase another script asks for by name; none does)". In the next bullet, write "the `all` pause stops buying through the portfolio and deposits, and the keep of one is the second guard".

2. **Nit. Follow-up 1: the defaults test will fail.** `tests/ash/smmMuseumPolicyTest.ash` checks that there are exactly 52 `buy` items and 20 `top10` items, and that `count(kSmmMuseumPauseDefaults) == buy + top + 1`. Adding the two `all` entries breaks that check. *Fix:* add to follow-up 1: "and update `smmMuseumPolicyTest.ash`: its count gains two, and it checks that 12396 and 12453 read `all`".

3. **Nit. 3.4 *Where*: "clear it first" also undoes a deliberate `off`.** Section 6.2 lifts a product's pause by setting `off` after a review. A second block, for a demon missed in the first, would then read `off` as "anything else", and clearing it would bring back the `buy` default. *Fix:* add "(`off` means Sacha lifted it: leave it)".

4. **Nit. The branch is behind origin/main again.** #663 (the garden ledger) has merged. It changes `smmDailyTasks.ash` only inside `smmDTReportSteps` and renames nothing the plan cites. *Fix:* merge origin/main before the PR.

## Not verified

- Whether the page after `hellsbells` still shows choice 1643, and whether the live status always carries `hellsbells`. The plan's silencing handles both cases.
- Whether the locket takes the demons, whether Noob Cave gives only demons, whether the bells survive removal, and whether Choir steps work after the nightcap. These need the plan's live tests.
- Whether `mcd 0` succeeds when no mind-control device is available. Follow-up 8 already falls back to taking gear off or stopping.
- Whether the maximizer accepts `-equip "I Voted!" sticker` with its quotation marks.
