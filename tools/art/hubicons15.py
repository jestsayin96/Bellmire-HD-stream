"""hubicons15.py - HUB NOTIFICATIONS (System 36): 15 icons, one per notifications.gd TYPES entry. Wear rule: tier tracks how much the event MATTERS - tier 1 (routine: general, gold, errand, party, craft) is worn wood, straw and bronze; tier 2 (notable: item, scout, quest, bounty, raid) is iron, brass and red wax; tier 3 (milestones: level up, achievement, season reward, death) is gilt metal or cut stone. No figures, the thing itself.
Framework of hubicons14.py. Run:
  blender -b -noaudio -P hubicons15.py -- <repo> <icons|views> [key,key]
"""
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector
argv = sys.argv[sys.argv.index("--")+1:]
REPO = argv[0]; MODE = argv[1] if len(argv) > 1 else "icons"
ONLY = argv[2].split(",") if len(argv) > 2 else None
REG = [("notify_general","Notice: General","common"),("notify_gold_earned","Notice: Gold Earned","common"),("notify_errand_done","Notice: Errand Done","common"),("notify_party_change","Notice: Party Change","common"),("notify_craft_done","Notice: Craft Done","common"),("notify_item_found","Notice: Item Found","uncommon"),("notify_scout_done","Notice: Scout Back","uncommon"),("notify_quest_done","Notice: Quest Done","uncommon"),("notify_bounty_done","Notice: Bounty Paid","uncommon"),("notify_bounty_failed","Notice: Bounty Lapsed","uncommon"),("notify_raid_survived","Notice: Raid Survived","uncommon"),("notify_level_up","Notice: Level Up","rare"),("notify_achievement","Notice: Deed Earned","rare"),("notify_season_reward","Notice: Season Reward","rare"),("notify_death","Notice: Fallen","rare")]
RECS = [dict(group="notify", key=k, name=n, rarity=r) for k, n, r in REG]
OUT_R = os.path.join(REPO, "renders", "art", "hub15_icons")
def outdirs(group): return [os.path.join(REPO, "assets", "icons", "notify"), os.path.join(REPO, "web", "icons", "notify")]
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

GRASS=(.22,.4,.12); DGRASS=(.15,.3,.09); PINE=(.07,.24,.11); BARK=(.28,.18,.1); ROCK=(.36,.33,.3); DROCK=(.24,.22,.21)
CHAR=(.04,.035,.03); WATER=(.08,.14,.13); REED=(.45,.42,.2); BONE=(.82,.78,.66); EMBER=dict(col=(.6,.12,.03),emit=(.9,.18,.03),es=1.6); ROAD=(.5,.4,.26)
def pine(x,y,s=1.0,col=PINE):
    P("cyl",(x,y,.12*s),(.1*s,.1*s,.24*s),col=BARK,rough=.95)
    for i,(r,z) in enumerate([(.5,.3),(.4,.5),(.28,.7)]): P("cone",(x,y,z*s+.1*s),(r*s*2,r*s*2,.34*s),col=col,rough=.9,r2=.02)
def mound(x,y,r,h,col=GRASS):
    P("sph",(x,y,0),(r*2,r*2,h*2),col=col,rough=.95)


IRONM = dict(col=(.2,.21,.24),metal=.6,rough=.5)
CHALK=(.9,.88,.8); WAX=(.55,.1,.08)
def TM(t): return {1:dict(col=(.36,.24,.12),rough=.9), 2:dict(col=(.22,.23,.26),metal=.6,rough=.5), 3:dict(col=(.95,.74,.2),metal=.85,rough=.3)}[t]
def PAPER(t): return {1:(.58,.5,.34), 2:(.82,.74,.55), 3:(.92,.86,.68)}[t]
def n_general(t):
    P("cube",(0,.12,.06),(.6,.34,.12),**TM(t))
    P("cube",(0,0,.56),(.78,.05,.86),(-10,0,0),col=PAPER(t),rough=.95)
    P("cube",(0,-.03,.56),(.8,.06,.05),(-10,0,0),col=STRAW,rough=.95); P("cube",(0,-.03,.56),(.05,.06,.88),(-10,0,0),col=STRAW,rough=.95)
    P("sph",(0,-.07,.56),(.2,.08,.2),col=WAX,rough=.55)
