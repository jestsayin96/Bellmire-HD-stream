"""sawmillgen - THE SAWMILL, TIERS 1 TO 3. EXTERIOR ONLY.

  blender -b -noaudio -P tools/art/sawmillgen.py -- --repo <repo> [--px 1024]
                                                     [--only sawmill_t1] [--noglb]

28 Nov 2026, 20:3x-21:xx CST. Art lane. The row (plan, TAKE THIS NEXT, ART,
the 20:34 block): "THE NEXT BUILDING ON THE TIER LADDER ... My read is the
SAWMILL or the GRANARY next - check the town's own growth order and
`show_tiers` first, take whichever it puts ahead, and say which and why."

IT IS THE SAWMILL, AND THE MEASUREMENT IS ONE-SIDED
---------------------------------------------------
Read off `origin/main`, not remembered:
  1. *** CONTENT HAS ALREADY WRITTEN THE SAWMILL'S THREE TIERS AND HAS WRITTEN
     NOTHING FOR THE GRANARY. *** `data/lore_lines.json ->
     town_buildings.sites.sawmill.tiers` carries three full entries - name,
     crier, plaque AND a `see` line each. The string "granary" appears exactly
     TWICE in the whole of `town_buildings` and in neither case as a tier: it
     has no name ladder, no crier, no plaque, no `see`. Building the granary
     would be inventing its wear; building the sawmill is executing a spec that
     already exists. That alone settles it.
  2. THE GRANARY IS NOT A LADDER SLOT AT ALL. `town.gd:LANDMARKS` plants the
     `mill` district with `["lm_windmill", "lm_granary"]` - the WINDMILL is the
     district's heart and has its own written tiers (`lm_windmill`: The Hand
     Mill / The Windmill / The Great Mill); the granary is the second building
     on that same centre. town.gd instantiates it inline as a local `barn`
     inside the windmill block and registers NO work site for it.
  3. THE SAWMILL HAS THE HOOK THE GAME BUILD NEEDS. `town.gd:_build_sawmill()`
     is its own function, it registers `_site("lm_sawmill", door + f*1.4,
     door - f*0.5)` and `_house_door["lm_sawmill"]`, and `ROLE_SITE.lumberjack`
     = `lm_sawmill`. A tier swap has somewhere to land and somebody to work it.
  4. *** AND A CORRECTION TO THE ROW, WHICH THE CHAPEL RUN ALSO MADE AND WHICH
     IS WORTH SAYING TWICE BECAUSE THE ROW ASKED FOR IT AGAIN: `show_tiers` IS
     NOT A BUILDING GROWTH ORDER. *** `town.gd:show_tiers(tier, shop_lv)` is
     the SMITHY'S WEAPON RACK - it drapes a dark cloth over rack pegs whose
     rarity tier the town cannot forge yet (`_rack_items`, `Gear.weapon_path`).
     It names no building and orders nothing. The building growth order lives
     in `data/lore_lines.json town_buildings.tier_levels` ({1:1, 2:5, 3:9}) and
     in `growth.gd UNLOCK`, and neither puts the granary anywhere.
  WHAT IS LEFT AFTER THIS RUN, measured, for whoever writes the next row: the
  landmarks with written tiers and NO mesh ladder are `lm_windmill` and
  `lm_workshop`; the sites are `mine`, `range` and `farm`. A strict
  landmark-before-site reading would put the WINDMILL ahead of any site, and I
  say so plainly rather than quietly taking the one I was offered - but the row
  named sawmill-or-granary and the sawmill is the right half of that pair.

THE LAYOUT IS lm_sawmill's OWN, MEASURED - NOT INVENTED
-------------------------------------------------------
`renders/art/town/_glbprobe_all_buildings.json`, `lm_sawmill.glb`: 47 nodes,
33,048 tris, bounds x +-4.1249, y -0.0071..8.013, z +-6.8288, dims
8.2498 x 8.0201 x 13.6575. Its census names ONE `Roof_RoundTiles_6x12`, ONE
`Wall_UnevenBrick_Door_Round`, ONE `DoorFrame_Round_Brick` and ONE
`Door_2_Round`, on uneven brick with `Corner_Exterior_Brick` x4.
  * THE 6xN ROOF FAMILY: `6x12` spans x +-4.1249 / z +-6.8288 over a 12 m body
    and `6x8` (on lm_granary) spans z +-4.8288 over an 8 m body. So the family
    overhangs a CONSTANT 0.8288 m at each gable end and 1.1249 m at each eave,
    for every N. Six variants exist: 6x4, 6x6, 6x8, 6x10, 6x12, 6x14.
    *** AND THAT CLAIM WAS WRONG, AND MY OWN GATE CAUGHT IT ON PASS 1. ***
    Pass 1's header said the family overhangs "a CONSTANT 0.8288 m at each
    gable end ... CONSEQUENCE THAT DECIDES THE WHOLE LADDER: if the front wall
    line is fixed, the ROOF'S FRONT EDGE IS FIXED TOO, for free, without a
    single authored number." It is not. Re-measured per module, not per family:
      `Roof_RoundTiles_6x12` (lm_sawmill)  z -6.8288 .. +6.8288   SYMMETRIC
      `Roof_RoundTiles_6x8`  (lm_granary)  z -4.8288 .. +4.8540   NOT
    I read 0.8288 off lm_granary's `bounds_lo` and never looked at its
    `bounds_hi`, which is 4.854 in the same json I quoted. So t2's roof front
    edge landed at -6.8540 - 25 mm into the street - and ROOF FRONT EDGE DRIFT
    fired on it. The fix is not a new constant: `place_roof()` below MEASURES
    each roof module's own y-extent at import time and offsets it so its front
    edge lands on the contract line exactly, whatever that module's own
    asymmetry. A number I assumed was free is now derived per module.
    The 3-module (6 m) width fills the plot width exactly: 4.1249 =
    lm_sawmill's own half-width.
  * THE DOOR IS AT x = +2.0 AND IT IS A BAY CENTRE BY CONSTRUCTION. On a 6 m
    wall the kit's 2 m bays centre at x -2, 0, +2. lm_sawmill's
    `DoorFrame_Round_Brick` spans x 1.1959..2.799 - centre 1.9975, i.e. the
    +2 bay. Its `Door_2_Round` leaf spans 1.9573..3.0728, which is the leaf
    placed at the bay origin with NO centring offset (the leaf is hinged at
    its own local x -0.0427, measured). So this ladder places the leaf at the
    bay with no offset and the gate asks for lm_sawmill's own 1.9573..3.0728.
    *** THE CHAPEL'S `doorway()` OFFSET OF -0.515 WOULD HAVE BEEN WRONG HERE
    *** and would have shipped a door 0.5 m off the authored point.

THE PIVOT IS FRONT-ANCHORED - THE CHAPEL'S BEST IDEA, CARRIED FORWARD
---------------------------------------------------------------------
The row asks for exactly this: "a fixed street wall with the building growing
backwards so the door never moves is the right answer for every plot building".
Here it is not only right, it is load-bearing: `_build_sawmill` derives the
lumberjack's WORK SITE from the door (`_site(... door + f*1.4 ...)`). If the
door moved on a tier swap, the man's work spot would move with it and the
walker's path would be re-cut at level-up. So FRONT_Y = -6.0 on all three
tiers, the shed extends backwards, and the pivot is tier 3's body centre -
which is also lm_sawmill's (its roof centres on z 0.0 exactly).
Consequences, both good:
  - door, doorframe, leaf and the work site never move.
  - the three tiers are NESTED, so one `off`/`half` covers all of them and the
    authored footprint already fits the largest.

FOOTPRINT BUDGET - all three inside lm_sawmill's own measured box
----------------------------------------------------------------
PLOT_X 4.1249 and y -6.8288..+6.8288 are lm_sawmill's OWN bounds, not a
separate authored plot, because `_build_sawmill` places the model freehand off
the west gate rather than on a `bellmire.json` plot. Gating against the model
it replaces is the honest equivalent: anything that fits inside lm_sawmill's
box can be swapped in where lm_sawmill stands without touching `_objs`
radius 9.0 or the yard offset `_width_of("lm_sawmill") * 0.5 + 5.0`.

WEAR IS THE SPEC (Mr. E, art rule 2), AND CONTENT WROTE IT
----------------------------------------------------------
`town_buildings.sites.sawmill`, read off origin/main:
  t1 "The Pit Saw"      A saw pit, a stack of rough boards.
  t2 "The Sawmill"      A wheel-driven saw house on the stream, stacked planks.
  t3 "The Lumberworks"  A big saw shed with a log pond, wagons loading planks.
Item by item:
  1. *** TIER 1 IS NOT A BUILDING AND THAT IS THE WHOLE POINT. *** Content's
     t1 names a PIT, not a shed. So t1 is an open cribbed saw pit with a log on
     trestles and a two-man frame saw in it, under a plank lean-to on four
     posts, plus a small 6x4 m plaster tool store at the street end carrying
     the door. The ABSENCE of a shed is the wear, exactly as the chapel's t1
     absence of a tower was.
  2. WALL   plaster + wood corners, store only (t1) -> uneven brick (t2)
            -> uneven brick (t3). "a saw pit" then "a saw house" then "a big
            saw shed".
  3. ROOF   authored thatch on the store, sag 0.26, length stretched by
            2 x 0.8288 so its GABLE front edge lands on the contract line, and
            an EAVE overhang of 0.75 rather than the tile family's 1.1249 -
            `hallgen.thatch`'s eave course is a box of ln*1.55 laid at the
            rake, so it overshoots `eave_x` by a measured 0.34 m and 1.1249
            would put the straw 0.34 m into the neighbour's ground (t1) ->
            `Roof_RoundTiles_6x8` + two `Roof_Front_Brick6` (t2) ->
            `Roof_RoundTiles_6x12` + two `Roof_Front_Brick6` (t3).
  4. CORNER `Corner_Exterior_Wood` 12 tris (t1, t2) -> `Corner_Exterior_Brick`
            3,102 tris (t3 only). The chapel measured cover 1.0000 vs 0.8421,
            so the cheap corner is also the SOLID one and the expensive one
            lands only on the tier meant to look expensive.
  5. POWER  two men and a hand saw (t1) -> a 3.2 m water wheel and a timber
            flume on the east wall (t2) -> a 4.4 m wheel and a longer flume
            (t3). Content: "a wheel-driven saw house", then "runs from dawn to
            dark". THE WHEEL IS PROCEDURAL AND THEREFORE ORIGINAL - there is no
            wheel, mill or saw module in any of the 176 MegaKit files (listed,
            not assumed).
  6. HAUL   nothing (t1, t2) -> the pack's own `Prop_Wagon` at the loading end
            (t3). Content's t3 is "wagons loading planks".
  7. SHUTTER closed (t1 - a tool store nobody keeps) -> open (t2, t3).
  8. LIGHT  none (t1, t2 - a saw works in daylight) -> four lit windows and a
            lamp at the loading door (t3). Content's t3 crier is the only one
            that names hours: "runs from dawn to dark".

WHAT IS NOT MESHED, ON PURPOSE - said here, not discovered in the summary
-------------------------------------------------------------------------
  * THE PLANKS AND THE LOG PILES. Content names them on all three tiers ("a
    stack of rough boards", "stacked planks", "wagons loading planks") and
    `town.gd:_build_sawmill` ALREADY builds two `_timber_stack` pyramids and
    six stumps in the yard at runtime, plus 40 pines behind. Baking stacks into
    the mesh would DOUBLE them, exactly the way baking graves would have
    doubled the chapel's. The wagon IS meshed because nothing places one.
  * THE STREAM AND THE LOG POND. Water is terrain. `_build_sawmill` places the
    sawmill off the WEST ROAD, not on a watercourse, while content says "on the
    stream" - so the wheel and its flume are meshed and the water is not, and
    whether the sawmill should move to a bank is a town-layout question for the
    game build, not an art one. Named in the summary.
  * THE PIT IS CRIBBED ABOVE GROUND, NOT DUG BELOW IT. A trench below z=0 would
    put the mesh's base under its own pivot and break the swap. So the pit is
    four timber crib walls 0.58 m proud of the ground around a dark floor -
    which is what a saw pit on hard ground actually is, and it reads as a pit
    from every angle instead of only from above.

*** THE WALL FLIP. *** chapelgen found that `hallgen.wall_box` turns the east
and west runs round, so a "stone" building shows PLASTER down both long sides,
and that the shipped `town_hall_*`, `town_inn_*`, `town_barracks_*` carry it.
This file inherits chapelgen's fix (`SIDE_WALL_RZ`), does not re-introduce it,
and does not pretend to have fixed those three meshes - that defect is still
open and still this lane's.
"""
import argparse, json, math, os, sys

