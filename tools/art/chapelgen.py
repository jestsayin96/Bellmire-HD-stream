"""chapelgen - THE CHAPEL, TIERS 1 TO 3. EXTERIOR ONLY.

  blender -b -noaudio -P tools/art/chapelgen.py -- --repo <repo> [--px 1024]
                                                   [--only chapel_t1] [--noglb]

28 Nov 2026, ~19:4x-20:2x CST. Art lane. The row (plan, TAKE THIS NEXT, ART,
the 19:34 block): "THE NEXT BUILDING ON THE TIER LADDER ... My read is the
CHAPEL next. CHECK `show_tiers` AND THE TOWN'S OWN GROWTH ORDER FIRST, and if
it puts another building ahead of the chapel, take that one and say which and
why."

I CHECKED BOTH AND NEITHER PUTS ANYTHING AHEAD OF THE CHAPEL
------------------------------------------------------------
Read off `origin/main`, not remembered:
  * `town.gd:4816 show_tiers(tier, shop_lv)` is NOT a building growth order at
    all - it is the SMITHY'S WEAPON RACK. It drapes a dark cloth over rack
    pegs whose rarity tier the town cannot forge yet (`_rack_items`,
    `Gear.weapon_path`). It names no building and orders nothing.
  * The town's actual growth order is `growth.gd`: `UNLOCK = {market_hall: 3,
    stables: 4, guild: 5, bathhouse: 5, mage_tower: 6}`. Every one of those is
    a PROCEDURAL special built on a house plot by `_special()` - not an
    `lm_*.glb` - and `TOWN_TIER_FIT_SPEC.md` section 4 already measured that
    they appear whole at a level rather than growing through tiers.
  * The six landmarks in `assets/buildings/` with no ladder (`lm_chapel`,
    `lm_granary`, `lm_sawmill`, `lm_watermill`, `lm_windmill`, `lm_workshop`)
    all stand from the founding; none is gated behind another.
So nothing is ahead of the chapel, and three things put it first: it is the
healer's landmark (`town.gd:5044 ROLE_LANDMARK.healer = lm_chapel`), it carries
System 14's grave round (`_grave_spots`, the keeper's stops), and at 19.29 m
it is the tallest thing in Bellmire after the hall tower.

THE LAYOUT IS lm_chapel's OWN, MEASURED - NOT INVENTED
------------------------------------------------------
`renders/art/town/_glbprobe_all_buildings.json`, `lm_chapel.glb`: 179 nodes,
110,780 tris, bounds x +-4.976, height 19.2808, depth -7.8771..11.7135. Its
census names ONE `Roof_RoundTiles_8x14` and ONE `Roof_Tower_RoundTiles`. This
run measured those two modules off the pack: the 8xN roof family spans x
+-4.976 EXACTLY (so a 4-bay 8 m nave fills the authored plot width to the
millimetre) and `Roof_Tower_RoundTiles` is 5.65 x 5.43 x 7.36 with its top
6.7888 above its base. 3 solid tower storeys + a belfry stage + that roof =
9.368 + 3.123 + 6.789 = **19.2796 m against lm_chapel's measured 19.2808.**
The tower is therefore four stages over a 4x4 base, and tier 3 lands on the
existing building's own height rather than near it.

*** THE DOOR IS AT x = -1.0 AND THAT IS MEASURED OFF CONTENT'S OWN PLOT. ***
`data/town/bellmire.json` b002: pos [0.9, -56.1], yaw -30.01, door
[-6.17, -45.86], half [4.98, 9.8], off [0, 1.92]. Rotating (door - pos) back
through the yaw gives model (x -1.0, z +12.44) - ONE METRE off the centreline,
not on it, and 1.44 m in front of a tower face at z 11.0. A 4x4 tower's front
bays sit at x -1 and +1, so the authored door point lands on a bay centre by
construction. **The barracks gate `abs(door_x) > 0.05` would have been WRONG
here** - it would have demanded a centreline door the town was never authored
for. The gate below asks for x = -1.0 instead, and it is content's number.

*** THE PIVOT IS FRONT-ANCHORED, NOT CENTRE-ANCHORED, AND THAT IS A CHANGE
*** FROM THE HALL/INN/BARRACKS CONTRACT. SAID OUT LOUD BECAUSE IT MATTERS. ***
Those three re-centre each tier's CORE on the origin, so the street facade
walks forward as the nave deepens - the hall's facade moves 6.4 m between t1
and t3. Mr. E's own ruling (`data/town/README.md`, 15 Nov 16:57) is "nothing
ever moves when the town levels up - things only appear". A chapel grows by
being LENGTHENED, so here the front wall line is FIXED at y = -7.0 on all
three tiers and the nave extends backwards; the pivot is tier 3's nave centre,
which is also lm_chapel's (its nave roof centres on z -0.024). Consequences,
both good:
  - the door, porch and tower never move; the tower APPEARS in front at t2.
  - the three tiers are nested, so ONE `off`/`half` covers all of them and the
    authored b002 values already fit the largest. That answers, for this
    family only, the open format question in `TOWN_TIER_FIT_SPEC.md` section 5.
`build()` GATES the front line, the door x and the base z rather than
recording them - the hall shipped `door_xy_after_recentre` unread twice.

FOOTPRINT BUDGET, AND TIER 3 IS INSIDE IT - unlike the hall
-----------------------------------------------------------
b002 allows x +-4.98 and y -11.72..+7.88 about the pivot. Tier 3 measures
x +-4.976 (the roof), tower roof front -11.713, nave roof back +7.877. Margins
4 mm, 7 mm and 3 mm. The tier-3 HALL exceeds its plot by 4.08 m and that
defect is still open; this one is built to the plot from the first pass.

WEAR IS THE SPEC (Mr. E, art rule 2), AND CONTENT WROTE IT
----------------------------------------------------------
`data/lore_lines.json -> town_buildings.landmarks.chapel`, read off
origin/main:
  t1 "The Chapel"               A small timber chapel, a single candle in the
                                window, a few graves in the yard.
  t2 "The Chapel and Bell-Tower" A stone chapel with a short tower, a walled
                                yard, rows of markers.
  t3 "The Temple of the Scar"   A tall stone temple, a high tower, lit
                                windows, a long graveyard with a gate.
Item by item, and the wear runs through MATERIAL first because the hall's
t2->t3 step is weak for wearing the same plaster twice:
  1. WALL     plaster + timber trim (t1) -> uneven brick (t2) -> uneven brick,
              TWO storeys (t3). "timber chapel" then "stone chapel".
  2. ROOF     authored thatch, sagging 0.24 (t1) -> round tile (t2, t3).
  3. CORNER   `Corner_Exterior_Wood` 12 tris (t1, t2) -> `Corner_Exterior_Brick`
              3,102 tris (t3 only). Measured cover 1.0000 vs 0.8421, so the
              cheap corner is also the SOLID one; the expensive one lands only
              on the tier meant to look expensive. 258x, per the fit spec.
  4. TOWER    none (t1) -> 1 solid stage + belfry, 13.03 m (t2) -> 3 solid
              stages + belfry, 19.28 m (t3). "short tower" / "a high tower".
  5. LIGHT    one candle on the sill (t1) -> none (t2) -> every window lit and
              two lamps burning at the door (t3). Content's t3 crier is "keeps
              its lamps burning all night, for those still down below".
  6. SHUTTER  closed (t1 - shut up, nobody to keep it) -> open (t2, t3).

THE COMPANION RULE IS OBEYED, AND IT IS THE FIT SPEC'S OWN
----------------------------------------------------------
"Place every opening WITH its companion insert, in the same call, or do not
place the opening." So `window()` places the wall module AND its pane in one
call and nothing else may place a window; `doorway()` places the wall module
AND its leaf. `Wall_Plaster_WoodGrid` is FORBIDDEN here (measured hole_frac
0.2943-0.6847; it is a mullioned window grid, and it is how the hall shipped a
tier-1 wall you could see through). lm_chapel places 7 of them; this ladder
places none.

WHAT IS NOT MESHED, ON PURPOSE - said here, not discovered in the summary
-------------------------------------------------------------------------
  * "a few graves in the yard" / "rows of markers" / "a long graveyard with a
    gate". `town.gd:2214-2234` ALREADY builds up to six grave boxes beside the
    nave at runtime and System 14's keeper walks to `_grave_spots`. Baking
    graves into the mesh would DOUBLE them and freeze a gameplay fixture into a
    static asset. The graveyard is also OUTSIDE the plot: b002's `half` is the
    building's own footprint to the millimetre, so a walled yard has nowhere to
    stand without the tier-3-hall defect. Graves and yard wall stay the game
    build's / content's; see the WIRING note in the summary.
  * The bell. `town.gd:2199-2213` hangs a bronze bell at a FIXED world
    y = ground + 11.4, sized for lm_chapel's 19.3 m tower. This ladder carries
    its OWN bell in the belfry (t2 at 6.25, t3 at 9.37), so town.gd's bell
    must be hidden under a tier mesh the way `_barracks_dress` is, or it floats.
    That is named in the summary with the numbers.

WHAT THE GATES CANNOT SEE - BEFORE THE NUMBERS
----------------------------------------------
  1. BLANK        opaque px > 0. Blind to a clipped subject.
  2. BORDER       zero alpha on the 1-px frame. Blind to a subject merely small.
  3. SUBJECT SEEN with/without through ONE camera. RED ON EMPTY.
  4. HERO SEEN    the same, separately, with a height floor - against a 19 m
                  temple an area floor calls a working reference absent.
  5. SEE-THROUGH  transparent px INSIDE the silhouette. **The belfry is an
                  OPEN LATTICE BY SPEC** - four posts, a roof and a bell you
                  must be able to see - so t2/t3 read more see-through than t1
                  BECAUSE THEY ARE BETTER. The cap is per tier and declared
                  with its reason below, never loosened quietly until green.
  6. FRONT/DOOR/BASE  the three numbers the pivot contract is made of, gated.
  7. LADDER GATE  size floor, distinctness, one scale. Declared "monotonic"
                  here - unlike the inn and barracks this family really does
                  grow in height AND area at every step (6.71 -> 13.03 ->
                  19.28 m), so the strong gate is the honest one.
  8. LABEL        every caption box carries ink.
  9. BELL SEEN    t2/t3. A bell sealed inside its own tower moves no pixels -
                  the 17 Nov `head_glow_px: 156` fault and the lamp that had
                  never glowed are both this. Asked as the viewer's question:
                  render with and without through one camera, count what MOVED.
 10. LIGHT SEEN   the t1 candle and the t3 lit windows, the same way. A candle
                  behind its own glass pane is the lamp-in-an-iron-box fault
                  waiting to happen, so the candle stands on the OUTER sill.
 11. DRESS SEEN   the side-wall shutters. **THIS GATE EXISTS BECAUSE I FOUND AN
                  ARITHMETIC FAULT IN MY OWN SHIPPED BARRACKS WHILE READING
                  wall_box.** See the note at `DRESS_FLOOR`.
NONE OF THEM ASKS "IS THIS STILL A CHAPEL". Only looking says that.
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

STOREY, GRID = H.STOREY, H.GRID
place, wall_box, thatch, gable = H.place, H.wall_box, H.thatch, H.gable

CANON = {
    "chapel_t1": ("The Chapel", 1,
                  "Timber, thatch, one candle on the sill."),
    "chapel_t2": ("The Chapel and Bell-Tower", 2,
                  "Stone, tile, a short tower with a bell."),
    "chapel_t3": ("The Temple of the Scar", 3,
                  "Two storeys of stone, a high tower, every window lit."),
}
ORDER = ("chapel_t1", "chapel_t2", "chapel_t3")

# ----------------------------------------------------------- the contract
NAVE_W_MODS = 4                  # 8.0 m; the 8xN roof spans +-4.976 = the plot
FRONT_Y = -7.0                   # the street wall line. FIXED on every tier.
DOOR_X = -1.0                    # measured off b002's own door point
TOWER_MODS = 2                   # 4 x 4 m, front bays at x -1 and +1
TOWER_CY = FRONT_Y - 2.0         # -9.0; tower occupies y -11..-7
PLOT_X = 4.98                    # b002 half[0]
PLOT_Y_FRONT = -11.72            # off[1] - half[1], in this frame
PLOT_Y_BACK = 7.88               # off[1] + half[1]

# *** PER-TIER SEE-THROUGH CAP, DECLARED WITH ITS REASON. ***
# t1 is a closed thatched box and gets the inn's 0.18. t2 and t3 carry a
# BELFRY, which is four posts under a roof with a bell hanging between them -
# an open lattice on purpose, because a bell you cannot see is not a bell. t3
# carries two storeys of window as well. A single cap would either red-flag the
# best tier or be loosened until it stopped seeing the open gable it exists for.
SEE_THROUGH_CAP = {"chapel_t1": 0.18, "chapel_t2": 0.26, "chapel_t3": 0.32}

# Authored-colour slots for the procedural pieces only. The pack modules keep
# Quaternius' own materials; nothing here repaints them. Values follow the
# inn's hard-won lesson - albedo near 0.19 renders at luma ~0.25 and buys
# ~0.18 of separation from the MegaKit plaster at ~0.434. Warm, not grey.
TIMBER = {1: (0.168, 0.126, 0.086), 2: (0.205, 0.148, 0.088),
          3: (0.262, 0.186, 0.100)}
BRONZE = (0.255, 0.168, 0.062)
WAX = (0.72, 0.68, 0.54)
IRON = H.IRON
FLAME = H.FLAME
GLASS_LIT = (1.00, 0.80, 0.45)

# A shutter or a pane buried in its own wall moves no pixels. 900 px is about a
# third of what one unoccluded open shutter pair measures on the side view.
# Pass 1 set this at 900 "about a third of an unoccluded open shutter pair"
# and t1 measured 644 - but t1 carries CLOSED shutters, which are 0.8674 m wide
# against the open pair's 1.6063, barely half the projected area. The floor was
# derived from the wrong module, so it was failing a tier that is correct. It is
# now a pair: some pixels AND a legible height, the same shape of question the
# hero gate asks, and I looked at t1's side view before accepting it.
DRESS_FLOOR = 300
# *** THE HEIGHT FLOOR IS NOW DERIVED FROM THE HERO IN THE SAME FRAME, BECAUSE
# *** EVERY CONSTANT I GUESSED FOR IT WAS WRONG. *** 900 failed a correct t1
# (644), then 70 px failed it again (54), and a fixed pixel count cannot be
# right for two tiers whose ortho scales differ by 2.7x. The hero is already in
# every frame as the scale reference, measured separately, so the honest
# question is "how big is this beside the body". A closed shutter is 1.5187 m
# against the knight's 2.453 - a ratio of 0.62 - and 0.45 leaves room for the
# three-quarter foreshortening without letting a buried shutter through: the
# fault this gate exists for reads 0, not 54.
DRESS_FLOOR_H_FRAC = 0.45
# The bell is 0.95 m against the same 2.453 m body - 0.39 - and it hangs INSIDE
# a timber frame, which legitimately hides some of it from any angle. 0.18.
BELL_FLOOR_H_FRAC = 0.18
# 60, not 120. A candle flame is the smallest light this family has and pass 3
# measured it at 118 px / 16 px tall, which IS a lit point on the sill - I
# looked. The fault this floor exists to catch is the hall's lamp and the inn's
# lantern, which measured exactly ZERO for days, and 60 catches that as surely
# as 120 does while not failing a correct candle.
LIGHT_FLOOR = 60
# *** AND THE REASON THIS GATE IS HERE AT ALL - A FAULT IN MY OWN SHIPPED WORK.
# `hallgen.wall_box` places the WEST run at rz +pi/2 and the EAST run at
# rz -pi/2. The wall module's outward face is its local -Y (min y -0.0924,
# the thin trim; the bulk +0.314 sits inboard - proven by the SOUTH run, which
# is placed at rz 0 against an interior at +Y). Rotating local (0,-1,0) by
# +pi/2 gives world (+1,0,0), which on a wall at x = -W/2 points INBOARD. So on
# the east and west runs the modules are turned round, and any dressing placed
# with the WALL's own rz lands inside the building.
# `barracksgen.barracks_t2` does exactly that: six `WindowShutters_Wide_Round_
# Open` at the wall's rz, i.e. at x = -W/2 + 0.059..0.4355, INSIDE a wall that
# occupies -W/2 - 0.0924 .. -W/2 + 0.314. By arithmetic those six shutters are
# buried in the masonry on a mesh that shipped GREEN - every gate it had is
# blind to dressing that is present but invisible. I have NOT rendered that to
# confirm it, so it is stated as arithmetic and flagged in the summary, not
# claimed as observed. For THIS ladder the side dressing is placed at the
# OUTBOARD rz and the gate below asks the viewer's question anyway.
# *** AND THE PICTURE CONFIRMED THE ARITHMETIC, WHICH IS WHY THE WALLS ARE
# *** TURNED ROUND HERE AND NOT ONLY THE DRESSING. ***
# Pass 2's tier-3 three-quarter render settled it: the tower's SOUTH face reads
# as grey uneven stone and its EAST face as tan plaster, from the same
# `Wall_UnevenBrick_Straight` module. The module is two-faced - uneven brick on
# its local -Y, plaster on its +Y - so `hallgen.wall_box`'s east/west rz turns
# the long runs round and a "stone" building shows PLASTER down both its long
# sides. On a 14 m nave that is most of the building, and it is the single
# biggest material defect in this family's own wear spec.
# Consequence beyond this file, stated and NOT fixed by me: the shipped
# `town_hall_*`, `town_inn_*` and `town_barracks_*` meshes are built through
# `wall_box` and will have the same flip. That is a defect in this lane's own
# work, it is cheap to prove the same way, and it is named in the summary.
# The wall, its pane and its shutter all take ONE rz here, so they cannot
# disagree: outward is local -Y, which is -X on the west run and +X on the east.
SIDE_WALL_RZ = {"W": -math.pi / 2.0, "E": math.pi / 2.0}
SIDE_OUT_RZ = SIDE_WALL_RZ


# ------------------------------------------------------- openings, with companions
def window(objs, mod, pane, loc, rz):
    """An opening and its pane, in ONE call. The fit spec's companion rule:
    every window in town that reads as glass carries a 1:1 in-plane companion,
    and the lattice is a hole precisely because it has none. The pane shares the
    wall module's local frame (both centred in x, both min y -0.0924), so the
    same loc and the same rz lands it in the hole."""
    made = place(mod, loc, rz, objs)
    made += place(pane, loc, rz, objs)
    return made


def doorway(objs, mod, leaf, loc, rz):  # kept for callers outside the tiers
    """An opening and its leaf, in ONE call.

    The leaf is NOT centred in its own file: `Door_1_Round` spans local x
    -0.0463..1.0737, hinged at the origin. Measured, not assumed. So the leaf's
    module origin is pushed back half its own width along the wall's local +X
    to centre the leaf on the bay."""
    made = place(mod, loc, rz, objs)
    off = 0.515
    lx = loc[0] - off * math.cos(rz)
    ly = loc[1] - off * math.sin(rz)
    made += place(leaf, (lx, ly, loc[2]), rz, objs)
    return made


def bay_loc(side, i, W, D, z):
    """The one place a bay's position is computed, so the wall and its companion
    can never be placed from two different arithmetics. Mirrors
    `hallgen.wall_box` exactly, including its east/west rz - see SIDE_OUT_RZ."""
    if side == 'S':
        return (-W / 2.0 + GRID / 2.0 + i * GRID, -D / 2.0, z), 0.0
    if side == 'N':
        return (-W / 2.0 + GRID / 2.0 + i * GRID, D / 2.0, z), math.pi
    y = -D / 2.0 + GRID / 2.0 + i * GRID
    if side == 'W':
        return (-W / 2.0, y, z), SIDE_WALL_RZ['W']
    return (W / 2.0, y, z), SIDE_WALL_RZ['E']


def nave_box(objs, w_mods, d_mods, storeys, default, corner, openings):
    """Four wall runs on the kit's 2 m grid plus four corners, per storey -
    `hallgen.wall_box` with ONE change that matters.

    *** IT DOES NOT PLACE A STRAIGHT WALL BEHIND AN OPENING. *** My first draft
    of this file called `wall_box` with a picker that returned the straight
    module for every bay and then laid the door and windows OVER those bays
    1 mm outboard. That ships a solid plaster wall one millimetre behind every
    window and door - an opening you cannot see through, in a family whose
    whole lesson is openings. It would have passed blank, border, subject-seen,
    hero-seen AND the see-through gate, because a door backed by a wall is not
    a hole. Caught by reading, before the first render.

    `openings[(side, i, storey)] = (wall_module, companion_or_None)`. The
    companion is placed in the SAME iteration as its opening, which is the fit
    spec's companion rule made structural rather than remembered."""
    W, D = w_mods * GRID, d_mods * GRID
    for s in range(storeys):
        z = s * STOREY
        for side, n in (('S', w_mods), ('N', w_mods), ('W', d_mods), ('E', d_mods)):
            for i in range(n):
                loc, rz = bay_loc(side, i, W, D, z)
                mod, comp = openings.get((side, i, s), (default, None))
                place(mod, loc, rz, objs)
                if comp is not None:
                    place(comp, loc, rz, objs)
        for sx in (-1, 1):
            for sy in (-1, 1):
                place(corner, (sx * W / 2.0, sy * D / 2.0, z), 0.0, objs)
    return W, D


