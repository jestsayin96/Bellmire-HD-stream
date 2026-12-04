"""hubicons23.py - SPECIALIZE (hub_specialize_text, Paths of the Trade): 8 icons - the fork, gate ajar, gate barred, the chosen track, the stake, the grown-over path, the three-arm signpost, the path ledger. Derived from hubicons22.py (framework). Wear tracks state: open gate swung wide, locked gate barred and chained with a wax mark, old path grown over. Wear tracks state: the same door at every standing - shut, ajar, open with a loaf on the step, key on the peg, a cup at the hearth; cold is ash and shutters, hostile is a barred door with a wax mark. No figures, the thing itself. Framework of hubicons19.py. Run: blender -b -noaudio -P hubicons20.py -- <repo> <icons|views> [key,key]"""
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector
argv = sys.argv[sys.argv.index("--")+1:]
REPO = argv[0]; MODE = argv[1] if len(argv) > 1 else "icons"
ONLY = argv[2].split(",") if len(argv) > 2 else None
REG = [("spec_fork","Paths: The Fork, Two Ways Parting","common","specialize"),("spec_list","Paths for Your Class, Three-Arm Signpost","common","specialize"),
 ("spec_open","Path Open, Gate Standing Ajar","common","specialize"),("spec_locked","Path Locked, Gate Barred and Chained","common","specialize"),
 ("spec_chosen","Path Chosen, Cairn and Worn Track","uncommon","specialize"),("spec_confirm","Take This Path, Stake and Mallet","uncommon","specialize"),
 ("spec_ledger","The Path Ledger, Book on the Lectern","uncommon","specialize"),("spec_respec","Respec, Old Path Grown Over","rare","specialize")]
RECS = [dict(group=g, key=k, name=n, rarity=r) for k, n, r, g in REG]
OUT_R = os.path.join(REPO, "renders", "art", "hub23_icons")
def outdirs(group): return [os.path.join(REPO, "assets", "icons", group), os.path.join(REPO, "web", "icons", group)]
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

SWORD_STEEL=dict(col=(.66,.68,.72),metal=.8,rough=.35)

HEMP=(.62,.52,.3); CANVAS=(.78,.7,.5); REDC=(.55,.12,.1)
def pips(x,y,z,n,s,rz=0):
    lay={1:[(0,0)],2:[(-1,-1),(1,1)],3:[(-1,-1),(0,0),(1,1)],4:[(-1,-1),(-1,1),(1,-1),(1,1)],5:[(-1,-1),(-1,1),(1,-1),(1,1),(0,0)],6:[(-1,-1),(-1,0),(-1,1),(1,-1),(1,0),(1,1)]}[n]
    c,sn=math.cos(math.radians(rz)),math.sin(math.radians(rz))
    for px,py in lay:
        u,v=px*s*.28,py*s*.28
        P("sph",(x+u*c-v*sn,y+u*sn+v*c,z+s+.004),(s*.22,s*.22,s*.12),col=INK,rough=.5)
def die(x,y,z,n,rz=0,s=.3):
    P("cube",(x,y,z+s/2),(s,s,s),(0,0,rz),col=CHALK,rough=.55)
    pips(x,y,z,n,s,rz)
def table(t,w=1.3,z=.5):
    m=TM(t) if t<3 else dict(col=OAK,rough=.8)
    P("cube",(0,0,z),(w,.62,.07),**m)
    for sx in (-1,1):
        rod((sx*(w/2-.1),-.22,z-.03),(sx*(w/2-.02),.22,.02),.03,**m)
        rod((sx*(w/2-.1),.22,z-.03),(sx*(w/2-.02),-.22,.02),.03,**m)
    if t==3:
        for sx in (-1,1): P("cube",(sx*(w/2-.15),0,z+.0),(.05,.64,.09),**IRONM)
