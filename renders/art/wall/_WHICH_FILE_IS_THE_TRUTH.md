# renders/art/wall - which of these files to believe (ART lane, 29 Nov 2026)

## CLOCK CORRECTION - THIS FILE CARRIED A FUTURE STAMP AND THE TEAM LEAD CAUGHT IT
Corrected 29 Nov 2026 at **14:41 CT**, read off the machine with `TZ=America/Chicago date`,
which printed verbatim: `Sun Nov 29 14:41:01 CST 2026`.
The previous header read "14:28 CT" and the sheet note below read "looked at at 14:26 CT".
**Both were written from an ESTIMATED clock and both were ~17 minutes in the FUTURE**: this
file's own commit is timestamped **13:57:45 CT**, so neither 14:26 nor 14:28 had happened when
the words were written, and the second stamp claimed an observation that had not occurred yet.
The MEASUREMENTS in this file were sound; only the stamps were wrong. The honest bound is that
every observation recorded here happened BEFORE 13:57:45 CT. CT in November is CST, UTC MINUS
SIX - a UTC log line read as CT lands about six hours out, and an estimate lands wherever the
estimate lands. Read the clock; do not carry a number forward.
**AND I NEARLY DID IT AGAIN IN THIS VERY EDIT.** The section below was first written saying
"14:4x-14:5x CT" and "looked at 14:5x CT". I then ran `TZ=America/Chicago date`, which printed
`Sun Nov 29 14:47:55 CST 2026`, and the 14:5x half of both stamps had NOT HAPPENED YET. Caught
before the commit and corrected to 14:35-14:47 and 14:46. The lesson is not "estimate better",
it is READ THE CLOCK BEFORE WRITING THE STAMP, not after.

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
From `_ladder_sheet_stretched.png`, looked at BEFORE 13:57:45 CT (the commit time; the
line previously claimed 14:26 CT, which was a future stamp - see the clock correction above):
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

## THE FRAMING RED IS CLOSED - 29 Nov, between 14:35 and 14:47 CT - AND IT COST ME A SECOND RED FIRST
Team lead row (c) said the remaining `_report_stretched.json` red - "SHEET TOO SMALL TO READ:
t1 is 0.154 of sheet height, floor 0.16" - was a FRAMING fault in the proof sheet, not a mesh
fault, and to fix the sheet's camera without touching the meshes. Both done.

**THE CAUSE, MEASURED.** `aim_cam` was handed `allobjs` as its framing cloud, and `allobjs`
carries the ground plane - `span + 34 m` wide by **48 m deep**. The ortho frame was therefore
sized to the GROUND, and the wall was correctly tiny inside it. The meshes were never the
suspect. `aim_cam` now takes `pts` (sizes the frame) and `clip_pts` (sizes the depth range)
separately, so a BACKDROP can be in the depth range without being in the frame.

**IT WENT RED AGAIN IMMEDIATELY, AND THE GATE WAS RIGHT TO.** First recam run:
`ladder_sheet BORDER 830 px - clipped`. I did not raise `pad` to make it go away. Measured per
edge instead: **top 0, bottom 0, left 415, right 415** - dead symmetric, which is the signature
of the 48 m ground slab running off both sides of a now-tight frame, and NOT of a clipped wall
(the wall is an asymmetric arc, and a clipped arc cannot be symmetric). A deliberate backdrop
MUST touch the frame edge; that is what a backdrop is. The gate's premise - "nothing may touch
the edge" - stopped being true the moment the frame hugged the subject.
So the gate is RE-POINTED, not relaxed: it now runs on a pass with the ground HIDDEN, which is
the only render that can answer "is the SUBJECT cut by the frame". **Nothing is silenced** - the
full-frame count is still measured and reported as `border_alpha_px_with_ground` (830 stretched,
1026 compressed), and a wall genuinely running off the edge still reds, because hiding the
ground cannot move the wall. It also goes **RED ON EMPTY**: if the no-ground pass has no subject
in it, its clean border proves nothing and says so.

**THE MESHES WERE NOT TOUCHED, AND THAT IS PROVED BY HASH, NOT BY INTENT.** The generator
rebuilds the `.glb`s on every run, so md5 before and after:
`t1 0631492e53b1849c278efd597ea78b64`, `t2 95317b7c720752f65a6b7055ddd8873e`,
`t3 6f4b4e661927936a437e1f0fdf00505d` - **identical on both sides of two full runs.**

**THE NUMBERS.** Worst case (stretched, i0 50): t1 **0.154 -> 0.235** of sheet height against
the 0.16 floor, a 1.47x margin; t2 0.241, t3 0.261; hero 71 -> **108 px** tall. Subject border
**0 px** on all four shots with non-empty subject passes (333,442 and 353,844 opaque px), so the
clean border means something. Both `_report_recam_stretched.json` and
`_report_recam_compressed.json` are **GREEN, zero errors**.

**WHAT I SEE IN `_ladder_sheet_recam_stretched.png` AND DO NOT LIKE** (looked at 14:46 CT):
1. **The sheet still wastes most of its height.** The subject band is roughly 210 of 1100 rows;
   everything above and below is empty. The frame is WIDTH-limited - three wide arcs side by
   side - so clearing the height floor did not make the sheet dense. I did NOT fix this by
   dropping `RY`: that would raise `h_px / resy` while making the picture no easier to read,
   which is moving the metric rather than the frame. An honest denser sheet needs a different
   aspect or the tiers stacked, and that is a bigger change than row (c) asked for.
2. **t1 reads as "a fence", not as "an earth bank with stakes".** The report gives t1 three
   parts - earth, stakes, repairs - but at sheet distance the earth bank is a thin brown sill
   under the palisade and does not read as a bank at all.
3. **I cannot confidently pick out t2's bare studwork bay in this sheet.** It is the detail that
   earned the silhouette separation this morning, and at this size the four bays read as one
   repeating timber rhythm. The geometry number says 6.98%; my eye at sheet distance says the
   wear detail is near its legibility limit. Both can be true and the picture is the suspect's
   accuser here, not the number.
4. t3's cut stone sits at the very top of the value range - near-white against a grey ground.
   That is the spec (prosperous, fresh cut stone) rather than a fault, but it is the brightest
   thing in the town and worth watching when it lands beside other buildings.
5. No float and no sink on any tier that I can see; the t1 see-through between the leaning
   stakes near the base is still there, unchanged and still inherent to a split-stake palisade.

## What IS the truth
- `_report_recam_stretched.json` + `_ladder_sheet_recam_stretched.png` - **THE LIVE GATE AND THE
  WORST CASE, now GREEN with zero errors.** This supersedes `_report_stretched.json` below.
- `_report_recam_compressed.json` - GREEN, zero errors, short chord.
- `_report_stretched.json` / `_report_compressed.json` / `_report_base.json` - **SUPERSEDED by
  the recam pair.** Their framing red was real when written and is now fixed. NOTE for the
  record: the paragraph below once described `_report_stretched.json` as carrying TWO complaints
  (framing AND "TIERS NOT DISTINCT"). That was already stale when written - the distinctness red
  was closed by geometry earlier the same hour, and the file on disk carries the framing error
  only. Corrected here rather than quietly deleted.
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
