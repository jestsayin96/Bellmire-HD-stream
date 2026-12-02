"""potionicons - hub icons for every named potion in data/potions.json (one per key).
  blender -b -noaudio -P tools/art/potionicons.py -- --repo <repo> [--only mending,antidote] [--tier 2]
Vessel by FAMILY (heal = round flask, cures = tall vial, gives = shouldered bottle), liquid colour from the
state the potion cures/gives (data/potions.json states), WEAR by TIER: T1 clouded clay-green glass, wax and rag,
T2 green glass and cork, T3 clear glass, waxed cork and brass band, T4 cut crystal, silver cap, red seal.
Outputs: assets/icons/potions/<key>.png (128), web/icons/potions/<key>.png, renders/art/potion_icons/<key>_256.png,
         per-tier contact sheets, report.json. Every PNG re-opened: opaque floor and clear border asserted.
"""
import bpy, sys, os, math, json, zlib
import numpy as np
from mathutils import Vector
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lordgen import read_png, write_png

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
def arg(n, d=None): return argv[argv.index(n) + 1] if n in argv else d
REPO = arg("--repo"); ONLY = arg("--only"); TIER = arg("--tier")
OUT_A = os.path.join(REPO, "assets", "icons", "potions"); OUT_W = os.path.join(REPO, "web", "icons", "potions")
RDIR = os.path.join(REPO, "renders", "art", "potion_icons")
for d in (OUT_A, OUT_W, RDIR): os.makedirs(d, exist_ok=True)
PJ = json.load(open(os.path.join(REPO, "data", "potions.json"), encoding="utf-8"))
POT = PJ["potions"]; STATES = PJ["states"]

def lin(h):
    r, g, b = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    f = lambda c: c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (f(r), f(g), f(b))

def family(p):
    if "heal" in p: return "heal"
    if "gives" in p: return "gives"
    return "cures"

def liquid_hex(p):
    if "heal" in p: return "a8120e"
    if "gives" in p: return STATES.get(p["gives"], {}).get("colour", "ffd24a")
    c = p.get("cures", ["poisoned"])
    return STATES.get(c[0], {}).get("colour", "6fd36a")

def seal_hex(p):
    c = p.get("cures")
    if c and ("gives" in p): return STATES.get(c[0], {}).get("colour")
    return None

def jit(key, n, lo, hi):
    h = zlib.crc32((key + str(n)).encode()) & 0xffff
    return lo + (hi - lo) * h / 65535.0

PROF = {   # (radius, z) outer profile, z 0..1
  "heal":  [(0.0, 0.0), (0.20, 0.0), (0.36, 0.06), (0.44, 0.22), (0.44, 0.42), (0.36, 0.60), (0.20, 0.72), (0.12, 0.80), (0.11, 0.98), (0.14, 1.02)],
  "cures": [(0.0, 0.0), (0.17, 0.0), (0.21, 0.04), (0.22, 0.20), (0.22, 0.70), (0.17, 0.82), (0.09, 0.90), (0.085, 1.10), (0.11, 1.14)],
  "gives": [(0.0, 0.0), (0.26, 0.0), (0.33, 0.05), (0.34, 0.45), (0.30, 0.58), (0.18, 0.72), (0.12, 0.80), (0.11, 0.98), (0.14, 1.02)],
}

def lathe(name, prof, seg=40, zmax=None):
    pts = [p for p in prof if zmax is None or p[1] <= zmax]
    if zmax is not None and pts[-1][1] < zmax:
        # interpolate to zmax
        for a, b in zip(prof, prof[1:]):
            if a[1] <= zmax < b[1]:
                t = (zmax - a[1]) / (b[1] - a[1]); pts.append((a[0] + t * (b[0] - a[0]), zmax)); break
    verts = []; faces = []
    for (r, z) in pts:
        for s in range(seg):
            a = 2 * math.pi * s / seg
            verts.append((r * math.cos(a), r * math.sin(a), z))
    for i in range(len(pts) - 1):
        for s in range(seg):
            a = i * seg + s; b = i * seg + (s + 1) % seg
            faces.append((a, b, b + seg, a + seg))
    if zmax is not None:   # cap the liquid surface
        top = len(pts) - 1
        faces.append(tuple(top * seg + s for s in range(seg)))
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    for p in me.polygons: p.use_smooth = True
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    return ob

