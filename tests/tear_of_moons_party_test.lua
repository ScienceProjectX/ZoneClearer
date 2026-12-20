-- Party catch-up and sync delay around The Tear of the Moons (quest 857).
-- Run from the repo root: lua5.1 tests/tear_of_moons_party_test.lua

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

ZoneClearerDB = { syncGroup = true }
function GetTime() return 10 end
function IsInRaid() return false end
function IsInGroup() return true end
function GetNumSubgroupMembers() return 1 end
function UnitName(unit)
    if unit == "player" then return "Stellar" end
    if unit == "party1" then return "Jinx Bumbleweed" end
end
function UnitGUID(unit)
    if unit == "player" then return "Player-SELF" end
    if unit == "party1" then return "Player-JINX" end
end
function UnitExists(unit) return unit == "player" or unit == "party1" end
function UnitRace() return "Orc", "Orc", 2 end
function UnitClass() return "Warrior", "WARRIOR" end
function UnitFactionGroup() return "Horde" end
function UnitLevel() return 20 end
function Ambiguate(name) return name end

C_QuestLog = {
    IsQuestFlaggedCompleted = function(qid) return qid == 857 end,
    GetNumQuestLogEntries = function() return 0 end,
    GetInfo = function() return nil end,
}
C_Map = {
    GetBestMapForUnit = function() return 1413 end,
    GetPlayerMapPosition = function()
        return { GetXY = function() return 0.490, 0.863 end }
    end,
}

local BARRENS_AREA = 17
local quests = {
    [857] = {
        name = "The Tear of the Moons",
        questLevel = 16,
        zoneOrSort = BARRENS_AREA,
        startedBy = { { 3448 }, {}, {} },
        finishedBy = { { 3448 }, {} },
        objectives = { nil, nil, { { 5000, "Tear of the Moons" } } },
        requiredRaces = 0,
        requiredClasses = 0,
        requiredLevel = 0,
        specialFlags = 0,
        questFlags = 0,
    },
}
QuestDB = {
    GetAllIds = function() return { 857 } end,
    Get = function(id, field) return quests[id] and quests[id][field] end,
}
NpcDB = {
    Get = function(id, field)
        if id == 3448 then
            if field == "name" then return "Feegly the Exiled" end
            if field == "spawns" then return { [BARRENS_AREA] = { { 49.0, 86.3 } } } end
        elseif id == 1001 then
            if field == "name" then return "Gesharahan" end
            if field == "spawns" then return { [BARRENS_AREA] = { { 49.1, 84.2 } } } end
        end
    end,
}
ObjectDB = { Get = function() return nil end }
ItemDB = {
    Get = function(id, field)
        if id ~= 5000 then return nil end
        if field == "name" then return "Tear of the Moons" end
        if field == "npcDrops" then return { 1001 } end
        if field == "objectDrops" then return {} end
    end,
}

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
ZC.QuestData:Init()
ZC.QuestData.areaToMap[BARRENS_AREA] = 1413
ZC.QuestData.mapToAreas[1413] = ZC.QuestData.mapToAreas[1413] or {}
ZC.QuestData.mapToAreas[1413][BARRENS_AREA] = true

local function completedScan()
    return {
        mapID = 1413,
        dbReady = true,
        stops = {},
        syncCompleted = { [857] = true },
        syncNeeded = {},
        syncActive = {},
    }
end

local function jinxPeer(opts)
    opts = opts or {}
    return {
        name = "Jinx Bumbleweed",
        display = "Jinx",
        active = opts.active or {},
        completed = opts.completed or {},
        progress = opts.progress or {},
        hasProgress = opts.hasProgress,
    }
end

local function stopFor(scan, questID)
    for i = 1, #scan.stops do
        if scan.stops[i].questID == questID then return scan.stops[i] end
    end
    return nil
end

-- Local player already turned 857 in. Jinx still has it, collect already 1/1.
-- The route must not keep pointing at the collection spot.
local scanReady = completedScan()
ZC.QuestData:ApplyPartySync(scanReady, {
    jinxPeer({
        active = { [857] = true },
        hasProgress = true,
        progress = { [857] = { { index = 1, numFulfilled = 1, numRequired = 1, type = "item" } } },
    }),
}, {})
local readyStop = stopFor(scanReady, 857)
truthy(readyStop, "1/1 catch-up still routes the remaining turn-in")
eq(readyStop and readyStop.kind, "TURNIN", "1/1 catch-up is a turn-in")
eq(readyStop and readyStop.x, 49.0, "turn-in x is the quest giver")
eq(readyStop and readyStop.y, 86.3, "turn-in y is the quest giver")
eq(readyStop and (readyStop.x == 49.1 and readyStop.y == 84.2), false, "1/1 catch-up does not point at the collection spot")

-- Both players turned 857 in, including a simultaneous turn-in after the
-- party member's completed state arrives.
local scanBoth = completedScan()
local catchBoth = ZC.QuestData:ApplyPartySync(scanBoth, {
    jinxPeer({
        completed = { [857] = true },
        hasProgress = true,
        progress = {},
    }),
}, {})
eq(catchBoth, 0, "both turned in adds no catch-up")
eq(stopFor(scanBoth, 857), nil, "both turned in drops The Tear of the Moons from the route")

