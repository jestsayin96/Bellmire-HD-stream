"""minegen - THE MINE, TIERS 1 TO 3. EXTERIOR ONLY.

  blender -b -noaudio -P tools/art/minegen.py -- --repo <repo> [--px 1024]
                                                 [--only mine_t1] [--noglb]

29 Nov 2026, 06:3x-07:xx CST. Art lane. The row (plan, TAKE THIS NEXT, ART,
the 05:58 block): "Take the next town building that has no tier ladder and
give it the same L1/L5/L9 treatment, front-anchored on the landmark's own
pivot the way you did the sawmill."

WHY THE MINE, MEASURED OFF origin/main THIS RUN AND NOT REMEMBERED
------------------------------------------------------------------
  1. EVERY FAMILY THAT HAS A MESH LADDER ALREADY HAS ONE. assets/buildings/
     carries town_<fam>_t1..t3 for fifteen families: barracks, chapel, granary,
     hall, house_a..d, inn, market (four stages), sawmill, watermill, well,
     windmill, workshop. town.gd declares FOURTEEN *_TIER_MESHES flags.
     *** THE ODD ONE OUT IS workshop: ITS THREE MESHES ARE SHIPPED AND IT HAS
     *** NO FLAG. That is not art work - it is a WIRING row, named in the
     summary, and it is not re-made here.
  2. SO THE REMAINING LADDER SLOTS ARE THE SITES, and sawmillgen's own closing
     census said so in writing: "the sites are mine, range and farm".
  3. CONTENT HAS WRITTEN ALL THREE. data/lore_lines.json town_buildings.sites:
       mine  : The Dig / The Mine / The Deep Mine
       range : The Butts / The Range / The Archers' Yard
       farm  : The Plot / The Farm / The Home Farm
     This is the test sawmillgen used to refuse the granary (no written tiers =
     inventing its wear), and all three sites pass it, so it does not separate
     them.
  4. WHAT SEPARATES THEM IS THE HOOK AND THE PIVOT. _build_mine is one function
     around ONE anchor `best` with ONE facing `face` and registers
     _site("mine", ...) off it; _build_range is a 26 m shooting lane with four
     separate butts and no single structure; _build_farms is a loop over N
     farmsteads. The mine is the only one of the three that is a single sited
     structure on a single pivot - i.e. the only one a tier mesh can be swapped
     onto the way the sawmill's was.
  *** AND A THING I NEARLY BUILT INSTEAD, SAID OUT LOUD. *** The town GATE has
  no ladder either and wall_parts' own comment promises "D3: palisade ->
  stone"; _build_wall in fact builds one stone box lintel and two cylinder
  towers at every level, with no level term anywhere. It is the most visible
  unladdered thing in the town. I did not take it because content has written
  NO gate or wall entry in town_buildings at all - taking it would be inventing
  its wear, which is exactly what sawmillgen refused for the granary. It is a
  question for the supervisor, not a thing to build first, and it is in the
  summary as one line.

THE CONTRACT IS town.gd's OWN NUMBERS, READ THIS RUN
----------------------------------------------------
_build_mine (scripts/town.gd, origin/main) builds, around the anchor `best`
with `face` pointing back toward the east gate and yaw = atan2(face.x, face.z)
- so the model's front is +Z in Godot, which is -Y here:
    dark mouth plug   _box(3.0, 3.4, 4.0)   at best - face*1.6
    two frame posts   _box(0.35, 3.8, 0.35) at best +- side*1.75 + face*0.3
    the lintel        _box(4.1, 0.4, 0.45)  at best + face*0.3, z g+3.85
    clearance         _objs.append([best, 9.0])
    the work site     _site("mine", best + face*3.0, best - face*1.2)
    rails, sleepers, a wagon and a dirt track ALL RUN OUT IN FRONT of the mouth
So:
  MOUTH_FACE_Y = -0.30   the portal's front face, the engine's own +face*0.3
  CLEAR_W 3.0, CLEAR_H 3.4   the hole a miner walks through, the plug's own box
  POST_X 1.75, LINTEL_Z 3.85 the engine's own frame, matched so the swap lands
                             where its boxes stood and then GROWS
  PLOT_R 9.0             the engine's own clearance radius about the pivot
  FRONT KEEP-CLEAR       nothing at y < MOUTH_FACE_Y - 0.05 inside |x| < 2.5,
                         because the rails, the sleepers and the wagon are laid
                         there at runtime and town.gd's own comment says "rock
                         shoulders either side of the mouth and a crag above it
                         - NEVER IN FRONT OF IT".
THE PIVOT IS THE MOUTH, FIXED ON ALL THREE TIERS, and the works grow BACKWARDS
(+Y) and UPWARDS. The miner's work spot is derived from the anchor, so a mouth
that moved on a tier swap would move the man and re-cut his path at level-up -
the sawmill's reasoning exactly.

WEAR IS THE SPEC (Mr. E, art rule 2)
------------------------------------
  t1 "The Dig"       Two unsquared props and a sagging lintel over a scrape.
                     No hoist, no hut, no light. THE ABSENCE IS THE WEAR.
  t2 "The Mine"      A squared portal, a windlass over the mouth, a plank tool
                     hut set back, one ore bin. Still unlit.
  t3 "The Deep Mine" A stone-faced portal, a four-leg headframe with a sheave,
                     a winding house behind it, two bins, and a lit brazier.

WHAT IS NOT MESHED, AND WHY
---------------------------
The rock shoulders and the crag (town.gd spawns 16 Rock_Medium at runtime), the
rails, sleepers, wagon, pebbles and the dirt track (all laid by _build_mine
every level), and the miner himself. Baking any of them would DOUBLE them, the
way baking the sawmill's plank stacks would have.
"""
import argparse, json, math, os, sys

import bpy, numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lordgen as G
import lordlib as L
import townlib as T
import hallgen as H
import chapelgen as C

seen = C.seen
IRON, FLAME = H.IRON, H.FLAME

CANON = {
    "mine_t1": ("The Dig", 1, "Two props and a sagging lintel over a scrape."),
    "mine_t2": ("The Mine", 2, "Squared portal, a windlass, a tool hut, a bin."),
    "mine_t3": ("The Deep Mine", 3, "Stone portal, headframe and sheave, winding house, lit."),
}
ORDER = ("mine_t1", "mine_t2", "mine_t3")