def loaf(x,y,z,s=1.0): P("sph",(x,y,z+.08*s),(.3*s,.17*s,.15*s),col=(.62,.4,.16),rough=.9)
def jug(x,y,z,col=(.45,.25,.14),s=1.0):
    P("cyl",(x,y,z+.11*s),(.17*s,.17*s,.22*s),col=col,rough=.8); P("cyl",(x,y,z+.25*s),(.09*s,.09*s,.08*s),col=col,rough=.8)
def apples(x,y,z,col=(.6,.12,.08)):
    for dx,dy,k in ((-.06,0,1),(.06,.02,1),(0,-.06,1.05)): P("sph",(x+dx,y+dy,z+.06),(.11*k,.11*k,.11*k),col=col,rough=.6)

def horn(x,z,rot=0,col=(.82,.76,.6)):
    for i in range(7):
        a=i/6; P("cone",(x+a*.5,0,z+math.sin(a*2.2)*.1),(.1+a*.26,.1+a*.26,.2),(0,90-10*a,0),col=col,rough=.55,r2=.03+a*.1)
    T(.04,.012,(x,0,z),rot=(0,90,0),col=IRON,metal=.6,rough=.5)
def shield(x,y,z,tier=1,rot=(0,0,0),tilt=0):
    cols={1:(.36,.24,.12),2:(.5,.12,.1),3:(.6,.14,.1)}
    P("cyl",(x,y,z),(.55,.55,.06),(90+tilt,0,rot[2]),col=cols[tier],rough=.85)
    P("sph",(x,y-.04,z),(.16,.1,.16),**(IRONM if tier<3 else GOLD))
    T(.27,.022,(x,y-.01,z),rot=(90+tilt,0,rot[2]),**(IRONM if tier<3 else GOLD))



FISHC=(.46,.52,.56); BELLY=(.86,.83,.7); MUD=(.24,.18,.11); WATERB=dict(col=(.1,.22,.3),rough=.12); FLOOD=dict(col=(.13,.09,.045),rough=.95)
def fish(x,y,z,s=1.0,col=FISHC):
    P("sph",(x,y,z),(.52*s,.17*s,.18*s),col=col,rough=.45)
    P("sph",(x,y-.03*s,z-.04*s),(.42*s,.12*s,.09*s),col=BELLY,rough=.5)
    P("cube",(x+.3*s,y,z),(.1*s,.03*s,.17*s),(0,0,0),col=col,rough=.6)
    P("cube",(x+.02*s,y,z+.12*s),(.16*s,.02*s,.1*s),(0,20,0),col=col,rough=.6)
    P("sph",(x-.2*s,y-.075*s,z+.04*s),(.04*s,.03*s,.04*s),col=INK,rough=.3)
def bankmound(x,y,r=.3,h=.14,col=GRASS): P("sph",(x,y,0),(r*2,r*2,h*2),col=col,rough=.95)
def water(x,y,r,h,**m): P("cyl",(x,y,h/2),(r*2,r*2,h),**(m or WATERB))
def ripple(x,y,z,r): T(r,.012,(x,y,z),col=(.7,.78,.82),rough=.3)
def reeds(x,y,n=4,h=.5,col=REED):
    for i in range(n): P("cone",(x+.03*i-.05,y+(.02 if i%2 else -.02),h/2),(.035,.035,h),(0,(i-n/2)*5,0),col=col,rough=.9,r2=.005)
def stone(x,y,s,top=.14,col=ROCK): P("ico",(x,y,top-s*.3),(s,s*.9,s*.7),col=col,rough=.95)


OLDRD=(.3,.27,.14); NEWST=(.72,.56,.3)
def strip(x1,y1,x2,y2,w=.24,col=ROAD,z=.016):
    dx=x2-x1; dy=y2-y1; L=math.hypot(dx,dy)
    P("cube",((x1+x2)/2,(y1+y2)/2,z),(L,w,.03),(0,0,math.degrees(math.atan2(dy,dx))),col=col,rough=1)
