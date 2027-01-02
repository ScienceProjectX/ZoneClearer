-- Party sync handshake after reload, mixed versions, and status text.
-- Run from the repo root: lua5.1 tests/party_sync_handshake_1207_test.lua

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

local NOW = 50
function GetTime() return NOW end
function IsInRaid() return false end
local grouped = true
function IsInGroup() return grouped end
function GetNumSubgroupMembers() return grouped and 1 or 0 end
function UnitName(unit)
    if unit == "player" then return "Shaun" end
    if unit == "party1" then return "Jamie" end
end
function UnitGUID(unit)
    if unit == "player" then return "Player-SHAUN" end
    if unit == "party1" then return "Player-JAMIE" end
end
function UnitExists(unit) return unit == "player" or (grouped and unit == "party1") end
function UnitLevel() return 20 end
function UnitClass() return "Hunter", "HUNTER" end
function Ambiguate(name) return name end

local outbound = {}
C_ChatInfo = {
    RegisterAddonMessagePrefix = function(prefix)
        registered = prefix
        return true
    end,
    SendAddonMessage = function(prefix, msg, channel)
        outbound[#outbound + 1] = { prefix = prefix, msg = msg, channel = channel }
        return 0
    end,
}

local handlers = {}
local updates = {}
function CreateFrame()
    local f = { scripts = {} }
    function f:RegisterEvent() end
    function f:SetScript(name, fn)
        self.scripts[name] = fn
        if name == "OnEvent" then handlers.OnEvent = fn end
        if name == "OnUpdate" then updates[#updates + 1] = fn end
    end
    function f:Hide() end
    function f:Show() end
    function f:IsShown() return true end
    return f
end
local timers = {}
C_Timer = { After = function(delay, fn) timers[#timers + 1] = { at = NOW + (delay or 0), fn = fn } end }
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function() end }
C_AddOns = { GetAddOnMetadata = function() return "1.20.9" end }

ZoneClearerDB = { syncGroup = true, targetMapID = 1413, showTracker = true, ignoredStops = {} }
local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Polish.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Core.lua"))("ZoneClearer", ZC)
ZC.QuestData = {
    Init = function() end,
    GetPlayerZoneMap = function() return 1413 end,
    GetPlayerPosOnMap = function() return 1413, 50, 40 end,
    GetActiveQuestLog = function() return {} end,
    ScanZone = function()
        return {
            mapID = 1413, zoneName = "The Barrens", stops = {}, outboundStops = {},
            slotInfo = { current = 0, max = 40 },
            stats = { questsDone = 4, questsTotal = 27, secretsDone = 0, secretsTotal = 0, flightsDone = 0, flightsTotal = 0 },
            flightPoints = {}, dbReady = true, syncActive = {}, syncCompleted = {}, activeLog = {},
        }
    end,
    ApplyPartySync = function() return 0 end,
}
ZC.UI = { UpdateTracker = function() end, checklist = nil }
ZC.Arrow = { SetTarget = function() end, SetFlightHint = function() end, Create = function() end, RestorePosition = function() end }

local Sync = ZC.Sync
Sync.Register()
eq(registered, "ZCLEAR", "party sync still registers the same addon prefix")

local function pump()
    Sync.Pump()
end

-- A 1.20.5 ping has no version field. 1.20.9 must still answer it.
ZC.lastScan = nil
outbound = {}
Sync.queue = {}
local action = Sync.OnMessage("ZCLEAR", "2|P|Player-JAMIE", "PARTY", "Jamie")
eq(action, "ping", "a 1.20.5 ping is accepted")
ZC:AnswerSyncPing()
eq(ZC._pendingPingReply, true, "a ping before the zone scan is remembered")
ZC:Refresh()
pump()
local sawH = false
for i = 1, #outbound do
    if outbound[i].msg:sub(1, 4) == "2|H|" then sawH = true end
    eq(outbound[i].prefix, "ZCLEAR", "replies use the 1.20.5 prefix")
    eq(outbound[i].channel, "PARTY", "party sync uses the party channel")
end
ok(sawH, "the delayed ping reply sends a handshake")

-- 1.20.5 handshake packets still commit a peer.
Sync.peers = {}
eq(Sync.OnMessage("ZCLEAR", "2|H|1413|20|7|0|Player-JAMIE|HUNTER", "PARTY", "Jamie"), nil, "a 1.20.5 hello is accepted")
eq(Sync.OnMessage("ZCLEAR", "2|A|7|", "PARTY", "Jamie"), nil, "a 1.20.5 active list is accepted")
eq(Sync.OnMessage("ZCLEAR", "2|E|7", "PARTY", "Jamie"), "refresh", "a 1.20.5 handshake end commits the peer")
ok(Sync.HasCommittedPeer(), "the 1.20.5 partner is linked")
local line = Sync.StatusLine(1413)
ok(line:find("synced with Jamie", 1, true), "status says synced with the partner")

-- Reload while grouped: login ping goes out, and retries continue until a reply.
grouped = true
ZC.lastScan = { mapID = 1413, syncActive = {}, syncCompleted = {}, activeLog = {} }
Sync.peers = {}
Sync.queue = {}
outbound = {}
handlers.OnEvent(nil, "PLAYER_ENTERING_WORLD")
pump()
local sawPing = false
for i = 1, #outbound do
    if outbound[i].msg:sub(1, 4) == "2|P|" then sawPing = true end
end
ok(sawPing, "reload while grouped sends a ping")
NOW = NOW + 2.1
ZC.lastHeartbeatAt = 0
ZC.syncPingWait = 2
ZC:SyncTick()
pump()
local pings = 0
for i = 1, #outbound do
    if outbound[i].msg:sub(1, 4) == "2|P|" then pings = pings + 1 end
end
ok(pings >= 2, "handshake retries until the partner answers")

-- Group formed after login.
grouped = false
Sync.peers = {}
handlers.OnEvent(nil, "GROUP_ROSTER_UPDATE")
grouped = true
outbound = {}
Sync.queue = {}
handlers.OnEvent(nil, "GROUP_ROSTER_UPDATE")
pump()
local rosterPing = false
for i = 1, #outbound do
    if outbound[i].msg:sub(1, 4) == "2|P|" then rosterPing = true end
end
ok(rosterPing, "grouping after login starts the handshake")

-- Partner turned sync off.
Sync.peers = {}
Sync.partnerOff = {}
Sync.OnMessage("ZCLEAR", "2|O", "PARTY", "Jamie")
ok(Sync.StatusLine(1413):find("partner has sync off", 1, true), "status says the partner has sync off")

-- Unknown protocol.
Sync.partnerOff = {}
Sync.incompatible = {}
Sync.OnMessage("ZCLEAR", "9|P|Player-JAMIE", "PARTY", "Jamie")
ok(Sync.StatusLine(1413):find("partner needs to update ZoneClearer", 1, true), "status says the partner needs to update")

-- No reply yet.
Sync.incompatible = {}
Sync.peers = {}
ok(Sync.StatusLine(1413):find("waiting for the partner's reply", 1, true), "status says it is waiting for the partner's reply")

-- Time estimate uses the remaining route, and grammar is correct.
local route = {}
for i = 1, 29 do
    route[i] = { x = 40 + i, y = 30, distYards = 400, mapID = 1413 }
end
local scan = { mapID = 1413, stats = { questsDone = 4, questsTotal = 27 } }
ZoneClearerDB.zonePaceByMap = { ["1413"] = { samples = 20, seconds = 20 } }
local eta = ZC.Polish:EtaText(route, scan)
ok(eta and not eta:find("1 minutes", 1, true), "the estimate does not say 1 minutes")
ok(eta and eta:find("minutes left", 1, true), "a long Barrens route is more than one minute")
eq(ZC.Polish:FormatEta(1), "About 1 minute left to clear this zone", "one minute is singular")
ok(ZC.Polish:FormatEta(75):find("1 hour", 1, true), "more than 60 minutes is shown in hours")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.10", 1, true), "TOC version is 1.20.10")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.20.10", 1, true), "CHANGELOG has a 1.20.10 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("party_sync_handshake_1207_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
