local addonName, ZC = ...

local ZoneRep = {}
ZC.ZoneRep = ZoneRep

ZoneRep.MAX_ROWS = 8
ZoneRep.THROTTLE = 0.4

-- Classic faction IDs that belong to one side. The other side cannot gain with them.
ZoneRep.FACTION_SIDE = {
    [72] = "Alliance",  -- Stormwind
    [47] = "Alliance",  -- Ironforge
    [69] = "Alliance",  -- Darnassus
    [54] = "Alliance",  -- Gnomeregan Exiles
    [76] = "Horde",     -- Orgrimmar
    [81] = "Horde",     -- Thunder Bluff
    [68] = "Horde",     -- Undercity
    [530] = "Horde",    -- Darkspear Trolls
}

-- Extra zone factions that quest rewards may not list.
ZoneRep.ZONE_FACTIONS = {
    [1448] = { 576 },       -- Felwood: Timbermaw Hold
    [1452] = { 576 },       -- Winterspring: Timbermaw Hold
    [1451] = { 609 },       -- Silithus: Cenarion Circle
    [1422] = { 529 },       -- Western Plaguelands: Argent Dawn
    [1423] = { 529 },       -- Eastern Plaguelands: Argent Dawn
    [1427] = { 59 },        -- Searing Gorge: Thorium Brotherhood
    [1428] = { 59 },        -- Burning Steppes: Thorium Brotherhood
    [1434] = { 21, 87 },    -- Stranglethorn: Booty Bay, Bloodsail Buccaneers
    [1416] = { 349 },       -- Alterac Mountains: Ravenholdt
}

ZoneRep.STANDING = {
    [1] = { name = "Hated", r = 0.80, g = 0.13, b = 0.13, min = -42000, max = -6000 },
    [2] = { name = "Hostile", r = 1.00, g = 0.20, b = 0.10, min = -6000, max = -3000 },
    [3] = { name = "Unfriendly", r = 0.93, g = 0.45, b = 0.13, min = -3000, max = 0 },
    [4] = { name = "Neutral", r = 1.00, g = 1.00, b = 0.00, min = 0, max = 3000 },
    [5] = { name = "Friendly", r = 0.00, g = 0.80, b = 0.00, min = 3000, max = 9000 },
    [6] = { name = "Honored", r = 0.00, g = 0.70, b = 0.00, min = 9000, max = 21000 },
    [7] = { name = "Revered", r = 0.00, g = 0.60, b = 0.20, min = 21000, max = 42000 },
    [8] = { name = "Exalted", r = 0.00, g = 0.50, b = 0.40, min = 42000, max = 42000 },
}

ZoneRep.NAMES = {
    [21] = "Booty Bay",
    [47] = "Ironforge",
    [54] = "Gnomeregan Exiles",
    [59] = "Thorium Brotherhood",
    [68] = "Undercity",
    [69] = "Darnassus",
    [72] = "Stormwind",
    [76] = "Orgrimmar",
    [81] = "Thunder Bluff",
    [87] = "Bloodsail Buccaneers",
    [349] = "Ravenholdt",
    [529] = "Argent Dawn",
    [530] = "Darkspear Trolls",
    [576] = "Timbermaw Hold",
    [609] = "Cenarion Circle",
}

local pending = false
local lastUpdate = 0

local function Now()
    if type(GetTime) == "function" then
        local ok, t = pcall(GetTime)
        if ok and type(t) == "number" then return t end
    end
    return 0
end

function ZoneRep:IsEnabled()
    return ZoneClearerDB and ZoneClearerDB.showZoneRep == true
end

function ZoneRep:PlayerSide()
    if type(UnitFactionGroup) == "function" then
        local ok, side = pcall(UnitFactionGroup, "player")
        if ok and (side == "Alliance" or side == "Horde") then return side end
    end
    return nil
end

function ZoneRep:CanGain(factionID, side)
    factionID = tonumber(factionID)
    if not factionID then return false end
    local owner = self.FACTION_SIDE[factionID]
    if not owner then return true end
    side = side or self:PlayerSide()
    if not side then return true end
    return owner == side
end

local function AddReward(bucket, factionID, value)
    factionID = tonumber(factionID)
    value = tonumber(value)
    if not factionID or not value or value <= 0 then return end
    bucket[factionID] = (bucket[factionID] or 0) + value
end

