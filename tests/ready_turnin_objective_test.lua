-- Ready-for-turn-in quests must not keep a completed objective stop.
-- Run from the repo root: lua5.1 tests/ready_turnin_objective_test.lua
--
-- Mulgore case: The Longwalkers is ready for turn-in, but the escort trigger
-- at Palemane Rock is still offered as an OBJECTIVE stop.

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

ZoneClearerDB = { syncGroup = false }
function GetTime() return 10 end
function UnitFactionGroup() return "Horde" end
function UnitLevel() return 8 end
function UnitRace() return "Tauren", "Tauren", 6 end
function UnitClass() return "Shaman", "SHAMAN" end

local MULGORE_MAP = 1412
local MULGORE_AREA = 215
local THUNDER_BLUFF_MAP = 1456
local THUNDER_BLUFF_AREA = 1638

local LONGWALKERS = 98430
local CEASING = 98431
local LOCAL_TURNIN = 98432
local COUNTED = 98433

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
                return {
                    questID = qid,
                    title = info.title,
                    isHeader = false,
                    isComplete = info.isComplete,
                }
            end
        end
    end,
    IsComplete = function(qid) return questLog[qid] and questLog[qid].isComplete end,
    GetQuestObjectives = function(qid) return questLog[qid] and questLog[qid].objectives end,
}
C_Map = {
    GetBestMapForUnit = function() return MULGORE_MAP end,
    GetPlayerMapPosition = function()
        return { GetXY = function() return 0.331, 0.658 end }
    end,
}

local quests = {
    [LONGWALKERS] = {
        name = "The Longwalkers",
        questLevel = 8,
        zoneOrSort = MULGORE_AREA,
        startedBy = { { 272203 }, {}, {} },
        finishedBy = { { 3057 }, {} },
        triggerEnd = { "Escort Perith Stormhoof out of Palemane Rock", { [MULGORE_AREA] = { { 37.19, 64.62 } } } },
        requiredRaces = 0,
        requiredClasses = 0,
        requiredLevel = 1,
        specialFlags = 0,
        questFlags = 0,
    },
    [CEASING] = {
        name = "Ceasing Operations",
        questLevel = 12,
        zoneOrSort = MULGORE_AREA,
        startedBy = { { 2988 }, {}, {} },
        finishedBy = { { 2988 }, {} },
        objectives = { nil, nil, { { 281048, "Clearcutter Key" } } },
        requiredRaces = 0,
        requiredClasses = 0,
        requiredLevel = 1,
        specialFlags = 0,
        questFlags = 0,
    },
    [LOCAL_TURNIN] = {
        name = "A Local Report",
        questLevel = 8,
        zoneOrSort = MULGORE_AREA,
        startedBy = { { 2988 }, {}, {} },
        finishedBy = { { 2988 }, {} },
        triggerEnd = { "Deliver the report", { [MULGORE_AREA] = { { 40.0, 50.0 } } } },
        requiredRaces = 0,
        requiredClasses = 0,
        requiredLevel = 1,
        specialFlags = 0,
        questFlags = 0,
    },
    [COUNTED] = {
        name = "Palemane Poachers",
        questLevel = 8,
        zoneOrSort = MULGORE_AREA,
        startedBy = { { 2988 }, {}, {} },
        finishedBy = { { 2988 }, {} },
        objectives = { { { 2951, "Palemane Poacher slain" } } },
        requiredRaces = 0,
        requiredClasses = 0,
        requiredLevel = 1,
        specialFlags = 0,
        questFlags = 0,
    },
}

