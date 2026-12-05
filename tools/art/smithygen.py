# smithygen - THE BLACKSMITH SHOP LADDER (The Forge Shed / The Smithy / The Great Forge), three tiers, Z-up, front = Blender -Y = glTF +Z.
#   blender -b -noaudio -P tools/art/smithygen.py -- --repo <repo> [--px 768] [--only stall_cart_t1]
# Content: data/lore_lines.json town_buildings.shops.blacksmith (The Forge Shed / The Smithy / The Great Forge).
# WEAR is the spec: t1 patched lean-to, t2 timber and brick, t3 cut stone and slate.
import bpy, bmesh, sys, os, math
from mathutils import Vector
import numpy as np
def _args(): return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a=_args(); return a[a.index(n)+1] if n in a else d
REPO=arg("--repo", r"C:\hd adventure\bellmire-art"); PX=int(arg("--px","768")); ONLY=arg("--only"); SHEETS="--sheets" in _args()
OUTDIR=os.path.join(REPO,"assets","buildings"); RDIR=os.path.join(REPO,"renders","art","town","smithy")
os.makedirs(OUTDIR,exist_ok=True); os.makedirs(RDIR,exist_ok=True)
HERO=os.path.join(REPO,"addons","kaykit_character_pack_adventures","Characters","gltf","Knight.glb")
BODY={"Knight_Body","Knight_Head","Knight_Helmet","Knight_ArmLeft","Knight_ArmRight","Knight_LegLeft","Knight_LegRight","Knight_Cape"}
PAL={"gray":(.33,.30,.27),"patch":(.58,.44,.26),"wood2":(.47,.31,.17),"wood3":(.52,.33,.14),"dark":(.12,.09,.07),
"iron":(.14,.14,.16),"sack":(.56,.47,.31),"sack2":(.45,.38,.26),"rope":(.62,.52,.33),"red":(.62,.14,.10),"cream":(.88,.82,.66),
"blue":(.16,.28,.50),"green":(.14,.36,.22),"gold":(.72,.55,.18),"apple":(.70,.08,.06),"carrot":(.90,.45,.08),"leaf":(.22,.45,.15),
"stone":(.50,.48,.44),"shingle":(.30,.22,.16),"glass":(.95,.80,.35),"seal":(.55,.10,.10),"cabbage":(.45,.62,.30),"wax":(.80,.75,.55)}
def M(k):
    n="V_"+k; m=bpy.data.materials.get(n)
    if m is None:
        m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value=(*PAL[k],1); b.inputs["Roughness"].default_value=0.5 if k in("iron","gold") else 0.92
        if k in("iron","gold"): b.inputs["Metallic"].default_value=0.6
    return m
def link(o,k):
    bpy.context.scene.collection.objects.link(o); o.data.materials.append(M(k)); return o
def box(cx,cy,cz,sx,sy,sz,k,rot=(0,0,0)):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1.0); me=bpy.data.meshes.new("b"); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new("b",me); o.scale=(sx,sy,sz); o.location=(cx,cy,cz); o.rotation_euler=rot; return link(o,k)
def cone(cx,cy,cz,r1,r2,d,k,rot=(0,0,0),seg=14):
    bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,cap_tris=False,segments=seg,radius1=r1,radius2=r2,depth=d)
    me=bpy.data.meshes.new("c"); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new("c",me); o.location=(cx,cy,cz); o.rotation_euler=rot
    for p in me.polygons: p.use_smooth=True
    return link(o,k)
def ball(cx,cy,cz,r,k):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2,radius=r); me=bpy.data.meshes.new("s"); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new("s",me); o.location=(cx,cy,cz)
    for p in me.polygons: p.use_smooth=True
    return link(o,k)
def wheel(x,y,r,th,spokes,wood,tyre=None,solid=False):
    # axle along Y; wheel in the XZ plane, centre height r
    if solid:
        cone(x,y,r,r,r,th,wood,rot=(math.pi/2,0,0),seg=18); return
    cone(x,y,r,r*.16,r*.16,th*1.3,wood,rot=(math.pi/2,0,0),seg=10)
    for i in range(spokes):
        a=math.pi*i/spokes; box(x,y,r,2*r*.92,th*.55,r*.09,wood,rot=(0,a,0))
    n=14
    for i in range(n):
        a=2*math.pi*i/n; px=x+r*.93*math.cos(a); pz=r+r*.93*math.sin(a)
        box(px,y,pz,2*math.pi*r*.93/n*1.12,th,r*.12,tyre or wood,rot=(0,-a-math.pi/2,0))
