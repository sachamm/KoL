# Target register

Some Display Case items cannot be bought: they only come from an action, and usually from a random result. Meat buys everything else, so reaching the Museum top ten for these items is the first claim on each day's resources. The register is the list of those items, where each comes from, and how far each is from the top ten.

The `targets` command only reads. The daily grind and IoTM route consume the
same target classification and ranking policy when choosing collection work.

## Air recipe provenance

KoLmafia r29564 pairs item 4133 (tempura air) with bubbling tempura batter and item 4134 (pressurized potion of pneumaticity) with a globe of Deep Sauce. In the pinned JAR, `data/items.txt` identifies the products and `data/concoctions.txt` ends both recipes with `[0]`. This sentinel represents an empty ingredient slot. Only the named ingredient enters stock, cost and consumption checks. Both recipes remain in the finite-turn table.

## Commands

```text
targets                 # the 40 targets closest to the top ten
targets list all        # every target
targets refresh [n]     # look up missing, then oldest, rankings for register items (default: all missing or due)
targets item <name>     # everything known about one item, with its stored ranking
targets unknown         # unbuyable items you hold that have no known source
targets unknown all     # every unbuyable item with no known source
targets summary         # how every Display Case item is classified
```

`targets` also writes the full list to Mafia's `data/smm-targets-<player id>.txt`.

## What counts as unbuyable

An item can be had for Meat when it is tradeable, sold by an NPC store, or made by a shop or recipe whose every input can itself be had for Meat. Everything else is unbuyable.

Shops and recipes come from the conversion graph in `smmValue.ash`, the same model the other scripts price items with. It reads Mafia's own coinmaster, shop-row, recipe and NPC-store data, so the answer does not depend on which recipes the current character can make.

The register lists a permanent (non-expiring) displayable unbuyable item when a source is known, or when you already hold a copy. All expiring items — quest items, `Lasts Until Rollover` items, and `perishable` items — are excluded from Museum / Display Case consideration (Sacha, 2027-01-02; `smmMuseumDisplayable`).

| Acquisition | Meaning |
|---|---|
| `mall`, `npc`, `coin-buy`, `craft-buy` | Meat gets it. Not listed. |
| `drop` | A monster drops it. The best drop is shown with its rate and zone. |
| `coin` | A shop sells it for a currency Meat cannot buy. The currency is the real target. |
| `craft` | A recipe makes it from at least one unbuyable part. |
| `unknown` | Mafia's data names no source. Describe it in the source file. |

In a source line, `*` marks an input Meat cannot buy. `[boss]` drops are usually once per ascension or per dungeon instance. `[not open to you now]` means the shop is closed to this character at the moment, which includes past event shops.

## The source file

**IoTM packages.** The map from each Item of the Month to its opened form and products lives in `scripts/smmIotmItems.ash`, shared with `dc.ash`. An item with no other source that the map lists is no longer `unknown`: when its package is sold in the mall it counts as obtainable with Meat (`package-buy`) and leaves the register; when the package cannot be traded it is a `oneoff` whose source names the package.

`data/smm-target-sources.txt` holds what Mafia's data cannot say. It is tab-separated: item (name or number), kind, attempts per day, source, note.

| Kind | Use it for |
|---|---|
| `repeatable` | Can be attempted again. |
| `oneoff` | Fixed supply, such as one per account. |
| `ignore` | Leave it out of the register, for example an item from an event that is over. |
| `buyable` | Meat does get it, by a route Mafia cannot see (worthless trinkets from chewing gum on a string). |

A line overrides the derived source text and kind. The first lines were seeded from what `dailyGrind()` already farms and should be checked.

## Rankings

Rankings come from the shared Museum ranking store in `smmUtils.ash` (see "Museum ranking store" in `collection-objective.md`). The store keeps every answer in `data/smm-museum-ranks-<player id>.txt` with no daily request limit. `targets refresh` looks up register items never looked up, then the oldest; `dc refresh` rotates through everything stored plus the Display Case.

The Museum page lists every collector, with tied players sharing a row. The register counts each player in a tie.

