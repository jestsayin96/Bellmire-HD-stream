"""housegen - THE ORDINARY TOWN HOUSE, SHAPE "a", TIERS 1 TO 3. EXTERIOR ONLY.

  blender -b -noaudio -P tools/art/housegen.py -- --repo <repo> [--px 1024]
                                                  [--noglb] [--only t1]

29 Nov 2026, 01:3x-02:xx CST. Art lane. The row (plan, TAKE THIS NEXT, ART,
the 00:58 block): "THE NEXT TOWN BUILDING LADDER. Take the next building on
the progression list, same recipe."

WHAT I CHECKED FOR FIRST, MEASURED OFF THE TREE AND NOT REMEMBERED
------------------------------------------------------------------
1. WHICH LADDER IS MISSING. `git ls-tree origin/main assets/buildings/` gives
   ELEVEN ladders: town_{barracks,chapel,granary,hall,inn,market(t1..t4),
   sawmill,watermill,well,windmill,workshop}_t*.glb. Cross-checked against the
   layout `data/town/bellmire.json`: it holds 66 buildings, of which FIVE are
   landmarks (lm_hall, lm_chapel, lm_barracks, lm_windmill, lm_workshop) and
   **SIXTY-ONE ARE ORDINARY HOUSES** - shape a:22, b:15, c:11, d:13. Content's
   `landmarks` block names exactly the ten laddered buildings.
   **SO EVERY NAMED LANDMARK HAS A LADDER AND 61 OF 66 BUILDINGS - 92% OF THE
   TOWN - HAVE NONE.** Measured, not remembered: `ls-tree | grep house` returns
   only mk_house_{a,b,c,d}.glb and their textures; there is NO housegen.py and
   NO town_house_* mesh; `grep -i "house ladder|mk_house|house tier"` over the
   whole 49,873-line WORK_PLAN returns ZERO rows. Nothing is rebuilt here.
2. THE PROGRESSION BANDS ARE CONTENT'S, read off `town_buildings.tier_levels`
   = {1:1, 2:5, 3:9}. So t1 = town level 1-4, t2 = 5-8, t3 = 9-12, the same
   bands the hall ladder renders at L1/L5/L9.
3. EVERY NUMBER BELOW IS mk_house_a's OWN, off `renders/art/town/_houseprobe.json`
   (tools/art/_houseprobe.py, this run), not inherited from another family.

*** FINDING ONE: CONTENT ALREADY WROTE THIS LADDER, AND NOT WHERE THE OTHER
*** LADDERS READ IT FROM. *** Every previous building read its words from
`town_buildings.landmarks.<key>`. There is no `house` key there and it would be
easy to conclude content has no words for houses and to invent some. It has
them: `town_buildings.districts.<id>.tiers[3].see`, eight districts x 3 tiers,
and they are explicitly about the ORDINARY HOUSES. Read off origin/main:
  keep     huts round the Hall -> "Timber houses with tiled roofs in a tidy
           row" -> "Stone-footed houses round a paved court"
  temple   "Low huts against the chapel wall" -> "Timber almshouses" -> "Stone
           almshouses and priests' houses"
  garrison "Patched tents, a few huts" -> "Timber houses in a row" -> "Stone
           houses"
  mill     "Low huts, a grain pit under thatch" -> "Timber houses along a lane"
           -> "Stone-footed granaries"
  craft    "Lean-to sheds" -> "Timber shops with painted signs" -> "Tall
           shopfronts"
  market   "Small huts and lean-tos" -> "Timber houses whose shutters fold down
           into counters" -> "Stone-and-beam shops, glazed windows"
  homes_s  "Low thatch houses in a crooked row" -> "Timber houses on laid
           lanes, smoke from every chimney" -> "Tiled houses behind fences,
           whitewash"
  homes_w  "Low huts at the town edge" -> "Timber houses on a laid lane,
           curtains in windows" -> "Whitewashed tiled houses, glazed windows"
  THE THREAD IS THE SAME IN ALL EIGHT AND IT IS A SHAPE CHANGE, NOT A FINISH:
    t1 LOW HUT, THATCH, PATCHED, no glass.
    t2 FULL TIMBER HOUSE, TILED ROOF, shutters, a chimney with smoke.
    t3 STONE-FOOTED, GLAZED, whitewashed, tall.
  Content's own `_note` says it outright: "Condition tracks level: tier 1 is
  patched, tier 3 is prosperous." So this ladder is built to content's words,
  tier by tier, and NOT to a wear idea of mine.

*** FINDING TWO, AND IT IS THE REASON THERE IS NO NEW TIER-3 MESH HERE:
*** mk_house_a IS ALREADY CONTENT'S TIER 3. *** Measured off the depsgraph,
material by material, on the CORRECT axis:
    MI_RockTrim        z  -0.007 .. 3.009   14454 polys   a STONE ground floor
    MI_UnevenBrick     z   0.000 .. 3.000     337
    MI_MetalOrnaments  z   0.327 .. 2.038    5564         ironwork, door furniture
    MI_WindowGlass     z   1.088 .. 5.742     856         ALREADY GLAZED
    MI_WoodTrim        z   2.877 .. 10.630   4418         timber upper storeys
    MI_WoodTrim_Wear   z   0.028 .. 5.865    4280
    MI_RoundTiles      z   5.608 .. 11.136   2780         A TILED ROOF
    MI_Plaster         z   0.000 .. 10.623     637
  footprint 8.2498 x 9.6827, height 11.136, ground at z -0.0071, 63 nodes,
  33,368 tris. "Stone-footed", "glazed windows", "tiled", tall: that is
  content's t3 sentence almost word for word. Under Mr. E's 16 Nov 04:46 rule -
  DO NOT MAKE WHAT ALREADY EXISTS - **t3 IS THE BASE MODEL, re-pivoted and
  re-exported, with NO new geometry invented for it.** The ladder is built
  DOWNWARD by reduction. That is also why t1 is the only tier authored from
  nothing: there is no hut in this kit to reduce to.

*** FINDING THREE: WEAR CANNOT BE A COLOUR OR A TEXTURE ON THIS FAMILY, AND A
*** RUN THAT TRIED WOULD HAVE SHIPPED NOTHING. *** `town.gd:960 _dress()` walks
every instanced house and REPLACES each surface's material by NAME with the
project's shared `.tres` from `assets/kit/materials/` (`_mat[key]`, keyed on
`resource_name.split(".")[0]`). So any albedo, roughness or tint I author is
THROWN AWAY at load. Two consequences, both binding on this file:
  - the ladder must be GEOMETRY, which is exactly what content's words describe;
  - every material name I emit MUST be one of town.gd's 13 KIT_MAT_NAMES
    (MI_{Brick,UnevenBrick,Plaster,RockTrim,RoundTiles,WoodTrim,WoodTrim_Wear,
    WindowGlass,MetalOrnaments,Vine,Cobble,Grass,Dirt}) or that surface falls
    through BOTH arms of _dress and ships untextured - the exact fault the
    28 Nov texture-restore run existed to repair. GATED: `mat_names`.

*** FINDING FOUR - THE ENGINE-OWNED PART, AND ON THIS FAMILY IT IS THE DISTRICT
*** SIGNAL FOR THE WHOLE TOWN. *** `town.gd:949-956` builds one tinted roof
material per livery from MI_RoundTiles and `_dress():970` swaps it in for any
surface named MI_RoundTiles. The file's own header (line 11) says "Roof livery
is the district signal, coloured by ADJACENCY: only four liveries for eight
districts, so no two touching districts may share one."
  **SO THE ROOF TILES ARE NOT DECORATION, THEY ARE THE ONLY THING THAT TELLS A
  VIEWER WHICH DISTRICT A HOUSE IS IN - AND CONTENT'S t1 IS THATCH, NOT TILES.**
  A t1 authored honestly to "low thatch houses" would have blanked the district
  colour across 61 houses for town levels 1 TO 4, which is most of an early
  stream, and no gate in this house would have noticed: the mesh would be
  correct, the tint would simply have nothing to land on.
  MY ANSWER, ART-SIDE, NO .gd CHANGE: **every tier carries MI_RoundTiles on its
  highest surface.** t2 and t3 have a real tiled roof. t1 keeps a SALVAGED TILE
  RIDGE CAP over its thatch - a strip of second-hand tiles along the ridge and a
  tile apron over the door. That is not a fixture invented for the engine's
  convenience: content's t1 is "patched" and "make-do" in all eight districts,
  and salvaged tiles held down on a thatch ridge is what patched means.
  GATED: `livery_surface` reds unless every tier has >= 120 MI_RoundTiles polys
  AND those polys reach within 0.35 m of that tier's own top, so the tint lands
  on something the town camera can see from above. RED ON EMPTY.
  THE THATCH AND THE DAUB USE MI_Grass AND MI_Dirt - both ARE in KIT_MAT_NAMES,
  so they arrive textured, and dried grass is the honest read for thatch.

*** FINDING FIVE: MY OWN PROBE MEASURED THE WRONG AXIS AND I CAUGHT IT BEFORE A
*** SINGLE VERTEX WAS DESIGNED. *** _houseprobe.py first reported each material's
extent on index [1]. After a glTF import Blender has converted Y-up to Z-UP, so
[1] is DEPTH: it returned MI_RoundTiles at -4.854..4.756 and MI_RockTrim at
-4.377..4.199 - overlapping bands that would have said roof and stone footing
occupy the same height, and the whole reduction below would have been cut at the
wrong place. Re-measured on [2]. The numbers in FINDING TWO are the corrected
ones. Recorded because this is trap 3's family and it cost nothing only because
the bands looked impossible.

THE CONTRACT - WHAT town.gd REQUIRES OF EVERY TIER OF THIS FAMILY
-----------------------------------------------------------------
  - FOOTPRINT: `_rect()` (town.gd:2234) sizes the plot from `_house_box[shape]`,
    the AABB of the BASE glb, as half*1.10 + 0.4; `HOUSES.a.depth = 11.1` sets
    how far the plot stands back from the road, and the header warns that a
    model deeper than its constant puts "the front wall in the carriageway",
    the bug that "made the first town a canyon". No tier may EXCEED a's
    8.2498 x 9.6827 footprint. Smaller is fine and reads as make-do.
    GATED: `footprint`.
  - PIVOT: shared, at the base glb's own footprint centre, base at z = 0, so a
    tier swap on the house node's origin moves nothing. GATED: `pivot`.
  - DOOR: `town.gd:2221` finds the door by walking for a child node whose name
    begins with `Door_` and taking the greatest z. Every tier must carry one or
    the villagers' doors fall back to the AABB centre. GATED: `door_marker`.
  - THE LADDER MUST READ: height must strictly increase t1 < t2 < t3.
    GATED: `height_ladder`.

WHAT town.gd BUILDS THAT NO TIER AUTHORS - say it once here and once in the
summary, the sails-and-workbench rule:
  the ROOF LIVERY TINT itself (`_roof[livery]`, engine-side, per district), the
  road, the plot rect and the nav carve, the garden/fence dressing and every
  villager prop. This file ships geometry and material NAMES only; it must not
  and does not author a district colour.
"""
import bpy, bmesh, sys, os, json, math, collections

