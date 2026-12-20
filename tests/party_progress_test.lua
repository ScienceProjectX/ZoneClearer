-- Mocked Lua tests for v1.7.9 party progress sync and panel rules.
-- Run from the repo root: lua5.1 tests/party_progress_test.lua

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

local function loadAddon(path, ZC)
    local chunk = assert(loadfile(path))
    return chunk("ZoneClearer", ZC)
end

-- Minimal WoW globals used by SecretsData / QuestData.
ZoneClearerDB = { syncGroup = true }
function GetTime() return 10 end
function IsInRaid() return RAID == true end
function IsInGroup() return PARTY == true end
function GetNumSubgroupMembers() return PARTY and 1 or 0 end
function UnitName(unit)
    if unit == "player" then return "Shaun Taygar" end
    if unit == "party1" then return "Ally One" end
    return nil
end
function UnitGUID(unit)
    if unit == "player" then return "Player-SELF" end
    if unit == "party1" then return "Player-ALLY" end
    return nil
end
function UnitExists(unit) return unit == "player" or (PARTY and unit == "party1") end
function Ambiguate(name) return name end

PARTY = true
RAID = false

local ZC = {}
loadAddon("ZoneClearer/SecretsData.lua", ZC)
loadAddon("ZoneClearer/QuestData.lua", ZC)
local Sync = ZC.Sync

-- 1) Fraction formatting uses N/M, never "of".
eq(Sync.FormatObjectiveFraction({ numFulfilled = 3, numRequired = 8, type = "item" }), "3/8 collected", "collect fraction")
eq(Sync.FormatObjectiveFraction({ numFulfilled = 3, numRequired = 8, text = "Linen Cloth: 3/8 collected" }), "3/8 collected", "collect from text")
eq(Sync.FormatObjectiveFraction({ numFulfilled = 2, numRequired = 10, type = "monster" }), "2/10", "kill fraction")
eq(Sync.FormatObjectiveList({
    { numFulfilled = 3, numRequired = 8, type = "item" },
    { numFulfilled = 1, numRequired = 4, type = "monster" },
}), "3/8 collected, 1/4", "multi objective fractions")
truthy(not tostring(Sync.FormatObjectiveFraction({ numFulfilled = 3, numRequired = 8, type = "item" })):find(" of ", 1, true), "no 'of' wording")

-- 2) Complete vs active, including yourself.
eq(Sync.FormatMemberQuestStatus({ completed = true, active = false }), "Complete", "completed member")
eq(Sync.FormatMemberQuestStatus({
    completed = false, active = true, hasProgress = true,
    progress = { { numFulfilled = 3, numRequired = 8, type = "item" } },
}), "3/8 collected", "active member fraction")

-- 3) Older peer with no progress data: in progress, no fraction, no error.
eq(Sync.FormatMemberQuestStatus({ completed = false, active = true, hasProgress = false }), "in progress", "older peer active")
eq(Sync.FormatMemberQuestStatus({ completed = true, active = false, hasProgress = false }), "Complete", "older peer complete")
eq(Sync.FormatMemberQuestStatus({ completed = false, active = false }), "Needs quest", "member needs the quest")
eq(Sync.FormatMemberQuestStatus({ completed = false, active = false, eligible = false }), "Not eligible", "ineligible member is not marked as needing the quest")

