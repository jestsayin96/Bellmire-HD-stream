"""dockgen - THE TIMBER DOCKS, BUILDING TIER LADDER: t1, t2, t3. Helpers from markethallgen (Z-UP, front = Blender -Y = game +Z).

town.gd _build_docks() puts a timber dock on the river bank with a fisher on it; NO dock mesh ladder existed.
The pier runs from the bank (y=0) out over the water toward the FRONT (-y). Shore behind (y>0), water in front.
WEAR (rule 2): t1 a short plank walk on crooked stumps - gaps, a patch plank, a rowboat tied with a rope, a bucket.
t2 a sound timber deck on paired pilings, a rail, a net rack on the bank, crates, barrels, a skiff and a rowboat, one lantern.
t3 a brick quay at the root, a long deck with rails both sides, a hoist, a tile-roofed warehouse on the bank, a sailing boat, lanterns.
PLAINNESS (rule 1): a dock is a plank and a rope. No gold. The hoist hook is iron.

  blender -b -noaudio -P tools/art/dockgen.py -- --repo <repo> [--px 1024] [--only docks_t1]
"""
import bpy, bmesh, sys, os, math
from mathutils import Vector
import numpy as np

def _args(): return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a=_args(); return a[a.index(n)+1] if n in a else d
REPO=arg("--repo", r"C:\hd adventure\bellmire-art"); PX=int(arg("--px","1024")); ONLY=arg("--only")
OUTDIR=os.path.join(REPO,"assets","buildings"); RDIR=os.path.join(REPO,"renders","art","town","docks_sig")
os.makedirs(RDIR,exist_ok=True)
MEGAKIT=os.path.join(r"C:\hd adventure\_packs\Medieval_Village_MegaKit", r"Medieval Village MegaKit[Standard]\FBX")
HERO=os.path.join(REPO,"addons","kaykit_character_pack_adventures","Characters","gltf","Knight.glb")
BODY={"Knight_Body","Knight_Head","Knight_Helmet","Knight_ArmLeft","Knight_ArmRight","Knight_LegLeft","Knight_LegRight","Knight_Cape"}
TINT={"MI_Brick":(.50,.44,.40),"MI_UnevenBrick":(.52,.47,.42),"MI_Plaster":(.86,.80,.68),"MI_RockTrim":(.45,.43,.40),
"MI_RoundTiles":(.55,.27,.20),"MI_WoodTrim":(.38,.26,.15),"MI_WoodTrim_Wear":(.30,.21,.13),"MI_WindowGlass":(.45,.60,.70),
"MI_MetalOrnaments":(.16,.16,.18),"MI_Vine":(.2,.4,.15),"MI_Cobble":(.46,.44,.40),"MI_Grass":(.2,.35,.12),"MI_Dirt":(.35,.25,.15)}
KIT=set(TINT)
WATER_Z=-0.35

NOCLEAR=False
def clear_scene():
    if NOCLEAR: return
    for o in list(bpy.data.objects): bpy.data.objects.remove(o,do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users==0: bpy.data.meshes.remove(m)

def put(name,x=0,y=0,z=0,rz=0):
    p=os.path.join(MEGAKIT,name+".fbx")
    assert os.path.exists(p), "MISSING PIECE "+name
    before=set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=p)
    new=[o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.parent is None:
            o.rotation_euler.z+=math.radians(rz); o.location=(x,y,z)
    bpy.context.view_layer.update(); return new

def rename_materials():
    for m in bpy.data.materials:
        b=m.name.split(".")[0]
        if b in KIT: m.name=b

def tint():
    for m in bpy.data.materials:
        c=TINT.get(m.name.split(".")[0])
        if c is None: continue
        m.use_nodes=True
        nt=m.node_tree; bs=nt.nodes.get("Principled BSDF")
        if bs:
            for l in list(bs.inputs["Base Color"].links): nt.links.remove(l)
            bs.inputs["Base Color"].default_value=(*c,1)

def mat(n):
    m=bpy.data.materials.get(n)
    if m is None:
        m=bpy.data.materials.new(n); m.use_nodes=True
    return m
def cmat(n,c,emit=0.0):
    m=mat(n); bs=m.node_tree.nodes.get("Principled BSDF")
    if bs:
        bs.inputs["Base Color"].default_value=(*c,1)
        if emit>0:
            try: bs.inputs["Emission Color"].default_value=(*c,1); bs.inputs["Emission Strength"].default_value=emit
            except Exception: pass
    return m

def box(name,cx,cy,cz,sx,sy,sz,mn="MI_WoodTrim",rx=0,rz=0):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1.0)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    o.scale=(sx,sy,sz); o.location=(cx,cy,cz); o.rotation_euler=(math.radians(rx),0,math.radians(rz)); me.materials.append(mat(mn)); return o
def cyl_z(name,cx,cy,cz,r,h,mn,seg=12):
    bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,segments=seg,radius1=r,radius2=r,depth=h)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    o.location=(cx,cy,cz); me.materials.append(mat(mn)); return o
