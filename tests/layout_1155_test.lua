-- v1.15.5 checklist button widths, quest log count, and footer spacing.
-- Run from the repo root: lua5.1 tests/layout_1155_test.lua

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
    function r:GetWidth() return self.width or 0 end
    function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function r:ClearAllPoints() self.points = {} end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:SetText(t) self.text = t end
    function r:GetText() return self.text end
    function r:SetJustifyH(v) self.justify = v end
    function r:SetWordWrap() end
    function r:SetMaxLines() end
    function r:EnableMouse() end
    function r:SetMovable() end
    function r:RegisterForDrag() end
    function r:RegisterForClicks() end
    function r:SetClampedToScreen() end
    function r:SetFrameStrata() end
    function r:SetBackdrop() end
    function r:SetBackdropColor() end
    function r:SetBackdropBorderColor() end
    function r:SetScript(name, fn) self.scripts[name] = fn end
    function r:SetChecked() end
    function r:GetChecked() return false end
    function r:Enable() self.enabled = true end
    function r:Disable() self.enabled = false end
    function r:SetTexture() end
    function r:SetColorTexture() end
    function r:SetScrollChild() end
    function r:SetAllPoints() end
    function r:SetStatusBarTexture() end
    function r:SetStatusBarColor() end
    function r:SetMinMaxValues() end
    function r:SetValue() end
    function r:GetValue() return 0 end
    function r:CreateFontString()
        local fs = NewRegion("FontString", self)
        self.children[#self.children + 1] = fs
        self.fontString = fs
        return fs
    end
    function r:CreateTexture()
        local tx = NewRegion("Texture", self)
        self.children[#self.children + 1] = tx
        return tx
    end
    function r:GetFontString()
        if not self.fontString then
            self.fontString = NewRegion("FontString", self)
            self.fontString.GetStringWidth = function(fs)
                local text = self.text or ""
                text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                return #text * 8
            end
        end
        self.fontString.GetText = function() return self.text end
        return self.fontString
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
ZoneClearerDB = { ignoredStops = {} }

local ZC = {
    Arrow = { ICONS = {} },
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
assert(loadfile("ZoneClearer/Polish.lua"))("ZoneClearer", ZC)
local UI = ZC.UI

local markKnown = UI:ButtonWidthForText("Mark Known", UI.BUTTON_PAD)
local inBank = UI:ButtonWidthForText("In Bank", UI.BUTTON_PAD)
local known = UI:ButtonWidthForText("Known", UI.BUTTON_PAD)
ok(markKnown > inBank, "Mark Known needs a wider button than In Bank")
ok(markKnown > known, "Mark Known needs a wider button than Known")
ok(markKnown >= (#"Mark Known" * 8) + (UI.BUTTON_PAD * 2), "button width includes the label plus even padding")
eq(UI:ChecklistActionWidth(), markKnown, "checklist action column uses the longest label")

UI:CreateTracker()
ZC.Polish:AddHelpButton(UI.tracker, UI.collapseBtn)
UI:AnchorSlotText()
UI.tracker:SetWidth(340)
UI:FitTrackerWidth()
UI:UpdateTracker({
    zoneName = "Orgrimmar",
    dbReady = true,
    slotInfo = { current = 24, max = 40 },
    stats = { questsDone = 1, questsTotal = 10, secretsDone = 0, secretsTotal = 0, recipesDone = 0, recipesTotal = 0, petsDone = 0, petsTotal = 0, trainersDone = 0, trainersTotal = 0 },
}, {}, {})

eq(UI.slotText:GetText():find("Log: 24/40", 1, true) ~= nil, true, "quest log count keeps the full 24/40 text")
ok(UI.slotText:GetWidth() >= 78, "quest log count has room for the full number")
local slotAnchor = UI.slotText.points[1]
ok(slotAnchor and slotAnchor[2] == UI.tracker.helpBtn, "quest log count is anchored left of the help button")

local paceY
for i = 1, #(UI.paceText.points or {}) do
    local p = UI.paceText.points[i]
    if p[1] == "BOTTOMLEFT" then paceY = p[5] end
end
ok(type(paceY) == "number" and paceY >= 46, "pace line sits above the footer divider")
local divY
for i = 1, #(UI.footerDiv.points or {}) do
    local p = UI.footerDiv.points[i]
    if p[1] == "BOTTOMLEFT" then divY = p[5] end
end
ok(type(divY) == "number" and paceY - divY >= 6, "pace line keeps a gap above the footer divider")

UI:CreateChecklist()
local actionW = UI:ChecklistActionWidth()
ok(actionW > 74, "checklist action buttons are wider than the old 74 pixel column")
UI.clTab = "RECIPES"
UI:PopulateChecklist({
    zoneName = "Orgrimmar",
    recipesList = {
        { entry = { id = "r1", name = "Recipe: Test", profession = "Cooking", x = 1, y = 1 }, status = "MISSING" },
        { entry = { id = "r2", name = "Recipe: Known", profession = "Cooking", x = 1, y = 1 }, status = "KNOWN", known = true },
        { entry = { id = "r3", name = "Recipe: Bank", profession = "Cooking", x = 1, y = 1 }, status = "BANK" },
    },
    stats = {},
})
local recipeRows = {}
for i = 1, #UI.clRows do
    local row = UI.clRows[i]
    if row and row:IsShown() and row.item and row.item.recipeEntry then
        recipeRows[#recipeRows + 1] = row
    end
end
eq(#recipeRows, 3, "recipes tab lists the three recipe rows")
local widths = {}
for i = 1, #recipeRows do
    local row = recipeRows[i]
    ok(row.actionBtn, "recipe row has an action button")
    eq(row.actionBtn:GetWidth(), actionW, "recipe action buttons share one column width")
    widths[i] = row.actionBtn:GetWidth()
    local textRight
    for p = 1, #(row.text.points or {}) do
        if row.text.points[p][1] == "RIGHT" then textRight = row.text.points[p][2] end
    end
    eq(textRight, row.actionBtn, "recipe row text ends before the action button")
end
eq(widths[1], widths[2], "Mark Known and Known buttons stay the same width")
eq(recipeRows[1].actionBtn:GetText(), "Mark Known", "unknown recipe shows Mark Known")
eq(recipeRows[3].actionBtn:GetText(), "In Bank", "bank recipe shows In Bank")

UI.clTab = "PETS"
UI:PopulateChecklist({
    zoneName = "Orgrimmar",
    petsList = {
        { entry = { id = "p1", name = "Pet: Test", x = 1, y = 1 }, status = "MISSING" },
    },
    stats = {},
})
local petRow
for i = 1, #UI.clRows do
    local row = UI.clRows[i]
    if row and row:IsShown() and row.item and row.item.petEntry then petRow = row end
end
ok(petRow ~= nil, "pets tab lists the pet row")
eq(petRow.actionBtn:GetWidth(), actionW, "pets action buttons use the same column width")
eq(petRow.actionBtn:GetText(), "Mark Owned", "unknown pet shows Mark Owned")

ok(UI.restoreBtn:GetWidth() >= UI:ButtonWidthForText("Restore Skipped (0)", 8, 120), "Restore Skipped is wide enough for its label")
ok(UI.shareBtn:GetWidth() >= UI:ButtonWidthForText("Share (0)", 8, 78), "Share is wide enough for its label")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.16", 1, true), "TOC version is 1.15.16")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("Mark Known", 1, true), "changelog mentions the Mark Known button")
ok(changelog:find("quest log count", 1, true), "changelog mentions the quest log count")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("layout_1155_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
