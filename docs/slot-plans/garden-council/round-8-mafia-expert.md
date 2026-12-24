# Garden slot plan, round 8: KoLmafia/ASH expert

Score: 9.8/10

The garden schedule, F8 and F9 can be built as written, and both of my round 7 findings are fixed. The two findings below are about when a pause ends. The first matters now, because it changes what happens if Sacha answers "sell" for gravel by 01-03.

Line numbers are from this worktree (`2940f25`) and from the installed KoLUtils (`f901570`). garbo's `garden.ts` was read again at `bb3bf55`, and KoLmafia at `main`.

## Findings

### P2

**1. The quick "sell" answer for gravel and whet stone would display them instead (F7 question 1, section 7's table). Deduction 0.15.**

The plan says that if the answer is "sell", "lift their pauses and list the held copies at once", with `smm.IR.museumSell.<id>=true`, "without waiting for the shared test".

- **Evidence.** Until the shared test ships, none of the three parts does that:
  - *Lifting the pause.* Both rocks already have a stored ranking. With no pause, the route deposits every loose copy in the inventory, up to #1 (`smmMuseumDepositAmount`, `smmMuseumPolicy.ash:164`; `smmIRGenerateMuseumDeposits`, `smmIotmRoute.ash:74`). Neither function reads `museumSell`. The route runs right after `garden.open`, so each morning's harvest goes in as well.
  - *The portfolio.* It lists only copies beyond first place (`smmPortfolioSurplus`, `smmPortfolio.ash:47`). For gravel, first place is thousands away, so it lists none.
  - *`museumSell`.* Only the sale guard reads it (`smmMuseumSaleQuantity`, `smmUtils.ash:4981`), and only the store-stocking helper `stockItem` calls that guard. No stocking call names either rock.
- **Effect.** Copies Sacha chose to sell go into the case for good, and none reach the holiday market. The same happens to any other item whose pause ends on "F7's answer" before the test is live.
- **Fix.**
  - End those pauses when F7's **shared test is live**, not when the question is answered.
  - For an early "sell" on the two rocks, keep the pause at `all` and list by hand. KoLmafia's `shop put using storage <n> <item> @ <price>` does this and takes stored copies directly; drop `using storage` for copies in the inventory. The pause does not stop it.
  - For an early "display", deposit the exact count as in F0 step 5, then set the pause to `top10`. Otherwise the daily rocks keep going in toward #1, although the plan says they are sold.

### P3

**2. If question 5 is "yes", the listing step can take the fertilizer before the grass gets it (F7, 5.1 step 5). Deduction 0.05.**

- **Evidence.**
  - Fertilizer drops during garbo and is used the next morning in step 5. `close.spend` runs between the two.
  - The plan ends fertilizer's pause at "F7's answer". F7's own test expects "a small held stock of fertilizer is listed", and F7 also lowers the buy map's keep of 200, which would otherwise have held it back.
  - `smm.IR.museumSpend.<id>` only allows the use. It does not stop a listing.
- **Effect.** With question 5 approved, the evening pass can list the day's drops, and step 5 finds nothing.
- **Fix.** If question 5 is "yes", keep fertilizer's pause at `all` for as long as step 5 uses it, and leave its buy-map keep alone. Add one test: with the use approved, a held fertilizer is neither listed nor deposited.

## Round 7 findings, checked

| Round 7 finding | Result |
|---|---|
| 1. F9 missed a single stored copy | Fixed. F9 is stated by its result, records c\* only once the case has the place, and has the test with a keep of 1. |
| 2. Places already left open | Fixed. F9 has one repair step with exact counts. |
| Note: import cycle of the transfer helper | Fixed in F9 and F3. |

## What holds up

- **Fertilizer on the grass (new).** The mechanics are right.
  - KoLmafia handles the item: using it adds one growth to a planted grass garden (`UseItemRequest`, `growTallGrass`), and one harvest request picks one patch.
  - The 2020-02-06 log shows 18 uses, each followed by a harvest, with 19 harvests in all.
  - Fresh grass has at most one patch, so using one at a time never gets near eight.
  - `museumSafeUse` refuses the item today and allows it with `museumSpend`, as question 5 says.
- **Step 5 waits for the rock.** Using fertilizer only after the day's rock harvest is settled is the safe order. garbo has no fertilizer step to clash with.
- **garbo (2.1).** `canSwapGarden`, `setupGarden` and the monster refresh match the text at the pinned commit. The file has not changed since 2026-11-23.
- **5.2's level rules.** The new spare-colossal rule needs only one more input, how many colossals are held. Each case still gives one action.
- **F9.** The code still behaves as F9 describes: the gap counts stored copies, the deposit moves inventory only, and c\* is recorded from the count that includes storage.
- **F8.** One check in `smmMuseumDepositAmount` covers the automatic deposits of garden items, and the portfolio needs its own check. The plan asks for both.
- **F0.** Excluding the hatchlings from `dc addall` and using exact counts is right, because `dc addall` moves every spare copy.
- **Tasks, state and recovery.** `garden.open`, `garden.close`, the grass function, the shared begin/end pair and the ledger in `close.report` are unchanged since round 7, and so is the code they build on.
