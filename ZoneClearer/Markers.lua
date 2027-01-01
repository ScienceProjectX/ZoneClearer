local addonName, ZC = ...

local Markers = {}
ZC.Markers = Markers

Markers.STAR = 1
Markers.CROSS = 7
Markers.SCAN_INTERVAL = 0.5

local STAR = Markers.STAR
local CROSS = Markers.CROSS
local SCAN_INTERVAL = Markers.SCAN_INTERVAL

local FRIENDLY_CVARS = {
    "nameplateShowFriends",
    "nameplateShowFriendlyNpcs",
    "nameplateShowFriendlyNPCs",
}

local state = {
    lastScan = 0,
    pending = false,
    skipReason = "idle",
    lastStarNpcID = nil,
    lastCrossNpcID = nil,
    star = nil,
    cross = nil,
    combatBlocked = false,
    cvarPending = false,
    ticker = nil,
}

local function Now()
    if type(GetTime) == "function" then
        local ok, t = pcall(GetTime)
        if ok and type(t) == "number" then return t end
    end
    return 0
end

local function Plain(value)
    if type(issecretvalue) == "function" then
        local ok, secret = pcall(issecretvalue, value)
        if ok and secret then return nil, true end
    end
    return value, false
end

local function SafeCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a = pcall(fn, ...)
    if not ok then return nil end
    local pa, secret = Plain(a)
    if secret then return nil end
    return pa
end

local function SafeBool(fn, ...)
    local v = SafeCall(fn, ...)
    if v == true or v == 1 then return true end
    if v == false or v == 0 or v == nil then return false end
    return false
end

local function InCombat()
    if ZC.inCombat then return true end
    if type(InCombatLockdown) == "function" then
        return SafeBool(InCombatLockdown)
    end
    return false
end

local function Db()
    return _G.ZoneClearerDB
end

function Markers:IsEnabled()
    local db = Db()
    if not db then return true end
    return db.markNextTarget ~= false
end

function Markers:MarkInGroup()
    local db = Db()
    if not db then return true end
    return db.markInGroup ~= false
end

function Markers:ShowFriendlyNameplates()
    local db = Db()
    return db and db.showFriendlyNameplates == true
end

local function InRaid()
    if type(IsInRaid) == "function" and SafeBool(IsInRaid) then return true end
    if type(GetNumRaidMembers) == "function" then
        local n = tonumber(SafeCall(GetNumRaidMembers)) or 0
        if n > 0 then return true end
    end
    return false
end

local function InGroup()
    if InRaid() then return true end
    if type(IsInGroup) == "function" and SafeBool(IsInGroup) then return true end
    if type(GetNumPartyMembers) == "function" then
        local n = tonumber(SafeCall(GetNumPartyMembers)) or 0
        if n > 0 then return true end
    end
    if type(GetNumSubgroupMembers) == "function" then
        local n = tonumber(SafeCall(GetNumSubgroupMembers)) or 0
        if n > 0 then return true end
    end
    if type(UnitExists) == "function" and SafeBool(UnitExists, "party1") then return true end
    return false
end

function Markers:CanMark()
    if not self:IsEnabled() then
        return false, "turned off"
    end
    if not InGroup() then
        return true, nil
    end
    if not self:MarkInGroup() then
        return false, "grouped marking off"
    end
    if InRaid() then
        if SafeBool(UnitIsGroupLeader, "player") or SafeBool(UnitIsGroupAssistant, "player") then
            return true, nil
        end
        return false, "not leader"
    end
    if SafeBool(UnitIsGroupLeader, "player") then
        return true, nil
    end
    return false, "not leader"
end

local function AddID(set, id)
    id = tonumber(id)
    if id then set[id] = true end
end

local function AddName(set, name)
    if type(name) == "string" and name ~= "" then
        set[string.lower(name)] = true
    end
end

local function CollectDropIDs(itemID, ids)
    itemID = tonumber(itemID)
    if not itemID or not _G.ItemDB or not _G.ItemDB.Get then return false end
    local drops = _G.ItemDB.Get(itemID, "npcDrops")
    if type(drops) ~= "table" then return false end
    local any = false
    for i = 1, #drops do
        local d = drops[i]
        local id = type(d) == "table" and d[1] or d
        if tonumber(id) then
            AddID(ids, id)
            any = true
        end
    end
    return any
