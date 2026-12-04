"""hubicons12.py - CRAFTING (System 26): 5 counter icons (forge, armoury, brew, oil, repair) + a 10-step craft-level ladder (crafting.gd LEVELS). Wear rule: level 0 is a scorched stump and a chipped hammer; level 9 is a stone-set steel anvil, brass-bound, with a rack of tools and a banner.
Wear rule: the bigger the threshold, the better made the object - a bare notched stick for a week, a brass-bound tally board for a month; a wicker basket to a stone pillar for errands.
Framework of hubicons11.py. Run:
  blender -b -noaudio -P hubicons12.py -- <repo> <icons|views> [key,key]
"""
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector
argv = sys.argv[sys.argv.index("--")+1:]
REPO = argv[0]; MODE = argv[1] if len(argv) > 1 else "icons"
ONLY = argv[2].split(",") if len(argv) > 2 else None
COUNTERS = [("craft_forge","Craft: Forge","common"),("craft_armour","Craft: Armoury","common"),("craft_brew","Craft: Brew","common"),("craft_oil","Craft: Oil","common"),("craft_repair","Craft: Repair","common")]
LVRAR = ["common","common","common","uncommon","uncommon","uncommon","rare","rare","very rare","legendary"]
RECS = [dict(group="crafting", key=k, name=n, rarity=r) for k, n, r in COUNTERS] + [dict(group="crafting", key="craft_level_%d" % i, name="Craft level %d" % i, rarity=LVRAR[i]) for i in range(10)]
OUT_R = os.path.join(REPO, "renders", "art", "hub12_icons")
def outdirs(group): return [os.path.join(REPO, "assets", "icons", "crafting"), os.path.join(REPO, "web", "icons", "crafting")]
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
STONE=(.2,.19,.18); DKSTONE=(.07,.07,.09)
RUST=dict(col=(.26,.14,.1),metal=.5,rough=.85); WORN=dict(col=(.33,.33,.35),metal=.6,rough=.6); BRASS=dict(col=(.98,.8,.3),metal=.9,rough=.2)
def rod(p1,p2,r=.02,**kw):
    a=Vector(p1); b=Vector(p2); d=b-a; e=d.to_track_quat("Z","Y").to_euler()
    return P("cyl",tuple((a+b)/2),(2*r,2*r,d.length),[math.degrees(x) for x in e],**kw)
def scale_(th, beam, lcont, rcont, post=None):
    post = post or beam
    P("cyl",(0,0,.07),(.85,.85,.14),col=STONE,rough=.9)
    P("cyl",(0,0,.62),(.12,.12,1.1),**post)
    P("sph",(0,0,1.2),(.2,.2,.2),**beam)
    L=.66; c=math.cos(math.radians(th)); sn=math.sin(math.radians(th)); zp=1.22
    P("cube",(0,0,zp),(2*L+.08,.08,.08),(0,th,0),**beam)
    ends={}
    for side,sg in (("L",-1),("R",1)):
        ex=sg*L*c; ez=zp-sg*L*sn; ends[side]=(ex,ez)
        pz=ez-.5
        for dx in (-.2,.2): rod((ex,0,ez),(ex+dx,0,pz+.03),.012,**beam)
        P("cyl",(ex,0,pz),(.5,.5,.04),**beam)
        T(.25,.025,(ex,0,pz+.02),**beam)
    return ends
def stones(x,z,n=4):
    for i,(dx,dy,s) in enumerate([(-.08,-.04,.17),(.09,.0,.15),(0,.1,.14),(.03,-.12,.12)][:n]):
        P("ico",(x+dx,dy,z+.1+(.05 if i>=3 else 0)),(s,s,s*.85),col=DKSTONE,rough=.95)
def coins(x,z,n=5,col=GOLD):
    for i in range(n): P("cyl",(x+(-.05 if i%2 else .05),0,z+.04+.045*i),(.2,.2,.04),**col)
def candle(x,z):
    P("cyl",(x,0,z+.14),(.07,.07,.28),col=(.92,.88,.75),rough=.8)
    P("sph",(x,0,z+.34),(.07,.07,.12),col=(1,.85,.4),emit=(1,.75,.25),es=6)
SAND=(.55,.37,.12); SILVER=dict(col=(.62,.65,.72),metal=.75,rough=.3); PEWTER=dict(col=(.42,.43,.46),metal=.7,rough=.5); RED=(.5,.1,.08)

