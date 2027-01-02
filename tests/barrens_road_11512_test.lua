-- Crossroads to Ratchet must stay on the road from many nearby starts, including the reverse.
-- Run from the repo root: lua5.1 tests/barrens_road_11512_test.lua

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
    io.stderr:write("FAIL road test needs fetched nav data. Run bash .github/scripts/fetch-spf-nav.sh\n")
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

local ZONES = {
    [1413] = { left = 2623, right = -7510, top = 1612, bottom = -5144, continent = 1 },
    [1429] = { left = 1535, right = -1935, top = -7940, bottom = -10254, continent = 0 },
    [1420] = { left = 3033, right = -1485, top = 3837, bottom = 825, continent = 0 },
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
assert(loadfile("ZoneClearer/Data/Heights.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Floors.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)

local function roadAt(st, x, y)
    local C = st.C
    local k = math.floor(x / C) * st.ny + math.floor(y / C)
    local road = st.road[k]
    if not road then return 0 end
    local lc = (x % C) * C + (y % C)
    return road[lc] or 0
end

local function measure(path, st)
    local cells = path.cells or {}
    local hits, n, far = 0, 0, 0
    for i = 1, #cells do
        local c = cells[i]
        n = n + 1
        if roadAt(st, c.x, c.y) >= 0.20 then
            hits = hits + 1
        else
            local near = false
            for dx = -3, 3 do
                for dy = -3, 3 do
                    if roadAt(st, c.x + dx, c.y + dy) >= 0.20 then near = true end
                end
            end
            if not near then far = far + 1 end
        end
    end
    return n > 0 and hits / n or 0, far, n
end

local function check(mapID, x1, y1, x2, y2, label, minShare)
    UseMap(mapID)
    ZC.Pathfinder.pathCache = {}
    ZC.Pathfinder.knownFloor = nil
    local path = ZC.Pathfinder:FindPath(mapID, x1, y1, x2, y2, { ignoreCache = true })
    ok(path and path.fallback ~= true, label .. " uses a nav route")
    local st = ZC.Pathfinder.states[ZONES[mapID].continent]
    local share, far, n = measure(path, st)
    ok(share >= minShare, string.format("%s stays on the road (share %.2f)", label, share))
    ok(far <= math.max(4, math.floor(n * 0.12)), string.format("%s stays near the road (%d cells farther than 3)", label, far))
    print(string.format("%s share=%.2f far=%d cells=%d points=%d layered=%s",
        label, share, far, n, path.points and #path.points or 0, tostring(path.layered)))
    return path
end

local starts = {
    { 51.9, 29.2, "outside the inn" },
    { 51.9, 29.8, "inn yard" },
    { 52.0, 30.6, "south of the inn" },
    { 51.9, 30.3, "road south of the inn" },
    { 51.4, 29.6, "west of the inn" },
    { 52.4, 30.0, "east of the inn" },
    { 51.9, 31.0, "farther south" },
    { 50.8, 30.2, "west side of the road" },
}
for i = 1, #starts do
    local s = starts[i]
    check(1413, s[1], s[2], 62.6, 37.4, "Crossroads " .. s[3] .. " to Ratchet", 0.55)
    check(1413, 62.6, 37.4, s[1], s[2], "Ratchet to Crossroads " .. s[3], 0.55)
end

check(1429, 42.1, 65.9, 48.0, 42.0, "Goldshire to Northshire", 0.45)
check(1420, 61.0, 52.0, 32.0, 65.0, "Brill to Deathknell", 0.40)

-- A trip whose goal cell has more than one surface still uses layered search,
-- and the road portion before the cave stays on the road.
UseMap(1413)
ZC.Pathfinder.pathCache = {}
local wc = ZC.Pathfinder:FindPath(1413, 51.9, 29.2, 47.7, 35.0, { ignoreCache = true, goalHeight = 17 })
ok(wc and wc.fallback ~= true, "Crossroads to the Wailing Caverns door uses a nav route")
ok(wc and wc.layered == true, "the Wailing Caverns door route uses layered search")
print(string.format("WC door layered=%s points=%d", tostring(wc and wc.layered), wc and wc.points and #wc.points or 0))

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.10", 1, true), "TOC version is 1.20.10")

print(string.format("barrens_road_11512_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
