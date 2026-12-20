-- Mocked Lua tests for v1.7.12 arrow objective list.
-- Run from the repo root: lua5.1 tests/arrow_objective_label_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

local objectives = {
    { text = "0/7 Hecklefang Stalker slain", finished = false, numFulfilled = 0, numRequired = 7, type = "monster" },
    { text = "4/7 Stormhide slain", finished = false, numFulfilled = 4, numRequired = 7, type = "monster" },
}

C_QuestLog = {
    GetNumQuestLogEntries = function() return 1 end,
    GetInfo = function() return { questID = 98093, title = "Field to Clear", isHeader = false } end,
    IsComplete = function() return false end,
    GetQuestObjectives = function() return objectives end,
}

local ZC = {}
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
local QD = ZC.QuestData

local lines = QD:GetUnfinishedObjectiveLines(98093)
eq(#lines, 2, "two unfinished kill objectives")
eq(lines[1], "Hecklefang Stalker slain (0/7)", "first unfinished line")
eq(lines[2], "Stormhide slain (4/7)", "second unfinished line")

objectives[1].finished = true
objectives[1].numFulfilled = 7
objectives[1].text = "7/7 Hecklefang Stalker slain"
lines = QD:GetUnfinishedObjectiveLines(98093)
eq(#lines, 1, "finished objective left out")
eq(lines[1], "Stormhide slain (4/7)", "remaining objective keeps progress")

-- Arrow layout: two unfinished objectives expand the box; one does not.
local function NewRegion()
    local r = { shown = true, text = "", height = 84, points = {} }
    function r:SetSize(_, h) self.height = h end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
    function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function r:ClearAllPoints() self.points = {} end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:SetText(t) self.text = t end
    function r:GetText() return self.text end
    function r:SetJustifyH() end
    function r:SetWordWrap() end
    function r:SetTexture() end
    function r:SetVertexColor() end
    function r:SetRotation() end
    function r:SetBlendMode() end
    function r:SetAlpha() end
    function r:CreateTexture() return NewRegion() end
    function r:CreateFontString() return NewRegion() end
    function r:SetBackdrop() end
    function r:SetBackdropColor() end
    function r:SetBackdropBorderColor() end
    function r:SetMovable() end
    function r:EnableMouse() end
    function r:RegisterForDrag() end
    function r:SetClampedToScreen() end
    function r:SetFrameStrata() end
    function r:SetScript() end
    function r:GetPoint() return "TOP", nil, "TOP", 0, -110 end
    return r
end

UIParent = NewRegion()
function CreateFrame() return NewRegion() end
ZoneClearerDB = { showArrow = true }
function GetTime() return 1 end
function IsInInstance() return false end

objectives[1].finished = false
objectives[1].numFulfilled = 0
objectives[1].text = "0/7 Hecklefang Stalker slain"

assert(loadfile("ZoneClearer/Arrow.lua"))("ZoneClearer", ZC)
ZC.QuestData = QD
ZC.Router = { DistanceYards = function() return 58 end }
QD.GetPlayerPosOnMap = function() return 1413, 48.0, 76.0 end
QD.GetPlayerMapAndPos = function() return 1413, 48.0, 76.0 end

local stop = {
    id = "obj_q98093_c1",
    kind = "OBJECTIVE",
    questID = 98093,
    name = "Field to Clear",
    sublabel = "Slay Stormhide",
    x = 48.1, y = 76.4, mapID = 1413,
}
ZC.Arrow:Create()
ZC.Arrow:SetTarget(stop)
eq(ZC.Arrow.titleText:GetText(), "Field to Clear", "quest name stays the heading")
eq(ZC.Arrow.subText:GetText(), "Slay Stormhide", "arrow box keeps the normal single objective line")
eq(ZC.Arrow.objectiveFrame:IsShown(), true, "objective frame shown for two unfinished objectives")
eq(ZC.Arrow.objLines[1]:GetText(), "Hecklefang Stalker slain (0/7)", "first unfinished objective line")
eq(ZC.Arrow.objLines[2]:GetText(), "Stormhide slain (4/7)", "second unfinished objective line")
eq(ZC.Arrow.frame.height <= 84, true, "arrow box stays compact")
eq(stop.sublabel, "Slay Stormhide", "routing stop label is unchanged")

objectives[1].finished = true
objectives[1].numFulfilled = 7
ZC.Arrow:SetTarget(stop)
eq(ZC.Arrow.subText:GetText(), "Slay Stormhide", "one unfinished objective keeps current label")
eq(ZC.Arrow.objectiveFrame:IsShown(), false, "objective frame hidden for a single objective")
eq(ZC.Arrow.objLines[1]:IsShown(), false, "objective lines hidden for a single objective")

print(string.format("arrow_objective_label_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
