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
    local rc = os.execute(string.format("python3 -c 'import sys,zlib; sys.stdout.buffer.write(zlib.decompress(sys.stdin.buffer.read()))' < %s > %s", inp, outp))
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

local ZC = {}
assert(loadfile("ZoneClearer/Nav/Nav1.lua"))("ZoneClearer", ZC)
for i = 1, 32 do
    local fn = loadfile(string.format("ZoneClearer/Nav/Nav1_%d.lua", i))
    if fn then fn("ZoneClearer", ZC) end
end
assert(loadfile("ZoneClearer/Data/RoadCells.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)

local path = ZC.Pathfinder:FindPath(1454, 52.7, 81.1, 55.7, 72.1)
ok(path and path.fallback ~= true, "Orgrimmar gate-to-Thatog path uses nav data")
ok(path and path.points and #path.points >= 2, "path has endpoints")
eq(path.points[1].x, 52.7, "path starts at the player x")
eq(path.points[1].y, 81.1, "path starts at the player y")
eq(path.points[#path.points].x, 55.7, "path ends at Thatog x")
eq(path.points[#path.points].y, 72.1, "path ends at Thatog y")

-- The broken coarse path jumped to about 54.55, 82.68 and then 56.82, 72.47,
-- east of the Valley of Strength road and into the canyon wall.
local maxX, minY, maxY = -1, 999, -1
local eastCliff = false
for i = 1, #path.points do
    local p = path.points[i]
    if p.x > maxX then maxX = p.x end
    if p.y < minY then minY = p.y end
    if p.y > maxY then maxY = p.y end
    if p.x > 56.0 then eastCliff = true end
    -- Road corridor from the gate to Thatog stays near x 51.5..56.0.
    ok(p.x >= 51.2 and p.x <= 56.0, string.format("path point %d x=%.2f stays on the Valley of Strength road", i, p.x))
end
eq(eastCliff, false, "path does not veer east into the canyon cliff")
ok(maxY <= 81.4, "path does not drop south of the gate road")
ok(minY <= 73.0, "path travels north toward Thatog")
ok(#path.points >= 4, "nav path keeps intermediate road points instead of a cliff shortcut")

print(string.format("orgrimmar_path_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
