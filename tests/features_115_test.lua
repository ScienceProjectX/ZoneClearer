-- v1.15.0 tour, trainer hint, pace, alts, pins, and keybind hooks.
-- Run from the repo root: lua5.1 tests/features_115_test.lua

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

ZoneClearerDB = { tourDone = false, seenTips = {}, celebrateZone = true, showPins = true }
ZoneClearerAccount = { chars = {} }
function GetTime() return 100 end
function UnitName() return "Altone" end
DEFAULT_CHAT_FRAME = { AddMessage = function() end }

local ZC = {}
assert(loadfile("ZoneClearer/TrainersData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Polish.lua"))("ZoneClearer", ZC)
local P = ZC.Polish

ZC.TrainersData.CanTrainNow = function(_, entry) return entry and entry.profession == "First Aid" end
local hint = P:TrainerHint({
    trainersList = {
        { entry = { profession = "First Aid" } },
        { entry = { profession = "First Aid" } },
        { entry = { profession = "Cooking" } },
    },
})
eq(hint, "2 new First Aid ranks in town", "trainer hint counts learnable ranks")

P:NotePace({ mapID = 1413 }, { {}, {}, {} })
ZoneClearerDB.zonePaceByMap["1413"].samples = 2
ZoneClearerDB.zonePaceByMap["1413"].seconds = 120
local eta = P:EtaText({ {}, {}, {}, {} }, { mapID = 1413, stats = { questsDone = 1, questsTotal = 10 } })
ok(eta and eta:find("minutes left", 1, true), "pace estimate uses finished stops")

P:RememberAlt({ mapID = 1413, zoneName = "The Barrens", stats = { questsTotal = 10, questsDone = 4, secretsTotal = 2, secretsDone = 1 } })
local lines = P:AltLines()
ok(table.concat(lines, "\n"):find("Altone", 1, true), "account view lists the current character")

P:MaybeTip("party", "party tip")
eq(ZoneClearerDB.seenTips.party, true, "just-in-time tip is remembered")

local polish = assert(io.open("ZoneClearer/Polish.lua", "r")):read("*a")
ok(polish:find("ShowTour", 1, true), "first-run tour exists")
ok(polish:find("MakeResizable", 1, true), "windows can be resized")
ok(polish:find("ToggleMinimapMenu", 1, true), "minimap quick menu exists")
ok(polish:find("ShowPins", 1, true), "route pins can be shown")
ok(polish:find("Celebrate", 1, true), "zone cleared notice exists")

local bindings = assert(io.open("ZoneClearer/Bindings.xml", "r")):read("*a")
ok(bindings:find("ZONECLEARER_NEXT", 1, true), "Next Stop keybind exists")
ok(bindings:find("ZONECLEARER_SKIP", 1, true), "Skip keybind exists")

local core = assert(io.open("ZoneClearer/Core.lua", "r")):read("*a")
ok(core:find("/zc help shows this list again", 1, true), "help text is written in plain words")
local ui = assert(io.open("ZoneClearer/UI.lua", "r")):read("*a")
ok(ui:find("Advanced", 1, true), "settings split into Basic and Advanced")
ok(ui:find("quick settings", 1, true), "minimap right-click opens quick settings")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.18", 1, true), "TOC version is 1.15.18")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.0", 1, true), "CHANGELOG has a 1.15.0 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("features_115_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
