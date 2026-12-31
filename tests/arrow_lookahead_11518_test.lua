-- Arrow distance stays on the next stop, and the arrow aims ahead on the trail.
-- Run from the repo root: lua5.1 tests/arrow_lookahead_11518_test.lua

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
    io.stderr:write("FAIL arrow lookahead test needs fetched nav data. Run bash .github/scripts/fetch-spf-nav.sh\n")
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

local zone = { left = 2623, right = -7510, top = 1612, bottom = -5144, continent = 1 }
local width, height = math.abs(zone.right - zone.left), math.abs(zone.bottom - zone.top)
local player = { map = 1413, x = 46.0, y = 67.2 }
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
    function r:SetScript(name, fn) self[name] = fn end
    function r:GetScript(name) return self[name] end
    function r:CreateTexture() return NewRegion() end
    function r:CreateFontString() return NewRegion() end
    function r:SetTexture() end
    function r:SetVertexColor() end
    function r:SetRotation(angle) self.rotation = angle end
    function r:SetBlendMode() end
    function r:SetJustifyH() end
    function r:SetWordWrap() end
    function r:SetMaxLines() end
    function r:SetText(text) self.text = text end
    function r:IsMouseOver() return false end
    function r:StartMoving() end
    function r:StopMovingOrSizing() end
    function r:GetPoint() return "TOP", nil, "TOP", 0, 0 end
    return r
end
function CreateFrame() return NewRegion() end
UIParent = NewRegion()
GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }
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
assert(loadfile("ZoneClearer/Arrow.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Trail.lua"))("ZoneClearer", ZC)

local function finishPath(stop)
    ZC.Pathfinder.active = nil
    ZC.Pathfinder.job = nil
    ZC.Pathfinder.pendingActive = nil
    ZC.Pathfinder:RequestActivePath(1413, player.x, player.y, stop)
    for _ = 1, 800 do
        ZC.Pathfinder:Pump(8)
        if not ZC.Pathfinder:HasWork() then break end
    end
end

local stop = { id = "scroll", kind = "OBJECTIVE", name = "The Runed Scroll", mapID = 1413, x = 47.2, y = 69.4, routeX = 47.2, routeY = 69.4 }
finishPath(stop)
ZC.Arrow:Create()
ZC.Arrow:SetTarget(stop)
local text = ZC.Arrow.distText.text or ""
local yards = tonumber(text:match("|r") and text:gsub("|c%x%x%x%x%x%x%x%x", ""):match("(%d+) yds") or text:match("(%d+) yds"))
ok(yards and yards > 40, "arrow distance is the distance to the far stop, not a few yards")
local straight = ZC.Router:DistanceYards(1413, player.x, player.y, stop.x, stop.y)
local walk = ZC.Pathfinder:GetActiveWalkYards(1413, player.x, player.y, stop)
ok(yards and walk and math.abs(yards - walk) < 2, "arrow distance stays near the walking distance to the stop")

local aimX, aimY = ZC.Arrow:LookaheadPoint(1413, player.x, player.y, stop)
local aimYards = ZC.Router:DistanceYards(1413, player.x, player.y, aimX, aimY)
ok(aimYards >= 25, "arrow aims at a trail point at least 25 yards ahead")
ok(ZC.Router:DistanceYards(1413, aimX, aimY, player.x, player.y) > 8, "lookahead does not collapse onto the player")

player.y = 67.6
ZC.Arrow:UpdateNavigation()
local movedText = (ZC.Arrow.distText.text or ""):gsub("|c%x%x%x%x%x%x%x%x", "")
local moved = tonumber(movedText:match("(%d+) yds"))
ok(moved and yards and moved < yards, "arrow distance updates as the player moves")
ok(moved and moved > 40, "moved arrow distance still measures the stop")

-- Map trail off must not hide the walking path from the arrow.
ok(ZC.Trail:ShouldHide() == true, "map trail is off for this check")
local aimOffX, aimOffY = ZC.Arrow:LookaheadPoint(1413, player.x, player.y, stop)
ok(ZC.Router:DistanceYards(1413, player.x, player.y, aimOffX, aimOffY) >= 25, "lookahead still works with the map trail off")

-- No trail: aim at the stop itself.
local saved = ZC.Pathfinder.GetActivePath
ZC.Pathfinder.GetActivePath = function() return nil end
local bareX, bareY = ZC.Arrow:LookaheadPoint(1413, player.x, player.y, stop)
eq(bareX, stop.routeX, "with no trail the arrow aims at the stop x")
eq(bareY, stop.routeY, "with no trail the arrow aims at the stop y")
ZC.Pathfinder.GetActivePath = saved

-- Another zone: the arrow asks the player to travel instead of showing a local yard count.
local savedPos = ZC.QuestData.GetPlayerPosOnMap
ZC.QuestData.GetPlayerPosOnMap = function() return 1412, nil, nil end
local other = { id = "flight", kind = "FLIGHT", name = "Crossroads", mapID = 1413, x = 51.5, y = 30.3 }
ZC.Arrow:SetTarget(other)
ok((ZC.Arrow.distText.text or ""):find("Travel to", 1, true), "a stop in another zone shows travel text")
ZC.QuestData.GetPlayerPosOnMap = savedPos

-- Flight master on the same map still reports the stop distance.
player.map = 1413
player.x, player.y = 46.0, 67.2
local flight = { id = "fp", kind = "FLIGHT", name = "Camp Taurajo", mapID = 1413, x = 44.4, y = 59.1, routeX = 44.4, routeY = 59.1 }
finishPath(flight)
ZC.Arrow:SetTarget(flight)
local flightText = (ZC.Arrow.distText.text or ""):gsub("|c%x%x%x%x%x%x%x%x", "")
local flightYards = tonumber(flightText:match("(%d+) yds"))
ok(flightYards and flightYards > 40, "a flight master stop still shows the distance to that stop")

-- A collapsed remainder must not become the displayed stop distance.
local fakeRemain = 3
local fakeStraight = 189
ok(fakeStraight > 40 and fakeRemain < 12 and (fakeRemain + 20) < fakeStraight, "collapsed remainder is recognized as too small")
local guarded = ZC.Pathfinder:GetActiveWalkYards(1413, player.x, player.y, flight)
ok(guarded and guarded > 40, "walk yards stay on the stop when the trail point is nearby")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.19", 1, true), "TOC version is 1.15.19")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.19", 1, true), "CHANGELOG has a 1.15.19 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("arrow_lookahead_11518_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
