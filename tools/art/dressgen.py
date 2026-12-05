# dressgen - TOWN STREET DRESSING LADDERS (growth.gd _FEATURE_KEYS: town_door_awnings, town_front_benches, town_produce_displays, town_window_flower_boxes), t1/t2/t3 each. Z-up, front = Blender -Y = glTF +Z; wall plane is y=0, wall behind (+Y).
#   blender -b -noaudio -P tools/art/dressgen.py -- --repo <repo> [--px 768] [--only door_awning_t1]
#   blender -b -noaudio -P tools/art/lanterngen.py -- --repo <repo> [--px 768] [--only range_t1] [--sheets]
# Footprint 13 m (x) by 21 m (y). Entrance and shooting end on the front (-Y) edge; targets and backstop at the far (+Y) end.
# WEAR is the spec: t1 one bale on two leaning stakes, a scratched line, a bow against a post, a dirt bank, a broken fence;
#   t2 three painted straw butts on plank stands, an earth backstop faced in boards, a roofed shooting shed with a rack and quiver barrel, sound fence;
#   t3 stone-faced butt wall with piers and cap, five-ring painted targets on iron-shod stands, a tiled pavilion, kerbed line, distance stones, banner and score board.
import bpy, bmesh, sys, os, math, random
from mathutils import Vector
import numpy as np
def _args(): return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a=_args(); return a[a.index(n)+1] if n in a else d
REPO=arg("--repo", r"C:\hd adventure\bellmire-art"); PX=int(arg("--px","768")); ONLY=arg("--only"); SHEETS="--sheets" in _args()
OUTDIR=os.path.join(REPO,"assets","props","street"); RDIR=os.path.join(REPO,"renders","art","town","dressing")
os.makedirs(OUTDIR,exist_ok=True); os.makedirs(RDIR,exist_ok=True)
HERO=os.path.join(REPO,"addons","kaykit_character_pack_adventures","Characters","gltf","Knight.glb")
BODY={"Knight_Body","Knight_Head","Knight_Helmet","Knight_ArmLeft","Knight_ArmRight","Knight_LegLeft","Knight_LegRight","Knight_Cape"}
PAL={"gray":(.33,.30,.27),"patch":(.58,.44,.26),"wood2":(.47,.31,.17),"wood3":(.52,.33,.14),"dark":(.12,.09,.07),"iron":(.14,.14,.16),
"sack":(.56,.47,.31),"rope":(.62,.52,.33),"red":(.62,.14,.10),"cream":(.88,.82,.66),"green":(.14,.36,.22),"gold":(.72,.55,.18),
"stone":(.50,.48,.44),"stone2":(.42,.40,.37),"shingle":(.30,.22,.16),"tile":(.48,.22,.15),"soil":(.24,.16,.10),"soil2":(.30,.21,.13),
"leaf":(.22,.45,.15),"dry":(.42,.40,.20),"wheat":(.82,.68,.25),"cabbage":(.45,.62,.30),"straw":(.74,.62,.30),"thatch":(.50,.42,.24),
"grass":(.27,.36,.17),"white":(.86,.83,.74),"blue":(.16,.28,.50),"seal":(.55,.10,.10),"cloth":(.50,.42,.36)}
def M(k):
    n="R_"+k; m=bpy.data.materials.get(n)
    if m is None:
        m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value=(*PAL[k],1); b.inputs["Roughness"].default_value=0.5 if k in("iron","gold") else 0.93
        if k in("iron","gold"): b.inputs["Metallic"].default_value=0.6
    return m
def link(o,k):
    bpy.context.scene.collection.objects.link(o); o.data.materials.append(M(k)); return o
def box(cx,cy,cz,sx,sy,sz,k,rot=(0,0,0)):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1.0); me=bpy.data.meshes.new("b"); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new("b",me); o.scale=(sx,sy,sz); o.location=(cx,cy,cz); o.rotation_euler=rot; return link(o,k)
def cone(cx,cy,cz,r1,r2,d,k,rot=(0,0,0),seg=10):
    bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,cap_tris=False,segments=seg,radius1=r1,radius2=r2,depth=d)
    me=bpy.data.meshes.new("c"); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new("c",me); o.location=(cx,cy,cz); o.rotation_euler=rot
    for p in me.polygons: p.use_smooth=True
    return link(o,k)
