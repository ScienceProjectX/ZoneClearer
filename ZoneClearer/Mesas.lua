-- Thunder Bluff mesa links. The city is four raised mesas joined only by rope
-- bridges, plus lifts down to the ground. The nav grid treats the gaps as
-- walkable, so a raw path can cross open air. This file keeps those crossings
-- on the bridges and lifts.
--
-- Bridge ends are the Classic object placements from CMaNGOS classic-db, as
-- published by QuestieDB and the Classic object records for entries 177265
-- through 177270 (Thunder Bluff map percentages):
--   Bridge to Elder Rise  50.58, 37.10 and 58.45, 47.37
--   Bridge to Spirit Rise 43.15, 39.29 and 36.59, 50.91
--   Bridge to Hunter Rise 58.18, 55.71 and 44.78, 61.65
-- Lift positions are the CMaNGOS Mesa Elevator placements on the same map:
--   31.32, 62.69 and 31.7, 65.9 on the southwest lift,
--   52.2, 25.6 and 54.2, 26.9 on the northeast lift.
-- Mesa outlines follow those landings and the Classic NPC placements on each rise.

local addonName, ZC = ...

local Mesas = {}
ZC.Mesas = Mesas

local function Inside(poly, x, y)
    local inside = false
    local j = #poly
    for i = 1, #poly do
        local xi, yi = poly[i][1], poly[i][2]
        local xj, yj = poly[j][1], poly[j][2]
        if ((yi > y) ~= (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi) + xi) then
            inside = not inside
        end
        j = i
    end
    return inside
end

-- Outlines are Thunder Bluff map percentages. A point on a bridge landing
-- counts as the mesa that landing belongs to.
Mesas.AREAS = {
    elder = {
        { 48.0, 18.0 }, { 82.0, 16.0 }, { 84.0, 36.5 }, { 66.0, 38.2 },
        { 52.0, 38.0 }, { 47.0, 30.0 },
    },
    spirit = {
        { 18.0, 20.0 }, { 40.5, 22.0 }, { 41.5, 40.0 }, { 36.0, 52.0 },
        { 20.0, 50.0 },
    },
    hunter = {
        { 32.0, 58.0 }, { 52.0, 57.5 }, { 56.0, 72.0 }, { 34.0, 78.0 },
        { 28.0, 66.0 },
    },
    central = {
        { 40.0, 39.0 }, { 74.5, 38.4 }, { 76.0, 50.0 }, { 66.0, 62.0 },
        { 42.0, 64.0 }, { 36.0, 52.0 }, { 38.0, 42.0 },
    },
}

Mesas.BRIDGES = {
    { a = "elder", b = "central", ax = 50.58, ay = 37.10, bx = 58.45, by = 47.37 },
    { a = "spirit", b = "central", ax = 36.59, ay = 50.91, bx = 43.15, by = 39.29 },
    { a = "hunter", b = "central", ax = 44.78, ay = 61.65, bx = 58.18, by = 55.71 },
}

Mesas.LIFTS = {
    { mesa = "hunter", topX = 31.32, topY = 62.69, botX = 31.7, botY = 65.9 },
    { mesa = "elder", topX = 52.2, topY = 25.6, botX = 54.2, botY = 26.9 },
}

function Mesas:AreaAt(x, y)
    if type(x) ~= "number" or type(y) ~= "number" then return "ground" end
    for _, name in ipairs({ "elder", "spirit", "hunter", "central" }) do
        if Inside(self.AREAS[name], x, y) then return name end
    end
    return "ground"
end

local function Near(x, y, px, py, radius)
    local dx, dy = x - px, y - py
    return (dx * dx + dy * dy) <= (radius * radius)
end

function Mesas:OnLink(x, y)
    for i = 1, #self.BRIDGES do
        local b = self.BRIDGES[i]
        if Near(x, y, b.ax, b.ay, 2.2) or Near(x, y, b.bx, b.by, 2.2) then return true end
        -- The bridge deck itself is the segment between the two landings.
        local dx, dy = b.bx - b.ax, b.by - b.ay
        local len2 = dx * dx + dy * dy
        local t = 0
        if len2 > 0 then t = ((x - b.ax) * dx + (y - b.ay) * dy) / len2 end
        if t < 0 then t = 0 elseif t > 1 then t = 1 end
        local px, py = b.ax + dx * t, b.ay + dy * t
        if Near(x, y, px, py, 1.6) then return true end
    end
    for i = 1, #self.LIFTS do
        local lift = self.LIFTS[i]
        if Near(x, y, lift.topX, lift.topY, 2.0) or Near(x, y, lift.botX, lift.botY, 2.0) then
            return true
        end
    end
    return false
end

function Mesas:SegmentCrossesGap(x1, y1, x2, y2)
    local a1, a2 = self:AreaAt(x1, y1), self:AreaAt(x2, y2)
    local steps = math.max(math.abs(x2 - x1), math.abs(y2 - y1)) * 2
    if steps < 1 then steps = 1 end
    for i = 0, steps do
        local t = i / steps
        local x = x1 + (x2 - x1) * t
        local y = y1 + (y2 - y1) * t
        local area = self:AreaAt(x, y)
        if area == "ground" and not self:OnLink(x, y) then
            return true
        end
        if a1 ~= "ground" and area ~= a1 and area ~= "ground" and not self:OnLink(x, y) then
            return true
        end
    end
    if a1 ~= a2 and not self:OnLink(x1, y1) and not self:OnLink(x2, y2) then
        return true
    end
    return false
