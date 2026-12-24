-- Tracker button widths, empty progress bars, and checklist tab labels.
-- Run from the repo root: lua5.1 tests/ui_layout_test.lua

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
        value = 0, color = nil,
    }
    function r:SetSize(w, h) self.width, self.height = w, h end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
    function r:GetHeight() return (self.height and self.height > 0) and self.height or 12 end
    function r:GetWidth() return self.width or 140 end
    function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function r:ClearAllPoints() self.points = {} end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:SetText(t) self.text = t end
    function r:GetText() return self.text end
    function r:SetJustifyH() end
    function r:SetWordWrap() end
    function r:SetMaxLines() end
    function r:EnableMouse() end
    function r:SetMovable() end
    function r:RegisterForDrag() end
    function r:SetClampedToScreen() end
    function r:SetFrameStrata() end
    function r:SetBackdrop() end
    function r:SetBackdropColor() end
    function r:SetBackdropBorderColor() end
    function r:SetScript(name, fn) self.scripts[name] = fn end
    function r:RegisterForClicks() end
    function r:SetChecked(v) self.checked = v and true or false end
    function r:GetChecked() return self.checked == true end
    function r:Enable() self.enabled = true end
    function r:Disable() self.enabled = false end
    function r:SetTexture() end
    function r:SetColorTexture() end
    function r:SetScrollChild() end
    function r:SetAllPoints() end
    function r:SetStatusBarTexture() end
    function r:SetStatusBarColor(r0, g, b, a) self.color = { r0, g, b, a } end
    function r:SetMinMaxValues() end
    function r:SetValue(v) self.value = v end
    function r:GetValue() return self.value end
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
    function r:GetFrameLevel() return 1 end
    function r:StartMoving() end
    function r:StopMovingOrSizing() end
    function r:GetPoint() return "TOPRIGHT", nil, "TOPRIGHT", -36, -150 end
    function r:GetLeft() return 40 end
    function r:GetRight() return 400 end
    function r:GetTop() return 800 end
    function r:GetBottom() return 800 - (self.height or 0) end
    return r
end

UIParent = NewRegion("Frame")
UIParent:SetSize(1920, 1080)
function UIParent:GetWidth() return 1920 end
function CreateFrame(kind, name, parent)
    local f = NewRegion(kind, parent or UIParent)
    f.name = name
    return f
end
GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }
function GetTime() return 1 end
UISpecialFrames = {}
ZoneClearerDB = {
    includeSecrets = true, includeRecipes = true, includePets = true, includeTrainers = false,
    ignoredStops = {},
}

local ZC = {
    Arrow = { ICONS = { OBJECTIVE = "o", PICKUP = "p", TURNIN = "t", BOOK = "b", SECRET = "s", RECIPE = "r", PET = "pet", TRAINER = "tr", FLIGHT = "f" } },
    RecipesData = { PROFESSIONS = {}, PlayerHasProfession = function() return false end, SourceLabel = function() return "Vendor" end },
    PetsData = { SourceLabel = function() return "Vendor" end },
    TrainersData = {},
    Refresh = function() end,
    ToggleArrow = function() end,
    LockToCurrentZone = function() end,
    SkipStop = function() end,
    PinStop = function() end,
    RestoreSkipped = function() end,
    SetSyncGroup = function() end,
    SetTargetZone = function() end,
}
assert(loadfile("ZoneClearer/UI.lua"))("ZoneClearer", ZC)
local UI = ZC.UI
UI:CreateTracker()

ok(UI.zoneBtn:GetWidth() > UI.hereBtn:GetWidth(), "Set Zone is wider than Here")
ok(UI.listBtn:GetWidth() > UI.arrowBtn:GetWidth(), "Checklist is wider than Arrow")
ok(UI.zoneBtn:GetWidth() >= 68, "Set Zone has room for its label")
ok(UI.listBtn:GetWidth() >= 78, "Checklist has room for its label")
local contentW = UI.tracker:GetWidth() - 28
local used = UI.zoneBtn:GetWidth() + UI.hereBtn:GetWidth() + UI.listBtn:GetWidth() + UI.arrowBtn:GetWidth() + UI.filtersBtn:GetWidth() + 16
ok(used <= contentW + 0.1, "header buttons fit inside the tracker with gaps")

UI:CreateChecklist()
ok(UI.clTabBtns.PETS ~= nil, "checklist has a Pets tab")
ok(UI.clTabBtns.TRAINERS ~= nil, "checklist has a Trainers tab")
ok(UI.clTabBtns.PETS:GetWidth() >= 70, "Pets tab is wide enough for its label")
ok(UI.clTabBtns.TRAINERS:GetWidth() >= 88, "Trainers tab is wide enough for its label")

local scan = {
    zoneName = "Orgrimmar",
    dbReady = true,
    slotInfo = { current = 24, max = 40 },
    stats = {
        questsDone = 19, questsTotal = 28,
        secretsDone = 1, secretsTotal = 1,
        recipesDone = 0, recipesTotal = 0,
        petsDone = 0, petsTotal = 0,
        trainersDone = 0, trainersTotal = 0,
    },
}
UI:UpdateTracker(scan, {}, {})
eq(UI.recipeBar:GetValue(), 0, "empty recipe bar is 0% filled")
eq(UI.recipeBar.text:GetText(), "Recipes: None in this zone", "empty recipe bar keeps the none-in-zone label")
ok(UI.recipeBar.color and UI.recipeBar.color[1] < 0.4, "empty recipe bar uses a muted color")
eq(UI.petBar:GetValue(), 0, "empty pet bar is 0% filled")
ok(UI.questBar.holder.scripts.OnClick ~= nil, "Quests bar is clickable")
ok(UI.recipeBar.holder.scripts.OnClick ~= nil, "Recipes bar is clickable")
ZoneClearerDB.includeRecipes = false
UI:UpdateTracker(scan, {}, {})
eq(UI.recipeBar.holder:IsShown(), false, "Recipes bar hides when Recipes routing is off")
eq(UI.trainerBar.holder:IsShown(), false, "Trainers bar stays hidden while Profession Trainers is off")
eq(UI.petBar.holder:IsShown(), true, "Pets bar stays visible when Pets routing is on")
ZoneClearerDB.includeRecipes = true
UI:UpdateTracker(scan, {}, {})
eq(UI.recipeBar.holder:IsShown(), true, "Recipes bar returns when Recipes routing is turned back on")
ok(UI.filtersFrame:GetHeight() >= 560, "Filters panel is tall enough for pet and trainer toggles")
ok(UI.fPets ~= nil and UI.fTrainers ~= nil, "Filters panel has Companions and Profession Trainers toggles")

print(string.format("ui_layout_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
