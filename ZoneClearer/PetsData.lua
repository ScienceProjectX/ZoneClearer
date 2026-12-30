local addonName, ZC = ...

local PetsData = {}
ZC.PetsData = PetsData

-- Zone-unique Classic / WoW: Forever companion pets.
-- Sources: Wowhead Classic vendor and drop tables, Wowpedia BattlePetSpeciesID,
-- and WoW: Forever companion location notes (checked Dec 2026).
--
-- Fields:
--   id          : unique string key (saved in ZoneClearerDB.knownPets / ignoredStops)
--   source      : "VENDOR" | "DROP" | "QUEST"
--   mapID       : WoW uiMapID
--   x, y        : 0..100 zone map coordinates
--   name        : companion name
--   sourceName  : vendor, mob/area, or quest
--   faction     : "ALL" | "Alliance" | "Horde"
--   itemID      : carrier / crate item when known
--   spellID     : companion summon spell when known
--   speciesID   : battle-pet species ID when known
--   questID     : quest that rewards the companion
--   notes       : extra hint shown in tooltip / checklist

PetsData.ENTRIES = {
    -------------------------------------------------------------------------
    -- VENDOR
    -------------------------------------------------------------------------
    { id = "v_bombay", source = "VENDOR", mapID = 1429, x = 44.2, y = 53.4, name = "Bombay Cat", sourceName = "Donni Anthania", faction = "Alliance", itemID = 8485, spellID = 10673, speciesID = 40, notes = "Cat carrier sold in the hills east of Goldshire." },
    { id = "v_cornish", source = "VENDOR", mapID = 1429, x = 44.2, y = 53.4, name = "Cornish Rex Cat", sourceName = "Donni Anthania", faction = "Alliance", itemID = 8486, spellID = 10674, speciesID = 41 },
    { id = "v_orange_tabby", source = "VENDOR", mapID = 1429, x = 44.2, y = 53.4, name = "Orange Tabby Cat", sourceName = "Donni Anthania", faction = "Alliance", itemID = 8487, spellID = 10676, speciesID = 43 },
    { id = "v_silver_tabby", source = "VENDOR", mapID = 1429, x = 44.2, y = 53.4, name = "Silver Tabby Cat", sourceName = "Donni Anthania", faction = "Alliance", itemID = 8488, spellID = 10678, speciesID = 45 },
    { id = "v_snowshoe", source = "VENDOR", mapID = 1426, x = 63.1, y = 50.9, name = "Snowshoe Rabbit", sourceName = "Yarlyn Amberstill", faction = "Alliance", itemID = 8497, spellID = 10711, speciesID = 72, notes = "Amberstill Ranch, Dun Morogh." },
    { id = "v_hawk_owl", source = "VENDOR", mapID = 1457, x = 69.6, y = 45.9, name = "Hawk Owl", sourceName = "Shylenai", faction = "Alliance", itemID = 8501, spellID = 10706, speciesID = 67, notes = "Cenarion Enclave, Darnassus." },
    { id = "v_horned_owl", source = "VENDOR", mapID = 1457, x = 69.6, y = 45.9, name = "Great Horned Owl", sourceName = "Shylenai", faction = "Alliance", itemID = 8500, spellID = 10707, speciesID = 68 },
    { id = "v_white_kitten", source = "VENDOR", mapID = 1453, x = 46.7, y = 55.7, name = "White Kitten", sourceName = "Lil Timmy", faction = "Alliance", itemID = 8489, spellID = 10679, speciesID = 46, notes = "Stormwind City. Limited stock; Lil Timmy walks the canals and Trade District." },
    { id = "v_cockroach", source = "VENDOR", mapID = 1458, x = 67.6, y = 44.2, name = "Undercity Cockroach", sourceName = "Jeremiah Payson", faction = "Horde", itemID = 10393, spellID = 10688, speciesID = 55, notes = "Undercity, near the bank." },
    { id = "v_prairie", source = "VENDOR", mapID = 1456, x = 62.0, y = 58.4, name = "Brown Prairie Dog", sourceName = "Halpa", faction = "Horde", itemID = 10394, spellID = 10709, speciesID = 70, notes = "Thunder Bluff, central rise." },
    { id = "v_black_snake", source = "VENDOR", mapID = 1454, x = 33.8, y = 79.8, name = "Black Kingsnake", sourceName = "Xan'tish", faction = "Horde", itemID = 10360, spellID = 10714, speciesID = 75, notes = "Valley of Spirits, Orgrimmar." },
    { id = "v_brown_snake", source = "VENDOR", mapID = 1454, x = 33.8, y = 79.8, name = "Brown Snake", sourceName = "Xan'tish", faction = "Horde", itemID = 10361, spellID = 10716, speciesID = 77 },
    { id = "v_crimson_snake", source = "VENDOR", mapID = 1454, x = 33.8, y = 79.8, name = "Crimson Snake", sourceName = "Xan'tish", faction = "Horde", itemID = 10392, spellID = 10717, speciesID = 78 },
    { id = "v_cockatiel", source = "VENDOR", mapID = 1434, x = 28.1, y = 74.4, name = "Cockatiel", sourceName = "Narkk", faction = "ALL", itemID = 8496, spellID = 10680, speciesID = 47, notes = "Booty Bay, Stranglethorn Vale." },
    { id = "v_senegal", source = "VENDOR", mapID = 1434, x = 28.1, y = 74.4, name = "Senegal", sourceName = "Narkk", faction = "ALL", itemID = 8495, spellID = 10684, speciesID = 51, notes = "Booty Bay parrot vendor." },
    { id = "v_wood_frog", source = "VENDOR", mapID = 1412, x = 37.5, y = 44.1, name = "Wood Frog", sourceName = "Flik", faction = "ALL", itemID = 11027, spellID = 10703, speciesID = 64, notes = "Darkmoon Faire in Mulgore, southwest of Thunder Bluff. Limited stock while the faire is open." },
    { id = "v_wood_frog_elwynn", source = "VENDOR", mapID = 1429, x = 41.8, y = 68.1, name = "Wood Frog", sourceName = "Flik", faction = "ALL", itemID = 11027, spellID = 10703, speciesID = 64, notes = "Darkmoon Faire in Elwynn Forest, south of Goldshire. Limited stock while the faire is open." },
    { id = "v_prairie_wolf", source = "VENDOR", mapID = 1454, x = 70.6, y = 29.4, name = "Prairie Wolf Pup", sourceName = "Mayhoa Skyhoof", faction = "Horde", itemID = 277508, notes = "Orgrimmar, Valley of Honor. Forever vendor companion; limited stock." },

    -------------------------------------------------------------------------
    -- DROP
    -------------------------------------------------------------------------
    { id = "d_dark_whelp", source = "DROP", mapID = 1418, x = 48.6, y = 76.4, name = "Dark Whelpling", sourceName = "Scalding Whelp", faction = "ALL", itemID = 10822, spellID = 10695, speciesID = 56, notes = "Rare drop from whelps in the Badlands, especially Lethlor Ravine." },
    { id = "d_crimson_whelp", source = "DROP", mapID = 1437, x = 68.4, y = 48.2, name = "Crimson Whelpling", sourceName = "Crimson Whelp", faction = "ALL", itemID = 8499, spellID = 10697, speciesID = 58, notes = "Rare drop from Crimson Whelps near Grim Batol, Wetlands." },
    { id = "d_emerald_whelp", source = "DROP", mapID = 1435, x = 64.8, y = 54.6, name = "Emerald Whelpling", sourceName = "Dreaming Whelp", faction = "ALL", itemID = 8498, spellID = 10698, speciesID = 59, notes = "Rare drop from Dreaming Whelps in the Swamp of Sorrows." },
    { id = "d_azure_whelp", source = "DROP", mapID = 1452, x = 54.6, y = 53.0, name = "Azure Whelpling", sourceName = "Cobalt Whelp", faction = "ALL", itemID = 268503, spellID = 10696, speciesID = 57, notes = "Tiny Azure Whelpling drops from Cobalt Whelps, Cobalt Broodlings, and Spell Eaters around Mazthoril, Winterspring." },
    { id = "d_hyacinth", source = "DROP", mapID = 1434, x = 27.4, y = 69.6, name = "Hyacinth Macaw", sourceName = "Bloodsail Sea Dog", faction = "ALL", itemID = 8494, spellID = 10682, speciesID = 49, notes = "Very rare drop from Bloodsail pirates on the Stranglethorn coast." },
    { id = "d_greenwing", source = "DROP", mapID = 1436, x = 42.5, y = 71.7, name = "Green Wing Macaw", sourceName = "Defias Pirate", faction = "ALL", itemID = 8492, spellID = 10683, speciesID = 50, inDungeon = true, notes = "Rare drop from Defias Pirates in the Deadmines, Westfall." },
    { id = "d_oozeling", source = "DROP", mapID = 1449, x = 52.4, y = 28.6, name = "Disgusting Oozeling", sourceName = "Un'Goro ooze", faction = "ALL", itemID = 20769, spellID = 25162, speciesID = 114, notes = "Rare find inside Oozing Bags dropped by oozes. Un'Goro Crater is a reliable farm." },
    { id = "d_sprite_darter", source = "DROP", mapID = 1444, x = 56.2, y = 67.4, name = "Sprite Darter Hatchling", sourceName = "Sprite Darter", faction = "ALL", itemID = 11474, spellID = 15067, speciesID = 87, notes = "Sprite Darter Egg drops from Sprite Darters in Feralas." },
    { id = "d_black_tabby", source = "DROP", mapID = 1416, x = 23.9, y = 59.2, name = "Black Tabby Cat", sourceName = "Dalaran mages", faction = "ALL", itemID = 8491, spellID = 10675, speciesID = 42, notes = "Rare drop from Dalaran Shield Guards, Summoners, and Theurgists in the Alterac Mountains. Also drops in Hillsbrad and from Dalaran Spellscribe in Silverpine." },

    -------------------------------------------------------------------------
    -- QUEST
    -------------------------------------------------------------------------
    { id = "q_mech_chicken", source = "QUEST", mapID = 1434, x = 28.2, y = 76.2, name = "Mechanical Chicken", sourceName = "Oglethorpe Obnoticus", faction = "ALL", itemID = 10398, spellID = 12243, speciesID = 83, questID = 3721, notes = "Reward for An OOX of Your Own after the three OOX escorts. Turn in at Booty Bay." },
    { id = "q_sprite_egg", source = "QUEST", mapID = 1425, x = 14.2, y = 43.6, name = "Sprite Darter Egg", sourceName = "Becoming a Parent (Agnar Beastamer)", faction = "Alliance", itemID = 11474, spellID = 15067, speciesID = 87, questID = 4298, notes = "Alliance chain starts with Kindal Moonweaver in Feralas and ends with Agnar Beastamer in the Hinterlands." },
    { id = "q_worg_pup", source = "QUEST", mapID = 1428, x = 65.9, y = 21.9, name = "Worg Pup", sourceName = "Kibler's Exotic Pets (Kibler)", faction = "ALL", itemID = 12264, spellID = 15999, speciesID = 89, questID = 4729, notes = "Burning Steppes. Cage a Bloodaxe Worg Pup in Lower Blackrock Spire and return to Kibler." },
    { id = "q_smolderweb", source = "QUEST", mapID = 1428, x = 65.9, y = 21.9, name = "Smolderweb Hatchling", sourceName = "En-Ay-Es-Tee-Why (Kibler)", faction = "ALL", itemID = 12529, spellID = 16450, speciesID = 90, questID = 4862, notes = "Burning Steppes. Collect Spire Spider Eggs in Lower Blackrock Spire and return to Kibler." },
}