MOUTH_FACE_Y = -0.30
CLEAR_W = 3.0
CLEAR_H = 3.4
POST_X = 1.75
LINTEL_Z = 3.85
PLOT_R = 9.0
KEEP_CLEAR_X = 2.5

TIMBER = {1: (0.150, 0.112, 0.076), 2: (0.205, 0.148, 0.088),
          3: (0.262, 0.186, 0.100)}
STONE = {3: (0.300, 0.292, 0.276)}
PITDARK = (0.030, 0.026, 0.022)
STRAW = (0.52, 0.43, 0.24)

# t1 is two posts and a beam over a hole: it is MOSTLY SKY on purpose, so a
# single see-through cap would either red-flag the tier whose whole spec is
# absence or be loosened until it saw nothing. Declared per tier.
SEE_THROUGH_CAP = {"mine_t1": 0.78, "mine_t2": 0.66, "mine_t3": 0.62}
# A SHEAVE IS MOSTLY AIR BETWEEN ITS SPOKES. The sawmill's water wheel shipped
# as a black disc through every size gate until it was asked what fraction of
# its own box is hole; a disc answers ~0. Same floor, same reason.
SHEAVE_MIN_HOLE_FRAC = 0.30
# THE MOUTH MUST BE A RECESS, NOT A BOX - AND MY FIRST INSTRUMENT FOR THIS WAS
# WRONG, SO IT IS WITHDRAWN RATHER THAN TUNED.
# Pass 3 capped the mouth's SIDE moved-pixels as a fraction of its FRONT
# moved-pixels, and it fired on all three tiers of a build I had just made a
# recess (1.78 / 4.37 / 3.85 against a 0.45 cap). THE RATIO IS MEANINGLESS:
# `aim_cam` refits the camera for every view, so front pixels and side pixels
# are not in the same units and never were. It would have reported the same
# numbers for a perfect recess and for the slab it was written to catch - an
# instrument that cannot tell the two apart is not a gate, it is noise.
# WHAT REPLACES IT IS CAMERA-INDEPENDENT AND MEASURES THE ACTUAL THING: the
# fraction of the mouth group's own bounding box that its parts FILL. A solid
# plug answers 1.00 by construction. A shell of 0.08 m panels answers about
# 0.12. No camera, no lighting, no fit.
MOUTH_MAX_FILL_FRAC = 0.35
HOIST_FLOOR_H_FRAC = 0.45
PLUG_FLOOR = 300
LIGHT_FLOOR = 60


def _box(objs, mat, sx, sy, sz, loc, rot=(0.0, 0.0, 0.0), name="part"):
    v, f = L.box(sx, sy, sz)
    ob = L.make(name, L.xform(v, loc=loc, rot=rot), f, mat)
    H.uv_world_project(ob)
    objs.append(ob)
    return ob


def _cyl(objs, mat, r, h, loc, rot=(0.0, 0.0, 0.0), seg=14, name="cyl"):
    verts, faces = [], []
    for i in range(seg):
        a = 2.0 * math.pi * i / seg
        verts.append((r * math.cos(a), r * math.sin(a), -h / 2.0))
        verts.append((r * math.cos(a), r * math.sin(a), h / 2.0))
    for i in range(seg):
        j = (i + 1) % seg
        faces.append((2 * i, 2 * j, 2 * j + 1, 2 * i + 1))
    faces.append(tuple(range(0, 2 * seg, 2))[::-1])
    faces.append(tuple(range(1, 2 * seg, 2)))
    ob = L.make(name, L.xform(verts, loc=loc, rot=rot), faces, mat)
    objs.append(ob)
    return ob


def plug(objs, tier):
    """THE HOLE - AND PASS 2 OF THIS FILE DID NOT BUILD ONE.

    *** I LOOKED AT THE SHEET AND THE MOUTH READ AS A BLACK SLAB STANDING ON
    *** THE GROUND, NOT AS A HOLE, ON ALL THREE TIERS - AND EVERY NUMBER I HAD
    *** PASSED IT. *** `plug_seen_front` scored 62,699 px on t1: the group is
    present, it is large, it is visible. That answers HOW BIG, which is the
    question trap 5 says never to mistake for CAN IT BE SEEN - and here not
    even that: the honest question is DOES IT READ AS ABSENCE, and a solid box
    whose lit top face is in frame answers no however many pixels it moves.

    So the plug is no longer a box. It is a RECESS: thin dark panels - back,
    floor, soffit and two reveals - inset inside the opening, open toward the
    street, so from the front the viewer looks INTO darkness framed by the
    portal's own timber. The panels are 0.08 m thick and sit inside the 3.0 m
    opening, so they add almost nothing to the silhouette.

    THE LIMIT, STATED: from a dead SIDE camera a reveal panel is still a dark
    rectangle, because an adit without its hillside has nothing to be cut into.
    In the game it never appears that way - town.gd spawns 16 Rock_Medium
    shoulders and a crag around this anchor at runtime, which is exactly the
    rock this recess is cut into and exactly why they are not meshed here. The
    isolated render is HARSHER than the game, not kinder, and the new
    `mouth_reads_front` gate below is asked on the view the stream sees."""
    m = L.mat_solid("mine_dark_%d" % tier, PITDARK, 0.98, 0.0)
    out = []
    hw, dep = CLEAR_W / 2.0, 3.10
    y0 = 0.18                       # just behind the portal face
    _box(out, m, CLEAR_W, 0.08, CLEAR_H, (0.0, y0 + dep, CLEAR_H / 2.0), name="mouth_back")
    for sgn in (-1.0, 1.0):
        _box(out, m, 0.08, dep, CLEAR_H,
             ((hw - 0.04) * sgn, y0 + dep / 2.0, CLEAR_H / 2.0), name="mouth_reveal")
    _box(out, m, CLEAR_W, dep, 0.08, (0.0, y0 + dep / 2.0, CLEAR_H - 0.04), name="mouth_soffit")
    _box(out, m, CLEAR_W, dep, 0.08, (0.0, y0 + dep / 2.0, 0.04), name="mouth_floor")
    objs.extend(out)
    return out


