-- Party sync delay: turn-in propagation and first sync after a party invite.
-- Run from the repo root: lua5.1 tests/party_sync_delay_test.lua
--
-- These checks fail on the v1.7.19 handshake: E waits behind one Q packet per
-- logged quest, sends are spaced at 0.50s, and the 10-message prefix burst then
-- 1/sec regen stretches a Barrens snapshot to about 20-30 seconds.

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

local NOW = 100
function GetTime() return NOW end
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
function UnitRace() return "Scourge", "Scourge", 5 end
function UnitClass() return "Warlock", "WARLOCK" end
function UnitFactionGroup() return "Horde" end
function UnitLevel() return 26 end
function Ambiguate(name) return name end

ZoneClearerDB = { syncGroup = true, targetMapID = 1413 }

-- WoW prefix throttle: burst of 10, then 1 message per second. Result 3 is throttle.
local allowance, lastRegen = 10, NOW
local outbound = {}
local throttles = 0
C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function(_, msg)
        local elapsed = NOW - lastRegen
        if elapsed > 0 then
            allowance = math.min(10, allowance + elapsed)
            lastRegen = NOW
        end
        if allowance < 1 then
            throttles = throttles + 1
            return 3
        end
        allowance = allowance - 1
        outbound[#outbound + 1] = { t = NOW, msg = msg }
        return 0
    end,
}

local handlers = {}
function CreateFrame()
    local f = { scripts = {}, events = {} }
    function f:RegisterEvent(ev) self.events[ev] = true end
    function f:SetScript(name, fn)
        self.scripts[name] = fn
        if name == "OnEvent" then handlers.OnEvent = fn end
        if name == "OnUpdate" then handlers.OnUpdate = fn end
    end
    function f:Hide() end
    function f:Show() end
    function f:IsShown() return true end
    return f
end
C_Timer = { After = function(_, fn) if fn then fn() end end }
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function() end }

