# _twin_probe.py - ANSWERS THE TEAM LEAD'S 04:34 QUESTION BY MEASUREMENT.
#
# QUESTION: shape "d"'s t1 top (4.36) and t3 top (11.1431) are identical to shape
# "a"'s to four decimals. Is "d" its own plan that happens to coincide, or did it
# inherit a's envelope? And the question behind it: WILL THE STREET READ AS FOUR
# SHAPES FROM THE STREAM CAMERA?
#
# TWO PARTS, BECAUSE THE SECOND IS A PICTURE QUESTION AND NOT A NUMBER QUESTION:
#  (1) CAUSE. Measure the two SOURCE kit meshes (mk_house_a.glb, mk_house_d.glb)
#      and test whether their roof assemblies are literally the same geometry.
#      If the kit ships a and d with one roof, the t3 identity is the PACK's and
#      upstream of my table; if not, it is mine and I inherited it.
#  (2) READ. Render a and d side by side from the stream camera (az 22, el 17)
#      THROUGH ONE FIXED CAMERA - never aim_camera(), which frames each object to
#      its own bounds and would normalise away the very size difference asked
#      about. That is the "instrument that cannot see" trap: a per-object fit
#      makes two different houses produce near-identical masks BY CONSTRUCTION.
#      Then count the silhouette pixels that DIFFER (XOR) against the pixels
#      either one covers (union) -> IoU. That is the viewer's question.
#
# RED ON EMPTY: a mask with no opaque pixels, or a union of zero, is a FAIL and
# not a 100%-similar pass. A metric over nothing reads green and means nothing.
import bpy, sys, os, json, math, hashlib
import numpy as np

ARGS = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
W5   = r"C:\hd adventure\bellmire-art"
BLD  = os.path.join(W5, "assets", "buildings")
OUT  = os.path.join(W5, "renders", "art", "town", "_twin")
os.makedirs(OUT, exist_ok=True)

def wipe():
    # headless file, our own scene - safe. Never run this in Mr. E's session.
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for col in list(bpy.data.collections):
        bpy.data.collections.remove(col)

def imp(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]

def world_bounds(objs):
    lo = [1e9]*3; hi = [-1e9]*3
    dg = bpy.context.evaluated_depsgraph_get()
    for o in objs:
        if o.type != 'MESH': continue
        oe = o.evaluated_get(dg)
        me = oe.to_mesh()
        for v in me.vertices:
            w = oe.matrix_world @ v.co
            for i in range(3):
                lo[i] = min(lo[i], w[i]); hi[i] = max(hi[i], w[i])
        oe.to_mesh_clear()
    return lo, hi

def mesh_sig(o):
    """Geometry fingerprint in LOCAL space: same signature == same geometry,
    whatever the object is named or where it sits."""
    me = o.data
    if me is None or not hasattr(me, "vertices"): return None
    co = np.empty(len(me.vertices)*3, dtype=np.float64)
    me.vertices.foreach_get("co", co)
    co = np.round(co, 4)
    h = hashlib.sha1(co.tobytes()).hexdigest()[:16]
    return {"verts": len(me.vertices), "polys": len(me.polygons), "sig": h}

# ---------------------------------------------------------- PART 1: CAUSE
cause = {}
for s in ("a", "d"):
    wipe()
    p = os.path.join(BLD, "mk_house_%s.glb" % s)
    objs = imp(p)
    lo, hi = world_bounds(objs)
    per = {}
    for o in objs:
        if o.type != 'MESH': continue
        sg = mesh_sig(o)
        if sg is None: continue
        dg = bpy.context.evaluated_depsgraph_get()
        oe = o.evaluated_get(dg)
        zs = [ (oe.matrix_world @ v.co)[2] for v in oe.to_mesh().vertices ]
        oe.to_mesh_clear()
        sg["z"] = [round(min(zs),4), round(max(zs),4)]
        per[o.name] = sg
    cause[s] = {"glb": os.path.basename(p),
                "lo": [round(v,4) for v in lo], "hi": [round(v,4) for v in hi],
                "dims": [round(hi[i]-lo[i],4) for i in range(3)],
                "objects": per}

# which geometry signatures are SHARED between the two kit houses
sig_a = {v["sig"]: k for k, v in cause["a"]["objects"].items()}
sig_d = {v["sig"]: k for k, v in cause["d"]["objects"].items()}
shared = sorted(set(sig_a) & set(sig_d))
cause["shared_geometry"] = [
    {"sig": s, "in_a": sig_a[s], "in_d": sig_d[s],
     "verts": cause["a"]["objects"][sig_a[s]]["verts"],
     "z_a": cause["a"]["objects"][sig_a[s]]["z"],
     "z_d": cause["d"]["objects"][sig_d[s]]["z"]}
    for s in shared]
cause["n_shared"] = len(shared)
cause["n_obj_a"]  = len(cause["a"]["objects"])
cause["n_obj_d"]  = len(cause["d"]["objects"])

# ---------------------------------------------------------- PART 2: READ
RES = 1024
def setup_scene():
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE'
    sc.render.resolution_x = RES; sc.render.resolution_y = RES
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    return sc

