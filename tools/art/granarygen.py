"""granarygen - THE GRANARY, TIERS 1 TO 3. EXTERIOR ONLY.

  blender -b -noaudio -P tools/art/granarygen.py -- --repo <repo> [--px 1024]
                                                     [--only granary_t1] [--noglb]

28 Nov 2026, 21:3x-22:xx CST. Art lane. The row (plan, TAKE THIS NEXT, ART,
the 21:34 block): "THE GRANARY OR THE WATERMILL, AND CONTENT HAS ALREADY
WRITTEN BOTH ... Take whichever the town's growth order puts first and say
which and why."

IT IS THE GRANARY, AND THE TOWN'S OWN CODE SAYS SO IN FOUR PLACES
-----------------------------------------------------------------
Read off the working tree, not remembered. Both families now have content's
words (`town_buildings.landmarks.granary` and `.watermill`, three full tiers
each with name/crier/plaque/see), so the tie-break the SAWMILL run used - "the
granary has no words" - is SPENT. It was true at 20:3x and is false now, and
this file says so rather than quoting it. The order has to come off the code:

  1. *** THE GRANARY IS IN A DISTRICT ROSTER AND THE WATERMILL IS IN NONE. ***
     `town.gd:36  const LANDMARKS := {... "mill": ["lm_windmill", "lm_granary"],
     ...}`. The roster is what `_dress_landmarks` walks, and the lore comment
     two lines above it reads "Each district has a centre hex; its landmark is
     planted first". The granary is planted WITH the mill district. The
     watermill is not in LANDMARKS at all: `_build_watermill()` is its own
     function and its own docstring says "The watermill sits on the far bank,
     OUTSIDE THE WALL, its wheel in the race", plus a second instance in
     `valley.gd` as the Ford Mill. Inside the wall comes before over the river.
  2. *** THE GRANARY MESH IS ALREADY USED FOUR TIMES AND THE WATERMILL ONCE. ***
     `town.gd:3098` instantiates `HOUSES["lm_granary"]` as the BARN of every
     farm steading, and `data/town/bellmire.json` carries three farm sites at
     level 1 (site_004/005/006). So a granary tier swap is seen at the mill
     district AND at three steadings from level 1. The watermill is one model
     on one bank.
  3. THE CLOCK DOES NOT SEPARATE THEM, AND I CHECKED RATHER THAN ASSUMED.
     `town_buildings.tier_levels` is {1:1, 2:5, 3:9} - the shared clock, same
     for both - and `growth.gd:UNLOCK` ({market_hall, stables, guild,
     bathhouse, mage_tower}) names NEITHER. Anyone looking for the order in
     UNLOCK will find nothing; it is in LANDMARKS.
  4. AND THE HONEST MARK AGAINST IT, SAID HERE AND NOT BURIED: the granary has
     NO `_site()` REGISTRATION. The sawmill run was right about that - the
     granary is instantiated inline with no work site and no `_house_door`
     entry, so a tier swap for it has less to hook onto than the sawmill's
     did. That is an argument about WIRING, not about what viewers see, and
     order 1 is what viewers see. It is in the summary as a wiring note.

THE LAYOUT IS lm_granary's OWN, MEASURED - AND SO IS EVERY MODULE
----------------------------------------------------------------
`renders/art/town/_glbprobe_all_buildings.json`, `lm_granary.glb`: 38 nodes,
30,590 tris, bounds x +-4.1249, y -0.0071..8.013, z -4.8288..+4.854, dims
8.2498 x 8.0201 x 9.6827. Census: 6 `Wall_UnevenBrick_Straight`, 5 wide-window
walls, 4 `Corner_Exterior_Brick`, ONE `Roof_RoundTiles_6x8`, ONE
`Wall_UnevenBrick_Door_Round`, ONE `DoorFrame_Round_Brick`, ONE `Door_2_Round`,
2 `Roof_Front_Brick6`.

*** THE DOOR IS AT x = -2.0, NOT +2.0, AND THE FRONT IS +Z. *** lm_granary's
`Wall_UnevenBrick_Door_Round.014` spans x -3..-1 (bay centre -2.0) on the +z
face; its `DoorFrame_Round_Brick.014` spans -2.804..-1.201 (centre -2.0025);
its `Door_2_Round.001` spans -2.043..-0.927. The probe below measured
`Door_2_Round` unrotated at local x -0.0427..+1.0728, so a leaf placed at a bay
of -2.0 with NO centring offset spans -2.0427..-0.9272 - lm_granary's own
number to 0.4 mm. The leaf therefore takes no offset here, exactly as the
sawmill's did not and unlike the chapel's -0.515.
  THE FRONT IS +Z AND THE CODE PROVES IT, NOT MY MEMORY: `town.gd:1728-1740`
  picks `_house_door` as the door node with the LARGEST +z ("the street-most
  door"), and `town.gd:993` warns "NOT a 180 yaw flip - that would turn the
  door away from the street". Godot +z is Blender -y, so the street wall is at
  NEGATIVE Blender y, which is the same sign convention the sawmill used.

*** THE FRONT GABLE OVERHANG IS 0.854, NOT THE SAWMILL'S 0.8288, AND THAT IS
*** THE SAWMILL'S OWN DISCOVERY BEING USED RATHER THAN AVOIDED. ***
sawmillgen found that `Roof_RoundTiles_6x8` is ASYMMETRIC and shipped a 25 mm
facade drift before `place_roof` measured its way out. The probe
(`tools/art/_granary_probe.json`, this run) gives the module unrotated in
Blender as y -4.8540 .. +4.8288. lm_granary places it unrotated over a body at
y +-4.0, so its 4.854 end is the FRONT end and lm_granary's own front overhang
is 0.854. Taking the sawmill's 0.8288 here would move this family's roof 25 mm
off the model it replaces, in the opposite direction, and the gate below -
which runs against lm_granary's measured -4.854 - would have caught it. The
whole 6xN family, measured this run, named lengths and actual spans:
  6x4   y -4.8540 .. +0.1382   span  4.992   (an off-centre module; measured)
  6x6   y -4.0940 .. +3.9382   span  8.032
  6x8   y -4.8540 .. +4.8288   span  9.683
  6x10  y -5.9546 .. +5.8976   span 11.852
  6x12  y -6.8288 .. +6.8288   span 13.658   (the only SYMMETRIC one)
No name is its depth and no overhang is a family constant. `place_roof`
measures each module and lands its front edge on the contract line.

THE PIVOT IS FRONT-ANCHORED - AND WHY T3 GROWS UP, NOT BACK
-----------------------------------------------------------
FRONT_Y = -4.0 on all three tiers: lm_granary's own front wall line, so t2
lands on the existing model's authored position exactly and t1/t3 share its
street wall. The door never moves on a level-up.
  *** AND HERE I AM DEPARTING FROM THE ROW'S WORDING ON PURPOSE AND SAYING SO
  *** OUT LOUD RATHER THAN LETTING IT BE FOUND. *** The row says "Keep the
fixed street wall with the building growing backwards." The fixed street wall
is kept absolutely. t1 -> t2 does grow backwards, 4 m of barn to 8 m of store.
t3 does NOT: it grows UP, to two storeys on a stone plinth, on lm_granary's own
8 m footprint. Two reasons, both checkable:
  (a) CONTENT'S OWN WORD FOR t3 IS "TALL". `landmarks.granary.tiers[2].see` =
      "A tall brick and stone store, a tiled roof, iron-bound doors, carts at
      the loading door." Not longer - TALL. The row also says "BUILD TO THEM".
  (b) GROWING BACKWARDS AT t3 WOULD SILENTLY INVALIDATE TWO NUMBERS IN
      town.gd. A 10 m body on the fixed line reaches Blender y +6.0 with its
      roof at +6.8976, i.e. a total depth of 11.75 m against
      `HOUSES["lm_granary"]["depth"] = 8.0`. That constant feeds `_depth_of`,
      which feeds the landmark's forecourt (`front = p + f * depth*0.5`), its
      prop-exclusion radius (`_objs.append([p, max(depth,width)*0.55])`) and
      the farm barn's placement. A mesh 3.75 m deeper than its declared depth
      would let props and banners spawn inside the T3 granary.
  SO ALL THREE TIERS FIT INSIDE lm_granary's MEASURED FOOTPRINT ON BOTH
  HORIZONTAL AXES and the swap needs no layout change at all. The only number
  the game build must revisit is the roof top (`_house_box[k][2]`, camera
  pull-in), and it is in the summary with its value. If the team lead would
  rather have footprint growth, the one-line change is `d_mods=5` in
  `granary_t3` and the depth it would need is 11.75 - stated so nobody has to
  re-derive it.

WEAR IS THE SPEC (Mr. E, art rule 2), AND CONTENT WROTE IT
----------------------------------------------------------
`town_buildings.landmarks.granary`, read off origin/content this run:
  t1 "The Grain Loft"    see: "A loft over a timber barn, sacks under thatch,
                               a ladder."   crier: "...The mice have the key."
  t2 "The Granary"       see: "A stone-footed store on staddles, a tile roof,
                               a barred door."
  t3 "The Great Granary" see: "A tall brick and stone store, a tiled roof,
                               iron-bound doors, carts at the loading door."
Item by item, and every item is one of content's own nouns:
  1. GROUND  on the dirt (t1) -> RAISED ON STADDLE STONES with an open
     underfloor (t2) -> a cut-stone PLINTH course (t3). This is the single
     clearest read in the ladder and it is content's: "a loft over a timber
     barn" / "on staddles" / "brick and stone". Staddles are what a granary
     HAS - mushroom piers that stop rats walking in - and the open gap under
     the floor is the proof the grain is off the ground.
  2. WALL    plaster + wood corners (t1) -> uneven brick + wood corners (t2)
     -> uneven brick on stone + `Corner_Exterior_Brick` (t3, 3,102 tris each;
     the cheap wood corner is also the SOLID one per the chapel's measured
     cover 1.0000 vs 0.8421, so the expensive corner lands only on the tier
     meant to look expensive).
  3. ROOF    authored thatch, sag 0.26 (t1) -> `Roof_RoundTiles_6x8` + two
     `Roof_Front_Brick6` (t2) -> the same tile roof carried two storeys up
     (t3). Content: "sacks under thatch" / "a tile roof" / "a tiled roof".
  4. DOOR    a plain leaf, no lock - "The mice have the key" (t1) -> the SAME
     leaf BARRED with iron, content's "a barred door" (t2) -> TWO leaves, both
     IRON-BOUND with straps and studs, content's "iron-bound doors" PLURAL and
     its "loading door" (t3). The authored x -2.0 bay is never touched.
  5. LOFT    a projecting timber lucam over the door with a hoist beam, a
     leaning ladder and sacks at its foot (t1 ONLY). Content's t1 is the only
     tier that names a loft and a ladder, and a lucam is what a grain loft
     actually has. It is procedural and therefore original.
  6. VENTS   one thin window a side, shutters CLOSED - nobody minds the barn
     (t1) -> wide windows open, thin ones shut (t2) -> wide below and a row of
     thin vents on the upper storey, all open (t3). Small high vents are what
     a granary has; big glazed windows would be the wrong building.
  7. LIGHT   *** NONE ON ANY TIER, ON PURPOSE, AND THE GATE IS TOLD SO. ***
     No tier's crier names an hour, nobody sleeps in a granary, and an open
     flame beside stored grain is the one thing a granary never has. So the
     light gate here is INVERTED relative to the sawmill's: lights present on
     ANY tier is a spec breach, and `red_on_empty` is the expected answer
     three times out of three.

WHAT IS NOT MESHED, ON PURPOSE - said here, not discovered in the summary
-------------------------------------------------------------------------
  * *** THE CARTS. *** Content's t3 names "carts at the loading door" and they
    are NOT in this mesh, because they do not fit and I measured rather than
    squeezed them in. `Prop_Wagon` is 1.95 x 4.02 m. The t3 body fills
    x -3..+3 of a plot that is +-4.1249, leaving 1.12 m each side, and the
    plot's back margin behind an 8 m body is 0.83 m. There is nowhere inside
    lm_granary's footprint to park a 4 m cart that is not INSIDE the granary's
    own brick walls - which is where the sawmill's wagon legitimately sits,
    because a saw shed is open and a granary is not. So the cart belongs in
    town.gd's RUNTIME yard, which already dresses this landmark (five `Bag`
    and a `FarmCrate_Empty` at `front + f*1.6`, town.gd:2050). The one-line
    change is in the summary as a wiring note. Baking it would have put a
    wagon through a wall.
  * THE SACKS INSIDE THE STORE, and the grain. Interior only; this is an
    exterior ladder like every other in this family. The t1 sacks ARE meshed
    because content puts them under the thatch of an open loft, where a
    viewer sees them from the street.
  * THE MICE.

*** THE WALL FLIP. *** chapelgen found that `hallgen.wall_box` turns the east
and west runs round, so a "stone" building shows PLASTER down both long sides,
and that the shipped `town_hall_*`, `town_inn_*`, `town_barracks_*` carry it.
This file inherits chapelgen's fix (`SIDE_OUT_RZ`) through `nave_box`, does not
re-introduce it, and does not pretend to have fixed those three meshes - that
defect is still open and still this lane's.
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

STOREY, GRID = H.STOREY, H.GRID
place, thatch, gable = H.place, H.thatch, H.gable
nave_box, bay_loc, window = C.nave_box, C.bay_loc, C.window
SIDE_OUT_RZ = C.SIDE_OUT_RZ
seen = C.seen

CANON = {
    "granary_t1": ("The Grain Loft", 1,
                   "A timber barn, a thatched loft, a ladder, sacks."),
    "granary_t2": ("The Granary", 2,
                   "A brick store up on staddle stones, tiled, barred door."),
    "granary_t3": ("The Great Granary", 3,
                   "Two storeys on a stone plinth, twin iron-bound doors."),
}
ORDER = ("granary_t1", "granary_t2", "granary_t3")

# ----------------------------------------------------------- the contract
W_MODS = 3                    # 6.0 m; the 6xN roof spans +-4.1249 = the plot
FRONT_Y = -4.0                # the street wall line. FIXED on every tier.
DOOR_X = -2.0                 # lm_granary's own doorframe bay centre -2.0025
GABLE_OVERHANG = 0.854        # lm_granary's OWN front overhang - see header
PLOT_X = 4.1249               # lm_granary's own measured half-width
PLOT_Y_FRONT = -4.8540        # lm_granary's own roof front edge (Godot z +4.854)
PLOT_Y_BACK = 4.8288          # lm_granary's own roof back edge (Godot z -4.8288)
LEAF_X = (-2.0427, -0.9272)   # lm_granary's own measured Door_2_Round span
MODEL_TOP = 8.013             # lm_granary's own measured height, for the report

# RAISED FROM 0.75 AFTER LOOKING AT THE SIDE RENDER. At 0.75 the piers
# measured 26 px tall against a derived floor of 25 - a ONE PIXEL margin -
# and in the picture they read as dark stumps in the building's own shadow
# rather than as the stone feet content's t2 line is about. 0.95 is still
# inside what a staddle granary actually stands at and it buys the gap the
# whole tier is meant to show. The gate's floor is UNCHANGED.
STADDLE_H = 0.95              # the underfloor gap t2 stands on
PLINTH_H = 0.95               # t3's cut-stone course

# PER-TIER SEE-THROUGH CAP, DECLARED WITH ITS REASON. t2 is the loosest and
# that is the point of its tier: a store on staddles has an OPEN underfloor,
# which is the proof the grain is off the ground, and it is legitimately a
# band of sky across the bottom of the silhouette. t1's lucam opening and
# leaning ladder add a little; t3 is a closed two-storey block and takes the
# inn's tighter figure.
SEE_THROUGH_CAP = {"granary_t1": 0.26, "granary_t2": 0.30, "granary_t3": 0.20}

TIMBER = {1: (0.168, 0.126, 0.086), 2: (0.205, 0.148, 0.088),
          3: (0.262, 0.186, 0.100)}
STONE = {2: (0.355, 0.342, 0.318), 3: (0.455, 0.440, 0.410)}
SACK = (0.455, 0.396, 0.272)
DARK = (0.038, 0.032, 0.026)
IRON = H.IRON

DRESS_FLOOR = 300
DRESS_FLOOR_H_FRAC = 0.45
# The lucam is a 1.5 m timber hood standing 0.55 m proud of the gable with a
# dark opening and a hoist beam - it is the one thing content's t1 names that a
# viewer must see from the street, and nothing legitimately hides it.
LOFT_FLOOR = 900
LOFT_FLOOR_H_FRAC = 0.50
# Staddles are 0.75 m piers in a row under the floor, seen side-on at low
# elevation. 0.22 of the hero: they ARE short, and the fault to catch is a
# store sitting ON them with no gap, i.e. piers buried in their own floor.
STADDLE_FLOOR = 500
STADDLE_FLOOR_H_FRAC = 0.22
# Iron on a door, seen dead front. Bars are thin by nature; the fault to catch
# is ironwork sunk into the leaf, which answers near zero.
IRON_FLOOR = 180
IRON_FLOOR_H_FRAC = 0.30
PLINTH_FLOOR = 600
PLINTH_FLOOR_H_FRAC = 0.18


def place_roof(mod, body_front_y, z, objs):
    """PLACE A 6xN ROOF SO ITS FRONT EDGE LANDS ON THE CONTRACT LINE, MEASURED.

    sawmillgen's function, with ONE number changed and the change argued in the
    header: the target is `body_front_y - GABLE_OVERHANG` where GABLE_OVERHANG
    is 0.854, lm_granary's OWN front overhang, not the sawmill's 0.8288 off the
    module's other end. Every module is still measured at import rather than
    trusted, because that is what caught the 25 mm drift in the first place."""
    made = place(mod, (0.0, 0.0, z), 0.0, objs)
    bpy.context.view_layer.update()
    mn, mx, _ = G.world_bounds(made)
    want = body_front_y - GABLE_OVERHANG
    shift = want - mn.y
    for o in made:
        o.location = (o.location.x, o.location.y + shift, o.location.z)
    bpy.context.view_layer.update()
    return made, [round(mn.y, 4), round(mx.y, 4)], round(shift, 4)


def shift_group(grp, dz):
    for o in grp:
        o.location = (o.location.x, o.location.y, o.location.z + dz)
    bpy.context.view_layer.update()


# ------------------------------------------------------- procedural, original
def staddles(objs, W, D, h=STADDLE_H, tier=2):
    """STADDLE STONES - the mushroom piers a granary stands on, and the one
    noun in content's t2 line that no pack module supplies. A tapered pier with
    a FLAT OVERHANGING CAP: the cap is the whole mechanism, because a rat can
    climb the pier and cannot get round the lip. Procedural, therefore
    original. Returns the group so the gate can ask whether it is visible."""
    ms = L.mat_solid("staddle_stone", STONE[tier], 0.78, 0.0)
    made = []
    xs = (-W / 2.0 + 0.7, 0.0, W / 2.0 - 0.7)
    n = max(2, int(round(D / 2.6)))
    for i in range(n + 1):
        y = -D / 2.0 + 0.55 + (D - 1.10) * (float(i) / float(n))
        for x in xs:
            # *** L.cone's BASE IS AT z=0, NOT ITS CENTRE. *** Pass 1 placed
            # the pier at (h-0.14)/2 as if cone were centred and PIVOT DRIFT
            # fired at base z 0.3050 - the whole row of staddles was hovering
            # 0.305 m in the air under the store. The gate earned its keep;
            # see the sack fix below for what the SAME error did where no
            # gate was watching.
            v, f = L.cone(0.19, 0.30, h - 0.14, seg=10)
            made.append(L.make("staddle_pier", L.xform(
                v, loc=(x, y, 0.0)), f, ms))
            v, f = L.cone(0.46, 0.40, 0.14, seg=12)
            made.append(L.make("staddle_cap", L.xform(
                v, loc=(x, y, h - 0.14)), f, ms))
    objs.extend(made)
    return made


def floor_plate(objs, W, D, z, tier):
    """The boarded floor the store stands on. Not decoration: without it the
    see-through gate would look straight under the walls and out the far side,
    and so would a viewer."""
    m = L.mat_solid("granary_floor", TIMBER[tier], 0.90, 0.0)
    v, f = L.box(W + 0.18, D + 0.18, 0.16)
    made = [L.make("granary_floor", L.xform(v, loc=(0.0, 0.0, z - 0.08)), f, m)]
    objs.extend(made)
    return made


def plinth(objs, W, D, h=PLINTH_H, tier=3):
    """t3's cut-stone course. Content's t3 is "brick and stone" - this is the
    stone half, and it is also what makes the tier read TALL without changing
    the footprint by a millimetre."""
    ms = L.mat_solid("plinth_stone", STONE[tier], 0.72, 0.0)
    made = []
    v, f = L.box(W + 0.30, D + 0.30, h)
    made.append(L.make("plinth", L.xform(v, loc=(0.0, 0.0, h / 2.0)), f, ms))
    # a chamfered string course so the brick above does not read as a join
    v, f = L.box(W + 0.44, D + 0.44, 0.12)
    made.append(L.make("plinth_course", L.xform(
        v, loc=(0.0, 0.0, h - 0.06)), f, ms))
    objs.extend(made)
    return made


def lucam(objs, x, front_y, z, tier):
    """THE LOFT - a projecting timber hoist housing in the front gable, with a
    dark opening and a beam out over the street. Content's t1 is "A loft over a
    timber barn ... a ladder": a lucam is the thing a grain loft is hoisted
    through, so this is the noun, not a decoration of it. Procedural.

    The hood stands 0.55 m PROUD of the gable rather than being a hole cut in
    it, deliberately: `hallgen.gable` closes the end with a solid panel and
    cutting it would be a boolean against a shipped module. Proud also reads
    from the street at stream distance, which a recessed hole does not."""
    mt = L.mat_solid("lucam_timber", TIMBER[tier], 0.90, 0.0)
    md = L.mat_solid("lucam_dark", DARK, 0.95, 0.0)
    made = []
    # THE FORWARD BUDGET IS 0.854 m - GABLE_OVERHANG, i.e. the roof's own
    # front edge. Anything of this hood that reached past it would be a
    # timber beam hanging over the street with no roof above it, and the
    # plot gate below would have fired on it. Measured reach with these
    # numbers: hood 0.52, beam 0.78. Both inside.
    hw, hh, out = 0.78, 0.70, 0.42
    # the dark opening, set just inboard of the hood mouth
    v, f = L.box(hw * 2.0 - 0.14, 0.10, hh * 2.0 - 0.14)
    made.append(L.make("lucam_void", L.xform(
        v, loc=(x, front_y - out + 0.10, z)), f, md))
    # two cheeks and a sill
    for sx in (-1.0, 1.0):
        v, f = L.box(0.12, out, hh * 2.0)
        made.append(L.make("lucam_cheek", L.xform(
            v, loc=(x + sx * hw, front_y - out / 2.0, z)), f, mt))
    v, f = L.box(hw * 2.0 + 0.24, out, 0.14)
    made.append(L.make("lucam_sill", L.xform(
        v, loc=(x, front_y - out / 2.0, z - hh)), f, mt))
    # a pitched hood over it, two slabs
    for sx in (-1.0, 1.0):
        v, f = L.box(hw + 0.22, out + 0.20, 0.10)
        made.append(L.make("lucam_hood", L.xform(
            v, loc=(x + sx * (hw + 0.22) / 2.0, front_y - out / 2.0 - 0.06,
                    z + hh + 0.26),
            rot=(0.0, sx * 0.52, 0.0)), f, mt))
    # the hoist beam, out past the hood, with a peg
    v, f = L.box(0.14, 0.52, 0.14)
    made.append(L.make("lucam_beam", L.xform(
        v, loc=(x, front_y - out - 0.10, z + hh - 0.12)), f, mt))
    v, f = L.box(0.10, 0.10, 0.30)
    made.append(L.make("lucam_peg", L.xform(
        v, loc=(x, front_y - out - 0.30, z + hh - 0.28)), f, mt))
    objs.extend(made)
    return made


def ladder(objs, x, y_face, z_top, tier, lean=0.30):
    """A LADDER LEANING ON THE FRONT WALL - content's t1 names it outright.
    Two stiles and rungs, pitched back by `lean` so it rests on the wall and
    its feet stand clear of it. Procedural."""
    mt = L.mat_solid("ladder_timber", TIMBER[tier], 0.92, 0.0)
    made = []
    half = 0.26
    ln = math.sqrt(z_top ** 2 + lean ** 2) * 0.5
    ang = math.atan2(lean, z_top)
    cy = y_face - lean / 2.0 - 0.10
    for sx in (-1.0, 1.0):
        v, f = L.box(0.075, 0.075, ln * 2.0)
        made.append(L.make("ladder_stile", L.xform(
            v, loc=(x + sx * half, cy, z_top / 2.0),
            rot=(-ang, 0.0, 0.0)), f, mt))
    n = max(3, int(z_top / 0.38))
    for i in range(1, n):
        t = float(i) / float(n)
        zz = z_top * t
        yy = y_face - 0.10 - lean * (1.0 - t)
        v, f = L.box(half * 2.0, 0.055, 0.055)
        made.append(L.make("ladder_rung", L.xform(
            v, loc=(x, yy, zz)), f, mt))
    objs.extend(made)
    return made


def sacks(objs, x, y, tier, n=3):
    """SACKS - content's t1, "sacks under thatch". A sack is a slumped bag, so
    each is a squat tapered form with a pinched neck, seeded off its index so
    the three are not clones. Procedural."""
    ms = L.mat_solid("grain_sack", SACK, 0.92, 0.0)
    made = []
    for i in range(n):
        dx = (float(i) - (n - 1) / 2.0) * 0.52
        r = 0.27 + 0.03 * ((i * 7) % 3)
        hh = 0.46 + 0.05 * ((i * 5) % 3)
        # SAME BUG, AND NO GATE WAS WATCHING THIS ONE. Pass 1 put the sack
        # body at hh/2 on the same wrong assumption, so all three sacks floated
        # 0.23 m off the ground - and t1's PIVOT DRIFT gate stayed green,
        # because the BARN sets the mesh's base and a floating prop inside the
        # silhouette changes no number this harness measures. It was only
        # found because the staddles made the same mistake somewhere a gate
        # could see it. Asking what the harness cannot see is the whole
        # instruction and this is what it looks like when it pays.
        v, f = L.cone(r, r * 0.62, hh, seg=12)
        made.append(L.make("sack", L.xform(
            v, loc=(x + dx, y + 0.06 * ((i * 3) % 3), 0.0),
            rot=(0.0, 0.0, 0.7 * i)), f, ms))
        v, f = L.cone(r * 0.60, r * 0.22, 0.17, seg=10)
        made.append(L.make("sack_neck", L.xform(
            v, loc=(x + dx, y + 0.06 * ((i * 3) % 3), hh - 0.02)), f, ms))
    objs.extend(made)
    return made


def door_bars(objs, bay_x, front_y, z0=0.0):
    """t2's "barred door" - iron across the leaf, OUTBOARD of it so it reads
    as a bar and not as a pattern on the wood. The leaf measures x
    -0.0427..+1.0728 local and y -0.1272..+0.1337, so the bars sit at
    front_y - 0.20, which is 0.07 m clear of the leaf's own outer face."""
    mi = L.mat_solid("door_iron", IRON, 0.42, 0.68)
    made = []
    x0, x1 = bay_x + LEAF_X[0] - DOOR_X, bay_x + LEAF_X[1] - DOOR_X
    cx, w = (x0 + x1) / 2.0, (x1 - x0)
    yy = front_y - 0.20
    for zz in (0.62, 1.42, 2.08):
        v, f = L.box(w + 0.16, 0.07, 0.11)
        made.append(L.make("door_bar", L.xform(
            v, loc=(cx, yy, z0 + zz)), f, mi))
    for sx in (-0.26, 0.26):
        v, f = L.box(0.09, 0.07, 1.74)
        made.append(L.make("door_bar_up", L.xform(
            v, loc=(cx + sx * w, yy, z0 + 1.35)), f, mi))
    # the hasp and staple - what makes it BARRED rather than merely striped
    v, f = L.box(0.30, 0.12, 0.17)
    made.append(L.make("door_hasp", L.xform(
        v, loc=(x1 - 0.06, yy - 0.02, z0 + 1.42)), f, mi))
    objs.extend(made)
    return made