def mat(name, col, rough=0.5, metal=0.0, trans=0.0, emit=None, es=0.0, ior=1.45, alpha=1.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    if alpha < 1.0:
        try: m.surface_render_method = 'BLENDED'
        except Exception: m.blend_method = 'BLEND'
        m.use_backface_culling = True
        b.inputs["Alpha"].default_value = alpha
    b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    for n in ("Transmission Weight", "Transmission"):
        if n in b.inputs: b.inputs[n].default_value = trans; break
    if "IOR" in b.inputs: b.inputs["IOR"].default_value = ior
    if emit is not None:
        for n in ("Emission Color", "Emission"):
            if n in b.inputs: b.inputs[n].default_value = (*emit, 1); break
        if "Emission Strength" in b.inputs: b.inputs["Emission Strength"].default_value = es
    return m

def put(ob, m): ob.data.materials.append(m); return ob

def prim_cyl(r, h, loc, m, v=24):
    bpy.ops.mesh.primitive_cylinder_add(vertices=v, radius=r, depth=h, location=loc); o = bpy.context.object
    for p in o.data.polygons: p.use_smooth = True
    return put(o, m)
def prim_sph(r, loc, m, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=r, location=loc); o = bpy.context.object
    o.scale = scale
    for p in o.data.polygons: p.use_smooth = True
    return put(o, m)
def prim_tor(R, r, loc, m):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=28, minor_segments=8, location=loc); o = bpy.context.object
    return put(o, m)

GLASS = {  # tier -> (tint, rough, trans)
  1: ((0.30, 0.34, 0.20), 0.45, 0.55), 2: ((0.45, 0.62, 0.40), 0.18, 0.85),
  3: ((0.80, 0.88, 0.90), 0.06, 0.95), 4: ((0.92, 0.96, 1.00), 0.02, 1.00)}
GALPHA = {1: 0.60, 2: 0.50, 3: 0.34, 4: 0.26}
NECK = {"heal": (0.12, 0.98), "cures": (0.09, 1.10), "gives": (0.12, 0.98)}

