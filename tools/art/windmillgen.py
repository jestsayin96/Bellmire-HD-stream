"""windmillgen - THE WINDMILL, TIERS 1 TO 3. EXTERIOR ONLY.

  blender -b -noaudio -P tools/art/windmillgen.py -- --repo <repo> [--px 1024]
                                                     [--only windmill_t1] [--noglb]

28 Nov 2026, 23:3x-00:xx CST. Art lane. The row (plan, TAKE THIS NEXT, ART,
the 23:34 block): "THE WINDMILL LADDER. With the watermill shipped, the
families that have words and no mesh ladder are windmill, workshop and
market_hall. Take the WINDMILL first, because town.gd:190 says Bellmire's mill
district fits only the windmill - it is the one a viewer actually sees in that
hex... Same discipline as the watermill, which was clean: street wall pinned,
door span held on every tier, three tiers side by side with the knight for
scale, and ship the siblings with it."

WHAT I CHECKED FOR FIRST, MEASURED OFF THE TREE AND NOT REMEMBERED
------------------------------------------------------------------
`assets/buildings/` holds `town_{barracks,chapel,granary,hall,inn,market,
sawmill,watermill,well}_t*.glb` - NINE families - and NO `town_windmill_t*`.
So this ladder genuinely does not exist. `lm_windmill.glb` DOES exist and is
the model these tiers replace, so every number below is its own, read off
`renders/art/town/_glbprobe_all_buildings.json` rather than carried from the
watermill.

*** THE FINDING THAT SHAPES THE WHOLE ITEM: THE SAILS ARE NOT IN THE MESH.
*** THEY ARE BUILT IN GDSCRIPT, UNCONDITIONALLY, AT A FIXED HEIGHT OF 8.2 m.
`town.gd:1984-2041` builds them after instancing the glb, for the key
`lm_windmill` and no other:
    hub   = p + f * 2.55, at world y = ground + 8.2, rotation.y = yaw
    4 arms on rotation.z = i * PI/2, each carrying
      spar  BoxMesh (0.22, 7.2, 0.18) at local (0,   3.6, 0.35)
      cloth BoxMesh (1.4,  5.0, 0.03) at local (0.8, 4.4, 0.40)
      6 bars BoxMesh (1.7, 0.08, 0.08) at local (0.8, 2.0 + k*0.95, 0.44)
      rail  BoxMesh (0.08, 5.2, 0.08) at local (1.6, 4.4, 0.44)
    cap   CylinderMesh r 0.35 h 0.9, rot.x PI/2, at local (0, 0, 0.3)
    _spinners.append([spin, Vector3(0,0,1), 0.45])
Four consequences, and they are the spine of this file:

  (a) NO TIER MESH CONTAINS A SAIL. Authoring one would stand a second set of
      sails inside the engine's. The mesh is the mill TOWER; the sails are the
      engine's. Said once here and once in the summary.

  (b) *** THE HUB HEIGHT IS A HARD 8.2 AND IS NOT DERIVED FROM THE TIER. ***
      This is the windmill's version of the watermill's wheel, and it is
      WORSE, because content's t1 is not a short windmill - IT IS NOT A
      WINDMILL AT ALL. Content's t1 is "A hand mill under a lean-to, a mule
      walking the circle": a ~3 m shed. The engine will hang four 7.2 m sails
      in the sky at 8.2 m over it, attached to nothing. t2 and t3 are tall
      towers and carry the hub on the third storey correctly.
      THIS IS A town.gd CHANGE - gate the sail build on the tier - AND town.gd
      IS THE GAME BUILD LANE'S FILE. It is named exactly in the summary, it is
      NOT claimed as fixed here, and `hub_supported` is reported per tier so
      nobody has to re-derive it. It is also RENDERED: `_engine_sails.png` and
      the side-by-side sheet draw the engine's own sails from the constants
      above, so the fault is a picture and not an assertion.

  (c) THE SAIL DISC IS A HAZARD MY MESH CANNOT SEE. The sails sweep a disc of
      radius 7.25 m centred on (x 0, z 8.2) lying in the PLANE
      y -3.03..-2.81 (Godot z +2.81..+3.03) - i.e. just in FRONT of the tower's
      street face. Any tier geometry in that plane inside that radius would be
      swept through by a turning sail at run time, and NO render of my mesh
      alone can show it, because the sails are not in my mesh.
      So it is gated numerically, per vertex, in `sail_gate()`.
      *** AND THE MARGIN IS SMALL: lm_windmill's own plot box reaches
      y -2.7135, which clears the sail plane by 96.5 mm. *** The plot gate is
      therefore ALSO the sail gate today - but it is an AABB gate, and a future
      tier granted a plot exemption (as other ladders in this house have been)
      would lose the protection silently. Hence both gates, and the measured
      margin reported rather than assumed.

  (d) THE WINDMILL IS THE ONE LANDMARK town.gd GIVES NO FLANKING BANNERS:
      `if key != "lm_windmill":` at town.gd:1917 skips them. The reason is (c) -
      a banner in the forecourt stands in the sail plane. So this file puts
      NOTHING in front of the tower either, and content's t2 "sacks stacked at
      the door" are placed INSIDE the sail plane (y >= -2.35), not in front of
      it.

CONTENT'S WORDS (data/lore_lines.json town_buildings.landmarks.windmill, read
off origin/main because W5's copy of that file is behind - its `landmarks` key
reads EMPTY on this branch, which is exactly how a stale working copy lies) -
BUILT TO:
  t1 "The Hand Mill"   see:    "A hand mill under a lean-to, a mule walking
                                the circle."
                       crier:  "Two stones and a mule. The grain gets ground."
                       plaque: "Measured, not guessed."
  t2 "The Windmill"    see:    "A timber windmill, sails turning slowly, sacks
                                stacked at the door."
                       crier:  "The windmill turns. The first loaf from it was
                                burnt and eaten anyway."
                       plaque: "Wind and patience."
  t3 "The Great Mill"  see:    "A tall stone-based mill, full sails, a granary
                                beside it and a cart queue."
                       crier:  "The Great Mill grinds for three valleys..."
                       plaque: "Grain in, bread out."
So the WEAR LADDER is content's own and it is the strongest of any family so
far: NO MILL AT ALL (two stones and a mule) -> a timber tower -> a tall stone
one. t1 is not a shabby windmill; it is a hand mill. That is why t1 has no
door leaf, no storeys and no cap.

*** AND THE TIMBER OF t2 IS AUTHORED, NOT CLAD, AND HERE IS WHY. *** The
MegaKit's 176 modules carry exactly TWO wall families - `Wall_Plaster_*` and
`Wall_UnevenBrick_*`. There is NO timber or plank wall module. The one wood-
faced wall, `Wall_Plaster_WoodGrid`, is one of the UNBACKED LATTICE offenders
my own `docs/art/TOWN_OPENING_LIST.md` tracks (13 of them in lm_hall, hole
0.2157-0.3153), so cladding t2 in it would ship the very defect this lane is
holding open. t2's timber read is therefore PROCEDURAL - a board skirt, four
corner posts, a railed reefing stage and a boarded cap - over the pack's
uneven brick on `Corner_Exterior_Wood`. Procedural, therefore original.

THE CONTRACT, EVERY NUMBER lm_windmill's OWN
--------------------------------------------
probe, `lm_windmill.glb`: 53 nodes, 50,284 tris, 10 meshes, 8 materials,
bounds x +-2.8253, y -0.0071..16.1578, z +-2.7135; dims 5.6505 x 16.1649 x
5.4271; centre x 0.0 exactly (unlike lm_hall, which needed re-centring).
  - WALL STOREY BANDS at y_lo 0.0, 3.123 and 6.246 -> THREE storeys of
    3.1227. lm_windmill is already a three-storey tower, so t3 lands on the
    model's own height and t1/t2 sit below it.
  - CORNERS at y -0.0071..3.0085, 3.1159..6.1315, 6.2389..9.2545 -> wall top
    9.3681 (3 x STOREY).
  - `Roof_Tower_RoundTiles.001` spans y 8.797..16.1578, x +-2.8253,
    z +-2.7135 - ONE module, rise 7.36 m, and the pack's ONLY tower cap.
  - BODY is 2 x 2 modules = 4.0 x 4.0 m of wall on the 2.0 m grid. The wall
    skin stands 0.0924 m outside the module plane (door wall z 1.686..2.0924),
    exactly as the watermill's did.
  - town.gd HOUSES["lm_windmill"].depth = 6.0, which is GENEROUS padding over
    the 4.19 m skin-to-skin body - it feeds the forecourt and the prop
    exclusion radius only. The sail hub does NOT read it: the hub is a hard
    f * 2.55. So depth is less load-bearing here than the watermill's 8.0, and
    the number that must not move is the STREET FACE, not the depth.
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
import granarygen as Gr      # the PROVEN plinth + ironwork layer

STOREY, GRID = H.STOREY, H.GRID
place = H.place
nave_box, bay_loc = C.nave_box, C.bay_loc
SIDE_OUT_RZ = C.SIDE_OUT_RZ
seen = C.seen
shift_group = Gr.shift_group
plinth = Gr.plinth
door_bands = Gr.door_bands

CANON = {
    "windmill_t1": ("The Hand Mill", 1,
                    "Two stones, a roofed mule walk, no mill at all."),
    "windmill_t2": ("The Windmill", 2,
                    "A timber tower, a reefing stage, sacks at the door."),
    "windmill_t3": ("The Great Mill", 3,
                    "A tall stone mill on a cut-stone plinth, full sails."),
}
ORDER = ("windmill_t1", "windmill_t2", "windmill_t3")

# ----------------------------------------------------------- the contract
W_MODS = 2                     # 4.0 m; lm_windmill is a 2x2-module tower
D_MODS = 2                     # 4.0 m
FRONT_Y = -2.0                 # the street wall line. FIXED on every tier.
DOOR_X = -1.0                  # lm_windmill's own bay centre (x -2.0..0.0)
DOOR_BAY = 0                   # bay_loc('S', 0, 4, 4) -> x -1.0 exactly
GABLE_OVERHANG = 0.7135        # lm_windmill's OWN overhang: 2.7135 - 2.0
PLOT_X = 2.8253                # lm_windmill's own measured half-width
PLOT_Y_FRONT = -2.7135         # its roof front edge (Godot z +2.7135)
PLOT_Y_BACK = 2.7135           # its roof back edge  (Godot z -2.7135)
LEAF_X = (-1.0632, 0.0884)     # Door_8_Round at bay -1.0, NO offset
LEAF_Y = (-2.0918, -1.8923)    # lm_windmill's own Door_8_Round.007 y span
LEAF_MOD = "Door_8_Round"      # NOT Door_4_Round - lm_windmill uses Door_8
MODEL_TOP = 16.1578            # lm_windmill's own measured height
MODEL_WALL_TOP = 3.0 * STOREY  # 9.3681
MODEL_ROOF_BASE = 8.797        # the tower cap's own measured underside

# The pack layer's grid must agree with the body I measured, or every bay
# number below is fiction. Assert rather than trust.
assert abs(W_MODS * GRID - 4.0) < 1e-9 and abs(D_MODS * GRID - 4.0) < 1e-9, \
    "H.GRID moved to %r - re-measure lm_windmill's body before shipping" % GRID
assert abs(3.0 * STOREY - 9.3681) < 1e-3, \
    "H.STOREY moved to %r - lm_windmill's three bands were measured at " \
    "0.0 / 3.123 / 6.246" % STOREY

# ------------------------------------------- THE ENGINE'S SAILS, town.gd's own
# Every number here is READ OFF town.gd:1984-2041 and is NOT mine to choose.
# They are used for two things only: the sail-sweep gate, and a render-only
# proxy so the t1 fault is a picture. Nothing here is ever exported.
HUB_F = 2.55                   # hub at p + f * 2.55
HUB_Z = 8.2                    # hub at ground + 8.2
SAIL_SPAR = (0.22, 7.2, 0.18)
SAIL_SPAR_AT = (0.0, 3.6, 0.35)
SAIL_CLOTH = (1.4, 5.0, 0.03)
SAIL_CLOTH_AT = (0.8, 4.4, 0.40)
SAIL_BAR = (1.7, 0.08, 0.08)
SAIL_RAIL = (0.08, 5.2, 0.08)
SAIL_RAIL_AT = (1.6, 4.4, 0.44)
SAIL_CAP_R, SAIL_CAP_H, SAIL_CAP_AT = 0.35, 0.9, 0.3


def _sail_reach():
    """The sails' own swept radius and plane, DERIVED from town.gd's numbers
    rather than typed as a remembered 7.25. A constant I retype is a constant
    that goes stale; this one recomputes if the constants above are corrected."""
    r = 0.0
    yl, yh = 1e9, -1e9
    parts = [(SAIL_SPAR, SAIL_SPAR_AT), (SAIL_CLOTH, SAIL_CLOTH_AT),
             (SAIL_RAIL, SAIL_RAIL_AT)]
    for k in range(6):
        parts.append((SAIL_BAR, (0.8, 2.0 + k * 0.95, 0.44)))
    for (sx, sy, sz), (ax, ay, az) in parts:
        # the arm rotates about local z, so reach is in the local x/y plane
        for cx in (ax - sx / 2.0, ax + sx / 2.0):
            for cy in (ay - sy / 2.0, ay + sy / 2.0):
                r = max(r, math.hypot(cx, cy))
        yl = min(yl, az - sz / 2.0)
        yh = max(yh, az + sz / 2.0)
    return r, yl, yh


SAIL_R, _SZ_LO, _SZ_HI = _sail_reach()
# Blender frame: y = -(Godot z). The swept plane, in MY frame:
SAIL_Y_LO = -(HUB_F + _SZ_HI)      # most forward (most negative)
SAIL_Y_HI = -(HUB_F + _SZ_LO)
# the hub cap reaches further back than the sails do, on a small radius
HUB_Y_LO = -(HUB_F + SAIL_CAP_AT + SAIL_CAP_H / 2.0)
HUB_Y_HI = -(HUB_F + SAIL_CAP_AT - SAIL_CAP_H / 2.0)
HUB_CAP_R = SAIL_CAP_R
# how close any of my geometry may come to the swept plane before it is RED.
# 20 mm: below that, float error and the module skins' own ~7 mm dip make the
# distinction meaningless, and a sail is a moving part.
SAIL_CLEAR_MIN = 0.020

PLINTH_H = 0.95                # t3's cut-stone course (granarygen's figure)
BASE_H = 0.26                  # t1's hand-mill pad
# *** t1 IS A ROOFED HORSE MILL, AND THAT IS A CORRECTION TO MY OWN FIRST TWO
# *** PASSES, NOT A CONCESSION TO A GATE. *** Content's t1 is "a hand mill
# under a lean-to, a mule walking the circle". Passes 1 and 2 roofed the STONES
# only, 2.8 x 3.2 m, and left the mule walking in the open outside - which is
# not what a horse mill is. A real one roofs the whole walking circle: the
# stones in the middle, the mule under cover, posts set outside the ring. So
# the shelter now SPANS the circle, and it is tall enough for a mule and the
# sweep beam it pushes to pass under the eave.
# D is 4.0 and not a metre more, because D/2 + GABLE_OVERHANG must land the
# board roof's front edge on lm_windmill's own -2.7135: 2.0 + 0.7135. W is 5.0,
# inside the +-2.8253 plot, and wide enough to cover a 4.9 m ring.
# It also takes t1 from 2.95 m to 3.85 m, which narrows the ladder's height
# range from 5.66x to 4.44x - the honest reason the sheet can now be framed so
# that the smallest tier is legible, rather than loosening a shared gate that
# five other families depend on.
LEANTO_W = 5.00
LEANTO_D = 4.00
# PITCH IS A READABILITY NUMBER HERE, NOT A STYLE ONE. Pass 4 ran 3.05 -> 3.85,
# a rise of 0.80 over a 4.93 m span: a 9.2-degree roof seen from an 11-degree
# camera, i.e. almost exactly edge-on. On the sheet the deck vanished to a line
# and the whole tier read as SCAFFOLDING rather than a sheltered mill - which I
# saw by looking, after every gate passed. 2.85 -> 4.35 is 17 degrees, which
# shows the deck as a surface at this camera and is an ordinary pitch for a
# board roof.
LEANTO_FRONT_Z = 2.85          # t1 eave at the street - a mule must pass under
LEANTO_BACK_Z = 4.35           # t1 high edge
RING_R_IN = 1.42               # the mule's trodden circle
RING_R_OUT = 2.25
RING_AT_Y = 0.0                # CENTRED on the stones: the mule circles them
POST_R = 2.44                  # posts stand OUTSIDE the ring, not in it
STAGE_Z = STOREY               # t2's reefing stage, first floor
STAGE_HALF = 2.50              # and it must stay clear of the sail plane
CAP_R = 2.50                   # t2's boarded cap, under the sail plane too
CAP_TOP_R = 0.34
CAP_H = 2.20

# PER-TIER SEE-THROUGH CAP. t1 is an OPEN lean-to over a stone and its cap is
# loose on purpose; what carries t1 is the `seen` moved-pixel tests and the
# open-front band, not solidity. The towers are nearly solid and get tight ones.
SEE_THROUGH_CAP = {"windmill_t1": 0.70, "windmill_t2": 0.21,
                   "windmill_t3": 0.18}
# t1's 0.70 is LOOSE ON PURPOSE and is restated here because it moved: a board
# roof carried on six posts over a 4.9 m walking circle is mostly air by
# construction, and more so than the 2.8 m shed of passes 1-2 was. Solidity is
# declared a WEAK gate for this tier in the report; what actually carries t1 is
# the `seen` moved-pixel tests on the stones, the ring and the frame, and the
# open-front band - which is a gate that gets HARDER as the shelter opens up,
# not easier.

TIMBER = Gr.TIMBER             # 1 dark/weathered, 2 mid, 3 fresh
# The watermill's wear ladder ran BACKWARDS in its pass 1 - a make-do t1 on a
# gleaming white pad - and it was found by LOOKING, not by a gate. These are
# linear albedos, so 0.300 linear is ~0.58 sRGB. Inherit the corrected values
# rather than re-deriving them, and assert the one I depend on.
STONE = {1: (0.105, 0.101, 0.094), 2: Gr.STONE[2], 3: Gr.STONE[3]}
MILLSTONE_RGB = (0.262, 0.255, 0.240)
TIMBER_T1 = (0.098, 0.082, 0.060)
# THE ROOF BOARDS GET THEIR OWN VALUE, AND IT IS LIGHTER THAN THE POSTS.
# At TIMBER_T1 the t1 deck is ~0.34 sRGB, and it is the one large surface on
# the tier that is seen against the SKY rather than against the grey ground -
# so it vanished, and the tier read as bare scaffolding even after the pitch
# was corrected from 9 to 17 degrees. I saw that by looking; no gate did, and
# no gate could: solidity, `seen` and the open-front band all measure COVER,
# and a black roof covers exactly as much as a grey one.
# Weathered boards go GREY, not browner, so this is also the truer colour for
# the most worn tier - and it stays well below t2's warm TIMBER_T2 and far
# below t3's fresh cut stone, so the wear ladder still runs the right way.
TIMBER_T1_ROOF = (0.139, 0.131, 0.114)
TIMBER_T2 = (0.148, 0.116, 0.074)
EARTH_RGB = (0.072, 0.058, 0.040)
CANVAS_RGB = (0.520, 0.452, 0.330)   # render-only, the engine's sail colour
DARK = Gr.DARK
IRON = H.IRON
assert 3 in Gr.STONE and 2 in Gr.STONE, "granarygen.STONE lost a tier"

HANDMILL_FLOOR = 650
HANDMILL_FLOOR_H_FRAC = 0.22
LEANTO_FLOOR = 900
LEANTO_FLOOR_H_FRAC = 0.45
RING_FLOOR = 700
RING_FLOOR_H_FRAC = 0.04       # a flat ring on the ground is WIDE, not tall
STAGE_FLOOR = 500
STAGE_FLOOR_H_FRAC = 0.08
SACKS_FLOOR = 240
SACKS_FLOOR_H_FRAC = 0.12
CAP_FLOOR = 900
CAP_FLOOR_H_FRAC = 0.30
IRON_FLOOR = 180
IRON_FLOOR_H_FRAC = 0.30
PLINTH_FLOOR = 420
PLINTH_FLOOR_H_FRAC = 0.14
DRESS_FLOOR = 300
# PER-TIER, because the group called "dress" is not the same KIND of thing on
# every tier: on t2 and t3 it is shutters standing on the wall, which are tall;
# on t1 it is the hand mill's stone PAD, which is 0.26 m and flat. Pass 1 asked
# 0.40 of hero height of a flat pad and got 28 px against a floor of 53 - a
# correct build failing a gate that was measuring the wrong axis. The mule ring
# already had this declared for it (RING_FLOOR_H_FRAC 0.04); the pad needed it
# too, and I had not noticed they were the same shape of claim.
DRESS_FLOOR_H_FRAC = {"windmill_t1": 0.05, "windmill_t2": 0.40,
                      "windmill_t3": 0.40}


def ground_group(grp, z):
    """Measure a built group and drop it so its lowest point sits at z. Used
    for anything built by rotation, where arithmetic about where a primitive's
    base ended up is exactly the error L.cone's z=0 base already caused the
    granary's staddles."""
    bpy.context.view_layer.update()
    mn, _mx, _ = G.world_bounds(grp)
    for o in grp:
        o.location = (o.location.x, o.location.y, o.location.z + (z - mn.z))
    bpy.context.view_layer.update()


