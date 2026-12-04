"""matfishicons.py - 38 named things nobody had drawn: the 17 MATERIALS (materials.json) and the 21
river-catch items (fishing.json: 7 fish, 7 junk, 7 treasure). Built from primitives, one builder each, framed by
their own bounds (ortho camera fitted to the world bbox, so nothing can clip), set on a small plinth whose rim metal
is the item's rarity and whose earth is its family. Run:
  blender -b -noaudio -P matfishicons.py -- <repo> <icons|views> [key,key]
"""
import bpy, sys, os, json, math, re
import numpy as np
from mathutils import Vector
argv = sys.argv[sys.argv.index("--")+1:]
REPO = argv[0]; MODE = argv[1] if len(argv) > 1 else "icons"
ONLY = argv[2].split(",") if len(argv) > 2 else None
def L(n): return json.load(open(os.path.join(REPO, "data", n + ".json"), encoding="utf-8"))
def slug(n):
    s = re.sub(r"[^a-z0-9]+", "_", n.lower()).strip("_")
    return s[4:] if s.startswith("the_") else s
RECS = []
for k, v in L("materials")["materials"].items():
    RECS.append(dict(group="materials", key=k, name=v["name"], rarity=v["rarity"]))
for v in L("fishing")["items"]:
    RECS.append(dict(group=v["cat"], key=slug(v["name"]), name=v["name"], rarity=v["rarity"]))
assert len(RECS) == 38, len(RECS)
OUT_R = os.path.join(REPO, "renders", "art", "matfish_icons")
DIRS = {"materials": "materials", "fish": "fishing", "junk": "fishing", "treasure": "fishing"}
def outdirs(group):
    return [os.path.join(REPO, "assets", "icons", DIRS[group]), os.path.join(REPO, "web", "icons", DIRS[group])]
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

BONE = (.86, .8, .64)
# ---------------- materials ----------------
def iron_ore():
    for loc, sc, rot in [((0,0,.22),(.62,.52,.46),(0,0,20)), ((.42,.16,.15),(.4,.36,.3),(10,0,50)), ((-.38,-.12,.14),(.36,.4,.28),(0,10,80)), ((.05,-.3,.1),(.28,.26,.2),(0,0,0))]:
        P("ico", loc, sc, rot, col=(.36,.17,.12), rough=.85)
    for loc in [(.12,-.22,.36),(-.12,-.32,.2),(.5,-.05,.18),(-.42,-.28,.2)]:
        P("ico", loc, (.1,.08,.08), col=(.75,.32,.1), rough=.5, metal=.5)
def timber():
    for x, z in [(-.22,.2),(.22,.2),(0,.54)]:
        P("cyl", (x,0,z), (.4,.4,.95), (90,0,0), col=(.3,.19,.1), rough=.9)
        P("cyl", (x,-.475,z), (.34,.34,.03), (90,0,0), col=(.78,.6,.36), rough=.8)
        P("cyl", (x,-.49,z), (.14,.14,.02), (90,0,0), col=(.6,.4,.2), rough=.8)
def tanned_hide():
    P("cube", (0,0,.04), (1.05,.8,.07), (0,0,0), col=(.5,.31,.16), rough=.85)
    P("cube", (.05,.02,.11), (.9,.7,.07), (0,0,14), col=(.6,.38,.19), rough=.85)
    P("cyl", (-.46,0,.2), (.16,.16,.78), (90,0,8), col=(.42,.25,.12), rough=.85)
    P("cube", (.1,-.02,.16), (.5,.3,.015), (0,0,14), col=(.68,.46,.24), rough=.9)
def reed_bundle():
    import random; r = random.Random(7)
    for i in range(10):
        a = i/10*2*math.pi; rr = .06 + .1*(i % 3)
        P("cyl", (math.cos(a)*rr, math.sin(a)*rr, .52), (.075,.075,1.04+.1*(i%4)/4), (math.degrees(math.sin(a))*4, math.degrees(math.cos(a))*4, 0), col=(.6+.04*(i%3), .58, .28), rough=.7)
    T(.2, .035, (0,0,.36), col=(.35,.2,.1), rough=.8); T(.19, .03, (0,0,.78), col=(.35,.2,.1), rough=.8)
