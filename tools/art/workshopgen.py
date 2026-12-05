"""workshopgen - THE WORKSHOP / SMITHY, TIERS 1 TO 3. EXTERIOR ONLY.

  blender -b -noaudio -P tools/art/workshopgen.py -- --repo <repo> [--px 1024]
                                                     [--only workshop_t1] [--noglb]

29 Nov 2026, 00:3x-01:xx CST. Art lane. The row (plan, TAKE THIS NEXT, ART,
the 23:58 block): "PUSH YOUR LOCAL COMMIT FIRST, THEN THE NEXT TOWN TIER
LADDER. ... Then take the next building on the progression list, same recipe
that has now worked four times."

WHAT I CHECKED FOR FIRST, MEASURED OFF THE TREE AND NOT REMEMBERED
------------------------------------------------------------------
1. THE PUSH HALF OF MY ROW WAS ALREADY DONE WHEN I READ IT, AND I PROVED THAT
   RATHER THAN RE-DOING IT. The row says my worktree is at `4d75fad2` and
   `origin/art` at `122b8799`, DIVERGED. Measured at 00:36 CT:
   `HEAD == origin/art == 73f86403`, `rev-list --left-right --count
   HEAD...origin/art` = `0 0`, and `merge-base --is-ancestor 4d75fad2 HEAD`
   returns 0 - so the watermill IS an ancestor and nothing is stranded. The
   23:34 seat merged and pushed at 00:13 (`4c01bec4`, the windmill ladder) and
   00:18 (`73f86403`, its three `.import` siblings). The row was TRUE when it
   was written and FALSE by 00:18; it is not re-executed here.
2. WHICH LADDER IS ACTUALLY MISSING, counted off the tree and not off this
   file's memory. `assets/buildings/` holds `town_{barracks,chapel,granary,
   hall,inn,market,sawmill,watermill,well,windmill}_t*.glb` - TEN ladders.
   `town.gd`'s landmark set is `lm_{barracks,chapel,granary,hall,sawmill,
   watermill,windmill,workshop}` plus `lm_door`. So `lm_workshop` is the ONE
   landmark with no tier ladder, and watermillgen's own header named the
   remaining families as "watermill, windmill, workshop, market_hall" - the
   first two have since shipped. `town_market_t1..t4` exist, so market_hall is
   served. THE WORKSHOP IS THE GAP. No part of it is rebuilt here.
3. EVERY NUMBER BELOW IS lm_workshop's OWN, read off
   `renders/art/town/_glbprobe_all_buildings.json`, not inherited.

*** FINDING ONE: THE ENGINE HANGS A BANNER ON THIS BUILDING AND TIER 1 HAD
*** NOWHERE TO HANG IT. THIS IS THE WATERMILL-WHEEL LESSON IN REVERSE. ***
`town.gd:2041-2047`, the `"lm_workshop"` dressing arm, ends with
  `_livery_banner(front + side * 2.4 + f * 0.25, yaw, lv, g + 4.8)`
and `_livery_banner` puts a 1.1 x 2.6 m cloth with its TOP at `top_y` and a
trim bar AT `top_y`, where `top_y = ground + 4.8`. So the engine hangs a
livery banner whose cloth spans y 2.2..4.8, at 2.4 m to one side of the front
face centre, 0.25 m PROUD of that face - at EVERY tier, including a tier-1
smith's shed that content describes as a lean-to. A 3.8 m shed leaves that
banner and its iron trim bar FLOATING 1 m above the roof with nothing behind
it. The watermill taught that the engine builds things the mesh must not; this
landmark teaches the converse - THE ENGINE HANGS THINGS THE MESH MUST SUPPORT.
  MY ANSWER, AND IT IS ART-SIDE AND NEEDS NO .gd CHANGE: every tier carries a
  SIGN GANTRY - a timber post at BOTH x -2.4 and x +2.4, 0.3 m proud of the
  front face, rising to 4.95 m with a cross-arm at 4.80 - so whichever way
  `side` points the banner has a post and a bar to hang from. `side`'s SIGN IS
  NOT KNOWABLE from the art side (it is `yaw`-derived per plot), which is
  exactly why both are built rather than one. GATED: `banner_support` reds if
  no geometry reaches 4.80 m within 0.35 m of x +-2.4 on any tier.
  It is also content's own t2 noun - "a sign over each door" - so the gantry
  is not a fixture invented for the engine's convenience.

*** FINDING TWO: THE WOOD PILE AND THE WORKBENCH ARE THE ENGINE'S, SO NO TIER
*** AUTHORS THEM. *** The same arm yards `Workbench`, `Workbench_Drawers`,
`Crate_Wooden` and `Barrel` at `front + f * 3.2` (i.e. 3.2 m FORWARD of the
front face, outside this plot's -7.0151 roof edge - measured, no collision),
and calls `_timber_stack(p + side * (_width_of(key) * 0.5 + 2.6))`, which with
`_width_of("lm_workshop") = 9.952` stands at x +-7.576, well clear of this
plot's +-4.976. CONTENT'S t2 ASKS FOR "a stacked wood pile" AND THE ENGINE
ALREADY BUILDS IT. Authoring one would put a second pile inside the footprint.
Not claimed, not built, said once here and once in the summary.

*** FINDING THREE: Gr.place_roof CANNOT LAND THIS FAMILY'S ROOF. ***
`granarygen.place_roof` targets `body_front_y - GABLE_OVERHANG` with
GABLE_OVERHANG hard-coded to **0.854**, lm_granary's own figure. lm_workshop's
`Roof_RoundTiles_8x12` has a front overhang of **1.0151** (roof front edge
+7.0151 against a body front wall at +6.0). Calling Gr's lander here would
have pulled the whole roof 161 mm toward the street and shipped it as a silent
facade drift that gate 2 would then have blamed on the body. So this file
carries its OWN `place_roof` taking the overhang as an ARGUMENT. Caught by
reading the helper, before the first render; recorded rather than quietly
fixed, because the next family in this series will hit it too.

CONTENT'S WORDS (data/lore_lines.json town_buildings.landmarks.workshop, read
off origin/main) - BUILT TO, VERBATIM:
  t1 "The Smith's Shed"        see:   "A lean-to forge, an anvil on a stump,
                                       a glowing coal bed."
                               crier: "A forge in a shed, and a smith who has
                                       opinions about it."
  t2 "Craft Row"               see:   "Several workshops trailing smoke, a sign
                                       over each door, a stacked wood pile."
                               crier: "Craft Row is raised. The smiths and
                                       masons have a roof each."
  t3 "The Guildhall of Crafts" see:   "A big stone workshop hall, chimneys, a
                                       shopfront with wares hung out, a covered
                                       yard."
                               crier: "The crafts have a hall. The marks on the
                                       walls are theirs, and the marks are good."
SO THE WEAR LADDER IS CONTENT'S OWN, AND IT IS A SHAPE CHANGE, NOT A FINISH:
an OPEN LEAN-TO with no walls -> a ROW of roofed shops, "a roof each" -> ONE
big stone hall with chimneys and a covered yard. t1 is not a shabby workshop;
it is not a workshop building at all. That is why t1 carries no door leaf.

THE LIGHT GATE IS INVERTED FROM THE WATERMILL'S, AND THE ARGUMENT IS DECLARED
-----------------------------------------------------------------------------
watermillgen reds on any light below t3 because its t2 crier has the miller
ASLEEP. Here content gives the GLOW TO TIER 1 EXPLICITLY - "a glowing coal
bed" - so t1 MUST be lit, and t1 is the only tier whose light is named by
content at all. Tier by tier:
  - t1 LIGHT REQUIRED: content's own noun, a glowing coal bed.
  - t2 LIGHT FORBIDDEN: content gives t2 "trailing smoke" and not glow; the
    forges are under roofs now, which is the whole point of "a roof each".
  - t3 LIGHT REQUIRED, AND THIS ONE IS ARGUED FROM MR. E'S WEAR RULE RATHER
    THAN FROM A CRIER, WHICH IS A WEAKER WARRANT AND IS SAID SO HERE: a
    guildhall with "a shopfront with wares hung out" is open for trade, and
    the standing rule is that a high-tier Bellmire reads RICH AND NEW. If that
    reading is wrong the fix is one line in LIGHT_SPEC, and no geometry moves.
THE COALS AND THE LIGHT ARE SEPARATE GROUPS AND SEPARATELY GATED. t1 has both
(a glowing coal bed and the emitter it throws); t3 has a lit shopfront and NO
coal bed, because a guildhall's forges are indoors and this is an exterior
ladder. A single "light" tag would have let one stand in for the other.

THE CONTRACT, EVERY NUMBER lm_workshop's OWN
--------------------------------------------
probe, `lm_workshop.glb`: 90 nodes, 41,252 tris, bounds x +-4.976,
y -0.0071..12.2474, z -7.1171..+7.0151; dims 9.952 x 12.2545 x 14.1322.
  - CORNERS (`Corner_Exterior_Brick.051-.054`) at x -4.3529..-3.8223 and
    +3.6471..+4.1777, z -6.1991..-5.6233 and +5.8009..+6.3767 -> body
    x +-4.0, z +-6.0. So W_MODS 4, D_MODS 6, and D_MODS * GRID = 12.0 is
    `town.gd:30 HOUSES["lm_workshop"].depth` TO THE MILLIMETRE.
  - WALL STOREY BANDS: windows at y 1.016 and 4.139, `Wall_Plaster_WoodGrid`
    spanning 3.123..6.2457 -> TWO storeys of 3.1227, wall top 6.2457. So
    lm_workshop is ALREADY a two-storey hall and t3 lands on its own height.
  - THE DOOR IS ON THE +z FACE (`Door_2_Round.002` at z 5.8663..6.1272), which
    confirms front = model +z, as the charter states.
  - DOOR BAY: `DoorFrame_Round_Brick.015` spans x 0.1959..1.799, centre
    0.99745 -> BAY CENTRE x +1.0. On the kit's 2 m grid with W_MODS 4 the bay
    centres are -3, -1, +1, +3, so that is BAY INDEX 2 - not the watermill's 1
    and not the granary's -2.0.
  - THE LEAF IS `Door_2_Round`, NOT the watermill's `Door_4_Round`.
    lm_workshop's `Door_2_Round.002` spans x 0.9573..2.0728, which is
    granarygen's measured unrotated span (-0.0427..+1.0728) PLUS EXACTLY 1.0.
    So the module placed at a bay of +1.0 with NO centring offset reproduces
    lm_workshop's own leaf to the millimetre, as the granary's, the sawmill's
    and the watermill's did. Gate 3c ASSERTS that rather than copying it.
  - LEAF Y (Blender y = -Godot z): -6.1272..-5.8663. GATED, because a leaf at
    the right x on the wrong wall passes an x-only gate - watermillgen's
    departure 2, kept.
  - ROOF `Roof_RoundTiles_8x12` spans z -7.1171..+7.0151 over a body at +-6.0
    -> FRONT overhang 1.0151, BACK overhang 1.1171. ASYMMETRIC, like the 6x8,
    and see FINDING THREE.
  - `Prop_Chimney.009` at x 1.74..2.6858, y 6.246..9.4239, z -2.66..-1.66.
    THE LANDMARK HAS EXACTLY ONE CHIMNEY AND CONTENT'S t3 SAYS "chimneys",
    PLURAL - so t3 carries three and t2 carries three slim flues, which is
    content's "trailing smoke". The chimney is the one feature that makes this
    family a SMITHY rather than a shed, and it is the spine of the ladder.
  - `Wall_Plaster_WoodGrid` x5 in the landmark. NO tier here places it; the
    upper bays take backed windows under the companion rule. That landmark
    defect is still open and still this lane's, and this file does not pretend
    to have closed it.

WHAT CONTENT NAMES THAT THIS MESH DOES NOT CARRY, SAID HERE NOT LEFT TO BE FOUND
--------------------------------------------------------------------------------
  - "a stacked wood pile" (t2): the engine builds it. FINDING TWO.
  - the smith himself, "who has opinions about it" (t1 crier): a body, not a
    building. Not an art deliverable on this row.
  - "The marks on the walls are theirs" (t3 crier): guild marks are read at
    desk distance on an icon, not at stream distance on a 13 m hall. The three
    sign boards and the wares carry the "marked here" read instead, and the
    marks themselves are NOT claimed.
  - the INTERIOR forges of t2 and t3 - this is an exterior ladder. t1's forge
    IS meshed because content's t1 has no walls and the street sees in.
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
    "workshop_t1": ("The Smith's Shed", 1,
                    "A lean-to forge, an anvil on a stump, a glowing coal bed."),
    "workshop_t2": ("Craft Row", 2,
                    "Several workshops trailing smoke, a sign over each door."),
    "workshop_t3": ("The Guildhall of Crafts", 3,
                    "A big stone hall, chimneys, a shopfront, a covered yard."),
}
ORDER = ("workshop_t1", "workshop_t2", "workshop_t3")

# ----------------------------------------------------------- the contract
W_MODS = 4                     # 8.0 m; lm_workshop's corners sit at x +-4.0
D_MODS = 6                     # 12.0 m; town.gd HOUSES["lm_workshop"].depth
FRONT_Y = -6.0                 # the street wall line. FIXED on every tier.
DOOR_X = 1.0                   # lm_workshop's own bay centre (x 0.196..1.799)
DOOR_BAY = 2                   # bay_loc('S', 2, 8.0, D) -> x +1.0 exactly
GABLE_OVERHANG = 1.0151        # lm_workshop's OWN front overhang (8x12 asym.)
BACK_OVERHANG = 1.1171         # its back overhang, measured, for the record
PLOT_X = 4.976                 # lm_workshop's own measured half-width
PLOT_Y_FRONT = -7.0151         # its roof front edge (Godot z +7.0151)
PLOT_Y_BACK = 7.1171           # its roof back edge  (Godot z -7.1171)
LEAF_X = (0.9573, 2.0728)      # lm_workshop's own Door_2_Round.002 x span
LEAF_Y = (-6.1272, -5.8663)    # its own Door_2_Round.002 y span (= -Godot z)
GR_LEAF_UNROT = (-0.0427, 1.0728)   # granarygen's measured unrotated span
MODEL_TOP = 12.2474            # lm_workshop's own measured height
WALL_TOP = 6.2457              # its own wall top: TWO storeys of 3.1227
ROOF_OVER_WALLTOP = 6.0017     # 12.2474 - 6.2457

ROOF_MOD = "Roof_RoundTiles_8x12"
GABLE_MOD = "Roof_Front_Brick8"

# ------------------------------------- the engine's banner, and its support
BANNER_TOP = 4.80              # town.gd _livery_banner top_y = ground + 4.8
BANNER_X = 2.4                 # town.gd: front + side * 2.4
BANNER_FWD = 0.25              # town.gd: + f * 0.25, proud of the front face
GANTRY_H = 4.95                # post top, so the 4.80 bar has post above it
GANTRY_FWD = 0.30              # 50 mm proud of the banner, so it reads behind
BANNER_TOL_X = 0.35            # how near x +-2.4 support must stand
BANNER_TOL_Z = 0.12

PLINTH_H = 0.95                # t3's cut-stone course (granarygen's figure)
PAD_H = 0.34                   # t1's dressed stone pad
LEANTO_W = 5.60
LEANTO_D = 5.60
# *** PASS 3's ROOF WAS 9 DEGREES AND THE SHEET'S 11-DEGREE CAMERA COULD NOT
# *** SEE IT. *** Pass 2 used 2.70 -> 3.50: 0.80 m of rise over 5.1 m of span,
# a 9-degree mono-pitch. Thickening the boards from 55 to 130 mm moved the t1
# silhouette by 2% (22,651 -> 23,091 px) and did NOT fix the read, because
# thickness was not the cause: a 9-degree plane seen from an 11-degree camera
# is edge-on and has almost no projected area, so t1 read as a bare timber
# FRAME. 2.55 -> 4.30 is 1.75 m over 5.1 m, a 19-degree pitch, which both
# presents real area to the sheet camera AND drops the street eave so the
# look-in-under-it claim gets stronger rather than weaker. ONE change,
# measured against the previous render, as the charter requires.
LEANTO_FRONT_Z = 2.55          # t1 eave at the street - you look in UNDER it
LEANTO_BACK_Z = 4.30           # t1 high edge at the back
SHED_RIDGE = 2.75              # t2's gable rise over the wall top
FLUE_H = 3.90                  # t2's flue rise over the wall top -> ~7.0 m

SEE_THROUGH_CAP = {"workshop_t1": 0.55, "workshop_t2": 0.30,
                   "workshop_t3": 0.22}
LIGHT_SPEC = {"workshop_t1": True, "workshop_t2": False, "workshop_t3": True}

TIMBER = Gr.TIMBER             # 1 dark/weathered, 2 mid, 3 fresh
TIMBER_T1 = TIMBER[1]
STONE = {1: (0.235, 0.228, 0.212), 2: Gr.STONE[2], 3: Gr.STONE[3]}
DARK = Gr.DARK
IRON = H.IRON
# *** PASS 4 SHIPPED A TIER-1 THAT READ AS A BLACK VOID, AND ONLY THE DEAD-
# *** FRONT RENDER COULD SAY SO. *** TIMBER[1] is (0.168, 0.126, 0.086) - a
# fair dark weathered wood in open light, but the lean-to's boards and the
# hanging sign boards are in their OWN shade, and there they land near black.
# Against the sheet's pale ground that is not "weathered", it is a HOLE: the
# shed read as a gallows frame with a dark gap under it. Every gate passed -
# blank, border, subject-seen, leanto-seen, solidity, open-front - because
# NONE OF THEM MEASURES VALUE. They ask whether a thing is there and how big
# it is, never whether it separates from what is behind it.
# The fix is also the true thing: a roof's boards face the sky and bleach,
# while posts stay dark and damp at the foot. So the ROOF and the SIGN BOARDS
# get a sun-bleached grey-brown and the POSTS keep TIMBER[1]. Wear is kept -
# the gap, the missing board and the out-of-plumb braced post are all still
# there - it is the VALUE that changes, not the condition.
BLEACHED = (0.345, 0.300, 0.232)
COAL_RGB = (0.055, 0.040, 0.034)
EMBER_RGB = (1.0, 0.36, 0.08)
BRICK_RGB = (0.300, 0.176, 0.140)
WARES_RGB = (0.46, 0.33, 0.19)

# the `seen` floors, and a height floor expressed as a FRACTION OF THE HERO so
# a camera change cannot silently relax them.
FLOORS = {
    "anvil":     (520, 0.14),
    "coals":     (260, 0.05),
    "hood":      (900, 0.30),
    "gantry":    (700, 0.55),
    "leanto":    (1400, 0.55),
    "pad":       (560, 0.14),
    "gables":    (2600, 0.35),
    "flues":     (700, 0.40),
    "shopfront": (1300, 0.28),
    "yard":      (1600, 0.30),
    "plinth":    (620, 0.18),
    "iron":      (170, 0.28),
    "light":     (110, 0.08),
    "dress":     (300, 0.20),
}


def place_roof(mod, body_front_y, z, objs, overhang):
    """PLACE A ROOF SO ITS FRONT EDGE LANDS ON THE CONTRACT LINE, MEASURED.

    granarygen's lander with the overhang taken as an ARGUMENT instead of read
    off a module-constant that belongs to another building. See FINDING THREE:
    Gr.place_roof hard-codes 0.854 and this family's 8x12 roof overhangs
    1.0151, so calling Gr's would have dragged the roof 161 mm streetward. The
    module is still MEASURED at import rather than trusted."""
    made = place(mod, (0.0, 0.0, z), 0.0, objs)
    bpy.context.view_layer.update()
    mn, mx, _ = G.world_bounds(made)
    want = body_front_y - overhang
    shift = want - mn.y
    for o in made:
        o.location = (o.location.x, o.location.y + shift, o.location.z)
    bpy.context.view_layer.update()
    return made, [round(mn.y, 4), round(mx.y, 4)], round(shift, 4)


def ground_group(grp, z):
    """Measure a built group and drop it so its lowest point sits at z - for
    anything built by rotation, where arithmetic about where a primitive's base
    ended up is exactly the error L.cone's z=0 base already caused."""
    bpy.context.view_layer.update()
    mn, _mx, _ = G.world_bounds(grp)
    for o in grp:
        o.location = (o.location.x, o.location.y, o.location.z + (z - mn.z))
    bpy.context.view_layer.update()


