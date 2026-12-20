local addonName, ZC = ...

local Router = {}
ZC.Router = Router

function Router:GetMapScale(uiMapID)
    if uiMapID and C_Map and C_Map.GetMapWorldSize then
        local ok, w, h = pcall(C_Map.GetMapWorldSize, uiMapID)
        if ok and type(w) == "number" and w > 100 and type(h) == "number" and h > 100 then
            return w / 100, h / 100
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

    local sx, sy = self:GetMapScale(uiMapID)
    local function dist(ax, ay, bx, by)
        local dx = (bx - ax) * sx
        local dy = (by - ay) * sy
        return math.sqrt(dx * dx + dy * dy)
    end

    local function stepCost(fromX, fromY, stop, simSlots)
        local d = dist(fromX, fromY, stop.x, stop.y)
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
        elseif stop.isOutboundBreadcrumb then
            return d * 1.40
        end
        return d
    end

    local originX, originY = startX or 50, startY or 50

    local function routeYards(r)
        local total, cx, cy = 0, originX, originY
        for i = 1, #r do
            total = total + dist(cx, cy, r[i].x, r[i].y)
            cx, cy = r[i].x, r[i].y
        end
        return total
    end

    local function copyRoute(r)
        local out = {}
        for i = 1, #r do out[i] = r[i] end
        return out
    end

    -- Slot-aware greedy build. rawDistance ignores the turn-in / pickup discounts
    -- so a later yard comparison is not stuck with a discounted detour.
    local function buildGreedy(firstID, rawDistance)
        local route, used = {}, {}
        local curX, curY = originX, originY
        local simSlots = startSlots
        if firstID then
            for i = 1, n do
                if active[i].id == firstID then
                    local s = active[i]
                    route[1] = s
                    used[i] = true
                    curX, curY = s.x, s.y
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
                    if allowed then
                        local sc = rawDistance and dist(curX, curY, s.x, s.y) or stepCost(curX, curY, s, simSlots)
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
            curX, curY = chosen.x, chosen.y
            if chosen.kind == "PICKUP" then
                simSlots = simSlots + 1
            elseif chosen.kind == "TURNIN" then
                simSlots = math.max(0, simSlots - 1)
            end
        end
        return route
    end

    -- 2-opt plus single-stop relocation. A pinned first stop stays first.
    -- Tail reversals are included, so a bad greedy continuation can be repaired.
    local function optimize(route, pinFirst)
        local startIdx = pinFirst and 2 or 1
        local improved = true
        local guard = 0
        while improved and guard < 40 and #route >= 2 do
            improved = false
            guard = guard + 1
            local nRoute = #route
            for i = startIdx, nRoute - 1 do
                local prevX = (i == 1) and originX or route[i - 1].x
                local prevY = (i == 1) and originY or route[i - 1].y
                for j = i + 1, nRoute do
                    local before = dist(prevX, prevY, route[i].x, route[i].y)
                    local after = dist(prevX, prevY, route[j].x, route[j].y)
                    if j < nRoute then
                        before = before + dist(route[j].x, route[j].y, route[j + 1].x, route[j + 1].y)
                        after = after + dist(route[i].x, route[i].y, route[j + 1].x, route[j + 1].y)
                    end
                    if after + 0.5 < before then
                        local l, r = i, j
                        while l < r do
                            route[l], route[r] = route[r], route[l]
                            l = l + 1
                            r = r - 1
                        end
                        if IsSlotSafe(route, startSlots, maxSlots) then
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
            nRoute = #route
            for i = startIdx, nRoute do
                local node = route[i]
                table.remove(route, i)
                local bestPos, bestCost = i, math.huge
                for k = startIdx, #route + 1 do
                    table.insert(route, k, node)
                    if IsSlotSafe(route, startSlots, maxSlots) then
                        local cost = routeYards(route)
                        if cost + 0.5 < bestCost then
                            bestCost = cost
                            bestPos = k
                        end
                    end
                    table.remove(route, k)
                end
                table.insert(route, bestPos, node)
                if bestPos ~= i then improved = true end
            end
        end
        return route
    end

    local function consider(bestRoute, bestCost, candidate, pinFirst)
        if not candidate or not candidate[1] then return bestRoute, bestCost end
        optimize(candidate, pinFirst)
        local cost = routeYards(candidate)
        if not bestRoute or cost + 0.5 < bestCost then
            return candidate, cost
        end
        return bestRoute, bestCost
    end

    -- Build the lowest-yard tour. A forced first stop keeps that stop first, but
    -- the rest of the tour is optimized instead of left as a greedy walk.
    local route, bestCost
    if lockedStopID then
        route, bestCost = consider(nil, math.huge, buildGreedy(lockedStopID, false), true)
        route, bestCost = consider(route, bestCost, buildGreedy(lockedStopID, true), true)
        if not route or not route[1] or route[1].id ~= lockedStopID then
            route, bestCost = consider(nil, math.huge, buildGreedy(nil, false), false)
            route, bestCost = consider(route, bestCost, buildGreedy(nil, true), false)
        end
    else
        route, bestCost = consider(nil, math.huge, buildGreedy(nil, false), false)
        route, bestCost = consider(route, bestCost, buildGreedy(nil, true), false)
        -- Compare each stop as a starting point only after its continuation is
        -- optimized. A poor greedy tail must not make a nearby turn-in lose.
        if n > 1 and n <= 40 then
            for i = 1, n do
                route, bestCost = consider(route, bestCost, buildGreedy(active[i].id, true), true)
                route, bestCost = consider(route, bestCost, buildGreedy(active[i].id, false), true)
            end
            -- The winning first stop may still improve if the first stop itself can move.
            local unlocked = copyRoute(route)
            route, bestCost = consider(route, bestCost, unlocked, false)
        end
    end

    local deferredPickups = {}
    local placed = {}
    for i = 1, #route do placed[route[i].id] = true end
    for i = 1, n do
        local s = active[i]
        if not placed[s.id] then
            s.deferredForSlots = true
            deferredPickups[#deferredPickups + 1] = s
        else
            s.deferredForSlots = nil
        end
        s.distYards = dist(originX, originY, s.x, s.y)
    end

    return route, deferredPickups
end

---------------------------------------------------------------------------
-- v1.5.0: recommend next zones after the current zone is cleared.
-- 1) zones named by Outbound / Leaving Zone quests, then
-- 2) zones whose quest levels overlap [level-2, level+4], by closest match
--    and most remaining quests.
---------------------------------------------------------------------------
local function QuestLevel(qid)
    if _G.QuestDB and _G.QuestDB.Get then
        local ok, l = pcall(_G.QuestDB.Get, qid, "questLevel")
        if ok then return tonumber(l) or 0 end
    end
    return 0
end

local function QuestDone(qid)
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
    seen[cur] = true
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
    local cands = {}
    for _, z in ipairs(QD.FOREVER_ZONES) do
        if not seen[z.mapID] then
            local ok, ids = pcall(QD.GetCandidateQuestIDsForZone, QD, z.mapID)
            local levels, remaining = {}, 0
            if ok and type(ids) == "table" then
                for _, qid in ipairs(ids) do
                    if not QuestDone(qid) then
                        remaining = remaining + 1
                        local l = QuestLevel(qid)
                        if l > 0 then levels[#levels + 1] = l end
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
