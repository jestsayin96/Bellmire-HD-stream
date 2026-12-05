# WORKSHOP SIGNATURE PASS (30 Nov 2026, art lane)

Signature: THE WORKSHOP MAKES THINGS, AND YOU CAN SEE THE WORK. Content names the forge, the signs and the hall; nothing showed the stock each trade works in. Wear tracks tier by COUNT, TIDINESS and COLOUR.

- t1 (Smith's Shed): a water quench tub beside the anvil, three slumped charcoal sacks and a loose coal heap under the high back edge, three iron bars leaned on the back post. All on the pad, clear of the anvil, hearth and posts.
- t2 (Craft Row): each shop's own stock against its wall. Mason: a stack of cut stone beside the door row (front bay 3). Carpenter: seasoned planks stickered on three bearers, west flank. Smith: a tyred cart wheel against the east wall and two hooped barrels. Four charcoal sacks in a row at the back.
- t3 (Guildhall): finished work racked square and off the ground. West flank: sandstone ashlar in four diminishing courses, then eight layers of planks on bearers. Back band: two hooped quench barrels and three standing charcoal sacks. Nothing leans, nothing slumps.

All props are procedural (workshopgen.py `signature()`), no pack assets added, so no licence concern. Everything stands inside the plot (x +-4.976, y -7.0151..7.1171) and outside the engine's forecourt props. Props are in the `dress` group, so no spec-breach gate is touched. All gates GREEN: footprint, plot, door leaf (x and y), front line, banner support.

Defect found by looking: on the first render t3's ashlar was the same pale grey as the plinth beside it and the stack vanished from the west flank. Fixed with one change: t3 ashlar tinted to warm sandstone (0.80, 0.72, 0.58 of the plinth value). Re-rendered, separates cleanly.

Fit proof: renders/art/town/workshop/ per tier front/side/back/three_quarter, `_tiers_side_by_side.png`, and `_west_flank_t3_t2.png` (the flank the sheet camera cannot see; script tools/art/_ws_west_look.py). Every PNG has opaque pixels (150k to 478k) and zero subject pixels on the frame edge.

Wiring: none. Same glb names; the game build picks the new meshes up on pull.
