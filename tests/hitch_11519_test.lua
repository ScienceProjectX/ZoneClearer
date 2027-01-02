-- Frame budget for the Orgrimmar to Barrens walk, with the map trail off.
-- Also checks that shared route reads do not rebuild the route.
-- Run from the repo root: lua5.1 tests/hitch_11519_test.lua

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
    io.stderr:write("FAIL hitch test needs fetched nav data. Run bash .github/scripts/fetch-spf-nav.sh\n")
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

local inflateCache = {}
Enum = { CompressionMethod = { Zlib = 1 } }
C_EncodingUtil = {
    DecompressString = function(raw)
        local hit = inflateCache[raw]
        if hit then return hit end
        local data = inflate(raw)
        inflateCache[raw] = data
        return data
    end,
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

local zone = { left = 2623, right = -7510, top = 1612, bottom = -5144, continent = 1 }
local width, height = math.abs(zone.right - zone.left), math.abs(zone.bottom - zone.top)
-- Jamie's dump: Orgrimmar coords, Barrens as the target zone, map trail off.
local player = { map = 1413, x = 41.8, y = 42.4 }
C_Map = {
    GetBestMapForUnit = function() return player.map end,
    GetPlayerMapPosition = function(mapID)
        if mapID ~= player.map then return nil end
        return vec(player.x / 100, player.y / 100)
    end,
    GetWorldPosFromMapPos = function(_, pos)
        local mx, my = pos:GetXY()
        return zone.continent, vec(zone.top - my * height, zone.left - mx * width)
    end,
    GetMapPosFromWorldPos = function(_, world)
        local wx, wy = world:GetXY()
        return 1413, vec((zone.left - wy) / width, (zone.top - wx) / height)
    end,
    GetMapWorldSize = function() return width, height end,
}
function GetTime() return os.clock() end
function GetPlayerFacing() return 0 end
function IsInInstance() return false end

ZoneClearerDB = { showArrow = true, showTrail = false, targetMapID = 1413 }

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
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Trail.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/API.lua"))("ZoneClearer", ZC)

local PF = ZC.Pathfinder
local stop = { id = "crossroads", kind = "OBJECTIVE", mapID = 1413, x = 51.5, y = 30.4, routeX = 51.5, routeY = 30.4 }
ZC.lastArrowTarget = stop
ZC.lastRoute = { stop }
ZC.currentZoneMapID = 1413

ok(ZC.Trail:Enabled() == false, "map trail is off for this scenario")
ok(ZC.Trail:CurrentPath() == nil, "a hidden map trail does not draw a path")

PF:RequestActivePath(1413, player.x, player.y, stop)
ok(PF:HasWork(), "the arrow path search still runs with the map trail off")

-- First pass unpacks nav clusters. The harness does that through Python, which
-- is slower than the game client. The timed pass below reuses the unpacked data.
local warmFrames = 0
while PF:HasWork() and warmFrames < 30000 do
    local okPump, err = pcall(PF.Pump, PF, PF.FRAME_MS)
    ok(okPump, "path pump stays inside its caller: " .. tostring(err))
    warmFrames = warmFrames + 1
end
ok(warmFrames < 30000, "the warmup search finishes")

PF.job = nil
PF.pendingActive = nil
PF.active = nil
PF._pumpCo = nil
PF.pathCache = {}
PF:RequestActivePath(1413, player.x, player.y, stop)

local frames, worst = 0, 0
while PF:HasWork() and frames < 30000 do
    local t0 = os.clock()
    local okPump, err = pcall(PF.Pump, PF, PF.FRAME_MS)
    local dt = os.clock() - t0
    ok(okPump, "timed path pump stays inside its caller: " .. tostring(err))
    if dt > worst then worst = dt end
    frames = frames + 1
end
ok(frames < 30000, "the Orgrimmar to Barrens search finishes")
ok(worst < 0.003, string.format("no warmed path frame exceeds 3 ms (worst %.4fs)", worst))
local path = PF.active and PF.active.path
ok(path and not path.fallback, "the finished walk is a nav route")
print(string.format("search frames=%d worst=%.4fs pts=%s", frames, worst, path and #path.points or 0))

local pathCalls = 0
local realCurrent = ZC.Trail.CurrentPath
ZC.Trail.CurrentPath = function(self, ignoreEnabled)
    pathCalls = pathCalls + 1
    return realCurrent(self, ignoreEnabled)
end

local counter = ZoneClearerAPI.GetChangeCounter()
for _ = 1, 40 do
    eq(ZoneClearerAPI.GetChangeCounter(), counter, "polling the change counter does not move it")
end
eq(pathCalls, 0, "polling the change counter does not rebuild the trail")

local trailA = ZoneClearerAPI.GetTrail(12)
local trailB = ZoneClearerAPI.GetTrail(12)
eq(trailB, trailA, "a repeated trail read returns the cached trail")
eq(pathCalls, 0, "a cached trail read does not ask the walker again")
ok(#trailA.points >= 2, "the shared trail still has points while the map trail is off")

ZoneClearerAPI:NoteChanged()
local trailC = ZoneClearerAPI.GetTrail(12)
ok(trailC ~= trailA, "a route change drops the cached trail")
eq(pathCalls, 0, "rebuilding the shared trail reuses the path already found")

local arrowWorst = 0
for i = 1, 20 do
    player.x = 41.8 + i * 0.02
    local t0 = os.clock()
    PF:GetActivePath(1413, player.x, player.y, stop)
    ZoneClearerAPI.GetChangeCounter()
    ZoneClearerAPI.GetNextStops(5)
    ZoneClearerAPI.GetTrail(12)
    ZoneClearerAPI.GetQuestAreas(4)
    local dt = os.clock() - t0
    if dt > arrowWorst then arrowWorst = dt end
end
ok(arrowWorst < 0.004, string.format("arrow and shared route reads stay under 4 ms (worst %.4fs)", arrowWorst))
print(string.format("steady reads worst=%.4fs", arrowWorst))

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.19", 1, true), "CHANGELOG has a 1.15.19 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("hitch_11519_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