end

function Mesas:PathCrossesGap(points)
    if type(points) ~= "table" then return false end
    for i = 2, #points do
        local a, b = points[i - 1], points[i]
        if a and b and self:SegmentCrossesGap(a.x, a.y, b.x, b.y) then
            return true
        end
    end
    return false
end

local function Append(dst, src)
    for i = 1, #src do
        local p = src[i]
        local last = dst[#dst]
        if not last or math.abs(last.x - p.x) > 0.05 or math.abs(last.y - p.y) > 0.05 then
            dst[#dst + 1] = { x = p.x, y = p.y }
        end
    end
end

local function LocalPath(pathfinder, x1, y1, x2, y2)
    -- A hop that stays on one mesa can use the nav path. If that search fails,
    -- a straight line is fine only when it does not cross a gap.
    local path = pathfinder:FindPath(1456, x1, y1, x2, y2, { ignoreCache = true, mesaLocal = true })
    if path and not path.fallback and type(path.points) == "table" and #path.points > 0 and not Mesas:PathCrossesGap(path.points) then
        return path.points
    end
    if Mesas:AreaAt(x1, y1) == Mesas:AreaAt(x2, y2) and not Mesas:SegmentCrossesGap(x1, y1, x2, y2) then
        return { { x = x1, y = y1 }, { x = x2, y = y2 } }
    end
    return { { x = x1, y = y1 }, { x = x2, y = y2 } }
end

-- Links leaving one area: bridge ends and lift ends that belong to it.
local function Exits(area)
    local out = {}
    for i = 1, #Mesas.BRIDGES do
        local b = Mesas.BRIDGES[i]
        if b.a == area then
            out[#out + 1] = { x = b.ax, y = b.ay, to = b.b, tx = b.bx, ty = b.by }
        elseif b.b == area then
            out[#out + 1] = { x = b.bx, y = b.by, to = b.a, tx = b.ax, ty = b.ay }
        end
    end
    for i = 1, #Mesas.LIFTS do
        local lift = Mesas.LIFTS[i]
        if area == lift.mesa then
            out[#out + 1] = { x = lift.topX, y = lift.topY, to = "ground", tx = lift.botX, ty = lift.botY }
        elseif area == "ground" then
            out[#out + 1] = { x = lift.botX, y = lift.botY, to = lift.mesa, tx = lift.topX, ty = lift.topY }
        end
    end
    return out
end

function Mesas:Rewrite(pathfinder, path, x1, y1, x2, y2)
    if not path or type(path.points) ~= "table" then return path end
    if not self:PathCrossesGap(path.points) and self:AreaAt(x1, y1) == self:AreaAt(x2, y2) then
        return path
    end
    local startArea, goalArea = self:AreaAt(x1, y1), self:AreaAt(x2, y2)
    if startArea == goalArea and not self:PathCrossesGap(path.points) then
        return path
    end

    -- Breadth-first walk across bridges and lifts. Each hop stays on one mesa.
    local queue = { { area = startArea, x = x1, y = y1, points = { { x = x1, y = y1 } } } }
    local seen = { [startArea] = true }
    local found
    while #queue > 0 and not found do
        local cur = table.remove(queue, 1)
        if cur.area == goalArea then
            found = cur
            break
        end
        local exits = Exits(cur.area)
        for i = 1, #exits do
            local exit = exits[i]
            if not seen[exit.to] then
                seen[exit.to] = true
                local points = {}
                Append(points, cur.points)
                points[#points + 1] = { x = exit.x, y = exit.y }
                points[#points + 1] = { x = exit.tx, y = exit.ty }
                queue[#queue + 1] = {
                    area = exit.to, x = exit.tx, y = exit.ty, points = points,
                    hops = (cur.hops or 0) + 1,
                    fromX = cur.x, fromY = cur.y, exitX = exit.x, exitY = exit.y,
                }
            end
        end
    end
    if not found then return path end
    -- Walk the chosen hops again and fill each mesa stretch with a local path.
    local points = { { x = x1, y = y1 } }
    local cursorX, cursorY = x1, y1
    -- found.points already records the bridge and lift landings in order.
    local landings = found.points
    for i = 2, #landings do
        Append(points, LocalPath(pathfinder, cursorX, cursorY, landings[i].x, landings[i].y))
        cursorX, cursorY = landings[i].x, landings[i].y
    end
    Append(points, LocalPath(pathfinder, cursorX, cursorY, x2, y2))
    path.points = points
    path.fallback = false
    path.mesaRoute = true
    local yards = 0
    if ZC.Router and ZC.Router.DistanceYards then
        for i = 2, #points do
            yards = yards + ZC.Router:DistanceYards(1456, points[i - 1].x, points[i - 1].y, points[i].x, points[i].y)
        end
    end
    path.walkYards = yards
    return path
end
