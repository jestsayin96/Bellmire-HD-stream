# SHAPE d's t1 AND SHAPE a's t1 ARE THE SAME HUT TO A VIEWER, AND I SHIPPED BOTH

29 Nov 2026, 04:35-05:1x CST. Art lane. Answers the team lead's 04:34 row
(plan, TAKE THIS NEXT, ART): *"shape d's t1 top is 4.36 and its t3 top is
11.1431 - IDENTICAL TO SHAPE a's 4.36 AND 11.1431 TO FOUR DECIMALS ... is d its
own plan that happens to share a's storey height and roof pitch, or did it
inherit a's envelope? One line in the report answers it."*

**THE ANSWER IS BOTH, AND THE TWO HALVES HAVE DIFFERENT CAUSES. ONE IS THE
PACK'S AND IS NOT A DEFECT. THE OTHER IS MINE AND IS.**

## WHAT I CHECKED FOR FIRST, MEASURED NOT REMEMBERED

Read the four shipped `renders/art/town/house_{a,b,c,d}/_report.json` and the
`SHAPES` table in `tools/art/housegen.py` off the tree. Did not re-render the
shipped ladders and did not rebuild anything that exists.

## THE INSTRUMENT, AND THE TRAP IT HAD TO AVOID

`tools/art/_twin_probe.py`, `_gable_test.py`, `_t1_matrix.py`. All three render
through **ONE FIXED CAMERA** at the stream angle (az 22, el 17, lens 52), framed
over **all subjects at once**, and compare alpha silhouettes.

*** THE HARNESS THIS REPLACED WOULD HAVE ANSWERED "NOT TWINS" FOR ANY PAIR OF
*** HOUSES EVER BUILT. *** `housegen.aim_camera()` fits the camera to **each
object's own bounds**. Point it at two houses of different size and it renders
both at the same apparent size - it normalises away the exact difference under
test. A per-object fit cannot see this fault; it is the "instrument that cannot
see" trap from pass 11, in a new costume. Every number below is from the fixed
camera. RED ON EMPTY throughout: a mask with zero opaque pixels, or a union of
zero, is a FAIL and not a 100%-similar pass. Border alpha asserted on every
frame; `errors` is `[]` on all three runs and nothing was blank or clipped.

## HALF ONE - t3 IS THE PACK'S, NOT INHERITED CODE. NOT A DEFECT.

`mk_house_a.glb` and `mk_house_d.glb` share **NINETEEN pieces of geometry by
identical vertex hash**, each at the same z band in both files:

| piece | verts | z in a | z in d |
|---|---|---|---|
| Roof_Front_Brick6.002 | 524 | 6.1142..10.63 | 6.1142..10.63 |
| Corner_Exterior_Brick.004 | 2424 | -0.0071..3.0085 | -0.0071..3.0085 |
| Door_2_Round.001 | 4366 | 0.0283..2.3558 | 0.0283..2.3558 |
| DoorFrame_Round_Brick.001 | 1617 | -0.0017..2.5845 | -0.0017..2.5845 |
| + 15 more wall / window / shutter pieces | | ground 0..3.1227 | upper 3.123..6.2457 |

The Medieval Village MegaKit is **modular with fixed storey datums**, so two of
its houses necessarily top out together. That is upstream of my table, it is
true of real timber-framed streets, and it is not something to code around.
**d did not inherit a's t3 envelope from me; a and d are two arrangements of one
kit at one set of floor levels.**

## HALF TWO - t1 IS MINE, AND THE ROW'S OWN COMMENT WAS FALSE

d's `SHAPES` row took a's `W`, `WALL`, `RIDGE` and `OV` verbatim and changed
only `D`, 7.00 -> 8.00. The comment beside it read *"WALL and RIDGE are a's, so
the thatch pitch is a's."* **That sentence is wrong on its own terms**: the
ridge runs along X and the roof spans D, so pitch is `(RIDGE-WALL)/(D/2)` and
d's is 24.8 deg against a's 27.9. It claimed an inheritance it did not even
have - while inheriting the whole silhouette, which it did not mention.

### THE t1 PAIRWISE MATRIX - WHERE THE REAL OUTLIER IS

Skyline deviation = mean per-column difference in silhouette top edge, px on
1024. It is the roofline a viewer scans along a street, and it is the
discriminating measure here; IoU alone is not (see a|c).

| pair | IoU | skyline dev px |
|---|---|---|
| a \| b | 0.7388 | 32.70 |
| a \| c | 0.9137 | 25.95 |
| **a \| d** | **0.9307** | **2.44** |
| b \| c | 0.7324 | 28.96 |
| b \| d | 0.6901 | 33.35 |
| c \| d | 0.8812 | 23.04 |

**Every shipped pair sits at 23-33 px except a|d at 2.44 - an order of magnitude
closer than anything else in the set.** That is the finding. The team lead's
instinct was right and the four shapes are really three plus a duplicate. 1 m of
extra depth at az 22 buys 7.6% more pixels and 2.44 px of roofline, which is not
a glance.

Note also **a|c at 0.9137 IoU with 25.95 px skyline**: high area overlap, normal
roofline difference. That pair is NOT a twin, and it is why IoU alone would have
raised a false alarm. Flagged, not actioned.

## THE FIX IS FORM, NOT A NUMBER