def n_gold(t):
    P("sph",(0,.05,.3),(.7,.6,.6),col=LEATHER,rough=.9); P("cyl",(0,.05,.62),(.24,.24,.14),col=LEATHER,rough=.9)
    T(.12,.025,(0,.05,.58),col=STRAW,rough=.95)
    for i in range(3): P("cyl",(.52,-.28,.04+.05*i),(.26,.26,.045),**BRONZE)
    P("cyl",(-.5,-.3,.03),(.26,.26,.045),rot=(0,0,0),**BRONZE)
def n_errand(t):
    P("cube",(0,0,.55),(.82,.08,1.0),**TM(t))
    for i in range(4): P("cube",(-.3+.2*i,-.05,.3),(.05,.02,.3),col=CHALK,rough=.9)
    rod((-.25,-.05,.8),(-.08,-.05,.62),.04,col=CHALK,rough=.9); rod((-.08,-.05,.62),(.28,-.05,1.0),.04,col=CHALK,rough=.9)
def n_party(t):
    P("cube",(0,0,.07),(.6,.5,.14),col=STONE,rough=.9)
    P("cyl",(0,0,.65),(.14,.14,1.2),**TM(t))
    P("cube",(.34,-.09,1.0),(.62,.06,.24),**TM(t)); P("cone",(.74,-.09,1.0),(.24,.24,.18),(0,90,0),r2=.02,**TM(t))
    P("cube",(-.34,-.09,.7),(.62,.06,.24),**TM(t)); P("cone",(-.74,-.09,.7),(.24,.24,.18),(0,-90,0),r2=.02,**TM(t))
def n_craft(t):
    anvil(0,0,.9,dict(col=(.3,.3,.32),metal=.4,rough=.8)); hammer(.55,-.3,.08,(0,-30,0),s=.85)
def n_item(t):
    chest(0,0,0,OAK)
    P("sph",(0,-.02,.52),(.16,.16,.16),col=(.4,.85,.95),emit=(.3,.8,.95),es=5)
    P("cyl",(.3,-.25,.03),(.14,.14,.04),**GOLD); P("cyl",(-.3,-.25,.03),(.14,.14,.04),**GOLD)
def n_scout(t):
    top=(0,.15,.9)
    for x,y in [(-.35,.4),(.35,.4),(0,-.25)]: rod((x,y,0),top,.025,col=WOOD,rough=.9)
    rod((-.4,-.05,.82),(.45,.25,1.02),.07,**BRASS); rod((.4,.23,1.0),(.65,.3,1.08),.1,**BRASS)
    P("cyl",(.1,-.5,.15),(.28,.28,.8),(0,90,0),col=(.85,.78,.58),rough=.95)
    for dx in (-.4,.6): P("cyl",(dx,-.5,.15),(.34,.34,.05),(0,90,0),col=WOOD,rough=.9)
def n_quest(t):
    P("cone",(0,0,.12),(.6,.6,.24),col=STONE,rough=.9,r2=.15)
    rod((0,0,.1),(0,0,1.3),.05,col=WOOD,rough=.9)
    P("cube",(.26,0,1.05),(.5,.04,.36),col=RED,rough=.9); P("sph",(0,0,1.34),(.14,.14,.14),**BRASS)
def _board2(): 
    P("cube",(-.1,0,.52),(.8,.07,.9),col=OAK,rough=.9)
def n_bdone(t):
    _board2(); P("cube",(-.1,-.05,.58),(.48,.02,.58),col=PAPER(2),rough=.95)
    for i in range(3): P("cube",(-.1,-.065,.76-.1*i),(.3,.005,.035),col=INK,rough=.9)
    P("cyl",(-.1,-.065,.38),(.2,.2,.02),(90,0,0),col=WAX,rough=.55)
    P("sph",(.5,-.25,.2),(.4,.34,.34),col=LEATHER,rough=.9)
    for i in range(3): P("cyl",(.5,-.62,.04+.045*i),(.2,.2,.04),**GOLD)
def n_bfail(t):
    _board2(); P("cube",(-.2,-.05,.55),(.46,.02,.56),(0,38,0),col=PAPER(2),rough=.95)
    P("cyl",(-.3,-.08,.9),(.06,.06,.04),(90,0,0),**RUST)
    P("cube",(.5,-.3,.02),(.26,.2,.01),(0,0,30),col=PAPER(1),rough=.95)
