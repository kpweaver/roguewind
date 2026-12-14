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
abilities, on-hit effects and diseases:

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
| `weapon` | `skill`; `chop`, `slash`, `thrust` as `[min, max]`; `speed`; `reach`; `health` (durability). Optional `two_handed`, `ranged` (bows), `bound` (conjured, vanishes). |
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

Towns are stamped onto the generated overworld (144 × 90 tiles).

| Field | Meaning |
|---|---|
| `id`, `name` | Identity; `name` labels the map. |
| `x`, `y` | Top-left corner on the overworld. |
| `w`, `h` | Size in tiles. |
| `walled` | Optional: ring the town with a wall. |
| `start` | Optional `[x, y]` inside the town where a new character appears. |
| `anchor` | Optional `[x, y]` for routes connecting this town with the overworld. Defaults to its center. |
| `ground` | Optional terrain for the town rectangle. The default is mixed road and grass. |
| `patches` | Optional ordered terrain rectangles with town-relative `x`, `y`, `w`, `h`, `terrain`, and an optional area `name`. They are painted before buildings. |
| `buildings` | List of buildings (below). |
| `outdoor` | NPC ids placed at random in the streets. Repeat an id for several copies. |
| `residents` | Optional town-relative `[x, y, npc_id]` placements. |
| `encounters` | Optional town-relative `[x, y, creature_id]` placements for surrounding terrain. |
| `fixtures` | Optional town-relative `[x, y, glyph, name]` markers that players can inspect. Add an ID as a fifth value to target a marker in an `inspect` script. |

Each building: `name`, `x`, `y` (relative to the town corner), `w`, `h`, `door`
(`n`, `s`, `e` or `w`), `npcs` (NPC ids placed inside), optional `altar: true`.
Buildings must fit inside the town and should not overlap. Roads between towns
and to dungeons are drawn automatically.

Town terrain values are `grass`, `road`, `sand`, `swamp`, `reeds`,
`water`, `tree`, and `bridge`. Build `fixtures` inside rooms with
coordinates relative to the building. An optional building `upper` object
has a `name`, an interior `stairs: [x, y]` offset, and optional `npcs`
and `fixtures`. Its footprint sits directly above the ground floor. All
upper stories share `overworld:upper`, and their paired stairs use the same
world coordinates.

Terrain outside the authored town rectangles is seeded in `engine/worldgen.gd`.

## dungeons.json

| Field | Meaning |
|---|---|
| `id`, `name` | Identity. |
| `type` | `cave`, `tomb`, `ruin` or `shrine`. Sets the layout style and the chest table. |
| `x`, `y` | Entrance position on the overworld. |
| `levels` | Number of floors. |
| `table` | Key into `tables.json` → `spawn`. |
| `boss` | Spawn spec placed on the last floor. |
| `relic` | Item id placed in a chest on the last floor. |
| `min_level` | Difficulty hint; scales lock strength. |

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

One object with seven tables.

| Table | Shape | Used for |
|---|---|---|
| `loot` | key → list of `[item id, percent chance, min, max]` | Drops; keys are named by `loot` on creatures and NPCs. |
| `chest` | dungeon type → list of the same rows | Chest contents. Needs `cave`, `tomb`, `ruin`, `shrine`. |
| `spawn` | key → list of `[spawn spec, minimum floor]` | Dungeon inhabitants; keys are named by `table` on dungeons. Floor 0 = anywhere. |
| `wild` | biome → list of creature ids | Overworld wildlife. Biomes: `sand`, `swamp`, `grass`, `ash`. |
| `flora` | biome → list of ingredient ids | Plants to pick. Biomes as above, plus `cave`. |
| `shops` | key → list of item specs | Merchant stock; keys are named by `sells` on NPCs. |
| `diseases` | id → `{name, effects}` | Diseases; ids are named by `disease` on creatures. |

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
