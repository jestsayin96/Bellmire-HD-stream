
# squareclear - DOES THE t4 FOUNTAIN CLEAR THE SQUARE AT L12?  plan + 3/4 + side proof, real glbs, real engine geometry.
#   blender -b -noaudio -P tools/art/squareclear.py -- --repo <repo> --out <dir>
# Engine geometry (scripts/town.gd _build_market_square / _pick_market_slot): well on the hex-cell centre, the six stalls on a 13.5 m ring at the
# MID-ANGLES between hex neighbours (each carved 2.6 m radius), the t4 market (14.73 x 9.30) stands on one slot centre, front to the well.
import bpy, sys, os, math, json
import numpy as np
from mathutils import Vector
argv = sys.argv[sys.argv.index("--") + 1:]
def arg(n): return argv[argv.index(n) + 1]
REPO, OUT = arg("--repo"), arg("--out"); os.makedirs(OUT, exist_ok=True)
B = os.path.join(REPO, "assets", "buildings")
bpy.ops.wm.read_factory_settings(use_empty=True)
def load(p):
    before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=p)
    new = [o for o in bpy.data.objects if o not in before]
    root = bpy.data.objects.new("r_" + os.path.basename(p), None); bpy.context.scene.collection.objects.link(root)
    for o in new:
        if o.parent is None: o.parent = root
    bpy.context.view_layer.update(); return root, new
def pts(objs):
    out = []
    for o in objs:
        if o.type != 'MESH': continue
        M = o.matrix_world
        out += [M @ v.co for v in o.data.vertices]
    return np.array([[p.x, p.y, p.z] for p in out])
rep = {}
wr, wo = load(os.path.join(B, "town_well_t4.glb"))
wp = pts(wo); rep["well_t4_radius_m"] = round(float(np.hypot(wp[:, 0], wp[:, 1]).max()), 3); rep["well_t4_zmin"] = round(float(wp[:, 2].min()), 3)
mr, mo = load(os.path.join(B, "town_market_t4.glb"))
mp = pts(mo); lo = mp.min(0); hi = mp.max(0); cx, cy = (lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2
SLOT = 13.5
# front is -Y after the glTF import, so a market at +Y faces the origin with NO yaw
mr.location = (-cx, SLOT - cy, -lo[2]); bpy.context.view_layer.update()
mp = pts(mo); rep["market_t4_dims"] = [round(float(x), 2) for x in (mp.max(0) - mp.min(0))]
d = np.hypot(mp[:, 0], mp[:, 1]); rep["market_nearest_vertex_to_well_centre_m"] = round(float(d.min()), 3)
rep["fountain_to_market_gap_m"] = round(float(d.min()) - rep["well_t4_radius_m"], 3)
# the other five stalls, each a 2.6 m carve on the 13.5 ring
gaps = []
for i in range(1, 6):
    a = math.radians(90 + 60 * i); sx, sy = SLOT * math.cos(a), SLOT * math.sin(a)
    dm = float(np.hypot(mp[:, 0] - sx, mp[:, 1] - sy).min())
    gaps.append(round(dm - 2.6, 3))
    rep.setdefault("stall_carve_gap_to_fountain_m", round(SLOT - 2.6 - rep["well_t4_radius_m"], 3))
rep["market_to_other_stall_carve_gaps_m"] = gaps
rep["well_nav_carve_m"] = 2.2; rep["well_t4_over_nav_carve_cm"] = round((rep["well_t4_radius_m"] - 2.2) * 100, 1)
# ground, hex cells for scale, stall carve discs
def mat(n, c, r=0.9):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = c; b.inputs["Roughness"].default_value = r; return m
bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=20, depth=0.4, location=(0, 0, -0.2)); g = bpy.context.object; g.data.materials.append(mat("g", (0.22, 0.25, 0.13, 1)))
bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=16, depth=0.05, location=(0, 0, 0.03)); g2 = bpy.context.object; g2.data.materials.append(mat("sq", (0.30, 0.26, 0.19, 1)))
cm = mat("carve", (0.85, 0.2, 0.15, 1))
def ring(x, y, r, m, z=0.09):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=0.07, major_segments=64, minor_segments=6, location=(x, y, z)); bpy.context.object.data.materials.append(m)
ring(0, 0, 2.2, cm)
for i in range(1, 6):
    a = math.radians(90 + 60 * i); ring(SLOT * math.cos(a), SLOT * math.sin(a), 2.6, cm)
