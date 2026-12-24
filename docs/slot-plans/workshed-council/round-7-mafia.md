# Round 7: KoLmafia and ASH automation

**Score: 9.5 / 10.** The scheduler, visits and Crimbo test can be built and run as described. Two small gaps and a nit remain.

## Checked

- **Code:** the run engine, task list, legacy tasks, `good_night`, workshed module, IoTM route, Museum policy, spending step, scheduled runner and Asdon helpers, plus the KoLmafia, garbo and libram excerpts.
- **Logs:** daily journals and the spending lines in the session logs, 12-01 to 12-23.
- I read the dispositions and the round 6 KoLmafia paper while still checking code, before settling my findings.

**Confirmed**

- **Return:** the run-start hook runs before the first task for every selector, including `smmdaily run garbo`, and not on a dry run.
- **Restart after an evening install:** the change is used, so stage 3 skips and the visitor stays.
- **Overdrunk tasks:** the fax, Time-Spinner, locket and excess-turn fights all come before `goodnight`, and `goodnight` can fight too.
- **Crimbo day A:** `smm.daily.halt = garbo` stops before the labyrinth and before the grinds moved behind it. The runner does not resume after it, and the next run does those tasks.
- **Dire Warren and Menagerie Level 1:** underground and 100% combat.

**Round 6 dispositions** in my area: row 7 is done and right. Row 1 is done, but see finding 2.

## Findings

1. **Minor: placing the Asdon load after `goodnight` does not protect its allowance (follow-up 4).**
   - `good_night()` calls `smmSpendRun()` itself (`scripts/smmUnrestricted.ash`, line 8553). That is the same step as `close.spend`, with the same allowance, so a load between the two comes after the first round of buying.
   - *Logs:* during `goodnight` on 12-05 the allowance fell from about 2.08 million to 92,000, and it was 0 when `close.spend` began. On 12-03 it fell from about 4.25 million to 275,000 or less.
   - *Effect:* on a day like 12-05 the 1,200-turn allowance test fails and the Asdon visit is lost.
   - *Fix:* in follow-up 4, write "quote the load before `goodnight` and hold that amount back from `smmSpendBudget()` until the load has run or the evening is ruled out".

2. **Minor: the selling instructions do not match the scripts (section 6.2, follow-ups 1 and 5).**
   - *Breathitin:* `smm.IR.keepItem` also limits sales. `smmSpendSurplus` subtracts the same reserve, so a value above the number held stops the scripts from listing any. Breathitin does not need it: the case already meets the 182 target, so the route leaves it alone. At the default reserve, the spending step can list inventory copies at the 15% pace by itself.
   - *Extrovermectin, Special Reserve Wine, candy and anti-burn cream:* the spending step lists only copies beyond the #1 target, so it never sells these.
   - *`smmMuseumSaleQuantity`:* rule 2 cites it as existing behaviour, but no script defines it. Only `docs/collection-objective.md` still names it.
   - *Effect:* following 6.2 literally blocks the scripted sale of the plan's largest item (about 5.5 million). Nothing then sells the rest unless Sacha lists it.
   - *Fix:*
     - Exempt Breathitin from the raised reserve. Pull it in batches and let the spending step list it, after rechecking the leader.
     - Say that goods short of #1 are listed by hand until follow-up 5 adds a lister that protects the top-ten count.
     - Drop the function name.

3. **Nit: a small first Asdon load needs its own warning (section 1, step 4).**
   - Step 3's "if a run starts first, it does this itself" holds for the TakerSpace, and for an Asdon load of 600 turns or more. After one trial drive (30 turns), today's switch first buys fuel for about 20 more drives, roughly 740 fuel. If fuelling fails, the helper aborts the run and the Asdon stays in.
   - *Fix:* add "if the trial stops short, put the train set back by hand before any `smmdaily` run".

## Not verified

- The mechanics labelled untested. Each has a check and a fallback.
- Which purchases inside `goodnight` used the allowance.
- That the spending step would pick Breathitin on a given evening. It looks up a limited number of items per run.
- Current stock, prices and ranks.
