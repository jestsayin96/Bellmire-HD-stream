# vendorcartgen - ROADSIDE VENDOR CARTS, three variants x three tiers (level 1/5/9), Z-up, front = Blender -Y = glTF +Z.
#   blender -b -noaudio -P tools/art/vendorcartgen.py -- --repo <repo> [--px 768] [--only stall_cart_t1]
# Content: data/lore_lines.json town_street_life.vendor_carts (C-343): stall_cart / barrel_cluster / produce_stall, tiers keyed 1/5/9.
# WEAR is the spec: t1 grey patched make-do, t2 painted and sound, t3 lettered, licensed, iron-shod, graded.
import bpy, bmesh, sys, os, math
from mathutils import Vector
import numpy as np
def _args(): return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a=_args(); return a[a.index(n)+1] if n in a else d
REPO=arg("--repo", r"C:\hd adventure\bellmire-art"); PX=int(arg("--px","768")); ONLY=arg("--only"); SHEETS="--sheets" in _args()
OUTDIR=os.path.join(REPO,"assets","props","vendor_carts"); RDIR=os.path.join(REPO,"renders","art","town","vendor_carts")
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
def stall_cart(t):
    w={1:"gray",2:"wood2",3:"wood3"}[t]
    if t==1:
        for i in range(6): box(0,-.4+i*.16,.55,1.5,.15,.05,"patch" if i==2 else w, rot=(0,0,.02*(i%2)))
        wheel(0,-.52,.3,.06,0,w,solid=True); wheel(0,.52,.3,.06,0,w,solid=True); cone(0,0,.3,.04,.04,1.1,"dark",rot=(math.pi/2,0,0),seg=8)
        for s in(-1,1): box(1.35,s*.32,.48,1.2,.05,.05,w,rot=(0,.14,0))
        box(-.75,-.1,.35,.05,.05,.5,w); box(-.65,.0,.62,.5,.04,.12,"patch",rot=(0,0,.5))  # broken plank patch + prop
        barrel(-.3,.0,.575,.24,.5,"rope",hoops=(.25,.75),wood="gray"); sack(.35,.1,.575,.22,.3,"sack2"); box(.5,-.2,.6,.34,.3,.1,"sack2")
    if t==2:
        for i in range(6): box(0,-.4+i*.16,.6,1.7,.155,.05,w)
        for s in(-1,1):
            box(0,s*.48,.72,1.7,.04,.2,"blue"); box(s*.83,0,.72,.04,.96,.2,"blue")
        wheel(0,-.6,.4,.07,6,w); wheel(0,.6,.4,.07,6,w); cone(0,0,.4,.04,.04,1.25,"dark",rot=(math.pi/2,0,0),seg=8)
        for s in(-1,1): box(1.55,s*.34,.55,1.4,.05,.055,w,rot=(0,.14,0))
        for s in(-1,1): box(s*.75,-.45,1.2,.05,.05,1.2,w)
        for s in(-1,1): box(s*.75,.45,1.2,.05,.05,1.2,w)
        awning(-.9,.9,.5,-.7,1.85,1.55,6,"red","cream")
        barrel(-.45,.15,.65,.25,.55,"iron"); crate(.25,.1,.65,.42,.42,.28,w,"apple"); crate(.62,.15,.65,.3,.3,.22,w,"carrot")
    if t==3:
        for i in range(6): box(0,-.4+i*.16,.72,1.9,.155,.05,w)
        for s in(-1,1):
            box(0,s*.5,.9,1.9,.045,.34,"green"); box(0,s*.5,1.09,1.96,.06,.04,"gold"); box(s*.95,0,.9,.045,1.0,.34,"green")
        box(0,-.53,.9,1.3,.012,.22,"cream"); letters(0,-.545,.9,9,.07)
        box(.78,-.53,.78,.16,.012,.12,"cream"); ball(.78,-.545,.74,.03,"seal")   # licence nailed to the side, seal
        wheel(0,-.66,.48,.08,8,w,tyre="iron"); wheel(0,.66,.48,.08,8,w,tyre="iron"); cone(0,0,.48,.05,.05,1.4,"iron",rot=(math.pi/2,0,0),seg=8)
        for s in(-1,1):
            for k in range(3): box(0,s*.5,.62+k*.015,1.0-k*.2,.05,.012,"iron")   # leaf spring under the bed
        for s in(-1,1): box(1.7,s*.36,.62,1.6,.05,.06,w,rot=(0,.12,0)); box(2.45,s*.36,.6,.08,.07,.07,"iron")
        for s in(-1,1): box(s*.9,-.5,1.35,.05,.05,1.35,"iron"); box(s*.9,.5,1.35,.05,.05,1.35,"iron")
        awning(-1.0,1.0,.58,-.78,2.1,1.75,8,"green","cream",valance="green")
        ball(-.9,-.62,1.5,.07,"glass"); box(-.9,-.62,1.58,.012,.012,.14,"iron")
        barrel(-.55,.15,.77,.25,.55,"iron",hoops=(.15,.5,.85)); barrel(-.05,.15,.77,.25,.55,"iron",hoops=(.15,.5,.85))
        crate(.5,.1,.77,.45,.45,.3,w,"apple"); crate(.5,.1,1.07,.4,.4,.25,w,"carrot"); sack(.85,.15,.77,.2,.4,"cream")