def door_marker(y,name):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=0.1); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); o.location=(0,y,0); o.hide_render=True

def lantern(x,y,z,glow=3.0):
    cmat("MI_LanternGlow",(1.0,.78,.38),glow)
    box("LanternCase",x,y,z,0.2,0.2,0.3,"MI_MetalOrnaments"); box("LanternLight",x,y,z,0.14,0.14,0.2,"MI_LanternGlow")
def barrel(x,y,z=0.0,r=0.28,h=0.7):
    cyl_z("Barrel",x,y,z+h/2,r,h,"MI_WoodTrim"); box("BarrelHoop",x,y,z+h*0.5,2*r+0.02,2*r+0.02,0.04,"MI_MetalOrnaments")
def sacks(x,y,z,n=3):
    cmat("MI_Sack",(.62,.52,.36))
    for i in range(n): box("Sack",x+0.3*i-0.3,y+((i*7)%3-1)*0.08,z+0.22,0.34,0.26,0.44,"MI_Sack")
def crate(x,y,z,s=0.55): box("Crate",x,y,z+s/2,s,s,s,"MI_WoodTrim_Wear")
def rope(x0,y0,z0,x1,y1,z1,t=0.05):
    cmat("MI_Rope",(.55,.47,.30))
    dx,dy,dz=x1-x0,y1-y0,z1-z0; L=math.sqrt(dx*dx+dy*dy+dz*dz)
    o=box("Rope",(x0+x1)/2,(y0+y1)/2,(z0+z1)/2,t,t,L,"MI_Rope")
    o.rotation_mode='QUATERNION'; o.rotation_quaternion=Vector((0,0,1)).rotation_difference(Vector((dx,dy,dz)).normalized())
def piling(x,y,top,r=0.13,mn="MI_WoodTrim",bottom=-1.3,seg=8):
    cyl_z("Piling",x,y,(top+bottom)/2,r,top-bottom,mn,seg)
def planks(y_from,y_to,x_w,z,mn="MI_WoodTrim",step=0.34,gap=0.04,thick=0.07,skip=(),patch=(),jitter=0.0):
    """deck planks laid across x, n of them along y (toward -y)."""
    n=int(abs(y_to-y_from)/step); k=0
    for i in range(n):
        y=y_from-(i+0.5)*step
        if i in skip: continue
        zz=z+(((i*13)%5-2)*jitter)
        m="MI_PatchPlank" if i in patch else mn
        box("Plank",0,y,zz,x_w,step-gap,thick,m)