# ------------------------------------------------------- procedural, original
def stone_pad(objs, W, D, h=BASE_H, tier=1):
    """The pad the hand mill stands on. Content's t1 is two stones and a mule;
    the stones need something laid to sit on or they read as dropped boulders."""
    ms = L.mat_solid("wm_pad_stone", STONE[tier], 0.80, 0.0)
    made = []
    v, f = L.box(W, D, h)
    made.append(L.make("wm_pad", L.xform(v, loc=(0.0, 0.0, h / 2.0)), f, ms))
    v, f = L.box(W + 0.20, D + 0.20, 0.11)
    made.append(L.make("wm_pad_kerb", L.xform(
        v, loc=(0.0, 0.0, 0.055)), f, ms))
    objs.extend(made)
    return made


def mule_ring(objs, cy=RING_AT_Y, tier=1):
    """*** CONTENT'S OWN t1 NOUN: "a mule walking the circle". *** The circle
    is the evidence of the mule, and it is the half a viewer can actually read
    from the street: a trodden ring of bare packed earth, worn proud at its
    rim where the hooves throw it and scuffed hollow on the path itself.

    THERE IS NO MULE IN THIS MESH AND THAT IS DELIBERATE, NOT AN OMISSION. A
    mule is a creature; creatures are bestiary work and town.gd already dresses
    landmarks with runtime animals via _dress(). A mule frozen into a building
    glb would be a second mule the moment the engine placed one, which is the
    watermill's wheel fault in a different coat. Named in the summary.

    WEAR IS THE SPEC: the ring is the most worn thing on the tier - bare earth
    where grass should be - and it exists at NO other tier."""
    me = L.mat_solid("wm_ring_earth", EARTH_RGB, 0.95, 0.0)
    made = []
    seg = 30
    for i in range(seg):
        a0 = 2.0 * math.pi * i / seg
        mid = (RING_R_IN + RING_R_OUT) / 2.0
        wdt = (RING_R_OUT - RING_R_IN)
        # the trodden path itself: slightly sunken, so the rim reads proud
        v, f = L.box(wdt, 2.0 * math.pi * mid / seg * 1.08, 0.07)
        made.append(L.make("wm_ring_tread", L.xform(
            v, rot=(0.0, 0.0, a0),
            loc=(mid * math.cos(a0), cy + mid * math.sin(a0), 0.035)), f, me))
        # the thrown rim, every third segment, so it is irregular not machined
        if i % 3 == 0:
            v, f = L.box(0.30, 2.0 * math.pi * RING_R_OUT / seg * 1.1, 0.13)
            made.append(L.make("wm_ring_rim", L.xform(
                v, rot=(0.0, 0.0, a0),
                loc=((RING_R_OUT + 0.10) * math.cos(a0),
                     cy + (RING_R_OUT + 0.10) * math.sin(a0), 0.065)), f, me))
    objs.extend(made)
    return made


def hand_mill(objs, tier=1):
    """*** CONTENT'S OWN t1 NOUN: "two stones". *** A bedstone lying flat with
    its eye, a runner stone stood ON it, and the sweep beam the mule pushes -
    which is the piece that makes the ring mean something. The upright spindle
    and the beam are what read at stream distance; a pair of flat discs read as
    paving."""
    msn = L.mat_solid("wm_millstone", MILLSTONE_RGB, 0.78, 0.0)
    mdk = L.mat_solid("wm_mill_eye", DARK, 0.90, 0.0)
    mt = L.mat_solid("wm_sweep_timber", TIMBER_T1, 0.95, 0.0)
    made = []
    v, f = L.cone(0.64, 0.64, 0.21, seg=20)
    made.append(L.make("wm_bedstone", L.xform(v, loc=(0.0, 0.0, BASE_H)),
                       f, msn))
    v, f = L.cone(0.55, 0.55, 0.19, seg=20)
    made.append(L.make("wm_runnerstone", L.xform(
        v, loc=(0.0, 0.0, BASE_H + 0.21)), f, msn))
    # the eye - the hole the grain goes down. A millstone without one is a disc.
    v, f = L.cone(0.13, 0.13, 0.08, seg=14)
    made.append(L.make("wm_eye", L.xform(
        v, loc=(0.0, 0.0, BASE_H + 0.38)), f, mdk))
    # the spindle, and the SWEEP BEAM out to where the mule walks
    v, f = L.box(0.13, 0.13, 1.08)
    made.append(L.make("wm_spindle", L.xform(
        v, loc=(0.0, 0.0, BASE_H + 0.40 + 0.54)), f, mt))
    beam_len = RING_R_OUT - 0.18
    v, f = L.box(0.14, beam_len, 0.12)
    made.append(L.make("wm_sweep", L.xform(
        v, rot=(0.0, 0.0, -0.38),
        loc=(math.sin(0.38) * beam_len / 2.0,
             RING_AT_Y * 0.5 + math.cos(0.38) * beam_len / 2.0,
             BASE_H + 1.30)), f, mt))
    # a brace under the beam, nailed on - tier-1 make-do
    v, f = L.box(0.10, 0.74, 0.09)
    made.append(L.make("wm_sweep_brace", L.xform(
        v, rot=(0.52, 0.0, -0.38), loc=(0.16, 0.42, BASE_H + 0.95)), f, mt))
    objs.extend(made)
    return made


