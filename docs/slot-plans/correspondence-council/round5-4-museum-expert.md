# Round 5, reviewer 4: Museum and collection

**Score: 9.9 / 10**

The round 4 fix is present and correct, and every Museum number checks. I would act on every decision. One caution is slightly too narrow.

## Small fix

**1. The kit caution covers only `dc` commands that name the kits (-0.1).** Four other commands store the kit ranking without doing that, and one of them also deposits.

- **Evidence.**
  - `scripts/smmIotmItems.ash` lists the meal kit as the product of the Black and White Apron Enrollment Form.
  - `dc iotm <form>` therefore looks up the kit, and `dc iotmtop10 <form>` looks it up and then moves kits into the case.
  - `targets <kit>` fetches any item with no stored ranking (`scripts/targets.ash`).
  - `museumroute <kit>` does the same through `smmMuseumGoal`.
- **Consequence.** The same as round 4's finding: from the next nightly run, `smmSpend` may buy kits toward first place. It needs an unusual manual command, so the cost is small.

*Smallest fix:* in section 1 and in the last row of the risk table, say "no `dc`, `targets` or `museumroute` command that names the kits or the Apron form".

## Optional polish

- "954 kits" is the 2026-12-05 count. The Apron was still delivering then, so the stock is probably about 20 higher now, close to the 993 needed for #4. "Recount before buying" already covers this.

## Round 4 fix checked

- **Section 1 has no `dc` line for the kits,** and follow-up 2 adds the exclusion setting before it deposits. The order is right.
- **"Every `dc` command that names the kits stores the ranking" is safe advice.** `addall`, `top10`, `info`, `list` and `rankup` all reach `lookupCollection`, which fetches and stores an unstored item. `target` and `top1` read a fresh page without storing it, so the statement is slightly broad, on the safe side.
- **"A plain `dc refresh` is safe" is right.** Its rotation is the Display Case plus the items already stored, and the kits are in neither.
- **The risk table has the matching row.**

## Verified afresh

- **Kits:** today's Museum page shows 87 collections, with 46,600, 1,314, 1,023, 992 and 902 at the top. Every threshold in the kit table is right, and 953 copies rank #5. After a year of deliveries, 1,318 copies would rank #2. Price 146.
- **The kits have no stored ranking today.** After years of Apron deliveries, that confirms nothing in the nightly run looks them up.
- **Affirmations:** the stored ranks are 8, 7, 8, 9, 7, 8 and 10, and the cookie is #7. Adding 52 copies to each gives 5, 3, 6, 5, 4, 6 and 7. That is 21 places, as the plan says.
- **Keep Free Hate in your Heart:** we are #10 with 204 against 201, and #9 holds 205. Two copies is right.
- **`smmSpend`:** its ranking pass skips any item with no stored ranking, and no setting excludes one item. The buy-map pass buys only listed items, and the kits are not listed.
- **The route's deposit step** places only inventory items with a stored ranking or a hold, so it does not touch the kits.
- **The closing report** looks up only items whose case count rose that day.
- **Policy fit:** nothing conflicts with `collection-objective.md`, `target-register.md` or `daily-spending.md`. Every delivery can be bought, so none belongs in the target register.

## Could not verify

- Today's kit stock and the candle ranks, which were not re-read this round. No points taken off.
