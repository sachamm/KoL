# Round 5: KoL game rules

**Score: 9.7 / 10.** Every mechanic I could check is right or labelled untested. One hand step in section 1 can go wrong in the order given.

## What I checked

I read the plan, sources, dispositions, KoLmafia, garbo and libram excerpts, the game data, `smmWorksheds.ash` and the daily task list. I recomputed the main sums and read the 12-17 log of the last TakerSpace swap.

**Confirmed**

- **Change rule:** KoLmafia sets the flag only when a shed was already filled, and refuses a second change that day.
- **Asdon:** Driving Observantly is +50% Meat, item and booze drops. 103 Meat per effect turn, 35,000 to 60,000 a day and 74,000 to 147,000 a load all recompute.
- **TakerSpace:** an anchor bomb takes one gold and a delivery brings one, so a visit makes two.
- **Cabinet:** 11 of the last 20 paid `adventure.php` fights. Free fights are skipped and the record stops at the fifth consult. KoLmafia records only while it is installed.
- **Environments:** Barf Mountain is indoor. The Dire Warren, Menagerie Level 1, The Old Rubee Mine and the labyrinth are underground. The first two are 100% combat, and the Warren has no wanderers.
- **Crimbo test:** six pills at 35,000, less 50,000 to 57,000 and 0 to 47,000, gives 106,000 to 160,000. Nine stray paid fights can follow the 11 without losing the majority.
- **Choir:** all eight break-even rates and the 2.5 million visit total recompute. Only the vibrating demon is `NOWISH`. KoLmafia's outfit has four pieces.
- **Extrovermectin:** garbo's diet can use it, but no chewing appears in the November or December logs, so selling the stock takes nothing from the daily run.

**Round 4 dispositions 3, 4, 10 and 11** (my role's findings) are done and right.

## Findings

1. **Minor: the hand-run TakerSpace visit lacks its two timing limits (1, "What Sacha can do now").**
   - **It can block the Crimbo test.** The visit uses the change on its evening and on the next day. If the TakerSpace goes in on 12-29, the return uses the change of 12-30, and the cabinet cannot be installed that day. That is the test's last start date. Follow-up 3 says "does not clash", but section 1 does not, and neither says what a clash is.
   - **It can land after rollover.** Section 1 omits the margin given in section 4.1. An install just after rollover uses the new day's change, so the train set stays out for that whole day.
   - **Fix:** add to the bullet: "at least 15 minutes before rollover, and no later than two days before day A of the Crimbo test (so by the evening of 12-28 for a 12-30 start)".

2. **Nit: the next morning needs no hand work (1).** With `smm.workshed.target` set, the present `smmdaily` already does this. Its `route` task collects and crafts in stage 2, then `workshed` puts the train set back in stage 3 (seen on 12-17). Doing it by hand saves the train income of the 40 to 106 fights before that, about 10,000 to 26,000 Meat. A run started first is no failure, but it can cost more than the second half earns.
   - **Fix:** say "before starting `smmdaily`; if a run starts first, it does the same later, at the cost of those fights".

3. **Nit: the hand visit could be repeated (1, 10).** A TakerSpace visit depends on neither Barf fights nor the scheduler, so each further one earns about 22,000.
   - **Fix:** add "repeat on free pairs of days if it works".

I found no better use of an owned workshed that the plan misses.

## Not verified

- Wiki text beyond the quotations in `sources.md`.
- The mechanics labelled untested: steps after the nightcap, late delivery, the overnight consult wait, labyrinth rooms counting for the pill, and mining turns advancing the timer. Each has a cheap check.
- What The Dire Warren gives while its bunny is in the ice house. The plan has a check and a fallback.
- The sunglasses drop rate, and how damage taken picks the cream.
- Current stock in Hagnk's.