def boat(x,y,length=3.0,beam=1.2,col=(.34,.27,.19),mast=None,sail=None,z=WATER_Z+0.12):
    """v2: a LOFTED hull (closed shell with wall thickness): full stern, pointed bow, sheer that rises toward the bow, flat bottom
    that lifts at the stem. Bow toward -y. Hull colour is a variable of wear. Thwarts, mast and sail stay boxes."""
    cmat("MI_Hull",col); cmat("MI_HullIn",(col[0]*.8,col[1]*.8,col[2]*.8))
    N=10; th=0.05
    me=bpy.data.meshes.new("Hull"); bm=bmesh.new()
    def st(i,inner):
        t_=i/(N-1.0); yy=y+length/2-length*t_
        w=beam/2*(1.0-t_**2.4)+0.025; wb=w*0.62; hh=0.46+0.34*t_**2.2; zb=0.0+0.16*t_**3
        if inner:
            w-=th; wb=max(wb-th,0.01); zb+=th; hh+=0.0
        return [bm.verts.new((x-w,yy,z+hh)),bm.verts.new((x-wb,yy,z+zb)),bm.verts.new((x+wb,yy,z+zb)),bm.verts.new((x+w,yy,z+hh))]
    O=[st(i,False) for i in range(N)]; I=[st(i,True) for i in range(N)]
    for i in range(N-1):
        for k in range(3):
            bm.faces.new((O[i][k],O[i][k+1],O[i+1][k+1],O[i+1][k]))
            bm.faces.new((I[i][k],I[i+1][k],I[i+1][k+1],I[i][k+1]))
        bm.faces.new((O[i][0],O[i+1][0],I[i+1][0],I[i][0])); bm.faces.new((O[i][3],I[i][3],I[i+1][3],O[i+1][3]))
    for S_ in (0,N-1):
        for k in range(3): bm.faces.new((O[S_][k],O[S_][k+1],I[S_][k+1],I[S_][k]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new("Hull",me); bpy.context.scene.collection.objects.link(o); me.materials.append(mat("MI_Hull"))
    for dy in (-0.3,0.45): box("Thwart",x,y+dy*length/3,z+0.30,beam*0.8,0.22,0.05,"MI_HullIn")
    if mast:
        box("Mast",x,y-length*0.15,z+mast/2,0.12,0.12,mast,"MI_WoodTrim"); box("Boom",x,y+length*0.05,z+1.0,0.07,length*0.45,0.07,"MI_WoodTrim")
    if sail:
        cmat("MI_Sail",(.72,.68,.58)); box("Sail",x,y-length*0.05+0.0,z+1.0+sail/2,0.03,length*0.40,sail,"MI_Sail")

# ============================ BUILDERS ============================
def docks_t1():
    clear_scene()
    cmat("MI_PatchPlank",(.48,.38,.24))
    # a short crooked plank walk: 7 m, 2.0 wide, low, planks with gaps, one patch plank and one missing
    planks(0.0,-7.0,2.0,0.38,"MI_WoodTrim_Wear",skip=(9,),patch=(5,),jitter=0.012)
    for x in (-0.75,0.75): box("Stringer",x,-3.6,0.28,0.18,7.4,0.14,"MI_WoodTrim_Wear")
    for i,(x,y) in enumerate(((-0.95,-0.6),(0.95,-0.9),(-0.95,-2.9),(0.95,-3.2),(-0.95,-5.3),(0.95,-5.0),(-0.9,-6.8),(0.9,-6.7))):
        piling(x,y,0.55-0.06*(i%3),0.12,"MI_WoodTrim_Wear")
    piling(0.0,-7.35,1.25,0.14,"MI_WoodTrim_Wear")                       # the mooring post at the end
    box("Mooring",0.0,-7.35,1.0,0.5,0.1,0.1,"MI_WoodTrim_Wear")
    boat(-2.0,-4.6,2.8,1.1,(.30,.24,.17))
    rope(-1.45,-6.0,0.35,-0.15,-7.3,0.9)
    cyl_z("Bucket",0.6,-1.4,0.38+0.16,0.17,0.32,"MI_WoodTrim_Wear"); box("BucketBand",0.6,-1.4,0.55,0.38,0.38,0.03,"MI_MetalOrnaments")
    cmat("MI_Basket",(.50,.40,.22)); box("Basket",-0.55,-1.9,0.38+0.17,0.5,0.4,0.34,"MI_Basket")
    cmat("MI_RopeCoil",(.55,.47,.30)); cyl_z("RopeCoil",0.55,-6.1,0.38+0.06,0.26,0.12,"MI_RopeCoil")
    door_marker(0.0,"Door_Docks_T1")
    rename_materials()

def docks_t2():
    clear_scene()
    # sound deck, 9 m x 2.6, paired pilings, a rail along both sides of the outer half
    planks(0.0,-9.0,2.6,0.58,"MI_WoodTrim",step=0.36,gap=0.03)
    for x in (-1.0,0.0,1.0): box("Stringer",x,-4.6,0.45,0.2,9.4,0.18,"MI_WoodTrim")
    for y in (-0.6,-3.0,-5.4,-7.8):
        for x in (-1.2,1.2): piling(x,y,0.7,0.14)
    for s in (-1,1):
        for y in (-3.6,-5.4,-7.2,-9.0): box("RailPost",s*1.3,y,0.58+0.5,0.12,0.12,1.0,"MI_WoodTrim")
        box("Rail",s*1.3,-6.3,1.45,0.1,5.6,0.09,"MI_WoodTrim"); box("RailLow",s*1.3,-6.3,1.0,0.08,5.6,0.07,"MI_WoodTrim")
    for y in (-9.0,):
        for x in (-1.2,1.2): piling(x,y,1.35,0.15)
    box("EndBeam",0,-9.2,1.3,2.8,0.16,0.14,"MI_WoodTrim")
    # lantern post
    box("LanternPost",1.3,-2.2,0.58+0.9,0.12,0.12,1.8,"MI_WoodTrim"); box("LanternArm",1.15,-2.2,0.58+1.7,0.3,0.06,0.06,"MI_MetalOrnaments"); lantern(1.0,-2.2,0.58+1.5,2.5)
    # goods on the deck
    crate(-0.7,-1.5,0.62,0.6); crate(-0.7,-2.15,0.62,0.5); crate(0.8,-4.2,0.62,0.55); barrel(-0.8,-4.6,0.62); barrel(-0.4,-4.3,0.62)
    sacks(0.6,-1.3,0.62,3)
    # net rack on the bank: two posts, a beam, a net hung to dry
    for x in (2.8,5.4): box("RackPost",x,2.2,1.2,0.14,0.14,2.4,"MI_WoodTrim")
    box("RackBeam",4.1,2.2,2.35,2.8,0.12,0.12,"MI_WoodTrim")
    cmat("MI_Net",(.40,.36,.28)); box("Net",4.1,2.2,1.65,2.5,0.04,1.2,"MI_Net")
    boat(-2.5,-4.2,3.2,1.2,(.34,.26,.18)); boat(2.6,-6.2,2.6,1.0,(.28,.33,.30))
    rope(-1.9,-5.6,0.5,-1.2,-5.4,0.8); rope(2.0,-7.2,0.5,1.25,-7.8,0.9)
    door_marker(0.0,"Door_Docks_T2")
    rename_materials()

def docks_t3():
    clear_scene()
    # brick quay at the root: solid, cobbled top
    box("QuayBody",0,-1.8,0.35,4.0,3.6,1.8,"MI_UnevenBrick"); box("QuayTop",0,-1.8,1.28,4.15,3.75,0.1,"MI_Cobble")
    # timber deck beyond the quay at the quay's top height
    TOP=1.26
    planks(-3.6,-11.0,3.4,TOP-0.04,"MI_WoodTrim",step=0.38,gap=0.03,thick=0.08)
    for x in (-1.4,0,1.4): box("Stringer",x,-7.3,TOP-0.25,0.22,7.6,0.2,"MI_WoodTrim")
    for y in (-4.4,-6.4,-8.4,-10.4):
        for x in (-1.6,1.6): piling(x,y,TOP-0.1,0.17,"MI_WoodTrim",-0.75,10)
    for s in (-1,1):
        for y in (-4.2,-6.2,-8.2,-10.2): box("RailPost",s*1.75,y,TOP+0.52,0.14,0.14,1.1,"MI_WoodTrim"); box("RailCap",s*1.75,y,TOP+1.1,0.2,0.2,0.06,"MI_UnevenBrick")
        box("Rail",s*1.75,-7.2,TOP+0.95,0.1,6.2,0.09,"MI_WoodTrim"); box("RailLow",s*1.75,-7.2,TOP+0.5,0.08,6.2,0.07,"MI_WoodTrim")
    # the hoist: a post, a jib out over the water, a rope, an iron hook and a crate
    box("HoistPost",1.55,-5.0,TOP+1.7,0.28,0.28,3.4,"MI_WoodTrim"); box("HoistJib",0.6,-5.0,TOP+3.15,2.2,0.2,0.2,"MI_WoodTrim")
    box("HoistBrace",1.1,-5.0,TOP+2.6,1.2,0.12,0.12,"MI_WoodTrim",rx=0)
    rope(-0.35,-5.0,TOP+3.05,-0.35,-5.0,TOP+1.5); box("Hook",-0.35,-5.0,TOP+1.42,0.12,0.06,0.18,"MI_MetalOrnaments"); crate(-0.35,-5.0,TOP+0.7,0.62)
    # goods
    barrel(-1.1,-3.8,TOP-0.04); barrel(-0.6,-3.8,TOP-0.04); barrel(-0.85,-3.8,TOP+0.66,0.26,0.6)
    sacks(0.9,-3.7,TOP-0.04,4)
    # quay lanterns on posts
    for x in (-1.9,1.9):
        box("LampPost",x,-0.4,TOP+1.0,0.16,0.16,2.0,"MI_MetalOrnaments"); lantern(x,-0.4,TOP+2.15,3.0)
    # warehouse on the bank (v2: walls fitted to the MegaKit roof, brick gable ends, a hay door): the town keeps its salt, rope and nets here
    WX,WY=4.4,3.9
    box("Warehouse",WX,WY,1.35,4.2,6.0,2.7,"MI_UnevenBrick")
    box("WhDoor",WX,WY-3.05,0.9,1.1,0.1,1.8,"MI_WoodTrim_Wear"); box("WhDoorBand",WX,WY-3.1,0.9,1.15,0.04,0.12,"MI_MetalOrnaments")
    box("WhDoorBand",WX,WY-3.1,1.45,1.15,0.04,0.12,"MI_MetalOrnaments")
    box("WhWin",WX-1.4,WY-3.05,1.5,0.6,0.08,0.7,"MI_WindowGlass"); box("WhWin",WX+1.4,WY-3.05,1.5,0.6,0.08,0.7,"MI_WindowGlass")
    put("Roof_RoundTiles_4x6",WX,WY,2.7)
    for sy in (-1,1):   # brick gable infill under the roof's gable ends
        bmg=bmesh.new(); hw=2.05; zb=2.6; za=6.15; ty=0.3
        vs=[bmg.verts.new(p) for p in ((-hw,-ty/2,zb),(hw,-ty/2,zb),(0,-ty/2,za),(-hw,ty/2,zb),(hw,ty/2,zb),(0,ty/2,za))]
        for f in ((0,2,1),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)): bmg.faces.new([vs[i] for i in f])
        bmesh.ops.recalc_face_normals(bmg,faces=bmg.faces[:])
        mg=bpy.data.meshes.new("Gable"); bmg.to_mesh(mg); bmg.free()
        og=bpy.data.objects.new("Gable",mg); bpy.context.scene.collection.objects.link(og); mg.materials.append(mat("MI_UnevenBrick"))
        og.location=(WX,WY+sy*2.95,0)
    box("HayDoor",WX,WY-3.12,3.9,0.7,0.06,0.9,"MI_WoodTrim_Wear"); box("HayDoorBeam",WX,WY-3.16,4.5,0.12,0.12,0.7,"MI_WoodTrim"); box("HayDoorBeam",WX,WY-3.5,4.62,0.1,0.8,0.1,"MI_WoodTrim")
    put("Prop_Chimney",WX+1.0,WY+0.4,2.9)
    put("Prop_Wagon",-4.4,2.6,0,0)
    # sailing boat: stepped mast, a plain sail
    boat(-3.9,-6.0,4.6,1.7,(.26,.22,.17),mast=3.6,sail=2.3)
    rope(-3.1,-4.0,0.6,-1.8,-4.2,TOP-0.1); rope(-3.1,-7.8,0.6,-1.8,-8.1,TOP-0.1)
    door_marker(0.0,"Door_Docks_T3")
    rename_materials()

BUILDERS={"docks_t1":docks_t1,"docks_t2":docks_t2,"docks_t3":docks_t3}
ORDER=("docks_t1","docks_t2","docks_t3")

def meshes(): return [o for o in bpy.data.objects if o.type=='MESH' and not o.hide_render and not o.name.startswith("Ground")]
def bounds():
    mn=[1e9]*3; mx=[-1e9]*3
    for o in meshes():
        for c in o.bound_box:
            w=o.matrix_world@Vector(c)
            for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
    return mn,mx

def plane(name,cx,cy,z,sx,sy,mn_name):
    bm=bmesh.new(); bmesh.ops.create_grid(bm,x_segments=1,y_segments=1,size=1.0)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    o.scale=(sx,sy,1); o.location=(cx,cy,z); me.materials.append(mat(mn_name)); return o
def world_ground(cx,ymin,ymax_bank,sx,mn_bank):
    """bank behind (y 0..ymax_bank), water in front (ymin..0). Names start Ground so bounds ignore them."""
    cmat("MI_Water",(.16,.28,.33))
    plane("Ground_Water",cx,(ymin+1.5)/2,WATER_Z,sx,(1.5-ymin)/2,"MI_Water")   # runs 1.5 m under the bank so no seam shows
    plane("Ground_Bank",cx,ymax_bank/2-0.1,-0.03,sx,(ymax_bank+0.2)/2,mn_bank)

def cam(target,dist,az,el):
    c=bpy.data.cameras.get("Cam") or bpy.data.cameras.new("Cam"); c.lens=50
    o=bpy.data.objects.get("Cam") or bpy.data.objects.new("Cam",c)
    if o.name not in bpy.context.scene.objects: bpy.context.scene.collection.objects.link(o)
    a=math.radians(az); e=math.radians(el); tx,ty,tz=target
    o.location=(tx+dist*math.cos(e)*math.sin(a), ty-dist*math.cos(e)*math.cos(a), tz+dist*math.sin(e))
    o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
    bpy.context.scene.camera=o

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

def render_to(path):
    bpy.context.scene.render.filepath=path; bpy.ops.render.render(write_still=True)
    img=bpy.data.images.load(path); a=np.array(img.pixels[:]).reshape(img.size[1],img.size[0],4)[:,:,3]
    opaque=int((a>0.01).sum()); border=int((a[0]>0.01).sum()+(a[-1]>0.01).sum()+(a[:,0]>0.01).sum()+(a[:,-1]>0.01).sum())
    frac=opaque/a.size
    print(f"RENDER {os.path.basename(path)} opaque={opaque} ({100*frac:.1f}%) border={border}")
    bpy.data.images.remove(img)
    assert opaque>100, "BLANK "+path; assert border==0, "BORDER "+path
    assert frac>0.04, f"TOO SMALL IN FRAME {100*frac:.1f}% - reframe"
    return opaque

def hero(x,y,z):
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=HERO)
    new=[o for o in bpy.data.objects if o not in before]
    arm=next((o for o in new if o.type=='ARMATURE'),None)
    if arm and "Idle" in bpy.data.actions:
        arm.animation_data_create(); arm.animation_data.action=bpy.data.actions["Idle"]; bpy.context.scene.frame_set(1)
    for o in new:
        if o.type=='MESH' and o.name.split(".")[0] not in BODY: o.hide_render=True
    for o in new:
        if o.parent is None: o.location=(o.location.x+x,o.location.y+y,o.location.z+z)
    bpy.context.view_layer.update(); return new

