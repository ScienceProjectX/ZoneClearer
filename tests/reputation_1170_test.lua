-- v1.17.0 zone reputation rows.
-- Run from the repo root: lua5.1 tests/reputation_1170_test.lua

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

ZoneClearerDB = { targetMapID = 1451 }
function UnitFactionGroup() return "Horde" end
function GetTime() return 10 end

local quests = {
    [101] = { reputationReward = { { 76, 250 }, { 72, 250 }, { 609, 100 } } },
    [102] = { reputationReward = { { 76, 150 } } },
    [103] = { reputationReward = { { 72, 500 } } },
    [104] = { reputationReward = { { 609, -50 } } },
}
local completed = { [102] = true }

_G.QuestDB = {
    Get = function(id, key)
        local q = quests[id]
        return q and q[key]
    end,
}

local ZC = {
    QuestData = {
        IsQuestCompleted = function(_, id) return completed[id] == true end,
        GetCandidateQuestIDsForZone = function() return { 101, 102, 103, 104 } end,
    },
}
assert(loadfile("ZoneClearer/ZoneRep.lua"))("ZoneClearer", ZC)
local ZoneRep = ZC.ZoneRep

ok(ZoneRep:IsEnabled() == false, "zone reputation is off by default")
ZoneClearerDB.showZoneRep = nil
ok(ZoneRep:IsEnabled() == false, "missing setting stays off")

local found = ZoneRep:CollectFromQuests({ 101, 102, 103, 104 }, "Horde")
eq(found[76], 400, "Orgrimmar rewards from Horde quests are collected")
eq(found[609], 100, "positive Cenarion reward is collected")
eq(found[72], nil, "Stormwind is hidden for Horde")
eq(found[87], nil, "negative or missing rewards are not collected")

local alliance = ZoneRep:CollectFromQuests({ 101, 103 }, "Alliance")
eq(alliance[72], 750, "Stormwind rewards are collected for Alliance")
eq(alliance[76], nil, "Orgrimmar is hidden for Alliance")

local zone = ZoneRep:CollectZoneFactions(1451, { 101 }, "Horde")
eq(zone[609], 100, "Silithus keeps Cenarion Circle from quest rewards")
local felwood = ZoneRep:CollectZoneFactions(1448, {}, "Horde")
eq(felwood[576], 0, "Felwood adds Timbermaw Hold from the zone list")

local avail = ZoneRep:AvailableRep(1451, { 101, 102, 103, 104 }, "Horde")
eq(avail[76], 250, "completed Orgrimmar quests are left out of the remaining sum")
eq(avail[609], 100, "remaining Cenarion reputation is summed")
eq(avail[72], nil, "opposing city reputation is not summed")

local rows, total = ZoneRep:BuildRows(1451)
ok(#rows >= 2, "zone rows include collected factions")
eq(total, 350, "available total is the remaining positive rewards")

local lines = ZoneRep:DiagLines()
ok(lines[1]:find("off", 1, true), "diagnostics say zone reputation is off")
ZoneClearerDB.showZoneRep = true
lines = ZoneRep:DiagLines()
ok(lines[1]:find("on", 1, true), "diagnostics say zone reputation is on")
ok(lines[3]:find("350", 1, true), "diagnostics include the available sum")

local core = assert(io.open("ZoneClearer/Core.lua")):read("*a")
ok(core:find("showZoneRep = false", 1, true), "default setting is off")
local ui = assert(io.open("ZoneClearer/UI.lua")):read("*a")
ok(ui:find("Show zone reputation", 1, true), "options include Show zone reputation")
local toc = assert(io.open("ZoneClearer/ZoneClearer.toc")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
ok(toc:find("ZoneRep.lua", 1, true), "TOC loads ZoneRep.lua")
local changelog = assert(io.open("CHANGELOG.md")):read("*a")
ok(changelog:find("## v1.17.0", 1, true), "CHANGELOG has a 1.17.0 section")
ok(not changelog:match("## v1%.17%.0.-\n## v"):find("`", 1, true), "1.17.0 notes have no backticks")

print(string.format("reputation_1170_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