def wool_cloth():
    for i, (z, y, c) in enumerate([(.07,0,(.86,.83,.75)), (.21,6,(.8,.77,.68)), (.35,-5,(.9,.87,.79))]):
        P("cube", (0,0,z), (.95,.72,.14), (0,0,y), col=c, rough=.95)
    P("cube", (0,0,.43), (.95,.1,.02), (0,0,-5), col=(.25,.3,.5), rough=.9)
    P("cube", (0,0,.29), (.7,.62,.015), (0,0,6), col=(.65,.62,.55), rough=.95)
def bone_shard():
    P("cone", (.0,0,.55), (.5,.42,1.1), (0,14,0), col=BONE, rough=.7, r2=.08)
    P("cone", (-.42,-.1,.36), (.36,.3,.72), (0,-38,20), col=(.82,.76,.6), rough=.7, r2=.06)
    P("cone", (.42,.12,.18), (.26,.24,.36), (0,60,-30), col=BONE, rough=.7, r2=.05)
    for loc in [(.05,-.3,.05),(-.15,-.35,.04),(.3,-.28,.04)]: P("ico", loc, (.09,.07,.06), col=BONE, rough=.8)
def guild_steel_ingot():
    for y in (-.22, .22):
        P("cube", (0,y,.11), (.95,.38,.22), col=(.55,.6,.66), metal=.9, rough=.35)
        P("cube", (0,y,.235), (.82,.27,.05), col=(.7,.75,.82), metal=.9, rough=.3)
    P("cube", (0,0,.33), (.38,.95,.22), col=(.55,.6,.66), metal=.9, rough=.35)
    P("cube", (0,0,.455), (.27,.82,.05), col=(.72,.77,.84), metal=.9, rough=.3)
    P("cube", (0,-.05,.485), (.1,.1,.02), col=(.2,.3,.5), metal=.4, rough=.5)
def bell_bronze():
    BR = dict(col=(.72,.45,.14), metal=.85, rough=.32)
    P("cone", (0,0,.34), (.72,.72,.64), r2=.22, **BR)
    T(.36, .05, (0,0,.03), **BR); P("cyl", (0,0,.7), (.16,.16,.08), **BR); T(.09, .025, (0,0,.78), (90,0,0), **BR)
    P("sph", (0,0,.04), (.14,.14,.14), col=(.25,.18,.1), metal=.5, rough=.5)
    P("cube", (.08,-.36,.4), (.03,.01,.2), col=(.9,.7,.3), metal=.8, rough=.3)
def hazel_heartwood():
    P("cyl", (0,0,.28), (.58,.58,.98), (90,0,0), col=(.34,.22,.13), rough=.9)
    P("cyl", (0,-.495,.28), (.53,.53,.03), (90,0,0), col=(.82,.55,.32), rough=.8)
    P("cyl", (0,-.51,.28), (.26,.26,.02), (90,0,0), col=(.6,.3,.15), rough=.8)
    P("cyl", (0,-.52,.28), (.1,.1,.02), (90,0,0), col=(.4,.18,.1), rough=.8)
    P("cube", (.1,-.52,.3), (.3,.01,.025), (0,0,20), col=(.3,.14,.08), rough=.9)
    for loc in [(.42,-.34,.07),(.56,-.2,.07)]: P("sph", loc, (.14,.14,.16), col=(.52,.32,.13), rough=.6)
def linen_thread():
    P("cyl", (0,0,.36), (.52,.52,.6), col=(.88,.82,.66), rough=.95)
    for z in (.04, .68): P("cyl", (0,0,z), (.78,.78,.08), col=(.5,.33,.19), rough=.8)
    P("cyl", (0,0,.36), (.56,.56,.08), col=(.8,.74,.58), rough=.95)
    T(.2, .014, (.35,-.45,.06), (0,0,0), col=(.88,.82,.66), rough=.95)
def waxed_cord():
    for i in range(5): T(.3-.01*i, .06, (0,0,.07+.115*i), col=(.58,.42,.15), rough=.3)
    P("cyl", (.4,-.22,.06), (.08,.08,.6), (0,90,-30), col=(.58,.42,.15), rough=.3)
    P("sph", (.62,-.1,.1), (.2,.18,.14), col=(.85,.7,.25), rough=.35)
