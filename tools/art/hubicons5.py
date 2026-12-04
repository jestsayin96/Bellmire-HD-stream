"""hubicons5.py - the RALLY (System 23, community boss raid): called / in the fight / won / lost. Wear tracks state:
a whole banner and a horn on the ground, a torn banner and gashed shield, a cairn and a chest, a snapped pole in the mud.
Framework of hubicons4.py. Run:
  blender -b -noaudio -P hubicons5.py -- <repo> <icons|views> [key,key]
"""
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector
argv = sys.argv[sys.argv.index("--")+1:]
REPO = argv[0]; MODE = argv[1] if len(argv) > 1 else "icons"
ONLY = argv[2].split(",") if len(argv) > 2 else None
RECS = [dict(group="places", key=k, name=n, rarity=r) for k, n, r in [
 ("rally_called","Rally called","uncommon"),("rally_fighting","Rally in the fight","common"),
 ("rally_won","Rally won","rare"),("rally_lost","Rally lost","common")]]
OUT_R = os.path.join(REPO, "renders", "art", "hub5_icons")
def outdirs(group): return [os.path.join(REPO, "assets", "icons", "places"), os.path.join(REPO, "web", "icons", "places")]
os.makedirs(OUT_R, exist_ok=True)
OBJ = []
def mat(col, metal=0.0, rough=0.6, emit=None, es=0.0):
    m = bpy.data.materials.new("m"); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (col[0], col[1], col[2], 1)
    b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = (emit[0], emit[1], emit[2], 1); b.inputs["Emission Strength"].default_value = es
    return m
def P(kind, loc=(0,0,0), sc=(1,1,1), rot=(0,0,0), col=(.5,.5,.5), metal=0, rough=.6, emit=None, es=0, r2=0.0, minor=.1, verts=24):
    if kind == "cube": bpy.ops.mesh.primitive_cube_add(size=1)
    elif kind == "cyl": bpy.ops.mesh.primitive_cylinder_add(radius=.5, depth=1, vertices=verts)
    elif kind == "cone": bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=.5, radius2=r2, depth=1)
    elif kind == "sph": bpy.ops.mesh.primitive_uv_sphere_add(radius=.5, segments=24, ring_count=14)
    elif kind == "ico": bpy.ops.mesh.primitive_ico_sphere_add(radius=.5, subdivisions=2)
    elif kind == "tor": bpy.ops.mesh.primitive_torus_add(major_radius=.5, minor_radius=minor, major_segments=40, minor_segments=12)
    o = bpy.context.object
    o.scale = sc if hasattr(sc, "__len__") else (sc, sc, sc)
    o.location = loc; o.rotation_euler = [math.radians(a) for a in rot]
    if kind in ("sph", "tor"): bpy.ops.object.shade_smooth()
    o.data.materials.append(mat(col, metal, rough, emit, es))
    OBJ.append(o); return o
def T(major, minor, loc=(0,0,0), rot=(0,0,0), **kw):
    return P("tor", loc=loc, sc=(2*major,)*3, rot=rot, minor=minor/(2*major), **kw)