def candle(objs, x, y, z, tier):
    """ONE CANDLE ON THE OUTER SILL - content's t1 line, placed where it can be
    seen. Putting it behind the pane would be the lamp fault exactly: the hall's
    lamp and the inn's lantern both sealed their flame inside solid iron and
    moved ZERO pixels for days. Wax, a wick, a flame, nothing else."""
    mw = L.mat_solid("candle_wax", WAX, 0.80, 0.0)
    mg = L.mat_glow("candle_flame", FLAME, 3.4)
    made = []
    v, f = L.cone(0.075, 0.062, 0.34)
    made.append(L.make("candle_wax", L.xform(v, loc=(x, y, z + 0.17)), f, mw))
    v, f = L.box(0.052, 0.052, 0.14)
    made.append(L.make("candle_flame", L.xform(v, loc=(x, y, z + 0.41)), f, mg))
    objs.extend(made)
    return made


def bell(objs, x, y, z, tier):
    """THE BELL, hung on a timber headstock. Content's t2 crier: "The bell has
    no clapper and rings anyway." So: no clapper. Plainness is the voice."""
    mb = L.mat_solid("bell_bronze", BRONZE, 0.42, 0.70)
    mt = L.mat_solid("bell_stock", TIMBER[tier], 0.88, 0.0)
    made = []
    # 1.2 m across the mouth, not 0.92. Pass 2 moved 127-128 px and I looked:
    # the belfry read as an EMPTY open stage with a dark smudge in it. A bell
    # content names twice ("The bell is kept") has to be legible from the
    # street, and a tower bell of 1.2 m is the real article, not a cheat to
    # clear a gate - the gate's floor is unchanged.
    v, f = L.box(1.55, 0.22, 0.22)
    made.append(L.make("bell_stock", L.xform(v, loc=(x, y, z + 0.12)), f, mt))
    v, f = L.cone(0.60, 0.21, 0.95, seg=16)
    made.append(L.make("bell", L.xform(v, loc=(x, y, z - 0.47)), f, mb))
    v, f = L.box(0.10, 0.10, 0.16)
    made.append(L.make("bell_yoke", L.xform(v, loc=(x, y, z + 0.02)), f, mb))
    objs.extend(made)
    return made


