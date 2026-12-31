-- Incremental A*, walk-along trimming, and non-blocking live cost queries.
-- Run from the repo root: lua5.1 tests/path_budget_test.lua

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
    tol = tol or 0.05
    if type(actual) ~= "number" or math.abs(actual - expected) > tol then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

C_Map = { GetMapWorldSize = function() return 1000, 1000 end }
function GetTime() return 10 end

local ZC = {}
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
local PF = ZC.Pathfinder

-- Closest-point walk-along: player in the middle of a long east-west segment.
local path = {
    mapID = 1413,
    points = { { x = 10, y = 50 }, { x = 90, y = 50 } },
    walkYards = 800,
    fallback = false,
}
local dist, idx, cx, cy, remain = PF:ClosestOnPath(1413, 50, 50, path.points)
near(dist, 0, 0.2, "player on the polyline has ~0 perpendicular distance")
eq(idx, 1, "closest segment is the only segment")
near(cx, 50, 0.2, "closest point X is the player X on an east-west segment")
ok(remain > 300, "remaining yards stay large halfway along an 800-yard mock segment")

local trimmed = PF:TrimPath(path, 1413, 50, 50.1)
ok(trimmed and trimmed.points and #trimmed.points >= 2, "trim keeps a drawable remainder")
near(trimmed.points[1].x, 50, 0.01, "trimmed path starts at the player")
ok((trimmed.walkYards or 0) < 500, "trimmed walking distance is the remainder, not the original full path")

-- Off-path detection uses segment distance, not only vertices.
local off = PF:ClosestOnPath(1413, 50, 60, path.points)
ok(off > 35, "a point 10 map-percent north of the segment is more than 35 yards off on a 1000-yard map")

-- Mock grid: walking along an existing path must not require a new FindPath.
PF:InstallMockGrid({
    mapID = 1429, width = 20, height = 20, cellYards = 10, blocked = {}, roads = {},
})
local stop = { id = "goal", x = 80, y = 20 }
local first = PF:GetActivePath(1429, 20, 20, stop)
ok(first and first.points and #first.points >= 2, "mock GetActivePath returns a path")
local finds = 0
local origFind = PF.FindPath
PF.FindPath = function(self, ...)
    finds = finds + 1
    return origFind(self, ...)
end
local walked = PF:GetActivePath(1429, 30, 20, stop)
eq(finds, 0, "walking along the same stop trims the existing path without calling FindPath")
ok(walked and walked.points[1].x == 30, "walk-along path starts at the new player position")

-- Live-nav TravelCost must not search immediately.
PF:ClearMockGrid()
-- Pretend nav data exists without a real grid so TravelCost takes the async branch.
_G.ShortestPathForeverPathData = { [1] = { packed = { grid = {} }, grid = {} } }
ok(PF:HasNavData(), "stub continent table counts as nav data")
PF.costCache = {}
PF.costQueue = {}
PF.costQueued = {}
local cost, walk, fallback = PF:TravelCost(1413, 51.5, 30.4, 44.5, 59.1)
ok(type(cost) == "number" and cost > 0, "async TravelCost still returns an estimate")
eq(fallback, true, "uncached live TravelCost reports fallback until Pump fills it")
ok(PF.costQueue and #PF.costQueue == 1, "uncached live TravelCost queues the pair instead of searching")
eq(PF.job, nil, "TravelCost does not start A* on the calling frame")

-- Arrow source must not call WalkYards / FindPath from OnUpdate.
local arrow = assert(io.open("ZoneClearer/Arrow.lua", "r")):read("*a")
ok(arrow:find("GetActivePath", 1, true), "Arrow reads the active path once for distance and lookahead")
eq(arrow:find("Router:WalkYards", 1, true), nil, "Arrow OnUpdate no longer calls Router:WalkYards")
eq(arrow:find("FindPath", 1, true), nil, "Arrow.lua never calls FindPath")

print(string.format("path_budget_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
