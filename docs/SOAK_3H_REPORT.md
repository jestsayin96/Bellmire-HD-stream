# 3-hour soak, 18 Dec (00:12 to 03:12)

Isolated test folder, saving off, no Twitch. One run, no restarts, no crash. Six heroes from a copy of the roster;
every event triggered in a 30-minute cycle.

## Verdict: not safe to stream on that build. The blocker is now fixed.

**Blocker: heroes got stuck.** After about half an hour all six were stuck "on the road to the scar" or "waiting at
the scar", for up to 170 of 180 minutes. A stuck hero cannot delve, run errands, fish or take Coven jobs.

| cause | fix |
|---|---|
| The dragon's call to arms took heroes who were walking to the scar, and cancelled the walk | Heroes bound for the scar are no longer called; the last leg of the walk now counts as an errand so nothing else takes them |
| A walk lost any other way was never noticed | A watchdog sends the hero again; after three tries they are placed at the mouth |
| A party delve held back by a raid was never tried again | The muster re-arms and goes when the raid ends |
| A solo delve held back by a raid was never tried again | It is remembered and goes down when the raid ends |
| A recall (teleport) left "already going down alone" set | The recall clears every "on the way" list |

**Checked after the fix** (6-minute run, test folder): two solo and four party delvers, a dragon and a raid on top of
them, two walks cancelled on purpose. All six reached the scar, went down and came home. The watchdog acted only on
the two cancelled walks. **Not checked:** the raid-hold path (no raid was live at the moment of going down), the
recall path, and a second long soak.

**Second fix: pay for a fight nobody saw.** A hero gained wild-beast gold and XP while not visible. A beast fight now
needs the hero on screen, as well as the beast.

## Memory and video memory

| | start | 1 h | 2 h | end |
|---|---|---|---|---|
| Engine memory (MB) | 819 | 923 | 947 | 961 |
| Video memory (MB) | 4288 | 4456 | 4555 | 4663 |
| Process private memory (MB) | 5649 | about 6590 | 6673 | 6764 |
| Nodes | 48864 | 49414 | 50239 | 51224 |
| Townsfolk | 71 | 74 | 87 | 99 |

No runaway and no orphan nodes. Video memory rose steadily at about 100 MB an hour while the town's population rose
from 71 to 99; whether it levels off once the population stops growing is **not proven**. A six-hour stream would
add about 0.6 GB.

## Frame rate

| | |
|---|---|
| Average | 80 FPS (about 85 in the first hour, 75 in the last) |
| Lowest 1%, average of the minutes | 29 FPS |
| Worst | 00:13 to 00:14: fifteen pauses of 0.6 to 2.1 s, in the first two minutes only |
| Later dips (lowest 1%) | 16 FPS at 02:39 (festival) and 02:54 |

- Start-up pauses: cause not found. They did not recur in the later cycles or in the 6-minute run.
- `[FRAME-SPIKE]`: 12, all 50 to 74 ms while a dungeon floor was being built.
- `[HITCH]` (over 0.5 s): 15, all in the first three minutes.

## Errors and warnings

No script errors, no parse errors, no graphics device loss.

| count | what | state |
|---|---|---|
| 577 | `[COLLISION-BLOCKED]` (537 soft, 40 hard) | normal crowding |
| 109 | lookout bell warnings | expected, not errors |
| 57 | `[PATH-ABANDON]` (crier 10, guard 9, hero 7, child 5, others) | open; the hero cases are covered by the watchdog |
| 41 | HUD overlay traces from three script paths | open, cosmetic |
| 39 | "HudDock: no home" for a temporary panel | open, cosmetic |
| 20 | renderer "material is null" around hit effects | open, engine message, no crash |
| 9 | standing-spot check: furniture 0.4 to 1.5 m from the crier, priest, bard or beggar | open; the spots flagged are not their fixed posts |

## Events

| event | worked / tried | note |
|---|---|---|
| Muster at the scar | 6 / 6 | |
| Raid warned, raid | 6 / 6 each | |
| Dragon attack | 6 / 6 | |
| Arena rally | 6 / 6 | |
| Cart trip | 6 / 6 | |
| Market, grand, hero-return festival | 6, 5, 5 / 6 | |
| Wild fight | 5 / 6 | |
| Pet following | 3 / 6 | misses were heroes who were stuck or away |
| Delve (solo) | 1 / 2 | only tried when a hero was free, which was rarely |
| Errand finished | 0 / 2 | heroes stuck or away |
| Fishing | 0 / 2 | heroes stuck or away |
| Coven job paid | 0 / 6 | the hero used for it was stuck |
| Porter set a crate down | 0 / 6 | false alarm: the three porters walk in step, and a trip takes minutes. The short run saw a crate set down |

Errands, fishing and Coven jobs have **not** been re-proven since the fix.

## The live save files

All five (roster, reputation, gold sinks, town stats, guilds) have the same SHA-256 as before the soak.