def leanto(objs, W=LEANTO_W, D=LEANTO_D, tier=1):
    """THE TIMBER LEAN-TO - content's t1 noun. Four posts and a MONO-PITCH
    board roof, low at the street and high behind, so the street looks in UNDER
    the eave and sees the two stones. Open on every side: content's t1 has no
    walls, and its t2 see-line is what announces a tower arriving.

    WEAR IS THE SPEC HERE, not a finish: dark weathered timber, a gap between
    every board, ONE BOARD MISSING, and one post visibly out of plumb with a
    nailed-on brace. A tier-1 Bellmire is patched and make-do.

    The roof is landed BY MEASUREMENT onto `front_y - GABLE_OVERHANG`, not by
    trigonometry - the same discipline as granarygen's place_roof, because
    trusting the arithmetic of a rotated group is how a 25 mm facade drift
    ships."""
    mt = L.mat_solid("wm_leanto_timber", TIMBER_T1, 0.95, 0.0)
    mr = L.mat_solid("wm_leanto_boards", TIMBER_T1_ROOF, 0.96, 0.0)
    made = []
    front_y = -D / 2.0
    back_y = D / 2.0

    def post_h(y):
        """Each post meets the sloping board roof, so its height is a function
        of where it stands - low at the street, high at the back. Computed, not
        a pair of constants, because posts now stand on a RING and no two share
        a y."""
        frac = (y - front_y) / (back_y - front_y)
        return LEANTO_FRONT_Z + frac * (LEANTO_BACK_Z - LEANTO_FRONT_Z)

    # SIX POSTS AROUND THE WALKING CIRCLE, outside the trodden ring so the mule
    # has a clear path. Open on every side: content's t1 has no walls.
    ang = [math.pi / 6.0 + i * math.pi / 3.0 for i in range(6)]
    for i, a0 in enumerate(ang):
        px, py = POST_R * math.cos(a0), POST_R * math.sin(a0)
        if abs(px) > W / 2.0 - 0.14:
            px = math.copysign(W / 2.0 - 0.14, px)
        hh = post_h(py)
        # THE OUT-OF-PLUMB POST AND ITS BRACE. Procedural wear, driven by tier.
        if i == 4:
            v, f = L.box(0.16, 0.16, hh)
            made.append(L.make("wm_leanto_post_leaning", L.xform(
                v, rot=(0.0, 0.072, 0.0), loc=(px, py, hh / 2.0)), f, mt))
            # *** THE BRACE MUST LEAN INWARD. *** Pass 3 put it at a fixed
            # py - 0.52 with a fixed tilt. The braced post landed at the
            # FRONT-CENTRE of the ring (a0 = 270deg, y -2.44), so the brace
            # reached out to y -3.485 - 0.77 m past lm_windmill's own plot
            # front, straight into the ground the engine's sails sweep. The
            # plot gate caught it, which is the second time this run that gate
            # has earned its keep. Direction is now derived from which side of
            # the ring the post stands on, so no post can brace out of the plot.
            bdir = 1.0 if py < 0.0 else -1.0
            v, f = L.box(0.09, 1.20, 0.085)
            made.append(L.make("wm_leanto_brace", L.xform(
                v, rot=(0.58 * bdir, 0.0, 0.0),
                loc=(px - 0.05, py + bdir * 0.52, hh * 0.52)), f, mt))
        else:
            v, f = L.box(0.17, 0.17, hh)
            made.append(L.make("wm_leanto_post", L.xform(
                v, loc=(px, py, hh / 2.0)), f, mt))
    # the two wall plates the boards land on, front and back
    for y in (front_y + 0.10, back_y - 0.10):
        v, f = L.box(W + 0.10, 0.15, 0.13)
        made.append(L.make("wm_leanto_plate", L.xform(
            v, loc=(0.0, y, post_h(y) - 0.065)), f, mt))
    span_y = (back_y + 0.22) - (front_y - GABLE_OVERHANG)
    rise = LEANTO_BACK_Z - LEANTO_FRONT_Z
    ln = math.sqrt(span_y * span_y + rise * rise)
    pitch = -math.atan2(rise, span_y)      # high at the BACK, low at the street
    nb = 15
    bw = (W + 0.42) / float(nb)
    roof = []
    for i in range(nb):
        if i == 10:
            continue           # THE MISSING BOARD - storm damage, tier 1
        bx = -(W + 0.42) / 2.0 + bw * (i + 0.5)
        v, f = L.box(bw - 0.018, ln, 0.095)
        roof.append(L.make("wm_leanto_board", L.xform(
            v, rot=(pitch, 0.0, 0.0),
            loc=(bx, (front_y - GABLE_OVERHANG + back_y + 0.22) / 2.0,
                 (LEANTO_FRONT_Z + LEANTO_BACK_Z) / 2.0 + 0.04),
            ), f, mr))
    bpy.context.view_layer.update()
    rmn, _rmx, _ = G.world_bounds(roof)
    want = front_y - GABLE_OVERHANG
    for o in roof:
        o.location = (o.location.x, o.location.y + (want - rmn.y), o.location.z)
    bpy.context.view_layer.update()
    made.extend(roof)
    objs.extend(made)
    return made


def board_skirt(objs, W, D, tier=2):
    """t2's TIMBER READ, half one. Vertical boards nailed round the lowest
    storey - the pack has no timber wall module (see the header), so the timber
    of content's "a timber windmill" is authored. Boards stop 0.14 m short of
    the street face's door bay so the authored leaf is not buried."""
    mt = L.mat_solid("wm_skirt_timber", TIMBER_T2, 0.93, 0.0)
    made = []
    h = STOREY - 0.10
    skin = D / 2.0 + 0.095
    nb = 11
    for sgn, axis in ((-1.0, 'y'), (1.0, 'y'), (-1.0, 'x'), (1.0, 'x')):
        for i in range(nb):
            t = -W / 2.0 + (W / float(nb)) * (i + 0.5)
            if axis == 'y' and sgn < 0.0 and -2.0 < t < 0.0:
                continue        # the door bay on the street face
            bw = W / float(nb) - 0.028
            if axis == 'y':
                loc = (t, sgn * skin, h / 2.0)
                sz = (bw, 0.055, h)
            else:
                loc = (sgn * skin, t, h / 2.0)
                sz = (0.055, bw, h)
            v, f = L.box(*sz)
            made.append(L.make("wm_skirt_board", L.xform(v, loc=loc), f, mt))
    # the four corner posts, full three storeys - the timber frame itself
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            v, f = L.box(0.20, 0.20, 3.0 * STOREY)
            made.append(L.make("wm_corner_post", L.xform(
                v, loc=(sx * (W / 2.0 + 0.04), sy * (D / 2.0 + 0.04),
                        3.0 * STOREY / 2.0)), f, mt))
    objs.extend(made)
    return made


def reefing_stage(objs, tier=2):
    """t2's TIMBER READ, half two, and the one piece that says WINDMILL rather
    than TOWER: the stage the miller walks to reef the sails by hand. Decked,
    railed, bracketed.

    *** IT IS HELD AT STAGE_HALF = 2.50, INSIDE THE SAIL PLANE. *** A stage
    built to the plot edge would sit 2.7135 out, 96 mm from the swept disc, and
    a stage is the ONE piece on this tier that would plausibly be widened later
    for looks. The sail gate measures it; this number is why it passes."""
    mt = L.mat_solid("wm_stage_timber", TIMBER_T2, 0.93, 0.0)
    made = []
    hs = STAGE_HALF
    v, f = L.box(2.0 * hs, 2.0 * hs, 0.10)
    made.append(L.make("wm_stage_deck", L.xform(
        v, loc=(0.0, 0.0, STAGE_Z)), f, mt))
    # a hole is not needed - the deck is a ring in READ, made by the rail
    for sgn in (-1.0, 1.0):
        for axis in ('x', 'y'):
            if axis == 'x':
                loc, sz = (sgn * hs, 0.0, STAGE_Z + 0.52), (0.07, 2.0 * hs, 0.09)
            else:
                loc, sz = (0.0, sgn * hs, STAGE_Z + 0.52), (2.0 * hs, 0.07, 0.09)
            v, f = L.box(*sz)
            made.append(L.make("wm_stage_rail", L.xform(v, loc=loc), f, mt))
    # balusters and the diagonal brackets under the deck
    n = 7
    for i in range(n):
        t = -hs + (2.0 * hs / (n - 1)) * i
        for sgn in (-1.0, 1.0):
            v, f = L.box(0.06, 0.06, 0.52)
            made.append(L.make("wm_stage_post", L.xform(
                v, loc=(t, sgn * hs, STAGE_Z + 0.26)), f, mt))
            v, f = L.box(0.06, 0.06, 0.52)
            made.append(L.make("wm_stage_post", L.xform(
                v, loc=(sgn * hs, t, STAGE_Z + 0.26)), f, mt))
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            v, f = L.box(0.10, 1.30, 0.10)
            made.append(L.make("wm_stage_bracket", L.xform(
                v, rot=(0.70, 0.0, 0.0),
                loc=(sx * (hs - 0.45), sy * (hs - 0.72), STAGE_Z - 0.44)),
                f, mt))
    objs.extend(made)
    return made


def boarded_cap(objs, z0, tier=2):
    """t2's cap: BOARDED, not tiled. The pack's only tower cap is
    `Roof_Tower_RoundTiles`, which is round tile and is the showpiece t3 gets.
    A timber mill wears boards. Held at CAP_R = 2.50 - inside the sail plane,
    like the stage."""
    mt = L.mat_solid("wm_cap_timber", TIMBER_T2, 0.90, 0.0)
    made = []
    v, f = L.cone(CAP_R, CAP_TOP_R, CAP_H, seg=14)
    made.append(L.make("wm_cap_cone", L.xform(v, loc=(0.0, 0.0, z0)), f, mt))
    # *** PASS 4 PUT RADIAL RIBS HERE AND THEY RENDERED AS A STARBURST OF
    # *** SPIKES OUT OF THE CAP'S CROWN. *** The rib had to be rotated by
    # tilt = atan2(2.16, 2.20) = 44.5 degrees about the horizontal axis
    # perpendicular to its own radius. I wrote that as a two-component Euler,
    # (tilt*cos, tilt*sin, 0), which is a decent approximation of that
    # rotation for SMALL tilt and nothing like it at 44.5 degrees - so every
    # rib tipped the wrong way and overshot the 3.08 m cone by half its
    # length. No gate could see it: the cap's `seen` test passed at full
    # marks, because spikes are extremely visible. Visible is not correct.
    # HORIZONTAL BATTENS instead. They rotate about z only, which is exact,
    # they cannot leave the cone's own silhouette, and banded battens are what
    # a boarded mill cap actually wears.
    for bz in (0.24, 0.96, 1.64):
        rr = CAP_TOP_R + (CAP_R - CAP_TOP_R) * (1.0 - bz / CAP_H)
        nseg = 16
        for i in range(nseg):
            a0 = 2.0 * math.pi * i / nseg
            v, f = L.box(0.07, 2.0 * math.pi * rr / nseg * 1.06, 0.11)
            made.append(L.make("wm_cap_band", L.xform(
                v, rot=(0.0, 0.0, a0),
                loc=((rr + 0.025) * math.cos(a0), (rr + 0.025) * math.sin(a0),
                     z0 + bz)), f, mt))
    v, f = L.cone(0.40, 0.40, 0.16, seg=14)
    made.append(L.make("wm_cap_collar", L.xform(
        v, loc=(0.0, 0.0, z0 + CAP_H - 0.04)), f, mt))
    objs.extend(made)
    return made