def ember_coal():
    for loc, sc, rot in [((0,0,.24),(.62,.5,.48),(0,0,20)), ((.4,.1,.16),(.4,.38,.32),(10,0,50)), ((-.36,-.1,.15),(.36,.4,.3),(0,10,80))]:
        P("ico", loc, sc, rot, col=(.05,.045,.045), rough=.9)
    for loc, s in [((.1,-.26,.3),.14),((-.12,-.3,.14),.1),((.42,-.1,.2),.1),((-.4,-.28,.18),.08),((.0,-.2,.5),.08)]:
        P("ico", loc, (s*1.5,s*.6,s), col=(1,.3,.05), emit=(1,.35,.05), es=7, rough=.5)
def lamp_glass():
    P("cyl", (0,0,.06), (.66,.66,.12), col=(.7,.5,.18), metal=.9, rough=.35)
    P("cyl", (0,0,.52), (.5,.5,.8), col=(.7,.86,.92), rough=.05, emit=(.5,.75,.85), es=.7)
    P("cyl", (0,0,.95), (.58,.58,.1), col=(.7,.5,.18), metal=.9, rough=.35)
    P("cyl", (0,0,.4), (.05,.05,.55), col=(.9,.8,.5), emit=(1,.8,.4), es=2)
    P("cube", (.42,-.3,.07), (.1,.06,.03), (0,0,30), col=(.8,.9,.95), emit=(.5,.75,.85), es=.5, rough=.05)
def rune_slate():
    objs0 = len(OBJ)
    P("cube", (0,0,.5), (.82,.15,1.0), col=(.17,.19,.22), rough=.85)
    P("cube", (0,-.0,1.0), (.82,.16,.04), col=(.12,.13,.15), rough=.9)
    for loc, sc in [((0,-.08,.7),(.34,.015,.04)),((-.12,-.08,.55),(.04,.015,.28)),((.12,-.08,.55),(.04,.015,.28)),((0,-.08,.4),(.3,.015,.04)),((0,-.08,.22),(.12,.015,.12))]:
        P("cube", loc, sc, col=(.2,.8,.9), emit=(.2,.9,1), es=6)
    yaw(OBJ[objs0:], 18)
def bellsteel_bar():
    n = len(OBJ)
    P("cube", (0,0,.12), (1.15,.3,.24), col=(.32,.43,.6), metal=.95, rough=.3)
    P("cube", (0,0,.25), (1.0,.22,.05), col=(.5,.62,.8), metal=.95, rough=.25)
    for x in (-.3, .3): P("cube", (x,0,.13), (.1,.34,.28), col=(.7,.45,.15), metal=.9, rough=.35)
    yaw(OBJ[n:], 25); n = len(OBJ)
    P("cube", (.05,0,.36), (1.15,.3,.24), col=(.34,.45,.62), metal=.95, rough=.3)
    P("cube", (.05,0,.49), (1.0,.22,.05), col=(.52,.64,.82), metal=.95, rough=.25)
    for x in (-.25, .35): P("cube", (x,0,.37), (.1,.34,.28), col=(.7,.45,.15), metal=.9, rough=.35)
    yaw(OBJ[n:], -12)
def dragon_tooth():
    P("cyl", (0,0,.13), (.62,.62,.26), col=(.5,.28,.28), rough=.7)
    P("cone", (0,0,.7), (.56,.5,1.1), (0,10,0), col=(.93,.87,.7), rough=.35, r2=.05, emit=(1,.7,.3), es=.25)
    P("cone", (-.08,0,.35), (.6,.54,.5), (0,6,0), col=(.88,.8,.62), rough=.4, r2=.3)
    P("cube", (-.04,-.2,.7), (.03,.02,.7), (0,10,0), col=(.98,.95,.85), rough=.2)
