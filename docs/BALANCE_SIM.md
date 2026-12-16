# 30-day balance model (brief D4)

`python tools/_balance_sim.py`. A model using the game's constants, not a run of the game.

Assumptions: stream days per month = 20; hours streamed = 4; chance a viewer turns up = 0.5; errands per visit = (1, 8); delves per visit = (0, 3); party size = 4; floors per delve = 3 + 2 per gear tier; monster kills per floor (split) = 4; chance of a hoard per floor = 0.25; potions bought per delve = 1; death per delve = 0.12; dice throws per visit = (0, 4); Exchange trades per viewer per week = 1; banks what exceeds = 200.

## 10 viewers

Gold in 9308, out 8189 (sinks take 88%). Purse + bank after 30 days: median 157, top 404, bottom 38. 0 of 10 own the best forged gear.

| flow | gold | per viewer |
|---|---|---|
| in: errands | 5360 | 536 |
| in: delve loot | 3114 | 311 |
| in: dice winnings | 410 | 41 |
| in: check-in | 384 | 38 |
| in: bank interest | 40 | 4 |
| out: potions | 3640 | 364 |
| out: gear | 1710 | 171 |
| out: oil | 744 | 74 |
| out: lost on death (bag not reclaimed) | 618 | 61 |
| out: dice losses | 583 | 58 |
| out: repair | 570 | 57 |
| out: inn | 225 | 22 |
| out: Exchange tax | 99 | 9 |

## 50 viewers

Gold in 62797, out 56105 (sinks take 89%). Purse + bank after 30 days: median 149, top 533, bottom 10. 0 of 50 own the best forged gear.

| flow | gold | per viewer |
|---|---|---|
| in: errands | 33810 | 676 |
| in: delve loot | 23721 | 474 |
| in: dice winnings | 2806 | 56 |
| in: check-in | 2270 | 45 |
| in: bank interest | 190 | 3 |
| out: potions | 23310 | 466 |
| out: gear | 14840 | 296 |
| out: oil | 4392 | 87 |
| out: repair | 4001 | 80 |
| out: dice losses | 3795 | 75 |
| out: lost on death (bag not reclaimed) | 3781 | 75 |
| out: inn | 1475 | 29 |
| out: Exchange tax | 511 | 10 |

## 200 viewers

Gold in 233612, out 212561 (sinks take 91%). Purse + bank after 30 days: median 128, top 457, bottom 0. 0 of 200 own the best forged gear.

| flow | gold | per viewer |
|---|---|---|
| in: errands | 127570 | 637 ## Reading it

* Nothing runs away: sinks take back most of what the faucets give at 10, 50 and 200 viewers.
* Errands are the biggest faucet, potions the biggest sink. Gear is bought once, so once viewers own it the gear
  sink dries up and dice, potions and repair carry the load.
* Delve loot is the one faucet with no ceiling (hoards are floor x 11): a very deep, well-geared party is the
  case to watch live. The model caps parties at 3 + 2 floors per gear tier, so it does not test that.
* Rank spread (F to S) is NOT modelled.
