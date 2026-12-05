"""smithyicons.py - THE SMITHY LADDER, levels 1 to 4. The smithy is the one shop with a level of its own (economy.gd
SHOP_MAX_LEVEL = 4, viewers raise it) and recipes.json gates 57 recipes on smithy_level 1 / 3 / 4 (27 of them need level 4),
but the hub had no picture of it. Wear tracks the level: lv1 a stump, a lump of iron and a patched board screen; lv4 a cut-stone
forge, a steel anvil and finished blades on the rack. Same framework as placeicons.py (ortho camera fitted to the world bbox,
plinth, blank / border / subject gates). Front = -Y here (= +Z in the game). Run:
  blender -b -noaudio -P smithyicons.py -- <repo> <icons|views> [key,key]
"""
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector
argv = sys.argv[sys.argv.index("--")+1:]
REPO = argv[0]; MODE = argv[1] if len(argv) > 1 else "icons"
ONLY = argv[2].split(",") if len(argv) > 2 else None
RECS = [dict(group="places", key=k, name=n, rarity=r) for k, n, r in [
 ("smithy_lv1","Smithy, level 1","common"),("smithy_lv2","Smithy, level 2","uncommon"),
 ("smithy_lv3","Smithy, level 3","rare"),("smithy_lv4","Smithy, level 4","very rare")]]
OUT_R = os.path.join(REPO, "renders", "art", "smithy_icons")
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



WOOD=(.32,.2,.1); OAK=(.45,.3,.16); IRON=(.22,.23,.26)
FS=[(.42,.4,.36),(.5,.46,.4),(.36,.35,.34)]   # fieldstone greys
DRESSED=(.5,.48,.44); DRESSED2=(.43,.41,.38); S3A=(.38,.37,.34); S3B=(.32,.31,.29); CLAY=(.42,.25,.15); STEEL=(.66,.69,.74)
def anvil(x,y,z0=0.,s=1.,col=IRON,metal=.6,rough=.5):
    P("cube",(x,y,z0+.05*s),(.4*s,.26*s,.1*s),col=col,metal=metal,rough=rough)
    P("cube",(x,y,z0+.15*s),(.2*s,.18*s,.12*s),col=col,metal=metal,rough=rough)
    P("cube",(x,y,z0+.26*s),(.62*s,.25*s,.1*s),col=col,metal=metal,rough=rough)
    P("cone",(x+.46*s,y,z0+.26*s),(.1*s,.2*s,.3*s),(0,90,0),col=col,metal=metal,rough=rough,r2=.1,verts=16)
    P("cube",(x-.34*s,y,z0+.26*s),(.1*s,.2*s,.08*s),col=col,metal=metal,rough=rough)
def hammer(x,y,z,rz=0,s=1.):
    c,sn=math.cos(math.radians(rz)),math.sin(math.radians(rz))
    P("cube",(x,y,z),(.34*s,.03*s,.03*s),(0,0,rz),col=WOOD,rough=.9)
    P("cube",(x+.15*s*c,y+.15*s*sn,z+.01),(.06*s,.06*s,.1*s),(0,0,rz),col=IRON,metal=.7,rough=.45)
def barrel(x,y,r=.3,h=.42,col=(.34,.22,.12),bands=True,water=False):
    P("cyl",(x,y,h/2),(2*r,2*r,h),col=col,rough=.9)
    if bands:
        for z in (.1*h/.42,.33*h/.42): T(r,.018,(x,y,z),col=IRON,metal=.6,rough=.5)
    if water: P("cyl",(x,y,h-.01),(1.8*r,1.8*r,.02),col=(.12,.25,.4),rough=.15)
