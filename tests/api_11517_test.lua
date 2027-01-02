-- Read-only ZoneClearerAPI for other addons.
-- Run from the repo root: lua5.1 tests/api_11517_test.lua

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

local ZC = {}
assert(loadfile("ZoneClearer/API.lua"))("ZoneClearer", ZC)
local API = ZoneClearerAPI

eq(API.GetVersion(), 1, "API version is 1")
eq(API.GetChangeCounter(), 0, "change counter starts at 0")
eq(#API.GetNextStops(5), 0, "stops are empty before route data is ready")
eq(#API.GetTrail(10).points, 0, "trail is empty before route data is ready")
eq(#API.GetQuestAreas(5), 0, "quest areas are empty before route data is ready")

local seen = 0
ok(API.RegisterCallback("RouteChanged", function() seen = seen + 1 end), "callback registers")
ok(API.RegisterCallback("RouteChanged", function() error("consumer failed") end), "a failing callback can register")

ZC.currentZoneMapID = 1413
ZC.lastRoute = {
    { id = "q1", kind = "OBJECTIVE", name = "Plainstrider Menace", mapID = 1413, x = 52.0, y = 30.0, questID = 844, areaPoints = {
        { x = 50, y = 30 }, { x = 54, y = 30 }, { x = 52, y = 34 },
    } },
    { id = "bank", kind = "BANK", name = "Bank", mapID = 1413, x = 51.5, y = 29.8 },
    { id = "flight", kind = "FLIGHT", name = "Crossroads", mapID = 1413, x = 51.5, y = 30.3 },
    { id = "trainer", kind = "TRAINER", name = "Trainer", mapID = 1413, x = 51.0, y = 29.0 },
}
ZC.Trail = {
    CurrentPath = function()
        local points = {}
        for i = 0, 20 do
            points[#points + 1] = { x = 50 + i, y = 30 + (i % 2) }
        end
        return { mapID = 1413, points = points }, 1413
    end,
}

API:NoteChanged()
eq(seen, 1, "route change notifies a registered callback")
eq(API.GetChangeCounter(), 1, "route change bumps the change counter")

local stops = API.GetNextStops(3)
eq(#stops, 3, "GetNextStops honors the requested maximum")
eq(stops[1].kind, "quest", "an objective stop is reported as a quest")
eq(stops[1].title, "Plainstrider Menace", "stop title is the short name")
eq(stops[1].uiMapID, 1413, "stop includes the map id")
ok(math.abs(stops[1].x - 0.52) < 0.0001, "stop x is a 0 to 1 map coordinate")
ok(math.abs(stops[1].y - 0.30) < 0.0001, "stop y is a 0 to 1 map coordinate")
eq(stops[1].id, "q1", "stop includes its id")
eq(stops[2].kind, "bank", "bank stop kind is bank")
eq(stops[3].kind, "flight", "flight stop kind is flight")
eq(API.GetNextStops(3), stops, "stops are cached until the route changes")

local trail = API.GetTrail(6)
eq(trail.uiMapID, 1413, "trail includes the current map id")
ok(#trail.points <= 6, "trail is simplified to the requested point count")
ok(#trail.points >= 2, "simplified trail keeps its ends")
ok(math.abs(trail.points[1].x - 0.50) < 0.0001, "trail x is a 0 to 1 map coordinate")
eq(API.GetTrail(6), trail, "trail is cached until the route changes")

local areas = API.GetQuestAreas(4)
eq(#areas, 1, "quest areas include the active objective")
eq(areas[1].questID, 844, "quest area includes the quest id")
eq(areas[1].title, "Plainstrider Menace", "quest area includes the quest title")
ok(areas[1].radius > 0, "quest area includes a rough radius")
ok(areas[1].polygon and #areas[1].polygon == 3, "a small objective area keeps its outline")

API:NoteChanged()
ok(API.GetNextStops(3) ~= stops, "a later route change drops the cached stops")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
ok(toc:find("API.lua", 1, true), "TOC loads API.lua")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.19", 1, true), "CHANGELOG has a 1.15.19 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")
local readme = assert(io.open("README.md", "r")):read("*a")
ok(readme:find("ZoneClearerAPI", 1, true), "README documents the shared route table")

print(string.format("api_11517_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
