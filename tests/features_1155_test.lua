-- v1.15.5 indoor stops, Deathknell arrival, facing fallback, and wrong-level hint.
-- Run from the repo root: lua5.1 tests/features_1155_test.lua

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

C_Map = {
    GetMapWorldSize = function(mapID)
        if mapID == 1420 then return 4518.75, 3012.5 end
        if mapID == 1429 then return 3470.83, 2314.58 end
        return 3500, 2333
    end,
}

local ZC = {}
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Exits.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Arrow.lua"))("ZoneClearer", ZC)
local Exits = ZC.Exits
local Arrow = ZC.Arrow

local mordo = { id = "mordo", name = "Undertaker Mordo", kind = "PICKUP", x = 30.2, y = 71.7, mapID = 1420 }
local sarvis = { id = "sarvis", name = "Shadow Priest Sarvis", kind = "TURNIN", x = 30.8, y = 66.2, mapID = 1420 }
local mcbride = { id = "mcbride", name = "Marshal McBride", kind = "PICKUP", x = 48.9, y = 41.6, mapID = 1429 }
local farley = { id = "farley", name = "Innkeeper Farley", kind = "TURNIN", x = 43.8, y = 65.8, mapID = 1429 }
local nearbyUnknown = { id = "nearby", name = "Nearby stop", kind = "PICKUP", x = 44.3, y = 65.8, mapID = 1429 }
local farOutdoor = { id = "far", name = "Far stop", kind = "PICKUP", x = 48.0, y = 42.0, mapID = 1429 }

-- Deathknell: spawn inside the crypt, Mordo outside.
IsIndoors = function() return true end
local spawnGuide = Exits:Guide(mordo, 1420, 30.0, 72.2)
eq(spawnGuide.kind, "EXIT", "Deathknell spawn still leads to the crypt exit")
eq(spawnGuide.exitStop, true, "Deathknell spawn uses an exit stop")
ok(spawnGuide.y < 72.0, "crypt exit sits at the doorway, not the spawn")
local spawnToExit = ZC.Router:DistanceYards(1420, 30.0, 72.2, spawnGuide.x, spawnGuide.y)
ok(spawnToExit > 8, "spawn is not already standing on the exit")
eq(Arrow:IsInsideObjectiveArea(spawnGuide, 1420, 30.0, 72.2), false, "exit stop does not show the arrival mark indoors")

-- (a) same building: innkeeper, quest giver, turn-in.
local sameInn = Exits:Guide(farley, 1429, 43.8, 65.8)
eq(sameInn.id, "farley", "same-inn innkeeper stays the arrow target")
eq(sameInn.sameBuildingIndoor, true, "same-inn stop is marked as the same building")
eq(sameInn.exitStop, nil, "same-inn stop does not route to the exit")
eq(Arrow:IsInsideObjectiveArea(sameInn, 1429, 43.8, 65.8), true, "same-building stop can show the arrival mark")

local sameAbbey = Exits:Guide(mcbride, 1429, 48.6, 41.6)
eq(sameAbbey.id, "mcbride", "same-abbey quest giver stays the arrow target")
eq(sameAbbey.sameBuildingIndoor, true, "same-abbey stop is marked as the same building")

local sameChapel = Exits:Guide(sarvis, 1420, 30.8, 66.2)
eq(sameChapel.id, "sarvis", "same-chapel turn-in stays the arrow target")

-- (b) player outside, stop inside.
IsIndoors = function() return false end
local fromOutside = Exits:Guide(mcbride, 1429, 48.2, 43.0)
eq(fromOutside.id, "mcbride", "outdoor player keeps the indoor stop")
eq(fromOutside.exitStop, nil, "outdoor player is not sent to an exit")

-- (c) player in one building, stop in another.
IsIndoors = function() return true end
local otherBuilding = Exits:Guide(sarvis, 1420, 30.0, 72.2)
eq(otherBuilding.kind, "EXIT", "crypt to chapel routes to the crypt exit first")
eq(otherBuilding.realStopID, "sarvis", "exit stop remembers the chapel turn-in")

-- (d) nearby stop that is not a known indoor or outdoor point.
local unknownNear = Exits:Guide(nearbyUnknown, 1429, 43.8, 65.8)
eq(unknownNear.id, "nearby", "unknown nearby stop stays the arrow target")
eq(unknownNear.keepArrowIndoors, true, "unknown nearby stop keeps the directional arrow")
eq(unknownNear.exitStop, nil, "unknown nearby stop does not force the exit")
eq(Arrow:IsInsideObjectiveArea(unknownNear, 1429, 43.8, 65.8), false, "unknown nearby stop does not hide the arrow with the arrival mark")

-- Far outdoor stop from inside the inn still uses the exit.
local leaveInn = Exits:Guide(farOutdoor, 1429, 43.8, 65.8)
eq(leaveInn.kind, "EXIT", "a far outdoor stop still leads to the inn exit")

-- Facing fallback text lives on the arrow box.
local arrowSrc = assert(io.open("ZoneClearer/Arrow.lua", "r")):read("*a")
ok(arrowSrc:find("Indoors: find the exit", 1, true), "missing facing uses the find-the-exit line")
ok(arrowSrc:find("ReadPlayerFacing", 1, true), "arrow reads facing through a guarded helper")

