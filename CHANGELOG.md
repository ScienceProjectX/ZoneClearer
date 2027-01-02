# Changelog

All notable changes to ZoneClearer for WoW: Forever (1.60.1). Newest version first.

## v1.20.11
- Recipe: Savory Deviate Delight is a rare drop from ordinary Barrens creatures, not from Deviate mobs or Wailing Caverns. It stays on the recipe checklist as something to watch for while questing, and the route no longer sends you to a made-up spot for it.
- Other rare world-drop recipes are handled the same way: Cooked Crab Claw in Westfall and Darkshore, and Succulent Pork Ribs in Loch Modan and Redridge. They stay on the checklist and are left out of Next Stops, the arrow, and the time estimate.
- A few drop recipes and pets pointed at the wrong creature or the wrong place. Runn Tum Tuber Surprise comes from Pusillin in Dire Maul. Flask of the Titans comes from General Drakkisath in Blackrock Spire. Heavy Scorpid Shoulders drops from Blackrock Battlemasters in the Burning Steppes. Elixir of the Mongoose drops from Jadefire Rogues in Felwood and Legashi Rogues in Azshara. Dark Whelpling, Emerald Whelpling, and Hyacinth Macaw now point at the creatures that drop them.

## v1.20.10
- After login, the ZoneClearer window could stay blank even though party sync had linked. The addon treated a hidden gossip panel as an open quest window, so the first refresh waited for a close that never came. The window now checks whether the gossip or quest window is actually on screen, and a startup wait longer than about 5 seconds paints anyway when no giver window is open.
- A version tag still publishes the GitHub release only. CurseForge waits until that GitHub build has been checked in WowUp.

## v1.20.9
- Versions 1.20.7 and 1.20.8 were pulled. After login or reload, the ZoneClearer window could stay blank, with an empty quest log count and empty next stops, until a manual refresh. This version fills the window on its own after login.
- The first paint no longer depends only on the login timer. If that timer never fires, the window still fills a moment later. A startup refresh that is skipped or does not finish is written to the debug error list.
- Party sync keeps trying to link, but the retries slow down from 2 seconds up to 30 seconds instead of pinging every second. Partners on different connected realms still pair.
- A version tag now publishes the GitHub release only. CurseForge is updated later, by hand, after the GitHub build has been checked in WowUp.

## v1.20.8
- After a reload, the ZoneClearer window fills in again. The first refresh is retried until the bars, next stops, and quest log count are actually shown. A refresh that fails is recorded so it can be seen in the debug notes. Skipped stops are left as they were.

## v1.20.7
- Party Sync starts again after a reload while you are already grouped, and it keeps asking until your partner answers. A ping that arrives before the zone scan finishes is answered as soon as the scan is ready. The status line now says whether it is waiting for a reply, the partner has sync off, the partner needs to update, or you are synced with that person. ZoneClearer 1.20.5 and 1.20.6 can still sync with this version.
- The time left to clear a zone now follows the remaining route: walking time plus a short stop at each objective. One minute is written as 1 minute, and times over an hour are shown in hours.
- Next-stop distances were already walking distances from you, not a mix of straight-line and path distances, except for a partner's shared stop. Those shared stops now use the same walking distance.

## v1.20.6
- Walking and questing no longer rebuild the whole route about once a second. ZoneClearer waits until a quest, an objective count, the zone, or shared party progress actually changes. Repeats of the same quest log, bag, or party message are ignored. The arrow distance still updates as you move.
- A route rebuild is spread across frames, and the previous route stays on screen until the new one is ready. Path searches also stop at a short frame budget and continue on the next frame.
- Party Sync is on by default. Existing characters get it turned on once. If you turn it off after that, it stays off. Party messages only rebuild the route when the shared state changed, and outgoing updates go out only when your own progress changed.
- /zc perf now lists why a refresh ran or was skipped.

## v1.20.5
- When a quest giver offers more than one quest, every quest on that window can be clicked again. ZoneClearer no longer refreshes or rebuilds that window while you are choosing.
- Clicking a quest in the quest log or on the map works again. ZoneClearer no longer opens and closes quest headers while it reads your log, and it no longer changes which quest is selected.
- ZoneClearer no longer replaces the game's error handler, and the map trail no longer hooks the map in a way that can block Blizzard clicks.

## v1.20.4
- Walking no longer hitches every second. The arrow distance still updates as you move. ZoneClearer rebuilds the route after a longer walk, or when quests change, instead of scanning the whole zone on every short step.
- While we are building and testing, ZoneClearer can share its own error notes and a short performance summary with the developer to help fix problems. Other addons' errors are left alone. You can turn that sharing off.

## v1.20.3
- In Thunder Bluff the walking route now uses the rope bridges between the mesas and the lifts down to the ground. It no longer draws a line across the open gap or off a cliff.
- You can hide the route and pins on the world map, and separately on the minimap. Both stay on unless you turn them off. The arrow and the route itself keep working.
- Pause guidance hides the arrow, the panel, the map routes and pins, and the guard flag stop all at once, so another guide's directions are easier to follow. Resume puts back what you had. ZoneClearer keeps tracking your quests while paused. Use the minimap button menu or /zc pause.

## v1.20.2
- The arrow distance now keeps up while you move. It no longer stays stuck on an old number, including for a pet vendor in another town. If the stop is on another map, the arrow names that place instead of showing a yard count that cannot be trusted. If your position cannot be read, the arrow says so instead of leaving the last number on screen.

## v1.20.1
- When a city guard marks a place on the map, the arrow and the next-stop list now point there first. The stop is labeled as guard directions, not as a quest. It clears when you arrive, when a new guard flag replaces it, when you leave that zone, or after 10 minutes. Then the normal route comes back. You can turn this off in the filters. It is on unless you turn it off.

## v1.20.0
- After the hub visit, the route now plans one local loop and then points you back to town. The rest of the zone waits as later loops, so the arrow does not walk the whole zone in one trip.
- A pickup in another town is no longer forced ahead of nearby work when that trip would cost more time than the kills it saves. Pickups in the same hub still come before the shared kills.
- When the walk back to your hearthstone home is long and the hearthstone is ready, the route can suggest using it. ZoneClearer never uses the hearthstone for you. It also notes when binding at the hub you return to most would save that walk.
- The route check now plays through a zone: pick up, finish, hand in, and plan the next loop, with time for travel and the work at each stop.

