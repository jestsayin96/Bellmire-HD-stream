"""watermillgen - THE WATERMILL, TIERS 1 TO 3. EXTERIOR ONLY.

  blender -b -noaudio -P tools/art/watermillgen.py -- --repo <repo> [--px 1024]
                                                      [--only watermill_t1] [--noglb]

28 Nov 2026, 22:3x-23:xx CST. Art lane. The row (plan, TAKE THIS NEXT, ART,
the 22:34 block): "SO TAKE THE WATERMILL. Four families have words but no mesh
ladder - watermill, windmill, workshop, market_hall. Content wrote the
watermill at C-262 alongside the granary, so it is the one with its words
already waiting. Same discipline - street wall pinned, door span held on every
tier, three tiers rendered side by side with the knight for scale - and ship
the siblings with it."

WHAT I CHECKED FOR FIRST, MEASURED OFF THE TREE AND NOT REMEMBERED
------------------------------------------------------------------
`assets/buildings/` holds `town_{barracks,chapel,granary,hall,inn,market,
sawmill,well}_t*.glb` and NO `town_watermill_t*`. So this ladder genuinely does
not exist. `lm_watermill.glb` DOES exist and is the model these tiers replace,
so every number below is its own, read off
`renders/art/town/_glbprobe_all_buildings.json` rather than from the granary.

*** THE ONE FINDING THAT CHANGES THE WHOLE JOB: THE WHEEL IS NOT IN THE MESH.
*** IT IS BUILT IN GDSCRIPT, AND CONTENT NAMES A WHEEL AT ALL THREE TIERS.
`town.gd:_watermill_at()` builds the wheel procedurally after instancing the
glb: 12 `BoxMesh` paddles of 1.2 x 0.9 x 0.12 on a TAU/12 ring at radius 2.5,
two `TorusMesh` rims (inner 2.3, outer 2.55) at x +-0.55, a 3.2 m
`CylinderMesh` axle, all on one wood material, registered in `_spinners` at
-0.6 rad/s. It is parented at `pos.z - dep * 0.5 - 2.9`, i.e. 2.9 m BEHIND the
back wall, where `dep = _depth_of("lm_watermill") = 8.0` (town.gd:29).
Three consequences, and they are the spine of this file:
  (a) NO TIER MESH CONTAINS A WHEEL. Authoring one would put a second wheel
      2.9 m in front of the engine's. The mesh is the mill HOUSE; the wheel is
      the engine's. Said once here and once in the summary.
  (b) THE DEPTH CONSTANT IS LOAD-BEARING IN A WAY THE GRANARY'S WAS NOT. The
      granary's 8.0 fed the forecourt and the prop radius. Here it ALSO places
      the wheel and sizes the plinth `_box(width + 0.6, 3.2, dep + 0.6)`. A
      tier that changed depth would slide the wheel off the back wall and
      resize the bank plinth under it. So all three tiers hold lm_watermill's
      own 8.0 body depth EXACTLY, and t3 grows UP, as the granary's did.
  (c) CONTENT'S WHEEL LADDER - "An open wheel" -> "a wooden wheel" -> "an
      iron-shod wheel" - CANNOT BE DELIVERED BY THIS MESH AND IS NOT CLAIMED
      HERE. It is one wooden wheel at every tier today. That is a town.gd
      change, named exactly in the summary as a wiring item for the game build
      lane. I do not reach for town.gd.

CONTENT'S WORDS (data/lore_lines.json town_buildings.landmarks.watermill,
read off origin/main because W5's copy of that file is behind) - BUILT TO:
  t1 "The Race and Wheel"   see: "An open wheel on a stream, a timber lean-to,
                                  a millstone inside."
                            crier: "A wheel in the stream and a lean-to over
                                  the stone. It turns when the water does."
  t2 "The Watermill"        see: "A stone and timber mill house, a wooden
                                  wheel, a sluice gate, a mill pond."
                            crier: "...has walls and a sluice. The miller
                                  sleeps through the noise now."
  t3 "The Mill on the Ford" see: "A stone mill with an iron-shod wheel, a
                                  stone weir, a bridge, carts waiting."
                            crier: "...grinds day and night."
So the WEAR LADDER is content's own: NO WALLS AT ALL (an open lean-to over a
stone) -> walls and a sluice -> cut stone, a weir, two storeys. t1 is not a
shabby house; it is not a house. That is why t1 has no door leaf (below).

THE CONTRACT, EVERY NUMBER lm_watermill's OWN
---------------------------------------------
probe, `lm_watermill.glb`: 71 nodes, 29,936 tris, bounds x +-4.1249,
y -0.0071..11.136, z -4.8288..+4.854; dims 8.2498 x 11.1431 x 9.6827.
  - WALL STOREY BANDS at y_lo 0.00 and 3.12 -> TWO storeys of 3.1227. So
    lm_watermill is ALREADY a two-storey mill house, unlike lm_granary's one.
    t3 therefore lands on the model's own height rather than towering over a
    one-storey model, and t1/t2 sit below it.
  - CORNERS at x -3.353..-2.822 and +2.647..+3.178 -> body x +-3.0, W_MODS 3.
  - BODY DEPTH z +-4.0 -> d_mods 4, which is town.gd's 8.0 to the millimetre.
  - DOOR: `Wall_UnevenBrick_Door_Round.014` spans x -1.000..+1.000, so the bay
    centre is x 0.0 - NOT the granary's -2.0. On the kit's 2 m grid with
    W_MODS 3 that is BAY INDEX 1 (bay_loc S: -W/2 + GRID/2 + i*GRID).
  - THE LEAF IS `Door_4_Round`, NOT `Door_2_Round`. lm_watermill's
    `Door_4_Round.005` spans x -0.043..+1.072 and y(Godot z) 3.882..4.092.
    granarygen measured `Door_2_Round` unrotated at x -0.0427..+1.0728, and
    `Door_4_Round` reproduces lm_watermill's span at a bay of 0.0 with NO
    centring offset, exactly as the granary's and the sawmill's did. So the
    leaf takes no offset here either. Door_4_Round.gltf is present in PACK.
  - ROOF is the SAME `Roof_RoundTiles_6x8`, placed unrotated over a body at
    +-4.0, spanning z -4.8288..+4.854. So its 4.854 end is the FRONT end and
    this model's front overhang is 0.854 - granarygen's number, and this file
    ASSERTS that granarygen still holds it rather than copying the digits.

*** THE LATTICE IS IN THE LANDMARK AND IT IS NOT IN ANY TIER. ***
`TOWN_LATTICE_AUDIT.md`: lm_watermill carries ONE `Wall_Plaster_WoodGrid`, and
`TOWN_OPENING_LIST.md` lists it as one of lm_watermill's 2 unbacked openings -
node 26 at x 2.89, y 4.68, z -3.00, hole 0.2144, on the +x side wall at UPPER
storey, "open by design: no". The other is the door, which is open by design.
No tier here places `Wall_Plaster_WoodGrid` at all; the upper side bays take
backed wide/thin windows under the companion rule. This does not fix the
landmark - that defect is still open and still this lane's - and this file
does not pretend otherwise.

HOW THIS FILE'S GATE DIFFERS FROM THE GRANARY'S, EACH DEPARTURE DECLARED
------------------------------------------------------------------------
1. *** THE INHERITED FRONT-LINE GATE CANNOT FAIL, AND I AM SAYING SO RATHER
   *** THAN SHIPPING IT AS A PASS. *** granarygen gate 1 computes
   `front_line = -body_d/2 + dy` and every builder returns `dy = FRONT_Y +
   D/2.0`, so the subtraction is algebraically FRONT_Y whatever the geometry
   does. It is a tautology: a builder could put its walls anywhere and that
   gate would still read green. It is kept here (cheap, and it catches a
   builder that computes dy a different way) but it is recorded in the report
   as `tautological_by_construction: true`, and the facade is pinned instead
   by gate 3b below, which measures geometry. That is this run's instrument
   finding and it is the shape of fault this lane keeps catching: a number
   that cannot move is not a measurement.
2. GATE 3b - THE AUTHORED LEAF IS PINNED IN **Y** AS WELL AS X, against
   lm_watermill's own -4.0920..-3.8820. A leaf at the right x on the wrong
   wall would pass the granary's gate. This one fires.
3. T1 CARRIES NO DOOR LEAF, BY SPEC, AND THE GATE IS INVERTED FOR IT. Content's
   t1 has no walls; its t2 crier says the mill "has walls" NOW. A door leaf on
   an open lean-to would be a door standing in air. So: t1 red if a leaf is
   present, t2/t3 red if one is absent. The granary's blanket "every tier
   carries the authored leaf" is wrong for this family and is not copied.
   WIRING CHECK, stated as a question I could not close from the art side:
   `town.gd:1728-1740` picks `_house_door` off the largest-+z `Door_*` node,
   but that is the HOUSE path; `_build_watermill` registers no `_site()` and no
   `_house_door`, so nothing appears to read a door node off this landmark. If
   the game build lane wires one, t1 is the tier with no node to find.
4. THE LIGHT GATE IS INVERTED THE OTHER WAY FROM THE GRANARY'S. A granary is
   never lit and granarygen reds on ANY light. Here content's t3 crier is
   "grinds day and night" - so t3 MUST carry a light, and t1/t2 must not,
   because t2's own crier has the miller ASLEEP. Argued from the criers, not
   from a house style.
5. T1'S SEE-THROUGH CAP IS DELIBERATELY LOOSE (0.52) AND THAT MAKES IT A WEAK
   GATE - SAID OUT LOUD. An open-sided lean-to IS mostly holes; that is
   content's "open". So solidity cannot carry t1. What carries t1 is the
   `seen` moved-pixel test on the millstone and on the lean-to frame: if the
   shed were empty or the stone invisible, those fire and solidity would not.
"""
import argparse, json, math, os, sys

import bpy, numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import lordgen as G
import lordlib as L
import townlib as T
import hallgen as H          # the PROVEN pack layer
import chapelgen as C        # the PROVEN front-anchored tier layer
import granarygen as Gr      # the PROVEN 6xN roof + plinth + ironwork layer

STOREY, GRID = H.STOREY, H.GRID
place = H.place
nave_box, bay_loc = C.nave_box, C.bay_loc
SIDE_OUT_RZ = C.SIDE_OUT_RZ
seen = C.seen
shift_group = Gr.shift_group
plinth = Gr.plinth
door_bands = Gr.door_bands

CANON = {
    "watermill_t1": ("The Race and Wheel", 1,
                     "An open timber lean-to over a stone, a millstone inside."),
    "watermill_t2": ("The Watermill", 2,
                     "A stone and timber mill house, walls, a sluice gate."),
    "watermill_t3": ("The Mill on the Ford", 3,
                     "A stone mill, two storeys, a stone weir, lit at night."),
}
ORDER = ("watermill_t1", "watermill_t2", "watermill_t3")

