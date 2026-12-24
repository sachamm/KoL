# Round 11: KoLmafia and ASH review

**Score: 9.7/10.** The default schedule, the safe return, the visits by hand and the holdings rules match the code and are safe to build. One thing was missed in all earlier rounds: the shared library already takes cabinet consults by itself after repository adventures, so a visitor is not as inert as the plan says. The fix is a few sentences.

## What I checked

- **Code:** the workshed module, the `smmdaily` engine and task list, the spending and Museum policy scripts, the TakerSpace worker, the completion phase's fax code, KoLUtils' workshed, Asdon and post-adventure functions, garbo's workshed tasks and KoLmafia's `ChoiceControl.java`.
- **Live folder (read only):** the workshed and script preferences, and the logs of 12-10 to 12-24.
- **Issue #579** as it stands: open, and its first step is the do-not-buy setting that the plan relies on.
- **Sums, all confirmed:** train cash and items a day, the Asdon's net per turn and per 3,000-turn load, the Crimbo range, and all eight sunglasses rates.

**Round 10 dispositions:** rows 1, 5 and 6 (my area) are done and right. Rows 2, 3, 4, 7, 8, 9 and 10 are present in the text; I did not recheck their market or Museum inputs.

**Also confirmed**

- `smmDTRunStart` runs before the first task for every selector, after the open-choice check.
- KoLmafia can walk away from choices 1455, 1485 and 1537.
- `smm.daily.halt = garbo` stops once and clears itself.
- A Breathitin pulled with `keepItem` unset is surplus today: the case holds 182, exactly the leader's 171 plus the margin of 11.

## Findings

1. **Minor: the scripts already consult the cabinet by themselves (4.3, 5 step 4, follow-ups 3 and 5; `sources.md`, "Repository evidence").** `sources.md` says "No code knows the cabinet". KoLUtils does. In `scripts/smmUtils.ash`, `postAdventure()` (line 11380) calls `getColdMedicineCabinetMedication()` (line 9023) whenever the cabinet is installed and a consult is ready. The live copy matches. The hook is not rare: it ran 99 to 130 times on each of five sampled days (12-12, 12-18, 12-20, 12-22, 12-23).

   It takes the offer with the highest `mall_price`, which is an asking price, not recent sales. For example, an anti-goosebump cream (quote 36,313, average 8,826) would beat Extrovermectin (8,968), against section 4.1's rule. It records nothing in a ledger. It matters in three places:

   - *The cold-damage test* (section 5 step 4, follow-up 5). If the fight goes through the repository's adventure functions, the consult is taken before the offers can be read again. A one-off script is likely to use those functions.
   - *The fallback of installing before the nightcap drink*, and installing 20 turns early. Any later fight that uses the hook consults without the plan's choice. With the Asdon in, `preAdventureChecks()` (line 11353) tops the tank up to 150 fuel, outside the plan's price cap, and aborts if fuelling fails. That one also runs in plain KoLmafia adventuring, through `betweenBattleScript`.
   - *A missed return.* Section 4.3 names only garbo as acting on a visitor.

   The default evening visit is not affected, because no fight falls between the install and the morning return.

   *Fix:*
   - Correct the line in `sources.md`.
   - In 4.3, say: "KoLUtils also takes any ready consult after an adventure, by asking price, and refuels the Asdon to 150 before one."
   - In section 5, say that the cold fight and the mining between consults must not use functions that call `postAdventure()`. Plain KoLmafia or browser adventuring is safe for the cabinet, since `afterAdventureScript` is empty.
   - In follow-up 3, add a switch that keeps both hooks off a scheduled visitor. This is a KoLUtils change, so it needs its own pull request there. Follow-up 5's cold fight depends on it.

## Not verified

- Mechanics labelled untested; each has a check and a fallback.
- Whether the library's consult function still parses the cabinet's page correctly. No log on disk shows it running.
- Which fights after the nightcap reach the hook. In the 12-12 log none did, so the fallback's exposure may be small.
- Stock outside the case since 12-05, and market or Museum figures taken from earlier papers.
