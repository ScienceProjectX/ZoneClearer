-- Collapsed and expanded tracker height must keep every visible bar inside the frame.
-- Run from the repo root: lua5.1 tests/collapsed_tracker_layout_test.lua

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
    function r:GetHeight()
        if self.height and self.height > 0 then return self.height end
        if self.kind == "FontString" then return 12 end
        if self.kind == "Texture" then return 1 end
        return self.height or 0
    end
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

    local function parsePoint(region, args)
        local point = args[1]
        local rel, relPoint, x, y
        if type(args[2]) == "table" then
            rel = args[2]
            if type(args[3]) == "string" then
                relPoint, x, y = args[3], args[4] or 0, args[5] or 0
            else
                relPoint, x, y = point, args[3] or 0, args[4] or 0
            end
        elseif type(args[2]) == "number" then
            rel = region.parent
            relPoint, x, y = point, args[2], args[3] or 0
        else
            rel = region.parent
            relPoint, x, y = point, 0, 0
        end
        return point, rel, relPoint, x or 0, y or 0
    end

    local function edgeY(region, edge)
        local top, bottom = region:GetTop(), region:GetBottom()
        if not top or not bottom then return nil end
        if edge and edge:find("TOP", 1, true) then return top end
        if edge and edge:find("BOTTOM", 1, true) then return bottom end
        return (top + bottom) / 2
    end

    function r:GetTop()
        if self._resolving then return nil end
        self._resolving = true
        local top
        if #self.points == 0 then
            top = (self.parent and self.parent.GetTop and self.parent:GetTop()) or 1000
        else
            for i = 1, #self.points do
                local point, rel, relPoint, _, y = parsePoint(self, self.points[i])
                if rel and rel.GetTop then
                    local relY = edgeY(rel, relPoint)
                    if relY then
                        local selfY = relY + y
                        local h = self:GetHeight()
                        if point:find("TOP", 1, true) then
                            top = selfY
                            break
                        elseif point:find("BOTTOM", 1, true) then
                            top = selfY + h
                            break
                        else
                            top = selfY + h / 2
                            break
                        end
                    end
                end
            end
        end
        self._resolving = nil
        return top
    end

    function r:GetBottom()
        local top = self:GetTop()
        if not top then return nil end
        return top - self:GetHeight()
    end
    return r
end

UIParent = NewRegion("Frame")
UIParent:SetSize(1920, 1080)
function UIParent:GetWidth() return 1920 end
function UIParent:GetTop() return 1080 end
function UIParent:GetBottom() return 0 end

function CreateFrame()
    local f = { scripts = {}, events = {} }
    function f:RegisterEvent(ev) self.events[ev] = true end
    function f:SetScript(name, fn) self.scripts[name] = fn end
    function f:Hide() end
    function f:Show() end
    function f:IsShown() return true end
    return f
end
C_Timer = { After = function() end }
function GetTime() return 1 end
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function() end }

ZoneClearerDB = {
    includeQuests = true,
    includeSecrets = true,
    includeRecipes = true,
    includePets = true,
    includeTrainers = false,
    includeGray = true,
    includeGroup = false,
    includeDungeons = false,
    noBreadcrumbs = true,
    includeFlights = true,
    showTrail = true,
    syncGroup = true,
    collapsed = false,
    ignoredStops = {},
}

local ZC = {}
assert(loadfile("ZoneClearer/Core.lua"))("ZoneClearer", ZC)
ZC.QuestData = { Init = function() end }
ZC.Arrow = {
    Create = function() end,
    RestorePosition = function() end,
    ICONS = { OBJECTIVE = "o", PICKUP = "p", TURNIN = "t", BOOK = "b", SECRET = "s", RECIPE = "r", PET = "pet", TRAINER = "tr", FLIGHT = "f" },
}
ZC.RecipesData = { PROFESSIONS = {}, PlayerHasProfession = function() return false end, SourceLabel = function() return "Vendor" end }
ZC.PetsData = { SourceLabel = function() return "Vendor" end }
ZC.TrainersData = {}