end

local function QuestNpcIDs(questID, field, ids, names)
    if not questID or not _G.QuestDB or not _G.QuestDB.Get then return false end
    local info = _G.QuestDB.Get(questID, field)
    if type(info) ~= "table" or type(info[1]) ~= "table" then return false end
    local any = false
    for i = 1, #info[1] do
        local npcID = info[1][i]
        AddID(ids, npcID)
        any = true
        if _G.NpcDB and _G.NpcDB.Get then
            AddName(names, _G.NpcDB.Get(npcID, "name"))
        end
    end
    return any
end

local function KillObjectiveIDs(stop, ids)
    local questID = stop.questID
    local killIdx = tonumber(tostring(stop.id or ""):match("_k(%d+)$"))
    if not killIdx or not questID or not _G.QuestDB or not _G.QuestDB.Get then return false end
    local obj = _G.QuestDB.Get(questID, "objectives")
    local entry = type(obj) == "table" and type(obj[5]) == "table" and obj[5][killIdx]
    if type(entry) ~= "table" or type(entry[1]) ~= "table" then return false end
    local any = false
    for i = 1, #entry[1] do
        AddID(ids, entry[1][i])
        any = true
    end
    return any
end

function Markers:ResolveStop(stop)
    local result = { mode = nil, ids = {}, names = {}, reason = "no mark for this stop" }
    if not stop or stop.kind == "CORPSE" or stop.kind == "EXIT" or stop.kind == "BANK" then
        return result
    end
    if stop.kind == "OBJECTIVE" then
        if stop.npcID then
            result.mode = "cross"
            AddID(result.ids, stop.npcID)
            result.reason = nil
            return result
        end
        if stop.itemID and CollectDropIDs(stop.itemID, result.ids) then
            result.mode = "cross"
            result.reason = nil
            return result
        end
        if KillObjectiveIDs(stop, result.ids) then
            result.mode = "cross"
            result.reason = nil
            return result
        end
        result.reason = "objective is not a creature"
        return result
    end
    if stop.kind == "PICKUP" then
        if stop.badge == "DROP" or (stop.questID and ZC.QuestData and ZC.QuestData.IsItemDropStarter and ZC.QuestData:IsItemDropStarter(stop.questID)) then
            local startedBy = stop.questID and _G.QuestDB and _G.QuestDB.Get and _G.QuestDB.Get(stop.questID, "startedBy")
            if type(startedBy) == "table" and type(startedBy[3]) == "table" then
                for i = 1, #startedBy[3] do
                    CollectDropIDs(startedBy[3][i], result.ids)
                end
            end
            if next(result.ids) then
                result.mode = "cross"
                result.reason = nil
                return result
            end
        end
        if QuestNpcIDs(stop.questID, "startedBy", result.ids, result.names) then
            result.mode = "star"
            result.reason = nil
            return result
        end
        result.reason = "pickup is not a person"
        return result
    end
    if stop.kind == "TURNIN" then
        if QuestNpcIDs(stop.questID, "finishedBy", result.ids, result.names) then
            result.mode = "star"
            result.reason = nil
            return result
        end
        result.reason = "turn-in is not a person"
        return result
    end
    if stop.kind == "FLIGHT" then
        local fp = stop.flightPoint
        if fp and fp.npcID then
            result.mode = "star"
            AddID(result.ids, fp.npcID)
            AddName(result.names, fp.npcName)
            result.reason = nil
            return result
        end
        result.reason = "flight master id missing"
        return result
    end
    if stop.kind == "TRAINER" then
        local e = stop.trainerEntry
        result.mode = "star"
        if e then AddName(result.names, e.name) end
        AddName(result.names, stop.name)
        result.reason = nil
        return result
    end
    if stop.kind == "RECIPE" or stop.kind == "PET" then
        local e = stop.recipeEntry or stop.petEntry
        local source = (e and e.source) or stop.source
        if source == "DROP" then
            if e and e.itemID and CollectDropIDs(e.itemID, result.ids) then
                result.mode = "cross"
                result.reason = nil
                return result
            end
            if e then AddName(result.names, e.sourceName) end
            result.mode = "cross"
            result.reason = nil
            return result
        end
        if source == "VENDOR" or source == nil then
            result.mode = "star"
            if e then AddName(result.names, e.sourceName) end
            result.reason = nil
            return result
        end
        result.reason = "recipe or pet is not a person or drop"
        return result
    end
    if stop.kind == "BOOK" then
        local sub = tostring(stop.sublabel or "")
        local who = sub:match("[Hh]and in to (.+)$") or sub:match("[Tt]urn in to (.+)$")
        if who then
            result.mode = "star"
            AddName(result.names, who)
            result.reason = nil
            return result
        end
        result.reason = "book stop is not a person"
        return result
    end
    return result
