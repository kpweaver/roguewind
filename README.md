# Roguewind

A traditional ASCII Morrowind fan roguelike built with Godot 4 and typed
GDScript. It compresses Vvardenfell's Bitter Coast, Ascadian Isles, and nearby
Ashlands into the existing seeded overworld.

- Eight attributes and 27 skills that improve through use; no experience for kills.
- Ten playable races, thirteen birthsigns, and 21 preset classes plus custom character builds.
- Integer-tick time: weapon speed, movement and spell durations all run on one clock.
- Melee, archery, spellcasting, alchemy, enchanting, spellmaking, stealth, barter and persuasion.
- A seeded Vvardenfell with Seyda Neen, Pelagiad, Balmora, canonical factions,
  quests, and procedural caves, ancestral tombs, Dwemer ruins, and Daedric shrines.
- Topic-based dialogue with conditions and choices, and a staged quest journal, both driven by pack data.
- Quest scripting from pack data: event triggers (kills, pickups, places, timers), world commands and local variables.
- Acrobatics as a jump action that clears water, hazards and foes.
- Permadeath, with save and resume.

## Running

Requires Godot 4.6 or later.

```bash
godot --path .
```

## Controls

Press `?` in game for the full table. Any key can be rebound through
`keys.json` in the game's user data folder.

| Keys | Action |
| --- | --- |
| numpad, arrows, `h j k l y u b n` | move, attack, talk, open doors |
| Shift + direction | keep going that way |
| `0` | explore |
| `G` / `_` | travel to a chosen tile |
| `<` `>` | use stairs, or walk to the nearest known |
| `5` / `.` | wait |
| `o` / Enter, `c` | use what is underfoot, close a door |
| `Tab`, `f`, `z`, `Z` | attack nearest foe, fire, cast, recast |
| `i`, `g`, `d`, `w`, `W`, `T`, `q`, `r`, `e`, `a` | inventory, pick up, drop, wield, wear, take off, drink, read, eat, use |
| `s`, `D`, `v`, `'`, `p`, `R`, `A` | sneak, run, jump, attack style, pick a pocket, rest, alchemy |
| `x`, `X`, `@`, `E`, `Q`, `P` | look, map, character, effects, journal, messages |
| Esc, `S` | game menu, save and quit |

The mouse is optional: left click walks to a tile (or up to a foe or person),
right click looks, the wheel turns menu pages, and menu entries can be clicked.

## Tests

```bash
godot --headless --path . --script tests/run_tests.gd
python3 tools/validate_content.py
```

## Layout

- `rules/` — tunable constants and skill definitions.
- `engine/` — the simulation, with no UI dependencies.
- `content/saltreach/` — the Morrowind content pack (the path is retained for
  save/build compatibility). See `PACK_FORMAT.md`.
- `ui/` — the character-cell interface.
- `tests/` — headless tests.

`ADAPTATIONS.md` lists the simplifications made for a turn-based grid.
`MORROWIND_CONVERSION.md` records the content mappings and verification status.
