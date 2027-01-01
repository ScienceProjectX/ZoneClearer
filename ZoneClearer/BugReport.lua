local addonName, ZC = ...

local BugReport = {}
ZC.BugReport = BugReport

local seenErrors = {}

local function Beacon()
    local beacon = _G.StellarCartographyBeaconErrorReport
    if type(beacon) == "table" then return beacon end
    return nil
end

function BugReport:BeaconReady()
    local beacon = Beacon()
    return beacon ~= nil and type(beacon.OnZoneClearerSignal) == "function"
end

function BugReport:CanReportLuaError()
    local beacon = Beacon()
    return beacon ~= nil and type(beacon.ReportLuaError) == "function"
end

local function PlayerNameAndRealm()
    local name, realm
    if type(UnitName) == "function" then
        local ok, n, r = pcall(UnitName, "player")
        if ok then
            name, realm = n, r
        end
    end
    if (type(realm) ~= "string" or realm == "") and type(GetRealmName) == "function" then
        local ok, r = pcall(GetRealmName)
        if ok then realm = r end
    end
    if (type(realm) ~= "string" or realm == "") and type(GetNormalizedRealmName) == "function" then
        local ok, r = pcall(GetNormalizedRealmName)
        if ok then realm = r end
    end
    if type(name) ~= "string" or name == "" then name = nil end
    if type(realm) ~= "string" or realm == "" then realm = nil end
    return name, realm
end

local function EscapePattern(s)
    return (tostring(s):gsub("(%W)", "%%%1"))
end

function BugReport:ScrubText(text)
    if type(text) ~= "string" or text == "" then return text end
    local name, realm = PlayerNameAndRealm()
    local function strip(src, token)
        if type(token) ~= "string" or token == "" then return src end
        return (src:gsub(EscapePattern(token), ""))
    end
    if name and realm then
        text = strip(text, name .. "-" .. realm)
        text = strip(text, name .. " - " .. realm)
    end
    text = strip(text, name)
    text = strip(text, realm)
    text = text:gsub("Player: ([^\n]-), level", function(head)
        head = head:gsub("%s+", " "):gsub("%s+$", "")
        return "Player: " .. head .. ", level"
    end)
    text = text:gsub("  +", " ")
    return text
end

local function RecentLogs()
    local src = ZC.debugLog or {}
    local out = {}
    local start = math.max(1, #src - 9)
    for i = start, #src do
        out[#out + 1] = BugReport:ScrubText(tostring(src[i]))
    end
    return out
end

function BugReport:BuildAnonymousDump()
    local text
    if ZC.UI and ZC.UI.BuildDiagnosticsText then
        local ok, dump = pcall(ZC.UI.BuildDiagnosticsText, ZC.UI, { anonymous = true })
        if ok then text = dump end
    end
    if type(text) ~= "string" then
        text = "ZoneClearer diagnostics unavailable"
    end
    return self:ScrubText(text)
end

function ZoneClearer_GetBugReport()
    local ver = (ZC.GetAddonVersion and ZC:GetAddonVersion()) or "?"
    return {
        message = "ZoneClearer /zc bug report v" .. tostring(ver),
        stack = BugReport:BuildAnonymousDump(),
        logs = RecentLogs(),
    }
end
_G.ZoneClearer_GetBugReport = ZoneClearer_GetBugReport

function BugReport:Send()
    local beacon = Beacon()
    if beacon and type(beacon.OnZoneClearerSignal) == "function" then
        pcall(beacon.OnZoneClearerSignal, nil)
        if ZC.Print then
            ZC:Print("Bug report sent through Stellar Cartography")
        end
        return true
    end
    if ZC.Print then
        ZC:Print("Stellar Cartography Beacon isn't installed.")
    end
    return false
end

function BugReport:HintLine()
    if self:BeaconReady() then
        return "Type /zc bug send to share this report through Stellar Cartography."
    end
    return nil
end

local function StackText(message)
    local stack
    if type(debugstack) == "function" then
        local ok, s = pcall(debugstack, 3)
        if ok then stack = s end
    elseif debug and type(debug.traceback) == "function" then
        local ok, s = pcall(debug.traceback, tostring(message), 3)
        if ok then stack = s end
    end
    if type(stack) ~= "string" or stack == "" then
        stack = tostring(message)
    end
    return BugReport:ScrubText(stack)
end

function ZC:ForwardLuaError(message, stack)
    message = tostring(message or "unknown error")
    if seenErrors[message] then return false end
    seenErrors[message] = true
    if not BugReport:CanReportLuaError() then return false end
    local beacon = Beacon()
    stack = stack or StackText(message)
    pcall(beacon.ReportLuaError, "ZoneClearer", BugReport:ScrubText(message), BugReport:ScrubText(tostring(stack)))
    return true
end

function ZC:Catch(fn, ...)
    local ok, a, b, c, d = pcall(fn, ...)
    if not ok then
        if self.Debug and self.Debug.RecordError then
            pcall(self.Debug.RecordError, self.Debug, a)
        end
        self:ForwardLuaError(a)
        return false, a
    end
    return true, a, b, c, d
end

function BugReport:_ResetDedupe()
    seenErrors = {}
end
