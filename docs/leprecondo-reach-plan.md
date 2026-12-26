# Leprecondo pieces out of reach: plan

Sacha asked on 2026-12-10 for a plan for the sensory deprivation tank and the clan dungeon run (issue #165). This is that plan. Steps 1 and 2 are built in `scripts/smmCompletion.ash` (`completion.leprecondo`); step 3 waits for an ascension.

## Where things stand

On 2026-12-10 `completion.read` reported 23 of 27 pieces found. The four missing pieces and why `completion.leprecondo` skips them:

| # | Piece | Zone | Why it is skipped |
|---|---|---|---|
| 15 | sensory deprivation tank | The Marinara Trench | Underwater, and Fishy is gone by the completion phase |
| 16 | fruit-smashing robot | Wartime Hippy Camp (Frat Disguise) | Wartime zone; the war is over this ascension |
| 19 | kegerator | The Orcish Frat House (Bombed Back to the Stone Age) | Zone not open this ascension |
| 26 | fully-stocked wet bar | The Purple Light District | Hobopolis (clan dungeon), on `smm.daily.completionSkipZones` |

Correction: the backlog and an earlier message put the wet bar in Dreadsylvania. KoLmafia's `LeprecondoManager` (r29462) puts it in **The Purple Light District, in Hobopolis**. The Dreadsylvania piece, the four-poster bed (Dreadsylvanian Castle), is already found.

Rules that apply to every step: the first piece found on a day takes 6 encounters in its zone and later pieces that day take 36 or more, so look for one piece a day. Progress toward a piece carries over between days. A piece is dropped after 18 turns without a find (`smm.completion.leprecondoTried.<id>`).

## 1. The sensory deprivation tank

**Why it is missed.** The Marinara Trench is underwater, and the sweep enters an underwater zone only while Fishy is active. Fishy comes from garbo's fishy pipe (10 turns, used during garbo on 2026-12-10), and the turns left at rollover feed the next day's `fishing` task in phase 3. By phase 4 (completion) Fishy has run out. The sea map is already bought.

**What the first plan got wrong.** It meant to have the `fishing` task spend 6 Fishy turns in the Trench. That task does not run in practice: garbo uses the fishy pipe's Fishy during its own turns, and none is left for the next day.

**Built.** `completion.leprecondo` enters The Marinara Trench without Fishy. Without Fishy each underwater encounter costs 2 turns (KoLmafia `AdventureRequest`), so the worker's 6 turns a day give 3 encounters, and the 6 encounters the piece needs take two days (progress carries over).

- It needs a way to breathe: an effect that lets the character breathe underwater, or owned breathing gear, which it puts on for the visit and takes off after.
- The familiar goes home unless it can breathe underwater, and comes back after. The toy Cupid bow does not ride along underwater.
- Turns count toward `smm.completion.leprecondoTried.15`, so the 18-turn give-up still applies (9 encounters).

**Check.** Expect `leprecondoDiscovered` to gain 15 within two or three days.

## 2. The Hobopolis run for the wet bar

**What it needs.** The Purple Light District is one of Hobopolis's side areas. It opens only after the clan's Hobopolis instance has its sewer cleared and enough hobos killed in Town Square. Every kill there uses up the clan's shared Hobopolis progress, and its noncombats spend clan resources. So this is clan play, not a solo grind.

**Built.** `completion.leprecondo` may enter The Purple Light District for the wet bar only; Hobopolis and the Clan Basement stay on `smm.daily.completionSkipZones` for every other sweep, except that since 2026-12-24 the locket sweep may enter A Maze of Sewer Tunnels ([#166](https://github.com/sachamm/KoL/issues/166)).

1. **No clan ask.** Sacha, 2026-12-10: adventuring in Hobopolis is normal member play and needs no clan-chat ask (unlike changing the fax).
2. **Choices.** For the visit only, the worker sets these choices (by KoLmafia number) and puts the old values back after: 219 The Furtivity of My City, option 1 (fight a sleaze hobo); 223 Getting Clubbed, option 1 (try to get inside); 224 Exclusive!, option 1 (fight a sleaze hobo); 205 Van, Damn, option 2 (walk away from Chester, no turn used). It never picks the options that spend clan Meat, move trash or change the club's popularity.
3. **Chester.** When the zone is clear of hobos, every visit is Chester's van. The worker then stops and leaves the zone alone for the day; the boss is for the clan's raid.
4. **Not opened.** KoLmafia cannot tell whether the clan has opened the zone (1,250 hobos killed in Town Square). If it is closed, the first visit is refused, no turn is spent, and the zone is left alone: until the clan's next raid when the raid log says Hodgman is defeated, otherwise for 7 days ([daily-script.md](daily-script.md)).
5. **Lucky!** The worker stays out while Lucky! is active, so it is not spent on the zone's lucky noncombat.
6. It shares the worker's 6 turns and its one-piece-a-day rule with the tank. Kills here count toward the clan's Hobopolis progress like any member's.

## 3. The wartime pieces: wait for an ascension

The fruit-smashing robot and the kegerator need the Island War zones: Wartime Hippy Camp during the war (in the frat disguise), and the bombed frat house afterwards (the hippies must win). Neither can be reached in this aftercore. Discoveries carry across ascensions, so the next ascension's route should visit both, even though that is not the fastest route (see [Paths that serve other goals](aftercore-goals.md#paths-that-serve-other-goals)).