def ball(cx,cy,cz,r,k,sc=(1,1,1)):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2,radius=r); me=bpy.data.meshes.new("s"); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new("s",me); o.location=(cx,cy,cz); o.scale=sc
    for p in me.polygons: p.use_smooth=True
    return link(o,k)
def gable(cx,cy,w,h,th,z0,k):
    # triangle prism: base width w at z0, apex height h, thickness th along Y
    me=bpy.data.meshes.new("g"); a=th/2
    v=[(-w/2,-a,0),(w/2,-a,0),(0,-a,h),(-w/2,a,0),(w/2,a,0),(0,a,h)]
    me.from_pydata(v,[],[(0,2,1),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)]); me.update()
    o=bpy.data.objects.new("g",me); o.location=(cx,cy,z0); return link(o,k)
def roof(cx,cy,sx,sy,wallh,pitch,k,k2=None,over=.35,th=.12):
    a=math.radians(pitch); half=sx/2; L=half/math.cos(a)+over
    for s in(-1,1):
        box(cx+s*half/2,cy,wallh+(half/2)*math.tan(a)+th/2,L,sy+2*over,th,k2 if (k2 and s>0) else k,rot=(0,s*a,0))
    return half*math.tan(a)
def post(x,y,h,k,lean=0.0,w=.12): return box(x,y,h/2+abs(lean)*h*.5+.02,w,w,h,k,rot=(lean,lean*.6,0))
def fence(x0,y0,x1,y1,k,rk,gaps=(),lean=0.0,seed=1,rails=2,h=1.1,step=1.6):
    r=random.Random(seed); L=math.hypot(x1-x0,y1-y0); n=max(1,int(L/step)); ang=math.atan2(y1-y0,x1-x0)
    for i in range(n+1):
        t=i/n; x=x0+(x1-x0)*t; y=y0+(y1-y0)*t
        if any(a<=t*L<=b for a,b in gaps): continue
        post(x,y,h*(1-(.25*r.random() if lean else 0)),k,lean*(r.random()-.5)*2)
    for j in range(rails):
        z=h*(.35+.4*j)
        for i in range(n):
            a=i*L/n; b=(i+1)*L/n
            if any(ga<=(a+b)/2<=gb for ga,gb in gaps): continue
            if lean and r.random()<.3: continue
            xm=x0+(x1-x0)*((i+.5)/n); ym=y0+(y1-y0)*((i+.5)/n)
            box(xm,ym,z+(.08*(r.random()-.5) if lean else 0),L/n,.05,.07,rk,rot=(0,0,ang))
def rows(x0,x1,y0,n,pitch,soilk,plant,density,h,r,cropk,ridge=.1,alt=None):
    for i in range(n):
        y=y0+i*pitch; box((x0+x1)/2,y,ridge/2,x1-x0,pitch*.5,ridge,soilk if i%2==0 else (alt or soilk))
        m=int((x1-x0)/density)
        for j in range(m):
            if r.random()>plant: continue
            x=x0+density*(j+.5)+(r.random()-.5)*.08
            hh=h*(.6+.5*r.random())
            if cropk=="wheat":
                cone(x,y,ridge+hh/2,.045,.015,hh,"wheat",seg=5); cone(x+.05,y+.04,ridge+hh*.45,.03,.012,hh*.9,"wheat",seg=5)
            elif cropk=="cabbage": ball(x,y,ridge+.12,.14,"cabbage",(1,1,.8))
            else: cone(x,y,ridge+hh/2,.07,.01,hh,cropk,seg=5)
def scarecrow(x,y,t):
    box(x,y,1.0,.08,.08,2.0,"wood2" if t>1 else "gray"); box(x,y,1.55,1.2,.06,.07,"wood2" if t>1 else "gray",rot=(0,.12*(t==1),0))
    ball(x,y-.02,1.95,.17,"sack"); box(x,y-.03,1.15,.55,.05,.7,"cloth" if t==1 else "blue",rot=(0,0,0))
    if t==1: box(x+.38,y,1.0,.14,.03,.45,"cloth",rot=(0,.3,0)); box(x-.4,y,1.08,.12,.03,.4,"cloth",rot=(0,-.2,0))
    if t==2: cone(x,y,2.1,.28,.28,.03,"straw"); cone(x,y,2.18,.14,.12,.14,"straw")
