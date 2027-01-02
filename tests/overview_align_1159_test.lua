-- Overview header icons stay centered over their count columns, and empty zones are labeled plainly.
-- Run from the repo root: lua5.1 tests/overview_align_1159_test.lua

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
    function r:GetWidth() return self.width or 0 end
    function r:GetHeight() return self.height or 0 end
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
    function r:SetScript(name, fn) self.scripts[name] = fn end
    function r:SetChecked(v) self.checked = v and true or false end
    function r:GetChecked() return self.checked == true end
    function r:Enable() end
    function r:Disable() end
    function r:SetTexture() end
    function r:SetColorTexture() end
    function r:SetScrollChild(child) self.scrollChild = child end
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
    function r:GetFontString()
        return NewRegion("FontString", self)
    end
    function r:GetParent() return self.parent end
    function r:StartMoving() end
    function r:StopMovingOrSizing() end
    return r
end

UIParent = NewRegion("Frame")
function CreateFrame(_, _, parent)
    return NewRegion("Frame", parent or UIParent)
end
function GetTime() return 1 end
GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }
function RegisterSpecialFrame() end

local function emptyRow(name)
    return {
        name = name,
        questsLeft = 0, booksLeft = 0, recipesLeft = 0, petsLeft = 0,
        questsDone = 0, questsTotal = 0,
        booksDone = 0, booksTotal = 0,
        recipesDone = 0, recipesTotal = 0,
        petsDone = 0, petsTotal = 0,
    }
end

ZoneClearerDB = {
    overviewSort = "name",
    overviewHideCleared = false,
    zoneOverview = {
        [1457] = emptyRow("Darnassus"),
        [1450] = emptyRow("Moonglade"),
        [1412] = {
            name = "Mulgore",
            questsLeft = 0, booksLeft = 0, recipesLeft = 0, petsLeft = 0,
            questsDone = 8, questsTotal = 8,
            booksDone = 0, booksTotal = 0,
            recipesDone = 0, recipesTotal = 0,
            petsDone = 0, petsTotal = 0,
        },
        [1420] = {
            name = "Tirisfal Glades",
            questsLeft = 0, booksLeft = 0, recipesLeft = 0, petsLeft = 0,
        },
        [1411] = {
            name = "Durotar",
            questsLeft = 3, booksLeft = 0, recipesLeft = 0, petsLeft = 0,
            questsDone = 1, questsTotal = 4,
            booksDone = 0, booksTotal = 0,
            recipesDone = 0, recipesTotal = 0,
            petsDone = 0, petsTotal = 0,
        },
    },
}

local ZC = {
    QuestData = {
        FOREVER_ZONES = {
            { mapID = 1411, name = "Durotar", continent = "Kalimdor" },
            { mapID = 1412, name = "Mulgore", continent = "Kalimdor" },
            { mapID = 1450, name = "Moonglade", continent = "Kalimdor" },
            { mapID = 1457, name = "Darnassus", continent = "Kalimdor" },
            { mapID = 1420, name = "Tirisfal Glades", continent = "Eastern Kingdoms" },
        },
        GetZoneName = function(_, id) return tostring(id) end,
    },
}
assert(loadfile("ZoneClearer/UI.lua"))("ZoneClearer", ZC)
local UI = ZC.UI

-- Resolve a frame's left and right edges from its anchors. The overview is
-- treated as starting at x = 0.
local function edges(frame, seen)
    seen = seen or {}
    if seen[frame] then return seen[frame].left, seen[frame].right end
    local left, right
    local width = frame.GetWidth and frame:GetWidth() or 0
    for i = 1, #(frame.points or {}) do
        local p = frame.points[i]
        local point, rel, relPoint, x = p[1], p[2], p[3], p[4] or 0
        if type(rel) == "table" then
            local relLeft, relRight = edges(rel, seen)
            local anchorX
            if relPoint == "LEFT" or relPoint == "TOPLEFT" or relPoint == "BOTTOMLEFT" then
                anchorX = relLeft
            elseif relPoint == "RIGHT" or relPoint == "TOPRIGHT" or relPoint == "BOTTOMRIGHT" then
                anchorX = relRight
            else
                anchorX = (relLeft + relRight) / 2
            end
            local at = anchorX + x
            if point == "LEFT" or point == "TOPLEFT" or point == "BOTTOMLEFT" then
                left = at
            elseif point == "RIGHT" or point == "TOPRIGHT" or point == "BOTTOMRIGHT" then
                right = at
            elseif point == "CENTER" then
                left = at - width / 2
                right = at + width / 2
            end
        end
    end
    if left and not right then right = left + width end
    if right and not left then left = right - width end
    if not left then left, right = 0, width end
    seen[frame] = { left = left, right = right }
    return left, right
