# Missing skills: the cheapest way to learn each one

**Status: decided by Sacha on 2026-12-24 ([#567](https://github.com/sachamm/KoL/issues/567)); nothing has been bought, crafted or read yet.** [Learning them](#learning-them) has the decisions and the command that carries them out. It serves the skills part of [completionism](aftercore-goals.md#completionism) and follows the [spending rules](aftercore-goals.md#spending-rules).

Of the 444 skills KoLmafia lists as able to be made permanent, Tquilla lacks 96:

- **55 can be bought** in the mall. The first two tiers below cover 16 of them for about 5.7M Meat.
- **2 need no purchase**, only an ascension: the already-read books are held.
- **1** (Volcanometeor Showeruption) is taught by a tradeable item with no recorded sales.
- **38 have no tradeable source.** Some need a clan dungeon, a path, another class or a PvP season, and some can't be obtained any more.

## Learning them

Sacha runs `smmLearnSkills` by hand in KoLmafia's gCLI. No `smmdaily` task runs it.

| Command | What it does |
|---|---|
| `smmLearnSkills` | Previews the approved group and changes nothing |
| `smmLearnSkills run` | Learns it: about 4.9M Meat, never more than 5.4M |
| `smmLearnSkills later` | Previews the later group |
| `smmLearnSkills later run` | Learns it, once the Crimbo close is on: about 3.6M at December 24 prices, never more than 4.0M |
| `smmLearnSkills reset` | Forgets an unconfirmed step, after checking it by hand |

**Run it after the day's `smmdaily` has finished.** The purchases are booked as the day's collection spending, so an earlier run would shrink that day's Museum buying and could trip the daily cap's warning.

| Decision, 2026-12-24 | Group |
|---|---|
| OVERCLOCK(10) and a zero-trust tanktop | approved |
| Steely-Eyed Squint | approved |
| Read the five held tier 2 books | approved, held copies only |
| The other seven tier 2 skills | approved, after checking each listing |
| Read the four held shanties | approved, held copies only |
| SLEEP(5), only together with Sloth | later |
| The six Crimbo grimoires, Sloth included | later, at the Crimbo close |
| Skills over 9M, Wrath included | not decided; the command can't buy them |
| Karma at the next ascension | yes: see the [ascension checklist](ascension-checklist.md#1-set-the-route-before-spending-turns) |

How it acts on each skill:

- **Checks first:** it skips a skill already known, and one whose class or other needs aren't met.
- **A held copy comes first**, from inventory, Hagnk's, the closet or the shop. The Display Case is never touched, and one copy at most is read.
- **Otherwise it buys or crafts**, whichever is cheaper at live prices. Each item's ceiling is its average price here plus 10%. Anything over is skipped, with the reason.
- **It confirms every step.** If a purchase, craft or read can't be confirmed, it stops, and later runs refuse to act until `reset`. Rerunning is otherwise safe.
- **It never uses** The Art of Slapfighting or A Crimbo Carol, Ch. 5, read or unread.

## What the numbers rest on

- **Skill list:** the state capture of 2026-12-05 (`data/smm-game-state-2771003-20261205.json`), combined with the 2026-11-27 capture. The session logs from then to 2026-12-23 show no new skill except the daily "Seek out a Bird". The permable flag and the teaching items come from KoLmafia r29557.
- **Prices:** Pricegun average sale prices on 2026-12-24, in thousands (k) or millions (M) of Meat. Many books sell a few copies a month, so check the listing first and pay at most 10% over the average. The Crimbo grimoires use that day's average, because they are falling fast.
- **Turns** count at 4,500 Meat. Materials and books already held count at what they would sell for.
- **Effects** come from KoLmafia's data. "Combat skill" means the data gives no more detail.
- **Skill sources** outside KoLmafia's data come from search summaries of the KoL wiki, because the wiki refuses scripted reads. Check the wiki page before acting on one.

### After ascension

A learned skill is lost on ascending unless it is made permanent for karma: 100 for softcore, 200 for hardcore, or 100 to raise a softcore one to hardcore. The tables show what each skill needs:

- **reread:** the book leaves a "(used)" copy that teaches the skill again, so karma is optional.
- **karma:** nothing reusable is left, so it needs karma or a second copy.
- **automatic:** becomes hardcore permanent by itself.

KoLmafia records 1,959 banked karma. The first two tiers have 14 "karma" skills, so 1,400 would keep them in softcore.

## Ranked plan

| Tier | Skills | Cost | Running total | Advice |
|---|---:|---:|---:|---|
| 1. Pays for itself | 4 | 4.3M | 4.3M | Get now, except Sloth: buy it around the Crimbo close |
| 2. Under 250k each | 12 | 1.4M | 5.7M | Get now |
| 3. 250k to 700k each | 12 | 4.9M | 10.6M | Next; grimoires around the Crimbo close |
| 4. 700k to 1.6M each | 11 | 12.5M | 23.1M | As the daily budget allows; Greed around the Crimbo close |
| 5. 2M to 3M each | 2 | 4.9M | 28.0M | After tier 4 |
| 6. 9M to 32M each | 7 | 121.4M | 149.4M | Wait for a sale of 20% or more |
| 7. Over 50M each | 7 | 1,457M | 1,607M | Don't buy now |

The daily cap is half the day's net Meat. From December 18 to 23 that half was between 6.0M and 36.9M on the days recorded, raised by Crimbo income and shared with Museum buying. Tiers 1 and 2 fit in one or two such days.

### Tier 1: pays for itself

| Skill | Cheapest way | Cost | Return | Payback | After ascension |
|---|---|---:|---|---|---|
| Sloth Enthusiast + SLEEP(5) | Grimoire in the mall around the close; finished chip in the mall | 395k + 114k | One more Fiesta Exit a day, 15,000 Meat | about 34 days | Sloth: reread; SLEEP(5): karma |
| OVERCLOCK(10) | Craft the chip, and craft a zero-trust tanktop | 93k + 16k | 10 free fights a day, roughly 2,000 to 7,000 Meat | 2 to 8 weeks | karma |
| Steely-Eyed Squint | The Western Look in the mall (last sale 3.25M) | 3.7M | About 0.4 more spice melange a day, 70,000 to 85,000 Meat | about 7 weeks | karma |

**Steely-Eyed Squint** doubles item drops for one adventure, once a day. Garbo casts it, when known, for its free giant sandworm fights, and those take no adventures, so one cast can cover all of them.

- The logs of December 1 to 23 show 403 sandworm fights and 11 spice melanges.
- Garbo's own drop formula turns that rate (2.7%) into about 5.0% with the skill.
- Eleven drops is a small sample, so payback could be anywhere from 5 to 11 weeks.
- It leaves no reusable copy, so it should be first in line for karma.

**Sloth Enthusiast and SLEEP(5)** each add 5 free rests. The 395k is the mall price, following D3 below; crafting Sloth was 351k that day. With 31 rests the Cincho gives 430 Cinch: 7 Fiesta Exits at 60 each, and 10 left over. An eighth needs 480, which takes both skills. One alone adds no Exit. The 15,000 Meat is the [measured Rift value](resource-ledger.md) of a forced noncombat, and it only applies on days when `forced.nc` gets the Cinch. On days when garbo takes it, the return is small.

**OVERCLOCK(10)** needs more than the chip. `cyber.free` also requires:

- a zero-trust tanktop: none was held in either capture;
- Torso Awareness: already permanent;
- Monster Level at 0 or below: the 2026-11-27 capture showed +70. The task now [lowers it for the fights](daily-script.md) with the mind control device and owned gear.

The return is an estimate from KoLmafia's drop data (hacker items at 15% base, a few "1"s, and 8 zeroes at the halfway choice), not a measurement. The first week of `cyber.free` would settle it.

### Tier 2: under 250k each

| Skill | From | Effect | Price | Last sale | After ascension |
|---|---|---|---:|---|---|
| Shivering Monkey Technique | training scroll: Shivering Monkey Technique | +15% initiative | 26k | 2026-12-23 | karma |
| Mudbath | Travels with Jerry | combat spell | 27k | 2026-12-22 | karma |
| Maximum Chill | Maxing, Relaxing | combat spell | 29k | 2026-12-23 | karma |
| Creepy Lullaby | Asleep in the Cemetery | combat spell | 47k | 2026-12-21 | karma |
| Wassail | The Joy of Wassailing | combat spell | 50k | 2026-12-24 | reread |
| Inappropriate Backrub | Sensual Massage for Creeps | combat spell | 73k | 2026-12-21 | karma |
| STATS+++ | STATS+++ rom chip | +3 stats a fight | 127k | 2026-12-24 | karma |
| Garbage Nova | Trash, a Memoir | combat skill | 133k | 2026-12-19 | karma |
| Pinch Ghost | Ghost Pinching Quarterly | combat skill | 213k | 2026-12-21 | karma |
| Dinsey Operations Expert | Dinsey Maintenance Manual | more maintenance options at Dinseylandfill | 217k | 2026-12-23 | karma |
| Pyromania | Psycho From The Heat | +15 Hot Damage buff | 219k | 2026-12-24 | karma |
| Olfactory Burnout | Scratch-and-Sniff Guide to Dinseylandfill | +3 Stench Resistance | 242k | 2026-12-24 | karma |

- **STATS+++** is priced as crafted. The finished chip averages 144k.
- **Five of these books are already held** (2026-12-05 capture): Travels with Jerry (11), Maxing, Relaxing (17), Asleep in the Cemetery (25), Sensual Massage for Creeps (10) and Trash, a Memoir (1). Reading a held copy costs only its sale value, 309k for all five, so those need no purchase.

### Tier 3: 250k to 700k each

| Skill | From | Effect | Price | Last sale | After ascension |
|---|---|---|---:|---|---|
| Marginally Insane | Hodgman's journal #4: View From The Big Top | +10% maximum MP | 281k | 2026-12-23 | karma |
| Pride Enthusiast | Grimoire of Pride | +20% stats from Stench monsters | 319k | 2026-12-24 | reread |
| Gluttony Enthusiast | Grimoire of Gluttony | 1 fullness back a day after a size 6+ food | 355k | 2026-12-24 | reread |
| Asbestos Heart | Lava Miner's Daughter | +3 Hot Resistance | 367k | 2026-12-24 | karma |
| Envy Enthusiast | Grimoire of Envy | 1 adventure of Spooky damage | 368k | 2026-12-24 | reread |
| Firegate | The Firegate Tapes | combat skill | 371k | 2026-12-21 | karma |
| Beardfreeze | The Chill of the Wild | +15 Cold Damage buff | 383k | 2026-12-24 | karma |
| Torment Plant | The Thorax's Codex of Tormenting Plants | combat skill | 412k | 2026-12-21 | karma |
| Frost Bite | Cold Fang | combat skill (a stun in garbo's table) | 436k | 2026-12-21 | karma |
| Rotten Memories | Wart Dinsey: An Afterlife | +15 Stench Damage buff | 495k | 2026-12-21 | karma |
| Lust Enthusiast | Grimoire of Lust | once a day, fight the last monster again | 512k | 2026-12-24 | reread |
| Abs of Tin | Hodgman's journal #3: Pumping Tin | +10% maximum HP | 605k | 2026-12-23 | karma |

### Tier 4: 700k to 1.6M each

| Skill | From | Effect | Price | Last sale | After ascension |
|---|---|---|---:|---|---|
| Psychokinetic Hug | warbear empathy chip | once-a-day buff | 800k | 2026-12-22 | reread |
| Grease Up | Now You're Cooking With Grease | +15 Sleaze Damage buff | 887k | 2026-12-21 | karma |
| Unoffendable | History's Most Offensive Jokes, Vol. IX | +3 Sleaze Resistance | 993k | 2026-12-22 | karma |
| Alien Source Code | alien source code printout | +5 maximum MP | 998k | 2026-11-18 | reread |
| Let's Beat Up This Drunken Sailor | Shanty: Let's Beat Up This Drunken Sailor | +2 Muscle a fight | 1,077k | 2026-12-24 | reread |
| Sloppy Secrets | Sloppy Seconds Diner Employee Handbook | better results at the Sloppy Seconds Diner | 1,100k | 2026-12-21 | karma |
| Only Dogs Love a Drunken Sailor | Shanty: Only Dogs Love a Drunken Sailor | +5 familiar weight | 1,157k | 2026-12-24 | reread |
| Look At That Drunken Sailor Dance | Shanty: Look At That Drunken Sailor Dance | +2 Moxie a fight | 1,201k | 2026-12-24 | reread |
| Bend Hell | Hell and How I Bent It | doubles elemental damage once a day | 1,351k | 2026-12-24 | karma |
| I'm Smarter Than a Drunken Sailor | Shanty: I'm Smarter Than a Drunken Sailor | +2 Mysticality a fight | 1,376k | 2026-12-24 | reread |
| Greed Enthusiast | Grimoire of Greed | +5% item drops | 1,562k | 2026-12-24 | reread |

- **One copy of each of the four shanties is already held** and unread. Reading them gives up about 4.8M in sales. Their averages fell from about 1.9M in November to 1.0–1.4M.
- **Only one shanty can be active at a time.** "Only Dogs Love a Drunken Sailor" is the useful one: garbo casts it for Meat farming. It would compete with the +25% item shanty Tquilla knows.

### Tier 5: 2M to 3M each

| Skill | From | Effect | Price | Last sale | After ascension |
|---|---|---|---:|---|---|
| Bow-Legged Swagger | Tales of Western Braggadoccio | doubles physical damage and initiative once a day | 2,242k | 2026-12-24 | karma |
| Hypersane | Merc Core Field Manual: Sanity Maintenance | +3 Spooky Resistance | 2,625k | 2026-12-24 | karma |

### Tier 6: 9M to 32M each

| Skill | From | Effect | Price | Last sale | After ascension |
|---|---|---|---:|---|---|
| Communism! | The Big Book of Communism | once-a-day summon | 9,529k | 2026-12-22 | reread |
| Stack Lumps | Lump-Stacking for Beginners | summon | 11.2M | 2026-12-24 | karma |
| Candyblast | A Crimbo Carol, Ch. 3 | Pastamancer combat spell | 12M | 2026-12-17 | reread |
| Cringle's Curative Carol | A Crimbo Carol, Ch. 6 | Accordion Thief regeneration buff | 14.2M | 2026-12-20 | reread |
| Surge of Icing | A Crimbo Carol, Ch. 4 | Sauceror combat spell | 18.8M | 2026-12-13 | reread |
| Holiday Weight Gain | A Crimbo Carol, Ch. 1 | Seal Clubber maximum HP buff | 23.9M | 2026-12-11 | reread |
| Wrath Enthusiast | Grimoire of Wrath | instant kill, then 99 adventures of Everything Looks Red | 31.8M | 2026-12-24 | reread |

The Crimbo Carols look class-limited, so read one only while playing its class. The evidence is Chapter 5: the used copy is held, but its Disco Bandit skill isn't known to a Turtle Tamer. If so, a used copy only works in that class, and keeping the skill for other classes takes karma.

### Tier 7: over 50M each

| Skill | From | Effect | Price | Last sale | After ascension |
|---|---|---|---:|---|---|
| Belch The Rainbow | beautiful rainbow | combat skill, 11 levels | 57.5M | 2026-12-17 | karma |
| Natural Born Skeleton Killer | Field Guide to Skeletal Anatomy | +10 damage against skeletons | 100M | 2026-12-17 | reread |
| Old Country Cooking | Old Country cookbook | one more batch of dry noodles a day | 100.6M | 2026-12-23 | automatic |
| Order a Kneecapping | kneecapping contract | one free kill a day in garbo's list | 111.7M | 2026-12-24 | automatic |
| Brain Games | electronic Brain Trainer game | +3 adventures a day | 200.8M | 2026-10-24 | karma |
| Frigidalmatian | Hjodor's Guide to Arctic Dalmatians | 1-damage Cold aura | 386.9M | 2026-03-31 | reread |
| Rainbow Gravitation | Rainbow's Gravity | 3 prismatic wads a day from other wads | 500M | 2026-07-26 | karma |

- Brain Games gives 3 adventures a day, about 13,500 Meat, so it would take some 40 years to pay back.
- The kneecapping contract and Old Country cookbook are 2026 Raffle House prizes, so supply may still be growing.

## Books already read: no purchase needed

| Skill | Held | What it needs |
|---|---|---|
| Iron Palm Technique | The Art of Slapfighting (used), in Hagnk's | Read it while a Seal Clubber |
| Stealth Mistletoe | A Crimbo Carol, Ch. 5 (used), in Hagnk's | Read it while a Disco Bandit (inferred) |

Buying fresh copies would cost 4.2M and 14.7M. Don't. 100 karma each at the end of that ascension keeps them.

## The CyberRealm chips

Each chip takes its schematic, 256 "1"s and 64 "0"s at the Dedigitizer. The schematic is one of the listed ingredients, so count it as used up.

| Item | Finished | Schematic | "1"s and "0"s | Craft total | Cheaper |
|---|---:|---:|---:|---:|---|
| OVERCLOCK(10) rom chip | 104k | 55k | 32–38k | 87–93k | craft |
| SLEEP(5) rom chip | 114k | 102k | 32–38k | 134–140k | buy |
| STATS+++ rom chip | 144k | 89k | 32–38k | 122–127k | craft |
| zero-trust tanktop | 26k | 8.5k | 6–7k | 15–16k | craft |

- **The "1"s in the Display Case are not free.** It held 1,598 on 2026-12-23, seventh in the ranking stored in early December, ahead of 1,503 and 1,337. Taking 256 leaves 1,342. Buy "1"s at 100 to 123 Meat instead, or replace what is taken.
- **"0"s:** 978 were in inventory on 2026-12-05 and none in the case. They sell for about 101 Meat.
- **Each schematic sells about once or twice a week**, so check that one is listed. If not, the finished chip costs 11k to 22k more.

## The Crimbo 2026 grimoires

A Demonic Store sells six of the seven for 1,000 Hell gems each while the event runs. This compares the mall with crafting on 2026-12-24, counting the gems at that day's average sale price:

| Skill | Book, Dec 23 | Book, Dec 24 | 1,000 gems, Dec 24 |
|---|---:|---:|---:|
| Pride | 579k | 319k | 366k |
| Gluttony | 456k | 355k | 404k |
| Envy | 893k | 368k | 389k |
| Sloth | 804k | 395k | 351k |
| Lust | 1,351k | 512k | 900k |
| Greed | 1,988k | 1,562k | 1,318k |
| **Total** | 6,071k | 3,511k | 3,728k |

- **Buy them, around the close.** This follows decision D3 on [#469](https://github.com/sachamm/KoL/issues/469): the grimoires are bought in the mall, after the event if that is cheaper, and Sacha sets the ceilings after the January 1 preview.
- **Greed and Sloth were cheaper to craft that day**, by about 16% (244k) and 11% (44k). If that still holds at the close, making either by hand would be an exception to D3 for Sacha to approve.
- **Don't leave it for months.** Older one-off Crimbo books now cost far more.
- **One ceiling covers all seven.** `smm.daily.crimboCloseGrimoireMax` also applies to Wrath (28–33M), so keep it well below that.
- **Gluttony** does nothing with the current diet: no food of size 6 or more was eaten on the days checked from December 1 to 23.
- **Lust:** no source found says whether its fight costs a turn, and garbo doesn't use it. If the fight is free, it belongs in tier 1.

## No tradeable source

| Skills | Source | When | Permanent? |
|---|---|---|---|
| Chronic Indigestion | Eating an insanely spicy enchanted bean burrito (273 Meat, 3 fullness) | Now; the chance per burrito is unknown | Unconfirmed |
| Deep Dark Visions | Mer-kin darkbook, from the Mer-kin researcher in the Mer-kin Library | Now, if the Deepcity can be reached this ascension; costs turns | Karma |
| Chip on your Shoulder | How to Hold a Grudge, 3,000 swagger at the Swagger Shop | Check the shop and the swagger held | Automatic |
| Club Earth, Carbohydrate Cudgel, Splattersmash, Grab a Cold One, Song of the North, Turtleini, Sauceshell, Conspiratorial Whispers, Song of Slowness, Spaghetti Breakfast, Shadow Noodles, Song of Starch, Splashdance, Song of Sauce, Song of Bravado | The Machine in Dreadsylvania's castle | Clan dungeon, see below | Karma |
| Pirate Bellow, Bear Essence, Summon Kokomo Resort Pass, Experience Safari, Generate Irony | PvP season rewards | When that season comes back | Automatic |
| Drippy Eye-Sprout, Drippy Eye-Stone | The Eye of the Thing in the Basement, in The Drip; one of three at random (Eye-Beetle is known) | Needs access to The Drip | Automatic |
| Clobber, Spaghetti Spear, Salsaball, Sing | Starting skills of the Seal Clubber, Pastamancer, Sauceror and Accordion Thief | One ascension as each class | Karma |
| Request Sandwich | Note from Clancy, for completing the Avatar of Boris skill trees | An ascension on that path, if offered | Karma or automatic: unconfirmed |
| Master of the Surprising Fist | The eleventh Teachings of the Fist scroll | An ascension on that path, if offered | Karma |
| Mild Curse | Ed the Undying's starting skill | An ascension on that path, if offered | Karma |
| Healing Salve, Dark Ritual, Lightning Bolt, Giant Growth, Ancestral Recall | Deck of Every Card, which Tquilla doesn't own | The unopened pack last sold for 1.95 billion Meat | Unconfirmed |
| Unaccompanied Miner | Ellsbury's journal, a 2010 item from Former Uncle P's Antiques; can't be traded | Treat as no longer obtainable | Karma |

**The Machine** grants up to three skills for one skull capacitor. It needs three players in the laboratory at once. The one in the center learns a skill set by the classes on the left and right, which must differ. Tquilla held five capacitors on 2026-12-05, enough for all fifteen skills with two helpers of the right classes each time.

**Starting skills:** Toss and Suckerpunch are already hardcore permanent on this account, so starting skills can be kept.

## Known but not permanent

21 known skills aren't permanent. For each, Tquilla holds the already-read copy that teaches it again, so **leave them out of the karma budget** until the "karma" skills above are covered. All 21 would cost 2,100 karma in softcore or 4,200 in hardcore, more than the 1,959 banked.

Executive Narcolepsy, Lunch Break, Offensive Joke, Managerial Manipulation, Silent Slam, Silent Squirt, Silent Slice, Shrap, Rapid Prototyping, Mathematical Precision, Ruthless Efficiency, Too Cool, Attract Snakes, Hide From Seekers, Reindeer Games, Master Egg Hunter, Holiday Multitasking, Holiday Burial Knowledge, Who's Going to Pay This Drunken Sailor?, Silent Hunter and Jingle Bells.

Another 24 skills are permanent in softcore only. Raising them to hardcore would cost 2,400 karma.

## Skills that can't be made permanent

The counts above cover only skills KoLmafia marks as permable. One more skill is obtainable and serves the same goal:

| Skill | Source | Cost | Effect | After ascension |
|---|---|---|---|---|
| Incredible Self-Esteem | The New-You Club only, from 21 VIP points. Already earned: it was known from 2017 to 2021 ([evidence](iotm-completion-audit.md#correspondents)) | None: make New-You the [active correspondent](slot-plans/correspondence.md) and it comes with the next message | 50 turns a day of a random affirmation, worth about 3,100 Meat a day | Lost, then given again with the first New-You message |

## What a logged-in check still has to confirm

1. The skill list: it is 19 days old. [#574](https://github.com/sachamm/KoL/issues/574) proposes adding missing skills to `completion.read`, so this won't need a capture again.
2. The books still held: the five tier 2 books, the four shanties and the two used books.
3. Banked karma, and the swagger held.
4. Mall listings before each buy, above all for schematics and for books with few recent sales.
5. That a zero-trust tanktop isn't already held.

## Sources

- KoLmafia r29557 data files: `classskills.txt`, `modifiers.txt`, `shoprows.txt`, `items.txt`, `monsters.txt`.
- [Pricegun](https://pricegun.loathers.net/) for sale prices.
- [CyberRealm overview](https://www.loathers.net/analysis/2025-12-cyberrealm/) for the chip skills and zone rules.
- KoL wiki pages, read through search summaries: [Skills Obtained From Items](https://wiki.kingdomofloathing.com/Skills_Obtained_From_Items), [Advanced Dreadsylvania Mechanics](https://wiki.kingdomofloathing.com/Advanced_Dreadsylvania_Mechanics), [Grimoire of Greed](https://wiki.kingdomofloathing.com/Grimoire_of_Greed), [Jermery's Permery](https://wiki.kingdomofloathing.com/Jermery%27s_Permery), [Teachings of the Fist](https://wiki.kingdomofloathing.com/Teachings_of_the_Fist), [Ed the Undying](https://wiki.kingdomofloathing.com/Ed_the_Undying_(class)), [The Dripping Guide](https://wiki.kingdomofloathing.com/The_Dripping_Guide).