## v1.19.1
- When you are in a quest hub, the route now takes the local pickups and ready hand-ins before it sends you out to kill or collect. Follow-up quests offered after a hand-in are included when they stay in that hub.
- A hub quest that sends you to another town or another zone can wait until the hub visit right before that trip, as long as you will come back first. It stays on the route as a later stop. If that quest uses the same creatures, items, or objects as the upcoming loop, it is picked up now.
- After the hub visit, the route groups nearby objectives into one loop and then returns to town. A pickup that shares targets with an area comes before that area, so those kills are not wasted.

## v1.19.0
- ZoneClearer can now share anonymous route details with the developer to help find and fix routing problems. The shared details cover the current route, nearby work, and whether a stop was finished or skipped. They do not include character, account, guild, or player names, and they do not include the combat log.

## v1.18.2
- Accepted quests stay on the route even when their quest log header is collapsed. Explore steps, item collection, and delivery hand-ins in the same zone show up again, including just after you accept a quest or turn one in.
- The route finishes nearby work before it sends you to a distant flight. A shorter full loop no longer starts with a far stop while something useful is still close by.
- Map pins now show one readable icon for each stop type, a route number, and a count when several stops share a town spot. Hovering a pin lists the stop names. The same pins are used on the minimap.

## v1.18.1
- The arrow card no longer says to check above or below you just because you are standing in the open near a stop. That line now appears when you are indoors, when the stop is in a place with more than one level, or after you have waited in the area for a while without the objective changing.
- The automatic target markers were removed. WoW Forever blocks addons from placing marks, and that caused a warning popup. If you had turned on friendly nameplates for those marks, ZoneClearer puts your previous nameplate settings back.

## v1.18.0
- When party sync is linked, the tracker and quest list can show each synced member's objective counts next to yours, such as 4/8 and a party member at 6/8. This is on unless you turn off Show party objective progress.
- Hunters get a reminder, on by default, when ammo is below 400 or the pet is short of food, before the route leaves a town that has a suitable vendor. The reminder adds an optional stop at the nearest vendor. You can turn the reminder off or change the ammo amount.
- Ready turn-ins at the same person, or at people within about 60 yards, are kept together so you finish that stop before heading back out.
- The diagnostics report now covers party objective progress, the hunter reminder, and turn-in batching.

## v1.17.1
- The first time party sync links with a party member in a session, ZoneClearer prints a short local note naming that person and saying you can turn sync off in options. The same person is not announced again until you reload.
- The Party Sync option now explains what it shares with the party.

## v1.17.0
- A new Show zone reputation option is off unless you turn it on. When it is on, the main window lists the factions you can gain reputation with in the current zone. Each row shows the faction name, your standing, and a bar toward the next standing. The list also notes how much reputation the remaining zone quests can still give.
- The diagnostics report now says whether zone reputation is on, which factions it found, and how much reputation is still available there.

## v1.16.1
- If a companion sharing tool is installed, /zc bug now mentions /zc bug send, and that command sends the diagnostics report to the developer. The shared report leaves out your character name and realm. Without that tool, ZoneClearer behaves as before.
- Errors that ZoneClearer already catches can also be passed to that sharing tool once each. Nothing extra happens when the tool is not installed.

## v1.16.0
- When your next stop is a person, such as a vendor, quest giver, trainer, or flight master, ZoneClearer puts a star on them once their nameplate is in view. When the stop is a kill, or loot that drops from creatures, it puts a cross on the nearest living creature that still counts, and moves the cross when that creature dies. Nick suggested this.
- Marking is on unless you turn off Mark my next target. In a group it marks only if you are the leader, or an assist in a raid, and you can leave it off while grouped. Friendly nameplates stay as you set them unless you turn on the option that shows them so vendors can be marked.
- A mark you placed yourself is left alone. The diagnostics report shows whether marking is on, the last star and cross, and why a mark was skipped.

## v1.15.19
- Walking no longer hitches the game. The arrow, the route refresh, and the shared route data used by other addons now reuse work already done, and path finding spreads its heavier steps across frames. Turning the map trail off still leaves the arrow guiding you. Quest count and bag updates no longer restart the background scan of every other zone.

## v1.15.18
- The waypoint arrow shows the distance to your next stop again, and it turns to follow the walking trail instead of staying stuck a few yards away.

## v1.15.17
- Other addons can now show your ZoneClearer route, for example on an external map.

## v1.15.16
- Walking trails now follow a nearby road when the road runs the same way, and they trace the road's curves. A road that is well off to the side is left alone, and the trail leaves the road near a stop that sits beside it. The trail goes around water and steep hillsides, and it stays a short way off the shoreline and the mountain edge. Corners on open ground are rounded, but the rounded line does not cut back through water or up a steep face. The arrow and the distance follow this same route.

## v1.15.15
- Banked quest items now use the quest log's remaining count. If you already have some of the item in your bags, the bank line shows how many are still needed, and it still says when the bank would finish the quest. Two quests that need the same item no longer both claim the same bag or bank stack. Quest-starting items are found from the quest data even when the item list does not name the quest.

## v1.15.14
- Hover the bank stop to see which useful items are waiting there. Quest items come first, then items that start a quest, then recipes and pets. A quest line shows how many are in the bank and how many you still need. A starter line names the quest it begins. Recipes and pets still show what they teach or that they are a pet. If you cannot use a recipe yet, the line says which skill is still too low. If a starter needs a higher level, the line says so and does not send you to the bank. The tracker and arrow still show only the short count. If the names come from your last bank visit, the tooltip says so. When the bank can finish a quest item, the farming stop says the item is in the bank. Zones without a bank keep that note on the quest stop instead.

## v1.15.13
- Hover a quest stop or checklist row to see which creatures drop the item, or the rare you need to kill. Each line shows the name, level, a Rare or Rare Elite tag when it applies, how many places that creature appears, and a Classic respawn estimate when one is known. If only a rare drops the item, the tooltip says you may have to wait. Finished objectives stay quiet.

## v1.15.12
- Long walking trails stay on the road again, including the trip from the Crossroads inn to Ratchet. Stairs, lifts, and cave mouths still use the extra floors when the start or the stop is on one of them.

## v1.15.11
- The dungeon checklist no longer reads the whole quest database every time the tracker refreshes inside an instance. It builds that dungeon's list once, then only updates progress. A quest already in your log is also listed when its objective is inside the dungeon, even if the quest is sorted under an outdoor zone.

## v1.15.10
- When you enter a dungeon or raid, the tracker shows that place's quests, books, and recipes, with progress. Quests already in your log come first, then quests you can still pick up, then ones you have finished. The arrow, trail, and distances stay hidden inside, because the game does not give a position there.
- Leaving returns the tracker to the zone you were using, including a zone you set by hand. Battlegrounds and arenas keep the normal zone list. Dungeon routing stays off unless you turn it on, and entering a dungeon does not add dungeon stops to your outdoor route.
- If a dungeon has no quest, book, or recipe data, the tracker says so. Skip and Restore Skipped work on the dungeon list too.
- The World Overview column icons stay above their numbers while the list scrolls.