function CreateFrame(kind, name, parent)
    local f = NewRegion(kind, parent or UIParent)
    f.name = name
    if parent and parent.children then parent.children[#parent.children + 1] = f end
    return f
end
GameTooltip = {
    SetOwner = function() end,
    AddLine = function() end,
    Show = function() end,
    Hide = function() end,
}
UISpecialFrames = {}

assert(loadfile("ZoneClearer/UI.lua"))("ZoneClearer", ZC)
local UI = ZC.UI
ZC.Refresh = function()
    UI:UpdateTracker(ZC._scan, ZC._route or {}, {})
end

local scan = {
    zoneName = "The Barrens",
    dbReady = true,
    slotInfo = { current = 24, max = 40 },
    partyStatus = "|cFF7FB4FFParty Sync:|r standby (not in party)",
    stats = {
        questsDone = 19, questsTotal = 28,
        secretsDone = 1, secretsTotal = 1,
        recipesDone = 0, recipesTotal = 0,
        petsDone = 0, petsTotal = 0,
        trainersDone = 0, trainersTotal = 2,
    },
    outboundStops = {
        { id = "ob1", name = "Stonetalon Mountains", destZoneName = "Stonetalon Mountains", kind = "PICKUP" },
    },
}
local route = {
    { id = "s1", kind = "RECIPE", name = "Recipe: Tasty Lion Steak", distYards = 2846 },
    { id = "s2", kind = "OBJECTIVE", name = "The Runed Scroll", distYards = 5386 },
}
ZC._scan, ZC._route = scan, route

local CATEGORY_KEYS = { "includeQuests", "includeSecrets", "includeRecipes", "includePets", "includeTrainers" }
local BAR_KEYS = { "questBar", "secretBar", "recipeBar", "petBar", "trainerBar" }

local function setVisibleBars(n)
    for i = 1, #CATEGORY_KEYS do
        ZoneClearerDB[CATEGORY_KEYS[i]] = i <= n
    end
end

local function visibleWidgets()
    local widgets = {}
    for i = 1, #BAR_KEYS do
        local bar = UI[BAR_KEYS[i]]
        if bar and bar.holder and bar.holder:IsShown() then
            widgets[#widgets + 1] = bar.holder
        end
    end
    if UI.noCategoriesNote and UI.noCategoriesNote:IsShown() then
        widgets[#widgets + 1] = UI.noCategoriesNote
    end
    return widgets
end

local function assertInsideFrame(label)
    local tracker = UI.tracker
    local top, bottom = tracker:GetTop(), tracker:GetBottom()
    ok(type(top) == "number" and type(bottom) == "number" and top > bottom, label .. " tracker has a measurable frame")
    ok(UI.titleText:GetTop() <= top and UI.titleText:GetBottom() >= bottom, label .. " title stays inside the frame")
    local widgets = visibleWidgets()
    ok(#widgets > 0, label .. " has a visible bar stack or all-off note")
    for i = 1, #widgets do
        local w = widgets[i]
        ok(w:GetTop() <= top, label .. " widget " .. i .. " top stays inside the frame")
        ok(w:GetBottom() >= bottom, label .. " widget " .. i .. " bottom stays inside the frame")
        ok(w:GetBottom() > bottom, label .. " widget " .. i .. " sits strictly above the bottom border")
    end
end

UI:CreateTracker()
UI.tracker:Show()

local collapsedHeights = {}
local expandedHeights = {}

for n = 0, 5 do
    setVisibleBars(n)
    ZoneClearerDB.collapsed = false
    UI:UpdateTracker(scan, route, {})
    eq(UI.VisibleCategoryBarCount(), n, "expanded mix reports " .. n .. " visible bars")
    if n == 0 then
        eq(UI.noCategoriesNote:IsShown(), true, "expanded all-off note is shown")
        eq(UI:ProgressAnchor(), UI.noCategoriesNote, "expanded progress anchor uses the all-off note")
    else
        eq(UI.noCategoriesNote:IsShown(), false, "expanded all-off note stays hidden with " .. n .. " bars")
        eq(UI.questBar.holder.points[1][2], UI.zoneBtn, "expanded first bar anchors under the header buttons with " .. n .. " bars")
    end
    assertInsideFrame("expanded " .. n .. " bars")
    expandedHeights[n] = UI.tracker:GetHeight()
    if n > 1 then
        ok(expandedHeights[n] > expandedHeights[n - 1], "expanded tracker grows from " .. (n - 1) .. " to " .. n .. " bars")
    end

    ZoneClearerDB.collapsed = true
    UI:ApplyCollapsed()
    eq(UI.collapseBtn:GetText(), "+", "collapse button shows + with " .. n .. " bars")
    eq(UI.zoneBtn:IsShown(), false, "header buttons hide while collapsed with " .. n .. " bars")
    if n == 0 then
        eq(UI.noCategoriesNote:IsShown(), true, "collapsed all-off note is shown")
        eq(UI.noCategoriesNote.points[1][2], UI.titleText, "collapsed all-off note anchors under the title")
        local gap = UI.titleText:GetBottom() - UI.noCategoriesNote:GetTop()
        ok(gap >= 4 and gap <= 12, "collapsed all-off note sits tightly under the title")
    else
        local first = visibleWidgets()[1]
        eq(first.points[1][2], UI.titleText, "collapsed first bar anchors under the title with " .. n .. " bars")
        local gap = UI.titleText:GetBottom() - first:GetTop()
        ok(gap >= 4 and gap <= 12, "collapsed first bar sits tightly under the title with " .. n .. " bars")
        ok(first:GetTop() > UI.zoneBtn:GetBottom(), "collapsed first bar is not left at the expanded header offset with " .. n .. " bars")
    end
    assertInsideFrame("collapsed " .. n .. " bars")
    collapsedHeights[n] = UI.tracker:GetHeight()
    ok(collapsedHeights[n] < expandedHeights[n], "collapsed tracker is shorter than expanded with " .. n .. " bars")
    if n > 1 then
        ok(collapsedHeights[n] > collapsedHeights[n - 1], "collapsed tracker grows from " .. (n - 1) .. " to " .. n .. " bars")
    end

    ZoneClearerDB.collapsed = false
    UI:ApplyCollapsed()
    eq(UI.collapseBtn:GetText(), "-", "expanding restores the collapse button with " .. n .. " bars")
    eq(UI.zoneBtn:IsShown(), true, "header buttons return after expanding with " .. n .. " bars")
    if n > 0 then
        eq(UI.questBar.holder.points[1][2], UI.zoneBtn, "expanding re-anchors the first bar under the header buttons with " .. n .. " bars")
    end
    assertInsideFrame("re-expanded " .. n .. " bars")
end

-- Toggle a category while collapsed: Pets must stay inside after the stack shrinks or grows.
setVisibleBars(4)
ZoneClearerDB.collapsed = true
UI:UpdateTracker(scan, route, {})
eq(UI.petBar.holder:IsShown(), true, "collapsed four-bar mix shows Pets")
assertInsideFrame("collapsed four-bar mix before toggle")
local heightWithPets = UI.tracker:GetHeight()
UI.petBar.holder.scripts.OnClick(UI.petBar.holder, "LeftButton")
eq(ZC:IsCategoryOn("pets"), false, "left-click hides Pets while collapsed")
eq(UI.petBar.holder:IsShown(), false, "Pets bar hides while collapsed")
eq(UI.VisibleCategoryBarCount(), 3, "collapsed mix drops to three bars after hiding Pets")
ok(UI.tracker:GetHeight() < heightWithPets, "collapsed tracker shrinks after hiding Pets")
assertInsideFrame("collapsed after hiding Pets")

ZoneClearerDB.includePets = true
UI:UpdateTracker(scan, route, {})
eq(UI.petBar.holder:IsShown(), true, "turning Pets back on restores the collapsed Pets bar")
eq(UI.VisibleCategoryBarCount(), 4, "collapsed mix returns to four bars")
assertInsideFrame("collapsed after restoring Pets")

-- Filters & Settings can turn a category off; collapsing afterwards still fits the stack.
ZoneClearerDB.collapsed = false
UI:ApplyCollapsed()
UI:ToggleFilters()
eq(UI.filtersFrame:IsShown(), true, "Filters panel opens for a collapsed-layout recheck")
UI.fRecipes:SetChecked(false)
UI.fRecipes.scripts.OnClick(UI.fRecipes)
eq(UI.recipeBar.holder:IsShown(), false, "unchecking Recipes in Filters hides the Recipes bar")
ZoneClearerDB.collapsed = true
UI:ApplyCollapsed()
eq(UI.VisibleCategoryBarCount(), 3, "collapsed mix drops Recipes after the Filters toggle")
assertInsideFrame("collapsed after Filters hides Recipes")
ZoneClearerDB.collapsed = false
UI:ApplyCollapsed()
UI.fRecipes:SetChecked(true)
UI.fRecipes.scripts.OnClick(UI.fRecipes)
eq(UI.recipeBar.holder:IsShown(), true, "checking Recipes in Filters restores the Recipes bar")
assertInsideFrame("expanded after Filters restores Recipes")

-- Zone change while collapsed recomputes the same four-bar stack.
scan.zoneName = "Orgrimmar"
UI:UpdateTracker(scan, route, {})
eq(UI.zoneText:GetText():find("Orgrimmar", 1, true) ~= nil or UI.zoneText:IsShown() == false, true, "zone change updates tracker state while collapsed")
assertInsideFrame("collapsed after zone change")

-- Reload while collapsed: CreateTracker must size from the title row immediately.
local reloadZC = {
    Arrow = ZC.Arrow,
    RecipesData = ZC.RecipesData,
    PetsData = ZC.PetsData,
    TrainersData = ZC.TrainersData,
    Refresh = function() end,
    IsCategoryOn = function(_, cat) return ZC:IsCategoryOn(cat) end,
}
ZoneClearerDB.collapsed = true
setVisibleBars(5)
assert(loadfile("ZoneClearer/UI.lua"))("ZoneClearer", reloadZC)
reloadZC.UI:CreateTracker()
reloadZC.UI.tracker:Show()
eq(reloadZC.UI.collapseBtn:GetText(), "+", "reload while collapsed restores the + button")
eq(reloadZC.UI.questBar.holder.points[1][2], reloadZC.UI.titleText, "reload while collapsed anchors bars under the title")
eq(reloadZC.UI.trainerBar.holder:IsShown(), true, "reload while collapsed keeps Trainers visible")
local reloadTop, reloadBottom = reloadZC.UI.tracker:GetTop(), reloadZC.UI.tracker:GetBottom()
ok(reloadZC.UI.trainerBar.holder:GetBottom() > reloadBottom, "reload while collapsed keeps Trainers inside the frame")
ok(reloadZC.UI.questBar.holder:GetTop() <= reloadTop, "reload while collapsed keeps Quests inside the frame")
local reloadGap = reloadZC.UI.titleText:GetBottom() - reloadZC.UI.questBar.holder:GetTop()
ok(reloadGap >= 4 and reloadGap <= 12, "reload while collapsed keeps a tight title-to-bar gap")

print(string.format("collapsed_tracker_layout_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
