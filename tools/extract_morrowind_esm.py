#!/usr/bin/env python3
"""Index TES3 master records and factual metadata for local development."""
from __future__ import annotations

import argparse
import hashlib
import json
import struct
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
LOCAL_REFERENCE = ROOT / ".morrowind-reference"
ITEM_TYPES = {"WEAP", "ARMO", "CLOT", "BOOK"}


def text_value(raw: bytes) -> str:
    return raw.split(b"\0", 1)[0].decode("cp1252", errors="replace").strip()


def iter_records(path: Path):
    with path.open("rb") as stream:
        while header := stream.read(16):
            if len(header) != 16:
                raise ValueError("truncated TES3 record header")
            kind, size, unknown, flags = struct.unpack("<4sIII", header)
            payload = stream.read(size)
            if len(payload) != size:
                raise ValueError(f"truncated {kind!r} record")
            yield kind, unknown, flags, payload


def subrecords(payload: bytes):
    offset = 0
    while offset + 8 <= len(payload):
        kind, size = struct.unpack_from("<4sI", payload, offset)
        offset += 8
        end = offset + size
        if end > len(payload):
            raise ValueError(f"truncated {kind!r} subrecord")
        yield kind, payload[offset:end]
        offset = end
    if offset != len(payload):
        raise ValueError("trailing bytes after TES3 subrecords")


def number(raw: bytes, fmt: str):
    return struct.unpack_from("<" + fmt, raw)


def decode_effect(raw: bytes) -> dict:
    keys = ("effect_id", "skill_id", "attribute_id", "range", "area", "duration", "min", "max")
    return dict(zip(keys, number(raw, "Hbb5i")))


