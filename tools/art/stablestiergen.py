"""stablestiergen v2 - STABLES TIER LADDER t1,t2,t3 on the CORRECTED Z-UP 2 m GRID (template: guildtiergen.py v2)

  blender -b -noaudio -P tools/art/stablestiergen.py -- --repo <repo> [--px 1024] [--only stables_t1]

30 Nov 2026 CST. Art lane. Replaces the v1 stables (5491f74c) which assumed Y-up and rendered as a heap.

WHAT I CHECKED FOR FIRST
1. Guild ladder note: MegaKit FBX imports Z-UP in Blender 5.2, walls 2 m wide, 3.12 m tall, outer face -Y.
   Game front (+Z) == Blender -Y. glTF export maps (x,y,z)->(x,z,-y). Door_* marker at y=-4.2 => glTF z +4.2.
2. Lore (garrison_works.stable_yard): t1 "The Tie Rail" rail + trough, horses in the open;
   t2 "The Stable" four stalls under a roof, hay in loft; t3 "The Stable Yard" cobbled yard, a dozen stalls, farrier.
3. Plot 9.48 x 9.94 m. Body 8 x 8 m (4 wall pieces wide, 4 deep) leaves a front yard margin.
4. WEAR: t1 open lean-to, poor. t2 plaster, tiled roof, open fenced bays. t3 stone, arched doors, cobbled yard, farrier.
5. Gate: blank, border, AND too-small (>6%) - and I LOOK at the renders.
"""
import bpy, bmesh, sys, os, math
from mathutils import Vector
import numpy as np

def _args(): return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a=_args(); return a[a.index(n)+1] if n in a else d
REPO=arg("--repo", r"C:\hd adventure\bellmire-art"); PX=int(arg("--px","1024")); ONLY=arg("--only")
OUTDIR=os.path.join(REPO,"assets","buildings"); RDIR=os.path.join(REPO,"renders","art","town","stables_tiers")
os.makedirs(RDIR,exist_ok=True)
MEGAKIT=os.path.join(r"C:\hd adventure\_packs\Medieval_Village_MegaKit", r"Medieval Village MegaKit[Standard]\FBX")
HERO=os.path.join(REPO,"addons","kaykit_character_pack_adventures","Characters","gltf","Knight.glb")
BODY={"Knight_Body","Knight_Head","Knight_Helmet","Knight_ArmLeft","Knight_ArmRight","Knight_LegLeft","Knight_LegRight","Knight_Cape"}
TINT={"MI_Brick":(.50,.44,.40),"MI_UnevenBrick":(.52,.47,.42),"MI_Plaster":(.86,.80,.68),"MI_RockTrim":(.45,.43,.40),
"MI_RoundTiles":(.55,.27,.20),"MI_WoodTrim":(.38,.26,.15),"MI_WoodTrim_Wear":(.30,.21,.13),"MI_WindowGlass":(.45,.60,.70),
"MI_MetalOrnaments":(.16,.16,.18),"MI_Vine":(.2,.4,.15),"MI_Cobble":(.46,.44,.40),"MI_Grass":(.2,.35,.12),"MI_Dirt":(.35,.25,.15),
"MI_Hay":(.78,.66,.28),"MI_Water":(.25,.38,.5)}
KIT=set(TINT)
PLOT=(9.48,9.94)
H=3.123
NOCLEAR=False
def clear_scene():
    if NOCLEAR: return
    for o in list(bpy.data.objects): bpy.data.objects.remove(o,do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users==0: bpy.data.meshes.remove(m)

def put(name,x=0,y=0,z=0,rz=0):
    p=os.path.join(MEGAKIT,name+".fbx"); assert os.path.exists(p),"MISSING PIECE "+name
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
        m.use_nodes=True; nt=m.node_tree; bs=nt.nodes.get("Principled BSDF")
        if bs:
            for l in list(bs.inputs["Base Color"].links): nt.links.remove(l)
            bs.inputs["Base Color"].default_value=(*c,1)
def mat(n):
    m=bpy.data.materials.get(n)
    if m is None: m=bpy.data.materials.new(n); m.use_nodes=True
    return m
def box(name,cx,cy,cz,sx,sy,sz,mn="MI_WoodTrim",rz=0):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1.0); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    o.scale=(sx,sy,sz); o.location=(cx,cy,cz); o.rotation_euler.z=math.radians(rz); me.materials.append(mat(mn)); return o
def post(x,y,h,r=0.08,mn="MI_WoodTrim"): return box("Post",x,y,h/2,2*r,2*r,h,mn)
def door_marker(y,name):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=0.1); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); o.location=(0,y,0); o.hide_render=True

