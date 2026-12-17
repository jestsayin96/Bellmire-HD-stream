# A1 - credit audit (Chronicle lines, gold, XP, loot)

Rule: nothing is written to the Chronicle, paid or credited unless the real event visibly happened (a real body or creature doing it).

## Fixed (were unseen)
| Source | Problem | Fix |
|---|---|---|
| wildlife.gd `_exchange`/`_die` ("savages X on the road", "slew a wolf ... gold") | A beast far from the camera was hidden and its animation switched off, but kept fighting a hero and paying out. The hero never swung. | An engaged beast is always drawn and animated. The hero faces it and plays a class swing (`swings.gd`) before each blow; no swing on screen, no blow, no pay. |
| errand.gd (jobs board) | Timer only: any job paid after 5 min with nobody seen doing it; persisted jobs paid at boot; "town folk" finished jobs for pay in the Chronicle with no body at all. | Every job is work the body is seen doing (trades at their place; carry/message/help at the market). Pay needs 150 s of seen work. Unseen NPC job claims removed. A job waits for a hero who is below. |
| twitch redeem "send my hero fishing" | Fish were caught for a hero who was in the dungeon. | Held until the hero is on the surface (`fish_pending`), then the hero walks to the docks. The Angler is freed if its holder is hidden. The viewer is told. |
| scout.gd | Dice roll after a 10 min timer: no scout, +gold on reading the report. | The scout is a body that walks out, keeps watch, walks home. The report and pay come only when the body is home, and list what was really near the watch. |
| training_ground.gd lessons | +2 gold per lesson command with nothing shown. | The hero's body drills for 4 s (class swings), then the lesson is credited. |
| delve.gd floor find ("searches ... turns up N gold") | Gold with no visible action. | The finder plays the stoop animation, the coin rings and the sum floats up when it is credited. |

## Checked and backed by a visible event (no change)
- delve.gd monster kills, boss fights, chest searches (the chest prop opens), traps, falls; raids.gd raiders and defenders (real bodies); rally.gd (the hero must be on the sand and swing); dragon_event.gd; strays.gd (the creature spawns before the line); angler.gd catches (the hero is on the dock casting).
- bank/inn/exchange/viewer_shop/crafting/bank deposits and purchases: a viewer's own action that moves their own gold; the hero walks to collect.
- twitch_eventsub.gd lines: real channel events (cheer, sub, raid, hype train, prediction, vote). The reward effects fire as they are announced.
- economy.gd / growth.gd: the town's own books and building (real buildings go up). Stock lines ("The granary is running low") are the town's real stock.
- notables.gd / harbinger.gd / E3PO: real NPC bodies doing the thing.
- hero_autonomy.gd: buys and takes jobs through the paths above (so they are now seen).

## Rule going forward
A new feed line or payout must be called from the code that performs the visible action, after it, never from a timer alone.
