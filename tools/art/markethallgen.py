"""markethallgen - THE MARKET HALL, BUILDING TIER LADDER: t1, t2, t3. Derived from bankgen (Z-UP, modular grid, front = Blender -Y = game +Z).

The market square has staged stalls (marketbuild.py); the MARKET HALL is the covered roof over the trade. NO hall mesh existed.
WEAR (rule 2): t1 an open shed - rough posts, old patched roof, trestles and sacks. t2 brick knee walls, tile roof, counters with awnings,
a scale on a bracket. t3 brick arcade below, plaster storey above (the hall of the weights), two chimneys, a market bell, lanterns.
PLAINNESS (rule 1): a market is a roof and a counter. No gold. The bell is iron.

  blender -b -noaudio -P tools/art/markethallgen.py -- --repo <repo> [--px 1024] [--only markethall_t1]
"""
import bpy, bmesh, sys, os, math
from mathutils import Vector
import numpy as np

def _args(): return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a=_args(); return a[a.index(n)+1] if n in a else d
REPO=arg("--repo", r"C:\hd adventure\bellmire-art"); PX=int(arg("--px","1024")); ONLY=arg("--only")
OUTDIR=os.path.join(REPO,"assets","buildings"); RDIR=os.path.join(REPO,"renders","art","town","markethall_sig")
os.makedirs(RDIR,exist_ok=True)
MEGAKIT=os.path.join(r"C:\hd adventure\_packs\Medieval_Village_MegaKit", r"Medieval Village MegaKit[Standard]\FBX")
HERO=os.path.join(REPO,"addons","kaykit_character_pack_adventures","Characters","gltf","Knight.glb")
BODY={"Knight_Body","Knight_Head","Knight_Helmet","Knight_ArmLeft","Knight_ArmRight","Knight_LegLeft","Knight_LegRight","Knight_Cape"}
TINT={"MI_Brick":(.50,.44,.40),"MI_UnevenBrick":(.52,.47,.42),"MI_Plaster":(.86,.80,.68),"MI_RockTrim":(.45,.43,.40),
"MI_RoundTiles":(.55,.27,.20),"MI_WoodTrim":(.38,.26,.15),"MI_WoodTrim_Wear":(.30,.21,.13),"MI_WindowGlass":(.45,.60,.70),
"MI_MetalOrnaments":(.16,.16,.18),"MI_Vine":(.2,.4,.15),"MI_Cobble":(.46,.44,.40),"MI_Grass":(.2,.35,.12),"MI_Dirt":(.35,.25,.15)}
KIT=set(TINT)
PLOT=(7.76,9.66)
H=3.123   # one storey

NOCLEAR=False
def clear_scene():
    if NOCLEAR: return
    for o in list(bpy.data.objects): bpy.data.objects.remove(o,do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users==0: bpy.data.meshes.remove(m)

def put(name,x=0,y=0,z=0,rz=0):
    """Import a MegaKit piece. x,y,z are Blender metres (y = depth, front is -y). rz degrees about Z."""
    p=os.path.join(MEGAKIT,name+".fbx")
    assert os.path.exists(p), "MISSING PIECE "+name
    before=set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=p)
    new=[o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.parent is None:
            o.rotation_euler.z+=math.radians(rz)
            o.location=(x,y,z) if rz==0 else _rot(o,x,y,z,rz)
    bpy.context.view_layer.update(); return new
def _rot(o,x,y,z,rz):
    o.location=(x,y,z); return o.location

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

def box(name,cx,cy,cz,sx,sy,sz,mn="MI_WoodTrim"):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1.0)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    o.scale=(sx,sy,sz); o.location=(cx,cy,cz); me.materials.append(mat(mn)); return o

def post(x,y,h,r=0.07,mn="MI_WoodTrim"):
    return box("Post",x,y,h/2,2*r,2*r,h,mn)

def door_marker(y,name):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=0.1); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); o.location=(0,y,0); o.hide_render=True