# ----------------------------------------------------------- the contract
W_MODS = 3                     # 6.0 m; lm_watermill's corners sit at x +-3.0
D_MODS = 4                     # 8.0 m; town.gd HOUSES["lm_watermill"].depth
FRONT_Y = -4.0                 # the street wall line. FIXED on every tier.
DOOR_X = 0.0                   # lm_watermill's own bay centre (x -1.0..+1.0)
DOOR_BAY = 1                   # bay_loc('S', 1, 6, D) -> x 0.0 exactly
GABLE_OVERHANG = 0.854         # lm_watermill's OWN front overhang (6x8 asym.)
PLOT_X = 4.1249                # lm_watermill's own measured half-width
PLOT_Y_FRONT = -4.8540         # its roof front edge (Godot z +4.854)
PLOT_Y_BACK = 4.8288           # its roof back edge  (Godot z -4.8288)
LEAF_X = (-0.0427, 1.0728)     # Door_4_Round at bay 0.0, NO offset
LEAF_Y = (-4.0920, -3.8820)    # lm_watermill's own Door_4_Round.005 y span
MODEL_TOP = 11.136             # lm_watermill's own measured height
ROOF_OVER_WALLTOP = 4.8900     # 11.136 - 6.2454: the 6x8's rise above wall top

# ASSERT THE INHERITED NUMBER RATHER THAN RE-TYPING IT. If granarygen's
# overhang is ever changed, this file must fail loudly instead of drifting
# 25 mm the way the sawmill's roof did.
assert abs(Gr.GABLE_OVERHANG - GABLE_OVERHANG) < 1e-9, \
    "granarygen.GABLE_OVERHANG moved to %r - re-measure before shipping" \
    % (Gr.GABLE_OVERHANG,)

PLINTH_H = 0.95                # t3's cut-stone course (granarygen's figure)
LEANTO_FRONT_Z = 2.60          # t1 eave at the street
LEANTO_BACK_Z = 3.50           # t1 high edge at the race
LEANTO_W = 5.20                # inside +-4.1249 with its overhang
LEANTO_D = 5.00
BASE_H = 0.34                  # the stone t1's lean-to stands "over"

# PER-TIER SEE-THROUGH CAP. t1 is an OPEN shed and its cap is loose on
# purpose - see the header, departure 5: solidity does not carry t1.
SEE_THROUGH_CAP = {"watermill_t1": 0.52, "watermill_t2": 0.22,
                   "watermill_t3": 0.18}

TIMBER = Gr.TIMBER             # 1 dark/weathered, 2 mid, 3 fresh
# *** THE WEAR LADDER RAN BACKWARDS AND I FOUND IT BY LOOKING, NOT BY A GATE.
# Pass 1 used STONE[1] = (0.300, 0.292, 0.274). Every number gate passed and
# the picture showed a tier-1 make-do shed standing on a GLEAMING WHITE PAD,
# brighter than t3's fresh cut stone - the exact inversion of Mr. E's rule 2,
# on the item whose whole spec that rule is. These are LINEAR albedos: 0.300
# linear is ~0.58 sRGB, a light grey, and the pad blew out against the ground.
# t1 drops to a dark wet river stone. t2 and t3 are UNCHANGED: t3 SHOULD be
# the brightest, because fresh cut stone is what a viewer paid for.
STONE = {1: (0.105, 0.101, 0.094), 2: Gr.STONE[2], 3: Gr.STONE[3]}
# AND THE SECOND HALF OF THE SAME FAULT: the millstones were drawn in the pad's
# own colour, so the thing content names ("a millstone inside") was invisible
# against the thing it sits on. A separate mid grey - still well below t3's
# 0.455 fresh stone, so the ladder still runs the right way - makes it read.
MILLSTONE_RGB = (0.262, 0.255, 0.240)
# t1's timber is its own value, not the granary's: weathered grey-brown, not
# the mid-brown that read as fresh decking in pass 1.
TIMBER_T1 = (0.098, 0.082, 0.060)
DARK = Gr.DARK
IRON = H.IRON

MILLSTONE_FLOOR = 700
MILLSTONE_FLOOR_H_FRAC = 0.30
LEANTO_FLOOR = 1200
LEANTO_FLOOR_H_FRAC = 0.55
SLUICE_FLOOR = 500
SLUICE_FLOOR_H_FRAC = 0.22
WEIR_FLOOR = 420
WEIR_FLOOR_H_FRAC = 0.12
# How far, in pixels, the weir must stand proud of the PLINTH at its
# narrower end in the back view. The weir lip is 8.10 m against the
# plinth's 6.30 m, i.e. 0.90 m proud each side; at this sheet's scale
# that is tens of pixels, so 10 is a floor that a real regression
# (a weir narrowed back inside the plinth) trips and a correct build
# clears comfortably. NOT tuned to the passing number.
WEIR_PROUD_PX = 10
IRON_FLOOR = 180
IRON_FLOOR_H_FRAC = 0.30
PLINTH_FLOOR = 600
PLINTH_FLOOR_H_FRAC = 0.18
DRESS_FLOOR = 300
DRESS_FLOOR_H_FRAC = 0.45
LIGHT_FLOOR = 120
LIGHT_FLOOR_H_FRAC = 0.10


def place_roof(mod, body_front_y, z, objs):
    """granarygen's measured roof lander, re-used unchanged. It places the
    module, MEASURES it, and shifts its front edge onto
    `body_front_y - GABLE_OVERHANG`, which is why the 6x8's asymmetry cannot
    ship as a silent facade drift."""
    return Gr.place_roof(mod, body_front_y, z, objs)


def ground_group(grp, z):
    """Measure a built group and drop it so its lowest point sits at z. Used
    for anything built by rotation, where arithmetic about where a primitive's
    base ended up is exactly the error `L.cone`'s z=0 base already caused the
    granary's staddles."""
    bpy.context.view_layer.update()
    mn, _mx, _ = G.world_bounds(grp)
    for o in grp:
        o.location = (o.location.x, o.location.y, o.location.z + (z - mn.z))
    bpy.context.view_layer.update()


# ------------------------------------------------------- procedural, original
def stone_base(objs, W, D, h=BASE_H, tier=1):
    """"a lean-to over the stone" - content's t1 crier, verbatim. A low dressed
    stone pad the shed stands on and the millstone sits on. Procedural,
    therefore original."""
    ms = L.mat_solid("mill_base_stone", STONE[tier], 0.80, 0.0)
    made = []
    v, f = L.box(W, D, h)
    made.append(L.make("mill_base", L.xform(v, loc=(0.0, 0.0, h / 2.0)), f, ms))
    # a kerb course, so the pad reads as laid stone and not as a grey slab
    v, f = L.box(W + 0.22, D + 0.22, 0.12)
    made.append(L.make("mill_base_kerb", L.xform(
        v, loc=(0.0, 0.0, 0.06)), f, ms))
    objs.extend(made)
    return made


def leanto(objs, W, D, tier=1):
    """THE TIMBER LEAN-TO - content's t1 noun. Six posts and a MONO-PITCH
    board roof, high at the race and low at the street, so the street looks in
    UNDER the eave and sees the stone. Open on every side: content's t1 has no
    walls, and its t2 crier is what announces walls arriving.

    WEAR IS THE SPEC HERE, not a finish: dark weathered timber, a 30 mm gap
    between every board, ONE BOARD MISSING, and one post visibly out of plumb
    with a nailed-on brace. A tier-1 Bellmire is patched and make-do."""
    mt = L.mat_solid("leanto_timber", TIMBER_T1, 0.95, 0.0)
    made = []
    front_y = -D / 2.0
    back_y = D / 2.0
    xs = (-W / 2.0 + 0.30, 0.0, W / 2.0 - 0.30)
    for x in xs:
        # front posts: outer face ON the body front line, so the street face of
        # this tier is the street face of the other two.
        v, f = L.box(0.18, 0.18, LEANTO_FRONT_Z)
        made.append(L.make("leanto_post_f", L.xform(
            v, loc=(x, front_y + 0.09, BASE_H + LEANTO_FRONT_Z / 2.0)), f, mt))
        v, f = L.box(0.18, 0.18, LEANTO_BACK_Z)
        made.append(L.make("leanto_post_b", L.xform(
            v, loc=(x, back_y - 0.09, BASE_H + LEANTO_BACK_Z / 2.0)), f, mt))
    # THE OUT-OF-PLUMB POST AND ITS BRACE. Procedural wear, driven by tier.
    v, f = L.box(0.17, 0.17, LEANTO_FRONT_Z)
    made.append(L.make("leanto_post_leaning", L.xform(
        v, rot=(0.0, 0.085, 0.0),
        loc=(W / 2.0 - 0.30, front_y + 1.70, BASE_H + LEANTO_FRONT_Z / 2.0)),
        f, mt))
    v, f = L.box(0.10, 1.35, 0.09)
    made.append(L.make("leanto_brace", L.xform(
        v, rot=(0.60, 0.0, 0.0),
        loc=(W / 2.0 - 0.34, front_y + 1.05, BASE_H + 1.55)), f, mt))
    # the two wall plates the boards land on
    for y, z in ((front_y + 0.09, BASE_H + LEANTO_FRONT_Z),
                 (back_y - 0.09, BASE_H + LEANTO_BACK_Z)):
        v, f = L.box(W + 0.10, 0.16, 0.14)
        made.append(L.make("leanto_plate", L.xform(
            v, loc=(0.0, y, z - 0.07)), f, mt))
    # THE MONO-PITCH BOARDS. Built flat then rotated, then the whole roof is
    # MEASURED and shifted so its front edge lands on the contract line - the
    # same discipline as place_roof, because trusting trigonometry here is how
    # a 25 mm drift ships.
    span_y = (back_y + 0.30) - (front_y - GABLE_OVERHANG)
    rise = LEANTO_BACK_Z - LEANTO_FRONT_Z
    ln = math.sqrt(span_y * span_y + rise * rise)
    pitch = math.atan2(rise, span_y)
    nb = 11
    bw = (W + 0.50) / float(nb)
    roof = []
    for i in range(nb):
        if i == 7:
            continue            # THE MISSING BOARD - storm damage, tier 1
        bx = -(W + 0.50) / 2.0 + bw * (i + 0.5)
        v, f = L.box(bw - 0.03, ln, 0.07)
        roof.append(L.make("leanto_board", L.xform(
            v, rot=(pitch, 0.0, 0.0),
            loc=(bx, (front_y - GABLE_OVERHANG + back_y + 0.30) / 2.0,
                 BASE_H + (LEANTO_FRONT_Z + LEANTO_BACK_Z) / 2.0 + 0.05)),
            f, mt))
    bpy.context.view_layer.update()
    rmn, _rmx, _ = G.world_bounds(roof)
    want = front_y - GABLE_OVERHANG
    for o in roof:
        o.location = (o.location.x, o.location.y + (want - rmn.y), o.location.z)
    bpy.context.view_layer.update()
    made.extend(roof)
    objs.extend(made)
    return made


