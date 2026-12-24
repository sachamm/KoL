# Round 8: IoTM completionism expert

Score: 10.0/10

I would act on the completionism part as written. I found no missing unlock, no wrong prerequisite and no step out of order. The round 7 completionism finding is fixed everywhere it applied.

Evidence, read 2026-12-24: KoLmafia r29557 data files and `GrandpaRequest.java`; this repo's item lists, tattoo and garden workers, goals and completion audit; the session logs of 2026-11-23..12-24; the 2026-11-27 and 2026-12-05 captures; the 2026-12-03 tattoo page; the 2026-12-23 locket file; the current preferences; pricegun and museum.loathers.net. The KoL wiki was not contacted. For trophies and one-time unlocks on its pages I rely on round 7's reading of the saved copies.

## Findings

None. No points deducted.

## Note (no deduction)

- **The cherub statue should not need Sacha's exception (section 7, F0 step 2, section 10 "Order").** The 12-05 capture plus the chunks dropped since then come to more than the 23 needed. The logs since that date show no chunk used, sold or deposited. So step 2 should take its first branch: combine, then hatch. The price exception and the "up to 45k" stay as a fallback only. F0 already checks the stock first, so nothing has to change.

## What holds up

- **Round 7 disposition.** 5.2 now counts folded slabs only until Mushroom Masquerade is claimed or declined, and wants five unfolded ones after that. It also covers the case where F7 gives up the slab's top ten: four before the claim, none after. F1 has the test I asked for (tattoo claimed, four pieces folded, one slab held). F7's slab row still sets aside four for the tattoo.
- **Locket.** The rose golem, ghost and gnome are still the only copyable garden monsters missing. My recount of 29 logged days gives 14, 10 and 6 days for them, as the plan says. `monsters.txt` marks none of the five rose monsters `NOCOPY`; it does mark the piranha plant, moleman and Thanksgolem.
- **Familiars.** All 44 Pokéfam familiars, the six from tall grass and the Piranha Plant are owned, and so is the plant's pot. The Weeping Cherub Statue is the only one missing. Several of these are under 20 pounds, but Sacha excluded familiar weight on 2026-11-28 because it resets on ascension. The tall grass familiars' own equipment is made of quest items, so leaving it out is right too.
- **Statue order.** Combine, hatch, buy the harp, and only then look the statue up. Chunks stay fully paused until it is hatched. One statue still sells for 39,666 to 44,998 against an average of 12,571, so the fallback's reasoning is right. The harp sells for about 380.
- **Rose demon.** `demonName15` is still empty and the quest is at step7. KoLmafia's request checks only that the character can breathe underwater, and it saves the name from the reply. `defaults.txt` does not mark the name as reset on ascension, so it is a permanent unlock.
- **Tattoos.** `mushtat`, `rosetat` and `sskeltat` match `outfits.txt`, and none is on the 12-03 tattoo page. All three Scorched Skeleton pieces are in the inventory, where the worker looks for them. `questM02Artist` is still `unstarted`, and the worker requires it finished. So F6(a) before F6(b) is right.
- **Slab supply.** Once question 3 is approved, each held immense mushroom gives two slabs without a garden visit. Mushroom Masquerade can therefore come early and cheaply. Buying is the fallback, with its own budget.
- **Black Thorn.** Today's rankings still give crown 3, whip 3, necklace 2 and sarong 2 to beat tenth place, with the largest collections as listed. One of each stays out of the case until the tattoo is claimed. The key is paused through the trial, and a chest is opened before the proposal.
- **Other thresholds.** House-sized mushroom 4, slab 5 and bomb 6 are unchanged.
- **Skills.** The goal gained "every skill" on 2026-12-24. The [missing skills list](../../missing-skills.md) names no skill that comes from an owned garden, so the plan needs no skill step.
- **Round 7's new steps.** Using fertilizer on the grass takes no turns and touches no unlock. Its Mu is paused in full, and the familiar is already owned. Hatchlings stay out of `dc addall`, and every familiar they would hatch is owned, so none has to be kept back for hatching.
- **Ascension.** The trigger claims tattoos while their pieces are held, and names the two things that would be lost: the Mushroom Masquerade pieces and the artist quest.
- **Acceptance.** Section 9 checks the photographs, the familiar and its harp, the demon name and the two tattoos. The Black Thorn tattoo has its own end condition in 5.4. F4 adds the garden rows to the completion audit, which still lists the garden as done.
- **Order and cost.** Free unlocks come first (F0, then F6(a) at about 11 turns). The photographs ride on the daily schedule. The slabs and the grown maze wait for a budget.