# ---- modular shell: kind in {"brick","plaster"}; z0 = floor base
def shell(kind,z0=0.0,door=None,win=None,thin=(),shut=False):
    W="Wall_UnevenBrick" if kind=="brick" else "Wall_Plaster"
    def wall(variant,x,y,rz,tag=None):
        put(f"{W}_{variant}",x,y,z0,rz)
    # front y=-4 (rz 0), back y=+4 (rz 180)
    for x in (-2,0,2):
        v="Straight"
        if door and x==0: v=door[0]
        elif win and x==win[0]: v=win[1]
        wall(v,x,-4,0)
        if door and x==0 and door[1]: put(door[1],x-0.5,-4,z0,0)
        if win and x==win[0] and win[2]: put(win[2],x,-4,z0,0)
    for x in (-2,0,2):
        wall("Straight",x,4,180)
    for y in (-3,-1,1,3):
        for sx,rz in ((-3,-90),(3,90)):
            v="Straight"
            if y in thin: v="Window_Thin_Round"
            wall(v,sx,y,rz)
            if y in thin: put("Window_Thin_Round1",sx,y,z0,rz)
    for cx,cy,r in ((-3,-4,0),(3,-4,90),(3,4,180),(-3,4,-90)):
        put("Corner_Exterior_Brick" if kind=="brick" else "Corner_Exterior_Wood",cx,cy,z0,r)

def floors(name,z0=0.0):
    for x in (-2,0,2):
        for y in (-3,-1,1,3): put(name,x,y,z0)

def board(x,y,w=1.4,h=0.9,y0=1.0):
    post(x-w/2,y,y0+h+0.2,0.06); post(x+w/2,y,y0+h+0.2,0.06); box("Board",x,y,y0+h/2,w,0.05,h)

def _t2_t3(stone_upper):
    shell("brick",0,door=("Door_Round","Door_8_Round"),win=(-2,"Window_Wide_Round","Window_Wide_Round1"),thin=(1,))
    floors("Floor_UnevenBrick")
    up="brick" if stone_upper else "plaster"
    shell(up,H,win=(0,"Window_Wide_Round","Window_Wide_Round1"),thin=(1,))
    floors("Floor_WoodDark",H)
    put("Roof_RoundTiles_6x8",0,0,2*H)
    put("Roof_Front_Brick6",0,-4,2*H,0); put("Roof_Front_Brick6",0,4,2*H,180)

# ======== SIGNATURE PASS (30 Nov 2026 CT): the guild is the place that POSTS WORK. Boards, bills, a shingle, a rack.
def cmat(n,c,emit=0.0):
    m=bpy.data.materials.get(n)
    if m is None:
        m=bpy.data.materials.new(n); m.use_nodes=True
    bs=m.node_tree.nodes.get("Principled BSDF")
    if bs:
        bs.inputs["Base Color"].default_value=(*c,1)
        if emit>0:
            try:
                bs.inputs["Emission Color"].default_value=(*c,1); bs.inputs["Emission Strength"].default_value=emit
            except Exception: pass
    return m
PAPERS=[(.86,.82,.68),(.78,.72,.56),(.90,.88,.78),(.70,.62,.46),(.82,.76,.62),(.92,.90,.82)]
def bills(x,y,n,y0,w,cols=3,s=1.0,z_gap=0.34,x_gap=0.34):
    """n pinned bills in a grid on a board facing -y; y is board plane. Plain paper, slightly different each."""
    k=0
    for r in range(99):
        for c in range(cols):
            if k>=n: return
            bx=x-(cols-1)*x_gap/2+c*x_gap+((k*37)%5-2)*0.012
            bz=y0-r*z_gap
            p=PAPERS[k%len(PAPERS)]
            m=cmat("MI_Bill%d"%(k%len(PAPERS)),p)
            b=box("Bill",bx,y-0.04,bz,0.24*s,0.012,(0.30+0.04*(k%3))*s,"MI_Bill%d"%(k%len(PAPERS)))
            k+=1
def shingle(x,z,mn="MI_WoodTrim_Wear",w=0.9,h=0.28):
    """hanging trade sign: bracket out from the wall, plank hung below. Sword-and-nothing: a plain bar and a cross."""
    box("Bracket",x,-4.25,z+h/2+0.1,0.06,0.55,0.06,"MI_MetalOrnaments")
    box("ShingleArm",x,-4.5,z+h/2+0.05,0.05,0.05,0.12,"MI_MetalOrnaments")
    box("Shingle",x,-4.5,z-0.0,w,0.05,h,mn)
