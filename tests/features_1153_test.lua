-- v1.15.4 tracker creation and resize fallback.
-- Run from the repo root: lua5.1 tests/features_1153_test.lua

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

local created = {}
local function NewRegion(kind, parent)
    local r = {
        kind = kind, parent = parent, shown = true, points = {}, width = 0, height = 0,
        text = "", scripts = {}, children = {},
    }
    function r:SetSize(w, h) self.width, self.height = w, h end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
    function r:GetWidth() return self.width or 352 end
    function r:GetHeight() return self.height or 20 end
    function r:SetPoint(point, relativeTo, ...)
        if relativeTo == nil and point ~= nil and select("#", ...) > 0 then
            error("SetPoint relativeTo is nil")
        end
        self.points[#self.points + 1] = { point, relativeTo, ... }
    end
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
    function r:SetChecked() end
    function r:GetChecked() return false end
    function r:Enable() end
    function r:Disable() end
    function r:SetTexture() end
    function r:SetColorTexture() end
    function r:SetScrollChild() end
    function r:SetAllPoints() end
    function r:SetStatusBarTexture() end
    function r:SetStatusBarColor() end
    function r:SetMinMaxValues() end
    function r:SetValue() end
    function r:GetValue() return 0 end
    function r:CreateFontString() return NewRegion("FontString", self) end
    function r:CreateTexture() return NewRegion("Texture", self) end
    function r:GetParent() return self.parent end
    function r:GetFrameLevel() return 1 end
    function r:StartMoving() end
    function r:StopMovingOrSizing() end
    function r:GetPoint() return "TOPRIGHT", nil, "TOPRIGHT", -36, -150 end
    function r:SetResizable() end
    function r:SetMinResize(w, h) self.minW, self.minH = w, h end
    function r:SetNormalTexture() end
    function r:SetHighlightTexture() end
    return r
end

UIParent = NewRegion("Frame")
UIParent:SetSize(1920, 1080)
function CreateFrame(kind, name, parent)
    local f = NewRegion(kind, parent or UIParent)
    f.name = name
    created[#created + 1] = f
    if name then _G[name] = f end
    return f
end
GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }
UISpecialFrames = {}
ZoneClearerDB = { includeQuests = true, includeSecrets = true, includeRecipes = true, includePets = true, includeTrainers = false }

local ZC = {
    Arrow = { ICONS = {} },
    Refresh = function() end,
    ToggleArrow = function() end,
    LockToCurrentZone = function() end,
    SkipStop = function() end,
    PinStop = function() end,
    RestoreSkipped = function() end,
    IsCategoryOn = function(_, cat) return cat ~= "trainers" end,
}
assert(loadfile("ZoneClearer/UI.lua"))("ZoneClearer", ZC)
local UI = ZC.UI
local first = UI:CreateTracker()
local trackerCreates = 0
for i = 1, #created do
    if created[i].name == "ZoneClearerTrackerFrame" then trackerCreates = trackerCreates + 1 end
end
eq(trackerCreates, 1, "tracker frame is created once")
ok(UI.refreshBtn ~= nil and UI.restoreBtn ~= nil, "tracker build reaches the footer buttons")
ok(UI.stopRows and UI.stopRows[1] ~= nil, "tracker build reaches the stop rows")
local second = UI:CreateTracker()
eq(second, first, "second CreateTracker returns the same frame")
trackerCreates = 0
for i = 1, #created do
    if created[i].name == "ZoneClearerTrackerFrame" then trackerCreates = trackerCreates + 1 end
end
eq(trackerCreates, 1, "second CreateTracker does not create another frame")

local bar = UI.questBar and UI.questBar.holder
ok(bar ~= nil, "quest bar exists")
local anchoredToTracker = false
for i = 1, #(bar.points or {}) do
    local p = bar.points[i]
    if p[1] == "RIGHT" then
        ok(p[2] ~= nil, "quest bar right anchor has a frame")
        if p[2] == UI.tracker then anchoredToTracker = true end
    end
end
ok(anchoredToTracker, "quest bar right edge is anchored to the tracker")

assert(loadfile("ZoneClearer/Polish.lua"))("ZoneClearer", ZC)
local frame = NewRegion("Frame")
frame.SetResizeBounds = nil
ZC.Polish:MakeResizable(frame, "trackerPos", 340, 240)
eq(frame.minW, 340, "missing SetResizeBounds falls back to SetMinResize")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.10", 1, true), "TOC version is 1.15.10")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.4", 1, true), "CHANGELOG has a 1.15.4 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("features_1153_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
