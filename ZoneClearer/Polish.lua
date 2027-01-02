local addonName, ZC = ...

local Polish = {}
ZC.Polish = Polish

local GOLD = { 1, 0.82, 0 }
local function Tip(owner, title, body)
    if not GameTooltip or not owner then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(title, GOLD[1], GOLD[2], GOLD[3])
    if body then GameTooltip:AddLine(body, 0.92, 0.92, 0.92, true) end
    GameTooltip:Show()
end
Polish.Tip = Tip

function Polish:SaveFrame(frame, key)
    if not frame or not ZoneClearerDB or not key then return end
    local point, _, relPoint, x, y = frame:GetPoint()
    ZoneClearerDB[key] = {
        point = point, relPoint = relPoint, x = x, y = y,
        w = frame:GetWidth(), h = frame:GetHeight(),
    }
end

function Polish:RestoreFrame(frame, key)
    local p = ZoneClearerDB and ZoneClearerDB[key]
    if not frame or type(p) ~= "table" then return end
    frame:ClearAllPoints()
    frame:SetPoint(p.point or "CENTER", UIParent, p.relPoint or "CENTER", p.x or 0, p.y or 0)
    if p.w and p.h and frame.SetSize then
        local w, h = p.w, p.h
        if frame._zcMinW and w < frame._zcMinW then w = frame._zcMinW end
        if frame._zcMinH and h < frame._zcMinH then h = frame._zcMinH end
        frame:SetSize(w, h)
    end
end

function Polish:MakeResizable(frame, key, minW, minH)
    if not frame or not frame.SetResizable then return end
    frame:SetResizable(true)
    frame._zcMinW = minW or 280
    frame._zcMinH = minH or 180
    local bounded = false
    if type(frame.SetResizeBounds) == "function" then
        bounded = pcall(frame.SetResizeBounds, frame, frame._zcMinW, frame._zcMinH, 900, 800)
    end
    if not bounded and type(frame.SetMinResize) == "function" then
        pcall(frame.SetMinResize, frame, frame._zcMinW, frame._zcMinH)
        if type(frame.SetMaxResize) == "function" then pcall(frame.SetMaxResize, frame, 900, 800) end
    end
    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetScript("OnMouseDown", function()
        if frame.StartSizing then frame:StartSizing("BOTTOMRIGHT") end
    end)
    grip:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        Polish:SaveFrame(frame, key)
    end)
    grip:SetScript("OnEnter", function(b) Tip(b, "Resize", "Drag to resize this window. The size is saved for this character.") end)
    grip:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    frame.resizeGrip = grip
end

