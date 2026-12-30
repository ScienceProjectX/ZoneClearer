-- v1.14.0 checklist skip ids, town hubs, options panel, and overview fill.
-- Run from the repo root: lua5.1 tests/features_114_test.lua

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

ZoneClearerDB = {
    ignoredStops = {},
    hubRouting = true,
    overviewBackground = true,
    zoneOverview = {},
    targetMapID = 1413,
    includeGroup = false,
}
function GetTime() return 10 end
DEFAULT_CHAT_FRAME = { AddMessage = function() end }
SlashCmdList = {}
function CreateFrame()
    local f = { scripts = {} }
    function f:RegisterEvent() end
    function f:SetScript(name, fn) self.scripts[name] = fn end
    function f:Hide() end
    function f:Show() end
    function f:IsShown() return false end
    return f
end

local ZC = {}
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Core.lua"))("ZoneClearer", ZC)

ZC.lastScan = {
    mapID = 1413,
    stops = {
        { id = "obj_q200_c55", questID = 200, kind = "OBJECTIVE", name = "Collect Ears" },
        { id = "obj_q200_c56", questID = 200, kind = "OBJECTIVE", name = "Collect Ears" },
        { id = "pickup_q201", questID = 201, kind = "PICKUP", name = "Other" },
    },
    outboundStops = {},
}
ZC.lastRoute = ZC.lastScan.stops
ZC.Refresh = function() end
local skipped = ZC:SkipQuestStops(200, "Collect Ears")
eq(skipped, 2, "checklist skip marks both real objective stops")
eq(ZoneClearerDB.ignoredStops["obj_q200_c55"], true, "first objective stop is skipped")
eq(ZoneClearerDB.ignoredStops["obj_q200_c56"], true, "second objective stop is skipped")
eq(ZoneClearerDB.ignoredStops["obj_q200"], nil, "shortened objective id is not used")
eq(ZoneClearerDB.ignoredStops["pickup_q201"], nil, "other quest stays on the route")
eq(ZC:CanSkipStop({ id = "player_corpse", kind = "CORPSE" }), false, "corpse stays unskippable")

local QD = ZC.QuestData
QD.IsQuestieDBReady = function() return false end
QD.GetFlightMastersForZone = function()
    return { { x = 50, y = 50 } }
end
local hubs = QD:BuildTownHubs(1413, {
    stops = {
        { kind = "PICKUP", x = 51, y = 50 },
        { kind = "TURNIN", x = 52, y = 51 },
        { kind = "OBJECTIVE", x = 80, y = 80 },
        { kind = "PICKUP", x = 20, y = 20 },
    },
}, "Horde")
ok(#hubs >= 1, "town hubs include the flight and nearby quest stops")
local nearTown = false
for i = 1, #hubs do
    if math.abs(hubs[i].x - 51) < 4 and math.abs(hubs[i].y - 50) < 4 then nearTown = true end
end
ok(nearTown, "nearby pickup and turn-in cluster with the town hub")
local cached = QD:BuildTownHubs(1413, { stops = {} }, "Horde")
ok(QD.townHubCache["1413:Horde"] ~= nil, "static town hubs are cached per zone")
ok(type(cached) == "table", "cached hub build still returns hubs")

local core = assert(io.open("ZoneClearer/Core.lua", "r")):read("*a")
ok(core:find("SkipQuestStops", 1, true), "checklist skip uses real quest stops")
ok(core:find("OverviewBackgroundStep", 1, true), "overview fill runs as a background step")
ok(core:find("/zc options", 1, true), "help lists the options command")
ok(core:find("overviewBackground", 1, true), "overview fill is a saved setting")

local ui = assert(io.open("ZoneClearer/UI.lua", "r")):read("*a")
ok(ui:find("skipQuestID", 1, true), "checklist rows skip by quest id")
ok(ui:find("RegisterCanvasLayoutCategory", 1, true), "options panel registers with the Forever settings canvas")
ok(ui:find("Fill Overview", 1, true), "options include the overview fill setting")
ok(ui:find("Group / Elite", 1, true), "options include Group and Elite")

ZoneClearerDB.zoneOverview = { [1413] = { stale = false } }
ZoneClearerDB.targetMapID = 1413
local nextMap = ZC:NextOverviewMap()
ok(nextMap ~= nil and nextMap ~= 1413, "overview fill picks an unvisited zone")
ZC.QuestData.ScanZone = function(_, mapID)
    return { mapID = mapID, zoneName = "Test", stats = { questsTotal = 4, questsDone = 1, secretsTotal = 0, secretsDone = 0, recipesTotal = 0, recipesDone = 0, petsTotal = 0, petsDone = 0, trainersTotal = 0, trainersDone = 0 } }
end
ZC.inCombat = true
eq(ZC:OverviewBackgroundStep(), false, "overview fill waits while in combat")
ZC.inCombat = false
ok(ZC:OverviewBackgroundStep(), "overview fill scans one idle zone")
ok(ZoneClearerDB.zoneOverview[nextMap] ~= nil, "filled zone is cached")
ZC:MarkOverviewStale()
eq(ZoneClearerDB.zoneOverview[nextMap].stale, true, "quest or bag changes mark cached zones stale")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.12", 1, true), "TOC version is 1.15.12")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.14.0", 1, true), "CHANGELOG has a 1.14.0 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("features_114_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
