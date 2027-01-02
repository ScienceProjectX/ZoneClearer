-- Guard directions flag: insert, arrive, replace, leave zone, and snapshot.
-- Run from the repo root: lua5.1 tests/guard_flag_1201_test.lua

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

ZoneClearerDB = { guardDirections = true, targetMapID = 1453 }
local now = 1000
function GetTime() return now end

local poi = { name = "Stormwind Bank", x = 0.62, y = 0.74 }
C_Map = { GetBestMapForUnit = function() return 1453 end }
C_GossipInfo = {
    GetPoiForUiMapID = function(mapID)
        if mapID == 1453 and poi then return 1 end
        return nil
    end,
    GetPoiInfo = function(mapID, poiID)
        if mapID == 1453 and poiID == 1 and poi then
            return { name = poi.name, position = { x = poi.x, y = poi.y, GetXY = function(self) return self.x, self.y end } }
        end
        return nil
    end,
}

local ZC = {}
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/GuardFlag.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/API.lua"))("ZoneClearer", ZC)
local Guard = ZC.GuardFlag
local API = ZoneClearerAPI

ok(Guard:Capture(1453), "guard flag is read from the gossip POI")
local flag = Guard:Active()
eq(flag and flag.name, "Guard directions: Stormwind Bank", "flag name says it came from the guard")
eq(flag and flag.kind, "GUARDFLAG", "flag stop kind is the guard flag")

local route = Guard:Apply({
    { id = "pickup_q1", kind = "PICKUP", name = "A quest", x = 50, y = 50, mapID = 1453 },
}, 1453, 60, 70)
eq(route[1].kind, "GUARDFLAG", "guard flag is inserted at the front of the route")
eq(route[2].id, "pickup_q1", "the normal route stays behind the guard flag")

-- Arrival within about 10 yards clears the flag. Stormwind-sized map: 1 map unit is small.
-- Use a tiny distance by placing the player on the flag.
route = Guard:Apply(route, 1453, flag.x, flag.y)
eq(Guard:Active(), nil, "arriving at the flag clears it")
eq(route[1].id, "pickup_q1", "the normal route resumes after arrival")

-- Replace with a new flag.
poi = { name = "Stormwind Bank", x = 0.62, y = 0.74 }
ok(Guard:Capture(1453), "first flag can be set again")
poi = { name = "Stormwind Auction House", x = 0.61, y = 0.71 }
ok(Guard:Capture(1453), "a new guard flag replaces the old one")
eq(Guard:Active().poiName, "Stormwind Auction House", "the replacement flag uses the new name")

-- Leaving the map clears it.
route = Guard:Apply({ { id = "obj", kind = "OBJECTIVE", x = 40, y = 40 } }, 1413, 40, 40)
eq(Guard:Active(), nil, "leaving the flag map clears the guard flag")
eq(route[1].id, "obj", "leaving the map resumes the normal route")

-- Snapshot and helper.
poi = { name = "Stormwind Bank", x = 0.62, y = 0.74 }
Guard:Capture(1453)
ZC.currentZoneMapID = 1453
ZC.lastRoute = Guard:Apply({
    { id = "pickup_q1", kind = "PICKUP", name = "A quest", mapID = 1453, x = 50, y = 50, distYards = 40 },
}, 1453, 55, 70)
ZC.lastScan = { mapID = 1453, stops = {} }
API:NoteChanged()
local snap = API.GetRouteSnapshot()
eq(snap.first.kind, "guardflag", "snapshot first stop kind is guardflag")
eq(snap.first.name, "Guard directions: Stormwind Bank", "snapshot first stop includes the guard name")
eq(snap.first.mapID, 1453, "snapshot first stop includes the map id")
ok(math.abs(snap.first.x - 0.62) < 0.0001, "snapshot x is a 0 to 1 coordinate")
ok(math.abs(snap.first.y - 0.74) < 0.0001, "snapshot y is a 0 to 1 coordinate")
local active = API.ActiveGuardFlag()
eq(active.kind, "guardflag", "ActiveGuardFlag reports kind guardflag")
eq(active.name, "Guard directions: Stormwind Bank", "ActiveGuardFlag reports the flag name")
eq(active.mapID, 1453, "ActiveGuardFlag reports the map id")

local completed, skipped = nil, nil
API.RegisterCallback("StopCompleted", function(_, info) completed = info end)
API.RegisterCallback("StopSkipped", function(_, info) skipped = info end)
local withFlag = ZC.lastRoute
local without = { withFlag[2] }
API:NoteRouteProgress(withFlag, without, ZC.lastScan, {})
eq(completed, nil, "clearing the guard flag does not report StopCompleted")
eq(skipped, nil, "clearing the guard flag does not report StopSkipped")

-- Timeout.
now = now + 601
eq(Guard:Active(), nil, "the guard flag expires after 10 minutes")

-- Missing APIs must not error.
C_GossipInfo = nil
GetGossipPoi = nil
ok(Guard:ReadPoi(1453) == nil, "missing gossip APIs return no flag")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.10", 1, true), "TOC version is 1.20.10")
ok(toc:find("GuardFlag.lua", 1, true), "TOC loads the guard flag module")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.20.10", 1, true), "CHANGELOG has a 1.20.10 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("guard_flag_1201_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
