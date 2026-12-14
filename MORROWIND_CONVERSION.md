# Morrowind conversion

Roguewind uses the Bitter Coast, Ascadian Isles, and West Gash in a compressed,
procedural overworld. The TES3 master was read locally on December 10, 2026.
Its version 1.2 header declares 48,295 records following the header, and the
extractor indexed all 48,296 records across 42 record types.

## Reproduce the audit

From the repository root:

```sh
python3 tools/extract_morrowind_esm.py
python3 tools/audit_morrowind.py
python3 tools/validate_content.py
```

The source is `Morrowind Data Files/Morrowind.esm` (SHA-256
`5c3c8c2cbd20e25901b59b3ece33d36b7ef0e3d60ad8d11828bcc61a5ead1647`).
`.morrowind-reference/index.json` is the local source catalogue.
`.morrowind-reference/mapping-audit.json` names the exact master record type,
ID, and display name for each mapped Roguewind entry. The audit verified 408
ESM-backed mappings and identified 46 original Roguewind entries. The
[checked-in mapping choices](tools/morrowind_mapping_choices.json) resolve
duplicate names, record paired items, and explain original substitutions.
The audit also checks NPC races, faction ranks, skill-book skills, and spell,
disease, potion, scroll, and enchanted-item effects.

The source directory and extracted data are excluded from Git and the Godot
export. The shipped game reads its existing JSON pack. After editing
`tools/gen_world.py`, regenerate its six files from `content/saltreach/` with
`python3 ../../tools/gen_world.py`.

## Characters and factions

Saltborn, Fenwalker, Hollin, Varnic, Gravelborn, Cindermarked, Wyrdling, and
Dalesman map to Redguard, Argonian, Wood Elf, High Elf, Nord, Dark Elf,
Khajiit, and Imperial. Each display name is also the `RACE` ID. Reaver, Marsh
Warden, Cutpurse, Factor, Kiln Mage, Gravespeaker, and Wayfarer map to
`CLAS` IDs `Warrior`, `Scout`, `Thief`, `Agent`, `Battlemage`,
`Sorcerer`, and `Healer`.

### Playable class roster

All 21 records flagged playable in the master are available in character
creation. The 14 additions use the source names as their `CLAS` IDs.
They are Mage, Barbarian, Crusader, Knight, Archer, Rogue, Assassin,
Acrobat, Monk, Pilgrim, Bard, Witchhunter, Spellsword, and Nightblade.
Each new preset uses the catalogue's specialization, favored attributes,
and five major and five minor skills.

Starting gear is tailored to Roguewind. The Archer and Witchhunter begin
with bows and arrows, the Mage carries a dagger and alchemy supplies, and
the Monk starts unarmed. Magic schools in a class's skill lists grant the
usual Roguewind starter spells. Acrobatics appears on the source skill lists
for Barbarian, Assassin, Acrobat, Monk, and Bard. Roguewind trains it through
its jump action.

The seven existing presets keep their Roguewind skill profiles and starting
loadouts. The additions use new IDs and the same version 1 save format,
which stores the character's class name and selected skills and attributes.
Custom class creation is still available on the class menu.

The Breton and Orc use the `RACE` IDs `Breton` and `Orc`. Their skill
bonuses follow the master. Roguewind uses one attribute spread per race.
These spreads average the two source variants, rounding the Orc's Willpower
up and Personality down to keep the same 310-point total as the other races.

| Former sign | Current sign | `BSGN` ID |
|---|---|---|
| The Lantern | The Mage | `Fay` |
| The Hollow Moon | The Apprentice | `Elfborn` |
| The Anvil | The Lady | `Lady's Favor` |
| The Heron | The Shadow | `Moonshadow Sign` |
| The Gull | The Thief | `Hara` |
| The Root | The Ritual | `Blessed Touch Sign` |
| The Knot | The Tower | `Beggar's Nose` |
| The Scale | The Lover | `Mooncalf` |
| The Ember Star | The Warrior | `Warwyrd` |
| The Veil | The Steed | `Charioteer` |
| Newly playable | The Atronach | `Wombburned` |
| Newly playable | The Lord | `Trollkin` |
| Newly playable | The Serpent | `Star-Cursed` |

| Former faction | Current faction | `FACT` ID |
|---|---|---|
| Reach Wardens | Imperial Legion | `Imperial Legion` |
| Iron Covenant | Fighters Guild | `Fighters Guild` |
| The Quiet Hand | Thieves Guild | `Thieves Guild` |
| Lanternwrights | Mages Guild | `Mages Guild` |
| Shrine of the Tide Mother | Temple | `Temple` |
| House Morvane | Great House Hlaalu | `Hlaalu` |