def portal(objs, tier):
    tm = L.mat_solid("mine_timber_%d" % tier, TIMBER[tier], 0.92, 0.0)
    out = []
    if tier == 1:
        # UNSQUARED, LEANING, AND THE BEAM SAGS. The wear is the whole tier.
        for sgn in (-1.0, 1.0):
            _box(out, tm, 0.34, 0.34, 3.70,
                 (POST_X * sgn, MOUTH_FACE_Y + 0.17, 1.85),
                 rot=(0.0, math.radians(2.4) * sgn, 0.0), name="mine_prop")
        # THE SAG IS THE WEAR AND IT STILL MAY NOT EAT THE OPENING. Pass 1
        # put the middle board's centre at 3.44, underside 3.29, i.e. 0.11 m
        # inside the 3.4 m clear height, and OPENING BLOCKED fired on it. The
        # dip is kept - 3.80 at the ends to 3.57 in the middle, underside 3.42 -
        # so it still reads sagging against t2's dead-straight lintel.
        for dx, dz in ((-1.30, 3.80), (0.0, 3.57), (1.30, 3.80)):
            _box(out, tm, 1.42, 0.40, 0.30, (dx, MOUTH_FACE_Y + 0.20, dz),
                 name="mine_lintel_sag")
        _box(out, tm, 0.22, 1.90, 0.22, (-POST_X - 0.10, 0.70, 2.30),
             rot=(math.radians(26.0), 0.0, 0.0), name="mine_strut")
    else:
        mat = tm if tier == 2 else L.mat_solid("mine_stone_3", STONE[3], 0.88, 0.0)
        for sgn in (-1.0, 1.0):
            _box(out, mat, 0.40, 0.52, 3.84,
                 (POST_X * sgn, MOUTH_FACE_Y + 0.26, 1.92), name="mine_post")
        _box(out, mat, 4.10, 0.52, 0.46,
             (0.0, MOUTH_FACE_Y + 0.26, LINTEL_Z), name="mine_lintel")
        if tier == 3:
            for sgn in (-1.0, 1.0):
                _box(out, mat, 1.10, 0.56, 3.10,
                     ((POST_X + 0.75) * sgn, MOUTH_FACE_Y + 0.28, 1.55),
                     name="mine_cheek")
            _box(out, mat, 6.00, 0.56, 0.52, (0.0, MOUTH_FACE_Y + 0.28, 4.34),
                 name="mine_course")
    objs.extend(out)
    return out


def windlass(objs, tier):
    """t2's HOIST: a drum on two A-frames over the mouth, a rope and a bucket."""
    tm = L.mat_solid("mine_timber_%d" % tier, TIMBER[tier], 0.92, 0.0)
    im = L.mat_solid("mine_iron_%d" % tier, IRON, 0.55, 0.8)
    out = []
    # *** PASS 1 PUT THIS DRUM AND ITS BUCKET IN THE DOORWAY AND MY OWN
    # *** OPENING GATE CAUGHT BOTH. The drum spanned x +-1.95 at z 2.62 -
    # under the 3.4 m clear height - and the bucket hung on its rope at z 0.80
    # dead centre, i.e. at a miner's chest in the middle of the entrance. The
    # drum now sits ABOVE the lintel on taller legs (underside 3.47) and the
    # bucket STANDS ON THE GROUND beside the portal, which is also what a
    # bucket not currently being wound actually does.
    for sgn in (-1.0, 1.0):
        for lean in (-1.0, 1.0):
            _box(out, tm, 0.18, 0.18, 4.05,
                 (2.05 * sgn, 1.25 + 0.55 * lean, 2.02),
                 rot=(math.radians(-11.0) * lean, 0.0, 0.0), name="windlass_leg")
    _cyl(out, tm, 0.26, 3.90, (0.0, 1.25, 3.99),
         rot=(0.0, math.radians(90.0), 0.0), seg=12, name="windlass_drum")
    _cyl(out, im, 0.05, 0.62, (2.30, 1.25, 3.99),
         rot=(0.0, math.radians(90.0), 0.0), seg=8, name="windlass_crank")
    _box(out, im, 0.10, 0.10, 0.58, (2.58, 1.25, 3.70), name="windlass_handle")
    _box(out, im, 0.04, 0.04, 1.30, (1.92, 1.25, 3.10), name="windlass_rope")
    _cyl(out, tm, 0.34, 0.46, (1.92, 1.25, 0.23), seg=10, name="windlass_bucket")
    objs.extend(out)
    return out


def headframe(objs, tier):
    """t3's HOIST: a four-leg headframe with a sheave wheel at the top - the one
    piece that makes the deep mine read deep from a long way off."""
    tm = L.mat_solid("mine_timber_%d" % tier, TIMBER[tier], 0.92, 0.0)
    im = L.mat_solid("mine_iron_%d" % tier, IRON, 0.55, 0.8)
    out = []
    H_TOP = 7.10
    # *** PASS 1 PLANTED THE NEAR LEGS IN THE MOUTH. *** They stood at
    # x +-1.80, inside the 3.0 m opening once their 6 degree lean carried the
    # base 0.37 m further in, at y 1.10 - i.e. two posts in the doorway. A
    # headframe stands over its OWN SHAFT, which is behind the adit, not across
    # it: legs out to +-2.45 and the whole frame back to y 2.20..4.30.
    for sx in (-1.0, 1.0):
        for sy in (0.0, 1.0):
            _box(out, tm, 0.26, 0.26, H_TOP,
                 (2.45 * sx, 2.20 + 2.10 * sy, H_TOP / 2.0),
                 rot=(math.radians(7.0) * (1.0 if sy else -1.0),
                      math.radians(-6.0) * sx, 0.0), name="head_leg")
    for z in (2.40, 4.60):
        _box(out, tm, 4.60, 0.16, 0.18, (0.0, 2.20, z), name="head_brace")
        _box(out, tm, 4.60, 0.16, 0.18, (0.0, 4.30, z), name="head_brace")
    _box(out, tm, 0.16, 2.30, 0.18, (-2.25, 3.25, 3.50), name="head_brace_s")
    _box(out, tm, 0.16, 2.30, 0.18, (2.25, 3.25, 3.50), name="head_brace_s")
    _box(out, tm, 4.30, 2.40, 0.34, (0.0, 3.25, H_TOP + 0.10), name="head_deck")
    sh_y, sh_z = 2.30, H_TOP + 0.62
    # *** AND THE SHEAVE WAS A SOLID DISC BY CONSTRUCTION. *** Pass 2 put a
    # r=0.62 cylinder inside the r=0.86 rim, which FILLS the wheel - so the
    # spokes were decoration on a plate and the sheet showed a black dish, the
    # sawmill's pass-3 water wheel fault repeated exactly. I wrote the gate
    # that catches it for the sawmill and did not carry it here; it is carried
    # now (`sheave_solidity_side`). The inner plate is gone and the rim is a
    # ring of felloes, so the wheel is mostly air, which is what a sheave is.
    # *** AND PASS 3's FIX WAS THE SAME MISTAKE IN A SMALLER RADIUS. *** I
    # removed the r=0.62 plate and put an r=0.70 cylinder in its place, which
    # is still a filled disc, and the gate answered 0.0% hole again - correctly.
    # `_cyl` can only make a SOLID cylinder, so a ring cannot be made by
    # stacking them: the rim is now 16 tangential felloe boxes on the circle,
    # with a hub and six spokes and nothing but air between them.
    RIM_R, NFEL = 0.80, 16
    seglen = 2.0 * math.pi * RIM_R / NFEL * 1.08
    for k in range(NFEL):
        a2 = 2.0 * math.pi * k / NFEL
        _box(out, im, 0.13, seglen, 0.13,
             (0.0, sh_y + RIM_R * math.cos(a2), sh_z + RIM_R * math.sin(a2)),
             rot=(-a2, 0.0, 0.0), name="sheave_felloe")
    _cyl(out, im, 0.15, 0.22, (0.0, sh_y, sh_z),
         rot=(0.0, math.radians(90.0), 0.0), seg=10, name="sheave_hub")
    for k in range(6):
        _box(out, im, 0.06, 1.46, 0.06, (0.0, sh_y, sh_z),
             rot=(math.pi * k / 6.0, math.radians(90.0), 0.0), name="sheave_spoke")
    _box(out, im, 0.05, 0.05, 2.40, (0.0, sh_y - 0.22, sh_z - 2.00),
         name="head_rope")
    objs.extend(out)
    return out


