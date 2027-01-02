-- A trainer gossip with a ready turn-in must stay clickable.
-- Run from the repo root: lua5.1 tests/trainer_turnin_1210_test.lua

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

local gossipShown = false
local questShown = false
GossipFrame = {
    shown = false,
    IsShown = function(self) return self.shown end,
    IsVisible = function(self) return self.shown end,
    Hide = function() note("GossipFrame.Hide") end,
    GreetingPanel = {
        shown = true,
        IsShown = function(self) return self.shown end,
        IsVisible = function() return gossipShown end,
    },
}
QuestFrame = {
    shown = false,
    IsShown = function(self) return self.shown end,
    IsVisible = function(self) return self.shown end,
    Hide = function() note("QuestFrame.Hide") end,
}
QuestFrameGreetingPanel = {
    IsShown = function() return true end,
    IsVisible = function() return questShown end,
}
ClassTrainerFrame = {
    shown = false,
    IsShown = function(self) return self.shown end,
    IsVisible = function(self) return self.shown end,
}
QuestFrameCompleteButton = {
    Click = function() note("QuestFrameCompleteButton.Click") end,
    Hide = function() note("QuestFrameCompleteButton.Hide") end,
    SetScript = function() note("QuestFrameCompleteButton.SetScript") end,
    HookScript = function() note("QuestFrameCompleteButton.HookScript") end,
}
QuestFrameCompleteQuestButton = {
    Click = function() note("QuestFrameCompleteQuestButton.Click") end,
    Hide = function() note("QuestFrameCompleteQuestButton.Hide") end,
    SetScript = function() note("QuestFrameCompleteQuestButton.SetScript") end,
    HookScript = function() note("QuestFrameCompleteQuestButton.HookScript") end,
}

C_GossipInfo = {
    GetAvailableQuests = function() return {} end,
    GetActiveQuests = function() return { { questID = 92484, title = "Embracing the Elements", isComplete = true } } end,
    GetPoiForUiMapID = function() return nil end,
    GetPoiInfo = function() return nil end,
    SelectOption = function() note("C_GossipInfo.SelectOption") end,
    SelectAvailableQuest = function() note("C_GossipInfo.SelectAvailableQuest") end,
    SelectActiveQuest = function() note("C_GossipInfo.SelectActiveQuest") end,
    CloseGossip = function() note("C_GossipInfo.CloseGossip") end,
}
function SelectGossipOption() note("SelectGossipOption") end
function SelectGossipActiveQuest() note("SelectGossipActiveQuest") end
function SelectGossipAvailableQuest() note("SelectGossipAvailableQuest") end
function SelectActiveQuest() note("SelectActiveQuest") end
function CloseGossip() note("CloseGossip") end
function CloseQuest() note("CloseQuest") end
function GetNumActiveQuests() return 1 end
function GetActiveQuestID() return 92484 end
function UnitGUID() return "Creature-0-0-0-0-251374-0000" end
function GetTime() return 20 end
function UnitLevel() return 2 end
function UnitRace() return "Skyborne", "Skyborne", 96 end
function UnitClass() return "Shaman", "SHAMAN" end
function UnitFactionGroup() return "Horde" end

C_Timer = { After = function(_, fn) fn() end }
ZoneClearerDB = { guardDirections = true, suppressedQuests = {}, suppressedLog = {}, targetMapID = 2521 }
C_Map = { GetBestMapForUnit = function() return 2521 end }

QuestDB = {
    Get = function(id, field)
        if id ~= 92484 then return nil end
        if field == "name" then return "Embracing the Elements" end
        if field == "startedBy" then return { { 251361 } } end
        if field == "finishedBy" then return { { 251374 } } end
        if field == "specialFlags" then return 0 end
        return nil
    end,
    GetAllIds = function() return { 92484 } end,
}
NpcDB = {
    Get = function(id, field)
        if id == 251374 and field == "questStarts" then return { 92466, 92467 } end
        if id == 251374 and field == "questEnds" then return { 92484 } end
        if id == 251374 and field == "name" then return "Windshaper Boro" end
        return nil
    end,
}
ObjectDB = { Get = function() return nil end }
ItemDB = { Get = function() return nil end }

local ZC = {}
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/GuardFlag.lua"))("ZoneClearer", ZC)
-- Core.lua owns the dialog guard. Load it after the frame stubs above.
function CreateFrame()
    local f = { shown = true }
    function f:RegisterEvent() end
    function f:SetScript() end
    function f:Hide() end
    function f:Show() end
    function f:IsShown() return self.shown end
    return f
end
SlashCmdList = {}
UIParent = CreateFrame()
assert(loadfile("ZoneClearer/Core.lua"))("ZoneClearer", ZC)
ZC.QuestData.IsQuestieDBReady = function() return true end
ZC.QuestData.GetQuestLogSlotInfo = function() return { current = 1, max = 20 } end
ZC.QuestData.QuestIsInLog = function(qid) return qid == 92484 end
ZC.QuestData.IsQuestCompleted = function() return false end
ZC.QuestData.IsItemDropStarter = function() return false end
ZC.QuestData.IsQuestEligibleForPlayer = function() return true end
ZC.QuestData.IsAccountEntitlementQuest = function() return false end
C_QuestLog = {
    IsOnQuest = function(qid) return qid == 92484 end,
    IsQuestFlaggedCompleted = function() return false end,
}

-- Trainer gossip opens with the turn-in ready. The child panel can stay shown.
gossipShown = true
GossipFrame.shown = true
eq(ZC:QuestDialogOpen(), true, "trainer gossip counts as an open dialog while it is on screen")
ZC.QuestData:VerifyNpcQuestOffers("gossip")
ZC.GuardFlag:CaptureSoon(2521)

-- Player selects the ready quest. ZoneClearer must not select it for them.
questShown = true
QuestFrame.shown = true
gossipShown = false
GossipFrame.shown = false
eq(ZC:QuestDialogOpen(), true, "the quest turn-in window counts while it is on screen")

-- Completing the quest is the player's click. ZoneClearer only notices the close.
questShown = false
QuestFrame.shown = false
eq(ZC:QuestDialogOpen(), false, "after the turn-in window closes, the dialog guard is clear")
eq(GossipFrame.GreetingPanel:IsShown(), true, "the gossip child can still report itself shown after the parent hides")

eq(#altering, 0, "trainer gossip and turn-in make no close, select, or secure-frame call")
for i = 1, #altering do
    io.stderr:write("altering call: " .. altering[i] .. "\n")
end

local core = assert(io.open("ZoneClearer/Core.lua", "r")):read("*a")
eq(core:find("SelectGossip", 1, true), nil, "Core does not select a gossip option")
eq(core:find("CloseGossip", 1, true), nil, "Core does not close gossip")
eq(core:find("CloseQuest", 1, true), nil, "Core does not close the quest window")
eq(core:find("QuestFrameCompleteButton", 1, true), nil, "Core does not touch the quest complete button")
eq(core:find("QuestFrameCompleteQuestButton", 1, true), nil, "Core does not touch the complete-quest button")

print(string.format("trainer_turnin_1210_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
