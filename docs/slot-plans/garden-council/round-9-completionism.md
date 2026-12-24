# Round 9: IoTM completionism expert

Score: 9.9/10

The unlock list, its order, costs and checks are right, and I would act on them as written. One cheap item tied to the mushroom garden's outfit is missing from the list of untracked products. No unlock is missing.

Evidence, read 2026-12-24: KoLmafia r29557 data files; this repo's garden, tattoo and Museum code; the local ranking store; the session logs of 2026-11-23..12-24; the 2026-12-05 capture; the completion read; the current preferences; pricegun and museum.loathers.net. The KoL wiki was not contacted, so for trophies and one-time unlocks on its pages I rely on round 7's reading of the saved copies. I did not fetch the Black Thorn, house, slab and bomb rankings again.

## Findings

### 1. P3 (-0.1): the marshroom is missing from the untracked items (section 7 "Buyable but never looked up", F0 steps 3 and 5)

- `outfits.txt` gives each outfit its Halloween drop. For the Black Thorn Ensemble it is the black rose pastille, and for Mushroom Masquerade the **marshroom** (10572). The plan lists the pastille as a rose product but never names the marshroom. No earlier council paper does either.
- It is the same kind of item: tradeable, displayable, and absent from the ranking store, so the portfolio cannot see it.
- It is a very cheap place. Its Museum page shows two collectors tied at tenth with 15, so 16 copies beat tenth place. All recent sales I saw were at 100 Meat, so the place costs about 1.6k from zero. First place holds 11,165, so #1 is not a target.
- The account already holds loose copies, which count toward the place. F0 step 5 covers "every displayable product of the five gardens", but someone building that list from what the gardens yield would miss an outfit's Halloween candy.

**Fix:** add the marshroom to section 7's "Others" (14 instead of 13; 25 garden items instead of 24, also in section 1), to the lookups in F0 step 3, and to the items named in F0 step 5 (16 copies beat tenth place). It needs no pause.

## What holds up

- **Round 8 dispositions.** Round 8 had no completionism finding. The changes made for the other reviewers do not disturb an unlock: the pauses still protect the statuary chunks, the slabs and the black thorn key until each is used, and harvesting held grass before garbo touches no unlock.
- **Locket.** The rose golem, ghost and gnome are the only copyable garden monsters missing. `monsters.txt` marks none of the five rose monsters `NOCOPY`; it does mark the piranha plant and Thanksgolem. The 12-23 log shows the angel and flamingo photographs, both taken with the locket on. The ghost is immune to physical damage, but garbo won all nine of its December ghost fights. Each took until round 26, so F4 should use a spell or elemental damage rather than plain attacks (round 4 found that `smmConsult.ash` already does).
- **Familiars.** Comparing KoLmafia's list with the 12-05 capture leaves the Weeping Cherub Statue as the only one missing among the Pokéfam, tall grass, piranha and rose familiars.
- **Statue.** The recipe is 23 chunks. The order is right: combine, hatch, buy the harp, then look it up. The logs still show chunks dropping almost every day, so combining should be the branch taken. The latest statue sales, 39,666 and 44,980 against an average of 12,571, support the fallback's reasoning. The harp sells for about 380, and the default keep holds the hatched familiar's harp back from the case.
- **Rose demon.** `demonName15` is still empty, the quest is at step7, and `defaults.txt` lists the name as a `user` setting without a reset. Our worker does wait for step9 or later, so trying KoLmafia's own command first is right.
- **Tattoos.** `mushtat`, `rosetat` and `sskeltat` match `outfits.txt`. `questM02Artist` is still `unstarted`, and the worker claims only when it is finished and every piece is in the inventory or worn. So F6(a) before F6(b), folding and claiming in one sitting, and keeping one Black Thorn piece of each kind out of the case are all right.
- **Working copies of the large rocks.** The lodestone, molehill mountain and strange stalagmite are used once a day, and one of each is enough. F0 step 5 pulls exact numbers from storage, and the spares there cover the places, so the copies in use are not at risk.
- **Skills.** The [missing skills plan](../../missing-skills.md) names none that comes from an owned garden.
- **Unowned gardens.** The Mini-Skulldozer and the Bronzed Tin Can trophy stay tied to buying those seeds. The trophy list I checked has no other garden trophy.
- **Ascension, acceptance and order.** The trigger names what would be lost. Section 9 checks every unlock, and 5.4 ends the Black Thorn campaign. Free steps come first, and the slabs and the grown maze wait for a budget.
