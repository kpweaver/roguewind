# Turn system

How time works in Roguewind, why it works that way, and what is still open.

## The model

- **One turn is 100 units of time**, and 100 units are one simulated second
  (`Rules.TURN`, `Rules.TPS`). A plain action — one swing of a speed 1.0
  weapon — takes one turn.
- **Every action has a cost in units.** After acting, an actor next acts when
  that many units have passed. Whoever is due soonest goes next; ties go to the
  lower actor id.
- **There is no per-round budget.** Each actor runs on its own clock on a shared
  timeline. A 40-unit dagger and a 100-unit warhammer facing each other strike
  at 0, 40, 80, 120, 160... and 0, 100, 200...: five dagger blows for every two
  hammer blows, interleaved in time order.
- **The player's action resolves at once, then its cost is paid.** A slow swing
  lands immediately and leaves everyone else that much time to answer.
- **Lasting effects run on the clock, not on actions.** Once per turn (every 100
  units) the world pulses: spell durations, regeneration, perception checks,
  scripts. Acting faster does not make a poison tick faster.

This is the same idea as Caves of Qud's action points and DCSS's auts (see
Research), expressed as "when do I act next" instead of "how much energy have I
saved". The two are equivalent; the timeline form needs no rounding and has no
question of what happens to left-over energy.

## What things cost

All costs come from `rules/constants.json`; the formulas are in `engine/rules.gd`.

| Action | Cost in units | Source |
| --- | --- | --- |
| Full swing or shot | `100 * aAttackBaseSeconds / weapon speed` | `Rules.attack_ticks` |
| Normal swing | three quarters of a full swing, middle of the damage range (`aNormalAttackCharge`) | `Rules.attack_ticks` |
| Quick jab | `aQuickAttackFraction` (half) of a full swing, minimum damage | `Rules.attack_ticks` |
| Being hit | a blow that draws blood costs the victim `aStaggerSeconds` (20), at most `aStaggerMaxSeconds` (50) between its own actions | `Rules.stagger_ticks` |
| Step | `aTileUnits * 100 / movement speed`, times the terrain multiplier | `Rules.move_ticks` |
| Cast a spell | 150 (`aCastSeconds`) | `Rules.act` |
| Use an item | 100 (`aUseItemSeconds`) | |
| Pick up | 50 (`aPickupSeconds`) | |
| Change equipment | 150 (`aEquipSeconds`) | |
| Open a door | 50 (`aDoorSeconds`) | |
| Pick a lock, disarm a trap, pick a pocket | 200 each | |
| Persuade | 300 (`aPersuadeSeconds`) | |
| Repair, recharge | 300 each | |
| Brew a potion | 1000 (`aBrewSeconds`) | |
| Enchant | 3000 (`aEnchantSeconds`) | |
| Jump | `fJumpBaseSeconds + fJumpTileSeconds * tiles` | `Rules.jump_ticks` |

Weapons in the current pack, full swing:

| Weapon class | Speed | Units per swing | Swings per turn |
| --- | --- | --- | --- |
| Dagger | 2.5 | 40 | 2.5 |
| Shortsword | 2.0 | 50 | 2 |
| Staff | 1.75 | 57 | 1.75 |
| Longsword | 1.35 | 74 | 1.35 |
| Claymore, war axe | 1.25 | 80 | 1.25 |
| Warhammer, battle axe, spear, bow | 1.0 | 100 | 1 |

Movement for a character carrying a light load (Athletics 30):

| Speed attribute | Walk | Run | Sneak |
| --- | --- | --- | --- |
| 30 | 108 | 53 | 144 |
| 50 | 94 | 46 | 125 |
| 100 | 70 | 34 | 94 |

Creatures that have noticed you cross a tile in 78 units at Speed 30, 53 at 45
and 40 at 60.

## How this follows Morrowind

- Weapon Speed scales how long a swing takes and nothing else does: not the
  Speed attribute, not skill, not encumbrance, not fatigue.
- How hard a blow lands depends on how long it is wound up. The player picks
  between a full swing (maximum of the damage range, full time), a normal swing
  (the middle, three quarters of the time) and a quick jab (minimum, half the
  time), cycled with `'`. Other actors wind up a random amount each swing, so
  their swings take between half and all of the full time.
- The Speed attribute, Athletics and the load carried set movement speed through
  the reference walk and run formulas.
- Casting takes a fixed time whatever the spell.
- Every swing costs Fatigue, so fast weapons spend it faster.

The length of a speed 1.0 swing (`aAttackBaseSeconds`, one second) and of a cast
(`aCastSeconds`, 1.5 seconds) are our own figures. Morrowind's come from its
animations and I have not measured them.

## Stagger, reach and range