function ZoneRep:CollectFromQuests(questIDs, side)
    local found = {}
    if type(questIDs) ~= "table" or not _G.QuestDB or not _G.QuestDB.Get then
        return found
    end
    for i = 1, #questIDs do
        local qid = questIDs[i]
        local rewards = _G.QuestDB.Get(qid, "reputationReward")
        if type(rewards) == "table" then
            for j = 1, #rewards do
                local row = rewards[j]
                local factionID = type(row) == "table" and row[1] or nil
                local value = type(row) == "table" and row[2] or nil
                if self:CanGain(factionID, side) then
                    AddReward(found, factionID, value)
                end
            end
        end
    end
    return found
end

function ZoneRep:CollectZoneFactions(mapID, questIDs, side)
    local found = self:CollectFromQuests(questIDs, side)
    local extra = self.ZONE_FACTIONS[tonumber(mapID) or 0]
    if type(extra) == "table" then
        for i = 1, #extra do
            local factionID = extra[i]
            if self:CanGain(factionID, side) and found[factionID] == nil then
                found[factionID] = 0
            end
        end
    end
    return found
end

function ZoneRep:AvailableRep(mapID, questIDs, side)
    local totals = {}
    local QD = ZC.QuestData
    if type(questIDs) ~= "table" or not _G.QuestDB or not _G.QuestDB.Get then
        return totals
    end
    for i = 1, #questIDs do
        local qid = questIDs[i]
        local done = QD and QD.IsQuestCompleted and QD:IsQuestCompleted(qid)
        if not done then
            local rewards = _G.QuestDB.Get(qid, "reputationReward")
            if type(rewards) == "table" then
                for j = 1, #rewards do
                    local row = rewards[j]
                    local factionID = type(row) == "table" and row[1] or nil
                    local value = type(row) == "table" and row[2] or nil
                    if self:CanGain(factionID, side) then
                        AddReward(totals, factionID, value)
                    end
                end
            end
        end
    end
    return totals
end

local function StandingFromValue(value)
    value = tonumber(value) or 0
    if value >= 42000 then return 8 end
    if value >= 21000 then return 7 end
    if value >= 9000 then return 6 end
    if value >= 3000 then return 5 end
    if value >= 0 then return 4 end
    if value >= -3000 then return 3 end
    if value >= -6000 then return 2 end
    return 1
end

function ZoneRep:ReadFaction(factionID)
    factionID = tonumber(factionID)
    local info = {
        id = factionID,
        name = self.NAMES[factionID] or ("Faction " .. tostring(factionID)),
        standingID = nil,
        standing = "Not yet met",
        value = nil,
        barMin = 0,
        barMax = 1,
        barValue = 0,
        met = false,
        r = 0.7, g = 0.7, b = 0.7,
    }
    if not factionID then return info end

    local name, standingID, barMin, barMax, barValue, current
    if C_Reputation and type(C_Reputation.GetFactionDataByID) == "function" then
        local ok, data = pcall(C_Reputation.GetFactionDataByID, factionID)
        if ok and type(data) == "table" then
            name = data.name or name
            standingID = data.reaction or data.standingID
            current = data.currentStanding
            barMin = data.currentReactionThreshold or data.bottomValue
            barMax = data.nextReactionThreshold or data.topValue
            barValue = current
        end
    end
    if name == nil and type(GetFactionInfoByID) == "function" then
        local ok, n, _, sid, bmin, bmax, bval = pcall(GetFactionInfoByID, factionID)
        if ok and n then
            name, standingID, barMin, barMax, barValue = n, sid, bmin, bmax, bval
            current = bval
        end
    end
    if name == nil and type(GetNumFactions) == "function" and type(GetFactionInfo) == "function" then
        local okN, count = pcall(GetNumFactions)
        count = okN and tonumber(count) or 0
        for i = 1, count do
            local ok, n, _, sid, bmin, bmax, bval, _, _, _, _, _, _, _, fid = pcall(GetFactionInfo, i)
            if ok and tonumber(fid) == factionID then
                name, standingID, barMin, barMax, barValue = n, sid, bmin, bmax, bval
                current = bval
                break
            end
        end
    end

    if type(name) == "string" and name ~= "" then
        info.name = name
        info.met = true
    end
    if type(current) == "number" then
        info.value = current
        info.met = true
    end
    standingID = tonumber(standingID) or (info.value and StandingFromValue(info.value)) or nil
    local st = standingID and self.STANDING[standingID]
    if info.met and st then
        info.standingID = standingID
        info.standing = st.name
        info.r, info.g, info.b = st.r, st.g, st.b
        info.barMin = tonumber(barMin) or st.min
        info.barMax = tonumber(barMax) or st.max
        info.barValue = tonumber(barValue) or info.value or st.min
        if info.barMax <= info.barMin then
            info.barMax = info.barMin + 1
            info.barValue = info.barMax
        end
    elseif not info.met then
        info.standing = "Not yet met"
    end
    return info
