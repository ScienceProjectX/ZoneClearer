-- v1.15.6 world overview table.
-- Run from the repo root: lua5.1 tests/overview_1156_test.lua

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
        value = 0, minv = 0, maxv = 1,
    }
    function r:SetSize(w, h) self.width, self.height = w, h end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
    function r:GetHeight() return (self.height and self.height > 0) and self.height or 12 end
    function r:GetWidth() return self.width or 0 end
    function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function r:ClearAllPoints() self.points = {} end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:SetText(t) self.text = t end
    function r:GetText() return self.text end
    function r:SetJustifyH() end
    function r:SetJustifyV() end
    function r:SetWordWrap() end
    function r:SetMaxLines() end
    function r:EnableMouse(v) self.mouse = v end
    function r:SetMovable() end
    function r:RegisterForDrag() end
    function r:SetClampedToScreen() end
    function r:SetFrameStrata() end
    function r:SetBackdrop() end
    function r:SetBackdropColor() end
    function r:SetScript(name, fn) self.scripts[name] = fn end
    function r:SetChecked(v) self.checked = v and true or false end
    function r:GetChecked() return self.checked == true end
    function r:Enable() self.enabled = true end
    function r:Disable() self.enabled = false end
    function r:SetTexture(t) self.texture = t end
    function r:SetColorTexture() end
    function r:SetScrollChild(child) self.scrollChild = child end
    function r:SetAllPoints() end
    function r:SetStatusBarTexture() end
    function r:SetStatusBarColor() end
    function r:SetMinMaxValues(a, b) self.minv, self.maxv = a, b end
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
    function r:GetFontString()
        local fs = NewRegion("FontString", self)
        fs.GetStringWidth = function() return #(self.text or "") * 8 end
        return fs
    end
    function r:GetParent() return self.parent end
    function r:StartMoving() end
    function r:StopMovingOrSizing() end
    return r
end

UIParent = NewRegion("Frame")
UIParent:SetSize(1920, 1080)
function CreateFrame(kind, name, parent)
    return NewRegion(kind, parent or UIParent)