## v1.15.9
- The World Overview column icons now sit above their own numbers, including after the window is resized.
- A scanned zone with nothing for your character no longer says Cleared. It says Nothing here for you, and Hide cleared still hides that row. A zone you actually finished still shows Cleared.

## v1.15.8
- Walking routes now follow stairs, lifts, and cave mouths when the map data knows about the extra floors. The arrow and the trail lead you to the lift or the cave entrance instead of pointing through the floor or the hill. If the addon cannot tell which floor you are on, it keeps the earlier route and still says to check above or below you.
- Dungeon and raid stops lead to the outside door, including doors inside caves such as Wailing Caverns and the Deadmines. The route ends at the door, because there is no walking map inside.
- Spawn heights from the walking map data put a stop on the floor where that person or object actually stands, when that height is known.

## v1.15.7
- Walking trails now stay on the road for long trips such as Crossroads to Ratchet. The route still follows the road after the search finishes, instead of being pulled into a straight line across open ground. If a trail does fall back to a straight line, the diagnostics report says why.

## v1.15.6
- The world overview is now a scrolling table, grouped by continent. Each zone shows what is left for quests, books, recipes, and pets, with a dash when nothing remains. Zones that have not been scanned say so, cleared zones show a check, and a click sets that zone as the active one. You can sort the list, hide cleared zones, and read trainer and other-character details in the row tooltip.

## v1.15.5
- In the Deathknell crypt, the arrow no longer treats the nearby doorway as already reached. While you are still inside, it keeps pointing to the way out and shows the distance. If the arrow cannot tell which way you are facing, the note says to find the exit.
- If you and the next person are in the same building, cave, or crypt, the arrow goes straight to them and can show the arrival mark. If you are outside, it still points straight to an indoor stop. If you are in one building and the stop is in another, it leads you out first. If it cannot tell whether a nearby stop is in the same building, it keeps the normal arrow and distance and does not hide the arrow behind the arrival mark.
- If you stand at a stop for a few seconds and nothing happens, the arrow box says to check above or below you. That line stays off during fights, death, flight, and open quest, gossip, bank, or trainer windows, and it does not appear for kill or gather areas.
- Checklist action buttons are wide enough for labels such as Mark Known, and every button in that column keeps the same width. The quest log count sits fully beside the help button, and the pace line no longer touches the footer divider.

## v1.15.4
- When you are indoors, the tracker no longer squeezes the exit hint into the distance. A small door mark sits before the distance, and the arrow box shows the indoor note on its own line. The arrow box grows to fit its lines, and long row text ends before the Skip button.

## v1.15.3
- Fixed a tracker that could open twice, stay blank, show an empty quest log count, and hide the minimap button. The tracker is created only once, and a problem in one part of the refresh no longer blanks the rest of the window. Map pins no longer attach themselves directly to the minimap.

## v1.15.2
- The tracker remembers how quickly you finish stops in each zone, even after you log out. When a zone is nearly done, it says how many stops are left. Before it has enough pace data, it shows a rough time estimate instead of saying it is still learning.

## v1.15.1
- If you are indoors and the next stop is outside, the arrow now points to the way out first. After you leave, it goes back to the real stop. This covers the Deathknell crypt, Northshire Abbey, Anvilmar, Aldrassil, the Valley of Trials, Camp Narache, and several mines, caves, and inns.
- If you are indoors and ZoneClearer does not know the exit, the tracker says so next to the distance so the straight-line number is not taken as a short walk.
- The tracker, checklist, and other resizable windows now keep their bars, rows, and buttons inside the frame when you make the window narrower. Long names end with an ellipsis, and each window has a minimum size so the header buttons cannot spill out.
- On the ZoneClearer settings page, Show Advanced sits beside the title and no longer covers a checkbox. Extra settings appear under an Advanced heading, and the list scrolls if it is taller than the page.

## v1.15.0
- The tracker, checklist, overview, and settings now share one cleaner look, and those windows can be resized. Each character keeps the window positions and sizes.
- A short tour explains the arrow, Next Stops, the checklist, Skip, and settings the first time you play. The question mark button and /zc help can open that help again.
- Buttons and settings have short tips, and skipping, restoring, or turning on party sync prints a short message.
- Settings are split into Basic and Advanced. The usual defaults are enough for a new character.
- A one-time tip appears the first time you join a group or the first time town routing has something to say.
- Profession trainers stay off the route and the tracking bar unless you can learn new ranks there right now. Then ZoneClearer adds the trainer stop and a short line, and removes that line after you train. Other trainer details stay in the overview.
- Left-click the minimap button to show or hide ZoneClearer. Right-click opens a short settings menu. You can hide the button.
- Next Stop and Skip can be bound in the game key bindings.
- After a few finished stops, the tracker estimates how long the rest of the zone should take.
- The overview can also show which zones are still open on your other characters.
- Route stops can show as map pins. Turn that off in Advanced settings.
- When a zone is fully cleared, ZoneClearer shows a short notice and summary. Turn that off in Advanced settings.

## v1.14.0
- Checklist Skip on an in-progress quest now skips the same real stops that Next Stops Skip uses, including each objective stop.
- Hub routing now groups nearby town pickups and turn-ins with flight masters and innkeepers, then finishes that town before leaving. Elite and Group tags stay the same, and solo routes still leave group and elite quests out unless Group / Elite is on.
- ZoneClearer now has a settings page in the game options. /zc options opens it. Filters and the other slash commands still work.
- The world overview can fill in zones you have not visited. It does that slowly while you are idle and out of combat, and it refreshes those counts when quests or bags change. This is on by default and can be turned off in settings.

## v1.13.0
- Recipe, pet, trainer, and reputation checks now read the Forever client correctly, so known spells, bag items, and faction standing show up as expected.
- Learning a profession spell or updating a trade skill list refreshes the route without waiting for a zone change.
- Zone scans do less repeated work, the tracker skips redraws while it is hidden, and path costs no longer keep unused walking lists in memory.
- Next Stops and the checklist now have a Skip button. Skipped stops still come back with Restore Skipped. Your corpse and a party leader stop cannot be skipped.
- Hub routing keeps nearby town and flight-point stops together. Turn it off in Filters or with /zc hubs.
- Group and elite stops are tagged on the stop list. Solo routes still leave those quests out unless Group / Elite is on.
- Party sync retries when a partner looks out of date, can share the skip list, and can follow the leader route. Raid sync stays off. Use /zc follow and the Shared Skip List filter.
- /zc overview opens a world panel of what is left in each zone. It uses the last visit for that zone and does not rescan every zone on each refresh.
- The Hidden checklist tab and /zc hidden show why a quest is not on the route, such as reputation, skill, or a missing earlier quest.
- When several tracked recipes or pets are in the bank, the route adds a bank stop in towns that have a bank.
- Quiet combat mode holds checklist and tracker redraws until the fight ends. Toggle it in Filters or with /zc combat.
- /zc diag now says when a Forever client read fails.

