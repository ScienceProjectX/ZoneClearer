local addonName, ZC = ...

local Arrow = {}
ZC.Arrow = Arrow

Arrow.ICONS = {
    PICKUP    = "Interface\\GossipFrame\\AvailableQuestIcon",
    TURNIN    = "Interface\\GossipFrame\\ActiveQuestIcon",
    OBJECTIVE = "Interface\\Icons\\INV_Sword_04",
    BOOK      = "Interface\\Icons\\INV_Misc_Book_09",
    SECRET    = "Interface\\Icons\\INV_Misc_Map_01",
    RECIPE    = "Interface\\Icons\\INV_Scroll_03",
    PET       = "Interface\\Icons\\INV_Box_PetCarrier_01",
    TRAINER   = "Interface\\Icons\\INV_Misc_Note_01",
    FLIGHT    = "Interface\\MINIMAP\\TRACKING\\FlightMaster",
    CORPSE    = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
    EXIT      = "Interface\\Icons\\INV_Misc_Map_01",
}

Arrow.COLORS = {
    PICKUP    = { 1.00, 0.82, 0.00 }, -- Classic WoW Quest Gold
    TURNIN    = { 1.00, 0.86, 0.10 }, -- Bright Quest Gold
    OBJECTIVE = { 1.00, 0.62, 0.18 }, -- Warm Combat Amber
    BOOK      = { 0.45, 0.82, 1.00 }, -- Arcane Library Blue
    SECRET    = { 0.86, 0.62, 1.00 }, -- Mystic Secret Violet
    RECIPE    = { 0.95, 0.72, 0.28 }, -- Recipe Parchment Gold
    PET       = { 0.55, 0.86, 0.48 }, -- Companion Green
    TRAINER   = { 0.72, 0.62, 0.95 }, -- Trainer Violet
    FLIGHT    = { 0.40, 0.90, 0.85 }, -- Flight Path Teal
    CLOSE     = { 0.25, 0.92, 0.35 }, -- Arrived / Close Green
    CORPSE    = { 0.75, 0.85, 1.00 }, -- Corpse / ghost run
    EXIT      = { 0.95, 0.82, 0.35 },
}