# ------------------------------------------------------- procedural, original
def stone_pad(objs, W, D, h=PAD_H, tier=1):
    """The dressed stone pad the shed and the forge stand on. A smithy needs a
    floor that does not burn, which is why a t1 forge gets stone when a t1
    anything-else gets dirt. Procedural, therefore original."""
    ms = L.mat_solid("shop_pad_stone", STONE[tier], 0.80, 0.0)
    made = []
    v, f = L.box(W, D, h)
    made.append(L.make("shop_pad", L.xform(v, loc=(0.0, 0.0, h / 2.0)), f, ms))
    v, f = L.box(W + 0.22, D + 0.22, 0.12)
    made.append(L.make("shop_pad_kerb", L.xform(
        v, loc=(0.0, 0.0, 0.06)), f, ms))
    objs.extend(made)
    return made


def leanto(objs, W, D, tier=1):
    """THE LEAN-TO - content's t1 noun, "a lean-to forge". Six posts and a
    MONO-PITCH board roof, low at the street and high at the back, so the
    street looks in UNDER the eave and sees the anvil and the coals. Open on
    every side: content's t1 has no walls, and its t2 crier is what announces
    roofs arriving.

    WEAR IS THE SPEC, not a finish: dark weathered timber, a 30 mm gap between
    every board, ONE BOARD MISSING, and one post out of plumb with a nailed-on
    brace. A tier-1 Bellmire is patched and make-do."""
    mt = L.mat_solid("leanto_timber", TIMBER_T1, 0.95, 0.0)
    mbd = L.mat_solid("leanto_board", BLEACHED, 0.93, 0.0)
    made = []
    front_y, back_y = -D / 2.0, D / 2.0
    xs = (-W / 2.0 + 0.30, 0.0, W / 2.0 - 0.30)
    for i, x in enumerate(xs):
        for y, hgt in ((front_y + 0.25, LEANTO_FRONT_Z),
                       (back_y - 0.25, LEANTO_BACK_Z)):
            lean = 0.055 if (i == 0 and y < 0) else 0.0   # ONE post off plumb
            v, f = L.box(0.20, 0.20, hgt)
            made.append(L.make("leanto_post", L.xform(
                v, rot=(0.0, lean, 0.0),
                loc=(x, y, PAD_H + hgt / 2.0)), f, mt))
    # the nailed-on brace on the out-of-plumb post - make-do, visible
    v, f = L.box(0.14, 0.09, 1.50)
    made.append(L.make("leanto_brace", L.xform(
        v, rot=(0.0, 0.62, 0.0),
        loc=(xs[0] + 0.42, front_y + 0.25, PAD_H + 1.05)), f, mt))
    # the two wall plates the rafters sit on
    for y, hgt in ((front_y + 0.25, LEANTO_FRONT_Z),
                   (back_y - 0.25, LEANTO_BACK_Z)):
        v, f = L.box(W, 0.18, 0.16)
        made.append(L.make("leanto_plate", L.xform(
            v, loc=(0.0, y, PAD_H + hgt + 0.08)), f, mt))
    # the MONO-PITCH boards, laid front-to-back with a gap between each, and
    # one of them simply absent. The slope is DERIVED from the two plate
    # heights rather than asserted.
    span = (back_y - 0.25) - (front_y + 0.25)
    rise = LEANTO_BACK_Z - LEANTO_FRONT_Z
    pitch = math.atan2(rise, span)
    blen = math.hypot(span, rise) + 0.55
    # *** PASS 2 SHIPPED A ROOF THE SHEET COULD NOT SEE, AND MY OWN GATE
    # *** COULD NOT EITHER. *** At 55 mm thick with a 30 mm gap, these boards
    # are edge-on and sub-pixel from the sheet's 24/11 camera: t1 read as a
    # bare timber FRAME - posts and beams and no roof - when content's t1 is
    # "a forge in a SHED". Every gate passed, because the `leanto` seen-group
    # is posts AND plates AND boards and scores high on the posts alone: THE
    # ROOF COULD VANISH ENTIRELY AND THAT NUMBER WOULD NOT MOVE. Caught by
    # LOOKING at the sheet, which is the only instrument that could.
    # 130 mm boards on a 12 mm gap: still a gappy make-do roof you can see
    # daylight through, but a roof.
    nb = 9
    MISSING = 6
    step = (W + 0.40) / float(nb)
    for i in range(nb):
        if i == MISSING:
            continue
        bx = -W / 2.0 - 0.20 + step * (i + 0.5)
        v, f = L.box(step - 0.012, blen, 0.130)
        made.append(L.make("leanto_board", L.xform(
            v, rot=(-pitch, 0.0, 0.0),
            loc=(bx, (front_y + back_y) / 2.0,
                 PAD_H + (LEANTO_FRONT_Z + LEANTO_BACK_Z) / 2.0 + 0.19)),
            f, mbd))
    objs.extend(made)
    return made


