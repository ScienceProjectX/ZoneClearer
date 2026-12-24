-- Checklist tabs include Quests, Secrets, and Recipes with live counts.
-- Run from the repo root: lua5.1 tests/checklist_tabs_test.lua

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

local function NewRegion(kind, parent)
    local r = {
        kind = kind, parent = parent, shown = true, enabled = true,
        points = {}, width = 0, height = 0, text = "", scripts = {}, children = {},
    }
    function r:SetSize(w, h) self.width, self.height = w, h end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
    function r:GetHeight() return self.height or 12 end
    function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function r:ClearAllPoints() self.points = {} end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:SetText(t) self.text = t end
    function r:GetText() return self.text end
    function r:SetJustifyH() end
    function r:SetWordWrap() end
    function r:EnableMouse() end
    function r:SetMovable() end
    function r:RegisterForDrag() end
    function r:SetClampedToScreen() end
    function r:SetFrameStrata() end
    function r:SetBackdrop() end
    function r:SetBackdropColor() end
    function r:SetScript(name, fn) self.scripts[name] = fn end
    function r:RegisterForClicks() end
    function r:SetChecked() end
    function r:GetChecked() return false end
    function r:Enable() self.enabled = true end
    function r:Disable() self.enabled = false end
    function r:SetTexture() end
    function r:SetColorTexture() end
    function r:SetScrollChild() end
    function r:CreateFontString()
        local fs = NewRegion("FontString", self)
        self.children[#self.children + 1] = fs
        return fs
    end
    function r:CreateTexture()
        local tx = NewRegion("Texture", self)
        self.children[#self.children + 1] = tx
        return tx
    end
    function r:GetParent() return self.parent end
    function r:StartMoving() end
    function r:StopMovingOrSizing() end
    return r
end

UIParent = NewRegion("Frame")
function CreateFrame(kind, name, parent)
    local f = NewRegion(kind, parent or UIParent)
    f.name = name
    return f
end
GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }
UISpecialFrames = {}
ZoneClearerDB = { recipesMyProfOnly = true, ignoredStops = {} }

local pinned
local ZC = {
    Arrow = { ICONS = { OBJECTIVE = "o", PICKUP = "p", TURNIN = "t", BOOK = "b", SECRET = "s", RECIPE = "r", FLIGHT = "f" } },
    RecipesData = {
        StatusLabel = function(_, status)
            if status == "KNOWN" then return "[Known]" end
            if status == "BAG" then return "[In Bag]" end
            if status == "BANK" then return "[In Bank]" end
            return "Unknown"
        end,
        StatusColor = function(_, status)
            if status == "KNOWN" then return "|cFF77DD77" end
            if status == "BAG" then return "|cFFFFD100" end
            if status == "BANK" then return "|cFF73E6D9" end
            return "|cFFFFE8A3"
        end,
        SourceLabel = function(_, e) return e.source == "DROP" and "Drop" or "Vendor" end,
        BuildStop = function(_, e) return { id = "recipe_" .. e.id, kind = "RECIPE", name = e.name, x = e.x, y = e.y, recipeEntry = e } end,
        StopID = function(_, e) return "recipe_" .. e.id end,
    },
    PinStop = function(_, stop) pinned = stop end,
    ToggleRecipeKnown = function() end,
    ToggleSecretCollected = function() end,
    lastScan = nil,
}
assert(loadfile("ZoneClearer/UI.lua"))("ZoneClearer", ZC)
local UI = ZC.UI
UI:CreateChecklist()

ok(UI.clTabBtns.QUESTS ~= nil, "checklist has a Quests tab")
ok(UI.clTabBtns.SECRETS ~= nil, "checklist has a Secrets tab")
ok(UI.clTabBtns.RECIPES ~= nil, "checklist has a Recipes tab")

local scan = {
    zoneName = "The Barrens",
    questsRemaining = { { questID = 1, name = "Chen's Empty Keg", level = 20, status = "PICKUP" } },
    questsCompleted = { { questID = 2, name = "Raptor Horns", level = 16 } },
    secretsList = { { entry = { id = "book_11", kind = "BOOK", name = "Arcanic Systems Manual", x = 56.3, y = 8.8 }, collected = false } },
    recipesList = {
        {
            entry = {
                id = "d_deviate_delight", name = "Recipe: Savory Deviate Delight", profession = "Cooking",
                skillReq = 85, source = "DROP", sourceName = "Deviate mobs", x = 46.0, y = 36.0, mapID = 1413,
            },
            known = true, status = "BAG", skipped = false, professionMatch = true,
        },
    },
    flightPoints = {},
    outboundStops = {},
}
ZC.lastScan = scan
UI.clTab = "RECIPES"
UI:PopulateChecklist(scan)
ok(UI.clTabBtns.QUESTS:GetText():find("Quests %(2%)") ~= nil, "Quests tab shows a live count")
ok(UI.clTabBtns.SECRETS:GetText():find("Secrets %(1%)") ~= nil, "Secrets tab shows a live count")
ok(UI.clTabBtns.RECIPES:GetText():find("Recipes %(1%)") ~= nil, "Recipes tab shows a live count")

local foundRecipe = false
for i = 1, #UI.clRows do
    local row = UI.clRows[i]
    if row:IsShown() and row.item and row.item.recipeEntry then
        foundRecipe = true
        ok(row.text:GetText():find("Savory Deviate Delight", 1, true), "Recipes tab lists the recipe name")
        ok(row.text:GetText():find("[In Bag]", 1, true), "Recipes tab shows the In Bag status tag")
        ok(row.item.tooltipSub:find("Cooking", 1, true), "Recipes tooltip includes profession")
        ok(row.item.tooltipSub:find("Deviate", 1, true), "Recipes tooltip includes drop source")
        if row.scripts.OnMouseUp then
            row.scripts.OnMouseUp(row, "LeftButton")
        end
    end
end
ok(foundRecipe, "Recipes tab created a recipe row")
ok(pinned ~= nil and pinned.kind == "RECIPE", "left-click focuses the recipe stop")

print(string.format("checklist_tabs_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
