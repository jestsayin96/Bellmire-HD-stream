# Animation audit (19 Dec)

Checked in the running game: every clip name the game asks for, against what each body really has.

| state | heroes and townsfolk (realistic bodies) | status |
|---|---|---|
| idle, walk, jog, sprint | own clips | ok |
| sit down, sit, stand up | own clips | ok |
| talk, gesture, cheer | own clips (`Talking_Loop` was a wrong name, now `Idle_Talk`) | fixed |
| sword attacks (1H, combos, dash) | own clips | ok |
| 2H axe and hammer | sword heavy combo | stand-in |
| bow, crossbow | pistol aim and shoot | stand-in, worst gap |
| cast (shoot, raise, hold) | spell clips | ok |
| block, shield, hit | own clips | ok |
| death | one clip | thin |
| mine, chop, hammer | tree chopping | stand-in |
| farm, water, fix, carry | own clips | ok |
| fish | lantern idle | stand-in |

Monsters: of 82 bestiary bodies none sits in a T-pose by the graft log. The 12 purpose-built creatures, Jestiny and
the Leech have no skeleton: they move with a procedural step, lunge and fall (by design, but they do not bend).

Not done: the 5-state recorded loops on every body type that the brief asked for were not recorded. The Mixamo
files would close the stand-ins: see `MIXAMO_SHOPPING_LIST.md`.
