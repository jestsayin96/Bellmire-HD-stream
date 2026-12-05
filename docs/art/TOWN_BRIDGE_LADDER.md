# THE BRIDGE TIER LADDER - t1 log and plank / t2 sawn timber / t3 ashlar arches
ART lane, 5 Dec 2026, CT firing after TL-135. Generator `tools/art/bridgegen.py`.
Renders `renders/art/bridge/`. Meshes `assets/buildings/town_bridge_t{1,2,3}.glb`. No packs used: all authored.

## WHY
`WORK_PLAN` said "next building tier ladder". Every layout family already has t1/t2/t3, so I read town.gd for what is
still primitive. `_build_bridge()` draws the one crossing of the river as a BoxMesh deck (6.4 x 0.45 x 36.0), two
BoxMesh rails and four BoxMesh piers, all one trim-sheet wood. At town level 9 the wall, towers, gate, hall and chapel
are cut stone and the way over the river is still a brown slab.

## ENVELOPE (read from town.gd, not guessed)
RIVER_W 7.0, RIVER_BANK 9.0, RIVER_BED -2.6, WATER_Y -0.9. half = 17.5, deck 36.0 long (game Z) x 6.4 wide (game X),
deck top y 0.775, rails at x +-3.0, piers at +-3.85 from the river line. ONE module per tier, origin = deck centre at
ground level, Blender Y long (glTF Z). The walking plane stays at +0.775 in EVERY tier, so no pathing change.

## THE LADDER (WEAR IS THE VARIABLE)
| tier | what it is |
|---|---|
| t1 | three round log stringers on leaning piles, mixed planks with gaps and grey repair boards, lashed pole rail on the east side, BROKEN on the west (snapped stub), earth heaps and stones at the ends. Dark. |
| t2 | squared beams on braced pile bents (6 bents), tight sawn planks in two tones, a few pale NEW boards and two new posts, kerbs, post and two-rail fence, rubble footings with coping. |
| t3 | coursed ashlar in two tones, three segmental arches (6.2 m centre, 5.0 m sides) on cutwater piers, dressed pale voussoirs, parapets with coping and end posts, sett roadway. Same deck height. |

- t1 | tris 4880 | 268 KB | x -3.08..2.97 y -17.90..17.85 z -3.21..1.78
- t2 | tris 4224 | 228 KB | x -3.08..3.08 y -18.28..18.29 z -3.18..2.01
- t3 | tris 9920 | 528 KB | x -3.50..3.50 y -18.20..18.20 z -3.20..2.26
Tops rise t1 < t2 < t3. Luminance of opaque pixels, broadside, no ground: {t1 0.275, t2 0.315, t3 0.560}.

## THE FIT PROOF (the ground is the body)
Each tier is re-imported from its GLB and set on a river built from town.gd's own constants: bed -2.6, bank smoothstep
over 9 m, water at -0.9, 6 m approach road. The knight (2.45 m) stands on the deck: end-on, broadside mid-river, and
three-quarter. Per tier: `tN_front/3q/side/back.png`, `tN_hero_front/hero_side/hero_3q.png`, each also `_nogr`.
Side by side: `_ladder_front/3q/back.png` (three tiers in one frame), `_ladder_side.png` and `_ladder_hero_side.png`
(identical frame per tier, stacked t1/t2/t3, so scale is faithful).
I LOOKED at: `_ladder_3q`, `_ladder_side`, `_ladder_hero_side`, `t3_hero_3q`, `t1_hero_3q`, `t2_hero_front`, `t3_back`.

## THE BLANK AND BORDER CHECK
50 PNGs asserted: min opaque 169,279 px (floor 20,000); 24 `_nogr` renders with ZERO border pixels. Envelope gate
(footprint, z range, material count surviving the join, GLB export, re-import mesh count) GREEN.

## FAULTS FOUND BY LOOKING (all in the harness or the first pass, fixed)
- First `_ladder_side` came out upside down: `read_png` is top-down, the pixel buffer is bottom-up. I nearly read the arches
  as bowls and the sunk plates as floating. Fixed by flipping the composite.
- Terrain was one strip for all three tiers, so the side views showed the neighbour's bank. Now one strip per tier.
- t1 rail poles were taller than t2's fence (a make-do bridge standing proud). Lowered so tops rise t1 < t2 < t3.
- t3 abutment face plates ran below the ground. Skipped below -2.4 beyond 9 m and below -1.0 beyond 16 m.

## WHAT THIS PROOF DOES NOT COVER
- Not seen in the engine: no Godot run, so colour under Godot lighting is unproven. No `.glb.import` siblings yet.
- STEP AT THE ENDS: the deck top is 0.775, the approach road plane is at ground + 0.07. That step exists in the shipped
  box bridge too. t3's stone end block reads it plainly; the game build may want to raise the last approach segment.
- t3 is 7.0 wide at the cutwaters (+-3.5) and 6.6 over the parapets against a 6.0 approach road.
- Terrain slope: the engine's real bank is not my smoothstep; the t3 abutment is sunk 1.0 m at the ends.

## WIRING THE GAME BUILD MUST DO (art does not touch .gd)
In `town.gd:_build_bridge()`, after `rz` is found: instance `res://assets/buildings/town_bridge_t{1,2,3}.glb` at
`Vector3(x0, 0.0, rz)` (no scale, no rotation: the long axis is already game Z), tier by the same town-level clock as
the wall (`TownTiers`, family `bridge`). Drop the deck, rail, post and pier BoxMeshes. Keep the approach road quads.
Add `bridge` to the layout/lore data if the tier words should speak. Walk plane is unchanged at 0.775.
