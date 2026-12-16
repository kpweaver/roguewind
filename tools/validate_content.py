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
    items = read("items.json")
    item_ids = {row["id"] for row in items}
    spell_ids = ids("spells.json")
    effect_ids = ids("effects.json")
    race_ids = ids("races.json")
    class_ids = ids("classes.json")
    creature_ids = ids("creatures.json")
    base_npc_ids = ids("npcs.json")
    npc_ids = base_npc_ids.copy()
    faction_ids = ids("factions.json")
    town_ids = ids("towns.json")
    dungeon_ids = ids("dungeons.json")
    meta = read("meta.json")
    open_dungeons = set(meta.get("open_dungeons", []))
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

    rosters = read("resident_rosters.json") if (PACK / "resident_rosters.json").exists() else {"residents": []}
    profiles = rosters.get("profiles", {})
    available_profiles = base_npc_ids.copy()
    for key, profile in profiles.items():
        where = f"resident_rosters.profiles.{key}"
        if "base" in profile:
            require(profile["base"], available_profiles, f"{where}.base")
        else:
            require(profile["race"], race_ids, f"{where}.race")
            require(profile["cls"], class_ids, f"{where}.class")
        available_profiles.add(key)
        if "sells" in profile:
            require(profile["sells"], set(tables["shops"]), f"resident_rosters.profiles.{key}.sells")
    resident_ids: set[str] = set()
    for row in rosters["residents"]:
        require(row["profile"], base_npc_ids | profiles.keys(), f"resident_rosters.{row['id']}.profile")
        require(row["town"], town_ids, f"resident_rosters.{row['id']}.town")
        if row["id"] in resident_ids or not row["name"].strip() or not row["job"].strip():
            errors.append(f"resident_rosters.{row['id']}: expected a unique id, name, and job")
        resident_ids.add(row["id"])
    npc_ids.update(resident_ids)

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
    for row in items:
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
    feature_events: set[str] = set()
    fixture_ids: set[str] = set()

    def check_fixtures(fixtures: list, width: int, height: int, where: str) -> None:
        for fixture in fixtures:
            if len(fixture) not in (4, 5) or len(fixture[2]) != 1:
                errors.append(f"{where}: expected [x, y, glyph, name] with an optional ID")
                continue
            if not (0 <= fixture[0] < width and 0 <= fixture[1] < height):
                errors.append(f"{where}: fixture outside its layout")
            if len(fixture) == 5:
                if fixture[4] in fixture_ids:
                    errors.append(f"{where}: duplicate fixture id {fixture[4]!r}")
                fixture_ids.add(fixture[4])

    towns = {row["id"]: row for row in read("towns.json")}
    placements: dict[str, list[str]] = {town: [] for town in towns}
    for town_id, town in towns.items():
        for layout in [town, *town.get("districts", {}).values()]:
            width, height = layout["w"], layout["h"]
            check_fixtures(layout.get("fixtures", []), width, height, f"town {town_id}.fixtures")
            terrain = {"grass", "road", "sand", "swamp", "reeds", "water", "tree", "bridge"}
            if "ground" in layout:
                require(layout["ground"], terrain, f"town {town_id}.ground")
            for patch in layout.get("patches", []):
                require(patch["terrain"], terrain, f"town {town_id}.patches")
                if not (0 <= patch["x"] < patch["x"] + patch["w"] <= width
                        and 0 <= patch["y"] < patch["y"] + patch["h"] <= height):
                    errors.append(f"town {town_id}.patches: patch outside its layout")
            for x, y, enemy in layout.get("encounters", []):
                require(enemy, creature_ids, f"town {town_id}.encounters")
                if not (0 <= x < width and 0 <= y < height):
                    errors.append(f"town {town_id}.encounters: encounter outside its layout")
            for building in layout["buildings"]:
                check_fixtures(building.get("fixtures", []), building["w"], building["h"],
                               f"town {town_id} building {building['name']}.fixtures")
                for value in building.get("npcs", []):
                    require(value, npc_ids, f"town {town_id} building {building['name']}")
                    placements[town_id].append(value)
            for value in layout.get("outdoor", []):
                require(value, npc_ids, f"town {town_id}.outdoor")
                placements[town_id].append(value)
            for post in layout.get("posts", []):
                require(post["npc"], npc_ids, f"town {town_id}.posts")
                placements[town_id].append(post["npc"])
                x, y = post["at"]
                if not (0 <= x < layout["w"] and 0 <= y < layout["h"]):
                    errors.append(f"town {town_id}.posts: post must be inside its settlement layout")
            for container in layout.get("containers", []):
                if container.get("event"):
                    feature_events.add(container["event"])
                if container.get("type") == "corpse":
                    require(container["resident"], npc_ids, f"town {town_id} corpse {container['name']}")
                    placements[town_id].append(container["resident"])
                for value in container.get("items", []):
                    require(base(value), item_ids, f"town {town_id} container {container['name']}")
    region = read("region.json")
    if (PACK / "town_floors.json").exists():
        floor_list = read("town_floors.json")
        floors = {row["id"]: row for row in floor_list}
        landings = set()
        if len(floors) != len(floor_list):
            errors.append("town_floors.json: floor ids must be unique")

        def at_floor(floor: dict, pos: list[int]) -> bool:
            x, y = pos
            plan = floor["plan"]
            return 0 <= y < len(plan) and 0 <= x < len(plan[y]) and plan[y][x] == "."

        for floor_id, floor in floors.items():
            where = f"town_floors.{floor_id}"
            town = floor["town"]
            require(town, set(region["towns"]) & town_ids, f"{where}.town")
            plan = floor["plan"]
            if not floor_id.startswith("interior:") or not plan or not plan[0] or any(
                len(line) != len(plan[0]) or set(line) - set(" #.+") for line in plan
            ):
                errors.append(f"{where}: expected an interior id and a rectangular plan")
            if not at_floor(floor, floor["landing"]):
                errors.append(f"{where}.landing: landing must be on a floor tile")
            link = floor["from"]
            parent = link.get("floor")
            x, y = link["at"]
            parent_z = 0
            if parent in floors:
                parent_floor = floors[parent]
                parent_z = parent_floor["z"]
                if parent_floor["town"] != town or not at_floor(parent_floor, link["at"]):
                    errors.append(f"{where}.from: stairs must start on a floor in the same town")
                if parent_floor["landing"] == link["at"]:
                    errors.append(f"{where}.from: two stairs share a tile")
            elif parent is not None:
                require(parent, set(floors), f"{where}.from.floor")
            elif town in towns:
                building = next((b for b in towns[town]["buildings"] if b["name"] == link.get("building")), None)
                if not building or not (0 < x < building["w"] - 1 and 0 < y < building["h"] - 1):
                    errors.append(f"{where}.from: expected an interior tile of a ground-floor building")
            if type(floor["z"]) is not int or abs(floor["z"] - parent_z) != 1:
                errors.append(f"{where}.z: stairs must connect adjacent elevations")
            key = (parent or (town, link.get("building")), x, y)
            if key in landings:
                errors.append(f"{where}.from: two stairs share a tile")
            landings.add(key)
            occupied = {tuple(floor["landing"])}
            if plan:
                check_fixtures(floor.get("fixtures", []), len(plan[0]), len(plan), f"{where}.fixtures")
                for entry in floor.get("fixtures", []):
                    pos = tuple(entry[:2])
                    if not at_floor(floor, pos) or pos in occupied:
                        errors.append(f"{where}.fixtures: expected an unused floor tile")
                    occupied.add(pos)
            if "legacy_origin" in floor:
                x, y = floor["legacy_origin"]
                if not (0 <= x <= 144 - len(plan[0]) and 0 <= y <= 90 - len(plan)):
                    errors.append(f"{where}.legacy_origin: expected a floor within the legacy overworld")
            for post in floor.get("posts", []):
                require(post["npc"], npc_ids, f"{where}.posts")
                if town in placements:
                    placements[town].append(post["npc"])
                if not at_floor(floor, post["at"]) or tuple(post["at"]) in occupied:
                    errors.append(f"{where}.posts: expected an unused floor tile")
                occupied.add(tuple(post["at"]))
            ancestors = {floor_id}
            while parent in floors:
                if parent in ancestors:
                    errors.append(f"{where}.from: stairs must lead back to a ground-floor building")
                    break
                ancestors.add(parent)
                parent = floors[parent]["from"].get("floor")
    for row in rosters["residents"]:
        placed_in = [town for town, residents in placements.items() for resident in residents if resident == row["id"]]
        if placed_in != [row["town"]]:
            errors.append(f"resident_rosters.{row['id']}: expected one placement in {row['town']}, got {placed_in}")
    rows = region["tiles"]
    origin_x, origin_y = region.get("origin", [0, 0])
    if not rows or any(len(row) != len(rows[0]) or set(row) - set('~:=.fs&%";n,^#O*Y') for row in rows):
        errors.append("region.tiles: expected a rectangular ASCII map")

    def on_land(x: int, y: int) -> bool:
        col, row = x - origin_x, y - origin_y
        return 0 <= row < len(rows) and 0 <= col < len(rows[row]) and rows[row][col] != "~"

    for x, y in region.get("roads", []):
        if not on_land(x, y):
            errors.append(f"region.roads: road at {(x, y)} is in open sea or outside the map")
    for index, road in enumerate(region.get("local_roads", [])):
        if len(road) < 2:
            errors.append(f"region.local_roads[{index}]: expected at least two waypoints")
        for (x, y), (tx, ty) in zip(road, road[1:]):
            if (x == tx) == (y == ty):
                errors.append(f"region.local_roads[{index}]: use distinct cardinal waypoints")
                continue
            if not all(on_land(px, py) for px in range(min(x, tx), max(x, tx) + 1)
                       for py in range(min(y, ty), max(y, ty) + 1)):
                errors.append(f"region.local_roads[{index}]: segment {(x, y)} to {(tx, ty)} crosses open sea or map edge")

    def in_chunk(x: int, y: int) -> bool:
        return 0 <= x < 56 and 0 <= y < 38

    for river in region.get("rivers", []):
        start, end = (river[key] for key in ("start", "end"))
        if (not on_land(*start["at"]) or not on_land(*end["at"]) or start["at"][0] != end["at"][0]
                or start.get("slot", [1, 1])[0] != end.get("slot", [1, 1])[0] or start["at"][1] > end["at"][1]
                or river["width"] < 1 or not in_chunk(river["channel"], river.get("end_row", 19))):
            errors.append("region.rivers: expected a north-south channel between land chunks")
        for bridge in river.get("bridges", []):
            if (bridge["at"][0] != start["at"][0] or not start["at"][1] <= bridge["at"][1] <= end["at"][1]
                    or any(not in_chunk(river["channel"], row) for row in bridge["rows"])):
                errors.append("region.rivers: bridge rows must fall on the channel")

    elevated_sites = set()
    for site in region.get("elevation", []):
        at = tuple(site["at"])
        slot = tuple(site.get("slot", [1, 1]))
        where = f"region.elevation.{at}.{slot}"
        if not on_land(*at) or len(slot) != 2 or any(i not in range(3) for i in slot) or (at, slot) in elevated_sites:
            errors.append(f"{where}: expected a unique slot in a land cell")
        elevated_sites.add((at, slot))
        ox, oy = site["offset"]
        ledge = site["ledge"]
        if not ledge or not ledge[0] or any(len(row) != len(ledge[0]) or set(row) - set(" .,^") for row in ledge):
            errors.append(f"{where}.ledge: expected a rectangular elevation plan")
            continue
        if not in_chunk(ox, oy) or not in_chunk(ox + len(ledge[0]) - 1, oy + len(ledge) - 1):
            errors.append(f"{where}.ledge: plan must fit inside the authored chunk")
        plan = {(ox + x, oy + y): glyph for y, row in enumerate(ledge) for x, glyph in enumerate(row) if glyph != " "}
        endpoints = set()
        if not site["ramps"]:
            errors.append(f"{where}.ramps: the upper ledge needs an approach from the surface")
        for ramp in site["ramps"]:
            lower, upper = (tuple(ramp[key]) for key in ("lower", "upper"))
            if (not in_chunk(*lower) or lower in plan or plan.get(upper) not in {".", ","}
                    or sum(abs(a - b) for a, b in zip(lower, upper)) != 1 or {lower, upper} & endpoints):
                errors.append(f"{where}.ramps: each ramp needs its own adjacent lower and upper tiles at the edge")
            endpoints.update((lower, upper))
        for end in ("lower", "upper"):
            band = {tuple(ramp[end]) for ramp in site["ramps"]}
            for x, y in band:
                neighbors = {(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy}
                if not band & neighbors:
                    errors.append(f"{where}.ramps: use a band of ramps instead of an isolated endpoint")

    def check_ground(patches: list[dict], where: str, harbor: bool = False) -> None:
        tiles = {"water", "reeds", "rock", "sand"}
        extensions = {"east", "west"}
        if harbor:
            tiles.update({"deep", "bridge"})
            extensions.add("west_shore")
        for patch in patches:
            require(patch["tile"], tiles, f"{where}.ground")
            if "extend" in patch:
                require(patch["extend"], extensions, f"{where}.ground.extend")
            x, y = patch["at"]
            w, h = patch["size"]
            if w < 1 or h < 1 or not in_chunk(x, y) or not in_chunk(x + w - 1, y + h - 1):
                errors.append(f"{where}.ground: expected a rectangle within the local chunk")

    if (PACK / "outdoor_flora.json").exists():
        styled = set(tables.get("plants", {}))
        brewable = {row["id"] for row in items if row["type"] == "ingredient" and row["effects"]}
        seen = set()
        for cell in read("outdoor_flora.json"):
            at = tuple(cell["at"])
            if len(at) != 2 or not all(type(value) is int for value in at) or not on_land(*at) or at in seen:
                errors.append(f"outdoor_flora.json: expected a unique local map cell, got {at}")
            seen.add(at)
            if not cell["plants"]:
                errors.append(f"outdoor_flora.json: empty harvest table at {at}")
            for item, count in cell["plants"].items():
                require(item, styled & brewable, f"outdoor flora at {at}")
                if type(count) is not int or count < 1:
                    errors.append(f"outdoor_flora.json: expected positive count for {item} at {at}")

    for landmark in region.get("landmarks", []):
        where = f"region.landmarks.{landmark['name']}"
        if not on_land(*landmark["at"]) or not all(0 <= v < 3 for v in landmark.get("slot", [1, 1])):
            errors.append(f"{where}: expected a land cell and valid local chunk slot")
        if "pos" in landmark and not in_chunk(*landmark["pos"]):
            errors.append(f"{where}: marker is outside its local chunk")
        check_ground(landmark.get("ground", []), where)
        for npc in landmark.get("npcs", []):
            require(npc["id"], npc_ids, f"{where}.npcs")
            if not in_chunk(*npc["pos"]):
                errors.append(f"{where}.npcs: resident is outside the local chunk")

    town_footprints: set[tuple[int, int]] = set()
    for category, valid in (("towns", town_ids), ("dungeons", dungeon_ids)):
        sites = region[category]
        if category == "towns":
            for site_id, site in sites.items():
                for resident in site.get("roster_additions", []):
                    require(resident, npc_ids | creature_ids, f"region.towns.{site_id}.roster_additions")
        required = valid if category == "towns" or meta.get("dungeons_open", True) else open_dungeons
        if set(sites) - valid or required - set(sites):
            errors.append(f"region.{category}: every site must have a regional location")
        for site_id, site in sites.items():
            for entry in [site, *site.get("districts", [])]:
                x, y = entry["at"]
                if not on_land(x, y):
                    errors.append(f"region.{category}.{site_id}: place sites on land")
                if not all(0 <= value < 3 for value in entry.get("slot", [1, 1])):
                    errors.append(f"region.{category}.{site_id}: chunk slots must be in the 3×3 grid")
                if category == "towns":
                    where = f"region.towns.{site_id}"
                    check_ground(entry.get("ground", []), where, harbor=True)
                    if "layout" in entry:
                        require(entry["layout"], set(towns[site_id].get("districts", {})), f"{where}.layout")
                        if "offset" not in entry:
                            errors.append(f"{where}.offset: a built district needs a placement offset")
                    if (x, y) in town_footprints:
                        errors.append(f"region.towns.{site_id}: duplicate settlement cell at {(x, y)}")
                    town_footprints.add((x, y))
    if (PACK / "entrances.json").exists():
        entrances = set()
        for entry in read("entrances.json"):
            at = tuple(entry["at"])
            slot = tuple(entry.get("slot", [1, 1]))
            name = entry["name"].strip()
            key = (at, slot, name)
            deferred = entry.get("deferred")
            if deferred:
                require(deferred, {"submerged", "outside_grid"}, f"entrances.json.{name}.deferred")
            if not name or (not deferred and not on_land(*at)) or len(slot) != 2 or not all(0 <= v < 3 for v in slot):
                errors.append(f"entrances.json: {name!r} needs a valid land cell and local chunk slot")
            if key in entrances:
                errors.append(f"entrances.json: duplicate entrance {name!r} at {at} in {slot}")
            entrances.add(key)
    for site_id, site in region.get("map_locations", {}).items():
        if site_id in town_ids or not site.get("name", "").strip():
            errors.append(f"region.map_locations.{site_id}: expected a unique id and a display name")
        for entry in [site, *site.get("districts", [])]:
            x, y = entry["at"]
            if not on_land(x, y):
                errors.append(f"region.map_locations.{site_id}: place locations on land")
            if (x, y) in town_footprints:
                errors.append(f"region.map_locations.{site_id}: duplicate location cell at {(x, y)}")
            town_footprints.add((x, y))
    for town, entry in region["guides"].items():
        require(town, town_ids, "regional guide origin")
        for guide in entry if isinstance(entry, list) else [entry]:
            require(guide["npc"], npc_ids, f"regional guide in {town}")
            for destination, fare in guide["routes"].items():
                require(destination, town_ids, f"regional guide destination from {town}")
                if fare <= 0 or destination == town:
                    errors.append(f"regional guide from {town}: invalid fare or destination")
    for town in region["sanctuaries"]:
        require(town, town_ids, "regional sanctuary")
    dungeons = read("dungeons.json")
    fixed_owners = {}
    dungeon_npcs = set()
    for row in dungeons:
        for depth, npc in row.get("residents", []):
            require(npc, npc_ids, f"dungeon {row['id']}.residents")
            if type(depth) is not int or not 1 <= depth <= row["levels"]:
                errors.append(f"dungeon {row['id']}.residents: invalid floor for {npc}")
            if npc in dungeon_npcs:
                errors.append(f"dungeon {row['id']}.residents: duplicate placement for {npc}")
            dungeon_npcs.add(npc)
        if "wildlife_count" in row and (type(row["wildlife_count"]) is not int or row["wildlife_count"] < 0):
            errors.append(f"dungeon {row['id']}.wildlife_count: expected a nonnegative integer")
        require(row["table"], set(tables["spawn"]), f"dungeon {row['id']}.table")
        require(row["relic"], item_ids, f"dungeon {row['id']}.relic")
        fixed = row.get("fixed_loot", [])
        if len(fixed) != len(set(fixed)):
            errors.append(f"dungeon {row['id']}.fixed_loot: each item must be listed only once")
        for item in fixed:
            require(item, item_ids, f"dungeon {row['id']}.fixed_loot")
            if item in fixed_owners:
                errors.append(f"dungeon {row['id']}.fixed_loot: {item} is already assigned to {fixed_owners[item]}")
            fixed_owners[item] = row["id"]
        boss = row["boss"]
        require(boss[4:], npc_ids, f"dungeon {row['id']}.boss") if boss.startswith("npc:") else require(boss, creature_ids, f"dungeon {row['id']}.boss")
    if (PACK / "dungeon_loot.json").exists():
        loot = read("dungeon_loot.json")
        lists = loot["lists"]
        shapes = loot["shapes"]
        profiles = loot["profiles"]
        for key, shape in shapes.items():
            if len(shape.get("glyph", "")) != 1:
                errors.append(f"dungeon_loot.shapes.{key}: expected a one-cell glyph")
        for key, rule in lists.items():
            where = f"dungeon_loot.lists.{key}"
            if not 0 <= rule.get("chance_none", 0) <= 100 or not rule["entries"]:
                errors.append(f"{where}: expected entries and a chance from 0 to 100")
            for entry in rule["entries"]:
                if entry["level"] < 1 or ("item" in entry) == ("list" in entry):
                    errors.append(f"{where}: each entry needs a positive level and one item or list")
                if "item" in entry:
                    require(entry["item"], item_ids - fixed_owners.keys(), where)
                    if not 0 < entry.get("min", 1) <= entry.get("max", 1):
                        errors.append(f"{where}: expected positive and ordered item quantities")
                if "list" in entry:
                    require(entry["list"], lists.keys(), where)

        checked_lists = set()

        def visit_list(key: str, ancestors: set[str]) -> None:
            if key in ancestors:
                errors.append(f"dungeon_loot.lists.{key}: lists must not contain cycles")
                return
            if key in checked_lists or key not in lists:
                return
            for entry in lists[key]["entries"]:
                if "list" in entry:
                    visit_list(entry["list"], ancestors | {key})
            checked_lists.add(key)

        for key in lists:
            visit_list(key, set())
        for key, profile in profiles.items():
            if not profile["containers"]:
                errors.append(f"dungeon_loot.profiles.{key}: expected at least one ordinary container shape")
            for entry in [*profile["containers"], profile["reward"]]:
                require(entry["shape"], shapes.keys(), f"dungeon_loot.profiles.{key}")
                for slot in entry["stock"]:
                    require(slot["list"], lists.keys(), f"dungeon_loot.profiles.{key}.stock")
                    if type(slot["count"]) is not int or slot["count"] < 1:
                        errors.append(f"dungeon_loot.profiles.{key}.stock: count must be a positive integer")
        for row in dungeons:
            if "loot_profile" in row:
                require(row["loot_profile"], profiles.keys(), f"dungeon {row['id']}.loot_profile")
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
                require(row[0], item_ids - fixed_owners.keys(), f"tables.{section}.{table}")
    for table, rows in tables["shops"].items():
        for value in rows:
            require(base(value), item_ids, f"tables.shops.{table}")
    for biome, rows in tables["flora"].items():
        for value in rows:
            require(value, item_ids, f"tables.flora.{biome}")
    for item, plant in tables.get("plants", {}).items():
        require(item, item_ids, "tables.plants")
        if len(plant.get("glyph", "")) != 1 or len(plant.get("color", "")) != 6:
            errors.append(f"tables.plants.{item}: expected a glyph and six-digit color")
    for table, rows in tables["spawn"].items():
        for value, _floor in rows:
            require(value[4:], npc_ids, f"tables.spawn.{table}") if value.startswith("npc:") else require(value, creature_ids, f"tables.spawn.{table}")
    for biome, rows in tables["wild"].items():
        for value in rows:
            require(value, creature_ids, f"tables.wild.{biome}")
    for disease, value in tables["diseases"].items():
        check_effects(value["effects"], f"disease {disease}")
    require(meta["start_town"], town_ids, "meta.start_town")
    for dungeon in open_dungeons:
        require(dungeon, dungeon_ids, "meta.open_dungeons")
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
            elif verb in ("give", "take", "transfer", "place"):
                require(res[1], item_ids, f"{where}.result.{verb}")
            elif verb in ("join", "promote", "faction_rep", "expel"):
                require(res[1], faction_ids, f"{where}.result.{verb}")
            elif verb == "topic":
                require(res[1], topic_ids, f"{where}.result.topic")
            elif verb == "reveal":
                require(res[1], feature_events, f"{where}.result.reveal")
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
    events = {"start", "kill", "pickup", "use", "inspect", "activate", "enter", "journal", "talk", "attacked", "timer", "tick"}
    targets = {"kill": actor_ids, "talk": actor_ids, "attacked": actor_ids, "pickup": item_ids, "use": item_ids,
               "activate": feature_events, "inspect": fixture_ids,
               "journal": journal_ids}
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