PetsData.BY_ID = {}
PetsData.BY_ITEM = {}
PetsData.BY_SPELL = {}
PetsData.BY_SPECIES = {}
for i = 1, #PetsData.ENTRIES do
    local e = PetsData.ENTRIES[i]
    PetsData.BY_ID[e.id] = e
    if e.itemID then PetsData.BY_ITEM[e.itemID] = e end
    if e.spellID then PetsData.BY_SPELL[e.spellID] = e end
    if e.speciesID then PetsData.BY_SPECIES[e.speciesID] = e end
end
PetsData.BY_MAP = {}
for i = 1, #PetsData.ENTRIES do
    local e = PetsData.ENTRIES[i]
    if e.mapID then
        local list = PetsData.BY_MAP[e.mapID]
        if not list then
            list = {}
            PetsData.BY_MAP[e.mapID] = list
        end
        list[#list + 1] = e
    end
end

local function Plain(value)
    if type(issecretvalue) == "function" and issecretvalue(value) then return nil end
    return value
end

local function SpellKnown(spellID)
    if not spellID then return false end
    if C_SpellBook and type(C_SpellBook.IsSpellKnown) == "function" then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID)
        if ok and known then return true end
    end
    if C_Spell and type(C_Spell.IsSpellKnown) == "function" then
        local ok, known = pcall(C_Spell.IsSpellKnown, spellID)
        if ok and known then return true end
    end
    if type(IsPlayerSpell) == "function" then
        local ok, known = pcall(IsPlayerSpell, spellID)
        if ok and known then return true end
    end
    return false
