-- A two-quest gossip or greeting must stay untouched while the player clicks.
-- Run from the repo root: lua5.1 tests/gossip_greeting_1205_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end
local function ok(cond, label) eq(cond and true or false, true, label) end

local altering = {}
local function note(name)
    altering[#altering + 1] = name
end

local gossipOpen = true
GossipFrame = {
    shown = true,
    IsShown = function(self) return self.shown end,
    GreetingPanel = { IsShown = function() return gossipOpen end },
}
QuestFrame = { IsShown = function() return false end }
QuestFrameGreetingPanel = { IsShown = function() return gossipOpen end }

local available = {
    { questID = 788, title = "Cutting Teeth" },
    { questID = 789, title = "Sting of the Scorpid" },
}
C_GossipInfo = {
    GetAvailableQuests = function() return available end,
    GetPoiForUiMapID = function() return nil end,
    GetPoiInfo = function() return nil end,
    SelectOption = function() note("C_GossipInfo.SelectOption") end,
    SelectAvailableQuest = function() note("C_GossipInfo.SelectAvailableQuest") end,
    SelectActiveQuest = function() note("C_GossipInfo.SelectActiveQuest") end,
    CloseGossip = function() note("C_GossipInfo.CloseGossip") end,
}
function SelectGossipOption() note("SelectGossipOption") end
function SelectAvailableQuest() note("SelectAvailableQuest") end
function SelectActiveQuest() note("SelectActiveQuest") end
function CloseGossip() note("CloseGossip") end
function GetNumAvailableQuests() return #available end
function GetAvailableQuestInfo(i)
    local q = available[i]
    return q and q.title, false, q and q.questID
end
function UnitGUID() return "Creature-0-0-0-0-2980-0000" end
function GetTime() return 20 end
function UnitLevel() return 5 end
function UnitRace() return "Tauren", "Tauren", 6 end
function UnitClass() return "Hunter", "HUNTER" end
function UnitFactionGroup() return "Horde" end

local timers = {}
C_Timer = {
    After = function(_, fn) timers[#timers + 1] = fn end,
}

ZoneClearerDB = { guardDirections = true, suppressedQuests = {}, suppressedLog = {}, targetMapID = 1412 }
C_Map = { GetBestMapForUnit = function() return 1412 end }

QuestDB = {
    Get = function(id, field)
        if field == "name" then return "Quest " .. tostring(id) end
        if field == "startedBy" then return { { 2980 } } end
        if field == "specialFlags" then return 0 end
        return nil
    end,
    GetAllIds = function() return { 788, 789 } end,
}
NpcDB = {
    Get = function(id, field)
        if id == 2980 and field == "questStarts" then return { 788, 789 } end
        return nil
    end,
}
ObjectDB = { Get = function() return nil end }
ItemDB = { Get = function() return nil end }

local ZC = {}
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/GuardFlag.lua"))("ZoneClearer", ZC)
ZC.QuestData.IsQuestieDBReady = function() return true end
ZC.QuestData.GetActiveQuestLog = function()
    note("GetActiveQuestLog")
    return {}
end
ZC.QuestData.GetQuestLogSlotInfo = function() return { current = 1, max = 20 } end
ZC.QuestData.QuestIsInLog = function() return false end
C_QuestLog = {
    IsOnQuest = function() return false end,
    IsQuestFlaggedCompleted = function() return false end,
}
ZC.QuestData.IsQuestCompleted = function() return false end
ZC.QuestData.IsItemDropStarter = function() return false end
ZC.QuestData.IsQuestEligibleForPlayer = function() return true end
ZC.QuestData.IsAccountEntitlementQuest = function() return false end
ZC.Refresh = function() note("ZC.Refresh") end

local gossipOffers = ZC.QuestData:ReadOfferedQuestIDs("gossip")
ok(gossipOffers[788] and gossipOffers[789], "gossip read sees both offered quests")
local greetingOffers = ZC.QuestData:ReadOfferedQuestIDs("greeting")
ok(greetingOffers[788] and greetingOffers[789], "greeting read sees both offered quests")
ZC.QuestData:VerifyNpcQuestOffers("gossip")
ZC.QuestData:VerifyNpcQuestOffers("greeting")

ok(ZC.GuardFlag:CaptureSoon(1412) == false, "a missing guard marker does not invent a flag")
for i = 1, #timers do timers[i]() end

eq(#altering, 0, "gossip and greeting reads make no call that changes the dialog")
for i = 1, #altering do
    io.stderr:write("altering call: " .. altering[i] .. "\n")
end

-- The same reads after the first quest is taken still leave the second quest alone.
available = { { questID = 789, title = "Sting of the Scorpid" } }
ZC.QuestData:VerifyNpcQuestOffers("gossip")
ZC.QuestData:ReadOfferedQuestIDs("greeting")
eq(#altering, 0, "reading the remaining quest does not alter the dialog")

local core = assert(io.open("ZoneClearer/Core.lua", "r")):read("*a")
ok(core:find("QuestDialogOpen", 1, true), "refresh waits while the quest dialog is open")
local offers = assert(io.open("ZoneClearer/QuestData.lua", "r")):read("*a")
local verify = offers:match("function QuestData:VerifyNpcQuestOffers%(source%).-function QuestData:IsPreQuestSatisfied")
ok(verify and not verify:find("GetActiveQuestLog", 1, true), "the greeting check does not rebuild the quest log")
ok(core:find("GOSSIP_CLOSED", 1, true), "the deferred refresh waits for gossip to close")
ok(core:find("QUEST_FINISHED", 1, true), "the deferred refresh waits for the quest window to close")
local guard = assert(io.open("ZoneClearer/GuardFlag.lua", "r")):read("*a")
eq(guard:find("ZC:Refresh", 1, true), nil, "guard capture retries do not refresh the route")
eq(guard:find("SelectGossipOption", 1, true), nil, "guard capture does not select a gossip option")
eq(guard:find("SelectAvailableQuest", 1, true), nil, "guard capture does not select an available quest")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("quest giver", 1, true), "changelog mentions the quest giver window")

print(string.format("gossip_greeting_1205_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
