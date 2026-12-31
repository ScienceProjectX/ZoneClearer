-- Dungeon checklist index: no full quest walk on the second refresh, and no empty cache before QuestieDB is ready.
-- Run from the repo root: lua5.1 tests/dungeon_index_11511_test.lua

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
C_QuestLog = { IsQuestFlaggedCompleted = function(id) return completed[id] == true end }
local logIDs = {}
function GetNumQuestLogEntries() return #logIDs end
function GetQuestLogTitle(i)
    local id = logIDs[i]
    if not id then return nil end
    return "Quest " .. id, 18, nil, false, false, false, false, id
end

local walks = 0
local quests = {
    [9001] = { name = "Cave Sort", zoneOrSort = 718, questLevel = 18, requiredLevel = 10, objectives = {} },
    [9002] = { name = "Outdoor Sort Inside", zoneOrSort = 17, questLevel = 18, requiredLevel = 10, objectives = { { { 55 } } } },
    [9003] = { name = "Barrens Only", zoneOrSort = 17, questLevel = 14, requiredLevel = 10, objectives = { { { 66 } } } },
}
QuestDB = {
    GetAllIds = function()
        walks = walks + 1
        return { 9001, 9002, 9003 }
    end,
    Get = function(id, field) return quests[id] and quests[id][field] end,
}
NpcDB = {
    Get = function(id, field)
        if field ~= "spawns" then return nil end
        if id == 55 then return { [718] = { { 40, 40 } } } end
        if id == 66 then return { [17] = { { 40, 40 } } } end
        return nil
    end,
}
ObjectDB = { Get = function() return nil end }
ItemDB = { Get = function() return nil end }

function IsInInstance() return true, "party" end
function GetInstanceInfo() return "Wailing Caverns", "party", 1, "Normal", 5, 0, false, 43, 5 end

ZoneClearerDB = { ignoredStops = {}, collectedSecrets = {}, includeGray = true }
local ZC = {}
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
local QD = ZC.QuestData

local savedNpc = NpcDB
NpcDB = nil
local early = QD:ScanDungeon({ includeGray = true })
eq(QD:DungeonIndex(43), nil, "a scan before QuestieDB is ready does not store an empty index")
ok(early and early.dbReady == false, "an early scan reports that QuestieDB is not ready")
NpcDB = savedNpc

walks = 0
local first = QD:ScanDungeon({ includeGray = true })
eq(walks, 1, "the first ready scan builds the dungeon quest list once")
local names = {}
for i = 1, #first.questsRemaining do names[first.questsRemaining[i].name] = true end
eq(names["Cave Sort"], true, "a quest sorted under the dungeon is listed")
eq(names["Outdoor Sort Inside"], true, "a quest sorted outdoors is listed when its objective spawns inside")
eq(names["Barrens Only"], nil, "a quest with no dungeon sort and no dungeon spawn stays out")

walks = 0
local second = QD:ScanDungeon({ includeGray = true })
eq(walks, 0, "a second refresh does not walk the full quest list")
eq(#second.questsRemaining, #first.questsRemaining, "the second refresh still lists the same quests")

logIDs = { 9001 }
local accepted = QD:ScanDungeon({ includeGray = true })
local status
for i = 1, #accepted.questsRemaining do
    if accepted.questsRemaining[i].questID == 9001 then status = accepted.questsRemaining[i].status end
end
eq(status, "ACTIVE", "accepting a dungeon quest moves it into the log group")

completed[9001] = true
logIDs = {}
local finished = QD:ScanDungeon({ includeGray = true })
local done = false
for i = 1, #finished.questsCompleted do
    if finished.questsCompleted[i].questID == 9001 then done = true end
end
eq(done, true, "completing a dungeon quest moves it to the done list")
eq(walks, 0, "progress updates still reuse the cached quest list")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.19", 1, true), "TOC version is 1.15.19")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.12", 1, true), "CHANGELOG has a 1.15.12 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("dungeon_index_11511_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