def millstone(objs, x, y, tier=1):
    """A MILLSTONE - content's t1 "a millstone inside". TWO stones, because the
    one that READS at stream distance is the upright one: a bedstone lying flat
    on the pad with its eye, and a runner stone stood on edge against a post,
    which is where a mill keeps a spare. Procedural, therefore original.
    L.cone's BASE IS AT z=0, not its centre - granarygen's staddles hovered
    0.305 m in the air on exactly that error - so the upright stone is placed
    by MEASURING the group and dropping it onto the pad."""
    ms = L.mat_solid("millstone", MILLSTONE_RGB, 0.66, 0.0)
    md = L.mat_solid("millstone_eye", DARK, 0.85, 0.0)
    made = []
    # PASS 1 LAID THE BEDSTONE FLUSH ON THE PAD AND IT READ AS A DRAIN COVER.
    # A real bedstone sits on a timber frame (the "husk"), which also lifts it
    # clear of the pad's own silhouette.
    mf = L.mat_solid("millstone_husk", TIMBER_T1, 0.94, 0.0)
    for sx in (-0.66, 0.66):
        v, f = L.box(0.16, 1.60, 0.30)
        made.append(L.make("millstone_husk", L.xform(
            v, loc=(x + sx, y, BASE_H + 0.15)), f, mf))
    v, f = L.cone(0.84, 0.84, 0.26, seg=22)
    made.append(L.make("millstone_bed", L.xform(
        v, loc=(x, y, BASE_H + 0.30)), f, ms))
    # a raised rim, so the stone reads as a thick disc and not as a painted ring
    v, f = L.cone(0.88, 0.88, 0.09, seg=22)
    made.append(L.make("millstone_rim", L.xform(
        v, loc=(x, y, BASE_H + 0.30)), f, ms))
    v, f = L.cone(0.15, 0.15, 0.34, seg=10)
    made.append(L.make("millstone_eye", L.xform(
        v, loc=(x, y, BASE_H + 0.30)), f, md))
    # the dressed furrows: four shallow raised ribs, so the stone is not a puck
    for i in range(4):
        a = i * math.pi / 4.0
        v, f = L.box(1.52, 0.07, 0.035)
        made.append(L.make("millstone_furrow", L.xform(
            v, rot=(0.0, 0.0, a), loc=(x, y, BASE_H + 0.56)), f, ms))
    upright = []
    v, f = L.cone(0.86, 0.86, 0.26, seg=22)
    upright.append(L.make("millstone_runner", L.xform(
        v, rot=(math.pi / 2.0, 0.0, 0.22), loc=(x - 2.05, y + 1.35, 0.0)),
        f, ms))
    v, f = L.cone(0.17, 0.17, 0.30, seg=10)
    upright.append(L.make("millstone_runner_eye", L.xform(
        v, rot=(math.pi / 2.0, 0.0, 0.22), loc=(x - 2.05, y + 1.35, 0.0)),
        f, md))
    ground_group(upright, BASE_H)
    made.extend(upright)
    objs.extend(made)
    return made


def sluice(objs, D, tier=2):
    """THE SLUICE GATE - content's t2 noun, "has walls and a sluice". A stone
    channel with two cheeks and a sill, a timber gate board in guides, a lift
    beam and its rod. It stands in the 0.83 m band between the back wall
    (y +4.0) and lm_watermill's own plot back edge (y +4.8288), so it costs the
    footprint NOTHING and cannot reach the engine's wheel, which is parented
    2.9 m further back again. Procedural, therefore original."""
    ms = L.mat_solid("sluice_stone", STONE[tier], 0.76, 0.0)
    mt = L.mat_solid("sluice_timber", TIMBER[tier], 0.90, 0.0)
    mi = L.mat_solid("sluice_iron", IRON, 0.45, 0.70)
    back = D / 2.0
    yc = back + 0.375
    made = []
    v, f = L.box(2.96, 0.75, 0.22)
    made.append(L.make("sluice_sill", L.xform(v, loc=(0.0, yc, 0.11)), f, ms))
    for sx in (-1.25, 1.25):
        v, f = L.box(0.38, 0.75, 1.35)
        made.append(L.make("sluice_cheek", L.xform(
            v, loc=(sx, yc, 0.675)), f, ms))
    v, f = L.box(2.10, 0.12, 1.05)
    made.append(L.make("sluice_gate", L.xform(
        v, loc=(0.0, back + 0.30, 0.60)), f, mt))
    for sx in (-1.08, 1.08):
        v, f = L.box(0.14, 0.14, 1.90)
        made.append(L.make("sluice_guide", L.xform(
            v, loc=(sx, back + 0.30, 0.95)), f, mt))
    v, f = L.box(2.60, 0.16, 0.16)
    made.append(L.make("sluice_beam", L.xform(
        v, loc=(0.0, back + 0.30, 1.86)), f, mt))
    v, f = L.box(0.09, 0.09, 0.78)
    made.append(L.make("sluice_rod", L.xform(
        v, loc=(0.0, back + 0.30, 1.46)), f, mi))
    objs.extend(made)
    return made


def weir(objs, D, tier=3):
    """THE STONE WEIR - content's t3 noun, "a stone weir". A stepped stone lip
    across the back of the footprint in the same 0.83 m band the sluice used,
    so t3 also costs the plot nothing. Two courses and an overflow lip.
    Procedural, therefore original."""
    ms = L.mat_solid("weir_stone", STONE[tier], 0.74, 0.0)
    back = D / 2.0
    made = []
    # *** PASS 1 BUILT THIS 5.60 m WIDE AND UP TO 0.76 m TALL AND IT WAS
    # *** INVISIBLE. The t3 plinth is 6.30 m wide and 0.95 m TALL, so from the
    # back view at 10 degrees elevation the plinth occluded the whole weir, and
    # I could not find content's named noun anywhere in the picture.
    # *** AND THE GATE PASSED IT. *** `seen` counts moved pixels, and a sliver
    # of weir peeking past the plinth moves enough pixels to clear a 420 px
    # floor while reading as nothing at all. That is trap 5 again in a new
    # costume: a number that answers "how many pixels" when the question is
    # "does it read as a weir". The picture was the evidence; the gate was the
    # suspect. The geometry fix is to make it WIDER THAN THE PLINTH so it is
    # seen past both ends, and the gate fix is weir_outside_frac below.
    v, f = L.box(7.90, 0.80, 0.52)
    made.append(L.make("weir_course_1", L.xform(
        v, loc=(0.0, back + 0.40, 0.26)), f, ms))
    v, f = L.box(7.10, 0.60, 0.40)
    made.append(L.make("weir_course_2", L.xform(
        v, loc=(0.0, back + 0.30, 0.72)), f, ms))
    # the overflow lip, 8.10 m - 0.90 m proud of the 6.30 m plinth each side,
    # and still inside lm_watermill's own +-4.1249 half-width by 75 mm.
    v, f = L.box(8.10, 0.26, 0.16)
    made.append(L.make("weir_lip", L.xform(
        v, loc=(0.0, back + 0.66, 0.60)), f, ms))
    objs.extend(made)
    return made


# -------------------------------------------------------- the three tiers
# ======================================================================
# SIGNATURE PASS (30 Nov 2026, art lane). THE MILL GRINDS GRAIN, AND YOU CAN
# SEE WHAT GOES IN AND WHAT COMES OUT. Content names the wheel, the stone and
# the sluice; nothing showed the grain or the flour. Wear tracks tier by COUNT,
# TIDINESS and COLOUR: t1 slumped, patched, spilled; t2 piled and floury;
# t3 stacked square on a timber stage, hooped casks racked on bearers.
# All props procedural (no pack assets). Coordinates are written in the FINAL
# frame (street wall y -4.0) and converted to the builder's body-centred frame
# by `ofs`. Props keep to the flanks and the front strip - the back band
# (y > +3.4) belongs to the engine's wheel and the sluice / weir.
# ======================================================================
SACK_RGB = {1: (0.285, 0.232, 0.150), 2: (0.400, 0.347, 0.236),
            3: (0.520, 0.465, 0.335)}
PATCH_RGB = (0.150, 0.118, 0.080)
MEAL_RGB = {1: (0.560, 0.500, 0.370), 2: (0.640, 0.590, 0.450)}
CASK_RGB = {2: (0.205, 0.148, 0.088), 3: (0.262, 0.186, 0.100)}


def _ground1(grp):
    bpy.context.view_layer.update()
    mn, _mx, _ = G.world_bounds(grp)
    for o in grp:
        o.location = (o.location.x, o.location.y, o.location.z - mn.z)
    bpy.context.view_layer.update()


def _sack_up(objs, x, y, z, tier, rz=0.0, tilt=0.0, r=0.28, hh=0.50):
    ms = L.mat_solid("wm_sack_%d" % tier, SACK_RGB[tier], 0.93, 0.0)
    v, f = L.cone(r, r * 0.62, hh, seg=12)
    objs.append(L.make("wm_sig_sack", L.xform(
        v, rot=(0.0, tilt, rz), loc=(x, y, z)), f, ms))
    v, f = L.cone(r * 0.60, r * 0.22, 0.17, seg=10)
    objs.append(L.make("wm_sig_neck", L.xform(
        L.xform(v, loc=(0.0, 0.0, hh - 0.02)),
        rot=(0.0, tilt, rz), loc=(x, y, z)), f, ms))
    if tier == 1:           # a sewn patch, a different cloth
        mp = L.mat_solid("wm_patch", PATCH_RGB, 0.95, 0.0)
        v, f = L.box(0.03, 0.15, 0.15)
        objs.append(L.make("wm_sig_patch", L.xform(
            v, loc=(x + r * 0.80, y, z + hh * 0.42)), f, mp))


def _sack_lying(objs, x, y, z, tier, rz=0.0, sx=0.44, sy=0.27, sz=0.20):
    ms = L.mat_solid("wm_sack_%d" % tier, SACK_RGB[tier], 0.93, 0.0)
    v, f = L.sphere(sx, sy, sz, seg=12, rings=8)
    objs.append(L.make("wm_sig_lsack", L.xform(
        v, rot=(0.0, 0.0, rz), loc=(x, y, z + sz)), f, ms))
    v, f = L.cone(sy * 0.55, sy * 0.22, 0.15, seg=10)
    objs.append(L.make("wm_sig_lneck", L.xform(
        v, rot=(0.0, math.pi / 2.0, rz),
        loc=(x + math.cos(rz) * (sx - 0.04), y + math.sin(rz) * (sx - 0.04),
             z + sz)), f, ms))


def _meal(objs, x, y, tier, sc=1.0):
    mc = L.mat_solid("wm_meal_%d" % tier, MEAL_RGB[tier], 0.97, 0.0)
    for dx, dy, r, hz in ((0.0, 0.0, 0.36, 0.13), (0.28, 0.10, 0.22, 0.08),
                          (-0.24, 0.12, 0.20, 0.07), (0.05, -0.26, 0.20, 0.06)):
        v, f = L.sphere(r * sc, r * sc, hz * sc, seg=10, rings=6)
        objs.append(L.make("wm_sig_meal", L.xform(
            v, loc=(x + dx * sc, y + dy * sc, hz * sc * 0.5)), f, mc))


