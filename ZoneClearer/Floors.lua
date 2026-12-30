-- Floor, lift, and cave decoding for ZoneClearer.
-- Adapted from Shortest Path Forever Routing/PathGrid.lua by cjber:
--   https://github.com/cjber/shortest-path-forever
--   Copyright (C) cjber
--   License: GPL-3.0-or-later
--
-- The client does not give a real player height. UnitPosition's height is a
-- placeholder, so this file never treats that value as the floor you stand on.

local addonName, ZC = ...

local Floors = {}
ZC.Floors = Floors

local floor, abs = math.floor, math.abs
local byte = string.byte

local B64 = {}
do
    local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    for i = 1, 64 do
        B64[byte(alphabet, i)] = i - 1
    end
end

local DX = { [0] = 1, -1, 0, 0, 1, 1, -1, -1 }
local DY = { [0] = 0, 0, 1, -1, 1, -1, 1, -1 }
local firstBit, remainingBits = {}, {}
for d = 0, 7 do
    local bit = 2 ^ d
    for mask = bit, 255, 2 * bit do
        firstBit[mask], remainingBits[mask] = d, mask - bit
    end
end

local WALK_MARK = 2048
local SAME = 3

local function num(s, i, width)
    local a, b, c = byte(s, i, i + width - 1)
    if not a then return 0 end
    if width == 1 then return B64[a] or 0 end
    local value = (B64[a] or 0) * 64 + (B64[b] or 0)
    if width == 2 then return value end
    return value * 64 + (B64[c] or 0)
end

local function decodeHeights(val, z, s, C, step)
    local pos, rep, delta, last = 1, 0, 0, 0
    for i = 1, C * C do
        if val[i] ~= 0 then
            local a = i - 1
            local pred = (a % C > 0 and z[i - 1] and z[i - 1] / step)
                or (a >= C and z[i - C] and z[i - C] / step)
                or last
            local v
            if rep > 0 then
                rep, v = rep - 1, pred + delta
            else
                local sym = B64[byte(s, pos)] or 0
                if sym == 47 then
                    v, pos = num(s, pos + 1, 2) - 2048, pos + 3
                else
                    delta, pos = sym - 23, pos + 1
                    while pos <= #s and (B64[byte(s, pos)] or 0) >= 48 do
                        rep, pos = rep + (B64[byte(s, pos)] or 0) - 47, pos + 1
                    end
                    v = pred + delta
                end
            end
            last, z[i] = v, v * step
        end
    end
end