## v1.12.0
- This update is all about cutting down on wasted trips to pick up quests you can't actually take.
- Filtered out unavailable Collector's Edition, promotional, and gift quests (like Your Reward has Arrived!, Landro's A Special Gift, Welcome! vouchers, and Legacy Reward quests) so they no longer clutter your route or zone quest counts.
- Removed quests with placeholder names, along with holiday and Children's Week quests while those events aren't running. If you use Questie, quests it marks as hidden won't show up either, and holiday quests will appear again automatically when Questie says the event is active.
- Improved how ZoneClearer figures out which quests you're ready to take. If you completed a different version of a required earlier quest, the follow-up will now show up, and a few previously overlooked requirements are now checked. ZoneClearer also checks for required spells and profession skills whenever the game provides that information.
- If you're already carrying a quest that sends you to another quest giver, ZoneClearer won't also show the quest that NPC will give you, saving you a duplicate stop.
- When you talk to an NPC, ZoneClearer now checks which quests they're actually offering. If an expected quest isn't available, it temporarily hides that quest for your current character only. It won't hide anything this way if your quest log is full or if it can't tell what the NPC is offering, and it leaves quests that start from items or objects alone.
- Temporarily hidden quests can come back when you level up, turn in a quest, or find that the NPC is offering them again. Type /zc suppressed to see which quests are hidden, or /zc unsuppress to bring them all back. Restore Skipped brings them back too.

## v1.11.3
- Collapsed tracker height now follows the visible progress bars. The frame border stays outside Quests, Books & Secrets, Recipes, Pets, Trainers, and the all-off Filters note for 0 through 5 categories.
- Collapsed bars sit directly under the title row instead of leaving the expanded header gap, and expanding, category toggles, zone changes, and reload recompute the bar stack and frame height.

## v1.11.2
- Recipes and Pets checklist rows now show [Known], [In Bag], or [In Bank]. Known wins when you already learned the recipe or companion and still have a spare item. Bag and bank items still count as obtained, so the route does not send you back to farm or buy them.
- Bank counts for tracked recipe and companion items are cached per character when the bank is open, so [In Bank] stays accurate after /reload or login until the bank is opened again.
- Recipe: Tasty Lion Steak is the Alliance Costly Menace reward in Southshore (quest 564, item 3736). The recipe item stays 3736; 3735 is Recipe: Hot Lion Chops.
- Alliance Soothing Turtle Bisque (Chef Jessen, quest 555) is listed beside the Horde Tarren Mill quest.
- Alliance Triage is in Theramore Isle, not Refuge Pointe. Wild Leather and Moonglow Vest skill requirements match the Forever patterns. Plans: Dark Iron Destroyer uses item 17060 and spell 20897.
- Companion sources were corrected: Sprite Darter Egg ends in the Hinterlands, Worg Pup and Smolderweb Hatchling come from Kibler, Black Tabby drops from Dalaran mages, Green Wing Macaw drops in the Deadmines, Azure Whelpling drops in Winterspring, Wood Frog is sold by Flik at the Darkmoon Faire, and Prairie Wolf Pup is a Mayhoa Skyhoof vendor item. The Hillsbrad Captured Firefly entry was removed.

## v1.11.1
- Toggled-off categories no longer stay on the tracker as dimmed off bars. The remaining progress bars pack together, and Party Sync, Next Stops, Outbound, and the footer move up with the shorter stack.
- Left-click a visible bar to hide and disable that category. Turn it back on in Filters & Settings. Right-click still solos a category, and right-clicking the soloed bar restores the previous mix.
- If every category is off, the tracker shows No categories enabled — open Filters in place of the bar stack.

## v1.11.0
- The five tracker progress bars are route filters. Left-click toggles Quests, Books & Secrets, Recipes, Pets, or Trainers in the route. Right-click solos that category, left-click adds another category into the mix, and right-clicking the soloed bar restores the previous mix.
- Off bars stay visible and readable, with a dimmed fill and an off cue, so a category can be turned back on from the tracker.
- Filters & Settings has a top-level Quests toggle. Turning Quests off keeps quest progress on the bar and checklist, and routes the arrow, trail, and Next Stops to the remaining categories.
- Zone-Unique Recipes and Profession Trainers use a Profession selector: My Professions, All Professions, or one profession from the addon data. Existing My Professions Only checkboxes migrate to the matching selector value.

## v1.10.0
- Tracker buttons size to their labels, so Set Zone, Checklist, and the other header buttons keep padding inside the red borders.
- A progress bar with nothing to collect in the zone, such as Recipes: None in this zone, draws empty and muted instead of a full gold bar.
- Orgrimmar trails stay on the Valley of Strength road from the gate toward Thatog. The nearest linked cell beside Thatog can sit in an unreachable canyon pocket; the pathfinder tries the next linked cells, and the live time-sliced search uses that same directed path instead of the coarse cliff shortcut.
- Zone-unique companions are tracked from vendors, rare drops, and quest rewards. Ownership uses the pet journal, companion list, learned spells, bags, and completed quests when those APIs exist. Filters, the Pets checklist tab, /zc pets, and /zc diag cover the new stops.
- Profession trainers and specializations are listed on the Trainers checklist tab, with faction and My Professions Only filters. Trainer routing stays off until Profession Trainers is enabled, and trainers the character has already outgrown stay off the route.
- Checklist tabs are Quests, Secrets, Recipes, Pets, and Trainers, with Flights and Outbound on a second row so the labels fit.

