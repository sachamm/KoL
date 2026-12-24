# Notes for AI coding sessions

## Required GitHub task workflow

Before editing, claim the matching GitHub issue with a unique agent/chat owner,
use a separate task worktree and branch, and keep the issue status current.
Read and follow [the task workflow](.github/AGENT_WORKFLOW.md), including its
duplicate check, ownership record, status transitions and integration handoff.
GitHub issues track current execution status; original backlog files retain
scope, source references and completion evidence.

This is Sacha's personal Kingdom of Loathing code: KoLmafia scripts (ASH and JavaScript) run in aftercore. See the [README](README.md) for installation and the local development setup.

**Read [docs/aftercore-goals.md](docs/aftercore-goals.md) first.** Every script serves that goal: spend free, cheap, daily and expiring resources to gain items and Meat, and use them to reach #1 (top ten accepted) in the Museum for every Display Case item. A second goal is completionism: every non-clan IoTM maximally unlocked and prepared, including all its zones and every copyable monster in the combat lover's locket and other copiers, and every skill learned. Weigh any change against it.

Further documents in `docs/`:

- [TODO.md](docs/TODO.md): the original scope and evidence for migrated work, collected from the documents below, the code and project memory. Claim and track current work in the linked GitHub issues. Create new residual work as a GitHub issue and link its source/index; do not add `TODO` comments or another execution-status list.
- [collection-objective.md](docs/collection-objective.md): Museum ranking policy, protected copies and item values.
- [target-register.md](docs/target-register.md): unbuyable Display Case items and where they come from.
- [resource-ledger.md](docs/resource-ledger.md): Tquilla's net-positive resources with a best use for each, plus bottlenecks and surpluses.
- [slot-plans/correspondence.md](docs/slot-plans/correspondence.md): which correspondent (Eudora) to keep active, what each is worth, and when to switch.
- [iotm-route.md](docs/iotm-route.md): the daily IoTM route.
- [resource-planner.md](docs/resource-planner.md): the shared resource planner.
- [shared-settings.md](docs/shared-settings.md): preferences, combat script and moods shared between machines.
- [daily-script.md](docs/daily-script.md): `smmdaily`, the daily run: commands, settings, tasks, what is built and what is not, and its offline tests.
- [diet.md](docs/diet.md): `diet.ash`, the daily diet (a port of tehtmi's calculator that replaced `diet.js`): files, credit, changes and checks.
- [maximize-daily-goals-plan.md](docs/maximize-daily-goals-plan.md): the council-approved `smmdaily` v2 plan (2026-12-11) superseding `daily-script-plan.md`.
- [daily-script-plan.md](docs/daily-script-plan.md): the original 2026-11-23 plan `smmdaily` was built from (superseded by `maximize-daily-goals-plan.md`), with its council papers in `docs/daily-script-council/`.
- [iotm-completion-audit.md](docs/iotm-completion-audit.md): which owned IoTMs still need unlocking or preparing, with cost and whether a script can do it; groundwork for a completionism phase.
