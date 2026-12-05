"""bridgegen - THE BRIDGE TIER LADDER (t1 log+plank / t2 sawn timber / t3 ashlar arches).

WHY. town.gd:_build_bridge() draws the one crossing of the river as a plain BoxMesh deck
(6.4 x 0.45 x 36.0), two BoxMesh rails and four BoxMesh piers, all one trim-sheet wood. At town
level 9 the wall, towers, gate, hall and chapel are cut stone and the only way across the river
is still a brown slab. This closes that.

ENVELOPE, READ NOT GUESSED (town.gd:_build_bridge, RIVER_W 7.0, RIVER_BANK 9.0, RIVER_BED -2.6,
WATER_Y -0.9): half = RIVER_W + RIVER_BANK + 1.5 = 17.5, deck length half*2+1 = 36.0 along game Z,
deck width 6.4 along game X, deck centre y 0.55 (top 0.775), rails at x +-3.0, piers at +-RIVER_W*0.55
= +-3.85 from the river line, x +-2.4. The approach road is 6.0 wide and ends at the deck.
ONE MODULE: town_bridge_t{1,2,3}.glb, origin = deck centre at ground level (x 0, y 0). Blender Y is
the long axis (glTF -Z / game Z), X across. The walking plane stays at +0.775 in EVERY tier so no
pathing changes (a humpback would). The engine spawns it at (0, 0, rz) with no scale.
WEAR IS THE WHOLE POINT:
  t1 dark make-do   - three round log stringers on leaning timber piles, a deck of mixed planks with
                      gaps and grey repair boards, lashed pole rail on ONE side, broken on the other,
                      earth heaps at both ends.
  t2 mid, improving - squared beams on braced pile bents, tight sawn planks, kerbs, a proper post and
                      two-rail fence, rubble footings and a few pale new boards.
  t3 bright, new    - coursed ashlar: three segmental arches over cutwater piers, parapets with
                      pale coping, a sett roadway, dressed voussoirs. Same deck height.
"""
import argparse, json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy, numpy as np
from mathutils import Matrix, Vector

import lordgen as G
import lordlib as L
import townlib as T

W5 = r"C:\hd adventure\bellmire-art"
ORDER = ("t1", "t2", "t3")
BX = 3.6                 # half width ceiling
BY = 18.3                # half length ceiling
BZ = (-3.25, 3.25)       # z range ceiling
DT = 0.775               # deck top, the walking plane (town.gd deck_y 0.55 + 0.45/2)
WATER_Y = -0.9
SPACING = 11.0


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


def M(name, rgb, rough=0.9, metal=0.0):
    return L.mat_solid(name, rgb, rough, metal)


def log_y(acc, x, y0, y1, z, r1, r2, seg=8, rot_x=0.0, rot_z=0.0):
    """A round log lying along +Y from y0 to y1 (cone is +Z, base at 0)."""
    acc.add(L.cone(r1, r2, y1 - y0, seg=seg), loc=(x, y0, z), rot=(-math.pi / 2.0 + rot_x, 0, rot_z))


def log_x(acc, y, x0, x1, z, r1, r2, seg=8):
    acc.add(L.cone(r1, r2, x1 - x0, seg=seg), loc=(x0, y, z), rot=(0, math.pi / 2.0, 0))


def pile(acc, x, y, z0, z1, r, lean_x=0.0, lean_y=0.0, seg=8):
    acc.add(L.cone(r, r * 0.8, z1 - z0, seg=seg), loc=(x, y, z0), rot=(lean_y, lean_x, 0))


def brace(acc, x0, z0, x1, z1, y, t=0.12):
    dx, dz = x1 - x0, z1 - z0
    ln = math.hypot(dx, dz)
    ang = -math.atan2(dz, dx)
    acc.add(L.box(ln, t, t), loc=((x0 + x1) / 2.0, y, (z0 + z1) / 2.0), rot=(0, ang, 0))


