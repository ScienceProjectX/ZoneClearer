local addonName, ZC = ...

local UI = {}
ZC.UI = UI

local MAX_VISIBLE_STOPS = 7
local MAX_OUTBOUND_ROWS = 3

-- v1.1.0 tracker layout metrics (used by UI:LayoutTracker so nothing overlaps)
local UI_LAYOUT = {
    WIDTH = 352,
    MARGIN = 14,
    TOP_TO_STOPS = 148,    -- top edge -> first stop row with all five category bars visible
    BAR_HEIGHT = 16,
    BAR_GAP = 3,
    FULL_BAR_STACK = 92,   -- 5 * 16 + 4 * 3, the original five-bar stack
    STOP_ROW = 24,         -- 22px row + 2px gap
    HINT_ROW = 18,
    OUTBOUND_HEAD = 22,
    OUTBOUND_ROW = 19,
    FOOTER = 52,           -- pace line + divider + 20px buttons + padding
    COLLAPSED_BAR_GAP = 8, -- title row -> first collapsed progress bar
    COLLAPSED_HEADER = 36, -- fallback title row + gap when positions are unavailable
    COLLAPSED_PAD = 12,    -- padding under the last collapsed bar or all-off note
}

local function RegisterSpecialFrame(name)
    if type(UISpecialFrames) ~= "table" or not name then return end
    for i = 1, #UISpecialFrames do
        if UISpecialFrames[i] == name then return end
    end
    table.insert(UISpecialFrames, name)
end

local function Ellipsize(fs)
    if not fs or not fs.GetText or not fs.SetText or not fs.GetStringWidth or not fs.GetWidth then return end
    local text = fs:GetText()
    if type(text) ~= "string" or text == "" then return end
    local maxW = fs:GetWidth()
    if type(maxW) ~= "number" or maxW <= 8 then return end
    if fs.fullText == nil or fs:GetText() ~= fs.shownText then
        fs.fullText = text
    end
    text = fs.fullText
    fs:SetText(text)
    local okW, strW = pcall(fs.GetStringWidth, fs)
    if not okW or type(strW) ~= "number" or strW <= maxW then
        fs.shownText = text
        return
    end
    local cut = text
    while #cut > 1 do
        cut = cut:sub(1, #cut - 1)
        fs:SetText(cut .. "...")
        local okCut, cutW = pcall(fs.GetStringWidth, fs)
        if not okCut or type(cutW) ~= "number" or cutW <= maxW then break end
    end
    fs.shownText = fs:GetText()
end

function UI:Ellipsize(fs)
    Ellipsize(fs)
end

UI.BUTTON_PAD = 10
UI.CHECKLIST_ACTION_LABELS = {
    "Mark Known", "Mark Owned", "Mark Found", "Mark Done",
    "In Bank", "In Bag", "Known", "Found", "Skip", "Pin Arrow", "Unpin",
}

local function StripColors(text)
    text = tostring(text or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    return text
end

function UI:MeasureButtonText(btn)
    if not btn then return 0 end
    local fs = btn.GetFontString and btn:GetFontString()
    if fs and fs.GetStringWidth then
        local ok, w = pcall(fs.GetStringWidth, fs)
        if ok and type(w) == "number" and w > 0 then return w end
    end
    local text = btn.GetText and btn:GetText() or ""
    return #StripColors(text) * 8
end

function UI:ButtonWidthForText(text, pad, minW)
    pad = pad or self.BUTTON_PAD
    local w = math.ceil((#StripColors(text) * 8) + pad * 2)
    if minW and w < minW then w = minW end
    return w
end

function UI:FitButtonToLabel(btn, pad, minW)
    if not btn or not btn.SetWidth then return 0 end
    pad = pad or self.BUTTON_PAD
    local w = math.ceil(self:MeasureButtonText(btn) + pad * 2)
    if minW and w < minW then w = minW end
    btn:SetWidth(w)
    return w
end

function UI:ChecklistActionWidth()
    local maxW = 0
    for i = 1, #self.CHECKLIST_ACTION_LABELS do
        local w = self:ButtonWidthForText(self.CHECKLIST_ACTION_LABELS[i], self.BUTTON_PAD, 52)
        if w > maxW then maxW = w end
    end
    return maxW
end

function UI:AnchorSlotText()
    if not self.slotText then return end
    local anchor = (self.tracker and self.tracker.helpBtn) or self.collapseBtn
    if not anchor then return end
    self.slotText:ClearAllPoints()
    self.slotText:SetPoint("RIGHT", anchor, "LEFT", -6, 0)
    if self.slotText.SetWidth then self.slotText:SetWidth(78) end
    if self.slotText.SetJustifyH then self.slotText:SetJustifyH("RIGHT") end
    if self.titleText then
        self.titleText:ClearAllPoints()
        self.titleText:SetPoint("TOPLEFT", self.tracker, "TOPLEFT", 14, -13)
        self.titleText:SetPoint("RIGHT", self.slotText, "LEFT", -6, 0)
        if self.titleText.SetJustifyH then self.titleText:SetJustifyH("LEFT") end
    end
end

local function CreateClassicStatusBar(parent, width, height, r, g, b)
    local holder = CreateFrame("Button", nil, parent, "BackdropTemplate")
    holder:SetSize(width, height)
    holder:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    holder:SetBackdropColor(0.05, 0.04, 0.03, 0.92)
    holder:SetBackdropBorderColor(0.72, 0.58, 0.24, 0.85)

    local bar = CreateFrame("StatusBar", nil, holder)
    bar:SetPoint("TOPLEFT", holder, "TOPLEFT", 3, -3)
    bar:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -3, 3)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(r, g, b, 0.92)
    bar:SetMinMaxValues(0, 100)
    bar:SetValue(0)
    if bar.EnableMouse then bar:EnableMouse(false) end

    local txt = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    txt:SetPoint("CENTER", bar, "CENTER", 0, 0)
    bar.text = txt
    bar.holder = holder
    bar.onColor = { r, g, b }
    return bar
end

local function CategoryIsOn(cat)
    if ZC.IsCategoryOn then return ZC:IsCategoryOn(cat) end
    local db = ZoneClearerDB
    if not db then return cat ~= "trainers" end
    if cat == "quests" then return db.includeQuests ~= false end
    if cat == "secrets" then return db.includeSecrets ~= false end
    if cat == "recipes" then return db.includeRecipes ~= false end
    if cat == "pets" then return db.includePets ~= false end
    if cat == "trainers" then return db.includeTrainers == true end
    return false
end

local function ProfessionFilterValue(kind)
    local db = ZoneClearerDB
    if not db then return "mine" end
    if kind == "trainers" then
        if type(db.trainersProfession) == "string" and db.trainersProfession ~= "" then
            return db.trainersProfession
        end
        return (db.trainersMyProfOnly == false) and "all" or "mine"
    end
    if type(db.recipesProfession) == "string" and db.recipesProfession ~= "" then
        return db.recipesProfession
    end
    return (db.recipesMyProfOnly == false) and "all" or "mine"
end

local function ProfessionFilterLabel(value)
    if value == "all" then return "All Professions" end
    if value == nil or value == "" or value == "mine" then return "My Professions" end
    return tostring(value)
end

local function CreateCompactCheck(parent, label, tooltip, onClick)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(20, 20)
    local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", cb, "RIGHT", 1, 0)
    fs:SetText(label)
    cb.label = fs
    cb:SetScript("OnClick", function(selfBtn)
        onClick(selfBtn:GetChecked() == true)
    end)
    if tooltip then
        cb:SetScript("OnEnter", function(selfBtn)
            GameTooltip:SetOwner(selfBtn, "ANCHOR_TOP")
            GameTooltip:AddLine(label, 1, 0.82, 0)
            GameTooltip:AddLine(tooltip, 0.9, 0.9, 0.9, true)
            GameTooltip:Show()
        end)
        cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    return cb
end

function UI:ShowCategoryBarTooltip(owner, cat, label)
    if not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(label, 1, 0.82, 0)
    GameTooltip:AddLine("On — included in the route", 0.45, 0.90, 0.45)
    GameTooltip:AddLine("Left-click: Hide / disable category (re-enable in Filters)", 0.9, 0.9, 0.9)
    local restore = ZC.IsCategorySoloOrigin and ZC:IsCategorySoloOrigin(cat)
    if restore then
        GameTooltip:AddLine("Right-click: Restore previous categories", 0.9, 0.9, 0.9)
    else
        GameTooltip:AddLine("Right-click: Solo category", 0.9, 0.9, 0.9)
    end
    GameTooltip:Show()
end

local CATEGORY_BAR_ORDER = {
    { cat = "quests", key = "questBar" },
    { cat = "secrets", key = "secretBar" },
    { cat = "recipes", key = "recipeBar" },
    { cat = "pets", key = "petBar" },
    { cat = "trainers", key = "trainerBar" },
}

function UI.VisibleCategoryBarCount()
    local n = 0
    for i = 1, #CATEGORY_BAR_ORDER do
        if CategoryIsOn(CATEGORY_BAR_ORDER[i].cat) then n = n + 1 end
    end
    return n
end

function UI.ProgressStackHeight(visibleBars)
    local n = visibleBars
    if n == nil then n = UI.VisibleCategoryBarCount() end
    if n <= 0 then return 16 end
    return n * UI_LAYOUT.BAR_HEIGHT + math.max(n - 1, 0) * UI_LAYOUT.BAR_GAP
end

function UI.TopToStops(visibleBars)
    return UI_LAYOUT.TOP_TO_STOPS - UI_LAYOUT.FULL_BAR_STACK + UI.ProgressStackHeight(visibleBars) + UI.ZoneRepStackHeight()
end

function UI.IsTrackerCollapsed()
    return ZoneClearerDB and ZoneClearerDB.collapsed == true
end

-- Fallback collapsed height when the client cannot report widget positions yet.
function UI.CollapsedTrackerHeight(visibleBars)
    local n = visibleBars
    if n == nil then n = UI.VisibleCategoryBarCount() end
    return UI_LAYOUT.COLLAPSED_HEADER + UI.ProgressStackHeight(n) + UI.ZoneRepStackHeight() + UI_LAYOUT.COLLAPSED_PAD
end

-- Collapsed bars hang from the title row. Expanded bars hang from the header buttons.
function UI:CategoryBarTopAnchor()
    if UI.IsTrackerCollapsed() then
        return self.titleText or self.collapseBtn or self.zoneBtn, -UI_LAYOUT.COLLAPSED_BAR_GAP, -UI_LAYOUT.COLLAPSED_BAR_GAP
    end
    return self.zoneBtn, -6, -8
end

-- Hide disabled category bars and pack the remaining stack under the current header.
-- Returns the last visible bar holder, or the all-off note when every category is off.
function UI:LayoutCategoryBars()
    local topAnchor, barGap, noteGap = self:CategoryBarTopAnchor()
    local prev = topAnchor
    local visible = 0
    local last = nil
    for i = 1, #CATEGORY_BAR_ORDER do
        local spec = CATEGORY_BAR_ORDER[i]
        local bar = self[spec.key]
        local holder = bar and bar.holder
        if holder then
            holder:ClearAllPoints()
            if CategoryIsOn(spec.cat) then
                if visible == 0 then
                    holder:SetPoint("TOPLEFT", topAnchor, "BOTTOMLEFT", 0, barGap)
                else
                    holder:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -UI_LAYOUT.BAR_GAP)
                end
                -- Anchor to the tracker frame itself. A nil relativeTo becomes the
                -- parent and can form an anchor loop with the bar.
                local edge = self.tracker
                if edge then
                    holder:SetPoint("RIGHT", edge, "RIGHT", -UI_LAYOUT.MARGIN, 0)
                end
                holder:Show()
                prev = holder
                last = holder
                visible = visible + 1
            else
                holder:Hide()
            end
        end
    end
    if self.noCategoriesNote then
        self.noCategoriesNote:ClearAllPoints()
        if visible == 0 then
            self.noCategoriesNote:SetPoint("TOPLEFT", topAnchor, "BOTTOMLEFT", 2, noteGap)
            if self.tracker then
                self.noCategoriesNote:SetPoint("RIGHT", self.tracker, "RIGHT", -14, 0)
            end
            self.noCategoriesNote:Show()
            last = self.noCategoriesNote
        else
            self.noCategoriesNote:Hide()
        end
    end
    self.visibleCategoryBars = visible
    self.progressStackAnchor = last
    if self.LayoutZoneRep then
        local repLast = self:LayoutZoneRep(last or topAnchor)
        if repLast then
            last = repLast
            self.progressStackAnchor = last
        end
    end
    return last, visible
end

function UI.ZoneRepStackHeight()
    if not ZoneClearerDB or ZoneClearerDB.showZoneRep ~= true then return 0 end
    local n = UI.zoneRepVisible or 0
    if n <= 0 then return 0 end
    return 14 + n * (UI_LAYOUT.BAR_HEIGHT + UI_LAYOUT.BAR_GAP)
end

function UI:EnsureZoneRepBars()
    if self.zoneRepBars then return end
    if not self.tracker then return end
    self.zoneRepHeader = self.tracker:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    self.zoneRepHeader:SetJustifyH("LEFT")
    self.zoneRepHeader:SetText("|cFFFFD100Zone reputation|r")
    self.zoneRepHeader:Hide()
    self.zoneRepBars = {}
    local width = UI_LAYOUT.WIDTH - 2 * UI_LAYOUT.MARGIN
    for i = 1, 8 do
        local bar = CreateClassicStatusBar(self.tracker, width, 16, 0.55, 0.55, 0.55)
        bar.holder:Hide()
        self.zoneRepBars[i] = bar
    end
end

function UI:LayoutZoneRep(prev)
    self:EnsureZoneRepBars()
    local header = self.zoneRepHeader
    local bars = self.zoneRepBars
    if not header or not bars then return nil end
    local on = ZoneClearerDB and ZoneClearerDB.showZoneRep == true
    local rows = self.zoneRepRows or {}
    if not on or #rows == 0 then
        header:Hide()
        for i = 1, #bars do
            if bars[i] and bars[i].holder then bars[i].holder:Hide() end
        end
        UI.zoneRepVisible = 0
        return nil
    end
    header:ClearAllPoints()
    header:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -4)
    if self.tracker then
        header:SetPoint("RIGHT", self.tracker, "RIGHT", -UI_LAYOUT.MARGIN, 0)
    end
    header:Show()
    local last = header
    local shown = 0
    for i = 1, #bars do
        local bar = bars[i]
        local row = rows[i]
        if bar and bar.holder then
            bar.holder:ClearAllPoints()
            if row then
                bar.holder:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -UI_LAYOUT.BAR_GAP)
                if self.tracker then
                    bar.holder:SetPoint("RIGHT", self.tracker, "RIGHT", -UI_LAYOUT.MARGIN, 0)
                end
                bar.holder:Show()
                last = bar.holder
                shown = shown + 1
            else
                bar.holder:Hide()
            end
        end
    end
    UI.zoneRepVisible = shown
    return last
end

function UI:UpdateZoneRep()
    self:EnsureZoneRepBars()
    local rows = {}
    if ZoneClearerDB and ZoneClearerDB.showZoneRep == true and ZC.ZoneRep and ZC.ZoneRep.BuildRows then
        local mapID = (ZC.lastScan and ZC.lastScan.mapID) or (ZoneClearerDB and ZoneClearerDB.targetMapID)
        rows = ZC.ZoneRep:BuildRows(mapID) or {}
    end
    self.zoneRepRows = rows
    local bars = self.zoneRepBars or {}
    for i = 1, #bars do
        local bar = bars[i]
        local row = rows[i]
        if bar and row then
            local span = (row.barMax or 1) - (row.barMin or 0)
            if span < 1 then span = 1 end
            local cur = (row.barValue or 0) - (row.barMin or 0)
            if cur < 0 then cur = 0 end
            if cur > span then cur = span end
            if bar.SetMinMaxValues then bar:SetMinMaxValues(0, span) end
            if bar.SetValue then bar:SetValue(cur) end
            if bar.SetStatusBarColor then bar:SetStatusBarColor(row.r or 0.6, row.g or 0.6, row.b or 0.6, 0.92) end
            local label = row.name or "Faction"
            local standing = row.standing or "Not yet met"
            local counts
            if row.met then
                counts = string.format("%d/%d", math.floor((row.barValue or 0) - (row.barMin or 0) + 0.5), math.floor(span + 0.5))
            else
                counts = "Not yet met"
            end
            local extra = ""
            if (row.available or 0) > 0 then
                extra = string.format("  +%d", row.available)
            end
            local hex = string.format("%02x%02x%02x",
                math.floor((row.r or 0.7) * 255 + 0.5),
                math.floor((row.g or 0.7) * 255 + 0.5),
                math.floor((row.b or 0.7) * 255 + 0.5))
            if bar.text and bar.text.SetText then
                bar.text:SetText(string.format("%s  |cff%s%s|r  %s%s", label, hex, standing, counts, extra))
            end
        end
    end
    if self.LayoutCategoryBars then self:LayoutCategoryBars() end
    if self.AnchorDivider then self:AnchorDivider() end
end

-- Size the collapsed tracker from the title row and the visible bar stack so the
-- frame border stays outside every tracked bar, including the all-off note.
function UI:SizeCollapsedTracker()
    if not self.tracker then return end
    local stack = self:ProgressAnchor()
    local top = self.tracker.GetTop and self.tracker:GetTop()
    local bottom = stack and stack.GetBottom and stack:GetBottom()
    local height
    if type(top) == "number" and type(bottom) == "number" and top > bottom then
        height = (top - bottom) + UI_LAYOUT.COLLAPSED_PAD
        local titleBottom = self.titleText and self.titleText.GetBottom and self.titleText:GetBottom()
        if type(titleBottom) == "number" and top > titleBottom then
            local titleNeed = (top - titleBottom) + UI_LAYOUT.COLLAPSED_PAD
            if height < titleNeed then height = titleNeed end
        end
    else
        height = UI.CollapsedTrackerHeight(self.visibleCategoryBars)
    end
    self.tracker:SetHeight(height)
    return height
end

function UI:BindCategoryBar(bar, cat, label)
    if not bar or not bar.holder then return end
    local holder = bar.holder
    holder.category = cat
    holder.categoryLabel = label
    if holder.EnableMouse then holder:EnableMouse(true) end
    if holder.RegisterForClicks then holder:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    holder:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            if ZC.SoloCategory then ZC:SoloCategory(cat) end
        elseif ZC.SetCategoryOn then
            ZC:SetCategoryOn(cat, false, { keepSolo = true })
        elseif ZC.ToggleCategory then
            ZC:ToggleCategory(cat)
        end
    end)
    holder:SetScript("OnEnter", function(selfBtn)
        UI:ShowCategoryBarTooltip(selfBtn, cat, label)
    end)
    holder:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

function UI:RefreshBankTooltip(stop)
    if not GameTooltip or not GameTooltip.IsShown or not GameTooltip:IsShown() then return end
    local owner = GameTooltip.GetOwner and GameTooltip:GetOwner()
    if owner and owner.stop and owner.stop.kind == "BANK" then
        local onEnter = owner.GetScript and owner:GetScript("OnEnter")
        if onEnter then onEnter(owner) end
        return
    end
    if ZC.Arrow and ZC.Arrow.currentStop and ZC.Arrow.currentStop.kind == "BANK" then
        ZC.Arrow:RefreshTooltip()
    end
end

