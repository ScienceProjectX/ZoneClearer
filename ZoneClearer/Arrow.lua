local addonName, ZC = ...

local Arrow = {}
ZC.Arrow = Arrow

Arrow.ICONS = {
    PICKUP    = "Interface\\GossipFrame\\AvailableQuestIcon",
    TURNIN    = "Interface\\GossipFrame\\ActiveQuestIcon",
    OBJECTIVE = "Interface\\Icons\\INV_Sword_04",
    BOOK      = "Interface\\Icons\\INV_Misc_Book_09",
    SECRET    = "Interface\\Icons\\INV_Misc_Map_01",
    FLIGHT    = "Interface\\MINIMAP\\TRACKING\\FlightMaster",
}

Arrow.COLORS = {
    PICKUP    = { 1.00, 0.82, 0.00 }, -- Classic WoW Quest Gold
    TURNIN    = { 1.00, 0.86, 0.10 }, -- Bright Quest Gold
    OBJECTIVE = { 1.00, 0.62, 0.18 }, -- Warm Combat Amber
    BOOK      = { 0.45, 0.82, 1.00 }, -- Arcane Library Blue
    SECRET    = { 0.86, 0.62, 1.00 }, -- Mystic Secret Violet
    FLIGHT    = { 0.40, 0.90, 0.85 }, -- Flight Path Teal
    CLOSE     = { 0.25, 0.92, 0.35 }, -- Arrived / Close Green
}

Arrow.BADGES = {
    PICKUP    = "PICKUP",
    TURNIN    = "TURN-IN",
    OBJECTIVE = "OBJECTIVE",
    BOOK      = "BOOK",
    SECRET    = "SECRET",
    FLIGHT    = "FLIGHT",
}

