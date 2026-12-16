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
ID, and display name for each mapped Roguewind entry. The audit verified 431
ESM-backed mappings and identified 36 original Roguewind entries. The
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

### Seyda Neen

The compressed settlement now includes all 13 named vanilla interiors: the
Census and Excise Office and Warehouse, Arrille's Tradehouse, the Lighthouse,
and the nine named houses and shacks. Its roster contains every named resident
and official placed in those cells or the Seyda Neen exterior: Adraria
Vandacia, Albecius Colollius, Arrille, Darvame Hleran, Draren Thiralas,
Eldafire, Elone, Erene Llenim, Fargoth, Fine-Mouth, Foryn Gilnith, Ganciele
Douar, Hrisskar Flat-Foot, Indrele Rathryon, Raflod the Braggart, Sellus
Gravius, Socucius Ergalla, Tandram Andalen, Teleri Helvi, Teruise Girvayne,
Thavere Vedrano, Tolvise Othralen, and Vodunius Nuccius. The three chargen
guards and the warehouse/exterior Imperial Guard retain the source display name
**Guard**.

**Death of a Taxman** uses the master records for journal stages 10–100 and the
source topic responses for Socucius, Thavere, Foryn, the Census and Excise
staff, and Seyda Neen residents. Searching Processus Vitellius's corpse yields
the **Tax Record** (`BOOK:bk_seydaneentaxrecord`) and 200 gold. The honest,
dishonest, spent-money, spare-Foryn, execute-Foryn, and optional ring-return
paths are represented. Foryn carries **Processus Vitellius' Ring**
(`CLOT:exquisite_ring_processus`); Thavere exchanges it for two Quality Restore
Health potions, and Socucius pays 500 gold when Foryn is brought to justice.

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
| Cinderhill Den | Cave | Original beast den. Ulummusa houses a different encounter |
| Undervault Kesh | Arkngthand | Six named interiors, including `Arkngthand, Hall of Centrifuge` |
| Thornmound | Samarys Ancestral Tomb | `Samarys Ancestral Tomb` |
| Shrine of the Hollow King | Ashurnibibi | Exterior grid `-7,-4` and `Ashurnibibi, Shrine` |

### The Reedbank Account

Seyda Neen's regional layout includes the branch's furnishings, posted
directions, and Bitter Coast encounters. The Customs Landing, Reedbank,
Lighthouse Mudflats, Market Lane, North Causeway, Saltwood Verge, and
Strider Landing are marked on the local map. The tradehouse loft and
lighthouse lantern floor use the same town-floor stairs as Pelagiad.
Reed Skitter and Saltback Beetle behavior uses the shared scheduler.

Examining Maren Varro's body in Reedbank starts a separate investigation.
The trail runs through Customs, the collector's widow in the tradehouse
loft, and the warehouse. Surrender, mercy, and violent outcomes remain
available. Examining a fixture or using the stairs spends the named
interaction cost. Saves made on the branch's older shared upper map can
still use its original stairs.

### Pelagiad and the coastal settlements

Pelagiad has an original fortified town layout and a smaller residential
chunk to its south. Fort Pelagiad, the Guard Tower, and the Halfway Tavern
take their names from interior records associated with exterior grid `0,-7`.
The town retains Roguewind's local shops, services, and quest contacts.

Hla Oad and Gnaar Mok use their established world-map cells, corresponding
to exterior grids `-6,-5` and `-8,3`. Their original harbor layouts use the
verified names Fatleg's Drop Off, Druegh-jigger's Rest, and Arenim Manor.
Baleni Salavel and Valveli Arelas provide the connection between Hla Oad and
Gnaar Mok, with a fixed fare and four hours of in-game travel each way.

Saved wilderness chunks at the two harbors and Pelagiad's southern district
receive their settlement layout when loaded. Pelagiad's main chunk uses the
new town plan when first generated, and earlier saves keep the main chunk
they already explored.

#### Base-game resident audit

The roster comes from placed `NPC_` references in the named exterior cells
and town-prefixed interiors in `Morrowind.esm`. Count shared guard definitions
once per town. Shop and repair services come from the actors' `AIDT` flags,
ferry destinations from `DODT` entries matched to named exterior cells, and
Drelasa Ramothran's bed service from her `Beds` dialogue entry. Roguewind uses
the verified names and concise job labels with its own simulation profiles and
settlement layouts. Older saves upgrade their existing service NPCs and gain
the rest of the roster in their cached settlements.

