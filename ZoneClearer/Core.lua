local addonName, ZC = ...

local DEFAULTS = {
    targetMapID = nil,
    includeQuests = true,
    includeSecrets = true,
    includeGray = true,
    includeGroup = false,
    includeDungeons = false,
    noBreadcrumbs = true,
    showArrow = true,
    showTracker = true,
    showWorldMap = true,
    showMinimapRoute = true,
    guidancePaused = false,
    ignoredStops = {},
    collectedSecrets = {},
    includeFlights = true,
    syncGroup = true,
    minimapAngle = 220,
    minimapHide = false,
    showTrail = true,
    includeRecipes = true,
    recipesVendor = true,
    recipesDrops = true,
    recipesQuests = true,
    recipesMyProfOnly = true,
    knownRecipes = {},
    bankItems = {},
    includePets = true,
    petsVendor = true,
    petsDrops = true,
    petsQuests = true,
    knownPets = {},
    includeTrainers = false,
    trainersMyProfOnly = true,
    knownTrainers = {},
    flightNodes = { names = {}, npcs = {}, keys = {}, scanned = false },
    suppressedQuests = {},
    suppressedLog = {},
    hubRouting = true,
    guardDirections = true,
    quietCombat = true,
    followMyRoute = true,
    sharedSkip = true,
    zoneOverview = {},
    overviewBackground = true,
    overviewSort = "name",
    overviewHideCleared = false,
    showPins = true,
    celebrateZone = true,
    tourDone = false,
    seenTips = {},
    showZoneRep = false,
    showPeerProgress = true,
    hunterSupplies = true,
    ammoThreshold = 400,
    debugLogging = true,
}

local function DeepCopyTable(src)
    local out = {}
    for k, v in pairs(src) do
        out[k] = (type(v) == "table") and DeepCopyTable(v) or v
    end
    return out
end

local function ApplyDefaults(db)
    for k, v in pairs(DEFAULTS) do
        if db[k] == nil then
            if type(v) == "table" then
                db[k] = DeepCopyTable(v)
            else
                db[k] = v
            end
        end
    end
end

-- Existing characters keep My Professions Only / All Professions from the old checkbox.
function ZC:MigrateSavedVariables()
    local db = ZoneClearerDB
    if not db then return end
    if db.includeQuests == nil then db.includeQuests = true end
    if db.recipesProfession == nil then
        db.recipesProfession = (db.recipesMyProfOnly == false) and "all" or "mine"
    end
    if db.trainersProfession == nil then
        db.trainersProfession = (db.trainersMyProfOnly == false) and "all" or "mine"
    end
    if type(db.bankItems) ~= "table" then db.bankItems = {} end
    if type(db.suppressedQuests) ~= "table" then db.suppressedQuests = {} end
    if type(db.suppressedLog) ~= "table" then db.suppressedLog = {} end
    if type(db.zoneOverview) ~= "table" then db.zoneOverview = {} end
    if db.hubRouting == nil then db.hubRouting = true end
    if db.quietCombat == nil then db.quietCombat = true end
    if db.followMyRoute == nil then db.followMyRoute = true end
    if db.sharedSkip == nil then db.sharedSkip = true end
    if db.overviewBackground == nil then db.overviewBackground = true end
    if db.overviewSort ~= "left" then db.overviewSort = "name" end
    if db.overviewHideCleared == nil then db.overviewHideCleared = false end
    if db.showPins == nil then db.showPins = true end
    if db.showWorldMap == nil then db.showWorldMap = true end
    if db.showMinimapRoute == nil then db.showMinimapRoute = true end
    if db.guidancePaused == nil then db.guidancePaused = false end
    if db.celebrateZone == nil then db.celebrateZone = true end
    if type(db.seenTips) ~= "table" then db.seenTips = {} end
    if type(db.zonePaceByMap) ~= "table" then db.zonePaceByMap = {} end
    if db.showZoneRep == nil then db.showZoneRep = false end
    self:RestoreMarkerNameplates()
    if db.showPeerProgress == nil then db.showPeerProgress = true end
    if db.hunterSupplies == nil then db.hunterSupplies = true end
    if db.ammoThreshold == nil then db.ammoThreshold = 400 end
    if db.debugLogging == nil then db.debugLogging = true end
    -- Older saves wrote Party Sync off as the default, so a saved false cannot
    -- be told apart from an explicit off. Turn it on once, then leave later
    -- choices alone.
    if db.syncGroupDefaultOn1206 ~= true then
        db.syncGroup = true
        db.syncGroupDefaultOn1206 = true
    end
end

-- The old marker option could turn friendly nameplates on. Put those settings
-- back, then drop the saved marker keys.
function ZC:RestoreMarkerNameplates()
    local db = ZoneClearerDB
    if not db then return end
    if type(InCombatLockdown) == "function" then
        local ok, locked = pcall(InCombatLockdown)
        if ok and locked then
            self._restoreNameplates = true
            return
        end
    end
    local prev = db.markerNameplatePrev
    if type(prev) == "table" then
        for name, value in pairs(prev) do
            if C_CVar and type(C_CVar.SetCVar) == "function" then
                pcall(C_CVar.SetCVar, name, tostring(value))
            elseif type(SetCVar) == "function" then
                pcall(SetCVar, name, tostring(value))
            end
        end
    end
    db.markerNameplatePrev = nil
    db.markNextTarget = nil
    db.markInGroup = nil
    db.showFriendlyNameplates = nil
    self._restoreNameplates = nil
end

local CATEGORY_ORDER = { "quests", "secrets", "recipes", "pets", "trainers" }

function ZC:IsCategoryOn(cat)
    local db = ZoneClearerDB
    if not db then return cat ~= "trainers" end
    if cat == "quests" then return db.includeQuests ~= false end
    if cat == "secrets" then return db.includeSecrets ~= false end
    if cat == "recipes" then return db.includeRecipes ~= false end
    if cat == "pets" then return db.includePets ~= false end
    if cat == "trainers" then return db.includeTrainers == true end
    return false
end

function ZC:GetCategoryMix()
    return {
        quests = self:IsCategoryOn("quests"),
        secrets = self:IsCategoryOn("secrets"),
        recipes = self:IsCategoryOn("recipes"),
        pets = self:IsCategoryOn("pets"),
        trainers = self:IsCategoryOn("trainers"),
    }
end

function ZC:SetCategoryOn(cat, on, opts)
    opts = opts or {}
    if not ZoneClearerDB then return end
    on = on and true or false
    if cat == "quests" then
        ZoneClearerDB.includeQuests = on
    elseif cat == "secrets" then
        ZoneClearerDB.includeSecrets = on
    elseif cat == "recipes" then
        ZoneClearerDB.includeRecipes = on
    elseif cat == "pets" then
        ZoneClearerDB.includePets = on
    elseif cat == "trainers" then
        ZoneClearerDB.includeTrainers = on
    else
        return
    end
    if not opts.keepSolo then
        ZoneClearerDB.categorySolo = nil
    end
    if not opts.skipRefresh and self.Refresh then self:Refresh() end
end

function ZC:ApplyCategoryMix(mix)
    mix = mix or {}
    for i = 1, #CATEGORY_ORDER do
        local cat = CATEGORY_ORDER[i]
        self:SetCategoryOn(cat, mix[cat] == true, { keepSolo = true, skipRefresh = true })
    end
end

-- Left-click a visible progress bar: hide / disable that category. Re-enable it in Filters.
function ZC:ToggleCategory(cat)
    self:SetCategoryOn(cat, not self:IsCategoryOn(cat), { keepSolo = true })
end

-- Right-click a progress bar: solo that category, or restore the pre-solo mix.
-- Switching solo to another bar keeps the original pre-solo mix for a later restore.
function ZC:SoloCategory(cat)
    if not ZoneClearerDB then return end
    local solo = ZoneClearerDB.categorySolo
    if type(solo) == "table" and solo.origin == cat and type(solo.previous) == "table" then
        self:ApplyCategoryMix(solo.previous)
        ZoneClearerDB.categorySolo = nil
    else
        if type(solo) ~= "table" or type(solo.previous) ~= "table" then
            ZoneClearerDB.categorySolo = { origin = cat, previous = self:GetCategoryMix() }
        else
            solo.origin = cat
        end
        for i = 1, #CATEGORY_ORDER do
            local other = CATEGORY_ORDER[i]
            self:SetCategoryOn(other, other == cat, { keepSolo = true, skipRefresh = true })
        end
    end
    if self.Refresh then self:Refresh() end
end

function ZC:IsCategorySoloOrigin(cat)
    local solo = ZoneClearerDB and ZoneClearerDB.categorySolo
    return type(solo) == "table" and solo.origin == cat
end

function ZC:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cFFFFD100[ZoneClearer]|r " .. tostring(msg))
end

function ZC:PrintHelp()
    self:Print("ZoneClearer help")
    self:Print("/zc shows or hides the tracker. /zc zone locks the zone you are in.")
    self:Print("/zc checklist opens the zone list. /zc overview shows what is left in each zone.")
    self:Print("/zc skip skips the current stop. /zc options opens settings.")
    self:Print("/zc filters opens the filter panel. /zc tour replays the short tour. /zc help shows this list again.")
    self:Print("/zc arrow shows or hides the arrow. /zc worldmap and /zc minimaproute show or hide the map route. /zc pause hides guidance until you use it again.")
    self:Print("/zc sync shares party progress. /zc hidden explains quests that are not on the route.")
    self:Print("Thank you to |cFFFFE8A3cjber|r and |cFFFFE8A3Shortest Path Forever|r for the walking path data.")
    self:Print("Quest data comes from |cFFFFE8A3QuestieDB|r.")
    self:Print("Respawn times are Classic estimates from |cFFFFE8A3CMaNGOS classic-db|r.")
end

-- Player-facing version always comes from ZoneClearer.toc, so a later build
-- does not keep printing an old hardcoded number.
function ZC:GetAddonVersion()
    local ver
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        local ok, v = pcall(C_AddOns.GetAddOnMetadata, addonName, "Version")
        if ok then ver = v end
    elseif GetAddOnMetadata then
        local ok, v = pcall(GetAddOnMetadata, addonName, "Version")
        if ok then ver = v end
    end
    if type(ver) == "string" and ver ~= "" then return ver end
    return "?"
end

function ZC:SetTargetZone(uiMapID)
    if not uiMapID then return end
    ZoneClearerDB.targetMapID = uiMapID
    self.pinnedStopID = nil
    self.lockedTopID = nil
    self:Print("Locked zone to: |cFFFFE8A3" .. self.QuestData:GetZoneName(uiMapID) .. "|r")
    self:Refresh()
end

function ZC:LockToCurrentZone()
    local curMap = self.QuestData:GetPlayerZoneMap()
    if not curMap and ZoneClearerDB and ZoneClearerDB.targetMapID then
        self:Print("Current zone map is unclear here (continent/cave map); keeping " .. self.QuestData:GetZoneName(ZoneClearerDB.targetMapID) .. ".")
        self:Refresh()
        return
    end
    if curMap then
        self:SetTargetZone(curMap)
    else
        self:Print("Could not detect current zone map.")
    end
end

-- v1.5.0: left-click toggles focus; focusing again unpins and returns to auto #1.
function ZC:PinStop(stop)
    if not stop then return end
    -- A world drop has no fixed place to walk to.
    if stop.worldDrop or (stop.recipeEntry and stop.recipeEntry.worldDrop) or (stop.petEntry and stop.petEntry.worldDrop) then
        return
    end
    if stop.x == nil or stop.y == nil then return end
    if self.pinnedStopID == stop.id then
        self.pinnedStopID = nil
        self.lockedTopID = nil
    else
        self.pinnedStopID = stop.id
    end
    self.lastRouteSignature = nil
    self:Refresh()
end

-- Clear focus if the focused stop is gone (completed, skipped, filtered) .
function ZC:ValidatePin(scan, route)
    if not self.pinnedStopID then return end
    local found = false
    for _, list in ipairs({ route or {}, (scan and scan.stops) or {}, (scan and scan.outboundStops) or {} }) do
        for i = 1, #list do
            if list[i].id == self.pinnedStopID then found = true end
        end
    end
    if not found or (ZoneClearerDB.ignoredStops and ZoneClearerDB.ignoredStops[self.pinnedStopID]) then
        self.pinnedStopID = nil
    end
end

function ZC:CanSkipStop(stop)
    if not stop or not stop.id then return false end
    if stop.kind == "CORPSE" or stop.id == "player_corpse" or stop.leaderSynth then return false end
    return true
end

function ZC:SkipStop(stop, quiet)
    if not self:CanSkipStop(stop) then return false end
    ZoneClearerDB.ignoredStops[stop.id] = true
    if self.pinnedStopID == stop.id then self.pinnedStopID = nil end
    if self.lockedTopID == stop.id then self.lockedTopID = nil end
    if not quiet then self:Print("Skipped: " .. (stop.name or stop.id)) end
    if quiet then return true end
    if ZoneClearerDB.sharedSkip ~= false and self.Sync and self.Sync.BroadcastSkips then
        self.Sync.BroadcastSkips()
    end
    self:Refresh()
    return true
end

-- Checklist rows name a quest, not one route stop. Skip every real stop for that
-- quest, including objective stops whose ids are longer than obj_q<id>.
function ZC:SkipQuestStops(questID, name)
    questID = tonumber(questID)
    if not questID or not ZoneClearerDB then return 0 end
    local scan = self.lastScan
    local lists = {
        scan and scan.stops,
        scan and scan.outboundStops,
        self.lastRoute,
    }
    local seen, count = {}, 0
    for li = 1, #lists do
        local list = lists[li]
        if type(list) == "table" then
            for i = 1, #list do
                local stop = list[i]
                if stop and tonumber(stop.questID) == questID and not seen[stop.id] and self:CanSkipStop(stop) then
                    seen[stop.id] = true
                    if self:SkipStop(stop, true) then count = count + 1 end
                end
            end
        end
    end
    if count == 0 then
        local fallback = {
            { id = "pickup_q" .. questID, questID = questID, name = name, kind = "PICKUP" },
            { id = "turnin_q" .. questID, questID = questID, name = name, kind = "TURNIN" },
        }
        for i = 1, #fallback do
            if self:SkipStop(fallback[i], true) then count = count + 1 end
        end
    end
    if count > 0 then
        self:Print("Skipped: " .. (name or ("quest " .. questID)))
        if ZoneClearerDB.sharedSkip ~= false and self.Sync and self.Sync.BroadcastSkips then
            self.Sync.BroadcastSkips()
        end
        self:Refresh()
    end
    return count