## v1.9.0
- Zone-unique profession recipes are tracked and routed. Vendor, drop, and quest-reward recipes for Alchemy, Blacksmithing, Cooking, Enchanting, Engineering, First Aid, Leatherworking, and Tailoring appear as recipe stops, with faction, profession, and source filters.
- Known recipes are detected from learned spells, recipe items in bags or bank, completed reward quests, and an opened profession window. Right-click still skips a stop; the Recipes checklist can mark a recipe known.
- The tracker is slimmer: filter checkboxes moved into a pop-out Filters panel, progress bars cover quests, books & secrets, and recipes, and Next Stops rows are tagged Quest, Book, Secret, or Recipe (Vendor / Drop / Quest).
- The Zone Checklist now has Quests, Secrets, and Recipes tabs with live counts, plus the existing Flights and Outbound tabs. /zc recipes and /zc filters open those views, and /zc diag reports recipe counts and filter state.
- Recipe routing reuses the v1.8.1/v1.8.2 time-sliced pathfinder, so adding recipe stops does not run a synchronous A* search on the game thread.
- Orgrimmar trails stay on the Valley of Strength road. A walkable nav cell with no directed links, such as the cell under Thatog, no longer makes the route fall back to a coarse path that jumps east into the canyon wall. The pathfinder snaps to a linked cell and, if the directed search still fails, retries on the walkable grid before any coarse fallback.

## v1.8.2
- World Map and Minimap breadcrumb trails draw again. Each pip is a circular bright-red texture with a dark outline, instead of a 0.1px line the client culled as invisible.
- The World Map trail frame sits above map tiles and pins, and changing maps while the World Map is open refreshes or hides the trail immediately. The Minimap trail sits above minimap terrain.
- Auto-zone routing still draws a trail when targetMapID is unset, using the stop map, current zone, or player map. A finishing A* search refreshes the trail, and /zc diag reports trail state, path point count, and visible dot counts.
- v1.8.1 frame-budget work is unchanged: A* stays time-sliced, World Map trails skip work while the map is hidden, and Minimap trails skip redraws when position, facing, and zoom have not changed.

## v1.8.1
- Walking, routing, and the arrow no longer hitch the game. A* is sliced to about 1.8 ms per frame, the previous path stays on screen while a new one computes, and walking along the current polyline only trims the trail instead of re-running A*.
- The arrow distance, including with /zc trail off, reads the active path instead of starting a new Barrens-length search every 50 ms.
- Route refreshes return immediately from cached walking costs or straight-line estimates. Missing pairwise costs fill in across later frames, then 2-opt and relocation run again only when the order actually improves.
- World Map trails do no work while the map is hidden. Minimap trails reuse pooled textures and skip redraws when position, facing, and zoom have not changed. Decoded nav clusters stay limited to the active continent.