-- 4) Encode / parse Q packets. Protocol version stays 2.
local encoded = Sync.EncodeQuestProgress(7, 3513, {
    { index = 1, numFulfilled = 3, numRequired = 8, type = "item" },
})
eq(#encoded, 1, "one Q packet")
eq(encoded[1], "2|Q|7|3513|1:3:8:item", "Q packet payload")
local parsed = {}
local parts = {}
for p in string.gmatch(encoded[1] .. "|", "(.-)|") do parts[#parts + 1] = p end
Sync.ParseQuestProgress(parts, parsed)
eq(parsed[3513][1].numFulfilled, 3, "parsed fulfilled")
eq(parsed[3513][1].numRequired, 8, "parsed required")
eq(parsed[3513][1].type, "item", "parsed type")

-- 5) Broadcast includes Q packets for active quests.
Sync.queue = {}
Sync.BroadcastState(1413, { [3513] = true }, { [100] = true }, 20, false, {
    [3513] = { { index = 1, numFulfilled = 3, numRequired = 8, type = "item" } },
})
local sawQ, sawE, sawH = false, false, false
for _, it in ipairs(Sync.queue) do
    if it.msg:sub(1, 4) == "2|Q|" then sawQ = true end
    if it.msg:sub(1, 4) == "2|E|" then sawE = true end
    if it.msg:sub(1, 4) == "2|H|" then sawH = true end
    truthy(#it.msg <= 250, "packet under 250 bytes: " .. it.msg)
end
truthy(sawH, "broadcast sends H")
truthy(sawQ, "broadcast sends Q")
truthy(sawE, "broadcast sends E")

-- 6) Older peer handshake without Q still stores active/completed.
Sync.peers = {}
eq(Sync.OnMessage("ZCLEAR", "2|H|1413|18|3|0|Player-ALLY", "PARTY", "Ally One"), nil, "older H")
eq(Sync.OnMessage("ZCLEAR", "2|A|3|3513", "PARTY", "Ally One"), nil, "older A")
eq(Sync.OnMessage("ZCLEAR", "2|C|3|100", "PARTY", "Ally One"), "refresh", "older C")
eq(Sync.OnMessage("ZCLEAR", "2|E|3", "PARTY", "Ally One"), "refresh", "older E")
local older = Sync.peers["Ally One"]
truthy(older, "older peer stored")
eq(older.active[3513], true, "older peer active quest")
eq(older.completed[100], true, "older peer completed quest")
eq(older.hasProgress, false, "older peer has no progress flag")

-- 7) New peer Q packets attach progress.
Sync.peers = {}
Sync.OnMessage("ZCLEAR", "2|H|1413|18|4|0|Player-ALLY", "PARTY", "Ally One")
Sync.OnMessage("ZCLEAR", "2|A|4|3513", "PARTY", "Ally One")
Sync.OnMessage("ZCLEAR", "2|Q|4|3513|1:3:8:item", "PARTY", "Ally One")
eq(Sync.OnMessage("ZCLEAR", "2|E|4", "PARTY", "Ally One"), "refresh", "new peer E")
local newer = Sync.peers["Ally One"]
eq(newer.hasProgress, true, "new peer has progress")
eq(newer.progress[3513][1].numFulfilled, 3, "new peer fulfilled")
eq(Sync.FormatObjectiveList(newer.progress[3513]), "3/8 collected", "peer fraction display")

-- Unknown Q from an older-style parser path must not throw.
local okUnknown = pcall(Sync.OnMessage, "ZCLEAR", "2|Q|99|3513|1:1:2:item", "PARTY", "Ally One")
truthy(okUnknown, "stray Q does not error")

