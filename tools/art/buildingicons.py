"""buildingicons - hub 64x64 icons for every town building, one per TIER.
  blender -b -noaudio -P tools/art/buildingicons.py -- --repo <repo> [--only well,inn]
Renders the real shipped assets/buildings/town_<type>_t<k>.glb, dressed like town.gd _dress(),
three-quarter view, front = -Z toward camera side (glTF front faces -Y in Blender). Wear is the
point: T1 patched/turf, T3 cut stone and tile - the icon shows the tier, not a stat.
Outputs: assets/icons/buildings/<type>_t<k>.png (64px), <type>.png (= T1 default),
         renders/art/building_icons/<type>_t<k>_256.png, sheets, report.json.
Every PNG re-opened: opaque floor and clear border asserted.
"""
import bpy, sys, os, math, json
import numpy as np
from mathutils import Vector
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lordgen import read_png, write_png

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
def arg(n, d=None): return argv[argv.index(n) + 1] if n in argv else d
REPO = arg("--repo"); ONLY = arg("--only")
BDIR = os.path.join(REPO, "assets", "buildings")
ICON = os.path.join(REPO, "assets", "icons", "buildings")
RDIR = os.path.join(REPO, "renders", "art", "building_icons")
os.makedirs(ICON, exist_ok=True); os.makedirs(RDIR, exist_ok=True)
TYPES = ["well", "inn", "hall", "barracks", "granary", "chapel", "stables", "guild", "bathhouse", "mage_tower", "market",
         "house_a", "house_b", "house_c", "house_d", "mine", "sawmill", "watermill", "windmill", "workshop", "wall"]
if ONLY: TYPES = ONLY.split(",")
KIT_TEX = {"MI_Brick": "T_Brick_BaseColor.png", "MI_Plaster": "T_Plaster_BaseColor.png",
           "MI_RockTrim": "T_RockTrim_BaseColor.png", "MI_RoundTiles": "T_RoundTiles_BaseColor.png",
           "MI_UnevenBrick": "T_UnevenBrick_BaseColor.png", "MI_WoodTrim": "T_WoodTrim_BaseColor.png",
           "MI_WoodTrim_Wear": "T_WoodTrim_BaseColor.png", "MI_Cobble": "T_Cobble_BaseColor.jpg",
           "MI_Dirt": "T_Dirt_BaseColor.jpg", "MI_Grass": "T_Meadow_BaseColor.jpg"}
KIT_FLAT = {"MI_MetalOrnaments": ((0.07, 0.07, 0.08, 1), 0.42, 1.0), "MI_Vine": ((0.17, 0.30, 0.12, 1), 0.85, 0.0),
            "MI_WindowGlass": ((0.09, 0.12, 0.15, 1), 0.12, 0.0)}

# hub-dashboard legibility: the mine T1/T2 portal is black on dark earth and read faintest on the 64px sheet.
# Only extra light, no geometry change - the tier is still the tier. (t, k) -> light multiplier.
LIFT = {("mine", 1): 1.7, ("mine", 2): 1.7}

def clear(): bpy.ops.wm.read_factory_settings(use_empty=True)

def dress(objs):
    kd = os.path.join(REPO, "assets", "kit", "textures")
    n = 0
    for o in objs:
        if o.type != 'MESH': continue
        for m in o.data.materials:
            if not m or not m.use_nodes: continue
            stem = m.name.split(".")[0]; nt = m.node_tree
            b = nt.nodes.get("Principled BSDF")
            if b is None: continue
            if stem in KIT_TEX:
                # engine _dress() swaps by NAME regardless of any embedded image: do the same
                f = os.path.join(kd, KIT_TEX[stem]); assert os.path.exists(f), f
                img = bpy.data.images.load(f)
                if not b.inputs["Base Color"].is_linked:      # glb MR texture may exist but Base Color is bare
                    t = nt.nodes.new("ShaderNodeTexImage"); t.image = img
                    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
                    if not b.inputs["Roughness"].is_linked: b.inputs["Roughness"].default_value = 0.8
                    n += 1
            elif any(x.type == 'TEX_IMAGE' for x in nt.nodes): continue
            elif stem in KIT_FLAT:
                c, r, mt = KIT_FLAT[stem]
                b.inputs["Base Color"].default_value = c; b.inputs["Roughness"].default_value = r
                b.inputs["Metallic"].default_value = mt; n += 1
    return n

