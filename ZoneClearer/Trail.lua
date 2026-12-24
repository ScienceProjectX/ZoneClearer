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
Trail.MAX_DOTS = 180
Trail.NEXT_DOTS = 40

local floor, sqrt, max, min, abs = math.floor, math.sqrt, math.max, math.min, math.abs

function Trail:Enabled()
    return not (ZoneClearerDB and ZoneClearerDB.showTrail == false)
end

function Trail:ShouldHide()
    if not self:Enabled() then return true end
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

-- Place dots every `spacing` pixels along a projected polyline.
function Trail:SampleDots(points, spacing)
    spacing = spacing or self.DOT_SPACING
    local dots = {}
    if type(points) ~= "table" or #points == 0 then return dots end
    if #points == 1 then
        dots[1] = { x = points[1].x, y = points[1].y }
        return dots
    end
    local carry = 0
    dots[1] = { x = points[1].x, y = points[1].y }
    for i = 2, #points do
        local ax, ay = points[i - 1].x, points[i - 1].y
        local bx, by = points[i].x, points[i].y
        local dx, dy = bx - ax, by - ay
        local seg = sqrt(dx * dx + dy * dy)
        if seg > 0 then
            local dist = spacing - carry
            while dist <= seg do
                local t = dist / seg
                dots[#dots + 1] = { x = ax + dx * t, y = ay + dy * t }
                dist = dist + spacing
            end
            carry = (carry + seg) % spacing
        end
    end
    local last = points[#points]
    local prev = dots[#dots]
    if not prev or abs(prev.x - last.x) > 0.5 or abs(prev.y - last.y) > 0.5 then
        dots[#dots + 1] = { x = last.x, y = last.y }
    end
    return dots
end

local function AcquireDot(pool, parent, index)
    local dot = pool[index]
    if not dot then
        if parent.CreateLine then
            local ok, line = pcall(parent.CreateLine, parent, nil, "OVERLAY")
            if ok and line then
                dot = line
                if dot.SetTexture then
                    pcall(dot.SetTexture, dot, "Interface\\Buttons\\WHITE8X8")
                end
                if dot.SetThickness then pcall(dot.SetThickness, dot, Trail.DOT_SIZE) end
            end
        end
        if not dot then
            dot = parent:CreateTexture(nil, "OVERLAY")
            dot:SetTexture("Interface\\Buttons\\WHITE8X8")
            dot:SetSize(Trail.DOT_SIZE, Trail.DOT_SIZE)
        end
        pool[index] = dot
    end
    return dot
end

local function PlaceDot(dot, parent, x, y, r, g, b, a)
    if dot.SetStartPoint and dot.SetEndPoint then
        -- CreateLine dots: a 1px segment reads as a round-ish pip at this size.
        dot:SetStartPoint("TOPLEFT", parent, x, y)
        dot:SetEndPoint("TOPLEFT", parent, x + 0.1, y)
        if dot.SetVertexColor then dot:SetVertexColor(r, g, b, a) end
        if dot.Show then dot:Show() end
    else
        dot:ClearAllPoints()
        dot:SetPoint("CENTER", parent, "TOPLEFT", x, y)
        if dot.SetVertexColor then dot:SetVertexColor(r, g, b, a) end
        dot:Show()
    end
end

local function HidePool(pool, from)
    for i = from, #pool do
        if pool[i] and pool[i].Hide then pool[i]:Hide() end
    end
end

function Trail:Create()
    if self.created then return end
    self.created = true
    self.worldDots = {}
    self.miniDots = {}

    if WorldMapFrame and WorldMapFrame.GetCanvas then
        local canvas = WorldMapFrame:GetCanvas()
        if canvas then
            local f = CreateFrame("Frame", "ZoneClearerWorldTrail", canvas)
            f:SetAllPoints(canvas)
            f:SetFrameLevel((canvas.GetFrameLevel and canvas:GetFrameLevel() or 1) + 5)
            f:EnableMouse(false)
            self.worldFrame = f
            if WorldMapFrame.HookScript then
                WorldMapFrame:HookScript("OnShow", function() Trail:Refresh() end)
                WorldMapFrame:HookScript("OnHide", function() Trail:HideWorld() end)
            end
            if canvas.HookScript then
                canvas:HookScript("OnSizeChanged", function() Trail:Refresh() end)
            end
        end
    end

    if Minimap then
        local f = CreateFrame("Frame", "ZoneClearerMinimapTrail", Minimap)
        f:SetAllPoints(Minimap)
        f:SetFrameLevel((Minimap.GetFrameLevel and Minimap:GetFrameLevel() or 1) + 4)
        f:EnableMouse(false)
        self.miniFrame = f
        self.miniAccum = 0
        f:SetScript("OnUpdate", function(_, elapsed)
            Trail.miniAccum = (Trail.miniAccum or 0) + (elapsed or 0)
            if Trail.miniAccum < 0.08 then return end
            Trail.miniAccum = 0
            Trail:RefreshMinimap()
        end)
    end
end

function Trail:HideWorld()
    HidePool(self.worldDots or {}, 1)
    if self.worldFrame then self.worldFrame:Hide() end
end

function Trail:HideMinimap()
    HidePool(self.miniDots or {}, 1)
end

function Trail:CurrentPath()
    if self:ShouldHide() then return nil end
    local stop = ZC.lastArrowTarget
    local mapID = ZoneClearerDB and ZoneClearerDB.targetMapID
    if not stop or not mapID or not ZC.QuestData then return nil end
    local curMap, px, py = ZC.QuestData:GetPlayerPosOnMap(mapID)
    if curMap ~= mapID or not px or not py then return nil end
    if stop.mapID and stop.mapID ~= mapID then return nil end
    if not ZC.Pathfinder then return nil end
    return ZC.Pathfinder:GetActivePath(mapID, px, py, stop), mapID, px, py, stop
end

function Trail:RefreshWorld()
    if not self.worldFrame then return end
    if self:ShouldHide() then self:HideWorld(); return end
    local canvas = WorldMapFrame and WorldMapFrame.GetCanvas and WorldMapFrame:GetCanvas()
    if not canvas or not WorldMapFrame.IsShown or not WorldMapFrame:IsShown() then
        self:HideWorld()
        return
    end
    local shownMap = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
    local path, mapID = self:CurrentPath()
    if not path or (shownMap and shownMap ~= mapID) then
        self:HideWorld()
        return
    end
    self.worldFrame:Show()
    local w, h = canvas:GetWidth() or 0, canvas:GetHeight() or 0
    local projected = {}
    for i = 1, #(path.points or {}) do
        local px, py = self:WorldMapProject(path.points[i].x, path.points[i].y, w, h)
        projected[i] = { x = px, y = py }
    end
    local dots = self:SampleDots(projected, self.DOT_SPACING)
    local n = min(#dots, self.MAX_DOTS)
    for i = 1, n do
        local dot = AcquireDot(self.worldDots, self.worldFrame, i)
        PlaceDot(dot, self.worldFrame, dots[i].x, dots[i].y, 1.0, 0.82, 0.18, 0.95)
    end
    HidePool(self.worldDots, n + 1)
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
    if self:ShouldHide() then self:HideMinimap(); return end
    local path, mapID, px, py = self:CurrentPath()
    if not path then self:HideMinimap(); return end

    local facing = (GetPlayerFacing and GetPlayerFacing()) or 0
    local rotate = GetCVar and GetCVar("rotateMinimap") == "1"
    local view = self:MinimapViewRadius()
    local size = Minimap:GetWidth() or 140
    local radius = size / 2
    local mapW, mapH = 1000, 1000
    if C_Map and C_Map.GetMapWorldSize then
        local ok, w, h = pcall(C_Map.GetMapWorldSize, mapID)
        if ok and type(w) == "number" and w > 100 then mapW, mapH = w, h end
    end

    local sig = string.format("%.2f:%.2f:%.3f:%s:%.1f:%s", px, py, facing, tostring(rotate), view, tostring(path.walkYards))
    if self._miniSig == sig then return end
    self._miniSig = sig

    local projected = {}
    for i = 1, #(path.points or {}) do
        local mx, my = self:MinimapProject(px, py, path.points[i].x, path.points[i].y, mapW, mapH, view, facing, rotate, size)
        projected[i] = { x = mx, y = my }
    end
    local dots = self:SampleDots(projected, self.DOT_SPACING)
    local shown = 0
    for i = 1, min(#dots, self.MAX_DOTS) do
        local x, y, inside = self:ClipToCircle(dots[i].x, dots[i].y, radius - 3)
        if inside or i == 1 then
            shown = shown + 1
            local dot = AcquireDot(self.miniDots, self.miniFrame, shown)
            -- Minimap frame origin is center for our offsets: convert to TOPLEFT.
            PlaceDot(dot, self.miniFrame, radius + x, -(radius - y), 1.0, 0.82, 0.18, 0.92)
        end
    end
    HidePool(self.miniDots, shown + 1)
end

function Trail:Refresh()
    self:Create()
    self:RefreshWorld()
    self._miniSig = nil
    self:RefreshMinimap()
end

function Trail:Toggle()
    if not ZoneClearerDB then return end
    ZoneClearerDB.showTrail = not (ZoneClearerDB.showTrail ~= false)
    if ZoneClearerDB.showTrail == false then
        self:HideWorld()
        self:HideMinimap()
        ZC:Print("Map trail hidden.")
    else
        self:Refresh()
        ZC:Print("Map trail shown.")
    end
    if ZC.UI and ZC.UI.cbTrail then
        ZC.UI.cbTrail:SetChecked(ZoneClearerDB.showTrail ~= false)
    end
end
