-- ZoneClearer pathfinder for WoW: Forever.
-- Copyright (C) 2026 Shaun Achée
--
-- Walkable-grid decoding, road weighting, and string-pulling in this file are
-- adapted from Shortest Path Forever by cjber:
--   https://github.com/cjber/shortest-path-forever
--   Copyright (C) cjber
--   License: GPL-3.0-or-later
-- Format notes follow SPF Nav/*.lua, Data/RoadCells.lua, Data/RoadEdges.lua,
-- and Routing/PathGrid.lua. Original generated headers on fetched data files
-- are preserved at package time.
--
-- This program is free software: you can redistribute it and/or modify
-- it under the terms of the GNU General Public License as published by
-- the Free Software Foundation, either version 3 of the License, or
-- (at your option) any later version.

local addonName, ZC = ...

local Pathfinder = {}
ZC.Pathfinder = Pathfinder

Pathfinder.OFFROAD = 1.5
Pathfinder.SWIM = 3.0
Pathfinder.TILE = 1600 / 3
Pathfinder.SNAP = 6
Pathfinder.OFFPATH_YARDS = 18
Pathfinder.PAIR_BUDGET = 12
Pathfinder.MAX_EXPAND = 18000
Pathfinder.COARSE = 4

local floor, sqrt, abs, max, min, huge = math.floor, math.sqrt, math.abs, math.max, math.min, math.huge
local byte = string.byte

local B64 = {}
do
    local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    for i = 1, 64 do
        B64[byte(alphabet, i)] = i - 1
    end
end

-- Floor-link direction order used by SPF format 4 masks:
-- +x, -x, +y, -y, +x+y, +x-y, -x+y, -x-y
local DX = { [0] = 1, -1, 0, 0, 1, 1, -1, -1 }
local DY = { [0] = 0, 0, 1, -1, 1, -1, 1, -1 }
local DIRBIT = {}
for d = 0, 7 do DIRBIT[d] = 2 ^ d end
local DIRECTION = {}
for d = 0, 7 do
    DIRECTION[(DX[d] + 1) * 3 + (DY[d] + 1)] = d
end

local function num(s, i, width)
    local a, b, c = byte(s, i, i + width - 1)
    if not a then return 0 end
    if width == 1 then return B64[a] or 0 end
    local value = (B64[a] or 0) * 64 + (B64[b] or 0)
    if width == 2 then return value end
    return value * 64 + (B64[c] or 0)
end

local function DecodeBase64(block)
    if C_EncodingUtil and C_EncodingUtil.DecodeBase64 then
        local ok, raw = pcall(C_EncodingUtil.DecodeBase64, block)
        if ok and type(raw) == "string" then return raw end
    end
    -- Lua 5.1 fallback used by unit tests and clients without C_EncodingUtil.
    local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local map = {}
    for i = 1, 64 do map[alphabet:sub(i, i)] = i - 1 end
    local clean = (block or ""):gsub("[^A-Za-z0-9+/=]", "")
    local out, n = {}, 0
    for i = 1, #clean, 4 do
        local a = map[clean:sub(i, i)] or 0
        local b = map[clean:sub(i + 1, i + 1)] or 0
        local cch, dch = clean:sub(i + 2, i + 2), clean:sub(i + 3, i + 3)
        local c = (cch ~= "=" and map[cch]) or 0
        local d = (dch ~= "=" and map[dch]) or 0
        local n24 = a * 262144 + b * 4096 + c * 64 + d
        n = n + 1
        out[n] = string.char(floor(n24 / 65536) % 256)
        if cch ~= "=" then
            n = n + 1
            out[n] = string.char(floor(n24 / 256) % 256)
        end
        if dch ~= "=" then
            n = n + 1
            out[n] = string.char(n24 % 256)
        end
    end
    return table.concat(out)
end

local function Inflate(raw)
    if not raw then return nil end
    if C_EncodingUtil and C_EncodingUtil.DecompressString and Enum and Enum.CompressionMethod then
        local ok, out = pcall(C_EncodingUtil.DecompressString, raw, Enum.CompressionMethod.Zlib)
        if ok and type(out) == "string" then return out end
    end
    return nil
end

local function UnpackField(data, field, key)
    if not data then return nil end
    if data[field] and data[field][key] then return data[field][key] end
    local packed = data.packed and data.packed[field] and data.packed[field][key]
    if not packed then return nil end
    local chunks = {}
    for i = 1, #packed do
        local compressed = DecodeBase64(packed[i])
        local raw = Inflate(compressed)
        if not raw then return nil end
        chunks[i] = raw
    end
    local raw = table.concat(chunks)
    data[field] = data[field] or {}
    data[field][key] = raw
    return raw
end

local function DecodeDirectedGrid(s)
    local val, moves = {}, {}
    local palette, count = {}, B64[byte(s, 1)] or 0
    for entry = 0, count - 1 do
        palette[entry] = num(s, 2 + entry * 2, 2)
    end
    local n, i, valueCode, moveCode = 0, 2 + count * 2, 0, 0
    while i <= #s do
        local sym = B64[byte(s, i)] or 0
        i = i + 1
        if sym >= 48 then
            for _ = 48, sym do
                n = n + 1
                val[n], moves[n] = valueCode, moveCode
            end
        else
            local code = palette[sym]
            if sym == 47 then
                code, i = num(s, i, 2), i + 2
            end
            code = code or 0
            valueCode, moveCode = floor(code / 256), code % 256
            n = n + 1
            val[n], moves[n] = valueCode, moveCode
        end
    end
    return val, moves
end

local function DecodeRoadCells(s, cells)
    if type(s) ~= "string" or s == "" then return nil end
    local set, lc, pos = {}, 0, 1
    local total = (cells or 67) * (cells or 67)
    while pos <= #s do
        local run = num(s, pos, 2)
        local coverage = (B64[byte(s, pos + 2)] or 0) / 63
        pos = pos + 3
        if run > 0 then
            if coverage > 0 then
                for cell = lc, min(lc + run - 1, total - 1) do
                    set[cell] = coverage
                end
            end
            lc = lc + run
        end
    end
    return set
end

---------------------------------------------------------------------------
-- Mock grid used by unit tests (map-percent coordinates, no SPF decode).
---------------------------------------------------------------------------
function Pathfinder:InstallMockGrid(spec)
    self.mock = spec
    self.clusterCache = {}
    self.pathCache = {}
    self.costCache = {}
    self.pairBudgetUsed = 0
end

function Pathfinder:ClearMockGrid()
    self.mock = nil
    self.clusterCache = {}
    self.pathCache = {}
    self.costCache = {}
end

function Pathfinder:HasNavData()
    if self.mock then return true end
    local data = _G.ShortestPathForeverPathData
    return type(data) == "table" and (data[0] ~= nil or data[1] ~= nil or data[2991] ~= nil)
end

function Pathfinder:ResetBudget()
    self.pairBudgetUsed = 0
end

local function MockIndex(mock, gx, gy)
    return gy * mock.width + gx + 1
end

local function MockWalkable(mock, gx, gy)
    if gx < 0 or gy < 0 or gx >= mock.width or gy >= mock.height then return false end
    local blocked = mock.blocked
    if type(blocked) == "table" then
        if blocked[MockIndex(mock, gx, gy)] then return false end
        local key = gx .. "," .. gy
        if blocked[key] then return false end
    end
    return true
end

local function MockRoad(mock, gx, gy)
    local roads = mock.roads
    if type(roads) ~= "table" then return 0 end
    return roads[MockIndex(mock, gx, gy)] or roads[gx .. "," .. gy] or 0
end

local function MapToMock(mock, x, y)
    local gx = floor((x / 100) * mock.width)
    local gy = floor((y / 100) * mock.height)
    if gx >= mock.width then gx = mock.width - 1 end
    if gy >= mock.height then gy = mock.height - 1 end
    if gx < 0 then gx = 0 end
    if gy < 0 then gy = 0 end
    return gx, gy
end

local function MockToMap(mock, gx, gy)
    return ((gx + 0.5) / mock.width) * 100, ((gy + 0.5) / mock.height) * 100
end

---------------------------------------------------------------------------
-- World / continent helpers
---------------------------------------------------------------------------
local function MapToWorld(mapID, x100, y100)
    if C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D then
        local ok, continent, world = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(x100 / 100, y100 / 100))
        if ok and world and world.GetXY then
            local okXY, wx, wy = pcall(world.GetXY, world)
            if okXY and type(wx) == "number" and type(wy) == "number" then
                return continent, wx, wy
            end
        end
    end
    return nil
end

local function WorldToMap(mapID, continent, wx, wy)
    if C_Map and C_Map.GetMapPosFromWorldPos and CreateVector2D then
        local ok, _, pos = pcall(C_Map.GetMapPosFromWorldPos, continent, CreateVector2D(wx, wy), mapID)
        if ok and pos and pos.GetXY then
            local okXY, x, y = pcall(pos.GetXY, pos)
            if okXY and type(x) == "number" and type(y) == "number" then
                return x * 100, y * 100
            end
        end
    end
    return nil
end

local function ContinentForMap(mapID)
    if mapID == 2521 then return 2991 end
    if mapID and mapID >= 1411 and mapID <= 1458 then
        if mapID == 1411 or mapID == 1412 or mapID == 1413 or (mapID >= 1438 and mapID <= 1452) or mapID == 1454 or mapID == 1456 or mapID == 1457 then
            return 1
        end
        return 0
    end
    if mapID == 2548 or mapID == 2482 then return 0 end
    return nil
end

function Pathfinder:GetContinentData(continent)
    local data = _G.ShortestPathForeverPathData
    return data and data[continent] or nil
end

local function ClusterState(self, continent)
    self.states = self.states or {}
    local st = self.states[continent]
    if st then return st end
    local D = self:GetContinentData(continent)
    if not D then return nil end
    local C = D.cells or 67
    st = {
        D = D,
        continent = continent,
        C = C,
        ny = D.ny,
        nx = D.nx,
        GX = (D.nx or 0) * C,
        GY = (D.ny or 0) * C,
        x0 = (D.cx0 or 0) * self.TILE,
        y0 = (D.cy0 or 0) * self.TILE,
        cs = self.TILE / C,
        val = {},
        moves = {},
        road = {},
    }
    self.states[continent] = st
    return st
end

local function DecodeCluster(self, st, k)
    if st.val[k] ~= nil then return st.val[k] end
    local raw = UnpackField(st.D, "grid", k + 1)
    if not raw then
        st.val[k] = false
        return false
    end
    local val, moves = DecodeDirectedGrid(raw)
    st.val[k] = val
    st.moves[k] = moves
    local roads = ZC.RoadCells and ZC.RoadCells[st.continent]
    local packed = roads and roads[k + 1]
    st.road[k] = packed and DecodeRoadCells(packed, st.C) or false
    return val
end

local function Locate(st, wx, wy)
    local gx = floor((wx - st.x0) / st.cs)
    local gy = floor((wy - st.y0) / st.cs)
    if gx < 0 or gy < 0 or gx >= st.GX or gy >= st.GY then return nil end
    local C = st.C
    local k = floor(gx / C) * st.ny + floor(gy / C)
    local lc = (gx % C) * C + (gy % C)
    return k, lc, gx, gy
end

local function CellValue(self, st, gx, gy)
    if gx < 0 or gy < 0 or gx >= st.GX or gy >= st.GY then return 0, nil, nil, nil end
    local C = st.C
    local k = floor(gx / C) * st.ny + floor(gy / C)
    local val = DecodeCluster(self, st, k)
    if not val then return 0, k, nil, nil end
    local lc = (gx % C) * C + (gy % C)
    return val[lc + 1] or 0, k, lc, st.moves[k]
end

local function StepOpen(self, st, gx, gy, dx, dy)
    local tx, ty = gx + dx, gy + dy
    local a, k, lc, moves = CellValue(self, st, gx, gy)
    local b = CellValue(self, st, tx, ty)
    if a == 0 or b == 0 then return false end
    local dir = DIRECTION[(dx + 1) * 3 + (dy + 1)]
    if dir == nil or not moves then return false end
    local bits = moves[lc + 1] or 0
    return floor(bits / DIRBIT[dir]) % 2 == 1
end

local function SnapCell(self, st, gx, gy)
    local v = CellValue(self, st, gx, gy)
    if v ~= 0 then return gx, gy end
    for r = 1, self.SNAP do
        for dx = -r, r do
            for dy = -r, r do
                if abs(dx) == r or abs(dy) == r then
                    if CellValue(self, st, gx + dx, gy + dy) ~= 0 then
                        return gx + dx, gy + dy
                    end
                end
            end
        end
    end
    return nil
end

local function RoadCoverage(self, st, gx, gy)
    local C = st.C
    local k = floor(gx / C) * st.ny + floor(gy / C)
    DecodeCluster(self, st, k)
    local set = st.road[k]
    if not set then return 0 end
    local lc = (gx % C) * C + (gy % C)
    return set[lc] or 0
end

---------------------------------------------------------------------------
-- Binary heap A*
---------------------------------------------------------------------------
local function HeapPush(heap, node)
    local i = #heap + 1
    heap[i] = node
    while i > 1 do
        local p = floor(i / 2)
        if heap[p].f <= node.f then break end
        heap[i] = heap[p]
        i = p
    end
    heap[i] = node
end

local function HeapPop(heap)
    local n = #heap
    if n == 0 then return nil end
    local root = heap[1]
    local last = heap[n]
    heap[n] = nil
    if n == 1 then return root end
    local i = 1
    while true do
        local l, r = i * 2, i * 2 + 1
        if l > #heap then break end
        local s = l
        if r <= #heap and heap[r].f < heap[l].f then s = r end
        if heap[s].f >= last.f then break end
        heap[i] = heap[s]
        i = s
    end
    heap[i] = last
    return root
end

local function Reconstruct(came, key, nodes)
    local path = {}
    while key do
        local n = nodes[key]
        path[#path + 1] = n
        key = came[key]
    end
    local out = {}
    for i = #path, 1, -1 do out[#out + 1] = path[i] end
    return out
end

local function SearchGrid(opts)
    local sx, sy, gx, gy = opts.sx, opts.sy, opts.gx, opts.gy
    local walkable, roadAt, stepOpen = opts.walkable, opts.roadAt, opts.stepOpen
    local cellYards = opts.cellYards or 8
    local maxExpand = opts.maxExpand or Pathfinder.MAX_EXPAND
    if not walkable(sx, sy) or not walkable(gx, gy) then return nil end

    local function keyOf(x, y) return x * 4096 + y end
    local startKey, goalKey = keyOf(sx, sy), keyOf(gx, gy)
    local open, nodes, came, gScore, closed = {}, {}, {}, {}, {}
    nodes[startKey] = { x = sx, y = sy }
    gScore[startKey] = 0
    local h0 = sqrt((gx - sx) * (gx - sx) + (gy - sy) * (gy - sy)) * cellYards
    HeapPush(open, { key = startKey, f = h0 })

    local expand = 0
    while #open > 0 do
        local cur = HeapPop(open)
        if not closed[cur.key] then
            closed[cur.key] = true
            if cur.key == goalKey then
                return Reconstruct(came, goalKey, nodes), gScore[goalKey]
            end
            expand = expand + 1
            if expand > maxExpand then return nil end
            local cn = nodes[cur.key]
            for d = 0, 7 do
                local nx, ny = cn.x + DX[d], cn.y + DY[d]
                if walkable(nx, ny) and (not stepOpen or stepOpen(cn.x, cn.y, DX[d], DY[d])) then
                    local nk = keyOf(nx, ny)
                    if not closed[nk] then
                        local dist = ((DX[d] ~= 0 and DY[d] ~= 0) and 1.41421356237 or 1) * cellYards
                        local cov = ((roadAt(cn.x, cn.y) or 0) + (roadAt(nx, ny) or 0)) / 2
                        local factor = 1 + (Pathfinder.OFFROAD - 1) * (1 - cov)
                        local step = dist * factor
                        if opts.waterAt and (opts.waterAt(cn.x, cn.y) or opts.waterAt(nx, ny)) then
                            step = step * Pathfinder.SWIM
                        end
                        local tentative = gScore[cur.key] + step
                        if not gScore[nk] or tentative < gScore[nk] then
                            came[nk] = cur.key
                            gScore[nk] = tentative
                            nodes[nk] = { x = nx, y = ny }
                            local h = sqrt((gx - nx) * (gx - nx) + (gy - ny) * (gy - ny)) * cellYards
                            HeapPush(open, { key = nk, f = tentative + h })
                        end
                    end
                end
            end
        end
    end
    return nil
end

---------------------------------------------------------------------------
-- Line of sight / string pulling
---------------------------------------------------------------------------
function Pathfinder:LineClear(walkable, x0, y0, x1, y1)
    local dx, dy = x1 - x0, y1 - y0
    local steps = max(abs(dx), abs(dy))
    if steps <= 1 then return walkable(x1, y1) end
    for i = 1, steps - 1 do
        local x = floor(x0 + dx * i / steps + 0.5)
        local y = floor(y0 + dy * i / steps + 0.5)
        if not walkable(x, y) then return false end
    end
    return true
end

function Pathfinder:SmoothCells(cells, walkable)
    if type(cells) ~= "table" or #cells <= 2 then return cells end
    local out = { cells[1] }
    local i = 1
    while i < #cells do
        local best = i + 1
        for j = #cells, i + 2, -1 do
            if self:LineClear(walkable, cells[i].x, cells[i].y, cells[j].x, cells[j].y) then
                best = j
                break
            end
        end
        out[#out + 1] = cells[best]
        i = best
    end
    return out
end

local function PathLengthYards(points, yardsFn)
    local total = 0
    for i = 2, #points do
        total = total + yardsFn(points[i - 1], points[i])
    end
    return total
end

---------------------------------------------------------------------------
-- Public path queries
---------------------------------------------------------------------------
local function StraightPath(mapID, x1, y1, x2, y2)
    local yards = 0
    if ZC.Router and ZC.Router.DistanceYards then
        yards = ZC.Router:DistanceYards(mapID, x1, y1, x2, y2)
    else
        local dx, dy = (x2 - x1) * 35, (y2 - y1) * 23.33
        yards = sqrt(dx * dx + dy * dy)
    end
    return {
        mapID = mapID,
        points = { { x = x1, y = y1 }, { x = x2, y = y2 } },
        walkYards = yards,
        costYards = yards,
        fallback = true,
    }
end

local function CacheKey(mapID, x1, y1, x2, y2)
    return string.format("%s:%.2f:%.2f:%.2f:%.2f", tostring(mapID), x1, y1, x2, y2)
end

function Pathfinder:FindPath(mapID, x1, y1, x2, y2, opts)
    opts = opts or {}
    if not mapID or type(x1) ~= "number" or type(y1) ~= "number" or type(x2) ~= "number" or type(y2) ~= "number" then
        return StraightPath(mapID, x1 or 0, y1 or 0, x2 or 0, y2 or 0)
    end
    self.pathCache = self.pathCache or {}
    local key = CacheKey(mapID, x1, y1, x2, y2)
    if not opts.ignoreCache and self.pathCache[key] then
        return self.pathCache[key]
    end

    if self.mock and (not self.mock.mapID or self.mock.mapID == mapID) then
        local mock = self.mock
        local sx, sy = MapToMock(mock, x1, y1)
        local gx, gy = MapToMock(mock, x2, y2)
        local function walkable(x, y) return MockWalkable(mock, x, y) end
        if not walkable(sx, sy) then
            -- snap
            local found
            for r = 1, 4 do
                for dx = -r, r do
                    for dy = -r, r do
                        if walkable(sx + dx, sy + dy) then sx, sy, found = sx + dx, sy + dy, true; break end
                    end
                    if found then break end
                end
                if found then break end
            end
        end
        local cells, cost = SearchGrid({
            sx = sx, sy = sy, gx = gx, gy = gy,
            walkable = walkable,
            roadAt = function(x, y) return MockRoad(mock, x, y) end,
            cellYards = mock.cellYards or 10,
            maxExpand = mock.maxExpand or 8000,
        })
        if not cells then
            local straight = StraightPath(mapID, x1, y1, x2, y2)
            self.pathCache[key] = straight
            return straight
        end
        local smooth = self:SmoothCells(cells, walkable)
        local points = { { x = x1, y = y1 } }
        for i = 1, #smooth do
            local mx, my = MockToMap(mock, smooth[i].x, smooth[i].y)
            points[#points + 1] = { x = mx, y = my }
        end
        points[#points + 1] = { x = x2, y = y2 }
        local walk = 0
        local cellYards = mock.cellYards or 10
        for i = 2, #cells do
            local dx, dy = cells[i].x - cells[i - 1].x, cells[i].y - cells[i - 1].y
            walk = walk + ((dx ~= 0 and dy ~= 0) and 1.41421356237 or 1) * cellYards
        end
        local result = {
            mapID = mapID,
            points = points,
            cells = cells,
            smoothCells = smooth,
            walkYards = walk,
            costYards = cost or walk,
            fallback = false,
        }
        self.pathCache[key] = result
        return result
    end

    if not self:HasNavData() then
        local straight = StraightPath(mapID, x1, y1, x2, y2)
        self.pathCache[key] = straight
        return straight
    end

    local c1, wx1, wy1 = MapToWorld(mapID, x1, y1)
    local c2, wx2, wy2 = MapToWorld(mapID, x2, y2)
    local continent = c1 or c2 or ContinentForMap(mapID)
    if not continent or not wx1 or not wy1 or not wx2 or not wy2 then
        local straight = StraightPath(mapID, x1, y1, x2, y2)
        self.pathCache[key] = straight
        return straight
    end
    local st = ClusterState(self, continent)
    if not st then
        local straight = StraightPath(mapID, x1, y1, x2, y2)
        self.pathCache[key] = straight
        return straight
    end
    local _, _, sgx, sgy = Locate(st, wx1, wy1)
    local _, _, ggx, ggy = Locate(st, wx2, wy2)
    if not sgx or not ggx then
        local straight = StraightPath(mapID, x1, y1, x2, y2)
        self.pathCache[key] = straight
        return straight
    end
    sgx, sgy = SnapCell(self, st, sgx, sgy)
    ggx, ggy = SnapCell(self, st, ggx, ggy)
    if not sgx or not ggx then
        local straight = StraightPath(mapID, x1, y1, x2, y2)
        self.pathCache[key] = straight
        return straight
    end

    local function walkable(x, y)
        return CellValue(self, st, x, y) ~= 0
    end
    local cells, cost = SearchGrid({
        sx = sgx, sy = sgy, gx = ggx, gy = ggy,
        walkable = walkable,
        roadAt = function(x, y) return RoadCoverage(self, st, x, y) end,
        waterAt = function(x, y) return CellValue(self, st, x, y) == 2 end,
        stepOpen = function(x, y, dx, dy) return StepOpen(self, st, x, y, dx, dy) end,
        cellYards = st.cs,
        maxExpand = self.MAX_EXPAND,
    })
    if not cells then
        -- Coarse fallback: subsample every COARSE cells, then refine endpoints.
        local coarse = self.COARSE
        local function cwalk(x, y)
            return walkable(x * coarse, y * coarse)
        end
        local ccells = SearchGrid({
            sx = floor(sgx / coarse), sy = floor(sgy / coarse),
            gx = floor(ggx / coarse), gy = floor(ggy / coarse),
            walkable = cwalk,
            roadAt = function(x, y) return RoadCoverage(self, st, x * coarse, y * coarse) end,
            cellYards = st.cs * coarse,
            maxExpand = 12000,
        })
        if not ccells then
            local straight = StraightPath(mapID, x1, y1, x2, y2)
            self.pathCache[key] = straight
            return straight
        end
        cells = {}
        for i = 1, #ccells do
            cells[i] = { x = ccells[i].x * coarse, y = ccells[i].y * coarse }
        end
        cost = nil
    end

    local smooth = self:SmoothCells(cells, walkable)
    local points = { { x = x1, y = y1 } }
    for i = 1, #smooth do
        local wx = st.x0 + (smooth[i].x + 0.5) * st.cs
        local wy = st.y0 + (smooth[i].y + 0.5) * st.cs
        local mx, my = WorldToMap(mapID, continent, wx, wy)
        if mx and my then points[#points + 1] = { x = mx, y = my } end
    end
    points[#points + 1] = { x = x2, y = y2 }

    local walk = 0
    for i = 2, #cells do
        local dx, dy = cells[i].x - cells[i - 1].x, cells[i].y - cells[i - 1].y
        walk = walk + sqrt(dx * dx + dy * dy) * st.cs
    end
    if not cost then cost = walk end
    local result = {
        mapID = mapID,
        points = points,
        walkYards = walk,
        costYards = cost,
        fallback = false,
        continent = continent,
    }
    self.pathCache[key] = result
    return result
end

function Pathfinder:TravelCost(mapID, x1, y1, x2, y2, opts)
    opts = opts or {}
    self.costCache = self.costCache or {}
    local key = CacheKey(mapID, x1, y1, x2, y2)
    local cached = self.costCache[key]
    if cached then return cached.cost, cached.walk, cached.fallback end

    local euclid = 0
    if ZC.Router and ZC.Router.DistanceYards then
        euclid = ZC.Router:DistanceYards(mapID, x1, y1, x2, y2)
    end

    if not self:HasNavData() then
        return euclid, euclid, true
    end

    if opts.useBudget then
        self.pairBudgetUsed = (self.pairBudgetUsed or 0) + 1
        if self.pairBudgetUsed > (opts.budget or self.PAIR_BUDGET) then
            return euclid, euclid, true
        end
    end

    local path = self:FindPath(mapID, x1, y1, x2, y2)
    local cost = path.costYards or euclid
    local walk = path.walkYards or euclid
    self.costCache[key] = { cost = cost, walk = walk, fallback = path.fallback }
    return cost, walk, path.fallback
end

function Pathfinder:WalkYards(mapID, x1, y1, x2, y2)
    local _, walk, fallback = self:TravelCost(mapID, x1, y1, x2, y2)
    return walk, fallback
end

function Pathfinder:GetActivePath(mapID, px, py, stop)
    if not stop or type(stop.x) ~= "number" or type(stop.y) ~= "number" then return nil end
    local tx, ty = stop.routeX or stop.x, stop.routeY or stop.y
    local key = tostring(stop.id or "") .. ":" .. CacheKey(mapID, px, py, tx, ty)
    local cached = self.activePath
    if cached and cached.key == key then
        return cached.path
    end
    if cached and cached.path and not cached.path.fallback and cached.stopID == stop.id then
        -- Reuse while the player stays near the previous path.
        local pts = cached.path.points
        local near = false
        if pts then
            for i = 1, #pts do
                local d = ZC.Router and ZC.Router:DistanceYards(mapID, px, py, pts[i].x, pts[i].y) or 0
                if d <= self.OFFPATH_YARDS then near = true; break end
            end
        end
        if near and cached.tx == tx and cached.ty == ty then
            return cached.path
        end
    end
    local path = self:FindPath(mapID, px, py, tx, ty)
    self.activePath = { key = key, path = path, stopID = stop.id, tx = tx, ty = ty }
    return path
end

function Pathfinder:PickObjectiveEntry(mapID, fromX, fromY, stop)
    if not stop then return stop and stop.x, stop and stop.y end
    local pts = stop.areaPoints
    if type(pts) ~= "table" or #pts < 2 or not self:HasNavData() then
        return stop.x, stop.y
    end
    local bestX, bestY, bestCost = stop.x, stop.y, huge
    local limit = min(#pts, 8)
    for i = 1, limit do
        local p = pts[i]
        if type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number" then
            local cost = self:TravelCost(mapID, fromX, fromY, p[1], p[2], { useBudget = true })
            if cost < bestCost then
                bestCost, bestX, bestY = cost, p[1], p[2]
            end
        end
    end
    return bestX, bestY
end

-- Exposed for tests: decode helpers and mock geometry.
Pathfinder._DecodeDirectedGrid = DecodeDirectedGrid
Pathfinder._DecodeRoadCells = DecodeRoadCells
Pathfinder._DecodeBase64 = DecodeBase64
Pathfinder._SearchGrid = SearchGrid