def fixed_camera(centre, radius, az_deg, el_deg):
    """ONE camera for both shapes. centre/radius are the SHARED frame, computed
    over BOTH houses at once, so a bigger house renders bigger. This is the whole
    point - a per-object fit would hide the difference being measured."""
    cam = bpy.data.objects.new("twincam", bpy.data.cameras.new("twincam"))
    bpy.context.scene.collection.objects.link(cam)
    cam.data.lens = 52
    cam.data.sensor_width = 36.0
    hf = math.atan(0.5 * cam.data.sensor_width / cam.data.lens)
    dist = radius / math.tan(hf) * 1.06
    az = math.radians(az_deg); el = math.radians(el_deg)
    cam.location = (centre[0] + dist*math.cos(el)*math.sin(az),
                    centre[1] - dist*math.cos(el)*math.cos(az),
                    centre[2] + dist*math.sin(el))
    cam.rotation_euler = (math.pi/2 - el, 0.0, az)
    cam.data.clip_start = max(0.01, dist - radius*4.0)
    cam.data.clip_end   = dist + radius*8.0
    bpy.context.scene.camera = cam
    return cam

def alpha_mask(png):
    im = bpy.data.images.load(png)
    im.colorspace_settings.name = 'Non-Color'
    px = np.array(im.pixels[:], dtype=np.float32).reshape(-1, 4)
    a = px[:, 3].reshape(im.size[1], im.size[0])
    bpy.data.images.remove(im)
    return a > 0.5

# pre-measure every tier of both shapes so one frame covers them all
tiers = ("t1", "t2", "t3")
geo = {}
for s in ("a", "d"):
    for t in tiers:
        wipe()
        p = os.path.join(BLD, "town_house_%s_%s.glb" % (s, t))
        if not os.path.isfile(p):
            geo[(s, t)] = None; continue
        objs = imp(p)
        lo, hi = world_bounds(objs)
        geo[(s, t)] = (lo, hi)

read = {}
errors = []
for t in tiers:
    ga, gd = geo[("a", t)], geo[("d", t)]
    if ga is None or gd is None:
        errors.append("missing glb for tier %s" % t); continue
    # SHARED frame over both, centred on the ground footprint centre so the
    # ground plane is the common datum a viewer actually shares between houses.
    lo = [min(ga[0][i], gd[0][i]) for i in range(3)]
    hi = [max(ga[1][i], gd[1][i]) for i in range(3)]
    centre = [(lo[0]+hi[0])/2.0, (lo[1]+hi[1])/2.0, (lo[2]+hi[2])/2.0]
    radius = 0.5 * math.sqrt(sum((hi[i]-lo[i])**2 for i in range(3)))
    masks = {}
    for s in ("a", "d"):
        wipe()
        imp(os.path.join(BLD, "town_house_%s_%s.glb" % (s, t)))
        setup_scene()
        fixed_camera(centre, radius, 22, 17)
        png = os.path.join(OUT, "fixedcam_%s_%s.png" % (s, t))
        bpy.context.scene.render.filepath = png
        bpy.ops.render.render(write_still=True)
        m = alpha_mask(png)
        masks[s] = m
        n = int(m.sum())
        if n == 0:
            errors.append("BLANK: %s %s rendered zero opaque pixels" % (s, t))
        # border check - a clipped silhouette is not a blank one
        b = int(m[0,:].sum() + m[-1,:].sum() + m[:,0].sum() + m[:,-1].sum())
        masks[s+"_n"] = n; masks[s+"_border"] = b
    ma, md = masks["a"], masks["d"]
    inter = int(np.logical_and(ma, md).sum())
    union = int(np.logical_or(ma, md).sum())
    xor   = union - inter
    if union == 0:
        errors.append("RED ON EMPTY: tier %s union is zero - metric means nothing" % t)
        read[t] = {"union": 0, "verdict": "EMPTY"}
        continue
    # per-column height profile: the silhouette's skyline, which is what a
    # viewer scanning a street actually compares
    def skyline(m):
        rows = np.arange(m.shape[0])[:, None]
        hit = np.where(m.any(axis=0), (m * rows).max(axis=0), -1)
        return hit
    sa, sd = skyline(ma), skyline(md)
    both = (sa >= 0) & (sd >= 0)
    sky_dev = float(np.abs(sa[both] - sd[both]).mean()) if both.sum() else -1.0
    read[t] = {
        "a_px": masks["a_n"], "d_px": masks["d_n"],
        "a_border": masks["a_border"], "d_border": masks["d_border"],
        "intersection": inter, "union": union, "xor": xor,
        "iou": round(inter/union, 4),
        "xor_frac": round(xor/union, 4),
        "px_ratio_d_over_a": round(masks["d_n"]/masks["a_n"], 4) if masks["a_n"] else None,
        "skyline_mean_dev_px": round(sky_dev, 2),
        "cols_shared": int(both.sum()),
    }

out = {"question": "did shape d inherit shape a's envelope, and does the street "
                   "read as four shapes from the stream camera (az22/el17)",
       "camera": {"az": 22, "el": 17, "lens": 52, "res": RES,
                  "fit": "ONE FIXED CAMERA over the union frame of both shapes - "
                         "NOT aim_camera(), which fits per object and would "
                         "normalise away the size difference under test"},
       "cause": cause, "read": read, "errors": errors}
with open(os.path.join(OUT, "_twin_report.json"), "w") as f:
    json.dump(out, f, indent=1)
print("TWIN_PROBE_DONE", json.dumps({"errors": errors,
      "iou": {k: v.get("iou") for k, v in read.items()},
      "n_shared": cause["n_shared"]}))
