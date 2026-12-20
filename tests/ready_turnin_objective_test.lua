-- Ready-for-turn-in quests must not route a completed objective.
-- Run from the repo root: lua5.1 tests/ready_turnin_objective_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

local function truthy(v, label)
    eq(not not v, true, label)
end

function UnitName() return "Stellar" end
function UnitGUID() return "Player-SELF" end
function UnitExists(unit) return unit == "player" end
function UnitRace() return "Tauren", "Tauren", 6 end
function UnitClass() return "Warrior", "WARRIOR" end
function UnitFactionGroup() return "Horde" end
function UnitLevel() return 8 end
function GetTime() return 10 end
function IsInRaid() return false end
function IsInGroup() return false end

local MULGORE_AREA = 215
local TB_AREA = 1638
local LONGWALKERS = 98430
local LOCAL_ESCORT = 90001
local KILL_QUEST = 98093

local questLog = {}
local completedFlags = {}

C_QuestLog = {
    IsQuestFlaggedCompleted = function(qid) return completedFlags[qid] == true end,
    GetNumQuestLogEntries = function()
        local n = 0
        for _ in pairs(questLog) do n = n + 1 end
        return n
    end,
    GetInfo = function(i)
        local idx = 0
        for qid, info in pairs(questLog) do
            idx = idx + 1
            if idx == i then
                return { questID = qid, title = info.title, isHeader = false, isComplete = info.isComplete }
            end
        end
    end,
    IsComplete = function(qid) return questLog[qid] and questLog[qid].isComplete end,
    GetQuestObjectives = function(qid) return questLog[qid] and questLog[qid].objectives end,
}

C_Map = {
    GetBestMapForUnit = function() return 1412 end,
    GetPlayerMapPosition = function()
        return { GetXY = function() return 0.331, 0.658 end }
    end,
    GetMapWorldSize = function() return 6154, 4102 end,
}

local quests = {
    [LONGWALKERS] = {
        name = "The Longwalkers",
        questLevel = 8,
        zoneOrSort = MULGORE_AREA,
        startedBy = { { 10668 }, {}, {} },
        finishedBy = { { 3057 }, {} },
        triggerEnd = { "Escort Perith Stormhoof out of Palemane Rock", { [MULGORE_AREA] = { { 37.2, 64.6 } } } },
        requiredRaces = 32,
        requiredClasses = 0,
        requiredLevel = 1,
        specialFlags = 0,
        questFlags = 0,
    },
    [LOCAL_ESCORT] = {
        name = "Escort Back to Camp",
        questLevel = 8,
        zoneOrSort = MULGORE_AREA,
        startedBy = { { 2980 }, {}, {} },
        finishedBy = { { 2980 }, {} },
        triggerEnd = { "Escort the brave out of the cave", { [MULGORE_AREA] = { { 37.2, 64.6 } } } },
        requiredRaces = 32,
        requiredClasses = 0,
        requiredLevel = 1,
        specialFlags = 0,
        questFlags = 0,
    },
    [KILL_QUEST] = {
        name = "Field to Clear",
        questLevel = 8,
        zoneOrSort = MULGORE_AREA,
        startedBy = { { 2980 }, {}, {} },
        finishedBy = { { 2980 }, {} },
        objectives = { { { 2952, "Plainstrider slain" } } },
        requiredRaces = 32,
        requiredClasses = 0,
        requiredLevel = 1,
        specialFlags = 0,
        questFlags = 0,
    },
}

QuestDB = {
    GetAllIds = function() return { LONGWALKERS, LOCAL_ESCORT, KILL_QUEST } end,
    Get = function(id, field) return quests[id] and quests[id][field] end,
}
NpcDB = {
    Get = function(id, field)
        if id == 10668 then
            if field == "name" then return "Perith Stormhoof" end
            if field == "spawns" then return { [MULGORE_AREA] = { { 33.1, 66.0 } } } end
        elseif id == 3057 then
            if field == "name" then return "Cairne Bloodhoof" end
            if field == "spawns" then return { [TB_AREA] = { { 60.3, 51.7 } } } end
        elseif id == 2980 then
            if field == "name" then return "Grull Hawkwind" end
            if field == "spawns" then return { [MULGORE_AREA] = { { 44.9, 77.1 } } } end
        elseif id == 2952 then
            if field == "name" then return "Plainstrider" end
            if field == "spawns" then return { [MULGORE_AREA] = { { 40.0, 70.0 } } } end
        end
    end,
}
ObjectDB = { Get = function() return nil end }
ItemDB = { Get = function() return nil end }

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
ZC.QuestData:Init()

local scanOpts = {
    includeGray = true, includeSecrets = false, includeFlights = false,
    includeDungeons = false, includeGroup = false,
}

