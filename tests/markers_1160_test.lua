-- v1.16.0 automatic star and cross raid markers.
-- Run from the repo root: lua5.1 tests/markers_1160_test.lua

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

local now = 10
function GetTime() return now end

local units = {}
local raid = {}
local setCalls = {}
local grouped = false
local raidGroup = false
local leader = true
local assist = false
local combat = false

local function guidFor(npcID, spawn)
    return string.format("Creature-0-1-1-1-%d-%d", npcID, spawn or 1)
end

function UnitExists(token) return units[token] ~= nil end
function UnitGUID(token) return units[token] and units[token].guid end
function UnitName(token) return units[token] and units[token].name end
function UnitIsPlayer(token) return units[token] and units[token].player == true end
function UnitIsDead(token) return units[token] and units[token].dead == true end
function UnitIsDeadOrGhost(token) return UnitIsDead(token) end
function UnitIsTapDenied(token) return units[token] and units[token].tapDenied == true end
function UnitCanAttack(_, token) return units[token] and units[token].attackable ~= false and not units[token].player end
function UnitPosition(token)
    local u = (token == "player") and { x = 0, y = 0 } or units[token]
    if not u then return nil end
    return u.y or 0, u.x or 0, 0, 1
end
function CheckInteractDistance(token, idx)
    local u = units[token]
    if not u or not u.x then return false end
    local d = math.sqrt((u.x or 0) ^ 2 + (u.y or 0) ^ 2)
    if idx == 3 then return d <= 7 end
    if idx == 2 then return d <= 8 end
    if idx == 4 or idx == 1 then return d <= 28 end
    return false
end
function GetRaidTargetIndex(token)
    local u = units[token]
    if not u then return nil end
    return raid[u.guid]
