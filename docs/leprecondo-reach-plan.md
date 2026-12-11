# Leprecondo pieces out of reach: plan

Sacha asked on 2026-12-10 for a plan for the sensory deprivation tank and the clan dungeon run (issue #165). This is that plan. Nothing here is built yet; each step gets its own pull request.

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

**Plan.** On a day when the tank is missing, no piece has been found yet and Fishy is active, the `fishing` task spends its first 6 Fishy turns in The Marinara Trench with the Leprecondo in inventory, then goes on with its usual sea grind.

- It moves 6 Fishy turns from the usual fishing target to the Trench. No extra turns are spent.
- Breathing gear comes from the dressup's underwater handling (#232).
- Turns count toward `smm.completion.leprecondoTried.15`, so the 18-turn give-up still applies.
- If a day has too little Fishy left (under 7 turns), it waits for a better day.

**Check.** Expect `leprecondoDiscovered` to gain 15 after one such day.

## 2. The Hobopolis run for the wet bar

**What it needs.** The Purple Light District is one of Hobopolis's side areas. It opens only after the clan's Hobopolis instance has its sewer cleared and enough hobos killed in Town Square. Every kill there uses up the clan's shared Hobopolis progress, and its noncombats spend clan resources. So this is clan play, not a solo grind.

**Plan.**

1. **Read-only check.** A `completion.read` line reads the clan's Hobopolis state (the raid log, read-only) and reports whether The Purple Light District is open and how many hobos are left there.
2. **Ask first.** Clan dungeons are shared, so the run follows the clan fax rule: a dialog to Sacha that cancels after 1 minute, then a clan-chat ask, then 1 minute of watching for objections. It runs only if nobody objects. **Open question for Sacha:** does the clan want this ask for Hobopolis turns, or is a member's normal Hobopolis play fine without one?
3. **The run.** On a day with no piece found yet, spend up to 6 encounters in The Purple Light District with the Leprecondo in inventory, using the clan's usual noncombat choices (never the ones that spend clan items). Stop as soon as `leprecondoDiscovered` gains 26.
4. Remove The Purple Light District from the skip list for this worker only. The locket sweep keeps skipping all clan dungeons.

## 3. The wartime pieces: wait for an ascension

The fruit-smashing robot and the kegerator need the Island War zones: Wartime Hippy Camp during the war (in the frat disguise), and the bombed frat house afterwards (the hippies must win). Neither can be reached in this aftercore. Discoveries carry across ascensions, so the next ascension's route should visit both, even though that is not the fastest route (see [Paths that serve other goals](aftercore-goals.md#paths-that-serve-other-goals)).