def rack(x,y,n,rz=0):
    """weapon rack: two posts, a rail, n blades/staves standing in it."""
    post(x-0.7,y,1.3,0.05,"MI_WoodTrim"); post(x+0.7,y,1.3,0.05,"MI_WoodTrim")
    box("RackRail",x,y,0.55,1.5,0.07,0.07,"MI_WoodTrim"); box("RackRail",x,y,0.95,1.5,0.07,0.07,"MI_WoodTrim")
    cmat("MI_Blade",(.62,.64,.68)); 
    for i in range(n):
        bx=x-0.55+i*(1.1/max(1,n-1))
        if i%3==2: box("Staff",bx,y,0.8,0.05,0.05,1.7,"MI_WoodTrim")
        else:
            box("Blade",bx,y,0.85,0.06,0.02,1.15,"MI_Blade"); box("Hilt",bx,y,0.30,0.06,0.02,0.12,"MI_MetalOrnaments"); box("Guard",bx,y,0.38,0.22,0.03,0.04,"MI_MetalOrnaments")
def dummy(x,y):
    post(x,y,1.7,0.07); box("DummyArm",x,y,1.35,0.9,0.07,0.07,"MI_WoodTrim")
    cmat("MI_Sack",(.62,.52,.36)); box("DummyBody",x,y,1.1,0.38,0.26,0.6,"MI_Sack"); box("DummyHead",x,y,1.65,0.26,0.26,0.26,"MI_Sack")
    box("DummyFoot",x,y,0.04,0.7,0.7,0.08,"MI_WoodTrim")
def lantern(x,y,z,glow=3.0):
    cmat("MI_LanternGlow",(1.0,.78,.38),glow)
    box("LanternCase",x,y,z,0.2,0.2,0.3,"MI_MetalOrnaments"); box("LanternLight",x,y,z,0.14,0.14,0.2,"MI_LanternGlow")
def banner(x,y,z_top,h=1.5,w=0.55,col=(.45,.12,.12)):
    cmat("MI_GuildBanner",col); box("BannerCloth",x,y,z_top-h/2,w,0.03,h,"MI_GuildBanner")
    box("BannerBar",x,y,z_top,w+0.1,0.05,0.05,"MI_WoodTrim")


def cyl(name,cx,cy,cz,r,h,mn,axis="y"):
    bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,segments=18,radius1=r,radius2=r,depth=h)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    if axis=="y": o.rotation_euler=(math.radians(90),0,0)
    o.location=(cx,cy,cz); me.materials.append(mat(mn)); return o
def bars(x,z,w,h,n,y=-4.1,mn="MI_MetalOrnaments"):
    """iron bars over a front window: n uprights and two rails, standing off the wall."""
    for k in range(n):
        bx=x-w/2+k*(w/max(1,n-1)); box("Bar",bx,y,z,0.06,0.06,h,mn)
    box("BarRail",x,y,z+h/2,w,0.07,0.07,mn); box("BarRail",x,y,z-h/2,w,0.07,0.07,mn)
def chest(x,y,s=1.0,iron=True):
    cmat("MI_ChestWood",(.30,.20,.11))
    box("ChestBody",x,y,0.28*s,0.9*s,0.55*s,0.56*s,"MI_ChestWood"); box("ChestLid",x,y,0.62*s,0.92*s,0.57*s,0.12*s,"MI_ChestWood")
    if iron:
        for dx in (-0.28,0.28): box("ChestStrap",x+dx*s,y-0.285*s,0.4*s,0.07*s,0.02,0.56*s,"MI_MetalOrnaments")
        box("Padlock",x,y-0.30*s,0.52*s,0.10*s,0.04,0.13*s,"MI_MetalOrnaments")
def coin(x,z,r=0.3):
    cmat("MI_CoinSign",(.62,.50,.20)); cyl("CoinSign",x,-4.5,z,r,0.05,"MI_CoinSign")
def strap_door(z0=0.0):
    """iron straps across the front door (door is x=-0.5..0.5 at y=-4)."""
    for zz in (0.55,1.2,1.85): box("DoorStrap",0,-4.13,z0+zz,1.0,0.03,0.07,"MI_MetalOrnaments")


def cyl_z(name,cx,cy,cz,r,h,mn):
    bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,segments=14,radius1=r,radius2=r,depth=h)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    o.location=(cx,cy,cz); me.materials.append(mat(mn)); return o
def old_roof(z):
    for o in put("Roof_RoundTiles_6x8",0,0,z)+put("Roof_Front_Brick6",0,-4,z,0)+put("Roof_Front_Brick6",0,4,z,180):
        for sl in o.material_slots:
            if "RoundTiles" in sl.material.name: sl.material=cmat("MI_RoofOld",(.34,.27,.21))
