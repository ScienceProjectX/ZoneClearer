-- Accepted quests under a collapsed header must still become route objectives.
-- Run from the repo root: lua5.1 tests/quest_log_collapse_1182_test.lua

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

ZoneClearerDB = { suppressedQuests = {}, suppressedLog = {} }
function GetTime() return 10 end
function UnitLevel() return 13 end
function UnitRace() return "Tauren", "Tauren", 6 end
function UnitClass() return "Druid", "DRUID" end
function UnitFactionGroup() return "Horde" end

-- Shown rows hide the two Barrens quests while that header is collapsed.
local collapsed = true
local expandedOnce = false
local function rows()
    if collapsed then
        return {
            { title = "Mulgore", isHeader = true, isCollapsed = false, questID = 0 },
            { title = "Mulgore Delivery", isHeader = false, questID = 1001 },
            { title = "The Barrens", isHeader = true, isCollapsed = true, questID = 0 },
        }
    end
    return {
        { title = "Mulgore", isHeader = true, isCollapsed = false, questID = 0 },
        { title = "Mulgore Delivery", isHeader = false, questID = 1001 },
        { title = "The Barrens", isHeader = true, isCollapsed = false, questID = 0 },
        { title = "The Forgotten Pools", isHeader = false, questID = 870 },
        { title = "Plainstrider Menace", isHeader = false, questID = 844 },
    }
end

C_QuestLog = {
    GetNumQuestLogEntries = function()
        local list = rows()
        local quests = 0
        for i = 1, #list do if not list[i].isHeader then quests = quests + 1 end end
        -- The real quest count includes quests under collapsed headers.
        return #list, 3
    end,
    GetInfo = function(i) return rows()[i] end,
    IsComplete = function() return false end,
    IsOnQuest = function(qid) return qid == 870 or qid == 844 or qid == 1001 end,
    GetQuestObjectives = function(qid)
        if qid == 870 then
            return { { text = "Explore the waters of the Forgotten Pools", finished = false, type = "event" } }
        end
        if qid == 844 then
            return { { text = "Plainstrider Beak: 0/7", finished = false, numFulfilled = 0, numRequired = 7, type = "item" } }
        end
        return {}
    end,
}
function ExpandQuestHeader(index)
    expandedOnce = true
    collapsed = false
end
function CollapseQuestHeader(index)
    collapsed = true
end

QuestDB = { Get = function() return nil end, GetAllIds = function() return { 1001, 870, 844 } end }
NpcDB = { Get = function() return nil end }
ObjectDB = { Get = function() return nil end }
ItemDB = { Get = function() return nil end }

local ZC = {}
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
local log = ZC.QuestData:GetActiveQuestLog()
eq(expandedOnce, false, "reading the quest log does not open a collapsed header")
ok(log[870] ~= nil, "The Forgotten Pools is read even when its header was collapsed")
ok(log[844] ~= nil, "Plainstrider Menace is read even when its header was collapsed")
eq(log[844] and log[844].objectives[1] and log[844].objectives[1].finished, false, "the beak objective stays unfinished")
ok(collapsed, "the quest header stays collapsed after the scan")
ok(ZC.QuestData:QuestIsInLog(870), "IsOnQuest still sees a quest the shown rows hid")

print(string.format("quest_log_collapse_1182_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
