# townlayout - THE TOWN AT TIER 1 AND TIER 3, SAME PLAN, SIDE BY SIDE.
#   blender -b -noaudio -P tools/art/townlayout.py -- --repo <repo> --out <dir> [--tiers 1,3]
# 30 Nov 2026. Art lane. The proof shot that the town visibly changes as it grows.
# NOT the game's own coordinates (town.gd places procedurally on terrain): a representative
# plan, built from the real shipped assets/buildings/town_*_t<k>.glb. Slots are fixed from the
# LARGER of the tiers so tier 1 and tier 3 stand on IDENTICAL ground - only the buildings change.
import bpy, sys, os, math, json
import numpy as np
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
def arg(n, d=None):
    return argv[argv.index(n) + 1] if n in argv else d
REPO = arg("--repo"); OUT = arg("--out"); TIERS = [int(t) for t in arg("--tiers", "1,3").split(",")]
os.makedirs(OUT, exist_ok=True)
BDIR = os.path.join(REPO, "assets", "buildings")
RINGS = [
    ["hall", "market", "inn", "chapel", "guild", "workshop"],
    ["barracks", "granary", "stables", "bathhouse", "mage_tower", "house_a", "house_b", "house_c", "house_d"],
    ["sawmill", "watermill", "windmill", "mine"],
]
GAP = 7.0

def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def load(name, tier):
    p = os.path.join(BDIR, "town_%s_t%d.glb" % (name, tier))
    assert os.path.exists(p), p
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=p)
    new = [o for o in bpy.data.objects if o not in before]
    root = bpy.data.objects.new("b_%s_t%d" % (name, tier), None)
    bpy.context.scene.collection.objects.link(root)
    for o in new:
        if o.parent is None:
            o.parent = root
    bpy.context.view_layer.update()
    return root, new

def bbox(objs):
    lo = Vector((1e9,) * 3); hi = Vector((-1e9,) * 3)
    for o in objs:
        if o.type != 'MESH': continue
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            lo = Vector(map(min, lo, w)); hi = Vector(map(max, hi, w))
    return lo, hi

def measure():
    dims = {}
    for ring in RINGS:
        for n in ring:
            best = (0, 0, 0)
            for t in TIERS:
                clear()
                root, objs = load(n, t)
                lo, hi = bbox(objs)
                d = (hi.x - lo.x, hi.y - lo.y, hi.z - lo.z, (lo.x + hi.x) / 2, (lo.y + hi.y) / 2)
                if d[0] * d[1] > best[0] * best[1] if best != (0, 0, 0) else True:
                    best = d
            dims[n] = best
    return dims

def plan(dims):
    slots = {}; rprev = 0.0; prev_rad = 0.0; info = []
    for ri, ring in enumerate(RINGS):
        rads = [math.hypot(dims[n][0], dims[n][1]) / 2 for n in ring]
        need = sum(2 * r + GAP for r in rads) / (2 * math.pi)
        floor = (16.0 if ri == 0 else rprev + prev_rad + max(rads) + GAP)
        R = max(need, floor)
        # start angle: hall due north
        th = math.pi / 2
        n_ = len(ring)
        steps = [(rads[i] + rads[(i + 1) % n_] + GAP) / R for i in range(n_)]
        k = 2 * math.pi / sum(steps)          # spread the ring over the FULL circle
        for i, n in enumerate(ring):
            slots[n] = (R * math.cos(th), R * math.sin(th), th)
            th += steps[i] * k
        info.append((R, max(rads))); rprev = R; prev_rad = max(rads)
    return slots, info

def place(slots, tier, dims):
    keep = []
    # the square: well at the centre
    root, objs = load("well", tier); root.location = (0, 0, 0); keep += objs
    for n, (x, y, th) in slots.items():
        root, objs = load(n, tier)
        lo, hi = bbox(objs)
        cx, cy = (lo.x + hi.x) / 2, (lo.y + hi.y) / 2
        phi = th - math.pi / 2          # front (-Y after glTF import) faces the square
        root.rotation_euler = (0, 0, phi)
        c, s = math.cos(phi), math.sin(phi)
        root.location = (x - (c * cx - s * cy), y - (s * cx + c * cy), -lo.z)
        keep += objs
    return keep