function Arrow:Create()
    if self.frame then return self.frame end

    local f = CreateFrame("Frame", "ZoneClearerArrowFrame", UIParent, "BackdropTemplate")
    f:SetSize(272, 84)
    f:SetPoint("TOP", UIParent, "TOP", 0, -110)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetClampedToScreen(true)
    f:SetFrameStrata("MEDIUM")

    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    f:SetBackdropColor(0.08, 0.06, 0.04, 0.90)
    f:SetBackdropBorderColor(0.82, 0.66, 0.24, 0.95)

    f:SetScript("OnDragStart", function(selfFrame) selfFrame:StartMoving() end)
    f:SetScript("OnDragStop", function(selfFrame)
        selfFrame:StopMovingOrSizing()
        local point, _, relPoint, x, y = selfFrame:GetPoint()
        if ZoneClearerDB then
            ZoneClearerDB.arrowPos = { point = point, relPoint = relPoint, x = x, y = y }
        end
    end)

    f:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" and Arrow.currentStop then
            ZC:SkipStop(Arrow.currentStop)
        end
    end)

    f:SetScript("OnEnter", function(selfFrame)
        if not Arrow.currentStop then return end
        GameTooltip:SetOwner(selfFrame, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(Arrow.currentStop.name or "Waypoint", 1, 0.82, 0)
        if Arrow.currentStop.sublabel then
            GameTooltip:AddLine(Arrow.currentStop.sublabel, 0.95, 0.92, 0.82, true)
        end
        if Arrow.currentStop.notes then
            GameTooltip:AddLine(Arrow.currentStop.notes, 0.78, 0.86, 1.0, true)
        end
        GameTooltip:AddLine(string.format("Coords: (%.1f, %.1f)", Arrow.currentStop.x or 0, Arrow.currentStop.y or 0), 0.75, 0.75, 0.75)
        if Arrow.flightHint then
            GameTooltip:AddLine(Arrow.flightHint, 0.45, 0.9, 0.85, true)
        end
        if Arrow.currentStop.secretEntry then
            GameTooltip:AddLine("Right-click: Skip this stop | Drag: Move", 0.55, 0.9, 0.55)
        elseif Arrow.currentStop.kind == "FLIGHT" then
            GameTooltip:AddLine("Right-click: Skip this flight point | Drag: Move", 0.7, 0.7, 0.7)
        else
            GameTooltip:AddLine("Right-click: Skip this stop | Drag: Move", 0.7, 0.7, 0.7)
        end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Compass medallion socket on left
    local socket = CreateFrame("Frame", nil, f, "BackdropTemplate")
    socket:SetSize(52, 52)
    socket:SetPoint("LEFT", f, "LEFT", 9, 0)
    socket:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 12, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    socket:SetBackdropColor(0.05, 0.04, 0.03, 0.95)
    socket:SetBackdropBorderColor(0.76, 0.58, 0.20, 0.90)

    local arrowTex = socket:CreateTexture(nil, "ARTWORK")
    arrowTex:SetSize(38, 38)
    arrowTex:SetPoint("CENTER", socket, "CENTER", 0, 0)
    arrowTex:SetTexture("Interface\\Minimap\\MinimapArrow")
    self.arrowTex = arrowTex

    -- v1.6.4 slowly pulsing green orb shown while inside the objective area.
    -- The v1.6.0 ring used minimap ping textures,
    -- which do not exist in WoW Forever 1.60.1 and rendered as a blank black box.
    -- Interface\COMMON\Indicator-Green is the classic Blizzard green orb.
    local ORB_TEX = "Interface\\COMMON\\Indicator-Green"
    local halo = socket:CreateTexture(nil, "ARTWORK")
    halo:SetSize(32, 32)
    halo:SetPoint("CENTER", socket, "CENTER", 0, 0)
    halo:SetTexture(ORB_TEX)
    halo:SetBlendMode("ADD")
    halo:SetVertexColor(0.2, 1.0, 0.4, 1)
    halo:Hide()
    self.ringGlow = halo
    local orb = socket:CreateTexture(nil, "OVERLAY")
    orb:SetSize(22, 22)
    orb:SetPoint("CENTER", socket, "CENTER", 0, 0)
    orb:SetTexture(ORB_TEX)
    orb:SetVertexColor(0.55, 1.0, 0.65, 1)
    orb:Hide()
    self.ringTex = orb
    self.pulseT = 0

    local iconTex = f:CreateTexture(nil, "ARTWORK")
    iconTex:SetSize(16, 16)
    iconTex:SetPoint("TOPLEFT", socket, "TOPRIGHT", 8, -2)
    self.iconTex = iconTex

    local titleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    titleText:SetPoint("LEFT", iconTex, "RIGHT", 4, 0)
    titleText:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    titleText:SetJustifyH("LEFT")
    titleText:SetWordWrap(false)
    self.titleText = titleText

    local subText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subText:SetPoint("TOPLEFT", iconTex, "BOTTOMLEFT", 0, -4)
    subText:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    subText:SetJustifyH("LEFT")
    subText:SetWordWrap(false)
    self.subText = subText

    local distText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    distText:SetPoint("TOPLEFT", subText, "BOTTOMLEFT", 0, -3)
    distText:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    distText:SetJustifyH("LEFT")
    self.distText = distText

    local hintText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hintText:SetPoint("TOPLEFT", distText, "BOTTOMLEFT", 0, -3)
    hintText:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    hintText:SetJustifyH("LEFT")
    hintText:SetWordWrap(false)
    self.hintText = hintText

    local elapsedAcc = 0
    f:SetScript("OnUpdate", function(_, elapsed)
        elapsedAcc = elapsedAcc + elapsed
        if elapsedAcc < 0.05 then return end
        elapsedAcc = 0
        Arrow:UpdateNavigation()
    end)

    self.frame = f
    f:Hide()
    return f
end

function Arrow:RestorePosition()
    if not self.frame or not ZoneClearerDB or not ZoneClearerDB.arrowPos then return end
    local p = ZoneClearerDB.arrowPos
    self.frame:ClearAllPoints()
    self.frame:SetPoint(p.point or "TOP", UIParent, p.relPoint or "TOP", p.x or 0, p.y or -110)
end

-- v1.4.3: hide the arrow while inside an instance, without changing showArrow.
function Arrow:IsPlayerInInstance()
    if type(IsInInstance) ~= "function" then return false end
    local ok, inInst, instType = pcall(IsInInstance)
    if not ok then return false end
    return (inInst and instType and instType ~= "none") and true or false
end

function Arrow:SetTarget(stop)
    self.currentStop = stop
    if not self.frame then self:Create() end

    if not stop or (ZoneClearerDB and ZoneClearerDB.showArrow == false) or self:IsPlayerInInstance() then
        self.frame:Hide()
        return
    end

    local icon = self.ICONS[stop.kind] or self.ICONS.OBJECTIVE
    self.iconTex:SetTexture(icon)
    local title = stop.name or "Next Stop"
    if self.nearbyStopID and stop.id == self.nearbyStopID and (GetTime and GetTime() or 0) < (self.nearbyUntil or 0) then
        title = title .. " |cFF40EE55(Nearby!)|r"
    end
    self.titleText:SetText(title)
    self.subText:SetText(stop.sublabel or (self.BADGES[stop.kind] or ""))
    self.frame:Show()
    self:UpdateNavigation()
end

-- v1.6.0: inside the objective area?
-- Single-point stops: within 35 yds (or stop.areaRadius). Multi-spawn objectives:
-- within 45 yds of any spawn point in stop.areaPoints.
function Arrow:IsInsideObjectiveArea(stop, curMap, px, py)
    if not stop or not px or not py then return false, nil end
    if stop.mapID and curMap ~= stop.mapID then return false, nil end
    local dist = ZC.Router:DistanceYards(curMap, px, py, stop.x, stop.y)
    if type(stop.areaPoints) == "table" and #stop.areaPoints > 1 then
        for i = 1, #stop.areaPoints do
            local p = stop.areaPoints[i]
            if ZC.Router:DistanceYards(curMap, px, py, p[1], p[2]) <= 45 then return true, dist end
        end
    end
    return dist <= (tonumber(stop.areaRadius) or 35), dist
end

function Arrow:SetAreaPulse(on, elapsed)
    self.inArea = on and true or false
    if not self.ringTex or type(self.ringTex.Hide) ~= "function" then return end
    if not on then
        self.ringTex:Hide()
        if self.ringGlow and type(self.ringGlow.Hide) == "function" then self.ringGlow:Hide() end
        if self.arrowTex and type(self.arrowTex.Show) == "function" then self.arrowTex:Show() end
        return
    end
    if self.arrowTex and type(self.arrowTex.Hide) == "function" then self.arrowTex:Hide() end
    -- gentle breathing: about one breath every 2.9 seconds
    self.pulseT = (self.pulseT or 0) + (elapsed or 0.05)
    local w = (math.sin(self.pulseT * 2.2) + 1) / 2   -- 0..1
    local size = 22 * (0.9 + 0.2 * w)                  -- +/-10% around 22
    self.ringTex:SetSize(size, size)
    self.ringTex:SetAlpha(0.85 + 0.15 * w)
    self.ringTex:Show()
    if self.ringGlow then
        local hs = 32 * (0.92 + 0.16 * w)
        self.ringGlow:SetSize(hs, hs)
        self.ringGlow:SetAlpha(0.20 + 0.35 * w)
        self.ringGlow:Show()
    end
end

function Arrow:UpdateNavigation()
    local stop = self.currentStop
    if not stop or not self.frame then return end
    local wantShow = not (ZoneClearerDB and ZoneClearerDB.showArrow == false) and not self:IsPlayerInInstance()
    if not wantShow then
        if self.frame:IsShown() then self.frame:Hide() end
        return
    elseif not self.frame:IsShown() then
        self.frame:Show()
    end

    local curMap, px, py
    if stop.mapID and ZC.QuestData.GetPlayerPosOnMap then
        curMap, px, py = ZC.QuestData:GetPlayerPosOnMap(stop.mapID)
    else
        curMap, px, py = ZC.QuestData:GetPlayerMapAndPos()
    end
    local badge = stop.badge or self.BADGES[stop.kind] or stop.kind or "STOP"

    if (not px or not py) and stop.mapID and curMap and curMap ~= stop.mapID then
        local zName = ZC.QuestData:GetZoneName(stop.mapID)
        self.arrowTex:SetRotation(0)
        self.arrowTex:SetVertexColor(0.85, 0.65, 0.25, 0.85)
        self.distText:SetText(string.format("|cFFFFAA33Travel to %s|r (%.1f, %.1f)", zName, stop.x or 0, stop.y or 0))
        self:SetAreaPulse(false)
        return
    end

    if not curMap or not px or not py then
        self.arrowTex:SetRotation(0)
        self.arrowTex:SetVertexColor(0.7, 0.7, 0.7, 0.7)
        self.distText:SetText(string.format("|cFFFFD100%s|r  (%.1f, %.1f)", badge, stop.x or 0, stop.y or 0))
        self:SetAreaPulse(false)
        return
    end

    if stop.mapID and curMap ~= stop.mapID then
        local zName = ZC.QuestData:GetZoneName(stop.mapID)
        self.arrowTex:SetRotation(0)
        self.arrowTex:SetVertexColor(0.85, 0.65, 0.25, 0.85)
        self.distText:SetText(string.format("|cFFFFAA33Travel to %s|r (%.1f, %.1f)", zName, stop.x or 0, stop.y or 0))
        self:SetAreaPulse(false)
        return
    end

    local inside, areaDist = self:IsInsideObjectiveArea(stop, curMap, px, py)
    if inside then
        self:SetAreaPulse(true, 0.05)
        self.distText:SetText(string.format("|cFF33FF66In area (%d yds)|r  |cFFCCCCCC%s|r", math.floor((areaDist or 0) + 0.5), badge))
        return
    end
    self:SetAreaPulse(false)
    local dist = ZC.Router:DistanceYards(curMap, px, py, stop.x, stop.y)
    local facing = GetPlayerFacing and GetPlayerFacing() or 0
    local dx = (stop.x - px)
    local dy = (stop.y - py)
    -- WoW facing: 0=North, +pi/2=West, pi=South, -pi/2=East; map x=East, y=South
    local targetAngle = math.atan2(-dx, -dy)
    local relAngle = targetAngle - facing

    self.arrowTex:SetRotation(relAngle)

    local col = (dist < 28) and self.COLORS.CLOSE or (self.COLORS[stop.kind] or self.COLORS.PICKUP)
    self.arrowTex:SetVertexColor(col[1], col[2], col[3], 1.0)

    local distColor = (dist < 28) and "|cFF40EE55" or "|cFFFFE8A3"
    self.distText:SetText(string.format("%s%d yds|r  |cFFCCCCCC%s|r  (%.1f, %.1f)", distColor, math.floor(dist + 0.5), badge, stop.x, stop.y))
end

-- v1.1.0: intra-zone flight suggestion line under the distance.
function Arrow:SetFlightHint(text)
    self.flightHint = text
    if not self.frame then self:Create() end
    if text and text ~= "" then
        self.hintText:SetText("|cFF73E6D9" .. text .. "|r")
        self.hintText:Show()
        self.frame:SetHeight(84)
    else
        self.hintText:SetText("")
        self.hintText:Hide()
        self.frame:SetHeight(70)
    end
end

-- v1.5.0: brief "(Nearby!)" tag when a book/secret is close.
function Arrow:ShowNearby(stopID)
    self.nearbyStopID = stopID
    self.nearbyUntil = (GetTime and GetTime() or 0) + 10
end
