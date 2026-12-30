local addonName, ZC = ...

local TrainersData = {}
ZC.TrainersData = TrainersData

-- Notable Classic / WoW: Forever profession trainers and specializations.
-- Expert trainers teach through 150, Artisan through 225, Master through 300.
-- Gathering trainers teach every rank. Specializations require the matching
-- profession at the listed skill.
--
-- Fields:
--   id, name, profession, skillID, tier, tierCap, skillReq, mapID, x, y,
--   faction ("ALL"|"Alliance"|"Horde"), specSpell, notes

TrainersData.PROFESSIONS = {
    Alchemy = 171,
    Blacksmithing = 164,
    Cooking = 185,
    Enchanting = 333,
    Engineering = 202,
    ["First Aid"] = 129,
    Fishing = 356,
    Herbalism = 182,
    Leatherworking = 165,
    Mining = 186,
    Skinning = 393,
    Tailoring = 197,
}

TrainersData.ENTRIES = {
    -- Alchemy
    { id = "alc_kylanna", name = "Kylanna", profession = "Alchemy", skillID = 171, tier = "Expert Alchemy", tierCap = 150, skillReq = 125, mapID = 1440, x = 50.0, y = 67.0, faction = "Alliance", notes = "Silverwind Refuge, Ashenvale." },
    { id = "alc_narett", name = "Alchemist Narett", profession = "Alchemy", skillID = 171, tier = "Expert Alchemy", tierCap = 150, skillReq = 125, mapID = 1445, x = 64.0, y = 47.6, faction = "Alliance", notes = "Theramore Isle." },
    { id = "alc_hinott", name = "Serge Hinott", profession = "Alchemy", skillID = 171, tier = "Expert Alchemy", tierCap = 150, skillReq = 125, mapID = 1424, x = 61.6, y = 19.2, faction = "Horde", notes = "Tarren Mill, Hillsbrad Foothills." },
    { id = "alc_jaxin", name = "Jaxin Chong", profession = "Alchemy", skillID = 171, tier = "Expert Alchemy", tierCap = 150, skillReq = 125, mapID = 1434, x = 28.0, y = 78.0, faction = "ALL", notes = "Booty Bay." },
    { id = "alc_ainethil", name = "Ainethil", profession = "Alchemy", skillID = 171, tier = "Artisan Alchemy", tierCap = 225, skillReq = 200, mapID = 1457, x = 55.4, y = 24.0, faction = "Alliance", notes = "Craftsmen's Terrace, Darnassus." },
    { id = "alc_halsey", name = "Doctor Herbert Halsey", profession = "Alchemy", skillID = 171, tier = "Artisan Alchemy", tierCap = 225, skillReq = 200, mapID = 1458, x = 47.8, y = 73.2, faction = "Horde", notes = "Apothecarium, Undercity." },
    { id = "alc_kylanna_m", name = "Kylanna Windwhisper", profession = "Alchemy", skillID = 171, tier = "Master Alchemy", tierCap = 300, skillReq = 275, mapID = 1444, x = 32.6, y = 43.8, faction = "Alliance", notes = "Feathermoon Stronghold, Feralas." },
    { id = "alc_rogvar", name = "Rogvar", profession = "Alchemy", skillID = 171, tier = "Master Alchemy", tierCap = 300, skillReq = 275, mapID = 1435, x = 48.4, y = 55.6, faction = "Horde", notes = "Stonard, Swamp of Sorrows." },

    -- Blacksmithing
    { id = "bs_clarise", name = "Clarise Gnarltree", profession = "Blacksmithing", skillID = 164, tier = "Expert Blacksmithing", tierCap = 150, skillReq = 125, mapID = 1431, x = 74.0, y = 48.6, faction = "Alliance", notes = "Darkshire, Duskwood." },
    { id = "bs_snarl", name = "Snarl", profession = "Blacksmithing", skillID = 164, tier = "Expert Blacksmithing", tierCap = 150, skillReq = 125, mapID = 1454, x = 82.2, y = 23.0, faction = "Horde", notes = "Valley of Honor, Orgrimmar." },
    { id = "bs_bengus", name = "Bengus Deepforge", profession = "Blacksmithing", skillID = 164, tier = "Artisan Blacksmithing", tierCap = 225, skillReq = 200, mapID = 1455, x = 52.6, y = 40.8, faction = "Alliance", notes = "Great Forge, Ironforge." },
    { id = "bs_saru", name = "Saru Steelfury", profession = "Blacksmithing", skillID = 164, tier = "Artisan Blacksmithing", tierCap = 225, skillReq = 200, mapID = 1454, x = 82.4, y = 23.6, faction = "Horde", notes = "Burning Anvil, Orgrimmar." },
    { id = "bs_brikk", name = "Brikk Keencraft", profession = "Blacksmithing", skillID = 164, tier = "Master Blacksmithing", tierCap = 300, skillReq = 275, mapID = 1434, x = 29.0, y = 75.4, faction = "ALL", notes = "Booty Bay. Only Classic Artisan-to-Master blacksmith trainer." },
    { id = "bs_grumnus", name = "Grumnus Steelshaper", profession = "Blacksmithing", skillID = 164, tier = "Armorsmith", tierCap = 300, skillReq = 200, mapID = 1455, x = 51.0, y = 42.2, faction = "Alliance", specSpell = 9788, notes = "Armorsmith specialization, Ironforge." },
    { id = "bs_okothos", name = "Okothos Ironrager", profession = "Blacksmithing", skillID = 164, tier = "Armorsmith", tierCap = 300, skillReq = 200, mapID = 1454, x = 79.8, y = 23.8, faction = "Horde", specSpell = 9788, notes = "Armorsmith specialization, Orgrimmar." },
    { id = "bs_ironus", name = "Ironus Coldsteel", profession = "Blacksmithing", skillID = 164, tier = "Weaponsmith", tierCap = 300, skillReq = 200, mapID = 1455, x = 50.2, y = 43.4, faction = "Alliance", specSpell = 9787, notes = "Weaponsmith specialization, Ironforge." },
    { id = "bs_borgosh", name = "Borgosh Corebender", profession = "Blacksmithing", skillID = 164, tier = "Weaponsmith", tierCap = 300, skillReq = 200, mapID = 1454, x = 79.6, y = 23.6, faction = "Horde", specSpell = 9787, notes = "Weaponsmith specialization, Orgrimmar." },
    { id = "bs_kilram", name = "Kilram", profession = "Blacksmithing", skillID = 164, tier = "Master Axesmith", tierCap = 300, skillReq = 250, mapID = 1452, x = 61.2, y = 37.0, faction = "ALL", notes = "Everlook, Winterspring." },
    { id = "bs_lilith", name = "Lilith the Lithe", profession = "Blacksmithing", skillID = 164, tier = "Master Hammersmith", tierCap = 300, skillReq = 250, mapID = 1452, x = 61.2, y = 37.2, faction = "ALL", notes = "Everlook, Winterspring." },
    { id = "bs_seril", name = "Seril Scourgebane", profession = "Blacksmithing", skillID = 164, tier = "Master Swordsmith", tierCap = 300, skillReq = 250, mapID = 1452, x = 61.2, y = 37.2, faction = "ALL", notes = "Everlook, Winterspring." },

    -- Enchanting
    { id = "ench_kitta", name = "Kitta Firewind", profession = "Enchanting", skillID = 333, tier = "Artisan Enchanting", tierCap = 225, skillReq = 200, mapID = 1429, x = 64.8, y = 70.6, faction = "Alliance", notes = "Tower of Azora, Elwynn Forest." },
    { id = "ench_hgarth", name = "Hgarth", profession = "Enchanting", skillID = 333, tier = "Artisan Enchanting", tierCap = 225, skillReq = 200, mapID = 1442, x = 49.2, y = 57.2, faction = "Horde", notes = "Sun Rock Retreat, Stonetalon Mountains." },
    { id = "ench_annora", name = "Annora", profession = "Enchanting", skillID = 333, tier = "Master Enchanting", tierCap = 300, skillReq = 275, mapID = 1418, x = 42.0, y = 35.0, faction = "ALL", inDungeon = true, notes = "Uldaman, Badlands. Follows the Dungeon/Raid filter." },
    { id = "ench_xylinnia", name = "Xylinnia Starshine", profession = "Enchanting", skillID = 333, tier = "Expert Enchanting", tierCap = 150, skillReq = 125, mapID = 1444, x = 31.6, y = 44.2, faction = "Alliance", notes = "Feathermoon Stronghold." },

    -- Engineering
    { id = "eng_finbus", name = "Finbus Geargrind", profession = "Engineering", skillID = 202, tier = "Expert Engineering", tierCap = 150, skillReq = 125, mapID = 1431, x = 77.4, y = 48.6, faction = "Alliance", notes = "Darkshire." },
    { id = "eng_nogg", name = "Nogg", profession = "Engineering", skillID = 202, tier = "Expert Engineering", tierCap = 150, skillReq = 125, mapID = 1454, x = 75.8, y = 25.2, faction = "Horde", notes = "Valley of Honor, Orgrimmar." },
    { id = "eng_springspindle", name = "Springspindle Fizzlegear", profession = "Engineering", skillID = 202, tier = "Artisan Engineering", tierCap = 225, skillReq = 200, mapID = 1455, x = 68.4, y = 45.4, faction = "Alliance", notes = "Tinker Town, Ironforge." },
    { id = "eng_roxxik", name = "Roxxik", profession = "Engineering", skillID = 202, tier = "Artisan Engineering", tierCap = 225, skillReq = 200, mapID = 1454, x = 76.2, y = 25.0, faction = "Horde", notes = "Orgrimmar." },
    { id = "eng_buzzek", name = "Buzzek Bracketswing", profession = "Engineering", skillID = 202, tier = "Master Engineering", tierCap = 300, skillReq = 275, mapID = 1446, x = 52.4, y = 27.8, faction = "ALL", notes = "Gadgetzan, Tanaris." },
    { id = "eng_nixx", name = "Nixx Sprocketspring", profession = "Engineering", skillID = 202, tier = "Goblin Engineering", tierCap = 300, skillReq = 200, mapID = 1446, x = 52.5, y = 27.3, faction = "ALL", specSpell = 20222, notes = "Goblin Engineering specialization, Gadgetzan." },
    { id = "eng_vazario", name = "Vazario Linkgrease", profession = "Engineering", skillID = 202, tier = "Goblin Engineering", tierCap = 300, skillReq = 200, mapID = 1413, x = 62.6, y = 36.2, faction = "ALL", specSpell = 20222, notes = "Goblin Engineering, Ratchet." },
    { id = "eng_oglethorpe", name = "Oglethorpe Obnoticus", profession = "Engineering", skillID = 202, tier = "Gnomish Engineering", tierCap = 300, skillReq = 200, mapID = 1434, x = 28.4, y = 76.8, faction = "ALL", specSpell = 20219, notes = "Gnomish Engineering specialization, Booty Bay." },
    { id = "eng_tinkmaster", name = "Tinkmaster Overspark", profession = "Engineering", skillID = 202, tier = "Gnomish Engineering", tierCap = 300, skillReq = 200, mapID = 1455, x = 69.8, y = 50.2, faction = "Alliance", specSpell = 20219, notes = "Gnomish Engineering, Ironforge." },

    -- Leatherworking
    { id = "lw_aayndia", name = "Aayndia Floralwind", profession = "Leatherworking", skillID = 165, tier = "Expert Leatherworking", tierCap = 150, skillReq = 125, mapID = 1440, x = 35.6, y = 52.0, faction = "Alliance", notes = "Astranaar, Ashenvale." },
    { id = "lw_brawn", name = "Brawn", profession = "Leatherworking", skillID = 165, tier = "Expert Leatherworking", tierCap = 150, skillReq = 125, mapID = 1434, x = 32.2, y = 28.0, faction = "Horde", notes = "Grom'gol Base Camp." },
    { id = "lw_telonis", name = "Telonis", profession = "Leatherworking", skillID = 165, tier = "Artisan Leatherworking", tierCap = 225, skillReq = 200, mapID = 1457, x = 64.4, y = 21.6, faction = "Alliance", notes = "Darnassus." },
    { id = "lw_una", name = "Una", profession = "Leatherworking", skillID = 165, tier = "Artisan Leatherworking", tierCap = 225, skillReq = 200, mapID = 1456, x = 41.6, y = 42.6, faction = "Horde", notes = "Thunder Bluff." },
    { id = "lw_drakk", name = "Drakk Stonehand", profession = "Leatherworking", skillID = 165, tier = "Master Leatherworking", tierCap = 300, skillReq = 275, mapID = 1425, x = 13.4, y = 43.4, faction = "Alliance", notes = "Aerie Peak, The Hinterlands." },
    { id = "lw_hahrana", name = "Hahrana Ironhide", profession = "Leatherworking", skillID = 165, tier = "Master Leatherworking", tierCap = 300, skillReq = 275, mapID = 1444, x = 74.4, y = 43.0, faction = "Horde", notes = "Camp Mojache, Feralas." },
    { id = "lw_peter", name = "Peter Galen", profession = "Leatherworking", skillID = 165, tier = "Dragonscale Leatherworking", tierCap = 300, skillReq = 225, mapID = 1447, x = 37.6, y = 65.4, faction = "Alliance", specSpell = 10656, notes = "Dragonscale specialization, Azshara." },
    { id = "lw_thorkaf", name = "Thorkaf Dragoneye", profession = "Leatherworking", skillID = 165, tier = "Dragonscale Leatherworking", tierCap = 300, skillReq = 225, mapID = 1418, x = 62.6, y = 57.4, faction = "Horde", specSpell = 10656, notes = "Dragonscale specialization, Badlands." },
    { id = "lw_sarah", name = "Sarah Tanner", profession = "Leatherworking", skillID = 165, tier = "Elemental Leatherworking", tierCap = 300, skillReq = 225, mapID = 1427, x = 63.6, y = 75.8, faction = "Alliance", specSpell = 10658, notes = "Elemental Leatherworking, Searing Gorge." },
    { id = "lw_brumn", name = "Brumn Winterhoof", profession = "Leatherworking", skillID = 165, tier = "Elemental Leatherworking", tierCap = 300, skillReq = 225, mapID = 1417, x = 28.0, y = 45.0, faction = "Horde", specSpell = 10658, notes = "Elemental Leatherworking, Arathi Highlands." },
    { id = "lw_caryssia", name = "Caryssia Moonhunter", profession = "Leatherworking", skillID = 165, tier = "Tribal Leatherworking", tierCap = 300, skillReq = 225, mapID = 1444, x = 7.6, y = 43.6, faction = "Alliance", specSpell = 10660, notes = "Tribal Leatherworking, Thalanaar, Feralas." },
    { id = "lw_sejib", name = "Se'Jib", profession = "Leatherworking", skillID = 165, tier = "Tribal Leatherworking", tierCap = 300, skillReq = 225, mapID = 1434, x = 36.6, y = 34.2, faction = "Horde", specSpell = 10660, notes = "Tribal Leatherworking, Stranglethorn Vale." },

    -- Tailoring
    { id = "tail_georgio", name = "Georgio Bolero", profession = "Tailoring", skillID = 197, tier = "Artisan Tailoring", tierCap = 225, skillReq = 200, mapID = 1453, x = 53.2, y = 81.6, faction = "Alliance", notes = "Mage Quarter, Stormwind." },
    { id = "tail_josef", name = "Josef Gregorian", profession = "Tailoring", skillID = 197, tier = "Artisan Tailoring", tierCap = 225, skillReq = 200, mapID = 1458, x = 70.6, y = 30.2, faction = "Horde", notes = "Magic Quarter, Undercity." },
    { id = "tail_timothy", name = "Timothy Worthington", profession = "Tailoring", skillID = 197, tier = "Master Tailoring", tierCap = 300, skillReq = 275, mapID = 1445, x = 66.2, y = 51.6, faction = "Alliance", notes = "Theramore Isle." },
    { id = "tail_daryl", name = "Daryl Stack", profession = "Tailoring", skillID = 197, tier = "Master Tailoring", tierCap = 300, skillReq = 275, mapID = 1424, x = 63.6, y = 20.8, faction = "Horde", notes = "Tarren Mill." },
    { id = "tail_jalane", name = "Jalane Ayrole", profession = "Tailoring", skillID = 197, tier = "Shadoweave Tailoring", tierCap = 300, skillReq = 225, mapID = 1453, x = 38.6, y = 26.6, faction = "Alliance", notes = "Shadoweave specialization, Stormwind." },
    { id = "tail_josephine", name = "Josephine Lister", profession = "Tailoring", skillID = 197, tier = "Shadoweave Tailoring", tierCap = 300, skillReq = 225, mapID = 1458, x = 86.6, y = 22.2, faction = "Horde", notes = "Shadoweave specialization, Undercity." },
    { id = "tail_grarnik", name = "Grarnik Goodstitch", profession = "Tailoring", skillID = 197, tier = "Expert Tailoring", tierCap = 150, skillReq = 125, mapID = 1434, x = 28.6, y = 76.8, faction = "ALL", notes = "Booty Bay." },

    -- Cooking / First Aid / Fishing
    { id = "cook_dirge", name = "Dirge Quikcleave", profession = "Cooking", skillID = 185, tier = "Artisan Cooking", tierCap = 225, skillReq = 200, mapID = 1446, x = 52.6, y = 28.0, faction = "ALL", notes = "Gadgetzan. Artisan cooking trainer and recipe quests." },
    { id = "cook_shandrina", name = "Shandrina", profession = "Cooking", skillID = 185, tier = "Expert Cooking", tierCap = 150, skillReq = 125, mapID = 1440, x = 49.6, y = 67.0, faction = "Alliance", notes = "Ashenvale." },
    { id = "cook_zamja", name = "Zamja", profession = "Cooking", skillID = 185, tier = "Expert Cooking", tierCap = 150, skillReq = 125, mapID = 1454, x = 57.4, y = 53.6, faction = "Horde", notes = "Orgrimmar." },
    { id = "fa_doctor_gustaf", name = "Doctor Gustaf VanHowzen", profession = "First Aid", skillID = 129, tier = "Artisan First Aid", tierCap = 225, skillReq = 200, mapID = 1445, x = 67.8, y = 48.8, faction = "Alliance", notes = "Theramore. Artisan First Aid trainer." },
    { id = "fa_doctor_gregory", name = "Doctor Gregory Victor", profession = "First Aid", skillID = 129, tier = "Artisan First Aid", tierCap = 225, skillReq = 200, mapID = 1417, x = 73.4, y = 36.8, faction = "Horde", notes = "Hammerfall, Arathi Highlands." },
    { id = "fish_old_mann", name = "Old Man Heming", profession = "Fishing", skillID = 356, tier = "Fishing Trainer", tierCap = 300, skillReq = 1, mapID = 1434, x = 27.4, y = 77.0, faction = "ALL", notes = "Booty Bay. Fishing trainer." },
    { id = "fish_arnold", name = "Arnold Leland", profession = "Fishing", skillID = 356, tier = "Fishing Trainer", tierCap = 300, skillReq = 1, mapID = 1453, x = 54.8, y = 69.6, faction = "Alliance", notes = "Stormwind canals." },
    { id = "fish_lau", name = "Lau'Tiki", profession = "Fishing", skillID = 356, tier = "Fishing Trainer", tierCap = 300, skillReq = 1, mapID = 1411, x = 53.0, y = 81.0, faction = "Horde", notes = "Sen'jin Village, Durotar." },

    -- Gathering: notable zone trainers (they teach every rank)
    { id = "herb_cylania", name = "Cylania Rootstalker", profession = "Herbalism", skillID = 182, tier = "Herbalism Trainer", tierCap = 300, skillReq = 1, mapID = 1440, x = 50.0, y = 67.0, faction = "Alliance", notes = "Silverwind Refuge." },
    { id = "herb_ruw", name = "Ruw", profession = "Herbalism", skillID = 182, tier = "Herbalism Trainer", tierCap = 300, skillReq = 1, mapID = 1444, x = 76.0, y = 42.2, faction = "Horde", notes = "Camp Mojache." },
    { id = "herb_flora", name = "Flora Silverwind", profession = "Herbalism", skillID = 182, tier = "Herbalism Trainer", tierCap = 300, skillReq = 1, mapID = 1434, x = 27.8, y = 77.2, faction = "ALL", notes = "Booty Bay." },
    { id = "mine_matt", name = "Matt Johnson", profession = "Mining", skillID = 186, tier = "Mining Trainer", tierCap = 300, skillReq = 1, mapID = 1431, x = 74.2, y = 49.2, faction = "Alliance", notes = "Darkshire." },
    { id = "mine_johan", name = "Johan Focht", profession = "Mining", skillID = 186, tier = "Mining Trainer", tierCap = 300, skillReq = 1, mapID = 1421, x = 43.2, y = 40.6, faction = "Horde", notes = "The Sepulcher." },
    { id = "skin_wilma", name = "Wilma Ranthal", profession = "Skinning", skillID = 393, tier = "Skinning Trainer", tierCap = 300, skillReq = 1, mapID = 1433, x = 88.8, y = 71.0, faction = "Alliance", notes = "Redridge Mountains, east of Render's Valley." },
    { id = "skin_dranh", name = "Dranh", profession = "Skinning", skillID = 393, tier = "Skinning Trainer", tierCap = 300, skillReq = 1, mapID = 1413, x = 45.0, y = 59.2, faction = "Horde", notes = "Camp Taurajo." },
    { id = "skin_malux", name = "Malux", profession = "Skinning", skillID = 393, tier = "Skinning Trainer", tierCap = 300, skillReq = 1, mapID = 1443, x = 23.2, y = 69.8, faction = "Horde", notes = "Shadowprey Village, Desolace." },
}

