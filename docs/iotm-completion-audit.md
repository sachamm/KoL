# IoTM completion audit

Audit date: 2026-11-28. Ownership was corrected on 2026-12-24 from Sacha's statement ([#626](https://github.com/sachamm/KoL/issues/626)) and extended on 2027-01-02 for the January 2027 IoTM (`packaged pegasus petasus` / `pegasus petasus`, [#816](https://github.com/sachamm/KoL/issues/816)); see [Ownership](#ownership). Completion state was brought up to date through 2027-01-01 in the [Summary](#summary), [Needs action](#needs-action) and [Correspondents](#correspondents). This is what the completionism phase of `smmdaily` works from: the list of owned Items of the Month that are not yet "maximally unlocked and prepared", what each one needs, what it costs and whether a script can do it. The phase itself is described in [daily-script.md](daily-script.md#completionism); so far it reads every row here and automates the locket, the Heartstone letters and the Leprecondo furniture.

The goal it serves is the completionism goal in [aftercore goals](aftercore-goals.md): every non-clan IoTM maximally unlocked and prepared, its zones open, and every copyable monster in the combat lover's locket and other copier collections. The [resource ledger](resource-ledger.md) and the [IoTM route](iotm-route.md) cover how each item's daily charges are spent; this document covers one-time and accumulating progress only.