def anvil(objs, x, y, tier=1):
    """AN ANVIL ON A STUMP - content's t1 phrase, verbatim, and the one noun in
    it that no pack module supplies. The STUMP is the half that reads at stream
    distance (a dark vertical block at knee height) and the anvil's HORN is
    what makes it an anvil and not a box, so the horn is modelled as a taper
    rather than implied. Procedural, therefore original."""
    mw = L.mat_solid("anvil_stump", TIMBER_T1, 0.94, 0.0)
    mi = L.mat_solid("anvil_iron", IRON, 0.38, 0.72)
    made = []
    # the stump: a sawn log on end, standing on the pad. L.cone's base is at
    # z=0, so it is placed at PAD_H and not at PAD_H + h/2.
    v, f = L.cone(0.33, 0.38, 0.62, seg=14)
    made.append(L.make("anvil_stump", L.xform(
        v, loc=(x, y, PAD_H)), f, mw))
    z0 = PAD_H + 0.62
    # the anvil: foot, waist, face, horn. 0.46 m long - a real smith's anvil.
    v, f = L.box(0.34, 0.26, 0.07)
    made.append(L.make("anvil_foot", L.xform(
        v, loc=(x, y, z0 + 0.035)), f, mi))
    v, f = L.box(0.20, 0.16, 0.13)
    made.append(L.make("anvil_waist", L.xform(
        v, loc=(x, y, z0 + 0.135)), f, mi))
    v, f = L.box(0.46, 0.22, 0.09)
    made.append(L.make("anvil_face", L.xform(
        v, loc=(x, y, z0 + 0.245)), f, mi))
    v, f = L.cone(0.035, 0.105, 0.26, seg=10)
    made.append(L.make("anvil_horn", L.xform(
        v, rot=(0.0, math.pi / 2.0, 0.0),
        loc=(x + 0.23, y, z0 + 0.245)), f, mi))
    # a hammer left on the face, because a smith "who has opinions about it"
    # does not tidy up
    v, f = L.box(0.07, 0.07, 0.20)
    made.append(L.make("anvil_hammer_head", L.xform(
        v, rot=(0.0, math.pi / 2.0, 0.0),
        loc=(x - 0.10, y + 0.02, z0 + 0.33)), f, mi))
    v, f = L.box(0.035, 0.035, 0.34)
    made.append(L.make("anvil_haft", L.xform(
        v, rot=(0.0, 1.22, 0.0),
        loc=(x + 0.04, y + 0.02, z0 + 0.40)), f, mw))
    objs.extend(made)
    return made


def coal_bed(objs, x, y, tier=1):
    """A GLOWING COAL BED - content's t1 phrase, verbatim. A raised stone
    hearth with a bed of EMISSIVE coals in it, and the glow is the thing
    content named, so it is gated as its own group.

    THE COALS ARE RECESSED AND THE GATE KNOWS IT. A hearth is a box with fire
    INSIDE, so from a low front camera the lip hides most of the bed - which is
    why the coal floor is small (260 px) and is asked from a RAISED front
    camera. H.lamp's own history is the warning: a flame cube sealed inside a
    solid box measured 37,006 lamp pixels and ZERO moved."""
    ms = L.mat_solid("hearth_stone", STONE[1], 0.82, 0.0)
    mc = L.mat_solid("hearth_coal", COAL_RGB, 0.90, 0.0)
    mg = L.mat_glow("hearth_ember", EMBER_RGB, 9.0)
    made, coals = [], []
    HW, HD, HH = 1.50, 1.05, 0.58
    # four cheeks, so the hearth is a BOWL and not a plinth with a lid
    for (ox, oy, sx, sy) in ((0.0, -HD / 2.0, HW, 0.16),
                             (0.0, HD / 2.0, HW, 0.16),
                             (-HW / 2.0, 0.0, 0.16, HD),
                             (HW / 2.0, 0.0, 0.16, HD)):
        v, f = L.box(sx, sy, HH)
        made.append(L.make("hearth_cheek", L.xform(
            v, loc=(x + ox, y + oy, PAD_H + HH / 2.0)), f, ms))
    v, f = L.box(HW - 0.26, HD - 0.26, 0.20)
    made.append(L.make("hearth_floor", L.xform(
        v, loc=(x, y, PAD_H + 0.10)), f, ms))
    # the coal bed itself, heaped - clumps so it is not a flat orange card
    for (cx, cy, r, h) in ((-0.34, -0.14, 0.26, 0.26), (0.02, 0.16, 0.30, 0.31),
                           (0.36, -0.10, 0.24, 0.24), (-0.02, -0.22, 0.22, 0.20)):
        v, f = L.cone(r * 0.55, r, h, seg=9)
        coals.append(L.make("coal_heap", L.xform(
            v, loc=(x + cx, y + cy, PAD_H + 0.20)), f, mc))
        v, f = L.cone(r * 0.30, r * 0.62, h * 0.72, seg=9)
        coals.append(L.make("coal_ember", L.xform(
            v, loc=(x + cx, y + cy, PAD_H + 0.22)), f, mg))
    objs.extend(made)
    objs.extend(coals)
    return made, coals


def forge_light(objs, x, y, z0):
    """The light the coal bed throws. Separate from the coals themselves, so a
    bed that glows with no light and a light with no bed are different faults.

    *** PASS 1 LAID THIS FLAT AND THE STREET COULD BARELY SEE IT: 9 px tall
    *** against a floor of 11. *** A 50 mm card lying in the bottom of a
    0.58 m hearth is hidden by the hearth's own lip from any camera near eye
    level - the same family of fault as H.lamp's flame cube sealed inside a
    solid box, and the reason the light floor is expressed as a fraction of
    the hero rather than as a pixel count. The honest fix is not a bigger
    floor, it is geometry that matches what a coal bed actually does: the glow
    spills UP and OUT of the hearth mouth, so it is an UPRIGHT card standing
    at the mouth, 0.38 m tall, plus a shallow one over the bed itself."""
    made = []
    mg = L.mat_glow("forge_glow", EMBER_RGB, 12.0)
    v, f = L.box(0.78, 0.04, 0.38)
    made.append(L.make("forge_glow_mouth", L.xform(
        v, loc=(x, y - 0.50, z0 + 0.46)), f, mg))
    v, f = L.box(0.70, 0.52, 0.05)
    made.append(L.make("forge_glow_card", L.xform(
        v, loc=(x, y, z0 + 0.42)), f, mg))
    objs.extend(made)
    return made


def smoke_hood(objs, x, y, tier=1):
    """The forge's smoke hood - NOT one of content's nouns, and said so. A
    forge under a timber lean-to with no hood sets the roof alight, and this is
    the feature that makes a t1 read SMITHY rather than market stall at stream
    distance. The t1 answer to the chimney the landmark carries and to the
    "chimneys" content's t3 names: a crude tapered timber-and-daub hood on two
    posts, patched, not a brick stack."""
    mt = L.mat_solid("hood_timber", TIMBER_T1, 0.95, 0.0)
    md = L.mat_solid("hood_daub", (0.30, 0.26, 0.21), 0.92, 0.0)
    made = []
    for ox in (-0.78, 0.78):
        v, f = L.box(0.14, 0.14, 1.92)
        made.append(L.make("hood_post", L.xform(
            v, loc=(x + ox, y + 0.46, PAD_H + 0.96)), f, mt))
    # the tapered hood: three stacked shrinking boxes, so it reads as a funnel
    for i, (sx, sy, h, dz) in enumerate(((1.72, 1.20, 0.34, 0.0),
                                         (1.20, 0.86, 0.32, 0.33),
                                         (0.74, 0.58, 0.30, 0.64))):
        v, f = L.box(sx, sy, h)
        made.append(L.make("hood_funnel", L.xform(
            v, loc=(x, y + 0.10, PAD_H + 1.92 + dz + h / 2.0)), f, md))
    # the flue out through the eave, and a patch band round it
    v, f = L.box(0.44, 0.44, 1.05)
    made.append(L.make("hood_flue", L.xform(
        v, loc=(x, y + 0.10, PAD_H + 2.56 + 0.84)), f, md))
    v, f = L.box(0.52, 0.52, 0.09)
    made.append(L.make("hood_patch", L.xform(
        v, loc=(x, y + 0.10, PAD_H + 2.86)), f, mt))
    objs.extend(made)
    return made


def sign_gantry(objs, boards, D, tier=1):
    """*** THE ENGINE'S BANNER NEEDS A POST AND THIS IS IT. SEE FINDING ONE. ***
    A timber post at BOTH x -2.4 and +2.4, GANTRY_FWD proud of the front face,
    rising to GANTRY_H with a cross-arm AT BANNER_TOP - so whichever way
    town.gd's `side` points, `_livery_banner`'s cloth and its iron trim bar
    have something behind them instead of open air.

    BOTH sides are built because `side`'s sign is yaw-derived per plot and is
    NOT knowable from the art side. It is also content's own t2 noun, "a sign
    over each door", so each post carries a hanging board.

    *** IT TAKES THE BODY DEPTH D, AND PASS 1 DID NOT. *** Pass 1 built the
    gantry at -D_MODS*GRID/2 - GANTRY_FWD = -6.30 in the BODY-CENTRED frame,
    reasoning that -6.0 is the contract line. It is - but only AFTER build()
    applies dy. t1's lean-to body is 5.6 m deep, so its dy is -3.2, and the
    gantry landed at y -9.585: 2.57 m out in the street, past the roof edge,
    standing in the forecourt where town.gd yards the workbench. The PLOT
    gate caught it (t1 EXCEEDS PLOT IN Y -9.5850), which is exactly what that
    gate is for. Built on the body's own front, dy then puts it on the
    contract line at FRONT_Y - GANTRY_FWD = -6.30 for EVERY tier."""
    mt = L.mat_solid("gantry_timber", TIMBER[min(3, tier)], 0.92, 0.0)
    mi = L.mat_solid("gantry_iron", IRON, 0.42, 0.68)
    mb = L.mat_solid("gantry_board", BLEACHED, 0.88, 0.0)
    made = []
    fy = -D / 2.0 - GANTRY_FWD
    for sx in (-BANNER_X, BANNER_X):
        sgn = 1.0 if sx > 0 else -1.0
        v, f = L.box(0.17, 0.17, GANTRY_H)
        made.append(L.make("gantry_post", L.xform(
            v, loc=(sx, fy, GANTRY_H / 2.0)), f, mt))
        # the cross-arm AT the banner's own top_y, 4.80
        v, f = L.box(0.86, 0.13, 0.11)
        made.append(L.make("gantry_arm", L.xform(
            v, loc=(sx + sgn * 0.30, fy, BANNER_TOP)), f, mt))
        v, f = L.box(0.08, 0.08, 0.62)
        made.append(L.make("gantry_strut", L.xform(
            v, rot=(0.0, 0.72, 0.0),
            loc=(sx + sgn * 0.20, fy, BANNER_TOP - 0.34)), f, mi))
        # the hanging trade board - content's "a sign over each door"
        v, f = L.box(0.62, 0.05, 0.42)
        boards.append(L.make("gantry_sign", L.xform(
            v, loc=(sx + sgn * 0.46, fy - 0.02, BANNER_TOP - 0.42)), f, mb))
    objs.extend(made)
    objs.extend(boards[-2:])
    return made


