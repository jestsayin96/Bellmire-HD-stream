# THE GATEHOUSE TIER LADDER - t1 timber / t2 rubble + hood / t3 ashlar + portcullis
ART lane, 5 Dec 2026, CT firing after TL-134. Generator `tools/art/gategen.py`.
Renders `renders/art/gate/`. Meshes `assets/buildings/town_gatetower_t{1,2,3}.glb` and
`assets/buildings/town_gatespan_t{1,2,3}.glb` (six GLB). No packs used: all authored.

## WHY
`TOWN_TOWER_LADDER.md` ended with "Gatehouse ... is NOT done - next item". `town.gd:_tower(gate=true)`
draws a plain cylinder (r 2.5, to WALL_H+5.0, red cone roof) at each end of every road gap and
`_gatehouse()` draws one flat box over the gap (w x 2.6 x 2.2 at z 6.6). At t3 a bright ashlar wall
and ashlar watchtowers would meet two grey cylinders and a slab. This closes that.

## TWO MODULES (the gap width varies, so one mesh cannot fit)
- `town_gatetower_tN.glb`: origin = tower centre, ground z 0. Used twice, once per gap end.
  Footprint +-3.15 (the roof ring), z -1..14.5.
- `town_gatespan_tN.glb`: origin = gap midpoint at ground. Authored 16.0 m (tower inner face to inner
  face when the towers stand 21.0 m apart centre to centre). 8 m road opening. Footprint x +-8.15,
  y +-1.40, z -1..8.6. The engine scales local x by (gap - 5.0)/16.0 (0.9..1.1 is invisible).
  Local +X runs along the gap. Front = Blender -Y = glTF +Z.

## THE LADDER (WEAR IS THE VARIABLE)
| tier | towers | span |
|---|---|---|
| t1 | lashed timber on an earth bank, mixed planks, grey repair boards, ladder, open rail deck, NO roof, NO stone | two palisade stubs of leaning stakes, timber lintel beam on two posts, rails through the stakes. Tops 5.06 |
| t2 | undressed rubble, one pale new stone per tower, coping, timber hoarding, shingle hip roof | rubble stubs with coping, timber lintel under a relieving arch, shingle ridge hood over the passage. Tops 6.79 |
| t3 | twenty coursed ashlar lifts in two tones, string course, corbel, 12 merlons, studded door, red tile cone | ashlar stubs, string course, merlons, dressed voussoir arch with keystones, RAISED portcullis (tips show), gate leaves folded back, iron straps. Tops 8.60 |

- tower_t1 | top 10.89 | tris 3376 | 188 KB | x -2.95..2.89 y -2.75..2.80 z -1.00..10.89
- tower_t2 | top 13.60 | tris 5106 | 275 KB | x -2.95..2.95 y -2.95..2.95 z -1.00..13.60
- tower_t3 | top 14.10 | tris 5072 | 273 KB | x -3.05..3.05 y -3.05..3.05 z -1.00..14.10
- span_t1 | top 5.05 | tris 2288 | 125 KB | x -8.01..8.01 y -1.18..1.12 z -0.55..5.05
- span_t2 | top 6.79 | tris 3936 | 212 KB | x -8.00..8.00 y -1.05..1.05 z -1.00..6.79
- span_t3 | top 8.60 | tris 5262 | 283 KB | x -8.00..8.00 y -1.17..1.17 z -1.00..8.60

Luminance of opaque pixels above the ground line, front shot: {"t1": 0.3641, "t2": 0.4809, "t3": 0.5956} (rises t1<t2<t3).

## THE FIT PROOF (ground is the body; the knight stands IN the passage)
Each tier assembled as the engine will place it (tower, span, tower at +-10.5) and rendered front,
three-quarter, side, back, plus the hero at 1.8 m scale walking the 8 m opening (clear height about 4.5 at
t1, 4.05 at t2 (timber lintel soffit), 4.9 at t3, so he passes with room). Three tiers side by side: `_ladder_front/3q/side/back.png`.
Per tier: `tN_front/3q/side/back.png`, `tN_hero.png`.

## THE BLANK AND BORDER CHECK
Every PNG asserted for opaque pixels (>=20000) and, for the `_nogr` variants, ZERO border pixels.
Result: 7 no-ground renders, min opaque 107152, max border 0.
Envelope gate (footprint, z range, top rising t1<t2<t3, material count survives the join, GLB export,
re-import mesh count) GREEN. Two real faults caught and fixed during the run: span t1 earth bank and
rails overran the 16.3 m envelope by 0.05-0.2 m; the t2 hood slabs were tilted as a valley, not a ridge.

## WHAT THIS PROOF DOES NOT COVER
- Not seen in the engine: no Godot run, so material colour under Godot lighting is unproven.
- No `.glb.import` siblings yet (a Godot import run creates them).
- The t2 hood is a thin ridge of two slabs: reads as a shingled cover, not a gabled roof.
- Terrain slope: the gate towers sink 1.0 m; a steep plot shows more plinth. Span foot is flat at z 0.
- The span is authored for ~21 m gaps. Gaps outside 19..23 m need the engine to scale more than 10%.

## WIRING THE GAME BUILD MUST DO (art does not touch .gd)
In `town.gd:_tower(p, gate)` when `gate` is true: instance `res://assets/buildings/town_gatetower_t{1,2,3}.glb`
at `Vector3(p.x, g, p.z)` instead of the cylinder and cone (origin at ground, mesh already buries 1.0 m).
In `_gatehouse(a, b)`: replace the box with `town_gatespan_t{1,2,3}.glb` at the gap midpoint, ground height
`max(height_at(a), height_at(b))`, yaw `atan2(-d.z, d.x)`, local x scale `(w - 5.0) / 16.0`, and drop the
`w < 26.0` box. Tier by town level with the same split as the wall ladder. Do not set `material_override`.