local function addLink(links, node, dx, dy, layer, cost)
    local list = links[node]
    if not list then
        list = {}
        links[node] = list
    end
    list[#list + 1] = { dx = dx, dy = dy, layer = layer, cost = cost or 0 }
end

local function surfaceNode(val, at, lc, layer, C)
    local N = C * C
    if layer == 0 then
        return (val[lc + 1] or 0) ~= 0 and lc or nil
    end
    local first = at[-(lc + 1)]
    if not first or layer < 1 then return nil end
    local node = first + layer - 1
    if at[node + 1] == lc then return node end
    return nil
end

-- Decode one cluster's floors and the links between surfaces.
-- Returns floors table or false when the cluster has no extra surfaces.
function Floors.Decode(st, k, val, unpack)
    local D = st.D
    local height = unpack(D, "height", k + 1)
    local z = {}
    if height then
        decodeHeights(val, z, height, st.C, D.zstep or 2)
    end
    local raw = unpack(D, "floor", k + 1)
    if not raw or raw == "" then
        return { z = z, at = {}, links = {}, floors = 0 }
    end
    local C, N = st.C, st.C * st.C
    local s = raw
    local at, links = {}, {}
    local columns = byte(s, 1) == 58
    local count = num(s, columns and 2 or 1, 3)
    local node, pos, lc = N, 4, 0
    local masks = {}
    local lastZ = 0
    if columns then
        pos = 5 + count * 4
    end
    for i = 1, count do
        local sym = B64[byte(s, pos)] or 0
        pos = pos + 1
        if sym < 63 then
            lc = lc + sym
        else
            lc, pos = lc + 63 + num(s, pos, 3), pos + 3
        end
        if columns then
            local p = 4 + i
            lastZ = (lastZ + (byte(s, p + count) or 0) + 256 * (byte(s, p + 2 * count) or 0)) % 4096
            val[node + 1] = byte(s, p) or 0
            z[node + 1] = lastZ - 2048
        else
            val[node + 1] = B64[byte(s, pos)] or 0
            z[node + 1] = num(s, pos + 1, 2) - 2048
            masks[node + 1] = num(s, pos + 3, 2)
            pos = pos + 5
        end
        at[node + 1] = lc
        if at[-(lc + 1)] == nil then
            at[-(lc + 1)] = node
        end
        node = node + 1
    end
    local last = node

    -- Format 4 directed links. floorFormat 1 implies the usual landing and
    -- stores only the exceptions.
    local baseCount = num(s, pos, 3)
    local base, baseNode = {}, 0
    pos = pos + 3
    local baseMasks = pos
    if columns then
        pos = pos + baseCount
    end
    for i = 1, baseCount do
        local delta = B64[byte(s, pos)] or 0
        pos = pos + 1
        if delta == 63 then
            delta, pos = 63 + num(s, pos, 3), pos + 3
        end
        baseNode = baseNode + delta
        base[i] = baseNode
        if not columns then
            masks[baseNode + 1] = num(s, pos, 2)
            pos = pos + 2
        end
    end
    local implicit = (D.floorFormat or 0) == 1
    local override, overrideEnd, ordinal, nextOverride = pos + 3, pos, 0, 0
    local function advanceOverride()
        if override >= overrideEnd then
            nextOverride = math.huge
            return
        end
        local delta = B64[byte(s, override)] or 0
        override = override + 1
        if delta == 63 then
            delta, override = 63 + num(s, override, 3), override + 3
        end
        nextOverride = nextOverride + delta
    end
    if implicit then
        overrideEnd = override + num(s, pos, 3)
        pos = overrideEnd
        advanceOverride()
    end
    local function readLanding(from, dx, dy, p)
        local layers = B64[byte(s, p)] or 0
        p = p + 1
        if layers == 0 then
            local n = num(s, p, 2)
            p = p + 2
            for _ = 1, n do
                addLink(links, from, dx, dy, B64[byte(s, p)] or 0, 0)
                p = p + 1
            end
        else
            while layers > 0 do
                addLink(links, from, dx, dy, firstBit[layers], 0)
                layers = remainingBits[layers]
            end
        end
        return p
    end
    local function directedMask(from, bits)
        if not bits or bits == 0 then return end
        local cell = from < N and from or at[from + 1]
        if not cell then return end
        local x, y = floor(cell / C), cell % C
        while bits > 0 do
            local d = firstBit[bits]
            local dx, dy = DX[d], DY[d]
            local layer, landing
            if implicit then
                local tx, ty = x + dx, y + dy
                if tx >= 0 and ty >= 0 and tx < C and ty < C then
                    local target = tx * C + ty
                    local first = at[-(target + 1)]
                    if from < N then
                        if first and at[first + 2] ~= target then
                            layer, landing = 1, first
                        end
                    elseif not first then
                        layer, landing = 0, (val[target + 1] or 0) ~= 0 and target or nil
                    end
                end
            end
            if layer == nil then
                pos = readLanding(from, dx, dy, pos)
            else
                ordinal = ordinal + 1
                if ordinal == nextOverride then
                    override = readLanding(from, dx, dy, override)
                    advanceOverride()
                elseif landing then
                    addLink(links, from, dx, dy, layer, 0)
                end
            end
            bits = remainingBits[bits]
        end
    end
    local floorMasks = 5 + 3 * count
    for from = N, last - 1 do
        local bits
        if columns then
            bits = byte(s, floorMasks + from - N) or 0
        else
            bits = masks[from + 1] or 0
        end
        directedMask(from, bits)
    end
    for i = 1, baseCount do
        local bits
        if columns then
            bits = byte(s, baseMasks + i - 1) or 0
        else
            bits = masks[base[i] + 1] or 0
        end
        directedMask(base[i], bits)
    end
    if columns then
        pos = pos + 1
    end

    -- Priced drops and dry walks the mask does not already cover.
    local drops, dropNode = num(s, pos, 3), 0
    local atDrop = pos + 3
    for i = 1, drops do
        local dx, dy, layer, cost
        if columns then
            local p = atDrop + i - 1
            dropNode = (dropNode + (byte(s, p) or 0) + 256 * (byte(s, p + drops) or 0) + 65536 * (byte(s, p + 2 * drops) or 0)) % 262144
            local xy = byte(s, p + 3 * drops) or 0
            dx, dy = floor(xy / 16) - 8, xy % 16 - 8
            layer = byte(s, p + 4 * drops) or 0
            cost = (byte(s, p + 5 * drops) or 0) + 256 * (byte(s, p + 6 * drops) or 0)
        else
            dropNode = num(s, atDrop, 3)
            dx = (B64[byte(s, atDrop + 3)] or 0) - 8
            dy = (B64[byte(s, atDrop + 4)] or 0) - 8
            layer = B64[byte(s, atDrop + 5)] or 0
            cost = num(s, atDrop + 6, 2)
            atDrop = atDrop + 8
        end
        addLink(links, dropNode, dx, dy, layer, cost % WALK_MARK)
    end

    return { z = z, at = at, links = links, floors = count, val = val }
end

function Floors.LayerCount(info, lc)
    if not info or not info.at then return 1 end
    local first = info.at[-(lc + 1)]
    if not first then return 1 end
    local n = 1
    local node = first
    while info.at[node + 1] == lc do
        n = n + 1
        node = node + 1
    end
    return n
end

function Floors.Height(info, lc, layer)
    if not info or not info.z then return nil end
    if layer == 0 then return info.z[lc + 1] end
    local first = info.at and info.at[-(lc + 1)]
    if not first then return nil end
    return info.z[first + layer]
end

function Floors.Node(info, lc, layer, C)
    if not info then return layer == 0 and lc or nil end
    return surfaceNode(info.val, info.at, lc, layer, C)
end

-- Surfaces at a cell, lowest first. Each entry is { layer, z }.
function Floors.Surfaces(info, lc, baseWalkable)
    local out = {}
    if baseWalkable then
        out[1] = { layer = 0, z = info and info.z and info.z[lc + 1] }
    end
    if info and info.at then
        local node = info.at[-(lc + 1)]
        local layer = 1
        while node and info.at[node + 1] == lc do
            out[#out + 1] = { layer = layer, z = info.z and info.z[node + 1] }
            node = node + 1
            layer = layer + 1
        end
    end
    return out
end

function Floors.Links(info, lc, layer, C)
    if not info or not info.links then return nil end
    local node = Floors.Node(info, lc, layer, C)
    if not node then return nil end
    return info.links[node]
end

-- Nearest stored spawn height, or nil when none is close enough to trust.
function Floors.SpawnHeight(continent, wx, wy, cluster)
    local root = ZC.SpawnHeights
    local maps = root and root[continent]
    if type(maps) ~= "table" or type(wx) ~= "number" or type(wy) ~= "number" then
        return nil
    end
    local best, bestD
    local function consider(packed)
        if type(packed) ~= "string" then return end
        local nums = {}
        for n in packed:gmatch("%-?%d+") do
            nums[#nums + 1] = tonumber(n)
        end
        for i = 1, #nums - 2, 3 do
            local dx, dy = nums[i] - wx, nums[i + 1] - wy
            local d = dx * dx + dy * dy
            if d <= 64 and (not bestD or d < bestD) then
                best, bestD = nums[i + 2], d
            end
        end
    end
    if cluster and maps[cluster] then
        consider(maps[cluster])
        if best then return best end
    end
    -- A spawn can sit on the cluster border. Check the stored clusters only
    -- when the local one has no nearby height.
    if not cluster then
        for _, packed in pairs(maps) do consider(packed) end
    end
    return best
end

function Floors.LayerForHeight(info, lc, baseWalkable, height)
    if type(height) ~= "number" then return nil, false end
    local surfaces = Floors.Surfaces(info, lc, baseWalkable)
    local best, bestGap, second
    for i = 1, #surfaces do
        local z = surfaces[i].z
        if type(z) == "number" then
            local gap = abs(z - height)
            if not bestGap or gap < bestGap then
                second = bestGap
                best, bestGap = surfaces[i].layer, gap
            elseif not second or gap < second then
                second = gap
            end
        end
    end
    if not best or bestGap > 10 then return nil, false end
    if second and (second - bestGap) < SAME then return nil, true end
    return best, false
end

Floors.SAME = SAME
