-- Read-only route data for other addons, such as an external map.
-- Copyright (C) 2026 Shaun Achée
--
-- This program is free software: you can redistribute it and/or modify
-- it under the terms of the GNU General Public License as published by
-- the Free Software Foundation, either version 3 of the License, or
-- (at your option) any later version.

local addonName, ZC = ...

local API = {}
_G.ZoneClearerAPI = API

API.version = 1

local callbacks = {}
local cache = {}
local changeCounter = 0

local KIND = {
    OBJECTIVE = "quest",
    PICKUP = "quest",
    TURNIN = "quest",
    BANK = "bank",
    TRAINER = "trainer",
    FLIGHT = "flight",
    BOOK = "book",
    SECRET = "secret",
    RECIPE = "recipe",
    PET = "pet",
    CORPSE = "corpse",
    HEARTH = "hearth",
}

local function SafeCall(fn, ...)
    local ok, a, b, c = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c
end

local function Unit(value)
    if type(value) ~= "number" then return nil end
    return value / 100
end

local function KindOf(stop)
    local kind = stop and stop.kind
    if type(kind) ~= "string" then return "stop" end
    return KIND[kind] or string.lower(kind)
end

local SUBKIND = {
    OBJECTIVE = "objective",
    PICKUP = "pickup",
    TURNIN = "turnin",
    BANK = "bank",
    TRAINER = "trainer",
    FLIGHT = "flight",
    BOOK = "book",
    SECRET = "secret",
    RECIPE = "recipe",
    PET = "pet",
    CORPSE = "corpse",
    GUARDFLAG = "guardflag",
    HEARTH = "hearth",
}

local function SubKindOf(stop)
    local kind = stop and stop.kind
    if type(kind) ~= "string" then return "stop" end
    return SUBKIND[kind] or string.lower(kind)
end

local function Fire(event, info)
    local list = callbacks[event]
    if type(list) ~= "table" then return end
    for i = 1, #list do
        pcall(list[i], event, info)
    end
end

local function StopInfo(stop, reason)
    local info = {
        stopId = stop and stop.id,
        kind = SubKindOf(stop),
        mapId = stop and (stop.mapID or (ZC and ZC.currentZoneMapID)) or nil,
    }
    if reason then info.reason = reason end
    return info
end

local function RouteIds(route)
    local ids = {}
    if type(route) ~= "table" then return ids end
    for i = 1, #route do
        local stop = route[i]
        if stop and stop.id then ids[stop.id] = stop end
    end
    return ids
end

local function ScanHasStop(scan, stopId)
    local lists = { scan and scan.stops, scan and scan.outboundStops }
    for li = 1, #lists do
        local list = lists[li]
        if type(list) == "table" then
            for i = 1, #list do
                if list[i] and list[i].id == stopId then return true end
            end
        end
    end
    return false
end

local function SkipReason(stop)
    local db = _G.ZoneClearerDB
    if db and db.ignoredStops and stop and stop.id and db.ignoredStops[stop.id] then
        return "manual"
    end
    if ZC and ZC.Sync and ZC.Sync.partySkips and stop and stop.id and ZC.Sync.partySkips[stop.id] then
        return "auto"
    end
    if db and stop then
        local kind = stop.kind
        if (kind == "OBJECTIVE" or kind == "PICKUP" or kind == "TURNIN") and db.includeQuests == false then
            return "filter"
        end
        if (kind == "BOOK" or kind == "SECRET") and db.includeSecrets == false then
            return "filter"
        end
        if kind == "RECIPE" and db.includeRecipes == false then return "filter" end
        if kind == "PET" and db.includePets == false then return "filter" end
        if kind == "TRAINER" and db.includeTrainers ~= true then return "filter" end
        if kind == "FLIGHT" and db.includeFlights == false then return "filter" end
    end
    if stop and stop.questID and ZC and ZC.QuestData and ZC.QuestData.GetQuestHideReason then
        local ok, reason = pcall(ZC.QuestData.GetQuestHideReason, ZC.QuestData, stop.questID)
        if ok and type(reason) == "string" and reason:find("level", 1, true) then
            return "level"
        end
    end
    return nil
end