# =============================================================== T1
def bridge_t1():
    r = _rng(311)
    wood = M("br_t1_wood", (0.150, 0.118, 0.088), 0.92)
    old = M("br_t1_oldplank", (0.095, 0.078, 0.058), 0.95)
    grey = M("br_t1_patch", (0.27, 0.22, 0.165), 0.92)
    earth = M("br_t1_earth", (0.13, 0.105, 0.078), 0.95)
    rope = M("br_t1_rope", (0.33, 0.27, 0.18), 0.95)
    stone = M("br_t1_stone", (0.30, 0.28, 0.24), 0.95)
    out = []
    # --- earth heaps and sleeper logs at both ends
    e = Acc()
    for sy in (-1, 1):
        for i in range(12):
            e.add(L.sphere(0.55 + r() * 0.35, 0.55 + r() * 0.35, 0.26, seg=8, rings=5),
                  loc=((r() - 0.5) * 5.4, sy * (16.1 + r() * 1.1), 0.05))
    out.append(("earth", e, earth))
    st = Acc()
    for sy in (-1, 1):
        for k in range(5):
            st.add(L.sphere(0.2 + r() * 0.12, 0.2 + r() * 0.12, 0.16, seg=6, rings=4),
                   loc=((r() - 0.5) * 4.6, sy * (16.8 + r() * 0.8), 0.18))
    out.append(("stones", st, stone))
    # --- stringers + cross beams + piles
    f = Acc()
    for x in (-1.9, 0.0, 1.9):
        log_y(f, x + (r() - 0.5) * 0.1, -17.7, 17.7, 0.17, 0.24, 0.20)
    for sy in (-1, 1):
        log_x(f, sy * 17.1, -2.9, 2.9, 0.10, 0.14, 0.14)
    for yb in (-3.85, 3.85, -10.2, 10.2):
        for x in (-2.3, 2.3):
            pile(f, x + (r() - 0.5) * 0.2, yb + (r() - 0.5) * 0.15, -3.2, 0.10, 0.20,
                 lean_x=(r() - 0.5) * 0.07, lean_y=(r() - 0.5) * 0.05)
        f.add(L.box(5.2, 0.26, 0.26), loc=(0.0, yb, -0.02))
        brace(f, -2.3, -1.6, 2.3, 0.0, yb + 0.22)
    y = -16.9
    while y < 16.9:
        f.add(L.box(5.5, 0.18, 0.2), loc=(0.0, y, 0.56))
        y += 3.4
    out.append(("frame", f, wood))
    # --- planks: mixed widths, gaps, patches
    p, q, d = Acc(), Acc(), Acc()
    y = -17.35
    prev_gap = False
    while y < 17.2:
        w = 0.22 + r() * 0.13
        gap = (not prev_gap) and r() < 0.07 and abs(y) < 15.5
        prev_gap = gap
        if not gap:
            lenx = 5.55 + (r() - 0.5) * 0.18
            tgt = q if r() < 0.15 else (d if r() < 0.25 else p)
            tgt.add(L.box(lenx, w - 0.03, 0.09), loc=((r() - 0.5) * 0.12, y + w / 2.0, DT - 0.045),
                    rot=((r() - 0.5) * 0.03, 0, (r() - 0.5) * 0.03))
        y += w
    out.append(("planks", p, wood))
    out.append(("old", d, old))
    out.append(("repairs", q, grey))
    # --- rail: east side whole, west side broken
    rl, rp = Acc(), Acc()
    for side, whole in ((1, True), (-1, False)):
        xs = side * 2.82
        ys = [-16.0 + k * 3.2 for k in range(11)]
        for k, yy in enumerate(ys):
            if (not whole) and k in (3, 4, 5, 6):
                if k == 4:
                    rl.add(L.cone(0.1, 0.07, 0.45, seg=6), loc=(xs, yy, DT - 0.05))     # snapped stub
                continue
            lean = (r() - 0.5) * 0.12
            pile(rl, xs, yy, DT - 0.1, DT + 1.0, 0.095, lean_x=lean, lean_y=(r() - 0.5) * 0.08, seg=6)
        for k in range(len(ys) - 1):
            if (not whole) and k in (2, 3, 4, 5, 6):
                continue
            ya, yb2 = ys[k] - 0.2, ys[k + 1] + 0.2
            log_y(rl, xs + (r() - 0.5) * 0.05, ya, yb2, DT + 0.86 + (r() - 0.5) * 0.08, 0.07, 0.065, seg=6)
            if whole:
                log_y(rl, xs, ya, yb2, DT + 0.46 + (r() - 0.5) * 0.1, 0.05, 0.05, seg=6)
        if whole:
            for yy in ys:
                rp.add(L.box(0.07, 0.07, 0.34), loc=(xs, yy + 0.05, DT + 0.82))              # rope lashing
    out.append(("rail", rl, old))
    out.append(("rope", rp, rope))
    return out