def wyrm_scale():
    P("cone", (.12,.1,.46), (.8,.1,1.0), (-12,0,10), col=(.08,.32,.28), metal=.7, rough=.3, r2=.0)
    P("cone", (-.1,-.04,.5), (.9,.12,1.1), (-14,0,-8), col=(.1,.55,.45), metal=.85, rough=.22, r2=.0, emit=(.1,.8,.6), es=.5)
    P("cube", (-.1,-.12,.5), (.04,.02,.8), (-14,0,-8), col=(.35,.9,.75), metal=.9, rough=.2, emit=(.3,1,.8), es=1)
# ---------------- fish & river-catch ----------------
def fish(Lx, H, body, belly, fin, metal=.2):
    Tn = .5*H; z0 = H*.5 + .12
    P("sph", (0,0,z0), (Lx,Tn,H), col=body, metal=metal, rough=.35)
    P("sph", (0,-.005,z0-H*.2), (Lx*.96,Tn*1.02,H*.5), col=belly, metal=metal, rough=.35)
    P("cube", (-Lx/2-H*.0,0,z0), (H*.62,Tn*.25,H*.62), (0,45,0), col=fin, rough=.5)
    P("cube", (0,0,z0+H*.4), (H*.42,Tn*.2,H*.42), (0,45,0), col=fin, rough=.5)
    P("cube", (Lx*.1,0,z0-H*.4), (H*.28,Tn*.2,H*.28), (0,45,0), col=fin, rough=.5)
    P("sph", (Lx*.34,-Tn*.42,z0+H*.08), (H*.2,H*.12,H*.2), col=(.95,.95,.9), rough=.3)
    P("sph", (Lx*.355,-Tn*.5,z0+H*.08), (H*.11,H*.08,H*.11), col=(.02,.02,.02), rough=.2)
    return z0, Tn
def mud_carp():
    z0, Tn = fish(.98, .52, (.3,.27,.1), (.6,.5,.28), (.25,.22,.1))
    for y in (-.1, .1): P("cyl", (.5,y,z0-.08), (.03,.03,.16), (0,70,0), col=(.4,.35,.15))
    for x in (-.2, 0, .2): P("sph", (x,-Tn*.46,z0+.05), (.09,.02,.07), col=(.4,.36,.14))
def river_perch():
    z0, Tn = fish(.9, .44, (.22,.36,.13), (.72,.7,.33), (.75,.25,.1))
    for x in (-.25,-.1,.05,.2): P("cube", (x,-Tn*.4,z0+.03), (.05,Tn*.2,.28), col=(.05,.12,.05))
def trout():
    z0, Tn = fish(1.05, .42, (.5,.58,.45), (.9,.78,.72), (.5,.45,.35), metal=.35)
    for x, z in [(-.3,.08),(-.15,.12),(0,.06),(.15,.1),(-.05,-.02),(.25,.02),(-.25,-.04)]:
        P("sph", (x,-Tn*.46,z0+z), (.06,.02,.06), col=(.8,.15,.15))
def silver_pike():
    z0, Tn = fish(1.3, .3, (.48,.58,.46), (.82,.85,.78), (.45,.52,.4), metal=.5)
    P("cube", (.72,0,z0-.02), (.26,.1,.07), col=(.4,.48,.38), rough=.4)
    for x in (-.3,-.1,.1): P("cube", (x,-Tn*.42,z0+.05), (.1,.01,.04), col=(.25,.33,.25))
def mountain_char():
    z0, Tn = fish(.92, .42, (.2,.28,.36), (.95,.48,.12), (.9,.45,.12))
    for x, z in [(-.25,.08),(-.05,.12),(.15,.08),(0,-.01),(-.2,-.03)]:
        P("sph", (x,-Tn*.46,z0+z), (.055,.02,.055), col=(.85,.85,.7))
def glowfin_eel():
    n = 11; GL = dict(emit=(.1,.9,.9), es=5)
    for i in range(n):
        t = i/(n-1); x = -.65 + 1.3*t; z = .2 + .16*math.sin(t*math.pi*2.2)
        r = .13 + .06*math.sin(t*math.pi)*(1 if t > .15 else .4)
        P("sph", (x, 0, z), (.2, r*1.05, r*1.05), col=(.07,.11,.14), rough=.3)
        P("cube", (x, 0, z+r*.62), (.12,.02,.09), (0,45,0), col=(.1,.8,.8), **GL)
    P("sph", (.74,-.02,.24+.16*math.sin(math.pi*2.2)), (.24,.17,.15), col=(.07,.11,.14), rough=.3)
    P("sph", (.78,-.14,.33+.16*math.sin(math.pi*2.2)*0), (.06,.04,.06), col=(.2,1,1), emit=(.2,1,1), es=9)