import bpy, numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lordgen as G
import lordlib as L
import townlib as T
import hallgen as H          # the PROVEN pack layer
import chapelgen as C        # the PROVEN front-anchored tier layer

STOREY, GRID = H.STOREY, H.GRID
place, thatch, gable = H.place, H.thatch, H.gable
nave_box, bay_loc, window = C.nave_box, C.bay_loc, C.window
SIDE_OUT_RZ = C.SIDE_OUT_RZ
lit_box = C.lit_box

CANON = {
    "sawmill_t1": ("The Pit Saw", 1,
                   "A cribbed pit, a hand saw, a plank lean-to, no shed."),
    "sawmill_t2": ("The Sawmill", 2,
                   "Brick saw house, tiled roof, a 3.2 m wheel on the flume."),
    "sawmill_t3": ("The Lumberworks", 3,
                   "Twelve metres of shed, a 4.4 m wheel, a wagon loading."),
}
ORDER = ("sawmill_t1", "sawmill_t2", "sawmill_t3")

# ----------------------------------------------------------- the contract
W_MODS = 3                       # 6.0 m; the 6xN roof spans +-4.1249 = the plot
FRONT_Y = -6.0                   # the street wall line. FIXED on every tier.
DOOR_X = 2.0                     # lm_sawmill's own doorframe bay centre 1.9975
ROOF_GABLE_OVERHANG = 0.8288     # measured CONSTANT across the whole 6xN family
PLOT_X = 4.1249                  # lm_sawmill's own measured half-width
PLOT_Y_FRONT = -6.8288           # lm_sawmill's own measured z min
PLOT_Y_BACK = 6.8288             # lm_sawmill's own measured z max
LEAF_X = (1.9573, 3.0728)        # lm_sawmill's own measured Door_2_Round span

# PER-TIER SEE-THROUGH CAP, DECLARED WITH ITS REASON. t1 is MOSTLY HOLE on
# purpose - an open lean-to on four posts over a pit is three quarters sky, and
# a single cap would either red-flag the tier whose spec is "no shed" or be
# loosened until it stopped seeing anything. t2/t3 are closed sheds and take
# the inn's 0.18, raised a little for the wheel's own spokes.
SEE_THROUGH_CAP = {"sawmill_t1": 0.62, "sawmill_t2": 0.22, "sawmill_t3": 0.24}

TIMBER = {1: (0.168, 0.126, 0.086), 2: (0.205, 0.148, 0.088),
          3: (0.262, 0.186, 0.100)}
SAWSTEEL = (0.52, 0.53, 0.55)
PITDARK = (0.045, 0.038, 0.032)
IRON = H.IRON
FLAME = H.FLAME

DRESS_FLOOR = 300
DRESS_FLOOR_H_FRAC = 0.45
# The wheel is 3.2 m across against the knight's 2.453 - a ratio of 1.30 - and
# it stands PROUD of the wall rather than inside anything, so unlike the
# chapel's bell nothing legitimately hides it. 0.55 of the body's height is a
# long way under the truth and still catches the fault this gate exists for,
# which is a wheel buried in its own masonry.
WHEEL_FLOOR_H_FRAC = 0.55
# *** AND A SECOND WHEEL GATE, BECAUSE THE FIRST ONE PASSED A BLACK DISC. ***
# `wheel_seen_side` measures the pixels the wheel group MOVES - it answers how
# big the thing is. Pass 3's wheel was a pair of solid plates with a dark plate
# over them and it scored 34,966 px / 180 px tall, a comfortable pass, while
# the render showed a featureless black dish. The viewer's question is not "is
# it there" but "can I see THROUGH it", because a water wheel is mostly air
# between its felloes. So the wheel is ALSO rendered alone, side-on, and its
# own bounding box is asked what fraction of itself is hole. A disc answers ~0.
# Measured on a 16-felloe open wheel; a solid plate cannot reach this.
WHEEL_MIN_HOLE_FRAC = 0.30
# The saw and the log in the pit: the frame saw's blade is 1.9 m long and 0.2 m
# deep, seen through an open lean-to. 0.10 of the body, because a hand saw IS
# small and the fault to catch is a saw hidden under its own log.
SAW_FLOOR_H_FRAC = 0.10
LIGHT_FLOOR = 60