Arrow.BADGES = {
    PICKUP    = "PICKUP",
    TURNIN    = "TURN-IN",
    OBJECTIVE = "OBJECTIVE",
    BOOK      = "BOOK",
    SECRET    = "SECRET",
    RECIPE    = "RECIPE",
    PET       = "PET",
    TRAINER   = "TRAINER",
    FLIGHT    = "FLIGHT",
    CORPSE    = "RESURRECT",
    EXIT      = "EXIT",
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
        local s = Arrow.currentStop
        if button == "RightButton" and s and s.kind ~= "CORPSE" and not s.leaderSynth then
            ZC:SkipStop(s)
        end
    end)

    function Arrow:RefreshTooltip()
        if self.frame and self.frame.IsMouseOver and self.frame:IsMouseOver() then
            local onEnter = self.frame:GetScript("OnEnter")
            if onEnter then onEnter(self.frame) end
        end
    end

    f:SetScript("OnEnter", function(selfFrame)
        if not Arrow.currentStop then return end
        GameTooltip:SetOwner(selfFrame, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(Arrow.currentStop.name or "Waypoint", 1, 0.82, 0)
        if Arrow.objectiveLines and #Arrow.objectiveLines > 1 then
            for i = 1, #Arrow.objectiveLines do
                GameTooltip:AddLine(Arrow.objectiveLines[i], 0.95, 0.92, 0.82, true)
            end
        elseif Arrow.currentStop.sublabel then
            GameTooltip:AddLine(Arrow.currentStop.sublabel, 0.95, 0.92, 0.82, true)
        end
        if Arrow.currentStop.kind == "BANK" and ZC.RecipesData and ZC.RecipesData.AddBankTooltip then
            ZC.RecipesData:AddBankTooltip(Arrow.currentStop)
        end
        if Arrow.currentStop.bankNote then
            GameTooltip:AddLine(Arrow.currentStop.bankNote, 0.45, 0.9, 0.85, true)
        end
        if Arrow.currentStop.notes then
            GameTooltip:AddLine(Arrow.currentStop.notes, 0.78, 0.86, 1.0, true)
        end
        GameTooltip:AddLine(string.format("Coords: (%.1f, %.1f)", Arrow.currentStop.x or 0, Arrow.currentStop.y or 0), 0.75, 0.75, 0.75)
        if Arrow.flightHint then
            GameTooltip:AddLine(Arrow.flightHint, 0.45, 0.9, 0.85, true)
        end
        if Arrow.timerList and #Arrow.timerList > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Timers", 1, 0.82, 0)
            for i = 1, #Arrow.timerList do
                local e = Arrow.timerList[i]
                GameTooltip:AddLine((e.name or "?") .. "  " .. (e.text or ""), 1, 0.9, 0.6)
            end
        end
        if Arrow.currentStop.kind == "CORPSE" or Arrow.currentStop.leaderSynth then
            GameTooltip:AddLine("Drag: Move", 0.7, 0.7, 0.7)
        elseif Arrow.currentStop.secretEntry then
            GameTooltip:AddLine("Right-click: Skip this stop | Drag: Move", 0.55, 0.9, 0.55)
        elseif Arrow.currentStop.kind == "PET" then
            local e = Arrow.currentStop.petEntry
            if e then
                GameTooltip:AddLine((ZC.PetsData and ZC.PetsData:SourceLabel(e) or "Pet") .. ": " .. (e.sourceName or ""), 0.9, 0.9, 0.9, true)
            end
            GameTooltip:AddLine("Right-click: Skip this companion | Drag: Move", 0.55, 0.9, 0.55)
        elseif Arrow.currentStop.kind == "TRAINER" then
            local e = Arrow.currentStop.trainerEntry
            if e then
                GameTooltip:AddLine((e.tier or "Trainer") .. "  |  " .. (e.profession or ""), 0.85, 0.78, 1.0)
            end
            GameTooltip:AddLine("Right-click: Skip this trainer | Drag: Move", 0.85, 0.78, 1.0)
        elseif Arrow.currentStop.kind == "RECIPE" then
            local e = Arrow.currentStop.recipeEntry
            if e then
                GameTooltip:AddLine((e.profession or "Profession") .. (e.skillReq and ("  skill " .. e.skillReq) or ""), 0.95, 0.82, 0.45)
                GameTooltip:AddLine((ZC.RecipesData and ZC.RecipesData:SourceLabel(e) or "Recipe") .. ": " .. (e.sourceName or ""), 0.9, 0.9, 0.9, true)
            end
            GameTooltip:AddLine("Right-click: Skip this recipe | Drag: Move", 0.95, 0.82, 0.45)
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

    -- v1.7.14: unfinished objectives live in a matching frame under the arrow box.
    local objFrame = CreateFrame("Frame", "ZoneClearerArrowObjectives", f, "BackdropTemplate")
    objFrame:SetWidth(272)
    objFrame:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -4)
    objFrame:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -4)
    objFrame:SetFrameStrata("MEDIUM")
    objFrame:EnableMouse(false)
    objFrame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    objFrame:SetBackdropColor(0.08, 0.06, 0.04, 0.90)
    objFrame:SetBackdropBorderColor(0.82, 0.66, 0.24, 0.95)
    objFrame:Hide()
    self.objectiveFrame = objFrame

    self.objLines = {}
    for i = 1, 6 do
        local line = objFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        line:SetJustifyH("LEFT")
        line:SetWordWrap(false)
        line:Hide()
        self.objLines[i] = line
    end

    local distText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    distText:SetPoint("TOPLEFT", subText, "BOTTOMLEFT", 0, -3)
    distText:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    distText:SetJustifyH("LEFT")
    distText:SetWordWrap(false)
    if distText.SetMaxLines then distText:SetMaxLines(1) end
    self.distText = distText

    local indoorText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    indoorText:SetPoint("TOPLEFT", distText, "BOTTOMLEFT", 0, -3)
    indoorText:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    indoorText:SetJustifyH("LEFT")
    indoorText:SetWordWrap(false)
    if indoorText.SetMaxLines then indoorText:SetMaxLines(1) end
    indoorText:Hide()
    self.indoorText = indoorText

    local wrongLevelText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    wrongLevelText:SetPoint("TOPLEFT", indoorText, "BOTTOMLEFT", 0, -3)
    wrongLevelText:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    wrongLevelText:SetJustifyH("LEFT")
    wrongLevelText:SetWordWrap(false)
    if wrongLevelText.SetMaxLines then wrongLevelText:SetMaxLines(1) end
    wrongLevelText:Hide()
    self.wrongLevelText = wrongLevelText

    local hintText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    -- v1.7.5: the timer line sits between the distance line and the flight hint.
    local timerText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    timerText:SetPoint("TOPLEFT", wrongLevelText, "BOTTOMLEFT", 0, -3)
    timerText:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    timerText:SetJustifyH("LEFT")
    timerText:SetWordWrap(false)
    timerText:Hide()
    self.timerText = timerText

    hintText:SetPoint("TOPLEFT", wrongLevelText, "BOTTOMLEFT", 0, -3)
    hintText:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    hintText:SetJustifyH("LEFT")
    hintText:SetWordWrap(false)
    self.hintText = hintText

    local elapsedAcc = 0
    local timerAcc = 0
    f:SetScript("OnUpdate", function(_, elapsed)
        elapsed = elapsed or 0
        elapsedAcc = elapsedAcc + elapsed
        timerAcc = timerAcc + elapsed
        if elapsedAcc < 0.05 then return end
        elapsedAcc = 0
        -- A single error must not switch this handler off and freeze the distance.
        local perfStart = ZC.Debug and ZC.Debug.PerfNow and ZC.Debug:PerfNow()
        local ok, err = pcall(Arrow.UpdateNavigation, Arrow)
        if perfStart then ZC.Debug:NotePerf("arrow", perfStart) end
        if not ok and Arrow.distText then
            Arrow.distText:SetText("|cFFFFAA33Position unavailable|r")
            if ZC.Log then pcall(ZC.Log, ZC, "Arrow update error: " .. tostring(err)) end
        end
        if timerAcc >= 1.0 then
            timerAcc = 0
            pcall(Arrow.UpdateTimer, Arrow)
        end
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

function Arrow:SetTarget(stop, activeLog)
    local prevID = self.currentStop and self.currentStop.id
    local nextID = stop and stop.id
    if prevID ~= nextID then
        self:ResetWrongLevelHint()
    end
    self.currentStop = stop
    if not self.frame then self:Create() end

    local corpse = stop and stop.kind == "CORPSE"
    local inDungeon = false
    if self:IsPlayerInInstance() and type(GetInstanceInfo) == "function" then
        local ok, _, instType = pcall(GetInstanceInfo)
        inDungeon = ok and (instType == "party" or instType == "raid")
    end
    local paused = ZC.GuidancePaused and ZC:GuidancePaused()
    if not stop or paused or (ZoneClearerDB and ZoneClearerDB.showArrow == false) or (self:IsPlayerInInstance() and (not corpse or inDungeon)) then
        self.frame:Hide()
        if self.objectiveFrame then self.objectiveFrame:Hide() end
        return
    end

    local icon = self.ICONS[stop.kind] or self.ICONS.OBJECTIVE
    self.iconTex:SetTexture(icon)
    local title = stop.name or "Next Stop"
    if self.nearbyStopID and stop.id == self.nearbyStopID and (GetTime and GetTime() or 0) < (self.nearbyUntil or 0) then
        title = title .. " |cFF40EE55(Nearby!)|r"
    end
    self.titleText:SetText(title)
    self:SetObjectiveLines(stop, activeLog)
    self.frame:Show()
    self:UpdateNavigation()
    self:UpdateTimer()
end

-- Keep the same target stop and the compact arrow box. When that quest still has
-- more than one unfinished objective, list them in the matching frame underneath.
function Arrow:SetObjectiveLines(stop, activeLog)
    local lines = nil
    if stop and stop.kind == "OBJECTIVE" and stop.questID and not stop.secretEntry
        and ZC.QuestData and ZC.QuestData.GetUnfinishedObjectiveLines then
        local ok, got = pcall(ZC.QuestData.GetUnfinishedObjectiveLines, ZC.QuestData, stop.questID, activeLog)
        if ok then lines = got end
    end
    self.subText:SetText((stop and stop.sublabel) or (stop and self.BADGES[stop.kind]) or "")
    self.distText:ClearAllPoints()
    self.distText:SetPoint("TOPLEFT", self.subText, "BOTTOMLEFT", 0, -3)
    self.distText:SetPoint("RIGHT", self.frame, "RIGHT", -8, 0)

    local showList = type(lines) == "table" and #lines > 1 and self.objectiveFrame
    if showList then
        local anchor = nil
        local shown = 0
        for i = 1, math.min(#lines, #(self.objLines or {})) do
            local fs = self.objLines[i]
            fs:ClearAllPoints()
            if anchor then
                fs:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
            else
                fs:SetPoint("TOPLEFT", self.objectiveFrame, "TOPLEFT", 10, -8)
            end
            fs:SetPoint("RIGHT", self.objectiveFrame, "RIGHT", -10, 0)
            fs:SetText(lines[i])
            fs:Show()
            anchor = fs
            shown = shown + 1
        end
        for i = shown + 1, #(self.objLines or {}) do
            self.objLines[i]:Hide()
        end
        self.objectiveFrame:SetHeight(12 + shown * 14)
        self.objectiveFrame:Show()
    else
        for i = 1, #(self.objLines or {}) do
            self.objLines[i]:Hide()
        end
        if self.objectiveFrame then self.objectiveFrame:Hide() end
    end
    self.extraObjectiveCount = 0
    self.objectiveLines = showList and lines or nil
    self:LayoutLines()
end

-- v1.7.22: spawn-cluster hull. A wide drop area can leave a player inside the
-- recorded spawns while still more than 45 yards from every one of them.
local function HullCross(ox, oy, ax, ay, bx, by)
    return (ax - ox) * (by - oy) - (ay - oy) * (bx - ox)
end

local function PointOnSegment(px, py, ax, ay, bx, by)
    local cross = (px - ax) * (by - ay) - (py - ay) * (bx - ax)
    if math.abs(cross) > 1e-6 then return false end
    local dot = (px - ax) * (bx - ax) + (py - ay) * (by - ay)
    if dot < -1e-6 then return false end
    local len2 = (bx - ax) * (bx - ax) + (by - ay) * (by - ay)
    return dot <= len2 + 1e-6
end

function Arrow:SpawnAreaHull(points)
    local uniq, seen = {}, {}
    if type(points) ~= "table" then return uniq end
    for i = 1, #points do
        local p = points[i]
        if type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number" then
            local key = string.format("%.3f:%.3f", p[1], p[2])
            if not seen[key] then
                seen[key] = true
                uniq[#uniq + 1] = { p[1], p[2] }
            end
        end
    end
    if #uniq < 3 then return uniq end
    table.sort(uniq, function(a, b)
        if a[1] == b[1] then return a[2] < b[2] end
        return a[1] < b[1]
    end)
    local lower = {}
    for i = 1, #uniq do
        local p = uniq[i]
        while #lower >= 2 and HullCross(lower[#lower - 1][1], lower[#lower - 1][2], lower[#lower][1], lower[#lower][2], p[1], p[2]) <= 0 do
            lower[#lower] = nil
        end
        lower[#lower + 1] = p
    end
    local upper = {}
    for i = #uniq, 1, -1 do
        local p = uniq[i]
        while #upper >= 2 and HullCross(upper[#upper - 1][1], upper[#upper - 1][2], upper[#upper][1], upper[#upper][2], p[1], p[2]) <= 0 do
            upper[#upper] = nil
        end
        upper[#upper + 1] = p
    end
    local hull = {}
    for i = 1, #lower - 1 do hull[#hull + 1] = lower[i] end
    for i = 1, #upper - 1 do hull[#hull + 1] = upper[i] end
    return hull
end

function Arrow:PointInSpawnHull(hull, px, py)
    local n = type(hull) == "table" and #hull or 0
    if n < 3 or px == nil or py == nil then return false end
    local inside = false
    local j = n
    for i = 1, n do
        local xi, yi = hull[i][1], hull[i][2]
        local xj, yj = hull[j][1], hull[j][2]
        if PointOnSegment(px, py, xi, yi, xj, yj) then return true end
        if ((yi > py) ~= (yj > py)) and (px < (xj - xi) * (py - yi) / (yj - yi) + xi) then
            inside = not inside
        end
        j = i
    end
    return inside
end

-- v1.6.0: inside the objective area?
-- Single-point stops: within 35 yds (or stop.areaRadius). Multi-spawn objectives:
-- within 45 yds of any spawn point in stop.areaPoints, or inside the spawn hull.
function Arrow:IsInsideObjectiveArea(stop, curMap, px, py)
    if not stop or not px or not py then return false, nil end
    if stop.mapID and curMap ~= stop.mapID then return false, nil end
    local dist = ZC.Router:DistanceYards(curMap, px, py, stop.x, stop.y)
    -- Indoors, a short straight-line distance can still mean the doorway or
    -- another floor. Keep the directional arrow unless this stop is known to
    -- be in the same building as the player.
    if stop.exitStop or stop.keepArrowIndoors then
        return false, dist
    end
    local indoors = ZC.Exits and ZC.Exits.PlayerIsIndoors and ZC.Exits:PlayerIsIndoors()
    if indoors == true and not stop.sameBuildingIndoor then
        return false, dist
    end
    if type(stop.areaPoints) == "table" and #stop.areaPoints > 1 then
        for i = 1, #stop.areaPoints do
            local p = stop.areaPoints[i]
            if ZC.Router:DistanceYards(curMap, px, py, p[1], p[2]) <= 45 then return true, dist end
        end
        if not stop.areaHull then
            stop.areaHull = self:SpawnAreaHull(stop.areaPoints)
        end
        if self:PointInSpawnHull(stop.areaHull, px, py) then
            return true, dist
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
    local corpse = stop.kind == "CORPSE"
    local paused = ZC.GuidancePaused and ZC:GuidancePaused()
    local wantShow = not paused and not (ZoneClearerDB and ZoneClearerDB.showArrow == false) and (corpse or not self:IsPlayerInInstance())
    if not wantShow then
        if self.frame:IsShown() then self.frame:Hide() end
        if self.objectiveFrame then self.objectiveFrame:Hide() end
        return
    elseif not self.frame:IsShown() then
        self.frame:Show()
        if self.objectiveLines and self.objectiveFrame then self.objectiveFrame:Show() end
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
        self.distText:SetText(string.format("|cFFFFAA33in %s|r (%.1f, %.1f)", zName, stop.x or 0, stop.y or 0))
        self.lastDistYards = nil
        self:SetAreaPulse(false)
        self:UpdateIndoorLine()
        self:UpdateWrongLevelHint(stop, false, nil)
        return
    end

    if not curMap or not px or not py then
        self.arrowTex:SetRotation(0)
        self.arrowTex:SetVertexColor(0.7, 0.7, 0.7, 0.7)
        self.distText:SetText(string.format("|cFFFFAA33Position unavailable|r  |cFFCCCCCC%s|r  (%.1f, %.1f)", badge, stop.x or 0, stop.y or 0))
        self.lastDistYards = nil
        self:SetAreaPulse(false)
        self:UpdateIndoorLine()
        self:UpdateWrongLevelHint(stop, false, nil)
        return
    end

    if stop.mapID and curMap ~= stop.mapID then
        local zName = ZC.QuestData:GetZoneName(stop.mapID)
        self.arrowTex:SetRotation(0)
        self.arrowTex:SetVertexColor(0.85, 0.65, 0.25, 0.85)
        self.distText:SetText(string.format("|cFFFFAA33in %s|r (%.1f, %.1f)", zName, stop.x or 0, stop.y or 0))
        self.lastDistYards = nil
        self:SetAreaPulse(false)
        self:UpdateIndoorLine()
        self:UpdateWrongLevelHint(stop, false, nil)
        return
    end

    local inside, areaDist = self:IsInsideObjectiveArea(stop, curMap, px, py)
    if inside then
        self:SetAreaPulse(true, 0.05)
        self.distText:SetText(string.format("|cFF33FF66In area (%d yds)|r  |cFFCCCCCC%s|r", math.floor((areaDist or 0) + 0.5), badge))
        self:UpdateIndoorLine()
        self:UpdateWrongLevelHint(stop, true, areaDist)
        return
    end
    self:SetAreaPulse(false)
    -- Distance is always to the next stop. The trimmed trail starts on the
    -- player, so a nearby trail point is not the stop distance.
    local straight = ZC.Router:DistanceYards(curMap, px, py, stop.routeX or stop.x, stop.routeY or stop.y)
    local dist
    local path
    if ZC.Pathfinder and ZC.Pathfinder.GetActivePath and ZC.Pathfinder:HasNavData() then
        path = ZC.Pathfinder:GetActivePath(curMap, px, py, stop)
        if path and type(path.walkYards) == "number" then
            dist = path.walkYards
        end
    end
    if type(dist) ~= "number" then
        dist = straight
    elseif straight and straight > 40 and dist < 12 and (dist + 20) < straight then
        dist = straight
    end
    -- If the player moved but the shown yards did not, the path remainder is stale.
    -- Fall back to the live straight-line distance instead of leaving the old number.
    if self.lastDistMap == curMap and self.lastDistX and self.lastDistY and type(self.lastDistYards) == "number" and straight then
        local moved = ZC.Router:DistanceYards(curMap, self.lastDistX, self.lastDistY, px, py)
        if moved >= 2 and math.floor(dist + 0.5) == math.floor(self.lastDistYards + 0.5) then
            dist = straight
        end
    end
    self.lastDistMap, self.lastDistX, self.lastDistY, self.lastDistYards = curMap, px, py, dist
    local aimX, aimY = self:LookaheadPoint(curMap, px, py, stop, path)
    local facing = self:ReadPlayerFacing()
    self.facingAvailable = facing ~= nil
    local dx = (aimX - px)
    local dy = (aimY - py)
    -- WoW facing: 0=North, +pi/2=West, pi=South, -pi/2=East; map x=East, y=South
    local targetAngle = math.atan2(-dx, -dy)
    local relAngle = targetAngle - (facing or 0)

    self.arrowTex:SetRotation(relAngle)

    local col = (dist < 28) and self.COLORS.CLOSE or (self.COLORS[stop.kind] or self.COLORS.PICKUP)
    self.arrowTex:SetVertexColor(col[1], col[2], col[3], 1.0)

    local distColor = (dist < 28) and "|cFF40EE55" or "|cFFFFE8A3"
    self.distText:SetText(string.format("%s%d yds|r  |cFFCCCCCC%s|r  (%.1f, %.1f)", distColor, math.floor(dist + 0.5), badge, stop.x, stop.y))
    self:UpdateIndoorLine()
    local straight = areaDist or ZC.Router:DistanceYards(curMap, px, py, stop.x, stop.y)
    self:UpdateWrongLevelHint(stop, false, straight)
end

Arrow.LOOKAHEAD_YARDS = 32

-- Aim along the walking trail, far enough ahead that the arrow does not
-- collapse onto the player. If the trail is missing or short, aim at the stop.
function Arrow:LookaheadPoint(mapID, px, py, stop, path)
    local fallbackX = stop and (stop.routeX or stop.x) or px
    local fallbackY = stop and (stop.routeY or stop.y) or py
    if not stop or not px or not py then
        return fallbackX, fallbackY
    end
    if not path and ZC.Pathfinder and ZC.Pathfinder.GetActivePath then
        path = ZC.Pathfinder:GetActivePath(mapID, px, py, stop)
    end
    local points = path and path.points
    if type(points) ~= "table" or #points < 2 or not ZC.Router then
        return fallbackX, fallbackY
    end
    local traveled = 0
    local prevX, prevY = px, py
    for i = 1, #points do
        local point = points[i]
        if point and type(point.x) == "number" and type(point.y) == "number" then
            traveled = traveled + ZC.Router:DistanceYards(mapID, prevX, prevY, point.x, point.y)
            prevX, prevY = point.x, point.y
            if traveled >= self.LOOKAHEAD_YARDS then
                return point.x, point.y
            end
        end
    end
    return fallbackX, fallbackY
end

function Arrow:ReadPlayerFacing()
    if type(GetPlayerFacing) ~= "function" then return nil end
    local ok, facing = pcall(GetPlayerFacing)
    if not ok or type(facing) ~= "number" then return nil end
    return facing
end

function Arrow:UpdateIndoorLine()
    if not self.indoorText then return end
    self.facingAvailable = self:ReadPlayerFacing() ~= nil
    local hint = ZC.lastScan and ZC.lastScan.indoorHint
    local exit = self.currentStop and self.currentStop.exitStop
    if hint or exit then
        if self.facingAvailable == false then
            self.indoorText:SetText("|cFFFFAA33Indoors: find the exit|r")
        else
            self.indoorText:SetText("|cFFFFAA33Indoors: follow the arrow to the exit|r")
        end
        self.indoorText:Show()
    else
        self.indoorText:SetText("")
        self.indoorText:Hide()
    end
    self:LayoutLines()
end

Arrow.WRONG_LEVEL_SECONDS = 8
Arrow.WRONG_LEVEL_LINGER = 15
Arrow.WRONG_LEVEL_TEXT = "Not here? Check above or below you."
Arrow.MULTI_LEVEL_MAPS = {
    [1453] = true, -- Stormwind
    [1454] = true, -- Orgrimmar
    [1455] = true, -- Ironforge
    [1456] = true, -- Thunder Bluff
    [1457] = true, -- Darnassus
    [1458] = true, -- Undercity
}

function Arrow:ResetWrongLevelHint()
    self.wrongLevelElapsed = 0
    self.wrongLevelStopID = nil
    self.wrongLevelInteracted = false
    if self.wrongLevelText then
        self.wrongLevelText:SetText("")
        self.wrongLevelText:Hide()
    end
end

function Arrow:IsAreaObjective(stop)
    if not stop then return false end
    if stop.kind == "OBJECTIVE" then return true end
    if type(stop.areaPoints) == "table" and #stop.areaPoints > 1 then return true end
    if stop.areaHull then return true end
    return false
end

function Arrow:WrongLevelPaused()
    if type(UnitAffectingCombat) == "function" then
        local ok, combat = pcall(UnitAffectingCombat, "player")
        if ok and combat then return true end
    end
    if type(UnitIsDeadOrGhost) == "function" then
        local ok, dead = pcall(UnitIsDeadOrGhost, "player")
        if ok and dead then return true end
    end
    if type(UnitOnTaxi) == "function" then
        local ok, taxi = pcall(UnitOnTaxi, "player")
        if ok and taxi then return true end
    end
    return false
end

function Arrow:WrongLevelWindowOpen()
    local frames = { QuestFrame, GossipFrame, BankFrame, ClassTrainerFrame }
    for i = 1, #frames do
        local frame = frames[i]
        if ZC.FrameOnScreen then
            if ZC.FrameOnScreen(frame) then return true end
        elseif frame and type(frame.IsVisible) == "function" then
            local ok, visible = pcall(frame.IsVisible, frame)
            if ok and visible then return true end
        elseif frame and type(frame.IsShown) == "function" then
            local ok, shown = pcall(frame.IsShown, frame)
            if ok and shown then return true end
        end
    end
    return false
end

function Arrow:IndoorHintShowing()
    if self.indoorText and self.indoorText.IsShown and self.indoorText:IsShown() then
        return true
    end
    local hint = ZC.lastScan and ZC.lastScan.indoorHint
    local exit = self.currentStop and self.currentStop.exitStop
    return (hint or exit) and true or false
end

local function SpawnMarksFloor(spawns)
    if type(spawns) ~= "table" then return false end
    for _, points in pairs(spawns) do
        if type(points) == "table" then
            for i = 1, #points do
                local p = points[i]
                if type(p) == "table" and (p[3] ~= nil or p.floor ~= nil or p.z ~= nil) then
                    return true
                end
            end
        end
    end
    return false
end

function Arrow:WrongLevelMultiLevel(stop)
    if not stop then return false end
    if stop.floor ~= nil or stop.height ~= nil or stop.z ~= nil or stop.dungeonLevel ~= nil then
        return true
    end
    local mapID = stop.mapID
    if mapID and self.MULTI_LEVEL_MAPS[mapID] then return true end
    if ZC.QuestData and stop.questID and ZC.QuestData.IsDungeonQuest and ZC.QuestData:IsDungeonQuest(stop.questID) then
        return true
    end
    if ZC.Exits and ZC.Exits.FindSpot and mapID and stop.x and stop.y then
        local spot = ZC.Exits:FindSpot(mapID, stop.x, stop.y)
        if spot then return true end
    end
    if stop.npcID and _G.NpcDB and _G.NpcDB.Get then
        local ok, spawns = pcall(_G.NpcDB.Get, stop.npcID, "spawns")
        if ok and SpawnMarksFloor(spawns) then return true end
    end
    if stop.objectID and _G.ObjectDB and _G.ObjectDB.Get then
        local ok, spawns = pcall(_G.ObjectDB.Get, stop.objectID, "spawns")
        if ok and SpawnMarksFloor(spawns) then return true end
    end
    return false
end

function Arrow:WrongLevelCanHelp(stop)
    local indoors = ZC.Exits and ZC.Exits.PlayerIsIndoors and ZC.Exits:PlayerIsIndoors()
    if indoors == true then return true end
    if type(IsIndoors) == "function" then
        local ok, value = pcall(IsIndoors)
        if ok and value then return true end
    end
    return self:WrongLevelMultiLevel(stop)
end

function Arrow:WrongLevelProgressKey(stop)
    if not stop or not stop.questID or not ZC.QuestData or not ZC.QuestData.GetActiveQuestLog then
        return nil
    end
    local log = ZC.lastScan and ZC.lastScan.activeLog
    if type(log) ~= "table" then
        local ok, got = pcall(ZC.QuestData.GetActiveQuestLog, ZC.QuestData)
        if not ok or type(got) ~= "table" then return nil end
        log = got
    end
    local info = log[stop.questID] or log[tostring(stop.questID)]
    if type(info) ~= "table" then return nil end
    local bits = { tostring(info.isComplete and 1 or 0) }
    for i = 1, #(info.objectives or {}) do
        local o = info.objectives[i]
        bits[#bits + 1] = tostring(o and o.numFulfilled or "")
    end
    return table.concat(bits, ":")
end

function Arrow:WrongLevelTargeted(stop)
    if not stop or type(UnitExists) ~= "function" then return false end
    local ok, exists = pcall(UnitExists, "target")
    if not ok or not exists then return false end
    if stop.npcID and type(UnitGUID) == "function" then
        local okG, guid = pcall(UnitGUID, "target")
        if okG and type(guid) == "string" then
            local id = guid:match("-(%d+)-%d+$")
            if tonumber(id) == tonumber(stop.npcID) then return true end
        end
    end
    if type(UnitName) == "function" then
        local okN, name = pcall(UnitName, "target")
        if okN and type(name) == "string" and name ~= "" then
            if stop.name == name or stop.sublabel == name then return true end
        end
    end
    return false
end

function Arrow:UpdateWrongLevelHint(stop, insideArea, dist)
    if not self.wrongLevelText then return end
    local now = (GetTime and GetTime()) or 0
    local last = self.wrongLevelLastTick or now
    local dt = now - last
    if dt < 0 then dt = 0 end
    if dt > 1 then dt = 1 end
    self.wrongLevelLastTick = now

    local stopID = stop and stop.id
    if stopID ~= self.wrongLevelStopID then
        self.wrongLevelElapsed = 0
        self.wrongLevelInteracted = false
        self.wrongLevelStopID = stopID
    end

    local radius = tonumber(stop and stop.areaRadius) or 35
    local inRadius = type(dist) == "number" and dist <= radius
    local inArea = insideArea == true or inRadius
    if not stop or stop.kind == "CORPSE" or stop.exitStop or not inArea then
        self.wrongLevelElapsed = 0
        self.wrongLevelInteracted = false
        self.wrongLevelProgress = nil
        self.wrongLevelText:SetText("")
        self.wrongLevelText:Hide()
        self:LayoutLines()
        return
    end

    local progress = self:WrongLevelProgressKey(stop)
    if progress and self.wrongLevelProgress and progress ~= self.wrongLevelProgress then
        self.wrongLevelElapsed = 0
    end
    if progress then self.wrongLevelProgress = progress end
    if self:WrongLevelTargeted(stop) then
        self.wrongLevelElapsed = 0
        self.wrongLevelText:SetText("")
        self.wrongLevelText:Hide()
        self:LayoutLines()
        return
    end

    if self:WrongLevelWindowOpen() then
        self.wrongLevelInteracted = true
    end
    if self:IndoorHintShowing() then
        self.wrongLevelElapsed = 0
        self.wrongLevelText:SetText("")
        self.wrongLevelText:Hide()
        self:LayoutLines()
        return
    end
    if self.wrongLevelInteracted or self:WrongLevelPaused() then
        self.wrongLevelText:SetText("")
        self.wrongLevelText:Hide()
        self:LayoutLines()
        return
    end

    self.wrongLevelElapsed = (self.wrongLevelElapsed or 0) + dt
    local need = self:WrongLevelCanHelp(stop) and self.WRONG_LEVEL_SECONDS or self.WRONG_LEVEL_LINGER
    if (not self:WrongLevelCanHelp(stop)) and self.wrongLevelElapsed < need then
        self.wrongLevelText:SetText("")
        self.wrongLevelText:Hide()
    elseif self.wrongLevelElapsed >= need then
        self.wrongLevelText:SetText("|cFFFFAA33" .. self.WRONG_LEVEL_TEXT .. "|r")
        self.wrongLevelText:Show()
    else
        self.wrongLevelText:SetText("")
        self.wrongLevelText:Hide()
    end
    self:LayoutLines()
end


-- v1.7.5: timer line under the distance line. Display only; never affects routing.
Arrow.TIMER_LINE_HEIGHT = 14
Arrow.ITEM_SCAN_INTERVAL = 1.0
Arrow._bagTimersDirty = true

function Arrow:MarkBagTimersDirty()
    self._bagTimersDirty = true
end

local function Now()
    return (GetTime and GetTime()) or 0
end

function Arrow:FormatClock(sec)
    sec = math.max(0, math.floor((tonumber(sec) or 0) + 0.5))
    if sec >= 3600 then
        return string.format("%d:%02d:%02d", math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60)
    end
    return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
end

local function QuestTitle(questID)
    local title
    if C_QuestLog and C_QuestLog.GetTitleForQuestID then
        local ok, t = pcall(C_QuestLog.GetTitleForQuestID, questID)
        if ok then title = t end
    end
    if (not title or title == "") and C_QuestLog and C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetInfo then
        local ok, idx = pcall(C_QuestLog.GetLogIndexForQuestID, questID)
        if ok and idx then
            local ok2, info = pcall(C_QuestLog.GetInfo, idx)
            if ok2 and type(info) == "table" then title = info.title end
        end
    end
    if not title or title == "" then title = "Quest " .. tostring(questID) end
    return title
end

-- Active timed quests: C_QuestLog.GetQuestTimers() -> { { questID = , questTimer = seconds left }, ... }
function Arrow:CollectQuestTimers(out)
    if not (C_QuestLog and type(C_QuestLog.GetQuestTimers) == "function") then return end
    local ok, list = pcall(C_QuestLog.GetQuestTimers)
    if not ok or type(list) ~= "table" then return end
    for _, qt in pairs(list) do
        if type(qt) == "table" then
            local id = tonumber(qt.questID)
            local left = tonumber(qt.questTimer)
            if id and left and left > 0 then
                out[#out + 1] = { kind = "quest", id = id, name = QuestTitle(id), seconds = left, sort = left }
            end
        end
    end
end

-- Duration tooltip lines, e.g. "Duration: 29 min". Built from the client's own
-- global strings so other locales work; English text is the fallback.
local function DurationPatterns()
    if Arrow._durPatterns then return Arrow._durPatterns end
    local pats = {}
    local function add(fmt, unit)
        if type(fmt) ~= "string" then return end
        local p = fmt:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
        p = p:gsub("%%%%d", "(%%d+)")
        pats[#pats + 1] = { pat = "^%s*" .. p .. "%s*$", unit = unit }
    end
    add(_G.ITEM_DURATION_DAYS or "Duration: %d days", 86400)
    add(_G.ITEM_DURATION_HOURS or "Duration: %d hrs", 3600)
    add(_G.ITEM_DURATION_MIN or "Duration: %d min", 60)
    add(_G.ITEM_DURATION_SEC or "Duration: %d sec", 1)
    add("Duration: %d day", 86400)
    add("Duration: %d hr", 3600)
    Arrow._durPatterns = pats
    return pats
end

-- Returns approximate remaining seconds (tooltip unit is rounded) and the
-- tooltip's own duration text, or nil when the line is not a duration line.
function Arrow:ParseDurationLine(text)
    if type(text) ~= "string" then return nil end
    local clean = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    for _, p in ipairs(DurationPatterns()) do
        local n = clean:match(p.pat)
        if n then return tonumber(n) * p.unit, (clean:match("^%s*(.-)%s*$")) end
    end
    return nil
end

local function BagItemID(bag, slot, info)
    if info and info.itemID then return info.itemID end
    if C_Container and C_Container.GetContainerItemID then
        local ok, id = pcall(C_Container.GetContainerItemID, bag, slot)
        if ok then return id end
    end
    return nil
end

local function IsQuestItem(bag, slot, itemID)
    if C_Container and C_Container.GetContainerItemQuestInfo then
        local ok, qi = pcall(C_Container.GetContainerItemQuestInfo, bag, slot)
        if ok and type(qi) == "table" and qi.isQuestItem then return true end
    end
    if itemID and C_Item and C_Item.GetItemInfoInstant then
        local ok, _, _, _, _, _, classID = pcall(C_Item.GetItemInfoInstant, itemID)
        if ok and classID == 12 then return true end
    end
    return false
end

local function NumSlots(bag)
    if C_Container and C_Container.GetContainerNumSlots then
        local ok, n = pcall(C_Container.GetContainerNumSlots, bag)
        if ok and tonumber(n) then return tonumber(n) end
    end
    if GetContainerNumSlots then
        local ok, n = pcall(GetContainerNumSlots, bag)
        if ok and tonumber(n) then return tonumber(n) end
    end
    return 0
end

local function ReadSlotTimer(self, bag, slot, itemID, info)
    local ok, data = pcall(C_TooltipInfo.GetBagItem, bag, slot)
    if ok and type(data) == "table" and type(data.lines) == "table" then
        for _, line in ipairs(data.lines) do
            local secs, label = self:ParseDurationLine(line and line.leftText)
            if secs then
                local name = (info and info.itemName) or nil
                if not name and C_Item and C_Item.GetItemNameByID then
                    local okN, n = pcall(C_Item.GetItemNameByID, itemID)
                    if okN then name = n end
                end
                return {
                    kind = "item", id = itemID, name = name or ("Item " .. tostring(itemID)),
                    seconds = secs, sort = secs, label = label,
                    bag = bag, slot = slot,
                }
            end
        end
    end
    return nil
end

-- Quest items in the bags whose tooltip shows a "Duration:" line (timed quest
-- items). Full bag discovery runs when bags change; between bag updates only
-- the known timed-item slots are re-read (0 tooltip calls when carrying none).
function Arrow:ScanTimedQuestItems(fullScan)
    local found = {}
    if not (C_TooltipInfo and type(C_TooltipInfo.GetBagItem) == "function") then return found end
    if not fullScan and self._bagTimersDirty == false and type(self._timedItemSlots) == "table" then
        if #self._timedItemSlots == 0 then return found end
        local slotsValid = true
        for i = 1, #self._timedItemSlots do
            local s = self._timedItemSlots[i]
            local curID = BagItemID(s.bag, s.slot, nil)
            if curID ~= s.id then
                slotsValid = false
                break
            end
            local entry = ReadSlotTimer(self, s.bag, s.slot, s.id, { itemName = s.name })
            if entry then found[#found + 1] = entry end
        end
        if slotsValid then return found end
        found = {}
    end

    local slots = {}
    for bag = 0, 4 do
        for slot = 1, NumSlots(bag) do
            local info
            if C_Container and C_Container.GetContainerItemInfo then
                local ok, i = pcall(C_Container.GetContainerItemInfo, bag, slot)
                if ok then info = i end
            end
            local itemID = BagItemID(bag, slot, info)
            if itemID and IsQuestItem(bag, slot, itemID) then
                local entry = ReadSlotTimer(self, bag, slot, itemID, info)
                if entry then
                    found[#found + 1] = entry
                    slots[#slots + 1] = { bag = bag, slot = slot, id = itemID, name = entry.name }
                end
            end
        end
    end
    self._timedItemSlots = slots
    self._bagTimersDirty = false
    return found
end

function Arrow:GetTimers(force)
    local now = Now()
    if force or self._bagTimersDirty ~= false or not self._itemTimers or (now - (self._itemScanAt or -100)) >= self.ITEM_SCAN_INTERVAL or now < (self._itemScanAt or 0) then
        local ok, items = pcall(self.ScanTimedQuestItems, self, force == true)
        self._itemTimers = (ok and items) or {}
        self._itemScanAt = now
    end
    local list = {}
    self:CollectQuestTimers(list)
    for _, e in ipairs(self._itemTimers) do
        local c = {}
        for k, v in pairs(e) do c[k] = v end
        list[#list + 1] = c
    end
    table.sort(list, function(a, b)
        if a.sort ~= b.sort then return a.sort < b.sort end
        return tostring(a.name) < tostring(b.name)
    end)
    for _, e in ipairs(list) do
        if e.kind == "quest" then
            e.text = self:FormatClock(e.seconds)
        else
            local lbl = e.label or ""
            e.text = lbl:match(":%s*(.+)$") or lbl
        end
    end
    return list
end

function Arrow:LayoutLines()
    if not self.frame or not self.hintText then return end
    local timerShown = self.timerShown and true or false
    local hintShown = self.flightHint and self.flightHint ~= "" and true or false
    local indoorShown = self.indoorText and self.indoorText.IsShown and self.indoorText:IsShown()
    local wrongShown = self.wrongLevelText and self.wrongLevelText.IsShown and self.wrongLevelText:IsShown()
    local below = self.distText
    if indoorShown then
        self.indoorText:ClearAllPoints()
        self.indoorText:SetPoint("TOPLEFT", self.distText, "BOTTOMLEFT", 0, -3)
        self.indoorText:SetPoint("RIGHT", self.frame, "RIGHT", -8, 0)
        below = self.indoorText
    end
    if self.wrongLevelText then
        self.wrongLevelText:ClearAllPoints()
        self.wrongLevelText:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -3)
        self.wrongLevelText:SetPoint("RIGHT", self.frame, "RIGHT", -8, 0)
        if wrongShown then below = self.wrongLevelText end
    end
    if self.timerText then
        self.timerText:ClearAllPoints()
        self.timerText:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -3)
        self.timerText:SetPoint("RIGHT", self.frame, "RIGHT", -8, 0)
        if timerShown then below = self.timerText end
    end
    self.hintText:ClearAllPoints()
    self.hintText:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -3)
    self.hintText:SetPoint("RIGHT", self.frame, "RIGHT", -8, 0)
    local h = 78
    if indoorShown then h = h + 14 end
    if wrongShown then h = h + 14 end
    if hintShown then h = h + 14 end
    if timerShown then h = h + self.TIMER_LINE_HEIGHT end
    self.frame:SetHeight(h)
end

function Arrow:UpdateTimer(force)
    if not self.frame or not self.timerText then return end
    local list = self:GetTimers(force)
    self.timerList = list
    if #list == 0 then
        self.timerText:SetText("")
        self.timerText:Hide()
        if self.timerShown then
            self.timerShown = false
            self:LayoutLines()
        end
        return
    end
    local first = list[1]
    local txt = "|cFFFFCC66Timer:|r |cFFFFF1C2" .. tostring(first.name) .. " " .. tostring(first.text) .. "|r"
    if #list > 1 then
        txt = txt .. " |cFFCCCCCC(+" .. (#list - 1) .. " more)|r"
    end
    self.timerText:SetText(txt)
    self.timerText:Show()
    if not self.timerShown then
        self.timerShown = true
        self:LayoutLines()
    end
end

-- v1.1.0: intra-zone flight suggestion line under the distance.
function Arrow:SetFlightHint(text)
    self.flightHint = text
    if not self.frame then self:Create() end
    if text and text ~= "" then
        self.hintText:SetText("|cFF73E6D9" .. text .. "|r")
        self.hintText:Show()
    else
        self.hintText:SetText("")
        self.hintText:Hide()
    end
    self:LayoutLines()
end

-- v1.5.0: brief "(Nearby!)" tag when a book/secret is close.
function Arrow:ShowNearby(stopID)
    self.nearbyStopID = stopID
    self.nearbyUntil = (GetTime and GetTime() or 0) + 10
end
