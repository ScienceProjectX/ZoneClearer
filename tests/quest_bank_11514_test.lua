-- Banked quest items, carry items, and quest starters.
-- Run from the repo root: lua5.1 tests/quest_bank_11514_test.lua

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

local bagCounts, bankCounts, completed = {}, {}, {}
local playerLevel = 20
function UnitName() return "Shaun" end
function UnitRace() return "Orc", "Orc", 2 end
function UnitClass() return "Warrior", "WARRIOR" end
function UnitFactionGroup() return "Horde" end
function UnitLevel() return playerLevel end
function GetTime() return 10 end

C_Item = {
    GetItemCount = function(id, includeBank)
        local n = bagCounts[id] or 0
        if includeBank then n = n + (bankCounts[id] or 0) end
        return n
    end,
}
C_QuestLog = {
    IsQuestFlaggedCompleted = function(id) return completed[id] == true end,
}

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
    [102] = {
        name = "A Bound Keepsake",
        questLevel = 14, requiredLevel = 10, zoneOrSort = 17,
        startedBy = { { 1 }, {}, {} }, finishedBy = { { 1 }, {} },
        sourceItemId = 5001,
        specialFlags = 0, questFlags = 0,
    },
    [103] = {
        name = "Carry the Totem",
        questLevel = 14, requiredLevel = 10, zoneOrSort = 17,
        startedBy = { { 1 }, {}, {} }, finishedBy = { { 1 }, {} },
        requiredSourceItems = { 5002 },
        specialFlags = 0, questFlags = 0,
    },
    [200] = {
        name = "The Worn Letter",
        questLevel = 15, requiredLevel = 10, zoneOrSort = 17,
        startedBy = { {}, {}, { 6001 } }, finishedBy = { { 1 }, {} },
        requiredRaces = 0, requiredClasses = 0,
        specialFlags = 0, questFlags = 0,
    },
    [201] = {
        name = "Too Soon",
        questLevel = 40, requiredLevel = 35, zoneOrSort = 17,
        startedBy = { {}, {}, { 6002 } }, finishedBy = { { 1 }, {} },
        specialFlags = 0, questFlags = 0,
    },
    [202] = {
        name = "Alliance Only Letter",
        questLevel = 15, requiredLevel = 10, zoneOrSort = 17,
        startedBy = { {}, {}, { 6003 } }, finishedBy = { { 1 }, {} },
        requiredRaces = 77,
        specialFlags = 0, questFlags = 0,
    },
    [203] = {
        name = "Already Done",
        questLevel = 15, requiredLevel = 10, zoneOrSort = 17,
        startedBy = { {}, {}, { 6004 } }, finishedBy = { { 1 }, {} },
        specialFlags = 0, questFlags = 0,
    },
    [204] = {
        name = "Already Held",
        questLevel = 15, requiredLevel = 10, zoneOrSort = 17,
        startedBy = { {}, {}, { 6005 } }, finishedBy = { { 1 }, {} },
        specialFlags = 0, questFlags = 0,
    },
    [300] = {
        name = "Far Away Cloth",
        questLevel = 20, requiredLevel = 10, zoneOrSort = 40,
        startedBy = { { 2 }, {}, {} }, finishedBy = { { 2 }, {} },
        objectives = { nil, nil, { { 2590, "Wool Cloth" } } },
        specialFlags = 0, questFlags = 0,
    },
}
local items = {
    [2589] = { name = "Linen Cloth" },
    [2590] = { name = "Wool Cloth" },
    [5001] = { name = "Bound Keepsake" },
    [5002] = { name = "Carry Totem" },
    [6001] = { name = "Worn Letter", startQuest = 200 },
    [6002] = { name = "Sealed Orders", startQuest = 201 },
    [6003] = { name = "Alliance Letter", startQuest = 202 },
    [6004] = { name = "Old Letter", startQuest = 203 },
    [6005] = { name = "Held Letter", startQuest = 204 },
}
local npcs = {
    [1] = { name = "Barrens Giver", spawns = { [17] = { { 51.0, 30.0 } } } },
    [2] = { name = "Westfall Giver", spawns = { [40] = { { 50.0, 50.0 } } } },
}