end

function ZC:RememberZoneOverview(scan)
    if not scan or not scan.mapID or not ZoneClearerDB then return end
    ZoneClearerDB.zoneOverview = ZoneClearerDB.zoneOverview or {}
    local stats = scan.stats or {}
    ZoneClearerDB.zoneOverview[scan.mapID] = {
        name = scan.zoneName,
        questsLeft = math.max(0, (stats.questsTotal or 0) - (stats.questsDone or 0)),
        booksLeft = math.max(0, (stats.secretsTotal or 0) - (stats.secretsDone or 0)),
        recipesLeft = math.max(0, (stats.recipesTotal or 0) - (stats.recipesDone or 0)),
        petsLeft = math.max(0, (stats.petsTotal or 0) - (stats.petsDone or 0)),
        trainersLeft = math.max(0, (stats.trainersTotal or 0) - (stats.trainersDone or 0)),
        questsDone = stats.questsDone,
        questsTotal = stats.questsTotal,
        booksDone = stats.secretsDone,
        booksTotal = stats.secretsTotal,
        recipesDone = stats.recipesDone,
        recipesTotal = stats.recipesTotal,
        petsDone = stats.petsDone,
        petsTotal = stats.petsTotal,
        at = (GetTime and GetTime()) or 0,
        stale = false,
    }
end

function ZC:MarkOverviewStale()
    local cache = ZoneClearerDB and ZoneClearerDB.zoneOverview
    if type(cache) ~= "table" then return end
    for _, row in pairs(cache) do
        if type(row) == "table" then row.stale = true end
    end
end

function ZC:ScanOpts()
    local db = ZoneClearerDB or {}
    return {
        includeFlights = db.includeFlights,
        includeQuests = db.includeQuests ~= false,
        includeSecrets = db.includeSecrets,
        includeGray = db.includeGray,
        includeGroup = db.includeGroup,
        includeDungeons = db.includeDungeons,
        noBreadcrumbs = db.noBreadcrumbs,
        includeRecipes = db.includeRecipes ~= false,
        recipesVendor = db.recipesVendor ~= false,
        recipesDrops = db.recipesDrops ~= false,
        recipesQuests = db.recipesQuests ~= false,
        recipesMyProfOnly = db.recipesMyProfOnly ~= false,
        recipesProfession = db.recipesProfession or ((db.recipesMyProfOnly == false) and "all" or "mine"),
        includePets = db.includePets ~= false,
        petsVendor = db.petsVendor ~= false,
        petsDrops = db.petsDrops ~= false,
        petsQuests = db.petsQuests ~= false,
        includeTrainers = db.includeTrainers == true,
        trainersMyProfOnly = db.trainersMyProfOnly ~= false,
        trainersProfession = db.trainersProfession or ((db.trainersMyProfOnly == false) and "all" or "mine"),
    }
end

function ZC:NextOverviewMap()
    local zones = self.QuestData and self.QuestData.FOREVER_ZONES
    if type(zones) ~= "table" then return nil end
    local cache = ZoneClearerDB and ZoneClearerDB.zoneOverview or {}
    local current = ZoneClearerDB and ZoneClearerDB.targetMapID
    for i = 1, #zones do
        local mapID = zones[i].mapID
        if mapID ~= current and not zones[i].isBattleground then
            local row = cache[mapID] or cache[tostring(mapID)]
            if not row or row.stale then return mapID end
        end
    end
    return nil
end

function ZC:OverviewBackgroundStep()
    if not ZoneClearerDB or ZoneClearerDB.overviewBackground == false then return false end
    if self.inCombat then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    local mapID = self:NextOverviewMap()
    if not mapID or not self.QuestData or not self.QuestData.ScanZone then return false end
    -- A zone scan on top of a path search is what makes the frame hitch.
    if self.Pathfinder and self.Pathfinder.HasWork and self.Pathfinder:HasWork() then return false end
    local ok, scan = self:Catch(self.QuestData.ScanZone, self.QuestData, mapID, self:ScanOpts())
    if ok and type(scan) == "table" then
        self:RememberZoneOverview(scan)
        if self.UI and self.UI.overview and self.UI.overview.IsShown and self.UI.overview:IsShown() and self.UI.PopulateOverview then
            self.UI:PopulateOverview()
        end
        return true
    end
    return false
end

ZC.apiHealth = ZC.apiHealth or {}

function ZC:NoteApiRead(name, ok, detail)
    self.apiHealth = self.apiHealth or {}
    if ok then
        self.apiHealth[name] = "ok"
    else
        self.apiHealth[name] = detail or "failed"
    end
end

