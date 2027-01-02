-- v1.17.1 one-time party sync link notice.
-- Run from the repo root: lua5.1 tests/party_sync_notice_1171_test.lua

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

function GetTime() return 10 end
function IsInRaid() return false end
function IsInGroup() return true end
function GetNumSubgroupMembers() return 2 end
function UnitName(unit)
    if unit == "player" then return "Stellar" end
    if unit == "party1" then return "Jinx Bumbleweed" end
    if unit == "party2" then return "Sir Reginald" end
end
function UnitGUID(unit)
    if unit == "player" then return "Player-SELF" end
    if unit == "party1" then return "Player-JINX" end
    if unit == "party2" then return "Player-REG" end
end
function UnitExists(unit) return unit == "player" or unit == "party1" or unit == "party2" end
function Ambiguate(name) return name end

ZoneClearerDB = { syncGroup = true }
local chat = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) chat[#chat + 1] = msg end }

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
function ZC:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cFFFFD100[ZoneClearer]|r " .. tostring(msg))
end

local Sync = ZC.Sync

local function link(name, guid, seq)
    Sync.OnMessage("ZCLEAR", "2|H|1413|27|" .. seq .. "|0|" .. guid, "PARTY", name)
    Sync.OnMessage("ZCLEAR", "2|A|" .. seq .. "|", "PARTY", name)
    Sync.OnMessage("ZCLEAR", "2|C|" .. seq .. "|", "PARTY", name)
    return Sync.OnMessage("ZCLEAR", "2|E|" .. seq, "PARTY", name)
end

eq(link("Jinx Bumbleweed", "Player-JINX", "1"), "refresh", "first handshake links")
eq(#chat, 1, "first link prints one notice")
ok(chat[1]:find("Party sync linked with Jinx Bumbleweed", 1, true), "notice names the peer")
ok(chat[1]:find("Turn it off in /zc options.", 1, true), "notice says where to turn sync off")
ok(chat[1]:find("|cFFFFD100[ZoneClearer]|r", 1, true), "notice uses the usual chat color")

eq(link("Jinx Bumbleweed", "Player-JINX", "2"), "refresh", "same peer can handshake again")
eq(#chat, 1, "same peer is not announced twice in one session")

eq(link("Sir Reginald", "Player-REG", "3"), "refresh", "second peer links")
eq(#chat, 2, "a different peer gets its own notice")
ok(chat[2]:find("Sir Reginald", 1, true), "second notice names the second peer")

eq(link("Sir Reginald", "Player-REG", "4"), "refresh", "second peer handshake repeats")
eq(#chat, 2, "second peer is also announced only once")

local ui = assert(io.open("ZoneClearer/UI.lua")):read("*a")
ok(ui:find("quests in the log, finished quests, loot counts", 1, true), "options tooltip explains what sync shares")
local toc = assert(io.open("ZoneClearer/ZoneClearer.toc")):read("*a")
ok(toc:find("## Version: 1.20.10", 1, true), "TOC version is 1.20.10")
local changelog = assert(io.open("CHANGELOG.md")):read("*a")
ok(changelog:find("## v1.17.1", 1, true), "CHANGELOG has a 1.17.1 section")
ok(not changelog:match("## v1%.17%.1.-\n## v"):find("`", 1, true), "1.17.1 notes have no backticks")

print(string.format("party_sync_notice_1171_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
