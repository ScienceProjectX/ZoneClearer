-- ZoneClearer must not replace Blizzard globals or mutate the quest log UI.
-- Run from the repo root: lua5.1 tests/taint_safety_1205_test.lua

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

local function listLua(dir)
    local files = {}
    local pipe = io.popen("find " .. dir .. " -name '*.lua' | sort")
    for line in pipe:lines() do files[#files + 1] = line end
    pipe:close()
    return files
end

local blizzardGlobals = {
    "WorldMapFrame", "QuestMapFrame", "QuestLogPopupDetailFrame", "QuestLogFrame",
    "GameMenuFrame", "TalentMicroButton", "SpellbookMicroButton", "QuestLogMicroButton",
    "MainMenuBar", "Minimap", "GossipFrame",
}

local files = listLua("ZoneClearer")
ok(#files > 0, "found addon lua files")
for i = 1, #files do
    local path = files[i]
    local src = assert(io.open(path, "r")):read("*a")
    eq(src:find("seterrorhandler", 1, true), nil, path .. " does not replace the global error handler")
    eq(src:find("ExpandQuestHeader", 1, true), nil, path .. " does not open quest headers")
    eq(src:find("CollapseQuestHeader", 1, true), nil, path .. " does not close quest headers")
    eq(src:find("WorldMapFrame:HookScript", 1, true), nil, path .. " does not HookScript the world map")
    eq(src:find("QuestMapFrame.", 1, true), nil, path .. " does not write QuestMapFrame fields")
    for g = 1, #blizzardGlobals do
        local name = blizzardGlobals[g]
        -- Direct assignment such as WorldMapFrame = ... or _G.WorldMapFrame = ...
        eq(src:find("\n" .. name .. " =", 1, true), nil, path .. " does not replace " .. name)
        eq(src:find("_G." .. name .. " =", 1, true), nil, path .. " does not replace _G." .. name)
        eq(src:find(name .. ".Show =", 1, true), nil, path .. " does not replace " .. name .. ".Show")
        eq(src:find(name .. ".Hide =", 1, true), nil, path .. " does not replace " .. name .. ".Hide")
        eq(src:find(name .. ".OnClick =", 1, true), nil, path .. " does not replace " .. name .. ".OnClick")
    end
end

local trail = assert(io.open("ZoneClearer/Trail.lua", "r")):read("*a")
ok(trail:find("hooksecurefunc", 1, true), "map trail hooks use hooksecurefunc")
ok(trail:find("EnableMouse(false)", 1, true), "map trail overlay lets clicks pass through")

local quest = assert(io.open("ZoneClearer/QuestData.lua", "r")):read("*a")
ok(quest:find("DiscoverHiddenQuestIDs", 1, true), "collapsed quests are read without changing the log")

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.20.11", 1, true), "TOC version is 1.20.11")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.20.11", 1, true), "CHANGELOG has a 1.20.11 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("taint_safety_1205_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
