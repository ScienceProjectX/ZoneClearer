-- Mocked UI test: Zone Cleared panel must not overlap Outbound / Leaving Zone.
-- Run from the repo root: lua5.1 tests/cleared_outbound_layout_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

local function ok(cond, label)
    eq(cond and true or false, true, label)
end

local function NewRegion(kind, parent)
    local r = {
        kind = kind,
        parent = parent,
        shown = true,
        points = {},
        width = 0,
        height = 0,
        text = "",
        children = {},
    }
    function r:SetSize(w, h) self.width, self.height = w, h end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
    function r:GetHeight()
        if self.height and self.height > 0 then return self.height end
        if self.kind == "FontString" then return 12 end
        if self.kind == "Texture" then return 1 end
        return self.height or 0
    end
    function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function r:ClearAllPoints() self.points = {} end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:SetText(t) self.text = t end
    function r:GetText() return self.text end
    function r:SetJustifyH() end
    function r:SetWordWrap() end
    function r:SetMaxLines() end
    function r:EnableMouse() end
    function r:SetMovable() end
    function r:RegisterForDrag() end
    function r:SetClampedToScreen() end
    function r:SetFrameStrata() end
    function r:SetBackdrop() end
    function r:SetBackdropColor() end
    function r:SetBackdropBorderColor() end
    function r:SetScript() end
    function r:RegisterForClicks() end
    function r:SetChecked() end
    function r:GetChecked() return false end
    function r:Enable() end
    function r:Disable() end
    function r:SetTexture() end
    function r:SetColorTexture() end
    function r:SetAllPoints() end
    function r:SetStatusBarTexture() end
    function r:SetStatusBarColor() end
    function r:SetMinMaxValues() end
    function r:SetValue() end
    function r:CreateFontString()
        local fs = NewRegion("FontString", self)
        self.children[#self.children + 1] = fs
        return fs
    end
    function r:CreateTexture()
        local tx = NewRegion("Texture", self)
        self.children[#self.children + 1] = tx
        return tx
    end
    function r:GetParent() return self.parent end
    function r:GetFrameLevel() return 1 end
    function r:StartMoving() end
    function r:StopMovingOrSizing() end
    function r:GetPoint() return "TOPRIGHT", nil, "TOPRIGHT", -36, -150 end

    local function parsePoint(region, args)
        local point = args[1]
        local rel, relPoint, x, y
        if type(args[2]) == "table" then
            rel = args[2]
            if type(args[3]) == "string" then
                relPoint, x, y = args[3], args[4] or 0, args[5] or 0
            else
                relPoint, x, y = point, args[3] or 0, args[4] or 0
            end
        elseif type(args[2]) == "number" then
            rel = region.parent
            relPoint, x, y = point, args[2], args[3] or 0
        else
            rel = region.parent
            relPoint, x, y = point, 0, 0
        end
        return point, rel, relPoint, x or 0, y or 0
    end

    local function edgeY(region, edge)
        local top, bottom = region:GetTop(), region:GetBottom()
        if not top or not bottom then return nil end
        if edge and edge:find("TOP", 1, true) then return top end
        if edge and edge:find("BOTTOM", 1, true) then return bottom end
        return (top + bottom) / 2
    end

    function r:GetTop()
        if self._resolving then return nil end
        self._resolving = true
        local top
        if #self.points == 0 then
            top = (self.parent and self.parent.GetTop and self.parent:GetTop()) or 1000
        else
            for i = 1, #self.points do
                local point, rel, relPoint, _, y = parsePoint(self, self.points[i])
                if rel and rel.GetTop then
                    local relY = edgeY(rel, relPoint)
                    if relY then
                        local selfY = relY + y
                        local h = self:GetHeight()
                        if point:find("TOP", 1, true) then
                            top = selfY
                            break
                        elseif point:find("BOTTOM", 1, true) then
                            top = selfY + h
                            break
                        else
                            top = selfY + h / 2
                            break
                        end
                    end
                end
            end
        end
        self._resolving = nil
        return top
    end

    function r:GetBottom()
        local top = self:GetTop()
        if not top then return nil end
        return top - self:GetHeight()
    end

    return r
end

UIParent = NewRegion("Frame")
UIParent:SetSize(1920, 1080)
function UIParent:GetTop() return 1080 end
function UIParent:GetBottom() return 0 end

function CreateFrame(kind, name, parent)
    local f = NewRegion(kind, parent or UIParent)
    f.name = name
    if parent and parent.children then parent.children[#parent.children + 1] = f end
    return f
end

GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }
function GetTime() return 1 end
function UnitLevel() return 18 end

ZoneClearerDB = {
    syncGroup = false,
    collapsed = false,
    includeSecrets = true,
    includeGray = true,
    includeGroup = false,
    includeDungeons = false,
    noBreadcrumbs = true,
    includeFlights = true,
    ignoredStops = {},
}

local nextZones = {
    { mapID = 1442, name = "Stonetalon Mountains", label = "Stonetalon Mountains  |cFFFFAA33(outbound quest)|r" },
    { mapID = 1454, name = "Orgrimmar", label = "Orgrimmar  |cFFFFAA33(outbound quest)|r" },
    { mapID = 1441, name = "Thousand Needles", label = "Thousand Needles  |cFFFFAA33(outbound quest)|r" },
    { mapID = 1436, name = "Westfall", label = "Westfall  |cFFFFAA33(outbound quest)|r" },
}

local ZC = {
    Arrow = { ICONS = { OBJECTIVE = "icon", PICKUP = "icon", TURNIN = "icon", FLIGHT = "icon", BOOK = "icon", SECRET = "icon" } },
    Flights = { HasScanned = function() return true end },
    Router = {
        SuggestNextZones = function()
            return nextZones
        end,
    },
    Refresh = function() end,
    ToggleArrow = function() end,
    LockToCurrentZone = function() end,
    SkipStop = function() end,
    PinStop = function() end,
    RestoreSkipped = function() end,
    SetSyncGroup = function() end,
    SetTargetZone = function() end,
}
local chunk = assert(loadfile("ZoneClearer/UI.lua"))
chunk("ZoneClearer", ZC)
local UI = ZC.UI
UI:CreateTracker()
UI.tracker:Show()

local function firstAnchor(region)
    local p = region and region.points and region.points[1]
    if not p then return nil, nil end
    return p[2], p[3]
end

local function makeScan(opts)
    opts = opts or {}
    return {
        dbReady = true,
        zoneName = "The Barrens",
        mapID = 1413,
        slotInfo = { current = 8, max = 40 },
        stats = {
            questsDone = 40, questsTotal = 40,
            secretsDone = 2, secretsTotal = 2,
            flightsDone = 3, flightsTotal = 3,
        },
        outboundStops = opts.outbound or {},
        flightHint = opts.flightHint,
    }
end

local outbound = {
    { id = "ob1", name = "The Ashenvale Hunt", destZoneName = "Ashenvale", kind = "PICKUP" },
    { id = "ob2", name = "Ziz Fizziks", destZoneName = "Stonetalon Mountains", kind = "PICKUP" },
    { id = "ob3", name = "Report to Kadrak", destZoneName = "The Barrens", kind = "TURNIN" },
    { id = "ob4", name = "Extra outbound", destZoneName = "Westfall", kind = "PICKUP" },
}

-- Barrens report: empty local route, outbound quests present, cleared panel shown.
UI:UpdateTracker(makeScan({ outbound = outbound }), {}, {})
eq(UI.clearedPanel:IsShown(), true, "cleared panel shown for empty local route")
eq(UI.routeHeader:GetText(), "|cFF40EE55Zone Local Stops Cleared!|r", "empty route header")
eq(UI.outboundHeader:IsShown(), true, "outbound header shown")
eq(UI.outboundHeader:GetText(), "Outbound / Leaving Zone (4)", "outbound count in header")
eq(UI.clearedPanel.buttons[1]:GetText(), "Stonetalon Mountains  |cFFFFAA33(outbound quest)|r", "first next-zone button")
eq(UI.clearedPanel.buttons[4]:GetText(), "Westfall  |cFFFFAA33(outbound quest)|r", "fourth next-zone button")

eq(UI.flightHintText:IsShown(), false, "flight hint hidden when scan has none")

local obRel, obRelPoint = firstAnchor(UI.outboundDiv)
eq(obRel, UI.clearedPanel, "outbound divider anchors to the cleared panel")
eq(obRelPoint, "BOTTOMLEFT", "outbound divider sits under the cleared panel")
ok(UI.outboundDiv ~= UI.routeHeader, "outbound divider is not the route header")
ok(obRel ~= UI.routeHeader, "outbound divider is not anchored to the route header")

local clearedBottom = UI.clearedPanel:GetBottom()
local outboundTop = UI.outboundHeader:GetTop()
ok(type(clearedBottom) == "number" and type(outboundTop) == "number", "cleared and outbound positions resolve")
ok(outboundTop <= clearedBottom, "outbound header is below the cleared panel title and buttons")
ok(UI.clearedPanel:GetTop() > UI.outboundHeader:GetBottom(), "cleared panel occupies space above outbound")

local lastOutbound = UI.outboundRows[3]
ok(lastOutbound:IsShown(), "third outbound row shown")
eq(UI.outboundRows[4], nil, "tracker keeps three outbound rows")
ok(lastOutbound:GetTop() <= UI.clearedPanel.buttons[4]:GetBottom(), "outbound rows sit below the next-zone buttons")
local footerTop = UI.tracker:GetBottom() + 38
ok(lastOutbound:GetBottom() >= footerTop, "footer stays below the outbound section")
local contentSpan = UI.tracker:GetTop() - lastOutbound:GetBottom()
ok(UI.tracker:GetHeight() >= contentSpan + 50, "tracker height includes the cleared panel and the outbound section")

-- Flight hint must also sit below the cleared panel, with outbound below the hint.
UI:UpdateTracker(makeScan({
    outbound = outbound,
    flightHint = "Fly to Camp Taurajo, then ride north",
}), {}, {})
eq(UI.flightHintText:IsShown(), true, "flight hint shown")
local hintAnchor = firstAnchor(UI.flightHintText)
eq(hintAnchor, UI.clearedPanel, "flight hint anchors to the cleared panel")
ok(UI.flightHintText:GetTop() <= UI.clearedPanel:GetBottom(), "flight hint is below the cleared panel")
local obAfterHint = firstAnchor(UI.outboundDiv)
eq(obAfterHint, UI.flightHintText, "outbound divider anchors to the flight hint")
ok(UI.outboundHeader:GetTop() <= UI.flightHintText:GetBottom(), "outbound header is below the flight hint")
ok(UI.outboundRows[3]:GetBottom() >= UI.tracker:GetBottom() + 38, "footer stays below outbound when the hint is shown")
ok(UI.tracker:GetHeight() >= (UI.tracker:GetTop() - UI.outboundRows[3]:GetBottom()) + 50, "tracker height includes hint and outbound under the cleared panel")

-- Cleared panel with no outbound: height still covers the cleared panel.
UI:UpdateTracker(makeScan({ outbound = {} }), {}, {})
eq(UI.clearedPanel:IsShown(), true, "cleared panel shown with no outbound")
eq(UI.outboundHeader:IsShown(), false, "outbound hidden when there are no leaving-zone stops")
ok(UI.clearedPanel:GetBottom() >= UI.tracker:GetBottom() + 38, "footer stays below the cleared panel")

-- Existing layout: local stops present, cleared panel hidden, outbound under last stop.
local route = {
    { id = "s1", kind = "OBJECTIVE", name = "Razormane", distYards = 40 },
    { id = "s2", kind = "PICKUP", name = "Chen's Empty Keg", distYards = 80 },
}
UI:UpdateTracker(makeScan({ outbound = outbound }), route, {})
eq(UI.clearedPanel:IsShown(), false, "cleared panel hidden while local stops remain")
eq(UI.stopRows[1]:IsShown(), true, "first stop row shown")
eq(UI.stopRows[2]:IsShown(), true, "second stop row shown")
eq(UI.stopRows[3]:IsShown(), false, "unused stop rows stay hidden")
local stopAnchor = firstAnchor(UI.outboundDiv)
eq(stopAnchor, UI.stopRows[2], "outbound still anchors to the last visible stop row")
ok(UI.outboundHeader:GetTop() <= UI.stopRows[2]:GetBottom(), "outbound stays below the last stop")
ok(UI.outboundRows[3]:GetBottom() >= UI.tracker:GetBottom() + 38, "footer stays below outbound with local stops")

-- Quest log full: empty route, cleared panel hidden, outbound still under the route header.
UI:UpdateTracker(makeScan({ outbound = outbound }), {}, { { id = "held" } })
eq(UI.clearedPanel:IsShown(), false, "cleared panel hidden while pickups are held for a full log")
local logFullAnchor = firstAnchor(UI.outboundDiv)
eq(logFullAnchor, UI.routeHeader, "outbound still anchors to the route header when the cleared panel is hidden")

print(string.format("cleared_outbound_layout_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