def tile_roof(z):
    put("Roof_RoundTiles_6x8",0,0,z); put("Roof_Front_Brick6",0,-4,z,0); put("Roof_Front_Brick6",0,4,z,180)
def counter(x,y,w=1.8,h=0.9,mn="MI_WoodTrim",legs=True):
    box("CounterTop",x,y,h,w,0.7,0.08,mn)
    if legs:
        for dx in (-w/2+0.08,w/2-0.08):
            for dy in (-0.28,0.28): box("CounterLeg",x+dx,y+dy,h/2,0.08,0.08,h,mn)
def sacks(x,y,n=3):
    cmat("MI_Sack",(.62,.52,.36))
    for i in range(n): box("Sack",x+0.3*i-0.3,y+((i*7)%3-1)*0.08,0.22,0.34,0.26,0.44,"MI_Sack")
def crate(x,y,s=0.55): box("Crate",x,y,s/2,s,s,s,"MI_WoodTrim_Wear")
def barrel(x,y,r=0.28,h=0.7): cyl_z("Barrel",x,y,h/2,r,h,"MI_WoodTrim"); box("BarrelHoop",x,y,h*0.5,2*r+0.02,2*r+0.02,0.04,"MI_MetalOrnaments")
def scale(x,z,y=-4.35):
    """hanging scale: bracket, a beam, two pans on cords. The market's whole sign: honest weight."""
    box("ScaleArm",x,y+0.25,z+0.3,0.06,0.6,0.06,"MI_MetalOrnaments")
    box("ScaleBeam",x,y,z,1.0,0.05,0.05,"MI_MetalOrnaments")
    for dx in (-0.45,0.45):
        box("ScaleCord",x+dx,y,z-0.25,0.02,0.02,0.5,"MI_MetalOrnaments"); cyl_z("ScalePan",x+dx,y,z-0.52,0.2,0.04,"MI_MetalOrnaments")
def priceboard(x,y,z,w=1.2,h=0.7):
    cmat("MI_Chalk",(.16,.17,.15)); box("PriceBoard",x,y,z,w,0.05,h,"MI_Chalk")
    box("ChalkLine",x,y-0.03,z+0.15,w*0.7,0.01,0.05,"MI_Bill0"); box("ChalkLine",x,y-0.03,z-0.05,w*0.5,0.01,0.05,"MI_Bill0")
def awning(x,y,w=2.0,z=2.1,col=(.55,.50,.40)):
    cmat("MI_Awning",col); box("Awning",x,y,z,w,1.0,0.05,"MI_Awning")
    box("AwningFront",x,y-0.5,z-0.12,w,0.04,0.25,"MI_Awning")
def posts_frame(rough,h=H):
    mn="MI_WoodTrim_Wear" if rough else "MI_WoodTrim"; r=0.13 if rough else 0.17
    for x in (-3,-1,1,3):
        for y in (-4,4): post(x,y,h,r,mn)
    for y in (-4,4): box("Beam",0,y,h-0.12,6.4,0.22,0.24,mn)
    for x in (-3,3): box("SideBeam",x,0,h-0.12,0.22,8.4,0.24,mn)
    for x in (-3,0,3): box("Tie",x,0,h-0.05,0.18,8.4,0.18,mn)

def markethall_t1():
    clear_scene()
    for x in (-3,0,3):
        for y in (-4,0,4): post(x,y,H,0.14,"MI_WoodTrim_Wear")
    for y in (-4,4): box("Beam",0,y,H-0.12,6.4,0.24,0.26,"MI_WoodTrim_Wear")
    for x in (-3,3): box("SideBeam",x,0,H-0.12,0.24,8.4,0.26,"MI_WoodTrim_Wear")
    box("Plank",0,0,0.02,5.6,7.6,0.04,"MI_WoodTrim_Wear")
    old_roof(H)
    for px,pz in ((-1.5,3.4),(2.0,3.7)): box("RoofPatch",px,-4.7,pz,0.9,0.05,0.5,"MI_WoodTrim_Wear")
    cmat("MI_Cloth",(.50,.45,.34)); box("PatchCloth",-1.6,-4.1,2.6,1.3,0.03,0.8,"MI_Cloth")
    for x in (-1.8,0,1.8): counter(x,-2.6,1.5,0.85,"MI_WoodTrim_Wear")
    counter(-1.8,1.6,1.5,0.85,"MI_WoodTrim_Wear")
    sacks(-1.8,-2.6); crate(0.4,-2.5,0.45); crate(1.9,-2.7,0.4); sacks(1.5,1.7,2); crate(-2.2,2.9,0.5)
    priceboard(0,-4.45,1.7,1.1,0.6); post(-0.55,-4.45,2.0,0.05); post(0.55,-4.45,2.0,0.05)
    rename_materials(); door_marker(-4.2,"Door_MarketHall_T1")