QuestDB = {
    GetAllIds = function()
        local ids = {}
        for id in pairs(quests) do ids[#ids + 1] = id end
        return ids
    end,
    Get = function(id, field) return quests[id] and quests[id][field] end,
}
NpcDB = {
    Get = function(id, field) return npcs[id] and npcs[id][field] end,
}
ObjectDB = { Get = function() return nil end }
ItemDB = {
    Get = function(id, field) return items[id] and items[id][field] end,
}

local ZC = {}
assert(loadfile("ZoneClearer/RecipesData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/PetsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
local QD = ZC.QuestData
local RD = ZC.RecipesData
QD.Init = function() end
QD.initialized = true
QD:Init()
-- Restore zone maps after the stubbed Init.
for i = 1, #QD.FOREVER_ZONES do
    local z = QD.FOREVER_ZONES[i]
    QD.areaToMap[z.areaID] = z.mapID
    QD.mapToAreas[z.mapID] = QD.mapToAreas[z.mapID] or {}
    QD.mapToAreas[z.mapID][z.areaID] = true
    QD.zoneNames[z.mapID] = z.name
end

local function SetBank(id, n)
    bankCounts[id] = n
    if n and n > 0 then
        ZoneClearerDB.bankItems[id] = n
        ZoneClearerDB.bankItems[tostring(id)] = n
    else
        ZoneClearerDB.bankItems[id] = nil
        ZoneClearerDB.bankItems[tostring(id)] = nil
    end
end

local candidateBarrens = { [100] = true, [101] = true, [102] = true, [103] = true, [200] = true, [201] = true }
local ctx = QD:GetPlayerContext()
local opts = { includeGray = true, includeGroup = true, includeDungeons = true }

-- Bank fully covers a need.
SetBank(2589, 12)
local log = {
    [100] = { title = "Linen for the Crossroads", isComplete = false, objectives = {
        { text = "Linen Cloth: 0/10", finished = false, numFulfilled = 0, numRequired = 10 },
    } },
}
local needed = QD:CollectQuestBankItems(log, 1413, candidateBarrens, ctx, opts)
eq(#needed, 1, "a fully covered bank need is listed")
eq(needed[1].finishes, true, "twelve banked linen finishes a need of ten")
ok(needed[1].line:find("12 in bank, need 10", 1, true), "collect line shows bank count and remaining need")
ok(needed[1].line:find("Linen for the Crossroads", 1, true), "collect line names the quest")

-- Bank partly covers it.
SetBank(2589, 4)
needed = QD:CollectQuestBankItems(log, 1413, candidateBarrens, ctx, opts)
eq(#needed, 1, "a partial bank stack still helps")
eq(needed[1].finishes, false, "four linen does not finish a need of ten")

-- Enough already in bags.
bagCounts[2589] = 10
needed = QD:CollectQuestBankItems(log, 1413, candidateBarrens, ctx, opts)
eq(#needed, 0, "bags that already cover the need do not send the player to the bank")
bagCounts[2589] = 0

-- Quest finished or abandoned.
needed = QD:CollectQuestBankItems({}, 1413, candidateBarrens, ctx, opts)
eq(#needed, 0, "an abandoned quest is not listed")
log[100].isComplete = true
needed = QD:CollectQuestBankItems(log, 1413, candidateBarrens, ctx, opts)
eq(#needed, 0, "a finished objective quest is not listed")
log[100].isComplete = false

-- Quest accepted after the last bank visit: the whole-bank cache still has the item.
SetBank(2589, 12)
needed = QD:CollectQuestBankItems(log, 1413, candidateBarrens, ctx, opts)
eq(#needed, 1, "a quest accepted after the bank visit still finds the cached item")

-- Item removed from the bank.
SetBank(2589, 0)
needed = QD:CollectQuestBankItems(log, 1413, candidateBarrens, ctx, opts)
eq(#needed, 0, "an item removed from the bank drops off the list")

-- Two quests needing the same item.
SetBank(2589, 12)
log[101] = { title = "More Linen", isComplete = false, objectives = {
    { text = "Linen Cloth: 0/8", finished = false, numFulfilled = 0, numRequired = 8 },
} }
needed = QD:CollectQuestBankItems(log, 1413, candidateBarrens, ctx, opts)
eq(#needed, 2, "two quests needing the same item both appear")

-- Soulbound / carry items.
SetBank(5001, 1)
SetBank(5002, 1)
log[102] = { title = "A Bound Keepsake", isComplete = false, objectives = {} }
log[103] = { title = "Carry the Totem", isComplete = false, objectives = {} }
needed = QD:CollectQuestBankItems(log, 1413, candidateBarrens, ctx, opts)
local sawBound, sawCarry = false, false
for i = 1, #needed do
    if needed[i].itemID == 5001 then
        sawBound = true
        ok(needed[i].line:find("needed for A Bound Keepsake", 1, true), "source item uses the needed-for line")
    end
    if needed[i].itemID == 5002 then
        sawCarry = true
        ok(needed[i].line:find("needed for Carry the Totem", 1, true), "required carry item uses the needed-for line")
    end
end
ok(sawBound, "a soulbound source item in the bank is listed")
ok(sawCarry, "a carried-item quest with its item banked is listed")

-- Quest starters.
SetBank(6001, 1)
SetBank(6002, 1)
SetBank(6003, 1)
SetBank(6004, 1)
SetBank(6005, 1)
completed[203] = true
local starterLog = { [204] = { title = "Already Held", isComplete = false, objectives = {} } }
local _, starters = QD:CollectQuestBankItems(starterLog, 1413, candidateBarrens, ctx, opts)
local byItem = {}
for i = 1, #starters do byItem[starters[i].itemID] = starters[i] end
ok(byItem[6001] and byItem[6001].usableNow, "an eligible quest starter is listed as usable now")
ok(byItem[6001].line:find("starts The Worn Letter", 1, true), "starter line names the quest")
ok(byItem[6002] and byItem[6002].lowLevel, "a starter that needs a higher level is listed")
ok(byItem[6002].line:find("Requires level 35", 1, true), "low-level starter shows the required level")
eq(byItem[6002].usableNow, false, "a low-level starter is not usable now")
eq(byItem[6003], nil, "a wrong-faction starter stays hidden")
eq(byItem[6004], nil, "a completed starter quest stays hidden")
eq(byItem[6005], nil, "a starter already in the log stays hidden")

-- Zone with no bank still gets a quest note, and a far quest does not create local work.
SetBank(2590, 5)
local farLog = {
    [300] = { title = "Far Away Cloth", isComplete = false, objectives = {
        { text = "Wool Cloth: 0/5", finished = false, numFulfilled = 0, numRequired = 5 },
    } },
}
needed = QD:CollectQuestBankItems(farLog, 1411, {}, ctx, opts)
eq(#needed, 1, "a far quest item is still known")
eq(needed[1].localZone, false, "a quest that belongs elsewhere is not local to Durotar")
eq(QD.BANK_SPOTS[1411], nil, "Durotar has no bank spot")
ok(QD.BANK_SPOTS[1413] ~= nil, "the Barrens still have the Ratchet bank")

-- Whole-bank scan keeps a quest item that is not a recipe or pet.
BANK_CONTAINER = -1
NUM_BAG_SLOTS = 4
NUM_BANKBAGSLOTS = 6
local bankSlots = { [1] = { id = 2589, count = 12 } }
function GetContainerNumSlots(bag)
    if bag == -1 then return 4 end
    return 0
end
function GetContainerItemID(_, slot)
    local row = bankSlots[slot]
    return row and row.id or nil
end
function GetContainerItemInfo(_, slot)
    local row = bankSlots[slot]
    if not row then return nil end
    return "tex", row.count or 1
end
RD:SetBankOpen(true)
ok(RD:ScanBank(), "bank scan stores every item from the visit")
eq(RD:BankCount(2589), 12, "a quest item accepted later is already in the saved bank list")
bankSlots = {}
RD:ScanBank()
eq(ZoneClearerDB.bankItems[2589], nil, "the next visit replaces the list and drops removed items")
RD:SetBankOpen(false)

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.18", 1, true), "TOC version is 1.15.18")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("start a quest", 1, true), "CHANGELOG mentions quest starters")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("quest_bank_11514_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
