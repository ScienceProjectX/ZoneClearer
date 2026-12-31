-- Spawn hover text for quest drops and rare kills.
-- Run from the repo root: lua5.1 tests/spawn_tooltip_11513_test.lua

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

local npcs = {
    [100] = { name = "Humar the Pridelord", rank = 2, minLevel = 23, maxLevel = 23, spawns = { [17] = { { 1, 1 } } } },
    [101] = { name = "Savannah Huntress", rank = 0, minLevel = 15, maxLevel = 16, spawns = { [17] = { { 1, 1 }, { 2, 2 }, { 3, 3 } } } },
    [102] = { name = "Swiftmane", rank = 2, minLevel = 21, maxLevel = 21, spawns = { [17] = { { 4, 4 } } } },
    [200] = { name = "Plain Wolf", rank = 0, minLevel = 10, maxLevel = 11, spawns = { [17] = { { 5, 5 }, { 6, 6 } } } },
    [201] = { name = "Plain Boar", rank = 0, minLevel = 9, maxLevel = 10, spawns = { [17] = { { 7, 7 } } } },
    [202] = { name = "Plain Raptor", rank = 0, minLevel = 12, maxLevel = 13, spawns = { [17] = { { 8, 8 }, { 9, 9 }, { 10, 10 }, { 11, 11 } } } },
    [203] = { name = "Plain Cat", rank = 0, minLevel = 14, maxLevel = 14, spawns = { [17] = { { 12, 12 } } } },
    [204] = { name = "Plain Bird", rank = 0, minLevel = 8, maxLevel = 8, spawns = { [17] = { { 13, 13 } } } },
    [205] = { name = "Plain Hyena", rank = 0, minLevel = 11, maxLevel = 12, spawns = { [17] = { { 14, 14 } } } },
    [300] = { name = "Timmy the Cruel", rank = 2, minLevel = 58, maxLevel = 58, spawns = { [139] = { { 1, 1 } } } },
    [400] = { name = "No Timer Rare", rank = 4, minLevel = 20, maxLevel = 20, spawns = { [17] = { { 15, 15 } } } },
    [900001] = { name = "Forever Scout", rank = 0, minLevel = 18, maxLevel = 18, spawns = { [17] = { { 16, 16 } } } },
}
local items = {
    [10] = { name = "Pridelord Tooth", class = 12, npcDrops = { 100 } },
    [11] = { name = "Zhevra Hooves", class = 12, npcDrops = { 200, 201, 202, 203, 204, 205, 102 } },
    [12] = { name = "Scout Badge", class = 12, npcDrops = { 900001 } },
    [13] = { name = "Rare Charm", class = 12, npcDrops = { 400 } },
    [14] = { name = "Linen Cloth", class = 7, npcDrops = (function()
        local t = {}
        for i = 1, 80 do t[i] = 200 end
        return t
    end)() },
}
local quests = {
    [1] = { name = "Rare Tooth", objectives = { nil, nil, { 10 } } },
    [2] = { name = "Many Hooves", objectives = { nil, nil, { 11 } } },
    [3] = { name = "Scout Work", objectives = { nil, nil, { 12 } } },
    [4] = { name = "Rare Charm Hunt", objectives = { nil, nil, { 13 } } },
    [5] = { name = "Cloth Run", objectives = { nil, nil, { 14 } } },
    [6] = { name = "Kill Timmy", objectives = { { 300 } } },
}

QuestDB = { Get = function(id, field) return quests[id] and quests[id][field] end }
NpcDB = { Get = function(id, field) return npcs[id] and npcs[id][field] end }
ItemDB = { Get = function(id, field) return items[id] and items[id][field] end }
ObjectDB = { Get = function() return nil end }

local ZC = {}
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
ZC.QuestData:Init()
assert(loadfile("ZoneClearer/SpawnRespawn.lua"))("ZoneClearer", ZC)
-- Keep the generated Humar window, and add mock windows for the test NPCs.
ZC.SpawnRespawn.times[100] = { 28800, 43200 }
ZC.SpawnRespawn.times[102] = { 7200, 10800 }
ZC.SpawnRespawn.times[200] = { 300, 300 }
ZC.SpawnRespawn.times[300] = { 86400, 86400 }
assert(loadfile("ZoneClearer/SpawnInfo.lua"))("ZoneClearer", ZC)
local SI = ZC.SpawnInfo

