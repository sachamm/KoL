# Round 4: KoLmafia and ASH automation

**Score: 9.6 / 10.** The scheduler, load, visits and Crimbo test can be built and run as described. One restart case is missing. The other finding is a nit for the follow-up issues.

## Checked

- **Code:** `smmWorksheds.ash`, the `smmdaily` engine (preflight, run-start hook, step checks, halt, teardown), the task list, the Asdon helpers in KoLUtils, `smmUnrestricted.ash`, the TakerSpace worker, and the KoLmafia, garbo and libram excerpts.
- **Logs:** the daily journals for 12-01 to 12-23, and the session logs around workshed use.

**Confirmed**

- **Run order:** the hook runs before the first task for every selector, and never on a dry run.
- **Change flag:** KoLmafia sets `_workshedItemUsed` only when it replaces an appliance, and refuses another change that day.
- **Evenings:** `goodnight` finished on 13 of 23 days. On 12-11 that was about a minute before rollover, so 12 evenings qualify, as section 3.4 says.
- **Pill record:** KoLmafia records only paid `adventure.php` fights, only with the cabinet installed, and stops at the fifth consult.
- **The Dire Warren:** underground, 100% combat, no wanderers.
- **Train position:** it moves only on the train's own fight message, so days without the train set do not disturb it.
- **garbo:** without `workshed=` it has no next workshed and never swaps. It would still drive the Asdon or take consults.
- **Halt:** `smm.daily.halt = garbo` ends the run before the labyrinth and the grinds moved behind it. When the day is resumed, stage 3 skips because the change is used.

**Round 3 dispositions** in my area (3, 9 and 11) are in the plan and right.

## Findings

1. **Minor: a visit interrupted on day A cannot be finished (4.1).**
   - Suppose the run stops after the Asdon is installed but before it is loaded. A rerun that evening finds today's change used, so the return does "nothing: the visitor is tonight's".
   - The evening install does not act either, because it requires "today's change is unused and the train set is installed".
   - On day B the return "never buys fuel, never drives" and puts the train set back. Two days' changes are spent and nothing is loaded.
   - The cabinet loses its day A consult in the same way. The TakerSpace mostly recovers, because the morning harvest can craft.
   - This is a realistic case: on five December days (12-03, 08, 10, 12 and 16) the journal shows `goodnight` starting and never ending, right before the point where the install would come.
   - *Fix:* add to 4.1: "If the visitor is installed and tonight's visit is unfinished in the ledger, a rerun on the same game day resumes it (load to the target, or take the harvest) under the same time and allowance checks. It needs no change." Record the target and the stage reached before the install.

2. **Nit, for follow-ups 3 and 4: two existing helpers do not fit the rules in 4.1.**
   - **Loading:** `fueled_asdonmartin` asserts or aborts when a purchase or a fuel request fails. `smmDRunTask` does not catch an abort, so the run would end before the remaining closing tasks. The plan says a failed visit is only a warning, but names this problem only for the morning return. *Fix:* say in follow-up 4 that the evening load needs its own loader, which stops softly.
   - **Leaving a choice:** `smmDSafeExitOption` leaves non-party choices only by an option with a recognised exit label. Adding 1455, 1485 and 1537 to the list may therefore not be enough. *Fix:* say in follow-up 3 to leave them by visiting `main.php`, as `smmIRWalkAway` and garbo already do.

## Not verified

- The mechanics the plan labels untested: installing, fuelling, driving and consulting after the nightcap; a late delivery; the overnight consult reset; labyrinth rooms and the pill. Each has a cheap check and a fallback.
- Whether TakerSpace supplies survive removal. The plan crafts in both halves, so little depends on it.
- Whether the game limits stored fuel or the length of a driving effect. I found no limit in the code, and the first load would show it.
- Prices, ranks and holdings.