# ============ B. BARREL CLUSTER ============
def barrel_cluster(t):
    if t==1:
        barrel(-.25,0,0,.3,.7,"rope",hoops=(.25,.75),wood="gray"); barrel(.32,.1,0,.28,.62,"rope",hoops=(.3,.7),wood="gray")
        crate(.0,-.55,0,.5,.4,.3,"gray","apple",gap=True); box(-.45,-.5,.12,.5,.04,.12,"patch",rot=(0,0,.4))
        box(.7,-.1,.26,.45,.04,.22,"gray",rot=(0,.9,0)); sack(.5,-.5,0,.2,.3,"sack2")
    if t==2:
        box(0,0,.04,1.7,1.2,.08,"wood2")                               # plank pallet to stand them on
        for (x,y) in((-.5,.28),(.05,.3),(.55,.25)): barrel(x,y,.08,.27,.62,"iron")
        barrel(-.25,-.28,.08,.25,.55,"iron"); barrel(.3,-.3,.08,.25,.55,"iron")
        box(-.25,-.28,.66,.4,.4,.03,"wood2"); apples(-.25,-.28,.66,3,3)
        crate(.7,-.35,.08,.38,.34,.26,"wood2","carrot"); cone(-.75,-.4,.28,.015,.015,.5,"wood2",rot=(.0,.35,0),seg=6); cone(-.7,-.42,.14,.07,.05,.12,"iron",seg=10)  # scoop on a string
    if t==3:
        box(0,0,.05,2.4,1.5,.1,"stone"); box(0,0,.12,2.3,1.4,.04,"wood3")
        for i in range(3):
            for j,(y,hh) in enumerate(((.38,.62),(-.12,.58))):
                x=-.8+i*.8; barrel(x,y,.14,.3,hh,"iron",hoops=(.15,.5,.85),wood="wood3"); box(x,y-.31,.14+hh*.5,.2,.012,.16,"cream"); box(x,y-.32,.14+hh*.5,.1,.012,.03,"dark")
        for s in(-1,1): box(s*1.15,-.55,.6,.07,.07,1.0,"wood3"); box(s*1.15,.65,.8,.07,.07,1.5,"wood3")
        box(0,-.55,1.12,2.4,.04,.06,"wood3"); awning(-1.2,1.2,.65,-.62,1.55,1.3,8,"red","cream",valance="red")
        box(0,-.6,.95,1.0,.02,.2,"cream"); letters(0,-.615,.95,6,.06)
        crate(.9,-.62,.14,.35,.3,.22,"wood3","apple")
# ============ C. PRODUCE STALL ============
def produce_stall(t):
    if t==1:
        for s in(-1,1): box(s*.62,-.2,.38,.05,.05,.8,"gray",rot=(.15,0,0)); box(s*.62,.2,.38,.05,.05,.8,"gray",rot=(-.15,0,0))
        box(0,0,.78,1.5,.7,.04,"gray"); box(-.2,.0,.8,.5,.3,.03,"patch")
        box(.62,.05,.1,.28,.22,.18,"stone")  # a block packed under one leg
        for s in(-1,1): box(s*.7,.33,.95,.04,.04,1.9,"gray")
        awning(-.8,.8,.42,-.42,1.85,1.55,5,"sack","sack2")
        box(.3,-.15,1.0,.18,.012,.16,"patch",rot=(.3,0,0)); cone(.0,.38,1.8,.02,.02,.5,"rope",rot=(0,1.57,0),seg=6)
        crate(.2,0,.8,.45,.35,.22,"gray","apple"); sack(-.45,.1,.8,.17,.22,"sack2")
    if t==2:
        for s in(-1,1):
            for y in(-.4,.4): box(s*.85,y,.95,.07,.07,1.9,"wood2")
        box(0,0,.82,1.8,.9,.05,"wood2"); box(0,-.44,.42,1.8,.04,.8,"red"); box(0,-.46,.5,1.0,.012,.16,"cream")
        box(0,.4,1.85,1.8,.05,.05,"wood2"); awning(-.95,.95,.55,-.62,1.95,1.62,6,"red","cream",valance="red")
        crate(-.55,0,.85,.45,.4,.24,"wood2","apple"); crate(.0,0,.85,.45,.4,.24,"wood2","carrot"); crate(.55,0,.85,.45,.4,.24,"wood2","cabbage")
        cone(1.1,-.2,.14,.12,.1,.28,"wood2",seg=12); cone(1.1,-.2,.3,.12,.12,.012,"iron",seg=12)  # bucket
    if t==3:
        box(0,0,.04,2.5,1.5,.08,"stone")
        for s in(-1,1):
            for y in(-.55,.55): box(s*1.05,y,1.2,.09,.09,2.4,"wood3")
        box(0,-.5,.5,2.1,.05,.9,"green"); box(0,-.5,.98,2.2,.06,.07,"gold"); box(0,-.53,.55,1.3,.012,.24,"cream"); letters(0,-.545,.55,8,.07)
        box(0,0,.95,2.1,1.0,.05,"wood3")
        box(0,.55,2.2,2.3,.05,.3,"wood3"); box(0,.0,2.52,2.5,1.3,.08,"shingle",rot=(0,0,0))
        for k in range(5): box(0,-.52+k*.26,2.42+.0,2.5,.3,.05,"shingle" if k%2 else "wood3",rot=(.18,0,0))
        box(0,-.6,2.1,1.1,.03,.28,"cream"); letters(0,-.62,2.1,7,.06)
        box(-.85,-.25,1.12,.3,.3,.22,"wood3"); crate(-.8,0,.98,.5,.4,.26,"wood3","apple"); crate(-.2,0,.98,.5,.4,.26,"wood3","carrot")
        crate(.4,0,.98,.5,.4,.26,"wood3","cabbage"); crate(.4,0,1.24,.44,.34,.2,"wood3","apple")
        box(.9,-.15,1.4,.02,.02,.6,"iron"); box(.9,-.15,1.7,.55,.02,.02,"iron"); cone(.65,-.15,1.38,.1,.08,.02,"gold",seg=10); cone(1.15,-.15,1.38,.1,.08,.02,"gold",seg=10)  # scales
        ball(-1.0,-.6,1.9,.07,"glass")
