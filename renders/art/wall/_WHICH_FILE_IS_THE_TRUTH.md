# renders/art/wall - which of these files to believe (ART lane, 29 Nov 2026, 14:28 CT)

## THIS PASS: THE t2/t3 SILHOUETTE RED IS CLOSED BY GEOMETRY, AND MY FIRST EXPLANATION OF IT WAS WRONG
The team lead's 13:34 row (c) asked for t2 and t3 to separate on silhouette AREA, or for the
truth file to say why 3% is right and KEEP THE RED. The red is now gone, and it was earned.

**I FIRST BLAMED MY OWN INSTRUMENT AND THE CLEAN INSTRUMENT REFUTED ME. SAID FIRST BECAUSE IT
IS THE PART I GOT WRONG.** `moved_box` thresholds at a hard-coded `> 0.02`, and the same two
shipped PNGs read **2.21% apart at 0.02, 11.57% at 0.05 and 54.77% at 0.10** - one verdict per
threshold. I took that to mean the red was an artefact of faint cast shadow (t2's timber hoard
throws a broader, softer shadow than t3's ashlar) and that the walls were well separated. So I
built the measure that has no threshold in it at all - each tier ALONE on transparent film,
through the SAME camera, counting coverage alpha (`townlib.alpha_box`). **It came back
t2 48122 px vs t3 49627 px = 3.03%, agreeing with the red, not with me.** The shadow story was
true of the WIDTH only (the moved box read t3 454 px wide against t2 543; measured alone all
three are 344 px wide, identical, because the arcs are identical). It was false of the AREA.

**THE REAL CAUSE, AND IT CLOSES BY HAND ARITHMETIC.** t2 was a SOLID rectangle 3.25 m wide to
z 4.73 -> 15.37 m2. t3 is a taller rectangle to z 4.05 plus a crenellation band only 57.5%
solid -> 3.25*4.05 + 1.87*0.95 = 14.94 m2. **A shorter solid wall and a taller pierced one come
to the same area**, 2.8% apart on paper against 3.03% measured. Nothing was wrong with the
instrument's answer; the two tiers really did cancel.

**THE FIX IS THE WEAR SPEC, NOT A NUMBER.** A hoard planked end to end with every shutter hung
is a FINISHED timber gallery, and t2 is the make-do tier. The frame now stands across the whole
segment with the boarding reaching four bays of five; **the last bay is bare studwork** - posts,
wales and corbels with daylight through them, no shutter (there is no skin to cut one from) and
no cap rail over it (a cap rail caps a skin). One change, to t2 only.

**MEASURED ON BOTH INSTRUMENTS, AND THE CHANGE IS PROVABLY ISOLATED TO t2:**
| pair | alone before | alone after | moved@0.02 before | moved@0.02 after |
|---|---|---|---|---|
| t2/t3 | 3.03% RED | **6.98%** | 2.21% RED | **7.10%** |
**t1 and t3 are untouched: `town_wall_t1.glb` md5 `0631492e53` and `town_wall_t3.glb`
`6f4b4e6619` are BYTE-IDENTICAL to the pre-change build**, and their alone areas are the same
integer (43011, 49627). Only `town_wall_t2.glb` moved (`a9cb36decb` -> `95317b7c72`). The
baseline run that produced the "before" column reproduced the shipped numbers exactly
(50422 / 60727 / 62102), so the instrument additions disturbed nothing.

**NOTHING WAS SILENCED.** `distinct_tol` is still 0.03 on BOTH measures - the new one is held to
the same 3%, so it can only ever ADD a red. The 0.02 moved measure and its error branch are
untouched. The threshold sweep is now recorded per tier in the report as EVIDENCE only; it
changes no verdict. The remaining stretched-sheet red, "t1 is 0.154 of sheet height, floor
0.16", is unchanged, still about THIS SHEET'S framing rather than the asset, and still stands.

**WHAT THE NEW MEASURE CANNOT SEE** (trap 5 of this house): a thing rendered alone answers how
BIG it is and says NOTHING about whether it can be SEEN. It must never be read as visibility.
Visibility stays with `moved_box` and its RED ON EMPTY, which is untouched. It is also blind to
value, colour, wear and order. It is RED ON EMPTY itself: a tier that renders to zero alpha
fails rather than vanishing from the dict.

## WHAT I CAN SEE IN THE NEW SHEET AND DO NOT LIKE - the honest list
From `_ladder_sheet_stretched.png`, looked at at 14:26 CT:
1. **THE BARE BAY REPEATS IDENTICALLY ON ALL FOUR SEGMENTS, so it reads as a RHYTHM rather than
   as unfinished work** - boarded, boarded, boarded, boarded, bare, four times over. At stream
   distance that is closer to a balustrade pattern than to a half-built hoard. This is inherent:
   the engine draws ONE mesh through a MultiMesh N times, so per-segment variation is impossible
   from here. It is the same defect as the patch stone repeating identically four times. **I am
   naming it rather than claiming the bay reads as I intended.**
2. t2's hoard now reads LIGHTER and less substantial than before. The ladder still reads
   (timber comb -> stone + timber -> all stone) but t2 gained airiness, not mass.
3. **t3 is still paper-white** and its course lines barely separate - the worst remaining read
   on the tier viewers pay most for. Untouched this pass on purpose: one change at a time, and
   the row asked for silhouette.
4. t3's merlons are still thin little teeth, and the crenellation rhythm visibly crowds at every
   segment seam.
5. t2's rubble face is still nearly the same value as t3's ashlar at this distance, despite the
   value ladder reading 0.4226 / 0.5801.
6. t1's earth bank still reads as a shadow at the foot, not as a bank.

---

## THE 12:51 CT FILE, KEPT - still true except where the table above supersedes it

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
