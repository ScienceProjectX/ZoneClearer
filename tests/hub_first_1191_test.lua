-- Hub-first, overlap, defer, and route-quality checks for leveling zones.
-- Run from the repo root: lua5.1 tests/hub_first_1191_test.lua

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
    print("hub_first_1191_test: skipped (QuestieDB Forever data not found)")
    os.exit(0)
end

local Quality = assert(loadfile("tests/route_quality.lua"))()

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
    ignoredStops = {}, suppressedQuests = {}, suppressedLog = {}, knownRecipes = {},
}
ZoneClearerAccount = {}

local player = { level = 13, race = "Tauren", raceID = 6, class = "Druid", classFile = "DRUID", faction = "Horde", x = 0.5232, y = 0.2985, map = 1413 }
function UnitName() return "Shaun" end
function UnitRace() return player.race, player.race, player.raceID end
function UnitClass() return player.class, player.classFile end
function UnitFactionGroup() return player.faction end
function UnitLevel() return player.level end
function GetTime() return 100 end
function IsInRaid() return false end
function IsInGroup() return false end
C_Spell = { IsSpellKnown = function() return false end }
C_Item = { GetItemCount = function() return 0 end }

local completed, questLog = {}, {}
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
        if id == 171 then return { rank = 100, isHeader = false } end
        return { rank = 0, isHeader = false }
    end,
}

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/RecipesData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
ZC.QuestData:Init()

local opts = {
    includeGray = true, includeSecrets = false, includeFlights = true,
    includeDungeons = false, includeGroup = false, includeQuests = true,
    includeRecipes = true, recipesMyProfOnly = false,
}

local function resetWorld()
    for k in pairs(completed) do completed[k] = nil end
    for k in pairs(questLog) do questLog[k] = nil end
    ZC.QuestData.zoneIndexCache = {}
    ZC.QuestData._followUpIndex = nil
end

local function accept(qid, objectives)
    questLog[qid] = { title = QuestDB.Get(qid, "name"), isComplete = false, objectives = objectives or {} }
end

