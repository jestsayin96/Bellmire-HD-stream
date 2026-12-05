"""hubicons25.py - SHADOW EXTRAS (hub_shadow_extras_text): 8 icons - duel, light fingers, four jobs, cells note, duels-won tally. Derived from hubicons24.py. Was LORE (hub_lore_text, Lore of the valley): 8 icons - the town book, the crier and his bell, the plaque, the standing stone, the chapter shelf, the page turning, the empty shelf, the sealed unpublished scroll. Derived from hubicons23.py (framework). Wear tracks state: the empty shelf has a pale shadow where a book stood and a bare peg; the unpublished scroll is still tied and sealed. No figures, the thing itself. Run: blender -b -noaudio -P hubicons24.py -- <repo> <icons|views> [key,key]"""
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector
argv = sys.argv[sys.argv.index("--")+1:]
REPO = argv[0]; MODE = argv[1] if len(argv) > 1 else "icons"
ONLY = argv[2].split(",") if len(argv) > 2 else None
REG = [("shadow_duel","Duels, Crossed Blades and Gold on the Board","uncommon","shadow"),("shadow_steal","Light Fingers, Slit Purse and Dagger","uncommon","shadow"),
 ("shadow_job_smuggling","Smuggling, Crate with a False Lid","common","shadow"),("shadow_job_sabotage","Sabotage, Broken Wheel and Cut Rope","common","shadow"),
 ("shadow_job_extortion","Extortion, Pouch Pinned to the Post","uncommon","shadow"),("shadow_job_forgery","Forgery, Two Sheets and a Seal","rare","shadow"),
 ("shadow_cells","Held, Barred Cell Door","common","shadow"),("shadow_record","Duels Won, Tally on the Stone","common","shadow")]
RECS = [dict(group=g, key=k, name=n, rarity=r) for k, n, r, g in REG]
OUT_R = os.path.join(REPO, "renders", "art", "hub25_icons")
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
def book_block(x,y,z,w,d,pages=.12,cov=LEATHER,rz=0):
    P("cube",(x,y,z+.02),(w,d,.04),(0,0,rz),col=cov,rough=.9)
    P("cube",(x,y-.005,z+.04+pages/2),(w-.06,d-.04,pages),(0,0,rz),col=PAPER(2),rough=.9)
    P("cube",(x,y,z+.06+pages),(w,d,.04),(0,0,rz),col=cov,rough=.9)

def blade(px,pz,ang,py=0.0,L=1.0,hilt=.28):
    s=math.sin(math.radians(ang)); c=math.cos(math.radians(ang))
    P("cube",(px+s*(hilt+L/2),py,pz+c*(hilt+L/2)),(.075,.022,L),(0,ang,0),**STEEL)
    P("cone",(px+s*(hilt+L+.04),py,pz+c*(hilt+L+.04)),(.075,.022,.1),(0,ang,0),r2=.002,**STEEL) if False else None
    P("cube",(px+s*hilt,py,pz+c*hilt),(.3,.05,.05),(0,ang,0),**IRONM)
    P("cyl",(px+s*hilt*.5,py,pz+c*hilt*.5),(.06,.06,hilt),(0,ang,0),col=LEATHER,rough=.9)
    P("sph",(px,py,pz),(.09,.09,.09),**BRONZE)
def sh_duel():
    P("cube",(0,-.0,.12),(1.0,.5,.1),col=WOOD,rough=.9)
    blade(-.32,.15,24,0.0); blade(.32,.15,-24,-.05)
    coin(-.22,-.36,.03,3); coin(.05,-.38,.03,4); coin(.3,-.36,.03,2)
    P("cube",(0,-.36,.015),(.8,.2,.03),col=CLOTH,rough=.95)
def sh_steal():
    P("sph",(0,0,.3),(.52,.4,.46),col=LEATHER,rough=.9)
    P("cyl",(0,0,.55),(.22,.22,.1),col=LEATHER,rough=.9)
    T(.12,.025,(0,0,.52),col=HEMP,rough=.95)
    P("cube",(.02,-.19,.3),(.3,.02,.035),(0,0,22),col=INK,rough=.5)
    rod((-.1,-.1,.52),(-.35,-.25,.12),.014,col=HEMP,rough=.95)
    for i,(x,y) in enumerate(((.3,-.28),(.42,-.15),(.2,-.4))): P("cyl",(x,y,.025+.02*i),(.17,.17,.035),(i*8,0,0),**GOLD)
    rod((-.55,-.32,.04),(-.15,-.5,.04),.022,**STEEL)
    P("cube",(-.62,-.29,.05),(.1,.05,.05),(0,0,25),col=LEATHER,rough=.9)
def sh_smuggling():
    P("cube",(-.1,0,.26),(.85,.6,.44),col=WOOD,rough=.9)
    for z_ in (.12,.26,.4): P("cube",(-.1,-.31,z_),(.86,.02,.03),col=(.2,.12,.06),rough=.95)
    for sx in (-.45,.25): P("cube",(sx,-.31,.26),(.06,.025,.46),col=IRONM["col"],metal=.6,rough=.5)
    P("cube",(.03,.0,.52),(.92,.64,.05),(0,-9,0),col=OAK,rough=.9)
    P("cube",(-.1,-.0,.47),(.7,.5,.03),col=GOLD["col"],metal=.8,rough=.3)
    P("sph",(.6,-.12,.2),(.36,.34,.4),col=HEMP,rough=.95)
    P("cyl",(.6,-.12,.42),(.16,.16,.06),col=HEMP,rough=.95)
    T(.08,.02,(.6,-.12,.4),col=(.3,.2,.1),rough=.9)
    P("cube",(-.45,-.4,.03),(.2,.08,.02),col=CHALK,rough=.9)
