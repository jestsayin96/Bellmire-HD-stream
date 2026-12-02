"""specialtiergen - BATHHOUSE and MAGE_TOWER TIER LADDERS t1/t2/t3 on the Z-UP MODULAR GRID.

  blender -b -noaudio -P tools/art/specialtiergen.py -- --repo <repo> --bld bathhouse|mage_tower [--px 1024] [--only bathhouse_t1]

30 Nov 2026, ~03:50 CST. Art lane. TTN#13 ART: bathhouse and mage_tower still need the Z-up rebuild.
Template: guildtiergen.py v2. Front (+Z game) = Blender -Y. Grid = 2 m wall pieces, storey H=3.123.
BATHHOUSE: 6 x 8 m body (plot 8.02 x 9.42; kit roof overhang brings it to ~8.25 wide), ONE storey, long and low, door centred.
MAGE_TOWER: 6 x 6 m body (plot 9.06 x 11.04), tall. t1 two storeys, t2/t3 three + tower roof.
WEAR: t1 plaster, plain wood roof, shut up; t2 stone, tiles; t3 stone, fenced, chimneys, vines/balconies.
"""
import bpy, bmesh, sys, os, math
from mathutils import Vector
import numpy as np

def _args(): return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a=_args(); return a[a.index(n)+1] if n in a else d
REPO=arg("--repo", r"C:\hd adventure\bellmire-art"); PX=int(arg("--px","1024")); ONLY=arg("--only"); BLD=arg("--bld","bathhouse")
OUTDIR=os.path.join(REPO,"assets","buildings"); RDIR=os.path.join(REPO,"renders","art","town",BLD+"_tiers")
os.makedirs(RDIR,exist_ok=True)
MEGAKIT=os.path.join(r"C:\hd adventure\_packs\Medieval_Village_MegaKit", r"Medieval Village MegaKit[Standard]\FBX")
HERO=os.path.join(REPO,"addons","kaykit_character_pack_adventures","Characters","gltf","Knight.glb")
BODY={"Knight_Body","Knight_Head","Knight_Helmet","Knight_ArmLeft","Knight_ArmRight","Knight_LegLeft","Knight_LegRight","Knight_Cape"}
TINT={"MI_Brick":(.50,.44,.40),"MI_UnevenBrick":(.52,.47,.42),"MI_Plaster":(.86,.80,.68),"MI_RockTrim":(.45,.43,.40),
"MI_RoundTiles":(.55,.27,.20),"MI_WoodTrim":(.38,.26,.15),"MI_WoodTrim_Wear":(.30,.21,.13),"MI_WindowGlass":(.45,.60,.70),
"MI_MetalOrnaments":(.16,.16,.18),"MI_Vine":(.2,.4,.15),"MI_Cobble":(.46,.44,.40),"MI_Grass":(.2,.35,.12),"MI_Dirt":(.35,.25,.15)}
KIT=set(TINT)
PLOT={"bathhouse":(8.02,9.42),"mage_tower":(9.06,11.04)}[BLD]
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
    if not isinstance(n,str): return n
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

def tub(x,y,r,h,mn="MI_WoodTrim",rim=True):
    """Bath tub: a round vat (cylinder) with a darker rim ring. Signature piece of the BATHHOUSE."""
    bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,cap_tris=False,segments=20,radius1=r,radius2=r*0.92,depth=h)
    me=bpy.data.meshes.new("Tub"); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new("Tub",me); bpy.context.scene.collection.objects.link(o); o.location=(x,y,h/2); me.materials.append(mat(mn))
    if rim:
        bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,cap_tris=False,segments=20,radius1=r*0.86,radius2=r*0.86,depth=0.05)
        me=bpy.data.meshes.new("TubRim"); bm.to_mesh(me); bm.free()
        o=bpy.data.objects.new("TubRim",me); bpy.context.scene.collection.objects.link(o); o.location=(x,y,h-0.02); me.materials.append(mat("MI_WindowGlass"))   # water surface

