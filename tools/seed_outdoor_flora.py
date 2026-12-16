#!/usr/bin/env python3
"""Aggregate outdoor harvest sources by regional cell from the local TES3 master."""
from __future__ import annotations

from collections import Counter, defaultdict
import json
from pathlib import Path

from extract_morrowind_esm import LOCAL_REFERENCE, ROOT, iter_records, number, subrecords, text_value


PACK = ROOT / "content" / "saltreach"
MASTER = ROOT / "Morrowind Data Files" / "Morrowind.esm"
NATURAL_SOURCES = ("flora_", "tramaroot_", "contain_trama_shrub_", "kollop_")


def read(path: Path):
    return json.loads(path.read_text())


def outdoor_references(master: Path):
    for kind, _, _, payload in iter_records(master):
        if kind != b"CELL":
            continue
        fields = iter(subrecords(payload))
        for tag, raw in fields:
            if tag == b"DATA":
                flags, x, y = number(raw, "Iii")
                break
        if flags & 1:
            continue
        counts = Counter()
        for tag, _ in fields:
            if tag == b"FRMR":
                tag, raw = next(fields)
                if tag == b"NAME":
                    counts[text_value(raw).casefold()] += 1
        yield (x, y), counts


def main() -> None:
    records = read(LOCAL_REFERENCE / "index.json")["records"]
    ingredients = {row["id"].casefold(): row["name"] for row in records["INGR"]}
    lists = {row["id"].casefold(): row["entries"] for row in records["LEVI"]}

    def ingredients_in(raw_id: str, seen: frozenset[str] = frozenset()) -> set[str]:
        item = raw_id.casefold()
        if item in ingredients:
            return {ingredients[item]}
        if item in seen:
            return set()
        return set().union(*(ingredients_in(entry["id"], seen | {item}) for entry in lists.get(item, [])))

    sources = {
        row["id"].casefold(): set().union(*(ingredients_in(entry["id"]) for entry in row["inventory"]))
        for row in records["CONT"] if row["id"].casefold().startswith(NATURAL_SOURCES)
    }
    region = read(PACK / "region.json")
    tiles = region["tiles"]
    origin_x, origin_y = region["origin"]
    styles = read(PACK / "tables.json")["plants"]
    pack_items = {row["name"]: row["id"] for row in read(PACK / "items.json") if row["type"] == "ingredient"}
    cells: dict[tuple[int, int], Counter] = defaultdict(Counter)
    outdoor: set[str] = set()
    omitted_cells = 0
    for (x, y), refs in outdoor_references(MASTER):
        counts = Counter()
        for source, count in refs.items():
            for ingredient in sources.get(source, ()):
                counts[ingredient] += count
        if not counts:
            continue
        outdoor.update(counts)
        # Map grid registration established by the world-map overlay.
        at = x + 13, 6 - y
        col, row = at[0] - origin_x, at[1] - origin_y
        if not (0 <= row < len(tiles) and 0 <= col < len(tiles[row]) and tiles[row][col] != "~"):
            omitted_cells += 1
            continue
        for name, count in counts.items():
            item = pack_items[name]
            if item not in styles:
                raise ValueError(f"Missing harvest style for {name}")
            cells[at][item] += count

    entries = [
        {"at": at, "plants": dict(sorted(cells[at].items()))}
        for at in sorted(cells, key=lambda at: (at[1], at[0]))
    ]
    output = PACK / "outdoor_flora.json"
    lines = [json.dumps(entry, ensure_ascii=False) for entry in entries]
    output.write_text("[\n  " + ",\n  ".join(lines) + "\n]\n")
    mapped = {item for counts in cells.values() for item in counts}
    missing = sorted(name for name in outdoor if pack_items.get(name) not in mapped)
    print(f"{len(ingredients)} ingredient records, {len(set(ingredients.values()))} display names")
    print(f"{len(outdoor)} outdoor harvest ingredients, {len(mapped)} mapped across {len(entries)} cells")
    print(f"{omitted_cells} source cells in open sea or outside the grid")
    if missing:
        print("Outside the playable grid: " + ", ".join(missing))


if __name__ == "__main__":
    main()