local function stopFor(list, questID)
    for i = 1, #(list or {}) do
        if list[i].questID == questID then return list[i] end
    end
    return nil
end

local function resetLog()
    for k in pairs(questLog) do questLog[k] = nil end
    completedFlags[LONGWALKERS] = true
    completedFlags[LOCAL_ESCORT] = true
    completedFlags[KILL_QUEST] = true
end

-- The Longwalkers: escort is done, tracker says ready for turn-in, but the
-- escort objective still reports finished=false and has no 1/1 count.
resetLog()
completedFlags[LONGWALKERS] = nil
questLog[LONGWALKERS] = {
    title = "The Longwalkers",
    isComplete = true,
    objectives = {
        { text = "Escort Perith Stormhoof out of Palemane Rock", finished = false, type = "event" },
    },
}
local readyLog = ZC.QuestData:GetActiveQuestLog()
eq(readyLog[LONGWALKERS].isComplete, true, "ready Longwalkers stays complete when the escort flag is unset")

local readyScan = ZC.QuestData:ScanZone(1412, scanOpts)
eq(stopFor(readyScan.stops, LONGWALKERS), nil, "ready Longwalkers is not a local objective stop")
local outbound = stopFor(readyScan.outboundStops, LONGWALKERS)
truthy(outbound, "ready Longwalkers turn-in is listed outbound")
eq(outbound and outbound.kind, "TURNIN", "ready Longwalkers outbound stop is the turn-in")
eq(outbound and outbound.destZoneName, "Thunder Bluff", "ready Longwalkers turns in at Thunder Bluff")

local route = ZC.Router:Solve(1412, readyScan.stops, 33.1, 65.8, {}, nil, { current = 1, max = 40 })
eq(stopFor(route, LONGWALKERS), nil, "ready Longwalkers escort camp is not on the current route")

-- Same-zone turn-in: the remaining step belongs on the current route.
resetLog()
completedFlags[LOCAL_ESCORT] = nil
questLog[LOCAL_ESCORT] = {
    title = "Escort Back to Camp",
    isComplete = true,
    objectives = {
        { text = "Escort the brave out of the cave", finished = false, type = "event" },
    },
}
local localScan = ZC.QuestData:ScanZone(1412, scanOpts)
local localStop = stopFor(localScan.stops, LOCAL_ESCORT)
truthy(localStop, "same-zone ready escort stays on the local route")
eq(localStop and localStop.kind, "TURNIN", "same-zone ready escort routes to the turn-in")
eq(localStop and localStop.x, 44.9, "same-zone turn-in x is Grull Hawkwind")
eq(localStop and localStop.y, 77.1, "same-zone turn-in y is Grull Hawkwind")
local localRoute = ZC.Router:Solve(1412, localScan.stops, 33.1, 65.8, {}, nil, { current = 1, max = 40 })
eq(localRoute[1] and localRoute[1].kind, "TURNIN", "arrow route starts at the same-zone turn-in")
eq(localRoute[1] and localRoute[1].questID, LOCAL_ESCORT, "arrow route starts at the ready escort turn-in")

-- Escort still in progress: keep routing to the camp outside the cave.
resetLog()
completedFlags[LONGWALKERS] = nil
questLog[LONGWALKERS] = {
    title = "The Longwalkers",
    isComplete = false,
    objectives = {
        { text = "Escort Perith Stormhoof out of Palemane Rock", finished = false, type = "event" },
    },
}
local activeScan = ZC.QuestData:ScanZone(1412, scanOpts)
local escortStop = stopFor(activeScan.stops, LONGWALKERS)
truthy(escortStop, "unfinished Longwalkers still has a local objective")
eq(escortStop and escortStop.kind, "OBJECTIVE", "unfinished Longwalkers routes to the escort point")
eq(escortStop and escortStop.x, 37.2, "unfinished escort x is the camp outside the cave")
eq(escortStop and escortStop.y, 64.6, "unfinished escort y is the camp outside the cave")

-- v1.6.6: a complete flag does not override a counted objective that is not full.
resetLog()
completedFlags[KILL_QUEST] = nil
questLog[KILL_QUEST] = {
    title = "Field to Clear",
    isComplete = true,
    objectives = {
        { text = "3/7 Plainstrider slain", finished = false, numFulfilled = 3, numRequired = 7, type = "monster" },
    },
}
local partialLog = ZC.QuestData:GetActiveQuestLog()
eq(partialLog[KILL_QUEST].isComplete, false, "3/7 still keeps Field to Clear from being ready")
local partialScan = ZC.QuestData:ScanZone(1412, scanOpts)
local killStop = stopFor(partialScan.stops, KILL_QUEST)
eq(killStop and killStop.kind, "OBJECTIVE", "3/7 still routes to the unfinished kill objective")

print(string.format("ready_turnin_objective_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