def n_raid(t):
    for x,h,r in [(-.5,.9,0),(0,1.1,0),(.5,.7,22)]: P("cone",(x,.15,h/2),(.18,.18,h),(0,r,0),col=BARK,rough=.95,r2=.02)
    P("cyl",(.0,-.2,.5),(.62,.62,.07),(90,0,0),col=RED,rough=.85); T(.31,.025,(0,-.24,.5),(90,0,0),**IRONM)
    P("sph",(0,-.27,.5),(.16,.1,.16),**IRONM)
    rod((.38,-.55,.14),(.12,-.2,.58),.02,col=WOOD,rough=.9); rod((-.35,-.5,.12),(-.15,-.2,.62),.02,col=WOOD,rough=.9)
def n_level(t):
    P("cube",(0,0,.08),(1.0,.6,.16),col=STONE,rough=.9); P("cube",(0,0,.22),(.7,.46,.12),col=STONE,rough=.9)
    P("cyl",(0,0,.7),(.17,.17,.9),**GOLD); P("cone",(0,0,1.3),(.56,.56,.5),r2=.0,**GOLD)
def n_achieve(t):
    P("cube",(0,0,.07),(.6,.42,.14),col=OAK,rough=.9); P("cyl",(0,0,.32),(.1,.1,.36),**GOLD)
    P("cone",(0,0,.78),(.8,.8,.55),(180,0,0),r2=.06,**GOLD)
    for sg in (-1,1): T(.15,.028,(sg*.4,0,.8),(90,0,0),**GOLD)
    P("sph",(0,-.35,.8),(.1,.07,.1),col=(.7,.1,.1),emit=(.9,.1,.1),es=3)
def n_season(t):
    P("cube",(0,.1,.05),(.55,.45,.1),col=OAK,rough=.9); P("cyl",(0,.12,.4),(.07,.07,.8),col=WOOD,rough=.9)
    T(.42,.1,(0,0,.64),(90,0,0),col=(.22,.38,.12),rough=.95)
    for k in range(6):
        a=math.radians(60*k+20); P("sph",(.42*math.cos(a),-.04,.64+.42*math.sin(a)),(.13,.13,.13),col=(.7,.1,.08),rough=.6)
    P("cube",(-.07,-.12,.14),(.1,.03,.36),(0,14,0),col=RED,rough=.9); P("cube",(.07,-.12,.14),(.1,.03,.36),(0,-14,0),col=RED,rough=.9)
    P("sph",(0,-.14,.28),(.14,.08,.14),**GOLD)
def n_death(t):
    P("sph",(0,.4,.05),(.8,1.0,.2),col=(.2,.14,.08),rough=1.0)
    P("cube",(0,0,.38),(.6,.2,.76),col=(.38,.38,.4),rough=.95); P("cyl",(0,0,.76),(.6,.6,.2),(90,0,0),col=(.38,.38,.4),rough=.95)
    P("cube",(0,-.105,.62),(.07,.01,.34),col=DKSTONE,rough=1.0); P("cube",(0,-.105,.68),(.24,.01,.07),col=DKSTONE,rough=1.0)
    P("sph",(.55,-.25,.17),(.34,.3,.3),col=CLOTH,rough=.95); candle(-.5,.0)

def mk(fn, t):
    def f(): fn(t)
    return f
BUILD = dict(notify_general=mk(n_general,1),notify_gold_earned=mk(n_gold,1),notify_errand_done=mk(n_errand,1),notify_party_change=mk(n_party,1),notify_craft_done=mk(n_craft,1),notify_item_found=mk(n_item,2),notify_scout_done=mk(n_scout,2),notify_quest_done=mk(n_quest,2),notify_bounty_done=mk(n_bdone,2),notify_bounty_failed=mk(n_bfail,2),notify_raid_survived=mk(n_raid,2),notify_level_up=mk(n_level,3),notify_achievement=mk(n_achieve,3),notify_season_reward=mk(n_season,3),notify_death=mk(n_death,3))
RIM = {"common": (.3,.3,.32), "uncommon": (.62,.38,.18), "rare": (.78,.8,.84), "very rare": (.95,.72,.2), "legendary": (.95,.72,.2)}
EARTH = {"notify": (.2,.16,.1)}
GROW = {"notify_item_found": 1.45, "notify_craft_done": 1.3, "notify_quest_done": 1.15}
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
    print("HUB15_DONE icons", len(report))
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
    print("HUB15_DONE views", keys)
