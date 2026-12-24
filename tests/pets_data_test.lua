-- Zone-unique companion catalog, ownership detection, and source/faction filters.
-- Run from the repo root: lua5.1 tests/pets_data_test.lua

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

ZoneClearerDB = { knownPets = {}, ignoredStops = {} }
local knownSpells, bagCounts, completedQuests = {}, {}, {}
C_Spell = { IsSpellKnown = function(id) return knownSpells[id] == true end }
C_Item = { GetItemCount = function(id) return bagCounts[id] or 0 end }
C_QuestLog = { IsQuestFlaggedCompleted = function(id) return completedQuests[id] == true end }
function UnitFactionGroup() return "Alliance" end
function IsPlayerSpell(id) return knownSpells[id] == true end

local ZC = {}
assert(loadfile("ZoneClearer/PetsData.lua"))("ZoneClearer", ZC)
local PD = ZC.PetsData

ok(#PD.ENTRIES >= 20, "catalog has a substantial companion list")
local sources, factions = {}, {}
local bombay, whelp, chicken
for i = 1, #PD.ENTRIES do
    local e = PD.ENTRIES[i]
    ok(type(e.id) == "string" and e.id ~= "", "entry has id")
    ok(e.source == "VENDOR" or e.source == "DROP" or e.source == "QUEST", "entry source is vendor/drop/quest: " .. tostring(e.id))
    ok(type(e.mapID) == "number" and type(e.x) == "number" and type(e.y) == "number", "entry has map coords: " .. tostring(e.id))
    ok(e.faction == "ALL" or e.faction == "Horde" or e.faction == "Alliance", "entry faction is valid: " .. tostring(e.id))
    sources[e.source] = true
    factions[e.faction] = true
    if e.id == "v_bombay" then bombay = e end
    if e.id == "d_dark_whelp" then whelp = e end
    if e.id == "q_mech_chicken" then chicken = e end
end
ok(sources.VENDOR and sources.DROP and sources.QUEST, "catalog covers vendor, drop, and quest companions")
ok(factions.Horde and factions.Alliance and factions.ALL, "catalog covers Horde, Alliance, and Neutral companions")
ok(bombay and bombay.mapID == 1429 and bombay.itemID == 8485, "Bombay cat is an Elwynn vendor pet")
ok(whelp and whelp.mapID == 1418, "Dark Whelpling is a Badlands drop")
ok(chicken and chicken.questID == 3721, "Mechanical Chicken is a quest reward")
ok(PD.BY_ID.d_firefly == nil, "Hillsbrad Captured Firefly is not a Forever companion")
eq(PD.BY_ID.q_sprite_egg and PD.BY_ID.q_sprite_egg.questID, 4298, "Sprite Darter Egg reward is Becoming a Parent")
eq(PD.BY_ID.q_sprite_egg and PD.BY_ID.q_sprite_egg.mapID, 1425, "Sprite Darter Egg turn-in is in the Hinterlands")
eq(PD.BY_ID.q_worg_pup and PD.BY_ID.q_worg_pup.questID, 4729, "Worg Pup comes from Kibler's Exotic Pets")
eq(PD.BY_ID.q_smolderweb and PD.BY_ID.q_smolderweb.questID, 4862, "Smolderweb Hatchling comes from En-Ay-Es-Tee-Why")
eq(PD.BY_ID.d_black_tabby and PD.BY_ID.d_black_tabby.mapID, 1416, "Black Tabby drops in the Alterac Mountains")
eq(PD.BY_ID.d_greenwing and PD.BY_ID.d_greenwing.mapID, 1436, "Green Wing Macaw is a Deadmines drop")
eq(PD.BY_ID.d_azure_whelp and PD.BY_ID.d_azure_whelp.mapID, 1452, "Azure Whelpling drops in Winterspring")
eq(PD.BY_ID.v_prairie_wolf and PD.BY_ID.v_prairie_wolf.itemID, 277508, "Prairie Wolf Pup uses the Forever carrier item")
eq(PD.BY_ID.v_wood_frog and PD.BY_ID.v_wood_frog.faction, "ALL", "Wood Frog is sold to both factions at the Darkmoon Faire")

local seenPetIDs = {}
for i = 1, #PD.ENTRIES do
    local e = PD.ENTRIES[i]
    ok(not seenPetIDs[e.id], "pet id is unique: " .. tostring(e.id))
    seenPetIDs[e.id] = true
end

local elwynn = PD:GetEntriesForZone(1429, "Alliance", {})
local sawBombay, sawSnake = false, false
for i = 1, #elwynn do
    if elwynn[i].id == "v_bombay" then sawBombay = true end
    if elwynn[i].faction == "Horde" then sawSnake = true end
end
ok(sawBombay, "Elwynn Alliance list includes Donni Anthania's Bombay")
eq(sawSnake, false, "Elwynn Alliance list hides Horde companions")

local org = PD:GetEntriesForZone(1454, "Horde", {})
local sawKingsnake = false
for i = 1, #org do
    if org[i].id == "v_black_snake" then sawKingsnake = true end
end
ok(sawKingsnake, "Orgrimmar Horde list includes Xan'tish snakes")

eq(PD:IsOwned(bombay), false, "unknown companion starts unowned")
knownSpells[10673] = true
eq(PD:IsOwned(bombay), true, "IsSpellKnown marks the companion owned")
knownSpells[10673] = nil
ZoneClearerDB.knownPets = {}
bagCounts[8485] = 1
eq(PD:IsOwned(bombay), true, "carrier in bags counts as owned")
bagCounts[8485] = 0
ZoneClearerDB.knownPets = {}
completedQuests[3721] = true
eq(PD:IsOwned(chicken), true, "completed quest-reward companion counts as owned")

eq(PD:SourceOK(bombay, { petsVendor = false, petsDrops = true, petsQuests = true }), false, "Vendor toggle hides vendor pets")
eq(PD:SourceOK(whelp, { petsDrops = false, petsVendor = true, petsQuests = true }), false, "Drops toggle hides drop pets")
eq(PD:SourceOK(chicken, { petsQuests = false, petsVendor = true, petsDrops = true }), false, "Quest Rewards toggle hides quest pets")

local stop = PD:BuildStop(bombay, 1429)
eq(stop.kind, "PET", "pet stop kind is PET")
eq(stop.id, "pet_v_bombay", "pet stop id is stable")
eq(stop.badge, "PET", "pet stop uses the PET badge")

print(string.format("pets_data_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