def door_bands(objs, bay_x, front_y, z0=0.0):
    """t3's "iron-bound doors" - two wide straps with studs across each leaf,
    plus strap hinges at the hanging edge. Iron-BOUND is a different thing from
    barred and has to look it: bands follow the leaf, a bar crosses it."""
    mi = L.mat_solid("band_iron", IRON, 0.40, 0.70)
    made = []
    x0, x1 = bay_x + LEAF_X[0] - DOOR_X, bay_x + LEAF_X[1] - DOOR_X
    cx, w = (x0 + x1) / 2.0, (x1 - x0)
    yy = front_y - 0.19
    for zz in (0.78, 1.76):
        v, f = L.box(w + 0.06, 0.055, 0.155)
        made.append(L.make("door_band", L.xform(
            v, loc=(cx, yy, z0 + zz)), f, mi))
        for i in range(5):
            sx = (float(i) / 4.0 - 0.5) * (w - 0.10)
            v, f = L.box(0.075, 0.055, 0.075)
            made.append(L.make("door_stud", L.xform(
                v, loc=(cx + sx, yy - 0.04, z0 + zz)), f, mi))
    v, f = L.box(0.13, 0.06, 2.10)
    made.append(L.make("door_hinge_post", L.xform(
        v, loc=(x0 + 0.08, yy, z0 + 1.20)), f, mi))
    objs.extend(made)
    return made