def yaw(objs, deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    for o in objs:
        x, y, z = o.location; o.location = (x*c - y*s, x*s + y*c, z); o.rotation_euler.z += math.radians(deg)


WOOD=(.32,.2,.1); OAK=(.45,.3,.16); STRAW=(.78,.65,.3); IRON=(.22,.23,.26); BRONZE=dict(col=(.72,.45,.14), metal=.85, rough=.32)
def chest(x=0,y=0,z=0,col=OAK,lock=True,band=True):
    P("cube",(x,y,z+.14),(.5,.3,.28),col=col,rough=.85)
    P("cyl",(x,y,z+.28),(.3,.3,.5),(0,90,0),col=col,rough=.85)
    if band:
        for dx in (-.17,.17): P("cube",(x+dx,y,z+.2),(.04,.32,.4),col=IRON,metal=.6,rough=.5)
    if lock: P("cube",(x,y-.16,z+.27),(.07,.02,.09),col=(.8,.62,.2),metal=.8,rough=.35)
LEATHER=(.42,.27,.14); CLOTH=(.62,.55,.42); STEEL=dict(col=(.66,.68,.72), metal=.8, rough=.35); GOLD=dict(col=(.95,.74,.2), metal=.85, rough=.3)
def coin(x,y,z=.03,n=1):
    for i in range(n): P("cyl",(x,y,z+.05*i),(.16,.16,.05),**GOLD)
DK=(.30,.18,.09); ROPE=(.82,.72,.46)
def sack(k=1.0, open_=False, col=DK, z0=0):
    # a SACK, not a gourd: a tapered body wide at the foot, a shoulder, a gathered neck with a flared frill, a seam and a patch
    if not open_:
        P("cone",(0,0,z0+.34*k),(.95*k,.85*k,.7*k),col=col,rough=.97,r2=.3)
        P("sph",(0,0,z0+.66*k),(.62*k,.56*k,.36*k),col=col,rough=.97)
        P("cyl",(0,0,z0+.82*k),(.22*k,.2*k,.14*k),col=col,rough=.97)
        P("cone",(0,0,z0+.97*k),(.46*k,.42*k,.2*k),(180,0,0),col=col,rough=.97,r2=.12)
        T(.12*k,.03*k,(0,0,z0+.86*k),col=ROPE,rough=.95)
        P("cube",(.09*k,-.1*k,z0+.74*k),(.04*k,.04*k,.26*k),(0,10,-20),col=ROPE,rough=.95)
        P("cube",(-.05*k,-.12*k,z0+.7*k),(.04*k,.04*k,.3*k),(0,-8,15),col=ROPE,rough=.95)
    else:
        P("cone",(0,0,z0+.22*k),(1.0*k,.9*k,.44*k),col=col,rough=.97,r2=.42)
        T(.4*k,.07*k,(0,0,z0+.46*k),col=col,rough=.97)
        P("cyl",(0,0,z0+.4*k),(.66*k,.6*k,.04*k),col=(.04,.03,.02),rough=.95)
    P("cube",(0,-.4*k,z0+.3*k),(.02*k,.02*k,.5*k),col=(.12,.08,.04),rough=.9)
    P("cube",(.18*k,-.38*k,z0+.34*k),(.28*k,.02*k,.22*k),(0,0,10),col=(.5,.34,.18),rough=.95)

PARCH=(.9,.85,.7); INK=(.1,.07,.05); RED=(.55,.1,.08); GREYW=(.42,.39,.35)
def post(col=(.4,.28,.16), lean=0):
    P("cube",(0,0,.62),(.14,.14,1.24),(0,lean,0),col=col,rough=.95)
    P("cube",(0,0,1.26),(.2,.2,.06),col=col,rough=.95)
def nail(x,y,z): P("cube",(x,y,z),(.035,.035,.035),col=IRON,metal=.6,rough=.5)
def wanted(z=.85, col=PARCH, rot=3, slash=False):
    P("cube",(0,-.09,z),(.62,.02,.78),(0,rot,0),col=col,rough=.98)
    P("sph",(0,-.105,z+.12),(.2,.02,.22),col=INK,rough=.9)
    P("cube",(0,-.105,z-.08),(.32,.02,.14),col=INK,rough=.9)
    for dz in (-.24,-.3,-.36): P("cube",(0,-.105,z+dz),(.36,.01,.025),(0,rot,0),col=INK,rough=.9)
    P("sph",(0,-.11,z+.32),(.07,.03,.07),col=RED,rough=.5)
    for sx in (-1,1): nail(sx*.28,-.105,z+.34)
    if slash: P("cube",(0,-.12,z),(.86,.025,.07),(0,38,0),col=RED,rough=.8)

CRIM=(.58,.1,.1); STONE=(.45,.43,.4)
def pole_at(x,y=0,h=1.5,col=WOOD):
    P("cyl",(x,y,h/2),(.07,.07,h),col=col,rough=.9); P("sph",(x,y,h+.03),(.1,.1,.1),**GOLD)
def flag(x,z,w=.7,h=.5,col=CRIM,torn=False):
    P("cube",(x+w/2+.04,0,z),(w,.02,h),col=col,rough=.95)
    P("cube",(x+w/2+.04,0,z+h/2-.02),(w,.03,.05),**GOLD)
    P("sph",(x+w/2+.04,-.015,z),(.2,.02,.2),col=(.9,.85,.7),rough=.9)
    if torn:
        P("cube",(x+.2,0,z-h/2-.14),(.12,.02,.28),(0,0,8),col=col,rough=.95)
        P("cube",(x+w-.08,0,z-h/2-.06),(.14,.02,.12),(0,0,-12),col=col,rough=.95)
def shield(x,y,z,rot=(90,0,0),k=1.0,gash=False,col=OAK):
    P("cyl",(x,y,z),(.8*k,.8*k,.07),rot,col=col,rough=.9)
    P("sph",(x,y-.04*k,z),(.2*k,.1,.2*k),col=IRON,metal=.6,rough=.5)
    T(.4*k,.03,(x,y,z),rot,col=IRON,metal=.6,rough=.5)
    if gash:
        for dx in (-.12,0,.12): P("cube",(x+dx*k,y-.05,z),(.04,.03,.6*k),(0,25,0),col=(.1,.07,.05),rough=.9)
def spear(x,y,tilt,h=1.1):
    s,c=math.sin(math.radians(tilt)),math.cos(math.radians(tilt))
    P("cyl",(x+.5*h*s,y,.5*h*c),(.05,.05,h),(0,tilt,0),col=WOOD,rough=.9)
    P("cone",(x+(h+.1)*s,y,(h+.1)*c),(.1,.05,.2),(0,tilt,0),col=STEEL["col"],metal=.8,rough=.35,r2=0)
def horn(x,y,z,yawd=0):
    P("cone",(x,y,z),(.3,.3,.8),(0,90,yawd),col=BRONZE["col"],metal=.85,rough=.32,r2=.1)
    P("cyl",(x-.42,y,z),(.1,.1,.08),(0,90,yawd),col=IRON,metal=.5,rough=.5)
def rally_called():
    pole_at(-.35,0,1.5); flag(-.35,1.15)
    shield(.25,-.35,.4,(70,0,10)); shield(.62,-.1,.38,(70,0,-20)); shield(-.1,-.55,.3,(80,0,0),k=.8)
    horn(.1,-.85,.12,-15)
    for x in (.55,.7): P("cyl",(x,.4,.5),(.05,.05,1.0),(0,8,0),col=WOOD,rough=.9)
def rally_fighting():
    pole_at(-.3,0,1.25); flag(-.3,.95,w=.55,h=.42,torn=True)
    shield(.15,-.35,.4,(75,0,0),gash=True,col=(.36,.24,.12))
    spear(.55,-.2,-10,1.0); spear(.75,-.05,12,1.1); spear(-.65,-.3,-14,.9)
    for (x,y,r) in [(0,-.7,20),(.5,-.6,-30),(-.5,-.65,60)]:
        P("cyl",(x,y,.015),(.3,.2,.03),(0,0,r),col=(.06,.05,.04),rough=.98)
def rally_won():
    P("cone",(0,.15,.28),(1.1,.9,.56),col=STONE,rough=.95,r2=.28)
    P("ico",(.3,.05,.16),(.3,.26,.24),col=STONE,rough=.95); P("ico",(-.32,.1,.14),(.3,.26,.22),col=GREYW,rough=.95)
    pole_at(0,.15,1.6); flag(0,1.25,w=.75,h=.52)
    chest(.2,-.6,0,OAK); P("cyl",(.2,-.6,.4),(.34,.3,.06),col=(.95,.74,.2),metal=.85,rough=.3)
    coin(.55,-.55,.03,3); coin(-.1,-.7,.03,2); coin(.7,-.7,.03,1)
def rally_lost():
    # the pole SNAPPED: a stump with a splintered top, the top half fallen, the banner dragged down and trodden into the mud
    P("cyl",(0,.2,.4),(.1,.1,.8),col=WOOD,rough=.9)
    P("cone",(0,.2,.84),(.12,.12,.12),col=(.6,.45,.25),rough=.95,r2=0)
    P("cyl",(.55,-.1,.32),(.08,.08,1.1),(0,62,12),col=WOOD,rough=.9)
    P("cube",(.3,-.15,.5),(.62,.02,.5),(0,52,12),col=(.34,.07,.07),rough=.97)
    P("cube",(.12,-.16,.74),(.4,.025,.05),(0,52,12),col=(.62,.5,.15),rough=.9)
    P("cube",(.62,-.55,.025),(.7,.5,.03),(0,0,-15),col=(.3,.06,.06),rough=.98)
    P("cube",(.2,-.62,.12),(.5,.06,.05),(0,0,-30),col=(.1,.07,.05),rough=.95)
    shield(-.55,-.35,.32,(75,0,-20),k=.9,gash=True,col=(.3,.2,.1))
    P("cube",(-.35,-.55,.05),(.45,.05,.05),(0,0,35),col=(.34,.23,.12),rough=.9)
    spear(-.7,.15,-25,.75)
    for (x,y,r) in [(.3,-.5,30),(-.1,-.3,-40),(.7,-.3,10),(0,-.7,60)]:
        P("cyl",(x,y,.012),(.26,.17,.02),(0,0,r),col=(.1,.07,.04),rough=.98)
BUILD = dict(rally_called=rally_called,rally_fighting=rally_fighting,rally_won=rally_won,rally_lost=rally_lost)
RIM = {"common": (.3,.3,.32), "uncommon": (.62,.38,.18), "rare": (.78,.8,.84), "very rare": (.95,.72,.2), "legendary": (.95,.72,.2)}
EARTH = {"places": (.2,.17,.13)}
GROW = {}
PLINTH = []
def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True); OBJ.clear(); PLINTH.clear()
def setup(res):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = res; sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w"); w.use_nodes = True
    bg = w.node_tree.nodes["Background"]; bg.inputs[0].default_value = (.75,.78,.85,1); bg.inputs[1].default_value = .9
    sc.world = w
    for i, (rot, e) in enumerate([((50,0,35),3.0),((60,0,-120),1.4),((40,0,160),1.0)]):
        l = bpy.data.lights.new("s%d" % i, "SUN"); l.energy = e
        o = bpy.data.objects.new("s%d" % i, l); sc.collection.objects.link(o)
        o.rotation_euler = [math.radians(a) for a in rot]
    return sc
