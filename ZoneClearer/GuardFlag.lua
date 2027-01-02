-- Temporary guard-directions flag. The game drops a map marker when a guard
-- gives directions. ZoneClearer points at that marker first, then returns to
-- the normal route. Nothing here casts or clicks.

local addonName, ZC = ...

local GuardFlag = {}
ZC.GuardFlag = GuardFlag

local ARRIVE_YARDS = 10
local TIMEOUT_SECONDS = 600

local function Now()
    if GetTime then return GetTime() end
    return 0
end

local function Enabled()
    local db = _G.ZoneClearerDB
    return not db or db.guardDirections ~= false
end

local function PlayerMap()
    if C_Map and C_Map.GetBestMapForUnit then
        local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
        if ok and type(mapID) == "number" then return mapID end
    end
    return ZC.currentZoneMapID
end

local function PositionXY(position)
    if type(position) ~= "table" then return nil, nil end
    if position.GetXY then
        local ok, x, y = pcall(position.GetXY, position)
        if ok then return x, y end
    end
    return position.x or position[1], position.y or position[2]
end

local function ToRouteCoord(value)
    value = tonumber(value)
    if not value then return nil end
    if value >= 0 and value <= 1 then return value * 100 end
    return value
end

-- Read the guard marker with whichever client API exists. Missing APIs are skipped.
function GuardFlag:ReadPoi(mapID)
    mapID = mapID or PlayerMap()
    if not mapID then return nil end

    local gossip = _G.C_GossipInfo
    if gossip and type(gossip.GetPoiForUiMapID) == "function" and type(gossip.GetPoiInfo) == "function" then
        local okID, poiID = pcall(gossip.GetPoiForUiMapID, mapID)
        if okID and poiID then
            local okInfo, info = pcall(gossip.GetPoiInfo, mapID, poiID)
            if okInfo and type(info) == "table" then
                local x, y = PositionXY(info.position)
                x, y = ToRouteCoord(x), ToRouteCoord(y)
                if x and y then
                    return { name = info.name or "Guard directions", mapID = mapID, x = x, y = y }
                end
            end
        end
    end

    if gossip and type(gossip.GetPoiInfo) == "function" then
        local okInfo, info = pcall(gossip.GetPoiInfo, mapID)
        if okInfo and type(info) == "table" and info.position then
            local x, y = PositionXY(info.position)
            x, y = ToRouteCoord(x), ToRouteCoord(y)
            if x and y then
                return { name = info.name or "Guard directions", mapID = mapID, x = x, y = y }
            end
        end
    end

    if type(_G.GetGossipPoi) == "function" then
        local ok, a, b, c, d = pcall(_G.GetGossipPoi)
        if ok then
            if type(a) == "table" then
                local x, y = ToRouteCoord(a.x or a[1]), ToRouteCoord(a.y or a[2])
                if x and y then
                    return { name = a.name or "Guard directions", mapID = a.mapID or mapID, x = x, y = y }
                end
            elseif type(a) == "string" and tonumber(c) and tonumber(d) then
                return { name = a, mapID = mapID, x = ToRouteCoord(c), y = ToRouteCoord(d) }
            elseif tonumber(a) and tonumber(b) then
                return { name = "Guard directions", mapID = mapID, x = ToRouteCoord(a), y = ToRouteCoord(b) }
            end
        end
    end
    return nil
end

function GuardFlag:Clear()
    self.flag = nil
end

function GuardFlag:Set(poi)
    if not Enabled() or type(poi) ~= "table" or not poi.x or not poi.y or not poi.mapID then
        return false
    end
    self.flag = {
        id = "guard_flag",
        kind = "GUARDFLAG",
        name = "Guard directions: " .. (poi.name or "Guard directions"),
        poiName = poi.name or "Guard directions",
        sublabel = "From the guard. Not a quest stop.",
        mapID = poi.mapID,
        x = poi.x,
        y = poi.y,
        expires = Now() + TIMEOUT_SECONDS,
    }
    return true
end

function GuardFlag:Capture(mapID)
    if not Enabled() then
        self:Clear()
        return false
    end
    local poi = self:ReadPoi(mapID)
    if not poi then return false end
    return self:Set(poi)
end

function GuardFlag:CaptureSoon(mapID)
    -- Read-only. Never select a gossip option, close the gossip window, or
    -- refresh the route from these retries. A refresh waits until the dialog closes.
    if self:Capture(mapID) then
        if ZC and ZC.QuestDialogOpen and ZC:QuestDialogOpen() then
            ZC._refreshAfterDialog = true
            if not ZC._dialogDeferSince then
                ZC._dialogDeferSince = (GetTime and GetTime()) or 0
            end
        elseif ZC and ZC.ScheduleRefresh then
            ZC.ScheduleRefresh(0.5, "guard-flag")
        end
        return true
    end
    if not C_Timer or not C_Timer.After then return false end
    local delays = { 0.2, 0.6, 1.2 }
    for i = 1, #delays do
        C_Timer.After(delays[i], function()
            if GuardFlag:Capture(mapID) and ZC then
                if ZC.QuestDialogOpen and ZC:QuestDialogOpen() then
                    ZC._refreshAfterDialog = true
                    if not ZC._dialogDeferSince then
                        ZC._dialogDeferSince = (GetTime and GetTime()) or 0
                    end
                elseif ZC.ScheduleRefresh then
                    ZC.ScheduleRefresh(0.5, "guard-flag")
                end
            end
        end)
    end
    return false
end

function GuardFlag:Active()
    local flag = self.flag
    if not flag or not Enabled() then return nil end
    if flag.expires and Now() > flag.expires then
        self:Clear()
        return nil
    end
    return flag
end

function GuardFlag:Apply(route, mapID, playerX, playerY)
    route = route or {}
    local flag = self:Active()
    if not flag then return route end
    local function WithoutFlag(stops)
        local kept = {}
        for i = 1, #stops do
            if stops[i].kind ~= "GUARDFLAG" and not stops[i].guardFlag then
                kept[#kept + 1] = stops[i]
            end
        end
        return kept
    end
    if mapID and flag.mapID and mapID ~= flag.mapID then
        self:Clear()
        return WithoutFlag(route)
    end
    if playerX and playerY and ZC.Router and ZC.Router.DistanceYards then
        local yards = ZC.Router:DistanceYards(flag.mapID, playerX, playerY, flag.x, flag.y)
        flag.distYards = yards
        if yards <= ARRIVE_YARDS then
            self:Clear()
            return WithoutFlag(route)
        end
    end
    local out = { flag }
    for i = 1, #route do
        if not route[i].guardFlag then out[#out + 1] = route[i] end
    end
    flag.guardFlag = true
    return out
end
