-- Pet and trainer stops join ScanZone, with trainer routing off by default.
-- Run from the repo root: lua5.1 tests/pets_trainers_routing_test.lua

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

ZoneClearerDB = {
    knownPets = {}, knownTrainers = {}, knownRecipes = {}, ignoredStops = {}, collectedSecrets = {},
}
function UnitFactionGroup() return "Alliance" end
function UnitLevel() return 40 end
function UnitRace() return "Human", "Human", 1 end
function UnitClass() return "Warrior", "WARRIOR" end
C_Spell = { IsSpellKnown = function() return false end }
C_Item = { GetItemCount = function() return 0 end }
C_QuestLog = {
    IsQuestFlaggedCompleted = function() return false end,
    GetNumQuestLogEntries = function() return 0 end,
    GetInfo = function() return nil end,
}
C_Map = {
    GetBestMapForUnit = function() return 1429 end,
    GetPlayerMapPosition = function()
        return { GetXY = function() return 0.44, 0.53 end }
    end,
}
C_SkillInfo = {
    GetNumSkillLines = function() return 2 end,
    GetSkillLineInfo = function(i)
        if i == 1 then return { name = "Professions", isHeader = true, isCollapsed = false } end
        if i == 2 then return { name = "Alchemy", isHeader = false, rank = 140, skillID = 171 } end
    end,
}
QuestDB = { Get = function() return nil end, GetAllIds = function() return {} end }
NpcDB = { Get = function() return nil end, QueryNPCSingle = function() return nil end }
ObjectDB = { Get = function() return nil end, QueryObjectSingle = function() return nil end }
ItemDB = { Get = function() return nil end, QueryItemSingle = function() return nil end }

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/RecipesData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/PetsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/TrainersData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)

local QD = ZC.QuestData
QD:Init()

local scan = QD:ScanZone(1429, {
    includeSecrets = false,
    includeFlights = false,
    includeRecipes = false,
    includePets = true,
    includeTrainers = false,
    petsVendor = true,
    petsDrops = true,
    petsQuests = true,
    trainersMyProfOnly = false,
    includeDungeons = false,
})
ok(#(scan.petsList or {}) > 0, "Elwynn scan lists zone-unique companions")
local petStops, bombay = 0, nil
for i = 1, #scan.stops do
    if scan.stops[i].kind == "PET" then
        petStops = petStops + 1
        if scan.stops[i].petEntry and scan.stops[i].petEntry.id == "v_bombay" then bombay = scan.stops[i] end
    end
    eq(scan.stops[i].kind == "TRAINER", false, "trainer routing stays off by default")
end
ok(petStops > 0, "unowned Elwynn companions become route stops")
ok(bombay ~= nil, "Bombay cat is routed in Elwynn Forest")
ok((scan.stats.petsTotal or 0) > 0, "pet progress total is populated")

local route = ZC.Router:Solve(1429, scan.stops, 44, 53, {}, nil, scan.slotInfo)
ok(#route > 0, "router accepts pet stops")

local trainScan = QD:ScanZone(1429, {
    includeSecrets = false,
    includeFlights = false,
    includeRecipes = false,
    includePets = false,
    includeTrainers = true,
    trainersMyProfOnly = false,
    includeDungeons = false,
})
ok(#(trainScan.trainersList or {}) > 0, "Elwynn scan lists profession trainers")
local trainerStops = 0
for i = 1, #trainScan.stops do
    if trainScan.stops[i].kind == "TRAINER" then trainerStops = trainerStops + 1 end
end
ok(trainerStops > 0, "enabled trainer routing adds trainer stops")

print(string.format("pets_trainers_routing_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
