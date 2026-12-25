# Amendment round 25: KoL game rules

**Score: 9.7 / 10.** I would approve after one small fix. The Choir rules still match KoLmafia and loathers.net, and round 24's fixes are in the plan. One gap is new. The block's item-drop dress will very likely pick the Möbius ring, and its noncombat would fall inside the seven-fight block.

## What I checked

- **KoLmafia `main` is still `02f3e33b92`.** `HellsBellChoirManager` has not changed since `009979e31a`. In `FightRequest`, every demon win raises `_hellsBellChoirDemonsDefeated`, and the vibrating demon also raises `_vibratingDemonsDefeated`. The locket lines are read as the plan says: "warm light" (added), "already a photo" and "too painful" (refused).
- **loathers.net, re-read today.** It confirms: natural encounters only (not Peridot or Map picks), 66 a day, 7 free vibrating demons, 3 foods and 3 drinks a day, no banishing the base monster, and bells changed at any time in aftercore.
- **`monsters.txt`.** The tourists have defence 100 and the crate HP 1. The knife-faced demon is `Scale: 0` with a 10,000 cap.
- **Round 24 dispositions.** All nine are applied as recorded.
- **Tquilla's settings and logs (read only).** Bells `0000000`, `_mobiusRingPrimed` false, `choiceAdventure1562` unset, doctor bag quest active.

| Figure | Plan | Mine |
|---|---|---|
| Sunglasses rate, visit / keeper at 36.9M (after the 10% discount) | 1 in 6,120–6,200 / 4,050–4,450 | 6,122–6,209 / 4,051–4,455 |
| The same at 15M | 2,490–2,520 / 1,650–1,810 | 2,489–2,524 / 1,647–1,811 |
| Six wishes, their turns and the fax's turn | about 290,000 | 289,876 |
| Overdressed fight at +330% after the 10% discount and the 25% easing allowance | 4,900 | 4,911 |

## Findings

1. **Minor. Section 3.4 *Dress*, and follow-up 8's dress string: the Möbius ring is not excluded.**
   - At Paradoxicity 13 to 17 the ring gives +100% item drop (`modifiers.txt`). On 12-20, 12-22 and 12-23, garbo's maximizer picked it with no `equip` term, so an item-drop dress will very likely pick it too.
   - The logs show that a fight with the ring on primes it, free fights included. On 12-22 a free sausage goblin primed it at turn 1492580. Its noncombat, "Time is a Möbius Strip" (choice 1562), came at 1492584. On 12-23 it came 4 turns after priming too. KoLmafia's own tests agree.
   - In the block, the free vibrating fight primes the ring. Four paid demon fights later, the next adventure is that noncombat, not a demon. `choiceAdventure1562` is unset, so the adventure stops with choice 1562 open.
   - So `_hellsBellChoirDemonsDefeated` does not rise. The worker records an unknown result and stops. Its `finally` cannot silence the bells or return the train set while another choice is open. Rule 0 then needs a second Choir morning (about 32,000 plus turns). The ring also brings time cop wanderers (four on 12-22).
   - Excluding the ring costs little. The block needs only +250%, and Tquilla farms at +800% or more.
   - *Fix:* in *Dress*, after the June cleaver sentence, add: "Exclude the Möbius ring too: any fight primes it, the free one included, and its noncombat (choice 1562) comes four turns later, inside the block; it also brings time cops." In follow-up 8, add `-equip Möbius ring` to the dress string. Add `_mobiusRingPrimed` false to the checks before the first fight.

2. **Nit. Section 3.4 *Safety*: "dies to one hit that lands (Tquilla's hits were 33,000 to 39,000)".** Those hits were against tourists with defence 100. Melee damage counts the amount by which Muscle beats the monster's defence, and the knife-faced demon's defence is about 10,000. So the same swing does much less damage, perhaps under 7,500. The plan's "expect a few rounds" and its full-HP rule already cover the safety risk.
   *Fix:* "and probably dies in one to three hits (Tquilla's 33,000 to 39,000 were against tourists with defence 100; against a defence near 10,000 a hit is much smaller)".

Nothing else needs correcting. These rules hold: the bells and replacement, natural encounters only, the 66 cap, free and paid demons, drops, caps and conditional drops, the +234% floor, the zone choice and the ice house, the locket rules, the change rules, the evening and morning visits, and the HP stops.

## Not verified

- The rules the plan marks untested: locket acceptance, every encounter becoming a demon, locket repeat drops, bells surviving removal, and steps after the nightcap.
- Tquilla's current Paradoxicity. It is not logged, so whether the ring gives +100% item drop on the block's morning is inferred from the maximizer's picks.
- Whether the time cop fights take a turn.
- The Lil' Doctor bag's quest noncombat. The dresser adds the bag only when no doctor quest is active, and one is active now.
- A Lucky! adventure in Noob Cave, holiday wanderers, the KoL wiki (it refuses automated fetches) and OnlyFax's lists.
