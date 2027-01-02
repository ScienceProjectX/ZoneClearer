local addonName, ZC = ...

local RecipesData = {}
ZC.RecipesData = RecipesData

-- Zone-unique Classic / WoW: Forever profession recipes.
-- Sources: Wowhead Classic vendor guides, Classic limited-supply vendor tables,
-- and verified quest/drop records (checked Dec 2026).
--
-- Fields:
--   id          : unique string key (saved in ZoneClearerDB.knownRecipes / ignoredStops)
--   source      : "VENDOR" | "DROP" | "QUEST"
--   mapID       : WoW uiMapID
--   x, y        : 0..100 zone map coordinates. Omitted for a world drop.
--   worldDrop   : true when the recipe has no fixed place to walk to
--   name        : recipe / pattern / formula / plans title
--   sourceName  : vendor, mob/area, or quest giver
--   faction     : "ALL" | "Alliance" | "Horde"
--   profession  : Alchemy | Blacksmithing | Cooking | Enchanting | Engineering | First Aid | Leatherworking | Tailoring
--   skillID     : Classic skill line ID
--   skillReq    : skill required to learn the recipe
--   itemID      : recipe item ID
--   spellID     : taught spell ID when known
--   questID     : quest that rewards or teaches the recipe
--   limited     : vendor restocks slowly / limited stock
--   inDungeon   : follows the Dungeon/Raid/PvP filter
--   notes       : extra hint shown in tooltip / checklist

RecipesData.PROFESSIONS = {
    Alchemy = 171,
    Blacksmithing = 164,
    Cooking = 185,
    Enchanting = 333,
    Engineering = 202,
    ["First Aid"] = 129,
    Leatherworking = 165,
    Tailoring = 197,
}

