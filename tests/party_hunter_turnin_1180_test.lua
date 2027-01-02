-- v1.18.0 party objective progress, hunter supplies, and turn-in batching.
-- Run from the repo root: lua5.1 tests/party_hunter_turnin_1180_test.lua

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

function GetTime() return 10 end
function IsInRaid() return false end
function IsInGroup() return true end
function GetNumSubgroupMembers() return 1 end
function UnitName(unit)
    if unit == "player" then return "Stellar" end
    if unit == "party1" then return "Bramble" end
end
function UnitGUID(unit)
    if unit == "player" then return "Player-SELF" end
    if unit == "party1" then return "Player-BRAMBLE" end
end
function UnitExists(unit) return unit == "player" or unit == "party1" end
function UnitClass() return "Hunter", "HUNTER" end
function Ambiguate(name) return name end
function GetInventoryItemCount(_, slot)
    if slot == 0 then return 120 end
    return 0
end

ZoneClearerDB = { syncGroup = true, showPeerProgress = true, hunterSupplies = true, ammoThreshold = 400 }
local chat = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) chat[#chat + 1] = msg end }

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/HunterSupplies.lua"))("ZoneClearer", ZC)
function ZC:Print(msg) chat[#chat + 1] = msg end

local Sync = ZC.Sync
Sync.peers = {
    Bramble = {
        zone = 1413,
        hasProgress = true,
        progress = { [857] = { { index = 1, numFulfilled = 6, numRequired = 8, type = "item" } } },
    },
}
Sync.myProgress = { [857] = { { index = 1, numFulfilled = 4, numRequired = 8, type = "item" } } }

local shared = Sync.FormatSharedProgress(857)
ok(shared and shared:find("4/8", 1, true), "own count is shown")
ok(shared and shared:find("Bramble 6/8", 1, true), "peer count is shown beside yours")
ZoneClearerDB.showPeerProgress = false
eq(Sync.FormatSharedProgress(857), nil, "option hides party objective progress")
ZoneClearerDB.showPeerProgress = true
Sync.peers.Bramble.hasProgress = false
local older = Sync.FormatSharedProgress(857)
ok(older and older:find("4/8", 1, true), "older peer without counts still shows your count")
ok(not (older and older:find("Bramble", 1, true)), "older peer without counts is left off")

local Router = ZC.Router
local route = {
    { id = "t1", kind = "TURNIN", x = 50.0, y = 50.0, npcID = 10 },
    { id = "o1", kind = "OBJECTIVE", x = 70.0, y = 70.0 },
    { id = "t2", kind = "TURNIN", x = 50.2, y = 50.1, npcID = 11 },
    { id = "t3", kind = "TURNIN", x = 80.0, y = 80.0, npcID = 12 },
}
local batched = Router:BatchTurnIns(1413, route, nil)
eq(batched[1].id, "t1", "first nearby turn-in stays first")
eq(batched[2].id, "t2", "turn-in within 60 yards is pulled up beside the first")
eq(batched[3].id, "o1", "field work waits until the hub turn-ins are together")
eq(batched[4].id, "t3", "a distant turn-in stays later")
eq(batched[1].batchCount, 2, "batched turn-ins are marked as a group")

local Hunter = ZC.HunterSupplies
eq(Hunter:Threshold(), 400, "ammo threshold defaults to 400")
ok(Hunter:SetThreshold(250), "ammo threshold can be changed")
eq(Hunter:Threshold(), 250, "changed threshold is kept")
Hunter:SetThreshold(400)
local ammo = Hunter:AmmoCount()
eq(ammo, 120, "ammo slot count is read")
local low = Hunter:NeedsSupplies()
ok(low, "ammo below the threshold counts as low")
local food, state = Hunter:PetFoodCount()
eq(state, "skipped", "pet food check is skipped when diet lookup is unavailable")

ZC.QuestData = {
    GetEntityCoordInMap = function(_, _, npcID)
        if npcID == 99 then return 50.0, 50.0 end
    end,
}
_G.NpcDB = {
    GetAllIds = function() return { 99 } end,
    Get = function(id, key)
        if id ~= 99 then return nil end
        if key == "name" then return "Fletcher" end
        if key == "subName" then return "Bowyer" end
    end,
}
local vendor = Hunter:NearestVendor(1413, 50, 50, true, false)
ok(vendor and vendor.npcID == 99, "nearest ammo vendor is found")
local reminded = Hunter:MaybeRemind(1413, {
    { id = "o1", kind = "OBJECTIVE", x = 80, y = 80 },
}, 50.1, 50.1)
eq(reminded[1].kind, "SUPPLY", "leaving town inserts an optional vendor stop")
eq(#chat > 0, true, "hunter reminder prints once")
local again = Hunter:MaybeRemind(1413, {
    { id = "o1", kind = "OBJECTIVE", x = 80, y = 80 },
}, 50.1, 50.1)
eq(again[1].kind, "SUPPLY", "vendor stop stays while supplies are low")
local notices = 0
for i = 1, #chat do
    if tostring(chat[i]):find("Hunter supplies", 1, true) then notices = notices + 1 end
end
eq(notices, 1, "hunter heads-up is printed only once for that town")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc")):read("*a")
ok(toc:find("## Version: 1.20.10", 1, true), "TOC version is 1.20.10")
ok(toc:find("HunterSupplies.lua", 1, true), "TOC loads HunterSupplies.lua")
local changelog = assert(io.open("CHANGELOG.md")):read("*a")
ok(changelog:find("## v1.18.0", 1, true), "CHANGELOG has a 1.18.0 section")
ok(not changelog:match("## v1%.18%.0.-\n## v"):find("`", 1, true), "1.18.0 notes have no backticks")
local ui = assert(io.open("ZoneClearer/UI.lua")):read("*a")
ok(ui:find("Show party objective progress", 1, true), "options include party objective progress")
ok(ui:find("Hunter supplies reminder", 1, true), "options include the hunter reminder")

print(string.format("party_hunter_turnin_1180_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
