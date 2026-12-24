# Round 3, reviewer 4: Museum and collection

**Score: 9.9 / 10**

I would act on the plan as written, except for one line of the "do now" commands.

## Must fix

**1. The `dc refresh` line switches on the buying the plan advises against (-0.1).** Section 3 says to place the kits, "then stop". Yet the second command in section 1 stores the kit ranking, and `smmSpend` considers only items with a stored ranking.

- **The deposit does not need it.** `dc addall` never reads a ranking, and the plan already gives the resulting place, #5.
- **The risk is not "small".** In mid-December session logs, the spending step's first-place purchases included 13,777 copies of one item for 1.38M Meat and 4,128 of another for 495,360. Kits count as "on sale" at a quote of 116 or less, and the median recent sale is 100. The gap to first is over 45,000 copies.
- **The guard comes too late.** The exclusion setting is in follow-up 2, while the commands are for today.

My round 2 paper said skipping the refresh "only delays" the buying. That delay is enough if it lasts until follow-up 2.

*Fix:*

- Remove the `dc refresh` line from section 1, and change "all four lines" to "all three". In follow-up 2, store the ranking only after the exclusion works.
- Add to section 1: "Deposit after the day's `smmdaily` run has finished, and do not run a full `dc refresh` before follow-up 2." The run's closing report looks up items added to the case that day, and a full refresh covers the whole case. Either could store the ranking.
- In section 3, replace "this is a small risk" with "it could spend hundreds of thousands of Meat for no place".

## Optional polish

- `smmSpend` also buys affirmations, so the quarterly count can pass 4 to 5 without the correspondent earning it. Record deliveries beside places gained.

## Round 2 fixes checked

- **Forecast:** "up to 21, expect about 18" is right. A quarter's deliveries give about 4 or 5 places.
- **Spending warning:** present, but undercut by the command above.
- **Buying costs:** 4.38M Meat for New-You's 21 places and about 52,000 for Candles' 10 are right.
- **Kit target:** #3 at 10,400 Meat is the right stopping point if Sacha wants more.

## Verified afresh

- Today's Museum pages match all seven affirmation ranks, the cookie's #7 and every kit threshold.
- The last capture has 954 kits, none in the case. One is kept back, so 953 go in.
- All seven affirmations have stored rankings, and the route's deposit step places inventory copies.
- No existing setting excludes a single item from `smmSpend`.
- Valuing a needed copy at its purchase price matches `collection-objective.md`. Nothing an owned correspondent delivers belongs in the target register.

## Could not verify

Today's kit stock, and how many kits are listed at 116 or less. No points taken off.