# ---------------------------------------------------------------- args
def _args():
    return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a = _args(); return a[a.index(n)+1] if n in a else d
def flag(n):
    return n in _args()

REPO = arg("--repo", r"C:\hd adventure\bellmire-art")
PX   = int(arg("--px", "1024"))
ONLY = arg("--only")
NOGLB = flag("--noglb")
NOCHIM = flag("--nochimney")   # ablation only: build t2 with no chimney, to tell a
                               # hole in the roof apart from the chimney's own shadow.
                               # Never used for a shipped export.

SHAPE  = arg("--shape", "a")
# CANDIDATE PASS ONLY - never used for a shipped export. --t2cut renders a t2 at a
# cut other than the shape's own SHAPES value so two candidates can be LOOKED AT
# side by side, and --tag keeps those frames from overwriting the shipped ones.
# THIS FILE WITH NO FLAGS REPRODUCES EXACTLY WHAT IS SHIPPED IN assets/buildings.
# The gable-front t1 hut is now that shipped thing on shape d. It rebuilds the hut
# with its RIDGE RUNNING INTO THE PLOT and its GABLE END to the road, instead of
# eaves-on. It exists because of a measured fault in my own shipped work, below.
#
# *** FINDING D-ONE: SHAPE d's t1 AND SHAPE a's t1 ARE THE SAME HUT TO A VIEWER,
# *** AND I SHIPPED BOTH. MEASURED, NOT EYEBALLED. ***
# The team lead asked (plan, TAKE THIS NEXT, ART, 04:34 CT 29 Nov) whether d's
# t1 top of 4.36 and t3 top of 11.1431 - identical to a's to four decimals - are
# d's own plan or a's envelope inherited. tools/art/_twin_probe.py answers both
# halves by measurement, through ONE FIXED CAMERA at the stream angle (az 22,
# el 17) framed over BOTH shapes at once. NOT aim_camera(): that fits each
# object to its own bounds and would have normalised away the very size
# difference under test - an instrument that cannot see the fault it is pointed
# at. Silhouette IoU, a vs d, renders/art/town/_twin/_twin_report.json:
#     t1  IoU 0.9281   skyline mean deviation  2.78 px on 1024   <-- TWINS
#     t2  IoU 0.6779   skyline mean deviation 95.89 px           <-- distinct
#     t3  IoU 0.8632   skyline mean deviation 19.80 px           <-- near-twins
# THE TWO CAUSES ARE DIFFERENT AND ONLY ONE OF THEM IS MINE:
#  t3 IS THE PACK'S, NOT INHERITED CODE. mk_house_a.glb and mk_house_d.glb share
#  NINETEEN pieces of geometry BY IDENTICAL VERTEX HASH - Roof_Front_Brick6.002,
#  Door_2_Round.001, Corner_Exterior_Brick.004, the window and shutter set - each
#  at the same z band in both files (ground 0..3.1227, upper 3.123..6.2457, roof
#  6.1142..10.63). The MegaKit is MODULAR with fixed storey datums, so two of its
#  houses necessarily top out together. That is upstream of this table and it is
#  also true of real timber-framed streets; it is not a defect to code around.
#  t1 IS MINE. d's row took a's W, WALL, RIDGE and OV verbatim and changed only
#  D, 7.00 -> 8.00. The row's own comment says "WALL and RIDGE are a's, so the
#  thatch pitch is a's" - and that sentence is WRONG as well as unwise: the ridge
#  runs along X and the roof spans D, so the pitch is (RIDGE-WALL)/(D/2) and d's
#  is 24.8 deg against a's 27.9. The comment claimed an inheritance it did not
#  even have. What it DID inherit is the whole silhouette: 1 m of extra depth at
#  az 22 buys 7.6% more pixels and 2.78 px of skyline, which is not a glance.
# THE FIX IS FORM, NOT A NUMBER. d holds the deepest plot of the four (11.85
# against a's 9.68) on the SAME width (8.2498 on both, also the kit's). A deep
# plot on a fixed frontage is a burgage plot, and a burgage plot turns its GABLE
# to the street - narrow front, long body running back. That reads as a
# different building from the stream camera instead of as a's hut grown 7%, it
# uses the one dimension d actually has more of, and it is what the plot shape
# means. Nudging D or RIDGE would only move the number this probe measures.
# *** SHIPPED AS THE DEFAULT FROM 29 Nov 05:4x CT, ON THE TEAM LEAD'S 04:58 ROW AND
# *** ONLY AFTER THE ACCEPTANCE TEST THAT NO NUMBER ABOVE COVERED. Every figure in
# FINDING D-ONE is t1-against-t1; the row's own caveat was that a gable-fronted t1
# under eaves-on t2/t3 might read as a DIFFERENT BUILDING rather than a growing one.
# I shot d's t1_gable/t2/t3 as ONE ladder sheet at the stream camera and LOOKED at
# it against the shipped sheet, cropped 3x side by side
# (renders/art/town/house_d/_cand_gable_t1_AB_shipTOP.png). THE CAVEAT IS THE OTHER
# WAY ROUND: t2 and t3 both run their ridge INTO the plot and show a gable to the
# road, and the SHIPPED eaves-on t1 was the one standing crosswise to its own two
# upper tiers. The gable t1 shares their ridge direction and roof-plane angles, so
# it reads as the same house small, not as a shed beside two houses.
# --no-gable-front restores the shipped eaves-on hut for comparison; --gable-front
# is still accepted and is now a no-op, so older invocations still reproduce.
NO_GABLE    = flag("--no-gable-front")
GABLE_FRONT = flag("--gable-front")
T2CUT_OVERRIDE = arg("--t2cut")
TAG = arg("--tag", "")

OUTDIR = os.path.join(REPO, "assets", "buildings")
BASE   = os.path.join(OUTDIR, "mk_house_%s.glb" % SHAPE)
RDIR   = os.path.join(REPO, "renders", "art", "town", "house_%s" % SHAPE)
os.makedirs(RDIR, exist_ok=True)

# town.gd KIT_MAT_NAMES - the ONLY names _dress() can texture.
KIT_MATS = {"MI_Brick","MI_UnevenBrick","MI_Plaster","MI_RockTrim","MI_RoundTiles",
            "MI_WoodTrim","MI_WoodTrim_Wear","MI_WindowGlass","MI_MetalOrnaments",
            "MI_Vine","MI_Cobble","MI_Grass","MI_Dirt"}

# ---------------------------------------------------------------- per-shape table
# EVERY NUMBER IS THAT SHAPE'S OWN, off renders/art/town/_houseprobe.json. A
# constant inherited from another shape is the trap this table exists to close:
# shape "a" is 8.25 x 9.68 x 11.14 and shape "b" is 5.51 x 7.59 x 13.09 - the
# NARROWEST AND TALLEST of the four - so a's t1 at 6.00 x 7.00 would not even FIT
# on b's plot (6.00 > 5.5131), and a's T2_CUT of 2.95 on a 13 m townhouse leaves
# a one-storey stub. t1 dims are chosen to sit inside the shape's own footprint
# with the thatch oversail (OV) included: W + 2*OV <= foot_x, D + 2*OV <= foot_y.
SHAPES = {
  "a": {"foot": (8.2498, 9.6827), "height": 11.136,
        "t2_cut": 2.95,   # FINDING TWELVE: at 3.60 with a 0.80 roof squash t2 stood
                          # 8.84 against t3's 11.14 and the two read as the SAME HOUSE
                          # on the side-by-side sheet - a 2.3 m difference on an 11 m
                          # building is not a glance. The acceptance test is "the
                          # progression reads at a glance", which height ORDER does
                          # not prove. SHIPPED AT THIS VALUE; do not retune it here.
        "t2_roof_z": 0.62,
        "t1": {"W": 6.00, "D": 7.00, "WALL": 2.20, "RIDGE": 4.05, "OV": 0.42}},
  "b": {"foot": (5.5131, 7.5883), "height": 13.0869,
        # FINDING B-ONE: b IS THE TALL NARROW TOWNHOUSE AND ITS t2 CUT IS NOT a'S.
        # b's stone footing (MI_RockTrim) is 0..3.009 and its timber (MI_WoodTrim
        # + _Wear) runs 2.877..12.570, so a cut AT the stone band top - a's 2.95 -
        # would clip away essentially ALL the timber and leave content's "TIMBER
        # houses in a row" reading as a stone box. Cut at 5.90 instead: the stone
        # footing plus a full storey of timber above it, which is what the eight
        # district t2 lines actually describe. Measured, not assumed - the
        # `t2_timber_read` gate below reports the viewer-facing wall area per
        # material at the chosen cut, and I render both candidates.
        "t2_cut": 5.90,
        "t2_roof_z": 0.62,
        # 4.40 + 2*0.40 = 5.20 <= 5.5131 wide; 6.20 + 2*0.40 = 7.00 <= 7.5883 deep.
        # Narrower and deeper than a's hut because b's plot is, and a hut that
        # overhangs its plot puts its wall in the carriageway (town.gd _rect()).
        "t1": {"W": 4.40, "D": 6.20, "WALL": 2.30, "RIDGE": 4.35, "OV": 0.40}},
  "c": {"foot": (9.952, 10.3322), "height": 12.2545,
        # FINDING C-ONE: c IS THE WIDE STEEP-ROOFED STONE HOUSE AND ITS ROOF IS
        # TALLER THAN ITS WALLS. Measured off renders/art/town/_houseprobe_c_cut.json:
        # every NON-ROOF object on c tops out at 6.246, and there is NO geometry at
        # all between 6.246 and 9.424 - so cuts of 6.30, 6.80, 7.40, 8.00 and 8.60
        # all clip exactly nothing and produce the SAME t2. The roof assembly runs
        # 5.466..12.247, i.e. 6.78 m of roof on 6.25 m of wall.
        # WHY NOT b'S 5.90: with the walls whole to 5.865 and the roof squashed at
        # 0.62 (= 4.20 m, the ~40 deg tile pitch a and b both shipped), t2 lands at
        # 10.10 against t3's 12.25 - a RATIO OF 0.82, where shape a shipped 0.644
        # and shape b shipped 0.705. FINDING TWELVE is this exact fault on shape a:
        # 8.84 against 11.14 "read as the SAME HOUSE on the side-by-side sheet".
        # The height_ladder gate only tests ORDER, so 0.82 would have passed green.
        # WHY NOT SQUASH THE ROOF HARDER INSTEAD: 0.62 on c's 6.78 m roof over a
        # 4.98 m half-width is 40 deg, which is what a (39.8) and b (42.7) shipped.
        # Dropping to 0.42 to buy the separation would put c's t2 at 30 deg - a
        # visibly shallower roof than its own t3, so the tier would change the
        # BUILDING'S KIND, not its condition. The walls are what a reduction takes.
        # SO: cut at 4.50. t2 lands near 8.70, ratio ~0.71 - shape b's own shipped
        # figure - and the full glazed band 1.065..5.742 loses its upper row to the
        # clip, which is the point: t2 is a one-storey house, t3 is two.
        "t2_cut": 4.50,
        "t2_roof_z": 0.62,
        # FINDING C-FIVE: I SIZED THE HUT TO THE PLOT AND IT STOPPED READING AS A
        # HUT. The first t1 was 7.00 x 7.80 - "c has the widest plot so its hut is
        # the widest hut" - and on the side-by-side sheet it came out 7.90 wide by
        # 4.71 tall, a width/height of 1.68 against shape a's 1.57 and shape b's
        # 1.12. From the stream camera's own elevation a roof that wide with a
        # 0.45 oversail hides its own walls, and the tier read as a LEAN-TO or a
        # market stall, not as content's "low thatch house". Every gate was green
        # through it: height ordered, footprint inside the base, pivot centred,
        # 42 tile polys, door present, nothing blank, nothing clipped.
        # A hut does not have to fill its plot. A modest hut on the biggest plot in
        # town is the HONEST level-1 reading - patched and make-do on good ground -
        # so the width comes back into a's family and the plot keeps its margin.
        # 6.20 + 2*0.42 = 7.04 <= 9.952 wide; 7.00 + 2*0.42 = 7.84 <= 10.3322 deep.
        "t1": {"W": 6.20, "D": 7.00, "WALL": 2.30, "RIDGE": 4.40, "OV": 0.42}},
  "d": {"foot": (8.2498, 11.8522), "height": 11.1431,
        # d is shape a's WIDTH on the DEEPEST plot of the four (11.85 against a's
        # 9.68), with a's own height and a's own roof assembly - roof min 5.464,
        # roof top 11.136 on both. Its walls stop at 6.246 like c's, and like c it
        # carries the kit's Prop_Chimney.001 at 6.246..9.424, which the roof-zone
        # rule added in FINDING C-TWO now carries instead of annihilating.
        # THE CUT IS d'S OWN, NOT a'S 2.95. a could cut that low because it
        # AUTHORED a chimney box of its own on top; d keeps the kit chimney, so
        # the arithmetic differs, AND I GOT IT WRONG BEFORE THE RUN CORRECTED ME:
        # I predicted the squashed roof would set the tier top at cut + 3.517 =
        # 7.82, ratio 0.702. It does not. The extended kit chimney tops out at
        # 8.065 against the roof's 7.817, so on d THE CHIMNEY SETS THE TIER TOP
        # and the measured t2 is 8.0723, ratio 0.724. (On c the roof wins: 8.704
        # against the chimney's 8.264.) 0.724 still sits with b's 0.705 and c's
        # 0.711, so the cut stands - but the reason in this comment is the
        # measurement, not my arithmetic.
        "t2_cut": 4.30,
        "t2_roof_z": 0.62,
        # 6.00 + 2*0.42 = 6.84 <= 8.2498 wide; 8.00 + 2*0.42 = 8.84 <= 11.8522 deep.
        # a's hut width exactly, since d's plot is a's width; deeper because d's
        # plot is deeper. *** THE NEXT SENTENCE IS THE ONE FINDING D-ONE STRUCK:
        # it used to read "WALL and RIDGE are a's, so the thatch pitch is a's".
        # The pitch is (RIDGE-WALL)/(D/2), so it is 24.8 deg here against a's
        # 27.9 - the claim was false - and the silhouette was inherited anyway
        # (IoU 0.9281). SHIPPED AT THESE NUMBERS; the replacement is below. ***
        "t1": {"W": 6.00, "D": 8.00, "WALL": 2.20, "RIDGE": 4.05, "OV": 0.42},
        # --gable-front only. W is the RIDGE LENGTH (runs into the plot) and D is
        # the ROOF SPAN (the road frontage), because the builder runs its ridge
        # along X and spans in Y, then this variant yaws the finished hut +90 so
        # the gable faces the road. So the plot test swaps too:
        #   frontage  D + 2*OV = 5.60 + 0.84 = 6.44 <= 8.2498  (x, along the road)
        #   depth     W + 2*OV = 9.40 + 0.84 = 10.24 <= 11.8522 (y, into the plot)
        # RIDGE 4.40 on a 2.80 half-span is a 38.2 deg thatch pitch - steeper than
        # a's 27.9, which is what a narrow gable wants and what makes the road
        # elevation a tall triangle instead of a broad eaves line. The TOP barely
        # moves (4.40 against a's 4.36) and that is deliberate: every hut in a
        # village is one storey, so the thing that must differ is FORM, not
        # height, and the t1<t2<t3 ladder gate is untouched (4.40 < 8.07 < 11.14).
        "t1_gable": {"W": 9.40, "D": 5.60, "WALL": 2.20, "RIDGE": 4.40, "OV": 0.42}},
}
if SHAPE not in SHAPES:
    raise SystemExit("no measured constants for shape %r - probe it with "
                     "tools/art/_houseprobe.py and add a row to SHAPES first. "
                     "A ladder built on another shape's numbers is not a ladder." % SHAPE)
