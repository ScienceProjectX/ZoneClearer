-- Floor-aware routes and dungeon doors on real Shortest Path Forever nav data.
-- Run from the repo root: lua5.1 tests/floors_1158_test.lua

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

if not io.open("ZoneClearer/Nav/Nav1.lua", "r") or not io.open("ZoneClearer/Data/Heights.lua", "r") then
    io.stderr:write("FAIL floor test needs fetched nav, Heights.lua, and Portals.lua. Run bash .github/scripts/fetch-spf-nav.sh\n")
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

-- SPF Zones.lua world boxes. Map x follows west, map y follows north.
local ZONES = {
    [1412] = { minX = -3835, minY = -3675, maxX = 267, maxY = 2479, map = 1 },
    [1413] = { minX = -5144, minY = -7510, maxX = 1612, maxY = 2623, map = 1 },
    [1420] = { minX = 825, minY = -1485, maxX = 3837, maxY = 3033, map = 0 },
    [1436] = { minX = -11733, minY = -483, maxX = -9400, maxY = 3017, map = 0 },
    [1456] = { minX = -1546, minY = -527, maxX = -850, maxY = 517, map = 1 },
    [1458] = { minX = 1238, minY = -86, maxX = 1878, maxY = 873, map = 0 },
}

local function UseMap(mapID)
    C_Map = {
        GetWorldPosFromMapPos = function(_, pos)
            local z = ZONES[mapID]
            local mx, my = pos:GetXY()
            local wx = z.maxX - my * (z.maxX - z.minX)
            local wy = z.maxY - mx * (z.maxY - z.minY)
            return z.map, vec(wx, wy)
        end,
        GetMapPosFromWorldPos = function(_, world, want)
            local z = ZONES[want]
            if not z then return want, nil end
            local wx, wy = world:GetXY()
            local mx = (z.maxY - wy) / (z.maxY - z.minY)
            local my = (z.maxX - wx) / (z.maxX - z.minX)
            if mx < 0 or my < 0 or mx > 1 or my > 1 then return want, nil end
            return want, vec(mx, my)
        end,
    }