| Column | Meaning |
|---|---|
| case / held | Copies in the Display Case, and copies in inventory, closet, storage or equipped. |
| short of top 10 | Copies still to acquire to match the tenth-largest other collection. A tie counts as a top-ten place. |
| short of #1 | Copies still to acquire for sole first place, with no buffer. |
| days to top 10 | Days of its daily grind to close the top-ten gap at the measured rate. `-` when nothing is measured yet. |
| rank / holders | Your rank and the number of collectors, as the Museum last saw them. |

When every listed collector has exactly one copy, the source column says the item is probably one per account.

`targets item` also shows what a copy is worth if spent or sold, from `smmValue`. The spending rules in `smmMuseumPolicy.ash` are separate and stricter: they reserve owned copies up to first place plus the buffer.

## Measured rate

Production evidence is stored outside Git in
`data/smm-target-progress-<player id>.txt`. Legacy grind blocks and IoTM route
workers record observed changes across inventory, closet, storage, free pulls,
equipment, shop and Display Case. Moving stock cannot create a gain. An intended
grind or route collection target also records zero-reward attempts. Partial
outcomes retain their observed acquisitions. Epoch changes are not attributed.
Known route drop tables, direct products and modeled familiar products record
zero outcomes too, so their observed-day rates do not sample only successful
workers. Incidental unmodeled gains are still evidence of acquisition, rather
than a claim that all of that source's failed attempts were modeled.

Rows aggregate by date/ascension, source and item. A calendar date counts once
even with multiple sources or an ascension. `targets item` reports aggregate
rates and a breakdown by source. Costs of one action appear against each of
its outputs and must not be added across items. These are acquisition rates,
not realised sales or proof that every observed action succeeded.

The new observed-day history supplies the rate once any exists for an item.
Until then, the old `smm.target.<item id>.days`, `.turns` and `.gained`
preferences remain a historical fallback. The histories are not combined,
which avoids counting overlapping days twice. No gain means no forecast.

## Collection decisions (December 4)

The independent Spacegate, FantasyRealm, PirateRealm, Daily Dungeon and Drip
grinds run in register order: closest unmet top-ten target, then closest first
place, then unknown rankings. Explicit per-grind disable settings and funded
collection-loss limits still apply. Named grinds now enter their existing
reservation boundary before running. Buyable/ignored items cannot supply a
collection exemption merely because the finished item is untradeable.

The route generates one-turn collection attempts for known register targets
with an unmet stored first-place gap and a known ordinary drop in an already
configured reachable all-combat land zone. They compete with cash and other
uses of the same adventures, include combat and turn opportunity cost, and
cannot exceed the configured collection-loss budget (zero by default).
Each worker rechecks access, target need, resource holds and readiness. Sword
loot replacement, Lucky and pending forced noncombats refuse these workers.
Conditional drops and unmodeled access purchases supply no assumed yield.
Offline checks cover no-drop evidence, source/day aggregation, conserved
stock, budget exclusion and shared adventure holds. Live acceptance is separate.

The grind figures count only a grind's own target. A second, all-source rate counts every repeatable register item whatever produced it (route workers, forced noncombats, garbo, free fights). `smmdaily`'s `day.open` saves each such item's copies (Display Case and held) to `data/smm-target-day-<player id>.txt`, about a second's work for some 600 items; `close.report` adds each item's net gain since then to `data/smm-target-gains-<player id>.txt` and counts the day in `smm.target.allDays`. A second close the same day adds only what is new. Copies used up or sold the same day lower the net, and a negative day counts as no gain. Play before the run is not counted. `targets item` prints this rate and the top-ten days it implies.

## Not done yet

Open work on the register is tracked in [GitHub issues](https://github.com/sachamm/KoL/issues). The last open collection entry, partly filled gaps ([#171](https://github.com/sachamm/KoL/issues/171)), was closed as can't-fix on 2026-12-10.

Production evidence is validated before reading it for rates or rewriting it.
Malformed rows, negative counters, missing attempts, duplicate map keys and
duplicate epoch/source/target observations stop the write and preserve the
existing file. A missing or empty first-run file remains valid. The offline
register fixture now has 27 checks, including Mafia's actual map serialization.