-- If Jinx still needs the collect, the party can clear that step together.
local scanCollect = completedScan()
ZC.QuestData:ApplyPartySync(scanCollect, {
    jinxPeer({
        active = { [857] = true },
        hasProgress = true,
        progress = { [857] = { { index = 1, numFulfilled = 0, numRequired = 1, type = "item" } } },
    }),
}, {})
local collectStop = stopFor(scanCollect, 857)
eq(collectStop and collectStop.kind, "OBJECTIVE", "unfinished collect stays an objective")
eq(collectStop and collectStop.x, 49.1, "unfinished collect stays at the collection spot")
eq(collectStop and collectStop.y, 84.2, "unfinished collect y stays at the collection spot")

-- Simultaneous turn-in race: local player is done, peer state is still the
-- last loot snapshot, then the completed handshake arrives and the stop drops.
local scanRace = completedScan()
ZC.QuestData:ApplyPartySync(scanRace, {
    jinxPeer({
        active = { [857] = true },
        hasProgress = true,
        progress = { [857] = { { index = 1, numFulfilled = 1, numRequired = 1, type = "item" } } },
    }),
}, {})
truthy(stopFor(scanRace, 857), "stale active snapshot can still hold a catch-up turn-in")
eq(stopFor(scanRace, 857).kind, "TURNIN", "stale 1/1 snapshot does not keep the collection spot")

local Sync = ZC.Sync
Sync.peers = {}
eq(Sync.OnMessage("ZCLEAR", "2|H|1413|18|9|0|Player-JINX", "PARTY", "Jinx Bumbleweed"), nil, "turn-in H")
eq(Sync.OnMessage("ZCLEAR", "2|A|9|", "PARTY", "Jinx Bumbleweed"), nil, "turn-in A")
eq(Sync.OnMessage("ZCLEAR", "2|C|9|857", "PARTY", "Jinx Bumbleweed"), "refresh", "turn-in C")
eq(Sync.OnMessage("ZCLEAR", "2|E|9", "PARTY", "Jinx Bumbleweed"), "refresh", "turn-in E refreshes")
local peers = Sync.GetPeersInZone(1413)
eq(#peers, 1, "Jinx is in zone after completion")
eq(peers[1].completed[857], true, "Jinx completed 857 after the handshake")
eq(peers[1].active[857], nil, "Jinx no longer has 857 active")
local scanAfter = completedScan()
ZC.QuestData:ApplyPartySync(scanAfter, peers, {})
eq(stopFor(scanAfter, 857), nil, "after the completion packet the route drops quest 857")

-- Loot progress must show before the handshake end, and a newer snapshot
-- must replace older queued state instead of stacking behind it.
Sync.peers = {}
Sync.OnMessage("ZCLEAR", "2|H|1413|18|4|0|Player-JINX", "PARTY", "Jinx Bumbleweed")
Sync.OnMessage("ZCLEAR", "2|A|4|857", "PARTY", "Jinx Bumbleweed")
eq(Sync.OnMessage("ZCLEAR", "2|Q|4|857|1:1:1:item", "PARTY", "Jinx Bumbleweed"), "refresh", "loot Q refreshes immediately")
local live = Sync.peers["Jinx Bumbleweed"]
eq(live.progress[857][1].numFulfilled, 1, "loot count is live before E")
eq(Sync.FormatObjectiveList(live.progress[857]), "1/1 collected", "panel can show 1/1 collected before E")
Sync.OnMessage("ZCLEAR", "2|E|4", "PARTY", "Jinx Bumbleweed")
eq(Sync.peers["Jinx Bumbleweed"].progress[857][1].numFulfilled, 1, "E keeps the loot count")

Sync.queue = {}
local completed = { [857] = true }
for i = 1, 86 do completed[2000 + i] = true end
Sync.BroadcastState(1413, { [3513] = true }, completed, 20, false, {
    [3513] = { { index = 1, numFulfilled = 1, numRequired = 8, type = "item" } },
})
local firstCount = #Sync.queue
truthy(firstCount > 0, "first state queued")
Sync.BroadcastState(1413, { [3513] = true }, completed, 20, false, {
    [3513] = { { index = 1, numFulfilled = 2, numRequired = 8, type = "item" } },
})
eq(#Sync.queue, firstCount, "later loot snapshot replaces the queued state")
local sawOld, sawNew, sawLatestQ = false, false, false
local latestSeq = nil
for _, it in ipairs(Sync.queue) do
    local hseq = it.msg:match("^2|H|1413|20|(%d+)|")
    if hseq then
        latestSeq = hseq
        sawNew = true
    end
end
for _, it in ipairs(Sync.queue) do
    local kind, seq = it.msg:match("^2|([HACQE])|([^|]+)")
    if kind == "H" then
        seq = it.msg:match("^2|H|[^|]+|[^|]+|([^|]+)|")
    end
    if seq and latestSeq and seq ~= latestSeq and (kind == "H" or kind == "A" or kind == "C" or kind == "Q" or kind == "E") then
        sawOld = true
    end
    if it.msg:match("^2|Q|" .. tostring(latestSeq) .. "|3513|1:2:8:item$") then
        sawLatestQ = true
    end
end
eq(sawOld, false, "stale earlier state is gone")
truthy(sawNew, "latest handshake is queued")
truthy(sawLatestQ, "latest loot count is queued")

print(string.format("tear_of_moons_party_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