def sacks(objs, front_y, tier=2):
    """*** CONTENT'S OWN t2 NOUN: "sacks stacked at the door". ***

    AND THEY ARE PLACED BEHIND THE SAIL PLANE ON PURPOSE. The sails sweep down
    to z 0.95 in the plane y -3.03..-2.81; a stack of sacks dropped in front of
    the door, where a viewer would expect them, stands exactly there. town.gd
    skips this landmark's flanking banners for the same reason. So the sacks sit
    IN the door bay against the wall skin, y >= -2.30, and the gate proves it."""
    ms = L.mat_solid("wm_sack_cloth", (0.188, 0.162, 0.118), 0.96, 0.0)
    made = []
    # *** PASS 1 PUT THESE INSIDE THE TOWER. *** yy was front_y + 0.30 =
    # -1.70, but the wall SKIN stands at -2.095, so every sack was behind the
    # wall and the `seen` gate read 0 px moved on four objects that existed.
    # The band they must live in is narrow and is bounded on BOTH sides: in
    # front of the wall skin (-2.095) and behind the sail plane (-2.81). Pass
    # 2 then put them at -2.38, which made the SACKS the front-most geometry on
    # the tier at -2.6017 and broke the contract that says the cap is. -0.30
    # leaves them standing 0.425 m proud of the wall skin, which is what makes
    # them read, and keeps the cap as the tier's front edge.
    yy = front_y - 0.30
    for (dx, dy, dz, rz, sc) in ((0.62, 0.0, 0.0, 0.3, 1.0),
                                 (1.06, 0.14, 0.0, -0.5, 0.92),
                                 (0.80, 0.06, 0.44, 0.9, 0.86),
                                 (1.46, -0.04, 0.0, 0.15, 0.80)):
        v, f = L.sphere(0.27 * sc, 0.22 * sc, 0.33 * sc, seg=12, rings=8)
        made.append(L.make("wm_sack", L.xform(
            v, rot=(0.0, 0.10, rz),
            loc=(DOOR_X + dx, yy + dy, 0.33 * sc + dz)), f, ms))
    # and GROUND the group by measurement rather than by arithmetic about where
    # a rotated squashed sphere's base ended up - pass 1's 0.30 centre on a
    # 0.33 radius put the pile 28 mm into the dirt and tripped the pivot gate.
    ground_group(made, 0.0)
    objs.extend(made)
    return made


# ------------------------------------------------- the engine's sails, PROXY
def engine_sail_proxy(ground_z=0.0):
    """Build town.gd's OWN sails, from the constants at the top of this file,
    for RENDERING ONLY. Never exported, never gated, never committed into a
    glb - it exists so that "the engine hangs sails in the sky over t1" is a
    PICTURE rather than a sentence in a summary. Mr. E's rule 3.

    Returns the object list so the caller can hide or delete it."""
    mt = L.mat_solid("proxy_sail_timber", TIMBER_T2, 0.92, 0.0)
    mc = L.mat_solid("proxy_sail_canvas", CANVAS_RGB, 0.95, 0.0)
    out = []
    hub = (0.0, -HUB_F, ground_z + HUB_Z)

    def _put(sz, at, rot_z, mat, nm):
        # arm rotates about the hub's local z (= the engine's sail axis), which
        # in my frame is the -y axis. local (x, y, z_fwd) -> world
        # (x', z', y') with x' = x*cos - y*sin, z' = x*sin + y*cos.
        # *** PASS 4 DOUBLE-TRANSFORMED THIS AND THE SAILS RENDERED AS
        # *** DEBRIS SCATTERED ACROSS THE SHEET - panels below the ground
        # *** plane, bars yards from any hub. L.xform(loc=...) bakes the
        # offset into the MESH DATA; setting o.location afterwards applies it
        # a second time, and o.rotation_euler then spins those already-offset
        # vertices about the object's own origin instead of about the hub.
        # The mesh is now built AT THE ORIGIN and the object carries the whole
        # transform - one transform, in one place.
        # I found this by LOOKING at the sheet. Every number was green: the
        # proxy is render-only, so no gate tests its shape, and
        # `sail_proxy_px` happily counted debris. A gate that only asks "are
        # there pixels" cannot ask "are they in the right place".
        ax, ay, az = at
        ca, sa = math.cos(rot_z), math.sin(rot_z)
        wx = ax * ca - ay * sa
        wz = ax * sa + ay * ca
        v, f = L.box(sz[0], sz[2], sz[1])      # (x, fwd, up), AT THE ORIGIN
        o = L.make(nm, v, f, mat)
        o.rotation_euler = (0.0, -rot_z, 0.0)
        o.location = (hub[0] + wx, hub[1] - az, hub[2] + wz)
        out.append(o)

    for i in range(4):
        a0 = i * math.pi / 2.0
        _put(SAIL_SPAR, SAIL_SPAR_AT, a0, mt, "proxy_spar")
        _put(SAIL_CLOTH, SAIL_CLOTH_AT, a0, mc, "proxy_cloth")
        _put(SAIL_RAIL, SAIL_RAIL_AT, a0, mt, "proxy_rail")
        for k in range(6):
            _put(SAIL_BAR, (0.8, 2.0 + k * 0.95, 0.44), a0, mt, "proxy_bar")
    v, f = L.cone(SAIL_CAP_R, SAIL_CAP_R, SAIL_CAP_H, seg=12)
    o = L.make("proxy_hubcap", L.xform(
        v, rot=(math.pi / 2.0, 0.0, 0.0),
        loc=(hub[0], hub[1] - SAIL_CAP_AT, hub[2])), f, mt)
    out.append(o)
    bpy.context.view_layer.update()
    return out


# ------------------------------------------------------------- THE SAIL GATE
def sail_gate(objs, key, errs, meta):
    """*** THE GATE NO OTHER LADDER IN THIS HOUSE HAS, AND THE ONE THIS FAMILY
    *** CANNOT SHIP WITHOUT. ***

    What does a PASS look like if the subject is absent? For every render gate
    in this file, a missing sail is invisible - the sails are NOT IN MY MESH.
    So no picture of my mesh can ever show a collision with them. This gate
    asks the question numerically instead, per evaluated vertex, against
    town.gd's own constants:

      is any of my geometry inside the disc the sails sweep?

    It is RED ON EMPTY by construction: if it finds no vertices at all it says
    so rather than reporting a comfortable margin over nothing.

    It reports the MARGIN, not just a verdict, because the margin is small
    (lm_windmill's own plot clears the sails by 96.5 mm) and a number that
    shrinks is the early warning a boolean throws away."""
    dg = bpy.context.evaluated_depsgraph_get()
    worst = 1e9
    worst_at = None
    nv = 0
    inside = []
    for o in objs:
        if o.type != 'MESH':
            continue
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        try:
            n = len(me.vertices)
            if not n:
                continue
            co = np.empty(n * 3, dtype=np.float64)
            me.vertices.foreach_get("co", co)
            co = co.reshape(n, 3)
            M = np.array(o.matrix_world)
            w = co @ M[:3, :3].T + M[:3, 3]
            nv += n
            # radius in the sail's own plane (my x, my z) about the hub axis
            r = np.hypot(w[:, 0], w[:, 2] - HUB_Z)
            # --- zone A: the swept sail disc
            inA = (r <= SAIL_R) & (w[:, 1] >= SAIL_Y_LO) & (w[:, 1] <= SAIL_Y_HI)
            # --- zone B: the hub cap, which reaches further back on a small r
            inB = (r <= HUB_CAP_R) & (w[:, 1] >= HUB_Y_LO) & (w[:, 1] <= HUB_Y_HI)
            hit = inA | inB
            if hit.any():
                inside.append((o.name, int(hit.sum())))
            # clearance: for anything inside the disc radius, how far does it
            # stop short of the swept SLAB? Signed distance to the interval
            # [SAIL_Y_LO, SAIL_Y_HI]: positive either side, negative inside.
            #
            # *** PASS 1 OF THIS GATE WAS WRONG AND IT WENT RED ON A CLEAN
            # *** BUILD, WHICH IS THE ONLY REASON I FOUND IT. *** It computed
            # `SAIL_Y_LO - y`, a plane subtracted from a coordinate, so a
            # vertex on the BACK wall at y +2.7135 scored -5.74 and was
            # reported as a 5.74 m intrusion into a disc 5.5 m in front of it.
            # All three tiers failed. The ZONE test beside it was right and
            # found nothing, so the two halves of the same gate disagreed -
            # and when a number and a picture (or another number) disagree,
            # the number is the suspect. Distance to a slab is not a
            # subtraction and must not be written as one.
            m = r <= SAIL_R
            if m.any():
                yv = w[m, 1]
                d = np.maximum(SAIL_Y_LO - yv, yv - SAIL_Y_HI)
                j = int(np.argmin(d))
                if float(d[j]) < worst:
                    worst = float(d[j])
                    idx = np.where(m)[0][j]
                    worst_at = [o.name, [round(float(v), 4) for v in w[idx]]]
        finally:
            ev.to_mesh_clear()
    meta["sail_gate"] = {
        "engine_source": "town.gd:1984-2041, read not remembered",
        "sail_radius_m": round(SAIL_R, 4),
        "swept_plane_y_m": [round(SAIL_Y_LO, 4), round(SAIL_Y_HI, 4)],
        "hub_axis": {"x": 0.0, "z": HUB_Z, "y": round(-HUB_F, 4)},
        "n_vertices_tested": nv,
        "n_objects_intruding": len(inside),
        "intruding": inside[:12],
        "nearest_approach_m": (None if worst > 1e8 else round(worst, 4)),
        "nearest_approach_note": (
            "signed distance to the swept slab for the nearest vertex inside "
            "the disc radius: positive either side of the slab, negative "
            "inside it. lm_windmill's own plot gives 0.0965 m."),
        "nearest_at": worst_at,
        "min_required_m": SAIL_CLEAR_MIN,
        "red_on_empty": nv == 0,
        "what_this_cannot_see": (
            "it tests MY vertices against the engine's CONSTANTS. It cannot "
            "see a town.gd change to those constants, and it says nothing "
            "about whether the hub has a tower behind it - that is "
            "hub_supported, a separate gate."),
    }
    if nv == 0:
        errs.append("%s SAIL GATE RED ON EMPTY: zero vertices tested - a "
                    "clearance measured over no geometry means nothing" % key)
        return
    if inside:
        errs.append("%s GEOMETRY IN THE ENGINE'S SAIL SWEEP: %s - town.gd "
                    "turns four 7.2 m sails through this disc at 0.45 rad/s"
                    % (key, inside[:6]))
    elif worst < SAIL_CLEAR_MIN:
        errs.append("%s SAIL CLEARANCE %0.4f m < %0.3f m at %s - a moving part "
                    "needs more than float error"
                    % (key, worst, SAIL_CLEAR_MIN, worst_at))


def hub_support_gate(objs, key, errs, meta):
    """*** THE SECOND HALF OF THE SAME PROBLEM, AND THE ONE THAT IS A DEFECT
    *** RATHER THAN A CONSTRAINT. ***

    town.gd mounts the sail hub at a hard ground + 8.2 m, for the key
    lm_windmill, at every tier, with no reference to the tier at all. So the
    question "is there a mill behind the hub?" has to be asked of each tier,
    and the answer for content's t1 - a hand mill under a lean-to - is NO.

    This gate does not try to fix that. It MEASURES it and declares it, so the
    game build lane gets a number instead of an adjective, and so that a future
    t1 that quietly grew a tower does not pass unnoticed either way."""
    mn, mx, _ = G.world_bounds(objs)
    need = HUB_Z + SAIL_CAP_R          # wall must reach the top of the hub cap
    top = float(mx.z)
    supported = top >= need
    meta["hub_supported"] = {
        "engine_hub_z_m": HUB_Z,
        "tier_top_z_m": round(top, 4),
        "needs_z_m": round(need, 4),
        "supported": bool(supported),
        "shortfall_m": (0.0 if supported else round(need - top, 4)),
    }
    if key == "windmill_t1":
        if supported:
            errs.append("%s SPEC BREACH: t1 reaches %0.2f m and would carry "
                        "the engine's hub - content's t1 is a HAND MILL under "
                        "a lean-to, not a short windmill" % (key, top))
        # NOT an error when unsupported: that is content's t1 being correct and
        # town.gd being unconditional. It is the headline wiring item instead.
    else:
        if not supported:
            errs.append("%s HUB UNSUPPORTED: tier top %0.2f m, the engine "
                        "mounts the sail hub at %0.2f m - the sails would hang "
                        "off the top of this tower" % (key, top, need))


# ----------------------------------------------------------------- the tiers
# ===================================================== THE SIGNATURE PASS
# 30 Nov 2026, art lane. SIGNATURE = THE MILL TURNS GRAIN INTO FLOUR, AND YOU
# CAN SEE THE FLOUR. Content's three lines name the machine (stones / timber
# windmill / great mill) and one noun of produce (t2 "sacks at the door"). What
# nothing shows is the thing the town is paying for: the sack of meal at the end
# of it. So the signature is SACKS AND WHAT THEY STAND ON, and wear tracks tier
# by COLOUR and COUNT: t1 three dun grain sacks slumped under the lean-to's high
# edge and a meal tub; t2 seven sacks, a grain bin and a grain-stained stack on
# the lee wall; t3 twelve CLEAN FLOUR sacks on two pallets and a barrel pair.
# Everything stands in the 0.8 m band between the tower and lm_windmill's own
# plot edge, BEHIND the sail plane (y > -2.095), below z 1.4, so sail_gate and
# the plot gates carry it unchanged. Nothing touches the door line or the front.

SACK_RGB = {1: (0.150, 0.118, 0.074), 2: (0.300, 0.255, 0.170),
            3: (0.735, 0.690, 0.585)}