function UI:CreateTracker()
    if self.tracker then return self.tracker end
    if ZoneClearerTrackerFrame then
        self.tracker = ZoneClearerTrackerFrame
        return self.tracker
    end

    local f = CreateFrame("Frame", "ZoneClearerTrackerFrame", UIParent, "BackdropTemplate")
    self.tracker = f
    f:SetSize(UI_LAYOUT.WIDTH, 420)
    f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -36, -150)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetClampedToScreen(true)
    f:SetFrameStrata("MEDIUM")

    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    f:SetBackdropColor(0.08, 0.06, 0.04, 0.92)

    f:SetScript("OnDragStart", function(selfFrame) selfFrame:StartMoving() end)
    f:SetScript("OnDragStop", function(selfFrame)
        selfFrame:StopMovingOrSizing()
        local point, _, relPoint, x, y = selfFrame:GetPoint()
        if ZoneClearerDB then
            ZoneClearerDB.trackerPos = { point = point, relPoint = relPoint, x = x, y = y }
        end
        if UI.filtersFrame and UI.filtersFrame:IsShown() and not (ZoneClearerDB and ZoneClearerDB.filtersPos) then
            UI:AnchorFilters()
        end
    end)

    -- Close button (native Blizzard UI)
    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetSize(26, 26)
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
    closeBtn:SetScript("OnClick", function()
        f:Hide()
        UI:HidePartyPanel()
        if UI.filtersFrame then UI.filtersFrame:Hide() end
        if ZoneClearerDB then ZoneClearerDB.showTracker = false end
    end)

    -- v1.5.0 collapse-to-bar toggle, left of the close button
    local collapseBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    collapseBtn:SetSize(20, 20)
    collapseBtn:SetPoint("RIGHT", closeBtn, "LEFT", 2, 0)
    collapseBtn:SetText("-")
    collapseBtn:SetScript("OnClick", function()
        if not ZoneClearerDB then return end
        ZoneClearerDB.collapsed = not (ZoneClearerDB.collapsed == true)
        UI:ApplyCollapsed()
        if not ZoneClearerDB.collapsed then ZC:Refresh() end
    end)
    collapseBtn:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_TOP")
        GameTooltip:AddLine("Collapse / expand tracker", 1, 0.82, 0)
        GameTooltip:Show()
    end)
    collapseBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.collapseBtn = collapseBtn

    -- Header title + Quest Log slot indicator
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -13)
    title:SetText("|cFFFFD100ZoneClearer|r")
    self.titleText = title

    local slotText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    slotText:SetText("Log: 0/40")
    self.slotText = slotText
    self:AnchorSlotText()

    -- Active Zone label + Zone Picker / Checklist buttons
    local zoneText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    zoneText:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    zoneText:SetPoint("RIGHT", f, "RIGHT", -14, 0)
    zoneText:SetJustifyH("LEFT")
    zoneText:SetText("Zone: The Barrens")
    self.zoneText = zoneText

    local contentW = UI_LAYOUT.WIDTH - 2 * UI_LAYOUT.MARGIN
    local gap = 4
    -- Widths follow each label so Set Zone and Checklist keep inner padding.
    local widths = { 72, 46, 84, 52, 54 }
    local used = widths[1] + widths[2] + widths[3] + widths[4] + widths[5] + 4 * gap
    if used < contentW then
        widths[5] = widths[5] + (contentW - used)
    end

    local zoneBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    self.zoneBtn = zoneBtn
    zoneBtn:SetSize(widths[1], 20)
    zoneBtn:SetPoint("TOPLEFT", zoneText, "BOTTOMLEFT", 0, -6)
    zoneBtn:SetText("Set Zone")
    zoneBtn:SetScript("OnClick", function() UI:ToggleZonePicker() end)

    local hereBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    self.hereBtn = hereBtn
    hereBtn:SetSize(widths[2], 20)
    hereBtn:SetPoint("LEFT", zoneBtn, "RIGHT", gap, 0)
    hereBtn:SetText("Here")
    hereBtn:SetScript("OnClick", function() ZC:LockToCurrentZone() end)

    local listBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    self.listBtn = listBtn
    listBtn:SetSize(widths[3], 20)
    listBtn:SetPoint("LEFT", hereBtn, "RIGHT", gap, 0)
    listBtn:SetText("Checklist")
    listBtn:SetScript("OnClick", function() UI:ToggleChecklist() end)

    local arrowBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    self.arrowBtn = arrowBtn
    arrowBtn:SetSize(widths[4], 20)
    arrowBtn:SetPoint("LEFT", listBtn, "RIGHT", gap, 0)
    arrowBtn:SetText("Arrow")
    arrowBtn:SetScript("OnClick", function() ZC:ToggleArrow() end)

    local filtersBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    self.filtersBtn = filtersBtn
    filtersBtn:SetSize(widths[5], 20)
    filtersBtn:SetPoint("LEFT", arrowBtn, "RIGHT", gap, 0)
    filtersBtn:SetText("Filters")
    filtersBtn:SetScript("OnClick", function() UI:ToggleFilters() end)
    filtersBtn:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_TOP")
        GameTooltip:AddLine("Filters & Settings", 1, 0.82, 0)
        GameTooltip:AddLine("Open quest, collectible, navigation, and party filters. Also: /zc filters", 0.9, 0.9, 0.9, true)
        GameTooltip:Show()
    end)
    filtersBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Progress bars (Quests + Books & Secrets + Recipes + Pets + Trainers)
    self.questBar = CreateClassicStatusBar(f, UI_LAYOUT.WIDTH - 2 * UI_LAYOUT.MARGIN, 16, 0.22, 0.65, 0.26)
    self.questBar.holder:SetPoint("TOPLEFT", zoneBtn, "BOTTOMLEFT", 0, -6)
    self.questBar.holder:SetPoint("RIGHT", f, "RIGHT", -UI_LAYOUT.MARGIN, 0)
    self:BindCategoryBar(self.questBar, "quests", "Quests")

    self.secretBar = CreateClassicStatusBar(f, UI_LAYOUT.WIDTH - 2 * UI_LAYOUT.MARGIN, 16, 0.26, 0.50, 0.85)
    self.secretBar.holder:SetPoint("TOPLEFT", self.questBar.holder, "BOTTOMLEFT", 0, -3)
    self.secretBar.holder:SetPoint("RIGHT", f, "RIGHT", -UI_LAYOUT.MARGIN, 0)
    self:BindCategoryBar(self.secretBar, "secrets", "Books & Secrets")

    self.recipeBar = CreateClassicStatusBar(f, UI_LAYOUT.WIDTH - 2 * UI_LAYOUT.MARGIN, 16, 0.78, 0.58, 0.18)
    self.recipeBar.holder:SetPoint("TOPLEFT", self.secretBar.holder, "BOTTOMLEFT", 0, -3)
    self.recipeBar.holder:SetPoint("RIGHT", f, "RIGHT", -UI_LAYOUT.MARGIN, 0)
    self:BindCategoryBar(self.recipeBar, "recipes", "Recipes")

    self.petBar = CreateClassicStatusBar(f, UI_LAYOUT.WIDTH - 2 * UI_LAYOUT.MARGIN, 16, 0.42, 0.72, 0.38)
    self.petBar.holder:SetPoint("TOPLEFT", self.recipeBar.holder, "BOTTOMLEFT", 0, -3)
    self.petBar.holder:SetPoint("RIGHT", f, "RIGHT", -UI_LAYOUT.MARGIN, 0)
    self:BindCategoryBar(self.petBar, "pets", "Pets")

    self.trainerBar = CreateClassicStatusBar(f, UI_LAYOUT.WIDTH - 2 * UI_LAYOUT.MARGIN, 16, 0.62, 0.52, 0.86)
    self.trainerBar.holder:SetPoint("TOPLEFT", self.petBar.holder, "BOTTOMLEFT", 0, -3)
    self.trainerBar.holder:SetPoint("RIGHT", f, "RIGHT", -UI_LAYOUT.MARGIN, 0)
    self:BindCategoryBar(self.trainerBar, "trainers", "Trainers")

    local noCategoriesNote = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    noCategoriesNote:SetPoint("TOPLEFT", zoneBtn, "BOTTOMLEFT", 2, -8)
    noCategoriesNote:SetPoint("RIGHT", f, "RIGHT", -14, 0)
    noCategoriesNote:SetJustifyH("LEFT")
    noCategoriesNote:SetWordWrap(false)
    noCategoriesNote:SetHeight(16)
    noCategoriesNote:SetText("|cFF888888No categories enabled — open Filters|r")
    noCategoriesNote:Hide()
    self.noCategoriesNote = noCategoriesNote
    pcall(self.LayoutCategoryBars, self)

    -- v1.2.0 party sync status line (shown only while Sync Group is on)
    local partyStatus = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    partyStatus:SetPoint("TOPLEFT", self:ProgressAnchor() or self.trainerBar.holder, "BOTTOMLEFT", 2, -4)
    partyStatus:SetPoint("RIGHT", f, "RIGHT", -14, 0)
    partyStatus:SetJustifyH("LEFT")
    partyStatus:SetWordWrap(false)
    partyStatus:SetHeight(14)
    partyStatus:Hide()
    self.partyStatus = partyStatus
    self.partyStatusShown = false

    -- v1.3.0 Share button on the right edge of the Party Sync status row
    local shareBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    shareBtn:SetSize(72, 18)
    shareBtn:SetText("Share (0)")
    UI:FitButtonToLabel(shareBtn, 8, 78)
    shareBtn:SetPoint("RIGHT", f, "RIGHT", -12, 0)
    shareBtn:SetPoint("TOP", self.recipeBar.holder, "BOTTOM", 0, -2)
    shareBtn:SetScript("OnClick", function()
        if ZC.Sync and ZC.Sync.ShareMissingQuests then
            ZC.Sync.ShareMissingQuests()
            if ZC.Refresh then ZC:Refresh() end
        end
    end)
    shareBtn:SetScript("OnEnter", function(selfBtn)
        GameTooltip:SetOwner(selfBtn, "ANCHOR_TOP")
        GameTooltip:AddLine("Share quests with party", 1, 0.82, 0)
        local list = (ZC.Sync and ZC.Sync.GetShareableQuests and ZC.Sync.GetShareableQuests()) or {}
        if #list == 0 then
            GameTooltip:AddLine("No pushable quests that a synced party member is missing.", 0.9, 0.9, 0.9, true)
        else
            for _, q in ipairs(list) do GameTooltip:AddLine(q.title, 1, 1, 1) end
            GameTooltip:AddLine("Shares these about 1.2s apart. Also: /zc share", 0.7, 0.7, 0.7, true)
        end
        GameTooltip:Show()
    end)
    shareBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    shareBtn:Hide()
    self.shareBtn = shareBtn

    local div1 = f:CreateTexture(nil, "ARTWORK")
    div1:SetColorTexture(0.75, 0.60, 0.22, 0.45)
    div1:SetHeight(1)
    self.div1 = div1
    self:AnchorDivider()

    local routeHeader = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    routeHeader:SetPoint("TOPLEFT", div1, "BOTTOMLEFT", 0, -5)
    routeHeader:SetPoint("RIGHT", f, "RIGHT", -UI_LAYOUT.MARGIN, 0)
    routeHeader:SetJustifyH("LEFT")
    routeHeader:SetWordWrap(false)
    if routeHeader.SetMaxLines then routeHeader:SetMaxLines(1) end
    routeHeader:SetText("Next Stops (L-Click: Focus | R-Click: Skip/Done)")
    self.routeHeader = routeHeader

    -- Stop rows
    self.stopRows = {}
    for i = 1, MAX_VISIBLE_STOPS do
        local row = CreateFrame("Button", nil, f)
        row:SetHeight(22)
        if i == 1 then
            row:SetPoint("TOPLEFT", routeHeader, "BOTTOMLEFT", 0, -4)
        else
            row:SetPoint("TOPLEFT", self.stopRows[i - 1], "BOTTOMLEFT", 0, -2)
        end
        row:SetPoint("RIGHT", f, "RIGHT", -UI_LAYOUT.MARGIN, 0)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

        local dist = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        dist:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        dist:SetJustifyH("RIGHT")
        dist:SetWidth(48)
        dist:SetWordWrap(false)
        if dist.SetMaxLines then dist:SetMaxLines(1) end
        row.dist = dist

        local door = CreateFrame("Button", nil, row)
        door:SetSize(14, 14)
        door:SetPoint("RIGHT", dist, "LEFT", -2, 0)
        local doorTex = door:CreateTexture(nil, "ARTWORK")
        doorTex:SetAllPoints()
        doorTex:SetTexture("Interface\\Icons\\INV_Misc_Key_03")
        door.icon = doorTex
        door:SetScript("OnEnter", function(btn)
            if not GameTooltip then return end
            GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
            GameTooltip:AddLine("You're indoors. The arrow leads to the exit first.", 1, 0.82, 0, true)
            GameTooltip:Show()
        end)
        door:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        door:Hide()
        row.door = door

        local skipBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        skipBtn:SetSize(36, 16)
        skipBtn:SetPoint("RIGHT", dist, "LEFT", -4, 0)
        skipBtn:SetText("Skip")
        UI:FitButtonToLabel(skipBtn, 8, 40)
        skipBtn:SetScript("OnClick", function()
            if row.stop then ZC:SkipStop(row.stop) end
        end)
        row.skipBtn = skipBtn

        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(row)
        hl:SetColorTexture(0.85, 0.68, 0.22, 0.18)

        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(row)
        bg:SetColorTexture(0.18, 0.14, 0.08, (i == 1) and 0.45 or 0.15)
        row.bg = bg

        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(16, 16)
        icon:SetPoint("LEFT", row, "LEFT", 3, 0)
        row.icon = icon

        local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("LEFT", icon, "RIGHT", 5, 0)
        text:SetPoint("RIGHT", skipBtn, "LEFT", -4, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        if text.SetMaxLines then text:SetMaxLines(1) end
        row.text = text

        row:SetScript("OnClick", function(selfRow, button)
            local stop = selfRow.stop
            if not stop then return end
            if button == "RightButton" then
                -- v1.6.2: right-click skips any stop, including books/secrets. Marking found stays in the Checklist.
                ZC:SkipStop(stop)
            else
                ZC:PinStop(stop)
            end
        end)

        row:SetScript("OnEnter", function(selfRow)
            local stop = selfRow.stop
            if not stop then return end
            GameTooltip:SetOwner(selfRow, "ANCHOR_LEFT")
            GameTooltip:AddLine(stop.name or "Stop", 1, 0.82, 0)
            if stop.questLevel and stop.questLevel > 0 then
                GameTooltip:AddLine("Quest Level: " .. tostring(stop.questLevel), 0.8, 0.8, 0.8)
            end
            if stop.sublabel then
                GameTooltip:AddLine(stop.sublabel, 0.95, 0.92, 0.82, true)
            end
            if ZC.SpawnInfo and ZC.SpawnInfo.LinesForStop then
                local spawnLines = ZC.SpawnInfo:LinesForStop(stop)
                if spawnLines then ZC.SpawnInfo:AddToTooltip(spawnLines) end
            end
            if stop.kind == "BANK" and ZC.RecipesData and ZC.RecipesData.AddBankTooltip then
                ZC.RecipesData:AddBankTooltip(stop)
            end
            if stop.bankNote then
                GameTooltip:AddLine(stop.bankNote, 0.45, 0.9, 0.85, true)
            end
            if stop.kind == "RECIPE" and stop.recipeEntry then
                local e = stop.recipeEntry
                GameTooltip:AddLine((e.profession or "Profession") .. (e.skillReq and ("  |  skill " .. e.skillReq) or ""), 0.95, 0.82, 0.45)
                GameTooltip:AddLine((ZC.RecipesData and ZC.RecipesData:SourceLabel(e) or "Recipe") .. ": " .. (e.sourceName or ""), 0.9, 0.9, 0.9, true)
                if e.limited then
                    GameTooltip:AddLine("Limited supply vendor recipe.", 1.0, 0.72, 0.28)
                end
            end
            if stop.notes then
                GameTooltip:AddLine(stop.notes, 0.78, 0.88, 1.0, true)
            end
            GameTooltip:AddLine(string.format("Coords: (%.1f, %.1f)", stop.x or 0, stop.y or 0), 0.7, 0.7, 0.7)
            if stop.leaderSynth or stop.kind == "CORPSE" then
                GameTooltip:AddLine("Left-click: Focus arrow (click again to unpin)", 0.7, 0.7, 0.7)
            elseif stop.secretEntry then
                GameTooltip:AddLine("Left-click: Focus arrow (click again to unpin) | Right-click: Skip", 0.55, 0.9, 0.55)
            elseif stop.kind == "RECIPE" then
                GameTooltip:AddLine("Left-click: Focus arrow (click again to unpin) | Right-click: Skip", 0.95, 0.82, 0.45)
            elseif stop.kind == "PET" and stop.petEntry then
                local e = stop.petEntry
                GameTooltip:AddLine((ZC.PetsData and ZC.PetsData:SourceLabel(e) or "Pet") .. ": " .. (e.sourceName or ""), 0.9, 0.9, 0.9, true)
                GameTooltip:AddLine("Left-click: Focus arrow (click again to unpin) | Right-click: Skip", 0.55, 0.9, 0.55)
            elseif stop.kind == "TRAINER" and stop.trainerEntry then
                local e = stop.trainerEntry
                GameTooltip:AddLine((e.tier or "Trainer") .. "  |  " .. (e.profession or ""), 0.85, 0.78, 1.0)
                GameTooltip:AddLine("Left-click: Focus arrow (click again to unpin) | Right-click: Skip", 0.85, 0.78, 1.0)
            else
                GameTooltip:AddLine("Left-click: Focus arrow (click again to unpin) | Right-click: Skip", 0.7, 0.7, 0.7)
            end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)

        self.stopRows[i] = row
    end

    -- v1.1.0 intra-zone flight suggestion line (positioned by LayoutTracker)
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hint:SetPoint("TOPLEFT", f, "TOPLEFT", UI_LAYOUT.MARGIN, -300)
    hint:SetPoint("RIGHT", f, "RIGHT", -UI_LAYOUT.MARGIN, 0)
    hint:SetJustifyH("LEFT")
    hint:SetWordWrap(false)
    hint:Hide()
    self.flightHintText = hint

    -- Outbound / Leaving Zone compact section (positioned by LayoutTracker)
    local div2 = f:CreateTexture(nil, "ARTWORK")
    div2:SetColorTexture(0.75, 0.60, 0.22, 0.35)
    div2:SetHeight(1)
    div2:SetPoint("TOPLEFT", f, "TOPLEFT", UI_LAYOUT.MARGIN, -320)
    div2:SetPoint("RIGHT", f, "RIGHT", -UI_LAYOUT.MARGIN, 0)
    self.outboundDiv = div2

    local obHeader = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    obHeader:SetPoint("TOPLEFT", div2, "BOTTOMLEFT", 0, -4)
    obHeader:SetText("Outbound / Leaving Zone")
    self.outboundHeader = obHeader

    self.outboundRows = {}
    for i = 1, MAX_OUTBOUND_ROWS do
        local row = CreateFrame("Button", nil, f)
        row:SetHeight(18)
        if i == 1 then
            row:SetPoint("TOPLEFT", obHeader, "BOTTOMLEFT", 0, -3)
        else
            row:SetPoint("TOPLEFT", self.outboundRows[i - 1], "BOTTOMLEFT", 0, -1)
        end
        row:SetPoint("RIGHT", f, "RIGHT", -UI_LAYOUT.MARGIN, 0)

        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(row)
        hl:SetColorTexture(0.85, 0.68, 0.22, 0.16)

        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(row)
        bg:SetColorTexture(0, 0, 0, 0)
        row.bg = bg

        local text = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        text:SetPoint("LEFT", row, "LEFT", 2, 0)
        text:SetPoint("RIGHT", row, "RIGHT", -2, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        if text.SetMaxLines then text:SetMaxLines(1) end
        row.text = text

        row:SetScript("OnClick", function(selfRow)
            if selfRow.stop then ZC:PinStop(selfRow.stop) end
        end)
        row:SetScript("OnEnter", function(selfRow)
            local stop = selfRow.stop
            if not stop then return end
            GameTooltip:SetOwner(selfRow, "ANCHOR_LEFT")
            GameTooltip:AddLine(stop.name or "Outbound Quest", 1, 0.82, 0)
            if stop.sublabel and stop.sublabel ~= "" then
                GameTooltip:AddLine(stop.sublabel, 0.9, 0.9, 0.9, true)
            end
            if ZC.SpawnInfo and ZC.SpawnInfo.LinesForStop then
                local spawnLines = ZC.SpawnInfo:LinesForStop(stop)
                if spawnLines then ZC.SpawnInfo:AddToTooltip(spawnLines) end
            end
            if stop.notes and stop.notes ~= "" then
                GameTooltip:AddLine(stop.notes, 0.78, 0.88, 1.0, true)
            end
            if type(stop.x) == "number" and type(stop.y) == "number" then
                GameTooltip:AddLine(string.format("Coords: (%.1f, %.1f)%s", stop.x, stop.y,
                    stop.destZoneName and (" in " .. stop.destZoneName) or ""), 0.7, 0.7, 0.7)
            end
            GameTooltip:AddLine("Click to pin arrow manually (click again to unpin).", 0.65, 0.85, 1.0)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        self.outboundRows[i] = row
    end

    -- Dedicated footer bar: divider + Refresh / Restore Skipped, always BELOW content
    local footDiv = f:CreateTexture(nil, "ARTWORK")
    footDiv:SetColorTexture(0.75, 0.60, 0.22, 0.45)
    footDiv:SetHeight(1)
    footDiv:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", UI_LAYOUT.MARGIN, 40)
    footDiv:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -UI_LAYOUT.MARGIN, 40)
    self.footerDiv = footDiv

    -- v1.5.0 Zone Cleared banner with next-zone suggestions (shown in the stops area)
    local cleared = CreateFrame("Frame", nil, f)
    cleared:SetHeight(24 + 4 * 20)
    cleared:SetPoint("TOPLEFT", self.routeHeader, "BOTTOMLEFT", 0, -4)
    cleared:SetPoint("RIGHT", f, "RIGHT", -UI_LAYOUT.MARGIN, 0)
    local ct = cleared:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    ct:SetPoint("TOPLEFT", cleared, "TOPLEFT", 2, -2)
    ct:SetText("|cFF40EE55Zone Cleared!|r |cFFCCCCCCNext zones for your level:|r")
    cleared.buttons = {}
    for i = 1, 4 do
        local zb = CreateFrame("Button", nil, cleared, "UIPanelButtonTemplate")
        zb:SetHeight(18)
        zb:SetPoint("TOPLEFT", cleared, "TOPLEFT", 2, -22 - (i - 1) * 20)
        zb:SetPoint("RIGHT", cleared, "RIGHT", -2, 0)
        zb:SetScript("OnClick", function(b) if b.mapID then ZC:SetTargetZone(b.mapID) end end)
        zb:Hide()
        cleared.buttons[i] = zb
    end
    cleared:Hide()
    self.clearedPanel = cleared

    local refreshBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    self.refreshBtn = refreshBtn
    refreshBtn:SetSize(90, 20)
    refreshBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", UI_LAYOUT.MARGIN, 12)
    refreshBtn:SetText("Refresh")
    UI:FitButtonToLabel(refreshBtn, 8, 72)
    refreshBtn:SetScript("OnClick", function() ZC.lockedTopID = nil; ZC:Refresh() end)

    local restoreBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    restoreBtn:SetSize(140, 20)
    restoreBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -UI_LAYOUT.MARGIN, 12)
    restoreBtn:SetText("Restore Skipped (0)")
    UI:FitButtonToLabel(restoreBtn, 8, 140)
    restoreBtn:SetScript("OnClick", function() ZC:RestoreSkipped() end)
    self.restoreBtn = restoreBtn

    if f.SetScript then
        f:SetScript("OnSizeChanged", function()
            UI:FitTrackerWidth()
        end)
    end
    pcall(self.FitTrackerWidth, self)
    pcall(self.CreatePartyPanel, self)
    pcall(self.CreateFiltersPanel, self)
    if UI.IsTrackerCollapsed() then
        self:ApplyCollapsed()
    end
    return f
end

local MAX_PARTY_MEMBER_ROWS = 5

-- v1.7.9: party objective panel sits directly under the tracker and moves with it.
function UI:CreatePartyPanel()
    if self.partyPanel then return self.partyPanel end
    if not self.tracker then return nil end

    local f = CreateFrame("Frame", "ZoneClearerPartyPanel", self.tracker, "BackdropTemplate")
    f:SetWidth(UI_LAYOUT.WIDTH)
    f:SetPoint("TOPLEFT", self.tracker, "BOTTOMLEFT", 0, -4)
    f:SetPoint("TOPRIGHT", self.tracker, "BOTTOMRIGHT", 0, -4)
    f:SetFrameStrata("MEDIUM")
    f:EnableMouse(false)
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    f:SetBackdropColor(0.08, 0.06, 0.04, 0.92)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -12)
    title:SetText("|cFFFFD100Party Progress|r")
    f.title = title

    local qt = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    qt:SetJustifyH("LEFT")
    qt:SetWordWrap(false)
    qt:Hide()
    self.partyQuestTitle = qt
    self.partyQuestTitles = { qt }
    self.partyMemberRows = {}
    for i = 1, MAX_PARTY_MEMBER_ROWS do
        local row = CreateFrame("Frame", nil, f)
        row:SetHeight(16)
        row:SetPoint("RIGHT", f, "RIGHT", -UI_LAYOUT.MARGIN, 0)
        local name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        name:SetPoint("LEFT", row, "LEFT", 8, 0)
        name:SetWidth(110)
        name:SetJustifyH("LEFT")
        name:SetWordWrap(false)
        row.name = name
        local status = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        status:SetPoint("LEFT", name, "RIGHT", 4, 0)
        status:SetPoint("RIGHT", row, "RIGHT", -2, 0)
        status:SetJustifyH("RIGHT")
        status:SetWordWrap(false)
        row.status = status
        row:Hide()
        self.partyMemberRows[i] = row
    end

    f:Hide()
    self.partyPanel = f
    return f