Progress that is wiped on ascension is not part of the goal (Sacha, 2026-11-28) and is left out. It is listed under [Excluded: resets on ascension](#excluded-resets-on-ascension) so it is not audited again.

## Sources and limits

Everything below was read from files on the Windows KoLmafia install, not from the live game, apart from Sacha's ownership statement and the KoL wiki in the last two rows:

| Source | Date | Used for |
|---|---|---|
| `data/smm-comprehensive-state-2771003-20261127.json` | 2026-11-27 22:29 UTC | Inventory, closet, storage, Display Case, familiars, skills, campground, workshed |
| `settings/tquilla_prefs.txt` | 2026-11-28 04:52 UTC | Unlock and progress preferences |
| `runlogs/daily/daily-20261127-210002-72433e6a.log` | 2026-11-27 nightly run | Which IoTMs the run actually touched |
| `data/av-snapshot-mritems.txt` | list version 2026.11.08; the copy of 2026-12-04 adds the Hell's Bell Choir | The master list of Mr. Store and KoL Con items (307, now 308) |
| KoLmafia source and data, r29462 and `main` of 2026-11-27; `r29587` of 2027-01-02 | | Latte ingredients, Leprecondo furniture, autumn-aton upgrades, monster flags; `packaged pegasus petasus` (`12530`), `pegasus petasus` (`12531`) and `Petasus Dash` (`7607`) |
| Sacha's statement ([#626](https://github.com/sachamm/KoL/issues/626)) | 2026-12-24 | Ownership of every Item of the Month from the Time-Spinner on and every Item of the Year from Retrospecs on |
| KoL wiki: [Mr. Store](https://wiki.kingdomofloathing.com/Mr._Store) and each item's page | read 2026-12-24 | Which items were Items of the Month or of the Year, and when |
| Session logs, the `completion.read` report, the Choir fight ledger and the linked issue records | 2026-12-25 to 2027-01-01 | The updates of 2026-12-29 through 2027-01-01 |

Limits to keep in mind:

- **A preference is KoLmafia's memory, not the server's.** A `false` can mean "not unlocked" or "KoLmafia never saw it". Rows that rest on a preference alone say so, and the phase must confirm them in game before spending anything.
- **The locket is not in any file.** KoLmafia holds its list in memory only, and only after the reminisce page has been opened in that session; the state capture recorded it as empty. The `completion.read` task reads it on every run; see [Live read](#live-read).
- **No prices were looked up.** Meat costs are left as "mall price" where a purchase is needed.
- Tquilla is on day 842 of ascension 231, with the level 12 war finished. Several unlocks live in zones that only exist during the war and cannot be reached again without ascending.

## Tattoo reading

Since 2026-12-02, `completion.read` fetches `account_tattoos.php` without changing
the worn tattoo or buying anything. It reports the unlocked tattoo image
identifiers from the list after the page's heading. An unreadable or partial
page is unknown, not proof of missing tattoos. Six offline regressions cover
the live page structure, duplicate images, the current tattoo, unrelated art,
and invalid or empty pages.

## Summary

Sacha confirmed on 2026-12-24 that Tquilla owns every Item of the Month from the Time-Spinner (September 2016) onward and every Item of the Year from Retrospecs (2020) onward ([#626](https://github.com/sachamm/KoL/issues/626)), except the Horsery and the Portable Laughing Stock, which the wiki does not count as Items of the Month anyway. Extending that covered range through January 2027 (`packaged pegasus petasus` / `pegasus petasus`, [#816](https://github.com/sachamm/KoL/issues/816)) makes 123 Items of the Month that are not clan furnishings, and 7 Items of the Year: 130 in all. The files show five more owned items from the same years that the statement does not cover: the Items of the Year 2017 to 2019, the potted tea tree and the Speakeasy deed. That gives 135 items in scope (134 from the 141-item 2026-12-04 av-snapshot list from the Time-Spinner on, plus January 2027's `pegasus petasus`) and 7 not owned. [Ownership](#ownership) gives the ranges, the exceptions, the items the statement does not cover, and where each item is. Three of the 135 are correspondent subscriptions, [confirmed on the Options page](#correspondents) on 2026-12-24. Nothing older than the Time-Spinner is owned apart from a clan VIP key. Of the 135:

- **January 2027 IoTM (`packaged pegasus petasus` / `pegasus petasus`, [#816](https://github.com/sachamm/KoL/issues/816)):** added to the covered ownership range (`123` IoTMs / `130` total). No permanent unlock or preparation is known beyond opening the package (per [aftercore goals](aftercore-goals.md#completionism) / [#615](https://github.com/sachamm/KoL/issues/615), unowned IoTM packages are always wanted opened; live confirmation/opening on the account is separate and subject to confirmation once spading and `kolmafia/kolmafia#4112` settle).

- **2 are newly recorded as owned** (Sacha, 2026-12-24): the Hell's Bell Choir (December 2026; opened by 2026-12-25, [#615](https://github.com/sachamm/KoL/issues/615), and completed on 2026-12-27) and [the Eternity Codpiece](#the-eternity-codpiece) (the 2026 Item of the Year; [#629](https://github.com/sachamm/KoL/issues/629)).
- **3 were still in their packages** on 2026-11-27. Sacha opened them on 2026-11-28.
- **1 is the locket**, whose collection is not complete ([Live read](#live-read)). It is expected to be the largest job by far.
- **Finished as of 2027-01-01:** the Heartstone's six words, the mushroom garden's tattoo, the Choir (seven demons in the locket and the Cenobite Tattoo), the TakerSpace (pet rock and Finery tattoo), the Pretentious Artist quest with the Scorched Skeleton tattoo, The Eternity Codpiece (its five gem slots filled again) and all five black garden rose locket monsters (`rose golem` photographed on 2026-12-31, [#596](https://github.com/sachamm/KoL/issues/596)). The Lil' Doctor bag is at its cap (7 upgrades, 35 house calls). Gingerbread City's two upgrades are done (Sacha, 2026-11-28).
- **Unfinished permanent progress:** the locket collection, Leprecondo furniture, the Black Thorn Ensemble (1 of 4 pieces owned: `black thorn crown`, 2027-01-01, [#597](https://github.com/sachamm/KoL/issues/597)) and CyberRealm's SLEEP(5).
- **The New-You Club's VIP levels are done**, confirmed by a live message. See [Correspondents](#correspondents).
- **Tattoos are read by `completion.read`** as unlocked image identifiers. The toy Cupid bow is also read there and rides on the phase's fights.
- The rest are either complete or have no permanent progress to make.

Suggested order for the phase, cheapest first: keep locket ride-alongs on fights that happen anyway, then spend leftover turns on Leprecondo furniture and targeted locket sweeps.

## What counts

Completionism is permanent progress only (Sacha, 2026-11-28). A row is left out when it is any of these:

- **Reset on ascension.** Unlocks KoLmafia marks as reset on ascension, and by Sacha's ruling familiar weight too.
- **A quest item.** An item whose description says "Quest Item" is taken away on ascension, so owning it is not a target. In ASH this is `item.quest`; `smmCItemCounts()` in `scripts/smmCompletion.ash` applies it.
- **Gone at the end of the day.** An item marked "This item will disappear at the end of the day". KoLmafia has no flag for this, so it is checked by hand before a row is added.

## Needs action

"Turns" are paid adventures at the turn value of 4,500 Meat unless the row says the work rides on fights that happen anyway.

| IoTM | State found | Action | Cost | Automatable |
|---|---|---|---|---|
| **Skeleton of Crimbo Past** (stocking full of bones) | Package in inventory. No such familiar in the terrarium; the nightly log never mentions it or knucklebones. | Use the package. | Sacha opened all three on 2026-11-28. | Done by hand. |
| **Legendary seal-clubbing club** (seal-clubbing club loot box) | Package in inventory. No club owned. The route lists its three skills as "pools available, no worker". | Use the package. | Opened 2026-11-28. | Done by hand. |
| **Meat Shield Maiden** (meat shield toddler) | Package in inventory. No such familiar. The route already has blessing workers that cannot run. | Use the package. | Opened 2026-11-28. | Done by hand. |
| **Combat lover's locket** | Owned and worn on Spacegate turns. Not complete: `completion.read` lists the missing monsters on each run ([Live read](#live-read)). KoLmafia r29462 lists 1,449 monsters that are copyable and not bosses. | Fight each missing monster once with the locket equipped. | One fight per monster. Free when the monster is met on a turn or free fight that happens anyway, at the price of an accessory slot. Otherwise 1 turn each, more for rare monsters. Some need a day pass, an event zone or a wish. | Yes, in two parts: keep the locket on whenever the current zone still holds a missing monster, and sweep zones with leftover turns. The live read gives the per-zone list. |
| **Black garden rose** (black rosebud) | **Locket done:** all five copyable maze monsters are photographed — the hollow-eyed angel statue and giant flamingo statue (2026-12-23), the rose garden gnome (2026-12-25), the rose garden ghost (2026-12-28) and the rose golem (2026-12-31, [#596](https://github.com/sachamm/KoL/issues/596)). The Weeping Cherub Statue is hatched and the rose demon's name (`demonName15`) is stored (both 2026-12-25, [#592](https://github.com/sachamm/KoL/issues/592)). **Black Thorn Ensemble (1 of 4):** `black thorn crown` acquired on 2027-01-01 ([#597](https://github.com/sachamm/KoL/issues/597)); `black thorn whip`, `black thorn sarong` and `black thorn necklace` (plus the tattoo) remain. | Take the remaining three Black Thorn pieces (`black thorn whip`, `black thorn sarong`, `black thorn necklace`) from the maze's chests. | Original full-ensemble estimate: about 1.05M to 1.3M ([garden plan](slot-plans/garden.md) 5.4). | Locket fights complete ([#596](https://github.com/sachamm/KoL/issues/596)). Ensemble: [#597](https://github.com/sachamm/KoL/issues/597); the route then claims the tattoo. |
| **Mushroom garden** (packet of mushroom spores) | **Done:** the Mushroom Masquerade tattoo (`mushtat`) was claimed on 2026-12-29 ([#598](https://github.com/sachamm/KoL/issues/598)). | None. | None. | Slabs came from mushroom breakdowns ([#595](https://github.com/sachamm/KoL/issues/595)). |
| **Hell's Bell Choir** (boxed Hell's Bell Choir) | **Done:** all seven demons are in the locket (the 2026-12-27 locket block, none refused) and the Cenobite Tattoo (`cenotat`) was claimed the same day ([#614](https://github.com/sachamm/KoL/issues/614), [#615](https://github.com/sachamm/KoL/issues/615)). The abdominous and boozehound demons' locket repeat drops were measured on 2026-12-30: without the Choir, they drop their capped foods and drinks ([#646](https://github.com/sachamm/KoL/issues/646), closed). | None. | None. | `smmdaily choir block` fought the demons; the route claimed the tattoo ([workshed plan](slot-plans/workshed.md) 9). |
| **TakerSpace letter of Marque** | **Done:** the Golden Pet Rock familiar is hatched and the Governor's Daughter's Fancy Finery tattoo is claimed (2026-12-25, [#614](https://github.com/sachamm/KoL/issues/614)). The jolly roger tattoo and the profane parrot were done before. | None. | None. | Done by hand. |
| **Pretentious Artist quest** (not an IoTM; every outfit tattoo waits for it) | **Done:** the quest is finished and the Scorched Skeleton Suit's tattoo (`sskeltat`) is claimed (2026-12-25, [#598](https://github.com/sachamm/KoL/issues/598)). | None. | None. | Sacha's approval, run by hand. The route claims later outfit tattoos whose pieces are held. |
| **Heartstone** | **Done:** all six words, BOOM, GONE, STUN, LUCK, BUDS and BUFF, are confirmed unlocked by the skill page (2026-12-25, [#649](https://github.com/sachamm/KoL/issues/649)). Unlocked words are permanent. | None. | None. | **Automated:** `completion.heartstone`, and `completion.read` checks the skill page. |
| **Leprecondo** | 24 of 27 furniture pieces discovered (KoLmafia `leprecondoDiscovered`, 2026-12-29). Missing: 16, 19, 26. | Adventure in each missing piece's zone with the Leprecondo in inventory. List under [Leprecondo furniture](#leprecondo-furniture). | A few turns per piece. | Yes. Only the wet bar could be reached this ascension, through the clan dungeon. **Automated:** `completion.leprecondo` looks for one piece a day (the first of a day takes 6 encounters in its zone, later ones 36 and more). |
| **CyberRealm** | Zone open (`crAlways`) and rolling daily. OVERCLOCK(10) and STATS+++ are learned (2026-12-26). SLEEP(5) is not: the 2026-12-29 report still lists it as missing. | Learn SLEEP(5) together with Sloth, around the Crimbo close, as Sacha decided on 2026-12-24: [Missing skills](missing-skills.md#the-cyberrealm-chips). | The chip's mall price. | Approved; Sacha runs `smmLearnSkills later` ([#567](https://github.com/sachamm/KoL/issues/567)). |
| **The Eternity Codpiece** (2026 Item of the Year) | Found, opened, and filled with five massive gemstones on 2026-12-26 ([#642](https://github.com/sachamm/KoL/issues/642)). A run on 2026-12-28 took all five out during a gear change. **Done:** the five massive gemstones were re-socketed on 2026-12-30, after [#776](https://github.com/sachamm/KoL/issues/776) (PR [#780](https://github.com/sachamm/KoL/pull/780)) fixed `dressup()` to empty only the nine body slots when it retries a failed maximize, and were verified intact across live dressups. | None. See [The Eternity Codpiece](#the-eternity-codpiece). | None. | Partly. KoLmafia inserts gems with `equip`. Outfits credit them ([#642](https://github.com/sachamm/KoL/issues/642)). |

### Leprecondo furniture

| # | Piece | Zone | Reachable now |
|---|---|---|---|
| 16 | fruit-smashing robot | Wartime Hippy Camp (Frat Disguise) | No, wartime only |
| 19 | kegerator | The Orcish Frat House (Bombed Back to the Stone Age) | No: the frat house was not bombed this ascension |
| 26 | fully-stocked wet bar | The Purple Light District | Clan dungeon (Hobopolis); see the [reach plan](leprecondo-reach-plan.md) |

### The Eternity Codpiece

Its current state is in [Needs action](#needs-action). This section is the research done before it was found.

The 2026 Item of the Year is the `discreetly-wrapped Eternity Codpiece`, which opens into The Eternity Codpiece. It was in Mr. Store from 2026-01-01; the forum announcement is titled "[2026 IotY: discreetly-wrapped Eternity Codpiece](https://forums.kingdomofloathing.com/vb/showthread.php?t=256055)". KoLmafia added support on 2026-01-02 ([kolmafia#3272](https://github.com/kolmafia/kolmafia/pull/3272)), and item IDs 12066 and 12067 fall between the December 2025 and January 2026 IoTMs. Researched for [#629](https://github.com/sachamm/KoL/issues/629) from files, KoLmafia and public sources. No account action was taken.

**What it is.** An accessory with All Attributes +5 and Single Equip (KoLmafia r29557 `modifiers.txt`). It has five gem slots. Each gem gives its own codpiece enchantment rather than its usual one, and KoLmafia lists 73 gems with those enchantments. The gems persist in the codpiece through ascension, and they can be taken out and put back at any time ([loathers.net analysis](https://loathers.net/analysis/2026-01-eternity-codpiece/), 2026-01-07). An inserted gem leaves inventory and comes back when removed ([kolmafia#3602](https://github.com/kolmafia/kolmafia/pull/3602)).

**What it does not have.** It has no daily charges, no zone, no locket monsters and no skills of its own. None of the sources names a tattoo or trophy. The package is tradeable, so its Display Case copy is a mall purchase; `smmIotmItems.ash` already maps the package to the codpiece. Its only completion work is filling the slots.

**KoLmafia support.** KoLmafia names the slots `$slot[codpiece1]` to `$slot[codpiece5]` and inserts a gem with `equip codpiece1 <gem>` (choice 1588, read back from `inventory.php?action=docodpiece`; `EquipmentRequest.java` at [02f3e33](https://github.com/kolmafia/kolmafia/blob/02f3e33b929ffa5c1d92de0b936d1490f46597c2/src/main/java/net/sourceforge/kolmafia/request/EquipmentRequest.java#L533)). It adds the gems' enchantments to the worn codpiece (`KoLCharacter.java` [line 5865](https://github.com/kolmafia/kolmafia/blob/02f3e33b929ffa5c1d92de0b936d1490f46597c2/src/main/java/net/sourceforge/kolmafia/KoLCharacter.java#L5865)). The maximizer credits them too, worn or not (checked in a logged-out KoLmafia r29555 for [#642](https://github.com/sachamm/KoL/issues/642), `tests/ash/smmCodpieceTest.ash`). Its pre-filter does score the codpiece on its own All Attributes +5 (`Evaluator.java` [line 918](https://github.com/kolmafia/kolmafia/blob/02f3e33b929ffa5c1d92de0b936d1490f46597c2/src/main/java/net/sourceforge/kolmafia/maximizer/Evaluator.java#L918)), but that drops only items that would lower the score ([line 1050](https://github.com/kolmafia/kolmafia/blob/02f3e33b929ffa5c1d92de0b936d1490f46597c2/src/main/java/net/sourceforge/kolmafia/maximizer/Evaluator.java#L1050)). The shortlist is then ranked by speculating each item in the current equipment ([line 1235](https://github.com/kolmafia/kolmafia/blob/02f3e33b929ffa5c1d92de0b936d1490f46597c2/src/main/java/net/sourceforge/kolmafia/maximizer/Evaluator.java#L1235)), and the current equipment includes the five gem slots, which KoLmafia keeps whether or not the codpiece is worn (it reads them from api.php's `eternitycod`). So `maximize item` puts on a codpiece holding a massive gemstone ahead of +5 accessories, and an smm item outfit (`item, 0.5 meat, ...`) wears it with five, with no bonus. A `bonus` would count the gems twice, so the scripts add none. `includeCodpieceGemsInOutfits` (default `false`) saves the gems with custom outfits.

**Garbo.** Garbo has no codpiece code (garbage-collector `main` at [bb3bf55](https://github.com/loathers/garbage-collector/tree/bb3bf55006ec9debf79c30125a6975c20ac25ce5), 2026-12-24); libram has helpers that read the gem slots, which garbo does not call. Garbo dresses through libram's `Outfit.dress()`, which runs KoLmafia's maximizer, with Meat Drop and Item Drop weighted at their values (`packages/garbo/src/outfit/lib.ts`, `applyDropValues`). So its outfits credit the gems the same way, whether or not the codpiece starts the day equipped: they wear it when Item Drop +50 at garbo's item value beats the accessory it displaces. This is from the source and the offline maximizer check; no garbo run has worn it yet.

**A gem that is also an accessory.** When a Heartstone, blood cubic zirconia or Peridot of Peril sits in the codpiece, KoLmafia counts it in `equipped_amount()` and `available_amount()`, though `have_equipped()` and `item_amount()` say no, and the maximizer plans to wear it as an accessory as well (`fail & equip acc1 Peridot of Peril`), an equip it cannot carry out. `scripts/smmCodpiece.ash` counts only copies outside the codpiece (`smmWornAmount`, `smmWearableAmount`); the route, the Peridot, Monodent and club workers and the completion phase use those counts, the route's `smmIREquip` refuses such a gem and prints the `unequip codpieceN` that frees it, and `dressup()` adds `-equip <gem>` for it.

**Which gems.** These were compared with Tquilla's holdings on 2026-12-05 and [pricegun](https://pricegun.loathers.net/api/876,5995,11976) prices on 2026-12-24:

| Five of | Codpiece enchantment | Held | Price each | Verdict |
|---|---|---|---|---|
| massive gemstone | Item Drop +10 each, +50% | 0 | 2,000 | **Use.** About 10,000 Meat for the set. It strictly beats Mayor Ghost's sash (Item Drop +30, Meat Drop -30), which was equipped 75 times in the session logs of 2026-12-22 to 24. Five gemstones tie the barrel ring, which loathers.net names as a top +item accessory. |
| unblemished pearl | Adventures +1 each, +5 | 78 | 72,000 | No. The rollover outfit (`maximize adventures`) already has at least three owned accessories worth +6 to +9: Elf Guard insignia (general) +9; gingerbeard +6, or +9 in December; and grandfather watch, Spacegate scientist's insignia or Treads of Loathing +6. So +5 never makes it. |
| incredibly dense meat gem | Meat Drop +30 each, +150% | 0 | 607,000,000 | No. The price rules it out. |

The IoTM gems fit too. In KoLmafia, Heartstone gives Familiar Weight +5 and the Heartstone skills from the codpiece, and blood cubic zirconia gives its skills. Peridot of Peril gives only +20 HP and MP there. loathers.net says the IoTM gems keep their skills, but no source says whether the Peridot monster choice works from the codpiece. Moving them in would free accessory slots, but it would cost gemstone slots. The route's workers wear each one as a separate accessory, so leave them out. Since [#642](https://github.com/sachamm/KoL/issues/642) a worker that finds one in the codpiece skips that work instead of failing on it (the route's equip also says how to take it out); wearing them from the codpiece is not built.

## Needs a live read

Nothing can be said about these from files.

| IoTM | What is unknown | How to read it | Likely action |
|---|---|---|---|
| Combat lover's locket | Which monsters it holds. | `smmdaily run completion.read` | See [Needs action](#needs-action). |
| IoTM tattoos and trophies | FantasyRealm, Spacegate, PirateRealm, TakerSpace, burning leaves, Interesting Coin and similar tattoos; the state capture does not include tattoos. | Read the tattoo page. | Buy or craft any that are missing with the item's own currency. |

### Live read

`smmdaily run completion.read` is read-only. It opens the locket's reminisce page, which uses no charge, and writes `data/smm-completion-live-<player id>.txt`: the count held, and one line per missing copyable non-boss monster with the zones KoLmafia lists for it. If the locket can't be read, the file says `locket.unread` instead. The task runs as part of every daily run.

The same file lists the skills ([#574](https://github.com/sachamm/KoL/issues/574)), from what KoLmafia already holds for the character. It reads no book and buys nothing. After the `captured` line with the game date, the fields are separated by tabs:

| Line | Fields |
|---|---|
| `skills.known` | Permable skills known, permanent ones included |
| `skills.permanent` | Skills already permanent, and how many of them in softcore only |
| `skills.missing`, `skills.unobtainable`, `skills.notpermanent` | How many lines of each kind follow |
| `skill.missing` | Id, name, then each item KoLmafia says teaches it with the copies held: `A Crimbo Carol, Ch. 5: 0 \| A Crimbo Carol, Ch. 5 (used): 1 (storage 1)` |
| `skill.unobtainable` | Id, name, and why it can no longer be obtained |
| `skill.notpermanent` | Id and name of a known skill that isn't permanent |

- **Only skills KoLmafia marks as permable are counted.** It marks 444 in r29555.
- **Copies** are counted in inventory, the closet, Hagnk's (`storage`) and the Display Case, not in the mall store. A "(used)" copy can teach its skill again, but some only while playing the skill's own class.
- **An empty last field** on a `skill.missing` line means KoLmafia knows no item that teaches it. [Missing skills](missing-skills.md#no-tradeable-source) gives the other sources, and the cheapest one for each skill.
- **Skills that can no longer be obtained** come from the table there, copied as `kSmmCSkillGone` in `scripts/smmCompletion.ash`; change both together. If a copy of the item is held, the skill counts as missing instead.
- **`skills.unread`** means KoLmafia had no skills for the character, so nothing is called missing.

The skill lines are tested offline. Their first logged-in run is part of [#567](https://github.com/sachamm/KoL/issues/567).

### Ownership check

The same file lists where each of the 130 items in [Ownership](#ownership) is ([#641](https://github.com/sachamm/KoL/issues/641), [#816](https://github.com/sachamm/KoL/issues/816)). The items are written out in `scripts/smmOwnership.ash` (`kSmmOwnIotm`, `kSmmOwnIoty`), not worked out from dates or item numbers, so the Horsery and the Laughing Stock stay out; change that list and this audit together. For each item it looks for the package and what the package turns into. Its sources are KoLmafia's record of inventory, closet, Hagnk's (`storage`), the Display Case, what is worn or on a familiar in the terrarium, the campground, workshed and garden, owned familiars, the unlock preferences and skills, and the correspondent list on the Options page. Those are the only things it reads; it uses, opens and moves nothing. The fields are separated by tabs:

| Line | Fields |
|---|---|
| `ownership` | How many were found, unconfirmed and unread, and how many are covered (130) |
| `owned` | `iotm` or `ioty`, package item id, package name, and every place it was found: `Time-Spinner (storage 1)`, `package: boxed Hell's Bell Choir (inventory 1)`, `terrarium: Grey Goose`, `used: hasAutumnaton=true`, `used: knows Just the Facts`, `installed: mushroom garden`, `Options page: New-You Club` |
| `ownership.unconfirmed` | The same first three fields, then what was looked for, for an item the statement covers but the account does not show |
| `ownership.unread` | The same, for a correspondent when the Options page could not be read. `ownership.unread` with a single field means KoLmafia held no inventory or campground for the character, and nothing is flagged |
| `notowned.found` | How many of the seven items under [Not owned](#not-owned) were found |
| `notowned` | Package id, name and where, for each of those found |
| `codpiece` | What each of The Eternity Codpiece's five gem slots holds, and how many massive gemstones ([#642](https://github.com/sachamm/KoL/issues/642)) |

The task prints one row with the counts and the names of up to ten unconfirmed items. It prints another row for each not-owned item found, with what that sets off: for the Beer Garden, the garden plan's "an unowned seed is acquired" row ([garden plan](slot-plans/garden.md), section 6); for the Xi Receiver Unit, the correspondence plan's Xi steps ([correspondence plan](slot-plans/correspondence.md), section 5); either plan then needs a council re-score. The detection hints follow av-snapshot's Mr. Store list and were checked against KoLmafia r29587's data (plus January 2027's `packaged pegasus petasus` -> `pegasus petasus`, [#816](https://github.com/sachamm/KoL/issues/816)). The lines are tested offline (`tests/ash/smmOwnershipTest.ash`). Their first logged-in run records where The Eternity Codpiece is, for [#629](https://github.com/sachamm/KoL/issues/629). A further row, `Eternity Codpiece`, lists its five gem slots with the next step: take out a Heartstone, blood cubic zirconia or Peridot of Peril held there, else fill the slots with massive gemstones (`tests/ash/smmCodpieceTest.ash`).

### Correspondents

The correspondent subscriptions (Eudora) are account flags, listed only under "Choose your Active Correspondent" on the game's Options page. **The correspondent task ([#578](https://github.com/sachamm/KoL/issues/578)) read that list on 2026-12-24: it holds New-You Club, Our Daily Candles and Black and White Apron, and nothing else** (`Tquilla_20261224.txt:4923`).

| Subscription | Owned? | Further evidence in the archived session logs (2016-09-01 on) |
|---|---|---|
| New-You Club | Yes | Form used on 2017-05-01 (`TQuilla_20170501.txt:1799`) |
| Our Daily Candles | Yes | Order form used on 2021-08-02 (`TQuilla_20210802.txt:20731`) |
| Black and White Apron | Yes | Enrollment form used on 2024-01-28 (`Tquilla_20240128.txt:1200`) |
| Xi Receiver Unit, My Own Pen Pal kit, GameInformPowerDailyPro | No | Not on the Options page, and no log shows one being used |

Sacha's 2026-12-24 statement ([Ownership](#ownership)) does not change the last row. My Own Pen Pal kit (May 2011) and GameInformPowerDailyPro (February 2013) were Items of the Month before the Time-Spinner. The Xi Receiver Unit is older too (KoLmafia item 7730; the Time-Spinner is 9104), and since sold only as KoL Con merchandise (KoL wiki, read 2026-12-24). The three owned correspondents are the only ones from the Time-Spinner on: New-You Club (May 2017), Our Daily Candles (August 2021) and the Black and White Apron (Item of the Year 2024).

Only the New-You Club has permanent progress: VIP points, one for each finished quest.

| IoTM | State found | Next level | Done at |
|---|---|---|---|
| **New-You Club** | All five levels, confirmed by a live New-You message on 2026-12-27, and Incredible Self-Esteem has been cast since ([#578](https://github.com/sachamm/KoL/issues/578)). | None. The levels are at 1, 7, 14, 21 and 30 points; later ones only repeat the custom title. | 30 points: **done** |

The older logs had already shown more than 30 points, before any log stated a total:

- **At least 21 by 2017-08-22.** Ascension 44 started that day knowing Incredible Self-Esteem (`TQuilla_20170822.txt:8806`), which comes only from the level at 21 points. It was still cast on 2021-08-01 (`TQuilla_20210801.txt:3020`).
- **At least 12 more in May 2019.** Between `TQuilla_20190512.txt:12963` and `TQuilla_20190528.txt:4818` the Affirmation Cookies in inventory went from 3 to 15, with storage and the Display Case unchanged. No purchase is logged, and both days are in ascension 114. A cookie comes from a finished quest, from the first message of an ascension, or from another player.
- **The totals agree.** From the form's first day to 2019-02-09 at least 294 cookies arrived without a logged purchase: 220 held (`TQuilla_20190209.txt:17333`) and 75 eaten or turned into fuel, less one bought. The 86 ascensions in that time explain at most 86 of them.

`completion.read` prints a New-You row: the points recorded from a message (`smm.eudora.newYouPoints`, first recorded on 2026-12-27, [#578](https://github.com/sachamm/KoL/issues/578)), the next level, and whether Incredible Self-Esteem is known. That skill can't be made permanent, so it is not in the skills report; it comes back with the first New-You message of each ascension. A recorded total under 30 would contradict the logs, and the row then says to reopen [#580](https://github.com/sachamm/KoL/issues/580).

## Blocked or needing a decision

- **The Mimic DNA bank is not a personal collection.** The bank is shared by all players, and a monster becomes extractable after 100 donations game-wide, so donating eggs is a community contribution and not completion work. The locket is the only per-monster copier collection found.
- **Wartime zones.** The fruit-smashing robot and the kegerator are Leprecondo pieces in zones that depend on the war. Discoveries are kept across ascensions, so they can wait for a future run; on day 842 with the war over the checklist should count them as out of reach for now.
- **Clan zones.** Hobopolis and Dreadsylvania hold Leprecondo furniture. Clan items are out of scope, but these unlock progress on non-clan IoTMs, so they are listed.

## Checked, nothing to do

Complete on the evidence available:

- **Gingerbread City:** clock, retail district and sewers unlocked, extra adventures bought and the train schedule studied 10 times. Sacha confirmed the last two on 2026-11-28; KoLmafia had never watched them, so `data/smm-prefs.txt` sets `gingerExtraAdventures=true` and `gingerTrainScheduleStudies=10` on every machine. The dig, law, gym and blackmail chains and the subway line reset on ascension and are excluded.
- **Lil' Doctor bag:** `doctorBagUpgrades=7`, which is the cap: one upgrade for each five house calls, up to seven (KoL wiki, read 2026-11-28). Further house calls only pay Meat.
- **Beach Comb:** all 11 beach heads unlocked.
- **PirateRealm:** all 18 Fun-a-Log unlocks, both skill books learned.
- **Spacegate:** all three vaccines unlocked.
- **God Lobster:** all five regalia owned.
- **Guzzlr:** platinum deliveries unlocked (428 bronze, 5,277 gold, 65 platinum), all three pieces of gear owned.
- **Emotion chip, Comprehensive Cartography, Pocket Meteor Guide, book of facts, August Scepter, 2002 Mr. Store Catalog:** skills learned, monolith installed.
- **FantasyRealm, Neverending Party, the LOV Tunnel, the Speakeasy, the Getaway Campsite, the voting booth, Boxing Daycare, the Shadow Rifts:** open.
- **Time-Spinner:** 6,276 medals.

No permanent progress to make, daily use only (see the ledger): potted tea tree, Space Jellyfish, Robortender, Kremlin's Greatest Briefcase, genie bottle, XO Skeleton, pantogram, mumming trunk, garbage tote, SongBoom BoomBox, Cat Burglar, Bastille Battalion, Kramco, vampyric cloake, Cosplay Saber, moon-rune spoon, Pocket Professor, pill keeper, Red-Nosed Snapper, Retrospecs, Bird-a-Day calendar, Powerful Glove, Left-Hand Man, Iunion Crown, SpinMaster lathe, Cargo Cultist shorts, latte mug, autumn-aton, candy cane sword cane, Everfull Dart Holster, bat wings, retro superhero cape, the Crimbo ghosts' box, fresh coat of paint, miniature crystal ball, potted power plant, backup camera, Shorter-Order Cook, familiar scrapbook, fire extinguisher, Daylight Shavings Helmet, cursed magnifying glass, cosmic bowling ball, unbreakable umbrella, MayDay contract, June cleaver, designer sweatpants, tiny stillsuit, Jurassic Parka, cookbookbat, Hobo in Sheep's Clothing, S.I.T. certificate, pay phone, monkey's paw, Cincho de Mayo, Patriotic Eagle, Jill-of-All-Trades, burning leaves, spring shoes, Apriling band helmet, Mayam Calendar, Roman Candelabra, tearaway pants, Sept-Ember Censer, McHugeLarge duffel bag, April Shower Thoughts shield, Peridot of Peril, prismatic beret, Möbius ring, Monodent of the Sea, blood cubic zirconia, shrunken head, Archaeologist's Spade, Baseball Diamond, legendary pasta wand, Sword of S Words, Cup of 13s, Interesting Coin, legendary acorndion, pegasus petasus (no permanent unlock or preparation known beyond opening the package per [#615](https://github.com/sachamm/KoL/issues/615); [#816](https://github.com/sachamm/KoL/issues/816)).

One slot, several owners. Being "prepared" here means owning each so it can be swapped in:

- **Workshed:** the model train set has been installed since 2026-12-17. The TakerSpace, Asdon Martin, diabolic pizza cube, cold medicine cabinet and Hell's Bell Choir (opened) are owned and take turns as the [workshed plan](slot-plans/workshed.md) says. These six are every workshed Item of the Month from the Time-Spinner on. Sacha decided on 2026-12-25 to put the pizza cube, which has no use, in the Display Case: a recorded exception to "prepared" ([#609](https://github.com/sachamm/KoL/issues/609)). The Little Geneticist DNA-Splicing Lab (April 2014) and the portable Mayo Clinic (May 2015) are older, and Sacha confirmed on 2026-12-24 that neither is owned.
- **Garden** (the slot itself; what the black rose garden still needs is under [Needs action](#needs-action)): mushroom is installed. Thanksgarden, tall grass, rock and black rose are owned: every garden Item of the Month from the Time-Spinner on. Gordon Beer's Beer Garden Catalog is older than the Time-Spinner (KoLmafia item 6750) and since sold as KoL Con merchandise, so the statement does not cover it, and no beer seeds are on file. The pumpkin, peppermint, skeleton and winter gardens are older than the Time-Spinner.

Several of the daily-use items have abilities the route does not use yet. Those are listed in the "Remaining specialized abilities" column of the [IoTM route](iotm-route.md#current-executor-coverage-newest-first) and are not repeated here.

## Excluded: resets on ascension

These are wiped when Tquilla ascends, so they are not completion work. KoLmafia marks each preference as reset on ascension. Sacha set the last two rows on 2026-11-28.

| IoTM | What resets | State on 2026-11-28 |
|---|---|---|
| Latte lovers member's mug | Unlocked ingredients (`latteUnlocks`) | 10 of 55 |
| Autumn-aton | Upgrades (`autumnatonUpgrades`) | 7 of 9 |
| Candy cane sword cane | Once-per-ascension choices (`candyCaneSword*`) | 7 of 12 taken |
| Gingerbread City | Subway line, dig, law, gym and blackmail chains | None done |
| Everfull Dart Holster | Perks (`everfullDartPerks`) | 20 |
| Bat wings | Bat Hole shortcuts (`batWings*`) | 4 of 4 |
| Cargo Cultist shorts | Emptied pockets (`cargoPocketsEmptied`) | 428 of 666 |
| Boxing Daycare | Toddlers, equipment and instructors | Not audited |
| Heartstone | Loose letters only. Unlocked words are kept. | No letters |
| Kremlin's Greatest Briefcase | Briefcase upgrades | Not audited |
| IoTM familiars | Familiar weight and training | 13 under 20 lb |
| Trick-or-Treating Tot | The four costumes not owned (robot, liberty, eyeball, clown) are quest items. | 6 of 10 owned |

Finishing these can still pay for itself within a long ascension. That is a question for the [resource ledger](resource-ledger.md), not for completionism.

## Ownership

Sacha, 2026-12-24 ([#626](https://github.com/sachamm/KoL/issues/626)): Tquilla owns every Item of the Month from the Time-Spinner onward and every Item of the Year from Retrospecs onward, with two exceptions Sacha named later that day (below). This replaces the reading of files that this audit started from. The ranges come from the tables on the KoL wiki's [Mr. Store](https://wiki.kingdomofloathing.com/Mr._Store) page, read 2026-12-24.

| Range | Count | Notes |
|---|---|---|
| Items of the Month, September 2016 (Dear Past Self Package, the Time-Spinner) to January 2027 (packaged pegasus petasus) | 126, of which 123 count | One a month. October 2024 had two: bat wings and the clan photo booth. Three are clan furnishings, out of scope under the [aftercore goals](aftercore-goals.md#completionism): Clan Carnival Game (February 2018), clan underground fireworks shop (July 2021) and photo booth sized crate (October 2024). January 2027 (`packaged pegasus petasus`, [#816](https://github.com/sachamm/KoL/issues/816)) is tracked in the covered range; live `completion.read` confirms account holdings once acquired/opened. |
| Items of the Year, 2020 to 2026 | 7 | Retrospecs (2020), fresh coat of paint (2021), cursed magnifying glass (2022), Hobo in Sheep's Clothing (2023), Black and White Apron (2024), CyberRealm keycode (2025), Eternity Codpiece (2026). |

Sacha's corrections the same day settled the eight items this audit had listed as not owned. KoLmafia item numbers are given; the Time-Spinner is 9104 and Retrospecs 10432.

- **Owned:** The Eternity Codpiece (12066 and 12067), the 2026 Item of the Year. See [its section](#the-eternity-codpiece).
- **Not owned, exceptions to the statement:** the Horsery contract (9527, 2017) and the Portable Laughing Stock (12269 and 12270, 2026). The wiki does not list either as an Item of the Month: the Horsery was a Mr. Store item sold from August 10, 2017 to August 10, 2018, and the Laughing Stock is sold at the KoL Con 13 Merch Table. A Horsery contract was bought on 2017-08-10 (`TQuilla_20170810.txt:1416`), but it is in no capture and KoLmafia has `horseryAvailable=false`.
- **Not owned, older than the Time-Spinner:** Gordon Beer's Beer Garden Catalog (6750), the Xi Receiver Unit (7730, also sold as KoL Con merchandise) and the lucky Tam O'Shatner (1539, made by zapping the 2005 lucky Tam O'Shanter).
- **Not owned, not Items of the Month:** the wardrobe-o-matic (11390, crated 11394) and the Allied Radio Backpack (11933, packed 11932), both KoL Con 13 merchandise from the Time-Twitching Tower.

The statement does not cover the following, and the files show all of them owned:

- **Items of the Year 2017 to 2019:** the Optimistic Candle, Garbage Fire and Elf Operative, in the terrarium on 2026-11-27.
- **deed to Oliver's Place:** a Mr. Store item from November 2022 to January 2024, never an Item of the Month (`ownsSpeakeasy=true`).
- **potted tea tree:** KoL Con merchandise, in the campground.

The 2026-12-04 av-snapshot list has 141 entries from the Time-Spinner through December 2026: the 122 Items of the Month through the Hell's Bell Choir and 7 Items of the Year above, the three earlier Items of the Year, the Speakeasy deed, the tea tree and the seven items not owned. Its order put the KoL Con items next to the Time-Spinner, which is why this audit once counted them as Items of the Month. January 2027's `packaged pegasus petasus` ([#816](https://github.com/sachamm/KoL/issues/816)) was released after that av-snapshot list and brings the covered IoTM count to 123 (130 total covered).

### Where they are

All 135 covered/owned items, from the 2026-11-27 capture unless a row says otherwise. Every location is as of that date and is to be confirmed live; an item in no file is marked so. `completion.read` checks the 130 the statement covers on every run: the `owned` and `ownership.unconfirmed` lines in `data/smm-completion-live-<player id>.txt` ([Ownership check](#ownership-check), [#641](https://github.com/sachamm/KoL/issues/641)) supersede this table once it has run logged in.

| Where | Items |
|---|---|
| Pending live confirmation (January 2027 IoTM) | `packaged pegasus petasus` / `pegasus petasus` ([#816](https://github.com/sachamm/KoL/issues/816); no permanent unlock or preparation known beyond opening the package per [#615](https://github.com/sachamm/KoL/issues/615)) |
| In no capture or session log | The Eternity Codpiece ([its section](#the-eternity-codpiece)) |
| Boxed in inventory on 2026-12-05, since opened by Sacha | Hell's Bell Choir ([#615](https://github.com/sachamm/KoL/issues/615)) |
| Boxed on 2026-11-27, opened by Sacha on 2026-11-28 | stocking full of bones, seal-clubbing club loot box, meat shield toddler |
| Campground | TakerSpace (installed workshed on that date; the model train set since 2026-12-17), mushroom garden (installed), A Guide to Burning Leaves, potted tea tree, the Giant black monolith |
| Hagnk's | Thanksgarden seeds, cold medicine cabinet, Retrospecs, Iunion Crown, and the used Pocket Meteor Guide, Comprehensive Cartographic Compendium, emotion chip and book of facts |
| Worn | vampyric cloake, Daylight Shavings Helmet, June cleaver; the miniature crystal ball on the Hobo in Sheep's Clothing |
| Terrarium | The IoTM familiars, the Crimbo ghosts from the box o' ghosts among them, and the Item-of-the-Year familiars: Optimistic Candle, Garbage Fire, Elf Operative and Hobo in Sheep's Clothing |
| Used: a zone, skill or flag | Gingerbread City, LOV Tunnel, Spacegate, FantasyRealm, Neverending Party, voting booth, Boxing Daycare, PirateRealm, Getaway Campsite, cosmic bowling ball, MayDay contract, autumn-aton, shrunken head, Interesting Coin, the Speakeasy; the three correspondents (Options page, 2026-12-24) |
| Inventory | Everything else, including the Asdon Martin keyfob, diabolic pizza cube and model train set, and the tall grass, rock and black rose seeds |

## Not owned

Out of scope until bought (Sacha, 2026-12-24; see [Ownership](#ownership)):

- **Exceptions to the statement:** Horsery, Portable Laughing Stock. Neither is an Item of the Month on the wiki.
- **Older than the Time-Spinner:** Beer Garden, Xi Receiver Unit (also KoL Con merchandise), lucky Tam O'Shatner.
- **Not Items of the Month** (KoL Con 13 merchandise): wardrobe-o-matic, Allied Radio Backpack.

No file shows any of them as owned. The Eternity Codpiece was listed here until 2026-12-24; it is the 2026 Item of the Year and owned. Nothing older than the Time-Spinner is owned, which also rules out the Snojo, the Chateau, the Source Terminal, Witchess, the elemental airports and the other older zones the goal names. Without a charter an airport can still be opened for a day with a ticket: garbo buys Dinseylandfill tickets for Barf Mountain, and `yachtzee.access` can buy Spring Break Beach tickets (off since 2026-12-24, #177) ([unlock availability](resource-ledger.md#unlock-availability-december-1323-2026)). The New-You Club, Our Daily Candles and the Black and White Apron were once listed here or left open; the logs show all three are owned ([Correspondents](#correspondents)).

## Not covered, and what the phase needs next

Zones no IoTM opens, shop gear never bought with an IoTM currency, and the live checks and tattoo reader the phase still needs are tracked in [#155](https://github.com/sachamm/KoL/issues/155), [#165](https://github.com/sachamm/KoL/issues/165) and [#166](https://github.com/sachamm/KoL/issues/166).

## Consumable tattoo acquisition (December 4)

Ten kit mappings now link the actual unlocked sigils to Spacegate,
FantasyRealm, Bastille, Party, Guzzlr, burning leaves, TakerSpace, CyberRealm,
and Interesting Coin's bear/bull tattoos. `completion.read` reports each kit's
state, current holdings and physical currency recipe where native data knows it.
The mappings follow the maintained
[av-snapshot tattoo register](https://github.com/m-e-meyer/av-snapshot/blob/main/RELEASE/data/av-snapshot-tattoos.txt),
not the kit's own item artwork.

The IoTM route can use an owned spare kit, trade surplus physical currencies
at an accessible native coinmaster, burn 11,111 leaves, or craft the TakerSpace
kit from 6 rum, 1 anchor, 1 mast and 6 gold. Unknown acquisition recipes never
become free purchases. Existing Museum stock, currency reserves, competing
resource uses and current-epoch holds are preserved. TakerSpace inputs use
conservative opportunity prices based on competing products.

Permanent progress uses the existing `smm.IR.collectionBudget` loss allowance
(zero by default). Its utility score is separate from Meat income. Each worker
reads the actual tattoo page immediately before acquisition, verifies exact
inputs and the kit count, uses one kit, and requires the new sigil on a fresh
page with unchanged turns, adventures, Meat and MP. An unreadable page cannot
claim a missing tattoo. A kit produced for this unlock is consumed in the same
worker, preserving previously held copies. `smm.IR.tattoos=false` disables it.

Current KoLmafia passes 164 completion checks plus the shop and liquidation
regressions. No live kit was acquired or consumed. Outfit-based tattoos and
trophies are tracked separately in [#155](https://github.com/sachamm/KoL/issues/155).

## Owned outfit tattoos and trophy discovery (December 4)

The route reads outfit names and tattoo images from KoLmafia's own functions
(`all_normal_outfits()`, `outfit_tattoo()`), not from `data/outfits.txt`: a
script reads KoLmafia's built-in files as empty when KoLmafia runs in a folder
reached through a junction ([#689](https://github.com/sachamm/KoL/issues/689)).
An empty list is reported as unreadable. It covers the FantasyRealm, PirateRealm, Guzzlr, lathe,
Governor's Daughter and Black Thorn outfits. A missing tattoo becomes a free
completion candidate only after the artist quest is finished and every required
wearable piece is already in inventory or equipped. It does not acquire pieces.
The worker verifies the outfit, visits the artist through whichever of his two
links the Wrong Side of the Tracks shows ([#598](https://github.com/sachamm/KoL/issues/598)), requires
the unlock response and the new sigil on a fresh tattoo page, and checks that
holdings, paid turns, adventures and cash did not change. The route's existing
persistent equipment restoration applies on success, refusal and interruption.

`completion.read` also reads `trophies.php` and the Trophy Hut. Owned IDs/names
and currently offered IDs are reported separately; eligibility is not guessed
from character statistics. Installation costs 10,000 Meat according to native
`TrophyHutRequest`; discovery buys nothing. Unreadable pages are reported as
unknown. These parsers and logged-out worker refusals pass the 170-check
completion fixture. Source references: KoLmafia's `EquipmentDatabase`, `ArtistRequest`,
`TrophyRequest` and `TrophyHutRequest`. No live claims were attempted.

The integrated reader retains the fourteen-kit discovery/cost report alongside
the route's supported acquisition workers and owned-outfit claims. Shared kit
sigils are checked for agreement between reporting and execution. In particular,
Bear Tattoo uses the unlocked `beartat` sigil from av-snapshot's tattoo register;
`beartat2` is not used as the owned-tattoo receipt. Discovery-only kits do not
become automatic purchases merely by appearing in the report.

Tattoo recipe discovery now treats an absent native seller as an unpriced kit,
while retaining explicit leaf and TakerSpace recipes. Discovery cannot crash
by passing a missing seller to native coinmaster pricing.