XS=(-3,-1,1,3); YS=(-3,-1,1,3)
def walls(kind,z0=0.0,front=None,back=True,sides=True,thin=()):
    W="Wall_UnevenBrick" if kind=="brick" else "Wall_Plaster"
    if front:
        for x in XS: put(f"{W}_{front.get(x,'Straight')}",x,-4,z0,0)
    if back:
        for x in XS: put(f"{W}_Straight",x,4,z0,180)
    if sides:
        for y in YS:
            for sx,rz in ((-4,-90),(4,90)):
                v="Window_Thin_Round" if y in thin else "Straight"
                put(f"{W}_{v}",sx,y,z0,rz)
                if y in thin: put("Window_Thin_Round1",sx,y,z0,rz)
    cn="Corner_Exterior_Brick" if kind=="brick" else "Corner_Exterior_Wood"
    cs=[]
    if back: cs+= [(4,4,180),(-4,4,-90)]
    if front: cs+= [(-4,-4,0),(4,-4,90)]
    for cx,cy,r in cs: put(cn,cx,cy,z0,r)
def floors(name,ys=YS,z0=0.0):
    for x in XS:
        for y in ys: put(name,x,y,z0)

def trough(x,y,l=2.0):
    box("Trough",x,y,0.35,l,0.5,0.7); box("Water",x,y,0.66,l-0.2,0.34,0.06,"MI_Water")
def hay(x,y,sx=1.0,sy=0.8,sz=0.6): return box("Hay",x,y,sz/2,sx,sy,sz,"MI_Hay")
def rail(x0,x1,y,h=1.1):
    n=int(round((x1-x0)/2.0))
    for i in range(n+1): post(x0+i*(x1-x0)/n,y,h+0.2,0.07)
    for z in (h,h*0.55): box("Rail",(x0+x1)/2,y,z,x1-x0,0.07,0.09)

ANIM=os.path.join(REPO,"assets","animals")
_HORSE_CACHE={}
def animal(name,x,y,rz=0.0,length=2.3,tintc=None):
    """SIGNATURE PASS: a static horse (Quaternius Animals pack, CC0) baked at rest pose. rz=0 faces front (-Y blender = +Z game).
    Feet on z=0, centred on x,y. Armature + actions are dropped so the building GLB stays static."""
    before=set(bpy.data.objects); before_act=set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ANIM,name+".glb"))
    new=[o for o in bpy.data.objects if o not in before]
    for a in new:
        if a.type=='ARMATURE':
            if a.animation_data: a.animation_data.action=None
            a.data.pose_position='REST'
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get()
    parts=[]
    for o in new:
        if o.type!='MESH' or o.name.startswith('Icosphere'): continue   # the pack ships a stray white ball with the horse
        eo=o.evaluated_get(dg); me=bpy.data.meshes.new_from_object(eo); no=bpy.data.objects.new("Horse_"+o.name,me)
        bpy.context.scene.collection.objects.link(no); no.matrix_world=o.matrix_world.copy(); parts.append(no)
    for o in new: bpy.data.objects.remove(o,do_unlink=True)
    for a in list(bpy.data.actions):
        if a not in before_act: bpy.data.actions.remove(a)
    bpy.context.view_layer.update()
    mn=[1e9]*3; mx=[-1e9]*3
    for o in parts:
        for c in o.bound_box:
            w=o.matrix_world@Vector(c)
            for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
    cx=(mn[0]+mx[0])/2; cy=(mn[1]+mx[1])/2
    s=length/max(mx[0]-mn[0],mx[1]-mn[1])
    from mathutils import Matrix
    M=Matrix.Translation((x,y,0))@Matrix.Rotation(math.radians(rz),4,'Z')@Matrix.Scale(s,4)@Matrix.Translation((-cx,-cy,-mn[2]))
    for o in parts: o.matrix_world=M@o.matrix_world
    bpy.context.view_layer.update(); return parts

