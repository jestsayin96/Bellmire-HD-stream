"""hubicons14.py - BOUNTY BOARD (System 28): 13 icons, one per bounty.gd CATALOGUE entry. Wear rule: tier tracks the notice - tier 1 is torn paper on a bare wooden post with wood and bone, tier 2 is clean paper, iron nails and a red wax seal, tier 3 is a cut-stone post, gilt border and a gold seal. No figures; the notice and what the bounty is about.
Framework of hubicons13.py. Run:
  blender -b -noaudio -P hubicons14.py -- <repo> <icons|views> [key,key]
"""
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector
argv = sys.argv[sys.argv.index("--")+1:]
REPO = argv[0]; MODE = argv[1] if len(argv) > 1 else "icons"
ONLY = argv[2].split(",") if len(argv) > 2 else None
REG = [("bounty_slay_ten","Bounty: Pest Control","common"),("bounty_slay_fifty","Bounty: Dungeon Sweep","uncommon"),("bounty_slay_hundred","Bounty: Beast Breaker","rare"),("bounty_clear_three","Bounty: Shallow Diver","common"),("bounty_clear_ten","Bounty: Depths Walker","uncommon"),("bounty_clear_thirty","Bounty: Underking","rare"),("bounty_errand_five","Bounty: Willing Worker","common"),("bounty_errand_twenty","Bounty: Town Hand","uncommon"),("bounty_craft_five","Bounty: Forge Starter","common"),("bounty_craft_twenty","Bounty: Workshop Regular","uncommon"),("bounty_scout_three","Bounty: Wide Eyes","common"),("bounty_scout_ten","Bounty: Trailblazer","uncommon"),("bounty_streak_five","Bounty: Faithful","common")]
RECS = [dict(group="bounty", key=k, name=n, rarity=r) for k, n, r in REG]
OUT_R = os.path.join(REPO, "renders", "art", "hub14_icons")
def outdirs(group): return [os.path.join(REPO, "assets", "icons", "bounty"), os.path.join(REPO, "web", "icons", "bounty")]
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

def board(t):
    # the notice. Wear tracks tier: 1 torn paper on a bare wooden post; 2 clean paper, iron nails, red wax; 3 cut-stone post, gilt border, gold seal.
    if t == 3: P("cube",(-.52,0,.62),(.16,.16,1.24),col=STONE,rough=.9)
    else: P("cyl",(-.52,0,.6),(.12,.12,1.2),col=(WOOD if t==1 else OAK),rough=.9,verts=10)
    paper = {1:(.58,.5,.34), 2:(.82,.74,.55), 3:(.92,.86,.68)}[t]
    tilt = 9 if t == 1 else 0
    P("cube",(-.52,-.1,.86),(.44 if t==1 else .5,.02,.46 if t==1 else .58),(0,tilt,0),col=paper,rough=.95)
    for i in range(3 if t==1 else 4): P("cube",(-.52,-.115,.98-.1*i),(.3 if i%2==0 else .22,.005,.03),(0,tilt,0),col=INK,rough=.9)
    if t == 1:
        P("cube",(-.42,-.112,.7),(.14,.006,.12),(0,0,0),col=(.45,.37,.24),rough=1.0)
    elif t == 2:
        for dx in (-.2,.2): P("cyl",(-.52+dx,-.12,1.1),(.04,.04,.03),(90,0,0),**IRONM)
        P("sph",(-.52,-.12,.64),(.1,.1,.04),col=RED,rough=.6)
    else:
        for dx in (-.26,.26): P("cube",(-.52+dx,-.115,.86),(.03,.01,.6),**GOLD)
        for dz in (-.3,.3): P("cube",(-.52,-.115,.86+dz),(.52,.01,.03),**GOLD)
        P("sph",(-.52,-.125,.62),(.12,.12,.05),**GOLD)