end

function UI:HidePartyPanel()
    if self.partyPanel then self.partyPanel:Hide() end
end

function UI:UpdatePartyPanel()
    local panel = self.partyPanel or self:CreatePartyPanel()
    if not panel then return false end
    local Sync = ZC.Sync
    local collapsed = ZoneClearerDB and ZoneClearerDB.collapsed == true
    local trackerShown = self.tracker and self.tracker.IsShown and self.tracker:IsShown()
    local show = Sync and Sync.PartyPanelShouldShow and Sync.PartyPanelShouldShow({
        syncOn = ZoneClearerDB and ZoneClearerDB.syncGroup == true,
        inPartyNotRaid = Sync.InPartyNotRaid and Sync.InPartyNotRaid() or false,
        collapsed = collapsed,
        trackerShown = trackerShown ~= false,
        peerCount = Sync.PeerCount and Sync.PeerCount() or 0,
    })
    if not show then
        panel:Hide()
        return false
    end

    local arrowStop = ZC.lastArrowTarget or (ZC.lastRoute and ZC.lastRoute[1]) or nil
    local data = Sync.BuildPartyProgress and Sync.BuildPartyProgress(arrowStop) or { quests = {} }
    local quest = data.quests and data.quests[1]
    if not quest then
        panel:Hide()
        return false
    end

    local y = -30
    local qt = self.partyQuestTitle
    qt:ClearAllPoints()
    qt:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, y)
    qt:SetPoint("RIGHT", panel, "RIGHT", -14, 0)
    qt:SetText("|cFFFFE8A3" .. (quest.title or "Quest") .. "|r")
    qt:Show()
    y = y - 16
    local memberIdx = 0
    for _, member in ipairs(quest.members or {}) do
        memberIdx = memberIdx + 1
        local row = self.partyMemberRows[memberIdx]
        if row then
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", panel, "TOPLEFT", UI_LAYOUT.MARGIN, y)
            row:SetPoint("RIGHT", panel, "RIGHT", -UI_LAYOUT.MARGIN, 0)
            local label = member.display or member.name or "?"
            if member.self then
                row.name:SetText("|cFFFFD100" .. label .. "|r")
            else
                row.name:SetText("|cFF7FB4FF" .. label .. "|r")
            end
            local status = member.status or "—"
            if status == "Complete" then
                row.status:SetText("|cFF40EE55Complete|r")
            elseif status == "in progress" then
                row.status:SetText("|cFFAAAAAAin progress|r")
            elseif status == "Needs quest" then
                row.status:SetText("|cFFFFE8A3Needs quest|r")
            elseif status == "Not eligible" then
                row.status:SetText("|cFFAAAAAANot eligible|r")
            elseif status == "—" then
                row.status:SetText("|cFF777777—|r")
            else
                row.status:SetText("|cFFFFFFFF" .. status .. "|r")
            end
            row:Show()
            y = y - 16
        end
    end
    for i = memberIdx + 1, MAX_PARTY_MEMBER_ROWS do
        self.partyMemberRows[i]:Hide()
    end
    panel:SetHeight(math.max(48, -y + 10))
    panel:Show()
    return true
end


function UI:ProgressAnchor()
    if self.progressStackAnchor and self.progressStackAnchor.IsShown and self.progressStackAnchor:IsShown() then
        return self.progressStackAnchor
    end
    if self.trainerBar and self.trainerBar.holder and self.trainerBar.holder:IsShown() then
        return self.trainerBar.holder
    end
    if self.petBar and self.petBar.holder and self.petBar.holder:IsShown() then
        return self.petBar.holder
    end
    if self.recipeBar and self.recipeBar.holder and self.recipeBar.holder:IsShown() then
        return self.recipeBar.holder
    end
    if self.secretBar and self.secretBar.holder and self.secretBar.holder:IsShown() then
        return self.secretBar.holder
    end
    if self.questBar and self.questBar.holder and self.questBar.holder:IsShown() then
        return self.questBar.holder
    end
    if self.noCategoriesNote and self.noCategoriesNote:IsShown() then
        return self.noCategoriesNote
    end
    return self.zoneBtn or (self.questBar and self.questBar.holder)
end

-- Divider sits under the last visible progress bar, or under the party status line when Sync Group is on.
function UI:AnchorDivider()
    if not self.div1 then return end
    self.div1:ClearAllPoints()
    if self.partyStatusShown and self.partyStatus then
        self.div1:SetPoint("TOPLEFT", self.partyStatus, "BOTTOMLEFT", 0, -3)
    else
        local anchor = self:ProgressAnchor() or self.questBar.holder
        self.div1:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -6)
    end
    if self.tracker then
        self.div1:SetPoint("RIGHT", self.tracker, "RIGHT", -14, 0)
    end
end

function UI:UpdateShareButton(statusText)
    local b = self.shareBtn
    if not b then return end
    local show = false
    if statusText and statusText ~= "" and ZC.Sync and ZC.Sync.SyncedPeers then
        local ok, peers = pcall(ZC.Sync.SyncedPeers)
        show = ok and type(peers) == "table" and #peers > 0
    end
    local rightInset = -14
    if not show then
        b:Hide()
    else
        rightInset = -88
    end
    -- Anchor the status text to the tracker only, never to the Share button
    -- (the button is positioned from the checkbox, so anchoring both ways is circular).
    self.partyStatus:ClearAllPoints()
    local anchor = self:ProgressAnchor() or self.questBar.holder
    self.partyStatus:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 2, -4)
    if self.tracker then
        self.partyStatus:SetPoint("RIGHT", self.tracker, "RIGHT", rightInset, 0)
    end
    if self.shareBtn and self.tracker then
        self.shareBtn:ClearAllPoints()
        self.shareBtn:SetPoint("RIGHT", self.tracker, "RIGHT", -12, 0)
        self.shareBtn:SetPoint("TOP", anchor, "BOTTOM", 0, -2)
    end
    if not show then return end
    local n = 0
    local ok, list = pcall(ZC.Sync.GetShareableQuests)
    if ok and type(list) == "table" then n = #list end
    b:SetText("Share (" .. n .. ")")
    self:FitButtonToLabel(b, 8, 78)
    if n > 0 then b:Enable() else b:Disable() end
    b:Show()
end

function UI:SetPartyStatus(text)
    if not self.partyStatus then return end
    self:UpdateShareButton(text)
    if text and text ~= "" then
        self.partyStatus:SetText(text)
        self.partyStatus:Show()
        self.partyStatusShown = true
    else
        self.partyStatus:Hide()
        self.partyStatusShown = false
    end
    self:AnchorDivider()
end

-- v1.1.0: stack content top-down and size the frame so the footer never overlaps.
-- Returns the computed height (also handy for unit tests).
function UI.ComputeTrackerHeight(visibleStops, hintShown, outboundShown)
    local L = UI_LAYOUT
    local y = UI.TopToStops() + math.max(visibleStops, 1) * L.STOP_ROW
    y = y + 20
    if UI.partyStatusShown then y = y + 18 end
    if hintShown then y = y + L.HINT_ROW end
    if outboundShown and outboundShown > 0 then
        y = y + L.OUTBOUND_HEAD + outboundShown * L.OUTBOUND_ROW
    end
    return y + L.FOOTER
end

function UI:FitTrackerWidth()
    local f = self.tracker
    if not f then return end
    local width = (f.GetWidth and f:GetWidth()) or UI_LAYOUT.WIDTH
    if width < 340 and f.SetWidth then
        f:SetWidth(340)
        width = 340
    end
    local contentW = width - 2 * UI_LAYOUT.MARGIN
    local gap = 4
    self:AnchorSlotText()
    local widths = {
        self:FitButtonToLabel(self.zoneBtn, 8, 68),
        self:FitButtonToLabel(self.hereBtn, 8, 44),
        self:FitButtonToLabel(self.listBtn, 8, 78),
        self:FitButtonToLabel(self.arrowBtn, 8, 50),
        self:FitButtonToLabel(self.filtersBtn, 8, 54),
    }
    local used = widths[1] + widths[2] + widths[3] + widths[4] + widths[5] + 4 * gap
    if used < contentW then
        widths[5] = widths[5] + (contentW - used)
    elseif used > contentW then
        local scale = contentW / used
        for i = 1, 5 do widths[i] = math.max(36, math.floor(widths[i] * scale)) end
    end
    if self.zoneBtn then self.zoneBtn:SetWidth(widths[1]) end
    if self.hereBtn then self.hereBtn:SetWidth(widths[2]) end
    if self.listBtn then self.listBtn:SetWidth(widths[3]) end
    if self.arrowBtn then self.arrowBtn:SetWidth(widths[4]) end
    if self.filtersBtn then self.filtersBtn:SetWidth(widths[5]) end

    local half = math.floor((contentW - 6) / 2)
    if self.refreshBtn then
        self.refreshBtn:ClearAllPoints()
        self.refreshBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", UI_LAYOUT.MARGIN, 12)
        local refreshW = math.max(self:FitButtonToLabel(self.refreshBtn, 8, 72), 72)
        self.refreshBtn:SetSize(math.min(refreshW, half), 20)
    end
    if self.restoreBtn then
        self.restoreBtn:ClearAllPoints()
        self.restoreBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -UI_LAYOUT.MARGIN, 12)
        local restoreNeed = self:FitButtonToLabel(self.restoreBtn, 8, 120)
        local restoreMax = math.max(90, contentW - math.min(90, half) - 6)
        self.restoreBtn:SetSize(math.min(math.max(restoreNeed, 120), restoreMax), 20)
    end
    self:LayoutCategoryBars()
    Ellipsize(self.routeHeader)
    Ellipsize(self.zoneText)
    Ellipsize(self.paceText)
    for i = 1, #(self.stopRows or {}) do
        local row = self.stopRows[i]
        if row and row.text then Ellipsize(row.text) end
        if row and row.dist then Ellipsize(row.dist) end
    end
    for i = 1, #(self.outboundRows or {}) do
        if self.outboundRows[i] and self.outboundRows[i].text then Ellipsize(self.outboundRows[i].text) end
    end
    Ellipsize(self.flightHintText)
    Ellipsize(self.partyStatus)
    for i = 1, #CATEGORY_BAR_ORDER do
        local bar = self[CATEGORY_BAR_ORDER[i].key]
        if bar and bar.text then Ellipsize(bar.text) end
    end
end

function UI:FitChecklistWidth()
    local f = self.checklist
    if not f then return end
    local width = (f.GetWidth and f:GetWidth()) or 640
    if width < 520 and f.SetWidth then
        f:SetWidth(520)
        width = 520
    end
    if self.clContent and self.clContent.SetWidth then
        self.clContent:SetWidth(math.max(200, width - 56))
    end
    local actionW = self:ChecklistActionWidth()
    for i = 1, #(self.clRows or {}) do
        local row = self.clRows[i]
        if row and row.actionBtn then row.actionBtn:SetWidth(actionW) end
        if row and row.text then Ellipsize(row.text) end
    end
end

function UI:LayoutTracker(visibleStops, hintShown, outboundShown)
    if not self.tracker then return end
    self:FitTrackerWidth()
    if UI.IsTrackerCollapsed() then
        self:LayoutCategoryBars()
        self:SizeCollapsedTracker()
        return
    end
    local L = UI_LAYOUT
    -- v1.2.3: anchor the flight hint and Outbound section to the last visible stop
    -- row (relative anchors), so font-height differences can never make them overlap
    -- or clip. Height is measured from the real bottom of the last content element.
    -- v1.7.21: when the Zone Cleared panel is shown it occupies the stops area, so
    -- the flight hint and Outbound section stack below that panel instead of the
    -- route header.
    local last = nil
    for i = 1, MAX_VISIBLE_STOPS do
        if self.stopRows[i] and self.stopRows[i]:IsShown() then last = self.stopRows[i] end
    end
    if self.clearedPanel and self.clearedPanel.IsShown and self.clearedPanel:IsShown() then
        last = self.clearedPanel
    end
    if not last then last = self.routeHeader end
    local anchor = last

    if hintShown then
        self.flightHintText:ClearAllPoints()
        self.flightHintText:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
        self.flightHintText:SetPoint("RIGHT", self.tracker, "RIGHT", -L.MARGIN, 0)
        anchor = self.flightHintText
    end

    local lastContent = anchor
    if outboundShown and outboundShown > 0 then
        self.outboundDiv:ClearAllPoints()
        self.outboundDiv:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -6)
        self.outboundDiv:SetPoint("RIGHT", self.tracker, "RIGHT", -L.MARGIN, 0)
        local shownRow = nil
        for i = 1, MAX_OUTBOUND_ROWS do
            if self.outboundRows[i] and self.outboundRows[i]:IsShown() then shownRow = self.outboundRows[i] end
        end
        lastContent = shownRow or self.outboundHeader
    end

    -- Fallback estimate (used if the client cannot report positions yet)
    local y = UI.TopToStops() + math.max(visibleStops, 1) * L.STOP_ROW + 20
    if self.partyStatusShown then y = y + 18 end
    if hintShown then y = y + L.HINT_ROW + 2 end
    if outboundShown and outboundShown > 0 then
        y = y + L.OUTBOUND_HEAD + outboundShown * L.OUTBOUND_ROW + 4
    end
    local height = y + L.FOOTER + 12

    local top = self.tracker.GetTop and self.tracker:GetTop()
    local bottom = lastContent and lastContent.GetBottom and lastContent:GetBottom()
    if type(top) == "number" and type(bottom) == "number" and top > bottom then
        -- Footer divider sits 40px above the frame bottom; keep the pace line and a gap above it.
        height = (top - bottom) + 40 + 22
    end
    -- Keep the frame tall enough for the visible bar stack even if later content
    -- has not been measured yet.
    local stack = self:ProgressAnchor()
    local stackBottom = stack and stack.GetBottom and stack:GetBottom()
    if type(top) == "number" and type(stackBottom) == "number" and top > stackBottom then
        local stackNeed = (top - stackBottom) + L.FOOTER + 12
        if height < stackNeed then height = stackNeed end
    end
    self.tracker:SetHeight(height)
end

function UI:RestorePosition()
    if not self.tracker or not ZoneClearerDB or not ZoneClearerDB.trackerPos then return end
    local p = ZoneClearerDB.trackerPos
    self.tracker:ClearAllPoints()
    self.tracker:SetPoint(p.point or "TOPRIGHT", UIParent, p.relPoint or "TOPRIGHT", p.x or -36, p.y or -150)
end

---------------------------------------------------------------------------
-- v1.5.0 collapse-to-bar and Zone Cleared banner
---------------------------------------------------------------------------
function UI:CollapsibleWidgets()
    local list = { self.zoneText, self.zoneBtn, self.hereBtn, self.listBtn, self.arrowBtn, self.filtersBtn,
        self.partyStatus, self.shareBtn, self.div1, self.routeHeader, self.flightHintText,
        self.outboundDiv, self.outboundHeader, self.footerDiv, self.refreshBtn, self.restoreBtn, self.clearedPanel }
    for i = 1, #(self.stopRows or {}) do list[#list + 1] = self.stopRows[i] end
    for i = 1, #(self.outboundRows or {}) do list[#list + 1] = self.outboundRows[i] end
    return list
end

-- v1.7.4: widgets that are always shown while the tracker is expanded.
-- Conditional widgets (party status, Share, flight hint, outbound, stop rows,
-- cleared panel) are deliberately left out; UpdateTracker decides those.
function UI:ExpandedPermanentWidgets()
    return { self.zoneText, self.zoneBtn, self.hereBtn, self.listBtn, self.arrowBtn, self.filtersBtn,
        self.div1, self.routeHeader, self.footerDiv, self.refreshBtn, self.restoreBtn }
end

function UI:ApplyCollapsed()
    if not self.tracker then return end
    local collapsed = ZoneClearerDB and ZoneClearerDB.collapsed == true
    if self.collapseBtn then self.collapseBtn:SetText(collapsed and "+" or "-") end
    if collapsed then
        -- v1.7.4: keep the list from an earlier collapse. UpdateTracker can re-show
        -- stop rows, outbound, party status and Share while collapsed and then call
        -- ApplyCollapsed again; resetting the list here would forget the controls
        -- that are still hidden from the first collapse.
        if not self.collapsedHidden then self.collapsedHidden = {} end
        for _, w in ipairs(self:CollapsibleWidgets()) do
            if w and w.IsShown and w:IsShown() then
                self.collapsedHidden[w] = true
                w:Hide()
            end
        end
        -- title bar + compact progress bars for the categories that are still on
        self:LayoutCategoryBars()
        self:SizeCollapsedTracker()
        self:HidePartyPanel()
        if self.filtersFrame then self.filtersFrame:Hide() end
    else
        -- v1.7.4: expanding restores exactly the widgets collapse hid, then
        -- UpdateTracker below re-applies each conditional widget's own state.
        local hidden = self.collapsedHidden
        self.collapsedHidden = nil
        if hidden then
            for w in pairs(hidden) do
                if w and w.Show then w:Show() end
            end
        end
        -- Permanent controls are always visible while expanded. Show them even if
        -- the restore list is missing (for example after a /reload while collapsed).
        for _, w in ipairs(self:ExpandedPermanentWidgets()) do
            if w and w.Show then w:Show() end
        end
        self:LayoutCategoryBars()
        if self.lastLayoutScan then
            self:UpdateTracker(self.lastLayoutScan, self.lastLayoutRoute or {}, self.lastLayoutDeferred or {})
        end
    end
end

