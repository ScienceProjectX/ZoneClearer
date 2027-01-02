local addonName, ZC = ...

local QuestData = {}
ZC.QuestData = QuestData

-- Canonical WoW: Forever zones (uiMapID -> { areaID, name, continent })
QuestData.FOREVER_ZONES = {
    -- Kalimdor
    { mapID = 1411, areaID = 14,    name = "Durotar",                continent = "Kalimdor" },
    { mapID = 1412, areaID = 215,   name = "Mulgore",                continent = "Kalimdor" },
    { mapID = 1413, areaID = 17,    name = "The Barrens",            continent = "Kalimdor" },
    { mapID = 1438, areaID = 141,   name = "Teldrassil",             continent = "Kalimdor" },
    { mapID = 1439, areaID = 148,   name = "Darkshore",              continent = "Kalimdor" },
    { mapID = 1440, areaID = 331,   name = "Ashenvale",              continent = "Kalimdor" },
    { mapID = 1441, areaID = 400,   name = "Thousand Needles",       continent = "Kalimdor" },
    { mapID = 1442, areaID = 406,   name = "Stonetalon Mountains",   continent = "Kalimdor" },
    { mapID = 1443, areaID = 405,   name = "Desolace",               continent = "Kalimdor" },
    { mapID = 1444, areaID = 357,   name = "Feralas",                continent = "Kalimdor" },
    { mapID = 1445, areaID = 15,    name = "Dustwallow Marsh",       continent = "Kalimdor" },
    { mapID = 1446, areaID = 440,   name = "Tanaris",                continent = "Kalimdor" },
    { mapID = 1447, areaID = 16,    name = "Azshara",                continent = "Kalimdor" },
    { mapID = 1448, areaID = 361,   name = "Felwood",                continent = "Kalimdor" },
    { mapID = 1449, areaID = 490,   name = "Un'Goro Crater",         continent = "Kalimdor" },
    { mapID = 1450, areaID = 493,   name = "Moonglade",              continent = "Kalimdor" },
    { mapID = 1451, areaID = 1377,  name = "Silithus",               continent = "Kalimdor" },
    { mapID = 1452, areaID = 618,   name = "Winterspring",           continent = "Kalimdor" },
    { mapID = 1454, areaID = 1637,  name = "Orgrimmar",              continent = "Kalimdor" },
    { mapID = 1456, areaID = 1638,  name = "Thunder Bluff",          continent = "Kalimdor" },
    { mapID = 1457, areaID = 1657,  name = "Darnassus",              continent = "Kalimdor" },
    -- Eastern Kingdoms
    { mapID = 1416, areaID = 36,    name = "Alterac Mountains",      continent = "Eastern Kingdoms" },
    { mapID = 1417, areaID = 45,    name = "Arathi Highlands",       continent = "Eastern Kingdoms" },
    { mapID = 1418, areaID = 3,     name = "Badlands",               continent = "Eastern Kingdoms" },
    { mapID = 1419, areaID = 4,     name = "Blasted Lands",          continent = "Eastern Kingdoms" },
    { mapID = 1420, areaID = 85,    name = "Tirisfal Glades",        continent = "Eastern Kingdoms" },
    { mapID = 1421, areaID = 130,   name = "Silverpine Forest",      continent = "Eastern Kingdoms" },
    { mapID = 1422, areaID = 28,    name = "Western Plaguelands",    continent = "Eastern Kingdoms" },
    { mapID = 1423, areaID = 139,   name = "Eastern Plaguelands",    continent = "Eastern Kingdoms" },
    { mapID = 1424, areaID = 267,   name = "Hillsbrad Foothills",    continent = "Eastern Kingdoms" },
    { mapID = 1425, areaID = 47,    name = "The Hinterlands",        continent = "Eastern Kingdoms" },
    { mapID = 1426, areaID = 1,     name = "Dun Morogh",             continent = "Eastern Kingdoms" },
    { mapID = 1427, areaID = 51,    name = "Searing Gorge",          continent = "Eastern Kingdoms" },
    { mapID = 1428, areaID = 46,    name = "Burning Steppes",        continent = "Eastern Kingdoms" },
    { mapID = 1429, areaID = 12,    name = "Elwynn Forest",          continent = "Eastern Kingdoms" },
    { mapID = 1430, areaID = 41,    name = "Deadwind Pass",          continent = "Eastern Kingdoms" },
    { mapID = 1431, areaID = 10,    name = "Duskwood",               continent = "Eastern Kingdoms" },
    { mapID = 1432, areaID = 38,    name = "Loch Modan",             continent = "Eastern Kingdoms" },
    { mapID = 1433, areaID = 44,    name = "Redridge Mountains",     continent = "Eastern Kingdoms" },
    { mapID = 1434, areaID = 33,    name = "Stranglethorn Vale",     continent = "Eastern Kingdoms" },
    { mapID = 1435, areaID = 8,     name = "Swamp of Sorrows",       continent = "Eastern Kingdoms" },
    { mapID = 1436, areaID = 40,    name = "Westfall",               continent = "Eastern Kingdoms" },
    { mapID = 1437, areaID = 11,    name = "Wetlands",               continent = "Eastern Kingdoms" },
    { mapID = 1453, areaID = 1519,  name = "Stormwind City",         continent = "Eastern Kingdoms" },
    { mapID = 1455, areaID = 1537,  name = "Ironforge",              continent = "Eastern Kingdoms" },
    { mapID = 1458, areaID = 1497,  name = "Undercity",              continent = "Eastern Kingdoms" },
    -- WoW: Forever Zones
    { mapID = 2521, areaID = 16593, name = "Zephras Isle",           continent = "WoW: Forever" },
    { mapID = 2524, areaID = 16606, name = "Darkspear Islands",      continent = "WoW: Forever", isBattleground = true },
    { mapID = 2548, areaID = 16591, name = "Riverglades",            continent = "WoW: Forever" },
    { mapID = 2652, areaID = 16651, name = "Shen'dralas",            continent = "WoW: Forever" },
    { mapID = 2482, areaID = 616,   name = "Mount Hyjal",            continent = "WoW: Forever" },
}

local FALLBACK_RACE_MASKS = {
    [1] = 1, [2] = 2, [3] = 4, [4] = 8, [5] = 16, [6] = 32,
    [7] = 64, [8] = 128, [9] = 256, [10] = 512, [11] = 1024,
    [22] = 2097152, [24] = 8388608, [25] = 16777216, [26] = 33554432,
    [95] = 4294967296, [96] = 8589934592,
}

local FALLBACK_CLASS_MASKS = {
    WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16,
    DEATHKNIGHT = 32, SHAMAN = 64, MAGE = 128, WARLOCK = 256,
    MONK = 512, DRUID = 1024,
}

QuestData.areaToMap = {}
QuestData.mapToAreas = {}
QuestData.zoneNames = {}
QuestData.zoneIndexCache = {}
QuestData.initialized = false

local function EvalLuaTable(v)
    if type(v) == "table" then return v end
    if type(v) == "string" then
        local fn = loadstring or load
        if fn then
            local ok, chunk = pcall(fn, v)
            if ok and type(chunk) == "function" then
                local ok2, tbl = pcall(chunk)
                if ok2 and type(tbl) == "table" then
                    return tbl
                end
            end
        end
    end
    return nil
end

local function HasBit64(mask, bitVal)
    if not mask or mask == 0 then return true end
    if not bitVal or bitVal == 0 then return false end
    return (math.floor(mask / bitVal) % 2) == 1
end

function QuestData:IsQuestieDBReady()
    return (_G.QuestDB ~= nil and _G.NpcDB ~= nil and _G.ObjectDB ~= nil and _G.ItemDB ~= nil)
end

function QuestData:Init()
    if self.initialized then return end
    self.initialized = true

    for i = 1, #self.FOREVER_ZONES do
        local z = self.FOREVER_ZONES[i]
        self.areaToMap[z.areaID] = z.mapID
        self.mapToAreas[z.mapID] = self.mapToAreas[z.mapID] or {}
        self.mapToAreas[z.mapID][z.areaID] = true
        self.zoneNames[z.mapID] = z.name
    end

    if _G.LibQuestieDB and _G.LibQuestieDB.Support and _G.LibQuestieDB.Support.Get then
        local ok, zdb = pcall(_G.LibQuestieDB.Support.Get, "ZoneDB")
        if ok and type(zdb) == "table" and type(zdb.private) == "table" then
            local a2m = EvalLuaTable(zdb.private.areaIdToUiMapId)
            if a2m then
                for areaID, mapID in pairs(a2m) do
                    if type(areaID) == "number" and type(mapID) == "number" then
                        self.areaToMap[areaID] = mapID
                        self.mapToAreas[mapID] = self.mapToAreas[mapID] or {}
                        self.mapToAreas[mapID][areaID] = true
                    end
                end
            end
            local m2a = EvalLuaTable(zdb.private.uiMapIdToAreaId)
            if m2a then
                for mapID, areaID in pairs(m2a) do
                    if type(mapID) == "number" and type(areaID) == "number" then
                        if not self.areaToMap[areaID] then
                            self.areaToMap[areaID] = mapID
                        end
                        self.mapToAreas[mapID] = self.mapToAreas[mapID] or {}
                        self.mapToAreas[mapID][areaID] = true
                    end
                end
            end
        end
    end
end

function QuestData:GetZoneName(uiMapID)
    if not uiMapID then return "Unknown Zone" end
    if self.zoneNames[uiMapID] then return self.zoneNames[uiMapID] end
    if C_Map and C_Map.GetMapInfo then
        local ok, info = pcall(C_Map.GetMapInfo, uiMapID)
        if ok and info and info.name then
            self.zoneNames[uiMapID] = info.name
            return info.name
        end
    end
    return "Zone " .. tostring(uiMapID)
end

function QuestData:GetPlayerMapAndPos()
    local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or nil
    if not mapID then return nil, nil, nil end
    local pos = C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(mapID, "player") or nil
    if pos and pos.GetXY then
        local x, y = pos:GetXY()
        if x and y and (x > 0 or y > 0) then
            return mapID, x * 100, y * 100
        end
    end
    return mapID, nil, nil
end


--------------------------------------------------------------------------------
-- v1.2.4: resolve the player's position on a specific zone map.
-- C_Map.GetBestMapForUnit can return the continent (1414 Kalimdor) at cave
-- entrances such as Wailing Caverns, so never rely on it alone.
--------------------------------------------------------------------------------
QuestData.CONTINENT_MAPS = { [1414] = true, [1415] = true }

local function ReadPos(mapID)
    if not (C_Map and C_Map.GetPlayerMapPosition and mapID) then return nil, nil end
    local ok, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
    if not ok or not pos or not pos.GetXY then return nil, nil end
    local okXY, x, y = pcall(pos.GetXY, pos)
    if not okXY or type(x) ~= "number" or type(y) ~= "number" then return nil, nil end
    if x ~= x or y ~= y then return nil, nil end
    if x <= 0 and y <= 0 then return nil, nil end
    if x < 0 or y < 0 or x > 1 or y > 1 then return nil, nil end
    return x * 100, y * 100
end

local mapVec, worldVec
local function MapVector(x, y)
    if not CreateVector2D then return nil end
    if not mapVec then
        mapVec = CreateVector2D(x, y)
        return mapVec
    end
    if mapVec.SetXY then
        mapVec:SetXY(x, y)
        return mapVec
    end
    return CreateVector2D(x, y)
end
local function WorldVector(x, y)
    if not CreateVector2D then return nil end
    if not worldVec then
        worldVec = CreateVector2D(x, y)
        return worldVec
    end
    if worldVec.SetXY then
        worldVec:SetXY(x, y)
        return worldVec
    end
    return CreateVector2D(x, y)
end

local function WorldFromMap(mapID, x100, y100)
    if not (C_Map and C_Map.GetWorldPosFromMapPos) then return nil end
    local vec = MapVector(x100 / 100, y100 / 100)
    if not vec then return nil end
    local ok, continent, world = pcall(C_Map.GetWorldPosFromMapPos, mapID, vec)
    if not ok or not world or not world.GetXY then return nil end
    local okW, wx, wy = pcall(world.GetXY, world)
    if not okW or type(wx) ~= "number" or type(wy) ~= "number" then return nil end
    return continent, wx, wy
end

local function MapFromWorld(mapID, continent, wx, wy)
    if not (C_Map and C_Map.GetMapPosFromWorldPos) then return nil, nil end
    local vec = WorldVector(wx, wy)
    if not vec then return nil, nil end
    local ok, cont, pos = pcall(C_Map.GetMapPosFromWorldPos, continent, vec, mapID)
    if not ok or not pos or not pos.GetXY then return nil, nil end
    local okP, x, y = pcall(pos.GetXY, pos)
    if not okP or type(x) ~= "number" or type(y) ~= "number" then return nil, nil end
    if x < -0.05 or y < -0.05 or x > 1.05 or y > 1.05 then return nil, nil end
    return x * 100, y * 100
end

-- Returns targetMapID, x, y (0..100) when the player can be located on that map.
-- Otherwise returns bestMap, nil, nil.
-- Same-map reads stay on the live map position. Cross-map conversions reuse the
-- last answer for this frame so the arrow can ask many times without extra work.
function QuestData:GetPlayerPosOnMap(targetMapID)
    local best = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or nil
    local liveX, liveY = ReadPos(best)
    local cache = self._posCache
    if cache and cache.best == best and cache.target == targetMapID and cache.liveX == liveX and cache.liveY == liveY then
        return cache.mapID, cache.x, cache.y
    end

    local outMap, outX, outY
    if not targetMapID then
        outMap, outX, outY = best, liveX, liveY
    elseif best == targetMapID and liveX then
        outMap, outX, outY = targetMapID, liveX, liveY
    else
        -- A direct read of another map can stay stuck on the last spot the player
        -- stood there. Only trust it when the live position on the current map
        -- converts to the same place.
        local convertedX, convertedY
        if best and liveX then
            local c1, wx, wy = WorldFromMap(best, liveX, liveY)
            if wx then
                convertedX, convertedY = MapFromWorld(targetMapID, c1, wx, wy)
            end
        end
        if convertedX then
            outMap, outX, outY = targetMapID, convertedX, convertedY
        elseif not liveX then
            -- Only if the current map cannot give a live position, accept a direct read.
            local x, y = ReadPos(targetMapID)
            if x then
                outMap, outX, outY = targetMapID, x, y
            end
        end
        if not outX and UnitPosition then
            local ok, uy, ux, _, inst = pcall(UnitPosition, "player")
            if ok and type(ux) == "number" and type(uy) == "number" and inst then
                -- UnitPosition returns (y, x) in world space (north, west positive).
                local mx, my = MapFromWorld(targetMapID, inst, ux, uy)
                if mx then
                    outMap, outX, outY = targetMapID, mx, my
                end
            end
        end
        if not outX then
            outMap, outX, outY = best, nil, nil
        end
    end

    cache = self._posCache
    if not cache then
        cache = {}
        self._posCache = cache
    end
    cache.best = best
    cache.target = targetMapID
    cache.liveX = liveX
    cache.liveY = liveY
    cache.mapID = outMap
    cache.x = outX
    cache.y = outY
    return outMap, outX, outY
end

-- Best guess of the zone the player is standing in, for "Here" / auto-lock.
-- Never returns a continent map if the locked zone can still place the player.
function QuestData:GetPlayerZoneMap()
    local best = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or nil
    if best and not self.CONTINENT_MAPS[best] then return best end
    local target = ZoneClearerDB and ZoneClearerDB.targetMapID
    if target then
        local m, x = self:GetPlayerPosOnMap(target)
        if m == target and x then return target end
    end
    return nil
end

function QuestData:GetQuestLogSlotInfo(activeLog)
    local current = 0
    if type(GetNumQuestLogEntries) == "function" then
        local ok, _, numQuests = pcall(GetNumQuestLogEntries)
        if ok and type(numQuests) == "number" then
            current = numQuests
        end
    elseif C_QuestLog and type(C_QuestLog.GetNumQuestLogEntries) == "function" then
        local ok, _, numQuests = pcall(C_QuestLog.GetNumQuestLogEntries)
        if ok and type(numQuests) == "number" then
            current = numQuests
        end
    elseif type(activeLog) == "table" then
        for _ in pairs(activeLog) do current = current + 1 end
    end

    local maxSlots = nil
    if C_QuestLog and type(C_QuestLog.GetMaxNumQuestsCanAccept) == "function" then
        local ok, m = pcall(C_QuestLog.GetMaxNumQuestsCanAccept)
        if ok and type(m) == "number" and m > 0 then
            maxSlots = m
        end
    end
    if not maxSlots and type(_G.MAX_QUESTLOG_QUESTS) == "number" and _G.MAX_QUESTLOG_QUESTS > 0 then
        maxSlots = _G.MAX_QUESTLOG_QUESTS
    end
    maxSlots = maxSlots or 40

    return { current = current, max = maxSlots }
end

-- WoW: Forever library book quests (QuestieDB zoneOrSort -284). These are handled as
-- BOOK stops from SecretsData (linked by questID), never as normal quest pickups.
QuestData.LIBRARY_REWARD_QUESTS = { [78150] = true, [79536] = true, [82208] = true, [84394] = true }

function QuestData:BuildLibraryQuestSet()
    if self.libraryQuestSet then return self.libraryQuestSet end
    local set = {}
    for qid in pairs(self.LIBRARY_REWARD_QUESTS) do set[qid] = true end
    if ZC.SecretsData and ZC.SecretsData.ENTRIES then
        for i = 1, #ZC.SecretsData.ENTRIES do
            local e = ZC.SecretsData.ENTRIES[i]
            if e.kind == "BOOK" and e.questID then set[e.questID] = true end
        end
    end
    self.libraryQuestSet = set
    return set
end

function QuestData:IsLibraryQuest(questID)
    if not questID then return false end
    return self:BuildLibraryQuestSet()[questID] == true
end

-- Prefer the live QuestieDB spawn of the book object for BOOK stops.
function QuestData:GetBookQuestCoords(questID, targetMapID, nearX, nearY)
    if not questID or not self:IsQuestieDBReady() then return nil, nil end
    local ok, startedBy = pcall(_G.QuestDB.Get, questID, "startedBy")
    if not ok or type(startedBy) ~= "table" or type(startedBy[2]) ~= "table" then return nil, nil end
    for i = 1, #startedBy[2] do
        local x, y = self:GetEntityCoordInMap("object", startedBy[2][i], targetMapID, nearX, nearY)
        if x and y then return x, y end
    end
    return nil, nil
end

QuestData.recentTurnIns = {}

-- QUEST_TURNED_IN can fire before IsQuestFlaggedCompleted catches up. Remember
-- the id so party sync still publishes the completion on the next snapshot.
function QuestData:NoteTurnIn(questID)
    questID = tonumber(questID)
    if not questID then return end
    self.recentTurnIns = self.recentTurnIns or {}
    self.recentTurnIns[questID] = true
end

function QuestData:IsQuestCompleted(questID)
    if not questID then return false end
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        local ok, done = pcall(C_QuestLog.IsQuestFlaggedCompleted, questID)
        if ok and done then
            if self.recentTurnIns then self.recentTurnIns[questID] = nil end
            return true
        end
    elseif _G.IsQuestFlaggedCompleted then
        local ok, done = pcall(_G.IsQuestFlaggedCompleted, questID)
        if ok and done then
            if self.recentTurnIns then self.recentTurnIns[questID] = nil end
            return true
        end
    end
    if self.recentTurnIns and self.recentTurnIns[questID] then return true end
    return false
end

local function ContextMaskTables()
    local raceMaskTable = (_G.LibQuestieDB and _G.LibQuestieDB.Enum and _G.LibQuestieDB.Enum.raceMaskById) or FALLBACK_RACE_MASKS
    local classMaskTable = (_G.LibQuestieDB and _G.LibQuestieDB.Enum and _G.LibQuestieDB.Enum.classKeys) or FALLBACK_CLASS_MASKS
    return raceMaskTable, classMaskTable
end

function QuestData:GetUnitContext(unit)
    unit = unit or "player"
    local raceID, classFile, faction, level
    if UnitRace then
        local ok, _, _, rid = pcall(UnitRace, unit)
        if ok then raceID = rid end
    end
    if UnitClass then
        local ok, _, cf = pcall(UnitClass, unit)
        if ok then classFile = cf end
    end
    if UnitFactionGroup then
        local ok, fac = pcall(UnitFactionGroup, unit)
        if ok then faction = fac end
    end
    if UnitLevel then
        local ok, lv = pcall(UnitLevel, unit)
        if ok then level = tonumber(lv) end
    end
    level = level or 1

    local raceMaskTable, classMaskTable = ContextMaskTables()
    local classBit = classMaskTable[classFile] or 0
    return {
        raceID = raceID,
        raceBit = raceMaskTable[raceID] or 0,
        classFile = classFile,
        classBit = classBit,
        classKnown = type(classFile) == "string" and classFile ~= "" and classBit > 0,
        faction = faction,
        level = level,
    }
end

function QuestData:GetPlayerContext()
    return self:GetUnitContext("player")
end

-- Match a synced party member to party1/party2/... by GUID, then by name.
function QuestData:FindPartyUnit(member)
    if type(member) ~= "table" then return nil end
    if member.self then return "player" end
    local guid = member.guid
    local name = member.name or member.display
    local Sync = ZC.Sync
    for i = 1, 4 do
        local unit = "party" .. i
        local exists = true
        if UnitExists then
            local ok, ex = pcall(UnitExists, unit)
            exists = ok and ex and true or false
        end
        if exists then
            if guid and guid ~= "" and UnitGUID then
                local ok, g = pcall(UnitGUID, unit)
                if ok and type(g) == "string" and g == guid then return unit end
            end
            if name and UnitName then
                local ok, uname = pcall(UnitName, unit)
                if ok and type(uname) == "string" and uname ~= "" then
                    if Sync and Sync.NamesMatch and Sync.NamesMatch(name, uname) then return unit end
                    if uname == name then return unit end
                end
            end
        end
    end
    return nil
end

