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


# ------------------------------------------------------------------ the tiers
def build_t1():
    """PALISADE. Split stakes overlapping so it is a WALL and not a fence."""
    r = _rng(11)
    out = []
    dirt = L.mat_solid("wall_t1_earth", (0.20, 0.165, 0.125), 0.95, 0.0)
    wood = L.mat_solid("wall_t1_wood", (0.255, 0.205, 0.155), 0.92, 0.0)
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
    rad = (NOM_L / n) * 0.58
    pitch = (NOM_L - 2.0 * rad) / (n - 1)    # outermost edge lands on +-HX exactly
    for i in range(n):
        x = -HX + rad + pitch * i
        h = 4.05 + r() * 0.6 - 0.35          # 3.70 .. 4.30 before the point
        lean = math.radians((r() - 0.5) * 7.0) if i in (3, 11) else 0.0
        b.add(L.cone(rad, rad * 0.86, h, seg=7), loc=(x, 0.0, 0.25), rot=(lean, 0, 0))
        b.add(L.cone(rad * 0.86, 0.015, 0.34, seg=7),
              loc=(x, math.sin(lean) * h, 0.25 + math.cos(lean) * h), rot=(lean, 0, 0))
    # two lashing rails on the inner face
    for z in (1.70, 3.05):
        b.add(L.cone(0.085, 0.085, NOM_L, seg=6),
              loc=(-HX, HY - 0.17, z), rot=(0, math.radians(90), 0))
    out.append(("stakes", b, wood))
    return out, 4.30 + 0.34 + 0.25


def build_t2():
    """RUBBLE TO THE WALK, TIMBER HOARD ABOVE. Improving, still patched."""
    r = _rng(29)
    out = []
    rub = L.mat_solid("wall_t2_rubble", (0.395, 0.375, 0.335), 0.88, 0.0)
    new = L.mat_solid("wall_t2_patch", (0.585, 0.565, 0.505), 0.70, 0.0)
    wood = L.mat_solid("wall_t2_wood", (0.175, 0.130, 0.082), 0.92, 0.0)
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
    w = Acc()
    for x in (-HX + 0.22, -0.45, 0.45, HX - 0.22):           # posts
        w.add(L.box(0.17, 0.17, 1.95), loc=(x, HY - 0.30, 3.67))
    z = 2.78                                  # planks, overlapping: SOLID
    while z < 4.60:
        w.add(L.box(NOM_L, 0.11, 0.35), loc=(0, -HY + 0.055, z))
        z += 0.33
    w.add(L.box(NOM_L, 0.42, 0.13), loc=(0, -HY + 0.21, 4.66))   # cap rail
    w.add(L.box(0.13, 0.13, 1.55), loc=(0.98, HY - 0.44, 3.55),  # one brace
          rot=(math.radians(26), 0, 0))
    out.append(("hoard", w, wood))
    return out, 4.73


def build_t3():
    """ASHLAR, COURSED, WITH CRENELLATIONS. Fresh cut stone - nothing patched."""
    out = []
    ash = L.mat_solid("wall_t3_ashlar", (0.700, 0.680, 0.620), 0.55, 0.0)
    a = Acc()
    a.add(L.box(NOM_L, WALL_T - 0.14, 4.95), loc=(0, 0, (Z_LO + 3.95) * 0.5))  # core: no light through the joints
    z = Z_LO + 0.30                           # eight coursed lifts
    for _i in range(8):
        a.add(L.box(NOM_L, WALL_T - 0.03, 0.56), loc=(0, 0, z))
        z += 0.605
    a.add(L.box(NOM_L, WALL_T, 0.22), loc=(0, 0, 3.88))        # string course
    a.add(L.box(NOM_L, WALL_T - 0.30, 0.30), loc=(0, 0, CREN_Z - 0.10))  # walk
    for x in (-1.06, 0.0, 1.06):              # merlons, clear of the seam
        a.add(L.box(0.62, WALL_T - 0.22, 0.875), loc=(x, 0.0, CREN_Z + 0.4375))
        a.add(L.box(0.68, WALL_T - 0.14, 0.075), loc=(x, 0.0, Z_HI - 0.0375))
    out.append(("ashlar", a, ash))
    return out, Z_HI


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
        mn, mx, pts = G.world_bounds(objs)
        d = {"design_span_m": [round(mx.x - mn.x, 3), round(mx.y - mn.y, 3),
                               round(mx.z - mn.z, 3)],
             "design_z": [round(mn.z, 3), round(mx.z, 3)],
             "top_m": round(mx.z, 3),
             "n_tri": sum(len(o.data.polygons) for o in objs),
             "n_obj": len(objs)}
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
        mn, mx, pts = G.world_bounds(allobjs)
        ctr = (mn + mx) * 0.5
        rad = (mx - mn).length * 0.5
        G.add_lights(ctr, rad, (1.0, 0.95, 0.88))
        cam, cam_d = T.new_ortho_cam(scene)

        def shoot(name, az_deg, el_deg, pad=1.06):
            T.aim_cam(cam, cam_d, pts, ctr, rad, az_deg, el_deg, RX, RY, pad=pad)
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
            T.aim_cam(cam, cam_d, pts, ctr, rad, 0.0, 13.0, RX, RY, pad=1.06)
            p2 = os.path.join(root, "_without_%s%s.png" % (key, tg))
            scene.render.filepath = p2
            bpy.ops.render.render(write_still=True)
            mb2 = T.moved_box(sheet, p2)
            sil[key] = mb2
            for ob in built[key]:
                ob.hide_render = False
            bpy.context.view_layer.update()
            if mb2["px"] <= 0:
                rep["errors"].append("TIER NOT SEEN ON THE SHEET: %s moved 0 px - RED ON EMPTY" % key)
        # ---- HERO SEEN, measured separately
        for ob in hero:
            ob.hide_render = True
        bpy.context.view_layer.update()
        T.aim_cam(cam, cam_d, pts, ctr, rad, 0.0, 13.0, RX, RY, pad=1.06)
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
        for nm4, p3 in (("ladder_sheet", sheet), ("wide", wide)):
            op = T.alpha_px(p3)
            bp = T.border_px(p3)
            rep.setdefault("shots", {})[nm4] = {
                "path": os.path.relpath(p3, a.repo).replace("\\", "/"),
                "opaque_px": op, "border_alpha_px": bp}
            if op <= 0:
                rep["errors"].append("%s BLANK" % nm4)
            if bp > 0:
                rep["errors"].append("%s BORDER %d px - clipped" % (nm4, bp))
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
            T.aim_cam(cam, cam_d, pts, ctr, rad, 0.0, 0.0, RX, RY, pad=1.06)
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
