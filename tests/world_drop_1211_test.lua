-- World-drop recipes stay on the checklist and never become route stops.
-- Run from the repo root: lua5.1 tests/world_drop_1211_test.lua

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
    knownRecipes = {},
    ignoredStops = {},
    collectedSecrets = {},
    includeRecipes = true,
    recipesVendor = true,
    recipesDrops = true,
    recipesQuests = true,
    recipesMyProfOnly = false,
}
function UnitFactionGroup() return "Horde" end
function UnitLevel() return 20 end
function UnitRace() return "Orc", "Orc", 2 end
function UnitClass() return "Warrior", "WARRIOR" end
C_Spell = { IsSpellKnown = function() return false end }
C_Item = { GetItemCount = function() return 0 end }
C_QuestLog = {
    IsQuestFlaggedCompleted = function() return false end,
    GetNumQuestLogEntries = function() return 0 end,
    GetInfo = function() return nil end,
}
C_Map = {
    GetBestMapForUnit = function() return 1413 end,
    GetPlayerMapPosition = function() return { GetXY = function() return 0.52, 0.30 end } end,
    GetMapWorldSize = function() return 10133, 6756 end,
}
QuestDB = { Get = function() return nil end, GetAllIds = function() return {} end }
NpcDB = { Get = function() return nil end }
ObjectDB = { Get = function() return nil end }
ItemDB = { Get = function() return nil end }

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/RecipesData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
ZC.QuestData:Init()

local deviate = ZC.RecipesData.BY_ID.d_deviate_delight
ok(deviate and deviate.worldDrop, "Savory Deviate Delight is marked as a world drop")
ok(deviate.notes:find("Keep an eye out while questing", 1, true), "the world-drop note tells the player to watch while questing")
eq(deviate.notes:find("Deviate", 1, true), nil, "the world-drop note does not name Deviate mobs")
eq(deviate.notes:find("Wailing Caverns", 1, true), nil, "the world-drop note does not name Wailing Caverns")

local scan = ZC.QuestData:ScanZone(1413, {
    includeSecrets = false, includeFlights = false, includeRecipes = true,
    recipesMyProfOnly = false, includeDungeons = false,
})
local listed, routed = false, false
for i = 1, #(scan.recipesList or {}) do
    if scan.recipesList[i].entry and scan.recipesList[i].entry.id == "d_deviate_delight" then listed = true end
end
for i = 1, #(scan.stops or {}) do
    local stop = scan.stops[i]
    if stop.worldDrop or (stop.recipeEntry and stop.recipeEntry.worldDrop) then routed = true end
    if stop.recipeEntry and stop.recipeEntry.id == "d_deviate_delight" then routed = true end
end
ok(listed, "the Barrens checklist still lists Savory Deviate Delight")
eq(routed, false, "a world-drop recipe is not a Barrens route stop")

local route = ZC.Router:Solve(1413, scan.stops, 52, 30, {}, nil, scan.slotInfo)
local routeHasWorldDrop = false
for i = 1, #route do
    if route[i].worldDrop or (route[i].recipeEntry and route[i].recipeEntry.worldDrop) then
        routeHasWorldDrop = true
    end
end
eq(routeHasWorldDrop, false, "the solved route does not include a world drop")

-- A hand-built world-drop stop is ignored even if someone gives it coordinates.
local forced = ZC.Router:Solve(1413, {
    { id = "recipe_d_deviate_delight", kind = "RECIPE", worldDrop = true, x = 46, y = 36, mapID = 1413 },
    { id = "vendor", kind = "RECIPE", x = 51.4, y = 30.2, mapID = 1413 },
}, 52, 30, {}, nil, { current = 0, max = 40 })
eq(#forced, 1, "the router drops a world-drop stop and keeps a real recipe stop")
eq(forced[1] and forced[1].id, "vendor", "the remaining stop is the vendor recipe")

local core = assert(io.open("ZoneClearer/Core.lua", "r")):read("*a")
ok(core:find("worldDrop", 1, true), "pinning refuses a world drop")
local router = assert(io.open("ZoneClearer/Router.lua", "r")):read("*a")
ok(router:find("s.worldDrop", 1, true), "the router skips world-drop stops")

local westfall = ZC.QuestData:ScanZone(1436, {
    includeSecrets = false, includeFlights = false, includeRecipes = true,
    recipesMyProfOnly = false, includeDungeons = false,
})
local westfallRouted = false
for i = 1, #(westfall.stops or {}) do
    if westfall.stops[i].recipeEntry and westfall.stops[i].recipeEntry.worldDrop then westfallRouted = true end
end
eq(westfallRouted, false, "Westfall world-drop recipes are not routed")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.20.11", 1, true), "CHANGELOG has a 1.20.11 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("world_drop_1211_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