def grinning_carp():
    z0, Tn = fish(1.05, .62, (.88,.7,.3), (.97,.93,.78), (.85,.62,.2), metal=.5)
    P("cube", (.43,-Tn*.44,z0-.08), (.3,.03,.045), (0,0,-4), col=(.12,.03,.03))
    for i in range(6):
        x = .3 + .05*i
        P("cube", (x,-Tn*.5,z0-.045), (.032,.025,.055), col=(.98,.98,.92), rough=.2)
        P("cube", (x,-Tn*.5,z0-.12), (.032,.025,.05), col=(.98,.98,.92), rough=.2)
    P("sph", (0,-Tn*.5,z0+.1), (.25,.02,.2), col=(.95,.85,.45), metal=.8, rough=.25)
def old_boot():
    n = len(OBJ); C = dict(col=(.3,.19,.11), rough=.9)
    P("cyl", (-.15,0,.58), (.38,.34,.6), **C)
    P("cube", (.1,0,.17), (.8,.36,.3), **C)
    P("sph", (.52,0,.17), (.4,.37,.32), **C)
    P("cube", (.1,0,.015), (.95,.4,.05), col=(.13,.09,.06), rough=.95)
    P("cube", (-.38,0,.07), (.2,.4,.12), col=(.13,.09,.06), rough=.95)
    P("cyl", (-.15,0,.89), (.3,.26,.04), col=(.05,.03,.02), rough=.9)
    P("sph", (-.15,-.17,.75), (.22,.05,.12), col=(.2,.38,.15), rough=.95)
    P("sph", (.3,-.19,.28), (.2,.04,.1), col=(.18,.36,.14), rough=.95)
    P("cube", (.3,-.19,.14), (.5,.01,.015), col=(.65,.55,.4), rough=.9)
    yaw(OBJ[n:], 20)
def tangled_line():
    cols = [(.62,.6,.46), (.55,.55,.42), (.7,.65,.5)]
    for i, (M, rot, loc) in enumerate([(.4,(0,0,0),(0,0,.1)),(.36,(70,0,20),(.05,0,.35)),(.32,(20,60,0),(-.1,.05,.42)),(.28,(100,30,40),(.1,-.05,.3)),(.38,(50,100,10),(0,0,.28)),(.22,(0,40,70),(.1,.1,.55))]):
        T(M, .03, loc, rot, col=cols[i % 3], rough=.7)
    P("cyl", (.3,-.25,.1), (.05,.05,.5), (0,90,30), col=(.62,.6,.46), rough=.7)
    T(.1, .025, (.52,-.3,.12), (90,0,30), col=(.6,.6,.64), metal=.9, rough=.35)
    P("cube", (.6,-.3,.12), (.04,.03,.2), (0,0,30), col=(.6,.6,.64), metal=.9, rough=.35)
    P("sph", (-.4,.2,.1), (.16,.16,.16), col=(.8,.15,.1), rough=.5)
def fish_bones():
    B = dict(col=BONE, rough=.75)
    P("cyl", (0,0,.08), (.05,.05,1.0), (0,90,0), **B)
    for i in range(9):
        x = -.4 + .1*i; s = .22 + .12*math.sin(i/8*math.pi)
        P("cyl", (x,-s/2,.08), (.025,.025,s), (90,0,0), **B); P("cyl", (x,s/2,.08), (.025,.025,s), (90,0,0), **B)
    P("sph", (.6,0,.12), (.24,.16,.16), **B)
    P("sph", (.66,-.09,.16), (.07,.04,.07), col=(.05,.04,.03))
    P("cube", (-.58,0,.08), (.18,.03,.2), (0,45,0), **B)
