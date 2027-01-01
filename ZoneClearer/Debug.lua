-- Debug capture and cheap performance counters for ZoneClearer.
-- Copyright (C) 2026 Shaun Achée
--
-- This program is free software: you can redistribute it and/or modify
-- it under the terms of the GNU General Public License as published by
-- the Free Software Foundation, either version 3 of the License, or
-- (at your option) any later version.

local addonName, ZC = ...

local Debug = {}
ZC.Debug = Debug

Debug.ERROR_MAX = 20
Debug.PERF_WINDOW = 60
Debug.OVER_8_MS = 8
Debug.OVER_16_MS = 16

local SUBSYSTEMS = { "arrow", "pathfinder", "routing", "scan", "pins", "trail", "snapshot", "refresh", "periodic" }

local errors = {}
local errorCount = 0
local nextErrorId = 1
local nextSeq = 1
local refreshReasons = {}
local refreshSkips = {}

local perf = {}
for i = 1, #SUBSYSTEMS do
    local name = SUBSYSTEMS[i]
    local buckets = {}
    for b = 1, Debug.PERF_WINDOW do
        buckets[b] = { t = 0, totalMs = 0, calls = 0, worstMs = 0, over8 = 0, over16 = 0 }
    end
    perf[name] = {
        buckets = buckets,
        totalMs = 0,
        calls = 0,
        worstMs = 0,
        over8 = 0,
        over16 = 0,
    }
end

local function Now()
    if GetTime then return GetTime() end
    return 0
end

function Debug:Enabled()
    local db = _G.ZoneClearerDB
    if db and db.debugLogging == false then return false end
    return true
end

function Debug:Version()
    if ZC.GetAddonVersion then
        local ok, ver = pcall(ZC.GetAddonVersion, ZC)
        if ok and type(ver) == "string" and ver ~= "" then return ver end
    end
    return "?"
end

function Debug:PerfNow()
    if type(debugprofilestop) == "function" then
        local ok, ms = pcall(debugprofilestop)
        if ok and type(ms) == "number" then return ms end
    end
    return (os.clock() or 0) * 1000
end

local function BucketIndex(t)
    local slot = math.floor(t) % Debug.PERF_WINDOW
    return slot + 1
end

-- Record one timed call. Tables are preallocated; this must not allocate.
function Debug:NotePerf(name, startMs)
    local row = perf[name]
    if not row or type(startMs) ~= "number" then return end
    local elapsed = self:PerfNow() - startMs
    if elapsed < 0 then elapsed = 0 end
    local t = Now()
    local bucket = row.buckets[BucketIndex(t)]
    if bucket.t ~= math.floor(t) then
        bucket.t = math.floor(t)
        bucket.totalMs = 0
        bucket.calls = 0
        bucket.worstMs = 0
        bucket.over8 = 0
        bucket.over16 = 0
    end
    bucket.totalMs = bucket.totalMs + elapsed
    bucket.calls = bucket.calls + 1
    if elapsed > bucket.worstMs then bucket.worstMs = elapsed end
    if elapsed > self.OVER_8_MS then bucket.over8 = bucket.over8 + 1 end
    if elapsed > self.OVER_16_MS then bucket.over16 = bucket.over16 + 1 end
    row.totalMs = row.totalMs + elapsed
    row.calls = row.calls + 1
    if elapsed > row.worstMs then row.worstMs = elapsed end
    if elapsed > self.OVER_8_MS then row.over8 = row.over8 + 1 end
    if elapsed > self.OVER_16_MS then row.over16 = row.over16 + 1 end
end

function Debug:TimeCall(name, fn, ...)
    local t0 = self:PerfNow()
    local ok, a, b, c, d = pcall(fn, ...)
    self:NotePerf(name, t0)
    if not ok then
        self:RecordError(a)
        return false, a
    end
    return true, a, b, c, d
end

