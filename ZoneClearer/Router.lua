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

-- Shortest-path solver with quest-log slot simulation + 2-opt optimization
function Router:Solve(uiMapID, rawStops, startX, startY, ignoredMap, lockedStopID, slotInfo)
    local active = {}
    ignoredMap = ignoredMap or {}
    slotInfo = slotInfo or { current = 0, max = 40 }

    local startSlots = slotInfo.current or 0
    local maxSlots = slotInfo.max or 40

    for i = 1, #rawStops do
        local s = rawStops[i]
        if not ignoredMap[s.id] and type(s.x) == "number" and type(s.y) == "number" then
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
    if not lockedStopID and route[1] and route[1].kind == "PICKUP" then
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