def signboard(x,w,h,mn="MI_WoodTrim",emblem=False,z=2.35):
    """Bathhouse sign hung flat over the door, proud of the front wall (front wall y=-4, game +Z = Blender -Y), so it is seen from the street.
    First try hung it at the side on a bracket and a fence / the eave hid it in all three tiers - the render said so."""
    for sx in (-1,1): box("SignBracket",x+sx*w*0.42,-4.2,z+h/2+0.08,0.07,0.45,0.07,"MI_WoodTrim")
    box("SignBoard",x,-4.42,z,w,0.07,h,mn)
    if emblem: box("SignDrop",x,-4.48,z,w*0.36,0.04,h*0.6,"MI_WindowGlass")   # the blue water-drop panel

def flue(x,y,top,w=0.55,mn="MI_RockTrim"):
    """Furnace flue carried up past the roof ridge. The taller it is the hotter the water."""
    box("Flue",x,y,top/2,w,w,top,mn); box("FlueCap",x,y,top+0.06,w*1.3,w*1.3,0.12,mn)

def steam(x,y,z0,n,r=0.34,grow=1.28):
    """Steam plume: soft white puffs drifting up and a touch toward +x. Real geometry so it exports in the glb."""
    m=bpy.data.materials.get("MI_Steam")
    if m is None:
        m=bpy.data.materials.new("MI_Steam"); m.use_nodes=True; b=m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value=(0.95,0.95,0.96,1); b.inputs["Alpha"].default_value=0.62
        b.inputs["Roughness"].default_value=1.0
    z=z0
    for i in range(n):
        bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2,radius=r)
        me=bpy.data.meshes.new("Steam"); bm.to_mesh(me); bm.free()
        o=bpy.data.objects.new("Steam",me); bpy.context.scene.collection.objects.link(o)
        o.location=(x+0.18*i*((-1)**i)+0.1*i,y,z); me.materials.append(m); 
        for poly in me.polygons: poly.use_smooth=True
        z+=r*1.5; r*=grow

def pipe(x,y,h,r=0.06,mn="MI_WoodTrim"): return post(x,y,h,r,mn)

def door_marker(y,name):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=0.1); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); o.location=(0,y,0); o.hide_render=True

# ---- modular shell: kind in {"brick","plaster"}; z0 = floor base

def ground_xy(): return None
def floors2(name,xs,ys,z0=0.0):
    for x in xs:
        for y in ys: put(name,x,y,z0)
def door_marker2(x,y,name):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=0.1); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); o.location=(x,y,0); o.hide_render=True

def shell2(kind,z0,hx,hy,front=None,back=None,sides=None,shut=()):
    """front/back: {x:(variant,glass)}, sides: {y:(variant,glass)} (applied both sides). variant like 'Door_Round','Window_Wide_Round'."""
    W="Wall_UnevenBrick" if kind=="brick" else "Wall_Plaster"
    front=front or {}; back=back or {}; sides=sides or {}
    xs=list(range(-hx+1,hx,2)); ys=list(range(-hy+1,hy,2))
    for x in xs:
        v,gl=front.get(x,("Straight",None)); put(f"{W}_{v}",x,-hy,z0,0)
        if gl:
            if gl.startswith("Door"): put(gl,x-0.5,-hy,z0,0)
            else: put(gl,x,-hy,z0,0)
        v,gl=back.get(x,("Straight",None)); put(f"{W}_{v}",x,hy,z0,180)
        if gl: put(gl,x,hy,z0,180)
    for y in ys:
        v,gl=sides.get(y,("Straight",None))
        for sx,rz in ((-hx,-90),(hx,90)):
            put(f"{W}_{v}",sx,y,z0,rz)
            if gl: put(gl,sx,y,z0,rz)
    for cx,cy,r in ((-hx,-hy,0),(hx,-hy,90),(hx,hy,180),(-hx,hy,-90)):
        put("Corner_Exterior_Brick" if kind=="brick" else "Corner_Exterior_Wood",cx,cy,z0,r)

