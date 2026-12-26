# Amendment round 16: Museum and Display Case

**Score: 9.6 / 10.** I would approve after minor fixes. The round 15 Museum fixes are applied, and every collection figure I recomputed still holds. The new Sword of S Words path is sound and is the cheapest way to fill the case. But the plan does not yet say how the Sword's copies get ranks and reach the case, it times the fill for ordinary days only, and it values the path loosely on both sides.

## What I checked

- Round 15 dispositions 1 to 8 are in the text; 3 is half done (finding 4).
- Pricegun (12396 to 12413, 12453) and museum.loathers.net (12396 to 12414) today; KoLmafia `monsters.txt`.
- Code: `smmIRGenerateSwordSeed`, `smmIRRewardValue`, `smmIRSurplusValue`, `smmMuseumGoal`, `lookupCollection`, and the spending step's surplus listing (`smmListingQuantity`).
- Session logs, read-only: daily Sword kills, and lookups made inside `sword.seed`.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,890 / 168,017 |
| Equipment leaders, so first place plus 11 | 15 to 31 | leaders 4 to 20, so 15 to 31 |
| Box: average; tenth holder | 58.5M; 5 | 58.5M; 5 |
| Sunglasses: holders; case average | one with 1; 38.6M | one with 1; 36.9M (a 33M sale on 12-25 04:45) |
| Garbo Sword kills a day | 100 | 99 to 100 (12-04 to 12-15); 0 to 46 (12-16 to 12-24) |

The new case sale moves the rate table by about 5%. It changes no decision.

## Findings

1. **Minor, 3.4 *Finish* and the Sword paragraph.** `dc refresh` for the 16 products runs only "if the extra fights ran". The Sword path is now the default, and it skips the extra fights. On that path, nothing the plan names stores the equipment ranks. The route's own valuation probably will: `smmIRRewardValue` calls `smmMuseumGoal`, which is not cache-only in the route, and on 12-21 `sword.seed` looked up a drop it had never seen (Crimbuccaneer premium booty sack). But it does so only when the item got a mall quote within the route's 150-quote limit. Without stored ranks, the route places none of the Sword's copies (about 90 of each base piece and 45 of each accessory). Nobody could then tell when "the gaps are full", which is the trigger for `smm.IR.swordSeedExclude`. *Fix:* in *Finish*, make the refresh unconditional: "Then, whether or not the extra fights ran, run `dc refresh <item name>` by name for each of the 16 products (safe while they are paused), so the route places the Sword's or the extra fights' copies toward first place plus the buffer." In the Sword paragraph and follow-up 8, add: "The gaps are full when each piece's case count reaches first place plus 11."

2. **Minor, sections 1, 3, 3.4, 3.5, 6.4: "within about a day".** That holds only on an ordinary day. Garbo reached 99 to 100 Sword kills a day from 12-04 to 12-15. On labyrinth days, 12-16 to 12-24, it made 0 to 46. Under (a) the block could fall before the labyrinth closes. Also, the yield comes from garbo's item drop at Barf, not the block's +800%. At 100 kills, the swizzle stick's 31 copies need about +520%. *Fix:* "within about a day on an ordinary Barf day (several days during the labyrinth, or at lower item drop than +520%)".

3. **Minor, 1, 3.4 and 3.5: the Sword's value.** "For nothing" and "for one reminiscence and one turn" leave out two things. A Sword day on the demon displaces the current seed's 100 kills, about 55,000 at the plan's own 550 a kill. Moving the Sword back costs a second reminiscence and turn. On the other side, the first Sword day leaves a surplus past first place plus 11 (and the keep of three for the Cenobite pieces): 66 to 72 of each base piece and 14 to 30 of each accessory. That is about 765,000 at the latest sales less 10%, and none of it is counted. At our share of about one a day, it sells over two to twelve weeks. The spending step lists at most a week of sales at a time, so the price is protected. Neither omission changes the choice. *Fix:* replace "for nothing" with "for two reminiscences and turns and one day of the current seed's loot (about 55,000)", and add to the Sword paragraph: "The first day's surplus beyond the gaps is not counted. It sells over weeks, so overdressed locket repeats add little until it does. The route values held stock against a week of sales (`smmIRSurplusValue`), so it should move the seed off the demon by itself after that day. The exclusion stops the seed from coming back as the stock sells down." In *Later visits*, "the locket's one overdressed fight a day already fills the base pieces' market share" should note that after a Sword day, the surplus fills it for weeks.

4. **Nit, 3.4 *Where*.** Round 15 disposition 3 copied the phylum-banish parenthesis instead of moving it. It now appears twice: once after `is_banished($monster[crate])` and again after "only after an interrupted route)". *Fix:* delete the second "(it also covers phylum banishes such as Patriotic Screech)".

## Not verified

- Garbo's item drop at Barf with the Sword out, and whether it keeps choosing the Sword with the demon as target.
- What the current seed (urchin urchin) really adds. Its drops include bazookafish bubble gum, where Tquilla is #4.
- How the wiki shows ties. Holdings since 12-24.
