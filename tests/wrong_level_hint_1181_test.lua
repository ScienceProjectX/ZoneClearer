-- v1.20.9 wrong-level hint only when it can help.
-- Run from the repo root: lua5.1 tests/wrong_level_hint_1181_test.lua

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

local clock = 10
function GetTime() return clock end
IsIndoors = function() return false end

local ZC = {}
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Exits.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Arrow.lua"))("ZoneClearer", ZC)
local Arrow = ZC.Arrow

Arrow.wrongLevelText = {
    text = "",
    shown = false,
    SetText = function(self, t) self.text = t end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
    IsShown = function(self) return self.shown end,
}
Arrow.LayoutLines = function() end
Arrow.indoorText = { IsShown = function() return false end }

local helbrim = { id = "helbrim", kind = "PICKUP", name = "Apothecary Helbrim", x = 51.5, y = 30.2, mapID = 1413 }
Arrow.currentStop = helbrim

local function linger(stop, seconds)
    Arrow:ResetWrongLevelHint()
    clock = clock + 1
    Arrow:UpdateWrongLevelHint(stop, true, 13)
    for _ = 1, seconds do
        clock = clock + 1
        Arrow:UpdateWrongLevelHint(stop, true, 13)
    end
end

linger(helbrim, 8)
eq(Arrow.wrongLevelText:IsShown(), false, "outdoors in the open the hint stays hidden")

IsIndoors = function() return true end
linger(helbrim, 8)
eq(Arrow.wrongLevelText:IsShown(), true, "indoors the hint is shown")
ok(Arrow.wrongLevelText.text:find("Not here? Check above or below you.", 1, true), "indoor hint uses the usual line")

IsIndoors = function() return false end
linger(helbrim, 16)
eq(Arrow.wrongLevelText:IsShown(), true, "lingering in the area shows the hint")

local city = { id = "city", kind = "PICKUP", name = "Tower guard", x = 50, y = 50, mapID = 1454 }
linger(city, 8)
eq(Arrow.wrongLevelText:IsShown(), true, "a multi-level city stop shows the hint")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
local changelog = assert(io.open("CHANGELOG.md")):read("*a")
ok(changelog:find("## v1.20.11", 1, true), "CHANGELOG has a 1.20.11 section")
ok(not changelog:match("## v1%.18%.1.-\n## v"):find("`", 1, true), "1.20.9 notes have no backticks")

print(string.format("wrong_level_hint_1181_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