def bellows(x,y,z,rz=0,s=1.,leather=(.3,.18,.1)):
    P("cube",(x,y,z+.03*s),(.5*s,.28*s,.04*s),(0,0,rz),col=OAK,rough=.9)
    P("cube",(x,y,z+.17*s),(.46*s,.26*s,.04*s),(10,0,rz),col=OAK,rough=.9)
    P("cube",(x,y,z+.1*s),(.46*s,.24*s,.1*s),(0,0,rz),col=leather,rough=.95)
    c,sn=math.cos(math.radians(rz+180)),math.sin(math.radians(rz+180))
    P("cone",(x+.34*s*c,y+.34*s*sn,z+.08*s),(.07*s,.07*s,.3*s),(0,90,rz+180),col=IRON,metal=.7,rough=.4,r2=.3,verts=12)
def coals(x,y,w=.3,es=4):
    P("cyl",(x,y,.1),(w,w,.04),col=(.1,.05,.03),emit=(1,.22,.03),es=es*.55,rough=.9)
def ore(x,y,n=3,col=(.42,.22,.15),s=.12):
    for i in range(n): P("ico",(x+.09*math.cos(i*2.1),y+.09*math.sin(i*2.1),.05+.04*(i%2)),(s,s*.9,s*.8),(i*20,i*35,i*50),col=col,rough=.95)
def tongs(x,y,z,rz=0):
    P("cube",(x,y,z),(.3,.02,.02),(0,0,rz+4),col=IRON,metal=.7,rough=.5); P("cube",(x,y,z+.02),(.3,.02,.02),(0,0,rz-4),col=IRON,metal=.7,rough=.5)
def smithy_lv1():
    # a screen of mismatched, patched boards behind; a stump with a lump of iron; a ring of fieldstones round a few coals
    for i,(dx,c,h) in enumerate([(-.6,(.4,.28,.16),.7),(-.35,(.3,.2,.1),.88),(-.1,(.5,.4,.25),.64),(.15,(.28,.18,.1),.82),(.4,(.45,.33,.2),.72),(.62,(.34,.24,.14),.6)]):
        P("cube",(dx,.72,h/2),(.22,.04,h),(0,0,(i%3-1)*3),col=c,rough=.95)
    P("cube",(.05,.695,.52),(.34,.03,.24),col=(.6,.54,.36),rough=.98)
    P("cube",(-.4,.695,.35),(.2,.03,.16),col=(.5,.2,.15),rough=.98)
    for k in range(8):
        a=k*math.pi/4; P("ico",(.38+.24*math.cos(a),.32+.24*math.sin(a),.07),(.17,.15,.14),(k*17,k*29,0),col=FS[k%3],rough=.95)
    coals(.38,.32,.3,3)
    P("cyl",(-.32,-.12,.17),(.42,.42,.34),col=(.33,.22,.13),rough=.98)
    anvil(-.32,-.12,.34,.62,col=(.3,.2,.15),metal=.25,rough=.85)
    barrel(.55,-.35,.17,.3,col=(.38,.28,.18),bands=False)
    hammer(-.05,-.5,.02,20,.9); ore(.05,-.15,3)
    bellows(.0,.25,0.,-30,.6,leather=(.34,.26,.18))
