local addonName, ZC = ...

local SpawnInfo = {}
ZC.SpawnInfo = SpawnInfo

local MAX_LISTED = 5
local WORLD_DROP_LIMIT = 60
local tipCache = {}
local dataReady = false

local function Ready()
    return _G.QuestDB and _G.NpcDB and _G.ItemDB and _G.QuestDB.Get and _G.NpcDB.Get and _G.ItemDB.Get
end

function SpawnInfo:EnsureData()
    if dataReady then return true end
    local pack = ZC.SpawnRespawn
    if type(pack) ~= "table" or type(pack.times) ~= "table" then
        return false
    end
    dataReady = true
    return true
end

function SpawnInfo:RespawnWindow(npcID)
    self:EnsureData()
    local pack = ZC.SpawnRespawn
    if not pack or type(pack.times) ~= "table" then return nil, nil end
    local row = pack.times[npcID]
    if type(row) ~= "table" then return nil, nil end
    return tonumber(row[1]), tonumber(row[2])
end

local function RoundNice(n)
    if n < 10 then return math.max(1, math.floor(n + 0.5)) end
    if n < 60 then return math.floor((n + 2.5) / 5) * 5 end
    return math.floor(n + 0.5)
end

function SpawnInfo:FormatDuration(seconds)
    seconds = tonumber(seconds) or 0
    if seconds <= 0 then return nil end
    if seconds < 90 then
        local s = RoundNice(seconds)
        if s == 1 then return "about 1 second" end
        return "about " .. s .. " seconds"
    end
    if seconds < 90 * 60 then
        local m = RoundNice(seconds / 60)
        if m == 1 then return "about 1 minute" end
        return "about " .. m .. " minutes"
    end
    if seconds < 36 * 3600 then
        local h = seconds / 3600
        local shown = (h < 10) and (math.floor(h * 2 + 0.5) / 2) or math.floor(h + 0.5)
        if shown == 1 then return "about 1 hour" end
        if shown == math.floor(shown) then
            return "about " .. tostring(math.floor(shown)) .. " hours"
        end
        return "about " .. tostring(shown) .. " hours"
    end
    local d = RoundNice(seconds / 86400)
    if d == 1 then return "about 1 day" end
    return "about " .. d .. " days"
end

function SpawnInfo:FormatRespawn(minSec, maxSec)
    minSec, maxSec = tonumber(minSec), tonumber(maxSec)
    if not minSec or not maxSec or minSec <= 0 or maxSec <= 0 then return nil end
    if maxSec < minSec then minSec, maxSec = maxSec, minSec end
    local a = self:FormatDuration(minSec)
    local b = self:FormatDuration(maxSec)
    if not a or not b then return nil end
    if a == b then
        return "Classic estimate: " .. a
    end
    local function strip(s) return (s:gsub("^about ", "")) end
    return "Classic estimate: about " .. strip(a) .. " to " .. strip(b)
end

local function RankTag(rank)
    rank = tonumber(rank) or 0
    if rank == 2 then return "Rare" end
    if rank == 4 then return "Rare Elite" end
    return nil
end

local function IsRare(rank)
    rank = tonumber(rank) or 0
    return rank == 2 or rank == 4
end

local function LevelText(minL, maxL)
    minL, maxL = tonumber(minL), tonumber(maxL)
    if not minL and not maxL then return nil end
    if not minL then minL = maxL end
    if not maxL then maxL = minL end
    if minL == maxL then return "level " .. tostring(minL) end
    return "level " .. tostring(minL) .. "-" .. tostring(maxL)
end

local function SpawnCount(spawns, areaSet)
    if type(spawns) ~= "table" then return 0, 0 end
    local total, inZone = 0, 0
    for areaID, list in pairs(spawns) do
        if type(list) == "table" then
            local n = #list
            total = total + n
            if areaSet and areaSet[areaID] then
                inZone = inZone + n
            end
        end
    end
    return total, inZone
end

local function AreaSetForMap(mapID)
    local QD = ZC.QuestData
    if not QD or not mapID or not QD.mapToAreas then return nil end
    return QD.mapToAreas[mapID]
end

local function ItemIsNoise(itemID)
    local vendors = _G.ItemDB.Get(itemID, "vendors")
    if type(vendors) == "table" and #vendors > 0 then
        return true
    end
    local drops = _G.ItemDB.Get(itemID, "npcDrops")
    local class = tonumber(_G.ItemDB.Get(itemID, "class"))
    if type(drops) == "table" and #drops >= WORLD_DROP_LIMIT and class ~= 12 then
        return true
    end
    return false
end

local function CollectDroppers(itemID, mapID)
    local drops = _G.ItemDB.Get(itemID, "npcDrops")
    if type(drops) ~= "table" or #drops == 0 then return {} end
    local areaSet = AreaSetForMap(mapID)
    local list = {}
    for i = 1, #drops do
        local npcID = drops[i]
        if type(npcID) == "table" then npcID = npcID[1] end
        npcID = tonumber(npcID)
        if npcID then
            local name = _G.NpcDB.Get(npcID, "name")
            if type(name) == "string" and name ~= "" then
                local spawns = _G.NpcDB.Get(npcID, "spawns")
                local total, inZone = SpawnCount(spawns, areaSet)
                local rank = tonumber(_G.NpcDB.Get(npcID, "rank")) or 0
                list[#list + 1] = {
                    id = npcID,
                    name = name,
                    rank = rank,
                    minLevel = _G.NpcDB.Get(npcID, "minLevel"),
                    maxLevel = _G.NpcDB.Get(npcID, "maxLevel"),
                    spawns = (inZone > 0) and inZone or total,
                    inZone = inZone > 0,
                    rare = IsRare(rank),
                }
            end
        end
    end
    table.sort(list, function(a, b)
        if a.inZone ~= b.inZone then return a.inZone end
        if a.rare ~= b.rare then return a.rare end
        if a.spawns ~= b.spawns then return a.spawns > b.spawns end
        return a.name < b.name
    end)
    return list
