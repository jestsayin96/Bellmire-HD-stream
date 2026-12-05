# apothecarygen - THE APOTHECARY SHOP LADDER (Herb Stall / Apothecary / Still-House), three tiers, Z-up, front = Blender -Y = glTF +Z.
#   blender -b -noaudio -P tools/art/vendorcartgen.py -- --repo <repo> [--px 768] [--only stall_cart_t1]
# Content: data/lore_lines.json town_buildings.shops.apothecary (The Herb Stall / The Apothecary / The Still-House).
# WEAR is the spec: t1 grey patched make-do, t2 painted and sound, t3 lettered, licensed, iron-shod, graded.
import bpy, bmesh, sys, os, math
from mathutils import Vector
import numpy as np
def _args(): return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a=_args(); return a[a.index(n)+1] if n in a else d
REPO=arg("--repo", r"C:\hd adventure\bellmire-art"); PX=int(arg("--px","768")); ONLY=arg("--only"); SHEETS="--sheets" in _args()
OUTDIR=os.path.join(REPO,"assets","buildings"); RDIR=os.path.join(REPO,"renders","art","town","apothecary")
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

def apoth_t1():
    # THE HERB STALL: open-fronted lean-to against a bank, patched canvas, make-do. 3.6 x 3.0 x ~2.5
    # posts
    for sx in(-1.7,1.7):
        box(sx,-1.3,1.05,.12,.12,2.1,"gray",rot=(0,.03*sx/1.7,0)); box(sx,1.25,.8,.12,.12,1.6,"gray")
    box(0,1.3,.9,3.6,.1,1.8,"wood2")                       # back wall boards
    for i in range(6): box(-1.5+i*.6,1.34,.9,.58,.03,1.76,"gray" if i%2 else "wood2")
    # patched canvas roof (slopes to back)
    box(0,0,2.0,3.9,3.0,.05,"canvas",rot=(.22,0,0)); box(-.9,-.3,2.06,1.1,.9,.03,"patch",rot=(.22,0,0)); box(1.0,.5,2.1,.8,.7,.03,"sack2",rot=(.22,0,0))
    box(0,-1.5,1.86,3.9,.04,.1,"canvas")                   # frayed valance
    for i in range(7): box(-1.8+i*.6,-1.52,1.78,.14,.03,.12,"canvas")
    # counter
    box(0,-.9,.5,3.0,.6,.08,"wood2"); box(0,-.9,.25,2.9,.5,.5,"dark")
    for sx in(-1.4,0,1.4): box(sx,-.9,.25,.08,.5,.5,"gray")
    # drying string with herbs
    box(0,-.6,1.75,3.2,.015,.015,"rope")
    for i in range(7): bundle(-1.4+i*.47,-.6,1.74,"herb" if i%2 else "herb2")
    # stock
    for i in range(5): jar(-1.2+i*.3,-.95,.54,.06,.14,("jar","jar2","jar")[i%3])
    box(1.1,-.9,.6,.44,.34,.1,"sack2"); box(.65,-.85,.58,.3,.3,.06,"wood3")
    box(-1.0,.2,.2,.9,.5,.4,"wood3"); box(-1.0,.2,.42,.8,.4,.05,"herb2")   # herb crate
    sack(1.2,.6,0,.3,.5,"sack"); sack(.8,.9,0,.25,.4,"sack2")
    box(-.2,1.1,1.2,.9,.03,.35,"cream",rot=(0,0,0)); letters(-.2,1.08,1.2,5,.09)  # chalked board: HERBS
    box(0,0,-.0,3.4,2.8,.03,"dark")                        # trodden floor