end

local function PlainCount(value)
    value = Plain(value)
    return tonumber(value) or 0
end

local function RawItemCount(itemID, includeBank)
    if not itemID then return 0 end
    if C_Item and type(C_Item.GetItemCount) == "function" then
        local ok, count = pcall(C_Item.GetItemCount, itemID, includeBank and true or false)
        if ok then return PlainCount(count) end
        ok, count = pcall(C_Item.GetItemCount, itemID)
        if ok then return PlainCount(count) end
    end
    if type(GetItemCount) == "function" then
        local ok, count = pcall(GetItemCount, itemID, includeBank and true or false)
        if ok then return PlainCount(count) end
    end
    return 0
end

function PetsData:BagCount(itemID)
    if ZC.RecipesData and ZC.RecipesData.BagCount then
        return ZC.RecipesData:BagCount(itemID)
    end
    return RawItemCount(itemID, false)
end

function PetsData:BankCount(itemID)
    if ZC.RecipesData and ZC.RecipesData.BankCount then
        return ZC.RecipesData:BankCount(itemID)
    end
    if not itemID then return 0 end
    local bags = self:BagCount(itemID)
    local liveBank = RawItemCount(itemID, true) - bags
    if liveBank < 0 then liveBank = 0 end
    local cache = (ZC.RecipesData and ZC.RecipesData.BankCache and ZC.RecipesData:BankCache())
        or (ZoneClearerDB and ZoneClearerDB.bankItems)
    local cached = 0
    if type(cache) == "table" then
        cached = tonumber(cache[itemID] or cache[tostring(itemID)]) or 0
    end
    if liveBank > 0 then return liveBank end
    return cached