ring(0, SLOT, 2.6, cm)
# the fountain's own footprint ring
ring(0, 0, rep["well_t4_radius_m"], mat("fp", (0.15, 0.4, 0.9, 1)), 0.12)
# bodies for scale: Knight beside the fountain bench and one on the market front
def knight(x, y, yaw):
    r, o = load(os.path.join(REPO, "assets", "characters", "kaykit_adv2", "Knight.glb"))
    legs = [q for q in o if q.type == 'MESH' and 'Leg' in q.name]      # feet = the lowest LEG vertex (the whole-body bbox floats the man)
    lp = pts(legs); r.location = (x, y, -lp[:, 2].min()); r.rotation_euler = (0, 0, yaw); bpy.context.view_layer.update(); return r, o
k1 = knight(3.2, -1.0, math.radians(90)); k2 = knight(0, SLOT - 5.4, 0)
kp = pts(k1[1]); kl = pts([q for q in k1[1] if q.type == "MESH" and "Leg" in q.name]); rep["knight_height_m"] = round(float(kp[:, 2].max() - kl[:, 2].min()), 2); rep["knight_feet_z"] = round(float(kl[:, 2].min()), 3)
sun = bpy.data.lights.new("sun", 'SUN'); sun.energy = 4.0
so = bpy.data.objects.new("sun", sun); bpy.context.scene.collection.objects.link(so); so.rotation_euler = (math.radians(50), 0, math.radians(35))
w = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.62, 0.72, 1); bpy.context.scene.world = w
sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.render.film_transparent = True
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
try: sc.eevee.taa_render_samples = 24
except Exception: pass
cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co; cam.clip_end = 2000
def shot(name, kind, w_, h_):
    sc.render.resolution_x, sc.render.resolution_y = w_, h_
    cam.type = 'ORTHO'
    if kind == "top": cam.ortho_scale = 48; co.location = (0, 0, 300); co.rotation_euler = (0, 0, 0)
    elif kind == "tq": cam.ortho_scale = 50; el = math.radians(40); co.location = (0, 0 - 300 * math.cos(el), 300 * math.sin(el)); co.rotation_euler = (math.radians(90) - el, 0, 0)
    elif kind == "side": g.hide_render = True; g2.hide_render = True; cam.ortho_scale = 40; co.location = (300, 2, 3); co.rotation_euler = (math.radians(90), 0, math.radians(90))
    p = os.path.join(OUT, name); sc.render.filepath = p; bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(p); W, H = im.size
    a = np.array(im.pixels[:]).reshape(H, W, 4)[:, :, 3]
    op = int((a > 0.02).sum()); border = float(a[0].max() + a[-1].max() + a[:, 0].max() + a[:, -1].max())
    bpy.data.images.remove(im)
    assert op > (0.015 if kind == "side" else 0.2) * W * H, "BLANK %s %d" % (name, op)
    rep.setdefault("checks", {})[name] = {"opaque_px": op, "border_alpha": round(border, 4)}
    assert border < 0.02, "BORDER " + name
shot("sq_plan.png", "top", 1600, 1600); shot("sq_tq.png", "tq", 1600, 1200); shot("sq_side.png", "side", 1600, 700)
json.dump(rep, open(os.path.join(OUT, "square_clear.json"), "w"), indent=1); print("ALLDONE", json.dumps(rep), flush=True)