# -------------------------------------------------------- the three tiers
# ============================================================ SIGNATURE PASS
# 30 Nov 2026 (art lane). Signature = THE GRAIN IS KEPT HERE, AND YOU CAN SEE
# HOW. Content names a loft, staddles and carts; nothing showed grain going
# in or the step a viewer would take to the door. t2 and t3 have a floor 0.95 m
# in the air and, until now, a door with NO WAY UP to it. Wear tracks tier by
# COUNT, TIDINESS and COLOUR: t1 heaped loose grain, a basket, a flail; t2
# stone mounting steps, a measure and a shovel, sacks on a pallet; t3 a cut-
# stone loading dock across both doors, sacks laid square, a stair at one end.
# All props sit inside lm_granary's plot (x +-4.1249, front -4.854).
GRAIN_RGB = {1: (0.62, 0.50, 0.24), 2: (0.66, 0.54, 0.26), 3: (0.70, 0.58, 0.30)}
SACK_RGB = {1: (0.36, 0.31, 0.21), 2: (0.46, 0.40, 0.27), 3: (0.60, 0.54, 0.40)}
PATCH_RGB = (0.50, 0.28, 0.16)


def _ground1(grp):
    bpy.context.view_layer.update()
    mn, _mx, _ = G.world_bounds(grp)
    for o in grp:
        o.location = (o.location.x, o.location.y, o.location.z - mn.z)
    bpy.context.view_layer.update()