Great House Hlaalu's rank 8 is Councilman. Sellus Gravius and Sugar-Lips
Habasi are `NPC_` records `chargen captain` and `habasi`. Wayn (`wayn`)
is a Redguard. Ganciele Douar (`chargen door guard`) serves at Census and
Excise. Mad Jorrik's slot now uses the original Addamasartus Smuggler Chief,
whose encounter, equipment, and quest role come from Roguewind. Canonical
named NPCs can occupy different buildings or retain Roguewind's service roles
on the compressed map.

## Creatures and locations

| Former creature | Current creature | `CREA` ID |
|---|---|---|
| Mud rat | Rat | `Rat` |
| Shore crab | Mudcrab | `mudcrab` |
| Marsh hopper | Scrib | `scrib` |
| Bog strider | Kwama Forager | `kwama forager` |
| Marsh hound | Nix-Hound | `nix-hound` |
| Reed stalker | Alit | `alit` |
| Ash boar | Kagouti | `kagouti` |
| Marsh wisp | Ancestor Ghost | `ancestor_ghost` |
| Bone thrall | Skeleton | `skeleton` |
| Barrow guard | Greater Bonewalker | `Bonewalker_Greater` |
| Pale shade | Bonelord | `bonelord` |
| Brass scuttler | Centurion Spider | `centurion_spider` |
| Brass sentinel | Centurion Sphere | `centurion_sphere` |
| Kesh Warden-Engine | Steam Centurion | `centurion_steam` |
| Ember imp | Flame Atronach | `atronach_flame` |
| Hollow knight | Dremora | `dremora` |
| Hollow seer | Daedroth | `daedroth` |
| Herald of the Hollow King | Golden Saint | `golden saint` |

Ancestral Guardian Othrelas is an original tomb guardian. The Steam Guardian
(`centurion_Mudan_unique`) is a separate Mudan creature.

| Former site | Current site | Source cell |
|---|---|---|
| Gull's Rest | Seyda Neen | Exterior grids `-2,-9` and `-2,-10` |
| Harrowmead | Pelagiad | Exterior grids `0,-7` and `0,-8` |
| Caldwick | Balmora | Four exterior grids, including `-3,-3` |
| Wreckers' Grotto | Addamasartus | `Addamasartus` |
| Sedge Barrow | Andrano Ancestral Tomb | `Andrano Ancestral Tomb` |
| Cinderhill Den | Dry Reed Cave | Original beast den. Ulummusa houses a different encounter |
| Undervault Kesh | Arkngthand | Six named interiors, including `Arkngthand, Hall of Centrifuge` |
| Thornmound | Samarys Ancestral Tomb | `Samarys Ancestral Tomb` |
| Shrine of the Hollow King | Ashurnibibi | Exterior grid `-7,-4` and `Ashurnibibi, Shrine` |

### Seyda Neen settlement

The verified master names thirteen interiors in Seyda Neen. All thirteen
have walk-in ground floors on the overworld, with original footprints,
routes, and furnishings.

- Civic and commercial buildings include the Census and Excise Office,
  Census and Excise Warehouse, Arrille's Tradehouse, and the Lighthouse.
- The homes are Draren Thiralas' House, Eldafire's House, Fargoth's House,
  Terurise Girvayne's House, and Vodunius Nuccius' House.
- The shacks are Erene Llenim's Shack, Fine-Mouth's Shack, Foryn Gilnith's
  Shack, and Indrele Rathryon's Shack.

New characters arrive at Customs Landing. Market Lane connects the landing
to the homes, tradehouse, and inland routes. The adjacent mudflats, Reedbank,
Saltwood Verge, North Causeway, and Strider Landing distinguish coast,
marsh, and routes out of town. The departure board is a landmark for later
transport work. A customs watch patrols near the landing.

The tradehouse loft and lighthouse lantern floor share an upper map layer.
Paired stairs connect each landing to its ground-floor coordinates. The
tradehouse keeps trading, alchemy, and training downstairs and rents beds
upstairs. Its existing NPC IDs and the fisher's errand keep their roles.

The outer habitats include mudcrabs and scribs, plus two original early
enemies. The Reed Skitter is quick and sometimes poisons. The Saltback
Beetle is slower, armored, and fire-resistant, and can drop a shell used
in alchemy. New games generate the expanded settlement. Earlier saves
continue using their serialized map.

### The Reedbank Account

Examining the collector's body in Reedbank starts an investigation and
records the first lead in the journal. The trail runs through the Census and
Excise Office, the collector's widow in the tradehouse loft, and the
warehouse. Roguewind uses original characters, evidence, and dialogue for
the case. The player can arrange a surrender or let the suspect go. Customs
can also file a report if a fight interrupts the investigation or the
suspect dies. The clerk can supply an alternate lead if the widow has died.

New games place the body and witnesses on the existing settlement map.
Saves made during the investigation preserve evidence, journal entries, and
the player's decisions.

## Items, spells, and rules