def barrel(x,y,z0,r,h,hoop,hoops=(.2,.8),wood="wood2"):
    cone(x,y,z0+h/4,r*.88,r,h/2,wood); cone(x,y,z0+3*h/4,r,r*.88,h/2,wood)
    cone(x,y,z0+h,r*.8,r*.8,.03,"dark")
    for f in hoops:
        rr=r*(.88+.12*(1-abs(2*f-1)))+.012; cone(x,y,z0+h*f,rr,rr,.045,hoop)
def apples(x,y,z,nx,ny,sp=.11,k="apple"):
    for i in range(nx):
        for j in range(ny): ball(x+(i-(nx-1)/2)*sp,y+(j-(ny-1)/2)*sp,z+.05,.05,k)
def crate(x,y,z0,sx,sy,sz,wood,fill=None,gap=True):
    box(x,y,z0+sz*.45,sx*.94,sy*.94,sz*.9,"dark")
    n=3
    for i in range(n):
        zz=z0+sz*(i+.5)/n
        for sgn in(-1,1):
            box(x,y+sgn*sy/2,zz,sx,.025,sz/n*(.78 if gap else .98),wood)
            box(x+sgn*sx/2,y,zz,.025,sy,sz/n*(.78 if gap else .98),wood)
    for sx_ in(-1,1):
        for sy_ in(-1,1): box(x+sx_*sx/2,y+sy_*sy/2,z0+sz/2,.045,.045,sz,wood)
    if fill=="apple": apples(x,y,z0+sz*.9,int(sx/.11),int(sy/.11))
    if fill=="carrot":
        for i in range(int(sx/.09)):
            for j in range(2): cone(x+(i-(sx/.09-1)/2)*.09,y+(j-.5)*.1,z0+sz*.9+.09,.03,.005,.2,"carrot",rot=(0.3*(j*2-1),0,0),seg=6)
    if fill=="cabbage":
        for i in range(int(sx/.2)):
            for j in range(max(1,int(sy/.2))): ball(x+(i-(int(sx/.2)-1)/2)*.2,y+(j-(max(1,int(sy/.2))-1)/2)*.2,z0+sz*.9+.07,.1,"cabbage")
def sack(x,y,z0,r,h,k="sack"):
    ball(x,y,z0+h/2,1,k); o=bpy.context.scene.collection.objects[-1]; o.scale=(r,r*.8,h/2)
def awning(x0,x1,ybk,yfr,zbk,zfr,strips,ka,kb,valance=None):
    n=strips; w=(x1-x0)/n; L=math.hypot(ybk-yfr,zbk-zfr); a=math.atan2(zbk-zfr,ybk-yfr)
    for i in range(n):
        box(x0+w*(i+.5),(ybk+yfr)/2,(zbk+zfr)/2,w*1.01,L,.03,ka if i%2==0 else kb,rot=(a,0,0))
        if valance: box(x0+w*(i+.5),yfr-.02,zfr-.07,w*1.01,.025,.14,valance if i%2==0 else kb)
def letters(x,y,z,n,w,k="dark",face=-1):
    for i in range(n): box(x+(i-(n-1)/2)*w*1.5,y,z,w,.015,w*1.6,k)
# ============ A. STALL CART ============

PAL.update({"plaster":(.80,.74,.60),"plaster2":(.66,.60,.48),"terra":(.66,.30,.18),"slate":(.26,.28,.32),"copper":(.70,.38,.18),"herb":(.30,.44,.20),
 "herb2":(.55,.50,.25),"purple":(.40,.22,.45),"brick":(.55,.25,.18),"thatch":(.55,.46,.26),"canvas":(.72,.66,.50),"flint":(.42,.40,.37),
 "jar":(.45,.62,.55),"jar2":(.70,.50,.25),"door":(.18,.34,.24)})
def prism(x0,x1,yc,half,zb,h,k):
    # gable triangle, extruded along X
    me=bpy.data.meshes.new("g"); v=[(x0,yc-half,zb),(x0,yc+half,zb),(x0,yc,zb+h),(x1,yc-half,zb),(x1,yc+half,zb),(x1,yc,zb+h)]
    f=[(0,2,1),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)]
    me.from_pydata(v,[],f); me.update(); o=bpy.data.objects.new("g",me); return link(o,k)
