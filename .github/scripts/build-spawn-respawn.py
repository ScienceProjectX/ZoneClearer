#!/usr/bin/env python3
"""Build ZoneClearer/SpawnRespawn.lua from QuestieDB Forever tables and CMaNGOS classic-db.

The shipped table only lists NPCs that drop a quest item or are rare kill targets.
Respawn windows come from CMaNGOS creature.spawntimesecsmin/max. Those are Classic
numbers. Pooled spawns are left out because a shared spawn timer would mislead.

Pinned sources (override with env):
  QUESTIEDB_DIR   QuestieDB checkout (Forever lua dumps under data/Forever)
  CMANGOS_SQL     unpacked classic-db Full_DB SQL
  CMANGOS_COMMIT  classic-db commit the SQL came from
  QUESTIEDB_COMMIT QuestieDB commit the dumps came from
"""
from __future__ import annotations

import os
import re
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "ZoneClearer" / "SpawnRespawn.lua"

QUESTIEDB_COMMIT = os.environ.get(
    "QUESTIEDB_COMMIT", "6d0be7c06f13660be4d57706eee97cc039508776"
)
CMANGOS_COMMIT = os.environ.get(
    "CMANGOS_COMMIT", "c68b2b7a3a97381fc28310549fcd1949fffc32a9"
)
QUESTIEDB_DIR = Path(os.environ.get("QUESTIEDB_DIR", "/tmp/QuestieDB"))
CMANGOS_SQL = Path(os.environ.get("CMANGOS_SQL", "/tmp/zc-data/ClassicDB.sql"))

DUMP_LUA = r"""
local dir = assert(os.getenv("QUESTIEDB_FOREVER"))
local function loadChunk(path)
    local QuestieDB = {}
    QuestieLoader = { ImportModule = function() return QuestieDB end }
    assert(loadfile(path))()
    return QuestieDB
end
local questMod = loadChunk(dir .. "/foreverQuestDB.lua")
local npcMod = loadChunk(dir .. "/foreverNpcDB.lua")
local itemMod = loadChunk(dir .. "/foreverItemDB.lua")
local quests = assert(loadstring(questMod.questData))()
local npcs = assert(loadstring(npcMod.npcData))()
local items = assert(loadstring(itemMod.itemData))()
local qk, nk, ik = questMod.questKeys, npcMod.npcKeys, itemMod.itemKeys

local needed = {}
local function mark(id)
    id = tonumber(id)
    if id then needed[id] = true end
end

for _, row in pairs(quests) do
    local obj = row[qk.objectives]
    if type(obj) == "table" then
        if type(obj[1]) == "table" then
            for i = 1, #obj[1] do
                local e = obj[1][i]
                local id = type(e) == "table" and e[1] or e
                local npc = npcs[id]
                local rank = npc and npc[nk.rank] or 0
                if rank == 2 or rank == 4 then mark(id) end
            end
        end
        if type(obj[3]) == "table" then
            for i = 1, #obj[3] do
                local e = obj[3][i]
                local itemID = type(e) == "table" and e[1] or e
                local item = items[itemID]
                local drops = item and item[ik.npcDrops]
                if type(drops) == "table" then
                    for j = 1, #drops do mark(drops[j]) end
                end
            end
        end
    end
    local started = row[qk.startedBy]
    if type(started) == "table" and type(started[3]) == "table" then
        for i = 1, #started[3] do
            local item = items[started[3][i]]
            local drops = item and item[ik.npcDrops]
            if type(drops) == "table" then
                for j = 1, #drops do mark(drops[j]) end
            end
        end
    end
end

local ids = {}
for id in pairs(needed) do ids[#ids + 1] = id end
table.sort(ids)
for i = 1, #ids do io.write(ids[i], "\n") end
"""


def die(msg: str) -> None:
    print(msg, file=sys.stderr)
    sys.exit(1)