# =============================================================== T2
def bridge_t2():
    r = _rng(312)
    wA = M("br_t2_woodA", (0.190, 0.145, 0.100), 0.9)
    wB = M("br_t2_woodB", (0.165, 0.128, 0.090), 0.92)
    new = M("br_t2_newwood", (0.43, 0.32, 0.20), 0.85)
    rub = M("br_t2_rubble", (0.33, 0.31, 0.27), 0.95)
    cap = M("br_t2_coping", (0.50, 0.48, 0.43), 0.9)
    iron = M("br_t2_iron", (0.08, 0.075, 0.07), 0.6, 0.3)
    out = []
    # --- rubble footings at both ends, coursed loosely, with a coping
    a, c = Acc(), Acc()
    for sy in (-1, 1):
        a.add(L.box(5.9, 2.0, 1.1), loc=(0.0, sy * 17.0, -0.25))
        for i in range(22):
            a.add(L.box(0.5 + r() * 0.5, 0.4 + r() * 0.4, 0.3 + r() * 0.3),
                  loc=((r() - 0.5) * 5.2, sy * (16.1 + r() * 1.8), 0.15 + r() * 0.3),
                  rot=((r() - 0.5) * 0.3, (r() - 0.5) * 0.3, r() * 3.0))
        c.add(L.box(6.0, 0.55, 0.18), loc=(0.0, sy * 16.4, 0.45))
    out.append(("rubble", a, rub))
    out.append(("coping", c, cap))
    # --- bents: three posts, cap beam, X braces
    f = Acc()
    for yb in (-3.85, 3.85, -10.2, 10.2, -15.0, 15.0):
        for x in (-2.2, 0.0, 2.2):
            f.add(L.box(0.34, 0.34, 3.35), loc=(x, yb, -1.5))
        f.add(L.box(5.6, 0.38, 0.30), loc=(0.0, yb, 0.10))
        brace(f, -2.2, -2.6, 0.0, 0.0, yb - 0.24, 0.13)
        brace(f, 2.2, -2.6, 0.0, 0.0, yb + 0.24, 0.13)
    for x in (-2.0, 0.0, 2.0):
        f.add(L.box(0.30, 35.6, 0.34), loc=(x, 0.0, 0.43))
    out.append(("frame", f, wB))
    # --- planks, tight, two tones, a few new
    pa, pb, pn = Acc(), Acc(), Acc()
    y = -17.6
    k = 0
    while y < 17.4:
        w = 0.18
        tgt = pn if r() < 0.045 else (pa if (k + (r() < 0.3)) % 2 == 0 else pb)
        tgt.add(L.box(6.0, w - 0.025, 0.12), loc=(0.0, y + w / 2.0, DT - 0.06))
        y += w
        k += 1
    out.append(("planksA", pa, wA))
    out.append(("planksB", pb, wB))
    out.append(("newplanks", pn, new))
    # --- kerbs, posts, rails
    k_, rn = Acc(), Acc()
    for sx in (-1, 1):
        k_.add(L.box(0.22, 35.8, 0.22), loc=(sx * 2.92, 0.0, DT + 0.11))
        for i in range(15):
            yy = -16.8 + i * 2.4
            tgt = rn if i in (4, 11) else k_
            tgt.add(L.box(0.24, 0.24, 1.12), loc=(sx * 2.92, yy, DT + 0.62))
            tgt.add(L.box(0.32, 0.32, 0.07), loc=(sx * 2.92, yy, DT + 1.2))
        k_.add(L.box(0.17, 35.8, 0.17), loc=(sx * 2.92, 0.0, DT + 1.02))
        k_.add(L.box(0.11, 35.8, 0.11), loc=(sx * 2.92, 0.0, DT + 0.62))
    out.append(("rail", k_, wA))
    out.append(("newposts", rn, new))
    nl = Acc()
    for sy in (-1, 1):
        for sx in (-1, 1):
            nl.add(L.box(0.30, 0.06, 0.10), loc=(sx * 2.92, sy * 17.4, DT + 0.5))              # iron strap on end posts
    out.append(("straps", nl, iron))
    return out