end

function PetsData:StatusLabel(status)
    if status == "KNOWN" then return "[Known]" end
    if status == "BAG" then return "[In Bag]" end
    if status == "BANK" then return "[In Bank]" end
    return "Missing"
end

function PetsData:StatusColor(status)
    if status == "KNOWN" then return "|cFF77DD77" end
    if status == "BAG" then return "|cFFFFD100" end
    if status == "BANK" then return "|cFF73E6D9" end
    return "|cFFFFE8A3"
end

local function QuestDone(questID)
    if not questID then return false end
    if C_QuestLog and type(C_QuestLog.IsQuestFlaggedCompleted) == "function" then
        local ok, done = pcall(C_QuestLog.IsQuestFlaggedCompleted, questID)
        if ok and done then return true end
    end
    if type(IsQuestFlaggedCompleted) == "function" then
        local ok, done = pcall(IsQuestFlaggedCompleted, questID)
        if ok and done then return true end
    end
    return false
end

function PetsData:KnownCache()
    if not ZoneClearerDB then return {} end
    ZoneClearerDB.knownPets = ZoneClearerDB.knownPets or {}
    return ZoneClearerDB.knownPets
end

function PetsData:RememberOwned(entry)
    if not entry then return end
    self:KnownCache()[entry.id] = true
end

function PetsData:IsCachedOwned(entry)
    if not entry then return false end
    return self:KnownCache()[entry.id] == true
end

function PetsData:BeginOwnershipScan()
    self._ownedSpecies = nil
    self._companionSpells = nil
    self._companionNames = nil
end

local function EnsureJournalCache(self)
    if self._ownedSpecies then return self._ownedSpecies end
    local owned = {}
    if C_PetJournal and type(C_PetJournal.GetNumPets) == "function" then
        local ok, numPets = pcall(C_PetJournal.GetNumPets)
        if ok and type(numPets) == "number" and type(C_PetJournal.GetPetInfoByIndex) == "function" then
            for i = 1, numPets do
                local okI, petID, speciesID = pcall(C_PetJournal.GetPetInfoByIndex, i)
                if okI and speciesID then
                    local isOwned = true
                    if type(C_PetJournal.GetPetInfoByPetID) == "function" and petID then
                        local okP, _, _, flag = pcall(C_PetJournal.GetPetInfoByPetID, petID)
                        isOwned = okP and flag and true or false
                    end
                    if isOwned then owned[speciesID] = true end
                end
            end
        end
    end
    self._ownedSpecies = owned
    return owned
end

local function EnsureCompanionCache(self)
    if self._companionSpells then return end
    local spells, names = {}, {}
    if type(GetNumCompanions) == "function" and type(GetCompanionInfo) == "function" then
        local ok, n = pcall(GetNumCompanions, "CRITTER")
        if ok and type(n) == "number" then
            for i = 1, n do
                local okC, _, name, spellID = pcall(GetCompanionInfo, "CRITTER", i)
                if okC then
                    if spellID then spells[spellID] = true end
                    if type(name) == "string" then names[name] = true end
                end
            end
        end
    end
    self._companionSpells = spells
    self._companionNames = names