def sack(objs, x, y, z, tier, rz=0.0, sc=1.0, lean=0.0):
    """A tied meal sack. Ellipsoid body + a gathered neck. Grains darken it at
    t1; t3 is flour-white. Slumped (flat) at t1: a half-empty sack."""
    ms = L.mat_solid("wm_meal_%d" % tier, SACK_RGB[tier], 0.97, 0.0)
    flat = 0.80 if tier == 1 else 1.0
    v, f = L.sphere(0.22 * sc, 0.17 * sc, 0.27 * sc * flat, seg=12, rings=8)
    objs.append(L.make("wm_sig_sack", L.xform(
        v, rot=(lean, 0.0, rz), loc=(x, y, z + 0.27 * sc * flat)), f, ms))
    v, f = L.cone(0.07 * sc, 0.04 * sc, 0.11 * sc, 8)
    objs.append(L.make("wm_sig_sackneck", L.xform(
        v, rot=(lean, 0.0, rz), loc=(x, y, z + 0.52 * sc * flat)), f, ms))
    mt = L.mat_solid("wm_sack_tie", (0.10, 0.07, 0.04), 0.9, 0.0)
    v, f = L.cone(0.052 * sc, 0.052 * sc, 0.03 * sc, 8)
    objs.append(L.make("wm_sig_sacktie", L.xform(
        v, rot=(lean, 0.0, rz), loc=(x, y, z + 0.55 * sc * flat)), f, mt))


def pallet(objs, x, y, w, l, tier):
    """A low timber pallet so the flour is off the wet ground."""
    mw = L.mat_solid("wm_pallet_%d" % tier, TIMBER[tier], 0.9, 0.0)
    v, f = L.box(w, l, 0.045)
    objs.append(L.make("wm_sig_pallet", L.xform(v, loc=(x, y, 0.0925)), f, mw))
    for dy in (-l / 2.0 + 0.07, 0.0, l / 2.0 - 0.07):
        v, f = L.box(w, 0.09, 0.07)
        objs.append(L.make("wm_sig_pallet_runner", L.xform(
            v, loc=(x, y + dy, 0.035)), f, mw))


def meal_tub(objs, x, y, tier):
    mw = L.mat_solid("wm_tub_%d" % tier, TIMBER[tier], 0.9, 0.0)
    v, f = L.cone(0.30, 0.25, 0.34, 14)
    objs.append(L.make("wm_sig_tub", L.xform(v, loc=(x, y, 0.0)), f, mw))
    mm = L.mat_solid("wm_tub_meal_%d" % tier, SACK_RGB[tier], 0.97, 0.0)
    v, f = L.cone(0.26, 0.26, 0.02, 14)
    objs.append(L.make("wm_sig_tubmeal", L.xform(v, loc=(x, y, 0.33)), f, mm))
    mi = L.mat_solid("wm_tub_hoop", IRON, 0.55, 0.5)
    for zc in (0.07, 0.25):
        r = 0.30 - (0.05 * zc / 0.34) + 0.008
        v, f = L.cone(r, r, 0.03, 14)
        objs.append(L.make("wm_sig_tubhoop", L.xform(v, loc=(x, y, zc)), f, mi))


def grain_bin(objs, x, y, tier):
    """A boarded grain bin with a sloped lid, on the lee wall."""
    mw = L.mat_solid("wm_bin_%d" % tier, TIMBER[tier], 0.9, 0.0)
    v, f = L.box(0.62, 0.95, 0.62)
    objs.append(L.make("wm_sig_bin", L.xform(v, loc=(x, y, 0.31)), f, mw))
    v, f = L.box(0.70, 1.02, 0.05)
    objs.append(L.make("wm_sig_binlid", L.xform(
        v, rot=(0.0, 0.16, 0.0), loc=(x, y, 0.66)), f, mw))


def mill_barrel(objs, x, y, tier):
    mw = L.mat_solid("wm_barrel_%d" % tier, TIMBER[tier], 0.86, 0.0)
    v, f = L.cone(0.28, 0.28, 0.80, 14)
    objs.append(L.make("wm_sig_barrel", L.xform(v, loc=(x, y, 0.0)), f, mw))
    mi = L.mat_solid("wm_barrel_hoop", IRON, 0.5, 0.6)
    for zc in (0.12, 0.40, 0.68):
        v, f = L.cone(0.295, 0.295, 0.05, 14)
        objs.append(L.make("wm_sig_barrelhoop", L.xform(v, loc=(x, y, zc)), f, mi))


def signature(objs, tier):
    made0 = len(objs)
    if tier == 1:
        # under the lean-to's high back edge, out of the mule's ring
        sack(objs, -1.30, 2.30, 0.0, 1, rz=0.4, lean=0.10)
        sack(objs, -0.78, 2.34, 0.0, 1, rz=-0.3)
        sack(objs, -1.04, 2.30, 0.40, 1, rz=0.9, sc=0.9, lean=-0.08)
        meal_tub(objs, 0.55, 2.30, 1)
    elif tier == 2:
        # lee wall (east): a grain-stained stack of three
        sack(objs, 2.48, 0.45, 0.0, 2, rz=0.3)
        sack(objs, 2.48, 1.10, 0.0, 2, rz=-0.4, sc=0.94)
        sack(objs, 2.48, 0.78, 0.45, 2, rz=0.8, sc=0.88)
        # weather wall (west): the grain bin it is tipped from
        grain_bin(objs, -2.45, -0.20, 2)
        # back: a row of four, two rows deep on the left
        for k, (bx, by) in enumerate(((-1.30, 2.42), (-0.70, 2.44),
                                      (0.10, 2.42), (0.72, 2.45))):
            sack(objs, bx, by, 0.0, 2, rz=0.5 * k)
    else:
        # two pallets, a loaded one each side, flour clean off the wet ground
        for sx, sy in ((2.49, 0.70), (-2.49, -0.30)):
            pallet(objs, sx, sy, 0.62, 1.30, 3)
        for k, yy in enumerate((0.25, 0.70, 1.15)):
            sack(objs, 2.49, yy, 0.115, 3, rz=0.2 * k, sc=0.94)
        for k, yy in enumerate((0.48, 0.92)):
            sack(objs, 2.49, yy, 0.115 + 0.46, 3, rz=-0.3 + 0.3 * k, sc=0.90)
        for k, yy in enumerate((-0.75, -0.30, 0.15)):
            sack(objs, -2.49, yy, 0.115, 3, rz=0.15 * k, sc=0.94)
        sack(objs, -2.49, -0.52, 0.115 + 0.46, 3, rz=0.5, sc=0.90)
        # back: two barrels of meal and three sacks standing in the band
        mill_barrel(objs, -1.10, 2.38, 3)
        mill_barrel(objs, -0.50, 2.38, 3)
        for k, bx in enumerate((0.30, 0.82, 1.34)):
            sack(objs, bx, 2.42, 0.0, 3, rz=0.3 * k)
    grp = objs[made0:]
    ground_group(grp, 0.0)
    return grp


def windmill_t1(objs):
    """TIER 1 - THE HAND MILL. "Two stones and a mule. The grain gets ground."

    NOT A WINDMILL AND NOT A SHABBY WINDMILL - content's t1 has no mill tower
    at all. A small dressed pad, two stones with an eye, the sweep beam, four
    posts and a mono-pitch board roof low at the street, and the mule's trodden
    circle behind. No door, no walls, no storeys, no cap, no glazing, no iron.
    The sails are the engine's - AND AT THIS TIER THE ENGINE IS WRONG, which is
    the summary's headline, not this builder's to fix."""
    W, D = LEANTO_W, LEANTO_D
    pad = stone_pad(objs, 1.72, 1.72, BASE_H, 1)
    ring = mule_ring(objs, RING_AT_Y, 1)
    stones = hand_mill(objs, 1)
    frame = leanto(objs, W, D, 1)
    sig = signature(objs, 1)
    return {"nave_m": [W, D], "storeys": 0, "dy": FRONT_Y + D / 2.0,
            "door_x": None, "dress": list(pad) + sig, "lights": [],
            "handmill": stones, "leanto": frame, "ring": ring,
            "stage": [], "cap": [], "sacks": [], "iron": [], "plinth": [],
            "ground": "trodden earth and a small stone pad", "n_leaves": 0,
            "walls": "none - content's t1 is a hand mill, not a tower",
            "height_m": round(LEANTO_BACK_Z, 4),
            "t1_is_a_roofed_horse_mill": (
                "the shelter spans the walking circle, the stones sit "
                "at its centre and the mule passes under the eave - "
                "content's 'a mule walking the circle' read properly, "
                "which passes 1 and 2 did not.")}


def windmill_t2(objs):
    """TIER 2 - THE WINDMILL. "The windmill turns. The first loaf from it was
    burnt and eaten anyway."

    lm_windmill's OWN 4 x 4 m tower, THREE storeys of uneven brick on
    `Corner_Exterior_Wood`, so the hub at 8.2 m has a mill behind it. The
    timber of content's "a timber windmill" is AUTHORED - a board skirt, four
    corner posts, a railed reefing stage at the first floor and a BOARDED cap -
    because the pack ships no timber wall module and its one wood-faced wall is
    an unbacked lattice (header). The authored door at bay 0 (x -1.0) with
    `Door_8_Round`. Thin windows BACKED BY THEIR PANES under the companion
    rule, shutters CLOSED on the weather side and open on the lee - the mill
    works, but this is still the cheaper tier. Sacks at the door, placed behind
    the sail plane. NO LIGHT: content gives this tier no night work."""
    thin = ("Wall_UnevenBrick_Window_Thin_Round", "Window_Thin_Round1")
    openings = {('S', DOOR_BAY, 0): ("Wall_UnevenBrick_Door_Round", None),
                ('W', 0, 1): thin, ('E', 1, 1): thin,
                ('W', 1, 2): thin, ('E', 0, 2): thin,
                ('N', 1, 1): thin}
    W, D = nave_box(objs, W_MODS, D_MODS, 3, "Wall_UnevenBrick_Straight",
                    "Corner_Exterior_Wood", openings)
    dloc, drz = bay_loc('S', DOOR_BAY, W, D, 0.0)
    place("DoorFrame_Round_Brick", dloc, drz, objs)
    place(LEAF_MOD, dloc, drz, objs)
    front = -D / 2.0
    skirt = board_skirt(objs, W, D, 2)
    stage = reefing_stage(objs, 2)
    cap = boarded_cap(objs, 3.0 * STOREY, 2)
    sk = sacks(objs, front, 2)
    dress = []
    dress += signature(objs, 2)
    for sd, bay, st in (('W', 0, 1), ('E', 1, 1)):
        sloc, _ = bay_loc(sd, bay, W, D, st * STOREY)
        dress += place("WindowShutters_Thin_Round_Open", sloc,
                       SIDE_OUT_RZ[sd], objs)
    for sd, bay, st in (('W', 1, 2), ('E', 0, 2)):
        sloc, _ = bay_loc(sd, bay, W, D, st * STOREY)
        dress += place("WindowShutters_Thin_Round_Closed", sloc,
                       SIDE_OUT_RZ[sd], objs)
    return {"nave_m": [W, D], "storeys": 3, "dy": FRONT_Y + D / 2.0,
            "door_x": DOOR_X, "dress": dress, "lights": [],
            "handmill": [], "leanto": [], "ring": [],
            "stage": stage, "cap": cap, "sacks": sk, "iron": [], "plinth": [],
            "ground": "dirt", "n_leaves": 1,
            "walls": "uneven brick on wood corners, three storeys, "
                     "board-skirted", "n_skirt_obj": len(skirt),
            "height_m": round(3.0 * STOREY + CAP_H, 4)}


