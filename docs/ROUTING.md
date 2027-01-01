# ZoneClearer routing

This is the routing spec for ZoneClearer. The route is the heart of the addon. Every other screen is there to show the next stop on that route.

## Goals

The route should use the least total time and travel that still finishes the zone. It should not send the player to kill or loot something before a quest from the same hub that needs it is in the log. It should not walk the whole zone as one long tour. It should not take a flight when walking to nearby work is faster.

A good route looks like a town visit, then one loop through nearby work, then a return to town. The next loop starts from that town with a fresh visit.

## Ordered rules

These rules are applied in order. A later rule does not undo an earlier one.

1. Hub sweep. If the player is standing in a quest hub, the route first takes every available pickup and every ready hand-in in that hub. A hub is a cluster of pickup and hand-in people within about 150 yards, or the same town. Follow-up quests offered after a hand-in are part of that same visit when they stay in the hub. A delivery that is handed in inside the hub is finished before the player leaves.

2. Defer a trip that leads elsewhere. A hub pickup can wait when its objectives or hand-in are in another zone or at a distant hub, that place is not on the upcoming loop, and the player will come back to this hub before going there. The deferred pickup stays visible as a later loop. It is taken on the hub visit right before the trip that covers its destination. A Crossroads quest that sends the player to Ratchet or Thunder Bluff can wait until after the local loop. A quest is never deferred when its only giver would be out of the way later.

3. Shared targets, weighed by cost. If an area uses the same creature, object, or item as a quest the player has not accepted, a pickup from the same hub always comes before that area. A pickup from a distant hub comes first only when the extra travel costs no more than the time to redo the kills. Otherwise the nearby area is done now, and the distant pickup waits until the route goes to that hub anyway. Quest data supplies the creature, object, and item IDs, including the creatures that drop a required item.

4. Local loops. After the hub sweep, the route takes objectives and nearby stops within about 800 yards of the hub, grouped by area. It then returns to the hub. Work farther away is shown as later loops, not added to the current walk. The next loop starts from the hub with a fresh sweep.

5. Hand-in batching. Ready hand-ins at the same person, or at people within about 60 yards, stay together.

6. No far first stop. The route does not start more than 400 yards away while useful work remains within 400 yards.

7. Level fit. The scan only offers quests the player can take at the current level, race, class, and filters. The router orders those stops. It does not add quests the scan hid.

8. Elites and groups. Group and elite quests stay off the route unless that filter is on. When they are on, they are ordered by the same travel rules as other stops.

9. Flights. A flight is used only when it truly saves travel and no useful work is already nearby. A distant flight pickup does not outrank a hub sweep or a nearby objective.

10. Hearthstone. If the walk back to the bound home is longer than about two minutes and the hearthstone is ready, the route adds a step that says to hearth there. ZoneClearer reads the bind location and the hearthstone cooldown. It never uses the hearthstone. If the bind is not the hub the route returns to most, the route notes that binding there would save the walk back.

## Tie-breakers

When two stops satisfy the same rule, the nearer walking stop wins. Ready hand-ins win over pickups when the quest log is nearly full. A pinned stop stays first. A stop the player skipped stays off the route.

## Thunder Bluff

Thunder Bluff is four raised mesas: the central mesa, Elder Rise, Spirit Rise, and Hunter Rise. The only walks between mesas are the rope bridges. The only walks from a mesa down to the ground are the two lifts. A route that starts and ends on different mesas goes to a bridge landing, crosses, and continues. A route from a mesa to the ground goes to a lift. The route does not cross the open gap.

Undercity, Orgrimmar, Ironforge, and Darnassus were checked for the same cliff shortcut. Their walks use the city lifts, ramps, and roads already in the nav grid. They are not split into separate mesa graphs in this release.

## Known edge cases

- A single field pickup is not a hub. Standing next to one quest giver does not force every distant pickup ahead of an objective underfoot.
- Delivery quests have no kill or collect step. Their hand-in is the work, and a hub delivery is finished during the hub sweep.
- Quests whose objectives are outside the current zone stay on the outbound list. A local pickup for that quest can still be deferred under rule 2.
- Follow-up quests appear on the next refresh after a hand-in. The planner also inserts a hub follow-up when the hand-in is already on the route.
- A distant shared-target pickup can be left for later when the detour costs more than redoing a few kills.
- The planner does not know bag space or timed quests.
- Flight masters, recipes, books, and secrets in the hub are collected during the hub visit when they are already route stops. They do not outrank a required quest pickup.
- The session check replays pickups, objectives, and hand-ins. It estimates kill time and travel time. Mounted speed is used only at level 40 and above.

## Comparison route

The public comparison used for the Barrens is Joana's Classic Horde leveling guide, levels 12-15 and 16-20, at https://www.joanasworld.com/horde-12-20-barrens-stonetalonxxxx.html and the older full Horde guide at https://www.joanasworld.com/azerothOLD.htm. Joana's Crossroads opening accepts the town quests, including Wharfmaster Dizzywig, before leaving, then does the local loop and returns. ZoneClearer accepts the local Crossroads quests before leaving, holds Wharfmaster Dizzywig for a later loop, and ends the current route with a return to the Crossroads. Joana sometimes kills shared raptors before picking up the later Ratchet quest that uses them. ZoneClearer does the same when the Ratchet trip would cost more than those kills, and still picks up same-hub quests before the shared area.

Alliance comparison notes come from Joana's Elwynn, Westfall, Dun Morogh, and Loch Modan pages on the same site. Those guides also start in town, take the local quests, and finish a nearby loop before the next town.