TH=("Window_Thin_Round","Window_Thin_Round1"); WD=("Window_Wide_Round","Window_Wide_Round1")

# ------------------------------------------------------------------ BATHHOUSE 8x8, one storey
BX=[-2,0,2]; BY=list(range(-3,4,2))
def bath_t1():
    clear_scene()
    shell2("plaster",0,3,4,front={0:("Door_Flat","Door_1_Flat"),-2:TH},back={0:TH},sides={1:TH})
    floors2("Floor_WoodDark",BX,BY)
    for x in BX:
        for y in (-3.2,-1.7,-0.2,1.3,2.8): put("Roof_Wooden_2x1",x,y,H)
    put("Prop_Chimney",-2,2,H)
    put("Prop_Crate",2.2,-4.9,0); put("Prop_Crate",-1.2,-4.8,0)
    put("WindowShutters_Thin_Round_Closed",-2,-4.0,0,0)
    tub(3.5,-1.2,0.5,0.75)   # one small patched wooden tub by the side wall
    signboard(0,0.7,0.36,z=2.7)   # a plain board, no emblem: it is a washhouse, not yet a name
    rename_materials(); door_marker2(0,-4.2,"Door_Bathhouse_T1")
def bath_t2():
    clear_scene()
    shell2("brick",0,3,4,front={0:("Door_Round","Door_8_Round"),-2:TH,2:TH},back={-2:TH,0:TH,2:TH},sides={-3:TH,-1:TH,1:TH,3:TH})
    floors2("Floor_UnevenBrick",BX,BY)
    put("Roof_RoundTiles_6x8",0,0,H); put("Roof_Front_Brick6",0,-4,H,0); put("Roof_Front_Brick6",0,4,H,180)
    put("Prop_Chimney",-2,2,H); put("Prop_Chimney2",2,2,H)   # furnace stack for the hot water
    tub(3.5,-2.0,0.55,0.85); tub(3.5,-0.7,0.55,0.85)
    signboard(0,1.0,0.55,emblem=True,z=3.5)
    tub(-3.45,0.6,0.5,1.7,"MI_WoodTrim",rim=False); pipe(-3.45,0.6,H+0.8,0.07)   # the boiler: a hooped copper-less cask, piped to the roof
    flue(2.0,2.0,H+2.4,0.5,"MI_BrickTrim" if False else "MI_RockTrim"); steam(2.0,2.0,H+2.9,3,0.3)
    rename_materials(); door_marker2(0,-4.2,"Door_Bathhouse_T2")
def bath_t3():
    clear_scene()
    shell2("brick",0,3,4,front={0:("Door_Round","Door_8_Round"),-2:WD,2:WD},back={-2:WD,0:WD,2:WD},sides={-3:WD,-1:WD,1:WD,3:WD})
    floors2("Floor_UnevenBrick",BX,BY)
    put("Roof_RoundTiles_6x8",0,0,H); put("Roof_Front_Brick6",0,-4,H,0); put("Roof_Front_Brick6",0,4,H,180)
    put("Prop_Chimney",-2,2,H); put("Prop_Chimney2",2,2,H)
    for x in (-2,2): put("Prop_MetalFence_Ornament",x,-4.7,0,0)
    post(-3.3,-4.5,3.2,0.07); post(3.3,-4.5,3.2,0.07)
    for yy in (-2.4,-0.7,1.0): tub(3.55,yy,0.62,0.8,"MI_RockTrim")   # stone-lined basins
    signboard(0,1.3,0.7,"MI_RockTrim",emblem=True,z=3.65)
    for yy in (0.0,1.7): tub(-3.4,yy,0.55,2.1,"MI_RockTrim",rim=False); pipe(-3.4,yy,H+1.2,0.08,"MI_RockTrim")   # twin stone boilers
    flue(2.0,2.0,H+3.8,0.55); flue(-2.0,2.0,H+3.0,0.55); steam(2.0,2.0,H+4.3,5,0.32); steam(-2.0,2.0,H+3.5,3,0.28)
    rename_materials(); door_marker2(0,-4.2,"Door_Bathhouse_T3")