def apoth_t2():
    # THE APOTHECARY: timber-frame plaster shop, one storey + loft, tile roof. 4.6 x 3.8, ridge ~4.3
    x0,x1,y0,y1=-2.3,2.3,-1.9,1.9
    box(0,0,.12,4.7,3.9,.24,"stone")                       # plinth
    for sy,(yy) in((0,y0),(1,y1)): box(0,yy,1.5,4.6,.18,2.52,"plaster")
    for xx in(x0,x1): box(xx,0,1.5,.18,3.8,2.52,"plaster")
    # timber frame on front
    for xx in(-2.3,-.8,.8,2.3): box(xx,y0-.02,1.5,.12,.04,2.5,"wood3")
    for zz in(.3,1.5,2.75): box(0,y0-.02,zz,4.7,.04,.12,"wood3")
    # door (green) + counter hatch window with shutters
    box(1.35,y0-.05,.95,.8,.06,1.7,"door"); box(1.65,y0-.09,.95,.07,.04,.07,"gold"); box(1.35,y0-.09,1.9,.82,.06,.08,"wood3")
    box(-.9,y0-.05,1.35,1.7,.05,.9,"dark")                 # open hatch
    box(-.9,y0-.2,.9,1.9,.34,.07,"wood2")                  # counter shelf
    for s in(-1,1): box(-.9+s*1.0,y0-.11,1.35,.08,.05,1.0,"door",rot=(0,0,s*.9))
    # gable roof tiled (ridge along X) + gable fill
    gable(x0,x1,0,1.9,2.78,.5,.3,"terra","plaster")
    box(0,0,2.78+1.9*math.tan(.5)+.06,4.7,.16,.1,"brick")
    box(1.5,.9,3.9,.5,.5,1.1,"brick"); box(1.5,.9,4.5,.6,.6,.1,"stone")    # chimney
    # sign and flower boxes
    box(-2.0,y0-.35,2.55,.04,.7,.04,"iron"); sign(-2.0,y0-.7,2.25,.8,.5,"wood3",4)
    cone(-1.95,y0-.7,2.0,.1,.04,.02,"gold",seg=8)
    for xx in(-.9,): box(xx,y0-.3,.52,1.6,.22,.16,"wood2"); 
    for i in range(6): ball(-1.55+i*.13+.0,y0-.3,.66,.06,"herb" if i%2 else "purple")
    # drying rack of herbs beside door, jar rows visible in hatch
    box(2.05,y0-.35,1.2,.04,.04,2.1,"wood2"); box(2.05,y0-.35,2.2,.5,.03,.03,"wood2")
    for i in range(3): bundle(1.85+i*.18,y0-.35,2.18,"herb2")
    shelf_wall_jars(-1.6,-.2,y0+.15,.7,3)
    box(0,0,.26,4.4,3.6,.04,"wood2")
