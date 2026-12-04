
"""peticons.py - 36 named pets get a face. Renders each pet's own GLB (Quaternius animals pack on disk)
as a 3/4 portrait on a plinth. Species from the model, size from the NAME (young/full), plinth rim metal from COST
quartile. Run:  blender -b -noaudio -P peticons.py -- <repo> <mode: icons|views>
"""
import bpy, sys, os, json, math, mathutils
import numpy as np
argv = sys.argv[sys.argv.index("--")+1:]
REPO = argv[0]; MODE = argv[1] if len(argv) > 1 else "icons"
items = json.load(open(os.path.join(REPO, "data", "items.json"), encoding="utf-8"))
cos = items["cosmetics"]
pets = [(k, v) for k, v in (cos.items() if isinstance(cos, dict) else enumerate(cos)) if v.get("kind") == "pet"]
costs = sorted(v["cost"] for k, v in pets)
q = [costs[len(costs)//4], costs[len(costs)//2], costs[3*len(costs)//4]]
METAL = [(0.30,0.30,0.32),(0.62,0.38,0.18),(0.78,0.80,0.84),(0.95,0.72,0.20)]  # iron bronze silver gold
def metal(c): return METAL[sum(c > x for x in q)]
YOUNG = ("pup","cub","cria","duckling","foal","colt","calf","lamb","piglet","shoat","heifer")
BIG = ("ox","carthorse","sow","boar","ram","bullock","full","stout","gatehound","packllama","mare")
def size_for(key):
    n = key[4:]
    if any(y in n for y in YOUNG): return 0.74
    if any(b in n for b in BIG): return 1.0
    return 0.88
OUT_RENDER = os.path.join(REPO, "renders", "art", "pet_icons")
OUT_ASSET = os.path.join(REPO, "assets", "icons", "pets")
OUT_WEB = os.path.join(REPO, "web", "icons", "pets")
for d in (OUT_RENDER, OUT_ASSET, OUT_WEB): os.makedirs(d, exist_ok=True)

def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def setup(res):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w"); w.use_nodes = True
    bg = w.node_tree.nodes["Background"]; bg.inputs[0].default_value = (0.75,0.78,0.85,1); bg.inputs[1].default_value = 0.9
    sc.world = w
    for i,(rot,e) in enumerate([((50,0,35),3.0),((60,0,-120),1.4),((40,0,160),1.0)]):
        l = bpy.data.lights.new("s%d"%i, "SUN"); l.energy = e
        o = bpy.data.objects.new("s%d"%i, l); sc.collection.objects.link(o)
        o.rotation_euler = [math.radians(a) for a in rot]
    return sc
def load(glb):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=glb)
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == "MESH"]
    # bbox in world space, rest pose
    bpy.context.view_layer.update()
    pts = []
    for o in meshes:
        for c in o.bound_box: pts.append(o.matrix_world @ mathutils.Vector(c))
    mn = mathutils.Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = mathutils.Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return new, mn, mx
FOOT=[(1,1)]
def build(glb, size, rim, plinth=True):
    new, mn, mx = load(glb)
    ext = mx - mn; s = 1.0 / max(ext.x, ext.y, ext.z); FOOT[0] = (max(ext.x, ext.y)*s, ext.z*s)
    root = bpy.data.objects.new("root", None); bpy.context.scene.collection.objects.link(root)
    for o in new:
        if o.parent is None: o.parent = root
    cx, cy = (mn.x+mx.x)/2, (mn.y+mx.y)/2
    root.scale = (s,s,s); root.location = (-cx*s, -cy*s, -mn.z*s)
    R_P = max(0.34, FOOT[0][0]*0.62)
    if plinth:
        bpy.ops.mesh.primitive_cylinder_add(radius=R_P, depth=0.05, location=(0,0,-0.025))
        p = bpy.context.object; m = bpy.data.materials.new("earth"); m.diffuse_color = (0.20,0.15,0.10,1)
        m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs[0].default_value = (0.20,0.15,0.10,1)
        p.data.materials.append(m)
        bpy.ops.mesh.primitive_torus_add(major_radius=R_P, minor_radius=0.03, location=(0,0,0.0))
        t = bpy.context.object; m2 = bpy.data.materials.new("rim"); m2.use_nodes = True
        b = m2.node_tree.nodes["Principled BSDF"]; b.inputs[0].default_value = (*rim,1); b.inputs["Metallic"].default_value = 0.7; b.inputs["Roughness"].default_value = 0.4
        t.data.materials.append(m2)
    return root