function Polish:AddHelpButton(frame, anchor)
    if not frame or frame.helpBtn then return frame and frame.helpBtn end
    local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    b:SetSize(20, 20)
    if anchor then
        b:SetPoint("RIGHT", anchor, "LEFT", -2, 0)
    else
        b:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -28, -6)
    end
    b:SetText("?")
    b:SetScript("OnClick", function() Polish:ShowTour(true) end)
    b:SetScript("OnEnter", function(btn) Tip(btn, "Help", "Replay the short tour, or read the quick guide.") end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    frame.helpBtn = b
    return b
end

local TOUR = {
    { title = "The arrow", body = "The arrow points at the next stop. Follow it, and ZoneClearer picks the next place when you finish." },
    { title = "Next Stops", body = "The tracker lists the next places in order. Left-click a row to point the arrow there." },
    { title = "Checklist", body = "Checklist shows quests, books, recipes, pets, and hidden quests for this zone." },
    { title = "Skip", body = "Skip hides a stop you do not want. Restore Skipped brings those stops back." },
    { title = "Settings", body = "Basic settings cover everyday play. Advanced stays out of the way until you need it. /zc options opens the game settings page." },
}

function Polish:ShowTour(force)
    if not ZoneClearerDB then return end
    if not force and ZoneClearerDB.tourDone then return end
    local UI = ZC.UI
    if not UI then return end
    if not self.tour then
        local f = CreateFrame("Frame", "ZoneClearerTourFrame", UIParent, "BackdropTemplate")
        f:SetSize(360, 180)
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
        f:SetFrameStrata("DIALOG")
        f:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
            tile = true, tileSize = 32, edgeSize = 24,
            insets = { left = 6, right = 6, top = 6, bottom = 6 },
        })
        f:SetBackdropColor(0.07, 0.06, 0.04, 0.96)
        local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -16)
        local body = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        body:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
        body:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        body:SetJustifyH("LEFT")
        body:SetWordWrap(true)
        local nextBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        nextBtn:SetSize(80, 22)
        nextBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 14)
        local doneBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        doneBtn:SetSize(80, 22)
        doneBtn:SetPoint("RIGHT", nextBtn, "LEFT", -6, 0)
        doneBtn:SetText("Done")
        f.title, f.body, f.nextBtn, f.doneBtn = title, body, nextBtn, doneBtn
        nextBtn:SetScript("OnClick", function()
            Polish.tourStep = (Polish.tourStep or 1) + 1
            if Polish.tourStep > #TOUR then
                Polish:FinishTour()
            else
                Polish:PaintTour()
            end
        end)
        doneBtn:SetScript("OnClick", function() Polish:FinishTour() end)
        nextBtn:SetScript("OnEnter", function(b) Tip(b, "Next", "Show the next short tip.") end)
        doneBtn:SetScript("OnEnter", function(b) Tip(b, "Done", "Close the tour. You can open it again with the ? button.") end)
        nextBtn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        doneBtn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        self.tour = f
    end
    self.tourStep = 1
    self:PaintTour()
    self.tour:Show()
end

