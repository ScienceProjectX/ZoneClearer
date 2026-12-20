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

local sx, sy = 49.0, 81.0
local route = ZC.Router:Solve(map, stops, sx, sy, {}, nil, { current = 21, max = 40 })
local turninFirst = ZC.Router:Solve(map, stops, sx, sy, {}, "turnin_q98093", { current = 21, max = 40 })
eq(route[1].kind ~= "TURNIN" or route[1].questID ~= 98093, true, "does not force the nearby turn-in first")
eq(route[1].y > 83, true, "first stop is a Bael Modan keep objective")
eq(routeYards(route, sx, sy) + 1 < routeYards(turninFirst, sx, sy), true, "chosen route is shorter than turning in first")

local sawTurnin = false
for i = 1, #route do
    if route[i].id == "turnin_q98093" then sawTurnin = true end
end
eq(sawTurnin, true, "Field to Clear turn-in stays on the route")

print(string.format("turnin_route_order_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