function UI:UpdateClearedPanel(scan, route, deferredPickups)
    local p = self.clearedPanel
    if not p then return false end
    local cleared = scan and scan.dbReady and #(route or {}) == 0 and not (deferredPickups and #deferredPickups > 0)
        and not (ZoneClearerDB and ZoneClearerDB.collapsed)
    if not cleared then p:Hide(); return false end
    local zones = {}
    if ZC.Router and ZC.Router.SuggestNextZones then
        local ok, z = pcall(ZC.Router.SuggestNextZones, ZC.Router, scan, UnitLevel and UnitLevel("player") or 1, 4)
        if ok and type(z) == "table" then zones = z end
    end
    for i = 1, 4 do
        local b = p.buttons[i]
        local z = zones[i]
        if z then
            b.mapID = z.mapID
            b:SetText(z.label or z.name)
            b:Show()
        else
            b.mapID = nil
            b:Hide()
        end
    end
    p:SetHeight(24 + math.max(#zones, 0) * 20 + 2)
    p:Show()
    return true
end

function UI:UpdateTracker(scan, route, deferredPickups)
    if not self.tracker then
        local okCreate, createErr = pcall(self.CreateTracker, self)
        if not okCreate then
            if ZC.ForwardLuaError then ZC:ForwardLuaError(createErr) end
            return
        end
        if not self.tracker then return end
    end
    if not scan then return end

    if self.zoneText then
        if scan.instanceChecklist then
            self.zoneText:SetText("|cFFFFE8A3Inside:|r " .. (scan.zoneName or "Dungeon"))
        else
            self.zoneText:SetText("|cFFFFE8A3Zone:|r " .. (scan.zoneName or "None"))
        end
    end

    -- Quest Log slot indicator
    local si = scan.slotInfo or { current = 0, max = 40 }
    local free = si.max - si.current
    local slotColor = "|cFFFFFFFF"
    if free <= 0 then
        slotColor = "|cFFFF3333"
    elseif free <= 3 then
        slotColor = "|cFFFFAA33"
    end
    if self.slotText then
        self.slotText:SetText(string.format("%sLog: %d/%d|r", slotColor, si.current, si.max))
    end

    -- Quest progress bar
    local qDone, qTot = scan.stats.questsDone, scan.stats.questsTotal
    local function paintBar(bar, done, total, filled, empty, r, g, b, enabled)
        if not bar then return end
        local label
        if total and total > 0 then
            local pct = math.floor((done / total) * 100 + 0.5)
            bar:SetValue(pct)
            label = filled
            if bar.SetStatusBarColor then bar:SetStatusBarColor(r, g, b, 0.92) end
        else
            bar:SetValue(0)
            label = empty
            if bar.SetStatusBarColor then bar:SetStatusBarColor(0.22, 0.20, 0.16, 0.80) end
        end
        bar.text:SetText(label)
        if bar.text.SetPoint then
            bar.text:ClearAllPoints()
            bar.text:SetPoint("LEFT", bar, "LEFT", 4, 0)
            bar.text:SetPoint("RIGHT", bar, "RIGHT", -4, 0)
            bar.text:SetJustifyH("CENTER")
            if bar.text.SetWordWrap then bar.text:SetWordWrap(false) end
        end
        Ellipsize(bar.text)
        if bar.holder then
            if enabled then
                bar.holder:Show()
            else
                bar.holder:Hide()
            end
            if bar.holder.SetBackdropBorderColor then
                bar.holder:SetBackdropBorderColor(0.72, 0.58, 0.24, 0.85)
            end
        end
        if bar.text.SetTextColor then
            bar.text:SetTextColor(1, 1, 1)
        end
    end

    paintBar(self.questBar, qDone, qTot,
        string.format("Quests: %d / %d (%d%%)", qDone, qTot, (qTot > 0) and math.floor((qDone / qTot) * 100 + 0.5) or 0),
        "Quests: None in this zone", 0.22, 0.65, 0.26, CategoryIsOn("quests"))

    -- Books & Secrets progress bar
    local sDone, sTot = scan.stats.secretsDone, scan.stats.secretsTotal
    paintBar(self.secretBar, sDone, sTot,
        string.format("Books & Secrets: %d / %d (%d%%)", sDone, sTot, (sTot > 0) and math.floor((sDone / sTot) * 100 + 0.5) or 0),
        "Books & Secrets: None in this zone", 0.26, 0.50, 0.85, CategoryIsOn("secrets"))

    -- Recipes progress bar
    if self.recipeBar then
        local rDone, rTot = scan.stats.recipesDone or 0, scan.stats.recipesTotal or 0
        paintBar(self.recipeBar, rDone, rTot,
            string.format("Recipes: %d / %d (%d%%)", rDone, rTot, (rTot > 0) and math.floor((rDone / rTot) * 100 + 0.5) or 0),
            "Recipes: None in this zone", 0.78, 0.58, 0.18, CategoryIsOn("recipes"))
    end

    if self.petBar then
        local pDone, pTot = scan.stats.petsDone or 0, scan.stats.petsTotal or 0
        paintBar(self.petBar, pDone, pTot,
            string.format("Pets: %d / %d (%d%%)", pDone, pTot, (pTot > 0) and math.floor((pDone / pTot) * 100 + 0.5) or 0),
            "Pets: None in this zone", 0.42, 0.72, 0.38, CategoryIsOn("pets"))
    end

    if self.trainerBar then
        local tDone, tTot = scan.stats.trainersDone or 0, scan.stats.trainersTotal or 0
        paintBar(self.trainerBar, tDone, tTot,
            string.format("Trainers: %d / %d (%d%%)", tDone, tTot, (tTot > 0) and math.floor((tDone / tTot) * 100 + 0.5) or 0),
            "Trainers: None in this zone", 0.62, 0.52, 0.86, CategoryIsOn("trainers"))
    end
    if not self.paceText and self.tracker then
        local pace = self.tracker:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        pace:SetPoint("BOTTOMLEFT", self.tracker, "BOTTOMLEFT", 14, 48)
        pace:SetPoint("RIGHT", self.tracker, "RIGHT", -14, 0)
        pace:SetJustifyH("LEFT")
        pace:SetWordWrap(false)
        if pace.SetMaxLines then pace:SetMaxLines(1) end
        self.paceText = pace
    end
    if self.paceText then
        if scan.instanceChecklist then
            self.paceText:SetText("No arrow or distances inside. The game does not give a position here.")
        else
            local eta = ZC.Polish and ZC.Polish.EtaText and ZC.Polish:EtaText(route, scan)
            local hint = scan.trainerHint
            self.paceText:SetText((hint and (hint .. "  ") or "") .. (eta or ""))
        end
        Ellipsize(self.paceText)
    end

    self:LayoutCategoryBars()

    if self.filtersBtn then
        local open = self.filtersFrame and self.filtersFrame:IsShown()
        self.filtersBtn:SetText(open and "|cFFFFD100Filters|r" or "Filters")
    end
    if self.filtersFrame and self.filtersFrame:IsShown() then
        self:SyncFiltersPanel()
        if not (ZoneClearerDB and ZoneClearerDB.filtersPos) then self:AnchorFilters() end
    end

    if scan.instanceChecklist and scan.emptyNote then
        self.routeHeader:SetText(scan.emptyNote)
    elseif scan.instanceChecklist then
        self.routeHeader:SetText("Dungeon checklist")
    elseif not scan.dbReady then
        self.routeHeader:SetText("|cFFFF4444QuestieDB not loaded! Enable QuestieDB.|r")
    elseif #route == 0 and deferredPickups and #deferredPickups > 0 then
        self.routeHeader:SetText("|cFFFFAA33Quest Log Full — Turn in a quest to unlock pickups|r")
    elseif #route == 0 then
        self.routeHeader:SetText("|cFF40EE55Zone Local Stops Cleared!|r")
    else
        local defTxt = (deferredPickups and #deferredPickups > 0) and (" (" .. #deferredPickups .. " held for log)") or ""
        self.routeHeader:SetText("Next Stops (" .. #route .. ")" .. defTxt)
    end

    for i = 1, MAX_VISIBLE_STOPS do
        local row = self.stopRows[i]
        local stop = route[i]
        if stop then
            row.stop = stop
            row.icon:SetTexture(ZC.Arrow.ICONS[stop.kind] or ZC.Arrow.ICONS.OBJECTIVE)
            local isPinned = (ZC.pinnedStopID == stop.id)
            local pinPrefix = isPinned and "|cFFFFD100[PIN]|r " or ""
            if isPinned then
                row.bg:SetColorTexture(0.85, 0.68, 0.22, 0.40)
            else
                row.bg:SetColorTexture(0.18, 0.14, 0.08, (i == 1) and 0.45 or 0.15)
            end
            local tagPrefix = ""
            if stop.partyTag then
                if stop.partyTag == "You" then
                    tagPrefix = "|cFFB0B0B0[You]|r "
                else
                    tagPrefix = "|cFF7FB4FF[" .. stop.partyTag .. "]|r "
                end
            end
            local catTag = ""
            if stop.kind == "PET" then
                catTag = "|cFF8CE07A[Pet]|r "
            elseif stop.kind == "TRAINER" then
                catTag = "|cFFC4B0FF[Trainer]|r "
            elseif stop.kind == "RECIPE" then
                local src = stop.source or (stop.recipeEntry and stop.recipeEntry.source)
                if src == "VENDOR" then
                    catTag = "|cFFE8C36A[Vendor]|r "
                elseif src == "DROP" then
                    catTag = "|cFFFFAA33[Drop]|r "
                elseif src == "QUEST" then
                    catTag = "|cFF73E6D9[Quest]|r "
                else
                    catTag = "|cFFE8C36A[Recipe]|r "
                end
            elseif stop.kind == "BOOK" then
                catTag = "|cFF73B8FF[Book]|r "
            elseif stop.kind == "SECRET" then
                catTag = "|cFFD4A0FF[Secret]|r "
            elseif stop.kind == "FLIGHT" then
                catTag = "|cFF66E6D9[Flight]|r "
            elseif stop.kind == "BANK" then
                catTag = "|cFF73E6D9[Bank]|r "
            elseif stop.kind ~= "CORPSE" then
                catTag = "|cFFFFD100[Quest]|r "
            end
            local extraTag = ""
            if stop.tag == "ELITE" then extraTag = "|cFFFF6666[Elite]|r "
            elseif stop.tag == "GROUP" then extraTag = "|cFFFFAA33[Group]|r " end
            local group = (scan.instanceChecklist and stop.sublabel) and (stop.sublabel .. ": ") or ""
            local progressSuffix = ""
            if stop.questID and ZC.Sync and ZC.Sync.FormatSharedProgress then
                local okP, shared = pcall(ZC.Sync.FormatSharedProgress, stop.questID)
                if okP and type(shared) == "string" and shared ~= "" then
                    progressSuffix = "  " .. shared
                end
            end
            local batchSuffix = ""
            if stop.batchCount and stop.batchCount > 1 and stop.kind == "TURNIN" then
                batchSuffix = "  (" .. tostring(stop.batchCount) .. " turn-ins here)"
            end
            row.text:SetText(group .. tagPrefix .. pinPrefix .. catTag .. extraTag .. (stop.name or "Stop") .. progressSuffix .. batchSuffix)
            Ellipsize(row.text)
            if row.skipBtn then
                if ZC.CanSkipStop and ZC:CanSkipStop(stop) then row.skipBtn:Show() else row.skipBtn:Hide() end
            end
            local yards = stop.exitYards or stop.distYards
            local distText = ""
            if not scan.instanceChecklist and not stop.instanceRow then
                distText = yards and (tostring(math.floor(yards + 0.5)) .. "y") or ""
            end
            if row.dist.SetWidth then row.dist:SetWidth(48) end
            row.dist:SetText(distText)
            local showDoor = i == 1 and (scan.indoorHint or stop.exitYards or (ZC.lastArrowTarget and ZC.lastArrowTarget.exitStop))
            if row.door then
                if showDoor then row.door:Show() else row.door:Hide() end
            end
            if row.skipBtn then
                row.skipBtn:ClearAllPoints()
                if showDoor and row.door then
                    row.skipBtn:SetPoint("RIGHT", row.door, "LEFT", -2, 0)
                else
                    row.skipBtn:SetPoint("RIGHT", row.dist, "LEFT", -4, 0)
                end
            end
            if row.text then
                row.text:ClearAllPoints()
                row.text:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
                if row.skipBtn and row.skipBtn.IsShown and row.skipBtn:IsShown() then
                    row.text:SetPoint("RIGHT", row.skipBtn, "LEFT", -4, 0)
                elseif showDoor and row.door then
                    row.text:SetPoint("RIGHT", row.door, "LEFT", -4, 0)
                else
                    row.text:SetPoint("RIGHT", row.dist, "LEFT", -4, 0)
                end
            end
            Ellipsize(row.text)
            row:Show()
        else
            row.stop = nil
            row:Hide()
        end
    end

    local partyText = nil
    if ZoneClearerDB.syncGroup == true then
        partyText = scan.partyStatus or "|cFF7FB4FFParty Sync:|r waiting for group..."
    end
    self:SetPartyStatus(partyText)

    -- Flight suggestion line
    local hintShown = false
    if self.flightHintText then
        if scan.flightHint and scan.flightHint ~= "" then
            self.flightHintText:SetText("|cFF73E6D9" .. scan.flightHint .. "|r  |cFFAAAAAA(saves walking)|r")
            self.flightHintText:Show()
            hintShown = true
        else
            self.flightHintText:Hide()
        end
    end

    -- Outbound / Leaving Zone section
    local outbound = scan.outboundStops or {}
    local obShown = math.min(#outbound, MAX_OUTBOUND_ROWS)
    if #outbound > 0 then
        self.outboundDiv:Show()
        self.outboundHeader:Show()
        self.outboundHeader:SetText("Outbound / Leaving Zone (" .. #outbound .. ")")
    else
        self.outboundDiv:Hide()
        self.outboundHeader:Hide()
    end
    for i = 1, MAX_OUTBOUND_ROWS do
        local row = self.outboundRows[i]
        local ob = outbound[i]
        if ob and #outbound > 0 then
            row.stop = ob
            local isPinned = (ZC.pinnedStopID == ob.id)
            local pinPrefix = isPinned and "|cFFFFD100[PIN]|r " or ""
            if row.bg then
                if isPinned then
                    row.bg:SetColorTexture(0.85, 0.68, 0.22, 0.35)
                else
                    row.bg:SetColorTexture(0, 0, 0, 0)
                end
            end
            local tag = ob.destZoneName and ("|cFFFFAA33[-> " .. ob.destZoneName .. "]|r ") or ""
            local nameColor = isPinned and "|cFFFFFFFF" or "|cFFCCCCCC"
            row.text:SetText(pinPrefix .. tag .. nameColor .. (ob.name or "Quest") .. "|r")
            row:Show()
        else
            row.stop = nil
            row:Hide()
        end
    end

    self.lastLayoutScan, self.lastLayoutRoute, self.lastLayoutDeferred = scan, route, deferredPickups
    local clearedShown = self:UpdateClearedPanel(scan, route, deferredPickups)

    local visibleStops = 0
    for i = 1, MAX_VISIBLE_STOPS do
        if self.stopRows[i]:IsShown() then visibleStops = visibleStops + 1 end
    end
    if clearedShown then visibleStops = 5 end
    -- LayoutTracker measures from the cleared panel, then any flight hint and
    -- Outbound section below it, so the footer stays under the full content.
    self:LayoutTracker(visibleStops, hintShown, obShown)
    if ZoneClearerDB and ZoneClearerDB.collapsed then
        self:ApplyCollapsed()
    else
        self:UpdatePartyPanel()
    end

    -- Restore Skipped count
    local skippedCount = 0
    if ZoneClearerDB and ZoneClearerDB.ignoredStops then
        for _ in pairs(ZoneClearerDB.ignoredStops) do skippedCount = skippedCount + 1 end
    end
    if ZoneClearerDB and ZoneClearerDB.suppressedQuests then
        for _ in pairs(ZoneClearerDB.suppressedQuests) do skippedCount = skippedCount + 1 end
    end
    self.restoreBtn:SetText("Restore Skipped (" .. skippedCount .. ")")
end

--------------------------------------------------------------------------------
-- v1.9.0 pop-out Filters & Settings panel
--------------------------------------------------------------------------------
local FILTER_WIDTH = 340

local function FilterSectionLabel(parent, text, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 14, y)
    fs:SetText("|cFFFFD100" .. text .. "|r")
    return fs, y - 16
end

local function FilterDivider(parent, y)
    local tex = parent:CreateTexture(nil, "ARTWORK")
    tex:SetColorTexture(0.75, 0.60, 0.22, 0.40)
    tex:SetHeight(1)
    tex:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, y)
    tex:SetPoint("RIGHT", parent, "RIGHT", -12, 0)
    return y - 8
end

local PROF_MENU_ROW = 18
local PROF_MENU_MAX = 16

local function ProfessionCatalog(kind)
    if kind == "trainers" and ZC.TrainersData and ZC.TrainersData.PROFESSIONS then
        return ZC.TrainersData.PROFESSIONS, ZC.TrainersData
    end
    if ZC.RecipesData and ZC.RecipesData.PROFESSIONS then
        return ZC.RecipesData.PROFESSIONS, ZC.RecipesData
    end
    return {}, nil
end

local function SortedProfessionChoices(kind)
    local catalog, data = ProfessionCatalog(kind)
    local learned, other = {}, {}
    for name in pairs(catalog) do
        local has = data and data.PlayerHasProfession and data:PlayerHasProfession(name)
        if has then learned[#learned + 1] = name else other[#other + 1] = name end
    end
    table.sort(learned)
    table.sort(other)
    local out = {
        { value = "mine", label = "My Professions", learned = false },
        { value = "all", label = "All Professions", learned = false },
    }
    for i = 1, #learned do
        out[#out + 1] = { value = learned[i], label = learned[i], learned = true }
    end
    for i = 1, #other do
        out[#out + 1] = { value = other[i], label = other[i], learned = false }
    end
    return out
end

function UI:CreateProfessionSelect(parent, kind, y)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(FILTER_WIDTH - 52, 18)
    btn:SetPoint("TOPLEFT", parent, "TOPLEFT", 28, y)
    btn.kind = kind
    btn:SetText("Profession: My Professions")
    btn:SetScript("OnClick", function(selfBtn)
        UI:ToggleProfessionMenu(selfBtn, kind)
    end)
    btn:SetScript("OnEnter", function(selfBtn)
        if not GameTooltip then return end
        GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Profession filter", 1, 0.82, 0)
        GameTooltip:AddLine("Choose My Professions, All Professions, or one profession from this addon's data. Learned professions are listed first.", 0.9, 0.9, 0.9, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    return btn
end

function UI:CreateProfessionMenu()
    if self.profMenu then return self.profMenu end
    local f = CreateFrame("Frame", "ZoneClearerProfessionMenu", UIParent, "BackdropTemplate")
    f:SetSize(FILTER_WIDTH - 40, 40)
    f:SetFrameStrata("TOOLTIP")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    f:SetBackdropColor(0.08, 0.06, 0.04, 0.98)
    f:SetBackdropBorderColor(0.72, 0.58, 0.24, 0.95)
    f.rows = {}
    for i = 1, PROF_MENU_MAX do
        local row = CreateFrame("Button", nil, f)
        row:SetSize(FILTER_WIDTH - 52, PROF_MENU_ROW)
        row:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -6 - (i - 1) * PROF_MENU_ROW)
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(row)
        hl:SetColorTexture(0.85, 0.68, 0.22, 0.22)
        local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("LEFT", row, "LEFT", 4, 0)
        fs:SetJustifyH("LEFT")
        row.text = fs
        row:Hide()
        f.rows[i] = row
    end
    f:Hide()
    self.profMenu = f
    return f
end

function UI:ApplyProfessionFilter(kind, value)
    if not ZoneClearerDB then return end
    value = value or "mine"
    if kind == "trainers" then
        ZoneClearerDB.trainersProfession = value
        ZoneClearerDB.trainersMyProfOnly = (value == "mine")
    else
        ZoneClearerDB.recipesProfession = value
        ZoneClearerDB.recipesMyProfOnly = (value == "mine")
    end
    if self.profMenu then self.profMenu:Hide() end
    if ZC.Refresh then ZC:Refresh() end
end

function UI:ToggleProfessionMenu(anchor, kind)
    local menu = self:CreateProfessionMenu()
    if menu:IsShown() and menu.kind == kind then
        menu:Hide()
        return
    end
    local choices = SortedProfessionChoices(kind)
    local current = ProfessionFilterValue(kind)
    local shown = math.min(#choices, PROF_MENU_MAX)
    for i = 1, PROF_MENU_MAX do
        local row = menu.rows[i]
        local choice = choices[i]
        if choice then
            local mark = (choice.value == current) and "|cFFFFD100> |r" or "  "
            local learned = choice.learned and "  |cFFFFD100(learned)|r" or ""
            row.text:SetText(mark .. choice.label .. learned)
            if row.text.SetTextColor then
                if choice.learned then row.text:SetTextColor(1, 0.82, 0) else row.text:SetTextColor(1, 1, 1) end
            end
            row:SetScript("OnClick", function()
                UI:ApplyProfessionFilter(kind, choice.value)
            end)
            row:Show()
        else
            row:Hide()
        end
    end
    menu.kind = kind
    menu:SetHeight(12 + shown * PROF_MENU_ROW)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    menu:Show()
end

function UI:CreateFiltersPanel()
    if self.filtersFrame then return self.filtersFrame end
    if not self.tracker then return nil end

    local f = CreateFrame("Frame", "ZoneClearerFiltersFrame", UIParent, "BackdropTemplate")
    f:SetSize(FILTER_WIDTH, 1052)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetClampedToScreen(true)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
        tile = true, tileSize = 32, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    f:SetBackdropColor(0.08, 0.06, 0.04, 0.96)
    f:SetScript("OnDragStart", function(sf) sf:StartMoving() end)
    f:SetScript("OnDragStop", function(sf)
        sf:StopMovingOrSizing()
        local point, _, relPoint, x, y = sf:GetPoint()
        if ZoneClearerDB then
            ZoneClearerDB.filtersPos = { point = point, relPoint = relPoint, x = x, y = y }
        end
    end)
    RegisterSpecialFrame("ZoneClearerFiltersFrame")

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
    closeBtn:SetScript("OnClick", function()
        f:Hide()
        if UI.filtersBtn then UI.filtersBtn:SetText("Filters") end
    end)

    local hdr = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    hdr:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -14)
    hdr:SetText("|cFFFFD100Filters & Settings|r")

    local y = -36
    local _, ny = FilterSectionLabel(f, "Quests", y)
    y = ny
    self.fQuests = CreateCompactCheck(f, "Quests", "Include zone quests in the route, arrow, trail, and Next Stops.", function(v)
        if ZC.SetCategoryOn then ZC:SetCategoryOn("quests", v) else ZoneClearerDB.includeQuests = v; ZC:Refresh() end
    end)
    self.fQuests:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fGray = CreateCompactCheck(f, "Low-Level / Gray", "Include low-level (gray) quests for 100% zone completion.", function(v)
        ZoneClearerDB.includeGray = v; ZC:Refresh()
    end)
    self.fGray:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fGroup = CreateCompactCheck(f, "Group / Elite", "Include open-world group and elite quests. Dungeon, raid and PvP quests use Dungeon/Raid/PvP.", function(v)
        ZoneClearerDB.includeGroup = v; ZC:Refresh()
    end)
    self.fGroup:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fNoBread = CreateCompactCheck(f, "Skip Breadcrumbs", "Hold cross-zone breadcrumbs in Outbound until local stops finish.", function(v)
        ZoneClearerDB.noBreadcrumbs = v; ZC:Refresh()
    end)
    self.fNoBread:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fDungeons = CreateCompactCheck(f, "Dungeon / Raid / PvP", "Include dungeon, raid, and PvP/battleground quests in the route. Off by default.", function(v)
        ZoneClearerDB.includeDungeons = v; ZC:Refresh()
    end)
    self.fDungeons:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 26
    y = FilterDivider(f, y)

    _, y = FilterSectionLabel(f, "Collectibles", y)
    self.fSecrets = CreateCompactCheck(f, "Books & Secrets", "Include WoW: Forever library books and zone secrets in the route.", function(v)
        if ZC.SetCategoryOn then ZC:SetCategoryOn("secrets", v) else ZoneClearerDB.includeSecrets = v; ZC:Refresh() end
    end)
    self.fSecrets:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fRecipes = CreateCompactCheck(f, "Zone-Unique Recipes", "Track vendor, drop, and quest-reward recipes unique to this zone.", function(v)
        if ZC.SetCategoryOn then ZC:SetCategoryOn("recipes", v) else ZoneClearerDB.includeRecipes = v; ZC:Refresh() end
    end)
    self.fRecipes:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fRecipesVendor = CreateCompactCheck(f, "Vendor", "Include zone-exclusive and limited-supply vendor recipes.", function(v)
        ZoneClearerDB.recipesVendor = v; ZC:Refresh()
    end)
    self.fRecipesVendor:SetPoint("TOPLEFT", f, "TOPLEFT", 28, y)
    y = y - 22
    self.fRecipesDrops = CreateCompactCheck(f, "Drops", "Include iconic zone-specific mob and rare drop recipes.", function(v)
        ZoneClearerDB.recipesDrops = v; ZC:Refresh()
    end)
    self.fRecipesDrops:SetPoint("TOPLEFT", f, "TOPLEFT", 28, y)
    y = y - 22
    self.fRecipesQuests = CreateCompactCheck(f, "Quest Rewards", "Include quests that reward or teach unique recipes.", function(v)
        ZoneClearerDB.recipesQuests = v; ZC:Refresh()
    end)
    self.fRecipesQuests:SetPoint("TOPLEFT", f, "TOPLEFT", 28, y)
    y = y - 22
    self.fRecipesProf = self:CreateProfessionSelect(f, "recipes", y)
    y = y - 22
    self.fPets = CreateCompactCheck(f, "Companions / Pets", "Track zone-unique vendor, drop, and quest companion pets.", function(v)
        if ZC.SetCategoryOn then ZC:SetCategoryOn("pets", v) else ZoneClearerDB.includePets = v; ZC:Refresh() end
    end)
    self.fPets:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fPetsVendor = CreateCompactCheck(f, "Vendor", "Include zone-exclusive companion vendors.", function(v)
        ZoneClearerDB.petsVendor = v; ZC:Refresh()
    end)
    self.fPetsVendor:SetPoint("TOPLEFT", f, "TOPLEFT", 28, y)
    y = y - 22
    self.fPetsDrops = CreateCompactCheck(f, "Drops", "Include rare and mob-drop companions.", function(v)
        ZoneClearerDB.petsDrops = v; ZC:Refresh()
    end)
    self.fPetsDrops:SetPoint("TOPLEFT", f, "TOPLEFT", 28, y)
    y = y - 22
    self.fPetsQuests = CreateCompactCheck(f, "Quest Rewards", "Include quests that reward unique companions.", function(v)
        ZoneClearerDB.petsQuests = v; ZC:Refresh()
    end)
    self.fPetsQuests:SetPoint("TOPLEFT", f, "TOPLEFT", 28, y)
    y = y - 22
    self.fTrainers = CreateCompactCheck(f, "Profession Trainers", "Route to expert, artisan, master, and specialization trainers. Off by default so questing stays uncluttered. The Trainers checklist tab always lists them.", function(v)
        if ZC.SetCategoryOn then ZC:SetCategoryOn("trainers", v) else ZoneClearerDB.includeTrainers = v; ZC:Refresh() end
    end)
    self.fTrainers:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fTrainersProf = self:CreateProfessionSelect(f, "trainers", y)
    y = y - 26
    y = FilterDivider(f, y)

    _, y = FilterSectionLabel(f, "Navigation & Party", y)
    self.fTrail = CreateCompactCheck(f, "Map Trail", "Draw a dotted walking trail on the World Map and Minimap to the current stop. Also: /zc trail", function(v)
        ZoneClearerDB.showTrail = v and true or false
        if ZC.Trail then
            ZC.Trail._worldSig = nil
            ZC.Trail._miniWalk = nil
            if v then ZC.Trail:Refresh() else ZC.Trail:HideWorld(); ZC.Trail:HideMinimap() end
        end
    end)
    self.fTrail:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fFlights = CreateCompactCheck(f, "Flight Paths", "Add undiscovered Flight Masters in this zone as Grab Flight Point stops.", function(v)
        ZoneClearerDB.includeFlights = v; ZC:Refresh()
    end)
    self.fFlights:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fSync = CreateCompactCheck(f, "Sync Group", "Shares zone progress with party members who also have this on: quests in the log, finished quests, loot counts, and the route leader's next stops. Raid sync stays off. Also: /zc sync", function(v)
        ZC:SetSyncGroup(v)
    end)
    self.fSync:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fHubs = CreateCompactCheck(f, "Hub Routing", "Finish nearby town and flight-point stops before leaving that area. Also: /zc hubs", function(v)
        ZoneClearerDB.hubRouting = v; ZC:Refresh()
    end)
    self.fHubs:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fCombat = CreateCompactCheck(f, "Quiet Combat", "Hold checklist and tracker redraws until combat ends. Also: /zc combat", function(v)
        ZoneClearerDB.quietCombat = v
    end)
    self.fCombat:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fFollow = CreateCompactCheck(f, "Follow Party Route", "Follow the party leader's stop order while Party Sync is on. Also: /zc follow", function(v)
        ZoneClearerDB.followMyRoute = v; ZC:Refresh()
    end)
    self.fFollow:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fSharedSkip = CreateCompactCheck(f, "Shared Skip List", "Share skipped stops with the party. Raid sync stays off.", function(v)
        ZoneClearerDB.sharedSkip = v; ZC:Refresh()
    end)
    self.fSharedSkip:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fOverviewBg = CreateCompactCheck(f, "Fill Overview", "While you are idle and out of combat, fill unvisited zones on the world overview.", function(v)
        ZoneClearerDB.overviewBackground = v
    end)
    self.fOverviewBg:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 26
    y = FilterDivider(f, y)

    _, y = FilterSectionLabel(f, "Target Marks", y)
    self.fMarkNext = CreateCompactCheck(f, "Mark my next target", "Put a star on the next person, or a cross on the nearest creature that still counts. Marks appear once the NPC's nameplate is visible.", function(v)
        if ZC.Markers and ZC.Markers.SetOption then
            ZC.Markers:SetOption("markNextTarget", v)
        else
            ZoneClearerDB.markNextTarget = v and true or false
        end
    end)
    self.fMarkNext:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fMarkGroup = CreateCompactCheck(f, "Also mark while in a group (leader only)", "In a party, only the leader marks. In a raid, the leader or an assist can mark. Marks appear once the NPC's nameplate is visible.", function(v)
        if ZC.Markers and ZC.Markers.SetOption then
            ZC.Markers:SetOption("markInGroup", v)
        else
            ZoneClearerDB.markInGroup = v and true or false
        end
    end)
    self.fMarkGroup:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fMarkPlates = CreateCompactCheck(f, "Show friendly nameplates so vendors can be marked", "Turn on friendly nameplates so a vendor or quest giver can receive a star. This stays off unless you choose it. Marks appear once the NPC's nameplate is visible.", function(v)
        if ZC.Markers and ZC.Markers.SetOption then
            ZC.Markers:SetOption("showFriendlyNameplates", v)
        else
            ZoneClearerDB.showFriendlyNameplates = v and true or false
        end
    end)
    self.fMarkPlates:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fZoneRep = CreateCompactCheck(f, "Show zone reputation", "Show reputation for factions you can gain with in the current zone. Off by default.", function(v)
        if ZC.ZoneRep and ZC.ZoneRep.SetEnabled then
            ZC.ZoneRep:SetEnabled(v)
        else
            ZoneClearerDB.showZoneRep = v and true or false
        end
    end)
    self.fZoneRep:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fPeerProgress = CreateCompactCheck(f, "Show party objective progress", "When party sync is linked, show each synced member's objective counts next to yours.", function(v)
        ZoneClearerDB.showPeerProgress = v and true or false
        ZC:Refresh()
    end)
    self.fPeerProgress:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
    y = y - 22
    self.fHunter = CreateCompactCheck(f, "Hunter supplies reminder", "For hunters, remind you to buy ammo or pet food before leaving a town. On by default for hunters.", function(v)
        ZoneClearerDB.hunterSupplies = v and true or false
        ZC:Refresh()
    end)
    self.fHunter:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)

    f:SetScript("OnHide", function()
        if UI.filtersBtn then UI.filtersBtn:SetText("Filters") end
        if UI.profMenu then UI.profMenu:Hide() end
    end)
    f:Hide()
    self.filtersFrame = f
    if ZC.Polish and ZC.Polish.ApplyChrome then ZC.Polish:ApplyChrome() end
    if self.tracker and self.tracker.HookScript then
        self.tracker:HookScript("OnHide", function()
            if UI.filtersFrame then UI.filtersFrame:Hide() end
        end)
    end
    return f
end

function UI:AnchorFilters()
    local f = self.filtersFrame
    local t = self.tracker
    if not f or not t then return end
    f:ClearAllPoints()
    if ZoneClearerDB and ZoneClearerDB.filtersPos then
        local p = ZoneClearerDB.filtersPos
        f:SetPoint(p.point or "TOPLEFT", UIParent, p.relPoint or "TOPLEFT", p.x or 0, p.y or 0)
        return
    end
    local screenW = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or 1920
    local right = t.GetRight and t:GetRight()
    local left = t.GetLeft and t:GetLeft()
    local placeLeft = false
    if type(right) == "number" and (right + FILTER_WIDTH + 8) > screenW then
        placeLeft = true
    elseif type(left) == "number" and left < (FILTER_WIDTH + 8) and type(right) == "number" and (right + FILTER_WIDTH + 8) <= screenW then
        placeLeft = false
    end
    if placeLeft then
        f:SetPoint("TOPRIGHT", t, "TOPLEFT", -6, 0)
    else
        f:SetPoint("TOPLEFT", t, "TOPRIGHT", 6, 0)
    end
end

function UI:SyncFiltersPanel()
    if not self.filtersFrame or not ZoneClearerDB then return end
    local function set(cb, val)
        if cb and cb.SetChecked then cb:SetChecked(val and true or false) end
    end
    set(self.fQuests, ZoneClearerDB.includeQuests ~= false)
    set(self.fGray, ZoneClearerDB.includeGray)
    set(self.fGroup, ZoneClearerDB.includeGroup)
    set(self.fNoBread, ZoneClearerDB.noBreadcrumbs)
    set(self.fDungeons, ZoneClearerDB.includeDungeons == true)
    set(self.fSecrets, ZoneClearerDB.includeSecrets ~= false)
    set(self.fRecipes, ZoneClearerDB.includeRecipes ~= false)
    set(self.fRecipesVendor, ZoneClearerDB.recipesVendor ~= false)
    set(self.fRecipesDrops, ZoneClearerDB.recipesDrops ~= false)
    set(self.fRecipesQuests, ZoneClearerDB.recipesQuests ~= false)
    set(self.fPets, ZoneClearerDB.includePets ~= false)
    set(self.fPetsVendor, ZoneClearerDB.petsVendor ~= false)
    set(self.fPetsDrops, ZoneClearerDB.petsDrops ~= false)
    set(self.fPetsQuests, ZoneClearerDB.petsQuests ~= false)
    set(self.fTrainers, ZoneClearerDB.includeTrainers == true)
    if self.fRecipesProf and self.fRecipesProf.SetText then
        self.fRecipesProf:SetText("Profession: " .. ProfessionFilterLabel(ProfessionFilterValue("recipes")))
    end
    if self.fTrainersProf and self.fTrainersProf.SetText then
        self.fTrainersProf:SetText("Profession: " .. ProfessionFilterLabel(ProfessionFilterValue("trainers")))
    end
    set(self.fTrail, ZoneClearerDB.showTrail ~= false)
    set(self.fFlights, ZoneClearerDB.includeFlights ~= false)
    set(self.fSync, ZoneClearerDB.syncGroup == true)
    set(self.fHubs, ZoneClearerDB.hubRouting ~= false)
    set(self.fCombat, ZoneClearerDB.quietCombat ~= false)
    set(self.fFollow, ZoneClearerDB.followMyRoute ~= false)
    set(self.fSharedSkip, ZoneClearerDB.sharedSkip ~= false)
    set(self.fOverviewBg, ZoneClearerDB.overviewBackground ~= false)
    set(self.fMarkNext, ZoneClearerDB.markNextTarget ~= false)
    set(self.fMarkGroup, ZoneClearerDB.markInGroup ~= false)
    set(self.fMarkPlates, ZoneClearerDB.showFriendlyNameplates == true)
    set(self.fZoneRep, ZoneClearerDB.showZoneRep == true)
    set(self.fPeerProgress, ZoneClearerDB.showPeerProgress ~= false)
    set(self.fHunter, ZoneClearerDB.hunterSupplies ~= false)
    local markOn = ZoneClearerDB.markNextTarget ~= false
    if self.fMarkGroup then
        if markOn then if self.fMarkGroup.Enable then self.fMarkGroup:Enable() end else if self.fMarkGroup.Disable then self.fMarkGroup:Disable() end end
        if self.fMarkGroup.label and self.fMarkGroup.label.SetTextColor then
            if markOn then self.fMarkGroup.label:SetTextColor(1, 1, 1) else self.fMarkGroup.label:SetTextColor(0.55, 0.55, 0.55) end
        end
    end
    local recipesOn = ZoneClearerDB.includeRecipes ~= false
    local function enable(cb, on)
        if not cb then return end
        if on then if cb.Enable then cb:Enable() end else if cb.Disable then cb:Disable() end end
        if cb.label and cb.label.SetTextColor then
            if on then cb.label:SetTextColor(1, 1, 1) else cb.label:SetTextColor(0.55, 0.55, 0.55) end
        end
    end
    local questsOn = ZoneClearerDB.includeQuests ~= false
    enable(self.fGray, questsOn)
    enable(self.fGroup, questsOn)
    enable(self.fNoBread, questsOn)
    enable(self.fDungeons, questsOn)
    enable(self.fRecipesVendor, recipesOn)
    enable(self.fRecipesDrops, recipesOn)
    enable(self.fRecipesQuests, recipesOn)
    enable(self.fRecipesProf, recipesOn)
    local petsOn = ZoneClearerDB.includePets ~= false
    enable(self.fPetsVendor, petsOn)
    enable(self.fPetsDrops, petsOn)
    enable(self.fPetsQuests, petsOn)
    enable(self.fTrainersProf, true)
end

function UI:ToggleFilters()
    if not self.tracker then self:CreateTracker() end
    if not self.filtersFrame then self:CreateFiltersPanel() end
    if self.filtersFrame:IsShown() then
        self.filtersFrame:Hide()
        if self.filtersBtn then self.filtersBtn:SetText("Filters") end
    else
        self:SyncFiltersPanel()
        self:AnchorFilters()
        self.filtersFrame:Show()
        if self.filtersBtn then self.filtersBtn:SetText("|cFFFFD100Filters|r") end
    end
end

--------------------------------------------------------------------------------
-- Zone Selector Modal (Native Classic WoW Gold-Border Dialog)
--------------------------------------------------------------------------------
function UI:CreateZonePicker()
    if self.zonePicker then return self.zonePicker end

    local f = CreateFrame("Frame", "ZoneClearerZonePicker", UIParent, "BackdropTemplate")
    f:SetSize(280, 400)
    f:SetPoint("CENTER", UIParent, "CENTER", -180, 0)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetClampedToScreen(true)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
        tile = true, tileSize = 32, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    f:SetBackdropColor(0.08, 0.06, 0.04, 0.96)
    f:SetScript("OnDragStart", function(sf) sf:StartMoving() end)
    f:SetScript("OnDragStop", function(sf) sf:StopMovingOrSizing() end)
    RegisterSpecialFrame("ZoneClearerZonePicker")

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)

    local hdr = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    hdr:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -14)
    hdr:SetText("Select Zone to Clear")

    local lockCur = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    lockCur:SetSize(244, 22)
    lockCur:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 0, -8)
    lockCur:SetText("Lock to Current Zone")
    lockCur:SetScript("OnClick", function()
        ZC:LockToCurrentZone()
        f:Hide()
    end)

    local scroll = CreateFrame("ScrollFrame", "ZoneClearerZoneScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", lockCur, "BOTTOMLEFT", 0, -8)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -32, 42)

    local diagBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    diagBtn:SetSize(110, 20)
    diagBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 14)
    diagBtn:SetText("Diagnostics")
    diagBtn:SetScript("OnClick", function() UI:ShowDiagnostics() end)
    self.diagBtn = diagBtn

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(224, 1)
    scroll:SetScrollChild(content)

    local y = 0
    local lastCont = nil
    for i = 1, #ZC.QuestData.FOREVER_ZONES do
        local z = ZC.QuestData.FOREVER_ZONES[i]
        if z.continent ~= lastCont then
            lastCont = z.continent
            local ch = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            ch:SetPoint("TOPLEFT", content, "TOPLEFT", 2, -y - 4)
            ch:SetText(z.continent)
            y = y + 20
        end
        local btn = CreateFrame("Button", nil, content)
        btn:SetSize(220, 19)
        btn:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -y)
        local hl = btn:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(btn)
        hl:SetColorTexture(0.85, 0.68, 0.22, 0.22)
        local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("LEFT", btn, "LEFT", 4, 0)
        fs:SetText(z.name)
        btn:SetScript("OnClick", function()
            ZC:SetTargetZone(z.mapID)
            f:Hide()
        end)
        y = y + 20
    end
    content:SetHeight(y + 8)

    f:Hide()
    self.zonePicker = f
    return f
end

function UI:ToggleZonePicker()
    if not self.zonePicker then self:CreateZonePicker() end
    if self.zonePicker:IsShown() then self.zonePicker:Hide() else self.zonePicker:Show() end
end

--------------------------------------------------------------------------------
-- Zone Checklist Modal (Remaining / Completed / Books & Secrets / Outbound)
--------------------------------------------------------------------------------
function UI:CreateChecklist()
    if self.checklist then return self.checklist end

    local f = CreateFrame("Frame", "ZoneClearerChecklistFrame", UIParent, "BackdropTemplate")
    f:SetSize(640, 460)
    f:SetPoint("CENTER", UIParent, "CENTER", 120, 0)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetClampedToScreen(true)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
        tile = true, tileSize = 32, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    f:SetBackdropColor(0.08, 0.06, 0.04, 0.96)
    f:SetScript("OnDragStart", function(sf) sf:StartMoving() end)
    f:SetScript("OnDragStop", function(sf)
        sf:StopMovingOrSizing()
        if ZC.Polish and ZC.Polish.SaveFrame then ZC.Polish:SaveFrame(sf, "checklistPos") end
    end)
    RegisterSpecialFrame("ZoneClearerChecklistFrame")

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)

    local hdr = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    hdr:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -14)
    hdr:SetText("Zone Checklist")
    self.clHeader = hdr

    self.clTab = "QUESTS"
    local tabs = {
        { key = "QUESTS",   label = "Quests", w = 92 },
        { key = "SECRETS",  label = "Secrets", w = 92 },
        { key = "RECIPES",  label = "Recipes", w = 92 },
        { key = "PETS",     label = "Pets", w = 78 },
        { key = "TRAINERS", label = "Trainers", w = 96 },
        { key = "FLIGHTS",  label = "Flights", w = 88 },
        { key = "OUTBOUND", label = "Outbound", w = 96 },
        { key = "HIDDEN", label = "Hidden", w = 88 },
    }
    self.clTabDefs = tabs
    self.clTabBtns = {}
    local prevBtn = nil
    local rowBreak = 5
    for i = 1, #tabs do
        local t = tabs[i]
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(t.w, 22)
        if i == 1 then
            b:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 0, -8)
        elseif i == rowBreak + 1 then
            b:SetPoint("TOPLEFT", self.clTabBtns["QUESTS"], "BOTTOMLEFT", 0, -4)
        else
            b:SetPoint("LEFT", prevBtn, "RIGHT", 4, 0)
        end
        b:SetText(t.label)
        b:SetScript("OnClick", function()
            UI.clTab = t.key
            UI:PopulateChecklist(ZC.lastScan)
        end)
        self.clTabBtns[t.key] = b
        prevBtn = b
    end

    local scroll = CreateFrame("ScrollFrame", "ZoneClearerChecklistScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", self.clTabBtns["FLIGHTS"], "BOTTOMLEFT", 0, -8)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -32, 14)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(560, 1)
    scroll:SetScrollChild(content)
    self.clContent = content
    self.clRows = {}

    f:Hide()
    self.checklist = f
    if f.SetScript then
        f:SetScript("OnSizeChanged", function()
            UI:FitChecklistWidth()
        end)
    end
    self:FitChecklistWidth()
    if ZC.Polish and ZC.Polish.ApplyChrome then ZC.Polish:ApplyChrome() end
    return f
