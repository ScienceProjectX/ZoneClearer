-- Breadcrumb visibility: circular texture dots, map layering, path fallbacks, and diag.
-- Run from the repo root: lua5.1 tests/trail_visibility_test.lua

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
local function near(actual, expected, tol, label)
    tol = tol or 0.001
    if type(actual) ~= "number" or math.abs(actual - expected) > tol then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

local function NewRegion(kind, parent)
    local r = {
        kind = kind,
        parent = parent,
        shown = true,
        points = {},
        width = 0,
        height = 0,
        scripts = {},
        children = {},
        frameLevel = 1,
        masks = {},
    }
    function r:SetSize(w, h) self.width, self.height = w, h end
    function r:GetWidth() return self.width or 0 end
    function r:GetHeight() return self.height or 0 end
    function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function r:ClearAllPoints() self.points = {} end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:EnableMouse() end
    function r:SetAllPoints() end
    function r:SetFrameLevel(level) self.frameLevel = level end
    function r:GetFrameLevel() return self.frameLevel or 1 end
    function r:SetScript(name, fn) self.scripts[name] = fn end
    function r:HookScript(name, fn)
        local prev = self.scripts[name]
        self.scripts[name] = function(...)
            if prev then prev(...) end
            fn(...)
        end
    end
    function r:SetColorTexture(cr, cg, cb, ca) self.color = { cr, cg, cb, ca } end
    function r:SetTexture(path) self.texture = path end
    function r:SetVertexColor(cr, cg, cb, ca) self.vertex = { cr, cg, cb, ca } end
    function r:SetDrawLayer(layer, sub) self.layer, self.subLevel = layer, sub end
    function r:CreateTexture(_, layer, _, sub)
        local tx = NewRegion("Texture", self)
        tx.layer, tx.subLevel = layer, sub
        self.children[#self.children + 1] = tx
        return tx
    end
    function r:CreateMaskTexture()
        local mask = NewRegion("Mask", self)
        self.children[#self.children + 1] = mask
        return mask
    end
    function r:AddMaskTexture(mask) self.masks[#self.masks + 1] = mask end
    function r:CreateLine()
        error("CreateLine dots must not be used")
    end
    return r
end

function CreateFrame(_, name, parent)
    local f = NewRegion("Frame", parent)
    f.name = name
    return f
end

local hooks = {}
function hooksecurefunc(tbl, name, fn)
    hooks[#hooks + 1] = { tbl = tbl, name = name, fn = fn }
    local orig = tbl[name]
    tbl[name] = function(...)
        if orig then orig(...) end
        fn(...)
    end
end

C_Map = { GetMapWorldSize = function() return 1000, 1000 end }
function GetTime() return 10 end
function GetPlayerFacing() return 0 end
function GetCVar() return "0" end

local canvas = NewRegion("Frame")
canvas.frameLevel = 12
canvas.width, canvas.height = 1000, 668
function canvas:GetWidth() return self.width end
function canvas:GetHeight() return self.height end

WorldMapFrame = NewRegion("Frame")
WorldMapFrame.shown = true
WorldMapFrame.mapID = 1413
function WorldMapFrame:IsShown() return self.shown end
function WorldMapFrame:GetCanvas() return canvas end
function WorldMapFrame:GetMapID() return self.mapID end
function WorldMapFrame:SetMapID(id) self.mapID = id end
function WorldMapFrame:OnMapChanged() end

Minimap = NewRegion("Frame")
Minimap.frameLevel = 3
Minimap.width = 140
function Minimap:GetWidth() return self.width end
function Minimap:GetZoom() return 0 end

ZoneClearerDB = { showTrail = true, targetMapID = 1413 }

local ZC = {}
assert(loadfile("ZoneClearer/Trail.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
local Trail = ZC.Trail
local PF = ZC.Pathfinder

local trailSrc = assert(io.open("ZoneClearer/Trail.lua", "r")):read("*a")
eq(trailSrc:find("CreateLine", 1, true), nil, "Trail.lua no longer draws CreateLine dots")
ok(trailSrc:find("CreateTexture", 1, true), "Trail.lua draws pooled CreateTexture dots")
ok(trailSrc:find("TempPortraitAlphaMask", 1, true), "Trail.lua masks dots into circles")
local uiSrc = assert(io.open("ZoneClearer/UI.lua", "r")):read("*a")
ok(uiSrc:find("ZC.Trail._worldSig = nil", 1, true), "Map Trail checkbox invalidates the world trail signature")
ok(uiSrc:find("ZC.Trail._miniWalk = nil", 1, true), "Map Trail checkbox invalidates the minimap walk signature")
ok(uiSrc:find("Trail status:", 1, true) or uiSrc:find("DiagStatus", 1, true), "diagnostics include Trail status")

Trail:Create()
ok(Trail.worldFrame ~= nil, "world trail frame is created")
ok(Trail.miniFrame ~= nil, "minimap trail frame is created")
eq(Trail.worldFrame.frameLevel, 12 + 2100, "world trail frame sits above map tiles")
eq(Trail.miniFrame.frameLevel, 3 + 10, "minimap trail frame sits above minimap terrain")

local hookedSetMapID, hookedOnMapChanged = false, false
for i = 1, #hooks do
    if hooks[i].tbl == WorldMapFrame and hooks[i].name == "SetMapID" then hookedSetMapID = true end
    if hooks[i].tbl == WorldMapFrame and hooks[i].name == "OnMapChanged" then hookedOnMapChanged = true end
end
eq(hookedSetMapID, true, "WorldMapFrame.SetMapID is hooked")
eq(hookedOnMapChanged, true, "WorldMapFrame.OnMapChanged is hooked")

ZC.QuestData = {
    GetPlayerPosOnMap = function(_, mapID) return mapID, 49.9, 76.0 end,
    GetPlayerZoneMap = function() return 1413 end,
    GetPlayerMapAndPos = function() return 1413, 49.9, 76.0 end,
}
ZC.lastArrowTarget = {
    id = "ruined_scroll",
    name = "The Ruined Scroll",
    kind = "OBJECTIVE",
    mapID = 1413,
    x = 56.4,
    y = 76.0,
}
ZC.Arrow = { inArea = false, IsPlayerInInstance = function() return false end }

PF:InstallMockGrid({
    mapID = 1413, width = 20, height = 20, cellYards = 50, blocked = {}, roads = {},
})
local path, mapID = Trail:CurrentPath()
ok(path and path.points and #path.points >= 2, "CurrentPath returns a drawable path for the Barrens stop")
eq(mapID, 1413, "CurrentPath uses the locked Barrens map")

Trail:Refresh()
ok((Trail.worldDotCount or 0) > 0, "world map trail places visible dots")
ok((Trail.miniDotCount or 0) > 0, "minimap trail places visible dots")

local worldDot = Trail.worldDots[1]
ok(worldDot and worldDot.fill and worldDot.outline, "world dots are outline+fill texture pairs")
eq(worldDot.kind, "texture", "world dots are textures, not lines")
eq(worldDot.outline.width, 8, "world outline is 8x8")
eq(worldDot.fill.width, 5, "world fill is 5x5")
eq(worldDot.outline.layer, "OVERLAY", "world outline uses OVERLAY")
eq(worldDot.outline.subLevel, 1, "world outline is OVERLAY sublevel 1")
eq(worldDot.fill.subLevel, 2, "world fill is OVERLAY sublevel 2")
near(worldDot.fill.color[1], 1.0, 0.001, "world fill red is 1.0")
near(worldDot.fill.color[2], 0.18, 0.001, "world fill green is 0.18")
near(worldDot.fill.color[3], 0.18, 0.001, "world fill blue is 0.18")
near(worldDot.outline.color[1], 0.08, 0.001, "world outline red is 0.08")
ok(#worldDot.fill.masks > 0, "world fill is masked into a circle")
eq(worldDot.fill.masks[1].texture, "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask", "circle mask uses TempPortraitAlphaMask")

local miniDot = Trail.miniDots[1]
ok(miniDot and miniDot.fill and miniDot.outline, "minimap dots are outline+fill texture pairs")
eq(miniDot.outline.width, 7, "minimap outline is 7x7")
eq(miniDot.fill.width, 4, "minimap fill is 4x4")
near(miniDot.fill.color[1], 1.0, 0.001, "minimap fill is bright red")

-- Auto-zone: targetMapID nil still resolves from the stop / current zone.
ZoneClearerDB.targetMapID = nil
ZC.currentZoneMapID = 1413
local autoPath, autoMap = Trail:CurrentPath()
ok(autoPath and autoPath.points and #autoPath.points >= 2, "auto-zone CurrentPath still returns a path")
eq(autoMap, 1413, "auto-zone CurrentPath falls back to the stop/current map")

-- Checkbox-style invalidation redraws after a stale signature.
ZoneClearerDB.targetMapID = 1413
Trail._worldSig = "stale"
Trail._miniWalk = 1
Trail:Refresh()
ok(Trail._worldSig ~= "stale", "Refresh invalidates the world trail signature")
ok((Trail.worldDotCount or 0) > 0, "Refresh redraws world dots after invalidation")

WorldMapFrame:SetMapID(1412)
eq(Trail._worldVisible, false, "changing the open World Map hides a trail for another zone")
WorldMapFrame:SetMapID(1413)
ok((Trail.worldDotCount or 0) > 0, "returning to the trail map redraws world dots")

-- Live nav: GetActivePath must return a fallback path while A* is still computing.
PF:ClearMockGrid()
PF.active = nil
PF.job = nil
PF.pendingActive = nil
_G.ShortestPathForeverPathData = { [1] = { packed = { grid = {} }, grid = {} } }
ok(PF:HasNavData(), "stub continent table counts as nav data")
local live = PF:GetActivePath(1413, 49.9, 76.0, ZC.lastArrowTarget)
ok(live and live.points and #live.points >= 2, "GetActivePath returns a path while nav A* is computing")
eq(live.fallback, true, "in-flight nav path starts as a straight-line fallback")

local refreshed = 0
local origRefresh = Trail.Refresh
Trail.Refresh = function(self, ...)
    refreshed = refreshed + 1
    Trail._worldSig = nil
    Trail._miniWalk = nil
    return origRefresh(self, ...)
end
Trail._worldSig = "keep"
Trail._miniWalk = 99
PF:NotifyActivePathReady()
ok(refreshed >= 1, "path completion notifies Trail:Refresh")
eq(Trail._miniWalk ~= 99, true, "path completion invalidates the minimap walk signature")
Trail.Refresh = origRefresh

local status = Trail:DiagStatus()
ok(status:find("Trail status:", 1, true), "diag status starts with Trail status:")
ok(status:find("path=", 1, true), "diag status includes path point count")
ok(status:find("worldDots=", 1, true), "diag status includes world dot count")
ok(status:find("miniDots=", 1, true), "diag status includes minimap dot count")

print(string.format("trail_visibility_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