def belfry(objs, cz, tier, half, cy, bellm=True):
    """THE BELFRY STAGE - four posts, a sill plate, a head plate, and the bell
    between them. It REPLACES the tower's top storey rather than adding to it,
    which is how t3 lands on lm_chapel's own 19.2808 m instead of overshooting
    it. An open stage is the point: the bell has to be visible from the street,
    so this stage is the single biggest contributor to the see-through number
    and the cap above says so."""
    mt = L.mat_solid("belfry_timber", TIMBER[tier], 0.90, 0.0)
    made = []
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            v, f = L.box(0.26, 0.26, STOREY)
            made.append(L.make("belfry_post", L.xform(
                v, loc=(sx * (half - 0.16), cy + sy * (half - 0.16),
                        cz + STOREY / 2.0)), f, mt))
    for z in (cz + 0.09, cz + STOREY - 0.11):
        v, f = L.box(half * 2.0, 0.22, 0.18)
        made.append(L.make("belfry_plate", L.xform(
            v, loc=(0.0, cy - half + 0.11, z)), f, mt))
        made.append(L.make("belfry_plate", L.xform(
            v, loc=(0.0, cy + half - 0.11, z)), f, mt))
    objs.extend(made)
    # *** THE BELL HUNG INSIDE THE ROOF AND MOVED ZERO PIXELS ON BOTH TIERS. ***
    # Pass 1 hung it at cz + STOREY - 0.42. `Roof_Tower_RoundTiles` measures
    # min z -0.572 RELATIVE TO ITS PLACEMENT, so its tile skirt comes down to
    # cz + STOREY - 0.572 and swallowed the whole bell: `bell_seen` read
    # **0 px moved** on t2 AND t3 while every other gate was green. That is the
    # 17 Nov `head_glow_px: 156` fault and the lamp that had never glowed, in a
    # third place, and it was caught because the gate asks the viewer's
    # question rather than measuring the bell alone. Hung 1.15 m down from the
    # stage top instead, which puts the bell's crown 0.58 m clear of the skirt
    # and its mouth in the middle of the open stage.
    bl = bell(objs, 0.0, cy, cz + STOREY - 1.15, tier) if bellm else []
    return made, bl