end

local function JournalOwns(entry)
    if not entry or not entry.speciesID then return false end
    return EnsureJournalCache(PetsData)[entry.speciesID] == true
end

local function CompanionListOwns(entry)
    if not entry then return false end
    EnsureCompanionCache(PetsData)
    if entry.spellID and PetsData._companionSpells[entry.spellID] then return true end
    if entry.name and PetsData._companionNames[entry.name] then return true end
    return false
end

function PetsData:IsLearned(entry)
    if not entry then return false end
    if self:IsCachedOwned(entry) then return true end
    if entry.spellID and SpellKnown(entry.spellID) then
        self:RememberOwned(entry)
        return true
    end
    if JournalOwns(entry) or CompanionListOwns(entry) then
        self:RememberOwned(entry)
        return true
    end
    if entry.questID and QuestDone(entry.questID) then
        self:RememberOwned(entry)
        return true
    end
    return false
end

-- KNOWN beats a spare carrier in bags or bank. BAG beats BANK.
function PetsData:GetStatus(entry)
    if not entry then return "MISSING" end
    if self:IsLearned(entry) then return "KNOWN" end
    if entry.itemID and self:BagCount(entry.itemID) > 0 then return "BAG" end
    if entry.itemID and self:BankCount(entry.itemID) > 0 then return "BANK" end
    return "MISSING"
end

-- Obtained for routing/progress: learned, or the carrier is already in bags or bank.
function PetsData:IsOwned(entry)
    local status = self:GetStatus(entry)
    return status == "KNOWN" or status == "BAG" or status == "BANK"
end

function PetsData:MarkOwned(entry, owned)
    if not entry then return end
    local cache = self:KnownCache()
    if owned then
        cache[entry.id] = true
    else
        cache[entry.id] = nil
    end
end

function PetsData:GetPlayerFaction()
    if not UnitFactionGroup then return nil end
    local ok, fac = pcall(UnitFactionGroup, "player")
    if not ok then return nil end
    return Plain(fac)
end

function PetsData:FactionOK(entry, faction)
    if not entry then return false end
    local fac = entry.faction or "ALL"
    if fac == "ALL" or fac == "Neutral" then return true end
    faction = faction or self:GetPlayerFaction()
    if not faction then return true end
    return fac == faction
end

function PetsData:SourceOK(entry, opts)
    opts = opts or {}
    local src = entry.source
    if src == "VENDOR" then return opts.petsVendor ~= false end
    if src == "DROP" then return opts.petsDrops ~= false end
    if src == "QUEST" then return opts.petsQuests ~= false end
    return true
end

function PetsData:GetEntriesForZone(mapID, faction, opts)
    opts = opts or {}
    local out = {}
    if not mapID then return out end
    local list = self.BY_MAP and self.BY_MAP[mapID]
    if not list then return out end
    for i = 1, #list do
        local e = list[i]
        if self:FactionOK(e, faction) then
            if not (e.inDungeon and opts.includeDungeons == false) then
                out[#out + 1] = e
            end
        end
    end
    return out
end

function PetsData:StopID(entry)
    return "pet_" .. tostring(entry.id)
end

function PetsData:SourceLabel(entry)
    if not entry then return "Pet" end
    if entry.source == "VENDOR" then return "Vendor" end
    if entry.source == "DROP" then return "Drop" end
    if entry.source == "QUEST" then return "Quest Reward" end
    return entry.source or "Pet"
end

function PetsData:BuildStop(entry, mapID)
    local src = self:SourceLabel(entry)
    return {
        id = self:StopID(entry),
        kind = "PET",
        petEntry = entry,
        questID = entry.questID,
        name = entry.name,
        sublabel = src .. ": " .. (entry.sourceName or "Unknown"),
        notes = entry.notes,
        badge = "PET",
        x = entry.x,
        y = entry.y,
        mapID = mapID or entry.mapID,
        source = entry.source,
    }
end

function PetsData:CountForZone(mapID, faction, opts)
    local entries = self:GetEntriesForZone(mapID, faction, opts)
    local total, owned, missing = 0, 0, 0
    for i = 1, #entries do
        local e = entries[i]
        if self:SourceOK(e, opts) then
            total = total + 1
            if self:IsOwned(e) then owned = owned + 1 else missing = missing + 1 end
        end
    end
    return owned, total, missing
end
