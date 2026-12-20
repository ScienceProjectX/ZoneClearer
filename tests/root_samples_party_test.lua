-- Party profession eligibility for Root Samples (quest 866, Herbalism).
-- Run from the repo root: lua5.1 tests/root_samples_party_test.lua
-- Jinx does not have Herbalism, so she cannot take Root Samples.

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

local LOCAL_HERBALISM = 0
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
function UnitRace() return "Scourge", "Scourge", 5 end
function UnitClass(unit)
    if unit == "party1" then return "Priest", "PRIEST" end
    return "Warlock", "WARLOCK"
end
function UnitFactionGroup() return "Horde" end
function UnitLevel() return 26 end

C_SkillInfo = {
    GetNumSkillLines = function() return 1 end,
    GetSkillLineInfo = function()
        if LOCAL_HERBALISM and LOCAL_HERBALISM > 0 then
            return { name = "Herbalism", isHeader = false, rank = LOCAL_HERBALISM, skillID = 182 }
        end
        return { name = "Herbalism", isHeader = true, isCollapsed = false }
    end,
}

C_QuestLog = {
    IsQuestFlaggedCompleted = function(qid) return COMPLETED[qid] == true end,
    GetNumQuestLogEntries = function() return 0 end,
    GetInfo = function() return nil end,
}
C_Map = {
    GetBestMapForUnit = function() return 1413 end,
    GetPlayerMapPosition = function()
        return { GetXY = function() return 0.624, 0.376 end }
    end,
}

