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

ZC.API = API
