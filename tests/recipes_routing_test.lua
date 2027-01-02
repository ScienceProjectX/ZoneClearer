-- Recipe stops join ScanZone routing without duplicating an active quest-reward quest.
-- Run from the repo root: lua5.1 tests/recipes_routing_test.lua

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
    GetPlayerMapPosition = function()
        return { GetXY = function() return 0.52, 0.30 end }
    end,
}

QuestDB = { Get = function() return nil end, GetAllIds = function() return {} end }
NpcDB = { Get = function() return nil end, QueryNPCSingle = function() return nil end }
ObjectDB = { Get = function() return nil end, QueryObjectSingle = function() return nil end }
ItemDB = { Get = function() return nil end, QueryItemSingle = function() return nil end }

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/RecipesData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)

local QD = ZC.QuestData
QD:Init()

local scan = QD:ScanZone(1413, {
    includeSecrets = false,
    includeFlights = false,
    includeRecipes = true,
    recipesVendor = true,
    recipesDrops = true,
    recipesQuests = true,
    recipesMyProfOnly = false,
    includeDungeons = false,
})

ok(#(scan.recipesList or {}) > 0, "Barrens scan lists zone-unique recipes")
local recipeStops, deviateStop, holyStop = 0, nil, nil
for i = 1, #scan.stops do
    local s = scan.stops[i]
    if s.kind == "RECIPE" then
        recipeStops = recipeStops + 1
        if s.recipeEntry and s.recipeEntry.id == "d_deviate_delight" then deviateStop = s end
        if s.recipeEntry and s.recipeEntry.id == "v_holy_hula" then holyStop = s end
        if not (s.recipeEntry and s.recipeEntry.worldDrop) then
            ok(type(s.x) == "number" and type(s.y) == "number", "recipe stop has coordinates")
        end
        ok(s.badge ~= nil, "recipe stop has a badge")
    end
end
ok(recipeStops > 0, "unknown Barrens recipes become route stops")
eq(deviateStop, nil, "Savory Deviate Delight is not routed in The Barrens")
local deviateListed = false
for i = 1, #(scan.recipesList or {}) do
    if scan.recipesList[i].entry and scan.recipesList[i].entry.id == "d_deviate_delight" then
        deviateListed = true
    end
end
ok(deviateListed, "Savory Deviate Delight stays on the Barrens checklist")
ok(holyStop ~= nil, "Horde Holy Protection vendor recipe is routed in The Barrens")
ok((scan.stats.recipesTotal or 0) > 0, "recipe progress total is populated")

local route = ZC.Router:Solve(1413, scan.stops, 52, 30, {}, nil, scan.slotInfo)
ok(#route > 0, "router accepts recipe stops")
local routedRecipe = false
for i = 1, #route do
    if route[i].kind == "RECIPE" then routedRecipe = true end
end
ok(routedRecipe, "solved route includes a recipe stop")

-- Known recipes stay on the checklist but leave the route.
ZC.RecipesData:MarkKnown(ZC.RecipesData.BY_ID.d_deviate_delight, true)
local knownScan = QD:ScanZone(1413, {
    includeSecrets = false, includeFlights = false, includeRecipes = true,
    recipesMyProfOnly = false, includeDungeons = false,
})
local stillRouted = false
for i = 1, #knownScan.stops do
    if knownScan.stops[i].recipeEntry and knownScan.stops[i].recipeEntry.id == "d_deviate_delight" then
        stillRouted = true
    end
end
eq(stillRouted, false, "known recipes are not routed")
ZC.RecipesData:MarkKnown(ZC.RecipesData.BY_ID.d_deviate_delight, false)

-- Source filter: drops off removes the deviate stop.
local noDrops = QD:ScanZone(1413, {
    includeSecrets = false, includeFlights = false, includeRecipes = true,
    recipesVendor = true, recipesDrops = false, recipesQuests = true,
    recipesMyProfOnly = false, includeDungeons = false,
})
local dropRouted = false
for i = 1, #noDrops.stops do
    if noDrops.stops[i].recipeEntry and noDrops.stops[i].recipeEntry.source == "DROP" then
        dropRouted = true
    end
end
eq(dropRouted, false, "Drops toggle removes drop recipe stops")

-- Master toggle off: checklist can still list recipes, route stays clear of them.
local offScan = QD:ScanZone(1413, {
    includeSecrets = false, includeFlights = false, includeRecipes = false,
    recipesMyProfOnly = false, includeDungeons = false,
})
local offRouted = false
for i = 1, #offScan.stops do
    if offScan.stops[i].kind == "RECIPE" then offRouted = true end
end
eq(offRouted, false, "master Recipes toggle removes recipe stops")
ok(#(offScan.recipesList or {}) > 0, "Recipes checklist still lists zone recipes when routing is off")

-- Quest-reward recipe is not duplicated when that quest is already in the log.
C_QuestLog.GetNumQuestLogEntries = function() return 1 end
C_QuestLog.GetInfo = function(i)
    if i == 1 then return { title = "Wild Hearts", questID = 429, isHeader = false } end
end
-- QuestData may use a different active-log reader; also seed GetActiveQuestLog if present.
local origLog = QD.GetActiveQuestLog
QD.GetActiveQuestLog = function()
    return { [429] = { title = "Wild Hearts", isComplete = false, objectives = {} } }
end
local silverpine = QD:ScanZone(1421, {
    includeSecrets = false, includeFlights = false, includeRecipes = true,
    recipesMyProfOnly = false, includeDungeons = false,
})
local questRecipeStop = false
for i = 1, #silverpine.stops do
    local s = silverpine.stops[i]
    if s.kind == "RECIPE" and s.recipeEntry and s.recipeEntry.id == "q_discolored" then
        questRecipeStop = true
    end
end
eq(questRecipeStop, false, "quest-reward recipe is not duplicated while Wild Hearts is in the log")
QD.GetActiveQuestLog = origLog

print(string.format("recipes_routing_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
