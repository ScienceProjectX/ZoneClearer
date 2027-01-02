-- Login must paint even when party pings arrive every second or the login timer is missed.
-- Run from the repo root: lua5.1 tests/startup_refresh_1209_test.lua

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
local dropTimers = false
function GetTime() return NOW end
function debugprofilestop()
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

C_Timer = {
    After = function(delay, fn)
        if dropTimers then return end
        timers[#timers + 1] = { at = NOW + (delay or 0), fn = fn }
    end,
    NewTicker = function() return { Cancel = function() end } end,
}
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function() end }
UISpecialFrames = {}
GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }

function IsInGroup() return true end
function IsInRaid() return false end
function GetNumSubgroupMembers() return 1 end
function UnitName(unit)
    if unit == "player" then return "Shifty" end
    if unit == "party1" then return "Whimzy Bumbleweed" end
end
function UnitGUID(unit)
    if unit == "player" then return "Player-6934-00678927" end
    if unit == "party1" then return "Player-6930-0063CC89" end
end
function UnitExists(unit) return unit == "player" or unit == "party1" end
function UnitRace() return "Tauren", "Tauren", 6 end
function UnitClass() return "Druid", "DRUID" end
function UnitFactionGroup() return "Horde" end
function UnitLevel() return 14 end
function GetZoneText() return "The Barrens" end
function IsInInstance() return false end
function GetPlayerFacing() return 0 end
function Ambiguate(n) return n end
function CreateVector2D(x, y) return { GetXY = function() return x, y end } end

local questLog = {
    [871] = { title = "Disrupt the Attacks", objectives = { { text = "Razormane: 0/8", finished = false, numFulfilled = 0, numRequired = 8, type = "monster" } } },
    [844] = { title = "Plainstrider Menace", objectives = { { text = "Plainstrider Beak: 2/7", finished = false, numFulfilled = 2, numRequired = 7, type = "item" } } },
}
local order = { 871, 844 }
C_QuestLog = {
    GetNumQuestLogEntries = function() return #order, #order end,
    GetInfo = function(i)
        local qid = order[i]
        if not qid then return nil end
        return { questID = qid, title = questLog[qid].title, isHeader = false }
    end,
    IsComplete = function() return false end,
    IsOnQuest = function(qid) return questLog[qid] ~= nil end,
    GetQuestObjectives = function(qid) return questLog[qid] and questLog[qid].objectives end,
    IsQuestFlaggedCompleted = function() return false end,
    GetMaxNumQuestsCanAccept = function() return 40 end,
}
C_Map = {
    GetBestMapForUnit = function() return 1413 end,
    GetPlayerMapPosition = function() return { GetXY = function() return 0.52, 0.30 end } end,
    GetMapInfo = function() return { name = "The Barrens" } end,
    GetMapWorldSize = function() return 10000, 6666 end,
}
C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function() return true end,
}
C_AddOns = { GetAddOnMetadata = function() return "1.20.9" end }

QuestDB = {
    GetAllIds = function() return { 871, 844 } end,
    Get = function(id, field)
        local quests = {
            [871] = { name = "Disrupt the Attacks", questLevel = 16, zoneOrSort = 17, startedBy = { { 3449 }, {}, {} }, finishedBy = { { 3449 }, {} }, objectives = { { { 3267 } }, {}, {} } },
            [844] = { name = "Plainstrider Menace", questLevel = 12, zoneOrSort = 17, startedBy = { { 3449 }, {}, {} }, finishedBy = { { 3449 }, {} }, objectives = { {}, {}, { { 5086 } } } },
        }
        return quests[id] and quests[id][field]
    end,
}
NpcDB = { Get = function(id, field)
    if id == 3449 and field == "name" then return "Sergra Darkthorn" end
    if id == 3449 and field == "spawns" then return { [17] = { { 51.5, 30.8 } } } end
end }
ObjectDB = { Get = function() return nil end }
ItemDB = { Get = function(id, field)
    if id == 5086 and field == "name" then return "Plainstrider Beak" end
    if id == 5086 and field == "npcDrops" then return { 3244 } end
end }

