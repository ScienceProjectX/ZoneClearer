local addonName, ZC = ...

local Hunter = {}
ZC.HunterSupplies = Hunter

Hunter.DEFAULT_THRESHOLD = 400
Hunter.FOOD_LOW = 10
Hunter.HUB_YARDS = 80
Hunter.noticed = {}
Hunter.lastStatus = "idle"

local AMMO_WORDS = { "Ammunition", "Gunsmith", "Bowyer", "Fletcher", "Arrow", "Gunsmithing" }
local FOOD_WORDS = { "Pet Food", "Pet Supplies", "Stable" }

local function PlayerIsHunter()
    if type(UnitClass) ~= "function" then return false end
    local ok, _, classFile = pcall(UnitClass, "player")
    return ok and classFile == "HUNTER"
end

function Hunter:IsEnabled()
    if not PlayerIsHunter() then return false end
    if not ZoneClearerDB then return true end
    return ZoneClearerDB.hunterSupplies ~= false
end

function Hunter:Threshold()
    local n = ZoneClearerDB and tonumber(ZoneClearerDB.ammoThreshold)
    if not n or n < 0 then return self.DEFAULT_THRESHOLD end
    return math.floor(n)
end

function Hunter:SetThreshold(n)
    n = tonumber(n)
    if not n or n < 0 then return false end
    if not ZoneClearerDB then return false end
    ZoneClearerDB.ammoThreshold = math.floor(n)
    return true
end

