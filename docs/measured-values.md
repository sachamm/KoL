# Measured values for the choosers

Seven optional choosers wait for a measured value before they act: workshed, Möbius, Mayam, Fiesta Exit, Monodent (wave and lightning), Club 'Em Back in Time and Club 'Em Across the Battlefield ([#155](https://github.com/sachamm/KoL/issues/155), [#173](https://github.com/sachamm/KoL/issues/173)). This page says where each value comes from, what the evidence is, and what is still unknown.

The rule: a row is an observed use, with its source, day and number of uses. An estimate is never written as a measurement.

## The recorder

`scripts/smmMeasure.ash` keeps one ledger, `data/smm-measure-v2-<player id>.txt`, with a backup copy beside it. Each row is one use: the paid turns, Meat, MP, items and effects it returned.

- **Passive.** At the close of a normal `smmdaily` run, `close.report` reads the day's session log and adds every Möbius choice and Mayam combination, whoever made it. Garbo makes nearly all of them. Reading a log twice adds nothing.
- **From past logs.** `measure scan 30` reads the last 30 days of session logs (up to 120).
- **Older ledger.** A `smm-measure-v1-` file is no longer read and can be deleted: `measure scan 30` rebuilds its rows from the logs.
- **Status.** `measure status` prints, for each option, the number of uses, the mean and its 95% range, the age, and whether that is enough.

`status` and `scan` use no turns or Meat and do not change the character. They may ask Pricegun for the price of the few items involved.

A value counts as **enough** with at least five uses in the last 30 days and a 95% range that is all above zero, or all at or below it. Items are priced when the ledger is read, at 90% of Pricegun's average sale. An item without a price counts as 0, so when Pricegun is down the choosers fall back to doing nothing. Effects are listed but given no Meat value. Rows are deleted after 120 days.

## Where each chooser stands

| Chooser | Verdict | How it is kept up to date |
|---|---|---|
| Workshed | Settled: keep `smm.workshed.target = model train set` | Nothing to measure |
| Möbius | Measured from logs: alarm when offered, otherwise the nap | Passive |
| Mayam | Settled: garbo's plan; the other plan differs by about 2,000 Meat a day or less | Passive |
| Fiesta Exit | Settled: Shadow Rift; no other target is planned | Nothing to measure |
| Monodent wave | Unused: garbo dresses for a flooded Barf Mountain but does not price it, and has no sea zone to farm instead ([#605](https://github.com/sachamm/KoL/issues/605)) | Nothing yet |
| Monodent lightning | Settled: no target | Nothing to measure |
| Back in Time | **Unknown**: never cast | One supervised session, then every cast the route makes |
| Across the Battlefield | **Unknown**: never cast | One supervised session, then every cast the route makes |
| Into Next Week | Garbo already uses all five a day | Nothing to measure |

### Workshed

The figures are in the [workshed slot plan](slot-plans/workshed.md): the model train set about 174,000 Meat a day, the Asdon Martin 54,000 to 66,000, the cold medicine cabinet 24,000 to 45,000, the TakerSpace 11,000 to 12,000. These are that plan's estimates, not measured rows, but the train set leads by more than twice any of the others' range, so no plausible error changes the choice. `smm.workshed.valuesFile` stays unset and `smm.workshed.target` decides.

### Möbius

The session logs from November 16 to December 23, 2026 hold 335 choices, all made by garbo: 168 naps, 166 alarms and one cupcake.

- "Go back and set an alarm" gave one clock every time. A clock averages about 5,200 Meat on Pricegun and lists at 5,000 in the mall.
- "Go back and take a 20-year-long nap" gave 30 turns of Older than You Look, which has no Meat value here. It opens the alarm for a later choice.

Garbo counts an option as its own reward plus half of the option it opens, and `smmMobiusMeasured()` does the same with the recorded uses. The next best product with a price, Susie's cupcake, sells for about 2,600, so the order does not depend on a close call. The step in Paradoxicity is not in the session log, so these rows leave it unchecked (a row in the values file has to state it); the item, effect and Meat are still checked after each choice. An option whose reward or Meat varied between uses gives no row. A row in `smm.IR.mobiusValuesFile` for the same label takes precedence.

The handler has never run in the game: garbo wears the ring, smmdaily's own fights normally do not.

### Mayam

Complete days in the logs:

| Plan | Days | Period |
|---|---|---|
| yam lightning yam clock; vessel yam cheese explosion; fur meat wall yam (smmdaily's established plan) | 70 | January to March 2025 |
| fur lightning eyepatch yam; vessel yam cheese explosion; chair meat yam clock (garbo) | 28 | November and December 2026 |

The clock, vessel, cheese, explosion, meat and fur symbols, and the stuffed yam stinkbomb (about 5,900 Meat), are in both. The established plan adds one yam (about 2,450 Meat), Walled In and a yam battery. Garbo's adds five free rests, the eyepatch and a tiny yam cannon. The battery and the cannon have no mall price. One yam against five rests is a difference of about 2,000 Meat a day or less, and its sign is unknown.

Garbo uses all the symbols before `good_night` reaches smmdaily's chooser, so the chooser has nothing left to decide on a normal day. No values file is needed. The recorder shows it if garbo changes its plan.

### Fiesta Exit

[#177](https://github.com/sachamm/KoL/issues/177) measured the Shadow Rift from 86 quests: each extra forced noncombat is worth about 4,830 Meat of shadow items and one 30-turn Shadow Waters. Sacha decided there that no other target is planned.

### Monodent

- **Lightning** needs a monster worth removing where the paid turns go. All three Barf Mountain tourists are marked `NOBANISH` in KoLmafia's monster data, so there is none.
- **Wave** adds 30% Meat and items to its zone and puts it underwater: about 75 Meat a tourist fight before the cost of underwater gear. It has never been cast. garbo (release 9dd27a88) would half handle it: in a flooded zone it asks for underwater gear, and wears the Monodent there without Fishy, but its Barf strategy still counts as dry land, so its buff choices ignore the underwater Meat penalty and no Fishy is planned. It never floods Barf itself. So casting first still risks the day's farming.
- **A sea zone instead of Barf** is not on offer ([#605](https://github.com/sachamm/KoL/issues/605)). garbo farms The Coral Corral or The Marinara Trench only when the Book of Facts gives Fishy for the sea cow or the giant squid. The fact depends only on class, path and monster, and for this character (Turtle Tamer, no path) KoLmafia r29555 computes Imagining Guts for the sea cow and a 10% MP restore for the giant squid. After an ascension, ask again without logging in: `effect_fact($class[Turtle Tamer], $path[none], $monster[sea cow])` with the new class and path. In aftercore a Pastamancer gets Fishy from the sea cow and an Accordion Thief from the giant squid.

### Back in Time and Across the Battlefield

Neither has been cast on this account, so the logs cannot answer. The nearest evidence is 23 free time cop fights between December 3 and 15, which averaged 345 Meat and 467 Meat of items. That is a guide to size only: Back in Time destroys the monster's own loot.

Across is likely to be small. At Barf Mountain one extra roll of a tourist's items is worth an estimated 40 Meat with no item drop bonus, and 275 to 450 in garbo's outfit.

## The supervised sessions

Both are one command. Look at the preview first; it changes nothing.

| Command | Paid turns | Meat | MP |
|---|---|---|---|
| `measure backtime preview` | 0 | 0 | 0 |
| `measure backtime run` | 0 for five casts | 0 | 0 |
| `measure across preview` | 0 | 0 | 0 |
| `measure across run` | 1 a cast, 5 at most | 0 | 0 |

Add a number to cast fewer: `measure across run 1`.

**Before starting:** be sober, have at least one adventure left (Across: one a cast), and wear the familiar and outfit to be measured. The command only swaps the weapon for the club, and swaps it back afterwards. Each cast is recorded with the familiar and gear worn, and only casts in the same gear are averaged, so use the same outfit if a second day is needed. Pick gear the account keeps: the route will put it on again.

**Back in Time** fights the fluffy bunny at The Dire Warren: the zone's only monster, with 1 HP, and a zone without wanderers. The Meat and items destroyed are 8 Meat and a bunny liver, so what is left is what a free fight pays through the familiar and outfit.

**Across** fights a Barf Mountain tourist. That fight costs a turn and pays its normal loot. KoLmafia's source gives the menu that follows: choice 1589, with each monster offered by its ID. The command picks the offered monster whose items should sell for the most.

**It stops** when a fight or menu is not the expected one, when Back in Time uses a turn, when Across reaches one turn a cast, or when Meat falls by more than 1,000. A wanderer is fought normally, without the skill, and is not counted. An unknown menu is left open with a copy in `data/smm-measure-menu.html`. Finish it in the browser, then `iotmroute reset` puts the outfit and auto-attack back.

**Afterwards** the command prints the mean, its range and whether that is enough. Five casts are one day's limit, and can be enough.

- If the casts are a clear gain, the IoTM route makes them each day from then on (action `2026-01.club.backtime.measured` or `2026-01.club.across.measured`). It uses the same code, puts the measured familiar and gear on first and restores yours afterwards. Every cast adds a row, so the value stays fresh. Across is counted after the value of its turn, and also waits until the item and Meat bonuses are within 10% of the average of the recent casts.
- If they are not, or the rows are older than 30 days, the route leaves the skill alone.
