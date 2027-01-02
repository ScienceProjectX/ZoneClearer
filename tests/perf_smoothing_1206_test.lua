-- Quest-log storms, walking, and party sync must not rebuild the route every second.
-- Run from the repo root: lua5.1 tests/perf_smoothing_1206_test.lua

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

local now = 100
local timers = {}
function GetTime() return now end
function debugprofilestop() return os.clock() * 1000 end
C_Timer = {
    After = function(delay, fn)
        timers[#timers + 1] = { at = now + (delay or 0), fn = fn }
    end,
}
local handlers = {}
local updates = {}
function CreateFrame()
    local f = { scripts = {} }
    function f:RegisterEvent() end
    function f:SetScript(name, fn)
        self.scripts[name] = fn
        if name == "OnEvent" then handlers.OnEvent = fn end
        if name == "OnUpdate" then updates[#updates + 1] = fn end
    end
    function f:Hide() end
    function f:Show() end
    function f:IsShown() return true end
    return f
end
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function() end }
function IsInGroup() return true end
function IsInRaid() return false end
function GetNumSubgroupMembers() return 1 end
function UnitName(unit)
    if unit == "player" then return "Shaun" end
    if unit == "party1" then return "Jamie" end
end
function UnitGUID(unit)
    if unit == "player" then return "Player-SELF" end
    if unit == "party1" then return "Player-JAMIE" end
end
function UnitExists(unit) return unit == "player" or unit == "party1" end
function UnitLevel() return 20 end
function UnitClass() return "Hunter", "HUNTER" end
function IsInInstance() return false end

local questLog = {
    [788] = {
        questID = 788,
        title = "Cutting Teeth",
        isComplete = false,
        objectives = { { numFulfilled = 2, numRequired = 8 } },
    },
}
ZoneClearerDB = {
    targetMapID = 1412,
    syncGroup = true,
    syncGroupDefaultOn1206 = true,
    showTracker = true,
    showArrow = true,
    ignoredStops = {},
    debugLogging = true,
}

local ZC = {}
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Debug.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/API.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Core.lua"))("ZoneClearer", ZC)

local player = { x = 45, y = 40 }
local scanCalls, solveCalls, refreshCalls, broadcasts = 0, 0, 0, 0
ZC.QuestData = {
    Init = function() end,
    GetPlayerZoneMap = function() return 1412 end,
    GetPlayerPosOnMap = function() return 1412, player.x, player.y end,
    GetActiveQuestLog = function() return questLog end,
    ScanZone = function()
        scanCalls = scanCalls + 1
        if ZC.BudgetYield then
            for _ = 1, 8 do ZC:BudgetYield() end
        end
        return {
            mapID = 1412,
            zoneName = "Mulgore",
            stops = { { id = "obj_q788", kind = "OBJECTIVE", questID = 788, name = "Cutting Teeth", x = 46, y = 41 } },
            outboundStops = {},
            slotInfo = { current = 1, max = 40 },
            stats = { questsDone = 0, questsTotal = 1, secretsDone = 0, secretsTotal = 0, flightsDone = 0, flightsTotal = 0 },
            flightPoints = {},
            dbReady = true,
            syncActive = { [788] = true },
            syncCompleted = {},
            activeLog = questLog,
        }
    end,
    ObjectiveAreaPoints = function() return nil end,
}
ZC.UI = { UpdateTracker = function() end, checklist = nil }
ZC.Arrow = {
    SetTarget = function() end,
    SetFlightHint = function() end,
    UpdateNavigation = function() end,
    Create = function() end,
    RestorePosition = function() end,
    currentStop = { id = "obj_q788" },
}
local realSolve = ZC.Router.Solve
ZC.Router.Solve = function(self, ...)
    solveCalls = solveCalls + 1
    return realSolve(self, ...)
end
local realRefresh = ZC.Refresh
ZC.Refresh = function(self, ...)
    refreshCalls = refreshCalls + 1
    return realRefresh(self, ...)
end
local realBroadcast = ZC.Sync.BroadcastState
ZC.Sync.BroadcastState = function(...)
    broadcasts = broadcasts + 1
    return realBroadcast(...)
end

local function flush()
    local guard = 0
    while guard < 800 do
        guard = guard + 1
        local ran = false
        for i = 1, #timers do
            local t = timers[i]
            if t and t.at <= now then
                timers[i] = false
                t.fn()
                ran = true
            end
        end
        if not ran then break end
    end
    local kept = {}
    for i = 1, #timers do if timers[i] then kept[#kept + 1] = timers[i] end end
    timers = kept
end

local worstFrame = 0
local over16, over8 = 0, 0
local function step(dt)
    now = now + dt
    flush()
    local start = os.clock()
    for i = 1, #updates do updates[i](nil, dt) end
    local ms = (os.clock() - start) * 1000
    if ms > worstFrame then worstFrame = ms end
    if ms > 16 then over16 = over16 + 1 end
    if ms > 8 then over8 = over8 + 1 end
    flush()
    -- Finish any sliced rebuild so the next event sees a settled route.
    local guard = 0
    while ZC._refreshCo and guard < 40 do
        guard = guard + 1
        ZC:PumpRefresh(ZC.FRAME_BUDGET_MS)
    end
end

ZC:Refresh()
local baseRefresh, baseScan, baseSolve = refreshCalls, scanCalls, solveCalls

for i = 1, 120 do
    player.x = 45 + i * 0.02
    handlers.OnEvent(nil, "QUEST_LOG_UPDATE")
    handlers.OnEvent(nil, "BAG_UPDATE_DELAYED")
    ZC.Sync.OnMessage("ZCLEAR", "2|H|1412|20|1|0|Player-JAMIE|HUNTER", "PARTY", "Jamie")
    ZC.Sync.OnMessage("ZCLEAR", "2|A|1|788", "PARTY", "Jamie")
    local qAction = ZC.Sync.OnMessage("ZCLEAR", "2|Q|1|788|1:2:8:monster", "PARTY", "Jamie")
    local eAction = ZC.Sync.OnMessage("ZCLEAR", "2|E|1", "PARTY", "Jamie")
    if qAction == "refresh" then
        handlers.OnEvent(nil, "CHAT_MSG_ADDON", "ZCLEAR", "2|Q|1|788|1:2:8:monster", "PARTY", "Jamie")
    end
    if eAction == "refresh" then
        handlers.OnEvent(nil, "CHAT_MSG_ADDON", "ZCLEAR", "2|E|1", "PARTY", "Jamie")
    end
    -- A repeated follow-route packet with the same stops must stay quiet.
    local rAction = ZC.Sync.OnMessage("ZCLEAR", "2|R|1412|1|obj_q788", "PARTY", "Jamie")
    if rAction == "route" then
        handlers.OnEvent(nil, "CHAT_MSG_ADDON", "ZCLEAR", "2|R|1412|1|obj_q788", "PARTY", "Jamie")
    end
    step(1.0)
end

local stormRefresh = refreshCalls - baseRefresh
local stormScan = scanCalls - baseScan
ok(stormRefresh <= 4, string.format("a 120s quest and party storm stays at a handful of refreshes (got %d)", stormRefresh))
ok(stormScan <= 4, string.format("the storm does not rescan the zone every second (got %d)", stormScan))
ok(over16 == 0, string.format("steady walking frames stay under 16 ms (over16=%d worst=%.2f)", over16, worstFrame))
ok(worstFrame < 8, string.format("steady walking frames stay under 8 ms (worst %.2f)", worstFrame))

local reasons = ZoneClearerAPI.GetRefreshReasons()
ok(reasons.enabled == true, "refresh reasons are readable")
ok((reasons.skips.QUEST_LOG_UPDATE or 0) + (reasons.skips.BAG_UPDATE_DELAYED or 0) > 50, "unchanged quest and bag events are skipped")

-- A real objective change still rebuilds once, after the debounce.
questLog[788].objectives[1].numFulfilled = 3
local beforeChange = refreshCalls
handlers.OnEvent(nil, "QUEST_LOG_UPDATE")
step(0.7)
ok(refreshCalls > beforeChange, "a real objective change still refreshes")

-- A real party progress change refreshes once, and a repeat does not.
local beforeParty = refreshCalls
handlers.OnEvent(nil, "CHAT_MSG_ADDON", "ZCLEAR", "2|Q|1|788|1:4:8:monster", "PARTY", "Jamie")
handlers.OnEvent(nil, "CHAT_MSG_ADDON", "ZCLEAR", "2|Q|1|788|1:4:8:monster", "PARTY", "Jamie")
step(0.7)
eq(refreshCalls, beforeParty + 1, "repeated party progress coalesces to one refresh")
local again = ZC.Sync.OnMessage("ZCLEAR", "2|Q|1|788|1:4:8:monster", "PARTY", "Jamie")
eq(again, nil, "the same party progress does not ask again")

-- Outgoing broadcasts stay quiet while the fingerprint is unchanged.
local beforeTx = broadcasts
for _ = 1, 5 do
    ZC:BroadcastSyncIfNeeded(false)
end
eq(broadcasts, beforeTx, "unchanged progress is not broadcast again")

-- Party Sync defaults and the one-time migration.
local fresh = {}
-- ApplyDefaults is local; login migration is the public path.
ZoneClearerDB = { syncGroup = false }
ZC:MigrateSavedVariables()
eq(ZoneClearerDB.syncGroup, true, "an older save with sync off is turned on once")
eq(ZoneClearerDB.syncGroupDefaultOn1206, true, "the one-time sync migration is recorded")
ZoneClearerDB.syncGroup = false
ZC:MigrateSavedVariables()
eq(ZoneClearerDB.syncGroup, false, "an explicit off after the migration stays off")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.20.11", 1, true), "CHANGELOG has a 1.20.11 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")
local core = assert(io.open("ZoneClearer/Core.lua", "r")):read("*a")
ok(core:find("syncGroup = true", 1, true), "new installs default Party Sync on")

print(string.format("after storm refresh=%d scan=%d worstFrame=%.2fms over8=%d over16=%d", stormRefresh, stormScan, worstFrame, over8, over16))
print(string.format("perf_smoothing_1206_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