def build(rec):
    clear(); sc = setup(256)
    BUILD[rec["key"]]()
    f = GROW.get(rec["key"], 1.0)
    for o in OBJ:
        o.location = o.location * f; o.scale = o.scale * f
    n_item = len(OBJ)
    rim = RIM[rec["rarity"]]
    p = P("cyl", (0,0,-.03), (1.5,1.5,.06), col=EARTH[rec["group"]], rough=.95); PLINTH.append(p)
    t = T(.75, .035, (0,0,0), col=rim, metal=.8, rough=.35); PLINTH.append(t)
    if rec["rarity"] == "legendary":
        t2 = T(.82, .02, (0,0,.0), col=(1,.8,.3), emit=(1,.75,.2), es=3); PLINTH.append(t2)
    return sc
def fit_cam(sc, az, el=26):
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in OBJ for c in o.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    ctr = (mn + mx) / 2
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a)*math.cos(e), -math.cos(a)*math.cos(e), math.sin(e)))
    fwd = -d; right = fwd.cross(Vector((0,0,1))).normalized(); up = right.cross(fwd).normalized()
    ws = [(p-ctr).dot(right) for p in pts]; hs = [(p-ctr).dot(up) for p in pts]
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = 2*max(max(map(abs, ws)), max(map(abs, hs)))*1.12
    cam.clip_start = .1; cam.clip_end = 60
    co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co)
    co.location = ctr + d*12; co.rotation_euler = fwd.to_track_quat("-Z", "Y").to_euler()
    sc.camera = co
