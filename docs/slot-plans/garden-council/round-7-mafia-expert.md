# Garden slot plan, round 7: KoLmafia/ASH expert

Score: 9.8/10

The garden part of the plan can be built as written, and all four of my round 6 findings are fixed in the text. Both findings below concern F9, which is new in this revision. F9 names a real fault, but its rule misses the dearest case in the logs, and nothing repairs the places already left open.

Line numbers are from this worktree (`2940f25`). garbo was read again at `bb3bf55`. I checked the session logs from 12-10 to 12-23.

## Findings

### P2

**1. F9's rule would not have closed the dearest gap the fault left open (F9). Deduction 0.1.**

- **Evidence.**
  - F9 says to "move only what the purchase counted". The purchase counts owned copies minus the operating keep (`smmMuseumStock`, `smmMuseumPolicy.ash:104`).
  - The deposit subtracts the same keep again, but from the inventory alone (`smmMuseumDepositAmount`, `:164`). So a single copy in storage or the closet counts as nothing before the purchase, and the step still holds back one of the copies it just bought.
  - This happened with the purchase that set c\* to 3.58M on 12-23. The log shows one copy fewer deposited than bought, and the case one short of top ten. c\* was still recorded, which happens only if the code counts no copy as missing (`smmSpendPlacePrice`). That fits exactly one copy held outside the inventory.
- **Effect.** By F9's wording there is nothing to move here, so the place stays open after a whole-gap purchase. F9's test ("a gap covered partly from storage") would pass and not show it. c\* is also recorded for a place that was not reached.
- **Fix.** State F9 by its result. After a whole-gap purchase, the case reaches the milestone, and the operating keep is met from closet and storage copies first. In code: move the smaller of (milestone minus case) and (all loose copies minus keep). Record c\* only when the case itself holds the milestone. Add a test: keep 1, one copy in storage, whole gap bought; the case reaches top ten.

### P3

**2. Places the fault has already left open stay open (F9, F0). Deduction 0.1.**

- **Evidence.**
  - I matched each purchase that set c\* from 12-10 to 12-23 with the day's last `Museum: confirmed case` line. In 20 of 64 the case was still short of the milestone that had been paid for, by the stored thresholds. In 18 of those 20, every bought copy was deposited, so the missing ones are owned copies outside the inventory.
  - The portfolio will not come back to them. It counts those copies as stock, so the gap is 0 and the item is no longer a candidate (`smmSpendTenGap`, `smmSpend.ash:948`).
  - F0 step 5 repairs only the nine rocks. F9 changes only later purchases.
- **Effect.** Museum places that are already paid for, and need no more Meat, stay unfilled.
- **Fix.** Add one step to F9: list the ranked, unpaused items whose case is below a milestone that case plus loose copies would reach, and that the portfolio has bought. Close those once, moving exact counts as F0 step 5 does. This is still not a sweep of storage.

**Note, no deduction.** F9 and F3 both use "the `dc` transfer helper". It is in `dc.ash`, which imports `smmSpend.ash`, so the spending step cannot simply import it back. Move the helper to a shared file such as `smmMuseumPolicy.ash` first. An implementer will find this at once.

## Round 6 findings, checked

| Round 6 finding | Result |
|---|---|
| 1. Listing refuses colossals | Fixed. F3 has its own rule and a test with two sales in 14 days. The steady-market check is still as I described it (`smmDailyPolicy.ash:250`). |
| 2. Outdated baseline and market share | Fixed. The default is 15% (`smmDailyPolicy.ash:227`) and no setting on the account overrides it. |
| 3. Breakdown has no place or switch | Fixed. One setting, needing both approval and F3, and the worker runs right after the pick. |
| 4. Guards live in KoLUtils | Fixed in F7 and section 8. Both override settings exist there. |

## What holds up

- **garbo (2.1).** `canSwapGarden`, `setupGarden`, `restoreGarden` and the rose tasks match the text. Setting `_garbo_blackRoseFightsDone` and `_garbo_roseGardenLooted` skips every garbo step that plants the rose, including the refresh that would stop with an error. Both settings also appear in the account's own logs, so the installed garbo uses them.
- **Task wiring.** The three `garden.close` conditions can all be read from existing functions. `close.outfit` already uses the same "is `goodnight` done" test. The teardown and capacity lists are the right two. Every garbo start, including the overdrunk one, goes through `smmDTGarboRunFor`.
- **Order of the day.** On a Crimbo day the grinds and `route.paid` move behind the labyrinth. Putting `smmGardenEnsureGrass()` inside the functions covers that, as the plan says.
- **State.** Settings that start with an underscore reset at rollover, so the harvest marker and the swap count need no cleanup. A finished `garden.open` stays finished after `garden.close` plants rock.
- **Recovery.** The interrupted-route repair is still in `smmIRPrepareRoute`, outside `smmIRRunPlan`, so F1's shared begin/end pair is needed and is correctly described.
- **5.2's new level rules.** I walked them for levels 1 to 11 with breakdowns off and on. Each case gives one action, and the order of the rules matters where the plan says it does. The function needs only the level, the open gaps, the slab count and whether a colossal is held.
- **F8.** Every automatic deposit of garden items goes through `smmMuseumDepositAmount`. The other direct deposits are `dc`, by hand, and the Crimbo close, for its own items. One setting for F8 and #579 is right.
- **F0.** The `dc`, `pull` and `display put` commands exist in the form given. Exact counts are right for the rocks, because `dc addall` would move every spare copy.
- **c\* in F7.** The last seven buying days in the logs give a median of about 87k, and two more dear days would lift it to about 2.8M. Both figures are right.
- **Ledger.** `close.report` already takes one snapshot of the day's session log, which the parser can share. The income code already reads the store log.
