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

    while improved and iter < maxIter and #route >= startIdx + 1 do
        improved = false
        iter = iter + 1
        for i = startIdx, #route - 1 do
            local prevX = (i == 1) and (startX or 50) or route[i - 1].x
            local prevY = (i == 1) and (startY or 50) or route[i - 1].y
            for j = i + 1, #route do
                local a, b = route[i], route[j]
                local c = route[j + 1]
                local before = dist(prevX, prevY, a.x, a.y) + (c and dist(b.x, b.y, c.x, c.y) or 0)
                local after  = dist(prevX, prevY, b.x, b.y) + (c and dist(a.x, a.y, c.x, c.y) or 0)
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

    -- If the cheap route starts at a pickup while an unfinished objective is
    -- within 45 yards and closer than that pickup, start at the objective unless
    -- the pickup-first route is shorter by at least 80 yards. A few yards of
    -- savings must not send the player away from the objective they are standing at.
    if not lockedStopID and route[1] and route[1].kind == "PICKUP" then
        local nearObj, nearDist = nil, 45
        local px, py = startX or 50, startY or 50
        local pickupDist = dist(px, py, route[1].x, route[1].y)
        for i = 1, n do
            local s = active[i]
            if s.kind == "OBJECTIVE" then
                local d = dist(px, py, s.x, s.y)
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
                    total = total + dist(cx, cy, r[i].x, r[i].y)
                    cx, cy = r[i].x, r[i].y
                end
                return total
            end
            local alt, altDeferred = self:Solve(uiMapID, rawStops, startX, startY, ignoredMap, nearObj.id, slotInfo)
            if alt and alt[1] and alt[1].id == nearObj.id and yardsOf(route) + 80 > yardsOf(alt) then
                return alt, altDeferred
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