-- Context for a party peer. Class comes from UnitClass on the matched party unit,
-- then from synced handshake data. The local player's class is used only when the
-- peer's class cannot be determined, which keeps the previous catch-up behavior.
function QuestData:GetPeerContext(peer, localCtx)
    localCtx = localCtx or self:GetPlayerContext()
    peer = peer or {}
    local unit = self:FindPartyUnit(peer)
    local ctx
    if unit then
        ctx = self:GetUnitContext(unit)
    else
        ctx = {
            raceID = peer.raceID,
            raceBit = 0,
            classFile = peer.classFile,
            classBit = 0,
            classKnown = false,
            faction = localCtx.faction,
            level = tonumber(peer.level) or localCtx.level,
        }
        local raceMaskTable, classMaskTable = ContextMaskTables()
        if peer.raceID then ctx.raceBit = raceMaskTable[peer.raceID] or 0 end
        if type(peer.classFile) == "string" and peer.classFile ~= "" then
            ctx.classBit = classMaskTable[peer.classFile] or 0
            ctx.classKnown = ctx.classBit > 0
        end
    end
    ctx.peer = true
    if type(peer.skills) == "table" then ctx.skills = peer.skills end

    if not ctx.classKnown and type(peer.classFile) == "string" and peer.classFile ~= "" then
        local _, classMaskTable = ContextMaskTables()
        local bitVal = classMaskTable[peer.classFile] or 0
        if bitVal > 0 then
            ctx.classFile = peer.classFile
            ctx.classBit = bitVal
            ctx.classKnown = true
        end
    end
    if (not tonumber(ctx.level) or tonumber(ctx.level) <= 0) and tonumber(peer.level) and tonumber(peer.level) > 0 then
        ctx.level = tonumber(peer.level)
    end
    if (ctx.raceBit or 0) == 0 then
        ctx.raceID = localCtx.raceID
        ctx.raceBit = localCtx.raceBit
    end
    if not tonumber(ctx.level) or tonumber(ctx.level) <= 0 then ctx.level = localCtx.level or 1 end
    if not ctx.classKnown then
        ctx.classFile = localCtx.classFile
        ctx.classBit = localCtx.classBit
        ctx.classFallback = true
    end
    return ctx
end

-- Hard character restrictions only: race, class, level, profession, reputation.
-- Routing filters such as gray, dungeon, and group stay out of this check.
function QuestData:IsQuestTakeableByContext(questID, ctx)
    if not questID or type(ctx) ~= "table" then return true end
    if not _G.QuestDB or type(_G.QuestDB.Get) ~= "function" then return true end

    local reqRaces = _G.QuestDB.Get(questID, "requiredRaces")
    if type(reqRaces) == "number" and reqRaces > 0 then
        if not HasBit64(reqRaces, ctx.raceBit) then return false end
    end

    local reqClasses = self:GetRequiredClasses(questID)
    if type(reqClasses) == "number" and reqClasses > 0 then
        if not HasBit64(reqClasses, ctx.classBit) then return false end
    end

    local reqLevel = _G.QuestDB.Get(questID, "requiredLevel") or 0
    if type(reqLevel) == "number" and reqLevel > (tonumber(ctx.level) or 1) then return false end
    local maxLvl = _G.QuestDB.Get(questID, "requiredMaxLevel")
    if type(maxLvl) == "number" and maxLvl > 0 and (tonumber(ctx.level) or 1) > maxLvl then return false end

    local reqSkill = _G.QuestDB.Get(questID, "requiredSkill")
    if type(reqSkill) == "table" and type(reqSkill[1]) == "number" then
        local need = tonumber(reqSkill[2]) or 1
        if need < 1 then need = 1 end
        if ctx.peer then
            local rank = self:GetPeerSkillRank(ctx, reqSkill[1])
            -- Unknown peer profession must not count as takeable.
            if rank == nil or rank < need then return false end
        else
            local rank = self:GetPlayerSkillRank(reqSkill[1])
            if rank ~= nil and rank < need then return false end
        end
    end

    local minRep = _G.QuestDB.Get(questID, "requiredMinRep")
    if type(minRep) == "table" and type(minRep[2]) == "number" then
        local rep = (not ctx.peer) and self:GetPlayerRepValue(minRep[1]) or nil
        if rep ~= nil and rep < minRep[2] then return false end
    end
    local maxRep = _G.QuestDB.Get(questID, "requiredMaxRep")
    if type(maxRep) == "table" and type(maxRep[2]) == "number" then
        local rep = (not ctx.peer) and self:GetPlayerRepValue(maxRep[1]) or nil
        if rep ~= nil and rep > maxRep[2] then return false end
    end

    return true
end

-- Used by Party Progress. Unknown peer class keeps "Needs quest".
function QuestData:IsMemberQuestEligible(questID, member)
    if not questID or not self:IsQuestieDBReady() then return true end
    if type(member) ~= "table" then return true end
    local ctx
    if member.self then
        ctx = self:GetPlayerContext()
    else
        ctx = self:GetPeerContext(member)
        local reqSkill = _G.QuestDB.Get(questID, "requiredSkill")
        if type(reqSkill) == "table" and type(reqSkill[1]) == "number" then
            local need = tonumber(reqSkill[2]) or 1
            if need < 1 then need = 1 end
            local rank = self:GetPeerSkillRank(ctx, reqSkill[1])
            if rank == nil or rank < need then return false end
        end
        if ctx.classFallback then return true end
    end
    local ok, eligible = pcall(self.IsQuestTakeableByContext, self, questID, ctx)
    if not ok then return true end
    return eligible and true or false
end

function QuestData:FindCoordsInMap(spawns, targetMapID, refX, refY)
    if type(spawns) ~= "table" or not targetMapID then return nil, nil end
    local areas = self.mapToAreas[targetMapID]
    local bestX, bestY, bestD2 = nil, nil, math.huge

    for areaID, coords in pairs(spawns) do
        local mapped = self.areaToMap[areaID]
        if (mapped == targetMapID) or (areas and areas[areaID]) then
            if type(coords) == "table" then
                for i = 1, #coords do
                    local c = coords[i]
                    if type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" then
                        local cx, cy = c[1], c[2]
                        if cx >= 0 and cx <= 100 and cy >= 0 and cy <= 100 and (cx > 0 or cy > 0) then
                            if refX and refY then
                                local dx, dy = cx - refX, cy - refY
                                local d2 = dx * dx + dy * dy
                                if d2 < bestD2 then
                                    bestD2 = d2
                                    bestX, bestY = cx, cy
                                end
                            else
                                return cx, cy
                            end
                        end
                    end
                end
            end
        end
    end
    return bestX, bestY
end

-- Find the first mapID + coords where a spawns table exists (for outbound destination tagging)
function QuestData:FindAnyMapAndCoord(spawns, excludeMapID)
    if type(spawns) ~= "table" then return nil, nil, nil end
    for areaID, coords in pairs(spawns) do
        local mapped = self.areaToMap[areaID]
        if mapped and mapped ~= excludeMapID and type(coords) == "table" and #coords > 0 then
            local c = coords[1]
            if type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" then
                return mapped, c[1], c[2]
            end
        end
    end
    return nil, nil, nil
end

function QuestData:GetDestinationZone(questID, excludeMapID)
    local finishedBy = _G.QuestDB.Get(questID, "finishedBy")
    if type(finishedBy) == "table" then
        if type(finishedBy[1]) == "table" then
            for i = 1, #finishedBy[1] do
                local m, x, y = self:FindAnyMapAndCoord(_G.NpcDB.Get(finishedBy[1][i], "spawns"), excludeMapID)
                if m then return m, self:GetZoneName(m), x, y, _G.NpcDB.Get(finishedBy[1][i], "name") end
            end
        end
        if type(finishedBy[2]) == "table" then
            for i = 1, #finishedBy[2] do
                local m, x, y = self:FindAnyMapAndCoord(_G.ObjectDB.Get(finishedBy[2][i], "spawns"), excludeMapID)
                if m then return m, self:GetZoneName(m), x, y, _G.ObjectDB.Get(finishedBy[2][i], "name") end
            end
        end
    end
    local zos = _G.QuestDB.Get(questID, "zoneOrSort")
    if type(zos) == "number" and zos > 0 then
        local m = self.areaToMap[zos]
        if m and m ~= excludeMapID then
            return m, self:GetZoneName(m), nil, nil, nil
        end
    end
    return nil, "Another Zone", nil, nil, nil
end