def gable(x0,x1,yc,half,zb,pitch,ov,k,kfill=None,thick=.07):
    # ridge along X; two roof planes; optional gable fill
    h=half+ov; a=math.atan2(pitch,half) if False else pitch; L=h/math.cos(a)
    xc=(x0+x1)/2; sx=(x1-x0)+2*ov*.5
    for s in(-1,1):
        box(xc,yc+s*h/2,zb+h/2*math.tan(a),sx,L,thick,k,rot=(-s*a,0,0))
    if kfill: prism(x0+.02,x1-.02,yc,half,zb,half*math.tan(a),kfill)
def jar(x,y,z,r,h,k="jar"):
    cone(x,y,z+h/2,r,r,h,k,seg=10); cone(x,y,z+h+.02,r*.55,r*.55,.04,"wood2",seg=8)
def bundle(x,y,z,k="herb",n=3):
    box(x,y,z,.03,.03,.04,"rope")
    for i in range(n): cone(x+(i-1)*.04,y,z-.13,.05,.015,.26,k,rot=(0,(i-1)*.12,0),seg=6)
def shelf_wall_jars(x0,x1,y,z0,rows,kk=("jar","jar2","purple")):
    for r in range(rows):
        box((x0+x1)/2,y,z0+r*.33,x1-x0,.16,.03,"wood2")
        n=int((x1-x0)/.18)
        for i in range(n): jar(x0+.12+i*.18,y,z0+r*.33+.015,.05,.12,kk[(i+r)%len(kk)])
def sign(x,y,z,w,h,k,text_n,kk="cream",bracket=True):
    box(x,y,z,w,.04,h,k)
    if bracket: box(x,y+.02,z+h/2+.04,w+.1,.03,.04,"iron")
    box(x,y-.025,z,w*.85,.012,h*.55,kk); letters(x,y-.035,z,text_n,h*.4)
def pestle(x,y,z,s=1.0):
    cone(x,y,z,.16*s,.1*s,.16*s,"iron",seg=10); cone(x+.08*s,y,z+.14*s,.02*s,.03*s,.26*s,"iron",rot=(0,.5,0),seg=6)


PAL.update({"soot":(.09,.08,.08),"coal":(.95,.42,.08),"water":(.22,.36,.52),"leather":(.36,.22,.12),"steel":(.62,.64,.68),
 "newwood":(.74,.57,.34),"ashlar":(.68,.65,.58),"brick2":(.60,.30,.20)})
def anvil(x,y,z0,s=1.0,rz=0.0,stump="wood3"):
    cone(x,y,z0+.22*s,.20*s,.23*s,.44*s,stump,seg=10)
    t=z0+.44*s
    box(x,y,t+.05*s,.30*s,.20*s,.10*s,"iron",rot=(0,0,rz)); box(x,y,t+.17*s,.17*s,.15*s,.14*s,"iron",rot=(0,0,rz))
    box(x,y,t+.30*s,.46*s,.22*s,.10*s,"iron",rot=(0,0,rz))
    cone(x+.30*s*math.cos(rz),y+.30*s*math.sin(rz),t+.30*s,.10*s,.015*s,.30*s,"iron",rot=(0,math.pi/2,rz),seg=8)
def planks(x0,x1,y,z0,z1,k1="wood2",k2="wood3",out=-1,w=.26):
    n=max(1,int(round((x1-x0)/w))); ww=(x1-x0)/n
    for i in range(n): box(x0+ww*(i+.5),y+out*.03,(z0+z1)/2,ww*.96,.05,z1-z0,k1 if i%2==0 else k2)
def planks_y(y0,y1,x,z0,z1,k1="wood2",k2="wood3",out=1,w=.26):
    n=max(1,int(round((y1-y0)/w))); ww=(y1-y0)/n
    for i in range(n): box(x+out*.03,y0+ww*(i+.5),(z0+z1)/2,.05,ww*.96,z1-z0,k1 if i%2==0 else k2)
def hearth_block(x,y,w,d,h,kb,coal=True):
    box(x,y,h/2,w,d,h,kb)
    if coal:
        box(x,y,h+.01,w*.78,d*.78,.05,"coal")
        for i in range(4): ball(x+(i-1.5)*w*.18,y+((i%2)-.5)*d*.25,h+.07,.07,"coal")
