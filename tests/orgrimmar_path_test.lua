-- Orgrimmar Valley of Strength path must stay on the road, not the eastern cliff.
-- Needs fetched Shortest Path Forever nav data: bash .github/scripts/fetch-spf-nav.sh
-- Run from the repo root: lua5.1 tests/orgrimmar_path_test.lua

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
    io.stderr:write("FAIL Orgrimmar path test needs ZoneClearer/Nav data. Run bash .github/scripts/fetch-spf-nav.sh\n")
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
    if not data or data == "" then return nil end
    return data
end

Enum = { CompressionMethod = { Zlib = 1 } }
C_EncodingUtil = { DecompressString = function(raw) return inflate(raw) end }

-- Forever Orgrimmar uiMap 1454 world rect. World x is north, y is west.
-- Matches Shortest Path Forever Data/Zones.lua: minX 1338, minY -5083, maxX 2274, maxY -3681.
local LEFT, RIGHT, TOP, BOTTOM = -3680.601, -5083.2056, 2273.8772, 1338.4606
local WIDTH, HEIGHT = math.abs(RIGHT - LEFT), math.abs(BOTTOM - TOP)
local function vec(x, y)
    return { x = x, y = y, GetXY = function(self) return self.x, self.y end }
end
function CreateVector2D(x, y) return vec(x, y) end
C_Map = {
    GetMapWorldSize = function() return WIDTH, HEIGHT end,
    GetWorldPosFromMapPos = function(_, pos)
        local mx, my = pos:GetXY()
        return 1, vec(TOP - my * HEIGHT, LEFT - mx * WIDTH)
    end,
    GetMapPosFromWorldPos = function(_, world, mapID)
        local wx, wy = world:GetXY()
        return mapID or 1454, vec((LEFT - wy) / WIDTH, (TOP - wx) / HEIGHT)
    end,
}
function GetTime() return os.clock() end

local ZC = {}
assert(loadfile("ZoneClearer/Nav/Nav1.lua"))("ZoneClearer", ZC)
for i = 1, 32 do
    local fn = loadfile(string.format("ZoneClearer/Nav/Nav1_%d.lua", i))
    if fn then fn("ZoneClearer", ZC) end
end
assert(loadfile("ZoneClearer/Data/RoadCells.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)

local function assertRoadPath(path, label)
    ok(path and path.fallback ~= true, label .. " uses nav data")
    ok(path and path.points and #path.points >= 4, label .. " keeps intermediate road points")
    eq(path.points[1].x, 52.7, label .. " starts at the player x")
    eq(path.points[1].y, 81.1, label .. " starts at the player y")
    eq(path.points[#path.points].x, 55.7, label .. " ends at Thatog x")
    eq(path.points[#path.points].y, 72.1, label .. " ends at Thatog y")

    local maxY, minY = -1, 999
    local southDip, cliffSwing, leftRoad = false, false, false
    for i = 1, #path.points do
        local p = path.points[i]
        if p.y > maxY then maxY = p.y end
        if p.y < minY then minY = p.y end
        -- Coarse v1.9.0 live trail jumped to 54.55, 82.68 then 56.82, 75.87.
        if p.y > 81.35 then southDip = true end
        -- Valley of Strength road is about x 51.5..53.5. x 55..56 at y 75..81 is the eastern cliff.
        if p.y >= 75.0 and p.y <= 81.2 and (p.x < 51.2 or p.x > 54.6) then
            leftRoad = true
        end
        if p.y >= 75.0 and p.x >= 55.4 then
            cliffSwing = true
        end
        ok(p.x >= 51.2 and p.x <= 56.0, string.format("%s point %d x=%.2f stays in the Valley of Strength corridor", label, i, p.x))
    end
    eq(southDip, false, label .. " does not dip south toward the gate wall")
    eq(leftRoad, false, label .. " stays on the Valley of Strength road while y is 75..81")
    eq(cliffSwing, false, label .. " does not swing east into the canyon cliff")
    ok(maxY <= 81.35, label .. " does not drop south of the gate road")
    ok(minY <= 73.4, label .. " travels north toward Thatog")
end

local path = ZC.Pathfinder:FindPath(1454, 52.7, 81.1, 55.7, 72.1)
assertRoadPath(path, "sync")

-- The live arrow and trail use the time-sliced Pump path, not FindPath.
ZC.Pathfinder.pathCache = {}
ZC.Pathfinder.active = nil
ZC.Pathfinder.job = nil
ZC.Pathfinder.pendingActive = nil
local stop = { id = "thatog", x = 55.7, y = 72.1, routeX = 55.7, routeY = 72.1 }
ZC.Pathfinder:RequestActivePath(1454, 52.7, 81.1, stop)
local frames = 0
while ZC.Pathfinder:HasWork() and frames < 30000 do
    ZC.Pathfinder:Pump(1.8)
    frames = frames + 1
end
ok(frames > 0 and frames < 30000, "live Pump finishes the Orgrimmar search")
local live = ZC.Pathfinder.active and ZC.Pathfinder.active.path
assertRoadPath(live, "live")

print(string.format("orgrimmar_path_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
