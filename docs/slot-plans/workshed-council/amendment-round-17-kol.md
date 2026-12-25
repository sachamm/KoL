# Amendment round 17: KoL game rules

**Score: 9.6 / 10.** I would approve after one minor fix. The Choir rules, the block and the round 16 Sword changes are right. One game rule is missing: the Sword of S Words, when it is the active familiar, swaps a demon's drops for its target's. Nothing in the block's dress keeps it out.

## What I checked

- **KoLmafia `main`, still `02f3e33b92` (2026-12-24).** `HellsBellChoirManager`, `HellsBellsCommand`, `ApiRequest`, `MonsterData`, `monsters.txt`, `combats.txt`, `adventures.txt`, `items.txt`, `outfits.txt`, `familiars.txt`.
- **Barf hash order.** I computed MD5 of `hellsbells:442:<id>` for the three tourists. Sorted, they give family, garbage, angry. So 0000 and 1001 pick the family, 0001 the garbage tourist, and 0010 and 1000 the angry tourist. That matches section 3.4.
- **Demons.** All have `Scale: 0`, `Init: -10000` and no Meat. The cap is 250, or 10,000 for the knife-faced demon. Only the vibrating demon is `NOWISH`. Foods and drinks drop at c30. The mask, harness and chaps drop at 10, and the seven accessories at 5. The case is c0. KoLmafia's HP is 0.75 × min(Muscle, cap), so the knife-faced demon has at most 7,500 HP.
- **Zones.** Noob Cave holds only the crate. The crate is 100% combat, not `nowander`, and not `NOCOPY`. Tquilla's ice house holds the fluffy bunny (read-only prefs). The bells read `0000000`, `_workshedItemUsed` is false, and the Sword's target is still 733 (urchin urchin).
- **loathers.net (read today).** The 66 cap, natural encounters only, no Peridot or Map picks, and bells changeable at any time in aftercore. Also "all three in one fight" at more than +234%, the yellow ray, and "can't banish the base monster". All match.
- **Round 16 dispositions.** All six are in the plan. The phylum parenthesis now appears once. `dc refresh` is unconditional. The Sword's costs are listed, and "one to four days" is used.

| Figure | Plan | Mine |
|---|---|---|
| Food or drink certain at | +234% | 30 × 3.34 = 100.2% |
| Overdressed fight at +330%, after both discounts | about 4,900 | 15,200 × 4.3/9 × 0.9 × 0.75 = 4,900 |
| Demon loot once the Sword's kills are held | about 200 | 0.9 × 66 × 3 + 0.45 × 6 × 7 = 197 |
| Sunglasses rate, morning, 38.6M | 1 in 7,100 to 7,200 | 1 in 7,120 to 7,220 |
| Block cost | about 30,000 | 27,600 + 1,860 to 2,340 |

## Findings

1. **Minor. Section 3.4 *Dress*, *Extra overdressed fights*, 6.2 (first repeats) and follow-up 8: the Sword of S Words must not be the familiar.** The Sword is an item-drop familiar (`familiars.txt`: `item0`). While it is out and has kills left, a fight with any copyable non-boss monster gives the *target's* drops instead of the monster's own. The repository models this (`smmIotmRouteCore.ash`: `loot=target` when the companion is the Sword and `_swordOfSWordsKills` < 100), and `resource-ledger.md` calls it "replacement loot". The demons are copyable. The block runs before `smmdaily`, so kills are 0. If the Sword is out (left out from the day before, or picked by a familiar switch for item drop), every demon drops urchin urchin's loot: the three foods, the three drinks and Feel Envy's ten pieces are all lost. The first abdominous and boozehound repeats would then read "nothing dropped", and the plan would drop the model rows and buy the copies instead. Locket entries are not affected. *Fix:* in 3.4 *Dress*, add: "The familiar must not be the Sword of S Words while `_swordOfSWordsKills` is under 100: it replaces a copyable monster's drops with its target's. Check `my_familiar()` before each demon fight." Say the same for the extra fights, the first repeats in 6.2 and later Choir mornings. Add the check to follow-up 8's preconditions.

2. **Nit. 3.4 *The Sword of S Words*: "still enough" at +520%.** 5% × 6.2 = 0.31 a kill, so 100 kills give about 31 copies on average. That is about equal to the largest gap, not clearly above it, so about half the time a second day is needed. *Fix:* "about 0.6 and 0.3, about the largest gap of 31 copies in 100 kills on average".

Nothing else needs correcting. The free vibrating test, the replacement rule, the 66 cap, the item drop floors, the zone choice, the ice-house exclusion, the wanderer checks, the locket rules, the change rule and the HP safety rules are all as in round 16.

## Not verified

- Whether the 10-Meat bell is raised by Meat drop. "Never the keeper" holds either way.
- Whether the Sword's replacement also covers conditional drops and the c0 case. I assumed it does, as the repository models it.
- Whether the seed skill (7593) could be cast in the block's own overdressed fight to skip the seed's locket fight. Within the same fight, its order against Feel Envy and the loot swap is unknown.
- The rules the plan already marks untested: whether the locket takes demons, whether every encounter in a one-monster zone becomes a demon, conditional drops on locket repeats, whether the bells survive removal, and whether steps work after the nightcap.
- The KoL wiki (refuses automated fetches) and OnlyFax's lists.