-- A stop that stays on the route, even in a new order, is not reported.
-- Only a stop that left because it was finished or skipped is reported.
function API:NoteRouteProgress(prevRoute, newRoute, scan, deferred)
    if type(prevRoute) ~= "table" then return end
    local still = RouteIds(newRoute)
    local deferredIds = RouteIds(deferred)
    for i = 1, #prevRoute do
        local stop = prevRoute[i]
        if stop and stop.kind == "GUARDFLAG" then
            -- The guard flag is temporary. Clearing it is not a completed or skipped stop.
        elseif stop and stop.id and not still[stop.id] and not deferredIds[stop.id] then
            local reason = SkipReason(stop)
            if reason then
                Fire("StopSkipped", StopInfo(stop, reason))
            elseif not ScanHasStop(scan, stop.id) then
                Fire("StopCompleted", StopInfo(stop))
            end
        end
    end
end

local function TitleOf(stop)
    if not stop then return "" end
    return stop.name or stop.title or stop.sublabel or ""
end

function API:NoteChanged()
    changeCounter = changeCounter + 1
    cache = {}
    local list = callbacks.RouteChanged
    if type(list) ~= "table" then return end
    for i = 1, #list do
        pcall(list[i], "RouteChanged", changeCounter)
    end
end

function API.GetVersion()
    return API.version
end

function API.GetChangeCounter()
    -- Reading the counter never rebuilds the route, the trail, or the quest list.
    return changeCounter
end