def ground(R):
    bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=R, depth=0.4, location=(0, 0, -0.2))
    g = bpy.context.object; g.name = "ground"
    m = bpy.data.materials.new("gnd"); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.20, 0.23, 0.12, 1); b.inputs["Roughness"].default_value = 0.95
    g.data.materials.append(m)
    # the square: packed earth disc round the well
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=15, depth=0.05, location=(0, 0, 0.03))
    q = bpy.context.object; q.name = "square"
    m2 = bpy.data.materials.new("sq"); m2.use_nodes = True
    b2 = m2.node_tree.nodes["Principled BSDF"]
    b2.inputs["Base Color"].default_value = (0.30, 0.26, 0.19, 1); b2.inputs["Roughness"].default_value = 0.95
    q.data.materials.append(m2)

def lights():
    sun = bpy.data.lights.new("sun", 'SUN'); sun.energy = 4.0
    so = bpy.data.objects.new("sun", sun); bpy.context.scene.collection.objects.link(so)
    so.rotation_euler = (math.radians(50), 0, math.radians(35))
    w = bpy.data.worlds.new("w"); w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.62, 0.72, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    bpy.context.scene.world = w

def render(path, kind, R, res):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE'
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
    try: sc.eevee.taa_render_samples = 24
    except Exception: pass
    cam = bpy.data.cameras.new("cam"); co = bpy.data.objects.new("cam", cam)
    bpy.context.scene.collection.objects.link(co); sc.camera = co
    if kind == "top":
        cam.type = 'ORTHO'; cam.ortho_scale = R * 2.25
        co.location = (0, 0, 400); co.rotation_euler = (0, 0, 0)
    elif kind == "tq":
        cam.type = 'ORTHO'; cam.ortho_scale = R * 2.3
        el = math.radians(52); d = 500
        co.location = (0, -d * math.cos(el), d * math.sin(el) * 1.0)
        co.rotation_euler = (math.radians(90) - el, 0, 0)
    else:  # square close, perspective
        cam.type = 'PERSP'; cam.lens = 35
        co.location = (0, -95, 60); co.rotation_euler = (math.radians(65), 0, 0)
        cam.clip_end = 2000
    cam.clip_end = 2000
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)

def check(path, strict=True):
    im = bpy.data.images.load(path); w, h = im.size
    a = np.array(im.pixels[:]).reshape(h, w, 4)[:, :, 3]
    opaque = int((a > 0.02).sum())
    border = float(a[0].max() + a[-1].max() + a[:, 0].max() + a[:, -1].max())
    bpy.data.images.remove(im)
    assert opaque > 0.2 * w * h, "BLANK/EMPTY %s opaque=%d" % (path, opaque)
    assert (not strict) or border < 0.02, "BORDER NOT CLEAR %s border=%s" % (path, border)
    return opaque, border

if __name__ == "__main__":
    dims = measure()
    slots, info = plan(dims)
    Rtown = info[-1][0] + info[-1][1] + 8
    rep = {"dims": {k: [round(x, 2) for x in v] for k, v in dims.items()},
           "slots": {k: [round(x, 2) for x in v] for k, v in slots.items()}, "rings": info, "Rtown": Rtown, "checks": {}}
    for t in TIERS:
        for kind, res in (("top", 2000), ("tq", 2000), ("sq", 1600)):
            clear(); lights(); ground(Rtown); place(slots, t, dims)
            p = os.path.join(OUT, "town_t%d_%s.png" % (t, kind))
            render(p, kind, Rtown, res)
            rep["checks"]["t%d_%s" % (t, kind)] = check(p, kind != "sq")
            print("DONE", p, rep["checks"]["t%d_%s" % (t, kind)], flush=True)
    json.dump(rep, open(os.path.join(OUT, "layout_report.json"), "w"), indent=1)
    print("ALLDONE", flush=True)
