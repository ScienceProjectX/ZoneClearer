-- Thunder Bluff routes must use rope bridges and lifts, never the gaps.
-- Run from the repo root: lua5.1 tests/thunder_bluff_bridges_1203_test.lua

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
    io.stderr:write("FAIL thunder bluff test needs fetched nav data. Run bash .github/scripts/fetch-spf-nav.sh\n")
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

local z = { minX = -1546, minY = -527, maxX = -850, maxY = 517 }
C_Map = {
    GetWorldPosFromMapPos = function(_, pos)
        local mx, my = pos:GetXY()
        return 1, vec(z.maxX - my * (z.maxX - z.minX), z.maxY - mx * (z.maxY - z.minY))
    end,
    GetMapPosFromWorldPos = function(_, world)
        local wx, wy = world:GetXY()
        local mx = (z.maxY - wy) / (z.maxY - z.minY)
        local my = (z.maxX - wx) / (z.maxX - z.minX)
        return 1456, vec(mx, my)
    end,
}
function GetTime() return os.clock() end

local ZC = {}
for _, prefix in ipairs({ "Nav0", "Nav1" }) do
    assert(loadfile("ZoneClearer/Nav/" .. prefix .. ".lua"))("ZoneClearer", ZC)
    for i = 1, 64 do
        local fn = loadfile(string.format("ZoneClearer/Nav/%s_%d.lua", prefix, i))
        if fn then fn("ZoneClearer", ZC) end
    end
end
assert(loadfile("ZoneClearer/Data/RoadCells.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Data/Heights.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Floors.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Mesas.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)

local function nearAny(points, spots, radius)
    for i = 1, #points do
        for j = 1, #spots do
            local dx, dy = points[i].x - spots[j][1], points[i].y - spots[j][2]
            if (dx * dx + dy * dy) <= radius * radius then return true end
        end
    end
    return false
end

eq(ZC.Mesas:AreaAt(72.1, 39.3), "central", "the reported cliff spot is on the central mesa")
eq(ZC.Mesas:AreaAt(63.0, 29.0), "elder", "the reported Elder Rise spot is on Elder Rise")
eq(ZC.Mesas:AreaAt(62.0, 58.4), "central", "Halpa stands on the central mesa")

local elder = ZC.Pathfinder:FindPath(1456, 72.1, 39.3, 63.0, 29.0, { ignoreCache = true })
ok(elder and elder.points and #elder.points >= 4, "central mesa to Elder Rise returns a route")
ok(nearAny(elder.points, { { 50.58, 37.10 }, { 58.45, 47.37 } }, 3.0), "the Elder Rise route passes a rope bridge end")
ok(not ZC.Mesas:PathCrossesGap(elder.points), "the Elder Rise route does not cross a gap")

-- Central mesa down to the ground beside the southwest lift.
local down = ZC.Pathfinder:FindPath(1456, 62.0, 58.4, 31.7, 68.5, { ignoreCache = true })
ok(down and down.points and #down.points >= 3, "central mesa to the ground returns a route")
ok(nearAny(down.points, { { 31.32, 62.69 }, { 31.7, 65.9 }, { 52.2, 25.6 }, { 54.2, 26.9 } }, 3.0), "the route down to the ground uses a lift")
ok(not ZC.Mesas:PathCrossesGap(down.points), "the route down to the ground does not cross a gap")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
ok(toc:find("Mesas.lua", 1, true), "TOC loads the mesa links")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.20.11", 1, true), "CHANGELOG has a 1.20.11 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("thunder_bluff_bridges_1203_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
