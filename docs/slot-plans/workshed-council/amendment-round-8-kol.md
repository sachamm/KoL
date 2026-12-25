# Amendment round 8: KoL game rules

**Score: 9.8 / 10.** I would approve after one minor fix. Every game rule the amendment relies on matches KoLmafia's code and data and loathers.net, and the round 7 fixes are in the plan. One claim about fax sources is true today but leaves out that OnlyFax is already looking for five of the demons.

## What I checked

- **KoLmafia `main`, read today.** `HellsBellChoirManager`: the zone's monsters sorted by the MD5 of `hellsbells:<zone>:<monster>`, then the left four bits `mod` the count, so a one-monster zone always gives its monster. `HellsBellsCommand`: 1000 is "10 Meat", 1001 familiar experience, 010 the vibrating demon; `familiar` and `vibrating` are valid words, and the command refuses unless the Choir is installed. `FightRequest`: the vibrating demon counts in both daily counters, the other six in one; the locket lines "warm light", "already a photo" and "too painful". `CampgroundRequest.workshedItems`: 16 entries, as in 2.1.
- **Data.** `monsters.txt` 2547 to 2553: `Scale: 0`, `Init: -10000`, no Meat, caps 10,000 and 250, only the vibrating demon `NOWISH`, none `NOCOPY`, phylum demon; foods and drinks c30, equipment 10 and 5, case c0. Crate: HP 1, construct. `combats.txt`: Noob Cave and The Dire Warren have one monster at 100. `adventures.txt`: the Warren is `nowander`, Noob Cave is not. `items.txt`: the six worksheds' numbers and 9104 for the Time-Spinner match 2.1. `outfits.txt` 192: the four Cenobite pieces, tattoo `cenotat.gif`. `modifiers.txt`: Driving Observantly is +50% Meat and item drop.
- **Read-only state.** Bells `0000000`, Choir counters 0, `_workshedItemUsed` false, `_feelEnvyUsed` and `_genieFightsUsed` 0, only the bunny banished (ice house). HP recovery uses only cannelloni cocoon, tongue of the walrus and lasagna bandages, so restoring HP never rests and costs no turn. `smmPreAdventure.ash` does not change gear, so the locket stays on.
- **OnlyFax** (its public page, 12-25): the vibrating demon is in "Faxable Monsters". The abdominous, boozehound, collector, overdressed and attentive demons appear only under "Looking for these monsters". The knife-faced demon is not listed.
- **Round 7 dispositions.** The +800% condition in *Later visits*, the fax for the vibrating demon in rule 0 and the `is_banished($monster[crate])` check are all applied, and follow-up 8 dresses later mornings for maximum item drop.

| Figure | Plan | Mine |
|---|---|---|
| c30 certain at | +234% | 30% × 3.34 = 100.2% |
| Block goods | about 111,000 | 46,966 + 33,000 + 30,934 = 110,900 |
| Feel Envy fight | about 30,900 | 30,934 |
| Sunglasses, keeper, 38.6M | 1 in 4,710 to 5,180 | 66 × 38.6M ÷ (492k to 541k) = 4,709 to 5,178 |
| Sunglasses, visit, 15M | 1 in 2,770 to 2,800 | 990M ÷ (353k to 358k) = 2,765 to 2,805 |
| Wishes and fax | about 290,000 | 6 × 47,546 + 4,600 = 289,900 |

## Findings

1. **Minor, 6.3 (box kept shut only), and the comparison in 3.4 and 6.4.** "No faxbot lists them" is true today. But OnlyFax's "Looking for these monsters" list names five of the six (all but the knife-faced demon). If someone supplies them, a fax costs one turn and that day's fax use. That is far less than a wish at about 47,500 with its turn. The shut path could then cost much less than 290,000, and the locket entries would no longer need wishes. The recommendation rests on the goal, not on this figure, so the decision does not change. *Fix:* in 6.3, after "No faxbot lists them": "today; OnlyFax's looking-for list (read 12-25) names all but the knife-faced demon, so check its faxable list before each wish and fax instead when the demon is there (one a day)." In 6.4, after "about 290,000": "(less if OnlyFax gains the demons it is looking for)".

2. **Nit, 3.4 *Dress*.** "Item drop of at least +234%" is the bare threshold (100.2%), and the plan does not say what happens if the morning outfit cannot reach it before `smmdaily`'s buffs. *Fix:* "at least +250%, from gear, familiar and buffs that cost no turn; if that cannot be reached, still fight every demon for its locket entry and count the abdominous and boozehound goods as uncertain."

## Not verified

- These stay labelled untested and are settled by the block: the locket taking the demons; every encounter in a one-monster zone becoming the demon; locket or wished demons dropping the conditional foods and drinks; the bells surviving removal; setting the bells after the nightcap.
- KoL's real to-hit and damage formulas beyond KoLmafia's model, so how often the knife-faced demon is missed.
- How much HP the cocoon restores, so how much MP each full heal takes. The plan stops the block if full HP cannot be reached.
- The Time-Spinner's month (the plan says September 2016, my brief October). It changes nothing: every workshed lies clearly on one side of item 9104.
- Whether the train's diner copy of a demon food counts toward the cap.
