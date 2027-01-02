-- v1.15.4 saved pace, nearly-done text, and rough estimates.
-- Run from the repo root: lua5.1 tests/features_1152_test.lua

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

ZoneClearerDB = { zonePaceByMap = {} }
local clock = 1000
function time() return clock end

local ZC = {}
assert(loadfile("ZoneClearer/Polish.lua"))("ZoneClearer", ZC)
local P = ZC.Polish

local scan = { mapID = 1413, stats = { questsDone = 10, questsTotal = 95, secretsDone = 0, secretsTotal = 0, recipesDone = 0, recipesTotal = 0, petsDone = 0, petsTotal = 0 } }
P:NotePace(scan, { { distYards = 40, x = 10, y = 10 }, { distYards = 80, x = 12, y = 11 }, { distYards = 90, x = 14, y = 12 }, { distYards = 20, x = 15, y = 12 } })
clock = 1120
P:NotePace(scan, { { distYards = 30, x = 12, y = 11 }, { distYards = 70, x = 14, y = 12 }, { distYards = 20, x = 15, y = 12 } })
eq(ZoneClearerDB.zonePaceByMap["1413"].samples, 1, "finished stops are saved for the zone")
ok((ZoneClearerDB.zonePaceByMap["1413"].seconds or 0) >= 100, "pace time is saved across the session")

local saved = ZoneClearerDB.zonePaceByMap["1413"]
ZoneClearerDB.zonePaceByMap = { ["1413"] = saved }
local eta = P:EtaText({ { distYards = 30 }, { distYards = 70 }, { distYards = 20 }, { distYards = 10 } }, scan)
ok(eta and eta:find("minutes left", 1, true), "saved pace still estimates after a reload")

local nearly = P:EtaText({ {}, {} }, { mapID = 1413, stats = { questsDone = 93, questsTotal = 95 } })
eq(nearly, "almost done, 2 stops left", "a nearly finished zone shows stops left")

ZoneClearerDB.zonePaceByMap = {}
local rough = P:EtaText({ { distYards = 200 }, { distYards = 180 }, { distYards = 160 }, { distYards = 140 } }, scan)
ok(rough and rough:find("minutes left", 1, true), "missing pace data still shows a route estimate")
eq(rough and rough:find("still learning", 1, true), nil, "rough estimate replaces the still-learning line")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.10", 1, true), "TOC version is 1.20.10")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.4", 1, true), "CHANGELOG has a 1.15.4 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")
local core = assert(io.open("ZoneClearer/Core.lua", "r")):read("*a")
ok(core:find("Loaded v", 1, true) and core:find("GetAddonVersion", 1, true), "Loaded message still reads the TOC version")

print(string.format("features_1152_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