# ------------------------------------------------------------------ MAGE TOWER SIGNATURE (30 Nov 2026, ~10:40 CT)
# "People want to see what they pay for." The tower's SIGNATURE is the study of the sky: a spyglass out of the top
# window, a ring on the ground, a light on the spire. WEAR TRACKS TIER: t1 a wooden tube and a chalk ring and a rag on a
# pole; t2 a brass glass, a stone-set ring, standing stones, plain banners, a brass ball on the spire; t3 a long brass
# glass with a lit lens, a lit ring, four lettered stones, lettered banners, a lit crystal with two orbit rings.
def cmat(n,rgb,emit=0.0,metal=0.0,rough=0.6):
    m=bpy.data.materials.get(n)
    if m is None:
        m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value=(*rgb,1); b.inputs["Metallic"].default_value=metal; b.inputs["Roughness"].default_value=rough
        if emit>0: b.inputs["Emission Color"].default_value=(*rgb,1); b.inputs["Emission Strength"].default_value=emit
    return m
def _link(name,bm,m,loc,rot=(0,0,0),scale=(1,1,1)):
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    o.location=loc; o.rotation_euler=rot; o.scale=scale; me.materials.append(m)
    for poly in me.polygons: poly.use_smooth=False
    return o
def tube(name,p0,d,length,r,m):
    d=Vector(d).normalized(); c=Vector(p0)+d*(length/2)
    bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,cap_tris=False,segments=14,radius1=r,radius2=r*0.8,depth=length)
    return _link(name,bm,m,c,d.to_track_quat('Z','Y').to_euler())
def band(name,p0,d,at,r,m):
    d=Vector(d).normalized(); c=Vector(p0)+d*at
    bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,cap_tris=False,segments=14,radius1=r,radius2=r,depth=0.09)
    return _link(name,bm,m,c,d.to_track_quat('Z','Y').to_euler())
def torus(name,x,y,z,R,r,m,rot=(0,0,0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,major_segments=36,minor_segments=8,location=(x,y,z),rotation=rot)
    o=bpy.context.active_object; o.name=name; o.data.name=name; o.data.materials.append(m); return o
def crystal(x,y,z,s,m):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=1,radius=1.0)
    return _link("Crystal",bm,m,(x,y,z),scale=(0.45*s,0.45*s,0.8*s))
def ball(x,y,z,r,m):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2,radius=r); return _link("Ball",bm,m,(x,y,z))
def standing_stone(x,y,h,lit=None,tilt=0.0):
    o=box("Stone",x,y,h/2,0.55,0.4,h,"MI_RockTrim"); o.rotation_euler=(math.radians(tilt),0,math.radians(tilt*0.7))
    box("StoneCap",x,y,h+0.04,0.62,0.46,0.1,"MI_RockTrim")
    if lit: box("StoneRune",x,y-0.21,h*0.55,0.14,0.02,h*0.4,lit)
def banner(x,zc,hgt,col,emb=None):
    box("BannerRod",x,-3.2,zc+hgt/2+0.05,0.95,0.05,0.05,"MI_WoodTrim")
    box("Banner",x,-3.22,zc,0.8,0.03,hgt,col)
    if emb: box("BannerStar",x,-3.25,zc+hgt*0.12,0.3,0.02,0.3,emb)