def sh_sabotage():
    T(.42,.05,(0,0,.52),rot=(90,0,0),col=OAK,rough=.9)
    P("cyl",(0,0,.52),(.14,.14,.12),(90,0,0),col=IRONM["col"],metal=.6,rough=.5)
    for ang in (0,60,120,240):
        r_=math.radians(ang); rod((0,0,.52),(math.sin(r_)*.4,0,.52+math.cos(r_)*.4),.022,col=OAK,rough=.9)
    rod((0,0,.52),(.32,0,.2),.022,col=OAK,rough=.9)
    P("cube",(.28,0,.12),(.18,.06,.05),(0,25,0),col=OAK,rough=.9)
    rod((-.6,-.3,.04),(-.15,-.35,.05),.02,col=HEMP,rough=.95)
    rod((.1,-.35,.04),(.55,-.28,.05),.02,col=HEMP,rough=.95)
    hammer(-.2,-.5,.07,rot=(0,80,0),s=.8)
def sh_extortion():
    post(0,.15,1.05,col=OAK,w=.14)
    P("sph",(0,-.02,.62),(.34,.2,.36),col=LEATHER,rough=.9)
    P("cyl",(0,-.02,.82),(.14,.14,.08),col=LEATHER,rough=.9)
    rod((-.34,-.12,.64),(.34,-.12,.64),.022,**STEEL)
    P("sph",(-.36,-.12,.64),(.08,.08,.08),**BRONZE)
    P("cube",(0,-.0,.28),(.1,.02,.14),col=WAX,rough=.5)
    for i in range(3): P("cyl",(.36,-.34+.02*i,.03+.04*i),(.18,.18,.035),**GOLD)
    coin(.15,-.4,.03,2)
    P("cube",(-.35,-.3,.012),(.34,.012,.012),(0,0,15),col=CHALK,rough=.9)
def sh_forgery():
    P("cube",(0,0,.03),(.62,.44,.02),(0,0,-6),col=PAPER(2),rough=.9)
    P("cube",(.05,-.06,.055),(.62,.44,.02),(0,0,5),col=PAPER(3),rough=.9)
    for i in range(4): P("cube",(.0,.08-i*.07,.07),(.34-(i%2)*.1,.012,.012),(0,0,5),col=INK,rough=.8)
    P("cyl",(.2,-.18,.075),(.13,.13,.02),col=WAX,rough=.5)
    P("cyl",(.2,-.18,.24),(.06,.06,.3),**BRASS)
    P("sph",(.2,-.18,.42),(.1,.1,.1),**BRASS)
    P("cyl",(-.42,-.22,.1),(.14,.14,.18),col=(.12,.1,.1),rough=.5)
    rod((-.42,-.22,.18),(-.62,-.3,.5),.012,col=FEATH,rough=.9)
    P("cube",(-.6,-.3,.48),(.05,.01,.2),(0,-30,0),col=CHALK,rough=.95)
def sh_cells():
    for sx in (-.5,.5): P("cube",(sx,0,.6),(.14,.22,1.2),col=STONE,rough=.9)
    P("cube",(0,0,1.25),(1.2,.22,.14),col=STONE,rough=.9)
    P("cube",(0,0,.06),(1.0,.22,.1),col=DKSTONE,rough=.95)
    for i in range(5): P("cyl",(-.3+i*.15,-.02,.62),(.04,.04,1.1),**IRONM)
    P("cube",(0,-.02,.5),(.8,.04,.05),**IRONM)
    P("cube",(.2,-.07,.4),(.14,.06,.16),**BRASS)
    T(.05,.013,(.2,-.07,.5),rot=(90,0,0),**BRASS)
def sh_record():
    P("cube",(0,0,.55),(.7,.16,1.05),col=STONE,rough=.95)
    P("cube",(0,0,.07),(.9,.3,.14),col=DKSTONE,rough=.95)
    for g in range(3):
        for i in range(4): P("cube",(-.22+i*.1,-.085,.88-g*.2),(.022,.012,.12),col=CHALK,rough=.9)
        P("cube",(-.12,-.085,.88-g*.2),(.4,.012,.022),(0,-52,0),col=CHALK,rough=.9)
    coin(-.3,-.35,.03,3); coin(.1,-.38,.03,2)
def mk(fn, t):
    def f(): fn(t)
    return f
BUILD = dict(shadow_duel=sh_duel,shadow_steal=sh_steal,shadow_job_smuggling=sh_smuggling,shadow_job_sabotage=sh_sabotage,shadow_job_extortion=sh_extortion,shadow_job_forgery=sh_forgery,shadow_cells=sh_cells,shadow_record=sh_record)
RIM = {"common": (.3,.3,.32), "uncommon": (.62,.38,.18), "rare": (.78,.8,.84), "very rare": (.95,.72,.2), "legendary": (.95,.72,.2)}
EARTH = {"shadow": (.11,.1,.14)}
GROW = dict(shadow_steal=1.55,shadow_job_extortion=1.4,shadow_job_forgery=1.8)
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
    print("HUB25_DONE icons", len(report))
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
    print("HUB25_DONE views", keys)
