-- Debug error buffer, performance summary, and telemetry API.
-- Run from the repo root: lua5.1 tests/debug_api_1204_test.lua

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

local simTime = 10
function GetTime() return simTime end
function debugprofilestop() return simTime * 1000 end

local prevCalled = 0
local prevHandler
function geterrorhandler() return prevHandler end
function seterrorhandler(fn) prevHandler = fn end
prevHandler = function() prevCalled = prevCalled + 1 end

ZoneClearerDB = { debugLogging = true }
local ZC = {}
function ZC:GetAddonVersion() return "1.20.4" end
function ZC:Print() end
assert(loadfile("ZoneClearer/Debug.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/API.lua"))("ZoneClearer", ZC)
local API = ZoneClearerAPI
local Debug = ZC.Debug

eq(API.GetDebugLogging(), true, "debug logging defaults on")
ok(type(API.GetDebugErrors) == "function", "GetDebugErrors exists")
ok(type(API.GetPerfSummary) == "function", "GetPerfSummary exists")

Debug:_Reset()
Debug:RecordError("ZoneClearer/Arrow.lua:12: boom", "ZoneClearer/Arrow.lua:12: in function UpdateNavigation\nZoneClearer/Core.lua:1: in main chunk")
Debug:RecordError("ZoneClearer/Arrow.lua:12: boom", "ZoneClearer/Arrow.lua:12: in function UpdateNavigation")
local all = API.GetDebugErrors()
eq(all.enabled, true, "error read reports sharing on")
eq(#all.entries, 1, "a repeated error stays one buffer entry")
eq(all.entries[1].count, 2, "a repeated error raises the count")
eq(all.entries[1].message, "ZoneClearer/Arrow.lua:12: boom", "the error message is kept")
ok(all.entries[1].stack:find("UpdateNavigation", 1, true), "the first stack lines are kept")
eq(all.entries[1].version, "1.20.4", "the error entry includes the ZoneClearer version")
ok(all.entries[1].firstTime == 10 and all.entries[1].lastTime == 10, "the error entry includes first and last time")

local firstSeq = all.entries[1].seq
simTime = 12
Debug:RecordError("ZoneClearer/Arrow.lua:12: boom")
local newer = API.GetDebugErrors(firstSeq)
eq(#newer.entries, 1, "sinceId returns a repeated error after its seq changes")
eq(newer.entries[1].count, 3, "the newer read sees the updated count")
eq(#API.GetDebugErrors(newer.nextSeq - 1).entries, 0, "sinceId skips entries already read")

for i = 1, 25 do
    Debug:RecordError("ZoneClearer error " .. i)
end
local capped = API.GetDebugErrors()
eq(#capped.entries, 20, "the error buffer keeps the last 20 entries")

-- The error hook records ZoneClearer errors and still calls the previous handler.
local before = prevCalled
prevHandler("Interface\\AddOns\\OtherAddon\\Other.lua:3: nope")
eq(prevCalled, before + 1, "another addon's error still reaches the previous handler")
local afterOther = API.GetDebugErrors()
local sawOther = false
for i = 1, #afterOther.entries do
    if afterOther.entries[i].message:find("OtherAddon", 1, true) then sawOther = true end
end
eq(sawOther, false, "another addon's error is not stored")

prevHandler("Interface\\AddOns\\ZoneClearer\\Core.lua:9: broken")
local afterZc = API.GetDebugErrors()
local sawZc = false
for i = 1, #afterZc.entries do
    if afterZc.entries[i].message:find("ZoneClearer", 1, true) then sawZc = true end
end
ok(sawZc, "a ZoneClearer error is stored")
ok(prevCalled >= before + 2, "a ZoneClearer error still reaches the previous handler")

Debug:_Reset()
simTime = 20
local t0 = Debug:PerfNow()
simTime = 20.020
Debug:NotePerf("arrow", t0)
local summary = API.GetPerfSummary()
eq(summary.windowSeconds, 60, "the perf summary covers 60 seconds")
ok(summary.subsystems.arrow.calls >= 1, "the arrow subsystem records a call")
ok(summary.subsystems.arrow.worstMs >= 8, "a slow arrow call is counted")
ok(summary.subsystems.arrow.over8 >= 1, "calls over 8 ms are counted")
ok(summary.subsystems.pathfinder ~= nil, "the pathfinder subsystem is present")
ok(summary.subsystems.pins ~= nil, "the pins subsystem is present")
ok(summary.subsystems.snapshot ~= nil, "the snapshot subsystem is present")

ZoneClearerDB.debugLogging = false
eq(API.GetDebugLogging(), false, "debug logging can be turned off")
eq(#API.GetDebugErrors().entries, 0, "errors are hidden when debug logging is off")
eq(next(API.GetPerfSummary().subsystems), nil, "the perf summary is empty when debug logging is off")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.4", 1, true), "TOC version is 1.20.4")
ok(toc:find("Debug.lua", 1, true), "TOC loads Debug.lua")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.20.4", 1, true), "CHANGELOG has a 1.20.4 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")
local contract = assert(io.open("docs/ZC-TELEMETRY-API-CONTRACT.md", "r")):read("*a")
ok(contract:find("GetDebugErrors(sinceId)", 1, true), "the contract names GetDebugErrors")
ok(contract:find("GetPerfSummary()", 1, true), "the contract names GetPerfSummary")
ok(contract:find("GetDebugLogging()", 1, true), "the contract names GetDebugLogging")

print(string.format("debug_api_1204_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
