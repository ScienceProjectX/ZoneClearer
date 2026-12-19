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
                    local sc = stepCost(curX, curY, s, simSlots)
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

    while improved and iter < maxIter and #route >= startIdx + 2 do
        improved = false
        iter = iter + 1
        for i = startIdx, #route - 2 do
            local prevX = (i == 1) and (startX or 50) or route[i - 1].x
            local prevY = (i == 1) and (startY or 50) or route[i - 1].y
            for j = i + 1, #route - 1 do
                local a, b = route[i], route[j]
                local c = route[j + 1]
                local before = dist(prevX, prevY, a.x, a.y) + dist(b.x, b.y, c.x, c.y)
                local after  = dist(prevX, prevY, b.x, b.y) + dist(a.x, a.y, c.x, c.y)
                if after + 5.0 < before then
                    local l, r = i, j
                    while l < r do
                        route[l], route[r] = route[r], route[l]
                        l = l + 1
                        r = r - 1
                    end
                    if IsSlotSafe(route, startSlots, maxSlots) then
                        improved = true
                    else
                        -- Revert swap if it would overflow quest slots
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

    -- Attach live distance from player
    for i = 1, #route do
        route[i].distYards = dist(startX or 50, startY or 50, route[i].x, route[i].y)
    end
    for i = 1, #deferredPickups do
        deferredPickups[i].distYards = dist(startX or 50, startY or 50, deferredPickups[i].x, deferredPickups[i].y)
    end

    return route, deferredPickups
end
