-- Collect-objective bank counts use log remaining, not bags twice.
-- Run from the repo root: lua5.1 tests/quest_bank_11515_test.lua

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

ZoneClearerDB = { knownRecipes = {}, knownPets = {}, bankItems = {}, ignoredStops = {}, suppressedQuests = {}, suppressedLog = {} }

local bagCounts, bankCounts = {}, {}
function UnitName() return "Shaun" end
function UnitRace() return "Orc", "Orc", 2 end
function UnitClass() return "Warrior", "WARRIOR" end
function UnitFactionGroup() return "Horde" end
function UnitLevel() return 20 end
function GetTime() return 10 end

C_Item = {
    GetItemCount = function(id, includeBank)
        local n = bagCounts[id] or 0
        if includeBank then n = n + (bankCounts[id] or 0) end
        return n
    end,
}
C_QuestLog = { IsQuestFlaggedCompleted = function() return false end }

local quests = {
    [100] = {
        name = "Linen for the Crossroads",
        questLevel = 12, requiredLevel = 10, zoneOrSort = 17,
        startedBy = { { 1 }, {}, {} }, finishedBy = { { 1 }, {} },
        objectives = { nil, nil, { { 2589, "Linen Cloth" } } },
        specialFlags = 0, questFlags = 0,
    },
    [101] = {
        name = "More Linen",
        questLevel = 12, requiredLevel = 10, zoneOrSort = 17,
        startedBy = { { 1 }, {}, {} }, finishedBy = { { 1 }, {} },
        objectives = { nil, nil, { { 2589, "Linen Cloth" } } },
        specialFlags = 0, questFlags = 0,
    },
    [200] = {
        name = "The Worn Letter",
        questLevel = 15, requiredLevel = 10, zoneOrSort = 17,
        startedBy = { {}, {}, { 6001 } }, finishedBy = { { 1 }, {} },
        specialFlags = 0, questFlags = 0,
    },
}
local items = {
    [2589] = { name = "Linen Cloth" },
    [6001] = { name = "Worn Letter" }, -- Forever item rows leave startQuest empty.
}
QuestDB = {
    GetAllIds = function()
        local ids = {}
        for id in pairs(quests) do ids[#ids + 1] = id end
        return ids
    end,
    Get = function(id, field) return quests[id] and quests[id][field] end,
}
NpcDB = { Get = function() return { name = "Barrens Giver", spawns = { [17] = { { 51.0, 30.0 } } } } end }
ObjectDB = { Get = function() return nil end }
ItemDB = { Get = function(id, field) return items[id] and items[id][field] end }

local ZC = {}
assert(loadfile("ZoneClearer/RecipesData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/PetsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
local QD = ZC.QuestData
QD.Init = function() end
for i = 1, #QD.FOREVER_ZONES do
    local z = QD.FOREVER_ZONES[i]
    QD.areaToMap[z.areaID] = z.mapID
    QD.mapToAreas[z.mapID] = QD.mapToAreas[z.mapID] or {}
    QD.mapToAreas[z.mapID][z.areaID] = true
    QD.zoneNames[z.mapID] = z.name
end

local function SetBank(id, n)
    bankCounts[id] = n
    ZoneClearerDB.bankItems = {}
    if n and n > 0 then
        ZoneClearerDB.bankItems[id] = n
        ZoneClearerDB.bankItems[tostring(id)] = n
    end
end

local candidateBarrens = { [100] = true, [101] = true, [200] = true }
local ctx = QD:GetPlayerContext()
local opts = { includeGray = true, includeGroup = true, includeDungeons = true }

local function CollectLog(fulfilled, required, finished, bags, bank)
    bagCounts[2589] = bags
    SetBank(2589, bank)
    local log = {
        [100] = { title = "Linen for the Crossroads", isComplete = false, objectives = {
            { text = string.format("Linen Cloth: %d/%d", fulfilled, required), finished = finished, numFulfilled = fulfilled, numRequired = required },
        } },
    }
    return QD:CollectQuestBankItems(log, 1413, candidateBarrens, ctx, opts)
end

local needed = CollectLog(6, 10, false, 6, 4)
eq(#needed, 1, "6/10 with 4 in the bank is listed")
eq(needed[1].needQty, 4, "6/10 still needs 4")
eq(needed[1].finishes, true, "4 in the bank finishes a remaining need of 4")
ok(needed[1].line:find("4 in bank, need 4", 1, true), "tooltip uses the log remaining amount")

needed = CollectLog(6, 10, false, 6, 2)
eq(#needed, 1, "6/10 with 2 in the bank is listed")
eq(needed[1].needQty, 4, "partial bank still reports the remaining need")
eq(needed[1].finishes, false, "2 in the bank does not finish a remaining need of 4")

needed = CollectLog(9, 10, false, 9, 1)
eq(#needed, 1, "9/10 with 1 in the bank is listed")
eq(needed[1].needQty, 1, "9/10 still needs 1")
eq(needed[1].finishes, true, "1 in the bank finishes a remaining need of 1")

needed = CollectLog(10, 10, false, 10, 1)
eq(#needed, 0, "10/10 is done even when the finished flag has not caught up")

needed = CollectLog(0, 10, false, 0, 12)
eq(#needed, 1, "0/10 with 12 in the bank is listed")
eq(needed[1].needQty, 10, "0/10 still needs 10")
eq(needed[1].finishes, true, "12 in the bank finishes a need of 10")

bagCounts[2589] = 10
SetBank(2589, 4)
local missingLog = {
    [100] = { title = "Linen for the Crossroads", isComplete = false, objectives = {
        { text = "Linen Cloth", finished = false },
    } },
}
needed = QD:CollectQuestBankItems(missingLog, 1413, candidateBarrens, ctx, opts)
eq(#needed, 0, "missing log progress with enough in bags is not listed")

-- Two quests sharing one stack.
bagCounts[2589] = 0
SetBank(2589, 12)
local shared = {
    [100] = { title = "Linen for the Crossroads", isComplete = false, objectives = {
        { text = "Linen Cloth: 0/10", finished = false, numFulfilled = 0, numRequired = 10 },
    } },
    [101] = { title = "More Linen", isComplete = false, objectives = {
        { text = "Linen Cloth: 0/8", finished = false, numFulfilled = 0, numRequired = 8 },
    } },
}
needed = QD:CollectQuestBankItems(shared, 1413, candidateBarrens, ctx, opts)
eq(#needed, 2, "both quests still appear when the bank can help")
eq(needed[1].questID, 100, "the lower quest id is filled first")
eq(needed[1].finishes, true, "the first quest can finish from the shared stack")
eq(needed[2].finishes, false, "the second quest is not promised the same bank stack")
eq(needed[2].needQty, 8, "the second quest still shows its own remaining need")

eq(QD:QuestStartedByItem(6001), 200, "a starter is found from the quest starter list when the item field is empty")
SetBank(6001, 1)
local _, starters = QD:CollectQuestBankItems({}, 1413, candidateBarrens, ctx, opts)
eq(#starters, 1, "a banked starter with no item startQuest is still listed")
ok(starters[1].line:find("starts The Worn Letter", 1, true), "starter line names the quest from startedBy")

local questSrc = assert(io.open("ZoneClearer/QuestData.lua", "r")):read("*a")
eq(questSrc:find("Questie also lists the item on the quest starter table", 1, true), nil, "the empty starter comment block is gone")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.19", 1, true), "CHANGELOG has a 1.15.19 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("quest_bank_11515_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
