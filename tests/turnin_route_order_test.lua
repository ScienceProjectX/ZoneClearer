-- Mocked route test for the Barrens case after Field to Clear objectives are full.
-- Run from the repo root: lua5.1 tests/turnin_route_order_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

C_QuestLog = {
    GetNumQuestLogEntries = function() return 1 end,
    GetInfo = function() return { questID = 98093, title = "Field to Clear", isHeader = false } end,
    IsComplete = function() return false end,
    GetQuestObjectives = function()
        return {
            { text = "7/7 Hecklefang Stalker slain", finished = false, numFulfilled = 7, numRequired = 7 },
            { text = "7/7 Stormhide slain", finished = false, numFulfilled = 7, numRequired = 7 },
        }
    end,
}

local ZC = {}
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)

local log = ZC.QuestData:GetActiveQuestLog()
eq(log[98093].objectives[1].finished, true, "7/7 Hecklefang counts as finished")
eq(log[98093].objectives[2].finished, true, "7/7 Stormhide counts as finished")
eq(log[98093].isComplete, true, "full objective counts mark Field to Clear ready to turn in")

-- Barrens world size, so yards match the in-game arrow.
C_Map = { GetMapWorldSize = function() return 10133.34, 6756.25 end }

local map = 1413
local stops = {
    { id = "obj_q857", kind = "OBJECTIVE", questID = 857, x = 49.1, y = 84.3 },
    { id = "obj_q846a", kind = "OBJECTIVE", questID = 846, x = 49.1, y = 84.3 },
    { id = "obj_q846b", kind = "OBJECTIVE", questID = 846, x = 49.2, y = 84.1 },
    { id = "obj_q846c", kind = "OBJECTIVE", questID = 846, x = 49.4, y = 83.9 },
    { id = "turnin_q98093", kind = "TURNIN", questID = 98093, x = 47.9, y = 77.6 },
    { id = "obj_q97250", kind = "OBJECTIVE", questID = 97250, x = 48.5, y = 77.3 },
    { id = "turnin_q846", kind = "TURNIN", questID = 846, x = 45.9, y = 77.0 },
    { id = "pickup_q3513", kind = "PICKUP", questID = 3513, x = 46.0, y = 71.6 },
    { id = "turnin_q97250", kind = "TURNIN", questID = 97250, x = 44.6, y = 59.3 },
    { id = "obj_q1740", kind = "OBJECTIVE", questID = 1740, x = 49.2, y = 57.2 },
}

local function routeYards(route, sx, sy)
    local total, cx, cy = 0, sx, sy
    for i = 1, #route do
        total = total + ZC.Router:DistanceYards(map, cx, cy, route[i].x, route[i].y)
        cx, cy = route[i].x, route[i].y
    end
    return total
end

-- Revenge of Gann is still an objective here, matching the 9:20 route.
-- The Gann turn-in is not on the stop list until those objectives are done.
local liveStops = {
    { id = "obj_q857", kind = "OBJECTIVE", questID = 857, x = 49.1, y = 84.3 },
    { id = "obj_q846a", kind = "OBJECTIVE", questID = 846, x = 49.1, y = 84.3 },
    { id = "obj_q846b", kind = "OBJECTIVE", questID = 846, x = 49.2, y = 84.1 },
    { id = "obj_q846c", kind = "OBJECTIVE", questID = 846, x = 49.4, y = 83.9 },
    { id = "turnin_q98093", kind = "TURNIN", questID = 98093, x = 47.9, y = 77.6 },
    { id = "obj_q97250", kind = "OBJECTIVE", questID = 97250, x = 48.5, y = 77.3 },
    { id = "pickup_q3513", kind = "PICKUP", questID = 3513, x = 46.0, y = 71.6 },
    { id = "turnin_q97250", kind = "TURNIN", questID = 97250, x = 44.6, y = 59.3 },
    { id = "obj_q1740", kind = "OBJECTIVE", questID = 1740, x = 49.2, y = 57.2 },
}

local function copyStops(src)
    local out = {}
    for i = 1, #src do
        local s = src[i]
        out[i] = { id = s.id, kind = s.kind, questID = s.questID, x = s.x, y = s.y }
    end
    return out
end

-- From 49.0, 81.0 the shortest tour still starts at the keep, not the turn-in.
local sx, sy = 49.0, 81.0
local route = ZC.Router:Solve(map, copyStops(liveStops), sx, sy, {}, nil, { current = 21, max = 40 })
local turninFirst = ZC.Router:Solve(map, copyStops(liveStops), sx, sy, {}, "turnin_q98093", { current = 21, max = 40 })
eq(route[1].kind ~= "TURNIN" or route[1].questID ~= 98093, true, "from 49.0, 81.0 does not start at the Field to Clear turn-in")
eq(route[1].y > 83, true, "from 49.0, 81.0 first stop is a Bael Modan keep objective")
eq(routeYards(route, sx, sy) + 1 < routeYards(turninFirst, sx, sy), true, "from 49.0, 81.0 the keep-first tour is shorter than an optimized turn-in-first tour")

local sawTurnin = false
for i = 1, #route do
    if route[i].id == "turnin_q98093" then sawTurnin = true end
end
eq(sawTurnin, true, "Field to Clear turn-in stays on the route")

-- From 47.9, 77.3 the fresh route turns in first, then goes to Revenge of Gann.
sx, sy = 47.9, 77.3
local near = ZC.Router:Solve(map, copyStops(liveStops), sx, sy, {}, nil, { current = 21, max = 40 })
eq(near[1].id, "turnin_q98093", "from 47.9, 77.3 the fresh route starts at the Field to Clear turn-in")
eq(near[2] and near[2].questID == 846 or near[2] and near[2].questID == 857, true, "after the turn-in the route goes to the keep objectives")
local heldKeep = ZC.Router:Solve(map, copyStops(liveStops), sx, sy, {}, "obj_q846a", { current = 21, max = 40 })
eq(routeYards(near, sx, sy) + 1 < routeYards(heldKeep, sx, sy), true, "turning in first is shorter than starting at the held Revenge of Gann stop")
eq(routeYards(heldKeep, sx, sy) - routeYards(near, sx, sy) <= 90, true, "held keep route is within the old 90-yard margin")

-- The older fixture also lists the Gann turn-in. An optimized continuation from
-- 47.9, 77.3 still starts at Field to Clear, and from 49.0, 81.0 still starts at the keep.
local olderNear = ZC.Router:Solve(map, copyStops(stops), 47.9, 77.3, {}, nil, { current = 21, max = 40 })
eq(olderNear[1].id, "turnin_q98093", "older fixture from 47.9, 77.3 still turns in first")
local olderFar = ZC.Router:Solve(map, copyStops(stops), 49.0, 81.0, {}, nil, { current = 21, max = 40 })
eq(olderFar[1].y > 83, true, "older fixture from 49.0, 81.0 still starts at the keep")

print(string.format("turnin_route_order_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