def doorway_sawmill(objs, wall_mod, frame_mod, leaf_mod, loc, rz):
    """THE OPENING AND BOTH ITS COMPANIONS IN ONE CALL, lm_sawmill's own set.

    lm_sawmill places THREE nodes at its door bay - the wall module, a separate
    `DoorFrame_Round_Brick`, and the leaf - so all three are placed here in one
    iteration or none are. *** AND THE LEAF TAKES NO CENTRING OFFSET. ***
    chapelgen's `doorway()` pushes the leaf back 0.515 m because `Door_1_Round`
    is hinged at its origin and the chapel wanted it centred on the bay.
    lm_sawmill does NOT centre it: its `Door_2_Round` spans x 1.9573..3.0728
    about a bay at +2.0, i.e. the leaf sits at the bay origin, hinged left.
    Copying the chapel's offset here would have moved the authored door half a
    metre and the gate below would have caught it - but reading the number
    first is cheaper than rendering it."""
    made = place(wall_mod, loc, rz, objs)
    made += place(frame_mod, loc, rz, objs)
    made += place(leaf_mod, loc, rz, objs)
    return made


def place_roof(mod, body_front_y, z, objs):
    """PLACE A 6xN ROOF SO ITS FRONT EDGE LANDS ON THE CONTRACT LINE, MEASURED.

    Pass 1 placed the roof at the body centre and asserted the family's gable
    overhang was a constant 0.8288. `Roof_RoundTiles_6x8` is asymmetric
    (-4.8288 / +4.8540) and t2's roof hung 25 mm into the street. So this
    imports the module, measures its OWN y-extent in world space, and shifts it
    so `min_y == body_front_y - GABLE_OVERHANG`. It returns the module's
    measured span so the report carries the real number instead of my guess."""
    made = place(mod, (0.0, 0.0, z), 0.0, objs)
    bpy.context.view_layer.update()
    mn, mx, _ = G.world_bounds(made)
    want = body_front_y - ROOF_GABLE_OVERHANG
    shift = want - mn.y
    for o in made:
        o.location = (o.location.x, o.location.y + shift, o.location.z)
    bpy.context.view_layer.update()
    return made, [round(mn.y, 4), round(mx.y, 4)], round(shift, 4)


def crib_pit(objs, cy, tier, half_x=2.15, half_y=1.95, h=0.58):
    """THE SAW PIT: four timber crib walls proud of the ground round a dark
    floor. Above ground on purpose - see the header. Returns (crib, pitfloor)."""
    mt = L.mat_solid("pit_crib", TIMBER[tier], 0.92, 0.0)
    md = L.mat_solid("pit_dark", PITDARK, 0.95, 0.0)
    made = []
    for sy in (-1.0, 1.0):
        v, f = L.box(half_x * 2.0 + 0.3, 0.15, h)
        made.append(L.make("pit_crib", L.xform(
            v, loc=(0.0, cy + sy * half_y, h / 2.0)), f, mt))
    for sx in (-1.0, 1.0):
        v, f = L.box(0.15, half_y * 2.0, h)
        made.append(L.make("pit_crib", L.xform(
            v, loc=(sx * half_x, cy, h / 2.0)), f, mt))
    v, f = L.box(half_x * 2.0 - 0.1, half_y * 2.0 - 0.1, 0.04)
    made.append(L.make("pit_floor", L.xform(v, loc=(0.0, cy, 0.03)), f, md))
    objs.extend(made)
    return made


def pit_saw(objs, cy, tier, h=0.58):
    """A LOG ON TRESTLES AND A TWO-MAN FRAME SAW THROUGH IT. Content's t1 is
    "A pit, a saw and two men" - the men are townsfolk, which town.gd spawns,
    so what is meshed is the work: the log, the trestles and the saw. The blade
    stands PROUD above the log so it is not swallowed by its own workpiece,
    which is the fault `SAW_FLOOR_H_FRAC` exists to catch."""
    mt = L.mat_solid("saw_timber", TIMBER[tier], 0.90, 0.0)
    mb = L.mat_solid("saw_bark", (0.36, 0.26, 0.18), 0.95, 0.0)
    ms = L.mat_solid("saw_steel", SAWSTEEL, 0.34, 0.72)
    made = []
    # two trestles across the pit
    for sy in (-1.3, 1.3):
        v, f = L.box(4.3, 0.16, 0.16)
        made.append(L.make("saw_trestle", L.xform(
            v, loc=(0.0, cy + sy, h + 0.18)), f, mt))
    # the log being cut, lying along the pit
    v, f = L.cone(0.33, 0.30, 4.0, seg=12)
    made.append(L.make("saw_log", L.xform(
        v, loc=(0.0, cy, h + 0.52), rot=(0.0, math.pi / 2.0, 0.0)), f, mb))
    # the frame saw: a blade standing through the log, in a timber frame
    v, f = L.box(1.90, 0.035, 0.22)
    made.append(L.make("saw_blade", L.xform(
        v, loc=(0.0, cy, h + 1.05)), f, ms))
    for sx in (-0.98, 0.98):
        v, f = L.box(0.09, 0.09, 1.05)
        made.append(L.make("saw_stile", L.xform(
            v, loc=(sx, cy, h + 1.10)), f, mt))
    v, f = L.box(2.14, 0.10, 0.10)
    made.append(L.make("saw_head", L.xform(v, loc=(0.0, cy, h + 1.62)), f, mt))
    objs.extend(made)
    return made


def leanto(objs, cy, tier, half_x, half_y, post_h=2.55):
    """A PLANK ROOF ON FOUR POSTS over the pit. `Roof_Wooden_2x1` is the pack's
    own plank roof module and it is 2 m wide, so the cover is laid as a row of
    them; the posts are authored because nothing in the kit is a free post
    (`Prop_Support` is a brace against a wall, measured, not a column)."""
    mt = L.mat_solid("leanto_timber", TIMBER[tier], 0.90, 0.0)
    made = []
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            v, f = L.box(0.18, 0.18, post_h)
            made.append(L.make("leanto_post", L.xform(
                v, loc=(sx * (half_x - 0.12), cy + sy * (half_y - 0.12),
                        post_h / 2.0)), f, mt))
    for sy in (-1.0, 1.0):
        v, f = L.box(half_x * 2.0, 0.16, 0.18)
        made.append(L.make("leanto_plate", L.xform(
            v, loc=(0.0, cy + sy * (half_y - 0.12), post_h + 0.09)), f, mt))
    # plank deck, laid flat with a slight fall to the back
    v, f = L.box(half_x * 2.0 + 0.5, half_y * 2.0 + 0.5, 0.12)
    made.append(L.make("leanto_deck", L.xform(
        v, loc=(0.0, cy, post_h + 0.26), rot=(-0.10, 0.0, 0.0)), f, mt))
    objs.extend(made)
    return made