local BARRENS_AREA = 17
local TURNIN_QUEST = 857
local completedFlags = {}
local questLog = {}
local quests = {
    [TURNIN_QUEST] = {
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
for i = 1, 90 do
    local qid = 100000 + i
    quests[qid] = {
        name = "Barrens Quest " .. i,
        questLevel = 20,
        zoneOrSort = BARRENS_AREA,
        startedBy = { { 3448 }, {}, {} },
        finishedBy = { { 3448 }, {} },
        requiredRaces = 0,
        requiredClasses = 0,
        requiredLevel = 0,
        specialFlags = 0,
        questFlags = 0,
    }
    completedFlags[qid] = true
end
for i = 1, 18 do
    local qid = 98000 + i
    quests[qid] = {
        name = "Active Barrens " .. i,
        questLevel = 20,
        zoneOrSort = BARRENS_AREA,
        startedBy = { { 3448 }, {}, {} },
        finishedBy = { { 3448 }, {} },
        objectives = { nil, nil, { { 5000, "Barrens Item" } } },
        requiredRaces = 0,
        requiredClasses = 0,
        requiredLevel = 0,
        specialFlags = 0,
        questFlags = 0,
    }
    questLog[qid] = {
        questID = qid,
        title = "Active Barrens " .. i,
        isComplete = false,
        objectives = { { text = "Barrens Item: 1/8", finished = false, numFulfilled = 1, numRequired = 8, type = "item" } },
    }
end

QuestDB = {
    GetAllIds = function()
        local ids = { TURNIN_QUEST }
        for qid in pairs(quests) do
            if qid ~= TURNIN_QUEST then ids[#ids + 1] = qid end
        end
        return ids
    end,
    Get = function(id, field) return quests[id] and quests[id][field] end,
}
NpcDB = {
    Get = function(id, field)
        if id == 3448 then
            if field == "name" then return "Feegly the Exiled" end
            if field == "spawns" then return { [BARRENS_AREA] = { { 49.0, 86.3 } } } end
        end
    end,
}
ObjectDB = { Get = function() return nil end }
ItemDB = {
    Get = function(id, field)
        if id ~= 5000 then return nil end
        if field == "name" then return "Barrens Item" end
        if field == "npcDrops" then return {} end
        if field == "objectDrops" then return {} end
    end,
}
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
                return { questID = qid, title = info.title, isHeader = false }
            end
        end
    end,
    IsComplete = function(qid) return questLog[qid] and questLog[qid].isComplete end,
    GetQuestObjectives = function(qid) return questLog[qid] and questLog[qid].objectives end,
}
C_Map = {
    GetBestMapForUnit = function() return 1413 end,
    GetPlayerMapPosition = function()
        return { GetXY = function() return 0.607, 0.199 end }
    end,
}

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Core.lua"))("ZoneClearer", ZC)
ZC.QuestData:Init()
ZC.QuestData.areaToMap[BARRENS_AREA] = 1413
ZC.QuestData.mapToAreas[1413] = ZC.QuestData.mapToAreas[1413] or {}
ZC.QuestData.mapToAreas[1413][BARRENS_AREA] = true
ZC.UI = { UpdateTracker = function() end, checklist = nil, CreateTracker = function() end, RestorePosition = function() end }
ZC.Arrow = { SetFlightHint = function() end, SetTarget = function() end, Create = function() end, RestorePosition = function() end }
ZC.Flights = nil

local Sync = ZC.Sync
Sync.Register()

local function resetSend()
    outbound = {}
    throttles = 0
    allowance = 10
    lastRegen = NOW
    Sync.queue = {}
    Sync.lastSend = 0
    Sync.backoffUntil = 0
    Sync.seq = 0
    Sync.peers = {}
    Sync.stats.txFail = 0
    Sync.stats.retries = 0
    Sync.allowance = 10
    Sync.lastAllowanceAt = 0
end

local function pumpUntil(pred, limit)
    local start = NOW
    while NOW < start + (limit or 40) do
        NOW = NOW + 0.25
        if ZC.SyncTick then ZC:SyncTick() else Sync.Pump() end
        if pred(outbound, start) then return NOW - start, outbound end
    end
    return NOW - start, outbound
end

local function markPeerCommitted()
    Sync.peers["Jinx Bumbleweed"] = {
        zone = 1413,
        level = 27,
        active = {},
        completed = {},
        progress = {},
        hasProgress = true,
        guid = "Player-JINX",
    }
end

local function firstSent(kind)
    for i = 1, #outbound do
        if outbound[i].msg:match("^2|" .. kind .. "|") or outbound[i].msg:match("^2|" .. kind .. "$") then
            return outbound[i]
        end
    end
    return nil
end

local function barrensSets()
    local completed, active, progress = {}, {}, {}
    for i = 1, 90 do completed[100000 + i] = true end
    for i = 1, 18 do
        local qid = 98000 + i
        active[qid] = true
        progress[qid] = { { index = 1, numFulfilled = 1, numRequired = 8, type = "item" } }
    end
    return active, completed, progress
end

-- 1) Invite / first snapshot: the handshake end must leave promptly even with a
-- full Barrens completed list and a quest log of 18. E is what commits zone.
resetSend()
local active, completed, progress = barrensSets()
local inviteStart = NOW
Sync.SendPing(true)
Sync.BroadcastState(1413, active, completed, 26, true, progress)
local inviteElapsed = pumpUntil(function()
    return firstSent("E") ~= nil
end, 40)
local ePkt = firstSent("E")
truthy(ePkt, "invite handshake sends E")
truthy(inviteElapsed <= 2.0, string.format("invite first sync sends E within 2s (took %.2fs)", inviteElapsed))
local cPkt = firstSent("C")
truthy(cPkt, "invite handshake sends C")
truthy(cPkt and (cPkt.t - inviteStart) <= 1.0, "completed list starts within 1s of invite")

-- Receiver commits the peer as soon as that handshake arrives.
Sync.peers = {}
eq(Sync.OnMessage("ZCLEAR", "2|H|1413|27|4|0|Player-JINX|PRIEST", "PARTY", "Jinx Bumbleweed"), nil, "invite H")
eq(Sync.PeerCount() > 0, true, "H creates a peer entry")
eq(#Sync.GetPeersInZone(1413), 0, "H alone does not put the peer in zone")
Sync.OnMessage("ZCLEAR", "2|A|4|98001", "PARTY", "Jinx Bumbleweed")
Sync.OnMessage("ZCLEAR", "2|C|4|857,100001", "PARTY", "Jinx Bumbleweed")
eq(Sync.OnMessage("ZCLEAR", "2|E|4", "PARTY", "Jinx Bumbleweed"), "refresh", "invite E")
eq(#Sync.GetPeersInZone(1413), 1, "peer is in zone after invite handshake")
eq(Sync.peers["Jinx Bumbleweed"].completed[857], true, "invite handshake stores completed quests")

-- 2) Turn-in: the other player must see completion within about a second.
-- C is enough to publish the turn-in; waiting for E after every Q packet is the delay.
Sync.peers = {}
Sync.OnMessage("ZCLEAR", "2|H|1413|27|8|0|Player-JINX", "PARTY", "Jinx Bumbleweed")
Sync.OnMessage("ZCLEAR", "2|A|8|857", "PARTY", "Jinx Bumbleweed")
Sync.OnMessage("ZCLEAR", "2|C|8|100001", "PARTY", "Jinx Bumbleweed")
Sync.OnMessage("ZCLEAR", "2|E|8", "PARTY", "Jinx Bumbleweed")
eq(Sync.peers["Jinx Bumbleweed"].active[857], true, "peer starts with Tear of the Moons active")

local turnInAction = nil
local sawC = Sync.OnMessage("ZCLEAR", "2|H|1413|27|9|0|Player-JINX", "PARTY", "Jinx Bumbleweed")
Sync.OnMessage("ZCLEAR", "2|A|9|", "PARTY", "Jinx Bumbleweed")
turnInAction = Sync.OnMessage("ZCLEAR", "2|C|9|857,100001", "PARTY", "Jinx Bumbleweed")
eq(Sync.peers["Jinx Bumbleweed"].completed[857], true, "turn-in is visible when C arrives, before E")
eq(Sync.peers["Jinx Bumbleweed"].active[857], nil, "turned-in quest is no longer active after C")
truthy(turnInAction == "refresh" or turnInAction == nil, "C is accepted")
-- The delay report is about the other client seeing completion. Requiring C to
-- refresh makes the route drop without waiting for the rest of the handshake.
eq(turnInAction, "refresh", "turn-in C refreshes immediately")
Sync.OnMessage("ZCLEAR", "2|Q|9|98001|1:1:8:item", "PARTY", "Jinx Bumbleweed")
eq(Sync.OnMessage("ZCLEAR", "2|E|9", "PARTY", "Jinx Bumbleweed"), "refresh", "turn-in E still commits")
eq(Sync.peers["Jinx Bumbleweed"].completed[857], true, "E keeps the turned-in quest completed")

-- Sender side: after a turn-in snapshot, C and E must both go out within about a second.
resetSend()
markPeerCommitted()
completed[TURNIN_QUEST] = true
active[TURNIN_QUEST] = nil
local turnInStart = NOW
Sync.BroadcastState(1413, active, completed, 26, false, progress)
local turnInElapsed = pumpUntil(function()
    return firstSent("E") ~= nil
end, 40)
truthy(firstSent("C") ~= nil, "turn-in snapshot sends C")
truthy(turnInElapsed <= 1.0, string.format("turn-in snapshot sends E within 1s (took %.2fs)", turnInElapsed))
truthy(firstSent("C") and (firstSent("C").t - turnInStart) <= 1.0, "turn-in C is sent within 1s")

-- 3) Q after E still updates loot counts. Progress may follow the handshake end.
Sync.peers = {}
Sync.OnMessage("ZCLEAR", "2|H|1413|27|11|0|Player-JINX", "PARTY", "Jinx Bumbleweed")
Sync.OnMessage("ZCLEAR", "2|A|11|857", "PARTY", "Jinx Bumbleweed")
Sync.OnMessage("ZCLEAR", "2|C|11|", "PARTY", "Jinx Bumbleweed")
eq(Sync.OnMessage("ZCLEAR", "2|E|11", "PARTY", "Jinx Bumbleweed"), "refresh", "E before Q")
eq(Sync.OnMessage("ZCLEAR", "2|Q|11|857|1:1:1:item", "PARTY", "Jinx Bumbleweed"), "refresh", "Q after E still refreshes")
local qProgress = Sync.peers["Jinx Bumbleweed"].progress
eq(qProgress and qProgress[857] and qProgress[857][1] and qProgress[857][1].numFulfilled, 1, "Q after E stores the loot count")

-- 4) A lost E must not stop handshake retry. H creates a peer, but zone is unset.
Sync.peers = {}
Sync.OnMessage("ZCLEAR", "2|H|1413|27|12|0|Player-JINX", "PARTY", "Jinx Bumbleweed")
eq(Sync.PeerCount(), 1, "lost E still leaves a peer entry")
eq(#Sync.GetPeersInZone(1413), 0, "lost E leaves the peer without a zone")
truthy(Sync.HasCommittedPeer and Sync.HasCommittedPeer() == false, "lost E is not a committed peer")
resetSend()
ZC.lastHeartbeatAt = 0
NOW = NOW + 1.2
if ZC.SyncTick then ZC:SyncTick() end
local retried = false
for i = 1, #outbound do
    if outbound[i].msg:match("^2|P") then retried = true end
end
for i = 1, #Sync.queue do
    if Sync.queue[i].msg:match("^2|P") then retried = true end
end
truthy(retried, "handshake retries within about a second when E never committed the zone")

-- 5) QUEST_TURNED_IN must remember the quest if IsQuestFlaggedCompleted lags.
completedFlags[TURNIN_QUEST] = nil
questLog[TURNIN_QUEST] = nil
if ZC.QuestData.NoteTurnIn then
    ZC.QuestData:NoteTurnIn(TURNIN_QUEST)
