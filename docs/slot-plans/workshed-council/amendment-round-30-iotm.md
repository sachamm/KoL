# Amendment round 30: IoTM completionism

**Score: 9.9 / 10.** I approve, with one nit. The six owned worksheds, the two older ones left out, the Choir's three completion rows and recommendation (a) are right, and round 29's fixes are in the plan. One stale instruction outside the plan could still undo the four-demon exclusion.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. In `items.txt`, 9104 is the Time-Spinner. The six workshed items above it are 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and the Mayo Clinic (8260) are below it. The plan's 2.1, `amendment-sources.md` and `smmOwnership.ash` (#641's package map) agree.
- **Choir data.** Monsters 2547 to 2553 are the seven demons. Only the vibrating demon is `NOWISH`, none is `NOCOPY`, and the knife-faced demon's cap is 10,000. Outfit 192, Hellish Leathers, is the mask, harness, chaps and face-knife, all `t,d`. The opened Choir (12397) and the sunglasses (12414) are untradeable; the box (12396) and the case (12453) trade. 6.1, 6.4 and 3.4 match.
- **Completion rows.** For the Choir: opened, the seven demons in the locket (or on the refusal list), and the Cenobite Tattoo. 6.1, 6.4, rule 0 and follow-ups 6, 7 and 10 cover all three. The TakerSpace rows (pet rock, Finery tattoo, the parrot and jolly roger done) stand. The 12-05 state shows no Golden Pet Rock familiar and 29 pet rocks in the case. The audit still says the Mimic DNA bank is shared, not a personal collection, so the locket is the only copier here.
- **Account, read-only.** The bells read `0000000`, both demon counters are 0, `_workshedItemUsed` is false, `questM02Artist` is `unstarted` and the Sword's target is still 733. The 12-25 log shows no workshed change and no box use. No Choir pause, keep or completion setting is set yet.
- **Merged code.** `kSmmMuseumPauseDefaults` sets `buy` for 12398 to 12413. It has no entry for 12396 or 12453, which is why 6.2 sets those two by hand. The exclusion's default is the seven demons. Its help text, the `completion.read` row (line 1720) and `docs/daily-script.md` still say `none` under (b) and (d), and follow-up 6 corrects all three.
- **Round 29 dispositions.** All seven are in the plan: rule 0 at 43,000, 6.3 step 3 at 130,000, follow-up 1 at 12,000 to 22,000, 6.1's first question, the #659 defaults in 1, 3.4, 6.2 and follow-up 1, and the decline in `smmWorkshedReady`.
- **Issues.** #598, #614, #615 and #646 to #648 are open. #641's code is merged (PR #650); only its live check waits.

| Claim | Plan | Mine (pricegun, read today) |
|---|---|---|
| Box latest | 59.0M | 58,999,999 (12-24) |
| Case latest | 33M | 33,000,000 (12-25) |
| Cenobite set, latest | 5,900 | 507 + 1,994 + 394 + 2,995 = 5,890 |
| Precedent boxes | 60 to 103M | 60.0M, 85.0M, 103.5M (averages) |
| Pet rock latest | 100-Meat sales on 12-24 | 100 (12-24) |

## Findings

1. **Nit: the closing paragraph of section 10, with follow-ups 7 and 10. #648's last comment still tells Sacha to set the exclusion to `none` under (b) or (d).** The comment says: "For Sacha: under box answers (b) or (d), set `smm.daily.completionLocketExclude` to `none`." That is a fourth copy of the instruction that follow-ups 7 and 10 replace with the four-demon list. Follow-up 6 corrects the other three. The closing paragraph only says #646 to #648 "are refreshed". If Sacha answers (b) or (d) and follows the comment, `completion.fax` could fax the knife-faced demon with only the locket on, after a check for just a third of maximum HP. It could also fight the overdressed, abdominous or boozehound demon without the item drop and Feel Envy that 6.3 requires.
   *Fix:* in the closing paragraph, after "and #646 to #648 are refreshed from follow-ups 8 to 10", add: "; #648 also gets a comment that its instruction to set `smm.daily.completionLocketExclude` to `none` under (b) or (d) is replaced by follow-up 7's `overdressed demon|abdominous demon|boozehound demon|knife-faced demon`".

## Not verified

- Whether the locket accepts the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested and checks them first with the free fight.
- Whether the Choir has a lasting unlock (a trophy, a skill, a counter) that neither KoLmafia's data nor loathers.net shows. The wiki refuses automated fetches.
- That outfit tattoos need the Pretentious Artist quest. This is settled in earlier rounds and the garden plan, and I did not re-derive it.
- Whether the box and the other five worksheds are still where 2.1 says. The last state capture is from 12-05, and #641's live check covers it.