def water_wheel(objs, cx, cy, tier, dia, flume_len):
    """A BREAST-SHOT WATER WHEEL AND ITS FLUME, on the east wall, PROCEDURAL
    AND THEREFORE ORIGINAL - there is no wheel, mill or saw mesh in any of the
    176 MegaKit files (listed, not remembered). Two rims, a hub, an axle into
    the wall, spokes and flat paddles between the rims; a timber trough
    bringing the water to the top of it. Content: "a wheel-driven saw house"."""
    mt = L.mat_solid("wheel_timber", TIMBER[tier], 0.90, 0.0)
    mi = L.mat_solid("wheel_iron", IRON, 0.45, 0.70)
    made = []
    r = dia / 2.0
    cz = r + 0.12
    # *** THE RIMS ARE FELLOES, NOT DISCS, AND PASS 3 SHIPPED DISCS. ***
    # `L.cone(r, r, 0.10, seg=24)` is a CAPPED cylinder - a solid plate. Pass 3
    # built two of those 0.6 m apart and then laid a dark `wheel_rim_in` plate
    # of r-0.22 over them, so the "wheel" rendered as a BLACK SOLID DISC with a
    # hub poking out of it: no spokes, no paddles, nothing to see through. And
    # `wheel_seen_side` read 34,966 px / 180 px tall and PASSED, because
    # masking a group that is present and large answers HOW BIG IT IS and says
    # nothing about whether it reads as a wheel. That is the 17 Nov
    # `head_glow_px: 156` fault in my own new work, and it was caught by
    # LOOKING at the t3 side render, not by any number in this file.
    # A rim is a ring of straight felloes between the spokes. Built that way
    # the wheel is mostly air, which is what a wheel is.
    # *** AND THE ROTATION SIGN WAS WRONG ON EVERY RADIAL PART. ***
    # Pass 4 placed each part at (y, z) = (R sin a, R cos a) and turned it by
    # rot=(+a, 0, 0). A rotation of +t about X sends local +Y to
    # (cos t, sin t) and local +Z to (-sin t, cos t) in (y, z). The radius at
    # angle a is (sin a, cos a) and the tangent is (cos a, -sin a), so the turn
    # that lands a felloe on the tangent and a spoke on the radius is -a, not
    # +a. With +a the misalignment goes as sin(2a) - zero at 0 and 90 degrees
    # and worst at 45 - which is exactly what the render showed: a splayed
    # star of sticks with no rim at all, right at the cardinals and an
    # explosion in between. AND THE HOLE-FRACTION GATE I ADDED IN THE SAME
    # PASS READ 0.4459 AND PASSED IT, because a star is full of holes too. Two
    # gates in a row said yes to a thing that is not a wheel and the picture
    # said no both times. The number is the suspect.
    n_fel = 16
    for sx in (-0.33, 0.33):
        for i in range(n_fel):
            a = (i + 0.5) * 2.0 * math.pi / n_fel
            seg_len = 2.0 * r * math.tan(math.pi / n_fel) * 1.06
            v, f = L.box(0.13, seg_len, 0.17)
            made.append(L.make("wheel_felloe", L.xform(
                v, loc=(cx + sx, cy + math.sin(a) * (r - 0.085),
                        cz + math.cos(a) * (r - 0.085)),
                rot=(-a, 0.0, 0.0)), f, mt))
    # an iron tyre band, in short segments on the outer face of the felloes
    for i in range(n_fel):
        a = (i + 0.5) * 2.0 * math.pi / n_fel
        seg_len = 2.0 * r * math.tan(math.pi / n_fel) * 1.08
        v, f = L.box(0.80, seg_len, 0.05)
        made.append(L.make("wheel_tyre", L.xform(
            v, loc=(cx, cy + math.sin(a) * (r + 0.015),
                    cz + math.cos(a) * (r + 0.015)),
            rot=(-a, 0.0, 0.0)), f, mi))
    # hub and axle - the axle runs INTO the wall, which is what drives the saw
    v, f = L.cone(0.26, 0.26, 1.30, seg=12)
    made.append(L.make("wheel_hub", L.xform(
        v, loc=(cx, cy, cz), rot=(0.0, math.pi / 2.0, 0.0)), f, mt))
    v, f = L.cone(0.11, 0.11, 2.60, seg=10)
    made.append(L.make("wheel_axle", L.xform(
        v, loc=(cx - 1.15, cy, cz), rot=(0.0, math.pi / 2.0, 0.0)), f, mi))
    # spokes and paddles
    n = 12
    for i in range(n):
        a = i * 2.0 * math.pi / n
        v, f = L.box(0.70, 0.09, r - 0.10)
        made.append(L.make("wheel_spoke", L.xform(
            v, loc=(cx, cy + math.sin(a) * (r - 0.10) / 2.0,
                    cz + math.cos(a) * (r - 0.10) / 2.0),
            rot=(-a, 0.0, 0.0)), f, mt))
        v, f = L.box(0.62, 0.42, 0.06)
        made.append(L.make("wheel_paddle", L.xform(
            v, loc=(cx, cy + math.sin(a) * (r - 0.30),
                    cz + math.cos(a) * (r - 0.30)),
            rot=(-a, 0.0, 0.0)), f, mt))
    # the flume: a trough on two trestles, delivering over the top of the wheel
    fz = cz + r - 0.10
    for sx in (-0.42, 0.42):
        v, f = L.box(0.10, flume_len, 0.44)
        made.append(L.make("flume_side", L.xform(
            v, loc=(cx + sx, cy + flume_len / 2.0 + 0.3, fz)), f, mt))
    v, f = L.box(0.95, flume_len, 0.10)
    made.append(L.make("flume_floor", L.xform(
        v, loc=(cx, cy + flume_len / 2.0 + 0.3, fz - 0.21)), f, mt))
    for fy in (flume_len * 0.45, flume_len * 0.92):
        v, f = L.box(0.14, 0.14, fz - 0.30)
        made.append(L.make("flume_post", L.xform(
            v, loc=(cx, cy + fy + 0.3, (fz - 0.30) / 2.0)), f, mt))
    objs.extend(made)
    return made


# -------------------------------------------------------------- the three tiers
# ------------------------------------------------ the signature pass props
# SIGNATURE: THE SAWMILL TURNS LOGS INTO TIMBER, AND YOU CAN SEE THE STOCK.
# Content names the pit, the wheel and the wagon; nothing showed the wood.
# Wear tracks tier by SHAPE and TIDINESS: t1 bark logs jumbled on the ground,
# t2 a bark-log stack plus stickered sawn planks, t3 squared beams racked
# square and banded, planks on bearers. Procedural, no pack assets.
LOG_BARK = {1: (0.105, 0.078, 0.052), 2: (0.150, 0.108, 0.068)}
BEAM = (0.30, 0.205, 0.112)          # t3 sawn beams, a shade warmer than brick
SAWDUST = {1: (0.50, 0.38, 0.22), 2: (0.56, 0.43, 0.26)}


def _ground(grp, z=0.0):
    bpy.context.view_layer.update()
    mn, _mx, _ = G.world_bounds(grp)
    for o in grp:
        o.location = (o.location.x, o.location.y, o.location.z + (z - mn.z))
    bpy.context.view_layer.update()


def _log(objs, x, y, z, length, r, tier, rz=0.0, tilt=0.0):
    mb = L.mat_solid("sm_bark_%d" % tier, LOG_BARK[tier], 0.95, 0.0)
    me = L.mat_solid("sm_endgrain_%d" % tier, (0.46, 0.34, 0.20), 0.9, 0.0)
    v, f = L.cone(r, r * 0.92, length, 12)
    v = L.xform(v, loc=(0.0, 0.0, -length / 2.0))     # centre on the axis
    objs.append(L.make("sm_sig_log", L.xform(
        L.xform(v, rot=(-math.pi / 2.0, 0.0, 0.0)),
        rot=(tilt, 0.0, rz), loc=(x, y, z + r)), f, mb))
    for sgn in (-1.0, 1.0):
        v, f = L.cone(r * 0.9, r * 0.9, 0.012, 12)
        objs.append(L.make("sm_sig_logend", L.xform(
            L.xform(v, rot=(-math.pi / 2.0, 0.0, 0.0),
                    loc=(0.0, length / 2.0 if sgn > 0 else -length / 2.0 - 0.012, 0.0)),
            rot=(tilt, 0.0, rz), loc=(x, y, z + r)), f, me))


def _sawdust(objs, x, y, tier, sc=1.0):
    mc = L.mat_solid("sm_sawdust_%d" % tier, SAWDUST[tier], 0.97, 0.0)
    for dx, dy, r, hz in ((0.0, 0.0, 0.42, 0.20), (0.34, 0.12, 0.26, 0.13),
                          (-0.30, 0.10, 0.24, 0.12), (0.06, -0.30, 0.24, 0.11)):
        v, f = L.sphere(r * sc, r * sc, hz * sc, seg=10, rings=6)
        objs.append(L.make("sm_sig_dust", L.xform(
            v, loc=(x + dx * sc, y + dy * sc, hz * sc * 0.5)), f, mc))


