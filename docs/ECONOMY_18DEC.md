# Economy pass, 18 Dec

Numbers from `tools/_balance_sim.py` (output in [BALANCE_SIM.md](BALANCE_SIM.md)). It is a model on the game's
constants, not a run of the game.

## Why the old model said about 150 gold while real heroes held over 1000

1. **The model spent for the viewer.** It bought a potion every delve, oil half the time, gear whenever it could, and
   banked. The game never makes a hero buy a potion or oil; those happen only when a viewer presses the button.
2. **The one automatic sink had stopped.** Heroes buy their own forge upgrades on coming home, but only up to the
   town's tier. At tier 1 there is nothing left to buy, so gold piles up.
3. **It halved purses on death** 12% of the time and split kill pay four ways.

So the old income was almost all kept. The new model lets 40% of viewers never spend anything.

## Changes

| what | before | after |
|---|---|---|
| Errand pay | 10 / 20 | 6 / 12 |
| Same errand again the same day | full | 75%, 50%, 35%, then 25% |
| Errand XP | 0 | 15 (a job seen done) |
| Lesson XP | 0 | 10 |
| Gold per scar kill | 3 + floor | 2 + floor/2 |
| XP per kill on a floor far below the hero | full | 15% less per level past (2 x floor + 3), never under 20% |
| Hoards and chests | grow with depth without limit | stop growing at floor 8 |
| XP beyond 380 + 12 x level in one hour | full | a quarter |
| XP to the next level | 100 + 60L + 12L² | 60 + 20L + 18L² |
| **Upkeep** (new): supper, lodging and mending on coming home | none | 30% of the purse above 150 gold, or above the next forge piece if the town can make it. Said aloud in the Chronicle. Bank is untouched |
| Change of calling | 200 gold, any time | 300 gold, once a week |
| Exchange and viewer-shop tax | 10% | 15% |
| Found a guild | 500 | 800 |

Dye price is unchanged: it is a cosmetic, and upkeep already takes the surplus.

## Before and after, model

| | before | after | target |
|---|---|---|---|
| Median purse after a month | 24,000 and more | about 310 | 150 to 300 typical, over 500 = saving |
| Share of income leaving | 5 to 7% | 99% | about 90% |
| Active hours to level 5 | 5 | 3 | about 3 |
| to level 10 | 12 | 13 | about 15 |
| to level 20 | 25 | 58 | about 60 |
| to level 30 | 46 | 176 | months |
| Gold per active hour | 2,400 | 1,300 | |
| XP per active hour | 2,680 | 770 | |

The "before" purses assume nobody spends but the forge; real purses sit lower because the roster is young.

Letter ranks are not moved by this pass (they come from depth, kills and lords): E at 1 active hour, D 3, C 6,
B 8, A 13, S 17 in the model. **S in 17 hours is probably too fast; left for you to decide.**

Two places the result misses the targets:
- Purses sit a little above 300 (about 310).
- 99% leaves, not 90%, because upkeep keeps taking the surplus. Lower `UPKEEP_RATE` in `scripts/roster.gd` to keep
  more.

## In-game check
One short run in the test folder. A floor-1 delve with 7 kills paid 61 XP (7 x 8 + 5) and 2 gold a kill, as the
model has it, and upkeep took 30% above the free purse, said aloud in the Chronicle. Old purses of 776 to 1184 lost
134 to 310 on the first trip home. Depth, trips an hour and errand habits are still the model's assumptions.

## Channel-point prices against this gold pace
No reward gives gold or XP, so rewards do not move these numbers. See [REWARDS_18DEC.md](REWARDS_18DEC.md).

## Rank S (changed after the overnight report)
| | threshold | active hours in the model |
|---|---|---|
| before | 1,500 points | about 17 |
| after | 11,500 points | about 57 (fastest of 60 modelled heroes: 55) |

Ranks E to A are unchanged (1, 3, 6, 8 and 13 hours), so the step from A to S is now the long one. The letter is worked
out live, so a hero who is S today and has under 11,500 points would show A. In `docs/BALANCE_SIM.md` the "old" row of
the rank table also uses the new threshold.
