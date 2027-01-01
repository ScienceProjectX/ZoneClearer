local addonName, ZC = ...

local SecretsData = {}
ZC.SecretsData = SecretsData

-- Verified WoW: Forever (1.60.1) Library Books (all 40 locations + 2nd copy + faction librarians)
-- and verified Zone Secrets (Cozy Sleeping Bag, The Dawn Waker, Black Market Vendor).
-- Sources: Wowhead Forever, foreverspec.com, warcraftmaps.com (verified Dec 2026).
--
-- Fields:
--   id        : unique string key (saved in ZoneClearerDB.collectedSecrets when marked found)
--   kind      : "BOOK" | "SECRET" | "LIBRARIAN"
--   mapID     : WoW uiMapID (e.g. 1413 = The Barrens)
--   x, y      : 0..100 zone map coordinates
--   name      : display title
--   subzone   : location / landmark hint
--   faction   : "ALL" | "Alliance" | "Horde"
--   minLevel  : suggested level bracket start (informational)
--   questID   : optional quest ID for automatic completion detection via IsQuestFlaggedCompleted
--   notes     : extra hint shown in tooltip / checklist

SecretsData.ENTRIES = {
    -------------------------------------------------------------------------
    -- ALL 40 WO: FOREVER LIBRARY BOOKS
    -------------------------------------------------------------------------
    -- Level 1-10
    { id = "book_01", questID = 79092, kind = "BOOK", mapID = 1429, x = 65.4, y = 70.1, name = "Archmage Theocritus' Research Journal", subzone = "Tower of Azora", faction = "ALL", minLevel = 1, notes = "Library Book #1 (Elwynn Forest). Hand in to your faction Librarian." },
    { id = "book_02", questID = 79091, kind = "BOOK", mapID = 1455, x = 76.1, y = 10.2, name = "Archmage Antonidas: The Unabridged Autobiography", subzone = "Hall of Explorers", faction = "ALL", minLevel = 1, notes = "Library Book #2 (Ironforge). Also reported near 76.3, 10.8." },
    { id = "book_03", questID = 79094, kind = "BOOK", mapID = 1454, x = 38.5, y = 78.2, name = "The Lessons of Ta'zo", subzone = "Valley of Spirits", faction = "Horde", minLevel = 1, notes = "Library Book #3 (Orgrimmar, Horde only)." },
    { id = "book_04", questID = 79095, kind = "BOOK", mapID = 1420, x = 59.5, y = 52.3, name = "The Apothecary's Metaphysical Primer", subzone = "Brill", faction = "ALL", minLevel = 1, notes = "Library Book #4 (Tirisfal Glades)." },

    -- Level 10-20
    { id = "book_05", questID = 79096, kind = "BOOK", mapID = 1421, x = 43.4, y = 41.2, name = "Ataeric: On Arcane Curiosities", subzone = "The Sepulcher", faction = "Horde", minLevel = 10, notes = "Library Book #5 (Silverpine Forest, Horde only)." },
    { id = "book_06", questID = 78127, kind = "BOOK", mapID = 1421, x = 63.5, y = 63.1, name = "The Dalaran Digest, Vol. 23", subzone = "Ambermill", faction = "ALL", minLevel = 10, notes = "Library Book #6 (Silverpine Forest)." },
    { id = "book_07", questID = 78124, kind = "BOOK", mapID = 1439, x = 59.6, y = 22.2, name = "Nar'thalas Almanac, Vol. 74", subzone = "Ruins of Mathystra", faction = "ALL", minLevel = 10, notes = "Library Book #7 (Darkshore)." },
    { id = "book_08", questID = 79093, kind = "BOOK", mapID = 1436, x = 52.7, y = 53.7, name = "Rumi of Gnomeregan: The Collected Works", subzone = "Sentinel Hill", faction = "ALL", minLevel = 10, notes = "Library Book #8 (Westfall). Second copy also exists in Loch Modan (Thelsamar 35.6, 48.9)." },
    { id = "book_08_alt", questID = 79093, kind = "BOOK", mapID = 1432, x = 35.6, y = 48.9, name = "Rumi of Gnomeregan: The Collected Works (2nd Copy)", subzone = "Thelsamar", faction = "ALL", minLevel = 10, shareId = "book_08", notes = "Library Book #8 alternate copy (Loch Modan). Shares credit with Westfall copy." },
    { id = "book_09", questID = 78148, kind = "BOOK", mapID = 1432, x = 77.5, y = 14.1, name = "Runes of the Sorcerer-Kings", subzone = "Mo'grosh Stronghold", faction = "ALL", minLevel = 10, notes = "Library Book #9 (Loch Modan, inside cave/crypt)." },
    { id = "book_10", questID = 78142, kind = "BOOK", mapID = 1436, x = 45.4, y = 70.4, name = "Bewitchments and Glamours", subzone = "Moonbrook", faction = "ALL", minLevel = 10, notes = "Library Book #10 (Westfall)." },
    { id = "book_11", questID = 78145, kind = "BOOK", mapID = 1413, x = 56.3, y = 8.8,  name = "Arcanic Systems Manual", subzone = "The Sludge Fen", faction = "ALL", minLevel = 10, notes = "Library Book #11 (The Barrens)." },
    { id = "book_12", questID = 79097, kind = "BOOK", mapID = 1413, x = 62.7, y = 36.3, name = "Baxtan: On Destructive Magics", subzone = "Ratchet", faction = "ALL", minLevel = 10, notes = "Library Book #12 (The Barrens)." },
    { id = "book_13", questID = 78143, kind = "BOOK", mapID = 1413, x = 46.0, y = 36.0, name = "Secrets of the Dreamers", subzone = "Lushwater Oasis (Cave)", faction = "ALL", minLevel = 10, notes = "Library Book #13 (The Barrens, inside cave/crypt, approximate pin)." },
    { id = "book_14", questID = 78149, kind = "BOOK", mapID = 1442, x = 74.4, y = 85.7, name = "Fury of the Land", subzone = "Grimtotem Post", faction = "ALL", minLevel = 15, notes = "Library Book #14 (Stonetalon Mountains)." },

    -- Level 20-40
    { id = "book_15", questID = 78147, kind = "BOOK", mapID = 1431, x = 6.7,  y = 28.5, name = "Crimes Against Anatomy", subzone = "The Hushed Bank (Crypt)", faction = "ALL", minLevel = 20, notes = "Library Book #15 (Duskwood, inside crypt; also reported at 16.7, 28.5)." },
    { id = "book_16", questID = 78146, kind = "BOOK", mapID = 1437, x = 33.6, y = 47.9, name = "Goaz Scrolls", subzone = "Whelgar's Excavation Site", faction = "ALL", minLevel = 20, notes = "Library Book #16 (Wetlands)." },
    { id = "book_17", questID = 79947, kind = "BOOK", mapID = 1441, x = 34.0, y = 40.0, name = "Geomancy: The Stone-Cold Truth", subzone = "Darkcloud Pinnacle", faction = "ALL", minLevel = 25, notes = "Library Book #17 (Thousand Needles)." },
    { id = "book_18", questID = 79948, kind = "BOOK", mapID = 1416, x = 48.5, y = 57.6, name = "Defensive Magics 101", subzone = "Gallows' Corner", faction = "ALL", minLevel = 30, notes = "Library Book #18 (Alterac Mountains)." },
    { id = "book_19", questID = 79949, kind = "BOOK", mapID = 1417, x = 73.0, y = 65.0, name = "A Web of Lies: Debunking Myths and Legends", subzone = "Witherbark Village", faction = "ALL", minLevel = 30, notes = "Library Book #19 (Arathi Highlands)." },
    { id = "book_20", questID = 79950, kind = "BOOK", mapID = 1443, x = 55.0, y = 28.0, name = "Demons and You", subzone = "Thunder Axe Fortress", faction = "ALL", minLevel = 30, notes = "Library Book #20 (Desolace)." },
    { id = "book_21", questID = 79535, kind = "BOOK", mapID = 1434, x = 41.5, y = 50.8, name = "Basilisks: Should Petrification be Feared?", subzone = "Crystalvein Mine", faction = "ALL", minLevel = 30, notes = "Library Book #21 (Stranglethorn Vale)." },

    -- Level 35-50
    { id = "book_22", questID = 79951, kind = "BOOK", mapID = 1418, x = 57.0, y = 39.0, name = "Mummies: A Guide to the Unsavory Undead", subzone = "Badlands", faction = "ALL", minLevel = 35, notes = "Library Book #22 (Badlands)." },
    { id = "book_23", questID = 79952, kind = "BOOK", mapID = 1445, x = 57.0, y = 21.0, name = "RwlRwlRwlRwl!", subzone = "Witch Hill", faction = "ALL", minLevel = 35, notes = "Library Book #23 (Dustwallow Marsh)." },
    { id = "book_24", questID = 79953, kind = "BOOK", mapID = 1435, x = 61.0, y = 22.0, name = "A Luddite's Guide to Caring for Your Demonic Pet", subzone = "Fallow Sanctuary", faction = "ALL", minLevel = 35, notes = "Library Book #24 (Swamp of Sorrows)." },
    { id = "book_25", questID = 81947, kind = "BOOK", mapID = 1435, x = 70.0, y = 51.0, name = "Sanguine Sorcery", subzone = "Pool of Tears", faction = "ALL", minLevel = 35, notes = "Library Book #25 (Swamp of Sorrows)." },
    { id = "book_26", questID = 81951, kind = "BOOK", mapID = 1444, x = 50.6, y = 15.7, name = "The Liminal and the Arcane", subzone = "Feralas", faction = "ALL", minLevel = 40, notes = "Library Book #26 (Feralas; community pin, verify on live)." },
    { id = "book_27", questID = 81949, kind = "BOOK", mapID = 1446, x = 72.7, y = 47.8, name = "Legends of the Tidesages", subzone = "Lost Rigger Cove", faction = "ALL", minLevel = 40, notes = "Library Book #27 (Tanaris)." },
    { id = "book_28", questID = 81954, kind = "BOOK", mapID = 1425, x = 36.0, y = 72.7, name = "Venomous Journeys", subzone = "Shadra'Alor", faction = "ALL", minLevel = 40, notes = "Library Book #28 (The Hinterlands)." },
    { id = "book_29", questID = 81955, kind = "BOOK", mapID = 1427, x = 37.0, y = 49.0, name = "A Mind of Metal", subzone = "The Cauldron", faction = "ALL", minLevel = 45, notes = "Library Book #29 (Searing Gorge)." },

    -- Level 47-60
    { id = "book_30", questID = 81956, kind = "BOOK", mapID = 1419, x = 55.3, y = 32.2, name = "Conjurer's Codex", subzone = "Blasted Lands", faction = "ALL", minLevel = 47, notes = "Library Book #30 (Blasted Lands)." },
    { id = "book_31", questID = 81952, kind = "BOOK", mapID = 1447, x = 20.0, y = 61.0, name = "Everyday Etiquette", subzone = "Haldarr Encampment", faction = "ALL", minLevel = 47, notes = "Library Book #31 (Azshara)." },
    { id = "book_32", questID = 84397, kind = "BOOK", mapID = 1448, x = 65.2, y = 3.2,  name = "Northern Kalimdor - A Comprehensive Guide", subzone = "Timbermaw Hold", faction = "ALL", minLevel = 48, notes = "Library Book #32 (Felwood)." },
    { id = "book_33", questID = 84396, kind = "BOOK", mapID = 1428, x = 29.0, y = 37.5, name = "Magma or Lava?", subzone = "Blackrock Mountain", faction = "ALL", minLevel = 50, notes = "Library Book #33 (Burning Steppes / Blackrock Mountain, approximate pin)." },
    { id = "book_34", questID = 84402, kind = "BOOK", mapID = 1422, x = 69.4, y = 72.8, name = "Necromancy 101", subzone = "Caer Darrow", faction = "ALL", minLevel = 50, notes = "Library Book #34 (Western Plaguelands)." },
    { id = "book_35", questID = 84395, kind = "BOOK", mapID = 1422, x = 38.0, y = 54.0, name = "Undead Potatoes", subzone = "Felstone Field", faction = "ALL", minLevel = 50, notes = "Library Book #35 (Western Plaguelands)." },
    { id = "book_36", questID = 81953, kind = "BOOK", inDungeon = true, mapID = 1428, x = 29.0, y = 37.5, name = "Stonewrought Design", subzone = "Inside Blackrock Depths", faction = "ALL", minLevel = 52, notes = "Library Book #36 (Inside Blackrock Depths; pin marks Blackrock Mountain entrance)." },
    { id = "book_37", questID = 84398, kind = "BOOK", mapID = 1423, x = 71.8, y = 48.2, name = "A Study of the Light", subzone = "Light's Hope Chapel", faction = "ALL", minLevel = 53, notes = "Library Book #37 (Eastern Plaguelands)." },
    { id = "book_38", questID = 84401, kind = "BOOK", inDungeon = true, mapID = 1423, x = 26.5, y = 15.0, name = "Scourge: Undead Menace or Misunderstood?", subzone = "Stratholme", faction = "ALL", minLevel = 55, notes = "Library Book #38 (Eastern Plaguelands / Stratholme)." },
    { id = "book_39", questID = 84400, kind = "BOOK", mapID = 1423, x = 47.3, y = 42.3, name = "The Knight and the Lady", subzone = "Blackwood Lake", faction = "ALL", minLevel = 53, notes = "Library Book #39 (Eastern Plaguelands)." },
    { id = "book_40", questID = 84399, kind = "BOOK", mapID = 1452, x = 61.0, y = 38.0, name = "Ka-Boom!", subzone = "Everlook", faction = "ALL", minLevel = 55, notes = "Library Book #40 (Winterspring)." },

    -- Faction Librarians (Book Turn-In NPCs)
    { id = "librarian_alliance", kind = "LIBRARIAN", mapID = 1453, x = 49.0, y = 86.4, name = "Librarian: Garion Wendell (Book Turn-In)", subzone = "Mage Quarter, Wizard's Sanctum", faction = "Alliance", minLevel = 1, notes = "Turn in collected Library Books here (rewards at 10, 20, 25, 35 books)." },
    { id = "librarian_horde", kind = "LIBRARIAN", mapID = 1458, x = 74.0, y = 32.4, name = "Librarian: Owen Thadd (Book Turn-In)", subzone = "The Magic Quarter", faction = "Horde", minLevel = 1, notes = "Turn in collected Library Books here (rewards at 10, 20, 25, 35 books)." },

    -------------------------------------------------------------------------
    -- VERIFIED WOW: FOREVER ZONE SECRETS
    -------------------------------------------------------------------------
    -- Cozy Sleeping Bag Secret Chain (+3% XP buff + 12-slot bag + Student Fodder)
    -- Horde starts 79007 at the Barrens remains and turns it in at the Westfall remains.
    -- Alliance starts 79008 at the Westfall remains and turns it in at the Barrens remains.
    -- Stepping Stones 79192 starts at the Nailed Plank beside the turn-in remains.
    { id = "secret_csb_barrens", chain = "CSB", csbStop = "barrens", kind = "SECRET", mapID = 1413, x = 46.0, y = 74.0, name = "Cozy Sleeping Bag: Burned-Out Remains", subzone = "South of Camp Taurajo", faction = "ALL", minLevel = 14, notes = "Horde: click the Burned-Out Remains to start ... and that note you found (79007). Alliance: turn in 79008 here, then click the nearby Nailed Plank for Stepping Stones (79192)." },
    { id = "secret_csb_westfall", chain = "CSB", csbStop = "westfall", kind = "SECRET", mapID = 1436, x = 37.0, y = 50.0, name = "Cozy Sleeping Bag: Westfall Remains", subzone = "Alexston Farmstead", faction = "ALL", minLevel = 14, notes = "Alliance: click the Burned-Out Remains to start ... and that note you found (79008). Horde: turn in 79007 here, then click the nearby Nailed Plank for Stepping Stones (79192)." },
    { id = "secret_csb_stonetalon_litter", chain = "CSB", csbStop = "stonetalon_litter", kind = "SECRET", mapID = 1442, x = 40.6, y = 52.4, name = "Cozy Sleeping Bag: Pocket Litter", subzone = "Abandoned camp northeast of Sun Rock Retreat", faction = "ALL", minLevel = 14, notes = "Turn in Stepping Stones (79192) and accept Scramble (79980) from the Pocket Litter." },
    { id = "secret_csb_stonetalon_dirt", chain = "CSB", csbStop = "stonetalon_dirt", kind = "SECRET", mapID = 1442, x = 39.6, y = 49.9, name = "Cozy Sleeping Bag: Mound of Dirt", subzone = "Ledge north of the abandoned camp", faction = "ALL", minLevel = 14, notes = "Turn in Scramble (79980) and accept Wet Job (79974) from the Mound of Dirt." },
    { id = "secret_csb_lochmodan", chain = "CSB", csbStop = "lochmodan", kind = "SECRET", mapID = 1432, x = 49.0, y = 12.0, name = "Cozy Sleeping Bag: Carved Figurine", subzone = "Stonewrought Dam", faction = "ALL", minLevel = 14, notes = "Turn in Wet Job (79974) and accept Eagle's Fist (79975) from the Carved Figurine." },
    { id = "secret_csb_arathi", chain = "CSB", csbStop = "arathi", kind = "SECRET", mapID = 1417, x = 22.5, y = 24.2, name = "Cozy Sleeping Bag: Messenger Bag", subzone = "Thoradin's Wall", faction = "ALL", minLevel = 14, notes = "Turn in Eagle's Fist (79975) at the Messenger Bag, then open the Hastily Rolled-Up Satchel for This Must Be the Place (79976)." },

    -- The Dawn Waker Secret Chain (Zephras Isle / Darkshore / Ashenvale)
    { id = "secret_dw_ring", kind = "SECRET", mapID = 2521, x = 41.7, y = 23.4, name = "Dawn Waker: Ancient Heirloom Ring", subzone = "Zephras Isle (Top Floor)", faction = "ALL", minLevel = 10, notes = "Part 1 of the Dawn Waker secret chain on Zephras Isle." },
    { id = "secret_dw_hilt", kind = "SECRET", mapID = 2521, x = 58.1, y = 24.1, name = "Dawn Waker: Ancient Hilt", subzone = "Zephras Isle", faction = "ALL", minLevel = 10, notes = "Part 1 of the Dawn Waker secret chain on Zephras Isle." },
    { id = "secret_dw_ealaane", kind = "SECRET", mapID = 2521, x = 65.9, y = 74.4, name = "Dawn Waker: Ealaane (Trade Hilt)", subzone = "Zephras Isle", faction = "ALL", minLevel = 10, notes = "Take the Ancient Hilt to Ealaane." },
    { id = "secret_dw_darkshore_water", kind = "SECRET", mapID = 1439, x = 58.9, y = 22.6, name = "Dawn Waker: Water Structure", subzone = "Ruins of Mathystra", faction = "Alliance", minLevel = 22, notes = "Part 2 (Alliance): Baron Marinous / Befouled Water Globe." },
    { id = "secret_dw_ashenvale_spirit", kind = "SECRET", mapID = 1440, x = 15.7, y = 19.3, name = "Dawn Waker: Highborne Spirit", subzone = "Zoram Strand", faction = "ALL", minLevel = 22, notes = "Part 3: Equip Ancient Heirloom with Befouled Water Globe in bags." },
}