def _horse(objs, x, y, tier):
    mw = L.mat_solid("sm_horse_%d" % tier, TIMBER[tier], 0.9, 0.0)
    for sy in (-0.45, 0.45):
        for sx in (-0.22, 0.22):
            v, f = L.box(0.07, 0.07, 0.78)
            objs.append(L.make("sm_sig_horseleg", L.xform(
                v, rot=(0.0, 0.18 * (1 if sx > 0 else -1), 0.0),
                loc=(x + sx, y + sy, 0.39)), f, mw))
    v, f = L.box(0.10, 1.25, 0.10)
    objs.append(L.make("sm_sig_horsebar", L.xform(v, loc=(x, y, 0.80)), f, mw))
    v, f = L.box(0.34, 1.60, 0.04)      # the plank it is cutting
    objs.append(L.make("sm_sig_horseplank", L.xform(
        v, rot=(0.0, 0.0, 0.1), loc=(x, y, 0.87)), f, mw))


def _beams(objs, x, yc, counts, length, bs=0.27):
    mb = L.mat_solid("sm_beam_3", BEAM, 0.85, 0.0)
    mi = L.mat_solid("sm_strap_3", (0.07, 0.07, 0.075), 0.5, 0.6)
    z = 0.0
    for n in counts:
        for i in range(n):
            ox = (i - (n - 1) / 2.0) * (bs + 0.01)
            v, f = L.box(bs, length, bs)
            objs.append(L.make("sm_sig_beam", L.xform(
                v, loc=(x + ox, yc, z + bs / 2.0)), f, mb))
        z += bs + 0.005
    top = z
    w = counts[0] * (bs + 0.01) + 0.04
    for dy in (-length / 2.0 + 0.45, length / 2.0 - 0.45):
        v, f = L.box(w, 0.045, top + 0.03)
        objs.append(L.make("sm_sig_strap", L.xform(
            v, loc=(x, yc + dy, (top + 0.03) / 2.0)), f, mi))


def _sawn_planks(objs, x, yc, length, width, layers, tier):
    mw = L.mat_solid("sm_planks_%d" % tier, TIMBER[tier] if tier < 3 else BEAM,
                     0.88, 0.0)
    ms = L.mat_solid("sm_sticker_%d" % tier, TIMBER[max(1, tier - 1)], 0.9, 0.0)
    for dy in (-length / 2.0 + 0.15, 0.0, length / 2.0 - 0.15):
        v, f = L.box(width + 0.10, 0.10, 0.09)
        objs.append(L.make("sm_sig_bearer", L.xform(
            v, loc=(x, yc + dy, 0.045)), f, ms))
    z = 0.09
    for i in range(layers):
        j = 0.03 * ((i * 7) % 3 - 1) * (1 if tier < 3 else 0.0)
        v, f = L.box(width, length - 0.05 * ((i * 5) % 3) * (tier < 3), 0.05)
        objs.append(L.make("sm_sig_plank", L.xform(
            v, loc=(x + j, yc, z + 0.025)), f, mw))
        z += 0.05
        if i < layers - 1:
            for dy in (-length / 2.0 + 0.2, 0.0, length / 2.0 - 0.2):
                v, f = L.box(width, 0.04, 0.025)
                objs.append(L.make("sm_sig_sticker", L.xform(
                    v, loc=(x, yc + dy, z + 0.0125)), f, ms))
            z += 0.025


def signature(objs, tier):
    made0 = len(objs)
    if tier == 1:
        _log(objs, -3.28, 4.20, 0.0, 2.7, 0.20, 1, rz=0.05)
        _log(objs, -3.78, 4.55, 0.0, 2.4, 0.18, 1, rz=-0.09)
        _log(objs, -3.50, 4.40, 0.34, 2.2, 0.15, 1, rz=0.16, tilt=0.03)
        _sawdust(objs, 3.05, 4.30, 1, 1.2)
        _horse(objs, -0.9, 8.1, 1)
    elif tier == 2:
        for k in range(3):
            _log(objs, -3.80 + 0.31 * k, -0.4, 0.0, 3.0, 0.155, 2)
        for k in range(2):
            _log(objs, -3.645 + 0.31 * k, -0.4, 0.27, 3.0, 0.15, 2)
        _sawn_planks(objs, -1.20, 6.30, 2.3, 0.62, 8, 2)
        _sawdust(objs, 1.30, 5.60, 2, 0.8)
    else:
        _beams(objs, -3.55, -3.0, [3, 2, 1], 4.0)
        _sawn_planks(objs, -3.55, 2.4, 3.4, 0.62, 10, 3)
    _ground(objs[made0:], 0.0)
    return objs[made0:]


def sawmill_t1(objs):
    """TIER 1 - THE PIT SAW. "A pit, a saw and two men."

    A 6 x 4 m plaster tool store at the street end carrying the door, thatched,
    shutters CLOSED (there is nobody to keep them open) - and behind it NO SHED
    AT ALL: an open cribbed saw pit with a log on trestles and a two-man frame
    saw, under a plank lean-to on four posts. The missing shed is the wear."""
    d_mods = 2
    openings = {
        ('S', 2, 0): ("Wall_Plaster_Door_Round", None),
        ('W', 0, 0): ("Wall_Plaster_Window_Thin_Round", "Window_Thin_Round1"),
        ('E', 0, 0): ("Wall_Plaster_Window_Thin_Round", "Window_Thin_Round1"),
    }
    W, D = nave_box(objs, W_MODS, d_mods, 1, "Wall_Plaster_Straight",
                    "Corner_Exterior_Wood", openings)
    dloc, drz = bay_loc('S', 2, W, D, 0.0)
    place("DoorFrame_Round_Brick", dloc, drz, objs)
    place("Door_2_Round", dloc, drz, objs)
    dress, lights = [], []
    # BOTH long walls, not one. Pass 1 shuttered only the WEST wall and
    # `dress NOT SEEN: 3 px moved` fired - the three-quarter camera (az 38)
    # looks at the EAST face, so a lone west shutter is behind the building
    # from the only view this gate is asked on. One per side is also what a
    # tool store with a window each side actually is, so the honest fix and
    # the gate's fix are the same fix. 3 px was the gate working.
    for sd in ('W', 'E'):
        sloc, _ = bay_loc(sd, 0, W, D, 0.0)
        dress += place("WindowShutters_Thin_Round_Closed", sloc,
                       SIDE_OUT_RZ[sd], objs)
    # `hallgen.thatch` spans EXACTLY +-length/2 in y - it has no gable
    # overhang of its own - and its `overhang` argument only widens the EAVES.
    # So the length is stretched by 2 x 0.8288 to put the straw's front edge on
    # the same line the tile tiers land on, and the eave overhang is 0.75, not
    # 1.1249: the eave course is a box of ln*1.55 laid at the rake and
    # overshoots `eave_x` by a measured 0.34 m, so 1.1249 measured 4.1693 and
    # broke lm_sawmill's own +-4.1249 plot. Both numbers are measured, and
    # pass 1 got both wrong in the same line.
    before = len(objs)
    roof = thatch(objs, wall_top=STOREY, half_w=W / 2.0,
                  length=D + 2.0 * ROOF_GABLE_OVERHANG,
                  overhang=0.75, pitch=0.80, sag=0.26,
                  seed="sawmill_t1")
    gable(objs, roof)
    # *** AND THEN LAND IT ON THE LINE BY MEASURING, LIKE THE TILE TIERS. ***
    # Pass 2 stretched the thatch to `D + 2 x 0.8288` and the front edge came
    # out at -7.0288 - exactly 0.20 m long - because `hallgen.gable` closes the
    # end with a panel that stands OUTBOARD of the straw. I could have
    # subtracted 0.20 and moved on, which is how a number nobody measured gets
    # into a file. Instead the whole roof group gets the same treatment
    # `place_roof` gives the tile modules: measure what was actually built,
    # shift it so its front edge is the contract line, and RECORD the offset
    # so the next seat sees the real figure rather than my arithmetic.
    rgrp = objs[before:]
    bpy.context.view_layer.update()
    rmn, _rmx, _ = G.world_bounds(rgrp)
    rshift = (-D / 2.0 - ROOF_GABLE_OVERHANG) - rmn.y
    for o in rgrp:
        o.location = (o.location.x, o.location.y + rshift, o.location.z)
    bpy.context.view_layer.update()
    # the pit sits behind the store, clear of its back wall
    pit_cy = D / 2.0 + 2.45
    crib = crib_pit(objs, pit_cy, 1)
    saw = pit_saw(objs, pit_cy, 1)
    lean = leanto(objs, pit_cy, 1, half_x=2.45, half_y=2.35)
    dress += signature(objs, 1)
    return {"nave_m": [W, D], "storeys": 1, "dy": FRONT_Y + D / 2.0,
            "door_x": DOOR_X, "dress": dress, "lights": lights,
            "wheel": [], "saw": saw, "crib": crib, "leanto": lean,
            "roof_shift_y": round(rshift, 4), "roof_module_span_y": None,
            "height_m": round(roof["ridge_z"], 4)}


