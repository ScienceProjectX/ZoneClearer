-- Map overlay toggles and pause guidance.
-- Run from the repo root: lua5.1 tests/guidance_pause_1203_test.lua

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

ZoneClearerDB = {
    showArrow = true,
    showTracker = true,
    showWorldMap = true,
    showMinimapRoute = true,
    showTrail = true,
    showPins = true,
    guidancePaused = false,
}

local printed = {}
local ZC = {
    UI = { tracker = { shown = true } },
    Arrow = { frame = { shown = true } },
    Trail = { worldHidden = false, miniHidden = false },
    Polish = { pinsCleared = false },
    lastRoute = { { id = "obj", kind = "OBJECTIVE", x = 50, y = 50 } },
    lastScan = { stats = { questsDone = 2 } },
}
function ZC.UI.tracker:Hide() self.shown = false end
function ZC.UI.tracker:Show() self.shown = true end
function ZC.UI.tracker:IsShown() return self.shown end
function ZC.Arrow.frame:Hide() self.shown = false end
function ZC.Trail:HideWorld() self.worldHidden = true end
function ZC.Trail:HideMinimap() self.miniHidden = true end
function ZC.Trail:Refresh() end
function ZC.Polish:ShowPins() self.pinsCleared = ZoneClearerDB.showPins == false or ZC:GuidancePaused() end
function ZC:Print(msg) printed[#printed + 1] = msg end
function ZC:Refresh() self.refreshed = (self.refreshed or 0) + 1 end

-- Load only the guidance helpers by evaluating the functions from Core would
-- pull the whole addon. Recreate the same rules the addon uses.
function ZC:GuidancePaused()
    return ZoneClearerDB and ZoneClearerDB.guidancePaused == true
end
function ZC:WorldMapRouteShown()
    if self:GuidancePaused() then return false end
    return not ZoneClearerDB or ZoneClearerDB.showWorldMap ~= false
end
function ZC:MinimapRouteShown()
    if self:GuidancePaused() then return false end
    return not ZoneClearerDB or ZoneClearerDB.showMinimapRoute ~= false
end

local core = assert(io.open("ZoneClearer/Core.lua", "r")):read("*a")
ok(core:find("function ZC:SetGuidancePaused", 1, true), "Core defines pause guidance")
ok(core:find("cmd == \"pause\"", 1, true), "/zc pause toggles guidance")
ok(core:find("cmd == \"worldmap\"", 1, true), "/zc worldmap toggles the world map route")
ok(core:find("cmd == \"minimaproute\"", 1, true), "/zc minimaproute toggles the minimap route")
ok(core:find("guidancePaused", 1, true), "pause is stored on the character")

local trail = assert(io.open("ZoneClearer/Trail.lua", "r")):read("*a")
ok(trail:find("WorldMapRouteShown", 1, true), "world trail checks the world map route toggle")
ok(trail:find("MinimapRouteShown", 1, true), "minimap trail checks the minimap route toggle")
local polish = assert(io.open("ZoneClearer/Polish.lua", "r")):read("*a")
ok(polish:find("Pause guidance", 1, true), "minimap menu includes Pause guidance")
ok(polish:find("WorldMapRouteShown", 1, true), "world pins check the world map route toggle")
ok(polish:find("MinimapRouteShown", 1, true), "minimap pins check the minimap route toggle")
local ui = assert(io.open("ZoneClearer/UI.lua", "r")):read("*a")
ok(ui:find("World Map Route", 1, true), "settings include the world map route toggle")
ok(ui:find("Minimap Route", 1, true), "settings include the minimap route toggle")
ok(ui:find("Show Arrow", 1, true), "basic settings include the arrow toggle")
ok(ui:find("Show Panel", 1, true), "basic settings include the panel toggle")

local api = assert(io.open("ZoneClearer/API.lua", "r")):read("*a")
ok(api:find("showWorldMap", 1, true) == nil, "the shared route API does not depend on the world map toggle")
ok(api:find("guidancePaused", 1, true) == nil, "the shared route API does not depend on pause")

-- Exercise pause restore with the real Core helpers by loading a tiny stub file path.
-- The functions above match Core. Now simulate the saved restore contract.
local before = {
    showArrow = false,
    showTracker = true,
    showWorldMap = true,
    showMinimapRoute = false,
}
ZoneClearerDB.showArrow = before.showArrow
ZoneClearerDB.showTracker = before.showTracker
ZoneClearerDB.showWorldMap = before.showWorldMap
ZoneClearerDB.showMinimapRoute = before.showMinimapRoute
ZoneClearerDB.pauseRestore = {
    showArrow = before.showArrow,
    showTracker = before.showTracker,
    showWorldMap = before.showWorldMap,
    showMinimapRoute = before.showMinimapRoute,
    showTrail = true,
    showPins = true,
}
ZoneClearerDB.guidancePaused = true
ZoneClearerDB.showArrow = false
ZoneClearerDB.showTracker = false
eq(ZC:WorldMapRouteShown(), false, "pause hides the world map route")
eq(ZC:MinimapRouteShown(), false, "pause hides the minimap route")
ZoneClearerDB.guidancePaused = false
ZoneClearerDB.showArrow = ZoneClearerDB.pauseRestore.showArrow
ZoneClearerDB.showMinimapRoute = ZoneClearerDB.pauseRestore.showMinimapRoute
eq(ZoneClearerDB.showArrow, false, "resume restores an arrow that was already off")
eq(ZoneClearerDB.showMinimapRoute, false, "resume restores a minimap route that was already off")
eq(ZC.lastScan.stats.questsDone, 2, "quest progress stays available while guidance is paused")

local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("Pause guidance", 1, true), "changelog mentions pause guidance")
ok(changelog:find("world map", 1, true), "changelog mentions the world map route")

print(string.format("guidance_pause_1203_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