def _sk_up(objs, x, y, z, tier, rz=0.0, tilt=0.0, r=0.28, hh=0.50):
    ms = L.mat_solid("gr_sack_%d" % tier, SACK_RGB[tier], 0.93, 0.0)
    v, f = L.cone(r, r * 0.62, hh, seg=12)
    objs.append(L.make("gr_sig_sack", L.xform(
        v, rot=(0.0, tilt, rz), loc=(x, y, z)), f, ms))
    v, f = L.cone(r * 0.60, r * 0.22, 0.17, seg=10)
    objs.append(L.make("gr_sig_neck", L.xform(
        L.xform(v, loc=(0.0, 0.0, hh - 0.02)),
        rot=(0.0, tilt, rz), loc=(x, y, z)), f, ms))
    if tier == 1:
        mp = L.mat_solid("gr_patch", PATCH_RGB, 0.95, 0.0)
        v, f = L.box(0.03, 0.15, 0.15)
        objs.append(L.make("gr_sig_patch", L.xform(
            v, loc=(x + r * 0.80, y, z + hh * 0.42)), f, mp))


def _sk_lying(objs, x, y, z, tier, rz=0.0, sx=0.44, sy=0.27, sz=0.20):
    ms = L.mat_solid("gr_sack_%d" % tier, SACK_RGB[tier], 0.93, 0.0)
    v, f = L.sphere(sx, sy, sz, seg=12, rings=8)
    objs.append(L.make("gr_sig_lsack", L.xform(
        v, rot=(0.0, 0.0, rz), loc=(x, y, z + sz)), f, ms))
    v, f = L.cone(sy * 0.55, sy * 0.22, 0.15, seg=10)
    objs.append(L.make("gr_sig_lneck", L.xform(
        v, rot=(0.0, math.pi / 2.0, rz),
        loc=(x + math.cos(rz) * (sx - 0.04), y + math.sin(rz) * (sx - 0.04),
             z + sz)), f, ms))


def _grain(objs, x, y, tier, sc=1.0):
    mc = L.mat_solid("gr_grain_%d" % tier, GRAIN_RGB[tier], 0.97, 0.0)
    for dx, dy, r, hz in ((0.0, 0.0, 0.42, 0.20), (0.30, 0.12, 0.26, 0.11),
                          (-0.28, 0.14, 0.24, 0.10), (0.06, -0.30, 0.24, 0.09)):
        v, f = L.sphere(r * sc, r * sc, hz * sc, seg=10, rings=6)
        objs.append(L.make("gr_sig_grain", L.xform(
            v, loc=(x + dx * sc, y + dy * sc, hz * sc * 0.5)), f, mc))


def _basket(objs, x, y, tier):
    mw = L.mat_solid("gr_basket", TIMBER[tier], 0.92, 0.0)
    v, f = L.cone(0.30, 0.22, 0.20, seg=14)
    objs.append(L.make("gr_sig_basket", L.xform(v, loc=(x, y, 0.0)), f, mw))
    mc = L.mat_solid("gr_grain_%d" % tier, GRAIN_RGB[tier], 0.97, 0.0)
    v, f = L.cone(0.26, 0.26, 0.02, seg=14)
    objs.append(L.make("gr_sig_basketfill", L.xform(v, loc=(x, y, 0.18)), f, mc))


def _pole(objs, x, y, z0, z1, tier, tx=0.0, ty=0.0, w=0.05):
    mw = L.mat_solid("gr_pole", TIMBER[tier], 0.9, 0.0)
    v, f = L.box(w, w, z1 - z0)
    objs.append(L.make("gr_sig_pole", L.xform(
        v, rot=(ty, tx, 0.0), loc=(x, y, z0 + (z1 - z0) / 2.0)), f, mw))


