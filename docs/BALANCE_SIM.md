# Economy model, old rules against new

`python tools/_balance_sim.py`. A model on the game's constants, not a run of the game. Assumptions per active hour: 5 delves (40% in a party of four), 4 jobs, 1 beast; 20 stream days a month, a viewer turns up half the time for 1 to 4 active hours. Viewers: 40% never spend, 40% spend a little, 20% spend every trip.

## Purses after one month

| viewers | rules | median purse | idle | casual | engaged | share of income leaving | median level |
|---|---|---|---|---|---|---|---|
| 10 | old | 24802 | 21163 | 24727 | 48652 | 7% | 17 |
| 10 | new | 319 | 339 | 299 | 316 | 99% | 14 |
| 50 | old | 24088 | 22100 | 34155 | 24724 | 6% | 17 |
| 50 | new | 309 | 325 | 302 | 274 | 99% | 14 |
| 200 | old | 39547 | 44459 | 34155 | 44234 | 5% | 21 |
| 200 | new | 316 | 331 | 306 | 322 | 99% | 13 |

## Active hours to reach a level (target: 5 at about 3, 10 at about 15, 20 at about 60)

| level | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 20 | 30 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| old | 1.0 | 2.0 | 4.0 | 5.0 | 6.0 | 7.5 | 9.0 | 10.0 | 12.0 | 25.0 | 46.0 |
| new | 1.0 | 1.0 | 2.0 | 3.0 | 4.0 | 6.0 | 8.0 | 10.0 | 13.0 | 58.0 | 176.0 |

## Active hours to each letter rank

| rank | E | D | C | B | A | S |
|---|---|---|---|---|---|---|
| old | 1.0 | 4.0 | 6.0 | 9.0 | 13.0 | 17.0 |
| new | 1.0 | 3.0 | 6.0 | 8.0 | 13.0 | 17.0 |

## Per hero per active hour, by source (casual hero, first 40 hours)

| old rules | gold/h | XP/h |
|---|---|---|
| beasts | 3 | 3 |
| delve kills | 1067 | 2134 |
| dice | 10 | 0 |
| errands | 58 | 0 |
| floor cleared | 0 | 540 |
| hoards and chests | 1256 | 0 |
| **total** | 2395 | 2679 |

| new rules | gold/h | XP/h |
|---|---|---|
| beasts | 3 | 0 |
| delve kills | 431 | 557 |
| dice | 3 | 0 |
| errands | 31 | 18 |
| floor cleared | 0 | 196 |
| hoards and chests | 838 | 0 |
| **total** | 1308 | 773 |

## Deep party ceiling: gold per member from one delve, party of four, average

| floor reached | 5 | 10 | 15 | 20 |
|---|---|---|---|---|
| old | 207 | 629 | 1264 | 2114 |
| new | 137 | 418 | 770 | 1186 |