BUILDERS={}
for v,f in(("stall_cart",stall_cart),("barrel_cluster",barrel_cluster),("produce_stall",produce_stall)):
    for t in(1,2,3): BUILDERS[f"{v}_t{t}"]=(lambda f=f,t=t: f(t))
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
    for key in ([ONLY] if ONLY else ([] if SHEETS else ORDER)):
        clear_scene(); light(); BUILDERS[key](); bpy.context.view_layer.update()
        mn,mx=bounds(); dims=[mx[i]-mn[i] for i in range(3)]
        assert mn[2]>-0.02 and mn[2]<0.12, f"{key} not on ground z={mn[2]}"
        cx=(mn[0]+mx[0])/2; cy=(mn[1]+mx[1])/2; cz=(mn[2]+mx[2])/2
        print(f"{key} x={dims[0]:.2f} y={dims[1]:.2f} z={dims[2]:.2f} min={[round(v,2) for v in mn]} max={[round(v,2) for v in mx]} objs={len(meshes())}")
        export("vendor_"+key)
        ground(cx,cy,dims[0]*0.45+0.5,dims[1]*0.45+0.6,"sack2")
        d=max(dims)*2.3+1.4
        for v,az in(("front",0),("side",90),("back",180)):
            cam((cx,cy,cz),d,az,16); render_to(os.path.join(RDIR,f"vendor_{key}_{v}.png"))
        bpy.data.objects.remove(bpy.data.objects["Ground"],do_unlink=True); ground(cx+.5,cy,dims[0]*0.5+1.9,dims[1]*0.5+1.4,"sack2")
        h=hero(mx[0]+1.0,-0.2); cam((cx+.5,cy,cz+.4),max(d*1.7,11.5),25,16); render_to(os.path.join(RDIR,f"vendor_{key}_hero.png"),0.02)
        res[key]=dims
    if not ONLY:
        for v in("stall_cart","barrel_cluster","produce_stall"):
            clear_scene(); light(); gap=3.6
            for i,t in enumerate((1,2,3)):
                before=set(bpy.data.objects); BUILDERS[f"{v}_t{t}"]()
                for o in bpy.data.objects:
                    if o not in before and o.parent is None: o.location.x+=(i-1)*gap
            bpy.context.view_layer.update(); mn,mx=bounds(); zc=(mn[2]+mx[2])/2
            ground(0,0,(mx[0]-mn[0])*0.5,(mx[1]-mn[1])*0.9+0.6,"sack2")
            cam((0,0,zc),(mx[0]-mn[0])*1.5+3.5,0,14); render_to(os.path.join(RDIR,f"vendor_{v}_tiers_side_by_side.png"),0.04)
        clear_scene(); light(); gap=3.6; rowgap=3.0
        for r,v in enumerate(("stall_cart","barrel_cluster","produce_stall")):
            for i,t in enumerate((1,2,3)):
                before=set(bpy.data.objects); BUILDERS[f"{v}_t{t}"]()
                for o in bpy.data.objects:
                    if o not in before and o.parent is None: o.location.x+=(i-1)*gap; o.location.y+=(r-1)*rowgap
        bpy.context.view_layer.update(); mn,mx=bounds(); zc=(mn[2]+mx[2])/2
        ground(0,0,(mx[0]-mn[0])*0.5,(mx[1]-mn[1])*0.5,"sack2")
        cam((0,0,zc),(mx[0]-mn[0])*1.6+5,0,38); render_to(os.path.join(RDIR,"vendor_carts_all_nine.png"),0.03)
    print("DONE",{k:[round(x,2) for x in v] for k,v in res.items()})
main()
