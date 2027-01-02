local addonName, ZC = ...

local Router = {}
ZC.Router = Router

function Router:GetMapScale(uiMapID)
    if uiMapID then
        self._mapScale = self._mapScale or {}
        local cached = self._mapScale[uiMapID]
        if cached then return cached[1], cached[2] end
    end
    if uiMapID and C_Map and C_Map.GetMapWorldSize then
        local ok, w, h = pcall(C_Map.GetMapWorldSize, uiMapID)
        if ok and type(w) == "number" and w > 100 and type(h) == "number" and h > 100 then
            local sx, sy = w / 100, h / 100
            self._mapScale[uiMapID] = { sx, sy }
            return sx, sy
        end
    end
    return 35.0, 23.33
end

function Router:DistanceYards(uiMapID, x1, y1, x2, y2)
    local sx, sy = self:GetMapScale(uiMapID)
    local dx = (x2 - x1) * sx
    local dy = (y2 - y1) * sy
    return math.sqrt(dx * dx + dy * dy)
end

-- Walking / road-weighted yards when nav data is installed; otherwise Euclidean.
-- Live clients never run A* here: Pathfinder returns a cached cost or a
-- straight-line estimate and fills missing pairs across later frames.
function Router:TravelYards(uiMapID, x1, y1, x2, y2, useBudget)
    local PF = ZC.Pathfinder
    if PF and PF.HasNavData and PF:HasNavData() then
        local cost = PF:TravelCost(uiMapID, x1, y1, x2, y2, { useBudget = useBudget ~= false })
        if type(cost) == "number" then return cost end
    end
    return self:DistanceYards(uiMapID, x1, y1, x2, y2)
end

function Router:WalkYards(uiMapID, x1, y1, x2, y2)
    local PF = ZC.Pathfinder
    if PF and PF.WalkYards and PF.HasNavData and PF:HasNavData() then
        local walk = PF:WalkYards(uiMapID, x1, y1, x2, y2)
        if type(walk) == "number" then return walk end
    end
    return self:DistanceYards(uiMapID, x1, y1, x2, y2)
end

local KIND_RANK = { PICKUP = 1, OBJECTIVE = 2, TURNIN = 3 }

local function PrecedenceOK(route)
    local seen = {}
    for i = 1, #route do
        local s = route[i]
        local qid = s.questID
        if qid then
            local rank = KIND_RANK[s.kind]
            if rank then
                local prev = seen[qid] or 0
                if rank < prev then return false end
                if s.kind == "PICKUP" and prev >= 2 then return false end
                if s.kind == "OBJECTIVE" and prev >= 3 then return false end
                if rank > prev then seen[qid] = rank end
            end
        end
    end
    return true
end

local function PendingEarlierStop(stop, active, used)
    local qid = stop.questID
    local rank = KIND_RANK[stop.kind]
    if not qid or not rank or rank <= 1 then return false end
    for i = 1, #active do
        if not used[i] then
            local s = active[i]
            if s.questID == qid then
                local r = KIND_RANK[s.kind]
                if r and r < rank then return true end
            end
        end
    end
    return false
end

-- Check whether a candidate route order never exceeds maxSlots at any point
local function IsSlotSafe(route, startSlots, maxSlots)
    local slots = startSlots
    for i = 1, #route do
        local s = route[i]
        if s.kind == "PICKUP" then
            if s.isOutboundBreadcrumb and (maxSlots - slots) <= 2 then
                return false
            end
            if slots >= maxSlots then
                return false
            end
            slots = slots + 1
        elseif s.kind == "TURNIN" then
            slots = math.max(0, slots - 1)
        end
    end
    return true
end

local HUB_YARDS = 150
local HUB_CLUSTER_MIN = 2
local ELSEWHERE_YARDS = 700
local AREA_YARDS = 280
local LOCAL_LOOP_YARDS = 800
local HEARTH_WALK_YARDS = 840
local RUN_YARDS_PER_SEC = 7
local KILL_SAVE_SECONDS = 45
local HEARTH_ITEM = 6948

local function StopXY(stop)
    return stop.routeX or stop.x, stop.routeY or stop.y
end

local function CopyStop(stop)
    local copy = {}
    for k, v in pairs(stop) do copy[k] = v end
    return copy
end

local function KeysOverlap(a, b)
    for key in pairs(a or {}) do
        if b and b[key] then return true end
    end
    return false
end

local function QuestKeys(questID)
    if ZC.QuestData and ZC.QuestData.GetQuestTargetKeys then
        return ZC.QuestData:GetQuestTargetKeys(questID)
    end
    return {}
end

local function PlayerLevel()
    if UnitLevel then
        local ok, level = pcall(UnitLevel)
        if ok and type(level) == "number" then return level end
    end
    return 60
end

-- A pickup can wait when its hand-in or objectives are in another zone or at a
-- distant hub, the upcoming loop does not go there, and this hub will be visited
-- again before that trip. Shared targets cancel the deferral.
function Router:PickupLeadsElsewhere(uiMapID, questID, hubX, hubY)
    local QD = ZC.QuestData
    if not QD or not questID then return false, nil, nil end
    local objs = QD.GetObjectiveStopsInMap and QD:GetObjectiveStopsInMap(questID, uiMapID, nil, hubX, hubY) or {}
    if #objs > 0 then
        local nearest = math.huge
        for i = 1, #objs do
            local d = self:DistanceYards(uiMapID, hubX, hubY, objs[i].x, objs[i].y)
            if d < nearest then nearest = d end
        end
        -- Local zone work stays in the hub sweep. Only a hand-in that is not
        -- part of this hub is eligible to wait.
        if nearest < ELSEWHERE_YARDS then
            local fx, fy = nil, nil
            if QD.GetFinisherInMap then
                fx, fy = QD:GetFinisherInMap(questID, uiMapID, hubX, hubY)
            end
            if fx and fy and self:DistanceYards(uiMapID, hubX, hubY, fx, fy) > ELSEWHERE_YARDS then
                return true, fx, fy
            end
            return false, nil, nil
        end
    end
    local fx, fy = nil, nil
    if QD.GetFinisherInMap then
        fx, fy = QD:GetFinisherInMap(questID, uiMapID, hubX, hubY)
    end
    if fx and fy then
        if self:DistanceYards(uiMapID, hubX, hubY, fx, fy) > ELSEWHERE_YARDS then
            return true, fx, fy
        end
        return false, nil, nil
    end
    -- No local finisher: the quest leaves this zone. Destination coordinates
    -- from another map must not be compared with stops on this map.
    if QD.GetDestinationZone then
        local destMap, destName = QD:GetDestinationZone(questID, uiMapID)
        if destMap and destMap ~= uiMapID then
            return true, nil, nil, destMap, destName
        end
    end
    if QD.GetObjectiveDestination then
        local destMap = QD:GetObjectiveDestination(questID, uiMapID)
        if destMap and destMap ~= uiMapID then
            return true, nil, nil, destMap
        end
    end
    return false, nil, nil