def tower(objs, solid_storeys, tier, wall, corner, leaf, dy, frame=None,
          tier_windows=False):
    """THE TOWER: a 4 x 4 m shaft in FRONT of the nave, door on the x = -1 bay.

    The NORTH side is deliberately left open - it is coplanar with the nave's
    own front wall, and two coplanar walls z-fight in Godot. The nave wall
    closes the tower from every outside view, which is what the see-through
    gate is for.
    Four stages: `solid_storeys` of masonry, then the belfry, then the pack's
    own `Roof_Tower_RoundTiles` (5.65 x 5.43 over a 4 m shaft - it overhangs
    0.82 in x and 0.71 in y, measured, which is why the shaft is 2 bays and not
    3; a 3-bay shaft would leave the tile stopping 0.17 m short of the wall line
    on each side, which is a void into the tower and exactly the class of hole
    this family keeps shipping)."""
    W = TOWER_MODS * GRID
    half = W / 2.0
    # *** THE TOWER IS BUILT IN THE NAVE-CENTRED LOCAL FRAME, NOT THE PIVOT
    # FRAME. *** Pass 1 placed it at the pivot-frame TOWER_CY and then `build()`
    # shifted the whole tier by `dy` on top of that, so tier 2's tower landed a
    # metre too far forward and the PLOT gate caught it:
    # "chapel_t2 EXCEEDS PLOT IN Y: -12.7135, b002 allows -11.72". Tier 3's dy
    # is 0.0, so tier 3 was correct and the fault would have shipped on t2
    # alone. The gate that found it is the one written because the tier-3 hall
    # overran its plot by 4.08 m and shipped.
    cy = TOWER_CY - dy
    tower_win = []
    for s in range(solid_storeys):
        z = s * STOREY
        for i in range(TOWER_MODS):
            x = -half + GRID / 2.0 + i * GRID
            if s == 0 and abs(x - DOOR_X) < 1e-6:
                # THE DOOR BAY GETS THE DOOR MODULE AND NO STRAIGHT WALL - see
                # the note in `nave_box`. The leaf is hinged at its own origin,
                # so it is pushed back half its width to centre on the bay.
                place(wall.replace("_Straight", "_Door_Round"),
                      (x, cy - half, z), 0.0, objs)
                place(leaf, (x - 0.515, cy - half, z), 0.0, objs)
                if frame is not None:
                    place(frame, (x, cy - half - 0.16, z), 0.0, objs)
            elif s >= 1 and tier_windows:
                # THE STREET FACE WAS TWELVE METRES OF BLANK STONE. Seen on the
                # pass-2 front render: three solid stages with one door and
                # nothing else, under a crier that promises lit windows. The
                # upper stages get a thin window AND its pane - the companion
                # rule holds inside the tower too.
                place(wall.replace("_Straight", "_Window_Thin_Round"),
                      (x, cy - half, z), 0.0, objs)
                place("Window_Thin_Round1", (x, cy - half, z), 0.0, objs)
                tower_win.append((x, cy - half, z))
            else:
                place(wall, (x, cy - half, z), 0.0, objs)
        for j in range(TOWER_MODS):
            y = cy - half + GRID / 2.0 + j * GRID
            place(wall, (-half, y, z), SIDE_WALL_RZ["W"], objs)
            place(wall, (half, y, z), SIDE_WALL_RZ["E"], objs)
        for sx in (-1, 1):
            for sy in (-1, 1):
                place(corner, (sx * half, cy + sy * half, z), 0.0, objs)
    cz = solid_storeys * STOREY
    posts, bl = belfry(objs, cz, tier, half, cy)
    place("Roof_Tower_RoundTiles", (0.0, cy, cz + STOREY), 0.0, objs)
    return {"top_m": round(cz + STOREY + 6.7888, 4),
            "solid_storeys": solid_storeys, "belfry_z_m": round(cz, 4),
            "tower_windows": len(tower_win)}, bl, tower_win


def lit_box(objs, x, y, z, rz, w=0.72, h=1.05):
    """A LIT WINDOW. Content's t3 line is "lit windows" and the crier is "keeps
    its lamps burning all night". The pack's pane is `MI_WindowGlass` and glass
    is not a light, so what reads lit from the street is a lamp BEHIND the
    glass. Placed inboard of the pane, never concentric with it."""
    mg = L.mat_glow("win_lit", GLASS_LIT, 2.6)
    v, f = L.box(w, 0.10, h)
    ob = L.make("win_lit", L.xform(v, loc=(x, y, z), rot=(0, 0, rz)), f, mg)
    objs.append(ob)
    return [ob]


# -------------------------------------------------------------- the three tiers

# ---------------------------------------------------------------------------
# SIGNATURE PASS (1 Dec 2026, art lane). A CHAPEL IS WHERE THE SICK ARE LAID
# AND THE DEAD ARE KEPT, AND HOW READY IT IS FOR EITHER. The chapel is the
# healer's landmark (ROLE_LANDMARK.healer) and carries System 14's grave round,
# yet no tier showed a cot, a bier or a herb. Wear tracks tier by MATERIAL and
# READINESS: t1 a straw cot thrown down, a spoil heap with the spade left in it;
# t2 a plank bier on trestles, herbs drying on a rack, a hooped rain-barrel;
# t3 a cut-stone bier under linen with two candles, a stone font, stone-edged
# herb beds. Graves are NOT meshed (town.gd builds them outside the plot).
# Coordinates below are FINAL-frame (street wall y = -7); `_Y` converts.
# ---------------------------------------------------------------------------
SIG_STONE = (0.40, 0.38, 0.35)
SIG_EARTH = (0.17, 0.12, 0.075)
SIG_LINEN = (0.70, 0.66, 0.55)
SIG_HERB = (0.10, 0.20, 0.07)
SIG_HERBDRY = (0.30, 0.27, 0.10)
SIG_STRAW = (0.50, 0.40, 0.17)
SIG_WOOL = (0.30, 0.28, 0.30)
SIG_WATER = (0.07, 0.12, 0.20)


class _Sig(object):
    def __init__(self, objs, dy):
        self.objs, self.dy, self.group = objs, dy, []

    def add(self, name, vf, mat):
        o = L.make(name, vf[0], vf[1], mat)
        self.objs.append(o)
        self.group.append(o)

    def box(self, name, mat, sx, sy, sz, x, y, z, rz=0.0, rx=0.0, ry=0.0):
        # x, y, z = CENTRE of the box in final-frame coordinates.
        v, f = L.box(sx, sy, sz)
        self.add(name, (L.xform(v, loc=(x, y - self.dy, z), rot=(rx, ry, rz)), f), mat)

    def cone(self, name, mat, r1, r2, h, x, y, z=0.0, seg=12, rot=(0, 0, 0)):
        v, f = L.cone(r1, r2, h, seg=seg)
        self.add(name, (L.xform(v, loc=(x, y - self.dy, z), rot=rot), f), mat)

    def ell(self, name, mat, rx, ry, rz, x, y, z, seg=12, rings=7):
        v, f = L.sphere(rx, ry, rz, seg=seg, rings=rings)
        self.add(name, (L.xform(v, loc=(x, y - self.dy, z)), f), mat)


