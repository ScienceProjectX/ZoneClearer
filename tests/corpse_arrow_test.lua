-- Mocked Lua tests for the v1.7.17 corpse arrow.
-- Run from the repo root: lua5.1 tests/corpse_arrow_test.lua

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

local player = { map = 1413, x = 48.5, y = 84.2 }
local dead = false
local ghost = false
function UnitIsDeadOrGhost() return dead or ghost end
function UnitIsGhost() return ghost end
function UnitIsDead() return dead and not ghost end

local corpse = { map = 1413, x = 0.485, y = 0.842 }
C_Map = {
    GetBestMapForUnit = function() return ghost and 1413 or player.map end,
    GetMapWorldSize = function() return 10133.34, 6756.25 end,
}
C_DeathInfo = {
    GetCorpseMapPosition = function(mapID)
        if not (dead or ghost) or mapID ~= corpse.map then return nil end
        return { GetXY = function() return corpse.x, corpse.y end }
    end,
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
    showArrow = true,
}

local stops = {
    { id = "obj_q846a", kind = "OBJECTIVE", questID = 846, name = "Revenge of Gann", x = 48.70, y = 84.35 },
    { id = "pickup_q857", kind = "PICKUP", questID = 857, name = "The Tear of the Moons", x = 49.0, y = 86.3 },
}

local ZC = {}
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Core.lua"))("ZoneClearer", ZC)

ZC.QuestData = {
    Init = function() end,
    GetPlayerZoneMap = function() return player.map end,
    GetPlayerMapAndPos = function() return player.map, player.x, player.y end,
    GetPlayerPosOnMap = function() return player.map, player.x, player.y end,
    GetActiveQuestLog = function() return { [846] = { questID = 846, title = "Revenge of Gann" } } end,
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
            slotInfo = { current = 20, max = 40 },
            stats = { questsDone = 0, questsTotal = 2, secretsDone = 0, secretsTotal = 0, flightsDone = 0, flightsTotal = 0 },
            flightPoints = {},
            dbReady = true,
            syncActive = {},
            syncCompleted = {},
        }
    end,
    ObjectiveAreaPoints = function() return nil end,
}
ZC.UI = { UpdateTracker = function() end, checklist = nil }
ZC.Arrow = {
    SetFlightHint = function() end,
    SetTarget = function(_, stop) ZC._arrow = stop end,
    Create = function() end,
    RestorePosition = function() end,
}
ZC.Flights = nil
ZC.Sync = nil

ZC.lockedTopID = nil
ZC:Refresh()
eq(ZC._arrow and ZC._arrow.kind ~= "CORPSE", true, "alive arrow stays on the normal route")
local aliveID = ZC._arrow and ZC._arrow.id

dead = true
handlers.OnEvent(nil, "PLAYER_DEAD")
ZC:Refresh()
eq(ZC._arrow and ZC._arrow.kind, "CORPSE", "dead arrow points at the corpse")
eq(ZC._arrow and ZC._arrow.name, "Your corpse", "dead arrow names the corpse")
eq(ZC._arrow and ZC._arrow.sublabel, "Resurrect", "dead arrow says Resurrect")
eq(ZC._arrow and ZC._arrow.badge, "RESURRECT", "dead arrow badge says Resurrect")
eq(ZC._arrow and math.floor((ZC._arrow.x or 0) * 10 + 0.5), 485, "corpse x comes from the death position")

-- Released and running back from the graveyard. The corpse stays where he died.
dead = false
ghost = true
player.x, player.y = 46.0, 76.0
handlers.OnEvent(nil, "PLAYER_ALIVE")
ZC:Refresh()
eq(ZC._arrow and ZC._arrow.kind, "CORPSE", "ghost arrow still points at the corpse")
eq(ZC._arrow and ZC._arrow.sublabel, "Resurrect", "ghost arrow still says Resurrect")
eq(ZC._arrow and math.floor((ZC._arrow.y or 0) * 10 + 0.5), 842, "ghost arrow keeps the corpse coordinates")

ghost = false
player.x, player.y = 48.5, 84.2
handlers.OnEvent(nil, "PLAYER_UNGHOST")
ZC:Refresh()
eq(ZC._arrow and ZC._arrow.kind ~= "CORPSE", true, "resurrected arrow leaves the corpse")
eq(ZC._arrow and ZC._arrow.id, aliveID, "resurrected arrow returns to the normal route")
eq(ZC._arrow and ZC._arrow.sublabel ~= "Resurrect", true, "resurrected arrow drops the Resurrect instruction")

print(string.format("corpse_arrow_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
