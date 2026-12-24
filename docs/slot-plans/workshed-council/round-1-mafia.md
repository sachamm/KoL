# Round 1: KoLmafia and ASH automation

**Score: 7.3 / 10.** The keeper-plus-visit design can be built, but four parts would fail or mislead as written.

## Checked

- The workshed, daily, route and metrics scripts, `good_night()`, KoLUtils' Asdon helpers, and the KoLmafia, garbo and libram excerpts.
- Session logs, recounted: 580–818 fights on full December days before the labyrinth, 1,999 train steps from 12-17 to 12-23.
- Confirmed: `_workshedItemUsed` works as described, `workshed=` is refused, login collects a TakerSpace delivery, and the spending allowance is ample.

## Findings

1. **Major: the existing switch is unsafe as the morning return.**
   - Leaving the Asdon, `smmWorkshedSwitch` demands 600 turns of Observantly and buys fuel to get there. After a short load it returns false, or `fuelAsdonMartin` aborts the run, and the Asdon stays in.
   - Leaving the TakerSpace, it collects but never crafts. The crafting worker runs in `route` and `nightcap.before`, both outside the visit.
   - *Fix:* specify a return that never buys, drives or aborts: harvest if possible, then always install the train set. Craft in both halves of the visit.

2. **Major: the scheduler's places in the day are wrong.**
   - "After the overdrunk fights, before the rollover outfit" is not a gap. `good_night()` dresses first, then runs `burnFreeCombats` and `burnInstaKills`; fights followed its start on 12-03 and 12-23.
   - A first *task* is skipped by `smmdaily run garbo` or any other selector.
   - An install that lands after rollover spends day B's change, so the return is refused all day.
   - *Fix:* install once `goodnight` is done, with a minimum time to rollover and an epoch check. Put the return in the run-start hook (`smmDTRunStart`), decided from `get_workshed()`. A day without `goodnight` (5 of 23 in December) gets no visit.

3. **Major: section 5 cannot run with today's scripts, and it is the urgent item.**
   - `crimbo.labyrinth` waits for garbo, so day B's "mine first" is blocked. It takes veins before rooms and never pauses for a consult.
   - Day A is not free: on 12-23, 90 fights came after the first vein (about 22,000 Meat). Paid realm and Barf fights can follow mining too, so the pill record holds overnight only if all five consults were used.
   - *Fix:* write a manual or one-off script procedure with exact commands, count that loss, and make "all five taken" a condition for day B.

4. **Major: the Asdon test cannot detect its threshold.** Meat per Barf fight, by my count for 11-30 to 12-15, averages 4,530 with a standard deviation of 422. Three days against three gives a standard error near 340; the pass mark is 60. *Fix:* compare `meat_drop_modifier()` with and without the effect, then multiply by 250 base Meat and logged Barf fights.

5. **Minor: KoLmafia does not record the pill's history while the cabinet is out.** `trackEnvironment` returns early, and the live preference is still 20 x's. *Fix:* say so in section 2; count paid fights from the log and trust only the offer page.

6. **Minor: the fuel helper does not support issue 3.** `bestAsdonFuel` only considers food and booze already in inventory and makes no bread. *Fix:* name the fuel, with a price cap and a partial-load result.

7. **Minor: new metrics columns need a migration.** The ledger requires exactly 36 columns and refuses files it cannot validate, so recording would stop. *Fix:* a converted schema v2 or a separate visit ledger. Train Meat must be parsed from the log.

8. **Minor: garbo acts on a visitor left installed.** It fuels and drives the Asdon, and consults the cabinet. *Fix:* add this to section 8.

9. **Minor: the cabinet visit counts pills only.** Special Reserve Wine is priced at 23,367, against 8,968 for Extrovermectin, and is offered when the top two stat buffs tie at 6 or more. *Fix:* read all five offers; this untested upside could change the default visitor.

10. **Nit:** "up to 60 fights" before stage 3 is low; full days had 40 to 106 before `route.paid`.

## Not verified

- Wiki rules: the saved wiki files are all 403 error pages.
- Supplies surviving removal, the overnight consult reset, whether labyrinth rooms (`crimbo26.php`) count for the pill, and prices.
