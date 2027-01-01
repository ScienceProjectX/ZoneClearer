-- Headless route audit for leveling zones, plus the Crossroads regression.
-- Run from the repo root: lua5.1 tests/route_audit_1182_test.lua
-- Uses a QuestieDB checkout when present, and clones one when the audit needs it.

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

local function exists(path)
    local f = io.open(path, "r")
    if f then f:close() return true end
    return false
end

local dbRoot = os.getenv("QUESTIEDB_DIR") or "/tmp/QuestieDB"
if not exists(dbRoot .. "/data/Forever/foreverQuestDB.lua") then
    os.execute("git clone --depth 1 https://github.com/Questie/QuestieDB.git " .. dbRoot .. " >/tmp/questiedb-clone.log 2>&1")
end
if not exists(dbRoot .. "/data/Forever/foreverQuestDB.lua") then
    print("route_audit_1182_test: skipped (QuestieDB Forever data not found)")
    os.exit(0)
end

local function loadDB(path, field)
    QuestieDB = QuestieDB or {}
    QuestieLoader = { ImportModule = function() return QuestieDB end }
    assert(loadfile(path))()
    return assert(loadstring(QuestieDB[field]))()
end

local quests = loadDB(dbRoot .. "/data/Forever/foreverQuestDB.lua", "questData")
local qkeys = QuestieDB.questKeys
local npcs = loadDB(dbRoot .. "/data/Forever/foreverNpcDB.lua", "npcData")
local nkeys = QuestieDB.npcKeys
local items = loadDB(dbRoot .. "/data/Forever/foreverItemDB.lua", "itemData")
local ikeys = QuestieDB.itemKeys
local objects = loadDB(dbRoot .. "/data/Forever/foreverObjectDB.lua", "objectData")
local okeys = QuestieDB.objectKeys

local function entityGet(store, keys)
    return function(id, field)
        local row = store[tonumber(id) or id]
        if not row then return nil end
        local idx = keys[field]
        if not idx then return nil end
        return row[idx]
    end
