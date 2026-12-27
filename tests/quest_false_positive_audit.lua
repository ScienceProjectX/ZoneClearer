-- Optional offline audit against a QuestieDB checkout.
-- QUESTIEDB_DIR=/path/to/QuestieDB lua5.1 tests/quest_false_positive_audit.lua
-- Skips cleanly when QuestieDB data is not available.

local root = os.getenv("QUESTIEDB_DIR") or "/tmp/questiedb"
local questFile = root .. "/data/Forever/foreverQuestDB.lua"
local npcFile = root .. "/data/Forever/foreverNpcDB.lua"
local qf = io.open(questFile, "r")
if not qf then
    print("quest_false_positive_audit: skipped (QuestieDB Forever data not found)")
    os.exit(0)
end
qf:close()

QuestieDB = {}
QuestieLoader = { ImportModule = function() return QuestieDB end }
assert(loadfile(questFile))()
assert(loadfile(npcFile))()
local quests = assert(loadstring(QuestieDB.questData))()
local npcs = assert(loadstring(QuestieDB.npcData))()

local failed, passed = 0, 0
local function ok(cond, label)
    if cond then passed = passed + 1 else
        failed = failed + 1
        io.stderr:write("FAIL " .. label .. "\n")
    end
end

local welcome = { 5805, 5841, 5842, 5843, 5844, 5847 }
for i = 1, #welcome do
    local q = quests[welcome[i]]
    ok(q and q[1] == "Welcome!", "baked Forever DB still has Collector's Edition Welcome! " .. welcome[i])
end

ok(quests[78270] == nil or quests[78270][1] ~= "A Special Delivery",
    "Forever quest 78270 is not Classic A Special Delivery")

local innkeepers = { [5111] = true, [6735] = true, [6740] = true, [6741] = true, [6746] = true, [6929] = true }
local leakedHoliday = 0
for qid, q in pairs(quests) do
    if q[17] == -284 then leakedHoliday = leakedHoliday + 1 end
end
ok(leakedHoliday > 0, "baked Forever DB still uses sort -284 for Children's Week quests")

-- Ordinary capital innkeeper quests must not look like level-1 / quest-level-60 promos.
local ordinaryInnkeeper = 0
for qid, q in pairs(quests) do
    local starters = q[2] and q[2][1]
    if type(starters) == "table" then
        local onlyInn = #starters > 0
        for i = 1, #starters do
            if not innkeepers[starters[i]] then onlyInn = false end
        end
        if onlyInn and not ((tonumber(q[4]) or 0) == 1 and (tonumber(q[5]) or 0) >= 50) then
            ordinaryInnkeeper = ordinaryInnkeeper + 1
        end
    end
end
ok(ordinaryInnkeeper > 0, "ordinary innkeeper quests remain outside the promo heuristic")

print(string.format("quest_false_positive_audit: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