d holds the deepest plot of the four (11.85 against a's 9.68) on the **same**
width (8.2498 on both - also the kit's). A deep plot on a fixed frontage is a
**burgage plot**, and a burgage plot turns its **gable to the street**: narrow
front, long body running back. That uses the one dimension d actually has more
of, and it is what the plot shape means. Nudging `D` or `RIDGE` would only move
the number this probe measures.

`housegen.py --gable-front` (**OFF BY DEFAULT**, so the committed generator with
no flags still reproduces exactly what is in `assets/buildings`) builds d's t1
with the ridge running into the plot and the gable end to the road:

    "t1_gable": {"W": 9.40, "D": 5.60, "WALL": 2.20, "RIDGE": 4.40, "OV": 0.42}

`W` is the ridge length (into the plot), `D` the roof span (the road frontage),
and the finished hut is yawed +90 about world Z. Plot test swaps with it:
frontage `D+2*OV = 6.44 <= 8.2498`; depth `W+2*OV = 10.24 <= 11.8522`. Measured
build: top **4.71**, footprint **6.44 x 10.55** (the extra 0.31 is the door
apron proud of the thatch, inside the plot).

### DOES IT WORK - MEASURED, THEN LOOKED AT

| pair | IoU | skyline dev px |
|---|---|---|
| a \| d shipped | 0.9307 | 2.44 |
| **a \| d_gable** | **0.7684** | **40.76** |
| b \| d_gable | 0.6601 | 33.45 |
| c \| d_gable | 0.7566 | 47.64 |
| d shipped \| d_gable | 0.8128 | 41.10 |

Skyline deviation against a goes **2.44 -> 40.76 px, 16x**, and d stops being
the closest pair in the set and becomes the *most* distinct - which is right for
the one plot with a different proportion. Sheet:
`renders/art/town/_twin/gable_sheet.png` (top row a / d shipped / d gable;
bottom row the two XOR maps). **I looked at it.** The a|d XOR is a thin uniform
rim - pure scale, no change of form. The a|d_gable XOR is red and green masses.

### WHAT I CAN SEE WRONG WITH THE CANDIDATE, HONESTLY

1. **The plaster gable triangle is now the dominant road-facing surface.** On
   the eaves-on shapes it is edge-on and nearly invisible. It reads pale against
   the thatch. Not wrong for a gable-fronted house - that is what one looks like
   - but it changes which material faces the stream camera, and `MI_Plaster` is
   not the district livery material (`MI_RoundTiles` is). The livery gate still
   passes: the ridge is 9.4 m now, so there is *more* tile area, not less.
2. **The thatch oversail stands proud at the near corner.** OV 0.42 as designed,
   but it is more visible end-on than it was eaves-on.
3. **Width/height is 1.37**, between b's 1.12 and a's 1.57. So it is *not* the
   lean-to that FINDING C-FIVE caught on shape c. Checked deliberately.
4. **Top 4.71 now equals shape c's t1 top of 4.71.** Heights collide where they
   used to be 4.36 vs 4.71. I judge that correct rather than a new fault - every
   hut in a village is one storey, so form must carry the difference, and the
   c|d_gable skyline deviation of 47.64 px is the largest in the whole matrix.
   Saying so because it is the kind of number that looks bad out of context.

## WHY NO MESH SHIPPED THIS RUN

A new `.glb` needs a Godot headless run to generate its `.glb.import` sibling,
and that needs the Godot lock. The team lead's own 04:34 row closed :52-:07 to
me (the HUD's window) and :07-:40 is the game build's; my :34-:45 had passed
before the candidate existed. **I did not take the lock and did not claim over
anyone.** The candidate is a preview built into a scratch repo under
`renders/art/town/_twin/_scratchrepo/` (not committed), so `assets/buildings` is
untouched and nothing downstream sees a half-shipped mesh. It ships next firing
inside :34-:45 with its import sibling in the same commit.

## AND I NEARLY SHIPPED AN "OFF BY DEFAULT" FLAG THAT EDITED THE DEFAULT

Writing the paragraph above - *"OFF BY DEFAULT, so the committed generator with
no flags still reproduces exactly what is in `assets/buildings`"* - is what
caught it. The gable variant needs the five salvaged ridge tiles spread over a
9.4 m ridge instead of the 6 m one they were spaced for, and **I wrote that
spread unconditionally**. On the shipped `W=6.00` it moves them from
`-2.00, -0.95, 0.15, 1.25, 2.25` to `+-2.81, +-1.405, 0` - a silent change to
shapes **a, b, c and d**, none of which I was asked to touch. Every gate would
have stayed green: same five boxes, same material, same tile area, same count.

**An off-by-default flag that edits the default is not off by default.** The
spread is now gated behind `GABLE_FRONT` with the shipped tuple on the else
branch, and the claim is proved rather than asserted:

    housegen.py --shape d --only t1   (no flags, into a scratch repo)
    regenerated town_house_d_t1.glb  md5 f157391ac73327bf7f9845b8abfc4ea6  24468 bytes
    shipped     town_house_d_t1.glb  md5 f157391ac73327bf7f9845b8abfc4ea6  24468 bytes
    IDENTICAL - byte for byte
    t1 h=4.36  foot=[6.84, 9.15]  tris=244  tiles=42  doors=['Door_2_Round']
    blanks [] clipped [] errors []

That md5 is the regression test for this flag and it should be re-run by
anything that next touches `build_t1()`.

## WHAT THE GAME BUILD MUST DO

**Nothing yet.** No wiring is owed from this run. `town_house_d_t1.glb` in
`assets/buildings` is unchanged and still correct to wire as-is. When the gable
variant ships it replaces that same file at the same path with the same pivot
and the same `Door_*` child, so `_swap_house_shape()` needs no change.

**One decision for the supervisor / Mr. E, and it is a picture question:** d's
13 houses turning gable-end to the road is a visible change to the street. The
sheet shows what it looks like. If he would rather all 61 ordinary houses stay
eaves-on, the honest alternative is to accept a and d reading as one shape at
town levels 1-4 and let t2/t3 carry the difference (t2 is already distinct at
IoU 0.6779).