def build(key, p):
    t = p.get("tier", 1); fam = family(p)
    sx = jit(key, 1, 0.92, 1.08); sz = jit(key, 2, 0.92, 1.10) * (1.0 + 0.04 * (t - 1))
    tint, rough, trans = GLASS[t]
    prof = PROF[fam]
    glass = lathe("glass", prof); put(glass, mat("glass", tint, rough, 0.0, 0.0, alpha=GALPHA[t]))
    fill = jit(key, 3, 0.52, 0.74)
    zl = 0.74 * prof[-1][1] * fill / 0.74 if False else fill * 0.72
    liq_prof = [(r * 0.86, z) for r, z in prof]
    liq = lathe("liq", liq_prof, zmax=zl)
    lc = lin(liquid_hex(p)); vj = jit(key, 4, 0.78, 1.12); lc = tuple(min(1.0, c * vj) for c in lc)
    sat = jit(key, 5, 0.85, 1.15); mn = sum(lc) / 3; lc = tuple(max(0.0, min(1.0, mn + (c - mn) * sat)) for c in lc)
    if t == 1: lc = tuple(c * 0.85 for c in lc)
    put(liq, mat("liq", lc, 0.25, 0.0, 0.0, emit=lc, es=0.10 + 0.03 * t))
    nr, nz = NECK[fam]
    cork = mat("cork", (0.42, 0.27, 0.13), 0.9)
    wax = mat("wax", (0.30, 0.07, 0.05), 0.55)
    rag = mat("rag", (0.55, 0.50, 0.38), 0.95)
    brass = mat("brass", (0.80, 0.55, 0.20), 0.30, 1.0)
    silver = mat("silver", (0.82, 0.84, 0.88), 0.18, 1.0)
    twine = mat("twine", (0.50, 0.40, 0.25), 0.9)
    objs = [glass, liq]
    if t == 1:      # wax dipped over a rag plug, string-tied
        objs.append(prim_cyl(nr * 0.95, 0.12, (0, 0, nz + 0.02), rag, 12))
        objs.append(prim_sph(nr * 1.25, (0, 0, nz + 0.10), wax, (1, 1, 0.8)))
        objs.append(prim_tor(nr * 1.0, 0.02, (0, 0, nz - 0.07), twine))
    elif t == 2:    # plain cork, string
        objs.append(prim_cyl(nr * 0.95, 0.18, (0, 0, nz + 0.07), cork, 20))
        objs.append(prim_tor(nr * 1.0, 0.018, (0, 0, nz - 0.06), twine))
    elif t == 3:    # waxed cork under a brass band
        objs.append(prim_cyl(nr * 0.98, 0.20, (0, 0, nz + 0.08), cork, 20))
        objs.append(prim_cyl(nr * 1.12, 0.06, (0, 0, nz - 0.02), brass, 24))
        objs.append(prim_sph(nr * 0.9, (0, 0, nz + 0.20), wax, (1, 1, 0.55)))
    else:           # silver cap, red seal, a bead of light in the glass
        objs.append(prim_cyl(nr * 1.12, 0.22, (0, 0, nz + 0.07), silver, 28))
        objs.append(prim_cyl(nr * 1.25, 0.05, (0, 0, nz - 0.05), silver, 28))
        objs.append(prim_sph(nr * 0.7, (0, 0, nz + 0.21), wax, (1, 1, 0.6)))
    sh = seal_hex(p)
    if sh:          # a cure that also gives: a blob of wax in the cured colour on the shoulder
        sm = mat("seal", lin(sh), 0.5, 0.0, 0.0, emit=lin(sh), es=0.25)
        objs.append(prim_sph(0.07, (nr * 1.5, -nr * 1.1, nz - 0.20), sm, (1, 1, 0.7)))
    # coaster
    bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=0.62, depth=0.07, location=(0, 0, -0.035)); c = bpy.context.object
    put(c, mat("coaster", (0.17, 0.11, 0.06), 0.9)); objs.append(c)
    return objs, (sx, sz)

def clear(): bpy.ops.wm.read_factory_settings(use_empty=True)

def pts_of(objs, sx, sz):
    pts = []
    for o in objs:
        for cc in o.bound_box: pts.append(o.matrix_world @ Vector(cc))
    return [Vector((v.x * sx, v.y * sx, v.z * sz)) for v in pts]

def render_one(key, p, res=256):
    clear()
    objs, (sx, sz) = build(key, p)
    # apply per-key jitter by scaling every part about the origin
    for o in objs: o.scale = (o.scale.x * sx, o.scale.y * sx, o.scale.z * sz); o.location = (o.location.x * sx, o.location.y * sx, o.location.z * sz)
    bpy.context.view_layer.update()
    pts = []
    for o in objs:
        for cc in o.bound_box: pts.append(o.matrix_world @ Vector(cc))
    lo = Vector((min(v.x for v in pts), min(v.y for v in pts), min(v.z for v in pts)))
    hi = Vector((max(v.x for v in pts), max(v.y for v in pts), max(v.z for v in pts)))
    ctr = (lo + hi) / 2
    sun = bpy.data.lights.new("sun", 'SUN'); sun.energy = 2.0
    so = bpy.data.objects.new("sun", sun); bpy.context.scene.collection.objects.link(so)
    so.rotation_euler = (math.radians(48), 0, math.radians(30))
    w = bpy.data.worlds.new("w"); w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.66, 0.74, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.6
    bpy.context.scene.world = w
    sc = bpy.context.scene
    for name in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
        try: sc.render.engine = name; break
        except Exception: pass
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.render.film_transparent = True
    sc.view_settings.view_transform = 'Standard'
    sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
    try: sc.eevee.taa_render_samples = 48
    except Exception: pass
    cam = bpy.data.cameras.new("cam"); co = bpy.data.objects.new("cam", cam)
    sc.collection.objects.link(co); sc.camera = co
    cam.type = 'ORTHO'
    d = Vector((0.35, -1.0, 0.55)).normalized()
    co.location = ctr + d * 400
    co.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.view_layer.update()
    inv = co.matrix_world.inverted()
    cs = [inv @ v for v in pts]
    x0, x1 = min(c.x for c in cs), max(c.x for c in cs); y0, y1 = min(c.y for c in cs), max(c.y for c in cs)
    cam.ortho_scale = max(x1 - x0, y1 - y0) * 1.12
    off = Vector(((x0 + x1) / 2, (y0 + y1) / 2, 0))
    co.location = co.location + co.matrix_world.to_3x3() @ off
    cam.clip_start = 1; cam.clip_end = 1000
    path = os.path.join(RDIR, "%s_256.png" % key)
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return path

