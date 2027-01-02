-- v1.20.9 static check: addon code must not call restricted APIs.
-- Run from the repo root: lua5.1 tests/restricted_api_1181_test.lua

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

local restricted = {
    "SetRaidTarget", "TargetUnit", "TargetLastTarget", "AssistUnit", "FollowUnit",
    "ClearTarget", "AttackTarget", "UseAction", "CastSpell", "CastSpellByName",
    "SpellTargetUnit", "InteractUnit", "RunMacro", "UseContainerItem",
}

local function listLua(dir)
    local files = {}
    local pipe = io.popen("find " .. dir .. " -name '*.lua' | sort")
    for line in pipe:lines() do files[#files + 1] = line end
    pipe:close()
    return files
end

local files = listLua("ZoneClearer")
ok(#files > 0, "found addon lua files")
for i = 1, #files do
    local path = files[i]
    local src = assert(io.open(path, "r")):read("*a")
    for r = 1, #restricted do
        local api = restricted[r]
        eq(src:find(api, 1, true) ~= nil, false, path .. " does not call " .. api)
    end
end

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
eq(toc:find("Markers.lua", 1, true), nil, "TOC does not load marker code")
local changelog = assert(io.open("CHANGELOG.md")):read("*a")
ok(changelog:find("## v1.20.11", 1, true), "CHANGELOG has a 1.20.11 section")
ok(changelog:find("automatic target markers were removed", 1, true), "changelog says the markers were removed")
ok(not changelog:match("## v1%.18%.1.-\n## v"):find("`", 1, true), "1.20.9 notes have no backticks")
local ui = assert(io.open("ZoneClearer/UI.lua")):read("*a")
eq(ui:find("Mark next target", 1, true), nil, "options no longer include the marker checkbox")
eq(ui:find("Show friendly nameplates so vendors can be marked", 1, true), nil, "options no longer include the nameplate opt-in")

print(string.format("restricted_api_1181_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