def mage_sig(t):
    top=bounds()[1][2]
    wood=cmat("MI_WoodTrim",(.38,.26,.15)); brass=cmat("MI_Brass",(.78,.56,.16),metal=0.9,rough=0.35)
    ring_chalk=cmat("MI_Chalk",(.88,.86,.78),rough=1.0)
    if t==1:
        tube("Spyglass",(0,-3.1,H+0.95),(0,-1,0.55),1.3,0.085,wood)                     # a wooden tube out of the upper sill
        torus("ChalkRing",0,-4.5,0.03,0.75,0.035,ring_chalk)
        post(-3.5,-3.5,2.6,0.05)
        box("Rag",-3.2,-3.5,2.35,0.6,0.02,0.34,cmat("MI_Rag",(.42,.36,.33),rough=1.0))     # a sun-faded rag on a pole
    elif t==2:
        tube("Spyglass",(0,-3.1,2*H+1.1),(0,-1,0.6),2.0,0.13,brass); band("Band",(0,-3.1,2*H+1.1),(0,-1,0.6),1.0,0.16,brass)
        stone_ring=cmat("MI_ArcaneDim",(.35,.55,.95),emit=0.8)
        torus("StoneRing",0,-4.5,0.04,0.78,0.07,cmat("MI_RockTrim",(.45,.43,.40))); torus("RuneRing",0,-4.5,0.075,0.62,0.025,stone_ring)
        standing_stone(-3.7,-3.7,1.5,None,2.0); standing_stone(3.7,-3.7,1.5,None,-2.0)
        plum=cmat("MI_Plum",(.30,.14,.38),rough=1.0)
        banner(-2.0,4.7,1.8,plum); banner(2.0,4.7,1.8,plum)
        ball(0,0,top+0.18,0.2,brass)                                                      # a brass ball on the spire
    else:
        tube("Spyglass",(0,-3.1,2*H+1.1),(0,-1,0.62),2.9,0.17,brass)
        for a in (0.7,1.6,2.5): band("Band",(0,-3.1,2*H+1.1),(0,-1,0.62),a,0.2,brass)
        glow=cmat("MI_ArcaneGlow",(.20,.42,1.0),emit=2.2); gold=cmat("MI_RuneGold",(1.0,.70,.15),emit=1.8)
        d=Vector((0,-1,0.62)).normalized()
        e=Vector((0,-3.1,2*H+1.1))+d*2.92; ball(e.x,e.y,e.z,0.16,glow)                    # the lens is lit
        torus("StoneRing",0,-4.35,0.04,0.7,0.08,cmat("MI_RockTrim",(.45,.43,.40))); torus("RuneRing",0,-4.35,0.09,0.55,0.035,glow)
        for sx in (-1,1):
            standing_stone(sx*4.0,-3.7,1.9,glow,2.0*sx); standing_stone(sx*4.0,0.6,1.9,glow,-2.0*sx)
        plum=cmat("MI_Plum",(.30,.14,.38),rough=1.0)
        banner(-2.0,4.7,2.0,plum,gold); banner(2.0,4.7,2.0,plum,gold)
        crystal(0,0,top+0.9,1.3,glow)                                                    # a lit crystal on the spire
        torus("Orbit1",0,0,top+0.9,1.2,0.035,glow,(math.radians(62),0,0)); torus("Orbit2",0,0,top+0.9,1.0,0.03,gold,(math.radians(-48),math.radians(28),math.radians(35)))

# ------------------------------------------------------------------ MAGE TOWER 6x6, tall
MX=[-2,0,2]; MY=[-2,0,2]
def mage_t1():
    clear_scene()
    shell2("plaster",0,3,3,front={0:("Door_Flat","Door_1_Flat")},sides={0:TH})
    floors2("Floor_WoodDark",MX,MY)
    shell2("plaster",H,3,3,front={0:TH},back={0:TH},sides={0:TH}); floors2("Floor_WoodDark",MX,MY,H)
    for x in MX:
        for y in (-2.25,-0.75,0.75,2.25): put("Roof_Wooden_2x1",x,y,2*H)
    put("Prop_Chimney",2,2,2*H); put("Prop_Crate",2.2,-3.9,0)
    put("WindowShutters_Thin_Round_Closed",0,-3.0,H,0)
    mage_sig(1); rename_materials(); door_marker2(0,-3.2,"Door_MageTower_T1")
