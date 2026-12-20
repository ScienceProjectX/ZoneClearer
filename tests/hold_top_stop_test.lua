-- Mocked Lua tests for v1.7.10 top-stop hold.
-- Run from the repo root: lua5.1 tests/hold_top_stop_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

local handlers = {}
function CreateFrame()
    local f = { scripts = {}, events = {} }
    function f:RegisterEvent(ev) self.events[ev] = true end
    function f:SetScript(name, fn)
        self.scripts[name] = fn
        if name == "OnEvent" then handlers.OnEvent = fn end
    end
    function f:Hide() end
    function f:Show() end
    function f:IsShown() return true end
    return f
end
C_Timer = { After = function() end }
function GetTime() return 1 end
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function() end }

local player = { x = 47.0, y = 76.0 }
local questLog = { [98093] = { questID = 98093, title = "Field to Clear" } }
local stops = {
    { id = "pickup_q98093", kind = "PICKUP", questID = 98093, name = "Field to Clear", x = 47.9, y = 77.6 },
    { id = "secret_csb_barrens", kind = "SECRET", name = "Cozy Sleeping Bag: Burned-Out Remains", x = 46.0, y = 74.0 },
}

ZoneClearerDB = {
    targetMapID = 1413,
    includeSecrets = true,
    includeGray = true,
    includeGroup = false,
    includeDungeons = false,
    noBreadcrumbs = true,
    includeFlights = false,
    syncGroup = false,
    ignoredStops = {},
    showTracker = true,
}

local ZC = {}
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Core.lua"))("ZoneClearer", ZC)

ZC.QuestData = {
    Init = function() end,
    GetPlayerZoneMap = function() return 1413 end,
    GetPlayerPosOnMap = function() return 1413, player.x, player.y end,
    GetActiveQuestLog = function() return questLog end,
    ScanZone = function()
        local copy = {}
        for i = 1, #stops do
            local s = stops[i]
            copy[i] = { id = s.id, kind = s.kind, questID = s.questID, name = s.name, x = s.x, y = s.y }
        end
        return {
            mapID = 1413,
            zoneName = "The Barrens",
            stops = copy,
            outboundStops = {},
            slotInfo = { current = 1, max = 40 },
            stats = { questsDone = 0, questsTotal = 2, secretsDone = 0, secretsTotal = 1, flightsDone = 0, flightsTotal = 0 },
            flightPoints = {},
            dbReady = true,
            syncActive = { [98093] = true },
            syncCompleted = {},
        }
    end,
    ObjectiveAreaPoints = function() return nil end,
}
ZC.UI = {
    UpdateTracker = function() end,
    checklist = nil,
}
ZC.Arrow = {
    SetFlightHint = function() end,
    SetTarget = function(_, stop) ZC._arrow = stop end,
    Create = function() end,
    RestorePosition = function() end,
}
ZC.Flights = nil
ZC.Sync = nil

local function topID()
    return ZC.lastRoute and ZC.lastRoute[1] and ZC.lastRoute[1].id
end

local function fire(event, arg1)
    handlers.OnEvent(nil, event, arg1)
    ZC:Refresh()
end

-- Baseline: standing nearer Field to Clear, that stop is first.
player.x, player.y = 47.0, 76.0
ZC.lockedTopID = nil
ZC:Refresh()
eq(topID(), "pickup_q98093", "starts toward Field to Clear")

-- Reproduce the old failure mode: clearing the lock on QUEST_LOG_UPDATE lets a
-- small move flip the free solver to the sleeping bag, then back again.
local function freeTop(x, y)
    local route = ZC.Router:Solve(1413, stops, x, y, {}, nil, { current = 1, max = 40 })
    return route[1].id
end
eq(freeTop(47.0, 76.0), "pickup_q98093", "free solver prefers field at start")
eq(freeTop(46.5, 74.8), "secret_csb_barrens", "free solver prefers bag after a short walk")
eq(freeTop(47.9, 76.0), "pickup_q98093", "free solver prefers field again after walking back")

-- Old 40-yard margin still flips on that walk if the lock survives.
local function oldHold(prev, x, y)
    local free = ZC.Router:Solve(1413, stops, x, y, {}, nil, { current = 1, max = 40 })
    if not prev or free[1].id == prev then return free[1].id end
    local alt = ZC.Router:Solve(1413, stops, x, y, {}, prev, { current = 1, max = 40 })
    local function yards(route)
        local total, cx, cy = 0, x, y
        for i = 1, #route do
            total = total + ZC.Router:DistanceYards(1413, cx, cy, route[i].x, route[i].y)
            cx, cy = route[i].x, route[i].y
        end
        return total
    end
    if yards(alt) - yards(free) <= 40 then return alt[1].id end
    return free[1].id
end
eq(oldHold("pickup_q98093", 46.5, 74.8), "secret_csb_barrens", "old 40-yard margin still switches")
eq(oldHold("secret_csb_barrens", 47.9, 76.0), "pickup_q98093", "old 40-yard margin switches back")

