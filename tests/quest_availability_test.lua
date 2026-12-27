-- Static and runtime filters that keep unavailable quests off the route.
-- Run from the repo root: lua5.1 tests/quest_availability_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end
local function truthy(v, label) eq(not not v, true, label) end
local function falsy(v, label) eq(not v, true, label) end

ZoneClearerDB = { suppressedQuests = {}, suppressedLog = {}, ignoredStops = {} }

function UnitName() return "Stellar" end
function UnitRace() return "Tauren", "Tauren", 6 end
function UnitClass() return "Druid", "DRUID" end
function UnitFactionGroup() return "Horde" end
function UnitLevel() return 12 end
function GetTime() return 10 end

local completed = {}
local active = {}
C_QuestLog = {
    IsQuestFlaggedCompleted = function(qid) return completed[qid] == true end,
    GetNumQuestLogEntries = function()
        local n = 0
        for _ in pairs(active) do n = n + 1 end
        return n
    end,
    GetInfo = function(i)
        local idx = 0
        for qid, info in pairs(active) do
            idx = idx + 1
            if idx == i then
                return { questID = qid, title = info.title, isHeader = false, isComplete = false }
            end
        end
    end,
    IsComplete = function() return false end,
    GetMaxNumQuestsCanAccept = function() return 20 end,
}
function GetNumQuestLogEntries()
    local n = 0
    for _ in pairs(active) do n = n + 1 end
    return 0, n
end

C_Map = {
    GetBestMapForUnit = function() return 1456 end,
    GetPlayerMapPosition = function()
        return { GetXY = function() return 0.456, 0.648 end }
    end,
    GetMapWorldSize = function() return 1000, 1000 end,
}

local TB = 1638
local PALA = 6746
local quests = {
    [60860] = {
        name = "Your Reward has Arrived!",
        questLevel = 60, requiredLevel = 1, zoneOrSort = -284,
        startedBy = { { PALA }, {}, {} }, finishedBy = { { PALA }, {} },
        requiredRaces = 0, requiredClasses = 0, specialFlags = 0, questFlags = 0,
    },
    [60870] = {
        name = "A Special Gift",
        questLevel = 60, requiredLevel = 1, zoneOrSort = -284,
        startedBy = { { 17249 }, {}, {} }, finishedBy = { { 17249 }, {} },
        specialFlags = 0, questFlags = 0,
    },
    [5844] = {
        name = "Welcome!",
        questLevel = 1, requiredLevel = 1, zoneOrSort = 221,
        startedBy = { {}, {}, { 14650 } }, finishedBy = { { 2981 }, {} },
        specialFlags = 0, questFlags = 0,
    },
    [96339] = {
        name = "Legacy Reward: Replica Ironforge Air Rifle",
        questLevel = 60, requiredLevel = 1, zoneOrSort = 17,
        startedBy = { { 6791 }, {}, {} }, finishedBy = { { 6791 }, {} },
        specialFlags = 0, questFlags = 0,
    },
    [3762] = {
        name = "Assisting Arch Druid Runetotem",
        questLevel = 50, requiredLevel = 47, zoneOrSort = TB,
        startedBy = { { PALA }, {}, {} }, finishedBy = { { 5769 }, {} },
        requiredRaces = 178, specialFlags = 0, questFlags = 0,
    },
    [1468] = {
        name = "Children's Week",
        questLevel = 60, requiredLevel = 10, zoneOrSort = -284,
        startedBy = { { 14450 }, {}, {} }, specialFlags = 0, questFlags = 0,
    },
    [9001] = {
        name = "A Normal Thunder Bluff Errand",
        questLevel = 12, requiredLevel = 10, zoneOrSort = TB,
        startedBy = { { PALA }, {}, {} }, finishedBy = { { PALA }, {} },
        specialFlags = 0, questFlags = 0,
    },
    [9002] = {
        name = "Needs A Breadcrumb",
        questLevel = 12, requiredLevel = 10, zoneOrSort = TB,
        startedBy = { { 3001 }, {}, {} }, breadcrumbs = { 9003 },
        specialFlags = 0, questFlags = 0,
    },
    [9003] = {
        name = "The Breadcrumb",
        questLevel = 12, requiredLevel = 10, zoneOrSort = TB,
        startedBy = { { 3001 }, {}, {} }, breadcrumbForQuestId = 9002,
        specialFlags = 0, questFlags = 0,
    },
    [9004] = {
        name = "Exclusive Follow-up",
        questLevel = 12, requiredLevel = 10, zoneOrSort = TB,
        startedBy = { { 3001 }, {}, {} }, preQuestGroup = { 9005 },
        specialFlags = 0, questFlags = 0,
    },
    [9005] = {
        name = "Alliance Branch",
        exclusiveTo = { 9006 },
        specialFlags = 0, questFlags = 0,
    },
    [9006] = {
        name = "Horde Branch",
        exclusiveTo = { 9005 },
        specialFlags = 0, questFlags = 0,
    },
    [9007] = {
        name = "DND FLAG Placeholder",
        questLevel = 12, requiredLevel = 1, zoneOrSort = TB,
        startedBy = { { PALA }, {}, {} }, specialFlags = 0, questFlags = 0,
    },
    [78270] = {
        name = "Goblin Lockpicks",
        questLevel = 23, requiredLevel = 1, zoneOrSort = -162,
        startedBy = { { 4086 }, {}, {} }, requiredClasses = 8,
        specialFlags = 0, questFlags = 0,
    },
}