def shop_gables(objs, W, D, n=3, tier=2):
    """"THE SMITHS AND MASONS HAVE A ROOF EACH" - content's t2 crier, and the
    reason t2 is not one big roof. THREE pitched board roofs side by side with
    their gables FACING THE STREET, ridges running front to back. That is what
    a row of workshops looks like and it is what the name Craft Row means.

    NOT the pack's 8x12 module: that module is ONE roof over a two-storey hall
    and would deliver the opposite read - a single roof where content asks for
    three. It is t3's roof, and it is used there."""
    mt = L.mat_solid("shed_board", TIMBER[2], 0.90, 0.0)
    mr = L.mat_solid("shed_ridge", TIMBER[1], 0.92, 0.0)
    made = []
    seg = W / float(n)
    for i in range(n):
        cx = -W / 2.0 + seg * (i + 0.5)
        # two slopes meeting at a ridge, landed by trigonometry on the half-span
        half = seg / 2.0 + 0.16
        pitch = math.atan2(SHED_RIDGE, half)
        slen = math.hypot(half, SHED_RIDGE)
        for sgn in (-1.0, 1.0):
            v, f = L.box(slen, D + 2.0 * 0.34, 0.085)
            made.append(L.make("shed_slope", L.xform(
                v, rot=(0.0, sgn * pitch, 0.0),
                loc=(cx + sgn * half / 2.0, 0.0,
                     STOREY + SHED_RIDGE / 2.0)), f, mt))
        v, f = L.box(0.15, D + 0.70, 0.15)
        made.append(L.make("shed_ridgebeam", L.xform(
            v, loc=(cx, 0.0, STOREY + SHED_RIDGE + 0.05)), f, mr))
        # the street gable itself, closed with boards, so each shop has a face
        for j in range(4):
            fr = (j + 0.5) / 4.0
            bw = (seg + 0.32) * (1.0 - fr)
            v, f = L.box(max(0.12, bw), 0.09, SHED_RIDGE / 4.0)
            made.append(L.make("shed_gableboard", L.xform(
                v, loc=(cx, -D / 2.0 - 0.30,
                        STOREY + SHED_RIDGE * fr)), f, mt))
    objs.extend(made)
    return made


def flues(objs, W, D, xs, tier=2, h=FLUE_H, rgb=None):
    """"SEVERAL WORKSHOPS TRAILING SMOKE" at t2, "CHIMNEYS" at t3 - content's
    own nouns, both plural, and the landmark carries exactly ONE Prop_Chimney.
    A slim brick stack per shop, with a corbelled cap so it is not a post.
    Procedural, therefore original - and NOT the pack's Prop_Chimney, which is
    a single 1.0 x 0.95 m stack sized for a two-storey hall."""
    mb = L.mat_solid("flue_brick", rgb or BRICK_RGB, 0.86, 0.0)
    ms = L.mat_solid("flue_cap", STONE[min(3, tier + 1)], 0.78, 0.0)
    made = []
    for (x, y) in xs:
        v, f = L.box(0.62, 0.62, h)
        made.append(L.make("flue_stack", L.xform(
            v, loc=(x, y, STOREY + h / 2.0)), f, mb))
        v, f = L.box(0.84, 0.84, 0.14)
        made.append(L.make("flue_cap", L.xform(
            v, loc=(x, y, STOREY + h + 0.07)), f, ms))
        v, f = L.box(0.40, 0.40, 0.16)
        made.append(L.make("flue_pot", L.xform(
            v, loc=(x, y, STOREY + h + 0.22)), f, mb))
    objs.extend(made)
    return made


def shopfront(objs, W, D, z0, tier=3):
    """"A SHOPFRONT WITH WARES HUNG OUT" - content's t3 phrase. A timber awning
    on brackets along the street wall, with a hanging rail under it and wares on
    the rail. The WARES are the half content named, so they go on the rail
    where a low camera sees them against the shadow under the awning - not on
    the wall, where they would read as texture."""
    mt = L.mat_solid("front_timber", TIMBER[3], 0.86, 0.0)
    mi = L.mat_solid("front_iron", IRON, 0.42, 0.68)
    mw = L.mat_solid("front_wares", WARES_RGB, 0.74, 0.12)
    made = []
    fy = -D / 2.0
    # *** THE AWNING'S PROJECTION IS SET BY THE PLOT, NOT BY TASTE. *** Pass 1
    # used a 1.30 m awning at fy - 0.60 and its rotated far edge reached
    # y -7.247 against lm_workshop's own roof edge of -7.0151. 232 mm, and the
    # plot gate fired. NO EXEMPTION IS TAKEN: the plot is the engine's
    # contract (depth 12.0 feeds _depth_of and the forecourt), so the awning
    # comes in instead. 1.00 m at fy - 0.42 keeps its far edge inside -7.0151
    # with the rail and the wares under it.
    AW, AZ = W - 1.2, z0 + 2.66
    v, f = L.box(AW, 1.00, 0.10)
    made.append(L.make("front_awning", L.xform(
        v, rot=(-0.20, 0.0, 0.0), loc=(0.0, fy - 0.42, AZ)), f, mt))
    for sx in (-AW / 2.0 + 0.3, 0.0, AW / 2.0 - 0.3):
        v, f = L.box(0.10, 0.10, 0.80)
        made.append(L.make("front_bracket", L.xform(
            v, rot=(0.70, 0.0, 0.0), loc=(sx, fy - 0.26, AZ - 0.38)), f, mt))
    # the hanging rail, and the wares on it
    v, f = L.box(AW - 0.4, 0.07, 0.07)
    made.append(L.make("front_rail", L.xform(
        v, loc=(0.0, fy - 0.74, AZ - 0.52)), f, mi))
    for i in range(7):
        wx = -AW / 2.0 + 0.5 + i * (AW - 1.0) / 6.0
        hh = 0.42 + 0.11 * ((i * 5) % 3)
        v, f = L.box(0.015, 0.015, 0.20)
        made.append(L.make("front_hook", L.xform(
            v, loc=(wx, fy - 0.74, AZ - 0.62)), f, mi))
        v, f = L.box(0.26, 0.11, hh)
        made.append(L.make("front_ware", L.xform(
            v, loc=(wx, fy - 0.74, AZ - 0.72 - hh / 2.0)), f, mw))
    # a counter board, so the front reads as a place of trade
    v, f = L.box(AW - 1.6, 0.44, 0.10)
    made.append(L.make("front_counter", L.xform(
        v, loc=(0.0, fy - 0.42, z0 + 1.02)), f, mt))
    for sx in (-(AW - 1.6) / 2.0 + 0.2, (AW - 1.6) / 2.0 - 0.2):
        v, f = L.box(0.11, 0.11, 1.02)
        made.append(L.make("front_counterleg", L.xform(
            v, loc=(sx, fy - 0.42, z0 + 0.51)), f, mt))
    objs.extend(made)
    return made


def covered_yard(objs, W, D, z0, tier=3):
    """"A COVERED YARD" - content's t3 phrase. A lean-to roof on stone piers
    down the +x flank, open-sided, with a work trestle under it: the yard where
    a guild's heavy work happens. It is INSIDE the plot (x +-4.976) because
    FINDING TWO shows the engine's timber stack stands at x +-7.576 and the
    yard must not reach it."""
    mp = L.mat_solid("yard_pier", STONE[3], 0.76, 0.0)
    mt = L.mat_solid("yard_timber", TIMBER[3], 0.88, 0.0)
    made = []
    x0 = W / 2.0 + 0.48
    ys = (-D / 2.0 + 1.6, -0.3, D / 2.0 - 1.6)
    for y in ys:
        v, f = L.box(0.40, 0.40, 2.52)
        made.append(L.make("yard_pier", L.xform(
            v, loc=(x0, y, z0 + 1.26)), f, mp))
        v, f = L.box(0.52, 0.52, 0.14)
        made.append(L.make("yard_piercap", L.xform(
            v, loc=(x0, y, z0 + 2.59)), f, mp))
    v, f = L.box(0.20, D - 1.2, 0.22)
    made.append(L.make("yard_beam", L.xform(
        v, loc=(x0, -0.3, z0 + 2.77)), f, mt))
    # the lean-to roof, high at the wall and low at the piers
    v, f = L.box(1.60, D - 0.8, 0.10)
    made.append(L.make("yard_roof", L.xform(
        v, rot=(0.0, -0.30, 0.0), loc=(x0 - 0.36, -0.3, z0 + 3.06)), f, mt))
    # a work trestle under it, so the yard reads as used and not as a porch
    for sy in (-1.1, 1.1):
        for sx in (-0.36, 0.36):
            v, f = L.box(0.11, 0.11, 0.86)
            made.append(L.make("yard_trestleleg", L.xform(
                v, loc=(x0 - 0.5 + sx, sy, z0 + 0.43)), f, mt))
    v, f = L.box(1.30, 2.90, 0.11)
    made.append(L.make("yard_trestle", L.xform(
        v, loc=(x0 - 0.5, 0.0, z0 + 0.92)), f, mt))
    objs.extend(made)
    return made



# ------------------------------------------------ the signature pass props
# 30 Nov 2026. SIGNATURE: THE WORKSHOP MAKES THINGS AND YOU CAN SEE THE WORK.
# Content names the forge, the sign and the hall; nothing showed the stock the
# trades work in. Wear tracks tier by COUNT, TIDINESS and COLOUR: t1 a few
# slumped coal sacks and a water tub, t2 each shop's own stock stood against
# its wall, t3 stone and timber racked square on bearers off the ground.
# Everything stands inside the plot, outside the engine's forecourt props
# (front + f*3.2) and well inside its timber stack (x +-7.576).
COAL_SACK = {1: (0.050, 0.044, 0.040), 2: (0.075, 0.066, 0.060),
             3: (0.105, 0.095, 0.088)}


def _sack(objs, x, y, z, tier, rz=0.0, sc=1.0, lean=0.0):
    ms = L.mat_solid("ws_coal_sack_%d" % tier, COAL_SACK[tier], 0.97, 0.0)
    flat = 0.80 if tier == 1 else 1.0
    v, f = L.sphere(0.22 * sc, 0.17 * sc, 0.27 * sc * flat, seg=12, rings=8)
    objs.append(L.make("ws_sig_sack", L.xform(
        v, rot=(lean, 0.0, rz), loc=(x, y, z + 0.27 * sc * flat)), f, ms))
    v, f = L.cone(0.07 * sc, 0.04 * sc, 0.11 * sc, 8)
    objs.append(L.make("ws_sig_sackneck", L.xform(
        v, rot=(lean, 0.0, rz), loc=(x, y, z + 0.52 * sc * flat)), f, ms))
    mt = L.mat_solid("ws_sack_tie", (0.20, 0.15, 0.09), 0.9, 0.0)
    v, f = L.cone(0.052 * sc, 0.052 * sc, 0.03 * sc, 8)
    objs.append(L.make("ws_sig_sacktie", L.xform(
        v, rot=(lean, 0.0, rz), loc=(x, y, z + 0.55 * sc * flat)), f, mt))