def markethall_t2():
    clear_scene()
    posts_frame(False)
    # brick knee walls on both sides and the back: sound, waist-high, open at the front
    for x in (-3,3): box("KneeWall",x,0,0.5,0.4,8.0,1.0,"MI_UnevenBrick")
    box("KneeWallBack",0,4,0.5,6.0,0.4,1.0,"MI_UnevenBrick")
    floors("Floor_UnevenBrick")
    tile_roof(H); put("Prop_Chimney",2,2,H)
    for x in (-1.8,0,1.8): counter(x,-2.6,1.6,0.9)
    for x in (-1.8,0.6): counter(x,1.4,1.6,0.9)
    for x in (-1.8,0,1.8): awning(x,-3.2,1.7,2.15)
    scale(1.9,2.6); priceboard(-1.8,-4.45,2.6,1.2,0.6); post(-2.4,-4.45,2.9,0.05); post(-1.2,-4.45,2.9,0.05)
    sacks(-1.8,-2.6,4); crate(0.0,-2.5); crate(1.8,-2.6); barrel(2.5,-3.4); barrel(-2.5,-3.4)
    put("Prop_Wagon",3.9,-3.0,0,90)
    lantern(-3.0,-4.3,2.6,2.5)
    rename_materials(); door_marker(-4.2,"Door_MarketHall_T2")

def markethall_t3():
    clear_scene()
    # ground: brick piers and a front arcade; open to the square; weighed goods under cover
    for x in (-3,-1,1,3):
        for y in (-4,4): box("Pier",x,y,H/2,0.6,0.6,H,"MI_UnevenBrick")
    for y in (-4,4): box("Arch",0,y,H-0.25,6.6,0.62,0.5,"MI_UnevenBrick")
    for x in (-3,3): box("SideWall",x,0,0.6,0.5,7.0,1.2,"MI_UnevenBrick"); box("SideArch",x,0,H-0.25,0.62,8.4,0.5,"MI_UnevenBrick")
    box("BackWall",0,4,0.6,6.0,0.5,1.2,"MI_UnevenBrick")
    floors("Floor_UnevenBrick"); floors("Floor_WoodDark",H)
    # upper storey: the hall of the weights, plaster over brick
    shell("plaster",H,win=(0,"Window_Wide_Round","Window_Wide_Round1"),thin=(1,))
    tile_roof(2*H); put("Prop_Chimney",2,2,2*H); put("Prop_Chimney2",-2,2,2*H)
    # bell on a frame on the ridge: iron, plain
    for dx in (-0.4,0.4): box("BellPost",dx,-4.45,2*H+1.2,0.1,0.1,1.3,"MI_WoodTrim")
    box("BellBar",0,-4.45,2*H+1.85,1.0,0.1,0.1,"MI_WoodTrim"); cyl_z("Bell",0,-4.45,2*H+1.45,0.24,0.45,"MI_MetalOrnaments")
    box("BellBrace",-0.4,-4.25,2*H+0.6,0.08,0.45,0.08,"MI_WoodTrim"); box("BellBrace",0.4,-4.25,2*H+0.6,0.08,0.45,0.08,"MI_WoodTrim")
    for x in (-1.8,0,1.8): counter(x,-2.4,1.7,0.95)
    for x in (-1.8,0.6): counter(x,1.4,1.7,0.95)
    scale(0,2.5,-4.5); scale(2.3,2.5,-4.5)
    priceboard(-2.0,-4.45,2.4,1.3,0.7)
    sacks(-1.8,-2.4,4); crate(0.2,-2.3); crate(1.8,-2.4); barrel(2.4,-3.3); barrel(-2.4,-3.3)
    lantern(-1.2,-4.5,2.5); lantern(1.2,-4.5,2.5)
    banner(-3.4,-4.55,4.8,col=(.14,.20,.16)); banner(3.4,-4.55,4.8,col=(.14,.20,.16))
    put("Prop_Wagon",4.0,-3.0,0,90)
    rename_materials(); door_marker(-4.2,"Door_MarketHall_T3")

