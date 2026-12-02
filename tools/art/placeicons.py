"""placeicons.py - town-system icons nobody had drawn: THE BANK tile, the four INN ROOM tiers (wear tracks tier:
t1 a straw pallet and a peg, t4 a good bed, a lamp and a locked chest) and the SHADOW HALL sigil. Same framework as
matfishicons.py (ortho camera fitted to the world bbox, plinth, blank/border/subject gates). Run:
  blender -b -noaudio -P placeicons.py -- <repo> <icons|views> [key,key]
"""
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector
argv = sys.argv[sys.argv.index("--")+1:]
REPO = argv[0]; MODE = argv[1] if len(argv) > 1 else "icons"
ONLY = argv[2].split(",") if len(argv) > 2 else None
RECS = [dict(group="places", key=k, name=n, rarity=r) for k, n, r in [
 ("bank","The Bank","rare"),("inn_room_t1","Room, tier 1","common"),("inn_room_t2","Room, tier 2","uncommon"),
 ("inn_room_t3","Room, tier 3","rare"),("inn_room_t4","Room, tier 4","very rare"),("shadow_hall_sigil","Shadow Hall","rare")]]
OUT_R = os.path.join(REPO, "renders", "art", "place_icons")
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
def bank():
    # a plain stone counter-house front: grille window, heavy iron-banded door, a strongbox and coin stacks
    P("cube",(0,0,.4),(1.2,.6,.8),col=(.52,.5,.46),rough=.95)
    P("cube",(0,0,.84),(1.3,.7,.08),col=(.38,.36,.34),rough=.95)
    P("cube",(.32,-.31,.32),(.4,.03,.6),col=WOOD,rough=.9)
    for z in (.15,.5): P("cube",(.32,-.335,z),(.42,.02,.05),col=IRON,metal=.6,rough=.5)
    P("sph",(.42,-.35,.34),(.05,.05,.05),col=(.8,.62,.2),metal=.8,rough=.3)
    P("cube",(-.32,-.31,.5),(.38,.03,.3),col=(.05,.04,.04),rough=.9)
    for x in (-.45,-.32,-.19): P("cube",(x,-.34,.5),(.025,.02,.3),col=IRON,metal=.7,rough=.4)
    for z in (.4,.6): P("cube",(-.32,-.34,z),(.38,.02,.025),col=IRON,metal=.7,rough=.4)
    chest(-.1,-.72,0,col=(.28,.2,.14)); 
    for i in range(4): P("cyl",(.55,-.62,.03+.05*i),(.16,.16,.05),col=(.95,.74,.2),metal=.85,rough=.3)
    for i in range(2): P("cyl",(.78,-.6,.03+.05*i),(.16,.16,.05),col=(.9,.68,.18),metal=.85,rough=.3)
def bed(w=.8,l=1.1,legs=True,col=OAK,blanket=None,pillow=True,z0=0):
    zt=z0+(.22 if legs else .06)
    if legs:
        for x in (-w/2+.04,w/2-.04):
            for y in (-l/2+.04,l/2-.04): P("cube",(x,y,z0+.11),(.07,.07,.22),col=col,rough=.9)
    P("cube",(0,0,zt),(w,l,.07),col=col,rough=.9)
    return zt
def room_t1():
    # straw pallet on the floor, a wooden peg with a cloak, nothing else
    for i,(dy,c) in enumerate([(-.3,STRAW),(0,(.7,.58,.26)),(.3,STRAW)]): P("cube",(0,dy,.05),(.85,.34,.1),(0,0,3*(i-1)),col=c,rough=.98)
    P("cube",(0,.45,.14),(.5,.14,.07),col=(.6,.55,.42),rough=.98)
    P("cube",(.1,-.05,.12),(.7,.5,.03),(0,0,4),col=(.42,.36,.28),rough=.98)
    P("cube",(-.5,.45,.3),(.08,.08,.6),col=WOOD,rough=.9)
    P("cube",(-.5,.4,.58),(.07,.14,.06),col=WOOD,rough=.9)
    P("cube",(-.5,.34,.36),(.04,.1,.4),col=(.35,.28,.2),rough=.98)
def room_t2():
    # a plank cot with a wool blanket, and a small chest at its foot
    zt=bed(.85,1.15,True)
    P("cube",(0,.05,zt+.06),(.78,1.0,.08),col=(.8,.76,.68),rough=.98)
    P("cube",(0,-.2,zt+.115),(.8,.5,.03),col=(.45,.32,.2),rough=.95)
    P("cube",(0,.42,zt+.14),(.5,.2,.08),col=(.88,.85,.78),rough=.98)
    chest(0,-.78,0,col=OAK,lock=False,band=False)
