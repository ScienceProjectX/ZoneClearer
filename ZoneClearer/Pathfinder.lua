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

-- Nearby roads only nudge the direct route. A stronger pull would leave the
-- direct line for a road that is not actually on the way.
Pathfinder.OFFROAD = 1.45
-- Water costs 2.5 times land, so the trail goes around unless the way around
-- is more than about 2.5 times longer.
Pathfinder.SWIM = 2.5
Pathfinder.TILE = 1600 / 3
Pathfinder.SNAP = 6
Pathfinder.OFFPATH_YARDS = 38
Pathfinder.PAIR_BUDGET = 12
-- Long open-zone trips need more than the old 18000-node cap. The live search
-- still spends only a short slice each frame.
Pathfinder.MAX_EXPAND = 70000
Pathfinder.ROAD_SNAP_YARDS = 36
Pathfinder.ROAD_SNAP_FAR = 80
Pathfinder.ROAD_DETOUR = 1.18
Pathfinder.ROAD_MIN_YARDS = 70
Pathfinder.ROAD_ALIGN = 0.62
Pathfinder.CLEAR_YARDS = 16
Pathfinder.SLOPE_FREE = 0.22
Pathfinder.SLOPE_STEEP = 0.85
Pathfinder.COARSE = 4
Pathfinder.FRAME_MS = 2.4
Pathfinder.FRAME_NODES = 80
Pathfinder.REPATH_COOLDOWN = 1.5
Pathfinder.DECODE_CLUSTER_CAP = 320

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
    self.costQueue = {}
    self.costQueueHead = 1
    self.costQueued = {}
    self.costCacheN = 0
    self.job = nil
    self.active = nil
    self._activeReq = nil
    self._pumpCo = nil
end

function Pathfinder:ClearMockGrid()
    self.mock = nil
    self.clusterCache = {}
    self.pathCache = {}
    self.costCache = {}
    self.costCacheN = 0
    self.costQueue = {}
    self.costQueueHead = 1
    self.costQueued = {}
    self.job = nil
    self.active = nil
    self._activeReq = nil
    self._pumpCo = nil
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

local function MockWater(mock, gx, gy)
    local water = mock.water
    if type(water) ~= "table" then return false end
    return water[MockIndex(mock, gx, gy)] or water[gx .. "," .. gy] or false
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
        floors = {},
    }
    self.states[continent] = st
    return st
end

function Pathfinder:DropDecodedContinent(continent)
    local st = self.states and self.states[continent]
    if not st then return end
    st.val, st.moves, st.road, st.floors, st.clear = {}, {}, {}, {}, {}
    st.decoded, st.decodedN = {}, 0
end

function Pathfinder:SetActiveContinent(continent)
    if not continent then return end
    if self.activeContinent and self.activeContinent ~= continent then
        self:DropDecodedContinent(self.activeContinent)
        self.pathCache = {}
        self.costCache = {}
        self.costCacheN = 0
        self.costQueue = {}
        self.costQueueHead = 1
        self.costQueued = {}
        self.job = nil
        self.active = nil
    end
    self.activeContinent = continent
end

local ClockMs

local function SliceOver()
    local deadline = Pathfinder._sliceDeadline
    return deadline and coroutine.running() and ClockMs() >= deadline
end

local function MaybeYield()
    if SliceOver() then coroutine.yield() end
end

local function DecodeCluster(self, st, k)
    if st.val[k] ~= nil then return st.val[k] end
    -- Keep only the active continent's decoded grids in the Lua heap.
    if self.activeContinent and st.continent ~= self.activeContinent then
        return false
    end
    -- A cold cluster decode is the expensive part of a search. Start it on a
    -- fresh frame instead of stacking several decodes into one hitch.
    if SliceOver() then coroutine.yield() end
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
    if ZC.Floors and ZC.Floors.Decode then
        local ok, info = pcall(ZC.Floors.Decode, st, k, val, UnpackField)
        st.floors[k] = ok and info or false
    end
    st.decoded = st.decoded or {}
    st.decodedN = (st.decodedN or 0) + 1
    st.decoded[st.decodedN] = k
    local cap = self.DECODE_CLUSTER_CAP or 48
    -- Keep decoded ground for the current search. Evicting it makes the next
    -- step decode the same cluster again and hitch.
    if st.decodedN > cap and not self.job and not self.pendingActive then
        local drop = st.decoded[1]
        table.remove(st.decoded, 1)
        st.decodedN = st.decodedN - 1
        if drop ~= k then
            st.val[drop] = nil
            st.moves[drop] = nil
            st.road[drop] = nil
            st.floors[drop] = nil
            st.clear = {}
        end
    end
    -- A cold decode can use the whole frame slice. Leave the rest of the
    -- search for later frames instead of stacking A* on top of the decode.
    if SliceOver() then coroutine.yield() end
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

-- A walkable cell with no outgoing or incoming base link is a dead island.
-- Orgrimmar's Thatog cell is one: fine A* cannot enter it, and the coarse
-- fallback then quantizes the route onto the eastern cliff.
local function CellLinked(self, st, gx, gy)
    local v, _, lc, moves = CellValue(self, st, gx, gy)
    if v == 0 then return false end
    if moves and (moves[lc + 1] or 0) ~= 0 then return true end
    for d = 0, 7 do
        local nx, ny = gx - DX[d], gy - DY[d]
        local nv, _, nlc, nmoves = CellValue(self, st, nx, ny)
        if nv ~= 0 and nmoves then
            local bits = nmoves[nlc + 1] or 0
            if floor(bits / DIRBIT[d]) % 2 == 1 then return true end
        end
    end
    return false
end

