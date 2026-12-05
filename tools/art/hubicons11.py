"""hubicons11.py - DEEDS (System 32): one picture per deed in the achievements catalogue (14). The Deeds panel shows what a deed IS, not a checkmark.
Wear rule: the bigger the threshold, the better made the object - a bare notched stick for a week, a brass-bound tally board for a month; a wicker basket to a stone pillar for errands.
Framework of hubicons10.py. Run:
  blender -b -noaudio -P hubicons11.py -- <repo> <icons|views> [key,key]
"""
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector
argv = sys.argv[sys.argv.index("--")+1:]
REPO = argv[0]; MODE = argv[1] if len(argv) > 1 else "icons"
ONLY = argv[2].split(",") if len(argv) > 2 else None
RECS = [dict(group="places", key=k, name=n, rarity=r) for k, n, r in [
 ("deed_first_dawn","Deed: First Dawn","common"),("deed_week_walker","Deed: Week Walker","common"),("deed_month_keeper","Deed: Month Keeper","uncommon"),
 ("deed_streak_three","Deed: Three in a Row","common"),("deed_streak_seven","Deed: Iron Will","uncommon"),
 ("deed_first_errand","Deed: Willing Hands","common"),("deed_ten_errands","Deed: Trusted Worker","common"),("deed_fifty_errands","Deed: Pillar of the Town","uncommon"),
 ("deed_first_prestige","Deed: Seasoned","common"),("deed_proven_rank","Deed: Proven","uncommon"),("deed_veteran_rank","Deed: Old Guard","rare"),
 ("deed_virtuous","Deed: Paragon","legendary"),("deed_shadow_sworn","Deed: Shadow Sworn","rare"),("deed_night_owl","Deed: Night Owl","uncommon")]]
OUT_R = os.path.join(REPO, "renders", "art", "hub11_icons")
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
def plank(w=1.3,z=.05): P("cube",(0,0,z),(w,.4,.1),col=WOOD,rough=.95)
def first_dawn():
    P("cube",(0,0,.14),(1.0,.4,.28),col=STONE,rough=.9)
    P("sph",(0,0,.3),(.62,.3,.62),col=(.95,.55,.12),emit=(1,.5,.1),es=.8)
    for i in range(5):
        a=math.radians(30+i*30); r=.52
        P("cube",(math.cos(a)*r,-.18,.3+math.sin(a)*r),(.2,.04,.06),(0,-math.degrees(a),0),col=(.95,.55,.12),emit=(1,.5,.1),es=.6)
def week_walker():
    P("cyl",(0,0,.05),(1.1,1.1,.1),col=STONE,rough=.9)
    P("cyl",(0,0,.7),(.17,.17,1.3),(0,6,0),col=OAK,rough=.9)
    for i in range(7): P("cyl",(.04+i*.0125-.04,0,.25+i*.15),(.22,.22,.04),(0,6,0),col=WOOD,rough=.95)
    P("sph",(.07,0,1.36),(.2,.2,.2),col=OAK,rough=.85)
def month_keeper():
    for sx in (-.36,.36): P("cube",(sx,.05,.4),(.1,.12,.8),col=WOOD,rough=.9)
    P("cube",(0,0,.82),(1.1,.1,.9),col=OAK,rough=.85)
    for dx,dz,w,hh in ((0,.38,1.18,.07),(0,-.38,1.18,.07),(-.55,0,.07,.9),(.55,0,.07,.9)):
        P("cube",(dx,-.06,.82+dz),(w,.05,hh),**BRASS)
    for r in range(5):
        for c in range(6): P("cube",(-.42+c*.168,-.07,.82-.3+r*.15),(.05,.03,.11),col=INK)
def _rings(n,major,minor,step,x0,z,mt,alt=True):
    for i in range(n):
        T(major,minor,(x0+i*step,0,z),(90,0,0) if (i%2==0 or not alt) else (90,0,90),**mt)
def streak_three():
    plank(1.4)
    _rings(3,.27,.05,.36,-.36,.42,dict(col=IRON,metal=.6,rough=.5))
def streak_seven():
    plank(1.45)
    _rings(7,.14,.03,.19,-.57,.3,dict(**STEEL))
    P("cyl",(.66,-.02,.3),(.1,.1,.18),(90,0,0),**GOLD)
    P("cyl",(-.66,-.02,.3),(.1,.1,.18),(90,0,0),**GOLD)
def _basket(s=1.0,x=0,col=(.5,.34,.14)):
    P("cyl",(x,0,.2*s),(.62*s,.62*s,.4*s),col=col,rough=.95,verts=14)
    T(.26*s,.028*s,(x,0,.44*s),(90,0,0),col=col,rough=.95)
def first_errand():
    P("cube",(0,0,.22),(.55,.45,.4),col=CLOTH,rough=.95)
    for dx in (-.12,.12): P("cube",(dx,0,.22),(.05,.47,.42),col=(.35,.25,.12),rough=.95)
    P("cube",(0,-.23,.24),(.4,.02,.05),col=(.35,.25,.12),rough=.95)
    P("cyl",(0,0,.05),(1.0,1.0,.1),col=STONE,rough=.9)
def ten_errands():
    _basket(1.15)
    P("cube",(-.12,0,.62),(.3,.26,.2),col=CLOTH,rough=.95)
    P("cube",(.16,0,.6),(.26,.22,.18),col=LEATHER,rough=.9)
    P("sph",(0,-.12,.74),(.34,.2,.16),col=(.7,.5,.22),rough=.9)
    for dx in (-.12,.16): P("cube",(dx,-.115,.63),(.03,.01,.22),col=STRAW)
