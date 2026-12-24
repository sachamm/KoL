# Shared settings

Tquilla plays on more than one machine. The settings that should match everywhere are kept in this repository, so `git update` (or `git pull` on the development Mac) shares them.

## What is shared, and where

| What | In the repository | How it reaches KoLmafia |
| --- | --- | --- |
| Chosen preferences | `data/smm-prefs.txt` | KoLmafia's git install copies it to `data/`; `smmPrefs apply` sets the values |
| Combat scripts | every hand-written `ccs/*.ccs` (unrestricted, default, hardcore, normal, badmoon, dark_gyffte, glover, greygoo, plumber, smm-iotm-route) | KoLmafia's git install copies them to `ccs/` |
| Moods and aliases | `settings/tquilla_moods.txt`, `settings/GLOBAL_aliases.txt` | Copied by hand into KoLmafia's `settings/` folder while KoLmafia is closed (KoLmafia's git install skips `settings/`) |

The `recompile` alias runs `gcc` (`scripts/gcc.ash`), which empties `commandLineNamespace` and loads `smmUnrestricted.ash` and `smmEcon.ash` again. An alias cannot do this with `set commandLineNamespace = …; using …`, because `set` takes the rest of its line as the value and the namespace then holds that text instead of a script name. After changing `GLOBAL_aliases.txt`, copy it into KoLmafia's `settings/` folder by hand as the table says.

Generated CCS files stay out: `garbo.ccs` (garbo writes it), `grimoire_macro.ccs` (libram) and `autoscend_null.ccs` (autoscend). Combat macros made on the KoL site are stored by the game, so every machine already shares them.

`kingLiberatedScript` calls `smmKingLiberated.ash` after applying shared
preferences. The hook only records the current prism day for the Drip guard.
Its character/ascension/day marker is local state and is never shared. It does
not reconstruct past liberation dates or run the daily script.

Never put these in the repository: `GLOBAL_prefs.txt` (saved login and password), the whole `tquilla_prefs.txt` (thousands of daily counters, quest state and script state), or anything with a machine path.

## smmPrefs

`data/smm-prefs.txt` lists one `name<TAB>value` per line. Lines starting with `#` are comments. An empty value means the preference should be empty, for example `afterAdventureScript`.

Run these in the gCLI while logged in, because most of these are character preferences:

- `smmPrefs check` lists what differs and changes nothing.
- `smmPrefs apply` sets everything that differs.
- `smmPrefs capture` writes this machine's current values back into the file. On the development Mac the file is a link into this repository, so commit and push afterwards. On a git-installed machine the change is overwritten by the next `git update`, so capture on the Mac.

To share another preference, add its name and value to `data/smm-prefs.txt` and commit. Leave out daily (`_`) preferences, counters, and `smm.IR.*` script state.

## Changing settings

Make changes on the development Mac, then publish them:

1. Change the preference or combat script in KoLmafia as usual.
2. Run `smmPrefs capture` (for preferences). If moods or aliases changed, copy `tquilla_moods.txt` or `GLOBAL_aliases.txt` from KoLmafia's `settings/` into the repository's `settings/`.
3. Commit and push.

On every other machine: run `git update` in the gCLI, then `smmPrefs apply`. Never run `git pull` inside KoLmafia's own `git/sachamm-KoL-main` checkout: `git update` then copies only what changed after that point, and the files the pull brought stay uninstalled (this broke the 2026-12-03 nightly run). If it happens, `git sync sachamm-KoL-main` (and `git sync sachamm-KoLUtils-main`) copies every file again; the nightly runner now does this after each `git update`. If moods or aliases changed, quit KoLmafia and copy the files from `git/sachamm-KoL-main/settings/` into `settings/`.

## Spending and market settings

These have working defaults. To change one, set it in `data/smm-prefs.txt` so
that every machine gets the same value.
[daily-spending.md](daily-spending.md) describes all the spending settings.

| Setting | Default | What it does |
| --- | --- | --- |
| `smm.spend.maxSaleChecks` | 15 | Mall searches a Display Case pass may make to look for copies on sale |
| `smm.spend.rankCapPercent` | 0 | Percent above the average a Museum gap that is not on sale may be paid (0–10) |
| `smm.econ.marketShare` | 0.15 | Our shop's expected share of the mall's sales (0–0.25); wins over the older `smm.dailyGrind.marketShare` |
| `smm.dailyGrind.liquidationDays` | 7 | Days of expected sales a farmed copy keeps its sale price for (0–30) |

The portfolio's cursors (`smm.spend.portfolioCursor`, `smm.spend.surplusCursor`,
`smm.spend.discoveryCursor`) and `smm.spend.portfolioMiss` are local state. Never
share them.

## Latte unlock priorities

`smm.latte.ingredients`, `smm.latte.lastRefillIngredients` and
`smm.latte.extraIngredients` set the comma-separated unlock priorities used by
automation and wandering-monster redirects. Empty values retain the defaults
`carrot,cajun,rawhide`, `carrot,cajun,guarna` and no extra ingredients. `none`
disables a list. Unknown ingredients are ignored with a message; duplicates are
removed while preserving order. These settings choose which ingredients to
unlock, not what KoLUtils puts into a refill.

## Setting up the development Mac

The Mac uses links into its clone of this repository instead of a KoLmafia git install (see the README, "Local development"). In Terminal, with your own clone path in place of `~/Projects/KoL`:

```sh
REPO=~/Projects/KoL
MAFIA="$HOME/Library/Application Support/KoLmafia"
cd "$REPO" && git checkout main && git pull

# Combat scripts: publish every hand-written CCS from the Mac (skip generated ones).
for f in "$MAFIA"/ccs/*.ccs; do
  n=$(basename "$f")
  case "$n" in garbo.ccs|grimoire_macro.ccs|autoscend_null.ccs) continue ;; esac
  [ -L "$f" ] || cp "$f" "ccs/$n"
done

# Moods and aliases: the Mac's copies are the source.
cp "$MAFIA/settings/tquilla_moods.txt" "$MAFIA/settings/GLOBAL_aliases.txt" settings/

git status --short    # review what differs from the Windows copies
git add ccs settings && git commit -m "Update CCS, moods and aliases from the Mac" && git push

# Link the repository files into KoLmafia (replaces the Mac's own copies).
for f in ccs/*.ccs; do ln -sfn "$REPO/$f" "$MAFIA/$f"; done
ln -sfn "$REPO/scripts/smmPrefs.ash" "$MAFIA/scripts/smmPrefs.ash"
ln -sfn "$REPO/data/smm-prefs.txt"   "$MAFIA/data/smm-prefs.txt"
```

Then in the gCLI, logged in: `smmPrefs check`. It should report that everything matches, because the file was built from the Mac's preferences.
