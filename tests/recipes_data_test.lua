-- Zone-unique recipe catalog, known detection, and faction/profession/source filters.
-- Run from the repo root: lua5.1 tests/recipes_data_test.lua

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
    includeRecipes = true,
    recipesVendor = true,
    recipesDrops = true,
    recipesQuests = true,
    recipesMyProfOnly = true,
}

local knownSpells = {}
local bagCounts = {}
local completedQuests = {}
C_Spell = { IsSpellKnown = function(id) return knownSpells[id] == true end }
C_Item = { GetItemCount = function(id) return bagCounts[id] or 0 end }
C_QuestLog = { IsQuestFlaggedCompleted = function(id) return completedQuests[id] == true end }
function UnitFactionGroup() return "Horde" end
function IsPlayerSpell(id) return knownSpells[id] == true end

local skillRanks = { [185] = 150, [171] = 0, [165] = 0, [164] = 0, [333] = 0, [202] = 0, [129] = 0, [197] = 0 }
C_SkillInfo = {
    GetNumSkillLines = function() return 3 end,
    GetSkillLineInfo = function(i)
        if i == 1 then return { name = "Professions", isHeader = true, isCollapsed = false } end
        if i == 2 then return { name = "Cooking", isHeader = false, rank = skillRanks[185], skillID = 185 } end
        if i == 3 then return { name = "Alchemy", isHeader = false, rank = skillRanks[171], skillID = 171 } end
    end,
}

