# Amendment round 26: IoTM completionism

**Score: 9.9 / 10.** I would approve it with one nit left. The six owned worksheds, the two older ones left out, the Choir's three completion rows and recommendation (a) are all right. Both round 25 IoTM fixes are in the plan. Fixing one of them made the sentence on when to open the box hard to read.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. Six have item numbers above the Time-Spinner (9104): 9508 (the Asdon keyfob, "on ring" in `items.txt`), 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and the Mayo Clinic (8260) are below it. Section 2.1 matches.
- **Lasting unlocks.** `outfits.txt` 192, Hellish Leathers (`cenotat.gif`), is the mask, harness, chaps and face-knife (12404 to 12407). Outfit 172 is the Finery: hairpin, petticoats and lace collar. Both match 6.1. `smmIotmTattoos.ash` claims an outfit tattoo by itself once `questM02Artist` is `finished` and `smmTattooOutfitOwned` passes. So keeping the default keep of three for the Cenobite pieces until the claim (6.1, 6.2) is the right control. The audit still says the Mimic DNA bank is shared, so the locket is still the only lasting per-monster copier. No workshed teaches a skill or opens a zone.
- **Account, read-only.** The bells are `0000000`, both demon counters are 0, `_workshedItemUsed` is false, `questM02Artist` is `unstarted` and `smm.workshed.target` is the train set. The 12-25 session log never mentions the Choir. No Choir pause is set yet, which fits "set now" in section 1.
- **Round 25 dispositions.** I1 (#598) is in section 1 item 5, 6.1's Artist row and its two questions, and follow-up 6. I2 (the timing) is in 6.4. The other five are in the plan too: the Möbius ring in *Dress* and follow-up 8, one to three hits, the armed-morning stop in 4.1 and follow-up 9, and the stop rule and the Cenobite keep reset in 3.4 and 6.2.

| Claim | Plan | Mine (pricegun, now) |
|---|---|---|
| Box average / latest | 58.5M / 56–59M | 58,499,845 / 58,999,999 |
| Precedent boxes | 60–103M | 60.0M / 85.0M / 103.5M |
| Case average / latest | 36.9M / 33M | 36,866,234 / 33,000,000 |
| Cenobite set, latest / average | 5,900–7,600 / 11,000 | 5,890–7,558 / 10,977 |
| Pet rock, recent / average | 30,650 / about 18,000 | 30,655 / 17,994 |
| Wish average (ceiling) | 42,946 (47,200) | 42,320 (46,550) |

The wish average has eased since 12-25. 6.3 already says to reprice before each wish, so this is not a finding.

## Findings

1. **Nit: section 6.4, *Options*. The sentence on when to open the box is now hard to follow.** It reads: "Open it only on an evening before a morning with someone at the keyboard that already meets the visit conditions of section 4.1 (rule 0) and the timing below, then install it at once and, until the labyrinth closes, the evening is neither the day before a Crimbo test day nor the last evening before ordinary days ... and do the block the next morning." Three things are wrong. "That already meets" could refer to the morning, not the evening. "The timing below" points ahead to a timing rule that sits later in this same sentence. And the labyrinth condition comes after the action ("install it at once"). Opening is the only step that cannot be undone, so the condition must be clear. Follow-up 7 has the right order already.
   *Fix:* "Open it only on an evening that meets the visit conditions of section 4.1 (rule 0) and comes before a morning with someone at the keyboard. Until the labyrinth closes, it must also not be the evening before a Crimbo test day or the last evening before ordinary days, which the Asdon load keeps (section 1). Then install it at once and do the block the next morning."

## Not verified

- Whether the locket takes the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested and tests them first with the free fight.
- Whether the Choir has a lasting unlock that neither KoLmafia's data nor loathers.net shows. The wiki refuses automated fetches.
- Whether opening the box works after the nightcap. Section 2 lists installing as untested but not opening. If opening is refused, nothing is lost.
- Whether the box and the two Choir foods are still held. #641 covers the live check.
