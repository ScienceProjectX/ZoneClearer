-- Party eligibility for The Orb of Soran'ruk (quest 1740, warlock-only).
-- Run from the repo root: lua5.1 tests/orb_of_soranruk_party_test.lua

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
function Ambiguate(name) return name end

local LOCAL_CLASS = "WARLOCK"
local PEER_CLASS = "PRIEST"
local PEER_NAME = "Jinx Bumbleweed"
local PEER_GUID = "Player-JINX"
local COMPLETED = {}

function UnitName(unit)
    if unit == "player" then return "Stellar" end
    if unit == "party1" then return PEER_NAME end
end
function UnitGUID(unit)
    if unit == "player" then return "Player-SELF" end
    if unit == "party1" then return PEER_GUID end
end
function UnitExists(unit) return unit == "player" or unit == "party1" end
function UnitRace(unit)
    if unit == "party1" then return "Scourge", "Scourge", 5 end
    return "Orc", "Orc", 2
end
function UnitClass(unit)
    if unit == "player" then
        if LOCAL_CLASS == "WARLOCK" then return "Warlock", "WARLOCK" end
        if LOCAL_CLASS == "PRIEST" then return "Priest", "PRIEST" end
        return LOCAL_CLASS, LOCAL_CLASS
    end
    if unit == "party1" then
        if PEER_CLASS == nil then return nil end
        if PEER_CLASS == "WARLOCK" then return "Warlock", "WARLOCK" end
        if PEER_CLASS == "PRIEST" then return "Priest", "PRIEST" end
        return PEER_CLASS, PEER_CLASS
    end
end
function UnitFactionGroup() return "Horde" end
function UnitLevel() return 25 end

C_QuestLog = {
    IsQuestFlaggedCompleted = function(qid) return COMPLETED[qid] == true end,
    GetNumQuestLogEntries = function() return 0 end,
    GetInfo = function() return nil end,
}
C_Map = {
    GetBestMapForUnit = function() return 1413 end,
    GetPlayerMapPosition = function()
        return { GetXY = function() return 0.493, 0.572 end }
    end,
}

