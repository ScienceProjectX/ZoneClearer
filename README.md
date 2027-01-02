# ZoneClearer

**Zone completion router and waypoint arrow for WoW: Forever (1.60.1).**

ZoneClearer picks a zone and builds a walking route through everything you haven't finished there, with a compact tracker, a built-in compass arrow, and dotted World Map / Minimap trails. It depends on **[QuestieDB](https://github.com/Questie/QuestieDB)**. Walking paths use nav and road data from **[Shortest Path Forever](https://github.com/cjber/shortest-path-forever)** by **cjber**.

## Features

- **Availability filters**: profession quests are hidden when you lack the required profession or skill, reputation-gated quests are hidden when your standing does not meet the requirement, and PvP/battleground quests follow the Dungeon/Raid/PvP checkbox (off by default). Quests that start only from a dropped item are labeled DROP. Collector's Edition, employee-gift, Legacy Reward, placeholder, and inactive holiday quests stay off the route. Talking to a quest NPC can also suppress a pickup that NPC is not actually offering.
- **Dungeon/Raid filter** (off by default): dungeon and raid quests are controlled by the `Dungeon/Raid` checkbox, while `Group/Elite` controls only open-world group and elite quests.
- **In-area pulse**: when you are inside the current objective area, the arrow becomes a pulsing emerald ring labeled `In area`.

- **Terrain-aware zone routing** across 54 WoW: Forever zones, covering quests you can pick up, quests in progress, and turn-ins, including gray, group and incoming cross-zone quests based on your filters. When nav data is installed, stop order uses walkable, road-preferring travel cost instead of straight-line distance. The routing rules are written down in [docs/ROUTING.md](docs/ROUTING.md).
- **World Map & Minimap breadcrumb trails**: a dotted trail follows the smoothed walking path to the current stop. Toggle with the Map Trail checkbox or `/zc trail`.
- **Library Books & Secrets**: 40 library books and 8 secrets are tracked automatically and added to the route (can be toggled).
- **Zone-unique recipes, companions, and profession trainers**: vendor, drop, and quest recipes and pets, plus expert, artisan, master, and specialization trainers. Pets route when enabled. Trainer routing is off until Profession Trainers is turned on in Filters; the Trainers checklist tab always lists them.
- **Zone-Unique Recipes**: vendor, drop, and quest-reward profession recipes unique to a zone are tracked, filtered by faction and learned professions, and added to the route. Open a profession window once so ZoneClearer can cache recipes that are not visible through spell checks alone.
- **Filters panel**: quest, collectible, navigation, and party toggles live in a pop-out panel beside the tracker (`Filters` button or `/zc filters`). The tracker only shows progress bars for categories that are on. Left-click a bar to hide and disable that category, then turn it back on in Filters; right-click to solo it. Recipes and trainers can be limited to My Professions, All Professions, or one profession.
- **Flight Master sync & flight-point routing**: open any flight master once so ZoneClearer can read your unlocked flight paths, then it routes you to the ones you're missing.
- **Outbound / Leaving Zone list**: turn-ins and breadcrumbs that lead out of the zone are kept in their own section with destination tags.
- **Quest log awareness**: shows `Log: X/Y` and never schedules a pickup when your quest log is full.
- **Party Sync** (opt-in): party members who enable it share zone progress and follow the route leader's next stops.
- **Party Progress**: while Sync Group is on in a party, a box under the tracker shows each member's progress on the quest the arrow is currently heading to, for example `3/8 collected` or `Complete`.
- **Party Quest Sharing**: a `Share (N)` button and `/zc share` share pushable quests your synced party members are missing, and newly accepted quests can be shared automatically.
- **Draggable custom minimap button**: left-click toggles the tracker, right-click toggles the zone checklist, Shift-click toggles the compass arrow, and dragging moves it around the minimap.
- **Click-to-focus**: left-click a Next Stops row to pin the arrow to that stop (click again to unpin); right-click still skips.
- **Nearby book/secret notice**: a chat notice and soft chime when you come within 60 yards of an uncollected library book or secret, with a cooldown so it does not spam.
- **Zone Cleared suggestions**: when a zone is cleared, the tracker suggests up to 4 next zones for your level; click one to switch.
- **Collapse to bar**: a `-` / `+` button beside the close button collapses the tracker to its title and the progress bars for categories that are on. The bars stay clickable while collapsed.
- **Instance-aware waypoint arrow**: the arrow hides automatically inside instances and comes back when you step outside.
- **Classic-styled UI** with a slim tracker, a zone checklist (Quests, Secrets, Recipes, Flights, Outbound), and a `/zc bug` diagnostics snapshot.
- **Drop and rare hover text**: hover a quest stop or checklist row to see the creatures that drop the item, or the rare you need to kill. The line shows level, a Rare tag when it applies, spawn count, and a Classic respawn estimate when one is known.
- **Next-target marks**: a star on the next vendor, quest giver, trainer, or flight master, and a cross on the nearest creature that still counts for a kill or drop. Marks appear once that nameplate is visible. In a group, only the leader marks, or an assist in a raid.