function Polish:PaintTour()
    local step = TOUR[self.tourStep or 1]
    if not step or not self.tour then return end
    self.tour.title:SetText(step.title)
    self.tour.body:SetText(step.body)
    self.tour.nextBtn:SetText((self.tourStep or 1) >= #TOUR and "Done" or "Next")
end

function Polish:FinishTour()
    if ZoneClearerDB then ZoneClearerDB.tourDone = true end
    if self.tour then self.tour:Hide() end
end

function Polish:MaybeTip(key, text)
    if not ZoneClearerDB then return end
    ZoneClearerDB.seenTips = ZoneClearerDB.seenTips or {}
    if ZoneClearerDB.seenTips[key] then return end
    ZoneClearerDB.seenTips[key] = true
    if ZC.Print then ZC:Print(text) end
end

local function PaceNow()
    if time then return time() end
    if GetTime then return GetTime() end
    return 0
end

function Polish:PaceStore()
    if not ZoneClearerDB then return nil end
    local created = type(ZoneClearerDB.zonePaceByMap) ~= "table"
    if created then
        ZoneClearerDB.zonePaceByMap = {}
    end
    local old = ZoneClearerDB.zonePace
    if created and type(old) == "table" and old.mapID and not ZoneClearerDB.zonePaceByMap[tostring(old.mapID)] then
        ZoneClearerDB.zonePaceByMap[tostring(old.mapID)] = {
            samples = old.samples or 0,
            seconds = old.seconds or 0,
            left = old.left,
            at = old.at,
        }
    end
    return ZoneClearerDB.zonePaceByMap
end

function Polish:NotePace(scan, route)
    if not scan or not scan.mapID or not ZoneClearerDB then return end
    local store = self:PaceStore()
    if not store then return end
    local key = tostring(scan.mapID)
    local left = route and #route or 0
    local now = PaceNow()
    local pace = store[key]
    if type(pace) ~= "table" then
        store[key] = { left = left, at = now, samples = 0, seconds = 0 }
        ZoneClearerDB.zonePace = store[key]
        ZoneClearerDB.zonePace.mapID = scan.mapID
        return
    end
    if left < (pace.left or left) then
        local gained = (pace.left or left) - left
        local dt = now - (pace.at or now)
        -- Ignore a logout or reload gap. Only count time spent finishing stops.
        if dt >= 1 and dt <= 900 then
            pace.samples = (pace.samples or 0) + gained
            pace.seconds = (pace.seconds or 0) + dt
        end
    end
    pace.left = left
    pace.at = now
    ZoneClearerDB.zonePace = pace
    pace.mapID = scan.mapID
end

function Polish:RouteYards(route)
    local yards = 0
    if type(route) ~= "table" then return 0 end
    for i = 1, #route do
        local stop = route[i]
        if stop and type(stop.distYards) == "number" and i == 1 then
            yards = yards + stop.distYards
        elseif stop and route[i - 1] and stop.x and route[i - 1].x and ZC.Router and ZC.Router.DistanceYards then
            local mapID = stop.mapID or route[i - 1].mapID
            yards = yards + ZC.Router:DistanceYards(mapID, route[i - 1].x, route[i - 1].y, stop.x, stop.y)
        elseif stop and type(stop.distYards) == "number" then
            yards = yards + math.min(stop.distYards, 80)
        end
    end
    return yards
end

function Polish:ZonePercent(scan)
    local stats = scan and scan.stats
    if type(stats) ~= "table" then return 0 end
    local done = (stats.questsDone or 0) + (stats.secretsDone or 0) + (stats.recipesDone or 0) + (stats.petsDone or 0)
    local total = (stats.questsTotal or 0) + (stats.secretsTotal or 0) + (stats.recipesTotal or 0) + (stats.petsTotal or 0)
    if (stats.questsTotal or 0) > 0 then
        local questPct = ((stats.questsDone or 0) / stats.questsTotal) * 100
        if questPct >= 90 then return questPct end
    end
    if total <= 0 then return 0 end
    return (done / total) * 100
end

function Polish:FormatEta(minutes)
    minutes = math.max(1, math.floor((tonumber(minutes) or 1) + 0.5))
    if minutes > 60 then
        local hours = math.floor(minutes / 60)
        local rem = minutes % 60
        local hourText = (hours == 1) and "1 hour" or (tostring(hours) .. " hours")
        if rem == 0 then
            return "About " .. hourText .. " left to clear this zone"
        end
        local minText = (rem == 1) and "1 minute" or (tostring(rem) .. " minutes")
        return "About " .. hourText .. " " .. minText .. " left to clear this zone"
    end
    if minutes == 1 then
        return "About 1 minute left to clear this zone"
    end
    return string.format("About %d minutes left to clear this zone", minutes)
end

-- Remaining route time: walk the stops in order at running speed, plus a short
-- stop at each objective. Saved pace is not used here; a bad sample made a
-- 29-stop Barrens route look like 1 minute.
function Polish:RouteMinutes(route)
    local yards = 0
    local prev
    for i = 1, #(route or {}) do
        local stop = route[i]
        if stop then
            if i == 1 and type(stop.distYards) == "number" then
                yards = yards + stop.distYards
            elseif prev and stop.x and prev.x and ZC.Router and ZC.Router.WalkYards then
                local mapID = stop.mapID or prev.mapID
                yards = yards + ZC.Router:WalkYards(mapID, prev.x, prev.y, stop.x, stop.y)
            elseif type(stop.distYards) == "number" then
                yards = yards + stop.distYards
            end
            prev = stop
        end
    end
    local travelMin = (yards / 7) / 60
    local stopMin = #(route or {}) * 0.75
    return travelMin + stopMin
end

function Polish:EtaText(route, scan)
    local left = route and #route or 0
    if left <= 0 then return nil end
    if left <= 3 or self:ZonePercent(scan) >= 90 then
        return string.format("almost done, %d stops left", left)
    end
    return self:FormatEta(self:RouteMinutes(route))
end

function Polish:RememberAlt(scan)
    if not scan or not scan.mapID then return end
    ZoneClearerAccount = ZoneClearerAccount or {}
    ZoneClearerAccount.chars = ZoneClearerAccount.chars or {}
    local name = UnitName and UnitName("player") or "Unknown"
    local stats = scan.stats or {}
    ZoneClearerAccount.chars[name] = {
        zone = scan.zoneName,
        mapID = scan.mapID,
        questsLeft = math.max(0, (stats.questsTotal or 0) - (stats.questsDone or 0)),
        booksLeft = math.max(0, (stats.secretsTotal or 0) - (stats.secretsDone or 0)),
    }
end

function Polish:AltLines()
    local chars = ZoneClearerAccount and ZoneClearerAccount.chars
    if type(chars) ~= "table" then return {} end
    local lines = { "", "Other characters" }
    local names = {}
    for name in pairs(chars) do names[#names + 1] = name end
    table.sort(names)
    for i = 1, #names do
        local row = chars[names[i]]
        if row and ((row.questsLeft or 0) > 0 or (row.booksLeft or 0) > 0) then
            lines[#lines + 1] = string.format("%s  %s  quests %d  books %d", names[i], row.zone or "zone", row.questsLeft or 0, row.booksLeft or 0)
        end
    end
    return lines
end

function Polish:TrainerHint(scan)
    if not scan or type(scan.trainersList) ~= "table" or not ZC.TrainersData then return nil, nil end
    local TD = ZC.TrainersData
    local counts, first = {}, nil
    for i = 1, #scan.trainersList do
        local row = scan.trainersList[i]
        local e = row and row.entry
        if e and TD.CanTrainNow and TD:CanTrainNow(e) then
            counts[e.profession] = (counts[e.profession] or 0) + 1
            if not first then first = e end
        end
    end
    local best, n = nil, 0
    for prof, count in pairs(counts) do
        if count > n then best, n = prof, count end
    end
    if not best then return nil, nil end
    return string.format("%d new %s ranks in town", n, best), first
end

function Polish:Celebrate(scan)
    if not ZoneClearerDB or ZoneClearerDB.celebrateZone == false then return end
    if not scan or not scan.mapID then return end
    if self._celebrated == scan.mapID then return end
    self._celebrated = scan.mapID
    if PlaySound then
        pcall(PlaySound, 888) -- SOUNDKIT fallback; guarded if the id is missing
        if PlaySoundFile then pcall(PlaySound, 8959) end
    end
    if not self.banner then
        local f = CreateFrame("Frame", "ZoneClearerClearBanner", UIParent, "BackdropTemplate")
        f:SetSize(320, 54)
        f:SetPoint("TOP", UIParent, "TOP", 0, -120)
        f:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
        local text = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        text:SetPoint("CENTER")
        f.text = text
        self.banner = f
    end
    local stats = scan.stats or {}
    self.banner.text:SetText(string.format("Zone cleared: %s", scan.zoneName or "this zone"))
    self.banner:Show()
    if ZC.Print then
        ZC:Print(string.format("%s is clear. Quests %d, books %d, recipes %d, pets %d.",
            scan.zoneName or "Zone", stats.questsDone or 0, stats.secretsDone or 0, stats.recipesDone or 0, stats.petsDone or 0))
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(6, function() if Polish.banner then Polish.banner:Hide() end end)
    end
end

function Polish:ClearPins()
    for _, pool in pairs(self.pinPools or {}) do
        for i = 1, #pool do
            if pool[i].Hide then pool[i]:Hide() end
        end
    end
end

-- Forever 1.60.1 ObjectIconsAtlas is 1024x1024. Each of these icons is one
-- 32x32 cell. Cropping a quarter of the sheet draws a jumble of many icons.
-- Coordinates come from UiTextureAtlasMember for atlas 647, build 1.60.1.71346.
Polish.PIN_ATLAS = "Interface\\Minimap\\ObjectIconsAtlas"
Polish.PIN_ATLAS_SIZE = 1024
Polish.PIN_ICON_PX = 32
Polish.PIN_COORDS = {
    PICKUP = { 481 / 1024, 513 / 1024, 956 / 1024, 988 / 1024 }, -- quest-wrapper-available
    TURNIN = { 923 / 1024, 955 / 1024, 514 / 1024, 546 / 1024 }, -- questturnin
    OBJECTIVE = { 787 / 1024, 819 / 1024, 514 / 1024, 546 / 1024 }, -- questobjective
    BOOK = { 0, 1, 0, 1 },
    SECRET = { 0, 1, 0, 1 },
    RECIPE = { 753 / 1024, 785 / 1024, 480 / 1024, 512 / 1024 }, -- profession
    PET = { 617 / 1024, 649 / 1024, 990 / 1024, 1022 / 1024 }, -- wildbattlepet
    TRAINER = { 379 / 1024, 411 / 1024, 650 / 1024, 682 / 1024 }, -- class
    FLIGHT = { 549 / 1024, 581 / 1024, 412 / 1024, 444 / 1024 }, -- flightmaster
    CORPSE = { 0, 1, 0, 1 },
}
Polish.PIN_TEXTURE = {
    BOOK = "Interface\\Icons\\INV_Misc_Book_09",
    SECRET = "Interface\\Icons\\INV_Misc_Map_01",
    CORPSE = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
}
Polish.PIN_KIND_LABEL = {
    PICKUP = "Pickup",
    TURNIN = "Turn-in",
    OBJECTIVE = "Objective",
    BOOK = "Book",
    SECRET = "Secret",
    RECIPE = "Recipe",
    PET = "Pet",
    TRAINER = "Trainer",
    FLIGHT = "Flight",
    CORPSE = "Corpse",
}

function Polish:PinIcon(kind)
    kind = kind or "OBJECTIVE"
    local coords = self.PIN_COORDS[kind] or self.PIN_COORDS.OBJECTIVE
    local texture = self.PIN_TEXTURE[kind] or self.PIN_ATLAS
    return texture, coords[1], coords[2], coords[3], coords[4]
end

local function PinTooltip(pin)
    if not GameTooltip or not pin then return end
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    local stops = pin.stops or {}
    if #stops == 0 then
        GameTooltip:AddLine("Route stop", GOLD[1], GOLD[2], GOLD[3])
    elseif #stops == 1 then
        local stop = stops[1]
        local kind = Polish.PIN_KIND_LABEL[stop.kind] or stop.kind or "Stop"
        GameTooltip:AddLine(string.format("%d. %s", stop.routeIndex or 1, stop.name or "Stop"), GOLD[1], GOLD[2], GOLD[3])
        GameTooltip:AddLine(kind, 0.92, 0.92, 0.92, true)
        if stop.sublabel and stop.sublabel ~= "" then
            GameTooltip:AddLine(stop.sublabel, 0.8, 0.8, 0.8, true)
        end
    else
        GameTooltip:AddLine(string.format("%d stops here", #stops), GOLD[1], GOLD[2], GOLD[3])
        for i = 1, #stops do
            local stop = stops[i]
            local kind = Polish.PIN_KIND_LABEL[stop.kind] or stop.kind or "Stop"
            GameTooltip:AddLine(string.format("%d. %s (%s)", stop.routeIndex or i, stop.name or "Stop", kind), 0.92, 0.92, 0.92, true)
        end
    end
    GameTooltip:Show()
end

local function AcquirePin(pool, parent, i, size)
    local pin = pool[i]
    if not pin then
        pin = CreateFrame("Frame", nil, parent)
        pin:SetFrameStrata("HIGH")
        local tex = pin:CreateTexture(nil, "OVERLAY")
        tex:SetAllPoints()
        pin.tex = tex
        local num = pin:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        num:SetPoint("BOTTOM", pin, "TOP", 0, -1)
        pin.num = num
        local count = pin:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        count:SetPoint("CENTER", pin, "CENTER", 0, 0)
        pin.count = count
        -- Keep pin mouse hover for the tooltip, but never cover the map with a
        -- full-size mouse frame. The trail overlay itself lets clicks through.
        if pin.EnableMouse then pin:EnableMouse(true) end
        pin:SetScript("OnEnter", function(self) PinTooltip(self) end)
        pin:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        pool[i] = pin
    end
    pin:SetSize(size or 18, size or 18)
    return pin
end

local function PaintPin(pin, cluster)
    local first = cluster.stops[1]
    local texture, left, right, top, bottom = Polish:PinIcon(first and first.kind)
    pin.tex:SetTexture(texture)
    if pin.tex.SetTexCoord then pin.tex:SetTexCoord(left, right, top, bottom) end
    pin.stops = cluster.stops
    if pin.num then
        pin.num:SetText(tostring(first and first.routeIndex or ""))
        pin.num:Show()
    end
    if pin.count then
        if #cluster.stops > 1 then
            pin.count:SetText(tostring(#cluster.stops))
            pin.count:Show()
        else
            pin.count:SetText("")
            pin.count:Hide()
        end
    end
end

-- Group stops that land on top of each other, keeping the earliest route number.
function Polish:ClusterPins(entries, radius)
    local clusters = {}
    radius = radius or 14
    for i = 1, #entries do
        local entry = entries[i]
        local placed = false
        for c = 1, #clusters do
            local cluster = clusters[c]
            local dx, dy = entry.px - cluster.px, entry.py - cluster.py
            if (dx * dx + dy * dy) <= radius * radius then
                cluster.stops[#cluster.stops + 1] = entry.stop
                placed = true
                break
            end
        end
        if not placed then
            clusters[#clusters + 1] = { px = entry.px, py = entry.py, stops = { entry.stop } }
        end
    end
    return clusters
end

function Polish:ShowPins(route)
    local perfStart = ZC.Debug and ZC.Debug.PerfNow and ZC.Debug:PerfNow()
    route = route or (ZC.lastRoute) or {}
    self.pinPools = self.pinPools or { world = {}, mini = {} }
    if not ZoneClearerDB or ZoneClearerDB.showPins == false or (ZC.GuidancePaused and ZC:GuidancePaused()) then
        self:ClearPins()
        if perfStart then ZC.Debug:NotePerf("pins", perfStart) end
        return
    end
    local showWorld = not ZC.WorldMapRouteShown or ZC:WorldMapRouteShown()
    local showMini = not ZC.MinimapRouteShown or ZC:MinimapRouteShown()
    local trail = ZC.Trail
    local shownMap = ZoneClearerDB.targetMapID
    local worldN, miniN = 0, 0

    local mapOnScreen = WorldMapFrame and ((ZC.FrameOnScreen and ZC.FrameOnScreen(WorldMapFrame)) or (not ZC.FrameOnScreen and WorldMapFrame.IsShown and WorldMapFrame:IsShown()))
    if showWorld and mapOnScreen and WorldMapFrame.GetCanvas then
        local canvas = WorldMapFrame:GetCanvas()
        local mapID = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
        local w = canvas and canvas.GetWidth and canvas:GetWidth() or 0
        local h = canvas and canvas.GetHeight and canvas:GetHeight() or 0
        if canvas and w > 0 and h > 0 then
            local entries = {}
            for i = 1, math.min(#route, 16) do
                local stop = route[i]
                if stop and stop.x and stop.y and (not mapID or not stop.mapID or stop.mapID == mapID) then
                    stop.routeIndex = i
                    local px, py = stop.x, stop.y
                    if trail and trail.WorldMapProject then
                        px, py = trail:WorldMapProject(stop.x, stop.y, w, h)
                    else
                        px, py = (stop.x / 100) * w, -((stop.y / 100) * h)
                    end
                    entries[#entries + 1] = { px = px, py = py, stop = stop }
                end
            end
            local clusters = self:ClusterPins(entries, 16)
            for i = 1, #clusters do
                worldN = worldN + 1
                local pin = AcquirePin(self.pinPools.world, canvas, worldN, 18)
                PaintPin(pin, clusters[i])
                pin:ClearAllPoints()
                pin:SetPoint("CENTER", canvas, "TOPLEFT", clusters[i].px, clusters[i].py)
                pin:Show()
            end
        end
    end
    for i = worldN + 1, #self.pinPools.world do self.pinPools.world[i]:Hide() end

    if showMini and Minimap and trail and trail.MinimapProject and ZC.QuestData and ZC.QuestData.GetPlayerPosOnMap then
        local mapID = shownMap
        local curMap, px, py = ZC.QuestData:GetPlayerPosOnMap(mapID)
        local facing = (GetPlayerFacing and GetPlayerFacing()) or 0
        local rotate = GetCVar and GetCVar("rotateMinimap") == "1"
        local view = trail.MinimapViewRadius and trail:MinimapViewRadius() or 200
        local size = Minimap.GetWidth and Minimap:GetWidth() or 140
        local mapW, mapH = 1000, 1000
        if C_Map and C_Map.GetMapWorldSize and mapID then
            local ok, w, h = pcall(C_Map.GetMapWorldSize, mapID)
            if ok and type(w) == "number" and w > 100 then mapW, mapH = w, h end
        end
        if curMap and px and py then
            local entries = {}
            for i = 1, math.min(#route, 16) do
                local stop = route[i]
                if stop and stop.x and stop.y and (not stop.mapID or stop.mapID == mapID or stop.mapID == curMap) then
                    local mx, my = trail:MinimapProject(px, py, stop.x, stop.y, mapW, mapH, view, facing, rotate, size)
                    local radius = size / 2
                    if (mx * mx + my * my) <= (radius - 4) * (radius - 4) then
                        stop.routeIndex = i
                        entries[#entries + 1] = { px = mx, py = my, stop = stop }
                    end
                end
            end
            local clusters = self:ClusterPins(entries, 12)
            local miniParent = (trail and trail.miniFrame) or UIParent
            for i = 1, #clusters do
                miniN = miniN + 1
                local pin = AcquirePin(self.pinPools.mini, miniParent, miniN, 16)
                PaintPin(pin, clusters[i])
                pin:ClearAllPoints()
                pin:SetPoint("CENTER", Minimap, "CENTER", clusters[i].px, clusters[i].py)
                pin:Show()
            end
        end
    end
    for i = miniN + 1, #self.pinPools.mini do self.pinPools.mini[i]:Hide() end
    if perfStart then ZC.Debug:NotePerf("pins", perfStart) end
end

function Polish:ApplyChrome()
    local UI = ZC.UI
    if not UI then return end
    if UI.tracker then
        self:MakeResizable(UI.tracker, "trackerPos", 340, 240)
        self:RestoreFrame(UI.tracker, "trackerPos")
        self:AddHelpButton(UI.tracker, UI.collapseBtn)
        if UI.AnchorSlotText then UI:AnchorSlotText() end
        local buttons = {
            { UI.zoneBtn, "Set Zone", "Choose which zone to clear." },
            { UI.hereBtn, "Here", "Lock the route to the zone you are in." },
            { UI.listBtn, "Checklist", "Open the zone checklist." },
            { UI.arrowBtn, "Arrow", "Show or hide the waypoint arrow." },
            { UI.refreshBtn, "Refresh", "Rebuild the route now." },
            { UI.restoreBtn, "Restore Skipped", "Bring back stops you skipped." },
        }
        for i = 1, #buttons do
            local btn, title, body = buttons[i][1], buttons[i][2], buttons[i][3]
            if btn and btn.SetScript then
                btn:SetScript("OnEnter", function(b) Tip(b, title, body) end)
                btn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            end
        end
    end
    if UI.checklist then
        self:MakeResizable(UI.checklist, "checklistPos", 520, 280)
        self:RestoreFrame(UI.checklist, "checklistPos")
        self:AddHelpButton(UI.checklist)
    end
    if UI.overview then
        self:MakeResizable(UI.overview, "overviewPos", 520, 320)
        self:RestoreFrame(UI.overview, "overviewPos")
        self:AddHelpButton(UI.overview)
    end
    if UI.filtersFrame then
        self:MakeResizable(UI.filtersFrame, "filtersPos", 260, 420)
        self:RestoreFrame(UI.filtersFrame, "filtersPos")
        self:AddHelpButton(UI.filtersFrame)
    end
    local screenW = UIParent and UIParent.GetWidth and UIParent:GetWidth()
    if screenW and screenW > 2000 and UI.tracker and UI.tracker.GetWidth then
        local w = UI.tracker:GetWidth() or 320
        if w > screenW * 0.4 then UI.tracker:SetWidth(math.floor(screenW * 0.28)) end
    end
end

function Polish:ToggleMinimapMenu()
    if not self.miniMenu then
        local m = CreateFrame("Frame", "ZoneClearerMinimapMenu", UIParent, "BackdropTemplate")
        m:SetSize(180, 160)
        m:SetFrameStrata("DIALOG")
        m:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        local items = {
            { "Checklist", function() if ZC.UI.ToggleChecklist then ZC.UI:ToggleChecklist() end end },
            { "Settings", function() if ZC.UI.OpenOptionsPanel then ZC.UI:OpenOptionsPanel() end end },
            { "Overview", function() if ZC.UI.ToggleOverview then ZC.UI:ToggleOverview() end end },
            { "Pause guidance", function()
                if ZC.TogglePause then ZC:TogglePause() end
            end },
            { "Hide minimap button", function()
                ZoneClearerDB.minimapHide = true
                if ZC.UI.UpdateMinimapButton then ZC.UI:UpdateMinimapButton() end
                if ZC.Print then ZC:Print("Minimap button hidden. Use /zc minimap to show it again.") end
            end },
        }
        for i = 1, #items do
            local b = CreateFrame("Button", nil, m, "UIPanelButtonTemplate")
            b:SetSize(164, 22)
            b:SetPoint("TOPLEFT", m, "TOPLEFT", 8, -8 - (i - 1) * 28)
            b:SetText(items[i][1])
            if items[i][1] == "Pause guidance" then m.pauseBtn = b end
            local fn = items[i][2]
            b:SetScript("OnClick", function() fn(); m:Hide() end)
            b:SetScript("OnEnter", function(btn) Tip(btn, items[i][1], "Quick ZoneClearer action.") end)
            b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        end
        m:Hide()
        self.miniMenu = m
    end
    local menu = self.miniMenu
    if menu.pauseBtn and menu.pauseBtn.SetText then
        menu.pauseBtn:SetText((ZC.GuidancePaused and ZC:GuidancePaused()) and "Resume guidance" or "Pause guidance")
    end
    if menu:IsShown() then menu:Hide(); return end
    menu:ClearAllPoints()
    if ZC.UI and ZC.UI.minimapButton then
        menu:SetPoint("TOPRIGHT", ZC.UI.minimapButton, "BOTTOMLEFT", 0, 0)
    else
        menu:SetPoint("CENTER")
    end
    menu:Show()
end

function ZoneClearer_NextStop()
    local route = ZC.lastRoute
    if route and route[1] and ZC.PinStop then ZC:PinStop(route[1]) end
end

function ZoneClearer_SkipStop()
    local route = ZC.lastRoute
    if route and route[1] and ZC.SkipStop then ZC:SkipStop(route[1]) end
end
