#!/usr/bin/env python3
"""Verify Roguewind's mappings against a locally extracted TES3 index."""
from __future__ import annotations

import argparse
from collections import defaultdict
import json
from pathlib import Path

from extract_morrowind_esm import LOCAL_REFERENCE, ROOT


PACK = ROOT / "content" / "saltreach"
RECORD_TYPES = {
    "races": ("RACE",), "classes": ("CLAS",), "omens": ("BSGN",),
    "creatures": ("CREA",), "npcs": ("NPC_",), "spells": ("SPEL",),
    "diseases": ("SPEL",), "factions": ("FACT",), "effects": ("MGEF",),
    "towns": ("CELL",), "buildings": ("CELL",), "dungeons": ("CELL",),
    "quests": ("DIAL",),
}
ITEM_TYPES = {
    "weapon": ("WEAP",), "ammo": ("WEAP",), "armor": ("ARMO",),
    "clothing": ("CLOT",), "potion": ("ALCH",), "ingredient": ("INGR",),
    "book": ("BOOK",), "scroll": ("BOOK",), "light": ("LIGH",),
    "tool": ("LOCK", "PROB", "REPA"), "apparatus": ("APPA",),
    "soulgem": ("MISC",), "misc": ("MISC", "INGR", "BOOK"), "gold": ("MISC",),
}


