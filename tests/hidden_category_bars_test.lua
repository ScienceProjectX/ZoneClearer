-- Hidden category bars, tracker reflow, all-off fallback, and solo/restore.
-- Run from the repo root: lua5.1 tests/hidden_category_bars_test.lua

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

local coreHandlers = {}
function CreateFrame()
    local f = { scripts = {}, events = {} }
    function f:RegisterEvent(ev) self.events[ev] = true end
    function f:SetScript(name, fn)
        self.scripts[name] = fn
        if name == "OnEvent" then coreHandlers.OnEvent = fn end
    end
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
local tipLines = {}
GameTooltip = {
    SetOwner = function() end,
    AddLine = function(_, text) tipLines[#tipLines + 1] = text end,
    Show = function() end,
    Hide = function() end,
}
UISpecialFrames = {}

assert(loadfile("ZoneClearer/UI.lua"))("ZoneClearer", ZC)
local UI = ZC.UI
ZC.Refresh = function()
    UI:UpdateTracker(ZC._scan, ZC._route or {}, {})
end

UI:CreateTracker()
UI.tracker:Show()

local scan = {
    zoneName = "The Barrens",
    dbReady = true,
    slotInfo = { current = 24, max = 40 },
    partyStatus = "|cFF7FB4FFParty Sync:|r standby (not in party)",
    stats = {
        questsDone = 93, questsTotal = 95,
        secretsDone = 4, secretsTotal = 4,
        recipesDone = 4, recipesTotal = 5,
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

local function firstAnchor(region)
    local p = region and region.points and region.points[1]
    if not p then return nil, nil end
    return p[2], p[3]
end

UI:UpdateTracker(scan, route, {})

eq(UI.VisibleCategoryBarCount(), 4, "default mix shows four category bars")
eq(UI.questBar.holder:IsShown(), true, "Quests bar is visible when Quests is on")
eq(UI.secretBar.holder:IsShown(), true, "Books & Secrets bar is visible when that category is on")
eq(UI.recipeBar.holder:IsShown(), true, "Recipes bar is visible when Recipes is on")
eq(UI.petBar.holder:IsShown(), true, "Pets bar is visible when Pets is on")
eq(UI.trainerBar.holder:IsShown(), false, "Trainers bar is hidden while Profession Trainers is off")
eq(UI.noCategoriesNote:IsShown(), false, "all-off note stays hidden while any category is on")
eq(UI.questBar.holder.points[1][2], UI.zoneBtn, "first visible bar anchors under the header buttons")
eq(UI.secretBar.holder.points[1][2], UI.questBar.holder, "Books & Secrets packs under Quests")
eq(UI.recipeBar.holder.points[1][2], UI.secretBar.holder, "Recipes packs under Books & Secrets")
eq(UI.petBar.holder.points[1][2], UI.recipeBar.holder, "Pets packs under Recipes")
eq(UI:ProgressAnchor(), UI.petBar.holder, "progress anchor is the last visible bar")
eq(firstAnchor(UI.partyStatus), UI.petBar.holder, "Party Sync anchors to the last visible bar")
ok(UI.partyStatus:GetTop() <= UI.petBar.holder:GetBottom(), "Party Sync sits under the last visible bar")
ok(UI.routeHeader:GetTop() <= UI.partyStatus:GetBottom(), "Next Stops sits under Party Sync")
ok(UI.outboundHeader:GetTop() <= UI.stopRows[2]:GetBottom(), "Outbound sits under Next Stops")
eq(UI.restoreBtn:IsShown(), true, "footer buttons remain on the tracker")

local heightWithTrainersOff = UI.tracker:GetHeight()
local nextStopsTopOff = UI.routeHeader:GetTop()
local outboundTopOff = UI.outboundHeader:GetTop()

ZoneClearerDB.includeTrainers = true
UI:UpdateTracker(scan, route, {})
eq(UI.trainerBar.holder:IsShown(), true, "Trainers bar appears when Profession Trainers is turned on")
eq(UI.petBar.holder.points[1][2], UI.recipeBar.holder, "Pets still packs under Recipes with Trainers on")
eq(UI.trainerBar.holder.points[1][2], UI.petBar.holder, "Trainers packs under Pets")
eq(UI:ProgressAnchor(), UI.trainerBar.holder, "progress anchor moves to Trainers when that bar is shown")
ok(UI.tracker:GetHeight() > heightWithTrainersOff, "tracker grows when a hidden bar is restored")
ok(UI.routeHeader:GetTop() < nextStopsTopOff, "Next Stops moves down when Trainers is shown")
ok(UI.outboundHeader:GetTop() < outboundTopOff, "Outbound moves down when Trainers is shown")

ZoneClearerDB.includeTrainers = false
ZoneClearerDB.includeRecipes = false
UI:UpdateTracker(scan, route, {})
eq(UI.recipeBar.holder:IsShown(), false, "Recipes bar hides when Recipes is toggled off")
eq(UI.petBar.holder.points[1][2], UI.secretBar.holder, "Pets packs under Books & Secrets when Recipes is hidden")
eq(UI:ProgressAnchor(), UI.petBar.holder, "progress anchor stays on Pets after Recipes is hidden")
ok(UI.tracker:GetHeight() < heightWithTrainersOff, "tracker shrinks when a second bar is hidden")
ok(UI.routeHeader:GetTop() > nextStopsTopOff, "Next Stops moves up when Recipes is hidden")

-- Left-click hides the clicked category; Filters is how it comes back.
UI.questBar.holder.scripts.OnClick(UI.questBar.holder, "LeftButton")
eq(ZC:IsCategoryOn("quests"), false, "left-click hides and disables Quests")
eq(UI.questBar.holder:IsShown(), false, "Quests bar disappears after left-click")
eq(UI.secretBar.holder.points[1][2], UI.zoneBtn, "Books & Secrets becomes the first visible bar")

tipLines = {}
UI.secretBar.holder.scripts.OnEnter(UI.secretBar.holder)
ok(tipLines[3] and tipLines[3]:find("Left-click: Hide / disable category (re-enable in Filters)", 1, true), "visible bar tooltip describes hide/disable")
ok(tipLines[4] and tipLines[4]:find("Right-click: Solo category", 1, true), "visible bar tooltip describes solo")

-- Right-click solos, hiding the other bars; right-click again restores.
ZoneClearerDB.includeQuests = true
ZoneClearerDB.includeSecrets = true
ZoneClearerDB.includeRecipes = true
ZoneClearerDB.includePets = true
ZoneClearerDB.includeTrainers = false
UI:UpdateTracker(scan, route, {})
UI.recipeBar.holder.scripts.OnClick(UI.recipeBar.holder, "RightButton")
eq(ZC:IsCategoryOn("recipes"), true, "solo keeps Recipes on")
eq(UI.recipeBar.holder:IsShown(), true, "soloed Recipes bar stays visible")
eq(UI.questBar.holder:IsShown(), false, "solo hides the Quests bar")
eq(UI.secretBar.holder:IsShown(), false, "solo hides the Books & Secrets bar")
eq(UI.petBar.holder:IsShown(), false, "solo hides the Pets bar")
eq(UI.trainerBar.holder:IsShown(), false, "solo keeps the Trainers bar hidden")
eq(UI.recipeBar.holder.points[1][2], UI.zoneBtn, "soloed bar packs to the top of the stack")
eq(UI.VisibleCategoryBarCount(), 1, "solo leaves one visible category bar")
tipLines = {}
UI.recipeBar.holder.scripts.OnEnter(UI.recipeBar.holder)
ok(tipLines[4] and tipLines[4]:find("Right-click: Restore previous categories", 1, true), "soloed bar tooltip describes restore")

UI.recipeBar.holder.scripts.OnClick(UI.recipeBar.holder, "RightButton")
eq(ZC:IsCategoryOn("quests"), true, "restore brings Quests back")
eq(ZC:IsCategoryOn("secrets"), true, "restore brings Books & Secrets back")
eq(ZC:IsCategoryOn("recipes"), true, "restore brings Recipes back")
eq(ZC:IsCategoryOn("pets"), true, "restore brings Pets back")
eq(ZC:IsCategoryOn("trainers"), false, "restore keeps Trainers off")
eq(UI.questBar.holder:IsShown(), true, "restored Quests bar is visible again")
eq(UI.petBar.holder:IsShown(), true, "restored Pets bar is visible again")
eq(UI.trainerBar.holder:IsShown(), false, "Trainers stays hidden after restore")
eq(UI.VisibleCategoryBarCount(), 4, "restore returns the previous four-bar mix")

-- Filters checkbox immediately shows or hides the matching bar.
UI:ToggleFilters()
eq(UI.filtersFrame:IsShown(), true, "Filters panel opens for checkbox sync")
eq(UI.fQuests:GetChecked(), true, "Filters Quests checkbox matches the restored mix")
eq(UI.fRecipes:GetChecked(), true, "Filters Recipes checkbox matches the restored mix")
UI.fRecipes:SetChecked(false)
UI.fRecipes.scripts.OnClick(UI.fRecipes)
eq(ZC:IsCategoryOn("recipes"), false, "unchecking Recipes in Filters turns Recipes off")
eq(UI.recipeBar.holder:IsShown(), false, "unchecking Recipes in Filters hides the Recipes bar")
eq(UI.petBar.holder.points[1][2], UI.secretBar.holder, "Pets packs up after Filters hides Recipes")
UI.fRecipes:SetChecked(true)
UI.fRecipes.scripts.OnClick(UI.fRecipes)
eq(ZC:IsCategoryOn("recipes"), true, "checking Recipes in Filters turns Recipes back on")
eq(UI.recipeBar.holder:IsShown(), true, "checking Recipes in Filters shows the Recipes bar")
eq(UI.fRecipes:GetChecked(), true, "Filters Recipes checkbox stays checked after re-enable")

-- All five categories off: muted fallback note, no blank gap.
ZoneClearerDB.includeQuests = false
ZoneClearerDB.includeSecrets = false
ZoneClearerDB.includeRecipes = false
ZoneClearerDB.includePets = false
ZoneClearerDB.includeTrainers = false
UI:UpdateTracker(scan, route, {})
eq(UI.questBar.holder:IsShown(), false, "Quests bar hidden when every category is off")
eq(UI.secretBar.holder:IsShown(), false, "Books & Secrets bar hidden when every category is off")
eq(UI.recipeBar.holder:IsShown(), false, "Recipes bar hidden when every category is off")
eq(UI.petBar.holder:IsShown(), false, "Pets bar hidden when every category is off")
eq(UI.trainerBar.holder:IsShown(), false, "Trainers bar hidden when every category is off")
eq(UI.noCategoriesNote:IsShown(), true, "all-off fallback note is shown")
ok(UI.noCategoriesNote:GetText():find("No categories enabled", 1, true), "fallback note tells the player to open Filters")
eq(UI:ProgressAnchor(), UI.noCategoriesNote, "progress anchor uses the all-off note")
eq(firstAnchor(UI.partyStatus), UI.noCategoriesNote, "Party Sync anchors to the all-off note")
ok(UI.routeHeader:GetTop() <= UI.noCategoriesNote:GetBottom(), "Next Stops sits under the all-off note")
eq(UI.TopToStops(0) < UI.TopToStops(4), true, "all-off layout uses a shorter header-to-stops offset")
eq(UI.VisibleCategoryBarCount(), 0, "all-off mix reports zero visible bars")

ZoneClearerDB.collapsed = true
UI:ApplyCollapsed()
ok(UI.tracker:GetHeight() < 52 + 4 * 19, "collapsed tracker shrinks to the all-off note")
eq(UI.noCategoriesNote:IsShown(), true, "collapsed tracker still shows the all-off note")
eq(UI.noCategoriesNote.points[1][2], UI.titleText, "collapsed all-off note anchors under the title")
ok(UI.noCategoriesNote:GetBottom() > UI.tracker:GetBottom(), "collapsed all-off note stays inside the frame")

print(string.format("hidden_category_bars_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