local BARRENS_AREA = 17
local quests = {
    [866] = {
        name = "Root Samples",
        questLevel = 16,
        zoneOrSort = BARRENS_AREA,
        startedBy = { { 3446 }, {}, {} },
        finishedBy = { { 3446 }, {} },
        objectives = { nil, nil, { { 5056, "Root Sample" } } },
        requiredRaces = 0,
        requiredClasses = 0,
        requiredLevel = 0,
        requiredSkill = { 182, 1 },
        specialFlags = 0,
        questFlags = 0,
    },
}
QuestDB = {
    GetAllIds = function() return { 866 } end,
    Get = function(id, field) return quests[id] and quests[id][field] end,
}
NpcDB = {
    Get = function(id, field)
        if id == 3446 then
            if field == "name" then return "Mebok Mizzyrix" end
            if field == "spawns" then return { [BARRENS_AREA] = { { 62.4, 37.6 } } } end
        end
    end,
}
ObjectDB = { Get = function() return nil end }
ItemDB = {
    Get = function(id, field)
        if id ~= 5056 then return nil end
        if field == "name" then return "Root Sample" end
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
    return nil
end

local function jinxPeer(opts)
    opts = opts or {}
    return {
        name = PEER_NAME,
        display = "Jinx",
        guid = PEER_GUID,
        classFile = "PRIEST",
        skills = opts.skills,
        active = opts.active or {},
        completed = opts.completed or {},
        progress = opts.progress or {},
        hasProgress = opts.hasProgress,
        level = 27,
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

-- Local profession filter: no Herbalism hides Root Samples.
LOCAL_HERBALISM = 0
eq(ZC.QuestData:GetPlayerSkillRank(182), 0, "local player has no Herbalism")
local noHerbScan = ZC.QuestData:ScanZone(1413, scanOpts)
eq(stopFor(noHerbScan, 866), nil, "local player without Herbalism is not routed to Root Samples")

-- Local profession filter: Herbalism still routes the pickup.
LOCAL_HERBALISM = 75
local herbScan = ZC.QuestData:ScanZone(1413, scanOpts)
local herbStop = stopFor(herbScan, 866)
truthy(herbStop, "local herbalist is routed to Root Samples")
eq(herbStop and herbStop.kind, "PICKUP", "local Root Samples stop is the pickup")
eq(herbStop and herbStop.x, 62.4, "pickup x is Mebok Mizzyrix")
eq(herbStop and herbStop.y, 37.6, "pickup y is Mebok Mizzyrix")

local Sync = ZC.Sync
local pickup = { id = "pickup_q866", kind = "PICKUP", questID = 866, name = "Root Samples" }

-- Screenshot case: Stellar has no Herbalism, Jinx has no Herbalism.
LOCAL_HERBALISM = 0
Sync.myActive = {}
Sync.myCompleted = {}
Sync.myProgress = {}
Sync.myHasProgress = true
Sync.myQuestTitles = { [866] = "Root Samples" }
Sync.peers = {
    [PEER_NAME] = {
        guid = PEER_GUID,
        classFile = "PRIEST",
        skills = { [182] = 0 },
        active = {},
        completed = {},
        progress = {},
        hasProgress = true,
        zone = 1413,
        level = 27,
    },
}
local panel = Sync.BuildPartyProgress(pickup)
eq(#panel.quests, 1, "panel lists Root Samples")
eq(memberStatus(panel, "Stellar"), "Not eligible", "local player without Herbalism is Not eligible")
eq(memberStatus(panel, "Jinx"), "Not eligible", "Jinx without Herbalism is Not eligible")
truthy(memberStatus(panel, "Jinx") ~= "Needs quest", "panel does not say Jinx needs Root Samples")

COMPLETED = { [866] = true }
-- Local player already finished it in this catch-up check; Jinx still has no Herbalism.
LOCAL_HERBALISM = 75
COMPLETED = {}
local localDone = false
C_QuestLog.IsQuestFlaggedCompleted = function(qid) return localDone or COMPLETED[qid] == true end
localDone = true
local catchScan = ZC.QuestData:ScanZone(1413, scanOpts)
eq(stopFor(catchScan, 866), nil, "completed local herbalist solo route drops Root Samples")
local catchCount = ZC.QuestData:ApplyPartySync(catchScan, {
    jinxPeer({ skills = { [182] = 0 } }),
}, scanOpts)
eq(catchCount, 0, "Jinx without Herbalism does not add Root Samples catch-up")
eq(stopFor(catchScan, 866), nil, "catch-up does not route to Mebok Mizzyrix for Jinx")

-- Unknown peer profession must not create a catch-up pickup.
local unknownScan = ZC.QuestData:ScanZone(1413, scanOpts)
local unknownCatch = ZC.QuestData:ApplyPartySync(unknownScan, { jinxPeer() }, scanOpts)
eq(unknownCatch, 0, "unknown peer profession does not add Root Samples catch-up")
eq(stopFor(unknownScan, 866), nil, "unknown profession does not route the party to Root Samples")

Sync.peers[PEER_NAME].skills = nil
panel = Sync.BuildPartyProgress(pickup)
eq(memberStatus(panel, "Jinx"), "Not eligible", "unknown peer profession is not marked Needs quest")

-- A peer with Herbalism still needs the quest.
Sync.peers[PEER_NAME].skills = { [182] = 80 }
panel = Sync.BuildPartyProgress(pickup)
eq(memberStatus(panel, "Jinx"), "Needs quest", "peer with Herbalism needs Root Samples")

local herbPeerScan = ZC.QuestData:ScanZone(1413, scanOpts)
local herbPeerCatch = ZC.QuestData:ApplyPartySync(herbPeerScan, {
    jinxPeer({ skills = { [182] = 80 } }),
}, scanOpts)
eq(herbPeerCatch, 1, "peer with Herbalism adds Root Samples catch-up")
local herbPeerStop = stopFor(herbPeerScan, 866)
truthy(herbPeerStop, "catch-up adds Root Samples for a herbalist peer")
eq(herbPeerStop and herbPeerStop.kind, "PICKUP", "herbalist peer catch-up is the pickup")

-- If Jinx already has Root Samples active, keep treating it as needed.
local activeScan = ZC.QuestData:ScanZone(1413, scanOpts)
local activeCatch = ZC.QuestData:ApplyPartySync(activeScan, {
    jinxPeer({ skills = { [182] = 0 }, active = { [866] = true } }),
}, scanOpts)
eq(activeCatch, 1, "peer who already has Root Samples active still counts as catch-up")
truthy(stopFor(activeScan, 866), "active Root Samples stays on the party route")

Sync.peers[PEER_NAME].skills = { [182] = 0 }
Sync.peers[PEER_NAME].active = { [866] = true }
panel = Sync.BuildPartyProgress(pickup)
eq(memberStatus(panel, "Jinx"), "in progress", "peer who already accepted shows progress, not Not eligible")

-- Handshake carries profession ranks.
LOCAL_HERBALISM = 0
Sync.queue = {}
Sync.BroadcastState(1413, {}, {}, 26, false, {})
local sawSkills = false
for _, it in ipairs(Sync.queue) do
    if it.msg:match("^2|S|%d+|") and it.msg:find("182:0", 1, true) then sawSkills = true end
    truthy(#it.msg <= 250, "packet under 250 bytes: " .. it.msg)
end
truthy(sawSkills, "handshake sends Herbalism rank 0")

Sync.peers = {}
eq(Sync.OnMessage("ZCLEAR", "2|H|1413|27|3|0|Player-JINX|PRIEST", "PARTY", "Jinx Bumbleweed"), nil, "skill H")
eq(Sync.OnMessage("ZCLEAR", "2|S|3|182:0,186:0", "PARTY", "Jinx Bumbleweed"), "refresh", "skill S")
eq(Sync.peers["Jinx Bumbleweed"].skills[182], 0, "handshake stores peer Herbalism rank")

print(string.format("root_samples_party_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