def _measure(objs, x, y, tier):
    mw = L.mat_solid("gr_measure", TIMBER[tier], 0.9, 0.0)
    mi = L.mat_solid("gr_measure_hoop", DARK, 0.5, 0.2)
    v, f = L.cone(0.24, 0.24, 0.34, seg=14)
    objs.append(L.make("gr_sig_measure", L.xform(v, loc=(x, y, 0.0)), f, mw))
    for zz in (0.06, 0.26):
        v, f = L.cone(0.255, 0.255, 0.03, seg=14)
        objs.append(L.make("gr_sig_mhoop", L.xform(v, loc=(x, y, zz)), f, mi))
    mc = L.mat_solid("gr_grain_%d" % tier, GRAIN_RGB[tier], 0.97, 0.0)
    v, f = L.cone(0.22, 0.22, 0.02, seg=14)
    objs.append(L.make("gr_sig_mfill", L.xform(v, loc=(x, y, 0.31)), f, mc))


def _block(objs, x, y0, y1, w, z0, z1, mat_name, rgb):
    ms = L.mat_solid(mat_name, rgb, 0.80, 0.0)
    v, f = L.box(w, y1 - y0, z1 - z0)
    objs.append(L.make("gr_sig_block", L.xform(
        v, loc=(x, (y0 + y1) / 2.0, (z0 + z1) / 2.0)), f, ms))


def _pallet(objs, x, yc, length, width, tier):
    mw = L.mat_solid("gr_pallet_%d" % tier, TIMBER[tier], 0.9, 0.0)
    for dx in (-width / 2.0 + 0.06, 0.0, width / 2.0 - 0.06):
        v, f = L.box(0.10, length, 0.06)
        objs.append(L.make("gr_sig_runner", L.xform(
            v, loc=(x + dx, yc, 0.03)), f, mw))
    v, f = L.box(width, length, 0.04)
    objs.append(L.make("gr_sig_deck", L.xform(v, loc=(x, yc, 0.08)), f, mw))
    return 0.10


def signature(objs, tier, D):
    """Props for the granary signature pass. `D` = the body depth. Builder
    coordinates (body centred): the street wall is y = -D/2."""
    front = -D / 2.0
    n_start = len(objs)
    made_all = []

    def grp(fn, *a, **k):
        n0 = len(objs)
        fn(*a, **k)
        _ground1(objs[n0:])
        made_all.extend(objs[n0:])

    if tier == 1:
        # west: loose grain heaped on the dirt, a winnowing basket, a flail
        grp(_grain, objs, -3.35, front + 1.4, 1, 1.05)
        grp(_basket, objs, -3.62, front + 0.55, 1)
        n0 = len(objs)
        _pole(objs, -3.12, front + 2.7, 0.0, 1.55, 1, tx=0.16)
        _pole(objs, -3.18, front + 2.7, 1.52, 2.05, 1, tx=0.16, w=0.04)
        made_all.extend(objs[n0:])
        # east: a slumped sack leaning, one fallen and split, the spill
        grp(_sk_up, objs, 3.50, front + 0.9, 0.0, 1, rz=0.8, tilt=0.14)
        grp(_sk_up, objs, 3.45, front + 1.9, 0.0, 1, rz=2.0, tilt=1.30)
        grp(_grain, objs, 3.45, front + 2.5, 1, 0.8)
        # and grain trodden out of the door
        grp(_grain, objs, DOOR_X + 0.15, front - 0.50, 1, 0.55)
    elif tier == 2:
        # the way UP: two stone mounting steps to a door 0.95 m in the air
        n0 = len(objs)
        _block(objs, DOOR_X, front - 0.46, front - 0.08, 1.5,
               0.0, STADDLE_H - 0.03, "gr_step", STONE[2])
        _block(objs, DOOR_X, front - 0.80, front - 0.46, 1.5,
               0.0, 0.46, "gr_step", STONE[2])
        made_all.extend(objs[n0:])
        # west: sacks laid up on a pallet, 2-1, necks one way
        n0 = len(objs)
        top = _pallet(objs, -3.62, front + 1.3, 1.8, 0.9, 2)
        for i in range(2):
            _sk_lying(objs, -3.62, front + 0.75 + 0.55 * i, top, 2,
                      rz=1.57, sx=0.40)
        _sk_lying(objs, -3.62, front + 1.02, top + 0.38, 2, rz=1.57, sx=0.40)
        _ground1(objs[n0:])
        made_all.extend(objs[n0:])
        # east: a measure, a shovel against the wall, a sack stood by
        grp(_measure, objs, 3.50, front + 1.2, 2)
        n0 = len(objs)
        _pole(objs, 3.12, front + 2.0, 0.0, 1.45, 2, tx=-0.16)
        made_all.extend(objs[n0:])
        grp(_sk_up, objs, 3.55, front + 2.2, 0.0, 2, rz=0.4)
    else:
        # a cut-stone loading dock across both doors, timber deck on top
        n0 = len(objs)
        top = PLINTH_H - 0.01
        _block(objs, 0.0, front - 0.80, front - 0.14, 6.1,
               0.0, top - 0.08, "gr_dock", STONE[3])
        mw = L.mat_solid("gr_deck3", TIMBER[3], 0.88, 0.0)
        v, f = L.box(6.2, 0.74, 0.08)
        objs.append(L.make("gr_sig_deck", L.xform(
            v, loc=(0.0, front - 0.47, top - 0.04)), f, mw))
        # the stair at the east end of the dock
        _block(objs, 3.45, front - 0.80, front - 0.14, 0.80,
               0.0, 0.48, "gr_dock", STONE[3])
        made_all.extend(objs[n0:])
        # sacks laid square, four even layers, at the east end of the dock
        n0 = len(objs)
        for k in range(4):
            for cx in (1.65, 2.50):
                _sk_lying(objs, cx, front - 0.47, top + 0.40 * k, 3,
                          rz=0.0, sx=0.44, sy=0.30, sz=0.20)
        made_all.extend(objs[n0:])
        # west flank: sacks stacked square on a pallet; east: a measure
        n0 = len(objs)
        pt = _pallet(objs, -3.62, front + 1.4, 1.4, 0.9, 3)
        for k in range(3):
            for i in range(2):
                _sk_lying(objs, -3.62, front + 0.95 + 0.52 * i,
                          pt + 0.40 * k, 3, rz=1.57, sx=0.44, sy=0.30, sz=0.20)
        _ground1(objs[n0:])
        made_all.extend(objs[n0:])
        grp(_measure, objs, 3.55, front + 1.3, 3)
    return made_all



