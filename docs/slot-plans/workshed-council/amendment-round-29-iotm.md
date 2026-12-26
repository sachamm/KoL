# Amendment round 29: IoTM completionism

**Score: 9.9 / 10.** I approve, with two nits. The six owned worksheds, the two older ones left out, the Choir's three completion rows and recommendation (a) are right, and round 28's fixes are in the plan. Two small leftovers from those fixes remain.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. In `items.txt`, 9104 is the Time-Spinner. Six workshed items are above it: 9508 (Asdon Martin keyfob (on ring)), 10335, 10815, 11045, 11687 and 12397. The DNA lab and the Mayo Clinic are below it, and so are the snow machine, the spinning wheel and the six warbear appliances. Section 2.1 matches. The audit's ownership row (125 IoTMs from September 2016) agrees.
- **Completion rows.** The Choir needs three things: opened, the seven demons in the locket (or on the refusal list), and the Cenobite Tattoo. Sections 6.1, 6.4 and follow-up 6 list all three. The TakerSpace rows (pet rock, Finery tattoo, the parrot and jolly roger already done) are unchanged. No other owned workshed has a lasting unlock or a copyable monster.
- **Account, read-only.** The bells read `0000000`. Both demon counters are 0 and `_workshedItemUsed` is false. `questM02Artist` is `unstarted` and the Sword's target is still monster 733. The 12-25 log shows no workshed change and no box use. No Choir pause, keep or completion setting is set yet.
- **Merged code.** `smm.daily.completionLocketExclude` defaults to the seven demons. Its help text and `docs/daily-script.md` still say `none` under (b) and (d), which follow-up 6 corrects. `kSmmCPackages` still prints "use it by hand", which follow-up 6 replaces for the Choir.
- **Round 28 dispositions.** Items 1, 3, 4, 6 and 7 are in the plan. Item 2 is in sections 3.4, 3.5 and 6.4, and in 6.3's per-wish figure, but not in 6.3 step 3 (finding 1). Item 5 is in the 6.1 row, 6.2, 3.4 *Finish* and follow-up 1, but not in 6.1's first question (finding 2).

| Claim | Plan | Mine (pricegun, 12-25 snapshot) |
|---|---|---|
| Box average / latest | 58.5M / 59.0M | 58,499,845 / 58,999,999 |
| Case average / latest | 36.9M / 33M | 36,866,234 / 33,000,000 |
| Cenobite set, latest / average | 5,900 / 11,000 | 5,890 / 10,976 |
| Six wishes and the fax | about 265,000 | 6 x (38,650 + 4,600) + 4,600 = about 264,000 |
| Last three wishes (6.3 step 3) | about 150,000 | 3 x 43,250 = about 130,000 |

## Findings

1. **Nit: section 6.3 step 3, and rule 0 in 4.1. Two wish figures still use the old bought price.** Round 28 valued Tquilla's own wishes at sale value less 10% plus a turn, about 43,000 each (6.3, "The other six"). At that price, the knife-faced, collector and attentive demons cost about 130,000, not "about 150,000". That figure is the old bought price, and it is the one Sacha sees when he answers that question. Rule 0 also says "one wish (about 50,000 ...)", against 43,000 elsewhere.
   *Fix:* in 6.3 step 3, replace "about 150,000" with "about 130,000 (about 160,000 with bought wishes)". In rule 0, replace "one wish (about 50,000;" with "one wish (about 43,000;".

2. **Nit: section 6.1, first question. "Place it" is left over from before the set to wear.** The Cenobite row now says to place every copy but one set, which stays out to wear. The first question still ends "if the quest is declined or not done by 2027-01-31, place it." Done by hand when only one set is held, for example if the Sword path was turned off, that cases the only set. Round 28 disposition 5 meant to stop exactly that.
   *Fix:* replace "place it" with "place the copies beyond one wearable set".

## Not verified

- Whether the locket accepts the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested and tests them first with the free fight.
- Whether the Choir has a lasting unlock (a trophy, a skill, a counter) that neither KoLmafia's data nor loathers.net shows. The wiki refuses automated fetches.
- Whether another owned copier with a per-monster record, such as the Chest Mimic's eggs, also counts under the goal's "any other copier" for the demons. That belongs to the completion audit, not this slot plan.
- Whether the box and the other five worksheds are still where 2.1 says. The last state capture is from 12-05, and #641's report covers the live check.
