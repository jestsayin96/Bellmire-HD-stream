# Combat plan and status (19 Dec)

Code: `scripts/combat.gd` (the layer), hooks in `scripts/delve.gd`, abilities in `data/abilities.json`. Mana is off.

| item | design | status |
|---|---|---|
| attack rhythm | windup, hit frame, recovery; hit flash, hit pause, stagger | built (hit frame and flash existed; pause, knockback and stagger added) |
| roles | tanks hold threat (x3.5), ranged and casters give ground inside 3 m | built |
| targeting | monsters by threat within reach, taunt and grudge still win; heroes focus the nearly dead and the ranged | built |
| abilities | two per calling on cooldowns, plus the older signature move and spells | built, 30 abilities |
| defence | shield block or side-step when a blow misses | built |
| status | stun, slow, burn, bleed, poison, ward, haste, regen, enraged: ring and tag | built |
| lords | 1.5 s red circle before a slam, heroes leave it; enrage at 100 s; phases and adds existed | built |
| party tactics | retreat, regroup, finish the wounded, kite slams | existed or built; **picking up the fallen is not built** |
| projectiles | arrows and spells travel | existed; damage still lands on a timer matched to flight, not on collision |
| ragdoll, ground decals for spells | physics falls, lasting scorch marks | **not built** (area abilities show a fading circle) |
| enemy families | rushers, kiters, casters, chargers with tells | partly existed (ways in bestiary); **no new charge behaviour** |

## Measured (one run, 75 s per band, five heroes, 19 Dec)
| floor | hero level | outcome | abilities used | block / dodge / slam / knock |
|---|---|---|---|---|
| 1 | 3 | floor cleared, nobody hurt, 7 kills in 23 s | 3 | 0 / 2 / 0 / 1 |
| 10 | 10 | broke off and went home, 2 of 5 standing | 4 | 1 / 6 / 0 / 3 |
| 25 | 18 | wiped | 4 | 0 / 0 / 1 / 0 |
| 50 | 30 | wiped but one | 5 | 0 / 0 / 1 / 1 |

Not done: a 20 minute run per floor band, time to kill and damage per second by class, and a balance pass. Floors 25
and 50 were not compared against the old code, so I cannot say whether these wipes are new.
