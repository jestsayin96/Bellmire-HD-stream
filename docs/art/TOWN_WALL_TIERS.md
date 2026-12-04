# THE TOWN WALL TIER LADDER - t1 palisade / t2 rubble+hoard / t3 cut stone
ART lane, 29 Nov 2026, 10:34 CT firing. Generator `tools/art/wallgen.py`.
Renders `renders/art/wall/`. Meshes `assets/buildings/town_wall_t{1,2,3}.glb`.

## WHY THE WALL AND NOT A SEVENTEENTH BUILDING
Sixteen `town_*_t1/t2/t3` families ship and all sixteen are BUILDINGS - things
a viewer sees one of. The wall is the only thing on the screen a viewer sees
ALL of, at every framing, because it closes the horizon behind every other
building. `town.gd:_build_wall` draws it as a MultiMesh of DEFAULT `BoxMesh`
blocks with a `_stone()` override plus two small merlon boxes - **identical at
town level 1 and level 12.** Standing order 1 says the town must visibly grow;
the largest silhouette in the shot has never grown at all.

## THE ENGINE'S ENVELOPE IS THE SPEC, AND IT WAS MEASURED, NOT READ
`_build_wall` instances `BoxMesh.new()` with no `size` set, through
`basis.scaled_local(Vector3(L, hi - lo, WALL_T))`, WALL_T 1.6, WALL_H 5.0,
`hi = max(terrain) + WALL_H`, `lo = min(terrain) - 1.0`, `L = chord + 0.25`.
**A default BoxMesh is not documented in town.gd and the whole spec rests on
it**, so the Godot lock was taken for 15 seconds at 10:40:29 CT and it was
printed: `BOXMESH_DEFAULT_SIZE=(1.0, 1.0, 1.0)`, AABB -0.5..+0.5. A factor of
two there would have shipped a wall twice the right size **with every render in
this delivery still looking correct**, because every render is of my geometry
at my scale. That is the one number no picture of mine could have caught.

So: authored in world metres (x -1.625..1.625 along the wall, y -0.8..0.8
thickness, z -1.0..5.0 with terrain at 0), then exported with the inverse of
(3.25, 1.6, 6.0) baked about the box centre. The mesh fills [-0.5,0.5]^3 and
the engine's existing transform puts it back in metres **with no arithmetic
changed in town.gd**. Blender X -> Godot X, Blender Z -> Godot Y, Blender Y ->
Godot Z: asserted by the reconstruction gate, not assumed.

**NOTHING LEAVES THE ENVELOPE.** The footprint, nav and collision are not
art's, and standing order 1 is a footprint order. The tiers differ in what
fills the block, never in what it occupies. The first draft overran in five
places and the envelope gate caught all five.

## THE STRETCH IS REAL AND ITS RANGE IS MEASURED
The ellipse is sampled at equal PARAMETER, not equal arc, so the chord runs
from ~az*dt to ~ax*dt. Walked with town.gd's own sampling:

| plot spread | ax | az | n | L min | L mean | L max | x-stretch |
|---|---|---|---|---|---|---|---|
| m=0.45 | 85.5 | 64.8 | 158 | 2.828 | 3.252 | 3.648 | 0.87 - 1.12 |
| m=0.60 | 109.6 | 82.1 | 201 | 2.816 | 3.261 | 3.676 | 0.87 - 1.13 |
| m=0.80 | 141.8 | 105.1 | 259 | 2.800 | 3.261 | 3.690 | 0.86 - 1.14 |
| m=1.00 | 174.0 | 128.1 | 318 | 2.782 | 3.252 | 3.688 | 0.86 - 1.14 |

So every segment is stretched in x between 0.86x and 1.14x of nominal. The
detail is chosen to SURVIVE that: upright stakes, posts and merlons only widen,
which no eye reads at stream distance. **A carved relief or a round arch would
not survive it and is deliberately absent.** Both ends of the range are
rendered: `_ladder_sheet_compressed` (chord 2.82) and `_ladder_sheet_stretched`
(chord 3.68).

## THE THREE TIERS - WEAR IS THE VARIABLE (Mr. E's art rule 2)
| tier | reads as | top | tris | glb | value |
|---|---|---|---|---|---|
| t1 Stake Wall | split logs on an earth bank, lashed, tops cut to a point | 4.886 m | 590 | 0.065 MB | 0.364 |
| t2 Rubble and Hoard | undressed stone to the walk, timber hoard above, one stone replaced | 4.725 m | 270 | 0.031 MB | 0.425 |
| t3 Cut Stone | eight coursed lifts, string course, crenellations | 5.000 m | 102 | 0.012 MB | 0.588 |

Tier 1 is LOWER than tier 3 on purpose - a palisade is not as tall as a stone
curtain - so the ladder is judged `growth="free"` (richness), not monotonic
height. The value column is the read that survives stream distance, where hue
and detail are both gone.

## THE GATES, AND WHAT EACH CANNOT SEE
1. **ENVELOPE** - no vertex outside the block the engine draws, and the mesh
   must SPAN the segment in x or it would tile with gaps. Caught 5 overruns.
