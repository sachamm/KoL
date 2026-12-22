# Crimbo 2026 replay fixtures

The council plan's 5.2 replay harness (#390, lane C #393) runs on these files.
They were copied read-only out of the player's runtime data folder on 2026-12-21
and kept minimal.

| File | What it is | Source and changes |
| --- | --- | --- |
| `smm-replay-turns.txt` | Every labyrinth turns row for 20 Dec (574 rows) | `smm-crimbo26-turns.txt`. The ascension count and player id in the epoch are replaced by `1`, and the turn counter starts at 1 (rows that spent no turn still share it with the row before). Room, familiar, item drop and HP are blanked because no check uses them, trailing default fields are left out (`file_to_map` fills them in), and the `pos` field is blank because the key carries the position. |
| `smm-replay-map.txt` | The map rows for the 574 positions visited on 20 Dec | `smm-crimbo26-map-<id>.txt` as of 21 Dec 00:43. `spent` is reset to `false`, because each position was unspent when it was visited. Unused columns (`index`, `x`, `y`, `letters`, `name`, `element` on non-Giant Veins, `poiTitle` on non-piles, and trailing `false` fields) are blanked (`file_to_map` fills defaults). |
| `smm-replay-pricegun.txt` | Pricegun's answers for the six Hell gems | `smm-pricegun.txt` of 21 Dec (public market data). Each sale keeps only `unitPrice` and `quantity`, the fields the gem rule reads; the golden P(e) is unchanged. |
| `smm-replay-pages.txt` | One page per pile outcome class | Reconstructed, not captured: see below. |
| `confirmed-dead-3day.json` | The plan 2.3 / 5.2 `confirmed_dead` fixture | The 127 zero-turn positions of 20 Dec and 16 cold controls of 19 Dec, with real coordinates and elements. The days and the potion tests are synthetic. |
| `requirements.json` | Seven piles whose page named a requirement | The resistance_short fingerprints in the journals of 18-21 Dec. |
| `golden.txt` | What `tests/ash/smmCrimboReplayTest.ash` prints | Generated. |
| `join-golden.txt` | What `node tools/crimbo-replay.cjs join` prints for the turns and map | Generated. |

## Pages

No raw pile page has been saved yet. Plan 2.1 (lane B) adds the capture of the
first 20 non-collected pages a day. Until then the pages contain only text the
logs show:

- `collected`: the choice 1652 option "Pick them Up (1)", plus the session log's
  "You acquire Hell amethyst (90)".
- `resistance_short`: the fingerprint text "(requires 51 stench resistance)".
  The request opened no choice and the outfit had 48.
- `unknown`: a request that opened no choice and named no requirement
  (the 20 Dec session log, lines 43613-43615).

There is no `confirmed_spent` page yet, because the already-looted text is not
known (`smmDCLConfirmedSpentPage` returns false). Add one, and replace the
reconstructed pages with raw captures, once 2.1 has captured them.

## Regenerating

    SMM_REPLAY_UPDATE=1 bash tests/smmdaily-tests.sh

This rewrites both golden files. Review the diff: a changed line is a changed
decision. Lane B's O, X, P(e) and turn-split functions add their own lines to
`smmCrimboReplayTest.ash` as they land.

## Running the join by hand

On the live files, read-only:

    node tools/crimbo-replay.cjs join --turns <data>/smm-crimbo26-turns.txt --map <data>/smm-crimbo26-map-<id>.txt
    node tools/crimbo-replay.cjs optimum --turns <data>/smm-crimbo26-turns.txt --prices tests/fixtures/crimbo-replay/golden.txt --floor 5175

## What the fixtures show (21 Dec)

- Realised against modelled pile gems: 1.11 on 20 Dec (`join-golden.txt`), outside
  Acceptance 3's ±10%. The same join on the runtime turns file gives 0.97 on
  18 Dec and 1.01 on 19 Dec.
  Veins gave 3.99 gems each on 20 Dec, which matches plan 2.4's 4.0.
- Zero-turn pile visits were 79, 171 and 127. Acceptance 3 allows fewer than 10 a day.
- "Yield = 2 x requirement" (`requirements.json`): the seven ++ quadrant stench
  piles at distance 582-624 each needed 51 resistance, which means a 102-gem
  yield. The model predicts 84-89 there.
- Acceptance 4 on 20 Dec at these prices, with a floor of 5,175: the ratio is 0.96,
  and 139 turns were under the floor: 115 of the 162 veins and 24 piles. The prices are Pricegun's of 21 Dec,
  after the gem price fall, so they understate 20 Dec's values. The candidates
  have no resistance_short piles until lane B logs outcome classes.
