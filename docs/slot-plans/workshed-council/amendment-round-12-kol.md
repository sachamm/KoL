# Amendment round 12: KoL game rules

**Score: 9.9 / 10.** I would approve with nits only. Every game rule the amendment relies on matches KoLmafia's code and data and the loathers.net analysis. The round 11 fixes are in the plan as worded.

## What I checked

- **KoLmafia `main`, read today.** The head is still `02f3e33b92`. `HellsBellChoirManager` sorts a zone's monsters by the MD5 of `hellsbells:<zone>:<monster>` and takes the left four bits `mod` the count. So a one-monster zone always gives its one monster. `HellsBellsCommand` accepts `familiar vibrating`, keeps the current passive when it gets only a demon, sends nothing when the setting already matches, and reads a non-binary setting as `0000000`. `ApiRequest` copies the status field `hellsbells` into the setting unchecked. Section 4.1's check for seven binary digits covers that.
- **Locket.** In `FightRequest`, "warm light" and "already a photo" both record the monster, and "too painful" is only logged. This matches 3.4 and follow-up 8.
- **Demon counters.** `_vibratingDemonsDefeated` and `_hellsBellChoirDemonsDefeated` go up by monster name, whatever the source, as section 9 says.
- **Data.** In `monsters.txt` all seven demons have `Scale: 0`, `Init: -10000` and phylum demon, with no Meat. The knife-faced demon's cap is 10,000 and the others' 250. Only the vibrating demon is `NOWISH`. Foods and drinks are c30, equipment 10 and 5, and the case c0. In `combats.txt`, Noob Cave has only the crate and The Dire Warren only the bunny, both at 100. Noob Cave has no `nowander` flag. In `outfits.txt`, Hellish Leathers (`cenotat.gif`) is the mask, harness, chaps and face-knife.
- **loathers.net, read today.** It confirms natural encounters only, the 66 cap, 7 free vibrating demons, three foods and three drinks a day, yellow rays on the overdressed demon, and that the base monster cannot be banished. Its hardcore warning about attentive demons is about the case being useless in a run, not about danger.
- **Read-only state.** Bells `0000000`, `_workshedItemUsed` false, `_feelEnvyUsed` and `_genieFightsUsed` 0. Only the bunny is banished (ice house). No Digitize, habitat, VHS or Gregarious charges are pending. The habitat and Digitize counters are daily, so a morning block starts with them clear.
- **Arithmetic.**

| Figure | Plan | Mine |
|---|---|---|
| Barf picks: 1000 / 1001 | angry / family | 8 mod 3 = 2 (angry), 9 mod 3 = 0 (family) |
| c30 certain at | +234% | 30% × 3.34 = 100.2% |
| Block goods | about 111,000 | 46,966 + 33,000 + 30,934 = 110,900 |
| Overdressed at +234% | about 5,650 | 970 + 4,681 = 5,651 |
| Wishes against the block | at least 225,000 | 289,900 − 62,000 = 227,900 |
| Case rate, morning, 38.6M | 1 in 7,100 to 7,200 | 1 in 7,116 to 7,217 |

## Findings

1. **Nit, 3.4 *Safety*.** The text says the knife-faced demon "has at most about 7,500 HP". That is KoLmafia's model. loathers.net says it can scale "up to 10,000 attack, defense, and HP". Either way, one landed hit of 33,000 or more kills it, so nothing else changes. *Fix:* "has at most about 7,500 HP by KoLmafia's model (loathers.net says up to 10,000)".

2. **Nit, 3.4 *Extra overdressed fights*.** The round 11 insertion "(or, if the locket refused all four of the first, those four did)" is followed by "(each a demon, the vibrating demon free and the other six each a paid turn ...)". The second bracket does not fit the four-fight case. The stop "at the 66 cap (59 after the block's seven)" is 62 after four. *Fix:* "... the vibrating demon free and each other one a paid turn ..." and "(59 after the block's seven, 62 after four)".

3. **Nit, 3.4 *Extra overdressed fights*.** "About 6,500 (4,900 plus a 25% allowance ...)": 4,900 plus 25% is 6,125. The 6,500 is 4,900 ÷ 0.75, which means goods that still cover 4,900 after a 25% cut. *Fix:* "while the next fight's goods, less 25% for the easing prices ..., still exceed about 4,900 (goods of about 6,500)".

4. **Nit, section 10, follow-up 1.** The round 11 addition repeats itself: "set to 1, as in 6.2, as in 6.2." *Fix:* delete the second "as in 6.2".

## Not verified

- These are labelled untested, and the block settles them: whether the locket accepts the demons, whether every encounter in a one-monster zone becomes the demon, whether locket repeats drop the conditional foods and drinks, whether the bells survive removal, and whether installing, fuelling, driving and setting the bells work after the nightcap. I found no KoLmafia text that refuses driving the Asdon while overdrunk. The plan's fallback covers a refusal.
- Whether the 10-Meat bell is flat or raised by Meat drop. "Never the keeper" holds either way.
- Whether a phylum banish of demons would block replacement (`banishedPhyla` is empty, and the two-crate stop caps the cost), whether the game's 66 cap counts the free vibrating demon, and whether a free kill works on a demon.
- Whether Crimbo 2026 has wanderers in ordinary zones. A wanderer in Noob Cave is not a miss, so each one costs a paid turn. The morning's counters are clear, so I expect few.
- OnlyFax's lists, and the wiki (it refuses automated fetches).
