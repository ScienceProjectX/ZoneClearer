-- ZoneClearerAPI telemetry reads and stop callbacks.
-- Run from the repo root: lua5.1 tests/api_1190_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end
local function ok(cond, label) eq(cond and true or false, true, label) end

ZoneClearerDB = {
    targetMapID = 1413,
    includeQuests = true,
    ignoredStops = {},
}

local ZC = {}
assert(loadfile("ZoneClearer/API.lua"))("ZoneClearer", ZC)
local API = ZoneClearerAPI

eq(API.GetVersion(), 1, "API version stays 1")
ok(type(API.GetNextStops) == "function", "GetNextStops remains")
ok(type(API.GetTrail) == "function", "GetTrail remains")
ok(type(API.GetQuestAreas) == "function", "GetQuestAreas remains")
ok(type(API.GetChangeCounter) == "function", "GetChangeCounter remains")
ok(type(API.RegisterCallback) == "function", "RegisterCallback remains")

ZC.currentZoneMapID = 1413
ZC.lastRoute = {
    { id = "obj_q844", kind = "OBJECTIVE", name = "Plainstrider Menace", mapID = 1413, x = 52.0, y = 30.0, distYards = 120 },
    { id = "pickup_q869", kind = "PICKUP", name = "Raptor Thieves", mapID = 1413, x = 51.9, y = 30.3, distYards = 40 },
    { id = "turnin_q844", kind = "TURNIN", name = "Plainstrider Menace", mapID = 1413, x = 52.2, y = 31.0, distYards = 20 },
}
ZC.lastScan = {
    mapID = 1413,
    flightHint = nil,
    stops = {
        { id = "obj_q844", kind = "OBJECTIVE", questID = 844, mapID = 1413, x = 52.0, y = 30.0 },
        { id = "pickup_q869", kind = "PICKUP", questID = 869, mapID = 1413, x = 51.9, y = 30.3 },
    },
    stats = { questsDone = 1, questsTotal = 4, secretsDone = 0, secretsTotal = 0, recipesDone = 0, recipesTotal = 0, petsDone = 0, petsTotal = 0 },
}
ZC.QuestData = {
    GetPlayerPosOnMap = function() return 1413, 52.1, 30.6 end,
    Init = function(self) self.areaToMap = { [17] = 1413 } end,
    areaToMap = { [17] = 1413 },
    FindAnyMapAndCoord = function(_, spawns)
        if type(spawns) == "table" and spawns[17] and spawns[17][1] then
            return 1413, spawns[17][1][1], spawns[17][1][2]
        end
    end,
}
ZC.Router = {
    DistanceYards = function(_, _, x1, y1, x2, y2)
        local dx, dy = (x2 - x1) * 40, (y2 - y1) * 40
        return math.sqrt(dx * dx + dy * dy)
    end,
}
ZC.Polish = {
    EtaText = function() return "About 12 minutes left to clear this zone" end,
    ZonePercent = function() return 25 end,
}
ZC.Trail = {
    CurrentPath = function()
        return { mapID = 1413, points = { { x = 52.1, y = 30.6 }, { x = 52.0, y = 30.0 } } }, 1413
    end,
}

API:NoteChanged()
local stops = API.GetNextStops(3)
eq(stops[1].kind, "quest", "existing kind stays quest for an objective")
eq(stops[1].subKind, "objective", "objective stops also report subKind objective")
eq(stops[2].kind, "quest", "existing kind stays quest for a pickup")
eq(stops[2].subKind, "pickup", "pickup stops also report subKind pickup")
eq(stops[3].subKind, "turnin", "turn-in stops also report subKind turnin")

