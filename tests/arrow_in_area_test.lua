-- Mocked Lua tests for v1.7.22 in-area detection.
-- Run from the repo root: lua5.1 tests/arrow_in_area_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

-- Forever Mulgore is 6154 x 4102 yards.
C_Map = {
    GetMapWorldSize = function(mapID)
        if mapID == 1412 then return 6154, 4102 end
        return 3500, 2333
    end,
}

local ZC = {}
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Arrow.lua"))("ZoneClearer", ZC)

local Arrow = ZC.Arrow
local MAP = 1412

local function MinSpawnDist(px, py, points)
    local best = math.huge
    for i = 1, #points do
        local d = ZC.Router:DistanceYards(MAP, px, py, points[i][1], points[i][2])
        if d < best then best = d end
    end
    return best
end

local function Inside(stop, px, py, curMap)
    return Arrow:IsInsideObjectiveArea(stop, curMap or MAP, px, py)
end

-- Single-point stops keep the 35-yard radius.
local single = { kind = "OBJECTIVE", mapID = MAP, x = 36.5, y = 26.7 }
local nearSingleY = 26.7 + (20 / 41.02)
local farSingleY = 26.7 + (50 / 41.02)
eq(Inside(single, 36.5, 26.7), true, "single-point stop is in area at the stop")
eq(Inside(single, 36.5, nearSingleY), true, "single-point stop is in area within 35 yards")
eq(Inside(single, 36.5, farSingleY), false, "single-point stop is outside area past 35 yards")

-- Books and secrets have no spawn cluster and keep the same 35-yard check.
local book = { kind = "BOOK", mapID = MAP, x = 40.0, y = 40.0 }
eq(Inside(book, 40.0, 40.0 + (20 / 41.02)), true, "book stop is in area within 35 yards")
eq(Inside(book, 40.0, 40.0 + (50 / 41.02)), false, "book stop is outside area past 35 yards")

-- Wide drop area: four corners far enough apart that the center is more than
-- 45 yards from every spawn, but still inside the spawn boundary.
local wide = {
    { 40.0, 40.0 },
    { 52.0, 40.0 },
    { 52.0, 52.0 },
    { 40.0, 52.0 },
}
local wideStop = {
    kind = "OBJECTIVE",
    mapID = MAP,
    x = 40.0,
    y = 40.0,
    areaPoints = wide,
}
eq(MinSpawnDist(46.0, 46.0, wide) > 45, true, "wide-area center is farther than 45 yards from every spawn")
eq(Inside(wideStop, 46.0, 46.0), true, "player inside a wide drop area is in area")
eq(Inside(wideStop, 40.2, 40.2), true, "player within 45 yards of a spawn is in area")
eq(Inside(wideStop, 30.0, 46.0), false, "player outside the wide drop area is not in area")
eq(Inside(wideStop, 46.0, 46.0, 1456), false, "player on another map is not in area")

-- Forever Flatland Prowler spawns for The Hunter's Way / Flatland Prowler Claw.
local prowler = {
    { 51.81, 22.55 },
    { 51.09, 20.42 },
    { 51.05, 22.35 },
    { 51.59, 23.52 },
    { 51.59, 20.81 },
    { 49.78, 36.87 },
    { 50.84, 23.17 },
    { 50.83, 34.65 },
    { 44.57, 41.06 },
    { 50.31, 34.18 },
    { 53.19, 41.70 },
    { 55.89, 38.04 },
    { 45.49, 36.11 },
    { 45.68, 36.34 },
    { 53.15, 32.46 },
    { 53.50, 33.74 },
    { 53.56, 30.94 },
    { 52.92, 31.82 },
    { 54.02, 31.44 },
    { 57.00, 36.99 },
    { 54.02, 32.33 },
    { 56.82, 32.86 },
    { 52.92, 40.27 },
    { 52.50, 33.84 },
    { 54.75, 37.88 },
    { 54.05, 41.85 },
    { 43.26, 27.70 },
    { 50.08, 30.17 },
    { 38.81, 26.20 },
    { 49.28, 26.32 },
    { 43.86, 22.32 },
    { 46.52, 34.14 },
    { 51.55, 26.48 },
    { 45.63, 27.76 },
    { 58.82, 33.50 },
    { 55.23, 28.93 },
    { 54.67, 29.14 },
    { 54.11, 28.80 },
    { 43.15, 28.52 },
    { 44.35, 26.39 },
    { 49.01, 23.97 },
    { 59.03, 32.81 },
    { 54.11, 35.10 },
    { 49.60, 33.48 },
    { 44.29, 24.75 },
    { 46.72, 24.00 },
    { 49.67, 23.22 },
    { 33.96, 28.99 },
    { 47.47, 24.63 },
    { 47.80, 23.87 },
    { 47.34, 34.59 },
    { 43.56, 22.58 },
    { 38.47, 28.21 },
    { 44.60, 27.15 },
    { 39.40, 20.88 },
    { 46.60, 20.30 },
    { 48.00, 21.60 },
    { 47.84, 22.73 },
    { 45.80, 23.04 },
    { 52.42, 27.22 },
    { 43.15, 28.68 },
    { 47.75, 20.58 },
    { 36.53, 26.68 },
    { 44.26, 25.74 },
    { 42.08, 27.59 },
    { 42.47, 19.27 },
    { 40.20, 22.42 },
    { 48.56, 28.22 },
    { 44.70, 24.63 },
    { 52.36, 29.45 },
    { 54.47, 28.07 },
    { 41.75, 21.37 },
    { 49.35, 31.97 },
    { 47.46, 30.07 },
    { 44.93, 23.17 },
    { 43.79, 26.25 },
    { 47.01, 25.91 },
    { 58.41, 33.83 },
    { 51.98, 29.03 },
    { 51.86, 30.32 },
    { 59.43, 61.95 },
    { 38.22, 27.29 },
    { 43.95, 28.98 },
    { 53.16, 28.53 },
    { 51.08, 33.13 },
    { 46.90, 37.22 },
    { 51.53, 34.43 },
    { 44.00, 22.51 },
    { 51.92, 31.26 },
    { 50.85, 31.80 },
    { 50.40, 27.82 },
    { 44.18, 20.38 },
    { 54.62, 33.80 },
    { 42.62, 29.21 },
    { 38.35, 23.16 },
    { 42.22, 29.65 },
    { 53.65, 33.06 },
    { 47.70, 28.67 },
    { 42.58, 22.46 },
    { 47.06, 27.27 },
    { 44.09, 23.54 },
    { 51.62, 31.29 },
    { 50.34, 23.16 },
}
local prowlerStop = {
    kind = "OBJECTIVE",
    mapID = MAP,
    x = 36.5,
    y = 26.7,
    areaPoints = prowler,
}
-- About 85 yards south of the stop at (36.5, 26.7), still inside the spawn hull.
local insideX, insideY = 36.53, 26.68 + (85 / 41.02)
eq(MinSpawnDist(insideX, insideY, prowler) > 45, true, "Flatland Prowler interior is farther than 45 yards from every spawn")
eq(ZC.Router:DistanceYards(MAP, insideX, insideY, 36.5, 26.7) > 80, true, "Flatland Prowler interior is about 85 yards from the stop")
eq(Inside(prowlerStop, insideX, insideY), true, "player inside the Flatland Prowler drop area is in area")
eq(Inside(prowlerStop, 30.0, 26.68), false, "player outside the Flatland Prowler drop area is not in area")
eq(Inside(prowlerStop, 36.53, 26.68), true, "player standing on a Flatland Prowler spawn is in area")

print(string.format("arrow_in_area_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