TrainersData.BY_ID = {}
TrainersData.BY_MAP = {}
for i = 1, #TrainersData.ENTRIES do
    local e = TrainersData.ENTRIES[i]
    TrainersData.BY_ID[e.id] = e
    if e.mapID then
        local list = TrainersData.BY_MAP[e.mapID]
        if not list then
            list = {}
            TrainersData.BY_MAP[e.mapID] = list
        end
        list[#list + 1] = e
    end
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

function TrainersData:GetProfessionRank(profession)
    local skillID = self.PROFESSIONS[profession]
    if not skillID then return nil end
    if ZC.QuestData and ZC.QuestData.GetPlayerSkillRank then
        local ok, rank = pcall(ZC.QuestData.GetPlayerSkillRank, ZC.QuestData, skillID)
        if ok and rank ~= nil then return rank end
    end
    return nil
end

function TrainersData:PlayerHasProfession(profession)
    local rank = self:GetProfessionRank(profession)
    if rank == nil then return nil end
    return rank > 0
end

function TrainersData:KnownCache()
    if not ZoneClearerDB then return {} end
    ZoneClearerDB.knownTrainers = ZoneClearerDB.knownTrainers or {}
    return ZoneClearerDB.knownTrainers
end

function TrainersData:MarkDone(entry, done)
    if not entry then return end
    local cache = self:KnownCache()
    if done then cache[entry.id] = true else cache[entry.id] = nil end
end

function TrainersData:Status(entry)
    if not entry then return "unknown" end
    if self:KnownCache()[entry.id] then return "done" end
    if entry.specSpell and SpellKnown(entry.specSpell) then
        self:MarkDone(entry, true)
        return "done"
    end
    local rank = self:GetProfessionRank(entry.profession)
    if type(rank) == "number" and entry.tierCap and rank > entry.tierCap and not entry.specSpell then
        return "outgrown"
    end
    if type(rank) == "number" and rank <= 0 then
        return "untrained"
    end
    return "available"
end

function TrainersData:CanTrainNow(entry)
    if not entry or self:IsComplete(entry) then return false end
    local rank = self:GetProfessionRank(entry.profession)
    if type(rank) ~= "number" or rank <= 0 then return false end
    local need = tonumber(entry.skillReq) or 1
    local cap = tonumber(entry.tierCap) or 300
    return rank >= need and rank < cap
end

function TrainersData:IsComplete(entry)
    local status = self:Status(entry)
    return status == "done" or status == "outgrown"
end

function TrainersData:GetPlayerFaction()
    if not UnitFactionGroup then return nil end
    local ok, fac = pcall(UnitFactionGroup, "player")
    if not ok then return nil end
    return fac
end

function TrainersData:FactionOK(entry, faction)
    if not entry then return false end
    local fac = entry.faction or "ALL"
    if fac == "ALL" or fac == "Neutral" then return true end
    faction = faction or self:GetPlayerFaction()
    if not faction then return true end
    return fac == faction
end

function TrainersData:NormalizeProfessionFilter(filter)
    if filter == nil or filter == true or filter == "mine" then return "mine" end
    if filter == false or filter == "all" then return "all" end
    if type(filter) == "string" and self.PROFESSIONS[filter] then return filter end
    return "mine"
end

function TrainersData:ProfessionOK(entry, filter)
    if not entry then return false end
    filter = self:NormalizeProfessionFilter(filter)
    if filter == "all" then return true end
    if filter ~= "mine" then
        return entry.profession == filter
    end
    local has = self:PlayerHasProfession(entry.profession)
    if has == nil then return true end
    return has
end

function TrainersData:GetEntriesForZone(mapID, faction, opts)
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

function TrainersData:StopID(entry)
    return "trainer_" .. tostring(entry.id)
end

function TrainersData:BuildStop(entry, mapID)
    return {
        id = self:StopID(entry),
        kind = "TRAINER",
        trainerEntry = entry,
        name = entry.name,
        sublabel = (entry.tier or entry.profession or "Trainer") .. " — " .. (entry.profession or ""),
        notes = entry.notes,
        badge = "TRAINER",
        x = entry.x,
        y = entry.y,
        mapID = mapID or entry.mapID,
        profession = entry.profession,
        tier = entry.tier,
    }
end

function TrainersData:CountForZone(mapID, faction, opts)
    local entries = self:GetEntriesForZone(mapID, faction, opts)
    local total, done = 0, 0
    for i = 1, #entries do
        local e = entries[i]
        local profFilter = opts.trainersProfession
        if profFilter == nil then profFilter = opts.trainersMyProfOnly ~= false end
        if self:ProfessionOK(e, profFilter) then
            total = total + 1
            if self:IsComplete(e) then done = done + 1 end
        end
    end
    return done, total
end
