-- Mocked UI test: party panel is parented under the tracker and hides with collapse.
-- Run from the repo root: lua5.1 tests/party_panel_ui_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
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
        text = "",
        children = {},
    }
    function r:SetSize(w, h) self.width, self.height = w, h end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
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
    function r:GetTop() return 400 end
    function r:GetBottom() return 400 - (self.height or 0) end
    function r:GetFrameLevel() return 1 end
    function r:StartMoving() end
    function r:StopMovingOrSizing() end
    function r:GetPoint() return "TOPRIGHT", nil, "TOPRIGHT", -36, -150 end
    return r
end

UIParent = NewRegion("Frame")
function CreateFrame(kind, name, parent)
    local f = NewRegion(kind, parent or UIParent)
    f.name = name
    if parent and parent.children then parent.children[#parent.children + 1] = f end
    return f
end
GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }
function GetTime() return 1 end

ZoneClearerDB = { syncGroup = true, collapsed = false, includeSecrets = true, includeGray = true, includeGroup = false, includeDungeons = false, noBreadcrumbs = true, includeFlights = true, ignoredStops = {} }

local ZC = {
    Sync = {
        PartyPanelShouldShow = function(opts)
            return opts.syncOn and opts.inPartyNotRaid and not opts.collapsed and opts.trackerShown ~= false and (opts.peerCount or 0) > 0
        end,
        InPartyNotRaid = function() return true end,
        PeerCount = function() return 1 end,
        BuildPartyProgress = function(stop)
            if not stop or stop.kind == "SECRET" or stop.kind == "BOOK" or not stop.questID then
                return { visible = true, quests = {} }
            end
            if stop.questID == 1740 then
                return {
                    visible = true,
                    quests = {
                        {
                            questID = 1740,
                            title = "The Orb of Soran'ruk",
                            members = {
                                { display = "Stellar", self = true, status = "Needs quest" },
                                { display = "Jinx", self = false, status = "Not eligible" },
                            },
                        },
                    },
                }
            end
            return {
                visible = true,
                quests = {
                    {
                        questID = stop.questID,
                        title = "Kobold Camp Cleanup",
                        members = {
                            { display = "Shaun", self = true, status = "3/8 collected" },
                            { display = "Ally", self = false, status = "Complete" },
                        },
                    },
                },
            }
        end,
    },
    Arrow = { ICONS = { OBJECTIVE = "icon" } },
    Refresh = function() end,
    ToggleArrow = function() end,
    LockToCurrentZone = function() end,
    SkipStop = function() end,
    PinStop = function() end,
    RestoreSkipped = function() end,
    SetSyncGroup = function() end,
}
local chunk = assert(loadfile("ZoneClearer/UI.lua"))
chunk("ZoneClearer", ZC)
local UI = ZC.UI
UI:CreateTracker()

eq(UI.partyPanel ~= nil, true, "panel created")
eq(UI.partyPanel.parent, UI.tracker, "panel parented to tracker")
eq(UI.partyPanel.points[1][1], "TOPLEFT", "panel anchored under tracker")
eq(UI.partyPanel.points[1][2], UI.tracker, "panel top is tracker bottom")
eq(UI.partyPanel.points[1][3], "BOTTOMLEFT", "panel sits directly under tracker")

UI.tracker:Show()
ZC.lastArrowTarget = { id = "obj_q3513", kind = "OBJECTIVE", questID = 3513 }
UI:UpdatePartyPanel()
eq(UI.partyPanel:IsShown(), true, "panel shown in party")
eq(UI.partyQuestTitle:GetText(), "|cFFFFE8A3Kobold Camp Cleanup|r", "shows the arrow quest")
eq(UI.partyMemberRows[1].status:GetText(), "|cFFFFFFFF3/8 collected|r", "fraction shown")
eq(UI.partyMemberRows[2].status:GetText(), "|cFF40EE55Complete|r", "complete shown")
eq(UI.partyPanel.more, nil, "no +N more line")

ZC.lastArrowTarget = { id = "pickup_q1740", kind = "PICKUP", questID = 1740, name = "The Orb of Soran'ruk" }
UI:UpdatePartyPanel()
eq(UI.partyQuestTitle:GetText(), "|cFFFFE8A3The Orb of Soran'ruk|r", "shows the warlock quest")
eq(UI.partyMemberRows[1].status:GetText(), "|cFFFFE8A3Needs quest|r", "warlock still needs the quest")
eq(UI.partyMemberRows[2].status:GetText(), "|cFFAAAAAANot eligible|r", "priest shows Not eligible")

ZC.lastArrowTarget = { id = "secret_csb_barrens", kind = "SECRET" }
UI:UpdatePartyPanel()
eq(UI.partyPanel:IsShown(), false, "hidden when arrow is on a secret")

ZoneClearerDB.collapsed = true
UI:ApplyCollapsed()
eq(UI.partyPanel:IsShown(), false, "panel hidden when tracker collapsed")

ZoneClearerDB.collapsed = false
UI.tracker:Hide()
UI:UpdatePartyPanel()
eq(UI.partyPanel:IsShown(), false, "panel hidden when tracker closed")

print(string.format("party_panel_ui_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