local function FirstStackLines(stack, limit)
    if type(stack) ~= "string" or stack == "" then return "" end
    limit = limit or 6
    local lines, n = {}, 0
    for line in string.gmatch(stack, "[^\r\n]+") do
        n = n + 1
        lines[n] = line
        if n >= limit then break end
    end
    return table.concat(lines, "\n")
end

local function CurrentStack(message)
    if type(debugstack) == "function" then
        local ok, stack = pcall(debugstack, 3)
        if ok and type(stack) == "string" and stack ~= "" then return stack end
    end
    if debug and type(debug.traceback) == "function" then
        local ok, stack = pcall(debug.traceback, tostring(message or ""), 3)
        if ok and type(stack) == "string" then return stack end
    end
    return tostring(message or "")
end

function Debug:StackIsZoneClearer(stack, message)
    local msg = tostring(message or "")
    if msg:find("ZoneClearer", 1, true) then return true end
    if type(stack) ~= "string" then return false end
    -- Ignore this handler's own frames. A stack that only mentions Debug.lua
    -- is not enough to claim another addon's error.
    for line in string.gmatch(stack, "[^\r\n]+") do
        if not line:find("Debug.lua", 1, true) and line:find("ZoneClearer", 1, true) then
            return true
        end
    end
    return false
end

function Debug:RecordError(message, stack)
    message = tostring(message or "unknown error")
    stack = FirstStackLines(stack or CurrentStack(message), 6)
    local now = Now()
    local version = self:Version()
    for i = 1, errorCount do
        local row = errors[i]
        if row and row.message == message then
            row.count = row.count + 1
            row.lastTime = now
            row.seq = nextSeq
            nextSeq = nextSeq + 1
            if stack ~= "" then row.stack = stack end
            row.version = version
            return row
        end
    end
    local row = {
        id = nextErrorId,
        seq = nextSeq,
        message = message,
        stack = stack,
        count = 1,
        firstTime = now,
        lastTime = now,
        version = version,
    }
    nextErrorId = nextErrorId + 1
    nextSeq = nextSeq + 1
    if errorCount < self.ERROR_MAX then
        errorCount = errorCount + 1
        errors[errorCount] = row
    else
        for i = 1, self.ERROR_MAX - 1 do
            errors[i] = errors[i + 1]
        end
        errors[self.ERROR_MAX] = row
    end
    return row
end

function Debug:GetErrors(sinceId)
    local out = {}
    sinceId = tonumber(sinceId)
    for i = 1, errorCount do
        local row = errors[i]
        if row and (not sinceId or (row.seq or row.id) > sinceId) then
            out[#out + 1] = {
                id = row.id,
                seq = row.seq,
                message = row.message,
                stack = row.stack,
                count = row.count,
                firstTime = row.firstTime,
                lastTime = row.lastTime,
                version = row.version,
            }
        end
    end
    return {
        enabled = self:Enabled(),
        nextId = nextErrorId,
        nextSeq = nextSeq,
        version = self:Version(),
        entries = self:Enabled() and out or {},
    }
end

local function SumWindow(row, now)
    local totalMs, calls, worstMs, over8, over16 = 0, 0, 0, 0, 0
    local cutoff = math.floor(now) - (Debug.PERF_WINDOW - 1)
    for i = 1, Debug.PERF_WINDOW do
        local bucket = row.buckets[i]
        if bucket.t >= cutoff and bucket.calls > 0 then
            totalMs = totalMs + bucket.totalMs
            calls = calls + bucket.calls
            if bucket.worstMs > worstMs then worstMs = bucket.worstMs end
            over8 = over8 + bucket.over8
            over16 = over16 + bucket.over16
        end
    end
    return totalMs, calls, worstMs, over8, over16
end

function Debug:NoteRefreshReason(reason, kind)
    reason = tostring(reason or "unknown")
    if kind == "skip" then
        refreshSkips[reason] = (refreshSkips[reason] or 0) + 1
    else
        refreshReasons[reason] = (refreshReasons[reason] or 0) + 1
    end