end

local function UnitTokenFromPlate(plate)
    if type(plate) == "string" then return plate end
    if type(plate) ~= "table" then return nil end
    return plate.unitToken or plate.namePlateUnitToken or (plate.GetUnit and plate:GetUnit()) or nil
end

function Markers:CollectUnits()
    local units, seen = {}, {}
    local function add(token)
        if type(token) ~= "string" or token == "" or seen[token] then return end
        if type(UnitExists) == "function" and not SafeBool(UnitExists, token) then return end
        seen[token] = true
        units[#units + 1] = token
    end
    if C_NamePlate and type(C_NamePlate.GetNamePlates) == "function" then
        local ok, plates = pcall(C_NamePlate.GetNamePlates)
        plates = ok and Plain(plates) or nil
        if type(plates) == "table" then
            for i = 1, #plates do
                add(UnitTokenFromPlate(plates[i]))
            end
        end
    end
    for i = 1, 40 do
        add("nameplate" .. i)
    end
    add("target")
    add("mouseover")
    return units
end

local function NpcIDFromUnit(unit)
    local guid = SafeCall(UnitGUID, unit)
    if type(guid) ~= "string" or guid == "" then return nil, guid end
    if ZC.QuestData and ZC.QuestData.NpcIDFromGUID then
        return ZC.QuestData:NpcIDFromGUID(guid), guid
    end
    local unitType, npcID = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    if (unitType == "Creature" or unitType == "Vehicle") and npcID then
        return tonumber(npcID), guid
    end
    return nil, guid
end

local function UnitNamePlain(unit)
    local name = SafeCall(UnitName, unit)
    if type(name) == "string" then return name end
    return nil
end

local function MatchesIntent(intent, npcID, name)
    if npcID and intent.ids[npcID] then return true end
    if name and intent.names[string.lower(name)] then return true end
    if npcID and next(intent.names) and _G.NpcDB and _G.NpcDB.Get then
        local dbName = _G.NpcDB.Get(npcID, "name")
        if type(dbName) == "string" and intent.names[string.lower(dbName)] then
            return true
        end
    end
    return false
end

local function IsPlayerUnit(unit)
    if SafeBool(UnitIsPlayer, unit) then return true end
    local guid = SafeCall(UnitGUID, unit)
    if type(guid) == "string" and guid:match("^Player%-") then return true end
    return false
end

function Markers:UnitDistance(unit)
    if type(UnitDistanceSquared) == "function" then
        local dist = SafeCall(UnitDistanceSquared, unit)
        if type(dist) == "number" then
            return math.sqrt(math.max(0, dist))
        end
    end
    if type(UnitPosition) == "function" then
        local ok, uy, ux = pcall(UnitPosition, unit)
        local py, px
        if ok then
            uy = Plain(uy)
            ux = Plain(ux)
        end
        local pok, pyy, pxx = pcall(UnitPosition, "player")
        if pok then
            py = Plain(pyy)
            px = Plain(pxx)
        end
        if type(ux) == "number" and type(uy) == "number" and type(px) == "number" and type(py) == "number" then
            local dx, dy = ux - px, uy - py
            return math.sqrt(dx * dx + dy * dy)
        end
    end
    if type(CheckInteractDistance) == "function" then
        -- Smaller index means a tighter interact range, so a hit is closer.
        for _, idx in ipairs({ 3, 2, 4, 1 }) do
            if SafeBool(CheckInteractDistance, unit, idx) then
                return idx
            end
        end
        return 100
    end
    return nil
end

local function EligibleStar(unit, intent)
    if IsPlayerUnit(unit) then return false end
    if SafeBool(UnitIsDead, unit) or SafeBool(UnitIsDeadOrGhost, unit) then return false end
    local npcID = NpcIDFromUnit(unit)
    local name = UnitNamePlain(unit)
    return MatchesIntent(intent, npcID, name)
end

local function EligibleCross(unit, intent)
    if IsPlayerUnit(unit) then return false end
    if SafeBool(UnitIsDead, unit) or SafeBool(UnitIsDeadOrGhost, unit) then return false end
    if type(UnitIsTapDenied) == "function" and SafeBool(UnitIsTapDenied, unit) then return false end
    if type(UnitCanAttack) == "function" and not SafeBool(UnitCanAttack, "player", unit) then return false end
    local npcID = NpcIDFromUnit(unit)
    local name = UnitNamePlain(unit)
    return MatchesIntent(intent, npcID, name)
end

function Markers:PickNearest(units, intent, mode)
    local best, bestDist, first, targetHit
    local eligible = (mode == "cross") and EligibleCross or EligibleStar
    for i = 1, #units do
        local unit = units[i]
        if eligible(unit, intent) then
            if not first then first = unit end
            if unit == "target" then targetHit = unit end
            local dist = self:UnitDistance(unit)
            if type(dist) == "number" then
                if not bestDist or dist < bestDist then
                    best, bestDist = unit, dist
                end
            end
        end
    end
    if best then return best end
    if targetHit then return targetHit end
    return first
end

local function ReadRaidIndex(unit)
    if type(GetRaidTargetIndex) ~= "function" then return nil, false end
    local ok, idx = pcall(GetRaidTargetIndex, unit)
    if not ok then return nil, false end
    local plain, secret = Plain(idx)
    if secret then return nil, true end
    return tonumber(plain), false
end

local function FindUnitByGUID(guid)
    if type(guid) ~= "string" or guid == "" then return nil end
    local units = Markers:CollectUnits()
    for i = 1, #units do
        local g = SafeCall(UnitGUID, units[i])
        if g == guid then return units[i] end
    end
    return nil
end

function Markers:ClearPlaced(slot)
    local rec = state[slot]
    if not rec then return end
    local unit = rec.unit
    if (not unit or not SafeBool(UnitExists, unit)) and rec.guid then
        unit = FindUnitByGUID(rec.guid)
    end
    if unit then
        local idx, secret = ReadRaidIndex(unit)
        local ours = rec.index
        if secret then
            -- Keep a hand-placed mark if we cannot read the icon.
            if rec.guid and SafeCall(UnitGUID, unit) == rec.guid then
                self:SafeSetRaidTarget(unit, 0, true)
            end
        elseif idx == ours then
            self:SafeSetRaidTarget(unit, 0, true)
        end
    end
    state[slot] = nil
end

function Markers:SafeSetRaidTarget(unit, index, clearing)
    if type(SetRaidTarget) ~= "function" then
        state.skipReason = "SetRaidTarget missing"
        return false
    end
    if IsPlayerUnit(unit) then
        state.skipReason = "player unit"
        return false
    end
    if state.combatBlocked and InCombat() then
        state.skipReason = "blocked in combat"
        return false
    end
    local current, secret = ReadRaidIndex(unit)
    if not clearing then
        -- Same index toggles the mark off, so never re-set a correct icon.
        if not secret and current == index then
            return true
        end
        if not secret and current and current ~= index then
            local rec = (index == STAR) and state.star or state.cross
            local guid = SafeCall(UnitGUID, unit)
            if not rec or rec.guid ~= guid then
                state.skipReason = "manual mark"
                return false
            end
        end
        if secret then
            local rec = (index == STAR) and state.star or state.cross
            local guid = SafeCall(UnitGUID, unit)
            if rec and rec.guid == guid and rec.index == index then
                return true
            end
        end
    else
        if not secret and (current == nil or current == 0) then
            return true
        end
    end
    local ok = pcall(SetRaidTarget, unit, index)
    if not ok then
        state.skipReason = "mark call failed"
        return false
    end
    return true
end

function Markers:Place(slot, unit, index)
    local guid = SafeCall(UnitGUID, unit)
    local npcID = NpcIDFromUnit(unit)
    local rec = state[slot]
    if rec and rec.guid and guid and rec.guid ~= guid then
        self:ClearPlaced(slot)
        rec = state[slot]
    end
    local current, secret = ReadRaidIndex(unit)
    if not secret and current == index then
        -- Leave a hand-placed matching icon alone, and do not claim it.
        if rec and rec.guid == guid then
            state[slot] = { unit = unit, guid = guid, npcID = npcID, index = index }
        end
        if slot == "star" then state.lastStarNpcID = npcID else state.lastCrossNpcID = npcID end
        state.skipReason = (slot == "star") and "marked star" or "marked cross"
        return true
    end
    if rec and rec.guid == guid and rec.index == index and secret then
        state[slot] = { unit = unit, guid = guid, npcID = npcID, index = index }
        return true
    end
    if not secret and current and current ~= index and not (rec and rec.guid == guid) then
        state.skipReason = "manual mark"
        return false
    end
    if not self:SafeSetRaidTarget(unit, index, false) then
        return false
    end
    state[slot] = { unit = unit, guid = guid, npcID = npcID, index = index }
    if slot == "star" then state.lastStarNpcID = npcID else state.lastCrossNpcID = npcID end
    return true
end

function Markers:CurrentStop()
    return ZC.lastArrowTarget or (ZC.lastRoute and ZC.lastRoute[1]) or (ZC.Arrow and ZC.Arrow.currentStop) or nil
end

function Markers:Scan(force)
    local now = Now()
    if not force and (now - (state.lastScan or 0)) < SCAN_INTERVAL then
        state.pending = true
        return
    end
    state.lastScan = now
    state.pending = false

    local allowed, why = self:CanMark()
    if not allowed then
        state.skipReason = why or "not allowed"
        self:ClearPlaced("star")
        self:ClearPlaced("cross")
        return
    end

    local stop = self:CurrentStop()
    local intent = self:ResolveStop(stop)
    if not intent.mode then
        state.skipReason = intent.reason or "no mark for this stop"
        self:ClearPlaced("star")
        self:ClearPlaced("cross")
        return
    end

    local units = self:CollectUnits()
    if #units == 0 then
        state.skipReason = "no nameplate"
        return
    end

    if intent.mode == "star" then
        self:ClearPlaced("cross")
        local unit = self:PickNearest(units, intent, "star")
        if not unit then
            state.skipReason = "no nameplate"
            self:ClearPlaced("star")
            return
        end
        if self:Place("star", unit, STAR) then
            state.skipReason = "marked star"
        end
        return
    end

    self:ClearPlaced("star")
    local unit = self:PickNearest(units, intent, "cross")
    if not unit then
        state.skipReason = "no nameplate"
        self:ClearPlaced("cross")
        return
    end
    if self:Place("cross", unit, CROSS) then
        state.skipReason = "marked cross"
    end
end

function Markers:RequestScan()
    if not self:IsEnabled() then
        self:Scan(true)
        return
    end
    local now = Now()
    if (now - (state.lastScan or 0)) >= SCAN_INTERVAL then
        self:Scan(true)
    else
        state.pending = true
        if C_Timer and C_Timer.After then
            local wait = SCAN_INTERVAL - (now - (state.lastScan or 0))
            if wait < 0.05 then wait = 0.05 end
            C_Timer.After(wait, function()
                if state.pending then pcall(Markers.Scan, Markers, true) end
            end)
        end
    end
end

local function GetCVarValue(name)
    if C_CVar and type(C_CVar.GetCVar) == "function" then
        local ok, v = pcall(C_CVar.GetCVar, name)
        if ok then return Plain(v) end
    end
    if type(GetCVar) == "function" then
        local ok, v = pcall(GetCVar, name)
        if ok then return Plain(v) end
    end
    return nil
end

local function SetCVarValue(name, value)
    if C_CVar and type(C_CVar.SetCVar) == "function" then
        local ok = pcall(C_CVar.SetCVar, name, value)
        if ok then return true end
    end
    if type(SetCVar) == "function" then
        local ok = pcall(SetCVar, name, value)
        if ok then return true end
    end
    return false
end

function Markers:ApplyFriendlyNameplates()
    local db = Db()
    if not db then return end
    if InCombat() then
        state.cvarPending = true
        return
    end
    state.cvarPending = false
    if db.showFriendlyNameplates == true then
        db.markerNameplatePrev = db.markerNameplatePrev or {}
        for i = 1, #FRIENDLY_CVARS do
            local name = FRIENDLY_CVARS[i]
            local cur = GetCVarValue(name)
            if cur ~= nil then
                if db.markerNameplatePrev[name] == nil then
                    db.markerNameplatePrev[name] = tostring(cur)
                end
                SetCVarValue(name, "1")
            end
        end
    else
        local prev = db.markerNameplatePrev
        if type(prev) == "table" then
            for name, value in pairs(prev) do
                if GetCVarValue(name) ~= nil then
                    SetCVarValue(name, tostring(value))
                end
            end
        end
        db.markerNameplatePrev = nil
    end
end

function Markers:SetOption(key, on)
    local db = Db()
    if not db then return end
    if key == "markNextTarget" then
        db.markNextTarget = on and true or false
        if not db.markNextTarget then
            self:ClearPlaced("star")
            self:ClearPlaced("cross")
            state.skipReason = "turned off"
        else
            self:RequestScan()
        end
    elseif key == "markInGroup" then
        db.markInGroup = on and true or false
        self:RequestScan()
    elseif key == "showFriendlyNameplates" then
        db.showFriendlyNameplates = on and true or false
        self:ApplyFriendlyNameplates()
    end
end

function Markers:DiagLines()
    local enabled = self:IsEnabled() and "on" or "off"
    local group = self:MarkInGroup() and "on" or "off"
    local plates = self:ShowFriendlyNameplates() and "on" or "off"
    return {
        "Marker status: " .. enabled,
        "Mark while grouped: " .. group,
        "Friendly nameplates for marks: " .. plates,
        "Last star NPC ID: " .. tostring(state.lastStarNpcID or "none"),
        "Last cross NPC ID: " .. tostring(state.lastCrossNpcID or "none"),
        "Marker skip: " .. tostring(state.skipReason or "none"),
    }
end

function Markers:OnEvent(event, arg1, arg2)
    if event == "ADDON_ACTION_FORBIDDEN" then
        local fn = tostring(arg2 or arg1 or "")
        if fn:find("SetRaidTarget", 1, true) then
            state.combatBlocked = true
            state.skipReason = "blocked in combat"
        end
        return
    end
    if event == "PLAYER_REGEN_DISABLED" then
        return
    end
    if event == "PLAYER_REGEN_ENABLED" then
        state.combatBlocked = false
        if state.cvarPending then self:ApplyFriendlyNameplates() end
        self:RequestScan()
        return
    end
    if event == "PLAYER_ENTERING_WORLD" then
        self:ApplyFriendlyNameplates()
        self:RequestScan()
        return
    end
    self:RequestScan()
end

function Markers:Init()
    if self.frame then return self.frame end
    local db = Db()
    if db then
        if db.markNextTarget == nil then db.markNextTarget = true end
        if db.markInGroup == nil then db.markInGroup = true end
        if db.showFriendlyNameplates == nil then db.showFriendlyNameplates = false end
    end
    local f = CreateFrame("Frame")
    self.frame = f
    local events = {
        "NAME_PLATE_UNIT_ADDED",
        "NAME_PLATE_UNIT_REMOVED",
        "PLAYER_TARGET_CHANGED",
        "UPDATE_MOUSEOVER_UNIT",
        "RAID_TARGET_UPDATE",
        "GROUP_ROSTER_UPDATE",
        "PARTY_MEMBERS_CHANGED",
        "PLAYER_REGEN_DISABLED",
        "PLAYER_REGEN_ENABLED",
        "PLAYER_ENTERING_WORLD",
        "ADDON_ACTION_FORBIDDEN",
    }
    for i = 1, #events do
        pcall(f.RegisterEvent, f, events[i])
    end
    f:SetScript("OnEvent", function(_, event, arg1, arg2)
        pcall(Markers.OnEvent, Markers, event, arg1, arg2)
    end)
    if C_Timer and C_Timer.NewTicker then
        state.ticker = C_Timer.NewTicker(SCAN_INTERVAL, function()
            if state.pending or state.star or state.cross or Markers:IsEnabled() then
                pcall(Markers.Scan, Markers, false)
            end
        end)
    end
    self:ApplyFriendlyNameplates()
    return f
end

-- Test helpers
function Markers:_State()
    return state
end

function Markers:_Reset()
    state.lastScan = 0
    state.pending = false
    state.skipReason = "idle"
    state.lastStarNpcID = nil
    state.lastCrossNpcID = nil
    state.star = nil
    state.cross = nil
    state.combatBlocked = false
    state.cvarPending = false
end
