-- v1.15.1 indoor exit guidance.
-- Run from the repo root: lua5.1 tests/features_1151_test.lua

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

local ZC = {}
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Exits.lua"))("ZoneClearer", ZC)
local Exits = ZC.Exits

local mordo = { id = "mordo", name = "Undertaker Mordo", kind = "PICKUP", x = 30.2, y = 71.7, mapID = 1420 }

IsIndoors = function() return true end
local guided, hint = Exits:Guide(mordo, 1420, 30.2, 71.4)
eq(guided.kind, "EXIT", "Deathknell crypt sends the arrow to the exit")
eq(guided.name, "Crypt exit", "Deathknell exit is named")
eq(hint, nil, "known crypt exit needs no fallback hint")
ok(guided.y > mordo.y or guided.x ~= mordo.x, "crypt exit is the doorway, not Mordo")

IsIndoors = function() return false end
local outside = Exits:Guide(mordo, 1420, 30.2, 72.3)
eq(outside.id, "mordo", "once outside, the arrow returns to the quest giver")

IsIndoors = function() return true end
local unknown, unknownHint = Exits:Guide(mordo, 1413, 40.0, 40.0)
eq(unknown.id, "mordo", "unknown indoor spot keeps the real stop")
eq(unknownHint, "indoors, find the exit", "unknown indoor spot shows the tracker hint")

local mcbride = { id = "mcbride", name = "Marshal McBride", x = 48.9, y = 41.6, mapID = 1429 }
local stay = Exits:Guide(mcbride, 1429, 48.6, 41.6)
eq(stay.id, "mcbride", "a stop inside the same building stays the arrow target")

local names = {}
for i = 1, #Exits.SPOTS do names[Exits.SPOTS[i].id] = true end
ok(names.deathknell_crypt, "Deathknell crypt has exit data")
ok(names.northshire_abbey, "Northshire Abbey has exit data")
ok(names.anvilmar, "Anvilmar has exit data")
ok(names.aldrassil, "Aldrassil has exit data")
ok(names.valley_of_trials_hut, "Valley of Trials has exit data")
ok(names.camp_narache, "Camp Narache has exit data")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.1", 1, true), "TOC version is 1.15.1")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.1", 1, true), "CHANGELOG has a 1.15.1 section")
ok(changelog:find("ellipsis", 1, true), "changelog mentions ellipsis for narrow windows")
local ui = assert(io.open("ZoneClearer/UI.lua", "r")):read("*a")
ok(ui:find("FitTrackerWidth", 1, true), "tracker reflows when the window width changes")
ok(ui:find("FitChecklistWidth", 1, true), "checklist reflows when the window width changes")
local polish = assert(io.open("ZoneClearer/Polish.lua", "r")):read("*a")
ok(polish:find("SetResizeBounds", 1, true) and polish:find("SetMinResize", 1, true), "resize uses bounds with a guarded fallback")
ok(polish:find("340, 240", 1, true), "tracker minimum size keeps the header buttons inside")
ok(ui:find("Show Advanced", 1, true), "settings toggle is labeled Show Advanced")
ok(ui:find("TOPRIGHT", 1, true) and ui:find("panel.advBtn", 1, true), "settings toggle is pinned beside the title")
ok(ui:find("advHeader", 1, true), "advanced settings have their own heading")
ok(ui:find("ZoneClearerOptionsScroll", 1, true), "settings rows can scroll")
ok(changelog:find("Show Advanced", 1, true), "changelog mentions the settings toggle fix")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")
local core = assert(io.open("ZoneClearer/Core.lua", "r")):read("*a")
ok(core:find("Loaded v", 1, true) and core:find("GetAddonVersion", 1, true), "Loaded message still reads the TOC version")

print(string.format("features_1151_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
