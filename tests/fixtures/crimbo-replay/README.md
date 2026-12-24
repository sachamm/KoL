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