def room_t3():
    # a framed bed with a headboard, linen and a coverlet, a chest with a lock, a stool and a candle
    zt=bed(.9,1.2,True,col=OAK)
    P("cube",(0,.62,.5),(.95,.07,.55),col=OAK,rough=.85)
    P("cube",(0,-.62,.36),(.95,.07,.28),col=OAK,rough=.85)
    P("cube",(0,0,zt+.08),(.82,1.08,.1),col=(.88,.86,.8),rough=.98)
    P("cube",(0,-.18,zt+.15),(.84,.62,.05),col=(.55,.2,.18),rough=.95)
    P("cube",(0,.4,zt+.17),(.55,.22,.1),col=(.92,.9,.84),rough=.98)
    chest(.95,0,0,col=OAK)
    P("cyl",(-.95,.1,.17),(.32,.32,.06),col=WOOD,rough=.9)
    for dx in (-.1,.1):
        for dy in (-.1,.1): P("cyl",(-.95+dx,.1+dy,.07),(.05,.05,.14),col=WOOD,rough=.9)
    P("cyl",(-.95,.1,.28),(.08,.08,.16),col=(.9,.85,.7),rough=.9)
    P("sph",(-.95,.1,.4),(.05,.05,.08),col=(1,.7,.2),emit=(1,.6,.1),es=6)
def room_t4():
    # a four-post bed with a canopy rail and drapes, a bound chest, a lamp and a rug
    P("cube",(0,.0,.015),(2.2,1.5,.03),(0,0,0),col=(.4,.12,.12),rough=.98)
    P("cube",(0,.0,.032),(2.0,1.3,.015),(0,0,0),col=(.7,.55,.22),rough=.98)
    w,l=.95,1.25; zt=bed(w,l,True,col=(.25,.15,.08),z0=.03)
    for x in (-w/2+.05,w/2-.05):
        for y in (-l/2+.05,l/2-.05): P("cube",(x,y,.62),(.08,.08,1.2),col=(.25,.15,.08),rough=.8)
    for y in (-l/2+.05,l/2-.05): P("cube",(0,y,1.21),(w,.07,.07),col=(.25,.15,.08),rough=.8)
    for x in (-w/2+.05,w/2-.05): P("cube",(x,0,1.21),(.07,l,.07),col=(.25,.15,.08),rough=.8)
    P("cube",(0,.64,.55),(w,.07,.6),col=(.25,.15,.08),rough=.8)
    for x in (-w/2+.02,w/2-.02): P("cube",(x,.05,.95),(.03,1.1,.55),col=(.55,.12,.16),rough=.98)
    P("cube",(0,0,zt+.09),(.85,1.15,.11),col=(.92,.9,.84),rough=.98)
    P("cube",(0,-.2,zt+.16),(.87,.7,.05),col=(.6,.12,.16),rough=.95)
    P("cube",(0,-.2,zt+.19),(.87,.06,.02),col=(.85,.65,.2),rough=.5)
    P("cube",(0,.42,zt+.18),(.55,.22,.1),col=(.95,.93,.87),rough=.98)
    chest(1.05,-.1,.03,col=(.28,.18,.1))
    P("cyl",(-1.0,.0,.03+.14),(.3,.3,.28),col=(.28,.18,.1),rough=.9)
    P("cyl",(-1.0,.0,.34),(.07,.07,.1),col=(.8,.62,.2),metal=.8,rough=.35)
    P("sph",(-1.0,.0,.46),(.14,.14,.16),col=(1,.85,.5),emit=(1,.7,.25),es=4,rough=.1)
def shadow_hall_sigil():
    # a hooded, faceless lantern-black door-plaque: a dark slate shield, a closed eye, a dull iron ring
    P("cyl",(0,0,.65),(1.25,1.25,.08),(90,0,0),col=(.1,.1,.13),rough=.7)
    T(.62,.045,(0,.0,.65),(90,0,0),col=IRON,metal=.8,rough=.4)
    P("cyl",(0,-.06,.65),(.95,.95,.04),(90,0,0),col=(.05,.04,.07),rough=.6)
    P("cube",(0,-.075,.7),(.5,.015,.03),col=(.55,.1,.14),emit=(.8,.1,.15),es=3)
    for dx in (-.16,0,.16): P("cube",(dx,-.075,.62),(.02,.015,.12),(0,0,0),col=(.55,.1,.14),emit=(.8,.1,.15),es=2)
    P("cyl",(0,-.075,.45),(.05,.015,.05),(90,0,0),col=(.55,.1,.14),emit=(.8,.1,.15),es=3)
    for sx in (-1,1): P("cone",(sx*.62,-.02,.65),(.12,.12,.4),(0,0,0),col=IRON,metal=.7,rough=.5,r2=.0)
    P("cyl",(0,0,.04),(.9,.5,.08),col=(.1,.1,.13),rough=.8)
BUILD = dict(bank=bank, inn_room_t1=room_t1, inn_room_t2=room_t2, inn_room_t3=room_t3, inn_room_t4=room_t4, shadow_hall_sigil=shadow_hall_sigil)
RIM = {"common": (.3,.3,.32), "uncommon": (.62,.38,.18), "rare": (.78,.8,.84), "very rare": (.95,.72,.2), "legendary": (.95,.72,.2)}
EARTH = {"places": (.2,.17,.13)}
GROW = dict(inn_room_t1=1.35, inn_room_t2=1.3, inn_room_t3=1.0, inn_room_t4=1.0, bank=1.0, shadow_hall_sigil=1.0)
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
    print("PLACE_DONE icons", len(report))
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
    print("PLACE_DONE views", keys)
