local addonName, ZC = ...

local Exits = {}
ZC.Exits = Exits

-- Indoor places and the doorway to use when the next stop is outside.
-- radius is yards from the indoor center, used to match the player to a building.
-- inside lists known indoor stops. outside lists known outdoor stops beside the door.
-- Add more rows here when another building or cave needs an exit.
Exits.SPOTS = {
    -- Deathknell crypt: new Forsaken wake at about 30.0, 72.2. The work table
    -- inside is 29.7, 72.0. The doorway opens toward Undertaker Mordo at 30.2, 71.7.
    { id = "deathknell_crypt", name = "Deathknell crypt", mapID = 1420, x = 30.0, y = 72.2, radius = 28, exitX = 30.2, exitY = 71.7, exitName = "Crypt exit",
        inside = { { 30.0, 72.2 }, { 29.7, 72.0 } },
        outside = { { 30.2, 71.7 } } },
    { id = "deathknell_chapel", name = "Deathknell chapel", mapID = 1420, x = 30.8, y = 66.2, radius = 22, exitX = 31.0, exitY = 66.8, exitName = "Chapel exit",
        inside = { { 30.8, 66.2 }, { 30.9, 66.1 }, { 30.9, 66.3 } } },
    { id = "northshire_abbey", name = "Northshire Abbey", mapID = 1429, x = 48.6, y = 41.6, radius = 32, exitX = 48.2, exitY = 42.6, exitName = "Abbey exit",
        inside = { { 48.9, 41.6 }, { 49.5, 41.6 }, { 49.8, 40.2 } } },
    { id = "anvilmar", name = "Anvilmar", mapID = 1426, x = 28.7, y = 67.6, radius = 30, exitX = 28.8, exitY = 68.6, exitName = "Anvilmar exit",
        inside = { { 28.8, 67.2 }, { 28.6, 67.8 }, { 28.7, 66.9 } } },
    { id = "aldrassil", name = "Aldrassil", mapID = 1438, x = 58.7, y = 41.8, radius = 28, exitX = 58.7, exitY = 43.2, exitName = "Aldrassil exit",
        inside = { { 58.6, 40.4 }, { 59.2, 40.5 } } },
    { id = "valley_of_trials_hut", name = "Valley of Trials", mapID = 1411, x = 43.3, y = 68.5, radius = 24, exitX = 43.0, exitY = 69.2, exitName = "Valley exit",
        inside = { { 42.1, 68.3 } } },
    { id = "camp_narache", name = "Camp Narache", mapID = 1412, x = 44.4, y = 76.4, radius = 22, exitX = 44.6, exitY = 77.0, exitName = "Camp exit",
        inside = { { 44.2, 76.1 } } },
    { id = "echo_ridge_mine", name = "Echo Ridge Mine", mapID = 1429, x = 48.2, y = 30.4, radius = 40, exitX = 48.0, exitY = 31.6, exitName = "Mine exit" },
    { id = "fargodeep_mine", name = "Fargodeep Mine", mapID = 1429, x = 39.6, y = 81.4, radius = 45, exitX = 38.9, exitY = 82.6, exitName = "Mine exit" },
    { id = "jasperlode_mine", name = "Jasperlode Mine", mapID = 1429, x = 61.2, y = 52.4, radius = 40, exitX = 61.6, exitY = 54.1, exitName = "Mine exit" },
    { id = "the_den", name = "The Den", mapID = 1411, x = 42.6, y = 67.6, radius = 28, exitX = 42.4, exitY = 68.6, exitName = "Den exit" },
    { id = "frostmane_hold", name = "Frostmane Hold", mapID = 1426, x = 22.4, y = 51.4, radius = 45, exitX = 24.0, exitY = 50.4, exitName = "Cave exit" },
    { id = "coldridge_troll_cave", name = "Coldridge cave", mapID = 1426, x = 26.4, y = 79.2, radius = 32, exitX = 27.2, exitY = 78.4, exitName = "Cave exit" },
    { id = "grizzled_den", name = "Grizzled Den", mapID = 1426, x = 41.4, y = 54.6, radius = 32, exitX = 40.9, exitY = 55.6, exitName = "Den exit" },
    { id = "burning_blade_coven", name = "Burning Blade Coven", mapID = 1411, x = 43.6, y = 55.4, radius = 32, exitX = 44.0, exitY = 56.4, exitName = "Cave exit" },
    { id = "skull_rock", name = "Skull Rock", mapID = 1411, x = 54.2, y = 10.4, radius = 28, exitX = 54.6, exitY = 11.4, exitName = "Cave exit" },
    { id = "goldshire_inn", name = "Lion's Pride Inn", mapID = 1429, x = 43.8, y = 65.8, radius = 18, exitX = 43.2, exitY = 65.7, exitName = "Inn exit",
        inside = { { 43.8, 65.8 } } },
    { id = "brill_inn", name = "Brill inn", mapID = 1420, x = 61.6, y = 52.0, radius = 18, exitX = 60.8, exitY = 52.0, exitName = "Inn exit",
        inside = { { 61.6, 52.0 } } },
    { id = "razor_hill_inn", name = "Razor Hill inn", mapID = 1411, x = 51.5, y = 41.6, radius = 18, exitX = 51.6, exitY = 42.2, exitName = "Inn exit",
        inside = { { 51.4, 41.6 } } },
    { id = "bloodhoof_inn", name = "Bloodhoof inn", mapID = 1412, x = 46.6, y = 61.1, radius = 18, exitX = 46.8, exitY = 60.4, exitName = "Inn exit",
        inside = { { 46.6, 61.1 } } },
    { id = "dolanaar_inn", name = "Dolanaar inn", mapID = 1438, x = 55.6, y = 59.8, radius = 18, exitX = 55.5, exitY = 59.2, exitName = "Inn exit",
        inside = { { 55.6, 59.8 } } },
    { id = "kharanos_inn", name = "Thunderbrew Distillery", mapID = 1426, x = 47.4, y = 52.5, radius = 18, exitX = 47.2, exitY = 52.0, exitName = "Inn exit",
        inside = { { 47.4, 52.4 } } },
}