function ZC:ApiHealthLine()
    local names = { "spell book", "reputation", "item names", "skill ranks" }
    local bits = {}
    for i = 1, #names do
        local state = self.apiHealth and self.apiHealth[names[i]] or "not checked"
        bits[#bits + 1] = names[i] .. " " .. tostring(state)
    end
    return "Forever API: " .. table.concat(bits, ", ")
end

function ZC:RestoreSkipped()
    ZoneClearerDB.ignoredStops = {}
    if self.QuestData and self.QuestData.ClearAllSuppressions then
        self.QuestData:ClearAllSuppressions()
    end
    self:Print("Skipped stops are back on the route.")
    self:Refresh()
end

function ZC:PrintSuppressedQuests()
    local suppressed = ZoneClearerDB and ZoneClearerDB.suppressedQuests or {}
    local n = 0
    for qid, rec in pairs(suppressed) do
        n = n + 1
        local name = (type(rec) == "table" and rec.name) or ("Quest #" .. tostring(qid))
        local reason = (type(rec) == "table" and rec.reason) or "unavailable"
        self:Print(string.format("Suppressed %s (%s): %s", tostring(name), tostring(qid), tostring(reason)))
    end
    if n == 0 then
        self:Print("No auto-suppressed quests.")
    else
        self:Print("Clear them with /zc unsuppress or Restore Skipped.")
    end
end

function ZC:ToggleRecipeKnown(entry)
    if not entry or not self.RecipesData then return end
    local now = not self.RecipesData:IsKnown(entry)
    self.RecipesData:MarkKnown(entry, now)
    local stopID = self.RecipesData:StopID(entry)
    if self.pinnedStopID == stopID then self.pinnedStopID = nil end
    self:Print((now and "Marked Known: " or "Unmarked: ") .. (entry.name or entry.id))
    self:Refresh()
end

function ZC:TogglePetOwned(entry)
    if not entry or not self.PetsData then return end
    local now = not self.PetsData:IsOwned(entry)
    self.PetsData:MarkOwned(entry, now)
    local stopID = self.PetsData:StopID(entry)
    if self.pinnedStopID == stopID then self.pinnedStopID = nil end
    self:Print((now and "Marked Owned: " or "Unmarked: ") .. (entry.name or entry.id))
    self:Refresh()
end

function ZC:ToggleTrainerDone(entry)
    if not entry or not self.TrainersData then return end
    local now = not self.TrainersData:IsComplete(entry)
    self.TrainersData:MarkDone(entry, now)
    local stopID = self.TrainersData:StopID(entry)
    if self.pinnedStopID == stopID then self.pinnedStopID = nil end
    self:Print((now and "Marked Done: " or "Unmarked: ") .. (entry.name or entry.id))
    self:Refresh()
end

function ZC:ToggleSecretCollected(entry)
    if not entry then return end
    local now = not self.SecretsData:IsCollected(entry)
    self.SecretsData:SetCollected(entry, now)
    if self.pinnedStopID == ("secret_" .. entry.id) then self.pinnedStopID = nil end
    self:Print((now and "Marked Found: " or "Unmarked: ") .. (entry.name or entry.id))
    self:Refresh()
end

-- IsShown() is only this frame's own flag. A child panel can keep IsShown()
-- true after its parent is hidden. On screen means the frame and every parent
-- are shown. IsVisible() already means that; otherwise walk the parent chain.
function ZC.FrameOnScreen(frame)
    if not frame then return false end
    if type(frame.IsVisible) == "function" then
        local ok, visible = pcall(frame.IsVisible, frame)
        if ok then return visible and true or false end
    end
    local current = frame
    for _ = 1, 8 do
        if type(current.IsShown) ~= "function" then return false end
        local ok, shown = pcall(current.IsShown, current)
        if not ok or not shown then return false end
        local parent
        if type(current.GetParent) == "function" then
            local okParent, got = pcall(current.GetParent, current)
            if okParent then parent = got end
        end
        if not parent or parent == current then return true end
        current = parent
    end
    return false
end

-- True while a quest giver or gossip window is actually on screen. Refreshing
-- then can rebuild the quest buttons under the player's click. A hidden parent
-- does not count, even if a child panel still reports itself shown.
function ZC:QuestDialogOpen()
    local gossip = _G.GossipFrame
    local quest = _G.QuestFrame
    if ZC.FrameOnScreen(gossip) or ZC.FrameOnScreen(quest) then return true end
    if gossip and gossip.GreetingPanel and ZC.FrameOnScreen(gossip) and ZC.FrameOnScreen(gossip.GreetingPanel) then
        return true
    end
    if quest and ZC.FrameOnScreen(quest) and ZC.FrameOnScreen(_G.QuestFrameGreetingPanel) then
        return true
    end
    return false
end

local function NoteDialogDefer()
    ZC._refreshAfterDialog = true
    if not ZC._dialogDeferSince then
        ZC._dialogDeferSince = (GetTime and GetTime()) or 0
    end
end

local function ClearDialogDefer()
    ZC._refreshAfterDialog = nil
    ZC._dialogDeferSince = nil
end

function ZC:GuidancePaused()
    return ZoneClearerDB and ZoneClearerDB.guidancePaused == true
end

function ZC:WorldMapRouteShown()
    if self:GuidancePaused() then return false end
    return not ZoneClearerDB or ZoneClearerDB.showWorldMap ~= false
end

function ZC:MinimapRouteShown()
    if self:GuidancePaused() then return false end
    return not ZoneClearerDB or ZoneClearerDB.showMinimapRoute ~= false
end

function ZC:ApplyGuidanceDisplay()
    if not ZoneClearerDB then return end
    local paused = self:GuidancePaused()
    if self.UI and self.UI.tracker then
        if paused or ZoneClearerDB.showTracker == false then
            self.UI.tracker:Hide()
            if self.UI.HidePartyPanel then self.UI:HidePartyPanel() end
        elseif ZoneClearerDB.showTracker ~= false then
            self.UI.tracker:Show()
        end
    end
    if paused or ZoneClearerDB.showArrow == false then
        if self.Arrow and self.Arrow.frame then self.Arrow.frame:Hide() end
    end
    if self.Trail then
        if not self:WorldMapRouteShown() and self.Trail.HideWorld then self.Trail:HideWorld() end
        if not self:MinimapRouteShown() and self.Trail.HideMinimap then self.Trail:HideMinimap() end
        if self:WorldMapRouteShown() or self:MinimapRouteShown() then
            pcall(self.Trail.Refresh, self.Trail)
        end
    end
    if self.Polish and self.Polish.ShowPins then
        pcall(self.Polish.ShowPins, self.Polish, self.lastRoute)
    end
end

function ZC:SetGuidancePaused(paused)
    if not ZoneClearerDB then return end
    paused = paused and true or false
    if paused == (ZoneClearerDB.guidancePaused == true) then
        self:ApplyGuidanceDisplay()
        return
    end
    if paused then
        ZoneClearerDB.pauseRestore = {
            showArrow = ZoneClearerDB.showArrow ~= false,
            showTracker = ZoneClearerDB.showTracker ~= false,
            showWorldMap = ZoneClearerDB.showWorldMap ~= false,
            showMinimapRoute = ZoneClearerDB.showMinimapRoute ~= false,
            showTrail = ZoneClearerDB.showTrail ~= false,
            showPins = ZoneClearerDB.showPins ~= false,
        }
        ZoneClearerDB.guidancePaused = true
        self:ApplyGuidanceDisplay()
        self:Print("ZoneClearer guidance paused.")
    else
        local saved = ZoneClearerDB.pauseRestore
        ZoneClearerDB.guidancePaused = false
        if type(saved) == "table" then
            ZoneClearerDB.showArrow = saved.showArrow ~= false
            ZoneClearerDB.showTracker = saved.showTracker ~= false
            ZoneClearerDB.showWorldMap = saved.showWorldMap ~= false
            ZoneClearerDB.showMinimapRoute = saved.showMinimapRoute ~= false
            ZoneClearerDB.showTrail = saved.showTrail ~= false
            ZoneClearerDB.showPins = saved.showPins ~= false
        end
        ZoneClearerDB.pauseRestore = nil
        self:ApplyGuidanceDisplay()
        if ZoneClearerDB.showArrow ~= false then self:Refresh() end
        self:Print("ZoneClearer guidance resumed.")
    end
end

function ZC:TogglePause()
    self:SetGuidancePaused(not self:GuidancePaused())
end

function ZC:ToggleArrow()
    ZoneClearerDB.showArrow = not ZoneClearerDB.showArrow
    if ZoneClearerDB.showArrow then
        self:Refresh()
    elseif self.Arrow.frame then
        self.Arrow.frame:Hide()
    end
end

ZC.FRAME_BUDGET_MS = 3.5

function ZC:BudgetYield()
    local deadline = self._workDeadline
    if not deadline or not coroutine.running() then return end
    local now
    if type(debugprofilestop) == "function" then
        local ok, ms = pcall(debugprofilestop)
        if ok then now = ms end
    end
    now = now or ((os.clock() or 0) * 1000)
    if now >= deadline then coroutine.yield() end
end

function ZC:Refresh(refreshOpts)
    if not ZoneClearerDB then return end
    refreshOpts = refreshOpts or {}
    local sliced = self._workDeadline ~= nil
    local perfStart = (not sliced) and self.Debug and self.Debug.PerfNow and self.Debug:PerfNow()
    self.QuestData:Init()

    local zoneMap = self.QuestData.GetPlayerZoneMap and self.QuestData:GetPlayerZoneMap()
    if zoneMap then self.currentZoneMapID = zoneMap end

    -- Inside a dungeon or raid, keep the hand-set zone and swap the tracker
    -- for that instance. Do not write a new target zone from in here.
    local dungeonScan = self.QuestData.ScanDungeon and self.QuestData:ScanDungeon({
        includeQuests = ZoneClearerDB.includeQuests ~= false,
        includeSecrets = ZoneClearerDB.includeSecrets,
        includeGray = ZoneClearerDB.includeGray,
        includeRecipes = ZoneClearerDB.includeRecipes ~= false,
        recipesVendor = ZoneClearerDB.recipesVendor ~= false,
        recipesDrops = ZoneClearerDB.recipesDrops ~= false,
        recipesQuests = ZoneClearerDB.recipesQuests ~= false,
        recipesMyProfOnly = ZoneClearerDB.recipesMyProfOnly ~= false,
        recipesProfession = ZoneClearerDB.recipesProfession or ((ZoneClearerDB.recipesMyProfOnly == false) and "all" or "mine"),
    })
    if dungeonScan then
        self.lastScan = dungeonScan
        self.lastRoute = {}
        self.lastDeferred = {}
        self.lastArrowTarget = nil
        if self.API and self.API.NoteChanged then
            pcall(self.API.NoteChanged, self.API)
        end
        local quiet = ZoneClearerDB.quietCombat ~= false and self.inCombat
        local tracker = self.UI and self.UI.tracker
        if not quiet and self.UI and self.UI.UpdateTracker and (not tracker or not tracker.IsShown or tracker:IsShown()) then
            local okD, errD = pcall(self.UI.UpdateTracker, self.UI, dungeonScan, {}, {})
            if okD then
                self._trackerUpdated = true
            else
                if self.Debug and self.Debug.RecordError then pcall(self.Debug.RecordError, self.Debug, errD) end
                if self.ForwardLuaError then self:ForwardLuaError(errD) end
            end
        end
        if not quiet and self.UI and self.UI.checklist and self.UI.checklist:IsShown() then
            self.UI:PopulateChecklist(dungeonScan)
        end
        if self.Arrow and self.Arrow.SetTarget then self.Arrow:SetTarget(nil) end
        if self.Trail and self.Trail.Refresh then pcall(self.Trail.Refresh, self.Trail) end
        if self._pendingPingReply then
            self._pendingPingReply = nil
            self:BroadcastSyncIfNeeded(true)
        end
        return
    end

    if not ZoneClearerDB.targetMapID then
        local curMap = zoneMap or self.QuestData:GetPlayerZoneMap()
        if curMap then ZoneClearerDB.targetMapID = curMap end
    end

    local targetMapID = ZoneClearerDB.targetMapID
    if not targetMapID then return end

    self:MigrateSavedVariables()
    local opts = {
        includeFlights = ZoneClearerDB.includeFlights,
        includeQuests = ZoneClearerDB.includeQuests ~= false,
        includeSecrets = ZoneClearerDB.includeSecrets,
        includeGray = ZoneClearerDB.includeGray,
        includeGroup = ZoneClearerDB.includeGroup,
        includeDungeons = ZoneClearerDB.includeDungeons,
        noBreadcrumbs = ZoneClearerDB.noBreadcrumbs,
        includeRecipes = ZoneClearerDB.includeRecipes ~= false,
        recipesVendor = ZoneClearerDB.recipesVendor ~= false,
        recipesDrops = ZoneClearerDB.recipesDrops ~= false,
        recipesQuests = ZoneClearerDB.recipesQuests ~= false,
        recipesMyProfOnly = ZoneClearerDB.recipesMyProfOnly ~= false,
        recipesProfession = ZoneClearerDB.recipesProfession or ((ZoneClearerDB.recipesMyProfOnly == false) and "all" or "mine"),
        includePets = ZoneClearerDB.includePets ~= false,
        petsVendor = ZoneClearerDB.petsVendor ~= false,
        petsDrops = ZoneClearerDB.petsDrops ~= false,
        petsQuests = ZoneClearerDB.petsQuests ~= false,
        includeTrainers = ZoneClearerDB.includeTrainers == true,
        trainersMyProfOnly = ZoneClearerDB.trainersMyProfOnly ~= false,
        trainersProfession = ZoneClearerDB.trainersProfession or ((ZoneClearerDB.trainersMyProfOnly == false) and "all" or "mine"),
    }

    local scan
    if refreshOpts.reuseScan and self.lastScan and self.lastScan.mapID == targetMapID then
        scan = self.lastScan
    else
        local scanStart = self.Debug and self.Debug.PerfNow and self.Debug:PerfNow()
        scan = self.QuestData:ScanZone(targetMapID, opts)
        if scanStart then self.Debug:NotePerf("scan", scanStart) end
    end
    self:ApplyPartyAndBroadcast(scan, opts)
    local curMap, px, py = self.QuestData:GetPlayerPosOnMap(targetMapID)
    local startX = (curMap == targetMapID and px) or 50
    local startY = (curMap == targetMapID and py) or 50

    local pinnedLocal = false
    local pinnedOutbound = nil
    if self.pinnedStopID then
        for i = 1, #(scan.stops or {}) do
            if scan.stops[i].id == self.pinnedStopID then pinnedLocal = true; break end
        end
        for i = 1, #(scan.outboundStops or {}) do
            if scan.outboundStops[i].id == self.pinnedStopID then
                pinnedOutbound = scan.outboundStops[i]
                break
            end
        end
        if (not pinnedLocal and not pinnedOutbound) or (ZoneClearerDB.ignoredStops and ZoneClearerDB.ignoredStops[self.pinnedStopID]) then
            self.pinnedStopID = nil
            pinnedLocal = false
            pinnedOutbound = nil
        end
    end
    -- v1.7.6: the previous top stop is no longer forced first. Every refresh solves freely from the
    -- player's current position; only a manual local pin is forced first. The previous top is kept
    -- only by the anti-flicker margin below (see KeepTopWithinMargin).
    local prevTopID = self.lockedTopID
    local lockID = pinnedLocal and self.pinnedStopID or nil
    if self.Router then
        self.Router.flightPoints = (ZoneClearerDB.includeFlights ~= false) and scan.flightPoints or nil
    end
    if self.Router then
        self.Router.hubRouting = ZoneClearerDB.hubRouting ~= false
        if self.QuestData and self.QuestData.BuildTownHubs then
            local ctx = self.QuestData.GetPlayerContext and self.QuestData:GetPlayerContext()
            local faction = ctx and ctx.faction
            local okH, hubs = pcall(self.QuestData.BuildTownHubs, self.QuestData, targetMapID, scan, faction)
            if okH then self.Router.townHubs = hubs end
        end
    end
    local ignored = ZoneClearerDB.ignoredStops or {}
    if ZoneClearerDB.sharedSkip ~= false and self.Sync and self.Sync.partySkips then
        ignored = {}
        for id, v in pairs(ZoneClearerDB.ignoredStops or {}) do ignored[id] = v end
        for id in pairs(self.Sync.partySkips) do ignored[id] = true end
    end
    local routeStart = self.Debug and self.Debug.PerfNow and self.Debug:PerfNow()
    local route, deferred = self.Router:Solve(targetMapID, scan.stops, startX, startY, ignored, lockID, scan.slotInfo)
    if routeStart then self.Debug:NotePerf("routing", routeStart) end
    if self.GuardFlag and self.GuardFlag.Apply and not self:GuidancePaused() then
        route = self.GuardFlag:Apply(route, curMap or targetMapID, startX, startY)
    elseif self.GuardFlag and self:GuidancePaused() then
        -- Keep the flag itself, but do not put it on the route while guidance is paused.
        local kept = {}
        for i = 1, #route do
            if route[i].kind ~= "GUARDFLAG" and not route[i].guardFlag then kept[#kept + 1] = route[i] end
        end
        route = kept
    end
    if self.HunterSupplies and self.HunterSupplies.MaybeRemind then
        local okH, reminded = pcall(self.HunterSupplies.MaybeRemind, self.HunterSupplies, targetMapID, route, startX, startY)
        if okH and type(reminded) == "table" then route = reminded end
    end
    if not pinnedLocal then
        route, deferred = self:KeepTopWithinMargin(targetMapID, scan, route, deferred, startX, startY, prevTopID)
        route, deferred = self:PreferNearbyObjective(targetMapID, scan, route, deferred, startX, startY)
        local locked
        route, locked = self:LockPartyRoute(scan, route, startX, startY)
        scan.routeLockedBy = locked
    end

    -- Surface a manually pinned outbound stop on the arrow even while local stops remain;
    -- otherwise fall back to outbound stops once local stops are cleared.
    local arrowTarget = route[1]
    if pinnedOutbound and not pinnedLocal then
        arrowTarget = pinnedOutbound
    end
    -- Dead or ghost: the arrow points at the corpse until the player resurrects.
    -- The route itself is left alone so normal routing resumes afterward.
    local corpseStop = self:GetCorpseStop()
    if corpseStop then arrowTarget = corpseStop end
    if not arrowTarget and #(scan.outboundStops or {}) > 0 and #(deferred or {}) == 0 then
        arrowTarget = scan.outboundStops[1]
    end
    scan.indoorHint = nil
    if arrowTarget and arrowTarget.kind ~= "CORPSE" and self.Exits and self.Exits.Guide then
        local guided, hint = self.Exits:Guide(arrowTarget, curMap or targetMapID, px, py)
        if guided then arrowTarget = guided end
        scan.indoorHint = hint
        if guided and guided.exitStop and route[1] and guided.distYards then
            route[1].exitYards = guided.distYards
        end
    end

    if route[1] and not pinnedLocal then
        self.lockedTopID = route[1].id
    elseif not route[1] then
        self.lockedTopID = nil
    end

    -- v1.1.0: intra-zone flight suggestion for the arrow's target
    local flightHint = nil
    if arrowTarget and arrowTarget.kind ~= "CORPSE" and curMap and px and py and curMap == targetMapID and ZoneClearerDB.includeFlights ~= false and ZC.Flights then
        local okS, sug = pcall(ZC.Flights.SuggestIntraZoneFlight, ZC.Flights, curMap, px, py, arrowTarget, scan.flightPoints)
        if okS and sug then flightHint = sug.text end
    end
    scan.flightHint = flightHint
    self.Arrow:SetFlightHint(flightHint)

    if arrowTarget and arrowTarget.kind ~= "CORPSE" and not arrowTarget.areaPoints and self.QuestData.ObjectiveAreaPoints then
        local okA, pts = pcall(self.QuestData.ObjectiveAreaPoints, self.QuestData, arrowTarget)
        if okA and pts then arrowTarget.areaPoints = pts end
    end
    local prevRoute = self.lastRoute
    self.lastScan = scan
    self.lastRoute = route
    self.lastDeferred = deferred
    self.lastArrowTarget = arrowTarget
    if self.API and self.API.NoteRouteProgress then
        pcall(self.API.NoteRouteProgress, self.API, prevRoute, route, scan, deferred)
    end
    if self.ZoneRep and self.ZoneRep.RequestUpdate then
        pcall(self.ZoneRep.RequestUpdate, self.ZoneRep)
    end
    if self.API and self.API.NoteChanged then
        pcall(self.API.NoteChanged, self.API)
    end
    self._lastRefreshMap = curMap
    self._lastRefreshX = px
    self._lastRefreshY = py
    self._lastRefreshDead = corpseStop ~= nil
    self:NoteQuestLogSnapshot(scan.activeLog)
    self:RememberZoneOverview(scan)
    if self.Polish then
        pcall(self.Polish.NotePace, self.Polish, scan, route)
        pcall(self.Polish.RememberAlt, self.Polish, scan)
        pcall(self.Polish.ShowPins, self.Polish, route)
        local hint = self.Polish.TrainerHint and self.Polish:TrainerHint(scan)
        scan.trainerHint = hint
        if hint then self.Polish:MaybeTip("town", "Hub routing keeps town stops together. Turn it off in settings if you prefer.") end
        if IsInGroup and IsInGroup() and not (ZoneClearerDB.syncGroup == true) then
            self.Polish:MaybeTip("party", "You are in a group. Party Sync shares progress with members who also have it on.")
        end
        if scan.dbReady and route and #route == 0 and not (deferred and #deferred > 0) then
            pcall(self.Polish.Celebrate, self.Polish, scan)
        end
    end

    local quiet = ZoneClearerDB.quietCombat ~= false and self.inCombat
    local tracker = self.UI and self.UI.tracker
    local routeSame = false
    if refreshOpts.reuseScan and type(prevRoute) == "table" and type(route) == "table" and #prevRoute == #route then
        routeSame = true
        for i = 1, #route do
            if (prevRoute[i] and prevRoute[i].id) ~= (route[i] and route[i].id) then
                routeSame = false
                break
            end
        end
    end
    if not quiet and not routeSame and (not tracker or not tracker.IsShown or tracker:IsShown()) then
        local okU, errU = pcall(self.UI.UpdateTracker, self.UI, scan, route, deferred)
        if okU then
            self._trackerUpdated = true
        else
            if self.Debug and self.Debug.RecordError then
                pcall(self.Debug.RecordError, self.Debug, errU)
            end
            if self.ForwardLuaError then self:ForwardLuaError(errU) end
        end
    end
    if not quiet and self.UI.checklist and self.UI.checklist:IsShown() then
        self.UI:PopulateChecklist(scan)
    end
    if self.UI.overview and self.UI.overview.IsShown and self.UI.overview:IsShown() and self.UI.PopulateOverview then
        self.UI:PopulateOverview()
    end
    if self:GuidancePaused() then
        self:ApplyGuidanceDisplay()
    else
        self.Arrow:SetTarget(arrowTarget, scan.activeLog)
        if self.Trail and self.Trail.Refresh then
            pcall(self.Trail.Refresh, self.Trail)
        end
    end
    self._lastReplanAt = (GetTime and GetTime()) or 0
    self._lastReplanMap = curMap
    self._lastReplanX = px
    self._lastReplanY = py
    self._lastQuestHash = self:QuestObjectiveHash()
    self._lastPartyHash = self:PartySyncHash()
    if self._pendingPingReply then
        self._pendingPingReply = nil
        self:BroadcastSyncIfNeeded(true)
    end
    if perfStart and self.Debug then self.Debug:NotePerf("refresh", perfStart) end
end

function ZC:QuestObjectiveHash()
    if not self.QuestData or not self.QuestData.GetActiveQuestLog then return "" end
    local ok, log = pcall(self.QuestData.GetActiveQuestLog, self.QuestData)
    if not ok or type(log) ~= "table" then return "" end
    local ids = {}
    for qid in pairs(log) do ids[#ids + 1] = qid end
    table.sort(ids, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for i = 1, #ids do
        local qid = ids[i]
        local q = log[qid]
        local bits = { tostring(qid), (q and q.isComplete) and "1" or "0" }
        local objs = q and q.objectives
        if type(objs) == "table" then
            for j = 1, #objs do
                local o = objs[j]
                bits[#bits + 1] = tostring(o and o.numFulfilled or 0) .. "/" .. tostring(o and o.numRequired or 0)
            end
        end
        parts[#parts + 1] = table.concat(bits, ":")
    end
    return table.concat(parts, ",")
end

function ZC:PartySyncHash()
    local Sync = self.Sync
    if not Sync or not ZoneClearerDB or ZoneClearerDB.syncGroup ~= true then return "" end
    local parts = {}
    for name, peer in pairs(Sync.peers or {}) do
        local active, completed = {}, {}
        for q in pairs(peer.active or {}) do active[#active + 1] = tostring(q) end
        for q in pairs(peer.completed or {}) do completed[#completed + 1] = tostring(q) end
        table.sort(active)
        table.sort(completed)
        local progress = ""
        if Sync.ProgressFingerprint then progress = Sync.ProgressFingerprint(peer.progress or {}) end
        parts[#parts + 1] = tostring(name) .. "|" .. tostring(peer.zone or "") .. "|A:" .. table.concat(active, ",") .. "|C:" .. table.concat(completed, ",") .. "|P:" .. progress
    end
    table.sort(parts)
    local skips = {}
    for id in pairs(Sync.partySkips or {}) do skips[#skips + 1] = tostring(id) end
    table.sort(skips)
    local route = Sync.leaderRoute
    local routeKeys = ""
    if route and type(route.keys) == "table" then routeKeys = table.concat(route.keys, ",") end
    local target = Sync.leaderTarget
    local targetKey = ""
    if target then targetKey = tostring(target.canon or "") .. ":" .. tostring(target.x or "") .. ":" .. tostring(target.y or "") end
    return table.concat(parts, ";") .. "|K:" .. table.concat(skips, ",") .. "|R:" .. routeKeys .. "|T:" .. targetKey
end

local FORCE_REFRESH = {
    QUEST_ACCEPTED = true,
    QUEST_TURNED_IN = true,
    QUEST_REMOVED = true,
    ZONE_CHANGED_NEW_AREA = true,
    PLAYER_ENTERING_WORLD = true,
    PLAYER_DEAD = true,
    PLAYER_ALIVE = true,
    PLAYER_UNGHOST = true,
    settings = true,
    manual = true,
    ["path-costs"] = true,
    ["guard-flag"] = true,
    ["dialog-closed"] = true,
    GOSSIP_POI = true,
    PLAYER_LEVEL_UP = true,
}

function ZC:ShouldSkipRefresh(reason)
    if FORCE_REFRESH[reason] then return false end
    -- A blank window means the first refresh never painted. Do not skip until
    -- the tracker has actually been filled.
    if not self._trackerUpdated then return false end
    if not self.lastScan then return false end
    local questHash = self:QuestObjectiveHash()
    local partyHash = self:PartySyncHash()
    if self._lastQuestHash and questHash == self._lastQuestHash and partyHash == (self._lastPartyHash or "") then
        return true
    end
    return false
end

function ZC:StartSlicedRefresh(opts)
    self._refreshOpts = opts or {}
    self._refreshCo = coroutine.create(function()
        self:Refresh(self._refreshOpts)
    end)
end

function ZC:PumpRefresh(budgetMs)
    local co = self._refreshCo
    if not co then return false end
    budgetMs = budgetMs or self.FRAME_BUDGET_MS or 3.5
    local clock = function()
        if type(debugprofilestop) == "function" then
            local ok, ms = pcall(debugprofilestop)
            if ok and type(ms) == "number" then return ms end
        end
        return (os.clock() or 0) * 1000
    end
    local start = clock()
    self._workDeadline = start + budgetMs
    local perfStart = self.Debug and self.Debug.PerfNow and self.Debug:PerfNow()
    local ok, err = coroutine.resume(co)
    self._workDeadline = nil
    if perfStart and self.Debug then self.Debug:NotePerf("refresh", perfStart) end
    if not ok then
        self._refreshCo = nil
        if self.Debug and self.Debug.RecordError then
            pcall(self.Debug.RecordError, self.Debug, err, debug and debug.traceback and debug.traceback() or tostring(err))
        end
        if self.ForwardLuaError then pcall(self.ForwardLuaError, self, err) end
        if self.Log then pcall(self.Log, self, "Refresh error: " .. tostring(err)) end
        return false
    end
    if coroutine.status(co) == "dead" then
        self._refreshCo = nil
        return false
    end
    return true
end

-- Debounced refresh scheduler
local refreshPending = false
local refreshAgain = false
local refreshSeq = 0
local pendingReason = "manual"
local pendingOpts = nil
local refreshDueAt = 0
local ScheduleRefresh

local function RecordRefreshProblem(message)
    message = tostring(message or "refresh failed")
    if ZC.Debug and ZC.Debug.RecordError then
        pcall(ZC.Debug.RecordError, ZC.Debug, message)
    end
    if ZC.ForwardLuaError then pcall(ZC.ForwardLuaError, ZC, message) end
    if ZC.Log then pcall(ZC.Log, ZC, message) end
end
ZC.RecordRefreshProblem = RecordRefreshProblem

local function RunScheduledRefresh()
    if ZC.QuestDialogOpen and ZC:QuestDialogOpen() then
        NoteDialogDefer()
        refreshPending = false
        refreshAgain = false
        if not ZC._trackerUpdated then
            RecordRefreshProblem("Startup refresh waited because a quest window was open")
        end
        return
    end
    ClearDialogDefer()
    refreshPending = false
    local reason = pendingReason or "manual"
    local opts = pendingOpts
    pendingOpts = nil
    if ZC._refreshCo then
        refreshAgain = true
        return
    end
    if ZC:ShouldSkipRefresh(reason) then
        if ZC.Debug and ZC.Debug.NoteRefreshReason then ZC.Debug:NoteRefreshReason(reason, "skip") end
        if not ZC._trackerUpdated then
            RecordRefreshProblem("Startup refresh was skipped: " .. tostring(reason))
        end
        refreshAgain = false
        return
    end
    if ZC.Debug and ZC.Debug.NoteRefreshReason then ZC.Debug:NoteRefreshReason(reason, "run") end
    ZC._refreshStartedAt = (GetTime and GetTime()) or 0
    ZC:StartSlicedRefresh(opts)
    ZC:PumpRefresh(ZC.FRAME_BUDGET_MS)
    -- v1.7.6: a request that arrived while this refresh was running gets its own pass,
    -- so a quest change can never be swallowed.
    if refreshAgain and not refreshPending and not ZC._refreshCo then
        refreshAgain = false
        ScheduleRefresh(0.5, reason)
    end
end

-- C_Timer can miss a callback started during login or reload. The frame update
-- also runs a refresh once its due time has passed, so the first paint does not
-- depend on that timer.
function ZC:RunDueRefresh()
    if not refreshPending then return false end
    local now = (GetTime and GetTime()) or 0
    if now < (refreshDueAt or 0) then return false end
    RunScheduledRefresh()
    return true
end

ScheduleRefresh = function(delay, reason, opts)
    reason = reason or "manual"
    if ZC.Debug and ZC.Debug.NoteRefreshReason then
        -- Count the request now. The run or skip is recorded when the timer fires.
    end
    if refreshPending or ZC._refreshCo then
        refreshAgain = true
        if reason and FORCE_REFRESH[reason] then pendingReason = reason end
        if opts then pendingOpts = opts end
        return
    end
    refreshPending = true
    refreshSeq = refreshSeq + 1
    pendingReason = reason
    pendingOpts = opts
    local mySeq = refreshSeq
    local d = delay or 0.6
    if d < 0.5 then d = 0.5 end
    if d > 1.0 then d = 1.0 end
    refreshDueAt = ((GetTime and GetTime()) or 0) + d
    local function fire()
        if refreshPending and mySeq == refreshSeq then
            local ok, err = pcall(RunScheduledRefresh)
            if not ok then RecordRefreshProblem(err) end
        end
    end
    if C_Timer and C_Timer.After then
        local ok, err = pcall(C_Timer.After, d, fire)
        if not ok then RecordRefreshProblem(err) end
        pcall(C_Timer.After, d + 1.0, fire)
    end
end
ZC.ScheduleRefresh = ScheduleRefresh

-- v1.7.6: quest state changed for the player (picked up, turned in, abandoned).
-- Drop the previous top so the next refresh picks the best first stop from the
-- current position with no hold. Routine QUEST_LOG_UPDATE / bag events do not
-- come through here unless the set of quests in the log actually changed.
function ZC:QuestStateChanged(reason)
    self.lockedTopID = nil
    self.fullRecalcReason = reason
    ScheduleRefresh(0.5, reason or "quest-state")
end

function ZC:CurrentQuestLogSet(preloadedLog)
    local set = {}
    local log = preloadedLog
    if type(log) ~= "table" then
        if not self.QuestData or not self.QuestData.GetActiveQuestLog then return set end
        local ok, got = pcall(self.QuestData.GetActiveQuestLog, self.QuestData)
        if not ok or type(got) ~= "table" then return set end
        log = got
    end
    for qid in pairs(log) do set[qid] = true end
    return set
end

function ZC:NoteQuestLogSnapshot(preloadedLog)
    self.lastQuestLogSet = self:CurrentQuestLogSet(preloadedLog)
end

-- True when a quest was picked up, turned in, or abandoned since the last snapshot.
-- Objective-count updates leave the quest ID set unchanged.
function ZC:QuestLogSetChanged()
    local now = self:CurrentQuestLogSet()
    local prev = self.lastQuestLogSet
    self.lastQuestLogSet = now
    if not prev then return true end
    for qid in pairs(now) do
        if not prev[qid] then return true end
    end
    for qid in pairs(prev) do
        if not now[qid] then return true end
    end
    return false
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_DEAD")
eventFrame:RegisterEvent("PLAYER_ALIVE")
eventFrame:RegisterEvent("PLAYER_UNGHOST")
eventFrame:RegisterEvent("QUEST_LOG_UPDATE")
    pcall(eventFrame.RegisterEvent, eventFrame, "BAG_UPDATE_DELAYED")
    pcall(eventFrame.RegisterEvent, eventFrame, "BANKFRAME_OPENED")
    pcall(eventFrame.RegisterEvent, eventFrame, "BANKFRAME_CLOSED")
    pcall(eventFrame.RegisterEvent, eventFrame, "PLAYERBANKSLOTS_CHANGED")
eventFrame:RegisterEvent("QUEST_ACCEPTED")
eventFrame:RegisterEvent("QUEST_TURNED_IN")
eventFrame:RegisterEvent("QUEST_REMOVED")
eventFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
eventFrame:RegisterEvent("TAXIMAP_OPENED")
eventFrame:RegisterEvent("TAXIMAP_CLOSED")
eventFrame:RegisterEvent("UI_INFO_MESSAGE")
eventFrame:RegisterEvent("CHAT_MSG_ADDON")
eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
pcall(eventFrame.RegisterEvent, eventFrame, "PARTY_MEMBERS_CHANGED")
pcall(eventFrame.RegisterEvent, eventFrame, "TRADE_SKILL_SHOW")
pcall(eventFrame.RegisterEvent, eventFrame, "TRADE_SKILL_UPDATE")
pcall(eventFrame.RegisterEvent, eventFrame, "TRADE_SKILL_CLOSE")
pcall(eventFrame.RegisterEvent, eventFrame, "TRADE_SKILL_DATA_SOURCE_CHANGED")
pcall(eventFrame.RegisterEvent, eventFrame, "SKILL_LINES_CHANGED")
pcall(eventFrame.RegisterEvent, eventFrame, "LEARNED_SPELL_IN_SKILL_LINE")
pcall(eventFrame.RegisterEvent, eventFrame, "LEARNED_SPELL_IN_TAB")
pcall(eventFrame.RegisterEvent, eventFrame, "TRADE_SKILL_LIST_UPDATE")
pcall(eventFrame.RegisterEvent, eventFrame, "CHAT_MSG_SKILL")
pcall(eventFrame.RegisterEvent, eventFrame, "GOSSIP_SHOW")
pcall(eventFrame.RegisterEvent, eventFrame, "GOSSIP_POI")
pcall(eventFrame.RegisterEvent, eventFrame, "DYNAMIC_GOSSIP_POI_UPDATED")
pcall(eventFrame.RegisterEvent, eventFrame, "QUEST_GREETING")
pcall(eventFrame.RegisterEvent, eventFrame, "GOSSIP_CLOSED")
pcall(eventFrame.RegisterEvent, eventFrame, "QUEST_FINISHED")
pcall(eventFrame.RegisterEvent, eventFrame, "PLAYER_LEVEL_UP")
pcall(eventFrame.RegisterEvent, eventFrame, "PLAYER_REGEN_DISABLED")
pcall(eventFrame.RegisterEvent, eventFrame, "PLAYER_REGEN_ENABLED")
pcall(eventFrame.RegisterEvent, eventFrame, "GET_ITEM_INFO_RECEIVED")

eventFrame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4)
    local function handleEvent()
    if event == "ADDON_LOADED" and arg1 == addonName then
        ZoneClearerDB = ZoneClearerDB or {}
        ApplyDefaults(ZoneClearerDB)
        ZC:MigrateSavedVariables()
        ZC.QuestData:Init()
        if ZC.RecipesData and ZC.RecipesData.ScanKnownSpells then
            pcall(ZC.RecipesData.ScanKnownSpells, ZC.RecipesData)
        end
        if ZC.Sync then ZC.Sync.Register() end
        ZC:Log("Addon loaded v" .. ZC:GetAddonVersion())
        ZC.Arrow:Create()
        ZC.Arrow:RestorePosition()
        if ZC.Trail and ZC.Trail.Create then pcall(ZC.Trail.Create, ZC.Trail) end
        local okC, errC = pcall(ZC.UI.CreateTracker, ZC.UI)
        if not okC and ZC.ForwardLuaError then ZC:ForwardLuaError(errC) end
        if ZC.UI.tracker then pcall(ZC.UI.RestorePosition, ZC.UI) end
        if ZC.UI.CreateMinimapButton then pcall(ZC.UI.CreateMinimapButton, ZC.UI) end
        if ZC.UI.RegisterOptionsPanel then pcall(ZC.UI.RegisterOptionsPanel, ZC.UI) end
        if ZC.Polish and ZC.Polish.ApplyChrome then pcall(ZC.Polish.ApplyChrome, ZC.Polish) end
        if ZC.Polish and ZC.Polish.ShowTour then pcall(ZC.Polish.ShowTour, ZC.Polish, false) end
        if ZC.ZoneRep and ZC.ZoneRep.Init then pcall(ZC.ZoneRep.Init, ZC.ZoneRep) end
        if (not ZoneClearerDB.showTracker or ZoneClearerDB.guidancePaused) and ZC.UI.tracker then
            ZC.UI.tracker:Hide()
        end
        ZC:Print("Loaded v" .. ZC:GetAddonVersion() .. ". Type |cFFFFE8A3/zc|r to toggle tracker, |cFFFFE8A3/zc zone|r to lock current zone, |cFFFFE8A3/zc flights|r for flight points.")
    elseif event == "PLAYER_ENTERING_WORLD" then
        ZC:Log("PLAYER_ENTERING_WORLD")
        if ZC.SecretsData and ZC.SecretsData.MarkBagsDirty then ZC.SecretsData:MarkBagsDirty() end
        if ZC.Arrow and ZC.Arrow.MarkBagTimersDirty then ZC.Arrow:MarkBagTimersDirty() end
        if ZC.Sync and ZC.Sync.MarkShareDirty then ZC.Sync.MarkShareDirty() end
        if ZC.RecipesData and ZC.RecipesData.ScanKnownSpells then pcall(ZC.RecipesData.ScanKnownSpells, ZC.RecipesData) end
        if ZC.UI and ZC.UI.minimapButton then pcall(ZC.UI.PlaceMinimapButton, ZC.UI) end
        if ZC.Sync then
            ZC.Sync.Register()
            if ZoneClearerDB and ZoneClearerDB.syncGroup then
                ZC.Sync.SendPing()
                ZC.syncBroadcastDirty = true
            end
        end
        ScheduleRefresh(1.0, "PLAYER_ENTERING_WORLD")
    elseif event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
        if event == "PLAYER_DEAD" then ZC:RememberDeathPosition() end
        if event == "PLAYER_UNGHOST" or (event == "PLAYER_ALIVE" and not ZC:PlayerNeedsCorpse()) then
            ZC:ClearCorpse()
        end
        ScheduleRefresh(0.5, event)
    elseif event == "TAXIMAP_OPENED" then
        if ZC.Flights then pcall(ZC.Flights.ScanTaxiMap, ZC.Flights) end
        ScheduleRefresh(0.5, "TAXIMAP_OPENED")
    elseif event == "TAXIMAP_CLOSED" then
        ScheduleRefresh(0.5, "TAXIMAP_CLOSED")
    elseif event == "UI_INFO_MESSAGE" then
        -- Classic signature: arg1 = errorType, arg2 = message. Handle either being the text.
        local discovered = false
        for _, text in ipairs({ arg1, arg2 }) do
            if type(text) == "string" then
                if (ERR_NEWTAXIPATH and text == ERR_NEWTAXIPATH) or string.find(string.lower(text), "flight path", 1, true) then
                    discovered = true
                end
            end
        end
        -- Always rescan on info messages while the taxi map is open (cheap, read-only).
        if not discovered and type(NumTaxiNodes) == "function" then
            local okN, n = pcall(NumTaxiNodes)
            if okN and (tonumber(n) or 0) > 0 then discovered = true end
        end
        if discovered then
            if ZC.Flights then pcall(ZC.Flights.ScanTaxiMap, ZC.Flights) end
            ScheduleRefresh(0.5, "UI_INFO_MESSAGE")
        end
    elseif event == "CHAT_MSG_ADDON" then
        if ZC.Sync then
            local okM, action = ZC:Catch(ZC.Sync.OnMessage, arg1, arg2, arg3, arg4)
            if not okM then
                ZC.Sync.stats.lastError = "RX handler: " .. tostring(action)
                ZC:Log("Sync RX error: " .. tostring(action))
                action = nil
            end
            if action == "ping" then
                -- Answer a ping with our current state. Do not rebuild the route
                -- unless the synced party state actually changed.
                ZC:AnswerSyncPing()
            elseif action == "refresh" or action == "route" then
                -- Recalculate only when the peer state changed. Repeats are ignored
                -- by OnMessage, and a burst is coalesced into one refresh.
                ScheduleRefresh(0.6, "PARTY_SYNC")
            end
        end
    elseif event == "QUEST_ACCEPTED" then
        if ZC.QuestData and ZC.QuestData.NoteQuestLogID then
            ZC.QuestData:NoteQuestLogID(arg2 or arg1)
        end
        if ZC.SecretsData and ZC.SecretsData.MarkBagsDirty then ZC.SecretsData:MarkBagsDirty() end
        if ZC.Arrow and ZC.Arrow.MarkBagTimersDirty then ZC.Arrow:MarkBagTimersDirty() end
        if ZC.Sync and ZC.Sync.MarkShareDirty then ZC.Sync.MarkShareDirty() end
        if ZC.Sync and ZC.Sync.OnQuestAccepted then pcall(ZC.Sync.OnQuestAccepted, arg1, arg2) end
        ZC:QuestStateChanged(event)
        -- The quest log can fill in a moment after the accept. Refresh again so
        -- the new objective replaces the pickup instead of disappearing.
        if C_Timer and C_Timer.After then
            C_Timer.After(0.7, function() ScheduleRefresh(0.5, "QUEST_ACCEPTED") end)
        end
    elseif event == "QUEST_TURNED_IN" or event == "QUEST_REMOVED" then
        if ZC.QuestData and ZC.QuestData.ForgetQuestLogID then
            ZC.QuestData:ForgetQuestLogID(arg1)
        end
        if ZC.SecretsData and ZC.SecretsData.MarkBagsDirty then ZC.SecretsData:MarkBagsDirty() end
        if ZC.Arrow and ZC.Arrow.MarkBagTimersDirty then ZC.Arrow:MarkBagTimersDirty() end
        if ZC.Sync and ZC.Sync.MarkShareDirty then ZC.Sync.MarkShareDirty() end
        if event == "QUEST_TURNED_IN" and ZC.QuestData and ZC.QuestData.NoteTurnIn then
            pcall(ZC.QuestData.NoteTurnIn, ZC.QuestData, arg1)
        end
        if ZC.QuestData and ZC.QuestData.ClearTemporarySuppressions then
            ZC.QuestData:ClearTemporarySuppressions()
        end
        ZC:QuestStateChanged(event)
        -- A follow-up quest can appear on the same person just after the turn-in.
        if event == "QUEST_TURNED_IN" and C_Timer and C_Timer.After then
            C_Timer.After(0.7, function() ScheduleRefresh(0.5, "QUEST_TURNED_IN") end)
        end
    elseif event == "PLAYER_LEVEL_UP" then
        if ZC.QuestData and ZC.QuestData.ClearTemporarySuppressions then
            ZC.QuestData:ClearTemporarySuppressions()
        end
        ScheduleRefresh(0.5, "PLAYER_LEVEL_UP")
    elseif event == "GOSSIP_SHOW" or event == "QUEST_GREETING" then
        local source = (event == "GOSSIP_SHOW") and "gossip" or "greeting"
        if ZC.QuestData and ZC.QuestData.VerifyNpcQuestOffers then
            local ok, n = pcall(ZC.QuestData.VerifyNpcQuestOffers, ZC.QuestData, source)
            if ok and (tonumber(n) or 0) > 0 then
                -- Do not rebuild the route while the giver window is open.
                NoteDialogDefer()
            end
        end
    elseif event == "GOSSIP_CLOSED" or event == "QUEST_FINISHED" then
        if ZC._refreshAfterDialog then
            ClearDialogDefer()
            ScheduleRefresh(0.5, "dialog-closed")
        end
    elseif event == "GROUP_ROSTER_UPDATE" or event == "PARTY_MEMBERS_CHANGED" then
        ZC:Log(event)
        ZC:OnRosterUpdate()
        ScheduleRefresh(0.6, "PARTY_SYNC")
    elseif event == "GOSSIP_POI" or event == "DYNAMIC_GOSSIP_POI_UPDATED" then
        if ZC.GuardFlag then
            local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
            -- Capture only reads the guard marker. The route refresh waits until
            -- the gossip window closes so the quest buttons stay clickable.
            ZC.GuardFlag:CaptureSoon(mapID)
            if ZC:QuestDialogOpen() then
                NoteDialogDefer()
            else
                ScheduleRefresh(0.5, "GOSSIP_POI")
            end
        end
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        if ZC.GuardFlag and ZC.GuardFlag.flag then
            local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
            if mapID and ZC.GuardFlag.flag.mapID and mapID ~= ZC.GuardFlag.flag.mapID then
                ZC.GuardFlag:Clear()
            end
        end
        if ZoneClearerDB and not ZoneClearerDB.targetMapID then
            ScheduleRefresh(0.5, "ZONE_CHANGED_NEW_AREA")
        else
            ScheduleRefresh(0.6, "ZONE_CHANGED_NEW_AREA")
        end
    elseif event == "QUEST_LOG_UPDATE" then
        if ZC.Sync and ZC.Sync.MarkShareDirty then ZC.Sync.MarkShareDirty() end
        -- Objective counts fire this often. Only a real pickup / turn-in / abandon
        -- (quest ID set changed) drops the current top stop.
        if ZC:QuestLogSetChanged() then
            ZC:MarkOverviewStale()
            ZC:QuestStateChanged(event)
        else
            -- Objective counts change often. Refresh the route, but do not
            -- restart the background scan of every other zone.
            ScheduleRefresh(0.6, "QUEST_LOG_UPDATE")
        end
    elseif event == "BAG_UPDATE_DELAYED" then
        if ZC.SecretsData and ZC.SecretsData.MarkBagsDirty then ZC.SecretsData:MarkBagsDirty() end
        if ZC.Arrow and ZC.Arrow.MarkBagTimersDirty then ZC.Arrow:MarkBagTimersDirty() end
        if ZC.RecipesData and ZC.RecipesData.bankOpen and ZC.RecipesData.ScanBank and not ZC.inCombat then
            pcall(ZC.RecipesData.ScanBank, ZC.RecipesData)
        end
        -- Collecting items is not a quest pickup or turn-in.
        ScheduleRefresh(0.6, "BAG_UPDATE_DELAYED")
    elseif event == "BANKFRAME_OPENED" then
        if ZC.RecipesData and ZC.RecipesData.SetBankOpen then
            ZC.RecipesData:SetBankOpen(true)
            if not ZC.inCombat then
                pcall(ZC.RecipesData.ScanBank, ZC.RecipesData)
            end
        end
        ScheduleRefresh(0.5, "BANKFRAME_OPENED")
    elseif event == "BANKFRAME_CLOSED" then
        -- Keep the last bank scan. Slot APIs are often already empty once the frame closes.
        if ZC.RecipesData and ZC.RecipesData.SetBankOpen then
            ZC.RecipesData:SetBankOpen(false)
        end
        ScheduleRefresh(0.5, "BANKFRAME_CLOSED")
    elseif event == "PLAYERBANKSLOTS_CHANGED" then
        if ZC.RecipesData and ZC.RecipesData.bankOpen and ZC.RecipesData.ScanBank and not ZC.inCombat then
            pcall(ZC.RecipesData.ScanBank, ZC.RecipesData)
        end
        ScheduleRefresh(0.5, "PLAYERBANKSLOTS_CHANGED")
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if ZC.RecipesData and ZC.RecipesData.OnItemInfoReceived then
            pcall(ZC.RecipesData.OnItemInfoReceived, ZC.RecipesData, arg1)
        end
    elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_UPDATE" or event == "TRADE_SKILL_DATA_SOURCE_CHANGED" or event == "TRADE_SKILL_LIST_UPDATE" then
        if ZC.RecipesData and ZC.RecipesData.ScanTradeSkillWindow then
            pcall(ZC.RecipesData.ScanTradeSkillWindow, ZC.RecipesData)
        end
        ScheduleRefresh(0.5, event)
    elseif event == "PLAYER_REGEN_DISABLED" then
        ZC.inCombat = true
    elseif event == "PLAYER_REGEN_ENABLED" then
        if ZC._restoreNameplates then ZC:RestoreMarkerNameplates() end
        ZC.inCombat = false
        ScheduleRefresh(0.5, "PLAYER_REGEN_ENABLED")
    elseif event == "TRADE_SKILL_CLOSE" or event == "SKILL_LINES_CHANGED" or event == "LEARNED_SPELL_IN_TAB" or event == "LEARNED_SPELL_IN_SKILL_LINE" or event == "CHAT_MSG_SKILL" then
        if ZC.RecipesData and ZC.RecipesData.ScanKnownSpells then
            pcall(ZC.RecipesData.ScanKnownSpells, ZC.RecipesData)
        end
        ScheduleRefresh(0.5, event)
    else
        ScheduleRefresh(0.6, event or "event")
    end
    end
    if ZC.Debug and ZC.Debug.CaptureCall then
        ZC.Debug:CaptureCall(handleEvent)
    else
        local ok, err = pcall(handleEvent)
        if not ok then
            if ZC.Debug and ZC.Debug.RecordError then pcall(ZC.Debug.RecordError, ZC.Debug, err) end
            if ZC.Log then pcall(ZC.Log, ZC, "ERROR " .. tostring(err)) end
        end
    end
end)

SLASH_ZONECLEARER1 = "/zc"
SLASH_ZONECLEARER2 = "/zoneclearer"
SlashCmdList["ZONECLEARER"] = function(msg)
    local cmd = string.lower((msg or ""):match("^%s*(.-)%s*$"))
    if cmd == "show" then
        ZoneClearerDB.showTracker = true
        ZC.UI.tracker:Show()
        ZC:Refresh()
    elseif cmd == "hide" then
        ZoneClearerDB.showTracker = false
        ZC.UI.tracker:Hide()
        if ZC.UI.HidePartyPanel then ZC.UI:HidePartyPanel() end
        if ZC.UI.filtersFrame then ZC.UI.filtersFrame:Hide() end
    elseif cmd == "refresh" then
        ZC.lockedTopID = nil
        ZC:Refresh()
        ZC:Print("Route refreshed.")
    elseif cmd == "zone" then
        ZC:LockToCurrentZone()
    elseif cmd == "checklist" or cmd == "list" then
        ZC.UI:ToggleChecklist()
    elseif cmd == "arrow" then
        ZC:ToggleArrow()
    elseif cmd == "pause" then
        ZC:TogglePause()
    elseif cmd == "worldmap" then
        ZoneClearerDB.showWorldMap = not (ZoneClearerDB.showWorldMap ~= false)
        ZC:ApplyGuidanceDisplay()
        ZC:Print("World map route " .. ((ZoneClearerDB.showWorldMap ~= false) and "shown." or "hidden."))
    elseif cmd == "minimaproute" then
        ZoneClearerDB.showMinimapRoute = not (ZoneClearerDB.showMinimapRoute ~= false)
        ZC:ApplyGuidanceDisplay()
        ZC:Print("Minimap route " .. ((ZoneClearerDB.showMinimapRoute ~= false) and "shown." or "hidden."))
    elseif cmd == "trail" then
        if ZC.Trail and ZC.Trail.Toggle then ZC.Trail:Toggle() end
    elseif cmd == "help" or cmd == "?" then
        ZC:PrintHelp()
    elseif cmd == "tour" then
        if ZC.Polish and ZC.Polish.ShowTour then ZC.Polish:ShowTour(true) end
    elseif cmd == "recipes" or cmd == "recipe" then
        if ZC.UI.OpenChecklistTab then
            ZC.UI:OpenChecklistTab("RECIPES")
        else
            if not ZC.UI.checklist then ZC.UI:CreateChecklist() end
            ZC.UI.clTab = "RECIPES"
            ZC.UI:PopulateChecklist(ZC.lastScan)
            ZC.UI.checklist:Show()
        end
        local scan = ZC.lastScan
        local done = scan and scan.stats and scan.stats.recipesDone or 0
        local total = scan and scan.stats and scan.stats.recipesTotal or 0
        ZC:Print(string.format("Zone-unique recipes in %s: %d/%d known.%s",
            scan and scan.zoneName or "zone", done, total,
            (ZoneClearerDB.includeRecipes == false) and " Recipes routing is off." or ""))
    elseif cmd == "pets" or cmd == "pet" or cmd == "companions" then
        if ZC.UI.OpenChecklistTab then
            ZC.UI:OpenChecklistTab("PETS")
        end
        local scan = ZC.lastScan
        local done = scan and scan.stats and scan.stats.petsDone or 0
        local total = scan and scan.stats and scan.stats.petsTotal or 0
        ZC:Print(string.format("Zone-unique companions in %s: %d/%d owned.%s",
            scan and scan.zoneName or "zone", done, total,
            (ZoneClearerDB.includePets == false) and " Pet routing is off." or ""))
    elseif cmd == "trainers" or cmd == "trainer" then
        if ZC.UI.OpenChecklistTab then
            ZC.UI:OpenChecklistTab("TRAINERS")
        end
        local scan = ZC.lastScan
        local done = scan and scan.stats and scan.stats.trainersDone or 0
        local total = scan and scan.stats and scan.stats.trainersTotal or 0
        ZC:Print(string.format("Profession trainers in %s: %d/%d done or outgrown.%s",
            scan and scan.zoneName or "zone", done, total,
            (ZoneClearerDB.includeTrainers == true) and "" or " Trainer routing is off."))
    elseif cmd == "filters" or cmd == "filter" then
        if ZC.UI.ToggleFilters then
            ZC.UI:ToggleFilters()
        end
    elseif cmd == "options" or cmd == "option" or cmd == "settings" then
        if ZC.UI.OpenOptionsPanel then
            ZC.UI:OpenOptionsPanel()
        elseif ZC.UI.ToggleFilters then
            ZC.UI:ToggleFilters()
        end
    elseif cmd == "flights" or cmd == "flight" then
        if ZC.UI.OpenChecklistTab then
            ZC.UI:OpenChecklistTab("FLIGHTS")
        else
            if not ZC.UI.checklist then ZC.UI:CreateChecklist() end
            ZC.UI.clTab = "FLIGHTS"
            ZC.UI:PopulateChecklist(ZC.lastScan)
            ZC.UI.checklist:Show()
        end
        local fps = ZC.lastScan and ZC.lastScan.flightPoints or {}
        local known = 0
        for i = 1, #fps do if fps[i].known then known = known + 1 end end
        ZC:Print(string.format("Flight points in %s: %d/%d unlocked.%s", ZC.lastScan and ZC.lastScan.zoneName or "zone", known, #fps,
            (ZC.Flights and not ZC.Flights:HasScanned()) and " Open any flight master once so ZoneClearer can read your unlocked flight paths." or ""))
    elseif cmd == "minimap" then
        ZoneClearerDB.minimapHide = not (ZoneClearerDB.minimapHide == true)
        if ZC.UI.UpdateMinimapButton then ZC.UI:UpdateMinimapButton() end
        ZC:Print("Minimap button " .. (ZoneClearerDB.minimapHide and "hidden." or "shown."))
    elseif cmd == "share" then
        if ZC.Sync and ZC.Sync.ShareMissingQuests then ZC.Sync.ShareMissingQuests() end
    elseif cmd == "sync" then
        ZC:SetSyncGroup(not (ZoneClearerDB.syncGroup == true))
    elseif cmd == "ammo" then
        local n = tonumber(rest)
        if n and ZC.HunterSupplies and ZC.HunterSupplies.SetThreshold and ZC.HunterSupplies:SetThreshold(n) then
            ZC:Print("Ammo reminder threshold set to " .. tostring(math.floor(n)) .. ".")
            ZC:Refresh()
        else
            local cur = ZC.HunterSupplies and ZC.HunterSupplies.Threshold and ZC.HunterSupplies:Threshold() or 400
            ZC:Print("Ammo reminder threshold is " .. tostring(cur) .. ". Use /zc ammo 400 to change it.")
        end
    elseif cmd == "follow" then
        ZoneClearerDB.followMyRoute = not (ZoneClearerDB.followMyRoute ~= false)
        ZC:Print("Follow party route " .. ((ZoneClearerDB.followMyRoute ~= false) and "on." or "off."))
        ZC:Refresh()
    elseif cmd == "skip" then
        local stop = ZC.lastRoute and ZC.lastRoute[1]
        if stop then ZC:SkipStop(stop) else ZC:Print("No current stop to skip.") end
    elseif cmd == "overview" or cmd == "world" then
        if ZC.UI.ToggleOverview then ZC.UI:ToggleOverview() end
    elseif cmd == "hidden" then
        if ZC.UI.OpenChecklistTab then ZC.UI:OpenChecklistTab("HIDDEN") end
    elseif cmd == "hubs" then
        ZoneClearerDB.hubRouting = not (ZoneClearerDB.hubRouting ~= false)
        ZC:Print("Hub routing " .. ((ZoneClearerDB.hubRouting ~= false) and "on." or "off."))
        ZC:Refresh()
    elseif cmd == "combat" then
        ZoneClearerDB.quietCombat = not (ZoneClearerDB.quietCombat ~= false)
        ZC:Print("Quiet combat mode " .. ((ZoneClearerDB.quietCombat ~= false) and "on." or "off."))
        ZC:Refresh()
    elseif cmd == "suppressed" or cmd == "unavailable" then
        ZC:PrintSuppressedQuests()
    elseif cmd == "unsuppress" or cmd == "restorequests" then
        if ZC.QuestData and ZC.QuestData.ClearAllSuppressions then
            ZC.QuestData:ClearAllSuppressions()
        end
        ZC:Print("Cleared auto-suppressed quests.")
        ZC:Refresh()
    elseif cmd == "bug send" then
        if ZC.BugReport and ZC.BugReport.Send then
            ZC.BugReport:Send()
        else
            ZC:Print("Stellar Cartography Beacon isn't installed.")
        end
    elseif cmd == "bug" or cmd == "diag" or cmd == "diagnostics" then
        ZC.UI:ShowDiagnostics()
        if ZC.BugReport and ZC.BugReport.HintLine then
            local hint = ZC.BugReport:HintLine()
            if hint then ZC:Print(hint) end
        end
    elseif cmd == "perf" then
        if ZC.Debug and ZC.Debug.PrintPerf then
            ZC.Debug:PrintPerf()
        else
            ZC:Print("Performance counters are not ready.")
        end
    elseif cmd == "reset" then
        ZoneClearerDB.trackerPos = nil
        ZoneClearerDB.arrowPos = nil
        ZoneClearerDB.filtersPos = nil
        if ZC.UI.filtersFrame then
            ZC.UI.filtersFrame:ClearAllPoints()
            if ZC.UI.AnchorFilters then ZC.UI:AnchorFilters() end
        end
        ZC.UI.tracker:ClearAllPoints()
        ZC.UI.tracker:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -36, -150)
        ZC.Arrow.frame:ClearAllPoints()
        ZC.Arrow.frame:SetPoint("TOP", UIParent, "TOP", 0, -110)
        ZC:Print("Window positions reset.")
    else
        if ZC.UI.tracker:IsShown() then
            ZoneClearerDB.showTracker = false
            ZC.UI.tracker:Hide()
            if ZC.UI.HidePartyPanel then ZC.UI:HidePartyPanel() end
            if ZC.UI.filtersFrame then ZC.UI.filtersFrame:Hide() end
        else
            ZoneClearerDB.showTracker = true
            ZC.UI.tracker:Show()
            ZC:Refresh()
        end
    end
end


--------------------------------------------------------------------------------
-- v1.2.0 debug ring buffer (last 20 entries)
--------------------------------------------------------------------------------
ZC.debugLog = {}
ZC.DEBUG_MAX = 20

if not ZC.ForwardLuaError then
    function ZC:ForwardLuaError()
        return false
    end
end
if not ZC.Catch then
    function ZC:Catch(fn, ...)
        return pcall(fn, ...)
    end
end

function ZC:Log(msg)
    local t = (GetTime and GetTime()) or 0
    local stamp = string.format("%.1f", t)
    if date then
        local ok, d = pcall(date, "%H:%M:%S")
        if ok and d then stamp = d end
    end
    local line = stamp .. " " .. tostring(msg)
    self.debugLog[#self.debugLog + 1] = line
    while #self.debugLog > self.DEBUG_MAX do
        table.remove(self.debugLog, 1)
    end
end

-- Never replace the global error handler. Blizzard clicks must stay untainted.

function ZC:SetSyncGroup(on)
    if not ZoneClearerDB then return end
    local want = on and true or false
    local was = ZoneClearerDB.syncGroup == true
    ZoneClearerDB.syncGroup = want
    if want and not was then
        self:Log("Sync Group ON")
        if self.Sync then
            self.Sync.Register()
            -- Immediate PING + full state (works whether toggled before or after joining).
            self.Sync.SendPing(true)
            self.syncForceState = true
            self.syncBroadcastDirty = true
        end
        self:Print("Sync Group |cFF77DD77ON|r. Party members who also enable it will share zone progress.")
    elseif not want and was then
        self:Log("Sync Group OFF")
        if self.Sync then
            self.Sync.BroadcastOff()
            self.Sync.ClearAll("sync off")
        end
        self.lastSyncFingerprint = nil
        self.lastRouteSignature = nil
        self:Print("Sync Group |cFFFFAA33OFF|r.")
    end
    if ZoneClearerDB then ZoneClearerDB.syncGroupDefaultOn1206 = true end
    self:Refresh()
end

local SyncFingerprint

-- Answer a partner ping. If the zone scan is not ready yet, remember the ping
-- and reply as soon as the scan finishes. Dropping the reply leaves both sides
-- waiting forever after a reload.
function ZC:AnswerSyncPing()
    if self.lastScan then
        self._pendingPingReply = nil
        self:BroadcastSyncIfNeeded(true)
    else
        self._pendingPingReply = true
    end
end

-- Send party state from the last scan. A ping must not rebuild the route.
function ZC:BroadcastSyncIfNeeded(force)
    local Sync = self.Sync
    local scan = self.lastScan
    if not Sync or not scan or not ZoneClearerDB or ZoneClearerDB.syncGroup ~= true then return end
    if not Sync.InPartyNotRaid or not Sync.InPartyNotRaid() then return end
    local active, completed = Sync.BuildMySets(scan)
    Sync.myZone, Sync.myActive, Sync.myCompleted = scan.mapID, active, completed
    Sync.myLevel = UnitLevel and UnitLevel("player") or 0
    if Sync.BuildMyProgress then
        local progress, titles = Sync.BuildMyProgress(scan.activeLog)
        Sync.myProgress, Sync.myQuestTitles = progress, titles
        Sync.myHasProgress = true
    end
    local fp = SyncFingerprint(scan)
    local now = (GetTime and GetTime()) or 0
    if not force and fp == self.lastSyncFingerprint and not self.syncBroadcastDirty then return end
    if not force and self._lastSyncBroadcastAt and (now - self._lastSyncBroadcastAt) < 0.5 then
        self.syncBroadcastDirty = true
        return
    end
    self.syncForceState = false
    self.syncBroadcastDirty = false
    self.lastSyncFingerprint = fp
    self._lastSyncBroadcastAt = now
    Sync.BroadcastState(scan.mapID, active, completed, Sync.myLevel, force and true or false, Sync.myProgress)
end

SyncFingerprint = function(scan)
    if not scan then return "" end
    local a, c = {}, {}
    for q in pairs(scan.syncActive or {}) do a[#a + 1] = q end
    for q in pairs(scan.syncCompleted or {}) do c[#c + 1] = q end
    table.sort(a); table.sort(c)
    local progress = ""
    if ZC.Sync and ZC.Sync.ProgressFingerprint then
        progress = ZC.Sync.ProgressFingerprint(ZC.Sync.myProgress or {})
    end
    return tostring(scan.mapID) .. "|A:" .. table.concat(a, ",") .. "|C:" .. table.concat(c, ",") .. "|P:" .. progress
end

-- Called before routing. Merges synced peers' missing quests and sets the status line.
function ZC:ApplyPartyAndBroadcast(scan, opts)
    local Sync = self.Sync
    scan.partyStatus = nil
    self.partyPeersInZone = nil
    self.partyRouteLeader = nil
    if not Sync or not ZoneClearerDB or ZoneClearerDB.syncGroup ~= true then
        return
    end
    if not Sync.InPartyNotRaid() then
        Sync.ClearAll("not in party")
        scan.partyStatus = Sync.StatusLine and Sync.StatusLine(scan.mapID) or "|cFF7FB4FFParty Sync:|r |cFFAAAAAAstandby (not in party)|r"
        return
    end
    Sync.PruneNotInGroup()
    local peers = Sync.GetPeersInZone(scan.mapID)
    if #peers > 0 then
        local ok, catchUp = self:Catch(self.QuestData.ApplyPartySync, self.QuestData, scan, peers, opts)
        if not ok then
            self:Log("ApplyPartySync error: " .. tostring(catchUp))
            catchUp = 0
        end
        self.partyPeersInZone = peers
        local leader = Sync.RouteLeaderName(peers)
        self.partyRouteLeader = leader
        local names = {}
        for i = 1, #peers do names[#names + 1] = peers[i].display or peers[i].name end
        local me = Sync.MyName()
        local leadTxt = (leader == me) and "you lead" or ("following " .. tostring(Sync.DisplayName and Sync.DisplayName(leader) or leader))
        scan.partyStatus = string.format("|cFF7FB4FFParty Sync:|r synced with %s |cFF7FB4FF(+%d catch-up)|r |cFFAAAAAA(%s)|r",
            table.concat(names, ", "), catchUp or 0, leadTxt)
    else
        scan.partyStatus = Sync.StatusLine and Sync.StatusLine(scan.mapID) or "|cFF7FB4FFParty Sync:|r waiting for the partner's reply..."
    end

    local active, completed = Sync.BuildMySets(scan)
    Sync.myZone, Sync.myActive, Sync.myCompleted = scan.mapID, active, completed
    Sync.myLevel = UnitLevel and UnitLevel("player") or 0
    if Sync.BuildMyProgress then
        local progress, titles = Sync.BuildMyProgress(scan.activeLog)
        Sync.myProgress, Sync.myQuestTitles = progress, titles
        Sync.myHasProgress = true
    end
    local fp = SyncFingerprint(scan)
    local now = (GetTime and GetTime()) or 0
    if self.syncForceState then
        self.syncForceState = false
        self.syncBroadcastDirty = false
        self.lastSyncFingerprint = fp
        self._lastSyncBroadcastAt = now
        Sync.BroadcastState(scan.mapID, active, completed, Sync.myLevel, true, Sync.myProgress)
    elseif fp ~= self.lastSyncFingerprint or self.syncBroadcastDirty then
        if self._lastSyncBroadcastAt and (now - self._lastSyncBroadcastAt) < 0.5 then
            self.syncBroadcastDirty = true
        else
            self.lastSyncFingerprint = fp
            self.syncBroadcastDirty = false
            self._lastSyncBroadcastAt = now
            Sync.BroadcastState(scan.mapID, active, completed, Sync.myLevel, false, Sync.myProgress)
        end
    end
end

function ZC:PlayerNeedsCorpse()
    if type(UnitIsDeadOrGhost) ~= "function" then return false end
    local ok, dead = pcall(UnitIsDeadOrGhost, "player")
    return ok and dead and true or false
end

function ZC:ClearCorpse()
    self.corpseMapID, self.corpseX, self.corpseY = nil, nil, nil
end

function ZC:RememberDeathPosition()
    if not self.QuestData or not self.QuestData.GetPlayerMapAndPos then return end
    local mapID, x, y = self.QuestData:GetPlayerMapAndPos()
    if mapID and type(x) == "number" and type(y) == "number" then
        self.corpseMapID, self.corpseX, self.corpseY = mapID, x, y
    end
end

local function ReadCorpseXY(mapID)
    if not mapID or not C_DeathInfo or type(C_DeathInfo.GetCorpseMapPosition) ~= "function" then return nil end
    local ok, pos = pcall(C_DeathInfo.GetCorpseMapPosition, mapID)
    if not ok or not pos or type(pos.GetXY) ~= "function" then return nil end
    local okXY, x, y = pcall(pos.GetXY, pos)
    if not okXY or type(x) ~= "number" or type(y) ~= "number" then return nil end
    if x <= 0 and y <= 0 then return nil end
    if x < 0 or y < 0 or x > 1 or y > 1 then return nil end
    return x * 100, y * 100
end

-- While dead or running back as a ghost, point at the corpse. The client reports
-- that position with C_DeathInfo.GetCorpseMapPosition. The death location is kept
-- because the ghost is often on a different map from the corpse.
function ZC:GetCorpseStop()
    if not self:PlayerNeedsCorpse() then
        self:ClearCorpse()
        return nil
    end
    local maps, seen = {}, {}
    local function add(mapID)
        if mapID and not seen[mapID] then
            seen[mapID] = true
            maps[#maps + 1] = mapID
        end
    end
    add(self.corpseMapID)
    if C_Map and C_Map.GetBestMapForUnit then add(C_Map.GetBestMapForUnit("player")) end
    if ZoneClearerDB then add(ZoneClearerDB.targetMapID) end
    for i = 1, #maps do
        local x, y = ReadCorpseXY(maps[i])
        if x then
            self.corpseMapID, self.corpseX, self.corpseY = maps[i], x, y
            break
        end
    end
    if not self.corpseX then
        local ghost = false
        if type(UnitIsGhost) == "function" then
            local ok, isGhost = pcall(UnitIsGhost, "player")
            ghost = ok and isGhost
        end
        -- Before release the body is where the player is standing.
        if not ghost then self:RememberDeathPosition() end
    end
    if not self.corpseMapID or not self.corpseX or not self.corpseY then return nil end
    return {
        id = "player_corpse",
        kind = "CORPSE",
        name = "Your corpse",
        sublabel = "Resurrect",
        badge = "RESURRECT",
        x = self.corpseX,
        y = self.corpseY,
        mapID = self.corpseMapID,
    }
end

-- v1.7.10 hold: keep the current top stop while it is still routed, unless another
-- stop is clearly and substantially better. Ordinary movement of a few dozen yards
-- must not flip between two nearby stops. Quest pick-up / turn-in / abandon still
-- clear lockedTopID, so those take the freely solved best first stop.
-- A fresh first stop that is substantially closer, or a ready turn-in the player
-- is standing next to, releases the hold even when keeping the old stop adds
-- 90 yards or less. SWITCH_CLOSER_YARDS is how much closer the new first stop
-- must be. NEAR_TURNIN_YARDS matches the arrow "in area" distance.
ZC.SWITCH_CLOSER_YARDS = 80
ZC.NEAR_TURNIN_YARDS = 35
ZC.MAX_HOLD_DETOUR_YARDS = 140

local function RouteTotalYards(router, mapID, r, startX, startY)
    if not router or not router.DistanceYards then return 0 end
    local total, cx, cy = 0, startX or 50, startY or 50
    for i = 1, #r do
        local yards = (router.TravelYards and router:TravelYards(mapID, cx, cy, r[i].x, r[i].y, true)) or router:DistanceYards(mapID, cx, cy, r[i].x, r[i].y)
        total = total + yards
        cx, cy = r[i].x, r[i].y
    end
    return total
end

function ZC:KeepTopWithinMargin(mapID, scan, route, deferred, startX, startY, prevTopID)
    if type(deferred) == "number" then
        prevTopID = startY
        startY = startX
        startX = deferred
        deferred = nil
    end
    if not prevTopID or not route or not route[1] or route[1].id == prevTopID then return route, deferred end
    -- Do not hold an old field stop when the fresh route is still sweeping the hub.
    if route[1].kind == "PICKUP" or route[1].kind == "TURNIN" then
        local prevStop = nil
        for i = 2, #route do
            if route[i].id == prevTopID then prevStop = route[i] break end
        end
        if prevStop and prevStop.kind == "OBJECTIVE" and self.Router and self.Router.DetectQuestHub and scan and scan.stops then
            local hub = self.Router:DetectQuestHub(mapID, scan.stops, startX, startY)
            if hub then return route, deferred end
        end
    end
    local present = false
    for i = 2, #route do if route[i].id == prevTopID then present = true break end end
    if not present then return route, deferred end
    local alt, altDeferred = self.Router:Solve(mapID, scan.stops, startX, startY, ZoneClearerDB.ignoredStops, prevTopID, scan.slotInfo)
    if not alt or not alt[1] or alt[1].id ~= prevTopID then return route, deferred end
    local prevStop, newStop = nil, route[1]
    for i = 1, #route do
        if route[i].id == prevTopID then prevStop = route[i] break end
    end
    local closerBy = 0
    local newDist = nil
    if prevStop and newStop and self.Router and self.Router.DistanceYards then
        local prevDist = self.Router:DistanceYards(mapID, startX, startY, prevStop.x, prevStop.y)
        newDist = self.Router:DistanceYards(mapID, startX, startY, newStop.x, newStop.y)
        closerBy = prevDist - newDist
    end
    -- Finishing an objective does not fire QUEST_TURNED_IN, so the previous stop
    -- can still be held after walking back. Standing next to the ready turn-in
    -- the fresh route wants must drop that hold.
    if newStop and newStop.kind == "TURNIN" and newDist and newDist <= (self.NEAR_TURNIN_YARDS or 35) then
        return route, deferred
    end
    -- A substantially closer fresh stop wins even when the whole-route savings
    -- is under 90 yards. The old rule kept Revenge of Gann while the player stood
    -- at the Field to Clear turn-in, because that held route was only about 51 yards longer.
    if closerBy >= (self.SWITCH_CLOSER_YARDS or 80) then
        return route, deferred
    end
    -- Release the hold if keeping the old stop forces a large whole-route detour.
    local maxDetour = self.MAX_HOLD_DETOUR_YARDS or 140
    if #alt == #route and RouteTotalYards(self.Router, mapID, alt, startX, startY) - RouteTotalYards(self.Router, mapID, route, startX, startY) > maxDetour then
        return route, deferred
    end
    -- Two nearby stops: keep the current top so ordinary movement does not flicker.
    return alt, altDeferred
end

-- A held pickup must not keep sending the player away from an unfinished
-- objective they are already standing at, unless that pickup route is shorter
-- by at least SWITCH_CLOSER_YARDS.
function ZC:PreferNearbyObjective(mapID, scan, route, deferred, startX, startY)
    if type(deferred) == "number" then
        startY = startX
        startX = deferred
        deferred = nil
    end
    if not route or not route[1] or route[1].kind ~= "PICKUP" then return route, deferred end
    -- In a quest hub the pickup stays first even when an objective is close.
    if self.Router and self.Router.DetectQuestHub and scan and scan.stops then
        local hub = self.Router:DetectQuestHub(mapID, scan.stops, startX, startY)
        if hub then return route, deferred end
    end
    local ignored = ZoneClearerDB and ZoneClearerDB.ignoredStops
    local pickupDist = self.Router:DistanceYards(mapID, startX, startY, route[1].x, route[1].y)
    local nearObj, nearDist = nil, 45
    for i = 1, #(scan.stops or {}) do
        local s = scan.stops[i]
        if s.kind == "OBJECTIVE" and not (ignored and ignored[s.id]) and type(s.x) == "number" and type(s.y) == "number" then
            local d = self.Router:DistanceYards(mapID, startX, startY, s.x, s.y)
            if d <= nearDist and d < pickupDist then
                nearDist = d
                nearObj = s
            end
        end
    end
    if not nearObj then return route, deferred end
    local alt, altDeferred = self.Router:Solve(mapID, scan.stops, startX, startY, ZoneClearerDB.ignoredStops, nearObj.id, scan.slotInfo)
    if not alt or not alt[1] or alt[1].id ~= nearObj.id then return route, deferred end
    if RouteTotalYards(self.Router, mapID, route, startX, startY) + (self.SWITCH_CLOSER_YARDS or 80) > RouteTotalYards(self.Router, mapID, alt, startX, startY) then
        return alt, altDeferred
    end
    return route, deferred
end

-- Called after routing. Leader broadcasts ordered stops; followers adopt the leader's order.
function ZC:LockPartyRoute(scan, route, startX, startY)
    local Sync = self.Sync
    if not Sync or not self.partyPeersInZone or #self.partyPeersInZone == 0 then return route, nil end
    route = route or {}
    local me = Sync.MyName()
    local leader = self.partyRouteLeader
    if leader == me then
        local ids, seen = {}, {}
        for i = 1, #route do
            local c = Sync.CanonId(route[i])
            if c and not seen[c] then
                seen[c] = true
                ids[#ids + 1] = c
            end
        end
        local top = route[1]
        local sig = tostring(scan.mapID) .. ":" .. table.concat(ids, ",") .. ":" .. tostring(top and Sync.CanonId(top)) .. ":" .. tostring(top and top.x) .. "," .. tostring(top and top.y)
        local now = Sync.Now()
        if sig ~= self.lastRouteSignature or (now - (self.lastRouteSentAt or 0)) > 20 then
            self.lastRouteSignature = sig
            self.lastRouteSentAt = now
            Sync.BroadcastRoute(scan.mapID, ids, 15)
            if top then Sync.BroadcastTarget(scan.mapID, top) end
            self:Log("Leader route sent " .. math.min(#ids, 15) .. "/" .. #ids .. " stops" .. (top and (" top " .. tostring(Sync.CanonId(top))) or ""))
        end
        return route, nil
    end
    if ZoneClearerDB and ZoneClearerDB.followMyRoute == false then
        return route, nil
    end
    local lr = Sync.leaderRoute
    local lt = Sync.leaderTarget
    local keys = nil
    if lr and lr.from == leader and tonumber(lr.zone) == tonumber(scan.mapID) and lr.keys and #lr.keys > 0 then
        keys = lr.keys
    end
    local target = nil
    if lt and lt.from == leader and tonumber(lt.zone) == tonumber(scan.mapID) then
        target = lt
    elseif keys and keys[1] then
        -- No target packet yet: use leader's first canonical key if we have that stop.
        target = nil
    end
    if keys or target then
        local disp = Sync.DisplayName and Sync.DisplayName(leader) or leader
        return Sync.ApplyLeaderPlan(route, keys, target, scan.mapID, disp, startX, startY), leader
    end
    return route, nil
end

-- Roster changed: clear if we left, otherwise PING + state now and again shortly after.
function ZC:OnRosterUpdate()
    local Sync = self.Sync
    if not Sync then return end
    if not Sync.InPartyNotRaid() then
        Sync.ClearAll("left party")
        self.lastSyncFingerprint = nil
        self.lastRouteSignature = nil
        self.lockedTopID = nil
        return
    end
    Sync.PruneNotInGroup()
    if ZoneClearerDB and ZoneClearerDB.syncGroup then
        Sync.SendPing(true)
        self.syncForceState = true
        self.syncPingWait = 2
        self.followUpPingAt = Sync.Now() + 1.8
    end
end

function ZC:SyncTick()
    local Sync = self.Sync
    if not Sync or not ZoneClearerDB then return end
    if not ZoneClearerDB.syncGroup and not self.followUpPingAt then
        Sync.Pump()
        return
    end
    local now = Sync.Now()
    if self.followUpPingAt and now >= self.followUpPingAt then
        self.followUpPingAt = nil
        if ZoneClearerDB.syncGroup and Sync.InPartyNotRaid() then
            Sync.SendPing(true)
            self:AnswerSyncPing()
        end
    end
    if self._pendingPingReply and self.lastScan then
        self:AnswerSyncPing()
    end
    -- Keep requesting a handshake until a peer has committed zone on E.
    -- H creates a peer entry immediately, so PeerCount() == 0 stopped retries
    -- even when E never arrived and the peer still had no zone.
    local committed = Sync.HasCommittedPeer and Sync.HasCommittedPeer() or (Sync.PeerCount() > 0)
    if Sync.RecoverDesync then
        local recovered = Sync.RecoverDesync(now)
        if recovered then
            self:BroadcastSyncIfNeeded(true)
        end
    end
    if committed then
        self.syncPingWait = 2
    elseif ZoneClearerDB.syncGroup and Sync.InPartyNotRaid() then
        local wait = self.syncPingWait or 2
        if now - (self.lastHeartbeatAt or 0) >= wait then
            self.lastHeartbeatAt = now
            Sync.SendPing()
            local queued = Sync.HasQueuedHandshake and Sync.HasQueuedHandshake()
            if not queued then
                self:AnswerSyncPing()
            end
            self.syncPingWait = math.min(30, wait * 2)
        end
    end
    Sync.Pump()
end

local overviewTicker = CreateFrame("Frame")
local overviewAccum = 0
overviewTicker:SetScript("OnUpdate", function(_, elapsed)
    overviewAccum = overviewAccum + (elapsed or 0)
    if overviewAccum < 0.6 then return end
    overviewAccum = 0
    if not ZC.OverviewBackgroundStep then return end
    if ZC.QuestData and ZC.QuestData.GetPlayerPosOnMap and ZoneClearerDB then
        local mapID = ZoneClearerDB.targetMapID
        local curMap, px, py = ZC.QuestData:GetPlayerPosOnMap(mapID)
        if px and ZC._overviewX and ZC.Router and ZC.Router.DistanceYards then
            local moved = ZC.Router:DistanceYards(curMap or mapID, ZC._overviewX, ZC._overviewY, px, py)
            if moved >= 2 then
                ZC._overviewX, ZC._overviewY = px, py
                ZC._overviewMovedAt = (GetTime and GetTime()) or 0
                return
            end
        end
        ZC._overviewX, ZC._overviewY = px, py
        local now = (GetTime and GetTime()) or 0
        if ZC._overviewMovedAt and (now - ZC._overviewMovedAt) < 2 then return end
    end
    pcall(ZC.OverviewBackgroundStep, ZC)
end)

-- Drain the party-sync send queue. The prefix burst can send the handshake at once.
local syncTicker = CreateFrame("Frame")
local syncAccum = 0
syncTicker:SetScript("OnUpdate", function(_, elapsed)
    syncAccum = syncAccum + (elapsed or 0)
    if syncAccum < 0.10 then return end
    syncAccum = 0
    if ZC.SyncTick then
        ZC:SyncTick()
    end
end)

---------------------------------------------------------------------------
-- Walking updates the arrow. A full route rebuild waits for a real quest,
-- objective, zone, or party-state change. Position alone never rescans.
---------------------------------------------------------------------------
ZC.PERIODIC_RECALC = 1.0
ZC.PERIODIC_MOVE_YARDS = 2.0
-- Walking a few yards only needs a live arrow. Rebuild the route after a
-- longer walk, or when walking costs finish, and do not rescan the zone.
ZC.PERIODIC_REPLAN_YARDS = 40
ZC.PERIODIC_REPLAN_SECONDS = 8

function ZC:ShouldRunPeriodicRefresh()
    if not ZoneClearerDB or refreshPending then return false end
    local targetMapID = ZoneClearerDB.targetMapID
    if not self.lastScan or self.lastScan.mapID ~= targetMapID then return true end
    local needsCorpse = self:PlayerNeedsCorpse()
    if self._lastRefreshDead ~= needsCorpse then return true end
    local trackerShown = self.UI and self.UI.tracker and self.UI.tracker.IsShown and self.UI.tracker:IsShown()
    local inInstance = self.Arrow and self.Arrow.IsPlayerInInstance and self.Arrow:IsPlayerInInstance()
    local arrowShown = (ZoneClearerDB.showArrow ~= false) and (needsCorpse or not inInstance)
    if not trackerShown and not arrowShown and ZoneClearerDB.syncGroup ~= true then
        return false
    end
    if not self.QuestData or not self.QuestData.GetPlayerPosOnMap then return true end
    local curMap, px, py = self.QuestData:GetPlayerPosOnMap(targetMapID)
    if curMap ~= self._lastRefreshMap then return true end
    if (px == nil) ~= (self._lastRefreshX == nil) then return true end
    if not px or not py then return false end
    if self.Router and self.Router.DistanceYards and self._lastRefreshX and self._lastRefreshY then
        local moved = self.Router:DistanceYards(targetMapID, self._lastRefreshX, self._lastRefreshY, px, py)
        if moved < (self.PERIODIC_MOVE_YARDS or 2.0) then return false end
    end
    return true
end

function ZC:ShouldReplanRoute()
    if not self.lastScan then return true end
    local targetMapID = ZoneClearerDB and ZoneClearerDB.targetMapID
    if not targetMapID or self.lastScan.mapID ~= targetMapID then return true end
    if not self.QuestData or not self.QuestData.GetPlayerPosOnMap then return true end
    local curMap, px, py = self.QuestData:GetPlayerPosOnMap(targetMapID)
    if curMap ~= self._lastReplanMap and curMap ~= self._lastRefreshMap then return true end
    if not px or not py or not self._lastReplanX or not self._lastReplanY then return true end
    if self.Router and self.Router.DistanceYards then
        local moved = self.Router:DistanceYards(targetMapID, self._lastReplanX, self._lastReplanY, px, py)
        if moved >= (self.PERIODIC_REPLAN_YARDS or 40) then return true end
        local now = (GetTime and GetTime()) or 0
        if moved >= (self.PERIODIC_MOVE_YARDS or 2.0) and self._lastReplanAt and (now - self._lastReplanAt) >= (self.PERIODIC_REPLAN_SECONDS or 8) then
            return true
        end
    end
    return false
end

-- Cheap work while the player walks: keep the arrow, pins, and guard flag
-- current without scanning the zone or solving the route again.
function ZC:RefreshMoving()
    local perfStart = self.Debug and self.Debug.PerfNow and self.Debug:PerfNow()
    if self.Arrow and self.Arrow.UpdateNavigation and self.Arrow.currentStop then
        pcall(self.Arrow.UpdateNavigation, self.Arrow)
    end
    if self.Polish and self.Polish.ShowPins and not self:GuidancePaused() then
        pcall(self.Polish.ShowPins, self.Polish, self.lastRoute)
    end
    if self.GuardFlag and self.GuardFlag.Active and self.GuardFlag:Active() and self.QuestData and self.Router then
        local flag = self.GuardFlag:Active()
        local mapID = flag and flag.mapID
        local curMap, px, py = self.QuestData:GetPlayerPosOnMap(mapID)
        if flag and px and py and curMap == mapID then
            local yards = self.Router:DistanceYards(mapID, px, py, flag.x, flag.y)
            if yards <= 10 then
                self.GuardFlag:Clear()
                if self.ScheduleRefresh then self.ScheduleRefresh(0.5, "guard-flag") end
            end
        end
    end
    if perfStart and self.Debug then self.Debug:NotePerf("periodic", perfStart) end
end

local periodicFrame = CreateFrame("Frame")
local periodicAccum = 0
periodicFrame:SetScript("OnUpdate", function(_, elapsed)
    -- Time-slice pathfinding every frame so A* never hitches the Lua thread.
    local frameStart = (debugprofilestop and debugprofilestop()) or ((os.clock() or 0) * 1000)
    local budget = ZC.FRAME_BUDGET_MS or 3.5
    -- A login timer can be missed. Run the due refresh from the frame update too.
    if ZC.RunDueRefresh then
        local okDue, errDue = pcall(ZC.RunDueRefresh, ZC)
        if not okDue then RecordRefreshProblem(errDue) end
    end
    if ZC._refreshCo then
        ZC:PumpRefresh(budget)
        local now = (GetTime and GetTime()) or 0
        if ZC._refreshCo and not ZC._trackerUpdated and ZC._refreshStartedAt and (now - ZC._refreshStartedAt) >= 4 then
            -- The sliced refresh stopped making progress. Paint directly so the
            -- window cannot stay blank after login.
            RecordRefreshProblem("Startup refresh did not finish")
            ZC._refreshCo = nil
            ZC._workDeadline = nil
            local okPaint, errPaint = pcall(ZC.Refresh, ZC)
            if not okPaint then RecordRefreshProblem(errPaint) end
        end
    elseif ZC.UI and ZC.UI.tracker and ZC.UI.tracker.IsShown and ZC.UI.tracker:IsShown()
        and not ZC._trackerUpdated and not ZC._refreshCo and not refreshPending
        and not (ZC.QuestDialogOpen and ZC:QuestDialogOpen()) then
        -- Login or reload must fill the window even if the first refresh never painted it.
        ScheduleRefresh(0.5, "PLAYER_ENTERING_WORLD")
    end
    -- A hidden child panel used to look like an open quest window, so the first
    -- paint waited for a close event that never came. If that wait lasts about
    -- 5 seconds and no real giver window is on screen, paint anyway.
    if not ZC._trackerUpdated and ZC._refreshAfterDialog and ZC._dialogDeferSince then
        local now = (GetTime and GetTime()) or 0
        local dialogOnScreen = ZC.FrameOnScreen(_G.GossipFrame) or ZC.FrameOnScreen(_G.QuestFrame)
        if (now - ZC._dialogDeferSince) >= 5 and not dialogOnScreen then
            ClearDialogDefer()
            ScheduleRefresh(0.5, "dialog-guard-timeout")
        end
    end
    local used = ((debugprofilestop and debugprofilestop()) or ((os.clock() or 0) * 1000)) - frameStart
    local left = budget - used
    if ZC.Pathfinder and ZC.Pathfinder.Pump and left > 0.4 then
        local pumpStart = ZC.Debug and ZC.Debug.PerfNow and ZC.Debug:PerfNow()
        pcall(ZC.Pathfinder.Pump, ZC.Pathfinder, left)
        if pumpStart then ZC.Debug:NotePerf("pathfinder", pumpStart) end
        if ZC.Pathfinder.costsJustFinished then
            ZC.Pathfinder.costsJustFinished = nil
            ZC._pendingCostReplan = true
        elseif ZC.Pathfinder.activePathUpdated then
            ZC.Pathfinder.activePathUpdated = nil
            if ZC.Trail and ZC.Trail.Refresh then pcall(ZC.Trail.Refresh, ZC.Trail) end
        end
    end
    periodicAccum = periodicAccum + (elapsed or 0)
    if periodicAccum < ZC.PERIODIC_RECALC then return end
    periodicAccum = 0
    -- Distance keeps updating even while a route rebuild waits on pathfinding.
    if ZC.Arrow and ZC.Arrow.UpdateNavigation and ZC.Arrow.currentStop then
        pcall(ZC.Arrow.UpdateNavigation, ZC.Arrow)
    end
    -- Keep the route rebuild off a frame that is still finishing a path search.
    if ZC.Pathfinder and ZC.Pathfinder.HasWork and ZC.Pathfinder:HasWork() then
        if ZC:ShouldRunPeriodicRefresh() then ZC:RefreshMoving() end
        return
    end
    if ZC:QuestDialogOpen() then
        if ZC:ShouldRunPeriodicRefresh() then ZC:RefreshMoving() end
        NoteDialogDefer()
        return
    end
    if ZC._pendingCostReplan and ZC.lastScan then
        ZC._pendingCostReplan = nil
        -- New walking costs can change the route, but this is not a position tick.
        -- Reuse the last scan and spread the solve across frames.
        ScheduleRefresh(0.5, "path-costs", { reuseScan = true })
        return
    end
    if ZC:ShouldRunPeriodicRefresh() then
        ZC:RefreshMoving()
    end
end)

---------------------------------------------------------------------------
-- v1.5.0: proximity ping for uncollected Library Books & Secrets
---------------------------------------------------------------------------
ZC.pingedSecrets = {}
ZC.NEARBY_YARDS = 60
ZC.NEARBY_COOLDOWN = 300

function ZC:PlayNearbyChime()
    if type(PlaySound) ~= "function" then return end
    local id = (SOUNDKIT and SOUNDKIT.MAP_PING) or 8959
    if not pcall(PlaySound, id, "Master") then pcall(PlaySound, 8959) end
end

function ZC:CheckNearbySecrets()
    if not ZoneClearerDB then return 0 end
    if ZoneClearerDB.includeSecrets == false then return 0 end
    if self.Arrow and self.Arrow.IsPlayerInInstance and self.Arrow:IsPlayerInInstance() then return 0 end
    local mapID = self.QuestData:GetPlayerZoneMap()
    if not mapID then return 0 end
    local curMap, px, py = self.QuestData:GetPlayerPosOnMap(mapID)
    if curMap ~= mapID or not px or not py then return 0 end
    local ctx = self.QuestData:GetPlayerContext()
    local entries = self.SecretsData:GetEntriesForZone(mapID, ctx and ctx.faction)
    local now = GetTime and GetTime() or 0
    local pinged = 0
    for _, e in ipairs(entries) do
        local skipDungeon = e.inDungeon and not ZoneClearerDB.includeDungeons
        local carrying = self.SecretsData.IsCarrying and self.SecretsData:IsCarrying(e) or false
        if not skipDungeon and not carrying and not self.SecretsData:IsCollected(e) and type(e.x) == "number" then
            local d = self.Router:DistanceYards(mapID, px, py, e.x, e.y)
            local last = self.pingedSecrets[e.id]
            if d <= self.NEARBY_YARDS and (not last or (now - last) >= self.NEARBY_COOLDOWN) then
                self.pingedSecrets[e.id] = now
                pinged = pinged + 1
                local label = (e.kind == "BOOK") and "Book" or "Secret"
                self:Print(string.format("Nearby %s (~%d yds): %s (%.1f, %.1f)", label, math.floor(d + 0.5), e.name or e.id, e.x, e.y))
                self:PlayNearbyChime()
                self.nearbySecretID = "secret_" .. tostring(e.id)
                self.nearbySecretUntil = now + 10
            end
        end
    end
    if pinged > 0 then
        if self.Arrow and self.Arrow.ShowNearby then self.Arrow:ShowNearby(self.nearbySecretID) end
        ScheduleRefresh(0.5, "manual")
    end
    return pinged
end

if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(2, function() pcall(ZC.CheckNearbySecrets, ZC) end)
end