end

function Router:DetectQuestHub(uiMapID, stops, startX, startY)
    local near = {}
    for i = 1, #stops do
        local stop = stops[i]
        if stop.kind == "PICKUP" or stop.kind == "TURNIN" then
            local x, y = StopXY(stop)
            if self:DistanceYards(uiMapID, startX, startY, x, y) <= HUB_YARDS then
                near[#near + 1] = stop
            end
        end
    end
    if #near < HUB_CLUSTER_MIN then
        local townNear = false
        local towns = self.townHubs
        if type(towns) == "table" then
            for i = 1, #towns do
                if self:DistanceYards(uiMapID, startX, startY, towns[i].x or 50, towns[i].y or 50) <= HUB_YARDS then
                    townNear = true
                    break
                end
            end
        end
        if not (townNear and #near >= 1) then
            return nil
        end
    end
    local sx, sy = 0, 0
    for i = 1, #near do
        local x, y = StopXY(near[i])
        sx, sy = sx + x, sy + y
    end
    return { x = sx / #near, y = sy / #near, count = #near }
end

function Router:StopInHub(uiMapID, stop, hub, startX, startY)
    if not hub or not stop then return false end
    local x, y = StopXY(stop)
    if self:DistanceYards(uiMapID, startX, startY, x, y) <= HUB_YARDS then return true end
    return self:DistanceYards(uiMapID, hub.x, hub.y, x, y) <= HUB_YARDS
end

local function NearestNeighbor(router, uiMapID, stops, fromX, fromY)
    local remaining = {}
    for i = 1, #stops do remaining[i] = stops[i] end
    local ordered = {}
    local cx, cy = fromX, fromY
    while #remaining > 0 do
        local best, bestD = 1, math.huge
        for i = 1, #remaining do
            local x, y = StopXY(remaining[i])
            local d = router:DistanceYards(uiMapID, cx, cy, x, y)
            if d < bestD then best, bestD = i, d end
        end
        local chosen = table.remove(remaining, best)
        ordered[#ordered + 1] = chosen
        cx, cy = StopXY(chosen)
    end
    return ordered, cx, cy
end

local function ClusterObjectives(router, uiMapID, objectives)
    local clusters = {}
    local used = {}
    for i = 1, #objectives do
        if not used[i] then
            local cluster = { objectives[i] }
            used[i] = true
            local grew = true
            while grew do
                grew = false
                for j = 1, #objectives do
                    if not used[j] then
                        local jx, jy = StopXY(objectives[j])
                        for c = 1, #cluster do
                            local cx, cy = StopXY(cluster[c])
                            if router:DistanceYards(uiMapID, cx, cy, jx, jy) <= AREA_YARDS then
                                used[j] = true
                                cluster[#cluster + 1] = objectives[j]
                                grew = true
                                break
                            end
                        end
                    end
                end
            end
            clusters[#clusters + 1] = cluster
        end
    end
    return clusters
end

function Router:FollowUpPickupStops(uiMapID, turnedInQuestID, hub, startX, startY, present)
    local out = {}
    local QD = ZC.QuestData
    if not QD or not QD.GetFollowUpQuestIDs or not turnedInQuestID then return out end
    local follow = QD:GetFollowUpQuestIDs(turnedInQuestID)
    local level = PlayerLevel()
    for i = 1, #follow do
        local qid = follow[i]
        if not present[qid] then
            local req = 0
            if _G.QuestDB and _G.QuestDB.Get then
                req = tonumber(_G.QuestDB.Get(qid, "requiredLevel")) or 0
            end
            if req <= level and QD.GetStarterInMap then
                local sx, sy, sName = QD:GetStarterInMap(qid, uiMapID, hub.x, hub.y)
                if sx and sy and self:DistanceYards(uiMapID, hub.x, hub.y, sx, sy) <= HUB_YARDS + 40 then
                    local qName = (_G.QuestDB and _G.QuestDB.Get and _G.QuestDB.Get(qid, "name")) or ("Quest #" .. tostring(qid))
                    out[#out + 1] = {
                        id = "pickup_q" .. qid,
                        kind = "PICKUP",
                        questID = qid,
                        name = qName,
                        sublabel = "Pickup from " .. (sName or "Quest Giver"),
                        x = sx, y = sy,
                        mapID = uiMapID,
                        followUp = true,
                    }
                    present[qid] = true
                end
            end
        end
    end
    return out
end

function Router:DeliveryTurnInStop(uiMapID, questID, hub)
    local QD = ZC.QuestData
    if not QD or not questID or not QD.QuestHasWorldObjectives then return nil end
    if QD:QuestHasWorldObjectives(questID) then return nil end
    if not QD.GetFinisherInMap then return nil end
    local fx, fy, fName = QD:GetFinisherInMap(questID, uiMapID, hub.x, hub.y)
    if not fx or not fy then return nil end
    if self:DistanceYards(uiMapID, hub.x, hub.y, fx, fy) > HUB_YARDS + 40 then return nil end
    local qName = (_G.QuestDB and _G.QuestDB.Get and _G.QuestDB.Get(questID, "name")) or ("Quest #" .. tostring(questID))
    return {
        id = "turnin_q" .. questID,
        kind = "TURNIN",
        questID = questID,
        name = qName,
        sublabel = "Deliver to " .. (fName or "Quest Giver"),
        x = fx, y = fy,
        mapID = uiMapID,
        followUp = true,
    }
end

-- A distant shared-target pickup is worth the trip only when the extra travel
-- costs less than redoing the kills. Same-hub pickups are always taken first.
function Router:OverlapDetourWorthIt(uiMapID, fromX, fromY, pickup, objective)
    if not pickup or not objective then return false end
    local px, py = StopXY(pickup)
    local ox, oy = StopXY(objective)
    local direct = self:DistanceYards(uiMapID, fromX, fromY, ox, oy)
    local via = self:DistanceYards(uiMapID, fromX, fromY, px, py) + self:DistanceYards(uiMapID, px, py, ox, oy)
    local extraSeconds = math.max(0, via - direct) / RUN_YARDS_PER_SEC
    return extraSeconds <= KILL_SAVE_SECONDS
end

function Router:HearthReady()
    if type(GetItemCooldown) ~= "function" then return false end
    local ok, start, duration = pcall(GetItemCooldown, HEARTH_ITEM)
    if not ok then return false end
    start, duration = tonumber(start) or 0, tonumber(duration) or 0
    if start <= 0 or duration <= 0 then return true end
    local now = (GetTime and GetTime()) or 0
    return (now - start) >= duration
end

function Router:BindLocationName()
    if type(GetBindLocation) ~= "function" then return nil end
    local ok, name = pcall(GetBindLocation)
    if ok and type(name) == "string" and name ~= "" then return name end
    return nil
end

function Router:BindMatchesHub(hubName, bindName)
    if not hubName or not bindName then return false end
    local a = string.lower(hubName)
    local b = string.lower(bindName)
    return a == b or string.find(a, b, 1, true) or string.find(b, a, 1, true)
end

-- Suggest a hearth return. Never cast the hearthstone.
function Router:MaybeHearthReturn(uiMapID, route, startX, startY)
    if type(route) ~= "table" or #route == 0 then return route end
    local hub = self.townHubs and self.townHubs[1]
    local bindName = self:BindLocationName()
    local bindHub = nil
    if bindName and type(self.townHubs) == "table" then
        for i = 1, #self.townHubs do
            local town = self.townHubs[i]
            if self:BindMatchesHub(town.name, bindName) then
                bindHub = town
                break
            end
        end
    end
    bindHub = bindHub or hub
    if not bindHub then return route end
    local last = route[#route]
    local lx, ly = StopXY(last)
    local walk = self:DistanceYards(uiMapID, lx, ly, bindHub.x or 50, bindHub.y or 50)
    if walk <= HEARTH_WALK_YARDS then return route end
    if not self:HearthReady() then return route end
    route[#route + 1] = {
        id = "hearth_return",
        kind = "HEARTH",
        name = "Hearth to " .. (bindName or bindHub.name or "inn"),
        sublabel = "Use the hearthstone. ZoneClearer does not cast it.",
        x = bindHub.x or 50,
        y = bindHub.y or 50,
        mapID = uiMapID,
    }
    return route
end

-- Rebuild the solved order around the hub-first, overlap, defer, and area-loop rules.
function Router:ApplyPathingRules(uiMapID, route, startX, startY, lockedStopID, startSlots, maxSlots)
    if type(route) ~= "table" or #route == 0 then return route end
    local hub = self:DetectQuestHub(uiMapID, route, startX or 50, startY or 50)
    local present = {}
    for i = 1, #route do
        if route[i].questID and route[i].kind == "PICKUP" then present[route[i].questID] = true end
        if route[i].questID and (route[i].kind == "OBJECTIVE" or route[i].kind == "TURNIN") then
            present[route[i].questID] = true
        end
    end

    local locked = nil
    local body = {}
    for i = 1, #route do
        if lockedStopID and route[i].id == lockedStopID and not locked then
            locked = route[i]
        else
            body[#body + 1] = route[i]
        end
    end

    local hubMust, deferred, outbound = {}, {}, {}
    local loopKeys = {}
    local function noteLoopQuest(qid)
        if not qid then return end
        local keys = QuestKeys(qid)
        for key in pairs(keys) do loopKeys[key] = true end
    end

    for i = 1, #body do
        local stop = body[i]
        if stop.kind == "OBJECTIVE" and stop.questID then noteLoopQuest(stop.questID) end
    end

    local hubX = hub and hub.x or (startX or 50)
    local hubY = hub and hub.y or (startY or 50)

    for i = 1, #body do
        local stop = body[i]
        local inHub = hub and self:StopInHub(uiMapID, stop, hub, startX or 50, startY or 50)
        if hub and inHub and (stop.kind == "TURNIN" or stop.kind == "PICKUP" or stop.kind == "RECIPE" or stop.kind == "FLIGHT") then
            if stop.kind == "PICKUP" and stop.questID and not stop.isOutboundBreadcrumb then
                local elsewhere = self:PickupLeadsElsewhere(uiMapID, stop.questID, hubX, hubY)
                local overlaps = KeysOverlap(QuestKeys(stop.questID), loopKeys)
                if elsewhere and not overlaps then
                    local copy = CopyStop(stop)
                    copy.deferredFromHub = true
                    deferred[#deferred + 1] = copy
                else
                    hubMust[#hubMust + 1] = stop
                    noteLoopQuest(stop.questID)
                end
            else
                hubMust[#hubMust + 1] = stop
            end
        else
            outbound[#outbound + 1] = stop
        end
    end

    -- A deferred pickup whose targets appear on the upcoming loop must be taken now.
    local stillDeferred = {}
    for i = 1, #deferred do
        local stop = deferred[i]
        if KeysOverlap(QuestKeys(stop.questID), loopKeys) then
            stop.deferredFromHub = nil
            hubMust[#hubMust + 1] = stop
            noteLoopQuest(stop.questID)
        else
            stillDeferred[#stillDeferred + 1] = stop
        end
    end
    deferred = stillDeferred

    -- Overlap: an outbound pickup that shares targets with an outbound objective
    -- has to happen before that area, even when the giver is not in this hub.
    local keptOutbound = {}
    for i = 1, #outbound do
        local stop = outbound[i]
        if stop.kind == "PICKUP" and stop.questID then
            local keys = QuestKeys(stop.questID)
            local needed = KeysOverlap(keys, loopKeys)
            local pickupInHub = hub and self:StopInHub(uiMapID, stop, hub, startX or 50, startY or 50)
            -- Only pull the pickup into the opening sweep when its giver is in this hub.
            -- A giver somewhere else is visited just before the shared area.
            if needed and pickupInHub then
                hubMust[#hubMust + 1] = stop
                noteLoopQuest(stop.questID)
            else
                keptOutbound[#keptOutbound + 1] = stop
            end
        else
            keptOutbound[#keptOutbound + 1] = stop
        end
    end
    outbound = keptOutbound

    self.laterLoopStops = {}
    if not hub then
        -- Away from a hub, keep the solved order unless a pickup that shares
        -- targets with an objective is currently scheduled after that objective.
        local repaired = {}
        for i = 1, #route do repaired[i] = route[i] end
        local changed = false
        for i = 1, #repaired do
            local objective = repaired[i]
            if objective.kind == "OBJECTIVE" and objective.questID then
                local objKeys = QuestKeys(objective.questID)
                for j = i + 1, #repaired do
                    local pickup = repaired[j]
                    if pickup.kind == "PICKUP" and pickup.questID and KeysOverlap(QuestKeys(pickup.questID), objKeys) then
                        if not (lockedStopID and repaired[1] and repaired[1].id == lockedStopID and i == 1) then
                            table.remove(repaired, j)
                            table.insert(repaired, i, pickup)
                            changed = true
                        end
                        break
                    end
                end
            end
        end
        if changed then return repaired end
        return route
    end

    local ordered = {}
    if locked then ordered[1] = locked end
    local cx, cy = startX or 50, startY or 50
    if locked then cx, cy = StopXY(locked) end

    -- Slot-safe hub sweep: ready turn-ins first when the log is tight, otherwise nearest.
    local freeSlots = (maxSlots or 40) - (startSlots or 0)
    if freeSlots <= 1 then
        table.sort(hubMust, function(a, b)
            local ar = (a.kind == "TURNIN") and 0 or 1
            local br = (b.kind == "TURNIN") and 0 or 1
            if ar ~= br then return ar < br end
            return self:DistanceYards(uiMapID, startX or 50, startY or 50, StopXY(a)) < self:DistanceYards(uiMapID, startX or 50, startY or 50, StopXY(b))
        end)
    end
    local sweep
    sweep, cx, cy = NearestNeighbor(self, uiMapID, hubMust, cx, cy)
    local slots = startSlots or 0
    for i = 1, #sweep do
        local stop = sweep[i]
        if stop.kind == "PICKUP" and slots >= (maxSlots or 40) then
            stop.deferredForSlots = true
        else
            ordered[#ordered + 1] = stop
            if stop.kind == "PICKUP" then
                slots = slots + 1
                if hub then
                    local delivery = self:DeliveryTurnInStop(uiMapID, stop.questID, hub)
                    if delivery then
                        local already = false
                        for r = 1, #ordered do
                            if ordered[r].id == delivery.id then already = true break end
                        end
                        if not already then
                            ordered[#ordered + 1] = delivery
                            slots = math.max(0, slots - 1)
                            cx, cy = delivery.x, delivery.y
                            local follows = self:FollowUpPickupStops(uiMapID, stop.questID, hub, startX, startY, present)
                            for f = 1, #follows do
                                if slots < (maxSlots or 40) then
                                    local lead = follows[f]
                                    local elsewhere = self:PickupLeadsElsewhere(uiMapID, lead.questID, hub.x, hub.y)
                                    if elsewhere and not KeysOverlap(QuestKeys(lead.questID), loopKeys) then
                                        lead.deferredFromHub = true
                                        deferred[#deferred + 1] = lead
                                    else
                                        ordered[#ordered + 1] = lead
                                        slots = slots + 1
                                    end
                                end
                            end
                        end
                    end
                end
            elseif stop.kind == "TURNIN" then
                slots = math.max(0, slots - 1)
                if hub then
                    local follows = self:FollowUpPickupStops(uiMapID, stop.questID, hub, startX, startY, present)
                    for f = 1, #follows do
                        if slots < (maxSlots or 40) then
                            local lead = follows[f]
                            local elsewhere = self:PickupLeadsElsewhere(uiMapID, lead.questID, hub.x, hub.y)
                            if elsewhere and not KeysOverlap(QuestKeys(lead.questID), loopKeys) then
                                lead.deferredFromHub = true
                                deferred[#deferred + 1] = lead
                            else
                                ordered[#ordered + 1] = lead
                                slots = slots + 1
                                cx, cy = lead.x, lead.y
                            end
                        end
                    end
                end
            end
            cx, cy = StopXY(ordered[#ordered])
        end
    end

    -- Area loop: finish every objective in one area before moving on.
    local objectives, others = {}, {}
    for i = 1, #outbound do
        if outbound[i].kind == "OBJECTIVE" then
            objectives[#objectives + 1] = outbound[i]
        else
            others[#others + 1] = outbound[i]
        end
    end
    local clusters = ClusterObjectives(self, uiMapID, objectives)
    local unused = {}
    local farObjectives = {}
    for i = 1, #clusters do
        local x, y = StopXY(clusters[i][1])
        local anchorX = hub and hub.x or (startX or 50)
        local anchorY = hub and hub.y or (startY or 50)
        if hub and self:DistanceYards(uiMapID, anchorX, anchorY, x, y) > LOCAL_LOOP_YARDS then
            unused[i] = false
            for s = 1, #clusters[i] do farObjectives[#farObjectives + 1] = clusters[i][s] end
        else
            unused[i] = true
        end
    end
    local placedCount = 0
    local localClusterCount = 0
    for i = 1, #clusters do if unused[i] then localClusterCount = localClusterCount + 1 end end
    while placedCount < localClusterCount do
        local best, bestD = nil, math.huge
        for i = 1, #clusters do
            if unused[i] then
                local x, y = StopXY(clusters[i][1])
                local d = self:DistanceYards(uiMapID, cx, cy, x, y)
                if d < bestD then best, bestD = i, d end
            end
        end
        if not best then break end
        unused[best] = nil
        placedCount = placedCount + 1
        local clusterOrdered
        clusterOrdered, cx, cy = NearestNeighbor(self, uiMapID, clusters[best], cx, cy)
        for s = 1, #clusterOrdered do
            local objective = clusterOrdered[s]
            local objKeys = QuestKeys(objective.questID)
            local before, remain = {}, {}
            for o = 1, #others do
                local stop = others[o]
                if stop.kind == "PICKUP" and stop.questID and KeysOverlap(QuestKeys(stop.questID), objKeys) then
                    local pickupInHub = hub and self:StopInHub(uiMapID, stop, hub, hub.x, hub.y)
                    local worth = pickupInHub or self:OverlapDetourWorthIt(uiMapID, cx, cy, stop, objective)
                    if worth then
                        before[#before + 1] = stop
                    else
                        remain[#remain + 1] = stop
                    end
                else
                    remain[#remain + 1] = stop
                end
            end
            others = remain
            local placed
            placed, cx, cy = NearestNeighbor(self, uiMapID, before, cx, cy)
            for i = 1, #placed do ordered[#ordered + 1] = placed[i] end
            ordered[#ordered + 1] = objective
            cx, cy = StopXY(objective)
        end
    end

    -- The current route ends with this local loop. Remaining zone work waits
    -- for the next hub sweep instead of becoming one long tour.
    local later = {}
    local function noteLater(stop)
        if stop then
            stop.laterLoop = true
            later[#later + 1] = stop
        end
    end
    if hub then
        local localOthers, farOthers = {}, {}
        for i = 1, #others do
            local stop = others[i]
            local sx, sy = StopXY(stop)
            if self:DistanceYards(uiMapID, hub.x, hub.y, sx, sy) <= LOCAL_LOOP_YARDS then
                localOthers[#localOthers + 1] = stop
            else
                farOthers[#farOthers + 1] = stop
            end
        end
        local placed
        placed, cx, cy = NearestNeighbor(self, uiMapID, localOthers, cx, cy)
        for i = 1, #placed do ordered[#ordered + 1] = placed[i] end
        for i = 1, #deferred do noteLater(deferred[i]) end
        for i = 1, #farOthers do noteLater(farOthers[i]) end
        for i = 1, #farObjectives do noteLater(farObjectives[i]) end
    else
        local placed
        placed, cx, cy = NearestNeighbor(self, uiMapID, others, cx, cy)
        for i = 1, #placed do ordered[#ordered + 1] = placed[i] end
        for i = 1, #deferred do
            deferred[i].deferredFromHub = nil
            ordered[#ordered + 1] = deferred[i]
        end
    end

    -- Keep follow-up and delivery stops that this loop created. Do not pull
    -- later-loop stops back onto the current route.
    local seen = {}
    for i = 1, #ordered do seen[ordered[i].id] = true end
    for i = 1, #later do seen[later[i].id] = true end
    for i = 1, #route do
        if route[i].id and not seen[route[i].id] then
            if hub and route[i].x and self:DistanceYards(uiMapID, hub.x, hub.y, route[i].x, route[i].y) > LOCAL_LOOP_YARDS then
                noteLater(route[i])
            else
                ordered[#ordered + 1] = route[i]
            end
            seen[route[i].id] = true
        end
    end
    -- If this hub has no local work left, start the next loop instead of
    -- leaving the route empty while later stops remain.
    if hub and #ordered == 0 and #later > 0 then
        local nearest, nearestD = nil, math.huge
        for i = 1, #later do
            local sx, sy = StopXY(later[i])
            local d = self:DistanceYards(uiMapID, startX or hub.x, startY or hub.y, sx, sy)
            if d < nearestD then nearest, nearestD = later[i], d end
        end
        local nextLoop, kept = {}, {}
        local nx, ny = StopXY(nearest)
        for i = 1, #later do
            local sx, sy = StopXY(later[i])
            if self:DistanceYards(uiMapID, nx, ny, sx, sy) <= LOCAL_LOOP_YARDS then
                later[i].laterLoop = nil
                nextLoop[#nextLoop + 1] = later[i]
            else
                kept[#kept + 1] = later[i]
            end
        end
        local placed
        placed, cx, cy = NearestNeighbor(self, uiMapID, nextLoop, startX or hub.x, startY or hub.y)
        for i = 1, #placed do ordered[#ordered + 1] = placed[i] end
        later = kept
    end
    self.laterLoopStops = later
    if hub and #ordered > 0 then
        local last = ordered[#ordered]
        local lx, ly = StopXY(last)
        if self:DistanceYards(uiMapID, hub.x, hub.y, lx, ly) > HUB_YARDS then
            ordered[#ordered + 1] = {
                id = "return_hub",
                kind = "RETURN",
                name = "Return to hub",
                sublabel = "Hand in finished quests, then start the next loop.",
                x = hub.x,
                y = hub.y,
                mapID = uiMapID,
            }
        end
    end

    -- A hand-in never comes before its own pickup.
    local pickupAt = {}
    for i = 1, #ordered do
        if ordered[i].kind == "PICKUP" and ordered[i].questID then
            pickupAt[ordered[i].questID] = i
        end
    end
    local i = 1
    while i <= #ordered do
        local stop = ordered[i]
        local pickupIndex = stop.questID and pickupAt[stop.questID]
        if stop.kind == "TURNIN" and pickupIndex and pickupIndex > i then
            local pickup = table.remove(ordered, pickupIndex)
            table.insert(ordered, i, pickup)
            pickupAt = {}
            for p = 1, #ordered do
                if ordered[p].kind == "PICKUP" and ordered[p].questID then
                    pickupAt[ordered[p].questID] = p
                end
            end
        else
            i = i + 1
        end
    end
    return ordered
end

-- Shortest-path solver with quest-log slot simulation + 2-opt optimization
function Router:Solve(uiMapID, rawStops, startX, startY, ignoredMap, lockedStopID, slotInfo)
    local active = {}
    ignoredMap = ignoredMap or {}
    slotInfo = slotInfo or { current = 0, max = 40 }

    local startSlots = slotInfo.current or 0
    local maxSlots = slotInfo.max or 40

    for i = 1, #rawStops do
        local s = rawStops[i]
        if not ignoredMap[s.id] and not s.worldDrop and type(s.x) == "number" and type(s.y) == "number" then
            active[#active + 1] = s
        end
    end

    local n = #active
    if n == 0 then return {} end

    if ZC.Pathfinder and ZC.Pathfinder.ResetBudget then
        ZC.Pathfinder:ResetBudget()
    end

    for i = 1, n do
        local s = active[i]
        if s.kind == "OBJECTIVE" and ZC.Pathfinder and ZC.Pathfinder.PickObjectiveEntry then
            if not s.areaPoints and ZC.QuestData and ZC.QuestData.ObjectiveAreaPoints then
                local okA, pts = pcall(ZC.QuestData.ObjectiveAreaPoints, ZC.QuestData, s)
                if okA and pts then s.areaPoints = pts end
            end
            local ex, ey = ZC.Pathfinder:PickObjectiveEntry(uiMapID, startX or 50, startY or 50, s)
            if ex and ey then s.routeX, s.routeY = ex, ey end
        else
            s.routeX, s.routeY = s.x, s.y
        end
    end

    -- Memoize pairwise yards for this solve. 2-opt and relocation query the
    -- same edges thousands of times; without this a 24-stop refresh costs tens of ms.
    local distMemo = {}
    local function dist(ax, ay, bx, by)
        local a = distMemo[ax]
        if not a then a = {}; distMemo[ax] = a end
        local b = a[ay]
        if not b then b = {}; a[ay] = b end
        local c = b[bx]
        if not c then c = {}; b[bx] = c end
        local cached = c[by]
        if cached then return cached end
        local yards = self:TravelYards(uiMapID, ax, ay, bx, by, true)
        c[by] = yards
        return yards
    end
    local function stopXY(stop)
        return stop.routeX or stop.x, stop.routeY or stop.y
    end

    local flightPoints = self.flightPoints
    local unlockedFlights = {}
    if type(flightPoints) == "table" then
        for i = 1, #flightPoints do
            if flightPoints[i].known then unlockedFlights[#unlockedFlights + 1] = flightPoints[i] end
        end
    end
    local function flightWalk(ax, ay, bx, by)
        local direct = dist(ax, ay, bx, by)
        local unlocked = unlockedFlights
        if #unlocked < 2 then return direct end
        local best = direct
        for i = 1, #unlocked do
            local a = unlocked[i]
            local toA = dist(ax, ay, a.x, a.y)
            if toA < best then
                for j = 1, #unlocked do
                    if i ~= j then
                        local b = unlocked[j]
                        local via = toA + dist(b.x, b.y, bx, by)
                        if via < best then best = via end
                    end
                end
            end
        end
        return best
    end

    local hubRouting = self.hubRouting ~= false and ZoneClearerDB and ZoneClearerDB.hubRouting ~= false
    local hubs = {}
    if hubRouting then
        local townHubs = self.townHubs
        if type(townHubs) == "table" and #townHubs > 0 then
            for i = 1, #townHubs do
                hubs[#hubs + 1] = townHubs[i]
            end
        elseif type(flightPoints) == "table" then
            for i = 1, #flightPoints do
                hubs[#hubs + 1] = flightPoints[i]
            end
        end
        if #hubs == 0 then
            hubs[1] = { x = 50, y = 50 }
        end
    end
    local function nearestHub(x, y)
        local best, bestD = 1, math.huge
        for i = 1, #hubs do
            local hx, hy = hubs[i].x or 50, hubs[i].y or 50
            local dx, dy = (x or 50) - hx, (y or 50) - hy
            local d = dx * dx + dy * dy
            if d < bestD then best, bestD = i, d end
        end
        return best
    end
    local stopHub = {}
    if hubRouting then
        for i = 1, n do
            local x, y = stopXY(active[i])
            stopHub[i] = nearestHub(x, y)
        end
    end

    -- A flight only saves walking when nothing worthwhile is already near.
    -- Otherwise a Ratchet pickup can look closer than the objective beside you.
    local LOCAL_WORK_YARDS = 1000
    local function localWorkNear(fromX, fromY, used)
        for i = 1, n do
            if not used or not used[i] then
                local s = active[i]
                if s.kind == "OBJECTIVE" or s.kind == "TURNIN" or s.kind == "PICKUP" then
                    local x, y = stopXY(s)
                    if dist(fromX, fromY, x, y) <= LOCAL_WORK_YARDS then
                        return true
                    end
                end
            end
        end
        return false
    end

    local function stepCost(fromX, fromY, stop, simSlots, used)
        local tx, ty = stopXY(stop)
        local d = dist(fromX, fromY, tx, ty)
        if not localWorkNear(fromX, fromY, used) then
            d = flightWalk(fromX, fromY, tx, ty)
        end
        if hubRouting and #hubs > 0 then
            local fromHub = nearestHub(fromX, fromY)
            local toHub = nearestHub(tx, ty)
            if fromHub ~= toHub then
                -- Prefer finishing the current town or flight hub before leaving it.
                d = d + 180
            end
        end
        local freeSlots = maxSlots - simSlots
        -- When log is nearly full, strongly prioritize TURNINs and OBJECTIVEs to free slots
        if freeSlots <= 1 then
            if stop.kind == "TURNIN" then return d * 0.45 end
            if stop.kind == "OBJECTIVE" then return d * 0.70 end
        end
        if stop.kind == "TURNIN" and d < 150 then
            return d * 0.72
        elseif stop.kind == "PICKUP" and d < 150 and not stop.isOutboundBreadcrumb then
            return d * 0.80
        elseif stop.kind == "BOOK" and d < 120 then
            return d * 0.85
        elseif stop.kind == "RECIPE" and d < 120 then
            return d * 0.88
        elseif stop.kind == "PET" and d < 120 then
            return d * 0.90
        elseif stop.kind == "TRAINER" and d < 120 then
            return d * 0.92
        elseif stop.isOutboundBreadcrumb then
            return d * 1.40
        end
        return d
    end

    -- 1) Slot-aware Greedy Nearest-Neighbor
    local route = {}
    local used = {}
    local deferredPickups = {}
    local curX, curY = startX or 50, startY or 50
    local simSlots = startSlots

    if lockedStopID then
        for i = 1, n do
            if active[i].id == lockedStopID then
                local s = active[i]
                route[1] = s
                used[i] = true
                curX, curY = s.routeX or s.x, s.routeY or s.y
                if s.kind == "PICKUP" then simSlots = simSlots + 1
                elseif s.kind == "TURNIN" then simSlots = math.max(0, simSlots - 1) end
                break
            end
        end
    end

    for _ = 1, n do
        local bestIdx, bestScore = nil, math.huge
        for i = 1, n do
            if not used[i] then
                local s = active[i]
                local allowed = true
                if s.kind == "PICKUP" then
                    if simSlots >= maxSlots then
                        allowed = false
                    elseif s.isOutboundBreadcrumb and (maxSlots - simSlots) <= 2 then
                        allowed = false
                    end
                end
                if allowed and PendingEarlierStop(s, active, used) then
                    allowed = false
                end
                if allowed then
                    local sc = stepCost(curX, curY, s, simSlots, used)
                    if sc < bestScore then
                        bestScore = sc
                        bestIdx = i
                    end
                end
            end
        end

        if not bestIdx then break end
        if ZC and ZC.BudgetYield then ZC:BudgetYield() end
        used[bestIdx] = true
        local chosen = active[bestIdx]
        route[#route + 1] = chosen
        curX, curY = stopXY(chosen)
        if chosen.kind == "PICKUP" then
            simSlots = simSlots + 1
        elseif chosen.kind == "TURNIN" then
            simSlots = math.max(0, simSlots - 1)
        end
    end

    -- Collect any pickups deferred because quest log would be full (mark them so UI can show [Log Full])
    for i = 1, n do
        if not used[i] then
            local s = active[i]
            s.deferredForSlots = true
            deferredPickups[#deferredPickups + 1] = s
        else
            active[i].deferredForSlots = nil
        end
    end

    -- 2) Slot-safe 2-opt local optimization
    local startIdx = lockedStopID and 2 or 1
    local maxIter = 35
    local iter = 0
    local improved = true

    while improved and iter < maxIter and #route >= startIdx + 1 do
        improved = false
        iter = iter + 1
        if ZC and ZC.BudgetYield then ZC:BudgetYield() end
        for i = startIdx, #route - 1 do
            local prevX, prevY
            if i == 1 then
                prevX, prevY = startX or 50, startY or 50
            else
                prevX, prevY = stopXY(route[i - 1])
            end
            for j = i + 1, #route do
                local a, b = route[i], route[j]
                local c = route[j + 1]
                local ax, ay = stopXY(a)
                local bx, by = stopXY(b)
                local before = dist(prevX, prevY, ax, ay) + (c and dist(bx, by, stopXY(c)) or 0)
                local after  = dist(prevX, prevY, bx, by) + (c and dist(ax, ay, stopXY(c)) or 0)
                if after + 5.0 < before then
                    local l, r = i, j
                    while l < r do
                        route[l], route[r] = route[r], route[l]
                        l = l + 1
                        r = r - 1
                    end
                    if IsSlotSafe(route, startSlots, maxSlots) and PrecedenceOK(route) then
                        improved = true
                    else
                        l, r = i, j
                        while l < r do
                            route[l], route[r] = route[r], route[l]
                            l = l + 1
                            r = r - 1
                        end
                    end
                end
            end
        end
    end

    -- Or-opt / single-stop relocation using the same walking-cost matrix.
    local function nodeXY(idx)
        if idx < 1 then return startX or 50, startY or 50 end
        if idx > #route then return nil end
        return stopXY(route[idx])
    end
    local relocIter, relocImproved = 0, true
    while relocImproved and relocIter < 8 and #route >= 2 do
        relocImproved = false
        relocIter = relocIter + 1
        for i = startIdx, #route do
            local bestPos, bestGain = i, 0
            local px, py = nodeXY(i - 1)
            local mx, my = stopXY(route[i])
            local nx, ny = nodeXY(i + 1)
            local removeSave = dist(px, py, mx, my) + (nx and dist(mx, my, nx, ny) or 0) - (nx and dist(px, py, nx, ny) or 0)
            local trial = {}
            for pos = startIdx, #route + 1 do
                if pos ~= i and pos ~= i + 1 then
                    for k = 1, #route do trial[k] = route[k] end
                    for k = #route + 1, #trial do trial[k] = nil end
                    table.remove(trial, i)
                    local insertAt = pos
                    if pos > i then insertAt = pos - 1 end
                    if insertAt < startIdx then insertAt = startIdx end
                    if insertAt > #trial + 1 then insertAt = #trial + 1 end
                    table.insert(trial, insertAt, route[i])
                    if IsSlotSafe(trial, startSlots, maxSlots) and PrecedenceOK(trial) then
                        local ax, ay
                        if insertAt == 1 then ax, ay = startX or 50, startY or 50
                        else ax, ay = stopXY(trial[insertAt - 1]) end
                        local bx, by = stopXY(trial[insertAt])
                        local cx, cy = nil, nil
                        if trial[insertAt + 1] then cx, cy = stopXY(trial[insertAt + 1]) end
                        local insertCost = dist(ax, ay, bx, by) + (cx and dist(bx, by, cx, cy) or 0) - (cx and dist(ax, ay, cx, cy) or 0)
                        local gain = removeSave - insertCost
                        if gain > bestGain + 5.0 then
                            bestGain, bestPos = gain, insertAt
                        end
                    end
                end
            end
            if bestPos ~= i and bestGain > 5.0 then
                local moving = route[i]
                table.remove(route, i)
                table.insert(route, bestPos, moving)
                relocImproved = true
                break
            end
        end
    end

    -- If the cheap route starts at a pickup while an unfinished objective is
    -- within 45 yards and closer than that pickup, start at the objective unless
    -- the pickup-first route is shorter by at least 80 yards. A few yards of
    -- savings must not send the player away from the objective they are standing at.
    -- Standing in a quest hub is different: pickups and turn-ins there come first.
    local hubHere = self:DetectQuestHub(uiMapID, active, startX or 50, startY or 50)
    if not lockedStopID and not hubHere and route[1] and route[1].kind == "PICKUP" then
        local nearObj, nearDist = nil, 45
        local px, py = startX or 50, startY or 50
        local pickupDist = dist(px, py, stopXY(route[1]))
        for i = 1, n do
            local s = active[i]
            if s.kind == "OBJECTIVE" and not PendingEarlierStop(s, active, {}) then
                local d = dist(px, py, stopXY(s))
                if d <= nearDist and d < pickupDist then
                    nearDist = d
                    nearObj = s
                end
            end
        end
        if nearObj then
            local function yardsOf(r)
                local total, cx, cy = 0, px, py
                for i = 1, #r do
                    local x, y = stopXY(r[i])
                    total = total + dist(cx, cy, x, y)
                    cx, cy = x, y
                end
                return total
            end
            local alt, altDeferred = self:Solve(uiMapID, rawStops, startX, startY, ignoredMap, nearObj.id, slotInfo)
            if alt and alt[1] and alt[1].id == nearObj.id and yardsOf(route) + 80 > yardsOf(alt) then
                return alt, altDeferred
            end
        end
    end

    route = self:ApplyPathingRules(uiMapID, route, startX or 50, startY or 50, lockedStopID, startSlots, maxSlots)
    route = self:MaybeHearthReturn(uiMapID, route, startX or 50, startY or 50)
    route = self:BatchTurnIns(uiMapID, route, lockedStopID)

    -- 2-opt shortens the whole loop and can put a far stop first while nearby
    -- work is still waiting. If the first stop is over 400 yards away, start
    -- with the nearest legal stop within 400 yards instead.
    if not lockedStopID and route[1] then
        local px, py = startX or 50, startY or 50
        local firstD = dist(px, py, stopXY(route[1]))
        if firstD > 400 then
            local bestIdx, bestD = nil, 400
            for i = 2, #route do
                local d = dist(px, py, stopXY(route[i]))
                if d <= bestD then
                    local trial = {}
                    for k = 1, #route do trial[k] = route[k] end
                    local moving = table.remove(trial, i)
                    table.insert(trial, 1, moving)
                    if IsSlotSafe(trial, startSlots, maxSlots) and PrecedenceOK(trial) then
                        bestIdx, bestD = i, d
                    end
                end
            end
            if bestIdx then
                local moving = table.remove(route, bestIdx)
                table.insert(route, 1, moving)
            end
        end
    end

    -- A far-stop repair must not start the route outside the hub while hub work remains.
    if hubHere and not lockedStopID and route[1] then
        local firstX, firstY = stopXY(route[1])
        if self:DistanceYards(uiMapID, startX or 50, startY or 50, firstX, firstY) > HUB_YARDS then
            for i = 2, #route do
                local stop = route[i]
                if (stop.kind == "PICKUP" or stop.kind == "TURNIN") and not stop.deferredFromHub then
                    local sx, sy = stopXY(stop)
                    if self:DistanceYards(uiMapID, startX or 50, startY or 50, sx, sy) <= HUB_YARDS then
                        local moving = table.remove(route, i)
                        table.insert(route, 1, moving)
                        break
                    end
                end
            end
        end
    end

    -- Attach live walking distance from player (Euclidean when nav data is absent).
    for i = 1, #route do
        local x, y = stopXY(route[i])
        route[i].distYards = self:WalkYards(uiMapID, startX or 50, startY or 50, x, y)
    end
    for i = 1, #deferredPickups do
        deferredPickups[i].distYards = self:WalkYards(uiMapID, startX or 50, startY or 50, deferredPickups[i].x, deferredPickups[i].y)
    end

    return route, deferredPickups
end

-- Keep ready turn-ins that share an NPC, or sit within about 60 yards, together
-- so the player finishes the hub before heading back out.
function Router:BatchTurnIns(uiMapID, route, lockedStopID)
    if type(route) ~= "table" or #route < 2 then return route end
    local startAt = 1
    if lockedStopID and route[1] and route[1].id == lockedStopID then
        startAt = 2
    end
    local i = startAt
    while i <= #route do
        local stop = route[i]
        if stop and stop.kind == "TURNIN" then
            local cluster = { i }
            for j = i + 1, #route do
                local other = route[j]
                if other and other.kind == "TURNIN" then
                    local sameNpc = stop.npcID and other.npcID and stop.npcID == other.npcID
                    local yards = self:DistanceYards(uiMapID, stop.x or 50, stop.y or 50, other.x or 50, other.y or 50)
                    if sameNpc or yards <= 60 then
                        cluster[#cluster + 1] = j
                    end
                end
            end
            if #cluster > 1 then
                local picked = {}
                for c = 1, #cluster do picked[cluster[c]] = route[cluster[c]] end
                local rebuilt = {}
                for r = 1, #route do
                    if r == i then
                        for c = 1, #cluster do
                            local item = picked[cluster[c]]
                            item.batchCount = #cluster
                            rebuilt[#rebuilt + 1] = item
                        end
                    end
                    if not picked[r] then rebuilt[#rebuilt + 1] = route[r] end
                end
                route = rebuilt
                i = i + #cluster
            else
                i = i + 1
            end
        else
            i = i + 1
        end
    end
    return route
end

---------------------------------------------------------------------------
-- v1.5.0: recommend next zones after the current zone is cleared.
-- 1) zones named by Outbound / Leaving Zone quests, then
-- 2) zones whose eligible quest levels overlap [level-2, level+4], by closest
--    match and most remaining eligible quests.
---------------------------------------------------------------------------
local function QuestLevel(qid)
    if _G.QuestDB and _G.QuestDB.Get then
        local ok, l = pcall(_G.QuestDB.Get, qid, "questLevel")
        if ok then return tonumber(l) or 0 end
    end
    return 0
end

local function QuestDone(QD, qid)
    if QD and type(QD.IsQuestCompleted) == "function" then
        local ok, d = pcall(QD.IsQuestCompleted, QD, qid)
        if ok and d then return true end
    end
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        local ok, d = pcall(C_QuestLog.IsQuestFlaggedCompleted, qid)
        if ok and d then return true end
    end
    return false
end

function Router:SuggestNextZones(scan, playerLevel, maxN)
    local out, seen = {}, {}
    maxN = maxN or 4
    playerLevel = tonumber(playerLevel) or 1
    local cur = scan and scan.mapID
    if cur then seen[cur] = true end
    local QD = ZC.QuestData
    for _, ob in ipairs((scan and scan.outboundStops) or {}) do
        local m = ob.destMapID
        if m and not seen[m] and QD and QD.GetZoneName then
            seen[m] = true
            out[#out + 1] = { mapID = m, name = ob.destZoneName or QD:GetZoneName(m), outbound = true,
                label = (ob.destZoneName or QD:GetZoneName(m)) .. "  |cFFFFAA33(outbound quest)|r" }
            if #out >= maxN then return out end
        end
    end
    if not QD or not QD.FOREVER_ZONES then return out end
    local lo, hi = playerLevel - 2, playerLevel + 4
    local suggestCtx = nil
    if QD.GetPlayerContext then
        local okC, ctx = pcall(QD.GetPlayerContext, QD)
        if okC and type(ctx) == "table" then
            suggestCtx = {}
            for k, v in pairs(ctx) do suggestCtx[k] = v end
            -- Allow quests whose requiredLevel unlocks within the [level-2, level+4] window.
            suggestCtx.level = math.max(tonumber(ctx.level) or playerLevel, hi)
        end
    end
    local activeLog = (scan and type(scan.activeLog) == "table" and scan.activeLog)
        or (QD.GetActiveQuestLog and QD:GetActiveQuestLog())
        or {}
    local db = _G.ZoneClearerDB or {}
    local suggestOpts = {
        includeGray = db.includeGray ~= false,
        includeGroup = db.includeGroup == true,
        includeDungeons = db.includeDungeons == true,
    }
    local canCheckEligibility = (suggestCtx ~= nil and type(QD.IsQuestEligibleForPlayer) == "function")
    if QD.BeginSkillScan then QD:BeginSkillScan() end
    local cands = {}
    for _, z in ipairs(QD.FOREVER_ZONES) do
        if not seen[z.mapID] and not (z.isBattleground and not suggestOpts.includeDungeons) then
            local ok, ids = pcall(QD.GetCandidateQuestIDsForZone, QD, z.mapID)
            local levels, remaining = {}, 0
            if ok and type(ids) == "table" then
                for _, qid in ipairs(ids) do
                    local isLib = QD.IsLibraryQuest and QD:IsLibraryQuest(qid)
                    if not isLib and not QuestDone(QD, qid) then
                        local eligible = true
                        if canCheckEligibility then
                            local okE, el = pcall(QD.IsQuestEligibleForPlayer, QD, qid, suggestCtx, suggestOpts, activeLog)
                            if okE then eligible = el and true or false end
                        end
                        if eligible and QD.GetStarterInMap and not activeLog[qid] then
                            local okS, sx = pcall(QD.GetStarterInMap, QD, qid, z.mapID)
                            if okS and not sx then eligible = false end
                        end
                        if eligible then
                            remaining = remaining + 1
                            local l = QuestLevel(qid)
                            if l > 0 then levels[#levels + 1] = l end
                        end
                    end
                end
            end
            if remaining > 0 and #levels > 0 then
                table.sort(levels)
                local med = levels[math.ceil(#levels / 2)]
                local overlaps = levels[1] <= hi and levels[#levels] >= lo
                if overlaps then
                    cands[#cands + 1] = { mapID = z.mapID, name = z.name, remaining = remaining, diff = math.abs(med - playerLevel), med = med }
                end
            end
        end
    end
    if QD.EndSkillScan then QD:EndSkillScan() end
    table.sort(cands, function(a, b)
        if a.diff ~= b.diff then return a.diff < b.diff end
        if a.remaining ~= b.remaining then return a.remaining > b.remaining end
        return a.name < b.name
    end)
    for _, c in ipairs(cands) do
        if #out >= maxN then break end
        c.label = string.format("%s  |cFFAAAAAA(~lvl %d, %d quests left)|r", c.name, c.med, c.remaining)
        out[#out + 1] = c
    end
    return out
end