def hay(x,y,r,h,k="straw"): cone(x,y,h/2,r,r*.75,h,k,seg=12); cone(x,y,h+r*.2,r*.7,.02,r*.5,k,seg=12)
def cartw(x,y,r,k,tyre=None):
    cone(x,y,r,r,r,.07,k,rot=(0,math.pi/2,0),seg=16)
    if tyre: cone(x,y,r,r*1.03,r*1.03,.08,tyre,rot=(0,math.pi/2,0),seg=16)
def cart(x,y,t,yaw=0):
    k="wood2" if t>1 else "gray"
    box(x,y,.62,1.9,1.1,.07,k); 
    for s in(-1,1): box(x+s*.95,y,.8,.05,1.1,.32,k); box(x,y+s*.55,.8,1.9,.05,.32,k)
    cartw(x-1.0,y,.42,k,"iron" if t==3 else None); cartw(x+1.0,y,.42,k,"iron" if t==3 else None)
    box(x,y-1.7,.62,.06,2.4,.06,k)


def meshes(): return [o for o in bpy.data.objects if o.type=='MESH' and o.name!="Ground" and not o.hide_render and not o.get("hero") and not o.get("body")]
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
    c=bpy.data.cameras.get("Cam") or bpy.data.cameras.new("Cam"); c.lens=50; c.clip_end=500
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
    for o in bpy.data.objects: o.select_set(False)
    keep=[o for o in bpy.data.objects if o.type=='MESH' and not o.get("hero") and not o.get("body") and o.name!="Ground"]
    for o in keep: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=p,export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_image_format='JPEG')
    print("EXPORTED",p,os.path.getsize(p)); return p

def disc(cx,cy,r):
    o=cone(cx,cy,-.02,r,r,.04,"grass",seg=40); o.name="Ground"

PAL.update({"plaster":(.74,.68,.55),"pink":(.85,.40,.50),"yellow":(.90,.78,.20),"violet":(.50,.30,.62),"apple":(.62,.12,.10),"ivy":(.12,.30,.12),"pumpkin":(.80,.45,.12),"onion":(.70,.55,.30)})
def bx(*a,**k):
    o=box(*a,**k); o["body"]=1; return o
def wall(w,h,door=False,win=None):
    bx(0,.2,h/2,w,.4,h,"plaster"); bx(0,.18,.1,w+.04,.44,.2,"stone2")
    if door:
        bx(0,-.015,1.05,1.1,.03,2.1,"dark"); bx(0,-.03,2.14,1.3,.06,.08,"wood3")
        for s_ in(-1,1): bx(s_*.6,-.03,1.05,.08,.06,2.1,"wood3")
    if win:
        bx(0,-.015,win,.9,.03,1.1,"dark"); bx(0,-.03,win+.58,1.1,.06,.07,"wood3"); bx(0,-.03,win,.04,.05,1.1,"wood3")
        for s_ in(-1,1): bx(s_*.5,-.03,win,.07,.06,1.2,"wood3")
        bx(0,-.05,win-.6,1.1,.1,.06,"stone")
def cloth(W,D,H0,H1,n,k1,k2,th=.03):
    a=math.atan2(H0-H1,D); L=math.hypot(D,H0-H1); w=W/n
    for i in range(n): box(-W/2+w*(i+.5),-D/2,(H0+H1)/2,w,L,th,k1 if i%2==0 else k2,rot=(a,0,0))
    return a,L
def veg(x,y,z,r,k,sc=(1,1,1)): return ball(x,y,z,r,k,sc)
def crate(x,y,z,w,d,h,k):
    box(x,y,z+h/2,w,d,h,k)
    for j in(1,2): box(x,y-d/2-.005,z+h*j/3,w+.02,.015,.035,"dark")
