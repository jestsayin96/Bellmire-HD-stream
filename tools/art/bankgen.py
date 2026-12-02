"""bankgen - THE BANK, BUILDING TIER LADDER: t1, t2, t3 (System 25). Derived from guildtiergen v2: Z-UP, modular grid, front = Blender -Y = game +Z.

WEAR (rule 2): t1 a counting room, plaster, shut windows barred with scrap iron, a lockbox on a post. t2 brick, barred, iron-banded door, tiles.
t3 brick both storeys, every window barred, strap-iron door, fence, lanterns. PLAINNESS (rule 1): a bank is a locked room. No gold on the roof.

  blender -b -noaudio -P tools/art/bankgen.py -- --repo <repo> [--px 1024] [--only bank_t1]

  blender -b -noaudio -P tools/art/guildtiergen.py -- --repo <repo> [--px 1024] [--only guild_t1]

30 Nov 2026, ~02:10 CST. Art lane. TTN#11 ART row: continue the tier ladder - guild.

WHAT I CHECKED FOR FIRST
------------------------
1. Stables ladder (5491f74c) and specialgen assume "Y is up after FBX import". FALSE in Blender 5.2:
   the MegaKit FBX imports Z-UP, walls 2.0 m wide (x -1..1), 3.12 m tall, outer face on -Y.
   The first guild render (built on that template) was a scattered purple heap. THE BLANK GATE PASSED
   IT. Looking is the test. Stables ladder + specialgen specials need re-doing on this grid.
2. FRAME: game +Z (front) == Blender -Y. glTF export maps Blender (x,y,z) -> glTF (x,z,-y). The front
   wall sits at y=-4 facing -Y; Door_* marker at y=-4.2 so glTF z is +4.2 (greatest z).
3. GRID: body 6 x 8 m. Front/back walls = 3 pieces at x=-2,0,2. Side walls = 4 pieces at y=-3,-1,1,3.
   Left wall rz=-90, right wall rz=+90, back wall rz=180.
4. FOOTPRINT bellmire.json guild plot 7.76 x 9.66 m. Roof_RoundTiles_6x8 is 8.24 x 9.68.
5. WEAR (rule 2) / PLAINNESS (rule 1):
   t1 one storey, plaster, plain wood roof, shut up, a notice board. Make-do.
   t2 two storeys, stone below, plaster above, tiled roof. Sound.
   t3 stone both storeys, balcony over the door, two chimneys, iron fence, banner poles. Proud.
6. PREVIEW COLOUR: the FBX textures are not on disk, materials flat-tint by KIT name for the render
   (names kept - town.gd _dress() swaps by name).
"""
import bpy, bmesh, sys, os, math
from mathutils import Vector
import numpy as np

def _args(): return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a=_args(); return a[a.index(n)+1] if n in a else d
REPO=arg("--repo", r"C:\hd adventure\bellmire-art"); PX=int(arg("--px","1024")); ONLY=arg("--only")
OUTDIR=os.path.join(REPO,"assets","buildings"); RDIR=os.path.join(REPO,"renders","art","town","bank_sig")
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

def bank_t1():
    clear_scene()
    shell("plaster",0,door=("Door_Flat","Door_1_Flat"),win=(-2,"Window_Wide_Round","Window_Wide_Round1"),thin=(1,))
    floors("Floor_WoodDark")
    # v2: the lean Roof_Wooden_2x1 rows read as a sawtooth with the back OPEN (seen from side/back, looked at). Use the closed gable
    # roof and age it: a drab, patched cloth of old shingle instead of fresh tile.
    for o in put("Roof_RoundTiles_6x8",0,0,H)+put("Roof_Front_Brick6",0,-4,H,0)+put("Roof_Front_Brick6",0,4,H,180):
        for sl in o.material_slots:
            if "RoundTiles" in sl.material.name: sl.material=cmat("MI_RoofOld",(.34,.27,.21))
    for px,pz,w,h in ((1.5,1.0,0.7,0.5),(-0.9,2.2,0.6,0.4),(2.6,2.3,0.5,0.35)):
        box("WallPatch",px,-4.09,pz,w,0.03,h,"MI_WoodTrim_Wear")
    put("Prop_Chimney",2,2,H)
    # make-do: scrap bars over the one window, a plank over the door, a lockbox on a post in the yard
    bars(-2,1.6,1.2,0.9,4)
    box("DoorPlank",0,-4.12,2.45,1.3,0.04,0.26,"MI_WoodTrim_Wear"); box("PlankLetters",0,-4.15,2.45,0.9,0.01,0.07,"MI_WoodTrim")
    post(2.4,-4.9,0.6,0.1); chest(2.4,-4.9,0.75)
    rename_materials(); door_marker(-4.2,"Door_Bank_T1")