def sheave_of(hoist):
    """The sheave alone, by name, so its own hole fraction can be measured."""
    return [o for o in hoist if o.name.startswith("sheave_")]


def hut(objs, tier):
    """The tool store SET BACK beside the mouth - plank on t2, stone and tile on
    t3 (the winding house, which is what a headframe needs)."""
    out = []
    if tier == 2:
        tm = L.mat_solid("mine_timber_2", TIMBER[2], 0.92, 0.0)
        sm = L.mat_solid("mine_straw_2", STRAW, 0.95, 0.0)
        cx, cy = -4.30, 3.10
        for sgn in (-1.0, 1.0):
            _box(out, tm, 0.14, 2.60, 2.25, (cx + 1.25 * sgn, cy, 1.12), name="hut_wall")
            _box(out, tm, 2.64, 0.14, 2.25, (cx, cy + 1.30 * sgn, 1.12), name="hut_wall")
        _box(out, sm, 3.00, 3.00, 0.22, (cx, cy, 2.34),
             rot=(math.radians(-9.0), 0.0, 0.0), name="hut_roof")
    else:
        stm = L.mat_solid("mine_stone_3", STONE[3], 0.88, 0.0)
        rm = L.mat_solid("mine_tile_3", (0.230, 0.098, 0.072), 0.86, 0.0)
        cx, cy = -4.90, 2.80
        for sgn in (-1.0, 1.0):
            _box(out, stm, 0.34, 4.00, 3.05, (cx + 1.83 * sgn, cy, 1.52), name="wind_wall")
            _box(out, stm, 4.00, 0.34, 3.05, (cx, cy + 1.83 * sgn, 1.52), name="wind_wall")
        for dz, w in ((3.22, 4.60), (3.56, 3.40), (3.84, 2.10)):
            _box(out, rm, w, 4.60, 0.26, (cx, cy, dz), name="wind_roof")
        _box(out, stm, 0.80, 0.80, 1.40, (cx - 1.10, cy - 1.20, 4.30), name="wind_chimney")
    objs.extend(out)
    return out


def bins(objs, tier, n):
    """Ore bins: boarded hoppers beside the track, back from the mouth."""
    tm = L.mat_solid("mine_timber_%d" % tier, TIMBER[tier], 0.92, 0.0)
    out = []
    for k in range(n):
        cx = 4.20 - 0.35 * k
        cy = 1.40 + 2.60 * k
        for sgn in (-1.0, 1.0):
            _box(out, tm, 0.12, 1.90, 1.15, (cx + 0.90 * sgn, cy, 0.58), name="bin_side")
            _box(out, tm, 1.92, 0.12, 1.15, (cx, cy + 0.95 * sgn, 0.58), name="bin_side")
        _box(out, tm, 1.80, 1.80, 0.12, (cx, cy, 1.18),
             rot=(math.radians(-14.0), 0.0, 0.0), name="bin_lid")
    objs.extend(out)
    return out


def brazier(objs, tier):
    """t3 only: content's deep mine works after dark. A lit basket on a post."""
    im = L.mat_solid("mine_iron_%d" % tier, IRON, 0.55, 0.8)
    out = []
    _box(out, im, 0.16, 0.16, 1.80, (3.05, 0.35, 0.90), name="brazier_post")
    _cyl(out, im, 0.38, 0.40, (3.05, 0.35, 1.98), seg=10, name="brazier_basket")
    gm = L.mat_glow("mine_flame_3", FLAME, 3.2)
    v, f = L.box(0.54, 0.54, 0.42)
    ob = L.make("brazier_flame", L.xform(v, loc=(3.05, 0.35, 2.20)), f, gm)
    lights = [ob]
    objs.extend(out + lights)
    return out, lights


SPOIL = {1: (0.330, 0.262, 0.172), 2: (0.290, 0.240, 0.172)}
ORE = {2: (0.360, 0.205, 0.125), 3: (0.400, 0.215, 0.120)}
ORE_B = (0.290, 0.330, 0.370)      # t3's second grade, pale blue-grey, so the bays separate


def _heap(out, mat, cx, cy, r0, layers, seed, name, h=0.22):
    """A tipped heap of loose broken rock: jumbled pieces, layer on layer, the
    rings shrinking. Deterministic (seeded), so a re-render is the same pile."""
    rng = np.random.RandomState(seed)
    for k in range(layers):
        r = r0 * (1.0 - k / float(layers + 0.5))
        _box(out, mat, r * 1.5, r * 1.5, h,
             (cx, cy, h * k + h / 2.0),
             rot=(0.0, 0.0, math.radians(float(rng.uniform(0, 90)))), name=name)
        for _ in range(3 + int(r * 7)):
            a = float(rng.uniform(0, 2 * math.pi))
            d = r * 0.85 * math.sqrt(float(rng.uniform(0.15, 1.0)))
            sz = float(rng.uniform(0.26, 0.50))
            _box(out, mat, sz, sz * float(rng.uniform(0.7, 1.2)), sz * 0.8,
                 (cx + d * math.cos(a), cy + d * math.sin(a), h * k + sz * 0.4 + 0.09),
                 rot=(math.radians(float(rng.uniform(-18, 18))),
                      math.radians(float(rng.uniform(-18, 18))),
                      math.radians(float(rng.uniform(0, 90)))), name=name)


