# Game-state capture

Run `refresh all; smmSnapshot` in the authenticated KoLmafia graphical CLI.
The script writes `data/smm-game-state-<player-id>-<game-day>.json` under
the running client's directory. It does not log in, spend resources, change
equipment or upload data. Coordinate account ownership before capturing.

The version 2 snapshot records character resources and stats, inventory,
closet, storage, free pulls, display case, shop, equipment, effects,
available and permanently learned skills, familiars and their equipment,
campground, workshed, client-defined daily counters, selected gameplay and
quest properties, current-context restriction flags, and each location's
client-observed combat and noncombat queues. Credentials, session hashes,
connection settings, scripts and arbitrary custom properties are excluded.

Refresh immediately before capture. This is KoLmafia's observed state,
not an atomic server export. Unknown unlocks, history, Museum ranks and
state the client has never observed remain incomplete. Restriction flags
reflect the current context, not a promise of Standard eligibility after
a future ascension. Encounter queues preserve the client's string format
and order; they are not reconstructed from encounter probabilities.

Review the generated JSON before recording it under `docs/data/game-state/`.
Sacha explicitly authorized recording account game state in Git. Keep
credentials and session data outside Git.

Offline checks: `node --test tests/smmSnapshot-tests.cjs` and
`git diff --check`. These check export coverage, secret-field exclusion
and refusal of interrupted or changing captures. They do not establish
live compatibility or freshness.

## Recorded November 27 capture

A later capture completed on November 27, 2026 at 14:29 Pacific using
the authenticated Tquilla KoLmafia r29482 session. The sanitized bundle
and its exact exporter are now versioned in this repository. See
[Recorded game state](game-state-recording.md) for coverage, integrity
hashes, and limits. This is historical evidence; run a new, coordinated
capture when current state is needed.