INK=(.05,.05,.07); ASH=(.5,.48,.44); FEATH=(.4,.28,.16)

HEAD=dict(col=(.3,.31,.34),metal=.7,rough=.45)
def hammer(x,y,z,rot=(0,0,0),handle=WOOD,head=HEAD,s=1.0):
    P("cyl",(x,y,z),(.07*s,.07*s,.7*s),rot,col=handle,rough=.9)
    a=math.radians(rot[1])
    P("cube",(x+math.sin(a)*.34*s,y,z+math.cos(a)*.34*s),(.3*s,.16*s,.16*s),(0,rot[1],0),**head)
def anvil(x=0,z=0,s=1.0,m=None):
    m=m or dict(col=(.2,.21,.24),metal=.7,rough=.5)
    P("cube",(x,0,z+.12*s),(.5*s,.3*s,.24*s),**m)
    P("cube",(x,0,z+.3*s),(.9*s,.26*s,.14*s),**m)
    P("cone",(x+.55*s,0,z+.3*s),(.26*s,.2*s,.3*s),(0,90,0),r2=.02,**m)
    P("cube",(x,0,z+.38*s),(.95*s,.28*s,.03*s),col=(.55,.56,.6),metal=.8,rough=.25)
def forge():
    anvil(0,0,1.0)
    P("cube",(-.1,0,.46),(.7,.1,.05),(0,0,0),col=(.9,.35,.1),emit=(1,.4,.1),es=3)
    P("cube",(-.1,0,.5),(.14,.1,.04),col=(.9,.35,.1),emit=(1,.4,.1),es=3)
    P("cube",(.75,.3,.1),(.5,.1,.1),(0,0,25),col=STEEL["col"],metal=.8,rough=.35)
    hammer(-.6,-.35,.09,(0,90,12))
def armoury():
    P("cyl",(0,.1,.5),(.1,.1,1.0),col=WOOD,rough=.9)
    P("cube",(0,.1,.97),(.8,.08,.08),col=WOOD,rough=.9)
    P("cyl",(0,0,.05),(.9,.9,.1),col=WOOD,rough=.9)
    P("cyl",(0,0,.62),(.46,.34,.52),**STEEL)
    P("sph",(-.2,0,.9),(.28,.24,.2),**STEEL); P("sph",(.2,0,.9),(.28,.24,.2),**STEEL)
    P("cyl",(0,-.17,.62),(.04,.04,.5),col=(.8,.8,.84),metal=.8,rough=.25)
    P("cyl",(0,0,.38),(.5,.38,.06),col=LEATHER,rough=.9)
def brew():
    P("cyl",(0,0,.06),(.9,.9,.12),col=STONE,rough=.9)
    for a in (0,120,240):
        P("cyl",(math.cos(math.radians(a))*.26,math.sin(math.radians(a))*.26,.28),(.06,.06,.4),col=IRON,metal=.5,rough=.6)
    P("sph",(0,0,.62),(.7,.7,.5),col=(.12,.12,.14),metal=.5,rough=.6)
    T(.3,.04,(0,0,.82),col=(.12,.12,.14),metal=.5,rough=.6)
    P("cyl",(0,0,.8),(.5,.5,.03),col=(.2,.6,.3),emit=(.2,.8,.3),es=1.5)
    P("sph",(0,0,.07),(.3,.3,.14),col=(1,.5,.1),emit=(1,.4,.1),es=5)
def oil():
    P("sph",(0,0,.32),(.5,.5,.5),col=(.35,.5,.3),rough=.2)
    P("cyl",(0,0,.62),(.18,.18,.22),col=(.35,.5,.3),rough=.2)
    P("cyl",(0,0,.76),(.14,.14,.1),col=WOOD,rough=.9)
    P("cube",(0,-.16,.34),(.28,.02,.2),col=CLOTH,rough=.95)
    P("cube",(.5,.1,.08),(.5,.2,.12),(0,0,12),col=(.5,.5,.52),metal=.3,rough=.9)
    P("cube",(-.52,.1,.04),(.3,.14,.04),(0,0,-10),col=CLOTH,rough=.95)