function QuestData:GetEntityCoordInMap(entityType, entityID, targetMapID, refX, refY)
    if not entityID then return nil, nil, nil end
    if entityType == "npc" then
        local spawns = _G.NpcDB.Get(entityID, "spawns")
        local x, y = self:FindCoordsInMap(spawns, targetMapID, refX, refY)
        if x and y then return x, y, _G.NpcDB.Get(entityID, "name") end
    elseif entityType == "object" then
        local spawns = _G.ObjectDB.Get(entityID, "spawns")
        local x, y = self:FindCoordsInMap(spawns, targetMapID, refX, refY)
        if x and y then return x, y, _G.ObjectDB.Get(entityID, "name") end
    elseif entityType == "item" then
        local npcDrops = _G.ItemDB.Get(entityID, "npcDrops")
        if type(npcDrops) == "table" then
            for i = 1, math.min(#npcDrops, 10) do
                local x, y, n = self:GetEntityCoordInMap("npc", npcDrops[i], targetMapID, refX, refY)
                if x and y then return x, y, n end
            end
        end
        local objDrops = _G.ItemDB.Get(entityID, "objectDrops")
        if type(objDrops) == "table" then
            for i = 1, math.min(#objDrops, 10) do
                local x, y, n = self:GetEntityCoordInMap("object", objDrops[i], targetMapID, refX, refY)
                if x and y then return x, y, n end
            end
        end
        -- Some collect objectives are bought, not dropped. Dry Times is one of those.
        local vendors = _G.ItemDB.Get(entityID, "vendors")
        if type(vendors) == "table" then
            for i = 1, math.min(#vendors, 10) do
                local x, y, n = self:GetEntityCoordInMap("npc", vendors[i], targetMapID, refX, refY)
                if x and y then return x, y, n end
            end
        end
    end
    return nil, nil, nil
end

-- Crafted or combined objectives often have no drop of their own. Route to the
-- source item the quest says you must gather first.
function QuestData:GetSourceItemCoordInMap(questID, targetMapID, refX, refY)
    local sources = _G.QuestDB.Get(questID, "requiredSourceItems")
    if type(sources) ~= "table" then return nil, nil, nil end
    for i = 1, #sources do
        local itemID = sources[i]
        local x, y, name = self:GetEntityCoordInMap("item", itemID, targetMapID, refX, refY)
        if x and y then return x, y, name, itemID end
    end
    return nil, nil, nil
end

local function ObjectiveId(entry)
    if type(entry) == "table" then return entry[1] end
    return entry
end

-- Creature, object, and item IDs a quest cares about, including the creatures
-- and objects that drop a required item. Used to see whether two quests share work.
function QuestData:GetQuestTargetKeys(questID)
    local keys = {}
    if not questID or not (_G.QuestDB and _G.QuestDB.Get) then return keys end
    local obj = _G.QuestDB.Get(questID, "objectives")
    if type(obj) ~= "table" then return keys end
    local function add(kind, id)
        if id then keys[kind .. ":" .. tostring(id)] = true end
    end
    if type(obj[1]) == "table" then
        for i = 1, #obj[1] do add("c", ObjectiveId(obj[1][i])) end
    end
    if type(obj[2]) == "table" then
        for i = 1, #obj[2] do add("o", ObjectiveId(obj[2][i])) end
    end
    if type(obj[3]) == "table" then
        for i = 1, #obj[3] do
            local itemID = ObjectiveId(obj[3][i])
            add("i", itemID)
            if itemID and _G.ItemDB and _G.ItemDB.Get then
                local drops = _G.ItemDB.Get(itemID, "npcDrops")
                if type(drops) == "table" then
                    for d = 1, #drops do add("c", drops[d]) end
                end
                local objectDrops = _G.ItemDB.Get(itemID, "objectDrops")
                if type(objectDrops) == "table" then
                    for d = 1, #objectDrops do add("o", objectDrops[d]) end
                end
            end
        end
    end
    if type(obj[5]) == "table" then
        for i = 1, #obj[5] do
            local entry = obj[5][i]
            if type(entry) == "table" and type(entry[1]) == "table" then
                for j = 1, #entry[1] do add("c", entry[1][j]) end
            end
        end
    end
    return keys
end

function QuestData:QuestTargetsOverlap(questA, questB)
    if not questA or not questB or questA == questB then return false end
    local a = self:GetQuestTargetKeys(questA)
    local b = self:GetQuestTargetKeys(questB)
    for key in pairs(a) do
        if b[key] then return true end
    end
    return false
end

-- Quests that become available after this quest is turned in.
function QuestData:GetFollowUpQuestIDs(questID)
    local out, seen = {}, {}
    if not questID or not (_G.QuestDB and _G.QuestDB.Get) then return out end
    local nextQ = _G.QuestDB.Get(questID, "nextQuestInChain")
    if type(nextQ) == "number" and nextQ > 0 then
        seen[nextQ] = true
        out[#out + 1] = nextQ
    end
    self._followUpIndex = self._followUpIndex or nil
    if not self._followUpIndex and _G.QuestDB.GetAllIds then
        local index = {}
        local ids = _G.QuestDB.GetAllIds()
        if type(ids) == "table" then
            for i = 1, #ids do
                local qid = ids[i]
                local pre = _G.QuestDB.Get(qid, "preQuestSingle")
                if type(pre) == "table" then
                    for p = 1, #pre do
                        local prev = pre[p]
                        index[prev] = index[prev] or {}
                        index[prev][#index[prev] + 1] = qid
                    end
                end
            end
        end
        self._followUpIndex = index
    end
    local extra = self._followUpIndex and self._followUpIndex[questID]
    if type(extra) == "table" then
        for i = 1, #extra do
            if not seen[extra[i]] then
                seen[extra[i]] = true
                out[#out + 1] = extra[i]
            end
        end
    end
    return out
end

function QuestData:QuestHasWorldObjectives(questID)
    local obj = _G.QuestDB.Get(questID, "objectives")
    if type(obj) == "table" then
        if type(obj[1]) == "table" and #obj[1] > 0 then return true end
        if type(obj[2]) == "table" and #obj[2] > 0 then return true end
        if type(obj[3]) == "table" and #obj[3] > 0 then return true end
        if type(obj[5]) == "table" and #obj[5] > 0 then return true end
    end
    local triggerEnd = _G.QuestDB.Get(questID, "triggerEnd")
    if type(triggerEnd) == "table" and type(triggerEnd[2]) == "table" then return true end
    return false
end

-- v1.7.8: join up to three drop-source names into a readable list.
local function JoinDropSourceNames(names)
    if type(names) ~= "table" then return nil end
    local n = #names
    if n <= 0 then return nil end
    if n == 1 then return names[1] end
    if n == 2 then return names[1] .. " and " .. names[2] end
    return names[1] .. ", " .. names[2] .. ", and " .. names[3]
end

local function LabelMentionsDropSource(label, names)
    if type(label) ~= "string" or label == "" or type(names) ~= "table" then return false end
    local low = string.lower(label)
    for i = 1, #names do
        local name = names[i]
        if type(name) == "string" and name ~= "" and string.find(low, string.lower(name), 1, true) then
            return true
        end
    end
    return false
end

-- v1.7.8: unique NPC/object names that drop this item and spawn in the target zone.
function QuestData:GetItemDropSourceNamesInMap(itemID, targetMapID, refX, refY)
    local names = {}
    local seen = {}
    if not itemID or not _G.ItemDB or not _G.ItemDB.Get then return names end

    local function addFrom(entityType, ids)
        if type(ids) ~= "table" then return end
        for i = 1, #ids do
            if #names >= 3 then return end
            local id = ids[i]
            if type(id) == "table" then id = id[1] end
            local x, y, name = self:GetEntityCoordInMap(entityType, id, targetMapID, refX, refY)
            if x and y and type(name) == "string" and name ~= "" and not seen[name] then
                seen[name] = true
                names[#names + 1] = name
            end
        end
    end

    addFrom("npc", _G.ItemDB.Get(itemID, "npcDrops"))
    if #names < 3 then
        addFrom("object", _G.ItemDB.Get(itemID, "objectDrops"))
    end
    return names
end

function QuestData:GetItemDropSourceTextInMap(itemID, targetMapID, refX, refY, fallbackName)
    local names = self:GetItemDropSourceNamesInMap(itemID, targetMapID, refX, refY)
    local text = JoinDropSourceNames(names)
    if (not text or text == "") and type(fallbackName) == "string" and fallbackName ~= "" then
        return fallbackName, { fallbackName }
    end
    return text, names
end

function QuestData:FormatPickupSublabel(sType, sName, dropFrom)
    if sType == "item" then
        local text = "Drop: " .. (sName or "Quest Giver")
        if type(dropFrom) == "string" and dropFrom ~= "" then
            text = text .. " from " .. dropFrom
        end
        return text
    end
    return "Accept from " .. (sName or "Quest Giver")
end

function QuestData:FormatCollectSublabel(label, itemName, srcName, dropFrom, dropNames)
    if type(dropFrom) ~= "string" or dropFrom == "" then
        dropFrom = nil
    end
    if type(dropNames) ~= "table" or #dropNames == 0 then
        dropNames = dropFrom and { dropFrom } or nil
    end
    if type(label) == "string" and label ~= "" then
        if dropFrom and not LabelMentionsDropSource(label, dropNames) then
            return label .. " from " .. dropFrom
        end
        return label
    end
    if itemName then
        if dropFrom then
            return "Collect " .. itemName .. " from " .. dropFrom
        end
        return "Collect " .. itemName
    end
    return srcName or "Collect Item"
end

function QuestData:GetStarterInMap(questID, targetMapID, refX, refY)
    local startedBy = _G.QuestDB.Get(questID, "startedBy")
    if type(startedBy) ~= "table" then return nil, nil, nil end
    if type(startedBy[1]) == "table" then
        for i = 1, #startedBy[1] do
            local x, y, name = self:GetEntityCoordInMap("npc", startedBy[1][i], targetMapID, refX, refY)
            if x and y then return x, y, name, "npc" end
        end
    end
    if type(startedBy[2]) == "table" then
        for i = 1, #startedBy[2] do
            local x, y, name = self:GetEntityCoordInMap("object", startedBy[2][i], targetMapID, refX, refY)
            if x and y then return x, y, name, "object" end
        end
    end
    if type(startedBy[3]) == "table" then
        for i = 1, #startedBy[3] do
            local itemID = startedBy[3][i]
            local x, y, name = self:GetEntityCoordInMap("item", itemID, targetMapID, refX, refY)
            if x and y then
                local itemName = _G.ItemDB.Get(itemID, "name") or name
                local dropFrom = self:GetItemDropSourceTextInMap(itemID, targetMapID, refX, refY, name)
                return x, y, itemName, "item", dropFrom
            end
        end
    end
    return nil, nil, nil
end

function QuestData:GetFinisherInMap(questID, targetMapID, refX, refY)
    local finishedBy = _G.QuestDB.Get(questID, "finishedBy")
    if type(finishedBy) ~= "table" then return nil, nil, nil end
    if type(finishedBy[1]) == "table" then
        for i = 1, #finishedBy[1] do
            local x, y, name = self:GetEntityCoordInMap("npc", finishedBy[1][i], targetMapID, refX, refY)
            if x and y then return x, y, name end
        end
    end
    if type(finishedBy[2]) == "table" then
        for i = 1, #finishedBy[2] do
            local x, y, name = self:GetEntityCoordInMap("object", finishedBy[2][i], targetMapID, refX, refY)
            if x and y then return x, y, name end
        end
    end
    return nil, nil, nil
end

local function NormalizeObjectiveLabel(s)
    if type(s) ~= "string" then return "" end
    s = string.lower(s)
    s = s:gsub("^%s*%d+%s*/%s*%d+%s+", "")
    s = s:gsub("%s*:?%s*%d+%s*/%s*%d+%s*$", "")
    s = s:gsub("%s*%(%d+%s*/%s*%d+%)%s*$", "")
    s = s:gsub("%s+slain$", "")
    s = s:gsub("%s+collected$", "")
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    return s
end

function QuestData:GetObjectiveStopsInMap(questID, targetMapID, logObjectives, refX, refY)
    local stops = {}
    local obj = _G.QuestDB.Get(questID, "objectives")
    local triggerEnd = _G.QuestDB.Get(questID, "triggerEnd")
    local qName = _G.QuestDB.Get(questID, "name") or ("Quest #" .. tostring(questID))
    local qLevel = _G.QuestDB.Get(questID, "questLevel") or 0

    local siblingNames = {}
    local function NoteSibling(label)
        local n = NormalizeObjectiveLabel(label)
        if n ~= "" then siblingNames[n] = true end
    end
    if type(obj) == "table" then
        if type(obj[1]) == "table" then
            for i = 1, #obj[1] do
                local e = obj[1][i]
                local id = type(e) == "table" and e[1] or e
                NoteSibling((type(e) == "table" and e[2]) or (_G.NpcDB and _G.NpcDB.Get and _G.NpcDB.Get(id, "name")))
            end
        end
        if type(obj[2]) == "table" then
            for i = 1, #obj[2] do
                local e = obj[2][i]
                local id = type(e) == "table" and e[1] or e
                NoteSibling((type(e) == "table" and e[2]) or (_G.ObjectDB and _G.ObjectDB.Get and _G.ObjectDB.Get(id, "name")))
            end
        end
        if type(obj[3]) == "table" then
            for i = 1, #obj[3] do
                local e = obj[3][i]
                local id = type(e) == "table" and e[1] or e
                NoteSibling((type(e) == "table" and e[2]) or (_G.ItemDB and _G.ItemDB.Get and _G.ItemDB.Get(id, "name")))
            end
        end
        if type(obj[5]) == "table" then
            for i = 1, #obj[5] do
                local e = obj[5][i]
                if type(e) == "table" then NoteSibling(e[3]) end
            end
        end
    end

    local function IsLabelDone(label)
        if not logObjectives or #logObjectives == 0 then return false end
        if not label or label == "" then return false end
        local want = NormalizeObjectiveLabel(label)
        if want == "" then return false end
        -- Pass 1: exact normalized name match ("night web spider" ~= "young night web spider").
        for i = 1, #logObjectives do
            local lo = logObjectives[i]
            if lo.text and NormalizeObjectiveLabel(lo.text) == want then
                return lo.finished == true
            end
        end
        -- Pass 2: fallback substring match, skipping leaderboard lines that belong to a sibling objective.
        local low = string.lower(label)
        for i = 1, #logObjectives do
            local lo = logObjectives[i]
            if lo.text then
                local normLo = NormalizeObjectiveLabel(lo.text)
                if not (normLo ~= want and siblingNames[normLo]) and string.find(string.lower(lo.text), low, 1, true) then
                    return lo.finished == true
                end
            end
        end
        return false
    end

    if type(obj) == "table" then
        if type(obj[1]) == "table" then
            for i = 1, #obj[1] do
                local entry = obj[1][i]
                local npcID = type(entry) == "table" and entry[1] or entry
                local label = type(entry) == "table" and entry[2] or nil
                local x, y, npcName = self:GetEntityCoordInMap("npc", npcID, targetMapID, refX, refY)
                if x and y and not IsLabelDone(label or npcName) then
                    stops[#stops + 1] = {
                        id = "obj_q" .. questID .. "_c" .. tostring(npcID),
                        kind = "OBJECTIVE",
                        questID = questID,
                        questLevel = qLevel,
                        name = qName,
                        sublabel = label or ("Slay " .. (npcName or "Target")),
                        npcID = npcID,
                        x = x, y = y,
                        mapID = targetMapID,
                    }
                end
            end
        end
        if type(obj[2]) == "table" then
            for i = 1, #obj[2] do
                local entry = obj[2][i]
                local objID = type(entry) == "table" and entry[1] or entry
                local label = type(entry) == "table" and entry[2] or nil
                local x, y, objName = self:GetEntityCoordInMap("object", objID, targetMapID, refX, refY)
                if x and y and not IsLabelDone(label or objName) then
                    stops[#stops + 1] = {
                        id = "obj_q" .. questID .. "_o" .. tostring(objID),
                        kind = "OBJECTIVE",
                        questID = questID,
                        questLevel = qLevel,
                        name = qName,
                        sublabel = label or (objName or "Interact"),
                        objectID = objID,
                        x = x, y = y,
                        mapID = targetMapID,
                    }
                end
            end
        end
        if type(obj[3]) == "table" then
            for i = 1, #obj[3] do
                local entry = obj[3][i]
                local itemID = type(entry) == "table" and entry[1] or entry
                local label = type(entry) == "table" and entry[2] or nil
                local itemName = _G.ItemDB.Get(itemID, "name")
                if not IsLabelDone(label or itemName) then
                    local x, y, srcName = self:GetEntityCoordInMap("item", itemID, targetMapID, refX, refY)
                    if not x or not y then
                        x, y, srcName = self:GetSourceItemCoordInMap(questID, targetMapID, refX, refY)
                    end
                    if x and y then
                        local dropFrom, dropNames = self:GetItemDropSourceTextInMap(itemID, targetMapID, refX, refY, srcName)
                        stops[#stops + 1] = {
                            id = "obj_q" .. questID .. "_i" .. tostring(itemID),
                            kind = "OBJECTIVE",
                            questID = questID,
                            questLevel = qLevel,
                            name = qName,
                            sublabel = self:FormatCollectSublabel(label, itemName, srcName, dropFrom, dropNames),
                            itemID = itemID,
                            x = x, y = y,
                            mapID = targetMapID,
                        }
                    end
                end
            end
        end
        if type(obj[5]) == "table" then
            for i = 1, #obj[5] do
                local entry = obj[5][i]
                if type(entry) == "table" and type(entry[1]) == "table" then
                    local label = entry[3]
                    if not IsLabelDone(label) then
                        for j = 1, #entry[1] do
                            local x, y, npcName = self:GetEntityCoordInMap("npc", entry[1][j], targetMapID, refX, refY)
                            if x and y then
                                stops[#stops + 1] = {
                                    id = "obj_q" .. questID .. "_k" .. tostring(i),
                                    kind = "OBJECTIVE",
                                    questID = questID,
                                    questLevel = qLevel,
                                    name = qName,
                                    sublabel = label or (npcName or "Objective"),
                                    npcID = entry[1][j],
                                    x = x, y = y,
                                    mapID = targetMapID,
                                }
                                break
                            end
                        end
                    end
                end
            end
        end
    end

    if #stops == 0 and type(triggerEnd) == "table" and type(triggerEnd[2]) == "table" then
        local triggerLabel = triggerEnd[1] or "Complete Objective"
        if not IsLabelDone(triggerLabel) then
            local x, y = self:FindCoordsInMap(triggerEnd[2], targetMapID, refX, refY)
            if x and y then
                stops[#stops + 1] = {
                    id = "obj_q" .. questID .. "_trig",
                    kind = "OBJECTIVE",
                    questID = questID,
                    questLevel = qLevel,
                    name = qName,
                    sublabel = triggerLabel,
                    x = x, y = y,
                    mapID = targetMapID,
                }
            end
        end
    end

    return stops
end

-- v1.6.6: objective "finished" flags may be booleans or 1/0 numbers depending on the client.
local function IsDoneFlag(v)
    return v == true or v == 1
end

-- v1.7.13: 7/7 counts as done even if the client leaves finished false.
local function IsObjectiveDone(finished, fulfilled, required)
    if IsDoneFlag(finished) then return true end
    fulfilled, required = tonumber(fulfilled), tonumber(required)
    return fulfilled ~= nil and required ~= nil and required > 0 and fulfilled >= required
end

-- v1.7.9: pull numFulfilled/numRequired from the API, or from "3/8" in the objective text.
local function ObjectiveCounts(raw, text)
    local fulfilled = raw and tonumber(raw.numFulfilled) or nil
    local required = raw and tonumber(raw.numRequired) or nil
    if (not fulfilled or not required) and type(text) == "string" then
        local a, b = text:match("(%d+)%s*/%s*(%d+)")
        fulfilled = fulfilled or tonumber(a)
        required = required or tonumber(b)
    end
    return fulfilled, required
end

-- v1.7.23: escort/event objectives often leave finished false after the quest is
-- already ready to turn in. A counted kill or collect that is not full still
-- means the quest is not ready (v1.6.6).
local function IsEventObjective(obj)
    return type(obj) == "table" and obj.type == "event"
end

local function HasCountedUnfinished(objs)
    if type(objs) ~= "table" then return false end
    for i = 1, #objs do
        local obj = objs[i]
        if obj and not obj.finished and not IsEventObjective(obj) then
            local fulfilled = tonumber(obj.numFulfilled)
            local required = tonumber(obj.numRequired)
            if required and required > 0 and (not fulfilled or fulfilled < required) then
                return true
            end
        end
    end
    return false
end

local function ResolveQuestComplete(rawComplete, objs)
    local raw = (rawComplete == true or rawComplete == 1)
    if type(objs) ~= "table" or #objs == 0 then
        return raw
    end
    if HasCountedUnfinished(objs) then
        return false
    end
    if raw then
        return true
    end
    for i = 1, #objs do
        if objs[i] and not objs[i].finished then
            return false
        end
    end
    return true
end

-- v1.7.12: one arrow line per unfinished objective, with 4/7 when counts exist.
function QuestData:FormatArrowObjectiveLine(obj)
    if type(obj) ~= "table" then return nil end
    local text = type(obj.text) == "string" and obj.text or "Objective"
    local name = text:gsub("^%s*%d+%s*/%s*%d+%s*", "")
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then name = text end
    local fulfilled = tonumber(obj.numFulfilled)
    local required = tonumber(obj.numRequired)
    if fulfilled and required and required > 0 then
        return string.format("%s (%d/%d)", name, math.floor(fulfilled), math.floor(required))
    end
    return name
end

function QuestData:GetUnfinishedObjectiveLines(questID, activeLog)
    local qid = tonumber(questID)
    if not qid then return nil end
    local log = type(activeLog) == "table" and activeLog or self:GetActiveQuestLog()
    local q = log and (log[qid] or log[tostring(qid)])
    if not q or type(q.objectives) ~= "table" then return nil end
    local lines = {}
    for i = 1, #q.objectives do
        local obj = q.objectives[i]
        if obj and not obj.finished then
            local line = self:FormatArrowObjectiveLine(obj)
            if line then lines[#lines + 1] = line end
        end
    end
    return lines
end

-- Forever's quest log count is shown rows, then real quests. Collapsed headers
-- hide their quests from the shown rows, so a scan that trusts the first number
-- misses accepted quests. Expand those headers, read every quest, then put the
-- headers back the way the player left them.
local function QuestLogCounts()
    if C_QuestLog and type(C_QuestLog.GetNumQuestLogEntries) == "function" then
        local ok, shown, quests = pcall(C_QuestLog.GetNumQuestLogEntries)
        if ok and type(shown) == "number" then
            return shown, tonumber(quests) or shown
        end
    end
    if type(GetNumQuestLogEntries) == "function" then
        local ok, shown, quests = pcall(GetNumQuestLogEntries)
        if ok and type(shown) == "number" then
            return shown, tonumber(quests) or shown
        end
    end
    return 0, 0
end

local function ReadQuestLogHeader(index)
    if C_QuestLog and type(C_QuestLog.GetInfo) == "function" then
        local ok, info = pcall(C_QuestLog.GetInfo, index)
        if ok and type(info) == "table" then
            return info.isHeader and true or false, info.isCollapsed and true or false, info.title
        end
    end
    if type(GetQuestLogTitle) == "function" then
        local ok, title, _, _, isHeader, isCollapsed = pcall(GetQuestLogTitle, index)
        if ok then return isHeader and true or false, isCollapsed and true or false, title end
    end
    return false, false, nil
end

-- Never open or close the player's quest headers. Doing that rebuilds the
-- quest list and can stop a click from selecting a quest.
function QuestData:NoteQuestLogID(questID)
    questID = tonumber(questID)
    if not questID or questID <= 0 then return end
    self.knownLogIDs = self.knownLogIDs or {}
    self.knownLogIDs[questID] = true
end

function QuestData:ForgetQuestLogID(questID)
    questID = tonumber(questID)
    if not questID or not self.knownLogIDs then return end
    self.knownLogIDs[questID] = nil
end

function QuestData:QuestEntryFromID(qid, title)
    qid = tonumber(qid)
    if not qid or qid <= 0 then return nil end
    if C_QuestLog and type(C_QuestLog.IsOnQuest) == "function" then
        local okOn, on = pcall(C_QuestLog.IsOnQuest, qid)
        if okOn and not (on == true or on == 1) then return nil end
    end
    local isComplete = false
    if C_QuestLog and type(C_QuestLog.IsComplete) == "function" then
        local okC, done = pcall(C_QuestLog.IsComplete, qid)
        isComplete = okC and (done == true or done == 1)
    end
    if (not title or title == "") and C_QuestLog and type(C_QuestLog.GetTitleForQuestID) == "function" then
        local okT, got = pcall(C_QuestLog.GetTitleForQuestID, qid)
        if okT then title = got end
    end
    if (not title or title == "") and _G.QuestDB and _G.QuestDB.Get then
        title = _G.QuestDB.Get(qid, "name")
    end
    local objs = {}
    if C_QuestLog and type(C_QuestLog.GetQuestObjectives) == "function" then
        local okO, rawObjs = pcall(C_QuestLog.GetQuestObjectives, qid)
        if okO and type(rawObjs) == "table" then
            for j = 1, #rawObjs do
                local ro = rawObjs[j]
                local fulfilled, required = ObjectiveCounts(ro, ro.text)
                local fin = IsObjectiveDone(ro.finished, fulfilled, required)
                objs[#objs + 1] = {
                    text = ro.text,
                    finished = fin,
                    numFulfilled = fulfilled,
                    numRequired = required,
                    type = ro.type,
                    itemID = tonumber(ro.itemID),
                }
            end
            if #rawObjs > 0 then
                isComplete = ResolveQuestComplete(isComplete, objs)
            end
        end
    end
    return {
        questID = qid,
        title = title or ("Quest #" .. qid),
        isComplete = isComplete == true or isComplete == 1,
        objectives = objs,
    }
end

function QuestData:DiscoverHiddenQuestIDs(active)
    local shown, quests = QuestLogCounts()
    local visible = 0
    for _ in pairs(active) do visible = visible + 1 end
    if type(quests) ~= "number" or visible >= quests then return end

    self.knownLogIDs = self.knownLogIDs or {}
    local function consider(qid)
        qid = tonumber(qid)
        if not qid or active[qid] then return end
        local entry = self:QuestEntryFromID(qid)
        if entry then
            active[qid] = entry
            self.knownLogIDs[qid] = true
        end
    end
    for qid in pairs(self.knownLogIDs) do
        consider(qid)
    end
    visible = 0
    for _ in pairs(active) do visible = visible + 1 end
    if visible >= quests then return end
    if not self:IsQuestieDBReady() or not _G.QuestDB.GetAllIds then return end
    local now = GetTime and GetTime() or 0
    if self._hiddenQuestScanAt and (now - self._hiddenQuestScanAt) < 2 then return end
    self._hiddenQuestScanAt = now
    -- One pass over known quest ids finds work hidden under a collapsed header
    -- without touching the quest list the player is clicking.
    local ids = _G.QuestDB.GetAllIds()
    if type(ids) ~= "table" then return end
    for i = 1, #ids do
        consider(ids[i])
        visible = 0
        for _ in pairs(active) do visible = visible + 1 end
        if visible >= quests then return end
    end
end

function QuestData:QuestIsInLog(questID)
    questID = tonumber(questID)
    if not questID then return false end
    if C_QuestLog and type(C_QuestLog.IsOnQuest) == "function" then
        local ok, on = pcall(C_QuestLog.IsOnQuest, questID)
        if ok and (on == true or on == 1) then return true end
    end
    return false
end

function QuestData:GetActiveQuestLog()
    local active = self:ReadActiveQuestLog()
    self:DiscoverHiddenQuestIDs(active)
    return active
end

function QuestData:ReadActiveQuestLog()
    local active = {}
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
        local num = QuestLogCounts()
        if type(num) == "number" then
            for i = 1, num do
                local okI, info = pcall(C_QuestLog.GetInfo, i)
                local qid = okI and type(info) == "table" and tonumber(info.questID) or nil
                if qid and qid > 0 and not info.isHeader then
                    self:NoteQuestLogID(qid)
                    local rawComplete = (C_QuestLog.IsComplete and C_QuestLog.IsComplete(qid)) or info.isComplete
                    local isComplete = (rawComplete == true or rawComplete == 1)
                    local objs = {}
                    if C_QuestLog.GetQuestObjectives then
                        local okO, rawObjs = pcall(C_QuestLog.GetQuestObjectives, qid)
                        if okO and type(rawObjs) == "table" then
                            for j = 1, #rawObjs do
                                local ro = rawObjs[j]
                                local fulfilled, required = ObjectiveCounts(ro, ro.text)
                                local fin = IsObjectiveDone(ro.finished, fulfilled, required)
                                objs[#objs + 1] = {
                                    text = ro.text,
                                    finished = fin,
                                    numFulfilled = fulfilled,
                                    numRequired = required,
                                    type = ro.type,
                                    itemID = tonumber(ro.itemID),
                                }
                            end
                            if #rawObjs > 0 then
                                -- v1.6.6: a counted unfinished objective means the quest is NOT ready to turn in
                                -- v1.7.23: a ready-for-turn-in flag wins when the leftover objective is an escort
                                isComplete = ResolveQuestComplete(isComplete, objs)
                            end
                        end
                    end
                    active[qid] = {
                        questID = qid,
                        title = info.title or ("Quest #" .. qid),
                        isComplete = isComplete == true or isComplete == 1,
                        objectives = objs,
                    }
                end
            end
            return active
        end
    end

    if GetNumQuestLogEntries and GetQuestLogTitle then
        local num = QuestLogCounts()
        for i = 1, num do
            local title, _, _, isHeader, _, isComplete, _, questID = GetQuestLogTitle(i)
            questID = tonumber(questID)
            if not isHeader and questID and questID > 0 then
                self:NoteQuestLogID(questID)
                local objs = {}
                local numObj = GetNumQuestLeaderBoards and GetNumQuestLeaderBoards(i) or 0
                for j = 1, numObj do
                    local text, _, finished = GetQuestLogLeaderBoard(j, i)
                    local fulfilled, required = ObjectiveCounts(nil, text)
                    local fin = IsObjectiveDone(finished, fulfilled, required)
                    objs[#objs + 1] = {
                        text = text,
                        finished = fin,
                        numFulfilled = fulfilled,
                        numRequired = required,
                    }
                end
                local complete
                if numObj > 0 then
                    complete = ResolveQuestComplete(isComplete, objs)
                else
                    complete = (isComplete == 1 or isComplete == true)
                end
                active[questID] = {
                    questID = questID,
                    title = title or ("Quest #" .. questID),
                    isComplete = complete,
                    objectives = objs,
                }
            end
        end
    end
    return active
end

function QuestData:GetCandidateQuestIDsForZone(targetMapID)
    if self.zoneIndexCache[targetMapID] then
        return self.zoneIndexCache[targetMapID]
    end
    local list = {}
    if not self:IsQuestieDBReady() then return list end

    local areas = self.mapToAreas[targetMapID] or {}
    local allIDs = _G.QuestDB.GetAllIds()
    if type(allIDs) ~= "table" then return list end

    for i = 1, #allIDs do
        local qid = allIDs[i]
        local zos = _G.QuestDB.Get(qid, "zoneOrSort")
        local matchesZone = false
        if type(zos) == "number" and zos > 0 then
            if areas[zos] or self.areaToMap[zos] == targetMapID then
                matchesZone = true
            end
        end
        if not matchesZone then
            local sx = self:GetStarterInMap(qid, targetMapID)
            if sx then matchesZone = true end
        end
        if matchesZone then
            list[#list + 1] = qid
        end
    end

    self.zoneIndexCache[targetMapID] = list
    return list
end

-- v1.6.0 dungeon detection. QuestieDB has no questType field; dungeon quests carry
-- the dungeon area ID (or an alternate area ID) in zoneOrSort. IDs from QuestieDB
-- support/Forever/Zones/dungeons.lua.
QuestData.DUNGEON_AREAS = {
    [206]=true,[10057]=true,[10058]=true, [209]=true,[10014]=true,[10015]=true,[10016]=true,[10017]=true,[10018]=true,[10019]=true,
    [491]=true,[1717]=true, [717]=true, [718]=true, [719]=true,[10020]=true,[10021]=true, [721]=true,[133]=true,[10030]=true,[10031]=true,[10032]=true,
    [796]=true,[6109]=true,[6386]=true,[10008]=true,[10009]=true,[10010]=true, [1176]=true,[978]=true, [1196]=true,[10053]=true,
    [1337]=true,[1517]=true,[10033]=true, [1477]=true,[1417]=true, [1581]=true,[10029]=true, [1583]=true,[10003]=true,[10004]=true,[10005]=true,[10006]=true,[10007]=true,
    [1584]=true,[1585]=true, [1977]=true, [2017]=true, [2057]=true,[10011]=true,[10012]=true,[10013]=true, [2100]=true,[10000]=true,
    [2159]=true, [2557]=true, [2677]=true, [2717]=true, [3428]=true,[10040]=true,[10041]=true, [3429]=true, [3456]=true,[10062]=true,[10063]=true,[10064]=true,[10065]=true,[10066]=true,
    [2437]=true,
}

function QuestData:IsDungeonQuest(questID)
    local zos = _G.QuestDB and _G.QuestDB.Get and _G.QuestDB.Get(questID, "zoneOrSort")
    return type(zos) == "number" and self.DUNGEON_AREAS[zos] == true
end

-- Questie Forever uiMapIDs used by dungeon entity spawns, paired with the
-- instance map Shortest Path Forever stores for that door.
QuestData.DUNGEON_UIMAP_INSTANCE = {
    [310] = 33, [225] = 34, [291] = 36, [279] = 43, [301] = 47, [221] = 48,
    [230] = 70, [226] = 90, [220] = 109, [300] = 129, [302] = 189, [219] = 209,
    [253] = 229, [242] = 230, [243] = 230, [248] = 249, [306] = 289, [233] = 309,
    [317] = 329, [280] = 349, [213] = 389, [232] = 409, [234] = 429, [287] = 469,
    [247] = 509, [320] = 531, [166] = 533,
}

-- Forever GetInstanceInfo returns the instance map ID as its eighth value.
-- Area IDs are the Questie Forever dungeon sorts, including wing and alias sorts.
QuestData.INSTANCE_AREAS = {
    [33] = { 209, 10014, 10015, 10016, 10017, 10018, 10019 },
    [34] = { 717 },
    [36] = { 1581, 10029 },
    [43] = { 718 },
    [47] = { 491, 1717 },
    [48] = { 719, 10020, 10021 },
    [70] = { 1337, 1517, 10033 },
    [90] = { 721, 133, 10030, 10031, 10032 },
    [109] = { 1477, 1417 },
    [129] = { 722 },
    [189] = { 796, 6109, 6386, 10008, 10009, 10010 },
    [209] = { 1176, 978 },
    [229] = { 1583, 10003, 10004, 10005, 10006, 10007 },
    [230] = { 1584, 1585 },
    [249] = { 2159 },
    [289] = { 2057, 10011, 10012, 10013 },
    [309] = { 1977 },
    [329] = { 2017 },
    [349] = { 2100, 10000 },
    [389] = { 2437 },
    [409] = { 2717 },
    [429] = { 2557 },
    [469] = { 2677 },
    [509] = { 3429 },
    [531] = { 3428, 10040, 10041 },
    [533] = { 3456, 10062, 10063, 10064, 10065, 10066 },
    [2791] = { 15532 },
    [2804] = { 15825 },
    [2807] = { 15828 },
    [2817] = { 15938 },
    [2902] = { 16295 },
    [2921] = { 16394 },
    [2959] = { 16544 },
    [2970] = { 16550 },
    [2974] = { 16554 },
    [2981] = { 16597 },
    [2994] = { 16620 },
    [2998] = { 16732 },
    [2999] = { 16611 },
    [3001] = { 16667 },
    [3039] = { 16842 },
    [3052] = { 16871 },
    [3065] = { 16919 },
    [3109] = { 17191 },
}

QuestData.INSTANCE_NAMES = {
    [33] = "Shadowfang Keep", [34] = "Stormwind Stockade", [36] = "The Deadmines",
    [43] = "Wailing Caverns", [47] = "Razorfen Kraul", [48] = "Blackfathom Deeps",
    [70] = "Uldaman", [90] = "Gnomeregan", [109] = "Sunken Temple", [129] = "Razorfen Downs",
    [189] = "Scarlet Monastery", [209] = "Zul'Farrak", [229] = "Blackrock Spire",
    [230] = "Blackrock Depths", [249] = "Onyxia's Lair", [289] = "Scholomance",
    [309] = "Zul'Gurub", [329] = "Stratholme", [349] = "Maraudon", [389] = "Ragefire Chasm",
    [409] = "Molten Core", [429] = "Dire Maul", [469] = "Blackwing Lair",
    [509] = "Ruins of Ahn'Qiraj", [531] = "Ahn'Qiraj", [533] = "Naxxramas",
    [2981] = "Hyjal Summit", [3001] = "The Shaper's Terrace", [3052] = "The Barrow Deeps",
}

local function TextHas(hay, needle)
    if type(hay) ~= "string" or type(needle) ~= "string" or needle == "" then return false end
    return hay:lower():find(needle:lower(), 1, true) ~= nil
end

local function FactionOK(entryFaction, playerFaction)
    if not entryFaction or entryFaction == "ALL" or entryFaction == "Both" then return true end
    if not playerFaction then return true end
    return entryFaction == playerFaction
end

-- party and raid only. Battlegrounds and arenas stay on the zone list.
function QuestData:CurrentDungeon()
    if type(IsInInstance) ~= "function" or type(GetInstanceInfo) ~= "function" then return nil end
    local okIn, inInst, instType = pcall(IsInInstance)
    if not okIn or not inInst then return nil end
    local okInfo, name, infoType, _, _, _, _, _, instanceID = pcall(GetInstanceInfo)
    if not okInfo then return nil end
    local kind = infoType or instType
    if kind ~= "party" and kind ~= "raid" then return nil end
    if type(instanceID) ~= "number" or instanceID <= 0 then return nil end
    local areas = self.INSTANCE_AREAS[instanceID]
    local areaSet = {}
    if areas then
        for i = 1, #areas do areaSet[areas[i]] = true end
    end
    return {
        id = instanceID,
        name = (type(name) == "string" and name ~= "" and name) or self.INSTANCE_NAMES[instanceID] or "Dungeon",
        kind = kind,
        areas = areaSet,
        known = areas ~= nil,
    }
end

-- Quest, book, and recipe lists for one instance. Built once QuestieDB is ready.
-- An empty result is never stored before that.
function QuestData:DungeonIndex(instanceID)
    self.dungeonIndex = self.dungeonIndex or {}
    return self.dungeonIndex[instanceID]
end

local function SpawnInAreas(spawns, areas)
    if type(spawns) ~= "table" or type(areas) ~= "table" then return false end
    for areaID in pairs(spawns) do
        if areas[areaID] then return true end
    end
    return false
end

-- A quest belongs here when its sort is one of the instance areas, or when an
-- objective creature or object has a spawn in one of those areas.
function QuestData:QuestBelongsToDungeon(questID, areas)
    local zos = _G.QuestDB.Get(questID, "zoneOrSort")
    if type(zos) == "number" and areas[zos] then return true end
    local obj = _G.QuestDB.Get(questID, "objectives")
    if type(obj) ~= "table" then return false end
    if type(obj[1]) == "table" and _G.NpcDB and _G.NpcDB.Get then
        for i = 1, #obj[1] do
            local e = obj[1][i]
            local id = type(e) == "table" and e[1] or e
            if id and SpawnInAreas(_G.NpcDB.Get(id, "spawns"), areas) then return true end
        end
    end
    if type(obj[2]) == "table" and _G.ObjectDB and _G.ObjectDB.Get then
        for i = 1, #obj[2] do
            local e = obj[2][i]
            local id = type(e) == "table" and e[1] or e
            if id and SpawnInAreas(_G.ObjectDB.Get(id, "spawns"), areas) then return true end
        end
    end
    return false
end

function QuestData:EnsureDungeonIndex(dungeon)
    if not dungeon or not dungeon.known or not self:IsQuestieDBReady() then return nil end
    local cached = self:DungeonIndex(dungeon.id)
    if cached and cached.ready then return cached end
    if cached and cached.building then return cached end

    local ids = _G.QuestDB.GetAllIds and _G.QuestDB.GetAllIds() or {}
    local index = { quests = {}, books = {}, recipes = {}, ready = false, building = true, cursor = 1, ids = ids }
    self.dungeonIndex[dungeon.id] = index
    self.dungeonIndexWalks = (self.dungeonIndexWalks or 0) + 1

    local function consider(qid)
        if self:IsLibraryQuest(qid) then return end
        if self:QuestBelongsToDungeon(qid, dungeon.areas) then
            index.quests[#index.quests + 1] = qid
        end
    end

    local function finish()
        if ZC.SecretsData and ZC.SecretsData.ENTRIES then
            for i = 1, #ZC.SecretsData.ENTRIES do
                local e = ZC.SecretsData.ENTRIES[i]
                if e.inDungeon and e.kind == "BOOK" and (TextHas(e.subzone, dungeon.name) or TextHas(e.notes, dungeon.name) or TextHas(e.name, dungeon.name)) then
                    index.books[#index.books + 1] = e
                end
            end
        end
        if ZC.RecipesData and ZC.RecipesData.ENTRIES then
            for i = 1, #ZC.RecipesData.ENTRIES do
                local e = ZC.RecipesData.ENTRIES[i]
                if e.inDungeon and (TextHas(e.notes, dungeon.name) or TextHas(e.sourceName, dungeon.name)) then
                    index.recipes[#index.recipes + 1] = e
                end
            end
        end
        index.ready = true
        index.building = false
        index.ids = nil
        if ZC.ScheduleRefresh then ZC.ScheduleRefresh(0.5, "dungeon-index") end
    end

    local function step()
        local stop = math.min(#ids, index.cursor + 249)
        for i = index.cursor, stop do
            consider(ids[i])
        end
        index.cursor = stop + 1
        if index.cursor > #ids then
            finish()
        elseif C_Timer and C_Timer.After then
            C_Timer.After(0, step)
        else
            step()
        end
    end
    step()
    return index
end

function QuestData:ScanDungeon(opts)
    opts = opts or {}
    local dungeon = self:CurrentDungeon()
    if not dungeon then return nil end
    self:Init()
    local activeLog = self:GetActiveQuestLog()
    local ctx = self:GetPlayerContext()
    local scanOpts = {}
    for k, v in pairs(opts) do scanOpts[k] = v end
    -- The checklist inside does not turn dungeon routing on.
    scanOpts.includeDungeons = true
    scanOpts.includeGroup = true

    local result = {
        instanceChecklist = true,
        instanceID = dungeon.id,
        zoneName = dungeon.name,
        mapID = nil,
        dbReady = self:IsQuestieDBReady(),
        stops = {},
        outboundStops = {},
        questsRemaining = {},
        questsCompleted = {},
        hiddenQuests = {},
        secretsList = {},
        recipesList = {},
        petsList = {},
        trainersList = {},
        flightPoints = {},
        activeLog = activeLog,
        slotInfo = self:GetQuestLogSlotInfo(activeLog),
        stats = {
            questsDone = 0, questsTotal = 0,
            secretsDone = 0, secretsTotal = 0,
            recipesDone = 0, recipesTotal = 0,
            petsDone = 0, petsTotal = 0,
            trainersDone = 0, trainersTotal = 0,
        },
        emptyNote = nil,
    }

    local inLog, available, done = {}, {}, {}
    local index = dungeon.known and self:EnsureDungeonIndex(dungeon) or nil
    if opts.includeQuests ~= false and index and index.ready then
        for i = 1, #index.quests do
            local qid = index.quests[i]
            local qName = _G.QuestDB.Get(qid, "name") or ("Quest #" .. qid)
            local qLevel = _G.QuestDB.Get(qid, "questLevel") or 0
            if self:IsQuestCompleted(qid) then
                if self:IsQuestTakeableByContext(qid, ctx) then
                    done[#done + 1] = { questID = qid, id = qid, name = qName, level = qLevel, status = "DONE" }
                end
            elseif activeLog[qid] then
                local status = activeLog[qid].isComplete and "TURNIN" or "ACTIVE"
                inLog[#inLog + 1] = { questID = qid, id = qid, name = qName, level = qLevel, status = status }
            elseif self:IsQuestEligibleForPlayer(qid, ctx, scanOpts, activeLog) then
                available[#available + 1] = { questID = qid, id = qid, name = qName, level = qLevel, status = "AVAILABLE" }
            end
        end
    end

    local ignored = ZoneClearerDB and ZoneClearerDB.ignoredStops or {}
    local function addQuest(q, group)
        local stopID = "dungeon_q" .. q.questID
        local skipped = ignored[stopID] == true
        if q.status ~= "DONE" then
            result.stats.questsTotal = result.stats.questsTotal + 1
            if skipped then result.stats.questsDone = result.stats.questsDone + 1 end
        else
            result.stats.questsTotal = result.stats.questsTotal + 1
            result.stats.questsDone = result.stats.questsDone + 1
        end
        if skipped and q.status ~= "DONE" then return end
        local row = {
            id = stopID,
            kind = q.status == "TURNIN" and "TURNIN" or (q.status == "ACTIVE" and "OBJECTIVE" or "PICKUP"),
            questID = q.questID,
            name = q.name,
            sublabel = group,
            questLevel = q.level,
            instanceRow = true,
        }
        if q.status == "DONE" then
            result.questsCompleted[#result.questsCompleted + 1] = q
        else
            result.questsRemaining[#result.questsRemaining + 1] = q
            result.stops[#result.stops + 1] = row
        end
    end
    for i = 1, #inLog do addQuest(inLog[i], "In your log") end
    for i = 1, #available do addQuest(available[i], "Can pick up") end
    for i = 1, #done do addQuest(done[i], "Done") end

    local faction = ctx and ctx.faction
    local level = ctx and ctx.level or 1
    if opts.includeSecrets ~= false and index and index.ready then
        for i = 1, #index.books do
            local e = index.books[i]
            if FactionOK(e.faction, faction) and (not e.minLevel or level >= e.minLevel) then
                    local collected = ZC.SecretsData.IsCollected and ZC.SecretsData:IsCollected(e)
                    result.stats.secretsTotal = result.stats.secretsTotal + 1
                    if collected then result.stats.secretsDone = result.stats.secretsDone + 1 end
                    result.secretsList[#result.secretsList + 1] = { entry = e, collected = collected and true or false }
                    local stopID = "secret_" .. e.id
                    if not collected and not ignored[stopID] then
                        result.stops[#result.stops + 1] = {
                            id = stopID, kind = "BOOK", name = e.name, sublabel = "Book", instanceRow = true,
                        }
                    elseif not collected and ignored[stopID] then
                        result.stats.secretsDone = result.stats.secretsDone + 1
                    end
            end
        end
    end

    if opts.includeRecipes ~= false and index and index.ready and ZC.RecipesData then
        local RD = ZC.RecipesData
        for i = 1, #index.recipes do
            local e = index.recipes[i]
            if FactionOK(e.faction, faction) then
                local profOK = not RD.ProfessionOK or RD:ProfessionOK(e, opts.recipesProfession or (opts.recipesMyProfOnly == false and "all" or "mine"))
                local sourceOK = not RD.SourceOK or RD:SourceOK(e, opts)
                if profOK and sourceOK then
                    local status = RD.GetStatus and RD:GetStatus(e) or "MISSING"
                    local known = status == "KNOWN" or status == "BAG" or status == "BANK"
                    result.stats.recipesTotal = result.stats.recipesTotal + 1
                    if known then result.stats.recipesDone = result.stats.recipesDone + 1 end
                    result.recipesList[#result.recipesList + 1] = { entry = e, status = status, known = known }
                    local stopID = RD.StopID and RD:StopID(e) or ("recipe_" .. e.id)
                    if not known and not ignored[stopID] and not e.worldDrop then
                        result.stops[#result.stops + 1] = {
                            id = stopID, kind = "RECIPE", name = e.name, sublabel = "Recipe", source = e.source, instanceRow = true,
                        }
                    elseif not known and ignored[stopID] then
                        result.stats.recipesDone = result.stats.recipesDone + 1
                    end
                end
            end
        end
    end

    if dungeon.known and result.dbReady and not (index and index.ready) then
        result.emptyNote = "Reading this dungeon's list."
    elseif not dungeon.known or (result.stats.questsTotal == 0 and result.stats.secretsTotal == 0 and result.stats.recipesTotal == 0) then
        result.emptyNote = "No quest, book, or recipe data for this dungeon."
    end
    return result
end

local function WorldOnMap(mapID, continent, wx, wy)
    if not (C_Map and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return nil, nil end
    local ok, _, pos = pcall(C_Map.GetMapPosFromWorldPos, continent, CreateVector2D(wx, wy), mapID)
    if not ok or not pos or not pos.GetXY then return nil, nil end
    local okXY, x, y = pcall(pos.GetXY, pos)
    if not okXY or type(x) ~= "number" or type(y) ~= "number" then return nil, nil end
    if x < 0 or y < 0 or x > 1 or y > 1 then return nil, nil end
    return x * 100, y * 100
end

-- A dungeon or raid stop ends at the outside door. There is no walking map inside.
function QuestData:DungeonEntranceStop(stop, preferMapID)
    if not stop then return stop end
    local instance = stop.instanceMap or self.DUNGEON_UIMAP_INSTANCE[stop.mapID]
    if not instance and stop.questID and (self:IsDungeonQuest(stop.questID) or self:IsRaidQuest(stop.questID)) then
        instance = self.DUNGEON_UIMAP_INSTANCE[stop.mapID]
    end
    local entrance = instance and ZC.Entrances and ZC.Entrances[instance]
    if not entrance then return stop end
    local maps = {}
    if preferMapID then maps[#maps + 1] = preferMapID end
    for i = 1, #(entrance.zones or {}) do
        maps[#maps + 1] = entrance.zones[i]
    end
    for i = 1, #maps do
        local mapID = maps[i]
        local x, y = WorldOnMap(mapID, entrance.map, entrance.x, entrance.y)
        if x and y then
            local placed = {}
            for k, v in pairs(stop) do placed[k] = v end
            placed.mapID = mapID
            placed.x, placed.y = x, y
            placed.routeX, placed.routeY = x, y
            placed.z = entrance.z
            placed.entranceStop = true
            placed.sublabel = "Enter " .. (entrance.name or "the dungeon")
            return placed
        end
    end
    return stop
end

local function EliteRank(npcID)
    if not npcID or not _G.NpcDB or not _G.NpcDB.Get then return false end
    local ok, rank = pcall(_G.NpcDB.Get, npcID, "rank")
    rank = ok and tonumber(rank) or nil
    return rank == 1 or rank == 2 or rank == 3 -- elite, rare elite, boss
end

-- Raid quest: questFlags RAID bit (64), from QuestieDB enum questFlags.RAID = 64.
function QuestData:IsRaidQuest(questID)
    local flags = (_G.QuestDB and _G.QuestDB.Get and _G.QuestDB.Get(questID, "questFlags")) or 0
    return type(flags) == "number" and (math.floor(flags / 64) % 2) == 1
end

-- Open-world group/elite: an objective target or drop source with elite/rare-elite/boss rank.
-- Dungeon and raid quests are classified separately and never reach this check.
function QuestData:IsGroupEliteQuest(questID)
    local obj = _G.QuestDB and _G.QuestDB.Get and _G.QuestDB.Get(questID, "objectives")
    if type(obj) ~= "table" then return false end
    if type(obj[1]) == "table" then
        for i = 1, #obj[1] do
            local e = obj[1][i]
            if EliteRank(type(e) == "table" and e[1] or e) then return true end
        end
    end
    if type(obj[3]) == "table" and _G.ItemDB and _G.ItemDB.Get then
        for i = 1, #obj[3] do
            local e = obj[3][i]
            local itemID = type(e) == "table" and e[1] or e
            local drops = itemID and _G.ItemDB.Get(itemID, "npcDrops")
            if type(drops) == "table" and #drops > 0 then
                local allElite = true
                for j = 1, #drops do
                    local d = drops[j]
                    if not EliteRank(type(d) == "table" and d[1] or d) then allElite = false; break end
                end
                if allElite then return true end
            end
        end
    end
    if type(obj[5]) == "table" then
        for i = 1, #obj[5] do
            local e = obj[5][i]
            if type(e) == "table" and type(e[1]) == "table" then
                for j = 1, #e[1] do if EliteRank(e[1][j]) then return true end end
            end
        end
    end
    return false
end

-- v1.7.0 profession gate. QuestieDB requiredSkill = {skillLineID, minRank}.
QuestData.SKILL_NAMES = {
    [129] = "First Aid", [164] = "Blacksmithing", [165] = "Leatherworking", [171] = "Alchemy",
    [182] = "Herbalism", [185] = "Cooking", [186] = "Mining", [197] = "Tailoring",
    [202] = "Engineering", [333] = "Enchanting", [356] = "Fishing", [393] = "Skinning",
    [633] = "Lockpicking", [40] = "Poisons",
}

-- Returns the player's rank in a skill line, 0 if the skill is not learned, or nil if it cannot be read.
-- v1.7.2: WoW: Forever replaced the global skill line API with C_SkillInfo (Questie does the same in
-- QuestieCompat). C_SkillInfo.GetSkillLineInfo(index) returns a table {name, isHeader, isCollapsed, rank, skillID}.
-- Classic globals are used only when C_SkillInfo is absent.
local function ReadCSkillLines(csi, skillID, want)
    local okN, n = pcall(csi.GetNumSkillLines)
    if not okN or type(n) ~= "number" then return nil, false, false end
    local unreadCollapsed = false
    local sawEntry = false
    for i = 1, n do
        local ok, info = pcall(csi.GetSkillLineInfo, i)
        if ok and type(info) == "table" then
            sawEntry = true
            if info.isHeader then
                if info.isCollapsed then unreadCollapsed = true end
            else
                local id = tonumber(info.skillID)
                if (id and id == skillID) or (not id and want and info.name == want) then
                    return tonumber(info.rank) or 0, true, false
                end
            end
        end
    end
    return nil, sawEntry, unreadCollapsed
end

local function ScanCSkillInfo(skillID, want)
    local csi = _G.C_SkillInfo
    -- First pass: read without touching collapsed headers so an open Skills UI is undisturbed.
    local rank, sawEntry, unreadCollapsed = ReadCSkillLines(csi, skillID, want)
    if rank ~= nil then return rank end
    if not sawEntry then return nil end
    if not unreadCollapsed then return 0 end

    if type(csi.ExpandSkillHeader) ~= "function" then return nil end
    local openedNames = {}
    local okN, n = pcall(csi.GetNumSkillLines)
    if okN and type(n) == "number" then
        for i = n, 1, -1 do
            local ok, info = pcall(csi.GetSkillLineInfo, i)
            if ok and type(info) == "table" and info.isHeader and info.isCollapsed then
                if type(info.name) == "string" then openedNames[info.name] = true end
                pcall(csi.ExpandSkillHeader, i)
            end
        end
    end
    rank, sawEntry, unreadCollapsed = ReadCSkillLines(csi, skillID, want)
    if type(csi.CollapseSkillHeader) == "function" and next(openedNames) then
        local okN2, n2 = pcall(csi.GetNumSkillLines)
        if okN2 and type(n2) == "number" then
            for i = n2, 1, -1 do
                local ok, info = pcall(csi.GetSkillLineInfo, i)
                if ok and type(info) == "table" and info.isHeader and not info.isCollapsed and openedNames[info.name] then
                    pcall(csi.CollapseSkillHeader, i)
                end
            end
        end
    end
    if rank ~= nil then return rank end
    if not sawEntry or unreadCollapsed then return nil end
    return 0
end

local function ReadClassicSkillLines(want)
    local okN, n = pcall(GetNumSkillLines)
    if not okN or type(n) ~= "number" then return nil, false, false end
    local unreadCollapsed = false
    local sawEntry = false
    for i = 1, n do
        local ok, name, isHeader, isExpanded, rank = pcall(GetSkillLineInfo, i)
        if ok then
            sawEntry = true
            if isHeader then
                if not isExpanded then unreadCollapsed = true end
            elseif name == want then
                return tonumber(rank) or 0, true, false
            end
        end
    end
    return nil, sawEntry, unreadCollapsed
end

local function ScanClassicSkills(skillID, want)
    if not want or type(GetNumSkillLines) ~= "function" or type(GetSkillLineInfo) ~= "function" then return nil end
    local rank, sawEntry, unreadCollapsed = ReadClassicSkillLines(want)
    if rank ~= nil then return rank end
    if not sawEntry then return nil end
    if not unreadCollapsed then return 0 end

    if type(ExpandSkillHeader) ~= "function" then return nil end
    pcall(ExpandSkillHeader, 0)
    rank, sawEntry, unreadCollapsed = ReadClassicSkillLines(want)
    if rank ~= nil then return rank end
    if unreadCollapsed then return nil end
    return 0
end

function QuestData:BeginSkillScan()
    self._scanSkillCache = {}
    self._scanRepCache = {}
end

function QuestData:EndSkillScan()
    self._scanSkillCache = nil
    self._scanRepCache = nil
end

function QuestData:GetPlayerSkillRank(skillID)
    if type(skillID) ~= "number" then return nil end
    local cache = self._scanSkillCache
    if cache and cache[skillID] ~= nil then
        local entry = cache[skillID]
        return entry.rank
    end
    local want = self.SKILL_NAMES[skillID]
    local csi = _G.C_SkillInfo
    local rank
    -- Forever can read a skill by ID even when its header is collapsed, so this
    -- avoids expanding the Skills pane during a zone scan.
    if type(csi) == "table" and type(csi.GetSkillLineInfoByID) == "function" then
        local ok, info = pcall(csi.GetSkillLineInfoByID, skillID)
        if ZC.NoteApiRead then ZC:NoteApiRead("skill ranks", ok, ok and "ok" or "read failed") end
        if ok and type(info) == "table" and not info.isHeader and info.rank ~= nil then
            rank = tonumber(info.rank) or 0
        end
    end
    if rank == nil then
        if type(csi) == "table" and type(csi.GetNumSkillLines) == "function" and type(csi.GetSkillLineInfo) == "function" then
            rank = ScanCSkillInfo(skillID, want)
        else
            rank = ScanClassicSkills(skillID, want)
        end
    end
    if cache then cache[skillID] = { rank = rank } end
    return rank
end

-- Peer's synced profession rank. nil means the rank was not received.
function QuestData:GetPeerSkillRank(ctx, skillID)
    if type(ctx) ~= "table" or type(skillID) ~= "number" then return nil end
    local skills = ctx.skills
    if type(skills) ~= "table" then return nil end
    local rank = skills[skillID]
    if rank == nil then rank = skills[tostring(skillID)] end
    if rank == nil then return nil end
    return tonumber(rank)
end

-- v1.7.0 reputation gate. QuestieDB requiredMinRep / requiredMaxRep = {factionID, value}.
-- Returns the player's absolute reputation with a faction, or nil if it cannot be verified.
function QuestData:GetPlayerRepValue(factionID)
    if type(factionID) ~= "number" then return nil end
    local cache = self._scanRepCache
    if cache and cache[factionID] ~= nil then
        local cached = cache[factionID]
        if cached == false then return nil end
        return cached
    end
    local value
    -- Forever removed GetFactionInfoByID. currentStanding is the absolute reputation.
    if C_Reputation and type(C_Reputation.GetFactionDataByID) == "function" then
        local ok, data = pcall(C_Reputation.GetFactionDataByID, factionID)
        if ZC.NoteApiRead then ZC:NoteApiRead("reputation", ok, ok and "ok" or "read failed") end
        if ok and type(data) == "table" and type(data.currentStanding) == "number" then
            value = data.currentStanding
        end
    elseif ZC.NoteApiRead then
        ZC:NoteApiRead("reputation", false, "missing")
    end
    if value == nil and type(GetFactionInfoByID) == "function" then
        local ok, name, _, _, _, _, standing = pcall(GetFactionInfoByID, factionID)
        if ok and name ~= nil and type(standing) == "number" then value = standing end
    end
    if cache then cache[factionID] = value == nil and false or value end
    return value
end

-- v1.7.0 battleground / PvP quest sorts in QuestieDB: 3277 Warsong Gulch, 3358 Arathi Basin, 2597 Alterac Valley.
QuestData.BATTLEGROUND_SORTS = { [3277] = true, [3358] = true, [2597] = true, [16606] = true }  -- WSG, AB, AV, Darkspear Islands

function QuestData:IsBattlegroundQuest(questID)
    local zos = _G.QuestDB and _G.QuestDB.Get and _G.QuestDB.Get(questID, "zoneOrSort")
    return type(zos) == "number" and self.BATTLEGROUND_SORTS[zos] == true
end

-- v1.7.0: true when a quest can only be started from a dropped item (no NPC or object starter).
function QuestData:IsItemDropStarter(questID)
    local startedBy = _G.QuestDB.Get(questID, "startedBy")
    if type(startedBy) ~= "table" then return false end
    local function empty(t) return type(t) ~= "table" or #t == 0 end
    return empty(startedBy[1]) and empty(startedBy[2]) and not empty(startedBy[3])
end

-- v1.7.3: QuestieDB class quest sorts (QuestSort negative IDs). Verified against the Biohazard
-- QuestieDB_Forever.toc: every quest in these sorts carries the matching requiredClasses bit, except
-- the three Forever warrior quests 78132/78133/78134 (Dragonslayer's Helm/Shield/Lance, sort -81).
-- -261 hunter, -262 priest and -263 druid are class sorts too (all their quests have requiredClasses).
QuestData.CLASS_SORT_MASKS = {
    [-81] = 1,      -- warrior
    [-141] = 2,     -- paladin
    [-261] = 4,     -- hunter
    [-162] = 8,     -- rogue
    [-262] = 16,    -- priest
    [-82] = 64,     -- shaman
    [-161] = 128,   -- mage
    [-61] = 256,    -- warlock
    [-263] = 1024,  -- druid
}

-- Returns the quest's class mask: requiredClasses when set, otherwise the class implied by a class
-- zoneOrSort when requiredClasses is missing. Other negative sorts are not class restrictions.
function QuestData:GetRequiredClasses(questID)
    local reqClasses = _G.QuestDB.Get(questID, "requiredClasses")
    if type(reqClasses) == "number" and reqClasses > 0 then return reqClasses end
    local zos = _G.QuestDB.Get(questID, "zoneOrSort")
    if type(zos) == "number" and zos < 0 then return self.CLASS_SORT_MASKS[zos] end
    return reqClasses
end

-- QuestieDB stores quest facts. Hiding unobtainable quests is consumer policy, so
-- ZoneClearer keeps its own entitlement list. Classic Era IDs are included only when
-- they do not collide with a different Forever quest (78270 is Goblin Lockpicks here).
QuestData.ACCOUNT_ENTITLEMENT_QUESTS = {
    [60860] = true, -- Your Reward has Arrived! (Forever)
    [91889] = true, -- Your Reward has Arrived! (Classic Era)
    [60870] = true, -- A Special Gift / A Special Delivery (Forever, Landro)
    [5805] = true,  -- Welcome! Northshire
    [5841] = true,  -- Welcome! Coldridge
    [5842] = true,  -- Welcome! Shadowglen
    [5843] = true,  -- Welcome! Valley of Trials
    [5844] = true,  -- Welcome! Camp Narache
    [5847] = true,  -- Welcome! Deathknell
    [92454] = true, -- Welcome! Thendal Grove
    [96339] = true, -- Legacy Reward: Replica Ironforge Air Rifle
    [96383] = true, -- Legacy Reward: Spectral Bear Cub
}

QuestData.CAPITAL_INNKEEPERS = {
    [5111] = true, -- Firebrew, Ironforge
    [6735] = true, -- Saelienne, Darnassus
    [6740] = true, -- Allison, Stormwind
    [6741] = true, -- Norman, Undercity
    [6746] = true, -- Pala, Thunder Bluff
    [6929] = true, -- Gryshka, Orgrimmar
}

-- Forever baked data still uses -284 for Children's Week. QuestieDB Forever corrections
-- also use -284 (SPECIAL) for library books and the innkeeper Collector's Edition quests.
QuestData.EVENT_SORTS = {
    [-404] = true, [-402] = true, [-378] = true, [-376] = true, [-375] = true,
    [-374] = true, [-370] = true, [-369] = true, [-366] = true, [-365] = true,
    [-364] = true, [-284] = true, [-41] = true, [-22] = true, [-21] = true,
}

local function PlainValue(value)
    if type(issecretvalue) == "function" then
        local ok, secret = pcall(issecretvalue, value)
        if ok and secret then return nil end
    end
    return value
end

function QuestData:IsPlaceholderQuestName(name)
    if type(name) ~= "string" then return false end
    if name:find("^%s*<NYI>") or name:find("^%s*<UNUSED>") or name:find("^%s*DND") then return true end
    if name:find("^%s*UNUSED") or name:find("^%s*BETA%s") or name:find("^%s*FLAG%s") then return true end
    if name:find("%[NOT USED%]") or name:find("DND FLAG") then return true end
    return false
end

function QuestData:IsAccountEntitlementQuest(questID)
    if not questID then return false end
    if self.ACCOUNT_ENTITLEMENT_QUESTS[questID] then return true end
    if not (_G.QuestDB and _G.QuestDB.Get) then return false end
    local name = _G.QuestDB.Get(questID, "name")
    if type(name) ~= "string" then return false end
    if name:find("^Legacy Reward:") then return true end
    if name == "Your Reward has Arrived!" or name == "A Special Gift" or name == "A Special Delivery" then
        return true
    end
    if name == "Welcome!" then return true end
    return self:IsSuspiciousInnkeeperPromo(questID)
end

-- Narrow safety net for uncategorized city-innkeeper promos such as 60860:
-- requiredLevel 1, questLevel >= 50, and every NPC starter is a capital innkeeper.
function QuestData:IsSuspiciousInnkeeperPromo(questID)
    if not (_G.QuestDB and _G.QuestDB.Get) then return false end
    local reqLevel = tonumber(_G.QuestDB.Get(questID, "requiredLevel")) or 0
    local qLevel = tonumber(_G.QuestDB.Get(questID, "questLevel")) or 0
    if reqLevel ~= 1 or qLevel < 50 then return false end
    local startedBy = _G.QuestDB.Get(questID, "startedBy")
    if type(startedBy) ~= "table" then return false end
    local npcs = startedBy[1]
    if type(npcs) ~= "table" or #npcs == 0 then return false end
    if type(startedBy[2]) == "table" and #startedBy[2] > 0 then return false end
    if type(startedBy[3]) == "table" and #startedBy[3] > 0 then return false end
    for i = 1, #npcs do
        if not self.CAPITAL_INNKEEPERS[npcs[i]] then return false end
    end
    return true
end

function QuestData:IsQuestieHiddenQuest(questID)
    local hidden
    if _G.QuestieCorrections and type(_G.QuestieCorrections.hiddenQuests) == "table" then
        hidden = _G.QuestieCorrections.hiddenQuests[questID]
    end
    if hidden == nil and type(_G.Questie) == "table" and type(_G.Questie.hiddenQuests) == "table" then
        hidden = _G.Questie.hiddenQuests[questID]
    end
    -- true hides the quest. "HIDE_ON_MAP" still leaves a doable quest visible to routing.
    return hidden == true
end

function QuestData:IsInactiveEventQuest(questID)
    local zos = _G.QuestDB and _G.QuestDB.Get and _G.QuestDB.Get(questID, "zoneOrSort")
    local eventSort = type(zos) == "number" and self.EVENT_SORTS[zos] == true
    local questieEvent = _G.QuestieEvent
    if type(questieEvent) == "table" and type(questieEvent.IsEventQuest) == "function" then
        local okQ, isEvent = pcall(questieEvent.IsEventQuest, questieEvent, questID)
        if okQ and isEvent then
            if type(questieEvent.IsEventActiveForQuest) == "function" then
                local okA, active = pcall(questieEvent.IsEventActiveForQuest, questieEvent, questID)
                if okA then return not active end
            end
            return true
        end
    end
    return eventSort and not self:IsLibraryQuest(questID)
end

function QuestData:PlayerKnowsSpell(spellID)
    spellID = math.abs(tonumber(spellID) or 0)
    if spellID <= 0 then return nil end
    -- Forever has C_SpellBook.IsSpellKnown. C_Spell.IsSpellKnown is not a Forever API.
    if C_SpellBook and type(C_SpellBook.IsSpellKnown) == "function" then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID)
        if ZC.NoteApiRead then ZC:NoteApiRead("spell book", ok, ok and "ok" or "read failed") end
        if ok then return known and true or false end
    elseif ZC.NoteApiRead then
        ZC:NoteApiRead("spell book", false, "missing")
    end
    if C_Spell and type(C_Spell.IsSpellKnown) == "function" then
        local ok, known = pcall(C_Spell.IsSpellKnown, spellID)
        if ok then return known and true or false end
    end
    if type(IsSpellKnown) == "function" then
        local ok, known = pcall(IsSpellKnown, spellID)
        if ok then return known and true or false end
    end
    return nil
end

function QuestData:IsQuestSuppressed(questID)
    local db = _G.ZoneClearerDB
    local rec = db and db.suppressedQuests and db.suppressedQuests[questID]
    return rec ~= nil
end

function QuestData:SuppressQuest(questID, info)
    questID = tonumber(questID)
    if not questID or not _G.ZoneClearerDB then return false end
    ZoneClearerDB.suppressedQuests = ZoneClearerDB.suppressedQuests or {}
    ZoneClearerDB.suppressedLog = ZoneClearerDB.suppressedLog or {}
    local rec = {
        questID = questID,
        name = info and info.name,
        npcID = info and info.npcID,
        reason = (info and info.reason) or "npc-not-offering",
        level = info and info.level,
        persistent = info and info.persistent and true or false,
    }
    ZoneClearerDB.suppressedQuests[questID] = rec
    ZoneClearerDB.suppressedLog[#ZoneClearerDB.suppressedLog + 1] = rec
    while #ZoneClearerDB.suppressedLog > 50 do
        table.remove(ZoneClearerDB.suppressedLog, 1)
    end
    return true
end

function QuestData:ClearSuppression(questID)
    if _G.ZoneClearerDB and ZoneClearerDB.suppressedQuests then
        ZoneClearerDB.suppressedQuests[questID] = nil
    end
end

function QuestData:ClearTemporarySuppressions()
    local db = _G.ZoneClearerDB
    if not db or type(db.suppressedQuests) ~= "table" then return 0 end
    local cleared = 0
    for qid, rec in pairs(db.suppressedQuests) do
        if not (type(rec) == "table" and rec.persistent) then
            db.suppressedQuests[qid] = nil
            cleared = cleared + 1
        end
    end
    return cleared
end

function QuestData:ClearAllSuppressions()
    if _G.ZoneClearerDB then
        ZoneClearerDB.suppressedQuests = {}
    end
end

function QuestData:NpcIDFromGUID(guid)
    guid = PlainValue(guid)
    if type(guid) ~= "string" or guid == "" then return nil end
    local unitType, npcID = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    if (unitType == "Creature" or unitType == "Vehicle") and npcID then
        return tonumber(npcID)
    end
    return nil
end

function QuestData:QuestStartedByNpc(questID, npcID)
    if not questID or not npcID or not (_G.QuestDB and _G.QuestDB.Get) then return false end
    local startedBy = _G.QuestDB.Get(questID, "startedBy")
    if type(startedBy) ~= "table" or type(startedBy[1]) ~= "table" then return false end
    for i = 1, #startedBy[1] do
        if startedBy[1][i] == npcID then return true end
    end
    return false
end

function QuestData:ReadOfferedQuestIDs(source)
    local offered, sawID = {}, false
    local function note(qid)
        qid = tonumber(PlainValue(qid))
        if qid and qid > 0 then
            offered[qid] = true
            sawID = true
        end
    end
    if source == "gossip" then
        if not (_G.C_GossipInfo and type(_G.C_GossipInfo.GetAvailableQuests) == "function") then
            return nil, false
        end
        local ok, list = pcall(_G.C_GossipInfo.GetAvailableQuests)
        if not ok or type(list) ~= "table" then return nil, false end
        for i = 1, #list do
            local info = list[i]
            if type(info) == "table" then note(info.questID) end
        end
        -- An empty gossip quest list is a real observation: the NPC is offering none.
        return offered, true
    end
    if source == "greeting" then
        if type(_G.GetNumAvailableQuests) ~= "function" then return nil, false end
        local okN, n = pcall(_G.GetNumAvailableQuests)
        n = okN and tonumber(PlainValue(n)) or nil
        if not n then return nil, false end
        for i = 1, n do
            local qid
            if type(_G.GetAvailableQuestInfo) == "function" then
                local okI, a, b, c = pcall(_G.GetAvailableQuestInfo, i)
                if okI then
                    qid = tonumber(PlainValue(c)) or tonumber(PlainValue(a)) or tonumber(PlainValue(b))
                end
            end
            note(qid)
        end
        if n > 0 and not sawID then return nil, false end
        return offered, true
    end
    return nil, false
end

-- Compare the interacted NPC's live offers with QuestieDB pickups. Returns the
-- number of newly suppressed quests. Does nothing when the NPC, frame, or quest
-- IDs cannot be read reliably, or when the quest log is full.
function QuestData:VerifyNpcQuestOffers(source)
    if source ~= "gossip" and source ~= "greeting" then return 0 end
    if not self:IsQuestieDBReady() then return 0 end
    local guid
    if type(_G.UnitGUID) == "function" then
        local ok, g = pcall(_G.UnitGUID, "npc")
        if ok then guid = g end
    end
    local npcID = self:NpcIDFromGUID(guid)
    if not npcID then return 0 end

    local offered, loaded = self:ReadOfferedQuestIDs(source)
    if not loaded or type(offered) ~= "table" then return 0 end

    -- Do not rebuild the quest log while the greeting is open. A full log read
    -- used to open and close headers, which rebuilt the giver buttons.
    local slots = self:GetQuestLogSlotInfo(nil)
    if slots and slots.current and slots.max and slots.current >= slots.max then
        return 0
    end

    local starts = _G.NpcDB and _G.NpcDB.Get and _G.NpcDB.Get(npcID, "questStarts")
    if type(starts) ~= "table" then return 0 end

    local ctx = self:GetPlayerContext()
    local opts = { includeGray = true, includeGroup = true, includeDungeons = true }
    local suppressed = 0
    for i = 1, #starts do
        local qid = starts[i]
        if offered[qid] then
            self:ClearSuppression(qid)
        elseif not self:QuestIsInLog(qid) and not self:IsQuestCompleted(qid) then
            if self:QuestStartedByNpc(qid, npcID) and not self:IsItemDropStarter(qid) then
                local startedBy = _G.QuestDB.Get(qid, "startedBy")
                local objectStarter = type(startedBy) == "table" and type(startedBy[2]) == "table" and #startedBy[2] > 0
                if not objectStarter and self:IsQuestEligibleForPlayer(qid, ctx, opts, nil) then
                    local name = _G.QuestDB.Get(qid, "name")
                    self:SuppressQuest(qid, {
                        name = name,
                        npcID = npcID,
                        reason = "npc-not-offering",
                        level = ctx.level,
                        persistent = self:IsAccountEntitlementQuest(qid),
                    })
                    suppressed = suppressed + 1
                    if ZC and ZC.Log then
                        ZC:Log(string.format("Suppressed unavailable quest %d (%s) from NPC %d", qid, tostring(name), npcID))
                    end
                end
            end
        end
    end
    return suppressed
end

-- Negative preQuest IDs mean the absolute quest must be completed. A prerequisite
-- is also satisfied when one of its exclusive alternatives is already complete.
function QuestData:IsPreQuestSatisfied(preQuestID)
    preQuestID = tonumber(preQuestID)
    if not preQuestID or preQuestID == 0 then return true end
    local qid = math.abs(preQuestID)
    if self:IsQuestCompleted(qid) then return true end
    if preQuestID < 0 then return false end
    if not (_G.QuestDB and _G.QuestDB.Get) then return false end
    local excl = _G.QuestDB.Get(qid, "exclusiveTo")
    if type(excl) == "table" then
        for i = 1, #excl do
            if self:IsQuestCompleted(excl[i]) then return true end
        end
    end
    return false
end

function QuestData:IsQuestEligibleForPlayer(questID, ctx, opts, activeLog)
    -- Account-entitlement and promotional quests cannot be picked up by a normal
    -- character. Keep routing them only when they are already in the quest log.
    if not (activeLog and activeLog[questID]) then
        if self:IsAccountEntitlementQuest(questID) then return false end
        if self:IsQuestieHiddenQuest(questID) then return false end
        if self:IsQuestSuppressed(questID) then return false end
        if self:IsInactiveEventQuest(questID) then return false end
    end
    local specialFlags = _G.QuestDB.Get(questID, "specialFlags") or 0
    if (specialFlags % 2) == 1 then return false end

    -- v1.7.0: battleground / PvP quests follow the Dungeon/Raid/PvP checkbox (unless already in the log).
    if not (activeLog and activeLog[questID]) and not opts.includeDungeons and self:IsBattlegroundQuest(questID) then return false end

    -- v1.7.0: profession requirement. Hide only when the player's skill can be read and is too low.
    if not (activeLog and activeLog[questID]) then
        local reqSkill = _G.QuestDB.Get(questID, "requiredSkill")
        if type(reqSkill) == "table" and type(reqSkill[1]) == "number" then
            -- Use the peer's synced profession rank. If it is unknown, the peer
            -- is not treated as able to take the quest. Never apply the local
            -- player's skill rank to a peer.
            local need = tonumber(reqSkill[2]) or 1
            if need < 1 then need = 1 end
            if ctx and ctx.peer then
                local rank = self:GetPeerSkillRank(ctx, reqSkill[1])
                if rank == nil or rank < need then return false end
            else
                local rank = self:GetPlayerSkillRank(reqSkill[1])
                if rank ~= nil and rank < need then return false end
            end
        end

        -- v1.7.0: reputation gates, only when the player's standing can be verified.
        local minRep = _G.QuestDB.Get(questID, "requiredMinRep")
        if type(minRep) == "table" and type(minRep[2]) == "number" then
            local rep = nil
            if not (ctx and ctx.peer) then rep = self:GetPlayerRepValue(minRep[1]) end
            if rep ~= nil and rep < minRep[2] then return false end
        end
        local maxRep = _G.QuestDB.Get(questID, "requiredMaxRep")
        if type(maxRep) == "table" and type(maxRep[2]) == "number" then
            local rep = nil
            if not (ctx and ctx.peer) then rep = self:GetPlayerRepValue(maxRep[1]) end
            if rep ~= nil and rep > maxRep[2] then return false end
        end
    end

    -- v1.7.1: daily quests (questFlags DAILY bit 4096; none in the current QuestieDB, kept for safety)
    -- and hidden/placeholder quests (questFlags 1024, or names starting with <NYI> / DND).
    do
        local qf = _G.QuestDB.Get(questID, "questFlags") or 0
        if type(qf) == "number" then
            if math.floor(qf / 4096) % 2 == 1 then return false end
            if math.floor(qf / 1024) % 2 == 1 then return false end
        end
        local nm = _G.QuestDB.Get(questID, "name")
        if self:IsPlaceholderQuestName(nm) then return false end
    end

    -- Profession rank alternatives and required spells, when the client can verify them.
    if not (activeLog and activeLog[questID]) then
        local reqRanks = _G.QuestDB.Get(questID, "requiredRanks")
        if type(reqRanks) == "table" and #reqRanks > 0 then
            local anyKnown, anyReadable = false, false
            for i = 1, #reqRanks do
                local pair = reqRanks[i]
                if type(pair) == "table" and type(pair[1]) == "number" then
                    local rank = self:GetPlayerSkillRank(pair[1])
                    if rank ~= nil then
                        anyReadable = true
                        if rank >= (tonumber(pair[2]) or 1) then anyKnown = true end
                    end
                end
            end
            if anyReadable and not anyKnown then return false end
        end
        local reqSpell = tonumber(_G.QuestDB.Get(questID, "requiredSpell"))
        if reqSpell and reqSpell ~= 0 then
            local knows = self:PlayerKnowsSpell(reqSpell)
            if knows ~= nil then
                if reqSpell > 0 and not knows then return false end
                if reqSpell < 0 and knows then return false end
            end
        end
    end

    -- v1.7.1: max-level cutoff (QuestieDB field used by PvP brackets, e.g. Battle of Warsong Gulch 10-19).
    if not (activeLog and activeLog[questID]) then
        local maxLvl = _G.QuestDB.Get(questID, "requiredMaxLevel")
        if type(maxLvl) == "number" and maxLvl > 0 and ctx.level > maxLvl then return false end
    end

    -- Event sorts are handled by IsInactiveEventQuest. If Questie is not loaded,
    -- keep the previous seasonal cutoff for any remaining holiday sorts.
    local zos = _G.QuestDB.Get(questID, "zoneOrSort") or 0
    if not (activeLog and activeLog[questID]) and type(_G.QuestieEvent) ~= "table"
        and type(zos) == "number" and zos < 0 and (zos <= -364 or zos == -22 or zos == -21 or zos == -41 or zos == -284) then
        if not self:IsLibraryQuest(questID) then return false end
    end

    local reqRaces = _G.QuestDB.Get(questID, "requiredRaces")
    if type(reqRaces) == "number" and reqRaces > 0 then
        if not HasBit64(reqRaces, ctx.raceBit) then return false end
    end

    -- v1.7.3: a quest already in the player's own quest log is kept even if its class does not match.
    if not (activeLog and activeLog[questID]) then
        local reqClasses = self:GetRequiredClasses(questID)
        if type(reqClasses) == "number" and reqClasses > 0 then
            if not HasBit64(reqClasses, ctx.classBit) then return false end
        end
    end

    local reqLevel = _G.QuestDB.Get(questID, "requiredLevel") or 0
    if reqLevel > ctx.level then return false end

    local qLevel = _G.QuestDB.Get(questID, "questLevel") or reqLevel
    if not opts.includeGray and qLevel > 0 and (ctx.level - qLevel) >= 8 then
        return false
    end

    -- v1.6.0: dungeon and raid quests follow Dungeons/Raids; open-world group/elite follow Group/Elite.
    if self:IsDungeonQuest(questID) or self:IsRaidQuest(questID) then
        if not opts.includeDungeons then return false end
    elseif not opts.includeGroup then
        if self:IsGroupEliteQuest(questID) then return false end
    end

    local excl = _G.QuestDB.Get(questID, "exclusiveTo")
    if type(excl) == "table" then
        for i = 1, #excl do
            local eid = excl[i]
            if self:IsQuestCompleted(eid) or activeLog[eid] then return false end
        end
    end

    local nextQ = _G.QuestDB.Get(questID, "nextQuestInChain")
    if type(nextQ) == "number" and nextQ > 0 then
        if self:IsQuestCompleted(nextQ) or activeLog[nextQ] then return false end
    end

    -- v1.7.1: availability windows from QuestieDB.
    local untilQ = _G.QuestDB.Get(questID, "availableUntilCompleted")
    if type(untilQ) == "number" and untilQ > 0 and self:IsQuestCompleted(untilQ) then return false end
    local disQ = _G.QuestDB.Get(questID, "disabledByQuest")
    if type(disQ) == "number" and disQ > 0 and activeLog and activeLog[disQ] then return false end
    local startQ = _G.QuestDB.Get(questID, "availableStartingWith")
    if type(startQ) == "number" and startQ > 0 then
        if not (self:IsQuestCompleted(startQ) or (activeLog and activeLog[startQ])) then return false end
    end

    -- v1.7.1: breadcrumb quest whose target quest is already completed or active is locked out.
    local bcFor = _G.QuestDB.Get(questID, "breadcrumbForQuestId")
    if type(bcFor) == "number" and bcFor > 0 then
        if self:IsQuestCompleted(bcFor) or (activeLog and activeLog[bcFor]) then return false end
    end
    -- A breadcrumb already in the log hides the quest it leads to.
    local breadcrumbs = _G.QuestDB.Get(questID, "breadcrumbs")
    if type(breadcrumbs) == "table" and activeLog then
        for i = 1, #breadcrumbs do
            if activeLog[breadcrumbs[i]] then return false end
        end
    end

    local parentQ = _G.QuestDB.Get(questID, "parentQuest")
    if type(parentQ) == "number" and parentQ > 0 then
        if not activeLog[parentQ] then return false end
    end

    local preGroup = _G.QuestDB.Get(questID, "preQuestGroup")
    if type(preGroup) == "table" and #preGroup > 0 then
        for i = 1, #preGroup do
            if not self:IsPreQuestSatisfied(preGroup[i]) then return false end
        end
    end

    local preSingle = _G.QuestDB.Get(questID, "preQuestSingle")
    if type(preSingle) == "table" and #preSingle > 0 then
        local anyDone = false
        for i = 1, #preSingle do
            if self:IsPreQuestSatisfied(preSingle[i]) then
                anyDone = true
                break
            end
        end
        if not anyDone then return false end
    end

    return true
end

-- Why a candidate quest is hidden from the route. nil means it is eligible.
function QuestData:GetQuestHideReason(questID, ctx, opts, activeLog)
    opts = opts or {}
    ctx = ctx or self:GetPlayerContext()
    activeLog = activeLog or {}
    if not (_G.QuestDB and _G.QuestDB.Get) then return "quest data is not ready" end
    if activeLog[questID] then return nil end
    if self:IsQuestCompleted(questID) then return nil end
    if self:IsAccountEntitlementQuest(questID) then return "this is a special reward quest" end
    if self:IsQuestieHiddenQuest(questID) then return "Questie marks this quest hidden" end
    if self:IsQuestSuppressed(questID) then return "the quest giver is not offering it right now" end
    if self:IsInactiveEventQuest(questID) then return "the event for this quest is not active" end
    local specialFlags = _G.QuestDB.Get(questID, "specialFlags") or 0
    if (specialFlags % 2) == 1 then return "this quest is marked unavailable" end
    if not opts.includeDungeons and self:IsBattlegroundQuest(questID) then return "battleground quests are turned off" end

    local reqSkill = _G.QuestDB.Get(questID, "requiredSkill")
    if type(reqSkill) == "table" and type(reqSkill[1]) == "number" then
        local need = tonumber(reqSkill[2]) or 1
        if need < 1 then need = 1 end
        local rank = self:GetPlayerSkillRank(reqSkill[1])
        if rank ~= nil and rank < need then
            local skillName = self.SKILL_NAMES and self.SKILL_NAMES[reqSkill[1]] or "profession"
            return string.format("needs %s %d", skillName, need)
        end
    end
    local minRep = _G.QuestDB.Get(questID, "requiredMinRep")
    if type(minRep) == "table" and type(minRep[2]) == "number" then
        local rep = self:GetPlayerRepValue(minRep[1])
        if rep ~= nil and rep < minRep[2] then return "reputation is too low" end
    end
    local maxRep = _G.QuestDB.Get(questID, "requiredMaxRep")
    if type(maxRep) == "table" and type(maxRep[2]) == "number" then
        local rep = self:GetPlayerRepValue(maxRep[1])
        if rep ~= nil and rep > maxRep[2] then return "reputation is too high" end
    end
    local qf = _G.QuestDB.Get(questID, "questFlags") or 0
    if type(qf) == "number" then
        if math.floor(qf / 4096) % 2 == 1 then return "daily quests are not tracked" end
        if math.floor(qf / 1024) % 2 == 1 then return "this quest is a placeholder" end
    end
    if self:IsPlaceholderQuestName(_G.QuestDB.Get(questID, "name")) then return "this quest is a placeholder" end

    local reqRanks = _G.QuestDB.Get(questID, "requiredRanks")
    if type(reqRanks) == "table" and #reqRanks > 0 then
        local anyKnown, anyReadable = false, false
        for i = 1, #reqRanks do
            local pair = reqRanks[i]
            if type(pair) == "table" and type(pair[1]) == "number" then
                local rank = self:GetPlayerSkillRank(pair[1])
                if rank ~= nil then
                    anyReadable = true
                    if rank >= (tonumber(pair[2]) or 1) then anyKnown = true end
                end
            end
        end
        if anyReadable and not anyKnown then return "needs a higher profession rank" end
    end
    local reqSpell = tonumber(_G.QuestDB.Get(questID, "requiredSpell"))
    if reqSpell and reqSpell ~= 0 then
        local knows = self:PlayerKnowsSpell(reqSpell)
        if knows ~= nil then
            if reqSpell > 0 and not knows then return "needs a required spell" end
            if reqSpell < 0 and knows then return "blocked by a spell you already know" end
        end
    end
    local maxLvl = _G.QuestDB.Get(questID, "requiredMaxLevel")
    if type(maxLvl) == "number" and maxLvl > 0 and ctx.level > maxLvl then return "your level is too high" end
    local reqRaces = _G.QuestDB.Get(questID, "requiredRaces")
    if type(reqRaces) == "number" and reqRaces > 0 and not HasBit64(reqRaces, ctx.raceBit) then
        return "wrong race"
    end
    local reqClasses = self:GetRequiredClasses(questID)
    if type(reqClasses) == "number" and reqClasses > 0 and not HasBit64(reqClasses, ctx.classBit) then
        return "wrong class"
    end
    local reqLevel = _G.QuestDB.Get(questID, "requiredLevel") or 0
    if reqLevel > ctx.level then return "your level is too low" end
    local qLevel = _G.QuestDB.Get(questID, "questLevel") or reqLevel
    if not opts.includeGray and qLevel > 0 and (ctx.level - qLevel) >= 8 then return "this quest is gray" end
    if self:IsDungeonQuest(questID) or self:IsRaidQuest(questID) then
        if not opts.includeDungeons then return "dungeon and raid quests are turned off" end
    elseif not opts.includeGroup and self:IsGroupEliteQuest(questID) then
        return "group and elite quests are turned off"
    end
    local excl = _G.QuestDB.Get(questID, "exclusiveTo")
    if type(excl) == "table" then
        for i = 1, #excl do
            if self:IsQuestCompleted(excl[i]) or activeLog[excl[i]] then return "another exclusive quest is already done or active" end
        end
    end
    local preGroup = _G.QuestDB.Get(questID, "preQuestGroup")
    if type(preGroup) == "table" then
        for i = 1, #preGroup do
            if not self:IsPreQuestSatisfied(preGroup[i]) then return "missing prerequisite" end
        end
    end
    local preSingle = _G.QuestDB.Get(questID, "preQuestSingle")
    if type(preSingle) == "table" and #preSingle > 0 then
        local anyDone = false
        for i = 1, #preSingle do
            if self:IsPreQuestSatisfied(preSingle[i]) then anyDone = true; break end
        end
        if not anyDone then return "missing prerequisite" end
    end
    if not self:IsQuestEligibleForPlayer(questID, ctx, opts, activeLog) then
        return "not available yet"
    end
    return nil
end

function QuestData:TagQuestStop(stop, questID)
    if not stop or not questID then return stop end
    if self:IsGroupEliteQuest(questID) then
        stop.elite = true
        stop.group = true
        if stop.badge == nil or stop.badge == "DROP" then
            stop.tag = "ELITE"
        end
    end
    local suggested = _G.QuestDB and _G.QuestDB.Get and _G.QuestDB.Get(questID, "suggestedGroup")
    if type(suggested) == "number" and suggested > 1 then
        stop.group = true
        stop.tag = stop.tag or "GROUP"
    end
    return stop
end

QuestData.BANK_SPOTS = {
    [1453] = { x = 62.4, y = 78.0, name = "Stormwind Bank" },
    [1455] = { x = 35.6, y = 60.6, name = "Ironforge Bank" },
    [1454] = { x = 49.6, y = 69.2, name = "Orgrimmar Bank" },
    [1458] = { x = 66.0, y = 44.6, name = "Undercity Bank" },
    [1456] = { x = 47.2, y = 58.4, name = "Thunder Bluff Bank" },
    [1457] = { x = 40.0, y = 50.4, name = "Darnassus Bank" },
    [1434] = { x = 26.6, y = 76.6, name = "Booty Bay Bank" },
    [1446] = { x = 52.3, y = 28.9, name = "Gadgetzan Bank" },
    [1413] = { x = 62.6, y = 37.4, name = "Ratchet Bank" },
}

function QuestData:IsOutOfZoneBreadcrumb(questID, targetMapID)
    local fx = self:GetFinisherInMap(questID, targetMapID)
    if fx then return false end
    local objs = self:GetObjectiveStopsInMap(questID, targetMapID, nil, nil, nil)
    if #objs > 0 then return false end
    return true
end

-- v1.6.6: where an incomplete quest's objectives are, on a map other than targetMapID.
-- Looks at objective NPCs, objects, item drops and exploration triggers; never the turn-in NPC.
function QuestData:GetObjectiveDestination(questID, targetMapID)
    local obj = _G.QuestDB.Get(questID, "objectives")
    local function npcMap(id) return self:FindAnyMapAndCoord(_G.NpcDB.Get(id, "spawns"), targetMapID) end
    local function objMap(id) return self:FindAnyMapAndCoord(_G.ObjectDB.Get(id, "spawns"), targetMapID) end
    local function itemMap(id)
        local drops = _G.ItemDB.Get(id, "npcDrops")
        if type(drops) == "table" then
            for i = 1, math.min(#drops, 10) do
                local m, x, y = npcMap(drops[i])
                if m then return m, x, y end
            end
        end
        drops = _G.ItemDB.Get(id, "objectDrops")
        if type(drops) == "table" then
            for i = 1, math.min(#drops, 10) do
                local m, x, y = objMap(drops[i])
                if m then return m, x, y end
            end
        end
        local vendors = _G.ItemDB.Get(id, "vendors")
        if type(vendors) == "table" then
            for i = 1, math.min(#vendors, 10) do
                local m, x, y = npcMap(vendors[i])
                if m then return m, x, y end
            end
        end
        return nil
    end
    local function idOf(e) return type(e) == "table" and e[1] or e end
    if type(obj) == "table" then
        local kinds = { npcMap, objMap, itemMap }
        for k = 1, 3 do
            if type(obj[k]) == "table" then
                for i = 1, #obj[k] do
                    local id = idOf(obj[k][i])
                    if id then
                        local m, x, y = kinds[k](id)
                        if m then return m, self:GetZoneName(m), x, y end
                    end
                end
            end
        end
        if type(obj[5]) == "table" then
            for i = 1, #obj[5] do
                local e = obj[5][i]
                if type(e) == "table" and type(e[1]) == "table" then
                    for j = 1, #e[1] do
                        local m, x, y = npcMap(e[1][j])
                        if m then return m, self:GetZoneName(m), x, y end
                    end
                end
            end
        end
    end
    local triggerEnd = _G.QuestDB.Get(questID, "triggerEnd")
    if type(triggerEnd) == "table" and type(triggerEnd[2]) == "table" then
        local m, x, y = self:FindAnyMapAndCoord(triggerEnd[2], targetMapID)
        if m then return m, self:GetZoneName(m), x, y end
    end
    return self:GetDestinationZone(questID, targetMapID)
end

local function ItemDisplayName(itemID)
    if itemID and _G.ItemDB and _G.ItemDB.Get then
        local name = _G.ItemDB.Get(itemID, "name")
        if type(name) == "string" and name ~= "" then return name end
    end
    return nil
end

local function BagCount(itemID)
    if ZC.RecipesData and ZC.RecipesData.BagCount then
        return ZC.RecipesData:BagCount(itemID)
    end
    return 0
end

local function BankCount(itemID)
    if ZC.RecipesData and ZC.RecipesData.BankCount then
        return ZC.RecipesData:BankCount(itemID)
    end
    return 0
end

-- Forever's item table leaves startQuest empty. Quest starters live on startedBy[3].
function QuestData:QuestStartedByItem(itemID)
    itemID = tonumber(itemID)
    if not itemID or not self:IsQuestieDBReady() then return nil end
    if _G.ItemDB and _G.ItemDB.Get then
        local startQuest = tonumber(_G.ItemDB.Get(itemID, "startQuest"))
        if startQuest and startQuest > 0 then return startQuest end
    end
    if not self._itemStartQuest then
        local map = {}
        local ids = _G.QuestDB.GetAllIds and _G.QuestDB.GetAllIds() or {}
        for i = 1, #ids do
            local qid = ids[i]
            local startedBy = _G.QuestDB.Get(qid, "startedBy")
            if type(startedBy) == "table" and type(startedBy[3]) == "table" then
                for j = 1, #startedBy[3] do
                    local sid = tonumber(startedBy[3][j])
                    if sid and not map[sid] then map[sid] = qid end
                end
            end
        end
        self._itemStartQuest = map
    end
    return self._itemStartQuest[itemID]
end

function QuestData:QuestMattersToZone(questID, targetMapID, candidateSet)
    if candidateSet and candidateSet[questID] then return true end
    if not targetMapID then return false end
    local sx = self:GetStarterInMap(questID, targetMapID)
    if sx then return true end
    local fx = self:GetFinisherInMap(questID, targetMapID)
    if fx then return true end
    local objs = self:GetObjectiveStopsInMap(questID, targetMapID, nil, nil, nil)
    return objs and #objs > 0
end

function QuestData:FindLogItemObjective(qInfo, itemID, itemName)
    if type(qInfo) ~= "table" or type(qInfo.objectives) ~= "table" then return nil end
    local want = itemName and string.lower(itemName) or nil
    for i = 1, #qInfo.objectives do
        local obj = qInfo.objectives[i]
        if obj then
            if itemID and obj.itemID == itemID then return obj end
            if want and type(obj.text) == "string" and string.find(string.lower(obj.text), want, 1, true) then
                return obj
            end
        end
    end
    return nil
end

-- Quest items, carry items, and quest starters sitting in the bank.
-- Objective progress on Forever counts bags, not the bank, so bank counts are
-- added only for what the bags still lack.
function QuestData:CollectQuestBankItems(activeLog, targetMapID, candidateSet, ctx, opts)
    local needed, starters = {}, {}
    local notesByQuest, notesByItem = {}, {}
    activeLog = activeLog or {}
    ctx = ctx or self:GetPlayerContext()
    opts = opts or {}
    if not self:IsQuestieDBReady() then
        return needed, starters, notesByQuest, notesByItem
    end

    local function Note(questID, itemID, line)
        if questID then
            notesByQuest[questID] = notesByQuest[questID] or {}
            notesByQuest[questID][#notesByQuest[questID] + 1] = line
        end
        if itemID then
            notesByItem[itemID] = notesByItem[itemID] or {}
            notesByItem[itemID][#notesByItem[itemID] + 1] = line
        end
    end

    local bankLeft, bagLeft = {}, {}
    local function RemainingBank(itemID)
        if bankLeft[itemID] == nil then bankLeft[itemID] = BankCount(itemID) end
        return bankLeft[itemID]
    end
    local function RemainingBags(itemID)
        if bagLeft[itemID] == nil then bagLeft[itemID] = BagCount(itemID) end
        return bagLeft[itemID]
    end

    local function AddNeeded(questID, qName, itemID, stillNeed, collect)
        itemID = tonumber(itemID)
        if not itemID then return end
        stillNeed = tonumber(stillNeed) or 1
        if stillNeed < 1 then return end
        local bankQty = RemainingBank(itemID)
        if bankQty <= 0 then return end
        if not collect then
            local bags = RemainingBags(itemID)
            if bags >= stillNeed then
                bagLeft[itemID] = bags - stillNeed
                return
            end
            stillNeed = stillNeed - bags
            bagLeft[itemID] = 0
            if stillNeed < 1 then return end
        end
        local name = ItemDisplayName(itemID) or "Quest item"
        local localZone = self:QuestMattersToZone(questID, targetMapID, candidateSet)
        local finishes = bankQty >= stillNeed
        local line
        if collect then
            line = string.format("%s: %d in bank, need %d (%s)", name, bankQty, stillNeed, qName)
        else
            line = string.format("%s: needed for %s", name, qName)
        end
        needed[#needed + 1] = {
            kind = "quest",
            itemID = itemID,
            name = name,
            qty = bankQty,
            needQty = collect and stillNeed or nil,
            questID = questID,
            questName = qName,
            finishes = finishes,
            localZone = localZone,
            line = line,
        }
        Note(questID, itemID, finishes and "This item is in the bank" or line)
        bankLeft[itemID] = math.max(0, bankQty - stillNeed)
    end

    local questIDs = {}
    for qid in pairs(activeLog) do questIDs[#questIDs + 1] = qid end
    table.sort(questIDs, function(a, b) return (tonumber(a) or 0) < (tonumber(b) or 0) end)
    for qi = 1, #questIDs do
        local qid = questIDs[qi]
        local qInfo = activeLog[qid]
        if qInfo and not qInfo.isComplete and not self:IsQuestCompleted(qid) then
            local qName = (_G.QuestDB.Get and _G.QuestDB.Get(qid, "name")) or qInfo.title or ("Quest #" .. tostring(qid))
            local seen = {}
            local obj = _G.QuestDB.Get(qid, "objectives")
            if type(obj) == "table" and type(obj[3]) == "table" then
                for i = 1, #obj[3] do
                    local entry = obj[3][i]
                    local itemID = type(entry) == "table" and entry[1] or entry
                    local label = type(entry) == "table" and entry[2] or nil
                    local itemName = ItemDisplayName(itemID) or label
                    local logObj = self:FindLogItemObjective(qInfo, itemID, itemName)
                    if not (logObj and logObj.finished) then
                        local required = (logObj and tonumber(logObj.numRequired)) or 1
                        local fulfilled = logObj and tonumber(logObj.numFulfilled)
                        local still
                        if fulfilled ~= nil and logObj.numRequired ~= nil then
                            -- Log progress already counts bags. A full count is done even if the flag lags.
                            if fulfilled >= required then
                                still = 0
                            else
                                still = required - fulfilled
                                -- If the log has not caught up and bags already cover the full need, skip.
                                if BagCount(itemID) >= required then still = 0 end
                            end
                        else
                            -- No usable log counts: compare bags with the full required amount.
                            local bags = RemainingBags(itemID)
                            if bags >= required then
                                bagLeft[itemID] = bags - required
                                still = 0
                            else
                                still = required - bags
                                bagLeft[itemID] = 0
                            end
                        end
                        if still > 0 then
                            AddNeeded(qid, qName, itemID, still, true)
                            seen[itemID] = true
                        end
                    end
                end
            end
            if type(obj) == "table" and type(obj[6]) == "table" then
                for i = 1, #obj[6] do
                    local entry = obj[6][i]
                    local itemID = type(entry) == "table" and entry[3] or nil
                    if itemID and not seen[itemID] then
                        AddNeeded(qid, qName, itemID, 1, false)
                        seen[itemID] = true
                    end
                end
            end
            local sourceItem = tonumber(_G.QuestDB.Get(qid, "sourceItemId"))
            if sourceItem and sourceItem > 0 and not seen[sourceItem] then
                AddNeeded(qid, qName, sourceItem, 1, false)
                seen[sourceItem] = true
            end
            local requiredItems = _G.QuestDB.Get(qid, "requiredSourceItems")
            if type(requiredItems) == "table" then
                for i = 1, #requiredItems do
                    local itemID = requiredItems[i]
                    if itemID and not seen[itemID] then
                        AddNeeded(qid, qName, itemID, 1, false)
                        seen[itemID] = true
                    end
                end
            end
        end
    end

    local cache = ZC.RecipesData and ZC.RecipesData.BankCache and ZC.RecipesData:BankCache() or {}
    local seenStarter = {}
    for key, count in pairs(cache) do
        local itemID = tonumber(key)
        if itemID and not seenStarter[itemID] and (tonumber(count) or 0) > 0 then
            seenStarter[itemID] = true
            local startQuest = self:QuestStartedByItem(itemID)
            if startQuest and startQuest > 0 and not activeLog[startQuest] and not self:IsQuestCompleted(startQuest) then
                local qName = _G.QuestDB.Get(startQuest, "name") or ("Quest #" .. tostring(startQuest))
                local reqLevel = tonumber(_G.QuestDB.Get(startQuest, "requiredLevel")) or 0
                local eligible = self:IsQuestEligibleForPlayer(startQuest, ctx, opts, activeLog)
                local hide = (not eligible) and self:GetQuestHideReason(startQuest, ctx, opts, activeLog) or nil
                local lowLevel = hide == "your level is too low"
                if eligible or lowLevel then
                    local name = ItemDisplayName(itemID) or "Quest item"
                    local localZone = self:QuestMattersToZone(startQuest, targetMapID, candidateSet)
                    local line = string.format("%s: starts %s", name, qName)
                    if lowLevel then
                        line = line .. ". Requires level " .. tostring(reqLevel)
                    end
                    starters[#starters + 1] = {
                        kind = "starter",
                        itemID = itemID,
                        name = name,
                        qty = tonumber(count) or 1,
                        questID = startQuest,
                        questName = qName,
                        usableNow = eligible and true or false,
                        lowLevel = lowLevel and true or false,
                        reqLevel = reqLevel,
                        localZone = localZone,
                        line = line,
                    }
                    Note(startQuest, itemID, line)
                end
            end
        end
    end

    return needed, starters, notesByQuest, notesByItem
end

function QuestData:ScanZone(targetMapID, opts, preloadedLog)
    self:Init()
    opts = opts or {}

    local activeLog = type(preloadedLog) == "table" and preloadedLog or self:GetActiveQuestLog()
    local slotInfo = self:GetQuestLogSlotInfo(activeLog)

    local result = {
        mapID = targetMapID,
        zoneName = self:GetZoneName(targetMapID),
        stops = {},
        outboundStops = {},
        questsRemaining = {},
        questsCompleted = {},
        hiddenQuests = {},
        secretsList = {},
        recipesList = {},
        petsList = {},
        trainersList = {},
        slotInfo = slotInfo,
        activeLog = activeLog,
        stats = {
            questsDone = 0,
            questsTotal = 0,
            secretsDone = 0,
            secretsTotal = 0,
            recipesDone = 0,
            recipesTotal = 0,
            petsDone = 0,
            petsTotal = 0,
            trainersDone = 0,
            trainersTotal = 0,
            flightsDone = 0,
            flightsTotal = 0,
        },
        flightPoints = {},
        dbReady = self:IsQuestieDBReady(),
        -- v1.2.0 party sync sets (quest IDs tied to this zone)
        syncActive = {},
        syncCompleted = {},
        syncNeeded = {},
    }

    if not targetMapID then return result end

    self:BeginSkillScan()
    local ctx = self:GetPlayerContext()
    local activeLogForBooks = activeLog or {}
    local curMap, px, py = self:GetPlayerPosOnMap(targetMapID)
    local refX, refY = (curMap == targetMapID and px) or 50, (curMap == targetMapID and py) or 50

    if result.dbReady then
        local candidateIDs = self:GetCandidateQuestIDsForZone(targetMapID)
        local candidateSet = {}
        for i = 1, #candidateIDs do candidateSet[candidateIDs[i]] = true end
        local seenQuest = {}

        -- 1) Process ALL active quests in log (including incoming quests picked up in other zones!)
        for qid, qInfo in pairs(activeLog) do
          qid = tonumber(qid) or qid
          if not self:IsLibraryQuest(qid) then
            seenQuest[qid] = true
            local qName = _G.QuestDB.Get(qid, "name") or qInfo.title
            local qLevel = _G.QuestDB.Get(qid, "questLevel") or 0
            local hasLocalWork = false

            if ZC and ZC.BudgetYield then ZC:BudgetYield() end
            if qInfo.isComplete then
                local fx, fy, fName = self:GetFinisherInMap(qid, targetMapID, refX, refY)
                if fx and fy then
                    hasLocalWork = true
                    result.stops[#result.stops + 1] = {
                        id = "turnin_q" .. qid,
                        kind = "TURNIN",
                        questID = qid,
                        questLevel = qLevel,
                        name = qName,
                        sublabel = "Turn in to " .. (fName or "Quest Giver"),
                        x = fx, y = fy,
                        mapID = targetMapID,
                    }
                elseif candidateSet[qid] then
                    -- Active quest started in / tied to this zone, ready to turn in in another zone!
                    local destMapID, destName, dx, dy, fName = self:GetDestinationZone(qid, targetMapID)
                    result.outboundStops[#result.outboundStops + 1] = {
                        id = "outbound_turnin_q" .. qid,
                        kind = "TURNIN",
                        isOutbound = true,
                        questID = qid,
                        questLevel = qLevel,
                        name = qName,
                        destMapID = destMapID,
                        destZoneName = destName,
                        sublabel = "Turn in to " .. (fName or "Quest Giver") .. " [-> " .. destName .. "]",
                        x = dx or 50, y = dy or 50,
                        mapID = destMapID or targetMapID,
                    }
                end
            else
                local objStops = self:GetObjectiveStopsInMap(qid, targetMapID, qInfo.objectives, refX, refY)
                if #objStops > 0 then
                    hasLocalWork = true
                    for i = 1, #objStops do
                        result.stops[#result.stops + 1] = objStops[i]
                    end
                else
                    -- Delivery quests have no kill or collect step. The unfinished
                    -- work is the hand-in, even when the log does not say complete.
                    -- Kill and collect quests still stay off the turn-in until they are done.
                    if not self:QuestHasWorldObjectives(qid) then
                        local fx, fy, fName = self:GetFinisherInMap(qid, targetMapID, refX, refY)
                        if fx and fy then
                            hasLocalWork = true
                            result.stops[#result.stops + 1] = {
                                id = "turnin_q" .. qid,
                                kind = "TURNIN",
                                questID = qid,
                                questLevel = qLevel,
                                name = qName,
                                sublabel = "Deliver to " .. (fName or "Quest Giver"),
                                x = fx, y = fy,
                                mapID = targetMapID,
                            }
                        end
                    end
                    -- v1.6.6: an unfinished kill or collect quest does not route to its turn-in.
                    -- If the remaining objectives are elsewhere, list it as outbound instead.
                    local isDungeonQ = self:IsDungeonQuest(qid) or self:IsRaidQuest(qid)
                    if hasLocalWork then
                        -- delivery stop already added
                    elseif isDungeonQ and not opts.includeDungeons then
                        -- incomplete dungeon/raid quest with Dungeon/Raid off: leave it out
                    elseif candidateSet[qid] or not isDungeonQ then
                        local destMapID, destName, dx, dy = self:GetObjectiveDestination(qid, targetMapID)
                        if destMapID and destMapID ~= targetMapID then
                            result.outboundStops[#result.outboundStops + 1] = {
                                id = "outbound_obj_q" .. qid,
                                kind = "OBJECTIVE",
                                isOutbound = true,
                                questID = qid,
                                questLevel = qLevel,
                                name = qName,
                                destMapID = destMapID,
                                destZoneName = destName,
                                sublabel = "Continue in [-> " .. destName .. "]",
                                x = dx or 50, y = dy or 50,
                                mapID = destMapID,
                            }
                        end
                    end
                end
            end

            if hasLocalWork then
                result.stats.questsTotal = result.stats.questsTotal + 1
                result.questsRemaining[#result.questsRemaining + 1] = {
                    questID = qid,
                    name = qName,
                    level = qLevel,
                    status = qInfo.isComplete and "TURNIN" or "ACTIVE",
                }
            end
          end
        end

        -- 2) Process all zone candidate quests from QuestieDB
        for i = 1, #candidateIDs do
            local qid = candidateIDs[i]
            if not seenQuest[qid] and not self:IsLibraryQuest(qid) then
                if ZC and ZC.BudgetYield then ZC:BudgetYield() end
                seenQuest[qid] = true
                local qName = _G.QuestDB.Get(qid, "name") or ("Quest #" .. qid)
                local qLevel = _G.QuestDB.Get(qid, "questLevel") or 0

                if self:IsQuestCompleted(qid) then
                    local reqRaces = _G.QuestDB.Get(qid, "requiredRaces")
                    local reqClasses = self:GetRequiredClasses(qid)
                    local raceOk = (type(reqRaces) ~= "number" or reqRaces == 0 or HasBit64(reqRaces, ctx.raceBit))
                    local classOk = (type(reqClasses) ~= "number" or reqClasses == 0 or HasBit64(reqClasses, ctx.classBit))
                    if raceOk and classOk then
                        result.stats.questsDone = result.stats.questsDone + 1
                        result.stats.questsTotal = result.stats.questsTotal + 1
                        result.questsCompleted[#result.questsCompleted + 1] = {
                            questID = qid,
                            name = qName,
                            level = qLevel,
                        }
                    end
                elseif self:IsQuestEligibleForPlayer(qid, ctx, opts, activeLog) then
                    local sx, sy, sName, sType, sDropFrom = self:GetStarterInMap(qid, targetMapID, refX, refY)
                    if sx and sy then
                        local isBreadcrumb = self:IsOutOfZoneBreadcrumb(qid, targetMapID)
                        if isBreadcrumb then
                            local destMapID, destName = self:GetDestinationZone(qid, targetMapID)
                            local obStop = {
                                id = "pickup_q" .. qid,
                                kind = "PICKUP",
                                isOutbound = true,
                                isOutboundBreadcrumb = true,
                                questID = qid,
                                questLevel = qLevel,
                                name = qName,
                                destMapID = destMapID,
                                destZoneName = destName,
                                sublabel = "Breadcrumb from " .. (sName or "NPC") .. " [-> " .. destName .. "]",
                                x = sx, y = sy,
                                mapID = targetMapID,
                            }
                            if sType == "item" or self:IsItemDropStarter(qid) then obStop.badge = "DROP" end
                            result.outboundStops[#result.outboundStops + 1] = obStop
                            -- If No Breadcrumbs is OFF, also allow opportunistic hub pickup in local route
                            if not opts.noBreadcrumbs then
                                result.stops[#result.stops + 1] = obStop
                            end
                        else
                            result.stats.questsTotal = result.stats.questsTotal + 1
                            result.questsRemaining[#result.questsRemaining + 1] = {
                                questID = qid,
                                name = qName,
                                level = qLevel,
                                status = "PICKUP",
                                x = sx, y = sy,
                                starter = sName,
                            }
                            result.stops[#result.stops + 1] = {
                                id = "pickup_q" .. qid,
                                kind = "PICKUP",
                                questID = qid,
                                questLevel = qLevel,
                                name = qName,
                                sublabel = self:FormatPickupSublabel(sType, sName, sDropFrom),
                                x = sx, y = sy,
                                mapID = targetMapID,
                            }
                            if sType == "item" or self:IsItemDropStarter(qid) then
                                result.stops[#result.stops].badge = "DROP"
                            end
                        end
                    end
                else
                    local reason = self:GetQuestHideReason(qid, ctx, opts, activeLog)
                    if reason then
                        result.hiddenQuests[#result.hiddenQuests + 1] = {
                            questID = qid,
                            name = qName,
                            level = qLevel,
                            reason = reason,
                        }
                    end
                end
            end
        end
        -- v1.2.0: build sync sets for Party Sync
        for qid in pairs(activeLog) do
            if candidateSet[qid] and not self:IsLibraryQuest(qid) then
                result.syncActive[qid] = true
                result.syncNeeded[qid] = true
            end
        end
        for i = 1, #result.stops do
            local st = result.stops[i]
            if st.questID and activeLog[st.questID] and not self:IsLibraryQuest(st.questID) then
                result.syncActive[st.questID] = true
                result.syncNeeded[st.questID] = true
            end
        end
        for i = 1, #result.outboundStops do
            local st = result.outboundStops[i]
            if st.questID and activeLog[st.questID] and not self:IsLibraryQuest(st.questID) then
                result.syncActive[st.questID] = true
            end
        end
        for i = 1, #result.questsCompleted do
            result.syncCompleted[result.questsCompleted[i].questID] = true
        end
        for qid in pairs(self.recentTurnIns or {}) do
            result.syncActive[qid] = nil
            result.syncCompleted[qid] = true
            result.syncNeeded[qid] = nil
        end
        for i = 1, #result.questsRemaining do
            result.syncNeeded[result.questsRemaining[i].questID] = true
        end
    end

    -- 3) WoW: Forever Library Books & Zone Secrets (linked to their QuestieDB book quests)
    if ZC.SecretsData.EnsureBagsScanned then
        pcall(ZC.SecretsData.EnsureBagsScanned, ZC.SecretsData)
    else
        pcall(ZC.SecretsData.ScanBags, ZC.SecretsData)
    end
    local secrets = ZC.SecretsData:GetEntriesForZone(targetMapID, ctx.faction)
    local carryingBooks = {}
    for i = 1, #secrets do
        local e = secrets[i]
        local collected = ZC.SecretsData:IsCollected(e)
        local carrying = (not collected) and ZC.SecretsData:IsCarrying(e, activeLogForBooks)
        if e.chain == "CSB" and ZC.SecretsData.IsCSBStopDone and ZC.SecretsData:IsCSBStopDone(e, activeLogForBooks, ctx.faction) then
            collected = true
            carrying = ZC.SecretsData:CSBNeedsOutbound(e, activeLogForBooks, ctx.faction)
        end
        local skipDungeonEntry = (e.inDungeon and not opts.includeDungeons and not collected and not carrying)
        if not skipDungeonEntry then
            if carrying and e.kind == "BOOK" then
                carryingBooks[#carryingBooks + 1] = e
            end
            result.stats.secretsTotal = result.stats.secretsTotal + 1
            if collected then
                result.stats.secretsDone = result.stats.secretsDone + 1
            end
            result.secretsList[#result.secretsList + 1] = {
                entry = e,
                collected = collected,
                carrying = carrying and true or false,
            }
            if opts.includeSecrets and not collected and not carrying then
                local bx, by = e.x, e.y
                if e.kind == "BOOK" and e.questID then
                    local qx, qy = self:GetBookQuestCoords(e.questID, targetMapID, e.x, e.y)
                    if qx and qy then bx, by = qx, qy end
                end
                result.stops[#result.stops + 1] = {
                    id = "secret_" .. e.id,
                    kind = e.kind,
                    secretEntry = e,
                    questID = e.questID,
                    name = e.name,
                    sublabel = e.subzone or (e.kind == "BOOK" and "Library Book" or "Zone Secret"),
                    notes = e.notes,
                    x = bx, y = by,
                    mapID = targetMapID,
                }
            end
        end
    end
    if ZC.SecretsData.GetCarryingBooks then
        carryingBooks = ZC.SecretsData:GetCarryingBooks(activeLogForBooks, ctx.faction)
    end
    local booksInBags = #carryingBooks
    result.booksInBags = booksInBags

    -- Cozy Sleeping Bag: if this zone's object is done and the next click is elsewhere,
    -- add an outbound stop the same way a carried book points at the librarian.
    if opts.includeSecrets and ZC.SecretsData.GetCSBCurrentTarget then
        local target = ZC.SecretsData:GetCSBCurrentTarget(activeLogForBooks, ctx.faction)
        local dest = target and ZC.SecretsData:CSBEntryForStop(target.stop)
        if dest and dest.mapID ~= targetMapID then
            local already = false
            for i = 1, #result.outboundStops do
                if result.outboundStops[i].questID and target.questID and result.outboundStops[i].questID == target.questID then
                    already = true
                end
            end
            local zoneHasCSB = false
            for i = 1, #secrets do
                if secrets[i].chain == "CSB" then zoneHasCSB = true end
            end
            if zoneHasCSB and not already then
                local destZone = self:GetZoneName(dest.mapID)
                local verb = (target.action == "turnin") and "Turn in" or "Continue"
                result.outboundStops[#result.outboundStops + 1] = {
                    id = "csb_outbound_" .. dest.id,
                    kind = "SECRET",
                    isOutbound = true,
                    secretEntry = dest,
                    questID = target.questID,
                    name = dest.name,
                    destMapID = dest.mapID,
                    destZoneName = destZone,
                    sublabel = verb .. " [-> " .. destZone .. "]",
                    x = dest.x, y = dest.y,
                    mapID = dest.mapID,
                }
            end
        elseif dest and dest.mapID == targetMapID and opts.includeSecrets then
            -- Current chain click is in this zone: make sure that object is a local stop
            -- even if an older pickup entry was marked done.
            local present = false
            for i = 1, #result.stops do
                if result.stops[i].secretEntry and result.stops[i].secretEntry.id == dest.id then present = true end
            end
            if not present then
                result.stops[#result.stops + 1] = {
                    id = "secret_" .. dest.id,
                    kind = "SECRET",
                    secretEntry = dest,
                    questID = target.questID,
                    name = dest.name,
                    sublabel = dest.subzone or "Zone Secret",
                    notes = dest.notes,
                    x = dest.x, y = dest.y,
                    mapID = targetMapID,
                }
            end
        end
    end

    -- Books already picked up but not handed in -> route locally in the Librarian's city,
    -- or remind via Outbound elsewhere.
    if booksInBags > 0 and opts.includeSecrets then
        local libMap, libX, libY, libName
        if ctx.faction == "Horde" then
            libMap, libX, libY, libName = 1458, 74.0, 32.4, "Owen Thadd"
        else
            libMap, libX, libY, libName = 1453, 49.0, 86.4, "Garion Wendell"
        end
        local libZone = self:GetZoneName(libMap)
        if targetMapID == libMap then
            local firstBook = carryingBooks[1]
            local label = (booksInBags == 1)
                and ("Turn in Book: " .. (firstBook.name or "Library Book"))
                or string.format("Turn in Library Books (%d in bags)", booksInBags)
            result.stops[#result.stops + 1] = {
                id = "bookturnin_librarian",
                kind = "BOOK",
                secretEntry = firstBook,
                questID = firstBook.questID,
                name = label,
                sublabel = "Hand in to " .. libName,
                x = libX, y = libY,
                mapID = libMap,
            }
        else
            for i = 1, #carryingBooks do
                local e = carryingBooks[i]
                result.outboundStops[#result.outboundStops + 1] = {
                    id = "bookturnin_" .. e.id,
                    kind = "BOOK",
                    isOutbound = true,
                    secretEntry = e,
                    questID = e.questID,
                    name = "Book in bags: " .. (e.name or "Library Book"),
                    destMapID = libMap,
                    destZoneName = libZone,
                    sublabel = "Hand in to " .. libName .. " [-> " .. libZone .. "]",
                    x = libX, y = libY,
                    mapID = libMap,
                }
            end
        end
    end

    -- 3b) Zone-unique profession recipes (vendor / drop / quest reward)
    if ZC.RecipesData and ZC.RecipesData.GetEntriesForZone then
        local RD = ZC.RecipesData
        local recipeOpts = {
            includeDungeons = opts.includeDungeons,
            recipesVendor = opts.recipesVendor,
            recipesDrops = opts.recipesDrops,
            recipesQuests = opts.recipesQuests,
            recipesMyProfOnly = opts.recipesMyProfOnly,
            recipesProfession = opts.recipesProfession,
        }
        local recipes = RD:GetEntriesForZone(targetMapID, ctx.faction, recipeOpts)
        local function QuestAlreadyRouted(questID)
            if not questID then return false end
            if activeLog and (activeLog[questID] or activeLog[tostring(questID)]) then return true end
            for i = 1, #result.stops do
                local st = result.stops[i]
                if st.questID == questID and st.kind ~= "RECIPE" then return true end
            end
            for i = 1, #result.outboundStops do
                if result.outboundStops[i].questID == questID then return true end
            end
            return false
        end
        for i = 1, #recipes do
            local e = recipes[i]
            local status = RD.GetStatus and RD:GetStatus(e) or (RD:IsKnown(e) and "KNOWN" or "MISSING")
            local known = status == "KNOWN" or status == "BAG" or status == "BANK"
            local skipped = ZoneClearerDB and ZoneClearerDB.ignoredStops and ZoneClearerDB.ignoredStops[RD:StopID(e)]
            local sourceOk = RD:SourceOK(e, recipeOpts)
            local recipeFilter = recipeOpts.recipesProfession
            if recipeFilter == nil then recipeFilter = recipeOpts.recipesMyProfOnly ~= false end
            local profOk = RD:ProfessionOK(e, recipeFilter)
            local profMatch = RD:PlayerHasProfession(e.profession)
            result.recipesList[#result.recipesList + 1] = {
                entry = e,
                known = known,
                status = status,
                skipped = skipped and true or false,
                professionMatch = profMatch,
                sourceOk = sourceOk,
                professionOk = profOk,
            }
            if sourceOk and profOk then
                result.stats.recipesTotal = result.stats.recipesTotal + 1
                if known or skipped then
                    result.stats.recipesDone = result.stats.recipesDone + 1
                end
            end
            if opts.includeRecipes ~= false and sourceOk and profOk and not known and not skipped and not e.worldDrop then
                if not QuestAlreadyRouted(e.questID) then
                    result.stops[#result.stops + 1] = RD:BuildStop(e, targetMapID)
                end
            end
        end
    end

    -- 3c) Zone-unique companions / pets
    if ZC.PetsData and ZC.PetsData.GetEntriesForZone then
        local PD = ZC.PetsData
        local petOpts = {
            petsVendor = opts.petsVendor,
            petsDrops = opts.petsDrops,
            petsQuests = opts.petsQuests,
            includeDungeons = opts.includeDungeons,
        }
        if PD.BeginOwnershipScan then PD:BeginOwnershipScan() end
        local pets = PD:GetEntriesForZone(targetMapID, ctx.faction, petOpts)
        for i = 1, #pets do
            local e = pets[i]
            local status = PD.GetStatus and PD:GetStatus(e) or (PD:IsOwned(e) and "KNOWN" or "MISSING")
            local owned = status == "KNOWN" or status == "BAG" or status == "BANK"
            local skipped = ZoneClearerDB and ZoneClearerDB.ignoredStops and ZoneClearerDB.ignoredStops[PD:StopID(e)]
            local sourceOk = PD:SourceOK(e, petOpts)
            result.petsList[#result.petsList + 1] = {
                entry = e,
                owned = owned,
                status = status,
                skipped = skipped and true or false,
                sourceOk = sourceOk,
            }
            if sourceOk then
                result.stats.petsTotal = result.stats.petsTotal + 1
                if owned or skipped then
                    result.stats.petsDone = result.stats.petsDone + 1
                end
            end
            if opts.includePets ~= false and sourceOk and not owned and not skipped then
                result.stops[#result.stops + 1] = PD:BuildStop(e, targetMapID)
            end
        end
    end

    -- 3d) Profession trainers and specializations. Checklist always lists them;
    -- routing stays off unless the player enables Profession Trainers.
    if ZC.TrainersData and ZC.TrainersData.GetEntriesForZone then
        local TD = ZC.TrainersData
        local trainerOpts = {
            includeDungeons = opts.includeDungeons,
            trainersMyProfOnly = opts.trainersMyProfOnly,
            trainersProfession = opts.trainersProfession,
        }
        local trainers = TD:GetEntriesForZone(targetMapID, ctx.faction, trainerOpts)
        for i = 1, #trainers do
            local e = trainers[i]
            local status = TD:Status(e)
            local skipped = ZoneClearerDB and ZoneClearerDB.ignoredStops and ZoneClearerDB.ignoredStops[TD:StopID(e)]
            local trainerFilter = trainerOpts.trainersProfession
            if trainerFilter == nil then trainerFilter = trainerOpts.trainersMyProfOnly ~= false end
            local profOk = TD:ProfessionOK(e, trainerFilter)
            local complete = TD:IsComplete(e)
            result.trainersList[#result.trainersList + 1] = {
                entry = e,
                status = status,
                skipped = skipped and true or false,
                professionOk = profOk,
                complete = complete,
            }
            if profOk then
                result.stats.trainersTotal = result.stats.trainersTotal + 1
                if complete or skipped then
                    result.stats.trainersDone = result.stats.trainersDone + 1
                end
            end
            local trainNow = TD.CanTrainNow and TD:CanTrainNow(e)
            if (opts.includeTrainers == true or trainNow) and profOk and not complete and not skipped then
                result.stops[#result.stops + 1] = TD:BuildStop(e, targetMapID)
            end
        end
    end

    -- Bank run: quest items, quest starters, recipes, or pets sitting in the bank.
    do
        local RD = ZC.RecipesData
        local recipePets = (RD and RD.CollectBankItems) and RD:CollectBankItems(result.recipesList, result.petsList) or {}
        local candidateSet = {}
        if result.dbReady then
            local candidateIDs = self:GetCandidateQuestIDsForZone(targetMapID)
            for i = 1, #candidateIDs do candidateSet[candidateIDs[i]] = true end
        end
        local needed, starters, notesByQuest, notesByItem = self:CollectQuestBankItems(activeLog, targetMapID, candidateSet, ctx, opts)
        result.bankQuestNotes = notesByQuest
        result.bankItemNotes = notesByItem

        local localNeeded, localStarters = {}, {}
        local finishOne = false
        for i = 1, #needed do
            if needed[i].localZone then
                localNeeded[#localNeeded + 1] = needed[i]
                if needed[i].finishes or not needed[i].needQty then finishOne = true end
            end
        end
        for i = 1, #starters do
            if starters[i].usableNow and starters[i].localZone then
                localStarters[#localStarters + 1] = starters[i]
            end
        end

        local createStop = (#recipePets >= 2) or (#localNeeded >= 2) or (#localStarters >= 1) or finishOne
        local bankItems = {}
        local function Push(list)
            for i = 1, #list do bankItems[#bankItems + 1] = list[i] end
        end
        if createStop then
            Push(needed)
            for i = 1, #starters do
                bankItems[#bankItems + 1] = starters[i]
            end
            Push(recipePets)
        end

        local unique = {}
        local uniqueCount = 0
        for i = 1, #bankItems do
            local id = bankItems[i].itemID or bankItems[i].name
            if id and not unique[id] then
                unique[id] = true
                uniqueCount = uniqueCount + 1
            end
        end
        result.bankWaiting = uniqueCount
        result.bankItems = bankItems

        local spot = self.BANK_SPOTS[targetMapID]
        if createStop and spot then
            result.stops[#result.stops + 1] = {
                id = "bank_run",
                kind = "BANK",
                name = spot.name,
                sublabel = string.format("%d useful items are in the bank", uniqueCount),
                x = spot.x, y = spot.y,
                mapID = targetMapID,
                bankCount = uniqueCount,
                bankItems = bankItems,
                bankFromLastVisit = not (RD and RD.bankOpen),
            }
        end

        local function ApplyBankNote(stop)
            if not stop then return end
            local line
            if stop.questID and notesByQuest[stop.questID] then
                line = notesByQuest[stop.questID][1]
            elseif stop.itemID and notesByItem[stop.itemID] then
                line = notesByItem[stop.itemID][1]
            end
            if line then stop.bankNote = line end
        end
        for i = 1, #result.stops do ApplyBankNote(result.stops[i]) end
        for i = 1, #result.outboundStops do ApplyBankNote(result.outboundStops[i]) end
    end

    for i = 1, #result.stops do
        local st = result.stops[i]
        if st.questID then self:TagQuestStop(st, st.questID) end
    end
    for i = 1, #result.outboundStops do
        local st = result.outboundStops[i]
        if st.questID then self:TagQuestStop(st, st.questID) end
    end

    -- 4) Flight Masters in the selected zone (Grab Flight Point stops + checklist)
    result.flightPoints = {}
    result.stats.flightsDone = 0
    result.stats.flightsTotal = 0
    if self:IsQuestieDBReady() then
        local fps = self:GetFlightMastersForZone(targetMapID, ctx.faction)
        for i = 1, #fps do
            local fp = fps[i]
            local known = ZC.Flights and ZC.Flights:IsKnown(fp) or false
            fp.known = known
            result.flightPoints[#result.flightPoints + 1] = fp
            result.stats.flightsTotal = result.stats.flightsTotal + 1
            if known then result.stats.flightsDone = result.stats.flightsDone + 1 end
            if opts.includeFlights ~= false and not known then
                result.stops[#result.stops + 1] = {
                    id = "flight_" .. fp.key,
                    kind = "FLIGHT",
                    flightPoint = fp,
                    name = "Grab Flight Point: " .. (fp.hubName or fp.npcName or "Flight Master"),
                    sublabel = (fp.npcName or "Flight Master") .. (fp.subName and (" <" .. fp.subName .. ">") or ""),
                    x = fp.x, y = fp.y,
                    mapID = targetMapID,
                }
            end
        end
    end

    table.sort(result.questsRemaining, function(a, b)
        if a.status ~= b.status then
            local ord = { TURNIN = 1, ACTIVE = 2, PICKUP = 3 }
            return (ord[a.status] or 9) < (ord[b.status] or 9)
        end
        if a.level ~= b.level then return a.level < b.level end
        return (a.name or "") < (b.name or "")
    end)

    table.sort(result.questsCompleted, function(a, b)
        return (a.name or "") < (b.name or "")
    end)

    -- Keep quest stats and the checklist, but drop quest pickups/objectives/turn-ins
    -- from routing, the arrow, trails, and Next Stops when Quests is toggled off.
    if opts.includeQuests == false then
        self:StripQuestRouteStops(result)
    end

    local function placeDoors(list)
        for i = 1, #(list or {}) do
            local stop = list[i]
            if stop and stop.questID and (self:IsDungeonQuest(stop.questID) or self:IsRaidQuest(stop.questID)) then
                list[i] = self:DungeonEntranceStop(stop, targetMapID)
            elseif stop and self.DUNGEON_UIMAP_INSTANCE[stop.mapID] then
                list[i] = self:DungeonEntranceStop(stop, targetMapID)
            end
        end
    end
    placeDoors(result.stops)
    placeDoors(result.outboundStops)

    self:EndSkillScan()
    return result
end

local QUEST_ROUTE_KINDS = { PICKUP = true, OBJECTIVE = true, TURNIN = true }

function QuestData:StripQuestRouteStops(result)
    if not result then return end
    local function keepCollectibles(list)
        local out = {}
        for i = 1, #(list or {}) do
            local st = list[i]
            if not QUEST_ROUTE_KINDS[st.kind] then
                out[#out + 1] = st
            end
        end
        return out
    end
    result.stops = keepCollectibles(result.stops)
    result.outboundStops = keepCollectibles(result.outboundStops)
end

--------------------------------------------------------------------------------
-- v1.1.0 Flight Masters (from QuestieDB NpcDB)
--------------------------------------------------------------------------------
QuestData.flightMasterCache = nil

function QuestData:GetFlightMasterFlag()
    local lib = _G.LibQuestieDB
    if lib and lib.Enum and type(lib.Enum.npcFlags) == "table" and type(lib.Enum.npcFlags.FLIGHT_MASTER) == "number" then
        return lib.Enum.npcFlags.FLIGHT_MASTER
    end
    return 8 -- WoW: Forever value in QuestieDB enum/expansions.lua (Forever.npcFlags.FLIGHT_MASTER = 8)
end

local function FriendlyForFaction(friendly, faction)
    if not faction then return true end
    if friendly == "AH" then return true end
    if faction == "Alliance" then return friendly == "A" end
    if faction == "Horde" then return friendly == "H" end
    return true
end

-- Build list of all flight masters: { npcID, npcName, subName, friendly, spawns = { [mapID] = {x, y} } }
function QuestData:BuildFlightMasterCache()
    if self.flightMasterCache then return self.flightMasterCache end
    self:Init()
    local cache = {}
    if not self:IsQuestieDBReady() or type(_G.NpcDB.GetAllIds) ~= "function" then return cache end
    local flag = self:GetFlightMasterFlag()
    local excluded = (ZC.SecretsData and ZC.SecretsData.EXCLUDED_FLIGHT_NPCS) or {}
    local ids = _G.NpcDB.GetAllIds()
    if type(ids) ~= "table" then return cache end
    local seenNpc = {}
    for i = 1, #ids do
        local npcID = ids[i]
        if not excluded[npcID] then
            local flags = _G.NpcDB.Get(npcID, "npcFlags")
            if type(flags) == "number" and flags > 0 and (math.floor(flags / flag) % 2) == 1 then
                local name = _G.NpcDB.Get(npcID, "name") or ""
                local sub = _G.NpcDB.Get(npcID, "subName")
                local spawns = _G.NpcDB.Get(npcID, "spawns")
                if type(name) == "string" and string.sub(name, 1, 5) ~= "[DND]" and not string.find(sub or "", "NYI", 1, true) and type(spawns) == "table" then
                    local byMap = {}
                    for areaID, coords in pairs(spawns) do
                        local mapID = self.areaToMap[areaID]
                        if mapID and type(coords) == "table" and type(coords[1]) == "table" then
                            local c = coords[1]
                            if type(c[1]) == "number" and type(c[2]) == "number" and not byMap[mapID] then
                                byMap[mapID] = { c[1], c[2] }
                            end
                        end
                    end
                    if next(byMap) then
                        seenNpc[npcID] = true
                        cache[#cache + 1] = {
                            npcID = npcID,
                            npcName = name,
                            subName = sub,
                            friendly = _G.NpcDB.Get(npcID, "friendlyToFaction"),
                            byMap = byMap,
                        }
                    end
                end
            end
        end
    end
    self.flightMasterCache = cache
    return cache
end

QuestData.townHubCache = {}

local function AddHubPoint(points, x, y, kind)
    if type(x) ~= "number" or type(y) ~= "number" then return end
    points[#points + 1] = { x = x, y = y, kind = kind or "town" }
end

-- Town hubs for one zone: flight masters, innkeepers, and clusters of quest
-- pickups and turn-ins. Cached per map and faction. Built during a zone scan,
-- never per frame.
function QuestData:BuildTownHubs(mapID, scan, faction)
    if not mapID then return {} end
    local cacheKey = tostring(mapID) .. ":" .. tostring(faction or "")
    local cached = self.townHubCache[cacheKey]
    local points = {}
    if cached and cached.static then
        for i = 1, #cached.static do points[#points + 1] = cached.static[i] end
    else
        local static = {}
        local flights = self.GetFlightMastersForZone and self:GetFlightMastersForZone(mapID, faction) or {}
        for i = 1, #flights do
            AddHubPoint(static, flights[i].x, flights[i].y, "flight")
        end
        if self:IsQuestieDBReady() and type(_G.NpcDB.GetAllIds) == "function" then
            local ids = _G.NpcDB.GetAllIds()
            if type(ids) == "table" then
                for i = 1, #ids do
                    local npcID = ids[i]
                    local sub = _G.NpcDB.Get(npcID, "subName")
                    local name = _G.NpcDB.Get(npcID, "name")
                    local label = tostring(sub or "") .. " " .. tostring(name or "")
                    if string.find(label, "Innkeeper", 1, true) then
                        local x, y = self:GetEntityCoordInMap("npc", npcID, mapID, 50, 50)
                        AddHubPoint(static, x, y, "inn")
                    end
                end
            end
        end
        self.townHubCache[cacheKey] = { static = static }
        for i = 1, #static do points[#points + 1] = static[i] end
    end
    if scan and type(scan.stops) == "table" then
        for i = 1, #scan.stops do
            local stop = scan.stops[i]
            if stop.kind == "PICKUP" or stop.kind == "TURNIN" then
                AddHubPoint(points, stop.x, stop.y, "quest")
            end
        end
    end
    local hubs = {}
    local used = {}
    local radius2 = 36 -- about 6 map units
    for i = 1, #points do
        if not used[i] then
            local members = { points[i] }
            used[i] = true
            for j = i + 1, #points do
                if not used[j] then
                    local dx, dy = points[i].x - points[j].x, points[i].y - points[j].y
                    if (dx * dx + dy * dy) <= radius2 then
                        used[j] = true
                        members[#members + 1] = points[j]
                    end
                end
            end
            local anchor = members[1].kind == "flight" or members[1].kind == "inn" or #members >= 2
            if not anchor then
                for m = 1, #members do
                    if members[m].kind == "flight" or members[m].kind == "inn" then anchor = true; break end
                end
            end
            if anchor then
                local sx, sy = 0, 0
                for m = 1, #members do
                    sx = sx + members[m].x
                    sy = sy + members[m].y
                end
                hubs[#hubs + 1] = { x = sx / #members, y = sy / #members, name = members[1].kind }
            end
        end
    end
    return hubs
end

-- Faction-eligible flight points in a zone. Returns array of
-- { key, npcID, npcName, subName, hubName, mapID, x, y, faction }
function QuestData:GetFlightMastersForZone(targetMapID, faction)
    local out = {}
    if not targetMapID then return out end
    self.flightZoneCache = self.flightZoneCache or {}
    local cacheKey = tostring(targetMapID) .. ":" .. tostring(faction or "")
    local cached = self.flightZoneCache[cacheKey]
    if cached then
        local copy = {}
        for i = 1, #cached do
            local src = cached[i]
            local row = {}
            for k, v in pairs(src) do row[k] = v end
            copy[i] = row
        end
        return copy
    end
    local cache = self:BuildFlightMasterCache()
    local SD = ZC.SecretsData
    local usedCatalog = {}
    for i = 1, #cache do
        local fm = cache[i]
        local pos = fm.byMap[targetMapID]
        if pos and FriendlyForFaction(fm.friendly, faction) then
            local node = SD and SD.FLIGHT_BY_NPC and SD.FLIGHT_BY_NPC[fm.npcID] or nil
            if not node and SD and SD.NearestFlightNode then
                node = SD:NearestFlightNode(targetMapID, pos[1], pos[2], faction, 3.0)
            end
            if node then usedCatalog[node.key] = true end
            local hub = node and node.name or nil
            if not hub and fm.subName then
                hub = string.gsub(fm.subName, "%s*Master$", "")
                hub = string.gsub(hub, "%s*Mistress$", "")
            end
            out[#out + 1] = {
                key = node and node.key or ("npc:" .. tostring(fm.npcID)),
                npcID = fm.npcID,
                npcName = fm.npcName,
                subName = fm.subName,
                hubName = hub or fm.npcName,
                node = node,
                mapID = targetMapID,
                x = pos[1], y = pos[2],
            }
        end
    end
    -- Catalog nodes in this zone whose QuestieDB NPC is missing/unflagged (e.g. Bluebell, Mount Hyjal)
    if SD and SD.FLIGHT_NODES then
        for i = 1, #SD.FLIGHT_NODES do
            local n = SD.FLIGHT_NODES[i]
            if n.mapID == targetMapID and not usedCatalog[n.key] and (n.faction == "ALL" or not faction or n.faction == faction) then
                local nearExisting = false
                for j = 1, #out do
                    local dx, dy = out[j].x - n.x, out[j].y - n.y
                    if (dx * dx + dy * dy) < 9 then nearExisting = true break end
                end
                if not nearExisting then
                    out[#out + 1] = {
                        key = n.key,
                        npcID = n.npcID,
                        npcName = "Flight Master",
                        hubName = n.name,
                        node = n,
                        mapID = targetMapID,
                        x = n.x, y = n.y,
                    }
                end
            end
        end
    end
    table.sort(out, function(a, b) return (a.hubName or "") < (b.hubName or "") end)
    self.flightZoneCache[cacheKey] = out
    local copy = {}
    for i = 1, #out do
        local src = out[i]
        local row = {}
        for k, v in pairs(src) do row[k] = v end
        copy[i] = row
    end
    return copy
end

-- All faction-eligible flight points across zones (for proximity marking).
function QuestData:GetAllFlightMasters(faction)
    if self.allFlightCache and self.allFlightCacheFaction == faction then return self.allFlightCache end
    local out = {}
    local maps = {}
    for i = 1, #self.FOREVER_ZONES do maps[self.FOREVER_ZONES[i].mapID] = true end
    for mapID in pairs(maps) do
        local list = self:GetFlightMastersForZone(mapID, faction)
        for j = 1, #list do out[#out + 1] = list[j] end
    end
    self.allFlightCache = out
    self.allFlightCacheFaction = faction
    return out
end

--------------------------------------------------------------------------------
-- v1.2.0 Party Sync: merge synced party members' missing zone quests
--------------------------------------------------------------------------------
-- peers: array of { name = shortName, active = {[qid]=true}, completed = {[qid]=true} }
-- Mutates scan.stops in place. Returns catchUpCount.
function QuestData:ApplyPartySync(scan, peers, opts)
    if not scan or not scan.dbReady or type(peers) ~= "table" or #peers == 0 then
        if scan then scan.partyStatus = nil end
        return 0
    end
    opts = opts or {}
    if opts.includeQuests == false then
        scan.partyCatchUp = 0
        return 0
    end
    local targetMapID = scan.mapID
    local ctx = self:GetPlayerContext()
    local curMap, px, py = self:GetPlayerPosOnMap(targetMapID)
    local refX, refY = (curMap == targetMapID and px) or 50, (curMap == targetMapID and py) or 50
    local activeLog = type(scan.activeLog) == "table" and scan.activeLog or self:GetActiveQuestLog()
    local candidates = self:GetCandidateQuestIDsForZone(targetMapID)

    local myCompleted = scan.syncCompleted or {}
    local myNeeded = scan.syncNeeded or {}

    local stopsByQuest = {}
    for i = 1, #scan.stops do
        local st = scan.stops[i]
        if st.questID then
            stopsByQuest[st.questID] = stopsByQuest[st.questID] or {}
            table.insert(stopsByQuest[st.questID], st)
        end
    end

    local catchUp = 0
    local countedCatchUp = {}
    local partyNeedsQuest = {}

    local function TagStop(st, tag)
        if not st.partyTag then
            st.partyTag = tag
        elseif not string.find(st.partyTag, tag, 1, true) then
            st.partyTag = st.partyTag .. "," .. tag
        end
    end

    for p = 1, #peers do
        local peer = peers[p]
        local pActive = peer.active or {}
        local pCompleted = peer.completed or {}
        local peerCtx = self:GetPeerContext(peer, ctx)
        for i = 1, #candidates do
            local qid = candidates[i]
            if not self:IsLibraryQuest(qid) then
                local peerNeeds = (not pCompleted[qid]) and (pActive[qid] or self:IsQuestEligibleForPlayer(qid, peerCtx, opts, {}))
                -- A quest the peer already has active is needed even if eligibility checks differ.
                if pActive[qid] and not pCompleted[qid] then peerNeeds = true end
                if peerNeeds then
                    partyNeedsQuest[qid] = true
                    local mine = myNeeded[qid] or activeLog[qid] ~= nil
                    if not mine then
                        -- Catch-up: party member needs it, I don't (completed or not needed)
                        local added = 0
                        if stopsByQuest[qid] then
                            for _, st in ipairs(stopsByQuest[qid]) do TagStop(st, peer.display or peer.name) end
                            added = 1
                        elseif pActive[qid] then
                            -- Peer has it active: route to its objectives / turn-in in this zone.
                            -- Catch-up used to ignore the peer's objective counts, so a finished
                            -- collect such as 1/1 still pointed at the collection spot.
                            local fx, fy, fName = self:GetFinisherInMap(qid, targetMapID, refX, refY)
                            local peerReady = false
                            if peer.hasProgress then
                                local pobjs = peer.progress and (peer.progress[qid] or peer.progress[tostring(qid)])
                                if type(pobjs) == "table" and #pobjs > 0 then
                                    peerReady = true
                                    for oi = 1, #pobjs do
                                        local po = pobjs[oi]
                                        local fulfilled = tonumber(po and po.numFulfilled)
                                        local required = tonumber(po and po.numRequired)
                                        if not fulfilled or not required or required <= 0 or fulfilled < required then
                                            peerReady = false
                                            break
                                        end
                                    end
                                end
                            end
                            local objStops = {}
                            if not peerReady then
                                objStops = self:GetObjectiveStopsInMap(qid, targetMapID, nil, refX, refY)
                            end
                            local qName = _G.QuestDB.Get(qid, "name") or ("Quest #" .. qid)
                            if #objStops > 0 then
                                for k = 1, #objStops do
                                    local st = objStops[k]
                                    st.id = "party_" .. st.id
                                    st.partyCatchUp = true
                                    TagStop(st, peer.display or peer.name)
                                    scan.stops[#scan.stops + 1] = st
                                    stopsByQuest[qid] = stopsByQuest[qid] or {}
                                    table.insert(stopsByQuest[qid], st)
                                end
                                added = 1
                            elseif fx and fy then
                                local st = {
                                    id = "party_turnin_q" .. qid, kind = "TURNIN", questID = qid,
                                    questLevel = _G.QuestDB.Get(qid, "questLevel") or 0,
                                    name = qName, sublabel = "Turn in to " .. (fName or "Quest Giver"),
                                    x = fx, y = fy, mapID = targetMapID, partyCatchUp = true,
                                }
                                TagStop(st, peer.display or peer.name)
                                scan.stops[#scan.stops + 1] = st
                                stopsByQuest[qid] = { st }
                                added = 1
                            end
                        else
                            -- Peer hasn't picked it up: route to its pickup in this zone
                            local sx, sy, sName, sType, sDropFrom = self:GetStarterInMap(qid, targetMapID, refX, refY)
                            if sx and sy and not (opts.noBreadcrumbs and self:IsOutOfZoneBreadcrumb(qid, targetMapID)) then
                                local st = {
                                    id = "party_pickup_q" .. qid, kind = "PICKUP", questID = qid,
                                    questLevel = _G.QuestDB.Get(qid, "questLevel") or 0,
                                    name = _G.QuestDB.Get(qid, "name") or ("Quest #" .. qid),
                                    sublabel = self:FormatPickupSublabel(sType, sName, sDropFrom),
                                    x = sx, y = sy, mapID = targetMapID, partyCatchUp = true,
                                }
                                TagStop(st, peer.display or peer.name)
                                scan.stops[#scan.stops + 1] = st
                                stopsByQuest[qid] = { st }
                                added = 1
                            end
                        end
                        if added == 1 and not countedCatchUp[qid] then
                            countedCatchUp[qid] = true
                            catchUp = catchUp + 1
                        end
                    end
                end
            end
        end
    end

    -- Tag stops only I need with [You]
    for qid, list in pairs(stopsByQuest) do
        if myNeeded[qid] and not partyNeedsQuest[qid] then
            -- Only tag [You] if every peer has completed it or can't use it; if a peer simply
            -- didn't report, still fine: they don't need it.
            for _, st in ipairs(list) do
                if not st.partyTag then st.partyTag = "You" end
            end
        end
    end

    scan.partyCatchUp = catchUp
    return catchUp
end

---------------------------------------------------------------------------
-- v1.6.0: attach objective spawn clusters so the arrow can detect "in area".
---------------------------------------------------------------------------
function QuestData:CollectSpawnsInMap(spawns, targetMapID, out)
    if type(spawns) ~= "table" then return out end
    local areas = self.mapToAreas[targetMapID]
    for areaID, coords in pairs(spawns) do
        if (self.areaToMap[areaID] == targetMapID) or (areas and areas[areaID]) then
            if type(coords) == "table" then
                for i = 1, #coords do
                    local c = coords[i]
                    if type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and #out < 400 then
                        out[#out + 1] = { c[1], c[2] }
                    end
                end
            end
        end
    end
    return out
end

function QuestData:ObjectiveAreaPoints(stop)
    if not stop or stop.kind ~= "OBJECTIVE" or not stop.questID or stop.secretEntry then return nil end
    local id = tostring(stop.id or "")
    local pts = {}
    local mapID = stop.mapID
    local npcID = tonumber(id:match("_c(%d+)$"))
    local objID = tonumber(id:match("_o(%d+)$"))
    local itemID = tonumber(id:match("_i(%d+)$"))
    local killIdx = tonumber(id:match("_k(%d+)$"))
    if npcID and _G.NpcDB then
        self:CollectSpawnsInMap(_G.NpcDB.Get(npcID, "spawns"), mapID, pts)
    elseif objID and _G.ObjectDB then
        self:CollectSpawnsInMap(_G.ObjectDB.Get(objID, "spawns"), mapID, pts)
    elseif itemID and _G.ItemDB then
        for _, key in ipairs({ "npcDrops", "objectDrops" }) do
            local drops = _G.ItemDB.Get(itemID, key)
            local db = (key == "npcDrops") and _G.NpcDB or _G.ObjectDB
            if type(drops) == "table" and db then
                for i = 1, math.min(#drops, 15) do
                    local d = drops[i]
                    local did = type(d) == "table" and d[1] or d
                    if did then self:CollectSpawnsInMap(db.Get(did, "spawns"), mapID, pts) end
                end
            end
        end
    elseif killIdx and _G.QuestDB and _G.NpcDB then
        local obj = _G.QuestDB.Get(stop.questID, "objectives")
        local entry = type(obj) == "table" and type(obj[5]) == "table" and obj[5][killIdx]
        if type(entry) == "table" and type(entry[1]) == "table" then
            for i = 1, math.min(#entry[1], 15) do
                self:CollectSpawnsInMap(_G.NpcDB.Get(entry[1][i], "spawns"), mapID, pts)
            end
        end
    end
    if #pts > 1 then return pts end
    return nil
end
