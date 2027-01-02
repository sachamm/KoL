# smmdaily: the daily run

`smmdaily` runs the day as a list of tasks, in order, with a journal, no questions, and safeguards around spending, MP and garbo. It is built from [daily-script-plan.md](daily-script-plan.md). The goal it serves is in [aftercore-goals.md](aftercore-goals.md). How close it gets is scored in [daily-script-scorecard.md](daily-script-scorecard.md).

**Status (2026-11-26): November 25–26 live logs reviewed; reliability, accounting, allocation and reporting corrections implemented and tested offline. Five consecutive unattended live completions remain the acceptance milestone.**

In this milestone almost every task runs today's code, lifted block by block out of `dailyGrind()`. What is new is the engine around it. Later milestones replace the blocks one at a time.

**Questions come first (Sacha, 2026-12-11).** Unless there is a really good reason not to, every user interaction runs right at the start of an smmdaily run, so the rest runs unattended. Questions go in phase 0 tasks. On approval, `ask.fax` handles the entire clan conversation and fax switch right then. Every question waits a minute for an answer, then takes its default (Sacha, 2026-12-11); a `smm.dailyGrind.<name>` preset answers one ahead of time (`smmConfirm`, `dailyGrindConfirm`). Only a headless KoLmafia takes the default at once, because its console prompt ignores the timeout.

## First use

1. `git update`, then `smmPrefs apply`. This sets the Day 0 settings below. On the development Mac, link `smmdaily.ash` and every `scripts/smmDaily*` file and what they import, such as `smmCrimboMap.js` (without it the labyrinth falls back to `crimboRooms`/`crimboVeins`) into the KoLmafia scripts directories instead; `ls scripts/smmDaily*` lists them.
2. `smmdaily plan` at any time. It changes nothing and shows every task, whether it would run now, and why not.
3. `smmdaily dry` walks the day without doing anything.
4. On the Windows machine only: `set smm.daily.runner = true`. On any other machine `smmdaily run` stays a dry run.
5. `smmdaily run` in place of `dailyGrind`. Since 2026-11-24 it runs the whole day: the diet, the grinds, the forced noncombats, garbo, the nightcap and `good_night`, then the close. Do not run garbo, `diet.ash` or `good_night` by hand as well.

If `smmdaily plan` prints `Returned: aggregate location [0]`, KoLmafia has no script called `smmdaily`: the files are not installed on that machine. With no script of that name it runs the command-line namespace instead and prints the value of its last line.

**Stopping a run.** KoLmafia runs one command at a time, so nothing can be set from the gCLI while a run is going: a second command waits until the run ends.

- To stop at a point you know ahead of time, `set smm.daily.halt = <task>` before the run. It stops after that task and clears itself.
- To stop right now, press Esc, as with any script. That aborts in the middle of the current task.

Either way, `smmdaily run` again carries on from where the day stopped. A task that was aborted is closed in the journal and started again from its beginning. Today's code already skips what the game says is done, as it does when you rerun `dailyGrind`. A task aborted twice in one day is marked failed and skipped. `smmdaily retry <task>` lets it run again.

## Commands

| Command | What it does |
|---|---|
| `smmdaily plan [phase\|task]` | Lists the tasks and where each stands. Changes nothing. |
| `smmdaily dry [phase\|task]` | Walks the day and prints what would run. Changes nothing. |
| `smmdaily run [phase\|task]` | Runs the day, or one phase (`preflight`, `breakfast`, `free`, `grinds`, `completion`, `garbo`, `nightcap`, `close`) or one task. |
| `smmdaily status` | The plan, the spending ledger, the fence, the run lock and an active liver-capacity lock with its recovery command. |
| `smmdaily journal [n]` | Today's journal, or its last n lines. |
| `smmdaily retry <task>` | Lets a failed or finished task run again. Counters and spending are kept. |
| `smmdaily fence-status` | Reads persistent fence ownership and pending transfer counts without moving items. |
| `smmdaily income` | Reports the observed cash-source window; does not buy, sell or claim resource profit. |
| `smmdaily book` | Books today's purchases as operating spend and prints the ledger. |
| `smmdaily audit` | Books purchases, checks their prices, and lists daily resources with uses left, with the Meat the uses left are worth where a value is measured or priced: forced noncombats at one Shadow Rift force each (`smm.forcedNC.riftValue`), Cinch at a sixtieth of that, Hermit clovers and genie wishes at the average sale price of an 11-leaf clover and a pocket wish, free beach walks at 1,000 (the diet planner's figure). The rest say how many have no value yet. Before the nightcap that list still holds what the nightcap steps and `good_night` spend, so run it again after them. |
| `smmdaily unfence` | Takes fenced items back out of the closet. |
| `smmdaily unfence accept-missing` | Does what `unfence` does, then writes off fenced copies whose closet is empty (they left by hand or through another script) and clears them from the record, so the next run can start. Prints the shortfall and adds it to `smm.daily.fenceWrittenOff`. An item the closet still holds copies of, or a pending transfer, is left for `fence-status`. |
| `smmdaily settings` | Every `smm.daily.*` setting with its value and meaning. |
| `smmdaily decisions` | Read-only: what today's run would decide and why: the task order (including the Crimbo day order), turn values, the labyrinth budget, gem piles, veins and rooms, diet curves and commands, chicken vapor, the spend-down, the gem store, the labyrinth's report-only lines from today's last run (vein yield, Giant Vein looter rank) and the closeted-chisel plan, garbo's arguments, the labyrinth map's state, the kill switches (plan 1.7) and the other Crimbo settings. Changes nothing (the offline tests run it logged out). |
| `gardenledger report [days]`, `gardenledger baseline [first] [last]`, `gardenledger day <yyyyMMdd>` | The garden ledger (`smm-garden-ledger-<player id>.txt` in KoLmafia's data folder, outside Git; [garden plan](slot-plans/garden.md) section 9): one row per game day from the session log, the schedule's `SMM_GARDEN` lines and the store log. `report` checks section 9's acceptance over the last 14 days (harvest days and rock sets, paid fights outside tall grass, fertile days without fertilizer, mushroom visits and level drops, rose fights and photos, deposits apart from sales and Meat received); `baseline` fills rows for days that have none or an unfinished one (default 2026-11-23 to 2026-12-23; with only a first day, to yesterday; never today); `day` prints one day's row without writing it. |
| `workshed [offers\|damage\|cost\|surplus]` | Workshed visits by hand: records and comparison. See **Cabinet and TakerSpace goods**. |
| `smmdaily choir [arm today\|arm tomorrow\|disarm\|block [extra] [check]\|repeat abdominous\|boozehound]` | The Hell's Bell Choir block morning (#647) and its locket block (#646): shows it, arms it, clears it, fights the block (`extra`: and more overdressed fights), or repeats a demon in the locket. Arming is refused while no opened Choir is held. See **Hell's Bell Choir** under **Workshed visits**. |
| `smmdaily reset` | Clears what a crashed or killed run left behind: the run lock; `autoSatisfyWithCloset` and `garbo_autoUserConfirm` when a crashed garbo run left them at their temporary values (a value changed since is kept); the no-buy fence (`smm.daily.buyFence`, with the automatic-buying settings it saved); and the collection-grind marker (`_smm.grind.active`; the grind's paid-turn reservation is kept). The start of the next real `smmdaily run` lifts the same fence and clears the same marker. Finished tasks, daily counters, spending and closeted (fenced) items are kept: use `smmdaily unfence` for those. |

A killed run can leave its active marker behind after rollover. The pre-adventure
hook then stops manual adventures with a game-day-changed message. Inspect the
interrupted run and confirm it is no longer running, then use `smmdaily reset`
to clear that stale lock before manual adventuring, or `smmdaily run` to start
today's run. The hook deliberately retains the rollover fence so a still-running
daily script cannot silently spend resources on a new day.

## The day

Each task has a mode: `off`, `dry` (announce it, do nothing), `legacy` (today's code) or `on` (the new code, where there is some). `set smm.daily.task.<id> = <mode>` sets one task. Otherwise the mode comes from the profile, `smm.daily.profile`:

- **`legacy`** (opt-in) is what `dailyGrind()` does today, in the same order, plus the new safeguards, followed by what used to be run by hand after it: `diet.ash` (see [diet.md](diet.md)), garbo, the nightcap steps and `good_night`.
- **`plan`** (the default) is the plan's target under its recommended decisions: garbo is the Meat engine. The Oasis and the champagne bottle are off, because garbo uses those turns and the bottle. The IoTM route runs its free actions early and its paid ones after the Museum grinds. `smmdaily` runs `garbo` itself.

| Phase | Task | What it runs | legacy | plan |
|---|---|---|---|---|
| preflight | `day.open` | Records the opening Meat, warns about settings, runs `smmPrefs apply`, saves the target register's opening counts | on | on |
| | `ask.fax` | Asks for approval, then immediately asks the clan, waits a minute and fetches the photocopy. A possible objection prompts for cancellation. Both dialogs time out to leaving the fax alone | on | on |
| | `ask.crimbo` | Crimbo 2026: asks whether to spend labyrinth turns today (no answer in a minute, or headless, takes `smm.daily.crimboTrialDefault`, yes) and, when a spare unread Grimoire of Wrath is held, whether to read it (no answer is no). Asks only what applies. See **Crimbo 2026** below | off | on |
| | `crimbo.notice` | Crimbo 2026 close: looks for the closing notice (`main.php`, the island) until one is seen and prints the notice or the fallback in force, every day of the event. See **Crimbo 2026 close** below | off | on |
| | `event.museum` | Refreshes active event items' Museum rankings once per game day (`nobuy`, Phase 0, before `store.open`), with per-item same-day resume and soft outage handling. See **Daily active-event Museum refresh** below | off | on |
| | `store.open` | `stockStore` | legacy | on |
| breakfast | `eudora` | The correspondent (Eudora) slot, `smm.daily.eudora`: off, report (default) or act. Reads which correspondents are owned and active, records the day's delivery, New-You quest and VIP total, and (act only) sets the slot plan's default. See **Correspondent** below | off | on |
| | `reserve.stock` | Buys each item the run uses up to its run reserve (`data/smm-run-reserve.txt`); see **Run reserves** below | on | on |
| | `mp.bootstrap` | Restores MP from free sources, then repeats breakfast if a summon failed. A summon breakfast still cannot confirm is a shortfall: the task stays open and the next run repeats it, without spending one of its two critical attempts (#419) | on | on |
| | `rufus.quest` | On a day garbo starts before `forced.nc` has beaten a Rufus boss: takes an artifact quest, before the first adventure would bring a boss quest. Skipped on other days. See **Rufus quests and garbo** below | off | on |
| | `breakfast.second` | `secondBreakfast`, `burnHP`, `burnMP` | legacy | on |
| | `drip.prep` | Eats the drippy nugget and drinks the drippy wine, which give the Drip its turns, before the diet fills the organs | legacy | on |
| | `diet` | `call diet.ash execute fillBase yes`: fills 100% of base organs and planned cleaners without leaving phase-3 gaps for garbo | on | on |
| free | `garden.open` | The garden schedule ([garden plan](slot-plans/garden.md) 5.1, `smmGarden.ash`): a held crop or a missed day's crop first, then the rose (plant, maze census, a free fight with the combat lover's locket on for each rose monster the locket lacks, garbo's two rose settings), the rock harvest, the mushroom visit (the free piranha plant fight, then fertilize or pick by 5.2's rule), the mushroom stock (deposits that close a place; breakdowns and one colossal listing only once #599 allows them) and the spade's digs, then tall grass for the paid fights. Its fights run inside the IoTM route's combat setup, after repairing a route interrupted on an earlier day. A day-pass rose maze, or a held one, is worked here too; a pass or a loam is used only with Sacha's setting and never bought (#597). At most 10 verified swaps; one unconfirmed swap stops garden work for the day. A failed gate or an owed visit is a note, never a failure. Tall grass also goes back before `route.paid`, every garbo start and `crimbo.labyrinth` (`smmGardenEnsureGrass`), and `nightcap.before` retries an owed mushroom visit first | on | on |
| | `route` | The IoTM route. `legacy` runs all of it, `on` only its free actions | legacy | on |
| | `deeds` | The four no-adventure deeds of `dailyDeedsAdv` (garden familiar item, space jellyfish, li'l pirate costume, LOV Tunnel), each only while the game shows it unfinished; the task stays open until all four are done. The jellyfish gets three encounters in its own zone; redirects (June cleaver, sausage goblin, ...) don't count, up to eight of them (#507). A missing li'l ninja costume, a chance drop of the jelly fights, is only reported | legacy | on |
| | `crimbo.vapor` | One chicken vapor a day (+5 adventures; Crimbo 2026, still usable after it): the cheapest of a spare owned copy, 10 spare Hell rubies at A Demonic Store, or the mall within its own cap (see below), used only when that costs less than 5 x `valueOfAdventure`. See **Crimbo 2026** below | off | on |
| | `crimbo.grimoires` | Reads a spare sin grimoire (Grimoire of Wrath: Wrath Enthusiast) whose skill is not known yet, only after a yes from `ask.crimbo` today | off | on |
| | `crimbo.shop.early` | Crimbo 2026: never buys from the mall. With `smm.daily.crimboFamiliarShackleSafe` on, makes one familiar shackle from 100 spare Hell diamonds. See **Crimbo 2026** below | off | on |
| | `crimbo.tammy` | Crimbo 2026 (plan v5 3.4, #525): visits Tammy once a day. Free: no turns, Meat or fight. Never visits Abuela's chrysalis. See **Crimbo 2026** below | off | on |
| grinds | `fishing`, `bounty`, `science`, `nep`, `pregrind`, `dolphin` | As in `dailyGrind()`. Handing in the snack or booze quest ends the party until rollover ("Party's Over", seen on 2026-11-26 and 2026-11-30), so `nep` fights at that noncombat instead while doing so loses more free turns than the paid turns it takes to reach the next one, and records any free turns lost after the quest in `_smm.nep.blocked`. | legacy | on |
| | `workshed` | The backstop for the safe workshed return (#611): with a visitor installed and today's change unused, takes what its harvest gives without a turn (the TakerSpace delivery, a ready cabinet consult), walks away from its choice and puts the keeper (`smm.workshed.target`, the model train set) back. It never buys, never drives the Asdon and never aborts; `smm.dailyGrind.asdonTurns` is no longer read. Otherwise the owned-workshed comparison (`smm.workshed.valuesFile`). A switch that cannot be confirmed leaves the installed workshed in place and fails only this task, which the next run tries again. See **Workshed visits** below | legacy | on |
| | `hold` | Stops the run after the bounty when `smm.dailyGrind.useBanishers` is `false`, or `highItem` is `false` with the champagne bottle still usable | legacy | on |
| | `champagne`, `oasis` | As in `dailyGrind()` | legacy | off |
| | `beerLens`, `ghostCostume`, `spacegate`, `fantasyRealm`, `pirateRealm`, `dailyDungeon`, `drip`, `gingerbread` | The Museum grinds, as in `dailyGrind()` | legacy | on |
| | `route.paid` | The IoTM route again, with paid turns | off | on |
| completion | `completion.read` | Reads the completionism checklist from the game and prints it: the locket's missing monsters (also written to `data/smm-completion-live-<playerid>.txt`), the skills not known or not permanent (same file), where each owned Item of the Month and of the Year is and which ones the account does not show (same file; [ownership check](iotm-completion-audit.md#ownership-check)), the Eternity Codpiece's five gems (same file), New-You Club VIP points, Heartstone words and letters, Leprecondo furniture, Gingerbread City upgrades. Each row says what the phase does next. Spends nothing. | on | on |
| | `completion.seamaps` | Buys the sea maps Big Brother sells for sand dollars (Marinara Trench first, then the Dive Bar, Madness Reef, Anemone Mine, the Skate Park), as far as the sand dollars go. Spends no turns. | on | on |
| | `completion.leprecondo` | Looks for one undiscovered Leprecondo furniture piece in its zone: up to `smm.daily.completionLeprecondoTurns` paid turns | on | on |
| | `completion.heartstone` | Steals Heartstone letters that spell a word still locked: up to `smm.daily.completionHeartstoneTurns` paid turns where monsters carry the next letter | on | on |
| | `completion.locket` | Fights monsters the combat lover's locket lacks, with what is left of `smm.daily.completionTurns`, in the reachable zone most likely to hold one | on | on |
| garbo | `forced.nc` | `grindRufusAndTheShadowRiftsForFree`: spikolodon spikes, McHugeLarge Avalanches and Fiesta Exits (resting for Cinch) at the Shadow Rift, before garbo can spend the rests and Cinch. Its last Rufus quest is an artifact quest, for garbo. See **Rufus quests and garbo** below | legacy | on |
| | `crimbo.pickaxe` | Crimbo 2026: the pickaxe ladder at Uncle P's Antiques (`smm.daily.crimboPickaxeResale`: off, report or act). See **Crimbo 2026 pickaxe ladder** below | off | on |
| | `diet.pregarbo` | `call diet.ash turngen fillBase sweat yes`: casts ready `Sweat Out Some Booze`, fills any remaining base organ space and consumes available phase 2 turngen (chocolates, tofu, sausages, Ancestral Recall) before garbo runs (see [diet.md](diet.md#garbo-diet-comparison-and-coordination-240)) | on | on |
| | `completion.fax` | Fights a wanted photocopy with the locket for one completion turn before `garbo`. When run alone it can also ask and fetch if needed | on | on |
| | `garbo` | Fence, `garbo -N`, unfence | on | on |
| | `crimbo.labyrinth` | Crimbo 2026: spends the adventures garbo left for it in the Endless Hell Labyrinth. It takes gem piles and the Giant Vein (on their own turn allowance), then veins and rooms from the live map up to `smm.daily.crimboTurns` (50), with no cap on a Crimbo-first day. Rooms must be worth at least `smm.daily.crimboStopValue` a fight. `smm.daily.crimboVeins` and `smm.daily.crimboRooms` are used only when there is no valid live map today. Stops softly | off | on |
| | `halloween` | Halloween only: garbo keeps `smm.daily.halloweenGarboTurns` (75) adventures for its own work and leaves the rest, then `freecandy <blocks>` spends them on trick-or-treat blocks. Runs only when a block beats the turn value. See **Halloween** below | off | on |
| | `crimbo.store.lab` | Crimbo 2026, plan v5 1.12(d) (#524): once a labyrinth day, as soon as `crimbo.labyrinth` is finished or failed for the day, 3.2's conversion (the `crimbo.shop.close` rows, from owned spare gems only) and then `crimbo.store`'s deposits and listings, so the night's gems sell from the afternoon. The close runs both again within the same day's caps. `crimbo.store`'s switch turns it off too. See **Crimbo 2026 safe finish** | off | on |
| nightcap | `eudora.late` | Act only: the correspondent switch that waited for the day's New-You quest, or that `eudora` could not make. See **Correspondent** below | off | on |
| | `nightcap.before` | `beforeOverdrunkGoodNight` | legacy | on |
| | `diet.turngen` | `call diet.ash turngen sweat yes`: catches newly ground sausages and newly built sweat after garbo, and sets `_smm.diet.stopAt` before `garbo.final` | on | on |
| | `crimbo.tower` | Crimbo 2026 (plan v5 2.6, D5, #515): a guard tower standing on the live map is fought once with the labyrinth's macro when the winnability rule passes; otherwise, or in report mode, the alert `guard tower standing, not fought: <reason>`. `smm.daily.crimboTowerFight`: off, report (default) or act. See **Guard towers** below | off | on |
| | `garbo.final` | Fence, garbo down to the diet's stop point (`_smm.diet.stopAt`, all adventures when it is 0), unfence | on | on |
| | `diet.finish` | `call diet.ash finish yes`: the rest of the diet and the nightcap drink. When finish's stop point is lower than turngen's (Sweat Out Some Booze is counted only by finish), it runs garbo down to the new one and finishes again, at most twice. Wherever it cannot spend the adventures over the stop point sober, it still drinks the most efficient nightcap, and `goodnight.adv.excess` burns what passes 200 with Drunkula's wineglass (`crimboLastCallNightcap`, #542). | on | on |
| | `goodnight.adv` | `good_night_adv`: the overdrunk turns | legacy | on |
| | `halloween.leftover` | Halloween only, overdrunk, after the fax, Time-Spinner, locket and Daycare turns and before `goodnight.adv.excess`: every adventure left goes to `freecandy` blocks instead of rolling over, while a block beats the turn value | off | on |
| | `goodnight` | `good_night`, then the rollover check again, since its free turn generation can add adventures. It takes the Kramco sausage grinder off a familiar before making sausages, and goes on without new sausages if they can't be made (#506). When the excess goes to garbo (Drunkula's wineglass), here and in `goodnight.adv.excess`, garbo starts like every other garbo run of the day: fenced when `smm.daily.garboFence` is on, with its purchases marked as garbo's; a sink that does not finish falls to the next one, and fenced items that do not come back stop every later sink and leave the gear alone. Every rollover dress-up records its result in `_smm.daily.rolloverDressed`, and the task is done only when the last one succeeded: otherwise it stays unfinished, so the next run tries again and the runner's emergency dress-up still runs. The runner also dresses whenever `_smm.daily.rolloverDressed` is `false`, and records a success there | legacy | on |
| close | `close.unfence` | Takes back anything still fenced | on | on |
| | `close.outfit` | The rollover outfit (`maximize adventures, switch tot`) at the end of every run that has no finished `goodnight`: a day cut before the nightcap, past last call or after a failed `garbo.final`. A teardown task, allowed under the diet's capacity lock, never while fenced items are out. See **Crimbo 2026 safe finish** below | on | on |
| | `workshed.visit` | The evening workshed visit, `smm.daily.workshedVisit`: off (default), report or act. Once goodnight is over, with today's change unused, the keeper installed, the run's own game day and 15 minutes to rollover, installs the visitor and takes its first harvest. A visit a run left half done is finished by a later run the same day. See **Workshed visits** below | on | on |
| | `workshed.surplus` | Cabinet and TakerSpace goods that the Museum pause keeps out of the case, `smm.daily.workshedSurplus`: off (default), report or act. Lists up to a week of our share of sales and takes nothing out of the case. See **Cabinet and TakerSpace goods** below | on | on |
| | `garden.close` | The night's garden crop, once the day's fighting is over (`goodnight` done, the rollover cutoff or last call reached, or teardown after an exhausted critical task): spores until the test night has passed, rock on the test night itself, then the daily crop; an absence crop when `smm.IR.gardenAbsence` is set. Records today's fertilizer drops for tomorrow. A teardown task, allowed under the diet's capacity lock | on | on |
| | `close.book` | Books the day's purchases | on | on |
| | `free.crafts` | Reports candidate uses of remaining free crafts. Never buys or crafts. | on | on |
| | `crimbo.shards` | Crimbo 2026 (#824): acquire `shard of Helletite` for Museum Top 10 via 0-turn crystal wall digging (owned spares → Demonic Store gem rows → discounted Uncle P's → small Mall batches on final day/notice; `smm.daily.crimboShardDig`: off, report (default) or act) | off | on |
| | `crimbo.shop.close` | Crimbo 2026: the 1-, 10- and 100-gem rows at A Demonic Store, made from spare gems once the day's gems are in, including chicken vapor from spare rubies. Each row runs up to the Museum gap plus the day's sales cap. See **Crimbo 2026** below | off | on |
| | `crimbo.store` | Crimbo 2026: Display Case deposits up to the Museum target, then spare copies listed within the day's sales caps | off | on |
| | `crimbo.close` | Crimbo 2026 close (`smm.daily.crimboClose`, `crimboCloseBuy`: off, report or act; report by default): from the notice or game day Jan 2, all permanent Crimbo 2026 Top-10 gaps cheapest-first then #1 gaps cheapest-first (comparing A Demonic Store crafting vs. Mall across 1/10/100/1,000/10,000-gem tiers) and everything else listed; the account's close list (D3) bought or crafted from the final day. See **Crimbo 2026 close** below | off | on |
| | `close.store` | `stockStore` | legacy | on |
| | `crimbo.towerbuy` | D5 (#515): one demonhorn cap and one double-ended trumpet for inventory, once each, when none is held anywhere. `smm.daily.crimboTowerBuy`: off, report (default) or act. See **Guard towers** below | off | on |
| | `close.spend` | `smmSpendRun` | legacy | on |
| | `close.report` | Grind ledger, spending ledger, price check, unused daily resources, the register's all-source gains. Adds the day's Möbius and Mayam uses to the measurement ledger ([measured-values.md](measured-values.md)). Writes the day's garden ledger row (`smmGardenLedger.ash`, [garden plan](slot-plans/garden.md) section 9, #594) and rebuilds yesterday's from its whole log when it is not complete; a ledger error is only a note | on | on |

**New code in the plan profile.** Since 2026-12-04 every task has its own implementation (`scripts/smmDailyNew.ash` for the ones that wrapped `dailyGrind()`); the legacy profile still runs the old blocks in `smmDailyLegacy.ash`, and `smm.daily.task.<id> = legacy` picks the old one for a single task. Each grind now has a done-test that reads what it spends (`_beerLensDrops`, `_spacegateTurnsLeft`, `drippyJuice`, `dailyDungeonDone`, `_fantasyRealmDone`, the PirateRealm flag, Fishy and water breathing, the Eldritch fights, the party's free turns, the champagne charge, the dolphin item, Gingerbread City turns), and tells `dailyGrindEnd` whether it finished, so a grind that stops early stays open and is retried instead of being recorded as done. FantasyRealm no longer sets `_fantasyRealmDone` itself when `fr best` did not finish. Gingerbread City counts as decided when the leaderboard is left for `gbc win` by hand or the grind is declined (`_smm.daily.gingerbread`). The nightcap tasks, `forced.nc`, `hold`, `oasis` and the store/spend tasks were already self-contained blocks with explicit outcomes and run the same code; the overdrunk fax fight gained a done-test. None of this has run in the game.

In the plan profile, `close.store` stocks the shop and `close.spend` runs the spending portfolio. Plan `goodnight` skips both even if either closing task is off, dry or waiting for garbo. Legacy `goodnight` still stocks, spends and burns free crafts.

`smm.daily.freeCrafts` defaults to `report`. Use `off` to skip it. Blank, unrecognized and old `on` values mean report. Even `act` only reports and logs the lock. Plan goodnight still runs its old crafting burn unless `smm.daily.retireLegacyFreeCrafting=true` (default `false`) or `freeCrafts=act`, which retires that burn even while execution is locked. This can leave charges unused.

The goodnight burn (`burnFreeCrafting`, #759) crafts with charges already on hand. It ranks regular sales and Display Case savings by recent sale prices, never by an asking price alone. When neither pays, it makes the cheapest copy that first place still needs, within the 10,000 Meat ingredient limit. It checks a recipe before buying its ingredients and skips one whose ingredients the Museum still needs. A recipe that cannot be bought or made is dropped for the night and the next is tried, up to 20 failures or 10,000 Meat of unused ingredients. A recipe that could pass that amount by failing is not bought. An adventure spent, or a craft that ends half done, stops it. Inigo's is cast once at a time, only after the ingredients for a craft that needs it are in hand.

The offline draft settings under `smm.daily.` do not authorize execution. `freeCraftsMuseum` defaults to `report`, `freeCraftsSellBelowFirst` to `false`, `freeCraftsMaxDailyCash` to 250,000 Meat and `freeCraftsUntradeableBudget` to zero. The per-recipe ceiling remains 100,000 Meat. All policy exceptions and spending changes await approval.

`smm.daily.freeCraftsMaxZeroTurn` defaults to `0` (off). A positive value screens independent alternatives against that many zero-turn operations. One permits a direct recipe or a zero-turn intermediate for a finite craft. Two also permits a zero-turn parent and child. Each estimate uses spare inventory and historical input prices. Alternatives may share stock and cannot be added together. The report does not establish tool or skill access, sale eligibility or profit. No purchase or craft is submitted, even with `act`. Once finite charges are spent, the report runs at most once a day. Only one recipe per product is screened, so native crafting may choose different inputs where alternatives exist.

Each combine or jewelry step needs one meat paste outside friendly Knoll and everywhere in Zombie Slayer. Box servants are excluded. The offline ledger counts each verified zero-turn step separately and blocks a parent after an uncertain child.

`smm.daily.freeCraftsPlans` defaults to `off`. `report` screens [crafting plans](https://github.com/kolmafia/kolmafia/blob/4647b358106179d7b3213e4a0c604e8425923d2e/src/main/java/net/sourceforge/kolmafia/request/UseItemRequest.java#L6369-L6371) (item 11866, one persistent general charge each) for kinds of craft whose compatible free charges have run out. `act` does the same. A recipe qualifies only when its modeled net exceeds the 220 Meat price ceiling plus `freeCraftsMinProfit`. Its ingredients to buy and the plan together must also fit what is left of `freeCraftsMaxDailyCash`. Unknown Museum ranks are excluded, and so is anything below first unless `freeCraftsSellBelowFirst=true`. Any reserved source blocks it, including a plan charge already open. Zero-turn recipes never qualify. With no usable finite lane the report replays that day's saved observations without market requests, at most once per set of exhausted kinds each day. Alternatives may share demand and inputs, so do not add them together.

No plan is bought or used. The offline model caps each plan at the lower of 220 Meat and the verified average plus 10%, buys at most one per craft and only without a spare copy, and ties the opened charge to one product and attempt. `_smm.daily.freeCraftsPlansUsed` counts verified uses and resets at rollover. An uncertain purchase, use or craft blocks further work until reconciled.

`smm.daily.freeCraftsInigos` defaults to `off`. Even with both this setting and `freeCrafts` set to `act`, live MP reservations and casts remain disabled. No executable demand provider or verified single-submission cast adapter is installed. The offline model reserves MP for one cast before plan goodnight burns buffs only when verified demand exceeds compatible passive charges. It defers casting until those charges run out. The December 27 Turtle Tamer example used 8.1 of 29 passive charges and modeled no additional resale income from Inigo’s.

Normal cleanup releases only the MP reserved by that invocation. A same-day restart can release a matching durable lease only with `freeCrafts=act` and both dry modes off. Report and dry runs leave the reservation untouched. Changed quantities require reconciliation. A missing reply, unexpected song change or outfit drift leaves a cast unverified.

Before ordinary run-start work, Daily checks for interrupted craft transactions. A same-day recovery invocation can only finish the originating checkpoint and recover the rollover outfit when safe and authorized. Disabled recovery, a conflicting ledger or an uncertain outcome requires intervention. A dry run cannot resolve it. See [daily spending](daily-spending.md#free-craft-allocation-and-recovery-offline-draft).

The report uses cached Museum ranks and may request market quotes. Its settings under `smm.daily.` are `freeCraftsMinProfit` (500 Meat), `freeCraftsMaxIngredientCost` (100,000 Meat) and `freeCraftsMaxLookups` (40 Pricegun requests). It requires a clear fence and more than 120 seconds until a known rollover. Until spending is ready, only recipes with spare owned inputs qualify. Each run checks again. Installation and live reports need separate authorization.

Pricegun holds 30 requests for crafting, or 60 when legacy crafting is retired or the setting is `act`. The run cap still applies. An off or dry task releases the hold at startup, and a terminal attempt releases unused requests. A temporary skip keeps the hold. Discovery budgets 40% for prior winners, 30% for Museum projects and 30% for rotating discovery, carrying unused requests forward. Both products and ingredients count. Fewer than 14 sales in the preceding 14 complete UTC days rules out resale. Museum projects can still be researched with 5 to 13 sales.

The local per-player `smm-freecraft-market-v1-<id>.txt` digest preserves the cursor and quote evidence. A report samples eligible stock, input costs, rank gaps and compatible pools. The free-craft section of `smmdaily decisions` replays only a same-epoch, same-class observation with historical prices. Without one it reports missing evidence. It never refreshes the digest or rankings. Rerunning a live report needs authorization. Even with a buy pause, `dc refresh` is a separate live action that enrolls items for portfolio purchasing.

Read the scenario rows as screening estimates before one-time fills. They assume the relevant safety gates pass. Unknown ranks are assumptions only in rows 1 through 4 and never permit a sale. Rows 3 and 4 need rank proof and assume no additional fill. Rows 4b and 5 need zero fill. The locked report earns zero. Inigo rows assume remaining casts are feasible. No song is cast.

In the December 27 Turtle Tamer fixture, the screen estimated 219 products (215 in a simpler rebuild). Verify demand, inputs and eligibility for six spatulas first (about 12,900 Meat), then the four unranked products. Pie at 7/166 needs 159 copies at 3,433, or 545,847 Meat. That takes about 312 days at 1,747/day before risk. Do not buy or craft that gap for resale. Excluding pie leaves a conditional ceiling near 61,060/day, before spatula and unknown fills.

Compare 14 complete same-class baseline days with 14 matched authorized pilot days using equal sell-through windows. Reconcile units to sales, charge purchases once, value owned inputs at achievable alternative proceeds and deduct incremental costs. Separate unsold stock, collection outlay and avoided purchases. Report daily net, net per available charge, utilization, committed capital and sell-through. Use a multiplier only against a comparable positive realized baseline, otherwise show absolute change. Missing attribution is inconclusive. Stop for any safety mismatch, unapproved spending or paid turn.

The `close` tasks run on every `smmdaily run`, and come after `good_night`, so the report's list of unused daily resources is the day's real one. If the nightcap is not in when the report runs, it says so first.

**Crimbo 2026 safeguards and evidence (#750).** The safeguards, settings and recovery instructions marked #750 require the runtime changes in [PR #752](https://github.com/sachamm/KoL/pull/752). On older installations, keep `crimboGemPickaxe` in report mode and `crimboTubs` off. Previously enabled settings can still spend gems or adventures there. See the [council review](crimbo-2026-council-v7.md) for the evidence and conditional rollout decisions. No change to the turn-split switch or authority to spend.

- `smm.daily.crimboTubs` and `smm.daily.crimboHelletype` are independent, off by default and **report only**, including for earlier true settings. When short on resistance, the report compares reachable piles in the current outfit, considers free boosts and accounts for displaced turns. The terminal estimate reserves another turn for its once-daily opportunity. An unavailable effect or a prior terminal use excludes that option. No bath or word is submitted. Ordinary piles require an enabled matching choice 1652 form and a known resistance element. Physical piles have no verified resistance form and are excluded from this matcher. Giant Veins use their own controls.
- In addition to the unchanged turn file layout, `data/smm-crimbo26-actions-<player>.txt` links each new visit to its exact turn key. It records the decision, source, before and after deltas, outcome and drops, including free kills, banishes and tower attempts. No session HTML is stored there. Keep both files private and together. The P&L distinguishes observed costs, unobserved legacy rows and free diamonds. A changing mark is separate from sale proceeds.
- **Recovery.** An interrupted result can restore only the recorded local row or confirm an identical row. An intent alone, missing data or conflicting row stops more labyrinth requests. Keep both ledgers and their `.prev.txt` copies private. A backup can predate a submitted request, so never restore it blindly. Preserve both files, compare the exact ID, key and session evidence under exclusive ownership and resolve the discrepancy before resuming. Never clear the counter or repeat the request as a recovery step. Store quarantine is independent.
- See [replay and holdout commands](../tests/fixtures/crimbo-replay/README.md) for `--actions`, `crimbo-shadow.cjs` and quote inputs. A dated vein alert and the optional quote comparison are advisory. The pickaxe interval is a hypothesis. The shadow model excludes unverified banish credit and accepts only independently established combat drops for its season baseline. It does not change routing. No shadow result substitutes for the independent Barf-day check below.

**Crimbo 2026.** Crimbo Island (the Big Mountains, from 2026-12-15, end date not known yet) holds the Endless Hell Labyrinth, a shared JavaScript map: a turn there is `crimbo26.php?action=adventure&pos=X,Y` on a room picked from compressed map chunks. The council plan of 2026-12-16 ([Crimbo 2026 plan](https://claude.ai/artifact/4WYbJU8rxGgRicyhJtXvzi), from Tquilla's 16 Dec log) found gem veins beat Barf, rooms are a bet on the Crimbonium pickaxe, and the Museum comes first. What smmdaily does (`scripts/smmDailyCrimbo.ash`, `scripts/smmDailyCrimboLabyrinth.ash`, issues #350 and #354):

- `crimbo.vapor`: chicken vapor gives 5 adventures once a day (`_chickenVaporUsed`), worth 5 x `valueOfAdventure` (22,500). A Demonic Store (shop `crimbo26`) sells it for 10 Hell rubies. The task takes the cheapest of a spare owned copy, 10 spare rubies (both valued with `smmMuseumOwnedValue`, so copies the Museum still needs are never spent) and one mall copy. The mall copy is a direct `buy` with its own cap, never `smmSpendGuardedBuy`. The cap is the lowest of: the price cap, 5 x `valueOfAdventure` less 1, (the day's spending budget − the operating reserve − `smm.daily.crimboMuseumAllowanceFloor`) / 1.5, and the Meat on hand above `smm.daily.meatReserve` and the operating reserve. The operating reserve is the cost held back for the day's Yachtzee access when the task runs from smmdaily (`smmDTYachtzeeReservedCost`), else 0. There is no mall buy while the buy fence is up, in a dry run, or before the day's spending has started. The task uses the vapor when it costs less than the adventures (a way that fails is dropped and the next cheapest tried; only copies and rubies in inventory count), and runs before garbo so garbo gets them. The day is marked decided once a way is tried, so a rerun never buys a second vapor. Names are matched exactly, since `to_item` matches fuzzily. No other gems or store items are bought: there is no mall watch (Sacha, 2026-12-16).
- `ask.crimbo` (phase 0): both questions at the start, through `smmConfirm` (a minute, then the default; headless takes it at once). Each question is asked once a day on its own (a rerun after the coordinates are set still asks about turns). Its answers are `_smm.daily.crimboTrial` and `_smm.daily.crimboGrimoiresOk` (the name of the one book a yes allows, or false).
- **Values** (`smmDCRuleValue`): during the event an item is worth 0.7 x the lower of Pricegun's last-day average (its all-history average without a daily bucket) and the median of its last 20 sales; the pickaxe 0.9 x the last day (its mall price, for that guard, `crimbo.store`, the close and the P&L, is the players' price of the day's last search, `_smm.crimbo.pickaxeMall`, never KoLmafia's own, which can be Uncle P's: #576). A day's sales of one item are capped at a quarter of the market's mean day over its three newest whole days (`smmDCCap`, at least 1; only the days since the item's first sale count, and the newest bucket alone when it has no whole day yet), less own unsold stock. Crimbo plan v5 3.2 (#472) lifted the earlier limit of 3 on items made at A Demonic Store: every 1-, 10- and 100-gem row may now be made and listed up to that cap. A 10-gem row's sale copies pass `smmDCArbitrageOk` as before; a 1-gem row never called it (its test is `smmDCSpareGem`: the gem's value under the item's, a missing gem bought at the price cap), so its sale copies beyond the ones the limit of 3 allowed (`smmDCOldSalesShareFrom`) now need a spare gem and pass `smmDCArbitrageOk` too.
- `crimbo.shop.early` (phase 2, never buys from the mall): with `crimboFamiliarShackleSafe` on, makes one familiar shackle from 100 spare Hell diamonds. It does so only when none is owned or displayed and the craft costs less than the mall price.
- `crimbo.shop.close` (close phase, after garbo and the day's gems):
  - **1-gem rows** (torment jacks, smoldering fireball, ice-cold bath bomb, can of Stinky String, cursed top, slimy hand): it makes the Museum gap plus the day's cap, one at a time, while the item is worth more than its gem. The gem is a spare one from inventory above `crimboGemReserve`. If none is spare, it buys one mall gem at the price cap, but only when that copy would come out spare (`smmSpendGuardedBuy`, so the fence and half-net allowance hold).
  - **10-gem rows**, chicken vapor among them: copies are made only from 10 spare gems above the reserve, up to the gap plus the cap. A copy for the Museum is made when the craft beats the mall price. A copy for sale is made when 0.7 x the item's mall price, or its rule value if lower, beats the gems' cost by 15% (`smmDCArbitrageOk`). From game day Dec 31 no deviled ham, bloodsicle or bottle of Lacryma Diaboli is made for sale (December-only consumables, plan v5 3.6); a copy for the Museum still is.
  - **100-gem rows**: one copy for the Museum gap when the craft beats the mall. Otherwise at most one unsold copy for sale under the same 15% margin. The familiar shackle is skipped unless `crimboFamiliarShackleSafe` is on.
  - With `crimboArbitrage` on, every copy made for sale must also clear P(e) (see the setting).
  - The task runs only while the store is open (`is_accessible`), skips a row the store does not sell today (`sells_item`), and never spends an owned gem that has no price.
- `crimbo.store` (runs on every run, like the other close tasks): for every Crimbo item, `smmMuseumDeposit` up to the target, then spare copies listed (`put_shop`) within the day's cap, counting copies still unsold in the shop, at the lower of the last-day average and the median (a rolling ask: the old first-listing floor `smm.daily.crimboListFloor.<id>` was removed in #370; an item with no price yet is not listed). During 15 to 19 December, `crimboEarlyLiquidity` raises the day's cap on drops the store does not make to at least 5. Every listing the task creates is recorded in `smm.daily.crimboManagedShop`. Each run reprices those listings to the day's ask, whatever `crimboStorePricing` says. A listing parked by hand is never added to or repriced. A price under half KoLmafia's `mall_price` is refused and logged, and nothing is listed while no mall price is known: a burst of mall-minimum sales on Pricegun once produced 100 Meat asks (issue #362). The ask is then raised to at least 90% of `mall_price`, rounded up (`smmMarketAsk`, issue #364; Sacha 2026-12-18: nothing sells more than 10% below market): this holds for everything the scripts list, here and in `smmSpend` NPC resale and surplus listings. The script never lists the sin grimoires (read or unread; the first unread copy also stays out of the Display Case), jigsaw pieces, Helletite jewellery or shards. A spare Crimbonium pickaxe is listed only while `crimboSellPickaxe` is on (the default), at the store's ask; the earlier 2,000,000 list floor was removed with the pickaxe ladder (#473). While the ladder is on or holds stock, `crimbo.store` lists no pickaxe (see **Crimbo 2026 pickaxe ladder**).
- **The gem ask** (Crimbo plan v5 3.3, #472; `smm.daily.crimboGemAskMall`, on): for the six Hell gems `crimbo.store` asks mall - 1, and the mall price is read new at every store run. The run calls `refresh_shop()` once, then sends one `searchmall "<gem>" with limit 100` a gem (a game request, as `smmSpendCheckMallSupply` sends it) and takes the lowest price tier at which the cumulative quantity reaches the depth: 2,000 for the ruby, sapphire, emerald, hematite and amethyst, 200 for the diamond (`smmSpendMallDepthPriceFrom`). KoLmafia's `mall_price()`, a cached fifth-unit price, is never the ask. The search counts the character's own shop, so the own lot (its stock, or its per-buyer limit when smaller) is taken out of the tier at its own price first, never more than that tier holds. Any gem lot is repriced to the ask and the night's gems are added at it, a lot made by hand too; a lot already at the ask is left. A lot priced at 1,000,000 Meat or more is parked: it is left, not searched, and its line says so (price a gem lot there to keep it out of the run). Nothing is listed or repriced for a gem, and the run writes one `ALERT gem ask:` journal line and prints it, when the search gave no price (the tiers returned fall short of the depth), when Pricegun has no day average, or when mall - 1 is under half the day average. Each store run logs one `gem ask <gem>:` line a gem: ask, price searched, the 200-unit and 2,000-unit tiers, the cached price and its age before the search (`historical_price`, `historical_age`), the fifth-unit price after it, the day average and the lot. `smmdaily decisions` prints the last of those asks with its time (`_smm.daily.crimboGemAsk.<id>`) and makes no search. The alert is a journal line and a printed line only; it does not raise the runner's toast or push. `smmDCGemAskSearchNow(item)` gives another task the same read for one gem (one search). `crimboGemAskMall = false` restores the ask above and the rule that a lot the run did not make is left alone. While it is on, `crimboStorePricing`'s own gem ask and P(e) test are not applied (its reserves still are).
- `crimbo.labyrinth` (phase 5, right after garbo): garbo leaves `smmDCGarboLeave()` more adventures (`garbo -N`): up to `crimboTurns` (50) less what was spent today, keeping `crimboGarboTurns` (75) for garbo, and none unless `ask.crimbo` said yes, there are coordinates and the day has not stopped. When the live map (`smmCrimboMap.js`) is valid today it alone decides, even when it lists no open room. Its veins are those not yet spent, and its rooms are the physical and hot combat rooms; a point of interest is never fought. Only without a valid live map do the rooms come from `smm.daily.crimboRooms` (`X,Y|The Word Word Place|physical or hot`) and the veins from `smm.daily.crimboVeins` (`X,Y`). Veins are mined first (choice 1647 "Mine the Vein", found by its text) and dropped from the list; a fight or choice still open after leaving one stops the task. On a Halloween the labyrinth and Halloween shares together never leave garbo fewer than the larger of `halloweenGarboTurns` and `crimboGarboTurns` (`smmDCGarboExtra`). A point of interest that `action=leave` does not close is left through its own leave option. With no garbo run today the labyrinth may use up to `crimboTurns`; with veins but no rooms garbo leaves one turn a vein. The turns garbo left shrink as they are spent (`_smm.daily.crimboLeaveSpent`), so spare adventures beyond them stay garbo's. Then, each fight, the room with the highest modelled value under its daily cap: rate x room item + 0.49/3 x gem value per T/Q/U word + the pooled pickaxe term ((finds + 1) / (fights + 2000) x 2.6M; `kSmmDCLPickaxePriorFights`) - the hot heal cost. Room items and the 16 Dec prior are in `data/smm-crimbo26-rooms.txt`; the daily cap is (Museum gap + sales cap) / rate, fixed at the room's first use that day (`_smm.daily.crimboRoomCap.<place>`). Only physical and hot rooms; hot ones only with max HP >= `crimboHotMaxHp` (10,000) and full HP. Healing is `smmSpendRestoreOwnedHP`, which now also takes rests out of the recovery lists and checks `timesRested`. The macro (`crimboMacro`, default Sing Along then Saucegeyser, or attack without it; no in-fight heal, since Cannelloni Cocoon is a noncombat skill) may not use items or abort, on any line. A failed heal stops the task. Before each fight the outfit is `item drop` (hot rooms add `1000 hot resistance 3 max`; a failed maximize is retried before the next fight), the mood runs with buying and rests out of recovery (`smmSpendRunOwnedOnly`), and MP is topped up from owned restorers for Sing Along and five Saucegeysers. A room whose `lastAdventureTrail` no longer matches is dropped. Every stop is soft: it sets `_smm.daily.crimboStop` and returns (a fight left open, a lost fight, HP under `crimboHpFloor` or a failed heal also mark the task failed; the stop line and an empty list only log a note), and the turns left fall to `garbo.final`. When the stop happens during the spend-down inside `garbo.final` or `diet.finish`, the problem is logged against `crimbo.labyrinth` and the host carries on to garbo; only a fight or choice still open stops the host (#429). Afterwards the checkpoint outfit goes back on first and the familiar second; if that fails, `crimbo.labyrinth` run on its own is marked failed (inside `garbo.final` or `diet.finish` only a FAIL line is logged), and the run goes on either way, since garbo dresses itself (#432). Room fights stop for the day when realized value falls under 60% of the modelled EV in each of the last two disjoint 20-fight windows (#432; one short window is ordinary drop variance). Every turn is written to `smm-crimbo26-turns.txt` in KoLmafia's data folder, keyed by day, turn and position.
- **Crimbo first** (issue #379, Sacha 2026-12-19: "use the labyrinth and then have garbo run in crimbo to burn our free fights"): with `smm.daily.crimboFirst` (default true) and turns for the labyrinth today, `garbo` runs `nobarf` and leaves every turn, `crimbo.labyrinth` takes every pile, vein and room turn that beats the turn value (`crimboTurns` and `crimboGarboTurns` are not used), and `garbo.final` spends the rest in Barf Mountain before the nightcap. On 2026-12-19 this ran by hand: 422 labyrinth turns, all gem piles, garbo's free fights about 6.2M.
- **Gem piles first** (issue #374, Sacha 2026-12-17/18: optimize the day for Crimbo when the event is on). From the live map (`smmCrimboMap.js`, which also counts POIs this character already used, `acchidden`, as spent), `crimbo.labyrinth` first takes A Pile of <Element> Gems (choice 1652 "Pick them Up") and the day's Giant Vein of Gems ("Take a Bunch", no resistance needed; one take a day, `_smm.daily.crimboGiantVein`; order, value and the 150-miss allowance under `crimboGiantNewest` below), worth-most first, in `1000 <element> resistance` gear, while each beats the turn value. A pile is worth twice the resistance the shared pile list names (below), x the element's gem value (`smmDCLPilesFrom`); a pile not on the list is estimated at min(102, 0.115 x distance from 0,0) gems, a little more in the ++ quadrant. The day's cap is `crimboTurns` plus the turns already spent on piles (`_smm.daily.crimboPileSpent`) plus one for each pile still worth a turn (`smmDCLCap`), so garbo leaves those turns too and keeps `crimboGarboTurns`; piles other players take first shrink it. Veins and rooms follow as before and never spend more than `crimboTurns` of their own (`smmDCLOtherBudget`). Before each pile HP is topped up from owned restorers to twice `crimboHpFloor`; a failed heal, Beaten Up or HP under the floor afterwards stops the task.
- **Shared pile list** (#411, #750). `smmDailyCrimboPiles.ash` reads https://crimbo26.lib.co.nz/piles.json, a volunteer's list of exact resistance requirements, at most once a game day (`_smm.crimbo.pileListDay`), and saves a dated, element-checked snapshot in `data/smm-crimbo26-piles-v2.txt`. Same-day observed requirements override matching feed entries. Earlier snapshots and the old two-column file supply yield hints only. A truncated or contradictory feed cannot replace a good snapshot. All 1,671 listed piles collected by 22 Dec paid exactly twice the listed resistance. A pile whose listed need is above the dressed resistance is deferred without a visit, unless it is short by 1 or 2 and Feel Peaceful is left. A listed pile is also exempt from the distance cutoff an unlisted pile of its element set. Both rules apply in the unified turn-split loop too (#432).
- **Used piles and veins** (issue #411). A pile or vein pays once per character. The map feed names the used ones only when asked for them (`&mine=1`, sent since 23 Dec; the feed changed on 22 Dec). That day it named none, and 2,792 of the run's 3,509 failed visits were to piles and veins collected or mined on earlier days. As a second guard, each map load also marks as spent every position `data/smm-crimbo26-turns.txt` shows as collected or mined by this character on any day, and every listed pile that gave nothing on two visits with enough resistance (`smmDCLUsedFrom`). Deleting that file forgets them.
- **Feed watch** (plan v5 1.14, #471). `smmCrimboMap.js` knows the feed's keys as of 23 Dec (`rooms protos towers spent towersused seq more acchidden spentshared i k n`). It writes `_smm.crimbo.feedWatch` and a red line when an answer carries a new key, or when a whole-map fetch has no `spent` list (an incremental update may leave `spent` out). `crimbo.labyrinth` logs `feed watch: ...` once a day for each message. The day's first map load (a whole-map fetch) also works out the share of the positions this character took (piles and veins in the turns file) that the feed itself marks spent. A listed pile that gave nothing twice counts as used for the run but not here, because the feed never marks it spent. The baseline (`smm.crimbo.feedShareBaseline`, recorded automatically) is the first night's share, raised by any later night's higher share. A share under 10%, or more than 10 points under the baseline, logs `feed watch: the map feed marks n% ...`, once a day. The 10% floor covers a first night when the feed was already broken.
- **Guard towers** (plan v5 2.6, #471, read-only). A guard tower stands while it is a `guardtower` room on the map (unlocked), its tower has not fallen, it is not in `towersused` and it is not spent (upstream's `availableTowers`). Standing towers are listed as `guard tower standing: <title> at X,Y` in the journal and in red: at the first map load of the day (under `ask.crimbo`, or `garbo`) and at the end of `crimbo.labyrinth`. The list is also kept in `_smm.crimbo.guardTowers`. Between runs Sacha checks by hand (morning step 0.2(d)). Since #534 the runner's push or toast alert also carries these lines on a run that did not end in error (see *Alerts* under **Second pass, relaunch and alerts (1.6)**).
- **Guard tower fights** (`crimbo.tower`, plan v5 2.6 and rule 5.4, decision D5, #515; `smm.daily.crimboTowerFight`, default `report`). It runs in the nightcap phase, after `diet.turngen` has made the day's late turns and before `garbo.final` spends them: a fight finds an adventure, a lost fight or Beaten Up cannot cost the labyrinth its turns, and `garbo.final` and the nightcap recover on their own afterwards. It never runs overdrunk (the nightcap drink is in `diet.finish`, after it). It loads today's map if no live map is held, then takes each standing tower once a day (`_smm.crimbo.towerTried`):
  - **The guard.** The tower's title names its guard through `smm.daily.crimboTowerMonsters` (default `One More Tower=1-Horned Demon|Twoer=2-horned demon|Ranged Tower=3-99-horned demon`, merged underneath any user-saved value so explicit user entries win and `Title=none` or `Title=-` suppresses a default): the 1-Horned Demon drops the demonhorn cap, the 2-horned demon (KoLmafia r29556 or later) the double-ended trumpet, and the 3-99-horned demon (r29562 or later) the d3-99. A title not listed, or a guard KoLmafia does not know, is never fought.
  - **The winnability rule** (conservative, `smmDGTWinBlockFrom`): the guard has HP and attack KoLmafia can work out, is no boss and resists neither physical nor elemental damage, and is no stronger by KoLmafia's own numbers (HP, attack, defence, expected damage a hit) than the weakest of the labyrinth's monsters, which the run beats every day with the same macro; its initiative is no higher than theirs; and, in the fight outfit after the prep (they move with gear and buffs), its expected damage a hit is no higher than theirs and maximum HP takes 10 of its hits; report mode and `smmdaily decisions` judge the rest only. The 1-Horned Demon is `Scale: 0`, like every labyrinth monster, so it passes when the character is in labyrinth shape.
  - **The fight** (act only): checkpoint outfit, Beaten Up cured with owned MP or no fight, the labyrinth's outfit for the room's element (equipping `combat lover's locket` when owned, equippable, and the guard monster is missing from `locket_monsters()`, falling back without the locket if wearing it breaks prep or the HP/winnability check, #824), the mood, owned MP and HP restorers only (never a rest) to full HP, the labyrinth's HP floors and the rule checked again in that outfit, then POI entry via `crimbo26.php?action=poi&pos=X,Y` → choice (`run_choice(opt, false)` on an unambiguous fight option) → `main.php` combat sync if needed → `smmGateRunCombat(smmDCLMacro())` → `crimbo26.php?action=leave`. The pages the visit shows are kept in `data/smm-crimbo26-tower-<date>-<id>-<pos>-*.txt`, password hashes redacted. Every fight is recorded in `smm.crimbo.towerFights` (`yyyyMMdd:pos:monster:outcome:items`) and the journal.
  - **Not fought** (report mode, an unknown or stronger guard, no adventure left, a character not ready, an unknown/ambiguous choice): the step goes on to the next tower and sends `SMM_DAILY_ALERT crimbo.tower: guard tower standing, not fought: <title> at X,Y: <reason>`, which the runner's log check reads; the tower is left for Sacha.
  - **Soft failure.** A lost fight is alerted, Beaten Up is cured with Tongue of the Walrus where owned MP allows, and the day goes on; the step fights no more towers that day and alerts the rest. Only a fight or choice left open (including a choice its way out did not close) marks the task failed, since nothing may start on top of it. The step never runs overdrunk.
  - `smmdaily decisions` prints, for each tower standing on today's cached map, what the step would do and why, with no request.
- **Tower drops for inventory** (`crimbo.towerbuy`, D5, #515, #705; `smm.daily.crimboTowerBuy`, default `report`). One demonhorn cap, one double-ended trumpet, and one d3-99, held, not cased. It runs in the close phase between `close.store` and `close.spend`, after garbo, since it draws on the same shared allowance (and requires `smmSpendStarted()`). For each item: nothing when one is held anywhere (inventory, closet, Display Case, storage, worn or in the shop), including one Sacha bought by hand or a fight dropped; nothing when `smm.crimbo.towerDropsBought` says it was bought once already; otherwise a fresh mall search and Pricegun's average, and it buys one through `smmSpendGuardedBuy` at up to the lower of the unit ceiling (`smm.daily.crimboTowerCapCeiling` 16,000,000, `crimboTowerTrumpetCeiling` 9,000,000, `crimboTowerD399Ceiling` 0) and the verified average + 10%, only while the day's shared allowance covers that limit and no buy fence is up. Report mode logs the price it would pay and buys nothing. A buy is in KoLmafia's session log like any purchase (booked by the spending ledger as the script's own spend), in the journal, and in `smm.crimbo.towerDropsBought` (`item:Meat:yyyyMMdd`). KoLmafia r29564 knows all three guards and drops; an older KoLmafia skips any unknown item.
- **Kept, never sold, and inventory-only floors** (#703, #705, #707, #824). The tower drops (`12529`, `12534`, `12535`), `infernal shaker` (`12522`), and `encoded tattoo` (`12520`) default to `"all"` in `kSmmMuseumPauseDefaults` and (except `encoded tattoo`) are on the held-keep list (`smmSpendHeldKeepFrom`), so neither `crimbo.store`, `crimbo.close`, nor the portfolio deposits or sells them. `demon cuticle` (`12532`, from once-ever Abuela Crimbo) is unpaused (#824) so it deposits into the Display Case once obtained by hand. Dynamic inventory-only floors (`smmMuseumMinInventoryFloor` + `smmMuseumDepositKeep`, enforced across `smmMuseumDepositAmount`, `smmMuseumStock`, `dc.ash`, `smmMuseumTransfer.ash`, and `smmSpend.ash`) keep 1 `Hellish tattoo` (`12426`) and 1 unhatched D3 sinner while `crimboCloseBuy != off`, 1 `gift-wrapping scissors` (`12533`) until Crimbo ends, and an additive keep (`smmMuseumKeep + pickaxeHeld`) for `Crimbonium pickaxe` (`12415`).
- **Gem-to-pickaxe crafting** (`ROW1794-1798`, Crimbo v6 PR 4a/4b, #707, #708):
  - **Settings:** `smm.daily.crimboGemPickaxe` (`off` | `report` (default, rule 5.4) | `act`; crafting requires `crimboPickaxeResale = act`), `smm.daily.crimboGemPickaxeMaxPerDay` (default `5`; effective cap is `min(1, maxPerDay, floor(weekDailyVolume / 4))` across all colors and both store passes), `smm.daily.crimboGemPickaxeMaxStock` (default `10`, total unsold `shop + held`). `ROW1793` (`shard of Helletite` → `Hell diamond`) is never requested.
  - **Exchange limits (#750).** The unconditional ceiling is one gem exchange per player and game day, including a manual one. The conditional plan can show up to one per color, but reserves nothing beyond the one executable choice. It ranks forgone value against competing recipes and raw gems. The ceiling stays in place until separate limits are demonstrated and approved. A missing or incomplete session, uncertain exchange history, stale quote, disabled mall search, changed stock, mismatched row or insufficient margin prevents a request. The session log must include the player's day marker. The persistent `smm.crimbo.gemPickaxeUsed` count survives ascension. Exclusive account ownership is still required because purchases outside this KoLmafia session may be invisible. A sale with no corresponding change in the lots has unknown margin.
  - **Verification & joint execution:** when `crimboGemPickaxe != off`, one `SmmDCStoreSnapshot` is built per store pass (`crimbo.store.lab` and `crimbo.shop.close`→`crimbo.store`). Live `shop.php?whichshop=crimbo26` HTML is saved redacted to `smm-crimbo26-shop-<date>-<id>.txt` and all 5 rows (`ROW1794-1798`) are verified via `smmPXGemRowOkFrom` before allocation. In `act` mode, store execution runs `smmDCShopMuseumRows` → `smmDCPGemPickaxeRun` → `smmDCShopResaleRows` → `smmDCPListManagedPickaxes` → `smmDCStoreAs`. In `report` mode, `smmDCPGemPickaxeRun` logs ratios and the hypothetical plan using read-only `smmDCMakeWantPreview` (0 buys, 0 make-target writes) and leaves existing `smmDCShopRows` untouched. In `off` mode, zero gem-pickaxe requests are made.
  - **Crash-safe pending quarantine & operator recovery (`smm.crimbo.gemPickaxePending`):** before each direct `buyitem` request, a 12-field pre-tx record is written to `smm.crimbo.gemPickaxePending`. After the request, `refresh inventory` must return `true` before judging deltas. If refresh fails or an unexpected delta occurs, the pending marker remains set, `SMM_DAILY_ALERT crimbo.gemPickaxe:` is emitted (non-error run alert in `KolDailyRecovery.ps1`), and BOTH `Crimbonium pickaxe` and the pending gem are quarantined across `smmMuseumMinInventoryFloor`, `smmSpendBuyBlock` (portfolio/guarded buys), `smmDiet.ash` (`crimboDietGems`), `smmDCSpareGemsAboveReserve` (vapor, Gluttony, shop, store), `smmDCCTopUpItem`, `smmDCCListable`, and `smmDCPLadder` (while `close.spend` still reconciles independently listed `"l"` shop sales via `smmPXReconcileListedOnly`). **Operator recovery checklist:** (1) inspect the session log and current pickaxe inventory/shop counts against the pending record (`smmPXGemPendingReconcileFrom` — do not rely on `beforeGem` alone after rollover, because later mining/actions change gem counts); (2) if the pickaxe arrived, record it into `smm.crimbo.pickaxeLots`, `smm.crimbo.pickaxeHeld`, `smm.crimbo.pickaxeUnlisted`, and reconcile both same-day counters `_smm.crimbo.gemPickaxeMade` and `smm.crimbo.gemPickaxeUsed` (player ID, game date and made record, separated by colons). Match the pending exchange against existing lots, counts by color and the session receipt first. Record each confirmed exchange once. After rollover, preserve the current day’s counts. Keep quarantine if the records disagree; (3) clear the quarantine with `ash set_property("smm.crimbo.gemPickaxePending", "")`.
  - **Crimbo Island watch & Abuela guard** (#703): `crimbo.notice` fetches `place.php?whichplace=crimbo26` once a day independently of the closing notice, saves redacted HTML on any new `action=crimbo26_*` outside known pre-hatching actions, persists the monotonic union in `smm.crimbo.islandActions`, and emits `SMM_DAILY_ALERT crimbo.notice:` (non-error run alert). `smmDCTRequestAllowed` and `tests/smmdaily-tests.sh` block `crimbo26_abuela` alongside `crimbo26_chrysalis`.
  - **Non-integration notes (v6):** `elves.json` / `sober.json` (external community data not needed for our labyrinth solver), `Helletype Terminal` (manual, report only), `ROW1793` (shards of Helletite are untradeable Museum items), and tower duplication are intentionally not automated.
- `tools/crimbo26_extract.py`: reads session logs and prints the labyrinth turns, or with `--summary` the fights and room-item rate per place word, gems by monster letter and the pickaxes (the extractor behind the 16 Dec tables).
- `crimbo.grimoires`: reads a spare Grimoire of Wrath, only after a yes from `ask.crimbo` today, for Wrath Enthusiast (an instakill that gives Everything Looks Red). The other six sin skills (Greed: +5% item drop; Sloth: 5 free rests; Gluttony; Pride; Lust; Envy) are in KoLmafia, but their books' names are guessed as "Grimoire of <Sin>" and skipped until KoLmafia knows them.
- Nothing visits Abuela's chrysalis: shards of Helletite are untradeable Museum items and merge into it there, every shard held at once. Decision D6 (digging) is deferred, so no script requests it: the suite fails if a script line outside a comment names `crimbo26_chrysalis`, and `crimbo.tammy` refuses any URL containing "chrysalis" (plan v5 3.4, #525).
- `crimbo.tammy` (phase 2, after `crimbo.shop.early`; `scripts/smmDailyCrimboTammy.ash`, plan v5 3.4, #525): one visit a day to Tammy, `place.php?whichplace=crimbo26&action=crimbo26_tammy`, and nothing else. A visit is free. This account visited her on Dec 16, when the labyrinth would not open until it had, and on Dec 17; neither session log shows an item, Meat, effect or turn after it. The wiki's Tammy (2026) page has only dialogue. So rule 5.4's report-only night does not apply and the task is on in the plan profile. The visit counts the shards of Helletite held before and after. It stops every later visit, records `smm.crimbo.tammyStop` (date and reason), writes an `ALERT` journal line and fails the task if any of these happens: a shard is lost, the page shows the chrysalis text ("calls out to your shards", "they merge with it"), a fight opens, or a choice opens (a choice is left only by a safe exit). Clear `smm.crimbo.tammyStop` by hand once you understand what happened. The day's outcome and up to 240 characters of what she said go into `_smm.daily.crimboTammy` and the journal, for plan Q6 (do her days count calendar days or visits?); `smmdaily decisions` prints both without a request. The task stops once `smm.crimbo.storeClosed` records the event's end. Advent doors stay by hand.
- **Tiny plastics are held** (plan v5 3.4, #525: last year's rose from 1.5M at the close to 5M by June). `crimbo.store` never lists them, since none is in its item list. The Display Case portfolio's surplus listing in `smmSpend` (the only other sale path for Museum items) skips every item named "tiny plastic ..." numbered 12458 or above (`smmSpendCrimboTinyPlasticFrom`): Crimbo 2026's tiny plastic Demon Torturer and Damned Soul, and the advent doors' plastics still to come, whatever their names. The portfolio may still buy them for the case. Class figurines, last year's skeleton set and older plastics, all numbered below 12458, are not affected.

The item names are looked up at run time, since the tests' KoLmafia predates the event. Not run in the game yet.

**Garbo runs unguarded.** Since 2026-11-30 (Sacha: garbo always does its job) the `garbo`, `garbo.final` and `diet.finish` tasks run plain `garbo`: nothing is held for the Museum, and garbo buys at its own limits, outside the price cap and the shared allowance. Its buys are still booked from the purchase log. The guarded worker that used to be an option (`smm.daily.garboGuarded`: Museum holds, direct-buy and allowance holds, the paid-farming hold, the route and crafting holds) was retired in [#545](https://github.com/sachamm/KoL/issues/545); an old value of that setting does nothing. What protects Museum items from garbo is the fence and the Display Case. The fence is on (`smm.daily.garboFence`, default true; D1a). While garbo runs, `smm.daily.fenceItems` (inflammable leaf and drum machine) sit in the closet, and so does the Cincho de Mayo while Fiesta Exits remain, so garbo cannot spend its rests and Cinch. `false` leaves garbo every item. See **garbo** below. `smm.daily.garboNoDiet` (default true; D2) adds `nodiet` to garbo in `garbo`, `garbo.final` and the `diet.finish` spend-down, so diet.ash alone eats and drinks. Special Seasoning is fenced only when `garboNoDiet` is off, since the game uses one with each food garbo eats (#436); with `nodiet`, diet.ash closets it itself before a food it did not plan seasoning for.

**Halloween.** KoL's Halloween is every Porktober 8 (every 96 days: 2026-09-11, 2026-12-16, next about 2027-03-22) and real October 31; `isHalloween()` in smmUtils reads KoLmafia's holiday list. Visiting a house costs no adventure, a new block of 12 houses costs 5, and trick-or-treating works overdrunk. garbo skips trick-or-treating on Halloween (its candy-map tasks are for other days), and a block is worth more than five Barf turns: garbo and freecandy value one at 3 x the outfit's candy x 1.6 (the Trick-or-Treating Tot) + a fifth of a huge bowl of candy + 0.8 Prunets. On 2026-12-16 that was about 47,700 Meat in the Ceramic Suit (porcelain candy dish ~5,000, bowl ~100,000, Prunets ~4,650), 9,500 an adventure, against a turn value of 4,500; the Dec 14 candy-map block gave 6 dishes, 4 Swizzlers, a bowl and a Prunets. The candy is sold over the ~96 days to the next Halloween, so the market's daily volume does not cap the blocks worth doing (about 500 dishes and 20 bowls is ~6 dishes and well under one bowl a day). So on Halloween, when a block beats `valueOfAdventure`, every adventure garbo does not need for its own work goes to blocks (`scripts/smmDailyHalloween.ash`):

- `garbo` keeps `smm.daily.halloweenGarboTurns` (75) adventures plus `garboLeaveTurns` and leaves the rest (up to `halloweenBlocks` blocks), so its Barf turns become blocks while its free fights, copy-target fights, Lucky embezzlers and daily items still run. On 2026-12-15 garbo spent 496 turns, 424 of them at Barf Mountain and ~72 elsewhere (Garbage Barges, Noob Cave, Gingerbread City and other copy and wanderer turns), hence 75. `halloween` then runs `freecandy <blocks>` (installed from loathers/freecandydotexe; `freecandy_treatOutfit` in `data/smm-prefs.txt` names the outfit, else the owned outfit whose candy is worth most), treats the last block freecandy bought (it counts a block when it buys it and stops there) and leaves the block page.
- the diet (`diet`, `diet.pregarbo`, `diet.turngen`, `diet.finish` and its nightcap) runs diet.ash with `value=` and `sinkvalue=` set to a block's value per adventure (about 9,500), so it buys the consumables worth that and plans the nightcap's overdrunk adventures at it.
- `garbo.final` and `diet.finish` spend down to the diet's stop point on blocks instead of garbo (to the stop point or up to 4 under it).
- `halloween.leftover`, after the fixed overdrunk fights (fax, Time-Spinner, locket, Daycare: they serve the Museum and the locket) and before `goodnight.adv.excess`, spends every adventure left on blocks: an adventure rolled over is worth a 4,500 turn tomorrow, a block adventure about 9,500 today.

Both check first that a block, valued with today's prices (`smmItemValue`), is worth more than five times `valueOfAdventure`. freecandy also runs its own side tasks between blocks (Sweat Out Some Booze, Numberology, the magical sausage, Pantsgiving fullness, wanderers), which the later diet steps then see as used. First pass, not yet run in the game: the diet does not yet plan a bigger nightcap for the leftover pass, the overdrunk excess sink still values trick-or-treating at the turn value (`smm.TrickOrTreatTurnValue`), and the candy goes into stock for the Museum steps and the store like any other drop.

The nightcap tasks wait for garbo to have finished today, so with `smm.daily.task.garbo = dry` you can still run garbo by hand and then `smmdaily run` again for the rest. `goodnight.adv` and `goodnight` wait for the nightcap drink.

The existing `smm.dailyGrind.<name>` switches, the paid-turn budget and the turn-value test in [daily-spending.md](daily-spending.md) still apply to the grinds, because the tasks call the same code.

## Completionism

The `completion` phase serves the second goal in [aftercore-goals.md](aftercore-goals.md). What it works from is in [iotm-completion-audit.md](iotm-completion-audit.md). It runs after the Museum grinds and before garbo.

- **`completion.read`** changes nothing. Each row it prints names what is left and what the phase does about it next. Gingerbread City's two upgrades are done (Sacha confirmed it on 2026-11-28; `data/smm-prefs.txt` states them, since KoLmafia only records what it watches), so its row reads as complete. It only lists permanent progress: nothing that resets on ascension (familiar weight included), no quest items and nothing that disappears at the end of the day.
- **`completion.seamaps`** buys sea maps using physical sand dollars, Marinara Trench first, then Dive Bar, Madness Reef, Anemone Mine and Skate Park. The maps persist through ascension. It requires Big Brother access and skips maps without a native price. Each purchase must set the permanent unlock flag and spend the exact quoted currency; native `buy()` alone tests physical inventory gain and is insufficient for virtual maps. A payment mismatch stops for inspection. The 156 completion checks cover selection, virtual unlocks, exact payment and logged-out refusal. A completed purchase remains live acceptance; no map was bought during these checks.
- **Three tasks spend turns**, in this order, inside one daily cap (`smm.daily.completionTurns`, 100). All three wear the locket and the Heartstone, so any fight of the phase can add a locket monster and a Heartstone letter.
  - **`completion.leprecondo`** adventures in the zone of a furniture piece KoLmafia does not list in `leprecondoDiscovered`. The first piece of a day takes 6 encounters in its zone and the game keeps that progress from day to day, so it spends up to 6 turns and stops for the day when a piece is found (the next would take 36). The piece with the most turns already behind it goes first. A piece not found after 18 turns is left for a look by hand (`smm.completion.leprecondoTried.<number>` holds the count; set it to 0 to try again).
  - **`completion.heartstone`** adventures where one turn is most likely to meet a monster whose middle letter continues a locked word (BOOM, GONE, STUN, LUCK, BUDS, BUFF). The consult script casts Steal Monster's Heart (once a fight, no MP) only in this phase's fights and only on such a monster, so no letter is ever wasted. Letters that begin no locked word (taken by hand) stop it. If a wanted monster is met twice in a day and the letters do not move, it stops and says so.
    - **Spelled is not unlocked** (#649). `smm.completion.heartstoneSpelled` lists the words completed in KoLmafia's `heartstoneLetters`, so that none is spelled twice. It does not prove the skill. KoLmafia sets the unlock settings for BOOM, GONE and STUN from any fight with the Heartstone worn, but those for LUCK, BUDS (`heartstonePalsUnlocked`) and BUFF only when `skillz.php` lists the skill, which it does only while the Heartstone is worn. A spelled word without its setting is reported as "spelled but not confirmed" and no letter is spent on it. `completion.read` then wears the Heartstone for one look at `skillz.php` (no turn) and prints a `Heartstone skill page` row: the words listed become both the spelled record and KoLmafia's settings, and a word not listed is locked again. Once both agree the page is not read. A missing word gets its own row with its letters. The route casts LUCK and BUDS only when KoLmafia's settings say so.
  - **`completion.locket`** gets the turns that are left. Before each turn it reads the locket again, scores every zone it may enter by the chance that one adventure meets a missing monster, and adventures once in the best one. It stops once the phase has added `smm.daily.completionLocketDaily` (2) new locket monsters that day: Sacha asked on 2026-12-09 for one or two a day, not many resources at once. Since 2026-12-24 (#166) it also enters the checked zones below, picks its monster with the Peridot of Peril and leaves a choice nothing answers.
    - **Checked zones** (`kSmmCCheckedZones` in `scripts/smmSweepZones.ash`) are entered although they hold noncombats or their group is on `smm.daily.completionSkipZones`. To keep one out, name the zone itself on that setting. Only this sweep enters them, and only without Lucky! active. `completion.read` prints each one that still has a missing monster, and why it is closed.

      | Zone | Missing on Dec 23 | Noncombats and answers |
      | --- | --- | --- |
      | A Maze of Sewer Tunnels (Hobopolis) | 2 of 3 | 197, 198 and 199, option 2: fight a sewer gator, a giant zombie goldfish or a C. H. U. M. Never the tunnel, a grate or a valve. Adventuring there is normal member play (Sacha, 2026-12-10). |
      | The F'c'le | 1 of 7 | 191 Chatterboxing, option 1 (Moxie substats, no trinket used). Needs the pirate fledges. |
      | Tower: The Home of The Future, The Primordial Stew, Globe Theatre Main Stage, Historically-Accurate Hamlet | 13 | All combat in KoLmafia's data. Open only while the Time-Twitching Tower is, which the sweep checks on the main map. |
      | Tower: Spring Bros. Solenoids, Boltsmann Bearings | 6 | The machine and the button can always be left alone. |
      | Ye Olde Medievale Villagee | 5 of 6 | All combat. 844, option 3: back to the map, if the portal to the parents comes up. Opened by a grimstone mask, below. |

    - **Left out:** The Purple Light District and the other hobo zones (behind the sewers and Town Square), the Slime Tube (its slimes hit for a share of maximum HP), FantasyRealm and PirateRealm (their own grinds use the day's visit), and everything that needs paid access. On Dec 23 that was the LT&T telegraph office (18 missing, day pass about 424,000 Meat), That 70s Volcano (4, ticket about 185,000) and the Meatsmith's Brainspace (5, jar about 80,000).
    - **Grimstone mask** (Sacha, 2026-12-24: "yes" to the sweep using one by itself; `smm.daily.completionGrimstoneMask = false` turns it off). When no open zone is worth a turn and Ye Olde Medievale Villagee still has missing monsters, the sweep uses one mask it already holds (inventory, closet or Hagnk's; it never buys one) and picks Rumpelstiltskin. The zone then stays open for 30 turns, over as many days as they take, and needs no second mask.
      - **Worth it first.** The day's room must cover the mask: the new monsters still allowed today, the turns and the completion Meat left, less the mask's mall price, which is charged to the completion budget. With five missing and a fresh day that is about two monsters in three turns.
      - **Never over another tale.** A new mask replaces the tale in progress and destroys its crafting materials, so none is used while KoLmafia's `grimstoneMaskPath` has turns left, while straw, leather, clay or what is made of them is held, or while the map of the Distant Woods shows a tale KoLmafia missed.
      - **The page.** Only choice 829 with KoLmafia's numbering (4 the gnome, 6 none) is answered. Anything else is left with the mask kept, or the run stops if no way out is sure. The page seen is kept in `smm.completion.maskPage`, and no mask is used until that is cleared.
      - **Museum reserve.** This is the one use exempt from the Museum's hold on owned copies ([collection-objective.md](collection-objective.md)). None of the 101 masks held was spare: tenth place in the Museum had 371 and first place 1,169 on 2026-12-24, so the usual guard would have blocked every use. The batch thread for #166 decided on the exemption from Sacha's yes; Sacha has not ruled on the reserve itself. It covers this sweep only, ends once the Villagee's monsters are in the locket, stops for good after 2 masks (`smm.completion.masksUsed`; one is enough for five monsters), and leaves the normal operating copies (`smmMuseumKeep`). The sweep never looks up the mask's Museum ranking, because a stored ranking would let `smmSpend` buy masks.
      - **Not known until it runs.** KoLmafia shows a portal every six turns. If it bars the way instead of a fight, the sweep says so and leaves the zone for the day.
    - **Peridot of Peril.** Worn, it offers a zone's monsters to pick from once a day in each zone. The sweep wears it, picks the missing monster that is hardest to meet there, and counts that turn as one new monster, so a zone with a single missing monster is worth its turn. It is worn only on a turn with a pick, never for a banished monster, and not in the F'c'le while the Heartstone still has a word to spell (the locket, the Heartstone and the pirate fledges fill the three slots). If the monster is not offered, "I choose peace" leaves without a turn and `smm.completion.notOffered` remembers it, so that zone no longer counts for it.
    - **A clan dungeon zone KoL refuses.** KoLmafia calls every zone in the Clan Basement, Hobopolis and Dreadsylvania open without checking, so only KoL's refusal shows that one is closed. On 2026-12-24 the sweep got no turn in A Maze of Sewer Tunnels and said nothing about it; the wet bar search had met the same in The Purple Light District on nine days since Dec 11. Now it reads the clan's basement and Hobopolis pages and its raid log (no turn, nothing changed), says why it was not let in, and leaves the zone alone in the sweep, in the wet bar search and in the rule for the fax. `smm.completion.closedZones` holds the zone, the date and the reason; clear it to try again sooner. The reasons are tested offline only.
      - **The raid is over.** Once Hodgman is defeated, KoL lets nobody into any Hobopolis zone until the clan starts a new raid. That is the likely cause on 2026-12-25: the pages showed the sewers' map and no way deeper, 183 adventures were left, and the clan's chat had said on December 14 that the instance was complete, with no raid event since. The map looks the same either way, so only the raid log (`clan_raidlogs.php`) can say. A zone closed for this reason stays closed while the log says so and is free on the first day it no longer does; the log is read once a day, only while such a zone is waiting. The log's wording comes from an old raid log parser and the raid's chat messages, not from a saved page.
      - **Other reasons** last 7 days: the clan does not let the character in, the sewers are already crossed, or (for The Purple Light District) not crossed yet. With fewer than 10 adventures left KoL refuses the sewers, so that lasts for the day only.
      - **No known cause.** The line names the pictures and whether the raid log was read, and the three pages are saved in `data/smm-completion-refused-<zone id>.txt`, on this computer only, because they hold other players' names. KoL's own words of refusal are not in it: KoLmafia shows them in its window and gives them to no script.
    - **A choice without an answer.** While this sweep adventures, `choiceAdventureScript` is `smmSweepChoice.ash`. For a choice KoLmafia has no usable answer for, it takes the option that leaves, else the only option, else the last one that names no cost. The run stops only when every option names a cost. Either way the zone goes on `smm.completion.choiceZones` and is skipped from then on: check the choice, set `choiceAdventure<number>`, then take the zone off that list. The script set before is put back after the sweep, or by the next run after a crash.
- **`completion.fax`** (2026-12-09) is the last resort (Sacha, 2026-12-24). It runs before garbo and the sweep may run after it, so the rule is about the target, not the order. A monster counts as reached when the sweep would pay for a turn in one of its open zones (alone or with the Peridot of Peril) or may open the zone with a grimstone mask, when the Leprecondo search goes to its zone, or when `crimbo.freekills` sweeps its letter. Of the rest that a faxbot offers (`can_faxbot`), it takes the hardest: first those whose zones are gone or that have none, then those in closed zones, last those in zones that are open or cheap to open, and the lowest id within each. With no such monster it asks nothing and leaves the fax alone. A wanted photocopy already in hand needs no question or switch.
  - **The switch happens on approval** (#804). Before proposing a monster on an active Crimbo day, both fax tasks load the same daily map as `ask.crimbo` when the free-kill sweep is enabled. That keeps monsters available for free out of the fax choices even on the first run. In phase 0, `ask.fax` asks permission for the selected monster. No or a minute of silence leaves the fax alone. Yes immediately starts chat verification, posts the question to the clan and waits the full minute plus the last poll. Clear agreement or silence after a verified question allows the switch. A different clan reply, private message or unreadable clan line prompts once after the wait. Check chat and answer **Cancel the fax switch?** Choose **No** to switch or **Yes** to cancel. KoLmafia controls the initial button focus and treats closing the dialog as No. After 60 seconds unanswered the script cancels. Failed chat checks or a missing echo always stop the switch.
  - **Delivery and retries.** If cleared, the script puts back any replaceable photocopy, requests the chosen monster from the faxbot and confirms delivery in clan chat before the next task. `_smm.completion.faxAllowed` records the initial decision (monster, `no` or `none` for no target). A saved decision never starts another clan conversation, even if the photocopy disappears. With no decision yet, running `smmdaily run completion.fax` alone in the GUI uses the same approval and switch sequence. Headless runs never prompt.
  - **The fight stays in phase 5**, just before `garbo` (#166). `completion.fax` checks the held copy against the current locket and exclusions, then fights a wanted monster wearing the locket. This costs one paid completion turn, counted like a locket sweep turn (`_smm.completion.turnsUsed`, `_smm.completion.locketTurns`, the completion Meat budget and the in-flight marker), and a new locket monster counts toward `smm.daily.completionLocketDaily`. It waits (not ready, not done) when no completion turn is left after the adventures kept for garbo, when the completion budget left is below one turn, or when HP is under a third or Beaten Up. It moved because garbo faxes in its own copy target every day (its `Discard Fax` and `Faxbot copytarget` steps send back any photocopy held, then fetch a Witchess piece from a faxbot): in phase 6, after garbo, the fax was already used. The session logs show garbo taking it on 11 of the 12 game days from Dec 12 to Dec 23, 2026; on Dec 16 a separate `burnFax` fight used it before phase 6. (On Dec 19 a run that stopped before garbo did reach `completion.fax` with the fax free, but the dialog's answer was no.) Fought before garbo, `_photocopyUsed` is set and garbo leaves the fax alone, so garbo loses its fax copy-target fight when the locket fight succeeds. If the fight is blocked, garbo may return the unfought copy. `goodnight.adv.fax` fights only when neither has used the fax. The daily outcome goes in `_smm.completion.fax`. Set `smm.daily.completionLocketFax = false` to turn it off. Tested offline only.
  - **How the fax tasks read clan chat** (#166). The first live run (2026-12-24) stopped at "clan chat could not be read" before asking anything. The step used `visit_url("newchatmessages.php…")`, and KoLmafia never sends a chat page asked for that way: it returns an empty text (`GenericRequest.shouldIgnore`, r29557). So it could not have worked on any day, whether or not chat was open (it was).
    - **The way in.** KoLmafia's own chat calls the script named in `chatbotScript` for every clan message, private message and event. During the wait that is `smmFaxChat.ash`, which notes only the kind of each message (`_smm.completion.chatHeard`: `echo`, `ok`, `hold`, `private`, `unreadable`, `event`, `other`), never the words or the sender. The script set before is put back after the wait, or by the next run after a crash.
    - **Before asking.** Three things must hold, or nothing is said and the fax stays: KoLmafia's chat is open (the `chat` command opens it, and does nothing when it is open); a test event, shown only in KoLmafia's own chat window, reaches the script; and KoL's list of who is in clan chat (`who_clan()`) names this character. With `useContactsFrame` on, KoLmafia shows that list in its contacts window.
    - **After asking.** The question must show up within 5 seconds. Every 5 seconds it runs `chat` again, so if the window is closed during the minute it comes back and carries on from the last message it had. At the end it waits 12 seconds more for the last poll (KoLmafia polls at most 10 seconds apart) and checks the list once more.
    - **Chat is left as it was.** If KoL did not list the character before and does after `chat`, the step opened it and closes it at the end. KoLmafia does not tell scripts whether its chat window is open, so when chat was open only in a browser, when nobody was in clan chat before, or when the window was closed during the minute, KoLmafia's window stays open.
    - **When it fails.** `SMM_FAX_CHAT stage=<before asking|after asking> listed=<n> me=<true|false> heard=<kinds> outcome=<ok or why not>` is in the session log and the daily journal. KoLmafia gives scripts no raw reply, so these counts and kinds are all there is; the messages themselves are in KoLmafia's own `chats\` folder. At "after asking", `listed=0` also means the last check was not reached, for example because the question never appeared.
  - Each stops at its cap, when the adventures kept for garbo and the end of the day would be touched, at low HP or Beaten Up, or when no zone qualifies.
- **Rose monsters** (#596). The five monsters of the Black Rose Garden's maze (`kSmmRoseFoes`) are fought for free by `garden.open`, with the locket on, until the locket holds them. So `completion.fax` and `ask.fax` do not choose them while the IoTM route is on and the black garden rose is owned. The garden fights leave alone what the exclusion and the refusal list below name. They cost no turn and do not count toward `smm.daily.completionLocketDaily`.
- **Monsters left alone** (#648, workshed plan follow-up 10, [workshed.md](slot-plans/workshed.md) sections 3.4, 6.3 and 7). The fax takes the hardest monster first, and the seven Hell's Bell Choir demons (KoLmafia monsters 2547 to 2553) have no zone, so they count as hardest and `ask.fax` could offer the vibrating demon on any morning. The locket block (`smmdaily choir block`) fights all seven, so that fax is not needed.
  - **The exclusion.** `smm.daily.completionLocketExclude` lists monsters the locket sweep, `completion.fax` and `ask.fax` leave alone. Its default is the seven demons, and Sacha has opened the Choir (#615), so leave it: it stays until each demon is in the locket, on the refusal list or given its wish or fax by Sacha. Do not set it to `none` for the demons. The overdressed, abdominous, boozehound and knife-faced demons need the preparation of sections 3.4 and 6.3, which `completion.fax` does not do: it puts on only the locket and checks only for a third of maximum HP. The exclusion is applied in `smmCFaxCandidates`, which `ask.fax` also uses through `smmCFaxTarget`. A photocopy already held of a monster it leaves alone (excluded or refused) may be one Sacha fetched by hand, so `completion.fax` neither fights it nor puts it back for another fax that day, and `ask.fax` asks nothing. `completion.read` and the sweep choose zones without the monsters left alone. The sweep could not reach a demon anyway, because no zone in KoLmafia's data holds one, so it never counts a demon as reachable in a zone.
  - **The refusal list.** `smm.completion.locketRefused` is a lasting list of monsters the locket has refused, such as `2548=refused|2549=presumed`. `refused` means a fight with the locket on said "too painful". `presumed` means untested, presumed refused because the demons tested before it were refused. Any other state reads as presumed. A confirmed refusal is left out of the missing monsters for good. A presumed one stays missing, but the fax, `ask.fax`, the sweep and the workshed plan's rule 0 (`smmLRChoirWanted`) skip it. The locket report of `completion.read` lists it on a `presumed.refused` line of its own, with what a test needs: one Choir morning, about 13,800 Meat of turns, about 32,000 for the visit, and Sacha's yes. A tested refusal replaces the mark. The Choir worker of #646 writes the list with `smmLRRecord` and `smmLRFormat` in `scripts/smmLocketRefusals.ash`. The reader uses `get_locket_monsters()`. Reading `locketMonstersKnown` waits until KoLmafia is updated to r29559 or later.
- **Zones they will not enter:** zones that also hold noncombat adventures (except the locket sweep's checked zones above; `smm.daily.completionNoncombatZones = true` allows all of them), underwater zones without Fishy, and the groups in `smm.daily.completionSkipZones` (daily-limited zones that belong to other tasks, clan dungeons, the filthworm orchard, event zones, and the Nemesis quest zones on the Volcano and in the Nemesis cave: on 2026-12-01 the Nemesis' Lair sent KoLmafia to a page it cannot adventure on and stopped the day). Zones KoLmafia would open by using up an item (Spaaace, the Suburbs of Dis, Wormwood, the Astral trips, the Rabbit Hole, Mt. Molehill, the Deep Machine Tunnels) are entered only while their effect is already running. A zone that refuses to start is left alone for the rest of the day, a clan dungeon zone for a week. For the Leprecondo this leaves the frat house pieces and Megalo-City within reach; the chess set waits for a day with Fishy, and the Marinara Trench, wartime and clan pieces stay out.
- **Cost and turn accounting.** Each paid turn is one not given to garbo, so the default 100-turn cap (`smm.daily.completionTurns = 100`) forgoes about 450,000 Meat at the 4,500 turn value (459,200 Meat at the six-day measured Barf cash value of 4,592 Meat/turn) and reduces the half-net daily spending allowance by about 225,000 Meat. Completionism buys nothing. Paid turns are counted in `_smm.completion.turnsUsed` (separate from the Museum grind cap) with per-task counters `_smm.completion.leprecondoTurns`, `_smm.completion.heartstoneTurns`, and `_smm.completion.locketTurns`; zero-turn free fights are counted separately in `_smm.completion.freeFights` and excluded from the paid cap. Each sweep records an in-flight baseline (`_smm.completion.activeAttempt`), persists new locket monsters to `_smm.completion.newMonsters` immediately, and reconciles uncharged turns in `finally` and on next-run interrupted-task recovery (`smmCOnInterrupted`), so an aborted or crashed attempt and retry neither under-reports charged turns nor double-charges turns already booked. Each sweep and `close.report` emit structured `SMM_COMPLETION_TASK` / `SMM_COMPLETION_SUMMARY` lines with per-task turns, free fights excluded, forgone garbo Meat, and spending-cap impact. Run `node tools/measure-completion-cost.cjs <session-log-or-journal...>` offline to measure actual completionism turns against session Barf Mountain Meat/turn. The Heartstone's 24 letters and the reachable furniture are finite; once they are done the locket has all the turns again. **Live gate:** the 100-turn cap is unchanged and a full 100-turn day's cost to garbo is still unmeasured. Sacha had the sweep widened on 2026-12-24 (#166) without waiting for it: two new monsters a day, the value test and the Meat budget keep the sweep to a few turns.
- They put the locket and the Heartstone on accessory slots, then put back what was there.
- **The toy Cupid bow rides along** (`smm.daily.completionCupidBow`, on). Five fights with the bow on one familiar give that familiar's own equipment, once a day for each familiar. The phase takes out an owned familiar whose equipment is owned nowhere (inventory, closet, storage, Display Case or on a familiar), finishes one already under way first, and puts the first familiar and its equipment back at the end. `completion.read` lists the familiars still lacking theirs. With nothing lacking, or without the bow, the familiar is left alone.

Its pure helpers, interrupted-attempt turn reconciliation, and opportunity-cost reporting are tested offline (`tests/ash/smmCompletionTest.ash` and `tests/completion-turn-cost-tests.cjs`). The checklist has run against the game (2026-11-28), and the December 2 journal observed 19 completion turns across the phase (including an interrupted locket attempt and retry); measuring the full 100-turn cap's live cost to garbo remains a live gate. The checked zones, the Peridot of Peril pick, the choice hook and the fax order are tested offline only.

## Correspondent

Issue #578, from the [correspondence slot plan](slot-plans/correspondence.md) (sections 4, 5 and 10). One correspondent is active at a time and sends one delivery a day. Code: `scripts/smmDailyEudora.ash`.

**To switch it on.** Leave `smm.daily.eudora` at `report` for one run. Compare the line `correspondent: active: ...; on the options page: ...` with "Choose your Active Correspondent" on the game's Options page. If they agree, `set smm.daily.eudora = act`. Until then nothing on the account changes.

**What `eudora` does**, first in phase 1, once a day:

1. It reads the owned list and the setting from `account.php?tab=correspondence`. The page must hold one list called `whichpenpal` with options 1 to 6, exactly one of them current, and agree with KoLmafia's `eudora()`. Otherwise nothing is switched and the page is kept for reading.
2. It records the day's delivery from the correspondent's message of that day (below). Without a message it can read, it uses the change in item counts since the last run of an earlier day. More copies than one delivery a day is then recorded as unknown, because something else added them.
3. With New-You active it reads the day's quest from KoLmafia's quest log preferences.
4. It confirms the last switch, then picks the default by section 5: New-You, then Pen Pal, Candles, GameInform, the Apron. Xi comes first for up to 25 recorded deliveries while a printer recipe is missing; its printer and recipe steps stay by hand.
5. In `act` it switches, and KoLmafia reads the setting back from the game. In `report` it prints the switch it would make.

**`eudora.late`** runs after the completion phase, also on a day that moves that phase behind the labyrinth. It makes a switch away from New-You that waited for an open quest, and tries once more what `eudora` could not do. A second failure prints `SMM_DAILY_ALERT eudora`. No failure here stops the run or leaves the day incomplete.

**The override** (`smm.daily.eudoraOverride`, act only) buys one delivery: a run sets the correspondent, the rollover brings its delivery, and the next day's run clears the setting and goes back to the default. It clears even if the delivery was not seen, so it can never stay on by accident. If a run saw the override but never made the switch, the next day's run reports it as missed and clears it. A switch typed by hand after the night's run also lasts one delivery. Use one or the other.

**Once a month** it prints each owned correspondent's value at that day's Pricegun averages, the real mean of the last 30 days, and whether another one passes the plan's 20% line. It never acts on that.

**The messages** come from `api.php?what=kmail`, once a day; the game's Inbox page leaves correspondence out. Only messages the game itself sent (sender id -1) are used, so another player cannot fake a delivery or a VIP total. A list with an unknown structure is refused whole.

- **Black and White Apron:** the day's message must attach exactly one item, and its number and name must be the meal kit's. Written from 19 real messages (2026-12-24).
- **New-You Club and the others:** no message has been seen yet, so their item comes from the inventory. The first message list that names each one is kept. To read its item, check that message, then add its sender to `kSmmDESenders`.
- **The New-You VIP total** is read only when a message uses the wiki's exact sentence. It goes to `smm.eudora.newYouPoints` and never falls.

A message list that was not understood, or that does not name the active correspondent, is also kept, up to 7 times for each correspondent.

Files, all in KoLmafia's `data/` and never in this repository:

| File | Contents |
|---|---|
| `smm-eudora-days-<playerid>.txt` | One line a game day: active, delivered by, items, how known (`message` or the inventory), days covered, VIP total, quest |
| `smm-eudora-counts-<playerid>.txt` | Item counts at the end of the last run, only saved once that day's delivery is on record |
| `smm-eudora-options-<date>.txt` | The first options page, and any that was not understood |
| `smm-eudora-message-<name>-<date>-api.txt` | The raw message list. It can hold other players' messages: do not post or commit it |

Password hashes are removed from every saved page.

## Workshed visits

Issue #611, from the [workshed slot plan](slot-plans/workshed.md) (sections 4.1 to 4.3, 8 and 9; follow-up 3). The keeper, `smm.workshed.target` (the model train set), stays in for every fight. A visitor is installed in the evening with that day's change and put back before the next day's first fight with the next day's change, so it is harvested on both days.

**To switch it on.** `smm.daily.workshedVisit` ships `off`, because the plan's visits by hand (section 1) come first and settle its untested rules: a TakerSpace delivery after a late install, the cabinet's wait after rollover, and every step after the nightcap drink. Then `report` for one evening, which prints the visitor it would install, then `act`.

**The safe return** (`smmWorkshedReturn` in `scripts/smmWorksheds.ash`) is the one path that puts the keeper back. It runs at the start of every run (the run-start hook, so `smmdaily run garbo` also triggers it), in the stage 3 `workshed` task as the backstop, and in `smmUnrestricted.ash`. With a visitor installed and today's change unused it takes what the harvest gives without a turn (the TakerSpace delivery, a ready cabinet consult), walks away from an open workshed choice, and installs the keeper whether or not the harvest worked. It never buys, never drives the Asdon and never aborts. With today's change already used the visitor is tonight's and stays. A visitor is any other allowed workshed when `smm.workshed.target` is set; with it blank, as before only the Asdon, and always a visitor the scheduler installed. `keep` or `none` turns the return off, as does setting the `workshed` task to `off` or `dry`; on a dry run (any machine but the runner) the run-start return does nothing. The return also overrides a values-file pick (`smm.workshed.valuesFile`): an installed visitor goes out at run start, which uses the day's change. An error in it is logged and the run goes on; only an explicit `abort()` inside KoLUtils still stops the run, because KoLmafia's `catch` does not catch one.

**The evening install** (`workshed.visit`, in the closing phase after `close.outfit`) waits for the nightcap and for `goodnight` to finish or fail. It needs the `workshed` task on (neither `off` nor `dry`, since that task puts the keeper back), today's change unused, the keeper installed, the game day the run began on, at least 15 minutes to rollover and no fight or choice open. The visitor: the Asdon when its load is due (see **The Asdon load**), then a cabinet visit, then a TakerSpace visit, then whichever has the better mean net in the ledger (products, less noted costs and 245 Meat for each turn between the install and the return), if it clears 10,000 Meat. `smm.daily.workshedVisitor` can name one instead.

**The Asdon load** (#612, `scripts/smmAsdonLoad.ash`, plan sections 3.1, 4.1 and 9) burns base booze already held as fuel and buys Driving Observantly (+50% Meat and items), which outlasts the swap back to the train set: 37 fuel for 30 turns, 3 fuel a bottle.

- *When it is due:* under 2,200 turns are left, the released booze covers at least 1,200 more, the coming days are Barf days (`smm.daily.asdonForecast`), and no earlier load was refused. `auto` says no while Crimbo labyrinth days remain, while garbo is off or runs `nobarf`, and when under 20% of the turns since the last load (three recorded days or more) were at Barf Mountain.
- *What it burns:* gin, boxed wine, whiskey and tequila first (the train's bottles), then rum, from the inventory only, and never vodka. A kind burns only with `smm.IR.museumSpend.<item id>` set to `true`. `smm.asdon.keep.<item id>` holds bottles back: blank keeps no rum, and every bottle of any other kind, so set it to the size of the pile that is to stay, and only bottles the train adds later burn.
- *How it runs:* 13 bottles and one drive first, then ten drives at a time, reading the gauge and the effect after every request, up to `smm.daily.asdonLoadTurns` more turns or what the booze covers. The first drive must raise KoLmafia's Meat bonus by 50 points.
- *It never buys,* takes nothing from the closet or Hagnk's, and never aborts. If the game does not do what was asked (no fuel for the bottles, no turns for the fuel, Meat or turns spent), it stops, the visit goes on to its return, and `smm.asdon.loadRefused` holds the reason. No load is due until that is cleared. Buying fuel is not built: the rum held covers hundreds of days.
- *By hand:* with the Asdon installed, `smmAsdon status` (changes nothing), `smmAsdon first` (one drive) and `smmAsdon load` (each call adds the whole load again).
- *Does the game pay it?* `tools/asdon-payment-check.cjs <session log>...` compares the tourists' Meat with and without the effect. It needs the Meat bonus of each fight, which `smmPreAdventure.ash` logs before a Barf Mountain adventure. garbo clears that hook, so garbo's fights are not counted: the sample is fought with plain KoLmafia commands. The lower the bonus, the fewer fights it needs, and the tool says how many.

**Interrupted visits.** The open visit is kept in `smm.workshed.visitOpen` (`<item id>|<game day>|<step>`). If a run stops after the install but before the harvest or load, a later run on the same game day finishes that step under the same time and encounter checks, without a change. A visit from an earlier day is left to the return, which closes it as `partial` (its install was confirmed but its evening step never ran, or the keeper was put back by hand before the morning harvest) or `failed` (its install was never confirmed). Only `returned` visits count as measurements for the choice of visitor.

**Walking away.** The choices of the cabinet (1455), train set (1485), TakerSpace (1537) and Choir (1643) have no exit option. `smmdaily` leaves them before it starts, and the return and the install leave them too, by loading the main page, only when `can_walk_from_choice()` allows it.

**Failures** go to the visit ledger and a warning, never a task problem: a refused install, a harvest that took nothing, a return that could not install the keeper (the visitor stays, still guarded). A return that is still missing is reported by the stage 3 backstop, as before.

**KoLUtils guard.** While a scheduled visitor is installed, its item id is in `smm.workshed.scheduledVisitor`, and KoLUtils (sachamm/KoLUtils#123) keeps its automatic Asdon refuels and drives and its automatic cabinet consult off it. The scheduler clears it around its own harvest and at the return. Without that KoLUtils change only the setting is written; nothing here depends on it.

**Before garbo** the run warns when the keeper is not installed, because garbo would fuel the Asdon or take consults by itself and hide a missed return. A scheduled visitor from an earlier day still installed at that point is a lost day.

**The stop rule.** One lost day in 14 stops visits other than the Asdon; two stop all. A lost day counts until `smm.daily.workshedVisitStopCleared` is set to a day on or after it, once the cause is fixed.

**Hell's Bell Choir** (#647, workshed plan 3.4, 4.1 and 4.3; checks in `scripts/smmChoir.ash`). The box is Sacha's decision (#615): no script opens, installs or moves it, and nothing below does anything until the opened Choir is held.

- *Never the keeper.* It is only on the visitor list. While it is installed the train set is the keeper, whatever `smm.workshed.target` or a values file says.
- *Silencing.* Straight after an install and before a removal the scheduler sends `hellsbells none` and confirms `000` in the demon bells (the last three digits of `hellsBellChoirBells`) from the game's status or the workshed page. A silencing it cannot confirm sets `smm.workshed.choirBellsUnconfirmed`; the Choir is still taken out.
- *Stops.* A run silences an installed Choir at its start, also with the `workshed` task off. If the Choir is still in and not confirmed silent, the run stops before its first task (`INVARIANT`). The same check stops every garbo start of the run, `iotmroute run`, the overdrunk sinks and, through the pre-adventure script, any other adventure. garbo clears that script, so never start garbo by hand with the Choir installed.
- *The block morning.* `smmdaily choir arm tomorrow` on the install evening writes the next game day to `smm.workshed.choirMorning`. The evening install takes the Choir only then: for the locket block, after a due Asdon load, while a demon is missing from the locket and not on the refusal list, for at most two blocks; later as a measured visitor. On the armed morning `smmdaily` refuses to start until the first demon is fought or `smmdaily choir disarm`, and the pre-adventure script allows only Noob Cave. The return clears the mark.
- A Choir morning without a demon is closed as `partial`.

**The locket block** (#646, workshed plan 3.4; `scripts/smmDailyChoir.ash`). `smmdaily choir block` is started by hand on the armed morning, before any `smmdaily` run. No run, schedule or task starts it.

- *Checks first.* `smmdaily choir block check` prints everything that would stop it, each with the command that puts it right, and changes nothing. It covers the Choir installed and armed, today's workshed change unused, no run marked active, the usual combat settings, Noob Cave open with only its crate, no wandering monster due, and the case rules of section 6.2 (the 16 products' pauses, `smm.IR.keepItem` 0 for the six accessories, the sunglasses case and the Choir kept).
- *Fights.* It dresses for item drop with the combat lover's locket, without the gear the plan excludes, and casts four owned buffs from MP. It uses no other daily buff, so cast any others you want first. Under +250% item drop it says so in its notes and fights on, for the locket entries: the foods and drinks are then not certain. Then it fights each demon the locket lacks once in Noob Cave: vibrating (free), abdominous, boozehound, overdressed (with `smm.envy.minGain` 1, so Feel Envy is cast), collector, attentive and knife-faced (with monster level taken off, or left for a fight by hand). Before each fight it sets the bells, confirms them from the game, leaves the choice and restores HP to full without buying or resting; the first heal may use one hot tub soak.
- *The locket's answer* comes from the locket itself and the session log. A refusal goes on `smm.completion.locketRefused`. When all four of the first are refused, the last three are recorded as presumed refused and skipped. A demon with no answer stops the block.
- *Stops.* Also two crates in a row, a second demon other than the one set, five wandering monsters, Beaten Up, HP that cannot be restored, or bells that did not take.
- *The end.* Whatever happened, an abort included, it silences the bells, puts the train set back, clears the armed morning and restores Feel Envy's setting and the mind control device. Only an open fight or another choice prevents that: then the bells are marked unconfirmed, everything that adventures stops, and a red line says what to finish by hand.
- *Records.* `data/smm-choir-fights.txt` has a row for each fight with what section 9 asks for: the demon set and the monster met, turns and `_hellsBellChoirDemonsDefeated` before and after, the actions (the last one ended the fight), drops, item drop, the locket's count and answer, and whether Feel Envy was cast. The visit ledger gets the goods without a value, so rule 2 does not take one-time case copies for a measured morning. `_smm.choir.foodDrops` and `_smm.choir.drinkDrops` count the day's drops, and `_smm.choir.foodCapped` and `_smm.choir.drinkCapped` read `true` at three. At the end it prints the `display put` and `dc refresh` commands for the goods.
- *An abort* in the combat script does not lose the fight before it: its row, goods and refusal are recorded on the way out.
- *Extra overdressed fights:* `smmdaily choir block extra` (and `extra check`) goes on after the block, or fights only these when no demon is missing. It needs `smm.IR.swordSeedExclude` to hold 2552, because the Sword of S Words fills the same gaps for less (plan 3.4: by default leave them to it), the Sword on another monster, and a stored Museum rank for all ten pieces. They run only if every fight of the block went as the plan expects, at +330% item drop or more, and while the next fight's pieces for open gaps to sole first place (`smm.workshed.choirExtraBuffer` = `true`: to first place plus the buffer) are worth over 4,900 at recent sales less 10% and then 25%. The day's 66 demons end them too. Feel Envy goes on the first ones. If they are cut short with gaps left, their net worth goes into the visit ledger, so rule 2 can weigh another morning.
- *The first repeats:* `smmdaily choir repeat abdominous` and `repeat boozehound`, on a later day with the train set in, fight that demon in the locket at +234% item drop or more. What drops is recorded for the route ([iotm-route.md](iotm-route.md), "Conditional locket-drop models"), which counts these goods only once a repeat has dropped them.

**The visit ledger** is `data/smm-workshed-visits.txt` in KoLmafia's directory, one line a visit or lost day: game day, visitor, status (`open`, `returned`, `partial`, `failed` or `lost`), the steps in order, the products, their value (recent completed sales less 10%, for the copies worth that; see **Cabinet and TakerSpace goods**; an Asdon load counts as 103 Meat a turn added less 35 a bottle), the turns played at the install and at the return, and the day of the return. The daily metrics file is unchanged.

### Cabinet and TakerSpace goods

Issue #613, follow-up 5 of the plan (sections 2, 3.2, 4.1, 6.2 and 9), in `scripts/smmWorkshedGoods.ash`. Checked offline only: no offer has been read, no rule is settled and neither visitor has been chosen. The live steps are on the issue.

**The cabinet's half** reads all five offers and records them with what may decide them: the three stat buffs, the fights KoLmafia saw, and the damage noted by hand. It then takes the offer worth most. Equipment counts as nothing, because it is gone at rollover.

**The TakerSpace's half** collects the delivery and crafts the best use of all the supplies, in both halves of the visit, because it is untested whether supplies survive the removal. Only what was made has a value. Gear that melts at rollover and the one-time unlocks are never made, and planner reservations of supplies are respected.

**What a copy is worth.** 90% of the recent average sale, for the copies that fill a gap passing the 700,000 rule or that would sell within 30 days at our share of the market (`smm.econ.marketShare`) after the stock held and listed. Past that, autosell. The rule (6.2): a top-ten place first, then sole #1 as if the first were filled; each passes when the copies to buy (at the higher of average and quote, at most the average plus 10%) and the sale value of the copies held come to under 700,000 Meat, or 840,000 for an item in `smm.workshed.startedItems`. It reads stored rankings only, so it never makes an item buyable by looking it up.

**Goods for sale.** The Museum pause keeps them out of the case: `top10` stops at the top ten, and `sell` (new, for the three single-stat wines and the luxury garment) deposits nothing. The spending step does not list an item whose pause holds, so `workshed.surplus` does. A thin market gets one copy at a time. Goods with no stored ranking or no recent sales are left alone, and the luxury garment and golden pet rock are never listed (#614).

**The readings file**, `data/smm-workshed-readings.txt` in KoLmafia's directory, has a line for each half of a visit, each look by hand and each noted cost. `workshed` answers from it:

| Command | What it does |
|---|---|
| `workshed` | The untested rules of section 2 with their evidence, the next cabinet probe (all offers, cold damage, the wine tie, then Breathitin), and the comparison |
| `workshed offers` | Reads and records the installed cabinet's offers; takes nothing |
| `workshed damage <type>` | Notes the damage your last fight dealt you. The next fight voids it |
| `workshed cost <Meat> <why>` | Charges the latest visit with a cost of its own |
| `workshed surplus` | Prints what would be listed; `workshed surplus list` lists it |

**The comparison** (section 9) names no winner until both visitors have a full visit, and calls the better one the default only after two more visits. Only visits the scheduler made count: one by hand is not in the ledger.

## Safeguards

**Journal and resume.** `data/smm-daily-<playerid>.txt` gets a line when a task begins and another when it ends, each with turns played, adventures, Meat and MP. A finished task does not run again that day. A task that began and never ended is closed by the next run and tried once more. After two starts without finishing it is marked failed and the day moves on without it. A grind that used turns and came back with no adventures left is not counted as finished or as failed: it runs again once there are adventures. Dated archives recover a truncated journal where possible. If lines remain missing, a `GAP` blocks further tasks until the journal is reconciled from a backup. New journal checkpoints recover completion, attempts, task errors, explicit retries and absolute Museum turn charges after lost preference updates; replay does not charge turns twice. An interrupted task still has an uncertain outcome and must use its game-state checks before repeating. Spending totals are kept in preferences, not in the journal, so a lost journal never reads as "nothing spent".

**No questions.** The new code never asks anything. The six questions today's code asks are answered ahead of time, in the shared settings and again for the length of each run. An answer of `false` to `useBanishers` or `highItem` still stops the run after the bounty, as it does in `dailyGrind()`, so the banishers and item-drop buffs can be kept for work by hand. To stop anywhere else, `set smm.daily.halt = <task>` before the run.

**MP.** The day used to stall at 0 MP after rollover. `mp.bootstrap` restores MP to `smm.daily.mpFloor` from free sources only: License to Chill when a lot is missing, bat-wing rests, nuns visits, the eternal car battery. Free rests are never used for MP. Each one refills Cinch on the Cincho de Mayo, and 60 Cinch forces a noncombat (`grindRufusAndTheShadowRiftsForFree` spends them that way before the nightcap). If KoLmafia's breakfast did not finish its summons, it is run again. Before every later task up to and including garbo, MP under `smm.daily.mpLow` is topped up the same way. Nothing is bought to restore MP: `mp.bootstrap` runs with KoLmafia's automatic buying off (see below). While maximum MP is under `smm.daily.mpLow` no free restore is spent at all: each gives 1,000 MP or more, and a small maximum means the outfit or an effect is the problem.

**Tasks that never buy.** A task registered with the `nobuy` flag (`mp.bootstrap`, `hold`, `completion.read`, `close.unfence`, `close.book`, `close.report`) runs with `autoSatisfyWithMall`, `autoSatisfyWithNPCs` and `autoSatisfyWithCoinmasters` false and `autoBuyPriceLimit` at -1. KoLmafia then refuses any purchase it would make on its own, a missing item or a restorer for its own recovery, before Meat moves: in r29462 `KoLmafia.makePurchases` skips every automated offer above `autoBuyPriceLimit`. Explicit `buy()` calls are not covered. The old values are written to `smm.daily.buyFence` first and put back when the task returns or aborts, and at the start of the next run if the window was closed mid-task. A setting the task changed itself is left as it is.

**Spending.** `close.book` reads the day's session log and counts every purchase that neither `smmSpend` nor `diet.ash` made as operating spend. Actual diet purchases also debit the shared half-net cap once, while the diet retains its own additional planning budget. Collection allowance subtracts its own spending, operating purchases and diet purchases. The close audits each mall request against its per-copy average-price ceiling; it cannot offset expensive requests with cheap ones. Its default quote limit is 150 distinct items. Unknown or unchecked quotes or failed evidence persistence keep the final result incomplete. Requests above the cap are a warning line only, and the day can still finish (Sacha, 2026-12-04); so is recorded spending above the shared cap (Sacha, 2026-12-05). Purchases made while the `garbo` or `garbo.final` task runs are garbo's: the audit reports them on their own and leaves them out of the warning, because garbo is never held back. They are the purchases between a matched pair of `smmDaily garbo BEGIN/END <id>` lines, which `logprint` writes as ` > smmDaily garbo BEGIN <id>` (with a leading space); they are booked into `_smm.spend.garbo` and carved out of operating spend (D4). Until #304's fix (24 Dec 2026) the parser missed that leading space, so from 14 to 23 Dec every garbo purchase was booked as operating spend and lowered the collection allowance. Requests can overbook failed fills, so a warning calls for a look at receipts and quote timing. Direct third-party spending is still audited after the fact. Only this machine's session log is read. See [daily spending](daily-spending.md).

**Run reserves.** `reserve.stock` buys each `buy` row of `data/smm-run-reserve.txt` up to what one run uses, before any task uses it, after taking closeted copies out. It is operating spend and does not wait for the day's allowance or the average-plus-10% cap (Sacha, 2026-12-14, #335), but the no-buy fence holds. One mall copy costs at most the lowest of twice the mall price, twice Pricegun's average sale price and the row's item cap (`smmRunReserveCap`; Sacha, 2026-12-23, #424), so a spiked mall price no longer raises the cap with it. A mall price above the cap is refused and the row is reported short, with the limit that refused it. With no Pricegun average a row is bought only when it has an item cap (today only the shard of double-ice, 1,000 Meat) and the mall price is at or under it. NPC stores are paid their fixed price. There is no per-run Meat total: the quantities are fixed, so one run costs at most twice the usual price of its reserves.

**Income observations.** `day.open` saves mirrored cash, local-log boundary and normalized shop-receipt snapshots outside Git. The close and `smmdaily income` compare new receipts with that opening multiset, preserving duplicate sales while ignoring buyer names and unstable row numbers. A missing recent anchor, unparsed entries, an unavailable opening or a changed local-log boundary leaves coverage partial/unverified. Each report retains its own normalized evidence. The observed window begins after login; overnight/pre-opening cash, old versus newly produced stock, complete purchase costs and other transfers are not fully attributed. Gross shop receipts are not profit. The documented cash-budget policy is unchanged.

**Forced noncombats.** Free rests and Cinch belong to the forced-noncombat pool, not to garbo. `forced.nc` runs before garbo and spends the spikes, the Avalanches and every Fiesta Exit the Cinch and free rests pay for (7 with 31 free rests) at the Shadow Rift, which finishes a Rufus quest. Spikes and Avalanches are cast in a fight: free fights and free kills first, then, when those are gone, a paid Shadow Rift carrier only when `smm.forcedNC.paidTurns != "false"`, the character is sober with an adventure left over after the paid carrier fight (the free boss and lodestone still need one to enter the Rift) and `smmRPSpendable("turns.paid")` budget for the paid carrier fight (`smm.forcedNC.paidTurnsPerForce`, default 1: the Rufus boss it forces and the lodestone take no turn, and each of the 15 paid forces on 2026-12-19, 2026-12-22 and 2026-12-23 cost 1 turn at most), and either today's first Rufus quest has not yet granted Shadow Affinity (`!_shadowAffinityToday`) or the paid carrier is net-positive: using a fresh measured `smm.forcedNC.<source>.paid.*` profile (`shadowValue`, `shadowMeasuredAt`, `shadowEvidence`) when configured, otherwise `smm.forcedNC.riftValue - paidTurns * smm.TurnValue` (Shadow Affinity's ~11 free Rift fights come only with the day's first Rufus quest, which `grindRufusAndTheShadowRiftsForFreeHelper` spends before spikes and Avalanches). Fiesta Exits go first to `smm.forcedNC.targets`, when set: entries separated by `|`, best first, each `location;choice N=option;times a day`, for example `The Haunted Billiards Room;choice 875=1;1`. Each casts a Fiesta Exit and adventures there once with that choice answered; the rest go to the Rift. When `smm.forcedNC.targets` is empty, the chooser fills it from `smm.forcedNC.candidates`: the same entries with the reward added, `location;choice N=option;times a day;reward item;quantity[;value]`. A candidate is valued at quantity times the reward's average sale price, or at the optional value (Meat per force, for a reward worth more to the collection than its price), and is used only when that beats one Rift force (`smm.forcedNC.riftValue`, default 15,000: the forced.nc task's 7 to 8 forces brought about 118,000 to 136,000 Meat of items on 2026-12-01 and 2026-12-03). The best come first. Without candidates every force goes to the Rift, as before. The Cincho de Mayo is also in the fence while garbo runs, so garbo cannot rest for Cinch or cast Projectile Piñata with it: on 2026-11-24 it spent all 31 rests and 430 Cinch that way and no Fiesta Exit was cast. Beaten Up from before a carrier fight or Fiesta Exit is cured first using MP already on hand (`Tongue of the Walrus`, never buying MP, resting, or spending a hot-tub soak): the June cleaver's Poetic Justice gives it on purpose for 5 adventures, and on 2026-11-28 it was read as a lost fight and stopped the run. If Beaten Up cannot be cured, every forced-noncombat carrier path (`free`, `kill`, `paid` spikes/Avalanches, `Fiesta Exit` before `readyCinch(60)`, and pending-force Rift spends) refuses with a structured `[beaten-up-refusal]` error before spending any rests, Cinch, charges, turns, or Meat. Combat preparation cures it straight after that choice too. While a spike or Avalanche is armed, its carrier turn is not redirected to a June cleaver encounter at the Sot's quest or to a Lucky! adventure (`forcedNcCastArmed` in `realAdvLocation`, #562): neither is a fight, so the cast would not happen. On 2026-12-22 a cleaver redirect took a paid Rift carrier that way and stopped `nightcap.before` with "was not confirmed". The held encounter is taken on a later turn. Redirects to real fights (sausage goblin, vote and void monsters) still carry the cast. A fight casts one force at most: spikes are armed only when one is left and no Avalanche is armed (`smmArmSpikes`), and each cast is guarded with `if hasskill` (#636; on 2026-12-24 the Eldritch Horror armed spent spikes and the macro stopped before the Avalanche). When `nightcap.before` uses the last force that a stopped `forced.nc` left, `forced.nc` is recorded as done.

**Rufus quests and garbo (#604).** garbo cannot beat a Rufus boss. In December 2026 it met 22, won none, and stopped six times. Rufus has no way to drop a quest, so garbo must be handed one that is no boss: an unfinished artifact quest, which garbo finishes itself in the Labyrinth of Shadows.

- The Rift routine takes a boss quest only when a later force will beat it (`forcedNcRiftForceComing`): a spike or Avalanche with a free fight, free kill or allowed paid fight to carry it, or a Fiesta Exit that no better target takes. Otherwise it calls KoLUtils' `readyRufusQuestForGarbo()`, which takes an artifact quest and makes `postAdventure` take artifact quests until rollover.
- Every garbo start (`smmDTGarboRunFor`: `garbo`, `garbo.final`, `diet.finish` and the overdrunk sink) first hands in a beaten boss and calls the same function. The journal gets one NOTE: `Rufus quest for garbo: ...`, or `a Rufus boss quest is still active and cannot be dropped, garbo may meet the boss: ...`. Neither stops garbo.
- `rufus.quest`, before `breakfast.second`, does it at the start of a day on which garbo runs before `forced.nc` has beaten a boss: the Yachtzee plan is active, or `forced.nc` is off, done or has no force left. On other days it is skipped.
- An artifact quest can still be active the next morning. The first force then leads to the Labyrinth instead of a boss, which costs that boss's two shadow items.
- A boss can still reach garbo when a force that was counted on is not used: the task stopped, no carrier was left after one was refused, or a boss was already active when the plan changed. The second NOTE shows it.

**Yachtzee is off (#177).** Sacha chose on 2026-12-24 to turn the Yachtzee plan off: `data/smm-prefs.txt` sets `smm.daily.yachtzee` to `false`, and `day.open` applies it before any task that reads it. No ticket is bought or reserved for, `fishing` does not hold Fishy back, and the forced noncombats go to the Shadow Rift every day, not only on `nobarf` days. `yachtzee.access` skips with "smm.daily.yachtzee is false". The plan valued a Yachtzee at 45,000 Meat (`smm.daily.yachtzeeValue`), which nothing measured; garbo's own source counts at most 20,000. With the 2026-12-23 inputs that is 8 usable forces x 20,000, less 8 turns at 4,592: about 123,000 Meat, less than the 134,000 ticket. Each extra Rift force brings about 4,830 Meat of shadow items and a 30-turn Shadow Waters (the 15,000 of `smm.forcedNC.riftValue` above is higher because it spreads the day's once-only Rift rewards over all the forces). `yachtzeeValue` (45,000) and `yachtzeeTicketCap` (300,000) stay in the file and do nothing while the plan is off. Measure a Yachtzee and correct `yachtzeeValue` before turning it back on. The next paragraph describes the plan when it is on.

**Yachtzee when garbo runs `nobarf` (#174, #177).** With `smm.daily.yachtzee` on, `yachtzee.access` buys a one-day ticket to Spring Break Beach, and `forced.nc` then leaves its forces for garbo's Yachtzee quest, which garbo runs only in its end-of-day non-Barf turns. A Crimbo labyrinth day turns the plan off (`smmDLYachtzeeNobarfGate`): garbo runs `nobarf`, and the labyrinth split decides what `garbo.final` gets. On 2026-12-22 and 2026-12-23 the task bought a ticket each day (138,998 and 134,000 Meat) and deferred the forced noncombats, but garbo met no Yachtzee. The 2026-12-22 `garbo.final` was interrupted once, and its second attempt failed after 92 turns. On 2026-12-23 the labyrinth took every turn `garbo.final` had. The labyrinth-day test is `smmDCLabyrinthDay`, or the day's `_smm.daily.labyrinthDay` mark, and it is asked only of an active plan. The other two ways garbo comes to run `nobarf` count as well (#177): the labyrinth map down on an event day (`smmDCLMapHoldNow`), and `nobarf` in `smm.daily.garboArgs`, as on 2026-12-19. On those days the task skips with "Crimbo labyrinth day: garbo runs nobarf, so its Yachtzee never runs" (or "nobarf in smm.daily.garboArgs: …" for the setting), and `forced.nc` spends its forces at the Shadow Rift. `nodiet` (`smm.daily.garboNoDiet`, on by default) does not matter: garbo's Yachtzee quest runs with it, so ordinary Barf days keep the plan. Deferring also takes the Cincho out of the garbo fence: on December 22 and 23 garbo spent all 100 Cinch on Projectile Piñata and no Fiesta Exit was cast, against 6 or 7 on each of December 17–21.

**Feel Envy** (Emotion Chip, 3 a day: the monster drops every item it has) is cast by the consult script in fights the run's own scripts start (not garbo's), on a monster whose drops still left to chance are worth at least `smm.envy.minGain` (default two turns). Each drop counts its value times the chance it would not drop anyway; pickpocket-only, conditional and unknown-rate drops are left out.

**garbo.** The `garbo` task refuses to start unless `valueOfAdventure` is between 3,500 and 10,000. It always passes an explicit negative turn count, and refuses `ascend`, `workshed=`, `quick`, `nobarf` and a turn count in `smm.daily.garboArgs` (`nobarf` is added by smmdaily on a labyrinth day only; set by hand it would leave `garbo.final`'s turns unspent). While garbo runs, the items in `smm.daily.fenceItems` sit in the closet, with the Cincho de Mayo while Fiesta Exits remain and Special Seasoning when `garboNoDiet` is off (`smmDFenceEffectiveItems`). Two versioned files (`data/smm-daily-fence-<playerid>[-backup].txt`) record transfer intent before each request and confirm conserved inventory/closet changes afterwards; `smm.daily.fenced` is their compatibility cache. The finalizer attempts to return confirmed copies and restores temporary settings even if recovery fails. Missing copies stay recorded. At the start of every run, a cleanly settled fence left by an earlier run is unfenced automatically (`smmDFenceAutoRecover`, #427). The run still stops before any task when a transfer is pending, a fight or choice is open, or copies stay unaccounted for after that unfence. Inspect `smmdaily fence-status`, then use `smmdaily unfence` to reconcile conserved counts, or `smmdaily unfence accept-missing` once the missing copies are known to be gone. Ambiguous changes require manual investigation. Neither file should be deleted to bypass a pending transfer. **The Dinsey ticket.** garbo's Barf Mountain turns need the day's ticket to Dinseylandfill. garbo buys it itself, at its own limit; nothing in `smmdaily` holds that purchase for its price. The ticket guard (`smm.daily.crimboGarboMinTurns`) only skips a garbo call too short to pay for one. `smm.daily.accessTolerancePercent` (0 to 10, default 0) raises the ticket's ceiling in the closing price audit, for a ticket bought outside a marked garbo run. **Garbo's diet.** With `garboNoDiet` (the default) garbo neither eats nor drinks. With it off, garbo runs its own diet at its own limits. **What garbo made.** The measurements of the retired worker's phases are replaced by whole-run figures, read without touching garbo's internals: each garbo run's journal `NOTE` has its purchases and garbo's own count (`garboResultsMeat`, `garboResultsItems`, `garboResultsTurns`), and the day's row in `data/smm-daily-metrics-v1-<playerid>.txt` has the day's Meat change, garbo's purchases and turns, garbo's cash per turn (`garboTotalMeatPerTurn`; negative when garbo's cash was, 0 when no garbo run finished) and Barf Mountain's own Meat per turn, parsed from the session log. garbo's item count is its own estimate, not sales.

**Turns.** On a labyrinth day the rollover buffer is last call, `smm.daily.crimboLastCallMin` (see **Crimbo 2026 safe finish**). The overdrunk nightcap steps check the rollover buffer themselves: `goodnight.adv` waits for the next run, `goodnight` still runs but leaves the adventures over the cap unspent, and `diet.finish` does not start its garbo spend-down. A task that spends turns does not start when overdrunk, within `smm.daily.rolloverBufferMin` minutes of rollover, or with `smm.daily.garboLeaveTurns` adventures or fewer left. A grind also needs enough adventures to finish, on top of those held back: 30 for a fresh FantasyRealm, 35 for PirateRealm, 20 for the Spacegate, Gingerbread City, the bounty and fishing, 15 for the Daily Dungeon and the Drip, 11 for the ghost costume and the champagne bottle, 9 for beer lenses. Today's code stops with an error when the adventures run out halfway, so a grind that cannot finish is not started. The Museum grinds share a cap of `smm.daily.museumTurns` paid turns, and leave `smm.daily.garboReserveTurns` more for garbo while the garbo task is on. Both are checked before a grind starts, not during it.

**Stops.** The run stops if a task leaves a fight or a choice open. The IoTM route counts as done only when it came back clean: if it stopped in a fight, a choice or Beaten Up, or at `smm.IR.maxActions`, the next run picks it up again.

## Settings

Run `smmdaily settings` for the full list with current values.

| Setting | Default | Meaning |
|---|---|---|
| `smm.daily.runner` | false | `true` on the one machine that runs the day. Set by hand. Never shared. |
| `smm.daily.profile` | plan | `legacy` or `plan`. |
| `smm.daily.task.<id>` | | `off`, `dry`, `legacy` or `on` for one task. |
| `smm.daily.dryRun` | false | `true` makes every run a dry run. |
| `smm.daily.ccs` | unrestricted | The custom combat script set back before every task. A garbo run that stops early leaves its blank `grimoire_macro` script, whose macro takes no action. |
| `smm.daily.museumTurns` | 100 | Paid-turn cap shared by the Museum grinds. |
| `smm.daily.garboLeaveTurns` | 10 | Adventures garbo leaves, and the fewest a turn-spending task may start with. |
| `smm.daily.garboReserveTurns` | 30 | Adventures the Museum grinds leave for garbo, on top of the line above. |
| `smm.daily.garboArgs` | | Extra arguments for garbo. |
| `smm.daily.fenceItems` | inflammable leaf\|drum machine | Items closeted (taken off first, if worn) while garbo runs. `data/smm-prefs.txt` adds magical sausage casing (#240). Under Sacha's 2027-01-01 Museum threshold rule (#796), configured Museum items stay fenced while below top 1 (`full`) or in the top-1 relaxation band (`relax`) and are removed from the fence automatically once the Display Case reaches top 1 + 50% (`remove`). Cincho de Mayo is added while Fiesta Exits remain. Special Seasoning is added when `smm.daily.garboNoDiet` is `false`, because garbo then eats and the game uses one with each food; with the default `nodiet`, `diet.ash` closets it itself before eating food it did not plan seasoning for. |
| `smm.daily.garboFence` | true | `false` closets nothing while garbo runs. |
| `smm.daily.garboNoDiet` | true | Adds `nodiet` to every garbo run, so diet.ash owns the diet. `false` lets garbo eat, and the fence then takes Special Seasoning too (#436). |
| `smm.daily.meatReserve` | 0 | Meat left on hand by `crimbo.vapor`'s mall buy cap, the labyrinth's vapor mall headroom, the Crimbo-day diet budget cap and the pickaxe ladder (`crimbo.pickaxe`, which keeps the larger of this and `smm.spend.meatReserve`). Not the same as `smm.spend.meatReserve` ([daily-spending.md](daily-spending.md)). |
| `smm.daily.garboAutoConfirm` | true | Sacha approved garbo's documented defaults for unattended runs on 2026-12-03. The wrapper sets `garbo_autoUserConfirm` for garbo and restores its previous value afterwards. `false` retains interactive prompts. |
| `smm.daily.garboValueItems` | | Items, separated by `\|`, written to garbo's price overrides (`data/garbo_item_values.json`) before each garbo run. Bare item names use their liquid value (0.9 x the average sale price, cut in proportion once held copies exceed 180 days of market volume, down to autosell/0 when the market is known). Explicit `item=value` entries (including `0`, e.g. `knucklebone=500`, #796) write that fixed override directly so untradeable or illiquid drops do not distort garbo's familiar choice. Empty writes `{}`, so garbo uses its own prices; garbo warns that overrides can change its diet and adventuring, so the code default starts empty while `data/smm-prefs.txt` enables Sacha's calibrated Barf list (2027-01-01, #796). |
| `smm.daily.mpFloor` | 2000 | MP restored to after breakfast. |
| `smm.daily.mpLow` | 400 | No task starts under this while a free restore is left. |
| `smm.daily.healRounds` | 5 | Rounds of the worst expected hit of a zone's monsters to heal for before a fight, on top of the combat script's HP abort line. |
| `smm.daily.completionTurns` | 100 | Most paid turns a day for the whole completionism phase. 0 turns its fights off. |
| `smm.daily.completionLeprecondoTurns` | 6 | Most of those turns that go to Leprecondo furniture. 0 turns it off. |
| `smm.daily.completionHeartstoneTurns` | 8 | Most of those turns that go to Heartstone letters. 0 turns it off; letters are still taken on the phase's other fights. |
| `smm.daily.accessTolerancePercent` | 0 | How much further above its average sale price a purchase of the day's ticket to Dinseylandfill may be before the closing price audit reports it, 0 to 10 percent, on top of the 10% every buy may pay. garbo's own ticket purchase is not held by it. Sacha chose 5 on 2026-11-28; since the general 10% cap of 2026-11-30 `data/smm-prefs.txt` sets 0, so the two do not stack. See **garbo** above. |
| `smm.daily.completionCupidBow` | true | `true` takes a familiar that lacks its own equipment along on the phase's fights with the toy Cupid bow on. |
| `smm.daily.completionLocketDaily` | 2 | Most new locket monsters a day the phase goes after; the sweep stops and `completion.fax` waits once they are in. 0 stops both. |
| `smm.daily.completionLocketFax` | true | `false` disables both the switch and the completion fax fight. |
| `smm.daily.completionLocketExclude` | the seven Hell's Bell Choir demons | Monsters `completion.locket`, `completion.fax` and `ask.fax` leave alone, separated by `\|` (names or ids). `none` clears it. See **Monsters left alone** above. |
| `smm.daily.completionGrimstoneMask` | true | `true` lets the locket sweep use a held grimstone mask to open Ye Olde Medievale Villagee while missing locket monsters live there: one per opening, at most 2 ever, never over another tale. |
| `smm.daily.completionNoncombatZones` | false | `true` lets the sweep use every zone that also holds noncombat adventures, not only the checked ones. |
| `smm.daily.completionSafeMixedZones` | (empty) | More mixed zones the sweep may enter, besides the checked ones, separated by `\|`. |
| `smm.daily.completionSkipZones` | see `smmdaily settings` | Zone groups the sweep never enters, separated by `\|`. A checked zone stays out only when named itself. |
| `smm.daily.crimboVapor` | true | `false` stops `crimbo.vapor`. |
| `smm.daily.eudora` | report | The correspondent slot: `off`, `report` (reads, records and prints; changes nothing on the account) or `act` (also switches). Anything else counts as `report`. |
| `smm.daily.eudoraOverride` | | Act only: `penpal`, `game`, `xi`, `newyou`, `candle` or `apron`, for one delivery. Set at the next run, cleared by the run after that. |
| `smm.daily.workshedVisit` | off | Workshed visits (#611): `off`, `report` (prints the evening's visitor; changes nothing) or `act` (installs it). Anything else counts as `report`. The return at run start does not depend on it. |
| `smm.daily.workshedVisitor` | auto | `auto` (the plan's order) or one owned workshed to visit with. The stop rule still applies. A name that is not an allowed visitor (a typo, or the keeper) means no visit that evening, with the reason printed, never `auto`. |
| `smm.daily.asdonLoadTurns` | 3000 | Turns of Driving Observantly one Asdon visit adds (30 to 6,000). |
| `smm.daily.asdonForecast` | auto | Whether the coming days are Barf days: `auto`, `barf` (yes, whatever the forecast says) or `hold` (no load, for example before an ascension). Anything else means no load. |
| `smm.asdon.keep.<item ID>` | | Bottles of that base booze an Asdon load never burns. Blank: none for rum, all for any other kind. |
| `smm.daily.workshedSurplus` | off | Listing of cabinet and TakerSpace goods the Museum pause holds (#613): `off`, `report` or `act`. Anything else counts as `report`. |
| `smm.workshed.startedItems` | | Item IDs, separated by commas, that keep to the 840,000 line of the 700,000 rule. Blank means 11706, the anchor bomb. |
| `smm.daily.workshedVisitStopCleared` | | The game day (`yyyyMMdd`) on which the cause of the last lost visit day was fixed. Lost days up to it stop counting for the stop rule. Anything other than eight digits clears nothing. |
| `smm.daily.crimboTammy` | true | `false` stops `crimbo.tammy`, the daily Tammy visit. `smm.crimbo.tammyStop`, written by a visit that went wrong, also stops it until cleared by hand. |
| `smm.daily.crimboGrimoires` | true | `ask.crimbo` asks (default no) whether to read a spare sin grimoire; `false` never asks or reads. |
| `smm.daily.crimboShop` | true | `false` stops `crimbo.shop.early` and `crimbo.shop.close`. |
| `smm.daily.crimboGemReserve` | 0 | Spare copies of each Hell gem that the store tasks and the diet never spend. Released (0) from the close's final day, like the approved sinks' reserves. |
| `smm.daily.crimboFamiliarShackleSafe` | false | `true`, once its downside is checked, lets the store make the familiar shackle; while `false`, labyrinth outfits also exclude it. |
| `smm.daily.crimboSellPickaxe` | true | `crimbo.store` lists a spare Crimbonium pickaxe at the store's ask (no 2,000,000 floor since #473), except while the pickaxe ladder is on or holds stock; `false` keeps every pickaxe. |
| `smm.daily.crimboEarlyLiquidity` | true | From 15 to 19 December, the day's sales cap on drops the store does not make is at least 5. |
| `smm.daily.crimboManagedShop` | (empty) | Written by `crimbo.store`: item IDs whose listings it created and reprices. |
| `smm.daily.crimboMuseumAllowanceFloor` | 0 | Spending allowance kept back for Museum purchases ahead of the vapor buy and the Crimbo-day diet. |
| `smm.daily.crimboStore` | true | `false` stops `crimbo.store`. |
| `smm.daily.crimboGemAskMall` | true | Crimbo plan v5 3.3: `crimbo.store` asks mall - 1 for the six Hell gems from a new `searchmall` at every store run and reprices any gem lot under 1,000,000 Meat to it (see `crimbo.store`). `false` restores the earlier ask and leaves lots the run did not make. |
| `smm.daily.crimboRooms` | (empty) | Fallback, used only without a valid live map today. Labyrinth rooms: `X,Y\|The Word Word Place\|physical or hot`, `;` between rooms. The element is required (a room without one is ignored). A room whose name changes is dropped. |
| `smm.daily.crimboVeins` | (empty) | Fallback, used only without a valid live map today. Gem veins to mine first: `X,Y`, `;` between them; each is dropped once visited. |
| `smm.daily.crimboTurns` | 50 | Most adventures a day `crimbo.labyrinth` spends on veins and rooms; lifted on a Crimbo-first day. |
| `smm.daily.crimboGarboTurns` | 75 | Adventures garbo keeps for its own work on a labyrinth day. |
| `smm.daily.crimboFirst` | true | Crimbo-first day (Sacha, 2026-12-19, issue #379): when the labyrinth has turns worth spending, garbo runs `nobarf` (free fights and no-turn value only) and keeps no turns, the labyrinth's own cap (`crimboTurns`) is lifted, and `garbo.final` (without `nobarf`) spends whatever the labyrinth leaves. Rooms still stop under the larger of `crimboStopValue` and the turn value. `false` restores `crimboTurns` / `crimboGarboTurns`. |
| `smm.daily.crimboTrialDefault` | true | `ask.crimbo`'s labyrinth answer when nobody answers. |
| `smm.daily.crimboSpendDown` | true | Kill switch (plan 1.7): `diet.finish` and `garbo.final` spend late turns in the labyrinth before garbo. Off also drops the Crimbo curve, which assumes the labyrinth takes those turns. Merged with #385-387, so on by default. See "Crimbo 2026 reliability, PR-A2". |
| `smm.daily.crimboGrid` | true | Kill switch: the diet values turns with the Crimbo curve grid. Off plans with the single turn value and live prices. Merged with #385-387, on by default. |
| `smm.daily.crimboVaporDeferred` | true | Kill switch: a chicken vapor not worth buying early is retried once with rubies after the labyrinth. Off also closes a retry deferred earlier the same day. Merged with #385-387, on by default. |
| `smm.daily.crimboResistBoost`, `crimboTurnSplit`, `crimboDietGems`, `crimboStorePricing`, `crimboArbitrage` | false | Kill switches for lane B and C paths (resistance buys, the turn split, gem-sourced diet items, gem store pricing and reserves, arbitrage; repricing of `crimbo.store`'s own listings does not depend on them). Each ships off and is switched on for its supervised day (plan 0.5). |
| `smm.daily.crimboStopValue` | 5175 | A room must be worth this much a fight (modelled) or the day's labyrinth turns stop. |
| `smm.daily.crimboVeinFloor` | true | Plan v5 2.2 (#469, #471): with `crimboTurnSplit` off and a live map, veins are mined worth-most first and only at or above the turn value (`smmDCEffectiveTurnValue`). A vein is worth 4 gems at its gem's P(e) (a), `smmDCLGemRawAskNow`: the day's searched ask (see **P(e) (a)** under `crimboGiantNewest`), or, without one, today's rule: the lowest of the day average, the mall price and the own lot's ask, with no own-stock haircut (not the 0.7 x rule the split-off piles use, which would put every vein under 4,500). Each vein pass logs `veins by value: n/m >= floor`, and each mined vein's `expectedEV` is the ranked value. Only a priced vein of that pass under the floor counts as the floor holding turns back (`smmDCLVeinFloorHeldFrom`). Turns the floor keeps from veins go to `garbo.final`; they do not start room fights. `false` restores every vein in map order with no value test. |
| `smm.daily.crimboGiantNewest` | true | Plan v5 2.1 (#469, #471): a Giant Vein is valued at 620 gems (the mean of the nine takes on record) x its gem's P(e) (a), so the dearest gem's veins come first. **P(e) (a)** (plan v5 Definitions): at the start of an unbounded `crimbo.labyrinth` run with a live map, `refresh_shop()` once and one search a gem (`smmDCGemAskSearchNow`, six requests) give 3.3's ask (mall - 1 at the 2,000-unit tier, 200 for the diamond, the own lot out). The asks are kept for the game day in `_smm.daily.crimboPeAsk` (`epoch\|elem=ask,...`), with the time of each gem's last priced search beside them in `_smm.daily.crimboPeSearchedAt`. A bounded spend-down later that day refreshes them once, before it ranks anything (#766): it takes `crimbo.store`'s ask where that search is newer and priced the gem, keeps an ask the labyrinth searched in the last 10 minutes (#773), and searches the remaining gems once. Each run's one `P(e) (a) for veins and the Giant Vein:` journal line gives each gem's value and source. A second unbounded run the same game day searches again; a search that returns no price at all keeps the day's earlier ask, and a gem the run cannot search (unknown to KoLmafia or untradeable) says so in that line. Where there is no searched ask that game day (the diet and `ask.crimbo` run before the labyrinth), where 3.3 would list nothing for the gem (ask 0), or with `crimboGemAskMall = false` (no search is made), (a) is today's rule and the line says so: a gem is never valued at 0 because a search failed. With `crimboTurnSplit` on the Giant Vein keeps the split's shadow price (P6 owns it). Within a gem, veins first seen today come first, then yesterday's, farthest from 0,0 first within a day, then the rest farthest first. First-seen days are kept in `data/smm-crimbo26-giant-seen.txt`: position, day, row signature, then the misses (`missed`, `misses`, `missDay`) and `sharedStale`. A file from before the miss fields loads them empty. Seeding happens once, before the first map fetch, and `smm.crimbo.giantSeenSeeded` records it, so a seen file that later empties is not seeded again. Every Giant Vein in the map file on disk is stamped as seen the day before. With no map file on disk, or no Giant Vein in it, the first map that loads gets that stamp instead (an empty read leaves the seed for the next one). A row whose signature changes, or that the feed marks spent, is dropped and stamped again when it next appears. A position no longer on the map at all is pruned. The day's tries end on a take, on a turn spent or on the page text "already experienced a bonanza". An emptied vein opens no choice and costs no turn. Up to 150 of those are passed over in a run. A miss leaves the vein out for the rest of that game day. A miss on a second game day leaves it out until its row changes, so a transient empty page does not lose a vein for good. A miss remembered before this rule counts as one. Each take and miss logs element, distance, first-seen age and "in spentshared: yes/no"; a take also logs its gem count. The feed's `spentshared` list is written by `smmCrimboMap.js` to `smm-crimbo26-spentshared-<id>.txt`. After one night whose misses were all in it and whose take was not, `smm.crimbo.spentsharedTrusted` is set and its Giant Veins are left out too. The feed's list only grows within a day. A vein that appears at a position the list already held on the load before (read before the fetch) and still holds is a respawn, so that listing is marked stale (`sharedStale`) and does not leave the vein out; the mark clears once a load shows the position out of the list. A new vein that others emptied before this character first saw it is listed only from that load, so it is left out as usual. `false` restores 700 gems, nearest first, no stamps and no remembered misses, and three empty coordinates (or any opened choice) ending the tries. With `crimboTurnSplit` on, the split's own choice of one Giant Vein (nearest at equal value) and its rebuild limits still apply. |
| `smm.daily.crimboZeroTurnCap` | 50 | Plan v5 1.13 (#471): this many zero-turn pile and vein visits in a row, or three times as many in one run, end pile and vein visiting for the run. It is a problem stop (FAIL, the task marked failed), and the turns left go to `garbo.final`. The stop is also printed in red (`smmDaily: zero-turn ceiling: ...`), the line the runner's alert reads (#534). Giant Vein tries are counted under `crimboGiantNewest`, not here. With the ceiling on, an `unknown` position is not retried the same game day, and `smm.crimbo.unknownSeen` is written once, when the run ends. `0` restores no ceiling, the retry of an unknown position on a newer map, and a write on every note. |
| `smm.daily.crimboVeinTool` | true | Plan v5 2.3 (#471): before every vein, any infernal chisel in inventory goes to the closet (a vein would use it up for 3 gems). Then the first owned and equippable of Mer-kin digpick, 7-Foot Dwarven mattock, cyber-mattock and dwarvish war mattock is wielded, from inventory only, never the Display Case. The closet step runs after the wield, so a chisel the swap puts back in inventory is closeted too, and a worn chisel is taken off first. If a chisel is still held or worn after that (the closet or the unequip failed), the vein is not visited and the labyrinth stops for the day, because the vein would use the chisel up. The run's checkpoint outfit is put back when the labyrinth ends. The mined-vein log line names the tool, and the turns file's `tool` column records it, so the vein mean can be kept with and without one (`crimboVeinMeanYield`). Closeted chisels are sold one a store run with `crimboChiselSell`, which ships off: until then `crimbo.store` only logs what it would list. `false` mines as dressed. |
| `smm.daily.crimboVeinMeanYield` | false | Plan v5 Definitions (#471): the vein value. Each unbounded `crimbo.labyrinth` run logs `vein yield: with a tool <mean> gems over <n>, without ...; a vein is valued at <g> gems`, from the turns file's mined veins split by the `tool` column. Rows from before the column count as mined without a tool. `true` makes the split-off vein floor (2.2) value a vein at the mean of its class: with a tool when `crimboVeinTool` is on and one is owned, without otherwise. A class is used only from 30 mined veins; until then a vein is 4 gems, as with `false`. Ships off because it changes which veins clear the floor; read the logged means first. |
| `smm.daily.crimboGiantRankOrder` | false | Plan v5 2.1 (#471): "after three takes, order by whichever the log shows gives the lower looter rank". A Giant Vein pays 1,000 gems to its first looter, then 900 ... 100, so a take's rank is (1,100 - gems) / 100. The turns file's `seenAge` column records each Giant Vein row's first-seen age. Each unbounded run logs `Giant Vein looter rank: ...`: the takes on record and their mean rank. From three takes with an age, it also gives the correlation of rank with distance and with first-seen age, and which predicts a lower rank (farther, or newer). While every take has the same first-seen age (or the same distance) the two are not compared and nothing is favoured. `true` drops the newest-first stamp order and tries Giant Veins farthest first only when the log favours distance, on bounded runs too. Otherwise, and with `false`, the order stays newest first, then farthest. Ships off: three takes are a small sample. |
| `smm.daily.crimboChiselSell` | false | Plan v5 2.3 (#471): once a game day, `crimbo.store` takes one closeted infernal chisel out and lists it at the store's rolling market ask (`smmDCRollingAskFrom`: the lower of the day average and the last-20 median, raised to 90% of the mall price; none when the price block refuses it). With no ask nothing is taken out, and a read-only run only reports. `false` (the default, plan 5.4's report-only night) logs `infernal chisel: n in the closet; would take one out and list it at <ask>` and lists nothing. A chisel that could not be listed stays in inventory until the next vein closets it. |
| `smm.daily.crimboLastCallMin` | 25 | Plan v5 1.12(a) (#523), last call: on a labyrinth day the rollover buffer is this many minutes (never shorter than `rolloverBufferMin`) at every site that reads it, and `garbo.final` and `diet.finish` run `garbo <n>` for the turns that end before it, under `garbo_rolloverBuffer` = this - 5. `0` restores `rolloverBufferMin` and `garbo -<stop point>` (1.15). See **Crimbo 2026 safe finish**. |
| `smm.daily.crimboGarboMinTurns` | 40 | Plan v5 1.12(f) (#523), the ticket guard: without Dinsey access no garbo call without `nobarf` is launched for fewer turns unless the turn split priced the ticket in. `garbo.final` and `diet.finish` still run when their call reaches the stop point (the nightcap pays for the ticket); the overdrunk burn's garbo sink is skipped and the excess lapses. `0` = no guard. |
| `smm.daily.crimboLastCallNightcap` | true | #542 (superseding plan v5 2.7's 198 test, #516): wherever `diet.finish` cannot spend the adventures over its stop point sober, it asks the finish once more with `lastcall overdrunk=0 burnturns=N`, which always drinks the most efficient nightcap; `goodnight.adv.excess` burns what passes 200 overdrunk. `false` ends the day at those exits without the nightcap, as before plan 2.7 (plan 1.15). See "Always nightcap and the wineglass burn". |
| `smm.daily.crimboHotMaxHp` | 10000 | Hot rooms only with at least this maximum HP. |
| `smm.daily.crimboHotStartHp` | 3200 | A hot fight starts at full HP and at least this. |
| `smm.daily.crimboHpFloor` | 1600 | HP under this after a fight stops the day's labyrinth turns. |
| `smm.daily.crimboHealCost` | 1000 | Meat a hot fight costs in healing, in the room value. |
| `smm.daily.crimboMacro` | (empty) | The labyrinth combat macro; empty is the default. A macro with an item or an abort line is refused. |
| `smm.daily.crimboTurnSplit` | false | Kill switch (#390/#392): labyrinth/garbo turn split (`k`, `O`, `X`, `X5`, `P(e)`, veins by value; higher `crimboStopValue` overrides; `garbo.final` protects Museum turns and skips unprofitable tickets). Diet curve stale discount uses observed 2-day rate (fallback 0.25 under 20 visits). With approved sinks (`crimboApprovedSinks`), P(e) includes part (b) and live piles/veins execute in unified sequence order. Free-kill baseline follows `crimboSandwormEv` less drum machine when >20% different (2.7), and PYEC/Bag o' Tricks are fenced for `garbo nobarf`. Deferred vapor uses 4 gems/vein. Garbo's side is plan v5's G(n) with the bone term (#526); turn it on only after the check in "Crimbo 2026 turn split: G(n) and the bone term". |
| `smm.daily.crimboDietGems` | false | Kill switch: `diet` makes 10-gem store consumables (not chicken vapor) from spare gems at gem cost, never mall. Plan v5 2.7 turns it on at the P5 install (#516). |
| `smm.daily.crimboResistBoost` | false | Kill switch: once/day/element, buys one resist potion within `crimboResistBoostCap` for persistent unknown piles (<=3 revisits) and defers `resistance_short`; logs element ceiling under 51; retries reachable deferred piles then buys a +9 boost when unlocked piles beat 1.2x price and add more than price over displaced turns (reconciling interrupted buys/uses via `buying`/`bought`/`using`); caps map refresh to 1 per 50 pile visits and excludes `confirmed_dead` positions while unchanged. |
| `smm.daily.crimboStorePricing` | false | Kill switch: until the event ends (`crimboEventEnd` or `smm.crimbo.storeClosed`), holds tomorrow's 10 vapor rubies (with `crimboVapor`) and approved sink reserves; lists gems at `max(min(trailing, mall - 1), 90% mall)` when shop stock exceeds 1 day of own sales or trailing > mall, only when ask >= P(e) (3.2); logs reserves daily (3.5). |
| `smm.daily.crimboArbitrage` | false | Kill switch: `crimbo.shop.close` buys 1-, 10-, and 100-gem rows only when realisable ask clears batch P(e) by 15% after mall fee (with Museum copy exception), capped at 1/4 of 7-day daily volume (0 under 4/day; 1/day max for 1k+ rows) and persisted across reruns (3.3). |
| `smm.daily.crimboApprovedSinks` | (empty) | Approved gem sinks (`gem:item:gemCost:reserveTarget:completion\|resale`, `\|`-separated; empty until Sacha records approval in W4). Enables P(e) part (b) ordered segments (deadline fill uses trailing 7-day log daily yield average, falling back to today's collected + live map potential on Day 1), unified pile+vein sequence planning (`_smm.daily.crimboSplitPlan`), and reserve holds until event end. |
| `smm.daily.crimboPickaxeResale` | off | `crimbo.pickaxe`: `off`, `report` (reads Uncle P's page and the mall and logs what it would buy and list; no purchase request, coupon or listing) or `act`. |
| `smm.daily.crimboPickaxeFloat` | 14000000 | Most Meat the ladder ties up: today's outlay (pickaxes and coupons) plus unsold pickaxes at cost (decision D1). |
| `smm.daily.crimboTowerFight` | report | `crimbo.tower` (plan v5 2.6, D5, #515): `off`, `report` (logs and alerts what it would do for each standing tower; no fight) or `act` (fights a tower when the winnability rule passes). Sacha sets `act` after reading one report night (rule 5.4). |
| `smm.daily.crimboTowerMonsters` | One More Tower=1-Horned Demon\|Twoer=2-horned demon\|Ranged Tower=3-99-horned demon | Each tower title's guard monster, `title=monster` pairs separated by `\|`. The 2-horned demon (drops the double-ended trumpet) needs KoLmafia r29556 or later, the 3-99-horned demon (drops the d3-99) r29562 or later. A tower whose title is not listed, or whose monster KoLmafia does not know, is never fought. |
| `smm.daily.crimboTowerBuy` | report | `crimbo.towerbuy` (D5): `off`, `report` (logs the price it would pay; no purchase) or `act`. |
| `smm.daily.crimboTowerCapCeiling` | 16000000 | Most Meat `crimbo.towerbuy` pays for the demonhorn cap. |
| `smm.daily.crimboTowerTrumpetCeiling` | 9000000 | Most Meat `crimbo.towerbuy` pays for the double-ended trumpet. |
| `smm.daily.crimboPickaxeClosingNotice` | false | Set true once the game posts Crimbo's closing notice: the ladder then buys only on a day that starts with no unsold pickaxe. Since #527 the ladder also takes the notice `crimbo.notice` found or `crimboClosingNotice` dates, and `crimbo.notice` records this setting as the notice (dated the day it first sees it true). |
| `smm.daily.crimboClosingNotice` | (empty) | The game day (yyyyMMdd) of the closing notice, set by hand; it wins over the notice `crimbo.notice` keeps in `smm.crimbo.closingNotice`. Empty with no notice seen: the fallback (the close on game day 20270102, the final day 20270103). |
| `smm.daily.crimboClose` | report | `crimbo.close`'s top-up and listing: `off`, `report` (logs what it would refresh, deposit, make, buy and list; rule 5.4) or `act`. |
| `smm.daily.crimboCloseTopUpMeat` | 25000000 | The most Meat `crimbo.close` spends a game day on closing top-up copies (Pass 1 all permanent Crimbo Top-10 gaps cheapest-first, then Pass 2 #1 gaps cheapest-first; `smmSpendClosingBuy`, enforcing verified Pricegun average + 10% cap, fence, ledger start, and `meatReserve`). |
| `smm.daily.crimboShardDig` | report | `crimbo.shards` (#824): `off`, `report` (default, rule 5.4: logs the waterfall plan without digging or buying) or `act`. |
| `smm.daily.crimboShardBuffer` | 15 | Extra `shard of Helletite` copies above Museum Top 10 targeted by `crimbo.shards`. |
| `smm.daily.crimboShardTarget` | 0 | Optional manual floor for `shard of Helletite` Display Case count (`max(crimboShardTarget, goal.tenth + crimboShardBuffer)`). |
| `smm.daily.crimboShardBudget` | 50000000 | Maximum Meat `crimbo.shards` may spend in a game day across gems, Uncle P's pickaxes/coupons, and Mall pickaxes. |
| `smm.daily.crimboShardBatch` | 10 | Maximum Mall pickaxes bought per batch before digging immediately so jackpots halt further buys. |
| `smm.daily.crimboShardBuyMall` | false | Opt-in to allow Mall pickaxe buys before the final day / closing notice (automatically allowed on final day or notice). |
| `smm.daily.crimboShardMaxDigs` | 250 | Safety cap on crystal wall digs executed per game day by `crimbo.shards`. |
| `smm.daily.crimboCloseBuy` | report | D3, the account's close list (each sinner, the Hellish tattoo, the grimoires not yet read, the chicken vapor stock): `off`, `report` (rule 5.4) or `act`, which buys a row from the final day on at or under its ceiling. |
| `smm.daily.crimboCloseSinnerMax`, `crimboCloseTattooMax`, `crimboCloseGrimoireMax`, `crimboCloseVaporMax` | 0 | D3 ceilings: the most one copy of the row may cost in the mall. 0 never buys, whatever `crimboCloseBuy` says. |
| `smm.daily.crimboCloseVaporStock` | 365 | D3: chicken vapor kept for own use beyond the Museum's copies (E: 5 adventures a day after the event). From the close's first day `crimbo.store` and `crimbo.close` list no vapor below it, while `crimboCloseBuy` is not off. |
| `smm.daily.crimboEventEnd` | 20270109 | First day (yyyyMMdd) event counts as over (estimated from past Crimbos); releases vapor rubies and approved sink reserves. Also triggered when `crimbo.store` reads a complete, error-free empty shop page (`smm.crimbo.storeClosed`). Malformed dates end nothing and are logged. |
| `smm.daily.crimboSandwormEv` | 0 | Garbo sandworm EV per free kill for 2.7 baseline (0 keeps `crimboGarboFkBaseline`). |
| `smm.daily.crimboGarboExtras` | 50000 | e(n) in the split's G(n) (plan v5 Definitions, #526): what a garbo call without `nobarf` earns beyond n x VOA, all of it from 10 turns, a tenth a turn below; 50,000 refitted from the P&L (was 40,000). 0 once garbo's Barf call has started today. |
| `smm.daily.crimboBoneValue` | 3000 | b in the split's G(n) (decision D4, 2026-12-23, #526): Meat a knucklebone from garbo's Barf turns is worth. |
| `smm.daily.crimboGemHaircutPerDay` | 10 | Percent gem ask haircut/excess day (max 30%, `smm.crimbo.gemShop`). Own daily sales are the shop stock after the last `crimbo.store` run minus the stock before the next day's run, divided by the days between them. Copies sold between two runs on the same day are kept as `accrued` (a fifth field, written only while above 0; an old 4-field entry reads as 0) and added to the next day's count (#404). |
| `smm.daily.crimboResistBoostCap` | 100000 | Daily Meat cap for resist potion tests. |
| `smm.daily.halloweenBlocks` | 1000 | On Halloween, the most trick-or-treat blocks (5 adventures each) the `halloween` task does; 1,000 means no cap. 0 turns trick-or-treating off (the Halloween diet value and spend-downs too). A small cap throttles only that task: the diet still plans at the block value and the spend-downs and leftover pass still use blocks, so to stop Halloween use 0. |
| `smm.daily.halloweenGarboTurns` | 75 | On Halloween, adventures garbo keeps for its copy-target fights, Lucky embezzlers and other non-Barf turns; the rest go to blocks. |
| `smm.daily.halloweenLeftover` | true | On Halloween, `halloween.leftover` spends every adventure left after the fixed overdrunk fights on blocks. |
| `smm.daily.halt` | | Set before a run: stop after this task, then clear itself. |
| `smm.daily.applyPrefs` | true | `day.open` runs `smmPrefs apply`, so settings that `git update` brought in apply the same day. `false` only checks. |

**Day 0 settings** in `data/smm-prefs.txt`, applied by `smmPrefs apply`. They affect `dailyGrind()` too:

- `smm.TurnValue = 4500`, to match `valueOfAdventure`. Unset, the old code valued a turn at 5,000.
- `smm.IR.maxPaidTurns = 100` caps the IoTM route's paid turns.
- The six prompt answers: `sea`, `useBanishers`, `highItem`, `dolphin`, `gingerbreadItems` true, `stopForBounty` false.
- `smm.dailyGrind.beerLens = false`.
- `smm.daily.yachtzee = false` (#177), Sacha's choice of 2026-12-24.
- `smm.dailyGrind.marketShare = 0.15` (#169) and `smm.daily.fenceItems = inflammable leaf|drum machine|magical sausage casing` (#240), both Sacha's choices of 2026-12-24.
- `garbo_stashClan = 14909` (#797), Sacha's choice of 2027-01-01: allows garbo to borrow and return clan stash gear (not an `smm.daily.*` setting, so `smmdaily settings` does not list it). `smmDTGarboRunFor` and `smmdaily reset` automatically run `garbo returnstash` if `garboStashItems` retains any loan after a crash. For 1-day looping (`smmloop`), see [looping.md](looping.md).

## Not built yet

What the plan still has to build is tracked in [#168](https://github.com/sachamm/KoL/issues/168) and [#170](https://github.com/sachamm/KoL/issues/170).

Known limits of what is built:

- A grind that takes more adventures than are left is held back and says so, and `smmdaily run` picks it up later.
- "No questions": the six `dailyGrind` prompts are answered ahead of time, and the questions the run can reach in the shared scripts (the magical sausage for MP, the smut orc camp, a target with no dressup) wait a minute for an answer, then take their default (Sacha, 2026-12-11; a headless KoLmafia takes the default at once). The rest (`gbc win`'s buff cost, cancelling a platinum Guzzlr location, the Dreadsylvania gear checks, wishing for a monster) are in code no task runs. garbo can still ask its own, unless `smm.daily.garboAutoConfirm` is true.
- ASH cannot catch an `abort()`. When today's code aborts, the run stops there. `smmdaily run` picks the day up.
- The fence keeps garbo from using what is in the closet. It cannot stop garbo buying more of the same item.
- In the `plan` profile the free route skips the Sword seed and Lucky! adventures, which cost one turn each. `route.paid` picks them up later.

## November 26 operational corrections

- The default profile is **plan**. An explicitly chosen profile is respected. It leaves Oasis and champagne adventures to garbo. Explicit task overrides still apply. Both adventure values are 4,500, which six days of Barf Mountain turns support (4,592 Meat a turn in cash; see the [resource ledger](resource-ledger.md#measured-turn-value-november-2328-2026)). Whole-day loot estimates and short-run NaNs are not calibration data.
- HP is topped up once, after the last outfit change and immediately before the fight, never after an earlier outfit change (Sacha, 2026-12-11 and 2026-12-29, #783). Only fights against stat-scaling monsters (`Scale:` or stat-expression `Atk:` in KoLmafia's `attributes`, including redirected scaling wanderers such as sausage goblins and vote monsters) budget `smm.daily.healRounds` rounds of `expected_damage()` above their bounded abort floor. Non-scaling fights skip full multi-round healing and hold only their bounded abort floor plus a small hit buffer (`max(2x expected_damage, 50)` when damage > 0, typically ~251 HP on `ccs/unrestricted.ccs`, so zero Cocoons whenever HP is already >= 251), plus any explicit caller floor (FantasyRealm Putrid Swamp / Faerie Cyrkle), Slime Tube Coated in Slime opening damage, or the bounded 1,000-HP round-0 floor for a due Rufus shadow scythe boss (`smmDScythePossible` / `smmDScytheHpFloor`; across 443 Rufus boss fights from 2026-12-01 to 2027-01-01, including 72 shadow scythes, `unrestricted.ccs` won initiative 72/72 times and took 0 HP damage while uncapped Shadow Rift targets burned 114 Cocoons on 2026-12-31 and 48 on 2027-01-01). Every `abort hppercentbelow` line in `ccs/unrestricted.ccs` (including all six Shadow Rift bosses), `smmConsult.ash`, and `smmDailyCyber.ash` is paired with an `&& hpbelow <N>` cap (`<= 200`, or damage-bounded in `smmConsult`), and routine healthy-HP gates in `smmGarden`, `smmCompletion`, and `smmIotmRoute*` cap `maxhp / 3` at 1,000 HP, so large aftercore max-HP outfits do not false-abort or cast dozens of Cocoons across outfit swaps. Crimbo labyrinth room/tower starts cap their high-HP target (`smmDCLStartHpTarget`, at most `crimboHotMaxHp` = 10,000 HP for elemental rooms, 6,400 for A/N physical rooms, 3,200 for ordinary physical rooms) rather than demanding 100% of a 100,000-HP outfit. Setup and post-combat tasks do not top up HP. KoLmafia's own `hpAutoRecovery`/`mpAutoRecovery` stay off (`-0.05`) because KoLmafia's built-in recovery uses fractions of `my_maxhp()`, runs on `burn` outside adventuring, cannot distinguish stat-scaling monsters, and is bypassed by raw `visit_url` fights. Explicit fight MP reserves (including Slime Tube and Spacegate zone reserves) are checked after healing. The configured between-battle hook (`smmPreAdventure.ash`) applies the estimate to plain native adventures, including standalone runs. Known limit: a wanderer that turns up on its own (not through a redirect) is not in the estimate; the combat script's capped HP abort line is the backstop, and `smm.daily.healRounds` can be raised.
- Combat preparation runs after dressing in the automation/redirection path and in `smmPreAdventure`. It uses free MP recovery and HP skills, preserving campsite rests. Overdrunk fights top up MP from owned restorers only, through KoLmafia's recovery with NPC, mall and coinmaster buying turned off (`smmDOwnedMP`; Sacha, 2026-12-03: MP restorers are bulk-bought with vendor discounts such as sleaze jelly). Before healing, they restore enough MP for the Cocoons the HP target needs. `smm.daily.combatMpBudget` is no longer used. The consult checks rocket inventory and uses an affordable spell plan while overdrunk. It stops safely if none exists.
- `goodnight.adv` now runs the route pass, followed by separately journaled `goodnight.adv.fax`, `goodnight.adv.spinner`, `goodnight.adv.locket`, `goodnight.adv.daycare` and `goodnight.adv.excess`. Selecting the old group name selects its children; retrying a child affects only that child. An old completed parent does not mark the new children complete; their workers check actual usage counters.
- A collection exemption requires a **named unbuyable output, known cached rank gap and funded adventures**. Defaults name the ghost costume, Spacegate Research, selected FantasyRealm reward, Red Roger's reliquary and fat loot token. `smm.dailyGrind.target.<name>` overrides the item; `smm.dailyGrind.targetTurns.<name>` overrides its maximum funded paid adventures. Unknown ranks and incidental untradeable drops grant no exemption. Readiness does not fetch missing ranks.
- `smm.dailyGrind.collectionLossBudget` defaults to 450,000 Meat of forgone farming income. A collection task reserves its maximum turn cost before starting, checks remaining paid turns before the next automated fight, and settles against observed results. Interrupted work retains its reservation and original start. External/manual turns during an interruption are conservatively charged. Third-party actions bypassing both automation and the configured pre-adventure hook cannot be intercepted.
- Grind history migrates to version 3. Physical snapshots include inventory, closet, storage, shop, all equipment slots and inactive familiar equipment. Signed changes charge consumed owned inputs at opportunity value. Reusable returns are excluded unless an observed native drop establishes production. Session transactions distinguish purchase requests and acquisitions. Per-item evidence is written to `data/smm-grind-<player>-<date>-<grind>-<starting-turn>.txt`. The report separates native retained loot estimates from the complete signed inventory estimate. Neither is realized sales.
- The close report compares actual case counts with the saved opening counts. It prints confirmed added copies and threshold crossings against cached competitor rankings, without claiming fresh ranks. Resource rows include an owner and used, blocked, deliberately retained, unspent or missed outcomes. A Party attempt without counter advancement is recorded as blocked. One line, also in the journal, gives the day's unused Hugs and Kisses, Swoop like a Bat and latte throws, the steals and throws garbo uses in the Shadow Rift ([#606](https://github.com/sachamm/KoL/issues/606)). Latte throws are counted in the session log, since KoLmafia keeps no count of them.
- A nightcap and successful garbo are insufficient for completion. Required nightcap children and `goodnight` must finish, and enabled failed tasks keep the result incomplete. Only the end of a successful closing report prints `SMM_DAILY_RESULT COMPLETE`. A run clears its previous completion marker first.
- `tools/Invoke-KolDaily.ps1` is the versioned Windows runner. Install `KolDailyDiagnostics.ps1`, `KolDailyOwnership.ps1`, `KolDailyEvidence.ps1`, `KolDailyLogin.ps1`, `KolDailyPreflight.ps1` and `KolDailyRecovery.ps1` beside any copied runner (see "Crimbo 2026 reliability" below; `Invoke-KolDailyWatchdog.ps1` is the separate watchdog). Diagnostics ignore macro definitions but retain actual macro failures; a live run requires the explicit completion marker. The runner holds exclusive root/account leases before process handling, refuses an unknown Mafia process, and checks that the requested account actually logged in.
- Before `git update` the runner asks GitHub, with one unauthenticated call (`Invoke-KolDailyCiGate` in `tools/KolDailyPreflight.ps1`), for the `Repository CI` check run on the commit `main` resolves to: the gate job of the `CI` workflow, which succeeds only when every CI job passed ([#462](https://github.com/sachamm/KoL/issues/462)). Only a completed, successful result lets the update run. A failure, a run still going, no result yet, an unreadable answer or GitHub out of reach holds the whole update (sachamm/KoL, KoLUtils and the other git installs) with a warning, and the night runs the scripts already installed, as it does after a failed `git update`; it never fails toward an untested tip. `gitUpdate` in the status is then `held`, and `ciGate` in the status and both evidence records keeps the state, the reason, the commit checked (main's tip), the commit approved (only when CI passed), a link to the CI job and the installed sachamm/KoL commit before and after (read from the checkout's `.git`). KoLmafia's `git update` cannot pin a commit, so a merge in the seconds between the check and the update installs a commit the check did not see; the runner then warns that the installed commit is not the approved one. The check covers this repository only: KoLUtils is still installed at its `main`, whose pairing with this repository a separate compatibility job tests (#462). `-SkipGitUpdate` and `-NoLogin` make no request.
- Before login, the runner compiles `smmdaily.ash`, `fr.ash`, `diet.ash`, `smmPreAdventure.ash` and `smmConsult.ash` using the selected jar. FantasyRealm is called dynamically and is not compiled by verifying the main import graph alone. Five real verification-complete lines and a successful non-timeout process are required; incomplete compilation stops before account actions. `compileCheck` in the status JSON records the result.
- While Mafia is stopped, the runner borrows four automatic-login flags: global/account breakfast and Git/SVN login updates. A journal in `runlogs/daily/login-settings.json` stores only their original presence and boolean rows, never other settings or credentials. Settings are replaced atomically, restored only after the owned child terminates, and recovered before a subsequent run after a crash. Unrelated settings written by Mafia are retained. Corrupt recovery evidence stops login. The journal's root is compared with every junction resolved, so one written under `C:\Users\sacha\Projects` (a junction to `D:\Projects`) restores on the canonical D: root; a different or network root is still refused. Automatic breakfast is deferred to `mp.bootstrap`, after `day.open` records cash, receipts and case counts; a run-only deferral marker overrides a stale `breakfastCompleted` value. Failed or unconfirmed breakfast stays unfinished. Explicit breakfast performs its full actions in the [installed Mafia build](https://github.com/kolmafia/kolmafia/blob/a40009d/src/main/java/net/sourceforge/kolmafia/textui/command/BreakfastCommand.java).
- Each run has a unique ID, atomic dated status and an evidence JSON beside its log. Before login and after execution, the runner fingerprints installed ASH/JS scripts, relay code, six shipped policy tables, all seven runner files and the jar. Settings, saved passwords, sessions and other account data are excluded from that manifest. Matching game date, ascension, player and turn counters bracket one completion marker. Source changes, missing or contradictory markers, nonzero exit and failed diagnostics invalidate the review candidate. The window begins after login; other configured login hooks, manual intervention, resource reconciliation, actual earnings and Museum ranks still need separate evidence. `-Mode Plan` disables automatic breakfast and updates but still logs in and can run other configured login hooks; use the existing session for read-only inspection.
- Runner checks: `tests/kol-daily-diagnostics-tests.ps1`, `tests/kol-daily-ownership-tests.ps1`, `tests/kol-daily-evidence-tests.ps1`, `tests/kol-daily-login-tests.ps1`, `tests/kol-daily-preflight-tests.ps1`, `tests/kol-daily-recovery-tests.ps1` and `tests/kol-daily-cigate-tests.ps1`. These use fixtures and fake process APIs, without logging into an account.

The added `smmDailyReviewTest` covers combat policies, signed item changes, transaction classification, price ceilings, child selection, incomplete days and collection budgets. Offline success does not establish live unattended completion or market liquidity.

## garbo's questions

garbo asks through `userConfirmDialog`, which waits with no timeout unless `garbo_autoUserConfirm` is true (then it takes the default shown below). Read from the garbo release on Sacha's PC, 2026-12-03:

| Question | When | Default | Already settled |
| --- | --- | --- | --- |
| Use the current clan as VIP clan? | `garbo_vipClan` empty and a VIP key | yes | `garbo_vipClan=14909` in `data/smm-prefs.txt` |
| No distention / dog hair pills, continue? | a pill missing and `garbo_skipPillCheck` false | no (15 s timeout) | `garbo_skipPillCheck=true` in `data/smm-prefs.txt` |
| Ice house a fluffy bunny? | bunny banishing is worth it and `garboDisallowIceHouseNotify` unset | no | approved default: no ice-house |
| Make a drive-by shooting from a fish head for the Robortender? | a fish head turned up | yes | approved default |
| Can't find a cheap drive-by shooting, skip the Robortender? | only when the Robortender is mandatory | yes | approved default |
| Spend a pocket wish (or similar) to start a copy chain? | an untapped, profitable copy source | with auto-confirm: yes for the first `garbo_autoUserConfirm_targetInvocationsThreshold` (1) a day, then no | approved default; threshold pinned to one |
| Return stash items left from an earlier run? | items still out of a clan stash | yes | approved default |
| PirateRealm target without enough adventures | only when the copy target is the PirateRealm one | yes (switch target) | not reachable today |
| Ascension not finished / underleveled? | not liberated, under level 13 or base stats under 75 | — | not reachable in aftercore |

Sacha approved these default answers for unattended runs on 2026-12-03,
including up to one wish-like copy source a day. `smm.daily.garboAutoConfirm`
now defaults to true and is included in shared preferences; the shared
invocation threshold is explicitly one. The wrapper restores the prior
`garbo_autoUserConfirm` value on completion or failure. Future completed days
still need their actual unattended evidence.
The guarded preference application also enabled this on Tquilla's current
runtime and pinned the threshold to one, preserving ordinary manual garbo's
prompt setting. Turns, adventures, Meat and MP were unchanged. The combined
77-invocation suite passed 50 test scripts and 2,243 assertions, including
abort cleanup that restores the previous confirmation setting.

## Seen in the game

The 2026-12-01 run (the 9 PM run, then Sacha's reruns) confirmed:

- `garbo` runs plain: it spent 499 turns for 2,587,353 Meat by the journal, and bought the Dinsey ticket at 150,000. The Cinch was used to 100 of 100 by the end of the day.
- `ghostCostume` finishes once the day is past the Lights Out stop.
- A task started twice without finishing is marked failed and the day carries on (`completion.locket`).
- The overdrunk Time-Spinner step tried one Way Back in Time fight too many and left the spinner's choice open; fixed (`timeSpinnerWayBackFightsLeft`).
- The Sword of S Words stopped at 99 of 100 kills on 2026-12-05 and 2026-12-10 ([#180](https://github.com/sachamm/KoL/issues/180)). KoLmafia counted every kill and garbo stops at 100 like it should; garbo simply ran out of turns one kill short, then its overdrunk wineglass run took the Cookbookbat. Since 2026-12-11 the Time-Spinner's recent fights in `good_night_adv` take the Sword whenever its replacement loot is worth more than the familiar the outfit chose (`smmSwordBeatsFamiliar`, the IoTM route's familiar valuation and its `sword.loot` reservation). The fax fight keeps its own target's drops, as before. Tested offline only.

## Implementation files

| File | Contents |
|---|---|
| `scripts/smmdaily.ash` | The command. |
| `scripts/smmDailyCore.ash` | Settings, day key, journal, task engine. No imports, no game actions. |
| `scripts/smmDailyGate.ash` | Booking and price check, free MP. |
| `scripts/smmDailyFence.ash` | Persistent fence ownership, transfer intent and recovery. |
| `scripts/smmDailyLegacy.ash` | Today's code, one function per task. |
| `scripts/smmDailyNew.ash` | The plan profile's code for the tasks that wrapped `dailyGrind()`, with game-state done-tests. |
| `scripts/smmDailyTasks.ash` | The new tasks, the audit table, and the day's task list. |
| `scripts/smmDailyEudora.ash` | The correspondent slot: `eudora`, `eudora.late` and the item counts saved at the end of a run (#578). |
| `scripts/smmDailyWorkshed.ash` | Workshed visits in the run: the return at run start, `workshed.visit` and the warning before garbo (#611). The visit itself (return, install, harvests, ledger, stop rule) is in `scripts/smmWorksheds.ash`, which `smmUnrestricted.ash` shares. |
| `scripts/smmAsdonLoad.ash` | The Asdon load behind `workshed.visit` (#612): when it is due, the bottles it burns and the load. `scripts/smmAsdon.ash` runs it by hand; `tools/asdon-payment-check.cjs` reads the payment check from session logs. |
| `scripts/smmWorkshedGoods.ash`, `scripts/workshed.ash` | Cabinet and TakerSpace visits (#613): offers, crafts, the value of a copy, the untested rules, the comparison and the surplus listing; and the `workshed` command. |
| `scripts/smmDailyHalloween.ash` | Halloween: the block value, the turns garbo leaves, the diet's value, the spend-downs, the `halloween` and `halloween.leftover` tasks. |
| `scripts/smmDailyCrimbo.ash` | Crimbo 2026: `crimbo.vapor`, `crimbo.grimoires`, `crimbo.shop.early`, `crimbo.shop.close`, `crimbo.store` and the market rules. |
| `scripts/smmDailyCrimboLabyrinth.ash` | Crimbo 2026: `ask.crimbo`, `crimbo.labyrinth` and garbo's leave for it. |
| `scripts/smmDailyCrimboPiles.ash` | Crimbo 2026: the shared gem pile list, read once a game day and kept in `data/`. |
| `scripts/smmDailyCrimboPickaxe.ash` | Crimbo 2026: `crimbo.pickaxe`, the pickaxe ladder at Uncle P's Antiques (plan v5 3.1, #473). |
| `scripts/smmDailyCrimboTower.ash` | Crimbo 2026: `crimbo.tower` and `crimbo.towerbuy` (plan v5 2.6, D5, #515): the guard tower fight with its winnability rule, and the one-time tower drop purchase. |
| `scripts/smmDailyCrimboTammy.ash` | Crimbo 2026: `crimbo.tammy`, the daily Tammy visit, and the chrysalis guard (plan v5 3.4, #525). |
| `scripts/smmDailyCrimboCloseRules.ash` | Crimbo 2026 close (plan v5 3.6, #527): the pure rules (the notice, the fallback dates, the Dec 30 cutoff, the top-up target, the D3 rows). Imported by `smmDailyCrimbo.ash`. |
| `scripts/smmDailyCrimboClose.ash` | Crimbo 2026 close: `crimbo.notice`, `crimbo.close` and the D3 close list. |
| `scripts/smmDailyEventMuseum.ash` | Active-event daily Museum ranking refresh (`event.museum`, #785): separate displayable-item registry, epoch-scoped completion, per-item same-day resume and outage probe. |
| `scripts/smmPickaxeLedger.ash` | The ladder's own ledger: its purchases kept out of operating spend and its stock added back to the day's net. |
| `scripts/smmDailyCrimboPnl.ash` | Crimbo 2026: the close-of-day P&L. It covers the labyrinth's realised gems against the pile model and the floor, its room fights (turns, Meat, items and pickaxes, realised against modelled, #433), garbo's raw Meat, item gains and mall buys from its session-log segments (the items also on the gems' 0.7 x basis; each `buy N X for P each from ...` line is a finished purchase, as KoLmafia logs no delivery line after it, #393), and what the store made and listed. Since #393's lane B follow-up the floor is O when the turn split is on, and it adds P(e) at the close (the Museum need and the approved sinks' remaining capacity, the day's gems at full P(e)), garbo.final's and diet.finish's turn split against their spend-down, Barf and other garbo turns (garbo's value against n x VOA + e(n), with the bone term the split assumed shown beside it, #526), and the Hell gems sold since the income report's opening shop book. |
| `data/smm-crimbo26-rooms.txt` | Labyrinth place word -> room item, with the 16 Dec fights and drops. |
| `tools/crimbo26_extract.py` | Labyrinth turns and rates from session logs. |
| `tools/rift-visits.cjs` | What ended each of garbo's Shadow Rift visits, and the steals and escapes left, from session logs ([#606](https://github.com/sachamm/KoL/issues/606)). |
| `scripts/smmCompletion.ash` | The completionism phase: the checklist and the Leprecondo, Heartstone and locket sweeps. |
| `scripts/smmSweepZones.ash`, `scripts/smmSweepChoice.ash` | The locket sweep's checked zones, its way out of an unanswered choice, and the choice hook KoLmafia calls. |
| `scripts/smmLocketRefusals.ash` | The seven Hell's Bell Choir demons, the default of the completion phase's exclusion, and the locket's refusal list (`smm.completion.locketRefused`): its format, reader, the writer's helpers and rule 0's demon check (#648). |
| `scripts/smmFaxWatch.ash`, `scripts/smmFaxChat.ash` | How the fax tasks read clan chat, including what each kind of message means for the fax, and the chat script KoLmafia calls. |
| `scripts/smmHeartstone.ash` | Which Heartstone letter to steal next. Used by the phase and by the consult script. |
| `scripts/smmSpend.ash` | Gained the operating-spend figure in the budget. |

## Tests

`tests/smmdaily-tests.sh` runs a logged-out KoLmafia r29587 in `tests/.runtime` (downloaded on first use and checked against the SHA-256 in `.github/workflows/ci.yml`; it needs Java 25). Nothing logs in. Where python3 does not run, the `crimbo26_extract.py` check is skipped with a message; CI runs it. It checks that:

- `smmdaily.ash` and everything it imports compiles;
- the engine behaves: modes and profiles, run once and resume, not-ready and failed tasks, halt, dry runs, the turn limits, the journal round trip, a lost journal and an interrupted task (`tests/ash/smmDailyCoreTest.ash`);
- the arithmetic is right: the Fiesta Exits the Cinch and free rests pay for, the grind loot valued at its sale price, the last garbo run's command, the allowance, the session-log parser, operating spend, overpayment, the fence record, garbo's arguments, the audit table and the task list (`tests/ash/smmDailyGateTest.ash`);
- `smmdaily plan` prints the whole day logged out;
- the new files never call `user_confirm`;
- every function a task names exists, and every KoLmafia preference the new files read exists in r29587;
- the Day 0 settings are in `data/smm-prefs.txt` and `smm.daily.runner` is not.
- `diet.ash` compiles, plans a day logged out, keeps its price rule, budget and adventure bounds (`tests/ash/smmDietTest.ash`), and has the same default budget as `smmDailyGate.ash`.
- the completionism phase picks its targets, zones and turn budget correctly, reads a monster's middle letter, takes only letters that continue a locked Heartstone word, corrects the spelled record and KoLmafia's unlock settings from a trimmed skill page (#649), orders the Leprecondo pieces, leaves the excluded Choir demons and the locket's refusals alone and reads its refusal list (#648), and writes the skills report's lines, also for an account with nothing missing (`tests/ash/smmCompletionTest.ash`);
- the Eternity Codpiece's gems (#642): with five massive gemstones KoLmafia's maximizer puts the codpiece on for an smm item outfit with no bonus, and an empty codpiece is not worn. A Heartstone, blood cubic zirconia or Peridot of Peril held in the codpiece counts as neither worn nor wearable for the route and the completion phase, the route's equip refuses it and names the `unequip codpieceN` that frees it, and dressup keeps it out of the max string, so the maximizer does not plan to wear it. completion.read's codpiece line lists the five slots and the next step. The test runs alone in its own KoLmafia, since it adds items with `test inventory add` and fills the slots from a codpiece page it writes (`tests/ash/smmCodpieceTest.ash`);
- NPC resale respects the fourteen-day demand window, one-year stock ceiling, remaining spending budget, jelly versus pants-only profit, exact vendor rows and receipt checks, and reconciles the NPC log's pants-only charge (`tests/ash/smmNpcResaleTest.ash`). See [daily-spending.md](daily-spending.md#npc-resale-batches).
- after a whole Display Case gap is bought, the case itself holds the place: the deposit pulls closet and storage copies that close it, meets the operating keep from them first, never pulls past the place or for a paused item, and c* waits for the case; the one-time repair moves exact counts (`tests/ash/smmSpendCaseCountTest.ash`, [#591](https://github.com/sachamm/KoL/issues/591)).

- on Halloween a block is valued with garbo's model, trick-or-treating runs only when a block beats five turns, garbo leaves all but its own 75 turns, spend-downs reach the stop point, the diet gets the block value, leftover adventures buy whole blocks, and the two tasks sit right after garbo and right before `goodnight.adv.excess` (`tests/ash/smmDailyHalloweenTest.ash`).
- chicken vapor is taken the cheapest way that costs less than its 5 adventures, a sin grimoire is read only from spare copies for a skill not yet known, and both Crimbo tasks are free actions right after `deeds`; the grimoire needs a yes from `ask.crimbo`; the market rule, sales caps and listing price; room coordinates, place words, T/Q/U counts, the room model, garbo's leave and the day's budget, the macro guard, and the task order (`tests/ash/smmDailyCrimboTest.ash`). `tools/crimbo26_extract.py` is checked against `tests/fixtures/crimbo26-session-sample.txt`.
- the correspondent slot sends no switch in report, refuses an options page it does not recognise or that disagrees with KoLmafia, reads a delivery only from the day's own message with one matching item and never from a player's, otherwise measures it only against an earlier day's counts, holds a switch away from New-You while its quest is open, and drops a missed override instead of applying it late (`tests/ash/smmDailyEudoraTest.ash`). Its fixtures are written by hand around the structure of the pages saved on 2026-12-24; the New-You text is still the wiki's.
- the workshed visit scheduler puts the keeper back at run start without buying, driving or aborting, leaves a visitor whose change is already used, walks away from the workshed choices only when the game allows it, installs the keeper even when the harvest fails, keeps a visitor whose return failed guarded and its visit open, finishes an interrupted visit on its own day only, records a lost day once and applies the stop rule, and chooses the visitor in the plan's order (`tests/ash/smmDailyWorkshedTest.ash`, #611). The game is a stand-in; nothing was run on the account.
- the Asdon load is due only for Barf days with released fuel, burns kinds in order above their keep counts and never vodka, starts with one drive, finishes an interrupted load without doubling it, and stops softly on every refusal without buying (`tests/ash/smmAsdonLoadTest.ash`); the payment check tells a paid effect from an unpaid one or says how many fights it still needs (`tests/asdon-payment-check.test.cjs`, #612). The game is a stand-in.
- the cabinet and TakerSpace goods: the 700,000 rule on the plan's own examples, the craft plan, the choice of offer, the evidence each untested rule needs, the comparison and the listing quantities (`tests/ash/smmWorkshedGoodsTest.ash`, #613);
- the garden schedule takes its steps in order (held crop, missed day, rose and census, the locket fights with missing rose monsters (#596: not for a refused, excluded or already held one, nor for the ghost without an affordable spell), rock, mushroom visit behind its gate, spade, tall grass), stops at the swap cap or one unconfirmed swap without failing the day, harvests standing tall grass before the paid fights, plants the night's crop only once the fighting is over (spores until the test night passes, absence crops), follows every line of the mushroom rule (garden.md 5.2) with breakdowns off and on, uses a day pass or a loam only when approved and on hand, works a day-pass or held maze and records it by age, opens a chest only when the Black Thorn work is funded (#597), reads the size from the Mushy Center's page, leaves the route no garden action of its own, and handles the mushroom stock: breakdowns stop at the wanted size, never run before #599 question 3 is approved and stop on an unexpected result, a colossal is listed with two sales in 14 days, and only stock that closes a place is deposited (`tests/ash/smmGardenPlannerTest.ash`, #593, #595). A fake garden stands in for the game: planting returns the old packet and a fresh crop starts with a day's growth unless something was harvested today.
- the garden ledger reads a day's crop before and after, every planting and the schedule's own swaps and refusals, harvested outputs with quantities, fertilizer drops (and those after garbo's main run), copies gained and used, patches, paid fights in tall grass split at garbo's main run and those outside it after `garden.open`, the mushroom visit from the old choice lines and from the schedule's, rose fights and photos, c*, deposits and store-log sales; `close.report` marks today incomplete and rebuilds yesterday; the baseline skips days with a row or no log; the report counts level drops, missed visits with reasons and fertile days without a drop (`tests/ash/smmGardenLedgerTest.ash`, on two short hand-written logs in `tests/fixtures/sessions/SmmGarden_*.txt`).
- with a stand-in for the game, Hell's Bell Choir is silenced and confirmed before it is taken out, stops the run, garbo, the route, the overdrunk sinks and the pre-adventure script while its demon bells are on, and is a visitor only for an armed morning (`tests/ash/smmDailyWorkshedTest.ash`, `tests/ash/smmDailyChoirAbortTest.ash`, #647);
- the Choir's locket block fights the wanted demons in order with the bells confirmed and HP full before each, records refusals and caps, changes nothing when a check fails, and after every kind of stop, an abort included, leaves the bells silent and the train set in, or the bells marked when a fight is open (`tests/ash/smmDailyChoirTest.ash`, `tests/ash/smmDailyChoirAbortTest.ash`, #646).
- the Tammy visit sends one request, Tammy's URL, and never one that names the chrysalis. A lost shard, the chrysalis text, a fight or a choice stops later visits. The task runs in phase 2 with no turns and no buying. Crimbo 2026 tiny plastics are kept out of the portfolio's surplus listing and out of `crimbo.store`'s list (`tests/ash/smmDailyCrimboTammyTest.ash`). No script line outside a comment names the chrysalis action.
- a labyrinth day's end is safe: last call, garbo's soft rollover stop, the outfit, gem shop and store after last call or a failed `garbo.final`, the labyrinth after a critical exhaustion and the ticket guard (`tests/ash/smmDailySafeFinishTest.ash`, plan v5 1.12).
- on a labyrinth day the conversion and the store also run right after the labyrinth, once. A second store run the same day lists and converts nothing beyond the day's caps and keeps the same-day gem sales as accrued (`tests/ash/smmDailyStoreAfterLabTest.ash`, plan v5 1.12 d).

The tests cannot log in, so nothing that touches the game is exercised by them: the free MP restores, the fence moves, garbo and every legacy task are untested until the first live run. Start with `smmdaily plan` and `smmdaily dry`.

CI runs the suite against the KoLUtils commit pinned in `.github/workflows/ci.yml`, but the nightly run installs KoLUtils at its `main`. The `KoLUtils tip` workflow (`.github/workflows/kolutils-tip.yml`, [#462](https://github.com/sachamm/KoL/issues/462)) runs the same offline suite against KoLUtils `main`: by hand (`gh workflow run kolutils-tip.yml`) or on a `kolutils-merged` `repository_dispatch` that sachamm/KoLUtils sends after its merges. It does not gate pull requests here and is not a required check. A red run means a KoLUtils change broke a caller here, and the next night installs that change (the runner's CI check covers this repository only): fix it in either repository, then move the pin in `ci.yml` forward. To run it locally, point `SMM_KOLUTILS` at a KoLUtils `main` checkout: `SMM_KOLUTILS=<checkout> bash tests/smmdaily-tests.sh`.

## Guzzlr and Gingerbread corrections (2026-12-02)

`grindGuzzlr` now accumulates its shoes, pants and hat constraints instead of
replacing each previous addition. It preserves location requirements and
explicit exclusions, and warns before adventuring when a Guzzlr piece is absent
from the dressed outfit. Three offline cases verify accumulation, conflicts and
missing ownership.

`gbc winSprinkles` buys buff consumables only for duration not already supplied
by an active effect. A sufficient buff skips acquisition; a partially active
buff buys only the missing copies. Six offline cases cover rounding, existing
coverage, no pending turns and unknown duration. No live buff was bought to
verify this correction.

## Combat utility corrections (2026-12-02)

`buffForItemDrop` includes active Frosty, Thingfinder and Synthesis: Collection
turns when calculating how far the remaining wishes, casts and spleen can
extend them. Six boundary checks cover existing coverage and exhausted or
negative remaining resources. `idealAdvToOverdrink` no longer carries zero-valued
food and drink placeholders: its existing readiness check requires full ordinary
organs, and Stooper and daily organ changes are counted separately.

KoLUtils commit `d777e11` removes milk's redundant low-stock acquisition and
returns before any acquisition when `_milkOfMagnesiumUsed` is already true.

KoLUtils branch `codex/todo-helpers-dec02`, commit `c22c395`, fixes positive
combat-page recognition, filters unusable enabling gear before skill ranking,
and excludes `none` from the data-driven hatchling map. Its separate logged-out
suite passes 11 checks. The old cold-medicine static-map note was stale: the
current helper already extracts the offered item names from the live HTML.

The consult skips pickpocketing when every stealable item has both a guaranteed
steal and a guaranteed normal drop: stealing cannot add another copy. Exclusive
pickpocket drops, unknown rates, negative modifiers and uncapped chances retain
the attempt. Nine offline cases cover the boundary. The Big Book of Pirate
Insults is used only while at least one of the eight insults is unlearned;
Tquilla's live read found all eight learned. `runTurn` already processes
`choice_follows_fight()` after combat, so its contrary legacy note was removed.

The follow-up pass on December 2 resolves the Dart Holster's body parts from
Mafia's current dartboard, using the actual skill ID for butt or torso. An
absent part produces no command, and the last dart is retained. Five additional
consult cases cover changing boards, unwanted and absent parts and the reserve.

KoLUtils branch `codex/finish-todos-dec02` adds configurable per-copy and batch
confirmation limits to `fullAcquire` and stops its retrieval fallback after a
declined purchase. Skillbooks use Mafia's `item.skill` metadata. The free
goofball helper submits only the exact free offer and checks that an item
arrived. Tote switching protects remaining tree and shirt charges as well as
champagne. Stillsuits stay on their current familiar; an unequipped suit goes
only to an owned inactive familiar with an empty equipment slot, without
switching the active familiar. Numberology uses `skillLevel144` and rechecks the
three-adventure result after every successful cast. Yellow-ray preparation
restores only the recommended skill's MP and considers Asdon fuel only for a
recommended missile. These changes use the installed r29462 implementation and
metadata; the logged-out utility suite covers 33 cases. Live actions have not
been taken to exercise them. `smm_abs` was retained because r29462 has no native
ASH `abs(int)` overload; replacing it with one fails verification.

The utilities' `saveState` / `restoreState` stubs are now a scoped snapshot
stack. They restore the documented equipment, active familiar, goals and
automation settings, check the result and retain failed snapshots for retry.
Restoration refuses missing gear and a changed account or ascension, and
disables automatic purchases while restoring. Six logged-out cases cover nested
snapshots, missing-state and missing-gear failures, retry and goal contents;
the utility suite now has 39 cases. These are interpreter-local snapshots,
not a persistent save game or a way to undo spending and turns.

FantasyRealm now recognises a completed normal area only after both its five
kills and its removal from `_frAreasUnlocked` confirm the final choice. A
finished area skips dressing, acquiring special combat items and adventuring.
Five kills with the area still available leave its choice pending. The hour
check is active again: each unfinished route area costs an hour even when
already unlocked; completed prerequisites cost none, duplicates count once,
and a needed Bandit Crossroads unlock adds its own hour. Seven further utility
regressions cover these states (46 utility checks total). Mafia r29462's
`ChoiceControl` removes areas and decrements hours on their final choices;
the kill counter alone was insufficient.

The targeting helpers now share macro-capable combat setup. `targetMob` accepts
a macro string as well as its existing skill argument; the skill overload emits
`skill <name>;` and `none` emits nothing. Previously the skill was implicitly
converted to a bare name, which is not a cast command. Known skill commands in a
macro contribute to MP preparation, and saber rewards are submitted only at the
actual saber choice. Conditional or repeating macros may need their caller to
provide additional MP. A won fight against a non-target no longer decrements the
target kill count. Both targeting entry points select replacements from
KoLUtils' table and equip their enabling item; the table now rejects unlearned
Macrometeorite. `[tracker]` uses the intended monster's tracking state, so an
unrelated On the Trail does not disable it. The target is scoped to the call and
restored on return or abort. Ten further dressup/targeting cases pass (38 total),
and the utilities have 47 checks.

Default songs now prioritise Meat in a Meat mood and experience in a stat/XP
mood; ordinary/item moods retain Phat Loot first. This only fills unused song
slots and skips unlearned skills. Free-runaway items use the shared
`PrioritySkillRecord` selector while preserving their `ActionRecord` API. The
cost ceiling covers smoke bombs as well as parasols, fractional parasol costs
round up, and a parasol is refused after its three guaranteed daily escapes.
Eight utility cases cover the contexts, classes, prices and exhausted escapes
(55 total). `gingerGrind` was already dispatched by `gbc`'s items, quest and
sprinkles commands; the stale integration note is removed. Its argument check
now accepts the correctly spelled `sprinkles`, retaining `sprinkes` as an alias.

Tattoo consumable classification uses the native usable/potion/reusable/combat
and slot metadata plus the item's tattoo name; it covers permanent tattoo kits
and units without requesting descriptions. Temporary and avatar tattoos are
excluded. Equipment classification's old bug note is stale: the current helper
already uses native slots, verified for weapons, familiar equipment and
containers. Familiar-weight APIs now explicitly separate base XP weight from
an estimate with current modifiers, keeping both historical names compatible.
The absolute-value cleanup note is also removed after verification established
there is no imported/native `abs(int)` replacement in r29462. Seven additional
utility cases pass (62 total).

`PrioritySkillRecord` now records a required active familiar independently of
enabling gear. Recommendations and counts reject an inactive granting familiar;
the selector does not switch one implicitly. Patriotic Screech also checks its
own banish instead of the unrelated Breathe Out source. Two more utility cases
cover the prerequisite and fallback selection.

Monster total-value estimates include incremental pickpocket loot only when the
current class/equipment can steal. Pickpocket-only items are excluded from normal
combat drops, and a stolen ordinary item contributes only its chance of not
dropping on death. The model follows r29462 `MonsterData.doneWithItems`'s random
check-order integration, caps probabilities and accounts for competing drops.
Conditional, accordion and bounty steal mechanics remain unpriced. A six-argument
overload lets callers explicitly control whether to include stealing and its
bonus; the base-value helper excludes it. Nine cases cover symmetry, the one-item
limit, capped modifiers, exclusive drops and avoiding double counting (73 utility
cases total). Standalone legacy pickpocket/hugpocket reports retain their older
approximate model; these changes concern the total combat-value API.

Location outfit requirements now check the caller's exclusions, occupied slots
and hands before adding mandatory gear, reporting a conflict before adventuring.
Already requested gear is accepted without duplication. Pirate access can fall
back from blocked fledges to the owned Swashbuckling outfit, and underwater
access can use an owned helmet when the tank conflicts. An absent helmet is no
longer silently requested for acquisition. Six further outfit cases pass (44
total). The old Hollow Leg note is stale: both legacy drink helpers already use
native `inebriety_limit()`, which includes its +1 Liver Capacity. The consult
already identifies Dungeon of Doom potions in combat and skips identified ones,
so that duplicate out-of-Ronin proposal is removed.

`pr long` now chooses the slowest offered ship at quest setup and declines the
storm's extra-distance shortcut; `pr short` and the default choose the fastest.
The choice is matched by its current offered label and confirmed against
Mafia's ship-speed counter. Locked ships are never submitted by assumed option
number. The native speeds are 7/7/6/4/9 turns per leg (Frigate, Galleon, Caravel,
Clipper, Man o' War). An already selected ship cannot be changed by rerunning
the command. Seven offline menu cases cover missing, locked, remapped, slow and
fast ships. The summary also reports positive turns used and handles zero-turn
resumes. This implements the mode; no long voyage was taken for validation.

Combat round estimates recognise the common instant-kill source table instead
of treating only Free-for-All as a one-round kill. Bosses, native immunity and
the known angry-ghost exception are respected. The fallible dart bullseye keeps
its ordinary estimate. Six consult cases cover these boundaries (20 total).

The cold-resistance analysis table now reads the lotions of hotness and
spookiness's native `Effect Duration` expression, including class and reagent
bonuses. The historical stock-store note is already satisfied: the default
`smm.TurnValue` is 5,000 and Special Seasoning's minimum price uses it. The drum
machine's yellow-ray gear already checks `can_equip` before requesting it.
Dreadstopper stays after the adventure: its installed source explicitly uses
the completed fight's `lastAdventure`/`lastEncounter` to warn about Dreadsylvania
completion and exclude noncombats. Moving it before the fight would use the
previous encounter instead.

The banish audit found native source names that differ from skill names (the
ring, Asdon bumper and Patriotic Screech). KoLUtils now maps those names,
considers phylum banishes and the requested zone, includes the scrapbook and
Licorice Rope durations, and keeps rollover-only banishes active beyond 500
turns. Gingerbread's restriction now applies even when reusing sources is
allowed; its restraining order checks its own banish rather than Licorice Rope.
The bumper's estimate uses 50 fuel, while a missing eligible fuel item produces
an unavailable quote instead of division by zero. Eleven utility regressions
exercise these cases (84 total); no live banish was spent for validation.

`perAdventureCost` no longer charges two fixed 791-Meat Asdon recipes merely
because the workshed is installed. It estimates currently active driving
(37 fuel per 30 turns) and a bumper banish affecting the requested zone
(50 fuel per 30 turns), using priced eligible fuel. Its explicit-rate overload
accepts named recurring costs for other measured sources. The Oasis estimate
retains one hydration adventure per five productive combats, and positive
fractions round up. This is a sustained-combat estimate, not an exhaustive
daily purchase forecast. Unpriced or non-nutritious foods are excluded from
fuel recommendations. Four further utility cases pass (88 total).

Automated dressup now considers an owned, wearable lucky gold ring when an
airport charter or today's used day pass enables its currency drops. Existing
accessory requirements and exclusions take precedence, and unopened passes do
not imply access. The candy cane sword cane stops occupying the weapon slot
after the native daily reward flag for that location is set; the Daily Dungeon
uses its ascension flag. Locations without a corresponding limited-use flag
keep their existing behavior. The Daily Dungeon grind (`grindDailyDungeon`)
no longer names the sword in its own outfit string, which had bypassed that
check: the Dec 14–23 session logs show it equipped for every Daily Dungeon
run although `candyCaneSwordDailyDungeon` was already set for the ascension
(its option only avoids a trap for stats). The dressup rule still adds it
while the reward is unused, for example after an ascension. Seven outfit
cases cover daily and ascension exhaustion, independent locations, and
temporary/permanent airport access (51 dressup cases total).

Pickpocket-enabling dressup now requires an actually appearing monster with
pickpocket-only loot. An unknown location or ordinary stealable drops no longer
occupy a slot. Only owned, wearable enabling gear is requested; the glove and
black hole respect occupied hands, accessory space, exclusions and noncombat
outfits. DB/AT retain their natural ability. The utility's exclusive-drop test
also handles unknown exclusive rates without relying on a reserved array slot;
its legacy drop array no longer aborts on multiple exclusive drops. Four utility
cases and six outfit cases cover the selection boundaries (92 and 57 total).

`pickpocketonomics` now includes targets that appear at a currently accessible
adventure location, alongside owned locket copies. It checks access only for
zones with a relevant target and never prepares a zone, consumes an unlock or
starts an encounter. Native `can_adventure` can refresh quest state; accessibility
is a current estimate, not a guarantee of a specific next encounter. The
explicit reachable-map overload supports offline reporting and tests. Two
utility cases cover a reachable unrecorded target and an inaccessible one
(94 utility checks total).

`burnFreeUseItems` now uses an inventory-owned strange stalagmite once daily,
choosing the current class's mainstat. It never purchases or retrieves one.
Mafia r29462 identifies `_strangeStalagmiteUsed` and choice 1491's Muscle,
Mysticality and Moxie options (1, 2 and 3). The helper temporarily sets that
choice and restores the prior value even after an abort; it verifies the daily
flag, gained substats, completed choice and unchanged turn count. It has been
compiled offline; the daily reward has not been claimed for live validation.

Final follow-up checks on December 2: the complete `smmdaily-tests.sh` suite
passes with both task branches, including compilation, all ASH cases, refusal,
abort, rollover and fence scenarios. KoLUtils passes 94 logged-out checks; the
four Windows harnesses pass 43 diagnostics, 45 evidence, 37 login and 18 ownership
cases. The snapshot suite passes four cases. Runtime files and receipts remain
outside Git. Changes are committed on each repository's
`codex/finish-todos-dec02` branch; integration checkouts are unchanged. The
follow-up's attempted Museum refresh stopped before login because another
KoLmafia session was open, so there is no new live acceptance evidence.

The December 3 continuation updates `cheapestMPRegenHTML`: current NPC/mall
quotes replace the fixed 45-Meat mystery-juice price, and the seven ordinary
sources sort by nominal Meat per MP. Evaluated native restoration ranges handle
level-dependent juice; effect regeneration retains fractional averages such as
the turtle's 4.5 MP per adventure. Immediate MP and regeneration over later
adventures are labelled separately, since regeneration cannot finance an
immediate cast and may be wasted at the MP cap. Rows now close correctly.
Missing quotes and non-MP effects report unknown/n/a without division by zero.
The old Egnaro 50%-of-max-MP estimate and limited shower/latte estimates remain
separate, with access and daily uses explicitly unchecked. This is a report and
does not buy or consume anything. Seven report regressions and seven additional
KoLUtils cases pass (101 utility checks total).

The complete offline regression suite passes after this continuation, including
compilation, the report cases and all refusal/abort/rollover/fence scenarios.
Calling the actual HTML report while logged out also completes with zero max MP;
unknown quotes render as unknown/n/a. No live account action was taken.

The December 3 remaining-work pass adds `cyber.free` in phase 2, before the
route and daily deeds. It uses the native ten-fight OVERCLOCK quota in Cyberzone
1; garbo sees the same counter afterwards. Readiness requires active realm
access, sober unrestricted aftercore, OVERCLOCK(10), Torso Awareness, an owned
wearable zero-trust tanktop and no Monster Level above 0 that it can't remove. A keycode is not
consumed and the shirt is not bought. These conservative equipment requirements
match the installed garbo CyberRealm worker.

The dedicated macro throws the zero-RAM Cyber Rock against constructs and uses
ordinary combat against hackers. It has health/round limits and does not spend
grenades, banishes or replacements. The existing free recovery preparation runs
before each encounter. Every result must confirm zero paid turns and exactly
one zone-counter advance: a free fight, or the free halfway choice at 9 -> 10.
No eleventh fight or final zone-reward choice is requested. If Zone 1 cannot
finish the shared quota, the task remains incomplete rather than claiming the
other zones were cleared. Automatic purchasing is disabled during execution;
autoattack, the halfway choice and purchasing settings are restored in finally
blocks, and the old gear is restored after a resolved encounter. Offline checks
cover readiness, gear, counters, macro boundaries and registration.

For the fights the worker lowers Monster Level with what costs nothing (#567):
the mind control device goes to 0, gear that raises Monster Level comes off, and
an owned imposing pilgrim's hat, HOA regulation book, security flashlight or red
badge goes on only as far as needed. Buffs stay, because the usual leftovers
(Drescher's Annoying Noise and Pride of the Puffin) can't be shrugged. If Monster
Level would still be above 0, the task stops before a fight and says by how much.
Gear that brings wandering monsters comes off too. A free wanderer that still
turns up is fought and the next attempt goes on, up to sixteen attempts; one that
costs a turn, or an attempt without a fight, stops the worker.

No live CyberRealm fight has been taken for acceptance yet ([#156](https://github.com/sachamm/KoL/issues/156)).

**`familiar-in-the-middle wrapper` (`FITMW`, item #10964) ROI (#731):**
FITMW adds `+1` extra `1` (#11788) at the end of each CyberRealm fight.
Because `1` is freely tradeable at the `100` Meat mall minimum (2026-12-27
`mallprices.txt`), the marginal value of 10 extra `1`s across the 10 daily
`OVERCLOCK(10)` free fights is at most `1,000` Meat/day gross (avoided buy
price; `0–1,000` Meat/day net resale). Comparing acquisition costs:

- **Buy finished wrapper (#10964):** `35,872` Meat mall price → **≥35.9 days**
  gross payback. **Recommendation: skip buying.**
- **Craft at The Dedigitizer (`ROW1565`):** `64 × 1` (`6,400` Meat) +
  `16 × 0` (`1,600` Meat) + `dedigitizer schematic: familiar-in-the-middle`
  (#11802, `3,433` Meat) = **`11,433` Meat** (~3.1× cheaper than buying) →
  **≥11.4 days** gross payback when worn without displacing higher-value
  familiar equipment, plus a tradeable/displayable collection copy.
  **Recommendation:** if desired under `smm.daily` spending rules (≤50%
  daily net, ≤110% average price), **craft** rather than buy, and do not
  displace `tiny stillsuit` (which garbo equips on `Skeleton of Crimbo Past`
  during Cyberzone 1 fights for `+1 familiarSweat`/fight).

In `smmDailyCyber.ash`, `smmDCyberWithWrapper()` equips an already-owned,
wearable `familiar-in-the-middle wrapper` only when `$slot[familiar]` would
otherwise be empty (originally empty or cleared of `+ML`/wanderer gear), so
it never buys/crafts anything and never displaces `tiny stillsuit` or `-ML`
familiar gear.

KoLUtils' Beaten Up helper explicitly preserves hot-tub soaks for Coated in
Slime and other scarce cleanses. It now checks that Tongue of the Walrus is
learned and its MP is already on hand, avoiding an unavailable cast or implicit
recovery purchases. Its boolean wrapper verifies the effect is gone. This
matches the daily engine's existing conservative cure policy; no hot-tub soak
or live cure was spent for this cleanup.

KoLUtils' aftercore post-adventure routine now follows explicit Meat and item
moods with the boombox, using the native `_boomBoxSongsLeft` allowance (11 at
rollover in r29462). It changes only a mismatched active track; an absent box,
exhausted switches, an unknown mood or a silent box produces no request. Set
`smm.boombox.followMood=false` to manage tracks manually. Ten utility cases cover
these boundaries (111 utility checks total). This is a contextual farming rule,
not a claim that either song is optimal at every market price.

The Love Potion note refers to one native resource: item `Love Potion #XYZ`
grants `Tainted Love Potion`. Its modifiers depend on the cached `lovePotion`
code; zero grants positive stats and HP/MP capacity despite the effect's name.
The aftercore post-adventure helper uses only an owned zero-code copy when the
effect is absent, and verifies both consumption and the effect. Empty, malformed
or nonzero codes do not trigger use; an active effect or any buffed stat at 100
or below also prevents it, preserving FantasyRealm-style preparation. There is
no automatic removal of variable effects by name. Disable with
`smm.lovePotion.autoUseZero=false`. Ten more utility cases pass (121 total).
Both automatic use and jelly preparation respect Museum reserves and share
this policy; jelly prep no longer consumes a variable potion unconditionally.
The drum-machine worker now checks its required item drop after dressing,
so an equipment change cannot invalidate the check before the targeting call.

The raid-log utility now exposes a pure snapshot parser and walks Hobopolis
headings and logs together. Missing or empty sections cannot shift another
area's turn count, and comma-separated totals are supported. Eight regressions
raise the utility suite to 129 checks. The XPath-only proposal was retired:
Mafia's HtmlCleaner does not implement sibling axes, and the totals are prose.
The speculative `isErrorPage` optimization was also retired after review;
its small, short-circuit native substring checks have no demonstrated
performance defect that would justify a more complicated parser.

`basty` now accepts only its implemented commands (`win`, `help`, `version`,
`threshold [positive integer]`, or empty input for play). Invalid or formerly
unimplemented commands return without starting a game. `threshold` persists
`smm.basty.threshold` and returns without playing; the default remains strictly
above 1900, with the final offered game locked regardless. Score accounting
and lock confirmation use native `_bastilleCheese` and
`_bastilleLockedInScore`. Missing rigs, exhausted games, a locked score or an
unrelated active encounter prevent entry. A failed start that does not advance
`_bastilleGames` stops the outer loop, and a day/ascension change stops it too.
Twelve logged-out checks cover these command and boundary cases. The test
harness now includes Bastille's declared Choice-Override dependency and cheese
data. Leaderboard comparison remains part of [#156](https://github.com/sachamm/KoL/issues/156);
no game or potion was spent to test this change.

Legacy Bastille setup and good-night preparation now use the native locked
score and remaining games too, replacing the custom flag. They do not top up
the three buff potions after a score is locked or all games are used.

The shared `kingLiberatedScript` is now `call smmKingLiberated.ash`. This hook
records `smm.prism.epoch` as game day, ascension and player id, and takes no game
actions. Mafia invokes it after liberation; `lastKingLiberation` is only an
ascension number and is never interpreted as a date. On a matching epoch,
both Drip task readiness checks and all consumption/grinding entry points
return before spending organs, buying gear or dressing. Tomorrow, a different
ascension or a different character does not match. Nine offline checks cover
these boundaries and refusal to record while logged out. Apply shared
preferences before a future liberation to enable recording. There is no
retroactive claim about a liberation whose hook was not observed, and no
ascension was performed for this test.

The combined December 3 changes were checked after merging main's overnight
owned-MP recovery fix (PR #125): all registered ASH/JS cases, compile entry
points, production command-file abort handling, journal failures, six rollover
scenarios, forced-launch cleanup, six fence-failure scenarios and logged-out
plans passed across 69 isolated Mafia invocations. Static checks confirmed the
registered callbacks, native preferences, shared defaults and no engine
prompts or campsite rests. Git Bash stalled between JVM launches on this
Windows host; the same commands and assertions completed through a bounded
native PowerShell launcher. The diagnostics/evidence/login/ownership suites
also passed (43/45/37/18), as did four snapshot tests. KoLUtils passed 131
checks after two additional layout regressions failed before its parser fix;
the final daily and king-hook entry points compile with that utility revision.
Logs and the isolated runtimes remain outside Git. These results establish
offline behaviour, not the live acceptance or five-day milestone in [#156](https://github.com/sachamm/KoL/issues/156) and [#164](https://github.com/sachamm/KoL/issues/164).

### Bastille leaderboard modes (December 3 follow-up)

With account ownership confirmed, a turn-free inspection captured the actual
`Cheesemasters` table. The new parser reads only the first table under that
heading, checks its Player/Cheese columns and every score row, handles commas
and encoded names, and excludes yesterday's separate standings. Malformed or
unknown pages remain invalid rather than becoming an invented score of zero.
The default `smm.basty.threshold=-1` now means beat today's leader; ties and an
inferior final game are not locked. A value below -1 additionally requires the
absolute minimum score, 1 explicitly allows the last-game fallback, and values
above 1 retain the fixed-threshold/last-game policy. `basty list` reads and
prints the board without playing; `threshold` only changes or reports policy.
Automatic modes refresh the board before each game and stop before starting
when it cannot be read. Setup and inspection choices are left resolved.

Twenty-four offline checks cover parsing, all stopping modes, malformed pages,
ties, game caps and refusal without a rig. The actual new reader then confirmed
today's 2,027-cheese leader and 15 entries live, leaving five used games and
the existing 1,621 locked score unchanged. No turns, adventures or Meat were
spent, and no encounter was left open. The game-stopping scenario still needs
fresh daily games; this pass does not claim to have won a new game.

The Item Filters/Keep One note is resolved in KoLUtils' shared `saveAmount`
policy. It reads the native persisted singleton section, reserving at least one
flagged copy even for a kit or hatchling whose category normally keeps zero,
while retaining larger reserves. The parser ignores junk, memento and profitable
sections, unknown names and duplicate rows. Its file cache lasts one ASH
invocation; restart after saving changed filters. This matches the r29462
`FlaggedItems` format without pretending ASH can read unsaved in-memory edits.
Nine new offline cases bring the utility suite to 140 checks.

`burnBuffs` now checks native daily counters before dispatching the old
commands. It skips unowned daily-use items and unavailable facilities, caps
pool commands at the games remaining, fills absent pool buffs first, and casts
only learned, unused skills affordable with MP on hand. CampAway stops when a
request makes no counter progress. Lyle's sword visit requires owned wearable
gear, checks its actual reward and restores the previous weapon; an ordinary
Lyle request is skipped when already received. The Friars' familiar blessing
has moved from general familiar selection to preparation for an actual
Professor copying chain, with its native daily flag checked at both use sites.
Eight offline checks cover partial/exhausted pool budgets and logged-out
refusal. A guarded live call on Tquilla's already-used resources made zero
counter changes, spent zero turns/adventures/Meat/organs and left the weapon
unchanged. This verifies the exhausted-resource path, not every fresh-day buff
claim or a new Professor chain.

The December 3 ghost-costume pass runs before Oasis farming, so its banishers
are used before the optional farm rather than held as an estimated eight-use
reserve. Each costume phase requests the existing tracker policy: undead for
the sheet/plaid ghosts, and the actual target's phylum for the ninja. Phylum
setup now occurs in familiar dressing, when the scoped target and current
olfaction are known, and is confirmed before continuing. A missing Snapper
does not suppress mapping merely because the selector asks for a tracker.
The existing 57 dressing checks pass; new costume fights need a sober live run.

The catalogue close-out uses the same shared-credit allocation as the IoTM
route instead of buying cookie sheets unconditionally. Twenty-two offline
checks cover native rows and joint budgets. Its exhausted-credit guard also
passed live at zero credits without spending turns, adventures, Meat or MP.

Army of Toddlers now participates in charged garbage-shirt XP fights at the
existing high-XP threshold (625 monster HP). It requires the learned unused
skill, enough surplus MP after pending setup and the estimated kill, and a
safe extra round. The daily flag and native skill availability guard the cast;
looping setup macros are skipped because their MP cost is not bounded here.
The live skill description was read without casting; a fresh XP cast still
needs its combat scenario.

Combat forecasts no longer substitute one damage for zero progress, divide by
zero when the foe heals, or count a retaliation after a lethal final blow.
Timeout checks use the remaining rounds, including for modeled instant kills.
Exact fatal incoming damage fails the survival gate, and large forecasts use
floating-point multiplication. Passive healing is still uncredited without a
guaranteed model. Nineteen new cases bring the consult checks to 39; the shared
macro parsing tests bring KoLUtils to 145 checks.

Named familiar dressing now preserves compatible equipment already on that
familiar, then falls back to its native equipment only when owned and usable.
It honors a caller's explicit equipment and replaces ordinary defaults with
breathing gear underwater. Tot costume preparation uses this policy instead
of forcing a tiny rake, and requests an Eagle only when owned. Pledge and
Screech use native skill IDs with availability guards; the active citizenship
effect prevents redundant pledges. The 59 dressing, eight daily-buff and 140
daily-core checks pass against this change. New costume encounters still
require their live scenario.

The backup-camera chain now returns every confirmed target win, including
Professor copies, and the dressing wrapper subtracts that actual count. The
old recursion returned only its deepest call's count and subtracted another
fight before recursing; the wrapper then subtracted only one. A lecture now
requires room for both the current and next fight, and a completed goal
prevents further lectures while an already queued copy is still resolved.
Unlearned Recall Facts no longer makes an otherwise won backup fail.

The daily delay wrapper rechecks the chosen delay location before each new
paid fight and returns for new dressing when it changes. The Sot's guessed
nine-copy limit and unknown-location warning delay are removed. Native
backup/lecture counters, observed wins and paid turns fence no-progress loops;
a free natural target win counts as progress without inventing a spent use.
Nine offline checks cover the last-fight boundary, unavailable/unsafe
lectures, completed goals and empty requests. A fresh Professor chain and
mid-run delay change remain live acceptance scenarios.

Drum farming now carries its 234% item-drop requirement through the targeting
call. It checks after redirect dressing before entering the actual Oasis,
and again on the actual blur before setup or killing; an unrelated redirected
foe does not inherit the blur requirement. Mapped blurs receive a pre-entry
check too. Existing targeting and redirect signatures retain a zero-default
requirement through overloads. The requested drum quantity decreases only
when total owned drum-machine copies actually increase, so a won scarab or
wandering fight no longer counts as a drum. Five added boundary cases bring
the dressing/targeting suite to 64; its live redirect/blur scenario remains
part of helper acceptance.

Automatic dressing leaves the weapon type open unless a caller or required
skill constrains it; the old disabled class-based melee/ranged block is gone.
The consult's physical hit checks use native `buffed_hit_stat()`, preserving
Fist/Crab Claw bonuses and guaranteed hits. Both versions of the cosplay saber
use the highest buffed stat, including Mysticality, with native tie ordering,
rather than the class prime stat. Eight new cases bring the consult suite to
47 checks; the existing 64 dressing checks also pass.

KoLUtils bounded MP burning now applies the reserve to missing mood buffs,
facial expressions and songs, and clears/restores arbitrary `lastChanceBurn`
commands around native burning. Native-normalized target-effect suffixes are
parsed, whole cast quantities must fit, and nonstandard mood commands wait for
normal mood processing. Unlimited burning and ordinary mood execution retain
native behavior. The 173-check utility suite covers the native mood engine's
serialized trigger and budget boundaries. The first guarded live check kept
46 MP at an exact reserve and 46 MP with a reserve of 45, with no turns,
adventures, Meat or organ use, and restored mood/settings. This does not prove
whole-day buff maintenance or a successful missing-buff cast.

Debuff forecasts now record their setup rounds instead of leaving the field
at zero. Recurring reductions accrue only after that setup, starting stats
come from the actual encounter rather than unscaled database values, and an
unknown zero stat cannot cause division by zero or justify an absolute
reduction. Fractions stay within zero and one. Unlearned Noodles, Silent Knife
and Silent Slice are not promised. Hit/defense projections stop at the rounds
left in this combat; setups also leave the existing five-round kill allowance.
The survival estimate credits no uncertain healing or staggering and rejects
exact fatal damage without integer overflow. This fixes the accounting, not
the historical uncertain four-percent/66-point Weaksauce magnitude estimate.

Observed-damage continuation uses the same remaining-round budget even for a
one-hit kill; multi-round fights retain the existing half-HP margin, counting
only nonlethal retaliations. Nineteen debuff checks and 53 consult checks pass.
An actual scaling-foe debuff sequence remains live helper acceptance.

Redirection no longer uses the Smut Orc Logging Camp as an incidental fallback
or risks overwriting a ready keepsake encounter. When no delay objective is
selected, it tries `smm.redirect.fallback`, then the Oasis (ordinary drum and
scarab loot), then Noob Cave. Candidates must be reachable land zones with
100% ordinary combat; the logging camp is excluded explicitly because its
superlikely is absent from that percentage. A configured zone can have its
own special encounters, so this does not claim its ordinary combat percentage
proves every future turn's encounter. With no eligible zone, it refuses before
adventuring. Existing higher-priority delay objectives remain in force.
Seven added cases bring dressing checks to 71. A guarded live read chose the
accessible Oasis and preserved Smut Orc progress, turns, adventures, Meat,
MP and familiar; it did not spend a carrier turn.

`buffForMeatDrop(turns, maxSynthesisCostPerTurn)` now accepts an explicit
Synthesis: Greed cost ceiling. The compatibility boolean overload reads
`smm.meat.synthesisCostPerTurn` when true; an unset or zero ceiling disables
synthesis. Ordinary one-argument calls keep synthesis disabled. This ceiling
governs synthesis, not the function's other legacy buff preparation.

`smmSynthesizeWithinCost(effect, targetTurns, ceiling)` counts existing buff
duration and prices each cast's two candies plus `smm.synthesis.spleenValue`
(default zero: the caller must supply the opportunity value). It divides by
at most 30 useful requested turns, including a shorter final cast, and obeys
shared spleen reservations. Candy must already be physically in inventory,
tradeable with a usable mall quote, and above both inventory/Keep One and
Museum reserves. It follows native available-candy selection and blacklists;
it does not claim to find the cheapest possible surplus pair. All implicit
ingredient sources are disabled and restored around the exact pair cast.
Every cast confirms candy loss, added duration, one spleen and unchanged
Meat, MP, turns and adventures; a mismatch stops for inspection. Seventeen
buff checks cover the ceiling, partial-duration and spleen boundaries and
logged-out refusal. A real cast needs available unreserved spleen and candy.
The full 77-invocation run passed 2,213 assertions. The guarded live check
refused an unmet Greed request at full spleen with inventory, sourcing
settings, effect duration, MP, Meat, adventures and turns unchanged.

## Realm outcome workers (December 4)

FantasyRealm, PirateRealm, Daily Dungeon and Gingerbread have new `on`
implementations in both profiles. Their delegated adventure mechanics remain
in the existing scripts, while completion is based on actual results.
FantasyRealm needs a named new reward across all ownership containers and the
realm script's own finish flag. PirateRealm needs a new reliquary; the Daily
Dungeon needs a new token and its native done flag. Gingerbread requires the
20-encounter item-route endpoint. Required command failures remain failures,
even when a partial reward appeared. Partial grind evidence and costs are
recorded without a successful history sample. The manual leaderboard policy
for `gbc win` still applies.

A successful command or an old owned reward cannot manufacture completion.
The monolithic daily grind also stops setting FantasyRealm's done flag on a
mere return. Explicit `legacy` task overrides remain available. Twelve outcome
checks, the 142 engine checks and 62 review checks pass on current Mafia.
Live realm/voyage acceptance is still required separately.

## Measured forced-noncombat selection (December 4)

After explicit `smm.forcedNC.targets`, remaining Fiesta Exits can choose the
best accessible measured target. Set `smm.forcedNC.valuesFile` to a local Mafia
data file. Tab-separated rows contain, in order: stable identifier, location,
choice number, option, daily limit, full-chain net Meat-equivalent value,
measurement time (Unix seconds), and evidence reference. The value must include
setup/carrier/paid-turn costs and the complete reward sequence, not one nominal
choice prize. No example measurement is shipped as if it were real evidence.

The comparable Rift benchmark requires `smm.forcedNC.shadowValue`,
`smm.forcedNC.shadowMeasuredAt` and `smm.forcedNC.shadowEvidence`.
`smm.forcedNC.valueMaxAgeDays` defaults to 30 (at most 365). Missing, stale,
future or unlabeled measurements, exhausted/failed targets and inaccessible
zones cannot override the Rift. Equal values retain it. Usage keys use the
stable identifier, so sorting a file cannot reset the daily limit.

The launch checks sobriety, adventure holds, HP/Beaten Up, Lucky and pending
forces before preparing Cinch. It restores the choice setting and requires the
requested choice and option. A mismatch stops further allocation to that target
for the day. Eleven selection checks plus 56 force-boundary checks pass offline.
Spikes and Avalanches retain their existing route: a Fiesta measurement does
not establish the value of their different carrier costs. No live cast, rest
or choice was used to supply the missing measurements.

## December 4 offline verification

All five entry points compile and all 52 main fixtures pass on KoLmafia
r29502 with Java 25 and on pinned r29462. Current Mafia also passes the 20
expected-abort/interruption cases: inactive guarded execution, cross-language
retrieval/crafting abort cleanup, command-file continuation, journal failures,
six rollover boundaries, forced-launch cleanup, and six persistent-fence
failures. Static callback, native-preference, prompt, rest, shared-setting and
diet-budget checks pass.

Windows diagnostics pass 43 cases, exclusive ownership 18 checks, run evidence
45 checks, login guards 37 checks, and the snapshot suite four Node tests.
KoLUtils passes 217 mechanics checks on both revisions. This verifies code and
isolated fixtures, not live acceptance or realised profit. No game account was
logged in or used. Both repositories' changes must be integrated together;
these checks used the matching KoLUtils task branch. Residual work and live
acceptance are tracked in [GitHub issues](https://github.com/sachamm/KoL/issues).

## Combat-carried measured targets (December 4)

Spikolodon spikes and McHugeLarge Avalanches now compare destinations after a
confirmed launch using source/carrier-specific evidence. The six independent
prefixes are `smm.forcedNC.<spikes|avalanche>.<free|kill|paid>.`; each supplies
`valuesFile`, `shadowValue`, `shadowMeasuredAt` and `shadowEvidence`. The file
uses the existing measured-Fiesta schema. Free carriers additionally require
`carrierKey` to match `forcedNcCarrierKey(ar)` exactly. Fiesta data is never
implicitly reused for these combat carriers. Measurements include the actual
carrier's setup, combat, paid turn/kill opportunity and complete reward chain
for both the alternative and Rift baseline. A missing or stale comparison
retains the established Rift follow-up; no new measurement is fabricated.

All alternatives share stable daily target IDs/limits and refusal history.
The common consumer now enters the exact zone with its target choice held for
manual selection by the worker, verifies the choice and offered option on that
new page, then checks completion and that the pending force was consumed.
Another choice, combat or stale `last_choice` is not a success. Choice settings
and scripts restore on every exit. A mismatch prevents further allocation.
The current offline decision fixture passes 56 checks (including strict integer
timestamp/age/skew parsing, whitespace-trimmed and delimiter-free evidence,
baseline-to-candidate comparability skew via `smm.forcedNC.maxSkewDays`
defaulting to `min(maxAgeDays, 7)`, normalized Fiesta-to-carrier `valuesFile`
isolation, empty `|0|0|0` `carrierKey` refusal, and negative-counter
fail-closed handling), and the existing carrier failure/reselection fixture
passes 62.

For offline validation and comparison of observed full-chain records,
`tools/compare-forced-nc.cjs` ingests per-profile JSON measurements (explicitly
breaking down `grossRewardMeat`, `setupCostMeat`, `carrierTurnCostMeat`,
`failedAttemptRiskMeat`, optional `otherCostMeat`, and `sampleCount`), verifies
completeness, freshness, skew, paid-carrier turn cost inclusion, free-carrier
`carrierKey` matching, TSV-delimiter safety, and normalized cross-profile
`valuesFile` isolation, reports exact per-profile net deltas against the Shadow
Rift baseline, and validates or emits KoLmafia `file_to_map` TSV rows
(`tests/smmForcedNcCompare-tests.cjs`, 12 Node tests). No live measurements are
fabricated. Remaining live gates: fresh, comparable full-chain account
observations for Fiesta Exits and any combat-carried profile
(`spikes`/`avalanche` × `free`/`kill`/`paid`) before overriding the established
Shadow Rift route.

The December 4 legacy review removes the invented 400% item/Meat outfit floor
from paid vote-monster valuation. It uses actual equipped modifiers and excludes
unmodeled conditional drops, so a guessed future outfit cannot authorize a paid
redirect. Existing free-vote and explicit collection-target policies remain.
LOV preparation now checks the actual active pasta thrall, requires a successful
dismissal and verifies it is gone before constructing the puzzle outfit.

Combat refreshes the current fight before recording the original attack/defense
used by its debuff model. A changed or finished fight refuses automation. This
fixes the old ordering where a later refresh corrected Mafia's live stats but
left the saved original baseline stale. Redundant refreshes before the first
debuff and an unreachable duplicate lice block were removed. Earlier combat
history is not added to the new damage sample. The entrypoint compiles and the
existing combat (62) and dressup (71) fixtures pass; real encounter acceptance
remains separate.

The Oasis grind now compares a temporary owned pro-skateboard outfit for its
scarab target. It prices two copies at the next quantity tiers (rather than
pretending uncapped item-drop percentage), includes native McTwist's temporary
75% item modifier, and preserves the original familiar, defensive/attack
capacity, ML and combat rate. It keeps the swap only for a positive gain above
`mcTwistMinGain` (50 by default). A targeted, game-epoch-scoped combat intent
preserves the use on redirected non-targets; the skill also checks copyability
and the new shared `skateboard.duplicate` pool. Gear, automated outfit settings
and prior intent restore on clean completion or refusal. No extra fight is
scheduled. The native flag remains the consumption receipt.

Sources are native `FightRequest` skill 7447 and the upstream garbo duplicate
valuation/macro. The forces fixture passes 59 checks, Peridot 20, and utilities
261; the new cases cover capped drops, negative modifiers, logged-out refusal
and the common resource mapping. This does not establish live duplicate receipt
acceptance.

The Neverending Party task now uses separate required prep and party commands
and verifies the native ten-free-encounter endpoint. A failed command, regressed
counter, early return, blocked reason, pending encounter or defeat leaves the
task incomplete in the daily journal. It no longer ignores the delegated
command's return value. Existing closed-quest/access readiness policy remains;
this worker does not claim that an already-closed party can be reopened. The
realm/workshed/party fixture passes 24 checks and task registration 702. The
December live days settled the hand-in and DJ timing (see "nep pacing" below).

## Observed grind endpoints (December 4)

The default task profile now checks the native endpoints of beer-lens farming,
ghost-costume acquisition, Spacegate, the Drip, champagne charges and both
science fights. Returning from a legacy farming function is insufficient:
remaining energy, juice or charges keeps the task incomplete; collection work
requires a new reward. The existing policies remain available in explicit
legacy mode. Bounty is a checked report command, so it no longer reserves 20
paid turns for a report; the configured stop-for-bounty policy still stops.
Dolphin readiness separates a disabled or uneconomic retrieval from an attempted
retrieval, which must produce its waiting item and clear the native pending
item. Science clears its spikes intent even after failure.

Spacegate terminal reads now require the native energy line or the native
undialed seven-dial form. Access errors and partial pages abort rather than
inventing either a full battery or exhaustion from cached coordinates.
`SpacegateManager` and its native terminal fixtures provide the page formats.
The realm/outcome fixture passes 40 checks and the gate fixture 702; the Utils
fixture passes 277. These are offline endpoint checks, not live acceptance.
## Incidental Lucky redirects (December 4)

An existing Lucky effect now compares the four supported simple item rewards
already used by Heartstone: three stone wool, black picnic basket,
poltergeist-in-the-jar-o or Dogsgotnonoz pills. Locked destinations are excluded;
the shared route valuation accounts for stock, sale limits and Museum copies.
Explicit Oasis work without Ultrahydrated keeps its hydration setup. Otherwise
the best positively valued supported reward wins, with reachable Oasis as the
fallback when prices are unknown. This does not value hypothetical future
Oasis turns or expand the historical economics table's conditional rewards.
The 72-case dressup fixture includes logged-out refusal; the Utils fixture
passes 285 checks including eight destination/quantity cases.
Mummery preparation now lets the native command open its own menu, verifies the
native costume use and exact familiar modifier, and restores the original
familiar even after a failed preparation. Already spent costumes keep their
existing destinations; unavailable familiars are skipped. No HP/Mysticality
utility was invented to replace the established familiar assignments. Native
`MummeryCommand`/`MummeryRequest` define the seven costumes and receipt format.
The updated outcome fixture passes 47 checks; the Utils fixture passes 292.
## Integration of the two December 4 code passes

The task registry combines the newer main-branch workers with the stricter
realm/grind receipt workers. The plan profile has implementations for all
registered task families, while explicit legacy mode remains available. Fishing,
breakfast, deeds and nightcap workers from `smmDailyNew.ash` are retained; shared
realm/grind workers live in `smmDailyRealms.ash` rather than being defined twice.
Spacegate rejects malformed/sentinel energy as well as unreadable pages. Diet
organ holds are subtracted once after gear capacity, including explicit organ
forecasts. Workshed completion is verified by the measured owned-workshed
worker; a train-only done-test cannot skip a profitable alternative.

The upstream no-buy fence and audit warning policy are preserved. Cooperative
explicit acquisitions also refuse while that fence is active; plain garbo still
clears its cooperative adapters. Existing evidence remains recorded when price
warnings allow the day to continue. No installation or game actions are part of
this source integration.
### Owned recovery and implicit acquisition (December 4)

Repository MP recovery now enters `smmRestoreMP`; the daily runner scopes it to
configured, physically owned, wholly unreserved consumable restorers. Automatic
sourcing, rests, reusable daily services, unknown recovery scripts and purchase
scripts cannot silently extend that grant. The explicit overdrunk fallback uses
`smmRestoreOwnedMP`. The known sausage hook requires spare finished inventory,
uses the configured threshold/target for zero requests, and declines HP requests
so native fallback remains available. Successful recovery requires observed MP
with no cash or adventure loss. Scoped preferences restore in finally.

The daily cast callback prepares each cast separately, checks the current cost
and other owners' MP, refuses unmodeled Meat fees, and uses the owned recovery
boundary before dispatch. Per-cast checks also cover escalating libram costs.
Plain garbo clears this callback alongside the purchase/crafting callbacks and
restores all three afterward. Legacy healing skips already-sufficient HP, plans
only missing healing, and checks affordability and HP progress on each cast.

Cooperative native consumption now requires finished inventory acquired through
the purchase callback before use/eat/drink/overdrink/chew. A refusal cannot fall
through to native sourcing. Sausages cost one `food.sausage` daily use even at
zero fullness; diet planning/execution and recovery respect other owners' holds.
These boundaries cover cooperative repository calls, not independent scripts,
server URLs or every native action. No live account actions were performed.

Logged-out r29502 checks passed all 57 fixtures (2,620 assertions), 20 interruption
and failure cases, and static callback/prompt/rest/settings/budget checks. The
KoLUtils fixture passed 416 checks on both r29462 and r29502.

The native MP follow-up adds an owned Oscus soda to free recovery when at least
250 MP is missing. Bat rests, nuns, License to Chill and eternal car battery
selection now preserve other owners' daily-charge holds. The bat-wing worker
restores its previous back item in finally, including failed casts and changed
epochs, and stops if equipment cannot be reconciled. Native setup planning can
compare bat/nuns/soda combinations at explicit opportunity prices. The utility
fixture passes 441 checks on both supported revisions.

Display Case utility checks now cover every transfer command's dry-run dispatch,
eligible owned stock, locked storage, operating reserves and observed partial
receipts. Cincho refill checks cover failed/stalled rests, held free rests and
Cinch, changed epochs, equipment loss and unexpected cash/turn costs. These are
logged-out fixtures; live acceptance and the demonstrated score are unchanged.

The final offline pass includes 58 main fixtures on r29462/r29502 and 20
interruption/failure cases on r29502. The final Display Case fixture has 27
checks, KoLUtils has 462 checks on each revision, and all seven changed standalone
script roots compile on each revision. No live account actions were used.

## Daily endpoint and offline helper corrections

General daily cleanup applies the existing narrowly scoped MP-only Beaten Up
cure before evaluating a task endpoint. Choice 855 restores in finally.

Party food and booze quests now defer hand-in until the last free encounter,
and stop at the free-turn limit if reaching the hand-in would require paid
turns. The fixture covers an early eight-to-nine closure and the stop at ten.
The stop at ten ran live on December 8 and 23 (#158).

Tattoo discovery skips absent native coinmaster sellers instead of passing
none to native recipe lookup; explicit leaf/TakerSpace recipes remain intact.
Discovery does not imply a tattoo claim or trophy purchase.

KoLUtils checks food/spleen capacity and cooperative finished inventory before
optional milk/Ode preparation, then rechecks capacity, reservations, inventory
and epoch before consumption. Native food capacity remains authoritative.

The jelly helper uses independent glove and meteor macro stages: the finish
stage cannot replay spent glove replacements when meteors are unavailable.
Zero-turn targets require a fresh available free finisher and enough MP for
all planned extractions, replacements and the kill before opening an encounter.
Missing finishers never generate ordinary-attack fallbacks. The realm fixture
covers exhausted sources, native/quoted MP floors and the thirteen-replacement
bound. These jelly changes have offline coverage only.

All 58 main fixtures pass offline on r29462 and r29508 with the companion
KoLUtils consumption fix. KoLUtils passes 470 mechanics checks on both revisions.
The 20 interruption/failure cases and static checks passed on r29508 before
the final jelly-only change.

The December 5 follow-up passes all 58 main fixtures and 20 interruption cases
with the pending closed-party, spending-warning and familiar-gear corrections
integrated. The diagnostics fixture passes 46 cases. KoLUtils passes 493
mechanics checks on r29462/r29508: MP setup uses guaranteed soda/battery rolls
and an owned, priced License to Chill within a seventeen-choice bounded model.
Live route discovery also exposed and fixed the Skeleton shop's exit label;
its guarded retry and subsequent overdrunk plan completed without resource
spending. These checks do not establish a new unattended full day.

The next guarded overdrunk free pass confirmed 30 Display Case transfers,
435 copies total, with zero failed workers. Turns stayed at 1,483,273,
adventures at 5, Meat at 91,660,566 and MP at 534. The route left no pending
outfit or active lock. These are transfers of owned stock, not production
income or verified Museum rank improvements.

The historical mumming review found integer division in the Optimistic Candle
threshold. At 20 of 30 charges it evaluated progress as zero; fractional
division now applies the configured familiar-pursuit threshold. The full daily
entrypoint compiles and all 17 daily-buff fixture checks pass. Native division
was reproduced logged out before changing the expression. The choice of
additional HP/Mysticality costume targets still needs a concrete benefit.

Native `git sync` also exposed removed GitHub SVN dependency URLs. The
declarations now use the upstream default-branch Git manifests. Both installed
repositories synced successfully logged out, without an SVN lookup. Bastille's
default-branch script matches the previously installed Release-branch script;
its current dependency file uses Git for Choice-Override.

### Final garbo can finish at zero

The December 5 journal records `garbo.final` starting with ten adventures,
returning cleanly after spending ten, and ending at zero. Because that task
had no done-test, the engine's generic exhausted-grind rule kept it open.
It now has an explicit endpoint: native garbo completion, no
active encounter, and adventures at or below the diet's stop point.
An early return above that point stays unfinished. The engine's conservative
rule for other grinds is unchanged. Six regression cases cover the endpoint
and the registered task's use of it.

All 58 main fixtures and 20 interruption checks pass with the endpoint fix;
the gate fixture now has 801 checks. The original zero-adventure receipt was
archived outside Git. A guarded, operator-assisted reconciliation validated
its exact BEGIN 116 / END 119, successful `garbo` command, zero-adventure
endpoint, current native completion and absence of a paid hold or encounter,
then appended a durable explanatory checkpoint. It did not repeat gameplay.

The following close reported `SMM_DAILY_RESULT COMPLETE`, retained the
7,264-Meat spending warning, and preserved 1,483,273 turns, 5 adventures,
91,660,566 Meat and 534 MP. Ownership and login hooks were restored on exit.
This assisted continuation is not one of the five unattended acceptance days.

### Audit value calibration guards and offline tooling

`smmDTPoolUnitValue` and `smmDTPoolProblem` (`scripts/smmDailyTasks.ash`) now
fail closed when an item quote is missing, zero or out of bounds, when the
Shadow Rift benchmark (`smm.forcedNC.riftValue`) is non-positive or out of
bounds, or when a `force/N` divisor is invalid: unmeasured or unquoted pools
stay explicitly unvalued instead of reporting `0 Meat unspent`. In `smmDTAudit`,
`smmAuditGuardMarginal` (`scripts/smmAuditCalibration.ash`) forces shared-pool
marginal deltas to `unknown` whenever `smmIRGenerate()` pruned candidates
(`smmIRCandidatesPruned`) or did not establish an optimal baseline.

For offline calibration against observed section 7 measurements without
mutating live preferences or fabricating values:

- `scripts/smmAuditCalibration.ash` provides pure read-only freshness,
  bounds and calibration-delta helpers (`smmAuditCalibrate`,
  `smmAuditCalibrationFresh`, `smmAuditGuardMarginal`).
- `resources marginal-values-offline <file.txt> <resources.txt> <holds-or-dash> <owner> <turn-value> [collection-Meat-budget]` evaluates reoptimized marginal deltas against supplied offline snapshots.
- `node tools/audit-calibration.cjs <calibration.json> [--now <epoch|iso>] [--max-age-days <n>] [--min-samples <n>] [--drift-pct <n>] [--turn-values <a,b,c>] [--rift-values <a,b>] [--json]` computes observed-vs-modeled deltas, diagnoses missing/stale/under-sampled/bounded entries, and runs sensitivity sweeps for sign flips.

Covered offline in `tests/ash/smmAuditCalibrationTest.ash` and
`tests/audit-calibration.test.cjs`. Remaining live gates: section 7 account
measurements (realised sales volume and liquidation proceeds, buff/setup turn
costs, carrier/replacement chain costs, forced-choice full-chain returns, and
live garbo phase samples) remain required before updating modeled account
values.

## Crimbo 2026 reliability (issue #391, plan #390 lane A, PR-A1)

Plan items 1.1, 1.2, 1.4, 1.8, 1.10 and 1.11. Built and tested offline only;
nothing here has run against the account yet.

**Runner preflight (1.1).** On 2026-12-21 the runner launched KoLmafia from
`C:\Users\sacha\Projects\...`, a junction to `D:\Projects`. KoLmafia printed
`Local Directory is D:\Projects\runtime\kol\mafia` (it resolves its own root)
and then refused to create that day's journal as "not within KoLmafia's
directories", because it compared the new file's plain path with the resolved
root. The runner now resolves `-MafiaRoot` through every junction and symbolic
link (`Resolve-KolDailyCanonicalPath` in `tools/KolDailyPreflight.ps1`) and
launches KoLmafia from the result, with a warning when the two differ. After
the jar update and before the git update, the compile check and any login, a
logged-out KoLmafia writes `data\smm-preflight-<runId>.txt` with `map_to_file`,
reads it back and prints `SMM_DAILY_PREFLIGHT WRITE_OK`. The runner then checks
that the file exists under the canonical root and deletes it. A timeout, a
missing or different Local Directory (`ROOT_MISMATCH`), a refused write
(`WRITE_FAILED`, quoting KoLmafia's reason), a different read-back
(`READBACK_FAILED`), a missing file (`PROBE_MISSING`) or a probe it cannot
delete (`CLEANUP_FAILED`) stops the run before
login. `preflight`, `requestedRoot`, `canonicalRoot` and `localDirectory` are
in the status JSON. The 2026-12-21 refusal was reproduced in a scratch root
through a junction (`WRITE_FAILED`), and the new runner passed the same scratch
root given by its junction path.

**Journal writes (1.2).** A journal write that KoLmafia refuses is tried three
times, a second apart ("could not write data/<file> (attempt N of 3); trying
again."). If all three fail the run halts with the new `IO` halt kind, the
highest rank, and prints `SMM_DAILY_HALT_IO file=data/<file>`. The runner
reports that line with the canonical path and KoLmafia's Local Directory. Its
bounded resume does not rerun an `IO` halt, and no emergency rollover dressup
follows one. The labyrinth log write (`smmDCLWrite`) now checks `map_to_file`
and stops the labyrinth softly when it fails.

**Crimbo day order (1.4).** On a labyrinth day (`smm.daily.crimboFirst` true,
`crimbo.labyrinth` pending, a labyrinth location known, `_smm.daily.crimboTrial`
true, no `_smm.daily.crimboStop`), the turn-spending tasks of the `grinds` and
`completion` phases — except `fishing`, which stays ahead so yesterday's
expiring Fishy turns are spent before the labyrinth's paid turns tick the
effect down — run after `crimbo.labyrinth` instead of before it. `plan`
and `dry` show "(after crimbo.labyrinth today)", and the journal records
"Crimbo day order: now running ...". The labyrinth leaves the turns those tasks
need: its budget keeps the larger of `garboLeaveTurns` and the deferred tasks'
protected turns (`smmDLeaveTurnsNow`, hooks `smmDHookDeferredAfter` and
`smmDHookProtectedTurns`): the Museum turns needed to admit ready Museum grinds
while `museumTurns` remains (up to `rem - 1 + maxNeed`, so a grind whose need
exceeds the remaining cap still passes the turn gate), each other ready
deferred grind's need (champagne or dolphin, for one), what is left of `completionTurns` when a
completion fight is due, garbo's keep and `garboLeaveTurns`
(`smmDTProtectedTurnsNow`, worked out once a turn, so a task that becomes ready
or unavailable counts from the next turn). Without `crimboFirst` every task keeps its place:
garbo then barfs before the labyrinth and keeps only `crimboGarboTurns`, which
does not hold the moved tasks' turns. If the labyrinth loses its last target
before garbo (`crimbo.freekills` refreshed the map, or its last room closed),
garbo runs without `nobarf` but still leaves at least the moved tasks'
protected turns (`smmDTGarboLeaveFrom`). The tasks a run moves are recorded for the
day (`_smm.daily.deferredTasks`): while one is still pending, its turns stay
protected even after a labyrinth stop has ended the order, for the labyrinth's
reserve and for garbo. A ready grind with no declared need counts one adventure,
so it still passes the turn gate. Deferred tasks run right after the labyrinth's place
in the order, whether it finished, stopped or failed. An abort still ends the
KoLmafia command, and the runner's bounded resume starts `smmdaily run` again:
a grind that aborts after the labyrinth, or the labyrinth itself, is marked
failed after two starts and the day goes on; an aborting labyrinth holds its
grinds until then (both in `tests/ash/smmDailyAbortResumeTest.ash`).

**Heal shortfalls (#378 follow-up).** `forced.nc` was a critical task. When it
stopped because the pre-fight heal fell short, that no longer exhausted the day as
`CRITICAL_EXHAUSTED`: the task was skipped for the day like a non-critical one.

**Critical tasks (#419).** Two failed starts of a critical task send the rest
of the run to teardown (`CRITICAL_EXHAUSTED`). The critical tasks are `day.open`,
`mp.bootstrap`, `diet`, `garbo`, `diet.turngen`, `garbo.final`, `diet.finish`
and the critical teardown tasks (`goodnight`, `close.unfence`, `close.book`,
`close.report`). Since #523 `close.outfit`, `crimbo.shop.close` and
`crimbo.store` are teardown tasks too, and on a labyrinth day some exhaustions
keep the labyrinth and the finish (**Crimbo 2026 safe finish** below). Sacha decided on 2026-12-23 that `forced.nc` and
`breakfast.second` are ordinary tasks: garbo needs neither, so two failures skip
only that task for the day and the run goes on to the diet, garbo and the
nightcap. `mp.bootstrap` stays critical, but a breakfast summon it cannot
confirm is a shortfall that keeps it open and costs no attempt.

**nep basement (#381).** The NEP woots choice sends the party to the basement
only when an electronics kit is held, and otherwise fights. Choice 1328 is never
left open: the script leaves it with the lowest option offered after the
adventure and in its `finally` (the 2026-12-19 run stopped on "Choice option
1328/4 is not available"). NEP tracks its own writes to choice settings (1324 to 1328) in
`smm.nep.savedChoices` (persistent across rollover) and restores only those
whose value still matches what it wrote, preserving external edits.

**nep hand-in purchase (#454).** The snack and booze items are bought only when
the hand-in is the next encounter: the last free encounter, with KoLmafia's
`encountersUntilNEPChoice` at 0 (`nepHandInNow`). Before, they were bought as
soon as the item was known, and on a normal day the hand-in never came (the
noncombat is the eighth encounter). A refused or short buy now fights at the
noncombat instead of aborting with free fights unused (`nepHandInReady`).

**nep item options, megawoots and the declined quest (#455).** The dress
(1325/5) and the gas can (1326/5) are set only with the item held, like the kit.
`nepLeaveOpenChoice` and `smmDLeaveKnownChoice` now leave all of 1324 to 1328 by
the lowest option offered; 1324 is left through a room, never by option 5 (a
fight). The normal-mode megawoots quest is paced to the free fights: the
cosmetic football goes on until one football fight has been measured
(`_smm.nep.wootsLastGain`), then comes off while football fights from the next
one on would still reach 100 by the last free fight (`nepWootsHold`). The kit is
sent for only when the fights would fall short and its 20 megawoots close the
gap, and is bought only when the noncombat is next (`nepWootsWantsBoost`). After
the free fights at most one paid fight runs, and only when the measured gain
finishes the quest (`nepWootsMayDispatch`). Hard mode keeps its old flow.
`nepGetQuest` asks for the quest on at most two visits and not at all once it
was declined (`_questPartyFair` is `""`). The pacing has offline tests only; the
megawoots a fight adds are read from the quest log, and no live woots day has
confirmed it.

**nep pacing, accepted as best effort (#158, Sacha, 2026-12-24).** A free snack
or booze hand-in can't happen on a normal day: the noncombat on the eighth
encounter is spent learning the item, and the next one is the sixteenth. Those
days stop at ten free fights without a favor. The DJ and trash quests finish
early whatever the pacing does: DJ fights pay the 1,000 cap even when dressed for
items (four or five free fights lost on December 12 and 18), and trash days lose
three or four. Both quests are still taken, because each one gives a Neverending
Party favor for the Display Case.

**garbo arguments (1.8).** `smm.daily.garboArgs` refuses `nobarf`.

**`smmdaily decisions` (1.10).** Read-only report of what the run would decide
and why; see Commands. The turn-value figures from lane B (#392) show as "not built yet" until they land; PR-A2 added the kill-switch list and
the map state. Pricegun prices and Museum rankings come from their local caches
only (Pricegun context `cacheonly`, printed first, and
`smmMuseumSetCacheOnly(true)`), so the report sends no Pricegun or Museum lookup
request, spends none of either daily allowance, and writes neither preferences
nor the ranking cache; an uncached Pricegun price or Museum ranking reads as
unavailable (conservatively). The store and vapor sections read KoLmafia's
cached mall price (`historical_price`). The valuation readers it shares with the
tasks still call KoLmafia's `mall_price`, which searches the mall when its cache
is stale, as a dry run does.
`tests/ash/smmDailyDecisionsReadOnlyTest.ash` runs the real command alone in
its own logged-out KoLmafia: no preference may change, and
`tests/smmdaily-tests.sh` lists every file written after the test's marker
(KoLmafia's own exit writes, `GLOBAL_prefs.txt`, `data/itemflags.txt` and the
session log, aside).

**Runner under change control (1.11).** The installed runner in
`runtime\kol\daily` had drifted from `tools/`. It had the 2026-12-20 D: path
defaults and ran `Close-KolMafia.ps1` before the leases, but lacked the bounded
resume chain (#269), `git sync` and the `smmConsult.ash` compile check. `tools/`
now has the D: defaults and everything the installed copy lacked. It does not
run `Close-KolMafia.ps1`: that closed every KoLmafia before taking the leases,
whatever its root, and its logs show it force-stopping other worktrees'
headless test runs (pre-review P1/P2). Instead, once both leases are held,
`Stop-Mafia` closes this root's KoLmafia only. With `-DuseCWDasROOT=true`,
which KoLmafia honours over any jar path, a process's root is its working
directory, even for an absolute jar shared with another worktree; the
runner's `-Dcodex.kol.root` tag stands in only when that cannot be read,
and a tag that disagrees with it leaves the process unknown. Without the
flag the root is the tag, the absolute jar's folder, or a relative jar placed
by the working directory, all compared through junctions. Only a process whose
`-jar` target is itself a `KoLmafia*.jar` counts (`java -jar updater.jar
KoLmafia-29546.jar` is unrelated; `KoLmafia-29546 (1).jar` counts). The command
line is split as Windows splits it and only the JVM options before the launch
target are read, so `-DuseCWDasROOT="true"` counts and a `-D` after the jar does
not; a launch it cannot read is unknown. An `@`argument file anywhere before the
launch target (an option's operand included) can hide a `-D` option or the jar,
so any java process with one is unknown, even one that names no KoLmafia jar,
and the runner refuses to start beside it; `--module=` is a module launch.
Sacha's GUI starts as
`javaw -DuseCWDasROOT=true -jar "KoLmafia-NNNNN.jar"`, which names no root on
its command line (the runner refused to start beside it on 2026-11-28 and
11-29); the runner reads its working directory from the process
(`Get-KolDailyProcessWorkingDirectory`, query and read rights only). The same
launch line in another folder, other roots and other worktrees' test runs are
left alone. A process the runner cannot place, including one whose working
directory cannot be read, still stops the run. So does a java process whose
command line Windows will not show (an elevated or another user's process), one
started with `-Duser.dir` (the Java working directory then differs from the one
Windows reports), one whose jar is on a share or is rooted but not fully
qualified (`\Projects\...` and `D:folder` depend on that process's own drive
state; a plain relative name such as `KoLmafia-1.jar` is still placed by the
working directory), whatever else would decide its root, and one whose root tag
is not a full drive path.
Paths on network shares are refused before any lookup, and logs name
the pid and jar only, never a command line. The evidence manifest now
fingerprints all runner files (seven since PR-A2). Installing the reconciled runner into
`runtime\kol\daily` is Sacha's deliberate step. `Close-KolMafia.ps1` and
`Register-KolCloseMafiaTask.ps1` stay in the installed folder, unused by the
new runner, and the scheduled task is unchanged.

`-NoLogin` is the logged-out harness. It runs the preflight, the write probe
and the compile check, then stops. It never updates the jar or git, moves no
stale scripts, refuses to start while a
KoLmafia it owns is running, never touches login settings and writes
`runlogs\daily\nologin-latest.json`, never `latest.json`. Example, on a scratch
copy:

    powershell -NoProfile -ExecutionPolicy Bypass -File tools\Invoke-KolDaily.ps1 -NoLogin -MafiaRoot <scratch>\kol\mafia -BackupRoot <scratch>\kol\backups -AccountLockRoot <scratch>\kol\account-locks

Java comes from `runtime\tools` beside the root (the jar needs Java 25), or
from PATH under `-NoLogin` only.

Tests: `tests/kol-daily-preflight-tests.ps1` (canonical path through a real
junction, preflight classification, HALT_IO details, the runner's NoLogin
structure), `tests/ash/smmDailyOrderTest.ash` (order, leave turns, heal
shortfall, journal retries), `tests/ash/smmDailyAbortResumeTest.ash`, plus new
checks in `smmDailyCrimboTest`, `smmNepTest`, `smmDailyGateTest`, the
`journal_fail` and `decisions` batches of `tests/smmdaily-tests.sh` and the
diagnostics and evidence runner tests.

## Crimbo 2026 reliability, PR-A2 (issue #391, plan #390 lane A)

Plan items 1.3, 1.5, 1.6, 1.7, 1.9, 5.4a and 5.4d, with 5.5 docs (tested offline only).

**Map failure on an event day (1.3).** An event day has A Demonic Store open.
Before garbo (`ask.crimbo` or garbo's leave), `smmCrimboMap.js` is tried up to
three times (the attempt marker is set only after all tries finish). If still
down, `_smm.crimbo.mapDown` records the day, `ask.crimbo` still asks (default
`smm.daily.crimboTrialDefault`), and garbo runs `nobarf`. `crimbo.labyrinth`
and `garbo.final` each retry once (`_smm.crimbo.mapLabRetry`,
`_smm.crimbo.mapFinalRetry`). While the map is down, `crimbo.labyrinth` exits
without failure and neither `garbo.final` nor `diet.finish` runs labyrinth
spend-downs (`smmDTLabSpendDownNow`, `smmDCLSpendDownEligible`), even with
manual `crimboVeins`/`crimboRooms`. Non-event days try once; map errors never
abort. `smmdaily decisions` reports map state, event day, hold and retries.
After the first load, a refresh that fails on the data itself (a sequence that
went backwards, a bad payload, the page cap) is followed by one whole-map fetch
in the same call. If that fetch fails for a passing reason the last good map
stays in use and the next refresh tries again; if it fails on the data too, the
map is down until a later refresh loads (#430).

**No open choice or fight at exit (1.5).** `smmDLeaveKnownChoice` leaves safe
known choices (up to three tries, never in combat): 1324–1328 (NEP) by lowest option, never 1324/5;
labyrinth 1646–1659 by lowest option matching an exact safe-exit label ("leave",
"walk away", "go back", "back away", "never mind", "cancel", etc.). `smmdaily run`
calls it before preflight (in unrestricted aftercore), after each task before
INVARIANT stop, and in `finally` (with run-end hook and `smm.daily.active`
cleanup in nested `finally` blocks so a choice-exit abort still clears the lock;
`smmDailyChoiceCleanupAbortTest`). The runner logs `loginChoice` on login
choice redirects and still walks away from locket choice 1463.

**Capacity lock (1.5).** `smmdaily status` shows active `_smm.diet.capacityLock`,
worn liver-capacity gear, and recovery (`smmdaily retry diet.finish`, then
`smmdaily run diet.finish`, or overdrink by hand).

**Second pass, relaunch and alerts (1.6).** Implemented in `tools/KolDailyRecovery.ps1`
with fixture suites in `tests/kol-daily-recovery-tests.ps1`.

- *Second pass.* Runs `smmdaily run` once more in-session when the first pass
  ended INCOMPLETE (`_smm.daily.lastResult`, cleared on login) with no halt kind,
  no pending resume, empty `_smm.daily.financialHold`, no open fight/choice, and
  no prior second pass (`_smm.daily.secondPass`). A recovered first-pass
  INCOMPLETE and its evidence issue are warnings (not live-review candidates).
- *Relaunch.* After an idle/run timeout, failed login, or missing END boundary,
  the runner stops this root's KoLmafia and relaunches once in a new process if
  rollover is > `-RolloverBufferMinutes` + 60 min away in the same game day, no
  explicit halt kind (`INVARIANT`, `HALT`, `IO`, `CRITICAL_EXHAUSTED`, `TASK_STOP`)
  or financial hold was set, and no `-AfterLoginCommands` were passed. Never
  relaunches after an END boundary or `COMPLETE`. A failed login on relaunch sets
  `relaunchHungAtLogin` and is not retried. First-attempt findings are warnings on
  recovery and errors otherwise; earlier attempts' boundaries stay in
  `earlierAttempts` (disqualifying live review, logged as warning).
- *One run limit (#421).* `-RunTimeoutMinutes` (default 360) is counted once,
  on a monotonic clock, from the runner's start: the jar update, the preflight,
  the git update, the compile check, the first attempt and the relaunch all
  share it. Each attempt gets what is left (at least one minute), and there is
  no relaunch with 30 minutes or less left. Before #421 a relaunch after a
  360-minute first attempt got a fresh 360 minutes, and Task Scheduler's 7-hour
  limit would have ended the runner without its closing work (login settings
  restored, status written, alert sent).
- *Login inside a choice or fight (#388).* On 2026-12-20 KoLmafia logged in
  inside choice 1328, printed `charsheet.php: redirected to a choice page.` and
  ran none of the command file. A session that opened (`Initializing session
  for ...`) and stays silent before `DAILY-RUNNER: logged in as` is stopped
  after `-LoginIdleMinutes` (default 5), not the 20-minute `-IdleMinutes`. The
  finding names the choice or fight and KoLmafia's redirect line, not a
  rejected password, and that attempt is not relaunched (a new process opens in
  the same choice). A login that failed for any other reason still relaunches
  once, and its finding also names a choice or fight as a possible cause.
- *Smaller reliability fixes (#422).* Status files are written by
  `Write-KolDailyJson`, which retries a replace that another process blocks
  (a reader holding `latest.json` open) for about two seconds; `Save-Status`
  writes the dated status and `latest.json` separately and logs a failure as a
  warning, so a held file never ends the run before login or skips the closing
  work. The new jar's `--CLI --Version` check runs with captured output and a
  120-second limit (`Invoke-KolDailyBoundedProcess`): a warning on stderr is
  not a failure, and a jar that hangs is discarded instead of holding the
  leases. The idle and run limits use stopwatches, so a daylight-saving change
  is not read as an hour of silence.
- *Alerts.* On `result=error`, writes `runlogs\daily\alert-latest.txt`, shows a
  Windows toast when available, and posts to `KOL_DAILY_ALERT_URL` when set
  (sanitized to result, error count, and log filename only).
- *Alert lines on any other result (#534, Sacha 2026-12-23).* A run that ended
  `ok` or `warning` raises the same alert, on the same channels, when any of its
  attempts printed one of these lines live (`Get-KolDailyRunAlertLines`):
  - guard tower: `SMM_DAILY_ALERT crimbo.tower: ...` (standing, not fought, with
    its reason; a lost fight or one left open), `smmDaily: guard tower standing: ...`
    (the labyrinth's list), and `crimbo.tower`'s run line
    `smmDaily: guard towers [<mode>]: ...` when it names a tower (fought, would
    fight, not fought or tried already today; not `none standing` or
    `no live map today`);
  - zero-turn ceiling (plan v5 1.13): `smmDaily: zero-turn ceiling: ...`;
  - feed watch (plan v5 1.14): `smmDaily: feed watch: ...` (the share check) and
    `smmCrimboMap: feed watch: ...` (a new key or a missing `spent` list).

  The journal tail is never read for them: it can repeat an earlier run's lines.
  The toast and `alert-latest.txt` carry the first five lines and the log; the
  push carries only the result, the kinds and how many lines, and the log's file
  name, since the lines quote KoLmafia output. The status keeps them in
  `runAlertLines`. With none of these lines the run stays quiet, and a
  `result=error` run sends only its usual error alert. None of these lines is an
  error line in itself. The zero-turn ceiling is a problem stop, so its failed
  task can still end the day in error; that run then raises the error alert.
- *Upstream commits before the run (#534, plan v5 1.14).* Once the leases are
  held and before KoLmafia is closed, a `-Mode Run` run (the scheduled run and
  the catch-up; not `-Mode Plan` or `-NoLogin`) asks GitHub once for each of
  `loathers/crimbo` and `libraryaddict/crimbo26`, with no credentials, for the
  newest 30 commits of the default branch (`Invoke-KolDailyUpstreamCheck`, a
  15-second limit). The last commit seen for each is kept in
  `runlogs\daily\upstream-state.json`. When either has new commits, a pre-run
  alert (title `KoL daily: upstream commits`, the same channels) lists them,
  short SHA and first line, at most ten a repository; when the last commit seen
  is not among the newest 30 (more new commits, or history rewritten), the whole
  page is listed as `30+ new`. Commit subjects are public upstream text, so the
  push carries the list too, cut at 1,000 characters. The first run records each
  tip and alerts nothing; with no new commit there is no pre-run alert. A
  timeout, a rate limit or an unreadable answer is skipped without an alert and
  leaves that repository's state as it was; the outcome of each repository
  (`new n`, `none`, `baseline`, `unreachable`, `unreadable`) is in the log and
  the status's `upstream` record. The check never blocks or fails the run.
- *Price audit.* Incomplete audits with no quoted cap breach emit
  `SMM_DAILY_PRICE_AUDIT INCOMPLETE_WARNING` (warning, day can still complete).
- *Status.* Records `dayResult`, `gameDate` (YYYYMMDD from matching full
  START/END boundary epochs, or START when END is absent), `haltKinds` (every
  attempt's `SMM_DAILY_HALT_<KIND>`, in order, each once), `secondPass`,
  `relaunch`, `relaunchSkipped`, `relaunchHungAtLogin`, `alert`, `runAlertLines`
  and `upstream` (#534).
- *Catch-up and an operator halt (#414).* `smm.daily.halt` stops the day on
  purpose and clears itself, but leaves `_smm.daily.haltKind` = `HALT` until
  the next `smmdaily run` or rollover. A `-CatchUp` run decides from that, after
  login, not from status files: a resume by hand in the GUI is a `smmdaily run`
  that clears the halt but writes no runner status. A catch-up that finds
  `_smm.daily.haltKind` = `HALT` prints
  `DAILY-RUNNER: catch-up held by an operator halt (smm.daily.halt)`, clears
  nothing, does not start `smmdaily`, and ends as an error naming the halt, so
  it raises the usual `result=error` alert. To
  continue the day, run `smmdaily run` by hand or the runner without `-CatchUp`.
  Only `HALT` holds a catch-up; a halt that a higher-ranked stop of the same
  run (`INVARIANT`, `IO`) outranked is not printed, so it is not held.

**Watchdog (1.6).** `tools/Invoke-KolDailyWatchdog.ps1` reads dated status files
for `-Username` (default Tquilla) and alerts (exit 1; exit 0 when complete) if no
run for the current KoL game day (matching `gameDate` when present, else `started`
since 03:30 UTC rollover, never future-dated) reported exact `COMPLETE`. The push
sends one fixed line with no account name or status text. Sacha registers the
23:30 UTC task (see the commands under step 1.9).

**Kill switches (1.7).** Acting Crimbo paths check `smmDSwitchOn` (`smm.daily.<switchName>`
== `"true"`), printed by `smmdaily decisions`. New lane B/C paths ship `false`:
`crimboResistBoost`, `crimboTurnSplit`, `crimboDietGems`, `crimboStorePricing`,
`crimboArbitrage`. Previously merged paths (#385–#387) default `true`:
`crimboSpendDown` (off drops labyrinth spend-down and curve), `crimboGrid` (off
omits diet Crimbo valuation args), `crimboVaporDeferred` (off skips and ignores deferred ruby retry). On `grid_no_valid_candidate`, diet tasks retry once with
plain single turn value + live prices under the budget cap.

**One deferred-vapor reader (5.4a).** `smmDailyCrimboLabyrinth.ash` uses
`smmDCVaporDeferredPendingNow`; other readers use `smmDCVaporDeferredEpochNow`
(both in `smmDailyCrimbo.ash`).

**Re-enabling the schedule (1.9).** Sacha's manual step after 1.1–1.6 and one
supervised day: install the reconciled runner (`KolDailyPreflight.ps1`,
`KolDailyRecovery.ps1`) into `runtime\kol\daily`; re-enable `\KoL\KoL daily
smmdaily` (21:00 trigger) with wake-to-run and "run whether the user is logged
on or not" (toasts need a desktop session, so set `KOL_DAILY_ALERT_URL` for
logged-off alerts); and add a separate 09:00 `-CatchUp` task (exits 0 before
leases/login if today is complete; after login it leaves a day an operator halt
stopped). Nothing here changes a scheduled task.

Each of the three tasks needs its own settings (#423). The defaults of
`Register-ScheduledTask` are no wake-to-run, no start-when-available and an
interactive-logon principal: a PC asleep or logged off at the trigger time
skips the run and never makes it up, so a night where nothing ran would raise
no alert. The main and catch-up tasks need an execution time limit above
`-RunTimeoutMinutes` with room for the closing work: keep the main task's
7 hours (`PT7H`) for the default 360 minutes, and raise both if
`-RunTimeoutMinutes` is raised. For example, in an elevated PowerShell (S4U
runs logged off without storing a password; it has internet access but no
credentials for network shares, which the runner refuses anyway, and no desktop,
so a logged-off task alerts through `alert-latest.txt` and the push only, never a
toast; wake-to-run also needs "Allow wake timers" enabled in the power plan):

    $daily = 'D:\Projects\runtime\kol\daily'
    $me = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType S4U -RunLevel Limited
    $long = New-ScheduledTaskSettingsSet -WakeToRun -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Hours 7)
    $short = New-ScheduledTaskSettingsSet -WakeToRun -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 15)
    # Watchdog, 23:30 UTC every day: the trailing Z keeps it on UTC through daylight saving.
    $t = New-ScheduledTaskTrigger -Daily -At '15:30'
    $t.StartBoundary = '2026-12-24T23:30:00Z'
    $a = New-ScheduledTaskAction -Execute powershell.exe -Argument "-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$daily\Invoke-KolDailyWatchdog.ps1`""
    Register-ScheduledTask -TaskPath '\KoL\' -TaskName 'KoL daily watchdog' -Action $a -Trigger $t -Principal $me -Settings $short
    # Catch-up, 09:00 local time every day.
    $t = New-ScheduledTaskTrigger -Daily -At '09:00'
    $a = New-ScheduledTaskAction -Execute powershell.exe -Argument "-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$daily\Invoke-KolDaily.ps1`" -CatchUp"
    Register-ScheduledTask -TaskPath '\KoL\' -TaskName 'KoL daily catch-up' -Action $a -Trigger $t -Principal $me -Settings $long
    # The existing main task keeps its action and 21:00 trigger; this gives it the same principal and settings.
    Set-ScheduledTask -TaskPath '\KoL\' -TaskName 'KoL daily smmdaily' -Principal $me -Settings $long

Set `KOL_DAILY_ALERT_URL` as a user environment variable
(`[Environment]::SetEnvironmentVariable('KOL_DAILY_ALERT_URL', '<url>', 'User')`)
and confirm after the first logged-off night that its push arrived (not
tested here). Check each task with `Get-ScheduledTask -TaskPath
'\KoL\' | Select-Object TaskName, @{n='Logon';e={$_.Principal.LogonType}},
@{n='Wake';e={$_.Settings.WakeToRun}}, @{n='Limit';e={$_.Settings.ExecutionTimeLimit}}`.

**Tests (5.4d).** Fault-injection coverage: map failures (`smmDCLTestMapFailures`
in `smmDailyCrimboTest`), open choices (`smmDailyOrderTest`,
`smmDailyChoiceCleanupAbortTest`), recovery/watchdog/relaunch/HTTP push
(`kol-daily-recovery-tests.ps1`), kill switches and grid fallback
(`smmDailyCrimboTest`), price-audit warning (`smmDailyGateTest`), and
`smmdaily decisions` switches.

## Crimbo 2026 pickaxe ladder (issue #473, plan v5 3.1, decision D1)

Uncle P's Antiques sells the Crimbonium pickaxe for 1,000,000 Meat plus 100,000
for each one bought that game day, before store discounts; the mall pays more.
`crimbo.pickaxe` (phase 5, between `sword.seed` and `diet.pregarbo`: before garbo
and the labyrinth, so its listings sell all day and a long labyrinth cannot skip
it) runs while `smm.daily.crimboPickaxeResale` is `report` or `act`:

1. Refreshes the shop (`refresh_shop()`: KoLmafia loads it once a session and does
   not see sales to other players; with no fresh read the run stops there and
   leaves its books). Counts pickaxe sales in the shop log since its last look and brings its ledger
   (`smm.crimbo.pickaxeLots`, unsold pickaxes at cost, first in first out) in line
   with the shop and inventory. A pickaxe in the shop with no record is taken at an
   assumed 1,000,000; purchases at Uncle P's in today's session log that it did not
   make are added at the cost "You spent" shows.
2. Reads the mall price from the output of an exact `searchmall` made then: the
   fifth-cheapest player's copy (`smmDCPickaxeMallFrom`). Uncle P's own offer is in
   that search too, as 2^24 - 1 copies, and is left out by that quantity; KoLmafia's
   `mall_price()` takes it for a mall price, so it is never used for the pickaxe
   (#576). With fewer than five players' copies there is no mall price. Logs the
   price with KoLmafia's cached one, Pricegun's day average and the last realised sale. The ask
   is max(mall - 1, yesterday's day average) while the mean daily change of the
   day average over three days is above -5%, otherwise mall - 1. Unsold pickaxes in
   the shop are repriced to the ask first (a lot already there is left alone, and so
   is a lot at the mall price searched when the ask is mall - 1: it may be the
   ladder's own), and
   taken out of `crimbo.store`'s managed set so the two never fight over the price.
3. Buys nothing on the last game day by `smm.daily.crimboEventEnd`, after a stop
   today, without a mall price and day average, or after the closing notice
   (`smm.daily.crimboPickaxeClosingNotice`) while any pickaxe from an earlier day is
   unsold.
4. Otherwise reads `shop.php?whichshop=unclep` before every purchase. d = 1 - Villa
   / 100,000,000 from the 'Villa' document price; F = price shown / (1 - d) must be
   1,000,000 + 100,000 x j, logged as the rung. Anything it does not recognise stops
   the ladder for the day with one `SMM_DAILY_ALERT crimbo.pickaxe` line. A Buy
   button the game greys because the Meat on hand cannot pay ends the run without
   a stop; one greyed while the Meat would pay stops the day.
   A post-holiday sale coupon is bought (between `smmDaily pickaxe BEGIN/END`
   markers) and used when Black Day is not active, it costs under 50,000 and under
   F / 10, and the price expected with it passes the buy test; if the 'Villa' price
   then did not fall by 10,000,000, no more coupons that day. The coupon's cost is
   the price in the session log's one `buy 1 post-holiday sale coupon` line between
   the markers, so a sale in our own shop during the purchase changes nothing
   (#696). With no coupon, no fall in Meat and no such line, the ladder goes on
   without coupons; a cost over the limit, a fall in Meat above the logged price, or
   a coupon with no cost to confirm stops it for the day with an alert. One pickaxe is bought
   by `shop.php?whichshop=unclep&action=buyitem&quantity=1&whichrow=1761` (never
   KoLmafia's `buy`) while the price shown <= 0.87 x the lowest of the mall price,
   the day average and the last realised sale, with the rung looked up as many
   steps higher as there are unsold pickaxes from earlier days, while today's outlay
   plus unsold stock at cost plus the price stays within `crimboPickaxeFloat`, and
   while Meat stays above the larger of `smm.daily.meatReserve` and
   `smm.spend.meatReserve`. After each purchase the ladder
   stops for the day, with an alert, unless one pickaxe arrived, the price shown is
   what was paid and the next F is the last + 100,000. Meat may fall by less than
   the price (a sale in our own shop during the purchase) only when the game's
   answer says `You spent` exactly the price shown; that amount is then the cost on
   record (#695). Meat falling by more always stops it.
5. Lists what it bought at the ask.

While the ladder is on (report or act) or holds stock, `crimbo.store` lists no
pickaxe: a shop has one price for an item, so a drop listed at the store's price
would reprice the ladder's whole lot. Drops wait in inventory meanwhile.

`report` reads the same pages and logs the same decisions (with the coupons it
would use) but sends no purchase request, buys or uses no coupon, lists and
reprices nothing and writes no ledger; `smmdaily decisions` prints its last line.
The plan asks for one report-only night before `act` (5.4).
With the ledger still holding pickaxes, every mode keeps its books (sales seen,
stock reconciled and saved) until they sell; `off` then does only that, so a sale
is taken off the day's net once and the ledger empties.

**Its own ledger.** KoLmafia logs an Uncle P purchase at the price it expected,
with a wrong quantity (17 Dec: eight pickaxes that cost 9,720,000 were logged as
23,400,000). Purchases at Uncle P's and the ladder's coupons are therefore left
out of operating spend (`smmDBookPurchaseLog`), the cost of pickaxes bought today
and still held or listed is added back to the day's net (`smmSpendNet`), and the
cost of an earlier day's pickaxe sold today is taken off it (only the margin is
income). `close.spend` refreshes the shop and saves the reconciled stock (in `act`, or while the ledger
holds pickaxes) before it records the Meat the next day opens from, so a pickaxe
whose sale is already in that Meat is not charged to the next day as well. The
P&L's sales still come from the ladder's runs, so a sale seen only by the close
is counted there the next day, without its cost. The day's buying budget is the same with or without the ladder, the
close's shared-cap test ignores it, and it sets no financial hold
(`smmDailyCrimboPickaxeTest` replays the eight Dec 17 lines).

**P&L.** The close prints the ladder's buys, coupons, the sales seen at the day's
ladder runs with their realised margin, and the position against the float.

## Crimbo 2026 turn split: G(n) and the bone term (issue #526, plan v5 2.4)

`crimboTurnSplit` still ships **off**. P6 corrects garbo's side of the split and
adds the fields Sacha needs to check it before he turns it on.

**G(n).** Garbo's value for n turns after a `nobarf` morning (plan v5
Definitions), in `smmDCSGarboValueFrom` (`smmDailyCrimboSplit.ash`):

    G(n) = n x VOA + e(n) + b x min(r x n, 100 - bones dropped today - bones planned for room fights) - ticket,  G(0) = 0

- VOA is the turn value (4,500). e(n) rises linearly from 0 to
  `crimboGarboExtras` (50,000) at n >= 10, and is 0 once garbo's Barf call has
  started today (`smmDCSExtrasFrom`, as before).
- b = `crimboBoneValue` (3,000, decision D4).
- r = bones a Barf turn on the last `garbo.final` of 30 turns or more. After
  every `garbo.final` without `nobarf` that spent at least 30 turns,
  `smmDTGarboRunFor` stores `day|turns|bones|familiar` in
  `smm.crimbo.garboBones`: the rise in `_knuckleboneDrops` over the call, the
  turns it played, and the familiar out when garbo returned. It logs
  `garbo bones: N in T turns (r=...), familiar ...`, adding "r is a lower bound"
  when the day's 100 were reached. A call that starts with the day's 100 already
  dropped stores nothing and keeps the stored r. Until one is stored, r is 0 and there is no
  bone term. Plan figures: 0.60 on Dec 22 (Skeleton of Crimbo Past), 0.09 on
  Dec 19 (Sword of S Words).
- The day's room is 100 less `_knuckleboneDrops` when the split is solved.
  Bones planned for room fights are 0: 2.5's rooms are not built.
- The ticket is 0 with Dinsey access, else the day's mall price of a one-day
  ticket, as before.

The split reads these terms through `smmDCLOutsideNow`, which sets them each
time (`smmDCSGarboNow`; with `garboArgs` holding `nobarf`, no bone term). The
pure four-argument `smmDCSGarboValueFrom` keeps the pre-P6 value (flat extras, no
bones) while nothing has set them, so lane B's existing tests and golden lines
still read as they did.

**The split line.** Each `turn split (<phase>): ...` NOTE keeps T, k, O, plan, X,
X5, VOA, ticket, extras, obj, n and top, and now ends with:

    supply=150 tail=297 b=3000 r=0.60 (garbo.final 20261222: 24 bones in 40 turns) garbo=10 bones=18000 room=70 familiar=Skeleton of Crimbo Past

- supply: gem piles the map still offers today (shared list less used, spent and
  excluded positions).
- tail: T beyond them.
- garbo: T - k.
- bones: the bone term for those turns.
- room: what is left under the day's 100.

The close's P&L line for `garbo.final` and `diet.finish` compares garbo's net
with n x VOA + e(n) and shows the bone term the split assumed. Knucklebones are
not sold, so the bone term is left out of that comparison.

**Split against the interim.** `smmDailyCrimboSplitTest` and the replay's
`gn`, `p6r*` and `interim` lines pin plan 2.4's claim at b = 3,000 without
Dinsey access (149,000 ticket). With 2.2 (veins at or above VOA, none kept for
garbo) and 1.12(f) (no garbo call under 40 turns) live, the split chooses the
same turns as the interim whenever the tail fills the day and its last value is
above garbo's best average. That average is about 5,700 a turn with the Skeleton
(r 0.60, the 100 bones reached at 167 turns), under 4,800 at r 0.09 and under 4,500 with no bones. Examples:
150 piles and 6,100 veins, 7,400 diamond veins, 80 piles and 5,800 ruby veins,
and the 20 Dec day (447 turns, O 5,828), each for r 0.60, 0.09 and 0. The split
and the interim part in two cases:

- The best vein is under that average. At 5,000 the split gives garbo about 167
  turns with the Skeleton, while the interim keeps mining.
- Veins run out before T. garbo then runs anyway, and its 6,300-a-turn Skeleton
  turns take the last 6,100 veins' place.

With Dinsey access the extras' first ten turns (about 9,500 a turn) also go to
garbo. G(n) is above 0 from 16 turns at a 149,000 ticket with the Skeleton, and
from 23 with no bones (1.12(f)'s from-P5 rule).

**Plan 2.4's swap.** Read `veins by value: n/m >= floor (best ... at V)` from the
vein pass's journal line on the mornings of Dec 26 and 27. If V is under 5,400,
P6 moves ahead of P5. The swap is decided by noon on Dec 27. This build is merged
ahead of either date, so the swap only changes the night the switch may go on
(installed by Dec 28 18:00). The switch still waits for D4 (decided: 3,000) and
the checked P&L day below.

**Before turning it on (Sacha; plan 2.4 and Acceptance 4).** Check one P&L day
against an independent recomputation:

1. Pick a game day whose run ended `close.report END` with a P&L block, and on
   which `garbo.final` spent 30 turns or more in Barf. Keep that day's journal,
   `data/smm-crimbo26-turns.txt`, the map file and the session log.
2. Labyrinth: run
   `node tools/crimbo-replay.cjs join --turns data/smm-crimbo26-turns.txt --fields need,yieldHalf,outcome --map <map file> --day <yyyyMMdd>`.
   Its realised gems by element and turns spent must match the P&L's labyrinth
   lines within 2%. Value the gems at the P&L's own prices.
3. garbo: in the session log, between each `smmDaily garbo BEGIN` and
   `smmDaily garbo END` marker pair, add the Meat gained and the items gained
   (at the P&L's sale values), less what garbo bought (the `garbo bought N Meat`
   journal NOTE). Compare the result with each garbo line of the P&L, within 2%.
   For `garbo.final`, the net must also be within 25% of n x VOA + e(n) on the
   P&L's split line.
4. Store: the journal's `crimbo.store` made and listed lines against the P&L
   store line.
5. r: the `garbo bones:` NOTE, `smm.crimbo.garboBones`, and the knucklebones
   counted in that `garbo.final` segment of the session log must agree.
6. Day total within 2% (Acceptance 4). If it is not, keep the switch off and
   file an issue with the three files.

Then set `smm.daily.crimboTurnSplit = true` by 18:00 on the calendar day before
the game day (an install like any other, recorded in #152). On that first night,
check that the `turn split (labyrinth)` line shows supply, tail, r, the familiar
and the bone term. Setting it back to `false` restores the interim (2.2 with
1.12(f)). To change b, set `smm.daily.crimboBoneValue`.

**2.5 rooms: not built.** On Dec 28, read the best vein from the same journal
line. Rooms are built only if either:

- the best vein is under 6,000 a turn (a diamond under about 1,430); or
- Q7's ten by-hand fights with the Skeleton out dropped a bone, and D4's b puts a
  room more than 1,000 a turn above the best vein.

If neither holds, rooms are dropped for the event. If one holds, a follow-up
issue is opened that day for 2.5: a report-only night on Dec 30, and acting from
Dec 31.

## Crimbo 2026 close (issue #527, plan v5 3.6, decision D3)

The close replaces plan v4's 3.5. Its rules are pure functions in
`scripts/smmDailyCrimboCloseRules.ash`; the tasks are in
`scripts/smmDailyCrimboClose.ash`; `smmDailyCrimboCloseTest` covers both.

**The notice and the fallback.** `crimbo.notice` (phase 0, after `ask.crimbo`,
which is skipped on a day with nothing to ask) runs once a game day while the
event is on. Until a notice is seen it reads `main.php` and
`place.php?whichplace=crimbo26` (page views, no action) for a sentence that says
the island will "fade into the mists", names a "closing" or "final" rollover, or
says the island or Crimbo "will close / vanish / disappear / fade / sink" at a
rollover. On `main.php` the sentence must also name Crimbo, the island, the
mountains, Hell, the labyrinth or the Demonic store, so another event's ending
never starts the close. The first one seen is kept, with its game day, in
`smm.crimbo.closingNotice`; `smm.daily.crimboClosingNotice` (a date set by hand)
wins over it, and `smm.daily.crimboPickaxeClosingNotice = true` is recorded as a
notice on the first day the check sees it. The task then prints, and journals,
the notice or the fallback in force. With no notice:

| Game day | What the close does |
|---|---|
| to Dec 30 | Nothing but the daily preview. December-only consumables (deviled ham, bloodsicle, bottle of Lacryma Diaboli) are still made for sale. |
| Dec 31, Jan 1 | The preview; `crimbo.shop.close` makes no December-only consumable for sale. |
| Jan 2 | The close starts: rankings refreshed, the top-up, everything else listed. |
| Jan 3 | The final day: as Jan 2, plus D3's close list; the gem reserves are released. |
| Jan 4 on | As Jan 3, plus an alert naming any spare copy still held unlisted. |

A notice before Jan 2 moves the close's start and the final day to the notice's
day; a notice on Jan 2 makes Jan 2 the final day too; a notice later moves nothing.
The notice's own day counts, not a date named in its text: a notice posted days
ahead ends the event early (reserves released, uncapped listing, D3 eligible).
If a notice names a later date, set `smm.daily.crimboClosingNotice` to that
day: a date set by hand wins over the one seen. The run goes on daily until the island is
gone: the top-up repeats every day until the event ends (`crimboEventEnd` or the
store seen closed), so the last game day is covered without knowing it in
advance. Once a notice is in force and `crimboEventEnd` is still its estimate,
the daily line asks for it to be set to the first game day the island is gone.
The plan's "run the last game day as late as is safe" is a scheduling step, not
code.

**Daily active-event Museum refresh (`event.museum`, #785).** Runs in Phase 0
right after `crimbo.notice` and before `store.open` (`nobuy`, `repeat`,
`mode_legacy: off`, `mode_plan: on`), keeping `ask.fax` and `ask.crimbo` first
so dialogs stay unattended afterward.

- **Separate item registry.** `smmEventMuseumItems()` collects the active
  event's displayable items (empty once `smmDCEventEnded()` is true). For
  Crimbo 2026, `smmDCEventMuseumItems()` / `smmDCEventMuseumNames()` cover the
  union of `smmDCItemNames()`, Crimbo 2026 tiny plastics matching
  `smmSpendCrimboTinyPlasticFrom`, and the 4 Advent Calendar items not in the
  selling list (`sublimated cocoa`, `cookie ashes`, `peppermint residue`,
  `eye-crossing Crimbo sweater`). Tiny plastics and Advent items are kept out of
  `smmSpendCrimboItemNames()` so `crimbo.store` and `crimbo.close` never treat
  them as managed-for-listing items.
- **Once per game day and resume.** Full completion is gated on the
  epoch-scoped daily preference `_smm.daily.eventMuseumRefresh` rather than a
  sliding 20-hour window. Per-item progress is recorded in
  `_smm.daily.eventMuseumChecked` (`<epoch>|<sorted IDs>`), so an interrupted
  run resumes only remaining items that day without refetching already-checked
  ones, while rollover starts a fresh pass automatically.
- **Safety and soft failures.** Fetches run through `smmMuseumFetch(it)` (1s
  `_smm.museum.last` spacing), call `smmDRequireEpoch(epoch)` around requests,
  invalidate `smmMuseumGoals[it]` on success, and make zero network calls when
  logged out, in `dry`/`plan`/`decisions`, or with `smm.IR.museum=false`.
  Failures leave stored entries untouched, never abort the day, and log a
  `NOTE` summary. Because `smmMuseumParseEntry` returns `checked == 0` for both
  HTTP errors and `"Museum :: Unknown item"`, 5 consecutive failures trigger a
  read-only liveness probe against a permanent item (`seal tooth`) before
  stopping early; a confirmed outage leaves `_smm.daily.eventMuseumRefresh`
  unset so a later rerun finishes the remaining items.
- **Interaction with `crimbo.close`.** `smmDCCRefreshRankings()` remains in
  `scripts/smmDailyCrimboClose.ash` right before close-day top-up purchases.

**`crimbo.shards`** (phase 7, between `free.crafts` and `crimbo.shop.close`, #824).
`smm.daily.crimboShardDig` is `off`, `report` (default, rule 5.4) or `act`:

- Targets `max(crimboShardTarget, goal.tenth + crimboShardBuffer)` Display Case copies of `shard of Helletite` (`12463`) before Crimbo 2026 ends, depositing held shards first and digging undug crystal walls (0 adventures, works overdrunk) from `smm-crimbo26-digs-<id>.txt` (emitted beside `smm-crimbo26-map-<id>.txt` by `scripts/smmCrimboMap.js`).
- Acquires Crimbonium pickaxes strictly cheapest-first: (0) owned spare pickaxes above Museum reserve and `smm.crimbo.pickaxeHeld`; (1) A Demonic Store `ROW1794–1798` (1,000 elemental gems → 1 pickaxe, cheapest color first, honoring the shared `#750` 1-exchange-per-day ceiling across all tasks via `smm.crimbo.gemPickaxeUsed` and `smm.crimbo.gemPickaxePending` crash quarantine); (2) Uncle P's Antiques `ROW1761` with `-5%` discount pants and `-10%` `post-holiday sale coupon` strictly while effective cost < player Mall pickaxe price (never booked into resale ladder `smm.crimbo.pickaxeLots`); (3) player Mall pickaxes (`autoSatisfyWithNPCs=false`) in small batches (`crimboShardBatch`, default 10) ONLY on final day / closing notice / `crimboShardBuyMall=true`, digging immediately after each batch and depositing shards so 66/6,666-shard or 11/111-pickaxe jackpots immediately halt further buys.
- Never visits Abuela's chrysalis or `ROW1793` (`smmDCSHUrlSafeFrom`).

**`crimbo.close`** (phase 7, after `crimbo.store`, before `close.store`).
`smm.daily.crimboClose` is `off`, `report` (the default) or `act`:

- Before the close, once a day, a preview: each item's target from the stored
  ranking and what the top-up would deposit, make and buy. Nothing is refreshed,
  made, bought, deposited or listed.
- From the close's first day, once a day (#824): refreshes any Museum rankings
  of permanent non-expiring Crimbo 2026 items not already refreshed today by
  `event.museum`, deposits eligible inventory copies (gems first, respecting
  operating keeps, vapor ruby holds, and unread grimoire copy #1), then executes
  a **two-pass cheapest-first** closing purchase plan within
  `crimboCloseTopUpMeat` (default 25,000,000/day): **Pass 1** closes all
  Crimbo 2026 Top-10 gaps cheapest total gap cost first; **Pass 2** spends any
  remaining closing budget on #1 top-ups (`strongest + max(11, 10%)`) cheapest
  first. This covers Display Case copies of all permanent non-expiring Crimbo
  items (including 100/1,000/10,000-gem store items when their Top-10 gap fits
  within `crimboCloseTopUpMeat`), separate from D3 (`crimboCloseBuy`), which
  acquires personal-use copies held out of the Display Case under their own D3
  ceilings. For all five A Demonic Store tiers (1, 10, 100, 1,000, and 10,000
  gems; never `ROW1793`), crafting from spare gems or verified-cap Mall gems is
  chosen whenever cheaper than buying the finished item in the Mall. Purchases
  use `smmSpendClosingBuy` (enforcing the no-buy fence, dryRun, verified ledger
  start, Museum buy blocks, verified Pricegun average + 10% cap, `meatReserve`,
  and durable `crimboCloseTopUpMeat` reservation while booking into shared
  spending tracking). `report` refreshes the rankings and logs the same lines
  with "would". The once-a-day mark is kept with its kind (preview, report or
  act), so switching to `act` after a preview or report the same game day still
  tops up before anything is listed.
- From the close's first day, every run: every other spare Crimbo copy in
  inventory is listed with no daily cap, gems at the ask `crimbo.store` searched
  that run (none when it had none), other items at the store's rolling ask. A
  lot listed by hand (or a gem lot parked at 1,000,000 or more) is never added
  to; items `crimbo.store` never lists (grimoires, jigsaw pieces, Helletite, the
  ladder's pickaxes) are left out; so are the D3 vapor stock, one Hellish tattoo
  and one of each sinner whose familiar the account lacks. Converting gems into
  store items stays with `crimbo.shop.close` under its own tests.
- After the final day: one alert (`ALERT crimbo close`) naming every spare copy
  still held unlisted, so "nothing unconverted after Jan 3" is checked daily.
  Once the event has ended (`crimboEventEnd` or the store seen closed) the task
  only runs the D3 rows still wanted: no top-up, listing or alert.
- `act` under the no-buy fence or a spending dry run does not mark the top-up
  done, so a later run the same day buys what was refused. Every copy made or
  bought for the top-up goes into the case; the keep already held stays.

**D3: the close list is bought** (Sacha, 2026-12-23: "buy it"). The account's own
list, one of each sinner (flame-broiled, flash-frozen, bile-drowned,
oblivion-haunted, lard-bound), the Hellish tattoo, each sin grimoire whose skill
is not known and of which no copy is held, and `crimboCloseVaporStock` (365)
chicken vapor beyond the Museum's copies, is never made from gems.
`smm.daily.crimboCloseBuy` is `off`, `report` (the default) or `act`. Once a
game day for each mode (a switch to `act` the same day runs the rows again,
and so does a later run once a no-buy fence or dry run has cleared) the task
logs each row still wanted with its mall price and verdict. A row counts copies
in inventory, the closet and Hagnk's; a copy in the store is for sale, so the
row says how many are listed (take one down by hand to keep it).
`act` buys a row only from the final day on and only at or under its ceiling
(`crimboCloseSinnerMax`, `crimboCloseTattooMax`, `crimboCloseGrimoireMax`,
`crimboCloseVaporMax`, all 0 by default: 0 never buys). A row over its ceiling
waits for the mall after the event, which may be cheaper; the task keeps running
after the event while any row is wanted. The purchase is a mall `buy` capped at
the ceiling, of no more copies than the Meat above the larger of
`smm.daily.meatReserve` and `smm.spend.meatReserve` pays at that ceiling, and
refused under the no-buy fence or a spending dry run. A sinner is
not used (hatched) by the script, and the run cannot see a tattoo already
unlocked, so its line says so: check it before setting a ceiling. The first game
day a tattoo is held or bought is kept in `smm.crimbo.closeTattooSeen`, and the
tattoo is never bought again (clear it to buy another). The vapor row buys
nothing on a day the Museum goal is not known, since the copies held beyond it
are not known either. While the close list is not `off`, `crimbo.store` and the
close keep one tattoo and one of each sinner the account lacks out of the store,
so a copy held is not bought and one bought is never relisted. Nothing is held
from gems for these rows (3.5): from the final day `crimboGemReserve` and the
approved sinks' reserves are released (while `crimboClose` is not `off`; the
event's end releases them in any mode). From the close's first day
`crimbo.shop.close` makes no chicken vapor for sale while the vapor stock is
kept.

**The pickaxe ladder** reads the same notice: `crimboPickaxeClosingNotice` or a
notice in force.

**Before it acts (Sacha):** the close and the close list ship in `report` (rule
5.4). Read the preview lines (`smmdaily journal`, or `smmdaily decisions`, which
prints the phase, the modes, the last run and the case/target of all 18 items)
on the morning of game day Jan 1, then set `smm.daily.crimboClose = act` before
the Jan 2 run, or before the run of the day after a notice. For D3, set each
ceiling you accept (and `crimboCloseBuy = act`); the rows stay report-only until
then.

**Not built:** 3.3's flat-gem rule and P(e) test (`crimboStorePricing`, "if
room"): the gem ask (#472) prices the six gems, and `crimboStorePricing` is off.

## Crimbo 2026 diet and last-call nightcap (issue #516, plan v5 2.7, decision D8)

P5 changes the diet and the end of `diet.finish`. The diet's own side is in
[diet.md](diet.md#plan-v5-27-and-decision-d8-516).

**D8 stock.** Each day the diet may use one distention pill and one synthetic
dog hair pill from stock, and an owned spice melange and cuppa Sobrie tea, even
while the Museum still wants every copy (Sacha, 2026-12-23: turns before
casing). `diet` runs in phase 1, before `crimbo.store` cases the rest at the
close. Milk of magnesium is bought at up to 2,000 Meat a copy whatever its
average sale price says. These apply every day, with no setting.

**Spice melange.** On a Crimbo diet day every diet call carries `tailx=N`. X is
the best priced vein's value a turn from the last vein pass (`veins by value: ...`),
taken before the floor and slot cuts (0 when no vein pays, so a stale X is overwritten),
kept with the time it was read in `smm.crimbo.tailX` (`seconds|X`). The diet runs
before the day's gem price search, so X can be up to a day old; a value older
than 36 hours, or none, gives `tailx=0`. With `tailx` the diet buys a melange only
when X is above 5,900 and (its price + the fill it makes room for) / those
adventures is under 0.85 x X. An owned melange is used either way. Without
`tailx` (any other day) the diet is unchanged.

**Last-call nightcap.** *Superseded by #542 (Sacha, 2026-12-23): see "Always
nightcap and the wineglass burn" below. The 198 test and the "no nightcap"
answers described here are gone; this paragraph records what P5 built.* When `diet.finish` asks for a spend-down and rollover is
already within the rollover buffer (`rolloverBufferMin`, or last call on a labyrinth day, #523) (the branch that logged "left for the next
run"), or the turn split finds garbo is not worth its ticket for the turns
above the stop point (the split's form of plan 1.12(f), which P2 extends), it
calls `diet.ash finish lastcall overdrunk=0` once. That finish plans with no
overdrunk turns and no sink. In place of its usual refusals (adventures above the
stop point, adventures lost at rollover) it drinks the nightcap whenever the
adventures held plus the projected rollover gain (`adventureGainAtRollover`, as
`smmDietProjectedRolloverLoss` counts it, 148-166 seen Dec 18-22) are at most
198, so at least two of the finish's adventures survive the cap. Those are counted
with whatever else the finish consumes (organ space Sweat Out Some Booze freed is
filled first); the plan accepts that the rest of the nightcap may pass the cap and
is not trimmed to fit. Above that it
answers `need_spend_down`, and the day ends without the nightcap as before, with
no problem. A failed last-call finish is a problem like any finish failure. The
last-call finish does not write `_smm.diet.stopAt`. A plain `diet.ash finish` is
unchanged. `smm.daily.crimboLastCallNightcap = false` turns it off (plan 1.15).

The labyrinth spend-down that stops at the rollover buffer ("labyrinth spend-down
reached rollover buffer; skipping garbo fallback") was not one of the two places
the plan named (#537); since #542 it asks the last-call finish too. The rollover outfit,
`crimbo.shop.close` and `crimbo.store` after last call are plan 1.12(c) (P2).

**`crimboDietGems` on the same night.** The switch is already built (#390 3.1):
with `smm.daily.crimboDietGems = true` the diet makes the 10-gem A Demonic Store
consumables (not chicken vapor) at gem cost from the gems the store run would
otherwise list, and never buys a store-makeable consumable in the mall. Sacha
sets it at the P5 install.

Tests: `smmDietTest` (`testLastCallAndD8`: 2.7's last-call cases with gains 164,
148 and 166, the plain finish unchanged, the D8 stock rows, the milk cap and the
melange rule on a toy day) and `smmDailyCrimboTest` (`testLastCallFinish`: the
second call's words, no room, failure, the off-setting, `tailx`, and the stored X).

## Always nightcap and the wineglass burn (issue #542)

Sacha's decision (2026-12-23), which supersedes plan v5 2.7's last-call rule
(nightcap only when the adventures held plus rollover's gain are at most 198)
and #537:

> diet should always nightcap with the most efficient drink and should adventure
> with drunkula's wineglass if rollover with max +adv gear would go over the 200
> adv cap. "most efficient nightcap" should take into account reduce efficiency
> from overdrunk adventure turns due to one equipment slot taken up by
> drunkula's wineglass

**The wineglass slot.** smmUtils' `overdrunkSinks()` (KoLUtils) values the
wineglass sink at `smm.WineglassTurnValue` when set, else at a farming turn
(`valueOfAdventure`, else `smm.TurnValue`) less `smm.WineglassSlotValue` or its
own estimate of the off-hand from Item Drop, Meat Drop and Familiar Weight
(sachamm/KoLUtils#109; before that, a whole `valueOfAdventure`). The diet does
not subtract from that figure but replaces it (`smmDietCorrectSinks`), so the
off-hand is taken off once with either KoLUtils (#569):
without `smm.WineglassTurnValue`, a wineglass turn is worth `valueOfAdventure`
(else `smm.TurnValue`) less the slot cost, the turn value of the best owned
off-hand it displaces: its valued modifiers (`smmDietEffectModifiers`, Meat Drop,
Item Drop, Familiar Weight and the rest) less the wineglass's own. An off-hand
worth more than its modifiers (the Kramco's goblins) needs `wineslot=N` or
`smm.WineglassSlotValue`. `smm.WineglassTurnValue` is taken as your own net
figure. The sinks are then sorted again, so a dear enough off-hand puts the Beach
Comb first.

**The most efficient nightcap.** The overdrink is chosen with the finish's other
units by net value: the adventures that survive the cap at the turn value, the
ones past it at the best sink's (corrected) value, less the price. Since #542 the
finish always drinks one while the plan has an overdrink candidate (liver free,
not overdrunk, no other owner's hold): when no drink is worth its overflow, or
no sink can take it, the one that loses least is drunk and its adventures past
what the sink takes lapse (`plan.lapse`, valued at nothing). Other units are
still dropped rather than let lapse.

**A plain finish** (`diet.ash finish`, `diet.finish` before last call) keeps its
stop point: adventures over it are worth more spent sober, so it answers
`need_spend_down` and `diet.finish` spends down first. It no longer refuses a
projected rollover loss: with no sink it drinks anyway and says how many pass
the cap.

**Last call** (`finish lastcall overdrunk=0 burnturns=N`). Every `diet.finish`
exit that cannot spend the adventures over the stop point sober asks it:
rollover within the buffer, the labyrinth spend-down stopping at the rollover
buffer (#537), the turn split finding garbo not worth its ticket, garbo not
ready, `garbo.final` failed today on a labyrinth day (1.12 c: no garbo
spend-down, but no more waiting for the stop point), garbo's own call not called
or cut short, and a spend-down that does not settle. That finish never refuses
for the adventures held: it plans with them staying held, so its room under the
cap is 200 - rollover's gain - held, and what passes goes to the sink. `N` is
the turns that fit before the cutoff (`smmDBurnTurnsNow`: 0 inside it, on a
last-call day (seconds to last call - 200) / 9.2, otherwise no limit); the sink
takes at most N of them, the adventures already held past the cap first, and the
rest lapse in the plan's valuation. A last-call finish that still answers
`need_spend_down` is a task problem.

**The burn.** `goodnight.adv.excess` (and `goodnight`'s second check) spends
what would pass 200 with the best adventure rollover gear on the sinks, best
first: the wineglass (garbo), the Beach Comb, trick-or-treating on Hallowe'en. On
a last-call day it spends at most the turns that fit before last call. Without
Dinsey access a short garbo burn is skipped by the ticket guard (1.12 f): the
turns go to the next sink that needs no ticket (the Beach Comb; garbo `nobarf`
spends no Barf turns, so it is no sink). What no sink takes, or what does not fit
in time, lapses and the journal says how many and why
(`smmDLBurnExcess`). Inside the buffer `goodnight.adv.excess` starts no sink
(1.12 b) and its skip says how many lapse.

**Off-setting.** `smm.daily.crimboLastCallNightcap = false` ends the day at
those exits without the nightcap, as before plan 2.7. The setting keeps its name.
Agents changed no setting on the account.

**Limits.** The diet values the sink with the wineglass even on a day the burn's
garbo sink will be skipped by the ticket guard (no Dinsey access, under
`crimboGarboMinTurns`); the burn then uses the Beach Comb. The burn's order of
sinks is `overdrunkSinks()`'s, whose estimate of the off-hand counts fewer
modifiers than the diet's and does not see `wineslot=N`; at the default rates
the two differ by at most a tenth of a farming turn. Before
sachamm/KoLUtils#109 the burn did not take the off-hand off at all. A last-call finish
counts no `good_night_adv` turns (fax, Time-Spinner, locket, Daycare); when they
run before the burn they leave less to burn. Tested offline only.

Tests: `smmDietTest` (`testAlwaysNightcap`: the slot correction, the slot cost
from owned off-hands, a fixture where the slot cost flips big wine to small
wine, the forced nightcap with no sink, the time-limited sink, a last call
through the planner with 40 and 10 held, the plain finish to the stop point and
trimmed; `testLastCallAndD8`: a last call always `ok`), `smmDailySafeFinishTest`
(`testExcessBurn`: the no-Dinsey short burn on the Beach Comb, the partial burn
before the cutoff, no sink, `smmDBurnTurnsFrom`, every `diet.finish` exit asking
the last-call finish, the switch) and `smmDailyCrimboTest` (`testLastCallFinish`).

## Crimbo 2026 safe finish (issue #523, plan v5 1.12 a, b, c, e, f and 1.15)

On 2026-12-22 a long labyrinth left garbo too little time: garbo hit its own
rollover stop, `garbo.final` failed, about 45 turns went unspent, and the
rollover outfit, the shop close and the listing of 26,529 gems were skipped. Plan
v5 1.12 makes the end of a labyrinth day safe. Clause (d), `crimbo.store` straight
after the labyrinth, came with #524 (below).

**A labyrinth day** is marked (`_smm.daily.labyrinthDay`) when garbo runs
`nobarf` for the labyrinth (or because the map is down on an event day), when
`crimbo.labyrinth` starts, or when a critical task's exhaustion keeps the
labyrinth (below). `smmdaily decisions` never marks it.

**(a) Last call.** On a labyrinth day the rollover buffer is
`smm.daily.crimboLastCallMin` (25) minutes, never shorter than
`smm.daily.rolloverBufferMin`. Every site reads it through one reader,
`smmDRolloverBufferMinNow`: the engine's gate for turn-spending tasks, the
labyrinth's own stops, `garbo.final`'s and `diet.finish`'s fallbacks, the
overdrunk tasks and `goodnight`'s burn. `garbo.final` and `diet.finish` run
`garbo <n> nodiet` with n = min(adventures - stop point, floor((seconds to last
call - 200) / 9.2)); with n < 1 garbo is not called. For that call
`garbo_rolloverBuffer` is raised to `crimboLastCallMin` - 5 (never lowered); the
old value is saved in `smm.daily.garboRolloverSaved` and put back after the call,
or at the next run's start after a crash, unless it was changed by hand. When n
stops short of the stop point the rest cannot be spent this run (see (c)). The
runner's relaunch window still uses `rolloverBufferMin` (no runner change).
`crimboLastCallMin = 0` restores the old buffer and `garbo -<stop point>`.

**(b) garbo's rollover stop.** garbo throws "Eep! It's a mere N seconds until
rollover!" once rollover is closer than `garbo_rolloverBuffer`. A garbo run that
returns unfinished within that buffer (plus a minute) is a soft end on every
garbo call: no task problem, no stop, a journal note. The task stays open
(`garbo.final` is a shortfall, not a failure). On a labyrinth day no overdrunk
burn sink starts inside last call.

**When the finish spends the remaining turns (#788).** A successful
`garbo.final` worker can gain adventures and finish above the diet stop.
The task stays open. Its END checkpoint records the day and stop only when
garbo confirmed completion and the character returned sober and clear of
encounters and fences. If a successful `diet.finish` spend-down that day
reaches both that stop and the current stop (or lower) under the same
conditions, the engine writes DONE for `garbo.final` before drinking.
This adds no turns or calls. A skip, interrupted worker, rollover stop,
or nightcap alone cannot supply that evidence. A restart replays DONE and
still recovers an interrupted `diet.finish` separately.

**When last call limits both passes (#795).** If the final worker completed
its time-limited count cleanly and the finish also runs out of time, the
finish records how many adventures it held sober and both stop points.
Only a confirmed last-call nightcap writes DONE with that remainder.
This records a deliberate cutoff without claiming those turns were spent.
A failed worker, an interrupted nightcap or a disabled last call leaves
the shortfall open. Resuming the close replays the decision without farming.

**(c) After last call or a failed `garbo.final`.** `diet.finish` drinks the
nightcap at or under the stop point, or through the last-call finish
(`crimboLastCallNightcap`), which since #542 always drinks it. Turns
over the stop point that its garbo call leaves (garbo not called at last call or
by the ticket guard, garbo's own rollover stop, or the call cut at last call) go
to that last-call finish too; with `crimboLastCallNightcap = false` they wait and
the run has no nightcap. On a labyrinth day a failed `garbo.final` or
`diet.finish` does not stop the run: `TASK_ABORT` is still recorded, so the
runner's resume tries it again, and the run goes on to the finish. After a failed
`garbo.final` (`_smm.daily.garboFinalFailed`) `diet.finish` runs no garbo
spend-down; since #542 it asks the last-call finish instead of waiting. Either way `close.outfit` puts the rollover outfit on (when
`goodnight` has not), before any closing buy, then `crimbo.shop.close` and
`crimbo.store` run. All three are teardown tasks, and `close.outfit` is allowed
under the capacity lock. A run stopped before the close phase is left to the
runner's emergency dress-up, as before.

**(e) The labyrinth after a critical exhaustion.** On a labyrinth day the
exhaustion of `mp.bootstrap`, `diet` or `garbo` (the critical tasks before the
labyrinth since #419) or of `garbo.final` sends the run to crimbo.labyrinth and
the finish, every nightcap and close task, instead of teardown alone. When the day
is not marked yet (the diet failed before garbo), the labyrinth's own test
(`smmDCLabyrinthDay`) decides and marks it. The labyrinth stops waiting for garbo
when garbo is marked failed, or when this run skipped garbo after an exhaustion.
Tasks that wait for garbo (`garbo.final`, `diet.finish`, `close.spend`) still do.
The day stays `CRITICAL_EXHAUSTED`.

**(f) The ticket guard.** Without Dinsey access (`stenchAirportAlways`,
`_stenchAirportToday`) no garbo call without `nobarf` is launched for fewer than
`smm.daily.crimboGarboMinTurns` (40) turns, unless the turn split chose the count
with the ticket priced in. It covers `garbo.final`, `diet.finish`'s own garbo call
and the overdrunk burn's garbo sink (`goodnight.adv.excess` and `goodnight`).
`garbo.final` and `diet.finish` call garbo after their labyrinth spend-down, so
turns still over the stop point are ones the spend-down cannot take (map down,
stopped, ceiling, no vein at or above the floor): garbo runs anyway when the call
reaches the stop point, since the nightcap it unlocks is worth more than the
ticket, and is skipped when last call cuts it short. A skipped burn leaves the
excess to the next sink that needs no ticket (#542); what none takes lapses and
the journal says how many.
The turn split's own form of the guard in `diet.finish` ("turns < ticket") is 2.7's
(#516).

**Off-settings (1.15).** `crimboLastCallMin = 0` (this PR); `crimboZeroTurnCap = 0`,
`crimboGiantNewest`, `crimboVeinFloor` and `crimboVeinTool = false` (#471) and
`crimboGemAskMall = false` (#472) and `crimboLastCallNightcap = false` (#516) are
merged. `crimboGarboMinTurns = 0` also turns the ticket guard off. Clauses
(b), (c) and (e) have no setting.

**Tests.** `tests/ash/smmDailySafeFinishTest.ash`: the reader, n, the guard,
the soft rollover stop through the real garbo runner, the overdrunk burn, and
plan 1.12's four tests on the engine with stub tasks and a fixture clock:
`garbo.final` cut with 6 minutes left and 44 adventures over the stop point (no
nightcap, outfit on, `crimbo.store END`), the same at the stop point (nightcap,
`goodnight`'s outfit, store), `garbo` failing twice (`crimbo.labyrinth BEGIN`
follows), and 10 turns without Dinsey access (no garbo call, no ticket).

**(d) The store after the labyrinth (#524).** `crimbo.store.lab` (phase 5) runs
once a labyrinth day, as soon as `crimbo.labyrinth` is finished or failed for the
day. It runs 3.2's conversion, the 1-, 10- and 100-gem rows of `crimbo.shop.close`
from owned spare gems only (no mall gem is bought before the finish), when
`crimbo.shop.close` is on. Then it runs
`crimbo.store`'s deposits and listings. It is registered after `halloween`, which
runs only on Halloween, so in December it follows the labyrinth. On a Crimbo-order
day the grinds moved behind the labyrinth run first. It never runs outside a
labyrinth day, and `smm.daily.crimboStore = false` turns it off with the store. It
is part of the finish after a critical exhaustion (e) and is allowed under the
capacity lock. The close's `crimbo.shop.close` and `crimbo.store` still run, and
the second run is safe:
- **Conversion.** The day's make target is fixed at its first computation, and
  every copy made counts against it, so the close makes only what is left.
- **Listing.** Copies listed by either run count against the day's cap
  (`_smm.daily.crimboListed.*`).
- **Gem sales.** Gems sold between the two runs are kept as `accrued` for the
  next day's own-sales measurement (#404).
- **Chisel.** Only one is listed a game day.
- **Once-a-day reports.** The closed-store note and the reserve report are
  written once a day.

Tests: `tests/ash/smmDailyStoreAfterLabTest.ash` covers the readiness rule, the
real task table and the second-run rules. `smmDailySafeFinishTest`'s engine
scenarios check that `crimbo.store.lab` follows `crimbo.labyrinth` on every
labyrinth day, runs once a day, and waits outside one.
