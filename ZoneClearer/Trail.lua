-- ZoneClearer World Map and Minimap breadcrumb trails.
-- Copyright (C) 2026 Shaun Achée
--
-- This program is free software: you can redistribute it and/or modify
-- it under the terms of the GNU General Public License as published by
-- the Free Software Foundation, either version 3 of the License, or
-- (at your option) any later version.

local addonName, ZC = ...

local Trail = {}
ZC.Trail = Trail

Trail.DOT_SPACING = 9
Trail.DOT_SIZE = 4
Trail.WORLD_DOT_SPACING = 11
Trail.MINI_DOT_SPACING = 10
Trail.WORLD_OUTLINE_SIZE = 8
Trail.WORLD_FILL_SIZE = 5
Trail.MINI_OUTLINE_SIZE = 7
Trail.MINI_FILL_SIZE = 4
Trail.MAX_DOTS = 180
Trail.NEXT_DOTS = 40
Trail.WORLD_FRAME_BOOST = 2100
Trail.MINI_FRAME_BOOST = 10

-- Bright red fill with a dark outline so dots stay readable on yellow, white, and dark maps.
Trail.FILL_R, Trail.FILL_G, Trail.FILL_B, Trail.FILL_A = 1.0, 0.18, 0.18, 0.98
Trail.OUTLINE_R, Trail.OUTLINE_G, Trail.OUTLINE_B, Trail.OUTLINE_A = 0.08, 0.02, 0.02, 0.92

local CIRCLE_MASK = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local WHITE_TEX = "Interface\\Buttons\\WHITE8X8"

local floor, sqrt, max, min, abs = math.floor, math.sqrt, math.max, math.min, math.abs

function Trail:Enabled()
    return not (ZoneClearerDB and ZoneClearerDB.showTrail == false)
end

function Trail:ShouldHide(ignoreEnabled)
    if not ignoreEnabled and not self:Enabled() then return true end
    if ZC.GuidancePaused and ZC:GuidancePaused() then return true end
    if ZC.Arrow and ZC.Arrow.IsPlayerInInstance and ZC.Arrow:IsPlayerInInstance() then return true end
    local stop = ZC.lastArrowTarget
    if not stop or stop.kind == "CORPSE" then return true end
    if ZC.Arrow and ZC.Arrow.inArea then return true end
    return false
end

-- Project a 0-100 map coordinate onto a canvas of the given pixel size.
-- World Map origin is top-left; WoW map Y grows south, matching canvas Y down.
function Trail:WorldMapProject(x, y, width, height)
    return (x / 100) * (width or 0), -((y / 100) * (height or 0))
end

-- Minimap offset in pixels from the player at the center.
-- facing is radians from GetPlayerFacing(); rotate is true when rotateMinimap is "1".
-- viewRadius is yards from the player to the minimap edge.
function Trail:MinimapProject(px, py, x, y, mapW, mapH, viewRadius, facing, rotate, mapPixelSize)
    local sx = (mapW or 1000) / 100
    local sy = (mapH or 1000) / 100
    local dxYards = (x - px) * sx
    local dyYards = (y - py) * sy
    -- Map +x is east, +y is south. Minimap +x is right, +y is up before rotation.
    local mx = dxYards
    local my = -dyYards
    if rotate then
        local f = facing or 0
        local c, s = math.cos(f), math.sin(f)
        -- Rotate so the player's facing points up.
        local rx = mx * c - my * s
        local ry = mx * s + my * c
        mx, my = rx, ry
    end
    local radiusPx = (mapPixelSize or 140) / 2
    local scale = radiusPx / max(viewRadius or 100, 1)
    return mx * scale, my * scale
end

function Trail:ClipToCircle(x, y, radius)
    local r = radius or 1
    local d = sqrt(x * x + y * y)
    if d <= r then return x, y, true end
    if d == 0 then return 0, 0, true end
    local s = r / d
    return x * s, y * s, false
end

function Trail:InsideCircle(x, y, radius)
    return (x * x + y * y) <= ((radius or 1) * (radius or 1) + 0.01)
end

local function EnsureDot(dots, index, x, y)
    local d = dots[index]
    if not d then
        d = { x = x, y = y }
        dots[index] = d
    else
        d.x, d.y = x, y
    end
    return d
end