QuestDB = {
    GetAllIds = function()
        return { LONGWALKERS, CEASING, LOCAL_TURNIN, COUNTED }
    end,
    Get = function(id, field) return quests[id] and quests[id][field] end,
}
NpcDB = {
    Get = function(id, field)
        if id == 272203 then
            if field == "name" then return "Perith Stormhoof" end
            if field == "spawns" then return { [MULGORE_AREA] = { { 33.1, 65.9 } } } end
        elseif id == 3057 then
            if field == "name" then return "Cairne Bloodhoof" end
            if field == "spawns" then return { [THUNDER_BLUFF_AREA] = { { 60.3, 51.7 } } } end
        elseif id == 2988 then
            if field == "name" then return "Morin Cloudstalker" end
            if field == "spawns" then return { [MULGORE_AREA] = { { 56.8, 60.1 } } } end
        elseif id == 2951 then
            if field == "name" then return "Palemane Poacher" end
            if field == "spawns" then return { [MULGORE_AREA] = { { 34.0, 62.0 } } } end
        end
    end,
}
ObjectDB = { Get = function() return nil end }
ItemDB = {
    Get = function(id, field)
        if id ~= 281048 then return nil end
        if field == "name" then return "Clearcutter Key" end
        if field == "npcDrops" then return { 2988 } end
        if field == "objectDrops" then return {} end
    end,
}

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
ZC.QuestData:Init()
ZC.QuestData.areaToMap[MULGORE_AREA] = MULGORE_MAP
ZC.QuestData.areaToMap[THUNDER_BLUFF_AREA] = THUNDER_BLUFF_MAP
ZC.QuestData.mapToAreas[MULGORE_MAP] = ZC.QuestData.mapToAreas[MULGORE_MAP] or {}
ZC.QuestData.mapToAreas[MULGORE_MAP][MULGORE_AREA] = true
ZC.QuestData.mapToAreas[THUNDER_BLUFF_MAP] = ZC.QuestData.mapToAreas[THUNDER_BLUFF_MAP] or {}
ZC.QuestData.mapToAreas[THUNDER_BLUFF_MAP][THUNDER_BLUFF_AREA] = true

local scanOpts = { includeGray = true, includeSecrets = false, includeFlights = false, includeDungeons = false, includeGroup = false }

