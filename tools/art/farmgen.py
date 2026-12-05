# farmgen - THE FARM (data/town/bellmire.json sites: 3 x "farm"), three tiers, Z-up, front = Blender -Y = glTF +Z.
#   blender -b -noaudio -P tools/art/farmgen.py -- --repo <repo> [--px 768] [--only farm_t1] [--sheets]
# Ground footprint 16 m (x) by 12 m (y). Gate on the front (-Y) edge, barn on the +X side, field on the -X side.
# WEAR is the spec: t1 scratch plot, broken fence, lean-to, bare rows, ragged scarecrow;
#   t2 sound fence and gate, plank barn with shingles, full green rows, stack; t3 stone wall and piers, stone-footed barn
#   with a hoist and loft door, granary on staddle stones, dense wheat, lettered tithe board, iron-shod cart.
import bpy, bmesh, sys, os, math, random
from mathutils import Vector
import numpy as np
def _args(): return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a=_args(); return a[a.index(n)+1] if n in a else d
REPO=arg("--repo", r"C:\hd adventure\bellmire-art"); PX=int(arg("--px","768")); ONLY=arg("--only"); SHEETS="--sheets" in _args()
OUTDIR=os.path.join(REPO,"assets","buildings"); RDIR=os.path.join(REPO,"renders","art","town","farm")
os.makedirs(OUTDIR,exist_ok=True); os.makedirs(RDIR,exist_ok=True)
HERO=os.path.join(REPO,"addons","kaykit_character_pack_adventures","Characters","gltf","Knight.glb")
BODY={"Knight_Body","Knight_Head","Knight_Helmet","Knight_ArmLeft","Knight_ArmRight","Knight_LegLeft","Knight_LegRight","Knight_Cape"}
PAL={"gray":(.33,.30,.27),"patch":(.58,.44,.26),"wood2":(.47,.31,.17),"wood3":(.52,.33,.14),"dark":(.12,.09,.07),"iron":(.14,.14,.16),
"sack":(.56,.47,.31),"rope":(.62,.52,.33),"red":(.62,.14,.10),"cream":(.88,.82,.66),"green":(.14,.36,.22),"gold":(.72,.55,.18),
"stone":(.50,.48,.44),"stone2":(.42,.40,.37),"shingle":(.30,.22,.16),"tile":(.48,.22,.15),"soil":(.24,.16,.10),"soil2":(.30,.21,.13),
"leaf":(.22,.45,.15),"dry":(.42,.40,.20),"wheat":(.82,.68,.25),"cabbage":(.45,.62,.30),"straw":(.74,.62,.30),"thatch":(.50,.42,.24),
"grass":(.27,.36,.17),"white":(.86,.83,.74),"blue":(.16,.28,.50),"seal":(.55,.10,.10),"cloth":(.50,.42,.36)}
def M(k):
    n="F_"+k; m=bpy.data.materials.get(n)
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
# ---------------- farms ----------------
def farm(t):
    r=random.Random(100+t); wk={1:"gray",2:"wood2",3:"wood3"}[t]
    # field, -X side
    if t==1:
        rows(-7.0,2.5,-3.4,5,1.3,"soil",.45,.8,.38,r,"dry",ridge=.07,alt="soil2")
        for i in range(4): box(-5+i*2.1,r.uniform(-3.5,3),.05,.5,.35,.1,"stone2",rot=(0,0,r.random()))   # stones left in the field
    if t==2: rows(-7.2,2.7,-3.8,8,.95,"soil",.95,.4,.5,r,"leaf",ridge=.1,alt="soil2")
    if t==3:
        rows(-7.4,2.9,-4.2,5,.85,"soil",.97,.3,.9,r,"wheat",ridge=.12,alt="soil2")
        rows(-7.4,2.9,.2,4,.85,"soil",.95,.6,.5,r,"cabbage",ridge=.12,alt="soil2")
    # fence / wall
    if t==1:
        fence(-8,-6,-1.2,-6,"gray","gray",lean=.12,seed=3); fence(1.2,-6,3.0,-6,"gray","gray",lean=.12,seed=4)
        fence(-8,-6,-8,6,"gray","gray",gaps=((4,6),),lean=.12,seed=5); fence(-8,6,3,6,"gray","gray",gaps=((5,7.5),),lean=.12,seed=6)
        box(.6,-5.2,.8,1.9,.06,.9,"gray",rot=(0,.35,.05)); box(.6,-5.3,.2,.1,.1,.4,"gray")      # the gate: a hurdle dragged aside and leant
        box(-1.5,-6.2,.14,.7,.45,.25,"stone2")
    if t==2:
        fence(-8,-6,-1.2,-6,"wood2","wood3",seed=3); fence(1.2,-6,3.0,-6,"wood2","wood3",seed=4)
        fence(-8,-6,-8,6,"wood2","wood3",seed=5); fence(-8,6,3,6,"wood2","wood3",seed=6)
        for s in(-1,1): post(s*1.25,-6,1.5,"wood3",w=.2); box(s*.6,-6.02,1.0,1.1,.06,.9,"wood3"); box(s*.6,-6.02,.75,1.1,.05,.06,"wood2",rot=(0,0,-s*.5))
    if t==3:
        def wall(x0,y0,x1,y1,gaps=()):
            Lw=math.hypot(x1-x0,y1-y0); n=int(Lw/.9); ang=math.atan2(y1-y0,x1-x0)
            for i in range(n):
                a=(i+.5)*Lw/n
                if any(ga<=a<=gb for ga,gb in gaps): continue
                xm=x0+(x1-x0)*(i+.5)/n; ym=y0+(y1-y0)*(i+.5)/n
                for c in range(3): box(xm,ym,.22+c*.3,Lw/n*(1.02-.03*c),.5-.04*c,.29,"stone" if (i+c)%2 else "stone2",rot=(0,0,ang))
                box(xm,ym,1.0,Lw/n*1.04,.62,.12,"stone")
        wall(-8,-6,-1.6,-6); wall(1.6,-6,3,-6); wall(-8,-6,-8,6); wall(-8,6,3,6)
        for s in(-1,1):
            for c in range(5): box(s*1.5,-6,.2+c*.38,.55,.55,.38,"stone" if c%2 else "stone2")
            box(s*1.5,-6,2.15,.7,.7,.14,"stone"); ball(s*1.5,-6,2.35,.16,"stone")
            box(s*.75,-6.03,1.0,1.4,.05,1.4,"iron"); 
            for k in range(6): box(s*.75-.6+k*.24,-6.07,1.0,.04,.04,1.45,"iron")
    # barn (+X side)
    if t==1:
        for (x,y,h) in((3.2,-1,2.2),(7.0,-1,2.2),(3.2,3.8,1.6),(7.0,3.8,1.6)): post(x,y,h,"gray",w=.16)
        box(5.1,3.8,.9,3.9,.06,1.2,"gray",rot=(0,0,0))
        for i in range(5): box(5.1,3.9-i*.05+i*.2,1.1,.1,.02,.01,"gray")
        for i in range(8): box(5.1,1.4+i*.34,1.95-(i*.06)*0+.0,4.2,.3,.05,"patch" if i==3 else "gray",rot=(-.12,0,0))
        box(5.1,1.2,1.9,4.2,.04,.04,"gray"); hay(5.8,3.2,.9,1.1); box(4.0,3.5,.4,.5,.5,.8,"sack"); post(3.6,-.2,.6,"gray",w=.08)
    if t==2:
        cx,cy,sx,sy,wh=5.2,.5,5.4,7.0,3.0
        box(cx,cy,wh/2,sx,sy,wh,"wood2")
        for i in range(int(sy/.5)): box(cx,cy-sy/2+.25+i*.5,wh/2,sx+.03,.03,wh*1.001,"wood3")
        gable(cx,cy-sy/2-.01,sx,1.6,.12,wh,"wood2"); gable(cx,cy+sy/2+.01,sx,1.6,.12,wh,"wood2")
        roof(cx,cy,sx,sy,wh,30,"shingle",over=.4); box(cx,cy,wh+(sx/2)*math.tan(math.radians(30))+.16,.18,sy+.9,.1,"wood3")
        box(cx,cy-sy/2-.04,1.3,2.0,.1,2.6,"red"); box(cx,cy-sy/2-.06,1.3,.08,.08,2.6,"cream")
        box(cx,cy-sy/2-.06,2.9,.9,.08,.7,"dark")
        hay(2.5,5.2,1.0,1.4); box(7.8,-1.2,.3,.4,1.6,.6,"wood2"); box(7.8,-1.2,.58,.35,1.5,.05,"blue")   # trough
        cart(1.2,-3.6,2)
    if t==3:
        cx,cy,sx,sy,wh=5.2,.5,6.0,8.0,3.4
        box(cx,cy,.45,sx+.3,sy+.3,.9,"stone"); 
        for i in range(10): box(cx,cy-sy/2-.15,.1+i*.09,sx+.32,.02,.03,"stone2")
        box(cx,cy,.9+(wh-.9)/2,sx,sy,wh-.9,"white")
        for s in(-1,1):
            for yy in(-sy/2+.1,0,sy/2-.1): box(cx+s*sx/2,yy+cy,.9+(wh-.9)/2,.16,.16,wh-.9,"wood3")
        for k in range(5): box(cx,cy-sy/2-.02,1.2+k*.5,sx,.09,.1,"wood3")
        gable(cx,cy-sy/2-.01,sx,2.0,.14,wh,"white"); gable(cx,cy+sy/2+.01,sx,2.0,.14,wh,"white")
        h=roof(cx,cy,sx,sy,wh,33,"tile",over=.45); box(cx,cy,wh+h+.14,.25,sy+1.0,.14,"tile")
        for k in range(10): box(cx,cy-sy/2+.4+k*.78,wh+h*.5,sx*.5,.04,.04,"red",rot=(0,0,0)) if False else None
        box(cx,cy-sy/2-.06,1.65,2.4,.12,1.5,"red"); box(cx,cy-sy/2-.09,1.65,.1,.1,1.5,"cream"); box(cx,cy-sy/2-.1,.9+.78,2.6,.1,.1,"iron")
        box(cx,cy-sy/2-.06,wh+.85,.9,.1,.8,"dark"); box(cx,cy-sy/2-.08,wh+.45,1.1,.06,.06,"cream")       # loft door
        box(cx,cy-sy/2-.6,wh+1.15,.1,1.4,.1,"iron"); box(cx,cy-sy/2-1.25,wh+.9,.08,.08,.5,"iron")        # hoist beam + chain
        box(cx-1.6,cy-sy/2-.1,wh+.1,1.5,.04,.55,"cream")
        for i in range(8): box(cx-2.2+i*.2,cy-sy/2-.14,wh+.1,.1,.02,.3,"dark") if i<7 else None       # lettered board
        # granary on staddle stones
        gx,gy=1.6,4.4
        for a in(-1,1):
            for b in(-1,1): cone(gx+a*.9,gy+b*.7,.3,.22,.3,.6,"stone2",seg=8); cone(gx+a*.9,gy+b*.7,.62,.4,.4,.06,"stone",seg=8)
        box(gx,gy,1.35,2.2,1.8,1.4,"wood3"); roof(gx,gy,2.2,1.8,2.05,35,"tile",over=.2); box(gx,gy-.92,1.1,.7,.06,1.0,"dark")
        for k in range(3): box(gx-.6,gy-1.5+0,.0,.0,.0,.0,"wood3") if False else None
        for i in range(3): box(gx+.0,gy-1.25-i*.3,.1+i*.18,.9,.3,.06,"wood3")
        hay(7.9,-3.2,.9,1.3); hay(-4.8,-5.0,.0001,.0001) if False else None
        cart(1.6,-3.0,3)
        # tithe board by the gate
        post(2.3,-5.2,1.9,"wood3",w=.14); box(2.3,-5.28,1.65,.8,.05,.55,"cream"); box(2.3,-5.31,1.65,.5,.02,.06,"dark"); box(2.3,-5.31,1.5,.5,.02,.06,"dark"); ball(2.52,-5.33,1.42,.05,"seal")
        for i in range(5): hay(-6.7+i*.0,-5.0,.0001,.0001) if False else None
        for i in range(4): cone(-3.4+i*.55,-5.0,.35,.16,.06,.7,"wheat",rot=(0,.1*(i%2),0),seg=7)   # a stook of sheaves
    if t<3: scarecrow(-2.6 if t==2 else -3.0,0.0 if t==2 else 1.3,t)
    # a little pig-trough / bucket by the gate for t1 and t2
    if t==1: cone(1.8,-4.7,.14,.18,.15,.28,"gray",seg=10)
    if t==2: cone(1.8,-4.7,.18,.2,.18,.36,"wood2",seg=10); cone(1.8,-4.7,.37,.2,.2,.02,"iron",seg=10)
