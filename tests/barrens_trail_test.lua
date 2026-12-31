-- Crossroads to Ratchet must follow the Barrens road, not a straight line.
-- Needs fetched Shortest Path Forever nav data.
-- Run from the repo root: lua5.1 tests/barrens_trail_test.lua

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

local nav = io.open("ZoneClearer/Nav/Nav1.lua", "r")
if not nav then
    io.stderr:write("FAIL Barrens trail test needs ZoneClearer/Nav data. Run bash .github/scripts/fetch-spf-nav.sh\n")
    os.exit(1)
end
nav:close()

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
C_EncodingUtil = { DecompressString = function(raw) return inflate(raw) end }

local function vec(x, y)
    return { x = x, y = y, GetXY = function(self) return self.x, self.y end }
end
function CreateVector2D(x, y) return vec(x, y) end

-- SPF Zones.lua world rects. World x is north, y is west.
local ZONES = {
    [1413] = { left = 2623, right = -7510, top = 1612, bottom = -5144, continent = 1 },
    [1429] = { left = 1535, right = -1935, top = -7940, bottom = -10254, continent = 0 },
    [1420] = { left = 3033, right = -1485, top = 3837, bottom = 825, continent = 0 },
}

local function UseMap(mapID)
    local z = ZONES[mapID]
    local width, height = math.abs(z.right - z.left), math.abs(z.bottom - z.top)
    C_Map = {
        GetMapWorldSize = function() return width, height end,
        GetWorldPosFromMapPos = function(_, pos)
            local mx, my = pos:GetXY()
            return z.continent, vec(z.top - my * height, z.left - mx * width)
        end,
        GetMapPosFromWorldPos = function(_, world)
            local wx, wy = world:GetXY()
            return mapID, vec((z.left - wy) / width, (z.top - wx) / height)
        end,
    }
end

function GetTime() return os.clock() end

local ZC = {}
assert(loadfile("ZoneClearer/Nav/Nav0.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Nav/Nav1.lua"))("ZoneClearer", ZC)
for _, prefix in ipairs({ "Nav0_", "Nav1_" }) do
    for i = 1, 64 do
        local fn = loadfile(string.format("ZoneClearer/Nav/%s%d.lua", prefix, i))
        if fn then fn("ZoneClearer", ZC) end
    end
end
assert(loadfile("ZoneClearer/Data/RoadCells.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)

local function MaxOffLine(path, x1, y1, x2, y2)
    local worst = 0
    for i = 1, #path.points do
        local p = path.points[i]
        local dx, dy = x2 - x1, y2 - y1
        local len2 = dx * dx + dy * dy
        local t = 0
        if len2 > 0 then t = ((p.x - x1) * dx + (p.y - y1) * dy) / len2 end
        if t < 0 then t = 0 elseif t > 1 then t = 1 end
        local ox, oy = p.x - (x1 + t * dx), p.y - (y1 + t * dy)
        local d = math.sqrt(ox * ox + oy * oy)
        if d > worst then worst = d end
    end
    return worst
end

local function CheckRoute(mapID, x1, y1, x2, y2, label, minPoints, minBend)
    UseMap(mapID)
    ZC.Pathfinder.pathCache = {}
    ZC.Pathfinder.active = nil
    ZC.Pathfinder.job = nil
    ZC.Pathfinder.pendingActive = nil
    local path = ZC.Pathfinder:FindPath(mapID, x1, y1, x2, y2)
    ok(path and path.fallback ~= true, label .. " uses a nav route")
    ok(path and path.points and #path.points >= minPoints, label .. " keeps road waypoints")
    local bend = path and MaxOffLine(path, x1, y1, x2, y2) or 0
    ok(bend >= minBend, string.format("%s bends off the straight line (%.2f map units)", label, bend))

    local stop = { id = label, x = x2, y = y2, routeX = x2, routeY = y2 }
    ZC.Pathfinder:RequestActivePath(mapID, x1, y1, stop)
    local frames = 0
    while ZC.Pathfinder:HasWork() and frames < 20000 do
        ZC.Pathfinder:Pump(1.8)
        frames = frames + 1
    end
    ok(frames < 20000, label .. " live search finishes")
    local live = ZC.Pathfinder.active and ZC.Pathfinder.active.path
    ok(live and live.fallback ~= true, label .. " live trail is not a straight fallback")
    ok(live and live.points and #live.points >= minPoints, label .. " live trail keeps road waypoints")
    local liveBend = live and MaxOffLine(live, x1, y1, x2, y2) or 0
    ok(liveBend >= minBend, string.format("%s live trail bends off the straight line (%.2f)", label, liveBend))
    print(string.format("%s: points=%d bend=%.2f frames=%d fallback=%s", label, live and #live.points or 0, liveBend, frames, tostring(live and live.fallback)))
end

-- Owner route: Crossroads inn and the paved road outside, to the Ratchet bank.
CheckRoute(1413, 51.9, 29.8, 62.6, 37.4, "Crossroads inn to Ratchet", 12, 1.2)
CheckRoute(1413, 51.9, 30.3, 62.6, 37.4, "Crossroads road to Ratchet", 12, 1.2)

-- Other long routes on both continents.
CheckRoute(1413, 51.9, 29.8, 50.0, 45.0, "Crossroads south along the Barrens road", 10, 0.4)
CheckRoute(1429, 42.1, 65.9, 48.0, 42.0, "Goldshire to Northshire road", 8, 0.6)
CheckRoute(1420, 61.0, 52.0, 32.0, 65.0, "Brill to Deathknell road", 8, 0.4)

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.18", 1, true), "TOC version is 1.15.18")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.12", 1, true), "CHANGELOG has a 1.15.12 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("barrens_trail_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