## Requirements

- WoW: Forever (Interface `16001`).
- [QuestieDB](https://github.com/Questie/QuestieDB) installed and enabled.

## Install via WowUp

1. In [WowUp](https://wowup.io/), select **WoW: Forever** as the game.
2. Open **Get Addons** and click **Install from URL**.
3. Enter `https://github.com/ScienceProjectX/ZoneClearer` and install.
4. Make sure QuestieDB is installed. Future releases appear under **My Addons** with an **Update** button.

Alternatively, download `ZoneClearer-vX.Y.Z-forever.zip` from the [Releases](https://github.com/ScienceProjectX/ZoneClearer/releases) page and extract it so you get `Interface\AddOns\ZoneClearer\ZoneClearer.toc`.

## Releases

Pushing a version tag such as `v1.8.0` runs the Release GitHub Action. It fetches Shortest Path Forever nav/road data, builds `ZoneClearer-vX.Y.Z-forever.zip` and `ZoneClearer-vX.Y.Z.zip`, and attaches both to the GitHub release. A tag push does not upload anything to CurseForge.

WowUp reads GitHub releases. After Shaun and Jamie confirm that build from WowUp, upload that same tag to CurseForge by running the **CurseForge** workflow from the Actions tab. Enter the tag, such as `v1.20.9`. That workflow downloads the Forever zip already attached to the GitHub release and uploads it to CurseForge project `1888239` for game versions `17629` and `17053`, using the matching CHANGELOG.md notes.

Each zip contains only the `ZoneClearer/` folder: the addon Lua/TOC/icon files, fetched `Nav/` and `Data/Road*.lua` files, and GPL license/credit files.

The ~35 MB nav/road payload is **not** stored in this git repository. Local checkouts still load; pathfinding falls back to straight-line distance until those files are fetched with `bash .github/scripts/fetch-spf-nav.sh`.

CurseForge uploads need a repository secret named `CF_API_KEY`. Create a token at [CurseForge authors API tokens](https://authors.curseforge.com/#/settings/api-tokens), then add it under GitHub **Settings → Secrets and variables → Actions**. The manual CurseForge workflow fails if that secret is missing. A tag push still publishes the GitHub release without it.

## Commands

| Command | What it does |
| --- | --- |
| `/zc` | Show or hide the tracker |
| `/zc help` | List commands and credits |
| `/zc zone` | Lock the route to your current zone |
| `/zc flights` | Open the checklist on the Flight Points tab |
| `/zc recipes` | Open the checklist on the Recipes tab |
| `/zc filters` | Open or close the Filters & Settings panel |
| `/zc checklist` | Open the zone checklist |
| `/zc pets` | Open the checklist on the Pets tab |
| `/zc trainers` | Open the checklist on the Trainers tab |
| `/zc arrow` | Toggle the compass arrow |
| `/zc trail` | Toggle World Map and Minimap breadcrumb trails |
| `/zc sync` | Toggle opt-in Party Sync and the Party Progress box |
| `/zc share` | Share pushable quests your party is missing |
| `/zc minimap` | Show or hide the minimap button |
| `/zc bug` | Open a diagnostics snapshot for bug reports |
| `/zc bug send` | Send that report to the developer, when a companion sharing tool is installed |
| `/zc refresh` | Rebuild the route |
| `/zc suppressed` | List quests auto-suppressed after talking to their NPC |
| `/zc unsuppress` | Clear auto-suppressed quests |
| `/zc reset` | Reset window positions |

## For other addons

ZoneClearer shares a small read-only view of the current route so another addon, such as an external map, can draw it. The shared table is `ZoneClearerAPI`. Its version number is 1.

- `GetVersion()` returns that version number.
- `GetChangeCounter()` returns a number that goes up whenever the route or trail changes.
- `RegisterCallback("RouteChanged", fn)` calls your function when that happens. The call is safe even if your function errors.
- `GetNextStops(max)` returns the next stops in order. Each stop has a kind such as quest, bank, trainer, or flight, a short title, the map id, x and y from 0 to 1, and an id when one exists.
- `GetTrail(maxPoints)` returns the current trail for the current map as x and y points from 0 to 1, thinned to at most `maxPoints` while keeping the shape. The result also includes the map id.
- `GetQuestAreas(max)` returns compact objective areas for active quests in the current zone: quest id, title, map id, a centre from 0 to 1, a rough radius in those same map units, and a small outline when one is known.
- `GetRouteSnapshot()` describes the current route. Its first stop includes kind, name, mapID, x, and y. A guard directions flag uses kind guardflag and is listed first while it is active.
- `ActiveGuardFlag()` returns the active guard flag as kind, name, mapID, x, and y, or nothing when no flag is active. Coordinates are from 0 to 1.
- `GetDebugLogging()` returns whether debug sharing is on. It is on unless the debugLogging setting is turned off.
- `GetDebugErrors(sinceId)` returns ZoneClearer's own recent errors. Each entry has an id, message, first stack lines, count, first and last time, and the ZoneClearer version. Pass the last seq you already read to get only newer entries.
- `GetPerfSummary()` returns the last 60 seconds of timing for the arrow, pathfinder, routing, zone scan, map pins, trail, snapshot, refresh, and the walking update. Each part has total milliseconds, call count, worst single call, and how many calls ran over 8 ms and over 16 ms.

The exact field names are in docs/ZC-TELEMETRY-API-CONTRACT.md.

If ZoneClearer is not ready yet, these calls return empty lists instead of failing. They do no extra work until another addon asks, and they reuse the last answer until the route changes.

## Credits

ZoneClearer would not walk the world nearly as well without these projects.

**[Shortest Path Forever](https://github.com/cjber/shortest-path-forever)** by **cjber** — thank you for the WoW: Forever walkable terrain nav grids, road network data, and pathfinding foundation. ZoneClearer's terrain-aware routes, walking distances, and breadcrumb trails stand on that work. Shortest Path Forever is GPL-3.0-or-later; release zips include its nav/road data and license notice.

**[QuestieDB](https://github.com/Questie/QuestieDB)** — thank you for the quest, NPC, object, and item database ZoneClearer reads for every stop, filter, and checklist row. QuestieDB is a required separate addon and is not bundled here.

**[CMaNGOS classic-db](https://github.com/cmangos/classic-db)** — thank you for the Classic creature spawn timers. ZoneClearer ships a compact respawn table for quest-drop and rare-objective creatures only. Those times are Classic estimates, not confirmed WoW: Forever timers. classic-db is GPL-3.0.

See [CREDITS.md](CREDITS.md) and [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) for full attribution and license notices.

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
