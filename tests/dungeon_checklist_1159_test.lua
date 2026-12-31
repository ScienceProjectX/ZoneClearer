-- Dungeon checklist: enter, leave, reload inside, battleground, empty data, hand-set zone.
-- Run from the repo root: lua5.1 tests/dungeon_checklist_1159_test.lua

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

function GetTime() return 1 end
function UnitFactionGroup() return "Alliance" end
function UnitLevel() return 55 end
function UnitRace() return "Human", "Human" end
function UnitClass() return "Warrior", "WARRIOR" end

local completed = {}
function IsQuestFlaggedCompleted(id) return completed[id] == true end
C_QuestLog = {
    IsQuestFlaggedCompleted = function(id) return completed[id] == true end,
    GetQuestObjectives = function() return {} end,
    GetInfo = function() return nil end,
}
function GetNumQuestLogEntries() return 1 end
function GetQuestLogTitle() return "The Test", 18, nil, false, false, false, false, 9001 end
function GetQuestLogIndexByID(id) if id == 9001 then return 1 end end

local quests = {
    [9001] = { name = "Already Inside", zoneOrSort = 718, questLevel = 18, requiredLevel = 10, requiredRaces = 0 },
    [9002] = { name = "Can Still Take", zoneOrSort = 718, questLevel = 18, requiredLevel = 10, requiredRaces = 0 },
    [9003] = { name = "Finished Cave", zoneOrSort = 718, questLevel = 16, requiredLevel = 10, requiredRaces = 0 },
    [9004] = { name = "Horde Only", zoneOrSort = 718, questLevel = 18, requiredLevel = 10, requiredRaces = 2 },
    [9005] = { name = "Barrens Errand", zoneOrSort = 17, questLevel = 14, requiredLevel = 10, requiredRaces = 0 },
}
completed[9003] = true
QuestDB = {
    GetAllIds = function() return { 9001, 9002, 9003, 9004, 9005 } end,
    Get = function(id, field) return quests[id] and quests[id][field] end,
}
NpcDB = { Get = function() return nil end }
ObjectDB = { Get = function() return nil end }
ItemDB = { Get = function() return nil end }

local instance = { inside = false, kind = "none", id = 0, name = "" }
function IsInInstance() return instance.inside, instance.kind end
function GetInstanceInfo()
    return instance.name, instance.kind, 1, "Normal", 5, 0, false, instance.id, 5
end

ZoneClearerDB = {
    targetMapID = 1413,
    includeDungeons = false,
    includeGray = true,
    includeSecrets = true,
    includeRecipes = true,
    recipesMyProfOnly = false,
    ignoredStops = {},
    collectedSecrets = {},
    quietCombat = true,
}
local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/RecipesData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
local QD = ZC.QuestData

eq(QD:CurrentDungeon(), nil, "outdoor play is not a dungeon checklist")

instance = { inside = true, kind = "party", id = 43, name = "Wailing Caverns" }
local inside = QD:CurrentDungeon()
ok(inside and inside.id == 43, "Forever instance map 43 is Wailing Caverns")
local scan = QD:ScanDungeon({ includeGray = true, includeSecrets = true, includeRecipes = true, recipesMyProfOnly = false })
ok(scan and scan.instanceChecklist, "entering builds a dungeon checklist")
eq(ZoneClearerDB.includeDungeons, false, "entering does not turn dungeon routing on")
eq(ZoneClearerDB.targetMapID, 1413, "entering does not replace the hand-set zone")

local names = {}
for i = 1, #scan.questsRemaining do names[scan.questsRemaining[i].name] = scan.questsRemaining[i].status end
eq(names["Already Inside"], "ACTIVE", "a quest already in the log is listed")
eq(names["Can Still Take"], "AVAILABLE", "a quest you can still pick up is listed")
eq(names["Horde Only"], nil, "a quest for the other faction stays hidden")
eq(names["Barrens Errand"], nil, "an outdoor quest is not mixed into the dungeon list")
eq(scan.questsCompleted[1] and scan.questsCompleted[1].name, "Finished Cave", "a finished dungeon quest is listed as done")
ok(scan.stops[1] and scan.stops[1].sublabel == "In your log", "log quests are grouped first")
ok(scan.stops[1] and scan.stops[1].distYards == nil, "dungeon rows carry no distance")

ZoneClearerDB.ignoredStops["dungeon_q9002"] = true
local skipped = QD:ScanDungeon({ includeGray = true, recipesMyProfOnly = false })
local still = false
for i = 1, #skipped.stops do
    if skipped.stops[i].questID == 9002 then still = true end
end
eq(still, false, "Skip hides a dungeon quest")
ZoneClearerDB.ignoredStops = {}
local restored = QD:ScanDungeon({ includeGray = true, recipesMyProfOnly = false })
local back = false
for i = 1, #restored.stops do
    if restored.stops[i].questID == 9002 then back = true end
end
eq(back, true, "Restore Skipped brings the dungeon quest back")

-- Reload inside is the same live instance read, with the saved zone still set.
local reloaded = QD:ScanDungeon({ includeGray = true, recipesMyProfOnly = false })
ok(reloaded and reloaded.zoneName == "Wailing Caverns", "reload inside still shows the dungeon checklist")
eq(ZoneClearerDB.targetMapID, 1413, "reload inside keeps the hand-set zone")

instance = { inside = true, kind = "pvp", id = 489, name = "Warsong Gulch" }
eq(QD:CurrentDungeon(), nil, "a battleground does not open the dungeon checklist")
eq(QD:ScanDungeon({}), nil, "a battleground leaves the zone list alone")

instance = { inside = true, kind = "party", id = 3109, name = "Manor Mistmantle" }
local empty = QD:ScanDungeon({ includeGray = true, includeSecrets = true, includeRecipes = true, recipesMyProfOnly = false })
ok(empty and empty.emptyNote == "No quest, book, or recipe data for this dungeon.", "a dungeon with no matching data says so")

instance = { inside = false, kind = "none", id = 0, name = "The Barrens" }
eq(QD:CurrentDungeon(), nil, "leaving ends the dungeon checklist")
eq(ZoneClearerDB.targetMapID, 1413, "leaving restores the hand-set zone")

local book = QD:ScanDungeon({ includeSecrets = true })
eq(book, nil, "books are not scanned after leaving")

instance = { inside = true, kind = "raid", id = 230, name = "Blackrock Depths" }
local brd = QD:ScanDungeon({ includeSecrets = true, includeRecipes = true, recipesMyProfOnly = false, recipesVendor = true, recipesDrops = true, recipesQuests = true })
local sawBook, sawRecipe = false, false
for i = 1, #(brd.secretsList or {}) do
    if brd.secretsList[i].entry and brd.secretsList[i].entry.id == "book_36" then sawBook = true end
end
for i = 1, #(brd.recipesList or {}) do
    if brd.recipesList[i].entry and brd.recipesList[i].entry.id == "v_elefire_lokhtos" then sawRecipe = true end
end
eq(sawBook, true, "Blackrock Depths lists its library book")
eq(sawRecipe, true, "Blackrock Depths lists a recipe whose notes name the dungeon")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.19", 1, true), "TOC version is 1.15.19")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.12", 1, true), "CHANGELOG has a 1.15.12 section")
ok(changelog:find("## v1.15.9", 1, true), "CHANGELOG keeps the 1.15.9 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("dungeon_checklist_1159_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