CFG       = SHAPES[SHAPE]
A_FOOT    = CFG["foot"]          # this shape's footprint cap, not shape a's
A_HEIGHT  = CFG["height"]
T2_CUT    = (float(T2CUT_OVERRIDE) if T2CUT_OVERRIDE else CFG["t2_cut"])
T2_ROOF_Z = CFG["t2_roof_z"]
T1        = CFG["t1_gable"] if ("t1_gable" in CFG and not NO_GABLE) else CFG["t1"]
# *** THE YAW AND THE GABLE DRESSING MUST FOLLOW THE SAME CONDITION AS T1 ITSELF,
# *** AND ON MY FIRST PASS AT MAKING THIS THE DEFAULT THEY DID NOT. I flipped the
# dimensions above and left the three `if GABLE_FRONT:` branches below reading the
# RAW FLAG, so a no-flag run built the hut with gable DIMENSIONS and NO YAW: a
# 10.24 m broadside on an 8.2498 m frontage, i.e. the hut standing in the
# carriageway. Nothing was blank, nothing was clipped, errors was [] - the
# `footprint` gate is the only thing that saw it, and it went RED. One name, one
# condition, so the two can never disagree again.
GABLE_FRONT = ("t1_gable" in CFG) and not NO_GABLE

REPORT = {"shape": SHAPE,
          "base": {"glb": "mk_house_%s.glb" % SHAPE, "footprint": list(A_FOOT),
                   "height": A_HEIGHT},
          "t2_cut": T2_CUT, "t2_roof_z": T2_ROOF_Z, "t1_dims": dict(T1),
          "tiers": {}, "gates": {}, "errors": []}

# ---------------------------------------------------------------- helpers
def wipe():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def mat(name):
    """A material whose NAME is the engine's API. Colour is irrelevant - _dress()
    replaces it by name - but a plausible viewport colour keeps the contact sheet
    legible, which is the only thing these values are for."""
    if name not in KIT_MATS:
        REPORT["errors"].append("material name not in KIT_MAT_NAMES: " + name)
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    cols = {"MI_Grass": (0.62, 0.52, 0.26, 1), "MI_Dirt": (0.45, 0.36, 0.26, 1),
            "MI_WoodTrim": (0.42, 0.29, 0.17, 1), "MI_WoodTrim_Wear": (0.38, 0.30, 0.22, 1),
            "MI_RoundTiles": (0.56, 0.27, 0.19, 1), "MI_RockTrim": (0.55, 0.53, 0.49, 1),
            "MI_Plaster": (0.80, 0.77, 0.70, 1), "MI_MetalOrnaments": (0.25, 0.24, 0.23, 1),
            "MI_WindowGlass": (0.35, 0.45, 0.50, 1), "MI_Brick": (0.50, 0.30, 0.24, 1),
            "MI_UnevenBrick": (0.48, 0.32, 0.26, 1)}
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs[0].default_value = cols.get(name, (0.6, 0.6, 0.6, 1))
    return m

def box(name, size, centre, m, rotz=0.0):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me)
    o.data.materials.append(m)
    o.location = centre
    o.rotation_euler[2] = rotz
    bpy.context.collection.objects.link(o)
    return o

