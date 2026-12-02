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


# ---------------------------------------------------------- GABLE VARIANT TEST
# Does turning d's hut gable-end to the road actually break the twinning, or
# does it only move the number? SAME fixed-camera harness, same az22/el17, same
# RED ON EMPTY. Three subjects now: a's shipped t1, d's shipped t1, and d's
# gable-front candidate. If the candidate's IoU against a is not far below the
# shipped 0.9281, the fix has failed and I say so.
SCRATCH = os.path.join(W5, "renders", "art", "town", "_twin", "_scratchrepo",
                       "assets", "buildings")
SUBJ = {
 "a_t1":       os.path.join(BLD, "town_house_a_t1.glb"),
 "d_t1_ship":  os.path.join(BLD, "town_house_d_t1.glb"),
 "d_t1_gable": os.path.join(SCRATCH, "town_house_d_t1.glb"),
}
RES = 1024
def setup_scene():
    sc = bpy.context.scene
    sc.render.engine='BLENDER_EEVEE'
    sc.render.resolution_x=RES; sc.render.resolution_y=RES
    sc.render.resolution_percentage=100; sc.render.film_transparent=True
    sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
def fixed_camera(centre, radius, az_deg, el_deg):
    cam=bpy.data.objects.new("twincam", bpy.data.cameras.new("twincam"))
    bpy.context.scene.collection.objects.link(cam)
    cam.data.lens=52; cam.data.sensor_width=36.0
    hf=math.atan(0.5*cam.data.sensor_width/cam.data.lens)
    dist=radius/math.tan(hf)*1.06
    az=math.radians(az_deg); el=math.radians(el_deg)
    cam.location=(centre[0]+dist*math.cos(el)*math.sin(az),
                  centre[1]-dist*math.cos(el)*math.cos(az),
                  centre[2]+dist*math.sin(el))
    cam.rotation_euler=(math.pi/2-el,0.0,az)
    cam.data.clip_start=max(0.01,dist-radius*4.0); cam.data.clip_end=dist+radius*8.0
    bpy.context.scene.camera=cam
def alpha_mask(png):
    im=bpy.data.images.load(png); im.colorspace_settings.name='Non-Color'
    px=np.array(im.pixels[:],dtype=np.float32).reshape(-1,4)
    a=px[:,3].reshape(im.size[1],im.size[0]); bpy.data.images.remove(im)
    return a>0.5

errors=[]; bounds={}
for k,p in SUBJ.items():
    if not os.path.isfile(p): errors.append("missing "+p); continue
    wipe(); objs=imp(p); bounds[k]=world_bounds(objs)
lo=[min(b[0][i] for b in bounds.values()) for i in range(3)]
hi=[max(b[1][i] for b in bounds.values()) for i in range(3)]
centre=[(lo[i]+hi[i])/2.0 for i in range(3)]
radius=0.5*math.sqrt(sum((hi[i]-lo[i])**2 for i in range(3)))
masks={}
for k,p in SUBJ.items():
    wipe(); imp(p); setup_scene(); fixed_camera(centre,radius,22,17)
    png=os.path.join(OUT,"gable_%s.png"%k)
    bpy.context.scene.render.filepath=png; bpy.ops.render.render(write_still=True)
    m=alpha_mask(png); masks[k]=m
    n=int(m.sum()); b=int(m[0,:].sum()+m[-1,:].sum()+m[:,0].sum()+m[:,-1].sum())
    if n==0: errors.append("BLANK: %s"%k)
    if b>0: errors.append("CLIPPED: %s border=%d"%(k,b))
def skyline(m):
    rows=np.arange(m.shape[0])[:,None]
    return np.where(m.any(axis=0),(m*rows).max(axis=0),-1)
def cmp(k1,k2):
    m1,m2=masks[k1],masks[k2]
    inter=int(np.logical_and(m1,m2).sum()); union=int(np.logical_or(m1,m2).sum())
    if union==0:
        errors.append("RED ON EMPTY: %s vs %s"%(k1,k2)); return {"verdict":"EMPTY"}
    s1,s2=skyline(m1),skyline(m2); both=(s1>=0)&(s2>=0)
    return {"iou":round(inter/union,4),"xor_frac":round((union-inter)/union,4),
            "px_1":int(m1.sum()),"px_2":int(m2.sum()),
            "skyline_mean_dev_px":round(float(np.abs(s1[both]-s2[both]).mean()),2) if both.sum() else -1.0,
            "cols_shared":int(both.sum())}
out={"camera":{"az":22,"el":17,"lens":52,"res":RES,"fit":"ONE FIXED CAMERA over all three"},
     "a_vs_d_shipped":cmp("a_t1","d_t1_ship"),
     "a_vs_d_gable":  cmp("a_t1","d_t1_gable"),
     "d_ship_vs_gable":cmp("d_t1_ship","d_t1_gable"),
     "errors":errors}
with open(os.path.join(OUT,"_gable_report.json"),"w") as f: json.dump(out,f,indent=1)
print("GABLE_TEST_DONE", json.dumps(out))
