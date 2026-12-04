"""onrampicons.py - the ONRAMP / DEATH / DAILY things a viewer is about to pay for and had no face: DROPPED BAG (fresh vs open
to anyone - wear tracks the 1-hour window), STARTER KIT + PURSE (System 14), DAILY CHECK-IN streak t1-t3 (System 22: one notch,
a tied week, a sealed ledger) and the ERRAND BOARD (System 15). Framework of placeicons.py. Run:
  blender -b -noaudio -P onrampicons.py -- <repo> <icons|views> [key,key]
"""
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector
argv = sys.argv[sys.argv.index("--")+1:]
REPO = argv[0]; MODE = argv[1] if len(argv) > 1 else "icons"
ONLY = argv[2].split(",") if len(argv) > 2 else None
RECS = [dict(group="places", key=k, name=n, rarity=r) for k, n, r in [
 ("dropbag_fresh","Dropped Bag (yours)","uncommon"),("dropbag_open","Dropped Bag (open to all)","common"),
 ("starter_kit","Starter Kit","common"),("starter_purse","Starter Purse","common"),
 ("checkin_t1","Check-in, day 1","common"),("checkin_t2","Check-in, a week","uncommon"),("checkin_t3","Check-in, a season","rare"),
 ("errand_board","Errand Board","common")]]
OUT_R = os.path.join(REPO, "renders", "art", "onramp_icons")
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
def dropbag_fresh():
    # tied shut, upright, the rope tight and new: the one-hour owner window
    sack(1.0,False)
def dropbag_open():
    # the same sack gone slack, mouth gaping, a hilt and a few coins spilled, the rope loose on the ground - finders keepers
    sack(1.0,True,col=(.26,.16,.08))
    P("cube",(.12,.0,.62),(.05,.05,.42),(0,12,0),col=(.3,.2,.12),rough=.9)
    P("cube",(.22,.0,.78),(.22,.05,.05),(0,12,0),**STEEL)
    P("cube",(-.14,.04,.58),(.12,.06,.3),(0,-8,10),col=CLOTH,rough=.98)
    for (x,y) in [(.6,-.4),(.78,-.2),(.62,-.62),(.4,-.7)]: P("cyl",(x,y,.025),(.16,.16,.03),**GOLD)
    P("cube",(-.6,-.4,.015),(.6,.03,.03),(0,0,-25),col=ROPE,rough=.95)
    P("cube",(-.5,-.58,.01),(.35,.12,.02),(0,0,20),col=CLOTH,rough=.98)
def starter_kit():
    # a plank with what a new hero is given: a plain short sword, a folded tunic, a small purse
    P("cube",(0,0,.03),(1.5,1.0,.06),col=(.42,.3,.18),rough=.95)
    P("cube",(-.2,-.1,.1),(.7,.5,.12),(0,0,6),col=CLOTH,rough=.98)
    P("cube",(-.2,-.1,.17),(.7,.06,.03),col=(.5,.43,.3),rough=.98)
    P("cube",(.18,.2,.09),(.9,.09,.03),(0,0,28),**STEEL)
    P("cube",(-.1,.02,.09),(.06,.28,.04),(0,0,28),col=IRON,metal=.5,rough=.5)
    P("cyl",(-.2,.0,.09),(.07,.07,.2),(0,90,28),col=WOOD,rough=.9)
    P("sph",(.45,-.25,.2),(.32,.3,.28),col=LEATHER,rough=.95)
    P("cone",(.45,-.25,.36),(.18,.18,.12),col=LEATHER,rough=.95,r2=.06)
    coin(.55,-.45,.06,1)
def starter_purse():
    # one drawstring purse of plain leather, a flat foot, a cinched neck, three coins - a small purse, said plain
    P("cone",(0,0,.2),(.78,.7,.4),col=DK,rough=.97,r2=.4)
    P("sph",(0,0,.4),(.62,.56,.4),col=DK,rough=.97)
    P("cone",(0,0,.66),(.36,.32,.24),(180,0,0),col=DK,rough=.97,r2=.1)
    T(.1,.03,(0,0,.54),col=ROPE,rough=.95)
    P("cube",(0,-.3,.25),(.26,.02,.2),col=(.5,.34,.18),rough=.95)
    coin(.58,-.2,.03,1); coin(.74,-.02,.03,1)
    P("cyl",(.46,-.5,.14),(.16,.16,.03),(80,0,0),**GOLD)