def tiers_for(t):
    k = 1
    out = []
    while os.path.exists(os.path.join(BDIR, "town_%s_t%d.glb" % (t, k))): out.append(k); k += 1
    return out

def corners(objs):
    pts = []
    for o in objs:
        if o.type != 'MESH': continue
        for c in o.bound_box: pts.append(o.matrix_world @ Vector(c))
    return pts

def render_one(t, k, res=256):
    clear()
    p = os.path.join(BDIR, "town_%s_t%d.glb" % (t, k))
    bpy.ops.import_scene.gltf(filepath=p)
    objs = list(bpy.data.objects)
    nd = dress(objs)
    bpy.context.view_layer.update()
    pts = corners(objs)
    lo = Vector((min(v.x for v in pts), min(v.y for v in pts), min(v.z for v in pts)))
    hi = Vector((max(v.x for v in pts), max(v.y for v in pts), max(v.z for v in pts)))
    ctr = (lo + hi) / 2
    # small packed-earth footing so the building sits, not floats
    rad = max(hi.x - lo.x, hi.y - lo.y) * 0.62
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=rad, depth=0.12, location=(ctr.x, ctr.y, lo.z - 0.06))
    g = bpy.context.object
    m = bpy.data.materials.new("gnd"); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (0.20, 0.15, 0.09, 1); b.inputs["Roughness"].default_value = 0.95
    g.data.materials.append(m)
    pts += [Vector((ctr.x + math.cos(a) * rad, ctr.y + math.sin(a) * rad, lo.z - 0.12)) for a in np.linspace(0, 6.283, 16)]
    # lights
    sun = bpy.data.lights.new("sun", 'SUN'); sun.energy = 2.4 * LIFT.get((t, k), 1.0)
    so = bpy.data.objects.new("sun", sun); bpy.context.scene.collection.objects.link(so)
    so.rotation_euler = (math.radians(50), 0, math.radians(35))
    w = bpy.data.worlds.new("w"); w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.62, 0.72, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.55 * LIFT.get((t, k), 1.0)
    bpy.context.scene.world = w
    sc = bpy.context.scene
    for name in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
        try: sc.render.engine = name; break
        except Exception: pass
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.render.film_transparent = True
    sc.view_settings.view_transform = 'Standard'
    sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
    try: sc.eevee.taa_render_samples = 32
    except Exception: pass
    cam = bpy.data.cameras.new("cam"); co = bpy.data.objects.new("cam", cam)
    sc.collection.objects.link(co); sc.camera = co
    cam.type = 'ORTHO'
    d = (Vector((0.50, -1.0, 0.62))).normalized()
    co.location = ctr + d * 400
    co.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.view_layer.update()
    inv = co.matrix_world.inverted()
    cs = [inv @ v for v in pts]
    x0, x1 = min(c.x for c in cs), max(c.x for c in cs); y0, y1 = min(c.y for c in cs), max(c.y for c in cs)
    sz = max(x1 - x0, y1 - y0) * 1.10
    cam.ortho_scale = sz
    off = Vector(((x0 + x1) / 2, (y0 + y1) / 2, 0))
    co.location = co.location + co.matrix_world.to_3x3() @ off
    cam.clip_start = 1; cam.clip_end = 1000
    path = os.path.join(RDIR, "%s_t%d_256.png" % (t, k))
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return path, nd, dict(bbox=[round(v, 2) for v in (hi - lo)])

