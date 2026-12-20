-- Player-facing addon version comes from ZoneClearer.toc.
-- Run from the repo root: lua5.1 tests/addon_version_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

local function truthy(v, label)
    eq(not not v, true, label)
end

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r"))
local tocText = toc:read("*a")
toc:close()
local tocVersion = tocText:match("## Version:%s*([%d%.]+)")
truthy(tocVersion, "ZoneClearer.toc has a Version field")

local handlers = {}
function CreateFrame()
    local f = { scripts = {}, events = {} }
    function f:RegisterEvent(ev) self.events[ev] = true end
    function f:SetScript(name, fn)
        self.scripts[name] = fn
        if name == "OnEvent" then handlers.OnEvent = fn end
    end
    function f:Hide() end
    function f:Show() end
    function f:IsShown() return true end
    return f
end
C_Timer = { After = function() end }
function GetTime() return 1 end
SlashCmdList = {}

local chat = {}
DEFAULT_CHAT_FRAME = {
    AddMessage = function(_, msg) chat[#chat + 1] = msg end,
}

C_AddOns = {
    GetAddOnMetadata = function(name, field)
        if name == "ZoneClearer" and field == "Version" then return tocVersion end
    end,
}

local ZC = {}
assert(loadfile("ZoneClearer/Core.lua"))("ZoneClearer", ZC)

ZC.QuestData = { Init = function() end }
ZC.Arrow = { Create = function() end, RestorePosition = function() end }
ZC.UI = {
    CreateTracker = function() end,
    RestorePosition = function() end,
    tracker = { Hide = function() end },
}

eq(ZC:GetAddonVersion(), tocVersion, "GetAddonVersion reads ZoneClearer.toc")

handlers.OnEvent(nil, "ADDON_LOADED", "ZoneClearer")

local printed
for i = 1, #chat do
    if chat[i]:find("Loaded v", 1, true) then printed = chat[i] end
end
truthy(printed, "login prints a Loaded message")
truthy(printed and printed:find("Loaded v" .. tocVersion, 1, true), "login message shows the TOC version")
eq(printed and printed:find("1.7.20", 1, true), nil, "login message does not hardcode v1.7.20")

local logged
for i = 1, #ZC.debugLog do
    if ZC.debugLog[i]:find("Addon loaded v", 1, true) then logged = ZC.debugLog[i] end
end
truthy(logged and logged:find("Addon loaded v" .. tocVersion, 1, true), "debug log shows the TOC version")

-- Diagnostics and the minimap tooltip also report the TOC version.
assert(loadfile("ZoneClearer/UI.lua"))("ZoneClearer", ZC)
ZC.QuestData.GetPlayerMapAndPos = function() return 1412, 33.1, 65.8 end
ZC.QuestData.GetZoneName = function(_, id) return id == 1412 and "Mulgore" or "Zone" end
ZC.QuestData.IsQuestieDBReady = function() return true end
function UnitName() return "Stellar" end
function UnitRace() return "Tauren", "Tauren", 6 end
function UnitClass() return "Warrior", "WARRIOR" end
function UnitLevel() return 8 end
function UnitFactionGroup() return "Horde" end
function GetZoneText() return "Mulgore" end

local diag = ZC.UI:BuildDiagnosticsText()
truthy(diag:find("ZoneClearer v" .. tocVersion, 1, true), "diagnostics show the TOC version")
eq(diag:find("v1.2.0", 1, true), nil, "diagnostics do not hardcode v1.2.0")

local tipLines = {}
GameTooltip = {
    SetOwner = function() end,
    AddLine = function(_, text) tipLines[#tipLines + 1] = text end,
    AddDoubleLine = function() end,
    Show = function() end,
}
ZC.UI:MinimapTooltip({})
eq(tipLines[1], "ZoneClearer v" .. tocVersion, "minimap tooltip shows the TOC version")

print(string.format("addon_version_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