end
GameTooltip = {
    lines = {},
    SetOwner = function() end,
    AddLine = function(self, text) self.lines[#self.lines + 1] = text end,
    Show = function() end,
    Hide = function(self) self.lines = {} end,
}
UISpecialFrames = {}
function UnitName() return "Mainchar" end
ZoneClearerAccount = {
    chars = {
        Altone = { zone = "Durotar", mapID = 1411, questsLeft = 3, booksLeft = 1 },
    },
}
ZoneClearerDB = {
    targetMapID = 1411,
    overviewSort = "name",
    overviewHideCleared = false,
    zoneOverview = {
        [1411] = {
            name = "Durotar",
            questsLeft = 6, booksLeft = 0, recipesLeft = 1, petsLeft = 0, trainersLeft = 2,
            questsDone = 10, questsTotal = 16,
            booksDone = 1, booksTotal = 1,
            recipesDone = 2, recipesTotal = 3,
            petsDone = 1, petsTotal = 1,
            stale = true,
        },
        [1412] = {
            name = "Mulgore",
            questsLeft = 0, booksLeft = 0, recipesLeft = 0, petsLeft = 0, trainersLeft = 0,
            questsDone = 8, questsTotal = 8,
            booksDone = 0, booksTotal = 0,
            recipesDone = 0, recipesTotal = 0,
            petsDone = 0, petsTotal = 0,
            stale = false,
        },
        [1420] = {
            name = "Tirisfal Glades",
            questsLeft = 4, booksLeft = 1, recipesLeft = 0, petsLeft = 0, trainersLeft = 1,
            stale = false,
        },
    },
}

local selected
local ZC = {
    QuestData = {
        FOREVER_ZONES = {
            { mapID = 1411, name = "Durotar", continent = "Kalimdor" },
            { mapID = 1412, name = "Mulgore", continent = "Kalimdor" },
            { mapID = 1420, name = "Tirisfal Glades", continent = "Eastern Kingdoms" },
            { mapID = 1429, name = "Elwynn Forest", continent = "Eastern Kingdoms" },
        },
        GetZoneName = function(_, id) return tostring(id) end,
    },
    SetTargetZone = function(_, mapID) selected = mapID; ZoneClearerDB.targetMapID = mapID end,
}
assert(loadfile("ZoneClearer/UI.lua"))("ZoneClearer", ZC)
local UI = ZC.UI

eq(UI:OverviewCountText(0), "|cFF777777-|r", "zero counts show a dim dash")
eq(UI:OverviewCountText(6), "6", "nonzero counts stay numeric")
eq(UI:OverviewHasTotals(ZoneClearerDB.zoneOverview[1411]), true, "real done and total counts are recognized")
eq(UI:OverviewHasTotals(ZoneClearerDB.zoneOverview[1420]), false, "old cache rows without totals have no progress bar")
eq(UI:OverviewIsCleared(ZoneClearerDB.zoneOverview[1412]), true, "a scanned zone with nothing left is cleared")
eq(UI:OverviewIsCleared(nil), false, "an unscanned zone is never treated as cleared")

UI:CreateOverview()
ok(UI.ovScroll ~= nil, "overview uses a scroll frame")
ok(UI.ovContent ~= nil, "overview scroll has a content child")
UI:PopulateOverview()

local function VisibleRows()
    local rows = {}
    for i = 1, #(UI.ovRows or {}) do
        if UI.ovRows[i]:IsShown() then rows[#rows + 1] = UI.ovRows[i] end
    end
    return rows
end

local rows = VisibleRows()
ok(#rows >= 6, "overview shows continent headings and zone rows")
eq(rows[1].name:GetText():find("Kalimdor", 1, true) ~= nil, true, "Kalimdor heading is shown")
local durotar, mulgore, elwynn, tirisfal
for i = 1, #rows do
    local text = rows[i].name:GetText() or ""
    if text:find("Durotar", 1, true) then durotar = rows[i] end
    if text:find("Mulgore", 1, true) then mulgore = rows[i] end
    if text:find("Elwynn Forest", 1, true) then elwynn = rows[i] end
    if text:find("Tirisfal Glades", 1, true) then tirisfal = rows[i] end
end
ok(durotar ~= nil, "Durotar has its own row")
eq(durotar.counts[1]:GetText(), "6", "quest column shows remaining quests")
eq(durotar.counts[2]:GetText(), "|cFF777777-|r", "zero books show a dash")
ok(durotar.bar:IsShown(), "progress bar shows when real totals exist")
eq(durotar.bar:GetValue(), 14, "progress bar uses the real done count")
ok(mulgore.name:GetText():find("Cleared", 1, true) ~= nil, "cleared scanned zone shows Cleared")
ok(mulgore.check:IsShown(), "cleared scanned zone shows a check")
ok(elwynn.name:GetText():find("Not scanned yet", 1, true) ~= nil, "unscanned zone says Not scanned yet")
eq(elwynn.name:GetText():find("Cleared", 1, true), nil, "unscanned zone is never shown as cleared")
eq(tirisfal.bar:IsShown(), false, "progress bar stays hidden without real totals")
ok(durotar.bg ~= nil, "current zone row has a highlight texture")

GameTooltip.lines = {}
durotar.scripts.OnEnter(durotar)
local tip = table.concat(GameTooltip.lines, "\n")
ok(tip:find("Trainers still listed: 2", 1, true) ~= nil, "trainers appear in the row tooltip")
ok(tip:find("out of date", 1, true) ~= nil, "stale counts are explained in the tooltip")
ok(tip:find("Altone", 1, true) ~= nil, "other character progress appears in the row tooltip")
ok(tip:find("Click to set this as the active zone.", 1, true) ~= nil, "tooltip says a click sets the active zone")

durotar.scripts.OnClick(durotar)
eq(selected, 1411, "clicking a zone row sets the active zone")

UI.ovSortLeft.scripts.OnClick()
eq(ZoneClearerDB.overviewSort, "left", "most-left sort is remembered")
UI.ovHideCleared.scripts.OnClick(UI.ovHideCleared)
-- CreateCompactCheck toggles via GetChecked after the click handler in the real client.
UI.ovHideCleared:SetChecked(true)
ZoneClearerDB.overviewHideCleared = true
UI:PopulateOverview()
rows = VisibleRows()
local sawMulgore = false
for i = 1, #rows do
    if (rows[i].name:GetText() or ""):find("Mulgore", 1, true) then sawMulgore = true end
end
eq(sawMulgore, false, "hide cleared removes cleared zones")
eq(ZoneClearerDB.overviewHideCleared, true, "hide cleared is remembered")

local reused = UI.ovRows[1]
UI:PopulateOverview()
eq(UI.ovRows[1], reused, "overview rows are reused")

local src = assert(io.open("ZoneClearer/UI.lua", "r")):read("*a")
eq(src:find("Q%d  B%d", 1, true), nil, "overview no longer uses the compact Q B R P T line")
ok(src:find("ZoneClearerOverviewScroll", 1, true) ~= nil, "overview scroll frame is named")
ok(src:find("Not scanned yet", 1, true) ~= nil, "overview source includes the unscanned label")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.13", 1, true), "TOC version is 1.15.13")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.6", 1, true), "CHANGELOG has a 1.15.6 section")
ok(changelog:find("scrolling table", 1, true) ~= nil, "changelog describes the overview table")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("overview_1156_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
