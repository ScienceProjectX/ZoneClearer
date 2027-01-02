-- Cold login and reload must fill the ZoneClearer window.
-- Run from the repo root: lua5.1 tests/cold_login_1208_test.lua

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

local NOW = 10
local prof = 0
local timers = {}
function GetTime() return NOW end
function debugprofilestop()
    -- Advance during work so the sliced refresh has to yield and resume.
    prof = prof + 1.2
    return prof
end

local function NewRegion()
    local r = { shown = true, text = "", scripts = {}, value = 0 }
    function r:SetSize() end
    function r:SetWidth() end
    function r:SetHeight() end
    function r:GetWidth() return 272 end
    function r:GetHeight() return 84 end
    function r:SetPoint() end
    function r:ClearAllPoints() end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:EnableMouse() end
    function r:SetMovable() end
    function r:RegisterForDrag() end
    function r:SetClampedToScreen() end
    function r:SetFrameStrata() end
    function r:SetFrameLevel() end
    function r:SetBackdrop() end
    function r:SetBackdropColor() end
    function r:SetBackdropBorderColor() end
    function r:SetJustifyH() end
    function r:SetWordWrap() end
    function r:SetMaxLines() end
    function r:SetBlendMode() end
    function r:SetScript(name, fn) self.scripts[name] = fn; self[name] = fn end
    function r:RegisterEvent() end
    function r:RegisterForClicks() end
    function r:SetChecked() end
    function r:GetChecked() return false end
    function r:Enable() end
    function r:Disable() end
    function r:SetTexture() end
    function r:SetColorTexture() end
    function r:SetVertexColor() end
    function r:SetTexCoord() end
    function r:SetRotation() end
    function r:SetScrollChild() end
    function r:SetAllPoints() end
    function r:SetStatusBarTexture() end
    function r:SetStatusBarColor() end
    function r:SetMinMaxValues() end
    function r:SetValue(v) self.value = v end
    function r:GetValue() return self.value end
    function r:CreateTexture() return NewRegion() end
    function r:CreateFontString() return NewRegion() end
    function r:SetText(t) self.text = t end
    function r:GetText() return self.text end
    function r:SetAlpha() end
    function r:GetPoint() return "TOP", nil, "TOP", 0, 0 end
    function r:GetLeft() return 0 end
    function r:GetRight() return 300 end
    function r:GetTop() return 800 end
    function r:GetBottom() return 400 end
    function r:GetParent() return UIParent end
    function r:GetFrameLevel() return 1 end
    function r:StartMoving() end
    function r:StopMovingOrSizing() end
    function r:SetHitRectInsets() end
    function r:GetStringWidth() return 40 end
    function r:SetTextColor() end
    function r:HookScript() end
    return r
end