def bank_t2():
    clear_scene()
    shell("brick",0,door=("Door_Round","Door_8_Round"),win=(-2,"Window_Wide_Round","Window_Wide_Round1"),thin=(1,))
    floors("Floor_UnevenBrick")
    shell("plaster",H,win=(0,"Window_Wide_Round","Window_Wide_Round1"),thin=(1,))
    floors("Floor_WoodDark",H)
    put("Roof_RoundTiles_6x8",0,0,2*H); put("Roof_Front_Brick6",0,-4,2*H,0); put("Roof_Front_Brick6",0,4,2*H,180)
    put("Prop_Chimney",2,2,2*H)
    bars(-2,1.6,1.6,1.1,6); bars(0,H+1.6,1.6,1.1,6)
    strap_door()
    coin(1.7,2.7)
    box("CoinBracket",1.7,-4.25,2.95,0.05,0.5,0.05,"MI_MetalOrnaments")
    chest(2.5,-4.8,0.8); box("Bench",-2.4,-4.9,0.42,1.4,0.35,0.07,"MI_WoodTrim")
    box("BenchLegL",-2.9,-4.9,0.2,0.07,0.3,0.4,"MI_WoodTrim"); box("BenchLegR",-1.9,-4.9,0.2,0.07,0.3,0.4,"MI_WoodTrim")
    rename_materials(); door_marker(-4.2,"Door_Bank_T2")

def bank_t3():
    clear_scene()
    shell("brick",0,door=("Door_Round","Door_8_Round"),win=(-2,"Window_Wide_Round","Window_Wide_Round1"),thin=(1,))
    floors("Floor_UnevenBrick")
    shell("brick",H,win=(0,"Window_Wide_Round","Window_Wide_Round1"),thin=(1,))
    floors("Floor_WoodDark",H)
    put("Roof_RoundTiles_6x8",0,0,2*H); put("Roof_Front_Brick6",0,-4,2*H,0); put("Roof_Front_Brick6",0,4,2*H,180)
    put("Prop_Chimney",2,2,2*H); put("Prop_Chimney2",-2,2,2*H)
    put("Prop_MetalFence_Ornament",-2,-4.7,0,0); put("Prop_MetalFence_Ornament",2,-4.7,0,0)
    bars(-2,1.6,1.6,1.1,7); bars(0,H+1.6,1.6,1.1,7);
    strap_door()
    for zz in (0.9,1.5): box("DoorStrapEdge",-0.46,-4.13,zz,0.05,0.03,2.1,"MI_MetalOrnaments")
    coin(1.7,2.7,0.38); box("CoinBracket",1.7,-4.25,3.1,0.05,0.5,0.05,"MI_MetalOrnaments")
    lantern(-0.95,-4.3,2.55); lantern(0.95,-4.3,2.55)
    banner(-3.3,-4.55,4.2,col=(.12,.14,.20)); banner(3.3,-4.55,4.2,col=(.12,.14,.20))
    chest(-2.6,-5.3,1.0); chest(-1.6,-5.3,0.8)
    rename_materials(); door_marker(-4.2,"Door_Bank_T3")

BUILDERS={"bank_t1":bank_t1,"bank_t2":bank_t2,"bank_t3":bank_t3}
ORDER=("bank_t1","bank_t2","bank_t3")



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
    assert frac>0.06, f"TOO SMALL IN FRAME {100*frac:.1f}% - reframe"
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
        bpy.context.view_layer.update(); ground(0,"MI_Dirt",sx=19,sy=6); tint()
        cam((0,0,H),72,0,16); render_to(os.path.join(RDIR,"town_bank_tiers_side_by_side.png"))
        # fix: hide ground in export bounds already excluded
    print("DONE",res)
main()
