# Game-state snapshots

`smmSnapshot.js` reads an authenticated KoLmafia session and writes
`data/smm-game-state-<player-id>-<game-day>.json` in that client's runtime.
In the graphical CLI, run `refresh all`, then `smmSnapshot`.
It does not log in, run daily tasks, spend resources, change equipment or upload data.
Coordinate account ownership before logging in. Disable automatic breakfast,
updates and login/logout hooks for a capture-only login; restore settings afterward.

Snapshots contain character resources, item counts by location (including the
Display Case and mall shop), equipment, effects, available and permed skills,
familiars, campground, workshed and selected quest/daily properties. They exclude
credentials, cookies, session hashes, raw preferences and raw server responses.
Check coverage and timestamps before using a snapshot: this is KoLmafia's observed
state, not an atomic server export or an exhaustive account-capability model.
Encounter queues, exhaustive unlocks, historical actions and Museum ranks are
not included. Daily resource counters are selected, not exhaustive.

Review the JSON before adding it under `docs/data/game-state/`. Sacha explicitly
requested the current game state be recorded in Git; credentials and session
data must remain outside Git. No live snapshot has been captured in this task yet.

Offline fixture checks: `node --test tests/smmSnapshot-tests.cjs`. These check
the export shape, secret-field exclusion and failure paths; they do not prove
compatibility with a particular KoLmafia build or freshness of live data.

The current capture is blocked by this task's execution policy. The working
daily-run thread used `sandbox_permissions: require_escalated`; this thread
disables network access and rejects escalation with `sandbox_approval: false`.
The prepared capture runner remains outside Git alongside the account-ownership
and login-setting guards. It acquires both ownership leases, suppresses automatic
breakfast and updates, rejects active clients or configured login/logout hooks,
logs in using KoLmafia's saved credential, refreshes and exports state, and restores
the borrowed settings. No capture-only login has run yet.
