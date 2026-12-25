# Amendment round 27: IoTM completionism

**Score: 9.8 / 10.** I would approve it after one minor fix. The six owned worksheds, the two older ones left out, the Choir's completion rows and recommendation (a) are right, and all seven round 26 fixes are in the plan. One step cases the last Hellish Leathers set. Two follow-ups also point at each other inexactly.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. Six have item numbers above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and the Mayo Clinic (8260) are below it. Section 2.1 matches.
- **Choir data.** In `monsters.txt` (2547 to 2553), only the vibrating demon is `NOWISH`, and none is `NOCOPY`. `outfits.txt` 192, Hellish Leathers, is the mask, harness, chaps and face-knife. In `modifiers.txt` the six other accessories only change the avatar, as 6.2 says. The outfit gives Familiar Experience +6. The three base pieces carry real stats (+66 HP or MP, +66% weapon or spell damage, +6 ML and so on). The "Hellish tattoo" item (12426) is a Crimbo 2026 item, not the Cenobite Tattoo.
- **Account, read-only.** The bells are `0000000`, both demon counters are 0, `_workshedItemUsed` is false, `questM02Artist` is `unstarted`, `questDoctorBag` is `step1` and the Sword's target is monster 733 (urchin urchin). The 12-25 session log never mentions the Choir.
- **Merged #652 code.** `smmLocketRefusals.ash` defaults the exclusion to the seven demons. Three texts still say `none` under (b) and (d): the help text (`smmCompletion.ash` line 42), the `completion.read` row (line 1653) and `docs/daily-script.md` line 216.
- **Round 26 dispositions.** All seven are in the plan: the merged exclusion in 6.3, 7 and follow-ups 6 and 10, #590 and #641 in 2.1 and 6.2, the armed-morning stop in 4.1, the labyrinth Sword caveat, the 6.4 sentences, `questDoctorBag`, and the unopened case in 6.1.

| Claim | Plan | Mine (pricegun, now) |
|---|---|---|
| Box average / latest | 58.5M / 56–59M | 58,499,845 / 58,999,999 |
| Case average | 36.9M | 36,866,234 |
| Cenobite set, average | about 11,000 | 10,976 |

## Findings

1. **Minor: sections 6.2 and 6.1. After the tattoo is claimed, every Hellish Leathers set goes into the case.** 6.2 says that once the tattoo is claimed, set `smm.IR.keepItem` to 0 for 12404 to 12407. The pause paragraph repeats it. With a keep of 0 and gaps open, the route places every copy, and nothing is left to wear. The outfit gives +6 familiar experience a fight (`modifiers.txt`). This repository spends familiar experience (`smmYeti.ash`, the Cooler Yeti). loathers.net also says the Prismatic Beret "really, really wants" the 66-power pieces. The goal says "prepared" means ready to use at full strength on any day without further setup. A set bought back later would cost about 6,000 to 11,000.
   *Fix:* in 6.2, both places, replace "0 for the mask, harness, chaps and face-knife (12404 to 12407)" with "1 for the mask, harness, chaps and face-knife (12404 to 12407), so one wearable set stays out of the case (its outfit gives +6 familiar experience)". In 6.1's Cenobite row add: "Keep one set out of the case after the claim."

2. **Nit: follow-ups 6 and 10. They name different lines to correct.** Follow-up 6 names the help text and `docs/daily-script.md`. Follow-up 10 says "#652's help text and `completion.read` row ... those two lines are corrected under follow-up 6". Three texts say `none`, as listed above.
   *Fix:* in both follow-ups, name all three: the help text (`smmCompletion.ash`), the `completion.read` exclusion row (`smmCompletion.ash`) and the exclusion paragraph of `docs/daily-script.md`.

3. **Nit: follow-up 7. It does not do what follow-up 6 says it does.** Follow-up 6 says "Sacha sets follow-up 10's exclusion from the same answer (follow-up 7)". But follow-up 7 never mentions the exclusion, and it sets `smm.completion.choirBox` only under (a). The default of seven is safe, so nothing goes wrong. It is only a dangling reference.
   *Fix:* in follow-up 7 add: "Under every answer, set `smm.completion.choirBox` (`open`, `keep`, `decide` or `sell`). Under (b) or (d), also set `smm.daily.completionLocketExclude` to `overdressed demon|abdominous demon|boozehound demon` (follow-up 10). Under (a) and (c), leave its default."

## Not verified

- Whether the locket takes the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested and tests them first with the free fight.
- How much the Hellish pieces widen the Prismatic Beret's busking. loathers.net does not give figures.
- Whether the Choir has a lasting unlock that neither KoLmafia's data nor loathers.net shows. The wiki refuses automated fetches.
- Whether the box and the two Choir foods are still held. The last state capture is from 12-05, and #641 covers the live check.