IRONM = dict(col=(.2,.21,.24),metal=.6,rough=.5)
def e_pest():
    rod((.1,-.2,.05),(.5,-.2,.75),.05,col=WOOD,rough=.9); P("sph",(.52,-.2,.8),(.2,.2,.2),col=OAK,rough=.9)
    for i,(x,y,r) in enumerate([(.1,.1,20),(.4,.2,-30),(.15,.35,70)]): P("cyl",(x,y,.04),(.07,.07,.3),(0,90,r),col=BONE,rough=.85)
def e_sweep():
    P("cube",(.3,-.1,.62),(.09,.02,.8),**STEEL); P("cube",(.3,-.1,1.04),(.42,.05,.07),**IRONM); P("cyl",(.3,-.1,1.14),(.06,.06,.16),col=LEATHER,rough=.9); P("sph",(.3,-.1,1.24),(.09,.09,.09),**IRONM)
    for x,y,s in [(-.0,.15,.18),(.55,.1,.15),(.3,.3,.16),(.2,-.35,.12)]: P("ico",(x,y,.09),(s*2,s*2,s*1.3),col=BONE,rough=.85)
    P("cyl",(.3,-.1,.03),(.5,.5,.05),col=(.3,.24,.14),rough=1.0)
def e_breaker():
    P("sph",(.22,-.1,.38),(.55,.5,.46),col=BONE,rough=.8); P("cube",(.22,-.3,.16),(.34,.2,.2),col=BONE,rough=.8)
    for dx in (-.1,.1): P("sph",(.22+dx,-.34,.4),(.14,.1,.15),col=INK,rough=1.0)
    P("cube",(.22,-.36,.3),(.05,.04,.1),col=INK,rough=1.0)
    for sg in (-1,1):
        P("cone",(.22+sg*.36,-.1,.62),(.14,.14,.5),(0,sg*35,0),col=(.66,.68,.72),metal=.8,rough=.35,r2=.01)
    P("sph",(.22,-.38,.62),(.1,.06,.1),**GOLD)
def e_shallow():
    P("cyl",(.2,0,.03),(.9,.9,.06),col=INK,rough=1.0)
    for x in (.0,.4): rod((x,.1,0),(x+.03,.1,1.0),.03,col=WOOD,rough=.9)
    for z in (.2,.45,.7,.92): P("cube",(.2,.1,z),(.4,.04,.04),col=WOOD,rough=.9)
    P("cyl",(.2,.1,.02),(.95,.95,.03),col=(.3,.2,.1),rough=1.0)
def e_depths():
    for i in range(4): P("cube",(.1+.22*i,.1,.07+.12*i),(.24,.7,.14+.24*i),col=ROCK,rough=.95)
    rod((-.1,-.3,0),(-.1,-.3,1.0),.025,col=IRONM["col"],metal=.6,rough=.5); rod((-.1,-.3,1.0),(.15,-.3,1.0),.025,col=IRONM["col"],metal=.6,rough=.5)
    P("cube",(.15,-.3,.9),(.14,.14,.2),**IRONM); P("sph",(.15,-.3,.9),(.1,.1,.14),col=(1,.8,.35),emit=(1,.75,.25),es=6)
def e_underking():
    T(.38,.09,(.2,0,.09),col=STONE,rough=.95); P("cyl",(.2,0,.04),(.7,.7,.06),col=INK,rough=1.0)
    T(.26,.05,(.2,0,.5),**GOLD)
    for i in range(5):
        a=math.radians(72*i); P("cone",(.2+.26*math.cos(a),.26*math.sin(a),.64),(.1,.1,.26),col=GOLD["col"],metal=.85,rough=.3,r2=.0)
    P("sph",(.2,-.28,.62),(.07,.07,.07),col=(.7,.1,.1),emit=(.9,.1,.1),es=3)
def e_willing():
    P("cyl",(.2,0,.17),(.56,.56,.34),col=STRAW,rough=.95)
    T(.24,.025,(.2,0,.4),rot=(90,0,0),col=STRAW,rough=.95)
    for x,y in [(.1,0),(.3,.05),(.2,-.12)]: P("ico",(x,y,.36),(.26,.2,.16),col=(.7,.5,.22),rough=.9)
