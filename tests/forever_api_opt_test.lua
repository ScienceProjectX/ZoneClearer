-- Forever API compatibility and scan-cost regressions.
-- Run from the repo root: lua5.1 tests/forever_api_opt_test.lua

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

local function read(path)
    local f = assert(io.open(path, "r"))
    local t = f:read("*a")
    f:close()
    return t
end

ZoneClearerDB = {
    knownRecipes = {},
    knownPets = {},
    bankItems = {},
    ignoredStops = {},
    collectedSecrets = {},
}

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/RecipesData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/PetsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/TrainersData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)

local QD, RD, PD, TD, SD = ZC.QuestData, ZC.RecipesData, ZC.PetsData, ZC.TrainersData, ZC.SecretsData

---------------------------------------------------------------------------
-- Forever spell, reputation, skill, and item APIs
---------------------------------------------------------------------------
local spellCalls = 0
C_SpellBook = {
    IsSpellKnown = function(id)
        spellCalls = spellCalls + 1
        return id == 8238
    end,
}
C_Spell = nil
eq(QD:PlayerKnowsSpell(8238), true, "PlayerKnowsSpell reads C_SpellBook.IsSpellKnown")
eq(QD:PlayerKnowsSpell(1), false, "PlayerKnowsSpell reports unknown Forever spells")
ok(spellCalls >= 2, "PlayerKnowsSpell called the Forever spell book")

C_Reputation = {
    GetFactionDataByID = function(id)
        if id == 529 then return { name = "Argent Dawn", currentStanding = 4200 } end
        return nil
    end,
}
GetFactionInfoByID = nil
eq(QD:GetPlayerRepValue(529), 4200, "reputation uses C_Reputation.GetFactionDataByID")
eq(QD:GetPlayerRepValue(1), nil, "unknown faction reputation stays unverified")

local expandCalls = 0
C_SkillInfo = {
    GetSkillLineInfoByID = function(id)
        if id == 182 then return { name = "Herbalism", isHeader = false, skillID = 182, rank = 125 } end
        return nil
    end,
    GetNumSkillLines = function() return 1 end,
    GetSkillLineInfo = function()
        return { name = "Professions", isHeader = true, isCollapsed = true }
    end,
    ExpandSkillHeader = function() expandCalls = expandCalls + 1 end,
    CollapseSkillHeader = function() end,
}
eq(QD:GetPlayerSkillRank(182), 125, "skill rank reads GetSkillLineInfoByID")
eq(expandCalls, 0, "skill-by-id lookup does not expand the Skills pane")

C_Container = {
    GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end,
    GetContainerItemLink = function() return nil end,
    GetContainerItemID = function(bag, slot)
        if bag == 0 and slot == 1 then return 70001 end
    end,
}
C_Item = {
    GetItemNameByID = function(id)
        if id == 70001 then return "Cozy Sleeping Bag" end
    end,
}
GetItemInfo = nil
SD.bagsDirty = true
SD:ScanBags()
ok(SD.bagItemNames[SD.NormItemName("Cozy Sleeping Bag")], "bag scan names items through C_Item.GetItemNameByID")

