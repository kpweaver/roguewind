#!/usr/bin/env python3
"""Validate cross-file references in the shipped Roguewind content pack."""
from __future__ import annotations

import json
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PACK = ROOT / "content" / "saltreach"


def read(name: str):
    return json.loads((PACK / name).read_text())


def ids(name: str) -> set[str]:
    return {row["id"] for row in read(name)}


def base(spec: str) -> str:
    return spec.split(":", 1)[0]


def main() -> int:
    item_ids = ids("items.json")
    spell_ids = ids("spells.json")
    effect_ids = ids("effects.json")
    race_ids = ids("races.json")
    class_ids = ids("classes.json")
    creature_ids = ids("creatures.json")
    npc_ids = ids("npcs.json")
    faction_ids = ids("factions.json")
    town_ids = ids("towns.json")
    dungeon_ids = ids("dungeons.json")
    tables = read("tables.json")
    errors: list[str] = []

    def require(value: str, valid: set[str], where: str) -> None:
        if value not in valid:
            errors.append(f"{where}: unknown id {value!r}")

    def check_effects(entries: list[dict], where: str) -> None:
        for index, effect in enumerate(entries):
            require(effect["eff"], effect_ids, f"{where}.effects[{index}]")
            if effect["eff"] == "summon":
                require(effect.get("arg", ""), creature_ids, f"{where}.effects[{index}].arg")
            if effect["eff"] in {"bound_weapon", "bound_item"}:
                require(effect.get("arg", ""), item_ids, f"{where}.effects[{index}].arg")

    for row in read("races.json"):
        for value in row.get("powers", []):
            require(value, spell_ids, f"race {row['id']}.powers")
        check_effects(row.get("abilities", []), f"race {row['id']}")
    for row in read("omens.json"):
        for value in row.get("powers", []):
            require(value, spell_ids, f"birthsign {row['id']}.powers")
        for value in row.get("spells", []):
            require(value, spell_ids, f"birthsign {row['id']}.spells")
        check_effects(row.get("abilities", []), f"birthsign {row['id']}")
    for row in read("classes.json"):
        for value in row.get("gear", []):
            require(base(value), item_ids, f"class {row['id']}.gear")
        for value in row.get("spells", []):
            require(value, spell_ids, f"class {row['id']}.spells")
    for row in read("spells.json"):
        check_effects(row.get("effects", []), f"spell {row['id']}")
    for row in read("items.json"):
        check_effects(row.get("effects", []), f"item {row['id']}")
        check_effects(row.get("ench", {}).get("effects", []), f"item {row['id']}.ench")
    for row in read("creatures.json"):
        require(row["loot"], set(tables["loot"]), f"creature {row['id']}.loot")
        for value in row.get("spells", []):
            require(value, spell_ids, f"creature {row['id']}.spells")
        if row.get("disease"):
            require(row["disease"], set(tables["diseases"]), f"creature {row['id']}.disease")
        check_effects(row.get("abilities", []), f"creature {row['id']}.abilities")
        if row.get("onhit"):
            check_effects([row["onhit"]], f"creature {row['id']}.onhit")
    for row in read("npcs.json"):
        require(row["race"], race_ids, f"npc {row['id']}.race")
        require(row["cls"], class_ids, f"npc {row['id']}.class")
        if row.get("faction"):
            require(row["faction"], faction_ids, f"npc {row['id']}.faction")
        if row.get("loot"):
            require(row["loot"], set(tables["loot"]), f"npc {row['id']}.loot")
        if row.get("sells"):
            require(row["sells"], set(tables["shops"]), f"npc {row['id']}.sells")
        for value in row.get("gear", []):
            require(base(value), item_ids, f"npc {row['id']}.gear")
        for key in ("spells", "teaches"):
            for value in row.get(key, []):
                require(value, spell_ids, f"npc {row['id']}.{key}")
    fixture_ids: set[str] = set()

    def check_fixtures(placements: list, where: str) -> None:
        for fixture in placements:
            if len(fixture) != 5:
                continue
            if fixture[4] in fixture_ids:
                errors.append(f"{where}: duplicate fixture id {fixture[4]!r}")
            fixture_ids.add(fixture[4])

    for row in read("towns.json"):
        check_fixtures(row.get("fixtures", []), f"town {row['id']}")
        for building in row["buildings"]:
            for floor in (building, building.get("upper", {})):
                check_fixtures(floor.get("fixtures", []), f"town {row['id']} building {building['name']}")
                for value in floor.get("npcs", []):
                    require(value, npc_ids, f"town {row['id']} building {floor['name']}")
        for value in row.get("outdoor", []):
            require(value, npc_ids, f"town {row['id']}.outdoor")
        for _, _, value in row.get("residents", []):
            require(value, npc_ids, f"town {row['id']}.residents")
        for _, _, value in row.get("encounters", []):
            require(value, creature_ids, f"town {row['id']}.encounters")
    for row in read("dungeons.json"):
        require(row["table"], set(tables["spawn"]), f"dungeon {row['id']}.table")
        require(row["relic"], item_ids, f"dungeon {row['id']}.relic")
        boss = row["boss"]
        require(boss[4:], npc_ids, f"dungeon {row['id']}.boss") if boss.startswith("npc:") else require(boss, creature_ids, f"dungeon {row['id']}.boss")
    for row in read("quests.json"):
        require(row["giver"], npc_ids, f"quest {row['id']}.giver")
        require(row["faction"], faction_ids, f"quest {row['id']}.faction")
        require(row["dungeon"], dungeon_ids, f"quest {row['id']}.dungeon")
        target_ids = item_ids if row["type"] == "fetch" else creature_ids | npc_ids
        require(row["target"], target_ids, f"quest {row['id']}.target")
        for value in row.get("items", []):
            require(value, item_ids, f"quest {row['id']}.items")
    for section in ("loot", "chest"):
        for table, rows in tables[section].items():
            for row in rows:
                require(row[0], item_ids, f"tables.{section}.{table}")
    for table, rows in tables["shops"].items():
        for value in rows:
            require(base(value), item_ids, f"tables.shops.{table}")
    for biome, rows in tables["flora"].items():
        for value in rows:
            require(value, item_ids, f"tables.flora.{biome}")
    for table, rows in tables["spawn"].items():
        for value, _floor in rows:
            require(value[4:], npc_ids, f"tables.spawn.{table}") if value.startswith("npc:") else require(value, creature_ids, f"tables.spawn.{table}")
    for biome, rows in tables["wild"].items():
        for value in rows:
            require(value, creature_ids, f"tables.wild.{biome}")
    for disease, value in tables["diseases"].items():
        check_effects(value["effects"], f"disease {disease}")
    meta = read("meta.json")
    require(meta["start_town"], town_ids, "meta.start_town")
    for value in meta["start_items"]:
        require(base(value), item_ids, "meta.start_items")
    for school, value in meta["starter_spells"].items():
        require(value, spell_ids, f"meta.starter_spells.{school}")

    journal = read("journal.json") if (PACK / "journal.json").exists() else []
    journal_stages = {row["id"]: {entry["index"] for entry in row["entries"]} for row in journal}
    journal_ids = set(journal_stages)
    topics = read("dialogue.json") if (PACK / "dialogue.json").exists() else []
    topic_ids = {row["id"] for row in topics}
    scripts = read("scripts.json") if (PACK / "scripts.json").exists() else []
    script_ids = {row["id"] for row in scripts}
    actor_ids = creature_ids | npc_ids
    race_ids = ids("races.json")

    def check_conds(conds: list, where: str) -> None:
        for cond in conds:
            if "journal" in cond:
                require(cond["journal"], journal_ids, f"{where}.if.journal")
            if "item" in cond:
                require(cond["item"], item_ids, f"{where}.if.item")
            for key in ("dead", "alive", "distance", "of"):
                if key in cond:
                    require(cond[key], actor_ids, f"{where}.if.{key}")
            if "script" in cond:
                require(cond["script"], script_ids, f"{where}.if.script")

    def check_results(results: list, where: str) -> None:
        for res in results:
            verb = res[0]
            if verb == "journal":
                require(res[1], journal_ids, f"{where}.result.journal")
                if res[1] in journal_stages and res[2] not in journal_stages[res[1]]:
                    errors.append(f"{where}: unknown journal stage {res[1]}:{res[2]}")
            elif verb in ("give", "take", "place"):
                require(res[1], item_ids, f"{where}.result.{verb}")
            elif verb in ("join", "promote", "faction_rep", "expel"):
                require(res[1], faction_ids, f"{where}.result.{verb}")
            elif verb == "topic":
                require(res[1], topic_ids, f"{where}.result.topic")
            elif verb in ("spell", "forget_spell"):
                require(res[1], spell_ids, f"{where}.result.{verb}")
            elif verb in ("spawn", "disable", "enable", "move", "kill", "side", "greet", "damage", "heal"):
                if len(res) > 1 and res[1] != "player":
                    require(res[1][4:] if res[1].startswith("npc:") else res[1], actor_ids, f"{where}.result.{verb}")
            elif verb in ("start", "stop"):
                require(res[1], script_ids, f"{where}.result.{verb}")
            elif verb == "if":
                check_conds(res[1], where)
                check_results(res[2], where)
                if len(res) > 3:
                    check_results(res[3], where)

    for value in meta.get("start_topics", []):
        require(value, topic_ids, "meta.start_topics")
    filters = {"npc": npc_ids, "race": race_ids, "cls": ids("classes.json"),
               "faction": faction_ids, "pc_faction": faction_ids, "pc_race": race_ids}
    for row in topics:
        for n, entry in enumerate(row.get("entries", [])):
            where = f"dialogue {row['id']}[{n}]"
            for key, valid in filters.items():
                if key in entry:
                    require(entry[key], valid, f"{where}.{key}")
            check_conds(entry.get("if", []), where)
            check_results(entry.get("result", []), where)
    events = {"start", "kill", "pickup", "use", "inspect", "enter", "journal", "talk", "attacked", "timer", "tick"}
    targets = {"kill": actor_ids, "talk": actor_ids, "attacked": actor_ids, "pickup": item_ids, "use": item_ids,
               "journal": journal_ids, "inspect": fixture_ids}
    for row in scripts:
        where = f"script {row['id']}"
        require(row.get("on", ""), events, f"{where}.on")
        if row.get("target") and row.get("on") in targets:
            require(row["target"], targets[row["on"]], f"{where}.target")
        check_conds(row.get("if", []), where)
        check_results(row.get("result", []), where)

    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    print("content references valid")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