def _bucket(objs, x, y, tier):
    mw = L.mat_solid("wm_bucket", TIMBER_T1 if tier == 1 else TIMBER[tier],
                     0.9, 0.0)
    v, f = L.cone(0.19, 0.15, 0.30, seg=12)
    objs.append(L.make("wm_sig_bucket", L.xform(v, loc=(x, y, 0.0)), f, mw))
    mc = L.mat_solid("wm_meal_%d" % 1, MEAL_RGB[1], 0.97, 0.0)
    v, f = L.cone(0.16, 0.16, 0.02, seg=12)
    objs.append(L.make("wm_sig_bucketfill", L.xform(
        v, loc=(x, y, 0.27)), f, mc))


def _cask(objs, x, y, z, tier, iron):
    mw = L.mat_solid("wm_cask_%d" % tier, CASK_RGB[tier], 0.88, 0.0)
    mi = L.mat_solid("wm_hoop_%d" % tier,
                     IRON if iron else DARK, 0.45, 0.65 if iron else 0.0)
    h = 0.80
    v, f = L.cone(0.30, 0.30, h, seg=14)
    objs.append(L.make("wm_sig_cask", L.xform(v, loc=(x, y, z)), f, mw))
    v, f = L.cone(0.345, 0.345, h * 0.5, seg=14)       # the belly
    objs.append(L.make("wm_sig_belly", L.xform(
        v, loc=(x, y, z + h * 0.25)), f, mw))
    for zz in (0.12, 0.30, 0.52, 0.70):
        rr = 0.352 if 0.25 < zz < 0.58 else 0.31
        v, f = L.cone(rr, rr, 0.035, seg=14)
        objs.append(L.make("wm_sig_hoop", L.xform(
            v, loc=(x, y, z + zz)), f, mi))


def _barrow(objs, x, y, tier):
    mw = L.mat_solid("wm_barrow_%d" % tier, TIMBER[tier], 0.9, 0.0)
    v, f = L.box(0.62, 1.00, 0.07)                       # the tray floor
    objs.append(L.make("wm_sig_tray", L.xform(v, loc=(x, y, 0.46)), f, mw))
    for sx in (-0.31, 0.31):                             # tray sides
        v, f = L.box(0.05, 1.00, 0.20)
        objs.append(L.make("wm_sig_trayside", L.xform(
            v, loc=(x + sx, y, 0.56)), f, mw))
    v, f = L.box(0.62, 0.05, 0.22)
    objs.append(L.make("wm_sig_trayend", L.xform(
        v, loc=(x, y - 0.50, 0.57)), f, mw))
    for sx in (-0.26, 0.26):                             # handles, rising
        v, f = L.box(0.05, 0.90, 0.05)
        objs.append(L.make("wm_sig_handle", L.xform(
            v, rot=(-0.28, 0.0, 0.0), loc=(x + sx, y + 0.88, 0.48)), f, mw))
    v, f = L.cone(0.24, 0.24, 0.06, seg=14)             # the wheel, on edge
    objs.append(L.make("wm_sig_wheel", L.xform(
        v, rot=(0.0, math.pi / 2.0, 0.0), loc=(x - 0.03, y - 0.52, 0.24)),
        f, mw))
    for sx in (-0.17, 0.17):                             # standing legs
        v, f = L.box(0.05, 0.05, 0.46)
        objs.append(L.make("wm_sig_leg", L.xform(
            v, loc=(x + sx, y + 0.34, 0.23)), f, mw))


def _stage(objs, x, yc, length, width, tier):
    mw = L.mat_solid("wm_stage_%d" % tier, TIMBER[tier], 0.88, 0.0)
    for dy in (-length / 2.0 + 0.2, 0.0, length / 2.0 - 0.2):
        v, f = L.box(width, 0.14, 0.12)
        objs.append(L.make("wm_sig_bearer", L.xform(
            v, loc=(x, yc + dy, 0.06)), f, mw))
    v, f = L.box(width, length, 0.06)
    objs.append(L.make("wm_sig_deck", L.xform(v, loc=(x, yc, 0.15)), f, mw))
    return 0.18


def signature(objs, tier):
    D = LEANTO_D if tier == 1 else D_MODS * GRID
    ofs = -(FRONT_Y + D / 2.0)          # final y -> builder's body-centred y
    made_all = []

    def grp(fn, *a, **k):
        n0 = len(objs)
        fn(*a, **k)
        _ground1(objs[n0:])
        made_all.extend(objs[n0:])

    if tier == 1:
        # west: a slumped jumble - one up, one leaning on it, one fallen
        grp(_sack_up, objs, -3.35, -2.9 + ofs, 0.0, 1, rz=0.0)
        grp(_sack_up, objs, -3.70, -2.35 + ofs, 0.0, 1, rz=0.6, tilt=0.12)
        grp(_sack_up, objs, -3.40, -1.60 + ofs, 0.0, 1, rz=1.0, tilt=1.25)
        # east: a split sack and the meal spilled from it, a bucket
        grp(_sack_up, objs, 3.45, -2.6 + ofs, 0.0, 1, rz=2.0, tilt=1.35)
        grp(_meal, objs, 3.45, -1.95 + ofs, 1, 1.15)
        grp(_bucket, objs, 3.35, -3.35 + ofs, 1)
    elif tier == 2:
        # west: a pyramid of lying sacks, 3-2-1, necks all one way
        z0, dz = 0.0, 0.36
        n0 = len(objs)
        for k, n in enumerate((3, 2, 1)):
            for i in range(n):
                yy = -2.7 + 0.52 * i + 0.26 * k + (0.03 if (i + k) % 2 else -0.02)
                _sack_lying(objs, -3.58, yy, z0 + dz * k, 2, rz=0.04 * (i - k))
        _ground1(objs[n0:])
        made_all.extend(objs[n0:])
        # east: a barrow with a sack in it, two flour casks beside the wall
        n0 = len(objs)
        _barrow(objs, 3.45, -3.0, 2)
        _sack_lying(objs, 3.45, -2.95, 0.50, 2, rz=1.57, sx=0.40)
        _ground1(objs[n0:])
        made_all.extend(objs[n0:])
        grp(_cask, objs, 3.55, -0.55, 0.0, 2, False)
        grp(_cask, objs, 3.55, 0.25, 0.0, 2, False)
        # flour dust on the doorstep
        n0 = len(objs)
        _meal(objs, -0.9, -4.45, 2, 0.8)
        _ground1(objs[n0:])
        made_all.extend(objs[n0:])
    else:
        # west: a timber loading stage, sacks laid square in even layers
        n0 = len(objs)
        top = _stage(objs, -3.60, -1.55, 1.80, 0.96, 3)
        for k in range(4):
            for i in range(3):
                _sack_lying(objs, -3.60, -2.15 + 0.60 * i, top + 0.40 * k, 3,
                            rz=0.0, sx=0.44, sy=0.28, sz=0.20)
        _ground1(objs[n0:])
        made_all.extend(objs[n0:])
        # east: hooped casks racked on bearers, two and two, off the ground
        n0 = len(objs)
        top = _stage(objs, 3.60, -1.60, 2.00, 0.80, 3)
        for i in range(3):
            _cask(objs, 3.60, -2.25 + 0.65 * i, top, 3, True)
        _ground1(objs[n0:])
        made_all.extend(objs[n0:])
    return made_all



def watermill_t1(objs):
    """TIER 1 - THE RACE AND WHEEL. "A wheel in the stream and a lean-to over
    the stone. It turns when the water does."

    NOT A HOUSE AND NOT A SHABBY HOUSE - content's t1 has no walls at all. A
    dressed stone pad, six posts, a mono-pitch board roof high at the race and
    low at the street, a bedstone and a runner stone on the pad. No door, no
    glazing, no iron, no lock, no light. The wheel is the engine's."""
    W, D = LEANTO_W, LEANTO_D
    base = stone_base(objs, W, D, BASE_H, 1)
    frame = leanto(objs, W, D, 1)
    stone = millstone(objs, 0.55, 0.20, 1)
    return {"nave_m": [W, D], "storeys": 0, "dy": FRONT_Y + D / 2.0,
            "door_x": None, "dress": base + signature(objs, 1), "lights": [],
            "millstone": stone, "leanto": frame, "sluice": [], "weir": [],
            "iron": [], "plinth": [], "ground": "stone pad", "n_leaves": 0,
            "walls": "none - content's t1 has no walls",
            "height_m": round(BASE_H + LEANTO_BACK_Z, 4)}


def watermill_t2(objs):
    """TIER 2 - THE WATERMILL. "The watermill has walls and a sluice. The
    miller sleeps through the noise now."

    lm_watermill's OWN 6 x 8 m footprint, ONE storey of uneven brick on the
    SOLID wood corners, `Roof_RoundTiles_6x8` landed by measurement with both
    gable ends closed by the pack's own `Roof_Front_Brick6` - the module
    lm_watermill itself uses. The authored door at bay 1 (x 0.0) with
    `Door_4_Round`. Wide windows BACKED BY THEIR PANES under the companion
    rule, shutters open because somebody lives here now. The sluice gate stands
    in the band behind the back wall. NO LIGHT: the miller is asleep."""
    wide = ("Wall_UnevenBrick_Window_Wide_Round", "Window_Wide_Round1")
    thin = ("Wall_UnevenBrick_Window_Thin_Round", "Window_Thin_Round1")
    openings = {('S', DOOR_BAY, 0): ("Wall_UnevenBrick_Door_Round", None),
                ('W', 1, 0): wide, ('W', 3, 0): thin,
                ('E', 1, 0): wide, ('E', 3, 0): thin}
    W, D = nave_box(objs, W_MODS, D_MODS, 1, "Wall_UnevenBrick_Straight",
                    "Corner_Exterior_Wood", openings)
    dloc, drz = bay_loc('S', DOOR_BAY, W, D, 0.0)
    place("DoorFrame_Round_Brick", dloc, drz, objs)
    place("Door_4_Round", dloc, drz, objs)
    front = -D / 2.0
    dress = []
    for sd in ('W', 'E'):
        sloc, _ = bay_loc(sd, 1, W, D, 0.0)
        dress += place("WindowShutters_Wide_Round_Open", sloc,
                       SIDE_OUT_RZ[sd], objs)
        sloc, _ = bay_loc(sd, 3, W, D, 0.0)
        dress += place("WindowShutters_Thin_Round_Open", sloc,
                       SIDE_OUT_RZ[sd], objs)
    _r, rspan, rshift = place_roof("Roof_RoundTiles_6x8", front, STOREY, objs)
    place("Roof_Front_Brick6", (0.0, front, STOREY), 0.0, objs)
    place("Roof_Front_Brick6", (0.0, -front, STOREY), math.pi, objs)
    sl = sluice(objs, D, 2)
    return {"nave_m": [W, D], "storeys": 1, "dy": FRONT_Y + D / 2.0,
            "door_x": DOOR_X, "dress": dress + signature(objs, 2), "lights": [],
            "millstone": [], "leanto": [], "sluice": sl, "weir": [],
            "iron": [], "plinth": [], "ground": "dirt", "n_leaves": 1,
            "walls": "uneven brick, one storey",
            "roof_module_span_y": rspan, "roof_shift_y": rshift,
            "height_m": round(STOREY + ROOF_OVER_WALLTOP, 4)}


