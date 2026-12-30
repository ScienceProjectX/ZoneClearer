# Credits

ZoneClearer is a zone-completion router for WoW: Forever. Several people and
projects make the walking routes, quest data, and trail drawing possible.

## Shortest Path Forever — cjber

Thank you to **cjber** and **[Shortest Path Forever](https://github.com/cjber/shortest-path-forever)**.

Shortest Path Forever is the reason ZoneClearer can walk around mountains,
cliffs, rivers, and walls instead of drawing a straight line through them.
Release packages include:

- WoW: Forever walkable terrain nav grids (`Nav/*.lua`)
- Painted road coverage (`Data/RoadCells.lua`)
- Baked road-edge ratios (`Data/RoadEdges.lua`)
- Spawn heights near another surface (`Data/Heights.lua`)
- Dungeon and raid door positions (`Data/Portals.lua`)

ZoneClearer's pathfinder also adapts Shortest Path Forever's format 4 grid
layout, road-cost model, and string-pulling approach so World Map and Minimap
breadcrumbs follow a natural walking line.

- Upstream: https://github.com/cjber/shortest-path-forever
- Author: cjber
- License: GPL-3.0-or-later
- Copyright: Copyright (C) cjber

Fetched Shortest Path Forever files keep their original generated-file headers
and the upstream GPL-3.0 license text (`ZoneClearer/Nav/SPF_LICENSE` in release
zips). Adapted decoding and routing notes live in `ZoneClearer/Pathfinder.lua`.

The ~35 MB nav/road files are **not** stored in this git repository. The
release workflow fetches and validates them at package time.

## QuestieDB

Thank you to the **[QuestieDB](https://github.com/Questie/QuestieDB)** project.

ZoneClearer depends on QuestieDB for quest, NPC, object, and item data. Without
that database the zone checklist, availability filters, and route stops would
have nothing reliable to read. QuestieDB is a separate required addon and is
not bundled with ZoneClearer.

- Upstream: https://github.com/Questie/QuestieDB

## License

ZoneClearer itself is GPL-3.0-or-later. See [LICENSE](LICENSE), [NOTICE](NOTICE),
and [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).