# =============================================================== T3
ARCHES = [(0.0, 6.2, 1.1, -1.1), (7.1, 5.0, 0.9, -0.9), (-7.1, 5.0, 0.9, -0.9)]
WT = 0.45


def _ageom(a):
    yc, c, rise, zs = a
    R = (c * c) / (8.0 * rise) + rise / 2.0
    zc = zs + rise - R
    a0 = math.asin((c / 2.0) / R)
    return R, zc, a0


def arch_ring(acc, a, xc, depth, wt, n):
    yc, c, rise, zs = a
    R, zc, a0 = _ageom(a)
    Rm = R + wt / 2.0
    for k in range(n):
        phi = (math.pi / 2.0 - a0) + 2.0 * a0 * (k / float(n - 1))
        y = yc + Rm * math.cos(phi)
        z = zc + Rm * math.sin(phi)
        ln = (2.0 * a0 * Rm / (n - 1)) * 1.04
        acc.add(L.box(depth, ln, wt), loc=(xc, y, z), rot=(phi - math.pi / 2.0, 0, 0))


def in_opening(y, z):
    if abs(y) > 16.0 and z < -1.0:
        return True                                    # buried at the ends: no plates below ground
    if abs(y) > 9.0 and z < -2.4:
        return True                                    # the bank slope hides everything under -2.4 out here
    for a in ARCHES:
        yc, c, rise, zs = a
        R, zc, a0 = _ageom(a)
        if abs(y - yc) < c / 2.0 and z < zs:
            return True
        if z >= zs - 0.01 and abs(y - yc) < c / 2.0 + WT and (y - yc) ** 2 + (z - zc) ** 2 < (R + 0.3) ** 2:
            return True
    return False


def crs_x(A, B, ylo, yhi, zlo, zhi, lift, xs, xo, seed, skip=None, wmin=0.8, wvar=0.5):
    r = _rng(seed)
    n = int((zhi - zlo) / lift + 0.5)
    for i in range(n):
        z = zlo + i * lift
        u = ylo + (0.0 if i % 2 == 0 else -0.5 + r() * 0.2)
        k = 0
        while u < yhi - 0.05:
            w = wmin + r() * wvar
            lo, hi = max(u, ylo), min(u + w, yhi)
            zc = z + lift / 2.0
            if hi - lo > 0.12:
                yc = (lo + hi) / 2.0
                ok = True
                if skip is not None:
                    for cy in (lo, hi):
                        for cz in (z, z + lift):
                            if skip(cy, cz):
                                ok = False
                    if skip(yc, zc):
                        ok = False
                if ok:
                    tgt = A if (i + k) % 2 == 0 else B
                    for sx in xs:
                        tgt.add(L.box(xo, hi - lo - 0.03, lift - 0.03), loc=(sx, yc, zc))
            u += w
            k += 1


def crs_y(A, B, xlo, xhi, zlo, zhi, lift, y, yo, seed, sign):
    r = _rng(seed)
    n = int((zhi - zlo) / lift + 0.5)
    for i in range(n):
        z = zlo + i * lift
        u = xlo + (0.0 if i % 2 == 0 else -0.5)
        k = 0
        while u < xhi - 0.05:
            w = 0.8 + r() * 0.5
            lo, hi = max(u, xlo), min(u + w, xhi)
            if hi - lo > 0.12:
                tgt = A if (i + k) % 2 == 0 else B
                tgt.add(L.box(hi - lo - 0.03, yo, lift - 0.03), loc=((lo + hi) / 2.0, y * sign, z + lift / 2.0))
            u += w
            k += 1


def prism_tri(xb, xt, yh, z0, z1):
    v = [Vector((xb, -yh, z0)), Vector((xb, yh, z0)), Vector((xt, 0.0, z0)),
         Vector((xb, -yh, z1)), Vector((xb, yh, z1)), Vector((xt, 0.0, z1))]
    sgn = 1.0 if xt > xb else -1.0
    if sgn > 0:
        f = [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)]
    else:
        f = [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]
    return v, f


