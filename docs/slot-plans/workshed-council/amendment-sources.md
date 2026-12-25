# Workshed plan amendment: source paper

The cited facts behind the [#628](https://github.com/sachamm/KoL/issues/628) amendment to the [workshed plan](../workshed.md): every owned workshed, and the Hell's Bell Choir as an owned IoTM. Compiled 2026-12-25 by the amendment's author before the council met. It adds to the [original source paper](sources.md), which still holds for everything not restated here.

- **Code** was read at KoLmafia `main` `02f3e33b92` (the same head as the original paper). The local client is r29557 (`KoLmafia-29557.jar`), which contains `HellsBellChoirManager` and `HellsBellsCommand`.
- **KoLmafia data files** (`items.txt`, `monsters.txt`, `modifiers.txt`, `outfits.txt`, `fullness.txt`, `inebriety.txt`, `equipment.txt`, `defaults.txt`, `adventures.txt`, `combats.txt`) were read from the r29557 jar.
- **Prices** are a pricegun snapshot (`https://pricegun.loathers.net/api/<ids>`) taken 2026-12-25 about 00:00 UTC. Only item IDs were sent.
- **The KoL wiki** refused automated fetches on 2026-12-25 (HTTP 403 for the Choir, black sunglasses case and boxed Choir pages). Wiki facts below come from the original paper, which read the pages in a browser on 2026-12-24.
- **loathers.net** published an analysis of the Choir (`https://www.loathers.net/analysis/2026-12-hells-bell-choir/`), read in full on 2026-12-25.

## Which worksheds are owned

- **KoLmafia's list of workshed items** (`CampgroundRequest.workshedItems`): warbear jackhammer drill press, auto-anvil, induction oven, chemistry lab, high-efficiency still and LP-ROM burner; snow machine; spinning wheel; Little Geneticist DNA-Splicing Lab; portable Mayo Clinic; Asdon Martin; diabolic pizza cube; cold medicine cabinet; model train set; TakerSpace letter of Marque; Hell's Bell Choir. Sixteen in all.
- **Item numbers** (`items.txt`), which rise with release date: DNA lab 7382, Mayo Clinic 8260, **Time-Spinner 9104**, Asdon Martin keyfob 9508, pizza cube 10335, cabinet 10815, train set 11045, TakerSpace 11687, boxed Choir 12396, Choir 12397. Release months, from the original paper's wiki table: Mayo Clinic May 2015, DNA lab 2014, Asdon July 2017, cube November 2019, cabinet December 2021, train set December 2022, TakerSpace December 2024, Choir December 2026.
- **Sacha, 2026-12-24 (#626):** Tquilla owns every IoTM from the Time-Spinner (September 2016) onward. So six workshed IoTMs are owned: Asdon, cube, cabinet, train set, TakerSpace and Choir. The statement does not cover the DNA lab or the Mayo Clinic, and Sacha confirmed on 2026-12-24 that neither is owned. The warbear appliances, snow machine and spinning wheel are not IoTMs (original paper).
- **Where each is** (2026-12-05 state capture, `items` and `workshed`): installed, TakerSpace; inventory, Asdon Martin keyfob, diabolic pizza cube, model train set, **boxed Hell's Bell Choir**; Hagnk's storage, cold medicine cabinet. No DNA lab, Mayo Clinic, warbear appliance, snow machine or spinning wheel anywhere.
- **Since then** (session logs to 12-24): `use 1 model train set` on 12-17, followed by "You acquire an item: TakerSpace letter of Marque", so the TakerSpace went back to inventory. No log line uses, sells or moves the boxed Choir. On 12-24 the Choir's preferences were at their defaults: `hellsBellChoirBells=0000000`, `_hellsBellChoirDemonsDefeated=0`, `_vibratingDemonsDefeated=0`.
- **Choir goods already held, perhaps:** one Manhabbadon (12-06) and one Sheolive bread (12-10) came from a KoL Con memory after a Barf fight, not from the Choir. Whether they are still held was not checked.

## Hell's Bell Choir: mechanics

- **Bells** (`HellsBellsCommand`): seven bits. The left four choose a per-fight bonus: 0000 none, 0001 Muscle, 0010 Mysticality, 0011 Moxie substats, 0100 all substats, 0101 10 HP, 0110 10 MP, 0111 5 HP and MP, **1000 10 Meat**, 1001 familiar experience, 1010 to 1111 passive physical, hot, cold, spooky, stench or sleaze damage. The right three choose the demon: 000 none, 001 knife-faced, 010 vibrating, 011 collector, 100 boozehound, 101 abdominous, 110 overdressed, 111 attentive. `hellsbells none` silences both.
- **Which monster is replaced** (`HellsBellChoirManager.getDemonReplacement`): the zone's encounterable monsters are sorted by the MD5 of `hellsbells:<zone id>:<monster id>`, and the left four bits, read as a number, pick `value mod count`. In a zone with one monster that monster is always picked.
- **At Barf Mountain** (zone 442; angry tourist 1758, horrible tourist family 1759, garbage tourist 1760), computed with that rule: the order is family, garbage, angry. So 0000, 0011, 0110, 1001, 1100 and 1111 pick the family; 0001, 0100, 0111, 1010 and 1101 the garbage tourist; 0010, 0101, 1000, 1011 and 1110 the angry tourist. This matches the original plan's council round 16.
- **KoLmafia support** (r29557): the `hellsbells [<bonus>] [<demon>]` command (it refuses unless the Choir is installed); `hellsBellChoirBells` (reset on ascension), set from choice 1643 (`ChoiceControl`) and from the command; `_hellsBellChoirDemonsDefeated` and `_vibratingDemonsDefeated` (daily), counted in `FightRequest`; and the ASH function `hells_bells_demon_replacement(location[, bells])`, which returns the monster the bells would replace (commit `009979e31a`, 2026-12-12). Choice 1643 is the Choir's own page; the bells are set with the form field `bells`.
- **loathers.net:** "The replacement only happens on natural encounters; this means it does not work on Peridot/Map the Monsters selections." "The demons can replace a total of 66 monsters per day." Bells can be changed "at any time" in aftercore, "every thirty turns" in a run. The vibrating demon is described as "transforming 7 delay turns into 7 free fights", which implies the other demon fights take a turn; no source says so directly.
- **Wiki (original paper):** "Replaces a monster in the places where you adventure with one of several stat-scaling demons (up to 66 per day)"; "Bells can only be reconfigured once every 30 turns while in-run, but you can turn them off at any time. You can reconfigure the bells as often as you want in Aftercore."

## The demons

`monsters.txt` 2547 to 2553. All have `Scale: 0`, `Init: -10000` and no Meat drop. Only the vibrating demon is `NOWISH`, and none is `NOCOPY`.

| Demon | Data | loathers.net |
|---|---|---|
| knife-faced | Cap 10,000 (the others 250) | "can scale up to 10,000 attack, defense, and HP" |
| vibrating | NOWISH | "the first 7 vibrating demons you encounter per day are free" |
| collector | | "will refract the drop table of every monster in the zone other than the monster that the collector replaced" |
| boozehound | Hades Bee's Knees, Manhabbadon, Vesperebus, each c30 | "a collection of 3 booze items, but only drop a maximum of 3 per day" |
| abdominous | steak Tartarus, Sheolive bread, Discuit, each c30 | the same for food |
| overdressed | gimp mask, harness, chaps 10 each; face-knife, pocketwatch, poppet, swizzle stick, bib, belt, lip coil 5 each | "10% for the base items and 5% for the accessories"; can be yellow-rayed |
| attentive | black sunglasses case, c0 | "very rarely" |

- **Consumables** (`fullness.txt`, `inebriety.txt`, `modifiers.txt`): each size 2, awesome, 66 turns of Hell's Bowels (food: +6 familiar weight, +6 experience, damage reduction 6, +66% food drop) or Hell of a Hangover (drink: +66 initiative, +66 pickpocket, +66% booze drop). All tradeable.
- **Equipment:** gimp mask (+66 HP, +66% weapon damage, +6 Meat), harness (+66 MP, +66% spell damage, +6 ML), chaps (+66 damage absorption, +6 all attributes, +6 familiar damage); the seven accessories only change the avatar. All tradeable. The **Hellish Leathers** outfit (`outfits.txt` 192) is the gimp mask, harness, chaps and face-knife (+6 familiar experience).
- **Black sunglasses** (item 12414): accessory, not tradeable. The case (12453) is tradeable. loathers.net: the sunglasses cut "20% off the duration of all 'Everything Looks' effects".
- **Hellish tattoo** (12426, `c26tat.gif`) is a different item, from Crimbo 2026, not the Choir.
- **Item drop needed for a certain c30 drop:** 30% × (1 + 2.34) = 100.2%, so +234%. The original paper measured +798% to +1,098% on Barf days.
- **Tquilla's hits:** "garbage tourist takes 33004 damage" (12-06) and "angry tourist takes 38890 damage" (12-10), each in one round.

## A zone for the locket block

- `combats.txt` zones with one monster and a combat rate of 100 include **Noob Cave** (crate) and **The Dire Warren** (fluffy bunny).
- `adventures.txt`: Noob Cave is `adventure=240`, underground, with no `nowander` flag, so wandering monsters can appear there. The Dire Warren is `adventure=92`, underground, `nowander`.
- `crate` (992): HP 1, `NOWISH`.
- Tquilla's preferences: `banishedMonsters=fluffy bunny:ice house:0`. So the Dire Warren's one monster is in the ice house.
- Neither zone's underground fights matter to the slot, except that the cabinet's pill record (original paper) counts paid fights wherever they are; garbo's fights later that day replace them.

## Prices (pricegun, 2026-12-25 about 00:00 UTC)

| Item | Average | Latest sales |
|---|---|---|
| boxed Hell's Bell Choir | 58,499,845 | 58,999,999 and 59,000,000 (12-24); 13 sold 12-22 to 12-24, 56M to 59M |
| steak Tartarus / Sheolive bread / Discuit | 16,418 / 19,195 / 26,372 | 17,966 / 12,000 / 17,000 |
| Hades Bee's Knees / Manhabbadon / Vesperebus | 15,196 / 26,871 / 20,672 | 5,000 / 18,000 / 10,000 |
| gimp mask / harness / chaps / face-knife | 879 / 3,792 / 1,806 / 4,615 | 512 / 1,999 / 394 / 2,995 to 4,660 |
| pocketwatch / poppet / swizzle stick / bib / belt / lip coil | 7,255 / 3,326 / 4,256 / 4,313 / 8,026 / 5,207 | 6,666 / 3,545 / 3,333 / 2,995 / 4,995 / 3,500 |
| black sunglasses case | 38,593,235 (21 sold, to 12-23); about 36.9 million on 12-25 | 33,000,000 (12-25), 40,000,000 (12-23), 62,000,000 (12-21), 38,888,888 (12-20) |
| pocket wish | 42,946 | many at 100 on 12-25 (a bulk buyer); not a real price |
| Older workshed boxes (read 12-25 about 03:00 UTC): Sealed TakerSpace letter of Marque (11686) / packaged cold medicine cabinet (10814) / packaged model train set (11044) / unopened diabolic pizza cube box (10334) | 79,936,177 / 96,772,642 / 192,377,571 / 279,999,845 | 79,900,000 (12-07) / 95,000,000 (12-21) / 174,999,000 (12-19) / 280,000,000 (09-24) |
| LI-11 Motor Pool voucher (9507, the Asdon box) | 2,111,111,111 | 2,111,111,111 (11-20), the only sale in a year |
| The boxes opened on 11-28 (read 12-25): stocking full of bones (12049) / seal-clubbing club loot box (12133) / meat shield toddler (12321) | 103,489,590 / 85,029,503 / 60,023,405 | 90,000,000 (12-24) / 95,800,000 (12-24) / 60,000,000 (12-25) |

- **Sums at the latest sales:** foods 46,966; drinks 33,000; equipment for one overdressed fight at +800% item drop: 0.9 × (512 + 1,999 + 394) = 2,615 for the base pieces, and 0.45 × (2,995 + 6,666 + 3,545 + 3,333 + 2,995 + 4,995 + 3,500) = 12,613 for the accessories, 15,228 in all. Cenobite set: 5,900 to 7,566.
- **Six wishes** at the average plus a turn each, if bought: 6 × (42,946 + 4,600) = 285,276. With Tquilla's own genie wishes (three a day) at their sale value less 10%: 6 × (38,651 + 4,600) = 259,506, plus the fax's turn, about 265,000.
- **Sale pace** (original paper, council rounds 10 and 12): each equipment piece 8 to 12 a day; the six consumables together 23 copies in three days.

## Search for a sunglasses rate

Web searches on 2026-12-25 (KoL wiki, loathers.net, the KoLmafia repository, forums) found no measured drop rate for the black sunglasses case. loathers.net and a speed guide say only "very rarely". Pricegun records 21 sales from 12-10 to 12-23. Resales count again, so fewer distinct cases may have been found, and unsold ones are not seen.

## Repository evidence

- `scripts/smmWorksheds.ash`: `kSmmWorkshedAllowed` lists the train set, TakerSpace, Asdon, cabinet, cube and Mayo Clinic, not the Choir; the values-file path counts only the train set, TakerSpace and Asdon as owned.
- `scripts/smmIotmItems.ash`: the package map ends 2026 with the acorndion and has no Choir entry. The map is used by `dc.ash`, `smmTargets.ash`, `smmDailyEudora.ash` and `smmMayam.ash` to classify items. No script in `scripts/` calls `use()` on an IoTM box or package (search on 2026-12-25).
- `docs/daily-script.md`: `completion.locket` scores zones by the chance of meeting a missing monster; `completion.fax` takes the hardest monster first (`smmCFaxCandidates` with `smmCHardness`, which counts a monster with no zone in KoLmafia's data as hardest, so the demons would come first); garbo can be made to leave turns (`garbo -N`), as `crimbo.labyrinth` does.
- `docs/iotm-route.md`, "Conditional locket-drop models (December 4)": locket evaluation accepts complete conditional-drop models for exact monster and item pairs.