def mage_t2():
    clear_scene()
    shell2("brick",0,3,3,front={0:("Door_Round","Door_8_Round")},sides={0:TH},back={0:TH})
    floors2("Floor_UnevenBrick",MX,MY)
    shell2("plaster",H,3,3,front={0:WD},back={0:WD},sides={0:WD}); floors2("Floor_WoodDark",MX,MY,H)
    shell2("plaster",2*H,3,3,front={0:TH},back={0:TH},sides={0:TH}); floors2("Floor_WoodDark",MX,MY,2*H)
    put("Roof_Tower_RoundTiles",0,0,3*H)
    put("Prop_Chimney",2,2,3*H)
    mage_sig(2); rename_materials(); door_marker2(0,-3.2,"Door_MageTower_T2")
def mage_t3():
    clear_scene()
    shell2("brick",0,3,3,front={0:("Door_Round","Door_8_Round")},sides={0:TH},back={0:TH})
    floors2("Floor_UnevenBrick",MX,MY)
    shell2("brick",H,3,3,front={0:WD},back={0:WD},sides={0:WD}); floors2("Floor_UnevenBrick",MX,MY,H)
    shell2("brick",2*H,3,3,front={0:WD},back={0:WD},sides={0:WD}); floors2("Floor_WoodDark",MX,MY,2*H)
    put("Balcony_Simple_Straight",0,-3,H,0)
    put("Roof_Tower_RoundTiles",0,0,3*H)
    put("Prop_Chimney",2,2,3*H); 
    for x in (-4,-2,2,4): put("Prop_MetalFence_Ornament",x,-5.0,0,0)
    post(-3.3,-5.0,3.0,0.07); post(3.3,-5.0,3.0,0.07)
    mage_sig(3); rename_materials(); door_marker2(0,-3.2,"Door_MageTower_T3")

ALL={"bathhouse":{"bathhouse_t1":bath_t1,"bathhouse_t2":bath_t2,"bathhouse_t3":bath_t3},"mage_tower":{"mage_tower_t1":mage_t1,"mage_tower_t2":mage_t2,"mage_tower_t3":mage_t3}}
BUILDERS=ALL[BLD]; ORDER=tuple(BUILDERS)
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
        ground(cx,"MI_Cobble" if key.endswith("3") else "MI_Dirt",sx=PLOT[0]*0.75,sy=PLOT[1]*0.65); tint()
        d=max(dims)*(3.3 if BLD=='mage_tower' else 2.9)
        for v,az in (("front",0),("side",90),("back",180)):
            cam((cx,cy,cz),d,az,18); render_to(os.path.join(RDIR,f"town_{key}_{v}.png"))
        h=hero(mx[0]+1.2,-3.0); cam((cx+1,cy,cz),d,25,18); render_to(os.path.join(RDIR,f"town_{key}_hero.png"))
        for o in h: bpy.data.objects.remove(o,do_unlink=True)
        res[key]=dims
    if len(res)==3:
        clear_scene(); light(); gap=max(PLOT)+3.0
        global NOCLEAR; NOCLEAR=True
        for i,key in enumerate(ORDER):
            before=set(bpy.data.objects); BUILDERS[key](); tint()
            for o in bpy.data.objects:
                if o not in before and o.parent is None: o.location.x+=(i-1)*gap
        bpy.context.view_layer.update(); mn,mx=bounds()
        ground(0,"MI_Dirt",sx=gap*1.65,sy=PLOT[1]*0.7); tint()
        zc=(mn[2]+mx[2])/2
        cam((0,0,zc),max(gap*6.5,(mx[2]-mn[2])*5),0,14); render_to(os.path.join(RDIR,f"town_{BLD}_tiers_side_by_side.png"))
    print("DONE",res)
main()