def stables_t1():
    """make-do: open lean-to over the rear half, back wall only, tie rail + trough in the yard."""
    clear_scene()
    for x in XS: put("Wall_Plaster_Straight",x,4,0,180)       # back wall only
    for x in XS:                                              # plain wood lean roof over rear 4 m, high at back
        for y in (1.2,2.8): put("Roof_Wooden_2x1",x,y,2.4)
    for x in (-4,4): post(x,0.0,2.6,0.1)
    for x in (-2,0,2): post(x,0.0,2.6,0.1)
    box("Beam",0,0,2.6,8.2,0.14,0.16)
    hay(-2.5,3.0,1.6,0.9,0.7); hay(-1.2,3.2,0.9,0.7,0.5)
    rail(-3.5,3.5,-3.2); trough(2.0,-2.4)
    box("Bucket",-3.9,-2.4,0.15,0.35,0.35,0.3,"MI_WoodTrim_Wear")
    animal("Horse",-1.2,-2.0,0,2.0)                         # ONE horse, tied at the rail, under no roof
    rename_materials(); door_marker(-4.2,"Door_Stables_T1")


ROOF_Z=0.55   # v3: the 9 m round-tile roof read as a barn; squash pitch so a stable roof sits low
def roof_low():
    objs=put("Roof_RoundTiles_8x8",0,0,H)+put("Roof_Front_Brick8",0,-4,H,0)+put("Roof_Front_Brick8",0,4,H,180)
    for o in objs:
        if o.parent is None: o.scale.z*=ROOF_Z
    bpy.context.view_layer.update()

def stables_t2():
    """sound: plaster on three sides, tiled roof, four stalls with fenced fronts."""
    clear_scene()
    walls("plaster",0,front={-3:"Straight",3:"Straight"},back=True,sides=True,thin=(1,-1))
    # open middle front: two posts + lintel
    for x in (-2,2): post(x,-4,2.6,0.14)
    box("Lintel",0,-4,2.75,4.2,0.2,0.3)
    floors("Floor_WoodDark")
    for x in (-1.6,-0.55,0.55,1.6): pass
    for x in (-3,-1,1,3): box("StallDiv",x,2.0,0.55,0.08,3.2,1.1)   # four stalls along the back
    for x in (-3.5,-1.5,0.5,2.5): hay(x+0.9,3.2,1.0,0.8,0.5)
    for x in (-2,0,2): animal("Horse",x,2.2,0,2.3)           # three stalled, facing out
    animal("Horse",-1.9,-5.3,0,2.3); animal("Horse",2.0,-5.2,20,2.3)   # two tied out front, where the road can see them
    rail(-3,3,-6.4,1.0); trough(0.1,-5.5,1.4)
    roof_low()
    put("Prop_Chimney",3,3,H)
    rename_materials(); door_marker(-4.2,"Door_Stables_T2")

def stables_t3():
    """proud: cut stone all round, arched doors, cobbled yard, iron fence, loft window, farrier at the corner."""
    clear_scene()
    walls("brick",0,front={-3:"Window_Wide_Round",-1:"Door_Round",1:"Door_Round",3:"Window_Wide_Round"},back=True,sides=True,thin=(1,-1))
    for x in (-1,1): put("Door_8_Round",x-0.5,-4,0,0)
    for x in (-3,3): put("Window_Wide_Round1",x,-4,0,0)
    floors("Floor_UnevenBrick")
    for sx in (-5.5,0,5.5): pass
    for x in (-3,-1,1,3):
        for y in (-5,): put("Floor_UnevenBrick",x,y,0)       # cobbled yard apron
    for x in (-3,-1,1,3): put("Floor_UnevenBrick",x,-6,0)
    for x in (-3,-1,1,3): box("StallDiv",x,2.0,0.6,0.1,3.2,1.2)
    for x in (-3.5,-1.5,0.5,2.5): hay(x+0.9,3.2,1.0,0.8,0.5)
    roof_low()
    put("Prop_Chimney",3,3,H); put("Prop_Chimney2",-3,3,H)
    put("Prop_MetalFence_Ornament",-3,-6.9,0,0); put("Prop_MetalFence_Ornament",3,-6.9,0,0)
    trough(-3.2,-4.9,1.8)
    box("Anvil",4.6,-4.6,0.45,0.5,0.8,0.9,"MI_MetalOrnaments"); box("Forge",5.4,-4.9,0.5,0.9,0.9,1.0,"MI_RockTrim")
    post(-4.3,-6.9,3.6,0.08); post(4.3,-6.9,3.6,0.08)
    for x in (-2,0,2): animal("Horse",x,2.2,0,2.4)           # three in the stalls
    animal("Horse",-0.9,-5.6,0,2.4); animal("Horse",1.2,-5.4,15,2.4)   # two in the yard
    rename_materials(); door_marker(-6.9,"Door_Stables_T3")