---------------------------------------------------------------------------
-- Zone indexes and ownership scan cost
---------------------------------------------------------------------------
ok(RD.BY_MAP[1413] and #RD.BY_MAP[1413] > 0, "recipes are indexed by map")
ok(PD.BY_MAP[1429] and #PD.BY_MAP[1429] > 0, "pets are indexed by map")
ok(TD.BY_MAP[1424] and #TD.BY_MAP[1424] > 0, "trainers are indexed by map")
ok(SD.BY_MAP[1413] and #SD.BY_MAP[1413] > 0, "secrets are indexed by map")

local barrens = RD:GetEntriesForZone(1413, "Horde", { includeDungeons = false })
ok(#barrens > 0, "indexed recipe lookup still returns Barrens recipes")
local elwynnPets = PD:GetEntriesForZone(1429, "Alliance", {})
ok(#elwynnPets > 0, "indexed pet lookup still returns Elwynn pets")
local hillsbrad = TD:GetEntriesForZone(1424, "Horde", { includeDungeons = false })
ok(#hillsbrad > 0, "indexed trainer lookup still returns Hillsbrad trainers")
local books = SD:GetEntriesForZone(1455, "Alliance")
ok(#books > 0, "indexed secret lookup still returns Ironforge books")
local stormwind = SD:GetEntriesForZone(1453, "Alliance")
for i = 1, #stormwind do
    ok(stormwind[i].kind ~= "LIBRARIAN", "indexed Stormwind lookup still hides the librarian")
end

local indexCalls = 0
local bombay = PD.BY_ID.v_bombay
local whelp = PD.BY_ID.d_dark_whelp
ok(bombay and bombay.speciesID, "Bombay has a species ID for journal lookup")
C_PetJournal = {
    GetNumPets = function() return 2, 1 end,
    GetPetInfoByIndex = function(i)
        indexCalls = indexCalls + 1
        if i == 1 then return "p1", bombay.speciesID end
        return "p2", whelp and whelp.speciesID or 0
    end,
    GetPetInfoByPetID = function(petID)
        return nil, nil, petID == "p1"
    end,
}
knownSpells = {}
C_SpellBook.IsSpellKnown = function() return false end
PD.knownPets = nil
ZoneClearerDB.knownPets = {}
PD:BeginOwnershipScan()
eq(PD:IsLearned(bombay), true, "journal cache marks the owned Bombay")
if whelp then
    eq(PD:IsLearned(whelp), false, "journal cache leaves the unowned whelp missing")
end
eq(indexCalls, 2, "pet journal is scanned once per ownership pass")

---------------------------------------------------------------------------
-- Bank scan reuse, map scale cache, and cost-queue drain
---------------------------------------------------------------------------
local bankScans = 0
local origScan = RD.ScanBank
RD.ScanBank = function(self)
    bankScans = bankScans + 1
    return origScan(self)
end
BANK_CONTAINER = -1
NUM_BAG_SLOTS = 4
NUM_BANKBAGSLOTS = 6
C_Container.GetContainerNumSlots = function() return 0 end
RD:SetBankOpen(true)
RD:BankCount(3736)
RD:BankCount(3737)
RD:BankCount(6661)
eq(bankScans, 1, "open bank is scanned once for many BankCount calls")
RD:SetBankOpen(false)
RD.ScanBank = origScan

local scaleCalls = 0
C_Map = {
    GetMapWorldSize = function()
        scaleCalls = scaleCalls + 1
        return 4000, 2666
    end,
}
local sx1, sy1 = ZC.Router:GetMapScale(1413)
local sx2, sy2 = ZC.Router:GetMapScale(1413)
eq(sx1, 40, "map scale converts world width")
eq(sy1, 26.66, "map scale converts world height")
eq(sx2, sx1, "cached map scale width matches")
eq(sy2, sy1, "cached map scale height matches")
eq(scaleCalls, 1, "map world size is read once per map")

local PF = ZC.Pathfinder
PF:ClearMockGrid()
_G.ShortestPathForeverPathData = { [1] = { packed = { grid = {} }, grid = {} } }
PF.costCache = {}
PF.costQueue = {}
PF.costQueued = {}
PF.costQueueHead = 1
PF:TravelCost(1413, 10, 10, 20, 20)
PF:TravelCost(1413, 11, 11, 21, 21)
eq(#PF.costQueue, 2, "two uncached costs enqueue")
ok(PF.costQueueHead == 1, "cost queue starts at the head")

---------------------------------------------------------------------------
-- Core event wiring and unchanged TOC version
---------------------------------------------------------------------------
local core = read("ZoneClearer/Core.lua")
ok(core:find("LEARNED_SPELL_IN_SKILL_LINE", 1, true), "Core registers the Forever learned-spell event")
ok(core:find("TRADE_SKILL_LIST_UPDATE", 1, true), "Core refreshes when the trade skill list updates")
ok(core:find("Loaded v", 1, true) and core:find("GetAddonVersion", 1, true), "Loaded message still reads the addon version")
local toc = read("ZoneClearer/ZoneClearer.toc")
ok(toc:find("## Version: 1.12.0", 1, true), "TOC version stays 1.12.0")

print(string.format("forever_api_opt_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