-- 8) Panel rows: include yourself; Complete vs fraction; older peer omits fraction.
Sync.myActive = { [3513] = true }
Sync.myCompleted = {}
Sync.myProgress = { [3513] = { { index = 1, numFulfilled = 3, numRequired = 8, type = "item" } } }
Sync.myHasProgress = true
Sync.myQuestTitles = { [3513] = "Kobold Camp Cleanup" }
Sync.peers = {
    ["Ally One"] = {
        active = {},
        completed = { [3513] = true },
        progress = {},
        hasProgress = true,
    },
}
local arrowQuest = { id = "obj_q3513", kind = "OBJECTIVE", questID = 3513, name = "The Runed Scroll" }
local panel = Sync.BuildPartyProgress(arrowQuest)
eq(panel.visible, true, "panel visible with a peer")
eq(#panel.quests, 1, "only the arrow quest is listed")
eq(panel.quests[1].title, "Kobold Camp Cleanup", "quest title")
eq(panel.quests[1].members[1].self, true, "self listed first")
eq(panel.quests[1].members[1].status, "3/8 collected", "self fraction")
eq(panel.quests[1].members[2].status, "Complete", "ally complete")

-- A different differing quest must not appear when the arrow is on 3513.
Sync.myActive[897] = true
Sync.peers["Ally One"].completed[897] = true
panel = Sync.BuildPartyProgress(arrowQuest)
eq(#panel.quests, 1, "does not list other differing quests")
eq(panel.quests[1].questID, 3513, "arrow quest stays selected")

-- Secret / book stops hide the panel and do not fall back to other quests.
panel = Sync.BuildPartyProgress({ id = "secret_csb_barrens", kind = "SECRET", name = "Cozy Sleeping Bag" })
eq(#panel.quests, 0, "secret stop hides panel")
panel = Sync.BuildPartyProgress({ id = "book_11", kind = "BOOK", questID = 78145, name = "Arcanic Systems Manual" })
eq(#panel.quests, 0, "book stop hides panel")
eq(Sync.ArrowQuestID({ kind = "FLIGHT", questID = 1 }), nil, "flight stop is not a quest")

Sync.peers["Ally One"] = {
    active = { [3513] = true },
    completed = {},
    progress = {},
    hasProgress = false,
}
panel = Sync.BuildPartyProgress(arrowQuest)
eq(#panel.quests, 1, "older peer still listed")
eq(panel.quests[1].members[2].status, "in progress", "older peer omits fraction")

-- Arrow on a pickup: local player has not accepted the quest, peer has completed it.
Sync.myActive = {}
Sync.myCompleted = {}
Sync.myProgress = {}
Sync.myQuestTitles = {}
Sync.peers = {
    ["Jinx"] = {
        active = {},
        completed = { [98093] = true },
        progress = {},
        hasProgress = true,
    },
}
local pickup = { id = "pickup_q98093", kind = "PICKUP", questID = 98093, name = "Field to Clear" }
eq(Sync.ArrowQuestID(pickup), 98093, "pickup stop keeps its quest ID")
panel = Sync.BuildPartyProgress(pickup)
eq(#panel.quests, 1, "pickup with a completed peer shows the panel")
eq(panel.quests[1].title, "Field to Clear", "pickup uses the quest name")
eq(panel.quests[1].members[1].status, "Needs quest", "local player needs the quest")
eq(panel.quests[1].members[2].display, "Jinx", "peer listed")
eq(panel.quests[1].members[2].status, "Complete", "peer who finished shows Complete")

-- Same progress on both sides still shows every member.
Sync.myActive = { [3513] = true }
Sync.myCompleted = {}
Sync.myProgress = { [3513] = { { index = 1, numFulfilled = 3, numRequired = 8, type = "item" } } }
Sync.myHasProgress = true
Sync.peers = {
    ["Ally One"] = {
        active = { [3513] = true },
        completed = {},
        progress = { [3513] = { { index = 1, numFulfilled = 3, numRequired = 8, type = "item" } } },
        hasProgress = true,
    },
}
panel = Sync.BuildPartyProgress(arrowQuest)
eq(#panel.quests, 1, "identical progress still shows the panel")
eq(#panel.quests[1].members, 2, "identical progress lists every member")
eq(panel.quests[1].members[1].status, "3/8 collected", "self identical fraction")
eq(panel.quests[1].members[2].status, "3/8 collected", "peer identical fraction")

-- Active quest whose counts never arrived still shows in progress.
Sync.peers["Ally One"] = {
    active = { [3513] = true },
    completed = {},
    progress = {},
    hasProgress = false,
}
panel = Sync.BuildPartyProgress(arrowQuest)
eq(#panel.quests, 1, "missing counts still show the panel")
eq(panel.quests[1].members[2].status, "in progress", "missing counts omit the fraction")

-- Throttled Q sends stay queued longer than ordinary messages.
eq(Sync.STATE_MAX_RETRIES > Sync.MAX_RETRIES, true, "state packets retry past the normal drop limit")

-- 9) Visibility rules.
eq(Sync.PartyPanelShouldShow({ syncOn = true, inPartyNotRaid = true, collapsed = false, trackerShown = true, peerCount = 1 }), true, "show in party")
eq(Sync.PartyPanelShouldShow({ syncOn = true, inPartyNotRaid = false, collapsed = false, trackerShown = true, peerCount = 1 }), false, "hide solo or raid")
eq(Sync.PartyPanelShouldShow({ syncOn = false, inPartyNotRaid = true, collapsed = false, trackerShown = true, peerCount = 1 }), false, "hide sync off")
eq(Sync.PartyPanelShouldShow({ syncOn = true, inPartyNotRaid = true, collapsed = true, trackerShown = true, peerCount = 1 }), false, "hide collapsed")
eq(Sync.PartyPanelShouldShow({ syncOn = true, inPartyNotRaid = true, collapsed = false, trackerShown = false, peerCount = 1 }), false, "hide tracker closed")
eq(Sync.PartyPanelShouldShow({ syncOn = true, inPartyNotRaid = true, collapsed = false, trackerShown = true, peerCount = 0 }), false, "hide with no synced peer")

PARTY = false
eq(Sync.InPartyNotRaid(), false, "solo is not party")
PARTY = true
RAID = true
eq(Sync.InPartyNotRaid(), false, "raid does not run party sync")
RAID = false
eq(Sync.InPartyNotRaid(), true, "party not raid")

-- 10) Local objective counts from C_QuestLog.GetQuestObjectives.
C_QuestLog = {
    GetNumQuestLogEntries = function() return 1 end,
    GetInfo = function() return { questID = 3513, title = "Kobold Camp Cleanup", isHeader = false } end,
    IsComplete = function() return false end,
    GetQuestObjectives = function()
        return { { text = "Linen Cloth: 3/8", finished = false, numFulfilled = 3, numRequired = 8, type = "item" } }
    end,
}
local log = ZC.QuestData:GetActiveQuestLog()
eq(log[3513].objectives[1].numFulfilled, 3, "local fulfilled")
eq(log[3513].objectives[1].numRequired, 8, "local required")
local progress = Sync.BuildMyProgress()
eq(Sync.FormatObjectiveList(progress[3513]), "3/8 collected", "local progress fraction")

-- Classic fallback parses 3/8 from leaderboard text.
C_QuestLog = nil
function GetNumQuestLogEntries() return 1 end
function GetQuestLogTitle() return "Kobold Camp Cleanup", 10, nil, false, nil, false, nil, 3513 end
function GetNumQuestLeaderBoards() return 1 end
function GetQuestLogLeaderBoard() return "Linen Cloth: 3/8", "item", false end
log = ZC.QuestData:GetActiveQuestLog()
eq(log[3513].objectives[1].numFulfilled, 3, "classic fulfilled")
eq(log[3513].objectives[1].numRequired, 8, "classic required")

print(string.format("party_progress_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