def leaky_bucket():
    P("cone", (0,0,.38), (.76,.76,.76), r2=.5, col=(.34,.26,.17), rough=.9)
    P("cyl", (0,0,.755), (.8,.8,.02), col=(.05,.04,.03), rough=.95)
    for z, M in [(.18,.425),(.56,.47)]: T(M, .03, (0,0,z), col=(.25,.25,.29), metal=.8, rough=.5)
    for x, z in [(-.15,.3),(.12,.42),(.0,.12)]:
        P("sph", (x,-.43-.02*(z-.3)*0,z), (.09,.04,.1), col=(.03,.02,.02))
        P("sph", (x,-.46,z-.18), (.045,.045,.07), col=(.35,.55,.8), emit=(.3,.5,.9), es=1, rough=.1)
    P("cube", (.0,-.46,.02), (.4,.15,.015), col=(.3,.5,.75), emit=(.2,.4,.8), es=.6, rough=.1)
def lily_pad():
    for loc, s, c in [((-.1,.05,.06),(1.05,1.0),(.14,.4,.13)), ((.4,-.15,.12),(.5,.5),(.2,.46,.16))]:
        P("cyl", loc, (s[0], s[1], .06), col=c, rough=.55)
    P("cube", (.6,-.15,.12), (.3,.04,.065), (0,0,10), col=(.3,.24,.14), rough=.9)
    P("cube", (.0,-.38,.075), (.55,.035,.06), (0,0,14), col=(.3,.24,.14), rough=.9)
    for a in range(0, 360, 60):
        r = math.radians(a)
        P("cube", (-.1+math.cos(r)*.22, .05+math.sin(r)*.22, .095), (.4,.015,.01), (0,0,a), col=(.28,.58,.22), rough=.5)
    P("cone", (-.18,.1,.2), (.18,.18,.3), r2=.04, col=(.9,.55,.68), rough=.5)
def old_bone():
    n = len(OBJ); B = dict(col=(.72,.63,.42), rough=.85)
    P("cyl", (0,0,.15), (.15,.15,1.0), (0,90,0), **B)
    for x in (-.5,.5):
        for y in (-.09,.09): P("sph", (x,y,.17), (.22,.2,.22), **B)
    P("sph", (.2,-.08,.11), (.1,.04,.08), col=(.2,.38,.15), rough=.95)
    yaw(OBJ[n:], 25)
def drowned_skull():
    S = dict(col=(.66,.72,.64), rough=.55)
    P("sph", (0,0,.42), (.66,.58,.62), **S)
    P("cube", (0,-.06,.14), (.4,.4,.14), **S)
    P("cube", (0,-.07,.04), (.34,.36,.06), col=(.58,.64,.56), rough=.55)
    for x in (-.15,.15): P("sph", (x,-.26,.46), (.17,.1,.19), col=(.02,.03,.03), rough=.3)
    P("cone", (0,-.3,.33), (.08,.05,.12), (180,0,0), col=(.02,.03,.03), r2=.01)
    for i in range(6): P("cube", (-.15+.06*i,-.27,.14), (.04,.02,.07), col=(.9,.92,.86), rough=.4)
    P("sph", (-.24,-.2,.6), (.2,.08,.1), col=(.14,.34,.18), rough=.95)
    P("sph", (.18,-.24,.2), (.2,.06,.08), col=(.12,.3,.16), rough=.95)
def coin_pouch():
    C = dict(col=(.45,.28,.14), rough=.85)
    P("sph", (0,0,.32), (.72,.64,.64), **C)
    P("cyl", (0,0,.66), (.3,.3,.16), **C)
    T(.15, .03, (0,0,.62), col=(.6,.14,.1), rough=.7)
    P("cone", (0,0,.8), (.34,.3,.22), r2=.12, **C)
    for loc, rot in [((.42,-.3,.04),(0,0,0)), ((.62,.0,.04),(0,0,0)), ((.55,-.2,.08),(0,0,0))]:
        P("cyl", loc, (.26,.26,.04), rot, col=(.95,.72,.15), metal=1, rough=.25)
    P("cyl", (.5,-.46,.2), (.2,.2,.03), (90,0,0), col=(.95,.72,.15), metal=1, rough=.25)