def pix(path):
    im = bpy.data.images.load(path); a = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4); bpy.data.images.remove(im); return a
def check(a, name, lo=.04):
    opaque = float((a[...,3] > .5).mean())
    border = float(np.concatenate([a[0,:,3], a[-1,:,3], a[:,0,3], a[:,-1,3]]).max())
    assert opaque > lo, "%s: BLANK opaque=%.3f" % (name, opaque)
    assert border < .02, "%s: CLIPPED at border %.3f" % (name, border)
    return opaque
def save(a, path):
    h, w = a.shape[:2]; im = bpy.data.images.new("o", w, h, alpha=True); im.pixels = a.ravel().tolist(); im.filepath_raw = path; im.file_format = "PNG"; im.save(); bpy.data.images.remove(im)
def down(a, n):
    f = a.shape[0] // n; p = a[:n*f,:n*f].reshape(n,f,n,f,4)
    rgb = (p[...,:3]*p[...,3:4]).sum((1,3)); al = p[...,3].sum((1,3)); out = np.zeros((n,n,4), np.float32)
    nz = al > 0; out[...,:3][nz] = rgb[nz]/al[nz][:,None]; out[...,3] = al/(f*f); return out
def on_grey(a):
    s = a[...,:3]*a[...,3:4] + .5*(1-a[...,3:4]); return np.concatenate([s, np.ones(s.shape[:2]+(1,), np.float32)], -1)
