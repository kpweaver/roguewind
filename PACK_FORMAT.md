# Content pack format

Everything setting-specific lives in one folder of JSON files, the *content pack*.
The shipped Morrowind pack is `content/saltreach/`; the legacy directory name is
retained for save/build compatibility. The engine (`engine/`) holds rules and
systems only; `engine/db.gd` loads the pack at startup.

This guide describes every file and field, what is safe to change, and what the
engine depends on.

## The one rule for renaming

Every entry has an `id` (used by code, saves and other files to refer to it) and
a `name` (what the player sees).

- **Change `name`, `desc`, `greet`, `topics`, `title`, `offer`, `done`, `intro` and
  `ranks` freely.** Nothing refers to them. This is all a rename needs.
- **Leave `id` values alone** unless you are prepared to update every reference.
  Ids are cross-referenced between files, some are referenced by engine code
  (listed under [Ids the engine depends on](#ids-the-engine-depends-on)), and the
  tests and existing save files use them too.

Example: to rename a race, edit only `name` and `desc` in `races.json`:

```json
{"id": "saltborn", "name": "Redguard", "desc": "The most naturally talented warriors...", ...}
```

## Before you edit

- `tools/gen_world.py` **regenerates** `npcs.json`, `factions.json`, `towns.json`,
  `dungeons.json`, `quests.json` and `tables.json` from data inside the script.
  Running it overwrites hand edits to those six files. Either make your changes
  in the script, or never run it again.
- Files are strict JSON: double quotes, no trailing commas, no comments.
- After editing, run the tests. A missing id or broken JSON shows up there:

  ```bash
  godot --headless --path . --script tests/run_tests.gd
  ```

- Old saves (`user://save.json`) store ids. Start a new game after changing ids
  or map layout.
- The standalone app has its own copy of the pack baked in. Re-export to see
  changes there; `godot --path .` always uses the files on disk.

## Shared conventions

**Attributes** (fixed by the rules): `str` `int` `wil` `agi` `spd` `end` `per` `luc`.

**Skills** (fixed, defined in `rules/skills.json`): `block` `armorer`
`medium_armor` `heavy_armor` `blunt` `long_blade` `axe` `spear` `athletics`
`enchant` `destruction` `alteration` `illusion` `conjuration` `mysticism`
`restoration` `alchemy` `unarmored` `security` `sneak` `acrobatics` `light_armor`
`short_blade` `marksman` `mercantile` `speechcraft` `hand_to_hand`.
Skill display names live in `rules/skills.json` (`name`).

**Colours** are six-digit hex strings without `#`, e.g. `"ff8040"`.

**Item specs** are an item id with an optional count: `"arrow_iron:30"`.

**Spawn specs** are a creature id, or `"npc:<npc id>"` for an NPC.

**Effect entries** appear in spells, potions, ingredients, scrolls, enchantments,
abilities, on-hit effects and diseases. An entry with `"range": "target"` may add
`"tiles"` to fix how far it flies; otherwise the range is worked out from its
strength:

```json
{"eff": "fire_damage", "min": 4, "max": 14, "dur": 1, "range": "touch", "area": 0, "arg": ""}
```

| Field | Meaning |
|---|---|
| `eff` | Effect id from `effects.json`. Required. |
| `min`, `max` | Magnitude range. `mag` sets both at once. |
| `dur` | Duration in seconds. Default 1. |
| `range` | `self` (default), `touch` or `target`. |
| `area` | Blast radius in feet. Default 0. |
| `arg` | Extra target: an attribute or skill id (fortify/drain), a creature id (`summon`), or an item id (`bound_weapon`). |

## meta.json

A single object.

| Field | Meaning |
|---|---|
| `title` | Game title on the title screen. |
| `region` | Region name. |
| `intro` | First message of a new game. |
| `start_town` | Town id where the player begins. |
| `start_gold` | Starting gold. |
| `start_items` | Item specs every character starts with. |
| `starter_spells` | One spell id per magic school; given when that school is a major or minor skill. |
| `start_topics` | Optional. Dialogue topic ids the player can ask about from the start. |

The window title and app name are separate: `config/name` in `project.godot`.

## races.json

Playable races; also used for NPCs.

| Field | Meaning |
|---|---|
| `id`, `name`, `desc` | Identity and chargen text. |
| `attrs` | Base value for all eight attributes. Shipped races total 310. |
| `attrs_male`, `attrs_female` | Optional. Base attributes used instead of `attrs` when the player picks that sex. |
| `skills` | Skill id → starting bonus. |
| `abilities` | Effect entries applied permanently (resistances, weaknesses). |
| `powers` | Spell ids usable once per day (the spell must have `"power": true`). |

## omens.json

Birthsigns chosen at character creation.

| Field | Meaning |
|---|---|
| `id`, `name`, `desc` | Identity and chargen text. `desc` is hand-written; keep it in step with the numbers. |
| `abilities` | Permanent effect entries. |
| `powers` | Once-a-day spell ids. |
| `spells` | Optional spell ids learned at character creation. These use ordinary Magicka costs and cast chances. |

## classes.json

| Field | Meaning |
|---|---|
| `id`, `name`, `desc` | Identity and chargen text. |
| `spec` | `combat`, `magic` or `stealth`. |
| `fav` | Two favoured attribute ids (+10 each). |
| `major`, `minor` | Five skill ids each. |
| `gear` | Starting item specs. |
| `spells` | Optional extra starting spell ids. |

NPCs take a class too, so a class id may be referenced from `npcs.json`.

## items.json

Common to every item: `id`, `name`, `type`, `weight`, `value`. Optional on any
item: `glyph` (one character), `color`, `ench_cap` (enchanting capacity),
`ench` (a built-in enchantment, below), `quest` (`true` = cannot be sold).

| `type` | Extra fields |
|---|---|
| `weapon` | `skill`; `chop`, `slash`, `thrust` as `[min, max]`; `speed`; `reach`; `health` (durability). Optional `two_handed`, `ranged` (bows), `bound` (conjured, vanishes), `range` (tiles a bow carries; otherwise worked out from its damage). A `reach` of 1.5 or more strikes two tiles away. |
| `ammo` | `dmg` as `[min, max]`. |
| `armor` | `slot`: `cuirass` `helm` `pauldrons` `greaves` `boots` `gauntlets` `shield`; `ar` (armour rating); `health`. Weight decides light/medium/heavy. |
| `clothing` | `slot`: `robe` `ring` `amulet`. |
| `potion` | `effects` (effect entries). |
| `ingredient` | `effects`: up to four entries; alchemy matches ingredients that share an effect. |
| `scroll` | `effects`; consumed on use. |
| `book` | `skill`: reading it once raises that skill by one. |
| `tool` | `tool`: `lockpick`, `probe` or `hammer`; `quality`; `uses`. |
| `apparatus` | `quality` (mortar for alchemy). |
| `soulgem` | `capacity`. |
| `light` | `radius` (bonus sight in the dark). |
| `misc` | Nothing extra. Quest relics are `misc` with `"quest": true`. |
| `gold` | The currency item. Exactly one, id `gold`. |

Built-in enchantment:

```json
"ench": {"mode": "strike", "effects": [ ...effect entries... ], "cost": 5, "max_charge": 100, "points": 10}
```

`mode` is `strike` (on hit), `use` (cast from the item) or `constant` (while worn).

## creatures.json

Creatures use three ratings instead of the 27 skills.

| Field | Meaning |
|---|---|
| `id`, `name`, `glyph`, `color` | Identity and map appearance. |
| `level`, `hp`, `mp`, `fp` | Level and health / magicka / fatigue pools. |
| `combat`, `magic`, `stealth` | Ratings used in place of skills. |
| `dmg` | Natural attack `[min, max]`. |
| `atk_speed` | Attack speed multiplier. |
| `spd` | Speed attribute. |
| `ar` | Natural armour rating. |
| `soul` | Soul value for soul capture. |
| `loot` | Key into `tables.json` → `loot`. |
| `attrs` | Optional attribute overrides. |
| `abilities` | Optional permanent effect entries. |
| `spells` | Optional spell ids it can cast. |
| `onhit`, `onhit_chance` | Optional effect entry applied on a hit, and its percent chance (default 25). |
| `disease` | Optional key into `tables.json` → `diseases`. |
| `undead`, `construct`, `boss` | Optional flags. `undead` matters to turn-undead; `boss` keeps the body from being cleaned up. |
| `sight` | Optional sight range in tiles (default 9). |

## npcs.json

NPC stats are calculated from race, class and level.

| Field | Meaning |
|---|---|
| `id`, `name`, `glyph`, `color` | Identity and appearance. |
| `race`, `cls`, `level` | Race id, class id, level. |
| `disp` | Base disposition (0–100). |
| `gold` | Barter gold, refreshed on restock. |
| `gear` | Item specs; equipped automatically. |
| `hostile` | `true` = attacks on sight. |
| `generic` | `true` = an unnamed type that can appear many times ("smuggler"). |
| `boss` | `true` for dungeon bosses. |
| `guard` | `true` = enforces the law and accepts bounty payment. |
| `loot` | Key into `tables.json` → `loot`. |
| `faction` | Faction id the NPC belongs to. |
| `services` | Any of `barter` `training` `spells` `spellmaking` `enchanting` `repair` `rest` `heal` `quests` `join`. |
| `sells` | Key into `tables.json` → `shops` (needs `barter`). |
| `trains` | Skill ids taught (needs `training`). |
| `teaches` | Spell ids sold (needs `spells`). |
| `spells` | Spell ids the NPC casts in combat. |
| `skills` | Optional skill id → exact value overrides. |
| `home_radius` | Optional maximum idle distance in tiles from the NPC's placement. A value of `0` keeps the NPC at their post while idle. |
| `greet` | Opening line of dialogue. |
| `topics` | Topic → reply text. The topic string is shown as "Ask about …". |

An NPC only appears in the world if a town, dungeon, spawn table or quest places it.

## factions.json

| Field | Meaning |
|---|---|
| `id`, `name`, `desc` | Identity. |
| `skills` | Six favoured skill ids. |
| `attrs` | Two favoured attribute ids. |
| `ranks` | Rank titles, lowest first. Any number. |

Rank requirements are a formula in `engine/social.gd` (`rank_requirements`), not data.

## towns.json

Towns are stamped into local chunks at their offsets in `region.json`. The
legacy overworld uses the coordinates in `towns.json` directly.

| Field | Meaning |
|---|---|
| `id`, `name` | Identity; `name` labels the map. |
| `x`, `y` | Top-left corner on the overworld. |
| `w`, `h` | Size in tiles. |
| `walled` | Optional: ring the town with a wall. |
| `start` | Optional `[x, y]` inside the town where a new character appears. |
| `paving` | Optional surface for the settlement streets, such as `sand` for a coastal settlement. |
| `ground` | Optional uniform town surface before patches and buildings. |
| `anchor` | Optional town-relative `[x, y]` for roads on the legacy overworld. |
| `patches` | Optional terrain rectangles with town-relative `x`, `y`, `w`, `h`, `terrain`, and an optional area `name`. |
| `encounters` | Optional town-relative `[x, y, creature_id]` positions. |
| `fixtures` | Optional town-relative `[x, y, glyph, name]` furnishings. A fifth value gives the fixture an ID for an `inspect` script. |
| `buildings` | List of buildings (below). |
| `outdoor` | NPC ids placed at random in the streets. Repeat an id for several copies. |
| `posts` | Optional list of `{npc, at}` entries for NPCs with assigned outdoor positions relative to the town corner. |
| `containers` | Optional searchable features placed in town (below). |
| `districts` | Optional layouts keyed by district id. Each has its own size, buildings, and outdoor residents. |

Each building: `name`, `x`, `y` (relative to the town corner), `w`, `h`, `door`
(`n`, `s`, `e` or `w`), `npcs` (NPC ids placed inside), optional `altar: true`
and `stone: true` for stone exterior walls.
Buildings must fit inside the town and should not overlap. Building
`fixtures` use building-relative coordinates. Road links between towns and
dungeons are drawn automatically. Supported town terrain includes `grass`,
`road`, `sand`, `swamp`, `reeds`, `water`, `tree`, and `bridge`.

Each container: `name`, `x`, `y` (relative to the town corner), and `items`
(item specs). Optional `lock` and `trap` use the same values as dungeon chests.
Use `glyph` for a one-cell prop symbol and `persistent: true` to leave the
empty container on the map after its last item is taken. Searching opens a
loot menu. Items left in the container stay there across saves.
Optional `event` fires an `activate` script event with that id when searched.
Use `type: "lookout"` for a reusable feature that fires its event without
opening a container. A `hidden` feature appears after a `["reveal", event]`
command targeting its event id.

## resident_rosters.json

This optional file adds names and jobs to NPCs that use the pack's simulation
profiles. Each `residents` entry gives an NPC `id`, `name`, `job`, `town`, and
`profile`. The `source` record id is used by the content audit. A profile can
refer to a base NPC definition or to an entry in `profiles`. A profile can
provide its own stats or take a `base`
NPC and adjusts available services. Place every roster id once in its town or an
authored floor. Jobs appear in the conversation header.

Layouts can map old NPC ids to replacement roster ids in `legacy_residents`.
When loading an older `roster_version`, the game updates those actors and
fills missing roles in the existing settlement. Inventories, saved map
geometry, and actors' numeric ids carry through the upgrade.

## town_floors.json

This optional file defines authored floors linked by ordinary `<` and `>`
stairs. Each floor has a stable `interior:` id, a display `name`, the `town`
id, and a signed integer `z` relative to the street. `plan` is a rectangular
grid of `#` stone walls, `.` floors, `+` doors, and spaces for void. `landing`
is the stair tile on that floor. Interior NPC posts use `{npc, at}` entries.

The `from` object identifies the other end of the stairs. Use `building` with
`at` relative to the building's corner to link to the surface. The optional
`former_building` finds the corresponding building in older saved layouts.
Use `floor` and `at` relative to another authored floor to link two interiors.
Every link connects adjacent elevations and has a return stair. Floors save
their residents, doors, exploration, and items as independent maps.

The optional `fixtures` list uses floor-local coordinates. A floor with
`legacy_origin` also has an absolute placement for earlier saves whose
building stairs share coordinates on `overworld:upper`.

## region.json

`tiles` contains equal-width ASCII rows. Each land tile contains a 3×3 grid of
local chunks. Terrain characters are defined in `WorldGen.REGIONAL_TERRAIN`.
Legacy farmland characters (`"`) load as grassland.
`origin` gives the world coordinate of the top-left tile, so expanding an edge
does not move settlements or change visited chunk IDs. `roads` marks cheaper travel
over the underlying biome. The world map shows the biome at those cells.
`labels` sets geographic hover names at given cells.
`local_roads` is a list of paths through regional coordinates. Each path has at
least two waypoints joined by cardinal segments. The highroad follows the
center chunks between waypoints and uses the regular chunk-edge crossings.
`elevation` optionally gives a chunk an upper ledge. Each entry has `at` and
`slot` for the chunk and a local `offset` for its rectangular `ledge` plan.
Use spaces for empty sky, `.` for grass, `,` for trail, and `^` for rock.
Non-space tiles form a solid hillside at Z 0 and the usable ledge at Z +1.
Each `ramps` entry pairs a `lower` coordinate outside the footprint with an
adjacent walkable `upper` coordinate on it. Both ends of every ramp must sit
beside another ramp endpoint on their level. The plan and ramp coordinates
use the centered 56×38 authoring area. Surface chunk IDs keep their existing
format. The upper slice appends `:1` and saves its own explored tiles, objects,
and actors.
`rivers` optionally defines north-south channels across consecutive chunks.
The `start` and `end` identify the chunks, and `channel`, `width`, and optional
`end_row` use authored tile coordinates. `bridges` supplies local `rows` at a
selected chunk. River bends are continuous at chunk seams.
`towns` and `dungeons` map content ids to regional `at` coordinates and optional
zero-based `slot` coordinates within that tile. Towns use `offset` for the corner
of the building layout inside their chunk. A dungeon with `fixed_seed` uses the
same generated floor layouts across games.
An optional `entrances.json` lists closed surface markers with `name`, `at`,
and optional `slot`. These sites have a local `>` without any interior data.
Records marked `deferred` as `submerged` or `outside_grid` preserve the source
location for later placement.
Set `dungeons_open` to false in `meta.json` to close authored dungeon entries
and defer their new quests. List dungeon IDs in `open_dungeons` to make those
dungeons playable, including their lower floors and quests. Characters already
inside a closed dungeon can still go up.
Towns can list additional footprint cells in `districts`, each with a regional
`at` coordinate, `name`, and optional `slot`. Visiting any footprint cell
discovers the settlement and reveals its full footprint on the world map. Add
`layout` to select a district layout from the town definition and `offset` to
place its buildings. `upgrade: true` installs a new settlement layout in a
chunk saved before its buildings were added. Town sites can use `ground`
patches as below, with `deep` and `bridge` also available. `west_shore` extends
a patch to the western edge and spans the full interior height of the chunk.
A town with `roster_additions` can add only those actors to older populated
chunks when its roster version changes. The full roster is used for new
chunks. A district with `map_marker: false` participates in travel and discovery
without adding a gold world-map cell. `rebuild_before_roster` refreshes the
layout in saves older than that roster revision. `relocate_npcs` moves saved
actors to the specified district layout ids.
`map_locations` maps stable ids to `name`, `at`, and optional `districts` with
their own `at` and display `name`. These entries provide discoverable gold
markers and hover names for locations whose local chunks use terrain generation.
`landmarks` is an optional list of sites with `at`, optional `slot`, `name`,
and `text` for a readable trail marker. `pos` moves the marker from the chunk's
trailhead. `ground` can stamp rectangles before roads are laid. Each rectangle
has a `tile` of `water`, `reeds`, `rock`, or `sand`, a local `at`, and a
`size`. Set `extend` to `east` or `west` to carry a rectangle to the near
edge of the chunk. An `npcs` entry gives a pack NPC `id` and a local home
`pos`. Authored positions use a centered 56×38 rectangle in the local chunk.

`guides` maps an origin town to one travel service or a list of services. Each
service gives the guide's NPC id and a map of destinations to fares. `boat: true`
advertises a boat. The optional `mode` can be `guild` or `silt_strider`.
`minutes` sets the in-game journey time, with 55 minutes as the default.
`sanctuaries` maps town ids to wayshrine positions inside those
towns' chunks.

## dungeons.json

| Field | Meaning |
|---|---|
| `id`, `name` | Identity. |
| `type` | `cave`, `tomb`, `ruin` or `shrine`. Sets the layout style and default loot profile. |
| `x`, `y` | Entrance position on the overworld. |
| `levels` | Number of floors. |
| `table` | Key into `tables.json` → `spawn`. |
| `boss` | Spawn spec placed on the last floor. |
| `relic` | Item id placed in a chest on the last floor. |
| `residents` | Optional `[floor, npc_id]` placements. Each resident appears once on its assigned floor. |
| `wildlife_count` | Optional number of random encounters on each floor, in addition to assigned residents. |
| `fixed_loot` | Optional item ids placed once in the final cache outside its random loot. An id shared with `relic` appears once. |
| `loot_profile` | Optional key in `dungeon_loot.json`. Defaults to the dungeon's `type`. |
| `min_level` | Difficulty hint; scales lock strength. |

## dungeon_loot.json

The optional file defines `shapes`, `profiles`, and leveled item `lists`.
Each shape has a `glyph` and can set `secured: true` to allow random locks
and traps. A profile defines ordinary `containers` and a final `reward`
container. Each declares a `shape` and a `stock` array. A stock entry gives
the `list` id and its `count` in that container.

A list's `chance_none` is a percentage. Each `entries` row has a minimum
player `level` and either an `item` or a nested `list`. Item rows can set
`min` and `max` stack sizes. The highest eligible tier is used by default.
`all_levels: true` includes every eligible tier. `each: true` makes the stock
entry roll separately for each unit in its count. Repeated entries weight
selection. A fixed find can be put in `fixed_loot` on the dungeon definition.
Its cache is guarded and can be opened without a lockpick. The loaded map
stores the actual contents and whether the container was opened.

## quests.json

| Field | Meaning |
|---|---|
| `id` | Identity. |
| `giver` | NPC id (needs the `quests` service). An NPC offers its quests in file order. |
| `faction`, `rank` | Faction id and minimum rank index required; reward standing goes to this faction. |
| `title`, `offer`, `done` | Journal title, the giver's offer, the giver's thanks. |
| `type` | `kill` (target is an NPC or creature id) or `fetch` (target is an item id, taken on completion). |
| `target` | See `type`. |
| `dungeon` | Dungeon id, shown in the journal as a pointer. |
| `gold`, `rep` | Reward gold and faction standing. |
| `items` | Optional reward item ids. |

## dialogue.json (optional)

Topic-based conversation. A list of topics, kept in file order. If the file is
absent, NPCs use only their `greet` and `topics` fields from `npcs.json`.

```json
{"id": "t_ferry", "name": "the ferry", "entries": [
  {"if": [{"journal": "q_ferry", "op": ">=", "v": 100}], "text": "She runs again, thanks to you."},
  {"if": [{"choice": 1}], "text": "Bring me six planks.", "result": [["journal", "q_ferry", 10]]},
  {"faction": "boatmen", "text": "Will you help mend her?",
   "result": [["choice", [["I will.", 1], ["Not today.", 2]]]]},
  {"text": "Ask one of the boatmen."}
]}
```

| Topic field | Meaning |
|---|---|
| `id` | Identity. |
| `name` | Text shown as "Ask about …". When this name appears in something an NPC says, the topic becomes known to the player. |
| `type` | `topic` (default) or `greeting`. Greeting topics supply an NPC's opening line. |
| `always` | Optional: the topic is offered without having been heard first. |
| `entries` | Ordered list. **The first entry whose filters and conditions all pass is spoken.** Put specific entries above general ones. |

A topic is offered by an NPC only if the player knows it and at least one entry matches.

| Entry field | Meaning |
|---|---|
| `text` | What is said. Placeholders: `%PCName`, `%PCRace`, `%PCClass`, `%PCRank`, `%Name`, `%Class`, `%Faction`, `%Cell`. |
| `npc`, `race`, `cls`, `faction` | Speaker must have this NPC id / race / class / faction. |
| `cell` | Speaker must be in a map or labelled area whose name starts with this, or in the town with this id. |
| `sex`, `rank` | Speaker must have this `sex` (the NPC's optional `sex` field) / at least this `rank` (the NPC's optional `rank` field). |
| `pc_race`, `pc_sex`, `pc_cls` | Player must be of this race id / sex / class name. |
| `pc_faction`, `pc_rank` | Player must belong to the faction, at this rank index or higher. |
| `disp` | Minimum disposition. |
| `if` | List of conditions (below); all must pass. |
| `result` | List of result commands (below), run after the text is spoken. |

Conditions are objects with one subject key, plus `op` (`=`, `!=`, `>`, `>=`,
`<`, `<=`; default `>=`) and `v` (default 1):

| Condition | Tests |
|---|---|
| `{"journal": quest}` | The quest's current stage. |
| `{"item": item id}` | How many the player carries. |
| `{"dead": npc or creature id}` | How many the player has killed. |
| `{"global": name}` | A named number set by `set` / `add`. |
| `{"pc": key}` | `level`, `gold`, `bounty`, `reputation`, `diseased`, `health_pct`, an attribute id, a skill id, `rank:<faction>` (-1 if not a member) or `rep:<faction>`. |
| `{"roll": op, "v": n}` | A d100 roll compared with `n`. |
| `{"not": kind, "v": id}` | Speaker is *not* this `npc`, `race`, `cls`, `faction` or `cell`. |
| `{"choice": n}` | The player just picked choice `n`. An answer to a choice is only ever taken from an entry with this condition. |
| `{"npc": key}` | A fact about the speaker: `level`, `rank`, `disp`, `gold`, `health_pct`, `hostile`, `ally`, `talked`, `sex:<value>`, an attribute id or a skill id. |
| `{"talked": n}` | How many conversations the player has opened with the speaker before this one. |
| `{"same": kind}` | 1 if the speaker and player share `race`, `sex`, `faction` or `cls`, else 0. |
| `{"local": name}` | A local variable on the speaker, or on the actor named by `"of"`. |
| `{"timer": name}` | 1 while the named timer is running. |
| `{"script": id}` | 1 while the script is enabled. |
| `{"alive": id}` | How many living actors with this id exist on visited maps. |
| `{"distance": id}` | Tiles from the player to the nearest such actor on the current map (default `op` is `<=`). |
| `{"world": key}` | `hour` (0-23), `day`, `night` (1 or 0) or `minutes`. |
| `{"pc_cell": name}` | 1 if the player is in the map, area or town. |

Extra `pc` keys: `race:<id>`, `sex:<value>`, `spell:<id>`, `equipped:<item id>`, `sneaking`, `factions`.

Result commands are arrays:

| Command | Effect |
|---|---|
| `["journal", quest, stage]` | Write a journal stage. |
| `["give", item, n]`, `["take", item, n]` | Add or remove items. |
| `["transfer", item, n]` | Move an item from the speaker's inventory to the player. |
| `["gold", n]` | Give (or, if negative, take) gold. |
| `["disp", n]` | Change the speaker's disposition. |
| `["reputation", n]`, `["faction_rep", faction, n]` | Change fame or faction standing. |
| `["join", faction]`, `["promote", faction]` | Join a faction; raise rank by one. |
| `["topic", id]` | Make a topic known. |
| `["set", name, v]`, `["add", name, v]` | Set or adjust a global number. |
| `["spell", id]`, `["skill", id, n]` | Teach a spell; raise a skill. |
| `["msg", text]` | Show a message in the log. |
| `["choice", [[label, n], ...]]` | Offer answers. Picking one asks the same topic again with that choice. |
| `["goodbye"]` | End the conversation. |
| `["hostile"]` | The speaker attacks. |

World commands, usable in dialogue results and in scripts. A *place* is `"player"`,
`"here"` (the speaker or the actor the event concerns), `"actor:<id>"`, `"town:<id>"`
or `[map id, x, y]`. Dungeon map ids are `<dungeon id>:<depth>`.

| Command | Effect |
|---|---|
| `["spawn", id, place, n]` | Create creatures or NPCs near a place. |
| `["disable", id]`, `["enable", id]` | Take every actor with this id out of the world, or put them back. |
| `["move", id, place]` | Move actors to a place, on any map. |
| `["kill", id]`, `["damage", id, n]`, `["heal", id, n]` | Kill, hurt or heal actors (`"player"` is allowed for the last two). |
| `["side", id, side]` | Make actors `hostile`, `neutral` or `ally`. |
| `["teleport", place]` or `["teleport", map, x, y]` | Move the player. |
| `["place", item, n, place]` | Put items on the ground. |
| `["lock", place, level]`, `["unlock", place]` | Lock or unlock the door or chest at a place. |
| `["local", name, v]`, `["local_add", name, v]` | Set or adjust a local variable on the speaker, or on the actor given as a fourth argument. |
| `["timer", name, hours]`, `["timer_stop", name]` | Start or cancel a named timer. |
| `["start", script]`, `["stop", script]` | Enable or disable a script. Starting one lets it fire again. |
| `["greet", id]` | The actor opens a conversation with the player. |
| `["bounty", n]`, `["forget_spell", id]`, `["expel", faction]` | Adjust the bounty, remove a spell, remove faction membership. |
| `["if", [conditions], [results], [else results]]` | Run one list of commands or the other. |

Other topic types are spoken automatically rather than asked about:

| `type` | Spoken when |
|---|---|
| `refusal` | The player asks for a service. If an entry matches, its text is spoken and the service is withheld. An entry's optional `service` (`barter`, `training`, `spells`, `spellmaking`, `enchanting`, `repair`) limits it to one service. |
| `admire_success`, `admire_fail`, `intimidate_success`, `intimidate_fail`, `taunt_success`, `taunt_fail`, `bribe_success`, `bribe_fail` | A persuasion attempt ends that way. |

## scripts.json (optional)

Rules that react to events outside conversation. A list, checked in file order:

```json
{"id": "s_wolf_dead", "on": "kill", "target": "grey_wolf",
 "if": [{"journal": "q_wolf", "op": "=", "v": 10}],
 "result": [["journal", "q_wolf", 20]]}
```

| Field | Meaning |
|---|---|
| `id` | Identity. |
| `on` | The event (below). |
| `target` | The id the event must concern. Omit to react to any. |
| `stage` | For `journal`: the stage that must have been written. |
| `if` | Conditions, as in dialogue. Speaker conditions test the actor the event concerns. |
| `result` | Result commands, as in dialogue. |
| `repeat` | `true` to fire every time. Default: once (`tick` scripts repeat by default). |
| `every` | For `tick`: seconds between runs (default 1). |
| `enabled` | `false` to stay dormant until a `start` command. |

| Event | Fires when | `target` is |
|---|---|---|
| `start` | A new game begins. | - |
| `kill` | An actor dies. | Creature or NPC id. |
| `pickup` | The player picks up or loots an item. | Item id. |
| `use` | The player uses an item. | Item id. |
| `activate` | The player searches or activates a named world feature. | Feature event id. |
| `enter` | The player enters a map, named area or town. | Start of the map id, map name or area name, or a town id. |
| `journal` | A journal stage is written for the first time. | Quest id. |
| `talk` | The player opens a conversation. | NPC id. |
| `inspect` | The player presses Enter while standing on a fixture with an ID. | Fixture id. |
| `attacked` | The player or an ally attacks an actor. | Creature or NPC id. |
| `timer` | A named timer runs out. | Timer name. |
| `tick` | Once per simulated second, while enabled. | - |

## journal.json (optional)

Quests tracked through dialogue. A list:

```json
{"id": "q_ferry", "name": "Mending the Ferry", "entries": [
  {"index": 10, "text": "I agreed to bring six planks to the boatmen."},
  {"index": 100, "text": "The ferry is repaired.", "finished": true}
]}
```

| Field | Meaning |
|---|---|
| `id`, `name` | Identity and the heading shown in the journal. |
| `entries` | Stages: `index` (integer), `text`, optional `finished` (marks the quest complete). |

A quest's stage only moves forward, and each stage is written to the journal
once. `quests.json` tasks (kill and fetch) still work alongside these.

## spells.json

| Field | Meaning |
|---|---|
| `id`, `name` | Identity. |
| `effects` | Effect entries. |
| `cost` | Optional. If absent, magicka cost is computed from the effects. |
| `power` | `true` = free, always succeeds, once per day. |

The school is taken from the costliest effect.

## effects.json

Magic effect definitions. **Effects are bound to engine behaviour by id**, so
rename them through `name` only and do not add new ids expecting them to work.

| Field | Meaning |
|---|---|
| `id`, `name` | Identity. |
| `school` | Skill id of the governing school. |
| `cost` | Base cost used in spell cost and pricing. |
| `kind` | `tick` (changes a stat each second), `mod` (passive modifier), `special` (custom code). |
| `stat`, `sign` | For `tick`: `hp`, `mp` or `fp`, and `1` or `-1`. |
| `arg` | `attr` or `skill` when the effect needs one named. |
| `no_mag`, `no_dur` | The effect has no magnitude / no duration. |
| `resist` | Resistance that reduces it (`fire`, `frost`, `shock`, `poison`, `magicka`). |
| `harmful` | Hostile effect (shown in red, provokes the target). |
| `mind` | Mind-affecting. |
| `absorb` | Transfers the amount to the caster. |
| `fx` | Colour of the bolt or burst. |

## tables.json

One object with the following tables.

| Table | Shape | Used for |
|---|---|---|
| `loot` | key → list of `[item id, percent chance, min, max]` | Drops; keys are named by `loot` on creatures and NPCs. |
| `chest` | dungeon type → list of the same rows | Chest contents. Needs `cave`, `tomb`, `ruin`, `shrine`. |
| `spawn` | key → list of `[spawn spec, minimum floor]` | Dungeon inhabitants; keys are named by `table` on dungeons. Floor 0 = anywhere. |
| `wild` | biome → list of creature ids | Overworld wildlife. Biomes: `sand`, `swamp`, `grass`, `ash`. |
| `flora` | biome → list of ingredient ids | Plants to pick. Biomes as above, plus `cave`. |
| `plants` | ingredient id → style | Optional plant on a local chunk. Give it a CP437 `glyph`, a hex `color`, and an optional `name` for the plant if it differs from the ingredient. |
| `shops` | key → list of item specs | Merchant stock; keys are named by `sells` on NPCs. |
| `diseases` | id → `{name, effects}` | Diseases; ids are named by `disease` on creatures. |

An optional `outdoor_flora.json` takes precedence over the biome `flora` table
on newly generated regional chunks. Each entry has `at: [x, y]` in world-map
coordinates and a `plants` dictionary with a positive abundance count for each
styled ingredient. World cells absent from the file have no outdoor harvest
placements. A plant style can set `water` to use shallow water or `rare` to keep
its abundance low. The local Collectibles key uses the same styles.

## Ids the engine depends on

These are referenced from code. Rename their `name`, keep their `id`.

- **Items:** `gold`, `gold_trinket` (fallback for an unknown item id),
  `writ_of_release` (given to every new character), and the custom-class starting
  gear `iron_dagger`, `iron_shortsword`, `iron_longsword`, `hand_axe`,
  `iron_mace`, `iron_spear`, `shortbow`, `arrow_iron`, `leather_cuirass`.
- **Spells:** `trap_fire`, `trap_frost`, `trap_poison`, `trap_drain`.
- **Effects:** every id in `effects.json`.
- **Dungeon types:** `cave`, `tomb`, `ruin`, `shrine`.
- **Biomes:** `sand`, `swamp`, `grass`, `ash`.
- **Tests:** `tests/run_tests.gd` uses several race, class, birthsign, item and
  spell ids. If you change those ids the tests need the same change.

## Where the rest lives

- Skill names, governing attributes and use gains: `rules/skills.json`.
- Every numeric rule constant: `rules/constants.json`.
- Formulas: `engine/rules.gd`.
- The pack folder path: `DB.load_pack` in `engine/db.gd`.
- Fixed interface wording (menus, prompts, a few stock NPC lines such as the
  innkeeper's reply): `ui/main.gd` and `engine/social.gd`.