-- Fix: walk toward the bag, fire QUEST_LOG_UPDATE (objective tick), stay on Field to Clear.
player.x, player.y = 46.5, 74.8
fire("QUEST_LOG_UPDATE")
eq(topID(), "pickup_q98093", "holds Field to Clear after quest log update")
eq(ZC.lockedTopID, "pickup_q98093", "lock survives objective-only quest log update")

-- Walk back toward the field: still no alternation.
player.x, player.y = 47.9, 76.0
fire("QUEST_LOG_UPDATE")
eq(topID(), "pickup_q98093", "does not flip back after walking toward the field")

-- Bag updates also must not drop the hold.
player.x, player.y = 46.5, 74.8
fire("BAG_UPDATE_DELAYED")
eq(topID(), "pickup_q98093", "holds through bag update")

-- Periodic-style refresh with no event still holds.
player.x, player.y = 46.8, 75.0
ZC:Refresh()
eq(topID(), "pickup_q98093", "periodic refresh holds current stop")

-- Real pickup: new quest appears in the log, lock drops, solver may choose freely.
questLog[3513] = { questID = 3513, title = "The Runed Scroll" }
stops[#stops + 1] = { id = "obj_q3513", kind = "OBJECTIVE", questID = 3513, name = "The Runed Scroll", x = 46.4, y = 74.7 }
player.x, player.y = 46.5, 74.8
fire("QUEST_ACCEPTED", 3513)
eq(ZC.fullRecalcReason, "QUEST_ACCEPTED", "pickup clears hold")
eq(topID() ~= "pickup_q98093", true, "pickup is allowed to choose a new top stop")

-- Turn-in of the current top's quest removes that stop and switches.
questLog[98093] = nil
local kept = {}
for i = 1, #stops do
    if stops[i].id ~= "secret_csb_barrens" then kept[#kept + 1] = stops[i] end
end
stops = kept
-- Force current top to the runed scroll objective, then turn that quest in.
ZC.lockedTopID = "obj_q3513"
ZC.lastRoute = { stops[2] or stops[1] }
questLog[3513] = nil
local afterTurnIn = {}
for i = 1, #stops do
    if stops[i].questID ~= 3513 then afterTurnIn[#afterTurnIn + 1] = stops[i] end
end
stops = afterTurnIn
fire("QUEST_TURNED_IN", 3513)
eq(topID(), "pickup_q98093", "turn-in of current work switches to remaining stop")

-- Abandon: restore two stops, lock bag, abandon the field quest... abandon removes field pickup.
stops = {
    { id = "pickup_q98093", kind = "PICKUP", questID = 98093, name = "Field to Clear", x = 47.9, y = 77.6 },
    { id = "secret_csb_barrens", kind = "SECRET", name = "Cozy Sleeping Bag: Burned-Out Remains", x = 46.0, y = 74.0 },
}
questLog = { [98093] = { questID = 98093, title = "Field to Clear" } }
player.x, player.y = 47.0, 76.0
ZC.lockedTopID = nil
ZC:NoteQuestLogSnapshot()
ZC:Refresh()
eq(topID(), "pickup_q98093", "relock field before abandon")
questLog[98093] = nil
stops = {
    { id = "secret_csb_barrens", kind = "SECRET", name = "Cozy Sleeping Bag: Burned-Out Remains", x = 46.0, y = 74.0 },
}
fire("QUEST_REMOVED", 98093)
eq(topID(), "secret_csb_barrens", "abandon switches off the removed quest stop")

-- QUEST_LOG_UPDATE that actually adds a quest still full-recalcs.
stops = {
    { id = "pickup_q98093", kind = "PICKUP", questID = 98093, name = "Field to Clear", x = 47.9, y = 77.6 },
    { id = "secret_csb_barrens", kind = "SECRET", name = "Cozy Sleeping Bag: Burned-Out Remains", x = 46.0, y = 74.0 },
}
questLog = { [98093] = { questID = 98093 } }
player.x, player.y = 47.0, 76.0
ZC.lockedTopID = nil
ZC:Refresh()
questLog[897] = { questID = 897, title = "The Harvester" }
stops[#stops + 1] = { id = "obj_q897", kind = "OBJECTIVE", questID = 897, name = "The Harvester", x = 46.2, y = 74.6 }
player.x, player.y = 46.5, 74.8
fire("QUEST_LOG_UPDATE")
eq(ZC.fullRecalcReason, "QUEST_LOG_UPDATE", "quest log membership change still full-recalcs")

-- Skip still releases the hold and moves off the skipped stop.
local skipped = topID()
ZC:SkipStop({ id = skipped, name = "skip me" })
eq(topID() ~= skipped, true, "skip switches off the skipped stop")

-- 9:20 Barrens case: Revenge of Gann is held, then the player stands at the
-- Field to Clear turn-in. Objective completion does not clear the hold.
C_Map = { GetMapWorldSize = function() return 10133.34, 6756.25 end }
stops = {
    { id = "obj_q846a", kind = "OBJECTIVE", questID = 846, name = "Revenge of Gann", x = 49.1, y = 84.3 },
    { id = "obj_q857", kind = "OBJECTIVE", questID = 857, name = "The Tear of the Moons", x = 49.1, y = 84.3 },
    { id = "obj_q846b", kind = "OBJECTIVE", questID = 846, name = "Revenge of Gann", x = 49.2, y = 84.1 },
    { id = "obj_q846c", kind = "OBJECTIVE", questID = 846, name = "Revenge of Gann", x = 49.4, y = 83.9 },
    { id = "turnin_q98093", kind = "TURNIN", questID = 98093, name = "Field to Clear", x = 47.9, y = 77.6 },
    { id = "obj_q97250", kind = "OBJECTIVE", questID = 97250, name = "Wrongly Blamed", x = 48.5, y = 77.3 },
    { id = "pickup_q3513", kind = "PICKUP", questID = 3513, name = "The Runed Scroll", x = 46.0, y = 71.6 },
    { id = "turnin_q97250", kind = "TURNIN", questID = 97250, name = "Wrongly Blamed", x = 44.6, y = 59.3 },
    { id = "obj_q1740", kind = "OBJECTIVE", questID = 1740, name = "The Orb of Soran'ruk", x = 49.2, y = 57.2 },
}
questLog = {
    [98093] = { questID = 98093, title = "Field to Clear" },
    [846] = { questID = 846, title = "Revenge of Gann" },
}
player.x, player.y = 47.9, 77.3
local fresh = ZC.Router:Solve(1413, stops, player.x, player.y, {}, nil, { current = 21, max = 40 })
eq(fresh[1].id, "turnin_q98093", "fresh route from the turn-in starts at Field to Clear")
ZC.QuestData.ScanZone = function()
    local copy = {}
    for i = 1, #stops do
        local s = stops[i]
        copy[i] = { id = s.id, kind = s.kind, questID = s.questID, name = s.name, x = s.x, y = s.y }
    end
    return {
        mapID = 1413,
        zoneName = "The Barrens",
        stops = copy,
        outboundStops = {},
        slotInfo = { current = 21, max = 40 },
        stats = { questsDone = 0, questsTotal = 2, secretsDone = 0, secretsTotal = 0, flightsDone = 0, flightsTotal = 0 },
        flightPoints = {},
        dbReady = true,
        syncActive = { [98093] = true },
        syncCompleted = {},
    }
end
ZC.lockedTopID = "obj_q846a"
ZC:Refresh()
eq(topID(), "turnin_q98093", "held Revenge of Gann releases at the Field to Clear turn-in")
eq(ZC.lastRoute[2] and (ZC.lastRoute[2].questID == 846 or ZC.lastRoute[2].questID == 857), true, "after releasing the hold the route goes to the keep")

-- Standing at the Revenge of Gann objectives, a held Tear of the Moons pickup
-- must not keep sending the player away for a few yards of route savings.
stops = {
    { id = "obj_q846a", kind = "OBJECTIVE", questID = 846, name = "Revenge of Gann", x = 48.70, y = 84.35 },
    { id = "obj_q846b", kind = "OBJECTIVE", questID = 846, name = "Revenge of Gann", x = 48.70, y = 84.35 },
    { id = "obj_q846c", kind = "OBJECTIVE", questID = 846, name = "Revenge of Gann", x = 48.70, y = 84.35 },
    { id = "pickup_q857", kind = "PICKUP", questID = 857, name = "The Tear of the Moons", x = 49.0, y = 86.3 },
    { id = "obj_q3513", kind = "OBJECTIVE", questID = 3513, name = "The Runed Scroll", x = 48.5, y = 69.5 },
    { id = "pickup_q1740", kind = "PICKUP", questID = 1740, name = "The Orb of Soran'ruk", x = 49.31, y = 57.21 },
    { id = "obj_q852", kind = "OBJECTIVE", questID = 852, name = "Hezrul Bloodmark", x = 46.04, y = 41.14 },
    { id = "pickup_q1486", kind = "PICKUP", questID = 1486, name = "Deviate Hides", x = 45.99, y = 35.66 },
    { id = "pickup_q4021", kind = "PICKUP", questID = 4021, name = "Counterattack!", x = 45.34, y = 28.41 },
    { id = "obj_q862", kind = "OBJECTIVE", questID = 862, name = "Dig Rat Stew", x = 48.73, y = 83.85 },
    { id = "pickup_q924", kind = "PICKUP", questID = 924, name = "The Demon Seed", x = 62.34, y = 20.07 },
}
player.x, player.y = 48.5, 84.2
ZC.lockedTopID = "pickup_q857"
ZC:Refresh()
eq(ZC.lastRoute[1] and ZC.lastRoute[1].questID, 846, "held Tear of the Moons pickup yields to the nearby Revenge of Gann objective")
eq(ZC.lastRoute[1] and ZC.lastRoute[1].kind, "OBJECTIVE", "held pickup does not stay first at the Revenge of Gann objectives")

print(string.format("hold_top_stop_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