end

function UI:OpenChecklistTab(tabKey)
    if not self.checklist then self:CreateChecklist() end
    if tabKey == "REMAINING" or tabKey == "COMPLETED" then tabKey = "QUESTS" end
    if tabKey then self.clTab = tabKey end
    self:PopulateChecklist(ZC.lastScan)
    self.checklist:Show()
end

function UI:ToggleChecklist()
    if not self.checklist then self:CreateChecklist() end
    if self.checklist:IsShown() then
        self.checklist:Hide()
    else
        self:PopulateChecklist(ZC.lastScan)
        self.checklist:Show()
    end
end

function UI:PopulateChecklist(scan)
    if ZC.SecretsData then
        local scanFn = ZC.SecretsData.EnsureBagsScanned or ZC.SecretsData.ScanBags
        if scanFn then pcall(scanFn, ZC.SecretsData) end
    end
    if not self.checklist then return end
    if self.clTab == "REMAINING" or self.clTab == "COMPLETED" then self.clTab = "QUESTS" end
    local counts = {
        QUESTS = scan and ((scan.questsRemaining and #scan.questsRemaining or 0) + (scan.questsCompleted and #scan.questsCompleted or 0)) or 0,
        SECRETS = scan and scan.secretsList and #scan.secretsList or 0,
        RECIPES = scan and scan.recipesList and #scan.recipesList or 0,
        PETS = scan and scan.petsList and #scan.petsList or 0,
        TRAINERS = scan and scan.trainersList and #scan.trainersList or 0,
        FLIGHTS = scan and scan.flightPoints and #scan.flightPoints or 0,
        OUTBOUND = scan and scan.outboundStops and #scan.outboundStops or 0,
        HIDDEN = scan and scan.hiddenQuests and #scan.hiddenQuests or 0,
    }
    if self.clTabDefs and self.clTabBtns then
        for i = 1, #self.clTabDefs do
            local t = self.clTabDefs[i]
            local btn = self.clTabBtns[t.key]
            if btn then
                local label = t.label .. " (" .. tostring(counts[t.key] or 0) .. ")"
                if self.clTab == t.key then
                    btn:SetText("|cFFFFD100" .. label .. "|r")
                    if btn.Disable then btn:Disable() end
                else
                    btn:SetText(label)
                    if btn.Enable then btn:Enable() end
                end
                self:FitButtonToLabel(btn, 8, t.w)
            end
        end
    end
    if not scan then return end
    self.clHeader:SetText("Zone Checklist - " .. (scan.zoneName or ""))

    for i = 1, #self.clRows do self.clRows[i]:Hide() end

    local items = {}
    if self.clTab == "QUESTS" or self.clTab == "REMAINING" then
        for i = 1, #(scan.questsRemaining or {}) do
            local q = scan.questsRemaining[i]
            local questLabel = string.format("[%d] %s", q.level or 0, q.name or "Quest")
            if q.questID and ZC.Sync and ZC.Sync.FormatSharedProgress then
                local okP, shared = pcall(ZC.Sync.FormatSharedProgress, q.questID)
                if okP and type(shared) == "string" and shared ~= "" then
                    questLabel = questLabel .. "  " .. shared
                end
            end
            items[#items + 1] = {
                icon = (q.status == "TURNIN" and ZC.Arrow.ICONS.TURNIN)
                    or (q.status == "ACTIVE" and ZC.Arrow.ICONS.OBJECTIVE)
                    or ZC.Arrow.ICONS.PICKUP,
                text = questLabel,
                right = q.status or "",
                tooltipTitle = q.name or "Quest",
                tooltipSub = string.format("Quest Level %d — %s (ID %s)", q.level or 0, q.status or "AVAILABLE", tostring(q.questID or q.id or "?")),
                questID = q.questID or q.id,
                questStatus = q.status,
                skipQuestID = q.questID,
                skipQuestName = q.name,
            }
        end
        for i = 1, #(scan.questsCompleted or {}) do
            local q = scan.questsCompleted[i]
            items[#items + 1] = {
                icon = ZC.Arrow.ICONS.TURNIN,
                text = string.format("|cFF77DD77[%d] %s|r", q.level or 0, q.name or "Quest"),
                right = "|cFF77DD77Done|r",
                tooltipTitle = q.name or "Quest",
                tooltipSub = string.format("Quest Level %d — Completed (ID %s)", q.level or 0, tostring(q.questID or q.id or "?")),
            }
        end
    elseif self.clTab == "SECRETS" then
        for i = 1, #scan.secretsList do
            local s = scan.secretsList[i]
            local e = s.entry
            local statusLabel = s.collected and "Collected" or (s.carrying and "In bags (turn in to Librarian)" or "Uncollected")
            items[#items + 1] = {
                icon = (e.kind == "BOOK") and ZC.Arrow.ICONS.BOOK or ZC.Arrow.ICONS.SECRET,
                text = string.format("%s%s|r  |cFFAAAAAA(%.1f, %.1f)|r%s", s.collected and "|cFF77DD77" or (s.carrying and "|cFF73E6D9" or "|cFFFFE8A3"), e.name, e.x, e.y,
                    s.carrying and "  |cFF73E6D9(in bags)|r" or ""),
                secretEntry = e,
                collected = s.collected,
                notes = e.notes,
                tooltipTitle = e.name or e.id,
                tooltipSub = string.format("%s — %s (%.1f, %.1f)", e.kind == "BOOK" and "Library Book" or "Secret", statusLabel, e.x or 0, e.y or 0),
            }
        end
    elseif self.clTab == "RECIPES" then
        local recipeProf = ProfessionFilterValue("recipes")
        local profNote
        if recipeProf == "all" then
            profNote = "Showing all professions."
        elseif recipeProf == "mine" then
            profNote = "Showing recipes for your professions. Change the Profession filter in Filters to list another set."
        else
            profNote = "Showing " .. recipeProf .. " recipes. Change the Profession filter in Filters to list another set."
        end
        items[#items + 1] = { text = "|cFFAAAAAA" .. profNote .. "|r", right = "" }
        for i = 1, #(scan.recipesList or {}) do
            local r = scan.recipesList[i]
            local e = r.entry
            local own = r.status or (r.known and "KNOWN" or "MISSING")
            local status = (ZC.RecipesData and ZC.RecipesData.StatusLabel and ZC.RecipesData:StatusLabel(own)) or (r.known and "[Known]" or "Unknown")
            if r.skipped and own == "MISSING" then status = "Skipped" end
            local color = r.skipped and own == "MISSING" and "|cFFAAAAAA" or ((ZC.RecipesData and ZC.RecipesData.StatusColor and ZC.RecipesData:StatusColor(own)) or (r.known and "|cFF77DD77" or "|cFFFFE8A3"))
            local mismatch = (r.professionMatch == false) and "  |cFFAAAAAA(other profession)|r" or ""
            local src = (ZC.RecipesData and ZC.RecipesData:SourceLabel(e)) or e.source or "Recipe"
            items[#items + 1] = {
                icon = ZC.Arrow.ICONS.RECIPE,
                text = string.format("%s%s %s|r  |cFFAAAAAA%s %s|r%s", color, status, e.name or e.id, e.profession or "", e.skillReq and tostring(e.skillReq) or "", mismatch),
                right = color .. status .. "|r",
                recipeEntry = e,
                known = r.known,
                status = own,
                skipped = r.skipped,
                notes = e.notes,
                tooltipTitle = e.name or e.id,
                tooltipSub = string.format("%s — %s %s | %s: %s (%.1f, %.1f)", status, e.profession or "Profession", e.skillReq and tostring(e.skillReq) or "", src, e.sourceName or "", e.x or 0, e.y or 0),
                tooltipCoords = string.format("Coords: (%.1f, %.1f)", e.x or 0, e.y or 0),
            }
        end
    elseif self.clTab == "PETS" then
        items[#items + 1] = { text = "|cFFAAAAAAZone-unique companions. Right-click a row to mark it owned.|r", right = "" }
        for i = 1, #(scan.petsList or {}) do
            local r = scan.petsList[i]
            local e = r.entry
            local own = r.status or (r.owned and "KNOWN" or "MISSING")
            local status = (ZC.PetsData and ZC.PetsData.StatusLabel and ZC.PetsData:StatusLabel(own)) or (r.owned and "[Known]" or "Missing")
            if r.skipped and own == "MISSING" then status = "Skipped" end
            local color = r.skipped and own == "MISSING" and "|cFFAAAAAA" or ((ZC.PetsData and ZC.PetsData.StatusColor and ZC.PetsData:StatusColor(own)) or (r.owned and "|cFF77DD77" or "|cFFFFE8A3"))
            local src = (ZC.PetsData and ZC.PetsData:SourceLabel(e)) or e.source or "Pet"
            items[#items + 1] = {
                icon = ZC.Arrow.ICONS.PET,
                text = string.format("%s%s %s|r  |cFFAAAAAA%s|r", color, status, e.name or e.id, src),
                right = color .. status .. "|r",
                petEntry = e,
                owned = r.owned,
                status = own,
                notes = e.notes,
                tooltipTitle = e.name or e.id,
                tooltipSub = string.format("%s — %s: %s (%.1f, %.1f)", status, src, e.sourceName or "", e.x or 0, e.y or 0),
                tooltipCoords = string.format("Coords: (%.1f, %.1f)", e.x or 0, e.y or 0),
            }
        end
    elseif self.clTab == "TRAINERS" then
        local trainerProf = ProfessionFilterValue("trainers")
        local profNote
        if trainerProf == "all" then
            profNote = "Showing all professions."
        elseif trainerProf == "mine" then
            profNote = "Showing trainers for your professions. Change the Profession filter in Filters to list another set."
        else
            profNote = "Showing " .. trainerProf .. " trainers. Change the Profession filter in Filters to list another set."
        end
        items[#items + 1] = { text = "|cFFAAAAAA" .. profNote .. "|r", right = "" }
        for i = 1, #(scan.trainersList or {}) do
            local r = scan.trainersList[i]
            local e = r.entry
            local status = r.status or "available"
            local label = status
            if status == "outgrown" then label = "Outgrown"
            elseif status == "done" then label = "Done"
            elseif status == "untrained" then label = "Need profession"
            elseif r.skipped then label = "Skipped"
            else label = "Available" end
            local color = (status == "done" or status == "outgrown") and "|cFF77DD77" or (r.skipped and "|cFFAAAAAA" or "|cFFFFE8A3")
            items[#items + 1] = {
                icon = ZC.Arrow.ICONS.TRAINER,
                text = string.format("%s%s|r  |cFFAAAAAA%s|r", color, e.name or e.id, e.tier or e.profession or ""),
                right = color .. label .. "|r",
                trainerEntry = e,
                notes = e.notes,
                tooltipTitle = e.name or e.id,
                tooltipSub = string.format("%s | %s | skill %s (%.1f, %.1f)", e.tier or "Trainer", e.profession or "", tostring(e.skillReq or 1), e.x or 0, e.y or 0),
                tooltipCoords = string.format("Coords: (%.1f, %.1f)", e.x or 0, e.y or 0),
            }
        end
    elseif self.clTab == "FLIGHTS" then
        local fps = scan.flightPoints or {}
        if #fps > 0 and ZC.Flights and not ZC.Flights:HasScanned() then
            items[#items + 1] = { text = "|cFFAAAAAAOpen any Flight Master once so ZoneClearer can read your unlocked flight paths.|r", right = "" }
        end
        for i = 1, #fps do
            local fp = fps[i]
            items[#items + 1] = {
                icon = ZC.Arrow.ICONS.FLIGHT,
                text = string.format("%s%s|r  |cFFAAAAAA(%s, %.1f, %.1f)|r", fp.known and "|cFF77DD77" or "|cFFFFE8A3",
                    fp.hubName or fp.npcName or "Flight Master", fp.npcName or "Flight Master", fp.x or 0, fp.y or 0),
                right = fp.known and "|cFF77DD77Unlocked|r" or "|cFFFFAA33Not yet|r",
                tooltipTitle = fp.hubName or fp.npcName or "Flight Master",
                tooltipSub = string.format("%s (%.1f, %.1f) — %s", fp.npcName or "Flight Master", fp.x or 0, fp.y or 0, fp.known and "Unlocked" or "Not yet discovered"),
            }
        end
    elseif self.clTab == "HIDDEN" then
        for i = 1, #(scan.hiddenQuests or {}) do
            local q = scan.hiddenQuests[i]
            items[#items + 1] = {
                text = string.format("[%d] %s", q.level or 0, q.name or "Quest"),
                right = q.reason or "hidden",
                tooltipTitle = q.name or "Quest",
                tooltipSub = q.reason or "Hidden",
            }
        end
    elseif self.clTab == "OUTBOUND" then
        for i = 1, #(scan.outboundStops or {}) do
            local ob = scan.outboundStops[i]
            items[#items + 1] = {
                icon = ZC.Arrow.ICONS[ob.kind] or ZC.Arrow.ICONS.PICKUP,
                text = (ob.name or "Quest"),
                right = ob.destZoneName and ("|cFFFFAA33-> " .. ob.destZoneName .. "|r") or "",
                outboundStop = ob,
                notes = ob.notes,
                tooltipTitle = ob.name or "Quest",
                tooltipSub = ob.sublabel or (ob.destZoneName and ("Destination: " .. ob.destZoneName) or nil),
                tooltipCoords = (type(ob.x) == "number" and type(ob.y) == "number")
                    and string.format("Coords: (%.1f, %.1f)%s", ob.x, ob.y, ob.destZoneName and (" in " .. ob.destZoneName) or "") or nil,
            }
        end
    end

    if #items == 0 then
        items[1] = { text = "|cFFAAAAAA(No entries in this tab for " .. (scan.zoneName or "this zone") .. ")|r", right = "" }
    end

    local y = 0
    for i = 1, #items do
        local it = items[i]
        local row = self.clRows[i]
        if not row then
            row = CreateFrame("Frame", nil, self.clContent)
            row:SetHeight(22)
            row:EnableMouse(true)
            local icon = row:CreateTexture(nil, "ARTWORK")
            icon:SetSize(16, 16)
            icon:SetPoint("LEFT", row, "LEFT", 2, 0)
            row.icon = icon

            local btn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
            btn:SetSize(UI:ChecklistActionWidth(), 18)
            btn:SetPoint("RIGHT", row, "RIGHT", -2, 0)
            row.actionBtn = btn

            local right = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            right:SetPoint("RIGHT", row, "RIGHT", -4, 0)
            right:SetJustifyH("RIGHT")
            right:SetWidth(72)
            right:SetWordWrap(false)
            if right.SetMaxLines then right:SetMaxLines(1) end
            row.right = right

            local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            text:SetPoint("LEFT", icon, "RIGHT", 6, 0)
            text:SetPoint("RIGHT", btn, "LEFT", -6, 0)
            text:SetJustifyH("LEFT")
            text:SetWordWrap(false)
            if text.SetMaxLines then text:SetMaxLines(1) end
            row.text = text

            if row.RegisterForClicks then row:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
            row:SetScript("OnMouseUp", function(selfRow, button)
                local item = selfRow.item
                if not item then return end
                if item.recipeEntry then
                    local e = item.recipeEntry
                    if button == "RightButton" then
                        if ZC.ToggleRecipeKnown then ZC:ToggleRecipeKnown(e) end
                    elseif ZC.RecipesData and ZC.PinStop then
                        ZC:PinStop(ZC.RecipesData:BuildStop(e, e.mapID))
                    end
                elseif item.petEntry then
                    local e = item.petEntry
                    if button == "RightButton" then
                        if ZC.TogglePetOwned then ZC:TogglePetOwned(e) end
                    elseif ZC.PetsData and ZC.PinStop then
                        ZC:PinStop(ZC.PetsData:BuildStop(e, e.mapID))
                    end
                elseif item.trainerEntry then
                    local e = item.trainerEntry
                    if button == "RightButton" then
                        if ZC.ToggleTrainerDone then ZC:ToggleTrainerDone(e) end
                    elseif ZC.TrainersData and ZC.PinStop then
                        ZC:PinStop(ZC.TrainersData:BuildStop(e, e.mapID))
                    end
                end
            end)

            row:SetScript("OnEnter", function(selfRow)
                local item = selfRow.item
                if not item or not item.tooltipTitle then return end
                GameTooltip:SetOwner(selfRow, "ANCHOR_LEFT")
                GameTooltip:AddLine(item.tooltipTitle, 1, 0.82, 0)
                if item.tooltipSub and item.tooltipSub ~= "" then
                    GameTooltip:AddLine(item.tooltipSub, 0.9, 0.9, 0.9, true)
                end
                if item.questID and item.questStatus ~= "TURNIN" and ZC.SpawnInfo and ZC.SpawnInfo.LinesForQuest then
                    local mapID = ZoneClearerDB and ZoneClearerDB.targetMapID
                    local spawnLines = ZC.SpawnInfo:LinesForQuest(item.questID, mapID)
                    if spawnLines then ZC.SpawnInfo:AddToTooltip(spawnLines) end
                end
                if item.notes and item.notes ~= "" then
                    GameTooltip:AddLine(item.notes, 0.78, 0.88, 1.0, true)
                end
                if item.tooltipCoords and item.tooltipCoords ~= "" then
                    GameTooltip:AddLine(item.tooltipCoords, 0.7, 0.7, 0.7)
                end
                GameTooltip:Show()
            end)
            row:SetScript("OnLeave", function() GameTooltip:Hide() end)

            self.clRows[i] = row
        end

        row.item = it
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", self.clContent, "TOPLEFT", 0, -y)
        row:SetPoint("RIGHT", self.clContent, "RIGHT", 0, 0)
        row:SetHeight(22)
        if row.actionBtn then
            row.actionBtn:SetWidth(UI:ChecklistActionWidth())
        end
        if it.icon then
            row.icon:SetTexture(it.icon)
            row.icon:Show()
        else
            row.icon:Hide()
        end
        row.text:SetText(it.text or "")

        if it.secretEntry then
            row.right:Hide()
            row.actionBtn:Show()
            row.actionBtn:SetText(it.collected and "Found" or "Mark Found")
            row.actionBtn:SetScript("OnClick", function()
                ZC:ToggleSecretCollected(it.secretEntry)
            end)
        elseif it.recipeEntry then
            row.right:Hide()
            row.actionBtn:Show()
            local recipeBtn = "Mark Known"
            if it.status == "KNOWN" or (it.known and not it.status) then recipeBtn = "Known"
            elseif it.status == "BAG" then recipeBtn = "In Bag"
            elseif it.status == "BANK" then recipeBtn = "In Bank" end
            row.actionBtn:SetText(recipeBtn)
            row.actionBtn:SetScript("OnClick", function()
                if ZC.ToggleRecipeKnown then ZC:ToggleRecipeKnown(it.recipeEntry) end
            end)
        elseif it.petEntry then
            row.right:Hide()
            row.actionBtn:Show()
            local petBtn = "Mark Owned"
            if it.status == "KNOWN" or (it.owned and not it.status) then petBtn = "Known"
            elseif it.status == "BAG" then petBtn = "In Bag"
            elseif it.status == "BANK" then petBtn = "In Bank" end
            row.actionBtn:SetText(petBtn)
            row.actionBtn:SetScript("OnClick", function()
                if ZC.TogglePetOwned then ZC:TogglePetOwned(it.petEntry) end
            end)
        elseif it.trainerEntry then
            row.right:Hide()
            row.actionBtn:Show()
            row.actionBtn:SetText("Mark Done")
            row.actionBtn:SetScript("OnClick", function()
                if ZC.ToggleTrainerDone then ZC:ToggleTrainerDone(it.trainerEntry) end
            end)
        elseif it.skipQuestID then
            row.right:Hide()
            row.actionBtn:Show()
            row.actionBtn:SetText("Skip")
            row.actionBtn:SetScript("OnClick", function()
                if ZC.SkipQuestStops then
                    ZC:SkipQuestStops(it.skipQuestID, it.skipQuestName)
                end
            end)
        elseif it.outboundStop then
            row.right:Hide()
            row.actionBtn:Show()
            local isPinned = (ZC.pinnedStopID == it.outboundStop.id)
            row.actionBtn:SetText(isPinned and "Unpin" or "Pin Arrow")
            row.actionBtn:SetScript("OnClick", function()
                ZC:PinStop(it.outboundStop)
                UI:PopulateChecklist(ZC.lastScan)
            end)
        else
            row.actionBtn:Hide()
            row.right:Show()
            row.right:SetText(it.right or "")
        end
        if row.text then
            row.text:ClearAllPoints()
            row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
            if row.actionBtn and row.actionBtn.IsShown and row.actionBtn:IsShown() then
                row.text:SetPoint("RIGHT", row.actionBtn, "LEFT", -6, 0)
            elseif row.right then
                row.text:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
            else
                row.text:SetPoint("RIGHT", row, "RIGHT", -4, 0)
            end
        end
        Ellipsize(row.text)

        row:Show()
        y = y + 23
    end
    self.clContent:SetHeight(math.max(y + 10, 100))
end


--------------------------------------------------------------------------------
-- v1.2.0 Diagnostics / Bug Report (also /zc bug)
--------------------------------------------------------------------------------
function UI:BuildDiagnosticsText(opts)
    opts = opts or {}
    local lines = {}
    local function add(s) lines[#lines + 1] = s end
    local ver = (ZC.GetAddonVersion and ZC:GetAddonVersion()) or "?"
    add("ZoneClearer v" .. tostring(ver))
    if ZC.ApiHealthLine then add(ZC:ApiHealthLine()) end
    if ZC.Sync and ZC.Sync.DesyncText then
        local desync = ZC.Sync.DesyncText()
        if desync then add(desync) end
    end
    local wowVer, wowBuild = "?", "?"
    if GetBuildInfo then
        local v, _, _, b = GetBuildInfo()
        wowVer, wowBuild = tostring(v or "?"), tostring(b or "?")
    end
    add("WoW: " .. wowVer .. " (build " .. wowBuild .. ")")
    local race = UnitRace and UnitRace("player") or "?"
    local class = UnitClass and UnitClass("player") or "?"
    local level = UnitLevel and UnitLevel("player") or "?"
    local faction = UnitFactionGroup and UnitFactionGroup("player") or "?"
    if opts.anonymous then
        add(string.format("Player: %s %s, level %s, %s", tostring(race), tostring(class), tostring(level), tostring(faction)))
    else
        add(string.format("Player: %s %s %s, level %s, %s", tostring(race), tostring(UnitName and UnitName("player") or ""), tostring(class), tostring(level), tostring(faction)))
    end

    local QD = ZC.QuestData
    local mapID, px, py = QD:GetPlayerMapAndPos()
    local zoneName = mapID and QD:GetZoneName(mapID) or (GetZoneText and GetZoneText()) or "?"
    local coord = (px and py) and string.format("%.1f, %.1f", px, py) or "n/a"
    add(string.format("Zone: %s  mapID %s  coords %s", tostring(zoneName), tostring(mapID), coord))
    local target = ZoneClearerDB and ZoneClearerDB.targetMapID
    add(string.format("Target zone: %s (mapID %s)", target and QD:GetZoneName(target) or "none", tostring(target)))

    local scan = ZC.lastScan
    local si = scan and scan.slotInfo
    if si then
        add(string.format("Quest log: %d/%d", si.current or 0, si.max or 0))
    else
        add("Quest log: n/a")
    end
    if scan and scan.stats then
        add(string.format("Quests completed/total: %d/%d", scan.stats.questsDone or 0, scan.stats.questsTotal or 0))
        add(string.format("Books & Secrets: %d/%d", scan.stats.secretsDone or 0, scan.stats.secretsTotal or 0))
        add(string.format("Recipes: %d/%d known", scan.stats.recipesDone or 0, scan.stats.recipesTotal or 0))
        add(string.format("Pets: %d/%d owned", scan.stats.petsDone or 0, scan.stats.petsTotal or 0))
        add(string.format("Trainers: %d/%d done", scan.stats.trainersDone or 0, scan.stats.trainersTotal or 0))
        add(string.format("Flight points: %d/%d unlocked", scan.stats.flightsDone or 0, scan.stats.flightsTotal or 0))
    end
    local skipped = 0
    if ZoneClearerDB and ZoneClearerDB.ignoredStops then
        for _ in pairs(ZoneClearerDB.ignoredStops) do skipped = skipped + 1 end
    end
    add("Skipped stops: " .. skipped)
    local scanned = ZC.Flights and ZC.Flights:HasScanned()
    add("Flight master sync: " .. (scanned and "scanned" or "not scanned (open a flight master)"))
    add("Flight Points routing: " .. ((ZoneClearerDB and ZoneClearerDB.includeFlights ~= false) and "on" or "off"))
    add("Quests routing: " .. ((ZoneClearerDB and ZoneClearerDB.includeQuests ~= false) and "on" or "off"))
    add("Zone-Unique Recipes: " .. ((ZoneClearerDB and ZoneClearerDB.includeRecipes ~= false) and "on" or "off"))
    add("Companions / Pets: " .. ((ZoneClearerDB and ZoneClearerDB.includePets ~= false) and "on" or "off"))
    add("Profession Trainers routing: " .. ((ZoneClearerDB and ZoneClearerDB.includeTrainers == true) and "on" or "off"))
    add(string.format("Recipe sources: vendor %s, drops %s, quests %s, profession %s",
        (ZoneClearerDB and ZoneClearerDB.recipesVendor ~= false) and "on" or "off",
        (ZoneClearerDB and ZoneClearerDB.recipesDrops ~= false) and "on" or "off",
        (ZoneClearerDB and ZoneClearerDB.recipesQuests ~= false) and "on" or "off",
        ProfessionFilterLabel(ProfessionFilterValue("recipes"))))
    add("Trainer profession: " .. ProfessionFilterLabel(ProfessionFilterValue("trainers")))
    if ZC.RecipesData then
        local profs = {}
        for name in pairs(ZC.RecipesData.PROFESSIONS) do
            local has = ZC.RecipesData:PlayerHasProfession(name)
            if has then profs[#profs + 1] = name end
        end
        table.sort(profs)
        add("Learned professions: " .. (#profs > 0 and table.concat(profs, ", ") or "none detected"))
    end

    local syncOn = ZoneClearerDB and ZoneClearerDB.syncGroup == true
    add("Sync Group: " .. (syncOn and "ON" or "OFF"))
    if ZC.Sync then
        local peers = {}
        for name, p in pairs(ZC.Sync.peers or {}) do
            peers[#peers + 1] = string.format("%s(zone %s, lvl %s)", name, tostring(p.zone), tostring(p.level))
        end
        table.sort(peers)
        add("Sync peers: " .. (#peers > 0 and table.concat(peers, ", ") or "none"))
        add("In party (not raid): " .. (ZC.Sync.InPartyNotRaid() and "yes" or "no"))
        local st = ZC.Sync.stats or {}
        add(string.format("Sync TX/RX: %d/%d  send failures: %d  retries: %d  own echoes ignored: %d  registered: %s", st.tx or 0, st.rx or 0, st.txFail or 0, st.retries or 0, st.rxSelf or 0, tostring(ZC.Sync.registered)))
        -- Escape '|' so packet tags like |R are shown literally instead of being
        -- parsed as a color-reset code by the EditBox.
        local function esc(v) return (tostring(v or "-"):gsub("|", "||")) end
        add("Last TX: " .. esc(st.lastTx))
        add("Last RX: " .. esc(st.lastRx) .. " from " .. tostring(st.lastRxFrom or "-"))
        add("Last sync error: " .. tostring(st.lastError or "none"))
        add("Queued outgoing: " .. tostring(#(ZC.Sync.queue or {})) .. "  channel: " .. tostring(ZC.Sync.Channel and ZC.Sync.Channel() or "?"))
        if ZC.Sync.leaderRoute then
            add("Leader route from " .. tostring(ZC.Sync.leaderRoute.from) .. ": " .. table.concat(ZC.Sync.leaderRoute.keys or {}, ", "))
        end
        if ZC.partyRouteLeader then add("Route leader: " .. tostring(ZC.partyRouteLeader)) end
    end
    if scan and scan.partyStatus then
        add("Party status: " .. tostring(scan.partyStatus):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    end
    add("QuestieDB: " .. (QD:IsQuestieDBReady() and "ready" or "NOT ready"))
    local suppressedN = 0
    if ZoneClearerDB and ZoneClearerDB.suppressedQuests then
        for _ in pairs(ZoneClearerDB.suppressedQuests) do suppressedN = suppressedN + 1 end
    end
    add("Auto-suppressed quests: " .. suppressedN)
    add("Map trail: " .. ((ZoneClearerDB and ZoneClearerDB.showTrail ~= false) and "on" or "off"))
    if ZC.Markers and ZC.Markers.DiagLines then
        local okM, linesM = pcall(ZC.Markers.DiagLines, ZC.Markers)
        if okM and type(linesM) == "table" then
            for i = 1, #linesM do add(linesM[i]) end
        end
    end
    if ZC.Trail and ZC.Trail.DiagStatus then
        local ok, status = pcall(ZC.Trail.DiagStatus, ZC.Trail)
        if ok and type(status) == "string" then add(status) end
    end
    add("Nav data: " .. ((ZC.Pathfinder and ZC.Pathfinder.HasNavData and ZC.Pathfinder:HasNavData()) and "loaded" or "not installed (straight-line fallback)"))
    if ZC.Pathfinder then
        local search = ZC.Pathfinder.lastSearch
        if search then
            add(string.format("Nav search: %s, nodes %s, fallback %s", tostring(search.status or "?"), tostring(search.expanded or 0), search.fallback and "yes" or "no"))
            add("Layered search: " .. ((search.layered and "yes") or "no"))
            if type(search.roadShare) == "number" then
                add(string.format("Trail on road: %d%%", math.floor(search.roadShare * 100 + 0.5)))
            end
        end
        if ZC.Pathfinder.lastFallbackReason then
            add("Trail fallback: " .. tostring(ZC.Pathfinder.lastFallbackReason))
        end
    end
    if ZC.HunterSupplies and ZC.HunterSupplies.DiagLines then
        local okH, linesH = pcall(ZC.HunterSupplies.DiagLines, ZC.HunterSupplies)
        if okH and type(linesH) == "table" then
            for i = 1, #linesH do add(linesH[i]) end
        end
    end
    add("Party objective progress: " .. ((ZoneClearerDB and ZoneClearerDB.showPeerProgress ~= false) and "on" or "off"))
    add("Turn-in batching: on")
    if ZC.ZoneRep and ZC.ZoneRep.DiagLines then
        local okR, linesR = pcall(ZC.ZoneRep.DiagLines, ZC.ZoneRep)
        if okR and type(linesR) == "table" then
            for i = 1, #linesR do add(linesR[i]) end
        end
    end
    add("Credits: Shortest Path Forever (cjber) nav/road data; QuestieDB quest data; CMaNGOS classic-db respawn estimates")
    if not opts.anonymous and ZC.BugReport and ZC.BugReport.HintLine then
        local hint = ZC.BugReport:HintLine()
        if hint then add(hint) end
    end
    add("")
    add("Recent log:")
    local log = ZC.debugLog or {}
    if #log == 0 then
        add("  (empty)")
    else
        for i = 1, #log do add("  " .. (tostring(log[i]):gsub("|", "||"))) end
    end
    return table.concat(lines, "\n")
end

function UI:CreateDiagnostics()
    if self.diagnostics then return self.diagnostics end
    local f = CreateFrame("Frame", "ZoneClearerDiagnosticsFrame", UIParent, "BackdropTemplate")
    f:SetSize(460, 420)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetClampedToScreen(true)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
        tile = true, tileSize = 32, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    f:SetBackdropColor(0.08, 0.06, 0.04, 0.96)
    f:SetScript("OnDragStart", function(sf) sf:StartMoving() end)
    f:SetScript("OnDragStop", function(sf) sf:StopMovingOrSizing() end)
    RegisterSpecialFrame("ZoneClearerDiagnosticsFrame")

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)

    local hdr = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    hdr:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -14)
    hdr:SetText("ZoneClearer Diagnostics")

    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 0, -4)
    hint:SetText("|cFFAAAAAAPress Ctrl+A then Ctrl+C to copy this report.|r")

    local scroll = CreateFrame("ScrollFrame", "ZoneClearerDiagnosticsScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -58)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -36, 44)

    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject("GameFontHighlightSmall")
    edit:SetWidth(390)
    edit:SetScript("OnEscapePressed", function(selfEdit) selfEdit:ClearFocus(); f:Hide() end)
    scroll:SetScrollChild(edit)
    self.diagEdit = edit

    local close = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    close:SetSize(90, 22)
    close:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 14)
    close:SetText("Close")
    close:SetScript("OnClick", function() f:Hide() end)

    f:Hide()
    self.diagnostics = f
    return f
end

UI.OVERVIEW_COLS = {
    { key = "quests", label = "Quests", icon = "Interface\\GossipFrame\\AvailableQuestIcon", tip = "Quests still left in this zone." },
    { key = "books", label = "Books", icon = "Interface\\Icons\\INV_Misc_Book_09", tip = "Library books and secrets still left in this zone." },
    { key = "recipes", label = "Recipes", icon = "Interface\\Icons\\INV_Scroll_03", tip = "Zone recipes still left to collect." },
    { key = "pets", label = "Pets", icon = "Interface\\Icons\\INV_Box_PetCarrier_01", tip = "Zone companions still left to collect." },
}

function UI:OverviewCache(mapID)
    local cache = ZoneClearerDB and ZoneClearerDB.zoneOverview or {}
    return cache[mapID] or cache[tostring(mapID)]
end

function UI:OverviewLeft(row)
    if not row then return nil end
    return (row.questsLeft or 0) + (row.booksLeft or 0) + (row.recipesLeft or 0) + (row.petsLeft or 0)
end

function UI:OverviewHasTotals(row)
    if not row then return false end
    return type(row.questsTotal) == "number" and type(row.questsDone) == "number"
        and type(row.booksTotal) == "number" and type(row.booksDone) == "number"
        and type(row.recipesTotal) == "number" and type(row.recipesDone) == "number"
        and type(row.petsTotal) == "number" and type(row.petsDone) == "number"
end

function UI:OverviewProgress(row)
    if not self:OverviewHasTotals(row) then return nil end
    local done = (row.questsDone or 0) + (row.booksDone or 0) + (row.recipesDone or 0) + (row.petsDone or 0)
    local total = (row.questsTotal or 0) + (row.booksTotal or 0) + (row.recipesTotal or 0) + (row.petsTotal or 0)
    if total <= 0 then return nil end
    return done, total
end

function UI:OverviewIsCleared(row)
    return row ~= nil and self:OverviewLeft(row) == 0
end

-- A scanned zone with real totals, all zero, has nothing for this character.
-- Older cached rows without totals keep the earlier Cleared label until rescanned.
function UI:OverviewNothingHere(row)
    if not self:OverviewHasTotals(row) then return false end
    local total = (row.questsTotal or 0) + (row.booksTotal or 0) + (row.recipesTotal or 0) + (row.petsTotal or 0)
    return total <= 0
end

-- Count columns are 36 wide and sit on the row's right edge. The header icon
-- is 18 wide, so its right edge is 9 px left of the count's right edge when
-- both share that same right edge.
UI.OVERVIEW_COUNT_RIGHT = 64
UI.OVERVIEW_COL_GAP = 40
UI.OVERVIEW_COUNT_WIDTH = 36
UI.OVERVIEW_ICON_SIZE = 18

function UI:OverviewCountRight(index, count)
    count = count or #self.OVERVIEW_COLS
    return -(self.OVERVIEW_COUNT_RIGHT + (count - index) * self.OVERVIEW_COL_GAP)
end

function UI:OverviewHeaderRight(index, count)
    local countRight = self:OverviewCountRight(index, count)
    local countCenter = countRight - (self.OVERVIEW_COUNT_WIDTH / 2)
    return countCenter + (self.OVERVIEW_ICON_SIZE / 2)
end

function UI:OverviewCountText(n)
    if type(n) ~= "number" or n <= 0 then
        return "|cFF777777-|r"
    end
    return tostring(n)
end

function UI:OverviewAltLines(mapID, zoneName)
    local chars = ZoneClearerAccount and ZoneClearerAccount.chars
    if type(chars) ~= "table" then return {} end
    local lines = {}
    local names = {}
    for name in pairs(chars) do names[#names + 1] = name end
    table.sort(names)
    local me = UnitName and UnitName("player")
    for i = 1, #names do
        local name = names[i]
        local row = chars[name]
        if name ~= me and row and (row.mapID == mapID or row.zone == zoneName) then
            lines[#lines + 1] = string.format("%s: %d quests, %d books left", name, row.questsLeft or 0, row.booksLeft or 0)
        end
    end
    return lines
end

function UI:BuildOverviewEntries()
    local zones = ZC.QuestData and ZC.QuestData.FOREVER_ZONES or {}
    local sortMode = (ZoneClearerDB and ZoneClearerDB.overviewSort) or "name"
    local hideCleared = ZoneClearerDB and ZoneClearerDB.overviewHideCleared == true
    local groups, order = {}, {}
    for i = 1, #zones do
        local z = zones[i]
        local continent = z.continent or "Other"
        if not groups[continent] then
            groups[continent] = {}
            order[#order + 1] = continent
        end
        local cache = self:OverviewCache(z.mapID)
        local cleared = self:OverviewIsCleared(cache)
        if not (hideCleared and cleared) then
            groups[continent][#groups[continent] + 1] = { zone = z, cache = cache, left = self:OverviewLeft(cache) or 9999 }
        end
    end
    local entries = {}
    for i = 1, #order do
        local continent = order[i]
        local list = groups[continent]
        table.sort(list, function(a, b)
            if sortMode == "left" and a.left ~= b.left then return a.left > b.left end
            return tostring(a.zone.name) < tostring(b.zone.name)
        end)
        if #list > 0 then
            entries[#entries + 1] = { kind = "header", name = continent }
            for j = 1, #list do
                entries[#entries + 1] = { kind = "zone", zone = list[j].zone, cache = list[j].cache }
            end
        end
    end
    return entries
end

function UI:EnsureOverviewRow(index)
    self.ovRows = self.ovRows or {}
    local row = self.ovRows[index]
    if row then return row end
    row = CreateFrame("Button", nil, self.ovContent)
    row:SetHeight(22)
    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(row)
    bg:SetColorTexture(0.18, 0.14, 0.08, 0.15)
    row.bg = bg
    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(row)
    hl:SetColorTexture(0.85, 0.68, 0.22, 0.18)
    row.hl = hl
    local name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    name:SetPoint("LEFT", row, "LEFT", 6, 0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    if name.SetMaxLines then name:SetMaxLines(1) end
    row.name = name
    row.counts = {}
    for i = 1, #self.OVERVIEW_COLS do
        local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetJustifyH("CENTER")
        fs:SetWidth(36)
        row.counts[i] = fs
    end
    local check = row:CreateTexture(nil, "ARTWORK")
    check:SetSize(12, 12)
    check:SetPoint("LEFT", row, "LEFT", 4, 0)
    check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    check:Hide()
    row.check = check
    local bar = CreateFrame("StatusBar", nil, row)
    bar:SetSize(54, 8)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(0.22, 0.65, 0.26, 0.92)
    bar:SetMinMaxValues(0, 1)
    bar:Hide()
    row.bar = bar
    row:SetScript("OnClick", function(selfRow)
        if selfRow.mapID and ZC.SetTargetZone then
            ZC:SetTargetZone(selfRow.mapID)
            UI:PopulateOverview()
        end
    end)
    row:SetScript("OnEnter", function(selfRow)
        if not selfRow.zone or not GameTooltip then return end
        GameTooltip:SetOwner(selfRow, "ANCHOR_RIGHT")
        GameTooltip:AddLine(selfRow.zone.name, 1, 0.82, 0)
        local cache = selfRow.cache
        if not cache then
            GameTooltip:AddLine("Not scanned yet.", 0.9, 0.9, 0.9, true)
        else
            GameTooltip:AddLine(string.format("Quests left: %d", cache.questsLeft or 0), 0.95, 0.92, 0.82)
            GameTooltip:AddLine(string.format("Books left: %d", cache.booksLeft or 0), 0.95, 0.92, 0.82)
            GameTooltip:AddLine(string.format("Recipes left: %d", cache.recipesLeft or 0), 0.95, 0.92, 0.82)
            GameTooltip:AddLine(string.format("Pets left: %d", cache.petsLeft or 0), 0.95, 0.92, 0.82)
            if type(cache.trainersLeft) == "number" then
                GameTooltip:AddLine(string.format("Trainers still listed: %d", cache.trainersLeft), 0.75, 0.75, 0.75)
            end
            if cache.stale then
                GameTooltip:AddLine("These counts may be out of date.", 1, 0.82, 0.35, true)
            end
            local done, total = UI:OverviewProgress(cache)
            if done and total then
                GameTooltip:AddLine(string.format("Progress: %d / %d", done, total), 0.7, 0.85, 0.7)
            end
        end
        local alts = UI:OverviewAltLines(selfRow.zone.mapID, selfRow.zone.name)
        for i = 1, #alts do
            GameTooltip:AddLine(alts[i], 0.55, 0.75, 1.0)
        end
        GameTooltip:AddLine("Click to set this as the active zone.", 0.65, 0.85, 1.0, true)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    self.ovRows[index] = row
    return row
end

function UI:FitOverviewWidth()
    local f = self.overview
    if not f or not self.ovContent then return end
    local width = (f.GetWidth and f:GetWidth()) or 560
    if width < 520 and f.SetWidth then
        f:SetWidth(520)
        width = 520
    end
    local contentW = math.max(200, width - 56)
    self.ovContent:SetWidth(contentW)
    if self.ovColBar then self.ovColBar:SetWidth(contentW) end
end

function UI:CreateOverview()
    if self.overview then return self.overview end
    local f = CreateFrame("Frame", "ZoneClearerOverviewFrame", UIParent, "BackdropTemplate")
    f:SetSize(560, 480)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetClampedToScreen(true)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
        tile = true, tileSize = 32, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    f:SetBackdropColor(0.08, 0.06, 0.04, 0.96)
    f:SetScript("OnDragStart", function(sf) sf:StartMoving() end)
    f:SetScript("OnDragStop", function(sf)
        sf:StopMovingOrSizing()
        if ZC.Polish and ZC.Polish.SaveFrame then ZC.Polish:SaveFrame(sf, "overviewPos") end
    end)
    RegisterSpecialFrame("ZoneClearerOverviewFrame")
    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
    local hdr = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    hdr:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -14)
    hdr:SetText("World Overview")
    self.ovHeader = hdr

    local nameSort = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    nameSort:SetSize(72, 20)
    nameSort:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 0, -8)
    nameSort:SetText("Name")
    nameSort:SetScript("OnClick", function()
        ZoneClearerDB.overviewSort = "name"
        UI:PopulateOverview()
    end)
    self.ovSortName = nameSort
    UI:FitButtonToLabel(nameSort, 8, 64)

    local leftSort = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    leftSort:SetSize(88, 20)
    leftSort:SetPoint("LEFT", nameSort, "RIGHT", 4, 0)
    leftSort:SetText("Most left")
    leftSort:SetScript("OnClick", function()
        ZoneClearerDB.overviewSort = "left"
        UI:PopulateOverview()
    end)
    self.ovSortLeft = leftSort
    UI:FitButtonToLabel(leftSort, 8, 80)

    local hide = CreateCompactCheck(f, "Hide cleared", "Hide zones that have been scanned and have nothing left.", function(v)
        ZoneClearerDB.overviewHideCleared = v and true or false
        UI:PopulateOverview()
    end)
    hide:SetPoint("LEFT", leftSort, "RIGHT", 10, 0)
    self.ovHideCleared = hide

    local zoneHead = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    zoneHead:SetPoint("TOPLEFT", nameSort, "BOTTOMLEFT", 6, -10)
    zoneHead:SetText("Zone")
    self.ovZoneHead = zoneHead

    self.ovColHeads = {}
    for i = 1, #self.OVERVIEW_COLS do
        local col = self.OVERVIEW_COLS[i]
        local btn = CreateFrame("Button", nil, f)
        btn:SetSize(18, 18)
        local tex = btn:CreateTexture(nil, "ARTWORK")
        tex:SetAllPoints(btn)
        tex:SetTexture(col.icon)
        btn.icon = tex
        btn:SetScript("OnEnter", function(selfBtn)
            GameTooltip:SetOwner(selfBtn, "ANCHOR_TOP")
            GameTooltip:AddLine(col.label, 1, 0.82, 0)
            GameTooltip:AddLine(col.tip, 0.9, 0.9, 0.9, true)
            GameTooltip:Show()
        end)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        self.ovColHeads[i] = btn
    end

    local scroll = CreateFrame("ScrollFrame", "ZoneClearerOverviewScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", zoneHead, "BOTTOMLEFT", -6, -6)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -32, 14)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(500, 1)
    scroll:SetScrollChild(content)
    self.ovScroll = scroll
    self.ovContent = content
    -- Header icons sit on this bar. It matches the scrolling list's width and
    -- right edge, and it does not move when the list scrolls.
    local colBar = CreateFrame("Frame", nil, f)
    colBar:SetHeight(18)
    colBar:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 22)
    self.ovColBar = colBar
    self.ovRows = {}

    f:Hide()
    self.overview = f
    if f.SetScript then
        f:SetScript("OnSizeChanged", function()
            if UI._fittingOverview then return end
            UI._fittingOverview = true
            UI:FitOverviewWidth()
            UI:PopulateOverview()
            UI._fittingOverview = false
        end)
    end
    if ZC.Polish and ZC.Polish.ApplyChrome then ZC.Polish:ApplyChrome() end
    return f
end

function UI:PopulateOverview()
    self:CreateOverview()
    self:FitOverviewWidth()
    if self.ovHideCleared and self.ovHideCleared.SetChecked then
        self.ovHideCleared:SetChecked(ZoneClearerDB and ZoneClearerDB.overviewHideCleared == true)
    end
    if self.ovZoneHead then
        self.ovZoneHead:ClearAllPoints()
        self.ovZoneHead:SetPoint("TOPLEFT", self.ovSortName, "BOTTOMLEFT", 6, -10)
    end
    for i = 1, #self.ovColHeads do
        local btn = self.ovColHeads[i]
        btn:ClearAllPoints()
        -- One anchor, on a bar that does not scroll. The bar's right edge
        -- matches the count columns, so the icon stays centered over them.
        local center = self:OverviewHeaderRight(i) - (self.OVERVIEW_ICON_SIZE / 2)
        btn:SetPoint("CENTER", self.ovColBar, "RIGHT", center, 0)
    end

    local entries = self:BuildOverviewEntries()
    local current = ZoneClearerDB and ZoneClearerDB.targetMapID
    local y = 0
    for i = 1, #entries do
        local entry = entries[i]
        local row = self:EnsureOverviewRow(i)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", self.ovContent, "TOPLEFT", 0, -y)
        row:SetPoint("RIGHT", self.ovContent, "RIGHT", 0, 0)
        row.zone = entry.zone
        row.cache = entry.cache
        row.mapID = entry.zone and entry.zone.mapID or nil
        if entry.kind == "header" then
            row.name:ClearAllPoints()
            row.name:SetPoint("LEFT", row, "LEFT", 6, 0)
            row.name:SetPoint("RIGHT", row, "RIGHT", -8, 0)
            row.name:SetText("|cFFFFD100" .. entry.name .. "|r")
            if row.check then row.check:Hide() end
            for c = 1, #row.counts do row.counts[c]:Hide() end
            row.bar:Hide()
            row.bg:SetColorTexture(0.12, 0.10, 0.06, 0.35)
            if row.EnableMouse then row:EnableMouse(false) end
        else
            if row.EnableMouse then row:EnableMouse(true) end
            local cache = entry.cache
            local staleMark = (cache and cache.stale) and " |cFFAA8844*|r" or ""
            if not cache then
                if row.check then row.check:Hide() end
                row.name:SetText(entry.zone.name .. "  |cFF888888Not scanned yet|r")
                for c = 1, #row.counts do
                    row.counts[c]:SetText("")
                    row.counts[c]:Hide()
                end
                row.bar:Hide()
            else
                local cleared = self:OverviewIsCleared(cache)
                local nothing = self:OverviewNothingHere(cache)
                if nothing then
                    if row.check then row.check:Hide() end
                    row.name:SetText(entry.zone.name .. "  |cFF888888Nothing here for you|r" .. staleMark)
                elseif cleared then
                    if row.check then row.check:Show() end
                    row.name:SetText(entry.zone.name .. "  |cFF40EE55Cleared|r" .. staleMark)
                else
                    if row.check then row.check:Hide() end
                    row.name:SetText(entry.zone.name .. staleMark)
                end
                local lefts = { cache.questsLeft, cache.booksLeft, cache.recipesLeft, cache.petsLeft }
                for c = 1, #row.counts do
                    row.counts[c]:ClearAllPoints()
                    row.counts[c]:SetPoint("RIGHT", row, "RIGHT", self:OverviewCountRight(c, #row.counts), 0)
                    row.counts[c]:SetText(self:OverviewCountText(lefts[c]))
                    row.counts[c]:Show()
                end
                local done, total = self:OverviewProgress(cache)
                if done and total then
                    row.bar:ClearAllPoints()
                    row.bar:SetPoint("RIGHT", row, "RIGHT", -6, 0)
                    row.bar:SetMinMaxValues(0, total)
                    row.bar:SetValue(done)
                    row.bar:Show()
                else
                    row.bar:Hide()
                end
            end
            row.name:ClearAllPoints()
            row.name:SetPoint("LEFT", row, "LEFT", (row.check and row.check.IsShown and row.check:IsShown()) and 18 or 6, 0)
            row.name:SetPoint("RIGHT", row, "RIGHT", -228, 0)
            Ellipsize(row.name)
            if current and entry.zone.mapID == current then
                row.bg:SetColorTexture(0.42, 0.32, 0.10, 0.45)
            else
                row.bg:SetColorTexture(0.18, 0.14, 0.08, (i % 2 == 0) and 0.22 or 0.12)
            end
        end
        row:Show()
        y = y + 23
    end
    for i = #entries + 1, #(self.ovRows or {}) do
        self.ovRows[i]:Hide()
    end
    self.ovContent:SetHeight(math.max(y + 8, 40))
end

function UI:ToggleOverview()
    self:CreateOverview()
    if self.overview:IsShown() then
        self.overview:Hide()
    else
        self:PopulateOverview()
        self.overview:Show()
    end
end

function UI:ShowDiagnostics()
    self:CreateDiagnostics()
    local text = self:BuildDiagnosticsText()
    self.diagEdit:SetText(text)
    self.diagnostics:Show()
    self.diagEdit:SetFocus()
    self.diagEdit:HighlightText()
end

---------------------------------------------------------------------------
-- v1.4.0 Classic draggable minimap button
---------------------------------------------------------------------------
-- v1.4.1: radius follows the actual minimap size (WoW: Forever's minimap is wider than 140px).
function UI:MinimapButtonRadius()
    local w = (Minimap and Minimap.GetWidth and Minimap:GetWidth()) or 0
    local h = (Minimap and Minimap.GetHeight and Minimap:GetHeight()) or 0
    if w > 0 and h > 0 then return (math.max(w, h) / 2) + 5 end
    return 80
end

function UI:PlaceMinimapButton()
    local b = self.minimapButton
    if not b or not Minimap then return end
    local angle = tonumber(ZoneClearerDB and ZoneClearerDB.minimapAngle) or 220
    local rad = math.rad(angle)
    b:ClearAllPoints()
    b:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * self:MinimapButtonRadius(), math.sin(rad) * self:MinimapButtonRadius())
end

function UI:UpdateMinimapButton()
    local b = self.minimapButton
    if not b then return end
    if ZoneClearerDB and ZoneClearerDB.minimapHide then b:Hide() else b:Show() end
    self:PlaceMinimapButton()
end

function UI:MinimapTooltip(b)
    local tip = GameTooltip
    tip:SetOwner(b, "ANCHOR_LEFT")
    local ver = (ZC.GetAddonVersion and ZC:GetAddonVersion()) or "?"
    tip:AddLine("ZoneClearer v" .. tostring(ver), 1, 0.82, 0)
    local scan = ZC.lastScan
    if scan then
        local done, total = (scan.stats and scan.stats.questsDone) or 0, (scan.stats and scan.stats.questsTotal) or 0
        local pct = total > 0 and math.floor(done / total * 100 + 0.5) or 0
        tip:AddDoubleLine("Zone", scan.zoneName or "None", 0.9, 0.9, 0.9, 1, 0.82, 0)
        tip:AddDoubleLine("Quests", string.format("%d / %d (%d%%)", done, total, pct), 0.9, 0.9, 0.9, 1, 1, 1)
        tip:AddDoubleLine("Books & Secrets", string.format("%d / %d", (scan.stats and scan.stats.secretsDone) or 0, (scan.stats and scan.stats.secretsTotal) or 0), 0.9, 0.9, 0.9, 1, 1, 1)
        if ZoneClearerDB and ZoneClearerDB.includeRecipes ~= false then
            tip:AddDoubleLine("Recipes", string.format("%d / %d", (scan.stats and scan.stats.recipesDone) or 0, (scan.stats and scan.stats.recipesTotal) or 0), 0.9, 0.9, 0.9, 1, 1, 1)
        end
        if scan.partyStatus then
            tip:AddLine((tostring(scan.partyStatus):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), 0.5, 0.7, 1)
        end
    end
    tip:AddLine(" ")
    tip:AddLine("|cFFFFFFFFLeft-click:|r show or hide ZoneClearer")
    tip:AddLine("|cFFFFFFFFRight-click:|r quick settings")
    tip:AddLine("|cFFFFFFFFShift-click:|r toggle compass arrow")
    tip:AddLine("|cFFAAAAAADrag to move|r")
    tip:Show()
end

function UI:OnMinimapClick(button)
    if IsShiftKeyDown and IsShiftKeyDown() then
        ZC:ToggleArrow()
    elseif button == "RightButton" then
        if ZC.Polish and ZC.Polish.ToggleMinimapMenu then
            ZC.Polish:ToggleMinimapMenu()
        else
            self:ToggleChecklist()
        end
    else
        if self.tracker and self.tracker:IsShown() then
            ZoneClearerDB.showTracker = false
            self.tracker:Hide()
            self:HidePartyPanel()
            if self.filtersFrame then self.filtersFrame:Hide() end
        elseif self.tracker then
            ZoneClearerDB.showTracker = true
            self.tracker:Show()
            ZC:Refresh()
        end
    end
end

function UI:RegisterOptionsPanel()
    if self.optionsPanel then return self.optionsPanel end
    local panel = CreateFrame("Frame", "ZoneClearerOptionsPanel", UIParent)
    panel.name = "ZoneClearer"
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    title:SetText("ZoneClearer")
    local sub = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    sub:SetPoint("RIGHT", panel, "RIGHT", -16, 0)
    sub:SetJustifyH("LEFT")
    sub:SetWordWrap(false)
    sub:SetText("These options match the Filters panel. Slash commands still work.")

    local checks = {
        { key = "includeQuests", label = "Quests", tip = "Include zone quests in the route.", def = true },
        { key = "includeGray", label = "Low-Level / Gray", tip = "Include gray quests.", def = true },
        { key = "includeGroup", label = "Group / Elite", tip = "Include open-world group and elite quests.", def = false },
        { key = "includeDungeons", label = "Dungeon / Raid / PvP", tip = "Include dungeon, raid, and PvP quests.", def = false },
        { key = "includeSecrets", label = "Books & Secrets", tip = "Include library books and zone secrets.", def = true },
        { key = "includeRecipes", label = "Zone-Unique Recipes", tip = "Track zone-unique recipes.", def = true },
        { key = "includePets", label = "Companions / Pets", tip = "Track zone-unique companions.", def = true },
        { key = "includeTrainers", label = "Profession Trainers", tip = "Route to profession trainers.", def = false },
        { key = "hubRouting", label = "Hub Routing", tip = "Finish nearby town stops before leaving that area.", def = true },
        { key = "syncGroup", label = "Party Sync", tip = "Shares zone progress with party members who also have this on: quests in the log, finished quests, loot counts, and the route leader's next stops. Raid sync stays off.", def = false },
        { key = "sharedSkip", label = "Shared Skip List", tip = "Share skipped stops with the party.", def = true },
        { key = "followMyRoute", label = "Follow Party Route", tip = "Follow the party leader stop order.", def = true },
        { key = "quietCombat", label = "Quiet Combat", tip = "Hold checklist redraws until combat ends.", def = true },
        { key = "overviewBackground", label = "Fill Overview", tip = "Fill unvisited overview zones while idle and out of combat.", def = true },
        { key = "showTrail", label = "Map Trail", tip = "Draw the walking trail.", def = true },
        { key = "includeFlights", label = "Flight Paths", tip = "Add undiscovered flight masters.", def = true },
        { key = "showPins", label = "Map Pins", tip = "Show route stops on the map.", def = true },
        { key = "celebrateZone", label = "Zone Cleared Notice", tip = "Show a short notice when a zone is cleared.", def = true },
        { key = "markNextTarget", label = "Mark my next target", tip = "Put a star on the next person, or a cross on the nearest creature that still counts. Marks appear once the NPC's nameplate is visible.", def = true },
        { key = "markInGroup", label = "Also mark while in a group (leader only)", tip = "In a party, only the leader marks. In a raid, the leader or an assist can mark. Marks appear once the NPC's nameplate is visible.", def = true },
        { key = "showFriendlyNameplates", label = "Show friendly nameplates so vendors can be marked", tip = "Turn on friendly nameplates so a vendor or quest giver can receive a star. Off unless you choose it. Marks appear once the NPC's nameplate is visible.", def = false },
        { key = "showZoneRep", label = "Show zone reputation", tip = "Show reputation for factions you can gain with in the current zone. Off by default.", def = false },
        { key = "showPeerProgress", label = "Show party objective progress", tip = "When party sync is linked, show each synced member's objective counts next to yours.", def = true },
        { key = "hunterSupplies", label = "Hunter supplies reminder", tip = "For hunters, remind you to buy ammo or pet food before leaving a town. On by default for hunters.", def = true },
        { key = "minimapHide", label = "Hide Minimap Button", tip = "Hide the minimap button.", def = false },
    }
    local advancedFrom = 8
    local scroll = CreateFrame("ScrollFrame", "ZoneClearerOptionsScroll", panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -56)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -28, 12)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(560, 220)
    scroll:SetScrollChild(content)
    panel.optionsScroll = scroll
    panel.optionsContent = content
    local y = -4
    for i = 1, #checks do
        local spec = checks[i]
        local cb = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
        cb:SetPoint("TOPLEFT", content, "TOPLEFT", 8, y)
        local label = content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        label:SetPoint("LEFT", cb, "RIGHT", 4, 0)
        label:SetText(spec.label)
        cb:SetScript("OnEnter", function(selfBtn)
            GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
            GameTooltip:SetText(spec.label, 1, 0.82, 0)
            GameTooltip:AddLine(spec.tip, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
        cb:SetScript("OnClick", function(selfBtn)
            local on = selfBtn:GetChecked() and true or false
            if spec.key == "syncGroup" and ZC.SetSyncGroup then
                ZC:SetSyncGroup(on)
            elseif spec.key == "showZoneRep" then
                if ZC.ZoneRep and ZC.ZoneRep.SetEnabled then
                    ZC.ZoneRep:SetEnabled(on)
                else
                    ZoneClearerDB.showZoneRep = on
                end
            elseif spec.key == "markNextTarget" or spec.key == "markInGroup" or spec.key == "showFriendlyNameplates" then
                if ZC.Markers and ZC.Markers.SetOption then
                    ZC.Markers:SetOption(spec.key, on)
                else
                    ZoneClearerDB[spec.key] = on
                end
            elseif spec.key == "minimapHide" then
                ZoneClearerDB.minimapHide = on
                if UI.UpdateMinimapButton then UI:UpdateMinimapButton() end
            else
                if spec.def then
                    ZoneClearerDB[spec.key] = on
                else
                    ZoneClearerDB[spec.key] = on
                end
                ZC:Refresh()
            end
        end)
        cb.spec = spec
        cb.label = label
        panel["cb" .. i] = cb
        y = y - 26
    end
    local advHeader = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    advHeader:SetText("Advanced")
    advHeader:Hide()
    panel.advHeader = advHeader

    local advBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    advBtn:SetSize(118, 22)
    advBtn:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -16, -14)
    title:SetPoint("RIGHT", advBtn, "LEFT", -8, 0)
    advBtn:SetText("Show Advanced")
    UI:FitButtonToLabel(advBtn, 10, 118)
    panel.advBtn = advBtn
    advBtn:SetScript("OnClick", function()
        panel.showAdvanced = not panel.showAdvanced
        panel:GetScript("OnShow")(panel)
    end)
    advBtn:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        GameTooltip:SetText("Advanced", 1, 0.82, 0)
        GameTooltip:AddLine("Show extra settings. New players can leave these alone.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    advBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local function LayoutOptionsRows()
        local showAdv = panel.showAdvanced and true or false
        local rowY = -4
        local rowH = 26
        for i = 1, advancedFrom - 1 do
            local cb = panel["cb" .. i]
            cb:ClearAllPoints()
            cb:SetPoint("TOPLEFT", content, "TOPLEFT", 8, rowY)
            cb:Show()
            if cb.label then cb.label:Show() end
            rowY = rowY - rowH
        end
        if showAdv then
            advHeader:ClearAllPoints()
            advHeader:SetPoint("TOPLEFT", content, "TOPLEFT", 10, rowY - 8)
            advHeader:Show()
            rowY = rowY - 30
            for i = advancedFrom, #checks do
                local cb = panel["cb" .. i]
                cb:ClearAllPoints()
                cb:SetPoint("TOPLEFT", content, "TOPLEFT", 8, rowY)
                cb:Show()
                if cb.label then cb.label:Show() end
                rowY = rowY - rowH
            end
        else
            advHeader:Hide()
            for i = advancedFrom, #checks do
                local cb = panel["cb" .. i]
                cb:Hide()
                if cb.label then cb.label:Hide() end
            end
        end
        content:SetHeight(math.max(40, -rowY + 12))
        local width = panel.GetWidth and panel:GetWidth() or 600
        if type(width) == "number" and width > 80 then
            content:SetWidth(width - 48)
        end
    end
    panel.LayoutOptionsRows = LayoutOptionsRows

    panel:SetScript("OnShow", function()
        local showAdv = panel.showAdvanced and true or false
        advBtn:SetText(showAdv and "Show Basic" or "Show Advanced")
        UI:FitButtonToLabel(advBtn, 10, 118)
        for i = 1, #checks do
            local spec = checks[i]
            local cb = panel["cb" .. i]
            local val = ZoneClearerDB and ZoneClearerDB[spec.key]
            if spec.def then
                cb:SetChecked(val ~= false)
            else
                cb:SetChecked(val == true)
            end
        end
        LayoutOptionsRows()
    end)
    if panel.HookScript then
        panel:HookScript("OnSizeChanged", function()
            LayoutOptionsRows()
        end)
    end
    panel:Hide()
    self.optionsPanel = panel
    self.optionsChecks = checks

    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, "ZoneClearer")
        Settings.RegisterAddOnCategory(category)
        self.optionsCategory = category
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
    return panel
end

function UI:OpenOptionsPanel()
    self:RegisterOptionsPanel()
    if Settings and Settings.OpenToCategory and self.optionsCategory then
        local id = self.optionsCategory.GetID and self.optionsCategory:GetID() or self.optionsCategory.ID
        Settings.OpenToCategory(id)
        return
    end
    if InterfaceOptionsFrame_OpenToCategory and self.optionsPanel then
        InterfaceOptionsFrame_OpenToCategory(self.optionsPanel)
        InterfaceOptionsFrame_OpenToCategory(self.optionsPanel)
        return
    end
    if self.ToggleFilters then self:ToggleFilters() end
end

function UI:CreateMinimapButton()
    if self.minimapButton or not Minimap then return self.minimapButton end
    local b = CreateFrame("Button", "ZoneClearerMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetMovable(true)

    local icon = b:CreateTexture(nil, "BACKGROUND")
    icon:SetTexture("Interface\\AddOns\\ZoneClearer\\ZoneClearerIcon")
    icon:SetSize(20, 20)
    icon:SetPoint("TOPLEFT", b, "TOPLEFT", 6, -6)
    icon:SetTexCoord(0, 1, 0, 1)
    b.icon = icon

    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)

    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    b:SetScript("OnClick", function(_, button) UI:OnMinimapClick(button) end)
    b:SetScript("OnEnter", function(self) UI:MinimapTooltip(self) end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            if not mx then return end
            local scale = Minimap:GetEffectiveScale() or 1
            local cx, cy = GetCursorPosition()
            cx, cy = cx / scale, cy / scale
            ZoneClearerDB.minimapAngle = math.deg(math.atan2(cy - my, cx - mx)) % 360
            UI:PlaceMinimapButton()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

    self.minimapButton = b
    self:UpdateMinimapButton()
    return b
end
