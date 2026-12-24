# Round 4, reviewer 4: Museum and collection

**Score: 9.7 / 10**

The Museum analysis is right, and I would act on every decision. One of the "do now" commands does not do what the plan says.

## Must fix

**1. `dc addall` itself stores the kit ranking (-0.3).** Section 1 keeps the kit ranking unstored so that `smmSpend` cannot buy kits. But both `dc` lines store it, the dry run included.

- **Evidence.** In `scripts/dc.ash`, `addall` ends with `break`, not `return`. The code after the `switch` ("we want this after most commands") then calls `dcRankings` for every command except `top10`, `auto`, `list` and `info`. That calls `lookupCollection` in KoLUtils, which fetches and stores any item not yet in the ranking store. The kits are not in today's store.
- **Consequence.** The round 3 fix removed `dc refresh` but left the same effect in place. From the next nightly run, `smmSpend` may buy kits toward first place, which section 3 prices at hundreds of thousands of Meat for no place.
- **The round 3 paper was wrong here.** It said "`dc addall` never reads a ranking". That is true of `addallItem`, but not of the command.

*Smallest fix, either of:*

- **Deposit without `dc`.** Replace the two `dc` lines with KoLmafia's own commands: pull the kits from Hagnk's, then `display put` all but one. These never touch the ranking store. The KoLmafia reviewer should confirm the exact syntax. Keep both cautions: the closing report and a full `dc refresh` still apply once the kits are in the case.
- **Or wait.** Move the deposit into follow-up 2, after the exclusion setting works. Fifth place does not expire, and the 87 collections move slowly.

Also widen the second caution: until follow-up 2, run no `dc` command that names the kits (`info`, `top10`, `target`, `rankup`, `addall`), not only `dc refresh`. "Recount before buying" in section 3 would otherwise be done with `dc info`.

## Optional polish

- The ban on a full `dc refresh` lets every other stored ranking go stale, and `smmSpend` buys on those. Say that follow-up 2's exclusion setting should be built first, so the ban is short.

## Round 3 fix checked

- The `dc refresh` line is gone, section 3 now says "hundreds of thousands of Meat", and deliveries are counted beside places. All present.
- "After that day's `smmdaily` run" is right: the closing report looks up only items whose case count rose since that run's opening snapshot, and the next run takes a new snapshot.
- No other nightly code looks up items just because they are in the case.

## Verified afresh

- Today's Museum page: 87 collections hold kits, with 46,600, 1,314, 1,023, 992 and 902 at the top. Every threshold in the kit table is right, and 953 copies rank #5.
- Kit price 146, median recent sale 100.
- Keep Free Hate in your Heart: we are #10 with 204 against 201, and 205 is #9. Two copies is right.
- `smmSpend` considers only items with a stored ranking and has no setting that excludes one item.
- The keep rule holds one kit back unless a run reserve or `smm.IR.keepItem` says otherwise.
- Nothing here conflicts with `collection-objective.md`, and no delivery belongs in the target register.

## Could not verify

Today's kit stock, the six other affirmation ranks (unchanged since round 3, not re-read), and the native deposit syntax. No points taken off.