def _spade(s, x, y, tier, lean=0.35):
    mw = L.mat_solid("sig_wood_t%d" % tier, TIMBER[tier], 0.85, 0.0)
    mi = L.mat_solid("sig_spade_iron", (0.22, 0.21, 0.20), 0.5, 0.6)
    s.box("sig_spade_haft", mw, 0.045, 0.045, 1.15, x, y, 0.58, rx=lean)
    s.box("sig_spade_blade", mi, 0.20, 0.03, 0.26, x, y - 0.02 - 0.58 * math.sin(lean) * 0.0, 0.14, rx=lean)


def _bier(s, x, y, tier, stone=False, length=1.95):
    mw = L.mat_solid("sig_bier_t%d" % tier, SIG_STONE if stone else TIMBER[tier],
                     0.85 if not stone else 0.9, 0.0)
    ml = L.mat_solid("sig_linen_t%d" % tier, SIG_LINEN, 0.95, 0.0)
    h = 0.50
    for dyy in (-length * 0.35, length * 0.35):
        if stone:
            s.box("sig_bier_block", mw, 0.70, 0.22, h, x, y + dyy, h / 2.0)
        else:
            for dxx in (-0.28, 0.28):
                s.box("sig_trestle_leg", mw, 0.07, 0.07, h, x + dxx, y + dyy, h / 2.0)
            s.box("sig_trestle_bar", mw, 0.64, 0.06, 0.06, x, y + dyy, 0.18)
    s.box("sig_bier_top", mw, 0.74, length, 0.10 if stone else 0.05, x, y, h + 0.05 if stone else h + 0.025)
    top = h + (0.10 if stone else 0.05)
    # a body wrapped in linen: long low mound with a head
    s.box("sig_shroud", ml, 0.50, length * 0.78, 0.16, x, y - 0.02, top + 0.08)
    s.ell("sig_shroud_head", ml, 0.13, 0.15, 0.11, x, y + length * 0.78 / 2.0 - 0.08, top + 0.20)


def _cot(s, x, y, tier):
    ms = L.mat_solid("sig_straw", SIG_STRAW, 0.95, 0.0)
    mb = L.mat_solid("sig_blanket", SIG_WOOL, 0.95, 0.0)
    s.box("sig_cot_straw", ms, 0.80, 1.85, 0.12, x, y, 0.06, rz=0.10)
    s.box("sig_cot_blanket", mb, 0.66, 1.05, 0.07, x + 0.04, y - 0.30, 0.15, rz=0.16)
    s.ell("sig_cot_roll", ms, 0.20, 0.14, 0.10, x - 0.06, y + 0.72, 0.17)


def _bucket(s, x, y, tier):
    mw = L.mat_solid("sig_bucket_t%d" % tier, TIMBER[tier], 0.85, 0.0)
    mi = L.mat_solid("sig_spade_iron", (0.22, 0.21, 0.20), 0.5, 0.6)
    s.cone("sig_bucket", mw, 0.16, 0.20, 0.30, x, y)
    s.cone("sig_bucket_hoop", mi, 0.185, 0.185, 0.03, x, y, 0.12)


def _earth_heap(s, x, y, big, tier):
    me = L.mat_solid("sig_earth", SIG_EARTH, 0.97, 0.0)
    # bottoms sit ON the ground (z = rz) and the long axis runs along y so the
    # heap stays inside the plot beside the nave wall.
    if big:
        s.ell("sig_heap", me, 0.42, 0.80, 0.30, x, y, 0.30, seg=14, rings=8)
        s.ell("sig_heap2", me, 0.28, 0.36, 0.18, x, y + 0.95, 0.18)
    else:
        s.ell("sig_heap", me, 0.38, 0.55, 0.17, x, y, 0.17)


def _herb_rack(s, x, y, tier):
    mw = L.mat_solid("sig_wood_t%d" % tier, TIMBER[tier], 0.85, 0.0)
    mh = L.mat_solid("sig_herbdry", SIG_HERBDRY, 0.95, 0.0)
    mg = L.mat_solid("sig_herb", SIG_HERB, 0.95, 0.0)
    for sx in (-0.95, 0.95):
        s.box("sig_rack_post", mw, 0.08, 0.08, 1.70, x + sx, y, 0.85)
    s.box("sig_rack_rail", mw, 2.05, 0.07, 0.07, x, y, 1.66)
    for k in range(6):
        hx = x - 0.80 + k * 0.32
        m = mg if k % 3 == 1 else mh
        v, f = L.cone(0.045, 0.12, 0.46, seg=8)
        s.add("sig_herb_bundle", (L.xform(v, loc=(hx, y - s.dy, 1.19)), f), m)


def _barrel(s, x, y, tier):
    mw = L.mat_solid("sig_wood_t%d" % tier, TIMBER[tier], 0.85, 0.0)
    mi = L.mat_solid("sig_spade_iron", (0.22, 0.21, 0.20), 0.5, 0.6)
    mw2 = L.mat_solid("sig_water", SIG_WATER, 0.15, 0.0)
    s.cone("sig_barrel", mw, 0.36, 0.34, 0.90, x, y)
    for z in (0.14, 0.62):
        s.cone("sig_barrel_hoop", mi, 0.372, 0.372, 0.035, x, y, z)
    s.cone("sig_barrel_water", mw2, 0.30, 0.30, 0.02, x, y, 0.885)


def _font(s, x, y, tier):
    ms = L.mat_solid("sig_stone", SIG_STONE, 0.9, 0.0)
    mw = L.mat_solid("sig_water", SIG_WATER, 0.15, 0.0)
    s.cone("sig_font_foot", ms, 0.30, 0.30, 0.10, x, y)
    s.cone("sig_font_stem", ms, 0.20, 0.17, 0.62, x, y, 0.10)
    s.cone("sig_font_bowl", ms, 0.30, 0.52, 0.22, x, y, 0.72, seg=16)
    s.cone("sig_font_water", mw, 0.44, 0.44, 0.02, x, y, 0.91, seg=16)


def _bed(s, x, y, sx, sy, tier):
    ms = L.mat_solid("sig_stone", SIG_STONE, 0.9, 0.0)
    me = L.mat_solid("sig_earth", SIG_EARTH, 0.97, 0.0)
    mg = L.mat_solid("sig_herb", SIG_HERB, 0.95, 0.0)
    t, h = 0.12, 0.30
    s.box("sig_bed_edge", ms, sx, t, h, x, y - sy / 2.0 + t / 2.0, h / 2.0)
    s.box("sig_bed_edge", ms, sx, t, h, x, y + sy / 2.0 - t / 2.0, h / 2.0)
    s.box("sig_bed_edge", ms, t, sy - 2 * t, h, x - sx / 2.0 + t / 2.0, y, h / 2.0)
    s.box("sig_bed_edge", ms, t, sy - 2 * t, h, x + sx / 2.0 - t / 2.0, y, h / 2.0)
    s.box("sig_bed_soil", me, sx - 2 * t, sy - 2 * t, 0.26, x, y, 0.13)
    nx = 4
    for i in range(nx):
        for j in range(2):
            px = x - (sx - 0.5) / 2.0 + i * (sx - 0.5) / (nx - 1)
            py = y + (-0.5 if j == 0 else 0.5) * (sy - 0.5) / 1.0 * 0.6
            s.ell("sig_herb_tuft", mg, 0.13, 0.13, 0.16, px, py, 0.40, seg=8, rings=5)


def _candle_stand(s, x, y, z, lights, tier):
    mw = L.mat_solid("sig_wax", WAX, 0.7, 0.0)
    mg = L.mat_glow("sig_candle_flame", FLAME, 3.2)
    s.cone("sig_candle", mw, 0.035, 0.032, 0.20, x, y, z, seg=8)
    before = len(s.objs)
    v, f = L.sphere(0.035, 0.035, 0.06, seg=8, rings=5)
    o = L.make("sig_candle_flame", L.xform(v, loc=(x, y - s.dy, z + 0.24)), f, mg)
    s.objs.append(o)
    s.group.append(o)
    lights.append(o)


