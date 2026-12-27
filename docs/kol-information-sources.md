# Known Kingdom of Loathing information sources

Much real-time Kingdom of Loathing (KoL) spading—new Items of the Month (IoTMs), seasonal events such as Crimbo, challenge paths, and mechanics changes—happens on Discord (especially the Ascension Speed Society / ASS server). Discord channels are gated behind authenticated accounts, are not search-indexed, and have no public read-only mirror, so automated agents and anyone without Discord access cannot read them directly.

Almost all confirmed spading lands quickly in the public sources below, often within hours.

## Fastest sources for raw mechanics and data

### 1. KoLmafia GitHub (`kolmafia/kolmafia`)

- **Repository:** <https://github.com/kolmafia/kolmafia>
- **Best for:** exact game mechanics, formulas, preference names, drop rates, monster/item stats, choice numbers, and newly added content.
- **Where to look:**
  - Recent **Pull Requests** and **Issues**: spaders frequently open PRs and issues right as mechanics are confirmed on Discord, often documenting formulas and edge cases in the PR description and comments.
  - `src/main/resources/data/`: authoritative data tables (`items.txt`, `monsters.txt`, `modifiers.txt`, `npcstores.txt`, `restores.txt`, `adventures.txt`, etc.).
  - `src/main/java/net/sourceforge/kolmafia/`: request parsing, choice handling, and preference tracking.
  - `src/test/root/request/`: captured HTML fixtures for new zones, encounters, and choice adventures.

### 2. Loathers (`loathers.net` and `github.com/loathers`)

- **Site:** <https://www.loathers.net/>
- **IoTM & mechanics analyses:** <https://www.loathers.net/analysis/>
- **GitHub org:** <https://github.com/loathers>
- **Mall price history:** <https://pricegun.loathers.net/> (also queried via its API by scripts in this repo)
- **Best for:** detailed IoTM write-ups, reference sheets, and active script implementations of newly spaded mechanics and routing.
- **Key repositories:**
  - `loathers/libram`: shared resource helpers, constants, and mechanics logic (updated rapidly for new IoTMs and events).
  - `loathers/garbage-collector` (`garbo`), `loathers/autoscend`, `loathers/TourGuide`, and event-specific repositories: encode current optimal aftercore/ascension usage and event strategies.

## Community wikis, summaries, and forums

### 3. Official KoL Wiki

- **Main site:** <https://wiki.kingdomofloathing.com/>
- **Recent changes:** <https://wiki.kingdomofloathing.com/Special:RecentChanges>
- **Best for:** general item, zone, quest, monster, skill, and spading documentation. Watching `Special:RecentChanges` during an event or right after an IoTM release tracks discoveries as wiki editors transcribe findings from Discord.
- **Fallbacks / history:** the Coldfront wiki (<https://kol.coldfront.net/thekolwiki/>) and Wayback Machine (<https://web.archive.org/>) remain useful for historical revisions or pages missing from the newer wiki.

### 4. KoLmafia Wiki and Forums

- **Wiki:** <https://wiki.kolmafia.us/>
- **Forums:** <https://kolmafia.us/>
- **Best for:** ASH and JavaScript runtime functions, modifier maximizer syntax, CLI commands, bug threads, and KoLmafia scripting conventions.

### 5. Reddit (`r/kol`)

- **Subreddit:** <https://www.reddit.com/r/kol/>
- **Best for:** megathreads for seasonal events (such as Crimbo), monthly IoTMs, and challenge paths, where players post readable summaries of Discord spading and link public Google Sheets.

### 6. Official KoL Forums and in-game chat

- **Forums:** <https://forums.kingdomofloathing.com/>
- **In-game channels:** `/games`, `/newbie`, and clan chat.
- **Best for:** official announcements, slower-moving event summaries, and direct player questions without leaving the game.

## Verification note

When updating scripts or valuation docs from these sources, prefer primary verifiable artifacts—`kolmafia/kolmafia` data/code/PRs, `loathers/libram` or `garbage-collector` source, captured HTML fixtures, and local KoLmafia observations—over second-hand summaries, and note when a mechanic is still unspaded or awaiting confirmation.