RecipesData.ENTRIES = {
    -------------------------------------------------------------------------
    -- VENDOR: Alchemy (limited-supply / zone-exclusive)
    -------------------------------------------------------------------------
    { id = "v_holy_kzixx", source = "VENDOR", mapID = 1431, x = 81.8, y = 19.8, name = "Recipe: Holy Protection Potion", sourceName = "Kzixx", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 100, itemID = 6053, spellID = 7255, limited = true, notes = "Limited stock on the Duskwood road toward Redridge." },
    { id = "v_holy_xandar", source = "VENDOR", mapID = 1432, x = 82.6, y = 63.4, name = "Recipe: Holy Protection Potion", sourceName = "Xandar Goodbeard", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 100, itemID = 6053, spellID = 7255, limited = true, notes = "Farstrider Lodge, Loch Modan. Limited stock." },
    { id = "v_holy_hula", source = "VENDOR", mapID = 1413, x = 51.4, y = 30.2, name = "Recipe: Holy Protection Potion", sourceName = "Hula'mahi", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 100, itemID = 6053, spellID = 7255, limited = true, notes = "Crossroads, The Barrens. Limited stock." },
    { id = "v_rage_xandar", source = "VENDOR", mapID = 1432, x = 82.6, y = 63.4, name = "Recipe: Rage Potion", sourceName = "Xandar Goodbeard", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 60, itemID = 5640, spellID = 6617, limited = true },
    { id = "v_rage_defias", source = "VENDOR", mapID = 1436, x = 43.4, y = 66.8, name = "Recipe: Rage Potion", sourceName = "Defias Profiteer", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 60, itemID = 5640, spellID = 6617, limited = true, notes = "Moonbrook, Westfall. Limited stock." },
    { id = "v_rage_hagrus", source = "VENDOR", mapID = 1454, x = 46.0, y = 45.7, name = "Recipe: Rage Potion", sourceName = "Hagrus", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 60, itemID = 5640, spellID = 6617, limited = true, notes = "Cleft of Shadow, Orgrimmar." },
    { id = "v_rage_ranik", source = "VENDOR", mapID = 1413, x = 62.0, y = 38.6, name = "Recipe: Rage Potion", sourceName = "Ranik", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 60, itemID = 5640, spellID = 6617, limited = true, notes = "Ratchet. Limited stock." },
    { id = "v_shadowprot_harklan", source = "VENDOR", mapID = 1440, x = 50.6, y = 67.0, name = "Recipe: Shadow Protection Potion", sourceName = "Harklan Moongrove", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 135, itemID = 6056, spellID = 7258, limited = true, notes = "Silverwind Refuge, Ashenvale." },
    { id = "v_shadowprot_chris", source = "VENDOR", mapID = 1424, x = 62.2, y = 19.0, name = "Recipe: Shadow Protection Potion", sourceName = "Christoph Jeffcoat", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 135, itemID = 6056, spellID = 7258, limited = true, notes = "Tarren Mill, Hillsbrad Foothills." },
    { id = "v_free_ulthir", source = "VENDOR", mapID = 1457, x = 55.8, y = 24.6, name = "Recipe: Free Action Potion", sourceName = "Ulthir", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 150, itemID = 5642, spellID = 6624, limited = true, notes = "Craftsmen's Terrace, Darnassus." },
    { id = "v_free_soolie", source = "VENDOR", mapID = 1455, x = 66.6, y = 54.8, name = "Recipe: Free Action Potion", sourceName = "Soolie Berryfizz", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 150, itemID = 5642, spellID = 6624, limited = true, notes = "Tinker Town, Ironforge." },
    { id = "v_free_korgeld", source = "VENDOR", mapID = 1454, x = 56.2, y = 34.2, name = "Recipe: Free Action Potion", sourceName = "Kor'geld", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 150, itemID = 5642, spellID = 6624, limited = true, notes = "The Drag, Orgrimmar." },
    { id = "v_fire_nandar", source = "VENDOR", mapID = 1424, x = 50.8, y = 57.0, name = "Recipe: Fire Protection Potion", sourceName = "Nandar Branson", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 165, itemID = 6055, spellID = 7256, limited = true, notes = "Southshore, Hillsbrad Foothills." },
    { id = "v_fire_jeeda", source = "VENDOR", mapID = 1442, x = 47.6, y = 61.6, name = "Recipe: Fire Protection Potion", sourceName = "Jeeda", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 165, itemID = 6055, spellID = 7256, limited = true, notes = "Sun Rock Retreat, Stonetalon Mountains." },
    { id = "v_shadowoil_bliztik", source = "VENDOR", mapID = 1431, x = 18.0, y = 54.4, name = "Recipe: Shadow Oil", sourceName = "Bliztik", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 165, itemID = 6068, spellID = 3448, limited = true, notes = "Raven Hill, Duskwood." },
    { id = "v_shadowoil_montarr", source = "VENDOR", mapID = 1441, x = 45.2, y = 50.8, name = "Recipe: Shadow Oil", sourceName = "Montarr", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 165, itemID = 6068, spellID = 3448, limited = true, notes = "Freewind Post, Thousand Needles." },
    { id = "v_greatrage_ulthir", source = "VENDOR", mapID = 1457, x = 55.8, y = 24.6, name = "Recipe: Great Rage Potion", sourceName = "Ulthir", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 175, itemID = 5643, spellID = 6618, limited = true },
    { id = "v_greatrage_hagrus", source = "VENDOR", mapID = 1454, x = 46.0, y = 45.7, name = "Recipe: Great Rage Potion", sourceName = "Hagrus", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 175, itemID = 5643, spellID = 6618, limited = true },
    { id = "v_frostprot_drovnar", source = "VENDOR", mapID = 1417, x = 46.2, y = 47.2, name = "Recipe: Frost Protection Potion", sourceName = "Drovnar Strongbrew", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 190, itemID = 6054, spellID = 7259, limited = true, notes = "Refuge Pointe, Arathi Highlands." },
    { id = "v_frostprot_glyx", source = "VENDOR", mapID = 1434, x = 28.0, y = 78.0, name = "Recipe: Frost Protection Potion", sourceName = "Glyx Brewright", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 190, itemID = 6054, spellID = 7259, limited = true, notes = "Booty Bay." },
    { id = "v_nature_glyx", source = "VENDOR", mapID = 1434, x = 28.0, y = 78.0, name = "Recipe: Nature Protection Potion", sourceName = "Glyx Brewright", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 190, itemID = 6057, spellID = 7257, limited = true, notes = "Booty Bay. Limited stock." },
    { id = "v_nature_pestle", source = "VENDOR", mapID = 1446, x = 50.9, y = 27.0, name = "Recipe: Nature Protection Potion", sourceName = "Alchemist Pestlezugg", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 190, itemID = 6057, spellID = 7257, limited = true, notes = "Gadgetzan. Limited stock." },
    { id = "v_nature_logannas", source = "VENDOR", mapID = 1444, x = 32.6, y = 42.8, name = "Recipe: Nature Protection Potion", sourceName = "Logannas", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 190, itemID = 6057, spellID = 7257, limited = true, notes = "Feathermoon Stronghold." },
    { id = "v_nature_bronk", source = "VENDOR", mapID = 1444, x = 76.0, y = 43.2, name = "Recipe: Nature Protection Potion", sourceName = "Bronk", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 190, itemID = 6057, spellID = 7257, limited = true, notes = "Camp Mojache." },
    { id = "v_frostoil_brokin", source = "VENDOR", mapID = 1416, x = 38.2, y = 38.8, name = "Recipe: Frost Oil", sourceName = "Bro'kin", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 200, itemID = 14634, spellID = 3454, limited = true, notes = "Inside the ruined castle, Alterac Mountains." },
    { id = "v_transmute_mithril", source = "VENDOR", mapID = 1446, x = 50.9, y = 27.0, name = "Recipe: Transmute Mithril to Truesilver", sourceName = "Alchemist Pestlezugg", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 225, itemID = 9305, spellID = 11480, limited = true, notes = "Gadgetzan. Limited stock; Transmute Iron to Gold and Transmute Arcanite are unlimited here." },
    { id = "v_transmute_iron", source = "VENDOR", mapID = 1446, x = 50.9, y = 27.0, name = "Recipe: Transmute Iron to Gold", sourceName = "Alchemist Pestlezugg", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 225, itemID = 9304, spellID = 11479, limited = false, notes = "Gadgetzan. Unlimited stock, zone-exclusive vendor." },
    { id = "v_transmute_arcanite", source = "VENDOR", mapID = 1446, x = 50.9, y = 27.0, name = "Recipe: Transmute Arcanite", sourceName = "Alchemist Pestlezugg", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 275, itemID = 12958, spellID = 17187, limited = false, notes = "Gadgetzan. Unlimited stock, zone-exclusive vendor." },
    { id = "v_philo_pestle", source = "VENDOR", mapID = 1446, x = 50.9, y = 27.0, name = "Recipe: Philosopher's Stone", sourceName = "Alchemist Pestlezugg", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 225, itemID = 9303, spellID = 11459, limited = false, notes = "Gadgetzan. Unlimited stock, zone-exclusive vendor." },
    { id = "v_ghost_logannas", source = "VENDOR", mapID = 1444, x = 32.6, y = 42.8, name = "Recipe: Ghost Dye", sourceName = "Logannas", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 245, itemID = 9302, spellID = 11473, limited = true },
    { id = "v_ghost_bronk", source = "VENDOR", mapID = 1444, x = 76.0, y = 43.2, name = "Recipe: Ghost Dye", sourceName = "Bronk", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 245, itemID = 9302, spellID = 11473, limited = true },
    { id = "v_demon_nina", source = "VENDOR", mapID = 1419, x = 66.9, y = 18.2, name = "Recipe: Elixir of Demonslaying", sourceName = "Nina Lightbrew", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 250, itemID = 9300, spellID = 11477, limited = true, notes = "Nethergarde Keep, Blasted Lands." },
    { id = "v_demon_rartar", source = "VENDOR", mapID = 1435, x = 45.4, y = 57.0, name = "Recipe: Elixir of Demonslaying", sourceName = "Rartar", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 250, itemID = 9300, spellID = 11477, limited = true, notes = "Stonard, Swamp of Sorrows." },
    { id = "v_shadowpower_maria", source = "VENDOR", mapID = 1453, x = 46.6, y = 78.8, name = "Recipe: Elixir of Shadow Power", sourceName = "Maria Lumere", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 250, itemID = 9301, spellID = 11476, limited = true, notes = "The Mage Quarter, Stormwind City." },
    { id = "v_shadowpower_algernon", source = "VENDOR", mapID = 1458, x = 51.8, y = 74.2, name = "Recipe: Elixir of Shadow Power", sourceName = "Algernon", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 250, itemID = 9301, spellID = 11476, limited = true, notes = "The Apothecarium, Undercity." },
    { id = "v_supmana_ulthir", source = "VENDOR", mapID = 1457, x = 55.8, y = 24.6, name = "Recipe: Superior Mana Potion", sourceName = "Ulthir", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 260, itemID = 13477, spellID = 17580, limited = true },
    { id = "v_supmana_algernon", source = "VENDOR", mapID = 1458, x = 51.8, y = 74.2, name = "Recipe: Superior Mana Potion", sourceName = "Algernon", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 260, itemID = 13477, spellID = 17580, limited = true },
    { id = "v_supdef_soolie", source = "VENDOR", mapID = 1455, x = 66.6, y = 54.8, name = "Recipe: Elixir of Superior Defense", sourceName = "Soolie Berryfizz", faction = "Alliance", profession = "Alchemy", skillID = 171, skillReq = 265, itemID = 13478, spellID = 17576, limited = true },
    { id = "v_supdef_korgeld", source = "VENDOR", mapID = 1454, x = 56.2, y = 34.2, name = "Recipe: Elixir of Superior Defense", sourceName = "Kor'geld", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 265, itemID = 13478, spellID = 17576, limited = true },
    { id = "v_majorheal_evie", source = "VENDOR", mapID = 1452, x = 60.8, y = 37.8, name = "Recipe: Major Healing Potion", sourceName = "Evie Whirlbrew", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 275, itemID = 13480, spellID = 17556, limited = true, notes = "Everlook, Winterspring." },
    { id = "v_earthwater_meilosh", source = "VENDOR", mapID = 1448, x = 65.7, y = 2.8, name = "Recipe: Transmute Earth to Water", sourceName = "Meilosh", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 275, itemID = 13484, spellID = 17561, limited = true, notes = "Timbermaw Hold. Requires Friendly with Timbermaw Hold." },
    { id = "v_waterair_magnus", source = "VENDOR", mapID = 1422, x = 68.0, y = 77.6, name = "Recipe: Transmute Water to Air", sourceName = "Magnus Frostwake", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 275, itemID = 13485, spellID = 17562, limited = true, inDungeon = true, notes = "Outside Scholomance after Eva Sarkhoff's quests. Bind on Pickup." },
    { id = "v_elefire_lokhtos", source = "VENDOR", mapID = 1428, x = 29.0, y = 37.5, name = "Recipe: Transmute Elemental Fire", sourceName = "Lokhtos Darkbargainer", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 300, itemID = 20761, spellID = 25146, limited = true, inDungeon = true, notes = "Blackrock Depths, Grim Guzzler. Requires Friendly with Thorium Brotherhood." },

    -------------------------------------------------------------------------
    -- VENDOR: Blacksmithing
    -------------------------------------------------------------------------
    { id = "v_moonsteel_zarena", source = "VENDOR", mapID = 1434, x = 28.4, y = 75.4, name = "Plans: Moonsteel Broadsword", sourceName = "Zarena Cromwind", faction = "ALL", profession = "Blacksmithing", skillID = 164, skillReq = 180, itemID = 12163, spellID = 3496, limited = true, notes = "Booty Bay. Limited stock." },
    { id = "v_coif_krinkle", source = "VENDOR", mapID = 1446, x = 51.6, y = 28.8, name = "Plans: Golden Scale Coif", sourceName = "Krinkle Goodsteel", faction = "ALL", profession = "Blacksmithing", skillID = 164, skillReq = 190, itemID = 6047, spellID = 3503, limited = true, notes = "Gadgetzan. Limited stock." },
    { id = "v_hardened_jutak", source = "VENDOR", mapID = 1434, x = 27.4, y = 77.4, name = "Plans: Hardened Iron Shortsword", sourceName = "Jutak", faction = "ALL", profession = "Blacksmithing", skillID = 164, skillReq = 160, itemID = 12162, spellID = 3492, limited = true, notes = "Booty Bay." },
    { id = "v_hardened_kaita", source = "VENDOR", mapID = 1453, x = 63.6, y = 37.4, name = "Plans: Hardened Iron Shortsword", sourceName = "Kaita Deepforge", faction = "Alliance", profession = "Blacksmithing", skillID = 164, skillReq = 160, itemID = 12162, spellID = 3492, limited = true, notes = "Dwarven District, Stormwind City." },
    { id = "v_hardened_sumi", source = "VENDOR", mapID = 1454, x = 82.4, y = 23.6, name = "Plans: Hardened Iron Shortsword", sourceName = "Sumi", faction = "Horde", profession = "Blacksmithing", skillID = 164, skillReq = 160, itemID = 12162, spellID = 3492, limited = true, notes = "Valley of Honor, Orgrimmar." },
    { id = "v_massive_jaq", source = "VENDOR", mapID = 1437, x = 10.6, y = 56.8, name = "Plans: Massive Iron Axe", sourceName = "Jaquilina Dramet", faction = "Alliance", profession = "Blacksmithing", skillID = 164, skillReq = 185, itemID = 12164, spellID = 3498, limited = true, notes = "Menethil Harbor, Wetlands." },
    { id = "v_massive_vharr", source = "VENDOR", mapID = 1434, x = 32.2, y = 28.0, name = "Plans: Massive Iron Axe", sourceName = "Vharr", faction = "Horde", profession = "Blacksmithing", skillID = 164, skillReq = 185, itemID = 12164, spellID = 3498, limited = true, notes = "Grom'gol Base Camp." },
    { id = "v_mithrilbracer_harggan", source = "VENDOR", mapID = 1417, x = 74.0, y = 33.2, name = "Plans: Mithril Scale Bracers", sourceName = "Harggan", faction = "Horde", profession = "Blacksmithing", skillID = 164, skillReq = 215, itemID = 7995, spellID = 9937, limited = true, notes = "Hammerfall, Arathi Highlands." },
    { id = "v_mithrilbracer_gharash", source = "VENDOR", mapID = 1435, x = 45.4, y = 51.6, name = "Plans: Mithril Scale Bracers", sourceName = "Gharash", faction = "Horde", profession = "Blacksmithing", skillID = 164, skillReq = 215, itemID = 7995, spellID = 9937, limited = true, notes = "Stonard, Swamp of Sorrows." },
    { id = "v_darkiron_helm", source = "VENDOR", mapID = 1428, x = 29.0, y = 37.5, name = "Plans: Dark Iron Helm", sourceName = "Lokhtos Darkbargainer", faction = "ALL", profession = "Blacksmithing", skillID = 164, skillReq = 300, itemID = 19206, spellID = 23636, limited = true, inDungeon = true, notes = "Blackrock Depths. Thorium Brotherhood reputation vendor." },
    { id = "v_darkiron_destroyer", source = "VENDOR", mapID = 1428, x = 29.0, y = 37.5, name = "Plans: Dark Iron Destroyer", sourceName = "Lokhtos Darkbargainer", faction = "ALL", profession = "Blacksmithing", skillID = 164, skillReq = 300, itemID = 17060, spellID = 20897, limited = true, inDungeon = true, notes = "Blackrock Depths. Thorium Brotherhood reputation vendor. Requires Master Axesmith." },

    -------------------------------------------------------------------------
    -- VENDOR: Cooking (faction / zone unique)
    -------------------------------------------------------------------------
    { id = "v_omelet_kendor", source = "VENDOR", mapID = 1453, x = 74.6, y = 36.8, name = "Recipe: Curiously Tasty Omelet", sourceName = "Kendor Kabonka", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 130, itemID = 3682, spellID = 3376, limited = false, notes = "Old Town, Stormwind City. Alliance cooking vendor." },
    { id = "v_goretusk_kendor", source = "VENDOR", mapID = 1453, x = 74.6, y = 36.8, name = "Recipe: Goretusk Liver Pie", sourceName = "Kendor Kabonka", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 50, itemID = 2697, spellID = 2542, limited = false },
    { id = "v_westfall_kendor", source = "VENDOR", mapID = 1453, x = 74.6, y = 36.8, name = "Recipe: Westfall Stew", sourceName = "Kendor Kabonka", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 75, itemID = 728, spellID = 2543, limited = false },
    { id = "v_redridge_kendor", source = "VENDOR", mapID = 1453, x = 74.6, y = 36.8, name = "Recipe: Redridge Goulash", sourceName = "Kendor Kabonka", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 100, itemID = 2699, spellID = 2547, limited = false },
    { id = "v_chili_helenia", source = "VENDOR", mapID = 1445, x = 66.4, y = 51.4, name = "Recipe: Dragonbreath Chili", sourceName = "Helenia Olden", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 200, itemID = 12239, spellID = 15906, limited = false, notes = "Theramore Isle. Alliance-only vendor source." },
    { id = "v_chili_oggmarr", source = "VENDOR", mapID = 1445, x = 36.6, y = 31.0, name = "Recipe: Dragonbreath Chili", sourceName = "Ogg'marr", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 200, itemID = 12239, spellID = 15906, limited = false, notes = "Brackenwall Village. Horde-only vendor source." },
    { id = "v_lion_zargh", source = "VENDOR", mapID = 1413, x = 52.6, y = 29.8, name = "Recipe: Hot Lion Chops", sourceName = "Zargh", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 125, itemID = 3735, spellID = 3398, limited = true, notes = "Crossroads. Horde vendor; Alliance can buy from Vendor-Tron 1000 in Desolace." },
    { id = "v_lizard_tariqa", source = "VENDOR", mapID = 1413, x = 51.6, y = 30.0, name = "Recipe: Crispy Lizard Tail", sourceName = "Tari'qa", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 100, itemID = 5488, spellID = 6418, limited = false, notes = "Crossroads. Horde-only vendor recipe." },
    { id = "v_strider_tariqa", source = "VENDOR", mapID = 1413, x = 51.6, y = 30.0, name = "Recipe: Strider Stew", sourceName = "Tari'qa", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 50, itemID = 5486, spellID = 6416, limited = false },
    { id = "v_scorpid_grimtak", source = "VENDOR", mapID = 1411, x = 51.2, y = 42.6, name = "Recipe: Scorpid Surprise", sourceName = "Grimtak", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 20, itemID = 5483, spellID = 6413, limited = false, notes = "Razor Hill, Durotar. Horde-only." },
    { id = "v_kodo_wunna", source = "VENDOR", mapID = 1412, x = 46.2, y = 58.2, name = "Recipe: Roasted Kodo Meat", sourceName = "Wunna Darkmane", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 35, itemID = 5484, spellID = 6414, limited = false, notes = "Bloodhoof Village, Mulgore. Horde-only." },
    { id = "v_bat_abigail", source = "VENDOR", mapID = 1420, x = 61.0, y = 52.4, name = "Recipe: Crispy Bat Wing", sourceName = "Abigail Shiel", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 1, itemID = 12226, spellID = 15935, limited = false, notes = "Brill, Tirisfal Glades. Horde-only." },
    { id = "v_croc_oggmarr", source = "VENDOR", mapID = 1445, x = 36.6, y = 31.0, name = "Recipe: Heavy Crocolisk Stew", sourceName = "Ogg'marr", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 150, itemID = 20075, spellID = 24418, limited = false, notes = "Brackenwall Village. Horde-only." },
    { id = "v_raptor_hammon", source = "VENDOR", mapID = 1417, x = 46.5, y = 47.4, name = "Recipe: Roast Raptor", sourceName = "Hammon Karwn", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 175, itemID = 12228, spellID = 15855, limited = false, notes = "Refuge Pointe, Arathi Highlands." },
    { id = "v_raptor_keena", source = "VENDOR", mapID = 1417, x = 74.0, y = 32.6, name = "Recipe: Roast Raptor", sourceName = "Keena", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 175, itemID = 12228, spellID = 15855, limited = false, notes = "Hammerfall, Arathi Highlands." },
    { id = "v_buzzard_narj", source = "VENDOR", mapID = 1417, x = 45.6, y = 47.6, name = "Recipe: Barbecued Buzzard Wing", sourceName = "Narj Deepslice", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 175, itemID = 4609, spellID = 4094, limited = false, notes = "Refuge Pointe." },
    { id = "v_mystery_janet", source = "VENDOR", mapID = 1443, x = 66.2, y = 6.6, name = "Recipe: Mystery Stew", sourceName = "Janet Hommers", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 175, itemID = 12233, spellID = 15865, limited = false, notes = "Nijel's Point, Desolace." },
    { id = "v_kodo_janet", source = "VENDOR", mapID = 1443, x = 66.2, y = 6.6, name = "Recipe: Heavy Kodo Stew", sourceName = "Janet Hommers", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 200, itemID = 12240, spellID = 15910, limited = false },
    { id = "v_carrion_kireena", source = "VENDOR", mapID = 1443, x = 51.0, y = 53.4, name = "Recipe: Carrion Surprise", sourceName = "Kireena", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 175, itemID = 12232, spellID = 15863, limited = false, notes = "Ghost Walker Post, Desolace." },
    { id = "v_jungle_bluth", source = "VENDOR", mapID = 1434, x = 38.0, y = 3.0, name = "Recipe: Jungle Stew", sourceName = "Corporal Bluth", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 175, itemID = 12231, spellID = 15861, limited = false, notes = "Rebel Camp, Stranglethorn Vale." },
    { id = "v_jungle_nerrist", source = "VENDOR", mapID = 1434, x = 32.6, y = 29.2, name = "Recipe: Jungle Stew", sourceName = "Nerrist", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 175, itemID = 12231, spellID = 15861, limited = false, notes = "Grom'gol Base Camp." },
    { id = "v_clam_kelsey", source = "VENDOR", mapID = 1434, x = 28.2, y = 74.4, name = "Recipe: Giant Clam Scorcho", sourceName = "Kelsey Yance", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 175, itemID = 6039, spellID = 7213, limited = false, notes = "Booty Bay." },
    { id = "v_mightfish_kelsey", source = "VENDOR", mapID = 1434, x = 28.2, y = 74.4, name = "Recipe: Cooked Glossy Mightfish", sourceName = "Kelsey Yance", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 225, itemID = 13940, spellID = 18239, limited = false },
    { id = "v_redgill_kelsey", source = "VENDOR", mapID = 1434, x = 28.2, y = 74.4, name = "Recipe: Filet of Redgill", sourceName = "Kelsey Yance", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 225, itemID = 13941, spellID = 18241, limited = false },
    { id = "v_bass_kelsey", source = "VENDOR", mapID = 1434, x = 28.2, y = 74.4, name = "Recipe: Hot Smoked Bass", sourceName = "Kelsey Yance", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 240, itemID = 13943, spellID = 18243, limited = false },
    { id = "v_chili_crab_westfall", source = "VENDOR", mapID = 1436, x = 36.2, y = 90.0, name = "Recipe: Spiced Chili Crab", sourceName = "Kriggon Talsone", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 225, itemID = 16111, spellID = 15915, limited = false, notes = "Westfall lighthouse shore." },
    { id = "v_chili_crab_uthok", source = "VENDOR", mapID = 1434, x = 31.6, y = 28.0, name = "Recipe: Spiced Chili Crab", sourceName = "Uthok", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 225, itemID = 16111, spellID = 15915, limited = false, notes = "Grom'gol." },
    { id = "v_tender_truk", source = "VENDOR", mapID = 1425, x = 14.4, y = 42.4, name = "Recipe: Tender Wolf Steak", sourceName = "Truk Wildbeard", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 225, itemID = 18046, spellID = 22480, limited = false, notes = "Aerie Peak, The Hinterlands." },
    { id = "v_tender_fizz", source = "VENDOR", mapID = 1446, x = 52.4, y = 27.8, name = "Recipe: Tender Wolf Steak", sourceName = "Innkeeper Fizzgrimble", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 225, itemID = 18046, spellID = 22480, limited = false, notes = "Gadgetzan inn." },
    { id = "v_chowder_jabbey", source = "VENDOR", mapID = 1446, x = 67.0, y = 22.0, name = "Recipe: Undermine Clam Chowder", sourceName = "Jabbey", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 225, itemID = 16767, spellID = 20626, limited = true, notes = "Steamwheedle Port. Limited stock." },
    { id = "v_nightfin_gikkix", source = "VENDOR", mapID = 1446, x = 66.6, y = 22.0, name = "Recipe: Nightfin Soup", sourceName = "Gikkix", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 250, itemID = 13945, spellID = 18244, limited = false, notes = "Steamwheedle Port." },
    { id = "v_salmon_gikkix", source = "VENDOR", mapID = 1446, x = 66.6, y = 22.0, name = "Recipe: Poached Sunscale Salmon", sourceName = "Gikkix", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 250, itemID = 13946, spellID = 18245, limited = false },
    { id = "v_lobster_vivianna", source = "VENDOR", mapID = 1444, x = 31.2, y = 43.2, name = "Recipe: Lobster Stew", sourceName = "Vivianna", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 275, itemID = 13947, spellID = 18247, limited = false, notes = "Feathermoon Stronghold." },
    { id = "v_omelet_malygen", source = "VENDOR", mapID = 1448, x = 62.2, y = 25.6, name = "Recipe: Monster Omelet", sourceName = "Malygen", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 225, itemID = 16110, spellID = 15933, limited = false, notes = "Talonbranch Glade, Felwood." },
    { id = "v_omelet_himmik", source = "VENDOR", mapID = 1452, x = 61.4, y = 39.0, name = "Recipe: Monster Omelet", sourceName = "Himmik", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 225, itemID = 16110, spellID = 15933, limited = false, notes = "Everlook, Winterspring." },
    { id = "v_fillet_laird", source = "VENDOR", mapID = 1439, x = 46.8, y = 44.2, name = "Recipe: Fillet of Frenzy", sourceName = "Laird", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 50, itemID = 5485, spellID = 6415, limited = false, notes = "Auberdine, Darkshore. Alliance-only." },
    { id = "v_loch_khara", source = "VENDOR", mapID = 1432, x = 39.6, y = 39.2, name = "Recipe: Loch Frenzy Delight", sourceName = "Khara Deepwater", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 50, itemID = 6329, spellID = 7754, limited = false, notes = "Loch Modan western shore. Alliance-only." },
    { id = "v_clamchowder_heldan", source = "VENDOR", mapID = 1439, x = 37.0, y = 56.2, name = "Recipe: Clam Chowder", sourceName = "Heldan Galesong", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 90, itemID = 5528, spellID = 6501, limited = false, notes = "Darkshore coast south of Auberdine. Alliance-only." },
    { id = "v_bear_drac", source = "VENDOR", mapID = 1432, x = 35.6, y = 49.0, name = "Recipe: Smoked Bear Meat", sourceName = "Drac Roughcut", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 40, itemID = 6892, spellID = 8607, limited = false, notes = "Thelsamar, Loch Modan." },
    { id = "v_bear_hilbert", source = "VENDOR", mapID = 1421, x = 43.2, y = 40.6, name = "Recipe: Smoked Bear Meat", sourceName = "Andrew Hilbert", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 40, itemID = 6892, spellID = 8607, limited = false, notes = "The Sepulcher, Silverpine Forest." },
    { id = "v_expert_shandrina", source = "VENDOR", mapID = 1440, x = 49.6, y = 67.0, name = "Expert Cookbook", sourceName = "Shandrina", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 125, itemID = 16072, spellID = 3413, limited = false, notes = "Silverwind Refuge. Teaches Expert Cooking." },
    { id = "v_expert_wulan", source = "VENDOR", mapID = 1443, x = 26.2, y = 69.6, name = "Expert Cookbook", sourceName = "Wulan", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 125, itemID = 16072, spellID = 3413, limited = false, notes = "Shadowprey Village. Teaches Expert Cooking." },

    -------------------------------------------------------------------------
    -- VENDOR: Enchanting / Engineering / Leatherworking / Tailoring / First Aid
    -------------------------------------------------------------------------
    { id = "v_jumper_kzixx", source = "VENDOR", mapID = 1431, x = 81.8, y = 19.8, name = "Schematic: Goblin Jumper Cables", sourceName = "Kzixx", faction = "ALL", profession = "Engineering", skillID = 202, skillReq = 165, itemID = 7561, spellID = 8342, limited = true, notes = "Duskwood road toward Redridge. Limited stock." },
    { id = "v_boomstick_fradd", source = "VENDOR", mapID = 1437, x = 10.6, y = 60.6, name = "Schematic: Lovingly Crafted Boomstick", sourceName = "Fradd Swiftgear", faction = "Alliance", profession = "Engineering", skillID = 202, skillReq = 120, itemID = 13309, spellID = 3939, limited = true, notes = "Menethil Harbor." },
    { id = "v_ice_rizz", source = "VENDOR", mapID = 1446, x = 50.6, y = 28.6, name = "Schematic: Ice Deflector", sourceName = "Rizz Loosebolt", faction = "ALL", profession = "Engineering", skillID = 202, skillReq = 155, itemID = 13308, spellID = 3957, limited = true, notes = "Gadgetzan." },
    { id = "v_cloak_zan", source = "VENDOR", mapID = 1446, x = 51.0, y = 28.4, name = "Schematic: Gnomish Cloaking Device", sourceName = "Zan Shivsproket", faction = "ALL", profession = "Engineering", skillID = 202, skillReq = 200, itemID = 7742, spellID = 3971, limited = true, notes = "Gadgetzan. Limited stock." },
    { id = "v_dragonling_gnaz", source = "VENDOR", mapID = 1446, x = 51.0, y = 27.2, name = "Schematic: Mechanical Dragonling", sourceName = "Gnaz Blunderflame", faction = "ALL", profession = "Engineering", skillID = 202, skillReq = 200, itemID = 13311, spellID = 3969, limited = true, notes = "Gadgetzan." },
    { id = "v_deadly_knaz", source = "VENDOR", mapID = 1417, x = 45.8, y = 46.2, name = "Schematic: Deadly Scope", sourceName = "Knaz Blunderflame", faction = "Alliance", profession = "Engineering", skillID = 202, skillReq = 210, itemID = 10602, spellID = 3979, limited = true, notes = "Refuge Pointe." },
    { id = "v_accurate_mazk", source = "VENDOR", mapID = 1434, x = 28.6, y = 75.2, name = "Schematic: Accurate Scope", sourceName = "Mazk Snipeshot", faction = "ALL", profession = "Engineering", skillID = 202, skillReq = 180, itemID = 13310, spellID = 3978, limited = true, notes = "Booty Bay." },
    { id = "v_ezthro_blizrik", source = "VENDOR", mapID = 1446, x = 50.8, y = 27.6, name = "Schematic: EZ-Thro Dynamite II", sourceName = "Blizrik Buckshot", faction = "ALL", profession = "Engineering", skillID = 202, skillReq = 200, itemID = 18650, spellID = 23000, limited = true, notes = "Gadgetzan." },
    { id = "v_barbaric_hammon", source = "VENDOR", mapID = 1417, x = 46.5, y = 47.4, name = "Pattern: Barbaric Leggings", sourceName = "Hammon Karwn", faction = "Alliance", profession = "Leatherworking", skillID = 165, skillReq = 170, itemID = 5973, spellID = 7149, limited = true, notes = "Refuge Pointe. Limited stock." },
    { id = "v_barbaric_keena", source = "VENDOR", mapID = 1417, x = 74.0, y = 32.6, name = "Pattern: Barbaric Leggings", sourceName = "Keena", faction = "Horde", profession = "Leatherworking", skillID = 165, skillReq = 170, itemID = 5973, spellID = 7149, limited = true, notes = "Hammerfall. Limited stock." },
    { id = "v_turtle_pratt", source = "VENDOR", mapID = 1444, x = 30.6, y = 42.7, name = "Pattern: Turtle Scale Gloves", sourceName = "Pratt McGrubben", faction = "Alliance", profession = "Leatherworking", skillID = 165, skillReq = 205, itemID = 8385, spellID = 10509, limited = true, notes = "Feathermoon Stronghold." },
    { id = "v_turtle_jangdor", source = "VENDOR", mapID = 1444, x = 74.4, y = 43.4, name = "Pattern: Turtle Scale Gloves", sourceName = "Jangdor Swiftstrider", faction = "Horde", profession = "Leatherworking", skillID = 165, skillReq = 205, itemID = 8385, spellID = 10509, limited = true, notes = "Camp Mojache." },
    { id = "v_living_pratt", source = "VENDOR", mapID = 1444, x = 30.6, y = 42.7, name = "Pattern: Living Shoulders", sourceName = "Pratt McGrubben", faction = "Alliance", profession = "Leatherworking", skillID = 165, skillReq = 270, itemID = 15734, spellID = 19061, limited = true },
    { id = "v_living_jangdor", source = "VENDOR", mapID = 1444, x = 74.4, y = 43.4, name = "Pattern: Living Shoulders", sourceName = "Jangdor Swiftstrider", faction = "Horde", profession = "Leatherworking", skillID = 165, skillReq = 270, itemID = 15734, spellID = 19061, limited = true },
    { id = "v_nightscape_nioma", source = "VENDOR", mapID = 1425, x = 13.4, y = 43.4, name = "Pattern: Nightscape Shoulders", sourceName = "Nioma", faction = "Alliance", profession = "Leatherworking", skillID = 165, skillReq = 210, itemID = 8409, spellID = 10516, limited = true, notes = "Aerie Peak." },
    { id = "v_nightscape_jangdor", source = "VENDOR", mapID = 1444, x = 74.4, y = 43.4, name = "Pattern: Nightscape Shoulders", sourceName = "Jangdor Swiftstrider", faction = "Horde", profession = "Leatherworking", skillID = 165, skillReq = 210, itemID = 8409, spellID = 10516, limited = true },
    { id = "v_deviate_cloak", source = "VENDOR", mapID = 1413, x = 51.2, y = 30.4, name = "Pattern: Deviate Scale Cloak", sourceName = "Kalldan Felmoon", faction = "Horde", profession = "Leatherworking", skillID = 165, skillReq = 90, itemID = 6474, spellID = 7953, limited = true, notes = "Crossroads. Limited stock." },
    { id = "v_deviate_gloves", source = "VENDOR", mapID = 1413, x = 51.2, y = 30.4, name = "Pattern: Deviate Scale Gloves", sourceName = "Kalldan Felmoon", faction = "Horde", profession = "Leatherworking", skillID = 165, skillReq = 105, itemID = 6475, spellID = 7954, limited = true },
    { id = "v_herbalist_harlown", source = "VENDOR", mapID = 1440, x = 18.2, y = 60.0, name = "Pattern: Herbalist's Gloves", sourceName = "Harlown Darkweave", faction = "Alliance", profession = "Leatherworking", skillID = 165, skillReq = 135, itemID = 7361, spellID = 9146, limited = true, notes = "Astranaar, Ashenvale." },
    { id = "v_admiral_crosby", source = "VENDOR", mapID = 1434, x = 27.0, y = 82.4, name = "Pattern: Admiral's Hat", sourceName = "Cowardly Crosby", faction = "ALL", profession = "Tailoring", skillID = 197, skillReq = 240, itemID = 10318, spellID = 12081, limited = true, notes = "Booty Bay docks. Limited stock." },
    { id = "v_enchantcowl_xizk", source = "VENDOR", mapID = 1434, x = 28.6, y = 76.8, name = "Pattern: Enchanter's Cowl", sourceName = "Xizk Goodstitch", faction = "ALL", profession = "Tailoring", skillID = 197, skillReq = 165, itemID = 14630, spellID = 3857, limited = true, notes = "Booty Bay." },
    { id = "v_crimsoncloak_xizk", source = "VENDOR", mapID = 1434, x = 28.6, y = 76.8, name = "Pattern: Crimson Silk Cloak", sourceName = "Xizk Goodstitch", faction = "ALL", profession = "Tailoring", skillID = 197, skillReq = 180, itemID = 7089, spellID = 8789, limited = true },
    { id = "v_icy_ghok", source = "VENDOR", mapID = 1418, x = 5.6, y = 46.8, name = "Pattern: Icy Cloak", sourceName = "Ghok'kah", faction = "Horde", profession = "Tailoring", skillID = 197, skillReq = 200, itemID = 14468, spellID = 3862, limited = true, notes = "Kargath, Badlands." },
    { id = "v_icy_micha", source = "VENDOR", mapID = 1424, x = 49.0, y = 55.2, name = "Pattern: Icy Cloak", sourceName = "Micha Yance", faction = "Alliance", profession = "Tailoring", skillID = 197, skillReq = 200, itemID = 14468, spellID = 3862, limited = true, notes = "Southshore." },
    { id = "v_mooncloth_shen", source = "VENDOR", mapID = 1444, x = 62.4, y = 24.8, name = "Pattern: Mooncloth Robe", sourceName = "Shen'dralar Provisioner", faction = "ALL", profession = "Tailoring", skillID = 197, skillReq = 300, itemID = 18487, spellID = 22902, limited = true, inDungeon = true, notes = "Dire Maul library. Requires Shen'dralar reputation." },
    { id = "v_cloakdef_lorelae", source = "VENDOR", mapID = 1452, x = 60.8, y = 37.6, name = "Formula: Enchant Cloak - Superior Defense", sourceName = "Lorelae Wintersong", faction = "ALL", profession = "Enchanting", skillID = 333, skillReq = 285, itemID = 16224, spellID = 20015, limited = true, notes = "Everlook. Limited stock." },
    { id = "v_arcanite_rod", source = "VENDOR", mapID = 1452, x = 60.8, y = 37.6, name = "Formula: Runed Arcanite Rod", sourceName = "Lorelae Wintersong", faction = "ALL", profession = "Enchanting", skillID = 333, skillReq = 290, itemID = 16243, spellID = 20051, limited = true },
    { id = "v_chestmana_lilly", source = "VENDOR", mapID = 1421, x = 43.0, y = 50.8, name = "Formula: Enchant Chest - Lesser Mana", sourceName = "Lilly", faction = "Horde", profession = "Enchanting", skillID = 333, skillReq = 80, itemID = 6346, spellID = 7776, limited = true, notes = "The Sepulcher area, Silverpine Forest." },
    { id = "v_expert_fa_deneb", source = "VENDOR", mapID = 1417, x = 46.6, y = 47.0, name = "Expert First Aid - Under Wraps", sourceName = "Deneb Walker", faction = "Alliance", profession = "First Aid", skillID = 129, skillReq = 125, itemID = 16084, spellID = 7924, limited = false, notes = "Refuge Pointe. Teaches Expert First Aid." },
    { id = "v_expert_fa_balai", source = "VENDOR", mapID = 1445, x = 36.8, y = 32.4, name = "Expert First Aid - Under Wraps", sourceName = "Balai Lok'Wein", faction = "Horde", profession = "First Aid", skillID = 129, skillReq = 125, itemID = 16084, spellID = 7924, limited = false, notes = "Brackenwall Village. Teaches Expert First Aid." },

    -------------------------------------------------------------------------
    -- DROPS: iconic zone-specific recipes
    -------------------------------------------------------------------------
    { id = "d_deviate_delight", source = "DROP", worldDrop = true, mapID = 1413, name = "Recipe: Savory Deviate Delight", sourceName = "Barrens creatures", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 85, itemID = 6661, spellID = 8238, notes = "Rare world drop from mobs across The Barrens (Razormane, Venture Co., Southsea, plainstriders and others). Keep an eye out while questing." },
    { id = "d_runn_tum", source = "DROP", mapID = 1444, x = 62.4, y = 24.8, name = "Recipe: Runn Tum Tuber Surprise", sourceName = "Pusillin", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 275, itemID = 18267, spellID = 22761, inDungeon = true, notes = "Drops from Pusillin in Dire Maul." },
    { id = "d_crab_westfall", source = "DROP", worldDrop = true, mapID = 1436, name = "Recipe: Cooked Crab Claw", sourceName = "Westfall creatures", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 85, itemID = 2698, spellID = 2545, notes = "Rare world drop from mobs across Westfall. Also drops in Darkshore, and Alliance can buy it in Stormwind. Keep an eye out while questing." },
    { id = "d_crab_darkshore", source = "DROP", worldDrop = true, mapID = 1439, name = "Recipe: Cooked Crab Claw", sourceName = "Darkshore creatures", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 85, itemID = 2698, spellID = 2545, notes = "Rare world drop from mobs across Darkshore. Also drops in Westfall. Keep an eye out while questing." },
    { id = "d_pork_loch", source = "DROP", worldDrop = true, mapID = 1432, name = "Recipe: Succulent Pork Ribs", sourceName = "Loch Modan creatures", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 110, itemID = 2700, spellID = 2549, notes = "Rare world drop from mobs across Loch Modan. Also drops in Redridge, and Alliance can buy it in Stormwind. Keep an eye out while questing." },
    { id = "d_pork_redridge", source = "DROP", worldDrop = true, mapID = 1433, name = "Recipe: Succulent Pork Ribs", sourceName = "Redridge creatures", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 110, itemID = 2700, spellID = 2549, notes = "Rare world drop from mobs across Redridge Mountains. Also drops in Loch Modan. Keep an eye out while questing." },
    { id = "d_crusader_wpl", source = "DROP", mapID = 1422, x = 54.0, y = 23.0, name = "Formula: Enchant Weapon - Crusader", sourceName = "Scarlet Spellbinder", faction = "ALL", profession = "Enchanting", skillID = 333, skillReq = 300, itemID = 16252, spellID = 20034, notes = "Rare drop from Scarlet Spellbinders at the tower west of Hearthglen." },
    { id = "d_fiery_brd", source = "DROP", mapID = 1428, x = 29.0, y = 37.5, name = "Formula: Enchant Weapon - Fiery Weapon", sourceName = "Pyromancer Loregrain", faction = "ALL", profession = "Enchanting", skillID = 333, skillReq = 265, itemID = 11207, spellID = 13898, inDungeon = true, notes = "Drops from the rare elite Pyromancer Loregrain in Blackrock Depths." },
    { id = "d_scorpid_brd", source = "DROP", mapID = 1428, x = 39.2, y = 35.0, name = "Pattern: Heavy Scorpid Shoulders", sourceName = "Blackrock Battlemaster", faction = "ALL", profession = "Leatherworking", skillID = 165, skillReq = 300, itemID = 15774, spellID = 19100, notes = "Drops from Blackrock Battlemasters in the Burning Steppes." },
    { id = "d_giant_clam", source = "DROP", mapID = 1434, x = 26.0, y = 73.0, name = "Recipe: Giant Clam Scorcho", sourceName = "Giant clams along Stranglethorn / Tanaris coasts", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 175, itemID = 6039, spellID = 7213, notes = "Can drop from giant clams. Also sold by Kelsey Yance in Booty Bay." },
    { id = "d_gift_arthas", source = "DROP", mapID = 1422, x = 46.0, y = 70.0, name = "Recipe: Gift of Arthas", sourceName = "Skeletal Flayer and Slavering Ghoul", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 240, itemID = 9296, spellID = 11466, notes = "Rare drop from Skeletal Flayers and Slavering Ghouls in the Western Plaguelands." },
    { id = "d_gift_arthas_epl", source = "DROP", mapID = 1423, x = 48.0, y = 40.0, name = "Recipe: Gift of Arthas", sourceName = "Scourge undead in Eastern Plaguelands", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 240, itemID = 9296, spellID = 11466, notes = "Rare drop from high-level undead." },
    { id = "d_mongoose", source = "DROP", mapID = 1448, x = 37.4, y = 66.1, name = "Recipe: Elixir of the Mongoose", sourceName = "Jadefire Rogue", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 280, itemID = 13491, spellID = 17571, notes = "Drops from Jadefire Rogues in Felwood. Also drops from Legashi Rogues in Azshara." },
    { id = "d_mongoose_azshara", source = "DROP", mapID = 1447, x = 51.8, y = 20.7, name = "Recipe: Elixir of the Mongoose", sourceName = "Legashi Rogue", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 280, itemID = 13491, spellID = 17571, notes = "Drops from Legashi Rogues in Azshara. Also drops from Jadefire Rogues in Felwood." },
    { id = "d_flask_titans", source = "DROP", mapID = 1428, x = 65.9, y = 21.9, name = "Recipe: Flask of the Titans", sourceName = "General Drakkisath", faction = "ALL", profession = "Alchemy", skillID = 171, skillReq = 300, itemID = 13519, spellID = 17624, inDungeon = true, notes = "Rare drop from General Drakkisath in Blackrock Spire." },

    -------------------------------------------------------------------------
    -- QUEST REWARDS
    -------------------------------------------------------------------------
    { id = "q_discolored", source = "QUEST", mapID = 1421, x = 43.4, y = 40.9, name = "Recipe: Minor Discolored Healing Potion", sourceName = "Wild Hearts (Apothecary Renferrel)", faction = "Horde", profession = "Alchemy", skillID = 171, skillReq = 50, itemID = 4597, spellID = 4508, questID = 429, notes = "Horde quest in Silverpine Forest. Reward from Apothecary Renferrel at the Sepulcher." },
    { id = "q_bigbear_rescue", source = "QUEST", mapID = 1424, x = 63.2, y = 20.6, name = "Recipe: Big Bear Steak", sourceName = "The Rescue (Krusk)", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 110, itemID = 3734, spellID = 3397, questID = 498, notes = "Horde quest in Hillsbrad Foothills. Also sold by some vendors." },
    { id = "q_moonglow", source = "QUEST", mapID = 1457, x = 64.4, y = 22.2, name = "Pattern: Moonglow Vest", sourceName = "Moonglow Vest (Lotherias)", faction = "Alliance", profession = "Leatherworking", skillID = 165, skillReq = 65, itemID = 6710, spellID = 8322, questID = 1582, notes = "Alliance leatherworking quest in Darnassus." },
    { id = "q_wild_shoulders_a", source = "QUEST", mapID = 1444, x = 30.6, y = 42.7, name = "Pattern: Wild Leather Shoulders", sourceName = "Wild Leather Shoulders (Pratt McGrubben)", faction = "Alliance", profession = "Leatherworking", skillID = 165, skillReq = 195, itemID = 8403, spellID = 10529, questID = 2848, notes = "Feathermoon Stronghold Wild Leather chain." },
    { id = "q_wild_vest_a", source = "QUEST", mapID = 1444, x = 30.6, y = 42.7, name = "Pattern: Wild Leather Vest", sourceName = "Wild Leather Vest (Pratt McGrubben)", faction = "Alliance", profession = "Leatherworking", skillID = 165, skillReq = 200, itemID = 8404, spellID = 10544, questID = 2849 },
    { id = "q_wild_helm_a", source = "QUEST", mapID = 1444, x = 30.6, y = 42.7, name = "Pattern: Wild Leather Helmet", sourceName = "Wild Leather Helmet (Pratt McGrubben)", faction = "Alliance", profession = "Leatherworking", skillID = 165, skillReq = 200, itemID = 8405, spellID = 10546, questID = 2850 },
    { id = "q_wild_boots_a", source = "QUEST", mapID = 1444, x = 30.6, y = 42.7, name = "Pattern: Wild Leather Boots", sourceName = "Wild Leather Boots (Pratt McGrubben)", faction = "Alliance", profession = "Leatherworking", skillID = 165, skillReq = 220, itemID = 8406, spellID = 10566, questID = 2851 },
    { id = "q_wild_legs_a", source = "QUEST", mapID = 1444, x = 30.6, y = 42.7, name = "Pattern: Wild Leather Leggings", sourceName = "Wild Leather Leggings (Pratt McGrubben)", faction = "Alliance", profession = "Leatherworking", skillID = 165, skillReq = 225, itemID = 8407, spellID = 10572, questID = 2852 },
    { id = "q_wild_cloak_a", source = "QUEST", mapID = 1457, x = 64.4, y = 21.6, name = "Pattern: Wild Leather Cloak", sourceName = "Master of the Wild Leather (Telonis)", faction = "Alliance", profession = "Leatherworking", skillID = 165, skillReq = 225, itemID = 8408, spellID = 10574, questID = 2853, notes = "Turn in Pratt's Letter to Telonis in Darnassus." },
    { id = "q_wild_shoulders_h", source = "QUEST", mapID = 1444, x = 74.4, y = 43.4, name = "Pattern: Wild Leather Shoulders", sourceName = "Wild Leather Shoulders (Jangdor Swiftstrider)", faction = "Horde", profession = "Leatherworking", skillID = 165, skillReq = 195, itemID = 8403, spellID = 10529, questID = 2855, notes = "Camp Mojache Wild Leather chain." },
    { id = "q_wild_vest_h", source = "QUEST", mapID = 1444, x = 74.4, y = 43.4, name = "Pattern: Wild Leather Vest", sourceName = "Wild Leather Vest (Jangdor Swiftstrider)", faction = "Horde", profession = "Leatherworking", skillID = 165, skillReq = 200, itemID = 8404, spellID = 10544, questID = 2856 },
    { id = "q_wild_helm_h", source = "QUEST", mapID = 1444, x = 74.4, y = 43.4, name = "Pattern: Wild Leather Helmet", sourceName = "Wild Leather Helmet (Jangdor Swiftstrider)", faction = "Horde", profession = "Leatherworking", skillID = 165, skillReq = 200, itemID = 8405, spellID = 10546, questID = 2857 },
    { id = "q_wild_boots_h", source = "QUEST", mapID = 1444, x = 74.4, y = 43.4, name = "Pattern: Wild Leather Boots", sourceName = "Wild Leather Boots (Jangdor Swiftstrider)", faction = "Horde", profession = "Leatherworking", skillID = 165, skillReq = 220, itemID = 8406, spellID = 10566, questID = 2858 },
    { id = "q_wild_legs_h", source = "QUEST", mapID = 1444, x = 74.4, y = 43.4, name = "Pattern: Wild Leather Leggings", sourceName = "Wild Leather Leggings (Jangdor Swiftstrider)", faction = "Horde", profession = "Leatherworking", skillID = 165, skillReq = 225, itemID = 8407, spellID = 10572, questID = 2859 },
    { id = "q_wild_cloak_h", source = "QUEST", mapID = 1456, x = 41.6, y = 42.6, name = "Pattern: Wild Leather Cloak", sourceName = "Master of the Wild Leather (Una)", faction = "Horde", profession = "Leatherworking", skillID = 165, skillReq = 225, itemID = 8408, spellID = 10574, questID = 2860, notes = "Turn in Jangdor's Letter to Una in Thunder Bluff." },
    { id = "q_triage_a", source = "QUEST", mapID = 1445, x = 67.8, y = 49.0, name = "Artisan First Aid", sourceName = "Triage (Doctor Gustaf VanHowzen)", faction = "Alliance", profession = "First Aid", skillID = 129, skillReq = 225, spellID = 10846, questID = 6624, notes = "Alliance Artisan First Aid exam in Theramore Isle, Dustwallow Marsh." },
    { id = "q_triage_h", source = "QUEST", mapID = 1417, x = 73.4, y = 36.8, name = "Artisan First Aid", sourceName = "Triage (Doctor Gregory Victor)", faction = "Horde", profession = "First Aid", skillID = 129, skillReq = 225, spellID = 10846, questID = 6622, notes = "Horde Artisan First Aid exam at Hammerfall." },
    { id = "q_artisan_cook", source = "QUEST", mapID = 1446, x = 52.6, y = 28.0, name = "Artisan Cooking", sourceName = "Clamlette Surprise (Dirge Quikcleave)", faction = "ALL", profession = "Cooking", skillID = 185, skillReq = 225, spellID = 18260, questID = 6610, notes = "Gadgetzan. Completing Clamlette Surprise teaches Artisan Cooking." },
    { id = "q_tasty_lion", source = "QUEST", mapID = 1424, x = 52.4, y = 56.0, name = "Recipe: Tasty Lion Steak", sourceName = "Costly Menace (Darren Malvew)", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 150, itemID = 3736, spellID = 3399, questID = 564, notes = "Alliance cooking quest from Darren Malvew in Southshore, Hillsbrad Foothills." },
    { id = "q_turtle_bisque", source = "QUEST", mapID = 1424, x = 62.3, y = 19.0, name = "Recipe: Soothing Turtle Bisque", sourceName = "Soothing Turtle Bisque (Christoph Jeffcoat)", faction = "Horde", profession = "Cooking", skillID = 185, skillReq = 175, itemID = 3737, spellID = 3400, questID = 7321, notes = "Horde cooking quest in Tarren Mill." },
    { id = "q_turtle_bisque_a", source = "QUEST", mapID = 1424, x = 51.9, y = 58.7, name = "Recipe: Soothing Turtle Bisque", sourceName = "Soothing Turtle Bisque (Chef Jessen)", faction = "Alliance", profession = "Cooking", skillID = 185, skillReq = 175, itemID = 3737, spellID = 3400, questID = 555, notes = "Alliance cooking quest in Southshore." },
}

