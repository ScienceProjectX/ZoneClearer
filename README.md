# ZoneClearer

**Full-zone quest, library book, secret, and flight-path completion router for WoW: Forever.**

ZoneClearer looks at the zone you're in and builds a route through everything you haven't finished there yet:

- **Quests** – quests you can pick up or are working on in the zone, in shortest-path order, with a waypoint arrow pointing to the next stop.
- **Library books & secrets** – WoW: Forever's discoverable books and secrets (for example *Secrets of the Dreamers*), tracked as stops on the same route.
- **Flight points** – which flight masters in the zone you haven't unlocked yet. Open any flight master once so the addon can read your unlocked flight paths.
- **Checklist** – a full list of the zone's remaining stops, with tabs for quests/books and flight points.
- **Sync Group** (opt-in, off by default, per character) – when you and a party member both turn it on, ZoneClearer shares zone progress over addon chat and adds the stops your partner still needs to your route. It only works in a normal party, never in raids or random groups.

## Requirements

- **WoW: Forever** (Interface `16001`). Install into `World of Warcraft\_forever_\Interface\AddOns\`.
- **QuestieDB** (the Questie database addon for WoW: Forever). ZoneClearer lists it as a required dependency, so QuestieDB must be installed and enabled or ZoneClearer will not load.

## Install / update with WowUp

1. Install [WowUp](https://wowup.io/) and, at the top of WowUp, select **WoW: Forever** as the game version.
2. Go to **Get Addons** and click **Install from URL**.
3. Paste the repository URL: `https://github.com/ScienceProjectX/ZoneClearer` and click install.
4. Make sure **QuestieDB** is installed too.
5. Later, when a new release is published here, WowUp shows ZoneClearer under **My Addons** with an **Update** button.

WowUp installs from the zip attached to the GitHub release. For WoW: Forever it picks the zip whose name ends in `-forever.zip`, so every release includes `ZoneClearer-vX.Y.Z-forever.zip` (plus an identically named copy `ZoneClearer-vX.Y.Z.zip` for manual installs).

## Manual install

1. Download `ZoneClearer-vX.Y.Z-forever.zip` from the Releases page of this repository.
2. Extract it so you have `World of Warcraft\_forever_\Interface\AddOns\ZoneClearer\ZoneClearer.toc`.
3. Install QuestieDB the same way, then restart the game or type `/reload`.

## Commands

| Command | What it does |
| --- | --- |
| `/zc` | Show or hide the tracker |
| `/zc show` / `/zc hide` | Show / hide the tracker |
| `/zc zone` | Lock the route to your current zone |
| `/zc checklist` (or `/zc list`) | Open the zone checklist |
| `/zc flights` | Open the checklist on the Flight Points tab |
| `/zc arrow` | Toggle the waypoint arrow |
| `/zc sync` | Toggle opt-in Sync Group |
| `/zc refresh` | Rebuild the route |
| `/zc reset` | Reset window positions |
| `/zc bug` (or `/zc diag`) | Open a copy-ready diagnostics snapshot for bug reports |

`/zoneclearer` works in place of `/zc`.

## License

MIT – see [LICENSE](LICENSE).