local BARRENS_AREA = 17
local quests = {
    [1740] = {
        name = "The Orb of Soran'ruk",
        questLevel = 25,
        zoneOrSort = BARRENS_AREA,
        startedBy = { { 6247 }, {}, {} },
        finishedBy = { { 6247 }, {} },
        objectives = { nil, nil, { { 6914, "Soran'ruk Fragment" } } },
        requiredRaces = 0,
        requiredClasses = 256, -- warlock
        requiredLevel = 20,
        specialFlags = 0,
        questFlags = 0,
    },
}
QuestDB = {
    GetAllIds = function() return { 1740 } end,
    Get = function(id, field) return quests[id] and quests[id][field] end,
}
NpcDB = {
    Get = function(id, field)
        if id == 6247 then
            if field == "name" then return "Doan Karhan" end
            if field == "spawns" then return { [BARRENS_AREA] = { { 49.3, 57.2 } } } end
        end
    end,
}
ObjectDB = { Get = function() return nil end }
ItemDB = {
    Get = function(id, field)
        if id ~= 6914 then return nil end
        if field == "name" then return "Soran'ruk Fragment" end
        if field == "npcDrops" then return {} end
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

local scanOpts = { includeGray = true, includeSecrets = false, includeFlights = false, includeDungeons = false, includeGroup = false }

local function stopFor(scan, questID)
    for i = 1, #(scan.stops or {}) do
        if scan.stops[i].questID == questID then return scan.stops[i] end
    end
    for i = 1, #(scan.outboundStops or {}) do
        if scan.outboundStops[i].questID == questID then return scan.outboundStops[i] end
    end
    return nil
end

local function jinxPeer(opts)
    opts = opts or {}
    return {
        name = PEER_NAME,
        display = "Jinx",
        guid = PEER_GUID,
        classFile = opts.classFile,
        active = opts.active or {},
        completed = opts.completed or {},
        progress = opts.progress or {},
        hasProgress = opts.hasProgress,
        level = 25,
    }
end

local function memberStatus(panel, display)
    local quest = panel.quests and panel.quests[1]
    if not quest then return nil end
    for i = 1, #quest.members do
        if quest.members[i].display == display or quest.members[i].name == display then
            return quest.members[i].status
        end
    end
    return nil
end

-- Solo routing: a warlock still gets The Orb of Soran'ruk.
LOCAL_CLASS = "WARLOCK"
PEER_CLASS = "PRIEST"
COMPLETED = {}
local warlockScan = ZC.QuestData:ScanZone(1413, scanOpts)
local warlockStop = stopFor(warlockScan, 1740)
truthy(warlockStop, "warlock solo route includes The Orb of Soran'ruk")
eq(warlockStop and warlockStop.kind, "PICKUP", "warlock solo stop is the pickup")
eq(warlockStop and warlockStop.x, 49.3, "pickup x is Doan Karhan")
eq(warlockStop and warlockStop.y, 57.2, "pickup y is Doan Karhan")

-- Solo routing: a priest is not sent to the warlock quest.
LOCAL_CLASS = "PRIEST"
local priestScan = ZC.QuestData:ScanZone(1413, scanOpts)
eq(stopFor(priestScan, 1740), nil, "priest solo route does not include The Orb of Soran'ruk")
LOCAL_CLASS = "WARLOCK"

-- Party Progress: local warlock needs 1740, priest peer has not accepted it.
local Sync = ZC.Sync
Sync.myActive = {}
Sync.myCompleted = {}
Sync.myProgress = {}
Sync.myHasProgress = true
Sync.myQuestTitles = { [1740] = "The Orb of Soran'ruk" }
Sync.peers = {
    [PEER_NAME] = {
        guid = PEER_GUID,
        active = {},
        completed = {},
        progress = {},
        hasProgress = true,
        zone = 1413,
        level = 25,
    },
}
local pickup = { id = "pickup_q1740", kind = "PICKUP", questID = 1740, name = "The Orb of Soran'ruk" }
local panel = Sync.BuildPartyProgress(pickup)
eq(#panel.quests, 1, "panel lists The Orb of Soran'ruk")
eq(memberStatus(panel, "Stellar"), "Needs quest", "local warlock needs the quest")
eq(memberStatus(panel, "Jinx"), "Not eligible", "priest peer is not eligible")
truthy(memberStatus(panel, "Jinx") ~= "Needs quest", "panel does not say the priest needs the quest")

-- Catch-up: local warlock already finished 1740, priest peer has not accepted it.
COMPLETED = { [1740] = true }
local doneScan = ZC.QuestData:ScanZone(1413, scanOpts)
eq(stopFor(doneScan, 1740), nil, "completed warlock solo route drops the quest")
local priestCatch = ZC.QuestData:ApplyPartySync(doneScan, { jinxPeer() }, scanOpts)
eq(priestCatch, 0, "priest peer does not add catch-up for quest 1740")
eq(stopFor(doneScan, 1740), nil, "catch-up does not add The Orb of Soran'ruk for the priest")

-- Catch-up tagging: local warlock still needs 1740, priest must not be tagged on it.
COMPLETED = {}
local tagScan = ZC.QuestData:ScanZone(1413, scanOpts)
truthy(stopFor(tagScan, 1740), "warlock still has the pickup before party sync")
ZC.QuestData:ApplyPartySync(tagScan, { jinxPeer() }, scanOpts)
local tagged = stopFor(tagScan, 1740)
truthy(tagged, "local pickup remains after party sync")
eq(tagged and tagged.partyTag, "You", "priest peer is not tagged on the warlock quest")
eq(tagged and tagged.partyCatchUp, nil, "priest peer does not turn the local pickup into catch-up")

-- A warlock peer who has not accepted 1740 still shows Needs quest.
PEER_CLASS = "WARLOCK"
PEER_NAME = "Allylock"
PEER_GUID = "Player-ALLYLOCK"
function UnitName(unit)
    if unit == "player" then return "Stellar" end
    if unit == "party1" then return PEER_NAME end
end
function UnitGUID(unit)
    if unit == "player" then return "Player-SELF" end
    if unit == "party1" then return PEER_GUID end
end
Sync.peers = {
    [PEER_NAME] = {
        guid = PEER_GUID,
        active = {},
        completed = {},
        progress = {},
        hasProgress = true,
        zone = 1413,
        level = 25,
    },
}
panel = Sync.BuildPartyProgress(pickup)
eq(memberStatus(panel, "Stellar"), "Needs quest", "local warlock still needs the quest")
eq(memberStatus(panel, "Allylock"), "Needs quest", "warlock peer who has not accepted shows Needs quest")

COMPLETED = { [1740] = true }
local warlockPeerScan = ZC.QuestData:ScanZone(1413, scanOpts)
local warlockPeerCatch = ZC.QuestData:ApplyPartySync(warlockPeerScan, {
    {
        name = PEER_NAME,
        display = "Allylock",
        guid = PEER_GUID,
        active = {},
        completed = {},
    },
}, scanOpts)
eq(warlockPeerCatch, 1, "warlock peer adds catch-up for quest 1740")
local warlockPeerStop = stopFor(warlockPeerScan, 1740)
truthy(warlockPeerStop, "catch-up adds The Orb of Soran'ruk for a warlock peer")
eq(warlockPeerStop and warlockPeerStop.kind, "PICKUP", "warlock peer catch-up is the pickup")
truthy(warlockPeerStop and warlockPeerStop.partyTag and warlockPeerStop.partyTag:find("Allylock", 1, true), "warlock peer is tagged on catch-up")

-- If the priest already has the quest active, keep treating it as needed.
PEER_CLASS = "PRIEST"
PEER_NAME = "Jinx Bumbleweed"
PEER_GUID = "Player-JINX"
function UnitName(unit)
    if unit == "player" then return "Stellar" end
    if unit == "party1" then return PEER_NAME end
end
function UnitGUID(unit)
    if unit == "player" then return "Player-SELF" end
    if unit == "party1" then return PEER_GUID end
end
COMPLETED = { [1740] = true }
local activePriestScan = ZC.QuestData:ScanZone(1413, scanOpts)
local activeCatch = ZC.QuestData:ApplyPartySync(activePriestScan, {
    jinxPeer({ active = { [1740] = true } }),
}, scanOpts)
eq(activeCatch, 1, "priest who already has 1740 active still counts as catch-up")
truthy(stopFor(activePriestScan, 1740), "active priest quest stays on the party route")

Sync.peers = {
    [PEER_NAME] = {
        guid = PEER_GUID,
        active = { [1740] = true },
        completed = {},
        progress = {},
        hasProgress = false,
        zone = 1413,
    },
}
panel = Sync.BuildPartyProgress(pickup)
eq(memberStatus(panel, "Jinx"), "in progress", "priest who already accepted shows progress, not Not eligible")

-- Unknown peer class keeps the previous Needs quest / catch-up behavior.
PEER_CLASS = nil
COMPLETED = {}
Sync.peers = {
    [PEER_NAME] = {
        guid = PEER_GUID,
        active = {},
        completed = {},
        progress = {},
        hasProgress = true,
        zone = 1413,
    },
}
panel = Sync.BuildPartyProgress(pickup)
eq(memberStatus(panel, "Jinx"), "Needs quest", "unknown peer class keeps Needs quest")

COMPLETED = { [1740] = true }
local unknownScan = ZC.QuestData:ScanZone(1413, scanOpts)
local unknownCatch = ZC.QuestData:ApplyPartySync(unknownScan, { jinxPeer() }, scanOpts)
eq(unknownCatch, 1, "unknown peer class keeps previous catch-up behavior")

-- Handshake carries class so a later lookup can use synced data.
PEER_CLASS = "PRIEST"
Sync.queue = {}
Sync.BroadcastState(1413, {}, {}, 25, false, {})
local sawClass = false
for _, it in ipairs(Sync.queue) do
    if it.msg:match("^2|H|1413|25|%d+|%d+|Player%-SELF|WARLOCK$") then sawClass = true end
end
truthy(sawClass, "handshake includes the local class")

Sync.peers = {}
eq(Sync.OnMessage("ZCLEAR", "2|H|1413|25|3|0|Player-JINX|PRIEST", "PARTY", "Jinx Bumbleweed"), nil, "class H")
eq(Sync.peers["Jinx Bumbleweed"].classFile, "PRIEST", "handshake stores peer class")

print(string.format("orb_of_soranruk_party_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