end

function Debug:GetRefreshReasons()
    local reasons, skips = {}, {}
    if self:Enabled() then
        for reason, count in pairs(refreshReasons) do reasons[reason] = count end
        for reason, count in pairs(refreshSkips) do skips[reason] = count end
    end
    return {
        enabled = self:Enabled(),
        version = self:Version(),
        reasons = reasons,
        skips = skips,
    }
end

function Debug:GetPerfSummary()
    local now = Now()
    local subsystems = {}
    for i = 1, #SUBSYSTEMS do
        local name = SUBSYSTEMS[i]
        local totalMs, calls, worstMs, over8, over16 = SumWindow(perf[name], now)
        subsystems[name] = {
            totalMs = totalMs,
            calls = calls,
            worstMs = worstMs,
            over8 = over8,
            over16 = over16,
        }
    end
    local reasonInfo = self:GetRefreshReasons()
    return {
        enabled = self:Enabled(),
        windowSeconds = self.PERF_WINDOW,
        version = self:Version(),
        subsystems = self:Enabled() and subsystems or {},
        refreshReasons = reasonInfo.reasons,
        refreshSkips = reasonInfo.skips,
    }
end

function Debug:PrintPerf()
    local summary = self:GetPerfSummary()
    if ZC.Print then
        ZC:Print("Performance over the last " .. tostring(summary.windowSeconds) .. " seconds")
    end
    for i = 1, #SUBSYSTEMS do
        local name = SUBSYSTEMS[i]
        local row = summary.subsystems[name] or { totalMs = 0, calls = 0, worstMs = 0, over8 = 0, over16 = 0 }
        local line = string.format("%s: %.1f ms total, %d calls, worst %.1f ms, %d over 8 ms, %d over 16 ms",
            name, row.totalMs or 0, row.calls or 0, row.worstMs or 0, row.over8 or 0, row.over16 or 0)
        if ZC.Print then ZC:Print(line) end
    end
    local reasons = self:GetRefreshReasons()
    local names = {}
    for reason in pairs(reasons.reasons or {}) do names[#names + 1] = reason end
    table.sort(names)
    if #names == 0 then
        if ZC.Print then ZC:Print("Refresh reasons: none yet") end
    else
        for i = 1, #names do
            local reason = names[i]
            local skipped = (reasons.skips and reasons.skips[reason]) or 0
            if ZC.Print then
                ZC:Print(string.format("Refresh %s: %d ran, %d skipped", reason, reasons.reasons[reason] or 0, skipped))
            end
        end
    end
end

function Debug:_Reset()
    errors = {}
    errorCount = 0
    nextErrorId = 1
    nextSeq = 1
    for i = 1, #SUBSYSTEMS do
        local row = perf[SUBSYSTEMS[i]]
        row.totalMs, row.calls, row.worstMs, row.over8, row.over16 = 0, 0, 0, 0, 0
        for b = 1, self.PERF_WINDOW do
            local bucket = row.buckets[b]
            bucket.t, bucket.totalMs, bucket.calls, bucket.worstMs, bucket.over8, bucket.over16 = 0, 0, 0, 0, 0, 0
        end
    end
    refreshReasons = {}
    refreshSkips = {}
end

-- Do not replace the global error handler. That taints later Blizzard clicks.
-- ZoneClearer records errors from its own wrapped entry points instead.
function Debug:CaptureCall(fn, ...)
    local ok, a, b, c, d = pcall(fn, ...)
    if not ok then
        self:RecordError(a, CurrentStack(a))
        if ZC.Log then pcall(ZC.Log, ZC, "ERROR " .. tostring(a)) end
        if ZC.ForwardLuaError then pcall(ZC.ForwardLuaError, ZC, a) end
        return false, a
    end
    return true, a, b, c, d
end
