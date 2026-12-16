# Adaptations for the turn-based format

Decisions made where a real-time rule needed a turn-based equivalent, and
intentional deviations from the reference ruleset.

## Time
- 100 integer ticks = 1 simulated second. Every action has a tick cost; the actor with the lowest next-action tick moves next (ties: lowest id).
- A world "pulse" runs once per simulated second: effect durations and damage-over-time, fatigue regeneration, item recharge, perception. Spell durations therefore count seconds of simulated time, not player actions.
- 1 tile = 128 world units (`aTileUnits`). Move cost = 128 / speed seconds, using the reference walk/run/sneak speed formulas, times a terrain multiplier (Bitter Coast swamp 1.5, shallows 2). Diagonal steps cost the same as orthogonal ones (roguelike convention).
- A turn is 100 ticks (`Rules.TURN`). There is no per-round budget: each actor runs on its own clock, so a 40-tick dagger and a 100-tick warhammer interleave in time order. `TURN_SYSTEM.md` has the full model and cost tables.
- Creatures and NPCs vary each step by plus or minus `fMoveTimeVariance` (10%); the player's costs are exact.
- A creature that notices the player acts within `aReactionSeconds` (one turn) whatever idle pause it was in.
- Game clock runs at the reference timescale (30 game seconds per simulated second). Resting advances whole hours.
- Only the current map is simulated; other maps are frozen until you return.
- Using stairs and examining fixtures use `aInteractSeconds`. Waiting uses `aWaitSeconds`; blocked NPC steps and rejected wandering steps have their own named costs.

## Overland travel
- The local landscape and surveyed roads are fixed across campaigns. A newly
  visited chunk rolls wildlife from its biome's weighted list, filtered by
  creature level. The starting coast caps wildlife at level two.
- Dungeon interiors roll from the campaign seed and floor ID. Their exterior
  entrances and the explored floors stay fixed within a campaign.

## Building floors and terrain elevation

The Halfway Tavern and Fort Pelagiad use original floor plans with independent
map state for exploration, items, doors, and residents. `<` leads up and `>`
leads down. A round trip returns to the linked landing. The building links
also work in saves with an older ground-floor layout.

The hillside immediately east of Pelagiad pilots outdoor elevation. The
surface is at Z 0 and the ledge is at Z +1. The sidebar shows the active level.
`▲` marks the foot of a ramp and `▼` marks its upper landing. Stand on the
ramp and walk in the direction shown in the sidebar. The step advances one
tile horizontally and one level. This follows the layered map approach of
Dwarf Fortress. [Bay 12 Games feature description](https://www.bay12games.com/dwarves/features.html)

The south and east slopes are continuous bands. Any marked tile on a slope
connects to the ledge, and unmarked cliff tiles block walking. From above,
explored surface terrain is drawn faintly through the space around the ledge.
Sight, combat, and route planning use the active layer. Items and exploration
persist independently on each layer. Descend either slope to reach the road.

## Combat
- Attack wind-up: the reference damage is `min + (max-min) * charge`. The player chooses one of three swing strengths with `'`: **full** (charge 1.0, full swing time), **normal** (charge `aNormalAttackCharge` 0.5, three quarters of the time) and **quick** (charge 0, `aQuickAttackFraction` of the time). Other actors hold a random charge each swing.
- Hit recovery: a weapon blow that does health damage and does not knock its victim down costs the victim `aStaggerSeconds` (0.2 s) of time, to at most `aStaggerMaxSeconds` (0.5 s) between two of the victim's own actions. The reference plays a recovery animation instead; the lengths here are our own.
- Reach: a melee weapon whose reach is `fReachTwoTiles` (1.5) or more strikes two tiles away, so spears and staves out-reach other weapons. In the reference every melee reach is under a tile and a half at this scale.
- Range: the reference has no fixed limit on shots and spells. Here a bow carries `aBowRangeBase + aBowRangePerDamage * its top damage` tiles and a ranged spell `aSpellRangeBase + aSpellRangePowerMult * sqrt(sum of average magnitude * duration)` tiles, both held between `aRangeMinTiles` and `aRangeMaxTiles` (6 to 12). A weapon's `range` or an effect's `tiles` in the pack overrides the rule.
- Attack type (chop/slash/thrust) is always the weapon's best (the reference "always use best attack" option).
- Reach >= 1.5 (spears, staves, halberds) strikes two tiles away.
- Block uses the reference formula with the stationary bonus always applied; facing angle is ignored.
- Knockdown lasts 1.5 s of lost time. Zero fatigue = helpless until it recovers.
- Paired armour: pauldrons and gauntlets are single items covering both sides (slot weights 0.2 and 0.1, weight-class reference weights doubled).
- Creatures use combat/magic/stealth ratings in place of individual skills, as in the reference.
- No difficulty slider.

## Magic
- Casting takes 1.5 s (`aCastSeconds`). Touch = adjacent tile; Target = a projectile along a line; area in feet converts at 6 ft per tile.
- Spell school is that of the costliest effect (the reference uses the lowest `2*skill - cost`; equivalent for single-effect spells).
- Calm / Demoralize / Frenzy / Turn Undead succeed if magnitude >= 2 x target level (the reference adjusts hidden Fight/Flee ratings).
- Summons are allies that follow and fight; one bound weapon at a time.
- Levitation, water walking/breathing, telekinesis, slowfall and jump are omitted (no vertical or underwater play).
- Mark and Recall use the existing anchor/return implementation.
- Spellmaking and enchanting use preset magnitude and duration steps instead of sliders.

## Stealth and crime
- Perception is rolled once per second per observer with the reference sneak formula; "in front" is taken from the observer's last move direction.
- Unaware targets cannot evade and take x4 sneak-attack damage from a sneaking player.
- Pickpocketing takes one random item or some gold rather than opening the victim's inventory.
- Crime is simplified to bounties (assault 40, murder 1000, pickpocket 25) reported by witnesses; guards attack after violent crimes and accept payment of the bounty.

## Character
- No sex-based attribute differences. The ten races each have a 310-point
  attribute spread. All thirteen birthsigns are playable. The Atronach draws
  Magicka from absorbed harmful spells, potions, and shrines. Rest still
  restores Health and Fatigue.
- NPC statistics are auto-calculated from race, class and level.
- Faction rank requirements are generated (attributes 30+5r, one favoured skill 10+15r, two more 5+5r, standing 10r) rather than per-faction tables.
- **Acrobatics** drives a jump action instead of jump height. The character leaps in a straight line to a visible, free tile
  and passes over water, lava and creatures but not walls, trees or closed doors. Reach runs from `fJumpMinTiles` (2) at skill 0
  to `fJumpMaxTiles` (5) at skill 100, reduced by up to `fJumpEncumbranceEffect` (half) at a full load; an overburdened character
  cannot jump. Fatigue cost is the reference jump cost (`fFatigueJumpBase`, `fFatigueJumpMult`) per tile, the jump takes
  `fJumpBaseSeconds` + `fJumpTileSeconds` per tile, and the skill gains its reference 0.15 per tile jumped rather than per jump.
  There is no falling, so the fall use never fires. Creatures do not jump.
- Athletics has no swimming use (deep water is impassable).

## Economy
- Haggling is a fixed 5/10/20% ask resolved with the reference acceptance formula; Mercantile experience scales with the margin won.
- NPC repair and enchanting prices use value-proportional formulas run through the barter formula.
- Merchants restock every three days.