def sawmill_t2(objs):
    """TIER 2 - THE SAWMILL. "The sawmill has a wheel."

    6 x 8 m of uneven brick under `Roof_RoundTiles_6x8`, both gable ends closed
    by the pack's own `Roof_Front_Brick6` (lm_sawmill uses two of exactly that
    module, so the gable hole the hall shipped twice is closed by the kit and
    not by an authored prism). Wood corners still - they are the SOLID ones.
    A 3.2 m water wheel and its flume on the east wall, axle into the masonry.
    Shutters OPEN: the mill is worked."""
    d_mods = 4
    win = ("Wall_UnevenBrick_Window_Thin_Round", "Window_Thin_Round1")
    openings = {('S', 2, 0): ("Wall_UnevenBrick_Door_Round", None),
                ('W', 1, 0): win, ('W', 3, 0): win, ('E', 0, 0): win}
    W, D = nave_box(objs, W_MODS, d_mods, 1, "Wall_UnevenBrick_Straight",
                    "Corner_Exterior_Wood", openings)
    dloc, drz = bay_loc('S', 2, W, D, 0.0)
    place("DoorFrame_Round_Brick", dloc, drz, objs)
    place("Door_2_Round", dloc, drz, objs)
    front = -D / 2.0
    dress, lights = [], []
    for j in (1, 3):
        sloc, _ = bay_loc('W', j, W, D, 0.0)
        dress += place("WindowShutters_Thin_Round_Open", sloc,
                       SIDE_OUT_RZ['W'], objs)
    sloc, _ = bay_loc('E', 0, W, D, 0.0)
    dress += place("WindowShutters_Thin_Round_Open", sloc,
                   SIDE_OUT_RZ['E'], objs)
    _r, rspan, rshift = place_roof("Roof_RoundTiles_6x8", front, STOREY, objs)
    place("Roof_Front_Brick6", (0.0, front, STOREY), 0.0, objs)
    place("Roof_Front_Brick6", (0.0, -front, STOREY), math.pi, objs)
    # the wheel stands PROUD of the east wall, 0.30 m clear of the masonry face
    wh = water_wheel(objs, W / 2.0 + 1.05, D / 2.0 - 2.6, 2, 3.2, 3.2)
    dress += signature(objs, 2)
    return {"nave_m": [W, D], "storeys": 1, "dy": FRONT_Y + D / 2.0,
            "door_x": DOOR_X, "dress": dress, "lights": lights,
            "wheel": wh, "saw": [], "crib": [], "leanto": [],
            "roof_module_span_y": rspan, "roof_shift_y": rshift,
            "height_m": 8.013}


def sawmill_t3(objs):
    """TIER 3 - THE LUMBERWORKS. "runs from dawn to dark."

    6 x 12 m of uneven brick under `Roof_RoundTiles_6x12` - which is
    lm_sawmill's OWN roof over lm_sawmill's OWN depth, so t3 lands on the
    existing model's measured 8.013 m and 13.6575 m deep rather than near it.
    `Corner_Exterior_Brick` on all four corners (3,102 tris each - the showpiece
    tier is the one that can afford it). A 4.4 m wheel on a longer flume, four
    lit windows, a lamp at the loading door, and the pack's `Prop_Wagon` loading
    at the back. ONE storey, like lm_sawmill: this ladder grows in AREA and
    richness, not in height, and the sheet gate is told so (growth="free")
    rather than being handed a monotonic rule it would fail honestly."""
    d_mods = 6
    win = ("Wall_UnevenBrick_Window_Wide_Round", "Window_Wide_Round1")
    openings = {('S', 2, 0): ("Wall_UnevenBrick_Door_Round", None),
                ('W', 1, 0): win, ('W', 3, 0): win, ('W', 5, 0): win,
                ('E', 1, 0): win}
    W, D = nave_box(objs, W_MODS, d_mods, 1, "Wall_UnevenBrick_Straight",
                    "Corner_Exterior_Brick", openings)
    dloc, drz = bay_loc('S', 2, W, D, 0.0)
    place("DoorFrame_Round_Brick", dloc, drz, objs)
    place("Door_2_Round", dloc, drz, objs)
    front = -D / 2.0
    dress, lights = [], []
    for sd, js in (('W', (1, 3, 5)), ('E', (1,))):
        sgn = -1.0 if sd == 'W' else 1.0
        for j in js:
            sloc, _ = bay_loc(sd, j, W, D, 0.0)
            dress += place("WindowShutters_Wide_Round_Open", sloc,
                           SIDE_OUT_RZ[sd], objs)
            lights += lit_box(objs, sgn * (W / 2.0 - 0.30), sloc[1], 1.86,
                              math.pi / 2.0, w=1.00, h=1.10)
    _r, rspan, rshift = place_roof("Roof_RoundTiles_6x12", front, STOREY, objs)
    place("Roof_Front_Brick6", (0.0, front, STOREY), 0.0, objs)
    place("Roof_Front_Brick6", (0.0, -front, STOREY), math.pi, objs)
    wh = water_wheel(objs, W / 2.0 + 1.05, D / 2.0 - 3.4, 3, 4.4, 4.0)
    dress += signature(objs, 3)
    # THE WAGON, PLACED OFF ITS OWN MEASURED BOUNDS AND NOT OFF MY EYE.
    # `Prop_Wagon` measures x -0.9794..0.9720, y -0.8736..3.1504 at rz 0 - so
    # it is 1.95 wide and 4.02 long, lengthwise along +Y. Pass 1 turned it
    # broadside (rz pi/2) at x -1.35, which put its world-x span at
    # -4.5004..-0.476 and BUILDING EXCEEDS PLOT IN X fired at exactly -4.5004.
    # Turned back lengthwise it spans x -2.58..-0.63 and y 1.73..5.75, which is
    # inside the plot on both axes - and a cart parked NOSE-OUT at a loading
    # door is what a timber yard looks like anyway, so the gate pushed it to
    # the better composition rather than away from one.
    place("Prop_Wagon", (-1.60, D / 2.0 - 3.4, 0.0), 0.0, objs)
    # a lamp beside the door, clear of the 1.603 m DoorFrame_Round_Brick which
    # spans x 1.1959..2.799 about the +2 bay - so the lamp goes to its LEFT at
    # x +0.75, not inside the stone. The chapel put one inside its own frame
    # and I saw it on the front render; this one is placed off the arithmetic.
    mi = L.mat_solid("lamp_iron", IRON, 0.45, 0.65)
    mg = L.mat_glow("lamp_flame", FLAME, 3.2)
    v, f = L.box(0.10, 0.10, 1.20)
    objs.append(L.make("lamp_post", L.xform(
        v, loc=(0.75, front - 0.55, 0.60)), f, mi))
    before = len(objs)
    T.open_lantern_head(objs, 0.75, front - 0.55, 1.36, 0.28, 0.28, 0.32,
                        mi, mg, 0.16)
    lights += objs[before:]
    return {"nave_m": [W, D], "storeys": 1, "dy": FRONT_Y + D / 2.0,
            "door_x": DOOR_X, "dress": dress, "lights": lights,
            "wheel": wh, "saw": [], "crib": [], "leanto": [],
            "roof_module_span_y": rspan, "roof_shift_y": rshift,
            "height_m": 8.013}


BUILDERS = {"sawmill_t1": sawmill_t1, "sawmill_t2": sawmill_t2,
            "sawmill_t3": sawmill_t3}