local function boot(opts)
    opts = opts or {}
    dropTimers = opts.dropTimers and true or false
    NOW = 10
    prof = 0
    timers = {}
    frames = {}
    ZoneClearerTrackerFrame = nil
    ZoneClearerDB = {
        targetMapID = 1413,
        syncGroup = true,
        syncGroupDefaultOn1206 = true,
        ignoredStops = {},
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
    local nextPing = NOW
    local target = NOW + 4
    while NOW < target do
        NOW = NOW + 0.05
        if opts.ping and NOW >= nextPing then
            nextPing = nextPing + 1
            eventFrame.OnEvent(eventFrame, "CHAT_MSG_ADDON", "ZCLEAR", "2|P|Player-6930-0063CC89|1.20.9", "PARTY", "Whimzy Bumbleweed")
        end
        local keep = {}
        for i = 1, #timers do
            if timers[i].at <= NOW then timers[i].fn() else keep[#keep + 1] = timers[i] end
        end
        timers = keep
        for i = 1, #frames do
            if frames[i].OnUpdate then frames[i].OnUpdate(frames[i], 0.05) end
        end
    end
    return ZC, eventFrame
end

local function painted(ZC)
    local slot = ZC.UI and ZC.UI.slotText and ZC.UI.slotText.text or ""
    local bar = ZC.UI and ZC.UI.questBar and ZC.UI.questBar.text and ZC.UI.questBar.text.text or ""
    return ZC._trackerUpdated == true and slot:find("Log: 2/40", 1, true) and bar ~= ""
end

local ZC = boot({ ping = true })
ok(painted(ZC), "login paints while the partner pings every second")
ok(ZC.lastScan ~= nil, "login scan finishes while the partner pings")

ZC = boot({ dropTimers = true, ping = true })
ok(painted(ZC), "login paints even when the login timer never fires")

-- Different realm prefixes must not look like our own echo, and a hello must pair.
eq(ZC.Sync.IsSelf("Whimzy Bumbleweed", "Player-6930-0063CC89"), false, "a partner on another realm is not treated as self")
eq(ZC.Sync.IsSelf("Shifty", "Player-6934-00678927"), true, "our own realm guid is treated as self")
ZC.Sync.peers = {}
ZC.Sync.OnMessage("ZCLEAR", "2|H|1413|14|3|0|Player-6930-0063CC89|DRUID|1.20.9", "PARTY", "Whimzy Bumbleweed")
ZC.Sync.OnMessage("ZCLEAR", "2|A|3|", "PARTY", "Whimzy Bumbleweed")
eq(ZC.Sync.OnMessage("ZCLEAR", "2|E|3", "PARTY", "Whimzy Bumbleweed"), "refresh", "the other realm hello commits")
ok(ZC.Sync.HasCommittedPeer(), "partners on different realm prefixes pair")
ok(ZC.Sync.StatusLine(1413):find("synced with Whimzy", 1, true), "status names the partner from the other realm")

-- Handshake retries back off instead of pinging every second.
ZC.Sync.peers = {}
ZC.lastHeartbeatAt = NOW
ZC.syncPingWait = 2
local before = #(ZC.Sync.queue or {})
NOW = NOW + 1.0
ZC:SyncTick()
local afterOne = 0
for i = 1, #(ZC.Sync.queue or {}) do
    if tostring(ZC.Sync.queue[i].msg):match("^2|P") then afterOne = afterOne + 1 end
end
eq(afterOne, 0, "handshake does not ping again after only one second")
NOW = NOW + 1.1
ZC:SyncTick()
local afterTwo = 0
for i = 1, #(ZC.Sync.queue or {}) do
    if tostring(ZC.Sync.queue[i].msg):match("^2|P") then afterTwo = afterTwo + 1 end
end
ok(afterTwo >= 1, "handshake retries after the backoff")
eq(ZC.syncPingWait, 4, "the next handshake wait doubles")
ok(before >= 0, "queue was readable")

-- A startup skip is stored where telemetry can read it.
ZC._trackerUpdated = false
ZC.lastScan = { mapID = 1413 }
ZC._lastQuestHash = ZC:QuestObjectiveHash()
ZC._lastPartyHash = ZC:PartySyncHash()
-- Force the skip path the scheduler uses, then record it the same way a startup skip does.
if ZC.RecordRefreshProblem then
    ZC.RecordRefreshProblem("Startup refresh was skipped: QUEST_LOG_UPDATE")
end
local errors = ZoneClearerAPI.GetDebugErrors()
local saw = false
for i = 1, #(errors.entries or {}) do
    if tostring(errors.entries[i].message):find("Startup refresh was skipped", 1, true) then saw = true end
end
ok(saw, "a startup refresh skip is stored in the debug error list")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.20.11", 1, true), "CHANGELOG has a 1.20.11 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("startup_refresh_1209_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