def _quench_tub(objs, x, y, z, tier, h=0.34):
    mw = L.mat_solid("ws_tub_%d" % tier, TIMBER[tier], 0.9, 0.0)
    v, f = L.cone(0.30, 0.27, h, 14)
    objs.append(L.make("ws_sig_tub", L.xform(v, loc=(x, y, z)), f, mw))
    mq = L.mat_solid("ws_quench_water", (0.045, 0.075, 0.095), 0.06, 0.0)
    v, f = L.cone(0.255, 0.255, 0.012, 14)
    objs.append(L.make("ws_sig_water", L.xform(v, loc=(x, y, z + h - 0.03)),
                       f, mq))
    mi = L.mat_solid("ws_tub_hoop", IRON, 0.55, 0.5)
    for zc in (0.06, h - 0.10):
        r = 0.30 - 0.03 * zc / h + 0.010
        v, f = L.cone(r, r, 0.03, 14)
        objs.append(L.make("ws_sig_tubhoop", L.xform(v, loc=(x, y, z + zc)),
                           f, mi))


def _barrel(objs, x, y, z, tier):
    mw = L.mat_solid("ws_barrel_%d" % tier, TIMBER[tier], 0.86, 0.0)
    v, f = L.cone(0.28, 0.28, 0.80, 14)
    objs.append(L.make("ws_sig_barrel", L.xform(v, loc=(x, y, z)), f, mw))
    mi = L.mat_solid("ws_barrel_hoop", IRON, 0.5, 0.6)
    for zc in (0.12, 0.40, 0.68):
        v, f = L.cone(0.295, 0.295, 0.05, 14)
        objs.append(L.make("ws_sig_barrelhoop", L.xform(
            v, loc=(x, y, z + zc)), f, mi))


def _lean_bar(objs, x, y, z, length, a, tier):
    mi = L.mat_solid("ws_ironbar", IRON, 0.42, 0.7)
    v, f = L.box(0.035, 0.035, length)
    objs.append(L.make("ws_sig_ironbar", L.xform(
        v, rot=(a, 0.0, 0.0),
        loc=(x, y - 0.5 * length * math.sin(a), z + 0.5 * length * math.cos(a))),
        f, mi))


def _coal_heap(objs, x, y, z):
    mc = L.mat_solid("ws_coal_heap", (0.040, 0.036, 0.034), 0.92, 0.0)
    for dx, dy, r, hz in ((0.0, 0.0, 0.34, 0.20), (0.26, 0.10, 0.22, 0.14),
                          (-0.24, 0.08, 0.20, 0.12), (0.05, -0.22, 0.20, 0.11)):
        v, f = L.sphere(r, r, hz, seg=10, rings=6)
        objs.append(L.make("ws_sig_coal", L.xform(
            v, loc=(x + dx, y + dy, z + hz * 0.55)), f, mc))


def _wheel(objs, x, y, zc, r, tier):
    mw = L.mat_solid("ws_wheel_%d" % tier, TIMBER[tier], 0.9, 0.0)
    mi = L.mat_solid("ws_wheel_tyre", IRON, 0.45, 0.6)
    n = 16
    seg = 2.0 * r * math.sin(math.pi / n) * 1.06
    for i in range(n):
        ph = 2.0 * math.pi * i / n
        v, f = L.box(0.07, seg, 0.05)
        objs.append(L.make("ws_sig_tyre", L.xform(
            v, rot=(ph + math.pi / 2.0, 0.0, 0.0),
            loc=(x, y + r * math.cos(ph), zc + r * math.sin(ph))), f, mi))
    for i in range(3):
        v, f = L.box(0.05, 2.0 * r - 0.08, 0.045)
        objs.append(L.make("ws_sig_spoke", L.xform(
            v, rot=(i * math.pi / 3.0, 0.0, 0.0), loc=(x, y, zc)), f, mw))
    v, f = L.cone(0.075, 0.075, 0.14, 10)
    objs.append(L.make("ws_sig_hub", L.xform(
        v, rot=(0.0, math.pi / 2.0, 0.0), loc=(x - 0.07, y, zc)), f, mw))


def _planks(objs, x, yc, length, width, layers, tier):
    """Seasoned planks stickered square on three bearers, off the ground."""
    mw = L.mat_solid("ws_planks_%d" % tier, TIMBER[tier], 0.88, 0.0)
    ms = L.mat_solid("ws_sticker_%d" % tier, TIMBER[max(1, tier - 1)], 0.9, 0.0)
    for dy in (-length / 2.0 + 0.15, 0.0, length / 2.0 - 0.15):
        v, f = L.box(width + 0.12, 0.10, 0.09)
        objs.append(L.make("ws_sig_bearer", L.xform(
            v, loc=(x, yc + dy, 0.045)), f, ms))
    z = 0.09
    for i in range(layers):
        jx = 0.025 * ((i * 7) % 3 - 1) * (1 if tier < 3 else 0.3)
        jl = 0.04 * ((i * 5) % 3) * (1 if tier < 3 else 0.2)
        v, f = L.box(width, length - jl, 0.05)
        objs.append(L.make("ws_sig_plank", L.xform(
            v, loc=(x + jx, yc - jl / 2.0 * 0.0, z + 0.025)), f, mw))
        z += 0.05
        if i < layers - 1:
            for dy in (-length / 2.0 + 0.2, 0.0, length / 2.0 - 0.2):
                v, f = L.box(width, 0.04, 0.025)
                objs.append(L.make("ws_sig_sticker", L.xform(
                    v, loc=(x, yc + dy, z + 0.0125)), f, ms))
            z += 0.025


def _blocks(objs, x, yc, counts, tier, along="y", bw=0.52, bl=0.58, bh=0.28):
    """Cut ashlar stacked in diminishing courses, bonded half a block over."""
    # *** SEEN FROM THE WEST FLANK IN THE FIRST RENDER, t3'S ASHLAR WAS THE SAME
    # *** PALE GREY AS THE PLINTH IT STANDS BESIDE AND THE STACK VANISHED INTO
    # *** IT. Cut sandstone is warmer and a shade darker than the plinth course.
    tint = (1.0, 1.0, 1.0) if tier < 3 else (0.80, 0.72, 0.58)
    mb = L.mat_solid("ws_ashlar_%d" % tier,
                     tuple(c * t for c, t in zip(STONE[tier], tint)), 0.8, 0.0)
    z = 0.0
    for ci, n in enumerate(counts):
        for i in range(n):
            off = (i - (n - 1) / 2.0) * (bl + 0.02)
            jz = 0.03 * (((ci * 3 + i) % 3) - 1) * (1.0 if tier < 3 else 0.0)
            v, f = L.box(bw if along == "y" else bl,
                         bl if along == "y" else bw, bh)
            loc = ((x, yc + off, z + bh / 2.0) if along == "y"
                   else (x + off, yc, z + bh / 2.0))
            objs.append(L.make("ws_sig_ashlar", L.xform(
                v, rot=(0.0, 0.0, jz), loc=loc), f, mb))
        z += bh + 0.01


def signature(objs, tier):
    made0 = len(objs)
    if tier == 1:
        # on the pad, under the high back edge, clear of anvil and hearth
        _quench_tub(objs, -1.95, 0.55, PAD_H, 1)
        _sack(objs, -1.70, 2.00, PAD_H, 1, rz=0.4, lean=0.10)
        _sack(objs, -1.15, 2.05, PAD_H, 1, rz=-0.3)
        _sack(objs, -1.45, 1.95, PAD_H + 0.40, 1, rz=0.9, sc=0.9, lean=-0.08)
        _coal_heap(objs, 1.45, 2.05, PAD_H)
        for k, bx in enumerate((-0.10, 0.0, 0.10)):
            _lean_bar(objs, bx, 2.40 + 0.0 * k, PAD_H, 1.45, 0.20 + 0.02 * k, 1)
        ground_group(objs[made0:], PAD_H)
    elif tier == 2:
        # mason, front bay 3: cut stone beside the door row
        _blocks(objs, 3.12, -6.42, [2, 2, 1], 2, along="x", bw=0.46, bl=0.56)
        # carpenter, west flank: planks stickered on bearers
        _planks(objs, -4.50, 0.0, 1.9, 0.62, 6, 2)
        # smith, east flank: a tyred wheel against the wall, two barrels
        _wheel(objs, 4.14, -1.30, 0.50, 0.48, 2)
        _barrel(objs, 4.55, 1.15, 0.0, 2)
        _barrel(objs, 4.55, 1.85, 0.0, 2)
        # back: charcoal sacks stood in a row
        for k, bx in enumerate((-1.30, -0.72, 0.0, 0.62)):
            _sack(objs, bx, 6.55, 0.0, 2, rz=0.5 * k)
        ground_group(objs[made0:], 0.0)
    else:
        # west flank: ashlar racked in courses, then seasoned planks, both
        # on bearers, both square
        _blocks(objs, -4.56, -2.30, [5, 4, 3, 2], 3, bw=0.52, bl=0.58)
        _planks(objs, -4.56, 2.10, 2.4, 0.62, 8, 3)
        # back band: two quench barrels, charcoal sacks standing square
        _barrel(objs, -1.50, 6.65, 0.0, 3)
        _barrel(objs, -0.90, 6.65, 0.0, 3)
        for k, bx in enumerate((0.30, 0.82, 1.34)):
            _sack(objs, bx, 6.60, 0.0, 3, rz=0.3 * k)
        ground_group(objs[made0:], 0.0)
    return objs[made0:]


# -------------------------------------------------------- the three tiers
def workshop_t1(objs):
    """TIER 1 - THE SMITH'S SHED. "A forge in a shed, and a smith who has
    opinions about it."

    NOT A WORKSHOP BUILDING AND NOT A SHABBY ONE - content's t1 is a LEAN-TO.
    A dressed stone pad (a forge needs a floor that does not burn), six posts
    one of them out of plumb and braced, a mono-pitch board roof with a board
    missing, an ANVIL ON A STUMP and a GLOWING COAL BED under a crude daub
    smoke hood. No walls, no door, no glazing, no plinth. LIT, because the
    glow is content's own noun. The wood pile and the workbench are the
    engine's."""
    W, D = LEANTO_W, LEANTO_D
    pad = stone_pad(objs, W, D, PAD_H, 1)
    frame = leanto(objs, W, D, 1)
    av = anvil(objs, -1.42, -0.55, 1)
    hearth, coals = coal_bed(objs, 1.05, 0.62, 1)
    hood = smoke_hood(objs, 1.05, 0.62, 1)
    lights = forge_light(objs, 1.05, 0.62, PAD_H)
    boards = []
    gantry = sign_gantry(objs, boards, D, 1)
    sig = signature(objs, 1)
    return {"nave_m": [W, D], "storeys": 0, "dy": FRONT_Y + D / 2.0,
            "door_x": None, "dress": boards + sig, "lights": lights,
            "anvil": av, "coals": coals, "hood": hood + hearth,
            "gantry": gantry, "leanto": frame, "pad": pad,
            "gables": [], "flues": [], "shopfront": [], "yard": [],
            "iron": [], "plinth": [], "ground": "dressed stone pad",
            "n_leaves": 0, "walls": "none - content's t1 is a lean-to",
            "height_m": round(GANTRY_H, 4)}