def fifty_errands():
    P("cyl",(0,0,.08),(1.0,1.0,.16),col=ASH,rough=.9)
    P("cyl",(0,0,.28),(.7,.7,.24),col=ASH,rough=.9)
    P("cyl",(0,0,.9),(.46,.46,1.0),col=(.62,.6,.55),rough=.8,verts=12)
    P("cyl",(0,0,1.45),(.7,.7,.14),**GOLD)
    P("cyl",(0,0,1.54),(.5,.5,.1),**GOLD)
    P("cube",(0,-.24,.55),(.3,.02,.2),**BRASS)
def _shield(face,rim,boss,r=.44,stud=0,ribbon=False):
    P("cube",(0,.12,.35),(.14,.1,.7),col=WOOD,rough=.9)
    P("cyl",(0,0,.05),(.7,.7,.1),col=STONE,rough=.9)
    z=.82
    P("cyl",(0,0,z),(2*r,2*r,.1),(90,0,0),**face)
    T(r,.035,(0,-.06,z),(90,0,0),**rim)
    if boss: P("sph",(0,-.08,z),(.16,.16,.1),**boss)
    for i in range(stud):
        a=math.radians(90+360*i/stud); P("sph",(math.cos(a)*r*.7,-.07,z+math.sin(a)*r*.7),(.06,.06,.06),**rim)
    if ribbon:
        for sg in (-1,1): P("cube",(sg*.1,-.02,z-r-.14),(.12,.02,.38),(0,sg*12,0),col=RED,rough=.9)
def first_prestige(): _shield(dict(col=WOOD,rough=.95),dict(col=WOOD,rough=.95),None,r=.34)
def proven_rank():
    _shield(dict(col=OAK,rough=.85),dict(col=IRON,metal=.6,rough=.5),dict(col=IRON,metal=.6,rough=.5),r=.42,stud=4)
    P("cube",(0,-.07,.82),(.7,.02,.07),col=IRON,metal=.6,rough=.5)
def veteran_rank():
    _shield(dict(**BRONZE),dict(**BRONZE),dict(**BRASS),r=.46,stud=6,ribbon=True)
def virtuous():
    P("cyl",(0,0,.07),(.8,.8,.14),col=ASH,rough=.9)
    P("cyl",(0,0,.4),(.1,.1,.5),**GOLD)
    P("cyl",(0,0,.2),(.4,.4,.1),**GOLD)
    P("cone",(0,0,.82),(.56,.56,.38),(180,0,0),r2=.3,**GOLD)
    P("cyl",(0,0,1.0),(.46,.46,.03),col=(.7,.12,.12),rough=.4)
    T(.3,.03,(0,0,1.28),(0,0,0),col=(1,.85,.4),emit=(1,.7,.2),es=2)
def shadow_sworn():
    P("cyl",(0,0,.05),(.9,.9,.1),col=DKSTONE,rough=.95)
    P("cone",(0,0,.55),(.78,.78,1.0),col=INK,rough=1.0,r2=.1)
    P("sph",(0,0,1.12),(.34,.34,.34),col=INK,rough=1.0)
    for sx in (-.06,.06): P("sph",(sx,-.14,1.14),(.045,.03,.03),col=(1,.2,.1),emit=(1,.15,.05),es=8)
    P("cube",(.34,-.05,.5),(.04,.02,.6),(0,0,-8),**STEEL)
    P("cube",(.34,-.05,.84),(.16,.03,.04),col=IRON,metal=.6,rough=.5)
def night_owl():
    P("cyl",(0,0,.28),(.12,.12,1.2),(0,90,0),col=WOOD,rough=.95)
    P("sph",(0,0,.7),(.52,.46,.64),col=FEATH,rough=.95)
    P("sph",(0,-.1,.62),(.34,.2,.38),col=(.7,.6,.45),rough=.95)
    P("sph",(0,-.02,1.08),(.44,.4,.36),col=FEATH,rough=.95)
    for sx in (-.1,.1):
        P("sph",(sx,-.17,1.1),(.14,.06,.14),col=(1,.85,.25),emit=(1,.75,.15),es=3)
        P("sph",(sx,-.2,1.1),(.06,.03,.06),col=INK)
    for sx in (-.15,.15): P("cone",(sx,0,1.3),(.13,.1,.2),col=FEATH,rough=.95,r2=0.0)
    P("cone",(0,-.2,1.04),(.07,.07,.1),(90,0,0),col=(.8,.5,.15),rough=.7,r2=0.0)
    for sx in (-.12,.12): P("cyl",(sx,-.04,.3),(.07,.07,.1),col=(.8,.5,.15))
    P("cyl",(0,0,.05),(1.1,1.1,.1),col=STONE,rough=.9)

BUILD = dict(deed_first_dawn=first_dawn,deed_week_walker=week_walker,deed_month_keeper=month_keeper,deed_streak_three=streak_three,deed_streak_seven=streak_seven,deed_first_errand=first_errand,deed_ten_errands=ten_errands,deed_fifty_errands=fifty_errands,deed_first_prestige=first_prestige,deed_proven_rank=proven_rank,deed_veteran_rank=veteran_rank,deed_virtuous=virtuous,deed_shadow_sworn=shadow_sworn,deed_night_owl=night_owl)
RIM = {"common": (.3,.3,.32), "uncommon": (.62,.38,.18), "rare": (.78,.8,.84), "very rare": (.95,.72,.2), "legendary": (.95,.72,.2)}
EARTH = {"places": (.2,.17,.13)}
GROW = {'deed_virtuous':1.3,'deed_week_walker':1.1}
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
