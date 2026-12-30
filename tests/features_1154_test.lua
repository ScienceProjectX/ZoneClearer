-- v1.15.4 indoor hint layout.
-- Run from the repo root: lua5.1 tests/features_1154_test.lua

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

local ui = assert(io.open("ZoneClearer/UI.lua", "r")):read("*a")
ok(ui:find("row.door", 1, true), "tracker rows have a door mark")
ok(ui:find("You're indoors. The arrow leads to the exit first.", 1, true), "door mark tooltip explains the exit")
eq(ui:find('distText .. " " .. scan.indoorHint', 1, true), nil, "indoor hint is not appended to the distance")
ok(ui:find("row.dist:SetWidth(48)", 1, true), "distance column keeps a fixed width")

local arrow = assert(io.open("ZoneClearer/Arrow.lua", "r")):read("*a")
ok(arrow:find("Indoors: follow the arrow to the exit", 1, true), "arrow box has its own indoor line")
ok(arrow:find("indoorShown", 1, true), "arrow box height includes the indoor line")
eq(arrow:find("hintText = hint and", 1, true), nil, "arrow distance line does not carry the indoor hint")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.11", 1, true), "TOC version is 1.15.11")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.4", 1, true), "CHANGELOG has a 1.15.4 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")
local core = assert(io.open("ZoneClearer/Core.lua", "r")):read("*a")
ok(core:find("Loaded v", 1, true) and core:find("GetAddonVersion", 1, true), "Loaded message still reads the TOC version")

print(string.format("features_1154_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