def smithy_lv2():
    # a clay hearth with a rounded hood and a stub chimney, an anvil on a timber block, a cot of bellows, a peg board of tongs
    P("cube",(.4,.35,.06),(.8,.8,.12),col=FS[0],rough=.95)
    P("cube",(.4,.35,.24),(.6,.55,.24),col=CLAY,rough=.95)
    P("cube",(.4,.07,.2),(.34,.04,.14),col=(.04,.03,.03),rough=.9)
    P("cube",(.4,.065,.2),(.2,.03,.08),col=(.1,.04,.02),emit=(1,.4,.08),es=3)
    P("cone",(.4,.38,.56),(.78,.7,.44),(0,0,45),col=CLAY,rough=.95,r2=.28,verts=4)
    P("cube",(.4,.4,.92),(.26,.26,.4),col=(.38,.22,.13),rough=.95)
    P("cube",(.4,.4,1.14),(.32,.32,.06),col=FS[1],rough=.95)
    P("cube",(-.3,-.1,.19),(.42,.42,.38),col=WOOD,rough=.95)
    for z in (.1,.28): P("cube",(-.3,-.1,z),(.45,.45,.03),col=IRON,metal=.5,rough=.55)
    anvil(-.3,-.1,.38,.78,col=IRON,metal=.5,rough=.55)
    bellows(-.05,.45,.02,-15,.8)
    barrel(.72,-.3,.22,.38,water=True)
    P("cube",(-.55,.72,.45),(.7,.04,.5),col=OAK,rough=.9)
    for x in (-.8,-.3): P("cube",(x,.72,.4),(.06,.06,.8),col=WOOD,rough=.9)
    tongs(-.45,.68,.55,0); hammer(-.62,.68,.35,90,.7)
    ore(.1,-.45,4); 
    for i in range(3): P("cyl",(-.75,-.45,.06+.1*i),(.1,.5,.1),(90,0,0),col=(.38,.25,.13),rough=.95) if i<2 else P("cyl",(-.75,-.45,.2),(.1,.5,.1),(90,0,0),col=(.38,.25,.13),rough=.95)
def smithy_lv3():
    # a squared-stone forge with a masonry hood and tall flue, an anvil on a stone-footed block, double bellows, a trough, a tool rack, iron bar and charcoal
    P("cube",(.35,.4,.07),(.95,.9,.14),col=S3B,rough=.9)
    P("cube",(.35,.45,.34),(.8,.62,.4),col=S3A,rough=.9)
    for z in (.2,.34,.48): P("cube",(.35,.135,z),(.8,.015,.02),col=(.4,.38,.34),rough=.95)
    P("cube",(.35,.125,.3),(.34,.04,.2),col=(.04,.03,.03),rough=.9)
    P("cube",(.35,.12,.28),(.22,.03,.12),col=(.1,.04,.02),emit=(1,.42,.08),es=4)
    P("cone",(.35,.45,.74),(.9,.7,.5),(0,0,45),col=S3B,rough=.9,r2=.3,verts=4)
    P("cube",(.35,.5,1.18),(.3,.3,.6),col=S3A,rough=.9)
    P("cube",(.35,.5,1.5),(.38,.38,.06),col=S3B,rough=.9)
    P("cube",(-.3,-.1,.17),(.46,.46,.34),col=S3B,rough=.9)
    P("cube",(-.3,-.1,.35),(.5,.5,.04),col=IRON,metal=.6,rough=.5)
    anvil(-.3,-.1,.37,.95,col=(.2,.21,.25),metal=.75,rough=.38)
    bellows(-.05,.55,.0,-10,.9,leather=(.28,.17,.1))
    P("cube",(.78,-.3,.12),(.34,.8,.24),col=WOOD,rough=.9)
    P("cube",(.78,-.3,.24),(.26,.7,.02),col=(.12,.26,.42),rough=.15)
    P("cube",(-.95,.5,.5),(.07,.07,1.0),col=WOOD,rough=.9); P("cube",(-.35,.78,.5),(.07,.07,1.0),col=WOOD,rough=.9)
    P("cube",(-.65,.64,.88),(.8,.06,.05),(0,0,25),col=WOOD,rough=.9)
    for i,x in enumerate((-.85,-.7,-.55)): hammer(x,.52+.05*i,.55,90,.8)
    for i in range(3): P("cube",(.95,.1,.04+.045*i),(.5,.05,.04),(0,0,12*(i%2)),col=(.28,.28,.32),metal=.6,rough=.45)
    for i,(x,y) in enumerate([(-.8,-.45),(-.55,-.55)]): P("sph",(x,y,.14),(.3,.26,.28),col=(.12,.1,.09),rough=.98)
