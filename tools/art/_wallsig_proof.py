"""_wallsig_proof - WALL SIGNATURE fit proof + gate.
Imports the SHIPPED town_wall_t1/t2/t3.glb (not process geometry), scales each by the engine's nominal
(3.25, 1.6, 6.0) with the ground at z=0 as its body, renders front / three_quarter / side / back, per tier
close-ups, for BOTH the props-on repo and the WALL_SIG=0 repo through IDENTICAL cameras. Gate per tier:
moved px >= FLOOR in at least one of front/three_quarter/back close-ups, footprint growth <= 0.05 m,
>= 3 prop parts, no opaque border. RED ON EMPTY.
  blender -b -noaudio -P tools/art/_wallsig_proof.py -- <repo_sig> <repo_nosig>"""
import bpy, sys, os, json
import numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lordgen as G
import townlib as T
a = sys.argv[sys.argv.index("--")+1:]
R1, R0 = a[0], a[1]
FLOOR = 500
ORDER = ("t1", "t2", "t3")
XOFF = {"t1": -4.5, "t2": 0.0, "t3": 4.5}
OUT = os.path.join(R1, "renders", "art", "wall", "sigproof")
os.makedirs(OUT, exist_ok=True)
VIEWS = {"front": 0.0, "three_quarter": 38.0, "side": 90.0, "back": 180.0}
RX, RY = 1100, 900

def load(p):
    im = bpy.data.images.load(p); w, h = im.size
    return np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)

def build(repo):
    G.purge()
    scene, eng = T.scene_setup(RX, RY)
    objs = {}
    for k in ORDER:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(repo, "assets", "buildings", "town_wall_%s.glb" % k))
        ms = [o for o in bpy.data.objects if o not in before and o.type == 'MESH']
        assert len(ms) == 1, "%s: %d meshes" % (k, len(ms))
        o = ms[0]
        mw = o.matrix_world.copy(); o.data.transform(mw); o.parent = None; o.matrix_world = Matrix.Identity(4)
        o.data.transform(Matrix.Diagonal((3.25, 1.6, 6.0, 1.0)))
        o.data.transform(Matrix.Translation((XOFF[k], 0.0, 2.0)))
        objs[k] = o
    for e in [e for e in bpy.data.objects if e.type == 'EMPTY']:
        bpy.data.objects.remove(e)
    bpy.context.view_layer.update()
    gnd = T.ground_plane(24.0, 14.0, cx=0.0)
    return scene, objs, gnd

def shoot_all(repo, tag, save):
    scene, objs, gnd = build(repo)
    allo = list(objs.values()) + [gnd]
    a_mn, a_mx, all_pts = G.world_bounds(allo)
    G.add_lights((a_mn + a_mx) * 0.5, (a_mx - a_mn).length * 0.5, (1.0, 0.95, 0.88))
    cam, cam_d = T.new_ortho_cam(scene)
    res = {}
    dims = {}
    for k in ORDER:
        mn, mx, _ = G.world_bounds([objs[k]])
        dims[k] = [round(mx.x-mn.x, 3), round(mx.y-mn.y, 3), round(mx.z-mn.z, 3)]
    # 3-up ladder per view (the side-by-side tier proof)
    mn, mx, pts = G.world_bounds(list(objs.values()))
    ctr, rad = (mn+mx)*0.5, (mx-mn).length*0.5
    for v, az in VIEWS.items():
        T.aim_cam(cam, cam_d, pts, ctr, rad, az, 9.0, RX, RY, pad=1.05, clip_pts=all_pts)
        p = os.path.join(save, "%s_ladder_%s.png" % (tag, v)); scene.render.filepath = p
        bpy.ops.render.render(write_still=True); res["ladder_" + v] = p
    # per-tier close-ups
    for k in ORDER:
        mn, mx, pts = G.world_bounds([objs[k]])
        ctr, rad = (mn+mx)*0.5, (mx-mn).length*0.5
        for v, az in (("front", 0.0), ("three_quarter", 38.0), ("back", 180.0), ("side", 90.0)):
            T.aim_cam(cam, cam_d, pts, ctr, rad, az, 9.0, RX, RY, pad=1.12, clip_pts=all_pts)
            p = os.path.join(save, "%s_%s_%s.png" % (tag, k, v)); scene.render.filepath = p
            bpy.ops.render.render(write_still=True); res["%s_%s" % (k, v)] = p
    gnd.hide_render = True
    mn, mx, pts = G.world_bounds(list(objs.values()))
    ctr, rad = (mn+mx)*0.5, (mx-mn).length*0.5
    T.aim_cam(cam, cam_d, pts, ctr, rad, 0.0, 9.0, RX, RY, pad=1.05, clip_pts=all_pts)
    p = os.path.join(save, "%s_nogrnd_front.png" % tag); scene.render.filepath = p
    bpy.ops.render.render(write_still=True); res["nogrnd"] = p
    return res, dims

sig, d1 = shoot_all(R1, "sig", OUT)
base, d0 = shoot_all(R0, "nosig", OUT)
rep1 = json.load(open(os.path.join(R1, "renders", "art", "wall", "_report.json")))
rep0 = json.load(open(os.path.join(R0, "renders", "art", "wall", "_report.json")))
out, ok = {}, True
for k in ORDER:
    px = {}
    for v in ("front", "three_quarter", "back", "side"):
        A, B = load(sig["%s_%s" % (k, v)]), load(base["%s_%s" % (k, v)])
        assert A[..., 3].sum() > 1000, "EMPTY RENDER %s %s" % (k, v)
        px[v] = int((np.abs(A[..., :3]-B[..., :3]).max(axis=2) > 0.04).sum())
        # border: opaque pixels on the outer edge of the frame
    A = load(sig["nogrnd"])
    assert (A[..., 3] > 0.5).sum() > 5000, "NO-GROUND RENDER EMPTY - RED ON EMPTY"
    border = int((A[0, :, 3] > 0.5).sum() + (A[-1, :, 3] > 0.5).sum() + (A[:, 0, 3] > 0.5).sum() + (A[:, -1, 3] > 0.5).sum())
    grow = [round(d1[k][i]-d0[k][i], 3) for i in range(3)]
    nprop = len(rep1["tiers"][k]["parts"]) - len(rep0["tiers"][k]["parts"])
    best = max(px[v] for v in ("front", "three_quarter", "back"))
    good = best >= FLOOR and max(grow[0], grow[1]) <= 0.05 and nprop >= 3 and border == 0 and not rep1["errors"]
    ok = ok and good
    out[k] = {"moved_px": px, "best": best, "footprint_growth": grow, "prop_parts": nprop, "border_opaque_px": border, "ok": good}
print("WALLSIG " + json.dumps({"verdict": "GREEN" if ok else "RED", "engine_errors": rep1["errors"], "tiers": out}))