def bridge_t3():
    r = _rng(313)
    sa = M("br_t3_ashlarA", (0.70, 0.675, 0.62), 0.85)
    sb = M("br_t3_ashlarB", (0.62, 0.60, 0.55), 0.85)
    pale = M("br_t3_dressed", (0.78, 0.75, 0.69), 0.82)
    cor = M("br_t3_core", (0.30, 0.29, 0.27), 0.95)
    set1 = M("br_t3_settA", (0.50, 0.48, 0.44), 0.9)
    set2 = M("br_t3_settB", (0.42, 0.405, 0.375), 0.9)
    out = []
    SLAB_TOP = 0.72
    c = Acc()
    c.add(L.box(6.3, 36.0, 0.42), loc=(0.0, 0.0, 0.51))                         # deck slab
    for sy in (-1, 1):
        c.add(L.box(6.3, 6.4, 3.02), loc=(0.0, sy * 12.8, -0.79))              # abutment mass, bank slope
        c.add(L.box(6.3, 2.0, 1.72), loc=(0.0, sy * 17.0, -0.14))              # end block, sunk 1.0 below ground
        c.add(L.box(6.0, 1.5, 3.5), loc=(0.0, sy * 3.85, -1.45))               # pier shaft to slab
    for sy in (-1, 1):
        c.add(prism_tri(3.0, 3.5, 0.75, -3.2, -0.4), loc=(0.0, sy * 3.85, 0.0))      # cutwaters, up and downstream
        c.add(prism_tri(-3.0, -3.5, 0.75, -3.2, -0.4), loc=(0.0, sy * 3.85, 0.0))
    out.append(("core", c, cor))
    A, B = Acc(), Acc()
    for a in ARCHES:                                                           # barrel vaults
        arch_ring(A, a, 0.0, 6.3, WT, 13)
    out.append(("barrel", A, sb))
    # spandrel + abutment + pier faces, ashlar, recessed 0.03 behind the voussoir faces
    A, B = Acc(), Acc()
    crs_x(A, B, -18.0, 18.0, -3.2, SLAB_TOP, 0.55, (-3.20, 3.20), 0.14, 21, skip=in_opening)
    out.append(("ashlarA", A, sa))
    out.append(("ashlarB", B, sb))
    d = Acc()
    for a in ARCHES:
        for sx in (-1, 1):
            arch_ring(d, a, sx * 3.27, 0.20, WT + 0.06, 15)
    for sx in (-1, 1):
        d.add(L.box(0.2, 36.2, 0.16), loc=(sx * 3.27, 0.0, 0.64))              # string course under the parapet
    out.append(("dressed", d, pale))
    # parapets + end posts + coping
    pa, pb = Acc(), Acc()
    pw = Acc()
    for sx in (-1, 1):
        pw.add(L.box(0.5, 35.6, 0.93), loc=(sx * 3.0, 0.0, SLAB_TOP + 0.465))
        pw.add(L.box(0.78, 36.4, 0.13), loc=(sx * 3.0, 0.0, SLAB_TOP + 0.93 + 0.065))
        for sy in (-1, 1):
            pw.add(L.box(0.78, 0.78, 1.40), loc=(sx * 3.0, sy * 17.65, SLAB_TOP + 0.70))
            pw.add(L.box(0.94, 0.94, 0.14), loc=(sx * 3.0, sy * 17.65, SLAB_TOP + 1.47))
    out.append(("parapet", pw, pale))
    crs_x(pa, pb, -17.2, 17.2, SLAB_TOP, SLAB_TOP + 0.92, 0.46, (-3.27, 3.27), 0.08, 31, wmin=1.0, wvar=0.5)
    crs_x(pa, pb, -17.2, 17.2, SLAB_TOP, SLAB_TOP + 0.92, 0.46, (-2.73, 2.73), 0.08, 32, wmin=1.0, wvar=0.5)
    out.append(("parapetA", pa, sa))
    out.append(("parapetB", pb, sb))
    # sett roadway, top exactly at DT
    s1, s2 = Acc(), Acc()
    y = -17.4
    ri = 0
    while y < 17.2:
        h = 0.8
        x = -2.7 + (0.0 if ri % 2 == 0 else -0.45)
        k = 0
        while x < 2.7:
            w = 0.9
            lo, hi = max(x, -2.7), min(x + w, 2.7)
            if hi - lo > 0.1:
                (s1 if (ri + k) % 2 == 0 else s2).add(L.box(hi - lo - 0.04, h - 0.04, 0.06),
                                                      loc=((lo + hi) / 2.0, y + h / 2.0, DT - 0.03))
            x += w
            k += 1
        y += h
        ri += 1
    out.append(("settA", s1, set1))
    out.append(("settB", s2, set2))
    return out


