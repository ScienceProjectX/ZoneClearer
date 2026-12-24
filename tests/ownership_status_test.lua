-- Granular recipe/pet ownership: KNOWN beats BAG beats BANK, with bank-cache fallback.
-- Run from the repo root: lua5.1 tests/ownership_status_test.lua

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

ZoneClearerDB = { knownRecipes = {}, knownPets = {}, bankItems = {}, ignoredStops = {} }

local knownSpells, bagCounts, bankCounts, completedQuests = {}, {}, {}, {}
local bankSlots = {}
C_Spell = { IsSpellKnown = function(id) return knownSpells[id] == true end }
C_Item = {
    GetItemCount = function(id, includeBank)
        local n = bagCounts[id] or 0
        if includeBank then n = n + (bankCounts[id] or 0) end
        return n
    end,
}
C_QuestLog = { IsQuestFlaggedCompleted = function(id) return completedQuests[id] == true end }
function UnitFactionGroup() return "Alliance" end
function IsPlayerSpell(id) return knownSpells[id] == true end
BANK_CONTAINER = -1
NUM_BAG_SLOTS = 4
NUM_BANKBAGSLOTS = 6
function GetContainerNumSlots(bag)
    if bag == -1 then return 4 end
    return 0
end
function GetContainerItemID(bag, slot)
    local row = bankSlots[slot]
    return row and row.id or nil
end
function GetContainerItemInfo(bag, slot)
    local row = bankSlots[slot]
    if not row then return nil end
    return "tex", row.count or 1
end

local ZC = {}
assert(loadfile("ZoneClearer/RecipesData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/PetsData.lua"))("ZoneClearer", ZC)
local RD = ZC.RecipesData
local PD = ZC.PetsData
local tasty = RD.BY_ID.q_tasty_lion
local bombay = PD.BY_ID.v_bombay

eq(RD:GetStatus(tasty), "MISSING", "unlearned recipe with no item is missing")
eq(RD:StatusLabel("KNOWN"), "[Known]", "known status label")
eq(RD:StatusLabel("BAG"), "[In Bag]", "bag status label")
eq(RD:StatusLabel("BANK"), "[In Bank]", "bank status label")
eq(RD:StatusColor("BAG"), "|cFFFFD100", "bag status uses warm gold")
eq(RD:StatusColor("BANK"), "|cFF73E6D9", "bank status uses cyan")

bagCounts[3736] = 1
eq(RD:GetStatus(tasty), "BAG", "recipe in bags is In Bag")
eq(RD:IsKnown(tasty), true, "bag recipe still counts as obtained for routing")
eq(RD:IsCachedKnown(tasty), false, "bag recipe is not cached as learned")

bankCounts[3736] = 1
eq(RD:GetStatus(tasty), "BAG", "bag wins over bank when both hold the recipe")

bagCounts[3736] = 0
eq(RD:GetStatus(tasty), "BANK", "bank-only recipe is In Bank")
eq(RD:IsKnown(tasty), true, "bank recipe still counts as obtained for routing")

knownSpells[3399] = true
eq(RD:GetStatus(tasty), "KNOWN", "learned spell wins over a spare bank recipe")
knownSpells[3399] = nil
ZoneClearerDB.knownRecipes = {}

-- Live includeBank count can drop to bags-only after reload. Cached bank count remains.
bankCounts[3736] = 0
ZoneClearerDB.bankItems[3736] = 1
eq(RD:BankCount(3736), 1, "bank cache supplies the count when live bank data is missing")
eq(RD:GetStatus(tasty), "BANK", "cached bank recipe stays In Bank after reload")

-- Opening the bank refreshes the cache from slots.
RD:SetBankOpen(true)
bankSlots = { [1] = { id = 3736, count = 2 } }
bankCounts[3736] = 2
ok(RD:ScanBank(), "bank scan runs while the bank frame is open")
eq(ZoneClearerDB.bankItems[3736], 2, "bank scan stores the slot count")
bankSlots = {}
bankCounts[3736] = 0
RD:ScanBank()
eq(ZoneClearerDB.bankItems[3736], nil, "empty bank slot clears the cached recipe")
RD:SetBankOpen(false)
eq(RD:GetStatus(tasty), "MISSING", "cleared bank cache returns the recipe to missing")

eq(PD:GetStatus(bombay), "MISSING", "unlearned companion starts missing")
bagCounts[8485] = 1
eq(PD:GetStatus(bombay), "BAG", "companion carrier in bags is In Bag")
eq(PD:IsOwned(bombay), true, "bag carrier still counts as obtained")
eq(PD:IsCachedOwned(bombay), false, "bag carrier is not cached as learned")
bagCounts[8485] = 0
ZoneClearerDB.bankItems[8485] = 1
eq(PD:GetStatus(bombay), "BANK", "cached bank carrier is In Bank")
knownSpells[10673] = true
eq(PD:GetStatus(bombay), "KNOWN", "learned companion wins over a spare bank carrier")
eq(PD:StatusLabel("KNOWN"), "[Known]", "pet known status label")
eq(PD:StatusLabel("BANK"), "[In Bank]", "pet bank status label")

print(string.format("ownership_status_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