def watermill_t3(objs):
    """TIER 3 - THE MILL ON THE FORD. "The mill on the ford grinds day and
    night. The river is the only one working harder."

    TWO STOREYS ON A CUT-STONE PLINTH, on lm_watermill's own footprint - it
    grows UP, not back, because the back is where town.gd parents the wheel off
    a depth of 8.0. `Corner_Exterior_Brick` on every corner (the showpiece tier
    can afford 3,102 tris a corner), wide backed windows below and thin backed
    vents above, every shutter open, the authored door with iron bands, a
    stepped stone weir behind, AND A LAMP - content's crier says this mill
    works at night, which is why the light gate is inverted for this tier.

    *** WHAT CONTENT NAMES AND THIS MESH DOES NOT CARRY, SAID HERE RATHER THAN
    *** LEFT TO BE FOUND: the IRON-SHOD WHEEL. The iron noun in content's t3
    line is on the WHEEL, and the wheel is built in town.gd on one wood
    material at every tier. The door bands below are tier richness, NOT the
    iron-shod read, and this file does not claim them as it."""
    wide = ("Wall_UnevenBrick_Window_Wide_Round", "Window_Wide_Round1")
    thin = ("Wall_UnevenBrick_Window_Thin_Round", "Window_Thin_Round1")
    openings = {('S', DOOR_BAY, 0): ("Wall_UnevenBrick_Door_Round", None),
                ('W', 1, 0): wide, ('W', 3, 0): wide,
                ('E', 1, 0): wide, ('E', 3, 0): wide,
                ('S', 0, 1): thin, ('S', 2, 1): thin,
                ('W', 0, 1): thin, ('W', 2, 1): thin,
                ('E', 0, 1): thin, ('E', 2, 1): thin}
    before = len(objs)
    W, D = nave_box(objs, W_MODS, D_MODS, 2, "Wall_UnevenBrick_Straight",
                    "Corner_Exterior_Brick", openings)
    dloc, drz = bay_loc('S', DOOR_BAY, W, D, 0.0)
    place("DoorFrame_Round_Brick", dloc, drz, objs)
    place("Door_4_Round", dloc, drz, objs)
    front = -D / 2.0
    dress = []
    for sd in ('W', 'E'):
        for j in (1, 3):
            sloc, _ = bay_loc(sd, j, W, D, 0.0)
            dress += place("WindowShutters_Wide_Round_Open", sloc,
                           SIDE_OUT_RZ[sd], objs)
        for j in (0, 2):
            sloc, _ = bay_loc(sd, j, W, D, STOREY)
            dress += place("WindowShutters_Thin_Round_Open", sloc,
                           SIDE_OUT_RZ[sd], objs)
    top = 2.0 * STOREY
    _r, rspan, rshift = place_roof("Roof_RoundTiles_6x8", front, top, objs)
    place("Roof_Front_Brick6", (0.0, front, top), 0.0, objs)
    place("Roof_Front_Brick6", (0.0, -front, top), math.pi, objs)
    # lift the whole block onto its plinth in ONE move, then build the ground
    # work under and behind it, so nothing can be left behind on the dirt.
    shift_group(objs[before:], PLINTH_H)
    pl = plinth(objs, W, D, PLINTH_H, 3)
    wr = weir(objs, D, 3)
    iron = door_bands(objs, DOOR_X, front, z0=PLINTH_H)
    lbefore = len(objs)
    H.lamp(objs, DOOR_X + 1.35, front - 0.30, PLINTH_H)
    lights = objs[lbefore:]
    return {"nave_m": [W, D], "storeys": 2, "dy": FRONT_Y + D / 2.0,
            "door_x": DOOR_X, "dress": dress + signature(objs, 3), "lights": lights,
            "millstone": [], "leanto": [], "sluice": [], "weir": wr,
            "iron": iron, "plinth": pl, "ground": "cut-stone plinth",
            "n_leaves": 1, "walls": "uneven brick, two storeys",
            "roof_module_span_y": rspan, "roof_shift_y": rshift,
            "height_m": round(PLINTH_H + top + ROOF_OVER_WALLTOP, 4)}


BUILDERS = {"watermill_t1": watermill_t1, "watermill_t2": watermill_t2,
            "watermill_t3": watermill_t3}

# EXACTLY which `seen` groups are legitimately empty per tier, named rather
# than waved through. A metric over zero objects must never read green.
EXPECTED_EMPTY = {
    "watermill_t1": {"sluice", "weir", "iron", "plinth", "light"},
    "watermill_t2": {"millstone", "leanto", "weir", "iron", "plinth", "light"},
    "watermill_t3": {"millstone", "leanto", "sluice"},
}