def repair():
    P("cube",(0,0,.05),(1.2,.7,.1),col=WOOD,rough=.9)
    P("cube",(0,0,.13),(.7,.5,.06),col=LEATHER,rough=.9)
    P("cube",(0,-.04,.17),(.3,.22,.03),col=(.55,.4,.22),rough=.9)
    for dx in (-.1,.1):
        for dy in (-.06,.06): P("sph",(dx,dy-.04,.19),(.05,.05,.04),**STEEL)
    hammer(-.5,.2,.2,(0,90,-8),s=.9)
    rod((.35,.18,.12),(.7,.12,.12),.02,col=(.7,.7,.74),metal=.8,rough=.3)
    P("sph",(.72,.12,.12),(.08,.06,.06),col=CLOTH,rough=.95)
def level(n):
    # wear tracks level: stump -> bench -> oak block + iron anvil -> stone block + steel anvil, rack, banner
    if n<=1:
        P("cyl",(0,0,.28),(.8,.8,.56),col=(.2,.15,.1) if n==0 else WOOD,rough=1.0,verts=10)
        if n==0: P("sph",(.05,.05,.58),(.55,.5,.1),col=(.1,.08,.07),rough=1.0)
        hammer(-.2,0,.7,(0,90,0),handle=(.3,.22,.14),head=dict(col=(.33,.28,.26),metal=.4,rough=.8),s=.8)
    elif n<=3:
        P("cube",(0,0,.4),(1.3,.6,.1),col=WOOD,rough=.95)
        for sx in (-.5,.5): P("cube",(sx,0,.18),(.1,.5,.36),col=WOOD,rough=.95)
        hammer(-.3,0,.54,(0,90,0))
        P("cube",(.3,0,.5),(.3,.2,.1),col=IRON,metal=.6,rough=.6)
        if n==3: P("cube",(0,.3,.85),(1.2,.05,.4),col=WOOD,rough=.9); P("cube",(.2,.27,.9),(.3,.03,.1),**WORN)
    elif n<=6:
        P("cyl",(0,0,.3),(.7,.7,.6),col=OAK,rough=.9,verts=14)
        anvil(0,.6,1.0 if n==4 else 1.1,m=dict(col=(.2,.21,.24),metal=.7,rough=.5))
        T(.36,.03,(0,0,.45),(0,0,0),col=IRON,metal=.6,rough=.5)
        if n>=5: hammer(-.65,-.3,.09,(0,90,15))
        if n==6: P("cyl",(.65,.2,.3),(.3,.3,.6),col=(.15,.15,.18),rough=.9)
    else:
        P("cube",(0,0,.28),(.9,.7,.56),col=STONE,rough=.9)
        anvil(0,.56,1.15,m=dict(col=(.45,.47,.52),metal=.85,rough=.3))
        for sx in (-.8,): hammer(sx,-.3,.09,(0,90,10),head=dict(col=(.55,.57,.62),metal=.85,rough=.3))
        (P("cube",(.2,.5,1.05),(1.5,.06,.7),col=OAK,rough=.9), P("cube",(-.5,.5,.35),(.08,.08,.7),col=WOOD,rough=.9), P("cube",(.9,.5,.35),(.08,.08,.7),col=WOOD,rough=.9)) if n>=7 else None
        if n>=8:
            P("cube",(0,-.37,.28),(.92,.02,.08),**BRASS)
            P("cube",(.55,0,.8),(.4,.1,.1),col=(.95,.4,.1),emit=(1,.45,.1),es=3)
        if n==9:
            P("cube",(-.85,.2,.9),(.04,.04,1.8),col=WOOD,rough=.9); P("cube",(-.85,.2,1.7),(.04,.5,.04),col=WOOD,rough=.9)
            P("cube",(-.85,.2,1.5),(.03,.4,.5),col=RED,rough=.9)
            P("sph",(.2,.45,1.1),(.16,.16,.08),**GOLD)

BUILD = dict(craft_forge=forge,craft_armour=armoury,craft_brew=brew,craft_oil=oil,craft_repair=repair)
for _i in range(10): BUILD["craft_level_%d"%_i]=(lambda n: (lambda: level(n)))(_i)
RIM = {"common": (.3,.3,.32), "uncommon": (.62,.38,.18), "rare": (.78,.8,.84), "very rare": (.95,.72,.2), "legendary": (.95,.72,.2)}
EARTH = {"crafting": (.2,.17,.13)}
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
    print("HUB11_DONE icons", len(report))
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
    print("HUB11_DONE views", keys)