end

function ZoneRep:BuildRows(mapID)
    mapID = tonumber(mapID) or (ZoneClearerDB and ZoneClearerDB.targetMapID)
    local rows = {}
    if not mapID then return rows, 0 end
    local QD = ZC.QuestData
    local questIDs = {}
    if QD and QD.GetCandidateQuestIDsForZone then
        local ok, ids = pcall(QD.GetCandidateQuestIDsForZone, QD, mapID)
        if ok and type(ids) == "table" then questIDs = ids end
    end
    local side = self:PlayerSide()
    local factions = self:CollectZoneFactions(mapID, questIDs, side)
    local available = self:AvailableRep(mapID, questIDs, side)
    local ids = {}
    for factionID in pairs(factions) do ids[#ids + 1] = factionID end
    table.sort(ids, function(a, b)
        local na = (self:ReadFaction(a).name or "")
        local nb = (self:ReadFaction(b).name or "")
        if na ~= nb then return na < nb end
        return a < b
    end)
    local totalAvail = 0
    for i = 1, math.min(#ids, self.MAX_ROWS) do
        local factionID = ids[i]
        local row = self:ReadFaction(factionID)
        row.available = available[factionID] or 0
        totalAvail = totalAvail + row.available
        rows[#rows + 1] = row
    end
    return rows, totalAvail
end

function ZoneRep:DiagLines()
    local on = self:IsEnabled()
    local mapID = (ZoneClearerDB and ZoneClearerDB.targetMapID) or (ZC.lastScan and ZC.lastScan.mapID)
    local rows, total = {}, 0
    if on then
        rows, total = self:BuildRows(mapID)
    end
    local lines = {
        "Zone reputation: " .. (on and "on" or "off"),
        "Zone reputation factions: " .. tostring(#rows),
        "Zone reputation available: " .. tostring(total or 0),
    }
    for i = 1, #rows do
        local row = rows[i]
        lines[#lines + 1] = string.format("  %s: %s, available %d", row.name or "?", row.standing or "?", row.available or 0)
    end
    return lines
end

function ZoneRep:RefreshUI()
    if ZC.UI and ZC.UI.UpdateZoneRep then
        pcall(ZC.UI.UpdateZoneRep, ZC.UI)
    end
end

function ZoneRep:RequestUpdate()
    if not self:IsEnabled() then
        self:RefreshUI()
        return
    end
    local now = Now()
    if (now - lastUpdate) >= self.THROTTLE then
        lastUpdate = now
        pending = false
        self:RefreshUI()
        return
    end
    if pending then return end
    pending = true
    local wait = self.THROTTLE - (now - lastUpdate)
    if wait < 0.05 then wait = 0.05 end
    if C_Timer and C_Timer.After then
        C_Timer.After(wait, function()
            pending = false
            lastUpdate = Now()
            ZoneRep:RefreshUI()
        end)
    else
        pending = false
        self:RefreshUI()
    end
end

function ZoneRep:SetEnabled(on)
    if not ZoneClearerDB then return end
    ZoneClearerDB.showZoneRep = on and true or false
    self:RequestUpdate()
    if ZC.UI and ZC.UI.tracker and ZC.UI.LayoutTracker then
        local stops = 1
        pcall(ZC.UI.LayoutTracker, ZC.UI, stops, false, 0)
    end
end

function ZoneRep:Init()
    if self.frame then return self.frame end
    if ZoneClearerDB and ZoneClearerDB.showZoneRep == nil then
        ZoneClearerDB.showZoneRep = false
    end
    local f = CreateFrame("Frame")
    self.frame = f
    pcall(f.RegisterEvent, f, "UPDATE_FACTION")
    pcall(f.RegisterEvent, f, "PLAYER_ENTERING_WORLD")
    f:SetScript("OnEvent", function()
        pcall(ZoneRep.RequestUpdate, ZoneRep)
    end)
    return f
end