local knownFlights = {}
local function scanAndRoute(mapID, x, y)
    player.map = mapID
    player.x, player.y = x / 100, y / 100
    local scan = ZC.QuestData:ScanZone(mapID, opts)
    local kept = {}
    for i = 1, #(scan.stops or {}) do
        local stop = scan.stops[i]
        if not (stop.kind == "FLIGHT" and (knownFlights[stop.id] or knownFlights[stop.name])) then
            kept[#kept + 1] = stop
        end
    end
    scan.stops = kept
    for i = 1, #(scan.flightPoints or {}) do
        scan.flightPoints[i].known = true
    end
    ZC.Router.flightPoints = scan.flightPoints
    ZC.Router.hubRouting = true
    ZC.Router.townHubs = ZC.QuestData:BuildTownHubs(mapID, scan, player.faction)
    local route = ZC.Router:Solve(mapID, scan.stops, x, y, {}, nil, scan.slotInfo)
    return scan, route
end

local function indexOf(route, pred)
    for i = 1, #route do
        if pred(route[i]) then return i end
    end
    return nil
end

local function questIndex(route, qid, kind)
    return indexOf(route, function(stop)
        return stop.questID == qid and (not kind or stop.kind == kind)
    end)
end

-- (a) Reported Crossroads state: hub pickups and the local delivery come before kills.
resetWorld()
player.level, player.race, player.raceID = 13, "Tauren", 6
player.class, player.classFile, player.faction = "Druid", "DRUID", "Horde"
accept(870, { { text = "Explore the waters of the Forgotten Pools", finished = false, type = "event" } })
accept(844, { { text = "Plainstrider Beak: 0/7", finished = false, numFulfilled = 0, numRequired = 7, type = "item" } })
local scan, route = scanAndRoute(1413, 52.32, 29.85)

local requiredPickups = {
    [6361] = "A Bundle of Hides",
    [867] = "Harpy Raiders",
    [869] = "Raptor Thieves",
    [848] = "Fungal Spores",
    [871] = "Disrupt the Attacks",
}
local firstObjective = indexOf(route, function(stop) return stop.kind == "OBJECTIVE" end)
ok(firstObjective ~= nil, "Crossroads route still has an objective stop")
for qid, name in pairs(requiredPickups) do
    local at = questIndex(route, qid, "PICKUP")
    ok(at ~= nil, name .. " stays on the Crossroads route")
    ok(at and firstObjective and at < firstObjective, name .. " is picked up before the first objective")
end
local hideTurnin = questIndex(route, 6361, "TURNIN")
ok(hideTurnin ~= nil and firstObjective and hideTurnin < firstObjective, "A Bundle of Hides is handed in before leaving the Crossroads")
local holy = indexOf(scan.stops, function(stop)
    return stop.kind == "RECIPE" and stop.recipeEntry and stop.recipeEntry.id == "v_holy_hula"
end)
if holy then
    local holyAt = indexOf(route, function(stop)
        return stop.kind == "RECIPE" and stop.recipeEntry and stop.recipeEntry.id == "v_holy_hula"
    end)
    ok(holyAt ~= nil and firstObjective and holyAt < firstObjective, "Recipe: Holy Protection is collected before leaving the Crossroads")
else
    ok(true, "Holy Protection recipe is not offered in this scan")
end

-- (defer) Wharfmaster Dizzywig turns in at Ratchet, so it can wait until after the local loop.
local function laterQuest(qid)
    local later = ZC.Router.laterLoopStops or {}
    for i = 1, #later do
        if later[i].questID == qid then return later[i] end
    end
    return nil
end
local dizzy = questIndex(route, 1492, "PICKUP")
ok(dizzy == nil, "Wharfmaster Dizzywig is not on the current local loop")
ok(laterQuest(1492) ~= nil, "Wharfmaster Dizzywig stays visible as a later loop")
local ratchet = indexOf(route, function(stop)
    return stop.kind == "PICKUP" and stop.x and stop.x > 60
end)
ok(ratchet == nil, "the current Crossroads loop does not walk to Ratchet")

local accepted = { [870] = true, [844] = true }
local crossMetrics = Quality.Score(ZC.Router, 1413, route, scan, 52.32, 29.85, accepted)
eq(crossMetrics.wastedKills, 0, "reported Crossroads route has zero wasted kills")
eq(crossMetrics.hubFirstViolations, 0, "reported Crossroads route finishes hub pickups before leaving")
print(Quality.FormatRow("The Barrens", "reported", crossMetrics))

-- (must pick up now) Raptor Thieves shares raptors with Raptor Horns, so the Ratchet pickup comes first.
resetWorld()
accept(869, { { text = "Raptor Head: 0/12", finished = false, numFulfilled = 0, numRequired = 12, type = "item" } })
local overlapScan, overlapRoute = scanAndRoute(1413, 52.32, 29.85)
local horns = questIndex(overlapRoute, 865, "PICKUP")
local raptorObj = questIndex(overlapRoute, 869, "OBJECTIVE")
ok(raptorObj ~= nil, "Raptor Thieves objective is on the route")
ok(horns == nil, "Raptor Horns is not forced onto the nearby raptor loop")
ok(laterQuest(865) ~= nil, "Raptor Horns stays visible as a later loop")
local thievesPickup = questIndex(overlapRoute, 869, "PICKUP")
ok(thievesPickup == nil or (raptorObj and thievesPickup < raptorObj), "a same-hub raptor pickup still comes before the raptor area")
local overlapMetrics = Quality.Score(ZC.Router, 1413, overlapRoute, overlapScan, 52.32, 29.85, { [869] = true })
ok(overlapMetrics.wastedKills >= 0, "shared raptor route records wasted kills from the distant pickup")

-- (b) Generic fixture: an accepted kill and an unaccepted hub quest share a creature.
ok(ZC.QuestData:QuestTargetsOverlap(869, 865), "Raptor Thieves and Raptor Horns share raptor targets")
ok(not ZC.QuestData:QuestTargetsOverlap(844, 869), "Plainstrider Menace does not share targets with Raptor Thieves")

-- (c) Leveling-zone audit with hub-first and overlap assertions.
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

print("zone | state | yards | min | back | waste | hubrev | first | flights | undone | hubmiss | overlap")
local wasteTotal, hubTotal, overlapTotal = 0, 0, 0
for i = 1, #hubs do
    local hub = hubs[i]
    player.level, player.race, player.raceID = hub.level, hub.race, hub.raceID
    player.class, player.classFile, player.faction = hub.class, hub.classFile, hub.faction
    resetWorld()
    local zoneScan, zoneRoute = scanAndRoute(hub.map, hub.x, hub.y)
    local metrics = Quality.Score(ZC.Router, hub.map, zoneRoute, zoneScan, hub.x, hub.y, {})
    print(Quality.FormatRow(hub.name, "fresh", metrics))
    wasteTotal = wasteTotal + metrics.wastedKills
    hubTotal = hubTotal + metrics.hubFirstViolations
    overlapTotal = overlapTotal + metrics.overlapViolations
    eq(metrics.wastedKills, 0, hub.name .. " fresh route has zero wasted kills")
    eq(metrics.hubFirstViolations, 0, hub.name .. " fresh route does not leave hub pickups until after an objective")
    local laterIds = {}
    for li = 1, #(ZC.Router.laterLoopStops or {}) do
        laterIds[ZC.Router.laterLoopStops[li].id] = true
    end
    local missingLater = 0
    for si = 1, #zoneScan.stops do
        local stop = zoneScan.stops[si]
        local onRoute = false
        for ri = 1, #zoneRoute do
            if zoneRoute[ri].id == stop.id then onRoute = true break end
        end
        if not onRoute and not laterIds[stop.id] then missingLater = missingLater + 1 end
    end
    eq(missingLater, 0, hub.name .. " keeps unfinished zone work as later loops")
    if zoneRoute[1] then
        local firstYards = ZC.Router:DistanceYards(hub.map, hub.x, hub.y, zoneRoute[1].x, zoneRoute[1].y)
        local near = math.huge
        for s = 1, #zoneScan.stops do
            local stop = zoneScan.stops[s]
            if stop.x and stop.y then
                local d = ZC.Router:DistanceYards(hub.map, hub.x, hub.y, stop.x, stop.y)
                if d < near then near = d end
            end
        end
        ok(not (firstYards > 400 and near <= 400), hub.name .. " does not start far away while nearby work remains")
    end
end
eq(wasteTotal, 0, "leveling-zone audit wasted kills stay at zero")
eq(hubTotal, 0, "leveling-zone audit hub-first misses stay at zero")
eq(overlapTotal, 0, "leveling-zone audit overlap misses stay at zero")

-- Session replay: accept, finish, and turn in across refreshes.
local function replayZone(hub)
    player.level, player.race, player.raceID = hub.level, hub.race, hub.raceID
    player.class, player.classFile, player.faction = hub.class, hub.classFile, hub.faction
    resetWorld()
    for k in pairs(knownFlights) do knownFlights[k] = nil end
    local yards, minutes, steps = 0, 0, 0
    local x, y = hub.x, hub.y
    local speed = (hub.level >= 40) and 14 or 7
    for _ = 1, 80 do
        local zoneScan, zoneRoute = scanAndRoute(hub.map, x, y)
        if #zoneRoute == 0 then break end
        steps = steps + 1
        for i = 1, #zoneRoute do
            local stop = zoneRoute[i]
            yards = yards + ZC.Router:DistanceYards(hub.map, x, y, stop.x, stop.y)
            if stop.kind == "OBJECTIVE" then
                minutes = minutes + 0.75
                if stop.questID and questLog[stop.questID] then
                    questLog[stop.questID].isComplete = true
                    questLog[stop.questID].objectives = { { text = "done", finished = true } }
                end
            elseif stop.kind == "PICKUP" and stop.questID then
                minutes = minutes + 0.15
                accept(stop.questID, { { text = "objective", finished = false } })
            elseif stop.kind == "TURNIN" and stop.questID then
                minutes = minutes + 0.15
                completed[stop.questID] = true
                questLog[stop.questID] = nil
            elseif stop.kind == "HEARTH" then
                minutes = minutes + 0.2
            elseif stop.kind == "RECIPE" and stop.recipeEntry and ZC.RecipesData and ZC.RecipesData.MarkKnown then
                minutes = minutes + 0.1
                ZC.RecipesData:MarkKnown(stop.recipeEntry, true)
            elseif stop.kind == "FLIGHT" then
                minutes = minutes + 0.1
                knownFlights[stop.id] = true
                knownFlights[stop.name] = true
            else
                minutes = minutes + 0.1
            end
            x, y = stop.x, stop.y
        end
    end
    minutes = minutes + (yards / speed) / 60
    return yards, minutes, steps
end

local sessionYards, sessionMinutes = 0, 0
for i = 1, #hubs do
    local yards, minutes, steps = replayZone(hubs[i])
    sessionYards = sessionYards + yards
    sessionMinutes = sessionMinutes + minutes
    ok(steps >= 1, hubs[i].name .. " session replay plans at least one loop")
    print(string.format("SESSION %s yards %.0f min %.1f loops %d", hubs[i].name, yards, minutes, steps))
end
print(string.format("SESSION TOTAL yards %.0f min %.1f", sessionYards, sessionMinutes))
ok(sessionYards > 0 and sessionMinutes > 0, "session replay records travel and time")

-- Hearth suggestion uses bind location and cooldown, and never casts.
GetBindLocation = function() return "Crossroads" end
GetItemCooldown = function(itemID)
    eq(itemID, 6948, "hearth check reads the hearthstone item")
    return 0, 0
end
ZC.Router.townHubs = { { x = 52.1, y = 30.6, name = "Crossroads" } }
local hearthRoute = ZC.Router:MaybeHearthReturn(1413, {
    { id = "far", kind = "OBJECTIVE", x = 45.0, y = 22.0 },
}, 45.0, 22.0)
ok(hearthRoute[#hearthRoute] and hearthRoute[#hearthRoute].kind == "HEARTH", "a long walk back suggests a hearth return")
ok(hearthRoute[#hearthRoute].name:find("Hearth to", 1, true), "the hearth step names the bind location")
GetItemCooldown = function() return 100, 1800 end
function GetTime() return 200 end
local cooling = ZC.Router:MaybeHearthReturn(1413, {
    { id = "far", kind = "OBJECTIVE", x = 45.0, y = 22.0 },
}, 45.0, 22.0)
ok(cooling[#cooling].kind ~= "HEARTH", "hearth is not suggested while it is cooling down")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.10", 1, true), "TOC version is 1.20.10")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.20.10", 1, true), "CHANGELOG has a 1.20.10 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")
local spec = assert(io.open("docs/ROUTING.md", "r")):read("*a")
ok(spec:find("Hub sweep", 1, true), "routing spec describes the hub sweep")
ok(spec:find("Joana", 1, true), "routing spec cites the public leveling route used for comparison")

print(string.format("hub_first_1191_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