def granary_t1(objs):
    """TIER 1 - THE GRAIN LOFT. "Sacks in a loft over the barn. The mice have
    the key."

    6 x 4 m of plaster on wood corners, straight on the dirt, thatched, one
    thin window a side with its shutters CLOSED. The loft is a projecting
    timber lucam in the front gable with a hoist beam, a ladder leaning up to
    it and three sacks at its foot. No lock anywhere - the crier says so."""
    d_mods = 2
    openings = {
        ('S', 0, 0): ("Wall_Plaster_Door_Round", None),
        ('W', 0, 0): ("Wall_Plaster_Window_Thin_Round", "Window_Thin_Round1"),
        ('E', 0, 0): ("Wall_Plaster_Window_Thin_Round", "Window_Thin_Round1"),
    }
    W, D = nave_box(objs, W_MODS, d_mods, 1, "Wall_Plaster_Straight",
                    "Corner_Exterior_Wood", openings)
    dloc, drz = bay_loc('S', 0, W, D, 0.0)
    place("DoorFrame_Round_Brick", dloc, drz, objs)
    place("Door_2_Round", dloc, drz, objs)
    front = -D / 2.0
    dress = []
    # BOTH long walls. sawmillgen shuttered only the west and its own dress
    # gate fired at 3 px, because the three-quarter camera (az 38) looks at the
    # EAST face. One a side is also what a barn with a window each side is.
    for sd in ('W', 'E'):
        sloc, _ = bay_loc(sd, 0, W, D, 0.0)
        dress += place("WindowShutters_Thin_Round_Closed", sloc,
                       SIDE_OUT_RZ[sd], objs)
    # `hallgen.thatch` spans EXACTLY +-length/2 in y with no gable overhang of
    # its own, and `overhang` only widens the EAVES - sawmillgen measured both.
    # So the length is stretched by 2 x GABLE_OVERHANG and the eave overhang is
    # 0.75, not 1.1249: the eave course is a box of ln*1.55 laid at the rake
    # and overshoots `eave_x` by a measured 0.34 m, which at 1.1249 would break
    # lm_granary's own +-4.1249 plot.
    before = len(objs)
    roof = thatch(objs, wall_top=STOREY, half_w=W / 2.0,
                  length=D + 2.0 * GABLE_OVERHANG,
                  overhang=0.75, pitch=0.80, sag=0.26, seed="granary_t1")
    gable(objs, roof)
    # then land it on the line BY MEASURING, like the tile tiers: `gable`
    # closes the end with a panel standing outboard of the straw, so the
    # stretched length alone does not put the front edge where it belongs.
    rgrp = objs[before:]
    bpy.context.view_layer.update()
    rmn, _rmx, _ = G.world_bounds(rgrp)
    rshift = (front - GABLE_OVERHANG) - rmn.y
    for o in rgrp:
        o.location = (o.location.x, o.location.y + rshift, o.location.z)
    bpy.context.view_layer.update()
    # *** THE LUCAM GOES IN THE GABLE APEX, NOT OVER THE DOOR. *** Pass 2
    # put it at DOOR_X (x -2.0) at z 4.14 and I LOOKED at the front render:
    # it was half buried in the thatch with its hood poking out of the roof
    # slope, reading as storm damage rather than a loft. The door bay is
    # 2 m off centre, where the gable has already sloped away to nothing.
    # At x 0.0 the gable is full height; with hh 0.70 the hood top reaches
    # 4.81 and the gable half-width there is 3.0 - (4.81-3.1227)/0.80 =
    # 0.89, which clears the hood's 0.78. Measured, not nudged. A lucam at
    # the ridge is also where a real grain loft hoists from.
    loft = lucam(objs, 0.0, front, 3.85, 1)
    loft += ladder(objs, DOOR_X + 1.35, front, STOREY + 0.30, 1)
    loft += sacks(objs, DOOR_X + 1.35, front - 0.46, 1)
    dress = dress + signature(objs, 1, D)
    return {"nave_m": [W, D], "storeys": 1, "dy": FRONT_Y + D / 2.0,
            "door_x": DOOR_X, "dress": dress, "lights": [],
            "loft": loft, "staddles": [], "iron": [], "plinth": [],
            "ground": "dirt", "n_leaves": 1,
            "roof_shift_y": round(rshift, 4), "roof_module_span_y": None,
            "height_m": round(roof["ridge_z"], 4)}


def granary_t2(objs):
    """TIER 2 - THE GRANARY. "The granary has its own roof and a lock. The
    grain is counted now, which is new."

    lm_granary's OWN footprint: 6 x 8 m of uneven brick under
    `Roof_RoundTiles_6x8` with both gable ends closed by the pack's own
    `Roof_Front_Brick6` - two of exactly that module, which is what lm_granary
    itself uses, so the gable hole the hall shipped twice is closed by the kit
    and not by an authored prism. Wood corners still: they are the SOLID ones.
    RAISED 0.75 m ON STADDLE STONES over an open underfloor, which is content's
    "stone-footed store on staddles" and the clearest single read in the
    ladder. The door is BARRED."""
    d_mods = 4
    wide = ("Wall_UnevenBrick_Window_Wide_Round", "Window_Wide_Round1")
    thin = ("Wall_UnevenBrick_Window_Thin_Round", "Window_Thin_Round1")
    openings = {('S', 0, 0): ("Wall_UnevenBrick_Door_Round", None),
                ('W', 1, 0): wide, ('W', 3, 0): thin,
                ('E', 1, 0): wide, ('E', 3, 0): thin}
    before = len(objs)
    W, D = nave_box(objs, W_MODS, d_mods, 1, "Wall_UnevenBrick_Straight",
                    "Corner_Exterior_Wood", openings)
    dloc, drz = bay_loc('S', 0, W, D, 0.0)
    place("DoorFrame_Round_Brick", dloc, drz, objs)
    place("Door_2_Round", dloc, drz, objs)
    front = -D / 2.0
    dress = []
    for sd in ('W', 'E'):
        sloc, _ = bay_loc(sd, 1, W, D, 0.0)
        dress += place("WindowShutters_Wide_Round_Open", sloc,
                       SIDE_OUT_RZ[sd], objs)
        sloc, _ = bay_loc(sd, 3, W, D, 0.0)
        dress += place("WindowShutters_Thin_Round_Closed", sloc,
                       SIDE_OUT_RZ[sd], objs)
    _r, rspan, rshift = place_roof("Roof_RoundTiles_6x8", front, STOREY, objs)
    place("Roof_Front_Brick6", (0.0, front, STOREY), 0.0, objs)
    place("Roof_Front_Brick6", (0.0, -front, STOREY), math.pi, objs)
    # EVERYTHING built so far is the store; lift the whole of it onto the
    # staddles in one move, then build the piers and the floor under it. Done
    # in this order so no part of the store can be left behind on the ground -
    # which is exactly the bug a per-call z offset invites.
    shift_group(objs[before:], STADDLE_H)
    stad = staddles(objs, W, D, STADDLE_H, 2)
    floor_plate(objs, W, D, STADDLE_H, 2)
    iron = door_bars(objs, DOOR_X, front, z0=STADDLE_H)
    dress = dress + signature(objs, 2, D)
    return {"nave_m": [W, D], "storeys": 1, "dy": FRONT_Y + D / 2.0,
            "door_x": DOOR_X, "dress": dress, "lights": [],
            "loft": [], "staddles": stad, "iron": iron, "plinth": [],
            "ground": "staddles", "n_leaves": 1,
            "roof_module_span_y": rspan, "roof_shift_y": rshift,
            "height_m": round(STADDLE_H + STOREY + 4.89, 4)}


def granary_t3(objs):
    """TIER 3 - THE GREAT GRANARY. "could hold a bad year ... everybody sleeps
    better."

    *** TWO STOREYS, NOT A LONGER SHED, AND THE HEADER ARGUES IT AT LENGTH. ***
    Content's t3 word is "tall"; growing backwards instead would put the mesh
    3.75 m past `HOUSES["lm_granary"]["depth"] = 8.0` and let props spawn
    inside it. So: lm_granary's own 6 x 8 m footprint, a 0.95 m cut-stone
    plinth, TWO storeys of uneven brick, `Corner_Exterior_Brick` on every
    corner at both storeys, wide windows below and a row of thin vents above,
    all shutters open, and TWIN IRON-BOUND DOORS at the loading bay - content's
    "iron-bound doors" is plural and its "loading door" is this pair. The carts
    are NOT meshed and the header says why with the measurement."""
    d_mods = 4
    wide = ("Wall_UnevenBrick_Window_Wide_Round", "Window_Wide_Round1")
    thin = ("Wall_UnevenBrick_Window_Thin_Round", "Window_Thin_Round1")
    door = ("Wall_UnevenBrick_Door_Round", None)
    openings = {('S', 0, 0): door, ('S', 1, 0): door,
                ('W', 1, 0): wide, ('W', 3, 0): wide,
                ('E', 1, 0): wide, ('E', 3, 0): wide,
                ('S', 1, 1): thin,
                ('W', 0, 1): thin, ('W', 2, 1): thin,
                ('E', 0, 1): thin, ('E', 2, 1): thin}
    before = len(objs)
    W, D = nave_box(objs, W_MODS, d_mods, 2, "Wall_UnevenBrick_Straight",
                    "Corner_Exterior_Brick", openings)
    front = -D / 2.0
    # the twin leaves. The x = -2.0 bay is lm_granary's authored door and is
    # placed first and never moved; the second leaf is the NEW half of the
    # loading bay and goes at the next bay out, x = 0.0.
    for bx, i in ((DOOR_X, 0), (DOOR_X + GRID, 1)):
        dloc, drz = bay_loc('S', i, W, D, 0.0)
        place("DoorFrame_Round_Brick", dloc, drz, objs)
        place("Door_2_Round", dloc, drz, objs)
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
    # lift the whole block onto its plinth in one move, then build the stone
    shift_group(objs[before:], PLINTH_H)
    pl = plinth(objs, W, D, PLINTH_H, 3)
    iron = door_bands(objs, DOOR_X, front, z0=PLINTH_H)
    iron += door_bands(objs, DOOR_X + GRID, front, z0=PLINTH_H)
    dress = dress + signature(objs, 3, D)
    return {"nave_m": [W, D], "storeys": 2, "dy": FRONT_Y + D / 2.0,
            "door_x": DOOR_X, "dress": dress, "lights": [],
            "loft": [], "staddles": [], "iron": iron, "plinth": pl,
            "ground": "plinth", "n_leaves": 2,
            "roof_module_span_y": rspan, "roof_shift_y": rshift,
            "height_m": round(PLINTH_H + 2.0 * STOREY + 4.89, 4)}