def down2(a):
    h, w = a.shape[:2]; a = a.reshape(h // 2, 2, w // 2, 2, 4); al = a[..., 3]
    num = (a[..., :3] * al[..., None]).sum(axis=(1, 3)); den = al.sum(axis=(1, 3))
    return np.concatenate([num / np.maximum(den[..., None], 1e-6), (den / 4)[..., None]], axis=2).astype(np.float32)

keys = list(POT.keys())
if ONLY: keys = [k for k in keys if k in ONLY.split(",")]
if TIER: keys = [k for k in keys if str(POT[k].get("tier")) == TIER]
report = {}; by_tier = {}
for key in keys:
    p = POT[key]
    path = render_one(key, p)
    a = read_png(path); al = a[..., 3]
    opaque = int((al > 0.02).sum())
    assert opaque > 0.07 * al.size, "BLANK %s opaque=%d" % (key, opaque)
    small = down2(a); sa = small[..., 3]
    border = float(sa[0].max() + sa[-1].max() + sa[:, 0].max() + sa[:, -1].max())
    assert border < 0.02, "BORDER NOT CLEAR %s border=%s" % (key, border)
    for d in (OUT_A, OUT_W):
        o = os.path.join(d, "%s.png" % key); write_png(o, small)
    chk = read_png(os.path.join(OUT_W, "%s.png" % key)); assert abs(int((chk[..., 3] > 0.02).sum()) - int((sa > 0.02).sum())) <= 0.01 * sa.size
    lum = float((small[..., :3] * sa[..., None]).sum() / max(sa.sum(), 1e-6) / 3)
    report[key] = dict(tier=p.get("tier"), fam=family(p), opaque256=opaque, border128=border, lum=round(lum, 3))
    by_tier.setdefault(p.get("tier"), []).append(small)

def sheet(icons, path, cols=16, S=1):
    rows = (len(icons) + cols - 1) // cols; cell = 128 * S + 6
    sh = np.zeros((rows * cell, cols * cell, 4), np.float32); sh[..., :3] = (0.09, 0.10, 0.12); sh[..., 3] = 1
    for i, ic in enumerate(icons):
        up = np.repeat(np.repeat(ic, S, 0), S, 1) if S > 1 else ic
        y, x = (i // cols) * cell + 3, (i % cols) * cell + 3; al = up[..., 3:4]
        sh[y:y + 128 * S, x:x + 128 * S, :3] = up[..., :3] * al + sh[y:y + 128 * S, x:x + 128 * S, :3] * (1 - al)
    write_png(path, sh)
for t, ic in by_tier.items(): sheet(ic, os.path.join(RDIR, "_sheet_tier%s.png" % t))
rp = os.path.join(RDIR, "report.json"); old = json.load(open(rp)) if os.path.exists(rp) else {}
old.update(report); json.dump(old, open(rp, "w"), indent=1)
print("POTIONICONS OK", len(report))