def downsample(a, f=4):
    h, w = a.shape[:2]
    a = a.reshape(h // f, f, w // f, f, 4)
    al = a[..., 3]
    num = (a[..., :3] * al[..., None]).sum(axis=(1, 3))
    den = al.sum(axis=(1, 3))
    rgb = num / np.maximum(den[..., None], 1e-6)
    return np.concatenate([rgb, (den / (f * f))[..., None]], axis=2).astype(np.float32)

report = {}
fails = []
sheet_rows = []
for t in TYPES:
    row = []
    for k in tiers_for(t):
        path, nd, info = render_one(t, k)
        a = read_png(path)                       # top-down, straight alpha
        al = a[..., 3]
        opaque = int((al > 0.02).sum())
        assert opaque > 0.08 * al.size, "BLANK %s opaque=%d" % (path, opaque)
        if nd == 0: print("NOTE: no kit-dressed surface in %s t%d (own materials) - LOOK at it" % (t, k))
        small = downsample(a, 4)
        sa = small[..., 3]
        sop = int((sa > 0.02).sum()); border = float(sa[0].max() + sa[-1].max() + sa[:, 0].max() + sa[:, -1].max())
        assert sop > 0.12 * sa.size, "64px TOO EMPTY %s %d" % (t, sop)
        assert border < 0.02, "64px BORDER NOT CLEAR %s t%d border=%s" % (t, k, border)
        out = os.path.join(ICON, "%s_t%d.png" % (t, k)); write_png(out, small)
        chk = read_png(out); assert abs(int((chk[..., 3] > 0.02).sum()) - sop) <= 0.01 * sa.size, "readback mismatch " + out
        if k == 1: write_png(os.path.join(ICON, "%s.png" % t), small)
        # 128px companion for desk-distance hub viewing (same render, 2x2 box downsample; 64px files untouched)
        big = downsample(a, 2); ba = big[..., 3]
        bop = int((ba > 0.02).sum()); bborder = float(ba[0].max() + ba[-1].max() + ba[:, 0].max() + ba[:, -1].max())
        assert bop > 0.12 * ba.size, "128px TOO EMPTY %s t%d %d" % (t, k, bop)
        assert bborder < 0.02, "128px BORDER NOT CLEAR %s t%d border=%s" % (t, k, bborder)
        o128 = os.path.join(ICON, "%s_t%d_128.png" % (t, k)); write_png(o128, big)
        c128 = read_png(o128); assert c128.shape[0] == 128 and abs(int((c128[..., 3] > 0.02).sum()) - bop) <= 0.01 * ba.size, "128 readback " + o128
        report["%s_t%d" % (t, k)] = dict(opaque256=opaque, opaque64=sop, border64=border, dressed=nd, **info)
        row.append(small)
    sheet_rows.append(row)

# contact sheet: native 64 on a dark dashboard ground, 3x upscale (nearest) so it can be LOOKED at
W = max(len(r) for r in sheet_rows); S = 3; cell = 64 * S + 8
H = len(sheet_rows)
sheet = np.zeros((H * cell, W * cell, 4), np.float32); sheet[..., :3] = (0.09, 0.10, 0.12); sheet[..., 3] = 1
for ri, row in enumerate(sheet_rows):
    for ci, ic in enumerate(row):
        up = np.repeat(np.repeat(ic, S, 0), S, 1)
        y, x = ri * cell + 4, ci * cell + 4
        al = up[..., 3:4]
        sheet[y:y + 64 * S, x:x + 64 * S, :3] = up[..., :3] * al + sheet[y:y + 64 * S, x:x + 64 * S, :3] * (1 - al)
write_png(os.path.join(RDIR, "_sheet_%s.png" % ("all" if not ONLY else ONLY.replace(",", "_")[:40])), sheet)
_rp = os.path.join(RDIR, "report.json")
_old = json.load(open(_rp)) if os.path.exists(_rp) else {}
_old.update(report)                      # --only runs MERGE, never drop the other types
json.dump(_old, open(_rp, "w"), indent=1)
print("BUILDINGICONS OK", len(report))