SecretsData.BY_MAP = {}
for i = 1, #SecretsData.ENTRIES do
    local e = SecretsData.ENTRIES[i]
    if e.mapID and e.kind ~= "LIBRARIAN" then
        local list = SecretsData.BY_MAP[e.mapID]
        if not list then
            list = {}
            SecretsData.BY_MAP[e.mapID] = list
        end
        list[#list + 1] = e
    end
end

---------------------------------------------------------------------------
-- v1.1.0: Flight point catalog (verified WoW: Forever 1.60.1 flight nodes,
-- NPC IDs and coordinates cross-checked against QuestieDB_Forever).
-- Used only to give Flight Masters friendly hub names and to match taxi-map
-- node names ("Crossroads, The Barrens") to QuestieDB Flight Master NPCs.
-- Flight Masters themselves are discovered live from QuestieDB NpcDB.
---------------------------------------------------------------------------
SecretsData.FLIGHT_NODES = {
    { key = "fp:stormwind", npcID = 352, name = "Stormwind", mapID = 1453, x = 71.3, y = 72.2, faction = "Alliance", aliases = { "stormwind" } },
    { key = "fp:ironforge", npcID = 1573, name = "Ironforge", mapID = 1455, x = 55.5, y = 47.7, faction = "Alliance", aliases = { "ironforge" } },
    { key = "fp:sentinel_hill", npcID = 523, name = "Sentinel Hill", mapID = 1436, x = 56.6, y = 52.6, faction = "Alliance", aliases = { "sentinel hill" } },
    { key = "fp:lakeshire", npcID = 931, name = "Lakeshire", mapID = 1433, x = 25.5, y = 59.4, faction = "Alliance", aliases = { "lakeshire" } },
    { key = "fp:darkshire", npcID = 2409, name = "Darkshire", mapID = 1431, x = 77.5, y = 44.3, faction = "Alliance", aliases = { "darkshire" } },
    { key = "fp:thelsamar", npcID = 1572, name = "Thelsamar", mapID = 1432, x = 33.9, y = 51.0, faction = "Alliance", aliases = { "thelsamar" } },
    { key = "fp:menethil", npcID = 1571, name = "Menethil Harbor", mapID = 1437, x = 9.5, y = 59.7, faction = "Alliance", aliases = { "menethil" } },
    { key = "fp:southshore", npcID = 2432, name = "Southshore", mapID = 1424, x = 49.3, y = 52.3, faction = "Alliance", aliases = { "southshore" } },
    { key = "fp:refuge_pointe", npcID = 2835, name = "Refuge Pointe", mapID = 1417, x = 45.7, y = 46.1, faction = "Alliance", aliases = { "refuge pointe" } },
    { key = "fp:aerie_peak", npcID = 8018, name = "Aerie Peak", mapID = 1425, x = 11.1, y = 46.2, faction = "Alliance", aliases = { "aerie peak" } },
    { key = "fp:chillwind", npcID = 12596, name = "Chillwind Camp", mapID = 1422, x = 42.9, y = 85.1, faction = "Alliance", aliases = { "chillwind" } },
    { key = "fp:lhc_a", npcID = 12617, name = "Light's Hope Chapel", mapID = 1423, x = 71.8, y = 49.6, faction = "Alliance", aliases = { "light's hope" } },
    { key = "fp:thorium_a", npcID = 2941, name = "Thorium Point", mapID = 1427, x = 37.9, y = 30.9, faction = "Alliance", aliases = { "thorium point" } },
    { key = "fp:morgans_vigil", npcID = 2299, name = "Morgan's Vigil", mapID = 1428, x = 84.3, y = 68.3, faction = "Alliance", aliases = { "morgan's vigil" } },
    { key = "fp:nethergarde", npcID = 8609, name = "Nethergarde Keep", mapID = 1419, x = 65.5, y = 24.3, faction = "Alliance", aliases = { "nethergarde" } },
    { key = "fp:booty_bay_a", npcID = 2859, name = "Booty Bay", mapID = 1434, x = 27.5, y = 77.8, faction = "Alliance", aliases = { "booty bay" } },
    { key = "fp:farholde", npcID = 257087, name = "Farholde Keep", mapID = 2548, x = 60.6, y = 81.5, faction = "Alliance", aliases = { "farholde" } },
    { key = "fp:undercity", npcID = 4551, name = "Undercity", mapID = 1458, x = 63.3, y = 48.6, faction = "Horde", aliases = { "undercity" } },
    { key = "fp:sepulcher", npcID = 2226, name = "The Sepulcher", mapID = 1421, x = 45.6, y = 42.6, faction = "Horde", aliases = { "sepulcher" } },
    { key = "fp:tarren_mill", npcID = 2389, name = "Tarren Mill", mapID = 1424, x = 60.1, y = 18.6, faction = "Horde", aliases = { "tarren mill" } },
    { key = "fp:hammerfall", npcID = 2851, name = "Hammerfall", mapID = 1417, x = 73.0, y = 32.7, faction = "Horde", aliases = { "hammerfall" } },
    { key = "fp:revantusk", npcID = 4314, name = "Revantusk Village", mapID = 1425, x = 81.7, y = 81.8, faction = "Horde", aliases = { "revantusk" } },
    { key = "fp:lhc_h", npcID = 12636, name = "Light's Hope Chapel", mapID = 1423, x = 70.5, y = 47.6, faction = "Horde", aliases = { "light's hope" } },
    { key = "fp:kargath", npcID = 2861, name = "Kargath", mapID = 1418, x = 4.0, y = 44.8, faction = "Horde", aliases = { "kargath" } },
    { key = "fp:thorium_h", npcID = 3305, name = "Thorium Point", mapID = 1427, x = 34.8, y = 30.9, faction = "Horde", aliases = { "thorium point" } },
    { key = "fp:flame_crest", npcID = 13177, name = "Flame Crest", mapID = 1428, x = 65.7, y = 24.2, faction = "Horde", aliases = { "flame crest" } },
    { key = "fp:stonard", npcID = 6026, name = "Stonard", mapID = 1435, x = 46.1, y = 54.8, faction = "Horde", aliases = { "stonard" } },
    { key = "fp:gromgol", npcID = 1387, name = "Grom'gol", mapID = 1434, x = 32.5, y = 29.4, faction = "Horde", aliases = { "grom'gol" } },
    { key = "fp:booty_bay_h", npcID = 2858, name = "Booty Bay", mapID = 1434, x = 26.9, y = 77.1, faction = "Horde", aliases = { "booty bay" } },
    { key = "fp:rogmar", npcID = 255993, name = "Rog'mar", mapID = 2548, x = 59.6, y = 45.1, faction = "Horde", aliases = { "rog'mar", "rogmar" } },
    { key = "fp:ruttheran", npcID = 3838, name = "Rut'theran Village", mapID = 1438, x = 58.4, y = 94.0, faction = "Alliance", aliases = { "rut'theran", "darnassus" } },
    { key = "fp:auberdine", npcID = 3841, name = "Auberdine", mapID = 1439, x = 36.3, y = 45.6, faction = "Alliance", aliases = { "auberdine" } },
    { key = "fp:astranaar", npcID = 4267, name = "Astranaar", mapID = 1440, x = 34.4, y = 48.0, faction = "Alliance", aliases = { "astranaar" } },
    { key = "fp:stonetalon_peak", npcID = 4407, name = "Stonetalon Peak", mapID = 1442, x = 36.4, y = 7.2, faction = "Alliance", aliases = { "stonetalon peak" } },
    { key = "fp:nijels_point", npcID = 6706, name = "Nijel's Point", mapID = 1443, x = 64.7, y = 10.5, faction = "Alliance", aliases = { "nijel's point" } },
    { key = "fp:feathermoon", npcID = 8019, name = "Feathermoon", mapID = 1444, x = 30.2, y = 43.3, faction = "Alliance", aliases = { "feathermoon" } },
    { key = "fp:thalanaar", npcID = 4319, name = "Thalanaar", mapID = 1444, x = 89.5, y = 45.9, faction = "Alliance", aliases = { "thalanaar" } },
    { key = "fp:theramore", npcID = 4321, name = "Theramore", mapID = 1445, x = 67.5, y = 51.3, faction = "Alliance", aliases = { "theramore" } },
    { key = "fp:gadgetzan_a", npcID = 7823, name = "Gadgetzan", mapID = 1446, x = 51.0, y = 29.3, faction = "Alliance", aliases = { "gadgetzan" } },
    { key = "fp:talrendis", npcID = 12577, name = "Talrendis Point", mapID = 1447, x = 11.9, y = 77.6, faction = "Alliance", aliases = { "talrendis" } },
    { key = "fp:talonbranch", npcID = 12578, name = "Talonbranch Glade", mapID = 1448, x = 62.5, y = 24.2, faction = "Alliance", aliases = { "talonbranch" } },
    { key = "fp:moonglade_a", npcID = 10897, name = "Moonglade", mapID = 1450, x = 48.1, y = 67.3, faction = "Alliance", aliases = { "moonglade", "nighthaven" } },
    { key = "fp:cenarion_a", npcID = 15177, name = "Cenarion Hold", mapID = 1451, x = 50.6, y = 34.5, faction = "Alliance", aliases = { "cenarion hold" } },
    { key = "fp:everlook_a", npcID = 11138, name = "Everlook", mapID = 1452, x = 62.3, y = 36.6, faction = "Alliance", aliases = { "everlook" } },
    { key = "fp:orgrimmar", npcID = 3310, name = "Orgrimmar", mapID = 1454, x = 45.1, y = 63.9, faction = "Horde", aliases = { "orgrimmar" } },
    { key = "fp:thunder_bluff", npcID = 2995, name = "Thunder Bluff", mapID = 1456, x = 47.0, y = 49.8, faction = "Horde", aliases = { "thunder bluff" } },
    { key = "fp:crossroads", npcID = 3615, name = "Crossroads", mapID = 1413, x = 51.5, y = 30.3, faction = "Horde", aliases = { "crossroads" } },
    { key = "fp:camp_taurajo", npcID = 10378, name = "Camp Taurajo", mapID = 1413, x = 44.5, y = 59.2, faction = "Horde", aliases = { "taurajo" } },
    { key = "fp:splintertree", npcID = 12616, name = "Splintertree Post", mapID = 1440, x = 73.2, y = 61.6, faction = "Horde", aliases = { "splintertree" } },
    { key = "fp:zoramgar", npcID = 11901, name = "Zoram'gar Outpost", mapID = 1440, x = 12.2, y = 33.8, faction = "Horde", aliases = { "zoram'gar" } },
    { key = "fp:sun_rock", npcID = 4312, name = "Sun Rock Retreat", mapID = 1442, x = 45.1, y = 59.8, faction = "Horde", aliases = { "sun rock" } },
    { key = "fp:freewind", npcID = 4317, name = "Freewind Post", mapID = 1441, x = 45.1, y = 49.1, faction = "Horde", aliases = { "freewind" } },
    { key = "fp:shadowprey", npcID = 6726, name = "Shadowprey Village", mapID = 1443, x = 21.6, y = 74.1, faction = "Horde", aliases = { "shadowprey" } },
    { key = "fp:camp_mojache", npcID = 8020, name = "Camp Mojache", mapID = 1444, x = 75.5, y = 44.4, faction = "Horde", aliases = { "mojache" } },
    { key = "fp:brackenwall", npcID = 11899, name = "Brackenwall Village", mapID = 1445, x = 35.6, y = 31.9, faction = "Horde", aliases = { "brackenwall" } },
    { key = "fp:gadgetzan_h", npcID = 7824, name = "Gadgetzan", mapID = 1446, x = 51.6, y = 25.4, faction = "Horde", aliases = { "gadgetzan" } },
    { key = "fp:valormok", npcID = 8610, name = "Valormok", mapID = 1447, x = 22.0, y = 49.6, faction = "Horde", aliases = { "valormok" } },
    { key = "fp:bloodvenom", npcID = 11900, name = "Bloodvenom Post", mapID = 1448, x = 34.4, y = 54.0, faction = "Horde", aliases = { "bloodvenom" } },
    { key = "fp:moonglade_h", npcID = 12740, name = "Moonglade", mapID = 1450, x = 32.1, y = 66.6, faction = "Horde", aliases = { "moonglade", "nighthaven" } },
    { key = "fp:cenarion_h", npcID = 15178, name = "Cenarion Hold", mapID = 1451, x = 48.7, y = 36.7, faction = "Horde", aliases = { "cenarion hold" } },
    { key = "fp:everlook_h", npcID = 11139, name = "Everlook", mapID = 1452, x = 60.5, y = 36.3, faction = "Horde", aliases = { "everlook" } },
    { key = "fp:ratchet", npcID = 16227, name = "Ratchet", mapID = 1413, x = 63.1, y = 37.2, faction = "ALL", aliases = { "ratchet" } },
    { key = "fp:marshals_refuge", npcID = 10583, name = "Marshal's Refuge", mapID = 1449, x = 45.2, y = 5.8, faction = "ALL", aliases = { "marshal's refuge" } },
    { key = "fp:hyjal_foothills", npcID = nil, name = "Tainted Foothills", mapID = 2482, x = 55.1, y = 82.5, faction = "ALL", aliases = { "tainted foothills", "hyjal" } },
    { key = "fp:hyjal_summit", npcID = 41861, name = "Summit of Eternity", mapID = 2482, x = 68.7, y = 46.8, faction = "ALL", aliases = { "summit of eternity" } },
}

-- Druid-only gossip flyers in Moonglade: flagged FLIGHT_MASTER but no taxi map.
SecretsData.EXCLUDED_FLIGHT_NPCS = {
    [11798] = true, -- Bunthen Plainswind
    [11800] = true, -- Silva Fil'naveth
}

SecretsData.FLIGHT_BY_NPC = {}
for i = 1, #SecretsData.FLIGHT_NODES do
    local n = SecretsData.FLIGHT_NODES[i]
    if n.npcID then SecretsData.FLIGHT_BY_NPC[n.npcID] = n end
end

function SecretsData.NormalizeTaxiName(name)
    if type(name) ~= "string" then return "" end
    local s = string.lower(name)
    s = string.gsub(s, "|c%x%x%x%x%x%x%x%x", "")
    s = string.gsub(s, "|r", "")
    s = string.gsub(s, "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
end

function SecretsData.ShortTaxiName(name)
    local s = SecretsData.NormalizeTaxiName(name)
    local short = string.match(s, "^([^,]+)") or s
    short = string.gsub(short, "%s+$", "")
    return short
end

local function FactionOK(nodeFaction, playerFaction)
    return nodeFaction == "ALL" or not playerFaction or nodeFaction == playerFaction
end

-- Match a taxi node name to a catalog node (exact short name, alias, or containment).
function SecretsData:MatchFlightNodeByName(rawName, playerFaction, hintMapID)
    local full = self.NormalizeTaxiName(rawName)
    if full == "" then return nil end
    local short = self.ShortTaxiName(rawName)
    local best, bestScore = nil, -1
    for i = 1, #self.FLIGHT_NODES do
        local n = self.FLIGHT_NODES[i]
        if FactionOK(n.faction, playerFaction) then
            local score = -1
            local nl = string.lower(n.name)
            if short == nl or full == nl then
                score = 100
            else
                for j = 1, #(n.aliases or {}) do
                    local a = string.lower(n.aliases[j])
                    if short == a then score = 90 break end
                end
                if score < 0 and #nl >= 5 and string.find(full, nl, 1, true) then
                    score = 50 + #nl
                end
            end
            if score >= 0 then
                if hintMapID and n.mapID == hintMapID then score = score + 20 end
                if score > bestScore then bestScore, best = score, n end
            end
        end
    end
    return best
end

-- Nearest catalog node on a map (used for catalog-only nodes without an NPC ID).
function SecretsData:NearestFlightNode(mapID, x, y, playerFaction, maxDist)
    local best, bestD = nil, maxDist or 4.0
    for i = 1, #self.FLIGHT_NODES do
        local n = self.FLIGHT_NODES[i]
        if n.mapID == mapID and FactionOK(n.faction, playerFaction) then
            local dx, dy = (n.x - x), (n.y - y)
            local d = math.sqrt(dx * dx + dy * dy)
            if d < bestD then bestD, best = d, n end
        end
    end
    return best
end

-- v1.6.1: bag contents, rebuilt once per refresh.
SecretsData.bagItemNames = {}

local function NormItemName(n)
    if type(n) ~= "string" then return nil end
    n = string.lower(n):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    n = n:gsub("[%p]", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    n = n:gsub("^book%s+", "")
    -- tolerate singular/plural "secret(s)"
    n = n:gsub("^secret%s", "secrets "):gsub("%ssecret%s", " secrets ")
    return n
end
SecretsData.NormItemName = NormItemName

SecretsData.bagsDirty = true
SecretsData.lastBagScanAt = nil

function SecretsData:MarkBagsDirty()
    self.bagsDirty = true
end

function SecretsData:ScanBags()
    local names, ids = {}, {}
    local numSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
    local getLink = (C_Container and C_Container.GetContainerItemLink) or GetContainerItemLink
    local getID = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
    if type(numSlots) == "function" then
        for bag = 0, 4 do
            local okN, n = pcall(numSlots, bag)
            for slot = 1, (okN and tonumber(n)) or 0 do
                if type(getLink) == "function" then
                    local okL, link = pcall(getLink, bag, slot)
                    if okL and type(link) == "string" then
                        local key = NormItemName(link:match("%[(.-)%]"))
                        if key then names[key] = true end
                        local lid = tonumber(link:match("item:(%d+)"))
                        if lid then ids[lid] = true end
                    end
                end
                if type(getID) == "function" then
                    local okI, iid = pcall(getID, bag, slot)
                    iid = okI and tonumber(iid) or nil
                    if iid then
                        ids[iid] = true
                        local nm
                        if C_Item and type(C_Item.GetItemNameByID) == "function" then
                            local okName, name = pcall(C_Item.GetItemNameByID, iid)
                            if ZC.NoteApiRead then ZC:NoteApiRead("item names", okName, okName and "ok" or "read failed") end
                            if okName then nm = name end
                        end
                        if not nm then
                            local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
                            if type(getItemInfo) == "function" then
                                local okN2, name = pcall(getItemInfo, iid)
                                if okN2 then nm = name end
                            end
                        end
                        local key = NormItemName(nm)
                        if key then names[key] = true end
                    end
                end
            end
        end
    end
    self.bagItemNames = names
    self.bagItemIDs = ids
    self.bagsDirty = false
    self.lastBagScanAt = (GetTime and GetTime()) or 0
    return names
end

function SecretsData:EnsureBagsScanned()
    local now = (GetTime and GetTime()) or 0
    if self.bagsDirty ~= false or not self.lastBagScanAt or (now - self.lastBagScanAt) >= 5.0 or now < self.lastBagScanAt then
        return self:ScanBags()
    end
    return self.bagItemNames
end

local function ItemCount(id)
    if not id then return 0 end
    local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
    if type(fn) ~= "function" then return 0 end
    local ok, c = pcall(fn, id, true)
    return (ok and tonumber(c)) or 0
end

local function IsSecretQuestCompleted(qid)
    if not qid then return false end
    if ZC.QuestData and type(ZC.QuestData.IsQuestCompleted) == "function" then
        local ok, done = pcall(ZC.QuestData.IsQuestCompleted, ZC.QuestData, qid)
        if ok and done then return true end
    end
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        local ok, done = pcall(C_QuestLog.IsQuestFlaggedCompleted, qid)
        if ok and done then return true end
    elseif _G.IsQuestFlaggedCompleted then
        local ok, done = pcall(_G.IsQuestFlaggedCompleted, qid)
        if ok and done then return true end
    end
    return false
end

function SecretsData:IsInBags(entry)
    if not entry then return false end
    if entry.itemID and (ItemCount(entry.itemID) > 0 or (self.bagItemIDs and self.bagItemIDs[entry.itemID])) then return true end
    -- Book quest objective item, resolved from QuestieDB once.
    if not entry.itemID and entry.questID and _G.QuestDB and _G.QuestDB.Get then
        local ok, obj = pcall(_G.QuestDB.Get, entry.questID, "objectives")
        if ok and type(obj) == "table" and type(obj[3]) == "table" and obj[3][1] then
            local it = obj[3][1]
            entry.itemID = type(it) == "table" and it[1] or it
            if entry.itemID and (ItemCount(entry.itemID) > 0 or (self.bagItemIDs and self.bagItemIDs[entry.itemID])) then return true end
        end
    end
    local names = self.bagItemNames or {}
    for _, nm in pairs({ entry.itemName or false, entry.name or false }) do
        if nm == false then nm = nil end
        local key = NormItemName(nm)
        if key and names[key] then return true end
        if key then
            local stripped = key:gsub("%s*%b()%s*$", "")
            if names[stripped] then return true end
        end
    end
    return false
end

function SecretsData:IsCollected(entry)
    if not entry then return false end
    -- Library books are items carried to the faction Librarian to complete entry.questID;
    -- while still in bags (before turn-in) they are "carrying", not completed.
    if entry.kind ~= "BOOK" and self:IsInBags(entry) then return true end
    local db = ZoneClearerDB and ZoneClearerDB.collectedSecrets
    local key = entry.shareId or entry.id
    if db and (db[key] or db[entry.id]) then
        return true
    end
    if entry.questID and IsSecretQuestCompleted(entry.questID) then
        return true
    end
    -- v1.7.10: a Cozy Sleeping Bag stop is done once its start quest is in the log
    -- or the chain has moved past that object. These entries had no questID, so an
    -- accepted quest such as Horde 79007 left secret_csb_barrens on the route.
    if entry.chain == "CSB" and self:IsCSBStopDone(entry) then
        return true
    end
    return false
end

-- "carrying": a Library Book is in the player's bags (or its turn-in quest is active)
-- and not yet handed in to the faction Librarian. For the sleeping-bag chain, carrying
-- means this zone's object is done and the next click is in another zone.
function SecretsData:IsCarrying(entry, activeLog)
    if not entry then return false end
    if entry.chain == "CSB" then
        return self:IsCSBStopDone(entry, activeLog) and self:CSBNeedsOutbound(entry, activeLog)
    end
    if self:IsCollected(entry) then return false end
    if entry.kind == "BOOK" and self:IsInBags(entry) then return true end
    if not entry.questID or type(activeLog) ~= "table" then return false end
    return activeLog[entry.questID] ~= nil or activeLog[tostring(entry.questID)] ~= nil
end

function SecretsData:GetCarryingBooks(activeLog, playerFaction)
    local out, seen = {}, {}
    for i = 1, #self.ENTRIES do
        local e = self.ENTRIES[i]
        if e.kind == "BOOK" and (e.faction == "ALL" or not playerFaction or e.faction == playerFaction) then
            local key = e.shareId or e.id
            if not seen[key] and self:IsCarrying(e, activeLog) then
                seen[key] = true
                out[#out + 1] = e
            end
        end
    end
    return out
end

SecretsData.CSB_QUESTS = {
    hordeStart = 79007,      -- ... and that note you found
    allianceStart = 79008,
    stepping = 79192,        -- Stepping Stones
    scramble = 79980,        -- Scramble
    wetJob = 79974,          -- Wet Job
    eagle = 79975,           -- Eagle's Fist
    place = 79976,           -- This Must Be the Place
}

function SecretsData:CSBActiveLog(activeLog)
    if type(activeLog) == "table" then return activeLog end
    if ZC.QuestData and ZC.QuestData.GetActiveQuestLog then
        local ok, log = pcall(ZC.QuestData.GetActiveQuestLog, ZC.QuestData)
        if ok and type(log) == "table" then return log end
    end
    return {}
end

function SecretsData:CSBFaction(faction)
    if faction == "Alliance" or faction == "Horde" then return faction end
    if UnitFactionGroup then
        local ok, f = pcall(UnitFactionGroup, "player")
        if ok and (f == "Alliance" or f == "Horde") then return f end
    end
    return "Horde"
end

function SecretsData:CSBQuestFlagged(qid)
    return IsSecretQuestCompleted(qid)
end

function SecretsData:CSBQuestInLog(qid, activeLog)
    if not qid or type(activeLog) ~= "table" then return false end
    return activeLog[qid] ~= nil or activeLog[tostring(qid)] ~= nil
end

function SecretsData:CSBOrder(faction)
    local startQ = (faction == "Alliance") and self.CSB_QUESTS.allianceStart or self.CSB_QUESTS.hordeStart
    return { startQ, self.CSB_QUESTS.stepping, self.CSB_QUESTS.scramble, self.CSB_QUESTS.wetJob, self.CSB_QUESTS.eagle, self.CSB_QUESTS.place }
end

-- A chain quest counts as finished if it is flagged, or if any later chain quest
-- is already in the log or flagged.
function SecretsData:CSBQuestDone(qid, activeLog, faction)
    activeLog = self:CSBActiveLog(activeLog)
    faction = self:CSBFaction(faction)
    local order = self:CSBOrder(faction)
    local seen = false
    for i = 1, #order do
        if order[i] == qid then seen = true end
        if seen and order[i] ~= qid then
            if self:CSBQuestInLog(order[i], activeLog) or self:CSBQuestFlagged(order[i]) then
                return true
            end
        end
    end
    return self:CSBQuestFlagged(qid)
end

-- Next object the player should click for the sleeping-bag chain.
function SecretsData:GetCSBCurrentTarget(activeLog, faction)
    activeLog = self:CSBActiveLog(activeLog)
    faction = self:CSBFaction(faction)
    local Q = self.CSB_QUESTS
    local startQ = (faction == "Alliance") and Q.allianceStart or Q.hordeStart
    local startStop = (faction == "Alliance") and "westfall" or "barrens"
    local turnStop = (faction == "Alliance") and "barrens" or "westfall"

    if not self:CSBQuestDone(startQ, activeLog, faction) then
        if self:CSBQuestInLog(startQ, activeLog) then
            return { stop = turnStop, questID = startQ, action = "turnin" }
        end
        return { stop = startStop, questID = startQ, action = "pickup" }
    end
    if not self:CSBQuestDone(Q.stepping, activeLog, faction) then
        if self:CSBQuestInLog(Q.stepping, activeLog) then
            return { stop = "stonetalon_litter", questID = Q.stepping, action = "turnin" }
        end
        return { stop = turnStop, questID = Q.stepping, action = "pickup" }
    end
    if not self:CSBQuestDone(Q.scramble, activeLog, faction) then
        if self:CSBQuestInLog(Q.scramble, activeLog) then
            return { stop = "stonetalon_dirt", questID = Q.scramble, action = "turnin" }
        end
        return { stop = "stonetalon_litter", questID = Q.scramble, action = "pickup" }
    end
    if not self:CSBQuestDone(Q.wetJob, activeLog, faction) then
        if self:CSBQuestInLog(Q.wetJob, activeLog) then
            return { stop = "lochmodan", questID = Q.wetJob, action = "turnin" }
        end
        return { stop = "stonetalon_dirt", questID = Q.wetJob, action = "pickup" }
    end
    if not self:CSBQuestDone(Q.eagle, activeLog, faction) then
        if self:CSBQuestInLog(Q.eagle, activeLog) then
            return { stop = "arathi", questID = Q.eagle, action = "turnin" }
        end
        return { stop = "lochmodan", questID = Q.eagle, action = "pickup" }
    end
    if not self:CSBQuestDone(Q.place, activeLog, faction) then
        return { stop = "arathi", questID = Q.place, action = self:CSBQuestInLog(Q.place, activeLog) and "turnin" or "pickup" }
    end
    return nil
end

function SecretsData:CSBEntryForStop(stopKey)
    if not stopKey then return nil end
    for i = 1, #self.ENTRIES do
        local e = self.ENTRIES[i]
        if e.chain == "CSB" and e.csbStop == stopKey then return e end
    end
    return nil
end

function SecretsData:IsCSBStopDone(entry, activeLog, faction)
    if not entry or entry.chain ~= "CSB" then return false end
    local target = self:GetCSBCurrentTarget(activeLog, faction)
    if not target then return true end
    -- Past this object once the current click is a later stop. The same object can
    -- still be current for a turn-in or the next pickup (Barrens remains, then plank).
    local order = { barrens = 1, westfall = 1, stonetalon_litter = 2, stonetalon_dirt = 3, lochmodan = 4, arathi = 5 }
    -- Faction start/turn-in order: Horde barrens then westfall; Alliance westfall then barrens.
    faction = self:CSBFaction(faction)
    if faction == "Alliance" then
        order.westfall, order.barrens = 1, 2
    else
        order.barrens, order.westfall = 1, 2
    end
    local here = order[entry.csbStop]
    local now = order[target.stop]
    if not here or not now then return false end
    return here < now
end

function SecretsData:CSBNeedsOutbound(entry, activeLog, faction)
    if not entry or entry.chain ~= "CSB" then return false end
    local target = self:GetCSBCurrentTarget(activeLog, faction)
    if not target then return false end
    local dest = self:CSBEntryForStop(target.stop)
    return dest and dest.mapID ~= entry.mapID
end

function SecretsData:GetCSBOutbound(entry, activeLog, faction)
    if not self:CSBNeedsOutbound(entry, activeLog, faction) then return nil end
    local target = self:GetCSBCurrentTarget(activeLog, faction)
    local dest = target and self:CSBEntryForStop(target.stop)
    if not dest then return nil end
    return {
        entry = dest,
        questID = target.questID,
        action = target.action,
        mapID = dest.mapID,
        x = dest.x,
        y = dest.y,
        name = dest.name,
    }
end

function SecretsData:SetCollected(entry, val)
    if not entry or not ZoneClearerDB then return end
    ZoneClearerDB.collectedSecrets = ZoneClearerDB.collectedSecrets or {}
    local key = entry.shareId or entry.id
    ZoneClearerDB.collectedSecrets[key] = val and true or nil
    ZoneClearerDB.collectedSecrets[entry.id] = val and true or nil
end

function SecretsData:GetEntriesForZone(uiMapID, playerFaction)
    local out = {}
    if not uiMapID then return out end
    local list = self.BY_MAP and self.BY_MAP[uiMapID]
    if not list then return out end
    for i = 1, #list do
        local e = list[i]
        if e.faction == "ALL" or not playerFaction or e.faction == playerFaction then
            out[#out + 1] = e
        end
    end
    return out
end

---------------------------------------------------------------------------
-- v1.1.0 Flights: per-character cache of unlocked flight points
---------------------------------------------------------------------------
local Flights = {}
ZC.Flights = Flights

local function DB()
    if not ZoneClearerDB then return nil end
    ZoneClearerDB.flightNodes = ZoneClearerDB.flightNodes or { names = {}, npcs = {}, keys = {}, scanned = false }
    local f = ZoneClearerDB.flightNodes
    f.names = f.names or {}
    f.npcs = f.npcs or {}
    f.keys = f.keys or {}
    return f
end
Flights.DB = DB

function Flights:MarkKnownNodeName(rawName, faction)
    local f = DB()
    if not f or type(rawName) ~= "string" or rawName == "" then return false end
    local SD = ZC.SecretsData
    local full = SD.NormalizeTaxiName(rawName)
    local short = SD.ShortTaxiName(rawName)
    local changed = not f.names[full]
    f.names[full] = true
    if short ~= "" then f.names[short] = true end
    local node = SD:MatchFlightNodeByName(rawName, faction)
    if node then
        if not f.keys[node.key] then changed = true end
        f.keys[node.key] = true
        if node.npcID then f.npcs[node.npcID] = true end
    end
    return changed
end

function Flights:MarkKnownFlightPoint(fp)
    local f = DB()
    if not f or not fp then return end
    if fp.key then f.keys[fp.key] = true end
    if fp.npcID then f.npcs[fp.npcID] = true end
end

function Flights:IsKnown(fp)
    local f = DB()
    if not f or not fp then return false end
    if fp.key and f.keys[fp.key] then return true end
    if fp.npcID and f.npcs[fp.npcID] then return true end
    local SD = ZC.SecretsData
    if fp.node then
        local nl = string.lower(fp.node.name or "")
        if nl ~= "" and f.names[nl] then return true end
        for i = 1, #(fp.node.aliases or {}) do
            if f.names[string.lower(fp.node.aliases[i])] then return true end
        end
    end
    if fp.hubName and f.names[SD.NormalizeTaxiName(fp.hubName)] then return true end
    return false
end

function Flights:HasScanned()
    local f = DB()
    return f and f.scanned == true or false
end

-- Read the open taxi map. Returns changed(boolean), currentNode record or nil.
function Flights:ScanTaxiMap()
    local f = DB()
    if not f then return false, nil end
    if type(NumTaxiNodes) ~= "function" or type(TaxiNodeGetType) ~= "function" then return false, nil end
    local faction = UnitFactionGroup and UnitFactionGroup("player") or nil
    local changed = false
    local current = nil
    local okCount, count = pcall(NumTaxiNodes)
    count = (okCount and tonumber(count)) or 0
    for i = 1, count do
        local okT, nodeType = pcall(TaxiNodeGetType, i)
        -- CURRENT = standing here; REACHABLE = discovered & connected; DISTANT? treat discovered too.
        if okT and (nodeType == "CURRENT" or nodeType == "REACHABLE" or nodeType == "DISTANT") then
            local rawName = nil
            if type(TaxiNodeName) == "function" then
                local okN, n = pcall(TaxiNodeName, i)
                if okN then rawName = n end
            end
            if type(rawName) == "string" and rawName ~= "" then
                if self:MarkKnownNodeName(rawName, faction) then changed = true end
                if nodeType == "CURRENT" then
                    current = { name = rawName, index = i }
                end
            end
        end
    end
    if count > 0 and not f.scanned then
        f.scanned = true
        changed = true
    end
    if current then
        -- The flight master we are talking to is unlocked: mark nearest FP on the player's map.
        local mapID, px, py = ZC.QuestData:GetPlayerMapAndPos()
        local matched = false
        local node = ZC.SecretsData:MatchFlightNodeByName(current.name, faction, mapID)
        if node then
            local list = ZC.QuestData:GetFlightMastersForZone(node.mapID, faction)
            for i = 1, #list do
                if list[i].key == node.key or (node.npcID and list[i].npcID == node.npcID) then
                    self:MarkKnownFlightPoint(list[i])
                    matched = true
                end
            end
            f.keys[node.key] = true
        end
        if not matched and mapID and px and py then
            local list = ZC.QuestData:GetFlightMastersForZone(mapID, faction)
            local best, bestD = nil, 150 -- yards
            for i = 1, #list do
                local d = ZC.Router:DistanceYards(mapID, px, py, list[i].x, list[i].y)
                if d < bestD then bestD, best = d, list[i] end
            end
            if best then self:MarkKnownFlightPoint(best) end
        end
        changed = true
    end
    f.lastScan = time and time() or nil
    return changed, current
end

-- Intra-zone flight suggestion for the next stop.
-- Rules: next stop > 900 yds away; an unlocked FP within 350 yds of the player; another
-- unlocked FP in the same zone much closer to the stop, saving > 600 yds of overland travel.
function Flights:SuggestIntraZoneFlight(mapID, px, py, stop, flightPoints)
    if not mapID or not px or not py or not stop or type(flightPoints) ~= "table" then return nil end
    if stop.mapID and stop.mapID ~= mapID then return nil end
    local R = ZC.Router
    local direct = (R.WalkYards and R:WalkYards(mapID, px, py, stop.x, stop.y)) or R:DistanceYards(mapID, px, py, stop.x, stop.y)
    if direct <= 900 then return nil end
    local unlocked = {}
    for i = 1, #flightPoints do
        if flightPoints[i].known then unlocked[#unlocked + 1] = flightPoints[i] end
    end
    if #unlocked < 2 then return nil end

    local near, nearD = nil, 350
    for i = 1, #unlocked do
        local d = (R.WalkYards and R:WalkYards(mapID, px, py, unlocked[i].x, unlocked[i].y)) or R:DistanceYards(mapID, px, py, unlocked[i].x, unlocked[i].y)
        if d < nearD then nearD, near = d, unlocked[i] end
    end
    if not near then return nil end

    local bestDest, bestSave, bestDestD = nil, 600, nil
    for i = 1, #unlocked do
        local fp = unlocked[i]
        if fp ~= near then
            local dDest = (R.WalkYards and R:WalkYards(mapID, fp.x, fp.y, stop.x, stop.y)) or R:DistanceYards(mapID, fp.x, fp.y, stop.x, stop.y)
            local saving = direct - (nearD + dDest)
            if saving > bestSave and dDest < direct then
                bestSave, bestDest, bestDestD = saving, fp, dDest
            end
        end
    end
    if not bestDest then return nil end
    return {
        from = near,
        to = bestDest,
        saving = bestSave,
        direct = direct,
        text = "Fly via " .. (near.hubName or near.npcName or "Flight Master") .. " -> " .. (bestDest.hubName or bestDest.npcName or "Flight Master"),
    }
end

---------------------------------------------------------------------------
-- v1.2.1 Party Sync (opt-in, off by default). Logic lives here so no new
-- files are needed; Core.lua drives it.
--
-- Protocol (prefix ZCLEAR, channel PARTY or INSTANCE_CHAT), <= 250 bytes:
--   2|H|zone|level|seq|leaderFlag|guid|classFile  handshake start
--   2|S|seq|skill:rank,skill:rank    profession ranks (v1.7.20, optional)
--   2|A|seq|ids                      active quest ids (chunked)
--   2|C|seq|ids                      completed quest ids (chunked)
--   2|Q|seq|questID|idx:fulfilled:required[:type]|...  objective progress (v1.7.9, optional)
--   2|E|seq                          handshake end
--   2|P                              ping: please send me your state
--   2|O                              sync turned off
--   2|R|zone|seq|stopIds             route leader's ordered stop ids (chunked)
-- Older peers ignore unknown Q packets and extra H fields. New clients still accept H/A/C/E without Q.
---------------------------------------------------------------------------
local Sync = {}
ZC.Sync = Sync

Sync.PREFIX = "ZCLEAR"
Sync.VERSION = "2"
Sync.peers = {}           -- [shortName] = { zone, level, leader, active, completed, progress, hasProgress, lastSeen }
Sync.queue = {}           -- outgoing messages { msg, channel }
Sync.lastSend = 0
-- Prefix allowance is 10 messages, then 1 per second. Burst the handshake so
-- H/A/C/E leave immediately; later Q/route packets follow the regen rate.
Sync.BURST = 10
Sync.REGEN_PER_SEC = 1
Sync.HANDSHAKE_RESERVE = 6  -- keep tokens so a turn-in H/A/C/E is not stuck behind Q packets
Sync.allowance = 10
Sync.lastAllowanceAt = 0
Sync.MIN_INTERVAL = 0  -- allowance, not a fixed 0.50s gap, paces sends
Sync.THROTTLE_BACKOFF = 1.0
Sync.MAX_RETRIES = 3
Sync.STATE_MAX_RETRIES = 12  -- H/A/C/Q/E stay queued through throttle so counts can still arrive
Sync.backoffUntil = 0
Sync.seq = 0
Sync.routeSeq = 0
Sync.leaderRoute = nil    -- { from, zone, keys = {...}, seq }
Sync.stats = { tx = 0, rx = 0, rxOther = 0, txFail = 0, lastError = nil, lastTx = nil, lastRx = nil, lastRxFrom = nil }
Sync.linkedNotices = {}  -- session memory: one chat notice per peer

local function Now()
    return (GetTime and GetTime()) or 0
end
Sync.Now = Now

local function IsSecret(v)
    if type(issecretvalue) == "function" then
        local ok, secret = pcall(issecretvalue, v)
        if ok and secret then return true end
    end
    return false
end

local function SafeBool(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if not ok or IsSecret(v) then return nil end
    return v and true or false
end

local function Log(msg)
    if ZC.Log then pcall(ZC.Log, ZC, msg) end
end

function Sync.ShortName(name)
    if type(name) ~= "string" or IsSecret(name) then return nil end
    if Ambiguate then
        local ok, a = pcall(Ambiguate, name, "none")
        if ok and type(a) == "string" and a ~= "" then name = a end
    end
    -- Strip a trailing -Realm only (keeps compound names intact).
    local s = name:gsub("%-[^%-]*$", "")
    s = s:match("^%s*(.-)%s*$")
    if s == "" then return nil end
    return s
end

function Sync.MyName()
    return Sync.ShortName(UnitName and UnitName("player") or nil) or ""
end

-- v1.2.2: WoW: Forever uses two-word character names ("Stellar Taygar"), while
-- UnitName() may return only the first word. Compare GUID first, then full name,
-- then first word.
function Sync.FirstWord(name)
    local s = Sync.ShortName(name)
    if not s then return nil end
    return s:match("^([^%s]+)") or s
end

function Sync.DisplayName(name)
    return Sync.FirstWord(name) or tostring(name or "")
end

function Sync.MyGUID()
    if UnitGUID then
        local ok, g = pcall(UnitGUID, "player")
        if ok and type(g) == "string" and not IsSecret(g) then return g end
    end
    return nil
end

function Sync.NamesMatch(a, b)
    local fa, fb = Sync.ShortName(a), Sync.ShortName(b)
    if not fa or not fb then return false end
    if fa == fb then return true end
    -- Only fall back to first-word comparison when one side omitted the surname.
    if fa:find("%s") and fb:find("%s") then return false end
    return Sync.FirstWord(fa) == Sync.FirstWord(fb)
end

-- Is this sender me? guid is optional (present in v1.2.2 PING/H packets).
function Sync.IsSelf(sender, guid)
    local mine = Sync.MyGUID()
    if guid and guid ~= "" and mine and guid == mine then return true end
    if guid and guid ~= "" and mine and guid ~= mine then
        -- Different GUID: definitely not me, unless names say otherwise? Trust GUID.
        return false
    end
    return Sync.NamesMatch(sender, UnitName and UnitName("player") or nil)
end

function Sync.IsEnabled()
    return ZoneClearerDB and ZoneClearerDB.syncGroup == true
end

-- One local chat line the first time this session links with a party member.
function Sync.NoticeLinkedPeer(name)
    name = Sync.ShortName(name) or name
    if type(name) ~= "string" or name == "" then return false end
    Sync.linkedNotices = Sync.linkedNotices or {}
    if Sync.linkedNotices[name] then return false end
    Sync.linkedNotices[name] = true
    if ZC.Print then
        ZC:Print("Party sync linked with " .. name .. ". Turn it off in /zc options.")
    end
    return true
end

function Sync.IsRaid()
    local r = SafeBool(IsInRaid)
    if r == nil and LE_PARTY_CATEGORY_HOME then r = SafeBool(IsInRaid, LE_PARTY_CATEGORY_HOME) end
    return r == true
end

-- Returns true when in a party (not a raid). Falls back to roster counts if
-- IsInGroup is missing or returns a secret value.
function Sync.InPartyNotRaid()
    if Sync.IsRaid() then return false end
    local g = SafeBool(IsInGroup)
    if g == true then return true end
    if LE_PARTY_CATEGORY_HOME then
        local h = SafeBool(IsInGroup, LE_PARTY_CATEGORY_HOME)
        if h == true then return true end
    end
    if g == false then
        -- double-check with subgroup count in case IsInGroup lags
        local n = GetNumSubgroupMembers and tonumber(GetNumSubgroupMembers()) or 0
        return (n or 0) > 0
    end
    local n = GetNumSubgroupMembers and tonumber(GetNumSubgroupMembers()) or nil
    if n and n > 0 then return true end
    local m = GetNumPartyMembers and tonumber(GetNumPartyMembers()) or nil
    if m and m > 0 then return true end
    if UnitExists and UnitExists("party1") then return true end
    return false
end

function Sync.Channel()
    if LE_PARTY_CATEGORY_INSTANCE and SafeBool(IsInGroup, LE_PARTY_CATEGORY_INSTANCE) then
        return "INSTANCE_CHAT"
    end
    return "PARTY"
end

function Sync.Register()
    local reg = (C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix) or RegisterAddonMessagePrefix
    if reg then
        local ok, res = pcall(reg, Sync.PREFIX)
        Sync.registered = ok
        Sync.registerResult = tostring(res)
        if not ok then Sync.stats.lastError = "register: " .. tostring(res) end
    else
        Sync.stats.lastError = "no RegisterAddonMessagePrefix"
    end
end

-- Returns "ok", "throttle", or "fail".
local function RawSend(msg, channel)
    local send = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage
    if not send then
        Sync.stats.lastError = "no SendAddonMessage"
        return "fail"
    end
    channel = channel or Sync.Channel()
    local ok, res = pcall(send, Sync.PREFIX, msg, channel)
    if not ok then
        Sync.stats.txFail = Sync.stats.txFail + 1
        Sync.stats.lastError = "send: " .. tostring(res)
        Log("TX error " .. tostring(res))
        return "fail"
    end
    if res == false or (type(res) == "number" and res ~= 0) then
        Sync.stats.txFail = Sync.stats.txFail + 1
        Sync.stats.lastError = "send result " .. tostring(res) .. " (" .. channel .. ")"
        if res == 3 then
            Log("TX throttled " .. msg:sub(1, 24))
            return "throttle"
        end
        Log("TX failed " .. tostring(res) .. " " .. msg:sub(1, 24))
        return "fail"
    end
    Sync.stats.tx = Sync.stats.tx + 1
    Sync.stats.lastTx = msg
    return "ok"
end
Sync.RawSend = RawSend

function Sync.Enqueue(msg, front)
    if type(msg) ~= "string" then return end
    if #msg > 250 then
        Sync.stats.lastError = "message too long (" .. #msg .. ")"
        return
    end
    if front then
        table.insert(Sync.queue, 1, { msg = msg })
    else
        Sync.queue[#Sync.queue + 1] = { msg = msg }
    end
end

local function RegenAllowance()
    local t = Now()
    local last = Sync.lastAllowanceAt or t
    if Sync.lastAllowanceAt == 0 then
        Sync.allowance = Sync.BURST or 10
        Sync.lastAllowanceAt = t
        return
    end
    local elapsed = t - last
    if elapsed > 0 then
        local burst = Sync.BURST or 10
        Sync.allowance = math.min(burst, (Sync.allowance or burst) + elapsed * (Sync.REGEN_PER_SEC or 1))
        Sync.lastAllowanceAt = t
    end
end

function Sync.HasQueuedHandshake()
    for i = 1, #Sync.queue do
        local msg = Sync.queue[i] and Sync.queue[i].msg
        if type(msg) == "string" and msg:match("^2|[HACES]|") then
            return true
        end
    end
    return false
end

function Sync.Pump()
    if #Sync.queue == 0 then return false end
    if not Sync.IsEnabled() or not Sync.InPartyNotRaid() then
        Sync.queue = {}
        return false
    end
    local t = Now()
    if t < (Sync.backoffUntil or 0) then return true end
    RegenAllowance()
    local sent = 0
    local burst = Sync.BURST or 10
    while #Sync.queue > 0 and sent < burst do
        t = Now()
        if t < (Sync.backoffUntil or 0) then break end
        if (Sync.allowance or 0) < 1 then break end
        if (Sync.MIN_INTERVAL or 0) > 0 and t - (Sync.lastSend or 0) < Sync.MIN_INTERVAL then break end
        local item = Sync.queue[1]
        local kind = item and item.msg and item.msg:match("^2|([A-Z]+)|")
        local priority = kind == "H" or kind == "A" or kind == "C" or kind == "E" or kind == "S" or kind == "P"
        if not priority and (Sync.allowance or 0) <= (Sync.HANDSHAKE_RESERVE or 6) then
            break
        end
        item = table.remove(Sync.queue, 1)
        local status = RawSend(item.msg)
        Sync.lastSend = t
        if status == "ok" or status == "fail" then
            if status == "ok" then
                Sync.allowance = (Sync.allowance or 1) - 1
                sent = sent + 1
            end
        elseif status == "throttle" then
            item.tries = (item.tries or 0) + 1
            local retryKind = item.msg:match("^2|([HACESQE])|")
            local limit = retryKind and (Sync.STATE_MAX_RETRIES or 12) or Sync.MAX_RETRIES
            Sync.allowance = 0
            if item.tries <= limit then
                table.insert(Sync.queue, 1, item)
                Sync.backoffUntil = t + Sync.THROTTLE_BACKOFF
                Sync.stats.retries = (Sync.stats.retries or 0) + 1
            else
                Sync.stats.dropped = (Sync.stats.dropped or 0) + 1
                Log("TX dropped after retries " .. item.msg:sub(1, 24))
            end
            break
        end
    end
    return #Sync.queue > 0
end

local function SortedKeys(set)
    local out = {}
    for k in pairs(set or {}) do out[#out + 1] = k end
    table.sort(out)
    return out
end

local function ChunkList(prefix, items, limit)
    local msgs, cur = {}, ""
    for _, id in ipairs(items) do
        local piece = tostring(id)
        local candidate = (cur == "") and piece or (cur .. "," .. piece)
        if #(prefix .. candidate) > (limit or 240) and cur ~= "" then
            msgs[#msgs + 1] = prefix .. cur
            cur = piece
        else
            cur = candidate
        end
    end
    if cur ~= "" or #msgs == 0 then msgs[#msgs + 1] = prefix .. cur end
    return msgs
end

function Sync.ImGroupLeader()
    if not Sync.InPartyNotRaid() then return false end
    if UnitIsGroupLeader then
        local v = SafeBool(UnitIsGroupLeader, "player")
        if v ~= nil then return v end
    end
    if GetPartyLeaderIndex then
        local ok, idx = pcall(GetPartyLeaderIndex)
        if ok and idx == 0 then return true end
    end
    return false
end

local function SanitizeType(t)
    if type(t) ~= "string" then return "" end
    t = t:gsub("[^%w]", "")
    if #t > 16 then t = t:sub(1, 16) end
    return t
end

-- Encode one active quest's objectives as 2|Q packets, splitting if needed.
function Sync.EncodeQuestProgress(seq, questID, objectives)
    local msgs = {}
    local prefix = "2|Q|" .. tostring(seq) .. "|" .. tostring(questID)
    local cur = prefix
    local any = false
    for i, obj in ipairs(objectives or {}) do
        local idx = tonumber(obj.index) or i
        local fulfilled = tonumber(obj.numFulfilled)
        local required = tonumber(obj.numRequired)
        if fulfilled and required and required > 0 then
            local piece = tostring(idx) .. ":" .. tostring(math.floor(fulfilled)) .. ":" .. tostring(math.floor(required))
            local typ = SanitizeType(obj.type)
            if typ ~= "" then piece = piece .. ":" .. typ end
            local candidate = cur .. "|" .. piece
            if #candidate > 240 and cur ~= prefix then
                msgs[#msgs + 1] = cur
                cur = prefix .. "|" .. piece
            else
                cur = candidate
            end
            any = true
        end
    end
    if any then msgs[#msgs + 1] = cur end
    return msgs
end

function Sync.ParseQuestProgress(parts, into)
    if type(parts) ~= "table" or type(into) ~= "table" then return nil end
    local qid = tonumber(parts[4])
    if not qid then return nil end
    local list = into[qid] or {}
    into[qid] = list
    for i = 5, #parts do
        local piece = parts[i]
        if type(piece) == "string" and piece ~= "" then
            local idx, fulfilled, required, typ = piece:match("^(%d+):(%-?%d+):(%-?%d+):?(.*)$")
            idx, fulfilled, required = tonumber(idx), tonumber(fulfilled), tonumber(required)
            if idx and fulfilled and required then
                list[#list + 1] = {
                    index = idx,
                    numFulfilled = fulfilled,
                    numRequired = required,
                    type = (typ and typ ~= "") and typ or nil,
                }
            end
        end
    end
    table.sort(list, function(a, b) return (a.index or 0) < (b.index or 0) end)
    return qid
end

-- Queue a full state broadcast. force=true puts it at the front (replies to PING).
function Sync.EncodeSkills(seq)
    local QD = ZC.QuestData
    if not QD or not QD.SKILL_NAMES or not QD.GetPlayerSkillRank then return nil end
    local ids = {}
    for skillID in pairs(QD.SKILL_NAMES) do ids[#ids + 1] = skillID end
    table.sort(ids)
    local bits = {}
    for i = 1, #ids do
        local skillID = ids[i]
        local ok, rank = pcall(QD.GetPlayerSkillRank, QD, skillID)
        if ok and rank ~= nil then
            bits[#bits + 1] = tostring(skillID) .. ":" .. tostring(math.floor(tonumber(rank) or 0))
        end
    end
    if #bits == 0 then return nil end
    local msg = "2|S|" .. tostring(seq) .. "|" .. table.concat(bits, ",")
    if #msg > 250 then return nil end
    return msg
end

function Sync.ParseSkills(payload)
    local skills = {}
    if type(payload) ~= "string" or payload == "" then return skills end
    for piece in string.gmatch(payload, "([^,]+)") do
        local skillID, rank = piece:match("^(%d+):(%-?%d+)$")
        skillID, rank = tonumber(skillID), tonumber(rank)
        if skillID and rank then skills[skillID] = rank end
    end
    return skills
end

function Sync.BroadcastState(zoneId, activeSet, completedSet, level, force, progress)
    if not Sync.IsEnabled() or not Sync.InPartyNotRaid() then return false end
    Sync.myZone, Sync.myActive, Sync.myCompleted, Sync.myLevel = zoneId, activeSet, completedSet, level
    if progress ~= nil then Sync.myProgress = progress end
    Sync.myHasProgress = true
    Sync.seq = Sync.seq + 1
    local seq = Sync.seq
    local leader = Sync.ImGroupLeader() and 1 or 0
    local classFile = ""
    if UnitClass then
        local ok, _, cf = pcall(UnitClass, "player")
        if ok and type(cf) == "string" then classFile = cf end
    end
    local msgs = { "2|H|" .. tostring(zoneId or 0) .. "|" .. tostring(level or 0) .. "|" .. tostring(seq) .. "|" .. leader .. "|" .. tostring(Sync.MyGUID() or "") .. "|" .. classFile .. "|" .. Sync.MyVersion() }
    local skillMsg = Sync.EncodeSkills and Sync.EncodeSkills(seq)
    if skillMsg then msgs[#msgs + 1] = skillMsg end
    for _, m in ipairs(ChunkList("2|A|" .. seq .. "|", SortedKeys(activeSet))) do msgs[#msgs + 1] = m end
    for _, m in ipairs(ChunkList("2|C|" .. seq .. "|", SortedKeys(completedSet))) do msgs[#msgs + 1] = m end
    -- E commits zone and completion. Q counts follow so a full quest log cannot
    -- hold the handshake end behind one progress packet per logged quest.
    msgs[#msgs + 1] = "2|E|" .. seq
    local prog = progress or Sync.myProgress or {}
    for _, qid in ipairs(SortedKeys(activeSet)) do
        local objs = prog[qid] or prog[tonumber(qid)] or prog[tostring(qid)]
        for _, m in ipairs(Sync.EncodeQuestProgress(seq, qid, objs)) do msgs[#msgs + 1] = m end
    end
    -- Always drop older queued state. A loot or turn-in must not wait behind
    -- stale H/A/C/Q/E snapshots. Replacing those packets also keeps the queue
    -- from growing, so this does not add sends. force still marks a ping reply.
    local keep = {}
    for _, it in ipairs(Sync.queue) do
        if it.msg:sub(1, 4) == "2|R|" or it.msg:sub(1, 4) == "2|T|" or it.msg:sub(1, 3) == "2|P" then keep[#keep + 1] = it end
    end
    Sync.queue = keep
    for i = #msgs, 1, -1 do Sync.Enqueue(msgs[i], true) end
    if force then
        Log("TX state zone " .. tostring(zoneId) .. " (reply)")
    else
        Log("TX state zone " .. tostring(zoneId))
    end
    Sync.lastStateBroadcastAt = Now()
    return true
end

function Sync.MyVersion()
    if ZC and ZC.GetAddonVersion then
        local ok, ver = pcall(ZC.GetAddonVersion, ZC)
        if ok and type(ver) == "string" and ver ~= "" and ver ~= "?" then return ver end
    end
    return ""
end

function Sync.SendPing(front)
    if Sync.IsEnabled() and Sync.InPartyNotRaid() then
        -- Extra version field is ignored by 1.20.5, and lets a newer client
        -- say when a partner is on a protocol it cannot read.
        Sync.Enqueue("2|P|" .. tostring(Sync.MyGUID() or "") .. "|" .. Sync.MyVersion(), front)
        return true
    end
    return false
end

function Sync.BroadcastOff()
    if Sync.InPartyNotRaid() then RawSend("2|O") end
    Sync.queue = {}
end

-- Route leader broadcasts ordered stop ids (up to maxN).
function Sync.BroadcastRoute(zoneId, stopIds, maxN)
    if not Sync.IsEnabled() or not Sync.InPartyNotRaid() then return end
    Sync.routeSeq = Sync.routeSeq + 1
    local seq = Sync.routeSeq
    local ids = {}
    for i = 1, math.min(#stopIds, maxN or 15) do
        local id = tostring(stopIds[i])
        if not id:find("[,|]") then ids[#ids + 1] = id end
    end
    local prefix = "2|R|" .. tostring(zoneId or 0) .. "|" .. seq .. "|"
    -- Replace any older queued route messages.
    local keep = {}
    for _, it in ipairs(Sync.queue) do
        if it.msg:sub(1, 4) ~= "2|R|" then keep[#keep + 1] = it end
    end
    Sync.queue = keep
    for _, m in ipairs(ChunkList(prefix, ids)) do Sync.Enqueue(m) end
end

Sync.partySkips = {}
Sync.skipSeq = 0

function Sync.BroadcastSkips()
    if not Sync.IsEnabled() or not Sync.InPartyNotRaid() then return end
    if not ZoneClearerDB or ZoneClearerDB.sharedSkip == false then return end
    Sync.skipSeq = (Sync.skipSeq or 0) + 1
    local ids = {}
    for id in pairs(ZoneClearerDB.ignoredStops or {}) do
        local s = tostring(id)
        if not s:find("[,|]") then ids[#ids + 1] = s end
    end
    table.sort(ids)
    local prefix = "2|K|" .. tostring(Sync.skipSeq) .. "|"
    local keep = {}
    for _, it in ipairs(Sync.queue) do
        if it.msg:sub(1, 4) ~= "2|K|" then keep[#keep + 1] = it end
    end
    Sync.queue = keep
    if #ids == 0 then
        Sync.Enqueue(prefix)
    else
        for _, m in ipairs(ChunkList(prefix, ids)) do Sync.Enqueue(m) end
    end
end

function Sync.RecoverDesync(now)
    if not Sync.IsEnabled() or not Sync.InPartyNotRaid() then return false end
    now = now or Now()
    local stale = false
    for name, peer in pairs(Sync.peers) do
        local seen = peer.lastSeen or 0
        if seen > 0 and (now - seen) > 15 then
            peer.desynced = true
            stale = true
        elseif peer.pendingSeq and not peer.zone and (now - seen) > 8 then
            peer.desynced = true
            stale = true
        else
            peer.desynced = false
        end
    end
    if stale and (now - (Sync.lastDesyncPingAt or 0)) >= 3 then
        Sync.lastDesyncPingAt = now
        Sync.SendPing(true)
        Sync.stats.lastError = "party sync looked stale; asked again"
        return true
    end
    return false
end

function Sync.DesyncText()
    local names = {}
    for name, peer in pairs(Sync.peers) do
        if peer.desynced then names[#names + 1] = Sync.DisplayName and Sync.DisplayName(name) or name end
    end
    table.sort(names)
    if #names == 0 then return nil end
    return "Out of sync with " .. table.concat(names, ", ") .. ". Retrying."
end

function Sync.BuildMySets(scan)
    local active, completed = {}, {}
    if not scan then return active, completed end
    if scan.syncActive then for q in pairs(scan.syncActive) do active[q] = true end end
    if scan.syncCompleted then for q in pairs(scan.syncCompleted) do completed[q] = true end end
    return active, completed
end

local function ParseIds(s, into)
    if type(s) ~= "string" then return end
    for id in string.gmatch(s, "([^,]+)") do
        local n = tonumber(id)
        if n then into[n] = true end
    end
end

function Sync.ClearAll(reason)
    local had = next(Sync.peers) ~= nil or Sync.leaderRoute ~= nil
    Sync.peers = {}
    Sync.leaderRoute = nil
    Sync.leaderTarget = nil
    Sync.queue = {}
    Sync.pendingRoute = nil
    if had then Log("Sync cleared" .. (reason and (": " .. reason) or "")) end
end

-- Returns action string or nil: "refresh", "ping"
function Sync.OnMessage(prefix, msg, channel, sender)
    if IsSecret(prefix) or IsSecret(msg) or IsSecret(channel) or IsSecret(sender) then
        Sync.stats.lastError = "secret addon message value"
        return nil
    end
    if prefix ~= Sync.PREFIX or type(msg) ~= "string" then return nil end
    if channel and channel ~= "PARTY" and channel ~= "INSTANCE_CHAT" then return nil end
    local from = Sync.ShortName(sender)
    if not from then return nil end
    local parts = {}
    for p in string.gmatch(msg .. "|", "(.-)|") do parts[#parts + 1] = p end
    local guid = nil
    if parts[2] == "P" or parts[2] == "PING" then guid = parts[3]
    elseif parts[2] == "H" then guid = parts[7]
    elseif Sync.peers[from] and Sync.peers[from].guid then guid = Sync.peers[from].guid end
    if Sync.IsSelf(sender, guid) then
        Sync.stats.rxSelf = (Sync.stats.rxSelf or 0) + 1
        return nil
    end
    Sync.stats.rx = Sync.stats.rx + 1
    Sync.stats.lastRx = msg
    Sync.stats.lastRxFrom = from

    if parts[1] ~= "2" and parts[1] ~= "1" then
        Sync.stats.rxOther = Sync.stats.rxOther + 1
        Sync.incompatible = Sync.incompatible or {}
        Sync.incompatible[from] = parts[1] or "?"
        return nil
    end
    local kind = parts[2]

    if kind == "O" then
        if Sync.peers[from] then Sync.peers[from] = nil end
        if Sync.leaderRoute and Sync.leaderRoute.from == from then Sync.leaderRoute = nil end
        Sync.partnerOff = Sync.partnerOff or {}
        Sync.partnerOff[from] = true
        Log("RX OFF from " .. from)
        return "refresh"
    end
    if not Sync.IsEnabled() then return nil end
    if not Sync.InPartyNotRaid() then return nil end

    if kind == "P" or kind == "PING" then
        Log("RX PING from " .. from)
        Sync.lastPingReply = Sync.lastPingReply or {}
        local last = Sync.lastPingReply[from]
        if last and Now() - last < 4 then
            return nil
        end
        Sync.lastPingReply[from] = Now()
        if parts[4] and parts[4] ~= "" then
            Sync.peerVersion = Sync.peerVersion or {}
            Sync.peerVersion[from] = parts[4]
        end
        if Sync.partnerOff then Sync.partnerOff[from] = nil end
        return "ping", from
    end
    if kind == "H" then
        local peer = Sync.peers[from] or {}
        Sync.peers[from] = peer
        peer.pendingZone = tonumber(parts[3])
        peer.level = tonumber(parts[4])
        peer.pendingSeq = parts[5]
        peer.pendingLeader = parts[6] == "1"
        if parts[7] and parts[7] ~= "" then peer.guid = parts[7] end
        if parts[8] and parts[8] ~= "" then peer.classFile = parts[8] end
        if parts[9] and parts[9] ~= "" then
            peer.version = parts[9]
            Sync.peerVersion = Sync.peerVersion or {}
            Sync.peerVersion[from] = parts[9]
        end
        if Sync.partnerOff then Sync.partnerOff[from] = nil end
        peer.pendingActive = {}
        peer.pendingCompleted = {}
        peer.pendingProgress = {}
        peer.pendingHasProgress = false
        peer.lastSeen = Now()
        return nil
    end
    if kind == "S" then
        local peer = Sync.peers[from]
        if not peer then return nil end
        local skills = Sync.ParseSkills(parts[4])
        local same = true
        local prev = peer.skills or {}
        for id, rank in pairs(skills or {}) do
            if prev[id] ~= rank then same = false; break end
        end
        if same then
            for id, rank in pairs(prev) do
                if not skills or skills[id] ~= rank then same = false; break end
            end
        end
        peer.skills = skills
        peer.lastSeen = Now()
        if same and peer.skillsSeen then return nil end
        peer.skillsSeen = true
        return "refresh"
    end
    if kind == "T" then
        Sync.leaderTarget = {
            from = from,
            zone = tonumber(parts[3]),
            kind = parts[4],
            canon = parts[5],
            x = (tonumber(parts[6]) or 0) / 100,
            y = (tonumber(parts[7]) or 0) / 100,
            title = parts[8] or "",
            at = Now(),
        }
        Log("RX leader target " .. tostring(parts[5]) .. " from " .. from)
        local prev = Sync._lastLeaderTarget
        local same = prev and prev.from == from and prev.canon == parts[5] and prev.x == Sync.leaderTarget.x and prev.y == Sync.leaderTarget.y
        Sync._lastLeaderTarget = { from = from, canon = parts[5], x = Sync.leaderTarget.x, y = Sync.leaderTarget.y }
        if same then return nil end
        return "route"
    end
    if kind == "K" then
        local seq, ids = parts[3], parts[4] or ""
        local pending = Sync.pendingSkips
        if not pending or pending.from ~= from or pending.seq ~= seq then
            pending = { from = from, seq = seq, ids = {} }
            Sync.pendingSkips = pending
            Sync.partySkips = {}
        end
        local changed = false
        for id in string.gmatch(ids, "([^,]+)") do
            pending.ids[id] = true
            if not Sync.partySkips[id] then changed = true end
            Sync.partySkips[id] = true
        end
        if not changed then return nil end
        return "refresh"
    end
    if kind == "R" then
        local zone, seq, ids = tonumber(parts[3]), parts[4], parts[5] or ""
        local pr = Sync.pendingRoute
        if not pr or pr.from ~= from or pr.seq ~= seq then
            pr = { from = from, zone = zone, seq = seq, keys = {}, chunks = {} }
            Sync.pendingRoute = pr
        end
        pr.chunks = pr.chunks or {}
        -- A repeated chunk of the same route must not append the stops again.
        if pr.chunks[ids] then
            return nil
        end
        pr.chunks[ids] = true
        for id in string.gmatch(ids, "([^,]+)") do pr.keys[#pr.keys + 1] = id end
        pr.zone = zone
        -- Apply immediately; chunks append in order.
        local prev = Sync.leaderRoute
        local same = prev and prev.from == from and prev.seq == seq and prev.zone == zone and #(prev.keys or {}) == #pr.keys
        if same then
            for i = 1, #pr.keys do
                if prev.keys[i] ~= pr.keys[i] then same = false; break end
            end
        end
        Sync.leaderRoute = { from = from, zone = zone, seq = seq, keys = pr.keys, at = Now() }
        if same then return nil end
        return "route"
    end
    local peer = Sync.peers[from]
    if not peer then return nil end
    if kind == "A" and parts[3] == peer.pendingSeq then
        ParseIds(parts[4], peer.pendingActive or {})
        return nil
    end
    if kind == "C" and parts[3] == peer.pendingSeq then
        peer.pendingCompleted = peer.pendingCompleted or {}
        ParseIds(parts[4], peer.pendingCompleted)
        -- Publish completions as soon as C arrives. A turn-in used to stay
        -- hidden until E, which waited behind every Q packet.
        peer.completed = peer.completed or {}
        peer.active = peer.active or {}
        local changed = false
        for qid in pairs(peer.pendingCompleted) do
            if not peer.completed[qid] then changed = true end
            peer.completed[qid] = true
            peer.active[qid] = nil
        end
        peer.lastSeen = Now()
        if not changed then return nil end
        return "refresh"
    end
    if kind == "Q" and (parts[3] == peer.pendingSeq or parts[3] == peer.lastSeq) then
        local parsed = {}
        local qid = Sync.ParseQuestProgress(parts, parsed)
        peer.pendingHasProgress = true
        -- Show loot counts as soon as they arrive. The panel used to keep the
        -- previous fraction until the handshake end packet.
        if qid then
            local before = Sync.ProgressFingerprint and Sync.ProgressFingerprint({ [qid] = (peer.progress and peer.progress[qid]) or {} }) or ""
            local after = Sync.ProgressFingerprint and Sync.ProgressFingerprint({ [qid] = parsed[qid] or {} }) or ""
            peer.pendingProgress = peer.pendingProgress or {}
            peer.pendingProgress[qid] = parsed[qid]
            peer.progress = peer.progress or {}
            peer.progress[qid] = parsed[qid]
            peer.hasProgress = true
            peer.lastSeen = Now()
            if before == after and before ~= "" then return nil end
        end
        return "refresh"
    end
    if kind == "E" and parts[3] == peer.pendingSeq then
        peer.zone = peer.pendingZone
        peer.level = tonumber(peer.level)
        peer.leader = peer.pendingLeader and true or false
        peer.active = peer.pendingActive or {}
        peer.completed = peer.pendingCompleted or {}
        if peer.pendingHasProgress then
            peer.progress = peer.pendingProgress or peer.progress or {}
            peer.hasProgress = true
        else
            peer.progress = peer.progress or {}
            peer.hasProgress = peer.hasProgress and true or false
        end
        local prevZone, prevActive, prevCompleted, prevProgress = peer._seenZone, peer._seenActive, peer._seenCompleted, peer._seenProgress
        local newSeq = peer.lastSeq ~= parts[3]
        peer.lastSeq = parts[3]
        peer.lastSeen = Now()
        peer.pendingActive, peer.pendingCompleted, peer.pendingProgress, peer.pendingHasProgress, peer.pendingSeq = nil, nil, nil, nil, nil
        Log("RX state from " .. from .. " zone " .. tostring(peer.zone))
        Sync.NoticeLinkedPeer(from)
        local activeFp = Sync.ProgressFingerprint and "" or ""
        local function setFp(set)
            local keys = {}
            for q in pairs(set or {}) do keys[#keys + 1] = tostring(q) end
            table.sort(keys)
            return table.concat(keys, ",")
        end
        local nowActive, nowCompleted = setFp(peer.active), setFp(peer.completed)
        local nowProgress = Sync.ProgressFingerprint and Sync.ProgressFingerprint(peer.progress or {}) or ""
        local same = prevZone == peer.zone and prevActive == nowActive and prevCompleted == nowCompleted and prevProgress == nowProgress
        peer._seenZone, peer._seenActive, peer._seenCompleted, peer._seenProgress = peer.zone, nowActive, nowCompleted, nowProgress
        if same and not newSeq then return nil end
        return "refresh"
    end
    return nil
end

-- Party roster units (excluding self).
function Sync.RosterUnits()
    local units, found = {}, false
    for i = 1, 4 do
        local unit = "party" .. i
        local exists = true
        if UnitExists then exists = UnitExists(unit) and true or false end
        if exists then
            local nm = UnitName and UnitName(unit)
            local g = nil
            if UnitGUID then
                local ok, gg = pcall(UnitGUID, unit)
                if ok and type(gg) == "string" and not IsSecret(gg) then g = gg end
            end
            if Sync.ShortName(nm) or g then
                units[#units + 1] = { unit = unit, name = nm, guid = g }
                found = true
            end
        end
    end
    return units, found
end

function Sync.PeerInRoster(key, peer, units)
    for _, u in ipairs(units) do
        if peer and peer.guid and u.guid and peer.guid == u.guid then return true end
        if u.name and Sync.NamesMatch(key, u.name) then return true end
    end
    return false
end

function Sync.PruneNotInGroup()
    if not Sync.InPartyNotRaid() then
        Sync.ClearAll("not in party")
        return
    end
    local units, found = Sync.RosterUnits()
    if not found then
        -- Could not read the roster; keep peers rather than wiping them.
        return
    end
    for name, peer in pairs(Sync.peers) do
        if not Sync.PeerInRoster(name, peer, units) then
            Sync.peers[name] = nil
            if Sync.leaderRoute and Sync.leaderRoute.from == name then Sync.leaderRoute = nil end
            Log("Pruned peer " .. tostring(name))
        end
    end
end

function Sync.GetPeersInZone(zoneId)
    local out = {}
    if not Sync.IsEnabled() or not Sync.InPartyNotRaid() then return out end
    for name, p in pairs(Sync.peers) do
        if p.zone and zoneId and tonumber(p.zone) == tonumber(zoneId) then
            out[#out + 1] = { name = name, display = Sync.DisplayName(name), active = p.active or {}, completed = p.completed or {}, progress = p.progress, hasProgress = p.hasProgress, leader = p.leader, guid = p.guid, classFile = p.classFile, level = p.level, skills = p.skills }
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

function Sync.StatusLine(mapID)
    if not Sync.IsEnabled() then
        return "|cFF7FB4FFParty Sync:|r |cFFAAAAAAoff|r"
    end
    if not Sync.InPartyNotRaid() then
        return "|cFF7FB4FFParty Sync:|r |cFFAAAAAAstandby (not in party)|r"
    end
    local peers = Sync.GetPeersInZone(mapID)
    if #peers > 0 then
        local names = {}
        for i = 1, #peers do names[#names + 1] = peers[i].display or peers[i].name end
        return "|cFF7FB4FFParty Sync:|r synced with " .. table.concat(names, ", ")
    end
    if Sync.PeerCount() > 0 then
        return "|cFF7FB4FFParty Sync:|r waiting (partner in another zone)..."
    end
    local offName
    for name in pairs(Sync.partnerOff or {}) do offName = name; break end
    if offName then
        return "|cFF7FB4FFParty Sync:|r partner has sync off (" .. tostring(Sync.DisplayName and Sync.DisplayName(offName) or offName) .. ")"
    end
    local badName, badVer
    for name, ver in pairs(Sync.incompatible or {}) do badName, badVer = name, ver; break end
    if badName then
        return "|cFF7FB4FFParty Sync:|r partner needs to update ZoneClearer (they have v" .. tostring(badVer) .. ")"
    end
    return "|cFF7FB4FFParty Sync:|r waiting for the partner's reply..."
end

function Sync.PeerCount()
    local n = 0
    for _ in pairs(Sync.peers) do n = n + 1 end
    return n
end

-- A peer entry is created when H arrives. Zone, active, and completed commit on E.
function Sync.HasCommittedPeer()
    for _, p in pairs(Sync.peers) do
        if p and p.zone then return true end
    end
    return false
end

function Sync.IsCollectObjective(obj)
    if type(obj) ~= "table" then return false end
    local typ = type(obj.type) == "string" and string.lower(obj.type) or ""
    if typ == "item" then return true end
    local text = type(obj.text) == "string" and string.lower(obj.text) or ""
    if text:find("collected", 1, true) then return true end
    return false
end

-- Fraction form only: "3/8" or "3/8 collected". Never "3 of 8".
function Sync.FormatObjectiveFraction(obj)
    if type(obj) ~= "table" then return nil end
    local fulfilled = tonumber(obj.numFulfilled)
    local required = tonumber(obj.numRequired)
    if not fulfilled or not required or required <= 0 then return nil end
    local frac = string.format("%d/%d", math.floor(fulfilled), math.floor(required))
    if Sync.IsCollectObjective(obj) then
        return frac .. " collected"
    end
    return frac
end

function Sync.FormatObjectiveList(objectives)
    if type(objectives) ~= "table" or #objectives == 0 then return nil end
    local parts = {}
    for i = 1, #objectives do
        local frac = Sync.FormatObjectiveFraction(objectives[i])
        if frac then parts[#parts + 1] = frac end
    end
    if #parts == 0 then return nil end
    return table.concat(parts, ", ")
end

-- Status text for one member on one quest.
-- completed -> "Complete"
-- active with counts -> "3/8 collected"
-- active without counts (older peer) -> "in progress"
-- neither accepted nor completed -> "Needs quest"
-- class/race/level cannot take the quest -> "Not eligible"
function Sync.FormatMemberQuestStatus(member)
    if type(member) ~= "table" then return "Needs quest" end
    if member.completed then return "Complete" end
    if not member.active then
        if member.eligible == false then return "Not eligible" end
        return "Needs quest"
    end
    if member.hasProgress then
        local formatted = Sync.FormatObjectiveList(member.progress)
        if formatted then return formatted end
    end
    return "in progress"
end

function Sync.QuestTitle(questID)
    local qid = tonumber(questID) or questID
    if Sync.myQuestTitles and (Sync.myQuestTitles[qid] or Sync.myQuestTitles[tostring(qid)]) then
        return Sync.myQuestTitles[qid] or Sync.myQuestTitles[tostring(qid)]
    end
    if _G.QuestDB and _G.QuestDB.Get then
        local ok, name = pcall(_G.QuestDB.Get, qid, "name")
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    return "Quest #" .. tostring(qid)
end

function Sync.BuildMyProgress(activeLog)
    local progress, titles = {}, {}
    local log = activeLog
    if type(log) ~= "table" then
        local QD = ZC.QuestData
        if not QD or not QD.GetActiveQuestLog then return progress, titles end
        local ok, got = pcall(QD.GetActiveQuestLog, QD)
        if not ok or type(got) ~= "table" then return progress, titles end
        log = got
    end
    for qid, info in pairs(log) do
        if type(info) == "table" then
            titles[qid] = info.title
            local objs = {}
            for i, o in ipairs(info.objectives or {}) do
                objs[i] = {
                    index = i,
                    text = o.text,
                    numFulfilled = o.numFulfilled,
                    numRequired = o.numRequired,
                    type = o.type,
                    finished = o.finished,
                }
            end
            progress[qid] = objs
        end
    end
    return progress, titles
end

function Sync.ProgressFingerprint(progress)
    local keys = SortedKeys(progress)
    local parts = {}
    for _, qid in ipairs(keys) do
        local objs = progress[qid] or {}
        local bits = { tostring(qid) }
        for i = 1, #objs do
            local o = objs[i]
            bits[#bits + 1] = tostring(o.numFulfilled or "") .. "/" .. tostring(o.numRequired or "")
        end
        parts[#parts + 1] = table.concat(bits, ":")
    end
    return table.concat(parts, ",")
end

local function HasQ(set, qid)
    if type(set) ~= "table" then return false end
    return set[qid] == true or set[tostring(qid)] == true
end

local function ProgressFor(progress, qid)
    if type(progress) ~= "table" then return nil end
    return progress[qid] or progress[tonumber(qid)] or progress[tostring(qid)]
end

-- "4/8 · Bramble 6/8" for the tracker and quest rows. Older peers without counts are left off.
function Sync.FormatSharedProgress(questID)
    if not ZoneClearerDB or ZoneClearerDB.showPeerProgress == false then return nil end
    if not Sync.IsEnabled or not Sync.IsEnabled() then return nil end
    if not Sync.HasCommittedPeer or not Sync.HasCommittedPeer() then return nil end
    questID = tonumber(questID)
    if not questID then return nil end
    local myProgress = Sync.myProgress
    if type(myProgress) ~= "table" and Sync.BuildMyProgress then
        myProgress = Sync.BuildMyProgress()
    end
    local mine = ProgressFor(myProgress, questID)
    local mineText = mine and Sync.FormatObjectiveList(mine) or nil
    local parts = {}
    if mineText then parts[#parts + 1] = mineText end
    local names = {}
    for name in pairs(Sync.peers or {}) do names[#names + 1] = name end
    table.sort(names)
    for i = 1, #names do
        local peer = Sync.peers[names[i]]
        if peer and peer.zone and peer.hasProgress then
            local objs = ProgressFor(peer.progress, questID)
            local text = objs and Sync.FormatObjectiveList(objs) or nil
            if text then
                local label = (Sync.DisplayName and Sync.DisplayName(names[i])) or names[i]
                parts[#parts + 1] = tostring(label) .. " " .. text
            end
        end
    end
    if #parts == 0 then return nil end
    return table.concat(parts, " · ")
end

-- Self plus every synced peer. Used by the party progress panel.
function Sync.PartyProgressMembers()
    local members = {}
    local me = Sync.MyName()
    local myClass = nil
    if UnitClass then
        local ok, _, cf = pcall(UnitClass, "player")
        if ok then myClass = cf end
    end
    members[1] = {
        name = me,
        display = Sync.DisplayName(me),
        self = true,
        guid = Sync.MyGUID(),
        classFile = myClass,
        active = Sync.myActive or {},
        completed = Sync.myCompleted or {},
        progress = Sync.myProgress or {},
        hasProgress = Sync.myHasProgress ~= false,
    }
    local names = {}
    for name in pairs(Sync.peers or {}) do names[#names + 1] = name end
    table.sort(names)
    for i = 1, #names do
        local name = names[i]
        local p = Sync.peers[name] or {}
        members[#members + 1] = {
            name = name,
            display = Sync.DisplayName(name),
            self = false,
            guid = p.guid,
            classFile = p.classFile,
            level = p.level,
            skills = p.skills,
            active = p.active or {},
            completed = p.completed or {},
            progress = p.progress or {},
            hasProgress = p.hasProgress and true or false,
        }
    end
    return members
end

-- Quest ID for the stop the arrow is heading to. Secrets, books, and flights are not quests.
function Sync.ArrowQuestID(stop)
    if type(stop) ~= "table" then return nil end
    local kind = stop.kind
    if kind == "SECRET" or kind == "BOOK" or kind == "FLIGHT" then return nil end
    local qid = tonumber(stop.questID)
    if qid and qid > 0 then return qid end
    return nil
end

-- Progress for the quest the arrow is currently heading to.
-- Shown for every synced party member whenever the arrow is on a quest.
-- Missing objective counts fall back to "in progress" and do not hide the panel.
function Sync.BuildPartyProgress(arrowStop)
    local out = { visible = false, quests = {} }
    if not Sync.IsEnabled() or not Sync.InPartyNotRaid() then return out end
    if Sync.PeerCount() == 0 then return out end
    local qid = Sync.ArrowQuestID(arrowStop)
    if not qid and type(arrowStop) == "number" then qid = arrowStop end
    if not qid then return out end
    out.visible = true
    local members = Sync.PartyProgressMembers()
    local rows = {}
    for i = 1, #members do
        local m = members[i]
        local completed = HasQ(m.completed, qid)
        local active = (not completed) and HasQ(m.active, qid)
        local row = {
            name = m.name,
            display = m.display,
            self = m.self,
            completed = completed,
            active = active,
            needs = (not completed) and (not active),
            hasProgress = m.hasProgress,
            progress = active and ProgressFor(m.progress, qid) or nil,
        }
        -- Active with no counts, including a throttled or missing 2|Q packet,
        -- stays "in progress" instead of hiding the panel.
        if active and (not row.progress or #row.progress == 0) then
            row.hasProgress = false
        end
        row.eligible = true
        if row.needs then
            local QD = ZC.QuestData
            if QD and QD.IsMemberQuestEligible then
                local ok, elig = pcall(QD.IsMemberQuestEligible, QD, qid, m)
                if ok and elig == false then row.eligible = false end
            end
        end
        row.status = Sync.FormatMemberQuestStatus(row)
        rows[#rows + 1] = row
    end
    if #rows >= 1 then
        local title = Sync.QuestTitle(qid)
        if type(arrowStop) == "table" and type(arrowStop.name) == "string" and arrowStop.name ~= "" then
            if title == ("Quest #" .. tostring(qid)) then title = arrowStop.name end
        end
        out.quests[1] = {
            questID = qid,
            title = title,
            members = rows,
        }
    end
    return out
end

function Sync.PartyPanelShouldShow(opts)
    opts = opts or {}
    if opts.syncOn ~= true then return false end
    if opts.inPartyNotRaid ~= true then return false end
    if opts.collapsed == true then return false end
    if opts.trackerShown == false then return false end
    if (tonumber(opts.peerCount) or 0) <= 0 then return false end
    return true
end

-- Who owns the shared route: the party leader if synced, otherwise the
-- alphabetically first synced member (including me). peers = same-zone peers.
function Sync.RouteLeaderName(peers)
    local me = Sync.MyName()
    if Sync.ImGroupLeader() then return me end
    for _, p in ipairs(peers or {}) do
        if p.leader then return p.name end
    end
    local best = me
    for _, p in ipairs(peers or {}) do
        if p.name < best then best = p.name end
    end
    return best
end

-- Reorder route so it follows leaderKeys. Returns new route.
function Sync.ApplyLeaderOrder(route, leaderKeys)
    if type(route) ~= "table" or type(leaderKeys) ~= "table" or #leaderKeys == 0 then return route end
    local byId = {}
    for _, s in ipairs(route) do if s.id then byId[s.id] = s end end
    local out, used = {}, {}
    for _, k in ipairs(leaderKeys) do
        local s = byId[k]
        if s and not used[k] then
            out[#out + 1] = s
            used[k] = true
        end
    end
    for _, s in ipairs(route) do
        if not (s.id and used[s.id]) then out[#out + 1] = s end
    end
    return out
end


---------------------------------------------------------------------------
-- v1.2.5 canonical stop ids + leader #1 target
---------------------------------------------------------------------------
-- Normalize stage/party prefixes so pickup_q857, obj_q857_c1, turnin_q857,
-- party_pickup_q857 and party_obj_q857_c1 all become "q857".
function Sync.CanonId(stop)
    if type(stop) == "string" then
        local id = stop
        local q = id:match("^party_") and id:gsub("^party_", "") or id
        local n = q:match("^pickup_q(%d+)") or q:match("^turnin_q(%d+)") or q:match("^obj_q(%d+)") or q:match("^q(%d+)$")
        if n then return "q" .. n end
        local b = q:match("^secret_(.+)$") or q:match("^bookturnin_(.+)$")
        if b then return "b" .. b end
        local f = q:match("^flight_(.+)$")
        if f then return "fp" .. f end
        return q
    end
    if type(stop) ~= "table" then return nil end
    if stop.questID and not stop.secretEntry then return "q" .. tostring(stop.questID) end
    if stop.secretEntry and stop.secretEntry.id then return "b" .. tostring(stop.secretEntry.id) end
    return Sync.CanonId(tostring(stop.id or ""))
end

local function CleanTitle(t)
    t = tostring(t or ""):gsub("[|,]", " "):gsub("%]", " "):gsub("%s+", " ")
    if #t > 60 then t = t:sub(1, 60) end
    return t
end

-- 2|T|zone|kind|canonId|x100|y100|title
function Sync.BroadcastTarget(zoneId, stop)
    if not Sync.IsEnabled() or not Sync.InPartyNotRaid() or not stop then return end
    local x = math.floor((tonumber(stop.x) or 0) * 100 + 0.5)
    local y = math.floor((tonumber(stop.y) or 0) * 100 + 0.5)
    local msg = "2|T|" .. tostring(zoneId or 0) .. "|" .. tostring(stop.kind or "OBJECTIVE") .. "|" .. tostring(Sync.CanonId(stop) or "")
        .. "|" .. x .. "|" .. y .. "|" .. CleanTitle(stop.name)
    if #msg > 220 then msg = msg:sub(1, 220) end
    -- replace older queued target messages
    local keep = {}
    for _, it in ipairs(Sync.queue) do
        if it.msg:sub(1, 4) ~= "2|T|" then keep[#keep + 1] = it end
    end
    Sync.queue = keep
    -- Keep H/A/C/E ahead of the target so a turn-in or invite handshake is not delayed.
    Sync.Enqueue(msg, not Sync.HasQueuedHandshake())
end

-- Distance in yards between two points on a zone map.
function Sync.YardsBetween(mapID, x1, y1, x2, y2)
    if ZC.Router and ZC.Router.DistanceYards then
        return ZC.Router:DistanceYards(mapID, x1, y1, x2, y2)
    end
    local dx, dy = (x2 - x1) * 35, (y2 - y1) * 23.3
    return math.sqrt(dx * dx + dy * dy)
end

-- Reorder follower route by leader canonical ids, then enforce leader #1 target.
-- target = { canon, kind, x, y, title, from }
function Sync.ApplyLeaderPlan(route, leaderKeys, target, mapID, leaderDisplay, startX, startY)
    route = route or {}
    local out = route
    if type(leaderKeys) == "table" and #leaderKeys > 0 then
        local buckets = {}
        for _, s in ipairs(route) do
            local c = Sync.CanonId(s)
            if c then
                buckets[c] = buckets[c] or {}
                table.insert(buckets[c], s)
            end
        end
        local res, used = {}, {}
        for _, k in ipairs(leaderKeys) do
            local list = buckets[k]
            if list then
                for _, s in ipairs(list) do
                    if not used[s] then res[#res + 1] = s; used[s] = true end
                end
            end
        end
        for _, s in ipairs(route) do
            if not used[s] then res[#res + 1] = s end
        end
        out = res
    end
    if target and target.canon and target.x and target.y then
        local idx = nil
        for i, s in ipairs(out) do
            if Sync.CanonId(s) == target.canon and not s.leaderSynth then idx = i; break end
        end
        -- drop previous synthesized stops
        local cleaned = {}
        for _, s in ipairs(out) do if not s.leaderSynth then cleaned[#cleaned + 1] = s end end
        out = cleaned
        idx = nil
        for i, s in ipairs(out) do
            if Sync.CanonId(s) == target.canon then idx = i; break end
        end
        if idx then
            local s = out[idx]
            local d = Sync.YardsBetween(mapID, s.x or 0, s.y or 0, target.x, target.y)
            if d > 5 then
                -- Point at the leader's exact spot.
                local copy = {}
                for k, v in pairs(s) do copy[k] = v end
                copy.x, copy.y = target.x, target.y
                copy.leaderAdjusted = true
                if type(startX) == "number" and type(startY) == "number" then
                    if ZC.Router and ZC.Router.WalkYards then
                        copy.distYards = ZC.Router:WalkYards(mapID, startX, startY, copy.x, copy.y)
                    else
                        copy.distYards = Sync.YardsBetween(mapID, startX, startY, copy.x, copy.y)
                    end
                end
                s = copy
            end
            table.remove(out, idx)
            table.insert(out, 1, s)
        else
            local synth = {
                id = "leader_" .. target.canon,
                kind = target.kind or "OBJECTIVE",
                name = "[" .. tostring(leaderDisplay or target.from or "Leader") .. "] " .. tostring(target.title or "Leader target"),
                sublabel = "Route leader's current stop",
                x = target.x, y = target.y, mapID = mapID,
                leaderSynth = true,
                questID = tonumber(target.canon:match("^q(%d+)$")),
            }
            if type(startX) == "number" and type(startY) == "number" then
                if ZC.Router and ZC.Router.WalkYards then
                    synth.distYards = ZC.Router:WalkYards(mapID, startX, startY, synth.x, synth.y)
                else
                    synth.distYards = Sync.YardsBetween(mapID, startX, startY, synth.x, synth.y)
                end
            end
            table.insert(out, 1, synth)
        end
    end
    return out
end

---------------------------------------------------------------------------
-- v1.3.0 Party Quest Sharing
---------------------------------------------------------------------------
Sync.shareQueue = Sync.shareQueue or {}
Sync.shareBusy = false
Sync.shareDirty = true

function Sync.MarkShareDirty()
    Sync.shareDirty = true
end

local function QCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g, h = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c, d, e, f, g, h
end

-- Read quest log: returns array of { index, questID, title, pushable }
-- Prefers C_QuestLog.IsPushableQuest so we never mutate SelectQuestLogEntry while
-- the player has the Quest Log UI open.
function Sync.ReadQuestLogPushable()
    local out = {}
    if C_QuestLog and type(C_QuestLog.GetNumQuestLogEntries) == "function"
        and type(C_QuestLog.GetInfo) == "function" and type(C_QuestLog.IsPushableQuest) == "function" then
        local entries = QCall(C_QuestLog.GetNumQuestLogEntries) or 0
        for i = 1, entries do
            local info = QCall(C_QuestLog.GetInfo, i)
            if type(info) == "table" and not info.isHeader and tonumber(info.questID) and tonumber(info.questID) > 0 then
                local qid = tonumber(info.questID)
                local pushable = QCall(C_QuestLog.IsPushableQuest, qid)
                out[#out + 1] = {
                    index = i,
                    questID = qid,
                    title = info.title or ("Quest " .. tostring(qid)),
                    pushable = (pushable == true or pushable == 1) and true or false,
                }
            end
        end
        Sync._pushableCache = out
        Sync._pushableAt = Now()
        Sync.shareDirty = false
        return out
    end
    -- Do not call SelectQuestLogEntry here. Changing the selected quest while
    -- the player is clicking the log drops that click.
    if type(GetNumQuestLogEntries) ~= "function" or type(GetQuestLogTitle) ~= "function" then return out end
    local entries = QCall(GetNumQuestLogEntries) or 0
    for i = 1, entries do
        local title, _, _, isHeader, _, _, _, questID = QCall(GetQuestLogTitle, i)
        if not isHeader and tonumber(questID) then
            out[#out + 1] = { index = i, questID = tonumber(questID), title = title or ("Quest " .. tostring(questID)), pushable = false }
        end
    end
    Sync._pushableCache = out
    Sync._pushableAt = Now()
    Sync.shareDirty = false
    return out
end

local function GetCachedPushable()
    local now = Now()
    if Sync.shareDirty ~= false or not Sync._pushableCache or not Sync._pushableAt or (now - Sync._pushableAt) >= 5.0 or now < Sync._pushableAt then
        return Sync.ReadQuestLogPushable()
    end
    return Sync._pushableCache
end

function Sync.SyncedPeers()
    local out = {}
    if not Sync.IsEnabled() or not Sync.InPartyNotRaid() then return out end
    for name, p in pairs(Sync.peers) do
        out[#out + 1] = { name = name, active = p.active or {}, completed = p.completed or {} }
    end
    return out
end

-- Quests in my log that are pushable and at least one synced peer lacks (not active, not completed).
function Sync.GetShareableQuests()
    local peers = Sync.SyncedPeers()
    if #peers == 0 then return {} end
    local res = {}
    for _, q in ipairs(GetCachedPushable()) do
        if q.pushable then
            local missing = {}
            for _, p in ipairs(peers) do
                if not HasQ(p.active, q.questID) and not HasQ(p.completed, q.questID) then
                    missing[#missing + 1] = p.name
                end
            end
            if #missing > 0 then
                local copy = { index = q.index, questID = q.questID, title = q.title, pushable = q.pushable, missing = missing }
                res[#res + 1] = copy
            end
        end
    end
    return res
end

local function After(sec, fn)
    if C_Timer and C_Timer.After then C_Timer.After(sec, fn) else fn() end
end

local function PushQuestEntry(q)
    if C_QuestLog and type(C_QuestLog.SetSelectedQuest) == "function" and q.questID then
        QCall(C_QuestLog.SetSelectedQuest, q.questID)
    elseif q.index then
        QCall(SelectQuestLogEntry, q.index)
    end
    local ok = pcall(QuestLogPushQuest)
    return ok
end

function Sync.ProcessShareQueue()
    local item = table.remove(Sync.shareQueue, 1)
    if not item then Sync.shareBusy = false; return end
    if not Sync.IsEnabled() or not Sync.InPartyNotRaid() then
        Sync.shareQueue = {}
        Sync.shareBusy = false
        return
    end
    -- re-find index by quest id (log may have shifted)
    for _, q in ipairs(Sync.ReadQuestLogPushable()) do
        if q.questID == item.questID and q.pushable then
            PushQuestEntry(q)
            Log("Shared quest " .. tostring(q.questID) .. " " .. tostring(q.title))
            break
        end
    end
    After(1.2, function() Sync.ProcessShareQueue() end)
end

function Sync.ShareMissingQuests()
    Sync.MarkShareDirty()
    local list = Sync.GetShareableQuests()
    if #list == 0 then
        if ZC.Print then ZC:Print("No shareable quests the party is missing.") end
        return 0
    end
    for _, q in ipairs(list) do Sync.shareQueue[#Sync.shareQueue + 1] = { questID = q.questID } end
    if ZC.Print then ZC:Print(string.format("Sharing %d quest%s with party...", #list, #list == 1 and "" or "s")) end
    if not Sync.shareBusy then
        Sync.shareBusy = true
        Sync.ProcessShareQueue()
    end
    return #list
end

-- QUEST_ACCEPTED: Classic passes (logIndex, questID); modern C_QuestLog passes (questID).
function Sync.OnQuestAccepted(arg1, arg2)
    Sync.MarkShareDirty()
    if not Sync.IsEnabled() or not Sync.InPartyNotRaid() then return false end
    if #Sync.SyncedPeers() == 0 then return false end
    local questID = tonumber(arg2)
    local a1 = tonumber(arg1)
    if not questID and a1 then
        if C_QuestLog and type(C_QuestLog.GetLogIndexForQuestID) == "function" then
            local logIdx = QCall(C_QuestLog.GetLogIndexForQuestID, a1)
            if logIdx and logIdx > 0 then questID = a1 end
        end
        if not questID and type(GetQuestLogTitle) == "function" then
            local _, _, _, isHeader, _, _, _, qid = QCall(GetQuestLogTitle, a1)
            if not isHeader and tonumber(qid) then questID = tonumber(qid) end
        end
        if not questID then
            for _, q in ipairs(Sync.ReadQuestLogPushable()) do
                if q.questID == a1 then questID = a1; break end
            end
        end
    end
    if not questID then return false end
    for _, q in ipairs(Sync.GetShareableQuests()) do
        if q.questID == questID then
            After(0.5, function()
                if not Sync.IsEnabled() or not Sync.InPartyNotRaid() then return end
                Sync.MarkShareDirty()
                for _, qq in ipairs(Sync.GetShareableQuests()) do
                    if qq.questID == questID then
                        PushQuestEntry(qq)
                        Log("Auto-shared quest " .. tostring(questID) .. " " .. tostring(qq.title))
                        return
                    end
                end
            end)
            return true
        end
    end
    return false
end