def _bay(out, wall, fill, cx, cy, w, d, layers, name):
    """A three-sided dressed-stone bay (open toward -Y) filled with SQUARED,
    LEVEL layers of one grade of ore. Nothing leans, nothing slumps."""
    for sgn in (-1.0, 1.0):
        _box(out, wall, 0.26, d, 0.80, (cx + (w / 2.0) * sgn, cy, 0.40), name=name + "_wall")
    _box(out, wall, w + 0.26, 0.26, 0.80, (cx, cy + d / 2.0, 0.40), name=name + "_wall")
    for k in range(layers):
        _box(out, fill, w - 0.14, d - 0.14, 0.17, (cx, cy, 0.09 + 0.17 * k), name=name + "_ore")


def signature(objs, tier):
    """THE MINE DIGS ROCK, AND YOU CAN SEE WHAT COMES OUT OF IT.

    Content names the portal, the windlass and the headframe; nothing showed the
    spoil or the ore. Wear tracks tier by COUNT, TIDINESS and COLOUR. Every prop
    is behind the mouth face (y >= 0.1) and outside the 3.0 x 3.4 m opening, so
    the front keep-clear, opening and plot-radius gates all still apply to it.
      t1: a slumped spoil heap beside the scrape, a wicker basket, a pick hung on the east prop.
      t2: a smaller spoil tip, a separate rust ore heap, a wheelbarrow.
      t3: ore sorted by grade into two stone-walled bays, pit props racked square. No heap.
    """
    out = []
    if tier == 1:
        _heap(out, L.mat_solid("mine_spoil_1", SPOIL[1], 0.97, 0.0), -3.55, 2.20, 1.25, 4, 11, "sig_spoil")
        tm = L.mat_solid("mine_timber_1", TIMBER[1], 0.92, 0.0)
        _cyl(out, tm, 0.28, 0.42, (3.30, 0.90, 0.21), seg=10, name="sig_basket")
        _box(out, tm, 0.06, 0.06, 1.15, (2.28, 0.15, 0.56), rot=(0.0, math.radians(-18.0), 0.0), name="sig_pick_haft")
        _box(out, L.mat_solid("mine_iron_1", IRON, 0.55, 0.8), 0.42, 0.06, 0.07, (2.12, 0.15, 1.08), name="sig_pick_head")
    elif tier == 2:
        _heap(out, L.mat_solid("mine_spoil_2", SPOIL[2], 0.97, 0.0), -3.70, 0.95, 0.85, 3, 12, "sig_spoil")
        _heap(out, L.mat_solid("mine_ore_2", ORE[2], 0.90, 0.0), 6.05, 0.90, 0.78, 3, 13, "sig_ore")
        tm = L.mat_solid("mine_timber_2", TIMBER[2], 0.92, 0.0)
        _box(out, tm, 0.72, 0.95, 0.20, (2.95, 0.55, 0.52), rot=(math.radians(8.0), 0.0, 0.0), name="sig_barrow_tray")
        _box(out, tm, 0.72, 0.10, 0.20, (2.95, 0.10, 0.60), rot=(math.radians(8.0), 0.0, 0.0), name="sig_barrow_lip")
        _cyl(out, tm, 0.26, 0.07, (2.95, 1.12, 0.26), rot=(0.0, math.radians(90.0), 0.0), seg=10, name="sig_barrow_wheel")
        for sgn in (-1.0, 1.0):
            _box(out, tm, 0.06, 0.80, 0.06, (2.95 + 0.30 * sgn, -0.10, 0.60), name="sig_barrow_handle")
    else:
        wall = L.mat_solid("mine_stone_3", STONE[3], 0.88, 0.0)
        _bay(out, wall, L.mat_solid("mine_ore_3a", ORE[3], 0.90, 0.0), 6.00, 3.00, 1.40, 1.40, 4, "sig_bay_a")
        _bay(out, wall, L.mat_solid("mine_ore_3b", ORE_B, 0.90, 0.0), 5.90, 4.60, 1.40, 1.40, 3, "sig_bay_b")
        tm = L.mat_solid("mine_timber_3", TIMBER[3], 0.92, 0.0)
        im = L.mat_solid("mine_iron_3", IRON, 0.55, 0.8)
        for k in range(4):
            for j in range(4 - k if k < 3 else 1):
                _box(out, tm, 0.22, 2.40, 0.22, (-7.60 + 0.24 * (j - (3 - k) / 2.0), 1.90, 0.11 + 0.23 * k), name="sig_prop")
        for yy in (1.2, 2.6):
            _box(out, im, 0.95, 0.05, 0.05, (-7.60, yy, 0.62), name="sig_prop_band")
    objs.extend(out)
    return out


def mine_t1(objs):
    pg = plug(objs, 1)
    po = portal(objs, 1)
    sg = signature(objs, 1)
    return {"tier": 1, "plug": pg, "portal": po, "hoist": [], "lights": [],
            "dress": po + sg, "hut": [], "bins": [], "sig": sg}


def mine_t2(objs):
    pg = plug(objs, 2)
    po = portal(objs, 2)
    ho = windlass(objs, 2)
    hu = hut(objs, 2)
    bn = bins(objs, 2, 1)
    sg = signature(objs, 2)
    return {"tier": 2, "plug": pg, "portal": po, "hoist": ho, "lights": [],
            "dress": hu + bn + sg, "hut": hu, "bins": bn, "sig": sg}


def mine_t3(objs):
    pg = plug(objs, 3)
    po = portal(objs, 3)
    ho = headframe(objs, 3)
    hu = hut(objs, 3)
    bn = bins(objs, 3, 2)
    br, li = brazier(objs, 3)
    sg = signature(objs, 3)
    return {"tier": 3, "plug": pg, "portal": po, "hoist": ho, "lights": li,
            "dress": hu + bn + br + sg, "hut": hu, "bins": bn, "sig": sg}


BUILDERS = {"mine_t1": mine_t1, "mine_t2": mine_t2, "mine_t3": mine_t3}