def horseshoe(x,y,z):
    box(x-.05,y,z,.025,.02,.11,"iron"); box(x+.05,y,z,.025,.02,.11,"iron"); box(x,y,z-.055,.12,.02,.03,"iron")

def smith_t1():
    # THE FORGE SHED: one anvil under a lean-to, a hearth of fieldstones, leaking patched roof. ~3.8 x 3.4 x 3.0
    for sx in(-1.8,1.8):
        box(sx,-1.5,1.17,.13,.13,2.3,"gray",rot=(0,.04*sx/1.8,0)); box(sx,1.4,.95,.13,.13,1.9,"gray")
    box(0,1.45,.92,3.8,.06,1.85,"soot")
    planks(-1.85,1.85,1.45,.0,1.8,"gray","wood2",out=-1)
    a=-.128
    box(0,-.05,2.14,4.15,3.3,.05,"gray",rot=(a,0,0))
    box(-.9,-.5,2.19,1.3,.9,.04,"canvas",rot=(a,0,0)); box(1.0,.5,2.15,.9,.8,.04,"patch",rot=(a,0,0)); box(.1,-1.0,2.25,.6,.6,.04,"newwood",rot=(a,0,0)); box(-1.4,.7,2.12,.7,.5,.04,"wood3",rot=(a,0,0))
    box(0,-1.62,2.28,4.15,.04,.1,"gray")
    cone(1.0,.9,2.5,.08,.08,1.1,"iron",seg=8); cone(1.0,.9,3.08,.11,.11,.05,"iron",seg=8)
    for i in range(10):
        ang=i*math.tau/10; ball(.9+math.cos(ang)*.6,.3+math.sin(ang)*.6,.16,.17,"stone" if i%3 else "flint")
    cone(.9,.3,.14,.5,.5,.1,"soot"); cone(.9,.3,.2,.42,.42,.05,"coal",seg=14)
    anvil(-.7,-.2,0,1.0,0.0,"wood3")
    box(1.6,.5,.55,.5,.8,.12,"leather",rot=(.25,0,0)); box(1.6,.5,.4,.45,.75,.1,"leather",rot=(-.25,0,0))
    cone(1.25,.38,.4,.05,.025,.5,"iron",rot=(0,math.pi/2,0),seg=6)
    box(-1.0,1.38,1.3,.9,.03,.5,"soot")
    for i in range(4): horseshoe(-1.3+i*.2,1.35,1.3)
    cone(-1.55,-.95,.15,.14,.18,.3,"wood2",seg=10); sack(1.55,-.95,0,.28,.5,"soot")
    box(-.3,.9,.12,.5,.3,.24,"dark"); box(0,0,.01,3.5,3.0,.03,"soot")
def smith_t2():
    # THE SMITHY: timber walls on a plinth, shingle gable, brick chimney that draws, doors wide open on the fire. ~5.2 x 4.5 x 5.2
    x0,x1,y0,y1=-2.5,2.5,-2.0,2.0
    box(0,0,.15,5.2,4.2,.3,"stone")
    box(0,y1,1.6,5.0,.2,2.6,"soot"); box(x0,0,1.6,.2,4.0,2.6,"soot"); box(x1,0,1.6,.2,4.0,2.6,"soot")
    box(-1.85,y0,1.6,1.3,.2,2.6,"soot"); box(1.85,y0,1.6,1.3,.2,2.6,"soot"); box(0,y0,2.65,2.4,.2,.5,"soot")
    planks(-2.5,2.5,y1+.1,.3,2.9,out=1); planks_y(-2.0,2.0,x0-.1,.3,2.9,out=-1); planks_y(-2.0,2.0,x1+.1,.3,2.9,out=1)
    planks(-2.5,-1.2,y0-.1,.3,2.9,out=-1); planks(1.2,2.5,y0-.1,.3,2.9,out=-1); planks(-1.2,1.2,y0-.1,2.5,2.9,out=-1)
    for xx in(x0,-1.2,1.2,x1): box(xx,y0-.12,1.6,.14,.07,2.6,"wood3")
    box(0,y0-.12,2.5,2.5,.07,.14,"wood3")
    box(0,0,.31,4.8,3.8,.03,"soot")
    hearth_block(0,1.5,1.7,1.0,1.0,"brick2")
    box(0,1.75,1.5,1.5,.5,1.0,"brick2")
    box(0,1.65,2.6,1.0,.8,.5,"brick")
    anvil(-.3,-.9,.3,1.0,0.0,"wood3")
    gable(x0,x1,0,2.0,2.9,.5,.3,"shingle","wood2")
    box(0,0,2.9+2.0*math.tan(.5)+.06,5.2,.16,.1,"wood3")
    box(0,1.55,3.9,1.0,.9,3.0,"brick"); box(0,1.55,5.45,1.15,1.05,.12,"stone")
    for s in(-1,1): box(s*1.35,y0-.55,1.35,.06,1.1,2.2,"newwood",rot=(0,0,-s*.8))
    box(-1.95,-2.9,.34,1.3,.55,.42,"wood3"); box(-1.95,-2.9,.57,1.15,.4,.02,"water")
    anvil(1.9,-2.8,0,1.0,0.0,"wood3")
    for i,(a,b) in enumerate(((-2.1,1.55),(-1.9,1.9),(-1.7,1.3))):
        box(a,y0-.2,b,.04,.03,.7,"iron")
    box(-1.95,y0-.18,2.05,.7,.03,.06,"iron"); box(-2.15,y0-.18,1.5,.04,.03,.9,"iron"); box(-1.75,y0-.18,1.55,.04,.03,.8,"iron")
    box(2.15,y0-.45,2.95,.04,.8,.04,"iron"); sign(2.15,y0-.85,2.62,.8,.5,"wood3",3)
    barrel(2.25,-2.7,0,.3,.7,"iron"); 