BUILD = {"t1": bridge_t1, "t2": bridge_t2, "t3": bridge_t3}


def _join(objs, name):
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    j = bpy.context.view_layer.objects.active
    j.name = name
    j.select_set(False)
    return j


def terrain(x0, x1):
    """The river bank profile from town.gd constants: bed -2.6 inside RIVER_W 7, smoothstep up to 0 over RIVER_BANK 9."""
    ys = [float(v) for v in np.linspace(-46.0, 46.0, 93)]
    verts, faces = [], []
    for y in ys:
        d = abs(y)
        t = min(1.0, max(0.0, (d - 7.0) / 9.0))
        s = t * t * (3.0 - 2.0 * t)
        z = -2.6 * (1.0 - s)
        verts.append(Vector((x0, y, z)))
        verts.append(Vector((x1, y, z)))
    for i in range(len(ys) - 1):
        a, b, c, d2 = 2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2
        faces.append((a, d2, c, b))
    return verts, faces


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=W5)
    ap.add_argument("--only", default="")
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    root = os.path.join(a.repo, "renders", "art", "bridge")
    os.makedirs(root, exist_ok=True)
    outdir = os.path.join(a.repo, "assets", "buildings")
    rep = {"errors": [], "tiers": {}}
    eps = 1e-3
    for key in ORDER:
        G.purge()
        scene, eng = T.scene_setup(1200, 900)
        parts = BUILD[key]()
        for nm, acc, mat in parts:
            assert acc.v, "%s %s EMPTY" % (key, nm)
        objs = [L.make("bridge_%s_%s" % (key, nm), acc.v, acc.f, mat) for nm, acc, mat in parts]
        bpy.context.view_layer.update()
        j = _join(objs, "town_bridge_%s" % key)
        if len(j.data.materials) != len({m.name for _n, _a, m in parts}):
            rep["errors"].append("%s LOST A MATERIAL IN THE JOIN" % key)
        mn, mx, pts = G.world_bounds([j])
        d = {"x": [round(mn.x, 3), round(mx.x, 3)], "y": [round(mn.y, 3), round(mx.y, 3)],
             "z": [round(mn.z, 3), round(mx.z, 3)],
             "n_tri": sum(len(p.vertices) - 2 for p in j.data.polygons), "n_surface": len(j.data.materials)}
        if mn.x < -BX - eps or mx.x > BX + eps or mn.y < -BY - eps or mx.y > BY + eps:
            rep["errors"].append("%s LEAVES THE ENVELOPE: x %.3f..%.3f y %.3f..%.3f" % (key, mn.x, mx.x, mn.y, mx.y))
        if mn.z < BZ[0] - eps or mx.z > BZ[1] + eps:
            rep["errors"].append("%s LEAVES z %.2f..%.2f: %.3f..%.3f" % (key, BZ[0], BZ[1], mn.z, mx.z))
        glb = os.path.join(outdir, "town_bridge_%s.glb" % key)
        ok, note = G.export_glb([j], glb)
        d["glb_ok"] = ok
        if not ok:
            rep["errors"].append("%s EXPORT FAILED: %s" % (key, note))
        else:
            d["glb_kb"] = round(os.path.getsize(glb) / 1024.0, 1)
        rep["tiers"][key] = d
    with open(os.path.join(root, "_report_build.json"), "w") as fh:
        json.dump(rep, fh, indent=1)
    if a.only == "build":
        print("BRIDGEGEN BUILD", "RED" if rep["errors"] else "GREEN", json.dumps(rep["errors"]), json.dumps(rep["tiers"]))
        return

    # ------------------------------------------------ re-import + fit renders
    G.purge()
    RX, RY = 1400, 1000
    scene, eng = T.scene_setup(RX, RY)
    placed = {}
    for i, key in enumerate(ORDER):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(outdir, "town_bridge_%s.glb" % key))
        srcs = [o for o in bpy.data.objects if o not in before and o.type == 'MESH']
        if len(srcs) != 1:
            rep["errors"].append("%s RE-IMPORT HAS %d MESHES" % (key, len(srcs)))
        for ob in srcs:
            mw = ob.matrix_world.copy()
            ob.data.transform(mw)
            ob.parent = None
            ob.matrix_world = Matrix.Identity(4)
            ob.location = (i * SPACING, 0.0, 0.0)
        for o in list(bpy.data.objects):
            if o in before or o.type == 'MESH':
                continue
            try:
                bpy.data.objects.remove(o)
            except Exception:
                pass
        bpy.context.view_layer.update()
        placed[key] = srcs
    subj_all = [o for k in ORDER for o in placed[k]]
    # the body: the river bank profile, the water, the approach road
    gmat = M("env_bank", (0.17, 0.20, 0.11), 0.95)
    wmat = M("env_water", (0.10, 0.17, 0.21), 0.15)
    rmat = M("env_road", (0.36, 0.34, 0.30), 0.9)
    env_t = {}
    for i, key in enumerate(ORDER):
        cx = i * SPACING
        tv, tf = terrain(cx - 9.0, cx + 9.0)
        ter = L.make("env_terrain%d" % i, tv, tf, gmat)
        wv, wf = L.box(18.0, 27.0, 0.05)
        wat = L.make("env_water%d" % i, wv, wf, wmat)
        wat.location = (cx, 0.0, WATER_Y)
        lst = [ter, wat]
        for sy in (-1, 1):
            rv, rf = L.box(6.0, 28.0, 0.06)
            ro = L.make("env_road%d_%d" % (i, sy), rv, rf, rmat)
            ro.location = (cx, sy * 32.0, 0.03)
            lst.append(ro)
        env_t[i] = lst
    env = sum(env_t.values(), [])
    hero, hero_all = T.add_hero(0.0)
    bpy.context.view_layer.update()
    heroes_z0 = {o.name: o.location.z for o in hero_all if o.parent is None}
    a_mn, a_mx, all_pts = G.world_bounds(subj_all + env + hero)
    G.add_lights((a_mn + a_mx) * 0.5, (a_mx - a_mn).length * 0.5, (1.0, 0.95, 0.88))
    cam, cam_d = T.new_ortho_cam(scene)

    def env_pts(i):
        cx = i * SPACING
        return [Vector((cx + sx * BX, sy * BY, sz)) for sx in (-1, 1) for sy in (-1, 1) for sz in (BZ[0], BZ[1])]

    def set_hero(i, y):
        for o in hero_all:
            if o.parent is None:
                o.location = (i * SPACING, y, heroes_z0[o.name] + DT)
        bpy.context.view_layer.update()

    def shoot(name, objs_sub, pts, az, el, resx=RX, resy=RY, pad=1.08, ground=True, heroes=True, tier=None):
        show = set(env if tier is None else env_t[tier])
        for o in env:
            o.hide_render = (not ground) or (o not in show)
        for o in subj_all:
            o.hide_render = o not in objs_sub
        for o in hero:
            o.hide_render = (not heroes) or (o not in objs_sub)
        bpy.context.view_layer.update()
        ctr = sum(pts, Vector()) / len(pts)
        rad = max((q - ctr).length for q in pts)
        scene.render.resolution_x, scene.render.resolution_y = resx, resy
        T.aim_cam(cam, cam_d, pts, ctr, rad, az, el, resx, resy, pad=pad, clip_pts=all_pts)
        p = os.path.join(root, name)
        scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        return p

    def verify(p, with_ground):
        arr = G.read_png(p)
        opaque = int((arr[:, :, 3] > 0.5).sum())
        brd = T.border_px(p)
        ent = {"opaque_px": opaque, "frac": round(opaque / float(arr.shape[0] * arr.shape[1]), 4), "border_px": brd}
        if opaque < 20000:
            rep["errors"].append("%s IS BLANK/TINY: %d opaque px" % (os.path.basename(p), opaque))
        if (not with_ground) and brd:
            rep["errors"].append("%s SUBJECT TOUCHES THE FRAME: %d border px" % (os.path.basename(p), brd))
        return ent

    rep["shots"] = {}
    set_hero(0, -6.0)
    # ladder, end-on views: three tiers in a row, one frame
    allpts = sum([env_pts(i) for i in range(3)], [])
    for nm, az, el in (("ladder_front", 0.0, 9.0), ("ladder_3q", 38.0, 16.0), ("ladder_back", 180.0, 9.0)):
        p = shoot("_%s.png" % nm, subj_all, allpts, az, el, resx=2200, resy=900, heroes=False)
        rep["shots"][nm] = verify(p, True)
        pn = shoot("_%s_nogr.png" % nm, subj_all, allpts, az, el, resx=2200, resy=900, ground=False, heroes=False)
        rep["shots"][nm + "_nogr"] = verify(pn, False)
    # per tier: front (end-on), 3q, side (broadside), back; all on the identical envelope frame
    for i, key in enumerate(ORDER):
        for nm, az, el, rx, ry in (("front", 0.0, 10.0, 1200, 900), ("3q", 35.0, 20.0, 1800, 1000),
                                   ("side", 90.0, 8.0, 2400, 620), ("back", 180.0, 10.0, 1200, 900)):
            p = shoot("%s_%s.png" % (key, nm), placed[key], env_pts(i), az, el, resx=rx, resy=ry, pad=1.10, heroes=False, tier=i)
            rep["shots"]["%s_%s" % (key, nm)] = verify(p, True)
            pn = shoot("%s_%s_nogr.png" % (key, nm), placed[key], env_pts(i), az, el, resx=rx, resy=ry, pad=1.10,
                       ground=False, heroes=False, tier=i)
            rep["shots"]["%s_%s_nogr" % (key, nm)] = verify(pn, False)
    # the hero on the deck: end-on at the near end, broadside mid-river, 3q
    for i, key in enumerate(ORDER):
        for nm, az, el, rx, ry, yy in (("hero_front", 0.0, 8.0, 1200, 900, -9.0), ("hero_side", 90.0, 6.0, 2400, 620, 0.0),
                                       ("hero_3q", 35.0, 14.0, 1800, 1000, -3.0)):
            set_hero(i, yy)
            p = shoot("%s_%s.png" % (key, nm), placed[key] + list(hero), env_pts(i), az, el, resx=rx, resy=ry, pad=1.10, tier=i)
            rep["shots"]["%s_%s" % (key, nm)] = verify(p, True)
            pn = shoot("%s_%s_nogr.png" % (key, nm), placed[key] + list(hero), env_pts(i), az, el, resx=rx, resy=ry,
                       pad=1.10, ground=False, tier=i)
            rep["shots"]["%s_%s_nogr" % (key, nm)] = verify(pn, False)
    # side-by-side broadside composite (identical frame per tier, so scale is faithful)
    for nm, suf in (("ladder_side", "side"), ("ladder_hero_side", "hero_side")):
        arrs = [G.read_png(os.path.join(root, "%s_%s.png" % (k, suf))) for k in ORDER]
        h, w = arrs[0].shape[0], arrs[0].shape[1]
        big = np.concatenate(arrs, axis=0)[::-1]           # read_png is top-down, the pixel buffer is bottom-up: t1 on top
        img = bpy.data.images.new(nm, w, h * 3, alpha=True)
        img.colorspace_settings.name = 'Non-Color'
        img.pixels.foreach_set(big.astype(np.float32).ravel())
        img.filepath_raw = os.path.join(root, "_%s.png" % nm)
        img.file_format = 'PNG'
        img.save()
        bpy.data.images.remove(img)
        rep["shots"][nm] = verify(os.path.join(root, "_%s.png" % nm), True)
    lum = {}
    for key in ORDER:
        arr = G.read_png(os.path.join(root, "%s_side_nogr.png" % key))
        mm = arr[:, :, 3] > 0.5
        rgb = arr[:, :, :3][mm]
        lum[key] = round(float((rgb * np.array([0.2126, 0.7152, 0.0722])).sum(axis=1).mean()), 4)
    rep["luminance"] = lum
    if not (lum["t1"] < lum["t2"] < lum["t3"]):
        rep["errors"].append("VALUE LADDER NOT RISING: %s" % lum)
    rep["verdict"] = "RED" if rep["errors"] else "GREEN"
    with open(os.path.join(root, "_report.json"), "w") as fh:
        json.dump(rep, fh, indent=1)
    print("BRIDGEGEN", rep["verdict"], json.dumps(rep["errors"]), json.dumps(lum))


main()