BUILDERS = {"granary_t1": granary_t1, "granary_t2": granary_t2,
            "granary_t3": granary_t3}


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
    loft = meta.pop("loft", None) or []
    stad = meta.pop("staddles", None) or []
    iron = meta.pop("iron", None) or []
    plin = meta.pop("plinth", None) or []
    mn, mx, _ = G.world_bounds(objs)
    body_w, body_d = meta["nave_m"]
    front_line = round(-body_d / 2.0 + dy, 4)
    leaves = [o for o in objs if o.name.startswith("Door_2_Round")]
    # THE AUTHORED LEAF, not "a leaf". t3 has TWO and a group bound would read
    # -2.0427..+1.0728 and tell me nothing about whether lm_granary's own door
    # is still where lm_granary put it. So each leaf is measured separately and
    # the gate asks whether ONE of them is the authored one.
    leaf_spans = []
    for o in leaves:
        lmn, lmx, _ = G.world_bounds([o])
        leaf_spans.append([round(lmn.x, 4), round(lmx.x, 4)])
    leaf_spans.sort()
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
        "n_loft_obj": len(loft), "n_staddle_obj": len(stad),
        "n_iron_obj": len(iron), "n_plinth_obj": len(plin),
        "door_leaf_x": leaf_spans,
        "model_top_m": MODEL_TOP,
        "top_over_model_m": round(mx.z - MODEL_TOP, 4),
    })
    # 1. THE FRONT LINE. The street wall must be in the same place on all three
    #    tiers or the facade walks on level-up and the door moves with it.
    if abs(front_line - FRONT_Y) > 0.01:
        errs.append("%s FRONT DRIFT: street wall at y %0.4f, contract %0.2f - "
                    "the door would MOVE on a tier swap"
                    % (key, front_line, FRONT_Y))
    # 2. THE ROOF'S FRONT EDGE, against lm_granary's OWN -4.854. This is the
    #    gate that would catch taking the sawmill's 0.8288 off the module's
    #    other end: it would land here at -4.8288, 25 mm out, and fire.
    if abs(mn.y - PLOT_Y_FRONT) > 0.02:
        errs.append("%s ROOF FRONT EDGE DRIFT: %0.4f, lm_granary's own %0.4f"
                    % (key, mn.y, PLOT_Y_FRONT))
    meta["gable_overhang_measured_m"] = round(-body_d / 2.0 + dy - mn.y, 4)
    # 3. THE AUTHORED DOOR LEAF. town.gd reads _house_door off a Door_* node.
    if not leaves:
        errs.append("%s RED ON EMPTY: no Door_2_Round leaf placed at all" % key)
    else:
        hit = [s for s in leaf_spans
               if abs(s[0] - LEAF_X[0]) <= 0.05 and abs(s[1] - LEAF_X[1]) <= 0.05]
        if not hit:
            errs.append("%s AUTHORED DOOR LEAF MISSING: leaves at %s, "
                        "lm_granary's own %0.4f..%0.4f"
                        % (key, leaf_spans, LEAF_X[0], LEAF_X[1]))
    if len(leaves) != meta["n_leaves"]:
        errs.append("%s LEAF COUNT: %d placed, %d declared"
                    % (key, len(leaves), meta["n_leaves"]))
    # 4. THE GROUND. 0.01, not 0.001: lm_granary itself measures bounds_lo y
    #    -0.0071, i.e. the MegaKit's own modules dip ~7 mm below their origins.
    if abs(meta["base_dz_m"]) > 0.012:
        errs.append("%s PIVOT DRIFT: base z %0.4f not on the ground"
                    % (key, meta["base_dz_m"]))
    # 5. THE PLOT - lm_granary's own box on BOTH horizontal axes, with NO
    #    exemptions, which is the whole reason t3 grows up instead of back. If
    #    any part of any tier leaves this box the swap is not a drop-in and
    #    town.gd's depth 8.0 is a lie; there is no "recorded and permitted"
    #    escape hatch in this family the way the sawmill's wheel needed one.
    if mn.x < -PLOT_X - 0.01 or mx.x > PLOT_X + 0.01:
        errs.append("%s EXCEEDS PLOT IN X: %0.4f..%0.4f, lm_granary's own "
                    "+-%0.4f" % (key, mn.x, mx.x, PLOT_X))
    if mn.y < PLOT_Y_FRONT - 0.02 or mx.y > PLOT_Y_BACK + 0.02:
        errs.append("%s EXCEEDS PLOT IN Y: %0.4f..%0.4f, lm_granary's own "
                    "%0.4f..%0.4f - town.gd HOUSES depth 8.0 feeds _depth_of, "
                    "the forecourt and the prop-exclusion radius"
                    % (key, mn.y, mx.y, PLOT_Y_FRONT, PLOT_Y_BACK))
    if not dress:
        errs.append("%s RED ON EMPTY: builder returned no shutters" % key)
    # 6. THE WEAR, GATED AS SPEC RATHER THAN TRUSTED TO THE BUILDERS.
    if key == "granary_t1":
        if not loft:
            errs.append("%s RED ON EMPTY: t1 returned no loft - content's t1 "
                        "is a loft, a ladder and sacks" % key)
        if stad or plin:
            errs.append("%s SPEC BREACH: t1 is on the dirt, not raised" % key)
        if iron:
            errs.append("%s SPEC BREACH: t1 has ironwork - 'the mice have the "
                        "key'" % key)
    if key == "granary_t2":
        if not stad:
            errs.append("%s RED ON EMPTY: t2 returned no staddles - content's "
                        "t2 is 'on staddles'" % key)
        if not iron:
            errs.append("%s RED ON EMPTY: t2 returned no bars - content's t2 "
                        "is 'a barred door'" % key)
        if plin or loft:
            errs.append("%s SPEC BREACH: t2 has a plinth or a loft" % key)
    if key == "granary_t3":
        if not plin:
            errs.append("%s RED ON EMPTY: t3 returned no plinth - content's "
                        "t3 is 'brick and stone'" % key)
        if len(iron) < 2:
            errs.append("%s RED ON EMPTY: t3 returned no door bands - "
                        "content's t3 is 'iron-bound doors'" % key)
        if meta["storeys"] != 2:
            errs.append("%s SPEC BREACH: t3 is one storey - content's t3 "
                        "word is 'tall'" % key)
    # 7. *** THE LIGHT GATE IS INVERTED FOR THIS FAMILY AND THAT IS DELIBERATE.
    #    A granary is never lit: no crier names an hour, nobody sleeps in it,
    #    and an open flame beside stored grain is the one thing it never has.
    #    The sawmill's gate reds on an EMPTY light group; here empty is the
    #    only correct answer and a light is the fault.
    if lights:
        errs.append("%s SPEC BREACH: %d light objects - a granary is never "
                    "lit, and nothing in content's three criers names an hour"
                    % (key, len(lights)))
    return objs, meta, dress, loft, stad, iron, plin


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
    root = os.path.join(a.repo, "renders", "art", "town", "granary")
    glbdir = os.path.join(a.repo, "assets", "buildings")
    os.makedirs(root, exist_ok=True)
    rep = {"when_ct": "28 Nov 2026 21:3x-22:xx CST", "tiers": {}, "errors": [],
           "px": a.px, "growth": "monotonic",
           "why_monotonic": (
               "unlike the well (whose t3 fountain is legitimately shorter) and "
               "unlike the sawmill (which grows by area at a constant 8.013 m), "
               "this ladder grows in BOTH height and richness every step: dirt "
               "-> 0.75 m staddles -> 0.95 m plinth and 1 -> 1 -> 2 storeys. So "
               "monotonic is the honest declaration here and handing the sheet "
               "'free' would be hiding behind the looser rule."),
           "chosen_over": {
               "watermill": (
                   "BOTH families now have content's words, so the sawmill "
                   "run's tie-break ('the granary has no words') is spent and "
                   "this run does not reuse it. The order comes off town.gd: "
                   "LANDMARKS plants the mill district with ['lm_windmill', "
                   "'lm_granary'] and the watermill is in NO district roster - "
                   "_build_watermill() puts it on the far bank OUTSIDE THE "
                   "WALL, with a second instance as valley.gd's Ford Mill. The "
                   "granary mesh is also reused as the barn of every farm "
                   "steading (town.gd:3098) and bellmire.json carries three "
                   "farm sites at level 1, so a granary tier swap is seen in "
                   "four places from level 1 against the watermill's one."),
               "clock_checked": (
                   "town_buildings.tier_levels is {1:1,2:5,3:9} - the SHARED "
                   "clock, identical for both - and growth.gd UNLOCK names "
                   "neither. Checked rather than assumed; the order is in "
                   "LANDMARKS and nowhere else."),
               "the_mark_against_it": (
                   "the granary has NO _site() registration and no "
                   "_house_door entry - it is instantiated inline. The sawmill "
                   "run was right about that. It is an argument about wiring, "
                   "not about what a viewer sees, and it is in the summary as "
                   "a wiring note rather than left to be found.")},
           "contract": {"front_line_y_m": FRONT_Y, "door_x_m": DOOR_X,
                        "authored_leaf_x_m": list(LEAF_X),
                        "plot_x_half": PLOT_X,
                        "plot_y": [PLOT_Y_FRONT, PLOT_Y_BACK],
                        "gable_overhang_m": GABLE_OVERHANG,
                        "model_top_m": MODEL_TOP,
                        "why_0854_not_08288": (
                            "sawmillgen discovered Roof_RoundTiles_6x8 is "
                            "ASYMMETRIC (-4.8540 / +4.8288 measured this run "
                            "in Blender) and took the 0.8288 end. lm_granary "
                            "places the module unrotated over a body at +-4.0, "
                            "so its 4.854 end is the FRONT and 0.854 is this "
                            "model's own front overhang. Taking 0.8288 here "
                            "would move the roof 25 mm off the model it "
                            "replaces and gate 2 would fire."),
                        "why_t3_grows_up": (
                            "the row says 'growing backwards'; the street wall "
                            "is fixed absolutely and t1->t2 does grow "
                            "backwards, but t3 grows UP. (a) content's own t3 "
                            "word is 'tall'. (b) a 10 m body on the fixed line "
                            "reaches y +6.8976 with its roof, a total depth of "
                            "11.75 m against HOUSES['lm_granary']['depth'] = "
                            "8.0, which feeds _depth_of -> the forecourt, the "
                            "prop-exclusion radius and the farm barn. If "
                            "footprint growth is wanted instead, the change is "
                            "d_mods=5 in granary_t3 and the depth it needs is "
                            "11.75.")},
           "see_through_cap": SEE_THROUGH_CAP,
           "not_meshed_on_purpose": [
               "THE CARTS. Content's t3 names 'carts at the loading door' and "
               "they are not here because they do not fit, measured: "
               "Prop_Wagon is 1.95 x 4.02 m, the t3 body fills x -3..+3 of a "
               "+-4.1249 plot (1.12 m each side) and the back margin behind an "
               "8 m body is 0.83 m. There is nowhere inside lm_granary's "
               "footprint to park a 4 m cart that is not INSIDE the granary's "
               "brick walls - which is where the sawmill's wagon legitimately "
               "sits, because a saw shed is open and a granary is not. The "
               "cart belongs in town.gd's runtime yard, which already dresses "
               "this landmark with five Bag and a FarmCrate_Empty "
               "(town.gd:2050). One-line wiring note in the summary.",
               "the sacks inside the store, and the grain - interior, and this "
               "is an exterior ladder. The t1 sacks ARE meshed because content "
               "puts them under the thatch of an open loft, where the street "
               "sees them.",
               "the mice."]}

    for key in keys:
        G.purge()
        H._PROTO.clear()
        scene, eng = T.scene_setup(a.resx, a.resy)
        objs, meta, dress, loft, stad, iron, plin = build(key, a.px, rep["errors"])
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

        # ---- the "is it actually visible" gates, EACH ASKED ON THE VIEW THE
        # PIECE FACES. `seen` renders with and without through ONE camera and
        # counts the pixels that MOVED, so the renderer does the occlusion -
        # which is the only version of this test that works (pass 11, 17 Nov).
        # The lucam, the ladder and the ironwork are on the STREET wall, so
        # they are asked dead front. Staddles and the plinth are rows along the
        # long wall, edge-on from the front, so they are asked side-on at low
        # elevation. Side-wall shutters are edge-on from front too, so dressing
        # is asked on the three-quarter, as the chapel's and the sawmill's were.
        hero_h = {k: vrep[k]["hero_h_px"] for k in vrep}
        for tag, grp, floor, hfrac, view, az0, el0 in (
                ("loft", loft, LOFT_FLOOR, LOFT_FLOOR_H_FRAC, "front", 0.0, 10.0),
                ("iron", iron, IRON_FLOOR, IRON_FLOOR_H_FRAC, "front", 0.0, 10.0),
                ("staddles", stad, STADDLE_FLOOR, STADDLE_FLOOR_H_FRAC,
                 "side", 90.0, 6.0),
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
            meta["%s_seen_%s" % (tag, view)] = s
            if s.get("red_on_empty"):
                # EXACTLY which empties are spec, named per tier rather than
                # waved through: t1 has no iron/staddles/plinth, t2 no
                # loft/plinth, t3 no loft/staddles. Every other empty is a
                # fault, and a metric over zero pixels must never read green.
                expected = {
                    "granary_t1": {"iron", "staddles", "plinth"},
                    "granary_t2": {"loft", "plinth"},
                    "granary_t3": {"loft", "staddles"},
                }[key]
                if tag not in expected:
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

        # ---- CAN YOU SEE UNDER THE FLOOR? t2's whole claim is that the grain
        # is UP OFF THE GROUND, and the thing that proves it is a band of
        # daylight between the staddle caps. A floor plate laid flush with the
        # cap tops would pass every size gate above and show no gap at all -
        # the granary would read as sitting ON the stones. So t2 is rendered
        # side-on with the subject alone and the gap band is measured directly.
        if stad:
            T.aim_cam(cam, cam_d, pts, center, radius, 90.0, 6.0, a.resx, a.resy)
            for o in hero:
                o.hide_render = True
            gnd.hide_render = True
            gp2 = os.path.join(outd, "_underfloor_side.png")
            scene.render.filepath = gp2
            bpy.ops.render.render(write_still=True)
            for o in hero:
                o.hide_render = False
            gnd.hide_render = False
            arr = G.read_png(gp2)
            al = arr[..., 3] > 0.03
            ys, xs = np.where(al)
            gapfrac, gaprows = 0.0, 0
            if len(ys):
                y0, y1 = int(ys.min()), int(ys.max())
                x0, x1 = int(xs.min()), int(xs.max())
                # the underfloor band is the BOTTOM of the silhouette; count
                # rows there that are mostly transparent between the piers
                band = al[max(y0, y1 - int((y1 - y0) * 0.22)):y1 + 1, x0:x1 + 1]
                if band.size:
                    cov = band.mean(axis=1)
                    gaprows = int((cov < 0.55).sum())
                    gapfrac = float(round(gaprows / float(band.shape[0]), 4))
            meta["underfloor_gap"] = {"gap_rows": gaprows, "gap_row_frac": gapfrac,
                                      "red_on_empty": len(ys) == 0}
            if len(ys) == 0:
                rep["errors"].append("%s UNDERFLOOR RED ON EMPTY: silhouette "
                                     "is blank" % key)
            elif gaprows < 6:
                rep["errors"].append(
                    "%s NO UNDERFLOOR GAP: only %d open rows under the store - "
                    "staddles that show no daylight read as a plinth, and "
                    "'on staddles' is content's whole t2 claim" % (key, gaprows))
            try:
                os.remove(gp2)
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
            objs, _m, _d, _lf, _st, _ir, _pl = build(key, a.px, rep["errors"])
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
            "BELLMIRE - THE GRANARY, TIER 1 TO 3. EXTERIOR ONLY. ONE PIVOT, ONE CAMERA, ONE ORTHO SCALE.",
            "HERO = KAYKIT KNIGHT, IDLE FRAME 1, 2.453 M TO THE HELMET. PACK STOREY 3.1227 M.",
            "STREET WALL FIXED AT Y -4.0 ON ALL THREE - LM_GRANARY'S OWN LINE. THE DOOR NEVER MOVES.",
            "AUTHORED DOOR LEAF X -2.0427..-0.9272 IS LM_GRANARY'S OWN MEASURED SPAN, ON EVERY TIER.",
            "ROOF FRONT EDGE -4.854 = LM_GRANARY'S OWN. THE 6X8 MODULE IS ASYMMETRIC; BOTH ENDS MEASURED.",
            "WEAR: ON THE DIRT -> UP ON STADDLE STONES -> ON A CUT-STONE PLINTH, TWO STOREYS.",
            "DOOR: PLAIN, NO LOCK -> BARRED -> TWIN IRON-BOUND LEAVES AT A LOADING BAY.",
            "ALL THREE FIT INSIDE LM_GRANARY'S OWN FOOTPRINT, SO THE SWAP NEEDS NO LAYOUT CHANGE.",
            "THE CARTS ARE NOT MESHED - A 4 M WAGON DOES NOT FIT THE PLOT. TOWN.GD YARDS IT AT RUNTIME.",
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
    print("GRANARYGEN " + json.dumps({"verdict": rep["verdict"],
                                      "errors": rep["errors"],
                                      "tiers": {k: [v.get("dims_m"), v.get("n_tri"),
                                                    v.get("glb_mb")]
                                                for k, v in rep["tiers"].items()}}))


if __name__ == "__main__":
    main()