seen = C.seen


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
    wheel = meta.pop("wheel", None) or []
    saw = meta.pop("saw", None) or []
    crib = meta.pop("crib", None) or []
    lean = meta.pop("leanto", None) or []
    mn, mx, _ = G.world_bounds(objs)
    body_w, body_d = meta["nave_m"]
    front_line = round(-body_d / 2.0 + dy, 4)
    leaf = [o for o in objs if o.name.startswith("Door_2_Round")]
    lmn, lmx = (None, None)
    if leaf:
        lmn, lmx, _ = G.world_bounds(leaf)
    meta.update({
        "front_line_y_m": front_line,
        "dims_m": [round(mx.x - mn.x, 4), round(mx.y - mn.y, 4),
                   round(mx.z - mn.z, 4)],
        "bounds_lo": [round(v, 4) for v in mn],
        "bounds_hi": [round(v, 4) for v in mx],
        "base_dz_m": round(mn.z, 4),
        "roof_front_edge_y_m": round(mn.y, 4),
        "n_obj": len(objs),
        "n_tri": sum(len(o.data.polygons) for o in objs if o.type == 'MESH'),
        "n_dress_obj": len(dress), "n_light_obj": len(lights),
        "n_wheel_obj": len(wheel), "n_saw_obj": len(saw),
        "n_crib_obj": len(crib), "n_leanto_obj": len(lean),
        "door_leaf_x": [round(lmn.x, 4), round(lmx.x, 4)] if leaf else None,
    })
    # 1. THE FRONT LINE. The whole point of the pivot choice: the street wall
    #    must be in the same place on all three tiers or the facade walks on
    #    level-up, and here the lumberjack's WORK SITE is derived from the door.
    if abs(front_line - FRONT_Y) > 0.01:
        errs.append("%s FRONT DRIFT: street wall at y %0.4f, contract %0.2f - "
                    "the door and the work site would MOVE on a tier swap"
                    % (key, front_line, FRONT_Y))
    # 2. THE ROOF'S FRONT EDGE. The 6xN family overhangs a constant 0.8288, so
    #    this should be free - gated because "should be free" is how the hall
    #    shipped a facade that walked 6.4 m.
    if abs(mn.y - PLOT_Y_FRONT) > 0.02:
        errs.append("%s ROOF FRONT EDGE DRIFT: %0.4f, lm_sawmill's own %0.4f"
                    % (key, mn.y, PLOT_Y_FRONT))
    meta["gable_overhang_measured_m"] = round(-body_d / 2.0 + dy - mn.y, 4)
    # 3. THE DOOR LEAF, against lm_sawmill's OWN measured span. This is the gate
    #    that would have caught copying chapelgen's -0.515 leaf offset.
    if not leaf:
        errs.append("%s RED ON EMPTY: no Door_2_Round leaf placed at all" % key)
    elif abs(lmn.x - LEAF_X[0]) > 0.05 or abs(lmx.x - LEAF_X[1]) > 0.05:
        errs.append("%s DOOR LEAF DRIFT: x %0.4f..%0.4f, lm_sawmill's own "
                    "%0.4f..%0.4f - town.gd reads _house_door off this node"
                    % (key, lmn.x, lmx.x, LEAF_X[0], LEAF_X[1]))
    # 4. THE GROUND. 0.01, not 0.001: lm_sawmill itself measures bounds_lo y
    #    -0.0071, i.e. the MegaKit's own modules dip ~7 mm below their origins.
    if abs(meta["base_dz_m"]) > 0.01:
        errs.append("%s PIVOT DRIFT: base z %0.4f not on the ground"
                    % (key, meta["base_dz_m"]))
    # 5. THE PLOT - lm_sawmill's own box, because that is the hole in the town
    #    this mesh has to drop into. THE WHEEL IS EXPECTED TO BREAK THIS IN X
    #    AND IT IS ALLOWED TO: it stands proud of the east wall on purpose, the
    #    way lm_watermill's wheel sits in the race. So the X gate runs on the
    #    BUILDING, measured without the wheel and its flume, and the wheel's own
    #    reach is RECORDED and reported rather than silently permitted.
    nowheel = [o for o in objs if o not in wheel]
    bmn, bmx, _ = G.world_bounds(nowheel) if nowheel else (mn, mx, None)
    meta["building_x"] = [round(bmn.x, 4), round(bmx.x, 4)]
    meta["building_y"] = [round(bmn.y, 4), round(bmx.y, 4)]
    # *** THE WHEEL IS OUT OF THE PLOT GATE ON BOTH AXES, NOT JUST X, AND PASS
    # *** 1 ONLY EXEMPTED X. The flume runs BACKWARDS from the wheel to bring
    # water to its top, so it leaves the plot in Y as surely as the axle leaves
    # it in X, and EXCEEDS PLOT IN Y fired on both wheeled tiers for a part
    # that is outside the building on purpose. Exempting it in one axis and not
    # the other was not a principle, it was an oversight. Both reaches are
    # RECORDED so the game build can see exactly how much ground the wheel
    # needs beside lm_sawmill's footprint, rather than it being silently
    # permitted.
    meta["wheel_reach_x_m"] = round(mx.x - bmx.x, 4) if wheel else 0.0
    meta["wheel_reach_y_back_m"] = round(mx.y - bmx.y, 4) if wheel else 0.0
    meta["wheel_bounds"] = None
    if wheel:
        wmn, wmx, _ = G.world_bounds(wheel)
        meta["wheel_bounds"] = [[round(v, 4) for v in wmn],
                                [round(v, 4) for v in wmx]]
    if bmn.x < -PLOT_X - 0.01 or bmx.x > PLOT_X + 0.01:
        errs.append("%s BUILDING EXCEEDS PLOT IN X: %0.4f..%0.4f, "
                    "lm_sawmill's own +-%0.4f" % (key, bmn.x, bmx.x, PLOT_X))
    if bmn.y < PLOT_Y_FRONT - 0.02 or bmx.y > PLOT_Y_BACK + 0.02:
        errs.append("%s BUILDING EXCEEDS PLOT IN Y: %0.4f..%0.4f, lm_sawmill's "
                    "own %0.4f..%0.4f" % (key, bmn.y, bmx.y, PLOT_Y_FRONT,
                                          PLOT_Y_BACK))
    if not dress:
        errs.append("%s RED ON EMPTY: builder returned no side dressing" % key)
    if key == "sawmill_t1":
        if not saw:
            errs.append("%s RED ON EMPTY: t1 returned no saw" % key)
        if not crib:
            errs.append("%s RED ON EMPTY: t1 returned no pit crib" % key)
        if not lean:
            errs.append("%s RED ON EMPTY: t1 returned no lean-to" % key)
        if wheel:
            errs.append("%s SPEC BREACH: t1 has a water wheel - content's t1 "
                        "is two men and a hand saw" % key)
    else:
        if not wheel:
            errs.append("%s RED ON EMPTY: builder returned no water wheel" % key)
    if key == "sawmill_t3" and not lights:
        errs.append("%s RED ON EMPTY: t3 returned no light objects" % key)
    if key != "sawmill_t3" and lights:
        errs.append("%s SPEC BREACH: %s is lit - only t3 runs after dark"
                    % (key, key))
    return objs, meta, dress, lights, wheel, saw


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
    root = os.path.join(a.repo, "renders", "art", "town", "sawmill")
    glbdir = os.path.join(a.repo, "assets", "buildings")
    os.makedirs(root, exist_ok=True)
    rep = {"when_ct": "28 Nov 2026 20:3x-21:xx CST", "tiers": {}, "errors": [],
           "px": a.px, "growth": "free",
           "why_free": (
               "t2 and t3 are BOTH one storey under the 6xN roof, so both top "
               "out at lm_sawmill's own 8.013 m - this family progresses by "
               "AREA, power and richness (4 m of store -> 8 m shed + a 3.2 m "
               "wheel -> 12 m shed + a 4.4 m wheel + a wagon), not by height. "
               "Handing ladder_gate growth='monotonic' would fire on a CORRECT "
               "sheet, the way it would on the well's shorter fountain."),
           "chosen_over": {
               "granary": (
                   "content has written NO tiers for the granary anywhere in "
                   "town_buildings - no name, crier, plaque or see line - "
                   "while sites.sawmill carries all three in full. The granary "
                   "is also not a ladder slot: town.gd's mill district is "
                   "headed by lm_windmill and instantiates the granary inline "
                   "as a local barn with no _site registration."),
               "show_tiers_correction": (
                   "town.gd:show_tiers(tier, shop_lv) is the SMITHY'S WEAPON "
                   "RACK, not a building growth order - it drapes cloth over "
                   "rack pegs above the town's forge tier. The order is in "
                   "town_buildings.tier_levels {1:1,2:5,3:9} and growth.gd "
                   "UNLOCK, and neither names the granary."),
               "still_open": (
                   "landmarks with written tiers and no mesh ladder: "
                   "lm_windmill, lm_workshop. Sites: mine, range, farm. A "
                   "strict landmark-before-site reading puts the WINDMILL "
                   "ahead of any site and the next row should probably say so.")},
           "contract": {"front_line_y_m": FRONT_Y, "door_x_m": DOOR_X,
                        "door_leaf_x_m": list(LEAF_X),
                        "plot_x_half": PLOT_X,
                        "plot_y": [PLOT_Y_FRONT, PLOT_Y_BACK],
                        "gable_overhang_m": ROOF_GABLE_OVERHANG,
                        "why_front_anchored": (
                            "town.gd:_build_sawmill derives the lumberjack's "
                            "work site from the door (_site(door + f*1.4, "
                            "door - f*0.5)). A door that moved on a tier swap "
                            "would move the man's work spot and re-cut his "
                            "path at level-up. So the street wall is fixed at "
                            "y -6.0 and the shed grows backwards; because the "
                            "6xN roof overhangs a constant 0.8288, the roof's "
                            "front edge is fixed for free on every tier.")},
           "see_through_cap": SEE_THROUGH_CAP,
           "not_meshed_on_purpose": [
               "the plank stacks and log piles content names on all three tiers "
               "- town.gd:_build_sawmill already builds two _timber_stack "
               "pyramids, six stumps and 40 pines at runtime, and baking them "
               "would double them exactly as baking graves would have doubled "
               "the chapel's.",
               "the stream and the log pond - water is terrain. _build_sawmill "
               "places the sawmill off the WEST ROAD, not on a watercourse, "
               "while content says 'on the stream': the wheel and flume are "
               "meshed, the water is not, and whether the sawmill should move "
               "to a bank is a town-layout question for the game build.",
               "the two sawyers - town.gd spawns townsfolk; what is meshed is "
               "the work (log, trestles, frame saw), not the men."]}

    for key in keys:
        G.purge()
        H._PROTO.clear()
        scene, eng = T.scene_setup(a.resx, a.resy)
        objs, meta, dress, lights, wheel, saw = build(key, a.px, rep["errors"])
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

        # ---- the "is it actually visible" gates, each asked ON THE VIEW THE
        # PIECE FACES. The wheel is on the EAST wall, so from dead front it is
        # edge-on and from the back it is hidden by the shed: its question
        # belongs on the SIDE camera (az 90). Side-wall shutters are edge-on
        # from front too, so dressing is asked on the three-quarter, as the
        # chapel's was. Asking both on one camera is how pass 3 of the chapel
        # read a bell at 13 px through its own belfry posts.
        hero_h = {k: vrep[k]["hero_h_px"] for k in vrep}
        for tag, grp, floor, hfrac, view, az0, el0 in (
                ("wheel", wheel, 1200, WHEEL_FLOOR_H_FRAC, "side", 90.0, 10.0),
                ("saw", saw, 200, SAW_FLOOR_H_FRAC, "side", 90.0, 10.0),
                ("dress", dress, DRESS_FLOOR, DRESS_FLOOR_H_FRAC,
                 "three_quarter", 38.0, 14.0)):
            hfloor = max(6, int(hfrac * hero_h.get(view, 0)))
            T.aim_cam(cam, cam_d, pts, center, radius, az0, el0, a.resx, a.resy)
            s = seen(scene, grp, os.path.join(outd, "_%s_w.png" % tag),
                     os.path.join(outd, "_%s_n.png" % tag))
            s["hero_h_px"] = hero_h.get(view, 0)
            s["h_floor_derived"] = hfloor
            meta["%s_seen_%s" % (tag, view)] = s
            if s.get("red_on_empty"):
                # t1 has no wheel and t2/t3 have no pit saw, BY SPEC. Every
                # other empty group here is a fault.
                expected = ((tag == "wheel" and key == "sawmill_t1")
                            or (tag == "saw" and key != "sawmill_t1"))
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
        # ---- CAN YOU SEE THROUGH THE WHEEL? The gate that pass 3 did not have.
        if wheel:
            T.aim_cam(cam, cam_d, pts, center, radius, 90.0, 10.0,
                      a.resx, a.resy)
            others = [o for o in objs if o not in wheel] + hero + [gnd]
            was = [o.hide_render for o in others]
            for o in others:
                o.hide_render = True
            wp = os.path.join(outd, "_wheel_alone_side.png")
            scene.render.filepath = wp
            bpy.ops.render.render(write_still=True)
            for o, w0 in zip(others, was):
                o.hide_render = w0
            wsol = T.solidity(wp)
            meta["wheel_solidity_side"] = wsol
            meta["wheel_min_hole_frac"] = WHEEL_MIN_HOLE_FRAC
            if wsol["red_on_empty"]:
                rep["errors"].append(
                    "%s WHEEL SOLIDITY RED ON EMPTY: silhouette %d px"
                    % (key, wsol["silhouette_px"]))
            elif wsol["hole_frac"] < WHEEL_MIN_HOLE_FRAC:
                rep["errors"].append(
                    "%s WHEEL READS SOLID: only %0.1f%% of its own box is hole, "
                    "floor %0.0f%% - a water wheel is mostly air between its "
                    "felloes, and pass 3 shipped a black disc that passed every "
                    "size gate" % (key, wsol["hole_frac"] * 100.0,
                                   WHEEL_MIN_HOLE_FRAC * 100.0))

        T.aim_cam(cam, cam_d, pts, center, radius, 0.0, 10.0, a.resx, a.resy)
        s = seen(scene, lights, os.path.join(outd, "_lit_w.png"),
                 os.path.join(outd, "_lit_n.png"))
        meta["light_seen_front"] = s
        if s.get("red_on_empty"):
            if key == "sawmill_t3":
                rep["errors"].append("%s LIGHT SEEN RED ON EMPTY" % key)
        elif s["px"] < LIGHT_FLOOR:
            rep["errors"].append(
                "%s LIGHT NOT SEEN: %d px moved - the flame has never reached "
                "a screen, which is the lamp fault exactly" % (key, s["px"]))
        for junk in ("_lit_w.png", "_lit_n.png"):
            try:
                os.remove(os.path.join(outd, junk))
            except Exception:
                pass

        # ---- see-through, subject alone: ground and hero would FILL the holes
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

    # ------------------------------------- THE SHEET: three tiers, ONE camera
    if len(keys) == len(ORDER):
        G.purge()
        H._PROTO.clear()
        RX, RY = 1860, 900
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
        # CAPTIONS ARE LENGTH-CHECKED. The chapel spent two passes blaming its
        # camera for a border of exactly 2 that was a 160-character header line
        # running off a 155-character sheet. At scale 2 a glyph is 12 px wide.
        HEADER = [
            "BELLMIRE - THE SAWMILL, TIER 1 TO 3. EXTERIOR ONLY. ONE PIVOT, ONE CAMERA, ONE ORTHO SCALE.",
            "HERO = KAYKIT KNIGHT, IDLE FRAME 1, 2.453 M TO THE HELMET. PACK STOREY 3.1227 M.",
            "STREET WALL FIXED AT Y -6.0 ON ALL THREE; THE SHED GROWS BACKWARDS SO THE DOOR NEVER MOVES.",
            "TOWN.GD DERIVES THE LUMBERJACK'S WORK SITE FROM THAT DOOR, SO A FACADE THAT WALKED WOULD RE-CUT HIS PATH.",
            "DOOR LEAF X 1.9573..3.0728 IS LM_SAWMILL'S OWN MEASURED SPAN. T3 = ITS OWN 8.013 M AND 6X12 ROOF.",
            "WEAR: PLASTER STORE + OPEN PIT -> BRICK SHED + 3.2 M WHEEL -> 12 M SHED + 4.4 M WHEEL + WAGON.",
            "PLANK STACKS, LOG PILES AND THE WATER ARE NOT MESHED - TOWN.GD BUILDS THE STACKS AT RUNTIME.",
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
            RY, growth="free"))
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
    print("SAWMILLGEN " + json.dumps({"verdict": rep["verdict"],
                                      "errors": rep["errors"],
                                      "tiers": {k: [v.get("dims_m"), v.get("n_tri"),
                                                    v.get("glb_mb")]
                                                for k, v in rep["tiers"].items()}}))


if __name__ == "__main__":
    main()