def key(col, metal, rough, fancy=False, emit=None):
    K = dict(col=col, metal=metal, rough=rough)
    if emit: K.update(emit=emit, es=.25)
    n = len(OBJ)
    T(.2, .06, (-.5,0,.07), **K)
    if fancy:
        for a in (0, 120, 240):
            r = math.radians(a); T(.1, .04, (-.5+math.cos(r)*.2, math.sin(r)*.2, .07), **K)
        P("sph", (-.5,0,.12), (.13,.13,.13), col=(.7,.1,.15), rough=.1, emit=(.8,.1,.2), es=.8)
    P("cyl", (0,0,.07), (.085,.085,.85), (0,90,0), **K)
    for x, s in [(.34,.2),(.44,.14)]: P("cube", (x,-.1,.07), (.08,s,.1), **K)
    P("cyl", (-.12,0,.07), (.14,.14,.12), (0,90,0), **K)
    yaw(OBJ[n:], 18)
def rusted_key(): key((.46,.22,.1), .5, .9)
def gilded_key(): key((.95,.7,.14), 1, .22, fancy=True, emit=(1,.7,.2))
def sealed_bottle():
    G = dict(col=(.15,.42,.26), rough=.08, emit=(.05,.25,.12), es=.5)
    P("cyl", (0,0,.34), (.46,.46,.62), **G)
    P("cone", (0,0,.76), (.46,.46,.22), r2=.16, **G)
    P("cyl", (0,0,.98), (.17,.17,.28), **G)
    P("cyl", (0,0,1.14), (.2,.2,.08), col=(.55,.08,.08), rough=.4)
    P("sph", (0,0,1.2), (.24,.24,.16), col=(.6,.09,.08), rough=.35)
    T(.1, .02, (0,0,1.06), col=(.7,.6,.4), rough=.8)
    P("cyl", (0,-.2,.34), (.14,.14,.4), (0,0,0), col=(.88,.82,.6), rough=.9)
    P("cube", (.0,-.235,.34), (.1,.01,.3), col=(.88,.82,.6), rough=.9)
def silver_chalice():
    S = dict(col=(.8,.82,.88), metal=1, rough=.22)
    P("cyl", (0,0,.04), (.56,.56,.08), **S); P("cone", (0,0,.12), (.52,.52,.12), r2=.14, **S)
    P("cyl", (0,0,.34), (.1,.1,.4), **S); P("sph", (0,0,.38), (.22,.22,.15), **S)
    P("cone", (0,0,.7), (.64,.64,.5), (180,0,0), r2=.22, **S)
    T(.32, .03, (0,0,.95), **S)
    P("cyl", (0,0,.92), (.58,.58,.03), col=(.35,.05,.1), rough=.3)
    for a in (0,120,240):
        r = math.radians(a); P("sph", (math.cos(r)*.2, math.sin(r)*.2, .62), (.07,.07,.07), col=(.8,.1,.2), rough=.1, emit=(.8,.1,.2), es=.6)
def sunken_chest():
    W = dict(col=(.2,.14,.09), rough=.95); I = dict(col=(.22,.23,.26), metal=.8, rough=.55)
    P("cube", (0,0,.22), (1.0,.62,.44), **W)
    P("cyl", (0,0,.44), (.62,.62,.98), (0,90,0), **W)
    for x in (-.3,.3):
        P("cube", (x,0,.22), (.1,.66,.46), **I); P("cyl", (x,0,.44), (.66,.66,.1), (0,90,0), **I)
    P("cube", (0,-.32,.42), (.14,.05,.18), col=(.9,.7,.2), metal=1, rough=.3)
    for loc, s in [((.45,-.28,.46),.1),((-.48,-.26,.12),.13),((.1,-.33,.08),.08),((-.2,-.33,.55),.09),((.35,-.3,.72),.08)]:
        P("ico", loc, (s,s,s*.7), col=(.72,.72,.66), rough=.9)
    for x, h in [(-.35,.5),(-.2,.38),(.5,.3)]:
        P("cyl", (x,-.34,.2), (.035,.035,h), (0,0,0), col=(.14,.34,.16), rough=.9)
    for loc in [(.62,-.3,.025),(.75,-.1,.025),(.55,-.45,.025)]:
        P("cyl", loc, (.16,.16,.03), col=(.95,.72,.15), metal=1, rough=.25)
