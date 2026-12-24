-- Slim tracker, pop-out Filters panel, and SavedVariables default migration.
-- Run from the repo root: lua5.1 tests/filters_panel_ui_test.lua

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
    function r:SetAllPoints() end
    function r:SetStatusBarTexture() end
    function r:SetStatusBarColor() end
    function r:SetMinMaxValues() end
    function r:SetValue() end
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
    function r:GetLeft() return self._left or 1600 end
    function r:GetRight() return self._right or 1920 end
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
    if parent and parent.children then parent.children[#parent.children + 1] = f end
    return f
end
GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }
function GetTime() return 1 end
UISpecialFrames = {}

ZoneClearerDB = {
    syncGroup = false, collapsed = false, includeSecrets = true, includeGray = true,
    includeGroup = false, includeDungeons = false, noBreadcrumbs = true, includeFlights = true,
    includeRecipes = true, recipesVendor = true, recipesDrops = true, recipesQuests = true,
    recipesMyProfOnly = true, showTrail = true, ignoredStops = {},
}

local ZC = {
    Arrow = { ICONS = { OBJECTIVE = "icon", PICKUP = "icon", TURNIN = "icon", FLIGHT = "icon", BOOK = "icon", SECRET = "icon", RECIPE = "icon" } },
    RecipesData = { PROFESSIONS = {}, PlayerHasProfession = function() return false end, SourceLabel = function() return "Vendor" end },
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
UI.tracker:Show()

ok(UI.filtersBtn ~= nil, "tracker has a Filters button")
eq(UI.cbSecrets, nil, "Books/Secrets checkbox is not on the main tracker")
eq(UI.cbGray, nil, "Gray checkbox is not on the main tracker")
eq(UI.cbTrail, nil, "Map Trail checkbox is not on the main tracker")
ok(UI.recipeBar ~= nil, "tracker has a Recipes progress bar")
ok(UI.filtersFrame ~= nil, "Filters panel is created with the tracker")
eq(UI.filtersFrame:IsShown(), false, "Filters panel starts closed")
eq(UI.filtersFrame.name, "ZoneClearerFiltersFrame", "Filters panel uses a ZoneClearer frame name")

UI:ToggleFilters()
eq(UI.filtersFrame:IsShown(), true, "Filters button opens the panel")
ok(UI.filtersBtn:GetText():find("Filters", 1, true), "Filters button shows an open indicator")
ok(UI.fGray ~= nil and UI.fRecipes ~= nil and UI.fTrail ~= nil, "Filters panel has quest, recipe, and trail toggles")
eq(UI.fRecipes:GetChecked(), true, "Zone-Unique Recipes defaults on")
ok(UI.fQuests ~= nil, "Filters panel has a top-level Quests toggle")
eq(UI.fQuests:GetChecked(), true, "Quests toggle defaults on")
ok(UI.fRecipesProf ~= nil and UI.fRecipesProf:GetText():find("My Professions", 1, true), "Recipes profession selector defaults to My Professions")
ok(UI.fTrainersProf ~= nil and UI.fTrainersProf:GetText():find("My Professions", 1, true), "Trainers profession selector defaults to My Professions")

-- Tracker on the right edge should flip the panel to the left.
UI.tracker._left = 1700
UI.tracker._right = 1910
ZoneClearerDB.filtersPos = nil
UI:AnchorFilters()
eq(UI.filtersFrame.points[1][1], "TOPRIGHT", "Filters panel flips left when the tracker is against the right edge")
eq(UI.filtersFrame.points[1][2], UI.tracker, "flipped panel anchors to the tracker")

UI.tracker._left = 40
UI.tracker._right = 360
UI:AnchorFilters()
eq(UI.filtersFrame.points[1][1], "TOPLEFT", "Filters panel opens to the right when there is room")

UI:ToggleFilters()
eq(UI.filtersFrame:IsShown(), false, "Filters button closes the panel")

-- Existing saved DBs without recipe keys still get defaults from Core.ApplyDefaults.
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
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function() end }
local ZC2 = {}
assert(loadfile("ZoneClearer/Core.lua"))("ZoneClearer", ZC2)
ZC2.QuestData = { Init = function() end }
ZC2.Arrow = { Create = function() end, RestorePosition = function() end }
ZC2.UI = { CreateTracker = function() end, RestorePosition = function() end, tracker = { Hide = function() end } }
ZoneClearerDB = { includeSecrets = true, showTrail = true }
handlers.OnEvent(nil, "ADDON_LOADED", "ZoneClearer")
eq(ZoneClearerDB.includeRecipes, true, "existing DB migrates includeRecipes default")
eq(ZoneClearerDB.recipesVendor, true, "existing DB migrates recipesVendor default")
eq(ZoneClearerDB.recipesDrops, true, "existing DB migrates recipesDrops default")
eq(ZoneClearerDB.recipesQuests, true, "existing DB migrates recipesQuests default")
eq(ZoneClearerDB.recipesMyProfOnly, true, "existing DB migrates recipesMyProfOnly default")
eq(ZoneClearerDB.includeQuests, true, "existing DB migrates includeQuests default")
eq(ZoneClearerDB.recipesProfession, "mine", "existing DB migrates recipesProfession to My Professions")
ok(type(ZoneClearerDB.knownRecipes) == "table", "existing DB migrates knownRecipes cache")

print(string.format("filters_panel_ui_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
