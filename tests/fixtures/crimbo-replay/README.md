# Crimbo 2026 replay fixtures

Plan 5.2 replay harness (#390, lane C #393); copied read-only from runtime data on 2026-12-21 and anonymised.

| File | Contents | Changes |
| --- | --- | --- |
| `smm-replay-turns.txt` | 20 Dec turns (574 rows: 447 turns, 127 zero-turn skips) | Epoch ascensions/player replaced by `1`, turns renumbered from 1, unused columns blanked. |
| `smm-replay-map.txt` | 574 visited map rows (21 Dec 00:43) | `spent` reset to `false`; unused columns blanked (`file_to_map` fills defaults). |
| `smm-replay-pricegun.txt` | 21 Dec Pricegun JSON for the 6 Hell gems | Kept fields read by the gem rule; P(e) unchanged. |
| `smm-replay-pages.txt` | One page per pile outcome class | `resistance_short` is the raw capture of 23 Dec (`smm-crimbo26-page-20261223-<id>-1.txt`, the pile's body line, password hashes already redacted by the writer); `collected` and `unknown` are reconstructed from log text. |
| `confirmed-dead-3day.json` | Plan 2.3/5.2 fixture (127 skips + 16 cold controls) | Real coordinates/elements; synthetic days and potion tests. |
| `requirements.json` | 7 ++ stench piles naming resistance requirements | From 18-21 Dec `resistance_short` fingerprints (journal integer distance kept for provenance). |
| `smm-replay-postpile-turns.txt` | 23 Dec turns, a post-pile day (624 rows: 623 turns, 183 piles, the Giant Vein, 439 veins, 1 zero-turn `resistance_short` visit) | Copied 24 Dec; epoch `20261223:1:1`, turns renumbered from 1; the columns the replay and the join read kept (kind, pos, element, items, distance, poiType, elemRes, need, yieldHalf, outcome), the rest blanked. |
| `smm-replay-postpile-map.txt` | The 623 positions visited on 23 Dec, from that night's map file | `spent` reset to `false`; pile rows keep distance, `trial` and title, the Giant Vein its distance and element, veins only `vein`. |
| `smm-replay-postpile-pricegun.txt` | The 23 Dec Pricegun answers for the 6 Hell gems | Kept the fields the gem rule reads (value, sales' unit price and quantity, history). |
| `golden.txt`, `join-golden.txt` | Expected ASH replay and Node join output | Generated via `SMM_REPLAY_UPDATE=1 bash tests/smmdaily-tests.sh`. |
| `smm-replay-writer-turns.txt` | 9 synthetic rows in the shapes the labyrinth writes since 22 Dec (21 columns): a listed pile, a shortfall and its retry keyed `|2` in the same turn, a vein with nothing to mine, a mined vein, a `dead` marker, a Giant Vein | `map_to_file` output of `SmmDCLTurn` rows; `tests/ash/smmDailyCrimboPilesTest.ash` rebuilds the rows and fails when the file differs (#431). Coordinates, values and the player are made up. |

## Lane B lines (#392, #395)

After the page classes the golden pins lane B's pure functions on the same day:

- `shadow*`: the piles at P(e) with part (a) only, (c) a Museum need, (b) an approved sink, and both; the inputs for (b) and (c) are made up in `smmCrimboReplayTest.ash` (40 hot gems missing at 1,500 and 20 diamonds at 3,000; a 3,000-gem sleaze sink at 400; a stench sink with no capacity, which `shadowfull` shows falls back to (a)).
- `veinvalues`: the 162 veins at 4 gems x P(e). The map sample has no vein elements, so each vein takes the element of the gem it gave in the turns rows.
- `ranked`, `split*`: `smmDCSRankedFrom` over piles and veins at the day's 447 turns, then the split (k, O, objective, X, X5, ties, the floor and the stored state string) with and without Dinsey access, with extras 0, at 50 turns, and the plan's Definitions cases (T = 4 -> k = 4, k = 2 with access; X = 6k at budget 2).
- `turns`, `extras`, `ticket`: `smmDCSTurnsFrom`, the garbo and labyrinth stops, `smmDCSExtrasFrom` and `smmDCSTicketFrom` over a few inputs.
- `gn`, `p6r*`, `interim` (plan v5 2.4, #526): the Definitions' G(n) at b = 3,000, extras 50,000 and a 149,000 ticket with 30 bones dropped, for r 0.60, 0.09 and 0; the day's split and the Definitions case under it, with and without Dinsey access; and the split's k against the interim's (2.2 with 1.12(f)). The lines above them keep the pre-P6 G (no bone term, flat extras).

On 20 Dec at these prices every one of the 447 ranked values beats the turn value, so the split gives all 447 turns to the labyrinth (O 5,828); with Dinsey access it keeps one turn for garbo.

## The post-pile day (plan v5 5.2)

The golden's `pp` lines replay 23 Dec, the first day after the shared list ran low (F1 of #469): the gem prices, the pile ranking (183 piles and the Giant Vein, 178 of the 184 worth more than the floor), the 439 veins in mining order, their values at P(e) part (a), the 623 ranked values with a tenth-by-tenth tail and the counts under the floor (445) and VOA (440), and the split at the day's 623 turns (`ppday`, `ppdayaccess`, `ppdayextras0`, `ppp6r0.60`). At these prices a vein is worth 4 x 1,017.7 = 4,071, under VOA, so the split gives the labyrinth k = 183 (the 182 piles worth more than VOA, and the Giant Vein; O 4,820) and garbo the other 440 turns, where the day mined all 439 veins under the 5,175 floor. `crimbo-replay-tests.cjs` replays the day's P&L line from the fixture (12,970 of 12,949 pile gems, the Giant Vein's 800, 1,759 gems from 439 veins) and Acceptance 4: realised 7,401,173 against an optimum of 7,882,787, ratio 0.94 (pass).

The Dec 22 day of v5 5.2 (3,509 skips -> under 110 with the used list) cannot be replayed from archived data: the used list also reads the feed's `&mine=1` answer (#413), and Dec 22's was never kept (the map file is rewritten nightly). From the turns file alone, 717 of the 3,509 skips were at positions not taken on Dec 18-21 (the 400 piles taken by hand on Dec 17 predate the file). The live day after the fix is the better evidence: 23 Dec had 1 zero-turn visit. The Giant Vein's fourth attempt and the finish time are run behaviour, not pure functions.

## Pages

`resistance_short` is the raw page the labyrinth kept on 23 Dec (#393): the stench pile at 255,550, choice 0, not opened, no options, `(requires 51 stench resistance)` with 50 worn, as the journal's outcome NOTE records. The retry at 52 took 102 gems (2 x 51). The writer keeps up to 20 pages a day of every outcome but `collected` (`smmDCSCaptureDueFrom`), so `collected` stays reconstructed; `unknown` and `confirmed_spent` are swapped in once a capture of them exists (none on 23 Dec, the only day with a capture so far).

## Running by hand

    node tools/crimbo-replay.cjs join --turns <data>/smm-crimbo26-turns.txt --fields need,yieldHalf,outcome --map <data>/smm-crimbo26-map-<id>.txt
    node tools/crimbo-replay.cjs optimum --turns <data>/smm-crimbo26-turns.txt --fields need,yieldHalf,outcome --prices tests/fixtures/crimbo-replay/golden.txt --floor 5175

`--fields need,yieldHalf,outcome` names the three telemetry columns the turns file has had since 22 Dec (the file is rewritten to 21 columns the first time `main` writes it); without it the tool refuses such a file. A file from before then has no such columns and takes no `--fields`.

`optimum` needs `--floor`: at floor 0 every turn taken counts as worth taking, so the ratio is 1 whatever the day did. `--map` must name a map file with rows; an empty or wrong file is an error, not "no map".

Piles are judged by what the run modelled for them: twice the row's `yieldHalf` when the row has it (for a pile on the shared list that is twice the listed resistance, #411), else the distance model. `pileModelFromRow` in `--json` says how many piles used the row's figure.

## Fixture findings (21 Dec)

- Realised vs modelled pile gems: 1.11 on 20 Dec (`join-golden.txt`, outside Acceptance 3's ±10%; 18/19 Dec were 0.97/1.01). Veins averaged 3.99 gems.
- Zero-turn pile visits: 79, 171, 127 (Acceptance 3 limit: < 10/day).
- "Yield = 2 x requirement": 7 ++ stench piles needed 51 resistance (102 gems) where the model predicts 84-90.
- Acceptance 4 on 20 Dec (21 Dec prices, floor 5,175): ratio 0.96 (pass), 139 turns under the floor (115 of 162 veins, 24 piles); no `resistance_short` rows until lane B logs outcomes.

## Council v7 offline checks (#750)

    node tools/crimbo-replay.cjs join --turns TURNS --actions ACTIONS --day 20261227 --json
    node tools/crimbo-rerun-check.cjs JOURNAL --json
    node tools/crimbo-shadow.cjs --turns TURNS --day 20261228

Use the local `smm-crimbo26-turns.txt`, the same player's `smm-crimbo26-actions-<player>.txt` and the archived game-day journal. These commands only read files. Keep private data outside Git. For old days omit `--actions` and supply the replay join with `--fields need,yieldHalf,outcome,tool,seenAge`.

The companion join emits JSON. Each completed action must match the exact legacy key and all 22 fields. Duplicate IDs, conflicts, pending intents and unfinished results exit 2. The total includes legacy estimates for missing actions (`unobserved`). Only linked actions count toward `observedTurns` and `adventuresSpent`. Negative spending means adventures gained. Missing, unknown or failed visits preclude a pass judgment. The legacy optimum cannot price setup or banish costs and refuses such days.

The synthetic `ash-writer-v1.json` fixture contains the three raw TSV lines from each file written by the logged-out `smmDailyCrimboActionsTest` in #752 on r29565, with tabs escaped in JSON. Regenerate it from the disposable worker’s `smm-action-test.txt` and `smm-turn-test.txt`, preserving trailing tabs.

The December 27 test generates 504 synthetic historical visits plus three free wins at one coordinate and turn. The free diamond is outside the 950 paid diamonds. The rerun auditor separately reports a verified reprice when a matching in-pass quote supports the same gem, quantity, depth and target ask. Unexplained changes and duplicate mutations remain findings.

### Shadow comparisons

Use one player's standard turn ledger and select a holdout game day. Later action headers can reveal missing visits at rollover. Later outcomes and drops are excluded from scoring. The full turn file and action headers must still parse, including records after the holdout date. All additional inputs are optional.

- `--actions ACTIONS` reconciles companion rows through the holdout day. Otherwise the report uses legacy classifications. With a companion file, historical training rows are eligible on days before the first verified sequence number 1. Missing records from that day onward stay excluded. If sequence 1 is missing, unmatched history remains excluded. Tool comparisons keep blank or historically unknown tools separate. A named tool needs 30 earlier examples to compare its mean absolute error with the fixed estimate of four gems. Wall excavations and unconfirmed results are excluded. A linked vein requires a collected outcome. Legacy rows from before outcome tracking remain eligible. Charges and automatic chisel use need independent evidence.
- `--piles EARLIER --next-piles HOLDOUT` reads two dated copies of the v2 cache, each with an `@capture` row. Preserve the earlier copy before refresh. Spatial validation removes the entire 50 by 50 block around each target. Temporal validation tests only unseen positions on the selected day. Both compare the median of five neighbors with ceiling of distance divided by 20. Ties use file order, which may differ from the original feed. No prediction authorizes skipping or buying.
- Room forecasts score previously unseen coordinates on the holdout day, separately for paid and free wins. T/Q/U monster and room initials are eligibility proxies. Compare the script's gem probability with the earlier empirical rate after 30 eligible observations in the same 100-unit distance band. The observed count includes wins missing a room or monster name. The `missingMetadata` count identifies this unscorable subset. Lower Brier scores mean better predictions. A null score means insufficient evidence. Both inclusion and exclusion of the disputed position 504,-578 are shown. Scores do not establish banish effectiveness or profitability.
- `--quotes QUOTES.json` compares a supplied same-day snapshot after the last recorded action. Add `--pickaxe-price N` for the capped fallback scenario. Adding `--drops-at-start N` also requires complete holdout evidence and a verified count of season combat drops before the first action of the day. The estimate adds the day's observed combat finds. Never derive the starting count from inventory. The pickaxe estimate requires an uninterrupted action sequence from 1 through the last available action. Without a later header, a missing final record cannot be detected from these files alone, so confirm the day is complete against the journal.

Example synthetic quote file

```json
{
  "day": "20261228", "fresh": true,
  "bestVein": 6100, "bestPile": 9000, "marginalGarbo": 5000,
  "q7": { "fights": 10, "bones": 1 },
  "rooms": [
    { "pos": "10,1", "safe": true, "executable": true, "ordinary": 4000,
      "gemLetters": 2, "gemPrice": 1500, "skeletonProbability": 0.25, "heal": 0, "banishCost": 0 }
  ]
}
```

Use Meat per available turn on one valuation basis. `ordinary` excludes gems, pickaxes and bones and precedes healing and banish costs. The model adds distance-scaled gem value without banish credit. The Q7 scenario multiplies 3,000 Meat per bone by the ten-Skeleton sample rate and the room’s verified `skeletonProbability` (0 to 1). Omit that field without room-specific evidence. The room then receives zero bone credit. Omit Q7 without evidence. Freshness, safety and availability are supplied assertions. The December 28 threshold prompts consideration of a follow-up report only. It cannot validate the independent Barf day, enable the split or change account state.