elseif handlers.OnEvent then
    handlers.OnEvent(nil, "ADDON_LOADED", "ZoneClearer")
    handlers.OnEvent(nil, "QUEST_TURNED_IN", TURNIN_QUEST)
end
local scan = ZC.QuestData:ScanZone(1413, { includeGray = true, includeSecrets = false, includeFlights = false, includeDungeons = false, includeGroup = false })
eq(scan.syncCompleted[TURNIN_QUEST], true, "turned-in quest is synced even if the completed flag lags")
eq(ZC.QuestData:IsQuestCompleted(TURNIN_QUEST), true, "remembered turn-in counts as completed locally")

-- 6) Catch-up still uses peer progress: 1/1 points at the turn-in, unfinished collect stays.
completedFlags[TURNIN_QUEST] = true
local scanReady = {
    mapID = 1413,
    dbReady = true,
    stops = {},
    syncCompleted = { [TURNIN_QUEST] = true },
    syncNeeded = {},
    syncActive = {},
}
ZC.QuestData:ApplyPartySync(scanReady, {
    {
        name = "Jinx Bumbleweed",
        display = "Jinx",
        active = { [TURNIN_QUEST] = true },
        completed = {},
        hasProgress = true,
        progress = { [TURNIN_QUEST] = { { index = 1, numFulfilled = 1, numRequired = 1, type = "item" } } },
    },
}, {})
local readyStop
for i = 1, #scanReady.stops do
    if scanReady.stops[i].questID == TURNIN_QUEST then readyStop = scanReady.stops[i] end
end
eq(readyStop and readyStop.kind, "TURNIN", "v1.7.18 1/1 catch-up still points at the turn-in")

print(string.format("party_sync_delay_test: %d passed, %d failed (throttles observed %d)", passed, failed, throttles))
if failed > 0 then os.exit(1) end