-- Wrong-level hint.
local clock = 100
function GetTime() return clock end
local shown = false
local height = 78
Arrow.frame = {
    SetHeight = function(_, h) height = h end,
}
Arrow.hintText = {}
Arrow.distText = {}
Arrow.wrongLevelText = {
    text = "",
    shown = false,
    SetText = function(self, t) self.text = t end,
    Show = function(self) self.shown = true; shown = true end,
    Hide = function(self) self.shown = false; shown = false end,
    IsShown = function(self) return self.shown end,
    ClearAllPoints = function() end,
    SetPoint = function() end,
}
Arrow.indoorText = {
    shown = false,
    IsShown = function(self) return self.shown end,
    SetText = function() end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
    ClearAllPoints = function() end,
    SetPoint = function() end,
}
Arrow.LayoutLines = function(self)
    local h = 78
    if self.wrongLevelText and self.wrongLevelText:IsShown() then h = h + 14 end
    if self.frame then self.frame:SetHeight(h) end
end

local pickup = { id = "npc1", kind = "PICKUP", x = 40, y = 40, mapID = 1429 }
Arrow.currentStop = pickup
IsIndoors = function() return false end
Arrow:ResetWrongLevelHint()
clock = 100
Arrow:UpdateWrongLevelHint(pickup, true, 10)
eq(Arrow.wrongLevelText:IsShown(), false, "wrong-level hint stays hidden outdoors before lingering")
for i = 1, 8 do
    clock = clock + 1
    Arrow:UpdateWrongLevelHint(pickup, true, 10)
end
eq(Arrow.wrongLevelText:IsShown(), false, "outdoors the hint stays hidden before about 15 seconds")
for i = 1, 8 do
    clock = clock + 1
    Arrow:UpdateWrongLevelHint(pickup, true, 10)
end
eq(Arrow.wrongLevelText:IsShown(), true, "outdoors the hint appears after lingering about 15 seconds")
ok(Arrow.wrongLevelText.text:find("Not here? Check above or below you.", 1, true), "wrong-level hint uses the short line")
eq(height, 92, "arrow box grows to fit the wrong-level line")

clock = clock + 1
Arrow:UpdateWrongLevelHint(pickup, false, 50)
eq(Arrow.wrongLevelText:IsShown(), false, "leaving the radius clears the wrong-level hint")

Arrow:ResetWrongLevelHint()
clock = 200
Arrow:UpdateWrongLevelHint(pickup, true, 10)
UnitAffectingCombat = function() return true end
for i = 1, 10 do
    clock = clock + 1
    Arrow:UpdateWrongLevelHint(pickup, true, 10)
end
eq(Arrow.wrongLevelText:IsShown(), false, "combat pauses and hides the wrong-level hint")
UnitAffectingCombat = function() return false end
eq(Arrow.wrongLevelElapsed < 15, true, "combat pause does not count toward the linger time")

QuestFrame = { IsShown = function() return true end }
clock = clock + 1
Arrow:UpdateWrongLevelHint(pickup, true, 10)
eq(Arrow.wrongLevelText:IsShown(), false, "an open quest window hides the wrong-level hint")
QuestFrame = { IsShown = function() return false end }

local area = { id = "kill1", kind = "OBJECTIVE", x = 40, y = 40, mapID = 1429, areaPoints = { { 40, 40 }, { 41, 41 } } }
Arrow:ResetWrongLevelHint()
clock = 300
for i = 1, 10 do
    clock = clock + 1
    Arrow:UpdateWrongLevelHint(area, true, 10)
end
eq(Arrow.wrongLevelText:IsShown(), false, "kill and gather areas stay hidden outdoors before lingering")

Arrow.indoorText.shown = true
Arrow:ResetWrongLevelHint()
clock = 400
for i = 1, 10 do
    clock = clock + 1
    Arrow:UpdateWrongLevelHint(pickup, true, 10)
end
eq(Arrow.wrongLevelText:IsShown(), false, "wrong-level hint stays off while the indoor exit hint is showing")
Arrow.indoorText.shown = false

local exitStop = { id = "exit:goldshire_inn", kind = "EXIT", exitStop = true, x = 43.2, y = 65.7, mapID = 1429 }
Arrow:ResetWrongLevelHint()
clock = 500
for i = 1, 10 do
    clock = clock + 1
    Arrow:UpdateWrongLevelHint(exitStop, false, 10)
end
eq(Arrow.wrongLevelText:IsShown(), false, "exit stops do not show the wrong-level hint")

ok(arrowSrc:find("Not here? Check above or below you.", 1, true), "arrow box contains the wrong-level line")
ok(arrowSrc:find("wrongShown", 1, true), "arrow box height includes the wrong-level line")
ok(arrowSrc:find("UnitOnTaxi", 1, true), "wrong-level timer pauses on a flight path")
ok(arrowSrc:find("ClassTrainerFrame", 1, true), "wrong-level timer pauses for a trainer window")
ok(arrowSrc:find("BankFrame", 1, true), "wrong-level timer pauses for a bank window")
ok(arrowSrc:find("GossipFrame", 1, true), "wrong-level timer pauses for a gossip window")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.5", 1, true), "CHANGELOG has a 1.15.5 section")
ok(changelog:find("check above or below you", 1, true), "changelog mentions the wrong-level hint")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")
local core = assert(io.open("ZoneClearer/Core.lua", "r")):read("*a")
ok(core:find("Loaded v", 1, true) and core:find("GetAddonVersion", 1, true), "Loaded message still reads the TOC version")

print(string.format("features_1155_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