def build(key, px, errs):
    """Build one tier in the body-centred frame, shift it onto the FIXED front
    line, then GATE the contract instead of recording it."""
    objs = []
    meta = BUILDERS[key](objs)
    H.trim_materials(px)
    dy = meta.pop("dy")
    for o in objs:
        o.location = (o.location.x, o.location.y + dy, o.location.z)
    bpy.context.view_layer.update()
    dress = meta.pop("dress", None) or []
    lights = meta.pop("lights", None) or []
    mstone = meta.pop("millstone", None) or []
    frame = meta.pop("leanto", None) or []
    sl = meta.pop("sluice", None) or []
    wr = meta.pop("weir", None) or []
    iron = meta.pop("iron", None) or []
    plin = meta.pop("plinth", None) or []
    mn, mx, _ = G.world_bounds(objs)
    body_w, body_d = meta["nave_m"]
    front_line = round(-body_d / 2.0 + dy, 4)
    leaves = [o for o in objs if o.name.startswith("Door_4_Round")]
    leaf_spans, leaf_y = [], []
    for o in leaves:
        lmn, lmx, _ = G.world_bounds([o])
        leaf_spans.append([round(lmn.x, 4), round(lmx.x, 4)])
        leaf_y.append([round(lmn.y, 4), round(lmx.y, 4)])
    leaf_spans.sort()
    leaf_y.sort()
    meta.update({
        "front_line_y_m": front_line,
        "front_line_gate_is_tautological_by_construction": True,
        "front_line_note": (
            "front_line = -body_d/2 + dy and every builder returns "
            "dy = FRONT_Y + body_d/2, so this subtraction is FRONT_Y whatever "
            "the geometry does. Inherited from granarygen and KEPT because it "
            "catches a builder that computes dy differently, but it is NOT the "
            "facade pin. Gate 3b (the authored leaf's measured Y) and gate 2 "
            "(the roof's measured front edge) are the gates that can fail."),
        "dims_m": [round(mx.x - mn.x, 4), round(mx.y - mn.y, 4),
                   round(mx.z - mn.z, 4)],
        "bounds_lo": [round(v, 4) for v in mn],
        "bounds_hi": [round(v, 4) for v in mx],
        "base_dz_m": round(mn.z, 4),
        "roof_front_edge_y_m": round(mn.y, 4),
        "n_obj": len(objs),
        "n_tri": sum(len(o.data.polygons) for o in objs if o.type == 'MESH'),
        "n_dress_obj": len(dress), "n_light_obj": len(lights),
        "n_millstone_obj": len(mstone), "n_leanto_obj": len(frame),
        "n_sluice_obj": len(sl), "n_weir_obj": len(wr),
        "n_iron_obj": len(iron), "n_plinth_obj": len(plin),
        "door_leaf_x": leaf_spans, "door_leaf_y": leaf_y,
        "model_top_m": MODEL_TOP,
        "top_over_model_m": round(mx.z - MODEL_TOP, 4),
    })
    # 1. THE FRONT LINE - kept, and declared tautological above.
    if abs(front_line - FRONT_Y) > 0.01:
        errs.append("%s FRONT DRIFT: street wall at y %0.4f, contract %0.2f"
                    % (key, front_line, FRONT_Y))
    # 2. THE ROOF'S FRONT EDGE, against lm_watermill's OWN -4.854. This is a
    #    MEASURED gate on every tier, t1's mono-pitch board roof included -
    #    which is why t1's roof is landed by measurement, not trigonometry.
    if abs(mn.y - PLOT_Y_FRONT) > 0.02:
        errs.append("%s ROOF FRONT EDGE DRIFT: %0.4f, lm_watermill's own "
                    "%0.4f" % (key, mn.y, PLOT_Y_FRONT))
    meta["gable_overhang_measured_m"] = round(-body_d / 2.0 + dy - mn.y, 4)
    # 3. THE AUTHORED DOOR LEAF, INVERTED FOR t1 BY SPEC (header departure 3).
    if key == "watermill_t1":
        if leaves:
            errs.append("%s SPEC BREACH: %d door leaf(s) on an OPEN LEAN-TO - "
                        "content's t1 has no walls and its t2 crier is what "
                        "announces walls arriving" % (key, len(leaves)))
    else:
        if not leaves:
            errs.append("%s RED ON EMPTY: no Door_4_Round leaf placed at all"
                        % key)
        else:
            hit = [s for s in leaf_spans
                   if abs(s[0] - LEAF_X[0]) <= 0.05
                   and abs(s[1] - LEAF_X[1]) <= 0.05]
            if not hit:
                errs.append("%s AUTHORED DOOR LEAF MISSING IN X: leaves at %s, "
                            "lm_watermill's own %0.4f..%0.4f"
                            % (key, leaf_spans, LEAF_X[0], LEAF_X[1]))
            # 3b. *** THE GATE THAT ACTUALLY PINS THE FACADE. *** A leaf at the
            #     right x on the wrong wall passes 3 and fails here.
            hity = [s for s in leaf_y
                    if abs(s[0] - LEAF_Y[0]) <= 0.05
                    and abs(s[1] - LEAF_Y[1]) <= 0.05]
            if not hity:
                errs.append("%s AUTHORED DOOR LEAF MISSING IN Y: leaves at %s, "
                            "lm_watermill's own %0.4f..%0.4f - the door is on "
                            "the wrong plane, so the facade has MOVED"
                            % (key, leaf_y, LEAF_Y[0], LEAF_Y[1]))
    if len(leaves) != meta["n_leaves"]:
        errs.append("%s LEAF COUNT: %d placed, %d declared"
                    % (key, len(leaves), meta["n_leaves"]))
    # 4. THE GROUND. 0.012: the MegaKit's own modules dip ~7 mm below origin.
    if abs(meta["base_dz_m"]) > 0.012:
        errs.append("%s PIVOT DRIFT: base z %0.4f not on the ground"
                    % (key, meta["base_dz_m"]))
    # 5. THE PLOT - lm_watermill's own box on BOTH horizontal axes, no
    #    exemptions. town.gd's depth 8.0 places the WHEEL as well as the
    #    forecourt and the prop radius, so a tier that left this box would
    #    slide the engine's wheel off the back wall.
    if mn.x < -PLOT_X - 0.01 or mx.x > PLOT_X + 0.01:
        errs.append("%s EXCEEDS PLOT IN X: %0.4f..%0.4f, lm_watermill's own "
                    "+-%0.4f" % (key, mn.x, mx.x, PLOT_X))
    if mn.y < PLOT_Y_FRONT - 0.02 or mx.y > PLOT_Y_BACK + 0.02:
        errs.append("%s EXCEEDS PLOT IN Y: %0.4f..%0.4f, lm_watermill's own "
                    "%0.4f..%0.4f - town.gd HOUSES depth 8.0 feeds _depth_of, "
                    "which parents the WHEEL at dep*0.5 + 2.9 behind the back "
                    "wall and sizes the bank plinth"
                    % (key, mn.y, mx.y, PLOT_Y_FRONT, PLOT_Y_BACK))
    if not dress:
        errs.append("%s RED ON EMPTY: builder returned no dressing group" % key)
    # 6. THE WEAR, GATED AS SPEC RATHER THAN TRUSTED TO THE BUILDERS, off
    #    content's own nouns tier by tier.
    if key == "watermill_t1":
        if not mstone:
            errs.append("%s RED ON EMPTY: no millstone - content's t1 is 'a "
                        "millstone inside'" % key)
        if not frame:
            errs.append("%s RED ON EMPTY: no lean-to - content's t1 is 'a "
                        "timber lean-to'" % key)
        if sl or wr or iron or plin:
            errs.append("%s SPEC BREACH: t1 has sluice/weir/iron/plinth - it "
                        "is an open shed on a stone pad" % key)
        if meta["storeys"] != 0:
            errs.append("%s SPEC BREACH: t1 has walled storeys - content's t1 "
                        "has no walls" % key)
    if key == "watermill_t2":
        if not sl:
            errs.append("%s RED ON EMPTY: no sluice - content's t2 is 'has "
                        "walls and a sluice'" % key)
        if plin or wr or frame:
            errs.append("%s SPEC BREACH: t2 has a plinth, a weir or a lean-to"
                        % key)
        if meta["storeys"] != 1:
            errs.append("%s SPEC BREACH: t2 is not one storey" % key)
    if key == "watermill_t3":
        if not plin:
            errs.append("%s RED ON EMPTY: no plinth - content's t3 is 'a stone "
                        "mill'" % key)
        if not wr:
            errs.append("%s RED ON EMPTY: no weir - content's t3 is 'a stone "
                        "weir'" % key)
        if sl:
            errs.append("%s SPEC BREACH: t3 carries the sluice, which is t2's "
                        "named noun - the weir is t3's" % key)
        if meta["storeys"] != 2:
            errs.append("%s SPEC BREACH: t3 is not two storeys - it must land "
                        "on lm_watermill's own two-storey height" % key)
    # 7. *** THE LIGHT GATE IS INVERTED FROM THE GRANARY'S, AND FROM ITSELF
    #    BETWEEN TIERS. *** granarygen reds on ANY light because grain and open
    #    flame do not mix. Here content's t3 crier is "grinds day and night" -
    #    so t3 MUST be lit - and t2's has the miller ASLEEP, so t2 must not be.
    if key == "watermill_t3":
        if not lights:
            errs.append("%s RED ON EMPTY: no light - content's t3 crier is "
                        "'grinds day and night'" % key)
    elif lights:
        errs.append("%s SPEC BREACH: %d light objects - only t3 works at "
                    "night; t2's own crier has the miller asleep"
                    % (key, len(lights)))
    return objs, meta, dress, mstone, frame, sl, wr, iron, plin, lights


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=H.W5)
    ap.add_argument("--px", type=int, default=1024)
    ap.add_argument("--resx", type=int, default=1180)
    ap.add_argument("--resy", type=int, default=1000)
    ap.add_argument("--only", default="")
    ap.add_argument("--noglb", action="store_true")
    ap.add_argument("--maxmb", type=float, default=9.0)
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:])
    keys = [k for k in ORDER if not a.only or k == a.only]
    root = os.path.join(a.repo, "renders", "art", "town", "watermill")
    glbdir = os.path.join(a.repo, "assets", "buildings")
    os.makedirs(root, exist_ok=True)
    rep = {"when_ct": "28 Nov 2026 22:3x-23:xx CST", "tiers": {}, "errors": [],
           "px": a.px, "growth": "monotonic",
           "why_monotonic": (
               "every step grows in BOTH height and richness: an open shed at "
               "3.84 m -> a walled one-storey mill at 8.01 m -> two storeys on "
               "a 0.95 m cut-stone plinth at 12.08 m. Unlike the well (whose t3 "
               "fountain is legitimately shorter) there is no reason to hand "
               "this sheet the looser 'free' rule."),
           "the_wheel_is_not_in_the_mesh": {
               "where_it_is": ("town.gd:_watermill_at() builds it in GDScript "
                               "after instancing the glb: 12 BoxMesh paddles "
                               "1.2x0.9x0.12 on a TAU/12 ring at radius 2.5, "
                               "two TorusMesh rims (2.3/2.55) at x +-0.55, a "
                               "3.2 m CylinderMesh axle, one wood material, "
                               "spinning at -0.6 in _spinners."),
               "why_no_tier_meshes_one": ("it is parented at pos.z - dep*0.5 - "
                                          "2.9 with dep = _depth_of = 8.0, i.e. "
                                          "2.9 m behind the back wall. A wheel "
                                          "in the mesh would be a SECOND wheel "
                                          "2.9 m in front of the engine's."),
               "what_content_asks_that_is_therefore_unmet": (
                   "the wheel ladder itself - t1 'An open wheel', t2 'a wooden "
                   "wheel', t3 'an iron-shod wheel'. It is ONE wooden wheel at "
                   "every tier today. That is a town.gd change and town.gd is "
                   "the GAME BUILD lane's file. Named in the summary; NOT "
                   "claimed as delivered here."),
               "and_the_depth_constant_is_more_load_bearing_here": (
                   "the granary's 8.0 fed the forecourt and the prop radius. "
                   "lm_watermill's 8.0 ALSO places the wheel and sizes the "
                   "bank plinth _box(width+0.6, 3.2, dep+0.6). All three tiers "
                   "hold it exactly, which is why t3 grows up.")},
           "contract": {"front_line_y_m": FRONT_Y, "door_x_m": DOOR_X,
                        "door_bay_index": DOOR_BAY,
                        "leaf_module": "Door_4_Round (NOT Door_2_Round)",
                        "authored_leaf_x_m": list(LEAF_X),
                        "authored_leaf_y_m": list(LEAF_Y),
                        "plot_x_half": PLOT_X,
                        "plot_y": [PLOT_Y_FRONT, PLOT_Y_BACK],
                        "gable_overhang_m": GABLE_OVERHANG,
                        "model_top_m": MODEL_TOP,
                        "body_depth_m": float(D_MODS) * GRID,
                        "why_door_x_is_zero": (
                            "lm_watermill's Wall_UnevenBrick_Door_Round.014 "
                            "spans x -1.000..+1.000, bay centre 0.0 - NOT the "
                            "granary's -2.0. On W_MODS 3 that is bay index 1."),
                        "why_leaf_takes_no_offset": (
                            "lm_watermill's Door_4_Round.005 spans x "
                            "-0.043..+1.072; the module placed at a bay of 0.0 "
                            "with no centring offset reproduces that to 0.4 mm, "
                            "as the granary's and the sawmill's did."),
                        "why_t3_grows_up": (
                            "the back is where town.gd parents the wheel off a "
                            "depth of 8.0, and content's t3 is 'a stone mill' "
                            "not a longer one. t3 lands at 12.08 m against "
                            "lm_watermill's own 11.136 - the 0.95 m difference "
                            "is exactly its plinth, so the mill house itself "
                            "is the model's own two-storey height.")},
           "see_through_cap": SEE_THROUGH_CAP,
           "see_through_cap_note": (
               "t1's 0.52 is LOOSE ON PURPOSE and is therefore a WEAK gate: an "
               "open-sided lean-to is mostly holes, which is content's 'open'. "
               "What carries t1 is the `seen` moved-pixel test on the millstone "
               "and the lean-to frame, not solidity."),
           "lattice": (
               "lm_watermill carries ONE Wall_Plaster_WoodGrid (node 26, x 2.89 "
               "y 4.68 z -3.00, hole 0.2144, upper storey, unbacked per "
               "TOWN_OPENING_LIST.md). NO tier here places it; the upper side "
               "bays take backed thin windows under the companion rule. This "
               "does not fix the landmark - that defect is still open and still "
               "this lane's."),
           "not_meshed_on_purpose": [
               "THE WHEEL, at every tier - the engine builds it. See "
               "the_wheel_is_not_in_the_mesh above. This is the big one.",
               "THE BRIDGE of content's t3 - it spans the river by definition "
               "and the river is terrain town.gd generates from river_pts. A "
               "bridge inside an 8.2 x 9.7 m building footprint would not "
               "reach water. Engine/terrain work, named in the summary.",
               "THE CARTS of content's t3 - granarygen measured Prop_Wagon at "
               "1.95 x 4.02 m. The t3 body fills x -3..+3 of a +-4.1249 plot "
               "(1.12 m each side) and the band behind the back wall is 0.83 m "
               "and now holds the weir. There is nowhere inside the footprint "
               "to park a 4 m cart. town.gd already dresses this landmark via "
               "_dress(h, 'green'); the cart belongs in that runtime yard.",
               "THE MILL POND of content's t2 - water, not mesh.",
               "the millstones INSIDE the t2/t3 mill house - interior, and "
               "this is an exterior ladder. The t1 stones ARE meshed because "
               "content's t1 has no walls and the street sees straight in."]}

    for key in keys:
        G.purge()
        H._PROTO.clear()
        scene, eng = T.scene_setup(a.resx, a.resy)
        (objs, meta, dress, mstone, frame, sl, wr, iron, plin,
         lights) = build(key, a.px, rep["errors"])
        if not a.noglb:
            gp = os.path.join(glbdir, "town_%s.glb" % key)
            ok, note, nimg = H.export_glb_jpeg(objs, gp)
            meta["export_note"] = note
            meta["n_images_in_file"] = nimg
            meta["glb"] = os.path.relpath(gp, a.repo).replace("\\", "/")
            meta["glb_bytes"] = os.path.getsize(gp) if os.path.isfile(gp) else 0
            meta["glb_mb"] = round(meta["glb_bytes"] / 1048576.0, 3)
            if not ok:
                rep["errors"].append("%s EXPORT FAILED: %s" % (key, note))
            if meta["glb_mb"] > a.maxmb:
                rep["errors"].append("%s GLB %0.2f MB > %0.2f MB cap"
                                     % (key, meta["glb_mb"], a.maxmb))
            if meta["glb_bytes"] < 2000:
                rep["errors"].append("%s GLB SUSPICIOUSLY SMALL: %d bytes"
                                     % (key, meta["glb_bytes"]))

        mn, mx, _ = G.world_bounds(objs)
        hero, _all = T.add_hero(dx=mx.x + 1.1)
        gnd = T.ground_plane((mx.x - mn.x) * 2.4 + 8.0, (mx.y - mn.y) * 1.6 + 8.0)
        bpy.context.view_layer.update()
        allm = objs + hero + [gnd]
        mn2, mx2, pts = G.world_bounds(allm)
        center = (mn2 + mx2) / 2.0
        radius = max(1.0, (mx2 - mn2).length / 2.0)
        G.add_lights(center, radius, (0.85, 0.88, 0.95))
        cam, cam_d = T.new_ortho_cam(scene)
        outd = os.path.join(root, key)
        os.makedirs(outd, exist_ok=True)
        vrep = {}
        for vname, az, el in T.VIEWS:
            T.aim_cam(cam, cam_d, pts, center, radius, az, el, a.resx, a.resy)
            p = os.path.join(outd, "%s.png" % vname)
            scene.render.filepath = p
            bpy.ops.render.render(write_still=True)
            op, bd = T.alpha_px(p), T.border_px(p)
            for o in objs:
                o.hide_render = True
            pn = os.path.join(outd, "_no_%s.png" % vname)
            scene.render.filepath = pn
            bpy.ops.render.render(write_still=True)
            mv = T.moved_px(p, pn)
            for o in objs:
                o.hide_render = False
            for o in hero:
                o.hide_render = True
            ph = os.path.join(outd, "_nohero_%s.png" % vname)
            scene.render.filepath = ph
            bpy.ops.render.render(write_still=True)
            hb = T.moved_box(p, ph)
            for o in hero:
                o.hide_render = False
            vrep[vname] = {"opaque_px": op, "border_alpha_px": bd,
                           "subject_moved_px": mv, "hero_moved_px": hb["px"],
                           "hero_h_px": hb["h_px"], "hero_w_px": hb["w_px"]}
            if op == 0:
                rep["errors"].append("%s/%s BLANK" % (key, vname))
            if bd > 0:
                rep["errors"].append("%s/%s BORDER %d - clipped"
                                     % (key, vname, bd))
            if mv < 1500:
                rep["errors"].append("%s/%s SUBJECT NOT SEEN: %d px moved"
                                     % (key, vname, mv))
            if hb["px"] < 250:
                rep["errors"].append("%s/%s HERO REFERENCE NOT SEEN: %d px"
                                     % (key, vname, hb["px"]))
            elif hb["h_px"] < 34:
                rep["errors"].append("%s/%s HERO REFERENCE NOT LEGIBLE: %d px "
                                     "tall" % (key, vname, hb["h_px"]))
            for junk in (pn, ph):
                try:
                    os.remove(junk)
                except Exception:
                    pass

        # ---- the "is it actually visible" gates, EACH ASKED ON THE VIEW THE
        # PIECE FACES. `seen` renders with and without through ONE camera and
        # counts the pixels that MOVED, so the renderer does the occlusion.
        # The millstone and the lean-to frame are open to the street, so they
        # are asked dead front. The sluice and the weir are BEHIND the building
        # and are invisible from the front by construction - asking them there
        # would red a correct build - so they are asked from the BACK. The
        # plinth is a course along the long wall, edge-on from front, so it is
        # asked side-on at low elevation. Shutters are asked on the
        # three-quarter, as the chapel's, the sawmill's and the granary's were.
        hero_h = {k: vrep[k]["hero_h_px"] for k in vrep}
        for tag, grp, floor, hfrac, view, az0, el0 in (
                ("millstone", mstone, MILLSTONE_FLOOR, MILLSTONE_FLOOR_H_FRAC,
                 "front", 0.0, 10.0),
                ("leanto", frame, LEANTO_FLOOR, LEANTO_FLOOR_H_FRAC,
                 "front", 0.0, 10.0),
                ("iron", iron, IRON_FLOOR, IRON_FLOOR_H_FRAC,
                 "front", 0.0, 10.0),
                ("light", lights, LIGHT_FLOOR, LIGHT_FLOOR_H_FRAC,
                 "front", 0.0, 10.0),
                ("sluice", sl, SLUICE_FLOOR, SLUICE_FLOOR_H_FRAC,
                 "back", 180.0, 10.0),
                ("weir", wr, WEIR_FLOOR, WEIR_FLOOR_H_FRAC,
                 "back", 180.0, 10.0),
                ("plinth", plin, PLINTH_FLOOR, PLINTH_FLOOR_H_FRAC,
                 "side", 90.0, 6.0),
                ("dress", dress, DRESS_FLOOR, DRESS_FLOOR_H_FRAC,
                 "three_quarter", 38.0, 14.0)):
            hfloor = max(6, int(hfrac * hero_h.get(view, 0)))
            T.aim_cam(cam, cam_d, pts, center, radius, az0, el0, a.resx, a.resy)
            s = seen(scene, grp, os.path.join(outd, "_%s_w.png" % tag),
                     os.path.join(outd, "_%s_n.png" % tag))
            s["hero_h_px"] = hero_h.get(view, 0)
            s["h_floor_derived"] = hfloor
            s["asked_from"] = view
            # *** THE GATE THAT PASS 1 DID NOT HAVE, AND THE REASON IT SHIPPED
            # *** A WEIR NOBODY COULD SEE. *** For a LOW thing standing behind
            # a TALL thing, moved-pixel count answers the wrong question: a few
            # pixels of weir peeking past a 0.95 m plinth clear any sane floor
            # while reading as part of the plinth. What reads is the part
            # OUTSIDE the rest of the building's silhouette, so measure that.
            # `_%s_n.png` is the render with this group hidden - i.e. exactly
            # "everything else" - so its alpha IS the occluder's silhouette.
            if tag == "weir" and not s.get("red_on_empty"):
                # *** THIS GATE HAS NOW BEEN WRONG TWICE, IN TWO DIFFERENT
                # *** WAYS, AND BOTH ARE RECORDED HERE RATHER THAN QUIETLY
                # *** REPLACED. ***
                # v1 asked what fraction of the weir's visible pixels fall
                #    outside the REST OF THE BUILDING's silhouette. It scored
                #    0.0% of 6040 px on a weir I could plainly see, because the
                #    ROOF OVERHANGS THE WHOLE PLOT (+-4.1249): nothing standing
                #    on the ground inside the footprint can ever fall outside
                #    that silhouette. A gate that cannot be satisfied is as
                #    useless as one that cannot fail.
                # v2 compared the weir's and the plinth's screen x-extents in
                #    the lit render. It reported the 8.10 m weir as 24 px
                #    NARROWER than the 6.44 m plinth - impossible - because the
                #    masks were colour differences and therefore included each
                #    piece's CAST SHADOW on the ground plane, and the taller
                #    plinth throws the longer shadow.
                # v3, below, hides the GROUND AND THE HERO and takes both masks
                #    from ALPHA. With no surface for a shadow to land on there
                #    is no shadow in the mask, and alpha is exact: a pixel is
                #    the piece or it is nothing. This is the measurement the
                #    question actually needs - can you tell the weir from the
                #    plinth it stands against - and it can both pass and fail.
                wasg, wash = gnd.hide_render, [o.hide_render for o in hero]
                gnd.hide_render = True
                for o in hero:
                    o.hide_render = True
                wasp = [o.hide_render for o in plin]
                pa = os.path.join(outd, "_weir_a.png")
                pb = os.path.join(outd, "_weir_b.png")
                pc = os.path.join(outd, "_weir_c.png")
                scene.render.filepath = pa
                bpy.ops.render.render(write_still=True)
                for o in wr:
                    o.hide_render = True
                scene.render.filepath = pb
                bpy.ops.render.render(write_still=True)
                for o in plin:
                    o.hide_render = True
                scene.render.filepath = pc
                bpy.ops.render.render(write_still=True)
                for o in wr:
                    o.hide_render = False
                for o, wv in zip(plin, wasp):
                    o.hide_render = wv
                gnd.hide_render = wasg
                for o, wv in zip(hero, wash):
                    o.hide_render = wv
                A = G.read_png(pa)[..., 3] > 0.03
                B = G.read_png(pb)[..., 3] > 0.03
                Cc = G.read_png(pc)[..., 3] > 0.03
                wmask = A & ~B          # the weir alone, by alpha
                pmask = B & ~Cc         # the plinth alone, by alpha

                def _xr(m):
                    xs = np.where(m.any(axis=0))[0]
                    return [int(xs.min()), int(xs.max())] if len(xs) else None
                wx, pxx = _xr(wmask), _xr(pmask)
                s["weir_alpha_px"] = int(wmask.sum())
                s["plinth_alpha_px"] = int(pmask.sum())
                s["weir_x_px"] = wx
                s["plinth_x_px"] = pxx
                s["shadow_free"] = True
                if wx is None or pxx is None:
                    rep["errors"].append(
                        "%s WEIR/PLINTH MASK RED ON EMPTY: weir %r plinth %r - "
                        "a comparison over an empty mask means nothing"
                        % (key, wx, pxx))
                else:
                    lead = min(pxx[0] - wx[0], wx[1] - pxx[1])
                    s["weir_proud_of_plinth_px"] = int(lead)
                    s["weir_proud_floor_px"] = WEIR_PROUD_PX
                    if lead < WEIR_PROUD_PX:
                        rep["errors"].append(
                            "%s WEIR DOES NOT READ: it stands proud of the "
                            "plinth by only %d px at its narrower end (floor "
                            "%d) - a weir no wider than the plinth it leans on "
                            "reads as part of the plinth, which is what pass 1 "
                            "shipped and what my eye caught" % (key, lead,
                                                                WEIR_PROUD_PX))
                for junk in (pa, pb, pc):
                    try:
                        os.remove(junk)
                    except Exception:
                        pass
            meta["%s_seen_%s" % (tag, view)] = s
            if s.get("red_on_empty"):
                if tag not in EXPECTED_EMPTY[key]:
                    rep["errors"].append("%s %s SEEN RED ON EMPTY" % (key, tag))
            elif s["px"] < floor:
                rep["errors"].append(
                    "%s %s NOT SEEN: %d px moved, floor %d - the piece is "
                    "present and invisible" % (key, tag, s["px"], floor))
            elif s["h_px"] < hfloor:
                rep["errors"].append(
                    "%s %s NOT LEGIBLE: only %d px tall, floor %d"
                    % (key, tag, s["h_px"], hfloor))
            for junk in ("_%s_w.png" % tag, "_%s_n.png" % tag):
                try:
                    os.remove(os.path.join(outd, junk))
                except Exception:
                    pass

        # ---- CAN YOU SEE INTO THE SHED? t1's whole claim is that there are NO
        # WALLS and a stone inside. A board roof dropped to the ground, or a
        # millstone walled in, would pass every size gate above and show no
        # opening at all. So t1 is rendered dead front, subject alone, and the
        # OPEN BAND under the eave is measured directly - the mirror of the
        # granary's underfloor-gap test, asked of a different claim.
        if key == "watermill_t1":
            T.aim_cam(cam, cam_d, pts, center, radius, 0.0, 10.0,
                      a.resx, a.resy)
            for o in hero:
                o.hide_render = True
            gnd.hide_render = True
            gp2 = os.path.join(outd, "_openfront.png")
            scene.render.filepath = gp2
            bpy.ops.render.render(write_still=True)
            for o in hero:
                o.hide_render = False
            gnd.hide_render = False
            arr = G.read_png(gp2)
            al = arr[..., 3] > 0.03
            ys, xs = np.where(al)
            openfrac, openrows = 0.0, 0
            if len(ys):
                y0, y1 = int(ys.min()), int(ys.max())
                x0, x1 = int(xs.min()), int(xs.max())
                # the open band is the MIDDLE of the silhouette: under the eave
                # and above the stone pad. Count rows there that are mostly
                # transparent between the posts.
                ymid0 = y0 + int((y1 - y0) * 0.30)
                ymid1 = y0 + int((y1 - y0) * 0.80)
                band = al[ymid0:ymid1 + 1, x0:x1 + 1]
                if band.size:
                    cov = band.mean(axis=1)
                    openrows = int((cov < 0.55).sum())
                    openfrac = float(round(openrows / float(band.shape[0]), 4))
            meta["open_front"] = {"open_rows": openrows,
                                  "open_row_frac": openfrac,
                                  "red_on_empty": len(ys) == 0}
            if len(ys) == 0:
                rep["errors"].append("%s OPEN FRONT RED ON EMPTY: silhouette "
                                     "is blank" % key)
            elif openrows < 8:
                rep["errors"].append(
                    "%s NOT AN OPEN LEAN-TO: only %d open rows between the "
                    "posts - a shed you cannot see into is a shack with walls, "
                    "and 'open' is content's whole t1 claim" % (key, openrows))
            try:
                os.remove(gp2)
            except Exception:
                pass

        # ---- see-through, subject alone: ground and hero would FILL the holes
        for o in hero:
            o.hide_render = True
        gnd.hide_render = True
        T.aim_cam(cam, cam_d, pts, center, radius, 0.0, 10.0, a.resx, a.resy)
        sp = os.path.join(outd, "_solid_front.png")
        scene.render.filepath = sp
        bpy.ops.render.render(write_still=True)
        sol = T.solidity(sp)
        for o in hero:
            o.hide_render = False
        gnd.hide_render = False
        meta["solidity_front"] = sol
        cap = SEE_THROUGH_CAP[key]
        meta["see_through_cap"] = cap
        if sol["red_on_empty"]:
            rep["errors"].append("%s SOLIDITY RED ON EMPTY: silhouette %d px"
                                 % (key, sol["silhouette_px"]))
        elif sol["hole_frac"] > cap:
            rep["errors"].append(
                "%s SEE-THROUGH: %0.1f%% of the front silhouette box is holes, "
                "cap %0.0f%%" % (key, sol["hole_frac"] * 100.0, cap * 100.0))
        meta["views"] = vrep
        rep["tiers"][key] = meta

    # ------------------------------------- THE SHEET: three tiers, ONE camera
    if len(keys) == len(ORDER):
        G.purge()
        H._PROTO.clear()
        RX, RY = 1860, 900
        scene, eng = T.scene_setup(RX, RY)
        placed, spans, x = {}, [], 0.0
        for key in ORDER:
            objs = build(key, a.px, rep["errors"])[0]
            mn, mx, _ = G.world_bounds(objs)
            for o in objs:
                o.location = (o.location.x + (x - mn.x),
                              o.location.y - (mn.y + mx.y) / 2.0,
                              o.location.z - mn.z)
            bpy.context.view_layer.update()
            w = mx.x - mn.x
            placed[key] = objs
            spans.append((key, x, x + w))
            x += w + 4.5
        hero, _ = T.add_hero(dx=x + 0.9)
        bpy.context.view_layer.update()
        hmn, hmx, _ = G.world_bounds(hero)
        total = hmx.x
        gnd = T.ground_plane(total + 5.0, 26.0, cx=total / 2.0)
        bpy.context.view_layer.update()
        subj = [o for v in placed.values() for o in v]
        allm = subj + hero + [gnd]
        mn2, mx2, pts = G.world_bounds(allm)
        center = (mn2 + mx2) / 2.0
        radius = max(1.0, (mx2 - mn2).length / 2.0)
        G.add_lights(center, radius, (0.85, 0.88, 0.95))
        cam, cam_d = T.new_ortho_cam(scene)
        T.aim_cam(cam, cam_d, pts, center, radius, 24.0, 11.0, RX, RY, pad=1.08)
        sheet = os.path.join(root, "_tiers_side_by_side.png")
        scene.render.filepath = sheet
        bpy.ops.render.render(write_still=True)

        sil = {}
        for key in ORDER:
            for k2, o2 in placed.items():
                for o in o2:
                    o.hide_render = (k2 != key)
            for o in hero:
                o.hide_render = True
            gnd.hide_render = True
            p = os.path.join(root, "_sil_%s.png" % key)
            scene.render.filepath = p
            bpy.ops.render.render(write_still=True)
            arr = G.read_png(p)
            ys, xs = np.where(arr[..., 3] > 0.03)
            sil[key] = {"px": int(len(xs)),
                        "h_px": int(ys.max() - ys.min() + 1) if len(ys) else 0,
                        "w_px": int(xs.max() - xs.min() + 1) if len(xs) else 0}
            try:
                os.remove(p)
            except Exception:
                pass
        for o2 in placed.values():
            for o in o2:
                o.hide_render = False
        for o in hero:
            o.hide_render = False
        gnd.hide_render = False

        sheet_px = T.alpha_px(sheet)
        nos = os.path.join(root, "_sheet_nosubj.png")
        for o in subj:
            o.hide_render = True
        scene.render.filepath = nos
        bpy.ops.render.render(write_still=True)
        sheet_moved = T.moved_px(sheet, nos)
        for o in subj:
            o.hide_render = False
        try:
            os.remove(nos)
        except Exception:
            pass

        from bpy_extras.object_utils import world_to_camera_view as w2c
        buf = G.read_png(sheet)
        h, w = buf.shape[0], buf.shape[1]
        # CAPTIONS ARE LENGTH-CHECKED: at scale 2 a glyph is 12 px wide, and the
        # chapel spent two passes blaming its camera for a 160-char line.
        HEADER = [
            "BELLMIRE - THE WATERMILL, TIER 1 TO 3. EXTERIOR ONLY. ONE PIVOT, ONE CAMERA, ONE ORTHO SCALE.",
            "HERO = KAYKIT KNIGHT, IDLE FRAME 1, 2.453 M TO THE HELMET. PACK STOREY 3.1227 M.",
            "STREET WALL FIXED AT Y -4.0 ON ALL THREE - LM_WATERMILL'S OWN LINE. THE DOOR NEVER MOVES.",
            "AUTHORED LEAF DOOR_4_ROUND X -0.0427..1.0728, Y -4.0920..-3.8820 - BOTH AXES GATED.",
            "ROOF FRONT EDGE -4.854 = LM_WATERMILL'S OWN. THE 6X8 MODULE IS ASYMMETRIC; BOTH ENDS MEASURED.",
            "WEAR: AN OPEN LEAN-TO ON A STONE -> WALLS AND A SLUICE -> CUT STONE, A WEIR, TWO STOREYS.",
            "T1 HAS NO DOOR AND NO WALLS BY SPEC - CONTENT'S T2 CRIER IS WHAT ANNOUNCES WALLS.",
            "ALL THREE HOLD LM_WATERMILL'S 8.0 M DEPTH, SO THE ENGINE'S WHEEL STAYS ON THE BACK WALL.",
            "THE WHEEL IS NOT IN ANY MESH - TOWN.GD BUILDS IT. ITS WOOD/IRON LADDER IS UNWIRED.",
        ]
        for _i, _t in enumerate(HEADER):
            G.draw_text(buf, _t, 14, 12 + _i * 22, scale=2)
        boxes = []
        for i, (key, x0w, x1w) in enumerate(spans):
            co = w2c(scene, cam, Vector(((x0w + x1w) / 2.0, 0.0, 0.0)))
            px0 = int(co.x * w)
            t = "%s  -  %s" % (CANON[key][0].upper(), CANON[key][2].upper())
            tw2 = 6 * 2 * len(t)
            xx = max(6, min(w - tw2 - 6, px0 - tw2 // 2))
            yy = h - 74 + i * 20
            G.draw_text(buf, t, xx, yy, scale=2)
            boxes.append((key, xx, yy, tw2, 14))
        lab = {k: int((buf[y:y + bh, xx:xx + bw, 3] > 0.03).sum())
               for k, xx, y, bw, bh in boxes}
        G.write_png(sheet, buf)

        over = [t for t in HEADER if 14 + 12 * len(t) > RX]
        if over:
            rep["errors"].append("CAPTION RUNS OFF THE SHEET: %d chars, %d fit"
                                 % (max(len(t) for t in over), (RX - 14) // 12))
        if sheet_px == 0:
            rep["errors"].append("SHEET BLANK")
        if sheet_moved < 4000:
            rep["errors"].append("SHEET SUBJECTS NOT SEEN: %d px" % sheet_moved)
        if T.border_px(sheet) > 0:
            rep["errors"].append("SHEET BORDER %d - clipped" % T.border_px(sheet))
        if not lab:
            rep["errors"].append("RED ON EMPTY: zero labels measured")
        for k, v in lab.items():
            if v == 0:
                rep["errors"].append("LABEL EMPTY: %s" % k)
        rep["errors"].extend(T.ladder_gate(
            sil, list(ORDER),
            {k: (v.get("dims_m") or [0, 0, 0])[2] for k, v in rep["tiers"].items()},
            RY, growth="monotonic"))
        rep["sheet"] = {"path": os.path.relpath(sheet, a.repo).replace("\\", "/"),
                        "opaque_px": sheet_px, "subject_moved_px": sheet_moved,
                        "border_alpha_px": T.border_px(sheet), "label_px": lab,
                        "silhouette": sil,
                        "spans": [[s2[0], round(s2[1], 3), round(s2[2], 3)]
                                  for s2 in spans]}
        rep["engine"] = eng

    rep["verdict"] = "GREEN" if not rep["errors"] else "RED"
    with open(os.path.join(root, "_report.json"), "w") as f:
        json.dump(rep, f, indent=1)
    print("WATERMILLGEN " + json.dumps({"verdict": rep["verdict"],
                                        "errors": rep["errors"],
                                        "tiers": {k: [v.get("dims_m"),
                                                      v.get("n_tri"),
                                                      v.get("glb_mb")]
                                                  for k, v in rep["tiers"].items()}}))


if __name__ == "__main__":
    main()
