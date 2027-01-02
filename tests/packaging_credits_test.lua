-- Packaging layout, gitignore, license, and credit strings.
-- Run from the repo root: lua5.1 tests/packaging_credits_test.lua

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

local function read(path)
    local f = assert(io.open(path, "r"))
    local t = f:read("*a")
    f:close()
    return t
end

local license = read("LICENSE")
ok(license:find("GNU GENERAL PUBLIC LICENSE", 1, true), "LICENSE is the GNU GPL text")
ok(license:find("Version 3", 1, true), "LICENSE is GPL version 3")

local credits = read("CREDITS.md")
ok(credits:find("cjber", 1, true), "CREDITS.md names cjber")
ok(credits:find("https://github.com/cjber/shortest-path-forever", 1, true), "CREDITS.md links Shortest Path Forever")
ok(credits:find("https://github.com/Questie/QuestieDB", 1, true), "CREDITS.md links QuestieDB")
ok(credits:find("https://github.com/cmangos/classic-db", 1, true), "CREDITS.md links CMaNGOS classic-db")
ok(credits:find("GPL-3.0", 1, true), "CREDITS.md preserves the GPL notice")

local readme = read("README.md")
ok(readme:find("## Credits", 1, true), "README has a Credits section")
ok(readme:find("https://github.com/cjber/shortest-path-forever", 1, true), "README links Shortest Path Forever")
ok(readme:find("https://github.com/Questie/QuestieDB", 1, true), "README links QuestieDB")
ok(readme:find("https://github.com/cmangos/classic-db", 1, true), "README links CMaNGOS classic-db")

local toc = read("ZoneClearer/ZoneClearer.toc")
ok(toc:find("## Version: 1.20.10", 1, true), "TOC version is 1.20.10")
eq(toc:find("Markers.lua", 1, true), nil, "TOC no longer loads Markers.lua")
ok(toc:find("BugReport.lua", 1, true), "TOC loads BugReport.lua")
ok(toc:find("API.lua", 1, true), "TOC loads API.lua")
ok(toc:find("Exits.lua", 1, true), "TOC loads Exits.lua")
ok(toc:find("Polish.lua", 1, true), "TOC loads Polish.lua")
ok(toc:find("SavedVariables: ZoneClearerAccount", 1, true), "TOC saves account-wide progress")
ok(toc:find("RecipesData.lua", 1, true), "dev TOC loads RecipesData.lua")
ok(toc:find("PetsData.lua", 1, true), "dev TOC loads PetsData.lua")
ok(toc:find("TrainersData.lua", 1, true), "dev TOC loads TrainersData.lua")
ok(toc:find("X-Credits:", 1, true), "TOC has an X-Credits field")
ok(toc:find("Shortest Path Forever", 1, true), "TOC credits Shortest Path Forever")
ok(toc:find("QuestieDB", 1, true), "TOC credits QuestieDB")
ok(toc:find("SpawnRespawn.lua", 1, true), "TOC loads SpawnRespawn.lua")
ok(toc:find("SpawnInfo.lua", 1, true), "TOC loads SpawnInfo.lua")
ok(toc:find("CMaNGOS classic-db", 1, true), "TOC credits CMaNGOS classic-db")
ok(toc:find("Pathfinder.lua", 1, true), "dev TOC loads Pathfinder.lua")
ok(toc:find("Trail.lua", 1, true), "dev TOC loads Trail.lua")
eq(toc:find("Nav/Nav0.lua", 1, true), nil, "dev TOC does not list missing nav files")

local packageScript = read(".github/scripts/package-addon.sh")
ok(packageScript:find("RecipesData.lua", 1, true), "package script ships RecipesData.lua")
ok(packageScript:find("PetsData.lua", 1, true), "package script ships PetsData.lua")
ok(packageScript:find("TrainersData.lua", 1, true), "package script ships TrainersData.lua")
ok(packageScript:find("Polish.lua", 1, true), "package script ships Polish.lua")
ok(packageScript:find("API.lua", 1, true), "package script ships API.lua")
ok(packageScript:find("Bindings.xml", 1, true), "package script ships Bindings.xml")
ok(packageScript:find("Exits.lua", 1, true), "package script ships Exits.lua")
ok(packageScript:find("SpawnRespawn.lua", 1, true), "package script ships SpawnRespawn.lua")
ok(packageScript:find("SpawnInfo.lua", 1, true), "package script ships SpawnInfo.lua")
eq(packageScript:find("Markers.lua", 1, true), nil, "package script no longer ships Markers.lua")
ok(packageScript:find("BugReport.lua", 1, true), "package script ships BugReport.lua")
ok(packageScript:find("Debug.lua", 1, true), "package script ships Debug.lua")
ok(packageScript:find("Mesas.lua", 1, true), "package script ships Mesas.lua")
ok(packageScript:find("GuardFlag.lua", 1, true), "package script ships GuardFlag.lua")