def workshop_t2(objs):
    """TIER 2 - CRAFT ROW. "Craft Row is raised. The smiths and masons have a
    roof each."

    lm_workshop's OWN 8 x 12 m footprint, ONE storey of uneven brick on the
    pack's SOLID wood corners - but THREE doors with THREE signs under THREE
    separate pitched roofs, which is content's "a roof each" and the only read
    that makes the name Craft Row true. The authored door sits at bay 2
    (x +1.0) with `Door_2_Round`, so the facade is pinned exactly where
    lm_workshop pins it; the other two leaves are the row's other shops.
    Three slim flues trail the smoke. NO LIGHT: content gives t2 smoke, not
    glow, and the forges are under roofs now."""
    wide = ("Wall_UnevenBrick_Window_Wide_Round", "Window_Wide_Round1")
    thin = ("Wall_UnevenBrick_Window_Thin_Round", "Window_Thin_Round1")
    SHOP_BAYS = (0, 1, DOOR_BAY)        # x -3.0, -1.0, +1.0 - a terrace
    openings = {('S', b, 0): ("Wall_UnevenBrick_Door_Round", None)
                for b in SHOP_BAYS}
    openings[('S', 3, 0)] = wide
    for sd in ('W', 'E'):
        openings[(sd, 1, 0)] = wide
        openings[(sd, 4, 0)] = thin
    W, D = nave_box(objs, W_MODS, D_MODS, 1, "Wall_UnevenBrick_Straight",
                    "Corner_Exterior_Wood", openings)
    dress = []
    for b in SHOP_BAYS:
        dloc, drz = bay_loc('S', b, W, D, 0.0)
        place("DoorFrame_Round_Brick", dloc, drz, objs)
        place("Door_2_Round", dloc, drz, objs)
    for sd in ('W', 'E'):
        sloc, _ = bay_loc(sd, 1, W, D, 0.0)
        dress += place("WindowShutters_Wide_Round_Open", sloc,
                       SIDE_OUT_RZ[sd], objs)
        sloc, _ = bay_loc(sd, 4, W, D, 0.0)
        dress += place("WindowShutters_Thin_Round_Open", sloc,
                       SIDE_OUT_RZ[sd], objs)
    gab = shop_gables(objs, W, D, 3, 2)
    seg = W / 3.0
    fl = flues(objs, W, D, [(-W / 2.0 + seg * (i + 0.5), 1.9)
                            for i in range(3)], 2)
    boards = list(dress)
    gantry = sign_gantry(objs, boards, D, 2)
    sig = signature(objs, 2)
    return {"nave_m": [W, D], "storeys": 1, "dy": FRONT_Y + D / 2.0,
            "door_x": DOOR_X, "dress": boards + sig, "lights": [],
            "anvil": [], "coals": [], "hood": [], "gantry": gantry,
            "leanto": [], "pad": [], "gables": gab, "flues": fl,
            "shopfront": [], "yard": [], "iron": [], "plinth": [],
            "ground": "dirt", "n_leaves": len(SHOP_BAYS),
            "walls": "uneven brick, one storey, three shops",
            "height_m": round(STOREY + FLUE_H + 0.30, 4)}


def workshop_t3(objs):
    """TIER 3 - THE GUILDHALL OF CRAFTS. "The crafts have a hall. The marks on
    the walls are theirs, and the marks are good."

    TWO STOREYS ON A CUT-STONE PLINTH, on lm_workshop's own footprint - it
    grows UP, not back, because town.gd's depth of 12.0 feeds `_depth_of` and
    sets the forecourt the engine's four yard props stand in.
    `Corner_Exterior_Brick` on every corner, the pack's own
    `Roof_RoundTiles_8x12` landed by MEASUREMENT against this model's 1.0151
    overhang (FINDING THREE), THREE chimneys for content's plural, a shopfront
    with wares hung out, a covered yard down the flank, iron-bound doors, and
    a lamp.

    IT LANDS AT 13.20 m AGAINST lm_workshop's OWN 12.2474, AND THE 0.95 m
    DIFFERENCE IS EXACTLY ITS PLINTH - so the hall itself is the model's own
    two-storey height and nothing towers over the landmark it replaces."""
    wide = ("Wall_UnevenBrick_Window_Wide_Round", "Window_Wide_Round1")
    thin = ("Wall_UnevenBrick_Window_Thin_Round", "Window_Thin_Round1")
    openings = {('S', DOOR_BAY, 0): ("Wall_UnevenBrick_Door_Round", None),
                ('S', 0, 0): wide, ('S', 1, 0): wide, ('S', 3, 0): wide}
    for sd in ('W', 'E'):
        for j in (1, 4):
            openings[(sd, j, 0)] = wide
        for j in (0, 2, 5):
            openings[(sd, j, 1)] = thin
    for b in (0, 1, 2, 3):
        openings[('S', b, 1)] = thin
    before = len(objs)
    W, D = nave_box(objs, W_MODS, D_MODS, 2, "Wall_UnevenBrick_Straight",
                    "Corner_Exterior_Brick", openings)
    dloc, drz = bay_loc('S', DOOR_BAY, W, D, 0.0)
    place("DoorFrame_Round_Brick", dloc, drz, objs)
    place("Door_2_Round", dloc, drz, objs)
    dress = []
    for sd in ('W', 'E'):
        for j in (1, 4):
            sloc, _ = bay_loc(sd, j, W, D, 0.0)
            dress += place("WindowShutters_Wide_Round_Open", sloc,
                           SIDE_OUT_RZ[sd], objs)
        for j in (0, 2, 5):
            sloc, _ = bay_loc(sd, j, W, D, STOREY)
            dress += place("WindowShutters_Thin_Round_Open", sloc,
                           SIDE_OUT_RZ[sd], objs)
    front = -D / 2.0
    top = 2.0 * STOREY
    _r, rspan, rshift = place_roof(ROOF_MOD, front, top, objs, GABLE_OVERHANG)
    place(GABLE_MOD, (0.0, front, top), 0.0, objs)
    place(GABLE_MOD, (0.0, -front, top), math.pi, objs)
    # lift the whole block onto its plinth in ONE move, then build the ground
    # work under and beside it, so nothing is left behind on the dirt.
    shift_group(objs[before:], PLINTH_H)
    pl = plinth(objs, W, D, PLINTH_H, 3)
    # the chimneys are built in the STOREY frame flues() uses, then lifted onto
    # the plinth and the upper storey in ONE measured move.
    ch = flues(objs, W, D, [(-2.1, 2.2), (1.74, -2.16), (2.3, 3.4)],
               3, h=ROOF_OVER_WALLTOP - 2.55, rgb=(0.33, 0.20, 0.16))
    shift_group(ch, PLINTH_H + STOREY)
    sf = shopfront(objs, W, D, PLINTH_H, 3)
    yd = covered_yard(objs, W, D, PLINTH_H, 3)
    iron = door_bands(objs, DOOR_X, front, z0=PLINTH_H)
    lbefore = len(objs)
    H.lamp(objs, DOOR_X + 1.42, front - 0.34, PLINTH_H)
    lights = objs[lbefore:]
    boards = []
    gantry = sign_gantry(objs, boards, D, 3)
    sig = signature(objs, 3)
    return {"nave_m": [W, D], "storeys": 2, "dy": FRONT_Y + D / 2.0,
            "door_x": DOOR_X, "dress": dress + boards + sig, "lights": lights,
            "anvil": [], "coals": [], "hood": [], "gantry": gantry,
            "leanto": [], "pad": [], "gables": [], "flues": ch,
            "shopfront": sf, "yard": yd, "iron": iron, "plinth": pl,
            "ground": "cut-stone plinth", "n_leaves": 1,
            "walls": "uneven brick on brick corners, two storeys",
            "roof_module_span_y": rspan, "roof_shift_y": rshift,
            "height_m": round(PLINTH_H + top + ROOF_OVER_WALLTOP, 4)}


BUILDERS = {"workshop_t1": workshop_t1, "workshop_t2": workshop_t2,
            "workshop_t3": workshop_t3}

# EXACTLY which `seen` groups are legitimately empty per tier, NAMED rather
# than waved through. A metric over zero objects must never read green.
EXPECTED_EMPTY = {
    "workshop_t1": {"gables", "flues", "shopfront", "yard", "iron", "plinth"},
    "workshop_t2": {"anvil", "coals", "hood", "shopfront", "yard", "iron",
                    "plinth", "pad", "leanto", "light"},
    "workshop_t3": {"anvil", "coals", "hood", "pad", "leanto", "gables"},
}
GROUP_TAGS = ("anvil", "coals", "hood", "gantry", "leanto", "pad", "gables",
              "flues", "shopfront", "yard", "plinth", "iron", "light", "dress")
