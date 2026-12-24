-- Pathfinding, caching, smoothing, and straight-line fallback.
-- Run from the repo root: lua5.1 tests/pathfinder_test.lua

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
local function near(actual, expected, tol, label)
    tol = tol or 0.01
    if type(actual) ~= "number" or math.abs(actual - expected) > tol then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

C_Map = { GetMapWorldSize = function() return 1000, 1000 end }

local ZC = {}
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
local PF = ZC.Pathfinder

-- 10x10 mock: wall down the middle with a gap at the bottom.
local blocked = {}
for y = 0, 7 do blocked["5," .. y] = true end
local roads = {}
for x = 0, 9 do roads[x .. ",9"] = 1 end

PF:InstallMockGrid({
    mapID = 1429,
    width = 10,
    height = 10,
    cellYards = 10,
    blocked = blocked,
    roads = roads,
})

ok(PF:HasNavData(), "mock grid counts as nav data")

local path = PF:FindPath(1429, 10, 10, 90, 10)
ok(path and not path.fallback, "path around the wall is found")
ok(path.walkYards > 80, "walk around the wall is longer than the 8-cell straight mock gap")

local crossedWall = false
for i = 1, #(path.cells or {}) do
    if path.cells[i].x == 5 and path.cells[i].y <= 7 then crossedWall = true end
end
eq(crossedWall, false, "path does not walk through the impassable wall")

-- Road preference: a road along the south edge should be cheaper than cutting north.
local roadPath = PF:FindPath(1429, 10, 90, 90, 90)
ok(roadPath and not roadPath.fallback, "road path is found")
ok(roadPath.costYards <= roadPath.walkYards + 0.01, "road-weighted cost is not higher than walk yards on a painted road")

-- Caching: second query returns the same table.
local again = PF:FindPath(1429, 10, 10, 90, 10)
eq(again, path, "identical path query hits the cache")

-- String-pulling shortens a zig-zag cell path on open ground.
PF:InstallMockGrid({ mapID = 1429, width = 8, height = 8, cellYards = 10, blocked = {}, roads = {} })
local open = PF:FindPath(1429, 10, 10, 80, 80)
ok(open and open.smoothCells and open.cells, "open path returns raw and smoothed cells")
ok(#open.smoothCells <= #open.cells, "string-pulling does not add waypoints")
ok(#open.smoothCells <= 3, "open diagonal smooths to a short waypoint list")

-- Fallback when mock/nav is cleared.
PF:ClearMockGrid()
eq(PF:HasNavData(), false, "cleared mock reports no nav data")
local straight = PF:FindPath(1429, 10, 10, 20, 10)
eq(straight.fallback, true, "missing nav data falls back to a straight-line path")
eq(#straight.points, 2, "straight-line fallback has two endpoints")
near(straight.walkYards, ZC.Router:DistanceYards(1429, 10, 10, 20, 10), 0.01, "fallback walk yards match Euclidean distance")

print(string.format("pathfinder_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