def read(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def pack_rows():
    for category in (*RECORD_TYPES, "items"):
        if category == "buildings":
            for town in read(PACK / "towns.json"):
                for building in town["buildings"]:
                    yield category, f"{town['id']}/{building['name']}", building
                for district_id, district in town.get("districts", {}).items():
                    for building in district["buildings"]:
                        yield category, f"{town['id']}/{district_id}/{building['name']}", building
            continue
        if category == "diseases":
            for key, row in read(PACK / "tables.json")["diseases"].items():
                yield category, key, row
            continue
        for row in read(PACK / f"{category}.json"):
            yield category, row["id"], row


def audit(index: dict, choices: dict) -> tuple[list[dict], list[str]]:
    by_id = defaultdict(list)
    by_name = defaultdict(list)
    for kind, records in index["records"].items():
        for record in records:
            by_id[kind, record["id"]].append(record)
            if record.get("name"):
                by_name[kind, record["name"].casefold()].append(record)
    errors, results = [], []
    skill_ids = {row["id"]: number for number, row in enumerate(read(ROOT / "rules" / "skills.json"))}
    race_names = {row["id"]: row["name"] for row in read(PACK / "races.json")}
    attributes = {key: number for number, key in enumerate(("str", "int", "wil", "agi", "spd", "end", "per", "luc"))}
    specializations = ("combat", "magic", "stealth")
    playable_classes = {row["id"] for row in index["records"]["CLAS"] if row["playable"]}
    mapped_classes = set()
    effect_ids = {key.split("/", 1)[1]: value["ids"] for key, value in choices.items()
                  if key.startswith("effects/") and "ids" in value}
    visited = set()

    for category, key, row in pack_rows():
        label = row.get("name", row.get("title")).strip('"')
        valid_kinds = ITEM_TYPES[row["type"]] if category == "items" else RECORD_TYPES[category]
        change_key = f"{category}/{key}"
        visited.add(change_key)
        choice = choices.get(change_key, {})
        mode = choice.get("mode", "name")
        if mode == "original":
            if category in {"npcs", "creatures"}:
                errors.append(f"{change_key}: playable-world actors need a verified source record")
            results.append({"pack": change_key, "name": label, "mode": mode, "reason": choice["reason"], "records": []})
            continue

        if "ids" in choice:
            kind = choice.get("type", valid_kinds[0])
            selected = []
            if kind not in valid_kinds:
                errors.append(f"{change_key}: unexpected record type {kind}")
            for reference in choice["ids"]:
                matches = by_id[kind, reference]
                if len(matches) != 1:
                    errors.append(f"{change_key}: expected one {kind} {reference!r}, found {len(matches)}")
                else:
                    selected.append((kind, matches[0]))
        else:
            selected = [(kind, match) for kind in valid_kinds for match in by_name[kind, label.casefold()]]
            if category == "classes":
                selected = [(kind, record) for kind, record in selected if record["playable"]]
            if len(selected) != 1:
                candidates = [(kind, record["id"]) for kind, record in selected]
                errors.append(f"{change_key}: {label!r} needs a record choice, found {candidates}")
                continue

        for kind, source in selected:
            source_name = source.get("name", "")
            if mode == "name" and source_name != label:
                errors.append(f"{change_key}: use ESM spelling {source_name!r}, currently {label!r}")
            if mode == "cell" and not (
                source_name == label or source_name.startswith(f"{label}, ") or source_name.endswith(f", {label}")
            ):
                errors.append(f"{change_key}: cell name {source_name!r} does not match {label!r}")
            if category == "classes":
                if source["id"] not in playable_classes or source["id"] in mapped_classes:
                    errors.append(f"{change_key}: duplicate or non-playable class {source['id']!r}")
                mapped_classes.add(source["id"])
                if not choice.get("legacy_profile", False):
                    expected = {
                        "spec": specializations[source["specialization"]],
                        "fav": [key for key in attributes if attributes[key] in source["favored_attributes"]],
                        "major": [key for key in skill_ids if skill_ids[key] in source["major_skills"]],
                        "minor": [key for key in skill_ids if skill_ids[key] in source["minor_skills"]],
                    }
                    for field, value in expected.items():
                        actual = row[field] if field == "spec" else sorted(row[field])
                        reference = value if field == "spec" else sorted(value)
                        if actual != reference:
                            errors.append(f"{change_key}: {field} differs from the playable ESM profile")
            if category == "items" and row["type"] == "book" and source["skill_id"] != skill_ids[row["skill"]]:
                errors.append(f"{change_key}: {source['id']} trains a different skill")
            if category == "items" and row["type"] == "scroll" and not source["scroll"]:
                errors.append(f"{change_key}: {source['id']} is a book")
            if category == "npcs" and source["race"] != race_names[row["race"]]:
                errors.append(f"{change_key}: {source['id']} has race {source['race']!r}")
            if category == "factions" and source["ranks"] != row["ranks"]:
                errors.append(f"{change_key}: ranks differ from {source['id']}")
            if category == "diseases" and source["spell_type"] not in (3, 4):
                errors.append(f"{change_key}: {source['id']} is not a disease")
            if category == "spells" or category == "diseases" or (
                category == "items" and (row["type"] in {"potion", "scroll"} or row.get("ench"))
            ):
                reference_effects = source.get("effects", [])
                if source.get("enchantment"):
                    enchantments = by_id["ENCH", source["enchantment"]]
                    if len(enchantments) == 1:
                        reference_effects = enchantments[0]["effects"]
                pack_effects = row.get("effects", row.get("ench", {}).get("effects", []))
                for effect in pack_effects:
                    arg = effect.get("arg")
                    if not any(
                        ref["effect_id"] in effect_ids[effect["eff"]]
                        and (arg not in attributes or attributes[arg] == ref["attribute_id"])
                        for ref in reference_effects
                    ):
                        errors.append(f"{change_key}: {source['id']} lacks a matching {effect['eff']} effect")

        result = {"pack": change_key, "name": label, "mode": mode,
                  "records": [{"type": kind, "id": row["id"], "name": row.get("name")} for kind, row in selected]}
        if "reason" in choice:
            result["reason"] = choice["reason"]
        if choice.get("legacy_profile", False):
            result["reason"] = "Existing Roguewind class build with a verified playable source identity."
        if category == "items" and row["type"] == "ingredient":
            result["reason"] = "Source ingredient identity. Alchemy effects are tuned for Roguewind's recipes."
        results.append(result)

    roster_file = PACK / "resident_rosters.json"
    if roster_file.exists():
        towns = {row["id"]: row["name"] for row in read(PACK / "towns.json")}
        rosters = defaultdict(list)
        for resident in read(roster_file)["residents"]:
            rosters[resident["town"]].append(resident)
        for town, residents in rosters.items():
            cells = set(choices[f"towns/{town}"]["ids"])
            expected = {
                npc["id"]: npc["name"] for npc in index["records"]["NPC_"]
                if any(cell in cells or cell.startswith(f"{towns[town]}, ") for cell in npc["cells"])
            }
            actual = {resident["source"]: resident["name"] for resident in residents}
            if actual != expected or len(actual) != len(residents):
                errors.append(f"resident_rosters.{town}: the resident names and source ids must match the placed roster")
            for resident in residents:
                results.append({"pack": f"resident_rosters/{resident['id']}", "name": resident["name"],
                                "mode": "name and job", "records": [
                                    {"type": "NPC_", "id": resident["source"], "name": resident["name"]}]})

    npc_sources = {result["pack"].split("/", 1)[1]: result["records"][0]["id"]
                   for result in results if result["pack"].startswith("npcs/") and result["records"]}
    for dungeon in read(PACK / "dungeons.json"):
        placed = [npc for _, npc in dungeon.get("residents", [])]
        if dungeon["boss"].startswith("npc:"):
            placed.append(dungeon["boss"][4:])
        if not placed:
            continue
        site = dungeon["name"]
        expected = {record["id"] for record in index["records"]["NPC_"]
                    if record["name"] != "Dead Body" and any(
                        cell == site or cell.startswith(site + ",") for cell in record.get("cells", []))}
        actual = {npc_sources.get(npc) for npc in placed}
        if not actual.issubset(expected) or len(placed) != len(actual):
            errors.append(f"dungeons/{dungeon['id']}: fixed NPC placements must be unique and source-backed")
    errors.extend(f"{key}: mapping has no pack entry" for key in sorted(choices.keys() - visited))
    errors.extend(f"classes: missing playable ESM class {key!r}" for key in sorted(playable_classes - mapped_classes))
    return results, errors


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--index", type=Path, default=LOCAL_REFERENCE / "index.json")
    parser.add_argument("--output", type=Path, default=LOCAL_REFERENCE / "mapping-audit.json")
    args = parser.parse_args()
    index = read(args.index)
    results, errors = audit(index, read(Path(__file__).with_name("morrowind_mapping_choices.json")))
    if errors:
        parser.exit(1, "\n".join(errors) + "\n")
    mapped = {(record["type"], record["id"]) for result in results for record in result["records"]}
    coverage = {kind: {"catalogued": len(records),
                       "referenced_by_pack": sum((kind, row["id"]) in mapped for row in records)}
                for kind, records in index["records"].items()}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with args.output.open("w", encoding="utf-8") as stream:
        json.dump({"sha256": index["sha256"], "coverage_by_type": coverage, "mappings": results},
                  stream, ensure_ascii=False, indent=2)
        stream.write("\n")
    originals = sum(result["mode"] == "original" for result in results)
    print(f"verified {len(results) - originals} ESM-backed mappings and {originals} Roguewind originals")


if __name__ == "__main__":
    main()
