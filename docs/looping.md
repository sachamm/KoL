# 1-Day Looping and Clan Stash Guide (`smmloop`)

Implements [#797](https://github.com/sachamm/KoL/issues/797) (approved by Sacha on 2027-01-01).

## Overview

Staying permanently in aftercore limits Tquilla to one set of daily turns, daily IoTM resources, and organs per calendar day, and leaves `Tquilla` as a Turtle Tamer where already-permed `Furious Wallop` cannot trigger `mafia pointer finger ring` critical hits on Barf Mountain.

`smmloop` orchestrates a safe **two-leg daily loop** while preserving all `smmdaily` Museum, Display Case (`smm.dcAllowRemoval = false`), and spending invariants:

1. **Leg 1 (`smmloop run leg1`):** Morning pre-ascension dailies (phases 0–2 by default via `smm.loop.leg1Grinds = false` so paid Museum grinds and completionism run once per day on Leg 2, plus `forced.nc`, `diet.pregarbo`, `crimbo.freekills`, and high-EV `crimbo.labyrinth` when Crimbo is active) followed by `diet.turngen`, spare `borrowed time` (+20 sober turns whose -20 rollover penalty is erased on ascension), fenced `garbo ascend`, and (when `smm.daily.garboNoDiet = true`) `diet.finish` (`stillsuit distillate` + Cooler Yeti nightcap) burned down to 0 adventures with `Drunkula's wineglass` while keeping `smm.daily.fenceItems` closeted and returning all clan stash loans afterwards.
2. **Ascension (`smmloop run ascend`):** Enforces all pre-ascension safety gates, switches Eudora (`New-You` by default), enters Valhalla, buys astral deli + astral pet, perms any known non-reusable checklist skills from banked karma, and reincarnates into the target class/path.
3. **1-Day Path (`smmloop run path`):** Runs the installed 1-day path script (`loopsmol` for Softcore *A Shrunken Adventurer am I*, or `instant` for Softcore *Community Service*) until King Ralph is liberated (`kingLiberatedScript = call smmKingLiberated.ash` marks prism day so Drip waits until tomorrow).
4. **Leg 2 (`smmloop run leg2`):** Re-applies `smmPrefs apply`, checks clan stash loans, and runs `smmdaily run` under the fresh post-ascension epoch (`YYYYMMDD:<new_ascension>:2771003`) — with a full aftercore day as **Seal Clubber** (unlocking `Furious Wallop` + `mafia pointer finger ring` guaranteed crits on Barf Mountain), Museum deposits, nightcap, and rollover gear.

## Clan Stash Integration (`garbo_stashClan = 14909`)

Per Sacha's 2027-01-01 approval, `data/smm-prefs.txt` sets `garbo_stashClan` to `14909` (matching `garbo_vipClan`).

- `garbo` borrows available stash gear (`repaid diaper`, `Buddy Bjorn`, `Crown of Thrones`, `Pantsgiving`, `mafia pointer finger ring`, `Mayflower bouquet`, `haiku katana`, `Operation Patriot Shield`, `stinky cheese`, `Spooky Putty sheet`) only when present in the clan stash and returns every borrowed item automatically in its `finally` block (`stash.returnAll()`).
- If an item is not in the clan stash, `garbo` skips it without error.
- **Crash recovery:** `smmDTGarboRunFor` (in `finally`), `smmdaily reset`, and `smmloop` pre-ascension checks inspect `garboStashItems` (`smmDTGarboStashHasLoans`) and automatically run `garbo returnstash` if any loan was left behind by a crash. `smmloop ascend` refuses to cross the gash while any clan stash loan remains outstanding.

## Recommended Path Choice for Tquilla

Tquilla's state snapshot (2026-12-05) holds **327 permed skills** (including `Furious Wallop`, `Expert Panhandling`, `20/20 Vision`, `Sweet Synthesis`, `The Ode to Booze`, `Saucemaven`, `Saucegeyser`, `Curse of Weaksauce`, `Transcendent Olfaction`, `Snokebomb`, `Shattering Punch`, `Gingerbread Mob Hit`), **1,959 banked karma**, 44+ top IoTMs, and 18 top farming/looping familiars.

| Path (`smm.loop.path`) | Script (`smm.loop.script`) | Class / Moon | Astral Deli / Pet | Required Prep Stock | Why |
| --- | --- | --- | --- | --- | --- |
| `smol` (default) | `loopsmol` | Seal Clubber / Vole | `astral six-pack` / `astral belt` | `Pizza of Legend` | Uses only 1/1/1 organs during the run, leaving **14/18/14** aftercore organs for Leg 2 (highest total Barf turns/day). |
| `cs` | `instant` (`InstantSCCS`) | Seal Clubber / Blender | `astral six-pack` / `astral statuette` | `Pizza of Legend`, `Calzone of Legend`, `Deep Dish of Legend`, `borrowed time`, `one-day ticket to Dinseylandfill` | Fast, deterministic ~7–15 min 1-day fallback if `loopsmol sim` flags a missing requirement. |

## One-Time Setup & First-Ascension Checklist

Run these in KoLmafia's gCLI when ready to begin looping:

1. **Apply shared prefs (activates `garbo_stashClan = 14909`):**
   ```text
   smmPrefs apply
   ```
2. **Install the 1-day path script** (recommended `loopsmol`, or `InstantSCCS` for CS):
   ```text
   git checkout https://github.com/Kasekopf/loopsmol release
   loopsmol sim
   ```
   *(For Community Service instead: `git checkout https://github.com/Pantocyclus/instantsccs.git release` and `set smm.loop.path = cs`.)*
3. **Check readiness without changing anything:**
   ```text
   smmloop status
   smmloop plan
   ```
   Verify:
   - Required prep stock (`Pizza of Legend`, etc.) is in inventory/closet/Hagnk's (never pulled from Display Case).
   - Banked karma covers every known non-reusable skill from [ascension-checklist.md](ascension-checklist.md) and [missing-skills.md](missing-skills.md) (`smmloop status` lists the exact skills it will perm in Valhalla; if you have run `smmLearnSkills`, `Steely-Eyed Squint` and the Tier 1–2 skills are first in line).
   - Consider reading held `The Art of Slapfighting (used)` once you are a Seal Clubber so `Iron Palm Technique` can be permed on the next loop.
   - Once you ascend into Seal Clubber, update `currentMood` in `data/smm-prefs.txt` if you want a Seal Clubber mood instead of `turtletamer`.
4. **Enable looping explicitly (two opt-in gates):**
   ```text
   set smm.loop.enabled = true
   set smm.loop.autoAscend = true
   ```
   *(Leave `smm.loop.autoAscend = false` if you want `smmloop` to run Leg 1 and stop before Valhalla for manual ascension.)*

## Commands & Settings

| Command | Action |
| --- | --- |
| `smmloop status` / `smmloop check` | Read-only dashboard: stage, class/path, clan stash loans, fence, karma/perms, script install, stock, and blockers. |
| `smmloop plan` / `smmloop dry [stage]` | Dry-run preview of all stages (or one stage: `leg1`, `ascend`, `path`, `leg2`). |
| `smmloop run` | Runs the full loop from the current stage (`leg1` → `ascend` → `path` → `leg2`). |
| `smmloop run <stage>` | Runs a single stage (`leg1`, `ascend`, `path`, or `leg2`). |

| Setting | Default | Purpose |
| --- | --- | --- |
| `smm.loop.enabled` | `false` | Master switch for live loop execution (otherwise dry-run only). |
| `smm.loop.autoAscend` | `false` | Explicit opt-in required before `smmloop ascend` crosses the gash. |
| `smm.loop.path` | `smol` | Target path (`smol`, `cs`, or exact KoL path name). |
| `smm.loop.script` | *(auto)* | In-run path script (`loopsmol` for `smol`, `instant` for `cs`). |
| `smm.loop.class` | `Seal Clubber` | Target class (`Furious Wallop` unlocks `mafia pointer finger ring` crits). |
| `smm.loop.moon` | *(auto)* | Moon sign (`Vole` for `smol`, `Blender` for `cs`). |
| `smm.loop.lifestyle` | `softcore` | `softcore`, `hardcore`, or `casual`. |
| `smm.loop.gender` | `female` | Valhalla gender (`female` or `male`). |
| `smm.loop.eudora` | `New-You` | Correspondent switched before ascending. |
| `smm.loop.astralDeli` | `astral six-pack` | Astral deli consumable. |
| `smm.loop.astralPet` | *(auto)* | Astral armory item (`astral belt` for `smol`, `astral statuette` for `cs`). |
| `smm.loop.permSkills` | *(checklist)* | `\|`-separated perm priority override (defaults to `docs/ascension-checklist.md`). |
| `smm.loop.maxWastedAdv` | `0` | Refuses ascension if more than this many adventures remain. |
| `smm.loop.minKarmaReserve` | `0` | Banked karma kept unspent after perming. |
| `smm.loop.leg1AscendGarbo` | `true` | Run fenced `garbo ascend` on Leg 1 (`false` runs ordinary `garbo` down to 0 adventures without `ascend`'s ember/coin burn or overdrink). |
| `smm.loop.leg1Grinds` | `false` | When `false`, skip paid Museum grinds (`grinds`/`completion`) on Leg 1 so they run once per day on Leg 2 instead of spending 59+ paid turns twice. |

## Crimbo Daily Net Take Audit & Projected Impact (Excluding Store Sales, #822)

Measured baseline on Tquilla's `2027-01-02` Crimbo run (strictly excluding Mall store sales and Museum top-up purchases):

- **Measured baseline (single-leg Turtle Tamer, Day 842 of Ascension 231):** `+2.47M` raw Meat + `+5.30M` liquid items (`+3.71M` at 0.7x) - `0.76M` operating/diet/garbo spend = **`7.01M` net/day** (`5.41M` at 0.7x).
- **Estimated single-leg gains (`#822`):** fixing `smmDTGarboOverrides` for all 6 `Sword of S Words` drops (`~+413k`), restoring `forced.nc` spikes/Avalanches/Fiesta Exits (`~+220k`), recalibrating `valueOfAdventure`/`smm.TurnValue` to `6000` + extending `Synthesis: Greed` to 540 turns (`~+250k`), fixing `temporary X tattoos` (`~+40k`), enabling `Cooler Yeti` nightcap doubling (`~+200k`), `Gluttony Enthusiast` (`~+55k`), `cuppa Voraci tea` D8 stock + `spice melange` at 6000 VOA (`~+120k`), unblocking `smmIRSolveRoute` from Display Case deposit pruning (`~+120k`), and wiring `pegasus petasus` into Hell combat dressup (`~+50k`) yields an estimated single Turtle Tamer leg of **~8.5M–9.2M**, and **Seal Clubber** (`Furious Wallop` + `mafia pointer finger ring`) an estimated **~9.2M–9.9M**.
- **Estimated two-leg Crimbo-aware 1-day loop (`smmloop` + `loopsmol` Seal Clubber):** Leg 1 (est. ~8.5M–9.0M with `borrowed time`, `diet.turngen`, `Cooler Yeti` nightcap + `Drunkula's wineglass`, and zero duplicate Museum grinds) + Leg 2 (est. ~8.8M–9.5M as Seal Clubber with fresh 14/18/14 organs, fresh IoTMs, fresh Cargo Cultist Shorts pockets, and fresh copy/free-fight pools) minus `loopsmol` run costs (~0.3M) gives a projected **~16.8M–18.2M net/day** (1.0x) / **~13.5M–14.8M net/day** (0.7x) — an estimated **+140% to +160% (>2.0x)** strictly without store sales (to be confirmed on live loop runs).
