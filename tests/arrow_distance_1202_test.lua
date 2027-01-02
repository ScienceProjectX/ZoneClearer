-- Arrow distance follows the player for every stop kind, and a cross-map stop
-- does not keep a frozen yard count.
-- Run from the repo root: lua5.1 tests/arrow_distance_1202_test.lua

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

local function vec(x, y)
    return { x = x, y = y, GetXY = function(self) return self.x, self.y end }
end
function CreateVector2D(x, y) return vec(x, y) end

-- Simple world: 100 map units = 1000 yards on each axis, origin at 0.
local player = { map = 1456, x = 40.0, y = 40.0 }
local stale = { map = 1456, x = 55.0, y = 50.0, hold = false }
C_Map = {
    GetBestMapForUnit = function() return player.map end,
    GetPlayerMapPosition = function(mapID)
        if stale.hold and mapID == stale.map then
            return vec(stale.x / 100, stale.y / 100)
        end
        if mapID ~= player.map then return nil end
        return vec(player.x / 100, player.y / 100)
    end,
    GetWorldPosFromMapPos = function(mapID, pos)
        local mx, my = pos:GetXY()
        -- Offset Thunder Bluff so a Mulgore position does not land on it.
        local ox = (mapID == 1456) and 5000 or 0
        return 1, vec(ox + mx * 1000, my * 1000)
    end,
    GetMapPosFromWorldPos = function(_, world, mapID)
        local wx, wy = world:GetXY()
        local ox = (mapID == 1456) and 5000 or 0
        local mx, my = (wx - ox) / 1000, wy / 1000
        if mx < 0 or my < 0 or mx > 1 or my > 1 then return mapID, nil end
        return mapID, vec(mx, my)
    end,
    GetMapWorldSize = function() return 1000, 1000 end,
    GetMapInfo = function(mapID)
        if mapID == 1456 then return { name = "Thunder Bluff" } end
        if mapID == 1412 then return { name = "Mulgore" } end
        return { name = "Zone" }
    end,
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
    function r:SetRotation() end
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
ZoneClearerDB = { showArrow = true, showTrail = false, targetMapID = 1456 }

local ZC = {}
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Arrow.lua"))("ZoneClearer", ZC)
ZC.QuestData.zoneNames = ZC.QuestData.zoneNames or {}

local function yardsOf(text)
    text = (text or ""):gsub("|c%x%x%x%x%x%x%x%x", "")
    return tonumber(text:match("(%d+) yds"))
end

ZC.Arrow:Create()
local kinds = {
    { kind = "OBJECTIVE", name = "Plainstrider Menace", badge = "OBJECTIVE" },
    { kind = "PET", name = "Brown Prairie Dog", badge = "PET", sublabel = "Vendor: Halpa" },
    { kind = "RECIPE", name = "Recipe", badge = "RECIPE" },
    { kind = "FLIGHT", name = "Thunder Bluff", badge = "FLIGHT" },
    { kind = "GUARDFLAG", name = "Guard directions: Bank", badge = "GUARD" },
    { kind = "HEARTH", name = "Hearth to inn", badge = "HEARTH" },
}

for i = 1, #kinds do
    local stop = kinds[i]
    stop.id = "stop_" .. stop.kind
    stop.mapID = 1456
    stop.x, stop.y = 62.0, 58.4
    stop.routeX, stop.routeY = 62.0, 58.4
    player.map, player.x, player.y = 1456, 40.0, 40.0
    stale.hold = false
    ZC.Arrow.lastDistYards = nil
    ZC.Arrow:SetTarget(stop)
    local first = yardsOf(ZC.Arrow.distText.text)
    ok(first and first > 100, stop.kind .. " starts with a live distance")
    player.x, player.y = 50.0, 50.0
    ZC.Arrow:UpdateNavigation()
    local moved = yardsOf(ZC.Arrow.distText.text)
    ok(moved and first and moved ~= first, stop.kind .. " distance changes after the player moves")
    ok(moved and moved < first, stop.kind .. " distance drops as the player walks closer")
end

-- Halpa is in Thunder Bluff. A stale city-map read must not freeze the yards
-- while the player is walking around Mulgore.
player.map, player.x, player.y = 1412, 45.0, 40.0
stale.hold = true
stale.map, stale.x, stale.y = 1456, 55.0, 50.0
local pet = { id = "pet_v_prairie", kind = "PET", name = "Brown Prairie Dog", sublabel = "Vendor: Halpa", badge = "PET", mapID = 1456, x = 62.0, y = 58.4 }
ZC.Arrow:SetTarget(pet)
local cross = ZC.Arrow.distText.text or ""
ok(cross:find("in Thunder Bluff", 1, true), "a pet vendor on another map shows the zone instead of yards")
ok(not cross:find("yds", 1, true), "a cross-map pet stop does not show a yard count")
player.x = 48.0
ZC.Arrow:UpdateNavigation()
ok((ZC.Arrow.distText.text or ""):find("in Thunder Bluff", 1, true), "moving on the other map still shows the zone")

-- A missing position replaces the old yard count.
player.map, player.x, player.y = 1456, 40.0, 40.0
stale.hold = false
ZC.Arrow:SetTarget(pet)
ok(yardsOf(ZC.Arrow.distText.text), "the pet stop shows yards again on its own map")
C_Map.GetPlayerMapPosition = function() return nil end
ZC.Arrow:UpdateNavigation()
ok((ZC.Arrow.distText.text or ""):find("Position unavailable", 1, true), "a missing position is shown instead of the old yards")
ok(not (ZC.Arrow.distText.text or ""):find("yds", 1, true), "a missing position does not keep the previous yard count")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.10", 1, true), "TOC version is 1.20.10")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.20.10", 1, true), "CHANGELOG has a 1.20.10 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("arrow_distance_1202_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
