-- v1.13.0 skip, hide reasons, hub routing, bank run, overview cache, party skip, and combat hold.
-- Run from the repo root: lua5.1 tests/features_113_test.lua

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

ZoneClearerDB = {
    ignoredStops = {},
    hubRouting = true,
    quietCombat = true,
    followMyRoute = true,
    sharedSkip = true,
    zoneOverview = {},
    includeGroup = false,
    includeGray = true,
    includeDungeons = false,
}

local quests = {
    [101] = { name = "Need Rep", requiredMinRep = { 529, 3000 }, requiredLevel = 1, questLevel = 10, zoneOrSort = 17 },
    [102] = { name = "Need Skill", requiredSkill = { 182, 150 }, requiredLevel = 1, questLevel = 10, zoneOrSort = 17 },
    [103] = { name = "Need Prior", preQuestGroup = { 50 }, requiredLevel = 1, questLevel = 10, zoneOrSort = 17 },
    [104] = { name = "Elite Hunt", requiredLevel = 1, questLevel = 12, zoneOrSort = 17, objectives = { { { 99 } } } },
    [50] = { name = "Prior", requiredLevel = 1, questLevel = 8 },
}
QuestDB = {
    Get = function(id, field) return quests[id] and quests[id][field] end,
}
NpcDB = {
    Get = function(id, field)
        if id == 99 and field == "rank" then return 1 end
    end,
}

C_Reputation = { GetFactionDataByID = function() return { currentStanding = 100 } end }
C_SkillInfo = {
    GetSkillLineInfoByID = function(id)
        if id == 182 then return { rank = 50, skillID = 182 } end
    end,
}
function UnitLevel() return 20 end
function UnitFactionGroup() return "Horde" end
function UnitRace() return "Orc" end
function UnitClass() return "Warrior" end

local ZC = {}
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
local QD = ZC.QuestData

local ctx = { level = 20, raceBit = 2, classBit = 1, faction = "Horde" }
local opts = { includeGray = true, includeGroup = false, includeDungeons = false }
eq(QD:GetQuestHideReason(101, ctx, opts, {}), "reputation is too low", "low reputation is explained")
eq(QD:GetQuestHideReason(102, ctx, opts, {}), "needs Herbalism 150", "low skill is explained")
eq(QD:GetQuestHideReason(103, ctx, opts, {}), "missing prerequisite", "missing prerequisite is explained")
eq(QD:GetQuestHideReason(104, ctx, opts, {}), "group and elite quests are turned off", "elite quests stay hidden for solo routes")
opts.includeGroup = true
eq(QD:GetQuestHideReason(104, ctx, opts, {}), nil, "elite quests show when Group / Elite is on")

local tagged = QD:TagQuestStop({ id = "pickup_q104", kind = "PICKUP" }, 104)
eq(tagged.tag, "ELITE", "elite quests get an Elite tag")

ok(QD.BANK_SPOTS[1454] ~= nil, "Orgrimmar has a bank spot")

local Router = ZC.Router
Router.hubRouting = true
ZoneClearerDB.hubRouting = true
Router.flightPoints = {
    { x = 20, y = 20, known = true },
    { x = 80, y = 80, known = true },
}
local stops = {
    { id = "a", kind = "PICKUP", name = "Near first hub", x = 22, y = 21 },
    { id = "b", kind = "PICKUP", name = "Also first hub", x = 24, y = 23 },
    { id = "c", kind = "PICKUP", name = "Far hub", x = 79, y = 81 },
}
local route = Router:Solve(1413, stops, 21, 21, {}, nil, { current = 0, max = 20 })
ok(route[1] and route[2] and route[1].id ~= "c" and route[2].id ~= "c", "hub routing finishes the nearby hub before the far hub")

local Sync = ZC.Sync
ok(Sync and Sync.BroadcastSkips, "party sync can share skips")
Sync.IsEnabled = function() return true end
Sync.InPartyNotRaid = function() return true end
ZoneClearerDB.ignoredStops = { pickup_q101 = true }
Sync.queue = {}
Sync.BroadcastSkips()
ok(#Sync.queue >= 1 and Sync.queue[1].msg:find("2|K|", 1, true), "shared skip message stays on the small party prefix")
ok(#Sync.queue[1].msg <= 250, "shared skip message stays within the addon message limit")

Sync.peers = { Bob = { lastSeen = 1, zone = 1413 } }
function GetTime() return 30 end
ok(Sync.RecoverDesync(30), "stale party sync asks again")
ok(Sync.DesyncText() and Sync.DesyncText():find("Bob", 1, true), "desync text names the stale partner")
Sync.InPartyNotRaid = function() return false end
eq(Sync.RecoverDesync(40), false, "raid sync stays out of scope")

-- Core helpers without loading the full event frame.
local core = assert(io.open("ZoneClearer/Core.lua", "r")):read("*a")
ok(core:find("function ZC:CanSkipStop", 1, true), "skip guard exists")
ok(core:find("player_corpse", 1, true), "corpse stays unskippable")
ok(core:find("leaderSynth", 1, true), "party leader stops stay unskippable")
ok(core:find("RememberZoneOverview", 1, true), "zone overview is cached after a scan")
ok(core:find("quietCombat", 1, true), "quiet combat setting exists")
ok(core:find("/zc overview", 1, true), "help lists the overview command")
ok(core:find("ApiHealthLine", 1, true), "diagnostics can report Forever API reads")

local ui = assert(io.open("ZoneClearer/UI.lua", "r")):read("*a")
ok(ui:find("Skip", 1, true), "tracker and checklist expose Skip")
ok(ui:find("HIDDEN", 1, true), "checklist has a Hidden tab")
ok(ui:find("World Overview", 1, true), "overview panel exists")
ok(ui:find("[Elite]", 1, true), "stop list can show an Elite tag")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.19", 1, true), "TOC version is 1.15.19")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.14.0", 1, true), "CHANGELOG has a 1.14.0 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("features_113_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