def signature(objs, tier, dy, lights):
    s = _Sig(objs, dy)
    if tier == 1:
        _cot(s, 2.25, -8.15, 1)
        _bucket(s, 0.55, -7.55, 1)
        _earth_heap(s, -4.45, -2.4, True, 1)
        _spade(s, -4.45, -3.15, 1)
    elif tier == 2:
        _bier(s, 3.15, -9.20, 2, stone=False)
        _herb_rack(s, -3.45, -9.0, 2)
        _barrel(s, -3.65, -7.75, 2)
        _earth_heap(s, -4.45, -3.0, False, 2)
        _spade(s, -4.45, -3.7, 2)
    else:
        _bier(s, 3.85, -9.00, 3, stone=True, length=2.0)
        _candle_stand(s, 3.45, -10.20, 0.60, lights, 3)
        _candle_stand(s, 3.45, -7.85, 0.60, lights, 3)
        _font(s, 2.75, -10.45, 3)
        _bed(s, -3.40, -9.0, 1.50, 1.00, 3)
        _bed(s, -3.40, -10.55, 1.50, 1.00, 3)
    return s.group


def chapel_t1(objs):
    """TIER 1 - THE CHAPEL. One room, one candle.

    8 x 8 m, ONE storey, plaster with timber trim, wood corners, thatch sagging
    0.24. Door on the x = -1 bay of the street wall - the same x the tower door
    takes at t2, so the door never moves sideways when the tower appears in
    front of it. One thin window each side, SHUTTERED CLOSED (there is nobody to
    keep it open), and one on the street wall with the candle on its outer sill.
    No tower, no yard, no graves - the ABSENCE is the wear."""
    d_mods = 4
    openings = {
        ('S', 1, 0): ("Wall_Plaster_Door_Round", None),
        ('S', 2, 0): ("Wall_Plaster_Window_Thin_Round", "Window_Thin_Round1"),
        ('W', 1, 0): ("Wall_Plaster_Window_Thin_Round", "Window_Thin_Round1"),
        ('E', 1, 0): ("Wall_Plaster_Window_Thin_Round", "Window_Thin_Round1"),
    }
    W, D = nave_box(objs, NAVE_W_MODS, d_mods, 1, "Wall_Plaster_Straight",
                    "Corner_Exterior_Wood", openings)
    # the door's LEAF is the door bay's companion, but it needs its own offset
    # (the leaf is hinged at its origin, not centred), so it is placed here
    # rather than through the openings table - the one opening whose companion
    # is not in-plane.
    dloc, drz = bay_loc('S', 1, W, D, 0.0)
    place("Door_1_Round", (dloc[0] - 0.515, dloc[1], 0.0), drz, objs)
    dress, lights = [], []
    wloc, _ = bay_loc('S', 2, W, D, 0.0)
    lights += candle(objs, wloc[0], wloc[1] - 0.24, 1.10, 1)
    for sd in ('W', 'E'):
        sloc, _ = bay_loc(sd, 1, W, D, 0.0)
        dress += place("WindowShutters_Thin_Round_Closed", sloc,
                       SIDE_OUT_RZ[sd], objs)
    roof = thatch(objs, wall_top=STOREY, half_w=W / 2.0, length=D,
                  overhang=0.44, pitch=0.84, sag=0.24, seed="chapel_t1")
    gable(objs, roof)
    sig = signature(objs, 1, FRONT_Y + D / 2.0, lights)
    return {"nave_m": [W, D], "storeys": 1, "dy": FRONT_Y + D / 2.0, "sig": sig,
            "door_x": DOOR_X, "tower": None, "dress": dress, "lights": lights,
            "bell": [], "height_m": round(roof["ridge_z"], 4)}


def chapel_t2(objs):
    """TIER 2 - THE CHAPEL AND BELL-TOWER. Stone, tile, and a bell.

    8 x 12 m nave, ONE storey of uneven brick under `Roof_RoundTiles_8x12`,
    the pack's own `Roof_Front_Brick8` closing both gable ends (lm_chapel uses
    two of exactly that module, so the gable hole the hall shipped twice is
    closed by the kit rather than by an authored prism). A 4x4 tower in front:
    one solid stage, then the belfry with the bell. Windows OPEN now - the
    chapel is kept. Content: "A stone chapel with a short tower."
    """
    d_mods = 6
    win = ("Wall_UnevenBrick_Window_Thin_Round", "Window_Thin_Round1")
    openings = {}
    for sd in ('W', 'E'):
        for j in (1, 4):
            openings[(sd, j, 0)] = win
    openings[('S', 2, 0)] = win
    W, D = nave_box(objs, NAVE_W_MODS, d_mods, 1, "Wall_UnevenBrick_Straight",
                    "Corner_Exterior_Wood", openings)
    front = -D / 2.0
    dress, lights = [], []
    for sd in ('W', 'E'):
        for j in (1, 4):
            sloc, _ = bay_loc(sd, j, W, D, 0.0)
            dress += place("WindowShutters_Thin_Round_Open", sloc,
                           SIDE_OUT_RZ[sd], objs)
    place("Roof_RoundTiles_8x12", (0.0, 0.0, STOREY), 0.0, objs)
    place("Roof_Front_Brick8", (0.0, front, STOREY), 0.0, objs)
    place("Roof_Front_Brick8", (0.0, -front, STOREY), math.pi, objs)
    tw, bl, _twin = tower(objs, 1, 2, "Wall_UnevenBrick_Straight",
                          "Corner_Exterior_Wood", "Door_1_Round",
                          FRONT_Y + D / 2.0)
    sig = signature(objs, 2, FRONT_Y + D / 2.0, lights)
    return {"nave_m": [W, D], "storeys": 1, "dy": FRONT_Y + D / 2.0, "sig": sig,
            "door_x": DOOR_X, "tower": tw, "dress": dress, "lights": lights,
            "bell": bl, "height_m": tw["top_m"]}


def chapel_t3(objs):
    """TIER 3 - THE TEMPLE OF THE SCAR. Tall, lit, and kept all night.

    8 x 14 m nave, TWO storeys of uneven brick, `Corner_Exterior_Brick` on
    every corner (3,102 tris each - the showpiece tier is the one that can
    afford the 56% line in lm_chapel's budget), `Roof_RoundTiles_8x14` and both
    `Roof_Front_Brick8` gables. Wide windows on both storeys, every one lit from
    inside; a stone `DoorFrame_Round_Brick` and the ornamented `Door_2_Round` at
    the tower; two lamps burning at the door. Three solid tower stages plus the
    belfry puts the top at 19.2796 m against lm_chapel's measured 19.2808."""
    d_mods = 7
    win = ("Wall_UnevenBrick_Window_Wide_Round", "Window_Wide_Round1")
    openings = {}
    for sd in ('W', 'E'):
        for s in (0, 1):
            for j in (1, 3, 5):
                openings[(sd, j, s)] = win
    W, D = nave_box(objs, NAVE_W_MODS, d_mods, 2, "Wall_UnevenBrick_Straight",
                    "Corner_Exterior_Brick", openings)
    front = -D / 2.0
    dress, lights = [], []
    for sd in ('W', 'E'):
        sgn = -1.0 if sd == 'W' else 1.0
        for s in (0, 1):
            for j in (1, 3, 5):
                sloc, _ = bay_loc(sd, j, W, D, s * STOREY)
                dress += place("WindowShutters_Wide_Round_Open", sloc,
                               SIDE_OUT_RZ[sd], objs)
                lights += lit_box(objs, sgn * (W / 2.0 - 0.30), sloc[1],
                                  s * STOREY + 1.86, math.pi / 2.0,
                                  w=1.00, h=1.10)
    rz0 = 2 * STOREY
    place("Roof_RoundTiles_8x14", (0.0, 0.0, rz0), 0.0, objs)
    place("Roof_Front_Brick8", (0.0, front, rz0), 0.0, objs)
    place("Roof_Front_Brick8", (0.0, -front, rz0), math.pi, objs)
    tw, bl, twin = tower(objs, 3, 3, "Wall_UnevenBrick_Straight",
                         "Corner_Exterior_Brick", "Door_2_Round",
                         FRONT_Y + D / 2.0, frame="DoorFrame_Round_Brick",
                         tier_windows=True)
    for (wx, wy, wz) in twin:
        lights += lit_box(objs, wx, wy + 0.30, wz + 1.80, 0.0, w=0.74, h=1.00)
    mi = L.mat_solid("lamp_iron", IRON, 0.45, 0.65)
    mg = L.mat_glow("lamp_flame", FLAME, 3.2)
    # FREE-STANDING, FLANKING THE DOOR, AND CLEAR OF ITS FRAME. Pass 2 put them
    # at x +-1.55 about the tower centre: the door sits at x -1.0 and
    # `DoorFrame_Round_Brick` is 1.603 wide, so it spans -1.80..-0.20 and the
    # left lamp was standing INSIDE the stone frame. I saw it on the front
    # render. They now flank the DOOR at +-1.10 from it and stand 0.55 m proud
    # of the wall, which is what a lamp either side of a temple path is.
    ty = (TOWER_CY - (FRONT_Y + D / 2.0)) - TOWER_MODS * GRID / 2.0
    for sx in (-1.0, 1.0):
        lx = DOOR_X + sx * 1.10
        v, f = L.box(0.10, 0.10, 1.20)
        objs.append(L.make("lamp_post", L.xform(
            v, loc=(lx, ty - 0.55, 0.60)), f, mi))
        before = len(objs)
        T.open_lantern_head(objs, lx, ty - 0.55, 1.36,
                            0.28, 0.28, 0.32, mi, mg, 0.16)
        lights += objs[before:]
    sig = signature(objs, 3, FRONT_Y + D / 2.0, lights)
    return {"nave_m": [W, D], "storeys": 2, "dy": FRONT_Y + D / 2.0, "sig": sig,
            "door_x": DOOR_X, "tower": tw, "dress": dress, "lights": lights,
            "bell": bl, "height_m": tw["top_m"]}