local npcs = {
    [PALA] = { name = "Innkeeper Pala", spawns = { [TB] = { { 45.8, 64.7 } } }, questStarts = { 60860, 3762, 9001, 9007 } },
    [17249] = { name = "Landro", spawns = { [33] = { { 28.1, 75.9 } } }, questStarts = { 60870 } },
    [3001] = { name = "Bluffwatcher", spawns = { [TB] = { { 40.0, 50.0 } } }, questStarts = { 9002, 9003, 9004 } },
    [5769] = { name = "Hamuul Runetotem", spawns = { [TB] = { { 34.0, 48.0 } } } },
    [14450] = { name = "Orphan Matron Nightingale", spawns = { [TB] = { { 50.0, 50.0 } } } },
}

QuestDB = {
    GetAllIds = function()
        local ids = {}
        for qid in pairs(quests) do ids[#ids + 1] = qid end
        table.sort(ids)
        return ids
    end,
    Get = function(id, field) return quests[id] and quests[id][field] end,
}
NpcDB = {
    Get = function(id, field) return npcs[id] and npcs[id][field] end,
}
ObjectDB = { Get = function() return nil end }
ItemDB = { Get = function() return nil end }

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
local QD = ZC.QuestData
QD:Init()

local ctx = QD:GetPlayerContext()
local opts = { includeGray = true, includeGroup = true, includeDungeons = false }

falsy(QD:IsQuestEligibleForPlayer(60860, ctx, opts, {}), "60860 Your Reward has Arrived is not eligible")
falsy(QD:IsQuestEligibleForPlayer(60870, ctx, opts, {}), "60870 A Special Gift is not eligible")
falsy(QD:IsQuestEligibleForPlayer(5844, ctx, opts, {}), "Welcome! Collector's Edition quest is not eligible")
falsy(QD:IsQuestEligibleForPlayer(96339, ctx, opts, {}), "Legacy Reward quest is not eligible")
falsy(QD:IsQuestEligibleForPlayer(1468, ctx, opts, {}), "Children's Week sort -284 is hidden while the event is inactive")
falsy(QD:IsQuestEligibleForPlayer(9007, ctx, opts, {}), "DND FLAG placeholder is hidden")
truthy(QD:IsQuestEligibleForPlayer(9001, ctx, opts, {}), "ordinary innkeeper quest stays eligible")
truthy(QD:IsAccountEntitlementQuest(60860), "60860 is an account-entitlement quest")
falsy(QD:IsAccountEntitlementQuest(78270), "Forever 78270 Goblin Lockpicks is not treated as Classic A Special Delivery")
falsy(QD:IsSuspiciousInnkeeperPromo(3762), "level 47 innkeeper breadcrumb is not treated as a promo")

active[60860] = { title = "Your Reward has Arrived!" }
truthy(QD:IsQuestEligibleForPlayer(60860, ctx, opts, QD:GetActiveQuestLog()), "entitlement quest already in the log stays routable")
active[60860] = nil

active[9003] = { title = "The Breadcrumb" }
falsy(QD:IsQuestEligibleForPlayer(9002, ctx, opts, QD:GetActiveQuestLog()), "quest is hidden while its breadcrumb is in the log")
active[9003] = nil

completed[9006] = true
truthy(QD:IsPreQuestSatisfied(9005), "exclusive alternative satisfies a missing prerequisite")
truthy(QD:IsQuestEligibleForPlayer(9004, ctx, opts, {}), "follow-up stays available after the exclusive branch")
completed[9006] = nil
falsy(QD:IsQuestEligibleForPlayer(9004, ctx, opts, {}), "follow-up stays hidden before either exclusive branch")

local scan = QD:ScanZone(1456, {
    includeGray = true, includeSecrets = false, includeFlights = false,
    includeDungeons = false, includeGroup = true, includeRecipes = false,
    includePets = false, includeTrainers = false,
})
local function hasQuest(list, qid)
    for i = 1, #(list or {}) do
        if list[i].questID == qid then return true end
    end
    return false
end
falsy(hasQuest(scan.stops, 60860), "Thunder Bluff route does not recommend 60860")
falsy(hasQuest(scan.questsRemaining, 60860), "60860 is excluded from remaining quests")
truthy(hasQuest(scan.stops, 9001), "ordinary Pala quest remains on the Thunder Bluff route")
local counted60860 = false
for i = 1, #scan.questsRemaining do
    if scan.questsRemaining[i].questID == 60860 then counted60860 = true end
end
falsy(counted60860, "60860 is excluded from zone quest counts")

-- Runtime gossip verification
local offered = {}
C_GossipInfo = {
    GetAvailableQuests = function() return offered end,
}
UnitGUID = function(unit)
    if unit == "npc" then return "Creature-0-1-1-1456-6746-0000000001" end
end

offered = { { questID = 9001, title = "A Normal Thunder Bluff Errand" } }
eq(QD:VerifyNpcQuestOffers("gossip"), 0, "Pala offering the normal quest does not suppress it")
falsy(QD:IsQuestSuppressed(9001), "offered quest is not suppressed")

-- 3762 requires level 47, so a level 12 druid is already ineligible and must not be suppressed.
eq(QD:VerifyNpcQuestOffers("gossip"), 0, "ineligible class/level quests are not runtime-suppressed")

-- Make a fake eligible pickup that Pala is not offering.
quests[9008] = {
    name = "Missing Pala Pickup",
    questLevel = 12, requiredLevel = 10, zoneOrSort = TB,
    startedBy = { { PALA }, {}, {} }, specialFlags = 0, questFlags = 0,
}
npcs[PALA].questStarts = { 60860, 3762, 9001, 9007, 9008 }
offered = { { questID = 9001, title = "A Normal Thunder Bluff Errand" } }
eq(QD:VerifyNpcQuestOffers("gossip"), 1, "eligible pickup missing from Pala gossip is suppressed")
truthy(QD:IsQuestSuppressed(9008), "missing pickup is stored as suppressed")
falsy(QD:IsQuestEligibleForPlayer(9008, ctx, opts, {}), "suppressed pickup is no longer eligible")

offered = { { questID = 9001 }, { questID = 9008 } }
eq(QD:VerifyNpcQuestOffers("gossip"), 0, "later offer clears the suppression")
falsy(QD:IsQuestSuppressed(9008), "suppression clears when the NPC offers the quest")

-- Re-suppress, then level-up clears temporary suppression.
offered = { { questID = 9001 } }
QD:VerifyNpcQuestOffers("gossip")
truthy(QD:IsQuestSuppressed(9008), "temporary suppression is stored again")
eq(QD:ClearTemporarySuppressions(), 1, "level-up or turn-in clears temporary suppressions")
falsy(QD:IsQuestSuppressed(9008), "temporary suppression is gone after re-evaluation")

-- Full quest log must not suppress.
QD:SuppressQuest(9008, { name = "Missing Pala Pickup", persistent = false })
QD:ClearAllSuppressions()
C_QuestLog.GetMaxNumQuestsCanAccept = function() return 1 end
active[1] = { title = "Filler" }
eq(QD:VerifyNpcQuestOffers("gossip"), 0, "full quest log does not suppress missing offers")
active[1] = nil
C_QuestLog.GetMaxNumQuestsCanAccept = function() return 20 end

-- Secret GUID and missing gossip data must not suppress.
issecretvalue = function(v) return v == "secret-guid" end
UnitGUID = function() return "secret-guid" end
eq(QD:VerifyNpcQuestOffers("gossip"), 0, "secret NPC GUID does not suppress quests")
UnitGUID = function() return "Creature-0-1-1-1456-6746-0000000001" end
C_GossipInfo.GetAvailableQuests = function() return nil end
eq(QD:VerifyNpcQuestOffers("gossip"), 0, "unread gossip quest list does not suppress quests")

-- Item starters are ignored even if listed on the NPC.
C_GossipInfo.GetAvailableQuests = function() return {} end
quests[9009] = {
    name = "Voucher Turn-in",
    questLevel = 1, requiredLevel = 1, zoneOrSort = TB,
    startedBy = { { PALA }, {}, { 14650 } }, specialFlags = 0, questFlags = 0,
}
-- Welcome! is already statically ineligible; use a non-entitlement item+npc starter.
quests[9009].name = "Bring The Voucher"
npcs[PALA].questStarts = { 9009 }
eq(QD:VerifyNpcQuestOffers("gossip"), 1, "NPC starter quest missing from gossip can be suppressed")
QD:ClearAllSuppressions()
quests[9009].startedBy = { {}, {}, { 14650 } }
eq(QD:QuestStartedByNpc(9009, PALA), false, "item-only starter is not treated as started by the NPC")
eq(QD:VerifyNpcQuestOffers("gossip"), 0, "item starter quest is not suppressed from NPC gossip")

eq(QD:NpcIDFromGUID("Creature-0-1-1-1456-6746-0000000001"), 6746, "parses Creature GUID NPC ID")
eq(QD:NpcIDFromGUID("Player-1-ABCDEF"), nil, "ignores player GUIDs")

print(string.format("quest_availability_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
