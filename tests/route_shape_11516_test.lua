-- Road contouring, shoreline routing, and slope avoidance on real nav data.
-- Run from the repo root: lua5.1 tests/route_shape_11516_test.lua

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

if not io.open("ZoneClearer/Nav/Nav1.lua", "r") then
    io.stderr:write("FAIL route shape test needs fetched nav data. Run bash .github/scripts/fetch-spf-nav.sh\n")
    os.exit(1)
end

local function inflate(raw)
    local inp = os.tmpname()
    local outp = os.tmpname()
    local f = assert(io.open(inp, "wb"))
    f:write(raw)
    f:close()
    os.execute(string.format("python3 -c 'import sys,zlib; sys.stdout.buffer.write(zlib.decompress(sys.stdin.buffer.read()))' < %s > %s", inp, outp))
    local o = assert(io.open(outp, "rb"))
    local data = o:read("*a")
    o:close()
    os.remove(inp)
    os.remove(outp)
    return data
end

Enum = { CompressionMethod = { Zlib = 1 } }
C_EncodingUtil = {
    DecompressString = function(raw) return inflate(raw) end,
    DecodeBase64 = function(block)
        local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        local map = {}
        for i = 1, 64 do map[alphabet:sub(i, i)] = i - 1 end
        local clean = (block or ""):gsub("[^A-Za-z0-9+/=]", "")
        local out = {}
        for i = 1, #clean, 4 do
            local a = map[clean:sub(i, i)] or 0
            local b = map[clean:sub(i + 1, i + 1)] or 0
            local cch, dch = clean:sub(i + 2, i + 2), clean:sub(i + 3, i + 3)
            local c = (cch ~= "=" and map[cch]) or 0
            local d = (dch ~= "=" and map[dch]) or 0
            local n24 = a * 262144 + b * 4096 + c * 64 + d
            out[#out + 1] = string.char(math.floor(n24 / 65536) % 256)
            if cch ~= "=" then out[#out + 1] = string.char(math.floor(n24 / 256) % 256) end
            if dch ~= "=" then out[#out + 1] = string.char(n24 % 256) end
        end
        return table.concat(out)
    end,
}

local function vec(x, y)
    return { x = x, y = y, GetXY = function(self) return self.x, self.y end }
end
function CreateVector2D(x, y) return vec(x, y) end

-- SPF Zones.lua world rects. left/right are west/east edges, top/bottom are north/south.
local ZONES = {
    [1411] = { left = -1962, right = -7250, top = 1808, bottom = -1717, continent = 1 },
    [1412] = { left = 2479, right = -3675, top = 267, bottom = -3835, continent = 1 },
    [1413] = { left = 2623, right = -7510, top = 1612, bottom = -5144, continent = 1 },
    [1442] = { left = 3246, right = -1637, top = 2917, bottom = -340, continent = 1 },
}

local function UseMap(mapID)
    local z = ZONES[mapID]
    local width, height = math.abs(z.right - z.left), math.abs(z.bottom - z.top)
    C_Map = {
        GetWorldPosFromMapPos = function(_, pos)
            local mx, my = pos:GetXY()
            return z.continent, vec(z.top - my * height, z.left - mx * width)
        end,
        GetMapPosFromWorldPos = function(_, world)
            local wx, wy = world:GetXY()
            return mapID, vec((z.left - wy) / width, (z.top - wx) / height)
        end,
        GetMapWorldSize = function() return width, height end,
    }
end

function GetTime() return os.clock() end

local ZC = {}
for _, name in ipairs({ "Nav0.lua", "Nav1.lua" }) do
    assert(loadfile("ZoneClearer/Nav/" .. name))("ZoneClearer", ZC)
end
for _, prefix in ipairs({ "Nav0_", "Nav1_" }) do
    for i = 1, 64 do
        local fn = loadfile(string.format("ZoneClearer/Nav/%s%d.lua", prefix, i))
        if fn then fn("ZoneClearer", ZC) end
    end
end
assert(loadfile("ZoneClearer/Data/RoadCells.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Floors.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)

local function roadAt(st, x, y)
    local C = st.C
    local k = math.floor(x / C) * st.ny + math.floor(y / C)
    local road = st.road[k]
    if not road then return 0 end
    local lc = (x % C) * C + (y % C)
    return road[lc] or 0
end

local function cellHeight(st, gx, gy)
    local C = st.C
    local k = math.floor(gx / C) * st.ny + math.floor(gy / C)
    local info = st.floors[k]
    if not info then return nil end
    local lc = (gx % C) * C + (gy % C)
    return ZC.Floors.Height(info, lc, 0)
end

local function findPath(mapID, x1, y1, x2, y2)
    UseMap(mapID)
    ZC.Pathfinder.pathCache = {}
    ZC.Pathfinder.knownFloor = nil
    local t0 = os.clock()
    local path = ZC.Pathfinder:FindPath(mapID, x1, y1, x2, y2, { ignoreCache = true })
    return path, os.clock() - t0
end

local function drawnWater(mapID, path)
    local wet = 0
    local pts = path.points or {}
    for i = 2, #pts do
        for s = 0, 16 do
            local t = s / 16
            local x = pts[i - 1].x + (pts[i].x - pts[i - 1].x) * t
            local y = pts[i - 1].y + (pts[i].y - pts[i - 1].y) * t
            local info = ZC.Pathfinder:DescribeCell(mapID, x, y)
            if info and info.base == 2 then wet = wet + 1 end
        end
    end
    return wet
end

local function maxSlope(path)
    local st = ZC.Pathfinder.states[path.continent or 1]
    local worst, prev = 0, nil
    for i = 1, #(path.cells or {}) do
        local c = path.cells[i]
        local h = cellHeight(st, c.x, c.y)
        if prev and h and math.abs(h - prev) <= 18 then
            local slope = math.abs(h - prev) / st.cs
            if slope > worst then worst = slope end
        end
        prev = h or prev
    end
    return worst
end

local function roadShare(path)
    return path.roadShare or ZC.Pathfinder:PathRoadShare(path) or 0
end

-- Pure direct route: no road pull and no road snap.
local function directPath(mapID, x1, y1, x2, y2)
    local snap, off = ZC.Pathfinder.ROAD_SNAP_YARDS, ZC.Pathfinder.OFFROAD
    ZC.Pathfinder.ROAD_SNAP_YARDS = 0
    ZC.Pathfinder.OFFROAD = 1
    local path = findPath(mapID, x1, y1, x2, y2)
    ZC.Pathfinder.ROAD_SNAP_YARDS = snap
    ZC.Pathfinder.OFFROAD = off
    return path
end

local ratchet, ratchetTime = findPath(1413, 57.9, 37.6, 44.6, 62.0)
ok(ratchet and not ratchet.fallback, "Ratchet road to south of Camp Taurajo uses a nav route")
ok(ratchet.cells and ratchet.cells[2] and math.max(math.abs(ratchet.cells[2].x - ratchet.cells[1].x), math.abs(ratchet.cells[2].y - ratchet.cells[1].y)) <= 2, "the long Barrens route stays on the fine grid")
local direct = directPath(1413, 57.9, 37.6, 44.6, 62.0)
ok(direct and not direct.fallback, "the pure direct Barrens route is available for comparison")
print(string.format("Ratchet to Taurajo: route %.0f yd, %.0f%% road; direct %.0f yd, %.0f%% road; %.2fs",
    ratchet.walkYards, roadShare(ratchet) * 100, direct.walkYards, roadShare(direct) * 100, ratchetTime))
ok(ratchet.walkYards <= direct.walkYards * 1.20, "following a nearby road adds no more than about 20 percent")
ok(roadShare(ratchet) >= roadShare(direct), "the finished route is at least as road-bound as the pure direct route")

local southHits, southN = 0, 0
local st = ZC.Pathfinder.states[1]
for i = 1, #ratchet.cells do
    local c = ratchet.cells[i]
    local wx = st.x0 + (c.x + 0.5) * st.cs
    local wy = st.y0 + (c.y + 0.5) * st.cs
    local z = ZONES[1413]
    local width, height = math.abs(z.right - z.left), math.abs(z.bottom - z.top)
    local my = (z.top - wx) / height * 100
    if my >= 54 and my <= 59 then
        southN = southN + 1
        if roadAt(st, c.x, c.y) >= 0.20 then southHits = southHits + 1 end
    end
end
ok(southN > 8 and southHits / southN >= 0.45, string.format("the stretch through Camp Taurajo follows the road (%.2f)", southN > 0 and southHits / southN or 0))

local cross = findPath(1413, 51.9, 29.8, 62.6, 37.4)
ok(cross and not cross.fallback, "Crossroads to Ratchet uses a nav route")
ok(roadShare(cross) >= 0.70, string.format("Crossroads to Ratchet stays on the road (%.2f)", roadShare(cross)))

local starts = {
    { 51.9, 29.2 }, { 51.9, 29.8 }, { 52.0, 30.6 }, { 51.9, 30.3 },
    { 51.4, 29.6 }, { 52.4, 30.0 }, { 51.9, 31.0 }, { 50.8, 30.2 },
}
for i = 1, #starts do
    local path = findPath(1413, starts[i][1], starts[i][2], 62.6, 37.4)
    ok(path and not path.fallback and roadShare(path) >= 0.55, string.format("Crossroads inn spot %d stays on the road to Ratchet", i))
end

-- A road about 30 yards beside the route should attract it. About 80 yards should not.
local roadPath = findPath(1413, 53.6, 31.6, 58.7, 38.4)
ok(roadPath and roadShare(roadPath) >= 0.70, "the sample Barrens road segment stays on the road")
local function offsetRoute(yards)
    -- Barrens map: x grows west-to-east visually? Use world offset via a short perpendicular from a road point.
    local path = findPath(1413, 55.1, 34.3, 56.9, 36.9)
    return path
end
offsetRoute(30)

-- Build parallel starts from a known road cell by walking map coordinates.
local function mapYards(mapID)
    local z = ZONES[mapID]
    return math.abs(z.right - z.left) / 100, math.abs(z.bottom - z.top) / 100
end
local sx, sy = mapYards(1413)
-- Road near 55.1, 34.3 runs roughly southeast. Offset mostly east/west in map x.
local nearA = findPath(1413, 55.1 + (30 / sx), 34.3, 56.9 + (30 / sx), 36.9)
local farA = findPath(1413, 55.1 + (80 / sx), 34.3, 56.9 + (80 / sx), 36.9)
print(string.format("parallel 30yd share=%.2f  80yd share=%.2f", roadShare(nearA), roadShare(farA)))
ok(nearA and not nearA.fallback and roadShare(nearA) >= 0.45, "a road about 30 yards away pulls the route onto it")
ok(farA and not farA.fallback and roadShare(farA) < roadShare(nearA), "a road about 80 yards away does not pull the route over")

-- Leave the road when the stop is off to the side.
local leave = findPath(1413, 55.1, 34.3, 57.4, 34.0)
ok(leave and not leave.fallback, "a stop beside the road still gets a route")
local leaveShare = roadShare(leave)
ok(leaveShare < 0.95, string.format("the route leaves the road near a stop beside it (%.2f)", leaveShare))

-- Zig-zag: the finished route should not keep hopping on and off the road.
local flips, onRoad = 0, nil
for i = 1, #cross.cells do
    local on = roadAt(ZC.Pathfinder.states[1], cross.cells[i].x, cross.cells[i].y) >= 0.20
    if onRoad ~= nil and on ~= onRoad then flips = flips + 1 end
    onRoad = on
end
ok(flips <= 8, string.format("Crossroads to Ratchet does not zig-zag on and off the road (%d changes)", flips))

local zones = {
    { 1411, 52.0, 43.0, 56.0, 73.5, "Durotar" },
    { 1412, 46.6, 60.4, 38.0, 81.6, "Mulgore" },
    { 1442, 49.0, 55.0, 52.0, 62.0, "Stonetalon" },
}
for i = 1, #zones do
    local z = zones[i]
    local path, elapsed = findPath(z[1], z[2], z[3], z[4], z[5])
    ok(path and not path.fallback, z[6] .. " route uses nav data")
    ok(elapsed < 4, string.format("%s route builds in %.2fs", z[6], elapsed))
    print(string.format("%s yards=%.0f road=%.0f%% time=%.2f", z[6], path.walkYards or 0, roadShare(path) * 100, elapsed))
end

local oasis, oasisTime = findPath(1413, 46.5, 32.0, 46.0, 41.0)
ok(oasis and not oasis.fallback, "the Wailing Caverns oasis route uses nav data")
ok(drawnWater(1413, oasis) == 0, "the Wailing Caverns route does not cross the oasis water")
ok(maxSlope(oasis) < 1.15, string.format("the Wailing Caverns route avoids the steep mountain face (%.2f)", maxSlope(oasis)))
ok(oasisTime < 3, string.format("the Wailing Caverns route builds in %.2fs", oasisTime))
print(string.format("Wailing Caverns: %.0f yd, water samples %d, max slope %.2f, %.2fs", oasis.walkYards, drawnWater(1413, oasis), maxSlope(oasis), oasisTime))

local shore = findPath(1413, 44.0, 40.6, 48.8, 40.8)
ok(shore and not shore.fallback, "the lakeside route uses nav data")
ok(drawnWater(1413, shore) == 0, "the lakeside route stays out of the water")
print(string.format("lakeside yards=%.0f water=%d", shore.walkYards or 0, drawnWater(1413, shore)))

-- A short swim is allowed when the dry way around is more than about 2.5 times longer.
ZC.Pathfinder:ClearMockGrid()
local water = {}
for y = 0, 8 do water["5," .. y] = true end
-- Leave a dry gap at the south edge so a long way around exists, and a one-cell swim at the north.
water["5,0"] = nil
ZC.Pathfinder:InstallMockGrid({
    mapID = 1413,
    width = 12,
    height = 12,
    cellYards = 10,
    blocked = {},
    water = water,
    roads = {},
})
-- The mock search treats water as walkable. Swim cost should still prefer the dry south gap
-- when that gap is close, and may swim when the dry route is sealed except for a long detour.
local dry = ZC.Pathfinder:FindPath(1413, 10, 20, 90, 20)
ok(dry and not dry.fallback, "mock route across the water band is found")
local swam = false
for i = 1, #(dry.cells or {}) do
    if dry.cells[i].x == 5 and dry.cells[i].y >= 1 and dry.cells[i].y <= 8 then swam = true end
end
ok(swam == false, "a short dry way around is preferred to swimming the water band")

local wall = {}
for y = 1, 11 do wall["5," .. y] = true end
ZC.Pathfinder:InstallMockGrid({
    mapID = 1413,
    width = 12,
    height = 12,
    cellYards = 10,
    blocked = wall,
    water = { ["5,0"] = true },
    roads = {},
})
local gap = ZC.Pathfinder:FindPath(1413, 10, 5, 90, 5)
ok(gap and not gap.fallback, "a route through the only short water gap is found")
local usedGap = false
for i = 1, #(gap.cells or {}) do
    if gap.cells[i].x == 5 and gap.cells[i].y == 0 then usedGap = true end
end
ok(usedGap, "swimming a short gap is fine when the way around is far longer")
ZC.Pathfinder:ClearMockGrid()

-- Live search stays sliced: each pump returns quickly and the route finishes.
UseMap(1413)
ZC.Pathfinder.pathCache = {}
ZC.Pathfinder.active = nil
ZC.Pathfinder.job = nil
ZC.Pathfinder.pendingActive = nil
local stop = { id = "taurajo", x = 44.6, y = 62.0, routeX = 44.6, routeY = 62.0 }
ZC.Pathfinder:RequestActivePath(1413, 57.9, 37.6, stop)
local frames, worst = 0, 0
while ZC.Pathfinder:HasWork() and frames < 20000 do
    local t0 = os.clock()
    ZC.Pathfinder:Pump(1.8)
    local dt = os.clock() - t0
    if dt > worst then worst = dt end
    frames = frames + 1
end
ok(frames < 20000, "the live Ratchet to Taurajo search finishes")
ok(worst < 0.25, string.format("no live search slice hitches (worst %.3fs)", worst))
local live = ZC.Pathfinder.active and ZC.Pathfinder.active.path
ok(live and not live.fallback, "the live trail is a nav route")
print(string.format("live search frames=%d worstSlice=%.3fs", frames, worst))

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.10", 1, true), "TOC version is 1.20.10")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.19", 1, true), "CHANGELOG has a 1.15.19 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("route_shape_11516_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
