-- Quests routing toggle, progress-bar solo/add-in/restore, and profession filter migration.
-- Run from the repo root: lua5.1 tests/category_toggles_test.lua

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

---------------------------------------------------------------------------
-- Core category mix: toggle, solo, add-in, restore
---------------------------------------------------------------------------
local handlers = {}
function CreateFrame()
    local f = { scripts = {}, events = {} }
    function f:RegisterEvent(ev) self.events[ev] = true end
    function f:SetScript(name, fn)
        self.scripts[name] = fn
        if name == "OnEvent" then handlers.OnEvent = fn end
    end
    function f:Hide() end
    function f:Show() end
    function f:IsShown() return true end
    return f
end
C_Timer = { After = function() end }
function GetTime() return 1 end
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function() end }

local ZC = {}
assert(loadfile("ZoneClearer/Core.lua"))("ZoneClearer", ZC)
ZC.QuestData = { Init = function() end }
ZC.Arrow = { Create = function() end, RestorePosition = function() end }
ZC.UI = { CreateTracker = function() end, RestorePosition = function() end, tracker = { Hide = function() end } }
ZC.Refresh = function() end

ZoneClearerDB = {
    includeQuests = true,
    includeSecrets = true,
    includeRecipes = true,
    includePets = true,
    includeTrainers = false,
}

eq(ZC:IsCategoryOn("quests"), true, "Quests default on")
eq(ZC:IsCategoryOn("trainers"), false, "Trainers default off")

ZC:ToggleCategory("quests")
eq(ZC:IsCategoryOn("quests"), false, "left-click toggles Quests off")
ZC:ToggleCategory("quests")
eq(ZC:IsCategoryOn("quests"), true, "left-click toggles Quests back on")

-- Right-click Recipes solos recipes and saves the previous mix.
ZC:SoloCategory("recipes")
eq(ZC:IsCategoryOn("recipes"), true, "solo Recipes keeps Recipes on")
eq(ZC:IsCategoryOn("quests"), false, "solo Recipes turns Quests off")
eq(ZC:IsCategoryOn("secrets"), false, "solo Recipes turns Books & Secrets off")
eq(ZC:IsCategoryOn("pets"), false, "solo Recipes turns Pets off")
eq(ZC:IsCategoryOn("trainers"), false, "solo Recipes turns Trainers off")
eq(ZC:IsCategorySoloOrigin("recipes"), true, "Recipes is the solo origin")

-- ToggleCategory can still add Pets into the solo mix; the tracker hides off bars,
-- so Filters is the player-facing way to turn a hidden category back on.
ZC:ToggleCategory("pets")
eq(ZC:IsCategoryOn("recipes"), true, "Recipes stays on after adding Pets")
eq(ZC:IsCategoryOn("pets"), true, "ToggleCategory can add Pets to the solo mix")
eq(ZC:IsCategoryOn("quests"), false, "Quests stay off after adding Pets")
eq(ZC:IsCategorySoloOrigin("recipes"), true, "solo session stays on Recipes after adding Pets")

-- Right-click a different bar switches solo and keeps the original pre-solo mix.
ZC:SoloCategory("pets")
eq(ZC:IsCategoryOn("pets"), true, "switching solo turns Pets on")
eq(ZC:IsCategoryOn("recipes"), false, "switching solo turns Recipes off")
eq(ZC:IsCategorySoloOrigin("pets"), true, "Pets becomes the solo origin")
eq(ZoneClearerDB.categorySolo.previous.quests, true, "original pre-solo mix still has Quests on")
eq(ZoneClearerDB.categorySolo.previous.recipes, true, "original pre-solo mix still has Recipes on")
eq(ZoneClearerDB.categorySolo.previous.trainers, false, "original pre-solo mix still has Trainers off")

-- Right-click the current solo origin restores the original mix.
ZC:SoloCategory("pets")
eq(ZC:IsCategoryOn("quests"), true, "restore brings Quests back")
eq(ZC:IsCategoryOn("secrets"), true, "restore brings Books & Secrets back")
eq(ZC:IsCategoryOn("recipes"), true, "restore brings Recipes back")
eq(ZC:IsCategoryOn("pets"), true, "restore brings Pets back")
eq(ZC:IsCategoryOn("trainers"), false, "restore keeps Trainers off")
eq(ZoneClearerDB.categorySolo, nil, "restore clears the solo session")

