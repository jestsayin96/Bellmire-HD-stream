# THE WATCHTOWER TIER LADDER - t1 timber / t2 rubble + hoarding / t3 ashlar
ART lane, 5 Dec 2026, 07:3x-08:xx CT firing. Generator `tools/art/towergen.py`.
Renders `renders/art/tower/`. Meshes `assets/buildings/town_tower_t{1,2,3}.glb`.

## WHY THE TOWER
`docs/art/TOWN_WALL_TIERS.md` named it: "`_tower()` and `_gatehouse()` are separate
procedural geometry ... at t3 a bright ashlar wall will meet grey procedural
towers. That is a visible mismatch and it is the next item." `town.gd:_guard_tower`
draws every watchtower (two in the garrison, one at the bridge) as the same plain
boxes at every town level. Of the 27 ladders shipped, this is the first that is
not a building plot: it is what the wall's ladder was missing.

## ENVELOPE = `_guard_tower`, READ NOT GUESSED (TOWER_H 11.0)
Shaft 4.6 sq, buried 1.0, to z 11.0. Corbel 5.8 sq x 0.7. Twelve merlons 0.9 x 1.0 x 0.9
on the 2.6 m ring (so the true footprint is +-3.05, not +-2.9: my first gate used the
corbel and was RED on t3 until I measured the merlon ring). Door 1.4 x 2.4 on the front,
arrow slits at z 4.5 and 8.0 on all four faces. Pennant pole and glow stay engine code.
Origin = tower centre, ground at z 0. Front door is on Blender -Y = glTF +Z.

## THE LADDER (WEAR IS THE VARIABLE)
| tier | read | top | luminance (opaque px, above ground line) | tris | glb |
|---|---|---|---|---|---|
| t1 | lashed timber frame on an earth bank, mixed plank infill, three grey repair planks over a gap, leaning ladder, open rail platform with a snapped rail, NO stone, NO merlons | 12.09 | 0.374 | 3356 | 186 KB |
| t2 | undressed rubble to 8.6 with a coping, one pale new stone, timber hoarding under a shingle hip roof | 12.20 | 0.483 | 4638 | 250 KB |
| t3 | twenty coursed ashlar lifts in two tones, string course, corbel stones, the engine's corbel and twelve merlons, dressed slit surrounds, lintel and jambs, studded door | 12.70 | 0.615 | 5268 | 283 KB |

Tops rise t1 < t2 < t3 and value rises t1 < t2 < t3 (both asserted in the generator).
A tier-1 tower is lower than a tier-3 one on purpose: a timber watch platform IS lower.

## FIT PROOF
Rendered from the RE-IMPORTED `.glb` (what the engine loads), ground as the body, Knight
as the scale figure.
- Side by side, three tiers: `_ladder_front.png`, `_ladder_3q.png`, `_ladder_side.png`,
  `_ladder_back.png`.
- Each tier front/side/back on the ground: `t{1,2,3}_{front,side,back}.png`.
- Each tier beside the Knight at the door: `t{1,2,3}_hero.png`.
Looked at, worst case first (t1 side and back - the timber face with no door and the
ladder): the ladder reads against the +X face, the rail platform is open sky only above
the deck, the core is solid behind the planks (no see-through).

## BLANK-AND-BORDER CHECK
Every PNG asserted > 20,000 opaque px. Every `_nogr` shot (subject only, ground hidden)
asserted ZERO border pixels. Result: GREEN, `_report.json` verdict GREEN, 0 errors.
Gates that went RED on the way and were fixed (kept in the generator):
1. join dedups identical materials, so the "lost a material" gate compared parts to
   surfaces and was wrong - now compares to unique materials;
2. t1 earth lumps overran the footprint (+3.16) - pulled in;
3. `T.aim_cam` assumes a landscape frame; in portrait it cropped roof and plinth
   (ortho_scale spans the longer side) - the generator rescales for portrait;
4. neighbouring towers entered the single-tier frame and touched the border - hidden.

## WHAT THIS PROOF DOES NOT COVER
- Not seen in the engine. No Godot run, so material colour under Godot's lighting is
  unproven (same caveat the wall ladder carries).
- No `.glb.import` siblings yet - a Godot import run creates them.
- Terrain slope: `_guard_tower` sinks the shaft 1.0 m below `height_at`; the mesh buries
  1.0 m the same way, but a steep plot would show more plinth.
- Gatehouse (`_gatehouse`, the arch box over each gate gap, and `_tower(gate=true)`
  cylinders at the gates) is NOT done - next item.

## WIRING THE GAME BUILD MUST DO (art does not touch .gd)
In `town.gd:_guard_tower(p)`: replace the shaft / corbel / merlon / door / slit boxes
(lines ~5980-5999) with an instance of `res://assets/buildings/town_tower_t{1,2,3}.glb`
at `Vector3(p.x, g, p.z)` (origin at ground, mesh already buries 1.0 m). Keep the pennant
and `_glow` code as they are (pennant pole top 15.7 clears the t3 merlons at 12.7; the t1
deck rail tops out at 12.09). Tier by town level using the same split as the wall ladder.
Keep `_objs.append([cv, 4.0])` as is: the footprint is within the 4.0 m clear radius.
Do not set `material_override` on the instance; the meshes carry 5-7 surfaces.
