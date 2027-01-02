-- v1.16.1 Stellar Cartography Beacon bug-report hook.
-- Run from the repo root: lua5.1 tests/bugreport_1161_test.lua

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

local chat = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) chat[#chat + 1] = msg end }
function GetTime() return 12 end
function UnitName() return "Stellar", "MoonGuard" end
function GetRealmName() return "MoonGuard" end
function UnitRace() return "Tauren", "Tauren", 6 end
function UnitClass() return "Warrior", "WARRIOR" end
function UnitLevel() return 8 end
function UnitFactionGroup() return "Horde" end
function GetZoneText() return "Mulgore" end
function GetBuildInfo() return "1.60.1", "x", "x", "71619" end

ZoneClearerDB = { targetMapID = 1412, ignoredStops = {} }
ZoneClearerAccount = { chars = {} }

local ZC = {}
assert(loadfile("ZoneClearer/BugReport.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/UI.lua"))("ZoneClearer", ZC)

ZC.GetAddonVersion = function() return "1.16.1" end
ZC.Print = function(_, msg) chat[#chat + 1] = msg end
ZC.QuestData = {
    GetPlayerMapAndPos = function() return 1412, 33.1, 65.8 end,
    GetZoneName = function(_, id) return id == 1412 and "Mulgore" or "Zone" end,
    IsQuestieDBReady = function() return true end,
}
ZC.debugLog = {
    "12:00:01 Addon loaded",
    "12:00:02 Stellar logged in",
    "12:00:03 MoonGuard realm note",
    "12:00:04 Refresh",
    "12:00:05 Scan",
    "12:00:06 Trail",
    "12:00:07 Arrow",
    "12:00:08 Quest",
    "12:00:09 Flight",
    "12:00:10 Book",
    "12:00:11 Extra old line",
}

---------------------------------------------------------------------------
-- Return shape and name scrubbing
---------------------------------------------------------------------------
ok(type(ZoneClearer_GetBugReport) == "function", "global ZoneClearer_GetBugReport exists")
ok(type(_G.ZoneClearer_GetBugReport) == "function", "GetBugReport is stored on the global table")

local report = ZoneClearer_GetBugReport()
eq(type(report), "table", "bug report is a table")
eq(report.message, "ZoneClearer /zc bug report v1.16.1", "message is the one-line summary")
eq(type(report.stack), "string", "stack is the diagnostics dump text")
eq(type(report.logs), "table", "logs is a table")
ok(#report.logs <= 10, "logs keep at most 10 recent lines")
eq(#report.logs, 10, "logs keep the 10 most recent lines")
eq(report.logs[1], "12:00:02 Stellar logged in" and report.logs[1], "logs start at the oldest of the last 10")
ok(report.stack:find("ZoneClearer v1.16.1", 1, true), "dump reuses the /zc bug builder")
ok(report.stack:find("Player: Tauren Warrior, level 8, Horde", 1, true), "anonymous player line keeps race, class, level, and faction")
eq(report.stack:find("Stellar", 1, true), nil, "dump drops the character name")
eq(report.stack:find("MoonGuard", 1, true), nil, "dump drops the realm")
eq(table.concat(report.logs, "\n"):find("Stellar", 1, true), nil, "logs drop the character name")
eq(table.concat(report.logs, "\n"):find("MoonGuard", 1, true), nil, "logs drop the realm")

local named = ZC.UI:BuildDiagnosticsText()
ok(named:find("Player: Tauren Stellar Warrior, level 8, Horde", 1, true), "plain /zc bug dump still shows the character name")

---------------------------------------------------------------------------
-- No-op path without the beacon
---------------------------------------------------------------------------
_G.StellarCartographyBeaconErrorReport = nil
StellarCartographyBeaconErrorReport = nil
eq(ZC.BugReport:BeaconReady(), false, "beacon is absent")
eq(ZC.BugReport:Send(), false, "send no-ops without the beacon")
ok(chat[#chat]:find("isn't installed", 1, true), "send says the beacon isn't installed")
eq(ZC.BugReport:HintLine(), nil, "no send hint without the beacon")
ZC.BugReport:_ResetDedupe()
eq(ZC:ForwardLuaError("boom"), false, "error forwarding no-ops without the beacon")

---------------------------------------------------------------------------
-- Send path and error dedupe with the beacon
---------------------------------------------------------------------------
local signals, reports = 0, {}
_G.StellarCartographyBeaconErrorReport = {
    OnZoneClearerSignal = function(arg)
        signals = signals + 1
        eq(arg, nil, "OnZoneClearerSignal is called with nil")
    end,
    ReportLuaError = function(addon, message, stack)
        reports[#reports + 1] = { addon = addon, message = message, stack = stack }
    end,
}
eq(ZC.BugReport:BeaconReady(), true, "beacon is present")
ok(ZC.BugReport:HintLine():find("/zc bug send", 1, true), "hint mentions /zc bug send")
eq(ZC.BugReport:Send(), true, "send calls the beacon")
eq(signals, 1, "beacon signal is sent once")
ok(chat[#chat]:find("Bug report sent through Stellar Cartography", 1, true), "send prints the success line")

ZC.BugReport:_ResetDedupe()
eq(ZC:ForwardLuaError("Refresh failed"), true, "first caught error is forwarded")
eq(ZC:ForwardLuaError("Refresh failed"), false, "the same error message is not forwarded again")
eq(ZC:ForwardLuaError("Other failure"), true, "a different error message is forwarded")
eq(#reports, 2, "dedupe keeps one report per message")
eq(reports[1].addon, "ZoneClearer", "forwarded errors name ZoneClearer")
eq(reports[1].message, "Refresh failed", "forwarded error keeps the message")

local function boom() error("caught once") end
local okCatch = ZC:Catch(boom)
eq(okCatch, false, "Catch reports a failed call")
eq(#reports, 3, "Catch forwards the error")
ZC:Catch(boom)
eq(#reports, 3, "Catch uses the same message dedupe")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
ok(toc:find("BugReport.lua", 1, true), "TOC loads BugReport.lua")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.16.1", 1, true), "CHANGELOG has a 1.16.1 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

local core = assert(io.open("ZoneClearer/Core.lua", "r")):read("*a")
ok(core:find('cmd == "bug send"', 1, true), "slash command handles /zc bug send")
eq(core:find("seterrorhandler", 1, true), nil, "core does not replace the global error handler")
local bug = assert(io.open("ZoneClearer/BugReport.lua", "r")):read("*a")
eq(bug:find("seterrorhandler", 1, true), nil, "bug report does not add a global error handler")
eq(bug:find("hooksecurefunc", 1, true), nil, "bug report does not hook Blizzard functions")

print(string.format("bugreport_1161_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