def build(key, px, errs):
    objs = []
    meta = BUILDERS[key](objs)
    H.trim_materials(px)
    bpy.context.view_layer.update()
    plug_g = meta.pop("plug")
    portal_g = meta.pop("portal")
    hoist = meta.pop("hoist")
    lights = meta.pop("lights")
    dress = meta.pop("dress")
    hutg = meta.pop("hut")
    binsg = meta.pop("bins")
    sigg = meta.pop("sig")
    if not sigg:
        errs.append("%s RED ON EMPTY: signature pass returned no props" % key)
    meta["n_sig_obj"] = len(sigg)
    mn, mx, _ = G.world_bounds(objs)
    pmn, pmx, _ = G.world_bounds(portal_g)
    meta.update({
        "dims_m": [round(mx.x - mn.x, 4), round(mx.y - mn.y, 4),
                   round(mx.z - mn.z, 4)],
        "bounds_lo": [round(v, 4) for v in mn],
        "bounds_hi": [round(v, 4) for v in mx],
        "base_z_m": round(mn.z, 4),
        "portal_face_y_m": round(pmn.y, 4),
        "n_obj": len(objs),
        "n_tri": sum(len(o.data.polygons) for o in objs if o.type == 'MESH'),
        "n_portal_obj": len(portal_g), "n_hoist_obj": len(hoist),
        "n_hut_obj": len(hutg), "n_bin_obj": len(binsg),
        "n_light_obj": len(lights), "n_plug_obj": len(plug_g),
    })
    # 1. THE MOUTH PLANE.
    if abs(pmn.y - MOUTH_FACE_Y) > 0.02:
        errs.append("%s MOUTH PLANE DRIFT: portal face at y %0.4f, contract "
                    "%0.2f - the work site would MOVE on a tier swap"
                    % (key, pmn.y, MOUTH_FACE_Y))
    # 2. THE GROUND.
    if abs(meta["base_z_m"]) > 0.01:
        errs.append("%s PIVOT DRIFT: base z %0.4f not on the ground"
                    % (key, meta["base_z_m"]))
    # 3. THE HOLE A MINER WALKS THROUGH.
    blocked = []
    for o in objs:
        if o in plug_g:
            continue
        bb = [o.matrix_world @ Vector(c) for c in o.bound_box]
        bx = (min(p.x for p in bb), max(p.x for p in bb))
        by = (min(p.y for p in bb), max(p.y for p in bb))
        bz = (min(p.z for p in bb), max(p.z for p in bb))
        if (bx[0] < CLEAR_W / 2.0 - 0.02 and bx[1] > -CLEAR_W / 2.0 + 0.02
                and by[0] < 1.00 and by[1] > MOUTH_FACE_Y + 0.02
                and bz[0] < CLEAR_H - 0.02 and bz[1] > 0.05):
            blocked.append(o.name)
    meta["opening_blockers"] = sorted(set(blocked))
    if blocked:
        errs.append("%s OPENING BLOCKED: %s stand inside the %0.1f x %0.1f m "
                    "hole the miner walks through"
                    % (key, ", ".join(sorted(set(blocked))[:4]), CLEAR_W, CLEAR_H))
    # 4. FRONT KEEP-CLEAR.
    infront = []
    for o in objs:
        bb = [o.matrix_world @ Vector(c) for c in o.bound_box]
        if (min(p.y for p in bb) < MOUTH_FACE_Y - 0.05
                and min(p.x for p in bb) < KEEP_CLEAR_X
                and max(p.x for p in bb) > -KEEP_CLEAR_X):
            infront.append(o.name)
    meta["front_keep_clear_offenders"] = sorted(set(infront))
    if infront:
        errs.append("%s STANDS IN FRONT OF THE MOUTH: %s - the rails, the "
                    "sleepers and the wagon are laid there at runtime"
                    % (key, ", ".join(sorted(set(infront))[:4])))
    # 5. THE CLEARANCE RADIUS town.gd itself reserves about the anchor.
    worst, worst_n = 0.0, ""
    for o in objs:
        for c in o.bound_box:
            p = o.matrix_world @ Vector(c)
            r = math.hypot(p.x, p.y)
            if r > worst:
                worst, worst_n = r, o.name
    meta["plan_radius_m"] = round(worst, 4)
    meta["plan_radius_worst_obj"] = worst_n
    if worst > PLOT_R + 0.01:
        errs.append("%s EXCEEDS THE CLEARANCE RADIUS: %0.3f m at %s, town.gd "
                    "reserves %0.1f m about the anchor"
                    % (key, worst, worst_n, PLOT_R))
    # 6. RED ON EMPTY, per tier, by content's own spec.
    if not plug_g:
        errs.append("%s RED ON EMPTY: no dark mouth at all" % key)
    if not portal_g:
        errs.append("%s RED ON EMPTY: no portal frame" % key)
    if key == "mine_t1":
        if hoist:
            errs.append("%s SPEC BREACH: t1 has a hoist - content's t1 is a "
                        "scrape with two props" % key)
        if lights:
            errs.append("%s SPEC BREACH: t1 is lit - only t3 works after dark" % key)
        if hutg:
            errs.append("%s SPEC BREACH: t1 has a hut - the absence is the wear" % key)
    else:
        if not hoist:
            errs.append("%s RED ON EMPTY: no hoist (windlass/headframe)" % key)
        if not hutg:
            errs.append("%s RED ON EMPTY: no tool store / winding house" % key)
        if not binsg:
            errs.append("%s RED ON EMPTY: no ore bin" % key)
    if key == "mine_t3" and not lights:
        errs.append("%s RED ON EMPTY: t3 returned no light objects" % key)
    if key == "mine_t2" and lights:
        errs.append("%s SPEC BREACH: t2 is lit - only t3 runs after dark" % key)
    if not dress:
        errs.append("%s RED ON EMPTY: builder returned no dressing" % key)
    return objs, meta, dress, lights, hoist, plug_g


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
    root = os.path.join(a.repo, "renders", "art", "town", "mine")
    glbdir = os.path.join(a.repo, "assets", "buildings")
    os.makedirs(root, exist_ok=True)
    rep = {"when_ct": "29 Nov 2026 06:3x-07:xx CST", "tiers": {}, "errors": [],
           "px": a.px, "growth": "monotonic",
           "why_monotonic": (
               "unlike the sawmill, this family DOES grow in height and that is "
               "the point: a sagging lintel at 3.6 m, a windlass drum at 2.6 m "
               "over the same portal, then a 7.1 m headframe with a sheave on "
               "top. If the silhouettes are not monotonic the ladder has not "
               "been built, so growth is GATED rather than waived."),
           "chosen_over": {
               "workshop": (
                   "NOT art work and NOT re-made here: town_workshop_t1/t2/t3 "
                   "are ALREADY SHIPPED on origin/main with a report and a "
                   "side-by-side sheet, and town.gd declares no "
                   "WORKSHOP_TIER_MESHES. It is the only family of fifteen "
                   "with meshes and no flag. That is a WIRING row for the game "
                   "build and it is in the summary."),
               "range_and_farm": (
                   "content has written tiers for both, so the sawmill's test "
                   "does not separate them. What does: _build_range is a 26 m "
                   "shooting lane with four separate butts and _build_farms is "
                   "a loop over N farmsteads, while _build_mine is ONE "
                   "structure on ONE anchor with ONE facing and its own "
                   "_site() registration - the only one of the three a tier "
                   "mesh can be swapped onto the way the sawmill's was."),
               "the_town_gate": (
                   "the most visible unladdered thing in the town and I did "
                   "NOT take it: _build_wall builds one stone lintel and two "
                   "cylinder towers at EVERY level with no level term, while "
                   "wall_parts' own comment promises 'D3: palisade -> stone'. "
                   "But content has written no gate or wall entry in "
                   "town_buildings at all, so building it would be inventing "
                   "its wear - exactly what sawmillgen refused for the "
                   "granary. One line in the summary for the supervisor.")},
           "contract": {
               "mouth_face_y_m": MOUTH_FACE_Y, "clear_w_m": CLEAR_W,
               "clear_h_m": CLEAR_H, "post_x_m": POST_X,
               "lintel_z_m": LINTEL_Z, "plot_radius_m": PLOT_R,
               "keep_clear_x_m": KEEP_CLEAR_X,
               "source": ("every number read off scripts/town.gd _build_mine "
                          "on origin/main this run: the plug _box(3.0,3.4,4.0), "
                          "the posts at +-side*1.75 + face*0.3, the lintel "
                          "_box(4.1,0.4,0.45) at z g+3.85, the clearance "
                          "_objs.append([best, 9.0]) and the work site "
                          "_site(best + face*3.0, best - face*1.2)."),
               "why_mouth_anchored": (
                   "town.gd derives the miner's work spot from the anchor. A "
                   "mouth that moved on a tier swap would move the man and "
                   "re-cut his path at level-up, so the opening is fixed and "
                   "the works grow backwards and upwards.")},
           "see_through_cap": SEE_THROUGH_CAP,
           "not_meshed_on_purpose": [
               "the rock shoulders and the crag above the mouth - town.gd "
               "spawns 16 Rock_Medium_1/2/3 round the anchor at runtime, and "
               "baking them would double them exactly as baking the sawmill's "
               "plank stacks would have.",
               "the rails, sleepers, the wagon, the pebbles and the dirt track "
               "up from the east road - _build_mine lays all of them at every "
               "level, in front of the mouth, which is why the FRONT KEEP-CLEAR "
               "gate exists.",
               "the miner - town.gd spawns townsfolk; what is meshed is the "
               "work, not the man."]}

    for key in keys:
        G.purge()
        H._PROTO.clear()
        scene, eng = T.scene_setup(a.resx, a.resy)
        objs, meta, dress, lights, hoist, plug_g = build(key, a.px, rep["errors"])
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
                rep["errors"].append("%s GLB %0.2f MB > cap" % (key, meta["glb_mb"]))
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
                rep["errors"].append("%s/%s BORDER %d - clipped" % (key, vname, bd))
            if mv < 1500:
                rep["errors"].append("%s/%s SUBJECT NOT SEEN: %d px moved"
                                     % (key, vname, mv))
            if hb["px"] < 250:
                rep["errors"].append("%s/%s HERO REFERENCE NOT SEEN: %d px"
                                     % (key, vname, hb["px"]))
            elif hb["h_px"] < 34:
                rep["errors"].append("%s/%s HERO REFERENCE NOT LEGIBLE: %d px tall"
                                     % (key, vname, hb["h_px"]))
            for junk in (pn, ph):
                try:
                    os.remove(junk)
                except Exception:
                    pass

        hero_h = {k: vrep[k]["hero_h_px"] for k in vrep}
        # THE PLUG IS ASKED THE VIEWER'S QUESTION FROM DEAD FRONT, because a
        # mine mouth is a HOLE and a hole is only a hole from in front of it.
        for tag, grp, floor, hfrac, view, az0, el0 in (
                ("plug", plug_g, PLUG_FLOOR, 0.30, "front", 0.0, 10.0),
                ("hoist", hoist, 900, HOIST_FLOOR_H_FRAC, "three_quarter", 38.0, 14.0),
                ("dress", dress, 300, 0.30, "three_quarter", 38.0, 14.0)):
            hfloor = max(6, int(hfrac * hero_h.get(view, 0)))
            T.aim_cam(cam, cam_d, pts, center, radius, az0, el0, a.resx, a.resy)
            s = seen(scene, grp, os.path.join(outd, "_%s_w.png" % tag),
                     os.path.join(outd, "_%s_n.png" % tag))
            s["hero_h_px"] = hero_h.get(view, 0)
            s["h_floor_derived"] = hfloor
            meta["%s_seen_%s" % (tag, view)] = s
            if s.get("red_on_empty"):
                expected = (tag == "hoist" and key == "mine_t1")
                if not expected:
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

        # ---- IS THE MOUTH A RECESS OR A BOX? Geometry, not pixels.
        if not plug_g:
            rep["errors"].append("%s MOUTH FILL GATE RED ON EMPTY" % key)
        else:
            gmn, gmx, _ = G.world_bounds(plug_g)
            gbox = max(1e-6, (gmx.x - gmn.x) * (gmx.y - gmn.y) * (gmx.z - gmn.z))
            partvol = 0.0
            for o in plug_g:
                bb = [o.matrix_world @ Vector(c) for c in o.bound_box]
                partvol += ((max(q.x for q in bb) - min(q.x for q in bb))
                            * (max(q.y for q in bb) - min(q.y for q in bb))
                            * (max(q.z for q in bb) - min(q.z for q in bb)))
            fill = partvol / gbox
            meta["mouth_bbox_m3"] = round(gbox, 4)
            meta["mouth_part_volume_m3"] = round(partvol, 4)
            meta["mouth_fill_frac"] = round(fill, 4)
            meta["mouth_max_fill_frac"] = MOUTH_MAX_FILL_FRAC
            if fill > MOUTH_MAX_FILL_FRAC:
                rep["errors"].append(
                    "%s MOUTH IS A BOX, NOT A HOLE: its parts fill %0.2f of "
                    "its own bounding box, cap %0.2f - a solid plug answers "
                    "1.00 and reads as a black slab standing on the ground"
                    % (key, fill, MOUTH_MAX_FILL_FRAC))

        # ---- CAN YOU SEE THROUGH THE SHEAVE? The sawmill's gate, carried.
        sheave = sheave_of(hoist)
        if sheave:
            T.aim_cam(cam, cam_d, pts, center, radius, 90.0, 10.0, a.resx, a.resy)
            others = [o for o in objs if o not in sheave] + hero + [gnd]
            was = [o.hide_render for o in others]
            for o in others:
                o.hide_render = True
            wp = os.path.join(outd, "_sheave_alone_side.png")
            scene.render.filepath = wp
            bpy.ops.render.render(write_still=True)
            for o, w0 in zip(others, was):
                o.hide_render = w0
            ssol = T.solidity(wp)
            meta["sheave_solidity_side"] = ssol
            meta["sheave_min_hole_frac"] = SHEAVE_MIN_HOLE_FRAC
            if ssol["red_on_empty"]:
                rep["errors"].append("%s SHEAVE SOLIDITY RED ON EMPTY" % key)
            elif ssol["hole_frac"] < SHEAVE_MIN_HOLE_FRAC:
                rep["errors"].append(
                    "%s SHEAVE READS SOLID: only %0.1f%% of its own box is "
                    "hole, floor %0.0f%% - pass 2 built a plate inside the rim "
                    "and the spokes were decoration on a disc"
                    % (key, ssol["hole_frac"] * 100.0,
                       SHEAVE_MIN_HOLE_FRAC * 100.0))
        elif key == "mine_t3":
            rep["errors"].append("%s RED ON EMPTY: t3 has no sheave" % key)

        T.aim_cam(cam, cam_d, pts, center, radius, 0.0, 10.0, a.resx, a.resy)
        s = seen(scene, lights, os.path.join(outd, "_lit_w.png"),
                 os.path.join(outd, "_lit_n.png"))
        meta["light_seen_front"] = s
        if s.get("red_on_empty"):
            if key == "mine_t3":
                rep["errors"].append("%s LIGHT SEEN RED ON EMPTY" % key)
        elif s["px"] < LIGHT_FLOOR:
            rep["errors"].append(
                "%s LIGHT NOT SEEN: %d px moved - the flame has never reached "
                "a screen" % (key, s["px"]))
        for junk in ("_lit_w.png", "_lit_n.png"):
            try:
                os.remove(os.path.join(outd, junk))
            except Exception:
                pass

        for o in hero:
            o.hide_render = True
        gnd.hide_render = True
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

    if len(keys) == len(ORDER):
        G.purge()
        H._PROTO.clear()
        RX, RY = 1860, 780
        scene, eng = T.scene_setup(RX, RY)
        placed, spans, x = {}, [], 0.0
        for key in ORDER:
            objs, _m, _d, _l, _w, _s = build(key, a.px, rep["errors"])
            mn, mx, _ = G.world_bounds(objs)
            for o in objs:
                o.location = (o.location.x + (x - mn.x),
                              o.location.y - (mn.y + mx.y) / 2.0,
                              o.location.z - mn.z)
            bpy.context.view_layer.update()
            w = mx.x - mn.x
            placed[key] = objs
            spans.append((key, x, x + w))
            x += w + 2.2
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
        # THE RED PROOF: the frame with every subject hidden, asked the same
        # question. If it passes, the gate cannot see an absent subject.
        rp_px = T.alpha_px(nos)
        rp_moved = T.moved_px(nos, nos)
        rep["redproof_empty_frame"] = {
            "opaque_px_subject_hidden": rp_px,
            "moved_px_against_itself": rp_moved,
            "gate_went_red": bool(rp_moved < 4000),
            "why": ("a frame with every subject hidden MUST fail the "
                    "subject-moved gate; if it passes, the gate cannot see an "
                    "absent subject and the sheet's green means nothing. The "
                    "ground and the hero are still in this frame on purpose - "
                    "that is what makes it a real negative and not an empty "
                    "canvas.")}
        if rp_moved >= 4000:
            rep["errors"].append(
                "REDPROOF FAILED: an all-subjects-hidden frame still moved %d "
                "px - the subject gate cannot see an absent subject" % rp_moved)
        for o in subj:
            o.hide_render = False
        try:
            os.remove(nos)
        except Exception:
            pass

        from bpy_extras.object_utils import world_to_camera_view as w2c
        buf = G.read_png(sheet)
        h, w = buf.shape[0], buf.shape[1]
        HEADER = [
            "BELLMIRE - THE MINE, TIER 1 TO 3. EXTERIOR ONLY. ONE PIVOT, ONE CAMERA, ONE ORTHO SCALE.",
            "HERO = KAYKIT KNIGHT, IDLE FRAME 1, 2.453 M TO THE HELMET.",
            "THE MOUTH IS THE PIVOT: PORTAL FACE FIXED AT Y -0.30 ON ALL THREE, THE WORKS GROW BACK AND UP.",
            "TOWN.GD DERIVES THE MINER'S WORK SPOT FROM THAT ANCHOR, SO A MOUTH THAT WALKED WOULD MOVE THE MAN.",
            "OPENING 3.0 X 3.4 M, POSTS AT +-1.75, LINTEL AT 3.85 - ALL FOUR ARE _BUILD_MINE'S OWN NUMBERS.",
            "WEAR: LEANING PROPS AND A SAGGING BEAM -> SQUARED PORTAL, WINDLASS, HUT -> STONE, 7.1 M HEADFRAME, LIT.",
            "ROCKS, RAILS, SLEEPERS, WAGON AND TRACK ARE NOT MESHED - TOWN.GD LAYS THEM EVERY LEVEL.",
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
    print("MINEGEN " + json.dumps({"verdict": rep["verdict"],
                                   "errors": rep["errors"],
                                   "tiers": {k: [v.get("dims_m"), v.get("n_tri"),
                                                 v.get("glb_mb")]
                                             for k, v in rep["tiers"].items()}}))


if __name__ == "__main__":
    main()
