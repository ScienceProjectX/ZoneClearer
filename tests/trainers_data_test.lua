-- Profession trainer catalog, faction/profession filters, and outgrown skill status.
-- Run from the repo root: lua5.1 tests/trainers_data_test.lua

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

ZoneClearerDB = { knownTrainers = {}, ignoredStops = {} }
function UnitFactionGroup() return "Horde" end
local knownSpells = {}
C_Spell = { IsSpellKnown = function(id) return knownSpells[id] == true end }
function IsPlayerSpell(id) return knownSpells[id] == true end

local skillRanks = { [171] = 160, [164] = 0, [202] = 210 }
C_SkillInfo = {
    GetNumSkillLines = function() return 4 end,
    GetSkillLineInfo = function(i)
        if i == 1 then return { name = "Professions", isHeader = true, isCollapsed = false } end
        if i == 2 then return { name = "Alchemy", isHeader = false, rank = skillRanks[171], skillID = 171 } end
        if i == 3 then return { name = "Blacksmithing", isHeader = false, rank = skillRanks[164], skillID = 164 } end
        if i == 4 then return { name = "Engineering", isHeader = false, rank = skillRanks[202], skillID = 202 } end
    end,
}

local ZC = {}
assert(loadfile("ZoneClearer/TrainersData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
local TD = ZC.TrainersData

ok(#TD.ENTRIES >= 30, "catalog has a substantial trainer list")
local professions, factions, tiers = {}, {}, {}
local hinott, nixx, brikk
for i = 1, #TD.ENTRIES do
    local e = TD.ENTRIES[i]
    ok(type(e.id) == "string" and e.id ~= "", "entry has id")
    ok(type(e.mapID) == "number" and type(e.x) == "number" and type(e.y) == "number", "entry has map coords: " .. tostring(e.id))
    ok(TD.PROFESSIONS[e.profession] == e.skillID, "entry profession skill matches: " .. tostring(e.id))
    ok(e.faction == "ALL" or e.faction == "Horde" or e.faction == "Alliance", "entry faction is valid: " .. tostring(e.id))
    professions[e.profession] = true
    factions[e.faction] = true
    tiers[e.tier] = true
    if e.id == "alc_hinott" then hinott = e end
    if e.id == "eng_nixx" then nixx = e end
    if e.id == "bs_brikk" then brikk = e end
end
ok(professions.Alchemy and professions.Blacksmithing and professions.Cooking, "catalog covers crafting professions")
ok(professions.Enchanting and professions.Engineering and professions["First Aid"], "catalog covers enchanting, engineering, and first aid")
ok(professions.Fishing and professions.Herbalism and professions.Leatherworking, "catalog covers gathering and leatherworking")
ok(professions.Mining and professions.Skinning and professions.Tailoring, "catalog covers mining, skinning, and tailoring")
ok(factions.Horde and factions.Alliance and factions.ALL, "catalog covers Horde, Alliance, and Neutral trainers")
ok(hinott and hinott.tierCap == 150, "Serge Hinott is an Expert alchemy trainer")
ok(nixx and nixx.specSpell == 20222, "Nixx Sprocketspring teaches Goblin Engineering")
ok(brikk and brikk.mapID == 1434, "Brikk Keencraft is the Booty Bay master blacksmith")
local gustaf = TD.BY_ID.fa_doctor_gustaf
ok(gustaf and gustaf.mapID == 1445, "Doctor Gustaf VanHowzen trains Artisan First Aid in Theramore")
eq(gustaf and gustaf.faction, "Alliance", "Doctor Gustaf VanHowzen is the Alliance First Aid trainer")
local gregory = TD.BY_ID.fa_doctor_gregory
ok(gregory and gregory.mapID == 1417, "Doctor Gregory Victor trains Artisan First Aid in Arathi")

local seenTrainerIDs = {}
for i = 1, #TD.ENTRIES do
    local e = TD.ENTRIES[i]
    ok(not seenTrainerIDs[e.id], "trainer id is unique: " .. tostring(e.id))
    seenTrainerIDs[e.id] = true
    ok(e.x >= 0 and e.x <= 100 and e.y >= 0 and e.y <= 100, "trainer coords are zone percentages: " .. tostring(e.id))
end

local hillsbrad = TD:GetEntriesForZone(1424, "Horde", { includeDungeons = false })
local sawHinott, sawAlliance = false, false
for i = 1, #hillsbrad do
    if hillsbrad[i].id == "alc_hinott" then sawHinott = true end
    if hillsbrad[i].faction == "Alliance" then sawAlliance = true end
end
ok(sawHinott, "Hillsbrad Horde list includes Serge Hinott")
eq(sawAlliance, false, "Hillsbrad Horde list hides Alliance trainers")

eq(TD:PlayerHasProfession("Alchemy"), true, "Alchemy is detected as learned")
eq(TD:PlayerHasProfession("Blacksmithing"), false, "Blacksmithing rank 0 is treated as not learned")
eq(TD:ProfessionOK(hinott, true), true, "My Professions Only keeps Alchemy trainers for an alchemist")
eq(TD:ProfessionOK(brikk, true), false, "My Professions Only hides blacksmith trainers without Blacksmithing")
eq(TD:ProfessionOK(brikk, false), true, "All Professions shows blacksmith trainers")
eq(TD:ProfessionOK(hinott, "Alchemy"), true, "Alchemy filter keeps Alchemy trainers")
eq(TD:ProfessionOK(brikk, "Alchemy"), false, "Alchemy filter hides blacksmith trainers")
eq(TD:ProfessionOK(brikk, "Blacksmithing"), true, "Blacksmithing filter keeps blacksmith trainers")

eq(TD:Status(hinott), "outgrown", "Alchemy 160 outgrows an Expert trainer capped at 150")
eq(TD:IsComplete(hinott), true, "outgrown trainers count as complete for routing")
skillRanks[171] = 140
-- QuestData caches skill ranks per scan; call the trainer helper after clearing that cache if present.
if ZC.QuestData then ZC.QuestData._scanSkillCache = nil end
eq(TD:Status(hinott), "available", "Alchemy 140 still needs the Expert trainer")

knownSpells[20222] = true
eq(TD:Status(nixx), "done", "known Goblin Engineering marks the specialization trainer done")

local stop = TD:BuildStop(nixx, 1446)
eq(stop.kind, "TRAINER", "trainer stop kind is TRAINER")
eq(stop.id, "trainer_eng_nixx", "trainer stop id is stable")
eq(stop.badge, "TRAINER", "trainer stop uses the TRAINER badge")

print(string.format("trainers_data_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
