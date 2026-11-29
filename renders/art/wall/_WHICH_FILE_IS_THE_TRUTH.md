# renders/art/wall - which of these files to believe (ART lane, 29 Nov 2026, 12:51 CT)

## THE HEADLINE OF THIS PASS: A LIVE ENGINE DEFECT IN MY OWN SHIPPED MESHES, AND IT IS FIXED
The game build found it at S201 (`2c4b5761`, 12:16 CT): **"t1/t2 multi-mesh draw only the
first mesh"**. It is right and the fault is ART'S, not town.gd's. `_build_wall` draws the wall
through a **MultiMeshInstance3D, and a MultiMesh carries exactly ONE Mesh resource.** My
11:38 meshes shipped t1 as 2 objects, t2 as 3 and t3 as 1, so in engine **t1 drew its earth
bank and nothing else and t2 drew its rubble and no hoard** - while every render in this
directory showed the whole wall, because Blender renders all of them. t3 was whole only by
luck. *** AND THIS PASS WOULD HAVE BROKEN t3 TOO: *** the second ashlar tone made it two
objects.

THE FIX IS ONE MESH PER TIER WITH MANY SURFACES. A Mesh may carry many surfaces and a
MultiMesh draws all of them; what it cannot do is carry two Meshes. `wallgen` now joins each
tier before export, and the shipped files measure **1 mesh object each, 3 / 4 / 2 surfaces**.

AND THERE IS NOW A GATE THAT WOULD HAVE CAUGHT IT A PASS EARLIER. It asks the question a
MultiMeshInstance asks - "how many Mesh resources are in this file?" - of the file as it comes
BACK OFF DISK, and it is RED ON EMPTY (zero meshes fails too). `glb_mesh_objects` in both
reports: `{"t1": 1, "t2": 1, "t3": 1}`.
**STILL OWED TO THE GAME BUILD AND NOT PROVABLE FROM HERE:** `material_override` on that
MultiMeshInstance flattens every surface to one material. With one mesh and three surfaces
that now matters MORE, not less - left in place it paints the earth bank, the stakes and the
repair planks all one grey.

## What IS the truth
- `_report_compressed.json` - **GREEN, zero errors**, the whole battery at the short chord.
- `_report_stretched.json` + `_ladder_sheet_stretched.png` - **THE LIVE GATE AND THE WORST
  CASE. Its RED is HONEST and it STAYS.** Two complaints, both carried and both understood:
  "SHEET TOO SMALL TO READ: t1 is 0.154 of sheet height, floor 0.16" is about THIS SHEET'S
  framing, not the mesh; "TIERS NOT DISTINCT: t2 and t3 within 3.0%" measures silhouette AREA,
  and t2 and t3 separate by VALUE and detail, not area. Value ladder, measured:
  **t1 0.3608, t2 0.4313, t3 0.5900** - monotone and well spread. Do not silence either.
- `_engine_import_proof.json` - written 11:38 CT by `tools/art/_wall_import_proof.gd`. **IT IS
  NOW ONE PASS STALE: it describes the 11:38 meshes (meshes 2/3/1), not these.** Its finding
  that the engine can load the files still holds in kind; its mesh COUNTS are superseded by
  the join. **RE-RUN IT.** Its first run went RED and the HARNESS was the liar, not the meshes:
  `global_transform` on a node instantiated but never added to the tree returns IDENTITY, so
  the walk dropped every authored scale. The comment at the top of the script says so.
- `_SUPERSEDED_nominal_report.json` / `_SUPERSEDED_nominal_ladder_sheet.png` - still false of
  everything shipped (the report credits 273,000 px of wall to a picture containing none).
  Kept, not deleted: the record of a bad instrument is worth having.

## Still not measurable from this lane
Every render here is on FLAT ground at exactly 6.0 m chord. `_build_wall` computes
`hi - lo = 6.0 + |terrain delta|`; the game build measured that stretch at max 0.12 m and
guards it in `_wall_tier_xf`. Unchanged from 11:38 and not art's to prove.

## WHAT I SEE IN `_ladder_sheet_stretched.png` AND DO NOT LIKE (art, 29 Nov 12:51 CT, by eye)
I looked at the sheet at full size and at each tier cropped and tripled. **The progression
reads at a glance and it reads BETTER than it did at 11:45**: dark patched timber, then stone
carrying a built timber hoard, then white coursed ashlar with crenellations. Faults 2, 3, 4
and 5 of the 11:45 list are addressed; fault 1 and fault 6 were the `6.0` chord and are the
game build's. Seven honest faults in what I shipped THIS pass:

1. **t1 still has thin see-through slits at the foot.** Two or three slivers of ground show
   through near the leaning stakes in every segment. Closed at the top, not quite at the base.
2. **t1's repair planks are too close in tone to the stakes** and read mostly as more stakes.
   The two cross boards carry almost the whole "somebody patches this" read on their own.
3. **t1 reads a little as a spiky thicket.** The pointed tops are dense and the broken flat
   tops do not stand out as much as they should against them.
4. **t2's corbels are at the limit of visible** - small nubs under the overhang rather than
   brackets. They do the job of saying "timber carried ON stone" only barely.
5. **t2's shutters do not read as swung open.** At stream size each is a dark rectangle with a
   pale sliver (the prop) beside it. "Window" lands; "shutter" does not.
6. **t2's rubble face is flat and pale** next to its own hoard - the undressed stones are faint
   outlines. The hoard now outclasses the wall it sits on.
7. **THE REPEAT IS VISIBLE ALONG A RUN.** Four segments per arc, identical: four hoard posts
   and three shutters land on exactly the same beat each time. That is inherent to a tiled
   MultiMesh with one mesh per tier and is NOT fixable inside this mesh - it would want two or
   three mesh variants per tier and a choice in `_build_wall`. **NAMED, NOT HIDDEN, and it is
   the next real item on this building after the game build's height work.**

## THREE FAULTS I MADE AND CAUGHT BY LOOKING, IN THIS RUN
Recorded because the pictures that caught them are worth more than the ones that passed.
- **THE ENVELOPE GATE CAUGHT MY SHUTTERS AT y -0.8251 AGAINST AN ALLOWED -0.8000.** 25 mm out,
  on the one axis no render here could ever show: a mesh 1.6% too thick looks EXACTLY right in
  every picture in this directory and wrong only in the engine. The angle is now solved against
  the envelope instead of chosen by taste.
- **MY FIRST WEAR PASS ON t1 WAS A SEE-THROUGH THICKET.** Three stakes removed and a 0.58
  radius left the run a comb with black voids behind it - worse than the fence it replaced. I
  looked at it and put it back: two stakes out, radius 0.635 so neighbours overlap down their
  whole length.
- **MY SECOND PASS BOARDED THE GAPS WITH 0.72 x 2.30 m PANELS.** Four charcoal slabs the height
  of the wall per arc; the palisade read as boarded-up ruin, not as a wall somebody keeps
  patching. The fault was size, not idea. Three narrow planks with daylight between them now.