def subject_frac(sc, path):
    for o in PLINTH: o.hide_render = True
    sc.render.resolution_x = sc.render.resolution_y = 128
    sc.render.filepath = path; bpy.ops.render.render(write_still=True)
    a = pix(path); return float((a[...,3] > .5).mean()), a

REPORT_PATH = os.path.join(OUT_R, "_report.json")
if MODE == "icons":
    report = {}; imgs = []; FAIL = []
    for rec in RECS:
        if ONLY and rec["key"] not in ONLY: continue
        sc = build(rec); fit_cam(sc, 35)
        p = os.path.join(OUT_R, rec["key"] + "_256.png"); sc.render.filepath = p; bpy.ops.render.render(write_still=True)
        a = pix(p); op = check(a, rec["key"]); d = down(a, 128); check(d, rec["key"] + "_128")
        ys, xs = np.where(a[...,3] > .5); span = max(ys.max()-ys.min(), xs.max()-xs.min()) / a.shape[0]
        assert span > .6, "%s: TOO SMALL in frame span=%.2f" % (rec["key"], span)
        sf, sa = subject_frac(sc, os.path.join(OUT_R, "_subj_" + rec["key"] + ".png"))
        if sf <= .05: FAIL.append("%s: SUBJECT BLANK/TINY subject_frac=%.3f (the plinth alone passes the blank check)" % (rec["key"], sf))
        for od in outdirs(rec["group"]):
            os.makedirs(od, exist_ok=True); save(d, os.path.join(od, rec["key"] + ".png"))
        report[rec["key"]] = dict(name=rec["name"], group=rec["group"], rarity=rec["rarity"], opaque=round(op,3), span=round(span,3), subject_frac=round(sf,3))
        imgs.append(on_grey(d)); os.remove(os.path.join(OUT_R, "_subj_" + rec["key"] + ".png"))
    old = json.load(open(REPORT_PATH)) if (ONLY and os.path.exists(REPORT_PATH)) else {}
    old.update(report); json.dump(old, open(REPORT_PATH, "w"), indent=1)
    if not ONLY:
        cols = 6; rows = []
        while len(imgs) % cols: imgs.append(np.full((128,128,4), 1.0, np.float32))
        for r in reversed(range(len(imgs)//cols)): rows.append(np.concatenate(imgs[r*cols:(r+1)*cols], axis=1))
        save(np.concatenate(rows, axis=0), os.path.join(OUT_R, "_contact_sheet.png"))
    assert not FAIL, "GATE: " + " | ".join(FAIL)
    print("HUB5_DONE icons", len(report))
else:
    rep = json.load(open(REPORT_PATH))
    keys = ONLY or [k for k, v in sorted(rep.items(), key=lambda kv: kv[1]["subject_frac"])[:4]]
    rows = []
    for kk in keys:
        rec = next(r for r in RECS if r["key"] == kk); cells = []
        for az in (0, 90, 180):
            sc = build(rec); fit_cam(sc, az, 18)
            p = os.path.join(OUT_R, "_v_%s_%d.png" % (kk, az)); sc.render.filepath = p; bpy.ops.render.render(write_still=True)
            a = pix(p); check(a, "%s@%d" % (kk, az)); cells.append(on_grey(a))
        rows.append(np.concatenate(cells, axis=1))
    save(np.concatenate(rows, axis=0), os.path.join(OUT_R, "_views_front_side_back.png"))
    print("HUB5_DONE views", keys)