def windmill_t3(objs):
    """TIER 3 - THE GREAT MILL. "The Great Mill grinds for three valleys. The
    bakers have stopped complaining. Mostly."

    THREE STOREYS ON A CUT-STONE PLINTH under lm_windmill's OWN tower cap,
    `Roof_Tower_RoundTiles` - the pack's only one, 4,024 tris, and the
    showpiece tier is where it belongs. `Corner_Exterior_Brick` on every
    corner, thin backed windows on every face and storey with EVERY shutter
    open, the authored door with iron bands. Content's "tall stone-based mill"
    is the plinth plus the model's own 16.16 m; it grows UP, and the footprint
    does not move by a millimetre, because the footprint is what keeps the
    engine's sails clear of the building by 96.5 mm.

    *** WHAT CONTENT NAMES AND THIS MESH DOES NOT CARRY, SAID HERE RATHER THAN
    *** LEFT TO BE FOUND: "a granary beside it and a cart queue". The granary
    is its OWN landmark - lm_granary, which already has a shipped t1-t3 ladder
    and which town.gd plants in this same mill district - so building one
    inside this footprint would be a second granary. The cart queue is runtime
    yard dressing (town.gd _dress) and a Prop_Wagon measures 1.95 x 4.02 m
    against a plot half-width of 2.8253. Neither is claimed here. "Full sails"
    is the engine's and is already true at every tier - including t1, where it
    should not be."""
    thin = ("Wall_UnevenBrick_Window_Thin_Round", "Window_Thin_Round1")
    openings = {('S', DOOR_BAY, 0): ("Wall_UnevenBrick_Door_Round", None),
                ('W', 0, 0): thin, ('E', 1, 0): thin,
                ('S', 1, 1): thin, ('N', 0, 1): thin,
                ('W', 0, 1): thin, ('E', 1, 1): thin,
                ('S', 0, 2): thin, ('N', 1, 2): thin,
                ('W', 1, 2): thin, ('E', 0, 2): thin}
    before = len(objs)
    W, D = nave_box(objs, W_MODS, D_MODS, 3, "Wall_UnevenBrick_Straight",
                    "Corner_Exterior_Brick", openings)
    dloc, drz = bay_loc('S', DOOR_BAY, W, D, 0.0)
    place("DoorFrame_Round_Brick", dloc, drz, objs)
    place(LEAF_MOD, dloc, drz, objs)
    front = -D / 2.0
    dress = []
    for sd, bay, st in (('W', 0, 0), ('E', 1, 0), ('W', 0, 1), ('E', 1, 1),
                        ('W', 1, 2), ('E', 0, 2)):
        sloc, _ = bay_loc(sd, bay, W, D, st * STOREY)
        dress += place("WindowShutters_Thin_Round_Open", sloc,
                       SIDE_OUT_RZ[sd], objs)
    cap = place("Roof_Tower_RoundTiles", (0.0, 0.0, 3.0 * STOREY), 0.0, objs)
    # lift the whole tower onto its plinth in ONE move, then build the stone
    # under it, so nothing is left standing on the dirt.
    shift_group(objs[before:], PLINTH_H)
    pl = plinth(objs, W, D, PLINTH_H, 3)
    iron = door_bands(objs, DOOR_X, front, z0=PLINTH_H)
    dress += signature(objs, 3)
    return {"nave_m": [W, D], "storeys": 3, "dy": FRONT_Y + D / 2.0,
            "door_x": DOOR_X, "dress": dress, "lights": [],
            "handmill": [], "leanto": [], "ring": [], "stage": [],
            "cap": cap, "sacks": [], "iron": iron, "plinth": pl,
            "ground": "cut-stone plinth", "n_leaves": 1,
            "walls": "uneven brick on brick corners, three storeys",
            "height_m": round(PLINTH_H + MODEL_TOP, 4)}


BUILDERS = {"windmill_t1": windmill_t1, "windmill_t2": windmill_t2,
            "windmill_t3": windmill_t3}

# EXACTLY which `seen` groups are legitimately empty per tier, named rather
# than waved through. A metric over zero objects must never read green.
EXPECTED_EMPTY = {
    "windmill_t1": {"stage", "cap", "sacks", "iron", "plinth", "light"},
    "windmill_t2": {"handmill", "leanto", "ring", "iron", "plinth", "light"},
    "windmill_t3": {"handmill", "leanto", "ring", "stage", "sacks", "light"},
}


# Where each tier's FRONT-MOST geometry must land, declared per tier instead
# of assumed equal. t1's board roof and t3's tower cap both land on
# lm_windmill's own -2.7135; t2's cap and stage are deliberately held shallower
# at -2.50 to keep margin on the sail plane, so a single equality gate across
# all three would be a lie that happened to pass twice.
FRONT_EDGE = {"windmill_t1": (PLOT_Y_FRONT, 0.02),
              "windmill_t2": (-2.50, 0.10),
              "windmill_t3": (PLOT_Y_FRONT, 0.02)}
