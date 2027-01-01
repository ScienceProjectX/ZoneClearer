-- Route quality scorer for the headless leveling-zone simulator.
-- Loaded by tests after QuestData and Router are ready.

local Quality = {}

local RUN_YARDS_PER_SEC = 7
local OBJECTIVE_SECONDS = 45
local TALK_SECONDS = 8

local function idOf(entry)
    if type(entry) == "table" then return entry[1] end
    return entry
end

function Quality.QuestKeys(questID)
    local keys = {}
    if not questID or not (_G.QuestDB and _G.QuestDB.Get) then return keys end
    local obj = _G.QuestDB.Get(questID, "objectives")
    if type(obj) ~= "table" then return keys end
    local function add(kind, id)
        if id then keys[kind .. ":" .. tostring(id)] = true end
    end
    if type(obj[1]) == "table" then
        for i = 1, #obj[1] do add("c", idOf(obj[1][i])) end
    end
    if type(obj[2]) == "table" then
        for i = 1, #obj[2] do add("o", idOf(obj[2][i])) end
    end
    if type(obj[3]) == "table" then
        for i = 1, #obj[3] do
            local itemID = idOf(obj[3][i])
            add("i", itemID)
            if itemID and _G.ItemDB and _G.ItemDB.Get then
                local drops = _G.ItemDB.Get(itemID, "npcDrops")
                if type(drops) == "table" then
                    for d = 1, #drops do add("c", drops[d]) end
                end
                local odrops = _G.ItemDB.Get(itemID, "objectDrops")
                if type(odrops) == "table" then
                    for d = 1, #odrops do add("o", odrops[d]) end
                end
            end
        end
    end
    if type(obj[5]) == "table" then
        for i = 1, #obj[5] do
            local entry = obj[5][i]
            if type(entry) == "table" and type(entry[1]) == "table" then
                for j = 1, #entry[1] do add("c", entry[1][j]) end
            end
        end
    end
    return keys
end

function Quality.KeysOverlap(a, b)
    for key in pairs(a or {}) do
        if b and b[key] then return true end
    end
    return false
end

local function yards(router, mapID, ax, ay, bx, by)
    return router:DistanceYards(mapID, ax, ay, bx, by)
end

function Quality.Score(router, mapID, route, scan, startX, startY, accepted)
    accepted = accepted or {}
    route = route or {}
    local metrics = {
        stops = #route,
        yards = 0,
        minutes = 0,
        backtracks = 0,
        wastedKills = 0,
        hubRevisits = 0,
        firstStopYards = 0,
        flights = 0,
        undone = 0,
        hubFirstViolations = 0,
        overlapViolations = 0,
    }
    if #route == 0 then
        metrics.undone = #(scan and scan.stops or {})
        return metrics
    end

    metrics.firstStopYards = yards(router, mapID, startX, startY, route[1].x, route[1].y)
    local cx, cy = startX, startY
    local leftHub = false
    local seen = {}
    local acceptedNow = {}
    for qid in pairs(accepted) do acceptedNow[qid] = true end

    local pickupKeys = {}
    for i = 1, #route do
        local stop = route[i]
        if stop.kind == "PICKUP" and stop.questID then
            pickupKeys[stop.questID] = Quality.QuestKeys(stop.questID)
        end
    end

    for i = 1, #route do
        local stop = route[i]
        local leg = yards(router, mapID, cx, cy, stop.x, stop.y)
        metrics.yards = metrics.yards + leg
        if stop.kind == "FLIGHT" then metrics.flights = metrics.flights + 1 end
        if stop.kind == "OBJECTIVE" then
            metrics.minutes = metrics.minutes + OBJECTIVE_SECONDS / 60
        else
            metrics.minutes = metrics.minutes + TALK_SECONDS / 60
        end

        local fromHub = yards(router, mapID, startX, startY, stop.x, stop.y)
        if fromHub > 400 then leftHub = true end
        if leftHub and fromHub <= 150 then
            metrics.hubRevisits = metrics.hubRevisits + 1
            leftHub = false
        end

        for j = 1, i - 1 do
            local prev = route[j]
            if yards(router, mapID, stop.x, stop.y, prev.x, prev.y) <= 80 then
                local away = false
                for k = j + 1, i - 1 do
                    if yards(router, mapID, prev.x, prev.y, route[k].x, route[k].y) > 250 then
                        away = true
                        break
                    end
                end
                if away then
                    metrics.backtracks = metrics.backtracks + 1
                    break
                end
            end
        end

        if stop.kind == "OBJECTIVE" and stop.questID then
            local objKeys = Quality.QuestKeys(stop.questID)
            if stop.npcID then objKeys["c:" .. tostring(stop.npcID)] = true end
            if stop.itemID then objKeys["i:" .. tostring(stop.itemID)] = true end
            if stop.objectID then objKeys["o:" .. tostring(stop.objectID)] = true end
            for qid, keys in pairs(pickupKeys) do
                if not acceptedNow[qid] and Quality.KeysOverlap(objKeys, keys) then
                    metrics.wastedKills = metrics.wastedKills + 1
                    metrics.overlapViolations = metrics.overlapViolations + 1
                    break
                end
            end
        end

        if stop.kind == "PICKUP" and stop.questID then
            acceptedNow[stop.questID] = true
        end
        seen[stop.id] = true
        cx, cy = stop.x, stop.y
    end

    metrics.minutes = metrics.minutes + (metrics.yards / RUN_YARDS_PER_SEC) / 60

    local hubStopsNear = 0
    for i = 1, #((scan and scan.stops) or {}) do
        local stop = scan.stops[i]
        if (stop.kind == "PICKUP" or stop.kind == "TURNIN") and stop.x and stop.y then
            if yards(router, mapID, startX, startY, stop.x, stop.y) <= 150 then
                hubStopsNear = hubStopsNear + 1
            end
        end
    end
    if hubStopsNear >= 2 then
        local sawObjective = false
        for i = 1, #route do
            local stop = route[i]
            if stop.kind == "OBJECTIVE" then sawObjective = true end
            if sawObjective and stop.kind == "PICKUP" and not stop.deferredFromHub and stop.x and stop.y then
                if yards(router, mapID, startX, startY, stop.x, stop.y) <= 150 then
                    metrics.hubFirstViolations = metrics.hubFirstViolations + 1
                end
            end
        end
    end

    for i = 1, #((scan and scan.stops) or {}) do
        local stop = scan.stops[i]
        if stop.id and not seen[stop.id] then
            metrics.undone = metrics.undone + 1
        end
    end
    return metrics
end

function Quality.FormatRow(zone, state, metrics)
    return string.format(
        "%s | %s | yards %.0f | min %.1f | back %d | waste %d | hubrev %d | first %.0f | flights %d | undone %d | hubmiss %d | overlap %d",
        zone, state, metrics.yards, metrics.minutes, metrics.backtracks, metrics.wastedKills,
        metrics.hubRevisits, metrics.firstStopYards, metrics.flights, metrics.undone,
        metrics.hubFirstViolations, metrics.overlapViolations
    )
end

return Quality