def checkin_t1():
    # a single squat wooden tally post with ONE notch cut in it, a stone at its foot (plain: day one)
    P("cyl",(0,0,.02),(.9,.9,.05),col=(.3,.24,.16),rough=.98)
    P("cube",(0,0,.4),(.42,.3,.8),col=(.58,.42,.24),rough=.95)
    P("cube",(0,0,.82),(.46,.34,.06),col=(.5,.35,.2),rough=.95)
    P("cube",(0,-.155,.55),(.4,.03,.07),col=(.12,.08,.04),rough=.95)
    P("ico",(.38,-.3,.1),(.22,.18,.16),col=(.5,.5,.48),rough=.98)
def checkin_t2():
    # seven notched tally sticks tied in a bundle - a week kept
    import math as m
    for k in range(7):
        a=2*m.pi*k/7; r=.17 if k else 0; x=r*m.cos(a); y=r*m.sin(a)
        h=.85+.05*((k*3)%4); P("cyl",(x,y,h/2),(.1,.1,h),col=(.58,.42,.24) if k%2 else (.5,.36,.2),rough=.95)
        if y<0.05: P("cube",(x,y-.05,h*.7),(.08,.02,.03),col=(.12,.08,.04),rough=.95)
    T(.2,.03,(0,0,.4),col=(.78,.68,.42),rough=.95); T(.2,.03,(0,0,.65),col=(.78,.68,.42),rough=.95)
    P("cyl",(0,0,.02),(.7,.7,.05),col=(.3,.24,.16),rough=.98)
def checkin_t3():
    # a sealed ledger with a ribbon and iron corners, a stack of coin beside it, a quill - a season kept
    P("cube",(0,0,.1),(1.0,.72,.2),col=(.2,.13,.09),rough=.9)
    P("cube",(.02,0,.1),(.94,.66,.14),col=(.9,.86,.74),rough=.98)
    P("cube",(0,0,.215),(1.0,.72,.03),col=(.22,.14,.09),rough=.9)
    for sx in (-1,1):
        for sy in (-1,1): P("cube",(sx*.48,sy*.33,.2),(.08,.08,.07),col=IRON,metal=.7,rough=.45)
    P("cube",(.2,-.4,.1),(.05,.02,.45),(0,0,0),col=(.62,.12,.14),rough=.95)
    P("cyl",(-.1,-.1,.24),(.14,.14,.03),col=(.62,.1,.12),rough=.5)
    P("cube",(0,-.37,.1),(.1,.02,.2),col=(.8,.62,.2),metal=.8,rough=.35)
    P("cube",(0,0,.232),(.5,.3,.015),col=(.8,.62,.2),metal=.8,rough=.4)
    for i in range(5): P("cyl",(.78,-.2,.03+.05*i),(.16,.16,.05),**GOLD)
    P("cyl",(-.55,.55,.1),(.03,.03,.7),(0,90,50),col=(.9,.88,.8),rough=.9)
def errand_board():
    # a board on two posts with four notes pinned to it: odd jobs, nothing grand
    for x in (-.55,.55): P("cube",(x,0,.55),(.1,.1,1.1),col=(.4,.28,.16),rough=.95)
    P("cube",(0,0,.85),(1.3,.07,.8),col=(.45,.32,.18),rough=.95)
    P("cube",(0,0,1.27),(1.5,.12,.07),col=(.4,.28,.16),rough=.95)
    for (x,z,r,c) in [(-.38,1.0,4,(.92,.88,.76)),(.1,1.05,-3,(.86,.8,.66)),(.4,.75,5,(.9,.85,.72)),(-.25,.68,-6,(.8,.74,.6))]:
        P("cube",(x,-.045,z),(.3,.012,.38),(0,r,0),col=c,rough=.98)
        P("sph",(x,-.06,z+.15),(.04,.03,.04),col=(.5,.1,.1),rough=.5)
        for dz in (-.05,0,.05): P("cube",(x,-.056,z+dz-.02),(.2,.004,.012),(0,r,0),col=(.15,.1,.08),rough=.9)
BUILD = dict(dropbag_fresh=dropbag_fresh, dropbag_open=dropbag_open, starter_kit=starter_kit, starter_purse=starter_purse, checkin_t1=checkin_t1, checkin_t2=checkin_t2, checkin_t3=checkin_t3, errand_board=errand_board)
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
    print("ONRAMP_DONE icons", len(report))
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
    print("ONRAMP_DONE views", keys)