-- Place dots every `spacing` pixels along a projected polyline.
-- When `out` is provided, points are written into that reused table.
function Trail:SampleDotsInto(points, spacing, out)
    spacing = spacing or self.DOT_SPACING
    local dots = out or {}
    if type(points) ~= "table" or #points == 0 then
        for i = 1, #dots do dots[i] = nil end
        return dots
    end
    if #points == 1 then
        EnsureDot(dots, 1, points[1].x, points[1].y)
        for i = 2, #dots do dots[i] = nil end
        return dots
    end
    local carry = 0
    local n = 1
    EnsureDot(dots, 1, points[1].x, points[1].y)
    for i = 2, #points do
        local ax, ay = points[i - 1].x, points[i - 1].y
        local bx, by = points[i].x, points[i].y
        local dx, dy = bx - ax, by - ay
        local seg = sqrt(dx * dx + dy * dy)
        if seg > 0 then
            local dist = spacing - carry
            while dist <= seg do
                local t = dist / seg
                n = n + 1
                EnsureDot(dots, n, ax + dx * t, ay + dy * t)
                dist = dist + spacing
            end
            carry = (carry + seg) % spacing
        end
    end
    local last = points[#points]
    local prev = dots[n]
    if not prev or abs(prev.x - last.x) > 0.5 or abs(prev.y - last.y) > 0.5 then
        n = n + 1
        EnsureDot(dots, n, last.x, last.y)
    end
    for i = n + 1, #dots do dots[i] = nil end
    return dots
end

function Trail:SampleDots(points, spacing)
    return self:SampleDotsInto(points, spacing, {})
end

local function ColorTexture(tex, r, g, b, a)
    if not tex then return end
    if tex.SetColorTexture then
        local ok = pcall(tex.SetColorTexture, tex, r, g, b, a)
        if ok then return end
    end
    if tex.SetTexture then
        pcall(tex.SetTexture, tex, WHITE_TEX)
    end
    if tex.SetVertexColor then
        pcall(tex.SetVertexColor, tex, r, g, b, a)
    end
end

local function CreateLayerTexture(parent, subLevel)
    if not parent or type(parent.CreateTexture) ~= "function" then return nil end
    local ok, tex = pcall(parent.CreateTexture, parent, nil, "OVERLAY", nil, subLevel)
    if ok and tex then return tex end
    ok, tex = pcall(parent.CreateTexture, parent, nil, "OVERLAY")
    if ok and tex then return tex end
    return nil
end

local function MaskCircle(parent, tex)
    if not parent or not tex then return end
    if type(parent.CreateMaskTexture) ~= "function" then return end
    if type(tex.AddMaskTexture) ~= "function" then return end
    local ok, mask = pcall(parent.CreateMaskTexture, parent)
    if not ok or not mask then return end
    if mask.SetTexture then
        pcall(mask.SetTexture, mask, CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    end
    if mask.SetAllPoints then
        pcall(mask.SetAllPoints, mask, tex)
    end
    pcall(tex.AddMaskTexture, tex, mask)
    tex._mask = mask
end

local function HideDot(dot)
    if not dot then return end
    if dot.outline and dot.outline.Hide then dot.outline:Hide() end
    if dot.fill and dot.fill.Hide then dot.fill:Hide() end
    if dot.Hide then dot:Hide() end
end

local function AcquireDot(pool, parent, index, outlineSize, fillSize)
    local dot = pool[index]
    if dot and dot.fill then return dot end
    local outline = CreateLayerTexture(parent, 1)
    local fill = CreateLayerTexture(parent, 2)
    if not outline or not fill then return nil end
    outline:SetSize(outlineSize, outlineSize)
    fill:SetSize(fillSize, fillSize)
    ColorTexture(outline, Trail.OUTLINE_R, Trail.OUTLINE_G, Trail.OUTLINE_B, Trail.OUTLINE_A)
    ColorTexture(fill, Trail.FILL_R, Trail.FILL_G, Trail.FILL_B, Trail.FILL_A)
    MaskCircle(parent, outline)
    MaskCircle(parent, fill)
    if outline.SetDrawLayer then pcall(outline.SetDrawLayer, outline, "OVERLAY", 1) end
    if fill.SetDrawLayer then pcall(fill.SetDrawLayer, fill, "OVERLAY", 2) end
    dot = {
        outline = outline,
        fill = fill,
        kind = "texture",
        Hide = function(self)
            if self.outline and self.outline.Hide then self.outline:Hide() end
            if self.fill and self.fill.Hide then self.fill:Hide() end
        end,
        Show = function(self)
            if self.outline and self.outline.Show then self.outline:Show() end
            if self.fill and self.fill.Show then self.fill:Show() end
        end,
        IsShown = function(self)
            if self.fill and self.fill.IsShown then return self.fill:IsShown() end
            return false
        end,
    }
    pool[index] = dot
    return dot
end

local function PlaceDot(dot, parent, x, y)
    if not dot or not parent then return end
    local function place(tex)
        if not tex then return end
        if tex.ClearAllPoints then tex:ClearAllPoints() end
        if tex.SetPoint then tex:SetPoint("CENTER", parent, "TOPLEFT", x, y) end
        if tex.Show then tex:Show() end
    end
    place(dot.outline)
    place(dot.fill)
end

local function HidePool(pool, from)
    for i = from, #pool do
        HideDot(pool[i])
    end
end

local function CountShown(pool)
    local n = 0
    for i = 1, #(pool or {}) do
        local d = pool[i]
        if d then
            if d.IsShown and d:IsShown() then
                n = n + 1
            elseif d.fill and d.fill.IsShown and d.fill:IsShown() then
                n = n + 1
            elseif d.shown then
                n = n + 1
            end
        end
    end
    return n
end

local function FrameLevelOf(frame, fallback)
    if frame and frame.GetFrameLevel then
        local ok, level = pcall(frame.GetFrameLevel, frame)
        if ok and type(level) == "number" then return level end
    end
    return fallback or 1
end

function Trail:RaiseWorldFrame(canvas)
    if not self.worldFrame then return end
    canvas = canvas or (WorldMapFrame and WorldMapFrame.GetCanvas and WorldMapFrame:GetCanvas())
    local base = FrameLevelOf(canvas, 1)
    if self.worldFrame.SetFrameLevel then
        self.worldFrame:SetFrameLevel(base + (self.WORLD_FRAME_BOOST or 2100))
    end
end

function Trail:RaiseMinimapFrame()
    if not self.miniFrame or not Minimap then return end
    local base = FrameLevelOf(Minimap, 1)
    if self.miniFrame.SetFrameLevel then
        self.miniFrame:SetFrameLevel(base + (self.MINI_FRAME_BOOST or 10))
    end
end

local function OnWorldMapChanged()
    Trail._worldSig = nil
    if WorldMapFrame and ((ZC.FrameOnScreen and ZC.FrameOnScreen(WorldMapFrame)) or (not ZC.FrameOnScreen and WorldMapFrame.IsShown and WorldMapFrame:IsShown())) then
        Trail:RefreshWorld()
    else
        Trail:HideWorld()
        Trail._worldVisible = false
    end
end

function Trail:Create()
    if self.created then return end
    self.created = true
    self.worldDots = {}
    self.miniDots = {}
    self.worldDotCount = 0
    self.miniDotCount = 0

    if WorldMapFrame and WorldMapFrame.GetCanvas then
        local canvas = WorldMapFrame:GetCanvas()
        if canvas then
            local f = CreateFrame("Frame", "ZoneClearerWorldTrail", canvas)
            f:SetAllPoints(canvas)
            self.worldFrame = f
            self:RaiseWorldFrame(canvas)
            f:EnableMouse(false)
            -- hooksecurefunc leaves the map's own click handlers untainted.
            -- HookScript on WorldMapFrame can taint quest selection on the map.
            if type(hooksecurefunc) == "function" then
                if type(WorldMapFrame.Show) == "function" then
                    pcall(hooksecurefunc, WorldMapFrame, "Show", function() Trail:Refresh() end)
                end
                if type(WorldMapFrame.Hide) == "function" then
                    pcall(hooksecurefunc, WorldMapFrame, "Hide", function() Trail:HideWorld() end)
                end
                if type(WorldMapFrame.SetMapID) == "function" then
                    pcall(hooksecurefunc, WorldMapFrame, "SetMapID", OnWorldMapChanged)
                end
                if type(WorldMapFrame.OnMapChanged) == "function" then
                    pcall(hooksecurefunc, WorldMapFrame, "OnMapChanged", OnWorldMapChanged)
                end
            end
        end
    end

    if Minimap then
        local f = CreateFrame("Frame", "ZoneClearerMinimapTrail", Minimap)
        f:SetAllPoints(Minimap)
        self.miniFrame = f
        self:RaiseMinimapFrame()
        f:EnableMouse(false)
        self.miniAccum = 0
        f:SetScript("OnUpdate", function(_, elapsed)
            Trail.miniAccum = (Trail.miniAccum or 0) + (elapsed or 0)
            if Trail.miniAccum < 0.08 then return end
            Trail.miniAccum = 0
            if ZoneClearerDB and ZoneClearerDB.showTrail == false then
                if ZC.Polish and ZC.Polish.ShowPins then pcall(ZC.Polish.ShowPins, ZC.Polish, ZC.lastRoute) end
                return
            end
            local trailStart = ZC.Debug and ZC.Debug.PerfNow and ZC.Debug:PerfNow()
            Trail:RefreshMinimap()
            if trailStart then ZC.Debug:NotePerf("trail", trailStart) end
            if ZC.Polish and ZC.Polish.ShowPins then pcall(ZC.Polish.ShowPins, ZC.Polish, ZC.lastRoute) end
        end)
    end
end

function Trail:HideWorld()
    HidePool(self.worldDots or {}, 1)
    self.worldDotCount = 0
    if self.worldFrame then self.worldFrame:Hide() end
end

function Trail:HideMinimap()
    HidePool(self.miniDots or {}, 1)
    self.miniDotCount = 0
end

function Trail:ResolveMapID(stop)
    local mapID = ZoneClearerDB and ZoneClearerDB.targetMapID
    if mapID then return mapID end
    if stop and stop.mapID then return stop.mapID end
    if ZC.currentZoneMapID then return ZC.currentZoneMapID end
    if ZC.QuestData then
        if ZC.QuestData.GetPlayerZoneMap then
            local zoneMap = ZC.QuestData:GetPlayerZoneMap()
            if zoneMap then return zoneMap end
        end
        if ZC.QuestData.GetPlayerMapAndPos then
            local playerMap = ZC.QuestData:GetPlayerMapAndPos()
            if playerMap then return playerMap end
        end
    end
    return nil
end

local function StraightFallback(mapID, px, py, stop)
    local tx = stop and (stop.routeX or stop.x)
    local ty = stop and (stop.routeY or stop.y)
    if type(px) ~= "number" or type(py) ~= "number" or type(tx) ~= "number" or type(ty) ~= "number" then
        return nil
    end
    return {
        mapID = mapID,
        points = { { x = px, y = py }, { x = tx, y = ty } },
        walkYards = 0,
        fallback = true,
    }
end

function Trail:CurrentPath(ignoreEnabled)
    if self:ShouldHide(ignoreEnabled) then return nil end
    local stop = ZC.lastArrowTarget
    if not stop or not ZC.QuestData then return nil end
    local mapID = self:ResolveMapID(stop)
    if not mapID then return nil end
    local curMap, px, py = ZC.QuestData:GetPlayerPosOnMap(mapID)
    if (not px or not py) and ZC.QuestData.GetPlayerMapAndPos then
        local playerMap, x2, y2 = ZC.QuestData:GetPlayerMapAndPos()
        if x2 and y2 then
            curMap, px, py = playerMap or curMap, x2, y2
        end
    end
    if not px or not py then return nil end
    if stop.mapID and stop.mapID ~= mapID then
        if curMap == stop.mapID or (ZC.currentZoneMapID and ZC.currentZoneMapID == stop.mapID) then
            mapID = stop.mapID
            local m2, x2, y2 = ZC.QuestData:GetPlayerPosOnMap(mapID)
            if x2 and y2 then
                curMap, px, py = m2, x2, y2
            end
        else
            return nil
        end
    end
    local path
    if ZC.Pathfinder and ZC.Pathfinder.GetActivePath then
        path = ZC.Pathfinder:GetActivePath(mapID, px, py, stop)
    end
    if not path or type(path.points) ~= "table" or #path.points == 0 then
        path = StraightFallback(mapID, px, py, stop)
    end
    if not path then return nil end
    return path, mapID, px, py, stop
end

function Trail:RefreshWorld()
    if not self.worldFrame then return end
    if ZC.WorldMapRouteShown and not ZC:WorldMapRouteShown() then
        self:HideWorld()
        return
    end
    -- Never do trail work while the World Map is hidden.
    local mapOnScreen = WorldMapFrame and ((ZC.FrameOnScreen and ZC.FrameOnScreen(WorldMapFrame)) or (not ZC.FrameOnScreen and WorldMapFrame.IsShown and WorldMapFrame:IsShown()))
    if not mapOnScreen then
        if self._worldVisible then
            self:HideWorld()
            self._worldVisible = false
            self._worldSig = nil
        end
        return
    end
    if self:ShouldHide() then
        self:HideWorld()
        self._worldVisible = false
        self._worldSig = nil
        return
    end
    local canvas = WorldMapFrame.GetCanvas and WorldMapFrame:GetCanvas()
    if not canvas then
        self:HideWorld()
        return
    end
    self:RaiseWorldFrame(canvas)
    local shownMap = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
    local path, mapID = self:CurrentPath()
    if not path or (shownMap and shownMap ~= mapID) then
        self:HideWorld()
        self._worldVisible = false
        self._worldSig = nil
        return
    end
    local w, h = canvas:GetWidth() or 0, canvas:GetHeight() or 0
    local sig = tostring(mapID) .. ":" .. tostring(shownMap) .. ":" .. tostring(#(path.points or {})) .. ":" .. tostring(path.walkYards) .. ":" .. tostring(w) .. "x" .. tostring(h)
    if path.points and path.points[1] and path.points[#path.points] then
        sig = sig .. string.format(":%.2f:%.2f:%.2f:%.2f", path.points[1].x, path.points[1].y, path.points[#path.points].x, path.points[#path.points].y)
    end
    if self._worldSig == sig and self._worldVisible then return end
    self._worldSig = sig
    self._worldVisible = true
    self.worldFrame:Show()
    self._worldProj = self._worldProj or {}
    local projected = self._worldProj
    local pts = path.points or {}
    for i = 1, #pts do
        local px, py = self:WorldMapProject(pts[i].x, pts[i].y, w, h)
        local slot = projected[i]
        if not slot then slot = {}; projected[i] = slot end
        slot.x, slot.y = px, py
    end
    for i = #pts + 1, #projected do projected[i] = nil end
    self._worldDotsSample = self._worldDotsSample or {}
    local dots = self:SampleDotsInto(projected, self.WORLD_DOT_SPACING, self._worldDotsSample)
    local n = min(#dots, self.MAX_DOTS)
    for i = 1, n do
        local dot = AcquireDot(self.worldDots, self.worldFrame, i, self.WORLD_OUTLINE_SIZE, self.WORLD_FILL_SIZE)
        PlaceDot(dot, self.worldFrame, dots[i].x, dots[i].y)
    end
    HidePool(self.worldDots, n + 1)
    self.worldDotCount = n
end

local CLASSIC_VIEW = {
    [0] = { 300, 240, 180, 120, 80, 50 },
    [1] = { 466 + 2 / 3, 400, 333 + 1 / 3, 266 + 2 / 3, 200, 133 + 1 / 3 },
}

function Trail:MinimapViewRadius()
    if C_Minimap and C_Minimap.GetViewRadius then
        local ok, r = pcall(C_Minimap.GetViewRadius)
        if ok and type(r) == "number" and r > 10 then return r end
    end
    local indoor = 0
    if GetCVar and GetCVar("minimapZoom") and Minimap and Minimap.GetZoom then
        -- Fallback: outdoor radii by zoom index.
    end
    local zoom = Minimap and Minimap.GetZoom and Minimap:GetZoom() or 0
    local inside = Minimap and Minimap.GetZoom and (GetCVar and GetCVar("minimapInsideZoom") == GetCVar("minimapZoom"))
    local radii = CLASSIC_VIEW[0]
    return radii[(zoom or 0) + 1] or 200
end

function Trail:RefreshMinimap()
    if not self.miniFrame or not Minimap then return end
    if ZC.MinimapRouteShown and not ZC:MinimapRouteShown() then
        self:HideMinimap()
        return
    end
    self:RaiseMinimapFrame()
    if self:ShouldHide() then self:HideMinimap(); return end
    local path, mapID, px, py = self:CurrentPath()
    if not path then self:HideMinimap(); return end

    local facing = (GetPlayerFacing and GetPlayerFacing()) or 0
    local rotate = GetCVar and GetCVar("rotateMinimap") == "1"
    local view = self:MinimapViewRadius()
    local size = Minimap:GetWidth() or 140
    local radius = size / 2
    local mapW, mapH = self._mapW or 1000, self._mapH or 1000
    if self._mapSizeID ~= mapID and C_Map and C_Map.GetMapWorldSize then
        local ok, w, h = pcall(C_Map.GetMapWorldSize, mapID)
        if ok and type(w) == "number" and w > 100 then
            mapW, mapH = w, h
            self._mapW, self._mapH, self._mapSizeID = w, h, mapID
        end
    elseif self._mapSizeID == mapID then
        mapW, mapH = self._mapW, self._mapH
    end

    local moved = true
    if self._miniPX and abs(px - self._miniPX) < 0.002 and abs(py - self._miniPY) < 0.002
        and abs(facing - (self._miniFacing or 0)) < 0.01
        and rotate == self._miniRotate and abs(view - (self._miniView or 0)) < 0.5
        and path.walkYards == self._miniWalk then
        moved = false
    end
    if not moved then return end
    self._miniPX, self._miniPY = px, py
    self._miniFacing, self._miniRotate, self._miniView = facing, rotate, view
    self._miniWalk = path.walkYards

    self._miniProj = self._miniProj or {}
    local projected = self._miniProj
    local pts = path.points or {}
    for i = 1, #pts do
        local mx, my = self:MinimapProject(px, py, pts[i].x, pts[i].y, mapW, mapH, view, facing, rotate, size)
        local slot = projected[i]
        if not slot then slot = {}; projected[i] = slot end
        slot.x, slot.y = mx, my
    end
    for i = #pts + 1, #projected do projected[i] = nil end
    self._miniDotsSample = self._miniDotsSample or {}
    local dots = self:SampleDotsInto(projected, self.MINI_DOT_SPACING, self._miniDotsSample)
    local shown = 0
    for i = 1, min(#dots, self.MAX_DOTS) do
        local x, y, inside = self:ClipToCircle(dots[i].x, dots[i].y, radius - 3)
        if inside or i == 1 then
            shown = shown + 1
            local dot = AcquireDot(self.miniDots, self.miniFrame, shown, self.MINI_OUTLINE_SIZE, self.MINI_FILL_SIZE)
            -- Minimap frame origin is center for our offsets: convert to TOPLEFT.
            PlaceDot(dot, self.miniFrame, radius + x, -(radius - y))
        end
    end
    HidePool(self.miniDots, shown + 1)
    self.miniDotCount = shown
end

function Trail:Refresh()
    self:Create()
    self._worldSig = nil
    self._miniWalk = nil
    if WorldMapFrame and ((ZC.FrameOnScreen and ZC.FrameOnScreen(WorldMapFrame)) or (not ZC.FrameOnScreen and WorldMapFrame.IsShown and WorldMapFrame:IsShown())) then
        self:RefreshWorld()
    elseif self._worldVisible then
        self:HideWorld()
        self._worldVisible = false
        self._worldSig = nil
    end
    self:RefreshMinimap()
    if ZC.Polish and ZC.Polish.ShowPins then
        pcall(ZC.Polish.ShowPins, ZC.Polish, ZC.lastRoute)
    end
end

function Trail:DiagStatus()
    local enabled = self:Enabled() and "on" or "off"
    local path = self:CurrentPath(true)
    local pts, mode = 0, "none"
    if path and type(path.points) == "table" and #path.points > 0 then
        pts = #path.points
        mode = path.fallback and "straight" or "nav"
    elseif ZC.Pathfinder and (ZC.Pathfinder.pendingActive or (ZC.Pathfinder.job and ZC.Pathfinder.job.kind == "active")) then
        mode = "straight"
    end
    local worldDots = self.worldDotCount
    if type(worldDots) ~= "number" then worldDots = CountShown(self.worldDots) end
    local miniDots = self.miniDotCount
    if type(miniDots) ~= "number" then miniDots = CountShown(self.miniDots) end
    return string.format("Trail status: %s, path=%d pts (%s), worldDots=%d, miniDots=%d", enabled, pts, mode, worldDots or 0, miniDots or 0)
end

function Trail:Toggle()
    if not ZoneClearerDB then return end
    ZoneClearerDB.showTrail = not (ZoneClearerDB.showTrail ~= false)
    self._worldSig = nil
    self._miniWalk = nil
    if ZoneClearerDB.showTrail == false then
        self:HideWorld()
        self:HideMinimap()
        ZC:Print("Map trail hidden.")
    else
        self:Refresh()
        ZC:Print("Map trail shown.")
    end
    if ZC.UI and ZC.UI.fTrail then
        ZC.UI.fTrail:SetChecked(ZoneClearerDB.showTrail ~= false)
    elseif ZC.UI and ZC.UI.cbTrail then
        ZC.UI.cbTrail:SetChecked(ZoneClearerDB.showTrail ~= false)
    end
end
