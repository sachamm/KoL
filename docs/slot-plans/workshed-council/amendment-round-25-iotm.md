# Amendment round 25: IoTM completionism

**Score: 9.8 / 10.** I approve after one minor fix. The six owned worksheds, the two excluded older ones and the Choir's completion rows are right, and recommendation (a) follows from the goals. All nine round 24 fixes are in the plan. One problem is left: two plans claim the same Pretentious Artist quest, and they gate it differently.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. Six have numbers above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382), Mayo Clinic (8260), snow machine (7082) and spinning wheel (7140) are all below it. Section 2.1 and the source paper agree.
- **Lasting unlocks.** In `outfits.txt` the Choir has one outfit, Hellish Leathers (192, `cenotat.gif`: mask, harness, chaps, face-knife). In `equipment.txt` every Hellish piece has no stat requirement, so `smmTattooOutfitOwned`'s `can_equip` test passes. `smmTattoos.ash` reads `data/outfits.txt` generically, so the tattoo worker needs no code change for the Cenobite Tattoo. It only needs the four pieces held and the Artist quest finished. No workshed teaches a skill or opens a zone. The only lasting TakerSpace items are the rows in 6.1.
- **Demons.** In `monsters.txt` (2547 to 2553), only the vibrating demon is `NOWISH`. None is `NOCOPY` or a boss, so `smmCMissing` lists all seven and `smmCLocketReport` reports them. That matches rule 0 and follow-up 10.
- **Account, read-only.** The bells are `0000000`, both demon counters are 0, `_workshedItemUsed` is false and `questM02Artist` is `unstarted`. The 12-24 and 12-25 logs have no Choir or box step, and the train set is still the workshed.
- **Round 24 dispositions.** All nine are in the plan: `choirBellsUnconfirmed`, the per-demon fax exclusion, `smm.completion.choirBox`, the pause list without 12397, and the rest.

| Claim | Plan | Mine (pricegun, now) |
|---|---|---|
| Box average / latest | 58.5M / 56–59M | 58,499,845 / 58,999,999 |
| Precedent boxes | 60–103M | 60.0M / 85.0M / 103.5M |
| Case average / latest | 36.9M / 33M | 36,866,234 / 33,000,000 |
| Cenobite set, latest / average | 5,900–7,600 / 11,000 | 5,890 / 10,976 |
| Pet rock, recent / average | 30,650 / about 18,000 | 30,650–30,655 / 17,994 |

## Findings

1. **Minor: sections 1, 6.1 and follow-up 6. The Artist quest is also owned by the garden plan's F6(a) ([#598](https://github.com/sachamm/KoL/issues/598)), and the two plans gate it differently.** garden.md section 9 says "(a) Soon: the Pretentious Artist quest and the Scorched Skeleton tattoo". It depends on nothing and asks no budget question. #598 is open. This plan instead makes the quest a separate question for Sacha (about 32,000 to 69,000), both in item 5 of section 1 and in 6.1. It also puts the quest into follow-up 6 (#614), and it never mentions #598. So two issues would claim the same turns. Under the workflow's duplicate check, the second claim stalls. And the quest could wait for an answer Sacha does not need to give. The quest is the only gate on the Cenobite Tattoo once the box is opened.
   *Fix:* in 6.1's Artist row add: "The garden plan's F6(a) (#598) already schedules this quest, with the Scorched Skeleton tattoo. This plan only claims the Finery and Cenobite tattoos once it is finished." Change the second question in 6.1 and item 5 of section 1 to "the Artist quest is done under #598; separately, one garment (about 12,500) for the Finery tattoo". In follow-up 6, replace "Then the Pretentious Artist quest, both tattoos" with "Then, once #598 has finished the Pretentious Artist quest, the Finery and Cenobite tattoos".

2. **Nit: section 6.4, the timing under (a).** The option says to open the box "on the evening its locket-block visit is installed". The next sentence says open it, then "install it that evening if the visit conditions of section 4.1 hold". That allows opening on an evening that then fails the conditions. Opening is the one step that cannot be undone. Follow-up 7 has the right order already.
   *Fix:* "Open it only on an evening that already meets the visit conditions of section 4.1 (rule 0) and the timing below, then install it at once."

## Not verified

- Whether the locket takes the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested and tests them first with the free fight.
- Whether the Choir has a lasting unlock that neither KoLmafia's data nor loathers.net shows. The wiki refuses automated fetches.
- Whether the box and the two Choir foods are still held today. #641 covers the live check.
- Whether Tquilla's local `data/outfits.txt` already has Hellish Leathers. r29557 knows the Choir, so it probably does.