RecipesData.BY_ID = {}
RecipesData.BY_ITEM = {}
RecipesData.BY_SPELL = {}
for i = 1, #RecipesData.ENTRIES do
    local e = RecipesData.ENTRIES[i]
    RecipesData.BY_ID[e.id] = e
    if e.itemID then RecipesData.BY_ITEM[e.itemID] = RecipesData.BY_ITEM[e.itemID] or e end
    if e.spellID then RecipesData.BY_SPELL[e.spellID] = RecipesData.BY_SPELL[e.spellID] or e end
end
RecipesData.BY_MAP = {}
for i = 1, #RecipesData.ENTRIES do
    local e = RecipesData.ENTRIES[i]
    if e.mapID then
        local list = RecipesData.BY_MAP[e.mapID]
        if not list then
            list = {}
            RecipesData.BY_MAP[e.mapID] = list
        end
        list[#list + 1] = e
    end
end

local function Plain(value)
    if type(issecretvalue) == "function" and issecretvalue(value) then return nil end
    return value
end

local function PlainCount(value)
    value = Plain(value)
    return tonumber(value) or 0
end

local function RawItemCount(id, includeBank)
    if not id then return 0 end
    local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
    if type(fn) ~= "function" then return 0 end
    local ok, c = pcall(fn, id, includeBank and true or false)
    if ok then return PlainCount(c) end
    if includeBank then
        ok, c = pcall(fn, id, true)
        if ok then return PlainCount(c) end
    end
    ok, c = pcall(fn, id)
    return (ok and PlainCount(c)) or 0
end

local function ItemCount(id)
    return RawItemCount(id, true)
end

RecipesData.bankOpen = false

function RecipesData:BankCache()
    if not ZoneClearerDB then return {} end
    ZoneClearerDB.bankItems = ZoneClearerDB.bankItems or {}
    return ZoneClearerDB.bankItems
end

local function ContainerItemID(bag, slot)
    if C_Container and type(C_Container.GetContainerItemID) == "function" then
        local ok, itemID = pcall(C_Container.GetContainerItemID, bag, slot)
        if ok then return tonumber(Plain(itemID)) end
    end
    if type(GetContainerItemID) == "function" then
        local ok, itemID = pcall(GetContainerItemID, bag, slot)
        if ok then return tonumber(Plain(itemID)) end
    end
    return nil
end

local function ContainerNumSlots(bag)
    if C_Container and type(C_Container.GetContainerNumSlots) == "function" then
        local ok, n = pcall(C_Container.GetContainerNumSlots, bag)
        if ok then return tonumber(Plain(n)) or 0 end
    end
    if type(GetContainerNumSlots) == "function" then
        local ok, n = pcall(GetContainerNumSlots, bag)
        if ok then return tonumber(Plain(n)) or 0 end
    end
    return 0
end

local function ScanBagSlots(bag, counts)
    local slots = ContainerNumSlots(bag)
    for slot = 1, slots do
        local itemID = ContainerItemID(bag, slot)
        if itemID then
            local stack = 1
            if C_Container and type(C_Container.GetContainerItemInfo) == "function" then
                local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
                if ok and type(info) == "table" then
                    stack = tonumber(Plain(info.stackCount)) or 1
                end
            elseif type(GetContainerItemInfo) == "function" then
                local ok, _, count = pcall(GetContainerItemInfo, bag, slot)
                if ok then stack = tonumber(Plain(count)) or 1 end
            end
            counts[itemID] = (counts[itemID] or 0) + stack
        end
    end
    return slots
end

-- Forever uses character bank tabs (containers 6-14). Classic uses the vault
-- plus bank bags. Account-wide bank tabs are left out.
function RecipesData:BankContainers()
    local bags = {}
    local bagIndex = _G.Enum and _G.Enum.BagIndex
    if bagIndex and bagIndex.CharacterBankTab_1 then
        for i = 1, 9 do
            local id = bagIndex["CharacterBankTab_" .. i]
            if type(id) == "number" then bags[#bags + 1] = id end
        end
        return bags
    end
    if _G.C_Bank and type(_G.C_Bank.FetchPurchasedBankTabData) == "function"
        and _G.Enum and _G.Enum.BankType and _G.Enum.BankType.Character then
        local ok, tabs = pcall(_G.C_Bank.FetchPurchasedBankTabData, _G.Enum.BankType.Character)
        if ok and type(tabs) == "table" then
            for i = 1, #tabs do
                local tab = tabs[i]
                local id = type(tab) == "table" and (tab.ID or tab.bagIndex or tab.containerID) or tab
                if type(id) == "number" then bags[#bags + 1] = id end
            end
            if #bags > 0 then return bags end
        end
    end
    bags[1] = _G.BANK_CONTAINER or -1
    local firstBankBag = (_G.NUM_BAG_SLOTS or 4) + 1
    local lastBankBag = firstBankBag + (_G.NUM_BANKBAGSLOTS or 6) - 1
    for bag = firstBankBag, lastBankBag do
        bags[#bags + 1] = bag
    end
    return bags
end

function RecipesData:SetBankOpen(open)
    self.bankOpen = open and true or false
    self._bankScanFresh = false
end

function RecipesData:ScanBank()
    if not self.bankOpen then return false end
    if ZC.inCombat or (InCombatLockdown and InCombatLockdown()) then return false end
    local counts = {}
    local sawSlots = false
    local containers = self:BankContainers()
    for i = 1, #containers do
        local slots = ScanBagSlots(containers[i], counts)
        if slots and slots > 0 then sawSlots = true end
    end
    -- Tabs can report no slots when the bank is out of sight. Keep the last visit.
    if not sawSlots then
        self._bankScanFresh = true
        return false
    end
    local fresh = {}
    for itemID, count in pairs(counts) do
        if count > 0 then
            fresh[itemID] = count
            fresh[tostring(itemID)] = count
        end
    end
    if ZoneClearerDB then
        ZoneClearerDB.bankItems = fresh
    end
    self._bankScanFresh = true
    return true
end

function RecipesData:BagCount(itemID)
    if not itemID then return 0 end
    return RawItemCount(itemID, false)
end

function RecipesData:BankCount(itemID)
    if not itemID then return 0 end
    if self.bankOpen and not self._bankScanFresh then
        self:ScanBank()
    end
    local bags = self:BagCount(itemID)
    local total = RawItemCount(itemID, true)
    local liveBank = total - bags
    if liveBank < 0 then liveBank = 0 end
    local cache = self:BankCache()
    local cached = 0
    if type(cache) == "table" then
        cached = tonumber(cache[itemID] or cache[tostring(itemID)]) or 0
    end
    if self.bankOpen then
        return math.max(liveBank, cached)
    end
    -- After /reload or login, includeBank totals can omit bank items until the bank is opened.
    if liveBank > 0 then
        if ZoneClearerDB then
            local store = self:BankCache()
            store[itemID] = liveBank
            store[tostring(itemID)] = liveBank
        end
        return liveBank
    end
    return cached
end

function RecipesData:StatusLabel(status)
    if status == "KNOWN" then return "[Known]" end
    if status == "BAG" then return "[In Bag]" end
    if status == "BANK" then return "[In Bank]" end
    return "Unknown"
end

function RecipesData:StatusColor(status)
    if status == "KNOWN" then return "|cFF77DD77" end
    if status == "BAG" then return "|cFFFFD100" end
    if status == "BANK" then return "|cFF73E6D9" end
    return "|cFFFFE8A3"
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
    if type(IsSpellKnown) == "function" then
        local ok, known = pcall(IsSpellKnown, spellID)
        if ok and known then return true end
    end
    return false
end

local function QuestDone(questID)
    if not questID then return false end
    if ZC.QuestData and type(ZC.QuestData.IsQuestCompleted) == "function" then
        local ok, done = pcall(ZC.QuestData.IsQuestCompleted, ZC.QuestData, questID)
        if ok and done then return true end
    end
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        local ok, done = pcall(C_QuestLog.IsQuestFlaggedCompleted, questID)
        if ok and done then return true end
    elseif _G.IsQuestFlaggedCompleted then
        local ok, done = pcall(_G.IsQuestFlaggedCompleted, questID)
        if ok and done then return true end
    end
    return false
end

function RecipesData:KnownCache()
    if not ZoneClearerDB then return {} end
    ZoneClearerDB.knownRecipes = ZoneClearerDB.knownRecipes or {}
    return ZoneClearerDB.knownRecipes
end

function RecipesData:RememberKnown(entry)
    if not entry then return end
    local cache = self:KnownCache()
    cache[entry.id] = true
    if entry.itemID then cache["item:" .. entry.itemID] = true end
    if entry.spellID then cache["spell:" .. entry.spellID] = true end
end

function RecipesData:IsCachedKnown(entry)
    if not entry then return false end
    local cache = ZoneClearerDB and ZoneClearerDB.knownRecipes
    if type(cache) ~= "table" then return false end
    if cache[entry.id] then return true end
    if entry.itemID and cache["item:" .. entry.itemID] then return true end
    if entry.spellID and cache["spell:" .. entry.spellID] then return true end
    return false
end

function RecipesData:MarkKnown(entry, known)
    if not entry then return end
    local cache = self:KnownCache()
    if known then
        self:RememberKnown(entry)
    else
        cache[entry.id] = nil
        if entry.itemID then cache["item:" .. entry.itemID] = nil end
        if entry.spellID then cache["spell:" .. entry.spellID] = nil end
    end
end

function RecipesData:IsLearned(entry)
    if not entry then return false end
    if self:IsCachedKnown(entry) then return true end
    if entry.spellID and SpellKnown(entry.spellID) then
        self:RememberKnown(entry)
        return true
    end
    if entry.questID and QuestDone(entry.questID) then
        self:RememberKnown(entry)
        return true
    end
    return false
end

-- KNOWN beats a spare recipe in bags or bank. BAG beats BANK. MISSING is still routed.
function RecipesData:GetStatus(entry)
    if not entry then return "MISSING" end
    if self:IsLearned(entry) then return "KNOWN" end
    if entry.itemID and self:BagCount(entry.itemID) > 0 then return "BAG" end
    if entry.itemID and self:BankCount(entry.itemID) > 0 then return "BANK" end
    return "MISSING"
end

-- Obtained for routing/progress: learned, or the recipe item is already in bags or bank.
function RecipesData:IsKnown(entry)
    local status = self:GetStatus(entry)
    return status == "KNOWN" or status == "BAG" or status == "BANK"
end

function RecipesData:GetPlayerFaction()
    if not UnitFactionGroup then return nil end
    local ok, fac = pcall(UnitFactionGroup, "player")
    if not ok then return nil end
    return Plain(fac)
end

function RecipesData:FactionOK(entry, faction)
    if not entry then return false end
    local fac = entry.faction or "ALL"
    if fac == "ALL" or fac == "Neutral" then return true end
    faction = faction or self:GetPlayerFaction()
    if not faction then return true end
    return fac == faction
end

function RecipesData:GetProfessionRank(profession)
    local skillID = self.PROFESSIONS[profession]
    if not skillID then return nil end
    if ZC.QuestData and ZC.QuestData.GetPlayerSkillRank then
        local ok, rank = pcall(ZC.QuestData.GetPlayerSkillRank, ZC.QuestData, skillID)
        if ok and rank ~= nil then return rank end
    end
    if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
        local ok, p1, p2, _, p4, p5 = pcall(GetProfessions)
        if ok then
            for _, idx in ipairs({ p1, p2, p4, p5 }) do
                if idx then
                    local okI, name, _, rank = pcall(GetProfessionInfo, idx)
                    if okI and name == profession then return tonumber(rank) or 0 end
                end
            end
            return 0
        end
    end
    return nil
end

function RecipesData:PlayerHasProfession(profession)
    local rank = self:GetProfessionRank(profession)
    if rank == nil then return nil end
    return rank > 0
end

function RecipesData:NormalizeProfessionFilter(filter)
    if filter == nil or filter == true or filter == "mine" then return "mine" end
    if filter == false or filter == "all" then return "all" end
    if type(filter) == "string" and self.PROFESSIONS[filter] then return filter end
    return "mine"
end

function RecipesData:ProfessionOK(entry, filter)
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

function RecipesData:SourceOK(entry, opts)
    opts = opts or {}
    local src = entry.source
    if src == "VENDOR" then return opts.recipesVendor ~= false end
    if src == "DROP" then return opts.recipesDrops ~= false end
    if src == "QUEST" then return opts.recipesQuests ~= false end
    return true
end

function RecipesData:GetEntriesForZone(mapID, faction, opts)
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

function RecipesData:StopID(entry)
    return "recipe_" .. tostring(entry.id)
end

function RecipesData:SourceLabel(entry)
    if not entry then return "Recipe" end
    if entry.source == "VENDOR" then return "Vendor" end
    if entry.source == "DROP" then return "Drop" end
    if entry.source == "QUEST" then return "Quest Reward" end
    return entry.source or "Recipe"
end

function RecipesData:Badge(entry)
    if not entry then return "RECIPE" end
    if entry.source == "VENDOR" then return "VENDOR RECIPE" end
    if entry.source == "DROP" then return "DROP RECIPE" end
    if entry.source == "QUEST" then return "QUEST RECIPE" end
    return "RECIPE"
end

function RecipesData:BuildStop(entry, mapID)
    local src = self:SourceLabel(entry)
    local skill = entry.skillReq and (entry.profession .. " " .. entry.skillReq) or (entry.profession or "Profession")
    local notes = entry.notes
    if entry.limited then
        notes = (notes and (notes .. " ") or "") .. "Limited supply."
    end
    return {
        id = self:StopID(entry),
        kind = "RECIPE",
        recipeEntry = entry,
        questID = entry.questID,
        name = entry.name,
        sublabel = src .. ": " .. (entry.sourceName or "Unknown") .. " — " .. skill,
        notes = notes,
        badge = self:Badge(entry),
        x = entry.x,
        y = entry.y,
        mapID = mapID or entry.mapID,
        profession = entry.profession,
        skillReq = entry.skillReq,
        source = entry.source,
        worldDrop = entry.worldDrop and true or false,
    }
end

local function CacheFromName(name)
    if type(name) ~= "string" or name == "" then return end
    name = Plain(name)
    if type(name) ~= "string" then return end
    local lower = string.lower(name)
    for i = 1, #RecipesData.ENTRIES do
        local e = RecipesData.ENTRIES[i]
        if e.name and string.lower(e.name) == lower then
            RecipesData:RememberKnown(e)
        end
    end
end

local function CacheFromItemID(itemID)
    itemID = tonumber(itemID)
    if not itemID then return end
    local e = RecipesData.BY_ITEM[itemID]
    if e then RecipesData:RememberKnown(e) end
    local cache = RecipesData:KnownCache()
    cache["item:" .. itemID] = true
end

local function CacheFromSpellID(spellID)
    spellID = tonumber(spellID)
    if not spellID then return end
    local e = RecipesData.BY_SPELL[spellID]
    if e then RecipesData:RememberKnown(e) end
    local cache = RecipesData:KnownCache()
    cache["spell:" .. spellID] = true
end

function RecipesData:ScanTradeSkillWindow()
    local scanned = 0
    if C_TradeSkillUI then
        if type(C_TradeSkillUI.GetAllRecipeIDs) == "function" then
            local ok, ids = pcall(C_TradeSkillUI.GetAllRecipeIDs)
            if ok and type(ids) == "table" then
                for i = 1, #ids do
                    local recipeID = ids[i]
                    CacheFromSpellID(recipeID)
                    if type(C_TradeSkillUI.GetRecipeInfo) == "function" then
                        local okI, info = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
                        if okI and type(info) == "table" then
                            if info.learned or info.isLearned then
                                CacheFromSpellID(info.recipeID or recipeID)
                                CacheFromName(info.name)
                                scanned = scanned + 1
                            end
                        end
                    end
                end
            end
        end
        if type(C_TradeSkillUI.GetTradeSkillLine) == "function" then
            pcall(C_TradeSkillUI.GetTradeSkillLine)
        end
    end
    if type(GetNumTradeSkills) == "function" and type(GetTradeSkillInfo) == "function" then
        local okN, n = pcall(GetNumTradeSkills)
        if okN and type(n) == "number" then
            for i = 1, n do
                local ok, name, skillType = pcall(GetTradeSkillInfo, i)
                if ok and name and skillType ~= "header" then
                    CacheFromName(name)
                    scanned = scanned + 1
                    if type(GetTradeSkillItemLink) == "function" then
                        local okL, link = pcall(GetTradeSkillItemLink, i)
                        if okL and type(link) == "string" then
                            local itemID = tonumber(string.match(link, "item:(%d+)"))
                            if itemID then CacheFromItemID(itemID) end
                        end
                    end
                    if type(GetTradeSkillRecipeLink) == "function" then
                        local okR, rlink = pcall(GetTradeSkillRecipeLink, i)
                        if okR and type(rlink) == "string" then
                            local spellID = tonumber(string.match(rlink, "enchant:(%d+)") or string.match(rlink, "spell:(%d+)"))
                            if spellID then CacheFromSpellID(spellID) end
                        end
                    end
                end
            end
        end
    end
    -- Also mark any catalog spell the player already knows.
    for i = 1, #self.ENTRIES do
        local e = self.ENTRIES[i]
        if e.spellID and SpellKnown(e.spellID) then
            self:RememberKnown(e)
        end
    end
    return scanned
end

function RecipesData:ScanKnownSpells()
    local n = 0
    for i = 1, #self.ENTRIES do
        local e = self.ENTRIES[i]
        if self:IsKnown(e) then n = n + 1 end
    end
    return n
end

function RecipesData:CountForZone(mapID, faction, opts)
    local entries = self:GetEntriesForZone(mapID, faction, opts)
    local total, known, unknown = 0, 0, 0
    for i = 1, #entries do
        local e = entries[i]
        local profFilter = opts.recipesProfession
        if profFilter == nil then profFilter = opts.recipesMyProfOnly ~= false end
        if self:SourceOK(e, opts) and self:ProfessionOK(e, profFilter) then
            total = total + 1
            if self:IsKnown(e) then known = known + 1 else unknown = unknown + 1 end
        end
    end
    return known, total, unknown
end

local BANK_TIP_CAP = 8
local pendingItemLoads = {}

local function QualityColor(quality)
    quality = tonumber(quality) or 1
    if ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality] then
        local c = ITEM_QUALITY_COLORS[quality]
        if c.hex then return c.hex end
        if c.r then
            return string.format("|cff%02x%02x%02x", (c.r or 1) * 255, (c.g or 1) * 255, (c.b or 1) * 255)
        end
    end
    if quality >= 4 then return "|cffa335ee" end
    if quality == 3 then return "|cff0070dd" end
    if quality == 2 then return "|cff1eff00" end
    return "|cffffffff"
end

function RecipesData:RequestItem(itemID)
    itemID = tonumber(itemID)
    if not itemID then return end
    pendingItemLoads[itemID] = true
    if C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then
        pcall(C_Item.RequestLoadItemDataByID, itemID)
    end
end

function RecipesData:ItemInfo(itemID, fallbackName)
    itemID = tonumber(itemID)
    local name, quality, icon
    if itemID and C_Item and type(C_Item.GetItemInfo) == "function" then
        local ok, n, _, q, _, _, _, _, _, _, tex = pcall(C_Item.GetItemInfo, itemID)
        if ok then name, quality, icon = n, q, tex end
    end
    if (not name or name == "") and itemID and type(GetItemInfo) == "function" then
        local ok, n, _, q, _, _, _, _, _, _, tex = pcall(GetItemInfo, itemID)
        if ok then name, quality, icon = n, q, tex end
    end
    if (not name or name == "") and itemID and C_Item and type(C_Item.GetItemNameByID) == "function" then
        local ok, n = pcall(C_Item.GetItemNameByID, itemID)
        if ok then name = n end
    end
    if (not icon or icon == "") and itemID then
        if C_Item and type(C_Item.GetItemIconByID) == "function" then
            local ok, tex = pcall(C_Item.GetItemIconByID, itemID)
            if ok then icon = tex end
        elseif type(GetItemIcon) == "function" then
            local ok, tex = pcall(GetItemIcon, itemID)
            if ok then icon = tex end
        end
    end
    if type(name) ~= "string" or name == "" then
        self:RequestItem(itemID)
        name = fallbackName
    end
    if type(name) ~= "string" or name == "" or name:match("^%d+$") then
        name = (type(fallbackName) == "string" and fallbackName ~= "" and not fallbackName:match("^%d+$")) and fallbackName or "Unknown item"
    end
    return name, quality, icon
end

function RecipesData:CollectBankItems(recipesList, petsList)
    local items = {}
    recipesList = recipesList or {}
    petsList = petsList or {}
    for i = 1, #recipesList do
        local row = recipesList[i]
        if row and row.status == "BANK" and not row.skipped and row.entry then
            local e = row.entry
            items[#items + 1] = {
                kind = "recipe",
                entry = e,
                itemID = e.itemID,
                name = e.name,
                qty = e.itemID and self:BankCount(e.itemID) or 1,
            }
        end
    end
    local PD = ZC.PetsData
    for i = 1, #petsList do
        local row = petsList[i]
        if row and row.status == "BANK" and not row.skipped and row.entry then
            local e = row.entry
            local qty = 1
            if e.itemID and PD and PD.BankCount then
                qty = PD:BankCount(e.itemID)
            elseif e.itemID then
                qty = self:BankCount(e.itemID)
            end
            items[#items + 1] = {
                kind = "pet",
                entry = e,
                itemID = e.itemID,
                name = e.name,
                qty = qty,
            }
        end
    end
    return items
end

function RecipesData:BankItemReason(item)
    if not item then return nil end
    if item.kind == "quest" then
        if item.needQty then
            return string.format("%d in bank, need %d (%s)", item.qty or 0, item.needQty, item.questName or "Quest")
        end
        return "needed for " .. (item.questName or "Quest")
    end
    if item.kind == "starter" then
        local text = "starts " .. (item.questName or "Quest")
        if item.reqLevel and item.lowLevel then
            text = text .. ". Requires level " .. tostring(item.reqLevel)
        end
        return text
    end
    if item.kind == "pet" then
        return "Pet"
    end
    local e = item.entry
    if not e then return "Recipe" end
    local reason = "Teaches " .. (e.profession or "a profession")
    local rank = e.profession and self:GetProfessionRank(e.profession)
    if e.skillReq and type(rank) == "number" and rank < e.skillReq then
        reason = reason .. ". Needs " .. e.profession .. " " .. tostring(e.skillReq)
    elseif e.profession and rank == 0 then
        reason = reason .. ". You do not have " .. e.profession .. " yet"
    end
    return reason
end

function RecipesData:BankItemLine(item)
    local name, quality, icon = self:ItemInfo(item.itemID, item.name)
    local label = QualityColor(quality) .. name .. "|r"
    if item.kind ~= "quest" and item.kind ~= "starter" and item.qty and item.qty > 1 then
        label = label .. " x" .. tostring(item.qty)
    end
    if icon then
        label = "|T" .. tostring(icon) .. ":14|t " .. label
    end
    local reason = self:BankItemReason(item)
    if reason then
        if item.kind == "quest" or item.kind == "starter" then
            label = label .. ": " .. reason
        else
            label = label .. "  |cFFB8B0A0" .. reason .. "|r"
        end
    end
    return label
end

function RecipesData:AddBankTooltip(stop)
    if not GameTooltip or type(stop) ~= "table" or stop.kind ~= "BANK" then return end
    local items = stop.bankItems
    if type(items) ~= "table" or #items == 0 then return end
    self._bankTipStop = stop
    if stop.bankFromLastVisit then
        GameTooltip:AddLine("As of your last bank visit", 0.75, 0.75, 0.75, true)
    end
    local shown = math.min(BANK_TIP_CAP, #items)
    for i = 1, shown do
        GameTooltip:AddLine(self:BankItemLine(items[i]), 1, 1, 1, true)
    end
    if #items > shown then
        GameTooltip:AddLine("+" .. tostring(#items - shown) .. " more", 0.75, 0.75, 0.75)
    end
end

function RecipesData:OnItemInfoReceived(itemID)
    itemID = tonumber(itemID)
    if not itemID or not pendingItemLoads[itemID] then return end
    pendingItemLoads[itemID] = nil
    if not GameTooltip or not GameTooltip.IsShown or not GameTooltip:IsShown() then return end
    local stop = self._bankTipStop
    if not stop then return end
    if ZC.UI and ZC.UI.RefreshBankTooltip then
        ZC.UI:RefreshBankTooltip(stop)
    elseif ZC.Arrow and ZC.Arrow.RefreshTooltip then
        ZC.Arrow:RefreshTooltip()
    end
end
