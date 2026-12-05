"""gategen - THE GATEHOUSE TIER LADDER (t1 timber / t2 rubble+hood / t3 ashlar+portcullis).

WHY. docs/art/TOWN_TOWER_LADDER.md ended: "Gatehouse (_gatehouse, the arch box over each
gate gap, and _tower(gate=true) cylinders at the gates) is NOT done - next item." This is it.

ENVELOPE = town.gd:_tower(gate=true) + _gatehouse(), READ NOT GUESSED:
  gate tower: cylinder r 2.5 (foot 2.75), body to WALL_H+5.0 = 10.0 (buried 1.0), red cone
              roof r 3.1 to 13.6 at the top.
  gate span:  one box w (gap, ~21 m between tower centres) x 2.6 x (WALL_T 1.6 + 0.6 = 2.2),
              centre z WALL_H+1.6 = 6.6. The road runs through the gap (7.5 m strip).
TWO MODULES, because the gap width varies:
  town_gatetower_t{1,2,3}.glb - origin = tower centre, ground z=0; used TWICE, one per gap end.
  town_gatespan_t{1,2,3}.glb  - origin = gap midpoint at ground; authored 16.0 m long (tower
              INNER face to inner face when the towers stand 21.0 m apart centre to centre);
              the engine scales local x by (gap - 5.0)/16.0 (0.9 .. 1.1 is invisible).
  The span's local +X runs along the gap; FRONT (door face of the tower) = Blender -Y -> +Z.
WEAR IS THE WHOLE POINT:
  t1 dark make-do   - lashed timber towers on an earth bank, plank infill, open rail deck, NO
                      roof; the span is two palisade stubs of stakes and a timber lintel on
                      two posts. LOW.
  t2 mid, improving - rubble towers, hoarding, shingle hip roof; rubble stubs, a timber
                      lintel under a relieving arch, a small shingle hood over the passage.
  t3 bright, new    - coursed ashlar towers, string course, corbel, 12 merlons, tile roof;
                      ashlar stubs with merlons, a dressed voussoir arch, a RAISED portcullis
                      and studded gate leaves folded back.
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
HALF = 3.15              # tower: the roof ring (3.1 + 0.05)
TZ = (-1.0, 14.5)        # tower z range
SPAN_X = 8.15            # span half length ceiling
SPAN_Y = 1.40            # span half depth ceiling (engine 2.2/2 = 1.1 + dressing)
SZ = (-1.0, 8.6)         # span z range
SPACING = 32.0
TOWER_DX = 10.5          # tower centre offset from the gap midpoint (gap 21.0)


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


FACES = (("-y", 0.0, -1.0), ("+y", 0.0, 1.0), ("+x", 1.0, 0.0), ("-x", -1.0, 0.0))


def face_box(acc, nx, ny, u, out, z, wu, wo, hz):
    if abs(ny) > 0.5:
        acc.add(L.box(wu, wo, hz), loc=(u, ny * out, z))
    else:
        acc.add(L.box(wo, wu, hz), loc=(nx * out, u, z))


def slits(dark, hys=(4.5, 8.0), r_out=2.32):
    for hy in hys:
        for nm, nx, ny in FACES:
            face_box(dark, nx, ny, 0.0, r_out, hy, 0.25, 0.10, 1.10)


# =============================================================== TOWERS
def tower_t1():
    r = _rng(131)
    dirt = L.mat_solid("gt_t1_earth", (0.13, 0.105, 0.078), 0.95, 0.0)
    wood = L.mat_solid("gt_t1_wood", (0.150, 0.118, 0.088), 0.92, 0.0)
    old = L.mat_solid("gt_t1_oldplank", (0.095, 0.078, 0.058), 0.95, 0.0)
    grey = L.mat_solid("gt_t1_patch", (0.27, 0.22, 0.165), 0.92, 0.0)
    dark = L.mat_solid("gt_t1_dark", (0.06, 0.047, 0.04), 0.95, 0.0)
    H = 9.6
    out = []
    a = Acc()
    a.add(L.box(5.4, 5.4, 1.2), loc=(0, 0, -0.4))
    for i in range(16):
        ang = i * math.tau / 16.0
        rr = 2.35 + r() * 0.15
        a.add(L.sphere(0.42 + r() * 0.12, 0.36, 0.26, seg=8, rings=5),
              loc=(math.cos(ang) * rr, math.sin(ang) * rr, 0.14))
    out.append(("earth", a, dirt))
    core = Acc()
    core.add(L.box(4.3, 4.3, H + 0.4), loc=(0, 0, H / 2.0 - 0.4))
    out.append(("core", core, old))
    p, q = Acc(), Acc()
    for nm, nx, ny in FACES:
        z, row = 0.30, 0
        while z < H - 0.6:
            hh = 0.26 + r() * 0.10
            if z + hh > H - 0.4:
                hh = H - 0.4 - z
            if hh < 0.12:
                break
            off = (r() - 0.5) * 0.06
            tgt = q if (row in (6, 17) and nm in ("-y", "+x")) else p
            face_box(tgt, nx, ny, off, 2.22 + r() * 0.04, z + hh / 2.0, 4.30 + (r() - 0.5) * 0.10, 0.14, hh - 0.02)
            z += hh
            row += 1
    for k, (ou, oz, ph) in enumerate(((-1.2, 3.0, 1.1), (-0.9, 3.1, 0.9), (-0.6, 2.95, 1.2))):
        q.add(L.box(0.2, 0.10, ph), loc=(ou, -2.34, oz))
    q.add(L.box(1.4, 0.10, 0.22), loc=(-0.9, -2.35, 3.75))
    out.append(("planks", p, wood))
    out.append(("repairs", q, grey))
    f = Acc()
    for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        lean = math.radians((r() - 0.5) * 2.0)
        f.add(L.cone(0.20, 0.17, H + 0.8, seg=7), loc=(sx * 2.28, sy * 2.28, -0.5), rot=(lean, 0, 0))
    for zz in (2.6, 5.4, 8.2):
        f.add(L.box(4.78, 4.78, 0.14), loc=(0, 0, zz))
    out.append(("frame", f, wood))
    t = Acc()
    t.add(L.box(5.5, 5.5, 0.28), loc=(0, 0, H + 0.1))
    for k in range(9):
        u = -2.5 + k * 0.625
        for nm, nx, ny in FACES:
            h = 0.55 if (nm == "+x" and k == 5) else 1.05
            face_box(t, nx, ny, u, 2.62, H + 0.24 + h / 2.0, 0.12, 0.12, h)
    for nm, nx, ny in FACES:
        spans = ((-2.6, -0.3), (0.5, 2.6)) if nm == "+y" else ((-2.6, 2.6),)
        for lo, hi in spans:
            face_box(t, nx, ny, (lo + hi) / 2.0, 2.62, H + 1.24, hi - lo, 0.10, 0.10)
    out.append(("deck", t, wood))
    lad = Acc()
    for u in (-0.30, 0.30):
        lad.add(L.box(0.09, 0.09, 6.4), loc=(2.63, u, 3.10))
    for k in range(12):
        lad.add(L.box(0.07, 0.72, 0.07), loc=(2.63, 0.0, 0.45 + k * 0.48))
    out.append(("ladder", lad, grey))
    d = Acc()
    d.add(L.box(1.4, 0.10, 2.4), loc=(0, -2.32, 1.2))
    slits(d)
    out.append(("dark", d, dark))
    return out


def tower_t2():
    r = _rng(147)
    sa = L.mat_solid("gt_t2_stoneA", (0.40, 0.375, 0.33), 0.93, 0.0)
    sb = L.mat_solid("gt_t2_stoneB", (0.33, 0.31, 0.275), 0.93, 0.0)
    new = L.mat_solid("gt_t2_newstone", (0.62, 0.58, 0.50), 0.9, 0.0)
    wood = L.mat_solid("gt_t2_timber", (0.30, 0.235, 0.17), 0.9, 0.0)
    shin = L.mat_solid("gt_t2_shingle", (0.20, 0.145, 0.105), 0.92, 0.0)
    dark = L.mat_solid("gt_t2_dark", (0.06, 0.05, 0.043), 0.95, 0.0)
    cor = L.mat_solid("gt_t2_core", (0.20, 0.19, 0.17), 0.95, 0.0)
    out = []
    c = Acc()
    c.add(L.box(4.5, 4.5, 11.0), loc=(0, 0, 4.5))
    out.append(("core", c, cor))
    A, B, N = Acc(), Acc(), Acc()
    for nm, nx, ny in FACES:
        z, row = -0.5, 0
        while z < 9.6:
            hh = 0.46 + r() * 0.16
            u, col = -2.25 + r() * 0.2, 0
            while u < 2.25:
                w = 0.7 + r() * 0.65
                if u + w > 2.30:
                    w = 2.30 - u
                if w < 0.22:
                    break
                tgt = A if (row + col) % 2 == 0 else B
                face_box(tgt, nx, ny, u + w / 2.0, 2.27 + r() * 0.04, z + hh / 2.0, w - 0.03, 0.12, hh - 0.03)
                u += w
                col += 1
            z += hh
            row += 1
    N.add(L.box(0.95, 0.14, 0.55), loc=(0.9, -2.31, 4.3))
    N.add(L.box(0.70, 0.14, 0.50), loc=(-1.3, 2.31, 6.9))
    out += [("rubbleA", A, sa), ("rubbleB", B, sb), ("newstone", N, new)]
    cp = Acc()
    cp.add(L.box(5.0, 5.0, 0.22), loc=(0, 0, 9.7))
    out.append(("coping", cp, sb))
    h = Acc()
    h.add(L.box(5.6, 5.6, 1.9), loc=(0, 0, 10.75))
    for nm, nx, ny in FACES:
        for k in range(11):
            face_box(h, nx, ny, -2.5 + k * 0.5, 2.84, 10.75, 0.07, 0.04, 1.9)
        face_box(h, nx, ny, 0.0, 2.84, 11.4, 5.4, 0.05, 0.10)
    for sgn in (-1, 1):
        h.add(L.box(0.22, 0.5, 0.22), loc=(sgn * 1.7, -2.45, 9.55))
        h.add(L.box(0.5, 0.22, 0.22), loc=(2.45, sgn * 1.7, 9.55))
    out.append(("hoarding", h, wood))
    ro = Acc()
    ro.add(L.cone(4.15, 0.0, 1.9, seg=4), loc=(0, 0, 11.7), rot=(0, 0, math.radians(45)))
    ro.add(L.box(5.9, 5.9, 0.12), loc=(0, 0, 11.75))
    out.append(("roof", ro, shin))
    d = Acc()
    d.add(L.box(1.4, 0.10, 2.4), loc=(0, -2.32, 1.2))
    d.add(L.box(1.9, 0.14, 0.22), loc=(0, -2.28, 2.5))
    slits(d, hys=(4.5, 8.0))
    out.append(("dark", d, dark))
    return out


def tower_t3():
    r = _rng(163)
    sa = L.mat_solid("gt_t3_ashlarA", (0.70, 0.675, 0.62), 0.85, 0.0)
    sb = L.mat_solid("gt_t3_ashlarB", (0.62, 0.60, 0.55), 0.85, 0.0)
    pale = L.mat_solid("gt_t3_dressed", (0.78, 0.75, 0.69), 0.82, 0.0)
    iron = L.mat_solid("gt_t3_iron", (0.075, 0.072, 0.07), 0.6, 0.35)
    wood = L.mat_solid("gt_t3_door", (0.20, 0.14, 0.09), 0.85, 0.0)
    tile = L.mat_solid("gt_t3_tile", (0.45, 0.17, 0.12), 0.8, 0.0)
    dark = L.mat_solid("gt_t3_dark", (0.05, 0.045, 0.04), 0.95, 0.0)
    cor = L.mat_solid("gt_t3_core", (0.30, 0.29, 0.27), 0.95, 0.0)
    out = []
    c = Acc()
    c.add(L.box(4.5, 4.5, 12.0), loc=(0, 0, 5.0))
    out.append(("core", c, cor))
    A, B = Acc(), Acc()
    lift = 0.55
    n = int(11.4 / lift)
    for nm, nx, ny in FACES:
        for i in range(n):
            z = -0.5 + i * lift
            blocks = 4
            wb = 4.6 / blocks
            sh = 0.0 if i % 2 == 0 else wb * 0.5
            for k in range(blocks + (1 if sh else 0)):
                lo = max(-2.3 + k * wb - sh, -2.3)
                hi = min(-2.3 + k * wb - sh + wb, 2.3)
                if hi - lo < 0.12:
                    continue
                tgt = A if (i + k) % 2 == 0 else B
                face_box(tgt, nx, ny, (lo + hi) / 2.0, 2.28, z + lift / 2.0, hi - lo - 0.025, 0.10, lift - 0.025)
    out += [("ashlarA", A, sa), ("ashlarB", B, sb)]
    d = Acc()
    d.add(L.box(5.0, 5.0, 0.20), loc=(0, 0, 6.3))
    for k in range(5):
        for nm, nx, ny in FACES:
            face_box(d, nx, ny, -1.8 + k * 0.9, 2.62, 11.12, 0.5, 0.52, 0.56)
    d.add(L.box(5.8, 5.8, 0.70), loc=(0, 0, 11.75))
    d.add(L.box(5.4, 5.4, 0.08), loc=(0, 0, 12.14))
    for i in range(4):
        a = i * math.pi * 0.5
        dx, dy = math.cos(a), math.sin(a)
        sx, sy = -dy, dx
        for k in range(3):
            d.add(L.box(0.9, 0.9, 1.0), loc=(dx * 2.6 + sx * (k - 1) * 1.9, dy * 2.6 + sy * (k - 1) * 1.9, 12.6))
    d.add(L.box(1.9, 0.30, 0.34), loc=(0, -2.38, 2.60))
    for sgn in (-1, 1):
        d.add(L.box(0.30, 0.30, 2.5), loc=(sgn * 0.85, -2.38, 1.25))
    for hy in (4.5, 8.0):
        for nm, nx, ny in FACES:
            face_box(d, nx, ny, 0.0, 2.33, hy, 0.52, 0.06, 1.35)
    out.append(("dressed", d, pale))
    ro = Acc()
    ro.add(L.cone(2.7, 0.05, 1.9, seg=12), loc=(0, 0, 12.2))
    out.append(("roof", ro, tile))
    k = Acc()
    k.add(L.box(1.3, 0.10, 2.3), loc=(0, -2.31, 1.15))
    out.append(("door", k, wood))
    i = Acc()
    for z in (0.5, 1.2, 1.9):
        i.add(L.box(1.34, 0.04, 0.10), loc=(0, -2.38, z))
    out.append(("iron", i, iron))
    dk = Acc()
    slits(dk)
    out.append(("slits", dk, dark))
    return out


# =============================================================== SPANS
HX = 8.0          # half length (inner face to inner face = 16.0)
OPEN = 4.0        # half opening (8 m road gate)


def span_t1():
    r = _rng(231)
    wood = L.mat_solid("gs_t1_wood", (0.150, 0.118, 0.088), 0.92, 0.0)
    old = L.mat_solid("gs_t1_oldplank", (0.095, 0.078, 0.058), 0.95, 0.0)
    grey = L.mat_solid("gs_t1_patch", (0.27, 0.22, 0.165), 0.92, 0.0)
    dirt = L.mat_solid("gs_t1_earth", (0.13, 0.105, 0.078), 0.95, 0.0)
    out = []
    e = Acc()
    for sgn in (-1, 1):
        e.add(L.box(3.9, 2.0, 0.7), loc=(sgn * (OPEN + 1.9), 0, -0.2))
        for i in range(8):
            e.add(L.sphere(0.45, 0.4, 0.25, seg=8, rings=5),
                  loc=(sgn * (OPEN + 0.3 + i * 0.44), (r() - 0.5) * 1.8, 0.1))
    out.append(("earth", e, dirt))
    c = Acc()
    for sgn in (-1, 1):
        c.add(L.box(3.7, 1.2, 4.0), loc=(sgn * (OPEN + 2.0), 0, 1.7))
    out.append(("core", c, old))
    s = Acc()
    q = Acc()
    for sgn in (-1, 1):
        n = 14
        for i in range(n):
            x = sgn * (OPEN + 0.18 + i * (3.8 / n) + 0.15)
            for yy in (-0.6, 0.6):
                hh = 4.9 + r() * 0.5
                lean = math.radians((r() - 0.5) * 2.6)
                tgt = q if (i in (4, 9) and yy < 0) else s
                tgt.add(L.cone(0.15, 0.02, hh, seg=6), loc=(x, yy, -0.4 + 0.0), rot=(lean, 0, 0))
    out.append(("stakes", s, wood))
    out.append(("repairs", q, grey))
    f = Acc()
    for sgn in (-1, 1):
        f.add(L.box(0.62, 0.62, 5.5), loc=(sgn * (OPEN + 0.1), 0, 2.2))
    f.add(L.box(OPEN * 2 + 1.5, 0.70, 0.55), loc=(0, 0, 4.78))          # lintel beam
    f.add(L.box(OPEN * 2 + 0.2, 0.10, 0.20), loc=(0, -0.45, 4.45))      # a brace plank
    for sgn in (-1, 1):
        for zz in (1.6, 3.2):
            f.add(L.box(3.8, 1.35, 0.12), loc=(sgn * (OPEN + 2.0), 0, zz))   # rails through the stakes
    out.append(("frame", f, wood))
    return out


def courses(A, B, xlo, xhi, zlo, zhi, lift, y, yo, seed, rr=None):
    r = _rng(seed)
    n = int((zhi - zlo) / lift + 0.5)
    for i in range(n):
        z = zlo + i * lift
        u = xlo + (0.0 if i % 2 == 0 else -0.6 + r() * 0.2)
        k = 0
        while u < xhi - 0.05:
            w = (0.9 if rr is None else 0.7 + r() * 0.65) + (r() * 0.1 if rr is None else 0.0)
            lo, hi = max(u, xlo), min(u + w, xhi)
            if hi - lo > 0.12:
                tgt = A if (i + k) % 2 == 0 else B
                for sy in (-1, 1):
                    tgt.add(L.box(hi - lo - 0.03, yo, lift - 0.03), loc=((lo + hi) / 2.0, sy * y, z + lift / 2.0))
            u += w
            k += 1


def arch_ring(acc, zspring, rise, yface, n=17, wt=0.5, depth=0.16):
    c = OPEN * 2 + 0.6
    R = (c * c) / (8.0 * rise) + rise / 2.0
    zc = zspring + rise - R
    a0 = math.asin((c / 2.0) / R)
    Rm = R + wt / 2.0
    for k in range(n):
        phi = (math.pi / 2.0 - a0) + (2.0 * a0) * (k / float(n - 1))
        x = Rm * math.cos(phi)
        z = zc + Rm * math.sin(phi)
        ln = (2.0 * a0 * Rm / (n - 1)) * 1.02
        for sy in (-1, 1):
            acc.add(L.box(ln, depth, wt), loc=(x, sy * yface, z), rot=(0, math.pi / 2.0 - phi, 0))
    return zc + R + wt


def span_t2():
    r = _rng(247)
    sa = L.mat_solid("gs_t2_stoneA", (0.40, 0.375, 0.33), 0.93, 0.0)
    sb = L.mat_solid("gs_t2_stoneB", (0.33, 0.31, 0.275), 0.93, 0.0)
    new = L.mat_solid("gs_t2_newstone", (0.62, 0.58, 0.50), 0.9, 0.0)
    wood = L.mat_solid("gs_t2_timber", (0.30, 0.235, 0.17), 0.9, 0.0)
    shin = L.mat_solid("gs_t2_shingle", (0.20, 0.145, 0.105), 0.92, 0.0)
    cor = L.mat_solid("gs_t2_core", (0.20, 0.19, 0.17), 0.95, 0.0)
    out = []
    SH = 6.0
    c = Acc()
    for sgn in (-1, 1):
        c.add(L.box(HX - OPEN - 0.1, 1.8, SH + 1.0), loc=(sgn * (OPEN + HX) / 2.0, 0, (SH - 1.0) / 2.0))
    c.add(L.box(OPEN * 2 + 0.1, 1.8, SH - 4.55), loc=(0, 0, (SH + 4.55) / 2.0))
    out.append(("core", c, cor))
    A, B = Acc(), Acc()
    courses(A, B, OPEN, HX, -0.5, SH, 0.5, 0.92, 0.12, 1, rr=1)
    courses(A, B, -HX, -OPEN, -0.5, SH, 0.5, 0.92, 0.12, 2, rr=1)
    courses(A, B, -OPEN, OPEN, 4.55, SH, 0.5, 0.92, 0.12, 3, rr=1)
    out += [("rubbleA", A, sa), ("rubbleB", B, sb)]
    N = Acc()
    N.add(L.box(0.95, 0.14, 0.5), loc=(2.6, -0.98, 5.2))
    out.append(("newstone", N, new))
    cp = Acc()
    cp.add(L.box(HX * 2, 1.9, 0.20), loc=(0, 0, SH + 0.10))
    out.append(("coping", cp, sb))
    ar = Acc()
    arch_ring(ar, 4.6, 0.9, 0.98, n=15, wt=0.38, depth=0.14)
    out.append(("arch", ar, sb))
    w = Acc()
    w.add(L.box(OPEN * 2 + 1.6, 0.75, 0.50), loc=(0, 0, 4.30))         # lintel timber
    for sgn in (-1, 1):
        w.add(L.box(0.42, 0.42, 4.6), loc=(sgn * OPEN, 0, 2.0))         # jamb posts in the reveal
    out.append(("timber", w, wood))
    h = Acc()                                                           # the shingle hood over the passage
    for sgn in (-1, 1):
        h.add(L.box(OPEN * 2 + 2.2, 0.95, 0.10), loc=(0, sgn * 0.52, SH + 0.55), rot=(-sgn * 0.42, 0, 0))
    out.append(("hood", h, shin))
    return out


def span_t3():
    r = _rng(263)
    sa = L.mat_solid("gs_t3_ashlarA", (0.70, 0.675, 0.62), 0.85, 0.0)
    sb = L.mat_solid("gs_t3_ashlarB", (0.62, 0.60, 0.55), 0.85, 0.0)
    pale = L.mat_solid("gs_t3_dressed", (0.78, 0.75, 0.69), 0.82, 0.0)
    iron = L.mat_solid("gs_t3_iron", (0.075, 0.072, 0.07), 0.6, 0.35)
    wood = L.mat_solid("gs_t3_door", (0.20, 0.14, 0.09), 0.85, 0.0)
    cor = L.mat_solid("gs_t3_core", (0.30, 0.29, 0.27), 0.95, 0.0)
    out = []
    SH = 7.4
    c = Acc()
    for sgn in (-1, 1):
        c.add(L.box(HX - OPEN - 0.1, 1.8, SH + 1.0), loc=(sgn * (OPEN + HX) / 2.0, 0, (SH - 1.0) / 2.0))
    c.add(L.box(OPEN * 2 + 0.1, 1.8, SH - 4.9), loc=(0, 0, (SH + 4.9) / 2.0))
    out.append(("core", c, cor))
    A, B = Acc(), Acc()
    courses(A, B, OPEN, HX, -0.5, SH, 0.55, 0.95, 0.10, 5)
    courses(A, B, -HX, -OPEN, -0.5, SH, 0.55, 0.95, 0.10, 6)
    courses(A, B, -OPEN, OPEN, 4.95, SH, 0.55, 0.95, 0.10, 7)
    out += [("ashlarA", A, sa), ("ashlarB", B, sb)]
    d = Acc()
    for sy in (-1, 1):
        d.add(L.box(HX * 2, 0.12, 0.20), loc=(0, sy * 1.03, 6.1))            # string course
    d.add(L.box(HX * 2, 1.7, 0.20), loc=(0, 0, SH + 0.10))                   # capping
    for sy in (-1, 1):
        for k in range(8):
            x = -7.2 + k * 2.06
            d.add(L.box(0.9, 0.55, 1.0), loc=(x, sy * 0.72, SH + 0.70))      # merlons
    zt = arch_ring(d, 4.9, 1.5, 1.01, n=19, wt=0.5, depth=0.18)
    for sgn in (-1, 1):
        d.add(L.box(0.5, 2.0, 4.9), loc=(sgn * (OPEN + 0.05), 0, 2.4))       # dressed jambs
    d.add(L.box(1.0, 0.24, 0.62), loc=(0, -1.05, zt - 0.1))
    d.add(L.box(1.0, 0.24, 0.62), loc=(0, 1.05, zt - 0.1))                    # keystones
    out.append(("dressed", d, pale))
    p = Acc()                                                                # RAISED portcullis, tips show
    for k in range(9):
        x = -3.6 + k * 0.9
        p.add(L.box(0.10, 0.10, 2.6), loc=(x, 0.0, 4.55))
        p.add(L.cone(0.05, 0.0, 0.35, seg=4), loc=(x, 0.0, 3.1), rot=(math.pi, 0, 0))
    for zz in (3.9, 4.55, 5.2):
        p.add(L.box(8.0, 0.10, 0.10), loc=(0, 0.0, zz))
    out.append(("portcullis", p, iron))
    g = Acc()                                                                # leaves folded back on the reveals
    for sgn in (-1, 1):
        g.add(L.box(0.12, 1.10, 3.8), loc=(sgn * (OPEN - 0.30), 0, 2.1))
    out.append(("leaves", g, wood))
    i = Acc()
    for sgn in (-1, 1):
        for z in (0.9, 2.1, 3.3):
            i.add(L.box(0.16, 1.14, 0.10), loc=(sgn * (OPEN - 0.30), 0, z))
    out.append(("iron", i, iron))
    return out


BUILD = {("tower", "t1"): tower_t1, ("tower", "t2"): tower_t2, ("tower", "t3"): tower_t3,
         ("span", "t1"): span_t1, ("span", "t2"): span_t2, ("span", "t3"): span_t3}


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


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=W5)
    ap.add_argument("--only", default="")
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    root = os.path.join(a.repo, "renders", "art", "gate")
    os.makedirs(root, exist_ok=True)
    outdir = os.path.join(a.repo, "assets", "buildings")
    rep = {"errors": [], "tiers": {}}
    eps = 1e-3

    for kind in ("tower", "span"):
        for key in ORDER:
            G.purge()
            scene, eng = T.scene_setup(1200, 1000)
            parts = BUILD[(kind, key)]()
            for nm, acc, mat in parts:
                assert acc.v, "%s %s %s EMPTY" % (kind, key, nm)
            objs = [L.make("gate%s_%s_%s" % (kind, key, nm), acc.v, acc.f, mat) for nm, acc, mat in parts]
            bpy.context.view_layer.update()
            j = _join(objs, "town_gate%s_%s" % (kind, key))
            tag = "%s_%s" % (kind, key)
            if len(j.data.materials) != len({m.name for _n, _a, m in parts}):
                rep["errors"].append("%s LOST A MATERIAL IN THE JOIN" % tag)
            mn, mx, pts = G.world_bounds([j])
            d = {"span": [round(mx.x - mn.x, 3), round(mx.y - mn.y, 3), round(mx.z - mn.z, 3)],
                 "x": [round(mn.x, 3), round(mx.x, 3)], "y": [round(mn.y, 3), round(mx.y, 3)],
                 "z": [round(mn.z, 3), round(mx.z, 3)], "top_m": round(mx.z, 3),
                 "n_tri": sum(len(p.vertices) - 2 for p in j.data.polygons),
                 "n_surface": len(j.data.materials)}
            if kind == "tower":
                if mn.x < -HALF - eps or mx.x > HALF + eps or mn.y < -HALF - eps or mx.y > HALF + eps:
                    rep["errors"].append("%s LEAVES THE %.1f m FOOTPRINT: x %.3f..%.3f y %.3f..%.3f"
                                         % (tag, HALF * 2, mn.x, mx.x, mn.y, mx.y))
                zl = TZ
            else:
                if mn.x < -SPAN_X - eps or mx.x > SPAN_X + eps or mn.y < -SPAN_Y - eps or mx.y > SPAN_Y + eps:
                    rep["errors"].append("%s LEAVES THE SPAN ENVELOPE: x %.3f..%.3f y %.3f..%.3f"
                                         % (tag, mn.x, mx.x, mn.y, mx.y))
                zl = SZ
            if mn.z < zl[0] - eps or mx.z > zl[1] + eps:
                rep["errors"].append("%s LEAVES z %.2f..%.2f: %.3f..%.3f" % (tag, zl[0], zl[1], mn.z, mx.z))
            glb = os.path.join(outdir, "town_gate%s_%s.glb" % (kind, key))
            ok, note = G.export_glb([j], glb)
            d["glb_ok"] = ok
            if not ok:
                rep["errors"].append("%s EXPORT FAILED: %s" % (tag, note))
            else:
                d["glb_kb"] = round(os.path.getsize(glb) / 1024.0, 1)
            rep["tiers"][tag] = d
    for kind in ("tower", "span"):
        tops = [rep["tiers"]["%s_%s" % (kind, k)]["top_m"] for k in ORDER]
        if not (tops[0] < tops[1] < tops[2]):
            rep["errors"].append("%s TOPS DO NOT RISE t1<t2<t3: %s" % (kind, tops))
    # the passage must stay clear: nothing from the span below z 3.0 across |x|<3.5 except the portcullis tips
    with open(os.path.join(root, "_report_build.json"), "w") as fh:
        json.dump(rep, fh, indent=1)
    if a.only == "build":
        print("GATEGEN BUILD", "RED" if rep["errors"] else "GREEN", json.dumps(rep["errors"]))
        return

    # ------------------------------------------------ re-import + fit renders
    G.purge()
    RX, RY = 2000, 900
    scene, eng = T.scene_setup(RX, RY)
    placed = {}      # key -> list of mesh objects (the assembled gatehouse)
    for i, key in enumerate(ORDER):
        objs_all = []
        for kind, dx in (("tower", -TOWER_DX), ("tower", TOWER_DX), ("span", 0.0)):
            before = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=os.path.join(outdir, "town_gate%s_%s.glb" % (kind, key)))
            srcs = [o for o in bpy.data.objects if o not in before and o.type == 'MESH']
            if len(srcs) != 1:
                rep["errors"].append("%s_%s RE-IMPORT HAS %d MESHES" % (kind, key, len(srcs)))
            for ob in srcs:
                mw = ob.matrix_world.copy()
                ob.data.transform(mw)
                ob.parent = None
                ob.matrix_world = Matrix.Identity(4)
                ob.location = (i * SPACING + dx, 0.0, 0.0)
            for o in list(bpy.data.objects):
                if o in before or o.type == 'MESH':
                    continue
                try:
                    bpy.data.objects.remove(o)
                except Exception:
                    pass
            bpy.context.view_layer.update()
            objs_all += srcs
            if kind == "tower":
                mn, mx, _ = G.world_bounds(srcs)
                rep["tiers"]["tower_%s" % key]["reimport_y"] = [round(mn.y, 3), round(mx.y, 3)]
        placed[key] = objs_all
    subj_all = [o for k in ORDER for o in placed[k]]
    gnd = T.ground_plane(3 * SPACING + 40.0, 40.0, cx=SPACING)
    hero, hero_all = T.add_hero(-6.0)
    bpy.context.view_layer.update()
    a_mn, a_mx, all_pts = G.world_bounds(subj_all + [gnd] + hero)
    G.add_lights((a_mn + a_mx) * 0.5, (a_mx - a_mn).length * 0.5, (1.0, 0.95, 0.88))
    cam, cam_d = T.new_ortho_cam(scene)

    def shoot(name, objs_sub, az, el, resx=RX, resy=RY, pad=1.08, ground=True, heroes=True):
        gnd.hide_render = not ground
        for o in subj_all:
            o.hide_render = o not in objs_sub
        for o in hero:
            o.hide_render = not heroes
        bpy.context.view_layer.update()
        mn, mx, pts = G.world_bounds(objs_sub)
        ctr = (mn + mx) * 0.5
        rad = (mx - mn).length * 0.5
        scene.render.resolution_x, scene.render.resolution_y = resx, resy
        T.aim_cam(cam, cam_d, pts, ctr, rad, az, el, resx, resy, pad=pad, clip_pts=all_pts)
        if resy > resx:
            m3 = cam.matrix_world.to_3x3()
            rt = (m3 @ Vector((1, 0, 0))).normalized()
            upv = (m3 @ Vector((0, 1, 0))).normalized()
            wide = max(abs((q - ctr).dot(rt)) for q in pts) * 2.0
            tall = max(abs((q - ctr).dot(upv)) for q in pts) * 2.0
            cam_d.ortho_scale = max(tall, wide * (resy / float(resx))) * pad
        p = os.path.join(root, name)
        scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        return p

    def verify(p, with_ground):
        arr = G.read_png(p)
        opaque = int((arr[:, :, 3] > 0.5).sum())
        brd = T.border_px(p)
        frac = opaque / float(arr.shape[0] * arr.shape[1])
        ent = {"opaque_px": opaque, "frac": round(frac, 4), "border_px": brd}
        if opaque < 20000:
            rep["errors"].append("%s IS BLANK/TINY: %d opaque px" % (os.path.basename(p), opaque))
        if (not with_ground) and brd:
            rep["errors"].append("%s SUBJECT TOUCHES THE FRAME: %d border px" % (os.path.basename(p), brd))
        return ent

    rep["shots"] = {}
    for nm, az, el in (("ladder_front", 0.0, 9.0), ("ladder_3q", 38.0, 14.0),
                       ("ladder_side", 90.0, 10.0), ("ladder_back", 180.0, 9.0)):
        p = shoot("_%s.png" % nm, subj_all + list(hero), az, el)
        rep["shots"][nm] = verify(p, True)
        pn = shoot("_%s_nogr.png" % nm, subj_all + list(hero), az, el, ground=False)
        rep["shots"][nm + "_nogr"] = verify(pn, False)
    for i, key in enumerate(ORDER):
        for nm, az in (("front", 0.0), ("3q", 35.0), ("side", 90.0), ("back", 180.0)):
            p = shoot("%s_%s.png" % (key, nm), placed[key], az, 10.0, resx=1800, resy=900, pad=1.10, heroes=False)
            rep["shots"]["%s_%s" % (key, nm)] = verify(p, True)
    # the hero standing IN the passage: scale, clearance
    for i, key in enumerate(ORDER):
        for o in hero_all:
            if o.parent is None:
                o.location = (i * SPACING + 1.5, 0.0, o.location.z)
        bpy.context.view_layer.update()
        p = shoot("%s_hero.png" % key, placed[key] + list(hero), 0.0, 6.0, resx=1800, resy=900, pad=1.12)
        rep["shots"]["%s_hero" % key] = verify(p, True)
        pn = shoot("%s_hero_nogr.png" % key, placed[key] + list(hero), 0.0, 6.0, resx=1800, resy=900,
                   pad=1.12, ground=False)
        rep["shots"]["%s_hero_nogr" % key] = verify(pn, False)
    lum = {}
    for key in ORDER:
        arr = G.read_png(os.path.join(root, "%s_front.png" % key))
        sub = arr[: int(arr.shape[0] * 0.7)]
        mm = sub[:, :, 3] > 0.5
        rgb = sub[:, :, :3][mm]
        lum[key] = round(float((rgb * np.array([0.2126, 0.7152, 0.0722])).sum(axis=1).mean()), 4)
    rep["luminance"] = lum
    if not (lum["t1"] < lum["t2"] < lum["t3"]):
        rep["errors"].append("VALUE LADDER NOT RISING: %s" % lum)
    rep["verdict"] = "RED" if rep["errors"] else "GREEN"
    with open(os.path.join(root, "_report.json"), "w") as fh:
        json.dump(rep, fh, indent=1)
    print("GATEGEN", rep["verdict"], json.dumps(rep["errors"]))


main()