local ZC = {}
assert(loadfile("ZoneClearer/RecipesData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
local RD = ZC.RecipesData

ok(#RD.ENTRIES >= 80, "catalog has a substantial recipe list")

local sources, professions, factions = {}, {}, {}
local deviate
for i = 1, #RD.ENTRIES do
    local e = RD.ENTRIES[i]
    ok(type(e.id) == "string" and e.id ~= "", "entry has id")
    ok(e.source == "VENDOR" or e.source == "DROP" or e.source == "QUEST", "entry source is vendor/drop/quest: " .. tostring(e.id))
    if e.worldDrop then
        ok(type(e.mapID) == "number" and e.x == nil and e.y == nil, "world drop has a zone and no fixed coords: " .. tostring(e.id))
    else
        ok(type(e.mapID) == "number" and type(e.x) == "number" and type(e.y) == "number", "entry has map coords: " .. tostring(e.id))
    end
    ok(type(e.profession) == "string" and RD.PROFESSIONS[e.profession], "entry profession is known: " .. tostring(e.id))
    ok(e.faction == "ALL" or e.faction == "Horde" or e.faction == "Alliance", "entry faction is valid: " .. tostring(e.id))
    sources[e.source] = true
    professions[e.profession] = true
    factions[e.faction] = true
    if e.id == "d_deviate_delight" then deviate = e end
end
ok(sources.VENDOR and sources.DROP and sources.QUEST, "catalog covers vendor, drop, and quest sources")
ok(professions.Alchemy and professions.Blacksmithing and professions.Cooking and professions.Enchanting, "catalog covers primary crafting professions")
ok(professions.Engineering and professions["First Aid"] and professions.Leatherworking and professions.Tailoring, "catalog covers remaining listed professions")
ok(factions.Horde and factions.Alliance and factions.ALL, "catalog covers Horde, Alliance, and Neutral recipes")
ok(deviate ~= nil, "Savory Deviate Delight is in the catalog")
eq(deviate and deviate.mapID, 1413, "Savory Deviate Delight is a Barrens drop")
eq(deviate and deviate.itemID, 6661, "Savory Deviate Delight recipe item ID")
eq(deviate and deviate.spellID, 8238, "Savory Deviate Delight spell ID")
eq(deviate and deviate.source, "DROP", "Savory Deviate Delight is a drop recipe")

local tasty = RD.BY_ID.q_tasty_lion
ok(tasty ~= nil, "Tasty Lion Steak quest recipe is catalogued")
eq(tasty and tasty.faction, "Alliance", "Tasty Lion Steak is Alliance-only")
eq(tasty and tasty.mapID, 1424, "Tasty Lion Steak is a Hillsbrad Foothills reward")
eq(tasty and tasty.questID, 564, "Tasty Lion Steak comes from Costly Menace")
eq(tasty and tasty.itemID, 3736, "Recipe: Tasty Lion Steak item ID is 3736")
eq(tasty and tasty.spellID, 3399, "Tasty Lion Steak spell ID is 3399")
eq(RD.BY_ID.v_lion_zargh and RD.BY_ID.v_lion_zargh.itemID, 3735, "Hot Lion Chops stays on recipe item 3735")

local turtleA = RD.BY_ID.q_turtle_bisque_a
local turtleH = RD.BY_ID.q_turtle_bisque
eq(turtleA and turtleA.questID, 555, "Alliance Soothing Turtle Bisque is quest 555")
eq(turtleA and turtleA.faction, "Alliance", "Alliance turtle bisque is Alliance-only")
eq(turtleH and turtleH.questID, 7321, "Horde Soothing Turtle Bisque stays quest 7321")
eq(turtleH and turtleH.itemID, 3737, "Soothing Turtle Bisque recipe item is 3737")

eq(RD.BY_ID.q_triage_a and RD.BY_ID.q_triage_a.mapID, 1445, "Alliance Triage is in Dustwallow Marsh")
eq(RD.BY_ID.q_artisan_cook and RD.BY_ID.q_artisan_cook.questID, 6610, "Artisan Cooking stays Clamlette Surprise")
eq(RD.BY_ID.q_wild_shoulders_a and RD.BY_ID.q_wild_shoulders_a.skillReq, 195, "Wild Leather Shoulders learn skill is 195")
eq(RD.BY_ID.q_wild_cloak_a and RD.BY_ID.q_wild_cloak_a.questID, 2853, "Alliance Wild Leather Cloak stays quest 2853")
eq(RD.BY_ID.v_darkiron_destroyer and RD.BY_ID.v_darkiron_destroyer.itemID, 17060, "Dark Iron Destroyer plans item is 17060")
eq(RD.BY_ID.v_darkiron_destroyer and RD.BY_ID.v_darkiron_destroyer.spellID, 20897, "Dark Iron Destroyer spell is 20897")
eq(RD.BY_ID.q_discolored and RD.BY_ID.q_discolored.itemID, 4597, "Minor Discolored Healing Potion recipe item stays 4597")

local seenRecipeIDs = {}
for i = 1, #RD.ENTRIES do
    local e = RD.ENTRIES[i]
    ok(not seenRecipeIDs[e.id], "recipe id is unique: " .. tostring(e.id))
    seenRecipeIDs[e.id] = true
    if e.source == "QUEST" then
        ok(type(e.questID) == "number", "quest recipe has questID: " .. tostring(e.id))
    end
    if e.itemID then
        ok(e.itemID ~= 3735 or e.name == "Recipe: Hot Lion Chops", "item 3735 is only Hot Lion Chops: " .. tostring(e.id))
    end
end

local barrensHorde = RD:GetEntriesForZone(1413, "Horde", { includeDungeons = false })
local sawDeviate, sawHolyHorde, sawHolyAlliance = false, false, false
for i = 1, #barrensHorde do
    if barrensHorde[i].id == "d_deviate_delight" then sawDeviate = true end
    if barrensHorde[i].id == "v_holy_hula" then sawHolyHorde = true end
    if barrensHorde[i].faction == "Alliance" then sawHolyAlliance = true end
end
ok(sawDeviate, "Barrens Horde list includes Savory Deviate Delight")
ok(sawHolyHorde, "Barrens Horde list includes Hula'mahi Holy Protection recipe")
eq(sawHolyAlliance, false, "Barrens Horde list hides Alliance-only recipes")

local barrensAlliance = RD:GetEntriesForZone(1413, "Alliance", { includeDungeons = false })
local allianceSawHula = false
for i = 1, #barrensAlliance do
    if barrensAlliance[i].id == "v_holy_hula" then allianceSawHula = true end
end
eq(allianceSawHula, false, "Barrens Alliance list hides Horde-only Hula'mahi recipe")

eq(RD:IsKnown(deviate), false, "unknown recipe starts unknown")
knownSpells[8238] = true
eq(RD:IsKnown(deviate), true, "IsSpellKnown marks the recipe known")
knownSpells[8238] = nil
ZoneClearerDB.knownRecipes = {}
bagCounts[6661] = 1
eq(RD:IsKnown(deviate), true, "recipe scroll in bags counts as acquired")
bagCounts[6661] = 0
ZoneClearerDB.knownRecipes = {}

local wildHearts = RD.BY_ID.q_discolored
ok(wildHearts ~= nil, "Wild Hearts recipe is catalogued")
completedQuests[429] = true
eq(RD:IsKnown(wildHearts), true, "completed quest-reward recipe counts as known")
completedQuests[429] = nil
ZoneClearerDB.knownRecipes = {}

eq(RD:PlayerHasProfession("Cooking"), true, "Cooking is detected as learned")
eq(RD:PlayerHasProfession("Alchemy"), false, "Alchemy rank 0 is treated as not learned")
eq(RD:ProfessionOK(deviate, true), true, "My Professions Only keeps Cooking recipes for a cook")
eq(RD:ProfessionOK(RD.BY_ID.v_holy_hula, true), false, "My Professions Only hides Alchemy recipes without Alchemy")
eq(RD:ProfessionOK(RD.BY_ID.v_holy_hula, false), true, "All Professions shows Alchemy recipes")
eq(RD:ProfessionOK(deviate, "Cooking"), true, "Cooking filter keeps Cooking recipes")
eq(RD:ProfessionOK(RD.BY_ID.v_holy_hula, "Cooking"), false, "Cooking filter hides Alchemy recipes")
eq(RD:ProfessionOK(RD.BY_ID.v_holy_hula, "Alchemy"), true, "Alchemy filter keeps Alchemy recipes")

eq(RD:SourceOK(deviate, { recipesDrops = false, recipesVendor = true, recipesQuests = true }), false, "Drops toggle hides drop recipes")
eq(RD:SourceOK(RD.BY_ID.v_holy_hula, { recipesVendor = false, recipesDrops = true, recipesQuests = true }), false, "Vendor toggle hides vendor recipes")
eq(RD:SourceOK(wildHearts, { recipesQuests = false, recipesVendor = true, recipesDrops = true }), false, "Quest Rewards toggle hides quest recipes")

-- Profession window scan caches a known recipe by taught spell name.
GetNumTradeSkills = function() return 2 end
GetTradeSkillInfo = function(i)
    if i == 1 then return "Cooking", "header" end
    if i == 2 then return "Savory Deviate Delight", "optimal" end
end
-- Catalog names are "Recipe: Savory Deviate Delight"; also accept the taught spell name via spell scan.
knownSpells[8238] = true
RD:ScanTradeSkillWindow()
ok(RD:IsCachedKnown(deviate), "trade skill scan caches a known recipe")

local stop = RD:BuildStop(deviate, 1413)
eq(stop.kind, "RECIPE", "recipe stop kind is RECIPE")
eq(stop.id, "recipe_d_deviate_delight", "recipe stop id is stable")
eq(stop.badge, "DROP RECIPE", "drop recipes use the DROP RECIPE badge")
ok(stop.sublabel:find("Barrens", 1, true), "recipe stop sublabel names the Barrens drop source")
eq(deviate.worldDrop, true, "Savory Deviate Delight is a world drop")
eq(deviate.x, nil, "Savory Deviate Delight has no fixed coordinates")
eq(stop.worldDrop, true, "the recipe stop keeps the world-drop flag")

print(string.format("recipes_data_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