def post(x,y,h=.9,col=WOOD,w=.09): P("cyl",(x,y,h/2),(w,w,h),col=col,rough=.9)
def arm(x,y,z,ang,L=.5,col=OAK):
    c=math.cos(math.radians(ang)); s=math.sin(math.radians(ang))
    P("cube",(x+c*L/2,y+s*L/2,z),(L,.04,.11),(0,0,ang),col=col,rough=.85)
    P("cube",(x+c*(L+.02),y+s*(L+.02),z),(.07,.04,.07),(0,0,ang+45),col=col,rough=.85)
    P("cube",(x+c*L*.55,y+s*L*.55-0,z+.0),(.13,.045,.025),(0,0,ang),col=CHALK,rough=.9)
def cloth(x,y,z,col=REDC): P("cube",(x+.05,y,z),(.1,.015,.12),(0,0,10),col=col,rough=.95)
def tuft(x,y,h=.2,col=GRASS):
    for i in range(3): P("cone",(x+.03*i-.03,y,h/2),(.05,.05,h),(0,(i-1)*14,0),col=col,rough=.9,r2=.004)
def sp_fork():
    mound(-.55,-.35,.3,.12); mound(.55,-.35,.3,.12); mound(0,.62,.26,.1,col=DGRASS)
    strip(0,-.72,0,-.05,w=.3); strip(0,-.05,-.55,.55); strip(0,-.05,.55,.55)
    post(0,.3,.95); arm(0,.3,.82,135,.42); arm(0,.3,.82,45,.42); arm(0,.3,.62,90,.32)
    pine(-.62,-.45,.9)
def sp_list():
    P("cyl",(0,0,.07),(.5,.5,.14),col=STONE,rough=.9)
    post(0,0,1.15,w=.11)
    arm(0,0,1.02,150,.5); arm(0,0,.82,90,.46,col=WOOD); arm(0,0,.62,30,.5)
    for a_,r_ in ((200,.34),(-20,.34),(260,.3)): stones(.34*math.cos(math.radians(a_)),.0+.34*math.sin(math.radians(a_)),2)
def gate_posts():
    for sx in (-.42,.42):
        post(sx,0,1.0,col=OAK,w=.13); P("cube",(sx,0,1.03),(.19,.19,.05),col=OAK,rough=.9)
def sp_open():
    mound(-.55,-.1,.3,.12); mound(.55,.15,.3,.12)
    strip(0,-.72,0,.72,w=.5)
    gate_posts()
    a_=100; c=math.cos(math.radians(a_)); s=math.sin(math.radians(a_)); L=.7
    P("cube",(-.42+c*L/2,s*L/2,.45),(L,.05,.6),(0,0,a_),col=WOOD,rough=.9)
    P("cube",(-.42+c*L/2,s*L/2,.3),(L,.06,.07),(0,0,a_),col=OAK,rough=.9); P("cube",(-.42+c*L/2,s*L/2,.62),(L,.06,.07),(0,0,a_),col=OAK,rough=.9)
    P("cyl",(.5,.4,.12),(.12,.12,.24),col=ROCK,rough=.95)
def sp_locked():
    mound(-.58,.0,.3,.1,col=DGRASS); mound(.58,.0,.3,.1,col=DGRASS)
    strip(0,-.72,0,-.12,w=.5,col=OLDRD)
    gate_posts()
    P("cube",(0,0,.45),(.76,.06,.6),col=WOOD,rough=.9)
    rod((-.38,0,.2),(.38,0,.7),.025,col=OAK,rough=.9); rod((-.38,0,.7),(.38,0,.2),.025,col=OAK,rough=.9)
    P("cube",(0,-.05,.52),(1.0,.07,.08),**IRONM)
    T(.09,.018,(0,-.08,.4),rot=(90,0,0),**RUST); T(.09,.018,(0,-.08,.32),rot=(90,0,0),**RUST)
    P("cube",(.22,-.06,.34),(.12,.02,.14),col=WAX,rough=.5)
    tuft(-.5,.25,.3,col=(.4,.38,.16)); tuft(.5,-.3,.25,col=(.4,.38,.16))