- The Kesh resonator is the **Dwemer puzzle box** (`MISC:misc_dwrv_ark_cube00`).
  The old brass core maps to **Dwemer Tube** (`MISC:misc_dwrv_artifact60`).
  The release document is **Release Identification** (`BOOK:chargen statssheet`).
- Skill books now match their source skills. For example, The Level Edge's
  slot uses **Words and Philosophy** (`BOOK:BookSkill_Long Blade1`).
  Paired armor keeps one equipment slot and cites both source pieces.
- The shadow potion uses **Standard Potion of Shadow** (`ALCH:p_chameleon_s`),
  whose effect is Chameleon. **Soul Trap** (`SPEL:soul trap`), **Night-Eye**
  (`SPEL:night-eye`), and **Detect Creature** (`SPEL:detect_creature`) have
  numbered effects 58, 43, and 64. The master labels those effects Soultrap,
  Night Eye, and Detect Animal.
- **Swamp Fever** (`SPEL:swamp fever`) drains Strength and Endurance. Bitter
  Coast Mange remains an original disease because Roguewind drains Personality
  and Agility. Gravebrand and Redguard Second Wind keep their existing effects
  under original names.
- The ESM audit updates Wayn's race, which affects his derived NPC attributes.
  The earlier conversion also changed the Nord's resistance to Frost 50%,
  Ancestor Guardian to Sanctuary 50 for 60 seconds, and the Steed to Speed 25.
  Item damage, prices, encounter levels, and quest rewards still use Roguewind's
  values. Ingredient effects retain Roguewind's recipe balance. Race,
  birthsign, creature, and spell magnitudes are adaptations where needed.
  Internal save IDs, the scheduler, and Acrobatics behavior are preserved.

### Playable race and birthsign adaptations

| Choice | Source ability or spell IDs | Roguewind rules |
|---|---|---|
| Breton | `magicka mult bonus_5`, `resist magicka_50`, `dragon skin` | +0.5 × Intelligence as Magicka and Resist Magicka 50%. Dragon Skin grants Shield 35 for 45 seconds once per day. |
| Orc | `resist magicka_25`, `orc_beserk` | Resist Magicka 25%. Berserk lasts 30 seconds once per day, raising maximum Health by 20, maximum Fatigue by 50, and Attack by 30. Its nominal Agility penalty is 20, reduced to 15 by the Orc's resistance under Roguewind's magic rules. The temporary increases raise the caps. |
| The Atronach | `wombburn` | +2 × Intelligence as Magicka, Spell Absorption 50%, and Stunted Magicka. A hostile spell delivered by another caster rolls once per recipient for absorption. A successful roll cancels the hit and restores the spell's spent Magicka up to the recipient's cap. Powers cost zero to absorb. Potions and shrines still restore Magicka. Rest, including inn beds, restores Health and Fatigue. Absorption applies to cast spells. Traps, scrolls, and weapon enchantments use their existing resolution. |
| The Lord | `blood of the north`, `trollkin ability` | Weakness to Fire 50%. Blood of the North is a repeatable Restoration spell. It costs 10 Magicka and heals 3 Health per second for 12 seconds. |
| The Serpent | `star-curse` | Star-Curse is a repeatable spell costing 5 Magicka. It poisons an adjacent target for 3 damage per second and deals 1 point of Damage Health per second to the caster for 8 seconds, subject to the usual resistances. |

These five choices append new IDs. Existing choices, spells, and saved
character IDs keep their original IDs. The serialization format is still
version 1. New spells, passive effects, and daily cooldowns use the existing
spell, effect, and power fields.

## Data for future implementation

The catalogue includes records regardless of whether Roguewind uses them. For
example, the other Great Houses, unimplemented creatures, and additional
enchantments are available by ID. It includes all 10 races, 13
birthsigns, 77 classes, 22 factions, 260 creatures, 2,675 NPCs, 2,538 cells, 990
spells, 137 magic effects, and 708 enchantments. Actor records include levels,
inventories and cell memberships. Spell and enchantment entries include
numeric effect details, while item and leveled-list data include record
relationships. Dialogue topics and journal entry IDs are indexed, along with
their record metadata. Books, dialogue prose, scripts, art, audio, and cell
layouts remain in the source files. The index covers the base master.

## Verification

- The master header count matched the extracted count. Every numeric magic
  effect has a source label.
- The mapping audit verified all 21 playable source classes and all 13
  Seyda Neen buildings. The content cross-reference validator passed.
- The Godot engine suite passed all 533 checks, including settlement
  reachability across four seeds, saving during the investigation, and
  resolving the case through surrender, mercy, or violence.
- A version 1 save written by the pre-conversion checkout loaded in the
  updated game. Its equipment, Health, gold, and cooldown were preserved,
  and the existing birthsign still recovered Magicka through rest.
- The headless UI smoke test created an Orc Nightblade born under The
  Atronach, climbed to the tradehouse loft and back, and reported the
  Reedbank death to Customs after examining the body and reading the journal.