end
local function allIds(store)
    local ids = {}
    for id in pairs(store) do ids[#ids + 1] = id end
    table.sort(ids)
    return ids
end

QuestDB = { Get = entityGet(quests, qkeys), GetAllIds = function() return allIds(quests) end }
NpcDB = { Get = entityGet(npcs, nkeys), GetAllIds = function() return allIds(npcs) end }
ItemDB = { Get = entityGet(items, ikeys), GetAllIds = function() return allIds(items) end }
ObjectDB = { Get = entityGet(objects, okeys), GetAllIds = function() return allIds(objects) end }

local function extractReturn(path, marker)
    local f = assert(io.open(path, "r"))
    local text = f:read("*a")
    f:close()
    local a = assert(text:find(marker, 1, true), marker)
    local b = assert(text:find("}]]", a, true))
    return assert(loadstring(text:sub(a + #marker, b)))()
end
local ZoneDB = { private = {
    areaIdToUiMapId = extractReturn(dbRoot .. "/support/Forever/Zones/areaIdToUiMapId.lua", "ZoneDB.private.areaIdToUiMapId = [["),
    uiMapIdToAreaId = extractReturn(dbRoot .. "/support/Forever/Zones/uiMapIdToAreaId.lua", "ZoneDB.private.uiMapIdToAreaId = [["),
} }
LibQuestieDB = {
    Support = { Get = function(name) if name == "ZoneDB" then return ZoneDB end end },
    Enum = { npcFlags = { FLIGHT_MASTER = 8 } },
}

ZoneClearerDB = {
    hubRouting = true, includeFlights = true, includeGray = true, includeGroup = false,
    ignoredStops = {}, suppressedQuests = {}, suppressedLog = {},
}
ZoneClearerAccount = {}

local player = { level = 13, race = "Tauren", raceID = 6, class = "Druid", classFile = "DRUID", faction = "Horde", x = 0.521, y = 0.306, map = 1413 }
function UnitName() return "Shaun" end
function UnitRace() return player.race, player.race, player.raceID end
function UnitClass() return player.class, player.classFile end
function UnitFactionGroup() return player.faction end
function UnitLevel() return player.level end
function GetTime() return 100 end
function IsInRaid() return false end
function IsInGroup() return false end

local completed = {}
local questLog = {}
C_QuestLog = {
    IsQuestFlaggedCompleted = function(qid) return completed[qid] == true end,
    GetNumQuestLogEntries = function()
        local n = 0
        for _ in pairs(questLog) do n = n + 1 end
        return n, n
    end,
    GetInfo = function(i)
        local idx = 0
        for qid, info in pairs(questLog) do
            idx = idx + 1
            if idx == i then
                return { questID = qid, title = info.title, isHeader = false, isComplete = info.isComplete }
            end
        end
    end,
    IsComplete = function(qid) return questLog[qid] and questLog[qid].isComplete end,
    IsOnQuest = function(qid) return questLog[qid] ~= nil end,
    GetQuestObjectives = function(qid) return questLog[qid] and questLog[qid].objectives or {} end,
    GetMaxNumQuestsCanAccept = function() return 40 end,
}
function GetNumQuestLogEntries()
    local n = 0
    for _ in pairs(questLog) do n = n + 1 end
    return n, n
end

C_Map = {
    GetBestMapForUnit = function() return player.map end,
    GetPlayerMapPosition = function()
        return { GetXY = function() return player.x, player.y end }
    end,
    GetMapWorldSize = function(mapID)
        if mapID == 1413 then return 10133.33, 6756.25 end
        return 4000, 2666
    end,
}
C_SkillInfo = {
    GetSkillLineInfoByID = function(id)
        if id == 182 then return { rank = 75, isHeader = false } end
        return { rank = 0, isHeader = false }
    end,
}

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
ZC.QuestData:Init()
ZC.QuestData.zoneIndexCache = {}

local opts = {
    includeGray = true, includeSecrets = true, includeFlights = true,
    includeDungeons = false, includeGroup = false, includeQuests = true,
}

local function resetWorld()
    for k in pairs(completed) do completed[k] = nil end
    for k in pairs(questLog) do questLog[k] = nil end
    ZC.QuestData.zoneIndexCache = {}
end

local function accept(qid, objectives)
    questLog[qid] = { title = QuestDB.Get(qid, "name"), isComplete = false, objectives = objectives or {} }
end

local function scanAndRoute(mapID, x, y)
    player.map = mapID
    player.x, player.y = x / 100, y / 100
    local scan = ZC.QuestData:ScanZone(mapID, opts)
    for i = 1, #(scan.flightPoints or {}) do
        scan.flightPoints[i].known = true
    end
    ZC.Router.flightPoints = scan.flightPoints
    ZC.Router.hubRouting = true
    ZC.Router.townHubs = ZC.QuestData:BuildTownHubs(mapID, scan, player.faction)
    local route = ZC.Router:Solve(mapID, scan.stops, x, y, {}, nil, scan.slotInfo)
    return scan, route
end

local function hasQuest(list, qid, kind)
    for i = 1, #(list or {}) do
        if list[i].questID == qid and (not kind or list[i].kind == kind) then return list[i] end
    end
    return nil
end

-- Crossroads: accepted explore and collect objectives must be route stops,
-- and the first stop must be nearby work rather than a Ratchet flight.
resetWorld()
player.level, player.race, player.raceID = 13, "Tauren", 6
player.class, player.classFile, player.faction = "Druid", "DRUID", "Horde"
accept(870, { { text = "Explore the waters of the Forgotten Pools", finished = false, type = "event" } })
accept(844, { { text = "Plainstrider Beak: 0/7", finished = false, numFulfilled = 0, numRequired = 7, type = "item" } })
local scan, route = scanAndRoute(1413, 52.1, 30.6)
ok(hasQuest(scan.stops, 870, "OBJECTIVE"), "The Forgotten Pools explore objective is a Barrens stop")
ok(hasQuest(scan.stops, 844, "OBJECTIVE"), "Plainstrider Menace collect objective is a Barrens stop")
local forgottenLater = false
for i = 1, #(ZC.Router.laterLoopStops or {}) do
    if ZC.Router.laterLoopStops[i].questID == 870 then forgottenLater = true end
end
ok(hasQuest(route, 870) or forgottenLater, "The Forgotten Pools stays on the route or the next loop")
ok(hasQuest(route, 844), "Plainstrider Menace stays on the route")

local nearbyPickup = {
    [871] = "Disrupt the Attacks",
    [867] = "Harpy Raiders",
    [869] = "Raptor Thieves",
    [848] = "Fungal Spores",
    [6361] = "A Bundle of Hides",
}
for qid, name in pairs(nearbyPickup) do
    local stop = hasQuest(scan.stops, qid, "PICKUP")
    ok(stop ~= nil, name .. " is available to a level 13 Tauren Druid at the Crossroads")
end
local lost = ZC.QuestData:GetQuestHideReason(4921, ZC.QuestData:GetPlayerContext(), opts, {})
eq(lost, "your level is too low", "Lost in Battle stays hidden until level 14")

local first = route[1]
ok(first ~= nil, "Crossroads route has a first stop")
local firstYards = first and ZC.Router:DistanceYards(1413, 52.1, 30.6, first.x, first.y) or 99999
ok(firstYards < 400, "Crossroads first stop is nearby work, not a Ratchet flight")
ok(first and first.x < 58, "Crossroads first stop is not in the Ratchet cluster")

-- Flight savings must not outrank nearby work.
local nearFlight = false
if first and firstYards > 400 then nearFlight = true end
ok(not nearFlight, "the flight heuristic does not send the player away while nearby work remains")

local hubs = {
    { map = 1411, name = "Durotar", faction = "Horde", race = "Orc", raceID = 2, class = "Warrior", classFile = "WARRIOR", level = 6, x = 51.5, y = 41.6 },
    { map = 1412, name = "Mulgore", faction = "Horde", race = "Tauren", raceID = 6, class = "Druid", classFile = "DRUID", level = 6, x = 47.0, y = 60.2 },
    { map = 1420, name = "Tirisfal Glades", faction = "Horde", race = "Undead", raceID = 5, class = "Mage", classFile = "MAGE", level = 6, x = 60.6, y = 51.8 },
    { map = 1413, name = "The Barrens", faction = "Horde", race = "Tauren", raceID = 6, class = "Druid", classFile = "DRUID", level = 14, x = 52.1, y = 30.6 },
    { map = 1442, name = "Stonetalon Mountains", faction = "Horde", race = "Tauren", raceID = 6, class = "Druid", classFile = "DRUID", level = 20, x = 45.1, y = 59.8 },
    { map = 1440, name = "Ashenvale", faction = "Horde", race = "Orc", raceID = 2, class = "Hunter", classFile = "HUNTER", level = 22, x = 73.2, y = 61.5 },
    { map = 1441, name = "Thousand Needles", faction = "Horde", race = "Tauren", raceID = 6, class = "Druid", classFile = "DRUID", level = 26, x = 45.1, y = 49.1 },
    { map = 1424, name = "Hillsbrad Foothills", faction = "Horde", race = "Undead", raceID = 5, class = "Mage", classFile = "MAGE", level = 22, x = 62.3, y = 20.1 },
    { map = 1429, name = "Elwynn Forest", faction = "Alliance", race = "Human", raceID = 1, class = "Warrior", classFile = "WARRIOR", level = 6, x = 42.1, y = 65.9 },
    { map = 1426, name = "Dun Morogh", faction = "Alliance", race = "Dwarf", raceID = 3, class = "Hunter", classFile = "HUNTER", level = 6, x = 46.7, y = 53.8 },
    { map = 1438, name = "Teldrassil", faction = "Alliance", race = "NightElf", raceID = 4, class = "Druid", classFile = "DRUID", level = 6, x = 55.6, y = 59.8 },
    { map = 1436, name = "Westfall", faction = "Alliance", race = "Human", class = "Warrior", classFile = "WARRIOR", raceID = 1, level = 12, x = 56.0, y = 47.4 },
    { map = 1432, name = "Loch Modan", faction = "Alliance", race = "Dwarf", raceID = 3, class = "Hunter", classFile = "HUNTER", level = 14, x = 35.5, y = 48.4 },
    { map = 1439, name = "Darkshore", faction = "Alliance", race = "NightElf", raceID = 4, class = "Druid", classFile = "DRUID", level = 14, x = 37.0, y = 44.1 },
    { map = 1433, name = "Redridge Mountains", faction = "Alliance", race = "Human", raceID = 1, class = "Warrior", classFile = "WARRIOR", level = 18, x = 26.6, y = 46.6 },
    { map = 1431, name = "Duskwood", faction = "Alliance", race = "Human", raceID = 1, class = "Warrior", classFile = "WARRIOR", level = 22, x = 75.8, y = 45.3 },
    { map = 1437, name = "Wetlands", faction = "Alliance", race = "Dwarf", raceID = 3, class = "Hunter", classFile = "HUNTER", level = 22, x = 10.1, y = 56.9 },
}

local findings = {}
local function note(zone, state, detail)
    findings[#findings + 1] = zone .. " | " .. state .. " | " .. detail
end

local function nearestStopYards(routeStops, mapID, x, y)
    local best = math.huge
    for i = 1, #(routeStops or {}) do
        local s = routeStops[i]
        if s.x and s.y then
            local d = ZC.Router:DistanceYards(mapID, x, y, s.x, s.y)
            if d < best then best = d end
        end
    end
    return best
end

for zi = 1, #hubs do
    local hub = hubs[zi]
    player.level, player.race, player.raceID = hub.level, hub.race, hub.raceID
    player.class, player.classFile, player.faction = hub.class, hub.classFile, hub.faction
    resetWorld()
    local freshScan = ZC.QuestData:ScanZone(hub.map, opts)
    local offered = {}
    for i = 1, #freshScan.stops do
        local s = freshScan.stops[i]
        if s.kind == "PICKUP" and s.questID and ZC.Router:DistanceYards(hub.map, hub.x, hub.y, s.x, s.y) <= 250 then
            offered[#offered + 1] = s.questID
        end
    end
    table.sort(offered)

    local states = { "fresh", "partway", "near completion" }
    for si = 1, #states do
        resetWorld()
        local take = math.min(4, #offered)
        if states[si] == "near completion" then
            -- Finish most local pickups, leave the last one accepted.
            for i = 1, math.max(0, take - 1) do completed[offered[i]] = true end
            if offered[take] then accept(offered[take], {}) end
        else
            for i = 1, take do accept(offered[i], {}) end
            if states[si] == "partway" and offered[1] then
                completed[offered[1]] = true
                questLog[offered[1]] = nil
            end
        end
        local stateScan, stateRoute = scanAndRoute(hub.map, hub.x, hub.y)
        local top = stateRoute[1]
        if top then
            local topYards = ZC.Router:DistanceYards(hub.map, hub.x, hub.y, top.x, top.y)
            local nearYards = nearestStopYards(stateScan.stops, hub.map, hub.x, hub.y)
            if topYards > 400 and nearYards <= 400 then
                note(hub.name, states[si], string.format("first stop %s is %.0f yd while work remains %.0f yd away", top.name or "?", topYards, nearYards))
            end
        end
        -- Accepted local quests with unfinished objectives should produce a stop.
        for qid, info in pairs(questLog) do
            if not info.isComplete then
                local obj = hasQuest(stateScan.stops, qid, "OBJECTIVE") or hasQuest(stateScan.stops, qid, "TURNIN")
                local outbound = hasQuest(stateScan.outboundStops, qid)
                if not obj and not outbound then
                    local objs = ZC.QuestData:GetObjectiveStopsInMap(qid, hub.map, info.objectives, hub.x, hub.y)
                    if #objs == 0 then
                        note(hub.name, states[si], "accepted quest " .. tostring(info.title) .. " has no local objective stop")
                    end
                end
            end
        end
    end
end

print("route audit findings: " .. #findings)
for i = 1, #findings do print("FINDING " .. findings[i]) end
eq(#findings, 0, "leveling hubs do not start far away while nearby work remains")

print(string.format("route_audit_1182_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
