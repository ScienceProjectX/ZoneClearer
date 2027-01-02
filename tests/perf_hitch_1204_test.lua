-- Moving updates must stay cheap, and the arrow distance must stay live.
-- Run from the repo root: lua5.1 tests/perf_hitch_1204_test.lua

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
    io.stderr:write("FAIL perf test needs fetched nav data. Run bash .github/scripts/fetch-spf-nav.sh\n")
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
}

local function vec(x, y)
    return { x = x, y = y, GetXY = function(self) return self.x, self.y end }
end
function CreateVector2D(x, y) return vec(x, y) end

local zone = { left = 2623, right = -7510, top = 1612, bottom = -5144, continent = 1 }
local width, height = math.abs(zone.right - zone.left), math.abs(zone.bottom - zone.top)
local player = { map = 1413, x = 45.0, y = 36.0 }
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
    GetMapInfo = function() return { name = "The Barrens" } end,
}
function GetTime() return os.clock() end
function GetPlayerFacing() return 0 end
function IsInInstance() return false end
function debugprofilestop() return os.clock() * 1000 end

local function NewRegion()
    local r = { shown = true, text = "" }
    function r:SetSize() end
    function r:SetWidth() end
    function r:SetHeight() end
    function r:GetWidth() return 272 end
    function r:GetHeight() return 84 end
    function r:SetPoint() end
    function r:ClearAllPoints() end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:EnableMouse() end
    function r:SetMovable() end
    function r:RegisterForDrag() end
    function r:SetClampedToScreen() end
    function r:SetFrameStrata() end
    function r:SetBackdrop() end
    function r:SetBackdropColor() end
    function r:SetBackdropBorderColor() end
    function r:SetJustifyH() end
    function r:SetWordWrap() end
    function r:SetMaxLines() end
    function r:SetBlendMode() end
    function r:SetScript(name, fn) self[name] = fn end
    function r:CreateTexture() return NewRegion() end
    function r:CreateFontString() return NewRegion() end
    function r:SetTexture() end
    function r:SetVertexColor() end
    function r:SetRotation() end
    function r:SetText(text) self.text = text end
    function r:SetAllPoints() end
    function r:SetAlpha() end
    function r:GetPoint() return "TOP", nil, "TOP", 0, 0 end
    return r
end
function CreateFrame() return NewRegion() end
UIParent = NewRegion()

ZoneClearerDB = { showArrow = true, showTrail = false, targetMapID = 1413, debugLogging = true }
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
assert(loadfile("ZoneClearer/Mesas.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Debug.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Arrow.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/API.lua"))("ZoneClearer", ZC)

local PF = ZC.Pathfinder
local stop = { id = "crossroads", kind = "OBJECTIVE", mapID = 1413, x = 51.5, y = 30.4, routeX = 51.5, routeY = 30.4 }
ZC.lastArrowTarget = stop
ZC.lastRoute = { stop }
ZC.currentZoneMapID = 1413
ZC.Arrow:Create()
ZC.Arrow:SetTarget(stop)

-- Warm the first path so later moving updates are the steady case.
PF:RequestActivePath(1413, player.x, player.y, stop)
local warm = 0
while PF:HasWork() and warm < 30000 do
    PF:Pump(PF.FRAME_MS)
    warm = warm + 1
end
ok(warm < 30000, "the warmup path finishes")

local function yardsOf(text)
    text = (text or ""):gsub("|c%x%x%x%x%x%x%x%x", "")
    return tonumber(text:match("(%d+) yds"))
end
ZC.Arrow:UpdateNavigation()
local firstYards = yardsOf(ZC.Arrow.distText.text)
ok(firstYards and firstYards > 20, "the arrow starts with a live distance")

-- Same-map position reads while moving must stay cheap.
collectgarbage("collect")
local mem0 = collectgarbage("count")
local t0 = os.clock()
for i = 1, 80 do
    player.x = 45.0 + i * 0.01
    ZC.QuestData:GetPlayerPosOnMap(1413)