BUILDERS={"stables_t1":stables_t1,"stables_t2":stables_t2,"stables_t3":stables_t3}
ORDER=("stables_t1","stables_t2","stables_t3")

def meshes(): return [o for o in bpy.data.objects if o.type=='MESH' and not o.hide_render and o.name!="Ground"]
def bounds():
    mn=[1e9]*3; mx=[-1e9]*3
    for o in meshes():
        for c in o.bound_box:
            w=o.matrix_world@Vector(c)
            for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
    return mn,mx
def ground(cx,cy,mn_name,sx,sy):
    bm=bmesh.new(); bmesh.ops.create_grid(bm,x_segments=1,y_segments=1,size=1.0)
    me=bpy.data.meshes.new("Ground"); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new("Ground",me); bpy.context.scene.collection.objects.link(o)
    o.scale=(sx,sy,1); o.location=(cx,cy,-0.03); me.materials.append(mat(mn_name)); return o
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
def render_to(path,minfrac=0.06):
    bpy.context.scene.render.filepath=path; bpy.ops.render.render(write_still=True)
    img=bpy.data.images.load(path); a=np.array(img.pixels[:]).reshape(img.size[1],img.size[0],4)[:,:,3]
    opaque=int((a>0.01).sum()); border=int((a[0]>0.01).sum()+(a[-1]>0.01).sum()+(a[:,0]>0.01).sum()+(a[:,-1]>0.01).sum())
    frac=opaque/a.size; print(f"RENDER {os.path.basename(path)} opaque={opaque} ({100*frac:.1f}%) border={border}")
    bpy.data.images.remove(img)
    assert opaque>100,"BLANK"; assert border==0,"BORDER"; assert frac>minfrac,f"TOO SMALL {100*frac:.1f}%"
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
    print("EXPORTED",p,os.path.getsize(p))
def main():
    global NOCLEAR
    setup(PX); light(); res={}
    for key in ([ONLY] if ONLY else ORDER):
        BUILDERS[key](); tint(); light(); bpy.context.view_layer.update()
        mn,mx=bounds(); dims=[mx[i]-mn[i] for i in range(3)]
        cx=(mn[0]+mx[0])/2; cy=(mn[1]+mx[1])/2; cz=(mn[2]+mx[2])/2
        print(f"{key} x={dims[0]:.2f} (plot {PLOT[0]}) depth={dims[1]:.2f} (plot {PLOT[1]}) h={dims[2]:.2f} min={[round(v,2) for v in mn]} max={[round(v,2) for v in mx]}")
        export("town_"+key)
        ground(cx,cy,"MI_Cobble" if key.endswith("3") else "MI_Dirt",sx=5.4,sy=5.8); tint()
        d=max(dims)*3.0
        for v,az in (("front",0),("side",90),("back",180)):
            cam((cx,cy,cz),d,az,18); render_to(os.path.join(RDIR,f"town_{key}_{v}.png"))
        h=hero(cx+2.6,max(mn[1]+0.8,-5.2)); cam((cx,cy,cz),d*1.08,25,18); render_to(os.path.join(RDIR,f"town_{key}_hero.png"))
        for o in h: bpy.data.objects.remove(o,do_unlink=True)
        res[key]=dims
    if len(res)==3:
        clear_scene(); light(); gap=15.0; NOCLEAR=True
        for i,key in enumerate(ORDER):
            before=set(bpy.data.objects); BUILDERS[key](); tint()
            for o in bpy.data.objects:
                if o not in before and o.parent is None: o.location.x+=(i-1)*gap
        bpy.context.view_layer.update(); ground(0,-1,"MI_Dirt",sx=19.5,sy=6); tint()
        cam((0,-1,H*0.8),66,0,14); render_to(os.path.join(RDIR,"town_stables_tiers_side_by_side.png"),0.04)
    print("DONE",res)
main()