def sp_chosen():
    mound(-.58,.0,.3,.12); mound(.6,-.3,.26,.1)
    strip(0,-.72,0,.72,w=.34)
    for i,(x,y) in enumerate([(-.06,-.5),(.06,-.3),(-.06,-.1),(.06,.1),(-.06,.3)]): P("cube",(x,y,.036),(.1,.17,.012),col=MUD,rough=1)
    for z,s_,c_ in ((.09,.3,DKSTONE),(.24,.22,ROCK),(.36,.15,DROCK)): P("ico",(.38,.12,z),(s_,s_,s_*.8),col=c_,rough=.95)
    post(-.34,.3,.8); cloth(-.34,.3,.68)
def sp_confirm():
    mound(-.55,-.1,.3,.12); mound(.55,.1,.3,.12)
    strip(0,-.72,0,.72,w=.34)
    P("cone",(0,0,.3),(.12,.12,.6),col=NEWST,rough=.9,r2=.05)
    P("cyl",(0,0,.62),(.14,.14,.05),col=(.5,.4,.2),rough=.9); cloth(0,-.02,.5)
    hammer(.3,-.3,.12,rot=(0,80,25),s=.9)
def sp_ledger():
    P("cyl",(0,0,.07),(.7,.7,.14),col=STONE,rough=.9)
    P("cyl",(0,0,.4),(.12,.12,.6),col=WOOD,rough=.9)
    P("cube",(0,0,.7),(.8,.55,.05),(-22,0,0),col=OAK,rough=.85)
    P("cube",(0,0,.74),(.6,.4,.025),(-22,0,0),col=(.18,.12,.1),rough=.9)
    for sx in (-1,1): P("cube",(sx*.14,0,.755),(.27,.36,.02),(-22,sx*-4,0),col=PAPER(2),rough=.9)
    P("cube",(.0,.0,.76),(.02,.37,.015),(-22,0,0),col=INK,rough=.8)
    for i in range(4): P("cube",(-.24,.12-i*.07,.765-i*.0),(.17,.012,.004),(-22,0,0),col=INK,rough=.9)
    P("cyl",(.42,.0,.2),(.14,.14,.12),col=PEWTER["col"],metal=.7,rough=.5)
    rod((.3,.15,.82),(.55,.3,.98),.012,col=FEATH,rough=.8)
def sp_respec():
    mound(-.6,-.2,.3,.12,col=DGRASS); mound(.6,-.15,.3,.1)
    strip(0,-.72,0,-.05,w=.3)
    strip(0,-.05,-.55,.55,w=.24,col=OLDRD); strip(0,-.05,.55,.55,w=.26)
    for x,y,h in ((-.12,.05,.3),(-.25,.2,.34),(-.38,.34,.3),(-.5,.5,.26),(-.2,.1,.2)): tuft(x,y,h,col=(.34,.4,.14))
    P("cyl",(-.45,.2,.3),(.08,.08,.6),(18,0,0),col=(.2,.14,.1),rough=1)
    P("cone",(.36,.3,.3),(.12,.12,.6),col=NEWST,rough=.9,r2=.05); cloth(.36,.28,.5)
def mk(fn, t):
    def f(): fn(t)
    return f
BUILD = dict(spec_fork=sp_fork,spec_list=sp_list,spec_open=sp_open,spec_locked=sp_locked,spec_chosen=sp_chosen,spec_confirm=sp_confirm,spec_ledger=sp_ledger,spec_respec=sp_respec)
RIM = {"common": (.3,.3,.32), "uncommon": (.62,.38,.18), "rare": (.78,.8,.84), "very rare": (.95,.72,.2), "legendary": (.95,.72,.2)}
EARTH = {"specialize": (.2,.17,.1)}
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
    print("HUB23_DONE icons", len(report))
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
    print("HUB23_DONE views", keys)