| Town | Placement | Residents |
|---|---|---|
| Pelagiad | Exterior | Dralas Gilu, Farusea Salas, Guard, Imperial Archer, Kunthar |
| Pelagiad | Halfway Tavern | Ahnassi, Drelasa Ramothran, Hrordis, Ladia Flarugrius, Nelos Onmar, Samia, Yakum Hairshashishi |
| Pelagiad | Fort Pelagiad | Angoril, Guard Captain, Shadbak gra-Burbug, Ygfa |
| Pelagiad | Guard Tower and North Wall | Guard |
| Pelagiad | South Wall | Guard, Morbash gro-Shagdub, New-Shoes Bragor |
| Pelagiad | Trader and armorer | Mebestian Ence, Uulernil, Guard |
| Pelagiad | Private houses | Adanja, Erval, Madres Navur, Murberius Harmevus |
| Hla Oad | Exterior | Baleni Salavel, Dreamer, Fadile Balvel, Glonagoth, Hlaalu Guard, Pallia Ceno, Relien Rirne |
| Hla Oad | Fatleg's Drop Off | Dalam Gavyn, Falvis Tunel, Llemisa Marys, Perien Aurelie, Ra'Zhid, Rabinna, Relam Arinith, Trasteve |
| Hla Oad | Private houses | Hrondar Highlander at Fadila Balvel's House, Murudius Flaeus, Okur, Shurkul gro-Sharga |
| Gnaar Mok | Exterior | Andilo Thelas, Anglalos, Caryarel, Dreamer, Hlaalu Guard, Nadene Rotheran, Valveli Arelas |
| Gnaar Mok | Arenim Manor | Almse Arenim, Drarus Berano, Dridas Salvani |
| Gnaar Mok | Druegh-jigger's Rest | Balan, Hinald, Wadarkhu |
| Gnaar Mok | Nadene Rotheran's Shack | Anas Ulven, Daren Adryn, Selvura Andrano, Sodrara Andalas |
| Gnaar Mok | Other shacks | Jerian Dolbanitte, Mush-Mere, Rostlogi |

Pelagiad has 24 distinct NPC records. **Mebestian Ence** is the trader. His
shop's cell spells his first name **Mebestien**. **Uulernil** and **Shadbak
gra-Burbug** trade in equipment and offer repairs. **Drelasa Ramothran** runs
the tavern and rents beds. **Ladia Flarugrius** trades in books and **Ygfa**
sells ingredients, potions, and spells at the fort. The new Roguewind
interiors have an upper floor at the tavern and a lower floor at the fort.

Hla Oad has 19 distinct NPC records. **Trasteve** and **Perien Aurelie** offer
barter at Fatleg's Drop Off. **Llemisa Marys** trades in picks and probes, and
**Dalam Gavyn** buys or sells equipment and offers repairs. **Baleni Salavel**
operates the boat to Gnaar Mok, Ebonheart, Molag Mar, and Vivec's Foreign Quarter.

Gnaar Mok has 20 distinct NPC records. **Hinald** offers barter at
Druegh-jigger's Rest. **Selvura Andrano**, **Anas Ulven**, and **Sodrara Andalas**
offer barter at Nadene Rotheran's Shack. **Valveli Arelas** operates the boat
to Hla Oad and Khuul.

### Balmora, Moonmoth Legion Fort, and Caldera

The first Balmora pass uses the four existing world-map cells, corresponding
to the master exterior grids `-3,-2`, `-4,-2`, `-2,-2`, and `-3,-3`. The
Odai runs through the central and southern approaches and under three bridges
in the center. The guilds and Temple are in the center, Hlaalu Council Manor
and several merchants are to the west, Caius Cosades' house is on the east side,
and the silt strider platform and southern taverns sit near the approach.