def apoth_t3():
    # THE STILL-HOUSE: stone ground floor, plaster loft, slate roof, brick chimney, copper still in a lean-to. 5.6 x 4.4 + 2.0 annex
    x0,x1,y0,y1=-2.8,2.8,-2.2,2.2
    box(0,0,.14,5.8,4.6,.28,"stone")
    for yy in(y0,y1): box(0,yy,1.6,5.6,.24,2.6,"flint")
    for xx in(x0,x1): box(xx,0,1.6,.24,4.4,2.6,"flint")
    for i in range(10): box(x0+.3+i*.55,y0-.13,1.6+(.7 if i%2 else -.7),.1,.03,.25,"stone")  # dressed quoins/stringcourse hint
    box(0,y0-.13,2.92,5.8,.06,.12,"stone")                 # stringcourse
    # loft storey: plaster+timber, slightly set back
    for yy in(y0+.1,y1-.1): box(0,yy,3.55,5.4,.2,1.35,"plaster")
    for xx in(x0+.1,x1-.1): box(xx,0,3.55,.2,4.2,1.35,"plaster")
    for xx in(-2.6,-1.3,0,1.3,2.6): box(xx,y0+.0,3.55,.12,.04,1.3,"wood3")
    box(0,y0+.0,2.95,5.5,.04,.1,"wood3"); box(0,y0+.0,4.2,5.5,.04,.1,"wood3")
    # ground floor: arched-ish door (iron bound), two glazed windows with bottles
    box(1.8,y0-.08,1.1,1.0,.08,2.0,"door"); 
    for zz in(.5,1.1,1.7): box(1.8,y0-.13,zz,1.0,.03,.06,"iron")
    box(1.8,y0-.13,2.15,1.1,.06,.12,"stone")
    for xx in(-1.8,-.1):
        box(xx,y0-.08,1.5,1.1,.05,1.0,"dark"); box(xx,y0-.1,1.5,1.0,.012,.9,"glass")
        box(xx,y0-.12,1.5,.04,.03,1.0,"wood3"); box(xx,y0-.12,1.5,1.1,.03,.04,"wood3")
        box(xx,y0-.2,.95,1.3,.24,.08,"stone")
        for i in range(4): jar(xx-.4+i*.27,y0-.2,.99,.06,.16,("jar","jar2","purple","jar")[i])
    for xx in(-1.8,.1,1.8): box(xx,y0+.0,3.6,.7,.05,.6,"dark"); box(xx,y0-.02,3.6,.62,.012,.5,"glass")
    # roof slate, steeper
    gable(x0-.1,x1+.1,0,2.3,4.22,.72,.35,"slate","plaster")
    box(0,0,4.22+2.3*math.tan(.72)+.07,5.9,.18,.1,"stone")
    # chimney, big brick stack on the gable end
    box(-2.5,0.5,4.8,.8,.8,2.6,"brick"); box(-2.5,.5,6.18,.95,.95,.14,"stone")
    for i in range(3): box(-2.5,.5-.0,3.6+i*.5,.82,.82,.04,"stone")
    # lean-to annex on the east side with the copper still
    box(4.1,0,.1,2.6,3.6,.2,"stone"); 
    for yy in(-1.7,1.7): box(4.1,yy,1.0,2.4,.14,1.7,"flint")
    box(5.3,0,1.0,.14,3.5,1.7,"flint")
    box(4.0,0,2.1,2.9,3.9,.07,"slate",rot=(0,-.2,0)); 
    cone(4.2,0,.75,.55,.55,1.0,"copper",seg=18); cone(4.2,0,1.5,.55,.2,.5,"copper",seg=18); ball(4.2,0,1.85,.2,"copper")
    box(4.2,0,.12,1.1,1.1,.22,"brick")                      # firebox
    cone(3.55,0,1.7,.04,.04,1.0,"copper",rot=(0,1.1,0),seg=8)   # the worm / still-arm
    cone(3.0,0,1.15,.05,.05,.5,"copper",seg=8)
    jar(2.95,-.45,.0,.12,.3,"jar"); jar(2.95,.45,.0,.12,.3,"jar2")
    # signboard, lantern, lettering
    box(-1.2,y0-.5,3.2,.04,.8,.04,"iron"); sign(-1.2,y0-.9,2.85,1.1,.6,"wood3",9)
    cone(-1.2,y0-.9,2.5,.14,.14,.03,"gold",seg=10)
    box(.5,y0-.25,2.6,.05,.4,.05,"iron"); box(.5,y0-.45,2.4,.2,.2,.3,"glass")
    # drying herbs under eaves
    box(0,y0-.45,3.0,3.0,.015,.015,"rope")
    for i in range(6): bundle(-1.3+i*.5,y0-.45,2.95,"herb" if i%2 else "herb2")
    box(0,0,.3,5.2,4.2,.04,"wood2")
BUILDERS={}
for t,f in((1,apoth_t1),(2,apoth_t2),(3,apoth_t3)): BUILDERS[f"town_apothecary_t{t}"]=(lambda f=f: f())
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
        clear_scene(); light(); gap=8.5
        for i,t in enumerate((1,2,3)):
            before=set(bpy.data.objects); BUILDERS[f"town_apothecary_t{t}"]()
            for o in bpy.data.objects:
                if o not in before and o.parent is None: o.location.x+=(i-1)*gap
        bpy.context.view_layer.update(); mn,mx=bounds(); zc=(mn[2]+mx[2])/2
        ground(0,0,(mx[0]-mn[0])*0.5+1,(mx[1]-mn[1])*0.6+1,"sack2")
        cam((0,0,zc),(mx[0]-mn[0])*1.5+4.5,0,12); render_to(os.path.join(RDIR,"town_apothecary_tiers_side_by_side.png"),0.04)
        cam((0,0,zc),(mx[0]-mn[0])*1.5+4.5,35,22); render_to(os.path.join(RDIR,"town_apothecary_tiers_three_quarter.png"),0.04)
    print("DONE",{k:[round(x,2) for x in v] for k,v in res.items()})
main()