local snap = API.GetRouteSnapshot()
eq(snap.mapId, 1413, "snapshot includes the map id")
eq(snap.first.stopId, "obj_q844", "snapshot first stop uses the route id")
eq(snap.first.kind, "quest", "snapshot first kind matches GetNextStops")
ok(math.abs(snap.first.x - 0.52) < 0.0001, "snapshot x is a 0 to 1 coordinate")
eq(snap.first.distanceYd, 120, "snapshot includes the first-stop distance")
eq(snap.first.flight, false, "snapshot flight is false when no flight is suggested")
ok(snap.nearestWorkYd and snap.nearestWorkYd < 20, "nearest work is the close pickup")
eq(snap.minutesLeft, 12, "minutes left matches the zone clear estimate")
eq(snap.zonePercent, 25, "snapshot can include zone percent")
eq(snap.trail.mapId, 1413, "snapshot trail includes the map id")
ok(#snap.trail.points <= 48, "snapshot trail stays within 48 points")
ok(math.abs(snap.trail.points[1].x - 0.521) < 0.0001, "snapshot trail points are 0 to 1")
eq(API.GetRouteSnapshot(), snap, "snapshot is cached until the route changes")

local completed, skipped = nil, nil
API.RegisterCallback("StopCompleted", function(event, info)
    completed = info
    eq(event, "StopCompleted", "completed callback receives its event name")
end)
API.RegisterCallback("StopSkipped", function(event, info)
    skipped = info
    eq(event, "StopSkipped", "skipped callback receives its event name")
end)

local prev = ZC.lastRoute
API:NoteRouteProgress(prev, prev, ZC.lastScan, {})
eq(completed, nil, "a rebuild that keeps the same stops does not report completion")
eq(skipped, nil, "a rebuild that keeps the same stops does not report a skip")

ZoneClearerDB.ignoredStops.pickup_q869 = true
API:NoteRouteProgress(prev, { prev[1], prev[3] }, ZC.lastScan, {})
ok(skipped ~= nil, "a skipped stop fires StopSkipped")
eq(skipped.stopId, "pickup_q869", "skipped info uses the ignored stop id")
eq(skipped.kind, "pickup", "skipped info uses the specific kind")
eq(skipped.mapId, 1413, "skipped info includes the map id")
eq(skipped.reason, "manual", "a player skip is reported as manual")
eq(completed, nil, "a skip is not also reported as completed")

completed, skipped = nil, nil
API:NoteRouteProgress(prev, { prev[2], prev[3] }, { mapID = 1413, stops = { prev[2], prev[3] } }, {})
ok(completed ~= nil, "a finished stop fires StopCompleted")
eq(completed.stopId, "obj_q844", "completed info uses the stop id")
eq(completed.kind, "objective", "completed info uses the specific kind")
eq(completed.reason, nil, "completed info has no skip reason")

QuestDB = {
    Get = function(id, field)
        if id ~= 844 and id ~= 999001 then return nil end
        if id == 999001 then
            if field == "name" then return "Empty Quest" end
            return nil
        end
        if field == "name" then return "Plainstrider Menace" end
        if field == "startedBy" then return { { 3338 }, {}, {} } end
        if field == "finishedBy" then return { { 3338 }, {} } end
        if field == "objectives" then return { nil, nil, { { 5087 } } } end
        return nil
    end,
}
NpcDB = {
    Get = function(id, field)
        if id == 3338 and field == "spawns" then return { [17] = { { 52.23, 31.01 } } } end
    end,
}

local missing = API.GetMissingData(844)
eq(missing.questId, 844, "missing-data report includes the quest id")
eq(missing.missingObjectives, false, "a quest with an item objective is not missing objectives")
eq(missing.missingGiver, false, "a quest with a starter is not missing a giver")
eq(missing.missingEnder, false, "a quest with an ender is not missing an ender")
local empty = API.GetMissingData(999001)
eq(empty.missingObjectives, true, "a quest with no objectives is reported missing")
eq(empty.missingGiver, true, "a quest with no starter is reported missing")
eq(empty.missingEnder, true, "a quest with no ender is reported missing")
eq(API.GetMissingData(123456), nil, "an unknown quest returns nil")

local accept = API.GetQuestNpcLocation(844, "accept")
eq(accept.mapId, 1413, "accept location includes the map id")
eq(accept.npcId, 3338, "accept location includes the npc id")
ok(math.abs(accept.x - 0.5223) < 0.0001, "accept x is a 0 to 1 coordinate")
local turnin = API.GetQuestNpcLocation(844, "turnin")
eq(turnin.npcId, 3338, "turn-in location includes the npc id")
eq(API.GetQuestNpcLocation(844, "other"), nil, "an unknown action returns nil")
eq(API.GetQuestNpcLocation(123456, "accept"), nil, "an unknown quest location returns nil")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.20.11", 1, true), "CHANGELOG has a 1.20.11 section")
ok(changelog:find("share anonymous route details with the developer", 1, true), "changelog says route details are shared with the developer")
eq(changelog:find("Stellar Cartography", 1, true), nil, "changelog does not name Stellar Cartography")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("api_1190_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