local function stopsFor(scan, questID)
    local found = {}
    for i = 1, #(scan.stops or {}) do
        if scan.stops[i].questID == questID then found[#found + 1] = scan.stops[i] end
    end
    return found
end

local function outboundFor(scan, questID)
    for i = 1, #(scan.outboundStops or {}) do
        if scan.outboundStops[i].questID == questID then return scan.outboundStops[i] end
    end
    return nil
end

local function localStop(scan, questID)
    local found = stopsFor(scan, questID)
    return found[1]
end

-- Ready escort: quest complete, objective flag still unset, trigger remains in Questie.
questLog = {
    [LONGWALKERS] = {
        title = "The Longwalkers",
        isComplete = true,
        objectives = {
            { text = "Escort Perith Stormhoof out of Palemane Rock", finished = false, type = "event" },
        },
    },
    [CEASING] = {
        title = "Ceasing Operations",
        isComplete = false,
        objectives = {
            { text = "Clearcutter Key: 0/1", finished = false, numFulfilled = 0, numRequired = 1, type = "item" },
        },
    },
}
local log = ZC.QuestData:GetActiveQuestLog()
eq(log[LONGWALKERS].isComplete, true, "ready escort stays ready for turn-in")

local scan = ZC.QuestData:ScanZone(MULGORE_MAP, scanOpts)
eq(#stopsFor(scan, LONGWALKERS), 0, "ready Longwalkers has no local objective stop")
local outbound = outboundFor(scan, LONGWALKERS)
truthy(outbound, "ready Longwalkers is listed outbound")
eq(outbound and outbound.kind, "TURNIN", "ready Longwalkers outbound stop is the turn-in")
eq(outbound and outbound.destMapID, THUNDER_BLUFF_MAP, "ready Longwalkers turns in at Thunder Bluff")

local ceasing = localStop(scan, CEASING)
truthy(ceasing, "unfinished local quest stays on the route")
eq(ceasing and ceasing.kind, "OBJECTIVE", "unfinished local quest is still an objective")

local route = ZC.Router:Solve(MULGORE_MAP, scan.stops, 33.1, 65.8, {}, nil, scan.slotInfo)
truthy(route[1], "route has a first stop")
eq(route[1] and route[1].questID ~= LONGWALKERS, true, "arrow does not start at the completed escort")
eq(route[1] and route[1].kind, "OBJECTIVE", "arrow starts at the remaining local objective")

-- Same ready escort, but the client reports 0/1 instead of leaving counts empty.
questLog[LONGWALKERS].objectives = {
    { text = "Escort Perith Stormhoof out of Palemane Rock: 0/1", finished = false, numFulfilled = 0, numRequired = 1, type = "event" },
}
log = ZC.QuestData:GetActiveQuestLog()
eq(log[LONGWALKERS].isComplete, true, "ready escort with a lagging 0/1 count stays ready")
scan = ZC.QuestData:ScanZone(MULGORE_MAP, scanOpts)
eq(#stopsFor(scan, LONGWALKERS), 0, "lagging 0/1 escort does not recreate the objective stop")

-- Local turn-in: ready quest whose finisher is in the current zone.
questLog = {
    [LOCAL_TURNIN] = {
        title = "A Local Report",
        isComplete = true,
        objectives = {
            { text = "Deliver the report", finished = false, type = "event" },
        },
    },
    [CEASING] = {
        title = "Ceasing Operations",
        isComplete = false,
        objectives = {
            { text = "Clearcutter Key: 0/1", finished = false, numFulfilled = 0, numRequired = 1, type = "item" },
        },
    },
}
scan = ZC.QuestData:ScanZone(MULGORE_MAP, scanOpts)
local localTurn = localStop(scan, LOCAL_TURNIN)
truthy(localTurn, "ready local quest stays on the current-zone route")
eq(localTurn and localTurn.kind, "TURNIN", "ready local quest routes to the turn-in")
eq(#stopsFor(scan, LOCAL_TURNIN), 1, "ready local quest does not also keep its objective")
eq(outboundFor(scan, LOCAL_TURNIN), nil, "local turn-in is not moved outbound")

route = ZC.Router:Solve(MULGORE_MAP, scan.stops, 33.1, 65.8, {}, nil, scan.slotInfo)
local sawLocalTurnin = false
for i = 1, #route do
    if route[i].questID == LOCAL_TURNIN then
        eq(route[i].kind, "TURNIN", "route stop for the ready local quest is the turn-in")
        sawLocalTurnin = true
    end
end
eq(sawLocalTurnin, true, "ready local turn-in is on the current route")

-- v1.6.6: a counted objective that is still short is not ready, even if the flag says complete.
questLog = {
    [COUNTED] = {
        title = "Palemane Poachers",
        isComplete = true,
        objectives = {
            { text = "Palemane Poacher slain: 3/8", finished = false, numFulfilled = 3, numRequired = 8, type = "monster" },
        },
    },
}
log = ZC.QuestData:GetActiveQuestLog()
eq(log[COUNTED].isComplete, false, "3/8 still overrides a complete flag")
scan = ZC.QuestData:ScanZone(MULGORE_MAP, scanOpts)
local counted = localStop(scan, COUNTED)
truthy(counted, "unfinished counted quest stays local")
eq(counted and counted.kind, "OBJECTIVE", "unfinished counted quest still routes to the objective")

-- Incomplete escort still uses the trigger destination.
questLog = {
    [LONGWALKERS] = {
        title = "The Longwalkers",
        isComplete = false,
        objectives = {
            { text = "Escort Perith Stormhoof out of Palemane Rock", finished = false, type = "event" },
        },
    },
}
scan = ZC.QuestData:ScanZone(MULGORE_MAP, scanOpts)
local escort = localStop(scan, LONGWALKERS)
truthy(escort, "unfinished escort stays on the route")
eq(escort and escort.kind, "OBJECTIVE", "unfinished escort is still an objective")
eq(escort and escort.sublabel, "Escort Perith Stormhoof out of Palemane Rock", "unfinished escort keeps the trigger label")

print(string.format("ready_turnin_objective_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