def prism(name, pts, offset, m):
    """A closed solid from a planar polygon `pts` swept by `offset`. Explicit
    vertices, because FINDING ELEVEN below is what rotating boxes cost."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    top = [bm.verts.new(p) for p in pts]
    bot = [bm.verts.new((p[0]+offset[0], p[1]+offset[1], p[2]+offset[2])) for p in pts]
    bm.verts.ensure_lookup_table()
    bm.faces.new(top)
    bm.faces.new(list(reversed(bot)))
    n = len(pts)
    for i in range(n):
        j = (i+1) % n
        bm.faces.new([top[i], top[j], bot[j], bot[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me)
    o.data.materials.append(m)
    bpy.context.collection.objects.link(o)
    return o

def apply_all():
    bpy.ops.object.select_all(action='DESELECT')
    for o in bpy.context.scene.objects:
        if o.type == 'MESH':
            o.select_set(True)
    if bpy.context.selected_objects:
        bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

def meshes():
    return [o for o in bpy.context.scene.objects if o.type == 'MESH']

def measure():
    """World bounds + per-material z band + poly counts, off the EVALUATED
    depsgraph. Trap 3: an object that is not active never gets matrix_world
    evaluated, so this walks every object explicitly."""
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    lo = [1e9]*3; hi = [-1e9]*3; tris = 0; topf = -1e9
    mz = {}; mp = collections.Counter(); ma = collections.Counter()
    mw_area = collections.Counter()   # viewer-facing WALL area per material
    for o in meshes():
        oe = o.evaluated_get(dg); me = oe.to_mesh(); mw = oe.matrix_world
        tris += sum(max(0, len(p.vertices)-2) for p in me.polygons)
        for p in me.polygons:
            mi = p.material_index
            nm = (o.data.materials[mi].name if mi < len(o.data.materials)
                  and o.data.materials[mi] else "<none>").split(".")[0]
            mp[nm] += 1
            e = mz.setdefault(nm, [1e9, -1e9])
            ws = []
            for vi in p.vertices:
                w = mw @ me.vertices[vi].co
                ws.append(w)
                e[0] = min(e[0], w.z); e[1] = max(e[1], w.z)
                for i in range(3):
                    lo[i] = min(lo[i], w[i]); hi[i] = max(hi[i], w[i])
            # TOP-DOWN projected area: what the town camera actually sees of this
            # material from above. The shoelace sum on x/y, fanned over the poly.
            acc = 0.0
            # and the FULL 3D area + normal, so the same fan gives the
            # VIEWER-FACING WALL area as well as the top-down one.
            n3 = [0.0, 0.0, 0.0]; a3 = 0.0
            for t_i in range(1, len(ws)-1):
                ax = ws[t_i].x - ws[0].x; ay = ws[t_i].y - ws[0].y
                bx = ws[t_i+1].x - ws[0].x; by = ws[t_i+1].y - ws[0].y
                acc += abs(ax*by - ay*bx) * 0.5
                u = ws[t_i] - ws[0]; v = ws[t_i+1] - ws[0]
                cr = u.cross(v)
                a3 += cr.length * 0.5
                n3[0] += cr.x; n3[1] += cr.y; n3[2] += cr.z
            ma[nm] += acc
            # FINDING B-TWO: "is this tier timber or stone?" is a VIEWER'S
            # question and POLY COUNT CANNOT ANSWER IT. Shape a's shipped t2
            # carries 14,096 MI_RockTrim polys against 3,764 timber ones, which
            # reads as "a stone box" if you trust the count - but RockTrim is a
            # heavily subdivided footing and timber is flat planking, so the
            # counts are about tessellation, not about what anyone sees. The
            # honest measure is the area that FACES A STREET-LEVEL VIEWER:
            # each polygon's area times the horizontal part of its normal, which
            # projects it onto the vertical planes a walker looks at and drops
            # roofs and floors out of the sum. Same family of mistake as the
            # head-glow number that was 156 when the honest answer was zero.
            nl = (n3[0]*n3[0] + n3[1]*n3[1] + n3[2]*n3[2]) ** 0.5
            if nl > 1e-12 and a3 > 0.0:
                horiz = ((n3[0]*n3[0] + n3[1]*n3[1]) ** 0.5) / nl
                mw_area[nm] += a3 * horiz
        # the top of the building EXCLUDING roof furniture. A chimney is content's
        # own t2 noun ("smoke from every chimney") and must be allowed to stand
        # above the tiles without reding the livery gate.
        if not o.name.split("__")[-1].startswith("Chimney"):
            oe2 = o.evaluated_get(dg); me2 = oe2.to_mesh(); mw2 = oe2.matrix_world
            for v in me2.vertices:
                topf = max(topf, (mw2 @ v.co).z)
            oe2.to_mesh_clear()
        oe.to_mesh_clear()
    return {"lo": lo, "hi": hi, "tris": tris, "top_excl_furniture": round(topf, 4),
            "mat_area_xy": {k: round(v, 3) for k, v in sorted(ma.items())},
            "mat_area_wall": {k: round(v, 3) for k, v in sorted(mw_area.items())},
            "mat_z": {k: [round(v[0],3), round(v[1],3)] for k,v in sorted(mz.items())},
            "mat_polys": dict(mp)}

def normalise(cx, cy):
    """Shared pivot: footprint centre of the BASE glb on x/y, base at z=0."""
    apply_all()
    m = measure()
    dx = -( (m["lo"][0]+m["hi"][0])*0.5 ) + cx
    dy = -( (m["lo"][1]+m["hi"][1])*0.5 ) + cy
    dz = -m["lo"][2]
    for o in meshes():
        o.location.x += dx; o.location.y += dy; o.location.z += dz
    apply_all()
    return measure()

def clip_above(o, z):
    """Remove geometry above z, in world space (transforms already applied)."""
    me = o.data
    bm = bmesh.new(); bm.from_mesh(me)
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5,
                           plane_co=(0, 0, z), plane_no=(0, 0, 1),
                           clear_outer=True, clear_inner=False)
    bm.to_mesh(me); bm.free()
    me.update()

def roof_objs():
    """THE ROOF ASSEMBLY - everything that must travel with the roof when t2
    drops and squashes it, rather than being clipped off at the wall cut.

    *** FINDING B-THREE: THE MAJORITY-TILES TEST ALONE PUT A HOLE IN THE t2 ROOF,
    *** AND ONLY LOOKING FOUND IT. *** The first b/t2 passed all eight gates and
    the side render showed a dark notch in the tiles beside the chimney. The
    cause: mk_house_b's roof is `Roof_RoundTiles_4x6.001` (z 8.853..13.087, 1800
    of 2520 polys tiled) PLUS `Roof_Front_Brick4.001/.002` (z 9.237..12.306, 252
    polys, **ZERO tile polys**) which close the roof's front gables. Majority-
    tiles kept the first and clipped the other two away entirely, so the roof
    shipped with its gable ends missing - open into the interior from the town
    camera's own angle. Every gate stayed green: the tile area was untouched
    (56.8 m2), the livery still reached the top, the footprint shrank rather than
    grew, nothing was blank and nothing was clipped at the FRAME. The gates
    measure the tiles; they cannot see a hole next to the tiles.
    So the assembly is now the union of (a) majority-tile objects and (b)
    anything the kit itself names `Roof_*`, which is the kit's own convention
    across all four shapes. RED ON EMPTY: if this returns nothing there is no
    roof to move and t2 is not buildable."""
    out = []
    for o in meshes():
        tot = len(o.data.polygons)
        if tot == 0:
            continue
        if o.name.split("__")[-1].startswith("Roof_"):
            out.append(o)
            continue
        n = 0
        for p in o.data.polygons:
            mi = p.material_index
            nm = (o.data.materials[mi].name if mi < len(o.data.materials)
                  and o.data.materials[mi] else "").split(".")[0]
            if nm == "MI_RoundTiles":
                n += 1
        if n * 2 > tot:
            out.append(o)
    if not out:
        REPORT["errors"].append("roof_objs() found NO roof assembly - t2 cannot be built")
        return out

    # *** FINDING C-TWO: THE ROOF ASSEMBLY WAS RIGHT AND STILL LEFT A HOLE, AND
    # *** AGAIN ONLY LOOKING FOUND IT. *** c's first t2 passed every gate - 2992
    # tile polys, no blank, no frame clip, door present, footprint inside the base
    # - and the SIDE render showed a ragged opening in the tiles beside the
    # chimney, straight through into the interior.
    # The cause is not the tile test this time, it is the WALL CLIP. mk_house_c
    # carries `Prop_Chimney.001`, 618 polys of MI_RockTrim at z 6.246..9.424 -
    # ENTIRELY ABOVE the wall top (6.246) and passing through the roof. It is not
    # named Roof_* and it has no tiles, so it stayed in the wall set, and
    # clip_above(o, 4.50) did not trim it, it ANNIHILATED it: the object has no
    # geometry below the cut at all. The roof kept the hole the chimney used to
    # fill and the chimney itself was gone.
    # THE RULE: anything whose own minimum z is at or above the roof assembly's
    # minimum z lives in the ROOF ZONE, not the wall zone. The wall clip can only
    # delete such an object whole and leave whatever it plugged standing open, so
    # it travels with the roof and takes the roof's own z map - which keeps its
    # intersection with the tiles exact, because both are mapped by one affine
    # function of z.
    # Measured across all four shapes before it was written: a and b have NO such
    # object (so neither shipped with this hole), c and d each have exactly this
    # chimney. d is the next ladder, so this is not a one-shape patch.
    rmin = min(min((o.matrix_world @ v.co).z for v in o.data.vertices) for o in out)
    have = set(out)
    for o in meshes():
        if o in have:
            continue
        if min((o.matrix_world @ v.co).z for v in o.data.vertices) >= rmin:
            out.append(o)
            REPORT.setdefault("roof_zone_props", []).append(
                {"name": o.name, "polys": len(o.data.polygons),
                 "why": "min z >= roof min %.3f - the wall clip would delete it "
                        "whole and leave its roof penetration open" % rmin})
    return out

def import_base():
    """FINDING SIX: mk_house_a INSTANCES its meshes - `Corner_Exterior_Brick.001`
    through `.004` all share mesh `Cube.017_Retopology.059`, and so do the window
    and shutter families. Two consequences, both caught by a hard error rather
    than by a silent wrong result:
      - `transform_apply` REFUSES a multi-user mesh ("Cannot apply to a multi
        user"), which is what stopped the first t2 run;
      - far worse, `clip_above` on a shared mesh would have cut EVERY instance of
        it at once, so clipping one corner post would have beheaded all four and
        the measurement would still have looked plausible.
    So every mesh is made single-user immediately after import, before anything
    touches geometry."""
    wipe()
    bpy.ops.import_scene.gltf(filepath=BASE)
    bpy.ops.object.select_all(action='DESELECT')
    for o in bpy.context.scene.objects:
        if o.type == 'MESH':
            o.select_set(True)
    if bpy.context.selected_objects:
        bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
        bpy.ops.object.make_single_user(object=True, obdata=True,
                                       material=False, animation=False)
    apply_all()
    return measure()

# ---------------------------------------------------------------- tiers
def build_t3():
    """CONTENT'S t3 IS THE BASE MODEL. No geometry is invented; it is re-pivoted
    and re-exported so the three tiers share one origin."""
    import_base()
    return normalise(0.0, 0.0)

def build_t2():
    """Content: "Timber houses with tiled roofs", "shutters", "smoke from every
    chimney". Built by REDUCTION from the base: walls clipped to one storey,
    the base model's OWN tiled roof brought down onto the new wall top and
    squashed, plus a chimney and shutters. The stone upper work and the upper
    glazing go with the clip, which is the point - t2 is timber, not stone."""
    import_base()
    roofs = set(roof_objs())
    for o in meshes():
        if o in roofs:
            continue
        clip_above(o, T2_CUT)
    # drop the reused roof onto the new wall top and squash it
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    rmin = 1e9
    for o in roofs:
        oe = o.evaluated_get(dg); me = oe.to_mesh(); mw = oe.matrix_world
        for v in me.vertices:
            rmin = min(rmin, (mw @ v.co).z)
        oe.to_mesh_clear()
    for o in roofs:
        me = o.data
        bm = bmesh.new(); bm.from_mesh(me)
        for v in bm.verts:
            wz = (o.matrix_world @ v.co).z
            nz = rmin + (wz - rmin) * T2_ROOF_Z
            v.co.z += (nz - wz)
        bm.to_mesh(me); bm.free()
        o.location.z -= (rmin - T2_CUT)
    apply_all()
    m = measure()
    top = m["hi"][2]
    # a chimney with somewhere for content's smoke to come from - BUT ONLY IF THE
    # KIT HAS NOT ALREADY GIVEN US ONE. This is the shutters reasoning exactly: now
    # that a roof-zone Prop_Chimney travels with the roof instead of being clipped
    # away, authoring a box as well would put a SECOND chimney on the same roof -
    # the workshop's wood-pile fault, which is the one content keeps catching.
    # Measured, not assumed by shape: the test is whether the roof assembly that
    # actually travelled contains a chimney, so a and b still get their authored
    # box and c and d keep the kit's own.
    kit_chimney = [o for o in roofs if "Chimney" in o.name.split("__")[-1]]
    REPORT.setdefault("chimney", {})["kit"] = [o.name for o in kit_chimney]
    REPORT["chimney"]["authored"] = bool(not NOCHIM and not kit_chimney)
    if kit_chimney and not NOCHIM:
        # FINDING C-THREE, AND I ONLY SAW IT BECAUSE I LOOKED AT THE FIX. Carrying
        # Prop_Chimney with the roof closed the hole and the render proved it - but
        # the same 0.62 squash that keeps its plug exact also took a 3.18 m chimney
        # down to 1.97 m, and on the side frame it clears the tiles by about 0.3 m.
        # A stack that barely breaks the roof line reads as a VENT, and content
        # asks for "smoke from every chimney" in all eight districts.
        # This is NOT the second chimney the shutters rule forbids: it is the SAME
        # chimney, extended upward on its own measured footprint. Nothing is placed
        # at an invented x - the box is built from the kit object's own bbox after
        # the roof map, so it cannot drift off its plug the way an A_FOOT-relative
        # guess would.
        cl = [1e9]*3; ch = [-1e9]*3
        for o in kit_chimney:
            for v in o.data.vertices:
                w = o.matrix_world @ v.co
                for i in range(3):
                    cl[i] = min(cl[i], w[i]); ch[i] = max(ch[i], w[i])
        cw, cd = (ch[0]-cl[0]), (ch[1]-cl[1])
        cx, cy = (ch[0]+cl[0])/2.0, (ch[1]+cl[1])/2.0
        EXT = 1.20
        box("Chimney_Stack", (cw*0.92, cd*0.92, EXT), (cx, cy, ch[2] + EXT/2.0 - 0.05),
            mat("MI_RockTrim"))
        box("Chimney_Cap", (cw*1.10, cd*1.10, 0.16), (cx, cy, ch[2] + EXT + 0.03),
            mat("MI_RockTrim"))
        REPORT["chimney"]["extended"] = {
            "on": [o.name for o in kit_chimney],
            "kit_top_after_roof_map": round(ch[2], 3),
            "extension_m": EXT, "new_top": round(ch[2] + EXT + 0.11, 3),
            "xy_from": "the kit chimney's own bbox, not A_FOOT"}
    if not NOCHIM and not kit_chimney:
        box("Chimney_Brick", (0.70, 0.70, 2.10), (A_FOOT[0]*0.22, -0.9, top - 0.55), mat("MI_Brick"))
        box("Chimney_Cap", (0.86, 0.86, 0.16), (A_FOOT[0]*0.22, -0.9, top + 0.62), mat("MI_RockTrim"))
    # NO SHUTTERS ARE AUTHORED HERE. Content's t2 asks for shutters and the kit
    # ALREADY HAS THEM: mk_house_a ships WindowShutters_{Thin,Wide}_{Flat,Round}_
    # {Open,Closed} as their own objects, and they sit below the T2_CUT, so the
    # reduction keeps them for free. Authoring a pair would have put a second set
    # of shutters on the same window - the workshop's wood-pile fault in reverse.
    # Said once here and once in the summary; not claimed, not built.
    return normalise(0.0, 0.0)

def build_t1():
    """Content, all eight districts: "Low huts", "Low thatch houses in a crooked
    row", "patched", "lean-tos". There is no hut in this kit to reduce to, so
    this is the only tier authored from nothing.

    *** FINDING ELEVEN - THE FIRST t1 PASSED EVERY GATE AND LOOKED LIKE A PILE OF
    *** PLANKS, AND ONLY LOOKING FOUND IT. *** It built the two thatch slabs as
    boxes and tilted them with `rotation_euler[0] = sgn * pitch`. Rotating about
    X by +theta sends a box's +Y axis to (0, cos, sin) - which is the NORTH
    slope's direction - so the slab placed on the SOUTH side needed pi - theta,
    not +theta. The south slab therefore lay almost flat across the whole top and
    the north slab stuck out sideways into mid-air like a diving board. On top of
    that the shell had no gable triangles, so the hut was open to the sky, and the
    ridge tiles sat on the flat slab reading as four pink bricks on a table.
    EVERY GATE WAS GREEN THROUGH ALL OF IT: height 3.625 ordered correctly,
    footprint inside the base, pivot centred, tile area 15.7 m2, door present,
    nothing blank, nothing clipped. The gates measure the things I thought to
    measure; they cannot see "this does not read as a house". The picture is the
    evidence and the number is the suspect.
    The roof is now built from EXPLICIT VERTICES as one closed solid - two slopes
    meeting at a ridge - with real gable ends, and the pitch is steep (thatch is
    not a shallow roof)."""
    wipe()
    W, D = T1["W"], T1["D"]    # inside THIS shape's own footprint - see SHAPES
    WALL = T1["WALL"]
    RIDGE = T1["RIDGE"]        # a STEEP thatch pitch - thatch is not shallow
    OV = T1["OV"]              # thatch oversails; it has no crisp eaves line
    hw, hd = W*0.5, D*0.5
    daub, wood = mat("MI_Dirt"), mat("MI_WoodTrim_Wear")
    thatch, tiles, plaster = mat("MI_Grass"), mat("MI_RoundTiles"), mat("MI_Plaster")

    # four walls, each a touch different - content's "crooked row"
    for i, (sx, sy, cx, cy, h) in enumerate([
            (W, 0.24, 0.0, -hd, WALL),
            (W, 0.24, 0.0,  hd, WALL - 0.07),
            (0.24, D, -hw, 0.0, WALL - 0.04),
            (0.24, D,  hw, 0.0, WALL + 0.05)]):
        box("Wall_Daub_%d" % i, (sx, sy, h), (cx, cy, h*0.5), daub)
    # GABLE TRIANGLES - without these the hut is open to the sky.
    # FINDING FOURTEEN, FOUND BY LOOKING AT THE CLOSE-UP AND NOT BY ANY GATE:
    # the first pair was placed at y = +-hd, the EAVE side. The ridge runs along
    # X, so the slopes face +-Y and the gable ends are at x = +-hw. At the eave
    # plane the thatch surface is only z 2.40, so a triangle rising to the 4.05
    # ridge stabbed 1.65 m straight up THROUGH the roof and read as a pale grey
    # pyramid lying on the thatch. Every gate stayed green: the geometry was
    # inside the footprint, under the tier top, and perfectly watertight to a
    # bounding box. Wrong plane, right numbers.
    for sgn in (-1, 1):
        prism("Gable_%s" % ("W" if sgn < 0 else "E"),
              [(sgn*hw, -hd, WALL-0.05), (sgn*hw, hd, WALL-0.05), (sgn*hw, 0.0, RIDGE)],
              (-sgn*0.22, 0.0, 0.0), plaster)
    # corner posts
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("Post_%d%d" % (sx, sy), (0.26, 0.26, WALL + 0.14),
                (sx*(hw - 0.07), sy*(hd - 0.07), (WALL + 0.14)*0.5), wood)

    # THE THATCH: one closed solid, two slopes, explicit vertices.
    t = 0.34
    top = [(-hw-OV, -hd-OV, WALL), ( hw+OV, -hd-OV, WALL),
           ( hw+OV, 0.0,    RIDGE), (-hw-OV, 0.0,    RIDGE)]
    prism("Thatch_N", top, (0.0, 0.0, -t), thatch)
    top_s = [(-hw-OV, 0.0, RIDGE), ( hw+OV, 0.0, RIDGE),
             ( hw+OV, hd+OV, WALL), (-hw-OV, hd+OV, WALL)]
    prism("Thatch_S", top_s, (0.0, 0.0, -t), thatch)

    # FINDING FOUR - the salvaged tile ridge. This is what the district livery
    # tint lands on at town levels 1-4; without it the colour blanks on 61 houses.
    box("Ridge_RoundTiles", (W + 0.52, 0.72, 0.24), (0.0, 0.0, RIDGE + 0.04), tiles)
    # The five salvaged tiles were spaced for a 6 m ridge. On the gable-front
    # variant the ridge is 9.4 m, so a fixed -2.0..2.25 would bunch them in the
    # middle third and leave two thirds of the ridge bare. Spread them over the
    # ridge ACTUALLY BUILT instead - same five tiles, same look, any W.
    # *** AND THE SPREAD IS GATED TOO, BECAUSE I ALMOST SHIPPED IT UNGATED AND
    # *** MY OWN DOC WOULD HAVE BEEN LYING. *** I wrote "OFF BY DEFAULT, so this
    # file with no flags reproduces exactly what is shipped" and then changed
    # this loop for every shape. On the shipped W=6.00 the spread puts the five
    # tiles at +-2.81/+-1.405/0 where the shipped mesh has them at -2.00, -0.95,
    # 0.15, 1.25, 2.25. That is a silent change to shapes a, b, c and d. An
    # off-by-default flag that edits the default is not off by default.
    if GABLE_FRONT:
        span = (W + 0.52) * 0.5 - 0.45
        xs = [(-span + 2.0 * span * (k / 4.0)) if span > 0 else 0.0 for k in range(5)]
    else:
        xs = [-2.0, -0.95, 0.15, 1.25, 2.25]
    for k, xx in enumerate(xs):
        box("Ridge_Tile_%d" % k, (0.78, 0.80, 0.16),
            (xx, 0.02 if k % 2 else -0.03, RIDGE + 0.19 + (0.04 if k % 2 else 0.0)), tiles)

    # WHICH FACE THE DOOR GOES IN. Eaves-on (the shipped default) puts it in the
    # long -Y wall. Gable-front puts it in the -X GABLE wall, which after the
    # +90 yaw below becomes the road face. Getting this wrong is FINDING
    # FOURTEEN again - right numbers, wrong plane - so the apron, the door and
    # the patch board all move together and all have their x/y sizes swapped.
    if GABLE_FRONT:
        # a tile apron held over the door - the "patched" read, and more tint area
        box("Apron_RoundTiles", (0.78, 2.35, 0.16), (-hw - 0.34, 0.0, WALL + 0.30), tiles)
        # town.gd:2221 walks for a child named Door_* to place the doorway
        box("Door_2_Round", (0.14, 1.08, 1.80), (-hw - 0.09, 0.0, 0.90), wood)
        # make-do: a board nailed over a hole in the daub
        box("Patch_Board", (0.10, 1.25, 0.60), (-hw - 0.12, -1.70, 1.50), wood)
    else:
        box("Apron_RoundTiles", (2.35, 0.78, 0.16), (0.0, -hd - 0.34, WALL + 0.30), tiles)
        box("Door_2_Round", (1.08, 0.14, 1.80), (0.0, -hd - 0.09, 0.90), wood)
        box("Patch_Board", (1.25, 0.10, 0.60), (-1.70, -hd - 0.12, 1.50), wood)

    if GABLE_FRONT:
        # YAW THE WHOLE HUT +90 ABOUT WORLD Z so the ridge runs into the plot and
        # the -X gable (with the door) turns to face the road at -Y.
        # (x, y) -> (-y, x). BOTH parts are needed: rotating each object about
        # its OWN origin spins the geometry but leaves every box sitting where it
        # was, which would scatter the hut. The prisms carry explicit verts at
        # location (0,0,0), so for them the location term is a no-op and only the
        # rotation applies - which is correct, not an oversight.
        for o in meshes():
            x, y, z = o.location
            o.location = (-y, x, z)
            o.rotation_euler[2] += math.pi * 0.5
    return normalise(0.0, 0.0)

# ---------------------------------------------------------------- gates
def gates(tiers):
    g = {}
    def red(k, ok, detail):
        g[k] = {"ok": bool(ok), **detail}
    # RED ON EMPTY everywhere: a gate computed over zero tiers is not a pass.
    if len(tiers) < 3:
        red("all_three_tiers", False, {"have": sorted(tiers)})
        return g
    red("all_three_tiers", True, {"have": sorted(tiers)})

    # 1. material names - anything outside KIT_MAT_NAMES ships untextured
    bad = {}
    for t, m in tiers.items():
        off = [k for k in m["mat_polys"] if k not in KIT_MATS]
        if off:
            bad[t] = off
    red("mat_names", not bad, {"offenders": bad,
        "why": "town.gd _dress() textures by name from KIT_MAT_NAMES; anything else ships grey"})

    # 2. the livery surface must exist on EVERY tier and reach that tier's top
    liv = {}
    okl = True
    for t, m in tiers.items():
        # FINDING EIGHT - THE FIRST VERSION OF THIS GATE ASKED THE WRONG QUESTION
        # AND WOULD HAVE FAILED A CORRECT TIER. It required >= 120 MI_RoundTiles
        # POLYGONS. t1's tile ridge is six boxes - 36 quads - and reds, while a
        # single huge subdivided quad would have passed with 120 slivers nobody can
        # see. Poly count is not what a viewer sees. The honest measure is the
        # TOP-DOWN PROJECTED AREA of the tile surfaces, in square metres, because
        # that is literally the footprint the district tint paints on the town
        # camera. t1's ridge, ridge tiles and door apron come to ~4.4 m2.
        n = m["mat_polys"].get("MI_RoundTiles", 0)
        area = m["mat_area_xy"].get("MI_RoundTiles", 0.0)
        band = m["mat_z"].get("MI_RoundTiles")
        top = m.get("top_excl_furniture", m["hi"][2])
        reach = (top - band[1]) if band else None
        good = (area >= 2.0 and band is not None and reach is not None and reach <= 0.35)
        liv[t] = {"polys": n, "tile_area_xy_m2": area, "z": band,
                  "tier_top_excl_chimney": round(top,3), "tier_top_all": round(m["hi"][2],3),
                  "gap_below_top": round(reach,3) if reach is not None else None, "ok": good}
        okl = okl and good
    red("livery_surface", okl, {"per_tier": liv,
        "threshold": "top-down tile area >= 2.0 m2 and reaching within 0.35 m of the tier top",
        "why": "MI_RoundTiles is the DISTRICT SIGNAL (town.gd:949-956,970). "
               "t1 is thatch per content, so it carries a salvaged tile ridge or "
               "the district colour blanks across 61 houses at town levels 1-4"})

    # 3. footprint must not exceed the base glb's - the carriageway bug
    fp = {}; okf = True
    for t, m in tiers.items():
        w = m["hi"][0]-m["lo"][0]; d = m["hi"][1]-m["lo"][1]
        good = w <= A_FOOT[0] + 1e-3 and d <= A_FOOT[1] + 1e-3
        fp[t] = {"w": round(w,4), "d": round(d,4), "ok": good}
        okf = okf and good
    red("footprint", okf, {"per_tier": fp, "base": list(A_FOOT),
        "why": "town.gd _rect() sizes the plot from the BASE AABB; a deeper tier "
               "puts its front wall in the carriageway"})

    # 4. shared pivot: footprint centre on x/y, base at z=0
    pv = {}; okp = True
    for t, m in tiers.items():
        cx = (m["lo"][0]+m["hi"][0])*0.5; cy = (m["lo"][1]+m["hi"][1])*0.5
        good = abs(cx) <= 0.02 and abs(cy) <= 0.02 and abs(m["lo"][2]) <= 0.02
        pv[t] = {"cx": round(cx,4), "cy": round(cy,4), "base_z": round(m["lo"][2],4), "ok": good}
        okp = okp and good
    red("pivot", okp, {"per_tier": pv, "why": "a tier swap happens on the house node's own origin"})

    # 5. the ladder must READ - height strictly increasing
    h = {t: round(tiers[t]["hi"][2] - tiers[t]["lo"][2], 3) for t in tiers}
    okh = h.get("t1",0) < h.get("t2",0) < h.get("t3",0)
    red("height_ladder", okh, {"heights": h,
        "why": "content: low huts -> timber houses -> tall stone-footed houses"})

    # 5b. SEPARATION - AND THIS GATE EXISTS BECAUSE 5 CANNOT SEE THE FAULT IT WAS
    # WRITTEN FOR. height_ladder tests ORDER only, and FINDING TWELVE is a shape-a
    # t2 that was correctly ordered (8.84 < 11.14) and "read as the SAME HOUSE on
    # the side-by-side sheet". Order passes green on a t2 one centimetre under its
    # own t3. What the eye actually judges is the RATIO, so the ratio is reported
    # here next to the two ladders that have shipped and been looked at:
    #   shape a  t2/t3 = 7.1738 / 11.1431 = 0.644
    #   shape b  t2/t3 = 9.2319 / 13.0940 = 0.705
    # NOT THRESHOLDED, and deliberately so - I would be inventing the number. It is
    # RED ON EMPTY (a ratio computed over a missing tier is not a pass) and it puts
    # the figure in front of the judge, which is what the reference values are for.
    sep = {}
    if h.get("t1") and h.get("t2") and h.get("t3"):
        sep = {"t2_over_t3": round(h["t2"]/h["t3"], 3),
               "t1_over_t2": round(h["t1"]/h["t2"], 3),
               "gap_t1_t2": round(h["t2"]-h["t1"], 3),
               "gap_t2_t3": round(h["t3"]-h["t2"], 3),
               "shipped_reference": {"a_t2_over_t3": 0.644, "b_t2_over_t3": 0.705}}
    red("ladder_separation", bool(sep), {"per_ladder": sep,
        "why": "height_ladder tests ORDER and FINDING TWELVE was correctly ordered "
               "and still read as one house. RED ON EMPTY only - the side-by-side "
               "sheet is the acceptance test and this number is the suspect."})

    # 6. THE TIMBER READ - content's t2 is TIMBER in all eight districts, t3 is
    # STONE/TALL. Measured as viewer-facing wall area (see FINDING B-TWO), never
    # as poly count. RED ON EMPTY: a tier with no measurable wall area at all is
    # not a pass, it is a broken measurement.
    TIMBER = ("MI_WoodTrim", "MI_WoodTrim_Wear")
    STONE  = ("MI_RockTrim", "MI_Brick", "MI_UnevenBrick")
    tr = {}; okt = True
    for t, m in tiers.items():
        wa = m.get("mat_area_wall") or {}
        tot = sum(wa.values())
        tim = sum(wa.get(k, 0.0) for k in TIMBER)
        sto = sum(wa.get(k, 0.0) for k in STONE)
        frac = (tim / tot) if tot > 0 else None
        # the gate proper is only RED ON EMPTY - the balance itself is REPORTED
        # for the eye, because "does this read as timber" is settled by the
        # picture and this number is the suspect.
        good = tot > 1.0 and frac is not None
        if t == "t2":
            good = good and tim > 0.0
        tr[t] = {"wall_area_m2": round(tot, 2), "timber_m2": round(tim, 2),
                 "stone_m2": round(sto, 2),
                 "timber_frac": (round(frac, 3) if frac is not None else None),
                 "ok": good}
        okt = okt and good
    red("t2_timber_read", okt, {"per_tier": tr,
        "threshold": "RED ON EMPTY only: wall area > 1 m2 on every tier and t2 "
                     "carries SOME timber. The balance is reported, not thresholded - "
                     "the side-by-side picture is the acceptance test.",
        "why": "content's t2 is 'timber houses' in all eight districts and t3 is "
               "stone-footed/tall; measured as viewer-facing wall area, not polys"})

    # 7. a Door_ marker on every tier
    dm = {t: tiers[t].get("doors", []) for t in tiers}
    okd = all(len(v) >= 1 for v in dm.values())
    red("door_marker", okd, {"per_tier": dm, "why": "town.gd:2221 walks for Door_* to place the doorway"})

    # 8. SIGNATURE: every tier carries sig_ props, they stay inside the plot margin
    # (side/back <= 0.6 m, front <= 0.36 m beyond the body), and a with/without
    # render moves >= SIG_FLOOR_PX pixels through the front or side camera.
    # RED ON EMPTY: no sig objects = -1 = red.
    sg = {}; oks = True
    for t, mm in tiers.items():
        s = mm.get("sig") or {}
        px = mm.get("sig_px") or {}
        best = max(px.values()) if px else -1
        ov = s.get("over") or {}
        inside = bool(ov) and ov["east"] <= SIG_SIDE + 1e-3 and ov["west"] <= SIG_SIDE + 1e-3 \
            and ov["back"] <= SIG_BACK + 1e-3 and ov["front"] <= SIG_FRONT + 1e-3
        good = s.get("n", 0) >= 3 and inside and best >= SIG_FLOOR_PX
        sg[t] = {"objs": s.get("n", 0), "over": ov, "moved_px": px, "best": best, "ok": good}
        oks = oks and good
    red("signature", oks, {"per_tier": sg, "floor_px": SIG_FLOOR_PX,
        "why": "people want to see what they pay for: a house must show someone lives there"})
    return g

# ---------------------------------------------------------------- render
def setup_world(aspect=1.0):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE'          # 5.2: EEVEE_NEXT does not exist
    sc.render.resolution_x = PX
    sc.render.resolution_y = max(2, int(PX * aspect))
    sc.render.film_transparent = True            # so the blank AND border checks mean something
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    w = bpy.data.worlds.new("w"); w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.55, 0.60, 0.68, 1)
        bg.inputs[1].default_value = 1.1
    sc.world = w
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", 'SUN'))
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(54), 0.0, math.radians(38))
    sc.collection.objects.link(sun)

def aim_camera(name, lo, hi, az_deg, elev_deg, pad=1.22):
    """TRAP 1: distance and clip are DERIVED from the measured bounds, never
    defaulted. A clip_end of 100 on a 700-unit model renders an empty frame and
    reports success."""
    cx = (lo[0]+hi[0])*0.5; cy = (lo[1]+hi[1])*0.5; cz = (lo[2]+hi[2])*0.5
    cam = bpy.data.objects.new(name, bpy.data.cameras.new(name))
    bpy.context.scene.collection.objects.link(cam)
    cam.data.lens = 52
    # FINDING TEN - DISTANCE WAS A GUESSED MULTIPLE OF THE LONGEST SIDE AND IT
    # CLIPPED EVERY TALL TIER. `radius * 2.35` has no knowledge of the lens or the
    # frame aspect, so an 11.14 m house in a 960x595 frame ran off the top and the
    # border check reported alpha 1.0 on t2/front, t3/front and t3/side. Distance
    # is now DERIVED: the bounding-sphere radius over the tangent of the NARROWER
    # half-FOV, which is the axis that actually crops. The vertical is the narrow
    # axis on a wide frame, which is exactly why tall buildings were the ones cut.
    R = 0.5 * math.sqrt((hi[0]-lo[0])**2 + (hi[1]-lo[1])**2 + (hi[2]-lo[2])**2)
    R = max(R, 0.5)
    sc = bpy.context.scene
    ar = sc.render.resolution_y / float(max(1, sc.render.resolution_x))
    hf_x = math.atan(0.5 * cam.data.sensor_width / cam.data.lens)
    hf_y = math.atan(0.5 * cam.data.sensor_width * ar / cam.data.lens)
    radius = R
    az = math.radians(az_deg); el = math.radians(elev_deg)
    dist = R / math.tan(max(1e-3, min(hf_x, hf_y))) * pad
    cam.location = (cx + dist*math.cos(el)*math.sin(az),
                    cy - dist*math.cos(el)*math.cos(az),
                    cz + dist*math.sin(el))
    # FINDING SEVEN - MY OWN AIM WAS 304 DEGREES OUT AND ONLY THE BLANK CHECK SAW IT.
    # For a camera with euler (rx, 0, rz) Blender's forward is
    #   D = (-sin(rz)*sin(rx), cos(rz)*sin(rx), -cos(rx)),
    # so rx = acos(-dz/|d|) and rz = atan2(-dx, dy). The first cut used
    # rz = atan2(-dx, -dy) + pi, which negates the x term: aiming at the origin
    # from (+10.06, -18.92, 9.61) gave rz 332 deg where 28 deg is correct, and
    # EVERY per-tier frame rendered empty while the renderer reported success -
    # trap 1, verbatim. The three ladder frames still had content only because the
    # ladder is 46 m wide, which is how a wrong aim can look like a tight crop.
    d = (cx - cam.location[0], cy - cam.location[1], cz - cam.location[2])
    dlen = max(1e-6, math.sqrt(d[0]*d[0] + d[1]*d[1] + d[2]*d[2]))
    cam.rotation_euler = (math.acos(max(-1.0, min(1.0, -d[2]/dlen))), 0.0,
                          math.atan2(-d[0], d[1]))
    cam.data.clip_start = max(0.05, dist - radius*3.0)
    cam.data.clip_end = dist + radius*6.0
    return cam

def shoot(path, cam):
    bpy.context.scene.camera = cam
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return path

def check_png(path):
    """Blender has numpy but NO PIL. Read as Non-Color so sRGB bytes round-trip.
    Returns opaque-pixel count and the MAX ALPHA ON THE BORDER - trap 2: a
    clipped subject is not a blank one, so the blank check alone cannot see a
    frame clip."""
    import numpy as np
    img = bpy.data.images.load(path, check_existing=False)
    img.colorspace_settings.name = 'Non-Color'
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    a = px[:, :, 3]
    border = max(float(a[0, :].max()), float(a[-1, :].max()),
                 float(a[:, 0].max()), float(a[:, -1].max())) if w and h else 1.0
    opaque = int((a > 0.5).sum())
    bpy.data.images.remove(img)
    return {"w": w, "h": h, "opaque_px": opaque, "border_alpha": round(border, 4),
            "blank": opaque == 0, "clipped": border > 0.02}

# ---------------------------------------------------------------- SIGNATURE PASS
# 1 Dec 2026, art lane. Houses are 61 of the 66 buildings and the only family
# with no signature. A HOUSE IS WHERE SOMEONE LIVES: wood for the hearth, water
# at the door, a line of washing, a bed of herbs. Wear tracks tier by MATERIAL,
# COUNT and TIDINESS: t1 strewn and make-do, t2 stacked and in use, t3 racked
# off the ground and edged in stone. All procedural, KIT_MAT_NAMES only, so
# _dress() textures them. Everything is named sig_* so the gate can hide it.
# Props stay on the SIDE and BACK of the body (<= 0.6 m beyond the body AABB,
# inside the plot margin) and <= 0.36 m in FRONT - the carriageway rule.
SIG_FLOOR_PX = 500
NOSIG = flag("--nosig")
SIG_SIDE, SIG_BACK, SIG_FRONT = 0.6, 0.6, 0.36

def cyl(name, r, h, c, m, axis="z", seg=10, r2=None):
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg,
                          radius1=r, radius2=(r if r2 is None else r2), depth=h)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); o.data.materials.append(m); o.location = c
    if axis == "x":
        o.rotation_euler[1] = math.pi / 2
    elif axis == "y":
        o.rotation_euler[0] = math.pi / 2
    bpy.context.collection.objects.link(o)
    return o

def rbox(name, size, c, m, rot=(0.0, 0.0, 0.0)):
    o = box(name, size, c, m); o.rotation_euler = rot; return o

def _door_x():
    bpy.context.view_layer.update()
    xs = []
    for o in meshes():
        if "Door_" in o.name and o.data.vertices:
            xs.append(sum((o.matrix_world @ v.co).x for v in o.data.vertices) / len(o.data.vertices))
    return sum(xs) / len(xs) if xs else 0.0

def add_signature(t, m):
    if NOSIG:
        return
    lo, hi = m["lo"], m["hi"]
    E, W_, F, B = hi[0], lo[0], lo[1], hi[1]
    Wd = _door_x(); Ym = (F + B) * 0.5
    wood, wear, dirt = mat("MI_WoodTrim"), mat("MI_WoodTrim_Wear"), mat("MI_Dirt")
    iron, stone, plast = mat("MI_MetalOrnaments"), mat("MI_RockTrim"), mat("MI_Plaster")
    vine, grass = mat("MI_Vine"), mat("MI_Grass")
    n0 = set(meshes())
    sc = min(1.0, (E - W_) / 8.0)
    def cx(o):
        return max(W_ + 0.45, min(E - 0.45, Wd + o * sc))
    X = E + 0.26                         # centre line of the east strip
    if t == "t1":
        # strewn logs, a bucket, a leaning hurdle and a midden: nothing tidy
        for i, (dx, dy, ln) in enumerate([(-0.08, 1.55, 1.25), (0.18, 1.45, 1.00),
                                          (-0.10, 2.95, 1.10), (0.16, 3.20, 0.85)]):
            cyl("sig_log_%d" % i, 0.11, ln, (X + dx, F + dy, 0.11), wear, axis="y", seg=8)
        cyl("sig_log_top", 0.10, 1.0, (X + 0.04, F + 1.5, 0.31), wear, axis="y", seg=8)
        cyl("sig_bucket", 0.15, 0.30, (cx(+0.9), F - 0.16, 0.15), wear, r2=0.19)
        cyl("sig_bucket_hoop", 0.17, 0.04, (cx(+0.9), F - 0.16, 0.24), iron, r2=0.17)
        yh = min(Ym + 1.2, B - 1.2)
        rbox("sig_hurdle", (0.07, 1.6, 1.05), (X + 0.02, yh, 0.50), wear, rot=(0.0, -0.22, 0.0))
        for k, dy in enumerate((-0.7, 0.7)):
            box("sig_hurdle_stake_%d" % k, (0.07, 0.07, 1.0), (X - 0.05, yh + dy, 0.50), wood)
        box("sig_midden", (0.62, 1.1, 0.14), (X, B - 0.8, 0.07), dirt)
        box("sig_midden_heap", (0.45, 0.55, 0.24), (X - 0.02, B - 0.8, 0.14), dirt)
    elif t == "t2":
        # a stacked woodpile with end stakes, a bench and a lidded barrel at the
        # door, and a washing line with five cloths: all in use, all tidy enough
        for layer, (cnt, z) in enumerate(((9, 0.12), (8, 0.34), (7, 0.56))):
            for i in range(cnt):
                y = F + 0.55 + 0.25 * i + (0.125 if layer == 1 else 0.25 if layer == 2 else 0.0)
                cyl("sig_wood_%d_%d" % (layer, i), 0.11, 0.52, (X, y, z), wood, axis="x", seg=8)
        for k, y in enumerate((F + 0.42, F + 0.55 + 0.25 * 8 + 0.15)):
            box("sig_wood_stake_%d" % k, (0.08, 0.08, 0.85), (X, y, 0.42), wear)
        yb = F - 0.19
        box("sig_bench_top", (1.30, 0.32, 0.07), (cx(-1.6), yb, 0.43), wood)
        for k, dx in enumerate((-0.55, 0.55)):
            box("sig_bench_leg_%d" % k, (0.09, 0.26, 0.40), (cx(-1.6) + dx, yb, 0.20), wood)
        cyl("sig_barrel", 0.27, 0.72, (cx(+1.3), F - 0.07, 0.36), wood, seg=12, r2=0.27)
        for k, z in enumerate((0.18, 0.54)):
            cyl("sig_barrel_hoop_%d" % k, 0.285, 0.05, (cx(+1.3), F - 0.07, z), iron, seg=12)
        cyl("sig_barrel_lid", 0.25, 0.04, (cx(+1.3), F - 0.07, 0.74), wear, seg=12)
        y0 = Ym + 0.8; y1 = min(y0 + 2.8, B - 0.5)
        for k, y in enumerate((y0, y1)):
            box("sig_post_%d" % k, (0.10, 0.10, 2.2), (X, y, 1.10), wood)
        box("sig_line", (0.03, y1 - y0, 0.03), (X, (y0 + y1) / 2, 2.02), wear)
        for k in range(5):
            yy = y0 + 0.28 + (y1 - y0 - 0.5) * k / 4.0
            box("sig_cloth_%d" % k, (0.03, 0.34 + 0.07 * (k % 3), 0.75 - 0.08 * (k % 2)),
                (X, yy, 1.62), plast)
    else:
        # t3: stone-edged herb beds, a roofed rack with the wood OFF THE GROUND,
        # planters either side of the door, a hooped barrel on a stone plinth
        yb0 = Ym + 0.6; yb1 = min(yb0 + 3.4, B - 0.4); L = max(1.0, yb1 - yb0); yc = (yb0 + yb1) / 2
        for k, sx in enumerate((-0.21, 0.21)):
            box("sig_bed_edge_%d" % k, (0.08, L, 0.28), (X + sx, yc, 0.14), stone)
        for k, yy in enumerate((yb0, yb1)):
            box("sig_bed_end_%d" % k, (0.50, 0.08, 0.28), (X, yy, 0.14), stone)
        box("sig_bed_soil", (0.34, L - 0.08, 0.22), (X, yc, 0.11), dirt)
        nv = max(3, int(L / 0.36))
        for i in range(nv):
            yy = yb0 + 0.2 + (L - 0.4) * i / max(1, nv - 1)
            box("sig_herb_%d" % i, (0.22, 0.24, 0.26 + 0.07 * (i % 3)), (X, yy, 0.34), vine)
        r0 = F + 0.5
        for k in range(3):
            box("sig_rack_foot_%d" % k, (0.50, 0.22, 0.20), (X, r0 + 0.05 + 0.95 * k, 0.10), stone)
        for layer, (cnt, z) in enumerate(((8, 0.31), (7, 0.53), (6, 0.75))):
            for i in range(cnt):
                y = r0 + 0.1 + 0.25 * i + (0.125 if layer == 1 else 0.25 if layer == 2 else 0.0)
                cyl("sig_rackwood_%d_%d" % (layer, i), 0.11, 0.50, (X, y, z), wood, axis="x", seg=8)
        for k, (sx, yy) in enumerate(((-0.27, r0), (0.27, r0), (-0.27, r0 + 2.1), (0.27, r0 + 2.1))):
            box("sig_rack_post_%d" % k, (0.08, 0.08, 1.45), (X + sx, yy, 0.725), wood)
        box("sig_rack_roof", (0.60, 2.4, 0.06), (X, r0 + 1.05, 1.48), wood)
        for k, sx in enumerate((-1.15, 1.15)):
            box("sig_planter_%d" % k, (0.42, 0.28, 0.34), (cx(sx), F - 0.16, 0.17), stone)
            box("sig_planter_bush_%d" % k, (0.34, 0.22, 0.30), (cx(sx), F - 0.16, 0.48), vine)
        box("sig_plinth", (0.70, 0.56, 0.10), (cx(+2.2), F - 0.06, 0.05), stone)
        cyl("sig_barrel", 0.27, 0.72, (cx(+2.2), F - 0.06, 0.46), wood, seg=12)
        for k, z in enumerate((0.28, 0.64)):
            cyl("sig_barrel_hoop_%d" % k, 0.285, 0.05, (cx(+2.2), F - 0.06, z), iron, seg=12)
    new = [o for o in meshes() if o not in n0]
    bpy.context.view_layer.update()
    slo = [1e9] * 3; shi = [-1e9] * 3
    for o in new:
        for c in o.bound_box:
            w = o.matrix_world @ __import__("mathutils").Vector(c)
            for i in range(3):
                slo[i] = min(slo[i], w[i]); shi[i] = max(shi[i], w[i])
    m["sig"] = {"n": len(new), "lo": [round(v, 3) for v in slo], "hi": [round(v, 3) for v in shi],
                "over": {"east": round(shi[0] - E, 3), "west": round(W_ - slo[0], 3),
                         "front": round(F - slo[1], 3), "back": round(shi[1] - B, 3)},
                "door_x": round(Wd, 3)}

def moved_px(pa, pb, thr=0.03):
    import numpy as np
    arrs = []
    for pth in (pa, pb):
        img = bpy.data.images.load(pth, check_existing=False)
        img.colorspace_settings.name = 'Non-Color'
        w, h = img.size
        arrs.append(np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4))
        bpy.data.images.remove(img)
    return int((np.abs(arrs[0] - arrs[1]).max(axis=2) > thr).sum())

# ---------------------------------------------------------------- main
BUILDERS = {"t1": build_t1, "t2": build_t2, "t3": build_t3}

def door_names():
    return [o.name for o in meshes() if o.name.startswith("Door_")]

def main():
    tiers = {}
    for t in ("t1", "t2", "t3"):
        if ONLY and ONLY != t:
            continue
        m = BUILDERS[t]()
        m["doors"] = door_names()
        m["height"] = round(m["hi"][2] - m["lo"][2], 4)
        m["footprint"] = [round(m["hi"][0]-m["lo"][0], 4), round(m["hi"][1]-m["lo"][1], 4)]
        add_signature(t, m)
        tiers[t] = m
        if not NOGLB:
            dest = os.path.join(OUTDIR, "town_house_%s_%s.glb" % (SHAPE, t))
            # FINDING FIFTEEN: the first export shipped TEXTURES - 2.4 MB of
            # sidecar .jpg per-tier copies of mk_house_a's own maps, and fatter
            # glbs than the base model. Both are dead weight AND off-convention:
            # town.gd:64 says this family is "exported with NO embedded textures
            # (49.8 MB -> 0.75 MB)" because the kit's 26 textures live in the
            # project once and `_dress()` supplies them by material NAME. No
            # existing tier ladder ships a `town_*_T_*.jpg`. Images are dropped;
            # the material names, which are the actual API, are kept.
            bpy.ops.export_scene.gltf(filepath=dest, export_format='GLB',
                                      export_apply=True, use_selection=False,
                                      export_image_format='NONE')
            m["glb"] = dest
            m["glb_bytes"] = os.path.getsize(dest)
        # per-tier shot, from the two angles the watermill lesson demands
        setup_world(aspect=1.0)
        for tag, az, el in (("front", 28, 20), ("side", 104, 16)):
            c = aim_camera("c_%s" % tag, m["lo"], m["hi"], az, el)
            p = shoot(os.path.join(RDIR, "%shouse_%s_%s_%s.png" % (TAG, SHAPE, t, tag)), c)
            m.setdefault("shots", {})[tag] = check_png(p)
            sigs = [o for o in meshes() if o.name.startswith("sig_")]
            if sigs:
                for o in sigs:
                    o.hide_render = True
                pw = shoot(os.path.join(RDIR, "_sig_without.png"), c)
                m.setdefault("sig_px", {})[tag] = moved_px(p, pw)
                for o in sigs:
                    o.hide_render = False
                os.remove(pw)
            else:
                m.setdefault("sig_px", {})[tag] = -1
        REPORT["tiers"][t] = {k: v for k, v in m.items() if k != "mat_z"}
        REPORT["tiers"][t]["mat_z"] = m["mat_z"]

    # ---- the side-by-side ladder: the three tiers in ONE frame, L1 / L5 / L9.
    # FINDING NINE - THE FIRST VERSION OF THIS SHEET SHOWED ONE TIER AND READ AS
    # THREE. It called BUILDERS[t]() three times into "the same scene", but every
    # builder begins with import_base()/wipe(), i.e. read_factory_settings - so
    # each call DESTROYED the tiers already placed and the sheet contained only
    # t3 over a full-frame ground slab. The blank check cannot see that fault
    # (the frame is full of geometry) and the border check only said "clipped".
    # It showed up as opaque_px = 2,073,600 = exactly 1920x1080, which is also
    # the resolution wipe() silently restored under my own 960 setting - so one
    # impossible number exposed both halves.
    # THE SHEET NOW IMPORTS THE THREE EXPORTED .glb FILES instead of re-running
    # the builders, which is strictly better evidence: it proves the files that
    # actually ship, not the scene that made them.
    if len(tiers) == 3 and not NOGLB:
        wipe(); setup_world(aspect=0.52)
        # FINDING C-FOUR: THE SHEET'S OWN LAYOUT WAS HARDCODED AND IT HID THE
        # LADDER ON A WIDE SHAPE. xs was {-11.0, 0.0, 11.5}, chosen when the only
        # shapes were a (8.25 wide) and b (5.51). c is 9.95 wide, so those same
        # three slots left 1.55 m of air between t2 and t3, the silhouettes merged
        # from the stream camera, and the 34 m ground slab was too short for the
        # row - t1's eave hung off the end of it. Nothing went red: the sheet was
        # full of geometry, nothing was blank and nothing touched the frame edge.
        # The side-by-side sheet IS the acceptance test, so a sheet that crowds a
        # wide shape can lose a ladder that is actually fine. Spacing and slab are
        # now DERIVED from each tier's own measured footprint, with a constant gap
        # of air, so d (wider again) gets the same reading this does.
        GAP = 3.0
        ws = [tiers[t]["footprint"][0] for t in ("t1", "t2", "t3")]
        total = sum(ws) + 2 * GAP
        xs = {}; cur = -total / 2.0
        for t, w in zip(("t1", "t2", "t3"), ws):
            xs[t] = cur + w / 2.0
            cur += w + GAP
        maxd = max(tiers[t]["footprint"][1] for t in ("t1", "t2", "t3"))
        # NOT under REPORT["ladder"] - that dict is iterated as "every entry is a
        # shot", so parking a layout record in it threw KeyError: 'blank' AFTER all
        # four frames had been written. BLENDER STILL EXITED rc 0 ON THAT
        # TRACEBACK, so the only thing that caught it was the report being older
        # than the PNGs beside it. A return code is not a gate on this bridge.
        REPORT["ladder_layout"] = {
            "x": {k: round(v, 2) for k, v in xs.items()},
            "widths": [round(w, 2) for w in ws], "gap_m": GAP,
            "why": "derived from measured footprints; hardcoded slots crowded c"}
        for t in ("t1", "t2", "t3"):
            before = set(bpy.context.scene.objects)
            bpy.ops.import_scene.gltf(filepath=os.path.join(OUTDIR, "town_house_%s_%s.glb" % (SHAPE, t)))
            fresh = [o for o in bpy.context.scene.objects if o not in before]
            for o in fresh:
                if o.parent is None:
                    o.location.x += xs[t]
                o.name = "%s__%s" % (t, o.name)
        box("Ground", (total + 2 * GAP, maxd + 2 * GAP, 0.3), (0.0, 0.0, -0.15),
            mat("MI_Dirt"))
        # FINDING THIRTEEN: framing off the FULL bounds let the ground slab set the
        # bounding sphere, so the three houses sat in the middle quarter of an
        # otherwise empty frame. The subject is the houses; the ground is a prop.
        m = measure()
        gs = [o for o in meshes() if o.name.startswith("Ground")]
        for o in gs:
            o.hide_render = False
        subj_lo, subj_hi = [1e9]*3, [-1e9]*3
        dgx = bpy.context.evaluated_depsgraph_get()
        for o in meshes():
            if o.name.startswith("Ground"):
                continue
            oe = o.evaluated_get(dgx); mm = oe.to_mesh(); mwx = oe.matrix_world
            for v in mm.vertices:
                w = mwx @ v.co
                for i in range(3):
                    subj_lo[i] = min(subj_lo[i], w[i]); subj_hi[i] = max(subj_hi[i], w[i])
            oe.to_mesh_clear()
        m = {"lo": subj_lo, "hi": subj_hi}
        for tag, az, el in (("stream", 22, 17), ("second", 70, 26), ("over", 10, 58)):
            c = aim_camera("lad_%s" % tag, m["lo"], m["hi"], az, el, pad=1.12)
            p = shoot(os.path.join(RDIR, "house_%s_ladder_%s.png" % (SHAPE, tag)), c)
            REPORT.setdefault("ladder", {})[tag] = check_png(p)

    REPORT["gates"] = gates(tiers)

    # ---- RED-PROOF: the same blank/border gate over an EMPTY frame must FAIL.
    # Trap 6: ask what a PASS looks like if the subject is absent.
    wipe(); setup_world()
    c = aim_camera("rp", [-5,-5,0], [5,5,5], 28, 20)
    p = shoot(os.path.join(RDIR, "_redproof_empty.png"), c)
    rp = check_png(p)
    REPORT["redproof_empty_frame"] = {**rp,
        "gate_went_red": bool(rp["blank"]),
        "why": "if this reads blank:false the blank check cannot see an absent subject"}

    gs = REPORT["gates"]
    allshots = []
    for t, d in REPORT["tiers"].items():
        for tag, s in (d.get("shots") or {}).items():
            allshots.append(("%s/%s" % (t, tag), s))
    for tag, s in (REPORT.get("ladder") or {}).items():
        if not (isinstance(s, dict) and "blank" in s):
            REPORT["errors"].append("ladder entry %r is not a shot record" % tag)
            continue
        allshots.append(("ladder/%s" % tag, s))
    if not allshots:
        REPORT["errors"].append("RED ON EMPTY: no shot records to check at all")
    REPORT["blanks"] = [n for n, s in allshots if s["blank"]]
    REPORT["clipped"] = [n for n, s in allshots if s["clipped"]]
    REPORT["verdict"] = ("GREEN" if (all(v.get("ok") for v in gs.values())
                                     and not REPORT["blanks"]
                                     and not REPORT["clipped"]
                                     and not REPORT["errors"]
                                     and REPORT["redproof_empty_frame"]["gate_went_red"])
                         else "RED")
    dest = os.path.join(RDIR, "_report.json")
    open(dest, "w").write(json.dumps(REPORT, indent=1))
    print("=" * 64)
    print("VERDICT", REPORT["verdict"])
    for k, v in gs.items():
        print("  gate %-18s %s" % (k, "ok" if v.get("ok") else "RED"))
    print("  blanks", REPORT["blanks"], "clipped", REPORT["clipped"])
    print("  errors", REPORT["errors"])
    print("  redproof empty frame blank =", REPORT["redproof_empty_frame"]["blank"])
    for t in sorted(REPORT["tiers"]):
        d = REPORT["tiers"][t]
        print("  %s h=%-7s foot=%-18s tris=%-6s tiles=%s doors=%s" %
              (t, d["height"], d["footprint"], d["tris"],
               d["mat_polys"].get("MI_RoundTiles", 0), d.get("doors")))
    print("WROTE", dest)

main()
