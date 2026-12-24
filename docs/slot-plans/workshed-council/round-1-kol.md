# Round 1: KoL game rules

**Score: 7.6 / 10.** The slot rules, train set, Asdon and TakerSpace hold up. The cabinet is undervalued, and its Crimbo day order has a gap.

## What I checked

I read the KoLmafia, libram and garbo code, the game data and the price snapshot sale by sale. I reran the plan's replay scripts on the 12-17 to 12-23 logs and compared turn counters.

**Confirmed:** one change a day; 245 Meat a train step, and none during the 12-20 vein block; Barf indoor, labyrinth underground; the 11-of-20 pill rule; Asdon at 68–114 Meat a turn net; gold as the TakerSpace limit; six wishable demons, with the vibrating one `NOWISH`.

## Findings

1. **Major: the cabinet's best ordinary offers are not priced (3, 4.1).** The replay prices pills only.
   - **Wine:** the source paper lists Doc's Special Reserve Wine at 23,367, offered when the top two stat buffs tie at 6 or more (KoLmafia's code agrees). Two are about 42,000 a visit after 10% undercutting, against 18,000 shown and 22,000–24,000 for the TakerSpace. The market is thin: 94 sales in the snapshot, 92 on one day, the latest at 15,000. Even that gives about 27,000.
   - **Staged Breathitin:** ending the day with 11 paid underground fights should make both consults Breathitin: 82,500, less at most 50,500 (11 × 4,592), so at least 32,000.
   - **Fix:** add both rows, labelled untested. Try a cabinet visit first, with the TakerSpace as fallback. Cap wine sales.

2. **Major: section 5 omits what follows the mining.** On a Crimbo-first day, FantasyRealm and PirateRealm (about 29 outdoor paid fights) and `garbo.final` (Barf, indoor) can run after the labyrinth. "The record has not moved" on day B therefore holds only if all five consults were taken on day A, because the record stops at the fifth.
   - **Fix:** state that condition. Otherwise allow no paid fights above ground before day B's consult, or drop its value.

3. **Minor: the overnight timer reset is not documented.** The quoted wiki text says only "you must wait 20 adventures between receiving each item"; the reset is inferred from KoLmafia's daily preference. No turns pass overnight, so without a reset every evening-and-morning cabinet visit halves.
   - **Fix:** label it untested; add it to section 5's checks and the risks.

4. **Minor: the mining window is understated, and one check is nearly settled.** Gem piles also cost an adventure without a fight. Labyrinth turns were 348 to 623 a day on 12-18 to 12-23, so all six days qualify, not three. On 12-20 the turn counter rose by 447 (1,490,913 to 1,491,360) across exactly 447 pile and vein turns, so these turns should advance the timer.
   - **Fix:** count piles and cite this.

5. **Minor: "If it is not Breathitin, stop" wastes the change.**
   - **Fix:** take the best offer every 20 turns.

6. **Minor: tool behaviour is missing.** KoLmafia records `lastCombatEnvironments` only while the cabinet is installed, so its pill guess after an install will be wrong. garbo does handle an installed cabinet (`grabMedicine`) and could take a leftover consult in `garbo.final`.
   - **Fix:** the worker reads the live offer; add garbo to section 7.

7. **Minor: Choir figures.** "30,000–80,000 a visit" has no derivation. Three foods and three drinks a day are about 126,000 at snapshot averages or 73,000 at latest sales, and a visit spans two days, though it needs some fights in each. The 10 million trigger is unrealistic: the box tracks a Mr. Accessory (59.4 million today), its Mr. Store price.
   - **Fix:** show the sum; use another trigger, such as the box leaving the store. Keeping it boxed is still right.

8. **Nit: a short Asdon load can block the morning return.** `smmWorkshedSwitch` will not leave the Asdon below 600 turns of Observantly.
   - **Fix:** the return must not depend on fuel.

9. **Nit:** section 2 calls the evening TakerSpace delivery documented; section 8 rightly treats it as unproven.
   - **Fix:** label it untested.

## Not verified

- Wiki pages: the saved copies are error pages, so I used the source paper's quotations.
- Whether Tquilla can tie two buffs, whether TakerSpace supplies survive removal, and the 40-fight lock.
