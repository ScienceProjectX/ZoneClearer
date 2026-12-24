# Third-party licenses

ZoneClearer is licensed under the GNU General Public License v3.0 or later.
See [LICENSE](LICENSE).

## Shortest Path Forever

Release packages of ZoneClearer include navigation and road data from
[Shortest Path Forever](https://github.com/cjber/shortest-path-forever)
by cjber, licensed under GPL-3.0-or-later.

Those files are **not** stored in this git repository. The release workflow
fetches them at package time:

- `Nav/*.lua` — packed continent walking grids (`ShortestPathForeverPathData`)
- `Data/RoadCells.lua` — painted road coverage per nav cluster
- `Data/RoadEdges.lua` — baked road-edge ratios
- Shortest Path Forever `LICENSE`

ZoneClearer's pathfinder (`ZoneClearer/Pathfinder.lua`) decodes the format 4
nav grids, road coverage, and road-edge ratios so routes and breadcrumb trails
can follow walkable ground and prefer roads. The decoder, road-cost model
(off-road factor 1.5), cluster layout (`T = 1600/3`, 67 cells), and
string-pulling approach are adapted from Shortest Path Forever's
`Routing/PathGrid.lua` and related bake comments. Original copyright and
GPL-3.0-or-later terms for that work remain with cjber / Shortest Path Forever.

Fetched Shortest Path Forever files keep their original generated-file headers.

## QuestieDB

ZoneClearer depends on the separately installed QuestieDB addon. QuestieDB is
not bundled.