-- Linked cells near an endpoint, nearest first. A walkable city cell can have
-- no directed links (Thatog in Orgrimmar). The nearest linked neighbour may sit
-- on the canyon face and be unreachable from the Valley of Strength road, so
-- callers try later candidates instead of falling back to an undirected cut.
local function LinkedCandidates(self, st, gx, gy, radius)
    local out = {}
    radius = radius or self.SNAP or 6
    if CellLinked(self, st, gx, gy) then
        out[1] = { x = gx, y = gy, d = 0 }
    end
    for r = 1, radius do
        for dx = -r, r do
            for dy = -r, r do
                if abs(dx) == r or abs(dy) == r then
                    local nx, ny = gx + dx, gy + dy
                    if CellLinked(self, st, nx, ny) then
                        out[#out + 1] = { x = nx, y = ny, d = dx * dx + dy * dy }
                    end
                end
            end
        end
    end
    table.sort(out, function(a, b)
        if a.d ~= b.d then return a.d < b.d end
        if a.x ~= b.x then return a.x < b.x end
        return a.y < b.y
    end)
    return out
end

local function SnapCell(self, st, gx, gy)
    local cands = LinkedCandidates(self, st, gx, gy, self.SNAP)
    if cands[1] then return cands[1].x, cands[1].y, cands end
    if CellValue(self, st, gx, gy) ~= 0 then return gx, gy, cands end
    for r = 1, self.SNAP do
        for dx = -r, r do
            for dy = -r, r do
                if abs(dx) == r or abs(dy) == r then
                    local nx, ny = gx + dx, gy + dy
                    if CellValue(self, st, nx, ny) ~= 0 then
                        return nx, ny, cands
                    end
                end
            end
        end
    end
    return nil, nil, cands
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

local function CellHeight(self, st, gx, gy)
    if gx < 0 or gy < 0 or gx >= st.GX or gy >= st.GY then return nil end
    local C = st.C
    local k = floor(gx / C) * st.ny + floor(gy / C)
    DecodeCluster(self, st, k)
    local info = st.floors[k]
    if not info or not ZC.Floors then return nil end
    local lc = (gx % C) * C + (gy % C)
    return ZC.Floors.Height(info, lc, 0)
end

local function SlopeGrade(self, st, x0, y0, x1, y1, dist)
    local z0 = CellHeight(self, st, x0, y0)
    local z1 = CellHeight(self, st, x1, y1)
    if not z0 or not z1 or not dist or dist <= 0 then return 0 end
    local rise = abs(z1 - z0)
    -- A one-cell height jump this large is a bad sample or a cliff the mesh
    -- should already have blocked. Do not let it invent a slope cost.
    if rise > 18 then return 0 end
    return rise / dist
end

-- Extra cost for walking close to water, a cliff, or a steep face, so the
-- line sits a short way off the edge instead of clipping it.
local function ClearanceFactor(self, st, gx, gy)
    local cached = st.clear
    if not cached then
        cached = {}
        st.clear = cached
    end
    local key = gx * 4096 + gy
    local hit = cached[key]
    if hit then return hit end
    local radius = max(1, floor((self.CLEAR_YARDS or 16) / (st.cs or 8) + 0.5))
    local near = false
    for dx = -radius, radius do
        for dy = -radius, radius do
            if dx ~= 0 or dy ~= 0 then
                local nx, ny = gx + dx, gy + dy
                local v = CellValue(self, st, nx, ny)
                if v == 0 or v == 2 then
                    near = true
                    break
                end
                local grade = SlopeGrade(self, st, gx, gy, nx, ny, sqrt(dx * dx + dy * dy) * st.cs)
                if grade >= (self.SLOPE_STEEP or 0.85) then
                    near = true
                    break
                end
            end
        end
        if near then break end
    end
    local factor = near and 1.12 or 1
    cached[key] = factor
    return factor
end

local function TerrainFactor(self, st, x0, y0, x1, y1, dist, cov)
    if not ZC.Floors then
        local factor = 1 + ((self.OFFROAD or 1.15) - 1) * (1 - (cov or 0))
        local a = CellValue(self, st, x0, y0)
        local b = CellValue(self, st, x1, y1)
        if a == 2 or b == 2 then factor = factor * (self.SWIM or 2.5) end
        return factor
    end
    local factor = 1 + ((self.OFFROAD or 1.15) - 1) * (1 - (cov or 0))
    local a = CellValue(self, st, x0, y0)
    local b = CellValue(self, st, x1, y1)
    if a == 2 or b == 2 then
        factor = factor * (self.SWIM or 2.5)
    end
    local grade = SlopeGrade(self, st, x0, y0, x1, y1, dist)
    local free = self.SLOPE_FREE or 0.22
    if grade > free then
        factor = factor * (1 + (grade - free) * 8)
    end
    factor = factor * ClearanceFactor(self, st, x1, y1)
    return factor
end

---------------------------------------------------------------------------
-- Fast A*: reused heap arrays, integer keys, generation stamps, no inner alloc.
---------------------------------------------------------------------------
local profileStop = debugprofilestop
ClockMs = function()
    if profileStop then return profileStop() end
    return os.clock() * 1000
end

local function Now()
    if type(GetTime) == "function" then
        local ok, t = pcall(GetTime)
        if ok and type(t) == "number" then return t end
    end
    return os.clock()
end

local scratch = {
    heapF = {},
    heapK = {},
    heapN = 0,
    gScore = {},
    gGen = {},
    came = {},
    cGen = {},
    closed = {},
    clGen = {},
    gen = 0,
}

local function ScratchReset()
    scratch.gen = scratch.gen + 1
    if scratch.gen > 1000000000 then
        scratch.gScore, scratch.gGen = {}, {}
        scratch.came, scratch.cGen = {}, {}
        scratch.closed, scratch.clGen = {}, {}
        scratch.gen = 1
    end
    scratch.heapN = 0
end

local function HeapPush(key, f)
    local n = scratch.heapN + 1
    local heapF, heapK = scratch.heapF, scratch.heapK
    heapF[n], heapK[n] = f, key
    scratch.heapN = n
    local i = n
    while i > 1 do
        local p = floor(i / 2)
        if heapF[p] <= f then break end
        heapF[i], heapK[i] = heapF[p], heapK[p]
        i = p
    end
    heapF[i], heapK[i] = f, key
end

local function HeapPop()
    local n = scratch.heapN
    if n == 0 then return nil end
    local heapF, heapK = scratch.heapF, scratch.heapK
    local rootK, rootF = heapK[1], heapF[1]
    local lastF, lastK = heapF[n], heapK[n]
    heapF[n], heapK[n] = nil, nil
    n = n - 1
    scratch.heapN = n
    if n == 0 then return rootK, rootF end
    local i = 1
    while true do
        local l = i * 2
        if l > n then break end
        local r = l + 1
        local s = l
        if r <= n and heapF[r] < heapF[l] then s = r end
        if heapF[s] >= lastF then break end
        heapF[i], heapK[i] = heapF[s], heapK[s]
        i = s
    end
    heapF[i], heapK[i] = lastF, lastK
    return rootK, rootF
end

local LAYER_SPAN = 16777216

local function KeyOf(x, y, layer)
    return (layer or 0) * LAYER_SPAN + x * 4096 + y
end

local function KeyLayer(key)
    return floor(key / LAYER_SPAN)
end

local function KeyX(key)
    return floor((key % LAYER_SPAN) / 4096)
end

local function KeyY(key)
    return key % 4096
end

local function Octile(ax, ay, bx, by, cellYards)
    local dx, dy = abs(bx - ax), abs(by - ay)
    if dx < dy then dx, dy = dy, dx end
    return (dx + 0.41421356237 * dy) * cellYards
end

local function BeginSearch(opts)
    ScratchReset()
    local sx, sy, gx, gy = opts.sx, opts.sy, opts.gx, opts.gy
    local walkable = opts.walkable
    local standable = opts.standable or function(x, y) return walkable(x, y) end
    if not standable(sx, sy, opts.sl or 0) or not standable(gx, gy, opts.gl or 0) then
        return nil
    end
    local startKey, goalKey = KeyOf(sx, sy, opts.sl or 0), KeyOf(gx, gy, opts.gl or 0)
    local gen = scratch.gen
    scratch.gScore[startKey] = 0
    scratch.gGen[startKey] = gen
    HeapPush(startKey, Octile(sx, sy, gx, gy, opts.cellYards or 8))
    return {
        opts = opts,
        sx = sx, sy = sy, gx = gx, gy = gy,
        startKey = startKey,
        goalKey = goalKey,
        gen = gen,
        expand = 0,
        maxExpand = opts.maxExpand or Pathfinder.MAX_EXPAND,
        cellYards = opts.cellYards or 8,
        status = "running",
    }
end

local function ReconstructKeys(goalKey, gen)
    local cells = {}
    local key = goalKey
    local guard = 0
    while key do
        guard = guard + 1
        if guard > 200000 then break end
        cells[#cells + 1] = { x = KeyX(key), y = KeyY(key), layer = KeyLayer(key) }
        if scratch.cGen[key] ~= gen then break end
        key = scratch.came[key]
    end
    local out = {}
    for i = #cells, 1, -1 do
        out[#out + 1] = cells[i]
    end
    return out
end

local cellCK, cellVal, cellMoves, cellRoad, cellST
local function FastWorldCell(self, st, x, y)
    if x < 0 or y < 0 or x >= st.GX or y >= st.GY then return 0, nil, 0, nil end
    local C = st.C
    local k = floor(x / C) * st.ny + floor(y / C)
    if k ~= cellCK or st ~= cellST then
        local val = st.val[k]
        if val == nil then val = DecodeCluster(self, st, k) end
        cellCK, cellST = k, st
        cellVal, cellMoves, cellRoad = val, st.moves[k], st.road[k]
    end
    local val = cellVal
    if not val then return 0, nil, 0, nil end
    local lc = (x % C) * C + (y % C)
    return val[lc + 1] or 0, cellMoves, lc, cellRoad
end

local function StepSearch(job, nodeBudget, deadlineMs)
    if not job or job.status ~= "running" then
        return job and job.status or "fail"
    end
    local opts = job.opts
    local walkable, roadAt, stepOpen, waterAt = opts.walkable, opts.roadAt, opts.stepOpen, opts.waterAt
    local st, pf = opts.st, opts.pf
    local gx, gy = job.gx, job.gy
    local cellYards = job.cellYards
    local gen = job.gen
    local gScore, gGen = scratch.gScore, scratch.gGen
    local came, cGen = scratch.came, scratch.cGen
    local closed, clGen = scratch.closed, scratch.clGen
    local expanded = 0
    local useClock = deadlineMs ~= nil
    local offroad = Pathfinder.OFFROAD
    local swim = Pathfinder.SWIM
    while scratch.heapN > 0 do
        if expanded >= nodeBudget then
            return "running"
        end
        if useClock and ClockMs() >= deadlineMs then
            return "running"
        end
        local curKey = HeapPop()
        if clGen[curKey] ~= gen then
            closed[curKey] = true
            clGen[curKey] = gen
            if curKey == job.goalKey then
                job.cells = ReconstructKeys(job.goalKey, gen)
                job.cost = gScore[job.goalKey]
                job.status = "done"
                return "done"
            end
            job.expand = (job.expand or 0) + 1
            expanded = expanded + 1
            if job.expand > job.maxExpand then
                job.status = "fail"
                return "fail"
            end
            -- One expansion can decode ground. Stop this step if the frame
            -- budget is already gone, and finish the search on a later frame.
            if useClock and ClockMs() >= deadlineMs then
                return "running"
            end
            local cx, cy = KeyX(curKey), KeyY(curKey)
            local clayer = KeyLayer(curKey)
            local gCur = gScore[curKey]
            if st then
                local a, moves, lc, road = FastWorldCell(pf, st, cx, cy)
                if (a ~= 0 or clayer > 0) and moves then
                    local bits = (clayer == 0 and moves[lc + 1]) or 0
                    local covA = (road and road[lc]) or 0
                    for d = 0, 7 do
                        local dir = d
                        if clayer == 0 and floor(bits / DIRBIT[dir]) % 2 == 1 then
                            local nx, ny = cx + DX[d], cy + DY[d]
                            local b, _, lcB, roadB = FastWorldCell(pf, st, nx, ny)
                            if b ~= 0 then
                                local nk = KeyOf(nx, ny, 0)
                                if clGen[nk] ~= gen then
                                    local dist = ((DX[d] ~= 0 and DY[d] ~= 0) and 1.41421356237 or 1) * cellYards
                                    local cov = (covA + ((roadB and roadB[lcB]) or 0)) / 2
                                    local step = dist * TerrainFactor(pf, st, cx, cy, nx, ny, dist, cov)
                                    local tentative = gCur + step
                                    if gGen[nk] ~= gen or tentative < gScore[nk] then
                                        came[nk] = curKey
                                        cGen[nk] = gen
                                        gScore[nk] = tentative
                                        gGen[nk] = gen
                                        HeapPush(nk, tentative + Octile(nx, ny, gx, gy, cellYards))
                                    end
                                end
                            end
                        end
                    end
                    if opts.layered and ZC.Floors and lc then
                        local info = st.floors[floor(cx / st.C) * st.ny + floor(cy / st.C)]
                        local links = info and ZC.Floors.Links(info, lc, clayer, st.C)
                        for li = 1, links and #links or 0 do
                            local link = links[li]
                            local nx, ny = cx + link.dx, cy + link.dy
                            local nlayer = link.layer or 0
                            if opts.standable and opts.standable(nx, ny, nlayer) then
                                local nk = KeyOf(nx, ny, nlayer)
                                if clGen[nk] ~= gen then
                                    local dist = ((link.dx ~= 0 and link.dy ~= 0) and 1.41421356237 or 1) * cellYards
                                    if link.dx == 0 and link.dy == 0 then dist = cellYards end
                                    local step = dist + (link.cost or 0)
                                    -- A floor link that stays on the ground still prefers the road.
                                    if clayer == 0 and nlayer == 0 then
                                        local _, _, _, roadB = FastWorldCell(pf, st, nx, ny)
                                        local cov = (covA + ((roadB and roadB[(nx % st.C) * st.C + (ny % st.C)]) or 0)) / 2
                                        step = step * TerrainFactor(pf, st, cx, cy, nx, ny, dist, cov)
                                    end
                                    local tentative = gCur + step
                                    if gGen[nk] ~= gen or tentative < gScore[nk] then
                                        came[nk] = curKey
                                        cGen[nk] = gen
                                        gScore[nk] = tentative
                                        gGen[nk] = gen
                                        HeapPush(nk, tentative + Octile(nx, ny, gx, gy, cellYards))
                                    end
                                end
                            end
                        end
                    end
                end
            else
                for d = 0, 7 do
                    local nx, ny = cx + DX[d], cy + DY[d]
                    if walkable(nx, ny) and (not stepOpen or stepOpen(cx, cy, DX[d], DY[d])) then
                        local nk = KeyOf(nx, ny)
                        if clGen[nk] ~= gen then
                            local dist = ((DX[d] ~= 0 and DY[d] ~= 0) and 1.41421356237 or 1) * cellYards
                            local cov = ((roadAt(cx, cy) or 0) + (roadAt(nx, ny) or 0)) / 2
                            local step
                            if st and pf then
                                step = dist * TerrainFactor(pf, st, cx, cy, nx, ny, dist, cov)
                            else
                                local factor = 1 + (offroad - 1) * (1 - cov)
                                step = dist * factor
                                if waterAt and (waterAt(cx, cy) or waterAt(nx, ny)) then
                                    step = step * swim
                                end
                            end
                            local tentative = gCur + step
                            if gGen[nk] ~= gen or tentative < gScore[nk] then
                                came[nk] = curKey
                                cGen[nk] = gen
                                gScore[nk] = tentative
                                gGen[nk] = gen
                                HeapPush(nk, tentative + Octile(nx, ny, gx, gy, cellYards))
                            end
                        end
                    end
                end
            end
        end
    end
    job.status = "fail"
    return "fail"
end

local function SearchGrid(opts)
    local job = BeginSearch(opts)
    Pathfinder.searchHitLimit = false
    if not job then return nil end
    while true do
        -- A road snap search must pause with the rest of the frame budget.
        local deadline = Pathfinder._sliceDeadline
        local status = StepSearch(job, deadline and 80 or 1000000, deadline)
        if status == "done" then return job.cells, job.cost end
        if status == "running" then
            if deadline and coroutine.running() then coroutine.yield() end
        else
            Pathfinder.searchHitLimit = (job.expand or 0) >= (job.maxExpand or 0)
            return nil
        end
    end
end

---------------------------------------------------------------------------
-- Line of sight / string pulling
---------------------------------------------------------------------------
function Pathfinder:LineClear(walkable, x0, y0, x1, y1, roadAt, keepRoad, layerAt, layer, safeAt)
    local dx, dy = x1 - x0, y1 - y0
    local steps = max(abs(dx), abs(dy))
    if steps <= 1 then return walkable(x1, y1) end
    for i = 1, steps - 1 do
        local x = floor(x0 + dx * i / steps + 0.5)
        local y = floor(y0 + dy * i / steps + 0.5)
        if not walkable(x, y) then return false end
        -- A road route must not be pulled onto open ground beside the road.
        if keepRoad and roadAt and (roadAt(x, y) or 0) < 0.15 then return false end
        -- A straight pull must stay on the same floor. Stairs, lifts, and cave
        -- mouths are turns the walking line has to keep.
        if layerAt and layer ~= nil and layerAt(x, y) ~= layer then return false end
        -- Do not pull a land route through water or across a steep face.
        if safeAt and not safeAt(x, y) then return false end
    end
    return true
end

local function SegmentKeepsRoad(cells, i, j, roadAt)
    if not roadAt or j <= i then return false end
    local hits, n = 0, 0
    for k = i, j do
        n = n + 1
        if (roadAt(cells[k].x, cells[k].y) or 0) >= 0.20 then hits = hits + 1 end
    end
    return n > 0 and (hits / n) >= 0.45
end

function Pathfinder:SmoothCells(cells, walkable, roadAt, safeAt)
    if type(cells) ~= "table" or #cells <= 2 then return cells end
    local out = { cells[1] }
    local i = 1
    while i < #cells do
        MaybeYield()
        local best = i + 1
        local layer = cells[i].layer or 0
        for j = #cells, i + 2, -1 do
            MaybeYield()
            local same = true
            for k = i, j do
                if (cells[k].layer or 0) ~= layer then same = false break end
            end
            if same then
                local keepRoad = SegmentKeepsRoad(cells, i, j, roadAt)
                -- Road stretches keep their own cells so the drawn line follows the curve.
                if keepRoad then
                    best = i + 1
                    break
                end
                if self:LineClear(walkable, cells[i].x, cells[i].y, cells[j].x, cells[j].y, roadAt, keepRoad, nil, nil, safeAt) then
                    best = j
                    break
                end
            end
        end
        out[#out + 1] = cells[best]
        i = best
    end
    return out
end

-- Round corners on open ground. A rounded corner is kept only when every
-- sample stays on safe ground. Road cells stay on the road contour.
local function CurveCells(cells, safeAt, roadAt)
    if type(cells) ~= "table" or #cells < 3 then return cells end
    local out = { cells[1] }
    for i = 2, #cells - 1 do
        local prev, cur, nxt = cells[i - 1], cells[i], cells[i + 1]
        local onRoad = roadAt and (roadAt(cur.x, cur.y) or 0) >= 0.20
        if onRoad or (cur.layer or 0) ~= (prev.layer or 0) or (cur.layer or 0) ~= (nxt.layer or 0) then
            out[#out + 1] = cur
        else
            local ax = floor(prev.x * 0.25 + cur.x * 0.75 + 0.5)
            local ay = floor(prev.y * 0.25 + cur.y * 0.75 + 0.5)
            local bx = floor(cur.x * 0.75 + nxt.x * 0.25 + 0.5)
            local by = floor(cur.y * 0.75 + nxt.y * 0.25 + 0.5)
            local ok = true
            if safeAt then
                ok = safeAt(ax, ay) and safeAt(bx, by) and safeAt(cur.x, cur.y)
            end
            if ok then
                out[#out + 1] = { x = ax, y = ay, layer = cur.layer }
                out[#out + 1] = { x = bx, y = by, layer = cur.layer }
            else
                out[#out + 1] = cur
            end
        end
    end
    out[#out + 1] = cells[#cells]
    return out
end

---------------------------------------------------------------------------
-- Public path queries
---------------------------------------------------------------------------
local function StraightPath(mapID, x1, y1, x2, y2, reason)
    local yards = 0
    if ZC.Router and ZC.Router.DistanceYards then
        yards = ZC.Router:DistanceYards(mapID, x1, y1, x2, y2)
    else
        local dx, dy = (x2 - x1) * 35, (y2 - y1) * 23.33
        yards = sqrt(dx * dx + dy * dy)
    end
    Pathfinder.lastFallbackReason = reason or "straight-line fallback"
    return {
        mapID = mapID,
        points = { { x = x1, y = y1 }, { x = x2, y = y2 } },
        walkYards = yards,
        costYards = yards,
        fallback = true,
        fallbackReason = Pathfinder.lastFallbackReason,
    }
end

local function CacheKey(mapID, x1, y1, x2, y2)
    local floor = Pathfinder.knownFloor and Pathfinder.knownFloor.layer or "-"
    local height = Pathfinder.goalHeight or "-"
    return string.format("%s:%.2f:%.2f:%.2f:%.2f:%s:%s", tostring(mapID), x1, y1, x2, y2, tostring(floor), tostring(height))
end

-- Walking a few yards must not throw away every stop-to-stop cost. Snap the
-- query to about 20 yards so a moving player still hits the cache.
Pathfinder.COST_SNAP_YARDS = 20

local function SnapCostCoord(mapID, x, y)
    local sx, sy = 35.0, 23.33
    if ZC.Router and ZC.Router.GetMapScale then
        sx, sy = ZC.Router:GetMapScale(mapID)
    end
    local snap = Pathfinder.COST_SNAP_YARDS or 20
    if sx < 1 then sx = 1 end
    if sy < 1 then sy = 1 end
    local qx = math.floor((x * sx) / snap + 0.5) * snap / sx
    local qy = math.floor((y * sy) / snap + 0.5) * snap / sy
    return qx, qy
end

local function CostCacheKey(mapID, x1, y1, x2, y2)
    local qx1, qy1 = SnapCostCoord(mapID, x1, y1)
    local qx2, qy2 = SnapCostCoord(mapID, x2, y2)
    return CacheKey(mapID, qx1, qy1, qx2, qy2)
end

local function EstimateYards(mapID, x1, y1, x2, y2)
    if ZC.Router and ZC.Router.DistanceYards then
        return ZC.Router:DistanceYards(mapID, x1, y1, x2, y2)
    end
    local dx, dy = (x2 - x1) * 35, (y2 - y1) * 23.33
    return sqrt(dx * dx + dy * dy)
end

local function CopyPointsInto(dst, src)
    local n = src and #src or 0
    for i = 1, n do
        local p = dst[i]
        if not p then
            p = { x = src[i].x, y = src[i].y }
            dst[i] = p
        else
            p.x, p.y = src[i].x, src[i].y
        end
    end
    for i = n + 1, #dst do dst[i] = nil end
    return dst
end

function Pathfinder:ClosestOnPath(mapID, px, py, points)
    if type(points) ~= "table" or #points == 0 then
        return huge, 1, px, py, 0
    end
    if #points == 1 then
        local d = EstimateYards(mapID, px, py, points[1].x, points[1].y)
        return d, 1, points[1].x, points[1].y, 0
    end
    local bestD, bestI, bestX, bestY = huge, 1, points[1].x, points[1].y
    local prefix = 0
    local bestPrefix = 0
    local sx, sy = 35.0, 23.33
    if ZC.Router and ZC.Router.GetMapScale then
        sx, sy = ZC.Router:GetMapScale(mapID)
    end
    for i = 1, #points - 1 do
        local ax, ay = points[i].x, points[i].y
        local bx, by = points[i + 1].x, points[i + 1].y
        local abx, aby = (bx - ax) * sx, (by - ay) * sy
        local apx, apy = (px - ax) * sx, (py - ay) * sy
        local ab2 = abx * abx + aby * aby
        local t = 0
        if ab2 > 1e-8 then
            t = (apx * abx + apy * aby) / ab2
            if t < 0 then t = 0 elseif t > 1 then t = 1 end
        end
        local cx = ax + (bx - ax) * t
        local cy = ay + (by - ay) * t
        local dx, dy = (px - cx) * sx, (py - cy) * sy
        local d = sqrt(dx * dx + dy * dy)
        local seg = sqrt(ab2)
        if d < bestD then
            bestD, bestI, bestX, bestY = d, i, cx, cy
            bestPrefix = prefix + seg * t
        end
        prefix = prefix + seg
    end
    local remain = prefix - bestPrefix
    if remain < 0 then remain = 0 end
    return bestD, bestI, bestX, bestY, remain
end

function Pathfinder:TrimPath(path, mapID, px, py)
    if not path or type(path.points) ~= "table" or #path.points == 0 then return path end
    local dist, idx, cx, cy, remain = self:ClosestOnPath(mapID, px, py, path.points)
    path.offPathYards = dist
    path.remainYards = remain
    local trimmed = path._trim
    if not trimmed then
        trimmed = { mapID = path.mapID, points = {}, fallback = path.fallback, continent = path.continent }
        path._trim = trimmed
    end
    trimmed.mapID = path.mapID
    trimmed.fallback = path.fallback
    trimmed.walkYards = remain
    trimmed.costYards = path.costYards
    trimmed.offPathYards = dist
    local pts = trimmed.points
    local n = 0
    n = n + 1
    local p = pts[n]
    if not p then p = {}; pts[n] = p end
    p.x, p.y = px, py
    -- Keep the closest point when it is not already the player cell.
    if abs((cx or px) - px) > 0.001 or abs((cy or py) - py) > 0.001 then
        n = n + 1
        p = pts[n]
        if not p then p = {}; pts[n] = p end
        p.x, p.y = cx, cy
    end
    for i = idx + 1, #path.points do
        n = n + 1
        p = pts[n]
        if not p then p = {}; pts[n] = p end
        p.x, p.y = path.points[i].x, path.points[i].y
    end
    for i = n + 1, #pts do pts[i] = nil end
    return trimmed
end

local function BuildWorldAccessors(self, st)
    local function walkable(x, y)
        return CellValue(self, st, x, y) ~= 0
    end
    local function roadAt(x, y)
        return RoadCoverage(self, st, x, y)
    end
    local function waterAt(x, y)
        return CellValue(self, st, x, y) == 2
    end
    local function stepOpen(x, y, dx, dy)
        return StepOpen(self, st, x, y, dx, dy)
    end
    return walkable, roadAt, waterAt, stepOpen
end

local function PrepareWorldSearch(self, mapID, x1, y1, x2, y2)
    local c1, wx1, wy1 = MapToWorld(mapID, x1, y1)
    local c2, wx2, wy2 = MapToWorld(mapID, x2, y2)
    local continent = c1 or c2 or ContinentForMap(mapID)
    if not continent or not wx1 or not wy1 or not wx2 or not wy2 then
        return nil
    end
    self:SetActiveContinent(continent)
    local st = ClusterState(self, continent)
    if not st then return nil end
    local _, _, sgx, sgy = Locate(st, wx1, wy1)
    local _, _, ggx, ggy = Locate(st, wx2, wy2)
    if not sgx or not ggx then return nil end
    local startCands, goalCands
    sgx, sgy, startCands = SnapCell(self, st, sgx, sgy)
    ggx, ggy, goalCands = SnapCell(self, st, ggx, ggy)
    if not sgx or not ggx then return nil end
    -- A cave door can sit under a hill. Snap to a nearby cell that actually
    -- has the door's height, instead of the ground above it.
    if self.goalHeight and ZC.Floors then
        local best, bestD
        for r = 0, self.SNAP do
            for dx = -r, r do
                for dy = -r, r do
                    if r == 0 or abs(dx) == r or abs(dy) == r then
                        local nx, ny = ggx + dx, ggy + dy
                        local k = floor(nx / st.C) * st.ny + floor(ny / st.C)
                        DecodeCluster(self, st, k)
                        local info = st.floors[k]
                        local lc = (nx % st.C) * st.C + (ny % st.C)
                        local base = CellValue(self, st, nx, ny) ~= 0
                        local layer = info and ZC.Floors.LayerForHeight(info, lc, base, self.goalHeight)
                        if layer and (base or layer > 0) then
                            local d = dx * dx + dy * dy
                            if not bestD or d < bestD then
                                best, bestD = { x = nx, y = ny, layer = layer }, d
                            end
                        end
                    end
                end
            end
            if best then break end
        end
        if best then
            ggx, ggy = best.x, best.y
            goalCands = { { x = ggx, y = ggy } }
            self.goalLayer = best.layer
        end
    end
    local walkable, roadAt, waterAt, stepOpen = BuildWorldAccessors(self, st)
    local sl, gl, layered = 0, 0, false
    if ZC.Floors then
        local function cellInfo(gx, gy)
            local k = floor(gx / st.C) * st.ny + floor(gy / st.C)
            DecodeCluster(self, st, k)
            local lc = (gx % st.C) * st.C + (gy % st.C)
            return st.floors[k], lc, CellValue(self, st, gx, gy) ~= 0
        end
        local sInfo, sLc, sBase = cellInfo(sgx, sgy)
        local gInfo, gLc, gBase = cellInfo(ggx, ggy)
        local goalH = self.goalHeight
        local goalLayer = self.goalLayer or (goalH and ZC.Floors.LayerForHeight(gInfo, gLc, gBase, goalH))
        if goalLayer and goalLayer > 0 then gl = goalLayer end
        -- Player height from the client is not usable. Use the followed floor
        -- only when the walk so far has narrowed it to one surface.
        local known = self.knownFloor
        if known and known.mapID == mapID and known.layer then
            sl = known.layer
        end
        -- Stay on the ground unless the start or the stop is actually on
        -- another floor. A nearby cave or bridge should not pull an outdoor
        -- trail off the shoreline and onto another surface.
        layered = sl > 0 or gl > 0
        if layered and sl > 0 and not ZC.Floors.Node(sInfo, sLc, sl, st.C) and not (sl == 0 and sBase) then
            sl = 0
        end
    end
    local function standable(x, y, layer)
        layer = layer or 0
        if layer == 0 then return walkable(x, y) end
        local k = floor(x / st.C) * st.ny + floor(y / st.C)
        DecodeCluster(self, st, k)
        local info = st.floors[k]
        local lc = (x % st.C) * st.C + (y % st.C)
        return info and ZC.Floors.Node(info, lc, layer, st.C) ~= nil
    end
    return {
        mapID = mapID,
        x1 = x1, y1 = y1, x2 = x2, y2 = y2,
        continent = continent,
        st = st,
        walkable = walkable,
        roadAt = roadAt,
        waterAt = waterAt,
        stepOpen = stepOpen,
        standable = standable,
        layered = layered,
        sl = sl, gl = gl,
        sgx = sgx, sgy = sgy, ggx = ggx, ggy = ggy,
        startCands = startCands or {},
        goalCands = goalCands or {},
        startIndex = 1,
        goalIndex = 1,
    }
end

-- Directed search, retrying later linked snap cells when the nearest neighbour
-- is a cliff pocket the road cannot reach.
local function SearchDirectedSnapped(self, prep, sync)
    local starts = prep.startCands
    local goals = prep.goalCands
    if not starts or #starts == 0 then
        starts = { { x = prep.sgx, y = prep.sgy } }
    end
    if not goals or #goals == 0 then
        goals = { { x = prep.ggx, y = prep.ggy } }
    end
    local startLimit = min(#starts, 4)
    local goalLimit = min(#goals, 16)
    for si = 1, startLimit do
        local start = starts[si]
        for gi = 1, goalLimit do
            local goal = goals[gi]
            local cells, cost = SearchGrid({
                sx = start.x, sy = start.y, gx = goal.x, gy = goal.y,
                sl = prep.sl, gl = prep.gl,
                walkable = prep.walkable,
                standable = prep.standable,
                layered = prep.layered,
                roadAt = prep.roadAt,
                waterAt = prep.waterAt,
                stepOpen = prep.stepOpen,
                cellYards = prep.st.cs,
                maxExpand = prep.layered and 60000 or self.MAX_EXPAND,
                st = prep.st,
                pf = self,
            })
            if cells then
                prep.sgx, prep.sgy = start.x, start.y
                prep.ggx, prep.ggy = goal.x, goal.y
                prep.startIndex, prep.goalIndex = si, gi
                return cells, cost
            end
            if not sync then
                -- Live searches stay time-sliced; the caller retries the next
                -- candidate on a later Pump instead of burning the frame here.
                prep.startIndex, prep.goalIndex = si, gi
                return nil, nil, true
            end
        end
    end
    return nil
end

local function CellRoad(prep, x, y)
    return (prep.roadAt(x, y) or 0) >= 0.20
end

local function NearestRoadCell(prep, x, y, maxCells)
    local best, bestD
    for r = 0, maxCells do
        MaybeYield()
        for dx = -r, r do
            for dy = -r, r do
                if r == 0 or abs(dx) == r or abs(dy) == r then
                    local nx, ny = x + dx, y + dy
                    if prep.walkable(nx, ny) and CellRoad(prep, nx, ny) then
                        local d = dx * dx + dy * dy
                        if not bestD or d < bestD then
                            best, bestD = { x = nx, y = ny, layer = 0 }, d
                        end
                    end
                end
            end
        end
        if best then return best, sqrt(bestD) * prep.st.cs end
    end
    return nil, nil
end

local function RoadWalk(prep, sx, sy, gx, gy)
    local cells = SearchGrid({
        sx = sx, sy = sy, gx = gx, gy = gy,
        walkable = function(x, y)
            return prep.walkable(x, y) and CellRoad(prep, x, y)
        end,
        roadAt = prep.roadAt,
        cellYards = prep.st.cs,
        maxExpand = 8000,
    })
    return cells
end

local function StretchYards(cells, i, j, cs)
    local yards = 0
    for k = i + 1, j do
        local dx, dy = cells[k].x - cells[k - 1].x, cells[k].y - cells[k - 1].y
        yards = yards + sqrt(dx * dx + dy * dy) * cs
    end
    return yards
end

-- Where the direct route runs near a road heading the same way, replace that
-- stretch with the road itself. A road farther away, or one that bends off,
-- is left alone. Short touches are ignored so the line does not zig-zag.
function Pathfinder:SnapRoadStretches(cells, prep, safeAt)
    if type(cells) ~= "table" or #cells < 4 or not prep or not prep.roadAt then return cells end
    local cs = prep.st.cs
    local snapCells = max(2, floor((self.ROAD_SNAP_YARDS or 36) / cs + 0.5))
    local mark = {}
    for i = 1, #cells do
        MaybeYield()
        local c = cells[i]
        if (c.layer or 0) == 0 then
            local road, dist = NearestRoadCell(prep, c.x, c.y, snapCells)
            if road and dist and dist <= (self.ROAD_SNAP_YARDS or 36) then
                local i0 = max(1, i - 2)
                local i1 = min(#cells, i + 2)
                local px, py = cells[i1].x - cells[i0].x, cells[i1].y - cells[i0].y
                local roadB = NearestRoadCell(prep, cells[i1].x, cells[i1].y, snapCells)
                local rx, ry = 0, 0
                if roadB then rx, ry = roadB.x - road.x, roadB.y - road.y end
                local plen = sqrt(px * px + py * py)
                local rlen = sqrt(rx * rx + ry * ry)
                local align = 0
                if plen > 0 and rlen > 0 then
                    align = (px * rx + py * ry) / (plen * rlen)
                end
                if align >= (self.ROAD_ALIGN or 0.62) or CellRoad(prep, c.x, c.y) then
                    mark[i] = road
                end
            end
        end
    end
    local out = {}
    local i = 1
    while i <= #cells do
        if not mark[i] then
            out[#out + 1] = cells[i]
            i = i + 1
        else
            local j = i
            while j + 1 <= #cells and mark[j + 1] do j = j + 1 end
            MaybeYield()
            local stretch = StretchYards(cells, i, j, cs)
            local replaced = false
            if stretch >= (self.ROAD_MIN_YARDS or 70) and mark[i] and mark[j] then
                local roadCells = RoadWalk(prep, mark[i].x, mark[i].y, mark[j].x, mark[j].y)
                if roadCells and #roadCells >= 2 then
                    local roadYards = StretchYards(roadCells, 1, #roadCells, cs)
                    if roadYards <= stretch * (self.ROAD_DETOUR or 1.18) + (self.ROAD_SNAP_YARDS or 36) then
                        if i > 1 then
                            out[#out + 1] = cells[i]
                        end
                        for k = 1, #roadCells do
                            out[#out + 1] = roadCells[k]
                        end
                        replaced = true
                    end
                end
            end
            if not replaced then
                for k = i, j do out[#out + 1] = cells[k] end
            end
            i = j + 1
        end
    end
    if #out < 2 then return cells end
    return out
end

local function FinishWorldPath(prep, cells, cost)
    local self = Pathfinder
    local st = prep.st
    MaybeYield()
    local floorChanges = 0
    for i = 2, #cells do
        if (cells[i].layer or 0) ~= (cells[i - 1].layer or 0) then
            floorChanges = floorChanges + 1
        end
    end
    local swam = false
    for i = 1, #cells do
        if prep.waterAt and prep.waterAt(cells[i].x, cells[i].y) then swam = true break end
    end
    local safeAt = function(x, y)
        if not prep.walkable(x, y) then return false end
        if not swam and prep.waterAt and prep.waterAt(x, y) then return false end
        local grade = SlopeGrade(Pathfinder, st, x, y, x + 1, y, st.cs)
        if grade >= (Pathfinder.SLOPE_STEEP or 0.85) then return false end
        return true
    end
    MaybeYield()
    cells = Pathfinder:SnapRoadStretches(cells, prep, safeAt)
    MaybeYield()
    local smooth = self:SmoothCells(cells, prep.walkable, prep.roadAt, safeAt)
    MaybeYield()
    smooth = CurveCells(smooth, safeAt, prep.roadAt)
    MaybeYield()
    local points = { { x = prep.x1, y = prep.y1 } }
    for i = 1, #smooth do
        local wx = st.x0 + (smooth[i].x + 0.5) * st.cs
        local wy = st.y0 + (smooth[i].y + 0.5) * st.cs
        local mx, my = WorldToMap(prep.mapID, prep.continent, wx, wy)
        if mx and my then points[#points + 1] = { x = mx, y = my } end
    end
    points[#points + 1] = { x = prep.x2, y = prep.y2 }
    local walk = 0
    for i = 2, #cells do
        local dx, dy = cells[i].x - cells[i - 1].x, cells[i].y - cells[i - 1].y
        walk = walk + sqrt(dx * dx + dy * dy) * st.cs
    end
    if not cost then cost = walk end
    return {
        mapID = prep.mapID,
        points = points,
        walkYards = walk,
        costYards = cost,
        fallback = false,
        continent = prep.continent,
        floorChanges = floorChanges,
        cells = cells,
        layered = prep.layered and true or false,
        rawCount = #cells,
        smoothCount = #smooth,
    }
end

local function FinishMockPath(mock, mapID, x1, y1, x2, y2, cells, cost, walkable)
    local smooth = Pathfinder:SmoothCells(cells, walkable, function(x, y) return MockRoad(mock, x, y) end)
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
    return {
        mapID = mapID,
        points = points,
        cells = cells,
        smoothCells = smooth,
        walkYards = walk,
        costYards = cost or walk,
        fallback = false,
    }
end

local function SnapMock(walkable, sx, sy)
    if walkable(sx, sy) then return sx, sy end
    for r = 1, 4 do
        for dx = -r, r do
            for dy = -r, r do
                if walkable(sx + dx, sy + dy) then return sx + dx, sy + dy end
            end
        end
    end
    return sx, sy
end

function Pathfinder:FindPath(mapID, x1, y1, x2, y2, opts)
    opts = opts or {}
    if not mapID or type(x1) ~= "number" or type(y1) ~= "number" or type(x2) ~= "number" or type(y2) ~= "number" then
        return StraightPath(mapID, x1 or 0, y1 or 0, x2 or 0, y2 or 0)
    end
    self.pathCache = self.pathCache or {}
    local key = CacheKey(mapID, x1, y1, x2, y2)
    if not opts.ignoreCache and self.pathCache[key] and not self.pathCache[key].fallback then
        return self.pathCache[key]
    end
    if mapID == 1456 and not opts.mesaLocal and ZC.Mesas and ZC.Mesas.Rewrite then
        local raw = self:FindPath(mapID, x1, y1, x2, y2, { ignoreCache = true, mesaLocal = true })
        local fixed = ZC.Mesas:Rewrite(self, raw, x1, y1, x2, y2)
        if fixed and not fixed.fallback then self.pathCache[key] = fixed end
        return fixed
    end

    if self.mock and (not self.mock.mapID or self.mock.mapID == mapID) then
        local mock = self.mock
        local sx, sy = MapToMock(mock, x1, y1)
        local gx, gy = MapToMock(mock, x2, y2)
        local function walkable(x, y) return MockWalkable(mock, x, y) end
        sx, sy = SnapMock(walkable, sx, sy)
        local cells, cost = SearchGrid({
            sx = sx, sy = sy, gx = gx, gy = gy,
            walkable = walkable,
            roadAt = function(x, y) return MockRoad(mock, x, y) end,
            waterAt = function(x, y) return MockWater(mock, x, y) end,
            cellYards = mock.cellYards or 10,
            maxExpand = mock.maxExpand or 8000,
        })
        local result
        if not cells then
            result = StraightPath(mapID, x1, y1, x2, y2, "mock search found no walkable route")
        else
            result = FinishMockPath(mock, mapID, x1, y1, x2, y2, cells, cost, walkable)
        end
        if not result.fallback then self.pathCache[key] = result end
        return result
    end

    if not self:HasNavData() then
        return StraightPath(mapID, x1, y1, x2, y2, "nav data is not loaded")
    end

    self.goalHeight = opts.goalHeight or self:StopHeight(mapID, x2, y2)
    self.goalLayer = nil
    local prep = PrepareWorldSearch(self, mapID, x1, y1, x2, y2)
    if not prep then
        return StraightPath(mapID, x1, y1, x2, y2, "could not place the start or goal on the nav grid")
    end
    local cells, cost = SearchDirectedSnapped(self, prep, true)
    if not cells and self.searchHitLimit and not opts.mesaLocal then
        local saved = self.MAX_EXPAND
        self.MAX_EXPAND = saved * 3
        cells, cost = SearchDirectedSnapped(self, prep, true)
        self.MAX_EXPAND = saved
    end
    -- Directed links can isolate a walkable city cell. Only after every nearby
    -- linked snap fails, search the walkable grid. The coarse fallback samples
    -- every 4th cell and can leave the Valley of Strength road for the canyon.
    if not cells and not opts.mesaLocal then
        cells, cost = SearchGrid({
            sx = prep.sgx, sy = prep.sgy, gx = prep.ggx, gy = prep.ggy,
            sl = prep.sl, gl = prep.gl,
            walkable = prep.walkable,
            standable = prep.standable,
            layered = prep.layered,
            roadAt = prep.roadAt,
            waterAt = prep.waterAt,
            cellYards = prep.st.cs,
            maxExpand = prep.layered and 60000 or self.MAX_EXPAND,
            st = prep.st,
            pf = self,
        })
    end
    if not cells and opts.mesaLocal then
        return StraightPath(mapID, x1, y1, x2, y2, "mesa hop search found no route")
    end
    if not cells and not opts.mesaLocal and not (prep.layered and self.goalHeight) then
        local coarse = self.COARSE
        local function cwalk(x, y)
            return prep.walkable(x * coarse, y * coarse)
        end
        local ccells = SearchGrid({
            sx = floor(prep.sgx / coarse), sy = floor(prep.sgy / coarse),
            gx = floor(prep.ggx / coarse), gy = floor(prep.ggy / coarse),
            walkable = cwalk,
            roadAt = function(x, y) return prep.roadAt(x * coarse, y * coarse) end,
            waterAt = function(x, y) return prep.waterAt(x * coarse, y * coarse) end,
            cellYards = prep.st.cs * coarse,
            maxExpand = 12000,
        })
        if not ccells then
            return StraightPath(mapID, x1, y1, x2, y2, "nav search reached its limit without a route")
        end
        cells = {}
        for i = 1, #ccells do
            cells[i] = { x = ccells[i].x * coarse, y = ccells[i].y * coarse }
        end
        cost = nil
    end
    local result = FinishWorldPath(prep, cells, cost)
    result.roadShare = self:PathRoadShare(result)
    self.lastSearch = {
        expanded = self.lastSearch and self.lastSearch.expanded or 0,
        status = "done",
        fallback = false,
        layered = result.layered,
        roadShare = result.roadShare,
    }
    if not result.fallback then self.pathCache[key] = result end
    return result
end

function Pathfinder:PathRoadShare(path)
    if not path or type(path.cells) ~= "table" or #path.cells == 0 or not path.continent then return nil end
    local st = self.states and self.states[path.continent]
    if not st then return nil end
    local hits, n = 0, 0
    for i = 1, #path.cells do
        local c = path.cells[i]
        n = n + 1
        local k = floor(c.x / st.C) * st.ny + floor(c.y / st.C)
        local road = st.road[k]
        local lc = (c.x % st.C) * st.C + (c.y % st.C)
        if road and (road[lc] or 0) >= 0.20 then hits = hits + 1 end
    end
    if n == 0 then return nil end
    return hits / n
end

local function CostQueueLen(self)
    local q = self.costQueue
    if not q then return 0 end
    local head = self.costQueueHead or 1
    local n = #q - head + 1
    if n < 0 then return 0 end
    return n
end

local function DequeueCost(self)
    local q = self.costQueue
    if not q then return nil end
    local head = self.costQueueHead or 1
    local item = q[head]
    if not item then return nil end
    q[head] = nil
    head = head + 1
    if head > 32 and head > (#q / 2) then
        local compact = {}
        for i = head, #q do
            compact[#compact + 1] = q[i]
        end
        self.costQueue = compact
        head = 1
    end
    self.costQueueHead = head
    return item
end

function Pathfinder:QueueCost(mapID, x1, y1, x2, y2)
    self.costCache = self.costCache or {}
    self.costQueue = self.costQueue or {}
    self.costQueueHead = self.costQueueHead or 1
    self.costQueued = self.costQueued or {}
    local key = CostCacheKey(mapID, x1, y1, x2, y2)
    local cached = self.costCache[key]
    if cached and not cached.fallback then return end
    if cached and cached.fallback and cached.retryAt and Now() < cached.retryAt then return end
    if self.costQueued[key] then return end
    self.costQueued[key] = true
    local qx1, qy1 = SnapCostCoord(mapID, x1, y1)
    local qx2, qy2 = SnapCostCoord(mapID, x2, y2)
    self.costQueue[#self.costQueue + 1] = { mapID = mapID, x1 = qx1, y1 = qy1, x2 = qx2, y2 = qy2, key = key }
    self.costsPending = true
end

function Pathfinder:CostsReady()
    return not self.costsPending and not self.job and CostQueueLen(self) == 0
end

local COST_CACHE_CAP = 5000

local function CacheCost(self, key, path, euclid, keepPath)
    self.costCache = self.costCache or {}
    self.costQueued = self.costQueued or {}
    local cost = (path and path.costYards) or euclid
    local walk = (path and path.walkYards) or euclid
    local fallback = not path or path.fallback
    if self.costCache[key] == nil then
        self.costCacheN = (self.costCacheN or 0) + 1
    end
    if (self.costCacheN or 0) > COST_CACHE_CAP then
        self.costCache = {}
        self.pathCache = {}
        self.costCacheN = 1
    end
    self.costCache[key] = { cost = cost, walk = walk, fallback = fallback }
    -- Cost jobs only need the yard totals. Full waypoint lists stay for the
    -- active arrow path, which FindPath stores separately.
    if keepPath and path then
        self.pathCache = self.pathCache or {}
        self.pathCache[key] = path
    end
end

function Pathfinder:TravelCost(mapID, x1, y1, x2, y2, opts)
    opts = opts or {}
    self.costCache = self.costCache or {}
    local key = CostCacheKey(mapID, x1, y1, x2, y2)
    local cached = self.costCache[key]
    if cached and (not cached.fallback or (cached.retryAt and Now() < cached.retryAt)) then
        return cached.cost, cached.walk, cached.fallback
    end

    local euclid = EstimateYards(mapID, x1, y1, x2, y2)
    if not self:HasNavData() then
        return euclid, euclid, true
    end

    -- Unit tests on the tiny mock grid still resolve costs immediately.
    if self.mock or opts.sync then
        local qx1, qy1 = SnapCostCoord(mapID, x1, y1)
        local qx2, qy2 = SnapCostCoord(mapID, x2, y2)
        local path = self:FindPath(mapID, qx1, qy1, qx2, qy2)
        CacheCost(self, key, path, euclid, true)
        local c = self.costCache[key]
        return c.cost, c.walk, c.fallback
    end

    -- Live client: never run A* on the calling frame. Queue the pair and
    -- return a straight-line estimate until Pump fills the cache.
    self:QueueCost(mapID, x1, y1, x2, y2)
    return euclid, euclid, true
end

function Pathfinder:WalkYards(mapID, x1, y1, x2, y2)
    local active = self.active
    if active and active.path and active.mapID == mapID and active.tx and active.ty then
        if abs(active.tx - x2) < 0.05 and abs(active.ty - y2) < 0.05 then
            local trimmed = self:TrimPath(active.path, mapID, x1, y1)
            if trimmed and (trimmed.offPathYards or 0) <= self.OFFPATH_YARDS then
                return trimmed.walkYards or active.path.walkYards, active.path.fallback
            end
        end
    end
    local _, walk, fallback = self:TravelCost(mapID, x1, y1, x2, y2)
    return walk, fallback
end

function Pathfinder:DescribeCell(mapID, x, y)
    local continent, wx, wy = MapToWorld(mapID, x, y)
    if not continent or not wx then return nil end
    self:SetActiveContinent(continent)
    local st = ClusterState(self, continent)
    if not st then return nil end
    local k, lc, gx, gy = Locate(st, wx, wy)
    if not k then return nil end
    DecodeCluster(self, st, k)
    local info = st.floors[k]
    local base = (st.val[k] and st.val[k][lc + 1]) or 0
    local surfaces = ZC.Floors and ZC.Floors.Surfaces(info, lc, base ~= 0) or {}
    local links = 0
    if info and info.links then
        for _ in pairs(info.links) do links = links + 1 end
    end
    return {
        continent = continent, wx = wx, wy = wy, gx = gx, gy = gy,
        base = base, floors = info and info.floors or 0,
        surfaces = surfaces, linkNodes = links,
        height = self:StopHeight(mapID, x, y),
    }
end

function Pathfinder:StopHeight(mapID, x, y)
    if not ZC.Floors or not mapID or not x or not y then return nil end
    local continent, wx, wy = MapToWorld(mapID, x, y)
    if not continent or not wx then return nil end
    local st = ClusterState(self, continent)
    local k = st and select(1, Locate(st, wx, wy))
    return ZC.Floors.SpawnHeight(continent, wx, wy, k and (k + 1) or nil)
end

-- Follow the surfaces the player can still be on. A cell with one surface
-- settles the floor. When more than one surface remains possible, the floor
-- stays unknown and routing keeps the ground layer.
function Pathfinder:FollowFloor(mapID, px, py)
    if not ZC.Floors or not self:HasNavData() or self.mock then
        self.knownFloor = nil
        return nil
    end
    local continent, wx, wy = MapToWorld(mapID, px, py)
    if not continent or not wx then
        self.knownFloor = nil
        return nil
    end
    self:SetActiveContinent(continent)
    local st = ClusterState(self, continent)
    if not st then return nil end
    local _, _, gx, gy = Locate(st, wx, wy)
    if not gx then
        self.knownFloor = nil
        return nil
    end
    local k = floor(gx / st.C) * st.ny + floor(gy / st.C)
    DecodeCluster(self, st, k)
    local lc = (gx % st.C) * st.C + (gy % st.C)
    local info = st.floors[k]
    local base = CellValue(self, st, gx, gy) ~= 0
    local surfaces = ZC.Floors.Surfaces(info, lc, base)
    local prev = self.knownFloor
    local chosen
    if #surfaces == 1 then
        chosen = surfaces[1].layer
    elseif prev and prev.mapID == mapID and prev.layer then
        local still = false
        for i = 1, #surfaces do
            if surfaces[i].layer == prev.layer then still = true end
        end
        -- Keep the last settled floor only while this cell still has that surface
        -- and the player has not jumped far enough to lose the trail.
        local dgx, dgy = (prev.gx or gx) - gx, (prev.gy or gy) - gy
        if still and prev.gx and (dgx * dgx + dgy * dgy) <= 36 then
            chosen = prev.layer
        end
    end
    if chosen == nil then
        self.knownFloor = { mapID = mapID, gx = gx, gy = gy }
        return nil
    end
    self.knownFloor = { mapID = mapID, layer = chosen, gx = gx, gy = gy }
    return chosen
end

function Pathfinder:RequestActivePath(mapID, px, py, stop)
    if not stop then return nil end
    local tx, ty = stop.routeX or stop.x, stop.routeY or stop.y
    if type(tx) ~= "number" or type(ty) ~= "number" then return nil end
    -- The arrow, the trail, and the shared route table can all ask in one frame.
    -- Reuse the path already trimmed for this same spot.
    local stamp = Now()
    local prev = self._activeReq
    if prev and self.active and prev.stamp == stamp and prev.mapID == mapID and prev.stopID == stop.id
        and prev.px == px and prev.py == py and prev.tx == tx and prev.ty == ty and prev.path then
        return prev.path
    end
    self:FollowFloor(mapID, px, py)
    self.goalHeight = stop.z or self:StopHeight(mapID, tx, ty)
    self.goalLayer = nil
    self.active = self.active or {}
    local active = self.active
    local sameStop = active.stopID == stop.id and active.tx == tx and active.ty == ty and active.mapID == mapID
    if sameStop and active.path and not active.path.fallback then
        local trimmed = self:TrimPath(active.path, mapID, px, py)
        if (trimmed.offPathYards or 0) <= self.OFFPATH_YARDS then
            active.display = trimmed
            active.walkYards = trimmed.walkYards
            self._activeReq = { stamp = stamp, mapID = mapID, stopID = stop.id, px = px, py = py, tx = tx, ty = ty, path = trimmed }
            return trimmed
        end
        local now = Now()
        if (now - (active.lastRepathAt or 0)) < (self.REPATH_COOLDOWN or 1.5) then
            active.display = trimmed
            active.walkYards = trimmed.walkYards or active.path.walkYards
            self._activeReq = { stamp = stamp, mapID = mapID, stopID = stop.id, px = px, py = py, tx = tx, ty = ty, path = active.display }
            return active.display
        end
    end

    -- Keep showing the previous valid path while a new one computes.
    if self.mock or not self:HasNavData() then
        local path = self:FindPath(mapID, px, py, tx, ty)
        active.mapID, active.stopID, active.tx, active.ty = mapID, stop.id, tx, ty
        active.path = path
        active.lastRepathAt = Now()
        active.display = self:TrimPath(path, mapID, px, py)
        active.walkYards = active.display.walkYards or path.walkYards
        self._activeReq = { stamp = stamp, mapID = mapID, stopID = stop.id, px = px, py = py, tx = tx, ty = ty, path = active.display }
        return active.display
    end

    local needNew = (not sameStop) or (not active.path) or active.path.fallback or ((active.display and (active.display.offPathYards or 0) or 999) > self.OFFPATH_YARDS)
    if needNew then
        local already = self.job and self.job.kind == "active" and self.job.stopID == stop.id and self.job.tx == tx and self.job.ty == ty
        if not already then
            self.pendingActive = { mapID = mapID, px = px, py = py, tx = tx, ty = ty, stopID = stop.id }
        end
        active.mapID = mapID
        active.stopID = stop.id
        active.tx, active.ty = tx, ty
        if not active.path then
            active.path = StraightPath(mapID, px, py, tx, ty, "waiting for the road search")
        end
        active.lastRepathAt = Now()
    end
    if active.path then
        active.display = self:TrimPath(active.path, mapID, px, py)
        active.walkYards = active.display.walkYards or active.path.walkYards
        self._activeReq = { stamp = stamp, mapID = mapID, stopID = stop.id, px = px, py = py, tx = tx, ty = ty, path = active.display }
        return active.display
    end
    -- A live search is in flight or failed to seed; still give callers a drawable path.
    active.path = StraightPath(mapID, px, py, tx, ty)
    active.display = self:TrimPath(active.path, mapID, px, py)
    active.walkYards = active.display.walkYards or active.path.walkYards
    self._activeReq = { stamp = stamp, mapID = mapID, stopID = stop.id, px = px, py = py, tx = tx, ty = ty, path = active.display }
    return active.display
end

function Pathfinder:NotifyActivePathReady()
    self.activePathUpdated = true
    if ZC.API and ZC.API.NoteChanged then
        pcall(ZC.API.NoteChanged, ZC.API)
    end
    if ZC.Trail then
        ZC.Trail._worldSig = nil
        ZC.Trail._miniWalk = nil
        if ZC.Trail.Refresh then
            pcall(ZC.Trail.Refresh, ZC.Trail)
        end
    end
end

function Pathfinder:GetActivePath(mapID, px, py, stop)
    local path = self:RequestActivePath(mapID, px, py, stop)
    if path and type(path.points) == "table" and #path.points > 0 then
        return path
    end
    if stop and type(px) == "number" and type(py) == "number" then
        local tx, ty = stop.routeX or stop.x, stop.routeY or stop.y
        if type(tx) == "number" and type(ty) == "number" then
            return StraightPath(mapID, px, py, tx, ty)
        end
    end
    return path
end

function Pathfinder:GetActiveWalkYards(mapID, px, py, stop)
    local path = self:RequestActivePath(mapID, px, py, stop)
    local tx = stop and (stop.routeX or stop.x)
    local ty = stop and (stop.routeY or stop.y)
    local straight = (stop and tx and ty) and EstimateYards(mapID, px, py, tx, ty) or nil
    if path and type(path.walkYards) == "number" then
        local remain = path.walkYards
        -- A remainder of a few yards while the stop is still far away is the
        -- gap to the next trail point, not the distance to the stop.
        if straight and straight > 40 and remain < 12 and (remain + 20) < straight then
            local full = self.active and self.active.path and self.active.path.walkYards
            if type(full) == "number" and full > straight * 0.5 then
                return full, path.fallback
            end
            return straight, true
        end
        return remain, path.fallback
    end
    if straight then
        return straight, true
    end
    return 0, true
end

local function StartJob(self, spec)
    local job
    if spec.kind == "mock" then
        return nil
    end
    local prep = PrepareWorldSearch(self, spec.mapID, spec.x1, spec.y1, spec.x2, spec.y2)
    if not prep then
        return { status = "fail", spec = spec, kind = spec.kind }
    end
    -- Pairwise route costs use the coarse grid so hundreds of stop-to-stop
    -- queries can fill in without monopolizing later frames. The live arrow
    -- path still searches the fine grid.
    local search, coarseScale
    if spec.kind == "cost" then
        local coarse = self.COARSE or 4
        local function cwalk(x, y)
            return prep.walkable(x * coarse, y * coarse)
        end
        search = BeginSearch({
            sx = floor(prep.sgx / coarse), sy = floor(prep.sgy / coarse),
            gx = floor(prep.ggx / coarse), gy = floor(prep.ggy / coarse),
            walkable = cwalk,
            roadAt = function(x, y) return prep.roadAt(x * coarse, y * coarse) end,
            waterAt = function(x, y) return prep.waterAt(x * coarse, y * coarse) end,
            cellYards = prep.st.cs * coarse,
            maxExpand = 12000,
        })
        coarseScale = coarse
    else
        search = BeginSearch({
            sx = prep.sgx, sy = prep.sgy, gx = prep.ggx, gy = prep.ggy,
            sl = prep.sl, gl = prep.gl,
            walkable = prep.walkable,
            standable = prep.standable,
            layered = prep.layered,
            roadAt = prep.roadAt,
            waterAt = prep.waterAt,
            stepOpen = prep.stepOpen,
            cellYards = prep.st.cs,
            maxExpand = prep.layered and 60000 or self.MAX_EXPAND,
            st = prep.st,
            pf = self,
        })
    end
    if not search then
        return { status = "fail", spec = spec, kind = spec.kind, prep = prep }
    end
    job = {
        kind = spec.kind,
        spec = spec,
        prep = prep,
        search = search,
        status = "running",
        stopID = spec.stopID,
        tx = spec.x2,
        ty = spec.y2,
        coarse = coarseScale ~= nil,
        coarseScale = coarseScale,
    }
    return job
end

local function FinishJob(self, job)
    local spec = job.spec
    local path
    if job.status == "done" and job.search and job.search.cells and not job.coarseScale then
        path = FinishWorldPath(job.prep, job.search.cells, job.search.cost)
    elseif job.status == "done" and job.coarseScale and job.search and job.search.cells then
        local cells = {}
        local src = job.search.cells
        for i = 1, #src do
            cells[i] = { x = src[i].x * job.coarseScale, y = src[i].y * job.coarseScale }
        end
        path = FinishWorldPath(job.prep, cells, nil)
    elseif not job.coarse and not job.walkableRetry and job.prep then
        -- Nearest linked snap can be an unreachable cliff pocket. Try the next
        -- linked goal (then start) on later frames before any undirected cut.
        local prep = job.prep
        local goals = prep.goalCands or {}
        local starts = prep.startCands or {}
        local gi = prep.goalIndex or 1
        local si = prep.startIndex or 1
        local guard = 0
        while guard < 64 do
            guard = guard + 1
            gi = gi + 1
            if gi > math.min(#goals, 16) then
                gi = 1
                si = si + 1
            end
            if si > math.min(#starts, 4) or not goals[gi] or not starts[si] then
                break
            end
            prep.startIndex, prep.goalIndex = si, gi
            prep.sgx, prep.sgy = starts[si].x, starts[si].y
            prep.ggx, prep.ggy = goals[gi].x, goals[gi].y
            local search = BeginSearch({
                sx = prep.sgx, sy = prep.sgy, gx = prep.ggx, gy = prep.ggy,
                sl = prep.sl, gl = prep.gl,
                walkable = prep.walkable,
                standable = prep.standable,
                layered = prep.layered,
                roadAt = prep.roadAt,
                waterAt = prep.waterAt,
                stepOpen = prep.stepOpen,
                cellYards = prep.st.cs,
                maxExpand = prep.layered and 60000 or self.MAX_EXPAND,
                st = prep.st,
                pf = self,
            })
            if search then
                job.search = search
                job.status = "running"
                return false
            end
        end
        -- Directed snaps exhausted. Walkable fine grid next, still sliced.
        job.walkableRetry = true
        local search = BeginSearch({
            sx = prep.sgx, sy = prep.sgy, gx = prep.ggx, gy = prep.ggy,
            sl = prep.sl, gl = prep.gl,
            walkable = prep.walkable,
            standable = prep.standable,
            layered = prep.layered,
            roadAt = prep.roadAt,
            waterAt = prep.waterAt,
            cellYards = prep.st.cs,
            maxExpand = prep.layered and 60000 or self.MAX_EXPAND,
            st = prep.st,
            pf = self,
        })
        if search then
            job.search = search
            job.status = "running"
            return false
        end
    elseif job.walkableRetry and not job.coarse and job.prep then
        -- Fall back to a coarse grid on later frames rather than hitching now.
        job.coarse = true
        local coarse = self.COARSE
        local prep = job.prep
        local function cwalk(x, y)
            return prep.walkable(x * coarse, y * coarse)
        end
        local search = BeginSearch({
            sx = floor(prep.sgx / coarse), sy = floor(prep.sgy / coarse),
            gx = floor(prep.ggx / coarse), gy = floor(prep.ggy / coarse),
            walkable = cwalk,
            roadAt = function(x, y) return prep.roadAt(x * coarse, y * coarse) end,
            waterAt = function(x, y) return prep.waterAt(x * coarse, y * coarse) end,
            cellYards = prep.st.cs * coarse,
            maxExpand = 12000,
        })
        if search then
            job.search = search
            job.status = "running"
            job.coarseScale = coarse
            return false
        end
    end
    if not path then
        local why = "nav search found no route"
        if job.search and job.search.expand and job.search.maxExpand and job.search.expand >= job.search.maxExpand then
            why = "nav search reached its node limit"
        elseif job.status == "fail" and not job.prep then
            why = "could not place the start or goal on the nav grid"
        end
        path = StraightPath(spec.mapID, spec.x1, spec.y1, spec.x2, spec.y2, why)
    else
        self.lastFallbackReason = nil
    end
    if path and not path.fallback then
        path.roadShare = self:PathRoadShare(path)
    end
    self.lastSearch = {
        expanded = job.search and job.search.expand or 0,
        status = job.status,
        fallback = path.fallback and true or false,
        reason = path.fallbackReason,
        layered = path and path.layered,
        roadShare = path and path.roadShare,
    }
    local key = spec.key or CacheKey(spec.mapID, spec.x1, spec.y1, spec.x2, spec.y2)
    if path.fallback then
        self.costCache = self.costCache or {}
        self.costCache[key] = { cost = path.costYards, walk = path.walkYards, fallback = true, retryAt = Now() + 2 }
    else
        CacheCost(self, key, path, path.walkYards, job.kind == "active")
    end
    if job.kind == "active" then
        self.active = self.active or {}
        local active = self.active
        if active.stopID == spec.stopID then
            if path.fallback and active.path and not active.path.fallback then
                -- Keep the last good road path while a later search falls back.
            else
                active.path = path
            end
            active.mapID = spec.mapID
            active.tx, active.ty = spec.x2, spec.y2
        end
        self:NotifyActivePathReady()
    end
    if spec.key then
        self.costQueued[spec.key] = nil
    end
    return true
end

function Pathfinder:HasWork()
    if self._pumpCo and coroutine.status(self._pumpCo) == "suspended" then return true end
    if self.job then return true end
    if self.pendingActive then return true end
    if CostQueueLen(self) > 0 then return true end
    return false
end

-- Run the slice on a coroutine so a budget pause stays inside Pump.
-- Callers wrap Pump in pcall, and Lua 5.1 cannot yield across pcall.
function Pathfinder:Pump(budgetMs)
    if self.mock or not self:HasNavData() then
        self.costsPending = false
        return false
    end
    budgetMs = budgetMs or self.FRAME_MS or 1.5
    self._sliceDeadline = ClockMs() + budgetMs
    local co = self._pumpCo
    if not co or coroutine.status(co) == "dead" then
        co = coroutine.create(function()
            return self:_PumpSlice(budgetMs)
        end)
        self._pumpCo = co
    end
    local ok, result = coroutine.resume(co)
    self._sliceDeadline = nil
    if not ok then
        self._pumpCo = nil
        error(result)
    end
    if coroutine.status(co) ~= "suspended" then
        self._pumpCo = nil
        return result
    end
    return true
end

function Pathfinder:_PumpSlice(budgetMs)
    budgetMs = budgetMs or self.FRAME_MS or 1.5
    local nodeCap = self.FRAME_NODES or 280
    local progressed = false
    local function deadline()
        return self._sliceDeadline or (ClockMs() + budgetMs)
    end

    local function startNext()
        if self.pendingActive then
            local p = self.pendingActive
            self.pendingActive = nil
            return StartJob(self, {
                kind = "active",
                mapID = p.mapID, x1 = p.px, y1 = p.py, x2 = p.tx, y2 = p.ty,
                stopID = p.stopID,
            })
        end
        if CostQueueLen(self) > 0 then
            local item = DequeueCost(self)
            if item then
                return StartJob(self, {
                    kind = "cost",
                    mapID = item.mapID, x1 = item.x1, y1 = item.y1, x2 = item.x2, y2 = item.y2,
                    key = item.key,
                })
            end
        end
        return nil
    end

    while ClockMs() < deadline() do
        if not self.job then
            if ClockMs() >= deadline() then break end
            self.job = startNext()
            if not self.job then break end
            if self.job.status == "fail" then
                FinishJob(self, self.job)
                self.job = nil
                progressed = true
            end
        end
        -- Starting a job can decode clusters. If that used the slice, wait.
        if ClockMs() >= deadline() then break end
        local job = self.job
        if job and job.search then
            local status = StepSearch(job.search, nodeCap, deadline())
            progressed = true
            if status == "running" then
                break
            end
            job.status = status
            local finished = FinishJob(self, job)
            if finished then
                self.job = nil
            end
        elseif job then
            FinishJob(self, job)
            self.job = nil
        else
            break
        end
        -- One slice uses the whole frame budget; leftover work waits.
        if ClockMs() >= deadline() then break end
    end

    if (not self.job) and (not self.pendingActive) and CostQueueLen(self) == 0 then
        if self.costsPending then
            self.costsPending = false
            self.costsJustFinished = true
        end
    else
        self.costsPending = true
    end
    return progressed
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
Pathfinder._ClockMs = ClockMs
