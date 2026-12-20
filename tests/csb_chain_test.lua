-- Mocked Lua test: Horde quest 79007 already in the log must not route back to
-- secret_csb_barrens as a pickup.
-- Run from the repo root: lua5.1 tests/csb_chain_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

ZoneClearerDB = { collectedSecrets = {} }
function UnitFactionGroup() return FACTION end
C_QuestLog = {
    IsQuestFlaggedCompleted = function(qid) return COMPLETED[qid] == true end,
}

FACTION = "Horde"
COMPLETED = {}
local activeLog = {}

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
ZC.QuestData = {
    GetActiveQuestLog = function() return activeLog end,
}
local SD = ZC.SecretsData

local function entry(id)
    for i = 1, #SD.ENTRIES do
        if SD.ENTRIES[i].id == id then return SD.ENTRIES[i] end
    end
end

local barrens = entry("secret_csb_barrens")
local westfall = entry("secret_csb_westfall")
eq(barrens ~= nil, true, "barrens stop exists")
eq(westfall ~= nil, true, "westfall stop exists")
eq(entry("secret_csb_stonetalon_litter") ~= nil, true, "stepping stones turn-in exists")
eq(entry("secret_csb_stonetalon_dirt") ~= nil, true, "scramble turn-in exists")
eq(entry("secret_csb_lochmodan") ~= nil, true, "wet job turn-in exists")
eq(entry("secret_csb_arathi") ~= nil, true, "final wall stop exists")

local function offeredAsPickup(e)
    local collected = SD:IsCollected(e)
    local carrying = (not collected) and SD:IsCarrying(e, activeLog)
    return (not collected and not carrying) and true or false
end

-- Not started: Horde should still be sent to the Barrens remains.
activeLog = {}
eq(SD:GetCSBCurrentTarget(activeLog, "Horde").stop, "barrens", "horde start is Barrens")
eq(offeredAsPickup(barrens), true, "Barrens pickup offered before 79007")

-- Reported bug: 79007 is already in the quest log.
activeLog = { [79007] = { questID = 79007, title = "... and that note you found" } }
local target = SD:GetCSBCurrentTarget(activeLog, "Horde")
eq(target.stop, "westfall", "after 79007, next click is Westfall")
eq(target.action, "turnin", "79007 needs a turn-in")
eq(target.questID, 79007, "outbound quest is 79007")
eq(SD:IsCollected(barrens), true, "Barrens remains count as done once 79007 is accepted")
eq(offeredAsPickup(barrens), false, "Barrens remains are not offered as a pickup")
eq(SD:CSBNeedsOutbound(barrens, activeLog, "Horde"), true, "Barrens routes outbound to Westfall")
local outbound = SD:GetCSBOutbound(barrens, activeLog, "Horde")
eq(outbound and outbound.mapID, 1436, "outbound map is Westfall")
eq(SD:IsCSBStopDone(westfall, activeLog, "Horde"), false, "Westfall remains are the current Horde turn-in")

-- After 79007 is turned in, Horde picks up Stepping Stones at the Westfall plank.
activeLog = {}
COMPLETED = { [79007] = true }
target = SD:GetCSBCurrentTarget(activeLog, "Horde")
eq(target.stop, "westfall", "Stepping Stones starts in Westfall for Horde")
eq(target.questID, 79192, "next quest is Stepping Stones")
eq(offeredAsPickup(barrens), false, "Barrens stays done after 79007 turn-in")

-- Later chain: Stepping Stones active -> Stonetalon Pocket Litter.
COMPLETED = { [79007] = true }
activeLog = { [79192] = { questID = 79192, title = "Stepping Stones" } }
target = SD:GetCSBCurrentTarget(activeLog, "Horde")
eq(target.stop, "stonetalon_litter", "79192 turns in at Pocket Litter")
eq(offeredAsPickup(barrens), false, "Barrens not offered during Stepping Stones")

activeLog = { [79980] = { questID = 79980 } }
eq(SD:GetCSBCurrentTarget(activeLog, "Horde").stop, "stonetalon_dirt", "Scramble ends at Mound of Dirt")
activeLog = { [79974] = { questID = 79974 } }
eq(SD:GetCSBCurrentTarget(activeLog, "Horde").stop, "lochmodan", "Wet Job ends at Carved Figurine")
activeLog = { [79975] = { questID = 79975 } }
eq(SD:GetCSBCurrentTarget(activeLog, "Horde").stop, "arathi", "Eagle's Fist ends at Messenger Bag")
activeLog = { [79976] = { questID = 79976 } }
eq(SD:GetCSBCurrentTarget(activeLog, "Horde").stop, "arathi", "final satchel is on the wall")

-- Alliance is reversed: 79008 active means Barrens is the turn-in, not a pickup to skip.
FACTION = "Alliance"
COMPLETED = {}
activeLog = { [79008] = { questID = 79008, title = "... and that note you found" } }
target = SD:GetCSBCurrentTarget(activeLog, "Alliance")
eq(target.stop, "barrens", "Alliance turns 79008 in at Barrens")
eq(target.action, "turnin", "Alliance Barrens click is a turn-in")
eq(SD:IsCSBStopDone(barrens, activeLog, "Alliance"), false, "Alliance still needs the Barrens remains")

print(string.format("csb_chain_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