UIParent = NewRegion()
local frames = {}
function CreateFrame(_, name)
    local f = NewRegion()
    frames[#frames + 1] = f
    if name then _G[name] = f end
    return f
end

C_Timer = { After = function(delay, fn) timers[#timers + 1] = { at = NOW + (delay or 0), fn = fn } end }
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function() end }
UISpecialFrames = {}
GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }

local grouped = false
function IsInGroup() return grouped end
function IsInRaid() return false end
function GetNumSubgroupMembers() return grouped and 1 or 0 end
function UnitName(unit)
    if unit == "player" then return "Shaun" end
    if unit == "party1" and grouped then return "Jamie" end
end
function UnitGUID(unit)
    if unit == "player" then return "Player-SHAUN" end
    if unit == "party1" and grouped then return "Player-JAMIE" end
end
function UnitExists(unit) return unit == "player" or (grouped and unit == "party1") end
function UnitRace() return "Tauren", "Tauren", 6 end
function UnitClass() return "Hunter", "HUNTER" end
function UnitFactionGroup() return "Horde" end
function UnitLevel() return 18 end
function GetZoneText() return "The Barrens" end
function IsInInstance() return false end
function GetPlayerFacing() return 0 end
function Ambiguate(n) return n end
function CreateVector2D(x, y) return { GetXY = function() return x, y end } end

local questLog = {
    [871] = { title = "Disrupt the Attacks", isComplete = false, objectives = { { text = "Razormane: 0/8", finished = false, numFulfilled = 0, numRequired = 8, type = "monster" } } },
    [844] = { title = "Plainstrider Menace", isComplete = false, objectives = { { text = "Plainstrider Beak: 2/7", finished = false, numFulfilled = 2, numRequired = 7, type = "item" } } },
}
local order = { 871, 844 }
C_QuestLog = {
    GetNumQuestLogEntries = function() return #order, #order end,
    GetInfo = function(i)
        local qid = order[i]
        if not qid then return nil end
        return { questID = qid, title = questLog[qid].title, isHeader = false }
    end,
    IsComplete = function(qid) return questLog[qid] and questLog[qid].isComplete end,
    GetQuestObjectives = function(qid) return questLog[qid] and questLog[qid].objectives end,
    IsQuestFlaggedCompleted = function() return false end,
    GetMaxNumQuestsCanAccept = function() return 40 end,
}
function GetNumQuestLogEntries() return #order, #order end

C_Map = {
    GetBestMapForUnit = function() return 1413 end,
    GetPlayerMapPosition = function() return { GetXY = function() return 0.52, 0.30 end } end,
    GetMapInfo = function() return { name = "The Barrens" } end,
    GetMapWorldSize = function() return 10000, 6666 end,
}

local quests = {
    [871] = { name = "Disrupt the Attacks", questLevel = 16, zoneOrSort = 17, startedBy = { { 3449 }, {}, {} }, finishedBy = { { 3449 }, {} }, objectives = { { { 3267 } }, {}, {} }, requiredRaces = 0, requiredClasses = 0 },
    [844] = { name = "Plainstrider Menace", questLevel = 12, zoneOrSort = 17, startedBy = { { 3449 }, {}, {} }, finishedBy = { { 3449 }, {} }, objectives = { {}, {}, { { 5086 } } }, requiredRaces = 0, requiredClasses = 0 },
}
QuestDB = { GetAllIds = function() return { 871, 844 } end, Get = function(id, field) return quests[id] and quests[id][field] end }
NpcDB = { Get = function(id, field)
    if id == 3449 and field == "name" then return "Darsok Swiftdagger" end
    if id == 3449 and field == "spawns" then return { [17] = { { 51.5, 30.8 } } } end
end }
ObjectDB = { Get = function() return nil end }
ItemDB = { Get = function(id, field)
    if id == 5086 and field == "name" then return "Plainstrider Beak" end
    if id == 5086 and field == "npcDrops" then return { 3244 } end
end }

local function boot(isGrouped)
    grouped = isGrouped and true or false
    NOW = 10
    prof = 0
    timers = {}
    frames = {}
    ZoneClearerTrackerFrame = nil
    ZoneClearerDB = {
        targetMapID = 1413,
        syncGroup = true,
        syncGroupDefaultOn1206 = true,
        ignoredStops = { skip_a = true, skip_b = true, skip_c = true, skip_d = true, skip_e = true },
        showTracker = true,
        showArrow = true,
        debugLogging = true,
    }
    local ZC = {}
    for line in io.lines("ZoneClearer/ZoneClearer.toc") do
        if line:match("%.lua$") then
            assert(loadfile("ZoneClearer/" .. line))("ZoneClearer", ZC)
        end
    end
    local eventFrame
    for i = 1, #frames do
        if frames[i].OnEvent then eventFrame = frames[i] end
    end
    eventFrame.OnEvent(eventFrame, "ADDON_LOADED", "ZoneClearer")
    eventFrame.OnEvent(eventFrame, "PLAYER_ENTERING_WORLD")
    local target = NOW + 3
    while NOW < target do
        NOW = NOW + 0.05
        local keep = {}
        for i = 1, #timers do
            if timers[i].at <= NOW then timers[i].fn() else keep[#keep + 1] = timers[i] end
        end
        timers = keep
        for i = 1, #frames do
            if frames[i].OnUpdate then frames[i].OnUpdate(frames[i], 0.05) end
        end
    end
    return ZC
end

local function assertFilled(ZC, label)
    local UI = ZC.UI
    ok(ZC.lastScan ~= nil, label .. " scanned the zone")
    ok(ZC._trackerUpdated == true, label .. " painted the tracker")
    ok(UI.slotText and UI.slotText.text and UI.slotText.text:find("Log: 2/40", 1, true), label .. " shows the quest log count")
    ok(UI.questBar and UI.questBar.text and UI.questBar.text.text ~= "", label .. " quest bar has text")
    local named = false
    for i = 1, #(UI.stopRows or {}) do
        local text = UI.stopRows[i].text and UI.stopRows[i].text.text or ""
        if text ~= "" then named = true end
    end
    ok(named, label .. " next stops have names")
    ok(UI.restoreBtn and UI.restoreBtn.text and UI.restoreBtn.text:find("(5)", 1, true), label .. " keeps the five skipped stops")
    local summary = ZC.Debug:GetPerfSummary()
    ok((summary.subsystems.scan.calls or 0) > 0, label .. " scan ran")
    ok((summary.subsystems.refresh.calls or 0) > 0, label .. " refresh ran")
end

assertFilled(boot(false), "solo login")
assertFilled(boot(true), "grouped login")
assertFilled(boot(true), "reload while grouped")

-- A tracker error must be recorded, and the next pass must still be allowed to paint.
local ZC = boot(false)
local realUpdate = ZC.UI.UpdateTracker
ZC._trackerUpdated = false
ZC.UI.UpdateTracker = function() error("ZoneClearer/UI.lua:1: tracker failed") end
ZC:Refresh()
local errors = ZoneClearerAPI.GetDebugErrors()
local saw = false
for i = 1, #(errors.entries or {}) do
    if tostring(errors.entries[i].message):find("tracker failed", 1, true) then saw = true end
end
ok(saw, "a tracker error is stored in the debug error list")
ZC.UI.UpdateTracker = realUpdate
ZC._trackerUpdated = false
ok(ZC:ShouldSkipRefresh("QUEST_LOG_UPDATE") == false, "a blank window is not skipped")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.10", 1, true), "TOC version is 1.20.10")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.20.10", 1, true), "CHANGELOG has a 1.20.10 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("cold_login_1208_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