local releaseWorkflow = read(".github/workflows/release.yml")
ok(releaseWorkflow:find("Publish GitHub release", 1, true), "tag push still publishes the GitHub release")
eq(releaseWorkflow:find("upload-curseforge.sh", 1, true), nil, "tag push does not upload to CurseForge")
eq(releaseWorkflow:find("Upload to CurseForge", 1, true), nil, "the release workflow has no CurseForge job")

local curseWorkflow = read(".github/workflows/curseforge.yml")
ok(curseWorkflow:find("workflow_dispatch", 1, true), "CurseForge upload is started by hand")
ok(curseWorkflow:find("gh release download", 1, true), "CurseForge upload uses the existing GitHub Forever zip")
ok(curseWorkflow:find("17629,17053", 1, true), "CurseForge upload tags Forever game versions 17629 and 17053")
ok(curseWorkflow:find("extract-changelog.sh", 1, true), "CurseForge upload uses the matching changelog notes")

local readme = read("README.md")
ok(readme:find("A tag push does not upload anything to CurseForge.", 1, true), "README says a tag push does not upload to CurseForge")
ok(readme:find("WowUp reads GitHub releases.", 1, true), "README says WowUp reads GitHub releases")

local gitignore = read(".gitignore")
ok(gitignore:find("ZoneClearer/Nav/", 1, true), "gitignore excludes fetched Nav data")
ok(gitignore:find("ZoneClearer/Data/", 1, true), "gitignore excludes fetched road data")

local changelog = read("CHANGELOG.md")
ok(changelog:find("## v1.15.4", 1, true), "CHANGELOG has a v1.15.4 section")
ok(changelog:find("## v1.15.3", 1, true), "CHANGELOG has a v1.15.3 section")
ok(changelog:find("## v1.15.2", 1, true), "CHANGELOG has a v1.15.2 section")
ok(changelog:find("## v1.15.1", 1, true), "CHANGELOG has a v1.15.1 section")
ok(changelog:find("## v1.15.0", 1, true), "CHANGELOG has a v1.15.0 section")
ok(changelog:find("## v1.14.0", 1, true), "CHANGELOG has a v1.14.0 section")
ok(changelog:find("## v1.13.0", 1, true), "CHANGELOG has a v1.13.0 section")
ok(changelog:find("## v1.12.0", 1, true), "CHANGELOG has a v1.12.0 section")
ok(changelog:find("## v1.11.3", 1, true), "CHANGELOG has a v1.11.3 section")
ok(changelog:find("## v1.11.2", 1, true), "CHANGELOG has a v1.11.2 section")
ok(changelog:find("## v1.11.1", 1, true), "CHANGELOG has a v1.11.1 section")
ok(changelog:find("## v1.11.0", 1, true), "CHANGELOG has a v1.11.0 section")
ok(changelog:find("## v1.10.0", 1, true), "CHANGELOG has a v1.10.0 section")
ok(changelog:find("## v1.9.0", 1, true), "CHANGELOG has a v1.9.0 section")
ok(changelog:find("## v1.8.2", 1, true), "CHANGELOG has a v1.8.2 section")
ok(changelog:find("## v1.8.1", 1, true), "CHANGELOG has a v1.8.1 section")
ok(changelog:find("## v1.8.0", 1, true), "CHANGELOG has a v1.8.0 section")
ok(changelog:find("cjber", 1, true), "v1.8.0 notes credit cjber")
ok(changelog:find("Shortest Path Forever", 1, true), "v1.8.0 notes credit Shortest Path Forever")

-- /zc help credits SPF without changing the Loaded line contract.
local chat = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) chat[#chat + 1] = msg end }
SlashCmdList = {}
function CreateFrame()
    local f = { scripts = {}, events = {} }
    function f:RegisterEvent() end
    function f:SetScript() end
    function f:Hide() end
    function f:Show() end
    function f:IsShown() return true end
    return f
end
C_Timer = { After = function() end }
function GetTime() return 1 end
local ZC = {}
assert(loadfile("ZoneClearer/Core.lua"))("ZoneClearer", ZC)
ZC.QuestData = { Init = function() end }
ZC.Arrow = { Create = function() end, RestorePosition = function() end }
ZC.UI = { CreateTracker = function() end, RestorePosition = function() end, tracker = { Hide = function() end } }
ZoneClearerDB = { showTracker = true }
SlashCmdList["ZONECLEARER"]("help")
local help = table.concat(chat, "\n")
ok(help:find("Shortest Path Forever", 1, true), "/zc help thanks Shortest Path Forever")
ok(help:find("cjber", 1, true), "/zc help thanks cjber")
ok(help:find("QuestieDB", 1, true), "/zc help thanks QuestieDB")
ok(help:find("CMaNGOS classic-db", 1, true), "/zc help thanks CMaNGOS classic-db")

print(string.format("packaging_credits_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
