-- Bank stop hover lists the waiting recipes and pets.
-- Run from the repo root: lua5.1 tests/bank_tooltip_11514_test.lua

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

local playerName = "Shaun"
function UnitName() return playerName end
function GetRealmName() return "Forever" end
function UnitFactionGroup() return "Horde" end

local knownSpells, bagCounts, bankCounts = {}, {}, {}
C_Spell = { IsSpellKnown = function(id) return knownSpells[id] == true end }
C_Item = {
    GetItemCount = function(id, includeBank)
        local n = bagCounts[id] or 0
        if includeBank then n = n + (bankCounts[id] or 0) end
        return n
    end,
}
function IsPlayerSpell(id) return knownSpells[id] == true end
BANK_CONTAINER = -1
NUM_BAG_SLOTS = 4
NUM_BANKBAGSLOTS = 6
local bankSlots = {}
function GetContainerNumSlots(bag)
    if bag == -1 then return 8 end
    return 0
end
function GetContainerItemID(_, slot)
    local row = bankSlots[slot]
    return row and row.id or nil
end
function GetContainerItemInfo(_, slot)
    local row = bankSlots[slot]
    if not row then return nil end
    return "tex", row.count or 1
end

local loadedItems = {}
local requested = {}
function GetItemInfo(id)
    local row = loadedItems[id]
    if not row then return nil end
    return row.name, "item:" .. id, row.quality or 1, 1, 1, "Recipe", "Recipe", 1, "", row.icon or 134939
end
C_Item.GetItemInfo = GetItemInfo
C_Item.GetItemIconByID = function(id)
    local row = loadedItems[id]
    return row and row.icon or nil
end
C_Item.RequestLoadItemDataByID = function(id) requested[id] = true end

function GetProfessions() return 1 end
function GetProfessionInfo() return "Alchemy", nil, 40 end

ZoneClearerDB = { knownRecipes = {}, knownPets = {}, bankItems = {}, ignoredStops = {} }

