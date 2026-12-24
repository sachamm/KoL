# Round 5: IoTM completionism expert

Score: 9.9/10

The unlock list is complete as far as I can check. Each unlock has a cheap route, a sensible place in the order and a check. Both round 4 completionism findings are really in the plan. One small point is left: the cherub statue step puts a purchase that breaks a standing price rule ahead of a route that needs no Meat.

Evidence, read 2026-12-24: KoLmafia `main` data files and `GrandpaRequest.java`; this repo's item lists, tattoo worker, deposit code and goals; the ranking store; the session logs of 2026-11-23..12-24; the 2026-12-05 capture; the 2026-12-23 locket file; the current preferences; pricegun, museum.loathers.net and the av-snapshot tattoo and trophy lists. The KoL wiki was not contacted.

## Findings

### 1. P3 (-0.1): the cherub statue purchase breaks the price ceiling, and the plan does not say so (section 7 "Familiar", F0 step 2)

- [aftercore-goals.md](../../aftercore-goals.md) says "Never pay more than 10% above the mall price, measured as the item's recent average sale price". The average is 12,571, so the ceiling is about 13.8k. The plan buys at up to 45k "by explicit limit" and combines chunks "only if no statue is offered at that price".
- Section 10 lists "F0's purchases (under 100k)" among the steps that need Sacha's money or policy. It does not say that this one needs an exception to his rule, and F0's own step does not mention approval.
- The plan's reason is sound: the average is distorted by lots dumped at 222 Meat, and ordinary sales run from 35,000 to 45,000 (39,666 today).
- Combining 23 chunks gives up about 49k of sale value but spends no Meat and needs no exception. The two routes differ by only a few thousand Meat. garbo's rose fights drop chunks all month, and the logs show none leaving.

**Fix:** in F0 step 2 and section 7, put combining first when 23 chunks are on hand. Otherwise ask Sacha for a one-time exception to the 10% ceiling, up to 45k.

## Note for F5 (no deduction)

The black thorn key and the pressed rose get the `top10` pause with `keepItem` 0. While the case is below top ten in either, the route still deposits every copy. F5's check ("still there when a chest opens") would catch this, but the issue should name the remedy: switch both to `all` when the trial or campaign starts, or fill their top ten first. That takes 4 keys and 2 passes in the case on today's rankings.

## What holds up

- **Round 4 dispositions.** Every paused item now has an end. The 44 hatchlings are in section 7 and F0. Depositing owned hatchlings loses no familiar: the capture shows all 45 Pocket Familiars familiars and the other six from tall grass as owned.
- **Item list.** I compared the repo's lists for the five garden IoTMs with the ranking store again. Apart from the Mr. Store items, the seed packets, the hatchlings and the four Black Thorn pieces, the unranked items are exactly the plan's 24. The 14 that wait for the pause are also right.
- **Locket.** The rose golem, gnome and ghost are still the only garden monsters missing, and the 12-24 log has no rose fight yet. My recount of the logs gives 14, 10 and 6 appearances for the golem, ghost and gnome, as the plan says. 14 visits give the gnome a 96% chance.
- **Familiars.** The Weeping Cherub Statue is the only one missing from the owned gardens. The harp sells for 372 to 383. Hatching before the lookup is the right order, because hatchlings have a default keep of 0.
- **Rose demon.** `demonName15` is still empty and the quest is at step7. `GrandpaRequest` accepts the topic without checking a quest step, saves the name from the reply, and gives a clear error without breathing gear. Section 9 records the result either way.
- **Tattoos.** `mushtat`, `rosetat` and `sskeltat` match KoLmafia and av-snapshot. The worker claims only when `questM02Artist` is finished, which it is not, so F6(a) first is right. It confirms each claim on a fresh tattoo page.
- **Trophies, skills and outfits.** The only garden trophy listed is the beer garden's Bronzed Tin Can, tied to an unowned seed. KoLmafia's data shows no garden skill and no other garden outfit.
- **Black Thorn.** The live rankings still give 3 crowns, 3 whips, 2 necklaces and 2 sarongs to beat tenth place, so ten pieces is right. Holding one of each until the tattoo is claimed fits the worker, which reads only inventory and equipment.
- **Other thresholds.** House-sized mushroom 4, slab 5 and bomb 6 are unchanged.
- **Ascension and unowned seeds.** Both rows cover the unlocks that would be lost or gained.
- **Order and cost.** The free and nearly free unlocks come first. The locket photos ride on the daily schedule. The grown maze and the slabs wait for measurements and a budget.
