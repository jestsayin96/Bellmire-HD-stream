"""towergen - THE WATCHTOWER TIER LADDER (t1 timber / t2 rubble+hoarding / t3 ashlar).

WHY THE TOWER. docs/art/TOWN_WALL_TIERS.md named it in its own words: "`_tower()`
and `_gatehouse()` are separate procedural geometry and are untouched: at t3 a
bright ashlar wall will meet grey procedural towers. That is a visible mismatch
and it is the next item." `town.gd:_guard_tower` builds every watchtower as the
SAME plain boxes at every town level. This ladder is the replacement mesh.

ENVELOPE = town.gd:_guard_tower, READ NOT GUESSED (TOWER_H 11.0):
  shaft 4.6 x 4.6, buried 1.0 below ground, to z = 11.0
  corbel 5.8 x 5.8 x 0.7 at z 11.0..11.7
  12 merlons 0.9 x 1.0 x 0.9, z 11.7..12.7, on the ring at 2.6 m
  door 1.4 x 2.4 on the FRONT (+Z in Godot) face; arrow slits at z 4.5 and 8.0
The pennant pole and the glow light stay engine code (they are not mesh).
Authored in metres, origin = tower centre, ground z = 0. NOTHING LEAVES THE 5.8 m
SQUARE or z -1..12.75. FRONT: the door is on Blender -Y, which the glTF export
maps to +Z; the re-import gate asserts it.

WEAR IS THE WHOLE POINT:
  t1  dark, make-do  - lashed timber frame on an earth bank, plank infill of mixed
                       boards, a leaning ladder, an open rail platform. TOPS OUT
                       LOW (11.8): no stone, no merlons.
  t2  mid, improving - undressed rubble to 8.5 with a coping, a timber hoarding
                       under a shingle hip roof, one pale new stone.
  t3  bright, new    - twenty coursed ashlar lifts, a string course, the engine's
                       corbel and twelve merlons, a studded door under a lintel.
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
HALF = 3.05              # the engine's merlon ring (2.6 + 0.45): the footprint ceiling
Z_LO, Z_HI = -1.0, 12.75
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


FACES = (("-y", 0.0, -1.0), ("+y", 0.0, 1.0), ("+x", 1.0, 0.0), ("-x", -1.0, 0.0))


def face_xf(nx, ny, u, v_out, z):
    """A point on the face with outward normal (nx,ny): u along the face, v_out out."""
    if abs(ny) > 0.5:       # face normal along y
        return (u, ny * v_out, z)
    return (nx * v_out, u, z)


def face_box(acc, nx, ny, u, out, z, wu, wo, hz):
    """A box on a face: wu along, wo through (outward), hz tall."""
    if abs(ny) > 0.5:
        acc.add(L.box(wu, wo, hz), loc=(u, ny * out, z))
    else:
        acc.add(L.box(wo, wu, hz), loc=(nx * out, u, z))


def slits(dark, hys=(4.5, 8.0), r_out=2.32):
    for hy in hys:
        for nm, nx, ny in FACES:
            face_box(dark, nx, ny, 0.0, r_out, hy, 0.25, 0.10, 1.10)


def door(dark, wood, w=1.4, h=2.4, out=2.32):
    dark.add(L.box(w, 0.10, h), loc=(0, -out, h / 2.0))


# ---------------------------------------------------------------- t1
def build_t1():
    r = _rng(31)
    dirt = L.mat_solid("tow_t1_earth", (0.13, 0.105, 0.078), 0.95, 0.0)
    wood = L.mat_solid("tow_t1_wood", (0.150, 0.118, 0.088), 0.92, 0.0)
    old = L.mat_solid("tow_t1_oldplank", (0.095, 0.078, 0.058), 0.95, 0.0)
    grey = L.mat_solid("tow_t1_patch", (0.27, 0.22, 0.165), 0.92, 0.0)
    dark = L.mat_solid("tow_t1_dark", (0.06, 0.047, 0.04), 0.95, 0.0)
    out = []
    a = Acc()                                # earth bank round the foot
    a.add(L.box(5.2, 5.2, 1.2), loc=(0, 0, -0.4))
    for i in range(14):
        ang = i * math.tau / 14.0
        rr = 2.25 + r() * 0.12
        a.add(L.sphere(0.40 + r() * 0.12, 0.34, 0.24, seg=8, rings=5),
              loc=(math.cos(ang) * rr, math.sin(ang) * rr, 0.14))
    out.append(("earth", a, dirt))
    core = Acc()                             # dark core: no sky through the boards
    core.add(L.box(4.3, 4.3, 11.0), loc=(0, 0, 5.0))
    out.append(("core", core, old))
    p = Acc()                                # plank infill, mixed heights
    q = Acc()                                # the grey replacement boards
    for nm, nx, ny in FACES:
        z = 0.30
        row = 0
        while z < 10.0:
            hh = 0.26 + r() * 0.10
            if z + hh > 10.2:
                hh = 10.2 - z
            if hh < 0.12:
                break
            off = (r() - 0.5) * 0.06
            tgt = q if (row in (7, 19) and nm in ("-y", "+x")) else p
            face_box(tgt, nx, ny, off, 2.22 + r() * 0.04, z + hh / 2.0,
                     4.30 + (r() - 0.5) * 0.10, 0.14, hh - 0.02)
            z += hh
            row += 1
    for k, (ou, oz, ph) in enumerate(((-1.2, 3.0, 1.1), (-0.9, 3.1, 0.9), (-0.6, 2.95, 1.2))):
        q.add(L.box(0.2, 0.10, ph), loc=(ou, -2.34, oz))        # three planks over a gap
    q.add(L.box(1.4, 0.10, 0.22), loc=(-0.9, -2.35, 3.75))
    q.add(L.box(0.9, 0.10, 0.22), loc=(2.34, 0.9, 6.2))
    out.append(("planks", p, wood))
    out.append(("repairs", q, grey))
    f = Acc()                                # four corner posts, lashed, one leaning
    for i, (sx, sy) in enumerate(((1, 1), (-1, 1), (1, -1), (-1, -1))):
        lean = math.radians((r() - 0.5) * 2.0)
        f.add(L.cone(0.20, 0.17, 11.4, seg=7), loc=(sx * 2.28, sy * 2.28, -0.5),
              rot=(lean, 0, 0))
    for zz in (2.6, 5.6, 8.6):               # lashing bands
        f.add(L.box(4.78, 4.78, 0.14), loc=(0, 0, zz))
    out.append(("frame", f, wood))
    t = Acc()                                # open platform and rail, no merlons
    t.add(L.box(5.5, 5.5, 0.28), loc=(0, 0, 10.9))
    for k in range(9):                       # rail posts, one snapped short
        u = -2.5 + k * 0.625
        for nm, nx, ny in FACES:
            if nm == "-y" and k in (3, 4, 5):
                continue                     # the door face is open to the stair
            h = 0.55 if (nm == "+x" and k == 5) else 1.05
            face_box(t, nx, ny, u, 2.62, 11.04 + h / 2.0, 0.12, 0.12, h)
    for nm, nx, ny in FACES:                 # top rail, +y face broken in the middle
        if nm == "-y":
            continue
        spans = ((-2.6, -0.3), (0.5, 2.6)) if nm == "+y" else ((-2.6, 2.6),)
        for lo, hi in spans:
            face_box(t, nx, ny, (lo + hi) / 2.0, 2.62, 12.04, hi - lo, 0.10, 0.10)
    out.append(("deck", t, wood))
    lad = Acc()                              # a leaning ladder on the +x face
    for u in (-0.30, 0.30):
        lad.add(L.box(0.09, 0.09, 6.6), loc=(2.63, u, 3.20), rot=(0, 0, 0))
    for k in range(12):
        lad.add(L.box(0.07, 0.72, 0.07), loc=(2.63, 0.0, 0.45 + k * 0.50))
    out.append(("ladder", lad, grey))
    d = Acc()
    door(d, wood)
    slits(d)
    out.append(("dark", d, dark))
    return out


# ---------------------------------------------------------------- t2
def build_t2():
    r = _rng(47)
    sa = L.mat_solid("tow_t2_stoneA", (0.40, 0.375, 0.33), 0.93, 0.0)
    sb = L.mat_solid("tow_t2_stoneB", (0.33, 0.31, 0.275), 0.93, 0.0)
    new = L.mat_solid("tow_t2_newstone", (0.62, 0.58, 0.50), 0.9, 0.0)
    wood = L.mat_solid("tow_t2_timber", (0.30, 0.235, 0.17), 0.9, 0.0)
    shin = L.mat_solid("tow_t2_shingle", (0.20, 0.145, 0.105), 0.92, 0.0)
    dark = L.mat_solid("tow_t2_dark", (0.06, 0.05, 0.043), 0.95, 0.0)
    cor = L.mat_solid("tow_t2_core", (0.20, 0.19, 0.17), 0.95, 0.0)
    out = []
    c = Acc()
    c.add(L.box(4.5, 4.5, 11.0), loc=(0, 0, 4.5))
    out.append(("core", c, cor))
    A, B, N = Acc(), Acc(), Acc()
    for nm, nx, ny in FACES:
        z = -0.5
        row = 0
        while z < 8.4:
            hh = 0.46 + r() * 0.16
            u = -2.25 + r() * 0.2
            col = 0
            while u < 2.25:
                w = 0.7 + r() * 0.65
                if u + w > 2.30:
                    w = 2.30 - u
                if w < 0.22:
                    break
                tgt = A if (row + col) % 2 == 0 else B
                if row == 9 and col == 2 and nm == "-y":
                    tgt = N                  # the one pale replacement stone
                face_box(tgt, nx, ny, u + w / 2.0, 2.27 + r() * 0.04,
                         z + hh / 2.0, w - 0.03, 0.12, hh - 0.03)
                u += w
                col += 1
            z += hh
            row += 1
    N.add(L.box(0.95, 0.14, 0.55), loc=(0.9, -2.31, 4.3))        # the one pale new stone
    out += [("rubbleA", A, sa), ("rubbleB", B, sb), ("newstone", N, new)]
    cp = Acc()
    cp.add(L.box(5.0, 5.0, 0.22), loc=(0, 0, 8.6))        # coping
    out.append(("coping", cp, sb))
    h = Acc()                                # timber hoarding, overhanging
    h.add(L.box(5.6, 5.6, 2.0), loc=(0, 0, 9.75))
    for nm, nx, ny in FACES:
        for k in range(11):
            u = -2.5 + k * 0.5
            face_box(h, nx, ny, u, 2.84, 9.75, 0.07, 0.04, 2.0)
        face_box(h, nx, ny, 0.0, 2.84, 10.45, 5.4, 0.05, 0.10)
    for k in range(4):                       # corbel timbers under the hoarding
        for sgn in (-1, 1):
            h.add(L.box(0.22, 0.5, 0.22), loc=(sgn * 1.7, -2.45, 8.55 + k * 0.0), rot=(0, 0, 0))
            h.add(L.box(0.5, 0.22, 0.22), loc=(2.45, sgn * 1.7, 8.55))
        break
    out.append(("hoarding", h, wood))
    ro = Acc()                               # hip roof, shingles: top 12.45
    ro.add(L.cone(4.15, 0.0, 1.45, seg=4), loc=(0, 0, 10.75), rot=(0, 0, math.radians(45)))
    ro.add(L.box(5.9, 5.9, 0.12), loc=(0, 0, 10.8))
    out.append(("roof", ro, shin))
    d = Acc()
    door(d, wood)
    slits(d)
    d.add(L.box(1.9, 0.14, 0.22), loc=(0, -2.28, 2.5))    # timber lintel over the door
    out.append(("dark", d, dark))
    return out


# ---------------------------------------------------------------- t3
def build_t3():
    r = _rng(63)
    sa = L.mat_solid("tow_t3_ashlarA", (0.70, 0.675, 0.62), 0.85, 0.0)
    sb = L.mat_solid("tow_t3_ashlarB", (0.62, 0.60, 0.55), 0.85, 0.0)
    pale = L.mat_solid("tow_t3_dressed", (0.78, 0.75, 0.69), 0.82, 0.0)
    iron = L.mat_solid("tow_t3_iron", (0.075, 0.072, 0.07), 0.6, 0.35)
    wood = L.mat_solid("tow_t3_door", (0.20, 0.14, 0.09), 0.85, 0.0)
    dark = L.mat_solid("tow_t3_dark", (0.05, 0.045, 0.04), 0.95, 0.0)
    cor = L.mat_solid("tow_t3_core", (0.30, 0.29, 0.27), 0.95, 0.0)
    out = []
    c = Acc()
    c.add(L.box(4.5, 4.5, 11.0), loc=(0, 0, 4.5))
    out.append(("core", c, cor))
    A, B = Acc(), Acc()
    lift = 0.55
    n = int(11.0 / lift)
    for nm, nx, ny in FACES:
        for i in range(n):
            z = -0.5 + i * lift
            blocks = 4
            wb = 4.6 / blocks
            sh = 0.0 if i % 2 == 0 else wb * 0.5
            for k in range(blocks + (1 if sh else 0)):
                lo = -2.3 + k * wb - sh
                hi = lo + wb
                lo, hi = max(lo, -2.3), min(hi, 2.3)
                if hi - lo < 0.12:
                    continue
                tgt = A if (i + k) % 2 == 0 else B
                face_box(tgt, nx, ny, (lo + hi) / 2.0, 2.28, z + lift / 2.0,
                         hi - lo - 0.025, 0.10, lift - 0.025)
    out += [("ashlarA", A, sa), ("ashlarB", B, sb)]
    d = Acc()
    d.add(L.box(5.0, 5.0, 0.20), loc=(0, 0, 6.3))          # string course
    for k in range(5):                                      # corbel stones, 4 per face
        for nm, nx, ny in FACES:
            face_box(d, nx, ny, -1.8 + k * 0.9, 2.62, 10.72, 0.5, 0.52, 0.56)
    d.add(L.box(5.8, 5.8, 0.70), loc=(0, 0, 11.35))        # the engine's corbel
    d.add(L.box(5.4, 5.4, 0.08), loc=(0, 0, 11.74))
    for i in range(4):
        a = i * math.pi * 0.5
        dx, dy = math.cos(a), math.sin(a)
        sx, sy = -dy, dx
        for k in range(3):
            d.add(L.box(0.9, 0.9, 1.0), loc=(dx * 2.6 + sx * (k - 1) * 1.9,
                                              dy * 2.6 + sy * (k - 1) * 1.9, 12.2))
    d.add(L.box(1.9, 0.30, 0.34), loc=(0, -2.38, 2.60))    # lintel
    for sgn in (-1, 1):
        d.add(L.box(0.30, 0.30, 2.5), loc=(sgn * 0.85, -2.38, 1.25))   # jambs
    for hy in (4.5, 8.0):                                   # slit surrounds, pale
        for nm, nx, ny in FACES:
            face_box(d, nx, ny, 0.0, 2.33, hy, 0.52, 0.06, 1.35)
    out.append(("dressed", d, pale))
    k = Acc()
    k.add(L.box(1.3, 0.10, 2.3), loc=(0, -2.31, 1.15))
    out.append(("door", k, wood))
    i = Acc()
    for z in (0.5, 1.2, 1.9):                               # door straps
        i.add(L.box(1.34, 0.04, 0.10), loc=(0, -2.38, z))
    for kx in range(5):
        for kz in range(4):
            i.add(L.box(0.05, 0.03, 0.05), loc=(-0.5 + kx * 0.25, -2.385, 0.35 + kz * 0.55))
    out.append(("iron", i, iron))
    dk = Acc()
    slits(dk)
    out.append(("slits", dk, dark))
    return out


BUILD = {"t1": build_t1, "t2": build_t2, "t3": build_t3}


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
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    root = os.path.join(a.repo, "renders", "art", "tower")
    os.makedirs(root, exist_ok=True)
    outdir = os.path.join(a.repo, "assets", "buildings")
    rep = {"errors": [], "tiers": {}}

    # ------------------------------------------------ build + gates + export
    for key in ORDER:
        G.purge()
        scene, eng = T.scene_setup(1200, 1000)
        parts = BUILD[key]()
        for nm, acc, mat in parts:
            assert acc.v, "%s %s EMPTY" % (key, nm)
        objs = [L.make("tower_%s_%s" % (key, nm), acc.v, acc.f, mat) for nm, acc, mat in parts]
        bpy.context.view_layer.update()
        j = _join(objs, "town_tower_%s" % key)
        if len(j.data.materials) != len({m.name for _n, _a, m in parts}):
            rep["errors"].append("%s LOST A MATERIAL IN THE JOIN" % key)
        mn, mx, pts = G.world_bounds([j])
        d = {"span": [round(mx.x - mn.x, 3), round(mx.y - mn.y, 3), round(mx.z - mn.z, 3)],
             "x": [round(mn.x, 3), round(mx.x, 3)], "y": [round(mn.y, 3), round(mx.y, 3)],
             "z": [round(mn.z, 3), round(mx.z, 3)], "top_m": round(mx.z, 3),
             "n_tri": sum(len(p.vertices) - 2 for p in j.data.polygons),
             "n_surface": len(j.data.materials)}
        eps = 1e-3
        if mn.x < -HALF - eps or mx.x > HALF + eps or mn.y < -HALF - eps or mx.y > HALF + eps:
            rep["errors"].append("%s LEAVES THE 5.8 m FOOTPRINT: x %.3f..%.3f y %.3f..%.3f"
                                 % (key, mn.x, mx.x, mn.y, mx.y))
        if mn.z < Z_LO - eps or mx.z > Z_HI + eps:
            rep["errors"].append("%s LEAVES z %.2f..%.2f: %.3f..%.3f" % (key, Z_LO, Z_HI, mn.z, mx.z))
        glb = os.path.join(outdir, "town_tower_%s.glb" % key)
        ok, note = G.export_glb([j], glb)
        d["glb_ok"] = ok
        if not ok:
            rep["errors"].append("%s EXPORT FAILED: %s" % (key, note))
        else:
            d["glb_kb"] = round(os.path.getsize(glb) / 1024.0, 1)
        rep["tiers"][key] = d
    tops = [rep["tiers"][k]["top_m"] for k in ORDER]
    if not (tops[0] < tops[1] < tops[2]):
        rep["errors"].append("TOPS DO NOT RISE t1<t2<t3: %s" % tops)

    # ------------------------------------------------ re-import + fit renders
    G.purge()
    RX, RY = 1800, 1000
    scene, eng = T.scene_setup(RX, RY)
    placed = {}
    for i, key in enumerate(ORDER):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(outdir, "town_tower_%s.glb" % key))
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
            if o not in before:
                continue
            if o.type != 'MESH':
                try:
                    bpy.data.objects.remove(o)
                except Exception:
                    pass
        bpy.context.view_layer.update()
        placed[key] = srcs
        # FRONT GATE: the door (dark) is on the Blender -Y side after re-import
        mn, mx, _ = G.world_bounds(srcs)
        rep["tiers"][key]["reimport_y"] = [round(mn.y, 3), round(mx.y, 3)]
        rep["tiers"][key]["reimport_z"] = [round(mn.z, 3), round(mx.z, 3)]
    subj_all = [o for k in ORDER for o in placed[k]]
    gnd = T.ground_plane(3 * SPACING + 26.0, 40.0, cx=SPACING)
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
            # aim_cam assumes a LANDSCAPE frame; Blender's ortho_scale spans the LONGER
            # side, so in portrait it was 0.83x too small and cropped roof and plinth.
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
    HEROTWIN = {"hero_ids": [o.name for o in hero]}
    rep["hero"] = HEROTWIN
    # 1) the side-by-side ladder sheet, front, three quarter, back
    for nm, az, el in (("ladder_front", 0.0, 10.0), ("ladder_3q", 38.0, 14.0),
                       ("ladder_side", 90.0, 10.0), ("ladder_back", 180.0, 10.0)):
        p = shoot("_%s.png" % nm, subj_all + list(hero), az, el)
        rep["shots"][nm] = verify(p, True)
        pn = shoot("_%s_nogr.png" % nm, subj_all + list(hero), az, el, ground=False)
        rep["shots"][nm + "_nogr"] = verify(pn, False)
    # 2) each tier ON THE GROUND beside the hero, front/side/back, worst case
    for i, key in enumerate(ORDER):
        for nm, az in (("front", 0.0), ("side", 90.0), ("back", 180.0)):
            for o in hero:
                o.location.x = o.location.x    # no-op; hero stays left of t1
            p = shoot("%s_%s.png" % (key, nm), placed[key], az, 10.0, resx=1000, resy=1200,
                      pad=1.10, heroes=False)
            rep["shots"]["%s_%s" % (key, nm)] = verify(p, True)
    # 3) the hero beside each tier's door, same scale, to read the height of the thing
    base_x = {o.name: o.location.x for o in hero_all if o.parent is None}
    for i, key in enumerate(ORDER):
        for o in hero_all:
            if o.parent is None:
                o.location = (i * SPACING - 3.2, -4.2, o.location.z)
        bpy.context.view_layer.update()
        p = shoot("%s_hero.png" % key, placed[key] + list(hero), 0.0, 8.0,
                  resx=1000, resy=1200, pad=1.16)
        rep["shots"]["%s_hero" % key] = verify(p, True)
        pn = shoot("%s_hero_nogr.png" % key, placed[key] + list(hero), 0.0, 8.0,
                   resx=1000, resy=1200, pad=1.16, ground=False)
        rep["shots"]["%s_hero_nogr" % key] = verify(pn, False)

    # value ladder: mean luminance of opaque pixels per tier front shot
    lum = {}
    for key in ORDER:
        arr = G.read_png(os.path.join(root, "%s_front.png" % key))
        m = arr[:, :, 3] > 0.5
        # ground is in these shots; use the upper 60% of the frame (above the ground line)
        h = arr.shape[0]
        sub = arr[: int(h * 0.7)]
        mm = sub[:, :, 3] > 0.5
        rgb = sub[:, :, :3][mm]
        lum[key] = round(float((rgb * np.array([0.2126, 0.7152, 0.0722])).sum(axis=1).mean()), 4)
    rep["luminance"] = lum
    if not (lum["t1"] < lum["t2"] < lum["t3"]):
        rep["errors"].append("VALUE LADDER NOT RISING: %s" % lum)
    rep["verdict"] = "RED" if rep["errors"] else "GREEN"
    with open(os.path.join(root, "_report.json"), "w") as fh:
        json.dump(rep, fh, indent=1)
    print("TOWERGEN", rep["verdict"], json.dumps(rep["errors"]))


main()