# WHICH VIEW EACH GROUP IS ASKED FROM, and why. Asking a thing from a camera it
# cannot face reds a correct build; asking everything dead front is how the
# watermill's weir shipped invisible.
ASK_FROM = {
    "anvil":     ("front", 0.0, 10.0),       # open to the street at t1
    "coals":     ("front", 0.0, 34.0),       # RECESSED - a low cam sees the lip
    "hood":      ("front", 0.0, 10.0),
    "gantry":    ("front", 0.0, 10.0),       # it exists to face the street
    "leanto":    ("front", 0.0, 10.0),
    "pad":       ("front", 0.0, 10.0),
    "gables":    ("front", 0.0, 10.0),       # three street gables - the t2 read
    "flues":     ("three_quarter", 38.0, 14.0),
    "shopfront": ("front", 0.0, 10.0),
    "yard":      ("side", 90.0, 6.0),        # down the +x flank
    "plinth":    ("side", 90.0, 6.0),        # edge-on from front
    "iron":      ("front", 0.0, 10.0),
    "light":     ("front", 0.0, 10.0),
    "dress":     ("three_quarter", 38.0, 14.0),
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
    grp = {t: (meta.pop(t, None) or []) for t in GROUP_TAGS
           if t not in ("light", "dress")}
    grp["light"] = meta.pop("lights", None) or []
    grp["dress"] = meta.pop("dress", None) or []
    mn, mx, _ = G.world_bounds(objs)
    body_w, body_d = meta["nave_m"]
    front_line = round(-body_d / 2.0 + dy, 4)
    leaves = [o for o in objs if o.name.startswith("Door_2_Round")]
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
            "front_line = -body_d/2 + dy and every builder returns dy = "
            "FRONT_Y + body_d/2, so this subtraction is FRONT_Y whatever the "
            "geometry does. Inherited from granarygen via watermillgen and "
            "KEPT because it catches a builder computing dy differently, but "
            "it is NOT the facade pin. Gate 3b (the authored leaf's measured "
            "Y) and gate 5 (the banner support) are what can fail."),
        "dims_m": [round(mx.x - mn.x, 4), round(mx.y - mn.y, 4),
                   round(mx.z - mn.z, 4)],
        "bounds_lo": [round(v, 4) for v in mn],
        "bounds_hi": [round(v, 4) for v in mx],
        "base_dz_m": round(mn.z, 4),
        "front_edge_y_m": round(mn.y, 4),
        "n_obj": len(objs),
        "n_tri": sum(len(o.data.polygons) for o in objs if o.type == 'MESH'),
        "n_by_group": {t: len(grp[t]) for t in GROUP_TAGS},
        "door_leaf_x": leaf_spans, "door_leaf_y": leaf_y,
        "model_top_m": MODEL_TOP,
        "top_over_model_m": round(mx.z - MODEL_TOP, 4),
    })
    # 1. THE FRONT LINE - kept, and declared tautological above.
    if abs(front_line - FRONT_Y) > 0.01:
        errs.append("%s FRONT DRIFT: street wall at y %0.4f, contract %0.2f"
                    % (key, front_line, FRONT_Y))
    # 2. THE PLOT, lm_workshop's own box on BOTH horizontal axes, no
    #    exemptions. town.gd's depth 12.0 feeds _depth_of, which places the
    #    forecourt the engine's four yard props stand in, and _width_of 9.952
    #    places the timber stack at x +-7.576.
    if mn.x < -PLOT_X - 0.01 or mx.x > PLOT_X + 0.01:
        errs.append("%s EXCEEDS PLOT IN X: %0.4f..%0.4f, lm_workshop's own "
                    "+-%0.4f - the engine's timber stack stands at +-7.576 and "
                    "its yard props at x -3.5..+3.2"
                    % (key, mn.x, mx.x, PLOT_X))
    if mn.y < PLOT_Y_FRONT - 0.02 or mx.y > PLOT_Y_BACK + 0.02:
        errs.append("%s EXCEEDS PLOT IN Y: %0.4f..%0.4f, lm_workshop's own "
                    "%0.4f..%0.4f" % (key, mn.y, mx.y, PLOT_Y_FRONT,
                                      PLOT_Y_BACK))
    # 3. THE AUTHORED DOOR LEAF. INVERTED FOR t1 BY SPEC: content's t1 is a
    #    lean-to with no walls, and a door leaf standing in open air is the
    #    exact fault this inversion exists to catch.
    if key == "workshop_t1":
        if leaves:
            errs.append("%s SPEC BREACH: %d door leaf(s) on an OPEN LEAN-TO - "
                        "content's t1 has no walls and its t2 crier is what "
                        "announces roofs arriving" % (key, len(leaves)))
    else:
        if not leaves:
            errs.append("%s RED ON EMPTY: no Door_2_Round leaf placed at all"
                        % key)
        else:
            hit = [s for s in leaf_spans
                   if abs(s[0] - LEAF_X[0]) <= 0.05
                   and abs(s[1] - LEAF_X[1]) <= 0.05]
            if not hit:
                errs.append("%s AUTHORED DOOR LEAF MISSING IN X: leaves at %s, "
                            "lm_workshop's own %0.4f..%0.4f"
                            % (key, leaf_spans, LEAF_X[0], LEAF_X[1]))
            # 3b. *** THE GATE THAT PINS THE FACADE. *** A leaf at the right x
            #     on the wrong wall passes 3 and fails here.
            hity = [s for s in leaf_y
                    if abs(s[0] - LEAF_Y[0]) <= 0.05
                    and abs(s[1] - LEAF_Y[1]) <= 0.05]
            if not hity:
                errs.append("%s AUTHORED DOOR LEAF MISSING IN Y: leaves at %s, "
                            "lm_workshop's own %0.4f..%0.4f - the door is on "
                            "the wrong plane, so the facade has MOVED"
                            % (key, leaf_y, LEAF_Y[0], LEAF_Y[1]))
    if len(leaves) != meta["n_leaves"]:
        errs.append("%s LEAF COUNT: %d placed, %d declared"
                    % (key, len(leaves), meta["n_leaves"]))
    # 3c. THE LEAF MODULE'S OWN ARITHMETIC, ASSERTED NOT COPIED. lm_workshop's
    #     leaf span must be granarygen's unrotated span plus the bay centre.
    want = (GR_LEAF_UNROT[0] + DOOR_X, GR_LEAF_UNROT[1] + DOOR_X)
    if abs(want[0] - LEAF_X[0]) > 0.002 or abs(want[1] - LEAF_X[1]) > 0.002:
        errs.append("%s CONTRACT ARITHMETIC BROKEN: granarygen's unrotated "
                    "Door_2_Round %0.4f..%0.4f at bay %0.2f gives "
                    "%0.4f..%0.4f, but lm_workshop's own leaf is %0.4f..%0.4f "
                    "- the no-offset claim in the header is FALSE"
                    % (key, GR_LEAF_UNROT[0], GR_LEAF_UNROT[1], DOOR_X,
                       want[0], want[1], LEAF_X[0], LEAF_X[1]))
    # 4. THE GROUND. 0.012: the MegaKit's own modules dip ~7 mm below origin.
    if abs(meta["base_dz_m"]) > 0.012:
        errs.append("%s PIVOT DRIFT: base z %0.4f not on the ground"
                    % (key, meta["base_dz_m"]))
    # 5. *** THE BANNER SUPPORT GATE - FINDING ONE, AND IT IS THE GATE THIS
    #    *** FILE EXISTS TO ADD. *** town.gd hangs a livery banner with its
    #    trim bar at ground + 4.80, at x +-2.4, 0.25 m proud of the front face,
    #    AT EVERY TIER. Measure that something of this mesh actually reaches
    #    that height near BOTH x, or the banner floats in open air - which is
    #    what a tier-1 lean-to would have shipped.
    sup = {}
    for sx in (-BANNER_X, BANNER_X):
        best = None
        for o in objs:
            if o.type != 'MESH':
                continue
            omn, omx, _ = G.world_bounds([o])
            if omx.x < sx - BANNER_TOL_X or omn.x > sx + BANNER_TOL_X:
                continue
            if omn.y > FRONT_Y + 0.05:       # must be at or proud of the face
                continue
            if best is None or omx.z > best:
                best = omx.z
        sup["x%+0.1f" % sx] = None if best is None else round(best, 4)
    meta["banner_support_top_z"] = sup
    meta["banner_support_needed_z"] = BANNER_TOP
    for k2, v2 in sup.items():
        if v2 is None:
            errs.append("%s BANNER SUPPORT RED ON EMPTY: nothing of this mesh "
                        "stands within %0.2f m of %s at or proud of the front "
                        "face - town.gd hangs _livery_banner there at EVERY "
                        "tier" % (key, BANNER_TOL_X, k2))
        elif v2 < BANNER_TOP - BANNER_TOL_Z:
            errs.append("%s BANNER WOULD FLOAT at %s: tallest support reaches "
                        "%0.3f m, town.gd's _livery_banner trim bar is at "
                        "%0.2f m - the cloth and its iron bar would hang in "
                        "open air" % (key, k2, v2, BANNER_TOP))
    # 6. THE WEAR, GATED AS SPEC rather than trusted to the builders, off
    #    content's own nouns tier by tier.
    if key == "workshop_t1":
        if not grp["leanto"]:
            errs.append("%s RED ON EMPTY: no lean-to - content's t1 is 'a "
                        "lean-to forge'" % key)
        if not grp["anvil"]:
            errs.append("%s RED ON EMPTY: no anvil - content's t1 is 'an "
                        "anvil on a stump'" % key)
        if not grp["coals"]:
            errs.append("%s RED ON EMPTY: no coal bed - content's t1 is 'a "
                        "glowing coal bed'" % key)
        if grp["plinth"] or grp["gables"] or grp["shopfront"] or grp["yard"]:
            errs.append("%s SPEC BREACH: t1 carries a plinth/gables/shopfront/"
                        "yard - it is an open lean-to" % key)
        if meta["storeys"] != 0:
            errs.append("%s SPEC BREACH: t1 has walled storeys - content's t1 "
                        "is a lean-to" % key)
    if key == "workshop_t2":
        if not grp["gables"]:
            errs.append("%s RED ON EMPTY: no separate shop roofs - content's "
                        "t2 crier is 'a roof each'" % key)
        if len(grp["flues"]) < 2:
            errs.append("%s RED ON EMPTY: %d flue objects - content's t2 is "
                        "'several workshops trailing smoke', PLURAL"
                        % (key, len(grp["flues"])))
        if meta["n_leaves"] < 3:
            errs.append("%s SPEC BREACH: %d doors - content's t2 is 'a sign "
                        "over each door' on 'several workshops'"
                        % (key, meta["n_leaves"]))
        if grp["plinth"] or grp["shopfront"] or grp["yard"]:
            errs.append("%s SPEC BREACH: t2 carries t3's plinth/shopfront/yard"
                        % key)
        if meta["storeys"] != 1:
            errs.append("%s SPEC BREACH: t2 is not one storey" % key)
    if key == "workshop_t3":
        if not grp["plinth"]:
            errs.append("%s RED ON EMPTY: no plinth - content's t3 is 'a big "
                        "stone workshop hall'" % key)
        if len(grp["flues"]) < 4:
            errs.append("%s RED ON EMPTY: %d chimney objects - content's t3 "
                        "says 'chimneys', PLURAL, and the landmark carries "
                        "exactly one" % (key, len(grp["flues"])))
        if not grp["shopfront"]:
            errs.append("%s RED ON EMPTY: no shopfront - content's t3 is 'a "
                        "shopfront with wares hung out'" % key)
        if not grp["yard"]:
            errs.append("%s RED ON EMPTY: no covered yard - content's t3 is "
                        "'a covered yard'" % key)
        if grp["gables"]:
            errs.append("%s SPEC BREACH: t3 carries t2's separate shop roofs - "
                        "content's t3 is ONE hall" % key)
        if meta["storeys"] != 2:
            errs.append("%s SPEC BREACH: t3 is not two storeys - it must land "
                        "on lm_workshop's own two-storey height" % key)
    # 7. *** THE LIGHT GATE, INVERTED FROM THE WATERMILL'S AND ARGUED IN THE
    #    *** HEADER. *** Content gives the GLOW TO TIER 1 here, explicitly.
    want_light = LIGHT_SPEC[key]
    if want_light and not grp["light"]:
        errs.append("%s RED ON EMPTY: no light, and LIGHT_SPEC requires one - "
                    "t1 because content's own noun is 'a GLOWING coal bed', "
                    "t3 because its shopfront has wares hung out for trade"
                    % key)
    if not want_light and grp["light"]:
        errs.append("%s SPEC BREACH: %d light objects - content gives t2 "
                    "'trailing smoke', not glow; the forges are under roofs"
                    % (key, len(grp["light"])))
    # 8. THE COALS AND THE LIGHT ARE NOT INTERCHANGEABLE. t1 must have BOTH;
    #    t3 must have a light and NO coal bed (its forges are indoors).
    if key == "workshop_t1" and grp["coals"] and not grp["light"]:
        errs.append("%s COALS WITHOUT GLOW: a coal bed that throws no light "
                    "is not 'glowing'" % key)
    if key == "workshop_t3" and grp["coals"]:
        errs.append("%s SPEC BREACH: t3 carries an open coal bed - a "
                    "guildhall's forges are indoors and this is an exterior "
                    "ladder" % key)
    if not grp["dress"]:
        errs.append("%s RED ON EMPTY: builder returned no dressing group" % key)
    if not grp["gantry"]:
        errs.append("%s RED ON EMPTY: no sign gantry - FINDING ONE, the "
                    "engine's banner needs a post at every tier" % key)
    return objs, meta, grp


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
    root = os.path.join(a.repo, "renders", "art", "town", "workshop")
    glbdir = os.path.join(a.repo, "assets", "buildings")
    os.makedirs(root, exist_ok=True)
    rep = {"when_ct": "29 Nov 2026 00:3x-01:xx CST", "tiers": {}, "errors": [],
           "px": a.px, "growth": "monotonic",
           "why_monotonic": (
               "every step grows in BOTH height and richness: an open lean-to "
               "whose tallest member is its 4.95 m sign post -> a three-shop "
               "row at ~7.3 m to the flue pots -> a two-storey hall on a "
               "0.95 m cut-stone plinth at 13.20 m. THE t1 FIGURE IS A THIN "
               "POST AND IS DECLARED AS SUCH: the shed roof itself is only "
               "~3.84 m, so what carries the t1 -> t2 read at a glance is the "
               "SILHOUETTE ladder, not the height ladder. ladder_gate "
               "measures both, which is why this is said here rather than "
               "left for the sheet to imply."),
           "finding_1_the_engine_hangs_a_banner_this_mesh_must_support": {
               "where": ("town.gd:2041-2047, the lm_workshop dressing arm, "
                         "ends _livery_banner(front + side*2.4 + f*0.25, yaw, "
                         "lv, g + 4.8); _livery_banner puts a 1.1 x 2.6 m "
                         "cloth with its top at top_y and an iron trim bar AT "
                         "top_y = ground + 4.8."),
               "the_fault_it_would_have_shipped": (
                   "a tier-1 smith's shed ~3.84 m tall leaves that banner and "
                   "its trim bar floating about a metre above the roof with "
                   "nothing behind them, at EVERY plot this landmark lands "
                   "on."),
               "the_art_side_answer": (
                   "every tier carries a sign gantry - a timber post at BOTH "
                   "x -2.4 and +2.4, 0.30 m proud of the front face, rising to "
                   "4.95 m with a cross-arm AT 4.80. Both sides are built "
                   "because town.gd's `side` sign is yaw-derived per plot and "
                   "is not knowable from the art side."),
               "and_it_is_gated": (
                   "gate 5 measures, per tier, the tallest mesh standing "
                   "within 0.35 m of x +-2.4 at or proud of the front face, "
                   "and reds if it does not reach 4.80. RED ON EMPTY if "
                   "nothing is there at all."),
               "it_is_also_contents_own_noun": (
                   "t2's see line is 'a sign over each door', so the gantry is "
                   "not a fixture invented for the engine's convenience."),
               "no_gd_change_is_required_by_this": True},
           "finding_2_the_wood_pile_and_workbench_are_the_engines": {
               "the_props": ("the same arm yards Workbench, Workbench_Drawers, "
                             "Crate_Wooden and Barrel at front + f*3.2, i.e. "
                             "3.2 m forward of the front face - OUTSIDE this "
                             "plot's -7.0151 roof edge, so measured: no "
                             "collision with any tier."),
               "the_pile": ("_timber_stack(p + side*(_width_of(key)*0.5 + "
                            "2.6)) with _width_of('lm_workshop') = 9.952 "
                            "stands at x +-7.576, clear of this plot's "
                            "+-4.976."),
               "so_what_is_not_built": (
                   "content's t2 names 'a stacked wood pile' AND THE ENGINE "
                   "ALREADY BUILDS IT. No tier authors one; a second pile "
                   "inside the footprint is the watermill's second-wheel "
                   "fault. Not claimed, not built.")},
           "finding_3_gr_place_roof_cannot_land_this_family": {
               "what": ("granarygen.place_roof targets body_front_y - "
                        "GABLE_OVERHANG with GABLE_OVERHANG hard-coded to "
                        "0.854, lm_granary's own figure."),
               "why_it_is_wrong_here": (
                   "lm_workshop's Roof_RoundTiles_8x12 overhangs the front "
                   "wall by 1.0151 (roof front edge +7.0151 against a body "
                   "front at +6.0). Calling Gr's lander would have pulled the "
                   "roof 161 mm streetward and shipped it as a silent facade "
                   "drift that a body gate would then have been blamed for."),
               "the_fix": ("this file carries its own place_roof taking the "
                           "overhang as an ARGUMENT. Caught by READING the "
                           "helper, before the first render. The next family "
                           "in this series will hit it too."),
               "back_overhang_for_the_record": BACK_OVERHANG},
           "contract": {"front_line_y_m": FRONT_Y, "door_x_m": DOOR_X,
                        "door_bay_index": DOOR_BAY,
                        "leaf_module": "Door_2_Round (NOT Door_4_Round)",
                        "authored_leaf_x_m": list(LEAF_X),
                        "authored_leaf_y_m": list(LEAF_Y),
                        "plot_x_half": PLOT_X,
                        "plot_y": [PLOT_Y_FRONT, PLOT_Y_BACK],
                        "gable_overhang_m": GABLE_OVERHANG,
                        "model_top_m": MODEL_TOP,
                        "wall_top_m": WALL_TOP,
                        "body_depth_m": float(D_MODS) * GRID,
                        "body_width_m": float(W_MODS) * GRID,
                        "why_door_x_is_plus_one": (
                            "lm_workshop's DoorFrame_Round_Brick.015 spans x "
                            "0.1959..1.799, centre 0.99745 -> bay centre +1.0. "
                            "On W_MODS 4 (bay centres -3,-1,+1,+3) that is bay "
                            "index 2 - not the watermill's 1."),
                        "why_leaf_takes_no_offset": (
                            "lm_workshop's Door_2_Round.002 spans x "
                            "0.9573..2.0728 = granarygen's measured unrotated "
                            "span (-0.0427..1.0728) PLUS EXACTLY 1.0. Gate 3c "
                            "asserts that arithmetic rather than trusting it."),
                        "why_t3_grows_up": (
                            "town.gd's depth 12.0 feeds _depth_of, which sets "
                            "the forecourt the engine's four yard props stand "
                            "in, and _width_of 9.952 places the timber stack. "
                            "t3 lands at 13.20 m against lm_workshop's own "
                            "12.2474 - the 0.95 m difference is EXACTLY its "
                            "plinth, so the hall itself is the model's own "
                            "two-storey height.")},
           "light_spec": LIGHT_SPEC,
           "light_spec_argument": (
               "INVERTED FROM THE WATERMILL'S. t1 lit because content's own "
               "noun is 'a glowing coal bed' - the only tier whose light "
               "content names at all. t2 dark because content gives it "
               "'trailing smoke' and not glow, and the forges are under roofs "
               "now. t3 lit, AND THIS ONE IS ARGUED FROM MR. E'S WEAR RULE "
               "RATHER THAN FROM A CRIER, which is a weaker warrant and is "
               "said so: a guildhall with wares hung out is open for trade. If "
               "that reading is wrong the fix is one line in LIGHT_SPEC and no "
               "geometry moves."),
           "see_through_cap": SEE_THROUGH_CAP,
           "see_through_cap_note": (
               "t1's 0.55 is LOOSE ON PURPOSE and is therefore a WEAK gate: an "
               "open-sided lean-to is mostly holes, which is content's whole "
               "t1 claim. What carries t1 is the `seen` moved-pixel test on "
               "the anvil, the coal bed and the lean-to frame, plus the "
               "open-front row count. t2's 0.30 is LOOSER THAN t3's 0.22 "
               "BECAUSE the gaps between its three shop gables are real holes "
               "and are meant to be."),
           "what_content_names_and_this_mesh_does_not_carry": [
               "'a stacked wood pile' (t2) - the engine builds it. FINDING 2.",
               "the smith 'who has opinions about it' (t1 crier) - a body, "
               "not a building, and not on this row.",
               "'the marks on the walls are theirs' (t3 crier) - guild marks "
               "read at desk distance on an icon, not at stream distance on a "
               "13 m hall. The three sign boards and the hung wares carry the "
               "'made here, marked here' read; the marks are NOT claimed.",
               "the INTERIOR forges of t2 and t3 - exterior ladder. t1's forge "
               "IS meshed, because content's t1 has no walls and the street "
               "looks straight in under the eave."],
           "lattice": (
               "lm_workshop carries FIVE Wall_Plaster_WoodGrid. NO tier here "
               "places it; the upper bays take backed windows under the "
               "companion rule. This does not fix the landmark - that defect "
               "is still open and still this lane's.")}

    for key in keys:
        G.purge()
        H._PROTO.clear()
        scene, eng = T.scene_setup(a.resx, a.resy)
        objs, meta, grp = build(key, a.px, rep["errors"])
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

        # ---- the "is it actually VISIBLE" gates. `seen` renders with and
        # without through ONE camera and counts the pixels that MOVED, so the
        # renderer does the occlusion. EACH GROUP IS ASKED FROM THE VIEW IT
        # FACES (ASK_FROM): asking the covered yard dead front would red a
        # correct build, and asking the RECESSED coal bed from a low camera
        # would red a bed the street can plainly see.
        hero_h = {k: vrep[k]["hero_h_px"] for k in vrep}
        for tag in GROUP_TAGS:
            view, az0, el0 = ASK_FROM[tag]
            floor, hfrac = FLOORS[tag]
            href = hero_h.get(view, hero_h.get("front", 0))
            hfloor = max(6, int(hfrac * href))
            T.aim_cam(cam, cam_d, pts, center, radius, az0, el0, a.resx, a.resy)
            s = seen(scene, grp[tag], os.path.join(outd, "_%s_w.png" % tag),
                     os.path.join(outd, "_%s_n.png" % tag))
            s["hero_h_px"] = href
            s["h_floor_derived"] = hfloor
            s["asked_from"] = view
            s["asked_az_el"] = [az0, el0]
            meta["%s_seen" % tag] = s
            if s.get("red_on_empty"):
                if tag not in EXPECTED_EMPTY[key]:
                    rep["errors"].append(
                        "%s %s SEEN RED ON EMPTY - the group is empty and is "
                        "NOT in EXPECTED_EMPTY, so a metric over zero objects "
                        "was about to read green" % (key, tag))
            elif s["px"] < floor:
                rep["errors"].append(
                    "%s %s NOT SEEN: %d px moved from %s, floor %d - the "
                    "piece is present and invisible"
                    % (key, tag, s["px"], view, floor))
            elif s["h_px"] < hfloor:
                rep["errors"].append(
                    "%s %s NOT LEGIBLE: only %d px tall from %s, floor %d "
                    "(%0.2f of the hero's %d)"
                    % (key, tag, s["h_px"], view, hfloor, hfrac, href))
            for junk in ("_%s_w.png" % tag, "_%s_n.png" % tag):
                try:
                    os.remove(os.path.join(outd, junk))
                except Exception:
                    pass

        # ---- CAN YOU SEE INTO THE SHED? t1's whole claim is NO WALLS and a
        # forge inside. A board roof dropped to the ground, or an anvil walled
        # in, would pass every size gate above and show no opening at all. So
        # t1 is rendered dead front, subject alone, and the OPEN BAND under the
        # eave is measured directly.
        if key == "workshop_t1":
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
                ymid0 = y0 + int((y1 - y0) * 0.45)
                ymid1 = y0 + int((y1 - y0) * 0.86)
                band = al[ymid0:ymid1 + 1, x0:x1 + 1]
                if band.size:
                    cov = band.mean(axis=1)
                    openrows = int((cov < 0.55).sum())
                    openfrac = float(round(openrows / float(band.shape[0]), 4))
            meta["open_front"] = {"open_rows": openrows,
                                  "open_row_frac": openfrac,
                                  "band_note": (
                                      "rows 45%-86% down the silhouette: under "
                                      "the eave and above the pad. The 30% "
                                      "start watermillgen used would sit in "
                                      "this shed's ROOF, because the 4.95 m "
                                      "sign post makes the silhouette much "
                                      "taller than the shed - the band is "
                                      "moved for that reason and not to make "
                                      "a number pass."),
                                  "red_on_empty": len(ys) == 0}
            if len(ys) == 0:
                rep["errors"].append("%s OPEN FRONT RED ON EMPTY: silhouette "
                                     "is blank" % key)
            elif openrows < 8:
                rep["errors"].append(
                    "%s NOT AN OPEN LEAN-TO: only %d open rows under the eave "
                    "- a shed you cannot see into is a shack with walls, and "
                    "'a lean-to forge' is content's whole t1 claim"
                    % (key, openrows))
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
        gnd = T.ground_plane(total + 5.0, 30.0, cx=total / 2.0)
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
        # CAPTIONS ARE LENGTH-CHECKED: at scale 2 a glyph is 12 px wide, and
        # the chapel spent two passes blaming its camera for a 160-char line.
        HEADER = [
            "BELLMIRE - THE WORKSHOP, TIER 1 TO 3. EXTERIOR ONLY. ONE PIVOT, ONE CAMERA, ONE ORTHO SCALE.",
            "HERO = KAYKIT KNIGHT, IDLE FRAME 1, 2.453 M TO THE HELMET. PACK STOREY 3.1227 M.",
            "STREET WALL FIXED AT Y -6.0 ON ALL THREE - LM_WORKSHOP'S OWN LINE. THE DOOR NEVER MOVES.",
            "AUTHORED LEAF DOOR_2_ROUND X 0.9573..2.0728, Y -6.1272..-5.8663 - BOTH AXES GATED.",
            "ROOF FRONT OVERHANG 1.0151 = LM_WORKSHOP'S OWN 8X12. GRANARYGEN'S 0.854 WOULD DRIFT IT 161MM.",
            "WEAR: AN OPEN LEAN-TO FORGE -> A ROW WITH A ROOF EACH -> A STONE HALL, CHIMNEYS, A YARD.",
            "T1 HAS NO WALLS AND NO DOOR BY SPEC - CONTENT'S T2 CRIER IS WHAT ANNOUNCES ROOFS.",
            "ALL THREE HOLD LM_WORKSHOP'S 12.0 M DEPTH, SO THE ENGINE'S YARD PROPS KEEP THEIR FORECOURT.",
            "THE ENGINE HANGS A LIVERY BANNER AT 4.8 M - EVERY TIER HAS A POST AT X +-2.4 TO HOLD IT.",
            "THE WOOD PILE AND THE WORKBENCH ARE TOWN.GD'S - NO TIER AUTHORS THEM.",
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
            yy = h - 78 + i * 20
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
    print("WORKSHOPGEN " + json.dumps({"verdict": rep["verdict"],
                                       "errors": rep["errors"],
                                       "tiers": {k: [v.get("dims_m"),
                                                     v.get("n_tri"),
                                                     v.get("glb_mb")]
                                                 for k, v in rep["tiers"].items()}}))


if __name__ == "__main__":
    main()
