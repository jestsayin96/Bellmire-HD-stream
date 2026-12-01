"""wallgen - THE TOWN WALL TIER LADDER (t1 palisade / t2 rubble+hoard / t3 ashlar).

WHY THE WALL. Sixteen `town_*_t1/t2/t3` families ship and all sixteen are
BUILDINGS - things a viewer sees one of. The wall is the only thing on the
screen a viewer sees ALL of, at every framing, from every angle, because it
closes the horizon behind every other building. `town.gd:_build_wall` draws it
as a MultiMesh of DEFAULT BoxMesh blocks with a `_stone()` override and two
small boxes for merlons - IDENTICAL at town level 1 and level 12. Standing
order 1 says the town is what viewers see 24/7 and must visibly grow; the
largest silhouette in the shot has never grown at all.

*** THE ENGINE'S ENVELOPE IS THE SPEC, AND I MEASURED IT RATHER THAN READ IT.
`_build_wall` instances `BoxMesh.new()` - no `size` set - through
    basis.scaled_local(Vector3(L, hi - lo, WALL_T))
with basis = Basis(Vector3.UP, yaw), L = chord + 0.25, WALL_T = 1.6,
hi = max(terrain) + WALL_H(5.0), lo = min(terrain) - 1.0.
A DEFAULT BoxMesh IS NOT DOCUMENTED IN town.gd AND THE WHOLE SPEC RESTS ON IT,
so on 29 Nov 10:40 CT I took the Godot lock for 15 seconds and printed it:
    BOXMESH_DEFAULT_SIZE=(1.0, 1.0, 1.0)
    BOXMESH_AABB=[P: (-0.5, -0.5, -0.5), S: (1.0, 1.0, 1.0)]
A factor of two there would have shipped a wall twice the right size with every
picture in this delivery still looking correct, because every render here is of
MY geometry at MY scale. That is the one number no render of mine could catch.

SO: AUTHOR IN WORLD METRES, EXPORT WITH THE INVERSE SCALE BAKED IN.
Design space is x -1.625..1.625 (along the wall), y -0.8..0.8 (thickness),
z -1.0..5.0 (up; terrain at z=0, so 1 m is buried and 5 m stands).
Export divides by (NOM_L, WALL_T, NOM_H) = (3.25, 1.6, 6.0) about the box
CENTRE (z 2.0), so the exported mesh fills [-0.5,0.5]^3 and the engine's
existing transform puts it back in metres with NO town.gd arithmetic changed.
Blender X -> Godot X (length), Blender Z -> Godot Y (up), Blender Y -> Godot Z
(thickness): the glTF axis convention, asserted by the reconstruction gate
below rather than assumed.

NOTHING LEAVES THE ENVELOPE. The footprint, the nav and the collision are not
mine and standing order 1 is a footprint order - so every vertex stays inside
the block the engine already draws. The tiers differ in what fills it, never in
what it occupies.

*** THE STRETCH IS REAL AND I MEASURED ITS RANGE RATHER THAN HOPING.
L is not constant: the ellipse is sampled at EQUAL PARAMETER t, not equal arc,
so the chord runs from ~az*dt to ~ax*dt. `_L_SPREAD` below walks the real
sampling for a range of plot spreads and reports min/mean/max. The detail is
therefore chosen to SURVIVE an x-stretch of that range: upright stakes, posts
and merlons only widen, which no eye reads at stream distance. A carved relief
or a round arch would NOT survive it and is deliberately absent.
Vertical stretch is the terrain delta (hi-lo = 6.0 + |ha-hb|), which I cannot
measure from Blender - it needs town.gd's own `height_at`. NAMED, NOT HIDDEN:
see "WHAT THIS PROOF DOES NOT COVER" in the report.

WEAR IS THE WHOLE POINT (Mr. E's art rule 2), AND IT IS THE VALUE LADDER:
  t1  dark, make-do   - split stakes, uneven sharpened tops, earth bank, lashed
                        rails. Tops reach 4.3, not 5.0: a palisade IS lower.
  t2  mid, improving  - undressed rubble to 2.6 with a coping, a timber hoard
                        above, one pale new patch stone and one brace.
  t3  bright, new     - eight coursed ashlar lifts, a projecting string course,
                        proper crenellations whose merlon tops reach 5.0.
Tier 1 dark and tier 3 bright is the read that survives stream distance, where
hue and detail are both gone and only value is left.
"""
import argparse, json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy, numpy as np
from mathutils import Matrix, Vector

import lordgen as G
import lordlib as L
import townlib as T

W5 = r"C:\hd adventure\bellmire-art"
NOM_L, WALL_T, NOM_H = 3.25, 1.6, 6.0      # the engine's nominal scale
Z_LO, Z_HI = -1.0, 5.0                     # design z: buried .. wall top
Z_MID = (Z_LO + Z_HI) * 0.5                # 2.0 - the box centre
HX = NOM_L * 0.5
HY = WALL_T * 0.5
ORDER = ("t1", "t2", "t3")
CANON = {
    "t1": ("Stake Wall", "a palisade of split logs on an earth bank, lashed, tops cut to a point"),
    "t2": ("Rubble and Hoard", "undressed stone to the walk, a timber hoard above, one stone replaced"),
    "t3": ("Cut Stone", "eight coursed lifts, a string course, crenellations"),
}
CREN_Z = 4.05        # the embrasure floor: solidity is measured BELOW this