def extract(path: Path) -> dict:
    result: dict[str, list[dict]] = {}
    dialogue = None
    cells_by_actor: dict[str, set[str]] = {}
    effect_labels = []
    for offset, (tag, _unknown, flags, payload) in enumerate(iter_records(path)):
        kind = tag.decode("ascii")
        if offset == 0 and kind != "TES3":
            raise ValueError("expected a TES3 master header")
        # Only header fields belong to the CELL itself. Each FRMR starts
        # a separate reference whose NAME is the referenced object's id.
        fields = list(subrecords(payload))
        own_fields = fields
        if kind == "CELL":
            end = next((i for i, (key, _) in enumerate(fields) if key == b"FRMR"), len(fields))
            own_fields = fields[:end]
        data = dict(own_fields)
        record_id = text_value(data.get(b"NAME", b""))
        entry = {"id": record_id, "record_number": offset, "flags": flags}
        if kind == "TES3":
            version, file_type = number(data[b"HEDR"], "fI")
            record_count, = number(data[b"HEDR"][296:], "I")
            entry.update(id="TES3", version=round(version, 2), file_type=file_type, record_count=record_count)
        elif kind in {"MGEF", "SKIL"}:
            entry["id"], = number(data[b"INDX"], "I")
            if kind == "MGEF":
                school, base_cost, effect_flags = number(data[b"MEDT"], "IfI")
                entry.update(school_id=school, base_cost=base_cost, effect_flags=effect_flags)
            else:
                attribute, specialization, *use_values = number(data[b"SKDT"], "II4f")
                entry.update(attribute_id=attribute, specialization=specialization, use_values=use_values)
        elif kind == "CELL":
            cell_flags, x, y = number(data[b"DATA"], "Iii")
            interior = bool(cell_flags & 1)
            entry.update(id=record_id if interior else f"{x},{y}", interior=interior)
            if record_id:
                entry["name"] = record_id
            if not interior:
                entry["grid"] = [x, y]
            if b"RGNN" in data:
                entry["region"] = text_value(data[b"RGNN"])
            for index in range(end, len(fields) - 1):
                if fields[index][0] == b"FRMR" and fields[index + 1][0] == b"NAME":
                    actor_id = text_value(fields[index + 1][1]).casefold()
                    cells_by_actor.setdefault(actor_id, set()).add(entry["id"])
        elif kind == "LAND":
            x, y = number(data[b"INTV"], "ii")
            entry.update(id=f"{x},{y}", grid=[x, y])
        elif kind == "PGRD":
            x, y = number(data[b"DATA"], "ii")
            entry["id"] = record_id or f"{x},{y}"
        elif kind == "SCPT":
            entry["id"] = text_value(data[b"SCHD"][:32])
        elif kind == "DIAL":
            dialogue = record_id
            entry["dialogue_type"] = data[b"DATA"][0]
        elif kind == "GMST" and record_id.startswith("sEffect") and record_id != "sEffects":
            entry["name"] = text_value(data[b"STRV"])
            effect_labels.append(entry)
        elif kind == "INFO":
            entry["id"] = text_value(data[b"INAM"])
            entry["topic"] = dialogue
            for key, name in ((b"ONAM", "actor"), (b"RNAM", "race"), (b"CNAM", "class"),
                              (b"FNAM", "faction"), (b"ANAM", "cell")):
                if data.get(key):
                    entry[name] = text_value(data[key])
            if b"QSTN" in data:
                entry["journal_name"] = True
            if b"DATA" in data and len(data[b"DATA"]) == 12:
                entry["disposition_or_journal_index"], = number(data[b"DATA"][4:], "i")
        elif kind not in {"SOUN", "SNDG", "GLOB", "BODY"} and data.get(b"FNAM"):
            entry["name"] = text_value(data[b"FNAM"])

        if kind in {"NPC_", "CREA"}:
            if kind == "NPC_":
                for key, name in ((b"RNAM", "race"), (b"CNAM", "class"), (b"ANAM", "faction")):
                    if data.get(key):
                        entry[name] = text_value(data[key])
                entry["level"], = number(data[b"NPDT"], "h")
            else:
                entry["creature_type"], entry["level"] = number(data[b"NPDT"], "ii")
        if kind in {"RACE", "BSGN", "CREA", "NPC_"}:
            entry["abilities"] = [text_value(raw) for key, raw in fields if key == b"NPCS"]
        if kind in {"NPC_", "CREA", "CONT"}:
            entry["inventory"] = [
                {"count": number(raw, "i")[0], "id": text_value(raw[4:])}
                for key, raw in fields if key == b"NPCO"
            ]
        if kind == "RACE":
            race = number(data[b"RADT"], "30i4fI")
            entry.update(playable=bool(race[-1] & 1),
                         skill_bonuses=[list(pair) for pair in zip(race[:14:2], race[1:14:2]) if pair[0] >= 0],
                         base_attributes=list(zip(race[14:30:2], race[15:30:2])))
        if kind == "CLAS":
            a, b, specialization, *rest = number(data[b"CLDT"], "15i")
            entry.update(favored_attributes=[a, b], specialization=specialization,
                         minor_skills=rest[:10:2], major_skills=rest[1:10:2],
                         playable=bool(rest[10]), service_flags=rest[11])
        if kind == "FACT":
            entry["ranks"] = [text_value(raw) for key, raw in fields if key == b"RNAM" and text_value(raw)]
        if kind in {"ALCH", "SPEL", "ENCH"}:
            entry["effects"] = [decode_effect(raw) for key, raw in fields if key == b"ENAM"]
        if kind == "INGR":
            values = number(data[b"IRDT"], "fi12i")
            entry.update(weight=values[0], value=values[1], effects=[
                {"effect_id": effect, "skill_id": skill, "attribute_id": attr}
                for effect, skill, attr in zip(values[2:6], values[6:10], values[10:14]) if effect >= 0
            ])
        if kind == "SPEL":
            entry["spell_type"], entry["cost"], entry["spell_flags"] = number(data[b"SPDT"], "3I")
        if kind == "ENCH":
            entry["enchantment_type"], entry["cost"], entry["charge"], _ = number(data[b"ENDT"], "4I")
        if kind in ITEM_TYPES and data.get(b"ENAM"):
            entry["enchantment"] = text_value(data[b"ENAM"])
        if kind == "WEAP":
            weight, value, weapon_type, health, speed, reach, capacity, *damage, _ = number(data[b"WPDT"], "fIHHffH6BI")
            entry.update(weight=weight, value=value, weapon_type=weapon_type,
                         health=health, speed=speed, reach=reach, enchant_capacity=capacity,
                         chop=damage[:2], slash=damage[2:4], thrust=damage[4:6])
        if kind in {"ARMO", "CLOT", "APPA"}:
            key = {"ARMO": b"AODT", "CLOT": b"CTDT", "APPA": b"AADT"}[kind]
            entry["item_type"], = number(data[key], "I")
        if kind == "ARMO":
            _, weight, value, health, capacity, armor = number(data[b"AODT"], "IfIIII")
            entry.update(weight=weight, value=value, health=health, enchant_capacity=capacity, armor_rating=armor)
        if kind == "BOOK":
            _, _, scroll, skill, _ = number(data[b"BKDT"], "fiiiI")
            entry.update(scroll=bool(scroll), skill_id=skill)
        if kind in {"LEVC", "LEVI"}:
            id_field = b"CNAM" if kind == "LEVC" else b"INAM"
            entries = [text_value(raw) for key, raw in fields if key == id_field]
            levels = [number(raw, "H")[0] for key, raw in fields if key == b"INTV"]
            entry["entries"] = [{"id": item, "level": level} for item, level in zip(entries, levels, strict=True)]
            if kind == "LEVI":
                list_flags, = number(data[b"DATA"], "I")
                entry.update(chance_none=data[b"NNAM"][0], each=bool(list_flags & 1), all_levels=bool(list_flags & 2))
        if not entry["id"] and entry["id"] != 0:
            entry["id"] = f"record:{offset}"
        result.setdefault(kind, []).append(entry)
    if not result:
        raise ValueError("the TES3 master is empty")
    # The vanilla master stores its 137 effect labels in numeric effect order.
    # Leave other masters' numeric keys intact if they lack this complete series.
    anchors = {0: "sEffectWaterBreathing", 58: "sEffectSoultrap", 101: "sEffectTurnUndead",
               136: "sEffectStuntedMagicka"}
    if len(effect_labels) == 137 and all(effect_labels[i]["id"].lower() == key.lower() for i, key in anchors.items()):
        for effect in result.get("MGEF", []):
            index = effect["id"]
            if 0 <= index < len(effect_labels):
                effect.update(name=effect_labels[index]["name"], label_setting=effect_labels[index]["id"])
    for kind in ("NPC_", "CREA", "LEVC"):
        for entry in result.get(kind, []):
            entry["cells"] = sorted(cells_by_actor.get(entry["id"].casefold(), []))
    return result


def main() -> None:
    default_master = ROOT / "Morrowind Data Files" / "Morrowind.esm"
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("master", type=Path, nargs="?", default=default_master)
    parser.add_argument("-o", "--output", type=Path, default=LOCAL_REFERENCE / "index.json")
    args = parser.parse_args()
    if not args.master.is_file():
        parser.error(f"master file not found: {args.master}")
    with args.master.open("rb") as stream:
        digest = hashlib.file_digest(stream, "sha256").hexdigest()
    records = extract(args.master)
    counts = {key: len(value) for key, value in records.items()}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with args.output.open("w", encoding="utf-8") as stream:
        json.dump({"schema_version": 1, "source": args.master.name, "sha256": digest,
                   "counts": counts, "records": records}, stream, ensure_ascii=False, separators=(",", ":"))
        stream.write("\n")
    print(f"wrote {sum(counts.values()):,} records in {len(counts)} types to {args.output}")


if __name__ == "__main__":
    main()