def smithy_lv4():
    # cut-stone forge with a lit mouth and a capped flue; a great steel anvil on a banded block; finished blades on the rack; steel ingots; a banded quench tub; a lamp
    P("cube",(.3,.4,.07),(1.1,1.0,.14),col=DRESSED,rough=.85)
    for i,z in enumerate((.2,.34,.48,.62)):
        P("cube",(.3,.46,z),(.86,.66,.14),col=(DRESSED if i%2==0 else DRESSED2),rough=.85)
        P("cube",(.3,.12,z),(.86,.012,.012),col=(.35,.34,.3),rough=.95)
    P("cube",(.3,.12,.34),(.4,.045,.24),col=(.03,.03,.03),rough=.9)
    P("cube",(.3,.118,.32),(.28,.03,.16),col=(.2,.07,.02),emit=(1,.5,.12),es=7)
    P("cone",(.3,.48,.9),(.96,.74,.5),(0,0,45),col=DRESSED2,rough=.85,r2=.28,verts=4)
    P("cube",(.3,.52,1.45),(.3,.3,.7),col=DRESSED,rough=.85)
    P("cube",(.3,.52,1.83),(.42,.42,.07),col=IRON,metal=.5,rough=.5)
    for z in (1.15,1.55): P("cube",(.3,.52,z),(.34,.34,.025),col=IRON,metal=.6,rough=.5)
    P("cube",(-.35,-.12,.2),(.5,.5,.4),col=DRESSED,rough=.85)
    P("cube",(-.35,-.12,.42),(.54,.54,.05),col=IRON,metal=.7,rough=.4)
    for z in (.1,.3): P("cube",(-.35,-.12,z),(.52,.52,.025),col=IRON,metal=.7,rough=.4)
    anvil(-.35,-.12,.45,1.1,col=STEEL,metal=.95,rough=.22)
    bellows(-.1,.62,.0,-8,.95,leather=(.22,.13,.08))
    P("cyl",(.82,-.32,.22),(.5,.5,.44),col=(.3,.2,.12),rough=.85)
    for z in (.08,.2,.36): T(.25,.02,(.82,-.32,z),col=IRON,metal=.7,rough=.4)
    P("cyl",(.82,-.32,.43),(.44,.44,.02),col=(.1,.22,.4),rough=.12)
    for i,x in enumerate((-.95,-.75,-.55,-.35)):
        P("cube",(x,.86,.5),(.04,.03,.7),(0,0,0),col=STEEL,metal=.95,rough=.2)
        P("cube",(x,.86,.18),(.1,.03,.04),col=(.5,.4,.15),metal=.8,rough=.35)
    P("cube",(-.65,.88,.88),(.9,.05,.05),col=WOOD,rough=.9)
    P("cube",(-.65,.88,.08),(.9,.05,.05),col=WOOD,rough=.9)
    for i in range(3):
        for j in range(3-i): P("cube",(1.0+.0*j,.0-.26*j+.13*i,.05+.09*i),(.3,.2,.08),col=(.58,.64,.74),metal=.9,rough=.25)
    P("cyl",(-.95,-.5,.03+.0),(.3,.3,.06),col=DRESSED2,rough=.9)
    P("cyl",(-.95,-.5,.22),(.04,.04,.3),col=IRON,metal=.6,rough=.5)
    P("sph",(-.95,-.5,.42),(.12,.12,.14),col=(1,.85,.5),emit=(1,.7,.25),es=4,rough=.1)
BUILD = dict(smithy_lv1=smithy_lv1, smithy_lv2=smithy_lv2, smithy_lv3=smithy_lv3, smithy_lv4=smithy_lv4)
RIM = {"common": (.3,.3,.32), "uncommon": (.62,.38,.18), "rare": (.78,.8,.84), "very rare": (.95,.72,.2), "legendary": (.95,.72,.2)}
EARTH = {"places": (.2,.17,.13)}
GROW = dict(smithy_lv1=1.0, smithy_lv2=.92, smithy_lv3=.85, smithy_lv4=.8)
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
    print("SMITHY_DONE icons", len(report))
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
    print("SMITHY_DONE views", keys)