# --------------------------------------------------------------- accumulators
class Acc:
    def __init__(self):
        self.v, self.f = [], []

    def add(self, vf, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
        v, f = vf
        v = L.xform(v, loc, rot, scale)
        o = len(self.v)
        self.v.extend(v)
        self.f.extend([tuple(i + o for i in ff) for ff in f])
        return self


def _rng(seed):
    s = [seed]

    def nxt():
        s[0] = (1103515245 * s[0] + 12345) & 0x7FFFFFFF
        return s[0] / float(0x7FFFFFFF)
    return nxt


def _lean_cap(h, rad, margin=0.045):
    """The largest |lean| (about X) whose TIP still sits inside the envelope.

    A leaning stake moves its tip in y by sin(lean)*(h+point) and carries its
    own radius with it. The first pass picked 7 degrees by taste; at the taller
    stakes that is already 0.70 of the 0.80 half-thickness and one more degree
    would have pushed a tip through the envelope gate. Solve it instead.
    """
    room = HY - margin - rad
    if room <= 0.0:
        return 0.0
    s = room / max(h + 0.34, 1e-6)
    return math.asin(max(-1.0, min(1.0, s)))



# ------------------------------------------------- THE SIGNATURE PASS (1 Dec)
# Every other building on the ladder now carries signature objects: things a
# viewer can point at and say "that is what I paid for". The wall was the last
# one without. WALL_SIG=0 rebuilds without them so the gate can measure what
# they add. EVERYTHING BELOW STAYS INSIDE THE ENGINE'S BOX (x +-1.625, y +-0.8,
# z -1..5): the footprint, nav and collision are not mine, and the gate asserts
# that footprint growth is zero.
SIG_ON = os.environ.get("WALL_SIG", "1") != "0"


def sig_t1():
    """A bucket on a peg, a bundle of spare stakes, a nailed tally board.
    THE SPARES ARE PALE: fresh-cut wood is the only new thing on a make-do
    wall, and it is leaning there waiting for the next stake to fail."""
    wood = L.mat_solid("wall_t1_sig_spares", (0.43, 0.35, 0.24), 0.9, 0.0)
    pail = L.mat_solid("wall_t1_sig_pail", (0.15, 0.115, 0.082), 0.92, 0.0)
    iron = L.mat_solid("wall_t1_sig_iron", (0.075, 0.072, 0.07), 0.6, 0.35)
    r = _rng(101)
    s = Acc()                                  # four spare stakes, one bundle
    for k, (dx, h) in enumerate(((0.00, 2.05), (0.17, 1.90), (0.34, 2.15), (0.51, 1.82))):
        lean = math.asin(0.30 / h)
        # positive X-rotation tips toward -y (outward) in this lib: MEASURED by the
        # envelope gate on the first build (y -0.937), so the lean is NEGATIVE.
        s.add(L.cone(0.075, 0.062, h, seg=6), loc=(0.82 + dx, -0.56, 0.50),
              rot=(-lean, 0, 0))
        s.add(L.cone(0.062, 0.012, 0.26, seg=6),
              loc=(0.82 + dx, -0.56 + math.sin(lean) * h, 0.50 + math.cos(lean) * h),
              rot=(-lean, 0, 0))
    s.add(L.box(0.68, 0.045, 0.06), loc=(1.07, -0.45, 1.30))       # the lashing
    b = Acc()                                  # a pail hung on a peg
    b.add(L.cone(0.215, 0.160, 0.36, seg=9), loc=(-1.10, -0.42, 1.18))
    b.add(L.cone(0.219, 0.219, 0.03, seg=9), loc=(-1.10, -0.42, 1.52))
    i = Acc()
    i.add(L.cone(0.034, 0.030, 0.42, seg=5), loc=(-1.10, -0.22, 1.82),
          rot=(math.radians(-90), 0, 0))                           # peg, into the stake
    i.add(L.box(0.40, 0.018, 0.018), loc=(-1.10, -0.42, 1.74))       # the bail
    i.add(L.box(0.018, 0.018, 0.22), loc=(-1.30, -0.42, 1.63))
    i.add(L.box(0.018, 0.018, 0.22), loc=(-0.90, -0.42, 1.63))
    for k in range(5):                                                # five tally strokes
        i.add(L.box(0.026, 0.02, 0.20), loc=(0.07 + k * 0.095, -0.272, 3.14),
              rot=(0, math.radians(-4.0), 0))
    s.add(L.box(0.62, 0.05, 0.34), loc=(0.30, -0.235, 3.14),         # tally board, fresh plank
          rot=(0, math.radians(-4.0), 0))
    return [("sig_spares", s, wood), ("sig_pail", b, pail), ("sig_iron", i, iron)]


def sig_t2():
    """Seen THROUGH the unboarded bay: a water barrel, a heap of throwing
    stones on the walk, an iron lantern hung from the upper wale. The rubble
    face itself is flush to the envelope so nothing can stand proud of it -
    the walk behind the hoard is the only room, and the open bay is the
    window onto it."""
    oak = L.mat_solid("wall_t2_sig_barrel", (0.20, 0.145, 0.09), 0.9, 0.0)
    ston = L.mat_solid("wall_t2_sig_stones", (0.50, 0.48, 0.43), 0.85, 0.0)
    iron = L.mat_solid("wall_t2_sig_iron", (0.07, 0.068, 0.066), 0.6, 0.35)
    r = _rng(202)
    br = Acc()
    br.add(L.cone(0.20, 0.25, 0.30, seg=10), loc=(1.18, -0.22, 2.69))
    br.add(L.cone(0.25, 0.20, 0.30, seg=10), loc=(1.18, -0.22, 2.99))
    br.add(L.cone(0.20, 0.20, 0.025, seg=10), loc=(1.18, -0.22, 3.29))   # lid
    st = Acc()
    for k in range(9):                                            # throwing stones
        x = 0.62 + (k % 3) * 0.17 + r() * 0.04
        yy = -0.20 + (k // 3) * 0.16 - 0.10
        z = 2.69 + 0.07 + (0.10 if k > 5 else 0.0)
        st.add(L.sphere(0.075 + r() * 0.02, 0.075, 0.065, seg=7, rings=5), loc=(x, yy, z))
    bk = br                                    # (same oak surface) a basket of throwing stones, hung in the bay
    bk.add(L.cone(0.14, 0.21, 0.26, seg=8), loc=(0.80, -0.40, 3.52))
    for k in range(6):
        bk.add(L.sphere(0.085, 0.085, 0.07, seg=7, rings=5),
               loc=(0.80 + (k % 3 - 1) * 0.10, -0.40 + (k // 3 - 0.5) * 0.12, 3.84))
    ir = Acc()
    ir.add(L.box(0.014, 0.014, 0.56), loc=(0.80, -0.40, 4.10))      # its rope, to the wale
    for zz in (2.84, 3.14):                                       # barrel hoops
        ir.add(L.cone(0.262, 0.262, 0.022, seg=10), loc=(1.18, -0.22, zz))
    ir.add(L.box(0.014, 0.014, 0.50), loc=(1.18 - 0.0, -0.40, 4.14))   # lantern chain
    ir.add(L.box(0.15, 0.15, 0.025), loc=(1.18, -0.40, 3.88))
    ir.add(L.box(0.15, 0.15, 0.025), loc=(1.18, -0.40, 3.70))
    for sx in (-0.065, 0.065):
        for sy in (-0.065, 0.065):
            ir.add(L.box(0.014, 0.014, 0.18), loc=(1.18 + sx, -0.40 + sy, 3.79))
    ir.add(L.cone(0.10, 0.02, 0.07, seg=4), loc=(1.18, -0.40, 3.90))
    return [("sig_barrel", br, oak), ("sig_stones", st, ston), ("sig_iron", ir, iron)]


def sig_t3():
    """A foundation plaque, an iron cresset in the crenel, ring-bolts. NEW IS
    NOT WORN: all of it is clean and square. The cresset stays under 4.95 so
    the tallest merlon cap still sets t3's top at exactly 5.00."""
    bronze = L.mat_solid("wall_t3_sig_plaque", (0.36, 0.25, 0.10), 0.35, 0.8)
    iron = L.mat_solid("wall_t3_sig_iron", (0.06, 0.06, 0.065), 0.5, 0.5)
    ember = L.mat_glow("wall_t3_sig_ember", (1.0, 0.45, 0.10), 3.0)
    pl = Acc()
    pl.add(L.box(0.54, 0.04, 0.34), loc=(0.0, -0.765, 1.62))        # the stone's plaque
    for sx in (-0.22, 0.22):
        for sz in (-0.12, 0.12):
            pl.add(L.box(0.035, 0.05, 0.035), loc=(sx, -0.765, 1.62 + sz))
    ir = Acc()
    cx = 0.50                                   # centre of the crenel x 0.285..0.715
    ir.add(L.cone(0.022, 0.022, 0.62, seg=6), loc=(cx, 0.0, CREN_Z))
    ir.add(L.cone(0.14, 0.08, 0.13, seg=8), loc=(cx, 0.0, CREN_Z + 0.58))
    ir.add(L.box(0.30, 0.04, 0.03), loc=(cx, 0.0, CREN_Z + 0.20))
    for xx in (-1.15, 1.15):                     # ring-bolts under the string course
        ir.add(L.box(0.09, 0.05, 0.09), loc=(xx, -0.77, 3.52))
    em = Acc()
    em.add(L.box(0.16, 0.16, 0.07), loc=(cx, 0.0, CREN_Z + 0.70))
    return [("sig_plaque", pl, bronze), ("sig_iron", ir, iron), ("sig_ember", em, ember)]


# ------------------------------------------------------------------ the tiers
def build_t1():
    """PALISADE, PATCHED AND MAKE-DO.

    FAULT 2 OF MY OWN 11:45 LIST: "t1's stakes are near-uniform in height with
    only slight jitter - it reads as a bought fence, not a make-do patched
    palisade." It did. The first pass jittered height by +-0.3 m and leaned two
    stakes of sixteen. Order 1 says wear is the WHOLE POINT of a tier-1
    building, so this pass:
      - three stakes GONE, leaving slits, and every slit BOARDED FROM BEHIND;
      - the height band widened from 3.70..4.30 to 3.22..4.30;
      - six stakes leaning, at angles solved against the envelope, not guessed;
      - four tops BROKEN OFF FLAT instead of sharpened;
      - two repair boards nailed across the outer face, and two shore poles
        propping the whole thing up off the bank.
    A GAP YOU CAN SEE THE SKY THROUGH IS A HOLE IN THE TOWN, NOT WEAR. Every
    missing stake is backed by a board on the inner face, so the wall still
    closes the horizon - which is the one job this mesh has.
    THE TALLEST STAKE IS PINNED AT 4.30 ON PURPOSE: it sets t1's top, and the
    tier ladder's whole read depends on t1 topping out below t3.
    """
    r = _rng(11)
    out = []
    dirt = L.mat_solid("wall_t1_earth", (0.20, 0.165, 0.125), 0.95, 0.0)
    wood = L.mat_solid("wall_t1_wood", (0.255, 0.205, 0.155), 0.92, 0.0)
    grey = L.mat_solid("wall_t1_patch", (0.196, 0.160, 0.122), 0.95, 0.0)
    # earth bank, buried foot to just above the ground line
    a = Acc()
    a.add(L.box(NOM_L, WALL_T, 1.55), loc=(0, 0, (Z_LO + 0.55) * 0.5))
    for i in range(7):                       # spoil lumps along the foot
        a.add(L.sphere(0.22 + r() * 0.10, 0.18, 0.13, seg=8, rings=5),
              loc=(-HX + 0.50 + i * 0.38, -HY + 0.34, 0.46))
    out.append(("earth", a, dirt))
    # stakes - pitch < diameter so neighbours overlap and no light gets through
    b = Acc()
    n = 16
    # *** 0.635, NOT 0.58, AND THE REASON IS A PICTURE. *** At 0.58 the stake
    # tapers to r*0.86 = 0.101 against a pitch of 0.201, so neighbours touch
    # only at the very top and the run is a comb. With three stakes out as
    # well, my first wear pass rendered a SEE-THROUGH THICKET with black voids
    # behind it - I looked at it and it was worse than the fence it replaced.
    # At 0.635 the narrow end is 0.111 radius against a pitch of 0.200: the
    # stakes overlap down their whole length and the wall closes again.
    rad = (NOM_L / n) * 0.635
    pitch = (NOM_L - 2.0 * rad) / (n - 1)    # outermost edge lands on +-HX exactly
    MISSING = (4, 11)                        # never 0 or n-1: the span gate
    LEANING = (2, 3, 7, 10, 11, 14)
    BROKEN = (1, 6, 12, 15)
    TALLEST = 5
    heights = {}
    for i in range(n):
        if i in MISSING:
            continue
        x = -HX + rad + pitch * i
        h = 4.30 if i == TALLEST else 3.22 + r() * 1.00
        heights[i] = h
        if i in LEANING:
            cap = _lean_cap(h, rad)
            lean = ((r() - 0.5) * 2.0) * cap * 0.92
        else:
            lean = math.radians((r() - 0.5) * 1.6)
        b.add(L.cone(rad, rad * 0.86, h, seg=7), loc=(x, 0.0, 0.25), rot=(lean, 0, 0))
        ty = math.sin(lean) * h
        tz = 0.25 + math.cos(lean) * h
        if i in BROKEN:                      # snapped off flat, no point
            b.add(L.cone(rad * 0.86, rad * 0.80, 0.07, seg=7),
                  loc=(x, ty, tz), rot=(lean, 0, 0))
        else:
            b.add(L.cone(rad * 0.86, 0.015, 0.34, seg=7),
                  loc=(x, ty, tz), rot=(lean, 0, 0))
    # two lashing rails on the inner face - the lower one SNAPPED, two pieces
    b.add(L.cone(0.085, 0.085, NOM_L, seg=6),
          loc=(-HX, HY - 0.17, 3.05), rot=(0, math.radians(90), 0))
    b.add(L.cone(0.085, 0.085, 1.42, seg=6),
          loc=(-HX, HY - 0.17, 1.70), rot=(0, math.radians(90), 0))
    b.add(L.cone(0.080, 0.080, 1.48, seg=6),
          loc=(-HX + 1.74, HY - 0.19, 1.62), rot=(0, math.radians(86), 0))
    # two shore poles on the OUTER face, propping the leaning run off the bank
    for px, pz in ((-0.62, 0.55), (1.18, 0.55)):
        b.add(L.cone(0.075, 0.058, 2.45, seg=6),
              loc=(px, -HY + 0.30, pz), rot=(math.radians(-13), 0, 0))
    out.append(("stakes", b, wood))
    # REPAIRS - a different, greyer, weathered timber so the patch READS as a
    # patch and not as more wall. Boards behind every slit, boards across the face.
    p = Acc()
    # THE BOARDS SIT RIGHT BEHIND THE STAKES, NOT ON THE FAR FACE. At
    # y = HY-0.30 they were 0.42 m back, unlit, and every missing stake read as
    # a BLACK HOLE rather than as a boarded-up gap. A patch nobody can see is
    # not a patch; it is a void with a board somewhere behind it.
    # AND THE BOARD GOES ON THE OUTER FACE, WHERE THE LIGHT IS. Behind the
    # stakes it was in their shadow at every camera and the gap still read as
    # a dark slot. A board nailed OVER the gap from outside is both what a
    # make-do repair actually looks like and the only version a viewer sees.
    # *** AND THEY ARE PLANKS, NOT PANELS. *** The pass before this nailed a
    # 0.72 x 2.30 m board over each gap plus a liner behind it, and I looked at
    # it: at stream size each one read as a CHARCOAL SLAB the height of the
    # wall, four of them per arc, and the palisade read as boarded-up ruin
    # rather than as a wall somebody keeps patching. The fault was size, not
    # idea. Three narrow planks with daylight between them say "repair"; one
    # big dark rectangle says "hole".
    for i in MISSING:                        # three planks nailed over the gap
        x = -HX + rad + pitch * i
        for k, (ox, oz, ph) in enumerate(((-0.20, 1.95, 2.05),
                                          (0.02, 2.15, 1.80),
                                          (0.21, 1.80, 2.25))):
            p.add(L.box(0.165, 0.085, ph), loc=(x + ox, -(rad + 0.046), oz),
                  rot=(0, math.radians(3.0 - k * 3.0), 0))
        p.add(L.box(0.58, 0.085, 0.20), loc=(x, -(rad + 0.046), 3.42))
    p.add(L.box(1.34, 0.09, 0.21), loc=(-0.78, -rad - 0.050, 2.62),   # nailed across
          rot=(0, math.radians(-4.5), 0))
    p.add(L.box(1.02, 0.09, 0.19), loc=(0.92, -rad - 0.050, 1.84),
          rot=(0, math.radians(6.0), 0))
    out.append(("repairs", p, grey))
    if SIG_ON:
        out.extend(sig_t1())
    return out, 4.30 + 0.34 + 0.25


def build_t2():
    """RUBBLE TO THE WALK, TIMBER HOARD ABOVE - now BUILT, not painted on.

    FAULT 3 OF MY OWN 11:45 LIST: "t2's hoarding is a flat untextured brown
    band across the full length. No posts, no beams, no shutters, no overhang -
    it reads as paint on stone rather than timber built onto stone." It did,
    and the reason is measurable: the first pass DID have four posts, but it
    put them at y = +HY-0.30, on the INNER face, where the hoard's own plank
    skin hides them from every camera a viewer ever gets. A structural member
    nobody can see is not structure, it is a triangle count.
    SO THE SKIN GOES BACK AND THE FRAME COMES FORWARD:
      - the plank skin recesses from y -0.80 to y -0.68;
      - five posts stand PROUD at y -0.80..-0.50, 0.12 in front of the skin;
      - two wales cross them, also proud;
      - four corbel brackets carry the overhang below the hoard floor, which
        is what says "timber built ONTO stone";
      - two shutters, cut out of the skin and hinged OPEN on a prop;
      - and the LAST BAY IS NOT BOARDED AT ALL - bare studwork, which is
        the tier-2 wear story and, measured, the thing that separates t2
        from t3 in silhouette. See UNBOARDED below for the numbers.
    THE TOP STAYS AT 4.73. A pentice roof was drawn and then cut: it would have
    taken t2 to ~4.95 and put it within 1% of t3's 5.00, and the tier ladder's
    whole read is that t3 is the tallest thing on the horizon.
    """
    r = _rng(29)
    out = []
    rub = L.mat_solid("wall_t2_rubble", (0.395, 0.375, 0.335), 0.88, 0.0)
    new = L.mat_solid("wall_t2_patch", (0.585, 0.565, 0.505), 0.70, 0.0)
    wood = L.mat_solid("wall_t2_wood", (0.175, 0.130, 0.082), 0.92, 0.0)
    beam = L.mat_solid("wall_t2_beam", (0.235, 0.176, 0.110), 0.90, 0.0)
    a = Acc()
    a.add(L.box(NOM_L, WALL_T - 0.16, 3.6), loc=(0, 0, (Z_LO + 2.6) * 0.5))
    for i in range(30):                      # undressed stones on both faces
        x = -HX + 0.30 + r() * (NOM_L - 0.60)
        z = -0.55 + r() * 3.0
        side = -1.0 if i % 2 == 0 else 1.0
        a.add(L.box(0.26 + r() * 0.24, 0.14, 0.17 + r() * 0.13),
              loc=(x, side * (HY - 0.075), z), rot=(0, (r() - 0.5) * 0.18, 0))
    a.add(L.box(NOM_L, WALL_T, 0.19), loc=(0, 0, 2.60))     # coping
    out.append(("rubble", a, rub))
    p = Acc()                                 # ONE stone replaced, pale and new
    p.add(L.box(0.62, WALL_T - 0.04, 0.44), loc=(-0.52, 0.0, 1.42))
    out.append(("patch", p, new))

    # ---- the hoard, as a frame with a skin on it
    POSTX = (-HX + 0.17, -0.83, 0.0, 0.83, HX - 0.17)
    SKIN_Y = -HY + 0.175                      # skin face at y = -0.68
    SHUT = ((-1.17, -0.77), (-0.20, 0.20))                 # openings in x
    # *** THE RIGHT-HAND BAY IS NOT BOARDED YET. ***
    # This is the wear spec, and it is also the reason t2 and t3 would not
    # separate. MEASURED, not guessed: rendered ALONE on transparent film
    # through one camera, t2 was 48122 px and t3 49627 - 3.03% apart against a
    # 3% floor, and the hand arithmetic says why. t2 was a SOLID rectangle
    # 3.25 wide to z 4.73 (15.37 m2); t3 is a taller rectangle to 4.05 plus a
    # band only 57.5% solid (14.94 m2). A shorter solid wall and a taller
    # pierced one come to the same area, so the two tiers cancelled.
    # The fix is not a number. A hoard that is fully planked end to end, with
    # every shutter hung, is a FINISHED timber gallery - and tier 2 is the
    # make-do tier. The frame is up across the whole segment and the boarding
    # has reached four bays of five. The last bay is bare studwork: posts,
    # wales and corbels standing with daylight through them, and no shutter
    # there because there is no skin to cut one out of.
    UNBOARDED = (0.52, HX)        # x span with no plank skin
    UNBOARDED_Z = 3.31            # ... above this height; the lower courses
                                  # went on first, as boarding actually does
    SHUT_LO, SHUT_HI = 3.33, 3.99             # ... and in z
    w = Acc()
    z = 2.78                                  # planks, overlapping: SOLID
    while z < 4.60:
        cuts = []
        if SHUT_LO - 0.18 < z < SHUT_HI:      # this row is cut by the shutters
            cuts.extend(SHUT)
        if z > UNBOARDED_Z:                   # ... and by the unboarded bay
            cuts.append(UNBOARDED)
        if cuts:
            spans, cx = [], -HX
            for o0, o1 in sorted(cuts):
                if o0 > cx:
                    spans.append((cx, o0))
                cx = max(cx, o1)
            if cx < HX:
                spans.append((cx, HX))
            for s0, s1 in spans:
                if s1 - s0 > 0.04:
                    w.add(L.box(s1 - s0, 0.11, 0.35),
                          loc=((s0 + s1) * 0.5, SKIN_Y, z))
        else:
            w.add(L.box(NOM_L, 0.11, 0.35), loc=(0, SKIN_Y, z))
        z += 0.33
    # CAP RAIL ONLY OVER THE BOARDED LENGTH. A cap rail caps a skin; carried
    # on across the bare bay it put a finished edge on an unfinished hoard.
    _cap_x0, _cap_x1 = -HX, UNBOARDED[0]
    w.add(L.box(_cap_x1 - _cap_x0, 0.42, 0.13),
          loc=((_cap_x0 + _cap_x1) * 0.5, -HY + 0.21, 4.66))
    w.add(L.box(0.13, 0.13, 1.55), loc=(0.98, HY - 0.44, 3.55),  # one inner brace
          rot=(math.radians(26), 0, 0))
    out.append(("hoard", w, wood))

    f = Acc()                                 # the FRAME - all of it visible
    for x in POSTX:
        f.add(L.box(0.19, 0.30, 2.05), loc=(x, -HY + 0.15, 3.70))
    for zz, th in ((2.96, 0.17), (4.40, 0.15)):            # wales across the posts
        f.add(L.box(NOM_L, 0.24, th), loc=(0, -HY + 0.12, zz))
    # CORBELS, STEPPED RATHER THAN RAKED, AND IN FRONT OF THE STONE.
    # The raked version sat at y -0.47 - INSIDE the rubble core, whose face is
    # at -0.72 - so the thing whose whole job is to say "this timber is carried
    # ON that stone" was buried in the stone and invisible in every shot. Two
    # stacked boxes stepping out past -0.72 do the same job and can be seen.
    for x in POSTX[1:4]:                      # corbels carrying the overhang
        f.add(L.box(0.18, 0.16, 0.21), loc=(x, -HY + 0.08, 2.655))
        f.add(L.box(0.18, 0.10, 0.19), loc=(x, -HY + 0.05, 2.465))
    # *** THE SHUTTER ANGLE IS SOLVED AGAINST THE ENVELOPE, NOT CHOSEN. ***
    # My first draft hinged these at -30/-37/-44 degrees from y = -0.59 and the
    # envelope gate caught t2 at y -0.8251 against an allowed -0.8000 - 25 mm
    # out, on the one axis no render of mine could ever show, because a mesh
    # 1.6% too thick looks EXACTLY right in every picture here and wrong only
    # in the engine. _shut_y() picks the hinge depth from the swing instead.
    SH_H = SHUT_HI - SHUT_LO - 0.04
    SH_T = 0.055
    for k, (o0, o1) in enumerate(SHUT):       # shutters, hinged open on a prop
        cxm = (o0 + o1) * 0.5
        ang = math.radians(-26.0 - k * 5.0)
        swing = abs(math.sin(ang)) * SH_H * 0.5 + abs(math.cos(ang)) * SH_T * 0.5
        hinge_y = -HY + 0.055 + swing        # deepest point lands at y = -0.745
        f.add(L.box((o1 - o0) - 0.05, SH_T, SH_H),
              loc=(cxm, hinge_y, (SHUT_LO + SHUT_HI) * 0.5 + 0.03), rot=(ang, 0, 0))
        f.add(L.cone(0.035, 0.030, 0.52, seg=5),
              loc=(cxm + (o1 - o0) * 0.30, -HY + 0.30, SHUT_LO + 0.08),
              rot=(math.radians(-58), 0, 0))
    out.append(("frame", f, beam))
    if SIG_ON:
        out.extend(sig_t2())
    return out, 4.73


def build_t3():
    """ASHLAR, COURSED AND LAID - and now you can SEE that it is coursed.

    FAULTS 4 AND 5 OF MY OWN 11:45 LIST.
    4: "t3 is near-white with very little value variation and no visible
       courses, where t2 plainly shows blocks. At stream distance t3 risks
       reading as a blank white box." The cause was measurable: the first pass
       laid eight full-length LIFTS, all one depth and all one material, so the
       only relief on the whole face was a 0.045 m horizontal recess between
       lifts and NOT ONE VERTICAL JOINT. A wall with no vertical joints is a
       slab. This pass lays actual BLOCKS - ~6 per course, half-block staggered
       on alternate courses, alternating course depth, two stone tones - so the
       face carries both course lines and perpends, and the core behind them
       stays solid so no light comes through a joint.
    5: "The merlons are identical rectangles at an identical pitch." Now three
       different widths at three different heights on an uneven pitch, with one
       cap set over its merlon off-centre the way a hand-laid one sits.
    NEW IS NOT THE SAME AS WORN. Nothing here is broken, patched or leaning:
    the second stone tone is quarry variation, not damage. A viewer who paid to
    take the wall to cut stone must get cut stone, and the receipt for that is
    that it is the only tier with no repair on it anywhere.
    THE TALLEST MERLON'S CAP STILL TOPS OUT AT EXACTLY Z_HI = 5.00: t3 is the
    tier that fills the engine's box, and the ladder is read off that.
    """
    r = _rng(53)
    out = []
    ash = L.mat_solid("wall_t3_ashlar", (0.700, 0.680, 0.620), 0.55, 0.0)
    ash2 = L.mat_solid("wall_t3_ashlar_b", (0.605, 0.590, 0.535), 0.60, 0.0)
    a = Acc()      # core: solid, and set BACK so every laid block stands proud
    a.add(L.box(NOM_L, WALL_T - 0.26, 4.95), loc=(0, 0, (Z_LO + 3.95) * 0.5))
    a.add(L.box(NOM_L, WALL_T, 0.50), loc=(0, 0, -0.10))        # plinth at the ground
    b = Acc()
    BW, JOINT, CH, PITCH = 0.545, 0.024, 0.555, 0.605
    nb = 0
    for ci in range(8):
        z = Z_LO + 0.30 + ci * PITCH
        dep = (WALL_T - 0.10) if ci % 2 == 0 else (WALL_T - 0.15)
        x = -HX - (0.0 if ci % 2 == 0 else BW * 0.5)
        while x < HX - 1e-6:
            x0, x1 = max(x, -HX), min(x + BW, HX)
            x += BW + JOINT
            if x1 - x0 < 0.07:
                continue
            nb += 1
            # ~1 in 5 blocks is the second quarry tone. DETERMINISTIC: the
            # rng is seeded, so the same stones come back pale every build.
            dst = b if r() < 0.21 else a
            dst.add(L.box(x1 - x0, dep, CH), loc=((x0 + x1) * 0.5, 0.0, z))
    a.add(L.box(NOM_L, WALL_T, 0.22), loc=(0, 0, 3.88))        # string course
    a.add(L.box(NOM_L, WALL_T - 0.30, 0.30), loc=(0, 0, CREN_Z - 0.10))  # walk
    # MERLONS - three widths, three heights, uneven pitch, clear of the seam
    MER = ((-1.10, 0.62, 0.875, 0.00), (-0.01, 0.58, 0.845, 0.00),
           (1.05, 0.67, 0.800, 0.04))
    for mx_, mw, mh, cap_off in MER:
        a.add(L.box(mw, WALL_T - 0.22, mh), loc=(mx_, 0.0, CREN_Z + mh * 0.5))
        a.add(L.box(mw + 0.06, WALL_T - 0.14, 0.075),
              loc=(mx_ + cap_off, 0.0, CREN_Z + mh + 0.0375))
    out.append(("ashlar", a, ash))
    out.append(("ashlar_b", b, ash2))
    if SIG_ON:
        out.extend(sig_t3())
    return out, CREN_Z + 0.875 + 0.075


BUILD = {"t1": build_t1, "t2": build_t2, "t3": build_t3}


# --------------------------------------------------------- the engine's maths
def _L_spread():
    """THE REAL CHORD RANGE, walked with town.gd's own sampling."""
    COL_W, ROW_H, COLS, ROWS = 14.0, 12.12, 23, 19
    ax0, az0 = COLS * COL_W * 0.5, ROWS * ROW_H * 0.5
    rows = {}
    for m in (0.45, 0.60, 0.80, 1.00):
        ax, az = ax0 * m + 13.0, az0 * m + 13.0
        n = int((math.pi * (3.0 * (ax + az) -
                 math.sqrt((3.0 * ax + az) * (ax + 3.0 * az)))) / 3.0)
        Ls = []
        for i in range(n):
            t0, t1 = math.tau * i / n, math.tau * ((i + 1) % n) / n
            a = Vector((ax * math.cos(t0), az * math.sin(t0), 0.0))
            b = Vector((ax * math.cos(t1), az * math.sin(t1), 0.0))
            Ls.append((b - a).length + 0.25)
        rows["m=%0.2f" % m] = {"ax": round(ax, 1), "az": round(az, 1), "n": n,
                               "L_min": round(min(Ls), 3), "L_mean": round(sum(Ls) / len(Ls), 3),
                               "L_max": round(max(Ls), 3),
                               "x_stretch_min": round(min(Ls) / NOM_L, 3),
                               "x_stretch_max": round(max(Ls) / NOM_L, 3)}
    return rows


def place_arc(objs, srcs, ax, az, i0, count, dx):
    """Instance with the ENGINE'S OWN transform, from the UNIT mesh, flat ground.

    *** THE SOURCES MUST ALREADY BE THE UNIT MESH. *** The first draft fed this
    the DESIGN-scale geometry (3.25 x 1.6 x 6.0 m) and then applied the engine's
    (L, hi-lo, WALL_T) scale on top, squaring it: a 38 m wall. EVERY GATE WENT
    GREEN - blank, border, distinctness, ladder floor and "hero seen" all pass
    on a wall six times too big, because not one of them compared the wall to
    the hero. That is what `HERO_RATIO` below is for.

    THE ARC IS RIGIDLY ROTATED so the middle segment faces the camera. A rigid
    rotation of the whole group changes no chord, no relative yaw and no seam -
    it only stops the compressed arc (ellipse t=0, the SHORT chord) being
    rendered edge-on, which is where the worst case happens to live.
    """
    n = int((math.pi * (3.0 * (ax + az) -
             math.sqrt((3.0 * ax + az) * (ax + 3.0 * az)))) / 3.0)
    segs = []
    for k in range(count):
        i = (i0 + k) % n
        j = (i + 1) % n
        t0, t1 = math.tau * i / n, math.tau * j / n
        a = Vector((ax * math.cos(t0), az * math.sin(t0), 0.0))
        b = Vector((ax * math.cos(t1), az * math.sin(t1), 0.0))
        d = b - a
        segs.append(((a + b) * 0.5, math.atan2(-d.y, d.x), d.length + 0.25))
    yaw0 = segs[len(segs) // 2][1]
    anchor = segs[len(segs) // 2][0]
    ca, sa = math.cos(-yaw0), math.sin(-yaw0)
    lo, hi = -1.0, 5.0                       # FLAT terrain - named in the report
    made, Ls = [], []
    for mid, yaw, Ln in segs:
        r = mid - anchor
        rx = r.x * ca - r.y * sa
        ry = r.x * sa + r.y * ca
        for nm, src in srcs:
            ob = src.copy()
            ob.data = src.data
            bpy.context.collection.objects.link(ob)
            ob.rotation_euler = (0.0, 0.0, yaw - yaw0)
            ob.scale = (Ln, WALL_T, hi - lo)
            ob.location = (rx + dx, ry, (lo + hi) * 0.5)
            made.append(ob)
        Ls.append(round(Ln, 3))
    bpy.context.view_layer.update()
    objs.extend(made)
    return made, Ls


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=W5)
    ap.add_argument("--only", default="")
    ap.add_argument("--no-sheet", action="store_true")
    ap.add_argument("--i0", default="0")
    ap.add_argument("--tag", default="")
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    root = os.path.join(a.repo, "renders", "art", "wall")
    os.makedirs(root, exist_ok=True)
    outdir = os.path.join(a.repo, "assets", "buildings")
    os.makedirs(outdir, exist_ok=True)
    rep = {"errors": [], "tiers": {}, "L_spread": _L_spread(),
           "envelope": {"nominal_scale": [NOM_L, WALL_T, NOM_H],
                        "boxmesh_default_measured": [1.0, 1.0, 1.0],
                        "measured_at": "2026-11-29T10:40:29-06:00 CT, Godot 4.7.2 headless"}}
    G.purge()
    scene, eng = T.scene_setup(1040, 980)
    rep["engine"] = eng

    tiers = [k for k in ORDER if not a.only or k in a.only.split(",")]
    for key in tiers:
        G.purge()
        scene, eng = T.scene_setup(1040, 980)
        parts, top = BUILD[key]()
        objs = []
        for nm, acc, mat in parts:
            objs.append(L.make("wall_%s_%s" % (key, nm), acc.v, acc.f, mat))
        bpy.context.view_layer.update()
        # *** ONE MESH PER TIER, MANY SURFACES. THIS IS NOT TIDYING - IT IS A
        # *** LIVE ENGINE DEFECT IN MY OWN SHIPPED WORK, FOUND BY THE GAME
        # *** BUILD AT S201 (`2c4b5761`, 29 Nov 12:16 CT): "t1/t2 multi-mesh
        # *** draw only the first mesh".
        # `_build_wall` draws the wall through a MultiMeshInstance3D, and a
        # MultiMesh carries exactly ONE Mesh resource. My first pass exported
        # each tier as several OBJECTS (t1 2, t2 3, t3 1), so in engine t1 drew
        # its earth bank and NOTHING ELSE and t2 drew its rubble and no hoard -
        # while every render in this directory showed the whole thing, because
        # Blender renders all of them. t3 was whole only by luck: it happened
        # to have one object. This pass would have BROKEN t3 too - the second
        # ashlar tone made it two.
        # The fix is art's, not the game build's: JOIN into one object and let
        # the materials become SURFACES. A Mesh may carry many surfaces and a
        # MultiMesh draws all of them; what it cannot do is carry two Meshes.
        # (`material_override` on that MultiMeshInstance would then flatten
        # every surface to one material - the game build has been told.)
        for o in bpy.context.selected_objects:
            o.select_set(False)
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1:
            bpy.ops.object.join()
        joined = bpy.context.view_layer.objects.active
        joined.name = "wall_%s" % key
        objs = [joined]
        objs[0].select_set(False)
        bpy.context.view_layer.update()
        d_surfaces = len(joined.data.materials)
        if d_surfaces != len(parts):
            rep["errors"].append("%s LOST A MATERIAL IN THE JOIN: %d surfaces from %d parts"
                                 % (key, d_surfaces, len(parts)))
        mn, mx, pts = G.world_bounds(objs)
        d = {"design_span_m": [round(mx.x - mn.x, 3), round(mx.y - mn.y, 3),
                               round(mx.z - mn.z, 3)],
             "design_z": [round(mn.z, 3), round(mx.z, 3)],
             "top_m": round(mx.z, 3),
             "n_tri": sum(len(o.data.polygons) for o in objs),
             "n_obj": len(objs),
             "n_surface": d_surfaces,
             "parts": [nm for nm, _a, _m in parts]}
        # ---- GATE: ENVELOPE. Nothing may leave the block the engine draws.
        eps = 1e-4
        if mn.x < -HX - eps or mx.x > HX + eps:
            rep["errors"].append("%s LEAVES ENVELOPE in x: %.4f..%.4f, allowed +-%.4f"
                                 % (key, mn.x, mx.x, HX))
        if mn.y < -HY - eps or mx.y > HY + eps:
            rep["errors"].append("%s LEAVES ENVELOPE in y (thickness): %.4f..%.4f, allowed +-%.4f"
                                 % (key, mn.y, mx.y, HY))
        if mn.z < Z_LO - eps or mx.z > Z_HI + eps:
            rep["errors"].append("%s LEAVES ENVELOPE in z: %.4f..%.4f, allowed %.2f..%.2f"
                                 % (key, mn.z, mx.z, Z_LO, Z_HI))
        if mx.x - mn.x < NOM_L - 0.01:
            rep["errors"].append("%s DOES NOT SPAN the segment in x: %.3f of %.3f - it would TILE WITH GAPS"
                                 % (key, mx.x - mn.x, NOM_L))
        # ---- bake the inverse scale and export
        for o in objs:
            o.scale = (1.0 / NOM_L, 1.0 / WALL_T, 1.0 / NOM_H)
            o.location = (0.0, 0.0, -Z_MID / NOM_H)
        bpy.context.view_layer.update()
        umn, umx, upts = G.world_bounds(objs)
        d["unit_span"] = [round(umx.x - umn.x, 4), round(umx.y - umn.y, 4),
                          round(umx.z - umn.z, 4)]
        d["unit_box"] = [[round(umn.x, 4), round(umn.y, 4), round(umn.z, 4)],
                         [round(umx.x, 4), round(umx.y, 4), round(umx.z, 4)]]
        for nm2, lo2, hi2 in (("x", umn.x, umx.x), ("y", umn.y, umx.y), ("z", umn.z, umx.z)):
            if lo2 < -0.5 - 1e-3 or hi2 > 0.5 + 1e-3:
                rep["errors"].append("%s UNIT MESH OUTSIDE [-0.5,0.5] in %s: %.4f..%.4f - the engine "
                                     "would draw it the wrong size" % (key, nm2, lo2, hi2))
        # ---- GATE: RECONSTRUCTION. unit * nominal must be the design, and this
        #      is what catches a wrong axis mapping as well as a wrong scale.
        rx = (umx.x - umn.x) * NOM_L
        ry = (umx.y - umn.y) * WALL_T
        rz = (umx.z - umn.z) * NOM_H
        want = (mx.x - mn.x, mx.y - mn.y, mx.z - mn.z)
        d["reconstructed_m"] = [round(rx, 3), round(ry, 3), round(rz, 3)]
        for nm3, got, wnt in (("x", rx, want[0]), ("y", ry, want[1]), ("z", rz, want[2])):
            if abs(got - wnt) > 0.005:
                rep["errors"].append("%s RECONSTRUCTION FAILS in %s: unit*nominal %.3f != design %.3f"
                                     % (key, nm3, got, wnt))
        glb = os.path.join(outdir, "town_wall_%s.glb" % key)
        ok, note = G.export_glb(objs, glb)
        d["glb"] = "assets/buildings/town_wall_%s.glb" % key
        d["glb_ok"] = ok
        if note:
            d["glb_note"] = note
        if not ok:
            rep["errors"].append("%s EXPORT FAILED: %s" % (key, note))
        else:
            mb = os.path.getsize(glb) / 1048576.0
            d["glb_mb"] = round(mb, 3)
            if mb > 2.0:
                rep["errors"].append("%s GLB %0.2f MB - too fat for a wall segment" % (key, mb))
            if not os.path.exists(glb + ".import"):
                d["import_sibling"] = False      # reported, generated by a Godot run
            else:
                d["import_sibling"] = True
        rep["tiers"][key] = d

    # ------------------------------------------------- the arc + the wide shot
    if not a.no_sheet and len(tiers) == 3:
        G.purge()
        RX, RY = 2200, 1100
        scene, eng = T.scene_setup(RX, RY)
        ax, az = 161.0 * 0.60 + 13.0, 115.14 * 0.60 + 13.0
        SEGS = 4
        i0 = int(a.i0)
        built, spans, sil = {}, [], {}
        allobjs = []
        dx = 0.0
        arcLs = {}
        # *** LAY EACH ARC AFTER THE LAST ONE'S MEASURED EDGE, NOT ON A GUESSED
        # PITCH. *** A fixed 15 m step was right for the compressed arc (chord
        # 2.82) and WRONG for the stretched one (chord 3.68, arcs ~30% wider):
        # they overlapped, t2 and t3 stopped being distinguishable and every
        # with/without number was measuring two arcs at once.
        GAP = 4.0
        dx = 0.0
        prev_hi = None
        local_lo = None
        for key in ORDER:
            # IMPORT THE SHIPPED FILE. The proof is then of the .glb the engine
            # loads, not of geometry that only ever lived in this process.
            before = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(
                filepath=os.path.join(outdir, "town_wall_%s.glb" % key))
            srcs = [(o.name, o) for o in bpy.data.objects
                    if o not in before and o.type == 'MESH']
            # *** BAKE THE WORLD MATRIX INTO THE MESH. *** glTF is Y-up and the
            # importer carries the conversion on a ROOT EMPTY. Clearing the
            # parent without baking laid every segment on its side; the arcs
            # sprawled, the silhouettes went huge and near-identical, the hero
            # was buried, and only the distinctness and hero gates said so.
            for nm, ob in srcs:
                mw = ob.matrix_world.copy()
                ob.data.transform(mw)
                ob.parent = None
                ob.matrix_world = Matrix.Identity(4)
            bpy.context.view_layer.update()
            # *** GATE: THE ENGINE MUST RECEIVE EXACTLY ONE MESH PER TIER. ***
            # This is the gate that would have caught S201 a pass earlier. It
            # asks the question a MultiMeshInstance asks - "how many Mesh
            # resources are in this file?" - of the file as it comes BACK OFF
            # DISK, not of the scene that wrote it. RED ON EMPTY: zero meshes
            # fails it too, because an empty import is not a passing import.
            rep.setdefault("glb_mesh_objects", {})[key] = len(srcs)
            if len(srcs) != 1:
                rep["errors"].append(
                    "%s SHIPS %d MESH OBJECTS - a MultiMeshInstance3D carries ONE Mesh, "
                    "so town.gd would draw the first and silently DROP the rest, and "
                    "every render in this directory would still show the whole wall"
                    % (key, len(srcs)))
            # GATE: what came back off disk must BE the unit cube.
            smn, smx, _sp = G.world_bounds([o for _n, o in srcs])
            rep.setdefault("imported_unit_box", {})[key] = [
                [round(smn.x, 4), round(smn.y, 4), round(smn.z, 4)],
                [round(smx.x, 4), round(smx.y, 4), round(smx.z, 4)]]
            for nm5, lo5, hi5 in (("x", smn.x, smx.x), ("y", smn.y, smx.y),
                                  ("z", smn.z, smx.z)):
                if lo5 < -0.5 - 2e-3 or hi5 > 0.5 + 2e-3:
                    rep["errors"].append(
                        "%s RE-IMPORTED .glb IS NOT THE UNIT CUBE in %s: %.4f..%.4f - "
                        "the engine would draw it wrong and every render here would "
                        "still look fine" % (key, nm5, lo5, hi5))
            made, Ls = place_arc(allobjs, srcs, ax, az, i0, SEGS, dx)
            arcLs[key] = Ls
            for o in list(bpy.data.objects):    # the SOURCES must LEAVE the scene,
                if o in [b for _n, b in srcs] or (o not in before and o not in made):
                    try:
                        bpy.data.objects.remove(o)   # a copy of a HIDDEN object is
                    except Exception:                # hidden too - that put NO WALL
                        pass                         # on the first sheet
            built[key] = made
            xs = [(ob.matrix_world @ Vector(c)).x for ob in made for c in ob.bound_box]
            if local_lo is None:
                local_lo = min(xs) - dx
            spans.append((key, min(xs), max(xs)))
            prev_hi = max(xs)
            dx = prev_hi + GAP - local_lo
        _c = (min(sp[1] for sp in spans) + max(sp[2] for sp in spans)) * 0.5
        gnd = T.ground_plane(max(sp[2] for sp in spans) - min(sp[1] for sp in spans) + 34.0,
                             48.0, cx=_c)
        allobjs.append(gnd)
        hero, hero_all = T.add_hero(min(sp[1] for sp in spans) - 4.5)
        allobjs.extend(hero)
        bpy.context.view_layer.update()
        # THE SHEET IS FRAMED ON THE SUBJECT, LIT AND CLIPPED ON THE SCENE.
        # 29 Nov ~14:4x CT, team lead row (c): `_report_stretched.json` read
        # SHEET TOO SMALL TO READ (t1 0.154 of sheet height, floor 0.16). The
        # meshes were never the fault - `allobjs` carries the ground plane,
        # which is 48 m deep and span+34 m wide, so the ortho frame was sized
        # to the GROUND. The wall and the hero are the subject; the ground is a
        # backdrop and belongs in the DEPTH range only.
        a_mn, a_mx, all_pts = G.world_bounds(allobjs)
        subj = [ob for k in ORDER for ob in built[k]] + list(hero)
        assert subj, "SUBJECT EMPTY: nothing to frame the sheet on - RED ON EMPTY"
        mn, mx, pts = G.world_bounds(subj)
        ctr = (mn + mx) * 0.5
        rad = (mx - mn).length * 0.5
        # lights off the FULL scene so the backdrop is still lit
        G.add_lights((a_mn + a_mx) * 0.5, (a_mx - a_mn).length * 0.5,
                     (1.0, 0.95, 0.88))
        cam, cam_d = T.new_ortho_cam(scene)

        def shoot(name, az_deg, el_deg, pad=1.06):
            T.aim_cam(cam, cam_d, pts, ctr, rad, az_deg, el_deg, RX, RY,
                      pad=pad, clip_pts=all_pts)
            p = os.path.join(root, name)
            scene.render.filepath = p
            bpy.ops.render.render(write_still=True)
            return p

        tg = ("_" + a.tag) if a.tag else ""
        sheet = shoot("_ladder_sheet%s.png" % tg, 0.0, 13.0)
        wide = shoot("_wide%s.png" % tg, 24.0, 9.0, pad=1.10)
        # ---- SUBJECT SEEN, per tier, with/without. RED ON EMPTY.
        for key in ORDER:
            for ob in built[key]:
                ob.hide_render = True
            bpy.context.view_layer.update()
            T.aim_cam(cam, cam_d, pts, ctr, rad, 0.0, 13.0, RX, RY, pad=1.06,
                      clip_pts=all_pts)
            p2 = os.path.join(root, "_without_%s%s.png" % (key, tg))
            scene.render.filepath = p2
            bpy.ops.render.render(write_still=True)
            mb2 = T.moved_box(sheet, p2)
            mb2["sweep"] = T.moved_sweep(sheet, p2)
            sil[key] = mb2
            for ob in built[key]:
                ob.hide_render = False
            bpy.context.view_layer.update()
            if mb2["px"] <= 0:
                rep["errors"].append("TIER NOT SEEN ON THE SHEET: %s moved 0 px - RED ON EMPTY" % key)
        # ---- SHAPE, THRESHOLD-FREE. Each tier ALONE on transparent film
        # through the SAME camera (not re-aimed: one pivot, one scale). This
        # exists because the 0.02 moved-pixel area that produced the standing
        # "t2 and t3 within 3.0%" red is THRESHOLD-DOMINATED - the same two
        # images read 2.21% apart at 0.02, 11.57% at 0.05 and 54.77% at 0.10.
        # The faint tail is cast shadow, and t2's timber hoarding throws a
        # broader, softer one than t3's ashlar, so the two areas meet at 0.02
        # because of the LIGHTING, not because of the walls.
        # THE 0.02 MEASURE AND ITS RED ARE UNTOUCHED BELOW. Nothing here
        # replaces it, lowers it, or removes an error from it.
        sil_alone = {}
        _restore = [(ob, ob.hide_render) for ob in allobjs]
        for key in ORDER:
            for ob in allobjs:
                ob.hide_render = True
            for ob in built[key]:
                ob.hide_render = False
            bpy.context.view_layer.update()
            T.aim_cam(cam, cam_d, pts, ctr, rad, 0.0, 13.0, RX, RY, pad=1.06,
                      clip_pts=all_pts)
            pa = os.path.join(root, "_alone_%s%s.png" % (key, tg))
            scene.render.filepath = pa
            bpy.ops.render.render(write_still=True)
            sil_alone[key] = T.alpha_box(pa)
        for ob, hr in _restore:
            ob.hide_render = hr
        bpy.context.view_layer.update()
        rep["silhouette_alone"] = sil_alone
        # RED ON EMPTY: a tier that renders to nothing must fail, not vanish.
        for key in ORDER:
            if sil_alone.get(key, {}).get("px", 0) <= 0:
                rep["errors"].append(
                    "SHAPE RED ON EMPTY: %s rendered alone is 0 px - the camera "
                    "or the hide/restore is wrong, not the mesh" % key)
        if len(sil_alone) != len(ORDER):
            rep["errors"].append("SHAPE RED ON EMPTY: only %d of %d tiers measured alone"
                                 % (len(sil_alone), len(ORDER)))
        # Distinctness on the clean measure. Same 3% tolerance as the moved
        # one - NOT loosened - so this can only ever ADD a red, never remove one.
        for _i in range(len(ORDER)):
            for _j in range(_i + 1, len(ORDER)):
                _A = sil_alone.get(ORDER[_i], {}).get("px", 0)
                _B = sil_alone.get(ORDER[_j], {}).get("px", 0)
                if max(_A, _B) <= 0:
                    continue
                if abs(_A - _B) / float(max(_A, _B)) < 0.03:
                    rep["errors"].append(
                        "SHAPES NOT DISTINCT (alone, threshold-free): %s and %s "
                        "within 3.0%% (%d vs %d px)" % (ORDER[_i], ORDER[_j], _A, _B))

        # ---- HERO SEEN, measured separately
        for ob in hero:
            ob.hide_render = True
        bpy.context.view_layer.update()
        T.aim_cam(cam, cam_d, pts, ctr, rad, 0.0, 13.0, RX, RY, pad=1.06,
                      clip_pts=all_pts)
        ph = os.path.join(root, "_without_hero%s.png" % tg)
        scene.render.filepath = ph
        bpy.ops.render.render(write_still=True)
        hb = T.moved_box(sheet, ph)
        for ob in hero:
            ob.hide_render = False
        rep["hero"] = hb
        if hb["px"] <= 0 or hb["h_px"] < 10:
            rep["errors"].append("HERO SCALE FIGURE NOT SEEN: %s - a sheet with a failed scale "
                                 "reference is worse than one with none" % hb)
        # ---- blank / border on both shots
        # *** THE BORDER GATE JUDGES THE SUBJECT, NOT THE BACKDROP. ***
        # 29 Nov ~14:4x CT. Framing the sheet on the subject (above) cleared the
        # SHEET TOO SMALL red - t1 went 0.154 -> 0.235 of sheet height - and
        # immediately turned this gate RED at 830 px. IT WAS THE GROUND, NOT THE
        # WALL. Measured per edge: top 0, bottom 0, left 415, right 415 - dead
        # symmetric, which is the signature of the 48 m ground slab running off
        # both sides of a now-tight frame, and NOT of a clipped wall (the wall
        # is an asymmetric arc). A deliberate backdrop MUST touch the frame edge;
        # that is what a backdrop is. So the gate is re-pointed at a pass with
        # the ground HIDDEN, which is the only render that can answer "is the
        # SUBJECT cut by the frame". NOTHING IS SILENCED: the full-frame number
        # is still measured and still reported as `border_alpha_px_with_ground`,
        # and a wall genuinely running off the edge still reds, because hiding
        # the ground cannot move the wall.
        # WHAT THIS CANNOT SEE: clipping of the backdrop that MATTERS - if the
        # ground ever stopped short of the frame you would get a visible edge of
        # nothing, and this gate would read a comfortable zero either way.
        gnd.hide_render = True
        bpy.context.view_layer.update()
        nogrnd = {}
        for nm6, az6, el6, pad6 in (("ladder_sheet", 0.0, 13.0, 1.06),
                                    ("wide", 24.0, 9.0, 1.10)):
            T.aim_cam(cam, cam_d, pts, ctr, rad, az6, el6, RX, RY, pad=pad6,
                      clip_pts=all_pts)
            pn = os.path.join(root, "_border_%s_nogrnd%s.png" % (nm6, tg))
            scene.render.filepath = pn
            bpy.ops.render.render(write_still=True)
            nogrnd[nm6] = pn
        gnd.hide_render = False
        bpy.context.view_layer.update()
        for nm4, p3 in (("ladder_sheet", sheet), ("wide", wide)):
            op = T.alpha_px(p3)
            bp_all = T.border_px(p3)
            pn = nogrnd[nm4]
            bp = T.border_px(pn)
            op_subj = T.alpha_px(pn)
            rep.setdefault("shots", {})[nm4] = {
                "path": os.path.relpath(p3, a.repo).replace("\\", "/"),
                "opaque_px": op, "border_alpha_px": bp,
                "border_alpha_px_with_ground": bp_all,
                "border_shot_nogrnd": os.path.relpath(pn, a.repo).replace("\\", "/"),
                "opaque_px_nogrnd": op_subj}
            if op <= 0:
                rep["errors"].append("%s BLANK" % nm4)
            # RED ON EMPTY: a border of zero over an EMPTY subject pass reads
            # perfect and means nothing.
            if op_subj <= 0:
                rep["errors"].append(
                    "%s BORDER GATE RED ON EMPTY: the no-ground pass has no "
                    "subject in it, so its clean border proves nothing" % nm4)
            elif bp > 0:
                rep["errors"].append(
                    "%s SUBJECT BORDER %d px - clipped (with ground %d px)"
                    % (nm4, bp, bp_all))
        rep["shots"]["ladder_sheet"]["silhouette"] = sil
        # ---- LADDER GATE on the side-by-side
        rep["errors"].extend(T.ladder_gate(
            sil, list(ORDER),
            {k: rep["tiers"][k]["top_m"] for k in ORDER}, RY, growth="free"))
        rep["spans"] = [[s[0], round(s[1], 2), round(s[2], 2)] for s in spans]
        rep["arc_chords_m"] = arcLs
        for _a, _b in zip(spans, spans[1:]):
            if _b[1] <= _a[2] + 0.01:
                rep["errors"].append(
                    "ARCS OVERLAP: %s ends at %.2f and %s starts at %.2f - every "
                    "with/without number on this sheet measures two arcs at once"
                    % (_a[0], _a[2], _b[0], _b[1]))
        # ---- GATE: HERO RATIO, MEASURED AT ZERO ELEVATION.
        #      At el=13 the arc CURVES AWAY and the far segments sit higher in
        #      the frame, inflating the measured height ~35%. At el=0 an ortho
        #      camera is depth-independent by construction, so the only thing
        #      the ratio can be measuring is size. The ground plane is edge-on
        #      there, so the buried metre SHOWS: expected = (top - Z_LO)/hero,
        #      not top/hero. Widening the tolerance to admit the el=13 number
        #      would have been tuning the gate to pass my own render.
        def shoot0(name):
            T.aim_cam(cam, cam_d, pts, ctr, rad, 0.0, 0.0, RX, RY, pad=1.06,
                      clip_pts=all_pts)
            p4 = os.path.join(root, name)
            scene.render.filepath = p4
            bpy.ops.render.render(write_still=True)
            return p4
        flat = shoot0("_ratio_el0%s.png" % tg)
        for ob in hero:
            ob.hide_render = True
        bpy.context.view_layer.update()
        fh = shoot0("_ratio_el0_nohero%s.png" % tg)
        for ob in hero:
            ob.hide_render = False
        hb0 = T.moved_box(flat, fh)
        rep["hero_el0"] = hb0
        sil0, lum = {}, {}
        for k in ORDER:
            for ob in built[k]:
                ob.hide_render = True
            bpy.context.view_layer.update()
            fk = shoot0("_ratio_el0_no%s%s.png" % (k, tg))
            sil0[k] = T.moved_box(flat, fk)
            _a, _b = G.read_png(flat), G.read_png(fk)
            _m = np.abs(_a - _b).max(axis=2) > 0.02
            if _m.sum() > 0:
                _l = (0.2126 * _a[..., 0] + 0.7152 * _a[..., 1]
                      + 0.0722 * _a[..., 2])[_m]
                lum[k] = round(float(_l.mean()), 4)
            for ob in built[k]:
                ob.hide_render = False
        bpy.context.view_layer.update()
        rep["silhouette_el0"] = sil0
        # ---- GATE: THE VALUE LADDER. ladder_gate's own docstring says it
        #      cannot see "colour, value or material separation between tiers".
        #      At stream distance hue and detail are both gone and VALUE is all
        #      that is left, so the one thing the ladder is read by was the one
        #      thing nothing measured. My eye caught the first draft's pale-tan
        #      hoard reading BRIGHTER than the stone beneath it; this is that
        #      catch turned into a number.
        rep["value_ladder"] = lum
        if len(lum) < 3:
            rep["errors"].append("VALUE LADDER RED ON EMPTY: only %d tiers measured" % len(lum))
        else:
            for _p, _q in (("t1", "t2"), ("t2", "t3")):
                if lum[_q] - lum[_p] < 0.04:
                    rep["errors"].append(
                        "VALUE LADDER FLAT: %s %0.3f -> %s %0.3f is a step of %0.3f, "
                        "floor 0.040 - at stream distance this is the whole read"
                        % (_p, lum[_p], _q, lum[_q], lum[_q] - lum[_p]))
        hh = hb0.get("h_px", 0)
        if hh <= 0:
            rep["errors"].append("HERO RATIO RED ON EMPTY: hero h_px 0 at el=0")
        else:
            for k in ORDER:
                if sil0[k]["h_px"] <= 0:
                    rep["errors"].append("HERO RATIO RED ON EMPTY: %s h_px 0 at el=0" % k)
                    continue
                want = (rep["tiers"][k]["top_m"] - Z_LO) / T.HERO_STANDS
                got = sil0[k]["h_px"] / float(hh)
                rep.setdefault("hero_ratio", {})[k] = {
                    "want": round(want, 2), "got": round(got, 2),
                    "wall_h_px": sil0[k]["h_px"], "hero_h_px": hh}
                if not (want * 0.88 <= got <= want * 1.12):
                    rep["errors"].append(
                        "WALL AT THE WRONG SIZE AGAINST THE HERO: %s reads %0.2f x the "
                        "hero, should read %0.2f x (wall %d px, hero %d px, el=0)"
                        % (k, got, want, sil0[k]["h_px"], hh))

    rep["what_this_proof_does_not_cover"] = [
        "THE VERTICAL STRETCH. hi-lo = 6.0 + |terrain delta| across the chord, and I cannot "
        "measure that delta from Blender - it needs town.gd's own height_at along the real "
        "ellipse. Every render here is on FLAT ground at exactly 6.0. A 1 m delta stretches the "
        "stakes, posts and merlons 17% taller, which is the one distortion no picture of mine shows.",
        "THE REAL TERRAIN, THE REAL MATERIALS AND THE REAL LIGHT. _stone() is the engine's "
        "material and the engine applies material_override to the MultiMesh - see the wiring note: "
        "the override MUST be dropped or it will paint all three tiers one grey and erase the "
        "whole ladder. No render of mine can show that, because my materials are mine.",
        "THE SEAM BETWEEN SEGMENTS at a stretch other than nominal. The arc is instanced with the "
        "engine's own maths so the seams are real, but only at m=0.60 and flat ground.",
        "THE GATES AND THE TOWERS. _tower() and _gatehouse() are separate procedural geometry and "
        "are untouched: at t3 a bright ashlar wall will meet grey procedural towers. That is a "
        "visible mismatch and it is the next item, not this one.",
        "SOLIDITY above z=%0.2f is NOT measured and must not be: the embrasures between merlons "
        "are open sky ON PURPOSE, so a see-through test over the crenellation band would fail the "
        "one tier that is correct." % CREN_Z,
    ]
    rep["verdict"] = "GREEN" if not rep["errors"] else "RED"
    rep["arc"] = {"i0": int(a.i0), "segments_per_arc": 5, "m": 0.60,
                  "terrain": "FLAT - the one thing this cannot prove"}
    with open(os.path.join(root, "_report%s.json" % (("_" + a.tag) if a.tag else "")), "w") as f:
        json.dump(rep, f, indent=1)
    print("WALLGEN " + json.dumps({
        "verdict": rep["verdict"], "errors": rep["errors"],
        "tiers": {k: [v.get("design_span_m"), v.get("unit_span"), v.get("top_m"),
                      v.get("n_tri"), v.get("glb_mb")] for k, v in rep["tiers"].items()},
        "L_spread": rep["L_spread"], "hero": rep.get("hero"),
        "sil": (rep.get("shots", {}).get("ladder_sheet", {}) or {}).get("silhouette")}))


if __name__ == "__main__":
    main()