local function SafeCount(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, n = pcall(fn, ...)
    if ok and type(n) == "number" then return n end
    return nil
end

function Hunter:AmmoCount()
    local total = 0
    local slotCount = SafeCount(GetInventoryItemCount, "player", 0)
    if slotCount then total = total + slotCount end
    if type(GetContainerNumSlots) == "function" and type(GetContainerItemID) == "function" then
        for bag = 0, 4 do
            local slots = SafeCount(GetContainerNumSlots, bag) or 0
            for slot = 1, slots do
                local ok, itemID = pcall(GetContainerItemID, bag, slot)
                if ok and itemID and type(GetItemInfo) == "function" then
                    local okI, _, _, _, _, _, itemType = pcall(GetItemInfo, itemID)
                    if okI and itemType == "Projectile" then
                        local stack = 1
                        if type(GetContainerItemInfo) == "function" then
                            local okC, _, count = pcall(GetContainerItemInfo, bag, slot)
                            if okC and type(count) == "number" then stack = count end
                        end
                        total = total + stack
                    end
                end
            end
        end
    end
    return total, slotCount
end

local function DietList()
    if type(GetPetFoodTypes) ~= "function" then return nil end
    local ok, a, b, c, d, e, f = pcall(GetPetFoodTypes)
    if not ok then return nil end
    local diets = {}
    for _, v in ipairs({ a, b, c, d, e, f }) do
        if type(v) == "string" and v ~= "" then diets[#diets + 1] = v end
    end
    if #diets == 0 then return nil end
    return diets
end

local function ItemMatchesDiet(itemID, diets)
    if type(GetItemInfo) ~= "function" then return false end
    local ok, name, _, _, _, _, _, subType = pcall(GetItemInfo, itemID)
    if not ok then return false end
    local hay = string.lower(tostring(name or "") .. " " .. tostring(subType or ""))
    for i = 1, #diets do
        local diet = string.lower(diets[i])
        if hay:find(diet, 1, true) then return true end
    end
    return false
end

function Hunter:PetFoodCount()
    local diets = DietList()
    if not diets then return nil, "skipped" end
    if type(GetContainerNumSlots) ~= "function" or type(GetContainerItemID) ~= "function" then
        return nil, "skipped"
    end
    local total = 0
    local sawItemInfo = false
    for bag = 0, 4 do
        local slots = SafeCount(GetContainerNumSlots, bag) or 0
        for slot = 1, slots do
            local ok, itemID = pcall(GetContainerItemID, bag, slot)
            if ok and itemID then
                if type(GetItemInfo) == "function" then
                    local okI, name = pcall(GetItemInfo, itemID)
                    if okI and name then sawItemInfo = true end
                end
                if ItemMatchesDiet(itemID, diets) then
                    local stack = 1
                    if type(GetContainerItemInfo) == "function" then
                        local okC, _, count = pcall(GetContainerItemInfo, bag, slot)
                        if okC and type(count) == "number" then stack = count end
                    end
                    total = total + stack
                end
            end
        end
    end
    if not sawItemInfo then return nil, "skipped" end
    return total, "checked"
end

local function LabelHas(label, words)
    label = tostring(label or "")
    for i = 1, #words do
        if label:find(words[i], 1, true) then return true end
    end
    return false
end

function Hunter:FindVendors(mapID)
    local list = {}
    local QD = ZC.QuestData
    if not mapID or not QD or not QD.GetEntityCoordInMap then return list end
    if not _G.NpcDB or type(_G.NpcDB.GetAllIds) ~= "function" then return list end
    local ok, ids = pcall(_G.NpcDB.GetAllIds)
    if not ok or type(ids) ~= "table" then return list end
    for i = 1, #ids do
        local npcID = ids[i]
        local sub = _G.NpcDB.Get(npcID, "subName")
        local name = _G.NpcDB.Get(npcID, "name")
        local label = tostring(sub or "") .. " " .. tostring(name or "")
        local ammo = LabelHas(label, AMMO_WORDS)
        local food = LabelHas(label, FOOD_WORDS)
        if ammo or food then
            local x, y = QD:GetEntityCoordInMap("npc", npcID, mapID, 50, 50)
            if x and y then
                list[#list + 1] = {
                    npcID = npcID,
                    name = name or "Vendor",
                    subName = sub,
                    ammo = ammo,
                    food = food,
                    x = x,
                    y = y,
                    mapID = mapID,
                }
            end
        end
    end
    return list
end

function Hunter:NearestVendor(mapID, x, y, needAmmo, needFood)
    local vendors = self:FindVendors(mapID)
    local best, bestD = nil, math.huge
    local Router = ZC.Router
    for i = 1, #vendors do
        local v = vendors[i]
        if (needAmmo and v.ammo) or (needFood and v.food) or (not needAmmo and not needFood) then
            local d = 0
            if Router and Router.DistanceYards then
                d = Router:DistanceYards(mapID, x or 50, y or 50, v.x, v.y)
            else
                local dx, dy = (v.x - (x or 50)), (v.y - (y or 50))
                d = math.sqrt(dx * dx + dy * dy)
            end
            if d < bestD then best, bestD = v, d end
        end
    end
    return best, bestD
end

function Hunter:NeedsSupplies()
    if not self:IsEnabled() then
        self.lastStatus = "off"
        return false
    end
    local ammo = self:AmmoCount()
    local threshold = self:Threshold()
    local ammoLow = ammo < threshold
    local foodCount, foodState = self:PetFoodCount()
    local foodLow = foodState == "checked" and (foodCount or 0) < self.FOOD_LOW
    self.lastAmmo = ammo
    self.lastFood = foodCount
    self.lastFoodState = foodState
    self.lastStatus = (ammoLow or foodLow) and "low" or "ok"
    return ammoLow or foodLow, ammoLow, foodLow
end

function Hunter:MaybeRemind(mapID, route, startX, startY)
    if not self:IsEnabled() or type(route) ~= "table" or not route[1] then
        return route
    end
    local low, ammoLow, foodLow = self:NeedsSupplies()
    if not low then return route end
    local vendor = self:NearestVendor(mapID, startX, startY, ammoLow, foodLow)
    if not vendor then
        self.lastStatus = "no vendor"
        return route
    end
    local Router = ZC.Router
    local here = 0
    local nextDist = 0
    if Router and Router.DistanceYards then
        here = Router:DistanceYards(mapID, startX or 50, startY or 50, vendor.x, vendor.y)
        nextDist = Router:DistanceYards(mapID, vendor.x, vendor.y, route[1].x or 50, route[1].y or 50)
    end
    -- Remind only while the player is in town and the next stop leaves it.
    if here > self.HUB_YARDS or nextDist <= self.HUB_YARDS then
        return route
    end
    local key = tostring(mapID) .. ":" .. tostring(vendor.npcID)
    if not self.noticed[key] then
        self.noticed[key] = true
        if ZC.Print then
            local bits = {}
            if ammoLow then bits[#bits + 1] = "ammo is low" end
            if foodLow then bits[#bits + 1] = "pet food is low" end
            ZC:Print("Hunter supplies: " .. table.concat(bits, " and ") .. ". Visit " .. tostring(vendor.name) .. " before leaving town.")
        end
    end
    if route[1].kind == "SUPPLY" then return route end
    local stop = {
        id = "supply_" .. tostring(vendor.npcID),
        kind = "SUPPLY",
        name = "Hunter supplies: " .. tostring(vendor.name),
        sublabel = vendor.subName,
        x = vendor.x,
        y = vendor.y,
        mapID = mapID,
        optional = true,
        npcID = vendor.npcID,
    }
    local out = { stop }
    for i = 1, #route do
        if route[i].id ~= stop.id then out[#out + 1] = route[i] end
    end
    self.lastStatus = "remind"
    return out
end

function Hunter:DiagLines()
    local hunter = PlayerIsHunter()
    local lines = {
        "Hunter supplies: " .. (self:IsEnabled() and "on" or "off") .. (hunter and "" or " (not a hunter)"),
        "Hunter ammo threshold: " .. tostring(self:Threshold()),
        "Hunter ammo count: " .. tostring(self.lastAmmo or "?"),
        "Hunter pet food: " .. tostring(self.lastFoodState or "unchecked") .. " " .. tostring(self.lastFood or ""),
        "Hunter reminder: " .. tostring(self.lastStatus or "idle"),
    }
    return lines
end
