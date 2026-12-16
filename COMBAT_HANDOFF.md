# Combat handoff

For whoever works on the rest of the game while combat timing lives in `main`.
The design and its reasoning are in `TURN_SYSTEM.md`; departures from the
reference rules are in `ADAPTATIONS.md` under "Time" and "Combat".

## What changed

- **A turn is 100 units of time** (`Rules.TURN`, the same as `Rules.TPS`). Every
  action has a cost in units and its actor acts again when that time has passed.
  There is no round and no per-round budget.
- **Three swing strengths.** `Actor.swing` is 0 quick, 1 normal or 2 full
  (`Rules.SWINGS`). `Actor.quick_attack` still works as an alias for swing 0.
- **Stagger.** A weapon blow that does health damage and does not knock the
  victim down pushes the victim's `next_tick` back 20 units, to 50 at most
  between two of the victim's own actions. `Actor.staggered` holds the running
  total and `Game.spend` clears it.
- **Reach.** A melee weapon with `reach` 1.5 or more strikes two tiles away.
- **Range.** Bows and ranged spells stop after a number of tiles worked out from
  their strength, between 6 and 12.
- **Other actors.** Their steps vary by 10% each, and one that notices the
  player acts within one turn.
- **Named costs.** No engine file spends a literal number of seconds any more.

## Rules to follow in new code

1. **Charge time with a named constant.** Add the constant to
   `rules/constants.json` (`a...Seconds`) and call
   `g.spend(actor, Rules.act("aThingSeconds"))`. Do not write
   `Rules.secs(1.0)` or a bare tick count for an action.
2. **Call `Game.spend` for every action.** It sets `next_tick` and clears the
   stagger count. Only add to `next_tick` directly to delay someone (knockdown,
   stagger, surprise).
3. **Do not assume one action per turn.** A dagger swings every 40 units and a
   creature may step every 30. Anything that should happen once a second belongs
   in `Game._pulse`, not in a count of the player's actions.
4. **Ask for reach and range; do not hard-code distances.**
   - `Combat.reach_tiles(actor)` for melee (1 or 2).
   - `Combat.shot_range(actor)` for a bow in hand (0 without one).
   - `Magic.range_tiles(effects)` for a spell, scroll or enchantment (0 if it has
     no ranged effect).
5. **Ask for swing time; do not recompute it.** `Combat.swing_ticks(actor,
   charge)`, with `Rules.swing_charge(actor.swing)` for the player's current
   strength and `Combat.charge_of(g, actor)` when resolving an attack.
6. **Keep the UI readouts in step.** The sidebar shows `Turn N (+cost)` and
   `Move / Swing / Cast`; weapon lines show `swing N`, `reach 2` or `range N`;
   look shows a creature's step and swing costs; targeting prompts show the
   range and refuse tiles beyond it (`_in_range` in `ui/main.gd`).

## Pack fields

All optional; the pack works unchanged without them. `PACK_FORMAT.md` has them.

| Where | Field | Meaning |
| --- | --- | --- |
| weapon | `reach` | 1.5 or more strikes two tiles away |
| ranged weapon | `range` | tiles the bow carries, instead of the rule |
| effect entry with `"range": "target"` | `tiles` | tiles the effect flies, instead of the rule |
| creature | `atk_speed` | weapon speed of its natural attack (default 1.0) |

Creatures always reach one tile. Give a creature a longer reach by adding a
field and reading it in `Combat.reach_tiles`.

## Constants to tune

`aAttackBaseSeconds`, `aQuickAttackFraction`, `aNormalAttackCharge`,
`aStaggerSeconds`, `aStaggerMaxSeconds`, `fReachTwoTiles`, `aBowRangeBase`,
`aBowRangePerDamage`, `aSpellRangeBase`, `aSpellRangePowerMult`,
`aRangeMinTiles`, `aRangeMaxTiles`, `fMoveTimeVariance`, `aReactionSeconds`,
`aCastSeconds` and the other `a...Seconds` action costs.

## Saves

Actors save two new keys, `sw` (swing) and `stg` (stagger). Older saves load
with full swings and no stagger.

## Not done

- Fights have not been played by hand since these changes; the stagger and range
  numbers are untested for feel.
- Thrown weapons and crossbows do not exist in the engine. `Combat.shot_range`
  assumes a bow.
- Ranged effects from traps or scripts that call `Magic.deliver` are limited by
  the same range rule, measured from the caster passed in.
- Range is not yet a slider in spellmaking. The `tiles` field is ready for it;
  it needs a cost rule.
- The length of a base swing and of a cast are our own figures, not measured
  from the reference.

## Checks

```
godot --headless --path . --script tests/run_tests.gd
godot --headless --path . --script tests/ui_smoke.gd
python3 tools/validate_content.py
```

The timing checks are `_time_checks` and `_swing_checks` at the end of
`tests/run_tests.gd`.