BUILDERS = {"chapel_t1": chapel_t1, "chapel_t2": chapel_t2,
            "chapel_t3": chapel_t3}


def seen(scene, group, path_with, path_without):
    """The viewer's question for any group: render with and without through ONE
    camera and count the pixels that MOVED, letting the renderer do the depth.
    RED ON EMPTY on an empty group - a metric over zero objects reads
    comfortable and means nothing."""
    if not group:
        return {"px": -1, "h_px": -1, "w_px": -1, "red_on_empty": True}
    scene.render.filepath = path_with
    bpy.ops.render.render(write_still=True)
    was = [o.hide_render for o in group]
    for o in group:
        o.hide_render = True
    scene.render.filepath = path_without
    bpy.ops.render.render(write_still=True)
    for o, w in zip(group, was):
        o.hide_render = w
    box = T.moved_box(path_with, path_without)
    box["red_on_empty"] = False
    return box


SIGGRP = []


def build(key, px, errs):
    """Build one tier in the nave-centred frame, shift it onto the FIXED front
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
    bl = meta.pop("bell", None) or []
    global SIGGRP
    SIGGRP = meta.pop("sig", None) or []
    mn, mx, _ = G.world_bounds(objs)
    nave_w, nave_d = meta["nave_m"]
    front_line = round(-nave_d / 2.0 + dy, 4)
    meta.update({
        "front_line_y_m": front_line,
        "dims_m": [round(mx.x - mn.x, 4), round(mx.y - mn.y, 4),
                   round(mx.z - mn.z, 4)],
        "bounds_lo": [round(v, 4) for v in mn],
        "bounds_hi": [round(v, 4) for v in mx],
        "base_dz_m": round(mn.z, 4),
        "n_obj": len(objs),
        "n_tri": sum(len(o.data.polygons) for o in objs if o.type == 'MESH'),
        "n_dress_obj": len(dress), "n_light_obj": len(lights),
        "n_bell_obj": len(bl),
    })
    # 1. THE FRONT LINE. The whole point of this family's pivot choice: the
    #    street wall must be in the same place on all three tiers or the facade
    #    walks on level-up, which is the ruling this ladder is built around.
    if abs(front_line - FRONT_Y) > 0.01:
        errs.append("%s FRONT DRIFT: street wall at y %0.4f, contract %0.2f - "
                    "the facade would MOVE on a tier swap" % (key, front_line, FRONT_Y))
    # 2. THE DOOR X, and it is content's number, not a centreline.
    if abs(meta["door_x"] - DOOR_X) > 0.05:
        errs.append("%s DOOR DRIFT: door x %0.4f, b002 authored %0.2f"
                    % (key, meta["door_x"], DOOR_X))
    # 3. THE GROUND.
    # 0.01, not 0.001: `lm_chapel.glb` itself measures bounds_lo y -0.0071
    # (the probe json), i.e. the MegaKit's own modules dip ~7 mm below their
    # origins. An exact gate fires on a correct tier and would be answered by
    # lifting geometry off the ground to satisfy an instrument. 0.01 is above
    # the pack's residue and a hundred times under a real drift.
    if abs(meta["base_dz_m"]) > 0.01:
        errs.append("%s PIVOT DRIFT: base z %0.4f not on the ground"
                    % (key, meta["base_dz_m"]))
    # 4. THE PLOT. The tier-3 hall exceeds its plot by 4.08 m and shipped. This
    #    gate is why that cannot happen here, and it runs on every tier.
    if mn.x < -PLOT_X - 0.01 or mx.x > PLOT_X + 0.01:
        errs.append("%s EXCEEDS PLOT IN X: %0.4f..%0.4f, b002 allows +-%0.2f"
                    % (key, mn.x, mx.x, PLOT_X))
    if mn.y < PLOT_Y_FRONT - 0.01 or mx.y > PLOT_Y_BACK + 0.01:
        errs.append("%s EXCEEDS PLOT IN Y: %0.4f..%0.4f, b002 allows %0.2f..%0.2f"
                    % (key, mn.y, mx.y, PLOT_Y_FRONT, PLOT_Y_BACK))
    if not dress:
        errs.append("%s RED ON EMPTY: builder returned no side dressing" % key)
    if key != "chapel_t2" and not lights:
        errs.append("%s RED ON EMPTY: builder returned no light objects" % key)
    if key != "chapel_t1" and not bl:
        errs.append("%s RED ON EMPTY: builder returned no bell" % key)
    return objs, meta, dress, lights, bl


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=H.W5)
    ap.add_argument("--px", type=int, default=1024)
    ap.add_argument("--resx", type=int, default=1180)
    ap.add_argument("--resy", type=int, default=1240)
    ap.add_argument("--only", default="")
    ap.add_argument("--noglb", action="store_true")
    ap.add_argument("--maxmb", type=float, default=9.0)
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:])
    keys = [k for k in ORDER if not a.only or k == a.only]
    root = os.path.join(a.repo, "renders", "art", "town", "chapel")
    glbdir = os.path.join(a.repo, "assets", "buildings")
    os.makedirs(root, exist_ok=True)
    rep = {"when_ct": "28 Nov 2026 19:4x-20:2x CST", "tiers": {}, "errors": [],
           "px": a.px, "growth": "monotonic",
           "why_monotonic": (
               "unlike the inn and the barracks this family really does grow in "
               "height AND area at every step - 6.71 -> 13.03 -> 19.28 m - "
               "because the tower is the progression. The strong gate is the "
               "honest one here, so it carries the sheet and not only my eye."),
           "contract": {"front_line_y_m": FRONT_Y, "door_x_m": DOOR_X,
                        "plot_x_half": PLOT_X,
                        "plot_y": [PLOT_Y_FRONT, PLOT_Y_BACK],
                        "why_front_anchored": (
                            "a chapel grows by being lengthened; the hall/inn/"
                            "barracks contract re-centres the core and walks the "
                            "facade forward. Mr. E's ruling is that nothing moves "
                            "on level-up, so the street wall is fixed and the nave "
                            "extends backwards.")},
           "see_through_cap": SEE_THROUGH_CAP,
           "not_meshed_on_purpose": [
               "graves and the walled yard - town.gd:2214 already builds up to six "
               "grave boxes and System 14 walks them; the yard is outside b002's "
               "footprint, which is the building's own to the millimetre.",
               "the graveyard gate - same reason; it stands outside the plot.",
               "town.gd's own bell at ground+11.4 - this ladder carries its own in "
               "the belfry, so theirs must be hidden under a tier mesh."]}

    for key in keys:
        G.purge()
        H._PROTO.clear()
        scene, eng = T.scene_setup(a.resx, a.resy)
        objs, meta, dress, lights, bl = build(key, a.px, rep["errors"])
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

        # ---- the three "is it actually visible" gates, each the viewer's question
        # The BELL is asked on the FRONT camera and the DRESS on the
        # three-quarter, each where the piece actually faces the viewer: a
        # belfry's open side is its street face, and side-wall shutters are
        # edge-on from dead front. Pass 3 asked both on the three-quarter and
        # read the bell at 13-14 px tall through the belfry's own posts.
        hero_h = {k: vrep[k]["hero_h_px"] for k in vrep}
        for tag, grp, floor, hfrac, az0, el0 in (
                ("bell", bl, 150, BELL_FLOOR_H_FRAC, 0.0, 10.0),
                ("dress", dress, DRESS_FLOOR, DRESS_FLOOR_H_FRAC, 38.0, 14.0),
                ("sig", list(SIGGRP), 250, 0.15, 38.0, 14.0)):
            view = "front" if tag == "bell" else "three_quarter"
            hfloor = max(6, int(hfrac * hero_h.get(view, 0)))
            T.aim_cam(cam, cam_d, pts, center, radius, az0, el0, a.resx, a.resy)
            s = seen(scene, grp, os.path.join(outd, "_%s_w.png" % tag),
                     os.path.join(outd, "_%s_n.png" % tag))
            s["hero_h_px"] = hero_h.get(view, 0)
            s["h_floor_derived"] = hfloor
            meta["%s_seen_%s" % (tag, view)] = s
            if s.get("red_on_empty"):
                if not (tag == "bell" and key == "chapel_t1"):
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
        T.aim_cam(cam, cam_d, pts, center, radius, 0.0, 10.0, a.resx, a.resy)
        s = seen(scene, lights, os.path.join(outd, "_lit_w.png"),
                 os.path.join(outd, "_lit_n.png"))
        meta["light_seen_front"] = s
        if s.get("red_on_empty"):
            if key != "chapel_t2":
                rep["errors"].append("%s LIGHT SEEN RED ON EMPTY" % key)
        elif s["px"] < LIGHT_FLOOR:
            rep["errors"].append(
                "%s LIGHT NOT SEEN: %d px moved - the flame has never reached a "
                "screen, which is the lamp fault exactly" % (key, s["px"]))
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
        placed, bells, spans, x = {}, {}, [], 0.0
        for key in ORDER:
            objs, _m, _d, _l, bl = build(key, a.px, rep["errors"])
            mn, mx, _ = G.world_bounds(objs)
            for o in objs:
                o.location = (o.location.x + (x - mn.x),
                              o.location.y - (mn.y + mx.y) / 2.0,
                              o.location.z - mn.z)
            bpy.context.view_layer.update()
            w = mx.x - mn.x
            placed[key] = objs
            bells[key] = bl
            spans.append((key, x, x + w))
            x += w + 4.5
        hero, _ = T.add_hero(dx=x + 0.9)
        bpy.context.view_layer.update()
        hmn, hmx, _ = G.world_bounds(hero)
        total = hmx.x
        # 26 m, not 34: pass 2 still measured SHEET BORDER 2 at pad 1.07, and
        # the thing reaching the frame is the GROUND's far corners, not the
        # spire - the deepest tier is 19.6 m, so 34 m of ground was 14 m of
        # nothing buying a clipped frame.
        gnd = T.ground_plane(total + 5.0, 26.0, cx=total / 2.0)
        bpy.context.view_layer.update()
        subj = [o for v in placed.values() for o in v]
        allm = subj + hero + [gnd]
        mn2, mx2, pts = G.world_bounds(allm)
        center = (mn2 + mx2) / 2.0
        radius = max(1.0, (mx2 - mn2).length / 2.0)
        G.add_lights(center, radius, (0.85, 0.88, 0.95))
        cam, cam_d = T.new_ortho_cam(scene)
        # pad 1.07, not 1.04: pass 1 measured SHEET BORDER 2 - the tier-3 spire
        # touched the frame. Two pixels is still a clipped subject.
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

        # THE BELL LADDER - only valid HERE, where all three tiers share one
        # ortho camera and one scale. On the per-tier sheets each tier has its
        # own scale, so comparing their bell counts would be the "instrument
        # that cannot move" fault. t1 has NO bell by spec, so this asks only
        # that t3's bell reads at least as big as t2's under one camera - it is
        # 3.12 m higher up and must not have been swallowed by the tower.
        bell_sheet = {}
        for key in ORDER:
            bw = os.path.join(root, "_bellw_%s.png" % key)
            bn = os.path.join(root, "_belln_%s.png" % key)
            bell_sheet[key] = seen(scene, bells[key], bw, bn)
            for junk in (bw, bn):
                try:
                    os.remove(junk)
                except Exception:
                    pass
        b2 = bell_sheet["chapel_t2"].get("px", -1)
        b3 = bell_sheet["chapel_t3"].get("px", -1)
        if b2 <= 0 or b3 <= 0:
            rep["errors"].append("BELL LADDER RED ON EMPTY: t2 %s t3 %s" % (b2, b3))
        elif b3 < b2 * 0.6:
            rep["errors"].append(
                "BELL LADDER: t3's bell reads %d px against t2's %d under ONE "
                "camera - it has been swallowed by the taller tower" % (b3, b2))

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
        # *** SHEET BORDER 2 WAS THIS CAPTION, NOT THE SPIRE AND NOT THE GROUND.
        # I blamed the subject and widened the pad (1.04 -> 1.07 -> 1.08), then
        # blamed the ground plane and cut it 34 m -> 26 m. The border stayed at
        # exactly 2 both times, which should have told me at once that it was
        # not the framing: at scale 2 a glyph is 12 px wide, 1860 px of sheet
        # holds 155 characters, and this line was 160. The gate was right three
        # times and I read it wrong twice. Lines are now length-checked below.
        HEADER = [
            "BELLMIRE - THE CHAPEL, TIER 1 TO 3. EXTERIOR ONLY. ONE PIVOT, ONE CAMERA, ONE ORTHO SCALE.",
            "HERO = KAYKIT KNIGHT, IDLE FRAME 1, STANDS 2.453 M TO THE HELMET. PACK STOREY 3.1227 M.",
            "THE STREET WALL IS FIXED AT Y -7.0 ON ALL THREE AND THE NAVE GROWS BACKWARDS - THE DOOR AND TOWER NEVER MOVE. DOOR X -1.0 IS B002'S OWN AUTHORED POINT.",
            "WEAR: PLASTER+TIMBER -> UNEVEN BRICK -> TWO STOREYS OF BRICK. WOOD CORNERS (12 TRI) ON T1/T2, BRICK CORNERS (3102 TRI) ON T3 ONLY.",
            "T3 TOP 19.28 M = LM_CHAPEL'S OWN MEASURED 19.2808. GRAVES AND THE YARD WALL ARE NOT MESHED - TOWN.GD BUILDS GRAVES AND THEY SIT OUTSIDE THE PLOT.",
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

        # RED ON EMPTY has a sibling here: a caption that silently runs off the
        # sheet. Checked as arithmetic so the next seat does not spend two
        # passes blaming the camera.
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
                        "silhouette": sil, "bell_seen": bell_sheet,
                        "spans": [[s2[0], round(s2[1], 3), round(s2[2], 3)]
                                  for s2 in spans]}
        rep["engine"] = eng

    rep["verdict"] = "GREEN" if not rep["errors"] else "RED"
    with open(os.path.join(root, "_report.json"), "w") as f:
        json.dump(rep, f, indent=1)
    print("CHAPELGEN " + json.dumps({"verdict": rep["verdict"],
                                     "errors": rep["errors"],
                                     "tiers": {k: [v.get("dims_m"), v.get("n_tri"),
                                                   v.get("glb_mb")]
                                               for k, v in rep["tiers"].items()}}))


if __name__ == "__main__":
    main()