The `CELL` and `NPC_` audit covers 96 Balmora records, including two Hlaalu
Guard definitions and the two placed bodies. Their display names and job
labels are used with Roguewind's simulation profiles and original building
plans. Selvil Sareloth serves the existing route to Seyda Neen. Masalinie
Merian and Emelia Duronia provide reciprocal guild travel between Balmora and
Caldera. The full verified roster and source record ids appear in
[resident_rosters.json](content/saltreach/resident_rosters.json).

Moonmoth Legion Fort now has its garrison and service NPCs. Caldera has its
guild, main street, Governor's Hall, and mining outbuildings. The two locations
use 13 and 37 verified NPC records respectively. The outlying Caldera Mine
district shares Caldera's discovery and leaves its dungeon entrance on the
surface. Existing Balmora saves gain the new layout and relocate two saved
contacts to their respective districts.

## Procedural dungeons and fixed loot

The surface entrances keep their registered locations. Generated floors have
rooms connected by narrow, branching passages with some loops. Caves and egg
mines have rough-edged chambers, while tombs, Dwemer ruins, and shrines have
rectangular rooms. Each floor has an arrival point and a path to its exit or
final cache that can be walked without picking a randomly placed door lock.
Archetype-specific side rooms and encounter placement are the next pieces of
the layout design. Smuggler caves can branch into storage and inhabited
chambers, tombs into burial alcoves, and Dwemer ruins into machinery rooms
and workshops. Optional side doors can carry locks or traps. Each named
dungeon can specify a floor count and a theme without sharing a floor plan.