2. **RECONSTRUCTION** - unit * nominal must equal the authored design in all
   three axes. This is what catches a wrong AXIS MAPPING as well as a wrong
   scale. Cannot see whether the design itself is sane.
3. **RE-IMPORTED UNIT BOX** - the sheet instances the EXPORTED .glb, re-read
   off disk, and asserts it is still the unit cube. Caught the glTF Y-up root
   being dropped, which laid every segment on its side.
4. **HERO RATIO, AT ZERO ELEVATION** - the wall's height in pixels against the
   hero's. **This is the gate that was missing**, see the fault log below. It
   is measured at el=0 because an ortho camera is depth-independent there; at
   el=13 the arc curves away and the far segments sit higher in frame,
   inflating the ratio ~35%. Widening the tolerance to admit that number would
   have been tuning the gate to pass my own render.
5. **VALUE LADDER** - mean luminance per tier, monotonic, step floor 0.040.
   `ladder_gate`'s own docstring says it cannot see "colour, value or material
   separation between tiers" - the one thing the ladder is actually read by.
   My eye caught the first draft's pale-tan hoard reading BRIGHTER than the
   stone beneath it; this gate is that catch turned into a number.
6. **ARCS DISJOINT** - the three arcs must not overlap in x, or every
   with/without number measures two arcs at once. Caught exactly that.
7. blank / border / per-tier subject-seen (RED ON EMPTY) / hero-seen /
   `ladder_gate` / glb size, all from `townlib`.

**SOLIDITY IS NOT MEASURED ABOVE z=4.05 AND MUST NOT BE** - the embrasures
between merlons are open sky on purpose, so a see-through test over the
crenellation band would fail the one tier that is correct.

## THE FAULT LOG - THREE GREEN SHEETS THAT WERE WRONG
Kept because each one names a hole that is now closed.
1. **Pass 1:** the source objects were `hide_render`ed before copying, so every
   copy inherited it and **the sheet had no wall in it at all**. t2 and t3 still
   reported "seen" with six-figure pixel counts, because the per-tier loop was
   switching earlier tiers back on - the "without" image had become the "with".
   Caught by RED ON EMPTY on t1 only; the other two were false green.
2. **Pass 2: VERDICT GREEN, AND THE WALL WAS 38 METRES TALL.** The design-scale
   geometry was fed the engine's scale a second time, squaring it. Blank,
   border, distinctness, the ladder scale floor and "hero seen" ALL PASSED -
   because not one of them compared the wall to the hero, who was standing
   right there in the frame at 57 px. Gate 4 exists because of this.
3. **Pass 3:** clearing the glTF parent without baking the world matrix laid
   every segment on its side. Gate 3 exists because of this.

## WHAT THIS PROOF DOES NOT COVER - SAID BEFORE THE NUMBERS
- **THE VERTICAL STRETCH.** `hi - lo` is `6.0 + |terrain delta|` across the
  chord and that delta cannot be measured from Blender - it needs town.gd's own
  `height_at` along the real ellipse. Every render here is on FLAT ground at
  exactly 6.0. A 1 m delta stretches the stakes, posts and merlons 17% taller.
  **This is the one distortion no picture in this delivery shows.**
- **THE ENGINE'S MATERIAL.** `_build_wall` sets `material_override` on the
  MultiMeshInstance. Left in place it paints all three tiers one grey and
  **erases the entire ladder**. No render of mine can show that, because my
  materials are mine. See the wiring note.
- **THE GATES AND THE TOWERS.** `_tower()` and `_gatehouse()` are separate
  procedural geometry and are untouched: at t3 a bright ashlar wall will meet
  grey procedural towers. That is a visible mismatch and it is the next item.
- **THE STRETCHED SHEET IS RED ON TWO MEASURES AND I AM NOT SILENCING EITHER.**
  (a) the ladder scale floor reads 0.155 against a floor of 0.16 - that is the
  wider arc pushing the framing out, a property of the sheet and not of the
  asset; (b) t2 and t3 are within 3% on silhouette AREA. The second is the
  honest one to sit with: **t2 and t3 do not separate by area, they separate by
  value** (0.425 vs 0.588) and by detail. If the house wants area separation
  too, t3 cannot grow - the envelope is fixed - so t2 would have to shrink.
- **THE SEAM BETWEEN SEGMENTS** is real and instanced with the engine's own
  maths, but only at m=0.60 and flat ground. On the clean t3 ashlar the yaw
  step between segments shows as a slight vertical jog at the joints.

## WHAT I CAN SEE IN THE SHEET AND DO NOT LIKE
An honest list beats a clean one. From `_ladder_sheet_compressed.png`:
- t3's ashlar is very near-white; it reads closer to paper than to stone, and
  the course lines barely separate at this distance.
- t2's rubble face stones read as pale flecks and scratches rather than as
  undressed stone, and **the one replaced pale stone - the whole "patched"
  story of t2 - is invisible among them.**
- t1's earth bank reads as a shadow at the foot, not as a bank.
- t1's lashing rails are on the inner face and so nothing on the OUTER face
  says "lashed"; the stakes read as a tidy comb, and the two leaning stakes do
  not read at all.
- t2's hoard cap rail overhangs the last segment's end.
None of these is a blocker and all are cheap to fix on the next pass.