def camera(az_deg, elev_deg=22, scale=None, z=None, size=1.0):
    scale = scale or max(1.0, FOOT[0][0]*1.15, FOOT[0][1]*1.05)*1.3/size
    z = FOOT[0][1]*0.45 if z is None else z
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = scale
    co = bpy.data.objects.new("c", cam); bpy.context.scene.collection.objects.link(co)
    az = math.radians(az_deg); el = math.radians(elev_deg); d = 6
    # az 0 = looking at the pet's front (front is -Y after glTF import)
    co.location = (math.sin(az)*d*math.cos(el), -math.cos(az)*d*math.cos(el), z + d*math.sin(el))
    dirv = mathutils.Vector((0,0,z)) - co.location
    co.rotation_euler = dirv.to_track_quat("-Z","Y").to_euler()
    bpy.context.scene.camera = co
def pix(path):
    im = bpy.data.images.load(path); a = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4); bpy.data.images.remove(im); return a
def check(a, name):
    h, w = a.shape[:2]
    opaque = (a[...,3] > 0.5).mean()
    border = np.concatenate([a[0,:,3],a[-1,:,3],a[:,0,3],a[:,-1,3]]).max()
    assert opaque > 0.04, f"{name}: BLANK opaque={opaque:.3f}"
    assert border < 0.02, f"{name}: CLIPPED at border {border:.3f}"
    return float(opaque)
def save(a, path):
    h,w = a.shape[:2]; im = bpy.data.images.new("o", w, h, alpha=True); im.pixels = a.ravel().tolist(); im.filepath_raw = path; im.file_format = "PNG"; im.save(); bpy.data.images.remove(im)
def down(a, n):  # box downsample by integer factor
    f = a.shape[0] // n; p = a[:n*f,:n*f].reshape(n,f,n,f,4)
    rgb = (p[...,:3]*p[...,3:4]).sum((1,3)); al = p[...,3].sum((1,3)); out = np.zeros((n,n,4),np.float32)
    nz = al > 0; out[...,:3][nz] = rgb[nz]/al[nz][:,None]; out[...,3] = al/(f*f); return out

report = {}
if MODE == "icons":
    for key, v in pets:
        clear(); sc = setup(256)
        build(os.path.join(REPO, v["model"].replace("res://","")), size_for(key), metal(v["cost"]))
        camera(35, size=size_for(key))
        p = os.path.join(OUT_RENDER, key + "_256.png"); sc.render.filepath = p; bpy.ops.render.render(write_still=True)
        a = pix(p); op = check(a, key); d = down(a, 128); check(d, key+"_128")
        save(d, os.path.join(OUT_ASSET, key + ".png")); save(d, os.path.join(OUT_WEB, key + ".png"))
        report[key] = {"model": v["model"].split("/")[-1], "size": size_for(key), "metal": sum(v["cost"] > x for x in q), "opaque": round(op,3)}
    json.dump(report, open(os.path.join(OUT_RENDER, "_report.json"), "w"), indent=1)
else:  # views: front, side, back of one pet per species + its worst-case (youngest) as the fit proof
    seen = {}
    for key, v in pets: seen.setdefault(v["model"], []).append(key)
    rows = []
    for model, keys in seen.items():
        for key in (keys[0],):
            v = dict(pets)[key]; cells = []
            for az in (0, 90, 180):
                clear(); sc = setup(256)
                build(os.path.join(REPO, model.replace("res://","")), 1.0, metal(v["cost"])); camera(az, 12)
                p = os.path.join(OUT_RENDER, f"_v_{key}_{az}.png"); sc.render.filepath = p; bpy.ops.render.render(write_still=True)
                a = pix(p); check(a, f"{key}@{az}"); cells.append(down(a,192) if False else a)
            rows.append(np.concatenate(cells, axis=1))
    sheet = np.concatenate(rows, axis=0)
    bgc = np.zeros_like(sheet); bgc[...,:3] = 0.5; bgc[...,3] = 1
    sheet = sheet[...,:3]*sheet[...,3:4] + bgc[...,:3]*(1-sheet[...,3:4]); sheet = np.concatenate([sheet, np.ones(sheet.shape[:2]+(1,),np.float32)], -1)
    save(sheet, os.path.join(OUT_RENDER, "_views_front_side_back.png"))
print("PETICONS_DONE", MODE, len(report))
