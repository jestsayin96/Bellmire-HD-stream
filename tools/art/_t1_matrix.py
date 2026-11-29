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


# ------------------------------------------------- t1 PAIRWISE MATRIX + SHEET
# 0.7684 on its own is not an answer. The question is where the gable candidate
# sits among the pairs THIS HOUSE HAS ALREADY ACCEPTED on the street - a, b and
# c shipped as four distinct shapes and nobody called them twins. So measure
# every t1 pair through the one fixed camera and read the candidate against
# that distribution, not against a threshold I would be inventing now.
SCRATCH = os.path.join(W5,"renders","art","town","_twin","_scratchrepo","assets","buildings")
SUBJ = {"a":os.path.join(BLD,"town_house_a_t1.glb"),
        "b":os.path.join(BLD,"town_house_b_t1.glb"),
        "c":os.path.join(BLD,"town_house_c_t1.glb"),
        "d":os.path.join(BLD,"town_house_d_t1.glb"),
        "d_gable":os.path.join(SCRATCH,"town_house_d_t1.glb")}
RES=1024
def setup_scene():
    sc=bpy.context.scene; sc.render.engine='BLENDER_EEVEE'
    sc.render.resolution_x=RES; sc.render.resolution_y=RES
    sc.render.resolution_percentage=100; sc.render.film_transparent=True
    sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
def fixed_camera(centre,radius,az_deg,el_deg):
    cam=bpy.data.objects.new("tc",bpy.data.cameras.new("tc"))
    bpy.context.scene.collection.objects.link(cam)
    cam.data.lens=52; cam.data.sensor_width=36.0
    hf=math.atan(0.5*cam.data.sensor_width/cam.data.lens); dist=radius/math.tan(hf)*1.06
    az=math.radians(az_deg); el=math.radians(el_deg)
    cam.location=(centre[0]+dist*math.cos(el)*math.sin(az),
                  centre[1]-dist*math.cos(el)*math.cos(az),centre[2]+dist*math.sin(el))
    cam.rotation_euler=(math.pi/2-el,0.0,az)
    cam.data.clip_start=max(0.01,dist-radius*4.0); cam.data.clip_end=dist+radius*8.0
    bpy.context.scene.camera=cam
def rgba(png):
    im=bpy.data.images.load(png); im.colorspace_settings.name='Non-Color'
    a=np.array(im.pixels[:],dtype=np.float32).reshape(im.size[1],im.size[0],4)
    bpy.data.images.remove(im); return a

errors=[]; bounds={}
for k,p in SUBJ.items():
    if not os.path.isfile(p): errors.append("missing "+k); continue
    wipe(); bounds[k]=world_bounds(imp(p))
lo=[min(b[0][i] for b in bounds.values()) for i in range(3)]
hi=[max(b[1][i] for b in bounds.values()) for i in range(3)]
centre=[(lo[i]+hi[i])/2.0 for i in range(3)]
radius=0.5*math.sqrt(sum((hi[i]-lo[i])**2 for i in range(3)))
imgs={}; masks={}
for k,p in SUBJ.items():
    wipe(); imp(p); setup_scene(); fixed_camera(centre,radius,22,17)
    png=os.path.join(OUT,"mat_%s.png"%k)
    bpy.context.scene.render.filepath=png; bpy.ops.render.render(write_still=True)
    A=rgba(png); imgs[k]=A; m=A[...,3]>0.5; masks[k]=m
    if int(m.sum())==0: errors.append("BLANK %s"%k)
    if int(m[0,:].sum()+m[-1,:].sum()+m[:,0].sum()+m[:,-1].sum())>0: errors.append("CLIPPED %s"%k)
def skyline(m):
    rows=np.arange(m.shape[0])[:,None]
    return np.where(m.any(axis=0),(m*rows).max(axis=0),-1)
keys=list(SUBJ.keys()); pairs={}
for i in range(len(keys)):
    for j in range(i+1,len(keys)):
        k1,k2=keys[i],keys[j]; m1,m2=masks[k1],masks[k2]
        inter=int(np.logical_and(m1,m2).sum()); union=int(np.logical_or(m1,m2).sum())
        if union==0: errors.append("RED ON EMPTY %s|%s"%(k1,k2)); continue
        s1,s2=skyline(m1),skyline(m2); both=(s1>=0)&(s2>=0)
        pairs["%s|%s"%(k1,k2)]={"iou":round(inter/union,4),
            "skyline_dev_px":round(float(np.abs(s1[both]-s2[both]).mean()),2) if both.sum() else -1.0}
# sheet: a | d shipped | d gable, with the two XOR maps under them
def flat(img):
    return np.clip(img[...,:3]*img[...,3:4]+(1.0-img[...,3:4])*0.92,0,1)
def xor(m1,m2):
    X=np.zeros((RES,RES,3),dtype=np.float32); sh=m1&m2
    X[...,0]=np.where(m1&~m2,1.0,0.0); X[...,1]=np.where(m2&~m1,1.0,0.0)
    for c in range(3): X[...,c]=np.where(sh,0.18,X[...,c])
    return np.clip(X+(~(m1|m2))[...,None]*0.92,0,1)
blank=np.full((RES,RES,3),0.92,dtype=np.float32)
row1=np.concatenate([flat(imgs["a"]),flat(imgs["d"]),flat(imgs["d_gable"])],axis=1)
row2=np.concatenate([blank,xor(masks["a"],masks["d"]),xor(masks["a"],masks["d_gable"])],axis=1)
sheet=np.concatenate([row2,row1],axis=0)   # written bottom-up: row1 lands on top
h,w,_=sheet.shape
img=bpy.data.images.new("gs",width=w,height=h,alpha=False)
img.colorspace_settings.name='Non-Color'
img.pixels=np.concatenate([sheet,np.ones((h,w,1),dtype=np.float32)],axis=2).ravel().tolist()
img.filepath_raw=os.path.join(OUT,"gable_sheet.png"); img.file_format='PNG'; img.save()
out={"pairs":pairs,"errors":errors}
with open(os.path.join(OUT,"_matrix_report.json"),"w") as f: json.dump(out,f,indent=1)
print("MATRIX_DONE", json.dumps(out))
