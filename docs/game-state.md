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

Keep captures outside Git. The repository is public, and Sacha decided on
2026-12-23 that account game state does not belong in it. `.gitignore` excludes
`docs/data/game-state/` and `data/smm-game-state-*.json`. Keep credentials and
session data outside Git as well.

Offline checks: `node --test tests/smmSnapshot-tests.cjs` and
`git diff --check`. These check export coverage, secret-field exclusion
and refusal of interrupted or changing captures. They do not establish
live compatibility or freshness.
