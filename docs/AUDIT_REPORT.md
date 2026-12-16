# Audit report (brief: docs/GAME_MECHANICS_BRIEF.md, Dec 16)

Screenshots are in `renders/audit/` (not committed). Realistic bodies are the default since 2ab65959, so
they are what the shots show; one chibi spot-check is at the end. Taken with `tools/_audit.gd` inside a
normal launch with `JESTS_NO_TWITCH=1` (no chat, no hub publish).

## Part A

| item | verdict | what the screenshot showed |
|---|---|---|
| A1 town at tiers 1 / 5 / 9 / 15 | PASS | a1_aerial_*, a1_*_lv*, a1_*_top: hall, chapel, workshop, barracks grow with the level; nothing floating or buried |
| A1 b031 / b035 and two other lots | FIXED | the lots were bare: houses reaching a road were deleted; they are now stepped back (a1_b031_plan, a1_b035_plan). The other 13 bare lots are shop yards, cleared on purpose |
| A2 stalls look empty | FIXED | a2_stall_*: counters were 1-3 items sunk into the wood, 9 of 12 had no keeper; now stocked by trade, goods at the corners, keeper at each (the market-row slot excepted) |
| A2 grass through the square | FIXED | toon grass grew through the cobbles (mask only covered the old circle) |
| A2 NPC stalls opening/closing | N/A | `shop_life.gd` returns early: `NPC_ADVENTURERS` is false (FX-56, viewers are the only adventurers) |
| bubbles from far up | FIXED | a1_aerial_*: full-size bubbles buried the town; they now end at 95 m |
| A3 arena and rally | FIXED | a3_rally_*: 15 heroes on the sand, the beast holds the ring. Grass grew across the sand; every rally beast was a skeleton tagged "marrow hewer" (now the named lord's body) |
| A3 ore rocks, groves, camp work | PASS | a3_ore*, a3_job_*: miners and woodcutters swing, hunters and camp fighters strike. Heroes mine and chop with their own weapon, not a pick or axe |
| A3 bandit camps | FIXED | a3_campclose*: tents were flat brown prisms; now canvas tents with flaps, poles and pegs |
| A3 raid from a camp | PASS | a3_raid_march*: bandits run from the camp toward town |
| A3 Mire, woods, Old Footing, Shadow Guild, bridge, ford | PASS | a3_the_*, a3_bridge, a3_ford: all built, seated on the ground, roads meet them |
