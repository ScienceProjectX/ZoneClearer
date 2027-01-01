-- Map pins must crop one Forever icon, not a quarter of the atlas sheet.
-- Run from the repo root: lua5.1 tests/map_pins_1182_test.lua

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

ZoneClearerDB = { showPins = true, targetMapID = 1413 }
function GetTime() return 10 end

local frames = {}
function CreateFrame(_, _, parent)
    local f = { parent = parent, scripts = {}, shown = false, mouse = false, w = 0, h = 0 }
    function f:SetSize(w, h) self.w, self.h = w, h end
    function f:SetFrameStrata() end
    function f:CreateTexture()
        local tex = { coords = nil }
        function tex:SetAllPoints() end
        function tex:SetTexture(path) self.path = path end
        function tex:SetTexCoord(l, r, t, b) self.coords = { l, r, t, b } end
        return tex
    end
    function f:CreateFontString()
        local fs = { text = "" }
        function fs:SetPoint() end
        function fs:SetText(t) self.text = t end
        function fs:Show() self.shown = true end
        function fs:Hide() self.shown = false end
        return fs
    end
    function f:EnableMouse(on) self.mouse = on and true or false end
    function f:SetScript(name, fn) self.scripts[name] = fn end
    function f:ClearAllPoints() end
    function f:SetPoint() end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    frames[#frames + 1] = f
    return f
end

GameTooltip = {
    SetOwner = function() end,
    AddLine = function(_, text) GameTooltip.lines = GameTooltip.lines or {}; GameTooltip.lines[#GameTooltip.lines + 1] = text end,
    Show = function() GameTooltip.shown = true end,
    Hide = function() GameTooltip.shown = false end,
}

local ZC = {}
assert(loadfile("ZoneClearer/Polish.lua"))("ZoneClearer", ZC)
local P = ZC.Polish

local kinds = { "PICKUP", "TURNIN", "OBJECTIVE", "BOOK", "RECIPE", "PET", "FLIGHT" }
for i = 1, #kinds do
    local texture, left, right, top, bottom = P:PinIcon(kinds[i])
    local spanX, spanY = right - left, bottom - top
    if texture == P.PIN_ATLAS then
        ok(math.abs(spanX - (32 / 1024)) < 0.0001, kinds[i] .. " atlas crop is one 32px icon wide")
        ok(math.abs(spanY - (32 / 1024)) < 0.0001, kinds[i] .. " atlas crop is one 32px icon tall")
    else
        ok(left == 0 and right == 1 and top == 0 and bottom == 1, kinds[i] .. " uses its whole single-icon texture")
    end
    ok(not (left == 0 and right == 0.25 and top == 0 and bottom == 0.25), kinds[i] .. " does not crop a quarter of the atlas")
end

local clustered = P:ClusterPins({
    { px = 10, py = 10, stop = { name = "Raptor Thieves", kind = "PICKUP", routeIndex = 1 } },
    { px = 14, py = 12, stop = { name = "Plainstrider Menace", kind = "OBJECTIVE", routeIndex = 2 } },
    { px = 80, py = 80, stop = { name = "Root Samples", kind = "PICKUP", routeIndex = 3 } },
}, 16)
eq(#clustered, 2, "overlapping town stops become one badge")
eq(#clustered[1].stops, 2, "the town badge counts both stops")
eq(clustered[1].stops[1].routeIndex, 1, "the badge keeps the earliest route number")

local polish = assert(io.open("ZoneClearer/Polish.lua", "r")):read("*a")
ok(polish:find("SetTexCoord(0, 0.25, 0, 0.25)", 1, true) == nil, "pins no longer crop a quarter of ObjectIconsAtlas")
ok(polish:find("EnableMouse", 1, true), "pins accept the mouse for tooltips")
ok(polish:find("GameTooltip", 1, true), "pins show a tooltip")
ok(polish:find("math.min(#route, 16)", 1, true), "pins still stop at 16 route stops")
ok(not polish:find("SecureActionButton", 1, true), "pins do not use secure frames")

print(string.format("map_pins_1182_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
