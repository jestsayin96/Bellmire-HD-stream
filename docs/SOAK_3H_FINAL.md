# 3-hour soak on the "final" build, 18 Dec (08:58 to 11:59)

Commit `487b8079`, isolated test folder, saving off, ledger on, no Twitch. One run, no restart.

## Verdict: not safe to stream on that build. Heroes still got stuck.

**Blocker: heroes stranded on the way to the scar.** The watchdog added last night did not cure it.

| hero | longest stall |
|---|---|
| hero A | waiting at the scar mouth, minute 52 to the end |
| hero B | "on the road", minute 66 to the end |
| hero C | "on the road", minute 132 to the end |
| hero D | "on the road", minute 130 to the end |

**Cause (found with a state tracer after the soak):** while a raid alert is on, a hero who is walking to the scar was
treated like a townsperson: they ran indoors and were hidden. The walk "ending" at that doorway counted as arriving at
the scar, and nothing un-hid them afterwards.

**Fix:** heroes never flee; a hero sent out from indoors steps out; the watchdog now also re-lists a hero who is
"waiting at the mouth" but on no muster list. See "Proof of the fix" below.

## Frame rate and spikes

You played another game from 10:42 to 11:23. That window is excluded from judgement.

| | outside the window (138 min) | inside (42 min, not judged) |
|---|---|---|
| Average FPS | 88 (lowest minute 55) | 60 (lowest 36) |
| Lowest 1%, average | 31 | 21 |
| Lowest 1%, worst minute | 17 | 11 |
| `[FRAME-SPIKE]` | 15 | 3 |

`[HITCH]` (over 0.5 s): none, against 15 last night. Spikes are 50 to 73 ms while a dungeon floor is built.

## Errors, stalls, credit

- No crash, no script error, no parse error, no lost graphics device; no freeze (every minute logged).
- Credit without events: none found. Gold, XP and kills moved only for heroes in or near a fight; the stuck heroes
  earned nothing while stuck.
- One failed muster.

## Memory

| | start | end |
|---|---|---|
| Engine memory (MB) | 819 | 970 |
| Video memory (MB) | 4286 | 4736 (peak 4769) |
| Nodes | 48840 | 51212 |
| Townsfolk | 71 | 96 |

No orphan nodes. Video memory still rises with the population; levelling off is not proven.

## Events

| event | worked / tried |
|---|---|
| Raid warned, raid | 6 / 6 |
| Cart trip, market festival, arena rally, dragon, hero-return festival | 6 / 6 |
| Grand festival, muster | 5 / 6 |
| Pet following | 4 / 6 |
| Wild fight | 3 / 6 |
| Delve (solo) | 1 / 2 |
| Errand, fishing | 0 / 2 (the heroes used were stuck) |
| Coven job paid | 0 / 6 (stuck) |
| Porter crate | 0 / 6 (known false alarm: porters walk in step) |

## Also found
- Grass grew over the arena sand and the swamp pools: a building clearing its yard rewrote the grass keep-out list
  and dropped them. Fixed.

## Live save files
Roster, reputation, gold sinks, town stats and guilds: same SHA-256 as before.

## Proof of the fix
Two 14-minute traced runs of the same triggers, at 3x game speed, after the soak.
1. With heroes no longer fleeing: no hero hidden or fleeing on the road. It showed a second cause: defence duties can
   leave "stay" set on a hero who still holds a route, so they stand still and the watchdog read that as walking.
2. With the watchdog judging by movement: every hero on the road kept moving; two heroes pinned on purpose walked on;
   errands and fishing completed; no script error. The self-test (13 groups) had no errors or failures.

**Not proven:** a second full 3-hour soak on the fixed build. It is owed, and will run after the Phase A to D work.