end

local function MobLine(mob)
    local bits = { mob.name }
    local level = LevelText(mob.minLevel, mob.maxLevel)
    if level then bits[#bits + 1] = level end
    local tag = RankTag(mob.rank)
    if tag then bits[#bits + 1] = tag end
    if mob.spawns == 1 then
        bits[#bits + 1] = "1 spawn"
    elseif mob.spawns and mob.spawns > 1 then
        bits[#bits + 1] = tostring(mob.spawns) .. " spawns"
    end
    local tmin, tmax = SpawnInfo:RespawnWindow(mob.id)
    local respawn = SpawnInfo:FormatRespawn(tmin, tmax)
    if respawn then bits[#bits + 1] = respawn end
    return table.concat(bits, ", ")
end

local function AppendDroppers(lines, itemID, mapID)
    if ItemIsNoise(itemID) then return false end
    local droppers = CollectDroppers(itemID, mapID)
    if #droppers == 0 then return false end
    local itemName = _G.ItemDB.Get(itemID, "name") or "Quest item"
    lines[#lines + 1] = itemName .. " drops from:"
    local shown = math.min(MAX_LISTED, #droppers)
    for i = 1, shown do
        lines[#lines + 1] = MobLine(droppers[i])
    end
    if #droppers > shown then
        lines[#lines + 1] = "+" .. tostring(#droppers - shown) .. " more"
    end
    local onlyRare = true
    for i = 1, #droppers do
        if not droppers[i].rare then onlyRare = false break end
    end
    if onlyRare then
        lines[#lines + 1] = "Only a rare drops this. You may have to wait."
    end
    return true
end

local function RareKillMob(npcID, mapID)
    npcID = tonumber(npcID)
    if not npcID then return nil end
    local rank = tonumber(_G.NpcDB.Get(npcID, "rank")) or 0
    if not IsRare(rank) then return nil end
    local name = _G.NpcDB.Get(npcID, "name")
    if type(name) ~= "string" or name == "" then return nil end
    local areaSet = AreaSetForMap(mapID)
    local total, inZone = SpawnCount(_G.NpcDB.Get(npcID, "spawns"), areaSet)
    return {
        id = npcID,
        name = name,
        rank = rank,
        minLevel = _G.NpcDB.Get(npcID, "minLevel"),
        maxLevel = _G.NpcDB.Get(npcID, "maxLevel"),
        spawns = (inZone > 0) and inZone or total,
        inZone = inZone > 0,
        rare = true,
    }
end

local function ObjectiveDone(label, logObjectives)
    if type(logObjectives) ~= "table" or not label then return false end
    local want = string.lower(tostring(label))
    for i = 1, #logObjectives do
        local lo = logObjectives[i]
        if lo and lo.finished and type(lo.text) == "string" then
            if string.find(string.lower(lo.text), want, 1, true) then
                return true
            end
        end
    end
    return false
end

function SpawnInfo:LinesForQuest(questID, mapID, logObjectives, onlyItemID, onlyNpcID)
    questID = tonumber(questID)
    if not questID or not Ready() then return nil end
    if not self:EnsureData() and not Ready() then return nil end

    local cacheKey = table.concat({
        tostring(questID),
        tostring(mapID or 0),
        tostring(onlyItemID or 0),
        tostring(onlyNpcID or 0),
        logObjectives and "log" or "nolog",
    }, ":")
    if tipCache[cacheKey] and not logObjectives then
        return tipCache[cacheKey]
    end

    local obj = _G.QuestDB.Get(questID, "objectives")
    if type(obj) ~= "table" then return nil end
    local lines = {}

    if type(obj[3]) == "table" then
        for i = 1, #obj[3] do
            local entry = obj[3][i]
            local itemID = type(entry) == "table" and entry[1] or entry
            local label = type(entry) == "table" and entry[2] or _G.ItemDB.Get(itemID, "name")
            if (not onlyItemID or tonumber(onlyItemID) == tonumber(itemID))
                and not ObjectiveDone(label, logObjectives) then
                AppendDroppers(lines, itemID, mapID)
            end
        end
    end

    if type(obj[1]) == "table" then
        for i = 1, #obj[1] do
            local entry = obj[1][i]
            local npcID = type(entry) == "table" and entry[1] or entry
            local label = type(entry) == "table" and entry[2] or _G.NpcDB.Get(npcID, "name")
            if (not onlyNpcID or tonumber(onlyNpcID) == tonumber(npcID))
                and not ObjectiveDone(label, logObjectives) then
                local mob = RareKillMob(npcID, mapID)
                if mob then
                    lines[#lines + 1] = MobLine(mob)
                end
            end
        end
    end

    if #lines == 0 then return nil end
    if not logObjectives then
        tipCache[cacheKey] = lines
    end
    return lines
end

function SpawnInfo:LinesForStop(stop, logObjectives)
    if type(stop) ~= "table" then return nil end
    if stop.kind == "TURNIN" or stop.kind == "PICKUP" or stop.kind == "CORPSE" then
        return nil
    end
    if stop.kind ~= "OBJECTIVE" or not stop.questID then return nil end
    return self:LinesForQuest(stop.questID, stop.mapID, logObjectives, stop.itemID, stop.npcID)
end

function SpawnInfo:ClearCache()
    tipCache = {}
end

function SpawnInfo:AddToTooltip(lines)
    if not GameTooltip or type(lines) ~= "table" then return end
    for i = 1, #lines do
        GameTooltip:AddLine(lines[i], 0.86, 0.90, 0.78, true)
    end
end