def export(name):
    p=os.path.join(OUTDIR,name+".glb")
    bpy.ops.export_scene.gltf(filepath=p,export_format='GLB',use_selection=False,export_apply=True,export_materials='EXPORT',export_image_format='JPEG')
    print("EXPORTED",p,os.path.getsize(p)); return p

DECK={"docks_t1":0.42,"docks_t2":0.62,"docks_t3":1.30}
def main():
    setup(PX); light(); res={}
    for key in ([ONLY] if ONLY else ORDER):
        BUILDERS[key](); tint(); light(); bpy.context.view_layer.update()
        mn,mx=bounds(); dims=[mx[i]-mn[i] for i in range(3)]
        cx=(mn[0]+mx[0])/2; cy=(mn[1]+mx[1])/2; cz=(mn[2]+mx[2])/2
        print(f"{key} FOOTPRINT x={dims[0]:.2f} depth={dims[1]:.2f} height={dims[2]:.2f} min={[round(v,2) for v in mn]} max={[round(v,2) for v in mx]}")
        export("town_"+key)
        world_ground(cx,mn[1]-1.2,mx[1]+2.0,max(dims[0],dims[1])*0.5+1.5,"MI_Cobble" if key.endswith("3") else "MI_Dirt"); tint()
        d=max(dims)*2.9
        for v,az in (("front",0),("side",90),("back",180)):
            cam((cx,cy,cz),d,az,22); render_to(os.path.join(RDIR,f"town_{key}_{v}.png"))
        h=hero(0.0,-1.8,DECK[key]); cam((cx,cy,cz),d,28,22); render_to(os.path.join(RDIR,f"town_{key}_hero.png"))
        for o in h: bpy.data.objects.remove(o,do_unlink=True)
        res[key]=[round(v,2) for v in dims]
    if len(res)==3:
        clear_scene(); light(); gap=15.0
        global NOCLEAR; NOCLEAR=True
        for i,key in enumerate(ORDER):
            before=set(bpy.data.objects); BUILDERS[key](); tint()
            for o in bpy.data.objects:
                if o not in before and o.parent is None: o.location.x+=(i-1)*gap
        bpy.context.view_layer.update()
        world_ground(0,-13.0,9.0,23.5,"MI_Dirt"); tint()
        bpy.context.scene.render.resolution_x=2000; bpy.context.scene.render.resolution_y=900
        cam((0,-2.0,1.5),76,14,24); render_to(os.path.join(RDIR,"town_docks_tiers_side_by_side.png"))
    print("DONE",res)
main()