end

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
assert(loadfile("ZoneClearer/Data/Portals.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Floors.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)

ok(ZC.SpawnHeights ~= nil, "Heights.lua loads spawn heights")
ok(ZC.Entrances and ZC.Entrances[43] and ZC.Entrances[36], "Portals.lua loads Wailing Caverns and Deadmines doors")

local function doorMap(mapID, instance)
    UseMap(mapID)
    local e = ZC.Entrances[instance]
    local _, pos = C_Map.GetMapPosFromWorldPos(e.map, CreateVector2D(e.x, e.y), mapID)
    local x, y = pos:GetXY()
    return x * 100, y * 100, e.z
end

local function route(mapID, x1, y1, x2, y2, goalZ)
    UseMap(mapID)
    ZC.Pathfinder.pathCache = {}
    ZC.Pathfinder.knownFloor = nil
    return ZC.Pathfinder:FindPath(mapID, x1, y1, x2, y2, { ignoreCache = true, goalHeight = goalZ })
end

-- Undercity bank stands under the ruins. The stored spawn height puts the stop on that lower floor.
UseMap(1458)
local bank = ZC.Pathfinder:DescribeCell(1458, 66.0, 44.6)
ok(bank and #bank.surfaces >= 2, "Undercity bank cell has more than one floor")
ok(bank and bank.height and bank.height < 0, "Undercity bank spawn height is the lower floor")
local uc = route(1458, 66.0, 30.0, 66.0, 44.6, bank.height)
ok(uc and uc.fallback ~= true, "Undercity route to the bank uses the walking map")
ok(uc and (uc.floorChanges or 0) >= 1, "Undercity route changes floor instead of walking through the ruins")
print(string.format("Undercity bank: points=%d walk=%.0f floorChanges=%d", #uc.points, uc.walkYards, uc.floorChanges or 0))

-- Thunder Bluff has stacked surfaces. A walk across the city stays on the walking map.
UseMap(1456)
local tbCell = ZC.Pathfinder:DescribeCell(1456, 22, 18)
ok(tbCell and #tbCell.surfaces >= 2, "Thunder Bluff has a stacked floor")
local tb = route(1456, 22, 18, 47.2, 58.4, nil)
ok(tb and tb.fallback ~= true and #tb.points >= 6, "Thunder Bluff route stays on the walking map")
print(string.format("Thunder Bluff: points=%d walk=%.0f floorChanges=%d", #tb.points, tb.walkYards, tb.floorChanges or 0))

-- Deathknell crypt is in the floor data, under the ground above it.
UseMap(1420)
local crypt = ZC.Pathfinder:DescribeCell(1420, 30.0, 72.2)
ok(crypt and #crypt.surfaces >= 2, "Deathknell crypt cell has a floor under the ground")
local cryptZ = crypt.surfaces[2] and crypt.surfaces[2].z
local groundZ = crypt.surfaces[1] and crypt.surfaces[1].z
ok(cryptZ and groundZ and cryptZ < groundZ - 10, "Deathknell crypt floor sits below the ground")
print(string.format("Deathknell crypt: ground=%s crypt=%s", tostring(groundZ), tostring(cryptZ)))

-- Wailing Caverns door is on the cave floor, not the hill above it.
local wcX, wcY, wcZ = doorMap(1413, 43)
UseMap(1413)
local wcCell = ZC.Pathfinder:DescribeCell(1413, wcX, wcY)
ok(wcCell and #wcCell.surfaces >= 2, "Wailing Caverns door cell has the cave floor and the hill")
local wc = route(1413, 51.9, 29.8, wcX, wcY, wcZ)
ok(wc and wc.fallback ~= true, "Crossroads to Wailing Caverns uses the walking map")
ok(wc and wc.cells and (wc.cells[#wc.cells].layer or 0) >= 1, "Wailing Caverns route enters the cave instead of stopping on the hill")
local wcEnd = wc.points[#wc.points]
ok(math.abs(wcEnd.x - wcX) < 1.5 and math.abs(wcEnd.y - wcY) < 1.5, "Wailing Caverns route ends at the door")
print(string.format("Wailing Caverns: door %.1f %.1f points=%d walk=%.0f floorChanges=%d", wcX, wcY, #wc.points, wc.walkYards, wc.floorChanges or 0))

-- Deadmines door is inside the cave, below the Westfall hillside.
local dmX, dmY, dmZ = doorMap(1436, 36)
UseMap(1436)
local dmCell = ZC.Pathfinder:DescribeCell(1436, dmX, dmY)
ok(dmCell and #dmCell.surfaces >= 2, "Deadmines door cell has the cave floor and the hill")
local dm = route(1436, 52.0, 55.0, dmX, dmY, dmZ)
ok(dm and dm.fallback ~= true, "Westfall to Deadmines uses the walking map")
ok(dm and dm.cells and dm.cells[#dm.cells].layer ~= nil, "Deadmines route records the door floor")
local dmEnd = dm.points[#dm.points]
ok(math.abs(dmEnd.x - dmX) < 1.5 and math.abs(dmEnd.y - dmY) < 1.5, "Deadmines route ends at the door")
print(string.format("Deadmines: door %.1f %.1f points=%d walk=%.0f floorChanges=%d", dmX, dmY, #dm.points, dm.walkYards, dm.floorChanges or 0))

-- Dungeon quest stops are rewritten to the outside door.
UseMap(1413)
QuestDB = { Get = function() return nil end }
local placed = ZC.QuestData:DungeonEntranceStop({ mapID = 279, x = 10, y = 10, questID = 1, name = "Leaders of the Fang" }, 1413)
ok(placed and placed.entranceStop == true, "Wailing Caverns stop becomes the outside door")
ok(placed and math.abs(placed.x - wcX) < 1.5 and math.abs(placed.y - wcY) < 1.5, "Wailing Caverns stop uses the door coordinates")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.15", 1, true), "TOC version is 1.15.15")
ok(toc:find("Floors.lua", 1, true), "TOC loads Floors.lua")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.12", 1, true), "CHANGELOG has a 1.15.12 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("floors_1158_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
