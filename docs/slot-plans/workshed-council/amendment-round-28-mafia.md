# Amendment round 28: KoLmafia and ASH

**Score: 9.8 / 10.** I would approve after one minor fix. All seven of round 27's dispositions are in the plan, and every KoLmafia claim I rechecked holds. One round 27 fix put the case's prices into the box's paragraph. origin/main has also moved on since the last merge.

## What I checked

From KoLmafia main I read `HellsBellsCommand`, `HellsBellChoirManager`, the `hellsbells` field in `ApiRequest` and its test, `BanishManager.isBanished`, `KoLAdventure.run`, `monsters.txt`, `combats.txt`, `concoctions.txt`, `defaults.txt` and the r29559 locket change (#4079). In this repository I read `smmConsult.ash` (Feel Envy), `smmIotmRouteCore.ash` (the Sword seed and `smmIRSimpleLoot`), `smmConditionalDrops.ash`, `smmWorksheds.ash`, `smmDLeaveKnownChoice`, `smmSpendRestoreOwnedHP`, `dc refresh` and `smmCompletion.ash` on origin/main. I also read the cached mall prices and Tquilla's prefs (read-only) and pricegun for 12396 and 12453.

| Claim | Plan | Mine |
|---|---|---|
| Barf left bells: 0000 family, 0001 garbage, 0010 angry; 1000 angry, 1001 family | yes | yes: MD5 order of `hellsbells:442:<id>` is family, garbage, angry |
| `hellsbells familiar vibrating` is valid; one demon name keeps the left bells | implied | yes |
| `hellsbells none` sends nothing when the setting already matches; "unread" counts as 0000000 | yes | yes (`getCurrentBells`) |
| The status field is copied unchecked, as binary | yes | yes |
| `is_banished` covers phylum banishes | yes | yes, unless the monster is NOBANISH (the crate is not) |
| `nextAdventure` is set before the pre-adventure script runs | needed by follow-up 9 | yes |
| Feel Envy can fire at minGain 1 | round 27 left this open | yes: all ten pieces have cached prices. At +800% the gain is about 15,700, above even the 9,000 default |
| No recipe makes the Choir from its box, so `use` or `retrieve_item` cannot open it | implied | yes: neither item is in `concoctions.txt`, and the Choir is untradeable |
| The vibrating demon cannot be wished for | yes | yes (`NOWISH`) |
| The overdressed demon passes the Sword seed's plain-loot test | yes | yes: every drop is a plain 10 or 5 |
| Every setting the plan names exists | yes | yes, all 16 that I checked |

## Findings

1. **Minor. Section 6.4, *Selling it*: the price example is the case's, not the box's.** Round 27's disposition 6 pasted the same parenthetical into 6.1 (the case) and 6.4 (the box): "on 12-25 the latest sale, 33.0 million, was below 90% of the 36.87 million average". Those are the black sunglasses case's figures. The box last sold at 59.0 million on 12-24, against an average of 58.5 million (90% of that is 52.6 million). So for the box the latest sale is the higher figure, and the example points the wrong way. *Fix:* in 6.4, replace the parenthetical with "(on 12-24 the latest sale, 59.0 million, was above 90% of the 58.5 million average, 52.6 million)". Leave 6.1 as it is.

2. **Nit. Follow-up 11, and the branch base.** origin/main is 13 commits ahead. #656 (merged 12-25) is follow-up 11's fix for #649. The issue is still open, so the plan should say the fix is merged and the issue only needs closing. #658 (#591) now has the spending step pull closet and storage copies into the case after it buys a whole gap. It never pulls for a paused item, so section 6.2's pauses still hold. *Fix:* in follow-up 11, write "(#649, fixed in #656 on 12-25; close the issue)". Merge origin/main before the PR.

3. **Nit. Follow-up 9: only `smmdaily` respects an armed morning.** Only the run-start hook stops an early run. `smmUnrestricted.ash` also calls `smmWorkshedSwitch()` (line 8468, after its realm fights). Once follow-up 9 makes `smmWorkshedTarget` return the train set whenever the Choir is installed, an `unrestricted` run on an armed morning would remove the silenced Choir. That wastes the block and both days' changes. Section 6.4's "start no script that adventures" covers this only until follow-up 9 is merged. *Fix:* add to follow-up 9: "`smmWorkshedSwitch` leaves the Choir in while `smm.workshed.choirMorning` is today and `_hellsBellChoirDemonsDefeated` is 0. The worker clears the flag before its own return."

## Not verified

- Whether the page after `hellsbells` still shows choice 1643, and whether the live status always carries `hellsbells`. The plan's silencing handles both cases.
- Whether the locket takes the demons, whether Noob Cave gives only demons, whether the bells survive removal, and whether Choir steps work after the nightcap. These need the live tests the plan names.
- KoLUtils' refuel and consult hooks. Earlier rounds checked them and nothing in them has changed.
