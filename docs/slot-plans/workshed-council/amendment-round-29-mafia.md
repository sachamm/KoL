# Amendment round 29: KoLmafia and ASH

**Score: 9.7 / 10.** I would approve after one minor fix. All seven of round 28's dispositions are in the plan, and KoLmafia's Choir code has not changed since 12-12. But origin/main has moved again: #659 now does most of follow-up 1's pause step by default, and the plan's instruction to set `buy` would now weaken 20 of those defaults.

## What I checked

KoLmafia main (02f3e33): there are no commits to `HellsBellChoirManager` or `HellsBellsCommand` since 12-12, so earlier rounds' readings still hold. In this repository I compared the branch with origin/main, which is 4 commits ahead (#659, #654). I read #659's `kSmmMuseumPauseDefaults` and `smmMuseumPause` in `smmMuseumPolicy.ash`, plus `smmLocketRefusals.ash`, the exclusion and package rows in `smmCompletion.ash`, `smmWorksheds.ash`, the unrestricted script's call at line 8468, `smmPreAdventure.ash`, `smmDCombatPrepare`, `smmSpendRestoreOwnedHP`, `smmDLeaveKnownChoice`, `smmConditionalDrops.ash`, `dc refresh` and KoLUtils' `preAdventureChecks` (the stillsuit, Doctor bag and Asdon steps). I also read Tquilla's prefs, read-only.

| Claim | Plan | Mine |
|---|---|---|
| Exclusion list is `|`-separated, exact names | yes | yes (`smmLRMonsters`) |
| `kSmmCPackages` lacks the box; the generic row says "use it by hand" | yes | yes |
| `smmDPrepareMonster(<demon>)` has a one-argument form | implied | yes (line 663) |
| An empty condition value matches an unset flag | yes | yes |
| `dc refresh <number>` renews stale ranks | yes | yes |
| None of follow-up 9's settings exist yet | yes | yes |
| Pauses for the 16 products must be set by hand | yes | **no**: `buy` by default since #659 |
| Box and case pauses must be set by hand | yes | yes: #659 does not include 12396 or 12453 |
| State | boxed, bells at default | `hellsBellChoirBells=0000000`, counter 0, target `model train set` |

## Findings

1. **Minor. Sections 1 (*What Sacha can do now* 2), 3.4 *Where*, 6.2 and follow-up 1: #659 put the do-not-buy list in the defaults.** On origin/main (b9794b16), `kSmmMuseumPauseDefaults` pauses 72 items. That covers all 16 Choir products at `buy`, and 20 items at `top10` (ten cabinet products, gin, boxed wine and eight candies). The box (12396) and the case (12453) are not included. This has three effects:
   - Item 2 says to set `=buy` for the whole list. A stored value overrides the default, so writing `buy` over a `top10` default lets the route deposit Extrovermectin, the creams, the wines and gin toward first place. Those are goods 6.2 sells above the top ten.
   - The 3.4 check that `smm.IR.museumPause.<id>` "reads `buy`" will see a blank raw property for the 16 products. A blank is correct now.
   - "Lifting" a pause now means setting it to `off`, because a blank uses the default.

   Also, the 6.2 sentence "this plan keeps `buy`" no longer describes the 20 `top10` items. *Fix:* in item 2 and follow-up 1, write "#659 (merged 12-24) pauses the do-not-buy list and the 16 Choir products by default; set `buy` only for 12396 and 12453, and do not overwrite a `top10` default". In 3.4 *Where*, write "the effective pause (`smmMuseumPause`, a blank property using the default) is `buy` for 12398 to 12413, and the stored value is `buy` for 12396 and 12453". In 6.2, wherever a pause is lifted, write "set to `off` (a blank restores the default)". In 6.2, change "this plan keeps `buy`" to apply to the Choir items, the box and the case. Merge origin/main before the PR.

2. **Nit. Follow-up 9: if the switch declines, `unrestricted` aborts.** `smmUnrestricted.ash` line 8468 runs `if (smmWorkshedReady()=="") assert(smmWorkshedSwitch(), ...)`. If `smmWorkshedSwitch` alone declines on an armed morning, `Ready` is still empty, so the assert aborts the script. That happens after its realm fights, so it skips Gingerbread City, `stockStore` and `smmSpendRun`. *Fix:* "`smmWorkshedReady` returns 'Choir block armed for this morning' under that condition, so `smmWorkshedSwitch` and `unrestricted` both skip without an abort."

## Not verified

- Whether the page after `hellsbells` still shows choice 1643, and whether the live status always carries `hellsbells`. The plan's silencing handles both cases.
- Whether the locket takes the demons, whether Noob Cave gives only demons, whether the bells survive removal, and whether Choir steps work after the nightcap. These need the plan's live tests.
- Whether the maximizer accepts `-equip "I Voted!" sticker` with its quotation marks. Test it in the worker's first dry run.