def e_townhand():
    P("cube",(.2,0,.3),(.9,.55,.1),col=OAK,rough=.9)
    for dy in (-.3,.3): P("cyl",(.1,dy,.22),(.44,.44,.07),(90,0,0),col=WOOD,rough=.9); P("cyl",(.1,dy,.22),(.1,.1,.09),(90,0,0),**IRONM)
    rod((.65,-.2,.3),(1.0,-.2,.5),.025,col=WOOD,rough=.9); rod((.65,.2,.3),(1.0,.2,.5),.025,col=WOOD,rough=.9)
    P("cube",(.05,-.05,.5),(.32,.3,.3),col=STRAW,rough=.9); P("cube",(.4,.05,.45),(.28,.26,.2),col=OAK,rough=.9)
    P("sph",(.25,.0,.78),(.28,.24,.26),col=CLOTH,rough=.95)
def e_forge_start():
    anvil(.2,0,.7,dict(col=(.3,.3,.32),metal=.4,rough=.8)); hammer(.2,-.3,.05,(0,80,0),s=.8)
    P("sph",(.3,.3,.06),(.14,.12,.1),col=(.2,.2,.2),rough=1.0)
def e_workshop():
    anvil(.2,0,1.0,dict(col=(.46,.47,.52),metal=.85,rough=.28)); hammer(.55,-.25,.08,(0,-20,0),s=.9)
    P("cube",(.1,0,.5),(.22,.1,.08),**BRASS)
    for x,y in [(.55,.3),(.7,.15)]: P("cube",(x,y,.05),(.2,.07,.07),**BRASS)
def e_wide_eyes():
    P("cyl",(.2,-.15,.14),(.2,.2,.62),(0,90,12),col=CLOTH,rough=.95)
    for dx in (-.3,.3): P("cyl",(.2+dx,-.15+dx*.05,.14),(.22,.22,.04),(0,90,12),col=(.5,.4,.25),rough=.95)
    rod((.7,.15,0),(.45,.1,.95),.025,col=WOOD,rough=.9)
    P("cube",(.1,.25,.04),(.34,.04,.01),(0,0,30),col=FEATH,rough=.95)
def e_trailblazer():
    top=(.2,0,.78)
    for x,y in [(-.1,.25),(.5,.25),(.2,-.35)]: rod((x,y,0),top,.02,col=WOOD,rough=.9)
    rod((-.05,-.12,.74),(.58,.12,.96),.06,**BRASS); rod((.5,.09,.93),(.68,.15,1.0),.04,**BRASS)
    rod((-.05,-.12,.74),(-.12,-.14,.72),.045,col=LEATHER,rough=.9)
    P("sph",(.7,.16,1.0),(.08,.08,.08),col=(.7,.85,.95),metal=.2,rough=.05)
def e_faithful():
    P("cube",(.2,0,.03),(1.0,.22,.06),**IRONM)
    for i in range(5): candle(-.15+i*.2,.06)

def mk(fn, t):
    def f(): board(t); fn()
    return f
BUILD = dict(bounty_slay_ten=mk(e_pest,1),bounty_slay_fifty=mk(e_sweep,2),bounty_slay_hundred=mk(e_breaker,3),bounty_clear_three=mk(e_shallow,1),bounty_clear_ten=mk(e_depths,2),bounty_clear_thirty=mk(e_underking,3),bounty_errand_five=mk(e_willing,1),bounty_errand_twenty=mk(e_townhand,2),bounty_craft_five=mk(e_forge_start,1),bounty_craft_twenty=mk(e_workshop,2),bounty_scout_three=mk(e_wide_eyes,1),bounty_scout_ten=mk(e_trailblazer,2),bounty_streak_five=mk(e_faithful,1))
RIM = {"common": (.3,.3,.32), "uncommon": (.62,.38,.18), "rare": (.78,.8,.84), "very rare": (.95,.72,.2), "legendary": (.95,.72,.2)}
EARTH = {"bounty": (.2,.16,.1)}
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
    print("HUB14_DONE icons", len(report))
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
    print("HUB14_DONE views", keys)
