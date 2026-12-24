-- Terrain-aware route ordering, relocation, precedence, and barrier avoidance.
-- Run from the repo root: lua5.1 tests/terrain_route_test.lua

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

C_Map = { GetMapWorldSize = function() return 1000, 1000 end }

local ZC = {}
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)

-- 20x20 grid. Player at left. Stop A is Euclidean-closer but behind a wall.
-- Stop B is farther in a straight line and reachable by walking around.
local blocked = {}
for y = 0, 16 do blocked["8," .. y] = true end
ZC.Pathfinder:InstallMockGrid({
    mapID = 1429,
    width = 20,
    height = 20,
    cellYards = 10,
    blocked = blocked,
    roads = {},
})

local stops = {
    { id = "obj_behind_wall", kind = "OBJECTIVE", questID = 1, name = "Behind Wall", x = 50, y = 20 },
    { id = "obj_open_side", kind = "OBJECTIVE", questID = 2, name = "Open Side", x = 20, y = 90 },
}
local route = ZC.Router:Solve(1429, stops, 20, 20, {}, nil, { current = 2, max = 40 })
eq(route[1] and route[1].id, "obj_open_side", "terrain-aware order prefers the walkable stop over the Euclidean-closer stop behind a wall")

-- Precedence: pickup of quest 9 must come before its objective even if the objective is closer.
ZC.Pathfinder:ClearMockGrid()
local prec = {
    { id = "obj_q9", kind = "OBJECTIVE", questID = 9, name = "Kill", x = 12, y = 50 },
    { id = "pickup_q9", kind = "PICKUP", questID = 9, name = "Start", x = 40, y = 50 },
    { id = "turnin_q9", kind = "TURNIN", questID = 9, name = "End", x = 70, y = 50 },
}
local ordered = ZC.Router:Solve(1429, prec, 10, 50, {}, nil, { current = 0, max = 40 })
eq(ordered[1] and ordered[1].id, "pickup_q9", "pickup stays ahead of the same quest's objective")
eq(ordered[2] and ordered[2].id, "obj_q9", "objective stays ahead of the same quest's turn-in")
eq(ordered[3] and ordered[3].id, "turnin_q9", "turn-in is last for that quest")

-- Relocation / 2-opt still repairs an inline 2-stop tour without nav data.
local twoStops = {
    { id = "obj_inline", kind = "OBJECTIVE", questID = 1, name = "Inline Objective", x = 8, y = 50 },
    { id = "turnin_far", kind = "TURNIN", questID = 2, name = "Farther Turn-In", x = 10, y = 50 },
}
local solved = ZC.Router:Solve(1429, twoStops, 0, 50, {}, nil, { current = 2, max = 40 })
eq(solved[1] and solved[1].id, "obj_inline", "2-opt / relocation still starts at the inline objective")
eq(solved[2] and solved[2].id, "turnin_far", "farther turn-in remains second")

-- Multi-spawn entry: cheapest spawn from the previous point is chosen.
ZC.Pathfinder:InstallMockGrid({
    mapID = 1429, width = 20, height = 20, cellYards = 10, blocked = {}, roads = {},
})
local obj = {
    id = "obj_multi", kind = "OBJECTIVE", questID = 3, x = 80, y = 80,
    areaPoints = { { 80, 80 }, { 25, 50 }, { 70, 20 } },
}
local ex, ey = ZC.Pathfinder:PickObjectiveEntry(1429, 20, 50, obj)
eq(ex, 25, "multi-spawn objective picks the cheapest walkable spawn X")
eq(ey, 50, "multi-spawn objective picks the cheapest walkable spawn Y")

print(string.format("terrain_route_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
