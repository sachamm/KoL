# Amendment round 10: Museum and Display Case

**Score: 9.7 / 10.** I would approve after one minor fix. All four round 9 Museum dispositions are in the plan and correct, and every collection figure I recomputed holds. One gap remains. Most of the extra overdressed fights' copies have no stated way into the case, because the route places only items with a stored rank, and the daily close will not look these items up.

## What I checked

- Round 9 dispositions 12 to 15. 6.2 and 6.3 step 2 now give the same stopping rule. *Return* now treats the block's copy as the second. "#2 to #7" and "about two weeks" are fixed. 6.1 has the listing guard for the case. All four are applied.
- Pricegun (snapshot of 12-24 23:56 UTC, the plan's own) for 12396 to 12414 and 12453. museum.loathers.net for the box, the opened Choir, the case, the sunglasses, Manhabbadon and the harness.
- Code: `smmIRGenerateMuseumDeposits` (deposits only items with a stored rank or a hold), `smmMuseumRetainGains`, `smmMuseumKeep` and `saveAmount` (keep 1, or 3 for equipment; `smm.dcSaveAmount` unset), `smmMuseumSpareCopies` (the diet eats no unranked copy), `smmDTMuseumReport`, and the target-register consumers, which take only untradeable or named targets, so the sunglasses line pursues nothing.
- Rank store `smm-museum-ranks-2771003.txt`: of 12396 to 12414 and 12453, only Sheolive bread and Manhabbadon have a stored rank. Session logs to 12-24: one of each acquired, none used. No `museumPause` or `keepItem` is set yet.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,895 / 168,079 |
| Feel Envy, all ten pieces | 30,900 | 30,929 |
| One overdressed fight at +800% | 15,200 | 15,223 |
| Food and drink sales, 12-22 to 12-24 | 11 or 12 | 11 |
| Equipment sales a day, same days | 5 to 7 | 5.7 to 6.7 (four lists capped at 20) |
| Box sales, 12-22 to 12-24 | 13, 56M to 59M | 13, 56.7M to 59.0M |
| Box as milestones at 1.79M | 29 to 33 | 29.4 to 32.7 |
| Sunglasses rate at 38.6M, keeper / visit | 4,710–5,180 / 7,100–7,200 | 4,709–5,178 / 7,116–7,217 |

## Findings

1. **Minor, 3.4 *Finish* and 6.2 (two-copy bullet).** At +800%, 30 to 60 extra fights give about 13 to 27 of each accessory and 27 to 54 of each base piece. That stock is the +175,000. Hand placement covers one accessory each. Section 6.2 says "the route still places repeat copies toward them". But the route deposits only items with a stored rank, and none of the ten pieces has one. The close looks up at most `museumVerifyLookups` (10) items a day. On 12-20 to 12-24 it looked up 9 or 10 of 220 to 329 changed items, always the lowest item numbers ([8] spices to [243] grapefruit). So the Choir items (12398 and up) are never reached. Ranks would come only from the route's first overdressed repeat (`smmMuseumRetainGains`). For the foods and drinks they would come only once model rows exist. Until then the copies sit in inventory. Nothing is lost, but the Museum gain waits on the route's choice. *Fix (3.4 *Finish*, after "place the block's copies by hand"):* "If the extra fights ran, place two of each accessory except the face-knife by hand (`display put 2`). Place two of each Cenobite piece too, keeping at least one of each for the tattoo. Then run `dc refresh <item>` for each of the 16 products. This is safe while they are paused, and the route then places the rest toward first place plus the buffer, keeping three."
2. **Nit, 6.2 ("the pause above is what makes a stored rank harmless").** For the box, the pause stops only buying, as 6.2 itself says of the case. What stops a deposit is the default keep of one (`saveAmount`, with `smm.dcSaveAmount` unset) against the one box held. *Fix:* "The pause stops buying, and the route's keep of one stops it placing the single box; also set `smm.IR.keepItem.12396` to 1, as for 12397, so a change to the default keep cannot case it."
3. **Nit, 6.4 *Selling it* and option (d).** The box has no listing guard, though the case has one and a low listing cannot be undone. No script would list it, since it is one copy short of any buffer. *Fix:* add "list it by hand at or near its latest sales, never under 90% of pricegun's average without Sacha's yes, and never with the scripts' undercut functions".

## Not verified

- How the wiki shows ties. Its pages refuse automated fetches.
- Holdings since 12-24, including whether the 12-06 Manhabbadon and 12-10 Sheolive bread are still held.
- Whether garbo or KoLmafia itself ever uses, autosells or mallsells a case or Choir equipment. Nothing in this repository does.
- Equipment sale counts before 12-22. Pricegun returns only the last 20 sales an item.