# t1's board roof and t3's tower cap both land on lm_windmill's own -2.7135 and
# are gated to 20 mm. t2's cap is a 14-sided CONE with board ribs standing
# proud of its surface, so its AABB front edge is 2.5445 rather than the 2.50
# of the cone's nominal radius - a 44.5 mm artefact of ribs on a polygon, not a
# facade drift. Pass 1 gated it at 20 mm and red-flagged exactly that artefact.
# The tolerance is 100 mm, which still trips a cap widened to the plot edge
# (0.2135 m away) and is NOT the measured number: 2.5445 sits in the middle of
# the band, not on its edge. What actually protects t2 is the sail margin,
# which this leaves at 0.2655 m against lm_windmill's own 0.0965 m.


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
    hmill = meta.pop("handmill", None) or []
    frame = meta.pop("leanto", None) or []
    ring = meta.pop("ring", None) or []
    stage = meta.pop("stage", None) or []
    cap = meta.pop("cap", None) or []
    sk = meta.pop("sacks", None) or []
    iron = meta.pop("iron", None) or []
    plin = meta.pop("plinth", None) or []
    mn, mx, _ = G.world_bounds(objs)
    body_w, body_d = meta["nave_m"]
    front_line = round(-body_d / 2.0 + dy, 4)
    leaves = [o for o in objs if o.name.startswith(LEAF_MOD)]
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
            "(the front-most geometry) are the gates that can fail."),
        "dims_m": [round(mx.x - mn.x, 4), round(mx.y - mn.y, 4),
                   round(mx.z - mn.z, 4)],
        "bounds_lo": [round(v, 4) for v in mn],
        "bounds_hi": [round(v, 4) for v in mx],
        "base_dz_m": round(mn.z, 4),
        "front_edge_y_m": round(mn.y, 4),
        "n_obj": len(objs),
        "n_tri": sum(len(o.data.polygons) for o in objs if o.type == 'MESH'),
        "n_dress_obj": len(dress), "n_light_obj": len(lights),
        "n_handmill_obj": len(hmill), "n_leanto_obj": len(frame),
        "n_ring_obj": len(ring), "n_stage_obj": len(stage),
        "n_cap_obj": len(cap), "n_sacks_obj": len(sk),
        "n_iron_obj": len(iron), "n_plinth_obj": len(plin),
        "door_leaf_x": leaf_spans, "door_leaf_y": leaf_y,
        "model_top_m": MODEL_TOP,
        "top_over_model_m": round(mx.z - MODEL_TOP, 4),
    })
    # 1. THE FRONT LINE - kept, and declared tautological above.
    if abs(front_line - FRONT_Y) > 0.01:
        errs.append("%s FRONT DRIFT: street wall at y %0.4f, contract %0.2f"
                    % (key, front_line, FRONT_Y))
    # 2. THE FRONT-MOST GEOMETRY, per tier, against the declared line. t1's
    #    mono-pitch board roof is landed BY MEASUREMENT precisely so this can
    #    be a real gate on it rather than a hope about trigonometry.
    want_edge, edge_tol = FRONT_EDGE[key]
    meta["front_edge_declared_m"] = want_edge
    meta["front_edge_tol_m"] = edge_tol
    if abs(mn.y - want_edge) > edge_tol:
        errs.append("%s FRONT EDGE DRIFT: %0.4f, declared %0.4f +-%0.3f"
                    % (key, mn.y, want_edge, edge_tol))
    meta["overhang_measured_m"] = round(-body_d / 2.0 + dy - mn.y, 4)
    # 3. THE AUTHORED DOOR LEAF, INVERTED FOR t1 BY SPEC.
    if key == "windmill_t1":
        if leaves:
            errs.append("%s SPEC BREACH: %d door leaf(s) on a HAND MILL - "
                        "content's t1 is two stones under a lean-to and has no "
                        "walls to hang a door in" % (key, len(leaves)))
    else:
        if not leaves:
            errs.append("%s RED ON EMPTY: no %s leaf placed at all"
                        % (key, LEAF_MOD))
        else:
            hit = [s for s in leaf_spans
                   if abs(s[0] - LEAF_X[0]) <= 0.05
                   and abs(s[1] - LEAF_X[1]) <= 0.05]
            if not hit:
                errs.append("%s AUTHORED DOOR LEAF MISSING IN X: leaves at %s, "
                            "lm_windmill's own %0.4f..%0.4f"
                            % (key, leaf_spans, LEAF_X[0], LEAF_X[1]))
            # 3b. *** THE GATE THAT ACTUALLY PINS THE FACADE. *** A leaf at the
            #     right x on the wrong wall passes 3 and fails here.
            hity = [s for s in leaf_y
                    if abs(s[0] - LEAF_Y[0]) <= 0.05
                    and abs(s[1] - LEAF_Y[1]) <= 0.05]
            if not hity:
                errs.append("%s AUTHORED DOOR LEAF MISSING IN Y: leaves at %s, "
                            "lm_windmill's own %0.4f..%0.4f - the door is on "
                            "the wrong plane, so the facade has MOVED"
                            % (key, leaf_y, LEAF_Y[0], LEAF_Y[1]))
    if len(leaves) != meta["n_leaves"]:
        errs.append("%s LEAF COUNT: %d placed, %d declared"
                    % (key, len(leaves), meta["n_leaves"]))
    # 4. THE GROUND. 0.012: the MegaKit's own modules dip ~7 mm below origin.
    if abs(meta["base_dz_m"]) > 0.012:
        errs.append("%s PIVOT DRIFT: base z %0.4f not on the ground"
                    % (key, meta["base_dz_m"]))
    # 5. THE PLOT - lm_windmill's own box on BOTH horizontal axes, no
    #    exemptions. This is ALSO what keeps the engine's sails off the
    #    building: the sails sweep the plane y -3.03..-2.81 and this box stops
    #    at -2.7135, so respecting the plot clears them by 96.5 mm. An
    #    exemption here would silently remove that protection, which is why
    #    sail_gate() measures the margin per vertex as well.
    if mn.x < -PLOT_X - 0.01 or mx.x > PLOT_X + 0.01:
        errs.append("%s EXCEEDS PLOT IN X: %0.4f..%0.4f, lm_windmill's own "
                    "+-%0.4f" % (key, mn.x, mx.x, PLOT_X))
    if mn.y < PLOT_Y_FRONT - 0.02 or mx.y > PLOT_Y_BACK + 0.02:
        errs.append("%s EXCEEDS PLOT IN Y: %0.4f..%0.4f, lm_windmill's own "
                    "%0.4f..%0.4f - and the front half of this box is what "
                    "keeps the engine's turning sails off the building"
                    % (key, mn.y, mx.y, PLOT_Y_FRONT, PLOT_Y_BACK))
    if not dress:
        errs.append("%s RED ON EMPTY: builder returned no dressing group" % key)
    # 6. THE WEAR, GATED AS SPEC RATHER THAN TRUSTED TO THE BUILDERS, off
    #    content's own nouns tier by tier.
    if key == "windmill_t1":
        if not hmill:
            errs.append("%s RED ON EMPTY: no hand mill - content's t1 is 'two "
                        "stones'" % key)
        if not ring:
            errs.append("%s RED ON EMPTY: no trodden circle - content's t1 is "
                        "'a mule walking the circle'" % key)
        if not frame:
            errs.append("%s RED ON EMPTY: no lean-to - content's t1 is 'a hand "
                        "mill under a lean-to'" % key)
        if stage or cap or sk or iron or plin:
            errs.append("%s SPEC BREACH: t1 has a stage/cap/sacks/iron/plinth "
                        "- it is two stones under an open shed" % key)
        if meta["storeys"] != 0:
            errs.append("%s SPEC BREACH: t1 has walled storeys - content's t1 "
                        "is not a tower" % key)
    if key == "windmill_t2":
        if not stage:
            errs.append("%s RED ON EMPTY: no reefing stage - it is the piece "
                        "that reads WINDMILL rather than TOWER" % key)
        if not cap:
            errs.append("%s RED ON EMPTY: no cap - content's t2 is 'a timber "
                        "windmill'" % key)
        if not sk:
            errs.append("%s RED ON EMPTY: no sacks - content's t2 is 'sacks "
                        "stacked at the door'" % key)
        if plin or frame or ring or hmill:
            errs.append("%s SPEC BREACH: t2 carries a plinth, a lean-to, a "
                        "ring or a hand mill" % key)
        if meta["storeys"] != 3:
            errs.append("%s SPEC BREACH: t2 is not three storeys - it must "
                        "carry the engine's hub at %0.2f m" % (key, HUB_Z))
        # *** THE SACKS MUST BE BEHIND THE SAIL PLANE, AND THIS IS THE GATE
        #     THAT PROVES IT RATHER THAN THE COMMENT IN sacks(). ***
        smn, _smx, _ = G.world_bounds(sk)
        meta["sacks_front_y_m"] = round(float(smn.y), 4)
        if float(smn.y) < SAIL_Y_LO:
            errs.append("%s SACKS IN THE SAIL PLANE: front-most sack at y "
                        "%0.4f, the sails sweep %0.4f..%0.4f and reach down to "
                        "z %0.2f" % (key, smn.y, SAIL_Y_LO, SAIL_Y_HI,
                                     HUB_Z - SAIL_R))
    if key == "windmill_t3":
        if not plin:
            errs.append("%s RED ON EMPTY: no plinth - content's t3 is 'a tall "
                        "stone-based mill'" % key)
        if not cap:
            errs.append("%s RED ON EMPTY: no tower cap" % key)
        if stage or sk:
            errs.append("%s SPEC BREACH: t3 carries t2's stage or sacks" % key)
        if meta["storeys"] != 3:
            errs.append("%s SPEC BREACH: t3 is not three storeys" % key)
        # t3 must land on lm_windmill's own height PLUS its plinth, which is
        # the whole claim of "it grows UP and the footprint does not move".
        want_top = PLINTH_H + MODEL_TOP
        if abs(mx.z - want_top) > 0.05:
            errs.append("%s TOP DRIFT: %0.4f m, lm_windmill's own %0.4f plus "
                        "its %0.2f m plinth = %0.4f"
                        % (key, mx.z, MODEL_TOP, PLINTH_H, want_top))
    # 7. NO LIGHT ON ANY TIER. The watermill's t3 was lit because its own crier
    #    says "grinds day and night". The windmill's criers say nothing about
    #    night work at any tier, and a mill full of flour dust is the last place
    #    to hang an open flame - so the gate here is the granary's, not the
    #    watermill's, and it is asserted rather than left to the builders.
    if lights:
        errs.append("%s SPEC BREACH: %d light objects - no windmill tier is "
                    "given night work by content, and flour dust and open "
                    "flame do not mix" % (key, len(lights)))
    # 8. *** THE TWO GATES THIS FAMILY CANNOT SHIP WITHOUT. ***
    sail_gate(objs, key, errs, meta)
    hub_support_gate(objs, key, errs, meta)
    return (objs, meta, dress, hmill, frame, ring, stage, cap, sk, iron,
            plin, lights)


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
    root = os.path.join(a.repo, "renders", "art", "town", "windmill")
    glbdir = os.path.join(a.repo, "assets", "buildings")
    os.makedirs(root, exist_ok=True)
    rep = {"when_ct": "28 Nov 2026 23:3x-00:xx CST", "tiers": {}, "errors": [],
           "px": a.px, "growth": "monotonic",
           "why_monotonic": (
               "every step grows in BOTH height and richness: two stones under "
               "a roofed mule walk at 4.44 m -> a three-storey timber tower "
               "with a reefing stage and a boarded cap at 11.69 m -> the same "
               "tower in stone under the pack's tiled tower cap on a 0.95 m "
               "cut-stone plinth at 17.11 m. Unlike the well, whose t3 fountain is "
               "legitimately shorter, there is no reason to hand this sheet the "
               "looser 'free' rule."),
           "the_sails_are_not_in_the_mesh": {
               "where_they_are": (
                   "town.gd:1984-2041 builds them in GDScript after instancing "
                   "the glb, for the key lm_windmill only: a hub at p + f*2.55 "
                   "and ground + 8.2 m, four arms on rotation.z = i*PI/2, each "
                   "with a 0.22x7.2x0.18 BoxMesh spar at local (0,3.6,0.35), a "
                   "1.4x5.0x0.03 cloth at (0.8,4.4,0.40), six 1.7x0.08x0.08 "
                   "lattice bars and a 0.08x5.2x0.08 rail, plus a 0.35 r x 0.9 "
                   "CylinderMesh hub cap, spinning at 0.45 rad/s in _spinners."),
               "why_no_tier_meshes_them": (
                   "they are built from the PLOT and the GROUND, not from the "
                   "mesh. Sails in the mesh would be a second set inside the "
                   "engine's. The mesh is the mill TOWER."),
               "the_defect_this_exposes": (
                   "*** THE HUB HEIGHT IS A HARD 8.2 m AT EVERY TIER. *** "
                   "Content's t1 is 'a hand mill under a lean-to, a mule "
                   "walking the circle' - a 2.95 m shed and NOT A WINDMILL. So "
                   "at tier 1 the engine hangs four 7.2 m sails in the sky, "
                   "attached to nothing, 5.25 m above the lean-to's ridge. It "
                   "is RENDERED in _engine_sails.png and on the sheet rather "
                   "than merely asserted. The fix is a town.gd change - gate "
                   "the sail build on the tier - and town.gd is the GAME BUILD "
                   "lane's file. Named in the summary; NOT claimed here."),
               "and_the_margin_is_96_5_mm": (
                   "the swept disc lies in the plane y -3.03..-2.81 (Godot z "
                   "+2.81..+3.03) and lm_windmill's own plot box stops at "
                   "-2.7135, so a tier that respects the plot clears the sails "
                   "by 0.0965 m and no more. The plot gate is therefore also "
                   "the sail gate TODAY - but it is an AABB gate, and a tier "
                   "granted a plot exemption later would lose the protection "
                   "silently. Hence sail_gate(), which tests every evaluated "
                   "vertex and reports the measured margin."),
               "why_town_gd_skips_this_landmarks_banners": (
                   "town.gd:1917 reads `if key != \"lm_windmill\":` before "
                   "planting the flanking banners. The reason is the same "
                   "disc: a banner in the forecourt stands in it. This file "
                   "puts nothing in front of the tower either, which is why "
                   "content's t2 sacks are placed INSIDE the plane at y "
                   ">= -2.30 and gated there.")},
           "contract": {"front_line_y_m": FRONT_Y, "door_x_m": DOOR_X,
                        "door_bay_index": DOOR_BAY,
                        "leaf_module": "Door_8_Round (NOT Door_4_Round)",
                        "authored_leaf_x_m": list(LEAF_X),
                        "authored_leaf_y_m": list(LEAF_Y),
                        "plot_x_half": PLOT_X,
                        "plot_y": [PLOT_Y_FRONT, PLOT_Y_BACK],
                        "overhang_m": GABLE_OVERHANG,
                        "model_top_m": MODEL_TOP,
                        "model_wall_top_m": round(MODEL_WALL_TOP, 4),
                        "model_roof_base_m": MODEL_ROOF_BASE,
                        "body_m": [W_MODS * GRID, D_MODS * GRID],
                        "storey_m": STOREY,
                        "town_gd_declared_depth_m": 6.0,
                        "why_door_x_is_minus_one": (
                            "lm_windmill's Wall_UnevenBrick_Door_Round.014 "
                            "spans x -2.000..0.000, bay centre -1.0 - NOT the "
                            "watermill's 0.0. On W_MODS 2 that is bay index 0."),
                        "why_the_depth_is_less_load_bearing_here": (
                            "town.gd HOUSES['lm_windmill'].depth = 6.0 is "
                            "generous padding over the 4.19 m skin-to-skin "
                            "body and feeds only the forecourt and the prop "
                            "exclusion radius. The sail hub does NOT read it - "
                            "it is a hard f*2.55 - so unlike the watermill, "
                            "where depth placed the wheel, the number that "
                            "must not move here is the STREET FACE."),
                        "why_t2_is_held_at_2_50": (
                            "t2's reefing stage and boarded cap are the two "
                            "pieces most likely to be widened later for looks. "
                            "Held at 2.50 they keep 0.31 m on the sail plane "
                            "instead of lm_windmill's own 0.0965 m."),
                        "why_t3_grows_up": (
                            "content's t3 is 'a tall stone-based mill', and the "
                            "footprint is what keeps the engine's sails off the "
                            "building. t3 lands at 17.11 m against "
                            "lm_windmill's own 16.1578 - the 0.95 m difference "
                            "is exactly its plinth, so the tower itself is the "
                            "model's own three-storey height.")},
           "see_through_cap": SEE_THROUGH_CAP,
           "see_through_cap_note": (
               "t1's 0.56 is LOOSE ON PURPOSE and is therefore a WEAK gate: an "
               "open-sided lean-to over a stone is mostly holes, which is "
               "content's own t1. What carries t1 is the `seen` moved-pixel "
               "tests on the hand mill, the ring and the frame, and the "
               "open-front band - not solidity."),
           "the_timber_of_t2_is_authored_and_here_is_why": (
               "the MegaKit's 176 modules carry exactly TWO wall families, "
               "Wall_Plaster_* and Wall_UnevenBrick_*. There is no timber or "
               "plank wall module at all. Its one wood-faced wall, "
               "Wall_Plaster_WoodGrid, is one of the UNBACKED LATTICE openings "
               "docs/art/TOWN_OPENING_LIST.md tracks (hole 0.2157-0.3153), so "
               "cladding t2 in it would ship the defect this lane is holding "
               "open. t2's timber is therefore procedural - board skirt, four "
               "corner posts, railed reefing stage, boarded cap - over the "
               "pack's uneven brick on Corner_Exterior_Wood. Procedural, "
               "therefore original."),
           "not_meshed_on_purpose": [
               "THE SAILS, at every tier - the engine builds them. See "
               "the_sails_are_not_in_the_mesh above. This is the big one, and "
               "at t1 the engine is WRONG.",
               "THE MULE of content's t1. A mule is a creature, creatures are "
               "bestiary work, and town.gd already dresses landmarks with "
               "runtime animals via _dress(). A mule frozen into a building "
               "glb would be a second mule the moment the engine placed one - "
               "the watermill's wheel fault in a different coat. What IS meshed "
               "is the evidence of the mule: the trodden circle, which is the "
               "half a viewer reads from the street.",
               "THE GRANARY of content's t3 ('a granary beside it'). The "
               "granary is its OWN landmark, lm_granary, which already has a "
               "shipped t1-t3 ladder and which town.gd plants in this same "
               "mill district (LANDMARKS['mill'] = [lm_windmill, lm_granary]). "
               "One inside this footprint would be a second granary.",
               "THE CART QUEUE of content's t3. granarygen measured Prop_Wagon "
               "at 1.95 x 4.02 m against a plot half-width of 2.8253, and the "
               "forecourt is the one place nothing may stand because the sails "
               "sweep it. Runtime yard dressing, not mesh.",
               "the millstones INSIDE the t2/t3 tower - interior, and this is "
               "an exterior ladder. The t1 stones ARE meshed because content's "
               "t1 has no walls and the street sees straight in."]}

    for key in keys:
        G.purge()
        H._PROTO.clear()
        scene, eng = T.scene_setup(a.resx, a.resy)
        (objs, meta, dress, hmill, frame, ring, stage, cap, sk, iron,
         plin, lights) = build(key, a.px, rep["errors"])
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

        # ---- the "is it actually visible" gates. `seen` renders with and
        # without through ONE camera and counts the pixels that MOVED, so the
        # renderer does the occlusion. Each is asked on the view the piece
        # faces: the hand mill and the lean-to are open to the street and are
        # asked dead front; the mule ring is a FLAT thing on the ground and is
        # asked from a high three-quarter, because asked dead front at 10
        # degrees it is a few pixels of edge and would red a correct build; the
        # stage and the cap are asked front; the sacks sit in the door bay and
        # are asked front; the plinth is a course along the wall, edge-on from
        # the front, so it is asked side-on at low elevation.
        hero_h = {k: vrep[k]["hero_h_px"] for k in vrep}
        for tag, grp, floor, hfrac, view, az0, el0 in (
                ("handmill", hmill, HANDMILL_FLOOR, HANDMILL_FLOOR_H_FRAC,
                 "front", 0.0, 10.0),
                ("leanto", frame, LEANTO_FLOOR, LEANTO_FLOOR_H_FRAC,
                 "front", 0.0, 10.0),
                ("ring", ring, RING_FLOOR, RING_FLOOR_H_FRAC,
                 "three_quarter", 38.0, 42.0),
                ("stage", stage, STAGE_FLOOR, STAGE_FLOOR_H_FRAC,
                 "front", 0.0, 10.0),
                ("cap", cap, CAP_FLOOR, CAP_FLOOR_H_FRAC,
                 "front", 0.0, 10.0),
                ("sacks", sk, SACKS_FLOOR, SACKS_FLOOR_H_FRAC,
                 "front", 0.0, 10.0),
                ("iron", iron, IRON_FLOOR, IRON_FLOOR_H_FRAC,
                 "front", 0.0, 10.0),
                ("light", lights, 1, 0.0, "front", 0.0, 10.0),
                ("plinth", plin, PLINTH_FLOOR, PLINTH_FLOOR_H_FRAC,
                 "side", 90.0, 6.0),
                ("dress", dress, DRESS_FLOOR, DRESS_FLOOR_H_FRAC[key],
                 "three_quarter", 38.0, 14.0)):
            hfloor = max(6, int(hfrac * hero_h.get(view, 0)))
            T.aim_cam(cam, cam_d, pts, center, radius, az0, el0, a.resx, a.resy)
            s = seen(scene, grp, os.path.join(outd, "_%s_w.png" % tag),
                     os.path.join(outd, "_%s_n.png" % tag))
            s["hero_h_px"] = hero_h.get(view, 0)
            s["h_floor_derived"] = hfloor
            s["asked_from"] = view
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

        # ---- CAN YOU SEE INTO THE LEAN-TO? t1's whole claim is that there are
        # NO WALLS and two stones under it. A board roof dropped to the ground,
        # or a hand mill walled in, would pass every size gate above and show
        # no opening at all.
        if key == "windmill_t1":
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
        capv = SEE_THROUGH_CAP[key]
        meta["see_through_cap"] = capv
        if sol["red_on_empty"]:
            rep["errors"].append("%s SOLIDITY RED ON EMPTY: silhouette %d px"
                                 % (key, sol["silhouette_px"]))
        elif sol["hole_frac"] > capv:
            rep["errors"].append(
                "%s SEE-THROUGH: %0.1f%% of the front silhouette box is holes, "
                "cap %0.0f%%" % (key, sol["hole_frac"] * 100.0, capv * 100.0))

        # ---- *** THE ENGINE'S OWN SAILS, DRAWN. *** Mr. E's rule 3: do not
        # ask a question a picture would answer. The sail hub is a hard 8.2 m
        # at every tier, so this render answers "does this tier carry them?"
        # by showing them. The proxy is built AFTER the glb export and is
        # DELETED afterwards, so nothing here can reach a committed file.
        proxy = engine_sail_proxy(0.0)
        bpy.context.view_layer.update()
        pm, pM, ppts = G.world_bounds(objs + hero + [gnd] + proxy)
        pc = (pm + pM) / 2.0
        pr = max(1.0, (pM - pm).length / 2.0)
        T.aim_cam(cam, cam_d, ppts, pc, pr, 0.0, 10.0, a.resx, a.resy)
        ps = os.path.join(outd, "_engine_sails.png")
        scene.render.filepath = ps
        bpy.ops.render.render(write_still=True)
        # how far does the lowest sail tip sit above this tier's own top?
        smn, _sx, _ = G.world_bounds(proxy)
        gap = round(float(mx.z - smn.z), 4)
        meta["engine_sails_render"] = {
            "path": os.path.relpath(ps, a.repo).replace("\\", "/"),
            "opaque_px": T.alpha_px(ps),
            "tier_top_z_m": round(float(mx.z), 4),
            "tier_top_minus_sail_tip_m": gap,
            # *** THE FIRST VERSION OF THIS STRING WAS TRUE AND MISLEADING,
            # *** AND IT CONTRADICTED THE SHEET IT SHIPPED BESIDE. *** It
            # compared the lowest SAIL TIP to the tier's top and so reported
            # "the sails overlap the tier" for t1 - correct about the blades,
            # which sweep down to 0.95 m past a 4.52 m shelter, and silent
            # about the only thing that matters: the HUB sits at 8.2 m with
            # 4.035 m of air under it. The blades overlapping is not the
            # sails being carried. Report the hub.
            "lowest_sail_tip_z_m": round(float(smn.z), 4),
            "hub_z_m": HUB_Z,
            "hub_air_under_it_m": round(max(0.0, HUB_Z - float(mx.z)), 4),
            "reads_as": (
                "the tower carries the hub: wall reaches %0.2f m against a "
                "hub at %0.2f m" % (mx.z, HUB_Z) if float(mx.z) >= HUB_Z else
                "*** THE SAILS FLOAT: the hub sits at %0.2f m and this tier "
                "tops out at %0.2f m, so there is %0.2f m of air under it. "
                "The blades do sweep past the tier - they reach down to "
                "%0.2f m - but nothing holds them. ***"
                % (HUB_Z, mx.z, HUB_Z - float(mx.z), float(smn.z))),
            "proxy_note": ("built from town.gd's constants for RENDERING ONLY "
                           "- after the glb export, deleted before the next "
                           "tier, never in any committed file."),
        }
        if T.alpha_px(ps) == 0:
            rep["errors"].append("%s ENGINE SAIL RENDER BLANK" % key)
        for o in proxy:
            bpy.data.objects.remove(o, do_unlink=True)
        bpy.context.view_layer.update()

        meta["views"] = vrep
        rep["tiers"][key] = meta

    # ------------------------------------- THE SHEET: three tiers, ONE camera
    if len(keys) == len(ORDER):
        G.purge()
        H._PROTO.clear()
        RX, RY = 1860, 980
        scene, eng = T.scene_setup(RX, RY)
        placed, spans, x = {}, [], 0.0
        prox = []
        for key in ORDER:
            objs = build(key, a.px, rep["errors"])[0]
            mn, mx, _ = G.world_bounds(objs)
            dx = x - mn.x
            for o in objs:
                o.location = (o.location.x + dx,
                              o.location.y - (mn.y + mx.y) / 2.0,
                              o.location.z - mn.z)
            bpy.context.view_layer.update()
            # *** THE ENGINE'S SAILS ON EVERY TIER OF THE SHEET. *** This is
            # the picture the whole item turns on: the same hub height against
            # three different mills, so t1's floating sails are visible beside
            # the two tiers that carry them correctly.
            pr0 = engine_sail_proxy(0.0)
            for o in pr0:
                o.location = (o.location.x + dx + (mx.x - mn.x) / 2.0,
                              o.location.y - (mn.y + mx.y) / 2.0,
                              o.location.z)
            bpy.context.view_layer.update()
            # built HIDDEN. *** THE PROXIES MUST NOT FRAME THE GATED SHEET.
            # *** Each one spans +-7.25 m about its tier's centre and reaches
            # z 15.45, so including them in the camera fit pushed the ladder
            # sheet out until t1 measured 0.095 of sheet height against the
            # 0.16 floor - the gate firing on a framing fault I had introduced,
            # not on a small tier. The ladder sheet is framed on the BUILDINGS;
            # the sails get a sheet of their own below, which is a better
            # picture anyway because a 14.5 m disc would otherwise swamp the
            # 2.95 m tier the fault is about.
            for o in pr0:
                o.hide_render = True
            prox.extend(pr0)
            w = mx.x - mn.x
            placed[key] = objs
            spans.append((key, x, x + w))
            x += w + 4.2
        hero, _ = T.add_hero(dx=x + 0.9)
        bpy.context.view_layer.update()
        hmn, hmx, _ = G.world_bounds(hero)
        total = hmx.x
        gnd = T.ground_plane(total + 4.0, 18.0, cx=total / 2.0)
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

        # the proxies are already hidden; the ladder is measured on the
        # buildings alone, and so is the sheet it is measured from.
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
        # CAPTIONS ARE LENGTH-CHECKED: at scale 2 a glyph is 12 px wide, and
        # the chapel spent two passes blaming its camera for a 160-char line.
        HEADER = [
            "BELLMIRE - THE WINDMILL, TIER 1 TO 3. EXTERIOR ONLY. ONE PIVOT, ONE CAMERA, ONE ORTHO SCALE.",
            "HERO = KAYKIT KNIGHT, IDLE FRAME 1, 2.453 M TO THE HELMET. PACK STOREY 3.1227 M.",
            "STREET WALL FIXED AT Y -2.0 ON ALL THREE - LM_WINDMILL'S OWN LINE. THE DOOR NEVER MOVES.",
            "AUTHORED LEAF DOOR_8_ROUND X -1.0632..0.0884, Y -2.0918..-1.8923 - BOTH AXES GATED.",
            "WEAR: TWO STONES AND A MULE -> A TIMBER TOWER AND A STAGE -> CUT STONE AND A TILED CAP.",
            "T1 HAS NO WALLS, NO DOOR AND NO TOWER BY SPEC - CONTENT'S T1 IS A HAND MILL, NOT A MILL.",
            "NO SAILS IN ANY OF THESE MESHES - TOWN.GD BUILDS THEM. SEE _ENGINE_SAILS_SHEET.PNG.",
            "THE SWEPT DISC CLEARS LM_WINDMILL'S OWN PLOT BY 96.5 MM. EVERY TIER IS GATED PER VERTEX.",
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
            rep["errors"].append("SHEET BORDER %d - clipped"
                                 % T.border_px(sheet))
        if not lab:
            rep["errors"].append("RED ON EMPTY: zero labels measured")
        for k, v in lab.items():
            if v == 0:
                rep["errors"].append("LABEL EMPTY: %s" % k)
        rep["errors"].extend(T.ladder_gate(
            sil, list(ORDER),
            {k: (v.get("dims_m") or [0, 0, 0])[2]
             for k, v in rep["tiers"].items()},
            RY, growth="monotonic"))
        rep["sheet"] = {"path": os.path.relpath(sheet, a.repo).replace("\\", "/"),
                        "opaque_px": sheet_px, "subject_moved_px": sheet_moved,
                        "border_alpha_px": T.border_px(sheet), "label_px": lab,
                        "silhouette": sil,
                        "engine_sails_drawn": True,
                        "silhouette_note": (
                            "the ladder silhouettes are measured with the sail "
                            "proxies HIDDEN - otherwise all three would include "
                            "the same 14.5 m disc and the ladder would read "
                            "flat. The visible sheet shows them."),
                        "spans": [[s2[0], round(s2[1], 3), round(s2[2], 3)]
                                  for s2 in spans]}
        rep["engine"] = eng

        # ------------------- THE SAIL SHEET. Mr. E's rule 3: do not ask a
        # question a picture would answer. One camera, the same three tiers,
        # and town.gd's OWN sails drawn at its OWN hard-wired ground + 8.2 m
        # on each of them. t2 and t3 carry the hub on their third storey; t1
        # is a 2.95 m hand mill and the sails hang in the sky over it. Nothing
        # here is exported - the proxies are render-only and the tier glbs were
        # written before any of them existed.
        for o in prox:
            o.hide_render = False
        bpy.context.view_layer.update()
        pm2, pM2, ppts2 = G.world_bounds(subj + hero + [gnd] + prox)
        pc2 = (pm2 + pM2) / 2.0
        pr2 = max(1.0, (pM2 - pm2).length / 2.0)
        T.aim_cam(cam, cam_d, ppts2, pc2, pr2, 24.0, 11.0, RX, RY, pad=1.08)
        ssheet = os.path.join(root, "_engine_sails_sheet.png")
        scene.render.filepath = ssheet
        bpy.ops.render.render(write_still=True)
        sbuf = G.read_png(ssheet)
        SHEAD = [
            "BELLMIRE - THE WINDMILL, AND THE SAILS TOWN.GD BUILDS. THE PALE SAILS ARE NOT IN ANY MESH.",
            "TOWN.GD:1984-2041 MOUNTS THE HUB AT GROUND + 8.2 M FOR KEY LM_WINDMILL, AT EVERY TIER,",
            "WITH NO REFERENCE TO THE TIER AT ALL. DRAWN HERE FROM ITS OWN CONSTANTS, NOT REDESIGNED.",
            "T2 AND T3 CARRY IT ON THE THIRD STOREY, WHICH IS WHY BOTH ARE THREE STOREYS AND NOT TWO.",
            "*** T1 IS A HAND MILL - TWO STONES AND A ROOFED MULE WALK. IT CARRIES NOTHING AT ALL.",
            "*** SO AT TIER 1 THE SAILS HANG IN THE SKY, ATTACHED TO NOTHING. THAT IS THE DEFECT.",
            "FIX: GATE THE SAIL BUILD ON TIER IN TOWN.GD. THAT IS THE GAME BUILD LANE'S FILE, NOT MINE.",
            "I DID NOT REACH FOR IT. THE NUMBERS ARE IN _REPORT.JSON UNDER hub_supported, PER TIER.",
        ]
        for _i, _t in enumerate(SHEAD):
            G.draw_text(sbuf, _t, 14, 12 + _i * 22, scale=2)
        G.write_png(ssheet, sbuf)
        sover = [t for t in SHEAD if 14 + 12 * len(t) > RX]
        if sover:
            rep["errors"].append("SAIL SHEET CAPTION RUNS OFF: %d chars, %d fit"
                                 % (max(len(t) for t in sover), (RX - 14) // 12))
        spx = T.alpha_px(ssheet)
        if spx == 0:
            rep["errors"].append("SAIL SHEET BLANK")
        if T.border_px(ssheet) > 0:
            rep["errors"].append("SAIL SHEET BORDER %d - clipped"
                                 % T.border_px(ssheet))
        # RED ON EMPTY: a sheet about the sails with no sails on it would look
        # perfectly fine and prove nothing. Measure that they are actually there.
        for o in subj:
            o.hide_render = True
        for o in hero:
            o.hide_render = True
        gnd.hide_render = True
        pon = os.path.join(root, "_sailonly.png")
        scene.render.filepath = pon
        bpy.ops.render.render(write_still=True)
        sail_only = T.alpha_px(pon)
        for o in subj:
            o.hide_render = False
        for o in hero:
            o.hide_render = False
        gnd.hide_render = False
        try:
            os.remove(pon)
        except Exception:
            pass
        if sail_only < 3000:
            rep["errors"].append(
                "SAIL SHEET RED ON EMPTY: the sail proxies cover only %d px - "
                "a sheet whose whole subject is the sails must show them"
                % sail_only)
        rep["sail_sheet"] = {
            "path": os.path.relpath(ssheet, a.repo).replace(chr(92), "/"),
            "opaque_px": spx, "sail_proxy_px": sail_only,
            "border_alpha_px": T.border_px(ssheet),
            "hub_supported_by_tier": {
                k: (v.get("hub_supported") or {}) for k, v in rep["tiers"].items()},
            "note": ("render-only proxies built from town.gd's constants. No "
                     "committed glb contains a sail; the tier exports happen "
                     "before any proxy is built."),
        }

    rep["verdict"] = "GREEN" if not rep["errors"] else "RED"
    with open(os.path.join(root, "_report.json"), "w") as f:
        json.dump(rep, f, indent=1)
    print("WINDMILLGEN " + json.dumps(
        {"verdict": rep["verdict"], "errors": rep["errors"],
         "tiers": {k: [v.get("dims_m"), v.get("n_tri"), v.get("glb_mb"),
                       (v.get("hub_supported") or {}).get("supported"),
                       (v.get("sail_gate") or {}).get("nearest_approach_m")]
                   for k, v in rep["tiers"].items()}}))


if __name__ == "__main__":
    main()
