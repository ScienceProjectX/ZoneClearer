-- Regression unit tests for audit fixes across SecretsData, QuestData, Router, Arrow, UI, and Core.
-- Run from the repo root: lua5.1 tests/audit_fixes_test.lua

local failed, passed = 0, 0
local function eq(actual, expected, label)
    if actual ~= expected then
        failed = failed + 1
        io.stderr:write(string.format("FAIL %s\n  expected: %s\n  actual:   %s\n", label, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

local function ok(cond, label)
    eq(cond and true or false, true, label)
end

---------------------------------------------------------------------------
-- 1. Bytecode audit: zero unintended SETGLOBAL opcodes in ZoneClearer/*.lua
---------------------------------------------------------------------------
do
    local allowedGlobals = {
        ZoneClearerDB = true,
        ZoneClearerAccount = true,
        SLASH_ZONECLEARER1 = true,
        SLASH_ZONECLEARER2 = true,
        ZoneClearer_NextStop = true,
        ZoneClearer_SkipStop = true,
        BINDING_HEADER_ZONECLEARER = true,
    }
    local files = {
        "ZoneClearer/SecretsData.lua",
        "ZoneClearer/RecipesData.lua",
        "ZoneClearer/PetsData.lua",
        "ZoneClearer/TrainersData.lua",
        "ZoneClearer/QuestData.lua",
        "ZoneClearer/Pathfinder.lua",
        "ZoneClearer/Router.lua",
        "ZoneClearer/Arrow.lua",
        "ZoneClearer/Exits.lua",
        "ZoneClearer/Trail.lua",
        "ZoneClearer/UI.lua",
        "ZoneClearer/Polish.lua",
        "ZoneClearer/Core.lua",
    }
    local leaked = {}
    for _, path in ipairs(files) do
        local p = assert(io.popen("luac5.1 -p -l " .. path))
        local listing = p:read("*a")
        p:close()
        ok(listing and #listing > 0, "luac5.1 compiled " .. path)
        for g in listing:gmatch("SETGLOBAL[^\n]*;%s*([%w_]+)") do
            if not allowedGlobals[g] then
                leaked[#leaked + 1] = path .. ":" .. g
            end
        end
    end
    eq(table.concat(leaked, ", "), "", "no unintended global variable writes in addon files")
end

---------------------------------------------------------------------------
-- Shared WoW mock harness for full-stack module tests
---------------------------------------------------------------------------
local function NewRegion(kind, parent)
    local r = {
        kind = kind,
        parent = parent,
        shown = true,
        enabled = true,
        points = {},
        width = 0,
        height = 0,
        text = "",
        scripts = {},
        events = {},
        children = {},
    }
    function r:SetSize(w, h) self.width, self.height = w, h end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
    function r:GetHeight()
        if self.height and self.height > 0 then return self.height end
        if self.kind == "FontString" then return 12 end
        return self.height or 0
    end
    function r:GetWidth() return self.width or 140 end
    function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function r:ClearAllPoints() self.points = {} end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:SetText(t) self.text = t end
    function r:GetText() return self.text end
    function r:SetJustifyH() end
    function r:SetJustifyV() end
    function r:SetWordWrap() end
    function r:SetMaxLines() end
    function r:SetTextColor() end
    function r:GetStringHeight() return (self.text ~= "" and 12) or 0 end
    function r:EnableMouse() end
    function r:SetMovable() end
    function r:RegisterForDrag() end
    function r:SetClampedToScreen() end
    function r:SetFrameStrata() end
    function r:SetFrameLevel() end
    function r:GetFrameLevel() return 1 end
    function r:SetBackdrop() end
    function r:SetBackdropColor() end
    function r:SetBackdropBorderColor() end
    function r:RegisterEvent(ev) self.events[ev] = true end
    function r:SetScript(name, fn) self.scripts[name] = fn end
    function r:GetScript(name) return self.scripts[name] end
    function r:RegisterForClicks() end
    function r:SetChecked(v) self.checked = v and true or false end
    function r:GetChecked() return self.checked == true end
    function r:Enable() self.enabled = true end
    function r:Disable() self.enabled = false end
    function r:SetTexture() end
    function r:SetColorTexture(cr, cg, cb, ca) self.color = { cr, cg, cb, ca } end
    function r:SetTexCoord() end
    function r:SetRotation() end
    function r:SetBlendMode() end
    function r:SetAlpha() end
    function r:SetVertexColor() end
    function r:SetAllPoints() end
    function r:SetHighlightTexture() end
    function r:SetStatusBarTexture() end
    function r:SetStatusBarColor() end
    function r:SetMinMaxValues() end
    function r:SetValue() end
    function r:SetScrollChild() end
    function r:SetMultiLine() end
    function r:SetAutoFocus() end
    function r:SetFontObject() end
    function r:SetFocus() end
    function r:ClearFocus() end
    function r:HighlightText() end
    function r:CreateFontString()
        local fs = NewRegion("FontString", self)
        self.children[#self.children + 1] = fs
        return fs
    end
    function r:CreateTexture()
        local tx = NewRegion("Texture", self)
        self.children[#self.children + 1] = tx
        return tx
    end
    function r:GetParent() return self.parent end
    function r:GetTop() return 800 end
    function r:GetBottom() return 800 - (self.height or 0) end
    function r:StartMoving() end
    function r:StopMovingOrSizing() end
    function r:GetPoint() return "TOPRIGHT", nil, "TOPRIGHT", -36, -150 end
    return r
end

UIParent = NewRegion("Frame")
UISpecialFrames = {}
local createdFrames = {}
function CreateFrame(kind, name, parent)
    local f = NewRegion(kind, parent or UIParent)
    f.name = name
    createdFrames[#createdFrames + 1] = f
    return f
end

GameTooltip = {
    lines = {},
    SetOwner = function(self) self.lines = {} end,
    AddLine = function(self, text) self.lines[#self.lines + 1] = text end,
    AddDoubleLine = function(self, l, r) self.lines[#self.lines + 1] = tostring(l) .. ":" .. tostring(r) end,
    Show = function() end,
    Hide = function() end,
}

local now = 100
function GetTime() return now end
C_Timer = { After = function() end }
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function() end }

local player = {
    name = "Stellar",
    faction = "Alliance",
    race = "Human",
    raceFile = "Human",
    raceID = 1,
    class = "Warrior",
    classFile = "WARRIOR",
    level = 20,
    mapID = 1429,
    x = 42.0,
    y = 65.0,
}

function UnitName(u) if u == "player" or not u then return player.name end end
function UnitFactionGroup(u) if u == "player" or not u then return player.faction end end
function UnitRace(u) if u == "player" or not u then return player.race, player.raceFile, player.raceID end end
function UnitClass(u) if u == "player" or not u then return player.class, player.classFile end end
function UnitLevel(u) if u == "player" or not u then return player.level end end
function UnitGUID(u) if u == "player" or not u then return "Player-1-00000001" end end
function UnitIsDeadOrGhost() return false end
function IsInGroup() return false end
function IsInRaid() return false end
function GetNumSubgroupMembers() return 0 end
function GetPlayerFacing() return 0 end

local bagItems = {}
local bagScanCalls = 0
local tooltipBagCalls = 0
local bagTooltips = {}
C_Container = {
    GetContainerNumSlots = function(bag)
        if bag == 0 then
            bagScanCalls = bagScanCalls + 1
            return 4
        end
        return 0
    end,
    GetContainerItemID = function(bag, slot)
        return bag == 0 and bagItems[slot] or nil
    end,
    GetContainerItemInfo = function(bag, slot)
        local id = bag == 0 and bagItems[slot]
        if not id then return nil end
        return { itemID = id, hyperlink = "|Hitem:" .. id .. "|h[Item " .. id .. "]|h" }
    end,
}
C_TooltipInfo = {
    GetBagItem = function(bag, slot)
        tooltipBagCalls = tooltipBagCalls + 1
        return bag == 0 and bagTooltips[slot] or nil
    end,
}

local completedQuests = {}
local activeQuestEntries = {}
local questObjectivesByID = {}
local pushableByQuest = {}
C_QuestLog = {
    IsQuestFlaggedCompleted = function(qid) return completedQuests[qid] == true end,
    GetNumQuestLogEntries = function() return #activeQuestEntries end,
    GetInfo = function(idx) return activeQuestEntries[idx] end,
    GetQuestObjectives = function(qid) return questObjectivesByID[qid] or {} end,
    IsPushableQuest = function(qid) return pushableByQuest[qid] == true end,
    GetMaxNumQuestsCanAccept = function() return 40 end,
}

C_Map = {
    GetBestMapForUnit = function() return player.mapID end,
    GetPlayerMapPosition = function(mapID)
        if mapID ~= player.mapID then return nil end
        return { GetXY = function() return player.x / 100, player.y / 100 end }
    end,
    GetMapWorldSize = function() return 1000, 1000 end,
    GetMapInfo = function(mapID) return { name = "Zone " .. tostring(mapID) } end,
}

-- Minimal QuestieDB mock
local mockQuests = {}
local mockNpcs = {}
local mockObjects = {}
local mockItems = {}
QuestDB = {
    QueryQuestSingle = function(qid, field)
        local q = mockQuests[qid]
        return q and q[field] or nil
    end,
    Get = function(qid, field)
        local q = mockQuests[qid]
        return q and q[field] or nil
    end,
    GetAllIds = function()
        local ids = {}
        for qid in pairs(mockQuests) do ids[#ids + 1] = qid end
        table.sort(ids)
        return ids
    end,
}
NpcDB = {
    QueryNPCSingle = function(id, field)
        local n = mockNpcs[id]
        return n and n[field] or nil
    end,
    Get = function(id, field)
        local n = mockNpcs[id]
        return n and n[field] or nil
    end,
}
ObjectDB = {
    QueryObjectSingle = function(id, field)
        local o = mockObjects[id]
        return o and o[field] or nil
    end,
    Get = function(id, field)
        local o = mockObjects[id]
        return o and o[field] or nil
    end,
}
ItemDB = {
    QueryItemSingle = function(id, field)
        local it = mockItems[id]
        return it and it[field] or nil
    end,
    Get = function(id, field)
        local it = mockItems[id]
        return it and it[field] or nil
    end,
}

local ZC = {}
assert(loadfile("ZoneClearer/SecretsData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/QuestData.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Pathfinder.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Router.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Arrow.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Trail.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/UI.lua"))("ZoneClearer", ZC)
assert(loadfile("ZoneClearer/Core.lua"))("ZoneClearer", ZC)

-- Trigger ADDON_LOADED to initialize defaults cleanly
local eventFrame
for _, f in ipairs(createdFrames) do
    if f.events and f.events.ADDON_LOADED and f.scripts.OnEvent then
        eventFrame = f
        break
    end
end
ok(eventFrame ~= nil, "Core eventFrame registered ADDON_LOADED")
ZoneClearerDB = nil
eventFrame.scripts.OnEvent(eventFrame, "ADDON_LOADED", "ZoneClearer")
ok(type(ZoneClearerDB) == "table", "ZoneClearerDB initialized")

---------------------------------------------------------------------------
-- 2. ApplyDefaults deep-copy verification
---------------------------------------------------------------------------
do
    ZoneClearerDB.flightNodes.names["Test Hub"] = true
    ZoneClearerDB = nil
    eventFrame.scripts.OnEvent(eventFrame, "ADDON_LOADED", "ZoneClearer")
    eq(ZoneClearerDB.flightNodes.names["Test Hub"], nil, "ApplyDefaults deep-copies nested flightNodes tables")
end

---------------------------------------------------------------------------
-- 3. Library Books: carry vs collected, capital routing, dungeon books, bag cache
---------------------------------------------------------------------------
do
    local SD = ZC.SecretsData
    local QD = ZC.QuestData

    -- Stormwind (1453) and Undercity (1458) must not expose LIBRARIAN NPCs as uncompletable secrets
    local swEntries = SD:GetEntriesForZone(1453, "Alliance")
    for _, e in ipairs(swEntries) do
        ok(e.kind ~= "LIBRARIAN" and e.id ~= "librarian_alliance", "Stormwind excludes Librarian from secrets list")
    end
    local ucEntries = SD:GetEntriesForZone(1458, "Horde")
    for _, e in ipairs(ucEntries) do
        ok(e.kind ~= "LIBRARIAN" and e.id ~= "librarian_horde", "Undercity excludes Librarian from secrets list")
    end

    local book01, book36, book38
    for _, e in ipairs(SD.ENTRIES) do
        if e.id == "book_01" then book01 = e end
        if e.id == "book_36" then book36 = e end
        if e.id == "book_38" then book38 = e end
    end
    ok(book01 ~= nil, "book_01 exists")
    eq(book36 and book36.inDungeon, true, "BRD library book_36 is marked inDungeon")
    eq(book38 and book38.inDungeon, true, "Stratholme library book_38 is marked inDungeon")

    -- Bag caching: EnsureBagsScanned only scans once until marked dirty
    bagItems = {}
    SD:MarkBagsDirty()
    local before = bagScanCalls
    SD:EnsureBagsScanned()
    SD:EnsureBagsScanned()
    eq(bagScanCalls - before, 1, "EnsureBagsScanned caches clean bag state")

    -- Loot book_01 (resolved via QuestDB objectives itemID 79005) in Elwynn Forest (mapID 1429)
    mockQuests[book01.questID] = { objectives = { nil, nil, { { 79005 } } } }
    QD.zoneIndexCache = {}
    bagItems = { [1] = 79005 }
    SD:MarkBagsDirty()
    SD:EnsureBagsScanned()
    eq(SD:IsCollected(book01), false, "book in bags is not yet marked collected before Librarian turn-in")
    eq(SD:IsCarrying(book01, {}), true, "book in bags is marked carrying")

    local elwynnScan = QD:ScanZone(1429, { includeSecrets = true, includeFlights = false })
    eq(elwynnScan.stats.secretsDone, 0, "carrying book does not inflate secretsDone before turn-in")
    eq(elwynnScan.booksInBags, 1, "ScanZone records carried book count in booksInBags")
    local hasPickup, hasOutboundTurnin = false, false
    for _, s in ipairs(elwynnScan.stops) do
        if s.id == "secret_book_01" then hasPickup = true end
    end
    for _, ob in ipairs(elwynnScan.outboundStops) do
        if ob.id == "bookturnin_book_01" and ob.destMapID == 1453 then hasOutboundTurnin = true end
    end
    eq(hasPickup, false, "carried book is no longer routed as a world pickup")
    eq(hasOutboundTurnin, true, "carried book creates an outbound turn-in stop to Stormwind")

    -- Entering Stormwind (mapID 1453) routes directly to Garion Wendell as a local stop
    local swScan = QD:ScanZone(1453, { includeSecrets = true, includeFlights = false })
    local libStop
    for _, s in ipairs(swScan.stops) do
        if s.id == "bookturnin_librarian" then libStop = s end
    end
    ok(libStop ~= nil, "Stormwind routes carried book to Garion Wendell as a local stop")
    eq(libStop and libStop.kind, "BOOK", "Librarian turn-in stop uses BOOK icon/kind")

    -- Turning in book01.questID marks book_01 collected and clears carry state
    bagItems = {}
    completedQuests[book01.questID] = true
    SD:MarkBagsDirty()
    SD:EnsureBagsScanned()
    eq(SD:IsCollected(book01), true, "completed Librarian quest marks book collected")
    eq(SD:IsCarrying(book01, {}), false, "completed Librarian quest clears carrying state")
    completedQuests[book01.questID] = nil
    mockQuests[book01.questID] = nil
    QD.zoneIndexCache = {}

    -- Dungeon books respect includeDungeons in Burning Steppes (1428, book_36)
    local steppesNoDung = QD:ScanZone(1428, { includeSecrets = true, includeDungeons = false, includeFlights = false })
    local found36 = false
    for _, s in ipairs(steppesNoDung.stops) do
        if s.id == "secret_book_36" then found36 = true end
    end
    eq(found36, false, "BRD book_36 is excluded from open-world route when includeDungeons is off")

    local steppesWithDung = QD:ScanZone(1428, { includeSecrets = true, includeDungeons = true, includeFlights = false })
    for _, s in ipairs(steppesWithDung.stops) do
        if s.id == "secret_book_36" then found36 = true end
    end
    eq(found36, true, "BRD book_36 is included when includeDungeons is on")
end

---------------------------------------------------------------------------
-- 4. Objective substring collisions, kill-credit area hull, and C_SkillInfo
---------------------------------------------------------------------------
do
    local QD = ZC.QuestData
    -- Tirisfal Glades areaID = 85 (mapID 1420), Feralas areaID = 357 (mapID 1444), Mulgore areaID = 215 (mapID 1412)
    mockNpcs[1504] = { name = "Night Web Spider", spawns = { [85] = { { 30, 30 } } } }
    mockNpcs[1505] = { name = "Young Night Web Spider", spawns = { [85] = { { 35, 35 } } } }
    mockNpcs[1701] = { name = "Gordunni Ogre", spawns = { [357] = { { 75, 30 } } } }
    mockNpcs[1702] = { name = "Gordunni Ogre Mage", spawns = { [357] = { { 76, 32 } } } }

    mockQuests[9001] = {
        name = "Night Web Hollow",
        objectives = { { { 1504 }, { 1505 } }, nil, nil, nil, nil },
    }
    questObjectivesByID[9001] = {
        { text = "Young Night Web Spider slain: 10/10", finished = true, numFulfilled = 10, numRequired = 10 },
        { text = "Night Web Spider slain: 0/8", finished = false, numFulfilled = 0, numRequired = 8 },
    }
    local stops9001 = QD:GetObjectiveStopsInMap(9001, 1420, questObjectivesByID[9001])
    eq(#stops9001, 1, "prefix collision keeps unfinished Night Web Spider stop while dropping finished Young Night Web Spider")
    eq(stops9001[1] and stops9001[1].sublabel, "Slay Night Web Spider", "remaining stop is Night Web Spider")

    mockQuests[9002] = {
        name = "The Gordunni Threat",
        objectives = { { { 1701 }, { 1702 } }, nil, nil, nil, nil },
    }
    questObjectivesByID[9002] = {
        { text = "Gordunni Ogre Mage slain: 5/5", finished = true, numFulfilled = 5, numRequired = 5 },
        { text = "Gordunni Ogre slain: 0/5", finished = false, numFulfilled = 0, numRequired = 5 },
    }
    local stops9002 = QD:GetObjectiveStopsInMap(9002, 1444, questObjectivesByID[9002])
    eq(#stops9002, 1, "suffix collision keeps unfinished Gordunni Ogre stop while dropping finished Gordunni Ogre Mage")
    eq(stops9002[1] and stops9002[1].sublabel, "Slay Gordunni Ogre", "remaining stop is Gordunni Ogre")

    -- Kill-credit (obj[5]) wide spawn area hull in Mulgore (areaID 215, mapID 1412)
    mockNpcs[1801] = { name = "Bristleback Invader", spawns = { [215] = { { 20, 20 }, { 20, 60 } } } }
    mockNpcs[1802] = { name = "Bristleback Pillager", spawns = { [215] = { { 60, 20 }, { 60, 60 } } } }
    mockQuests[9003] = {
        name = "Break the Siege",
        objectives = { nil, nil, nil, nil, { { { 1801, 1802 }, 1801, "Bristleback Raiders" } } },
    }
    questObjectivesByID[9003] = {
        { text = "Bristleback Raiders slain: 1/8", finished = false, numFulfilled = 1, numRequired = 8 },
    }
    local stops9003 = QD:GetObjectiveStopsInMap(9003, 1412, questObjectivesByID[9003])
    eq(#stops9003, 1, "kill-credit objective creates stop in map")
    local pts = QD:ObjectiveAreaPoints(stops9003[1], 1412)
    eq(pts and #pts, 4, "ObjectiveAreaPoints collects spawns across all NPCs in kill-credit obj[5]")
    stops9003[1].areaPoints = pts
    eq(ZC.Arrow:IsInsideObjectiveArea(stops9003[1], 1412, 40, 40), true, "player inside wide kill-credit hull triggers green in-area orb")
    mockQuests[9001], mockQuests[9002], mockQuests[9003] = nil, nil, nil
    QD.zoneIndexCache = {}

    -- C_SkillInfo non-intrusive read + re-collapse when collapsed header hides skill
    local expandCalls, collapseCalls = 0, 0
    local headerCollapsed = false
    _G.C_SkillInfo = {
        GetNumSkillLines = function() return headerCollapsed and 1 or 2 end,
        GetSkillLineInfo = function(i)
            if i == 1 then
                return { name = "Professions", isHeader = true, isCollapsed = headerCollapsed }
            elseif i == 2 and not headerCollapsed then
                return { name = "Herbalism", isHeader = false, skillID = 182, rank = 125 }
            end
        end,
        ExpandSkillHeader = function()
            expandCalls = expandCalls + 1
            headerCollapsed = false
        end,
        CollapseSkillHeader = function()
            collapseCalls = collapseCalls + 1
            headerCollapsed = true
        end,
    }
    eq(QD:GetPlayerSkillRank(182), 125, "reads Herbalism rank when header is already expanded")
    eq(expandCalls, 0, "does not call ExpandSkillHeader when skill is already visible")
    headerCollapsed = true
    eq(QD:GetPlayerSkillRank(182), 125, "expands collapsed header to find hidden Herbalism skill")
    eq(expandCalls, 1, "expanded collapsed header once")
    eq(collapseCalls, 1, "restored collapsed header via CollapseSkillHeader")
    _G.C_SkillInfo = nil
end

---------------------------------------------------------------------------
-- 5. Open-path 2-opt final stop optimization & SuggestNextZones eligibility
---------------------------------------------------------------------------
do
    -- Player at (0, 50). Stop A is an inline objective at (8, 50) (dist 80y on 1000x1000 map).
    -- Stop B is a turn-in at (10, 50) (dist 100y, greedy score 100 * 0.78 = 78 < 80!).
    -- Greedy picks B then A (100 + 20 = 120y), whereas A then B is strictly inline (80 + 20 = 100y).
    local twoStops = {
        { id = "obj_inline", kind = "OBJECTIVE", questID = 1, name = "Inline Objective", x = 8, y = 50 },
        { id = "turnin_far", kind = "TURNIN", questID = 2, name = "Farther Turn-In", x = 10, y = 50 },
    }
    local solved = ZC.Router:Solve(1429, twoStops, 0, 50, {}, nil, { current = 2, max = 40 })
    eq(solved[1] and solved[1].id, "obj_inline", "open-path 2-opt swaps final stop in 2-stop route to avoid backtracking")
    eq(solved[2] and solved[2].id, "turnin_far", "farther turn-in comes second after inline objective")

    -- Darkspear Islands is flagged as a battleground in FOREVER_ZONES
    local dsZone
    for _, z in ipairs(ZC.QuestData.FOREVER_ZONES) do
        if z.mapID == 2524 then dsZone = z end
    end
    eq(dsZone and dsZone.isBattleground, true, "Darkspear Islands (mapID 2524) is flagged isBattleground")

    -- SuggestNextZones filters out opposite-faction, wrong-class, repeatable, and battleground zones
    -- AreaIDs: Barrens=17, Teldrassil=141, Darkspear Islands=16606, Duskwood=10
    player.faction = "Alliance"
    player.classFile = "WARRIOR"
    player.level = 20
    mockNpcs[2001] = { name = "Horde Chief", spawns = { [17] = { { 50, 50 } } } }
    mockNpcs[2002] = { name = "Druid Trainer", spawns = { [141] = { { 50, 50 } } } }
    mockNpcs[2003] = { name = "BG Commander", spawns = { [16606] = { { 50, 50 } } } }
    mockNpcs[2004] = { name = "Duskwood Watchman", spawns = { [10] = { { 50, 50 } } } }

    mockQuests = {
        [9101] = { name = "Horde Only", questLevel = 20, requiredRaces = 178, startedBy = { { 2001 } } },
        [9102] = { name = "Druid Only", questLevel = 20, requiredClasses = 1024, startedBy = { { 2002 } } },
        [9103] = { name = "BG Repeatable", questLevel = 20, specialFlags = 1, startedBy = { { 2003 } } },
        [9104] = { name = "BG Normal", questLevel = 20, startedBy = { { 2003 } } },
        [9105] = { name = "Duskwood Patrol", questLevel = 21, startedBy = { { 2004 } } },
    }
    ZC.QuestData.zoneIndexCache = {}

    ZoneClearerDB.includeDungeons = false
    local suggestions = ZC.Router:SuggestNextZones({ mapID = 1429, outboundStops = {} }, 20, 4)
    eq(#suggestions, 1, "SuggestNextZones excludes Horde, Druid, repeatable, and battleground quests")
    eq(suggestions[1] and suggestions[1].mapID, 1431, "SuggestNextZones recommends eligible Duskwood zone")
    mockQuests = {}
    ZC.QuestData.zoneIndexCache = {}
end

---------------------------------------------------------------------------
-- 6. Outbound pinning while local stops remain, SkipStop guards, /zc flights, periodic skip
---------------------------------------------------------------------------
do
    -- Set up 1 local quest stop in Elwynn (areaID 12, mapID 1429) and 1 outbound turn-in to Westfall (areaID 40, mapID 1436)
    mockNpcs[3001] = { name = "Marshal Dughan", spawns = { [12] = { { 42, 64 } } } }
    mockNpcs[3002] = { name = "Gryan Stoutmantle", spawns = { [40] = { { 56, 47 } } } }
    mockQuests = {
        [9201] = { name = "Local Patrol", questLevel = 10, zoneOrSort = 12, startedBy = { { 3001 } }, finishedBy = { { 3001 } } },
        [9202] = { name = "Report to Gryan", questLevel = 12, zoneOrSort = 12, finishedBy = { { 3002 } } },
    }
    ZC.QuestData.zoneIndexCache = {}
    activeQuestEntries = {
        { title = "Report to Gryan", questID = 9202, isComplete = 1, isHeader = false },
    }
    questObjectivesByID[9202] = {}
    player.mapID, player.x, player.y = 1429, 42.0, 65.0
    ZoneClearerDB.targetMapID = 1429
    ZoneClearerDB.noBreadcrumbs = true
    ZoneClearerDB.includeFlights = false
    ZoneClearerDB.includeSecrets = false

    ZC:Refresh()
    eq(#ZC.lastRoute, 1, "local stop remains in route")
    eq(#(ZC.lastScan.outboundStops or {}), 1, "outbound turn-in is held in outboundStops")
    eq(ZC.lastArrowTarget and ZC.lastArrowTarget.id, "pickup_q9201", "arrow defaults to local stop")

    -- Pin the outbound stop while local stops remain
    local obStop = ZC.lastScan.outboundStops[1]
    ZC:PinStop(obStop)
    eq(ZC.pinnedStopID, obStop.id, "outbound stop ID is pinned")
    eq(ZC.lastArrowTarget and ZC.lastArrowTarget.id, obStop.id, "arrow switches to pinned outbound stop even while local stops remain")
    local obRowText = ZC.UI.outboundRows[1].text:GetText()
    ok(obRowText and obRowText:find("%[PIN%]") ~= nil, "outbound row shows [PIN] indicator when pinned")

    -- Click again to unpin
    ZC:PinStop(obStop)
    eq(ZC.pinnedStopID, nil, "second click unpins outbound stop")
    eq(ZC.lastArrowTarget and ZC.lastArrowTarget.id, "pickup_q9201", "unpinning restores arrow to local route")

    -- Guard SkipStop against CORPSE and leaderSynth stops
    ZC:SkipStop({ id = "player_corpse", kind = "CORPSE", name = "Your corpse" })
    eq(ZoneClearerDB.ignoredStops["player_corpse"], nil, "SkipStop ignores CORPSE stop")
    ZC:SkipStop({ id = "synth_1", kind = "OBJECTIVE", name = "Leader Target", leaderSynth = true })
    eq(ZoneClearerDB.ignoredStops["synth_1"], nil, "SkipStop ignores leaderSynth stop")

    -- /zc flights opens Checklist and switches tab without closing an already-open Checklist
    ZC.UI:OpenChecklistTab("QUESTS")
    eq(ZC.UI.checklist:IsShown(), true, "checklist opened on QUESTS")
    eq(ZC.UI.clTabBtns["QUESTS"].enabled, false, "active QUESTS tab button is disabled/selected")
    SlashCmdList["ZONECLEARER"]("flights")
    eq(ZC.UI.checklist:IsShown(), true, "/zc flights keeps an open checklist visible")
    eq(ZC.UI.clTab, "FLIGHTS", "/zc flights switches tab to FLIGHTS")
    eq(ZC.UI.clTabBtns["FLIGHTS"].enabled, false, "FLIGHTS tab button is marked active")
    eq(ZC.UI.clTabBtns["QUESTS"].enabled, true, "QUESTS tab button is re-enabled")

    -- Esc-to-close registration deduplication
    ZC.UI:CreateZonePicker()
    local counts = {}
    for _, frameName in ipairs(UISpecialFrames) do
        counts[frameName] = (counts[frameName] or 0) + 1
    end
    eq(counts["ZoneClearerChecklistFrame"], 1, "Checklist registered in UISpecialFrames once")
    eq(counts["ZoneClearerZonePicker"], 1, "ZonePicker registered in UISpecialFrames once")

    -- Stationary periodic refresh skip
    ZC.UI.tracker:Show()
    ZC:Refresh()
    eq(ZC:ShouldRunPeriodicRefresh(), false, "stationary player skips 1 Hz periodic refresh")
    player.x = player.x + 1.0 -- 10 yards on 1000x1000 map
    eq(ZC:ShouldRunPeriodicRefresh(), true, "moving >= 2 yards enables periodic refresh")

    activeQuestEntries = {}
    mockQuests = {}
    ZC.QuestData.zoneIndexCache = {}
end

---------------------------------------------------------------------------
-- 7. Party Sync surname safety, follower distYards, and low-ID QUEST_ACCEPTED
---------------------------------------------------------------------------
do
    local Sync = ZC.Sync
    eq(Sync.NamesMatch("Sir Reginald", "Sir Gawain"), false, "two-word Forever names with different surnames do not match")
    eq(Sync.NamesMatch("Sir Reginald", "Sir Reginald"), true, "identical two-word Forever names match")
    eq(Sync.NamesMatch("Stellar Taygar", "Stellar"), true, "two-word name still matches single-word short name")
    eq(Sync.NamesMatch("Stellar-Forever", "Stellar"), true, "realm-qualified name matches short name")

    -- Follower distYards on leaderSynth and leaderAdjusted stops
    local localRoute = {
        { id = "obj_q100_1", kind = "OBJECTIVE", questID = 100, name = "Kobolds", x = 10, y = 50, distYards = 100 },
    }
    local adjusted = Sync.ApplyLeaderPlan(localRoute, { "q100" }, { canon = "q100", kind = "OBJECTIVE", x = 20, y = 50, title = "Kobolds", from = "Leader" }, 1429, "Leader", 0, 50)
    eq(adjusted[1] and adjusted[1].x, 20, "leaderAdjusted updates follower stop X")
    eq(math.floor((adjusted[1].distYards or 0) + 0.5), 200, "leaderAdjusted recomputes distYards from follower position")

    local synth = Sync.ApplyLeaderPlan({}, nil, { canon = "q200", kind = "OBJECTIVE", x = 30, y = 50, title = "Bandits", from = "Leader" }, 1429, "Leader", 0, 50)
    eq(synth[1] and synth[1].leaderSynth, true, "synthesized leader stop created when follower lacks stop")
    eq(math.floor((synth[1].distYards or 0) + 0.5), 300, "leaderSynth computes distYards from follower position")

    -- Low-ID QUEST_ACCEPTED(logIndex, questID): e.g. Westfall quest 12 at row 1
    ZoneClearerDB.syncGroup = true
    function IsInGroup() return true end
    function GetNumSubgroupMembers() return 1 end
    function UnitName(u)
        if u == "party1" then return "Ally" end
        return player.name
    end
    Sync.peers["Ally"] = { name = "Ally", display = "Ally", zone = 1436, active = {}, completed = {}, seen = now }
    activeQuestEntries = {
        { title = "The People's Militia", questID = 12, isHeader = false },
    }
    pushableByQuest = { [12] = true }
    Sync.MarkShareDirty()
    eq(Sync.OnQuestAccepted(1, 12), true, "QUEST_ACCEPTED(logIndex, questID) schedules share for low questID 12")
    eq(Sync.OnQuestAccepted(12, 99), false, "QUEST_ACCEPTED(logIndex, questID) uses arg2 questID rather than arg1 logIndex")

    -- Restore solo state
    Sync.peers = {}
    ZoneClearerDB.syncGroup = false
    function IsInGroup() return false end
    function GetNumSubgroupMembers() return 0 end
    function UnitName(u) if u == "player" or not u then return player.name end end
    activeQuestEntries = {}
    pushableByQuest = {}
end

---------------------------------------------------------------------------
-- 8. Arrow bag timer slot caching
---------------------------------------------------------------------------
do
    local questSlots = {}
    C_Container.GetContainerItemQuestInfo = function(bag, slot)
        return { isQuestItem = (bag == 0 and questSlots[slot] == true) }
    end

    bagItems = { [1] = 1234 }
    questSlots = { [1] = true }
    bagTooltips = { [1] = { lines = { { leftText = "Plain Quest Note" } } } }
    ZC.Arrow:MarkBagTimersDirty()
    bagScanCalls = 0
    tooltipBagCalls = 0
    local found1 = ZC.Arrow:ScanTimedQuestItems()
    eq(#found1, 0, "untimed quest item yields 0 timed quest items")
    ok(bagScanCalls > 0 and tooltipBagCalls == 1, "initial dirty bag timer scan inspected quest item slot")

    bagScanCalls = 0
    tooltipBagCalls = 0
    local found2 = ZC.Arrow:ScanTimedQuestItems()
    eq(#found2, 0, "cached empty timed item slots yield 0 items")
    eq(bagScanCalls, 0, "subsequent 1 Hz ticks perform 0 bag slot enumerations when no timed quest items are carried")
    eq(tooltipBagCalls, 0, "subsequent 1 Hz ticks perform 0 tooltip scans when no timed quest items are carried")

    -- Adding a timed quest item and marking dirty refreshes only that slot on later ticks
    bagItems = { [1] = 1234, [2] = 5678 }
    questSlots = { [1] = true, [2] = true }
    bagTooltips = {
        [1] = { lines = { { leftText = "Plain Quest Note" } } },
        [2] = { lines = { { leftText = "Timed Flare" }, { leftText = "Duration: 14 min" } } },
    }
    ZC.Arrow:MarkBagTimersDirty()
    local found3 = ZC.Arrow:ScanTimedQuestItems()
    eq(#found3, 1, "dirty scan discovers newly looted timed quest item")
    eq(found3[1].label, "Duration: 14 min", "reads remaining duration label from tooltip")

    bagScanCalls = 0
    tooltipBagCalls = 0
    local found4 = ZC.Arrow:ScanTimedQuestItems()
    eq(#found4, 1, "cached slot refreshes active timed quest item")
    eq(bagScanCalls, 0, "subsequent ticks skip full bag enumeration")
    eq(tooltipBagCalls, 1, "subsequent ticks only inspect the 1 known timed-item slot")
end

print(string.format("audit_fixes_test: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