Morrowind item lists can return nothing. Once that check passes, the list
chooses among entries at the highest eligible level, or among all eligible
levels when the corresponding flag is set. Duplicate rows weight the draw,
and a row can select another list. A container can roll a stack once or roll
separately for each unit of a list that requests it. For example, the
Addamasartus smuggler crate has both kinds of lists. Its smuggled-goods list
uses the highest eligible tier with a 20% empty chance, while the bandit-goods
list can select from all eligible tiers and has repeated entries. [OpenMW's list resolver](https://github.com/OpenMW/openmw/blob/master/apps/openmw/mwmechanics/levelledlist.cpp) · [OpenMW's container inventory logic](https://github.com/OpenMW/openmw/blob/master/apps/openmw/mwworld/containerstore.cpp#L704)

Roguewind uses those selection rules with its own loot tables. Chests,
crates, barrels, urns, steel kegs, coffers, and egg sacks draw from different
pools. A floor rolls its container stock against the player's level when it is
first generated. Its separate loot seed keeps changes in luck or level from
reshuffling its geometry. The loot menu lets the player take one stack or all
contents, and the remainder stays in the container between visits. Generated
containers remain on the map once emptied. Shulk Egg Mine's egg sacks include
Large Kwama Eggs, following the fixed ingredient type found in its source
containers.

| Dungeon | Verified fixed finds wired into the final cache | Source placement |
|---|---|---|
| Arkngthand | Dwemer puzzle box | `misc_dwrv_ark_cube00` in Cells of Hollow Hand |
| Andrano Ancestral Tomb | Skull of Llevule Andrano and Dagger of Judgement | `misc_Skull_Llevule` and `Dagger of Judgement` placed directly in the tomb |
| Samarys Ancestral Tomb | Mentor's Ring and Ashes of Lord Brinne | `ring_mentor_unique` and `devote_Brinne_Dust_00` in the fixed inventory of `urn_ash_Brinne00_unique` |

The named finds go into the deepest floor's cache once, separately from its
random stock. The Dwemer puzzle box also serves as the existing quest reward
so both references resolve to one item. Item identities use the verified
names, with Roguewind equipment rules and values. Mentor's Ring uses a
charged, temporary effect. The dagger has Roguewind weapon stats and awaits
attribute damage support for an enchantment. The source also places an
Addamasartus Slave Key, an Ancient Dwemer Door Key in Arkngthand, and an
Ancient, rusted Daedric Key at Ashurnibibi. Those are candidates for a later
pass that pairs fixed keys with usable locks. Addamasartus is the first playable
site for testing the generator. Other surface entrances are still closed.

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

### Alchemy resources

The base `Morrowind.esm` contains 95 ingredient records under 87 display
names, including duplicates such as cursed gems. The outdoor pass reads
exterior `CELL` references and follows the inventories of plant, fungus, and
kollop containers through any leveled lists to their ingredient records.
The current pack has 42 brewable ingredients. All 32 outdoor harvest
ingredients are mapped across 755 world cells. Another 186 source cells
fall in open sea or outside the playable grid.

Around Seyda Neen, the four mushrooms are **Bungler's Bane**, **Hypha Facia**,
**Luminous Russula**, and **Violet Coprinus**. Different Draggle-Tail plants
can yield **Ampoule Pod** or **Coda Flower**. The harvestable **Slough Fern**
yields **Spore Pod**, and other Bitter Coast fern variants are scenery. The
named exterior cell at `-2,-9` has all four mushrooms. The adjoining
`-2,-10` and `-2,-8` cells also have both Draggle-Tail harvests and Slough Fern.
At the Odai crossing (`-3,-4`), the source flora is **Comberry**,
**Corkbulb Root**, **Heather**, and **Willow Anther**.

| Source in the base master | Available for alchemy in Roguewind | Still to implement for alchemy |
|---|---|---|
| Placed exterior harvest containers | Ampoule Pod, Ash Yam, Bittergreen Petals, Black Anther, Black Lichen, Bungler's Bane, Chokeweed, Coda Flower, Comberry, Corkbulb Root, Fire Petal, Gold Kanet, Green Lichen, Hackle-Lo Leaf, Heather, Hypha Facia, Kresh Fiber, Luminous Russula, Marshmerrow, Muck, Pearl, Red Lichen, Roland's Tear, Roobrush, Saltrice, Scathecraw, Spore Pod, Stoneflower Petals, Trama Root, Violet Coprinus, Wickwheat, Willow Anther | All 32 are mapped |
| Creature inventories and their leveled lists | Bonemeal, Crab Meat, Daedra's Heart, Ectoplasm, Hound Meat, Kwama Cuttle, Rat Meat, Scrap Metal | Alit Hide, Ash Salts, Corprus weepings, Daedra Skin, Dreugh Wax, Fire Salts, Frost Salts, Guar Hide, Kagouti Hide, Large Kwama Egg, Netch Leather, Racer Plumes, Scales, Scamp Skin, Scrib Jelly, Shalk Resin, Small Kwama Egg, Void Salts |
| Other records, including food, trade stock, placed loot, and special items | Bread, Gravedust | Bloat, Diamond, Emerald, Ghoul Heart, Girith's Guar Hide, Human Flesh, Large Corprusmeat Hunk, Large Wrapped Corprusmeat, Marsus' Guar Hide, Medium Corprusmeat Hunk, Medium Wrapped Corprusmeat, Meteor Slime, Moon Sugar, Muffin, Poison, Raw Ebony, Raw Glass, Resin, Ruby, Scrib Jerky, Scuttle, Sload Soap, Small Corprusmeat Hunk, Small Wrapped Corprusmeat, Treated Bittergreen Petals, Vampire Dust, Wrapped Corprusmeat Hunk |

The table groups each display name once, using outdoor harvest first, then
creature inventories. Some ingredients also occur as trade stock or placed
loot. Raw Glass and Raw Ebony are already valuables. Meteor Slime comes from
Charles the Plant in an interior. The audit covers the base game.

Run `python3 tools/seed_outdoor_flora.py` after extracting the master to rebuild
the per-cell counts. Local generation uses those counts as abundance estimates,
with stable positions across runs, a cap on common species, and room around
roads, buildings, and dungeon entrances. Kollops are limited to playable
shallow water. Newly added ingredients use the source effects supported by the
engine. Saved chunks retain their existing plants and harvested state.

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
- The mapping audit verified all 21 playable source classes, and the content
  cross-reference validator passed.
- The Godot engine suite passed all 468 checks, including both Death of a
  Taxman outcomes, the complete Seyda Neen roster and locations, starting gear
  and skill profiles for all 21 classes, and version 1 save round-trips.
- A version 1 save written by the pre-conversion checkout loaded in the
  updated game. Its equipment, Health, gold, and cooldown were preserved,
  and the existing birthsign still recovered Magicka through rest.
- The headless UI smoke test created an Orc Nightblade born under The
  Atronach, climbed to the tradehouse loft and back, and reported the
  Reedbank death to Customs after examining the body and reading the journal.
