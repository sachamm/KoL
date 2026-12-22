# Crimbo 2026 replay fixtures

Plan 5.2 replay harness (#390, lane C #393); copied read-only from runtime data on 2026-12-21 and anonymised.

| File | Contents | Changes |
| --- | --- | --- |
| `smm-replay-turns.txt` | 20 Dec turns (574 rows: 447 turns, 127 zero-turn skips) | Epoch ascensions/player replaced by `1`, turns renumbered from 1, unused columns blanked. |
| `smm-replay-map.txt` | 574 visited map rows (21 Dec 00:43) | `spent` reset to `false`; unused columns blanked (`file_to_map` fills defaults). |
| `smm-replay-pricegun.txt` | 21 Dec Pricegun JSON for the 6 Hell gems | Kept fields read by the gem rule; P(e) unchanged. |
| `smm-replay-pages.txt` | One page per pile outcome class | Reconstructed from log text (no raw captures until lane B's 2.1). |
| `confirmed-dead-3day.json` | Plan 2.3/5.2 fixture (127 skips + 16 cold controls) | Real coordinates/elements; synthetic days and potion tests. |
| `requirements.json` | 7 ++ stench piles naming resistance requirements | From 18-21 Dec `resistance_short` fingerprints (journal integer distance kept for provenance). |
| `golden.txt`, `join-golden.txt` | Expected ASH replay and Node join output | Generated via `SMM_REPLAY_UPDATE=1 bash tests/smmdaily-tests.sh`. |

## Pages

No raw pile pages are captured yet: `collected`, `resistance_short` (`requires 51 stench resistance`, have 48), and `unknown` are reconstructed from logs. Add `confirmed_spent` and raw captures once 2.1 logs them.

## Running by hand

    node tools/crimbo-replay.cjs join --turns <data>/smm-crimbo26-turns.txt --map <data>/smm-crimbo26-map-<id>.txt
    node tools/crimbo-replay.cjs optimum --turns <data>/smm-crimbo26-turns.txt --prices tests/fixtures/crimbo-replay/golden.txt --floor 5175

Note: `--floor` defaults to `0` when omitted; pass `--floor` explicitly for Acceptance 4 calculations.

## Fixture findings (21 Dec)

- Realised vs modelled pile gems: 1.11 on 20 Dec (`join-golden.txt`, outside Acceptance 3's ±10%; 18/19 Dec were 0.97/1.01). Veins averaged 3.99 gems.
- Zero-turn pile visits: 79, 171, 127 (Acceptance 3 limit: < 10/day).
- "Yield = 2 x requirement": 7 ++ stench piles needed 51 resistance (102 gems) where the model predicts 84-90.
- Acceptance 4 on 20 Dec (21 Dec prices, floor 5,175): ratio 0.96 (pass), 139 turns under the floor (115 of 162 veins, 24 piles); no `resistance_short` rows until lane B logs outcomes.