- **Stagger.** A weapon blow that does health damage and does not knock the
  victim down pushes the victim's next action back 20 units. The total is capped
  at 50 units between two of the victim's own actions, so nobody is locked in
  place: against a 100-unit attacker a dagger landing most of its blows slows
  the attacker to roughly one action per 135 to 150 units. It applies to the
  player in the same way. Morrowind plays a recovery animation on every such
  hit; the lengths here are ours.
- **Reach.** A melee weapon with reach 1.5 or more (spears, the halberd, the
  staff) strikes two tiles away: walk toward an enemy with one empty tile
  between, or use Tab. Other actors with such weapons do the same.
- **Range.** A bow carries `7 + 0.2 * its top damage` tiles (short bow 9, long
  bow 11, the best 12). A ranged spell flies `6 + 0.5 * sqrt(power)` tiles,
  where power is the sum of average magnitude times duration over its ranged
  effects; both are held between 6 and 12 tiles. Shots and spells stop at the
  end of their range, the targeting prompt shows it and refuses farther tiles,
  and other actors only shoot or cast inside it. A pack can override the rule
  with `range` on a weapon or `tiles` on an effect entry.

## What the player sees

- The sidebar shows the time in turns and what the last action cost, as
  `Turn 23.2 (+126)`, and under it what a step, a swing and a spell cost right
  now.
- Weapons list their swing cost in units in the inventory and in shops.
- Looking at a creature shows what a step and a swing cost it, for example
  `move 53, swing 50-100`.

## Changes made with this document

- `Rules.TURN`, `Rules.turns()`, `Rules.act()` and `Rules.vary_ticks()`.
- Fixed durations that were written into the code are now constants
  (`aDoorSeconds`, `aLockpickSeconds`, `aBrewSeconds` and so on). A few in
  `engine/game.gd` (doors, chests, stairs, reading a book) are still literals;
  see Open questions.
- Creatures and NPCs vary each step by plus or minus 10% (`fMoveTimeVariance`),
  so a pursuer and its quarry do not fall into a fixed rhythm. The player's own
  costs are exact.
- A creature that notices the player acts within one turn (`aReactionSeconds`)
  instead of finishing whatever idle pause it was in, which could be over three
  turns.
- The sidebar, item and look readouts above.

## Research

**Caves of Qud.** A character gets action points each turn equal to ten times
its Quickness (base 100, so 1000), and most actions cost 1000. Unspent points
carry over, so Quickness 125 gives a second action every fourth turn. A step
costs `100,000 / Move Speed`. Costs vary randomly by plus or minus 10%. Weapons
do not have their own speeds; a few skills cut the cost of particular attacks
(short blades by 25%).
Sources: [Quickness](https://wiki.cavesofqud.com/wiki/Quickness),
[Movement Speed](https://wiki.cavesofqud.com/wiki/Movement_Speed).

**DCSS.** Time is counted in auts; a normal action is 10. Each weapon has a base
delay (dagger 10) that skill lowers by 1 aut per two levels down to a floor of
half the base or 7 auts, whichever is lower. The player's action always
finishes before monsters get their time. Fractional delays are rounded at
random in proportion. Monsters used to gain or lose an aut at random when
moving; since 0.31 that only applies when the player moves away from them.
Sources: [Attack speed](http://crawl.chaosforge.org/Attack_speed),
[Action](http://crawl.chaosforge.org/Aut).

**What we take from each.** From Qud, the single visible unit (100 per turn)
and the cost spread. From DCSS, per-weapon delays, exact costs for the player,
randomness only on the monsters' side, and showing the cost of the last action.
From neither: skill does not make weapons faster, because in Morrowind it does
not.

## Open questions

1. **Per-round budget instead of a timeline.** The alternative reading of "a
   turn is 100 units" is that each actor spends up to 100 units and then
   everyone else goes. That lets a dagger land two or three blows before any
   reply and needs a rule for the half-swing left over. I recommend keeping the
   timeline.
2. **How many swing strengths.** Settled: three (quick, normal, full). Most wide-range weapons do almost nothing on a quick jab
   (claymore 1 damage), as in the source.
3. **The base swing time.** At one second a dagger is 40 units and a hammer
   100. Lengthening it makes every fight slower and movement relatively faster.
4. **Running.** Running halves the cost of a step, so a running character
   outpaces most creatures. Fatigue is the only brake.
5. **Changing weapons costs 150 units** and so does every spell. Both are easy
   to change.
6. **Wind-up.** Everything takes effect at once and the time is paid
   afterwards. Paying first would let long actions be interrupted, at the cost
   of a more complicated turn.
7. **Exact enemy numbers on look.** They could be words ("quick", "slow")
   instead.
8. **Remaining literals** in `engine/game.gd` were left alone because that file
   was being edited by other work at the same time.