BUILDERS={"markethall_t1":markethall_t1,"markethall_t2":markethall_t2,"markethall_t3":markethall_t3}
ORDER=("markethall_t1","markethall_t2","markethall_t3")



def meshes(): return [o for o in bpy.data.objects if o.type=='MESH' and not o.hide_render and o.name!="Ground"]
def bounds():
    mn=[1e9]*3; mx=[-1e9]*3
    for o in meshes():
        for c in o.bound_box:
            w=o.matrix_world@Vector(c)
            for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
    return mn,mx

def ground(cx,mn_name,sx=7.0,sy=8.0):
    bm=bmesh.new(); bmesh.ops.create_grid(bm,x_segments=1,y_segments=1,size=1.0)
    me=bpy.data.meshes.new("Ground"); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new("Ground",me); bpy.context.scene.collection.objects.link(o)
    o.scale=(sx,sy,1); o.location=(cx,0,-0.03); me.materials.append(mat(mn_name)); return o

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
    assert opaque>100, "BLANK"; assert border==0, "BORDER"
    assert frac>0.04, f"TOO SMALL IN FRAME {100*frac:.1f}% - reframe"
    return opaque

def hero(x,y):
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=HERO)
    new=[o for o in bpy.data.objects if o not in before]
    arm=next((o for o in new if o.type=='ARMATURE'),None)
    if arm and "Idle" in bpy.data.actions:
        arm.animation_data_create(); arm.animation_data.action=bpy.data.actions["Idle"]; bpy.context.scene.frame_set(1)
    for o in new:
        if o.type=='MESH' and o.name.split(".")[0] not in BODY: o.hide_render=True
    for o in new:
        if o.parent is None: o.location=(o.location.x+x,o.location.y+y,o.location.z)
    bpy.context.view_layer.update(); return new

def export(name):
    p=os.path.join(OUTDIR,name+".glb")
    bpy.ops.export_scene.gltf(filepath=p,export_format='GLB',use_selection=False,export_apply=True,export_materials='EXPORT',export_image_format='JPEG')
    print("EXPORTED",p,os.path.getsize(p)); return p

def main():
    setup(PX); light(); res={}
    for key in ([ONLY] if ONLY else ORDER):
        BUILDERS[key](); tint(); light(); bpy.context.view_layer.update()
        mn,mx=bounds(); dims=[mx[i]-mn[i] for i in range(3)]
        cx=(mn[0]+mx[0])/2; cy=(mn[1]+mx[1])/2; cz=(mn[2]+mx[2])/2
        print(f"{key} BODY+ROOF x={dims[0]:.2f} (plot {PLOT[0]}) depth={dims[1]:.2f} (plot {PLOT[1]}) height={dims[2]:.2f} min={[round(v,2) for v in mn]} max={[round(v,2) for v in mx]}")
        export("town_"+key)
        ground(cx,"MI_Cobble" if key.endswith("3") else "MI_Dirt",sx=5.2,sy=5.8); tint()
        d=max(dims)*2.7
        for v,az in (("front",0),("side",90),("back",180)):
            cam((cx,cy,cz),d,az,18); render_to(os.path.join(RDIR,f"town_{key}_{v}.png"))
        h=hero(mx[0]+1.2,-3.0); cam((cx+1,cy,cz),d,25,18); render_to(os.path.join(RDIR,f"town_{key}_hero.png"))
        for o in h: bpy.data.objects.remove(o,do_unlink=True)
        res[key]=dims
    if len(res)==3:
        # side by side: build each, shift by modifying locations (parent-less objects only)
        clear_scene(); light(); gap=13.0
        global NOCLEAR; NOCLEAR=True
        for i,key in enumerate(ORDER):
            before=set(bpy.data.objects); BUILDERS[key](); tint()
            for o in bpy.data.objects:
                if o not in before and o.parent is None: o.location.x+=(i-1)*gap
        bpy.context.view_layer.update(); ground(0,"MI_Dirt",sx=18,sy=6); tint()
        bpy.context.scene.render.resolution_x=2000; bpy.context.scene.render.resolution_y=800; cam((0,0,H+2.0),62,0,14); render_to(os.path.join(RDIR,"town_markethall_tiers_side_by_side.png"))
        # fix: hide ground in export bounds already excluded
    print("DONE",res)
main()