BUILDERS={f"farm_t{t}":(lambda t=t: farm(t)) for t in(1,2,3)}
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
    keep=[o for o in bpy.data.objects if o.type=='MESH' and not o.get("hero") and o.name!="Ground"]
    for o in keep: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=p,export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_image_format='JPEG')
    print("EXPORTED",p,os.path.getsize(p)); return p
def main():
    setup(PX); res={}
    for key in ([ONLY] if ONLY else ([] if SHEETS else ORDER)):
        clear_scene(); light(); BUILDERS[key](); bpy.context.view_layer.update()
        mn,mx=bounds(); dims=[mx[i]-mn[i] for i in range(3)]
        assert mn[2]>-0.02 and mn[2]<0.12, f"{key} not on ground z={mn[2]}"
        cx=(mn[0]+mx[0])/2; cy=(mn[1]+mx[1])/2; cz=(mn[2]+mx[2])/2
        print(f"{key} x={dims[0]:.2f} y={dims[1]:.2f} z={dims[2]:.2f} min={[round(v,2) for v in mn]} max={[round(v,2) for v in mx]} objs={len(meshes())}")
        export("town_"+key)
        ground(cx,cy,dims[0]*0.62,dims[1]*0.62,"grass")
        d=max(dims)*3.0+2
        for v,az in(("front",0),("side",90),("back",180)):
            cam((cx,cy,cz),d,az,24); render_to(os.path.join(RDIR,f"{key}_{v}.png"),0.03)
        bpy.data.objects.remove(bpy.data.objects["Ground"],do_unlink=True); ground(cx,cy-1,dims[0]*0.62,dims[1]*0.7,"grass")
        h=hero(0.0,-7.2); cam((cx,cy-1,cz),d*.95,12,22); render_to(os.path.join(RDIR,f"{key}_hero.png"),0.03)
        res[key]=dims
    if not ONLY:
        clear_scene(); light(); gap=19
        for i,t in enumerate((1,2,3)):
            before=set(bpy.data.objects); BUILDERS[f"farm_t{t}"]()
            for o in bpy.data.objects:
                if o not in before and o.parent is None: o.location.x+=(i-1)*gap
        bpy.context.view_layer.update(); mn,mx=bounds(); zc=(mn[2]+mx[2])/2
        ground(0,0,(mx[0]-mn[0])*0.55,(mx[1]-mn[1])*0.75,"grass")
        cam((0,0,zc),(mx[0]-mn[0])*1.7+8,0,22); render_to(os.path.join(RDIR,"farm_tiers_side_by_side.png"),0.03)
        cam((0,0,zc),(mx[0]-mn[0])*1.8+8,0,55); render_to(os.path.join(RDIR,"farm_tiers_top.png"),0.03)
    print("DONE",{k:[round(x,2) for x in v] for k,v in res.items()})
main()