function Exits:PlayerIsIndoors()
    if type(IsIndoors) ~= "function" then return nil end
    local ok, indoors = pcall(IsIndoors)
    if not ok then return nil end
    return indoors and true or false
end

local function Yards(mapID, x1, y1, x2, y2)
    if ZC.Router and ZC.Router.DistanceYards then
        return ZC.Router:DistanceYards(mapID, x1, y1, x2, y2)
    end
    local dx, dy = (x2 - x1) * 40, (y2 - y1) * 26
    return math.sqrt(dx * dx + dy * dy)
end

local function CopyStop(stop)
    local copy = {}
    for k, v in pairs(stop) do copy[k] = v end
    return copy
end

local function NearPoints(mapID, x, y, points, yards)
    if type(points) ~= "table" then return false end
    for i = 1, #points do
        if Yards(mapID, x, y, points[i][1], points[i][2]) <= yards then
            return true
        end
    end
    return false
end

function Exits:FindSpot(mapID, px, py)
    if not mapID or not px or not py then return nil end
    local best, bestD = nil, nil
    for i = 1, #self.SPOTS do
        local spot = self.SPOTS[i]
        if spot.mapID == mapID then
            local d = Yards(mapID, px, py, spot.x, spot.y)
            if d <= (spot.radius or 30) and (not bestD or d < bestD) then
                best, bestD = spot, d
            end
        end
    end
    return best
end

-- A stop is inside this building only when it sits on a known indoor point.
-- Known outdoor points win when a doorway stop sits close to the indoor spawn.
function Exits:StopIsInside(spot, stop)
    if not spot or not stop or not stop.x or not stop.y then return false end
    if stop.mapID and stop.mapID ~= spot.mapID then return false end
    if NearPoints(spot.mapID, stop.x, stop.y, spot.outside, 8) then
        return false
    end
    return NearPoints(spot.mapID, stop.x, stop.y, spot.inside, 14)
end

function Exits:StopIsKnownOutside(spot, stop)
    if not spot or not stop or not stop.x or not stop.y then return false end
    if stop.mapID and stop.mapID ~= spot.mapID then return true end
    if NearPoints(spot.mapID, stop.x, stop.y, spot.outside, 8) then
        return true
    end
    return Yards(spot.mapID, stop.x, stop.y, spot.x, spot.y) > (spot.radius or 30)
end

function Exits:FindKnownIndoorSpot(stop)
    if not stop or not stop.x or not stop.y then return nil end
    for i = 1, #self.SPOTS do
        local spot = self.SPOTS[i]
        if (not stop.mapID or stop.mapID == spot.mapID) and self:StopIsInside(spot, stop) then
            return spot
        end
    end
    return nil
end

function Exits:BuildExitStop(spot, stop)
    return {
        id = "exit:" .. spot.id,
        kind = "EXIT",
        name = spot.exitName or ("Leave " .. spot.name),
        sublabel = "Then " .. ((stop and stop.name) or "the next stop"),
        badge = "EXIT",
        x = spot.exitX,
        y = spot.exitY,
        mapID = spot.mapID,
        exitStop = true,
        realStopID = stop and stop.id,
    }
end

local function MakeExit(self, spot, stop, mapID, px, py)
    local exitStop = self:BuildExitStop(spot, stop)
    if px and py then
        exitStop.distYards = Yards(mapID, px, py, exitStop.x, exitStop.y)
    end
    return exitStop, nil
end

-- Returns the stop the arrow should follow, plus a tracker hint.
-- hint is set only when the player is indoors and no exit is known.
--
-- A stop is treated as inside only when it matches a stored indoor point.
-- A stop is treated as outside only when it matches a stored outdoor point,
-- sits in a different known building, or lies beyond this building's radius.
-- Nearby stops that match neither stay on the normal arrow, without an arrival dot.
function Exits:Guide(stop, mapID, px, py)
    if not stop or stop.kind == "CORPSE" or stop.exitStop then
        return stop, nil
    end
    local indoors = self:PlayerIsIndoors()
    if indoors == false then
        return stop, nil
    end
    local spot = self:FindSpot(mapID, px, py)
    if indoors == nil and not spot then
        return stop, nil
    end
    if spot and self:StopIsInside(spot, stop) then
        local same = CopyStop(stop)
        same.sameBuildingIndoor = true
        return same, nil
    end
    if spot then
        local other = self:FindKnownIndoorSpot(stop)
        if other and other.id ~= spot.id then
            return MakeExit(self, spot, stop, mapID, px, py)
        end
        if self:StopIsKnownOutside(spot, stop) then
            return MakeExit(self, spot, stop, mapID, px, py)
        end
        local held = CopyStop(stop)
        held.keepArrowIndoors = true
        return held, nil
    end
    if indoors == true then
        local held = CopyStop(stop)
        held.keepArrowIndoors = true
        return held, "indoors, find the exit"
    end
    return stop, nil
end