def needed_npc_ids() -> list[int]:
    forever = QUESTIEDB_DIR / "data" / "Forever"
    if not (forever / "foreverNpcDB.lua").is_file():
        die(f"QuestieDB Forever dumps not found in {forever}")
    env = os.environ.copy()
    env["QUESTIEDB_FOREVER"] = str(forever)
    proc = subprocess.run(
        ["lua5.1", "-e", DUMP_LUA],
        check=False,
        capture_output=True,
        text=True,
        env=env,
    )
    if proc.returncode != 0:
        die(proc.stderr or "lua5.1 failed to read QuestieDB")
    ids = [int(line) for line in proc.stdout.splitlines() if line.strip()]
    if not ids:
        die("QuestieDB dump produced no quest-drop NPCs")
    return ids


def parse_sql(sql_text: str, wanted: set[int]):
    pool_guids = set()
    pool_insert = re.search(r"INSERT INTO `pool_creature` VALUES\s*(.*?);", sql_text, re.S)
    if pool_insert:
        for guid in re.findall(r"\((\d+),", pool_insert.group(1)):
            pool_guids.add(int(guid))

    times: dict[int, list[tuple[int, int]]] = defaultdict(list)
    pooled: set[int] = set()
    seen: set[int] = set()
    creature_inserts = re.finditer(
        r"INSERT INTO `creature` VALUES\s*(.*?);", sql_text, re.S
    )
    row_re = re.compile(
        r"\((\d+),(\d+),(\d+),(\d+),[^,]+,[^,]+,[^,]+,[^,]+,(\d+),(\d+),"
    )
    for block in creature_inserts:
        for guid_s, npc_s, _map, _mask, tmin_s, tmax_s in row_re.findall(block.group(1)):
            npc = int(npc_s)
            if npc not in wanted:
                continue
            seen.add(npc)
            guid = int(guid_s)
            if guid in pool_guids:
                pooled.add(npc)
                continue
            tmin, tmax = int(tmin_s), int(tmax_s)
            if tmin <= 0 and tmax <= 0:
                continue
            if tmax < tmin:
                tmin, tmax = tmax, tmin
            times[npc].append((tmin, tmax))

    out = {}
    skipped_pool = 0
    for npc in sorted(wanted):
        if npc in pooled:
            skipped_pool += 1
            continue
        windows = times.get(npc)
        if not windows:
            continue
        tmin = min(w[0] for w in windows)
        tmax = max(w[1] for w in windows)
        out[npc] = (tmin, tmax)
    return out, seen, skipped_pool


def write_lua(rows: dict[int, tuple[int, int]], needed: int, matched: int, pooled: int) -> None:
    lines = [
        "-- Generated by .github/scripts/build-spawn-respawn.py. Do not edit by hand.",
        "-- Quest-drop and rare-objective NPC respawn windows from CMaNGOS classic-db.",
        "-- These are Classic numbers, not confirmed WoW: Forever timers.",
        f"-- QuestieDB commit: {QUESTIEDB_COMMIT}",
        f"-- CMaNGOS classic-db commit: {CMANGOS_COMMIT}",
        "-- License: CMaNGOS classic-db is GPL-3.0. See THIRD_PARTY_LICENSES.md.",
        "local addonName, ZC = ...",
        "ZC = ZC or {}",
        "ZC.SpawnRespawn = {",
        f'    questieCommit = "{QUESTIEDB_COMMIT}",',
        f'    cmangosCommit = "{CMANGOS_COMMIT}",',
        f"    npcCount = {needed},",
        f"    timedCount = {len(rows)},",
        "    times = {",
    ]
    for npc, (tmin, tmax) in rows.items():
        lines.append(f"        [{npc}] = {{ {tmin}, {tmax} }},")
    lines += [
        "    },",
        "}",
        "",
    ]
    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(
        f"Wrote {OUT} needed={needed} matched_in_cmangos={matched} "
        f"timed={len(rows)} pooled_omitted={pooled} bytes={OUT.stat().st_size}"
    )


def main() -> None:
    if not CMANGOS_SQL.is_file():
        die(f"CMaNGOS SQL not found: {CMANGOS_SQL}")
    ids = needed_npc_ids()
    sql_text = CMANGOS_SQL.read_text(encoding="utf-8", errors="replace")
    rows, seen, pooled = parse_sql(sql_text, set(ids))
    write_lua(rows, len(ids), len(seen), pooled)


if __name__ == "__main__":
    main()