def scar_glass_shard():
    G = dict(col=(.12,.04,.22), rough=.05, emit=(.55,.1,.95), es=1.6)
    for loc, sc, rot in [((0,0,.55),(.34,.3,1.1),(0,6,0)), ((-.3,.05,.34),(.28,.24,.7),(0,-28,15)), ((.32,-.08,.3),(.26,.22,.62),(0,30,-20)), ((.1,-.28,.2),(.2,.18,.4),(-50,10,0)), ((-.12,.28,.2),(.18,.16,.4),(40,-12,0))]:
        P("cone", loc, sc, rot, r2=.0, verts=6, **G)
    P("cone", (0,-.06,.5), (.12,.08,.9), (0,6,0), r2=.0, verts=6, col=(.8,.5,1), emit=(.9,.5,1), es=3, rough=.05)
BUILD = {k: v for k, v in dict(
    iron_ore=iron_ore, timber=timber, tanned_hide=tanned_hide, reed_bundle=reed_bundle, wool_cloth=wool_cloth, bone_shard=bone_shard,
    guild_steel_ingot=guild_steel_ingot, bell_bronze=bell_bronze, hazel_heartwood=hazel_heartwood, linen_thread=linen_thread,
    waxed_cord=waxed_cord, ember_coal=ember_coal, lamp_glass=lamp_glass, rune_slate=rune_slate, bellsteel_bar=bellsteel_bar,
    dragon_tooth=dragon_tooth, wyrm_scale=wyrm_scale, mud_carp=mud_carp, river_perch=river_perch, bellmire_trout=trout,
    silver_pike=silver_pike, mountain_char=mountain_char, glowfin_eel=glowfin_eel, grinning_carp=grinning_carp,
    old_boot=old_boot, tangled_line=tangled_line, fish_bones=fish_bones, leaky_bucket=leaky_bucket, lily_pad=lily_pad,
    old_bone=old_bone, drowned_skull=drowned_skull, coin_pouch=coin_pouch, rusted_key=rusted_key, sealed_bottle=sealed_bottle,
    silver_chalice=silver_chalice, gilded_key=gilded_key, sunken_chest=sunken_chest, scar_glass_shard=scar_glass_shard).items()}
missing = [r["key"] for r in RECS if r["key"] not in BUILD]
assert not missing, "NO BUILDER FOR " + str(missing)
RIM = {"common": (.3,.3,.32), "uncommon": (.62,.38,.18), "rare": (.78,.8,.84), "very rare": (.95,.72,.2), "legendary": (.95,.72,.2)}
EARTH = {"materials": (.2,.15,.1), "fish": (.17,.22,.26), "junk": (.13,.17,.12), "treasure": (.3,.25,.15)}
GROW = dict(silver_pike=1.35, fish_bones=1.77, old_bone=1.55, rusted_key=1.99, gilded_key=1.9, scar_glass_shard=1.41, bone_shard=1.1, iron_ore=1.16, reed_bundle=1.07, bell_bronze=1.06, waxed_cord=1.02, ember_coal=1.2, dragon_tooth=1.13, mud_carp=1.12, river_perch=1.28, bellmire_trout=1.25, mountain_char=1.3, glowfin_eel=1.26, grinning_carp=1.06, tangled_line=1.06, lily_pad=1.09, drowned_skull=1.14, coin_pouch=1.04, sealed_bottle=1.13, silver_chalice=1.24)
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
        cols = 7; rows = []
        while len(imgs) % cols: imgs.append(np.full((128,128,4), 1.0, np.float32))
        for r in reversed(range(len(imgs)//cols)): rows.append(np.concatenate(imgs[r*cols:(r+1)*cols], axis=1))
        save(np.concatenate(rows, axis=0), os.path.join(OUT_R, "_contact_sheet.png"))
    assert not FAIL, "GATE: " + " | ".join(FAIL)
    print("MATFISH_DONE icons", len(report))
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
    print("MATFISH_DONE views", keys)