local tipLines = {}
GameTooltip = {
    lines = tipLines,
    AddLine = function(_, text) tipLines[#tipLines + 1] = text end,
    IsShown = function() return true end,
}

local ZC = {}
assert(loadfile("ZoneClearer/RecipesData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/PetsData.lua"))("ZoneClearer", ZC)
local RD = ZC.RecipesData
local PD = ZC.PetsData

local rage = RD.BY_ID.v_rage_ranik
local lion = RD.BY_ID.v_lion_zargh
local bombay = PD.BY_ID.v_bombay

bankCounts[rage.itemID] = 1
bankCounts[lion.itemID] = 2
local twoRecipes = RD:CollectBankItems({
    { entry = rage, status = "BANK", skipped = false },
    { entry = lion, status = "BANK", skipped = false },
}, {})
eq(#twoRecipes, 2, "two bank recipes stay on the list")
eq(twoRecipes[1].name, rage.name, "first recipe keeps the addon name")
eq(twoRecipes[2].qty, 2, "quantity comes from the bank count")

bankCounts[bombay.itemID] = 1
local recipeAndPet = RD:CollectBankItems({
    { entry = rage, status = "BANK", skipped = false },
}, {
    { entry = bombay, status = "BANK", skipped = false },
})
eq(#recipeAndPet, 2, "a recipe plus a pet both count")
eq(recipeAndPet[2].kind, "pet", "the pet is marked as a pet")

local skipped = RD:CollectBankItems({
    { entry = rage, status = "BANK", skipped = false },
    { entry = lion, status = "BANK", skipped = true },
}, {})
eq(#skipped, 1, "a skipped recipe is left off the bank list")
eq(skipped[1].entry.id, rage.id, "the unskipped recipe remains")

local many = {}
for i = 1, #RD.ENTRIES do
    local e = RD.ENTRIES[i]
    if e.itemID then
        bankCounts[e.itemID] = 1
        many[#many + 1] = { entry = e, status = "BANK", skipped = false }
        if #many >= 10 then break end
    end
end
local manyItems = RD:CollectBankItems(many, {})
eq(#manyItems, 10, "ten bank recipes stay on the collected list")
tipLines = {}
GameTooltip.lines = tipLines
RD:AddBankTooltip({ kind = "BANK", bankItems = manyItems, bankFromLastVisit = false })
local more = false
for i = 1, #tipLines do
    if tipLines[i] == "+2 more" then more = true end
end
ok(more, "more than eight items ends with +N more")
eq(#tipLines, 9, "tooltip shows eight items plus the more line")

loadedItems[rage.itemID] = nil
requested[rage.itemID] = nil
local fallbackName = RD:ItemInfo(rage.itemID, rage.name)
eq(fallbackName, rage.name, "unloaded item uses the addon name")
ok(requested[rage.itemID], "unloaded item is requested from the client")
ok(not tostring(fallbackName):match("^%d+$"), "fallback is never a raw item number")
loadedItems[rage.itemID] = { name = "Recipe: Rage Potion", quality = 1, icon = 134939 }
local loadedName = RD:ItemInfo(rage.itemID, rage.name)
eq(loadedName, "Recipe: Rage Potion", "loaded item uses the client name")

local reason = RD:BankItemReason({ kind = "recipe", entry = rage })
ok(reason:find("Alchemy", 1, true), "recipe reason names the profession")
ok(reason:find("Needs Alchemy 60", 1, true), "low skill is called out")
eq(RD:BankItemReason({ kind = "pet", entry = bombay }), "Pet", "pet reason says Pet")

-- Saved bank data is per character because ZoneClearerDB is saved per character.
playerName = "Shaun"
local shaunDB = ZoneClearerDB
shaunDB.bankItems[rage.itemID] = 1
eq(RD:BankCount(rage.itemID), 1, "this character still sees their cached bank recipe")
ZoneClearerDB = { knownRecipes = {}, knownPets = {}, bankItems = {}, ignoredStops = {} }
playerName = "Alt"
bankCounts[rage.itemID] = 0
eq(RD:BankCount(rage.itemID), 0, "another character does not inherit the first bank cache")
ZoneClearerDB = shaunDB
playerName = "Shaun"
eq(RD:BankCount(rage.itemID), 1, "returning to the first character restores that bank cache")

RD:SetBankOpen(true)
bankSlots = { [1] = { id = rage.itemID, count = 1 }, [2] = { id = lion.itemID, count = 1 } }
bankCounts[rage.itemID] = 1
bankCounts[lion.itemID] = 1
ok(RD:ScanBank(), "bank scan stores the current visit")
bankSlots = { [2] = { id = lion.itemID, count = 1 } }
bankCounts[rage.itemID] = 0
RD:ScanBank()
eq(ZoneClearerDB.bankItems[rage.itemID], nil, "an item taken out of the bank clears after the next visit")
eq(RD:BankCount(lion.itemID), 1, "items still in the bank remain")
RD:SetBankOpen(false)

tipLines = {}
RD:AddBankTooltip({
    kind = "BANK",
    bankFromLastVisit = true,
    bankItems = {
        { kind = "recipe", entry = rage, itemID = rage.itemID, name = rage.name, qty = 1 },
        { kind = "recipe", entry = lion, itemID = lion.itemID, name = lion.name, qty = 2 },
    },
})
ok(tipLines[1] == "As of your last bank visit", "cached bank list says it is from the last visit")
ok(tipLines[2] and tipLines[2]:find(rage.name, 1, true), "tooltip names the first recipe")
ok(tipLines[3] and tipLines[3]:find("x2", 1, true), "quantity appears when more than one")

local quest = assert(io.open("ZoneClearer/QuestData.lua", "r")):read("*a")
ok(quest:find("bankItems = bankItems", 1, true), "bank stop keeps the item list")
local ui = assert(io.open("ZoneClearer/UI.lua", "r")):read("*a")
ok(ui:find("AddBankTooltip", 1, true), "tracker row uses the shared bank tooltip")
local arrow = assert(io.open("ZoneClearer/Arrow.lua", "r")):read("*a")
ok(arrow:find("AddBankTooltip", 1, true), "arrow uses the shared bank tooltip")
ok(arrow:find("Right-click: Skip this stop | Drag: Move", 1, true), "arrow skip and drag hint stays")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
ok(toc:find("SavedVariablesPerCharacter: ZoneClearerDB", 1, true), "bank cache lives in per-character saved data")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.19", 1, true), "CHANGELOG has a 1.15.19 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("bank_tooltip_11514_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