## v1.8.0
- Walking routes now follow real terrain. ZoneClearer uses Shortest Path Forever's WoW: Forever nav grids and road data to path around mountains, cliffs, rivers, and walls, prefer roads, and cache pairwise stop costs so route refreshes stay snappy.
- Thank you to **cjber** and [Shortest Path Forever](https://github.com/cjber/shortest-path-forever) for the walkable terrain nav grids, road network data, and pathfinding foundation this release builds on. Thank you also to [QuestieDB](https://github.com/Questie/QuestieDB) for the quest database ZoneClearer depends on.
- The route solver now combines nearest-neighbor construction with 2-opt and single-stop relocation, keeps pickup → objective → turn-in order, uses intra-zone flights when they beat walking, and enters multi-spawn objectives at the cheapest walkable spawn.
- World Map and Minimap dotted breadcrumb trails follow the smoothed walking path to the current stop. Toggle them with the Map Trail checkbox or /zc trail. Trails hide in instances, with no active stop, and while you are already in the objective area.
- The arrow and flight-hint distances show walking yards when a nav path is available, and fall back to straight-line yards when nav data is missing.
- Release zips fetch and bundle Shortest Path Forever nav/road data at package time. Local git checkouts stay small and still load, using straight-line fallback until those files are present.
- ZoneClearer is now GPL-3.0-or-later. /zc help lists commands and credits Shortest Path Forever.

## v1.7.24
- Looting a Library Book no longer marks it completed while it is still in your bags. Carried books stay marked (in bags), add an outbound turn-in stop to Garion Wendell in Stormwind City or Owen Thadd in Undercity, and route directly to the Librarian as a local stop once you enter your capital.
- Stormwind City and Undercity no longer list the faction Librarian as an uncompletable 0/1 secret or play nearby-secret chimes when you are not carrying any books.
- Dungeon Library Books inside Blackrock Depths and Stratholme now follow the Dungeon/Raid/PvP checkbox instead of appearing on open-world Burning Steppes and Eastern Plaguelands routes.
- Multi-objective quests with overlapping target names—such as Night Web Spider alongside Young Night Web Spider, or Gordunni Ogre alongside Gordunni Ogre Mage—no longer drop the shorter-named objective stop when the longer-named objective finishes first.
- Multi-NPC kill-credit objectives now include all credit spawns in the objective drop area, so standing inside a wide kill-credit area switches the arrow to the green in-area orb.
- Route 2-opt refinement now considers swapping the final stop of an open tour (including 2-stop routes), and the top-stop anti-flicker hold releases if keeping an old stop would add more than 140 yards to the total route.
- Zone Cleared! next-zone suggestions now filter candidate quests by faction, race, class, learned professions, repeatability, and the Dungeon/Raid/PvP toggle, and Darkspear Islands is flagged as a battleground.
- Left-clicking an Outbound / Leaving Zone row now pins the arrow to that outbound stop even while local stops remain, marks the pinned outbound row with [PIN], and unpins when clicked again.
- Right-clicking the arrow or tracker no longer skips Your corpse or a party leader's synthesized stop.
- /zc flights now switches an already-open Zone Checklist to the Flight Points tab instead of closing the window.
- The Zone Checklist now highlights the active tab, shows full quest/book details and notes on row hover tooltips, and closes (along with the Zone Picker) when pressing Esc.
- Party Sync no longer matches two-word WoW: Forever character names that only share a first word (such as Sir Reginald and Sir Gawain), computes yard distances on leader-adjusted and leader-synthesized follower stops, and handles low-ID QUEST_ACCEPTED events cleanly across Classic and C_QuestLog clients.
- Profession checks read C_SkillInfo without expanding skill headers unless a collapsed header hides the skill (re-collapsing any header opened), stationary 1-second route scans and clean bag/timer/share scans are skipped until needed, and unintended global variable leaks (UI_LAYOUT, ScheduleRefresh, UI_INFO_MESSAGE_ARG2, _) have been removed.

## v1.7.23
- If a quest is ready for turn-in, the route no longer sends you back to a completed objective of that quest. After The Longwalkers escort is done, the arrow no longer points at the camp outside Palemane Rock.
- When that turn-in is in the current zone, the arrow and route go to the turn-in. An outbound turn-in still stays off the arrow until the current zone is cleared.
- A counted objective that is not full, such as 3/7, still keeps the quest from being treated as ready to turn in.
- The load message now shows the current version.

## v1.7.22
- While you are inside the tracked objective's drop area, the arrow becomes the green orb even when you are farther than 45 yards from every recorded spawn. The old check only counted a player as in area near the stop or near one spawn, so standing inside a wide drop area still showed the directional arrow.
- Single-point stops, including books and secrets, still use the 35-yard in-area distance.

## v1.7.21
- When local stops are cleared and outbound quests remain, the Zone Cleared title and next-zone buttons no longer overlap the Outbound / Leaving Zone header. The flight hint, if shown, and the outbound section sit below the cleared panel.
- The tracker height includes the cleared panel plus any outbound section under it, so Refresh and Restore Skipped stay below the content.

## v1.7.20
- After a quest turn-in, the other synced party member sees that completion in about a second. The completed list is applied as soon as it arrives, and the handshake end is sent before objective-count packets.
- Inviting someone to the party establishes sync in about a second or two. The first snapshot no longer waits behind one progress packet per logged quest, and a handshake is retried until the peer's zone is committed.
- Party sync uses the addon-message burst, then stays within the per-prefix regen rate, so a Barrens snapshot is not stretched to 20-30 seconds by throttle backoff.
- A quest turn-in is remembered if the completed flag lags, so the next party snapshot still includes that completion.
- Party members still clear steps together. The v1.7.18 turn-in and loot catch-up rules, and the v1.7.19 class eligibility rules, are unchanged.
- Party Progress no longer says Needs quest for a profession quest the peer cannot take. Root Samples, a Herbalism quest, is Not eligible for a party member without Herbalism.
- Party catch-up does not add a pickup for a profession-gated quest unless that peer's synced profession rank meets the requirement. If the peer's profession is unknown, no catch-up pickup is added. A peer who already has the quest active is still treated as needing it.
- Each player's profession ranks are sent in a small sync packet with the handshake. The local player's own profession filter is unchanged.

## v1.7.19
- Party Progress no longer says Needs quest for a party member whose class cannot take the quest the arrow is heading to. That member shows Not eligible instead, and the panel still lists everyone.
- Party catch-up does not add or tag a class-restricted quest for a party member who cannot take it. A peer who already has that quest active is still treated as needing it.
- Peer class is read from the party unit, matched by name or GUID, and from the sync handshake. The local player's class is used for a peer only when that peer's class cannot be determined.
- Race, level, and profession checks for a peer use that peer's race and level when they are known. Profession and reputation gates are skipped for a peer when those values cannot be read, instead of using the local player's skills or standing.
- Solo routing is unchanged. A warlock is still routed to The Orb of Soran'ruk.

## v1.7.18
- After you and a synced party member both turn in a quest, the route drops that quest.
- A catch-up stop for a party member who still has the quest uses that member's objective progress. A finished collect, such as 1/1, points at the turn-in. An unfinished collect still points at the collection spot so the party can clear that step together.
- Party state sends the latest snapshot and replaces older queued state, so a loot or turn-in reaches the other player promptly. The send queue no longer piles up stale progress snapshots.
- Objective counts from a party member update the Party Progress panel as soon as those counts arrive.

## v1.7.17
- While you are dead or running back as a ghost, the arrow points at your corpse and tells you to Resurrect. The distance to the corpse is shown the same way as any other stop.
- After you resurrect, the arrow returns to the normal route.

## v1.7.16
- Route calculation is cheap again. Each refresh builds one greedy route and runs the short 2-opt pass, instead of trying every stop as a first stop with repeated relocation. An 11-stop route no longer hitches about once a second.
- Standing next to the Field to Clear turn-in still points at that turn-in, including when Revenge of Gann was the held stop.
- If the route starts at a pickup while an unfinished objective is within 45 yards and closer than that pickup, the objective goes first unless the pickup-first route is shorter by at least 80 yards. A few yards of savings no longer sends the player away from Revenge of Gann while they are standing at those objectives. The same rule applies when the pickup was the held top stop.

## v1.7.15
- Standing next to a ready turn-in now points the arrow at that turn-in, even if the previous stop is still being held. Finishing an objective does not clear the hold, so walking back to Field to Clear at Sulhasa no longer leaves the arrow on Revenge of Gann.
- The hold still keeps the current stop while you move between two nearby stops, such as Field to Clear and the Cozy Sleeping Bag.
- A fresh first stop that is at least 80 yards closer is taken even when keeping the old stop would add 90 yards or less to the route.
- Each candidate first stop is scored after its continuation is optimized, so a nearby ready turn-in is not rejected because a greedy walk after it went the wrong way. From 47.9, 77.3 the route turns in Field to Clear and then goes to Revenge of Gann.

## v1.7.14
- The arrow box is compact again: arrow, quest name, the normal single objective line, and the distance and coordinates.
- When the quest has more than one unfinished objective, those objectives and their progress appear in a separate matching frame directly under the arrow box, one objective per line.
- The objective frame uses the same border and background as the arrow box, and it stays hidden when only one objective is unfinished.

## v1.7.13
- A quest objective that shows full progress, such as 7/7, now counts as finished even if the client leaves the finished flag unset. The quest can then become ready to turn in.
- The route chooses the first stop of the lowest-yard route it finds, instead of letting a nearby turn-in or pickup discount start a longer tour.
- From the Barrens position in the report, about 49.0, 81.0, finishing the keep objectives before turning in Field to Clear is the shorter overall route. The turn-in at Sulhasa is about 88 yards away, and the Bael Modan objectives are about 77 yards away.
- The anti-flicker hold on the current top stop is unchanged.

## v1.7.12
- When the quest the arrow is heading to has more than one unfinished objective, the arrow box grows downward and lists each unfinished objective on its own line, with progress such as 4/7 when it is known.
- Finished objectives are left out. If only one objective is unfinished, the arrow box keeps its current single-objective label.
- The arrow still points at the same stop it chooses now. This is a label change only.

## v1.7.11
- The Party Progress box shows the quest the tracking arrow is currently heading to, and lists every synced party member with a clear status for that step.
- A member who has not picked the quest up and has not completed it shows Needs quest. Active progress uses a fraction such as 3/8 collected when counts are known, or in progress when counts are unknown. A finished member shows Complete.
- The box stays visible even when every member has the same status, and even when only one member has accepted the quest. It hides only when party sync rules fail or the arrow is not on a quest.
- If objective counts are delayed or dropped by send throttling, the panel still shows each member's status without the fraction. State packets, including 2|Q counts, retry longer before they are dropped.

## v1.7.10
- The tracking arrow keeps the current top stop while you move, instead of switching back and forth between two nearby stops such as Field to Clear and the Cozy Sleeping Bag in The Barrens.
- QUEST_LOG_UPDATE and bag updates no longer drop the current top stop. Those events fire when an objective count changes. The top is dropped only when a quest is actually picked up, turned in, or abandoned.
- A synced party member's state packet still recalculates the route, but it no longer clears the current top stop by itself.
- The current top stop stays unless it is completed, skipped, pinned elsewhere, or another stop is at least 80 yards closer and keeping the current stop would make the remaining route more than 90 yards longer.
- The route still recalculates about once a second, and still recalculates immediately on quest pickup, turn-in, and abandon.
- The Party Progress box now shows only the quest the tracking arrow is currently heading to, with one line per party member. It hides when the arrow is on a secret, book, or other non-quest stop, and when nobody in the party has differing progress on that quest. The multi-quest list and "+N more" line are gone.
- Cozy Sleeping Bag stops now follow the quest chain. If Horde quest 79007, "... and that note you found", is already in the log, the Barrens Burned-Out Remains stop is no longer offered as a pickup. The route points at the current chain object instead, including an outbound stop to Westfall when that is the next click. Later steps use Stepping Stones 79192, Scramble 79980, Wet Job 79974, Eagle's Fist 79975, and This Must Be the Place 79976. Alliance quest 79008 uses the same chain with the Westfall and Barrens starts reversed.

## v1.7.9
- When you are in a party and Sync Group is on, a Party Progress box appears directly under the tracker.
- The box lists you and each synced party member, grouped by quest, with one line per member.
- Members who have finished a quest show Complete. Members still on it show a fraction such as 3/8 collected.
- Quests appear when at least two members have the quest active or completed and their progress differs.
- Party state messages now include objective counts for active quests (2|Q|seq|questID|index:fulfilled:required). Older peers that do not send counts still show Complete or in progress, without a fraction.
- The box moves with the tracker, hides when the tracker is collapsed or closed, and stays hidden while solo, while Sync Group is off, and in a raid.

## v1.7.8
- Item-drop quest starters now show the item and who drops it, for example "Drop: Runed Scroll from Aean Swiftriver".
- If several NPCs or objects in the zone drop the item, the label names up to three of them.
- If the dropper name is unknown, the label stays "Drop: <item name>".
- Collect objectives that come from NPC or object drops now add the drop source, for example "Collect <item> from <source>", unless the existing objective label already names the source.
- Party catch-up pickup labels use the same drop-source format.

## v1.7.7
- The Addon List now shows the ZoneClearer icon instead of a question mark because the TOC now sets IconTexture.

## v1.7.6
- The route is fully recalculated from your current position whenever you pick up, turn in, or abandon a quest, and the best first stop is chosen again.
- A synced party member's completed state update also triggers a full recalculation.
- While playing, the route is recomputed about once a second from your current position. The previous top stop is no longer held just because it was the last one chosen.
- To avoid the arrow flickering between two nearly equal stops, the current top stop is kept only if it is still a routed stop and keeping it first makes the remaining route at most 40 yards longer. A quest change skips this margin.
- A stop you pinned by left-clicking it stays first.
- If a refresh is already scheduled, a later quest change now gets its own follow-up refresh, and a scheduled refresh that never runs is retried after about a second.

## v1.7.5

- Added a timer line under the distance line on the tracking arrow. It shows the time left on active timed quests and on timed quest items in your bags, with the quest or item name.
- Timed quests are read from C_QuestLog.GetQuestTimers(), which reports each timed quest's ID and seconds left. They are shown as m:ss, or h:mm:ss when an hour or more is left.
- Timed quest items are found by scanning your bags (backpack and bags 1-4) for quest items whose tooltip has a "Duration:" line, read with C_TooltipInfo.GetBagItem. The item is shown with the tooltip's own remaining time, for example "29 min". The addon does not count down from a fixed duration. Other items with a duration that are not quest items are ignored.
- If more than one timer is active, the line shows the one with the least time left plus "(+N more)". Hovering over the arrow lists every timer.
- The timer line is hidden when nothing is timed. The arrow grows by one line while a timer is shown, and the flight hint moves below the timer so both stay readable.
- Display only: routing, stop order, and the arrow target are unchanged.

## v1.7.4

- Fixed the tracker controls disappearing after collapsing and expanding the tracker with the -/+ button. Expanding hid the "Zone:" line, the Set Zone / Here / Checklist / Arrow buttons, the filter checkboxes, the flight points text, the dividers, the Next Stops header, and the Refresh / Restore Skipped footer buttons, leaving a blank gap.
- Expanding now shows again exactly the widgets that collapsing hid. Widgets that were hidden for their own reasons, such as the flight hint, an empty Outbound section, Share with no synced party members, unused stop rows, and the Zone Cleared panel, stay hidden.
- A refresh while the tracker is collapsed no longer forgets which widgets to restore, and the collapsed bar stays collapsed.
- If the list of hidden widgets is missing, for example after a /reload while collapsed, expanding still shows the permanent controls.

## v1.7.3

- Class quests whose QuestieDB entry has no class requirement are now filtered by their class quest category (zoneOrSort). This hides the Forever warrior quests Dragonslayer's Helm, Dragonslayer's Shield, and Dragonslayer's Lance (given by Alonso) unless you are a warrior.
- Class categories used for this: warrior (-81), paladin (-141), hunter (-261), rogue (-162), priest (-262), shaman (-82), mage (-161), warlock (-61), druid (-263). Other negative categories, such as professions and holidays, are not treated as class restrictions.
- If a quest lists its own class requirement, that requirement is still used.
- A class quest already in your quest log is still routed.

## v1.7.2

- Fixed the profession filter on WoW: Forever. Forever replaced the global skill line functions with C_SkillInfo, so v1.7.0 and v1.7.1 could not read your professions and kept showing profession quests such as Root Samples (Herbalism).
- Professions are now read through C_SkillInfo, matched by skill ID. The classic skill functions are used only when C_SkillInfo is not available.
- Collapsed profession headers are expanded before reading, the same way Questie does it. If a header is collapsed and cannot be expanded, the profession counts as unknown and the quest stays visible.
- Quests already in your quest log are still routed, even if they need a profession you do not have.

## v1.7.1

- Daily quests (questFlags daily bit) and hidden or placeholder quests (hidden flag, or names starting with <NYI> or DND) are no longer suggested.
- Quests with a maximum level requirement are hidden when your level is above it, unless the quest is already in your quest log.
- Breadcrumb quests are hidden when the quest they lead to (breadcrumbForQuestId) is completed or active.
- Added availability windows from the quest database: availableUntilCompleted, disabledByQuest, and availableStartingWith.
- Darkspear Islands PvP quests now follow the Dungeon/Raid/PvP checkbox, like the other battleground quests.

## v1.7.0

- Profession quests are hidden when you have not learned the required profession or your skill is below the requirement in the quest database (for example Root Samples needs Herbalism). Quests already in your quest log are still routed.
- PvP and battleground quests (Warsong Gulch, Arathi Basin, Alterac Valley) now follow the dungeon checkbox, which is renamed Dungeon/Raid/PvP. They are hidden by default and shown when the box is checked.
- Quests with a minimum or maximum reputation requirement are hidden when your reputation can be read and does not meet it.
- Quests that start only from a dropped item are labeled DROP instead of PICKUP.
- Prerequisite checks (preQuestSingle) were already in place and are now covered by tests.

## v1.6.6

- Fixed active quests that are not finished being routed to their turn-in NPC as "TURN-IN". If an unfinished quest has no objectives in the current zone, it is now listed under Outbound for the zone where its objectives are, or left out if it is a dungeon quest and Dungeon/Raid is off. Finished quests are still routed to their turn-in NPC.
- A quest is no longer treated as complete while any of its objectives is unfinished.

## v1.6.5

- WoW Forever "Legacy Reward:" account reward quests (such as Replica Ironforge Air Rifle from Innkeeper Wiley in Ratchet) are no longer suggested as pickups, because a normal character cannot take them. If one is already in your quest log, it is still routed.

## v1.6.4

- The in-area indicator is now a slowly pulsing green orb. The previous ring used textures that are not present in WoW Forever 1.60.1, so the arrow box showed up blank. It now uses the built-in Interface\COMMON\Indicator-Green orb with a soft additive halo that breathes gently.

## v1.6.3

- Fixed the Zone Checklist's Outbound tab extending past the right edge of the frame by widening the checklist window.
- Bag detection for books and secrets now also checks bag item IDs (GetContainerItemID), supports C_Item.GetItemCount, ignores punctuation and singular/plural "Secret(s)" differences in item names, and rescans bags when the checklist is drawn.

## v1.6.2

- Right-clicking a Library Book or Secret in Next Stops (or on the arrow) now skips it instead of marking it found, so it appears in Restore Skipped (N) and comes back when skipped stops are restored. Marking a book or secret found stays available in the Checklist.
- A book or secret that was right-clicked before this version was saved as found; unmark it with the Checklist's Found button if it should come back.

## v1.6.1

- Library books and secrets that are in your bags now count as collected, so the route no longer sends you back to their spawn point. Bags are checked by item name and by item ID.
- Bag changes (BAG_UPDATE_DELAYED) refresh the route.

## v1.6.0

- New **Dungeon/Raid** checkbox (off by default) controls dungeon and raid quests.
- **Group/Elite** now controls only open-world group and elite quests. Previously it checked a quest flag that no quest uses, so it filtered nothing.
- While you are inside the current objective area, the arrow becomes a pulsing emerald ring labeled "In area".

## v1.5.0

- Left-click a Next Stops row to focus the arrow on that stop; click it again to unpin. The focused row shows a [PIN] tag.
- Nearby notice and soft chime when you come within 60 yards of an uncollected book or secret, with a 5-minute cooldown per entry.
- When a zone is cleared, a "Zone Cleared!" banner suggests up to 4 next zones for your level. Click one to switch.
- A - / + button on the title bar collapses the tracker to its title and progress bars. The state is saved per character.

## v1.4.3

- The waypoint arrow hides automatically inside instances and returns when you leave.
- README updated.

## v1.4.2

- Custom ZoneClearer icon on the minimap button.

## v1.4.1

- The minimap button now sits on the outer gold rim of WoW: Forever's larger minimap instead of inside the map. Its distance follows the minimap size.
- Centered the icon inside the gold ring.

## v1.4.0

- Added a classic draggable minimap button. Left-click toggles the tracker, right-click toggles the zone checklist, Shift-click toggles the compass arrow, and dragging moves it around the minimap.
- /zc minimap hides or shows the button.

## v1.3.1

- Fixed a UI error caused by the Party Sync status text and the Share button being anchored to each other.

## v1.3.0

- Fixed a malformed string pattern error in the party leader's target broadcast.
- Added party quest sharing: a Share (N) button on the Party Sync row, /zc share, and automatic sharing when you pick up a pushable quest a synced party member is missing.

## v1.2.5

- Party route sync uses canonical stop IDs, so pickup, objective, turn-in, and party catch-up stages of the same quest match between party members.
- The route leader broadcasts its exact #1 target. Followers put that stop first, and show the leader's stop at the leader's coordinates if they don't have it.
- Leader route broadcasts include up to 15 stops.

## v1.2.4

- Fixed the arrow switching to "Travel to <zone>" and freezing at cave entrances, where the game reports the continent map instead of the zone.
- Here and automatic zone detection no longer replace the locked zone with a continent map.

## v1.2.3

- Fixed the Outbound / Leaving Zone section clipping into the footer.
- Fixed a startup error caused by a call to a renamed sync function.
- Diagnostics escape | so packet tags display literally.

## v1.2.2

- Fixed party sync never linking: WoW: Forever reports two-word character names in addon messages, while UnitName returns only the first word. The addon treated its own messages as a partner's and dropped the real partner from the roster.
- Self and party checks now use the player GUID when available, then the full name, then the first word.
- Throttled sends are retried instead of dropped, outgoing messages are paced, and ping replies are rate-limited.

## v1.2.1

- Fixed party sync staying on "waiting for group...".
- Sync links up whether Sync Group was enabled before or after joining the party.
- Shared leader-locked routing: the route leader broadcasts the route order so party members' next stop and arrow match.
- Leaving the party clears peer state and returns to solo routing. Sync Group while not in a party shows standby.

## v1.2.0

- Shortened the Flight Points label so it no longer runs past the right border.
- Added opt-in **Sync Group** (off by default, per character) to share zone progress with party members.
- Added the /zc bug diagnostics popup.

## v1.1.0

- Added Flight Master tracking and flight-point routing, including an intra-zone flight suggestion on the arrow.
- Added the Outbound / Leaving Zone section for turn-ins and breadcrumbs that lead out of the zone.
- Reworked the tracker layout so content stacks top-down and the footer never overlaps it.
- Deduplicated library books that have more than one copy.

## v1.0.0

- First release: pick or lock a zone and route through its remaining quests, library books, and secrets in shortest-path order.
- Built-in waypoint arrow and compact tracker, plus a zone checklist.
- Quest awareness for completed, active, and eligible quests, respecting faction, race, class, and prerequisites, with quest-log slot tracking.
- Requires QuestieDB.