-- Filters checkbox edits end the solo session.
ZC:SoloCategory("recipes")
ZC:SetCategoryOn("quests", true)
eq(ZoneClearerDB.categorySolo, nil, "Filters category edit clears solo")
eq(ZC:IsCategoryOn("quests"), true, "Filters can turn Quests back on during solo")

---------------------------------------------------------------------------
-- SavedVariables migration
---------------------------------------------------------------------------
ZoneClearerDB = {
    includeSecrets = true,
    recipesMyProfOnly = false,
    trainersMyProfOnly = true,
}
handlers.OnEvent(nil, "ADDON_LOADED", "ZoneClearer")
eq(ZoneClearerDB.includeQuests, true, "existing DB migrates includeQuests default on")
eq(ZoneClearerDB.recipesProfession, "all", "recipesMyProfOnly false migrates to All Professions")
eq(ZoneClearerDB.trainersProfession, "mine", "trainersMyProfOnly true migrates to My Professions")

ZoneClearerDB = { recipesMyProfOnly = true, trainersMyProfOnly = false }
handlers.OnEvent(nil, "ADDON_LOADED", "ZoneClearer")
eq(ZoneClearerDB.recipesProfession, "mine", "recipesMyProfOnly true migrates to My Professions")
eq(ZoneClearerDB.trainersProfession, "all", "trainersMyProfOnly false migrates to All Professions")

ZoneClearerDB = { recipesProfession = "Cooking", trainersProfession = "Alchemy" }
handlers.OnEvent(nil, "ADDON_LOADED", "ZoneClearer")
eq(ZoneClearerDB.recipesProfession, "Cooking", "existing specific recipe profession is preserved")
eq(ZoneClearerDB.trainersProfession, "Alchemy", "existing specific trainer profession is preserved")

---------------------------------------------------------------------------
-- ProfessionOK: mine / all / specific, including boolean backward compatibility
---------------------------------------------------------------------------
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
C_SkillInfo = {
    GetNumSkillLines = function() return 2 end,
    GetSkillLineInfo = function(i)
        if i == 1 then return { name = "Professions", isHeader = true, isCollapsed = false } end
        if i == 2 then return { name = "Cooking", isHeader = false, rank = 150, skillID = 185 } end
    end,
}
QuestDB = { Get = function() return nil end, GetAllIds = function() return {} end }
NpcDB = { Get = function() return nil end, QueryNPCSingle = function() return nil end }
ObjectDB = { Get = function() return nil end, QueryObjectSingle = function() return nil end }
ItemDB = { Get = function() return nil end, QueryItemSingle = function() return nil end }

local ZC2 = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC2)
assert(loadfile("ZoneClearer/RecipesData.lua"))("ZoneClearer", ZC2)
assert(loadfile("ZoneClearer/PetsData.lua"))("ZoneClearer", ZC2)
assert(loadfile("ZoneClearer/TrainersData.lua"))("ZoneClearer", ZC2)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC2)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC2)
local RD = ZC2.RecipesData
local TD = ZC2.TrainersData
local QD = ZC2.QuestData
QD:Init()

local deviate = RD.BY_ID.d_deviate_delight
local holy = RD.BY_ID.v_holy_hula
eq(RD:ProfessionOK(deviate, "mine"), true, "My Professions keeps Cooking recipes for a cook")
eq(RD:ProfessionOK(holy, "mine"), false, "My Professions hides Alchemy recipes without Alchemy")
eq(RD:ProfessionOK(holy, "all"), true, "All Professions shows Alchemy recipes")
eq(RD:ProfessionOK(deviate, "Cooking"), true, "Cooking filter keeps Cooking recipes")
eq(RD:ProfessionOK(holy, "Cooking"), false, "Cooking filter hides Alchemy recipes")
eq(RD:ProfessionOK(holy, "Alchemy"), true, "Alchemy filter keeps Alchemy recipes")
eq(RD:ProfessionOK(holy, false), true, "legacy false still means All Professions")
eq(RD:ProfessionOK(holy, true), false, "legacy true still means My Professions")

