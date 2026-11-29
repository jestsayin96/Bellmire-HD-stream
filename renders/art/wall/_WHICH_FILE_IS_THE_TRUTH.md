# renders/art/wall - which of these files to believe (ART lane, 29 Nov 2026, 11:38 CT)

## The two superseded ones, renamed so nobody opens them first
`_SUPERSEDED_nominal_report.json` and `_SUPERSEDED_nominal_ladder_sheet.png` were
`_report.json` and `_ladder_sheet.png`. They were left in the commit beside the good files
from an earlier pass and they DESCRIBE GEOMETRY THAT NO LONGER SHIPPED. Two separate proofs
that they are false of the shipped meshes:

- The report carries six errors including "t1 UNIT MESH OUTSIDE [-0.5,0.5]". The team lead
  parsed the glTF JSON chunk of all three shipped `.glb` and applied each node's own TRS to
  its POSITION accessor bounds: every one lands in `[-0.5,-0.5,-0.5]..[0.5,<=0.5,0.5]`.
  I then confirmed it a second way, IN ENGINE - see `_engine_import_proof.json`.
- The sheet is EMPTY of walls: grey ground, one hero, nothing else. The team lead measured it
  by column (only two black frame edges and 845 px of hero) while that same report credits it
  with t2 = 94,574 px and t3 = 178,408 px of wall silhouette. A report that attributes 273,000
  pixels of wall to a picture containing none is a lying instrument.

They are kept, not deleted, because the record of a bad instrument is worth having.

## What IS the truth
- `_engine_import_proof.json` - written by `tools/art/_wall_import_proof.gd` on 29 Nov 11:38 CT.
  Godot 4.7.2 headless loads all three `.glb`, verdict GREEN, `in_unit_cube: true` for t1, t2
  and t3, meshes 2/3/1, surfaces 2/3/1, 0 SCRIPT ERROR. This is the file that says the engine
  can actually load the wall.
  Its first run went RED and the HARNESS was the liar, not the meshes: `global_transform` on a
  node that is instantiated but never added to the scene tree returns IDENTITY, so the walk
  dropped every node's authored scale and reported the metre envelope (+-1.625 x +-0.8) as if
  it were unit space. The fix threads the parent transform by hand. The comment at the top of
  the script says so, so the next lane does not repeat it.
- `_report_stretched.json` and `_ladder_sheet_stretched.png` - THE LIVE GATE. Its RED is
  HONEST and it STAYS. Its one complaint, "TIERS NOT DISTINCT: t2 and t3 within 3.0%",
  measures silhouette AREA, and t2 and t3 separate by VALUE and detail rather than by area -
  t2 stone with brown hoarding, t3 white crenellated ashlar. By eye they are not confusable.
  Do not silence it.
- `_report_compressed.json` / `_ladder_sheet_compressed.png` - the same battery at the other
  aspect.

## Still not measurable from this lane
Every render here is on FLAT ground at exactly 6.0 m chord height. `_build_wall` computes
`hi - lo = 6.0 + |terrain delta|`, so a 1 m delta stretches stakes, posts and merlons ~17%
taller. That needs the game build's `height_at` along the real town ellipse and is NOT
something art can measure.

## WHAT I SEE IN `_ladder_sheet_stretched.png` AND DO NOT LIKE (art, 29 Nov 11:45 CT, by eye)
I looked at it at full size. The progression DOES read at a glance - t1 timber palisade,
t2 stone with brown hoarding, t3 white crenellated ashlar. Six honest faults anyway:

1. **THE LADDER GAINS NO HEIGHT IN GAME, AND THE SHEET HIDES THAT.** This is the big one.
   My engine proof measures the normalized meshes filling the unit cube's Y at
   t1 0.9809, t2 0.9542, t3 1.0000 - under 5% apart, and t2 is the SHORTEST of the three.
   `_build_wall` then stretches every tier to the same `hi - lo = 6.0` chord, so at t1 and at
   t3 the wall stands EXACTLY as tall. A viewer who pays to take the wall from palisade to
   ashlar gets new material and a new skyline, and not one metre of height. If Mr. E wants the
   wall to visibly GROW, the 6.0 in `_build_wall` has to become tier-dependent. That is the
   game build's number in `town.gd`, not art's.
2. t1's stakes are near-uniform in height with only slight jitter - it reads as a bought fence,
   not a make-do patched palisade. No leaning stakes, no gaps, no repair boards. Order 1 says
   wear is the whole point of a tier-1 building and t1 currently has almost none.
3. t2's hoarding is a flat untextured brown band across the full length. No posts, no beams,
   no shutters, no overhang - it reads as paint on stone rather than timber built onto stone.
4. t3 is near-white with very little value variation and no visible courses, where t2 plainly
   shows blocks. At stream distance t3 risks reading as a blank white box - rich and new was the
   brief, but new is not the same as featureless.
5. The merlons on t3 are identical rectangles at an identical pitch. One irregular merlon or a
   single repaired gap would cost nothing and stop it reading as extruded.
6. t1's and t3's silhouettes top out within a few pixels of each other in this sheet, which is
   why the stretched gate's "t2 and t3 within 3.0%" area complaint keeps firing. The gate is
   right that they do not separate by area; they separate by value. See fault 1 for why.

None of these is a blocker for wiring the mesh - they are the next pass on this building.