end
local posMs = (os.clock() - t0) * 1000
local posAlloc = collectgarbage("count") - mem0
ok(posMs < 8, string.format("80 same-map position reads stay under 8 ms (%.2f ms)", posMs))
ok(posAlloc < 40, string.format("80 same-map position reads stay under 40 KB (%.1f KB)", posAlloc))

-- Walking updates: arrow + path trim, no full zone scan.
local scanCalls = 0
ZC.QuestData.ScanZone = function()
    scanCalls = scanCalls + 1
    return { mapID = 1413, stops = {} }
end
local worst = 0
local worstAlloc = 0
player.x, player.y = 45.0, 36.0
ZC.Arrow:UpdateNavigation()
firstYards = yardsOf(ZC.Arrow.distText.text)
for i = 1, 40 do
    player.x = 45.0 + i * 0.02
    collectgarbage("collect")
    local before = collectgarbage("count")
    local start = os.clock()
    local curMap, px, py = ZC.QuestData:GetPlayerPosOnMap(stop.mapID)
    PF:GetActivePath(curMap, px, py, stop)
    ZC.Arrow:UpdateNavigation()
    ZoneClearerAPI.GetChangeCounter()
    ZoneClearerAPI.GetRouteSnapshot()
    local dt = (os.clock() - start) * 1000
    local alloc = collectgarbage("count") - before
    if dt > worst then worst = dt end
    if alloc > worstAlloc then worstAlloc = alloc end
end
ok(scanCalls == 0, "a moving arrow update does not scan the zone")
ok(worst < 4, string.format("one moving update stays under 4 ms (worst %.2f ms)", worst))
ok(worstAlloc < 25, string.format("one moving update stays under 25 KB (worst %.1f KB)", worstAlloc))
local movedYards = yardsOf(ZC.Arrow.distText.text)
ok(movedYards and firstYards and movedYards ~= firstYards, "the arrow distance changes while the player walks")

-- Cost cache survives a short walk, so a replan does not queue hundreds of searches.
PF.costCache, PF.costCacheN, PF.costQueue, PF.costQueueHead, PF.costQueued = {}, 0, {}, 1, {}
PF:TravelCost(1413, 45.0, 36.0, 51.5, 30.4)
local queued = 0
for i = PF.costQueueHead or 1, #(PF.costQueue or {}) do
    if PF.costQueue[i] then queued = queued + 1 end
end
-- Fill the cache as if the search finished.
local keyReady = true
if queued > 0 then
    -- Mark the snapped query cached by asking again after a fake fill.
    local item = PF.costQueue[PF.costQueueHead]
    if item then
        PF.costCache[item.key] = { cost = 100, walk = 100, fallback = false }
        PF.costQueued[item.key] = nil
        PF.costQueue = {}
        PF.costQueueHead = 1
    end
end
local _, _, fallback = PF:TravelCost(1413, 45.05, 36.02, 51.5, 30.4)
eq(fallback, false, "a short walk reuses the snapped walking cost")
local queuedAfter = 0
for i = PF.costQueueHead or 1, #(PF.costQueue or {}) do
    if PF.costQueue[i] then queuedAfter = queuedAfter + 1 end
end
eq(queuedAfter, 0, "a short walk does not queue another path search")

-- Cross-map reads still convert from the live position, and a later move updates.
player.map, player.x, player.y = 1412, 45.0, 40.0
C_Map.GetMapWorldSize = function(mapID)
    if mapID == 1413 then return width, height end
    return 4000, 2666
end
-- Keep the Barrens conversion stub: other-map reads convert through world coords.
local m1, x1 = ZC.QuestData:GetPlayerPosOnMap(1413)
player.x = 48.0
local m2, x2 = ZC.QuestData:GetPlayerPosOnMap(1413)
ok(x1 and x2 and x1 ~= x2, "a cross-map position keeps changing while the player moves")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.10", 1, true), "TOC version is 1.20.10")
print(string.format("moving worst=%.2fms alloc=%.1fKB pos=%.2fms", worst, worstAlloc, posMs))
print(string.format("perf_hitch_1204_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