end

local function checkWidth(width, label, scrollShift)
    UI:CreateOverview()
    UI.overview:SetWidth(width)
    UI.overview.points = { { "TOPLEFT", UIParent, "TOPLEFT", 0, 0 } }
    UI:FitOverviewWidth()
    UI:PopulateOverview()
    -- The scroll frame places its child at its own top left. Scrolling only
    -- changes the vertical offset.
    UI.ovContent.points = {
        { "TOPLEFT", UI.ovScroll, "TOPLEFT", 0, scrollShift or 0 },
    }
    local row
    for i = 1, #UI.ovRows do
        local text = UI.ovRows[i].name and UI.ovRows[i].name:GetText() or ""
        if text:find("Durotar", 1, true) then row = UI.ovRows[i] end
    end
    ok(row ~= nil, label .. " has a Durotar row")
    local contentLeft, contentRight = edges(UI.ovContent)
    local barLeft, barRight = edges(UI.ovColBar)
    eq(barRight, contentRight, label .. " header bar shares the list's right edge")
    eq(barLeft, contentLeft, label .. " header bar shares the list's left edge")
    for c = 1, 4 do
        local head = UI.ovColHeads[c]
        eq(#head.points, 1, label .. " header " .. c .. " uses one anchor")
        eq(head.points[1][1], "CENTER", label .. " header " .. c .. " is centered on that anchor")
        eq(head.points[1][2], UI.ovColBar, label .. " header " .. c .. " is tied to the bar that does not scroll")
        local headLeft, headRight = edges(head)
        local countLeft = contentRight + (function()
            for i = 1, #row.counts[c].points do
                local p = row.counts[c].points[i]
                if p[1] == "RIGHT" then return p[4] end
            end
        end)() - UI.OVERVIEW_COUNT_WIDTH
        local headCenter = (headLeft + headRight) / 2
        local countCenter = countLeft + UI.OVERVIEW_COUNT_WIDTH / 2
        eq(headCenter, countCenter, string.format("%s column %d icon center matches the numbers", label, c))
        ok(head.scripts.OnEnter ~= nil, label .. " header " .. c .. " keeps its tooltip")
        print(string.format("%s col %d icon %.1f count %.1f", label, c, headCenter, countCenter))
    end
end

checkWidth(520, "minimum")
checkWidth(560, "default")
checkWidth(800, "wide")
checkWidth(560, "default after scroll", 80)

UI:PopulateOverview()
local function rowNamed(name)
    for i = 1, #UI.ovRows do
        if UI.ovRows[i]:IsShown() then
            local text = UI.ovRows[i].name and UI.ovRows[i].name:GetText() or ""
            if text:find(name, 1, true) then return UI.ovRows[i] end
        end
    end
end

local darn = rowNamed("Darnassus")
local moon = rowNamed("Moonglade")
local mulgore = rowNamed("Mulgore")
local tirisfal = rowNamed("Tirisfal")
ok(darn and darn.name:GetText():find("Nothing here for you", 1, true), "Darnassus with no content says Nothing here for you")
eq(darn and darn.name:GetText():find("Cleared", 1, true), nil, "Darnassus is not called Cleared")
eq(darn and darn.check:IsShown(), false, "Darnassus has no check")
ok(moon and moon.name:GetText():find("Nothing here for you", 1, true), "Moonglade with no content says Nothing here for you")
ok(mulgore and mulgore.name:GetText():find("Cleared", 1, true), "a finished zone still says Cleared")
ok(mulgore and mulgore.check:IsShown(), "a finished zone still shows a check")
ok(tirisfal and tirisfal.name:GetText():find("Cleared", 1, true), "an older cache without totals keeps Cleared")

ZoneClearerDB.overviewHideCleared = true
UI:PopulateOverview()
eq(rowNamed("Darnassus"), nil, "Hide cleared hides a zone with nothing for you")
eq(rowNamed("Mulgore"), nil, "Hide cleared still hides a finished zone")
ok(rowNamed("Durotar") ~= nil, "Hide cleared leaves a zone that still has work")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.10", 1, true), "TOC version is 1.20.10")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.12", 1, true), "CHANGELOG has a 1.15.12 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("overview_align_1159_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