local rare = SI:LinesForQuest(1, 1413)
ok(rare ~= nil, "rare-only quest builds hover lines")
local rareText = table.concat(rare or {}, "\n")
ok(rareText:find("Humar the Pridelord", 1, true), "rare-only tooltip names the rare")
ok(rareText:find("Rare", 1, true), "rare-only tooltip tags the rare")
ok(rareText:find("1 spawn", 1, true), "rare-only tooltip shows the spawn count")
ok(rareText:find("Classic estimate", 1, true), "rare-only tooltip labels the Classic estimate")
ok(rareText:find("about 8 hours to 12 hours", 1, true), "Humar window reads as about 8 to 12 hours")
ok(rareText:find("Only a rare drops this. You may have to wait.", 1, true), "rare-only source says the player may have to wait")

local many = SI:LinesForQuest(2, 1413)
ok(many ~= nil, "many-dropper quest builds hover lines")
local manyText = table.concat(many or {}, "\n")
ok(manyText:find("Swiftmane", 1, true), "many-dropper list prefers the rare in this zone")
ok(manyText:find("+2 more", 1, true), "many-dropper list stops at five names")
local listed = 0
for i = 1, #many do
    if many[i]:find("Plain ", 1, true) or many[i]:find("Swiftmane", 1, true) then listed = listed + 1 end
end
eq(listed, 5, "many-dropper tooltip lists five creatures")

local missing = SI:LinesForQuest(4, 1413)
ok(missing ~= nil, "rare with no respawn data still builds hover lines")
local missingText = table.concat(missing or {}, "\n")
ok(missingText:find("No Timer Rare", 1, true), "missing-timer tooltip still names the rare")
ok(missingText:find("Rare Elite", 1, true), "rank 4 is tagged Rare Elite")
eq(missingText:find("Classic estimate", 1, true), nil, "missing-timer tooltip leaves the respawn line out")

local done = SI:LinesForQuest(1, 1413, { { text = "Pridelord Tooth: 1/1", finished = true } })
eq(done, nil, "a completed objective does not add spawn lines")

local forever = SI:LinesForQuest(3, 1413)
ok(forever ~= nil, "Forever-only dropper still builds hover lines")
local foreverText = table.concat(forever or {}, "\n")
ok(foreverText:find("Forever Scout", 1, true), "Forever-only tooltip names the creature")
eq(foreverText:find("Classic estimate", 1, true), nil, "Forever-only creature has no Classic respawn line")

local noise = SI:LinesForQuest(5, 1413)
eq(noise, nil, "world-drop cloth does not add spawn lines")

local kill = SI:LinesForQuest(6, 1413)
ok(kill ~= nil, "rare kill objective builds hover lines")
ok(table.concat(kill or {}, "\n"):find("Timmy the Cruel", 1, true), "rare kill tooltip names the rare")

local stopLines = SI:LinesForStop({ kind = "OBJECTIVE", questID = 1, mapID = 1413, itemID = 10 })
ok(stopLines ~= nil, "tracker stop hover uses the same spawn lines")
eq(SI:LinesForStop({ kind = "TURNIN", questID = 1, mapID = 1413 }), nil, "turn-in stops do not add spawn lines")

SI:ClearCache()
local t0 = os.clock()
for i = 1, 200 do
    SI:LinesForQuest(2, 1413)
end
local elapsed = os.clock() - t0
ok(elapsed < 0.25, string.format("200 tooltip builds stay cheap (%.4fs)", elapsed))

local toc = assert(io.open("ZoneClearer/ZoneClearer.toc", "r")):read("*a")
ok(toc:find("## Version: 1.15.16", 1, true), "TOC version is 1.15.16")
local changelog = assert(io.open("CHANGELOG.md", "r")):read("*a")
ok(changelog:find("## v1.15.16", 1, true), "CHANGELOG has a 1.15.16 section")
eq(changelog:find("`", 1, true), nil, "CHANGELOG stays free of backticks")

print(string.format("spawn_tooltip_11513_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
