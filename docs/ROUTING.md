# ZoneClearer routing

This is the routing spec for ZoneClearer. The route is the heart of the addon. Every other screen is there to show the next stop on that route.

## Goals

The route should use the least total time and travel that still finishes the zone. It should not send the player to kill or loot something before the quest that needs it is in the log. It should not walk back and forth between the same places. It should not take a flight when walking to nearby work is faster.

A good route looks like a town visit, then a loop through nearby work, then a return to town to hand quests in, then the next trip.

## Ordered rules

These rules are applied in order. A later rule does not undo an earlier one.

1. Hub sweep. If the player is standing in a quest hub, the route first takes every available pickup and every ready hand-in in that hub. A hub is a cluster of pickup and hand-in people within about 150 yards, or the same town. Follow-up quests offered after a hand-in are part of that same visit when they stay in the hub. A delivery that is handed in inside the hub is finished before the player leaves.

2. Defer a trip that leads elsewhere. A hub pickup can wait when its objectives or hand-in are in another zone or at a distant hub, that place is not on the upcoming loop, and the player will come back to this hub before going there. The deferred pickup stays on the route as a later stop. It is taken on the hub visit right before the trip that covers its destination. A Crossroads quest that sends the player to Ratchet or Thunder Bluff can wait until after the local loop. A quest is never deferred when its only giver would be out of the way later.

3. Shared targets. If an area uses the same creature, object, or item as a quest the player has not accepted, and that quest can be picked up from a reachable giver, the pickup comes before the area. Quest data supplies the creature, object, and item IDs, including the creatures that drop a required item. Raptor Thieves is picked up before raptor kills. If Raptor Horns is still available and the upcoming work kills those same raptors, Raptor Horns is picked up before that area too.

4. Area loops. After the hub sweep, objectives are grouped by area. Every overlapping objective in one area is done together. The route then returns to the hub so hand-ins can be batched.

5. Hand-in batching. Ready hand-ins at the same person, or at people within about 60 yards, stay together.

6. No far first stop. The route does not start more than 400 yards away while useful work remains within 400 yards.

7. Level fit. The scan only offers quests the player can take at the current level, race, class, and filters. The router orders those stops. It does not add quests the scan hid.

8. Elites and groups. Group and elite quests stay off the route unless that filter is on. When they are on, they are ordered by the same travel rules as other stops.

9. Flights. A flight is used only when it truly saves travel and no useful work is already nearby. A distant flight pickup does not outrank a hub sweep or a nearby objective.

10. Hearthstone. Returning to a bound inn can beat a long walk back to the hub. ZoneClearer does not yet plan a hearthstone return. Long walks back to town are still walked, and that remains a known gap.

## Tie-breakers

When two stops satisfy the same rule, the nearer walking stop wins. Ready hand-ins win over pickups when the quest log is nearly full. A pinned stop stays first. A stop the player skipped stays off the route.

## Known edge cases

- A single field pickup is not a hub. Standing next to one quest giver does not force every distant pickup ahead of an objective underfoot.
- Delivery quests have no kill or collect step. Their hand-in is the work, and a hub delivery is finished during the hub sweep.
- Quests whose objectives are outside the current zone stay on the outbound list. A local pickup for that quest can still be deferred under rule 2.
- Follow-up quests appear on the next refresh after a hand-in. The planner also inserts a hub follow-up when the hand-in is already on the route.
- Shared-target pickups from a distant hub can add travel. The route accepts that travel rather than killing the shared mobs twice.
- The planner does not know the player's hearthstone bind, bag space, or timed quests.
- Flight masters, recipes, books, and secrets in the hub are collected during the hub visit when they are already route stops. They do not outrank a required quest pickup.

## Comparison route

The public comparison used for the Barrens is Joana's Classic Horde leveling guide, levels 12-15 and 16-20, at https://www.joanasworld.com/horde-12-20-barrens-stonetalonxxxx.html and the older full Horde guide at https://www.joanasworld.com/azerothOLD.htm. Joana's Crossroads opening accepts the town quests, including Wharfmaster Dizzywig, before leaving, then does the local loop and returns. ZoneClearer now also accepts the local Crossroads quests before leaving. It may hold Wharfmaster Dizzywig until after that local loop, then take it before the Ratchet trip, which is the deferral rule above. Joana sometimes kills shared raptors before picking up the later Ratchet quest that uses them. ZoneClearer picks that quest up before the shared area.

Alliance comparison notes come from Joana's Elwynn, Westfall, Dun Morogh, and Loch Modan pages on the same site. Those guides also start in town, take the local quests, and finish a nearby loop before the next town.