def door_awning(t):
    r=random.Random(700+t)
    if t==1:
        W,D,H0,H1=1.7,.95,2.55,2.15; wall(W+1.4,3.3,door=True)
        a,L=cloth(W,D,H0,H1,1,"sack","sack",.025)
        for (x,f,sx) in((-.45,.35,.4),(.3,.7,.35),(.55,.2,.3)): box(x,-D*f,(H0+H1)/2+(H0-H1)*(.5-f)+.02,sx,.28,.03,"patch",rot=(a,0,0))
        for i in range(6): hh=.1+.17*r.random(); box(-W/2+.15+i*.28,-D,H1-hh/2,.2,.02,hh,"sack")
        for s_ in(-1,1): post(s_*(W/2-.05),-D+.06,H1+.12,"gray",lean=.05*s_,w=.09); box(s_*(W/2-.05),-D+.02,H1+.04,.12,.12,.04,"rope")
        box(0,-.04,H0,W,.05,.06,"gray")
    elif t==2:
        W,D,H0,H1=2.2,1.35,2.7,2.25; wall(W+1.4,3.4,door=True)
        a,L=cloth(W,D,H0,H1,8,"red","cream"); w=W/8
        for i in range(8): box(-W/2+w*(i+.5),-D-.01,H1-.1,w,.02,.2,"red" if i%2==0 else "cream")
        for s_ in(-1,1): box(s_*(W/2-.05),-D+.06,H1/2,.1,.1,H1,"wood2")
        box(0,-D+.02,H1-.02,W,.08,.08,"wood3"); box(0,-.04,H0,W,.06,.07,"wood3")
        for s_ in(-1,1): box(s_*(W/2-.05),-D/2,(H0+H1)/2-.12,.04,L,.04,"iron",rot=(a,0,0))
    else:
        W,D,H0,H1=2.9,1.9,2.9,2.35; wall(W+1.5,3.6,door=True)
        a,L=cloth(W,D,H0,H1,12,"red","cream"); w=W/12
        for i in range(12):
            x=-W/2+w*(i+.5); c="red" if i%2==0 else "cream"
            ball(x,-D-.01,H1-.1,.12,c,(w/.24,.12,.9)); box(x,-D-.02,H1-.24,.03,.02,.05,"gold")
        for s_ in(-1,1):
            x=s_*(W/2-.06); box(x,-D+.08,.07,.24,.24,.14,"stone"); cone(x,-D+.08,H1/2,.045,.045,H1,"iron",seg=10)
            for z in(.5,1.2,1.9): cone(x,-D+.08,z,.07,.07,.06,"iron",seg=10)
            ball(x,-D+.08,H1+.06,.06,"gold")
        box(0,-D+.02,H1-.02,W,.07,.07,"iron"); box(0,-.04,H0,W,.07,.08,"iron")
        for s_ in(-1,1): box(s_*W/4,-D/2,(H0+H1)/2-.1,.04,L,.04,"iron",rot=(a,0,0))
        box(0,-D+.06,H1-.58,.7,.04,.32,"cream"); box(0,-D+.04,H1-.58,.74,.03,.05,"gold")
        for s_ in(-1,1): box(s_*.3,-D+.06,H1-.3,.015,.015,.2,"iron")
def front_bench(t):
    if t==1:
        L=1.4; wall(L+.9,1.7)
        box(0,-.3,.43,L,.3,.05,"gray",rot=(0,.025,0)); box(.2,-.3,.46,.02,.3,.012,"dark")
        for s_ in(-1,1): ball(s_*.5,-.3,.2,.19,"stone2",(1.2,1,1.05))
        box(.55,-.62,.03,.5,.16,.04,"gray",rot=(0,0,.4))
    elif t==2:
        L=1.8; wall(L+.9,1.8)
        for k_,y in(("wood2",-.2),("wood2",-.4)): box(0,y,.47,L,.19,.05,k_)
        for s_ in(-1,1):
            for y in(-.15,-.45): box(s_*(L/2-.1),y,.22,.07,.07,.44,"wood3")
            box(s_*(L/2-.1),-.3,.3,.06,.38,.05,"wood3")
        box(0,-.1,.8,L,.05,.09,"wood3")
        for s_ in(-1,1): box(s_*(L/2-.1),-.12,.62,.06,.06,.38,"wood3")
    else:
        L=2.3; wall(L+.9,1.9)
        for s_ in(-1,1): box(s_*(L/2-.14),-.28,.25,.28,.5,.5,"stone"); box(s_*(L/2-.14),-.28,.52,.32,.54,.05,"stone2")
        for y in(-.12,-.28,-.44): box(0,y,.57,L-.2,.15,.06,"wood3")
        box(0,-.06,1.0,L-.3,.05,.1,"wood3"); box(0,-.06,.76,L-.3,.05,.06,"wood3")
        for i in range(9): box(-L/2+.3+i*(L-.6)/8,-.06,.88,.05,.04,.26,"wood2")
        for s_ in(-1,1): box(s_*(L/2-.14),-.1,.86,.06,.06,.7,"wood3"); ball(s_*(L/2-.14),-.1,1.24,.05,"gold"); box(s_*(L/2-.14),-.3,.78,.04,.4,.04,"iron")
        box(0,-.52,.4,.32,.02,.1,"gold")