end
function SetRaidTarget(token, index)
    local u = units[token]
    setCalls[#setCalls + 1] = { token = token, index = index, guid = u and u.guid }
    if not u then return end
    if index == 0 then
        raid[u.guid] = nil
        return
    end
    if raid[u.guid] == index then
        raid[u.guid] = nil
        return
    end
    for guid, mark in pairs(raid) do
        if mark == index then raid[guid] = nil end
    end
    raid[u.guid] = index
end
function IsInGroup() return grouped or raidGroup end
function IsInRaid() return raidGroup end
function UnitIsGroupLeader() return leader end
function UnitIsGroupAssistant() return assist end
function InCombatLockdown() return combat end
function GetNumPartyMembers() return grouped and 1 or 0 end
function GetNumRaidMembers() return raidGroup and 5 or 0 end

C_NamePlate = {
    GetNamePlates = function()
        local plates = {}
        for token in pairs(units) do
            if token:match("^nameplate") then
                plates[#plates + 1] = { unitToken = token }
            end
        end
        return plates
    end,
}

local frames = {}
function CreateFrame()
    local f = { events = {}, scripts = {} }
    function f:RegisterEvent(ev) self.events[ev] = true end
    function f:SetScript(name, fn) self.scripts[name] = fn end
    frames[#frames + 1] = f
    return f
end
C_Timer = {
    After = function(_, fn) fn() end,
    NewTicker = function() return { Cancel = function() end } end,
}

QuestDB = {
    Get = function(id, field)
        if id == 100 and field == "startedBy" then return { { 5001 } } end
        if id == 100 and field == "finishedBy" then return { { 5001 } } end
        if id == 200 and field == "objectives" then return { { { 6001, "Boar" } } } end
        return nil
    end,
}
NpcDB = {
    Get = function(id, field)
        local names = { [5001] = "Innkeeper", [6001] = "Boar", [6002] = "Far Boar" }
        if field == "name" then return names[id] end
        return nil
    end,
}
ItemDB = {
    Get = function(id, field)
        if id == 700 and field == "npcDrops" then return { 6001, 6002 } end
        return nil
    end,
}

ZoneClearerDB = {
    markNextTarget = true,
    markInGroup = true,
    showFriendlyNameplates = false,
}

local ZC = {}
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Markers.lua"))("ZoneClearer", ZC)
local M = ZC.Markers
M:Init()

local function resetWorld()
    units = {}
    raid = {}
    setCalls = {}
    grouped, raidGroup, leader, assist, combat = false, false, true, false, false
    now = now + 1
    M:_Reset()
    ZoneClearerDB.markNextTarget = true
    ZoneClearerDB.markInGroup = true
    ZC.lastArrowTarget = nil
    ZC.lastRoute = nil
end

local function addUnit(token, npcID, opts)
    opts = opts or {}
    units[token] = {
        guid = opts.player and ("Player-1-" .. tostring(npcID)) or guidFor(npcID, opts.spawn or 1),
        name = opts.name or ("NPC" .. tostring(npcID)),
        x = opts.x or 5,
        y = opts.y or 0,
        dead = opts.dead,
        tapDenied = opts.tapDenied,
        attackable = opts.attackable,
        player = opts.player,
    }
end

---------------------------------------------------------------------------
-- Same-index toggle guard
---------------------------------------------------------------------------
resetWorld()
addUnit("nameplate1", 5001, { name = "Innkeeper", x = 4 })
ZC.lastArrowTarget = { kind = "PICKUP", questID = 100, name = "A Quest" }
M:Scan(true)
eq(#setCalls, 1, "first star mark calls SetRaidTarget once")
eq(setCalls[1].index, 1, "star uses raid index 1")
eq(GetRaidTargetIndex("nameplate1"), 1, "vendor receives the star")

setCalls = {}
now = now + 1
M:Scan(true)
eq(#setCalls, 0, "same-index toggle guard does not re-set a correct star")
eq(GetRaidTargetIndex("nameplate1"), 1, "star stays on after a second scan")

---------------------------------------------------------------------------
-- Leader gating
---------------------------------------------------------------------------
resetWorld()
addUnit("nameplate1", 5001, { name = "Innkeeper" })
ZC.lastArrowTarget = { kind = "TURNIN", questID = 100, name = "A Quest" }
grouped = true
leader = false
M:Scan(true)
eq(#setCalls, 0, "party member who is not leader does not mark")
eq(M:_State().skipReason, "not leader", "skip reason is not leader")

leader = true
now = now + 1
M:Scan(true)
eq(#setCalls, 1, "party leader can mark")
eq(GetRaidTargetIndex("nameplate1"), 1, "leader places the star")

resetWorld()
addUnit("nameplate1", 5001, { name = "Innkeeper" })
ZC.lastArrowTarget = { kind = "PICKUP", questID = 100 }
grouped = true
leader = true
ZoneClearerDB.markInGroup = false
M:Scan(true)
eq(#setCalls, 0, "grouped marking option off skips even for the leader")
eq(M:_State().skipReason, "grouped marking off", "skip reason is grouped marking off")

resetWorld()
addUnit("nameplate1", 5001, { name = "Innkeeper" })
ZC.lastArrowTarget = { kind = "PICKUP", questID = 100 }
raidGroup = true
leader = false
assist = true
M:Scan(true)
eq(#setCalls, 1, "raid assist can mark")

resetWorld()
addUnit("nameplate1", 5001, { name = "Innkeeper" })
ZC.lastArrowTarget = { kind = "PICKUP", questID = 100 }
M:Scan(true)
eq(#setCalls, 1, "solo player can always mark")

---------------------------------------------------------------------------
-- Manual-mark preservation
---------------------------------------------------------------------------
resetWorld()
addUnit("nameplate1", 5001, { name = "Innkeeper" })
raid[units.nameplate1.guid] = 8
ZC.lastArrowTarget = { kind = "PICKUP", questID = 100 }
M:Scan(true)
eq(#setCalls, 0, "does not overwrite a mark the player set by hand")
eq(GetRaidTargetIndex("nameplate1"), 8, "hand-placed skull stays on the vendor")
eq(M:_State().skipReason, "manual mark", "skip reason is manual mark")

resetWorld()
addUnit("nameplate1", 6001, { name = "Boar", x = 6 })
ZC.lastArrowTarget = { kind = "OBJECTIVE", npcID = 6001, id = "obj_q200_c6001", questID = 200 }
M:Scan(true)
eq(GetRaidTargetIndex("nameplate1"), 7, "addon places the cross")
-- Player changes the addon cross to a skull.
raid[units.nameplate1.guid] = 8
setCalls = {}
ZC.lastArrowTarget = { kind = "BANK", name = "Bank" }
now = now + 1
M:Scan(true)
eq(GetRaidTargetIndex("nameplate1"), 8, "clearing does not remove a mark the player changed by hand")

resetWorld()
addUnit("nameplate1", 5001, { name = "Innkeeper" })
raid[units.nameplate1.guid] = 1
ZC.lastArrowTarget = { kind = "PICKUP", questID = 100 }
M:Scan(true)
eq(#setCalls, 0, "already-correct hand star is not toggled off")
ZC.lastArrowTarget = { kind = "BANK", name = "Bank" }
now = now + 1
M:Scan(true)
eq(GetRaidTargetIndex("nameplate1"), 1, "hand-placed star is not cleared when the stop changes")

---------------------------------------------------------------------------
-- Nearest selection
---------------------------------------------------------------------------
resetWorld()
addUnit("nameplate1", 6001, { name = "Boar", spawn = 1, x = 20, y = 0 })
addUnit("nameplate2", 6001, { name = "Boar", spawn = 2, x = 6, y = 0 })
addUnit("nameplate3", 6002, { name = "Far Boar", spawn = 3, x = 3, y = 0 })
ZC.lastArrowTarget = { kind = "OBJECTIVE", itemID = 700, id = "obj_q201_i700", questID = 201 }
M:Scan(true)
eq(GetRaidTargetIndex("nameplate3"), 7, "cross goes on the nearest eligible drop mob")
eq(GetRaidTargetIndex("nameplate1"), nil, "farther matching mob is not marked")
eq(GetRaidTargetIndex("nameplate2"), nil, "the middle dropper is not marked")
eq(M:_State().lastCrossNpcID, 6002, "diagnostics remember the nearest cross NPC ID")

-- Dead and tapped mobs are skipped.
resetWorld()
addUnit("nameplate1", 6001, { name = "Boar", spawn = 1, x = 2, dead = true })
addUnit("nameplate2", 6001, { name = "Boar", spawn = 2, x = 4, tapDenied = true })
addUnit("nameplate3", 6001, { name = "Boar", spawn = 3, x = 12 })
ZC.lastArrowTarget = { kind = "OBJECTIVE", npcID = 6001, id = "obj_q200_c6001", questID = 200 }
M:Scan(true)
eq(GetRaidTargetIndex("nameplate3"), 7, "dead and tapped mobs are skipped for the next living one")

-- When the marked mob dies, the cross moves.
units.nameplate3.dead = true
addUnit("nameplate4", 6001, { name = "Boar", spawn = 4, x = 9 })
now = now + 1
M:Scan(true)
eq(GetRaidTargetIndex("nameplate4"), 7, "cross moves to the next nearest living mob")

-- Prefer current target when distance APIs are missing.
resetWorld()
UnitPosition = nil
CheckInteractDistance = nil
UnitDistanceSquared = nil
addUnit("nameplate1", 6001, { name = "Boar", spawn = 1, x = 20 })
addUnit("target", 6001, { name = "Boar", spawn = 2, x = 18 })
ZC.lastArrowTarget = { kind = "OBJECTIVE", npcID = 6001, id = "obj_q200_c6001", questID = 200 }
M:Scan(true)
eq(GetRaidTargetIndex("target"), 7, "without distance APIs the eligible current target is preferred")

---------------------------------------------------------------------------
-- Players are never marked; missing nameplate is reported
---------------------------------------------------------------------------
resetWorld()
function UnitPosition(token)
    local u = (token == "player") and { x = 0, y = 0 } or units[token]
    if not u then return nil end
    return u.y or 0, u.x or 0, 0, 1
end
addUnit("nameplate1", 1, { player = true, name = "Friend" })
ZC.lastArrowTarget = { kind = "PICKUP", questID = 100 }
M:Scan(true)
eq(#setCalls, 0, "player units are never marked")

resetWorld()
ZC.lastArrowTarget = { kind = "FLIGHT", flightPoint = { npcID = 352, npcName = "Gryphon Master" } }
M:Scan(true)
eq(M:_State().skipReason, "no nameplate", "missing nameplate is reported")

---------------------------------------------------------------------------
-- Options, CVars, diagnostics, version
---------------------------------------------------------------------------
local ui = assert(io.open("ZoneClearer/UI.lua", "r")):read("*a")
ok(ui:find("Mark my next target", 1, true), "settings include Mark my next target")
ok(ui:find("Also mark while in a group (leader only)", 1, true), "settings include the group leader option")
ok(ui:find("Show friendly nameplates so vendors can be marked", 1, true), "settings include the friendly nameplate option")
ok(ui:find("Marks appear once the NPC's nameplate is visible", 1, true), "tooltip notes that marks need a visible nameplate")

local diag = M:DiagLines()
local joined = table.concat(diag, "\n")
ok(joined:find("Marker status:", 1, true), "diagnostics include marker status")
ok(joined:find("Last star NPC ID:", 1, true), "diagnostics include last star NPC ID")
ok(joined:find("Last cross NPC ID:", 1, true), "diagnostics include last cross NPC ID")
ok(joined:find("Marker skip:", 1, true), "diagnostics include skip reason")

local cvars = { nameplateShowFriends = "0", nameplateShowFriendlyNpcs = "0" }
C_CVar = {
    GetCVar = function(name) return cvars[name] end,
    SetCVar = function(name, value) cvars[name] = tostring(value); return true end,
}
M:SetOption("showFriendlyNameplates", true)
eq(cvars.nameplateShowFriends, "1", "opting in sets nameplateShowFriends")
eq(cvars.nameplateShowFriendlyNpcs, "1", "opting in also shows friendly NPC plates on Forever")
M:SetOption("showFriendlyNameplates", false)
eq(cvars.nameplateShowFriends, "0", "turning the option off restores nameplateShowFriends")
eq(cvars.nameplateShowFriendlyNpcs, "0", "turning the option off restores friendly NPC plates")

combat = true
ZoneClearerDB.markerNameplatePrev = nil
cvars.nameplateShowFriends = "0"
M:SetOption("showFriendlyNameplates", true)
eq(cvars.nameplateShowFriends, "0", "friendly nameplates are not changed in combat")
combat = false
M:OnEvent("PLAYER_REGEN_ENABLED")
eq(cvars.nameplateShowFriends, "1", "friendly nameplates apply after combat ends")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.16.0", 1, true), "TOC version is 1.16.0")
ok(toc:find("Markers.lua", 1, true), "TOC loads Markers.lua")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.16.0", 1, true), "CHANGELOG has a 1.16.0 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")
ok(changelog:find("Nick", 1, true), "CHANGELOG credits Nick")

local markersSrc = assert(io.open("ZoneClearer/Markers.lua", "r")):read("*a")
eq(markersSrc:find("OnUpdate", 1, true), nil, "markers do not run per frame")
ok(markersSrc:find("NAME_PLATE_UNIT_ADDED", 1, true), "markers listen for nameplate add")
ok(markersSrc:find("GetRaidTargetIndex", 1, true), "markers check the current raid icon first")

print(string.format("markers_1160_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