local hinott = TD.ENTRIES and nil
for i = 1, #TD.ENTRIES do
    if TD.ENTRIES[i].id == "alc_hinott" then hinott = TD.ENTRIES[i] end
end
ok(hinott ~= nil, "Serge Hinott trainer is catalogued")
eq(TD:ProfessionOK(hinott, "Alchemy"), true, "Alchemy trainer filter keeps Alchemy trainers")
eq(TD:ProfessionOK(hinott, "Cooking"), false, "Cooking trainer filter hides Alchemy trainers")
eq(TD:ProfessionOK(hinott, "all"), true, "All Professions shows Alchemy trainers")

---------------------------------------------------------------------------
-- ScanZone: Quests off leaves Pets + Recipes; Cooking filter hides other recipes
---------------------------------------------------------------------------
ZoneClearerDB.knownRecipes = {}
ZoneClearerDB.knownPets = {}
ZoneClearerDB.ignoredStops = {}
ZoneClearerDB.collectedSecrets = {}

local cookingScan = QD:ScanZone(1413, {
    includeQuests = true,
    includeSecrets = false,
    includeFlights = false,
    includeRecipes = true,
    recipesProfession = "Cooking",
    includePets = true,
    includeTrainers = false,
    includeDungeons = false,
})
local sawCooking, sawAlchemy, recipeStops = false, false, 0
for i = 1, #cookingScan.stops do
    local s = cookingScan.stops[i]
    if s.kind == "RECIPE" then
        recipeStops = recipeStops + 1
        if s.recipeEntry and s.recipeEntry.profession == "Cooking" then sawCooking = true end
        if s.recipeEntry and s.recipeEntry.profession == "Alchemy" then sawAlchemy = true end
    end
end
ok(recipeStops > 0, "Cooking filter still routes Cooking recipes")
ok(sawCooking, "Cooking filter routes a Cooking recipe in The Barrens")
eq(sawAlchemy, false, "Cooking filter keeps Alchemy recipes off the route")

local noQuestScan = QD:ScanZone(1413, {
    includeQuests = false,
    includeSecrets = false,
    includeFlights = false,
    includeRecipes = true,
    recipesProfession = "all",
    includePets = true,
    includeTrainers = false,
    includeDungeons = false,
})
local questStops, collectibleStops = 0, 0
for i = 1, #noQuestScan.stops do
    local kind = noQuestScan.stops[i].kind
    if kind == "PICKUP" or kind == "OBJECTIVE" or kind == "TURNIN" then
        questStops = questStops + 1
    elseif kind == "RECIPE" or kind == "PET" then
        collectibleStops = collectibleStops + 1
    end
end
eq(questStops, 0, "Quests off removes quest stops from the route")
ok(collectibleStops > 0, "Quests off still routes Pets and Recipes")
ok(#(noQuestScan.recipesList or {}) > 0, "Quests off still lists recipes for the checklist")

local stripped = {
    stops = {
        { id = "pickup_q1", kind = "PICKUP" },
        { id = "recipe_x", kind = "RECIPE" },
        { id = "pet_x", kind = "PET" },
        { id = "book_x", kind = "BOOK" },
    },
    outboundStops = {
        { id = "outbound_turnin_q2", kind = "TURNIN" },
        { id = "bookturnin_x", kind = "BOOK" },
    },
}
QD:StripQuestRouteStops(stripped)
eq(#stripped.stops, 3, "stripping quest stops keeps collectible local stops")
eq(stripped.stops[1].kind, "RECIPE", "recipe stops survive quest stripping")
eq(#stripped.outboundStops, 1, "stripping quest outbound keeps book turn-ins")
eq(stripped.outboundStops[1].kind, "BOOK", "book outbound stays when Quests are off")

local route = ZC2.Router:Solve(1413, noQuestScan.stops, 52, 30, {}, nil, noQuestScan.slotInfo)
local routedQuest = false
for i = 1, #route do
    local kind = route[i].kind
    if kind == "PICKUP" or kind == "OBJECTIVE" or kind == "TURNIN" then routedQuest = true end
end
eq(routedQuest, false, "solved route with Quests off has no quest stops")

print(string.format("category_toggles_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