def produce_display(t):
    r=random.Random(800+t)
    if t==1:
        wall(2.2,1.9); box(0,-.5,.01,1.5,1.1,.02,"sack")
        crate(-.35,-.5,.02,.55,.42,.38,"gray"); crate(.3,-.35,.02,.45,.4,.3,"gray")
        for i in range(4): veg(-.5+.17*i,-.5+.05*(i%2),.5,.13,"cabbage",(1,1,.85))
        for i in range(3): veg(.18+.14*i,-.35,.4,.08,"onion")
        for i in range(5): veg(-.7+.2*i,-.95+.05*r.random(),.07,.07,"cream",(1,1,.8))
        box(.7,-.2,.3,.4,.2,.55,"sack",rot=(0,.3,0))
    elif t==2:
        wall(2.6,2.2)
        box(0,-.5,.82,1.7,.75,.06,"wood2")
        for s_ in(-1,1):
            for y in(-.25,-.75): box(s_*.72,y,.4,.07,.07,.8,"wood3")
            box(s_*.72,-.5,.3,.07,.5,.06,"wood3")
        box(0,-.89,.55,1.7,.02,.55,"cream")
        for i,x in enumerate((-.55,0,.55)): crate(x,-.5,.85,.5,.5,.2,"wood3")
        for i in range(4): veg(-.7+.12*i,-.5,1.15,.09,"cabbage",(1,1,.85))
        for i in range(6): veg(-.12+.07*(i%3),-.5+.07*(i//3-.5),1.14,.055,"apple")
        for i in range(5): cone(.5+.04*(i-2),-.5,1.18,.025,.012,.32,"wheat",rot=(0,.12*(i-2),0),seg=5)
        cone(1.1,-.55,.18,.25,.19,.36,"straw",seg=10)
        for i in range(4): veg(1.1+.1*(i%2-.5),-.55+.08*(i//2-.5),.42,.08,"onion")
    else:
        wall(3.2,2.7)
        for k_,y,z,d in((0,-.2,.45,.5),(1,-.45,.8,.5),(2,-.7,1.15,.5)):
            pass
        for j,(y,z) in enumerate(((-.7,.45),(-.55,.85),(-.4,1.25))):
            box(0,y,z,2.3,.45,.05,"wood3",rot=(.12,0,0)); box(0,y-.22,z-.05,2.3,.03,.12,"wood2")
        for s_ in(-1,1):
            box(s_*1.12,-.45,.65,.08,.08,1.3,"wood2"); box(s_*1.12,-.2,.6,.08,.08,1.2,"wood2"); box(s_*1.12,-.7,.25,.08,.08,.5,"wood2")
        for j,(y,z) in enumerate(((-.7,.5),(-.55,.9),(-.4,1.3))):
            for i in range(9):
                x=-1.0+i*.25; k_=("cabbage","apple","pumpkin","onion","cabbage","apple","pumpkin","onion","cabbage")[(i+j*3)%9]
                veg(x,y,z+.1,.1,k_)
        for i in range(4): cone(-.9+.6*i,-.55,1.55,.03,.012,.4,"wheat",rot=(0,.1,0),seg=5)
        for s_ in(-1,1): box(s_*1.12,-.75,1.0,.08,.08,2.0,"wood3")
        a,L=cloth(2.5,.8,2.2,2.0,10,"red","cream")
        for i in range(10): box(-1.25+.125+.25*i,-.8,1.88,.25,.02,.15,"red" if i%2==0 else "cream")
        box(1.45,-.55,.35,.5,.4,.7,"wood2"); box(1.45,-.55,.72,.55,.45,.04,"wood3"); box(1.45,-.55,1.0,.02,.02,.5,"iron"); box(1.45,-.55,1.25,.4,.02,.02,"iron"); cone(1.25,-.55,1.05,.07,.07,.02,"gold",seg=8); cone(1.65,-.55,1.05,.07,.07,.02,"gold",seg=8)
        box(-1.5,-.85,.45,.04,.04,.9,"wood3"); box(-1.5,-.86,.75,.5,.03,.38,"dark"); box(-1.5,-.88,.78,.34,.01,.03,"cream"); box(-1.5,-.88,.7,.28,.01,.03,"cream")
def window_flower_box(t):
    r=random.Random(900+t); Z=1.2
    wall(2.3,2.6,win=1.75)
    if t==1:
        W,Dp,Ht=.85,.24,.2; box(0,-Dp/2-.02,Z+Ht/2,W,Dp,Ht,"gray"); box(0,-Dp/2-.02,Z+Ht-.01,W-.06,Dp-.05,.03,"soil")
        for i in range(7):
            hh=.12+.16*r.random(); cone(-.35+.115*i,-.1-.1*r.random(),Z+Ht+hh/2,.015,.006,hh,"dry",rot=(.15*(r.random()-.5),.2*(r.random()-.5),0),seg=4)
        ball(.1,-.14,Z+Ht+.17,.035,"yellow")
        for s_ in(-1,1): box(s_*.3,-.2,Z+.07,.025,.025,.14,"rope")
        box(-.2,-.02-Dp-.0,Z+.1,.02,.02,.1,"dark")
    elif t==2:
        W,Dp,Ht=1.05,.28,.24; box(0,-Dp/2-.02,Z+Ht/2,W,Dp,Ht,"wood2"); box(0,-Dp-.03,Z+Ht/2,W,.015,.08,"blue"); box(0,-Dp/2-.02,Z+Ht-.01,W-.06,Dp-.05,.03,"soil")
        for i in range(8): ball(-.45+.13*i,-.15,Z+Ht+.04,.06,"leaf",(1,1,.8))
        for i in range(6):
            x=-.4+.16*i; h=.1+.08*r.random(); cone(x,-.15,Z+Ht+h/2,.01,.006,h,"green",seg=4); ball(x,-.15,Z+Ht+h+.02,.04,("yellow","apple","cream")[i%3])
        for s_ in(-1,1):
            x=s_*.4; box(x,-.02,Z-.1,.04,.04,.22,"iron"); box(x,-.15,Z-.02,.04,.3,.04,"iron")
    else:
        W,Dp,Ht=1.3,.33,.28; box(0,-Dp/2-.02,Z+Ht/2,W,Dp,Ht,"white"); box(0,-Dp-.03,Z+Ht/2,W-.1,.015,.18,"blue")
        box(0,-Dp/2-.02,Z+Ht,W+.04,Dp+.03,.03,"gold"); box(0,-Dp/2-.02,Z+Ht+.01,W-.08,Dp-.06,.03,"soil")
        for i in range(10):
            x=-.55+.12*i; ball(x,-.17+.05*(i%2-.5),Z+Ht+.07,.07,("pink","apple","cream","violet","yellow")[i%5])
        for i in range(8): ball(-.5+.14*i,-.15,Z+Ht+.04,.06,"leaf",(1,1,.8))
        for s_ in(-1,1):
            for j in range(4): box(s_*(W/2-.04-.06*j),-Dp-.04,Z+Ht-.05-.06*j,.03,.02,.14,"ivy")
            x=s_*.5; box(x,-.02,Z-.12,.045,.045,.26,"iron"); box(x,-.17,Z-.02,.045,.34,.045,"iron"); box(x,-.1,Z-.1,.03,.2,.03,"iron",rot=(.7,0,0))
KINDS={"door_awning":door_awning,"front_bench":front_bench,"produce_display":produce_display,"window_flower_box":window_flower_box}
OFF={"window_flower_box":1.2}
BUILDERS={f"{k}_t{t}":(lambda f=f,t=t: f(t)) for k,f in KINDS.items() for t in(1,2,3)}
ORDER=list(BUILDERS)
GATE={"door_awning":.12,"front_bench":.04,"produce_display":.06,"window_flower_box":.03}
def bounds2(body):
    mn=[1e9]*3; mx=[-1e9]*3
    for o in bpy.data.objects:
        if o.type!='MESH' or o.name.startswith("Ground") or o.hide_render or o.get("hero"): continue
        if o.get("body") and not body: continue
        for c in o.bound_box:
            w=o.matrix_world@Vector(c)
            for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
    return mn,mx
def disc(cx,cy,r):
    o=cone(cx,cy,-.02,r,r,.04,"grass",seg=40); o.name="Ground"; o["body"]=1
def main():
    setup(PX); res={}
    for key in ([ONLY] if ONLY else ORDER):
        kind=key.rsplit("_t",1)[0]; off=OFF.get(kind,0.0)
        clear_scene(); light(); BUILDERS[key](); bpy.context.view_layer.update()
        mn,mx=bounds2(False); amn,amx=bounds2(True)
        dims=[mx[i]-mn[i] for i in range(3)]; adims=[amx[i]-amn[i] for i in range(3)]
        assert mn[2]-off>(-0.3 if off else -0.03) and mn[2]-off<0.12, f"{key} not on its base z={mn[2]-off}"
        print(f"{key} x={dims[0]:.2f} y={dims[1]:.2f} z={dims[2]:.2f} top={mx[2]-off:.2f} objs={len(meshes())}")
        shift=[o for o in bpy.data.objects if o.type=='MESH' and not o.get("body") and not o.get("hero") and o.name!="Ground"]
        for o in shift: o.location.z-=off
        bpy.context.view_layer.update(); export(key)
        for o in shift: o.location.z+=off
        bpy.context.view_layer.update()
        cx=(amn[0]+amx[0])/2; cy=(amn[1]+amx[1])/2; cz=(amn[2]+amx[2])/2
        disc(cx,cy,max(adims[0],adims[1])*.62); d=max(adims)*2.7
        for v,az in(("front",0),("side",90)):
            cam((cx,cy,cz),d,az,12); render_to(os.path.join(RDIR,f"{key}_{v}.png"),0.02)
        for o in bpy.data.objects:
            if o.get("body"): o.hide_render=True
        pcx=(mn[0]+mx[0])/2; pcy=(mn[1]+mx[1])/2; pcz=(mn[2]+mx[2])/2
        cam((pcx,pcy,pcz),max(dims)*3.2+1.0,180,12); render_to(os.path.join(RDIR,f"{key}_back.png"),0.005)
        for o in bpy.data.objects:
            if o.get("body"): o.hide_render=False
        h=hero(mx[0]+.6,-.9 if kind!="front_bench" else -.9); cam((cx,cy,cz),max(adims[0]+1.4,adims[2])*2.9,22,12); render_to(os.path.join(RDIR,f"{key}_hero.png"),0.01)
        res[key]=dims+[mx[2]-off]
    if not ONLY:
        for kind in KINDS:
            clear_scene(); light(); gap=0; objs=[]; H=[]
            for t in(1,2,3):
                before=set(bpy.data.objects); BUILDERS[f"{kind}_t{t}"]()
                objs.append([o for o in bpy.data.objects if o not in before and o.type=='MESH'])
            wid=[max(o.scale.x for o in ob if o.get("body")) for ob in objs]
            pad=.25; xs=[]; cur=0
            for i,w_ in enumerate(wid):
                cur+= (w_/2 if i==0 else wid[i-1]/2+pad+w_/2); xs.append(cur)
            mid_=(xs[0]-wid[0]/2+xs[2]+wid[2]/2)/2; xs=[x-mid_ for x in xs]; span=xs[2]+wid[2]/2-(xs[0]-wid[0]/2); gap=span/3
            for i,ob in enumerate(objs):
                for o in ob: o.location.x+=xs[i]
            bpy.context.view_layer.update()
            for i in range(3): disc(xs[i],-.3,wid[i]*.55)
            s=bpy.context.scene; s.render.resolution_x=1536; s.render.resolution_y=768
            d=span*(2.1 if kind=="window_flower_box" else 1.7); zc=max(res[f"{kind}_t3"][3]+OFF.get(kind,0),1.0)*.55 if kind!="window_flower_box" else 1.5
            cam((0,-.2,zc+.2),d,24,10)
            H=[res[f"{kind}_t{t}"][2] for t in(1,2,3)]; frac=[h_/(d*.36*2) for h_ in H]
            print("SHEET",kind,"gap",round(gap,2),"tier height/sheet height",[round(f,3) for f in frac])
            assert min(frac)>=GATE[kind],f"{kind} ladder sheet subjects too small {frac}"
            vol=[res[f"{kind}_t{t}"][0]*res[f"{kind}_t{t}"][1]*res[f"{kind}_t{t}"][2] for t in(1,2,3)]
            assert vol[0]<vol[1]<vol[2],f"{kind} tiers do not grow {vol}"
            render_to(os.path.join(RDIR,f"{kind}_tiers_side_by_side.png"),0.02)
    print("DONE",{k:[round(x,2) for x in v] for k,v in res.items()})
main()