def smith_t3():
    # THE GREAT FORGE: stone hall, slate roof, two chimneys, two hearths, a wheel on the wall. ~7.4 x 5.6 x 7.2
    x0,x1,y0,y1=-3.6,3.6,-2.7,2.7
    box(0,0,.2,7.6,5.8,.4,"ashlar")
    box(0,y1,2.15,7.4,.28,3.5,"flint"); box(x0,0,2.15,.28,5.4,3.5,"flint"); box(x1,0,2.15,.28,5.4,3.5,"flint")
    box(-2.6,y0,2.15,2.0,.28,3.5,"flint"); box(2.6,y0,2.15,2.0,.28,3.5,"flint"); box(0,y0,3.45,3.2,.28,1.0,"flint")
    for z in(.9,1.5,2.1,2.7,3.3,3.9):
        box(0,y1+.15,z,7.45,.03,.05,"stone"); box(x0-.15,0,z,.03,5.45,.05,"stone"); box(x1+.15,0,z,.03,5.45,.05,"stone")
        box(-2.6,y0-.15,z,2.05,.03,.05,"stone"); box(2.6,y0-.15,z,2.05,.03,.05,"stone")
    for zz in range(7):
        for xx in(x0,x1): box(xx,y0-.12,.6+zz*.55,.4,.12,.28,"ashlar" if zz%2 else "stone")
    box(0,y0-.15,2.55,3.4,.22,.3,"ashlar"); box(0,y0-.15,4.0,3.6,.2,.2,"ashlar")
    box(0,0,.42,7.0,5.2,.03,"soot")
    box(-1.05,1.95,.8,1.9,1.3,1.2,"brick2"); box(1.05,1.95,.8,1.9,1.3,1.2,"brick2")
    for s in(-1,1):
        hearth_block(s*1.05,1.95,1.5,1.0,1.3,"brick2")
        box(s*1.05,2.2,2.4,1.6,.7,1.0,"brick"); box(s*1.05,2.3,3.2,1.2,.7,.8,"brick")
    anvil(-1.0,-.4,.4,1.1,0.0,"ashlar"); anvil(1.0,-.4,.4,1.1,0.0,"ashlar")
    gable(x0,x1,0,2.7,3.95,.5,.4,"slate","flint")
    box(0,0,3.95+2.7*math.tan(.5)+.07,7.6,.2,.12,"stone")
    for s in(-1,1): box(s*1.35,2.0,5.35,1.0,.9,3.6,"brick"); box(s*1.35,2.0,7.2,1.2,1.1,.14,"stone")
    box(-2.7,y0-.16,1.15,1.0,.1,2.1,"newwood"); box(-2.7,y0-.19,1.15,.9,.03,.06,"iron"); box(-2.7,y0-.19,.55,.9,.03,.06,"iron"); box(-2.7,y0-.19,1.85,.9,.03,.06,"iron")
    box(-2.7,y0-.2,2.35,1.1,.1,.24,"ashlar")
    box(2.8,y0-.17,2.4,.8,.05,.9,"glass"); box(2.8,y0-.2,2.4,.9,.04,.08,"stone")
    box(0,y0-.5,4.55,2.9,.1,.5,"wood3"); letters(0,y0-.57,4.55,11,.14,"gold")
    for k,(xx,zz) in enumerate(((2.2,1.5),(3.0,1.5))): pass
    box(2.6,y0-.3,2.9,1.5,.06,.08,"wood3")
    for i in range(5): box(2.0+i*.28,y0-.36,2.35,.07,.02,1.0,"steel")
    box(2.6,y0-.3,1.7,1.5,.06,.08,"wood3")
    for i in range(5): box(2.0+i*.28,y0-.36,1.15,.06,.02,.9,"steel"); box(2.0+i*.28,y0-.36,1.62,.14,.02,.04,"iron")
    box(-1.7,y0-.8,3.1,.05,.5,.05,"iron"); box(-1.7,y0-1.0,2.82,.2,.2,.3,"glass")
    box(0,y0-1.1,.08,3.8,1.8,.1,"stone")
    box(-3.1,-3.6,.35,1.5,.6,.45,"ashlar"); box(-3.1,-3.6,.6,1.35,.46,.02,"water")
    wheel(4.9,0,.8,.14,8,"wood3","iron"); cone(4.25,0,.8,.06,.06,1.0,"iron",rot=(0,math.pi/2,0),seg=8)
    for i in range(6): box(3.2+(i%3)*.3,-3.4,.1+(i//3)*.12,.28,.12,.1,"steel")
    barrel(3.6,-3.5,0,.3,.7,"iron")
BUILDERS={}
for t,f in((1,smith_t1),(2,smith_t2),(3,smith_t3)): BUILDERS[f"town_smithy_t{t}"]=(lambda f=f: f())
ORDER=list(BUILDERS)
def meshes(): return [o for o in bpy.data.objects if o.type=='MESH' and o.name!="Ground" and not o.hide_render and not o.get("hero")]
def clear_scene():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o,do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users==0: bpy.data.meshes.remove(m)
def bounds():
    mn=[1e9]*3; mx=[-1e9]*3
    for o in meshes():
        for c in o.bound_box:
            w=o.matrix_world@Vector(c)
            for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
    return mn,mx
def ground(cx,cy,sx,sy,k):
    bm=bmesh.new(); bmesh.ops.create_grid(bm,x_segments=1,y_segments=1,size=1.0); me=bpy.data.meshes.new("Ground"); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new("Ground",me); bpy.context.scene.collection.objects.link(o); o.scale=(sx,sy,1); o.location=(cx,cy,-.02); me.materials.append(M(k))
def cam(target,dist,az,el):
    c=bpy.data.cameras.get("Cam") or bpy.data.cameras.new("Cam"); c.lens=50
    o=bpy.data.objects.get("Cam") or bpy.data.objects.new("Cam",c)
    if o.name not in bpy.context.scene.objects: bpy.context.scene.collection.objects.link(o)
    a=math.radians(az); e=math.radians(el); tx,ty,tz=target
    o.location=(tx+dist*math.cos(e)*math.sin(a), ty-dist*math.cos(e)*math.cos(a), tz+dist*math.sin(e))
    o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.camera=o
def light():
    l=bpy.data.lights.get("Sun") or bpy.data.lights.new("Sun",'SUN'); l.energy=4.0
    o=bpy.data.objects.get("Sun") or bpy.data.objects.new("Sun",l)
    if o.name not in bpy.context.scene.objects: bpy.context.scene.collection.objects.link(o)
    o.rotation_euler=(math.radians(50),math.radians(10),math.radians(-35))
def setup(px):
    s=bpy.context.scene; s.render.engine='BLENDER_EEVEE'; s.render.resolution_x=px; s.render.resolution_y=px
    s.render.film_transparent=True; s.render.image_settings.file_format='PNG'; s.render.image_settings.color_mode='RGBA'
    w=bpy.data.worlds.new("W") if s.world is None else s.world; s.world=w; w.use_nodes=True
    bg=w.node_tree.nodes.get("Background")
    if bg: bg.inputs[0].default_value=(.6,.65,.7,1); bg.inputs[1].default_value=0.8
def render_to(path,minfrac=0.03):
    bpy.context.scene.render.filepath=path; bpy.ops.render.render(write_still=True)
    img=bpy.data.images.load(path); a=np.array(img.pixels[:]).reshape(img.size[1],img.size[0],4)[:,:,3]
    opaque=int((a>0.01).sum()); border=int((a[0]>0.01).sum()+(a[-1]>0.01).sum()+(a[:,0]>0.01).sum()+(a[:,-1]>0.01).sum()); frac=opaque/a.size
    print(f"RENDER {os.path.basename(path)} opaque={opaque} ({100*frac:.1f}%) border={border}"); bpy.data.images.remove(img)
    assert opaque>100,"BLANK "+path; assert border==0,"BORDER "+path; assert frac>minfrac,f"TOO SMALL {100*frac:.1f}% "+path
def hero(x,y):
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=HERO)
    new=[o for o in bpy.data.objects if o not in before]
    arm=next((o for o in new if o.type=='ARMATURE'),None)
    if arm and "Idle" in bpy.data.actions:
        arm.animation_data_create(); arm.animation_data.action=bpy.data.actions["Idle"]; bpy.context.scene.frame_set(1)
    for o in new:
        if o.type=='MESH' and o.name.split(".")[0] not in BODY: o.hide_render=True
        if o.type=='MESH': o["hero"]=1
    for o in new:
        if o.parent is None: o.location=(o.location.x+x,o.location.y+y,o.location.z)
    bpy.context.view_layer.update(); return new
def export(name):
    p=os.path.join(OUTDIR,name+".glb")
    bpy.ops.export_scene.gltf(filepath=p,export_format='GLB',use_selection=False,export_apply=True,export_materials='EXPORT',export_image_format='JPEG')
    print("EXPORTED",p,os.path.getsize(p)); return p

def main():
    setup(PX); res={}
    for key in ([ONLY] if ONLY else ORDER):
        clear_scene(); light(); BUILDERS[key](); bpy.context.view_layer.update()
        mn,mx=bounds(); dims=[mx[i]-mn[i] for i in range(3)]
        assert mn[2]>-0.02 and mn[2]<0.12, f"{key} not on ground z={mn[2]}"
        cx=(mn[0]+mx[0])/2; cy=(mn[1]+mx[1])/2; cz=(mn[2]+mx[2])/2
        print(f"{key} x={dims[0]:.2f} y={dims[1]:.2f} z={dims[2]:.2f} objs={len(meshes())}")
        export(key)
        ground(cx,cy,dims[0]*0.55+1.0,dims[1]*0.55+1.0,"sack2")
        d=max(dims)*2.4+2.0
        for v,az in(("front",0),("side",90),("back",180)):
            cam((cx,cy,cz),d,az,16); render_to(os.path.join(RDIR,f"{key}_{v}.png"))
        bpy.data.objects.remove(bpy.data.objects["Ground"],do_unlink=True); ground(cx+.5,cy,dims[0]*0.5+2.4,dims[1]*0.5+1.6,"sack2")
        h=hero(-dims[0]/2-0.8+cx,mn[1]-1.0); cam((cx,cy,cz),max(d*1.8,16),28,16); render_to(os.path.join(RDIR,f"{key}_hero.png"),0.02)
        res[key]=dims
    if not ONLY:
        clear_scene(); light(); gap=10.5
        for i,t in enumerate((1,2,3)):
            before=set(bpy.data.objects); BUILDERS[f"town_smithy_t{t}"]()
            for o in bpy.data.objects:
                if o not in before and o.parent is None: o.location.x+=(i-1)*gap
        bpy.context.view_layer.update(); mn,mx=bounds(); zc=(mn[2]+mx[2])/2
        ground(0,0,(mx[0]-mn[0])*0.5+1,(mx[1]-mn[1])*0.6+1,"sack2")
        cam((0,0,zc),(mx[0]-mn[0])*1.5+4.5,0,12); render_to(os.path.join(RDIR,"town_smithy_tiers_side_by_side.png"),0.04)
        cam((0,0,zc),(mx[0]-mn[0])*1.5+4.5,35,22); render_to(os.path.join(RDIR,"town_smithy_tiers_three_quarter.png"),0.04)
    print("DONE",{k:[round(x,2) for x in v] for k,v in res.items()})
main()