function API.RegisterCallback(event, fn)
    if type(event) ~= "string" or type(fn) ~= "function" then return false end
    callbacks[event] = callbacks[event] or {}
    local list = callbacks[event]
    for i = 1, #list do
        if list[i] == fn then return true end
    end
    list[#list + 1] = fn
    return true
end

local function BuildStops(max)
    local out = {}
    local route = ZC and ZC.lastRoute
    if type(route) ~= "table" then return out end
    local limit = tonumber(max) or #route
    if limit < 0 then limit = 0 end
    for i = 1, #route do
        if #out >= limit then break end
        local stop = route[i]
        local x, y = Unit(stop and (stop.routeX or stop.x)), Unit(stop and (stop.routeY or stop.y))
        if stop and x and y then
            out[#out + 1] = {
                kind = KindOf(stop),
                subKind = SubKindOf(stop),
                title = TitleOf(stop),
                uiMapID = stop.mapID or (ZC.currentZoneMapID),
                x = x,
                y = y,
                id = stop.id or stop.questID,
            }
        end
    end
    return out
end

function API.GetNextStops(max)
    local key = "stops:" .. tostring(max)
    if cache[key] then return cache[key] end
    local ok, result = pcall(BuildStops, max)
    if not ok or type(result) ~= "table" then result = {} end
    cache[key] = result
    return result
end

local function PerpDist(px, py, ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay
    local len2 = dx * dx + dy * dy
    if len2 <= 0 then
        dx, dy = px - ax, py - ay
        return math.sqrt(dx * dx + dy * dy)
    end
    local t = ((px - ax) * dx + (py - ay) * dy) / len2
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    local ox, oy = px - (ax + t * dx), py - (ay + t * dy)
    return math.sqrt(ox * ox + oy * oy)
end

local function Simplify(points, maxPoints)
    if #points <= maxPoints then return points end
    if maxPoints < 2 then maxPoints = 2 end
    local keep = { [1] = true, [#points] = true }
    local function mark(i, j)
        local kept = 0
        for _ in pairs(keep) do kept = kept + 1 end
        if kept >= maxPoints then return end
        local worst, worstD = nil, 0
        for k = i + 1, j - 1 do
            local d = PerpDist(points[k].x, points[k].y, points[i].x, points[i].y, points[j].x, points[j].y)
            if d > worstD then worst, worstD = k, d end
        end
        if worst and worstD > 0 then
            keep[worst] = true
            mark(i, worst)
            mark(worst, j)
        end
    end
    mark(1, #points)
    local out = {}
    for i = 1, #points do
        if keep[i] then out[#out + 1] = points[i] end
    end
    if #out > maxPoints then
        local trimmed = { out[1] }
        local step = (#out - 1) / (maxPoints - 1)
        for i = 1, maxPoints - 2 do
            trimmed[#trimmed + 1] = out[math.floor(i * step) + 1]
        end
        trimmed[#trimmed + 1] = out[#out]
        return trimmed
    end
    return out
end

local function BuildTrail(maxPoints)
    local empty = { uiMapID = nil, points = {} }
    -- Prefer the path the arrow already trimmed this frame. CurrentPath can
    -- ask the walker again, and it still runs when the drawn map trail is off.
    local path, mapID
    local active = ZC and ZC.Pathfinder and ZC.Pathfinder.active
    if active and active.display and type(active.display.points) == "table" and #active.display.points > 0 then
        path, mapID = active.display, active.mapID or active.display.mapID
    elseif ZC and ZC.Trail and ZC.Trail.CurrentPath then
        path, mapID = ZC.Trail:CurrentPath(true)
    end
    if not path then return empty end
    if not path or type(path.points) ~= "table" then return empty end
    local points = {}
    for i = 1, #path.points do
        local p = path.points[i]
        local x, y = Unit(p and p.x), Unit(p and p.y)
        if x and y then points[#points + 1] = { x = x, y = y } end
    end
    local limit = tonumber(maxPoints) or 40
    if limit < 2 then limit = 2 end
    return { uiMapID = mapID or path.mapID, points = Simplify(points, limit) }
end

function API.GetTrail(maxPoints)
    local key = "trail:" .. tostring(maxPoints)
    if cache[key] then return cache[key] end
    local ok, result = pcall(BuildTrail, maxPoints)
    if not ok or type(result) ~= "table" then result = { points = {} } end
    cache[key] = result
    return result
end

local function AreaFromPoints(points)
    if type(points) ~= "table" or #points == 0 then return nil end
    local sx, sy, n = 0, 0, 0
    for i = 1, #points do
        local p = points[i]
        if p and type(p.x) == "number" and type(p.y) == "number" then
            sx, sy, n = sx + p.x, sy + p.y, n + 1
        end
    end
    if n == 0 then return nil end
    local cx, cy = sx / n, sy / n
    local radius = 0
    for i = 1, #points do
        local p = points[i]
        if p and type(p.x) == "number" and type(p.y) == "number" then
            local dx, dy = p.x - cx, p.y - cy
            local d = math.sqrt(dx * dx + dy * dy)
            if d > radius then radius = d end
        end
    end
    local polygon = nil
    if n >= 3 and n <= 8 then
        polygon = {}
        for i = 1, n do
            polygon[i] = { x = Unit(points[i].x), y = Unit(points[i].y) }
        end
    end
    return Unit(cx), Unit(cy), radius / 100, polygon
end

local function BuildAreas(max)
    local out = {}
    local route = ZC and ZC.lastRoute
    if type(route) ~= "table" then return out end
    local limit = tonumber(max) or 12
    if limit < 0 then limit = 0 end
    local zone = ZC.currentZoneMapID or (ZoneClearerDB and ZoneClearerDB.targetMapID)
    for i = 1, #route do
        if #out >= limit then break end
        local stop = route[i]
        if stop and stop.kind == "OBJECTIVE" and stop.questID and (not zone or not stop.mapID or stop.mapID == zone) then
            local pts = stop.areaPoints
            if not pts and ZC.QuestData and ZC.QuestData.ObjectiveAreaPoints then
                pts = SafeCall(ZC.QuestData.ObjectiveAreaPoints, ZC.QuestData, stop)
            end
            local x, y, radius, polygon = AreaFromPoints(pts)
            if not x then
                x, y = Unit(stop.routeX or stop.x), Unit(stop.routeY or stop.y)
                radius = 0
            end
            if x and y then
                out[#out + 1] = {
                    questID = stop.questID,
                    title = TitleOf(stop),
                    uiMapID = stop.mapID or zone,
                    x = x,
                    y = y,
                    radius = radius or 0,
                    polygon = polygon,
                }
            end
        end
    end
    return out
end

function API.GetQuestAreas(max)
    local key = "areas:" .. tostring(max)
    if cache[key] then return cache[key] end
    local ok, result = pcall(BuildAreas, max)
    if not ok or type(result) ~= "table" then result = {} end
    cache[key] = result
    return result
end

local function MinutesLeft(route, scan)
    local polish = ZC and ZC.Polish
    if not polish or not polish.EtaText then return nil end
    local text = polish:EtaText(route, scan)
    if type(text) ~= "string" then return nil end
    local hours = tonumber(text:match("(%d+) hours?"))
    local minutes = tonumber(text:match("(%d+) minutes? left")) or tonumber(text:match("(%d+) minutes?"))
    if hours then return hours * 60 + (minutes or 0) end
    if text:find("1 minute left", 1, true) then return 1 end
    return minutes
end

local function NearestWorkYards(scan, mapID)
    if not scan or type(scan.stops) ~= "table" or not ZC or not ZC.QuestData then return nil end
    local curMap, px, py = ZC.QuestData:GetPlayerPosOnMap(mapID)
    if not px or not py or not ZC.Router or not ZC.Router.DistanceYards then return nil end
    local best = nil
    for i = 1, #scan.stops do
        local stop = scan.stops[i]
        if stop and (stop.kind == "OBJECTIVE" or stop.kind == "PICKUP") and stop.x and stop.y then
            local yards = ZC.Router:DistanceYards(stop.mapID or mapID or curMap, px, py, stop.x, stop.y)
            if not best or yards < best then best = yards end
        end
    end
    return best
end

local function BuildSnapshot()
    local scan = ZC and ZC.lastScan
    local route = ZC and ZC.lastRoute
    local mapID = (scan and scan.mapID) or (ZC and ZC.currentZoneMapID) or (_G.ZoneClearerDB and ZoneClearerDB.targetMapID)
    local first = nil
    if type(route) == "table" and route[1] then
        local stop = route[1]
        local x, y = Unit(stop.routeX or stop.x), Unit(stop.routeY or stop.y)
        if x and y then
            first = {
                kind = KindOf(stop),
                stopId = stop.id,
                name = TitleOf(stop),
                mapID = stop.mapID or mapID,
                x = x,
                y = y,
                distanceYd = stop.distYards,
                flight = (scan and scan.flightHint and scan.flightHint ~= "") or stop.kind == "FLIGHT" or false,
            }
        end
    end
    local trail = BuildTrail(48)
    local zonePercent = nil
    if ZC and ZC.Polish and ZC.Polish.ZonePercent and scan then
        zonePercent = ZC.Polish:ZonePercent(scan)
    end
    return {
        mapId = mapID,
        first = first,
        nearestWorkYd = NearestWorkYards(scan, mapID),
        minutesLeft = MinutesLeft(route, scan),
        zonePercent = zonePercent,
        trail = { mapId = trail.uiMapID, points = trail.points },
    }
end

function API.ActiveGuardFlag()
    local flag = ZC and ZC.GuardFlag and ZC.GuardFlag.Active and ZC.GuardFlag:Active()
    if not flag then return nil end
    return {
        kind = "guardflag",
        name = flag.name,
        mapID = flag.mapID,
        x = Unit(flag.x),
        y = Unit(flag.y),
    }
end

function API.GetRouteSnapshot()
    if cache.snapshot then return cache.snapshot end
    local perfStart = ZC and ZC.Debug and ZC.Debug.PerfNow and ZC.Debug:PerfNow()
    local ok, result = pcall(BuildSnapshot)
    if perfStart then ZC.Debug:NotePerf("snapshot", perfStart) end
    if not ok or type(result) ~= "table" then
        result = { mapId = nil, first = nil, nearestWorkYd = nil, minutesLeft = nil, trail = { points = {} } }
    end
    cache.snapshot = result
    return result
end

function API.GetDebugLogging()
    local db = _G.ZoneClearerDB
    if db and db.debugLogging == false then return false end
    return true
end

function API.GetDebugErrors(sinceId)
    if not API.GetDebugLogging() then
        return { enabled = false, nextId = 1, nextSeq = 1, version = nil, entries = {} }
    end
    if ZC and ZC.Debug and ZC.Debug.GetErrors then
        local ok, result = pcall(ZC.Debug.GetErrors, ZC.Debug, sinceId)
        if ok and type(result) == "table" then return result end
    end
    return { enabled = true, nextId = 1, nextSeq = 1, version = nil, entries = {} }
end

function API.GetPerfSummary()
    if not API.GetDebugLogging() then
        return { enabled = false, windowSeconds = 60, version = nil, subsystems = {}, refreshReasons = {}, refreshSkips = {} }
    end
    if ZC and ZC.Debug and ZC.Debug.GetPerfSummary then
        local ok, result = pcall(ZC.Debug.GetPerfSummary, ZC.Debug)
        if ok and type(result) == "table" then return result end
    end
    return { enabled = true, windowSeconds = 60, version = nil, subsystems = {}, refreshReasons = {}, refreshSkips = {} }
end

function API.GetRefreshReasons()
    if not API.GetDebugLogging() then
        return { enabled = false, version = nil, reasons = {}, skips = {} }
    end
    if ZC and ZC.Debug and ZC.Debug.GetRefreshReasons then
        local ok, result = pcall(ZC.Debug.GetRefreshReasons, ZC.Debug)
        if ok and type(result) == "table" then return result end
    end
    return { enabled = true, version = nil, reasons = {}, skips = {} }
end

local function QuestKnown(questId)
    questId = tonumber(questId)
    if not questId or not _G.QuestDB or type(_G.QuestDB.Get) ~= "function" then return nil end
    local ok, name = pcall(_G.QuestDB.Get, questId, "name")
    if not ok or type(name) ~= "string" or name == "" then return nil end
    return questId
end

local function HasList(value)
    return type(value) == "table" and #value > 0
end

function API.GetMissingData(questId)
    questId = QuestKnown(questId)
    if not questId then return nil end
    local startedBy = _G.QuestDB.Get(questId, "startedBy")
    local finishedBy = _G.QuestDB.Get(questId, "finishedBy")
    local objectives = _G.QuestDB.Get(questId, "objectives")
    local triggerEnd = _G.QuestDB.Get(questId, "triggerEnd")
    local hasGiver = type(startedBy) == "table" and (HasList(startedBy[1]) or HasList(startedBy[2]) or HasList(startedBy[3]))
    local hasEnder = type(finishedBy) == "table" and (HasList(finishedBy[1]) or HasList(finishedBy[2]))
    local hasObjectives = false
    if type(objectives) == "table" then
        hasObjectives = HasList(objectives[1]) or HasList(objectives[2]) or HasList(objectives[3]) or HasList(objectives[5])
    end
    if type(triggerEnd) == "table" and type(triggerEnd[2]) == "table" then hasObjectives = true end
    return {
        questId = questId,
        missingObjectives = not hasObjectives,
        missingGiver = not hasGiver,
        missingEnder = not hasEnder,
    }
end

local function LocationFromNpc(npcID)
    npcID = tonumber(npcID)
    if not npcID or not _G.NpcDB or not ZC or not ZC.QuestData then return nil end
    ZC.QuestData:Init()
    local spawns = _G.NpcDB.Get(npcID, "spawns")
    local mapID, x, y = ZC.QuestData:FindAnyMapAndCoord(spawns, nil)
    if not mapID or not x or not y then
        -- FindAnyMapAndCoord skips nothing when exclude is nil, but still needs a mapped area.
        if type(spawns) == "table" then
            for areaID, coords in pairs(spawns) do
                local mapped = ZC.QuestData.areaToMap[areaID]
                local c = type(coords) == "table" and coords[1]
                if mapped and type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" then
                    mapID, x, y = mapped, c[1], c[2]
                    break
                end
            end
        end
    end
    if not mapID or not x or not y then return nil end
    return { mapId = mapID, x = x / 100, y = y / 100, npcId = npcID }
end

function API.GetQuestNpcLocation(questId, action)
    questId = QuestKnown(questId)
    if not questId then return nil end
    if action ~= "accept" and action ~= "turnin" then return nil end
    local field = (action == "accept") and "startedBy" or "finishedBy"
    local ends = _G.QuestDB.Get(questId, field)
    if type(ends) ~= "table" or type(ends[1]) ~= "table" then return nil end
    for i = 1, #ends[1] do
        local loc = LocationFromNpc(ends[1][i])
        if loc then return loc end
    end
    return nil
end

ZC.API = API
